#!/usr/bin/env python3
# 立ち絵（#516）: 公式原画の正方形を切り抜き、上・左・右の端と下端の背景色の点から塗りつぶして背景を抜く
# 使い方: tachie.py <src> <out.png> <S> <X> <Y> [scale=1.3] [fuzz=18] [size=768]
import subprocess, sys
src, out = sys.argv[1], sys.argv[2]
S, X, Y = int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
scale = float(sys.argv[6]) if len(sys.argv) > 6 else 1.3
fuzz = float(sys.argv[7]) if len(sys.argv) > 7 else 18
size = int(sys.argv[8]) if len(sys.argv) > 8 else 768
# 閉じた背景（髪と持ち物の間など）を抜く種。切り抜いた正方形の中の座標 "x:y,x:y"
extra = [tuple(map(int, p.split(":"))) for p in sys.argv[9].split(",")] if len(sys.argv) > 9 and sys.argv[9] else []
def run(*a): return subprocess.run(a, check=True, capture_output=True, text=True).stdout
W, H = map(int, run("magick", "identify", "-format", "%w %h", src).split())
S2 = min(round(S * scale), W, H)
X2 = max(0, min(W - S2, X - (S2 - S) // 2))
Y2 = max(0, min(H - S2, Y))
tmp = out + ".crop.png"
run("magick", src, "-crop", f"{S2}x{S2}+{X2}+{Y2}", "+repage", "-alpha", "off", tmp)
# 背景の色（左上・右上の 16 角の平均）
def mean(x, y, w=16, h=16):
    r = run("magick", tmp, "-crop", f"{w}x{h}+{x}+{y}", "+repage", "-scale", "1x1!", "-format", "%[fx:int(255*r)] %[fx:int(255*g)] %[fx:int(255*b)]", "info:")
    return tuple(map(int, r.split()))
c1, c2 = mean(0, 0), mean(S2 - 16, 0)
bg = tuple((a + b) // 2 for a, b in zip(c1, c2))
# 四辺のうち背景色に近い点を種にする（縁を足すと上着まで塗られたので足さない）
def edge(geom, horiz):
    rows = run("magick", tmp, "-crop", geom, "+repage", "-depth", "8", "txt:-").splitlines()[1:]
    pts = []
    for line in rows:
        try:
            xy, rest = line.split(":", 1)
            i = int(xy.split(",")[0 if horiz else 1])
            rgb = [float(v) for v in rest.split("(")[1].split(")")[0].split(",")[:3]]
        except Exception:
            continue
        if sum((p - q) ** 2 for p, q in zip(rgb, bg)) ** 0.5 < 30 and i % 6 == 0:
            pts.append(i)
    return pts
seeds = [(x, 0) for x in edge(f"{S2}x1+0+0", True)]
seeds += [(x, S2 - 1) for x in edge(f"{S2}x1+0+{S2-1}", True)]
seeds += [(0, y) for y in edge(f"1x{S2}+0+0", False)]
seeds += [(S2 - 1, y) for y in edge(f"1x{S2}+{S2-1}+0", False)]
seeds += extra
hex_ = "#%02x%02x%02x" % bg
# 塗りは背景に近い印の色（青を 1 だけずらす）で行い、最後にその色だけを透明にする
mark = "#%02x%02x%02x" % (bg[0], bg[1], (bg[2] + 1) % 256)
cmd = ["magick", tmp, "-fuzz", f"{fuzz}%", "-fill", mark]
for x, y in seeds:
    cmd += ["-draw", f"color {x},{y} floodfill"]
cmd += ["-fuzz", "0", "-transparent", mark, "-resize", f"{size}x{size}", "-strip", "PNG32:" + out]
run(*cmd)
import os; os.remove(tmp)
print(f"crop {S2} {X2} {Y2} bg {hex_} seeds {len(seeds)}")
