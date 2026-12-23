"""What the road is made of: the share of the drawn sections between two metres, and what holds each gap.
   python tools/road_lab/cover.py out/da1.jsonl ... [--to=1480]"""
import json, sys
to = next((float(a[5:]) for a in sys.argv if a.startswith("--to=")), 1480.0) * 40
tot = [0.0, 0.0]; why = {}
for p in [a for a in sys.argv[1:] if not a.startswith("--")]:
    L = open(p, encoding="utf-8").read().split("\n")
    end = json.loads(L[-1] or L[-2])
    F = [json.loads(l) for l in L[1:] if l.startswith('{"f"')]
    F = [f for f in F if 70 * 40 <= f["px"] < to]
    secs = [(s["x0"], s["x1"], s["name"]) for s in end["secs"]]
    # (the guards' talk holds the distance: its road does not count)
    gaps, last = [], 70 * 40
    for a, b, n in secs + [(to, to, "")]:
        if a > last + 1 and last < to:
            gaps.append((last, min(a, to)))
        last = max(last, b)
    inside = sum(max(0, min(b, to) - max(a, 2800)) for a, b, n in secs)
    tot[0] += inside; tot[1] += to - 2800
    out = []
    for a, b in gaps:
        fr = [f for f in F if a <= f["px"] < b]
        r = {"talk": sum(f["talk"] for f in fr), "wisps": sum(1 for f in fr if f["fm"]), "boss": sum(1 for f in fr if f["boss"])}
        kinds = sorted({x[1] for f in fr for x in f["bx"]})
        w = max(r, key=r.get) if max(r.values()) > 0 else ("rest" if b - a < 1500 else "other")
        why[w] = why.get(w, 0) + b - a
        out.append(f"{a/40:.0f}-{b/40:.0f} {w}" + (f" {kinds}" if w == "other" else ""))
    print(p.split("/")[-1], f"{100*inside/(to-2800):.0f} %", " | ".join(out))
print(f"sections {100*tot[0]/tot[1]:.0f} %", {k: f"{100*v/tot[1]:.0f} %" for k, v in why.items()})
