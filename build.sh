#!/bin/sh
set -e
cd "$(dirname "$0")"
swiftc -O -parse-as-library ClaudePet.swift Activities.swift -o ClaudePet
echo "Built. Run: ./ClaudePet &"
