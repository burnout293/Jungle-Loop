# Draws reglages/foret.txt's sections from beats (easier to keep fair than typing spaces).
#   python tools/road_lab/draw.py            shows them; --write puts them in the file (its head is kept)
#
# One column = 0.1 s. Each lane is a string, one sign per beat of B columns:
#   H h Y r S C x M D   a thing there (the file's own signs)    .   nothing
#   w   brambles on the ground, from 4 columns before the beat to 4 after (beats side by side: one patch)
#   {   (floor 2) a walkway that begins where the mushroom of that beat, on the ground, throws him
#   walkways (floors 1 and 2): "=" a plain piece, "G" the same with a gem, "<" it begins just after the beat (a
#   climb pressed for that beat lands on it), ">" it ends just after the beat (he falls over what lies below),
#   "|" it is cut at the beat (hop, or fall), " " no walkway
# Why it is always fair (tap: 0.69 s in the air, 141 high; full press: the floor above after 0.68 s):
#   a jump over a thing at b is pressed from b - 5 to b - 2, and lands from b + 2 to b + 5. A thing on the walkway
#   above must not be over his head then, nor where a climb lands: so the things of a floor fall BETWEEN those of
#   the floor below (even beats: ground and second floor; odd beats: first floor). On the ground at an odd beat:
#   "r" (do not jump), or "H" when the walkway above is bare or has an "r" (a tap only).
import sys

S = []
def sec(name, level, B, g, one="", two="", frm=0, start=4, coins=True):
    n = max(len(g), len(one), len(two))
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
            if ch in "HhYrSCxMD":
                put(b, ch)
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
    for f, text in ((1, one), (2, two)):                                     # the climbs, shown in coins
        for k, ch in enumerate(text):
            if ch == "<":
                L[f - 1][0].setdefault(at(k) - 3, "/")
    out = []
    for f in (2, 1, 0):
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
    S.append((name, level, frm, out, last))

exec(open(__file__.replace("draw.py", "sections.py"), encoding="utf-8").read())
out = []
for name, level, frm, rows, last in S:
    out += [f"[{name}]", f"niveau {level}"] + ([f"de {frm}"] if frm else []) + rows + [""]
text = "\n".join(out)
if "--write" in sys.argv:
    p = __file__.replace("\\", "/").rsplit("/tools/", 1)[0] + "/reglages/foret.txt"
    old = open(p, encoding="utf-8").read()
    open(p, "w", encoding="utf-8", newline="\n").write(old[:old.index("\n[") + 1] + text)
else:
    sys.stdout.reconfigure(encoding="utf-8")
    print(text)
