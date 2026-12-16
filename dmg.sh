#!/bin/sh
# Builds the app for Apple Silicon and Intel and packs it into build/Claude-Pet-<version>.dmg.
set -e
cd "$(dirname "$0")"
ARCHS="arm64 x86_64" ./build.sh

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
DMG="build/Claude-Pet-$VERSION.dmg"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
ditto "build/Claude Pet.app" "$STAGE/Claude Pet.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -ov -volname "Claude Pet" -srcfolder "$STAGE" -format UDZO "$DMG"
echo "Packed: $DMG"
