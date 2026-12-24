#!/bin/sh
# Builds MacPad.app into build/. Usage: scripts/bundle.sh [version]
set -e
cd "$(dirname "$0")/.."
VERSION=${1:-0.0.0}
swift build -c release
APP=build/MacPad.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/MacPad "$APP/Contents/MacOS/"
mkdir -p "$APP/Contents/Resources" && cp Assets/AppIcon.icns "$APP/Contents/Resources/"
sed "s/__VERSION__/$VERSION/g" Info.plist > "$APP/Contents/Info.plist"
# Ad-hoc signature. Set CODESIGN_IDENTITY to a Developer ID to sign for distribution.
codesign --force --sign "${CODESIGN_IDENTITY:--}" "$APP"
echo "Built $APP ($VERSION)"
