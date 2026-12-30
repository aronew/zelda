#!/bin/bash
# Exports "Put Out the Light", the small game on the side, to build/dark. It has its own page and touches nothing of the big game's.
set -e; cd "$(dirname "$0")/.."; mkdir -p build/dark; touch build/.gdignore
godot --headless --export-release dark build/dark/index.html
gzip -9 -c build/dark/index.wasm > build/dark/index.wasm.gz
cp web/dark.jpg build/dark/
