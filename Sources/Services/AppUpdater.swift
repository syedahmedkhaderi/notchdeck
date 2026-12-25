import AppKit
import Combine

@MainActor
final class AppUpdater: ObservableObject {
    static let shared = AppUpdater()
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    private let build = Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "") ?? 0
    @Published private(set) var status = "Check for updates"
    @Published private(set) var busy = false
    @Published private(set) var detail = "Check GitHub Releases"
    private var available: ReleaseInstaller.Release?
    private var lastCheck = Date.distantPast

    func checkIfNeeded() {
        if !busy && Date().timeIntervalSince(lastCheck) > 300 { check() }
    }

    func perform() {
        guard !busy else { return }
        if let release = available { install(release) } else { check() }
    }

    private func check() {
        busy = true
        status = "Checking…"
        detail = "Checking GitHub Releases"
        available = nil
        lastCheck = Date()
        Task {
            defer { busy = false }
            do {
                guard let key = Bundle.main.url(forResource: "UpdateKey", withExtension: "txt") else {
                    throw ReleaseInstaller.Failure.invalid
                }
                let data = try await ReleaseInstaller.fetch("latest/download/update.json", limit: 16384)
                let release = try ReleaseInstaller.verify(data, key: key)
                if release.build > build {
                    available = release
                    status = "Update & Restart"
                    detail = "Install NotchDeck \(release.version) from GitHub"
                } else {
                    status = "Up to date"
                    detail = "Check again"
                }
            } catch {
                status = "Retry check"
                detail = "Could not load a verified release from GitHub."
            }
        }
    }

    private func install(_ release: ReleaseInstaller.Release) {
        busy = true
        status = "Downloading…"
        let app = Bundle.main.bundleURL
        let current = build
        Task {
            do {
                let data = try await ReleaseInstaller.fetch("download/v\(release.version)/NotchDeck.zip", limit: 100_000_000)
                status = "Installing…"
                let backup = try await Task.detached {
                    try ReleaseInstaller.install(data, release: release, over: app, build: current)
                }.value
                let config = NSWorkspace.OpenConfiguration()
                config.createsNewApplicationInstance = true
                do {
                    _ = try await NSWorkspace.shared.openApplication(at: app, configuration: config)
                } catch {
                    // Preserve the backup if the file system refuses rollback.
                    try ReleaseInstaller.swap(app, backup)
                    try? FileManager.default.removeItem(at: backup.deletingLastPathComponent())
                    throw error
                }
                try? FileManager.default.removeItem(at: backup.deletingLastPathComponent())
                NSApp.terminate(nil)
            } catch {
                busy = false
                available = nil
                lastCheck = .distantPast
                status = "Retry check"
                detail = "Update failed. Run from a writable Applications folder or download the release manually."
            }
        }
    }
}
