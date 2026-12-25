import Foundation

@main
struct ReleaseTests {
    static func main() async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: root) }
        let key = URL(fileURLWithPath: "Resources/UpdateKey.txt")
        let live = CommandLine.arguments.contains("--live")
        let manifest = live ? try await ReleaseInstaller.fetch("latest/download/update.json", limit: 16384)
            : try Data(contentsOf: URL(fileURLWithPath: "build/release/update.json"))
        let release = try ReleaseInstaller.verify(manifest, key: key)
        let zip = live ? try await ReleaseInstaller.fetch("download/v\(release.version)/NotchDeck.zip", limit: 100_000_000)
            : try Data(contentsOf: URL(fileURLWithPath: "build/release/NotchDeck.zip"))
        var envelope = try JSONDecoder().decode([String: Data].self, from: manifest)
        envelope["payload"]![0] ^= 1
        let altered = try JSONEncoder().encode(envelope)
        precondition((try? ReleaseInstaller.verify(altered, key: key)) == nil)
        let app = root.appendingPathComponent("NotchDeck.app")
        try fm.createDirectory(at: app, withIntermediateDirectories: false)
        let marker = app.appendingPathComponent("original")
        try Data().write(to: marker)
        precondition((try? ReleaseInstaller.install(zip, release: release, over: app, build: release.build)) == nil)
        precondition((try? ReleaseInstaller.install(zip + Data([1]), release: release, over: app, build: 1)) == nil)
        precondition(fm.fileExists(atPath: marker.path))
        let backup = try ReleaseInstaller.install(zip, release: release, over: app, build: 1)
        precondition(fm.isExecutableFile(atPath: app.appendingPathComponent("Contents/MacOS/NotchDeck").path))
        try ReleaseInstaller.swap(app, backup)
        precondition(fm.fileExists(atPath: marker.path))
        print("Passed signature, digest, build guard, install and rollback for", release.version)
    }
}
