# The forest's walkway (PixelLab, 18/12/2026): a thin mossy trunk cut into a left end, middle pieces of 16 px that
# follow one another in any order without a seam, and a right end. And the vine it hangs from, tiling upwards.
#   python tools/prep_branch.py <the trunk's png>      writes assets/img/branch-forest.png and vine-rope.png
import sys
from PIL import Image

CAP_L, TILE, N = 24, 16, 14          # the same in render.gd (BRANCH) and game.gd (add_branch)
src = Image.open(sys.argv[1]).convert("RGBA")
im = src.crop(src.getbbox())
w, h = im.size
px = im.load()
for x in range(w):                   # no half-transparent pixel
    for y in range(h):
        r, g, b, a = px[x, y]
        px[x, y] = (r, g, b, 255) if a > 127 else (0, 0, 0, 0)
end = CAP_L + TILE * N
# a seam: the column most like all the others at the joints, put at each of them (and half of it beside)
joints = [CAP_L + TILE * k for k in range(N + 1)]
col = lambda x: [px[x, y] for y in range(h)]
def far(a, b):
    return sum(abs(p[0] - q[0]) + abs(p[1] - q[1]) + abs(p[2] - q[2]) + abs(p[3] - q[3]) for p, q in zip(a, b))
body = [col(x) for x in range(CAP_L, end)]
clean = [c for c in body if not any(p[3] for p in c[26:])]      # (no vine tip there)
best = min(clean, key=lambda c: sum(far(c, d) for d in body))
for x in joints:
    for y in range(h):
        px[x, y] = best[y]
        if y >= 26:                  # a hanging tip is never cut
            px[x, y] = (0, 0, 0, 0)
            px[x - 1, y] = (0, 0, 0, 0) if px[x - 1, y][3] and not px[max(0, x - 2), y][3] else px[x - 1, y]
im.save("assets/img/branch-forest.png")
print("branch", im.size, "right end", w - end)

v = Image.open("assets/img/vine-hang.png").convert("RGBA")
v = v.crop((55, 0, v.width, v.height))
vp = v.load()
rows = lambda y: [vp[x, y] for x in range(v.width)]
top, bot = min(((a, b) for a in range(4, 24) for b in range(a + 56, 86)), key=lambda ab: sum(far(rows(ab[0] + k), rows(ab[1] + k)) for k in (-1, 0, 1)) - (ab[1] - ab[0]) * 8)
r = v.crop((0, top, v.width, bot))
bb = r.getbbox()
r = r.crop((bb[0], 0, bb[2], r.height))
rp = r.load()
for x in range(r.width):             # behind everything: darker, a little blue
    for y in range(r.height):
        c = rp[x, y]
        rp[x, y] = (int(c[0] * .62), int(c[1] * .62), int(c[2] * .72), 255) if c[3] > 127 else (0, 0, 0, 0)
r.save("assets/img/vine-rope.png")
print("rope", r.size, top, bot)
