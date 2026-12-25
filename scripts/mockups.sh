#!/bin/sh
# Regenerates docs/*.png and docs/demo.gif from the app's own views. Needs ffmpeg for the GIF.
set -e
cd "$(dirname "$0")/.."
mkdir -p build docs
cp scripts/mockups.swift build/mockups_main.swift
rm -f build/mockups
swiftc -O Sources/MacPad/Config.swift Sources/MacPad/HoldKey.swift Sources/MacPad/Layout.swift Sources/MacPad/Shapes.swift Sources/MacPad/Overlay.swift Sources/MacPad/Mirror.swift Sources/MacPad/Runner.swift Sources/MacPad/ScreenDraw.swift build/mockups_main.swift -o build/mockups 2>&1 | grep -v "xcrun\|PlatformPath" || true
test -x build/mockups || { echo "mockups.swift failed to compile"; exit 1; }
build/mockups
ffmpeg -v error -y -framerate 12 -i build/gif/f%03d.png -vf "split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer" docs/demo.gif
echo "docs/demo.gif"
