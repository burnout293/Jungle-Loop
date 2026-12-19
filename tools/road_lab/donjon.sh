#!/bin/bash
# The dungeon's sections, each alone, from 440 to 1040 u/s, with the ball:  tools/road_lab/donjon.sh [a part of the name] [--v]
cd "$(dirname "$0")/../.." || exit 1
python tools/road_lab/draw.py donjon --write
METRES=1600 FILE=donjon EX="--biome=3 --up=${UP:-sphere}" bash tools/road_lab/sections.sh "$@"
