#!/bin/bash
# Builds a ground that comes in parts (art/levels/<name>.py with PARTS), all parts at once: build_parts.sh lowlight [python]
cd "$(dirname "$0")/../.."; py=${2:-python3}; log=$(mktemp -d); n=$($py -c "import sys; sys.path.insert(0,'art/levels'); import importlib; print(len(importlib.import_module('$1').PARTS))"); pids=()
$py art/blender/build_area.py $1 data > $log/data 2>&1 & pids+=($!)
for ((i=0; i<n; i++)); do $py art/blender/build_area.py $1 $i > $log/$i 2>&1 & pids+=($!); done
bad=0; for p in ${pids[@]}; do wait $p || bad=1; done
grep -hv "INFO\|^$" $log/* | grep -a "OK\|PROVED\|cannot\|can be\|no way\|lost\|Error\|error\|line " ; exit $bad
