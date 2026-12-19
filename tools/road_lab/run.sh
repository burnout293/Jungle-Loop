#!/bin/bash
# Road lab, all at once: records N roads of Histoire's forest, then measures them.
#   tools/road_lab/run.sh 8 [--secs] [--section=NAME]
G="C:/Users/Buly/AppData/Local/Programs/Godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe"
cd "$(dirname "$0")/../.." || exit 1
N=${1:-6}; shift; EX=(); LAB=()
for a in "$@"; do case "$a" in --section=*|--mode=*|--up=*|--biome=*) EX+=("$a");; *) LAB+=("$a");; esac; done
F=()
for s in $(seq 1 "$N"); do
  "$G" --headless --path . -s tools/road_lab/dump_road.gd -- --bac --record --mode=story --seed=$s --metres=${METRES:-1420} "${EX[@]}" --out="res://tools/road_lab/out/${TAG:-r}$s.jsonl" > "tools/road_lab/out/${TAG:-r}$s.log" 2>&1 &
  F+=("tools/road_lab/out/${TAG:-r}$s.jsonl")
done; wait
grep -l "ERROR\|error" tools/road_lab/out/${TAG:-r}*.log
node tools/road_lab/lab.mjs "${F[@]}" "${LAB[@]}"
