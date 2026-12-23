# Road lab

Measures the drawn roads (the forest, Histoire's level 1, and the dungeon, its level 3) without playing them: is there always a way through, how often does
he press, how long does he wait, how many ways are open, how many blows do a good and an average player take.

1. `sections.py` draws the sections, one sign per beat; `draw.py --write` turns them into `reglages/foret.txt`.
2. `sections.sh [part of a name]` runs each section alone over a whole run, at every speed (about 10 s).
3. `run.sh 8 --secs` records 8 whole roads and measures them (about 10 s); `--full` prints each road.

The dungeon: `sections_donjon.py` -> `reglages/donjon.txt` with `UP=flight,sphere bash donjon.sh [part of a name]`,
then `resume.sh` (the table again, and where the good player is hurt). Whole roads:
`METRES=2000 bash run.sh 6 --biome=3 --up=sphere,flight --to=1480 --secs`, then `python cover.py out/r*.jsonl` (the
share of the road the sections make, and what holds each gap).

`dump_road.gd` records a road frame by frame in `out/` (not in git); `lab.mjs` searches every way to play it.
`lab.mjs FILE --plan=up|low --route=OUT` writes the presses of a run for the bench (`--route=`), to film it.

Read in the table: `murs` (nobody passes: must be 0), `pièges` (lost long before the blow), `bonB/bonH/moyB/moyH`
(blows per pass: a good or an average player, taking the low or the high way), `att%` (time spent waiting more
than 1.5 s), `frol` (near misses per minute).
