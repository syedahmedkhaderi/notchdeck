import SwiftUI

struct PrayerWidget: View {
    @ObservedObject var prefs: Preferences
    @Environment(\.deckAccent) private var accent
    @AppStorage("prayerCity") private var city = PrayerCity.doha
    @AppStorage("chennaiHanafi") private var hanafi = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { tick in
            VStack(spacing: 8) {
                header(tick.date)
                if let day = PrayerSchedule.shared.snapshot(at: tick.date, city: city, hanafi: hanafi) {
                    summary(day, at: tick.date)
                    HStack(spacing: 0) {
                        ForEach(day.today, id: \.name) { prayer in
                            let selected = prayer.time == day.next.time
                            VStack(spacing: 3) {
                                Image(systemName: prayer.symbol).font(.system(size: 11)).frame(height: 13)
                                Text(prayer.name).font(.system(size: 9, weight: .medium))
                                Text(clock(prayer.time)).font(.system(size: prefs.use24Hour ? 10 : 9, weight: .semibold, design: .rounded))
                                    .monospacedDigit().minimumScaleFactor(0.9).foregroundStyle(selected ? accent : .white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .foregroundStyle(selected ? accent : Theme.textSecondary)
                            .background(selected ? accent.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 9))
                        }
                    }
                } else {
                    Text("Prayer schedule unavailable").font(.caption).frame(maxHeight: .infinity)
                }
            }
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.top, 4)
        }
    }

    private func header(_ date: Date) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 0) {
                ForEach(PrayerCity.allCases, id: \.self) { option in
                    Button { city = option } label: {
                        Text(option.rawValue).padding(.horizontal, 7).frame(height: 21)
                            .background(city == option ? Theme.fillStrong : .clear, in: Capsule())
                            .foregroundStyle(city == option ? .white : Theme.textSecondary)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(city == option ? .isSelected : [])
                }
            }
            .background(Theme.fill, in: Capsule())
            if city == .chennai {
                Button { hanafi.toggle() } label: {
                    HStack(spacing: 3) {
                        Text(hanafi ? "Hanafi" : "Shafi")
                        Image(systemName: "arrow.left.arrow.right").font(.system(size: 8))
                    }.frame(height: 21).padding(.horizontal, 6).background(Theme.fill, in: Capsule())
                }
                .buttonStyle(.plain)
                .help("Switch Asr calculation between Shafi and Hanafi")
            }
            Spacer(minLength: 0)
            Text(clock(date)).monospacedDigit().foregroundStyle(Theme.textSecondary)
                .help(city == .doha ? "Doha local time · Qatar Calendar House" : "Chennai local time · Karachi 18° / 18°")
        }
        .font(.system(size: 10, weight: .semibold))
    }

    private func summary(_ day: PrayerSchedule.Snapshot, at now: Date) -> some View {
        HStack(spacing: 6) {
            ZStack {
                Circle().stroke(Theme.fillStrong, lineWidth: 3)
                Circle().trim(from: 0, to: day.fraction(at: now))
                    .stroke(accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: day.next.symbol).font(.system(size: 14)).foregroundStyle(accent)
            }.frame(width: 29, height: 29)
            VStack(alignment: .leading, spacing: 2) {
                Text(day.tomorrow ? "TOMORROW" : "NEXT PRAYER")
                    .font(.system(size: 8, weight: .bold)).tracking(0.7).foregroundStyle(Theme.textSecondary)
                Text("\(day.next.name)  \(clock(day.next.time))")
                    .font(.system(size: 13, weight: .semibold)).minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 2) {
                Text(countdown(day.next.time.timeIntervalSince(now)))
                    .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(accent)
                    .accessibilityLabel("Time remaining")
                    .accessibilityValue(countdown(day.next.time.timeIntervalSince(now)))
                Label(clock(day.sunrise), systemImage: "sunrise.fill")
                    .font(.system(size: 9, weight: .medium)).foregroundStyle(Theme.textSecondary)
                    .help("Sunrise today")
            }.monospacedDigit().fixedSize()
        }.padding(.horizontal, 2).frame(height: 36)
    }

    private func clock(_ time: Date) -> String {
        let cal = city.calendar
        let h = cal.component(.hour, from: time), m = cal.component(.minute, from: time)
        if prefs.use24Hour { return String(format: "%02d:%02d", h, m) }
        return String(format: "%d:%02d", (h+11)%12+1, m) + (h < 12 ? " AM" : " PM")
    }

    private func countdown(_ interval: TimeInterval) -> String {
        let s = Int(ceil(interval))
        return String(format: "%d:%02d:%02d", s/3600, s/60%60, s%60)
    }
}
