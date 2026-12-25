#!/bin/bash
# Builds NotchDeck.app from the Swift sources.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/build/NotchDeck.app"
if [[ "${1:-}" == "--release" ]]; then
    APP="$ROOT/build/release/NotchDeck.app"
fi
SDK="$(xcrun --show-sdk-path --sdk macosx)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

SOURCES=$(find "$ROOT/Sources" -name '*.swift' | sort)

# shellcheck disable=SC2086
xcrun swiftc \
    -swift-version 5 \
    -O \
    -sdk "$SDK" \
    -target arm64-apple-macosx14.0 \
    -framework AppKit -framework SwiftUI -framework Combine \
    -framework AVFoundation -framework EventKit -framework IOKit \
    -framework CoreGraphics -framework UniformTypeIdentifiers \
    -o "$APP/Contents/MacOS/NotchDeck" \
    $SOURCES

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cp "$ROOT/Resources/UpdateKey.txt" "$APP/Contents/Resources/"
cp -R "$ROOT/Resources/Prayer" "$APP/Contents/Resources/"
cat "$ROOT/Sources/Services/MediaRemote.swift" "$ROOT/Resources/Playback.swift" > "$APP/Contents/Resources/Playback.swift"

# Sign with a stable identity when one is available: privacy permissions are tied
# to it, so they survive rebuilds (ad-hoc signatures do not).
IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(.*\)"/\1/p' | head -1)"
if [[ "${1:-}" != "--release" ]] && [ -n "$IDENTITY" ] && codesign --force --sign "$IDENTITY" "$APP" >/dev/null 2>&1; then
    echo "Signed with $IDENTITY"
else
    codesign --force --sign - "$APP" >/dev/null 2>&1
    echo "Signed ad-hoc"
fi
echo "Built $APP"

if [[ "${1:-}" == "--release" ]]; then
    cd "$ROOT"
    version=$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")
    number=$(plutil -extract CFBundleVersion raw "$APP/Contents/Info.plist")
    codesign --verify --strict --deep "$APP"
    ditto -c -k --keepParent --norsrc "$APP" build/release/NotchDeck.zip
    xcrun swift Tools/SignRelease.swift build/release/NotchDeck.zip "$version" "$number" > build/release/update.json
fi
