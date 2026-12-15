#!/bin/sh
set -e
cd "$(dirname "$0")"
TARGET="$HOME/Applications/Claude Pet.app"

if [ "$1" = "--uninstall" ]; then
  python3 hooks.py remove
  if [ -d "$TARGET" ]; then
    "$TARGET/Contents/MacOS/ClaudePet" --login off
    pkill -x ClaudePet || true
    mv "$TARGET" "$HOME/.Trash/Claude Pet $(date +%s).app"
  fi
  echo "Moved to Trash. Notes stay in ~/PetNotes, memory in ~/Library/Application Support/ClaudePet."
  exit 0
fi

./build.sh
pkill -x ClaudePet || true
sleep 1
mkdir -p "$HOME/Applications"
if [ -d "$TARGET" ]; then mv "$TARGET" "$HOME/.Trash/Claude Pet $(date +%s).app"; fi
ditto "build/Claude Pet.app" "$TARGET"
python3 hooks.py install
open "$TARGET"
echo "Installed: $TARGET"
