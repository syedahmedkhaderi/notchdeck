
// Appended to MediaRemote.swift by build.sh. Only emit fields the panel displays.
let remote = MediaRemote.shared
var previousCover: Data?
while true {
    autoreleasepool {
        var row: [String: Any] = [:]
        if let info = remote.nowPlaying(timeout: 0.5),
           let title = info[MediaKeys.title] as? String, !title.isEmpty {
            let app = remote.sourceApplication()
            row["title"] = title
            row["artist"] = info[MediaKeys.artist] as? String ?? ""
            row["album"] = info[MediaKeys.album] as? String ?? ""
            row["source"] = app?.localizedName ?? "Now Playing"
            row["pid"] = app?.processIdentifier ?? 0
            row["duration"] = info[MediaKeys.duration] as? Double ?? 0
            row["position"] = info[MediaKeys.elapsed] as? Double ?? 0
            row["timestamp"] = (info["kMRMediaRemoteNowPlayingInfoTimestamp"] as? Date ?? Date()).timeIntervalSince1970
            row["rate"] = info[MediaKeys.rate] as? Double ?? (remote.isPlaying() ? 1 : 0)
            let cover = info[MediaKeys.artwork] as? Data
            if cover != previousCover {
                row["cover"] = cover?.base64EncodedString() ?? ""
                previousCover = cover
            }
        } else {
            previousCover = nil
        }
        var data = (try? JSONSerialization.data(withJSONObject: row)) ?? Data("{}".utf8)
        data.append(10)
        FileHandle.standardOutput.write(data)
    }
    Thread.sleep(forTimeInterval: 0.7)
}
