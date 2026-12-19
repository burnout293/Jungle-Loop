# Draws reglages/foret.txt's sections from beats (easier to keep fair than typing spaces), or donjon.txt's.
#   python tools/road_lab/draw.py [donjon]   shows them; --write puts them in the file (its head is kept)
#
# One column = 0.1 s. Each lane is a string, one sign per beat of B columns:
#   H h Y r S C x M D   a thing there (the file's own signs)    .   nothing
#   w   brambles on the ground, from 4 columns before the beat to 4 after (beats side by side: one patch)
#   {   (floor 2) a walkway that begins where the mushroom of that beat, on the ground, throws him
#   walkways (floors 1 and 2): "=" a plain piece, "G" the same with a gem, "<" it begins just after the beat (a
#   climb pressed for that beat lands on it), ">" it ends just after the beat (he falls over what lies below),
#   "|" it is cut at the beat (hop, or fall), " " no walkway
# The dungeon: `vault`, floor 2 again, but a vault: a floor on top, a ceiling below, a rail for the ball under it.
#   s   a short bed of spikes (3 columns: a tap clears it), on any floor; w closes the way on foot
#   W A a cracked wall, a portcullis out of the floor (lane g, under a vault); lane `rail`: V a portcullis from the
#   vault, v a strip of spikes under it. The coins under a vault show the ball's way by themselves.
# Why it is always fair (tap: 0.69 s in the air, 141 high; full press: the floor above after 0.68 s):
#   a jump over a thing at b is pressed from b - 5 to b - 2, and lands from b + 2 to b + 5. A thing on the walkway
#   above must not be over his head then, nor where a climb lands: so the things of a floor fall BETWEEN those of
#   the floor below (even beats: ground and second floor; odd beats: first floor). On the ground at an odd beat:
#   "r" (do not jump), or "H" when the walkway above is bare or has an "r" (a tap only).
import sys

FILE = "donjon" if "donjon" in sys.argv else "foret"
S = []
def sec(name, level, B, g, one="", two="", frm=0, start=4, coins=True, vault="", rail="", link=False):
    n = max(len(g), len(one), len(two), len(vault), len(rail))
    at = lambda k: start + k * B
    rows = []
    def lane(text, f):
        things, ways, a = {}, [], None
        def put(c, ch):
            if c >= 0 and c not in things:
                things[c] = ch
        for k, ch in enumerate(text):
            b = at(k)
            if f and ch not in "<{ ":
                if a is None:
                    a = b - B // 2
            if ch == "<":
                a = b + 1
            elif ch == "{":
                a = b + 5
            elif ch == ">":
                ways.append((a, b + 1)); a = None
            elif ch == "|":
                ways.append((a, b - 1)); a = b + 2
            elif ch == " " and a is not None:
                ways.append((a, b - B + B // 2 + 1)); a = None
            if ch in "HhYrSCxMDWA":
                put(b, ch)
            if ch in "Tt":                                                   # a pipe: 12 columns from its mouth
                for c in range(b, b + 12):
                    things[c] = ch
            if ch == "s":
                for c in (b - 1, b, b + 1):
                    put(c, "w")
            if ch == "w":
                for c in range(b - 4, b + 5):
                    put(c, "w")
        if a is not None:
            ways.append((a, at(len(text) - 1) + B // 2 + 1))
        if coins:
            for k, ch in enumerate(text):
                b, nx = at(k), text[k + 1] if k + 1 < len(text) else " "
                if ch == "G":
                    put(b, "G")
                if f and ch != " " and nx not in " " and ch not in ">{":          # between two beats, up there
                    m = b + B // 2 + 1
                    for c in (m - 2, m, m + 2) if B >= 9 else (m - 1, m + 1):
                        if any(p <= c < q for p, q in ways + ([(a, 999)] if a else [])):
                            put(c, "o")
                if not f and ch == "r":
                    put(b - 1, "o"); put(b + 1, "o")
        return things, ways
    L = [lane(g, 0), lane(one, 1), lane(two, 2)]
    V = lane(vault, 2)
    for f, text in ((1, one), (2, two), (2, vault)):                                     # the climbs, shown in coins
        for k, ch in enumerate(text):
            if ch == "<":
                L[f - 1][0].setdefault(at(k) - 3, "/")
    under = {}                                                               # the ball's side of a vault
    roof = lambda c: any(p <= c < q for p, q in V[1])
    for k in range(n):
        b, low, high = at(k), g[k:k + 1], rail[k:k + 1]
        if high == "V":
            under[b] = "V"
        if high == "v":
            for c in range(b - 2, b + 3):
                under[c] = "v"
        if coins and roof(b) and low in tuple("Aw") and high in ("", ".", " "):
            for c in (b - 2, b, b + 2):
                if roof(c):
                    under.setdefault(c, "U" if c == b and k % 4 == 0 else "u")
        if coins and high in tuple("Vv"):
            for c in (b - 2, b, b + 2):
                L[0][0].setdefault(c, "o")
    if FILE == "donjon":                                                     # room at its end for who leaves it up there
        down = max([q + 6 for _, q in L[2][1] + V[1]] + [q + 3 for _, q in L[1][1]] + [0])
        if down > max(max(t, default=0) + 1 for t in (L[0][0], L[1][0], L[2][0], V[0], under)):
            L[0][0].setdefault(down - 1, ".")
    for p, q in V[1]:                                                        # what would not be fair under a vault
        low = sorted(c for c, ch in L[0][0].items() if ch in "HWAwD")
        for c in low:
            if q - 3 < c < q + 7:
                print(f"! {name}: '{L[0][0][c]}' column {c}, the vault ends at {q}", file=sys.stderr)
        first = next((c for c in low if c >= p + 8), None)
        if first is not None and L[0][0][first] != "H" and first < p + 19:
            print(f"! {name}: '{L[0][0][first]}' column {first}, too soon after the vault begins ({p})", file=sys.stderr)
    out = []
    if V[0]:
        out.append("2. " + "".join(V[0].get(c, " ") for c in range(max(V[0]) + 1)))
    if V[1]:
        out.append("2# " + "".join("#" if roof(c) else " " for c in range(max(q for _, q in V[1]))))
    for f in (2, 1, 0):
        if f == 0 and under:
            out.append("0. " + "".join(under.get(c, " ") for c in range(max(under) + 1)))
        th, ways = L[f]
        if th:
            out.append(f"{f}. " + "".join(th.get(c, " ") for c in range(max(th) + 1)))
        if ways:
            end = max(q for _, q in ways)
            out.append(f"{f}= " + "".join("=" if any(p <= c < q for p, q in ways) else " " for c in range(end)))
    # its last column: just after its last beat
    last = at(n - 1) + 4
    for i, r in enumerate(out):
        if r[1] == ".":
            out[i] = r
    S.append((name, level, frm, out, last, link))

exec(open(__file__.replace("draw.py", "sections.py" if FILE == "foret" else "sections_donjon.py"), encoding="utf-8").read())
out = []
for name, level, frm, rows, last, link in S:
    out += [f"[{name}]", f"niveau {level}"] + ([f"de {frm}"] if frm else []) + (["raccord"] if link else []) + rows + [""]
text = "\n".join(out)
if "--write" in sys.argv:
    p = __file__.replace("\\", "/").rsplit("/tools/", 1)[0] + f"/reglages/{FILE}.txt"
    old = open(p, encoding="utf-8").read()
    open(p, "w", encoding="utf-8", newline="\n").write(old[:old.index("\n[") + 1] + text)
else:
    sys.stdout.reconfigure(encoding="utf-8")
    print(text)
