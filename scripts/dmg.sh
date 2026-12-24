#!/bin/sh
# Wraps build/MacPad.app in a DMG with an Applications shortcut. Usage: scripts/dmg.sh [version]
set -e
cd "$(dirname "$0")/.."
VERSION=${1:-0.0.0}
STAGE=build/dmg
rm -rf "$STAGE" && mkdir -p "$STAGE"
cp -R build/MacPad.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "build/MacPad-$VERSION.dmg"
hdiutil create -volname "MacPad" -srcfolder "$STAGE" -fs HFS+ -ov -format UDZO "build/MacPad-$VERSION.dmg" >/dev/null 2>&1 || hdiutil create -volname "MacPad" -srcfolder "$STAGE" -fs HFS+ -ov -format UDZO "build/MacPad-$VERSION.dmg" >/dev/null
rm -rf "$STAGE"
echo "Built build/MacPad-$VERSION.dmg"
