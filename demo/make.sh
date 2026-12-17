#!/bin/sh
# Renders the demo video into build/demo/. With a song as the argument: the short video cut to it.
# It draws the pet off screen: the running pet and
# its data are not touched.
set -e
cd "$(dirname "$0")/.."
mkdir -p build/demo
# Tools.swift holds the entry point of the app: the demo has its own.
swiftc -O -parse-as-library -module-name ClaudePet -target "$(uname -m)-apple-macos14.0" \
  $(ls Sources/*.swift | grep -v '^Sources/Tools.swift$') demo/*.swift -o build/demo/render
CLAUDE_PET_DATA="$(mktemp -d)"
export CLAUDE_PET_DATA
build/demo/render build/demo "$@"
