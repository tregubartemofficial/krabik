#!/bin/sh
# Checks everything without touching the running pet or its data:
# unit tests, the build, and every preview picture.
# The pictures go to a new temporary folder, so an old one can not pass by accident.
set -e
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
KRABIK_DATA="$(mktemp -d)"
export KRABIK_DATA
PET="build/Krabik.app/Contents/MacOS/Krabik"

if xcrun --find xctest >/dev/null 2>&1; then
  swift test --scratch-path build/tests
else
  echo "SKIPPED: unit tests need the full Xcode"
fi
./build.sh

failed=0
# The picture must exist, be readable, and not be blank.
check() {
  if [ ! -s "$OUT/$1.png" ]; then
    echo "FAIL $1: no picture"
    failed=1
  elif ! "$PET" --check-picture "$OUT/$1.png"; then
    echo "FAIL $1: blank or damaged"
    failed=1
  else
    echo "ok   $1"
  fi
}
shoot() {
  "$PET" "$2" "$OUT/$1.png" || echo "     $1: exit code $?"
  check "$1"
}

shoot poses --preview
shoot activities --preview-activities
shoot change --preview-change
shoot scarf --preview-scarf
shoot windows --preview-windows
shoot toys --preview-toys
shoot run --preview-run
for group in micro cursor code rare world; do
  GROUP=$group shoot "moments-$group" --preview-moments
done
shoot form --preview-form
shoot reader --preview-reader
shoot status --preview-status
REPLY="Hello from the smoke test" shoot chat --preview-chat
NEWS="A question" BUTTONS="Allow,Deny,Chat" shoot chat-buttons --preview-chat
BELOW=1 NEWS="A question" BUTTONS="Explain,Translate,Save,Dismiss" shoot chat-below --preview-chat
"$PET" --preview-tour "$OUT/tour.png" || echo "     tour: exit code $?"
for page in 1 2 3 4 5 6; do check "tour-$page"; done
"$PET" --preview-settings "$OUT/settings.png" || echo "     settings: exit code $?"
for tab in general scenes claude github health privacy; do check "settings-$tab"; done

echo "Pictures: $OUT"
if [ "$failed" = 0 ]; then echo "All checks passed"; else echo "Some checks failed"; exit 1; fi
