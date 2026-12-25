import Foundation

@main
struct PrayerTests {
    static func main() {
        let schedule = PrayerSchedule(directory: URL(fileURLWithPath: "Resources/Prayer"))
        var count = 0
        for (city, hanafi) in [(PrayerCity.doha, false), (.chennai, false), (.chennai, true)] {
            let cal = city.calendar
            func date(_ year: Int, _ month: Int = 1, _ day: Int = 1) -> Date {
                cal.date(from: DateComponents(year: year, month: month, day: day))!
            }
            func read(_ now: Date) -> PrayerSchedule.Snapshot {
                let result = schedule.snapshot(at: now, city: city, hanafi: hanafi)!
                precondition((0..<1).contains(result.fraction(at: now)))
                return result
            }
            let sample = date(2026,12,25)
            let times = read(sample).today.map { Int($0.time.timeIntervalSince(sample))/60 }
            precondition(times == (city == .doha ? [294,694,871,1013,1103] : [312,730,hanafi ? 973 : 924,1070,1146]))
            var day = date(2026)
            var last: [Date] = []
            while day < date(2036) {
                let result = read(day)
                let events = result.today
                precondition(result.next.name == "Fajr" && !result.tomorrow)
                precondition(events[0].time < result.sunrise && result.sunrise < events[1].time)
                let tomorrow = cal.date(byAdding: .day, value: 1, to: day)!
                for (i, prayer) in events.enumerated() {
                    if !last.isEmpty {
                        precondition(abs(prayer.time.timeIntervalSince(last[i]) - 86400) <= 180)
                    }
                    precondition(read(prayer.time.addingTimeInterval(-1)).next.time == prayer.time)
                    let after = read(prayer.time)
                    precondition(after.previous == prayer.time)
                    precondition(after.tomorrow == (i == 4))
                    precondition(after.next.time == (i == 4 ? read(tomorrow).next.time : events[i+1].time))
                }
                last = events.map(\.time)
                day = tomorrow
                count += 1
            }
        }
        print("Passed", count, "daily schedules")
    }
}
