import SwiftUI

// MARK: - Battery Gauge View (circular arc)

struct BatteryGaugeView: View {
    let percentage: Double
    let chargeState: ChargeState
    let size: CGFloat

    init(percentage: Double, chargeState: ChargeState, size: CGFloat = 180) {
        self.percentage = percentage
        self.chargeState = chargeState
        self.size = size
    }

    private var gaugeColor: Color {
        switch percentage {
        case 0..<20: return .red
        case 20..<40: return .orange
        case 40..<60: return .yellow
        default: return .green
        }
    }

    var body: some View {
        ZStack {
            // Track arc
            Circle()
                .trim(from: 0.1, to: 0.9)
                .stroke(
                    Color.white.opacity(0.08),
                    style: StrokeStyle(lineWidth: size * 0.07, lineCap: .round)
                )
                .rotationEffect(.degrees(90))

            // Fill arc
            Circle()
                .trim(from: 0.1, to: 0.1 + (0.8 * percentage / 100))
                .stroke(
                    gaugeColor,
                    style: StrokeStyle(lineWidth: size * 0.07, lineCap: .round)
                )
                .rotationEffect(.degrees(90))
                .animation(.easeInOut(duration: 0.5), value: percentage)

            // Center content
            VStack(spacing: 4) {
                if chargeState == .charging {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: size * 0.13))
                        .foregroundStyle(.yellow)
                }

                Text("\(Int(percentage))%")
                    .font(.system(size: size * 0.22, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(chargeState.rawValue)
                    .font(.system(size: size * 0.09, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Metric Card View

struct MetricCardView: View {
    let title: String
    let value: String
    let subtitle: String?
    let icon: String
    let iconColor: Color

    init(title: String, value: String, subtitle: String? = nil, icon: String, iconColor: Color = .blue) {
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.icon = icon
        self.iconColor = iconColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(iconColor)

                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)

                Spacer()
            }

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

// MARK: - Alert Banner View

struct AlertBannerView: View {
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.orange.opacity(0.3), lineWidth: 1)
        )
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

// MARK: - Section Header

struct SectionHeaderView: View {
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.primary)
            if let sub = subtitle {
                Text(sub)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Preview

#Preview("Gauge") {
    ZStack {
        Color.black.ignoresSafeArea()
        VStack(spacing: 32) {
            BatteryGaugeView(percentage: 78, chargeState: .charging, size: 200)
            BatteryGaugeView(percentage: 15, chargeState: .discharging, size: 140)
            MetricCardView(title: "Time to Empty", value: "3h 20m", subtitle: "at current rate", icon: "timer", iconColor: .orange)
                .frame(maxWidth: 220)
        }
        .padding()
    }
}
