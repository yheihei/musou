"""黒地に白で描いた格子の絵を、Roblox の粒（flipbook）と札に使う透明の絵に整える（Skill の ranbu-enshutsu）。

  python3.11 koushi_e.py <元の絵> <出す絵> --masu 4 --fuchi 24,16,34          白い形 + 濃い縁（文字・音符。色は粒の側で掛ける）
  python3.11 koushi_e.py <元の絵> <出す絵> --masu 2 --iro 10,40,170 ... 255,255,255   明るさで色を付ける（炎。暗い方から明るい方へ）

- 1 マス 256 px（ArashiDogu の KOMA_PX）。--masu は 1 辺のマスの数（2 → 512 px、4 → 1024 px）。高精細の絵は --koma 512
  （ArashiDogu の E に px = 512 を書く。#579 の刃の爆煙と炎）
- マスごとに形を切り出し、真ん中に置き直して大きさをそろえる。余白は隣のコマがにじまないために要る
- 一緒に <出す絵>_mi.jpg（地の色を敷いた見本）を出す
- Pillow と numpy が要る（/opt/homebrew/bin/python3.11 にある）
"""

import argparse
import os

import numpy as np
from PIL import Image, ImageChops, ImageFilter

KOMA = 256
rgb = lambda s: tuple(int(v) for v in s.split(","))
P = argparse.ArgumentParser()
P.add_argument("moto")
P.add_argument("dasu")
P.add_argument("--masu", type=int, default=2)
P.add_argument("--koma", type=int, default=256, help="1 マスの px（ArashiDogu の E の px）")
P.add_argument("--wariai", type=float, default=0.82, help="マスに対する形の大きさ")
P.add_argument("--fuchi", type=rgb, help="縁の色")
P.add_argument("--futosa", type=int, default=5, help="縁の太さ（px）")
P.add_argument("--iro", type=rgb, nargs="+", help="暗い方から明るい方への色")
P.add_argument("--koku", type=float, default=2.6, help="--iro の濃さ（明るさに掛けて不透明にする。暗い所まで塗る物は 8 くらい）")
A = P.parse_args()
KOMA = A.koma
if bool(A.fuchi) == bool(A.iro):
    P.error("--fuchi か --iro のどちらか 1 つを渡す")

raw = Image.open(A.moto).convert("L")
haba, takasa = raw.width // A.masu, raw.height // A.masu
sheet = Image.new("L", (KOMA * A.masu, KOMA * A.masu), 0)
for r in range(A.masu):
    for q in range(A.masu):
        m = raw.crop((q * haba, r * takasa, (q + 1) * haba, (r + 1) * takasa))
        waku = m.point(lambda v: 255 if v > 24 else 0).getbbox()
        if not waku:
            raise SystemExit(f"{r + 1} 行 {q + 1} 列のマスが空")
        if waku[0] == 0 or waku[1] == 0 or waku[2] == haba or waku[3] == takasa:
            print(f"注意: {r + 1} 行 {q + 1} 列の形がマスの縁に触れている（切れていないか見る）")
        m = m.crop(waku)
        s = KOMA * A.wariai / max(m.size)
        m = m.resize((max(1, round(m.width * s)), max(1, round(m.height * s))), Image.LANCZOS)
        sheet.paste(m, (q * KOMA + (KOMA - m.width) // 2, r * KOMA + (KOMA - m.height) // 2))

if A.fuchi:
    # 背景の薄い汚れを落としてから、形を太らせた縁を敷く
    katachi = sheet.point(lambda v: 0 if v < 40 else min(255, int((v - 40) * 1.4)))
    soto = katachi.filter(ImageFilter.MaxFilter(A.futosa * 2 + 1)).filter(ImageFilter.GaussianBlur(1.2))
    iro = [Image.composite(Image.new("L", sheet.size, 255), Image.new("L", sheet.size, c), katachi) for c in A.fuchi]
    out = Image.merge("RGBA", iro + [ImageChops.lighter(soto, katachi)])
else:
    v = np.asarray(sheet).astype(float) / 255
    ten = np.linspace(0, 1, len(A.iro))
    iro = [np.interp(v, ten, [c[k] for c in A.iro]) for k in range(3)]
    out = Image.fromarray(np.dstack(iro + [np.clip(v * A.koku - 0.12, 0, 1) * 255]).astype("uint8"), "RGBA")
out.save(A.dasu)
mihon = Image.new("RGBA", out.size, (110, 90, 70, 255))
mihon.alpha_composite(out)
mi = os.path.splitext(A.dasu)[0] + "_mi.jpg"
mihon.convert("RGB").save(mi)
print(A.dasu, out.size, "/ 見本", mi)
