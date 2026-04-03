import SwiftUI
import Charts

// MARK: - Battery History Line Chart

struct BatteryHistoryChartView: View {
    let history: [BatteryDataPoint]
    var showGrid: Bool = true
    var chartHeight: CGFloat = 200

    private var displayedHistory: [BatteryDataPoint] {
        // Show last 50 points for clean rendering
        Array(history.suffix(50))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView("Battery Level", subtitle: "Last \(displayedHistory.count) readings")

            if displayedHistory.isEmpty {
                emptyState
            } else {
                chart
            }
        }
    }

    private var chart: some View {
        Chart(displayedHistory) { point in
            LineMark(
                x: .value("Time", point.timestamp),
                y: .value("Battery %", point.percentage)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                .linearGradient(
                    colors: [.green, .yellow, .orange, .red],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .lineStyle(StrokeStyle(lineWidth: 2.5))

            AreaMark(
                x: .value("Time", point.timestamp),
                y: .value("Battery %", point.percentage)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                .linearGradient(
                    stops: [
                        .init(color: .green.opacity(0.3), location: 0),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            // Mark charging events
            if point.isCharging {
                PointMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Battery %", point.percentage)
                )
                .symbol(.circle)
                .symbolSize(20)
                .foregroundStyle(.yellow.opacity(0.7))
            }
        }
        .chartYScale(domain: 0...100)
        .chartYAxis {
            AxisMarks(preset: .automatic, values: [0, 25, 50, 75, 100]) { val in
                if showGrid {
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                        .foregroundStyle(Color.white.opacity(0.08))
                }
                AxisValueLabel {
                    if let v = val.as(Int.self) {
                        Text("\(v)%")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(preset: .automatic) { val in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                    .foregroundStyle(Color.white.opacity(0.08))
                AxisValueLabel {
                    if let date = val.as(Date.self) {
                        Text(date, format: .dateTime.hour().minute())
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(height: chartHeight)
        .padding(.vertical, 8)
    }

    private var emptyState: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.04))
                .frame(height: chartHeight)
            VStack(spacing: 8) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 28))
                    .foregroundStyle(.secondary)
                Text("No data yet")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                Text("Battery history will appear here")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

// MARK: - Power Usage Chart

struct PowerUsageChartView: View {
    let history: [PowerDataPoint]
    let isRealData: Bool
    var chartHeight: CGFloat = 180

    private var displayedHistory: [PowerDataPoint] {
        Array(history.suffix(50))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeaderView(
                    "Power Usage",
                    subtitle: isRealData ? "IOKit / powermetrics" : "Estimated (not real watt data)"
                )
                Spacer()
                if !isRealData {
                    Label("Estimated", systemImage: "info.circle")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1), in: Capsule())
                }
            }

            if displayedHistory.isEmpty {
                emptyState
            } else {
                chart
            }
        }
    }

    private var chart: some View {
        Chart(displayedHistory) { point in
            LineMark(
                x: .value("Time", point.timestamp),
                y: .value("Watts", point.watts)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(.blue)
            .lineStyle(StrokeStyle(lineWidth: 2))

            AreaMark(
                x: .value("Time", point.timestamp),
                y: .value("Watts", point.watts)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(.linearGradient(
                stops: [
                    .init(color: .blue.opacity(0.25), location: 0),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            ))
        }
        .chartYAxis {
            AxisMarks(preset: .automatic) { val in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                    .foregroundStyle(Color.white.opacity(0.08))
                AxisValueLabel {
                    if let v = val.as(Double.self) {
                        Text(String(format: "%.0fW", v))
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(preset: .automatic) { val in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                    .foregroundStyle(Color.white.opacity(0.08))
                AxisValueLabel {
                    if let date = val.as(Date.self) {
                        Text(date, format: .dateTime.hour().minute())
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(height: chartHeight)
        .padding(.vertical, 8)
    }

    private var emptyState: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.04))
                .frame(height: chartHeight)
            VStack(spacing: 8) {
                Image(systemName: "bolt.ring.closed")
                    .font(.system(size: 28))
                    .foregroundStyle(.secondary)
                Text("No power data yet")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Alert Threshold Settings

struct AlertThresholdSettingsView: View {
    @ObservedObject var vm: BatteryViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderView("Alert Thresholds")

            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Low Battery", systemImage: "battery.25")
                            .font(.system(size: 14, weight: .medium))
                        Spacer()
                        Text("\(Int(vm.lowBatteryThreshold))%")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $vm.lowBatteryThreshold, in: 5...50, step: 5)
                        .tint(.orange)
                }

                Divider().opacity(0.2)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Fast Drain", systemImage: "arrow.down.circle")
                            .font(.system(size: 14, weight: .medium))
                        Spacer()
                        Text(String(format: "%.1f%%/min", vm.highDrainThreshold))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $vm.highDrainThreshold, in: 0.5...5, step: 0.5)
                        .tint(.red)
                }
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}
