#!/bin/bash
# Builds dist/web, the page to put on a server, and dist/Blobhaus.html, the same page as a single file.
# Needs Swift 6.1 with its WebAssembly SDK (github.com/swiftwasm/swift, release swift-wasm-6.1-RELEASE), ffmpeg, and Python 3.
set -euo pipefail
cd "$(dirname "$0")/.."

sdk="${SWIFT_WASM_SDK:-6.1-RELEASE-wasm32-unknown-wasi}"
build="${BUILD_FOLDER:-$PWD/.build/web}"
slim="$build/source"

# Foundation weighs 50 MB on the web, because it brings every language of the world along. The game only needs
# FoundationEssentials, so it is built from a copy that imports that instead.
rm -rf "$slim"
mkdir -p "$slim"
cp -R Sources Package.swift "$slim/"
sed -i.bak '/testTarget/d' "$slim/Package.swift"
find "$slim/Sources/BlobhausCore" -name '*.swift' -exec sed -i.bak $'s/^import Foundation$/import FoundationEssentials\\\nimport WASILibc/' {} +
find "$slim" -name '*.bak' -delete

# The usual stack of 64 KB is too small for a scene, and running over it breaks memory without a word. With --stack-first it would at least stop.
exports=()
for name in $(sed -n 's/^@_cdecl("\(.*\)")$/\1/p' Sources/BlobhausWeb/Exports.swift); do exports+=(-Xlinker "--export=$name"); done
swift build -c release --package-path "$slim" --scratch-path "$build" --swift-sdk "$sdk" --product BlobhausWeb \
    -Xcc -msimd128 -Xswiftc -Xclang-linker -Xswiftc -mexec-model=reactor -Xlinker --strip-all \
    -Xlinker -z -Xlinker stack-size=8388608 -Xlinker --stack-first -Xlinker --global-base=8392704 "${exports[@]}"

mkdir -p dist/web
cp "$build/release/BlobhausWeb.wasm" dist/web/game.wasm
if command -v wasm-opt > /dev/null; then
    wasm-opt -O2 --enable-simd --enable-bulk-memory --enable-sign-ext --enable-mutable-globals --enable-nontrapping-float-to-int dist/web/game.wasm -o dist/web/game.wasm
fi
python3 Web/pack.py
