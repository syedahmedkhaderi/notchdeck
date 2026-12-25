import Combine
import Foundation

/// Polls memory and battery for the widgets that are on screen.
final class StatsModel: ObservableObject {
    static let topProcessCount = 4

    @Published private(set) var memory = MemorySample()
    @Published private(set) var battery = BatterySample()
    @Published private(set) var topMemory: [TopProcess] = []

    private let memoryReader = MemoryReader()
    private let batteryReader = BatteryReader()
    private var timer: Timer?
    private var healthChecked = Date.distantPast
    private var healthBusy = false
    private var wantsMemory = false
    private var wantsBattery = false
    private var processBusy = false
    private let processQueue = DispatchQueue(label: "notchdeck.processes", qos: .utility)

    /// Starts or stops sampling to match what is visible.
    func configure(memory: Bool, battery: Bool) {
        wantsMemory = memory
        wantsBattery = battery
        guard memory || battery else {
            timer?.invalidate()
            timer = nil
            return
        }
        guard timer == nil else { return }
        sample()
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.sample() }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() { configure(memory: false, battery: false) }

    func refresh() {
        sample(forceHealth: true)
    }

    private func sample(forceHealth: Bool = false) {
        if wantsMemory {
            memory = memoryReader.sample()
            refreshProcesses()
        }
        if wantsBattery {
            var sample = batteryReader.sample()
            if sample.present {
                sample.health = battery.health
                if forceHealth || Date().timeIntervalSince(healthChecked) >= 600 {
                    refreshHealth()
                }
            } else {
                healthChecked = .distantPast
            }
            if sample != battery { battery = sample }
        }
    }

    // System Information is expensive compared to the live IOKit readings.
    private func refreshHealth() {
        guard !healthBusy else { return }
        healthBusy = true
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let health = BatteryReader.maximumCapacity()
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.healthBusy = false
                guard self.battery.present else { return }
                self.healthChecked = Date()
                if self.battery.health != health { self.battery.health = health }
            }
        }
    }

    private func refreshProcesses() {
        guard !processBusy else { return }
        processBusy = true
        processQueue.async { [weak self] in
            let top = ProcessReader.topByMemory(Self.topProcessCount)
            DispatchQueue.main.async {
                guard let self else { return }
                self.processBusy = false
                if self.topMemory != top { self.topMemory = top }
            }
        }
    }

    // MARK: Formatting helpers

    static func percent(_ value: Double) -> String {
        String(format: "%.0f%%", value * 100)
    }

    static func durationString(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes)m" }
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}
