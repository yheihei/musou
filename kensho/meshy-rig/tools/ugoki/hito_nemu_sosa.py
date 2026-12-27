"""操作キャラクターのネム（絵筆。#600）の攻撃の動きのキー。hito_clips.py の SOSA が読む。

動きの名前は行動と段（Attack1〜6・ChargeKogeki1〜6・Ougi。Ugoki.luau の actionMeiOf）で、秒は Config.luau の
Bukishu.Efude と Ougi.Timelines.DoshokuSaie の、攻撃の速さで割る前の値（長さ = 発生 + 持続 + 復帰）。

つなぎ方・前進の扱いは於兎（hito_oto_sosa.py。#596）と同じ。足は内へ寄せて運ぶ（hito_yose.py。#619）。所作は気ままに弾む: 振り抜きで片足が跳ね上がり、技の終わりに
手首で筆をくるりと回す（kururi）。絵筆は指の続きに持つので、右手の向き r は (筆先の向き, 掌の向く向き)
"""

import math

from hito import GROUPS, Clip, K, P, tameru
from hito_clips import MAE_SHITA, SOTO_SHITA
from hito_fumikomi import aida
from hito_nemu import KOSHI_KOBUSHI, nemu
from hito_oto_sosa import ASHI as OTO_ASHI
from hito_oto_sosa import LAG, owari
from hito_yose import YoseFumi

# 脚の長さ（スタッド）
ASHI = 1.8


class Fumi(YoseFumi):
    def __init__(self, hajime, susumu, made):
        super().__init__(hajime, susumu * OTO_ASHI / ASHI, made)


def kururi(t0, byo, pose, haba=48, kazu=6):
    """秒 t0 から byo 秒で、手首を回して筆先に小さな輪を描かせるキーの並び。始めと終わりは pose のまま"""
    out = []
    for i in range(kazu + 1):
        u = i / kazu
        w = math.sin(math.pi * u)
        out.append(K(
            round(t0 + byo * u, 4), pose,
            rwf=max(-78, min(78, pose["rwf"] + haba * w * math.sin(2 * math.pi * u))),
            rws=max(-34, min(34, pose["rws"] * (1 - w) + 32 * w * math.cos(2 * math.pi * u))),
            ru=pose["ru"] + 0.05 * w,
        ))
    return out


def nemu_sosa(h):
    M = h.mukeru
    tachi = dict(nemu(h)[0].keys[0][1])
    y0 = tachi["hy"]
    sugu = P(
        tachi, hx=0, hyaw=0, hroll=0, hpitch=0, cyaw=0, cpitch=0, croll=0, hdyaw=0, hdpitch=-4, hdroll=0,
        lgf=0, rgf=0, lgy=0, rgy=0, lgo=0, rgo=0, lgp=0, rgp=0,
    )
    ushiro = dict(lo=0.7, lu=-0.36, lf=-0.3, lelb=62, lelbz=0.7)  # 振る間、外・後ろへ流す左腕
    age = dict(lo=0.74, lu=0.36, lf=-0.24, lelb=60, lelbz=0.7)  # 跳ね上げた左腕

    def waza(mei, nagasa, utsu, keys, fumi, furi, memo):
        return Clip(mei, nagasa, keys, utsu=utsu, fps=60, furi=furi, memo=memo, lag=LAG, adv=fumi.adv(), tsunagu=True, ashi=fumi.made(nagasa))

    # ----- 1 段目 桃の一筆（0.42 秒、0.15 で当たる）。右の肩の高さから左へ横に一筆。右足で踏み込む -----
    a = M(P(
        sugu, hx=-0.05, hy=y0 - 0.1, hz=-0.04, hyaw=-24, hpitch=6, cyaw=-46, cpitch=-4, croll=-8, hdyaw=30,
        ro=0.86, ru=0.28, rf=-0.26, relb=76, relbz=0.5, lo=0.1, lu=0.0, lf=0.9, lelb=45, lelbz=0.0,
    ), r=((0.7, 0.6, -0.4), (0.2, 0.3, 0.93)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.14, hyaw=8, hpitch=10, cyaw=10, cpitch=4, croll=2, hdpitch=-6,
        ro=0.12, ru=0.06, rf=0.96, relb=70, relbz=0.0, **ushiro,
    ), r=((0.0, 0.05, 1), (-0.97, 0.0, 0.0)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.05, hy=y0 - 0.12, hz=0.18, hyaw=30, hpitch=8, cyaw=50, cpitch=2, croll=8, hdyaw=-24, hdpitch=-6,
        ro=-0.66, ru=-0.04, rf=0.62, relb=72, relbz=0.0, **ushiro,
    ), r=((-0.92, 0.1, 0.2), (-0.2, -0.3, -0.93)), l=SOTO_SHITA)
    s = P(c, hy=c["hy"] + 0.02, cyaw=58, hyaw=34, rf=0.52, ru=0.02)
    fm = Fumi(tachi, 1.8, 0.23).kakato("l", 0.05, 24).fumu("r", 0.02, 0.17, 0.46, y=8, takasa=0.15, keru=34).fumu("l", 0.14, 0.3, -0.3, y=14, takasa=0.2, p=46, keru=60)
    a1 = waza("Attack1", 0.42, 0.15, [
        K(0.0, tachi),
        K(0.03, aida(tachi, a, 0.55, 0.45, 0.4, False)),
        K(0.075, a),
        K(0.1, aida(a, b, 0.42, 0.24, 0.1)),
        K(0.125, aida(a, b, 0.82, 0.64, 0.44)),
        K(0.15, b),
        K(0.18, aida(b, c, 0.75, 0.62, 0.55)),
        K(0.21, c),
        K(0.26, s),
        K(0.34, s, hy=s["hy"] - 0.04, ru=0.0),
        K(0.42, aida(s, sugu, 0.1, 0.12, 0.08, False, hy=s["hy"] - 0.05)),
    ], fm, (0.09, 0.25), "ネムの 1 段目。桃の一筆。右の肩の外へ筆を引き、右足で弾んで踏み込んで、目の前を右から左へ横に大きく一筆で塗る")

    # ----- 2 段目 橙の返し（0.41 秒、0.14 で当たる）。左の下から右の上へ。左足で跳ねる -----
    ha = owari(a1)
    a = M(P(
        ha, hx=0.05, hy=y0 - 0.24, hz=0.0, hyaw=34, hpitch=14, cyaw=60, cpitch=8, croll=12, hdyaw=-30, hdpitch=-6,
        ro=-0.68, ru=-0.4, rf=0.42, relb=60, relbz=0.0, lo=0.66, lu=-0.24, lf=0.1, lelb=45, lelbz=0.6,
    ), r=((-0.8, -0.5, -0.2), (0, -0.8, -0.55)), l=SOTO_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.08, hz=0.15, hyaw=-4, hpitch=8, cyaw=-8, cpitch=0, croll=-2, hdpitch=-6,
        ro=0.12, ru=0.06, rf=0.96, relb=66, relbz=0.0, **ushiro,
    ), r=((0.3, 0.2, 0.93), (-0.94, 0.1, 0.3)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=-0.05, hy=0.0, hz=0.18, hyaw=-26, hpitch=-2, cyaw=-44, cpitch=-12, croll=-12, hdyaw=20, hdpitch=-6,
        ro=0.86, ru=0.42, rf=0.0, relb=74, relbz=0.4, lo=0.34, lu=-0.46, lf=0.56, lelb=40, lelbz=0.2,
    ), r=((0.75, 0.62, -0.1), (-0.15, 0.2, 0.95)), l=MAE_SHITA)
    s = P(c, hy=-0.01, cyaw=-52, hyaw=-30, ru=0.48, rf=-0.08)
    fm = (
        Fumi(ha, 1.7, 0.22)
        .fumu("l", 0.02, 0.15, 0.44, y=8, takasa=0.11, keru=34)
        .oku("r", 0.12, p=56).oku("r", 0.17, f=-0.26, u=0.16, p=66).oku("r", 0.23, f=-0.36, u=0.34, p=70, o=0.06)
        .oku("l", 0.22, p=34).oku("l", 0.3, p=26)
        .oku("r", 0.32, f=-0.3, u=0.2, p=60).oku("r", 0.38, f=-0.22, u=0.0, p=44)
    )
    a2 = waza("Attack2", 0.41, 0.14, [
        K(0.0, ha),
        K(0.03, aida(ha, a, 0.7, 0.6, 0.6, False)),
        K(0.065, a),
        K(0.09, aida(a, b, 0.42, 0.25, 0.1)),
        K(0.115, aida(a, b, 0.82, 0.64, 0.45)),
        K(0.14, b),
        K(0.17, aida(b, c, 0.75, 0.62, 0.55)),
        K(0.2, c),
        K(0.25, s),
        K(0.32, s, hy=-0.04, ru=0.5),
        K(0.41, aida(s, sugu, 0.12, 0.12, 0.08, False, hy=y0 - 0.08)),
    ], fm, (0.08, 0.24), "ネムの 2 段目。橙の返し。左の下へ巻いた筆を、左足で跳ねながら右の上へ塗り返し、右足を後ろへ跳ね上げて伸び上がる")

    # ----- 3 段目 ピヨチの突進（0.45 秒、0.16 で当たる）。筆を胸へ引いて、前をまっすぐ指す。右足 -----
    ha = owari(a2)
    a = M(P(
        sugu, hx=-0.02, hy=y0 - 0.16, hz=-0.1, hyaw=-34, hpitch=4, cyaw=-40, cpitch=-4, hdyaw=34, hdpitch=-4,
        ro=0.36, ru=0.1, rf=0.36, relb=66, relbz=0.5, lo=0.1, lu=-0.06, lf=0.9, lelb=50, lelbz=0.0,
    ), r=((-0.1, 0.35, 0.93), (-0.9, 0.2, 0.0)), l=MAE_SHITA)
    b = M(P(
        sugu, hx=-0.02, hy=y0 - 0.24, hz=0.24, hyaw=24, hpitch=12, cyaw=32, cpitch=4, hdyaw=-22, hdpitch=-10,
        ro=-0.02, ru=0.08, rf=0.98, relb=50, relbz=0.0, **age,
    ), r=((0, 0.08, 1), (-0.6, -0.8, 0)), l=SOTO_SHITA)
    c = P(b, hy=y0 - 0.3, hz=0.3, hyaw=28, cyaw=38, hpitch=15, ru=0.12, lu=0.46)
    s = P(c, hy=y0 - 0.26, hz=0.26, hpitch=11, cyaw=34, ru=0.17, rf=0.94, lu=0.4)
    fm = Fumi(ha, 2.0, 0.24).fumu("r", 0.03, 0.18, 0.56, y=4, takasa=0.2, keru=50).fumu("l", 0.14, 0.29, -0.4, y=24, takasa=0.07, p=44, keru=52)
    a3 = waza("Attack3", 0.45, 0.16, [
        K(0.0, ha),
        K(0.04, aida(ha, a, 0.6, 0.5, 0.5, False)),
        K(0.085, a),
        K(0.11, aida(a, b, 0.48, 0.34, 0.24, False)),
        K(0.135, aida(a, b, 0.86, 0.72, 0.62, False)),
        K(0.16, b),
        K(0.19, c),
        K(0.25, s),
        K(0.36, s, hy=s["hy"] - 0.02, ru=0.14, lu=0.44),
        K(0.45, aida(s, sugu, 0.08, 0.1, 0.06, False, hy=s["hy"] - 0.02)),
    ], fm, (0.11, 0.22), "ネムの 3 段目。ピヨチの突進。筆を胸の右へ引いて右膝を上げ、大きく踏み込んで筆先で前をまっすぐ指す。左腕は後ろの上へ跳ね上げる")

    # ----- 4 段目 緑の描き上げ（0.48 秒、0.18 で当たる）。右の後ろの下から、頭の上まで縦に。左足で伸び上がる -----
    ha = owari(a3)
    a = M(P(
        sugu, hx=-0.03, hy=y0 - 0.44, hz=0.0, hyaw=-22, hpitch=24, cyaw=-30, cpitch=14, croll=-8, hdyaw=18, hdpitch=-10,
        ro=0.52, ru=-0.72, rf=-0.2, relb=48, relbz=1.6, lo=0.2, lu=-0.2, lf=0.86, lelb=40, lelbz=0.0,
    ), r=((0.2, -0.86, -0.3), (-0.6, -0.3, 0.7)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.16, hyaw=0, hpitch=6, cyaw=2, cpitch=-4, hdpitch=-12,
        ro=0.1, ru=0.1, rf=0.95, relb=62, relbz=0.0, lo=0.66, lu=-0.34, lf=-0.26, lelb=35, lelbz=0.7,
    ), r=((0, 0.45, 0.9), (-0.3, 0.86, -0.4)), l=SOTO_SHITA)
    c = M(P(
        sugu, hy=0.1, hz=0.14, hyaw=10, hpitch=-8, cyaw=12, cpitch=-20, croll=6, hdpitch=-22,
        ro=0.42, ru=0.86, rf=0.1, relb=80, relbz=0.2, lo=0.66, lu=-0.6, lf=-0.14, lelb=30, lelbz=0.7,
    ), r=((0.15, 0.96, -0.1), (-0.6, 0.1, -0.8)), l=SOTO_SHITA)
    s = P(c, hy=0.07, cpitch=-24, rf=-0.02, ro=0.48)
    fm = (
        Fumi(ha, 2.0, 0.26)
        .fumu("l", 0.03, 0.15, 0.44, y=8, takasa=0.1, keru=50).kakato("r", 0.15, 50)
        .oku("l", 0.18, p=40).oku("r", 0.18, f=-0.2, u=0.06, p=60)
        .oku("l", 0.21, u=0.15, p=56).oku("r", 0.25, f=-0.06, u=0.36, p=50)
        .oku("l", 0.25, f=0.24, u=0.22, p=60).oku("l", 0.32, f=0.2, u=0.08, p=48).oku("r", 0.33, f=-0.02, u=0.28, p=40)
        .oku("l", 0.36, u=0.0, p=30).oku("l", 0.42, p=10).oku("r", 0.42, f=-0.12, u=0.0, p=26)
    )
    a4 = waza("Attack4", 0.48, 0.18, [
        K(0.0, ha),
        K(0.04, aida(ha, a, 0.55, 0.5, 0.45)),
        K(0.09, a),
        K(0.12, aida(a, b, 0.36, 0.22, 0.1)),
        K(0.15, aida(a, b, 0.82, 0.68, 0.5)),
        K(0.18, b),
        K(0.21, aida(b, c, 0.75, 0.65, 0.58)),
        K(0.245, c),
        K(0.3, s),
        K(0.38, s, hy=-0.04, cpitch=-18, ru=0.78),
        K(0.48, aida(s, sugu, 0.4, 0.36, 0.42, False, hy=y0 - 0.12)),
    ], fm, (0.11, 0.26), "ネムの 4 段目。緑の描き上げ。低くしゃがんで筆先を右の後ろの地面へ落とし、左足で伸び上がって頭の上まで縦に描き上げ、右膝を上げて背を反らす")

    # ----- 5 段目 青い輪（0.53 秒、0.18 で当たる）。左足 1 本でくるりと左へひと回りし、筆先で足もとに輪を描く -----
    ha = owari(a4)

    def mau(spin, hy, te, hidari, muki, ashiage=0.0, **over):
        return M(P(
            sugu, spin=spin, hy=hy, hpitch=8 - 8 * ashiage, cpitch=4 - 8 * ashiage, hdpitch=-4,
            ro=te[0], ru=te[1], rf=te[2], relb=50, relbz=0.4, lo=hidari[0], lu=hidari[1], lf=hidari[2], lelb=55, lelbz=0.4, **over,
        ), r=(muki, (-0.2, -0.3, 0.93)), l=SOTO_SHITA)

    a = mau(-24, y0 - 0.38, (0.68, -0.5, 0.1), (0.3, -0.1, 0.8), (0.75, -0.62, 0.2), hyaw=-10, cyaw=-26, hdyaw=14)
    hiku = (0.85, -0.5, 0.15)
    t = mau(360, y0 - 0.16, (0.84, 0.18, 0.26), (0.84, 0.24, -0.1), (0.85, 0.4, 0.3), 0.6, hyaw=8, cyaw=14, hdyaw=-8)
    s = P(t, hy=y0 - 0.2, cyaw=20, ru=0.24, lu=0.3)
    fm = (
        Fumi(ha, 1.4, 0.31)
        .oku("l", 0.06, p=20).oku("r", 0.06, p=50)
        .oku("l", 0.1, f=0.08, o=-0.02, u=0.1, p=50).oku("r", 0.1, f=-0.12, o=0.06, u=0.12, p=58)
        .oku("l", 0.18, f=0.04, o=-0.05, u=0.2, p=56).oku("r", 0.17, f=-0.22, o=0.2, u=0.4, p=64)
        .oku("l", 0.27, f=0.05, o=-0.04, u=0.18, p=50).oku("r", 0.27, f=-0.2, o=0.24, u=0.42, p=60)
        .oku("l", 0.34, f=0.12, o=0.04, u=0.0, p=8, y=12).oku("r", 0.38, f=-0.18, o=0.14, u=0.0, p=30, y=26)
    )
    a5 = waza("Attack5", 0.53, 0.18, [
        K(0.0, ha),
        K(0.055, a),
        K(0.09, mau(24, y0 - 0.34, (0.78, -0.48, 0.04), (0.5, -0.1, 0.6), hiku, 0.2, cyaw=-18)),
        K(0.135, mau(92, y0 - 0.18, (0.84, -0.4, 0.06), (0.7, 0.0, 0.3), hiku, 0.5, cyaw=-10)),
        K(0.18, mau(168, y0 - 0.06, (0.88, -0.3, 0.08), (0.8, 0.1, 0.1), hiku, 0.8)),
        K(0.24, mau(262, 0.0, (0.9, -0.12, 0.12), (0.84, 0.2, 0.0), (0.92, -0.25, 0.2), 1.0)),
        K(0.29, mau(324, 0.0, (0.88, 0.06, 0.2), (0.84, 0.26, -0.06), (0.9, 0.1, 0.25), 0.9, cyaw=8)),
        K(0.34, t),
        K(0.39, s),
        K(0.46, s, hy=s["hy"] + 0.04, ru=0.28),
        K(0.53, aida(s, P(sugu, spin=360), 0.1, 0.14, 0.1, False, hy=s["hy"] + 0.02)),
    ], fm, (0.08, 0.32), "ネムの 5 段目。青い輪。沈んで右へ巻き、左足 1 本でくるりと左へひと回りしながら筆先で足もとに輪を描き、両腕を開いてふわりと止まる")

    # ----- 6 段目 紫の牡丹（0.83 秒、0.3 で当たる）。高く跳んで両手で筆を振りかぶり、前の地面へ叩き付ける -----
    ha = owari(a5)
    a = P(ha, hy=y0 - 0.38, hz=0.04, hpitch=26, cpitch=14, hyaw=-6, cyaw=-10, ro=0.4, ru=-0.4, rf=0.5, lo=0.4, lu=-0.36, lf=0.56, lelbz=0.0, hdpitch=-14)
    ue = ((0.2, 0.8, -0.56), (-0.4, 0.5, 0.75))
    b = M(P(
        sugu, hy=0.5, hz=0.04, hyaw=-14, hpitch=-12, cyaw=-20, cpitch=-22, hdyaw=10, hdpitch=4,
        ro=0.44, ru=0.86, rf=-0.06, relb=80, relbz=0.3, lo=0.3, lu=0.84, lf=0.16, lelb=80, lelbz=0.2,
    ), r=ue, l=ue)
    c = M(P(
        sugu, hy=y0 - 0.3, hz=0.22, hyaw=4, hpitch=28, cyaw=10, cpitch=16, hdpitch=-12,
        ro=0.0, ru=-0.3, rf=0.93, relb=56, relbz=0.0, lo=-0.1, lu=-0.34, lf=0.9, lelb=56, lelbz=0.0,
    ), r=((-0.05, -0.5, 0.86), (-0.5, -0.76, -0.4)), l=((-0.2, -0.5, 0.86), (-0.5, -0.76, -0.4)))
    s = P(c, hy=y0 - 0.54, hz=0.24, hpitch=36, cpitch=22, cyaw=16, hdpitch=-20, ru=-0.66, rf=0.7, lu=-0.66, lf=0.7)
    d = M(P(
        sugu, hy=y0 - 0.06, hz=0.1, hyaw=-8, hpitch=0, cyaw=-10, cpitch=-6, croll=-4, hdpitch=-6, hdroll=6,
        ro=0.6, ru=0.1, rf=0.62, relb=62, relbz=0.2, lo=0.5, lu=-0.62, lf=0.02, lelb=85, lelbz=0.7,
    ), r=((0.3, 0.8, 0.5), (-0.9, 0.3, 0.1)), l=KOSHI_KOBUSHI)
    fm = (
        Fumi(ha, 2.6, 0.4)
        .oku("l", 0.06, p=28).oku("r", 0.06, p=36).oku("l", 0.1, u=0.16, p=52).oku("r", 0.1, u=0.16, p=56)
        .oku("l", 0.15, f=0.04, u=0.46, p=56, y=6).oku("r", 0.15, f=-0.12, u=0.52, p=64, y=12)
        .oku("l", 0.22, f=0.12, u=0.62, p=40).oku("r", 0.22, f=-0.14, u=0.66, p=60)
        .oku("l", 0.28, f=0.42, u=0.14, p=10).oku("r", 0.28, f=-0.08, u=0.16, p=34)
        .oku("l", 0.31, f=0.46, u=0.0, p=0).oku("r", 0.31, f=-0.04, u=0.0, p=34)
    )
    fm.fumu("l", 0.58, 0.72, 0.12, y=8, takasa=0.13, p=0, keru=30)
    a6 = waza("Attack6", 0.83, 0.3, [
        K(0.0, ha),
        K(0.055, a),
        K(0.1, aida(a, b, 0.36, 0.4, 0.36)),
        K(0.16, aida(a, b, 0.9, 0.85, 0.82)),
        K(0.205, b),
        K(0.235, aida(b, c, 0.22, 0.18, 0.14)),
        K(0.27, aida(b, c, 0.72, 0.66, 0.56)),
        K(0.3, c),
        K(0.34, s),
        K(0.42, s, hy=s["hy"] + 0.06, hpitch=33),
        K(0.52, s, hy=s["hy"] + 0.03, hpitch=35),
        K(0.62, aida(s, d, 0.75, 0.6, 0.6, False)),
    ] + kururi(0.65, 0.18, d, haba=40, kazu=4), fm, (0.22, 0.36), "ネムの 6 段目。紫の牡丹。縮んで高く跳び、両手で大筆を頭の上へ振りかぶって、着地と一緒に前の地面へ叩き付ける。沈んだ姿を残してから起き、筆をくるりと回して腰に手を当てる")

    # ----- C1 ウサピの頭突き（0.84 秒、0.34 で当たる）。目の前に大きく丸を描き、両手で前へ押し出す -----
    fude = ((0, 0.2, 0.98), (-0.95, 0.1, 0.1))

    HIROGE = ((0.8, 0.6, 0.0), (0.2, -0.3, 0.93))  # 外の上へ広げた左手

    def maru(ro, ru, rf, w, **over):
        # 丸を描く間は、腰を落として左腕を外の上へ広げたまま。w（0〜1）は右へ巻く進み
        return M(P(
            sugu, hx=-0.04 * w, hy=y0 - 0.34 - 0.06 * w, hz=-0.04 - 0.06 * w, hyaw=-6 - 14 * w, hpitch=14, cyaw=-6 - 18 * w, cpitch=4, hdyaw=16 * w, hdpitch=-10,
            ro=ro, ru=ru, rf=rf, relb=62, relbz=0.2, lo=0.84, lu=0.34, lf=0.1, lelb=66, lelbz=0.2, **over,
        ), r=fude, l=HIROGE)

    hari1 = maru(0.3, 0.52, 0.74, 0.0, hdroll=5, croll=6)
    kara1 = P(hari1, hy=hari1["hy"] + 0.03, lo=0.8, lu=-0.14, lelb=76, lelbz=0.5)  # 構えに着いた時。左腕は張りつめながら上がり切る
    # 丸を描き終えた筆を、右肩の外へ大きく引く
    a = M(P(
        sugu, hx=-0.08, hy=y0 - 0.46, hz=-0.14, hyaw=-30, hpitch=14, cyaw=-44, cpitch=2, croll=-14, hdyaw=36, hdpitch=-8, hdroll=-6,
        ro=0.84, ru=0.14, rf=-0.2, relb=70, relbz=0.6, lo=0.7, lu=0.42, lf=0.42, lelb=66, lelbz=0.2,
    ), r=((0.6, 0.75, -0.1), (-0.1, 0.2, 0.95)), l=HIROGE)
    b = M(P(
        sugu, hy=y0 - 0.2, hz=0.24, hyaw=4, hpitch=14, cyaw=2, cpitch=4, hdpitch=-14,
        ro=0.16, ru=0.06, rf=0.95, relb=62, relbz=0.0, lo=0.16, lu=0.04, lf=0.95, lelb=62, lelbz=0.0,
    ), r=((0.1, 0.75, 0.65), (0, -0.6, 0.8)), l=((0.1, 0.75, 0.65), (0, -0.6, 0.8)))

    def hidari(w):
        # 広げた左手は遅れて動く（LAG）ので、当たる時刻に右手とそろうよう先に進める
        return {c: v for c, v in aida(a, b, 0, 0, w).items() if c in GROUPS["left"]}

    s = P(b, hy=y0 - 0.24, hz=0.28, hpitch=17, rf=0.98, lf=0.98)
    d = M(P(
        sugu, hy=y0 - 0.02, hz=0.08, hyaw=-12, hpitch=-4, cyaw=-10, cpitch=-10, croll=-4, hdpitch=-6, hdroll=7,
        ro=0.62, ru=0.24, rf=0.54, relb=70, relbz=0.2, lo=0.5, lu=-0.62, lf=0.02, lelb=85, lelbz=0.7,
    ), r=((0.25, 0.86, 0.4), (-0.9, 0.3, 0.1)), l=KOSHI_KOBUSHI)
    fm = (
        Fumi(tachi, 3.2, 0.44)
        .fumu("l", 0.03, 0.17, 0.4, y=8, takasa=0.14, keru=44).fumu("r", 0.14, 0.33, 0.58, y=4, takasa=0.18, keru=50)
        .fumu("l", 0.36, 0.54, -0.2, y=10, takasa=0.13, p=34, keru=54).kakato("l", 0.74, 18)
    )
    c1 = waza("ChargeKogeki1", 0.84, 0.34, [
        K(0.0, tachi),
        K(0.045, kara1),
        K(0.085, maru(0.66, 0.14, 0.68, 0.2, croll=-4)),
        K(0.125, maru(0.36, -0.4, 0.78, 0.4, croll=-2)),
        K(0.165, maru(-0.24, -0.04, 0.9, 0.6, croll=6)),
        K(0.2, maru(0.06, 0.44, 0.84, 0.8, croll=-4)),
        K(0.222, aida(maru(0.06, 0.44, 0.84, 0.8, croll=-4), a, 0.5, 0.45, 0.42)),
        K(0.25, a),
        K(0.277, a, hy=a["hy"] - 0.04, cyaw=-48, rf=-0.24),
        K(0.298, aida(a, b, 0.5, 0.34, 0.22), **hidari(0.48)),
        K(0.32, aida(a, b, 0.88, 0.74, 0.62), **hidari(0.92)),
        K(0.34, b),
        K(0.38, s),
        K(0.46, s, hy=s["hy"] + 0.03, hpitch=14, rf=0.93, lf=0.9),
        K(0.56, aida(s, d, 0.5, 0.45, 0.42, False)),
    ] + kururi(0.62, 0.22, d), fm, (0.05, 0.4), "ネムの C1。ウサピの頭突き。左腕を広げて腰を落とし、歩み寄りながら目の前に大きな丸を一筆で描き、筆を右肩の外へ引いて、右足の踏み込みで丸ごと両手で前へ押し出す。終わりに筆をくるりと回す")

    # ----- C2 鯉の滝登り（0.8 秒、0.26 で当たる）。左の低い所で溜め、描き上げながら自分も跳ねる -----
    ha = owari(a1)
    a = M(P(
        sugu, hx=0.12, hy=y0 - 0.6, hz=-0.04, hyaw=30, hpitch=28, cyaw=42, cpitch=16, croll=24, hdyaw=-26, hdpitch=-14, hdroll=10,
        ro=-0.54, ru=-0.7, rf=0.3, relb=42, relbz=0.0, lo=0.34, lu=-0.7, lf=0.1, lelb=70, lelbz=0.8,
    ), r=((-0.86, -0.38, 0.0), (0.1, -0.5, -0.86)), l=KOSHI_KOBUSHI)
    b = M(P(
        sugu, hy=y0 - 0.14, hz=0.16, hyaw=0, hpitch=4, cyaw=-2, cpitch=-4, hdpitch=-12,
        ro=0.1, ru=0.16, rf=0.94, relb=65, relbz=0.0, lo=0.66, lu=-0.36, lf=-0.24, lelb=40, lelbz=0.7,
    ), r=((0.1, 0.5, 0.86), (-0.95, 0.2, 0.1)), l=SOTO_SHITA)
    c = M(P(
        sugu, hy=0.34, hz=0.14, hyaw=-14, hpitch=-14, cyaw=-22, cpitch=-24, croll=-6, hdyaw=8, hdpitch=-22,
        ro=0.52, ru=0.84, rf=0.06, relb=80, relbz=0.2, lo=0.72, lu=0.2, lf=-0.2, lelb=60, lelbz=0.6,
    ), r=((0.3, 0.93, 0.1), (-0.9, 0.3, 0.2)), l=SOTO_SHITA)
    s = P(c, hy=0.42, cpitch=-30, hpitch=-16, rf=-0.06)
    n = M(P(
        sugu, hy=y0 - 0.34, hz=0.1, hpitch=16, cyaw=-6, cpitch=6, hdpitch=-12,
        ro=0.62, ru=0.3, rf=0.5, relb=66, relbz=0.2, lo=0.66, lu=-0.1, lf=0.3, lelb=50, lelbz=0.4,
    ), r=((0.3, 0.8, 0.5), (-0.9, 0.3, 0.1)), l=SOTO_SHITA)
    fm = (
        Fumi(ha, 1.8, 0.36)
        .fumu("l", 0.02, 0.14, 0.3, y=10, takasa=0.1, p=10, keru=48).kakato("r", 0.16, 30)
        .oku("l", 0.22, p=40).oku("r", 0.22, p=46).oku("l", 0.26, u=0.12, p=56).oku("r", 0.26, u=0.12, p=58)
        .oku("l", 0.3, f=0.18, u=0.34, p=62).oku("r", 0.3, f=-0.1, u=0.36, p=66)
        .oku("l", 0.34, f=0.1, u=0.46, p=66).oku("r", 0.34, f=-0.14, u=0.52, p=70)
        .oku("l", 0.4, f=0.06, u=0.5, p=60).oku("r", 0.4, f=-0.2, u=0.6, p=74)
        .oku("l", 0.49, f=0.16, u=0.12, p=30).oku("r", 0.49, f=-0.14, u=0.14, p=40)
        .oku("l", 0.53, f=0.18, u=0.0, p=0, y=10).oku("r", 0.53, f=-0.14, u=0.0, p=20, y=20)
    )
    c2 = waza("ChargeKogeki2", 0.8, 0.26, [
        K(0.0, ha),
        K(0.05, aida(ha, a, 0.5, 0.45, 0.45)),
        K(0.12, a),
        K(0.18, a, hy=a["hy"] - 0.05, hpitch=31, cyaw=49, croll=27),
        K(0.21, aida(a, b, 0.42, 0.28, 0.14)),
        K(0.235, aida(a, b, 0.84, 0.7, 0.52)),
        K(0.26, b),
        K(0.295, aida(b, c, 0.72, 0.64, 0.6)),
        K(0.34, c),
        K(0.39, s),
        K(0.47, aida(s, n, 0.7, 0.6, 0.4)),
        K(0.53, n),
        K(0.6, aida(n, d, 0.6, 0.55, 0.5, False)),
    ] + kururi(0.64, 0.16, d, haba=36, kazu=4), fm, (0.18, 0.36), "ネムの C2。鯉の滝登り。左の低い所へ深く沈んで溜め、縦に描き上げる勢いで自分も両足で跳ね、鯉のように背を反らせて宙で伸びる。着地して筆をくるりと回す")

    # ----- C3 小鳥の群れ（1.1 秒。0.22 で打ち上げ、0.36・0.46・0.56・0.66 で小鳥が飛ぶ） -----
    ha = owari(a2)
    a = M(P(
        ha, hx=-0.1, hy=y0 - 0.26, hz=-0.1, hyaw=-38, hpitch=10, cyaw=-66, cpitch=-2, croll=-18, hdyaw=48, hdpitch=-6,
        ro=0.88, ru=0.0, rf=-0.32, relb=70, relbz=0.6, lo=0.0, lu=0.08, lf=0.92, lelb=45, lelbz=0.0,
    ), r=((0.86, 0.05, -0.5), (0.2, 0.2, 0.95)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.14, hz=0.16, hyaw=4, hpitch=8, cyaw=6, cpitch=0, hdpitch=-8,
        ro=0.1, ru=0.12, rf=0.96, relb=68, relbz=0.0, **ushiro,
    ), r=((0.0, 0.15, 0.98), (-0.97, 0.0, 0.0)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.04, hy=y0 - 0.02, hz=0.18, hyaw=26, hpitch=2, cyaw=40, cpitch=-8, croll=8, hdyaw=-24, hdpitch=-10,
        ro=-0.52, ru=0.46, rf=0.66, relb=74, relbz=0.0, lo=0.74, lu=-0.06, lf=0.14, lelb=64, lelbz=0.4,
    ), r=((-0.6, 0.76, 0.2), (-0.4, -0.1, -0.9)), l=SOTO_SHITA)

    def shiki(w, ue):
        # 小鳥を送る拍。筆を指揮棒のように、左右へ振りながら前へはじく。w は左（正）・右（負）
        return M(P(
            sugu, hx=0.03 * w, hy=(y0 - 0.02 if ue else y0 - 0.16), hz=0.14, hyaw=8 * w, hpitch=2, cyaw=14 * w, cpitch=-8 if ue else 2, croll=6 * w, hdpitch=-10, hdroll=-5 * w,
            ro=0.3 - 0.34 * w, ru=0.5 if ue else 0.12, rf=0.7 if ue else 0.86, relb=70, relbz=0.0,
            lo=0.5 + 0.1 * w, lu=0.3 if ue else 0.0, lf=0.5 if ue else 0.72, lelb=66, lelbz=0.1,
        ), r=((0.0, 0.9, 0.4) if ue else (0, 0.2, 0.98), (-0.95, 0.1, 0.1)), l=((0.1, 0.6, 0.76), (-0.3, -0.7, 0.6)))

    d3 = M(P(
        sugu, hy=y0 + 0.02, hz=0.1, hyaw=-10, hpitch=-4, cyaw=-10, cpitch=-12, croll=-6, hdpitch=-14, hdroll=7,
        ro=0.66, ru=0.02, rf=0.4, relb=60, relbz=0.4, lo=0.3, lu=0.42, lf=0.62, lelb=86, lelbz=0.0,
    ), r=((0.3, 0.8, 0.5), (-0.9, 0.3, 0.1)), l=((-0.8, 0.3, 0.3), (0, -0.96, 0.2)))
    fm = Fumi(ha, 2.0, 0.72).fumu("r", 0.03, 0.19, 0.34, y=8, takasa=0.14, keru=48).kakato("l", 0.2, 40)
    # 小鳥を送る 4 拍は、2 歩で寄せながら踵の上げ下げで弾む（拍ごとに踏み替えると、足がバタついて見える。#619）
    fm.fumu("l", 0.28, 0.44, 0.22, o=0.05, y=12, takasa=0.1, p=12, keru=40).kakato("r", 0.44, 24)
    fm.fumu("r", 0.5, 0.67, 0.14, o=0.05, y=12, takasa=0.1, p=10, keru=40).kakato("l", 0.6, 24).kakato("l", 0.82, 36)
    c3 = waza("ChargeKogeki3", 1.1, [0.22, 0.36, 0.46, 0.56, 0.66], [
        K(0.0, ha),
        K(0.05, aida(ha, a, 0.6, 0.5, 0.5, False)),
        K(0.11, a),
        K(0.15, aida(a, b, 0.44, 0.26, 0.12)),
        K(0.19, aida(a, b, 0.86, 0.7, 0.5)),
        K(0.22, b),
        K(0.265, c),
        K(0.31, shiki(1, True)),
        K(0.36, shiki(0.6, False)),
        K(0.41, shiki(-0.6, True)),
        K(0.46, shiki(-0.8, False)),
        K(0.51, shiki(0.6, True)),
        K(0.56, shiki(0.8, False)),
        K(0.61, shiki(-0.6, True)),
        K(0.66, shiki(-0.4, False)),
        K(0.71, shiki(-0.2, False), hz=0.2, rf=0.9),
        K(0.8, aida(shiki(-0.2, False), d3, 0.75, 0.7, 0.7, False)),
        K(0.88, d3),
        K(1.0, d3, hy=y0 + 0.05, hdroll=10, cpitch=-14),
        K(1.1, aida(d3, sugu, 0.12, 0.12, 0.1, False)),
    ], fm, (0.12, 0.28), "ネムの C3。小鳥の群れ。右の外から左の上へ横に長く一筆で描き、筆を指揮棒のように左右へはじいて小鳥を 4 回送り出す。最後は左手をかざして見送る")

    # ----- C4 牡丹の輪（0.86 秒、0.28 で当たる）。筆を引いて縮み、片足で一回転して花のように開く。その場 -----
    ha = owari(a3)
    a = M(P(
        sugu, spin=-8, hx=-0.08, hy=y0 - 0.66, hyaw=-24, hpitch=34, cyaw=-34, cpitch=30, croll=-14, hdyaw=20, hdpitch=-8, hdroll=-8,
        ro=0.66, ru=-0.6, rf=0.3, relb=60, relbz=0.6, lo=-0.4, lu=-0.44, lf=0.56, lelb=48, lelbz=0.0,
    ), r=((0.88, -0.3, 0.1), (-0.3, -0.7, 0.6)), l=((-0.7, 0.3, 0.6), (0, -0.9, 0.2)))
    m1 = M(P(
        sugu, spin=70, hy=y0 - 0.34, hpitch=14, cyaw=-10, cpitch=8, hdpitch=-6,
        ro=0.5, ru=-0.5, rf=0.6, relb=48, relbz=0.0, lo=0.1, lu=-0.24, lf=0.7, lelb=48, lelbz=0.0,
    ), r=((0.4, -0.7, 0.6), (-0.6, -0.6, -0.3)), l=MAE_SHITA)
    m2 = M(P(
        sugu, spin=186, hy=y0 - 0.12, hpitch=2, cpitch=-4, hdpitch=-6,
        ro=0.84, ru=-0.24, rf=0.3, relb=60, relbz=0.2, lo=0.7, lu=0.0, lf=0.4, lelb=60, lelbz=0.2,
    ), r=((0.85, -0.3, 0.4), (-0.3, -0.7, 0.6)), l=SOTO_SHITA)
    c = M(P(
        sugu, spin=292, hy=0.04, hpitch=-6, cpitch=-14, hdpitch=-10,
        ro=0.86, ru=0.4, rf=0.08, relb=74, relbz=0.3, lo=0.86, lu=0.38, lf=0.06, lelb=74, lelbz=0.3,
    ), r=((0.8, 0.6, 0.1), (-0.3, 0.3, 0.9)), l=((0.8, 0.6, 0.1), (-0.3, 0.3, 0.9)))
    s = P(c, spin=360, hy=-0.02, cpitch=-18, ru=0.5, lu=0.5)
    e = P(s, hy=y0 - 0.12, hpitch=0, cpitch=-8, ru=0.36, lu=0.3)
    fm = (
        Fumi(ha, 0.0, 0.4)
        .fumu("l", 0.01, 0.08, -0.12, o=0.1, y=14, takasa=0.06, p=30, keru=40).kakato("r", 0.08, 26).kakato("r", 0.105, 26).kakato("l", 0.105, 34)
        .oku("r", 0.125, f=0.08, o=-0.02, u=0.09, p=46).oku("l", 0.145, f=-0.12, o=0.12, u=0.18, p=60)
        .oku("r", 0.2, f=0.04, o=-0.05, u=0.2, p=56).oku("l", 0.2, f=-0.16, o=0.22, u=0.4, p=62)
        .oku("r", 0.3, f=0.04, o=-0.04, u=0.24, p=58).oku("l", 0.3, f=-0.14, o=0.24, u=0.4, p=58)
        .oku("r", 0.36, f=0.05, o=0.0, u=0.14, p=46).oku("l", 0.37, f=-0.12, o=0.22, u=0.2, p=46)
        .oku("r", 0.4, f=0.08, o=0.08, u=0.0, p=20, y=14).oku("l", 0.42, f=-0.08, o=0.16, u=0.0, p=26, y=24)
        .oku("r", 0.5, p=0).oku("l", 0.5, p=14)
    )
    c4 = waza("ChargeKogeki4", 0.86, 0.28, [
        K(0.0, ha),
        K(0.05, aida(ha, a, 0.55, 0.5, 0.45, False)),
        K(0.105, a),
        K(0.155, m1),
        K(0.215, m2),
        K(0.28, c),
        K(0.35, s, spin=346),
        K(0.4, s),
        K(0.5, e),
        K(0.58, e, hy=y0 - 0.08),
        K(0.62, aida(e, P(d, spin=360), 0.36, 0.32, 0.36, False)),
        K(0.66, aida(e, P(d, spin=360), 0.76, 0.7, 0.8, False)),
    ] + kururi(0.68, 0.18, P(d, spin=360), haba=40, kazu=4), fm, (0.11, 0.36), "ネムの C4。牡丹の輪。筆を右膝の外へ低く引いて小さく縮み、右足 1 本で左へひと回りしながら足もとに輪を描き、つぼみが開くように両腕を上へ大きく開く")

    # ----- C5 落書き（1.24 秒。0.18・0.29・0.4・0.51・0.62 で描きなぐり、0.8 で大きな一筆） -----
    ha = owari(a4)

    def guri(ro, ru, rf, w, saki, hy=0.0):
        # 描きなぐる拍。w は体を振る向き（正が左）。saki は筆先の横の向き
        return M(P(
            sugu, hx=0.05 * w, hy=y0 - 0.14 + hy, hz=0.14, hyaw=12 * w, hpitch=10, cyaw=24 * w, cpitch=2, croll=8 * w, hdyaw=-8 * w, hdpitch=-8, hdroll=-6 * w,
            ro=ro, ru=ru, rf=rf, relb=62, relbz=0.0, lo=0.68 + 0.05 * w, lu=0.12 * w, lf=0.12, lelb=62, lelbz=0.6,
        ), r=((saki, ru * 0.8, 0.8), (-0.95, 0.1, 0.1)), l=SOTO_SHITA)

    # 溜め: つま先立ちで伸び上がり、筆を頭の上へまっすぐ立てて、左の拳を突き出した腰に当てる
    g0 = M(P(
        sugu, hx=-0.08, hy=-0.05, hz=0.08, hyaw=-10, hpitch=-6, hroll=8, cyaw=-18, cpitch=-12, croll=14, hdyaw=12, hdpitch=-8, hdroll=12,
        ro=0.62, ru=0.76, rf=0.14, relb=66, relbz=0.0, lo=0.6, lu=-0.56, lf=-0.06, lelb=92, lelbz=0.5,
    ), r=((0.1, 0.98, 0.15), (-0.95, 0.1, 0.1)), l=KOSHI_KOBUSHI)
    g = [
        guri(-0.36, -0.36, 0.84, 1.0, -0.4, -0.08),
        guri(0.52, 0.42, 0.72, -0.9, 0.3, 0.06),
        guri(0.42, -0.4, 0.8, -0.6, 0.2, -0.08),
        guri(-0.36, 0.44, 0.8, 0.9, -0.4, 0.06),
        guri(0.56, 0.0, 0.8, -1.0, 0.4, -0.06),
    ]
    a = M(P(
        sugu, hx=-0.06, hy=y0 - 0.26, hz=0.0, hyaw=-34, hpitch=12, cyaw=-58, cpitch=2, croll=-12, hdyaw=38, hdpitch=-6,
        ro=0.86, ru=0.3, rf=-0.32, relb=76, relbz=0.6, lo=0.2, lu=-0.04, lf=0.86, lelb=45, lelbz=0.0,
    ), r=((0.7, 0.5, -0.5), (0.2, 0.3, 0.93)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.2, hz=0.18, hyaw=8, hpitch=12, cyaw=12, cpitch=4, hdpitch=-8,
        ro=0.12, ru=0.04, rf=0.96, relb=68, relbz=0.0, **ushiro,
    ), r=((0.0, 0.05, 1), (-0.97, 0.0, 0.0)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.06, hy=y0 - 0.14, hz=0.2, hyaw=36, hpitch=4, cyaw=56, cpitch=-6, croll=12, hdyaw=-34, hdpitch=-8,
        ro=-0.62, ru=0.34, rf=0.6, relb=74, relbz=0.0, **ushiro,
    ), r=((-0.8, 0.5, 0.3), (-0.3, -0.2, -0.93)), l=SOTO_SHITA)
    s = P(c, cyaw=63, hyaw=40, ru=0.4, rf=0.5)
    d5 = P(aida(s, sugu, 0.45, 0.42, 0.3, False), hy=y0 - 0.08, hdroll=6)
    fm = Fumi(ha, 2.2, 0.84)
    # 描きなぐる 5 拍は 2 歩、最後の一筆で右足を踏み込み、左足を寄せる（7 歩 → 4 歩。#619）
    fm.fumu("r", 0.06, 0.22, 0.32, o=0.05, y=12, takasa=0.12, p=6, keru=44).kakato("l", 0.22, 26)
    fm.fumu("l", 0.32, 0.48, 0.3, o=0.05, y=12, takasa=0.12, p=6, keru=44).kakato("r", 0.5, 30)
    fm.fumu("r", 0.62, 0.8, 0.5, o=0.04, y=6, takasa=0.15, keru=40).fumu("l", 0.8, 0.97, -0.24, o=0.05, y=12, takasa=0.13, p=36, keru=54)
    keys = [K(0.0, ha), K(0.06, aida(ha, g0, 0.7, 0.6, 0.6, False)), K(0.1, g0)]
    mae, t_mae = g0, 0.1
    for t, p in zip((0.18, 0.29, 0.4, 0.51, 0.62), g):
        # 溜めから振る 1 拍目は、腕を伸ばしたまま前へ回す（真っすぐ通すと、肩の近くで肘が折れる）
        kae = dict(ro=0.22, ru=0.46, rf=0.78) if mae is g0 else {}
        keys += [K(round(t_mae + (t - t_mae) * 0.55, 4), aida(mae, p, 0.6, 0.5, 0.4, False, **kae)), K(t, p)]
        mae, t_mae = p, t
    c5 = waza("ChargeKogeki5", 1.24, [0.18, 0.29, 0.4, 0.51, 0.62, 0.8], keys + [
        K(0.66, aida(mae, a, 0.6, 0.55, 0.5, False)),
        K(0.705, a),
        K(0.74, aida(a, b, 0.42, 0.24, 0.1)),
        K(0.77, aida(a, b, 0.84, 0.68, 0.48)),
        K(0.8, b),
        K(0.835, aida(b, c, 0.75, 0.65, 0.6)),
        K(0.87, c),
        K(0.94, s),
        K(1.06, s, hy=s["hy"] - 0.04, ru=0.36),
        K(1.24, d5),
    ], fm, (0.72, 0.9), "ネムの C5。落書き。つま先立ちで筆を高く立て、左の拳を腰に当てて溜め、足を踏み替えながら、右の上・左の下・右の上・右の下・左の上・右と筆を振り回して描きなぐり、最後に右の外へ大きく引いて、左の上まで思い切り一筆で薙ぐ")

    # ----- C6 虎の屏風（1.24 秒、0.5 で当たる）。大きく虎を描き、踏み込んで前を指す。爪の手で決める -----
    ha = owari(a5)

    def egaku(ro, ru, rf, w, hy, saki):
        return M(P(
            sugu, hx=0.05 * w, hy=hy, hz=0.02, hyaw=10 * w, hpitch=2, cyaw=20 * w, cpitch=-6, croll=8 * w, hdyaw=-4 * w, hdpitch=-8, hdroll=-5 * w,
            ro=ro, ru=ru, rf=rf, relb=66, relbz=0.1, lo=0.6, lu=-0.3, lf=0.3, lelb=56, lelbz=0.5,
        ), r=(saki, (-0.95, 0.1, 0.1)), l=SOTO_SHITA)

    e1 = egaku(0.7, 0.58, 0.34, -1.0, y0 + 0.02, (0.3, 0.7, 0.6))
    e2 = egaku(-0.44, 0.34, 0.76, 1.0, y0 - 0.04, (-0.4, 0.4, 0.8))
    e3 = egaku(0.6, -0.1, 0.72, -1.0, y0 - 0.16, (0.3, 0.0, 0.95))
    e4 = egaku(-0.3, -0.52, 0.72, 0.9, y0 - 0.3, (-0.3, -0.4, 0.86))
    a = M(P(
        sugu, hx=-0.04, hy=y0 - 0.2, hz=-0.14, hyaw=-38, hpitch=2, cyaw=-52, cpitch=-8, croll=-8, hdyaw=42, hdpitch=-6,
        ro=0.6, ru=0.2, rf=0.16, relb=72, relbz=0.5, lo=0.2, lu=0.06, lf=0.86, lelb=60, lelbz=0.2,
    ), r=((-0.1, 0.5, 0.86), (-0.8, 0.4, 0.0)), l=((0, 0.7, 0.7), (0, -0.6, 0.8)))
    b = M(P(
        sugu, hy=y0 - 0.32, hz=0.28, hyaw=26, hpitch=16, cyaw=36, cpitch=6, hdyaw=-26, hdpitch=-14,
        ro=-0.04, ru=0.1, rf=0.98, relb=50, relbz=0.0, lo=0.7, lu=0.1, lf=-0.24, lelb=62, lelbz=0.7,
    ), r=((0, 0.1, 1), (-0.6, -0.8, 0)), l=SOTO_SHITA)
    s = P(b, hy=y0 - 0.38, hz=0.32, hpitch=19, cyaw=42, lu=0.2, lf=-0.32)
    # 決め: 両手を虎の爪にして顔の横に立てる
    tsume = ((0.1, 0.8, 0.6), (0, -0.5, 0.86))
    d6 = M(P(
        sugu, hy=y0 - 0.16, hz=0.1, hyaw=-6, hpitch=6, cyaw=-4, cpitch=-2, hdpitch=-8, hdroll=6,
        ro=0.62, ru=0.16, rf=0.56, relb=66, relbz=0.3, lo=0.5, lu=0.2, lf=0.66, lelb=66, lelbz=0.2,
    ), r=((0.3, 0.86, 0.4), (-0.9, 0.3, 0.1)), l=tsume)
    fm = (
        Fumi(ha, 1.6, 0.7)
        .fumu("r", 0.05, 0.15, 0.02, o=0.12, y=20, takasa=0.09, p=6, keru=30).kakato("l", 0.14, 30)
        .fumu("l", 0.17, 0.27, 0.02, o=0.12, y=20, takasa=0.09, p=6, keru=34).kakato("r", 0.24, 30)
        .kakato("r", 0.3, 0).kakato("l", 0.34, 20)
        .fumu("r", 0.37, 0.51, 0.62, o=0.02, y=4, takasa=0.26, keru=40).fumu("l", 0.5, 0.66, -0.36, o=0.05, y=22, takasa=0.09, p=46, keru=56)
    )
    fm.fumu("l", 0.84, 0.98, -0.1, o=0.1, y=16, takasa=0.13, p=16, keru=54)
    c6 = waza("ChargeKogeki6", 1.24, 0.5, [
        K(0.0, ha),
        K(0.065, e1),
        K(0.11, aida(e1, e2, 0.6, 0.5, 0.45, False)),
        K(0.15, e2),
        K(0.19, aida(e2, e3, 0.6, 0.5, 0.45, False)),
        K(0.23, e3),
        K(0.265, aida(e3, e4, 0.6, 0.5, 0.45, False)),
        K(0.295, e4),
        K(0.35, aida(e4, a, 0.6, 0.55, 0.55)),
        K(0.4, a),
        K(0.435, aida(a, b, 0.4, 0.26, 0.18, False)),
        K(0.468, aida(a, b, 0.84, 0.7, 0.6, False)),
        K(0.5, b),
        K(0.55, s),
        K(0.68, s, hy=s["hy"] + 0.03, ru=0.14),
        K(0.82, s, hy=s["hy"] + 0.02, ru=0.13, cyaw=39),
        K(0.95, aida(s, d6, 0.8, 0.75, 0.75, False)),
        K(1.03, d6),
        K(1.12, d6, hy=y0 - 0.2, hdroll=-4, ru=0.12, lu=0.26),
        K(1.24, d6, hy=y0 - 0.14),
    ], fm, (0.05, 0.56), "ネムの C6。虎の屏風。足を踏み替えながら右の上・左・右・左の下と全身で大きく虎を描き、筆を引いて右膝を上げ、深く踏み込んで前を指す。最後は左手を虎の爪にして決める")

    # ----- 奥義 動植綵絵（2.3 秒。0.7 で牡丹、1.3 で魚と小鳥、1.75 で鳳凰を、前へ放つ。#623） -----
    # 大筆を右の後ろへ深く引いて溜め、右から左へ横いっぱいに薙ぎ、左から右へ返し、頭の上から前へ振り下ろして指す
    a = M(P(
        sugu, hx=-0.1, hy=-0.4, hz=-0.16, hyaw=-36, hpitch=12, hroll=-4, cyaw=-66, cpitch=6, croll=-12, hdyaw=48, hdpitch=-8,
        ro=0.86, ru=0.14, rf=-0.32, relb=74, relbz=0.5, lo=0.0, lu=0.1, lf=0.92, lelb=44, lelbz=0.0,
    ), r=((0.7, 0.35, -0.62), (0.2, 0.3, 0.93)), l=MAE_SHITA)
    fukaku = P(a, hy=-0.5, hz=-0.2, hyaw=-40, cyaw=-74, croll=-15, rf=-0.36, ru=0.1)
    b = M(P(
        sugu, hx=0.0, hy=-0.44, hz=0.24, hyaw=10, hpitch=16, cyaw=12, cpitch=8, croll=4, hdpitch=-12,
        ro=0.1, ru=0.0, rf=0.98, relb=70, relbz=0.0, **ushiro,
    ), r=((0.0, 0.02, 1), (-0.97, 0.0, 0.0)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.08, hy=-0.3, hz=0.28, hyaw=38, hpitch=8, hroll=4, cyaw=64, cpitch=-2, croll=14, hdyaw=-40, hdpitch=-8,
        ro=-0.7, ru=0.24, rf=0.52, relb=72, relbz=0.0, **ushiro,
    ), r=((-0.86, 0.42, 0.0), (-0.1, -0.3, -0.93)), l=SOTO_SHITA)
    s = P(c, hy=-0.24, hyaw=42, cyaw=74, croll=17, ru=0.32, rf=0.42)
    # 返す前に、左の低い所へ筆を沈めて溜める
    e = M(P(
        sugu, hx=0.08, hy=-0.48, hz=0.16, hyaw=36, hpitch=16, cyaw=66, cpitch=10, croll=14, hdyaw=-40, hdpitch=-10,
        ro=-0.7, ru=-0.42, rf=0.38, relb=60, relbz=0.0, lo=0.7, lu=-0.24, lf=0.06, lelb=50, lelbz=0.6,
    ), r=((-0.84, -0.4, -0.2), (0, -0.8, -0.55)), l=SOTO_SHITA)
    f = M(P(
        sugu, hy=-0.3, hz=0.26, hyaw=-4, hpitch=10, cyaw=-8, cpitch=0, croll=-2, hdpitch=-10,
        ro=0.14, ru=0.12, rf=0.96, relb=66, relbz=0.0, **ushiro,
    ), r=((0.2, 0.2, 0.95), (-0.94, 0.1, 0.3)), l=SOTO_SHITA)
    g = M(P(
        sugu, hx=-0.06, hy=-0.14, hz=0.16, hyaw=-30, hpitch=-4, cyaw=-52, cpitch=-14, croll=-14, hdyaw=30, hdpitch=-8,
        ro=0.86, ru=0.46, rf=-0.04, relb=74, relbz=0.4, lo=0.3, lu=-0.4, lf=0.62, lelb=40, lelbz=0.2,
    ), r=((0.75, 0.62, -0.1), (-0.15, 0.2, 0.95)), l=MAE_SHITA)
    # 頭の上へ振りかぶり、左膝を引き上げて伸び上がる
    tame = M(P(
        sugu, hx=-0.02, hy=-0.12, hz=0.0, hyaw=-20, hpitch=-10, cyaw=-30, cpitch=-24, croll=-4, hdyaw=16, hdpitch=-2,
        ro=0.42, ru=0.88, rf=-0.16, relb=80, relbz=0.2, lo=0.2, lu=0.2, lf=0.88, lelb=44, lelbz=0.0,
    ), r=((0.16, 0.6, -0.78), (-0.95, 0.15, 0.0)), l=MAE_SHITA)
    hanatsu = M(P(
        sugu, hx=0.02, hy=-0.56, hz=0.4, hyaw=18, hpitch=24, cyaw=26, cpitch=16, croll=2, hdyaw=-14, hdpitch=-24,
        ro=0.12, ru=0.12, rf=0.98, relb=72, relbz=0.0, lo=0.78, lu=0.0, lf=-0.46, lelb=46, lelbz=0.7,
    ), r=((0.0, 0.06, 1), (-0.97, 0.0, 0.0)), l=SOTO_SHITA)
    nobi = P(hanatsu, hy=-0.62, hz=0.44, hpitch=27, cyaw=32, ru=0.18, lu=0.06)
    orosu = P(aida(nobi, d, 0.4, 0.34, 0.3), lo=0.84, lu=-0.3, lf=-0.24, lelb=60, lelbz=0.7)
    do = P(d, hy=y0 - 0.02)
    fm = Fumi(tachi, 0.0, 1.9)
    (
        # 右足を後ろへ引いて溜め、左足の踵を浮かせてから、右足で大きく踏み込む
        fm.fumu("r", 0.04, 0.2, -0.42, o=0.1, y=26, takasa=0.12, p=10, keru=34).kakato("l", 0.3, 16)
        .fumu("r", 0.52, 0.68, 0.5, o=0.04, y=6, takasa=0.24, p=0, keru=48).kakato("l", 0.7, 40).kakato("l", 0.9, 30)
        # 返しは左足で踏み込む
        .fumu("l", 1.12, 1.28, 0.5, o=0.06, y=8, takasa=0.2, p=0, keru=50).kakato("r", 1.3, 34)
        .fumu("r", 1.31, 1.44, -0.12, o=0.08, y=20, takasa=0.14, p=8, keru=44)
        # 締めは左膝を引き上げ、床を踏み鳴らして前へ
        .oku("l", 1.46, p=40).oku("l", 1.54, f=0.24, u=0.34, p=40).oku("l", 1.64, f=0.3, u=0.5, p=30).oku("l", 1.735, f=0.72, u=0.0, p=0, y=6)
        .kakato("r", 1.5, 26).kakato("r", 1.64, 34).kakato("r", 1.75, 52).kakato("r", 2.0, 48)
        # 足を戻す
        .fumu("l", 2.06, 2.17, 0.1, o=0.06, y=10, takasa=0.12, p=0, keru=26).fumu("r", 2.15, 2.27, -0.08, o=0.08, y=22, takasa=0.1, p=14, keru=40)
    )
    ougi = waza("Ougi", 2.3, [0.7, 1.3, 1.75], [
        K(0.0, tachi),
        K(0.08, aida(tachi, a, 0.6, 0.5, 0.4, False)),
        K(0.2, a),
        K(0.36, fukaku),
        K(0.52, fukaku, hy=-0.54, cyaw=-77),
        K(0.59, aida(fukaku, b, 0.4, 0.22, 0.08)),
        K(0.65, aida(fukaku, b, 0.8, 0.62, 0.42)),
        K(0.7, b),
        K(0.735, aida(b, c, 0.75, 0.62, 0.55)),
        K(0.77, c),
        K(0.84, s),
        K(0.96, s, hy=-0.28, ru=0.28, croll=15),
        K(1.08, aida(s, e, 0.6, 0.5, 0.42)),
        K(1.17, e),
        K(1.22, aida(e, f, 0.42, 0.25, 0.1)),
        K(1.265, aida(e, f, 0.82, 0.64, 0.45)),
        K(1.3, f),
        K(1.335, aida(f, g, 0.75, 0.62, 0.55)),
        K(1.37, g),
        K(1.43, g, hy=-0.12, cyaw=-58, ru=0.52),
        K(1.52, aida(g, tame, 0.62, 0.56, 0.5)),
        K(1.59, tame),
        K(1.64, tame, hy=-0.08, cpitch=-28, ru=0.92),
        K(1.68, aida(tame, hanatsu, 0.4, 0.3, 0.14)),
        K(1.72, aida(tame, hanatsu, 0.82, 0.72, 0.56)),
        K(1.75, hanatsu),
        K(1.81, nobi),
        K(1.95, nobi, hy=-0.6, cyaw=30),
        K(2.02, nobi, hy=-0.58, cyaw=29, ru=0.16),
        K(2.12, orosu),
        K(2.21, aida(orosu, do, 0.62, 0.55, 0.5)),
        K(2.3, do),
    ], fm, (0.55, 1.86), "ネムの奥義。動植綵絵。右足を引いて大筆を右の後ろへ深く構え、踏み込みながら右から左へ横いっぱいに薙いで牡丹を咲かせ、左足を継いで左から右へ薙ぎ返して魚と小鳥を放つ。左膝を引き上げて筆を頭の上へ振りかぶり、床を踏み鳴らして前へ振り下ろし、鳳凰を放った先を指したまま残す")

    # ----- 返し（ガードカウンター。1.35 秒、1.0 秒で当たる。攻撃の速さで縮まない）。その場で受けて返す -----
    YOKO = ((-0.96, 0.15, 0.2), (0, -0.15, 0.98))  # 筆の軸を横にして受ける
    ukeru = M(P(
        sugu, hx=-0.04, hy=y0 - 0.18, hz=-0.1, hpitch=6, cpitch=6, croll=-6, hdpitch=-6, hdroll=-6,
        ro=0.34, ru=0.12, rf=0.58, relb=88, relbz=0.0, lo=0.34, lu=0.08, lf=0.58, lelb=88, lelbz=0.0,
    ), r=YOKO, l=YOKO)
    shizumu = P(ukeru, hy=y0 - 0.32, hz=-0.14, hpitch=12, cpitch=14, rf=0.4, lf=0.4)
    # 1 筆目の始め（右の上）。左足を後ろへ跳ね上げて、片足で狙う
    ru = M(P(
        sugu, hx=-0.1, hy=y0 - 0.14, hz=-0.02, hyaw=-22, hpitch=2, hroll=-4, cyaw=-36, cpitch=-8, croll=-12, hdyaw=28, hdpitch=-4, hdroll=-8,
        ro=0.78, ru=0.62, rf=-0.14, relb=80, relbz=0.4, lo=0.12, lu=0.08, lf=0.9, lelb=46, lelbz=0.0,
    ), r=((0.5, 0.82, -0.25), (0.1, 0.3, 0.94)), l=MAE_SHITA)
    naka = M(P(
        sugu, hy=y0 - 0.16, hz=0.08, hyaw=6, hpitch=10, cyaw=8, cpitch=4, hdpitch=-8,
        ro=0.12, ru=0.06, rf=0.96, relb=68, relbz=0.0, **ushiro,
    ), r=((0.0, 0.05, 1), (-0.97, 0.0, 0.0)), l=SOTO_SHITA)
    ld = M(P(
        sugu, hx=0.05, hy=y0 - 0.26, hz=0.1, hyaw=26, hpitch=14, cyaw=44, cpitch=8, croll=10, hdyaw=-20, hdpitch=-8,
        ro=-0.56, ru=-0.42, rf=0.58, relb=56, relbz=0.0, **ushiro,
    ), r=((-0.8, -0.5, 0.2), (-0.1, -0.6, -0.8)), l=SOTO_SHITA)
    lu = M(P(
        sugu, hx=0.06, hy=y0 - 0.08, hz=0.06, hyaw=20, hpitch=2, cyaw=36, cpitch=-8, croll=8, hdyaw=-16, hdpitch=-4,
        ro=-0.44, ru=0.5, rf=0.66, relb=78, relbz=0.0, **ushiro,
    ), r=((-0.7, 0.66, 0.2), (-0.3, -0.1, -0.94)), l=SOTO_SHITA)
    b = P(naka, hyaw=-4, cyaw=-8, hy=y0 - 0.18)
    rd = M(P(
        sugu, hx=-0.06, hy=y0 - 0.24, hz=0.1, hyaw=-26, hpitch=12, cyaw=-46, cpitch=4, croll=-10, hdyaw=24, hdpitch=-8,
        ro=0.86, ru=-0.36, rf=0.04, relb=60, relbz=0.6, lo=0.62, lu=0.3, lf=0.3, lelb=66, lelbz=0.4,
    ), r=((0.86, -0.48, 0.1), (0.1, 0.1, 0.98)), l=SOTO_SHITA)
    s = P(rd, hy=y0 - 0.28, cyaw=-52, rf=-0.06, ru=-0.3)
    # 筆を肩へ担ぎ、左の手を腰に当てて出来を眺める
    d = M(P(
        sugu, hx=-0.05, hy=y0 - 0.06, hz=0.02, hyaw=-10, hroll=-4, cyaw=-10, cpitch=-6, croll=4, hdyaw=8, hdpitch=-6, hdroll=8,
        ro=0.5, ru=0.1, rf=0.3, relb=60, relbz=0.6, lo=0.46, lu=-0.56, lf=0.0, lelb=88, lelbz=0.8,
    ), r=((0.3, 0.94, -0.1), (-0.6, 0.2, 0.75)), l=KOSHI_KOBUSHI)
    fm = (
        Fumi(tachi, 0.0, 1.0)
        .kakato("r", 0.1, 10).fumu("r", 0.18, 0.32, 0.02, o=0.04, y=14, takasa=0.08, keru=30)
        .oku("l", 0.3, p=40).oku("l", 0.4, f=-0.2, u=0.2, p=62).oku("l", 0.5, f=-0.3, u=0.36, p=70).oku("l", 0.74, f=-0.3, u=0.38, p=70)
        .oku("l", 0.8, f=0.0, u=0.24, p=30).oku("l", 0.86, f=0.26, u=0.0, p=0, y=6)
        .kakato("r", 0.44, 8).kakato("r", 0.74, 12).kakato("r", 0.86, 40).kakato("r", 0.98, 50)
        .oku("r", 1.04, f=-0.2, u=0.14, p=66).oku("r", 1.1, f=-0.34, u=0.32, p=70).oku("r", 1.18, f=-0.32, u=0.3, p=66)
        .oku("r", 1.28, f=-0.1, u=0.0, p=24, y=18).kakato("r", 1.35, 14)
    )
    kaeshi = waza("GuardCounter", 1.35, 1.0, [
        K(0.0, aida(tachi, ukeru, 0.6, 0.6, 0.6)),
        K(0.05, ukeru),
        K(0.13, shizumu),
        K(0.2, shizumu, hy=y0 - 0.34),
        K(0.32, aida(shizumu, ru, 0.55, 0.5, 0.5, False)),
        K(0.44, ru),
        K(0.58, ru, hy=y0 - 0.18, ru=0.66),
        K(0.74, ru, hy=y0 - 0.2, ru=0.68, cyaw=-41),
        K(0.78, aida(ru, naka, 0.46, 0.36, 0.3)),
        K(0.815, naka),
        K(0.86, ld),
        K(0.9, aida(ld, lu, 0.55, 0.5, 0.5)),
        K(0.94, lu),
        K(0.97, aida(lu, b, 0.52, 0.48, 0.46)),
        K(1.0, b),
        K(1.035, aida(b, rd, 0.66, 0.56, 0.54)),
        K(1.07, rd),
        K(1.13, s),
        K(1.2, s, hy=y0 - 0.24),
        K(1.28, aida(s, d, 0.62, 0.56, 0.56, False)),
        K(1.35, d),
    ], fm, (0.77, 1.12), "ネムの返し。バツ返し。筆の軸で受けて片足で跳ね、右の上から左の下、左の上から右の下へと、目の前に大きなバツを二筆で描く。右足を後ろへ跳ね上げ、筆を立てて腰に手を当てる")

    # 溜め（2026-12-27）。構えに早く着いて張りつめ、振りの速さは変えない。秒は Config の発生（Startup）の増えた分。C1 は、当たりから決まった秒だけ
    # 前に始まる丸の絵（Config の WazaMitame の Hayame）に手を合わせるので、丸を描く前で張りつめる
    c1 = tameru(c1, 0.06, 0.045, tsuku=0.055, hari={c: hari1[c] - kara1[c] for c in ("hy", "lo", "lu", "lelb", "lelbz")})
    c2 = tameru(c2, 0.08, 0.12, hari=dict(hy=-0.03, cyaw=4, croll=2))
    c3 = tameru(c3, 0.12, 0.11, hari=dict(hy=-0.05, cyaw=-6))
    c4 = tameru(c4, 0.16, 0.105, hari=dict(hy=-0.03, cyaw=-6), ashi="issho", owari=0.4)
    c5 = tameru(c5, 0.16, 0.1, hari=dict(hy=0.02, cpitch=-4))
    # 溜めの間は、着けた足のままつま先立ちになる
    c5.ashi = [c5.ashi[0]] + [(t, P(c5.ashi[0][1], lgp=44, rgp=48)) for t in (0.09, 0.16)] + c5.ashi[2:]
    return [a1, a2, a3, a4, a5, a6, c1, c2, c3, c4, c5, c6, ougi, kaeshi]
