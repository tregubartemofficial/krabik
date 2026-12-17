#!/bin/sh
# Writes build/appcast.xml, where installed pets look for a new version, and build/notes.md.
# The update is signed with the key in SPARKLE_PRIVATE_KEY, or else with the one in the keychain.
set -e
cd "$(dirname "$0")"
DMG="build/Krabik.dmg"
SIGN="$(./sparkle.sh)/bin/sign_update"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
BASE="https://github.com/tregubartemofficial/krabik/releases"

# The part of CHANGELOG.md about this version.
awk -v v="## $VERSION" '$0 == v { on = 1; next } /^## / { on = 0 } on' CHANGELOG.md |
  sed '/./,$!d' >build/notes.md
[ -s build/notes.md ] || { echo "CHANGELOG.md has no section '## $VERSION'"; exit 1; }

if [ -n "$SPARKLE_PRIVATE_KEY" ]; then
  SIGNATURE=$(printf '%s' "$SPARKLE_PRIVATE_KEY" | "$SIGN" --ed-key-file - "$DMG")
else
  SIGNATURE=$("$SIGN" --account krabik "$DMG")
fi
case "$SIGNATURE" in *edSignature=*) ;; *) echo "No signature"; exit 1 ;; esac

cat >build/appcast.xml <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Krabik</title>
    <item>
      <title>Version $VERSION</title>
      <pubDate>$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
      <link>$BASE/tag/v$VERSION</link>
      <description sparkle:format="plain-text"><![CDATA[$(cat build/notes.md)]]></description>
      <enclosure url="$BASE/download/v$VERSION/Krabik.dmg" type="application/octet-stream" $SIGNATURE/>
    </item>
  </channel>
</rss>
XML
xmllint --noout build/appcast.xml
echo "Written: build/appcast.xml"
