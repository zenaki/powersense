#if os(macOS)
import SwiftUI

// MARK: - macOS Root View (NavigationSplitView sidebar)

struct macOSRootView: View {
    @StateObject private var batteryVM = BatteryViewModel()
    @StateObject private var powerVM = PowerViewModel()
    @State private var selectedSection: MacSection? = .dashboard

    var body: some View {
        NavigationSplitView {
            MacSidebar(selection: $selectedSection)
                .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 240)
        } detail: {
            ZStack {
                Color.black.ignoresSafeArea()
                switch selectedSection {
                case .dashboard, .none:
                    macOSDashboardView()
                case .history:
                    macOSHistoryView()
                case .power:
                    macOSPowerDetailView()
                case .settings:
                    macOSSettingsView()
                }
            }
        }
        .environmentObject(batteryVM)
        .environmentObject(powerVM)
        .onAppear {
            let batteryService = macOSBatteryService()
            let powerService = macOSPowerMetricsService()
            batteryVM.configure(with: batteryService)
            powerVM.configure(with: powerService)
            batteryVM.startMonitoring()
            powerVM.startMonitoring()
            AlertService.shared.requestPermission()
            // Start background service for periodic persistence (macOS: unrestricted)
            macOSBackgroundService.shared.start(batteryService: batteryService)
        }
        .onDisappear {
            batteryVM.stopMonitoring()
            powerVM.stopMonitoring()
            macOSBackgroundService.shared.stop()
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Sidebar sections

enum MacSection: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case history = "History"
    case power = "Power Detail"
    case settings = "Settings"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: return "battery.100.bolt"
        case .history: return "chart.line.uptrend.xyaxis"
        case .power: return "bolt.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct MacSidebar: View {
    @Binding var selection: MacSection?
    @EnvironmentObject var batteryVM: BatteryViewModel

    var body: some View {
        List(selection: $selection) {
            Section {
                // Battery level indicator in sidebar
                VStack(spacing: 6) {
                    BatteryGaugeView(
                        percentage: batteryVM.currentPercentage,
                        chargeState: batteryVM.chargeState,
                        size: 100
                    )
                    .frame(maxWidth: .infinity)
                }
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section("Monitor") {
                ForEach(MacSection.allCases) { section in
                    Label(section.rawValue, systemImage: section.icon)
                        .tag(section)
                }
            }
        }
        .listStyle(.sidebar)
        .background(Color.black.opacity(0.95))
    }
}

// MARK: - macOS Dashboard

struct macOSDashboardView: View {
    @EnvironmentObject var batteryVM: BatteryViewModel
    @EnvironmentObject var powerVM: PowerViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let alert = batteryVM.alertMessage {
                    AlertBannerView(message: alert)
                        .animation(.easeInOut, value: batteryVM.alertMessage)
                }

                HStack(alignment: .top, spacing: 24) {
                    // Left: gauge
                    BatteryGaugeView(
                        percentage: batteryVM.currentPercentage,
                        chargeState: batteryVM.chargeState,
                        size: 180
                    )

                    // Right: metrics grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        MetricCardView(
                            title: "Rate",
                            value: batteryVM.formattedChargeRate,
                            icon: batteryVM.chargeState == .charging ? "arrow.up" : "arrow.down",
                            iconColor: batteryVM.chargeState == .charging ? .green : .orange
                        )
                        MetricCardView(
                            title: batteryVM.chargeState == .charging ? "Time to Full" : "Time to Empty",
                            value: batteryVM.chargeState == .charging
                                ? batteryVM.formattedTimeToFull
                                : batteryVM.formattedTimeToEmpty,
                            icon: "timer",
                            iconColor: .blue
                        )
                        MetricCardView(
                            title: "Power Draw",
                            value: powerVM.formattedCurrentWatts,
                            subtitle: powerVM.sourceLabel,
                            icon: "bolt",
                            iconColor: .yellow
                        )
                        MetricCardView(
                            title: "Peak",
                            value: powerVM.formattedPeakWatts,
                            subtitle: "session peak",
                            icon: "arrow.up.right",
                            iconColor: .red
                        )
                    }
                }

                BatteryHistoryChartView(history: batteryVM.history, chartHeight: 180)
                PowerUsageChartView(history: powerVM.powerHistory, isRealData: powerVM.isDataReal, chartHeight: 150)

                Text("Updated \(batteryVM.lastUpdated, style: .relative) ago")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .padding(.bottom, 8)
            }
            .padding(24)
        }
        .background(Color.black)
        .navigationTitle("Dashboard")
    }
}

// MARK: - macOS History View

struct macOSHistoryView: View {
    @EnvironmentObject var batteryVM: BatteryViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    MetricCardView(
                        title: "Samples",
                        value: "\(batteryVM.history.count)",
                        icon: "chart.bar",
                        iconColor: .blue
                    )
                    MetricCardView(
                        title: "Min",
                        value: batteryVM.history.isEmpty ? "--" : "\(Int(batteryVM.history.map(\.percentage).min() ?? 0))%",
                        icon: "arrow.down.circle",
                        iconColor: .red
                    )
                    MetricCardView(
                        title: "Max",
                        value: batteryVM.history.isEmpty ? "--" : "\(Int(batteryVM.history.map(\.percentage).max() ?? 0))%",
                        icon: "arrow.up.circle",
                        iconColor: .green
                    )
                }

                BatteryHistoryChartView(history: batteryVM.history, chartHeight: 240)

                SectionHeaderView("Recent Readings", subtitle: "Last 30 entries")

                VStack(spacing: 0) {
                    ForEach(batteryVM.history.reversed().prefix(30)) { point in
                        macOSHistoryRowView(point: point)
                        Divider().opacity(0.1)
                    }
                }
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                .padding(.bottom, 24)
            }
            .padding(24)
        }
        .background(Color.black)
        .navigationTitle("History")
    }
}

private struct macOSHistoryRowView: View {
    let point: BatteryDataPoint

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: point.isCharging ? "bolt.fill" : "battery.75")
                .font(.system(size: 13))
                .foregroundStyle(point.isCharging ? .yellow : .green)
                .frame(width: 20)

            Text(point.timestamp, format: .dateTime.month().day().hour().minute().second())
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 160, alignment: .leading)

            Text("\(Int(point.percentage))%")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .frame(width: 50)

            Text(point.isCharging ? "Charging" : "Discharging")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: 90)

            if point.estimatedWatts > 0 {
                Text(String(format: "%.1fW", point.estimatedWatts))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.tertiary)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - macOS Power Detail View

struct macOSPowerDetailView: View {
    @EnvironmentObject var powerVM: PowerViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Real vs estimated badge
                HStack {
                    Label(
                        powerVM.isDataReal ? "Real hardware data" : "Estimated values",
                        systemImage: powerVM.isDataReal ? "checkmark.seal.fill" : "info.circle.fill"
                    )
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(powerVM.isDataReal ? .green : .orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        (powerVM.isDataReal ? Color.green : Color.orange).opacity(0.1),
                        in: Capsule()
                    )
                    Spacer()
                }

                // CPU / GPU breakdown
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    MetricCardView(
                        title: "Total System",
                        value: powerVM.formattedCurrentWatts,
                        subtitle: powerVM.sourceLabel,
                        icon: "bolt.circle.fill",
                        iconColor: .yellow
                    )
                    MetricCardView(
                        title: "CPU Power",
                        value: powerVM.formattedCpuWatts,
                        subtitle: powerVM.isDataReal ? "powermetrics" : "estimated",
                        icon: "cpu.fill",
                        iconColor: .blue
                    )
                    MetricCardView(
                        title: "GPU Power",
                        value: powerVM.formattedGpuWatts,
                        subtitle: powerVM.isDataReal ? "powermetrics" : "estimated",
                        icon: "display",
                        iconColor: .purple
                    )
                    MetricCardView(
                        title: "Average",
                        value: powerVM.formattedAverageWatts,
                        subtitle: "session avg",
                        icon: "waveform",
                        iconColor: .teal
                    )
                    MetricCardView(
                        title: "Peak",
                        value: powerVM.formattedPeakWatts,
                        subtitle: "session peak",
                        icon: "arrow.up.right.circle",
                        iconColor: .red
                    )
                }

                PowerUsageChartView(
                    history: powerVM.powerHistory,
                    isRealData: powerVM.isDataReal,
                    chartHeight: 200
                )

                // Per-process power approximation table
                macOSProcessPowerView()

                if !powerVM.isDataReal {
                    macOSPowerLimitationNote()
                }

                Spacer().frame(height: 24)
            }
            .padding(24)
        }
        .background(Color.black)
        .navigationTitle("Power Detail")
    }
}

// MARK: - Per-Process Power Approximation View
// Shows a best-effort breakdown of which processes are consuming the most CPU-scaled power.
// NOTE: All watt values are ESTIMATES derived from per-process CPU% × total system CPU power.
// macOS does not expose real per-process GPU wattage via public APIs.

private struct macOSProcessPowerView: View {
    @EnvironmentObject var powerVM: PowerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeaderView(
                    "Per-Process Power",
                    subtitle: "CPU-scaled estimate — not real per-process watt data"
                )
                Spacer()
                Label("Approx.", systemImage: "info.circle")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.1), in: Capsule())
            }

            if powerVM.processPowerEntries.isEmpty {
                HStack {
                    ProgressView()
                        .scaleEffect(0.7)
                    Text("Sampling processes…")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .padding()
            } else {
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Process")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("CPU %")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(width: 60, alignment: .trailing)
                        Text("Est. W")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(width: 60, alignment: .trailing)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)

                    Divider().opacity(0.15)

                    ForEach(powerVM.processPowerEntries.prefix(8)) { entry in
                        ProcessPowerRowView(entry: entry, maxWatts: powerVM.processPowerEntries.first?.estimatedTotalWatts ?? 1)
                        Divider().opacity(0.08)
                    }
                }
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

private struct ProcessPowerRowView: View {
    let entry: ProcessPowerEntry
    let maxWatts: Double

    private var barWidth: CGFloat {
        let fraction = maxWatts > 0 ? entry.estimatedTotalWatts / maxWatts : 0
        return CGFloat(fraction) * 120
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(entry.processName)
                .font(.system(size: 12, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(String(format: "%.1f%%", entry.cpuPercent))
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(.secondary)
                .frame(width: 60, alignment: .trailing)

            ZStack(alignment: .trailing) {
                HStack(spacing: 6) {
                    Spacer()
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.blue.opacity(0.4))
                        .frame(width: max(barWidth, 2), height: 6)
                }
                .frame(width: 60)

                Text(String(format: "%.2fW", entry.estimatedTotalWatts))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.primary)
                    .frame(width: 60, alignment: .trailing)
                    .offset(y: -10)
            }
            .frame(width: 60)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }
}

private struct macOSPowerLimitationNote: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("powermetrics not available", systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.orange)

            Text("powermetrics requires root/sudo access on macOS. To enable real CPU/GPU power data:\n\n1. Run PowerSense with sudo, or\n2. Grant the app necessary entitlements\n\nCurrently showing estimated values based on CPU load. Values are heuristic approximations, not real hardware data.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.orange.opacity(0.2), lineWidth: 1))
    }
}

// MARK: - macOS Settings View

struct macOSSettingsView: View {
    @EnvironmentObject var batteryVM: BatteryViewModel
    @EnvironmentObject var powerVM: PowerViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                AlertThresholdSettingsView(vm: batteryVM)

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeaderView("Platform Info")
                    VStack(spacing: 6) {
                        macInfoRow("Platform", "macOS (Apple Silicon)")
                        macInfoRow("Power Data", powerVM.isDataReal ? "Real (IOKit + powermetrics)" : "IOKit + Estimated")
                        macInfoRow("Battery API", "IOKit / IOPSCopyPowerSourcesInfo")
                        macInfoRow("Background", "Timer-based (unrestricted)")
                        macInfoRow("Persistence", "CoreData")
                        macInfoRow("Monitoring", batteryVM.isMonitoring ? "Active" : "Stopped")
                    }
                    .padding(14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }

                Spacer().frame(height: 24)
            }
            .padding(24)
        }
        .background(Color.black)
        .navigationTitle("Settings")
    }

    private func macInfoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .medium))
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    macOSRootView()
}
#endif
