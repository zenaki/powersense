#if os(iOS)
import SwiftUI

// MARK: - iOS Root Content View (Tab-based navigation)

struct iOSContentView: View {
    @StateObject private var batteryVM = BatteryViewModel()
    @StateObject private var powerVM = PowerViewModel()

    var body: some View {
        TabView {
            iOSDashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "battery.100.bolt")
                }

            iOSHistoryView()
                .tabItem {
                    Label("History", systemImage: "chart.line.uptrend.xyaxis")
                }

            iOSSettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .environmentObject(batteryVM)
        .environmentObject(powerVM)
        .onAppear {
            let batteryService = iOSBatteryService()
            let powerService = iOSPowerEstimationService()
            batteryVM.configure(with: batteryService)
            powerVM.configure(with: powerService)
            batteryVM.startMonitoring()
            powerVM.startMonitoring()
            AlertService.shared.requestPermission()
            iOSBackgroundTaskService.shared.registerBackgroundTask()
            iOSBackgroundTaskService.shared.scheduleBackgroundRefresh()
        }
        .onDisappear {
            batteryVM.stopMonitoring()
            powerVM.stopMonitoring()
        }
    }
}

// MARK: - iOS Dashboard

struct iOSDashboardView: View {
    @EnvironmentObject var batteryVM: BatteryViewModel
    @EnvironmentObject var powerVM: PowerViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {

                        // Alert Banner
                        if let alert = batteryVM.alertMessage {
                            AlertBannerView(message: alert)
                                .padding(.horizontal)
                                .animation(.easeInOut, value: batteryVM.alertMessage)
                        }

                        // Battery Gauge
                        BatteryGaugeView(
                            percentage: batteryVM.currentPercentage,
                            chargeState: batteryVM.chargeState,
                            size: 200
                        )
                        .padding(.top, 8)

                        // Key Metrics Grid
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 12) {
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
                                title: "Average",
                                value: powerVM.formattedAverageWatts,
                                subtitle: "session avg",
                                icon: "waveform.path.ecg",
                                iconColor: .purple
                            )
                        }
                        .padding(.horizontal)

                        // Battery Chart
                        VStack(spacing: 12) {
                            BatteryHistoryChartView(
                                history: batteryVM.history,
                                chartHeight: 180
                            )
                            PowerUsageChartView(
                                history: powerVM.powerHistory,
                                isRealData: powerVM.isDataReal,
                                chartHeight: 150
                            )
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 8)

                        // Last updated
                        Text("Updated \(batteryVM.lastUpdated, style: .relative) ago")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                            .padding(.bottom, 16)
                    }
                }
            }
            .navigationTitle("PowerSense")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .preferredColorScheme(.dark)
        }
    }
}

// MARK: - iOS History View

struct iOSHistoryView: View {
    @EnvironmentObject var batteryVM: BatteryViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {

                        // Stats summary
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            MetricCardView(
                                title: "Min Level",
                                value: batteryVM.history.isEmpty ? "--" : "\(Int(batteryVM.history.map(\.percentage).min() ?? 0))%",
                                icon: "arrow.down.circle",
                                iconColor: .red
                            )
                            MetricCardView(
                                title: "Max Level",
                                value: batteryVM.history.isEmpty ? "--" : "\(Int(batteryVM.history.map(\.percentage).max() ?? 0))%",
                                icon: "arrow.up.circle",
                                iconColor: .green
                            )
                            MetricCardView(
                                title: "Samples",
                                value: "\(batteryVM.history.count)",
                                icon: "chart.bar",
                                iconColor: .blue
                            )
                            MetricCardView(
                                title: "Avg Drain",
                                value: String(format: "%.2f%%/min", batteryVM.dischargeRatePerMinute),
                                icon: "minus.circle",
                                iconColor: .orange
                            )
                        }

                        BatteryHistoryChartView(
                            history: batteryVM.history,
                            chartHeight: 220
                        )

                        // History list
                        SectionHeaderView("Recent Readings", subtitle: "Newest first")

                        VStack(spacing: 0) {
                            ForEach(batteryVM.history.reversed().prefix(30)) { point in
                                HistoryRowView(point: point)
                                Divider().opacity(0.1)
                            }
                        }
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        .padding(.bottom, 24)
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("History")
            .preferredColorScheme(.dark)
        }
    }
}

private struct HistoryRowView: View {
    let point: BatteryDataPoint

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: point.isCharging ? "bolt.fill" : "battery.75")
                .font(.system(size: 14))
                .foregroundStyle(point.isCharging ? .yellow : .green)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(Int(point.percentage))%")
                    .font(.system(size: 15, weight: .semibold))
                Text(point.timestamp, style: .relative)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if point.estimatedWatts > 0 {
                Text(String(format: "%.1fW", point.estimatedWatts))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

// MARK: - iOS Settings View

struct iOSSettingsView: View {
    @EnvironmentObject var batteryVM: BatteryViewModel
    @EnvironmentObject var powerVM: PowerViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        AlertThresholdSettingsView(vm: batteryVM)

                        // Platform info card
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeaderView("Platform Info")
                            VStack(spacing: 8) {
                                InfoRowView(label: "Platform", value: "iOS")
                                InfoRowView(label: "Power Data", value: powerVM.isDataReal ? "Real (IOKit)" : "Estimated")
                                InfoRowView(label: "Battery API", value: "UIDevice")
                                InfoRowView(label: "Background", value: "BGAppRefreshTask")
                                InfoRowView(label: "Persistence", value: "CoreData")
                                InfoRowView(label: "Monitoring", value: batteryVM.isMonitoring ? "Active" : "Stopped")
                            }
                            .padding(14)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        }

                        // Limitations notice
                        VStack(alignment: .leading, spacing: 10) {
                            Label("iOS Limitations", systemImage: "info.circle.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.blue)

                            Text("• Real watt data is not available via public iOS APIs. Power consumption is estimated from drain rate.")
                            Text("• Per-app battery breakdown is restricted by iOS sandboxing.")
                            Text("• Background monitoring is limited by iOS BGAppRefreshTask (≈15 min intervals).")
                            Text("• UIDevice.batteryLevel may return -1.0 on Simulator — test on real device.")
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .padding(14)
                        .background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.blue.opacity(0.2), lineWidth: 1)
                        )
                        .padding(.bottom, 24)
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("Settings")
            .preferredColorScheme(.dark)
        }
    }
}

private struct InfoRowView: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    iOSContentView()
}
#endif
