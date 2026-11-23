"""人物ごとの動き（#194）のキーと書き出し。伊賀2 の 7 人（咲耶・狐白・岩爺・令・結・餡音・紫苑）。

使い方（リポジトリの直下で）:
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py                      全員を解いて src/shared/Ugoki<人物>.luau を書く
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py e <人物> <動き> <出力.png> [コマ数]   棒人形の下見（hito_e.py）

リグは ~/musou-work/characters/<id>/rig.rigged_character_glb.glb（狐白の体は咲耶の体の写しなので咲耶のリグ）。
動きの根拠（人物ごとの公式の設定と解釈の資料）は docs/jinbutsu-ugoki.md。秒は Config.luau の型と付いてくる人物の攻撃に合わせる
（src/shared/Ugoki.spec.luau が確かめる）。公開もアップロードもしない。
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from hito import BONES, FPS, Clip, Hito, K, P, bake  # noqa: E402
from rig import Rig  # noqa: E402

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", ".."))
CHARA = os.path.expanduser("~/musou-work/characters")
RIG_OF = {
    "Sakuya": "sakuya",
    "Kohaku": "sakuya",
    "Ganzi": "ganzi",
    "Rei": "rei",
    "Yui": "yui",
    "Anne": "anne",
    "Shion": "shion",
}
ALPHA = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
KIZAMI = 1900


def kamae(base, memo, length=3.2, iki=0.012, mune=1.5, naka=None, fps=10):
    """立ちの姿 base を、息の上下を付けてくり返す構えにする。naka は真ん中のコマに重ねる値"""
    mid = P(base, hy=base.get("hy", 0.0) - iki, cpitch=base.get("cpitch", 0.0) + mune)
    if naka:
        mid.update(naka)
    return Clip("Kamae", length, [K(0.0, base), K(length / 2, mid), K(length, base)], loop=True, fps=fps, memo=memo)


# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
UE_UCHI = ((0, 1, 0.15), (-1, 0, 0))  # 指を立てて掌を体の内へ（印・拝む手）
UE_MAE = ((0, 1, 0.1), (0, 0, 1))  # 指を立てて掌を前へ
MAE_SHITA = ((0, 0, 1), (0, -1, 0))  # 指を前へ、掌を下へ
SOTO_SHITA = ((1, 0, 0.3), (0, -1, 0))  # 指を外へ、掌を下へ
KOSHI = ((-0.5, -0.5, 0.7), (-1, 0, -0.2))  # 腰に当てた手


# ===== 咲耶（甲賀・手裏剣・口寄せ）=====
def sakuya(h):
    M = h.mukeru
    # 立ち: 半身で左手を腰に当て、右手の手裏剣を肩の前に構える
    tachi = M(dict(
        hyaw=-18, cyaw=-8, hx=-0.03, hy=-0.02, hroll=-2, hdroll=4,
        lo=0.42, lu=-0.6, lf=0.02, lelb=85, lelbz=0.7,
        ro=0.28, ru=-0.02, rf=0.6, relb=30, relbz=0.2,
        lgf=0.12, rgf=-0.06, rgy=28, lgy=4,
    ), r=((0, 1, 0.2), (-0.6, 0, 0.8)), l=KOSHI)

    # 投げ（KariSakuyaNage。2.1 秒、0.62 で右手を離す）。横打ち: 右手を左肩の前へ引き、左手で狙い、胸を返して水平に打つ
    hiki = M(P(
        tachi, hyaw=12, cyaw=42, hy=-0.07, hz=-0.03, hdyaw=0,
        ro=-0.72, ru=0.08, rf=0.5, relb=60, relbz=0.0,
        lo=0.08, lu=-0.12, lf=0.9, lelb=40, lelbz=0.0,
        lgf=0.2, rgf=-0.1, rgp=10,
    ), r=((-1, 0.2, -0.1), (0, -1, 0)), l=MAE_SHITA)
    toru = M(P(
        hiki, cyaw=8, hyaw=-6, hz=0.05, ro=-0.2, ru=0.08, rf=0.88, lo=0.3, lu=-0.4, lf=0.35,
    ), r=((-0.5, 0, 1), (0, -1, 0)))
    hanasu = M(P(
        tachi, hyaw=-22, cyaw=-30, hy=-0.1, hz=0.1, hpitch=8,
        ro=0.12, ru=0.02, rf=0.98, relb=50, relbz=0.0,
        lo=0.4, lu=-0.55, lf=-0.25, lelb=70, lelbz=1.0,
        lgf=0.3, rgf=-0.12, rgp=25,
    ), r=((0.2, 0, 1), (0, -1, 0)), l=((0, -0.7, 0.6), (-1, 0, 0)))
    nuki = M(P(
        hanasu, hyaw=-30, cyaw=-55, hpitch=10, ro=0.82, ru=-0.08, rf=0.5, relb=70,
    ), r=SOTO_SHITA)
    zanshin = M(P(nuki, hyaw=-26, cyaw=-40, hpitch=4, hy=-0.08, ro=0.86, ru=0.0, rf=0.36), r=SOTO_SHITA)
    # 決め: 打った手を顔の横へ返して胸を張る
    kime = M(P(
        tachi, hyaw=-14, cyaw=-4, hy=-0.01, hz=0.03, hpitch=-4, hdroll=9, hdyaw=6,
        ro=0.34, ru=0.22, rf=0.62, relb=55, lgf=0.2, rgf=-0.08,
    ), r=((0, 1, 0.1), (-0.3, 0, 1)))
    nage = Clip("Nage", 2.1, [
        K(0.0, tachi),
        K(0.3, hiki),
        K(0.42, hiki, cyaw=46, hy=-0.08),
        K(0.54, toru),
        K(0.62, hanasu),
        K(0.76, nuki),
        K(1.0, zanshin),
        K(1.3, zanshin, hy=-0.07),
        K(1.58, kime),
        K(1.85, kime, hdroll=7),
        K(2.1, tachi),
    ], utsu=0.62, memo="咲耶の投げ（KariSakuyaNage）。右手を左肩の前へ引いて左手で狙い、胸を返して水平に打つ横打ち。打った手を返して決める")

    # 口寄せ（KariSakuyaKuchiyose。1.87 秒、0.9 で自分の周りの円）。両手で印を結んで溜め、右手を掲げ、片膝をついて地面に手をつく
    in_ = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=-0.05, hroll=0, hdroll=0, hdpitch=10,
        ro=-0.4, ru=-0.2, rf=0.56, relb=45, relbz=0.0,
        lo=-0.4, lu=-0.28, lf=0.5, lelb=45, lelbz=0.0,
        lgf=0.06, rgf=-0.03, rgy=14, lgy=8,
    ), r=UE_UCHI, l=UE_UCHI)
    kakage = M(P(in_, hy=0.0, hdpitch=-6, cpitch=-4, ro=0.3, ru=0.92, rf=0.3, relb=70), r=UE_MAE)
    tsuku = M(P(
        in_, hy=-0.8, hz=0.1, hpitch=42, cpitch=22, hdpitch=8,
        ro=-0.1, ru=-0.97, rf=0.2, relb=60,
        lo=-0.3, lu=-0.36, lf=0.46,
        lgf=0.3, rgf=-0.42, rgp=62, rgy=4,
    ), r=MAE_SHITA, l=UE_UCHI)
    # 掲げた手は、体の前を弧で振り下ろす（肩のそばを通すと肘が 1 コマで回る）
    furu = M(P(kakage, hy=-0.3, hz=0.05, hpitch=16, cpitch=8, hdpitch=2, ro=0.05, ru=0.1, rf=0.92, relb=60), r=MAE_SHITA)
    tatsu = M(P(in_, hy=-0.2, hdpitch=0, ro=0.2, ru=-0.6, rf=0.3), r=((0, -1, 0.3), (-1, 0, 0)))
    kuchiyose = Clip("Kuchiyose", 1.87, [
        K(0.0, tachi),
        K(0.2, in_),
        K(0.52, in_, hy=-0.1, hdpitch=16, cpitch=4),
        K(0.72, kakage),
        K(0.82, furu),
        K(0.9, tsuku),
        K(1.3, tsuku, hy=-0.78, hdpitch=4),
        K(1.6, tatsu),
        K(1.87, tachi),
    ], utsu=0.9, memo="咲耶の口寄せ（KariSakuyaKuchiyose）。両手で印を結んで溜め、右手を掲げ、片膝をついて地面に手をつく")
    return [nage, kuchiyose, kamae(tachi, "咲耶の構え。半身で左手を腰に当て、右手の手裏剣を肩の前に構える", naka=dict(hdroll=6))]


# ===== 狐白（風魔・刀・変わり身）=====
def kohaku(h):
    M = h.mukeru
    # 立ち: 右足を引いた半身。刀を右の下段に下げ、左手は力を抜く
    tachi = dict(
        hyaw=-30, cyaw=-6, hy=-0.03, hdpitch=4,
        ro=0.32, ru=-0.84, rf=0.22, relb=30, relbz=0.4,
        lo=0.2, lu=-0.9, lf=0.1, lelb=30,
        lgf=0.1, rgf=-0.16, rgy=38, lgy=0, rgo=0.05,
    )
    # 変わり身（KariKohakuKawarimi。1.2 秒。0.25〜0.65 にサーバーが体を左へ 10 スタッドずらす）。
    # 左手で素早く片手の印を結び、沈んで横へ抜け、止まった所で切っ先を相手へ向ける
    in_ = M(P(
        tachi, hyaw=-18, hy=-0.07, hdpitch=10,
        lo=-0.42, lu=-0.1, lf=0.6, lelb=40, lelbz=0.0,
        ro=0.4, ru=-0.72, rf=-0.28, relb=50, relbz=0.8,
    ), l=UE_UCHI)
    shizumu = P(in_, hyaw=40, cyaw=18, hy=-0.24, hx=0.12, hpitch=12, hdpitch=6, lgo=0.3, lgy=40, rgp=20)
    nukeru = P(
        in_, hyaw=78, cyaw=12, hy=-0.32, hx=0.1, hpitch=22, hdpitch=0,
        lo=-0.36, lu=-0.16, lf=0.5,
        ro=0.9, ru=-0.42, rf=0.0, relb=10, relbz=1.0,
        lgo=0.45, lgy=70, rgo=0.3, rgy=-40, rgp=30,
    )
    tomaru = M(P(
        tachi, hyaw=-26, cyaw=-10, hy=-0.2, hx=0.04, hpitch=8, hdpitch=2,
        ro=-0.08, ru=-0.3, rf=0.82, relb=45, relbz=0.0,
        lo=0.72, lu=-0.42, lf=0.08, lelb=40, lelbz=0.3,
        lgo=0.18, rgo=0.18, lgf=0.18, rgf=-0.2, rgy=40,
    ), l=SOTO_SHITA)
    kawarimi = Clip("Kawarimi", 1.2, [
        K(0.0, tachi),
        K(0.12, in_),
        K(0.25, shizumu),
        K(0.45, nukeru),
        K(0.65, tomaru),
        K(0.9, tomaru, hy=-0.17),
        K(1.2, tachi),
    ], fps=30, memo="狐白の変わり身（KariKohakuKawarimi）。左手で素早く片手の印を結び、沈んで横へ抜け、止まった所で切っ先を相手へ向ける")
    return [kawarimi, kamae(tachi, "狐白の構え。右足を引いた半身で、刀を右の下段に下げる", iki=0.008, mune=1.0)]


# ===== 岩爺（甲賀・数珠・幻術 漆黒）=====
def ganzi(h):
    M = h.mukeru
    # 立ち: 背を伸ばして動じず、数珠を掛けた左手を胸の前に立てる片手拝み。右手は背へ回す
    tachi = M(dict(
        hdpitch=6, hy=-0.01,
        lo=-0.46, lu=-0.36, lf=0.46, lelb=40, lelbz=0.0,
        ro=-0.2, ru=-0.8, rf=-0.3, relb=75, relbz=1.2,
        lgy=14, rgy=14,
    ), l=UE_UCHI, r=((-1, -0.3, 0), (0, 0, -1)))
    # 術（KariGanziJutsu。2.7 秒、1.87 で自分の周りの円）。両手を合わせて数珠を擦りながら念じ、顔を上げて、両腕を左右へ払って広げる
    gassho = M(P(
        tachi, hy=-0.03, hdpitch=18, cpitch=4,
        ro=-0.47, ru=-0.34, rf=0.5, relb=40, relbz=0.0,
        lo=-0.47, lu=-0.34, lf=0.5,
    ), r=UE_UCHI, l=UE_UCHI)
    keys = [K(0.0, tachi), K(0.45, gassho)]
    # 数珠を擦る（両手を互い違いに上下）
    for i in range(11):
        t = 0.5 + 0.1 * i
        zure = 0.035 if i % 2 == 0 else -0.035
        fukasa = i / 10.0
        keys.append(K(t, gassho, ru=-0.34 + zure, lu=-0.34 - zure, hy=-0.03 - 0.04 * fukasa, hdpitch=18 + 8 * fukasa))
    ageru = P(gassho, hy=0.0, hdpitch=-2, cpitch=-3, ro=-0.47, ru=-0.12, rf=0.66, lo=-0.47, lu=-0.12, lf=0.66)
    hira = ((1, -0.1, 0.3), (0, -0.5, 0.85))
    hirogeru = M(P(
        tachi, hy=-0.09, hdpitch=-5, cpitch=8, hz=0.03,
        ro=0.8, ru=-0.3, rf=0.42, relb=20, relbz=0.8,
        lo=0.8, lu=-0.3, lf=0.42, lelb=20, lelbz=0.8,
        lgo=0.06, rgo=0.06,
    ), r=hira, l=hira)
    orosu = P(hirogeru, ro=0.72, ru=-0.5, rf=0.3, lo=0.72, lu=-0.5, lf=0.3, hy=-0.06, hdpitch=0)
    keys += [K(1.68, ageru), K(1.87, hirogeru), K(2.25, orosu), K(2.7, tachi)]
    jutsu = Clip("Jutsu", 2.7, keys, utsu=1.87, memo="岩爺の術（KariGanziJutsu）。両手を合わせて数珠を擦りながら念じ、顔を上げて、両腕を左右へ払って広げる")
    return [jutsu, kamae(tachi, "岩爺の構え。背を伸ばして動じず、左手を胸の前に立てる片手拝み。右手は背へ回す", length=4.0, iki=0.006, mune=0.8)]


# ===== 令（伊賀・匕首・里を守る立場）=====
def rei(h):
    M = h.mukeru
    # 立ち: 膝を落として足を開き、逆手の匕首を胸の前に、左腕を後ろへ広げて背の者をかばう
    tachi = M(dict(
        hy=-0.07, hyaw=-14, cyaw=-6, hpitch=3, hdpitch=2,
        ro=-0.12, ru=-0.32, rf=0.62, relb=55, relbz=0.2,
        lo=0.6, lu=-0.62, lf=-0.22, lelb=20, lelbz=1.0,
        lgo=0.1, rgo=0.08, lgf=0.12, rgf=-0.1, rgy=24, lgy=6,
    ), r=((-1, 0.2, 0.1), (0, -0.2, -1)), l=((0.5, -0.8, -0.2), (0, 0, -1)))
    # 攻撃（1.0 秒、0.3 で当たる）。左腕で受けを作って踏み込み、逆手の匕首を左肩の前から右へ横に薙ぎ、すぐ守りへ戻る
    tame = M(P(
        tachi, hyaw=6, cyaw=30, hy=-0.1,
        ro=-0.74, ru=0.02, rf=0.42, relb=65,
        lo=-0.05, lu=-0.1, lf=0.66, lelb=50, lelbz=0.0,
    ), r=((-0.9, 0.2, -0.3), (0, -1, 0)), l=((-0.8, 0.6, 0), (0, 0, 1)))
    kiru = M(P(
        tachi, hyaw=-24, cyaw=-34, hy=-0.11, hz=0.12, hpitch=8,
        ro=0.42, ru=0.06, rf=0.9, relb=70,
        lo=0.55, lu=-0.45, lf=-0.2,
        rgf=0.26, rgy=10, lgp=18,
    ), r=((0.3, 0.1, 1), (0, -1, 0)))
    nuki = M(P(kiru, hyaw=-30, cyaw=-52, ro=0.86, ru=-0.04, rf=0.42), r=SOTO_SHITA)
    modoru = P(tachi, hz=0.08, rgf=0.2, hy=-0.09, ro=0.05, ru=-0.12, rf=0.56)
    kogeki = Clip("Kogeki", 1.0, [
        K(0.0, tachi),
        K(0.15, tame),
        K(0.3, kiru),
        K(0.42, nuki),
        K(0.62, modoru),
        K(1.0, tachi),
    ], utsu=0.3, fps=30, memo="令の攻撃。左腕で受けを作って踏み込み、逆手の匕首を左肩の前から右へ横に薙ぎ、すぐ守りへ戻る")
    return [kogeki, kamae(tachi, "令の構え。膝を落として足を開き、逆手の匕首を胸の前に、左腕を後ろへ広げて背の者をかばう", iki=0.01)]


# ===== 結（伊賀・巻物・桜吹雪・後方支援）=====
def yui(h):
    M = h.mukeru
    # 立ち: 足をそろえて背を伸ばし、巻物を両手で胸の前に持つ。顎を上げる
    motsu = ((-1, 0.1, 0.2), (0, 0.3, -1))
    tachi = M(dict(
        hpitch=-2, hdpitch=-5,
        ro=-0.2, ru=-0.3, rf=0.46, relb=50, relbz=0.0,
        lo=-0.2, lu=-0.3, lf=0.46, lelb=50, lelbz=0.0,
        lgy=8, rgy=8,
    ), r=motsu, l=motsu)
    # 攻撃（1.1 秒、0.3 で当たる）。その場から動かず、巻物を左肩の前へ引き寄せ、右手で一気に開き、両の掌で桜吹雪を前へ押し出す
    hiku = P(tachi, cyaw=22, hdpitch=0, ro=-0.56, ru=-0.04, rf=0.5, lo=-0.12, lu=-0.1, lf=0.5)
    hiraku = M(P(
        tachi, cyaw=-16, hdpitch=0, hpitch=2,
        ro=0.82, ru=0.02, rf=0.52, relb=30, relbz=0.6,
        lo=0.08, lu=-0.04, lf=0.86, lelb=50,
    ), r=((1, 0, 0.3), (0, 0, 1)), l=((-0.5, 0.2, 0.8), (-0.8, 0, -0.5)))
    osu = M(P(
        tachi, hz=0.05, hpitch=7, cpitch=6, hdpitch=2, hy=-0.03,
        ro=-0.04, ru=0.02, rf=0.97, relb=60,
        lo=-0.04, lu=0.02, lf=0.97, lelb=60,
    ), r=UE_MAE, l=UE_MAE)
    kogeki = Clip("Kogeki", 1.1, [
        K(0.0, tachi),
        K(0.14, hiku),
        K(0.3, hiraku),
        K(0.48, osu),
        K(0.76, osu, ru=0.1, lu=0.1, hpitch=5),
        K(1.1, tachi),
    ], utsu=0.3, fps=30, memo="結の攻撃。その場から動かず、巻物を左肩の前へ引き寄せ、右手で一気に開き、両の掌で桜吹雪を前へ押し出す")
    return [kogeki, kamae(tachi, "結の構え。足をそろえて背を伸ばし、巻物を両手で胸の前に持つ", iki=0.007, mune=1.0)]


# ===== 餡音（伊賀・団子の串・影縫い・陽気でお調子者）=====
def anne(h):
    M = h.mukeru
    # 立ち: 団子の串を右肩に担ぎ、左手を腰に当て、腰を振って立つ
    tachi = M(dict(
        hx=0.04, hroll=5, hdroll=-8, croll=-3,
        ro=0.16, ru=0.02, rf=0.36, relb=20, relbz=0.0,
        lo=0.42, lu=-0.6, lf=0.0, lelb=85, lelbz=0.7,
        lgy=10, rgy=22, rgf=0.06, rgo=0.04,
    ), l=KOSHI)
    # 攻撃（1.0 秒、0.3 で当たる）。跳ねて串を頭の上へ掲げ、片足を上げて相手の足もとの影へ投げつけ（影縫い）、跳ね起きて串を掲げる
    haneru = M(P(
        tachi, hx=0.0, hroll=0, hy=0.05, hdroll=0, hdpitch=-6, croll=0,
        ro=0.34, ru=0.94, rf=0.24, relb=75,
        lo=0.82, lu=-0.1, lf=0.2, lelb=20, lelbz=0.8,
        lgp=28, rgp=28, rgf=0.0, rgo=0.0,
    ), r=UE_MAE, l=SOTO_SHITA)
    nuu = M(P(
        tachi, hx=0.02, hroll=0, hy=-0.12, hz=0.06, hpitch=24, cpitch=18, hdroll=0, hdpitch=6, croll=0,
        ro=0.0, ru=-0.5, rf=0.84, relb=60,
        lo=0.86, lu=-0.2, lf=-0.3, lelb=20, lelbz=0.9,
        rgf=0.1, rgo=0.0, lgf=-0.34, lgu=0.26, lgp=50,
    ), r=((0, -0.7, 0.7), (0, -0.7, -0.7)))
    kakageru = M(P(
        tachi, hy=0.03, hdroll=10, hdpitch=-4, ro=0.42, ru=0.72, rf=0.3, relb=75, lgp=16, rgp=16,
    ), r=UE_MAE)
    kogeki = Clip("Kogeki", 1.0, [
        K(0.0, tachi),
        K(0.14, haneru),
        K(0.3, nuu),
        K(0.5, nuu, hy=-0.08, lgu=0.2),
        K(0.74, kakageru),
        K(1.0, tachi),
    ], utsu=0.3, fps=30, memo="餡音の攻撃。跳ねて串を頭の上へ掲げ、片足を上げて相手の足もとの影へ投げつけ（影縫い）、跳ね起きて串を掲げる")
    # 構えは弾む（1 回のくり返しに 2 回）
    hazumu = P(tachi, hy=-0.035, hdroll=-3)
    k = Clip("Kamae", 2.4, [
        K(0.0, tachi), K(0.6, hazumu), K(1.2, tachi, hdroll=6, hroll=3), K(1.8, hazumu, hdroll=2), K(2.4, tachi),
    ], loop=True, fps=10, memo="餡音の構え。団子の串を右肩に担ぎ、左手を腰に当て、弾みながら首を左右に傾ける")
    return [kogeki, k]


# ===== 紫苑（伊賀・鉤爪・人見知り）=====
def shion(h):
    M = h.mukeru
    # 立ち: 背を丸めて膝を寄せ、両手の鉤爪を胸の前に縮め、顔を伏せて少しそらす
    tsume = ((0, -0.3, 1), (0, -1, -0.3))
    tachi = M(dict(
        hy=-0.08, hpitch=4, cpitch=14, hyaw=12, hdpitch=12, hdyaw=-12,
        ro=-0.24, ru=-0.36, rf=0.44, relb=25, relbz=0.0,
        lo=-0.24, lu=-0.44, lf=0.4, lelb=25, lelbz=0.0,
        lgo=-0.03, rgo=-0.03, lgy=-8, rgy=-8,
    ), r=tsume, l=tsume)
    # 攻撃（0.9 秒、0.3 で当たる）。縮めた姿から右の鉤爪を引き、踏み込んで斜めに掻き下ろし、続けて左で掻き、すぐ飛び退いて縮こまる
    ageta = ((0, 0.4, 1), (0, -0.7, 0.7))
    kaita = ((-0.6, -0.7, 0.3), (-0.3, 0.2, -1))
    hiku = M(P(
        tachi, cyaw=-46, hyaw=-8, hy=-0.2, hdpitch=4, hdyaw=0,
        ro=0.62, ru=0.45, rf=0.1, relb=80, relbz=0.4,
        lo=-0.3, lu=-0.3, lf=0.5,
    ), r=ageta)
    kaku = M(P(
        tachi, cyaw=46, hyaw=14, hy=-0.24, hz=0.22, hpitch=18, hdpitch=0, hdyaw=0,
        ro=-0.6, ru=-0.5, rf=0.75, relb=50, relbz=0.0,
        lo=0.6, lu=0.42, lf=0.2, lelb=80, lelbz=0.3,
        lgf=0.36, lgo=0.02, lgy=0, rgp=30,
    ), r=kaita, l=ageta)
    futatsume = M(P(
        kaku, cyaw=-42, hyaw=-4, hy=-0.22,
        ro=0.3, ru=-0.6, rf=0.1,
        lo=-0.6, lu=-0.5, lf=0.75, lelb=50, lelbz=0.0,
    ), l=kaita, r=((0, -1, 0.2), (-1, 0, 0)))
    shirizoku = P(tachi, hz=-0.05, hy=-0.12, hdpitch=16, cpitch=18)
    kogeki = Clip("Kogeki", 0.9, [
        K(0.0, tachi),
        K(0.13, hiku),
        K(0.3, kaku),
        K(0.46, futatsume),
        K(0.66, shirizoku),
        K(0.9, tachi),
    ], utsu=0.3, fps=30, memo="紫苑の攻撃。縮めた姿から右の鉤爪を引き、踏み込んで斜めに掻き下ろし、続けて左で掻き、すぐ飛び退いて縮こまる")
    return [kogeki, kamae(tachi, "紫苑の構え。背を丸めて膝を寄せ、両手の鉤爪を胸の前に縮め、顔を伏せて少しそらす", length=2.8, iki=0.01, naka=dict(hdyaw=-6, hdpitch=9))]


HITO = {
    "Sakuya": sakuya,
    "Kohaku": kohaku,
    "Ganzi": ganzi,
    "Rei": rei,
    "Yui": yui,
    "Anne": anne,
    "Shion": shion,
}


def encode(value):
    n = int(round((max(-1.0, min(1.0, value)) + 1.0) * KIZAMI))
    return ALPHA[n // 62] + ALPHA[n % 62]


def luau_of(name, clips, baked):
    lines = [
        "--!strict",
        f"-- {name} の動き（#194）。kensho/meshy-rig/tools/ugoki/hito_clips.py が書いた生成物で、手では直さない。",
        "-- 形と読み方は Ugoki.luau。koma は 1 コマ 1 行で、骨 22 本の Bone.Transform の回転（x・y・z・w を 2 文字ずつ）、",
        "-- koshi は 1 コマに 3 つで、Hips の Transform の位置（型紙の骨の長さ。体の縮尺を掛けて使う）",
        "",
        "return {",
    ]
    for clip in clips:
        b = baked[clip.name]
        step = FPS // clip.fps
        picked = list(range(0, len(b["rots"]), step))
        lines.append(f"\t-- {clip.memo}")
        lines.append(f"\t{clip.name} = {{")
        lines.append(f"\t\tfps = {clip.fps},")
        lines.append(f"\t\tlength = {clip.length:g},")
        lines.append(f"\t\tloop = {'true' if clip.loop else 'false'},")
        if clip.utsu is not None:
            lines.append(f"\t\tutsu = {clip.utsu:g},")
        lines.append("\t\tkoshi = {")
        for i in picked:
            x, y, z = b["hips"][i]
            lines.append(f"\t\t\t{fmt(x)},")
            lines.append(f"\t\t\t{fmt(y)},")
            lines.append(f"\t\t\t{fmt(z)},")
        lines.append("\t\t},")
        lines.append("\t\tkoma = {")
        for i in picked:
            text = "".join(encode(v) for q in b["rots"][i] for v in q)
            lines.append(f'\t\t\t"{text}",')
        lines.append("\t\t},")
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def fmt(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def solve(name):
    rig = Rig(os.path.join(CHARA, RIG_OF[name], "rig.rigged_character_glb.glb"))
    hito = Hito(rig)
    clips = HITO[name](hito)
    baked = {}
    for clip in clips:
        if FPS % clip.fps != 0:
            raise ValueError(f"{name} {clip.name}: fps は {FPS} を割り切る数")
        baked[clip.name] = bake(clip, hito)
    return rig, clips, baked


def main():
    args = sys.argv[1:]
    if args and args[0] == "e":
        from hito_e import sheet

        name, mei, out = args[1], args[2], args[3]
        kazu = int(args[4]) if len(args) > 4 else 10
        rig, clips, baked = solve(name)
        clip = [c for c in clips if c.name == mei][0]
        times = [clip.length * i / (kazu - 1) for i in range(kazu)]
        if clip.utsu is not None:
            # 当たる時刻に一番近いコマを当たる時刻にずらす
            near = min(range(kazu), key=lambda i: abs(times[i] - clip.utsu))
            times[near] = clip.utsu
        sheet(rig, baked[mei], times, out, f"{name} {mei} {clip.length}s utsu={clip.utsu} {baked[mei]['check']}")
        print(out, baked[mei]["check"])
        return
    for name in HITO:
        rig, clips, baked = solve(name)
        path = os.path.join(REPO, "src", "shared", f"Ugoki{name}.luau")
        with open(path, "w") as f:
            f.write(luau_of(name, clips, baked))
        for clip in clips:
            print(name, clip.name, clip.length, baked[clip.name]["check"])
    assert len(BONES) == 22


if __name__ == "__main__":
    main()
