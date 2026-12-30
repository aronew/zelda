#!/bin/bash
# Exports the fresh start (the first area and two practice fights) to build/first. It has its own page; the first version keeps its own.
set -e; cd "$(dirname "$0")/.."; mkdir -p build/first; touch build/.gdignore
godot --headless --export-release first build/first/index.html
gzip -9 -c build/first/index.wasm > build/first/index.wasm.gz
cp web/first.jpg build/first/
