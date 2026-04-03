import Foundation
import Combine

// MARK: - BatteryViewModel (shared, platform-agnostic)

@MainActor
final class BatteryViewModel: ObservableObject {

    // MARK: - Published State
    @Published var currentPercentage: Double = 0
    @Published var chargeState: ChargeState = .unknown
    @Published var history: [BatteryDataPoint] = []
    @Published var chargeSpeedPerMinute: Double = 0
    @Published var dischargeRatePerMinute: Double = 0
    @Published var timeToFullMinutes: Double? = nil
    @Published var timeToEmptyMinutes: Double? = nil
    @Published var isMonitoring: Bool = false
    @Published var lastUpdated: Date = Date()
    @Published var alertMessage: String? = nil

    // MARK: - Settings
    @Published var lowBatteryThreshold: Double = 20
    @Published var highDrainThreshold: Double = 2.0

    // MARK: - Internal
    private var batteryService: BatteryServiceProtocol?
    private var cancellables = Set<AnyCancellable>()
    private let persistence = PersistenceController.shared
    private let alertService = AlertService.shared

    init() {
        loadPersistedHistory()
    }

    // MARK: - Setup

    func configure(with service: BatteryServiceProtocol) {
        self.batteryService = service
        bindService(service)
    }

    private func bindService(_ service: BatteryServiceProtocol) {
        service.batteryPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] dataPoint in
                self?.handleNewDataPoint(dataPoint)
            }
            .store(in: &cancellables)
    }

    // MARK: - Data handling

    private func handleNewDataPoint(_ point: BatteryDataPoint) {
        // Simulator sends batteryLevel = -1; the service emits a placeholder with isSimulator=true.
        // Do not update real metrics, persist snapshots, or fire alerts from simulator data.
        if point.isSimulator {
            chargeState = .unknown
            alertMessage = "Running on Simulator — battery data unavailable"
            return
        }

        currentPercentage = point.percentage
        chargeState = point.isCharging ? .charging : .discharging
        lastUpdated = point.timestamp

        history.append(point)
        if history.count > 500 {
            history.removeFirst(history.count - 500)
        }

        updateRates()
        checkAlerts(newPoint: point)
        persistence.saveBatterySnapshot(point)
    }

    private func updateRates() {
        guard history.count >= 2 else {
            chargeSpeedPerMinute = 0
            dischargeRatePerMinute = 0
            timeToFullMinutes = nil
            timeToEmptyMinutes = nil
            return
        }

        let recent = history.suffix(10)
        guard let oldest = recent.first, let newest = recent.last else { return }

        let timeDiffMinutes = newest.timestamp.timeIntervalSince(oldest.timestamp) / 60.0
        guard timeDiffMinutes > 0 else { return }

        let percentDiff = newest.percentage - oldest.percentage
        let ratePerMinute = percentDiff / timeDiffMinutes

        if ratePerMinute > 0 {
            chargeSpeedPerMinute = ratePerMinute
            dischargeRatePerMinute = 0
            let remaining = 100 - currentPercentage
            timeToFullMinutes = remaining / ratePerMinute
            timeToEmptyMinutes = nil
        } else if ratePerMinute < 0 {
            dischargeRatePerMinute = abs(ratePerMinute)
            chargeSpeedPerMinute = 0
            timeToEmptyMinutes = currentPercentage / abs(ratePerMinute)
            timeToFullMinutes = nil
        }
    }

    private func checkAlerts(newPoint: BatteryDataPoint) {
        if newPoint.percentage <= lowBatteryThreshold && !newPoint.isCharging {
            let msg = "Battery at \(Int(newPoint.percentage))% — below threshold"
            alertService.triggerNotification(title: "Low Battery", body: msg)
            alertMessage = msg
        } else if dischargeRatePerMinute >= highDrainThreshold && !newPoint.isCharging {
            let msg = String(format: "Fast drain detected: %.1f%%/min", dischargeRatePerMinute)
            alertService.triggerNotification(title: "Fast Battery Drain", body: msg)
            alertMessage = msg
        } else {
            alertMessage = nil
        }
    }

    private func loadPersistedHistory() {
        let stored = persistence.fetchRecentSnapshots(limit: 200)
        history = stored
        if let last = stored.last {
            currentPercentage = last.percentage
            chargeState = last.isCharging ? .charging : .discharging
        }
    }

    // MARK: - Public API

    func startMonitoring() {
        batteryService?.startMonitoring()
        isMonitoring = true
    }

    func stopMonitoring() {
        batteryService?.stopMonitoring()
        isMonitoring = false
    }

    // MARK: - Formatted helpers

    var formattedPercentage: String { "\(Int(currentPercentage))%" }

    var formattedTimeToFull: String {
        guard let mins = timeToFullMinutes, mins.isFinite, mins > 0 else { return "--" }
        if mins < 60 { return "\(Int(mins))m" }
        return "\(Int(mins / 60))h \(Int(mins.truncatingRemainder(dividingBy: 60)))m"
    }

    var formattedTimeToEmpty: String {
        guard let mins = timeToEmptyMinutes, mins.isFinite, mins > 0 else { return "--" }
        if mins < 60 { return "\(Int(mins))m" }
        return "\(Int(mins / 60))h \(Int(mins.truncatingRemainder(dividingBy: 60)))m"
    }

    var formattedChargeRate: String {
        if chargeState == .charging {
            return String(format: "+%.2f%%/min", chargeSpeedPerMinute)
        } else {
            return String(format: "-%.2f%%/min", dischargeRatePerMinute)
        }
    }

    var batteryColor: String {
        switch currentPercentage {
        case 0..<20: return "batteryRed"
        case 20..<40: return "batteryOrange"
        case 40..<60: return "batteryYellow"
        default: return "batteryGreen"
        }
    }
}
