# NotchDeck

A minimal MacBook notch panel. Hover the notch and it drops open with music, prayer times, calendar, memory, battery, display brightness and a camera mirror.

## Download and update

[Download NotchDeck for Apple Silicon](https://github.com/syedahmedkhaderi/notchdeck/releases/latest/download/NotchDeck.zip) · macOS 14 or later

Quit the old app, unzip and move NotchDeck.app into a writable Applications folder. The public build is ad-hoc signed and is not notarized. macOS may block first launch or request fresh permissions. See [Apple’s guidance](https://support.apple.com/en-us/102445).

Versions before 1.1.0 need this manual installation once. From 1.1.0 onward, open the sliders icon in the panel. Settings checks the latest stable GitHub Release when opened, at most once every five minutes unless you click to check again. When available, click **Update & Restart**. Only published releases are installed. The updater verifies the signed manifest, archive digest, app identity, code signature and build number before replacing the app. No GitHub account is needed.

### First launch

On the first launch of 1.2.0 or later, choose whether to start at login and which widgets can request access. All options are optional. Click Done or close the window to skip. Return through **Settings → Login & Permissions** at any time.

- Start at Login uses macOS Login Items. If approval is pending, click Review.
- Calendar uses full calendar access to display today’s events. Mirror uses camera access only when opened.
- Accessibility supports the YouTube Music fallback. macOS may separately request Automation when Spotify is used.

![Deck](docs/deck.png)
![Settings](docs/settings.png)

- Customize from the panel: show, hide and reorder widgets, pick an accent colour, and choose the clock format.
- Music follows the active macOS Now Playing session, including browser media. Click the title to bring the source app forward. Transport controls depend on what the app supports.
- While the player is visible, a bundled script runs under /usr/bin/swift (Xcode or Command Line Tools) to read the private MediaRemote framework. System updates can change access. Without session data, the panel falls back to YouTube Music and Spotify. The Like button is available only through the YouTube Music fallback.
- Uses no CPU while closed; hidden widgets never run.

## Build

    ./build.sh && open build/NotchDeck.app

Needs macOS 14+ on Apple Silicon.

## Prayer

Select Doha or Chennai in the panel. The clock and today's five prayer times use the selected city's time zone. The ring tracks the interval between prayers. After Isha, the countdown points to tomorrow's Fajr while the row still shows today. The sunrise icon shows today's sunrise. City and Chennai Asr choices are saved locally. Use Customize to move or hide the widget.

- Doha uses the [Qatar Calendar House perpetual timetable transcription](https://github.com/osamaalassiry/TaqweemQatar) under the included MIT license. February 29 is interpolated between February 28 and March 1. Compare with [Qatar Awqaf](https://www.islam.gov.qa/) for any revisions.
- Chennai uses Adhan 4.4.6 at 13.0827° N, 80.2707° E, Karachi 18°/18°, with the library's one-minute Dhuhr adjustment. Tap Shafi or Hanafi to change Asr. The offline table covers 2025–2036 including buffer years. Extend the upper bound in Tools/chennai.cjs before 2036 ends. These are prayer start times and can differ from mosque timetables and iqamah.

To regenerate Chennai and check 2026–2035 across both cities and Asr choices, run from the repository root.

    work=$(mktemp -d)
    npm install --prefix "$work" --ignore-scripts adhan@4.4.6
    NODE_PATH="$work/node_modules" node Tools/chennai.cjs > Resources/Prayer/Chennai.csv
    swiftc Sources/Services/PrayerSchedule.swift Tests/PrayerTests.swift -o "$work/test"
    "$work/test"


## Publishing updates

Keep the private Ed25519 signing key and a secure backup outside Git. The public verification key is Resources/UpdateKey.txt. The signing tool uses ~/Library/Application Support/NotchDeck Signing/release.key. Never regenerate this key for an existing release channel. A new key requires a manual upgrade.

1. Increase CFBundleVersion and set CFBundleShortVersionString to a new three-part version in Resources/Info.plist.
2. Run the commands below on the signing Mac. Run the prayer tests as well.
3. Push the tested commit and publish both files together on a stable GitHub Release tagged with v followed by the exact version. Use build/release/NotchDeck.zip and build/release/update.json. Keep the filenames unchanged.
4. Run build/test-release --live to verify the published assets.

    ```sh
    ./build.sh --release
    swiftc Sources/Services/ReleaseInstaller.swift Tests/ReleaseTests.swift -o build/test-release
    build/test-release
    ```
