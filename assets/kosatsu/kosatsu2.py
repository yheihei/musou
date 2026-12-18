#!/opt/homebrew/bin/python3.11
"""ロビーの高札「チャージ攻撃と守り」の一枚絵を組む（musou #335）。操作の高札（kosatsu.py、#277）のとなりに立てる 2 枚目。

使い方:  /opt/homebrew/bin/python3.11 kosatsu2.py [--gengo ja|en]
         既定は ja（日本語の人に出す札）。en は英語版（#394。日本語の設定でない人に出す札）で、出力の名前の尾に _en が付く
         （kosatsu2_1_en.png〜kosatsu2_4_en.png …。背景の kosatsu2_haikei.png は言語で変わらない）
入力:    gen_bg2/bg.png（codex の背景。文字なし。3:1 を鋲 4 つぶん継ぎ足して 4:1 にする）、
         gen_waza/c1.png〜c6.png・g1.png〜g3.png（codex の技の絵。文字なし・白地）
出力:    out/kosatsu2_1.png〜kosatsu2_4.png（左から 1〜4。各 1024x1024。この 4 枚を上げる）、
         out/kosatsu2_narabe.png（並べた 4096x1024）、out/kosatsu2_narabe_25.png（25% の目安）、
         out/kosatsu2_haikei.png（文字を重ねる前の 4096x1024）

1〜3 枚目がチャージ攻撃（C1・C4 / C2・C5 / C3・C6）、4 枚目が守り。どの札も 1024 の継ぎ目にかからない。
載せる中身は下の「表」。元はコード（InputMap.luau、Combo.luau の chargeIndex、Config.luau の Bukishu 節と GuardCounter 節、
GuardCounter.luau、Damage.luau、JoninKotaiService の予備動作の色）。そこが変わったら表を直して、ja と en の両方を作り直す。
書き方:  (攻撃) = 丸い札（操作の名前。表の botan の字）  [Shift] = 角の印（キー）  <L> = 肩のボタンの印  ほかはそのまま文字
英語の文: 用語は docs/i18n/glossary.md の訳（Attack・Charge Attack・Guard。タッチのボタンは Attack・Charge）。
         英字は日本語より横に長いので、入らない所は 訳を短くする → 字を横に詰める（下限 TSUME_GENDO）の順で直す。
         配置の決め方は ja と同じで、違うのは下の表だけ。kumu を通る文（下の帯・守りの行・押し方）には ( ) [ ] を文字として書けない。

絵の描き直し（Mac の codex、Astra / low。#277 と同じ呼び方。作業フォルダ W はリポジトリの外に置く）:
  codex exec -m gpt-6-astra -c model_reasoning_effort="low" --skip-git-repo-check -C "$W" -s workspace-write \\
      --add-dir "$HOME/.codex/generated_images" [-i c4.png] - < prompt_<名前>.txt
  背景は gen_bg2/prompt_bg.txt（4:1 を頼んで 3:1 の 2172x724 が返った）。
  技の絵は gen_waza/prompt_<名前>.txt。c4 を最初に描かせ、ほかの 8 枚は c4.png をお手本（-i）に付けて人物と画風をそろえた。
  c4 のお手本は公式の顔絵 3 枚（assets/faces の jin・hayate・karisakuya の kao.png を横に並べた 1 枚）で、絵柄だけを合わせた
  （主人公は誰でもない頭巾の忍者。武器は持たせない）。
  codex の絵は 1774x887。gen_waza には 1024x512 に縮めて置いてある。
"""

from __future__ import annotations

import argparse
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from buhin import (
    EISU_BAI,
    FONT_W8,
    FONT_W9,
    GENGO,
    KIN,
    SAITEI_TAKASA,
    SHU,
    SS,
    SUMI,
    Aki,
    Moji,
    Sankaku,
    Shirushi,
    font,
    gengo_erabu,
    haba,
    ji_takasa,
    kumu,
    narabe,
)
from kosatsu_pad import Hishi, kumu_ichi

# ───────────────────────── 表（ここだけ直せば作り直せる） ─────────────────────────
# ボタンは機種で名前が違う（X・Y、□・△ など）ので、ボタンの名前でなく、タッチのボタンと同じ操作の名前の札で書く
# （本人 2026-12-18。src/shared/MojiHyoHud.luau の TouchControls.Attack・ChargeKogeki）。表の botan が（通常攻撃, チャージ攻撃）の札の字、
# 表の文の (攻撃)・(チャージ) などはその札になる
# 言語ごとに同じ形の表を持つ（中身を変えたら両方を直す）。
#   dai        題（1 枚目）
#   botan      札の字（通常攻撃, チャージ攻撃）
#   shiki      式の文字（攻撃の札の後, チャージの札の後）。「[攻撃] × n ▶ [チャージ] で C(n+1)」
#   yomikae    読み替え（見出し, 通常攻撃, チャージ攻撃）。コントローラーは位置の印（<hidari> = 左の丸、<ue> = 上の丸）
#   dake       C1 の (Y) の後に書く「だけ」
#   waza       C1〜C6（Combo.chargeIndex = 通常攻撃の段数 + 1）。効き方の名前は 2 行まで。絵は gen_waza/c<n>.png
#   fuda       金の小札を付ける C
#   shita      下の帯（1〜3 枚目に 1 つずつ）。{…} は朱の太字
#   mamori_dai・mamori_oshikata  守りの題と押し方（InputMap.Guard の Gamepad・Keyboard）
#   mamori     守りの 3 つの欄（絵, 見出しの色, 見出し, 行…）。行の頭の「→ 」は朱の三角。火と爆発のことは書かない（本人 2026-12-05）
#   takasa     字の高さを確かめる字（文字, 名前, 見出し, 式）
HYO_GENGO = {
    "ja": dict(
        dai="チャージ攻撃",
        botan=("攻撃", "チャージ"),
        shiki=("× n", "で"),
        yomikae=[
            ("キーボード・マウス", "左クリック", "右クリック"),
            ("コントローラー", "<hidari>", "<ue>"),
        ],
        dake="だけ",
        waza=[
            ("前へ", "吹き飛ばす"),
            ("打ち上げる",),
            ("打ち上げて", "追い打ち"),
            ("周りを", "吹き飛ばす"),
            ("連続攻撃で", "たたみかける"),
            ("締めの大技", "前も周りも"),
        ],
        fuda={4: "囲まれたら"},
        shita=["(攻撃) は手早く続けて押す", "間が空くと {C1} にもどる", "{C6} の後も {C1} から"],
        mamori_dai="守り",
        mamori_oshikata="<L>・[Shift] を長押し",
        mamori=[
            ("g1", "sumi", "ガード", ["前からの攻撃を防ぐ"]),
            ("g2", "sumi", "ガードカウンター", ["受けた瞬間 (チャージ)", "前を吹き飛ばす"]),
            ("g3", "shu", "大技の合図", ["体が光り、足もとが赤い", "→ 敵を向いてガード"]),
        ],
        takasa=("押ジ左", "吹ガ前", "技ガ合", "回"),
    ),
    # 英語版（#394）
    "en": dict(
        dai="Charge Attack",
        botan=("Attack", "Charge"),
        shiki=("× n", ""),  # 英字の札は長く、C(n+1) まで入らない（札 C1〜C6 の並びで読める）
        yomikae=[
            ("Mouse", "Left Click", "Right Click"),
            ("Controller", "<hidari>", "<ue>"),
        ],
        dake="only",
        waza=[
            ("Blast", "Forward"),
            ("Launch",),
            ("Launch &", "Follow Up"),
            ("Blast", "Around"),
            ("Rapid", "Strikes"),
            ("Big Finisher", "All Around"),
        ],
        fuda={4: "vs Crowds"},
        shita=["Tap (Attack) fast in a row", "Too slow? Back to {C1}", "After {C6}, back to {C1}"],
        mamori_dai="Guard",
        mamori_oshikata="Hold <L>/[Shift]",
        mamori=[
            ("g1", "sumi", "Guard", ["Blocks front hits"]),
            ("g2", "sumi", "Guard Counter", ["(Charge) on hit", "Blasts foes ahead"]),
            ("g3", "shu", "Big Attack Cue", ["Glow, red ground", "→ Face it & guard"]),
        ],
        takasa=("", "", "", ""),  # 英字は下で大文字・数字を全部確かめる
    ),
}

# ───────────────────────── 配置（1024 の絵の中の px） ─────────────────────────
W, H = 4096, 1024
MAI = 4  # 1024 の絵の枚数
TSUGIME_AKI = 24  # 継ぎ目の左右に空ける幅（文字・印・札を置かない）
MAMORI_X = 3072  # ここから右が「守り」の欄（4 枚目）
# 背景（3:1 の絵を H に合わせた後の px）
TSUGI_KAZU = 4  # 継ぎ足す鋲の間の数
KAMI_HANI = (84, 93, 4011, 946)  # 継ぎ足した後の和紙の範囲（枠の内側。下で測って確かめる）
# 上の帯
ATAMA_CY = 147  # 題と式の中心
YOMIKAE_CY = (124, 178)  # 読み替えの 2 行の中心
SEN_Y, SEN_H = 198, 8  # 題の下の朱の線
DAI_X = 128  # 題の左の端
# 札（2 段 x 3 列）
FUDA_Y = (222, 536)
FUDA_H = 300
FUDA_X = [(100, 996), (1052, 2020), (2076, 3044)]  # 列ごとの左右の端
E_W, E_H = 420, 170  # 札の中の技の絵の枠（絵は枠に収まる大きさで真ん中に置く）
MAMORI_E_W = 340  # 守りの欄の絵の枠の幅（文字の幅を取るので少し狭い）
# 下の帯
SHITA_Y0, SHITA_Y1 = 848, 934
# 守りの欄
MAMORI_X0, MAMORI_X1 = 3116, 3990
MAMORI_RAN = [(222, 196), (432, 250), (696, 238)]  # 欄ごとの上の端と高さ
SHIKIRI_X, SHIKIRI_W = 3086, 10  # 朱の仕切り線（4 枚目の中に置く）
# 文字（字の高さ 44px 以上を下で確かめる）
MOJI = 50  # ふつうの文字
NA_MOJI = 60  # 効き方の名前
MIDASHI = 56  # 守りの欄の見出し
SHIKI_MOJI = 60  # 式の文字
SHIKI_C = 70  # 式の C(n+1)
C_MOJI = 76  # 札の C1〜C6
DAI_MOJI = 88
SHIRUSHI_MOJI = 54  # 印の中の英数字（[Shift] など）
BOTAN_MOJI = {"ja": 50, "en": 54}  # 攻撃・チャージの札の字（英字は大文字の高さを 44px 以上に）
X_H, Y_H = 70, 80  # 攻撃・チャージの札の高さ
TSUME_GENDO = 0.86  # 横に詰める下限

FUDA_NURI = (243, 227, 189)  # 札の紙（和紙より少し濃い）
MAMORI_KAMI = (0.956, 0.933, 0.893)  # 守りの欄の和紙に掛ける色（少し濃い紙）
MAMORI_NURI = (253, 243, 218)  # 守りの欄の中の札の紙（濃い紙の上で明るく）
AO = (52, 104, 172)  # ガード = 青
CHA = (104, 66, 34)  # 読み替えの見出しの色
SHIRO = (255, 248, 228)
SHU_KOI = (120, 26, 18)

# チャージ攻撃の札だけ金の地に墨の字（「最後に押すボタン」）
Y_IRO = dict(nuri=KIN, ji=SUMI, wa=None, soto=SUMI)

KOKO = os.path.dirname(os.path.abspath(__file__))
BG = os.path.join(KOKO, "gen_bg2", "bg.png")
WAZA_DIR = os.path.join(KOKO, "gen_waza")
OUT = os.path.join(KOKO, "out")


# ───────────────────────── 背景 ─────────────────────────
def byo(im: Image.Image) -> list[int]:
    """上の枠の鋲の中心の x（四隅の金具はのぞく）。"""
    a = np.asarray(im.crop((0, 0, im.width, 80))).astype(int)
    kin = (a[..., 0] > 200) & (a[..., 1] > 175) & (a[..., 2] < 130)
    xs = np.nonzero(kin.sum(axis=0) > 6)[0]
    runs, s = [], xs[0]
    for i in range(1, len(xs)):
        if xs[i] != xs[i - 1] + 1:
            runs.append((s, xs[i - 1]))
            s = xs[i]
    runs.append((s, xs[-1]))
    return [round((x0 + x1) / 2) for x0, x1 in runs if x1 - x0 < 60]


def haikei() -> Image.Image:
    """codex の背景（3:1）を 4096x1024 にする。

    左右の端（四隅の金具と筆の飾り）はそのまま、真ん中を鋲の間 TSUGI_KAZU つぶん継ぎ足し、残りの差は横に少し縮めて合わせる。
    継ぎ目は鋲と鋲の真ん中に置き、前後をなだらかに混ぜる。"""
    src = Image.open(BG).convert("RGB")
    nw = round(src.width * H / src.height)
    src = src.resize((nw, H), Image.LANCZOS)
    if nw >= W:
        x = (nw - W) // 2
        return src.crop((x, 0, x + W, H))
    b = byo(src)
    assert len(b) >= TSUGI_KAZU + 2, f"鋲が足りない: {b}"
    i0 = (len(b) - 1 - TSUGI_KAZU) // 2
    c1 = (b[i0] + b[i0 + 1]) // 2  # 継ぎ足しの始まり
    c2 = (b[i0 + TSUGI_KAZU] + b[i0 + TSUGI_KAZU + 1]) // 2  # 終わり（c1 と同じ柄の位置）
    zen = nw + (c2 - c1)
    assert zen >= W, f"継ぎ足しても足りない: {zen}"
    # 左 = 元の 0〜c2、右 = 元の c1〜。継ぎ目（左の c2 = 右の c1）の前後 MAZE を混ぜる
    maze = 40
    hidari = Image.new("RGB", (zen, H))
    hidari.paste(src, (0, 0))
    migi = Image.new("RGB", (zen, H))
    migi.paste(src, (c2 - c1, 0))
    mask = Image.new("L", (zen, 1))
    mask.putdata([0 if x < c2 - maze else 255 if x >= c2 + maze else round(255 * (x - c2 + maze) / (2 * maze)) for x in range(zen)])
    out = Image.composite(migi, hidari, mask.resize((zen, H)))
    print(f"背景: {src.size} の {c1}〜{c2} を継ぎ足して {zen} → 横を {W / zen:.3f} 倍")
    return out.resize((W, H), Image.LANCZOS)


def kami_hakaru(im: Image.Image) -> tuple[int, int, int, int]:
    """和紙の範囲（枠の内側）を測る。"""
    a = np.asarray(im).astype(int)
    kami = (a[..., 0] > 235) & (a[..., 1] > 215) & (a[..., 2] > 170) & (a[..., 2] < 235)
    ys = np.nonzero(kami[:, W // 2 - 200 : W // 2 + 200].mean(axis=1) > 0.9)[0]
    xs = np.nonzero(kami[400:600, :].mean(axis=0) > 0.9)[0]
    return int(xs[0]), int(ys[0]), int(xs[-1]), int(ys[-1])


def mamori_kami(im: Image.Image) -> Image.Image:
    """守りの欄（4 枚目）の和紙を少し濃い色にする。枠・金具・筆の飾りは変えない。"""
    a = np.asarray(im).astype(float)
    kx0, ky0, kx1, ky1 = KAMI_HANI
    yy, xx = np.mgrid[0:H, 0:W]
    akarui = (a[..., 0] > 215) & (a[..., 1] > 195) & (a[..., 2] > 150)  # 和紙の色
    m = akarui & (xx >= MAMORI_X) & (xx <= kx1 + 8) & (yy >= ky0 - 8) & (yy <= ky1 + 8)
    a[m] = a[m] * np.array(MAMORI_KAMI)
    return Image.fromarray(a.round().astype("uint8"))


def waza_e(na: str, w: int, h: int) -> Image.Image:
    """技の絵を、絵のある範囲で切って w x h に収める（白地のまま。札の紙には掛け算で重ねる）。"""
    im = Image.open(os.path.join(WAZA_DIR, f"{na}.png")).convert("RGB")
    a = np.asarray(im).astype(int)
    aru = (a < 236).any(axis=2)
    ys, xs = np.nonzero(aru.any(axis=1))[0], np.nonzero(aru.any(axis=0))[0]
    yohaku = round(im.height * 0.015)
    box = (max(0, xs[0] - yohaku), max(0, ys[0] - yohaku), min(im.width, xs[-1] + yohaku), min(im.height, ys[-1] + yohaku))
    im = im.crop(box)
    s = min(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    # 白に近い地を白へ寄せる（掛け算で札の紙の色がそのまま出るように）
    a = np.clip(np.asarray(im).astype(float) * (255 / 244), 0, 255)
    out = Image.new("RGB", (w, h), (255, 255, 255))
    out.paste(Image.fromarray(a.round().astype("uint8")), ((w - im.width) // 2, (h - im.height) // 2))
    return out


# ───────────────────────── 描く部品 ─────────────────────────
def fuda_shu(d: ImageDraw.ImageDraw, x0: float, y0: float, x1: float, y1: float):
    """朱の札（下に濃い朱の厚み、内側に金の細い輪）。操作の高札の題の札と同じ作り。"""
    d.rounded_rectangle((x0 * SS, (y0 + 5) * SS, x1 * SS, (y1 + 5) * SS), radius=14 * SS, fill=SHU_KOI)
    d.rounded_rectangle((x0 * SS, y0 * SS, x1 * SS, y1 * SS), radius=14 * SS, fill=SHU)
    d.rounded_rectangle(((x0 + 5) * SS, (y0 + 5) * SS, (x1 - 5) * SS, (y1 - 5) * SS), radius=10 * SS, outline=KIN, width=3 * SS)


def oshikata(n: int, f_moji, f_botan, dake: str, botan: tuple[str, str]) -> list:
    """C<n> の押し方。C4 なら [攻撃] ×3 ▶ [チャージ]、C2 は [攻撃] ▶ [チャージ]、C1 は [チャージ] だけ（dake = 「だけ」の文字）。"""
    out: list = []
    if n > 1:
        out.append(Shirushi(botan[0], f_botan, True, h=X_H))
        if n > 2:
            out += [Aki(10), Moji(f"×{n - 1}", f_moji)]
        out += [Aki(14), Sankaku(26, 34), Aki(12)]
    out.append(Shirushi(botan[1], f_botan, True, h=Y_H, **Y_IRO))
    if n == 1:
        out += [Aki(14), Moji(dake, f_moji)]
    return out


def shu_iri(s: str, f_moji, f_futoi, f_shirushi, shirushi_iro: dict | None = None) -> list:
    """「間が空くと {C1} にもどる」の {…} を朱の太字にして、部品の並びにする。"""
    out: list = []
    for i, t in enumerate(s.replace("}", "{").split("{")):
        if t:
            out += [Moji(t, f_futoi, SHU)] if i % 2 else kumu(t, f_moji, f_shirushi, shirushi_iro=shirushi_iro)
    return out


def tsumeru(buhin: list, haba_max: float, nani: str) -> None:
    """並びが haba_max（1024 の絵の px）に入らなければ、文字だけを横に詰める。"""
    zen = haba(buhin) / SS
    if zen <= haba_max:
        return
    moji = sum(b.w0 for b in buhin if isinstance(b, Moji)) / SS
    yoko = (haba_max - (zen - moji)) / moji
    assert yoko >= TSUME_GENDO, f"入らない: {nani}（{zen:.0f}px を {haba_max:.0f}px へ。{yoko:.2f}）"
    print(f"横に詰めた: {nani} → {yoko:.2f}")
    for b in buhin:
        if isinstance(b, Moji):
            b.yoko = yoko


# ───────────────────────── 組む ─────────────────────────
def main() -> None:
    ap = argparse.ArgumentParser(description="ロビーの高札「チャージ攻撃と守り」の絵を組む")
    ap.add_argument("--gengo", choices=GENGO, default="ja", help="札の言語（既定 ja）")
    gengo = ap.parse_args().gengo
    o = gengo_erabu(gengo)  # 出力の名前の尾（ja は ""）
    hyo_ = HYO_GENGO[gengo]
    DAI, YOMIKAE, WAZA, FUDA, SHITA = hyo_["dai"], hyo_["yomikae"], hyo_["waza"], hyo_["fuda"], hyo_["shita"]
    MAMORI_DAI, MAMORI_OSHIKATA, MAMORI = hyo_["mamori_dai"], hyo_["mamori_oshikata"], hyo_["mamori"]

    os.makedirs(OUT, exist_ok=True)
    base = haikei()
    hani = kami_hakaru(base)
    print("和紙の範囲:", hani)
    assert all(abs(a - b) <= 6 for a, b in zip(hani, KAMI_HANI)), f"和紙の範囲が KAMI_HANI とちがう: {hani}"
    base = mamori_kami(base)
    base.save(os.path.join(OUT, "kosatsu2_haikei.png"))
    kx0, ky0, kx1, ky1 = KAMI_HANI

    f_moji = font(FONT_W8, MOJI)
    f_futoi = font(FONT_W9, MOJI)
    f_na = font(FONT_W9, NA_MOJI)
    f_midashi = font(FONT_W9, MIDASHI)
    f_shiki = font(FONT_W9, SHIKI_MOJI)
    f_shiki_c = font(FONT_W9, SHIKI_C)
    f_c = font(FONT_W9, C_MOJI)
    f_dai = font(FONT_W9, DAI_MOJI)
    f_shirushi = font(FONT_W9, SHIRUSHI_MOJI)
    f_botan = font(FONT_W9, BOTAN_MOJI[gengo])
    botan = hyo_["botan"]
    botan_iro = {botan[1]: Y_IRO}

    # 字の高さの確かめ（操作の高札と同じ基準。漢字・カタカナ・英数字で 44px 以上）
    def eisu(f):  # 文字の中の英数字を描くフォント（Moji と同じ倍率）
        return ImageFont.truetype(f.path, round(f.size * EISU_BAI), index=0)

    t_moji, t_na, t_midashi, t_shiki = hyo_["takasa"]
    for na, f, ji in (
        ("文字", f_moji, t_moji),
        ("朱の太字", eisu(f_futoi), "C16"),
        ("名前", f_na, t_na),
        ("見出し", f_midashi, t_midashi),
        ("式", f_shiki, t_shiki),
        ("式の C", eisu(f_shiki_c), "C1"),
        ("札の C", f_c, "C16"),
        ("印", f_shirushi, "L1"),
        ("札の字", f_botan, "".join(c for c in "".join(botan) if c.isupper() or (not c.isascii() and c not in "ャュョッァィゥェォー"))),
    ):
        for c in ji:
            t = ji_takasa(f, c)
            assert t >= SAITEI_TAKASA, f"字が低い: {na} {c} {t}px"
    if gengo == "ja":
        print(f"字の高さ 文字 押={ji_takasa(f_moji, '押')}px ジ={ji_takasa(f_moji, 'ジ')}px 名前 吹={ji_takasa(f_na, '吹')}px 印 X={ji_takasa(f_shirushi, 'X')}px")
    else:
        # 英字は、大文字と数字の高さを下限で確かめる（日本語版の文字の中の英数字と同じ基準）。小文字の高さは下限に届かないので数だけ出す
        def nagasu(x):  # 表の中の文字を全部つなぐ
            return x if isinstance(x, str) else "".join(nagasu(v) for v in (x.values() if isinstance(x, dict) else x))

        ji = sorted(set(c for c in nagasu(hyo_) if c.isascii()))
        f_e = eisu(f_moji)  # いちばん小さい字（ふつうの文字）で確かめる
        omoji = {c: ji_takasa(f_e, c) for c in ji if c.isupper() or c.isdigit()}
        komoji = {c: ji_takasa(f_e, c) for c in ji if c.islower()}
        hikui = min(omoji, key=omoji.get)
        assert omoji[hikui] >= SAITEI_TAKASA, f"字が低い: 文字の大文字・数字 {hikui} {omoji[hikui]}px"
        print(f"文字の大文字・数字の高さ 最小 {hikui}={omoji[hikui]}px  小文字の高さ x={ji_takasa(f_e, 'x')}px 最小 {min(komoji.values())}px 最大 {max(komoji.values())}px")
        print(f"名前の大文字 B={ji_takasa(eisu(f_na), 'B')}px x={ji_takasa(eisu(f_na), 'x')}px  見出しの大文字 G={ji_takasa(eisu(f_midashi), 'G')}px  題 C={ji_takasa(eisu(f_dai), 'C')}px")

    layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    hanni: list[tuple[str, float, float]] = []  # (何か, x0, x1) 1024 の絵の px。継ぎ目をまたがないことを後で確かめる
    haru: list[tuple[str, int, int, int, int]] = []  # 掛け算で重ねる絵（名前, x, y, w, h）

    def oku(buhin: list, x: float, cy: float, nani: str) -> float:
        x1 = narabe(d, buhin, x * SS, cy * SS) / SS
        hanni.append((nani, x, x1))
        return x1

    # ── 上の帯: 題（1 枚目）
    dai = Moji(DAI, f_dai, fuchi=6)  # 隅の朱の筆に掛かっても読めるように和紙色の縁
    tsumeru([dai], 1024 - TSUGIME_AKI - DAI_X, "題")
    x1 = oku([dai], DAI_X, ATAMA_CY, "題")
    d.rounded_rectangle((DAI_X * SS, SEN_Y * SS, x1 * SS, (SEN_Y + SEN_H) * SS), radius=SEN_H * SS // 2, fill=SHU)

    # ── 上の帯: 式（2 枚目の真ん中）
    shiki = [
        Shirushi(botan[0], f_botan, True, h=X_H),
        Aki(12),
        Moji(hyo_["shiki"][0], f_shiki),
        Aki(22),
        Sankaku(30, 40),
        Aki(22),
        Shirushi(botan[1], f_botan, True, h=Y_H, **Y_IRO),
    ]
    if hyo_["shiki"][1]:
        shiki += [Aki(12), Moji(hyo_["shiki"][1], f_shiki), Aki(16), Moji("C(n+1)", f_shiki_c, SHU)]
    sx0, sx1 = FUDA_X[1]
    oku(shiki, sx0 + (sx1 - sx0 - haba(shiki) / SS) / 2, ATAMA_CY, "式")

    # ── 上の帯: 読み替え（3 枚目。2 行）
    yx0, yx1 = FUDA_X[2]
    for (midashi, tsujo, charge), cy in zip(YOMIKAE, YOMIKAE_CY):
        def hen(t: str):  # 位置の印（<hidari> など）か文字
            return Hishi(t[1:-1], h=60) if t.startswith("<") else Moji(t, f_moji)

        gyo = [Moji(midashi, f_moji, CHA), Aki(22), hen(tsujo), Aki(12), Sankaku(20, 28), Aki(12), hen(charge)]
        tsumeru(gyo, yx1 - yx0, f"読み替え {midashi}")
        oku(gyo, yx0, cy, f"読み替え {midashi}")

    # ── 札 C1〜C6
    for n, na in enumerate(WAZA, start=1):
        retsu, dan = (n - 1) % 3, (n - 1) // 3
        x0, x1 = FUDA_X[retsu]
        y0 = FUDA_Y[dan]
        d.rounded_rectangle((x0 * SS, y0 * SS, x1 * SS, (y0 + FUDA_H) * SS), radius=18 * SS, fill=FUDA_NURI, outline=SHU, width=5 * SS)
        hanni.append((f"札 C{n}", x0, x1))
        # 朱の札 C<n>
        fuda_shu(d, x0 + 16, y0 + 14, x0 + 152, y0 + 106)
        d.text(((x0 + 84) * SS, (y0 + 60) * SS), f"C{n}", font=f_c, fill=SHIRO, anchor="mm")
        # ボタンの並び
        bx1 = oku(oshikata(n, f_moji, f_botan, hyo_["dake"], botan), x0 + 174, y0 + 61, f"C{n} の並び")
        assert bx1 <= x1 - 16, f"並びが札からはみ出す: C{n}"
        # 絵と名前
        ey = y0 + 118
        assert ey + E_H <= y0 + FUDA_H - 10
        haru.append((f"c{n}", x0 + 16, ey, E_W, E_H))
        nx = x0 + 16 + E_W + 24
        okuri = NA_MOJI + 12
        na_cy = ey + E_H / 2
        # 金の小札（押し方の行が長いので、名前の上に置き、名前を下へ寄せる）
        if n in FUDA:
            m = Moji(FUDA[n], f_moji)
            tsumeru([m], x1 - 16 - nx - 32, f"小札 C{n}")
            fy0, fy1 = ey - 8, ey + 40
            d.rounded_rectangle((nx * SS, fy0 * SS, (nx + m.w / SS + 32) * SS, fy1 * SS), radius=12 * SS, fill=KIN, outline=SUMI, width=4 * SS)
            m.kaku(d, (nx + 16) * SS, (fy0 + fy1) / 2 * SS)
            okuri = NA_MOJI
            na_cy = fy1 + 8 + NA_MOJI / 2 + okuri * (len(na) - 1) / 2
            assert na_cy + okuri * (len(na) - 1) / 2 + NA_MOJI / 2 <= y0 + FUDA_H - 8, f"小札と名前が札に入らない: C{n}"
        for i, gyo in enumerate(na):
            cy = na_cy + (i - (len(na) - 1) / 2) * okuri
            m = Moji(gyo, f_na)
            tsumeru([m], x1 - 16 - nx, f"名前 C{n} {gyo}")
            assert nx + m.w / SS <= x1 - 16 + 0.01, f"名前が札からはみ出す: C{n} {gyo}"
            m.kaku(d, nx * SS, cy * SS)

    # ── 下の帯（1〜3 枚目）
    shita_cy = (SHITA_Y0 + SHITA_Y1) / 2
    for (x0, x1), s in zip(FUDA_X, SHITA):
        d.rounded_rectangle((x0 * SS, SHITA_Y0 * SS, x1 * SS, SHITA_Y1 * SS), radius=16 * SS, fill=(120, 84, 40, 44))
        hanni.append((f"下の帯 {s}", x0, x1))
        d.ellipse(((x0 + 24) * SS, (shita_cy - 9) * SS, (x0 + 42) * SS, (shita_cy + 9) * SS), fill=SHU)
        gyo = shu_iri(s, f_moji, f_futoi, f_botan, botan_iro)
        tsumeru(gyo, x1 - 16 - (x0 + 58), f"下の帯 {s}")
        assert x0 + 58 + haba(gyo) / SS <= x1 - 16 + 0.01, f"下の帯に入らない: {s}"
        oku(gyo, x0 + 58, shita_cy, f"下の帯の文字 {s}")

    # ── 守り（4 枚目）
    d.rounded_rectangle(
        (SHIKIRI_X * SS, (ky0 + 10) * SS, (SHIKIRI_X + SHIKIRI_W) * SS, (ky1 - 10) * SS), radius=SHIKIRI_W * SS // 2, fill=SHU
    )
    mdai = Moji(MAMORI_DAI, f_dai, fuchi=6)
    osu = kumu_ichi(MAMORI_OSHIKATA, f_moji, f_shirushi)
    for b in osu:
        if isinstance(b, Moji):
            b.fuchi = 6  # 右上の隅の朱の筆に掛かる
    tsumeru([mdai, Aki(34), *osu], MAMORI_X1 - (MAMORI_X0 + 6), "守りの題と押し方")  # 入らなければ題と押し方を同じ割合で詰める
    mx1 = oku([mdai], MAMORI_X0 + 6, ATAMA_CY, "守りの題")
    d.rounded_rectangle(((MAMORI_X0 + 6) * SS, SEN_Y * SS, mx1 * SS, (SEN_Y + SEN_H) * SS), radius=SEN_H * SS // 2, fill=SHU)
    oku(osu, mx1 + 34, ATAMA_CY, "守りの押し方")
    for (e, iro, midashi, gyo_), (y0, h) in zip(MAMORI, MAMORI_RAN):
        x0, x1 = MAMORI_X0, MAMORI_X1
        d.rounded_rectangle((x0 * SS, y0 * SS, x1 * SS, (y0 + h) * SS), radius=18 * SS, fill=MAMORI_NURI, outline=AO, width=5 * SS)
        hanni.append((f"守りの欄 {midashi}", x0, x1))
        assert h >= E_H + 24
        haru.append((e, x0 + 14, round(y0 + (h - E_H) / 2), MAMORI_E_W, E_H))
        tx = x0 + 14 + MAMORI_E_W + 18
        gyo = [[Moji(midashi, f_midashi, SHU if iro == "shu" else SUMI)]]
        for s in gyo_:
            # 行の頭の「→ 」は朱の三角で描く（字の矢印は細い）
            atama = [Sankaku(22, 30), Aki(14)] if s.startswith("→ ") else []
            gyo.append(atama + kumu(s.removeprefix("→ "), f_moji, f_botan, shirushi_iro=botan_iro))
        okuri = 66
        for i, b in enumerate(gyo):
            tsumeru(b, x1 - 14 - tx, f"守り {midashi} {i + 1} 行目")
            oku(b, tx, y0 + h / 2 + (i - (len(gyo) - 1) / 2) * okuri, f"守り {midashi} {i + 1} 行目")

    # ── 確かめ: どれも 1 枚の絵の中に収まり（継ぎ目をまたがない）、和紙の中にある
    for nani, x0, x1 in hanni:
        mai = int(x0 // 1024)
        assert x0 >= mai * 1024 + TSUGIME_AKI - 1 and x1 <= (mai + 1) * 1024 - TSUGIME_AKI + 1, f"継ぎ目に掛かる: {nani} {x0:.0f}-{x1:.0f}"
        assert x0 >= kx0 + 10 and x1 <= kx1 - 10, f"和紙の外: {nani} {x0:.0f}-{x1:.0f}"
    assert SHIKIRI_X >= MAMORI_X + 8, "仕切り線は 4 枚目の中に置く"

    # ── 重ねる
    kasane = layer.resize((W, H), Image.LANCZOS)
    for i in range(1, MAI):
        seam = kasane.crop((i * 1024 - 8, 0, i * 1024 + 8, H)).getchannel("A").getbbox()
        assert seam is None, f"継ぎ目 {i * 1024} に何か載っている: {seam}"
    out = base.convert("RGBA")
    out.alpha_composite(kasane)
    out = out.convert("RGB")
    for na, x, y, w, h in haru:
        e = np.asarray(waza_e(na, w, h)).astype(float) / 255
        shita = np.asarray(out.crop((x, y, x + w, y + h))).astype(float)
        out.paste(Image.fromarray((shita * e).round().astype("uint8")), (x, y))

    out.save(os.path.join(OUT, f"kosatsu2_narabe{o}.png"))
    for i in range(MAI):
        out.crop((i * 1024, 0, (i + 1) * 1024, H)).save(os.path.join(OUT, f"kosatsu2_{i + 1}{o}.png"))
    out.resize((W // 4, H // 4), Image.LANCZOS).save(os.path.join(OUT, f"kosatsu2_narabe_25{o}.png"))
    print(f"できた（{gengo}）:", OUT)


if __name__ == "__main__":
    sys.exit(main())
