import SwiftUI

/// Battery detail.
struct SystemWidget: View {
    @ObservedObject var stats: StatsModel
    @Environment(\.deckAccent) private var accent

    private var battery: BatterySample { stats.battery }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                HStack(spacing: 1) {
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(chargeColor.gradient)
                            .frame(width: geo.size.width * max(0, min(1, battery.level)))
                    }
                    .padding(2.5)
                    .frame(width: 34, height: 21)
                    .background(Theme.fill, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(.white.opacity(0.45), lineWidth: 1))
                    .overlay {
                        if battery.isCharging {
                            Image(systemName: "bolt.fill").font(.system(size: 13)).shadow(radius: 2)
                        }
                    }
                    Capsule().fill(.white.opacity(0.45)).frame(width: 2, height: 8)
                }
                Text(StatsModel.percent(battery.level))
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(height: 26)
            .accessibilityLabel("Battery")
            .accessibilityValue(StatsModel.percent(battery.level))

            Text(status)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(battery.isCharging || battery.isCharged ? accent : Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            VStack(spacing: 2) {
                keyValue(battery.isCharging ? "To full" : "Left", "clock", battery.minutesRemaining.map(StatsModel.durationString) ?? "–")
                keyValue("Health", "heart.fill", battery.health.map { "\($0)%" } ?? "–")
                    .help("Maximum capacity reported by macOS")
                keyValue("Cycles", "arrow.triangle.2.circlepath", battery.cycles.map(String.init) ?? "–")
                keyValue("Temp", "thermometer.medium", battery.temperature.map { String(format: "%.1f°", $0) } ?? "–")
                keyValue("Power", "bolt.fill", battery.power.map { String(format: "%.1f W", $0) } ?? "–")
            }
            .padding(.top, 8)
        }
    }

    private var chargeColor: Color {
        if battery.onAC { return accent }
        if battery.level <= 0.15 { return Theme.warning }
        return battery.level <= 0.30 ? .orange : accent
    }

    private var status: String {
        if let watts = battery.adapterWatts, battery.onAC { return "\(battery.statusText) · \(watts)W" }
        return battery.statusText
    }

    private func keyValue(_ label: String, _ icon: String, _ value: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 12)
            Text(label).foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 1)
            Text(value).foregroundStyle(Theme.textPrimary).monospacedDigit()
        }
        .font(.system(size: 9.5, weight: .medium))
        .lineLimit(1)
        .frame(height: 12)
    }
}
