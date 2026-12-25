import SwiftUI

struct CalendarWidget: View {
    @ObservedObject var calendar: CalendarService
    @Environment(\.deckAccent) private var accent

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()
    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMMM"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                WidgetHeading(title: Self.monthFormatter.string(from: Date()), symbol: "calendar")
                if !calendar.today.isEmpty {
                    Text(String(calendar.today.count))
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(accent)
                        .frame(minWidth: 16, minHeight: 15)
                        .background(accent.opacity(0.16), in: Capsule())
                        .help("Remaining events today")
                }
            }.frame(height: 15)

            Group {
                if calendar.today.isEmpty {
                    emptyState
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(calendar.today.prefix(2)) { eventRow($0) }
                    }
                }
            }
            .frame(height: 56)
            .padding(.top, 3)

            Spacer(minLength: 4)
            weekStrip
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if calendar.authorized {
            HStack(spacing: 7) {
                VStack(spacing: 0) {
                    Text(Date(), format: .dateTime.weekday(.abbreviated))
                        .textCase(.uppercase)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 37, height: 13)
                        .background(accent)
                    Text(Date(), format: .dateTime.day())
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .frame(width: 37, height: 25)
                        .background(Theme.fillStrong)
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Today").font(.system(size: 11, weight: .semibold))
                    Text("No events left").font(.system(size: 10)).foregroundStyle(Theme.textSecondary)
                }
            }
        } else {
            Button(action: calendar.openPrivacySettings) {
                HStack(spacing: 4) {
                    Text("Allow calendar access")
                    Image(systemName: "arrow.up.right").font(.system(size: 8, weight: .bold))
                }
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(accent)
            }
            .buttonStyle(.plain)
        }
    }

    private func eventRow(_ event: CalendarEvent) -> some View {
        HStack(spacing: 7) {
            Capsule()
                .fill(Color(nsColor: event.calendarColor))
                .frame(width: 3, height: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(event.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(event.isAllDay ? "All day" : "\(Self.timeFormatter.string(from: event.start)) – \(Self.timeFormatter.string(from: event.end))")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .monospacedDigit()
            }
            .lineLimit(1)
        }
        .padding(.trailing, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Color(nsColor: event.calendarColor).opacity(0.18), .clear],
                                   startPoint: .leading, endPoint: .trailing))
        .help(event.title)
    }

    private var weekStrip: some View {
        HStack(spacing: 0) {
            ForEach(calendar.weekDays(), id: \.number) { day in
                VStack(spacing: 1) {
                    Text(day.label)
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(day.isToday ? Color.black : Theme.textSecondary)
                    Text(day.number)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(day.isToday ? Color.black : Theme.textSecondary)
                        .frame(width: 22, height: 20)
                }
                .frame(width: 21, height: 35)
                .background(day.isToday ? accent : Theme.fill, in: Capsule())
                .frame(maxWidth: .infinity)
            }
        }
    }
}
