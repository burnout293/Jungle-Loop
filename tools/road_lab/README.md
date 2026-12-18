# Road lab

Measures the forest's road (Histoire, level 1) without playing it: is there always a way through, how often does
he press, how long does he wait, how many ways are open, how many blows do a good and an average player take.

1. `sections.py` draws the sections, one sign per beat; `draw.py --write` turns them into `reglages/foret.txt`.
2. `sections.sh [part of a name]` runs each section alone over a whole run, at every speed (about 10 s).
3. `run.sh 8 --secs` records 8 whole roads and measures them (about 10 s); `--full` prints each road.

`dump_road.gd` records a road frame by frame in `out/` (not in git); `lab.mjs` searches every way to play it.
`lab.mjs FILE --plan=up|low --route=OUT` writes the presses of a run for the bench (`--route=`), to film it.

Read in the table: `murs` (nobody passes: must be 0), `pièges` (lost long before the blow), `bonB/bonH/moyB/moyH`
(blows per pass: a good or an average player, taking the low or the high way), `att%` (time spent waiting more
than 1.5 s), `frol` (near misses per minute).
