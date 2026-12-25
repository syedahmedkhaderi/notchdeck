import Foundation
import CryptoKit

// Keep the release key outside the checkout. Never replace a lost key silently.
let directory = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/NotchDeck Signing")
let file = directory.appendingPathComponent("release.key")
if CommandLine.arguments.dropFirst().first == "--init" {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                            attributes: [.posixPermissions: 0o700])
    let key = Curve25519.Signing.PrivateKey()
    try key.rawRepresentation.write(to: file, options: .withoutOverwriting)
    try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    print(key.publicKey.rawRepresentation.base64EncodedString())
    exit(0)
}
guard CommandLine.arguments.count == 4 else { fatalError("Expected zip version build") }
let key = try Curve25519.Signing.PrivateKey(rawRepresentation: Data(contentsOf: file))
let pinned = try String(contentsOfFile: "Resources/UpdateKey.txt", encoding: .utf8)
    .trimmingCharacters(in: .whitespacesAndNewlines)
guard pinned == key.publicKey.rawRepresentation.base64EncodedString(),
      let build = Int(CommandLine.arguments[3]) else { fatalError("Check release key and build") }
let zip = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let payload = try JSONSerialization.data(withJSONObject: [
    "version": CommandLine.arguments[2], "build": build,
    "digest": Data(SHA256.hash(data: zip)).base64EncodedString()
])
let envelope = try JSONSerialization.data(withJSONObject: [
    "payload": payload.base64EncodedString(),
    "signature": try key.signature(for: payload).base64EncodedString()
])
FileHandle.standardOutput.write(envelope)
