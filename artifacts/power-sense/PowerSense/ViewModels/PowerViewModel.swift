import Foundation
import Combine

// MARK: - PowerViewModel (shared, platform-agnostic)

@MainActor
final class PowerViewModel: ObservableObject {

    @Published var currentWatts: Double = 0
    @Published var averageWatts: Double = 0
    @Published var peakWatts: Double = 0
    @Published var powerHistory: [PowerDataPoint] = []
    @Published var cpuWatts: Double = 0
    @Published var gpuWatts: Double = 0
    // isDataReal and sourceLabel are @Published so the UI reacts when the
    // macOS service completes its runtime powermetrics availability check.
    @Published var isDataReal: Bool = false
    @Published var sourceLabel: String = "Estimated"

    // Strong reference ensures the service is alive for the entire ViewModel lifetime.
    private var powerService: PowerServiceProtocol?
    private var cancellables = Set<AnyCancellable>()

    #if os(macOS)
    @Published var processPowerEntries: [ProcessPowerEntry] = []
    #endif

    // MARK: - Configure

    func configure(with service: PowerServiceProtocol) {
        powerService = service  // Retain strongly

        // Snapshot initial state (will update again after runtime probe on macOS)
        isDataReal = service.isRealPowerData
        sourceLabel = service.isRealPowerData ? "IOKit / powermetrics" : "Estimated"

        #if os(macOS)
        // Wire runtime callback: when macOSPowerMetricsService finishes its actual
        // powermetrics execution probe it reports the real result back here.
        if let macService = service as? macOSPowerMetricsService {
            macService.onRealDataStatusChanged = { [weak self] realAvailable in
                Task { @MainActor [weak self] in
                    self?.isDataReal = realAvailable
                    self?.sourceLabel = realAvailable ? "IOKit / powermetrics" : "Estimated"
                }
            }
        }
        #endif

        bindService(service)
    }

    private func bindService(_ service: PowerServiceProtocol) {
        service.powerPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] metrics in
                self?.handleNewMetrics(metrics)
            }
            .store(in: &cancellables)
    }

    // MARK: - Lifecycle

    func startMonitoring() {
        powerService?.startMonitoring()
    }

    func stopMonitoring() {
        powerService?.stopMonitoring()
        powerService = nil
    }

    // MARK: - Data handling

    private func handleNewMetrics(_ metrics: PowerMetrics) {
        currentWatts = metrics.totalSystemWatts
        cpuWatts = metrics.cpuWatts
        gpuWatts = metrics.gpuWatts

        let point = PowerDataPoint(
            timestamp: metrics.timestamp,
            watts: metrics.totalSystemWatts,
            source: sourceLabel
        )
        powerHistory.append(point)
        if powerHistory.count > 200 { powerHistory.removeFirst() }

        if !powerHistory.isEmpty {
            averageWatts = powerHistory.map(\.watts).reduce(0, +) / Double(powerHistory.count)
            peakWatts = powerHistory.map(\.watts).max() ?? 0
        }

        #if os(macOS)
        refreshProcessPowerEstimates()
        #endif
    }

    #if os(macOS)
    private func refreshProcessPowerEstimates() {
        let cpuW = cpuWatts
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let entries = macOSProcessPowerService.shared.topProcesses(
                totalSystemCPUWatts: cpuW,
                limit: 10
            )
            Task { @MainActor [weak self] in
                self?.processPowerEntries = entries
            }
        }
    }
    #endif

    // MARK: - Formatted helpers

    var formattedCurrentWatts: String { String(format: "%.1f W", currentWatts) }
    var formattedAverageWatts: String { String(format: "%.1f W", averageWatts) }
    var formattedPeakWatts: String { String(format: "%.1f W", peakWatts) }
    var formattedCpuWatts: String { String(format: "%.1f W", cpuWatts) }
    var formattedGpuWatts: String { String(format: "%.1f W", gpuWatts) }
}
