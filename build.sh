#!/bin/sh
set -e
cd "$(dirname "$0")"
APP="build/Claude Pet.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/icon.iconset
# This Mac's processor only; dmg.sh asks for both.
slices=""
for arch in ${ARCHS:-$(uname -m)}; do
  swiftc -O -parse-as-library -module-name ClaudePet -target "$arch-apple-macos14.0" Sources/*.swift -o "build/ClaudePet-$arch"
  slices="$slices build/ClaudePet-$arch"
done
lipo -create $slices -output "$APP/Contents/MacOS/ClaudePet"
rm $slices
cp /System/Library/Sounds/*.aiff "$APP/Contents/Resources/"
cp hooks.py "$APP/Contents/Resources/"
cp Info.plist "$APP/Contents/Info.plist"
"$APP/Contents/MacOS/ClaudePet" --icon build/icon.iconset
iconutil -c icns build/icon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "Built: $APP"
