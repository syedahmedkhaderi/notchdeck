import Foundation

@main
struct BatteryTests {
    static func main() throws {
        func parse(_ value: Any) throws -> Int? {
            let health = ["sppower_battery_health_maximum_capacity": value]
            let report = ["SPPowerDataType": [[:], ["sppower_battery_health_info": health]]]
            return BatteryReader.maximumCapacity(from: try JSONSerialization.data(withJSONObject: report))
        }
        for (input, expected) in [("99%", 99), ("100 %", 100), ("0%", 0)] {
            let result = try parse(input)
            precondition(result == expected)
        }
        let numeric = try parse(91)
        precondition(numeric == 91)
        for invalid in ["Unknown", "101%", "-1%", ""] {
            let result = try parse(invalid)
            precondition(result == nil)
        }
        precondition(BatteryReader.maximumCapacity(from: Data("{}".utf8)) == nil)
        print("Battery capacity checks passed")
    }
}
