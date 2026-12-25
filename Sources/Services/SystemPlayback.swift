import AppKit

/// The compiled app may receive no metadata even when the Swift interpreter
/// can read the active Now Playing session. Run one reader per panel opening.
final class SystemPlayback {
    private var process: Process?
    private var cover: NSImage?

    private struct Sample: Decodable {
        let title, artist, album, source: String
        let pid: Int32
        let duration, position, timestamp, rate: Double
        let cover: Data?
    }

    func start(_ update: @escaping (NowPlaying?) -> Void) {
        guard process == nil,
              let script = Bundle.main.url(forResource: "Playback", withExtension: "swift"),
              FileManager.default.isExecutableFile(atPath: "/usr/bin/swift") else { return }
        let reader = Process()
        reader.executableURL = URL(fileURLWithPath: "/usr/bin/swift")
        reader.arguments = [script.path]
        let pipe = Pipe()
        reader.standardOutput = pipe
        reader.standardError = FileHandle.nullDevice
        do { try reader.run() } catch { return }
        process = reader
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var buffer = Data()
            while true {
                let chunk = pipe.fileHandleForReading.availableData
                if chunk.isEmpty { break }
                buffer.append(chunk)
                while let end = buffer.firstIndex(of: 10) {
                    let sample = try? JSONDecoder().decode(Sample.self, from: buffer[..<end])
                    buffer.removeSubrange(...end)
                    DispatchQueue.main.async {
                        guard let self, self.process === reader else { return }
                        update(self.track(sample))
                    }
                }
            }
            DispatchQueue.main.async {
                guard let self, self.process === reader else { return }
                self.process = nil
                self.cover = nil
                update(nil)
            }
        }
    }

    func stop() {
        if let process, process.isRunning { process.terminate() }
        process = nil
        cover = nil
    }

    private func track(_ sample: Sample?) -> NowPlaying? {
        guard let sample else { cover = nil; return nil }
        if let data = sample.cover { cover = NSImage(data: data) }
        var track = NowPlaying()
        track.source = .system(sample.source, sample.pid)
        track.title = sample.title
        track.artist = sample.artist
        track.album = sample.album
        track.duration = max(0, sample.duration)
        track.playbackRate = sample.rate
        track.isPlaying = sample.rate > 0
        let age = max(0, Date().timeIntervalSince1970 - sample.timestamp)
        track.position = max(0, sample.position + age * sample.rate)
        if track.duration > 0 { track.position = min(track.duration, track.position) }
        track.artwork = cover
        return track
    }
}
