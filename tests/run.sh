#!/bin/zsh
# Compile le moteur avec ses tests et les lance (ffmpeg embarqué).
set -euo pipefail
cd "$(dirname "$0")/.."
./ffmpeg/build_ffmpeg.sh
T="$(mktemp -d)"
swiftc -swift-version 5 -target arm64-apple-macos14.0 Sources/Core/*.swift tests/main.swift -o "$T/tests"
"$T/tests" "$HOME/Library/Caches/mKVMP4-ffmpeg/out/bin"
rm -rf "$T"
