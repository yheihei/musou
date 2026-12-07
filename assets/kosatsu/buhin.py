"""ロビーの高札の絵を組む道具の、共通の部品（musou #277・#335）。

kosatsu.py（操作の高札）と kosatsu2.py（チャージ攻撃と守りの高札）が読む。
文字（約物を詰める）、ボタン・キーの印、太い矢印、「(A) + 左スティック」の書き方を部品の並びにする kumu を持つ。
言語（ja・en。#394）は gengo_erabu で選ぶ。言語で変わるのは、文字の中の ASCII の記号を描くフォントだけ。
ここを変えたら、両方の高札を ja・en とも作り直して見比べる（ja の出力は 1px も変えない）。
"""

from __future__ import annotations

import re

from PIL import Image, ImageDraw, ImageFont

SS = 2  # 重ねる層は 2 倍で描いて縮める
SHIRUSHI_H = 62  # 印の高さ（1024 の絵の中の px）
EISU_BAI = 1.08  # 文字の中の英数字は少し大きく描いて、かな・漢字と高さをそろえる
SAITEI_TAKASA = 44  # 字の高さの下限（1024 の絵の中の px。ロビーの立つ位置から読める大きさ）

SUMI = (28, 22, 18)
KAMI = (250, 240, 214)
SHU = (200, 48, 34)
KIN = (214, 164, 60)

FONT_W8 = "/System/Library/Fonts/ヒラギノ角ゴシック W8.ttc"
FONT_W9 = "/System/Library/Fonts/ヒラギノ角ゴシック W9.ttc"

# 約物は空きを詰める（字送りを em の割合で。ずらしは描く前に左へ寄せる分）
# 「/」は英語版の区切り（Left Click/[Z]）。印のとなりでも文字のとなりでも、左右の空きが同じになる字送りにする
TSUME = {"（": (0.52, 0.48), "）": (0.52, 0.0), "・": (0.56, 0.22), " ": (0.34, 0.0), "/": (0.72, -0.055)}

GENGO = ("ja", "en")  # 作れる言語。既定は ja（今のロビーの札）


def gengo_erabu(gengo: str) -> str:
    """文字の描き方を言語に合わせる（道具の最初に 1 回呼ぶ）。出力の名前に付ける尾（ja は ""、en は "_en"）を返す。

    ja: 文字の中の英数字だけを EISU_BAI 倍で描く（記号はかな・漢字と同じ大きさ）。
    en: 文が英字なので、ASCII の記号（( ) + & , ? など）も英数字と同じフォント・同じ倍率で描く。
        英字の太さとベースラインは、日本語版の文字の中の英数字と同じになる。
    """
    assert gengo in GENGO, f"言語は {GENGO} のどれか: {gengo}"
    Moji.kigo_mo_eisu = gengo != "ja"
    return "" if gengo == "ja" else f"_{gengo}"


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size * SS, index=0)


def ji_takasa(f: ImageFont.FreeTypeFont, s: str) -> float:
    """実際に描かれる字の高さ（1024 の絵の中の px）。"""
    im = Image.new("L", (f.size * (len(s) + 1), f.size * 2), 0)
    ImageDraw.Draw(im).text((0, f.size // 2), s, font=f, fill=255)
    b = im.getbbox()
    return (b[3] - b[1]) / SS


class Moji:
    """そのままの文字。約物は詰める。"""

    kigo_mo_eisu = False  # True なら ASCII の記号も英数字のフォントで描く（gengo_erabu が決める）

    def __init__(self, s: str, f: ImageFont.FreeTypeFont, iro=SUMI, fuchi: int = 0):
        self.s, self.f, self.iro, self.fuchi = s, f, iro, fuchi
        self.f_eisu = ImageFont.truetype(f.path, round(f.size * EISU_BAI), index=0)
        self.yoko = 1.0  # 横に詰める割合
        self.w0 = sum(self._okuri(c) for c in s)

    @property
    def w(self) -> float:
        return self.w0 * self.yoko

    def _font(self, c: str) -> ImageFont.FreeTypeFont:
        if self.kigo_mo_eisu:
            return self.f_eisu if c.isascii() and c != " " else self.f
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
        # 別の紙に描いてから横だけ縮めて貼る（縁のある字は、縁の幅だけ紙を左右に広げる）
        h = self.f.size * 2
        fuchi = self.fuchi * SS
        tmp = Image.new("RGBA", (round(self.w0) + 8 + 2 * fuchi, h), (0, 0, 0, 0))
        self._kaku(ImageDraw.Draw(tmp), fuchi, h / 2)
        tmp = tmp.resize((round(tmp.width * self.yoko), h), Image.LANCZOS)
        d._image.alpha_composite(tmp, (round(x - fuchi * self.yoko), round(cy - h / 2)))  # d._image = 描いている層


class Shirushi:
    """ボタン・キーの印。maru = 丸（長い名前は小判）、kaku = 角。

    色を渡さなければ、墨の地に和紙色の字（丸は内側に金の細い輪）。操作の高札はこの形だけを使う。
    nuri = 地、ji = 字、wa = 丸の内側の細い輪（None で描かない）、soto = 丸の外の太い縁（None で描かない）、h = 高さ、
    en = True で 1 文字の丸を正円にする（幅 = 高さ）。
    """

    def __init__(
        self, s: str, f: ImageFont.FreeTypeFont, maru: bool, nuri=SUMI, ji=KAMI, wa=KIN, soto=None, h: int = SHIRUSHI_H, en: bool = False
    ):
        self.s, self.f, self.maru = s, f, maru
        self.nuri, self.ji, self.wa, self.soto = nuri, ji, wa, soto
        self.h = h * SS
        tw = f.getlength(s)
        self.w = self.h if en else max(self.h, tw + (34 if maru else 26) * SS)

    def kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        h, w = self.h, self.w
        y0 = cy - h / 2
        if self.maru:
            r = h / 2
            if self.soto is not None:
                d.rounded_rectangle((x, y0, x + w, y0 + h), radius=r, fill=self.soto)
                d.rounded_rectangle((x + 5 * SS, y0 + 5 * SS, x + w - 5 * SS, y0 + h - 5 * SS), radius=r - 5 * SS, fill=self.nuri)
            else:
                d.rounded_rectangle((x, y0, x + w, y0 + h), radius=r, fill=self.nuri)
            if self.wa is not None:
                d.rounded_rectangle(
                    (x + 4 * SS, y0 + 4 * SS, x + w - 4 * SS, y0 + h - 4 * SS),
                    radius=r - 4 * SS,
                    outline=self.wa,
                    width=2 * SS,
                )
        else:
            r = 10 * SS
            # 下に厚みを付けてキーに見せる
            d.rounded_rectangle((x, y0 + 5 * SS, x + w, y0 + h + 3 * SS), radius=r, fill=(92, 70, 52))
            d.rounded_rectangle((x, y0 - 2 * SS, x + w, y0 + h - 4 * SS), radius=r, fill=self.nuri)
            cy -= 3 * SS
        d.text((x + w / 2, cy), self.s, font=self.f, fill=self.ji, anchor="mm")


class Aki:
    def __init__(self, w: float):
        self.w = w * SS

    def kaku(self, d, x, cy):
        pass


class Sankaku:
    """右向きの三角（「次に押す」の印）。w・h は 1024 の絵の中の px。"""

    def __init__(self, w: float, h: float, iro=SHU):
        self.w, self.h, self.iro = w * SS, h * SS, iro

    def kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        d.polygon([(x, cy - self.h / 2), (x + self.w, cy), (x, cy + self.h / 2)], fill=self.iro)


class Yajirushi:
    """太い矢印（十字キーの向き）。フォントの矢印は細くて遠くから読めないので、形で描く。muki = ← ↑ → ↓ のどれか。"""

    MUKI = {"→": (1, 0), "←": (-1, 0), "↑": (0, -1), "↓": (0, 1)}

    def __init__(self, muki: str, iro=SUMI, okisa: float = 48):
        self.muki, self.iro, self.o = self.MUKI[muki], iro, okisa * SS
        self.w = self.o

    def kaku(self, d: ImageDraw.ImageDraw, x: float, cy: float):
        o = self.o
        cx = x + o / 2
        # 右向きの形（中心が原点）。軸の太さは字の縦の線と同じくらい
        futosa, atama = o * 0.15, o * 0.5
        katachi = [
            (-o / 2, -futosa),
            (o / 2 - atama, -futosa),
            (o / 2 - atama, -o * 0.46),
            (o / 2, 0),
            (o / 2 - atama, o * 0.46),
            (o / 2 - atama, futosa),
            (-o / 2, futosa),
        ]
        ux, uy = self.muki
        d.polygon([(cx + px * ux - py * uy, cy + px * uy + py * ux) for px, py in katachi], fill=self.iro)


def kumu(shiki: str, f_moji, f_shirushi, iro=SUMI, shirushi_iro: dict | None = None, shirushi_h: int = SHIRUSHI_H) -> list:
    """「(A) + 左スティック」のような書き方を部品の並びにする。

    (A) = 丸い印、[Space] = 角の印、← ↑ → ↓ = 太い矢印、ほかはそのまま文字。
    iro = 文字の色。shirushi_iro = 印の名前ごとの色（{"Y": dict(nuri=KIN, ji=SUMI, ...)}）。無い名前はいつもの墨の印。
    """
    out: list = []
    for m in re.finditer(r"\(([^)]+)\)|\[([^\]]+)\]|([^(\[]+)", shiki):
        if m.group(1) or m.group(2):
            na = m.group(1) or m.group(2)
            out.append(Shirushi(na, f_shirushi, bool(m.group(1)), h=shirushi_h, **((shirushi_iro or {}).get(na, {}))))
        else:
            t = m.group(3)
            # 印と文字の間は少し空ける
            if out and isinstance(out[-1], Shirushi) and not t.startswith((" ", "・", "/")):
                out.append(Aki(8))
            for hen in re.split("([←↑→↓])", t):
                if hen:
                    out.append(Yajirushi(hen, iro) if hen in Yajirushi.MUKI else Moji(hen, f_moji, iro))
        if len(out) >= 2 and isinstance(out[-1], Shirushi) and isinstance(out[-2], Shirushi):
            out.insert(-1, Aki(8))
    return out


def haba(buhin: list) -> float:
    return sum(b.w for b in buhin)


def narabe(d: ImageDraw.ImageDraw, buhin: list, x: float, cy: float) -> float:
    """部品を左から並べて描く（x・cy は描いている層の px）。右の端を返す。"""
    for b in buhin:
        b.kaku(d, x, cy)
        x += b.w
    return x
