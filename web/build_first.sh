#!/bin/bash
# Exports the fresh start (the first area and two practice fights) to build/first. It has its own page; the first version keeps its own.
set -e; cd "$(dirname "$0")/.."; mkdir -p build/first; touch build/.gdignore
godot --headless --export-release first build/first/index.html
gzip -9 -n -c build/first/index.wasm > build/first/index.wasm.gz
# The page takes no file over 32 MB, so the game goes there packed and in two halves (web/first.html joins them)
gzip -9 -n -c build/first/index.pck > build/first/whole.gz; split -n 2 -d -a 1 --numeric-suffixes=1 build/first/whole.gz build/first/half; rm build/first/whole.gz
for i in 1 2; do mv build/first/half$i build/first/pack$i.pck.gz; done
cp web/first.jpg build/first/
