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

app=dist/Blobhaus.app
pkill -x Blobhaus || true
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Blobhaus" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Blobhaus.icns "$app/Contents/Resources/"
cp -R Resources/Art "$app/Contents/Resources/"
codesign --force --sign - "$app"

echo "Built $app. Drag it to Applications to keep it."
open "$app"
