"""人物の動き（hito.py）の下見。解いた骨の位置を、正面と横からの棒人形で並べた画にする（#194）。

使い方: python3 -I hito_e.py <人物> <出力.png> <動きの名前> [コマ数]
Studio も GLB の描画も要らない。体の左が青、右が赤。上段が正面（相手から見た姿）、下段が体の右から見た横（右が前）。
"""

import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from hito import FPS  # noqa: E402
from rig import add, mul, qconj, qrot  # noqa: E402

LINKS = (
    ("Hips", "Spine02", "t"), ("Spine02", "Spine01", "t"), ("Spine01", "Spine", "t"), ("Spine", "neck", "t"),
    ("neck", "Head", "t"),
    ("Spine", "LeftShoulder", "t"), ("LeftShoulder", "LeftArm", "l"), ("LeftArm", "LeftForeArm", "l"),
    ("LeftForeArm", "LeftHand", "l"),
    ("Spine", "RightShoulder", "t"), ("RightShoulder", "RightArm", "r"), ("RightArm", "RightForeArm", "r"),
    ("RightForeArm", "RightHand", "r"),
    ("Hips", "LeftUpLeg", "t"), ("LeftUpLeg", "LeftLeg", "l"), ("LeftLeg", "LeftFoot", "l"),
    ("LeftFoot", "LeftToeBase", "l"),
    ("Hips", "RightUpLeg", "t"), ("RightUpLeg", "RightLeg", "r"), ("RightLeg", "RightFoot", "r"),
    ("RightFoot", "RightToeBase", "r"),
)
IRO = {"t": "#666666", "l": "#2a6fd6", "r": "#d6402a"}


def sheet(rig, baked, times, out_path, title="", cell=300, tasu=None):
    height = max(p[1] for p in rig.rest_pos.values()) * 1.75
    scale = (cell - 20) / height
    views = (("front", lambda p: (p[0], p[1], p[2])), ("side", lambda p: (p[2], p[1], -p[0])))
    w, h = cell * len(times), cell * len(views) + 24
    title = title.replace("'", "").replace("{", "(").replace("}", ")")
    mvg = ["font-size 14", "fill '#222'", f"text 6,16 '{title}'"]
    frames = len(baked["pos"])
    cx0 = rig.rest_pos["Hips"]
    # 頭の前の向き（頭の骨から見た値）。headfront の骨の無いリグ（ゴコウ）は、休息の姿の前から求める
    mae = rig.bones["headfront"]["t"] if "headfront" in rig.bones else mul(qrot(qconj(rig.rest_rot["Head"]), (0, 0, 1)), height * 0.075)

    def line(a, b, color, wid):
        return f"stroke '{color}' stroke-width {wid} stroke-linecap round fill none line {a[0]:.1f},{a[1]:.1f} {b[0]:.1f},{b[1]:.1f}"

    for col, t in enumerate(times):
        i = min(frames - 1, int(round(t * FPS)))
        pos = baked["pos"][i]
        world = baked["world"][i]
        head_r = math.sqrt(sum(x * x for x in mae)) * 0.95 if "headfront" not in rig.bones else abs(mae[2]) * 0.95
        head_c = add(pos["Head"], mul(qrot(world["Head"], (0, 1, 0)), head_r * 0.75))
        nose = add(head_c, mul(qrot(world["Head"], norm3(mae)), head_r))
        for row, (_, view) in enumerate(views):
            ox = cell * col + cell / 2
            oy = 24 + cell * (row + 1) - 12
            center = view(cx0)

            def scr(p):
                v = view(p)
                return ox + (v[0] - center[0]) * scale, oy - v[1] * scale, v[2]

            mvg.append(line((ox - cell / 2 + 6, oy), (ox + cell / 2 - 6, oy), "#bbbbbb", 1))
            items = []
            for a, b, kind in LINKS:
                pa, pb = scr(pos[a]), scr(pos[b])
                items.append(((pa[2] + pb[2]) / 2, line(pa, pb, IRO[kind], 10 if kind == "t" else 8)))
            hc, nn = scr(head_c), scr(nose)
            r = head_r * scale
            items.append((hc[2], f"stroke '#555555' stroke-width 2 fill '#e9d9c0' circle {hc[0]:.1f},{hc[1]:.1f} {hc[0] + r:.1f},{hc[1]:.1f}"))
            items.append((nn[2] + 0.01, f"stroke none fill '#222222' circle {nn[0]:.1f},{nn[1]:.1f} {nn[0] + 4:.1f},{nn[1]:.1f}"))
            for side, kind in (("Left", "l"), ("Right", "r")):
                hq = world[f"{side}Hand"]
                hp = pos[f"{side}Hand"]
                tip = scr(add(hp, mul(qrot(hq, (0, 1, 0)), 9.0)))
                th = scr(add(hp, mul(qrot(hq, rig.thumb[side]), 6.0)))
                p0 = scr(hp)
                items.append((p0[2] + 0.02, line(p0, tip, "#111111", 6) + " " + line(p0, th, "#e0a000", 3)))
            # 持ち物の線（tasu が骨の位置と回転から返す (始め, 終わり, 色, 太さ) の並び。鉄砲の組の鉄砲。#403）
            for a, b, color, wid in tasu(pos, world) if tasu else ():
                pa, pb = scr(a), scr(b)
                items.append(((pa[2] + pb[2]) / 2 + 0.03, line(pa, pb, color, wid)))
            items.sort(key=lambda it: it[0])
            mvg.extend(it[1] for it in items)
            if row == 0:
                mvg.append(f"stroke none fill '#222' text {ox - cell / 2 + 6:.0f},38 '{t:.2f}'")
    path = out_path[:-4] + ".mvg"
    with open(path, "w") as f:
        f.write("\n".join(mvg))
    subprocess.run(["magick", "-size", f"{w}x{h}", "xc:#f4f1ea", "-draw", "@" + path, out_path], check=True)
    os.remove(path)


def norm3(v):
    n = math.sqrt(sum(x * x for x in v))
    return (v[0] / n, v[1] / n, v[2] / n)
