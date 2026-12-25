import Foundation
import CryptoKit

struct ReleaseInstaller {
    enum Failure: Error {
        case invalid, unavailable, readOnly
    }

    struct Release: Decodable {
        let version: String
        let build: Int
        let digest: Data
    }

    private struct Envelope: Decodable {
        let payload: Data
        let signature: Data
    }

    static let releases = "https://github.com/syedahmedkhaderi/notchdeck/releases"

    static func fetch(_ path: String, limit: Int) async throws -> Data {
        let url = URL(string: "\(releases)/\(path)")!
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        let (file, response) = try await URLSession.shared.download(for: request)
        defer { try? FileManager.default.removeItem(at: file) }
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              response.url?.scheme == "https",
              let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size <= limit else { throw Failure.unavailable }
        return try Data(contentsOf: file)
    }

    static func verify(_ data: Data, key: URL) throws -> Release {
        let decoder = JSONDecoder()
        let envelope = try decoder.decode(Envelope.self, from: data)
        let base64 = try String(contentsOf: key, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let bytes = Data(base64Encoded: base64),
              try Curve25519.Signing.PublicKey(rawRepresentation: bytes)
                .isValidSignature(envelope.signature, for: envelope.payload) else { throw Failure.invalid }
        let release = try decoder.decode(Release.self, from: envelope.payload)
        guard release.version.range(of: #"^[0-9]+\.[0-9]+\.[0-9]+$"#, options: .regularExpression) != nil else { throw Failure.invalid }
        return release
    }

    static func swap(_ app: URL, _ replacement: URL) throws {
        guard renamex_np(app.path, replacement.path, UInt32(RENAME_SWAP)) == 0 else { throw Failure.readOnly }
    }

    // Keep the old bundle in a sibling directory until the new app has launched.
    static func install(_ archive: Data, release: Release, over app: URL, build: Int) throws -> URL {
        guard release.build > build, Data(SHA256.hash(data: archive)) == release.digest else { throw Failure.invalid }
        let fm = FileManager.default
        let parent = app.deletingLastPathComponent()
        guard !app.path.contains("/AppTranslocation/"), fm.isWritableFile(atPath: parent.path),
              fm.isWritableFile(atPath: app.path) else { throw Failure.readOnly }
        let staging = parent.appendingPathComponent(".notchdeck-\(UUID().uuidString)")
        try fm.createDirectory(at: staging, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        let zip = staging.appendingPathComponent("NotchDeck.zip")
        let replacement = staging.appendingPathComponent("NotchDeck.app")
        func run(_ tool: String, _ args: [String]) throws {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: tool)
            process.arguments = args
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { throw Failure.invalid }
        }
        do {
            try archive.write(to: zip)
            try run("/usr/bin/ditto", ["-x", "-k", zip.path, staging.path])
            try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", replacement.path])
            guard let bundle = Bundle(url: replacement),
                  bundle.bundleIdentifier == "com.syed.NotchDeck",
                  bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String == String(release.build),
                  bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == release.version,
                  let minimum = bundle.object(forInfoDictionaryKey: "LSMinimumSystemVersion") as? String,
                  ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(
                    majorVersion: Int(minimum.split(separator: ".").first ?? "") ?? Int.max,
                    minorVersion: Int(minimum.split(separator: ".").dropFirst().first ?? "") ?? 0,
                    patchVersion: 0)) else { throw Failure.invalid }
            try swap(app, replacement)
            return replacement
        } catch {
            try? fm.removeItem(at: staging)
            throw error
        }
    }
}
