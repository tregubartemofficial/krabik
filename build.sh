#!/bin/sh
set -e
cd "$(dirname "$0")"
APP="build/Claude Pet.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/icon.iconset
swiftc -O -parse-as-library Sources/*.swift -o "$APP/Contents/MacOS/ClaudePet"
cp /System/Library/Sounds/*.aiff "$APP/Contents/Resources/"
cp hooks.py "$APP/Contents/Resources/"
cp Info.plist "$APP/Contents/Info.plist"
"$APP/Contents/MacOS/ClaudePet" --icon build/icon.iconset
iconutil -c icns build/icon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "Built: $APP"
