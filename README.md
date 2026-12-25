# NotchDeck

A minimal MacBook notch panel. Hover the notch and it drops open with music, calendar, memory, battery, display brightness and a camera mirror.

![Deck](docs/deck.png)
![Settings](docs/settings.png)

- Customize from the panel: show, hide and reorder widgets, pick an accent colour, and choose the clock format.
- Music follows the active macOS Now Playing session, including browser media. Click the title to bring the source app forward. Transport controls depend on what the app supports.
- While the player is visible, a bundled script runs under /usr/bin/swift (Xcode or Command Line Tools) to read the private MediaRemote framework. System updates can change access. Without session data, the panel falls back to YouTube Music and Spotify. The Like button is available only through the YouTube Music fallback.
- Uses no CPU while closed; hidden widgets never run.

## Build

    ./build.sh && open build/NotchDeck.app

Needs macOS 14+ on Apple Silicon. On first use, grant Accessibility (music), Calendar and Camera access.
