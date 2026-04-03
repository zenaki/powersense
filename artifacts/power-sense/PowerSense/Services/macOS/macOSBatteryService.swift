#if os(macOS)
import Foundation
import Combine
import IOKit
import IOKit.ps

// MARK: - macOS Battery Service
// Uses IOKit to read real battery data: charge, voltage, amperage, temperature, cycle count.
// All values (voltage, amperage, watts) are REAL hardware data from the power source registry.

final class macOSBatteryService: BatteryServiceProtocol {

    private let subject = PassthroughSubject<BatteryDataPoint, Never>()
    var batteryPublisher: AnyPublisher<BatteryDataPoint, Never> {
        subject.eraseToAnyPublisher()
    }

    private var monitoringTimer: Timer?

    func startMonitoring() {
        publishCurrentState()
        monitoringTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.publishCurrentState()
        }
    }

    func stopMonitoring() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
    }

    func publishCurrentState() {
        let raw = readIOKitBatteryData()
        let point = BatteryDataPoint(
            percentage: raw.percentage,
            isCharging: raw.isCharging,
            estimatedWatts: raw.watts,
            voltage: raw.voltage,
            amperage: raw.amperage,
            temperature: raw.temperature
        )
        subject.send(point)
    }

    // MARK: - IOKit battery reading

    struct RawBatteryData {
        var percentage: Double = 0
        var isCharging: Bool = false
        var voltage: Double = 0    // mV → V
        var amperage: Double = 0   // mA → A
        var watts: Double = 0      // V * A
        var temperature: Double = 0 // 0.01°C → °C
    }

    func readIOKitBatteryData() -> RawBatteryData {
        var result = RawBatteryData()

        // 1. Use IOPSCopyPowerSourcesInfo for high-level data
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
              let source = sources.first,
              let desc = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any]
        else {
            return readIOKitDirect()
        }

        if let capacity = desc[kIOPSCurrentCapacityKey] as? Int,
           let maxCapacity = desc[kIOPSMaxCapacityKey] as? Int,
           maxCapacity > 0 {
            result.percentage = Double(capacity) / Double(maxCapacity) * 100.0
        }

        if let state = desc[kIOPSPowerSourceStateKey] as? String {
            result.isCharging = state != kIOPSBatteryPowerValue
        }

        // 2. Supplement with direct IOKit registry for voltage, amperage, temperature
        let directData = readIOKitDirect()
        result.voltage = directData.voltage
        result.amperage = directData.amperage
        result.watts = directData.watts
        result.temperature = directData.temperature

        return result
    }

    private func readIOKitDirect() -> RawBatteryData {
        var result = RawBatteryData()

        let serviceEntry = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("AppleSmartBattery")
        )

        guard serviceEntry != 0 else { return result }
        defer { IOObjectRelease(serviceEntry) }

        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(serviceEntry, &properties, kCFAllocatorDefault, 0) == kIOReturnSuccess,
              let props = properties?.takeRetainedValue() as? [String: Any]
        else { return result }

        if let rawVoltage = props["Voltage"] as? Int {
            result.voltage = Double(rawVoltage) / 1000.0 // mV → V
        }
        if let rawAmperage = props["Amperage"] as? Int {
            result.amperage = Double(rawAmperage) / 1000.0 // mA → A
        }
        if result.voltage != 0 && result.amperage != 0 {
            result.watts = abs(result.voltage * result.amperage)
        }
        if let rawTemp = props["Temperature"] as? Int {
            result.temperature = Double(rawTemp) / 100.0 // 0.01°C → °C
        }
        if let capacity = props["CurrentCapacity"] as? Int,
           let maxCap = props["MaxCapacity"] as? Int, maxCap > 0 {
            result.percentage = Double(capacity) / Double(maxCap) * 100.0
        }
        if let isCharging = props["IsCharging"] as? Bool {
            result.isCharging = isCharging
        }

        return result
    }
}

// MARK: - macOS Power Metrics Service
// Reads real CPU/GPU power data via powermetrics (requires sudo on some systems).
// Falls back to IOKit + estimation if powermetrics isn't accessible.
// NOTE: powermetrics requires root on macOS. If not available, values are ESTIMATED.

final class macOSPowerMetricsService: PowerServiceProtocol {

    private let subject = PassthroughSubject<PowerMetrics, Never>()
    var powerPublisher: AnyPublisher<PowerMetrics, Never> {
        subject.eraseToAnyPublisher()
    }

    // Starts false; updated after actual execution test in startMonitoring()
    private(set) var isRealPowerData: Bool = false
    private var monitoringTimer: Timer?

    // Callback so PowerViewModel can observe real-data state changes at runtime
    var onRealDataStatusChanged: ((Bool) -> Void)?

    func startMonitoring() {
        // Determine data availability by actually trying to execute powermetrics,
        // not just checking binary existence via `which` (which doesn't test root access).
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let realAvailable = self?.testPowermetricsExecution() ?? false
            DispatchQueue.main.async {
                self?.isRealPowerData = realAvailable
                self?.onRealDataStatusChanged?(realAvailable)
                self?.samplePower()
            }
        }
        monitoringTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.samplePower()
        }
    }

    func stopMonitoring() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
    }

    // MARK: - Reliable powermetrics availability check
    // Actually runs powermetrics with a very short sample window and checks for parseable output.
    // `which powermetrics` only tells us the binary exists, not whether we have execution rights.

    private func testPowermetricsExecution() -> Bool {
        let output = shell("powermetrics --samplers cpu_power -n 1 -i 200 2>&1 | head -5")
        // If it ran successfully we'll see "CPU Power:" or "Machine model:" in output.
        // If it failed with permissions we'll see "must be run as root" or similar.
        let hasRealOutput = output.contains("CPU Power:") || output.contains("Machine model:")
        let isPermissionDenied = output.lowercased().contains("root") ||
                                  output.lowercased().contains("permission") ||
                                  output.isEmpty
        return hasRealOutput && !isPermissionDenied
    }

    private func samplePower() {
        if isRealPowerData {
            sampleViaPowermetrics()
        } else {
            sampleViaEstimation()
        }
    }

    // MARK: - Real powermetrics sampling
    // Runs: powermetrics --samplers cpu_power,gpu_power -n 1 -i 1000
    // Parses CPU package power and GPU power lines from output.
    // NOTE: Requires root/sudo. Will fail silently and fall back to estimation.

    private func sampleViaPowermetrics() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let output = shell("powermetrics --samplers cpu_power,gpu_power -n 1 -i 1000 2>/dev/null")

            var cpuWatts = 0.0
            var gpuWatts = 0.0

            // Parse "CPU Power: 1234 mW"
            let cpuPattern = #"CPU Power:\s+(\d+)\s+mW"#
            if let match = output.range(of: cpuPattern, options: .regularExpression) {
                let sub = String(output[match])
                let digits = sub.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }
                if let mw = Double(digits.first ?? "") {
                    cpuWatts = mw / 1000.0
                }
            }

            // Parse "GPU Power: 456 mW"
            let gpuPattern = #"GPU Power:\s+(\d+)\s+mW"#
            if let match = output.range(of: gpuPattern, options: .regularExpression) {
                let sub = String(output[match])
                let digits = sub.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }
                if let mw = Double(digits.first ?? "") {
                    gpuWatts = mw / 1000.0
                }
            }

            // If parsing yielded zeros (output present but format changed), fall back to estimation
            if cpuWatts == 0 && gpuWatts == 0 {
                DispatchQueue.main.async {
                    self?.isRealPowerData = false
                    self?.onRealDataStatusChanged?(false)
                    self?.sampleViaEstimation()
                }
                return
            }

            let total = cpuWatts + gpuWatts + 1.5 // add ~1.5W for other subsystems

            let metrics = PowerMetrics(
                cpuWatts: cpuWatts,
                gpuWatts: gpuWatts,
                totalSystemWatts: max(total, 0.1),
                batteryWatts: total,
                timestamp: Date()
            )

            DispatchQueue.main.async {
                self?.subject.send(metrics)
            }
        }
    }

    // MARK: - Fallback estimation
    // Estimates power based on CPU load via host_statistics.
    // NOTE: All values are ESTIMATED. Not real hardware data.

    private func sampleViaEstimation() {
        let cpuLoad = getCPULoad()
        // MacBook Air M4: TDP ~15W, typical range 2-30W
        let cpuEstimated = 2.0 + cpuLoad * 18.0
        let gpuEstimated = cpuLoad * 3.0
        let total = cpuEstimated + gpuEstimated + 2.0 // 2W baseline (display, etc.)

        let metrics = PowerMetrics(
            cpuWatts: cpuEstimated,
            gpuWatts: gpuEstimated,
            totalSystemWatts: total,
            batteryWatts: -total,
            timestamp: Date()
        )
        subject.send(metrics)
    }

    private func getCPULoad() -> Double {
        var cpuInfo: processor_info_array_t?
        var numCpuInfo: mach_msg_type_number_t = 0
        var numCpus: natural_t = 0

        let err = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &numCpus,
            &cpuInfo,
            &numCpuInfo
        )

        guard err == KERN_SUCCESS, let info = cpuInfo else { return 0.3 }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), vm_size_t(numCpuInfo))
        }

        var totalUser: Double = 0
        var totalSystem: Double = 0
        var totalIdle: Double = 0
        var totalNice: Double = 0

        for i in 0..<Int(numCpus) {
            let base = Int(CPU_STATE_MAX) * i
            totalUser += Double(info[base + Int(CPU_STATE_USER)])
            totalSystem += Double(info[base + Int(CPU_STATE_SYSTEM)])
            totalIdle += Double(info[base + Int(CPU_STATE_IDLE)])
            totalNice += Double(info[base + Int(CPU_STATE_NICE)])
        }

        let total = totalUser + totalSystem + totalIdle + totalNice
        guard total > 0 else { return 0.3 }
        return (totalUser + totalSystem + totalNice) / total
    }
}

// MARK: - macOS Per-Process Power Approximation
// Provides a best-effort per-process power breakdown using available system metrics.
// NOTE: macOS does not expose per-process GPU wattage via public APIs.
// CPU contribution is estimated from per-process CPU usage × total estimated CPU power.
// All values are APPROXIMATIONS.

struct ProcessPowerEntry: Identifiable {
    let id: UUID
    let pid: Int32
    let processName: String
    let cpuPercent: Double
    let estimatedCPUWatts: Double
    let estimatedGPUWatts: Double
    let estimatedTotalWatts: Double

    init(pid: Int32, processName: String, cpuPercent: Double, totalSystemCPUWatts: Double) {
        self.id = UUID()
        self.pid = pid
        self.processName = processName
        self.cpuPercent = cpuPercent
        // Scale total CPU power by this process's CPU share
        self.estimatedCPUWatts = (cpuPercent / 100.0) * totalSystemCPUWatts
        // GPU heuristic: GPU-heavy processes (Metal, display-linked) estimated at 15% of their CPU
        self.estimatedGPUWatts = self.estimatedCPUWatts * 0.15
        self.estimatedTotalWatts = self.estimatedCPUWatts + self.estimatedGPUWatts
    }
}

final class macOSProcessPowerService {
    static let shared = macOSProcessPowerService()

    private init() {}

    // Returns the top N processes by estimated power consumption.
    // Uses `ps` output for per-process CPU% and scales by total estimated CPU watts.
    // NOTE: All watt values are ESTIMATES. Not real hardware per-process data.

    func topProcesses(totalSystemCPUWatts: Double, limit: Int = 10) -> [ProcessPowerEntry] {
        let output = shell("ps -Aceo pid,pcpu,comm -r 2>/dev/null | head -\(limit + 1)")
        var entries: [ProcessPowerEntry] = []

        let lines = output.components(separatedBy: "\n").dropFirst() // skip header
        for line in lines {
            let parts = line.trimmingCharacters(in: .whitespaces)
                .components(separatedBy: .whitespaces)
                .filter { !$0.isEmpty }
            guard parts.count >= 3,
                  let pid = Int32(parts[0]),
                  let cpu = Double(parts[1]) else { continue }
            let name = parts[2...].joined(separator: " ")
            let entry = ProcessPowerEntry(
                pid: pid,
                processName: name,
                cpuPercent: cpu,
                totalSystemCPUWatts: totalSystemCPUWatts
            )
            entries.append(entry)
        }
        return entries.sorted { $0.estimatedTotalWatts > $1.estimatedTotalWatts }
    }
}

// MARK: - macOS Background Service (Timer-based, with real persistence)
// macOS has unrestricted background execution. We persist a snapshot every 60 seconds
// as long as the app is running.

final class macOSBackgroundService {
    static let shared = macOSBackgroundService()
    private var timer: Timer?

    private init() {}

    func start(batteryService: macOSBatteryService) {
        // Read and persist immediately
        persistSnapshot(batteryService: batteryService)

        // Schedule periodic persistence every 60 seconds
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.persistSnapshot(batteryService: batteryService)
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func persistSnapshot(batteryService: macOSBatteryService) {
        let raw = batteryService.readIOKitBatteryData()
        let point = BatteryDataPoint(
            percentage: raw.percentage,
            isCharging: raw.isCharging,
            estimatedWatts: raw.watts,
            voltage: raw.voltage,
            amperage: raw.amperage,
            temperature: raw.temperature
        )
        PersistenceController.shared.saveBatterySnapshot(point)
    }
}

// MARK: - Shell helper

@discardableResult
private func shell(_ command: String) -> String {
    let task = Process()
    let pipe = Pipe()

    task.standardOutput = pipe
    task.standardError = Pipe()
    task.arguments = ["-c", command]
    task.launchPath = "/bin/bash"

    do {
        try task.run()
        task.waitUntilExit()
    } catch {
        return ""
    }

    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    return String(data: data, encoding: .utf8) ?? ""
}
#endif
