#!/bin/sh
set -e
cd "$(dirname "$0")"
TARGET="$HOME/Applications/Krabik.app"

if [ "$1" = "--uninstall" ]; then
  if [ -d "$TARGET" ]; then
    "$TARGET/Contents/MacOS/Krabik" --hooks remove
    "$TARGET/Contents/MacOS/Krabik" --login off
    pkill -x Krabik || true
    mv "$TARGET" "$HOME/.Trash/Krabik $(date +%s).app"
  fi
  echo "Moved to Trash. Notes stay in ~/PetNotes, memory in ~/Library/Application Support/Krabik."
  exit 0
fi

./build.sh
pkill -x Krabik || true
sleep 1
mkdir -p "$HOME/Applications"
if [ -d "$TARGET" ]; then mv "$TARGET" "$HOME/.Trash/Krabik $(date +%s).app"; fi
# The name before 2.1. Krabik takes over its data and hooks.
OLD="$HOME/Applications/Claude Pet.app"
if [ -d "$OLD" ]; then
  "$OLD/Contents/MacOS/ClaudePet" --login off
  pkill -x ClaudePet || true
  mv "$OLD" "$HOME/.Trash/Claude Pet $(date +%s).app"
fi
ditto "build/Krabik.app" "$TARGET"
"$TARGET/Contents/MacOS/Krabik" --hooks install
open "$TARGET"
echo "Installed: $TARGET"
