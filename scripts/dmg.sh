#!/bin/sh
# Wraps build/CmdPad.app in a DMG with an Applications shortcut. Usage: scripts/dmg.sh [version]
set -e
cd "$(dirname "$0")/.."
VERSION=${1:-0.0.0}
STAGE=build/dmg
rm -rf "$STAGE" && mkdir -p "$STAGE"
cp -R build/CmdPad.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "build/CmdPad-$VERSION.dmg"
hdiutil create -volname "CmdPad" -srcfolder "$STAGE" -fs HFS+ -ov -format UDZO "build/CmdPad-$VERSION.dmg" >/dev/null 2>&1 || hdiutil create -volname "CmdPad" -srcfolder "$STAGE" -fs HFS+ -ov -format UDZO "build/CmdPad-$VERSION.dmg" >/dev/null
rm -rf "$STAGE"
echo "Built build/CmdPad-$VERSION.dmg"
