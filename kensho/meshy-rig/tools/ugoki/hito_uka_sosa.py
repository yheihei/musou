"""操作キャラクターの宇迦（護符。#597）の攻撃の動きのキー。hito_clips.py の SOSA が読む。

将の宇迦（hito_uka.py。通常 3 段・チャージ・乱舞は確定した型）とは別の表で、立ち（構え）だけを将の構えの始めのキーから読む。
動きの名前は行動と段（Attack1〜6・ChargeKogeki1〜6・Ougi。Ugoki.luau の actionMeiOf）で、秒は Config.luau の
Bukishu.Gofu と Ougi.Timelines.KyubiNoHomura の、攻撃の速さで割る前の値（長さ = 発生 + 持続 + 復帰）。

つなぎ方・前進の扱いは於兎（hito_oto_sosa.py。#596）と同じ。足は内へ寄せて運ぶ（hito_yose.py。#619）。右手の護符は開いた掌の続きに持つ（札の伸びる向き = 指の向き）。
"""

import math

from hito import Clip, K, P, hayameru, tameru
from hito_clips import MAE_SHITA, SOTO_SHITA, UE_MAE, UE_UCHI
from hito_fumikomi import aida
from hito_oto_sosa import ASHI as OTO_ASHI
from hito_oto_sosa import LAG, owari
from hito_uka import FUDA_NAGARE, HIRAKU, KOSA, uka
from hito_yose import YoseFumi

# 脚の長さ（スタッド）
ASHI = 1.79


class Fumi(YoseFumi):
    def __init__(self, hajime, susumu, made):
        super().__init__(hajime, susumu * OTO_ASHI / ASHI, made)


def uka_sosa(h):
    M = h.mukeru
    kamae = next(c for c in uka(h) if c.name == "Kamae")
    tachi = dict(kamae.keys[0][1])
    y0 = tachi["hy"]
    sugu = P(tachi, hx=0, hyaw=0, cyaw=0, hroll=0, hdyaw=0, hdroll=0, lgf=0, rgf=0, lgy=0, rgy=0, lgo=0, rgo=0, lgp=0, rgp=0)
    # 振る間、外・後ろへ引く左腕・右腕
    hiku_l = dict(lo=0.62, lu=-0.5, lf=-0.34, lelb=45, lelbz=0.9)
    hiku_r = dict(ro=0.62, ru=-0.5, rf=-0.34, relb=45, relbz=0.9)

    def waza(mei, nagasa, utsu, keys, fumi, furi, memo):
        return Clip(mei, nagasa, keys, utsu=utsu, fps=60, furi=furi, memo=memo, lag=LAG, adv=fumi.adv(), tsunagu=True, ashi=fumi.made(nagasa))

    # ----- 1 段目 札打ち（0.44 秒、0.16 で当たる）。右の頭の横から左の下へ打ち下ろす。左足で踏み込む -----
    a = M(P(
        sugu, hx=-0.05, hy=y0 - 0.05, hz=-0.06, hyaw=-26, hpitch=-2, cyaw=-40, cpitch=-10, croll=-8, hdyaw=30, hdpitch=0,
        ro=0.62, ru=0.62, rf=-0.16, relb=80, relbz=0.3, lo=0.06, lu=-0.04, lf=0.9, lelb=40, lelbz=0.0,
    ), r=((0.15, 0.9, -0.4), (0.2, 0.3, 0.93)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.14, hyaw=4, hpitch=12, cyaw=10, cpitch=6, croll=2, hdpitch=-8,
        ro=0.0, ru=0.06, rf=0.97, relb=60, relbz=0.0, **hiku_l,
    ), r=MAE_SHITA, l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.05, hy=y0 - 0.22, hz=0.17, hyaw=20, hpitch=16, cyaw=38, cpitch=12, croll=8, hdyaw=-20, hdpitch=-10,
        ro=-0.5, ru=-0.56, rf=0.6, relb=45, relbz=0.0, lo=0.66, lu=-0.44, lf=-0.42, lelb=46, lelbz=0.9,
    ), r=FUDA_NAGARE, l=SOTO_SHITA)
    s = P(c, hy=c["hy"] - 0.02, cyaw=45, hyaw=24, ru=-0.62, rf=0.52)
    fm = Fumi(tachi, 1.8, 0.24).kakato("r", 0.05, 24).fumu("l", 0.03, 0.17, 0.46, y=6, takasa=0.14, keru=28).fumu("r", 0.14, 0.28, -0.32, y=16, takasa=0.09, p=42, keru=52)
    a1 = waza("Attack1", 0.44, 0.16, [
        K(0.0, tachi),
        K(0.03, aida(tachi, a, 0.5, 0.42, 0.4, False)),
        K(0.08, a),
        K(0.105, aida(a, b, 0.42, 0.24, 0.1)),
        K(0.13, aida(a, b, 0.8, 0.62, 0.44)),
        K(0.16, b),
        K(0.19, aida(b, c, 0.75, 0.62, 0.55)),
        K(0.22, c),
        K(0.27, s),
        K(0.35, s, hy=s["hy"] + 0.02, ru=-0.6),
        K(0.44, aida(s, sugu, 0.1, 0.12, 0.08, False, hy=s["hy"] + 0.03)),
    ], fm, (0.1, 0.25), "宇迦（操作）の 1 段目。札打ち。護符を右の頭の横へ振りかぶり、左足で跳び込んで手首を返し、前へ打ち下ろして左の下へ流す")

    # ----- 2 段目 払い札（0.43 秒、0.15 で当たる）。引いた左手で、左の腰から右の上へ薙ぐ。右足で踏み込む -----
    ha = owari(a1)
    a = M(P(
        ha, hx=0.06, hy=y0 - 0.2, hz=0.0, hyaw=32, hpitch=14, cyaw=54, cpitch=8, croll=10, hdyaw=-34, hdpitch=-6,
        lo=0.74, lu=-0.5, lf=-0.3, lelb=46, lelbz=0.8, ro=-0.2, ru=-0.5, rf=0.7,
    ), r=FUDA_NAGARE, l=((0.7, -0.6, -0.2), (0.1, -0.2, 0.97)))
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.14, hyaw=-2, hpitch=12, cyaw=-6, cpitch=2, hdpitch=-6,
        lo=0.1, lu=-0.02, lf=0.96, lelb=65, lelbz=0.0, ro=0.4, ru=-0.5, rf=0.2, relb=45, relbz=0.6,
    ), l=((0.3, 0.1, 0.94), (-0.94, 0.1, 0.3)), r=SOTO_SHITA)
    c = M(P(
        sugu, hx=-0.05, hy=y0 - 0.06, hz=0.16, hyaw=-24, hpitch=4, cyaw=-42, cpitch=-8, croll=-10, hdyaw=22, hdpitch=-6,
        lo=-0.42, lu=0.44, lf=0.72, lelb=72, lelbz=0.0, ro=0.7, ru=-0.42, rf=-0.16, relb=48, relbz=0.7,
    ), l=((-0.7, 0.6, 0.36), (-0.4, 0.0, -0.9)), r=SOTO_SHITA)
    s = P(c, hy=c["hy"] - 0.02, cyaw=-50, hyaw=-28, lu=0.48, lo=-0.5)
    fm = Fumi(ha, 1.6, 0.23).fumu("r", 0.02, 0.17, 0.46, y=8, takasa=0.14, keru=48).fumu("l", 0.13, 0.27, -0.32, y=12, takasa=0.08, p=40, keru=52)
    a2 = waza("Attack2", 0.43, 0.15, [
        K(0.0, ha),
        K(0.03, aida(ha, a, 0.6, 0.5, 0.5, False)),
        K(0.075, a),
        K(0.1, aida(a, b, 0.42, 0.24, 0.1)),
        K(0.125, aida(a, b, 0.8, 0.64, 0.44)),
        K(0.15, b),
        K(0.18, aida(b, c, 0.75, 0.62, 0.55)),
        K(0.21, c),
        K(0.26, s),
        K(0.34, s, hy=s["hy"] - 0.03, lu=0.5),
        K(0.43, aida(s, sugu, 0.1, 0.12, 0.08, False, hy=s["hy"] - 0.05)),
    ], fm, (0.09, 0.25), "宇迦（操作）の 2 段目。払い札。1 段目で引いた左手をさらに巻き、右足で踏み込んで、左の腰から右の上へ札を撒いて薙ぐ")

    # ----- 3 段目 二枚返し（0.48 秒、0.18 で当たる）。胸の前で交差させ、左右へ開く。左足 -----
    ha = owari(a2)
    a = M(P(
        sugu, hx=0.0, hy=y0 - 0.28, hz=-0.04, hyaw=-6, hpitch=18, cyaw=-6, cpitch=16, hdyaw=4, hdpitch=-10,
        ro=-0.5, ru=-0.1, rf=0.5, relb=45, relbz=0.0, lo=-0.5, lu=-0.26, lf=0.46, lelb=40, lelbz=0.0,
    ), r=KOSA, l=KOSA)
    b = M(P(
        sugu, hy=y0 - 0.18, hz=0.18, hyaw=4, hpitch=12, cyaw=2, cpitch=0, hdpitch=-8,
        ro=0.34, ru=0.06, rf=0.9, relb=64, relbz=0.0, lo=0.34, lu=-0.04, lf=0.9, lelb=60, lelbz=0.0,
    ), r=HIRAKU, l=HIRAKU)
    c = M(P(
        sugu, hy=y0 - 0.04, hz=0.2, hyaw=-4, hpitch=0, cyaw=-8, cpitch=-16, croll=-6, hdpitch=-6, hdyaw=4,
        ro=0.82, ru=0.46, rf=0.16, relb=76, relbz=0.3, lo=0.88, lu=-0.24, lf=0.14, lelb=50, lelbz=0.5,
    ), r=((0.75, 0.6, 0.2), (0.2, -0.5, 0.85)), l=SOTO_SHITA)
    s = P(c, hy=c["hy"] - 0.02, cpitch=-20, ru=0.54, rf=0.06, lu=-0.3, lf=0.02)
    fm = Fumi(ha, 2.0, 0.26).fumu("l", 0.03, 0.19, 0.48, y=6, takasa=0.14, keru=48).fumu("r", 0.16, 0.3, -0.3, y=12, takasa=0.08, p=44, keru=54)
    a3 = waza("Attack3", 0.48, 0.18, [
        K(0.0, ha),
        K(0.05, aida(ha, P(a, ro=0.3, ru=-0.4, rf=0.66, relb=46, relbz=0.3), 0.6, 0.6, 0.8, False)),
        K(0.1, a),
        K(0.125, aida(a, b, 0.42, 0.26, 0.12, False)),
        K(0.15, aida(a, b, 0.8, 0.64, 0.46, False)),
        K(0.18, b),
        K(0.21, aida(b, c, 0.72, 0.62, 0.58)),
        K(0.24, c),
        K(0.29, s),
        K(0.38, s, hy=s["hy"] - 0.04, cpitch=-17),
        K(0.48, aida(s, sugu, 0.1, 0.1, 0.08, False, hy=s["hy"] - 0.06)),
    ], fm, (0.11, 0.26), "宇迦（操作）の 3 段目。二枚返し。両手を胸の前で交差させて縮み、左足で踏み込んで両腕を左右へ切り開き、右を高く左を低く胸を張る")

    # ----- 4 段目 伏せ火（0.56 秒、0.22 で当たる）。護符を掲げ、片膝で前の地面へ貼る。左足が前のまま滑り込む -----
    ha = owari(a3)
    a = M(P(
        sugu, hx=-0.02, hy=y0 - 0.12, hz=0.06, hyaw=-14, hpitch=-6, cyaw=-22, cpitch=-14, hdyaw=10, hdpitch=0,
        ro=0.4, ru=0.84, rf=0.06, relb=80, relbz=0.2, lo=0.3, lu=-0.1, lf=0.84, lelb=45, lelbz=0.0,
    ), r=UE_MAE, l=MAE_SHITA)
    b = M(P(
        sugu, hy=-0.6, hz=0.16, hyaw=4, hpitch=38, cyaw=10, cpitch=20, hdpitch=-10,
        ro=-0.04, ru=-0.72, rf=0.66, relb=55, relbz=0.0, lo=0.66, lu=-0.3, lf=-0.4, lelb=50, lelbz=1.0,
    ), r=((0, -0.6, 0.8), (0, -0.8, -0.6)), l=SOTO_SHITA)
    n = M(P(
        sugu, hy=y0 - 0.26, hz=0.1, hyaw=-4, hpitch=12, cyaw=-4, cpitch=4, hdpitch=-4,
        ro=0.06, ru=0.3, rf=0.86, relb=62, relbz=0.0, lo=0.6, lu=-0.3, lf=0.3, lelb=48, lelbz=0.5,
    ), r=((0, 0.3, 0.95), (0, -0.95, 0.3)), l=SOTO_SHITA)
    c = P(b, hy=-0.7, hpitch=43, cpitch=23, cyaw=14, hdpitch=-18, ru=-0.8, rf=0.6, lu=-0.06, lf=-0.56)
    s = P(c, hy=-0.67, hpitch=40, hdpitch=-24)
    fm = (
        Fumi(ha, 2.2, 0.3)
        .oku("l", 0.05, p=18).oku("r", 0.06, p=50)
        .fumu("l", 0.07, 0.22, 0.5, y=4, takasa=0.13, keru=30).fumu("r", 0.095, 0.28, -0.42, y=6, takasa=0.09, p=60, keru=70)
    )
    a4 = waza("Attack4", 0.56, 0.22, [
        K(0.0, ha),
        K(0.05, aida(ha, a, 0.5, 0.45, 0.5)),
        K(0.1, a),
        K(0.13, a, cpitch=-17, ru=0.87),
        K(0.17, n),
        K(0.195, aida(n, b, 0.62, 0.55, 0.5)),
        K(0.22, b),
        K(0.26, c),
        K(0.33, s),
        K(0.45, s, hy=s["hy"] + 0.03, hdpitch=-26),
        K(0.56, aida(s, sugu, 0.1, 0.08, 0.06, False, hy=s["hy"] + 0.06)),
    ], fm, (0.15, 0.26), "宇迦（操作）の 4 段目。伏せ火。伸び上がって護符を頭の上へ掲げ、滑り込みながら片膝をついて、前の地面へ叩きつけて貼る。走る火を低い所から見送る")

    # ----- 5 段目 狐の輪（0.57 秒、0.2 で当たる）。跳ね起きて左へひと回りし、両手の札を周りへ撒く -----
    ha = owari(a4)
    a = M(P(
        sugu, hy=-0.52, hz=0.02, hyaw=-22, hpitch=26, cyaw=-34, cpitch=14, hdyaw=16, hdpitch=-10,
        ro=0.5, ru=-0.6, rf=0.3, relb=45, relbz=0.3, lo=0.8, lu=-0.2, lf=-0.2, lelb=50, lelbz=0.8,
    ), r=((0.4, -0.5, 0.76), (-0.6, -0.6, 0.3)), l=SOTO_SHITA)

    def mau(spin, hy, te, hidari, hyaw=0.0, cyaw=0.0, **over):
        return M(P(
            sugu, spin=spin, hy=hy, hyaw=hyaw, hpitch=2, cyaw=cyaw, cpitch=-8, hdpitch=-4,
            ro=te[0], ru=te[1], rf=te[2], relb=65, relbz=0.4, lo=hidari[0], lu=hidari[1], lf=hidari[2], lelb=65, lelbz=0.4, **over,
        ), r=((0.96, 0.15, 0.2), (0.1, -0.6, 0.8)), l=((0.96, 0.15, 0.2), (0.1, -0.6, 0.8)))

    fm = (
        Fumi(ha, 1.4, 0.33)
        .oku("l", 0.05, p=26).oku("r", 0.05, p=62)
        .oku("l", 0.1, f=0.14, u=0.05, p=50).oku("r", 0.1, f=-0.14, u=0.14, p=60)
        .oku("l", 0.18, f=0.04, o=0.0, u=0.2, p=50).oku("r", 0.18, f=-0.1, o=0.04, u=0.42, p=66)
        .oku("l", 0.28, f=0.04, o=0.02, u=0.16, p=40).oku("r", 0.28, f=-0.06, o=0.08, u=0.3, p=50)
        .oku("l", 0.36, f=-0.18, o=0.12, u=0.0, p=26, y=26).oku("r", 0.36, f=0.2, o=0.12, u=0.0, p=0, y=14)
    )
    t = mau(360, y0 - 0.28, (0.86, 0.0, 0.3), (0.9, 0.16, -0.16), hyaw=12, cyaw=16, hdyaw=-8)
    s = P(t, hy=y0 - 0.36, hyaw=18, cyaw=28, ro=0.8, ru=-0.1, rf=0.42, lu=0.22, lf=-0.3)
    a5 = waza("Attack5", 0.57, 0.2, [
        K(0.0, ha),
        K(0.05, a),
        K(0.1, mau(24, y0 - 0.12, (0.72, -0.46, 0.2), (0.86, -0.08, 0.1), hyaw=-6, cyaw=-22)),
        K(0.15, mau(92, y0 + 0.1, (0.88, -0.1, 0.1), (0.9, 0.04, 0.16), cyaw=-14)),
        K(0.2, mau(178, y0 + 0.2, (0.94, 0.14, 0.1), (0.92, 0.12, 0.1), cyaw=-6)),
        K(0.26, mau(268, y0 + 0.12, (0.94, 0.16, 0.14), (0.93, 0.18, 0.0))),
        K(0.31, mau(328, y0 - 0.08, (0.9, 0.08, 0.22), (0.92, 0.18, -0.08), hyaw=6, cyaw=8)),
        K(0.36, t),
        K(0.41, s),
        K(0.48, s, hy=s["hy"] + 0.03, cyaw=25),
        K(0.57, aida(s, P(sugu, spin=360), 0.1, 0.12, 0.08, False, hy=s["hy"] + 0.02)),
    ], fm, (0.1, 0.36), "宇迦（操作）の 5 段目。狐の輪。片膝から跳ね起き、後ろ足を畳んで左へひと回りしながら、広げた両手の札を周りへ撒き、低く広く着く")

    # ----- 6 段目 焔札の大扇（0.85 秒、0.3 で当たる）。片手拝みで右へ巻き、右の上から左の下へ大きく払う。左足 -----
    ha = owari(a5)
    a = M(P(
        sugu, hx=-0.07, hy=y0 - 0.08, hz=-0.12, hyaw=-36, hpitch=-4, cyaw=-44, cpitch=-12, croll=-10, hdyaw=36, hdpitch=0,
        ro=0.7, ru=0.66, rf=-0.14, relb=80, relbz=0.3, lo=-0.36, lu=-0.2, lf=0.54, lelb=40, lelbz=0.0,
    ), r=((0.3, 0.9, -0.3), (0.1, 0.3, 0.95)), l=UE_UCHI)
    b = M(P(
        sugu, hx=0.04, hy=y0 - 0.26, hz=0.2, hyaw=8, hpitch=18, cyaw=16, cpitch=8, croll=4, hdpitch=-12,
        ro=0.04, ru=0.0, rf=0.97, relb=62, relbz=0.0, lo=0.56, lu=-0.4, lf=-0.2, lelb=60, lelbz=0.8,
    ), r=((-0.2, 0.1, 0.97), (-0.3, -0.95, 0.1)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.12, hy=y0 - 0.4, hz=0.26, hyaw=28, hpitch=24, cyaw=52, cpitch=14, croll=12, hdyaw=-30, hdpitch=-12,
        ro=-0.64, ru=-0.5, rf=0.5, relb=55, relbz=0.0, lo=0.66, lu=-0.42, lf=-0.36, lelb=56, lelbz=0.9,
    ), r=((-0.75, -0.4, 0.5), (0, -0.8, -0.6)), l=SOTO_SHITA)
    s = P(c, hy=c["hy"] - 0.03, cyaw=60, hyaw=31, ru=-0.58, rf=0.4)
    d = M(P(
        sugu, hx=0.04, hy=y0 - 0.2, hz=0.14, hyaw=10, hpitch=10, cyaw=20, cpitch=4, hdyaw=-14, hdpitch=-8,
        ro=-0.1, ru=-0.36, rf=0.8, relb=45, relbz=0.0, **hiku_l,
    ), r=((-0.1, 0.4, 0.9), (-0.9, 0.1, -0.1)), l=SOTO_SHITA)
    fm = (
        Fumi(ha, 2.4, 0.4)
        .fumu("r", 0.02, 0.12, -0.2, o=0.05, y=30, takasa=0.13, p=6, keru=24).fumu("l", 0.13, 0.29, 0.54, o=0.06, y=8, takasa=0.26, keru=34)
        .kakato("r", 0.2, 30).fumu("r", 0.25, 0.41, -0.4, y=20, takasa=0.15, p=54, keru=60)
    )
    fm.fumu("r", 0.66, 0.8, -0.2, y=20, takasa=0.13, p=24, keru=58)
    a6 = waza("Attack6", 0.85, 0.3, [
        K(0.0, ha),
        K(0.06, aida(ha, a, 0.5, 0.42, 0.42)),
        K(0.14, a),
        K(0.2, a, hy=a["hy"] - 0.04, cyaw=-51, hyaw=-39, ru=0.7),
        K(0.235, aida(a, b, 0.4, 0.22, 0.12)),
        K(0.27, aida(a, b, 0.82, 0.66, 0.5)),
        K(0.3, b),
        K(0.33, aida(b, c, 0.7, 0.6, 0.55)),
        K(0.365, c),
        K(0.43, s),
        K(0.52, s, hy=s["hy"] + 0.03, cyaw=57),
        K(0.64, s, hy=s["hy"] + 0.02, cyaw=58),
        K(0.76, aida(s, d, 0.6, 0.55, 0.5, False)),
        K(0.85, d),
    ], fm, (0.22, 0.38), "宇迦（操作）の 6 段目。焔札の大扇。左手の片手拝みを残して護符を右の上へ掲げて右へ巻き、左足で深く踏み込んで、右の上から左の膝の外まで扇の形に払い抜く")

    # ----- C1 焔札・押し（0.88 秒、0.36 で当たる）。印を結んで沈み、両の掌を前へ突き出す -----
    a = M(P(
        sugu, hy=y0 - 0.12, hz=-0.04, hyaw=-10, hpitch=8, cyaw=-10, cpitch=8, hdpitch=6,
        ro=-0.36, ru=-0.1, rf=0.54, relb=48, relbz=0.0, lo=-0.36, lu=-0.18, lf=0.5, lelb=48, lelbz=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    # 溜めの姿。両肘を張って右の腰へ引き、護符を真横へ寝かせる（後ろのカメラから、右へ水平に伸びた札で分かる）
    a_ = M(P(
        sugu, hx=-0.06, hy=y0 - 0.3, hz=-0.06, hyaw=-24, hpitch=16, cyaw=-32, cpitch=12, croll=-4, hdyaw=28, hdpitch=-10,
        ro=0.44, ru=-0.36, rf=-0.16, relb=80, relbz=1.2, lo=-0.56, lu=-0.3, lf=0.36, lelb=115, lelbz=0.0,
    ), r=((0.9, 0.05, -0.3), (0.1, 0.1, 0.98)), l=((-0.9, 0.1, -0.1), (0, 0.1, -0.98)))
    te = ((0.15, 0.86, 0.4), (0, -0.4, 0.9))  # 突き出した掌（指は上、掌は前）
    b = M(P(
        sugu, hy=y0 - 0.2, hz=0.18, hyaw=2, hpitch=16, cyaw=2, cpitch=4, hdpitch=-12,
        ro=0.1, ru=0.06, rf=0.93, relb=60, relbz=0.0, lo=0.1, lu=0.0, lf=0.93, lelb=60, lelbz=0.0,
    ), r=te, l=te)
    c = P(b, hy=y0 - 0.26, hz=0.26, hpitch=20, cpitch=8, hdpitch=-16, rf=0.98, lf=0.98)
    s = M(P(
        c, hy=y0 - 0.16, hz=0.2, hpitch=6, cpitch=-10, hdpitch=-8,
        ro=0.44, ru=0.32, rf=0.74, relb=66, lo=0.44, lu=0.24, lf=0.74, lelb=66,
    ), r=((0.3, 0.9, 0.2), (-0.1, -0.2, 0.95)), l=((0.3, 0.9, 0.2), (-0.1, -0.2, 0.95)))
    d = M(P(
        sugu, hyaw=-6, cyaw=-6, hy=y0 - 0.1, hz=0.1, hpitch=4, cpitch=-2, hdpitch=-6,
        ro=0.4, ru=-0.1, rf=0.62, relb=45, relbz=0.1, lo=0.4, lu=-0.56, lf=0.3, lelb=45, lelbz=0.4,
    ), r=((0, 0.9, 0.4), (-0.7, 0, 0.7)), l=MAE_SHITA)
    fm = (
        Fumi(tachi, 3.2, 0.46)
        .fumu("l", 0.02, 0.13, 0.614, y=6, takasa=0.14, keru=44).fumu("r", 0.17, 0.35, 0.54, y=6, takasa=0.17, keru=50)
        .fumu("l", 0.37, 0.55, -0.22, y=10, takasa=0.13, p=34, keru=54).kakato("l", 0.8, 14)
    )
    c1 = waza("ChargeKogeki1", 0.88, 0.36, [
        K(0.0, tachi),
        K(0.05, aida(tachi, a, 0.55, 0.5, 0.45, False)),
        K(0.09, a),
        K(0.13, a, hy=a["hy"] - 0.03),
        K(0.2, aida(a, a_, 0.6, 0.5, 0.5, False, ro=0.36, ru=-0.3, rf=0.4)),
        K(0.265, a_),
        K(0.3, aida(a_, b, 0.42, 0.28, 0.2, False)),
        K(0.33, aida(a_, b, 0.84, 0.7, 0.67, False)),
        K(0.36, b),
        K(0.4, c),
        K(0.48, s),
        K(0.6, s, hy=s["hy"] - 0.03, cpitch=-7),
        K(0.74, aida(s, d, 0.4, 0.4, 0.35)),
        K(0.88, d),
    ], fm, (0.29, 0.42), "宇迦（操作）の C1。焔札・押し。走り込みながら胸の前で印を結び、両肘を張って右の腰へ引き、護符を真横へ寝かせて溜め、右足の踏み込みで両の掌を前へ突き出す。放った勢いで両手が開いて胸が起きる")

    # ----- C2 狐火の昇り（0.8 秒、0.26 で当たる）。左の下に残った護符を、沈んで地面からすくい、まっすぐ振り上げる -----
    ha = owari(a1)
    # 溜めの姿。一番低く沈んで左へ倒れ、護符を左膝の外の地面すれすれへ
    a = M(P(
        sugu, hx=0.1, hy=y0 - 0.48, hz=0.0, hyaw=32, hpitch=26, cyaw=44, cpitch=16, croll=14, hdyaw=-30, hdpitch=-14,
        ro=-0.64, ru=-0.73, rf=0.12, relb=40, relbz=0.0, lo=0.74, lu=-0.36, lf=-0.3, lelb=46, lelbz=0.8,
    ), r=((-0.5, -0.8, 0.2), (-0.1, -0.3, -0.95)), l=SOTO_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.14, hyaw=2, hpitch=6, cyaw=0, cpitch=-4, hdpitch=-10,
        ro=0.04, ru=0.12, rf=0.96, relb=62, relbz=0.0, lo=0.66, lu=-0.36, lf=0.12, lelb=46, lelbz=0.6,
    ), r=((0.1, 0.6, 0.8), (-0.3, 0.76, -0.56)), l=SOTO_SHITA)
    c = M(P(
        sugu, hy=0.16, hz=0.14, hyaw=-10, hpitch=-8, cyaw=-16, cpitch=-18, croll=-4, hdyaw=8, hdpitch=-20,
        ro=0.3, ru=0.94, rf=0.1, relb=82, relbz=0.2, lo=0.1, lu=-0.1, lf=0.8, lelb=45, lelbz=0.0,
    ), r=((0.1, 0.98, -0.1), (-0.6, 0.1, -0.8)), l=((0, 0.7, 0.7), (-1, 0, 0)))
    s = P(c, hy=0.1, cpitch=-23, rf=-0.04, ro=0.38, lu=-0.02)
    d = M(P(
        sugu, hy=y0 - 0.16, hz=0.08, hyaw=-10, hpitch=4, cyaw=-10, cpitch=-4, hdyaw=8, hdpitch=-12,
        ro=0.44, ru=0.62, rf=0.36, relb=70, relbz=0.2, lo=-0.1, lu=-0.14, lf=0.66, lelb=45, lelbz=0.0,
    ), r=((0.1, 0.95, 0.2), (-0.7, 0.1, 0.4)), l=UE_UCHI)
    fm = (
        Fumi(ha, 1.6, 0.36)
        .fumu("r", 0.07, 0.2, 0.4, y=8, takasa=0.13, keru=48).kakato("l", 0.21, 52)
        .oku("r", 0.245, p=26).oku("l", 0.26, u=0.1, p=60)
        .oku("r", 0.3, f=0.24, u=0.16, p=48).oku("l", 0.32, f=-0.04, u=0.24, p=58)
        .oku("r", 0.4, f=0.18, u=0.12, p=36).oku("l", 0.42, f=-0.1, u=0.12, p=42)
        .oku("r", 0.46, f=0.22, u=0.0, p=0).oku("l", 0.48, f=-0.18, u=0.0, p=24, y=16)
    )
    c2 = waza("ChargeKogeki2", 0.8, 0.26, [
        K(0.0, ha),
        K(0.06, aida(ha, a, 0.55, 0.5, 0.5)),
        K(0.13, a),
        K(0.18, a, hy=a["hy"] - 0.05, hpitch=29, cyaw=51, croll=17),
        K(0.205, aida(a, b, 0.42, 0.28, 0.14)),
        K(0.23, aida(a, b, 0.82, 0.68, 0.5)),
        K(0.26, b),
        K(0.295, aida(b, c, 0.75, 0.65, 0.6)),
        K(0.33, c),
        K(0.38, s),
        K(0.47, aida(s, d, 0.85, 0.7, 0.35, hy=y0 - 0.22)),
        K(0.52, d, hy=y0 - 0.28, hpitch=10),
        K(0.62, d),
        K(0.8, d, hy=y0 - 0.12, ru=0.56, rf=0.44),
    ], fm, (0.18, 0.37), "宇迦（操作）の C2。狐火の昇り。左の下へ流した護符を深く沈んで地面からすくい、右足で踏み込んでまっすぐ振り上げ、勢いで跳ねて着地する。左手は片手拝み")

    # ----- C3 追い狐火（1.1 秒。0.22 で打ち上げ、0.36・0.48・0.6 で狐火が跳ねる）。左・右・両手で煽り上げる -----
    ha = owari(a2)
    # 溜めの姿。右へ倒れて護符を右下へ長く引き、左の掌を前へ立てて狙う
    a = M(P(
        sugu, hx=-0.12, hy=y0 - 0.42, hz=-0.06, hyaw=-28, hpitch=18, cyaw=-42, cpitch=12, croll=-14, hdyaw=28, hdpitch=-10,
        ro=0.78, ru=-0.56, rf=-0.2, relb=45, relbz=0.8, lo=0.34, lu=0.2, lf=0.86, lelb=60, lelbz=0.2,
    ), r=((0.6, -0.6, -0.2), (-0.3, -0.3, 0.9)), l=((0.1, 0.9, 0.3), (0, -0.2, 0.97)))
    agaru = ((0.1, 0.9, 0.4), (-0.95, 0.1, 0.1))  # 掌を内へ向けて上げた手
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.14, hyaw=2, hpitch=6, cyaw=4, cpitch=-2, hdpitch=-10,
        ro=0.12, ru=0.14, rf=0.94, relb=62, relbz=0.0, lo=0.42, lu=-0.36, lf=0.6, lelb=52, lelbz=0.3,
    ), r=agaru, l=((0, 0, 1), (-0.95, 0, 0)))

    def aoru(migi, hidari, nobi):
        # 追い打ちの拍。migi・hidari は手の高さ（0 = 腰の前、1 = 頭の上）で、弧に沿って上げ下げする。nobi は体の伸び（0〜1）
        pose = P(
            sugu, hy=y0 - 0.2 + (0.2 - y0) * nobi, hz=0.1, hyaw=9 * (migi - hidari), hpitch=11 - 15 * nobi, cyaw=20 * (migi - hidari),
            cpitch=6 - 22 * nobi, hdpitch=-14 - 4 * nobi,
        )
        saki = {}
        for te, takasa in (("r", migi), ("l", hidari)):
            kaku = math.radians(-24 + 90 * takasa)
            pose.update({te + "o": 0.36, te + "u": 0.92 * math.sin(kaku), te + "f": 0.92 * math.cos(kaku), te + "elb": 62, te + "elbz": 0.15})
            yubi = kaku + math.radians(14)
            saki[te] = ((0.05, math.sin(yubi), math.cos(yubi)), (-0.95, 0.05, 0.05))
        return M(pose, **saki)

    d = M(P(
        sugu, hyaw=-6, cyaw=-4, hy=y0 - 0.06, hpitch=-2, cpitch=-10, hdpitch=-12, hdroll=6,
        ro=0.6, ru=0.6, rf=0.3, relb=74, relbz=0.2, lo=0.6, lu=0.48, lf=0.34, lelb=74, lelbz=0.2,
    ), r=agaru, l=agaru)
    fm = Fumi(ha, 2.0, 0.72).fumu("l", 0.06, 0.19, 0.34, y=8, takasa=0.13, keru=48).kakato("r", 0.2, 40).kakato("l", 0.22, 24)
    # 狐火の拍は、足を着けたまま踵と膝で弾む。進む分は 2 歩で寄せる（両足で跳ねると、足がバタついて見える。#619）
    fm.fumu("r", 0.28, 0.44, 0.2, y=8, takasa=0.1, p=16, keru=40).kakato("l", 0.44, 26)
    fm.fumu("l", 0.5, 0.67, 0.02, y=8, takasa=0.1, p=10, keru=44).kakato("r", 0.6, 30).kakato("r", 0.7, 8)
    c3 = waza("ChargeKogeki3", 1.1, 0.22, [
        K(0.0, ha),
        K(0.05, aida(ha, a, 0.55, 0.5, 0.45)),
        K(0.1, a),
        K(0.14, aida(a, b, 0.5, 0.3, 0.14)),
        K(0.18, aida(a, b, 0.88, 0.7, 0.5)),
        K(0.22, b),
        K(0.26, aoru(0.85, 0.05, 0.6)),
        K(0.31, aoru(0.7, 0.0, 0.15)),
        K(0.36, aoru(0.35, 0.85, 0.7)),
        K(0.42, aoru(0.05, 0.75, 0.1)),
        K(0.48, aoru(0.95, 0.35, 0.85)),
        K(0.54, aoru(0.4, 0.1, 0.0)),
        K(0.6, aoru(1.05, 1.05, 1.15)),
        K(0.68, P(d, hy=y0 - 0.22, hpitch=8)),
        K(0.76, d),
        K(0.94, d, hy=y0 - 0.08, ru=0.64, lu=0.52, hdroll=8),
        K(1.1, aida(d, sugu, 0.15, 0.15, 0.12, False)),
    ], fm, (0.12, 0.28), "宇迦（操作）の C3。追い狐火。護符を右下へ長く引き、左の掌を前へ立てて溜め、右手で掬って打ち上げ、跳ねながら左・右・両手の順に手を煽り上げ、狐火を追い打ちに出す。最後は両手を掲げて胸を張る")

    # ----- C4 九枚札の陣（0.86 秒、0.28 で当たる）。両手を頭の上へ掲げて沈み、跳ねて左右の足もとへ打ち下ろす。その場 -----
    ha = owari(a3)
    # 溜めの姿。足を着けたまま深く沈み、両手を頭の上へ掲げて護符を真ん中へ寄せる（跳ぶのは溜めの後）
    ue = ((-0.32, 0.94, 0.0), (0.0, 0.0, 1.0))
    a = M(P(
        sugu, hy=y0 - 0.44, hz=-0.02, hyaw=-10, hpitch=16, cyaw=-10, cpitch=2, hdyaw=8, hdpitch=8,
        ro=0.04, ru=0.96, rf=0.0, relb=100, relbz=0.2, lo=0.04, lu=0.96, lf=-0.04, lelb=100, lelbz=0.2,
    ), r=ue, l=ue)
    b = M(P(
        sugu, hy=0.22, hpitch=-6, cpitch=-16, hdpitch=-12,
        ro=0.06, ru=0.97, rf=0.1, relb=84, relbz=0.2, lo=0.06, lu=0.97, lf=0.1, lelb=84, lelbz=0.2,
    ), r=((0.15, 0.95, 0.2), (-0.3, -0.1, 0.95)), l=((0.15, 0.95, 0.2), (-0.3, -0.1, 0.95)))
    n = M(P(
        sugu, hy=0.02, hpitch=6, cpitch=2, hdpitch=-8,
        ro=0.86, ru=0.36, rf=0.26, relb=76, relbz=0.25, lo=0.86, lu=0.36, lf=0.26, lelb=76, lelbz=0.25,
    ), r=((0.94, 0.3, 0.1), (0.1, -0.5, 0.86)), l=((0.94, 0.3, 0.1), (0.1, -0.5, 0.86)))
    c = M(P(
        sugu, hy=y0 - 0.44, hz=0.02, hpitch=20, cpitch=12, hdpitch=-14,
        ro=0.66, ru=-0.68, rf=0.16, relb=55, relbz=0.4, lo=0.66, lu=-0.68, lf=0.16, lelb=55, lelbz=0.4,
    ), r=((0.6, -0.7, 0.3), (-0.1, -0.7, -0.6)), l=((0.6, -0.7, 0.3), (-0.1, -0.7, -0.6)))
    s = P(c, hy=y0 - 0.52, hpitch=24, cpitch=14, hdpitch=-22, ru=-0.74, lu=-0.74)
    d = M(P(
        sugu, hy=y0 - 0.2, hyaw=-4, hpitch=6, cyaw=-6, cpitch=-2, hdpitch=-10,
        ro=0.56, ru=-0.3, rf=0.46, relb=45, relbz=0.3, lo=0.6, lu=-0.4, lf=0.3, lelb=45, lelbz=0.4,
    ), r=((0.4, 0.5, 0.76), (-0.6, -0.4, 0.6)), l=SOTO_SHITA)
    fm = (
        Fumi(ha, 0.0, 0.38)
        .oku("l", 0.08, p=16).oku("r", 0.08, p=48).oku("l", 0.11, p=48).oku("r", 0.11, p=58)
        .oku("l", 0.14, f=0.1, o=0.0, u=0.12, p=50, y=4).oku("r", 0.14, f=-0.18, o=0.0, u=0.15, p=58, y=4)
        .oku("l", 0.17, f=0.1, o=0.0, u=0.26, p=48).oku("r", 0.17, f=-0.12, o=0.0, u=0.3, p=56)
        .oku("l", 0.25, f=0.16, o=0.04, u=0.1, p=22).oku("r", 0.25, f=-0.2, o=0.04, u=0.12, p=44)
        .oku("l", 0.28, f=0.18, o=0.04, u=0.0, p=0, y=8).oku("r", 0.28, f=-0.24, o=0.04, u=0.0, p=46, y=8)
    )
    c4 = waza("ChargeKogeki4", 0.86, 0.28, [
        K(0.0, ha),
        K(0.04, aida(ha, a, 0.6, 0.5, 0.5)),
        K(0.08, a),
        K(0.13, aida(a, b, 0.55, 0.5, 0.5)),
        K(0.18, b),
        K(0.205, b, hy=0.2, cpitch=-19, ro=0.42, lo=0.42, ru=0.84, lu=0.84),
        K(0.24, n),
        K(0.28, c),
        K(0.33, s),
        K(0.42, s, hy=s["hy"] + 0.05, hdpitch=-26),
        K(0.58, s, hy=s["hy"] + 0.03, hdpitch=-24),
        K(0.72, aida(s, d, 0.5, 0.45, 0.4)),
        K(0.86, d),
    ], fm, (0.2, 0.34), "宇迦（操作）の C4。九枚札の陣。両手を頭の上へ掲げて深く沈み、護符を立てて溜め、跳ね上がって、着地と一緒に両手の札を左右の足もとへ打ち下ろす")

    # ----- C5 札の乱れ打ち（1.2 秒。0.2・0.37・0.54 で打ち、0.75 で両手で払う） -----
    ha = owari(a4)

    def utsu_te(migi, muki, fuka):
        # 上手で打つ拍。migi は右手か、muki は体の向き（正が左）、fuka は沈む深さ。(引き, 放し) の姿を返す
        te_, hoka = ("r", "l") if migi else ("l", "r")
        sg = 1 if migi else -1

        def ude(p, o, u, f, elb, elbz):
            return {p + "o": o, p + "u": u, p + "f": f, p + "elb": elb, p + "elbz": elbz}

        x = M(P(
            sugu, hy=y0 - 0.16 - fuka, hz=0.04, hyaw=muki - 16 * sg, hpitch=8, cyaw=-30 * sg, cpitch=0, hdyaw=muki * 0.4 + 18 * sg, hdpitch=-8,
            **ude(te_, 0.56, 0.36, 0.06, 70, 0.4), **ude(hoka, 0.3, -0.3, 0.7, 45, 0.1),
        ), **{te_: ((0.1, 0.9, -0.2), (0.1, 0.2, 0.97)), hoka: MAE_SHITA})
        y = M(P(
            sugu, hy=y0 - 0.26 - fuka, hz=0.14, hyaw=muki + 8 * sg, hpitch=16, cyaw=22 * sg, cpitch=8, hdyaw=muki * 0.4 - 8 * sg, hdpitch=-12,
            **ude(te_, -0.04, 0.0, 0.96, 55, 0.0), **ude(hoka, 0.56, -0.44, -0.2, 45, 1.0),
        ), **{te_: MAE_SHITA, hoka: SOTO_SHITA})
        return x, y

    # 当たりは右（Yaw 16）・左・真ん中の順。右へは左手、左へは右手で打つ
    m1, m2 = utsu_te(False, -14, 0.1)
    h1, h2 = utsu_te(True, 14, 0.04)
    k1, k2 = utsu_te(False, 0, 0.0)
    # 溜めの姿。跳ね起きて後ろへ反り、左手を頭の左上へ高く振りかぶる。右の掌は低く前へ（1 打目だけ。2・3 打目は m・h・k のまま）
    k5 = M(P(
        sugu, hx=-0.12, hy=y0 - 0.18, hz=-0.1, hyaw=10, hpitch=-4, hroll=-6, cyaw=16, cpitch=-14, croll=-20, hdyaw=-12, hdpitch=0, hdroll=-14,
        lo=0.72, lu=0.68, lf=0.02, lelb=85, lelbz=0.3, ro=0.1, ru=-0.36, rf=0.86, relb=45, relbz=0.2,
    ), l=((0.45, 0.88, -0.1), (0.1, 0.1, 0.97)), r=MAE_SHITA)
    a = M(P(
        sugu, hx=-0.03, hy=y0 - 0.26, hz=0.0, hyaw=-22, hpitch=16, cyaw=-30, cpitch=12, hdyaw=24, hdpitch=-10,
        ro=0.3, ru=-0.3, rf=0.3, relb=50, relbz=0.8, lo=-0.56, lu=-0.1, lf=0.46, lelb=50, lelbz=0.0,
    ), r=((-0.5, 0.3, 0.8), (-0.6, -0.3, -0.7)), l=KOSA)
    b = M(P(
        sugu, hy=y0 - 0.18, hz=0.18, hyaw=2, hpitch=12, cyaw=2, cpitch=0, hdpitch=-10,
        ro=0.5, ru=0.02, rf=0.8, relb=65, relbz=0.0, lo=0.42, lu=0.06, lf=0.86, lelb=65, lelbz=0.0,
    ), r=HIRAKU, l=HIRAKU)
    c = M(P(
        sugu, hy=y0 - 0.1, hz=0.2, hyaw=10, hpitch=2, cyaw=16, cpitch=-14, croll=4, hdyaw=-8, hdpitch=-10,
        ro=0.92, ru=-0.1, rf=-0.06, relb=62, relbz=0.4, lo=0.84, lu=0.4, lf=-0.1, lelb=76, lelbz=0.4,
    ), r=SOTO_SHITA, l=((0.75, 0.6, 0.0), (0.2, -0.5, 0.85)))
    s = P(c, cpitch=-19, cyaw=20, lu=0.48, lf=-0.18, rf=-0.16)
    d = P(aida(c, sugu, 0.4, 0.4, 0.35, False), hy=y0 - 0.12)
    fm = (
        Fumi(ha, 2.0, 0.8)
        .fumu("r", 0.04, 0.2, 0.36, o=0.04, y=10, takasa=0.12, keru=50).kakato("l", 0.2, 24).kakato("l", 0.3, 40)
        .fumu("l", 0.38, 0.54, 0.34, o=0.04, y=8, takasa=0.12, keru=50).kakato("r", 0.54, 30).kakato("l", 0.6, 0)
        .fumu("r", 0.6, 0.76, -0.1, o=0.04, y=12, takasa=0.1, p=30, keru=52)
    )
    c5 = waza("ChargeKogeki5", 1.2, [0.2, 0.37, 0.54, 0.75], [
        K(0.0, ha),
        K(0.05, aida(ha, k5, 0.55, 0.5, 0.5)),
        K(0.1, k5),
        K(0.135, aida(k5, m2, 0.42, 0.26, 0.16)),
        K(0.165, aida(k5, m2, 0.8, 0.66, 0.54)),
        K(0.2, m2),
        K(0.235, m2, hy=m2["hy"] - 0.03, cyaw=m2["cyaw"] - 6),
        K(0.285, h1),
        K(0.315, aida(h1, h2, 0.42, 0.24, 0.12)),
        K(0.34, aida(h1, h2, 0.8, 0.64, 0.5)),
        K(0.37, h2),
        K(0.405, h2, hy=h2["hy"] - 0.03, cyaw=h2["cyaw"] + 6),
        K(0.45, k1),
        K(0.485, aida(k1, k2, 0.42, 0.24, 0.12)),
        K(0.51, aida(k1, k2, 0.8, 0.64, 0.5)),
        K(0.54, k2),
        K(0.59, aida(k2, a, 0.5, 0.45, 0.45, False)),
        K(0.65, a),
        K(0.69, aida(a, b, 0.42, 0.26, 0.12, False)),
        K(0.72, aida(a, b, 0.82, 0.66, 0.5, False)),
        K(0.75, b),
        K(0.8, c),
        K(0.86, s),
        K(1.0, s, hy=s["hy"] - 0.03, cpitch=-16),
        K(1.2, d),
    ], fm, (0.68, 0.86), "宇迦（操作）の C5。札の乱れ打ち。左手を頭の左上へ振りかぶって溜め、歩きながら左手・右手・左手と上手で札を打ち、最後に両手を交差させて縮み、左足で踏み込んで左右へ大きく払い開く")

    # ----- C6 狐の大火（1.25 秒、0.52 で当たる）。片足で伸び上がって両腕を開き、前の地面へ両手を叩きつける -----
    ha = owari(a5)
    a = M(P(
        sugu, hy=y0 - 0.3, hz=0.0, hpitch=18, cpitch=14, hdpitch=0,
        ro=-0.3, ru=-0.4, rf=0.52, relb=45, relbz=0.0, lo=-0.3, lu=-0.46, lf=0.48, lelb=45, lelbz=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    hiro = ((0.6, 0.78, 0.0), (0, -0.1, 1))
    b = M(P(
        sugu, hy=-0.02, hz=-0.02, hyaw=-8, hpitch=-6, cyaw=-6, cpitch=-18, hdyaw=4, hdpitch=-6,
        ro=0.72, ru=0.64, rf=-0.06, relb=78, relbz=0.3, lo=0.72, lu=0.64, lf=-0.06, lelb=78, lelbz=0.3,
    ), r=hiro, l=hiro)
    b_ = P(b, hy=0.02, cpitch=-23, ru=0.72, lu=0.72, ro=0.62, lo=0.62)
    c = M(P(
        sugu, hy=-0.56, hz=0.26, hpitch=38, cpitch=20, hdpitch=-16,
        ro=0.14, ru=-0.62, rf=0.74, relb=50, relbz=0.0, lo=0.14, lu=-0.62, lf=0.74, lelb=50, lelbz=0.0,
    ), r=((0, -0.1, 1), (0, -1, -0.1)), l=((0, -0.1, 1), (0, -1, -0.1)))
    s = P(c, hy=-0.66, hpitch=43, cpitch=22, hdpitch=-24, ru=-0.72, lu=-0.72, rf=0.68, lf=0.68)
    d = M(P(
        sugu, hyaw=-10, cyaw=-10, hy=y0 - 0.14, hz=0.1, hpitch=4, cpitch=-4, hdyaw=8, hdpitch=-8,
        ro=0.46, ru=0.0, rf=0.62, relb=45, relbz=0.2, lo=0.5, lu=-0.54, lf=0.2, lelb=50, lelbz=0.6,
    ), r=((0, 0.95, 0.2), (-0.6, 0, 0.8)), l=MAE_SHITA)
    fm = (
        Fumi(ha, 1.5, 0.7)
        .fumu("l", 0.03, 0.15, 0.04, o=0.03, y=8, takasa=0.1, keru=48).kakato("r", 0.17, 40)
        .oku("r", 0.24, f=0.16, o=0.02, u=0.4, p=40, y=6).kakato("l", 0.28, 34)
        .oku("r", 0.4, f=0.2, o=0.02, u=0.46, p=36, y=6).kakato("l", 0.42, 44)
        .oku("r", 0.46, f=0.38, o=0.04, u=0.28, p=20).oku("r", 0.51, f=0.52, o=0.05, u=0.0, p=0)
        .fumu("l", 0.56, 0.72, -0.36, o=0.05, y=12, takasa=0.13, p=58, keru=60)
    )
    fm.fumu("l", 0.98, 1.14, -0.18, y=12, takasa=0.13, p=22, keru=60)
    c6 = waza("ChargeKogeki6", 1.25, 0.52, [
        K(0.0, ha),
        K(0.06, aida(ha, a, 0.45, 0.4, 0.35, False)),
        K(0.14, a),
        K(0.2, aida(a, b, 0.6, 0.5, 0.42, False)),
        K(0.27, b),
        K(0.38, b, hy=0.0, cpitch=-20, ru=0.67, lu=0.67),
        K(0.42, b_),
        K(0.455, aida(b_, c, 0.3, 0.24, 0.18)),
        K(0.49, aida(b_, c, 0.74, 0.68, 0.62)),
        K(0.52, c),
        K(0.57, s),
        K(0.68, s, hy=s["hy"] + 0.04, hdpitch=-28),
        K(0.86, s, hy=s["hy"] + 0.02, hdpitch=-27),
        K(1.04, aida(s, d, 0.55, 0.5, 0.45)),
        K(1.25, d),
    ], fm, (0.44, 0.58), "宇迦（操作）の C6。狐の大火。印を結んで沈み、右膝を上げて片足で伸び上がりながら両腕を尾のように開いて溜め、大きく踏み込んで前の地面へ両手を叩きつける")
    # のけぞり（0.8 秒）の中に 5 段目から余裕を持って届くよう、当たりを 0.05 秒早める（0.47 秒。2026-12-27 本人「速くしよか」）
    c6 = hayameru(c6, 0.05)

    # ----- 奥義 九尾の焔（2.2 秒。0.95・1.27 で左右へ薙ぎ、1.63 で両腕を叩きつける） -----
    a = M(P(
        sugu, hy=y0 - 0.12, hpitch=8, cpitch=8, hdpitch=8,
        ro=-0.36, ru=-0.14, rf=0.54, relb=48, relbz=0.0, lo=-0.36, lu=-0.22, lf=0.5, lelb=48, lelbz=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    a_ = P(a, hy=y0 - 0.32, hpitch=14, cpitch=12, hdpitch=14)
    g = M(P(
        sugu, hy=y0 - 0.1, hpitch=2, cpitch=-6, hdpitch=-4,
        ro=0.88, ru=-0.2, rf=0.2, relb=50, relbz=0.5, lo=0.88, lu=-0.2, lf=0.2, lelb=50, lelbz=0.5,
    ), r=((0.9, 0.2, 0.3), (0, -0.3, 0.95)), l=((0.9, 0.2, 0.3), (0, -0.3, 0.95)))
    b = M(P(
        sugu, hy=-0.03, hpitch=-6, cpitch=-18, hdpitch=-12,
        ro=0.6, ru=0.74, rf=0.0, relb=78, relbz=0.3, lo=0.6, lu=0.74, lf=0.0, lelb=78, lelbz=0.3,
    ), r=hiro, l=hiro)

    def nagu(sg, fuka):
        # 横へ薙ぐ拍。sg = 1 は右から左（右腕）、-1 は左から右（左腕）。(引き, 当たり, 抜き) の姿を返す
        te_, hoka = ("r", "l") if sg == 1 else ("l", "r")

        def ude(p, o, u, f, elb, elbz):
            return {p + "o": o, p + "u": u, p + "f": f, p + "elb": elb, p + "elbz": elbz}

        x = M(P(
            sugu, hx=-0.06 * sg, hy=y0 - 0.1, hz=0.0, hyaw=-26 * sg, hpitch=4, cyaw=-42 * sg, cpitch=-6, croll=-8 * sg, hdyaw=30 * sg, hdpitch=-6,
            **ude(te_, 0.84, 0.36, -0.2, 75, 0.5), **ude(hoka, 0.2, -0.1, 0.76, 45, 0.0),
        ), **{te_: ((0.75, 0.5, -0.4), (0.3, 0.2, 0.93)), hoka: MAE_SHITA})
        y = M(P(
            sugu, hy=y0 - 0.2 - fuka, hz=0.12, hyaw=4 * sg, hpitch=14, cyaw=10 * sg, cpitch=6, hdpitch=-8,
            **ude(te_, 0.06, 0.04, 0.97, 62, 0.0), **ude(hoka, 0.66, -0.2, -0.2, 50, 0.8),
        ), **{te_: ((-0.1, 0.05, 1), (-0.9, -0.3, 0)), hoka: SOTO_SHITA})
        z = M(P(
            sugu, hx=0.06 * sg, hy=y0 - 0.26 - fuka, hz=0.14, hyaw=26 * sg, hpitch=14, cyaw=44 * sg, cpitch=6, croll=8 * sg, hdyaw=-24 * sg, hdpitch=-8,
            **ude(te_, -0.66, -0.2, 0.5, 55, 0.0), **ude(hoka, 0.8, 0.2, -0.3, 70, 0.6),
        ), **{te_: ((-0.85, 0.05, 0.5), (-0.1, -0.5, -0.86)), hoka: SOTO_SHITA})
        return x, y, z

    r1, r2, r3 = nagu(1, 0.0)
    l1, l2, l3 = nagu(-1, 0.04)
    e = P(b, hy=0.16, hz=0.06, cpitch=-24, ro=0.4, lo=0.4, ru=0.86, lu=0.86)
    f = M(P(
        sugu, hy=-0.5, hz=0.26, hpitch=36, cpitch=18, hdpitch=-16,
        ro=0.16, ru=-0.56, rf=0.78, relb=50, relbz=0.0, lo=0.16, lu=-0.56, lf=0.78, lelb=50, lelbz=0.0,
    ), r=((0, -0.1, 1), (0, -1, -0.1)), l=((0, -0.1, 1), (0, -1, -0.1)))
    f_ = P(f, hy=-0.6, hpitch=41, cpitch=20, hdpitch=-24, ru=-0.66, lu=-0.66)
    d = M(P(
        sugu, hyaw=-12, cyaw=-12, hy=y0 - 0.06, hz=0.06, hpitch=-2, cpitch=-8, hdyaw=10, hdroll=8, hdpitch=-8,
        ro=0.4, ru=0.2, rf=0.5, relb=50, relbz=0.2, lo=0.8, lu=-0.36, lf=-0.06, lelb=40, lelbz=0.6,
    ), r=((0, 1, 0.1), (-0.6, 0, 0.8)), l=SOTO_SHITA)
    fm = (
        Fumi(tachi, 0.0, 1.7)
        .fumu("r", 0.03, 0.16, -0.04, o=0.03, y=12, takasa=0.1, keru=30)
        .kakato("l", 0.5, 0).kakato("r", 0.5, 0).kakato("l", 0.64, 34).kakato("r", 0.64, 34).kakato("l", 0.76, 30).kakato("r", 0.76, 30)
        .fumu("l", 0.8, 0.94, 0.34, o=0.06, y=8, takasa=0.18, keru=34).kakato("r", 1.02, 34)
        .fumu("r", 1.1, 1.26, 0.36, o=0.06, y=8, takasa=0.18, keru=48).fumu("l", 1.27, 1.36, 0.02, o=0.05, y=8, takasa=0.09, p=20, keru=46)
        .oku("l", 1.4, p=52).oku("r", 1.4, p=40)
        .oku("l", 1.45, f=0.1, u=0.2, p=52).oku("r", 1.45, f=0.26, u=0.1, p=54)
        .oku("l", 1.5, f=0.2, u=0.4, p=44).oku("r", 1.5, f=0.12, u=0.24, p=56)
        .oku("l", 1.59, f=0.48, u=0.1, p=12).oku("r", 1.59, f=-0.1, u=0.1, p=50)
        .oku("l", 1.63, f=0.52, u=0.0, p=0, y=4).oku("r", 1.63, f=-0.2, u=0.0, p=56, y=10)
        .kakato("r", 1.9, 58).fumu("r", 1.92, 2.06, 0.1, y=16, takasa=0.12, p=10, keru=62)
    )
    ougi = waza("Ougi", 2.2, [0.95, 1.27, 1.63], [
        K(0.0, tachi),
        K(0.08, aida(tachi, a, 0.6, 0.5, 0.5, False)),
        K(0.16, a),
        K(0.32, a_),
        K(0.38, a_, hy=a_["hy"] - 0.02),
        K(0.5, g),
        K(0.64, b),
        K(0.74, b, hy=0.0, cpitch=-22, ru=0.78, lu=0.78),
        K(0.82, aida(b, r1, 0.8, 0.75, 0.75)),
        K(0.86, r1),
        K(0.895, aida(r1, r2, 0.42, 0.26, 0.12)),
        K(0.925, aida(r1, r2, 0.82, 0.66, 0.5)),
        K(0.95, r2),
        K(1.0, r3),
        K(1.07, r3, hy=r3["hy"] - 0.02, cyaw=r3["cyaw"] + 6),
        K(1.15, l1),
        K(1.2, aida(l1, l2, 0.4, 0.24, 0.12)),
        K(1.24, aida(l1, l2, 0.82, 0.66, 0.5)),
        K(1.27, l2),
        K(1.32, l3),
        K(1.38, l3, hy=l3["hy"] - 0.04, cyaw=l3["cyaw"] - 4),
        K(1.47, aida(l3, e, 0.8, 0.7, 0.65)),
        K(1.53, e),
        K(1.57, aida(e, f, 0.3, 0.26, 0.2)),
        K(1.6, aida(e, f, 0.74, 0.7, 0.64)),
        K(1.63, f),
        K(1.68, f_),
        K(1.8, f_, hy=f_["hy"] + 0.04, hdpitch=-28),
        K(1.93, aida(f_, d, 0.45, 0.4, 0.35)),
        K(2.06, d),
        K(2.2, d, hy=y0 - 0.1, cpitch=-6),
    ], fm, (0.88, 1.68), "宇迦（操作）の奥義。九尾の焔。印を結んで深く沈み、両腕を下から左右へ開いて頭の上へ掲げ、踏み込みながら右腕で左へ、左腕で右へ薙ぎ、跳び上がって両腕を前へ叩きつける。護符を頬の横へ戻して決める")

    # ----- 返し（ガードカウンター。1.35 秒、1.0 秒で当たる。攻撃の速さで縮まない）。その場で受けて返す -----
    ukeru = M(P(
        sugu, hy=y0 - 0.18, hz=-0.08, hyaw=6, hpitch=8, cyaw=10, cpitch=8, hdyaw=-6, hdpitch=-8,
        ro=0.06, ru=0.16, rf=0.68, relb=70, relbz=0.0, lo=0.04, lu=-0.06, lf=0.56, lelb=66, lelbz=0.0,
    ), r=UE_MAE, l=UE_UCHI)
    shizumu = P(ukeru, hy=y0 - 0.32, hz=-0.12, hpitch=14, cpitch=14, rf=0.5, lf=0.42)
    # 右の腕を真横へ伸ばして札を伏せ、左の手は口もとで狐の印を結ぶ
    fuseru = M(P(
        sugu, hx=-0.04, hy=y0 - 0.32, hz=-0.06, hyaw=-26, hpitch=8, cyaw=-30, cpitch=2, croll=-6, hdyaw=26, hdpitch=-4,
        ro=0.94, ru=-0.14, rf=-0.1, relb=60, relbz=0.5, lo=-0.02, lu=0.2, lf=0.44, lelb=76, lelbz=0.0,
    ), r=((0.98, -0.1, 0.1), (0, -1, 0)), l=UE_UCHI)
    b = M(P(
        sugu, hx=0.0, hy=y0 - 0.1, hz=0.12, hyaw=14, hpitch=4, cyaw=24, cpitch=-6, croll=-4, hdyaw=-8, hdpitch=-6,
        ro=0.62, ru=0.3, rf=0.7, relb=66, relbz=0.1, lo=0.5, lu=-0.24, lf=0.36, lelb=56, lelbz=0.4,
    ), r=((0.5, 0.45, 0.74), (0, 0.86, -0.5)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.03, hy=0.0, hz=0.12, hyaw=20, hpitch=-4, cyaw=20, cpitch=-16, croll=-10, hdyaw=-12, hdpitch=-8,
        ro=0.72, ru=0.68, rf=0.16, relb=78, relbz=0.3, lo=0.84, lu=-0.42, lf=-0.12, lelb=46, lelbz=0.7,
    ), r=((0.62, 0.74, 0.25), (0.1, 0.4, -0.9)), l=SOTO_SHITA)
    c["rtw"] += 360  # b から続けて同じ向きへ返す（反対へ戻すと、振り抜きで手首が裏返る）
    s = P(c, hy=-0.03, cpitch=-20, croll=-12, ru=0.74, rf=0.04)
    # 手首だけをゆっくり伏せる
    fuse = P(s, hy=-0.06, cpitch=-14, ru=0.62, rwf=-58)
    fm = (
        Fumi(tachi, 0.0, 1.0)
        .kakato("l", 0.1, 10).fumu("r", 0.2, 0.36, -0.3, o=0.1, y=30, takasa=0.1, p=6, keru=34).kakato("l", 0.44, 20).kakato("l", 0.8, 26)
        .fumu("l", 0.82, 0.97, 0.28, o=0.04, y=6, takasa=0.16, keru=36).kakato("r", 1.0, 40).kakato("r", 1.06, 52).kakato("r", 1.24, 48)
    )
    kaeshi = waza("GuardCounter", 1.35, 1.0, [
        K(0.0, aida(tachi, ukeru, 0.6, 0.6, 0.6)),
        K(0.05, ukeru),
        K(0.13, shizumu),
        K(0.22, shizumu, hy=y0 - 0.34),
        K(0.34, aida(shizumu, fuseru, 0.6, 0.5, 0.45, False)),
        K(0.45, fuseru),
        K(0.62, fuseru, hy=y0 - 0.37, cyaw=-36),
        K(0.8, fuseru, hy=y0 - 0.39, cyaw=-40, hyaw=-29),
        K(0.88, aida(fuseru, b, 0.34, 0.24, 0.14, False)),
        K(0.94, aida(fuseru, b, 0.76, 0.62, 0.52, False)),
        K(1.0, b),
        K(1.035, aida(b, c, 0.6, 0.55, 0.52)),
        K(1.075, c),
        K(1.14, s),
        K(1.24, fuse),
        K(1.35, aida(fuse, ukeru, 0.45, 0.4, 0.35, False)),
    ], fm, (0.88, 1.1), "宇迦（操作）の返し。裏札・狐の尾。護符を立てて受け、右の腕を真横へ伸ばして札を伏せ、口もとで狐の印を結んで溜める。踏み込みながら腕を下から跳ね上げて掌を返し、手首だけをゆっくり伏せて残す")

    # 溜め（2026-12-27）。構えに早く着いて張りつめ、振りの速さは変えない。秒は Config の発生（Startup）の増えた分で、
    # 上の C1〜C5 のキーの秒は延ばす前の値。C1 は時間を延ばさず、印を早く切り上げて構えで止まる。C3 の owari は、狐火の追い打ちの拍（最後は 0.6 秒）を同じ間隔のまま送るため
    c1 = tameru(c1, 0.0, 0.265, hari=dict(hy=-0.04, cyaw=-6, rf=-0.08))
    c2 = tameru(c2, 0.06, 0.13, hari=dict(hy=-0.03, hpitch=2, cyaw=4, croll=2), owari=0.38)
    c3 = tameru(c3, 0.1, 0.1, hari=dict(hy=-0.05, cyaw=-7, croll=-3, rf=-0.05), owari=0.76)
    c4 = tameru(c4, 0.14, 0.08, tsuku=0.1, hari=dict(hy=-0.07, hpitch=3, cpitch=3), ashi="issho")
    c5 = tameru(c5, 0.12, 0.1, hari=dict(hy=-0.04, cyaw=7, cpitch=-4, lf=-0.12), owari=0.86)
    return [a1, a2, a3, a4, a5, a6, c1, c2, c3, c4, c5, c6, ougi, kaeshi]
