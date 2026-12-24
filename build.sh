#!/bin/bash
# Builds dist/Blobhaus.app and opens it. Needs macOS 14 and Xcode 16 or newer, or its command line tools.
set -euo pipefail
cd "$(dirname "$0")"

if ! xcode-select -p > /dev/null 2>&1; then
    echo "Blobhaus needs Apple's free command line tools. Install them from the window that opens, then run this again."
    xcode-select --install
    exit 1
fi

swift build -c release --product Blobhaus
swift build -c release --product blobhaus-memory

app=dist/Blobhaus.app
pkill -x Blobhaus || true
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
programs="$(swift build -c release --show-bin-path)"
cp "$programs/Blobhaus" "$programs/blobhaus-memory" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Meaning.model "$app/Contents/Resources/"
cp -R Resources/Sounds Resources/Music "$app/Contents/Resources/"
cp Resources/Blobhaus.icns "$app/Contents/Resources/"
codesign --force --sign - "$app/Contents/MacOS/blobhaus-memory"
codesign --force --sign - "$app"

echo "Built $app. Drag it to Applications to keep it."
open "$app"
