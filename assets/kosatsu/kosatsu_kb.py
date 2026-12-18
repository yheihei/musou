#!/opt/homebrew/bin/python3.11
"""ロビーの高札「キーボード・マウス」の一枚絵を組む（操作の高札 kosatsu.py の右半分を、正方形の板 1 枚にしたもの）。

使い方:  /opt/homebrew/bin/python3.11 kosatsu_kb.py [--gengo ja|en]
入力:    gen_bg/bg.png（背景）、gen_kiki/kiki.png（右のキーボード・マウスだけ使う）
出力:    out/kosatsu_kb.png（1024x1024）。en は out/kosatsu_kb_en.png

コントローラーは図解の高札（kosatsu_pad.py）に分けた。行の文・字の大きさ・行送りは kosatsu.py の表と同じ（割り当てを
変えたら、kosatsu.py の表を直してから、この道具と kosatsu_pad.py の両方を作り直す）。
背景は横長の bg.png の左の端と右の端をつないで正方形にし、つなぎ目の上下の枠に鋲を置き直す。
"""

from __future__ import annotations

import argparse
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

from buhin import FONT_W8, FONT_W9, GENGO, SHU, SS, Moji, font, gengo_erabu, haba, kumu
from kosatsu import (
    HYO_GENGO,
    MIDASHI,
    MOJI,
    OUT,
    SEN_H,
    SHIRUSHI_MOJI,
    SUKIMA,
    TSUME_GENDO,
    haikei,
    kiki_kirinuki,
)

S = 1024  # 絵の一辺
KASANE = 64  # 左右の端をつなぐ所で重ねて混ぜる幅
BYO = (996, 1052)  # 横長の背景で、真ん中の鋲の入っている列（上下の枠から写して、つなぎ目に置く）
WAKU_UE, WAKU_SHITA = 66, 958  # 上下の枠（鋲を写す範囲。これより外）
# 左右の端から行までの幅。正方形の板は横長の半分より狭いので、kosatsu.py の SOTO（92）より外へ寄せる。
SOTO_KB = 70
OBI_KB = 6  # 行の帯が行より外へ出る幅（枠の内側 63 まで）
SUMI_KANAGU_Y = 885
# 縦の並び。正方形では最後の行が隅の金具に掛かるので、kosatsu.py より見出しを上げ、行送りを詰める
ATAMA_KB = (74, 186)
SEN_Y_KB = 194
GYO_Y0_KB = 212
GYO_H_KB = 67


def haikei_kaku() -> Image.Image:
    """横長の背景の左の端と右の端をつないで正方形にする。"""
    yoko = haikei()
    W, H = yoko.size
    han = (S + KASANE) // 2
    hidari = np.asarray(yoko.crop((0, 0, han, H))).astype(float)
    migi = np.asarray(yoko.crop((W - han, 0, W, H))).astype(float)
    out = np.zeros((H, S, 3))
    out[:, : han - KASANE] = hidari[:, : han - KASANE]
    out[:, han:] = migi[:, KASANE:]
    t = np.linspace(0, 1, KASANE)[None, :, None]
    out[:, han - KASANE : han] = hidari[:, han - KASANE :] * (1 - t) + migi[:, :KASANE] * t
    im = Image.fromarray(out.round().clip(0, 255).astype("uint8"))
    # つなぎ目の上下の枠に、真ん中の鋲を写す（左右から来た鋲が重なって二重に見えるのを隠す）
    bw = BYO[1] - BYO[0]
    x = S // 2 - bw // 2
    for y0, y1 in ((0, WAKU_UE), (WAKU_SHITA, H)):
        im.paste(yoko.crop((BYO[0], y0, BYO[1], y1)), (x, y0))
    return im


def main() -> None:
    ap = argparse.ArgumentParser(description="ロビーの高札「キーボード・マウス」の絵を組む")
    ap.add_argument("--gengo", choices=GENGO, default="ja")
    gengo = ap.parse_args().gengo
    o = gengo_erabu(gengo)
    hyo_ = HYO_GENGO[gengo]
    midashi_s = hyo_["midashi"][1]
    hyo = [(na, kb) for na, _, kb in hyo_["hyo"]]

    os.makedirs(OUT, exist_ok=True)
    out = haikei_kaku().convert("RGBA")
    f_moji = font(FONT_W8, MOJI)
    f_shirushi = font(FONT_W9, SHIRUSHI_MOJI)
    f_midashi = font(FONT_W9, MIDASHI)

    layer = Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x0, x1 = SOTO_KB, S - SOTO_KB

    for i in range(len(hyo)):
        if i % 2 == 0:
            y0 = GYO_Y0_KB + i * GYO_H_KB
            d.rounded_rectangle(
                ((x0 - OBI_KB) * SS, (y0 + 3) * SS, (x1 + OBI_KB) * SS, (y0 + GYO_H_KB - 3) * SS),
                radius=14 * SS,
                fill=(120, 84, 40, 44),
            )
    d.rounded_rectangle(
        ((x0 - OBI_KB) * SS, SEN_Y_KB * SS, (x1 + OBI_KB) * SS, (SEN_Y_KB + SEN_H) * SS), radius=SEN_H * SS // 2, fill=SHU
    )

    # 見出し（キーボード・マウスの絵 + 文字）を真ん中に
    _, e_kb = kiki_kirinuki()
    cy_atama = (ATAMA_KB[0] + ATAMA_KB[1]) / 2
    eh = ATAMA_KB[1] - ATAMA_KB[0] - 8
    ew = e_kb.width * eh / e_kb.height
    aki = 22
    m = Moji(midashi_s, f_midashi, fuchi=6)
    zen = ew + aki + m.w / SS
    if zen > x1 - x0:  # 入らなければ絵を縮める（kosatsu.py と同じ）
        ew = x1 - x0 - aki - m.w / SS
        eh = e_kb.height * ew / e_kb.width
        zen = x1 - x0
        print(f"絵を縮めた: 見出し {midashi_s} → 高さ {eh:.0f}px")
    assert eh > 40, f"見出しが入らない: {midashi_s}"
    ex = x0 + (x1 - x0 - zen) / 2
    m.kaku(d, (ex + ew + aki) * SS, cy_atama * SS)

    for i, (na, kb) in enumerate(hyo):
        cy = GYO_Y0_KB + i * GYO_H_KB + GYO_H_KB / 2
        n = Moji(na, f_moji)
        b = kumu(kb, f_moji, f_shirushi)
        if (x1 - x0) - (n.w0 + haba(b)) / SS < SUKIMA:
            n.yoko = max(TSUME_GENDO, ((x1 - x0 - SUKIMA) * SS - haba(b)) / n.w0)
            print(f"横に詰めた: {na} → {n.yoko:.2f}")
        assert (x1 - x0) - (n.w + haba(b)) / SS >= 40, f"行が入らない: {na} / {kb}"
        n.kaku(d, x0 * SS, cy * SS)
        x = x1 * SS - haba(b)
        for p in b:
            p.kaku(d, x, cy * SS)
            x += p.w

    assert GYO_Y0_KB + len(hyo) * GYO_H_KB - 4 <= SUMI_KANAGU_Y, "最後の行が下の隅の金具に掛かる"
    out.alpha_composite(e_kb.resize((round(ew), round(eh)), Image.LANCZOS), (round(ex), round(cy_atama - eh / 2)))
    out.alpha_composite(layer.resize((S, S), Image.LANCZOS))
    out.convert("RGB").save(os.path.join(OUT, f"kosatsu_kb{o}.png"))
    print(f"できた（{gengo}）:", OUT)


if __name__ == "__main__":
    sys.exit(main())
