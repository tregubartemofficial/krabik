#!/bin/bash
# Installs the latest Krabik, or updates it:
#   curl -fsSL https://raw.githubusercontent.com/tregubartemofficial/krabik/main/get.sh | bash
# The app has no Apple notarization. macOS blocks such apps when a browser downloads them; installed
# from here it opens right away. Everything runs inside main, so a cut download does nothing.
set -euo pipefail

main() {
  local url="${KRABIK_DMG:-https://github.com/tregubartemofficial/krabik/releases/latest/download/Krabik.dmg}"
  local folder="${KRABIK_FOLDER:-}"
  if [ "$(uname)" != Darwin ] || [ "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]; then
    echo "Krabik needs macOS 14 or newer."
    exit 1
  fi
  if [ -z "$folder" ]; then
    folder=/Applications
    # Stay where it already is, and do not ask for a password.
    if [ -d "$HOME/Applications/Krabik.app" ] || [ ! -w /Applications ]; then
      folder="$HOME/Applications"
    fi
  fi

  work="$(mktemp -d)"
  trap 'hdiutil detach -quiet "$work/disk" 2>/dev/null || true; rm -rf "$work"' EXIT
  echo "Downloading Krabik..."
  curl -fL --progress-bar -o "$work/pet.dmg" "$url"
  mkdir "$work/disk"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/disk" "$work/pet.dmg"
  ditto "$work/disk/Krabik.app" "$work/Krabik.app"
  codesign --verify --deep --strict "$work/Krabik.app"

  local app="$folder/Krabik.app"
  mkdir -p "$folder"
  if [ -d "$app" ]; then
    pkill -f "^$app/Contents/MacOS/Krabik\$" || true
    sleep 1
    mv "$app" "$HOME/.Trash/Krabik $(date +%s).app"
  fi
  mv "$work/Krabik.app" "$app"
  [ -n "${KRABIK_NO_OPEN:-}" ] || open "$app"
  echo "Done! Krabik is in $folder. Look for 🐾 in the menu bar."
}

main "$@"
