#!/bin/sh
# Builds build/Krabik.app. SIGN_IDENTITY="Developer ID Application: ..." signs it for other Macs;
# without it the signature is ad hoc, which is enough for this one.
set -e
cd "$(dirname "$0")"
APP="build/Krabik.app"
SPARKLE="$(./sparkle.sh)"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks" build/icon.iconset
# This Mac's processor only; dmg.sh asks for both.
slices=""
for arch in ${ARCHS:-$(uname -m)}; do
  swiftc -O -parse-as-library -module-name Krabik -target "$arch-apple-macos14.0" \
    -F "$SPARKLE" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
    Sources/*.swift -o "build/Krabik-$arch"
  slices="$slices build/Krabik-$arch"
done
lipo -create $slices -output "$APP/Contents/MacOS/Krabik"
rm $slices
ditto "$SPARKLE/Sparkle.framework" "$APP/Contents/Frameworks/Sparkle.framework"
# Only sandboxed apps need these.
rm -rf "$APP/Contents/Frameworks/Sparkle.framework/XPCServices" \
  "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/XPCServices"
cp "$SPARKLE/LICENSE" "$APP/Contents/Resources/Sparkle-LICENSE.txt"
cp Info.plist "$APP/Contents/Info.plist"
# One version to change: updates compare CFBundleVersion.
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
/usr/libexec/PlistBuddy -c "Set CFBundleVersion $VERSION" "$APP/Contents/Info.plist"

sign() {
  if [ -n "$SIGN_IDENTITY" ]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$@"
  else
    codesign --force --sign - "$@"
  fi
}
FRAMEWORK="$APP/Contents/Frameworks/Sparkle.framework"
sign "$FRAMEWORK/Versions/B/Autoupdate"
sign "$FRAMEWORK/Versions/B/Updater.app"
sign "$FRAMEWORK"
# The app draws its own icon, so it has to run once before the last signature.
sign "$APP"
"$APP/Contents/MacOS/Krabik" --icon build/icon.iconset
iconutil -c icns build/icon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
sign --entitlements Krabik.entitlements "$APP"
codesign --verify --deep --strict "$APP"
echo "Built: $APP"
