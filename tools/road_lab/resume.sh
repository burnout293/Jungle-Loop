#!/bin/bash
# The lab's table again on the roads already written (tools/road_lab/out/s_*.jsonl), and where the good player is hurt.
cd "$(dirname "$0")/../.." || exit 1
D=$(mktemp); node tools/road_lab/lab.mjs tools/road_lab/out/s_*.jsonl --only-sections --to=${1:-1580} --v > "$D"
grep '│' "$D" | cut -c1-210; grep '^   ' "$D" | grep 'bon,' | grep '0\.[1-9]\|0\.0[6-9]' | cut -c1-170; grep 'pièges \[\[' "$D" | cut -c1-200; rm "$D"
