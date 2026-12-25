import SwiftUI

/// Memory read-out: how much is in use and what is holding on to it.
struct MemoryWidget: View {
    @ObservedObject var stats: StatsModel
    @Environment(\.deckAccent) private var accent

    private var sample: MemorySample { stats.memory }

    private var barColor: Color {
        switch sample.pressure {
        case .critical: return Theme.warning
        case .warning: return Color.orange
        case .normal: return accent
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().stroke(Theme.fillStrong, lineWidth: 4)
                    Circle().trim(from: 0, to: min(max(sample.usage, 0), 1))
                        .stroke(barColor.gradient, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(StatsModel.percent(sample.usage))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
                .frame(width: 39, height: 39)
                .help("Memory pressure · \(sample.pressure.rawValue)")
                VStack(alignment: .leading, spacing: 1) {
                    WidgetHeading(title: "Memory", symbol: "memorychip")
                    Text(byteString(sample.used))
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text("of \(byteString(sample.total))")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.leading, 2)
            .frame(height: 45)
            VStack(spacing: 3) {
                ForEach(stats.topMemory.prefix(StatsModel.topProcessCount)) { processRow($0) }
            }
            .padding(.top, 8)
        }
    }

    private func processRow(_ process: TopProcess) -> some View {
        HStack(spacing: 4) {
            ProcessIcon(process: process)
            Text(process.shortName)
                .foregroundStyle(Theme.textSecondary)
                .truncationMode(.middle)
                .minimumScaleFactor(0.88)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(byteString(process.memory))
                .fixedSize()
                .foregroundStyle(Theme.textPrimary)
                .monospacedDigit()
        }
        .font(.system(size: 9.5, weight: .medium))
        .lineLimit(1)
        .help(process.name)
    }
}

// Resolve icons only when a new process enters the list.
private struct ProcessIcon: View {
    let process: TopProcess
    @State private var icon: NSImage?

    var body: some View {
        Group {
            if let icon {
                Image(nsImage: icon).resizable()
            } else {
                Image(systemName: "gearshape.fill").font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }
        .frame(width: 13, height: 13)
        .onAppear {
            if let parent = process.helperParent {
                icon = NSWorkspace.shared.runningApplications.first { $0.localizedName == parent }?.icon
            }
            if icon == nil {
                icon = NSRunningApplication(processIdentifier: pid_t(process.pid))?.icon
            }
        }
    }
}

private extension TopProcess {
    var helperParent: String? {
        guard let marker = name.range(of: " Helper (") else { return nil }
        return String(name[..<marker.lowerBound])
    }

    var shortName: String {
        guard let parent = helperParent else { return name }
        let app = parent == "Google Chrome" ? "Chrome" : parent
        let role = name.hasSuffix("Renderer)") ? "Renderer" : "Helper"
        return "\(app) \(role)"
    }
}
