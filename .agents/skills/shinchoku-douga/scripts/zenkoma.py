"""build.py の場面ごとに、使う区間の元の録画のコマを全部、切り抜き込みで並べる。一瞬の映り込みを探す時に使う。

    /opt/homebrew/bin/python3.11 -B zenkoma.py <x_post_<題> のフォルダ> <出すフォルダ> [場面,場面…]

4 コマ/秒で並べると 1 コマだけの映り込みを見落とす。だから元の 30 コマ/秒で並べる。
"""
import runpy, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

P, S = Path(sys.argv[1]).expanduser(), Path(sys.argv[2]).expanduser()
S.mkdir(parents=True, exist_ok=True)
only = set(sys.argv[3].split(",")) if len(sys.argv) > 3 else None
jobs = []
for c in runpy.run_path(str(P / "build.py"), run_name="x")["SCENES"]:
    if only and c["name"] not in only:
        continue
    if c.get("src"):
        jobs.append((c["name"], *c["src"], c["dur"] * c.get("speed", 1), c.get("crop")))
    for i, (f, ss, crop) in enumerate(c.get("split", [])):
        jobs.append((f"{c['name']}{i}", f, ss, c["dur"], crop))


def tile(j):
    n, p, ss, d, crop = j
    k = round(d * 30) + 1
    vf = "fps=30," + ("crop=%d:%d:%d:%d," % tuple(crop) if crop else "") + f"scale=228:-1,tile=9x{-(-k // 9)}"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{ss:.3f}", "-t", f"{d + 0.03:.3f}", "-i", str(p), "-vf", vf, "-frames:v", "1", f"{S}/z_{n}.png"], check=True)
    return n, k


with ThreadPoolExecutor(6) as ex:
    done = list(ex.map(tile, jobs))
# 1 枚が縦に長くなりすぎないよう、およそ 100 コマごとにまとめる
sheets, cur, tot = [], [], 0
for n, k in done:
    if cur and tot + k > 100:
        sheets.append(cur); cur, tot = [], 0
    cur.append((n, k)); tot += k
if cur:
    sheets.append(cur)
for i, g in enumerate(sheets):
    out = f"{S}/zenkoma{i}.jpg"
    subprocess.run(["magick", *[f"{S}/z_{n}.png" for n, _ in g], "-bordercolor", "white", "-border", "0x3", "-append", "-quality", "85", out], check=True)
    print(out, " ".join(f"{n}({k})" for n, k in g))
