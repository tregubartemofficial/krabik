#!/bin/sh
# Builds the app for Apple Silicon and Intel and packs it into build/Krabik.dmg.
# With SIGN_IDENTITY, NOTARY_KEY (path of the .p8 file), NOTARY_KEY_ID and NOTARY_ISSUER it is also
# notarized by Apple, so it opens on other Macs without a warning.
set -e
cd "$(dirname "$0")"
ARCHS="arm64 x86_64" ./build.sh

DMG="build/Krabik.dmg"
"build/Krabik.app/Contents/MacOS/Krabik" --disk-image build/dmg-background.png
[ -x build/venv/bin/dmgbuild ] || {
  python3 -m venv build/venv
  build/venv/bin/pip install -q dmgbuild==2.0.0
}
rm -f "$DMG"
build/venv/bin/dmgbuild -s dmg-settings.py "Krabik" "$DMG"

if [ -n "$SIGN_IDENTITY" ]; then
  codesign --timestamp --sign "$SIGN_IDENTITY" "$DMG"
fi
if [ -n "$NOTARY_KEY" ]; then
  xcrun notarytool submit "$DMG" --key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" \
    --issuer "$NOTARY_ISSUER" --wait
  xcrun stapler staple "$DMG"
else
  echo "Not notarized: other Macs will block the first start"
fi
echo "Packed: $DMG"
