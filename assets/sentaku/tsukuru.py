#!/usr/bin/env python3
"""出撃前の画面（#603）の絵を作る。ImageMagick で描く。白い線と透過だけにし、色は Roblox の ImageColor3 で付ける。

- asanoha.png: 麻の葉の 1 枚（繰り返して敷く。ImageLabel の ScaleType.Tile）
- kanmuri.png: 席のリーダーの印（王冠）
"""
import math
import os
import subprocess

KOKO = os.path.dirname(os.path.abspath(__file__))
S = 4  # 大きく描いて縮める倍率


def asanoha(a: int, futosa: float) -> None:
    h = round(a * math.sqrt(3))
    sen = [(0, 0, a, 0), (0, h, a, h), (0, h / 2, a, h / 2), (0, 0, a, h), (a, 0, 0, h)]
    for cx, cy, saki in [
        (a / 2, h / 6, [(0, 0), (a, 0), (a / 2, h / 2)]),
        (a / 2, 5 * h / 6, [(0, h), (a, h), (a / 2, h / 2)]),
        (0, h / 3, [(0, 0), (a / 2, h / 2)]),
        (a, h / 3, [(a, 0), (a / 2, h / 2)]),
        (0, 2 * h / 3, [(0, h), (a / 2, h / 2)]),
        (a, 2 * h / 3, [(a, h), (a / 2, h / 2)]),
    ]:
        sen += [(cx, cy, x, y) for x, y in saki]
    # 左右の縦の線
    sen += [(0, h / 3, 0, 2 * h / 3), (a, h / 3, a, 2 * h / 3)]
    # 端の線が隣の枚とつながるよう、上下左右へ 1 枚ずつずらして描く
    e = " ".join(
        f"line {(x1 + i * a) * S:.1f},{(y1 + j * h) * S:.1f} {(x2 + i * a) * S:.1f},{(y2 + j * h) * S:.1f}"
        for i in (-1, 0, 1)
        for j in (-1, 0, 1)
        for x1, y1, x2, y2 in sen
    )
    subprocess.run(
        ["magick", "-size", f"{a * S}x{h * S}", "xc:none", "-stroke", "white", "-strokewidth", str(futosa * S),
         "-fill", "none", "-draw", e, "-resize", f"{a}x{h}!", "-define", "png:color-type=6",
         os.path.join(KOKO, "asanoha.png")],
        check=True,
    )


def kanmuri() -> None:
    ten = [(12, 92), (6, 26), (36, 52), (64, 8), (92, 52), (122, 26), (116, 92)]
    p = " ".join(f"{x * S},{y * S}" for x, y in ten)
    subprocess.run(
        ["magick", "-size", f"{128 * S}x{104 * S}", "xc:none", "-stroke", "#15120f", "-strokewidth", str(9 * S),
         "-fill", "#ffc83c", "-draw", f"stroke-linejoin round polygon {p}", "-resize", "128x104!",
         "-define", "png:color-type=6", os.path.join(KOKO, "kanmuri.png")],
        check=True,
    )


asanoha(148, 3.0)
kanmuri()
