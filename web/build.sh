#!/bin/bash
# Exports the browser build to build/web and compresses the engine.
set -e; cd "$(dirname "$0")/.."; mkdir -p build/web; touch build/.gdignore
godot --headless --export-release Web build/web/index.html
gzip -9 -c build/web/index.wasm > build/web/index.wasm.gz; rm build/web/index.wasm
cp web/poster.jpg build/web/
