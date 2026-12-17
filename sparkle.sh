#!/bin/sh
# Downloads Sparkle, which installs the updates, and prints its folder. The checksum is pinned.
set -e
cd "$(dirname "$0")"
VERSION=2.11.0
SHA256=34940e60a4f8a0b1c3bcbb8a6ecc15a0708b55d0b667e9a3bfc732df354bb89e
DIR="$PWD/build/sparkle-$VERSION"
if [ ! -d "$DIR" ]; then
  mkdir -p build
  NEW="$(mktemp -d "$PWD/build/sparkle.XXXXXX")"
  trap 'rm -rf "$NEW"' EXIT
  curl -fsSL -o "$NEW/sparkle.tar.xz" \
    "https://github.com/sparkle-project/Sparkle/releases/download/$VERSION/Sparkle-$VERSION.tar.xz"
  echo "$SHA256  $NEW/sparkle.tar.xz" | shasum -a 256 -c - >&2
  mkdir "$NEW/files"
  tar -xf "$NEW/sparkle.tar.xz" -C "$NEW/files"
  mv "$NEW/files" "$DIR"
fi
echo "$DIR"
