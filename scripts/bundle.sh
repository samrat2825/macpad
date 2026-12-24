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
# Signs with $CODESIGN_IDENTITY, else the local "MacPad Dev" identity from scripts/dev-cert.sh, else ad-hoc.
# A stable identity keeps the Accessibility grant across rebuilds; ad-hoc loses it every build.
if [ -z "$CODESIGN_IDENTITY" ] && security find-identity -v -p codesigning 2>/dev/null | grep -q "MacPad Dev"; then CODESIGN_IDENTITY="MacPad Dev"; fi
codesign --force --sign "${CODESIGN_IDENTITY:--}" "$APP"
echo "Signed as: ${CODESIGN_IDENTITY:-ad-hoc}"
echo "Built $APP ($VERSION)"
