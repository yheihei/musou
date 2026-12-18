#!/opt/homebrew/bin/python3.11
"""ロビーの高札「コントローラー」の図解を組む（musou。操作の高札 kosatsu.py から、コントローラーを別の札に分けたもの）。

使い方:  /opt/homebrew/bin/python3.11 kosatsu_pad.py [--gengo ja|en]
入力:    gen_bg/bg.png（背景）、gen_pad/pad.png（codex のコントローラーの絵。文字なし。頼んだ文は gen_pad/prompt_pad.txt）
出力:    out/kosatsu_pad_hidari.png・out/kosatsu_pad_migi.png（左右 1024x1024）、out/kosatsu_pad_narabe.png（2048x1024）、
         out/kosatsu_pad_narabe_50.png（50% の目安）。en は名前の尾に _en

真ん中にコントローラーを大きく置き、ボタンから朱の線を引いて、左右の札に操作の名前を書く。
割り当てが変わったら、下の「表」だけを直して ja と en を作り直す（kosatsu.py の表と同じ割り当てにする）。
コントローラーは板の継ぎ目（2 枚の絵の境）をまたぐ。文字の札は継ぎ目に掛けない。
"""

from __future__ import annotations

import argparse
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from buhin import Aki, FONT_W8, FONT_W9, GENGO, KAMI, KIN, SAITEI_TAKASA, SHU, SS, SUMI, Moji, font, gengo_erabu, haba, ji_takasa, kumu, narabe
from kosatsu import KOKO, OUT, haikei

PAD = os.path.join(KOKO, "gen_pad", "pad.png")

# ───────────────────────── 表（ここだけ直せば作り直せる） ─────────────────────────
# 札: (ボタン, 側, 札の 1 行目の y, 1 行目, 2 行目)。1 行目・2 行目は kosatsu.py の書き方（← ↑ → = 矢印）に、位置の印を足したもの:
#   <ue> <shita> <hidari> <migi> = 右の 4 つのボタンのどれか（菱形の 4 つの丸のうち、その位置だけ金）
#   <L> <R> = 左・右の肩のボタン（小さなコントローラーの形の、その側の肩だけ朱）
# ボタンの名前（A・B・X・Y、L1・R1・LB など）はコントローラーの種類で違うので、字では書かない。位置で示す
# ボタン = 下の BOTAN の名前（線の出る所）。側 = "L"（左の列。字は右寄せ）か "R"（右の列。字は左寄せ）
HYO_GENGO = {
    "ja": dict(
        dai="コントローラー",
        fuda=[
            ("L1", "L", 270, "ガード <L>", ""),
            ("Juji", "L", 410, "忍計 1・2・3", "←1・↑2・→3"),
            ("LStick", "L", 580, "移動", ""),
            ("LStick", "L", 700, "緊急回避", "<L> + 左スティック"),
            ("R1", "R", 270, "<R> イベントスキップ", ""),
            ("Y", "R", 350, "<ue> チャージ攻撃", ""),
            ("B", "R", 440, "<migi> 奥義", ""),
            ("X", "R", 518, "<hidari> 通常攻撃", "長押しで連続"),
            ("A", "R", 690, "<shita> ジャンプ", ""),
            ("RStick", "R", 800, "カメラ", ""),
        ],
    ),
    "en": dict(
        dai="Controller",
        fuda=[
            ("L1", "L", 270, "Guard <L>", ""),
            ("Juji", "L", 410, "Stratagem 1-3", "←1 ↑2 →3"),
            ("LStick", "L", 580, "Move", ""),
            ("LStick", "L", 700, "Dodge", "<L> + Left Stick"),
            ("R1", "R", 270, "<R> Skip Scene", ""),
            ("Y", "R", 350, "<ue> Charge Attack", ""),
            ("B", "R", 440, "<migi> Ougi", ""),
            ("X", "R", 518, "<hidari> Attack", "Hold for combo"),
            ("A", "R", 690, "<shita> Jump", ""),
            ("RStick", "R", 800, "Camera", ""),
        ],
    ),
}

# ボタンの位置（gen_pad/pad.png の、白地を抜いて切り詰めた後の px と、線を出す半径）。絵を作り直したら測り直す
BOTAN = {
    "Y": (1151, 242, 58),
    "X": (1032, 354, 58),
    "B": (1265, 354, 58),
    "A": (1151, 466, 58),
    "Juji": (352, 356, 130),
    "LStick": (568, 605, 128),
    "RStick": (958, 605, 128),
    "L1": (357, 95, 62),
    "R1": (1157, 95, 62),
}

# ───────────────────────── 配置（2048x1024 の中の px） ─────────────────────────
W, H = 2048, 1024
TSUGIME = W // 2
SOTO = 92  # 左右の外の端から札までの幅（kosatsu.py と同じ）
PAD_W = 780  # コントローラーの幅
PAD_Y = 255  # コントローラーの上の端
RETSU = {"L": (SOTO, 612), "R": (1436, W - SOTO)}  # 左右の札の列
DAI_Y = 150  # 題の字の真ん中
DAI_MOJI = 66
MOJI = 50
SHIRUSHI_MOJI = 54
GYO2 = 58  # 1 行目から 2 行目まで
SEN = 7  # 線の太さ
SEN_FUCHI = 6  # 線の和紙色の縁（黒い本体の上でも見えるように）
TSUME_GENDO = 0.86


ICHI_IRO = (238, 186, 44)  # 押す位置の色（金）
HOKA_IRO = (206, 192, 166)  # ほかの位置の色（和紙より少し濃い）


class Hishi:
    """右の 4 つのボタンの位置の印。菱形に 4 つの丸を並べ、押す位置の丸だけを大きく金にする。"""

    ZURE = {"ue": (0, -1), "shita": (0, 1), "hidari": (-1, 0), "migi": (1, 0)}

    def __init__(self, ichi: str, h: int = 78):
        self.ichi, self.h = ichi, h * SS
        self.w = self.h

    def kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        cx, h = x + self.w / 2, self.h
        kyori, r = h * 0.31, h * 0.17
        for na, (ux, uy) in self.ZURE.items():
            px, py = cx + ux * kyori, cy + uy * kyori
            if na == self.ichi:
                rr = r * 1.25
                d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=ICHI_IRO, outline=SUMI, width=4 * SS)
            else:
                rr = r * 0.9
                d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=HOKA_IRO, outline=SUMI, width=2 * SS)


class Kata:
    """肩のボタンの印。小さなコントローラーの形で、押す側の肩だけを朱にする。gawa = "L" か "R"。"""

    def __init__(self, gawa: str, h: int = 66):
        self.gawa, self.h = gawa, h * SS
        self.w = self.h * 1.5

    def kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        w, h = self.w, self.h
        y0 = cy - h / 2
        for gawa in ("L", "R"):
            kx0 = x + (w * 0.08 if gawa == "L" else w * 0.6)
            iro, futosa = (SHU, 4) if gawa == self.gawa else (HOKA_IRO, 2)
            d.rounded_rectangle((kx0, y0, kx0 + w * 0.32, y0 + h * 0.42), radius=h * 0.14, fill=iro, outline=SUMI, width=futosa * SS)
        d.rounded_rectangle((x, y0 + h * 0.3, x + w, y0 + h), radius=h * 0.3, fill=SUMI)


def kumu_ichi(shiki: str, f_moji, f_shirushi) -> list:
    """kosatsu.py の書き方に、位置の印（<ue> <L> など）を足して部品の並びにする。"""
    out: list = []
    for hen in re.split(r"(<[a-zA-Z]+>)", shiki):
        hen = hen.strip(" ")
        if not hen:
            continue
        if out:
            out.append(Aki(14))  # 印と文字の間
        if hen.startswith("<"):
            na = hen[1:-1]
            out.append(Kata(na) if na in ("L", "R") else Hishi(na))
        else:
            out.extend(kumu(hen, f_moji, f_shirushi))
    return out


def kirinuki() -> Image.Image:
    """コントローラーの絵の白地を抜き（外から塗りつぶす）、絵のある所まで切り詰める。"""
    im = Image.open(PAD).convert("RGB")
    w, h = im.size
    work = im.copy()
    key = (255, 0, 255)
    for p in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (w // 2, h - 1)]:
        if work.getpixel(p) != key:
            ImageDraw.floodfill(work, p, key, thresh=40)
    alpha = Image.fromarray(((np.asarray(work) != key).any(axis=2) * 255).astype("uint8"))
    rgba = im.convert("RGBA")
    rgba.putalpha(alpha.filter(ImageFilter.GaussianBlur(0.8)))
    return rgba.crop(alpha.getbbox())


def main() -> None:
    ap = argparse.ArgumentParser(description="ロビーの高札「コントローラー」の図解を組む")
    ap.add_argument("--gengo", choices=GENGO, default="ja")
    gengo = ap.parse_args().gengo
    o = gengo_erabu(gengo)
    hyo_ = HYO_GENGO[gengo]

    os.makedirs(OUT, exist_ok=True)
    out = haikei().convert("RGBA")

    f_moji = font(FONT_W8, MOJI)
    f_shirushi = font(FONT_W9, SHIRUSHI_MOJI)
    f_dai = font(FONT_W9, DAI_MOJI)
    # 行の字の高さ（英字は文字の中の英数字と同じく少し大きく描く Moji.f_eisu で測る）
    assert ji_takasa(f_moji, "ジ") >= SAITEI_TAKASA and ji_takasa(Moji("M", f_moji).f_eisu, "M") >= SAITEI_TAKASA

    # コントローラー
    pad = kirinuki()
    s = PAD_W / pad.width
    pad_h = round(pad.height * s)
    pad_x = TSUGIME - PAD_W // 2
    out.alpha_composite(pad.resize((PAD_W, pad_h), Image.LANCZOS), (pad_x, PAD_Y))

    def ichi(na: str) -> tuple[float, float, float]:
        bx, by, br = BOTAN[na]
        return pad_x + bx * s, PAD_Y + by * s, br * s

    layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # 題（真ん中の上。左右に朱の線）
    dai = Moji(hyo_["dai"], f_dai, fuchi=6)
    dx0 = TSUGIME - dai.w / SS / 2
    dai.kaku(d, dx0 * SS, DAI_Y * SS)
    for x0, x1 in ((RETSU["L"][0], dx0 - 36), (dx0 + dai.w / SS + 36, RETSU["R"][1])):
        d.rounded_rectangle((x0 * SS, (DAI_Y - 4) * SS, x1 * SS, (DAI_Y + 4) * SS), radius=4 * SS, fill=SHU)

    # 札と線
    sen: list[tuple[float, float, float, float]] = []
    for na, gawa, y, g1, g2 in hyo_["fuda"]:
        x0, x1 = RETSU[gawa]
        b1 = kumu_ichi(g1, f_moji, f_shirushi)
        b2 = kumu_ichi(g2, f_moji, f_shirushi) if g2 else []
        haba_max = (x1 - x0) * SS
        for b in (b1, b2):
            if haba(b) > haba_max:  # 入らなければ文字を横に詰める
                mo = [p for p in b if isinstance(p, Moji)]
                hoka = haba(b) - sum(p.w for p in mo)
                yoko = (haba_max - hoka) / sum(p.w0 for p in mo)
                assert yoko >= TSUME_GENDO, f"札が入らない: {g1} {g2} ({yoko:.2f})"
                for p in mo:
                    p.yoko = yoko
                print(f"横に詰めた: {g1} {g2} → {yoko:.2f}")
        for i, b in enumerate((b1, b2)):
            if not b:
                continue
            cy = (y + i * GYO2) * SS
            narabe(d, b, x0 * SS if gawa == "R" else x1 * SS - haba(b), cy)
        # 線は 1 行目の列の内側の端から、ボタンの縁まで
        bx, by, br = ichi(na)
        hx = x1 + 14 if gawa == "L" else x0 - 14
        vx, vy = bx - hx, by - y
        nagasa = (vx * vx + vy * vy) ** 0.5
        sen.append((hx, y, bx - vx / nagasa * br, by - vy / nagasa * br))

    # 線（先に和紙色の縁、その上に朱）。両端に丸
    sen_layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    ds = ImageDraw.Draw(sen_layer)
    for haba_, iro, r in ((SEN + 2 * SEN_FUCHI, KAMI, 9 + SEN_FUCHI), (SEN, SHU, 9)):
        for x0, y0, x1, y1 in sen:
            ds.line((x0 * SS, y0 * SS, x1 * SS, y1 * SS), fill=iro, width=haba_ * SS)
            for x, y in ((x0, y0), (x1, y1)):
                ds.ellipse(((x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS), fill=iro)
    for x0, y0, x1, y1 in sen:
        rr = 4
        ds.ellipse(((x1 - rr) * SS, (y1 - rr) * SS, (x1 + rr) * SS, (y1 + rr) * SS), fill=KIN)

    out.alpha_composite(sen_layer.resize((W, H), Image.LANCZOS))
    out.alpha_composite(layer.resize((W, H), Image.LANCZOS))

    out = out.convert("RGB")
    out.save(os.path.join(OUT, f"kosatsu_pad_narabe{o}.png"))
    out.crop((0, 0, TSUGIME, H)).save(os.path.join(OUT, f"kosatsu_pad_hidari{o}.png"))
    out.crop((TSUGIME, 0, W, H)).save(os.path.join(OUT, f"kosatsu_pad_migi{o}.png"))
    out.resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(OUT, f"kosatsu_pad_narabe_50{o}.png"))
    print(f"できた（{gengo}）:", OUT)


if __name__ == "__main__":
    sys.exit(main())
