#!/opt/homebrew/bin/python3.11
"""ロビーの高札「操作」の一枚絵を組む（musou #277）。

使い方:  /opt/homebrew/bin/python3.11 kosatsu.py
入力:    gen_bg/bg.png（codex の背景。文字なし）、gen_kiki/kiki.png（codex の機器の絵。文字なし）
出力:    out/kosatsu_hidari.png（左 1024x1024）、out/kosatsu_migi.png（右 1024x1024）、
         out/kosatsu_narabe.png（並べた 2048x1024）、out/kosatsu_narabe_50.png（50% の目安）、
         out/kosatsu_moji_nashi.png（文字を重ねる前の 2048x1024）

割り当てが変わったら、下の「表」だけを直して作り直す。
書き方:  (A) = 丸い印（コントローラーのボタン）  [Space] = 角の印（キー）  ほかはそのまま文字
"""

from __future__ import annotations

import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# ───────────────────────── 表（ここだけ直せば作り直せる） ─────────────────────────
DAI = "操作"
MIDASHI_HIDARI = "コントローラー"
MIDASHI_MIGI = "キーボード・マウス"
#        操作                          コントローラー            キーボード・マウス
HYO = [
    ("移動", "左スティック", "[W][A][S][D]・矢印キー"),
    ("カメラ", "右スティック", "右ドラッグ"),
    ("ジャンプ", "(A)", "[Space]"),
    ("通常攻撃（長押しで連続）", "(X)", "左クリック・[Z]"),
    ("チャージ攻撃", "(Y)", "右クリック・[X]・[E]"),
    ("ガード", "(L1)", "[Shift]"),
    ("緊急回避", "(L1) + 左スティック", "[Shift] + 移動"),
    ("奥義", "(B)", "[Q]"),
    ("秘計 1・2・3", "十字キー 左・上・右", "[1]・[2]・[3]"),
    ("イベントのスキップ", "(R1)", "[F]"),
]

# ───────────────────────── 配置（1024 の絵の中の px） ─────────────────────────
W, H = 2048, 1024
SS = 2  # 重ねる層は 2 倍で描いて縮める
TSUGIME = W // 2
TSUGIME_AKI = 28  # 継ぎ目の左右に空ける幅（文字・印を置かない）
SOTO = 92  # 左右の外の端から中身までの幅（枠 62 + 余白。下の隅の金具が x<90・y>885 まで出ているのでよける）
KAMI_HANI = (63, 75, 1985, 958)  # 背景の和紙の範囲（枠の内側）
ATAMA_Y0, ATAMA_Y1 = 82, 200  # 題と見出しの帯
SEN_Y = 206  # 見出しの下の朱の線（上の端）
SEN_H = 8
GYO_Y0 = 228  # 1 行目の上の端
GYO_H = 72  # 行送り
OBI_HAMIDASHI = 10  # 行の帯が中身より外へ出る幅
MOJI = 50  # 行の文字（字の高さ 44px 以上を下で確かめる）
SHIRUSHI_MOJI = 54  # 印の中の英数字
SHIRUSHI_H = 62  # 印の高さ
EISU_BAI = 1.08  # 文字の中の英数字は少し大きく描いて、かな・漢字と高さをそろえる
MIDASHI = 58
DAI_MOJI = 72
DAI_WAKU = 98  # 題の 1 文字の札の辺
SAITEI_TAKASA = 44
SUKIMA = 64  # 操作名と割り当ての間に欲しい幅。足りない行は操作名を横に詰める
TSUME_GENDO = 0.86  # 横に詰める下限
KAZARI_KESU_Y = 204  # 和紙の上の飾り（朱の筆・金箔・もみじ）は、これより下を消す（文字の下になるため）

SUMI = (28, 22, 18)
KAMI = (250, 240, 214)
SHU = (200, 48, 34)
KIN = (214, 164, 60)

FONT_W8 = "/System/Library/Fonts/ヒラギノ角ゴシック W8.ttc"
FONT_W9 = "/System/Library/Fonts/ヒラギノ角ゴシック W9.ttc"

KOKO = os.path.dirname(os.path.abspath(__file__))
BG = os.path.join(KOKO, "gen_bg", "bg.png")
KIKI = os.path.join(KOKO, "gen_kiki", "kiki.png")
OUT = os.path.join(KOKO, "out")

# 約物は空きを詰める（字送りを em の割合で。ずらしは描く前に左へ寄せる分）
TSUME = {"（": (0.52, 0.48), "）": (0.52, 0.0), "・": (0.56, 0.22), " ": (0.34, 0.0)}


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size * SS, index=0)


def ji_takasa(f: ImageFont.FreeTypeFont, s: str) -> float:
    """実際に描かれる字の高さ（1024 の絵の中の px）。"""
    im = Image.new("L", (f.size * (len(s) + 1), f.size * 2), 0)
    ImageDraw.Draw(im).text((0, f.size // 2), s, font=f, fill=255)
    b = im.getbbox()
    return (b[3] - b[1]) / SS


# ───────────────────────── 並べる部品 ─────────────────────────
class Moji:
    """そのままの文字。約物は詰める。"""

    def __init__(self, s: str, f: ImageFont.FreeTypeFont, iro=SUMI, fuchi: int = 0):
        self.s, self.f, self.iro, self.fuchi = s, f, iro, fuchi
        self.f_eisu = ImageFont.truetype(f.path, round(f.size * EISU_BAI), index=0)
        self.yoko = 1.0  # 横に詰める割合
        self.w0 = sum(self._okuri(c) for c in s)

    @property
    def w(self) -> float:
        return self.w0 * self.yoko

    def _font(self, c: str) -> ImageFont.FreeTypeFont:
        return self.f_eisu if c.isascii() and c.isalnum() else self.f

    def _okuri(self, c: str) -> float:
        if c in TSUME:
            return self.f.size * TSUME[c][0]
        return self._font(c).getlength(c)

    def _kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        for fuchi in (True, False) if self.fuchi else (False,):  # 先に縁、その上に字
            xx = x
            for c in self.s:
                zure = self.f.size * TSUME[c][1] if c in TSUME else 0
                if fuchi:
                    d.text((xx - zure, cy), c, font=self._font(c), fill=KAMI, anchor="lm", stroke_width=self.fuchi * SS, stroke_fill=KAMI)
                else:
                    d.text((xx - zure, cy), c, font=self._font(c), fill=self.iro, anchor="lm")
                xx += self._okuri(c)

    def kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        if self.yoko == 1.0:
            self._kaku(d, x, cy)
            return
        # 別の紙に描いてから横だけ縮めて貼る
        h = self.f.size * 2
        tmp = Image.new("RGBA", (round(self.w0) + 8, h), (0, 0, 0, 0))
        self._kaku(ImageDraw.Draw(tmp), 0, h / 2)
        tmp = tmp.resize((round(tmp.width * self.yoko), h), Image.LANCZOS)
        d._image.alpha_composite(tmp, (round(x), round(cy - h / 2)))  # d._image = 描いている層


class Shirushi:
    """ボタン・キーの印。maru = 丸（長い名前は小判）、kaku = 角。色は 1 色だけ。"""

    def __init__(self, s: str, f: ImageFont.FreeTypeFont, maru: bool):
        self.s, self.f, self.maru = s, f, maru
        self.h = SHIRUSHI_H * SS
        tw = f.getlength(s)
        self.w = max(self.h, tw + (34 if maru else 26) * SS)

    def kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        h, w = self.h, self.w
        y0 = cy - h / 2
        if self.maru:
            r = h / 2
            d.rounded_rectangle((x, y0, x + w, y0 + h), radius=r, fill=SUMI)
            d.rounded_rectangle(
                (x + 4 * SS, y0 + 4 * SS, x + w - 4 * SS, y0 + h - 4 * SS),
                radius=r - 4 * SS,
                outline=KIN,
                width=2 * SS,
            )
        else:
            r = 10 * SS
            # 下に厚みを付けてキーに見せる
            d.rounded_rectangle((x, y0 + 5 * SS, x + w, y0 + h + 3 * SS), radius=r, fill=(92, 70, 52))
            d.rounded_rectangle((x, y0 - 2 * SS, x + w, y0 + h - 4 * SS), radius=r, fill=SUMI)
            cy -= 3 * SS
        d.text((x + w / 2, cy), self.s, font=self.f, fill=KAMI, anchor="mm")


class Aki:
    def __init__(self, w: float):
        self.w = w * SS

    def kaku(self, d, x, cy):
        pass


def kumu(shiki: str, f_moji, f_shirushi) -> list:
    """「(A) + 左スティック」のような書き方を部品の並びにする。"""
    out: list = []
    for m in re.finditer(r"\(([^)]+)\)|\[([^\]]+)\]|([^(\[]+)", shiki):
        if m.group(1):
            out.append(Shirushi(m.group(1), f_shirushi, True))
        elif m.group(2):
            out.append(Shirushi(m.group(2), f_shirushi, False))
        else:
            t = m.group(3)
            # 印と文字の間は少し空ける
            if out and isinstance(out[-1], Shirushi) and not t.startswith((" ", "・")):
                out.append(Aki(8))
            out.append(Moji(t, f_moji))
        if len(out) >= 2 and isinstance(out[-1], Shirushi) and isinstance(out[-2], Shirushi):
            out.insert(-1, Aki(8))
    return out


def haba(buhin: list) -> float:
    return sum(b.w for b in buhin)


# ───────────────────────── 背景 ─────────────────────────
def haikei() -> Image.Image:
    """codex の背景を 2048x1024 に合わせる。横が足りなければ、左右の端を保って真ん中を重ねてつなぐ。"""
    src = Image.open(BG).convert("RGB")
    sw, sh = src.size
    scale = H / sh
    nw = round(sw * scale)
    src = src.resize((nw, H), Image.LANCZOS)
    if nw >= W:
        x = (nw - W) // 2
        return kazari_kesu(src.crop((x, 0, x + W, H)))
    # 左 = 元の左、右 = 元の右。重なる真ん中をなだらかに混ぜる
    hidari = Image.new("RGB", (W, H))
    hidari.paste(src, (0, 0))
    migi = Image.new("RGB", (W, H))
    migi.paste(src, (W - nw, 0))
    a0, a1 = W - nw, nw  # 両方に絵がある範囲
    m0 = a0 + (a1 - a0) // 4
    m1 = a1 - (a1 - a0) // 4
    mask = Image.new("L", (W, 1))
    mask.putdata([0 if x < m0 else 255 if x >= m1 else round(255 * (x - m0) / (m1 - m0)) for x in range(W)])
    return Image.composite(migi, hidari, mask.resize((W, H)))


def kazari_kesu(im: Image.Image) -> Image.Image:
    """和紙の左右の端の飾りのうち、行の文字の下になる分を、内側の無地の和紙で埋める。
    上の隅の朱の筆と、四隅の金具は残す。"""
    kx0, ky0, kx1, ky1 = KAMI_HANI
    haba_, zure = 250, 270  # 端からこの幅を見て、この分だけ内側の和紙を写す
    out = im.copy()

    def futoraseru(m: np.ndarray, n: int) -> Image.Image:
        return Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.MaxFilter(n))

    for hidari in (True, False):
        box = (kx0, ky0, kx0 + haba_, ky1) if hidari else (kx1 - haba_, ky0, kx1, ky1)
        dx = zure if hidari else -zure
        moto = im.crop((box[0] + dx, box[1], box[2] + dx, box[3]))
        a = np.asarray(im.crop(box)).astype(int)
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        yy = np.arange(a.shape[0])[:, None] + ky0
        xx = np.arange(a.shape[1])[None, :]
        hashi = xx if hidari else a.shape[1] - 1 - xx  # 枠からの距離
        hi_kami = b < 165  # 和紙でない色（朱・金・輪郭）
        kin = (g - b > 80) & (g > 110)
        # 下の隅の金具は守る（金と輪郭を拾い、中の明るい照りも含めるために穴を閉じる）
        kanagu = (yy > 870) & (hashi < 125) & (kin | (r < 130))
        kanagu_im = Image.fromarray((kanagu * 255).astype("uint8"))
        kanagu = np.asarray(kanagu_im.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.MinFilter(13))) > 0
        # 行の下になる飾り。上の隅の筆はなだらかに消える
        m1 = np.asarray(futoraseru(hi_kami & ~kanagu, 11)).astype(float) / 255
        m1 *= np.clip((yy - (KAZARI_KESU_Y - 34)) / 34, 0, 1)
        # 見出しの帯に残る金箔のかけら（上の隅の金具より下）
        m2 = np.asarray(futoraseru(kin & (yy >= 150) & (yy < KAZARI_KESU_Y), 9)).astype(float) / 255
        m = np.maximum(m1, m2)
        mask = Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2.2))
        mask = Image.fromarray((np.asarray(mask) * ~kanagu).astype("uint8"))
        out.paste(moto, box[:2], mask)
    # 枠の内側の輪郭に沿って残る朱の細い筋を、同じ列の飾りのない行の色で置き換える
    o = np.asarray(out).copy()
    y0, y1 = KAZARI_KESU_Y, ky1 + 6
    for xs in (range(kx0 - 5, kx0 + 2), range(kx1 - 1, kx1 + 6)):
        for x in xs:
            col = o[y0:y1, x].astype(int)
            aka = (col[:, 0] > 150) & (col[:, 1] < 170) & (col[:, 2] < 130) & (col[:, 0] - col[:, 1] > 60)
            if 0 < aka.sum() < len(col) * 0.6:  # 列そのものが枠の色のときは触らない
                ii = np.nonzero(aka)[0]
                o[y0 + ii, x] = o[290 + ii % 40, x]
    return Image.fromarray(o)


def kiki_kirinuki() -> tuple[Image.Image, Image.Image]:
    """機器の絵の白地を抜き、左（コントローラー）と右（キーボード・マウス）に分ける。"""
    im = Image.open(KIKI).convert("RGB")
    w, h = im.size
    work = im.copy()
    key = (255, 0, 255)
    for p in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (w // 2, h - 1)]:
        if work.getpixel(p) != key:
            ImageDraw.floodfill(work, p, key, thresh=40)
    alpha = Image.fromarray(((np.asarray(work) != key).any(axis=2) * 255).astype("uint8"))
    alpha = alpha.filter(ImageFilter.GaussianBlur(0.8))
    rgba = im.convert("RGBA")
    rgba.putalpha(alpha)
    # 絵のある列をまとめ、いちばん広い空きで左右に分ける
    cols = [alpha.crop((x, 0, x + 1, h)).getbbox() is not None for x in range(w)]
    best, run0 = (0, 0, 0), None
    first = cols.index(True)
    last = w - 1 - cols[::-1].index(True)
    for x in range(first, last + 1):
        if not cols[x]:
            if run0 is None:
                run0 = x
        elif run0 is not None:
            if x - run0 > best[0]:
                best = (x - run0, run0, x)
            run0 = None
    assert best[0] > 10, "機器の絵が左右に分かれていない"
    a = rgba.crop((0, 0, best[1], h))
    b = rgba.crop((best[2], 0, w, h))
    return a.crop(a.getbbox()), b.crop(b.getbbox())


# ───────────────────────── 組む ─────────────────────────
def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    base = haikei().convert("RGBA")
    base.convert("RGB").save(os.path.join(OUT, "kosatsu_haikei.png"))

    f_moji = font(FONT_W8, MOJI)
    f_shirushi = font(FONT_W9, SHIRUSHI_MOJI)
    f_midashi = font(FONT_W9, MIDASHI)
    f_dai = font(FONT_W9, DAI_MOJI)

    # 字の高さの確かめ（読めることが最優先）
    f_eisu = ImageFont.truetype(FONT_W8, round(MOJI * SS * EISU_BAI), index=0)
    takasa = {}
    for na, f, ji in (("行", f_moji, "操ジ左"), ("行の英数字", f_eisu, "123"), ("印", f_shirushi, "AXLR1QF")):
        for c in ji:
            t = ji_takasa(f, c)
            takasa[f"{na} {c}"] = t
            assert t >= SAITEI_TAKASA, f"字が低い: {na} {c} {t}px"
    print("字の高さ(px):", takasa)
    print(f"行の字の高さ 操={ji_takasa(f_moji, '操')}px ジ={ji_takasa(f_moji, 'ジ')}px 見出し コ={ji_takasa(f_midashi, 'コ')}px")

    layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    hanni = []  # (何か, x0, x1) 1024 の絵の px。あとで安全な範囲に入っているか確かめる

    han = [  # 左右それぞれの中身の範囲
        (SOTO, TSUGIME - TSUGIME_AKI),
        (TSUGIME + TSUGIME_AKI, W - SOTO),
    ]

    # 行の帯（1 行おき。左右で同じ高さ）
    for i in range(len(HYO)):
        if i % 2 == 0:
            y0 = GYO_Y0 + i * GYO_H
            for x0, x1 in han:
                d.rounded_rectangle(
                    ((x0 - OBI_HAMIDASHI) * SS, (y0 + 3) * SS, (x1 + OBI_HAMIDASHI) * SS, (y0 + GYO_H - 3) * SS),
                    radius=14 * SS,
                    fill=(120, 84, 40, 44),
                )

    # 見出しの下の朱の線
    for x0, x1 in han:
        d.rounded_rectangle(
            ((x0 - OBI_HAMIDASHI) * SS, SEN_Y * SS, (x1 + OBI_HAMIDASHI) * SS, (SEN_Y + SEN_H) * SS),
            radius=SEN_H * SS // 2,
            fill=SHU,
        )

    # 題（継ぎ目の左右に 1 文字ずつ、朱の札）
    assert len(DAI) == 2
    cy_atama = (ATAMA_Y0 + ATAMA_Y1) / 2
    dai_x = [(TSUGIME - TSUGIME_AKI - DAI_WAKU, TSUGIME - TSUGIME_AKI), (TSUGIME + TSUGIME_AKI, TSUGIME + TSUGIME_AKI + DAI_WAKU)]
    for c, (x0, x1) in zip(DAI, dai_x):
        y0 = cy_atama - DAI_WAKU / 2
        d.rounded_rectangle((x0 * SS, (y0 + 5) * SS, x1 * SS, (y0 + DAI_WAKU + 5) * SS), radius=16 * SS, fill=(120, 26, 18))
        d.rounded_rectangle((x0 * SS, y0 * SS, x1 * SS, (y0 + DAI_WAKU) * SS), radius=16 * SS, fill=SHU)
        d.rounded_rectangle(
            ((x0 + 6) * SS, (y0 + 6) * SS, (x1 - 6) * SS, (y0 + DAI_WAKU - 6) * SS),
            radius=11 * SS,
            outline=KIN,
            width=3 * SS,
        )
        d.text(((x0 + x1) / 2 * SS, (y0 + DAI_WAKU / 2) * SS), c, font=f_dai, fill=(255, 248, 228), anchor="mm")
        hanni.append((f"題 {c}", x0, x1))

    # 見出し（機器の絵 + 文字）。題の札をよけた範囲の真ん中に置く
    e_pad, e_kb = kiki_kirinuki()
    midashi_han = [(han[0][0], dai_x[0][0] - 20), (dai_x[1][1] + 20, han[1][1])]
    e_takasa = ATAMA_Y1 - ATAMA_Y0 - 8
    harumono = []
    for (x0, x1), e, s in zip(midashi_han, (e_pad, e_kb), (MIDASHI_HIDARI, MIDASHI_MIGI)):
        m = Moji(s, f_midashi, fuchi=6)  # 隅の朱の筆に掛かっても読めるように和紙色の縁
        eh = e_takasa
        ew = e.width * eh / e.height
        aki = 22
        zen = ew + aki + m.w / SS
        if zen > x1 - x0:  # 入らなければ絵を縮める
            ew = x1 - x0 - aki - m.w / SS
            eh = e.height * ew / e.width
            zen = x1 - x0
        x = x0 + (x1 - x0 - zen) / 2
        harumono.append((e, round(x), round(cy_atama - eh / 2), round(ew), round(eh)))
        m.kaku(d, (x + ew + aki) * SS, cy_atama * SS)
        hanni.append((f"見出し {s}", x, x + zen))

    # 行（操作名は左寄せ、割り当ては右寄せ。左右で同じ順・同じ高さ）
    for i, (na, pad, kb) in enumerate(HYO):
        cy = GYO_Y0 + i * GYO_H + GYO_H / 2
        kumi = [(x0, x1, shiki, Moji(na, f_moji), kumu(shiki, f_moji, f_shirushi)) for (x0, x1), shiki in zip(han, (pad, kb))]
        # 操作名が長くて割り当てとの間が足りない行は、操作名を横に詰める。左右で同じ割合にそろえる
        yoko = 1.0
        for x0, x1, shiki, n, b in kumi:
            if (x1 - x0) - (n.w0 + haba(b)) / SS < SUKIMA:
                yoko = min(yoko, max(TSUME_GENDO, ((x1 - x0 - SUKIMA) * SS - haba(b)) / n.w0))
        if yoko < 1.0:
            print(f"横に詰めた: {na} → {yoko:.2f}")
        for x0, x1, shiki, n, b in kumi:
            n.yoko = yoko
            bw = haba(b)
            sukima = (x1 - x0) - (n.w + bw) / SS
            assert sukima >= 40, f"行が入らない: {na} / {shiki}（残り {sukima:.0f}px）"
            n.kaku(d, x0 * SS, cy * SS)
            x = x1 * SS - bw
            for p_ in b:
                p_.kaku(d, x, cy * SS)
                x += p_.w
            # 実際に描いた範囲（操作名の左端〜右端、割り当ての左端〜右端）
            hanni.append((f"{na}", x0, x0 + n.w / SS))
            hanni.append((f"{na} / {shiki}", x1 - bw / SS, x1))

    # 安全な範囲の確かめ（継ぎ目をまたがない・外の枠に掛からない）
    for nani, x0, x1 in hanni:
        hidari = x0 >= SOTO - 1 and x1 <= TSUGIME - TSUGIME_AKI + 1
        migi = x0 >= TSUGIME + TSUGIME_AKI - 1 and x1 <= W - SOTO + 1
        assert hidari or migi, f"範囲の外: {nani} {x0:.0f}-{x1:.0f}"
    assert GYO_Y0 + len(HYO) * GYO_H <= H - 50, "行が下へはみ出す"

    # 重ねる
    moji_nashi = base.copy()
    kage_nashi = layer.resize((W, H), Image.LANCZOS)
    out = base.copy()
    for e, x, y, ew, eh in harumono:
        es = e.resize((ew, eh), Image.LANCZOS)
        out.alpha_composite(es, (x, y))
        moji_nashi.alpha_composite(es, (x, y))
    out.alpha_composite(kage_nashi)
    # 重ねた層が継ぎ目の列を汚していないこと（帯・線も継ぎ目の手前で止める）
    seam = kage_nashi.crop((TSUGIME - 8, 0, TSUGIME + 8, H)).getchannel("A").getbbox()
    assert seam is None, f"継ぎ目に何か載っている: {seam}"

    out = out.convert("RGB")
    out.save(os.path.join(OUT, "kosatsu_narabe.png"))
    out.crop((0, 0, TSUGIME, H)).save(os.path.join(OUT, "kosatsu_hidari.png"))
    out.crop((TSUGIME, 0, W, H)).save(os.path.join(OUT, "kosatsu_migi.png"))
    out.resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(OUT, "kosatsu_narabe_50.png"))
    moji_nashi.convert("RGB").save(os.path.join(OUT, "kosatsu_moji_nashi.png"))
    print("できた:", OUT)


if __name__ == "__main__":
    sys.exit(main())
