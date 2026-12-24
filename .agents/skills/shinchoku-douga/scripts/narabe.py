"""録画の決めた秒を、時刻つきで 1 枚に並べる。使う秒を選ぶ時に使う。

    python3 -B narabe.py <mp4> <out.jpg> <切り抜き WxH+X+Y か -> <列> <1枚の幅> <始>:<終>:<枚数> ...
"""
import os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

v, out, kiri, retsu, haba = sys.argv[1:6]
ts = []
for a in sys.argv[6:]:
    x, y, n = a.split(":"); x, y, n = float(x), float(y), int(n)
    ts += [x + (y - x) * i / max(1, n - 1) for i in range(n)]
D = tempfile.mkdtemp()
vf = f"scale={haba}:-2"
if kiri != "-":
    wh, x, y = kiri.split("+"); w, h = wh.split("x"); vf = f"crop={w}:{h}:{x}:{y}," + vf


def f(i):
    p = f"{D}/{i:03d}.png"
    subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{ts[i]:.3f}", "-i", v, "-frames:v", "1", "-vf", vf, p], check=False)
    if os.path.exists(p):
        subprocess.run(["magick", p, "-gravity", "NorthWest", "-fill", "white", "-undercolor", "#0008", "-pointsize", "15", "-annotate", "+3+3", f"{ts[i]:.2f}", p], check=False)


with ThreadPoolExecutor(6) as ex:
    list(ex.map(f, range(len(ts))))
ps = [f"{D}/{i:03d}.png" for i in range(len(ts)) if os.path.exists(f"{D}/{i:03d}.png")]
if len(ps) < len(ts):
    print(f"取れなかった秒が {len(ts) - len(ps)} 枚（録画の長さを超えている）")
subprocess.run(["magick", "montage", *ps, "-tile", f"{retsu}x", "-geometry", "+1+1", "-quality", "82", out], check=True)
shutil.rmtree(D)
