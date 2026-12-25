import Foundation

enum PrayerCity: String, CaseIterable {
    case doha = "Doha", chennai = "Chennai"

    var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: self == .doha ? "Asia/Qatar" : "Asia/Kolkata")!
        return cal
    }
}

struct PrayerSchedule {
    struct Event {
        let name: String
        let symbol: String
        let time: Date
    }

    struct Snapshot {
        let today: [Event]
        let sunrise: Date
        let next: Event
        let previous: Date
        let tomorrow: Bool

        func fraction(at now: Date) -> Double {
            now.timeIntervalSince(previous) / next.time.timeIntervalSince(previous)
        }
    }

    static let shared = PrayerSchedule(directory: Bundle.main.resourceURL!.appendingPathComponent("Prayer"))
    private var doha = [Int: [Int]]()
    private var chennai = [Int: [Int]]()

    init(directory: URL) {
        func lines(_ file: String) -> [Substring] {
            let text = try? String(contentsOf: directory.appendingPathComponent(file), encoding: .utf8)
            return text?.split(whereSeparator: \.isNewline) ?? []
        }
        // Qatar Calendar House perpetual table is in reverse prayer order.
        for line in lines("Doha.csv") {
            let fields = line.split(separator: ",")
            guard fields.count == 7 else { continue }
            let date = fields[0].split(separator: "/").compactMap { Int($0) }
            guard date.count == 2 else { continue }
            doha[date[1]*100 + date[0]] = fields.dropFirst().reversed().compactMap {
                let parts = $0.split(separator: ":").compactMap { Int($0) }
                return parts.count == 2 ? parts[0]*60 + parts[1] : nil
            }
        }
        // The perpetual table omits leap day. Interpolate, rounding half minutes up.
        if let a = doha[228], let b = doha[301] {
            doha[229] = zip(a,b).map { ($0 + $1 + 1) / 2 }
        }
        for line in lines("Chennai.csv") {
            let fields = line.split(separator: ",").compactMap { Int($0) }
            if fields.count == 8 { chennai[fields[0]] = Array(fields.dropFirst()) }
        }
    }

    func snapshot(at now: Date, city: PrayerCity, hanafi: Bool) -> Snapshot? {
        let cal = city.calendar
        let midnight = cal.startOfDay(for: now)
        func times(_ offset: Int) -> [Date]? {
            guard let day = cal.date(byAdding: .day, value: offset, to: midnight) else { return nil }
            let md = cal.component(.month, from: day)*100 + cal.component(.day, from: day)
            let row = city == .doha ? doha[md] : chennai[cal.component(.year, from: day)*10000 + md]
            guard var values = row, values.count == (city == .doha ? 6 : 7) else { return nil }
            if city == .chennai && hanafi { values[3] = values[6] }
            let minutes = values.prefix(6)
            guard minutes.allSatisfy({ (0..<1440).contains($0) }),
                  zip(minutes, minutes.dropFirst()).allSatisfy({ $0 < $1 }) else { return nil }
            return minutes.map { day.addingTimeInterval(Double($0 * 60)) }
        }
        guard let today = times(0) else { return nil }
        let prayers = [
            Event(name: "Fajr", symbol: "sun.horizon.fill", time: today[0]),
            Event(name: "Dhuhr", symbol: "sun.max.fill", time: today[2]),
            Event(name: "Asr", symbol: "sun.min.fill", time: today[3]),
            Event(name: "Maghrib", symbol: "sunset.fill", time: today[4]),
            Event(name: "Isha", symbol: "moon.stars.fill", time: today[5])
        ]
        guard let previous = prayers.last(where: { $0.time <= now })?.time ?? times(-1)?.last else { return nil }
        let upcoming = prayers.first { $0.time > now }
        guard let next = upcoming ?? times(1).map({ Event(name: "Fajr", symbol: prayers[0].symbol, time: $0[0]) }) else { return nil }
        return Snapshot(today: prayers, sunrise: today[1], next: next, previous: previous, tomorrow: upcoming == nil)
    }
}
