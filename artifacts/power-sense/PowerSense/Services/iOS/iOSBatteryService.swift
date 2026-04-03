#if os(iOS)
import UIKit
import Combine
import Foundation

// MARK: - iOS Battery Service
// Uses UIDevice.current for battery level and state.
// Real battery watt data is NOT available on iOS via public APIs.
// Power consumption is ESTIMATED based on drain rate sampling.

// NSObject inheritance is required so that selector-based NotificationCenter observers
// can find the @objc method via the Objective-C runtime.
final class iOSBatteryService: NSObject, BatteryServiceProtocol {

    private let subject = PassthroughSubject<BatteryDataPoint, Never>()
    var batteryPublisher: AnyPublisher<BatteryDataPoint, Never> {
        subject.eraseToAnyPublisher()
    }

    private var monitoringTimer: Timer?
    private var previousPoint: BatteryDataPoint? = nil

    override init() {
        super.init()
        UIDevice.current.isBatteryMonitoringEnabled = true
        setupNotificationObservers()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(batteryDidChange),
            name: UIDevice.batteryLevelDidChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(batteryDidChange),
            name: UIDevice.batteryStateDidChangeNotification,
            object: nil
        )
    }

    @objc private func batteryDidChange() {
        publishCurrentState()
    }

    func startMonitoring() {
        publishCurrentState()
        // Poll every 30 seconds for continuous history (in addition to notification events)
        monitoringTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.publishCurrentState()
        }
    }

    func stopMonitoring() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
    }

    private func publishCurrentState() {
        let level = UIDevice.current.batteryLevel
        let state = UIDevice.current.batteryState

        // batteryLevel == -1.0 means battery monitoring is unavailable (e.g., iOS Simulator).
        // Emit a placeholder that clearly flags unavailability rather than clamping to 0%
        // which would trigger low-battery alerts and pollute the history chart.
        guard level >= 0 else {
            let placeholder = BatteryDataPoint(
                percentage: 100.0,  // non-alarming sentinel; UI shows "(Simulator)" label
                isCharging: true,
                estimatedWatts: 0.0,
                isSimulator: true
            )
            subject.send(placeholder)
            return
        }

        let percentage = Double(level) * 100
        let isCharging = state == .charging || state == .full
        let estimatedWatts = estimatePowerConsumption(percentage: percentage, isCharging: isCharging)

        let point = BatteryDataPoint(
            percentage: percentage,
            isCharging: isCharging,
            estimatedWatts: estimatedWatts,
            isSimulator: false
        )
        previousPoint = point
        subject.send(point)
    }

    // MARK: - Power Estimation (iOS simulation)
    // Since iOS doesn't expose real watt data via public APIs, we estimate based on:
    // - Typical iPhone 16 battery capacity (~3,561 mAh at 3.7V nominal ≈ 13.2 Wh)
    // - Known iPhone baseline draw (~1.5W screen-off, ~3-8W active)
    // - Drain rate calculation from percentage delta over time
    // NOTE: This is an ESTIMATE. Values may not reflect actual hardware power draw.

    private func estimatePowerConsumption(percentage: Double, isCharging: Bool) -> Double {
        guard let prev = previousPoint else {
            return isCharging ? 5.0 : 2.5 // default baseline
        }

        let batteryCapacityWh = 13.2 // iPhone 16 approx Wh
        let timeDelta = Date().timeIntervalSince(prev.timestamp)

        guard timeDelta > 1 else {
            return isCharging ? 5.0 : 2.5
        }

        let percentDelta = abs(percentage - prev.percentage)
        let hoursElapsed = timeDelta / 3600.0

        if hoursElapsed > 0 && percentDelta > 0 {
            let estimatedWh = (percentDelta / 100.0) * batteryCapacityWh
            let watts = estimatedWh / hoursElapsed
            // Clamp to reasonable range: 0.5W to 20W
            return min(max(watts, 0.5), 20.0)
        }

        // Fallback: typical iPhone idle ~1.5W, active ~4-6W
        return isCharging ? 5.0 : 2.0
    }
}

// MARK: - iOS Power Estimation Service
// Derives estimated power consumption from observed battery level changes over time.
// Methodology:
//   1. Sample battery level every 30s.
//   2. Calculate Δ% over the elapsed interval.
//   3. Convert to watts using iPhone 16 nominal battery capacity (~13.2 Wh at 3.7 V × 3,561 mAh).
//      estimated_W = (Δ% / 100) × capacity_Wh / elapsed_hours
//   4. Smooth using an exponential moving average (α = 0.3) to reduce noise.
//   5. Clamp to physically plausible range: 0.3 W (deep idle) – 20 W (max load).
//   6. Allocate to sub-components via empirical ratios (CPU ≈ 40%, GPU ≈ 15%).
// NOTE: All values are ESTIMATED. iOS does not expose real watt data via public APIs.

final class iOSPowerEstimationService: PowerServiceProtocol {

    private let subject = PassthroughSubject<PowerMetrics, Never>()
    var powerPublisher: AnyPublisher<PowerMetrics, Never> {
        subject.eraseToAnyPublisher()
    }

    var isRealPowerData: Bool { false }

    private var timer: Timer?

    // Rolling sample buffer: (batteryLevel 0–1, Date)
    private var samples: [(level: Float, timestamp: Date)] = []
    private let maxSamples = 10

    // EMA smoothed estimate
    private var smoothedWatts: Double = 2.0
    private let emaAlpha: Double = 0.3

    // iPhone 16 battery capacity: ~3,561 mAh × 3.7 V ≈ 13.2 Wh
    private let batteryCapacityWh: Double = 13.2

    func startMonitoring() {
        recordSample()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.samplePower()
        }
        // Emit an initial reading immediately so UI shows something on launch
        samplePower()
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func recordSample() {
        let level = UIDevice.current.batteryLevel
        guard level >= 0 else { return } // -1 on Simulator
        samples.append((level: level, timestamp: Date()))
        if samples.count > maxSamples { samples.removeFirst() }
    }

    private func samplePower() {
        recordSample()

        let state = UIDevice.current.batteryState
        let isCharging = state == .charging || state == .full

        let derivedWatts = deriveWattsFromDelta(isCharging: isCharging)

        // Smooth with EMA
        smoothedWatts = emaAlpha * derivedWatts + (1 - emaAlpha) * smoothedWatts

        // Allocate to sub-components:
        // CPU ≈ 40%, GPU ≈ 15%, display/radios/other ≈ 45%
        let cpu = smoothedWatts * 0.40
        let gpu = smoothedWatts * 0.15

        let metrics = PowerMetrics(
            cpuWatts: cpu,
            gpuWatts: gpu,
            totalSystemWatts: smoothedWatts,
            batteryWatts: isCharging ? smoothedWatts : -smoothedWatts,
            timestamp: Date()
        )
        subject.send(metrics)
    }

    // MARK: - Delta-based inference

    private func deriveWattsFromDelta(isCharging: Bool) -> Double {
        guard samples.count >= 2 else {
            // Fallback baseline on first run: typical iPhone idle-to-moderate
            return isCharging ? 5.5 : 2.2
        }

        // Use widest window for better accuracy (oldest vs. newest sample)
        let oldest = samples.first!
        let newest = samples.last!
        let elapsedSeconds = newest.timestamp.timeIntervalSince(oldest.timestamp)

        guard elapsedSeconds >= 10 else {
            return smoothedWatts // not enough time elapsed, return last known
        }

        let levelDelta = Double(abs(newest.level - oldest.level)) // always positive
        let elapsedHours = elapsedSeconds / 3600.0

        // W = (Δ% / 100) × Wh / hours
        let rawWatts = (levelDelta / 1.0) * batteryCapacityWh / elapsedHours

        // Clamp to physically plausible range for iPhone 16
        let clamped = min(max(rawWatts, 0.3), 20.0)

        // If delta is 0 (battery didn't change in the window), fall back to EMA
        if levelDelta == 0 {
            return smoothedWatts
        }

        return clamped
    }
}

// MARK: - iOS Background Task Service
// Uses BGAppRefreshTask for background monitoring.
// iOS limits background execution; full-fidelity monitoring requires foreground.

import BackgroundTasks

final class iOSBackgroundTaskService {
    static let shared = iOSBackgroundTaskService()
    static let taskIdentifier = "com.powersense.battery-refresh"

    private init() {}

    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.taskIdentifier,
            using: nil
        ) { [weak self] task in
            self?.handleBackgroundRefresh(task: task as! BGAppRefreshTask)
        }
    }

    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 min
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("BGTask schedule error: \(error)")
        }
    }

    private func handleBackgroundRefresh(task: BGAppRefreshTask) {
        scheduleBackgroundRefresh() // reschedule

        let level = UIDevice.current.batteryLevel
        let state = UIDevice.current.batteryState
        let point = BatteryDataPoint(
            percentage: max(0, Double(level) * 100),
            isCharging: state == .charging || state == .full
        )
        PersistenceController.shared.saveBatterySnapshot(point)
        task.setTaskCompleted(success: true)
    }
}
#endif
