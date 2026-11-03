#!/usr/bin/env python3
"""FBX を全高 5 スタッドにそろえて、0.2 スタッドごとの線を引いた頭の正面図を描く。線で目の中心の高さを読む（標準ライブラリと magick だけ）。

  python3 -I me_takasa.py OUTDIR 札=キャラ[:候補のFBX] [札=キャラ[:候補のFBX] ...]

キャラと候補のFBXは ~/musou-work/characters からの相対パス（例 アウン=aun:aun/head_kogata/s075/rig.fbx）。OUTDIR に all.png ができる。
読んだ目の高さが E なら、ImportScale は karada_kijun.py の値 × 4.0 / E、全高は 5 × 4.0 / E。
"""

from __future__ import annotations

import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import karada_narabi as kn  # noqa: E402

SCALE, Y_MID = 180, 4.0
WIDTH, HEIGHT = 540, int(2.6 * SCALE)
LINES = [3.0 + 0.2 * i for i in range(11)]


def job(args):
    outdir, index, label, chara, cand = args
    pos, uv, idx, blob = kn.rg.load(kn.glb_of(chara))
    if cand:
        a, b = kn.vertices(f"{kn.BASE}/{chara}/{kn.RIG_FBX}"), kn.vertices(f"{kn.BASE}/{cand}")
        pos = [
            (p[0] + (b[i * 3] - a[i * 3]) * 0.01, p[1] + (b[i * 3 + 1] - a[i * 3 + 1]) * 0.01, p[2] + (b[i * 3 + 2] - a[i * 3 + 2]) * 0.01)
            for i, p in enumerate(pos)
        ]
    ys = [p[1] for p in pos]
    y0, k = min(ys), 5.0 / (max(ys) - min(ys))
    pts = [(p[0] * k, (p[1] - y0) * k, p[2] * k) for p in pos]
    out = f"{outdir}/{index:02d}.png"
    kn.render_fixed(pts, uv, idx, kn.rg.decode_texture(blob, 1024), 1024, "front", WIDTH, HEIGHT, SCALE, 0.0, Y_MID, out, overlay_lines=LINES)
    command = ["magick", out, "-font", kn.FONT, "-pointsize", "15", "-fill", "#c01010"]
    for y in LINES:
        command += ["-annotate", f"+4+{int(HEIGHT / 2 - (y - Y_MID) * SCALE) - 2}", f"{y:.1f}"]
    command += ["-pointsize", "24", "-fill", "black", "-annotate", f"+{WIDTH - 140}+28", label, out]
    subprocess.run(command, check=True)
    return out


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    outdir = sys.argv[1]
    os.makedirs(outdir, exist_ok=True)
    jobs = []
    for index, text in enumerate(sys.argv[2:]):
        label, rest = text.split("=", 1)
        chara, _, cand = rest.partition(":")
        jobs.append((outdir, index, label, chara, cand or None))
    with ProcessPoolExecutor(max_workers=8) as ex:
        files = list(ex.map(job, jobs))
    subprocess.run(["magick", "montage", *files, "-tile", "3x", "-geometry", "+2+2", f"{outdir}/all.png"], check=True)
    print(f"{outdir}/all.png")


if __name__ == "__main__":
    main()
