#!/bin/bash
# Each section of reglages/foret.txt alone, again and again over a whole run (every speed): one line each.
#   tools/road_lab/sections.sh [a part of the name]
#   FILE=donjon EX="--biome=3 --up=sphere" tools/road_lab/sections.sh     the dungeon's, with the ball
G="C:/Users/Buly/AppData/Local/Programs/Godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe"
cd "$(dirname "$0")/../.." || exit 1
O=tools/road_lab/out; rm -f $O/s_*.jsonl; i=0
while IFS= read -r n; do
  i=$((i+1))
  ( "$G" --headless --path . -s tools/road_lab/dump_road.gd -- --bac --record --mode=story --seed=1 --metres=${METRES:-1300} $EX --section="$n" --out="res://$O/s_$(printf %02d $i).jsonl" > "$O/s_$i.log" 2>&1 ) &
  while [ "$(jobs -rp | wc -l)" -ge 12 ]; do sleep 0.1; done
done < <(grep '^\[' reglages/${FILE:-foret}.txt | tr -d '\r' | sed 's/^\[\(.*\)\].*/\1/' | grep -i -- "${1:-}")
wait
node tools/road_lab/lab.mjs $O/s_*.jsonl --only-sections --to=$((${METRES:-1300} - 20)) "${@:2}"
