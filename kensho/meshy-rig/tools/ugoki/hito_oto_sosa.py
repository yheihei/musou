"""操作キャラクターの於兎（巻物。#596）の攻撃の動きのキー。hito_clips.py の SOSA が読む。

将の於兎（hito_oto.py。通常 3 段・チャージ・乱舞は確定した型）とは別の表で、立ち（構え）だけを将の構えの始めのキーから読む。
動きの名前は行動と段（Attack1〜6・ChargeKogeki1〜6・Ougi。Ugoki.luau の actionMeiOf）で、秒は Config.luau の
Bukishu.Makimono と Ougi.Timelines.Hyakutoso の、攻撃の速さで割る前の値（長さ = 発生 + 持続 + 復帰）。

- 通常は 1 段目の終わりの姿から次の段を始める。チャージ Cn は通常 n-1 段目の後に出る（C1 だけは立ちから）ので、その段の
  終わりの姿から始める。奥義はどこからでも出るので立ちから
- 前進（Advance）は、サーバーが行動の始めから持続の終わりまで等速で進める。足は aruku が、進んだ分だけ踏み替える
"""

import math

from hito import DEFAULTS, GROUPS, Clip, K, P, tameru
from hito_clips import MAE_SHITA, SOTO_SHITA
from hito_fumikomi import aida, saigo
from hito_oto import KOSHI_KOBUSHI, oto

# 脚の長さ（スタッド）。前進の距離を脚の長さの比に直す
ASHI = 1.76
# 体が画面の上を進む間の、行動の始めからの遅れ（秒）
OKURE = 0.02
LAG = dict(hips=-0.012, chest=-0.006, left=0.02, head=0.015)


def owari(clip):
    """動き clip の最後の姿。ひと回りした分（spin 360 度）は引いて、次の段を 0 度から始める"""
    out = saigo(clip)
    out.update(clip.ashi[-1][1])
    for c in ("lgf", "rgf"):
        out[c] -= clip.susumi(clip.length)
    out["spin"] -= round(out["spin"] / 360) * 360
    return out


class Fumi:
    """足の運び。susumu は前進の距離（スタッド）、made はサーバーが進め終わる秒"""

    def __init__(self, hajime, susumu, made):
        self.su = susumu / ASHI
        self.t0, self.t1 = OKURE, made + OKURE
        full = {**DEFAULTS, **hajime}
        self.keys = {p: [(0.0, {c: full[p + "g" + c] for c in "ofuyp"})] for p in "lr"}

    def b(self, t):
        return self.su * max(0.0, min(1.0, (t - self.t0) / (self.t1 - self.t0)))

    def adv(self):
        return (self.t0, self.t1, self.su) if self.su else None

    def oku(self, ashi, t, **kae):
        """足 ashi の秒 t の値を直に書く（f は体からの前後の値）"""
        mae = dict(self.keys[ashi][-1][1])
        if "f" in kae:
            kae["f"] += self.b(t)
        mae.update(kae)
        self.keys[ashi].append((t, mae))
        return self

    def fumu(self, ashi, ageru, tsuku, f, o=None, y=None, takasa=0.12, p=0.0, keru=42.0):
        """足 ashi を秒 ageru で離して秒 tsuku に、体から前へ f・外へ o の所へ着ける。keru は離す時の踵の上がり、p は着いた時の踵"""
        mae = dict(self.keys[ashi][-1][1])
        if ageru > self.keys[ashi][-1][0] + 1e-6:
            self.keys[ashi].append((ageru, dict(mae, u=0.0, p=max(mae["p"], keru))))
        saki = dict(mae, f=self.b(tsuku) + f, u=0.0, p=p)
        if o is not None:
            saki["o"] = o
        if y is not None:
            saki["y"] = y
        naka = {c: mae[c] + (saki[c] - mae[c]) * 0.55 for c in mae}
        naka["u"], naka["p"] = takasa, (keru + p) * 0.4
        self.keys[ashi] += [((ageru + tsuku) / 2, naka), (tsuku, saki)]
        return self

    def kakato(self, ashi, t, p):
        """着けたまま、秒 t で踵の上がりを p にする"""
        self.keys[ashi].append((t, dict(self.keys[ashi][-1][1], p=p)))
        return self

    def made(self, nagasa):
        """Clip の ashi に渡す並び"""
        times = sorted({round(t, 4) for ks in self.keys.values() for t, _ in ks} | {nagasa})

        def at(ks, t):
            if t >= ks[-1][0]:
                return ks[-1][1]
            for (t0, a), (t1, b) in zip(ks, ks[1:]):
                if t0 <= t <= t1:
                    w = 0.0 if t1 - t0 < 1e-6 else (t - t0) / (t1 - t0)
                    return {c: a[c] + (b[c] - a[c]) * w for c in a}
            return ks[0][1]

        return [(t, {p + "g" + c: v for p in "lr" for c, v in at(self.keys[p], t).items()}) for t in times]


def hiraku(clip, hajime, tsuku, takasa=0.12):
    """溜めに入る間に、始めの姿 hajime の足から、動き clip の始めの足（開いた構え）へ、秒 tsuku までに踏み替えた写しにする。
    tameru の後に使う（足の運びが遅れた分の間に置く。動かすのは当たるまでに踏み込む足だけにして、当たりから先の足を変えない）"""
    full, saki = {**DEFAULTS, **hajime}, clip.ashi[0][1]
    mae = {c: full[c] for c in saki}
    ugoku = [p for p in "lr" if any(abs(mae[f"{p}g{c}"] - saki[f"{p}g{c}"]) > 0.01 for c in "of")]
    ashi = [(0.0, mae)]
    for t, susumi, ageru in ((0.2, 0.06, 0.7), (0.5, 0.5, 1.0), (0.8, 0.94, 0.7)):
        naka = {c: mae[c] + (saki[c] - mae[c]) * susumi for c in saki}
        naka.update({p + "gu": takasa * ageru for p in ugoku})
        ashi.append((tsuku * t, naka))
    clip.ashi = [*ashi, (tsuku, saki)] + [k for k in clip.ashi[1:] if k[0] > tsuku]
    return clip


def oto_sosa(h):
    M = h.mukeru
    kamae = next(c for c in oto(h) if c.name == "Kamae")
    tachi = dict(kamae.keys[0][1])
    y0 = tachi["hy"]
    sugu = P(tachi, hyaw=0, cyaw=0, hdyaw=0, lgf=0, rgf=0, lgy=0, rgy=0, lgo=0, rgo=0)
    ushiro = dict(lo=0.72, lu=-0.42, lf=-0.34, lelb=30, lelbz=0.9)  # 振る間、外・後ろへ流す左腕

    def waza(mei, nagasa, utsu, keys, fumi, furi, memo):
        return Clip(mei, nagasa, keys, utsu=utsu, fps=60, furi=furi, memo=memo, lag=LAG, adv=fumi.adv(), tsunagu=True, ashi=fumi.made(nagasa))

    # ----- 1 段目 巻物払い（0.43 秒、0.15 で当たる）。左の腰から右の上へ。右足で踏み込む -----
    a = M(P(
        sugu, hx=0.04, hy=y0 - 0.14, hz=-0.04, hyaw=22, hpitch=12, cyaw=34, cpitch=8, croll=6, hdyaw=-12, hdpitch=-4,
        ro=-0.7, ru=-0.42, rf=0.44, relb=60, relbz=0.0, lo=0.62, lu=-0.2, lf=0.3, lelb=45, lelbz=0.4,
    ), r=((-0.85, -0.35, -0.3), (0, -0.85, -0.5)), l=SOTO_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.18, hz=0.14, hyaw=-4, hpitch=12, cyaw=-8, cpitch=4, croll=-2, hdpitch=-6,
        ro=0.1, ru=-0.04, rf=0.96, relb=65, relbz=0.0, **ushiro,
    ), r=((0.3, 0.1, 0.94), (-0.94, 0.1, 0.3)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=-0.05, hy=y0 - 0.1, hz=0.16, hyaw=-24, hpitch=4, cyaw=-40, cpitch=-8, croll=-10, hdyaw=16, hdpitch=-8,
        ro=0.86, ru=0.44, rf=0.0, relb=72, relbz=0.4, lo=0.34, lu=-0.4, lf=0.62, lelb=40, lelbz=0.2,
    ), r=((0.75, 0.62, -0.1), (-0.15, 0.2, 0.95)), l=MAE_SHITA)
    s = P(c, hy=c["hy"] - 0.02, cyaw=-48, hyaw=-28, ru=0.5, rf=-0.1)
    fm = Fumi(tachi, 2.0, 0.23).kakato("l", 0.05, 24).fumu("r", 0.02, 0.17, 0.5, y=10, takasa=0.14, keru=30).fumu("l", 0.13, 0.27, -0.34, y=10, takasa=0.08, p=40, keru=52)
    a1 = waza("Attack1", 0.43, 0.15, [
        K(0.0, tachi),
        K(0.03, aida(tachi, a, 0.6, 0.45, 0.35, False)),
        K(0.075, a),
        K(0.1, aida(a, b, 0.4, 0.22, 0.08)),
        K(0.125, aida(a, b, 0.8, 0.62, 0.42)),
        K(0.15, b),
        K(0.18, aida(b, c, 0.75, 0.62, 0.55)),
        K(0.21, c),
        K(0.26, s),
        K(0.34, s, hy=s["hy"] - 0.03, ru=0.52),
        K(0.43, aida(s, sugu, 0.1, 0.12, 0.08, False, hy=s["hy"] - 0.05)),
    ], fm, (0.09, 0.25), "於兎（操作）の 1 段目。巻物払い。体を左へ巻いて巻物を左の腰へ引き付け、右足で跳び込んで、開いた巻物で左の下から右の上へ薙ぐ")

    # ----- 2 段目 返し払い（0.42 秒、0.14 で当たる）。右の上から左の下へ。左足で踏み込む -----
    ha = owari(a1)
    a = M(P(
        ha, hx=-0.06, hy=y0 - 0.06, hz=-0.02, hyaw=-30, hpitch=0, cyaw=-54, cpitch=-10, croll=-12, hdyaw=26, hdpitch=-6,
        ro=0.72, ru=0.68, rf=-0.2, relb=78, relbz=0.4, lo=0.2, lu=-0.1, lf=0.86, lelb=40, lelbz=0.0,
    ), r=((0.5, 0.75, -0.45), (0.1, 0.5, 0.86)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.2, hz=0.14, hyaw=6, hpitch=14, cyaw=14, cpitch=6, croll=4, hdpitch=-6,
        ro=0.06, ru=0.02, rf=0.97, relb=62, relbz=0.0, lo=0.7, lu=0.0, lf=-0.3, lelb=45, lelbz=0.6,
    ), r=((-0.2, -0.1, 0.97), (-0.95, -0.2, -0.2)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.05, hy=y0 - 0.26, hz=0.18, hyaw=28, hpitch=16, cyaw=46, cpitch=10, croll=10, hdyaw=-18, hdpitch=-8,
        ro=-0.76, ru=-0.42, rf=0.36, relb=55, relbz=0.0, lo=0.66, lu=0.28, lf=-0.5, lelb=45, lelbz=0.7,
    ), r=((-0.9, -0.35, 0.05), (0, -0.5, -0.86)), l=SOTO_SHITA)
    s = P(c, hy=c["hy"] - 0.02, cyaw=53, hyaw=32, rf=0.28, ru=-0.47)
    fm = Fumi(ha, 1.8, 0.22).fumu("l", 0.02, 0.17, 0.48, y=10, takasa=0.13, keru=48).fumu("r", 0.13, 0.26, -0.34, y=14, takasa=0.08, p=42, keru=52)
    a2 = waza("Attack2", 0.42, 0.14, [
        K(0.0, ha),
        K(0.03, aida(ha, a, 0.7, 0.6, 0.6, False)),
        K(0.065, a),
        K(0.09, aida(a, b, 0.42, 0.25, 0.1)),
        K(0.115, aida(a, b, 0.8, 0.64, 0.45)),
        K(0.14, b),
        K(0.17, aida(b, c, 0.75, 0.62, 0.55)),
        K(0.2, c),
        K(0.25, s),
        K(0.33, s, hy=s["hy"] + 0.02, ru=-0.45),
        K(0.42, aida(s, sugu, 0.1, 0.12, 0.08, False, hy=s["hy"] + 0.03)),
    ], fm, (0.08, 0.24), "於兎（操作）の 2 段目。返し払い。右の上へ抜けた巻物をさらに担ぎ、左足で踏み込んで右の上から左の下へ薙ぎ戻し、低く巻き込む")

    # ----- 3 段目 両手の繰り出し（0.46 秒、0.16 で当たる）。左の腰へ溜めて前へ突き通す。右足 -----
    ha = owari(a2)
    a = M(P(
        sugu, hx=0.03, hy=y0 - 0.26, hz=-0.08, hyaw=26, hpitch=16, cyaw=30, cpitch=12, hdyaw=-20, hdpitch=-8,
        ro=-0.42, ru=-0.5, rf=0.28, relb=50, relbz=0.2, lo=0.36, lu=-0.46, lf=-0.3, lelb=45, lelbz=3.0,
    ), r=((-0.3, 0.1, 0.94), (-0.3, -0.9, 0)), l=((-0.4, 0.1, 0.9), (0, -1, 0)))
    b = M(P(
        sugu, hy=y0 - 0.22, hz=0.2, hyaw=-10, hpitch=18, cyaw=-8, cpitch=8, hdyaw=4, hdpitch=-14,
        ro=-0.1, ru=0.02, rf=0.98, relb=45, relbz=0.0, lo=0.04, lu=0.0, lf=0.92, lelb=45, lelbz=0.0,
    ), r=((0, 0.05, 1), (-0.5, -0.86, 0)), l=((-0.2, 0.05, 0.98), (-0.5, -0.86, 0)))
    c = P(b, hy=y0 - 0.28, hz=0.26, hyaw=-14, cyaw=-14, hpitch=22, ru=0.1, rf=0.99, lu=0.06)
    s = P(c, hy=y0 - 0.25, hz=0.2, hpitch=17, cpitch=4, ru=0.16, rf=0.9, lu=0.12, lf=0.82)
    fm = Fumi(ha, 2.2, 0.24).fumu("r", 0.03, 0.18, 0.52, y=6, takasa=0.13, keru=48).fumu("l", 0.13, 0.28, -0.36, y=12, takasa=0.07, p=46, keru=54)
    a3 = waza("Attack3", 0.46, 0.16, [
        K(0.0, ha),
        K(0.04, aida(ha, a, 0.6, 0.5, 0.55, False)),
        K(0.085, a),
        K(0.11, aida(a, b, 0.5, 0.35, 0.16, False)),
        K(0.135, aida(a, b, 0.86, 0.72, 0.58, False)),
        K(0.16, b),
        K(0.19, c),
        K(0.25, s),
        K(0.36, s, hy=s["hy"] - 0.02, ru=0.13, lu=0.09),
        K(0.46, aida(s, sugu, 0.08, 0.1, 0.06, False, hy=s["hy"] - 0.03)),
    ], fm, (0.11, 0.22), "於兎（操作）の 3 段目。両手の繰り出し。左の腰へ巻物を溜め、右足で深く踏み込んで両手で前へまっすぐ突き通し、反動で少し引く")

    # ----- 4 段目 兎跳びの叩きつけ（0.52 秒、0.2 で当たる）。両足で跳ねて、頭の上から前の地面へ -----
    ha = owari(a3)
    a = P(ha, hy=y0 - 0.34, hz=0.04, hpitch=24, cpitch=14, ru=-0.28, rf=0.6, lu=-0.3, lf=0.6)
    b = M(P(
        sugu, hy=0.2, hz=0.06, hyaw=-20, hpitch=-6, cyaw=-30, cpitch=-14, hdyaw=10, hdpitch=0,
        ro=0.52, ru=0.8, rf=-0.06, relb=80, relbz=0.3, lo=0.14, lu=0.1, lf=0.9, lelb=40, lelbz=0.0,
    ), r=((0.3, 0.8, -0.5), (0.1, 0.5, 0.86)), l=MAE_SHITA)
    c = M(P(
        sugu, hy=y0 - 0.26, hz=0.2, hyaw=6, hpitch=26, cyaw=18, cpitch=14, hdpitch=-12,
        ro=-0.02, ru=-0.3, rf=0.93, relb=50, relbz=0.0, lo=0.68, lu=0.2, lf=-0.5, lelb=40, lelbz=0.6,
    ), r=((0, -0.5, 0.86), (0, -0.86, -0.5)), l=SOTO_SHITA)
    s = P(c, hy=y0 - 0.44, hpitch=32, cpitch=18, cyaw=26, hdpitch=-18, ru=-0.72, rf=0.66, lu=0.34, lf=-0.6)
    fm = (
        Fumi(ha, 2.5, 0.28)
        .oku("l", 0.05, p=30).oku("r", 0.05, p=30).oku("l", 0.075, p=60).oku("r", 0.075, p=60)
        .oku("l", 0.13, f=0.14, u=0.42, p=50, y=6).oku("r", 0.13, f=-0.1, u=0.4, p=60, y=14)
        .oku("l", 0.18, f=0.4, u=0.12, p=10).oku("r", 0.18, f=-0.02, u=0.14, p=30)
        .oku("l", 0.21, f=0.44, u=0.0, p=0).oku("r", 0.21, f=0.02, u=0.0, p=30)
    )
    fm.fumu("r", 0.26, 0.34, -0.2, takasa=0.05, p=44, keru=50)
    a4 = waza("Attack4", 0.52, 0.2, [
        K(0.0, ha),
        K(0.05, a),
        K(0.09, aida(a, b, 0.62, 0.5, 0.42)),
        K(0.13, b),
        K(0.155, aida(b, c, 0.28, 0.2, 0.16)),
        K(0.18, aida(b, c, 0.76, 0.68, 0.6)),
        K(0.2, c),
        K(0.235, s),
        K(0.3, s, hy=s["hy"] + 0.08, hpitch=28, ru=-0.64),
        K(0.42, s, hy=s["hy"] + 0.05, hpitch=29, ru=-0.66),
        K(0.52, aida(s, sugu, 0.16, 0.12, 0.08, False, hy=s["hy"] + 0.07)),
    ], fm, (0.14, 0.25), "於兎（操作）の 4 段目。兎跳びの叩きつけ。深く縮んで両足で跳ね、巻物を右の頭の上へ担ぎ、着地と一緒に前の地面へ叩きつけて沈む")

    # ----- 5 段目 回し払い（0.53 秒、0.18 で当たる）。低く跳ねて左へひと回りし、周りを薙ぐ -----
    ha = owari(a4)
    a = M(P(
        sugu, hy=y0 - 0.34, hz=0.04, hyaw=-26, hpitch=18, cyaw=-36, cpitch=8, hdyaw=16, hdpitch=-8,
        ro=0.62, ru=-0.62, rf=0.1, relb=45, relbz=0.3, lo=0.82, lu=0.0, lf=0.1, lelb=45, lelbz=0.5,
    ), r=((0.75, -0.55, 0.2), (-0.2, -0.2, 0.95)), l=SOTO_SHITA)

    def mau(spin, hy, te, hidari, hyaw=0.0, cyaw=0.0, **over):
        return M(P(
            sugu, spin=spin, hy=hy, hyaw=hyaw, hpitch=6, cyaw=cyaw, cpitch=-2, hdpitch=-4,
            ro=te[0], ru=te[1], rf=te[2], relb=55, relbz=0.4, lo=hidari[0], lu=hidari[1], lf=hidari[2], lelb=50, lelbz=0.5, **over,
        ), r=((0.96, 0.05, 0.2), (-0.2, 0.0, 0.97)), l=SOTO_SHITA)

    fm = (
        Fumi(ha, 1.5, 0.31)
        .oku("l", 0.05, p=30).oku("r", 0.05, p=46)
        .oku("l", 0.09, f=0.12, u=0.04, p=50).oku("r", 0.09, f=-0.1, u=0.1, p=56)
        .oku("l", 0.16, f=0.06, o=0.0, u=0.16, p=46).oku("r", 0.16, f=-0.12, o=0.06, u=0.24, p=56)
        .oku("l", 0.26, f=0.06, o=0.02, u=0.14, p=30).oku("r", 0.26, f=-0.1, o=0.1, u=0.14, p=40)
        .oku("l", 0.33, f=0.2, o=0.1, u=0.0, p=0, y=16).oku("r", 0.33, f=-0.16, o=0.14, u=0.0, p=20, y=26)
    )
    t = mau(360, y0 - 0.26, (0.6, -0.1, 0.72), (0.76, 0.1, -0.3), hyaw=12, cyaw=22, hdyaw=-10)
    s = P(t, hy=y0 - 0.32, hyaw=20, cyaw=38, ro=0.2, ru=-0.24, rf=0.88)
    a5 = waza("Attack5", 0.53, 0.18, [
        K(0.0, ha),
        K(0.06, a),
        K(0.1, mau(30, y0 - 0.2, (0.8, -0.44, 0.0), (0.68, 0.0, 0.46), hyaw=-6, cyaw=-22)),
        K(0.14, mau(92, y0 - 0.06, (0.92, -0.16, 0.0), (0.72, 0.0, 0.3), cyaw=-14)),
        K(0.18, mau(165, y0 + 0.02, (0.94, 0.06, 0.06), (0.8, 0.16, 0.0), cyaw=-6)),
        K(0.24, mau(262, y0 - 0.02, (0.92, 0.1, 0.16), (0.8, 0.2, -0.1))),
        K(0.29, mau(325, y0 - 0.14, (0.82, 0.02, 0.44), (0.8, 0.16, -0.2), hyaw=6, cyaw=10)),
        K(0.33, t),
        K(0.38, s),
        K(0.45, s, hy=s["hy"] + 0.03, cyaw=34, rf=0.86),
        K(0.53, aida(s, P(sugu, spin=360), 0.1, 0.14, 0.1, False, hy=s["hy"] + 0.02)),
    ], fm, (0.1, 0.34), "於兎（操作）の 5 段目。回し払い。沈んで右へ巻き、低く跳ねて左へひと回りしながら開いた巻物で周りを薙ぎ、広く着いて止まる")

    # ----- 6 段目 転がし大巻（0.83 秒、0.28 で当たる）。担いで振りかぶり、前へ投げ転がす。左足 -----
    ha = owari(a5)
    a = M(P(
        sugu, hx=-0.06, hy=0.0, hz=-0.12, hyaw=-34, hpitch=-8, cyaw=-40, cpitch=-14, croll=-8, hdyaw=26, hdpitch=0,
        ro=0.5, ru=0.82, rf=-0.16, relb=80, relbz=0.3, lo=0.1, lu=0.16, lf=0.92, lelb=40, lelbz=0.0,
    ), r=((0.3, 0.7, -0.65), (0.1, 0.65, 0.75)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.34, hz=0.24, hyaw=10, hpitch=28, cyaw=22, cpitch=14, hdpitch=-14,
        ro=0.0, ru=-0.36, rf=0.92, relb=60, relbz=0.0, lo=0.68, lu=0.1, lf=-0.5, lelb=40, lelbz=0.6,
    ), r=((0, -0.4, 0.92), (-0.4, -0.85, -0.3)), l=SOTO_SHITA)
    c = M(P(
        b, hy=y0 - 0.46, hz=0.3, hyaw=20, hpitch=34, cyaw=40, cpitch=18, hdyaw=-14, hdpitch=-20,
        ro=-0.4, ru=-0.56, rf=0.7, relb=60, lu=0.34, lf=-0.62,
    ), r=((-0.4, -0.3, 0.86), (-0.8, -0.3, -0.5)), l=SOTO_SHITA)
    s = P(c, hy=c["hy"] - 0.02, cyaw=45, ro=-0.48)
    d = M(P(
        sugu, hy=y0 - 0.2, hz=0.16, hyaw=6, hpitch=12, cyaw=14, cpitch=4, hdyaw=-4, hdpitch=-8,
        ro=-0.1, ru=-0.3, rf=0.86, relb=45, relbz=0.0, **ushiro,
    ), r=((0, 0.1, 1), (-1, 0, 0)), l=SOTO_SHITA)
    fm = Fumi(ha, 2.4, 0.38).fumu("r", 0.02, 0.11, -0.2, o=0.04, y=30, takasa=0.13, p=8, keru=24).fumu("l", 0.1, 0.27, 0.56, o=0.02, y=6, takasa=0.3, keru=30).kakato("r", 0.17, 30).fumu("r", 0.23, 0.39, -0.42, y=20, takasa=0.15, p=56, keru=62)
    fm.fumu("r", 0.64, 0.78, -0.2, y=20, takasa=0.13, p=24, keru=60)
    a6 = waza("Attack6", 0.83, 0.28, [
        K(0.0, ha),
        K(0.06, aida(ha, a, 0.55, 0.45, 0.5)),
        K(0.13, a),
        K(0.19, a, hy=0.03, hz=-0.13, cyaw=-47, rf=-0.22),
        K(0.22, aida(a, b, 0.42, 0.24, 0.14)),
        K(0.25, aida(a, b, 0.84, 0.68, 0.54)),
        K(0.28, b),
        K(0.33, c),
        K(0.4, s),
        K(0.5, s, hy=s["hy"] + 0.04, hpitch=32),
        K(0.62, s, hy=s["hy"] + 0.02, hpitch=33),
        K(0.74, aida(s, d, 0.6, 0.55, 0.5, False)),
        K(0.83, d),
    ], fm, (0.2, 0.36), "於兎（操作）の 6 段目。転がし大巻。巻物を右の肩の上へ大きく担いで左膝を上げ、左足で深く踏み込んで、前の地面へ投げ転がす。伸び切った低い姿を残して起きる")

    # ----- C1 開き打ち（0.84 秒、0.32 で当たる）。引き絞って走り込み、両手で開いた紙の面で前を突き飛ばす -----
    a = M(P(
        sugu, hx=-0.04, hy=y0 - 0.24, hz=-0.06, hyaw=-30, hpitch=18, cyaw=-34, cpitch=12, hdyaw=26, hdpitch=-10,
        ro=0.06, ru=-0.5, rf=0.34, relb=50, relbz=0.6, lo=-0.5, lu=-0.38, lf=0.5, lelb=45, lelbz=0.0,
    ), r=((-0.7, 0.3, 0.6), (-0.6, 0, -0.8)), l=((-0.8, 0.1, 0.5), (-0.5, 0, -0.85)))
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.18, hyaw=2, hpitch=14, cyaw=4, cpitch=-2, hdpitch=-12,
        ro=0.4, ru=0.1, rf=0.88, relb=70, relbz=0.0, lo=0.4, lu=0.06, lf=0.88, lelb=70, lelbz=0.0,
    ), r=((0.5, 0.4, 0.76), (-0.76, 0.1, 0.6)), l=((0.5, 0.4, 0.76), (-0.76, 0.1, 0.6)))
    c = M(P(
        sugu, hy=y0 - 0.2, hz=0.24, hyaw=8, hpitch=8, cyaw=10, cpitch=-16, hdpitch=-14,
        ro=0.86, ru=0.24, rf=0.4, relb=70, relbz=0.3, lo=0.86, lu=0.14, lf=0.4, lelb=70, lelbz=0.3,
    ), r=((0.8, 0.55, 0.2), (-0.2, 0.1, 0.97)), l=((0.8, 0.5, 0.2), (-0.2, 0.1, 0.97)))
    s = P(c, hy=c["hy"] + 0.02, cpitch=-20, ro=0.92, rf=0.22, lo=0.92, lf=0.22, ru=0.28)
    d = M(P(
        sugu, hyaw=-6, cyaw=-6, hy=y0 - 0.12, hz=0.1, hpitch=4, cpitch=-2, hdpitch=-6,
        ro=0.4, ru=-0.36, rf=0.6, relb=50, relbz=0.0, lo=0.6, lu=-0.6, lf=0.1, lelb=30, lelbz=0.4,
    ), r=((0.2, 0.6, 0.76), (-0.95, 0, 0.2)), l=SOTO_SHITA)
    fm = (
        Fumi(tachi, 3.5, 0.42)
        .fumu("r", 0.02, 0.13, 0.3, y=8, takasa=0.15, keru=30).fumu("l", 0.12, 0.25, 0.44, y=6, takasa=0.14, keru=50)
        .fumu("r", 0.21, 0.35, 0.56, y=6, takasa=0.16, keru=52).fumu("l", 0.33, 0.47, -0.34, y=12, takasa=0.13, p=44, keru=56)
    )
    fm.fumu("l", 0.68, 0.8, -0.14, y=10, takasa=0.12, p=14, keru=50)
    c1 = waza("ChargeKogeki1", 0.84, 0.32, [
        K(0.0, tachi),
        K(0.05, aida(tachi, a, 0.5, 0.4, 0.4, False)),
        K(0.13, a),
        K(0.22, a, hy=a["hy"] + 0.03, cyaw=-42, hyaw=-34, hz=-0.02),
        K(0.26, aida(a, b, 0.45, 0.28, 0.12, False)),
        K(0.29, aida(a, b, 0.84, 0.68, 0.5, False)),
        K(0.32, b),
        K(0.36, aida(b, c, 0.8, 0.7, 0.65)),
        K(0.4, c),
        K(0.47, s),
        K(0.58, s, hy=s["hy"] - 0.03, cpitch=-17, ru=0.24),
        K(0.7, aida(s, d, 0.35, 0.35, 0.3)),
        K(0.84, d),
    ], fm, (0.25, 0.42), "於兎（操作）の C1。開き打ち。巻物を右の腰へ両手で引き絞って走り込み、右足の踏み込みで一気に左右へ開いて、胸を張った紙の面で前を突き飛ばす")

    # ----- C2 掬い上げ（0.8 秒、0.24 で当たる）。1 段目の右の上から後ろを回して、下から縦に振り上げる -----
    ha = owari(a1)
    a = M(P(
        sugu, hx=-0.04, hy=y0 - 0.42, hz=-0.04, hyaw=-28, hpitch=22, cyaw=-34, cpitch=14, croll=-6, hdyaw=20, hdpitch=-12,
        ro=0.46, ru=-0.66, rf=-0.44, relb=45, relbz=3.0, lo=0.14, lu=-0.2, lf=0.88, lelb=40, lelbz=0.0,
    ), r=((0.2, -0.75, -0.6), (-0.6, -0.4, 0.6)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.2, hz=0.16, hyaw=2, hpitch=6, cyaw=6, cpitch=-4, hdpitch=-10,
        ro=0.06, ru=0.06, rf=0.97, relb=60, relbz=0.0, lo=0.66, lu=-0.3, lf=-0.3, lelb=35, lelbz=0.7,
    ), r=((0, 0.45, 0.9), (-0.3, 0.86, -0.4)), l=SOTO_SHITA)
    c = M(P(
        sugu, hy=0.16, hz=0.16, hyaw=10, hpitch=-8, cyaw=14, cpitch=-18, hdpitch=-20,
        ro=0.34, ru=0.92, rf=0.12, relb=80, relbz=0.2, lo=0.62, lu=-0.6, lf=-0.2, lelb=30, lelbz=0.7,
    ), r=((0.1, 0.98, -0.1), (-0.6, 0.1, -0.8)), l=SOTO_SHITA)
    s = P(c, hy=0.1, cpitch=-23, rf=-0.06, ro=0.42)
    d = M(P(
        sugu, hy=y0 - 0.2, hz=0.1, hyaw=0, hpitch=8, cyaw=2, cpitch=0, hdpitch=-12,
        ro=0.46, ru=0.6, rf=0.4, relb=70, relbz=0.2, **ushiro,
    ), r=((0.2, 0.9, 0.35), (-0.9, 0.2, -0.3)), l=SOTO_SHITA)
    fm = (
        Fumi(ha, 2.0, 0.34)
        .fumu("l", 0.03, 0.17, 0.46, y=8, takasa=0.1, keru=48).kakato("r", 0.2, 46)
        .oku("l", 0.225, p=24).oku("r", 0.24, u=0.06, p=60)
        .oku("l", 0.28, f=0.26, u=0.16, p=48).oku("r", 0.3, f=-0.06, u=0.22, p=56)
        .oku("l", 0.38, f=0.2, u=0.12, p=36).oku("r", 0.4, f=-0.14, u=0.1, p=40)
        .oku("l", 0.44, f=0.24, u=0.0, p=0).oku("r", 0.46, f=-0.2, u=0.0, p=24, y=20)
    )
    c2 = waza("ChargeKogeki2", 0.8, 0.24, [
        K(0.0, ha),
        K(0.05, aida(ha, a, 0.5, 0.45, 0.4)),
        K(0.12, a),
        K(0.165, a, hy=a["hy"] - 0.03, hpitch=25, rf=-0.46),
        K(0.19, aida(a, b, 0.42, 0.28, 0.14)),
        K(0.215, aida(a, b, 0.82, 0.68, 0.52)),
        K(0.24, b),
        K(0.275, aida(b, c, 0.75, 0.65, 0.6)),
        K(0.31, c),
        K(0.36, s),
        K(0.45, aida(s, d, 0.85, 0.7, 0.35, hy=y0 - 0.22)),
        K(0.5, d, hy=y0 - 0.3, hpitch=12),
        K(0.6, d),
        K(0.8, d, hy=y0 - 0.17, ru=0.52, rf=0.5),
    ], fm, (0.17, 0.35), "於兎（操作）の C2。掬い上げ。巻物を後ろの下まで大きく回して深く沈み、左足で踏み込んで縦に振り上げ、勢いのまま跳ねて着地する")

    # ----- C3 掬い上げと兎の追い打ち（1.1 秒。0.2 で打ち上げ、0.34・0.46・0.58 で兎が跳ねる） -----
    ha = owari(a2)
    # 溜めの姿。左の肩を沈めて低く巻き込み、巻物は左の足もとへ引き、空いた左手は肩の高さで左の外へ張る
    a = M(P(
        ha, hx=0.06, hy=y0 - 0.54, hz=-0.02, hyaw=38, hpitch=24, hroll=-6, cyaw=58, cpitch=16, croll=-14, hdyaw=-20, hdpitch=-12, hdroll=-10,
        ro=-0.8, ru=-0.56, rf=-0.04, relb=40, relbz=0.0, lo=0.94, lu=0.24, lf=0.0, lelb=40, lelbz=0.8,
    ), r=((-0.75, -0.6, -0.3), (0.3, -0.5, -0.8)), l=((0.9, 0.4, 0.0), (0.2, -0.9, 0.3)))
    b = M(P(
        sugu, hy=y0 - 0.16, hz=0.14, hyaw=2, hpitch=6, cyaw=0, cpitch=-2, hdpitch=-10,
        ro=0.1, ru=0.16, rf=0.95, relb=65, relbz=0.0, **ushiro,
    ), r=((0.1, 0.5, 0.86), (-0.95, 0.2, 0.1)), l=SOTO_SHITA)
    c = M(P(
        sugu, hy=0.0, hz=0.12, hyaw=-10, hpitch=-6, cyaw=-16, cpitch=-14, hdyaw=8, hdpitch=-18,
        ro=0.42, ru=0.82, rf=0.3, relb=78, relbz=0.2, lo=0.5, lu=-0.5, lf=0.0, lelb=85, lelbz=0.7,
    ), r=((0.2, 0.9, 0.4), (-0.95, 0.2, 0.1)), l=KOSHI_KOBUSHI)

    def haneru(ue, w):
        # 追い打ちの拍。沈んで（ue が偽）巻物を引き、跳ねて（真）上へ突く。w は拍の強さ
        if ue:
            return P(c, hy=0.02 + 0.12 * w, cpitch=-14 - 5 * w, ru=0.84 + 0.05 * w, rf=0.3 - 0.06 * w)
        return M(P(
            c, hy=y0 - 0.18 - 0.05 * w, hpitch=10, cpitch=6, hdpitch=-14,
            ro=0.4, ru=0.18, rf=0.72, relb=50,
        ), r=((0.1, 0.8, 0.6), (-0.98, 0.1, 0.1)), l=KOSHI_KOBUSHI)

    d = M(P(
        sugu, hyaw=-14, cyaw=-12, hy=y0 - 0.06, hpitch=-2, cpitch=-8, hdpitch=-12, hdroll=6,
        ro=0.52, ru=0.7, rf=0.26, relb=78, relbz=0.2, lo=0.46, lu=-0.54, lf=0.0, lelb=85, lelbz=0.7,
    ), r=((0.3, 0.9, 0.2), (-0.9, 0.3, 0)), l=KOSHI_KOBUSHI)
    # 外へ張った左手は、当たりの前に前の段の終わりの所へ戻してから下ろす（当たりから先の形を、溜めの姿で変えない）
    oriru = {ch: v for ch, v in aida(ha, b, 0.92, 0.72, 0.5).items() if ch in GROUPS["left"]}
    hiroi3 = P(ha, rgo=0.24, rgf={**DEFAULTS, **ha}["rgf"] - 0.12, rgy=30)
    fm = Fumi(hiroi3, 2.0, 0.7).oku("r", 0.02, p=48).oku("r", 0.04, u=0.07).fumu("r", 0.04, 0.17, 0.34, o={**DEFAULTS, **ha}["rgo"], y=8, takasa=0.13, keru=48).kakato("l", 0.18, 40).kakato("r", 0.2, 24)
    for i, (t0, t1) in enumerate(((0.28, 0.385), (0.4, 0.505), (0.525, 0.64))):
        for p, f, o in (("l", -0.16, 0.06), ("r", 0.16, 0.06)):
            fm.oku(p, t0, p=44).oku(p, (t0 + t1) / 2, f=f, o=o, u=0.14 + 0.04 * i, p=46).oku(p, t1, f=f, o=o, u=0.0, p=14)
    c3 = waza("ChargeKogeki3", 1.1, 0.2, [
        K(0.0, ha),
        K(0.035, aida(ha, a, 0.65, 0.6, 0.5)),
        K(0.08, a),
        K(0.12, aida(a, b, 0.55, 0.32, 0.14)),
        K(0.16, aida(a, b, 0.92, 0.72, 0.5), **oriru),
        K(0.2, b),
        K(0.245, c, hy=-0.08),
        K(0.29, haneru(False, 0.4)),
        K(0.34, haneru(True, 0.4)),
        K(0.41, haneru(False, 0.7)),
        K(0.46, haneru(True, 0.7)),
        K(0.53, haneru(False, 1.2)),
        K(0.58, haneru(True, 1.2)),
        K(0.66, P(d, hy=y0 - 0.22, hpitch=8)),
        K(0.74, d),
        K(0.92, d, hy=y0 - 0.08, ru=0.72, hdroll=8),
        K(1.1, aida(d, sugu, 0.15, 0.15, 0.12, False)),
    ], fm, (0.12, 0.26), "於兎（操作）の C3。低い左から前へ掬い上げ、巻物を立てて兎のように 3 度跳ねながら上へ突き、兎を追い打ちに出す。最後は巻物を掲げて胸を張る")

    # ----- C4 紙の輪（0.86 秒、0.26 で当たる）。頭の上で回し、体ごとひと回りして周りへ広げる。その場 -----
    ha = owari(a3)
    # 溜めの姿。回る前に右へ巻き、背を伸ばして巻物を頭の右の上へ高く掲げ、左腕を真横へ張る
    a = M(P(
        sugu, spin=0, hx=-0.07, hy=y0 - 0.07, hyaw=-20, hpitch=0, cyaw=-32, cpitch=-8, croll=14, hdyaw=18, hdpitch=-8, hdroll=9,
        ro=0.52, ru=0.8, rf=0.02, relb=88, relbz=0.3, lo=0.98, lu=0.06, lf=0.0, lelb=60, lelbz=0.4,
    ), r=((0.15, 0.98, 0.0), (0.0, 0.0, 1)), l=((1, 0.1, 0), (0, -1, 0)))
    ue = dict(r=((-0.7, 0.7, 0), (0.1, 0.2, 0.97)), l=SOTO_SHITA)
    b = M(P(
        sugu, spin=150, hy=0.02, hpitch=0, cyaw=-10, cpitch=-8, hdpitch=-6,
        ro=0.36, ru=0.9, rf=0.0, relb=82, relbz=0.2, lo=0.7, lu=-0.2, lf=0.3, lelb=50, lelbz=0.3,
    ), **ue)
    c = M(P(
        sugu, spin=268, hy=y0 - 0.02, hpitch=2, cyaw=-4, cpitch=-8, hdpitch=-6,
        ro=0.92, ru=0.24, rf=0.1, relb=70, relbz=0.4, lo=0.86, lu=0.1, lf=0.06, lelb=60, lelbz=0.4,
    ), r=((0.96, 0.25, 0.1), (-0.1, 0.1, 0.98)), l=((0.96, 0.25, 0.1), (-0.1, 0.1, 0.98)))
    s = P(c, spin=360, hy=y0 - 0.32, hyaw=10, hpitch=8, cyaw=16, cpitch=-4, ru=0.02, rf=0.34, lu=-0.06, lf=-0.2)
    d = M(P(
        sugu, spin=360, hy=y0 - 0.22, hyaw=8, hpitch=6, cyaw=14, cpitch=-2, hdpitch=-8,
        ro=0.8, ru=-0.2, rf=0.4, relb=50, relbz=0.3, **ushiro,
    ), r=((0.8, 0.0, 0.6), (-0.5, -0.2, 0.85)), l=SOTO_SHITA)
    fm = (
        Fumi(ha, 0.0, 0.36)
        .oku("l", 0.01, u=0.08, p=30).oku("l", 0.028, f=0.1, o=0.1, u=0.11, p=24, y=16).oku("r", 0.028, p=20)
        .oku("l", 0.046, f=0.06, o=0.18, u=0.07, p=10, y=20).oku("l", 0.055, o=0.19, u=0.0, p=14).oku("r", 0.055, p=30)
        .oku("l", 0.07, p=36).oku("r", 0.07, p=44).oku("l", 0.082, o=0.17, u=0.04, p=44)
        .oku("l", 0.12, f=0.02, o=0.0, u=0.08, p=46, y={**DEFAULTS, **ha}["lgy"]).oku("r", 0.12, f=-0.02, o=0.0, u=0.14, p=50)
        .oku("l", 0.24, f=0.02, o=0.02, u=0.16, p=46).oku("r", 0.24, f=-0.06, o=0.06, u=0.26, p=54)
        .oku("l", 0.33, f=0.14, o=0.03, u=0.06, p=16, y=6).oku("r", 0.33, f=-0.16, o=0.03, u=0.1, p=44, y=6)
        .oku("l", 0.36, f=0.18, o=0.025, u=0.0, p=0, y=4).oku("r", 0.36, f=-0.22, o=0.03, u=0.0, p=34, y=8)
    )
    c4 = waza("ChargeKogeki4", 0.86, 0.26, [
        K(0.0, ha),
        K(0.025, aida(ha, a, 0.6, 0.6, 0.5)),
        K(0.055, a),
        K(0.15, b),
        K(0.2, b, spin=212, hy=0.05, ro=0.44, ru=0.86),
        K(0.26, c, spin=282),
        K(0.34, s, spin=352, hy=y0 - 0.24),
        K(0.38, s),
        K(0.46, s, hy=y0 - 0.26, cyaw=22, ru=-0.02),
        K(0.62, s, hy=y0 - 0.28, cyaw=20, ru=-0.04),
        K(0.86, d),
    ], fm, (0.08, 0.4), "於兎（操作）の C4。紙の輪。巻物を頭の上へ掲げて跳ね、体ごと左へひと回りしながら紙の輪を周りへ振り広げ、左足を前に右足を後ろへ引いた細い前後開きで着地する")

    # ----- C5 転がし連撃（1.2 秒。0.2・0.38・0.56 で転がし、0.75 で薙ぐ） -----
    ha = owari(a4)

    def nage(migi, muki, fuka):
        # 下手で転がす拍。migi は右手か、muki は体の向き（正が左）、fuka は沈む深さ。(引き, 放し) の姿を返す
        te, hoka = ("r", "l") if migi else ("l", "r")
        sg = 1 if migi else -1
        ushiro_te, mae_te = ((0.3, -0.5, -0.8), (-0.8, -0.1, -0.3)), ((0, 0.0, 1), (-0.95, 0.2, 0))

        def ude(mae, usi, o):
            return {
                mae + "o": o, mae + "u": -0.34, mae + "f": 0.92, mae + "elb": 60, mae + "elbz": 0.1,
                usi + "o": 0.56, usi + "u": -0.5, usi + "f": -0.46, usi + "elb": 45, usi + "elbz": 3.0,
            }

        x = M(P(sugu, hy=y0 - 0.24 - fuka, hz=0.06, hyaw=muki - 20 * sg, hpitch=18, cyaw=-28 * sg, cpitch=8, hdyaw=muki * 0.5 + 6 * sg, hdpitch=-12, **ude(hoka, te, 0.1)), **{te: ushiro_te, hoka: mae_te})
        y = M(P(sugu, hy=y0 - 0.36 - fuka, hz=0.16, hyaw=muki + 10 * sg, hpitch=26, cyaw=24 * sg, cpitch=12, hdyaw=muki * 0.5, hdpitch=-16, **ude(te, hoka, -0.04)), **{te: mae_te, hoka: ushiro_te})
        return x, y

    # 前の段で左手が後ろへ残っているので、左手から転がす
    m1, m2 = nage(False, -14, 0.0)
    # 1 投目の前の溜めの姿。深く沈んで左の肩を落とし、投げる左手を左の腰の後ろの低い所へ引き、巻物は右の外へ開いて釣り合いを取る
    m0 = M(P(
        m1, hy=y0 - 0.58, hz=0.0, hyaw=16, hpitch=28, hroll=-8, cyaw=34, cpitch=14, croll=-16, hdyaw=-6, hdpitch=-12, hdroll=-8,
        ro=0.92, ru=0.14, rf=0.24, relb=70, relbz=0.3, lo=0.72, lu=-0.56, lf=-0.34, lelb=50, lelbz=2.0,
    ), r=((0.98, 0.15, 0.1), (0.1, -0.1, 0.98)), l=((0.5, -0.7, -0.4), (-0.7, -0.4, -0.3)))
    h1, h2 = nage(True, 14, 0.02)
    k1, k2 = nage(False, 0, 0.06)
    a = M(P(
        sugu, hx=-0.05, hy=y0 - 0.2, hz=0.0, hyaw=-30, hpitch=12, cyaw=-44, cpitch=2, croll=-10, hdyaw=26, hdpitch=-8,
        ro=0.8, ru=0.34, rf=-0.3, relb=75, relbz=0.6, lo=0.24, lu=-0.1, lf=0.8, lelb=50, lelbz=0.0,
    ), r=((0.75, 0.3, -0.6), (0.3, 0.3, 0.9)), l=MAE_SHITA)
    b = M(P(
        sugu, hy=y0 - 0.2, hz=0.16, hyaw=6, hpitch=12, cyaw=12, cpitch=4, hdpitch=-8,
        ro=0.14, ru=0.04, rf=0.95, relb=65, relbz=0.0, lo=0.7, lu=0.0, lf=-0.3, lelb=60, lelbz=0.6,
    ), r=((-0.1, 0.0, 1), (-0.97, -0.1, -0.1)), l=SOTO_SHITA)
    c = M(P(
        sugu, hx=0.05, hy=y0 - 0.18, hz=0.18, hyaw=28, hpitch=6, cyaw=46, cpitch=-6, croll=8, hdyaw=-22, hdpitch=-10,
        ro=-0.62, ru=0.3, rf=0.6, relb=70, relbz=0.0, lo=0.78, lu=0.2, lf=-0.4, lelb=60, lelbz=0.7,
    ), r=((-0.8, 0.45, 0.4), (-0.4, -0.2, -0.9)), l=SOTO_SHITA)
    s = P(c, cyaw=53, ru=0.36, ro=-0.68, cpitch=-9)
    d = P(aida(c, sugu, 0.4, 0.4, 0.35, False), hy=y0 - 0.12)
    hiroi5 = P(ha, rgo=0.26, rgf={**DEFAULTS, **ha}["rgf"] - 0.14, rgy=30)
    fm = (
        Fumi(hiroi5, 2.0, 0.8).oku("r", 0.05, p=46).oku("r", 0.07, u=0.06)
        .fumu("r", 0.07, 0.18, 0.3, o=0.04, y=10, takasa=0.1, keru=46).fumu("l", 0.24, 0.37, 0.32, o=0.04, y=10, takasa=0.1, keru=46)
        .fumu("r", 0.42, 0.55, 0.26, o=0.04, y=14, takasa=0.1, keru=46).fumu("l", 0.6, 0.74, 0.42, o=0.04, y=8, takasa=0.14, keru=48)
        .fumu("r", 0.74, 0.86, -0.32, o=0.04, y=18, takasa=0.06, p=38, keru=52)
    )
    c5 = waza("ChargeKogeki5", 1.2, [0.2, 0.38, 0.56, 0.75], [
        K(0.0, ha),
        K(0.03, aida(ha, m0, 0.65, 0.6, 0.5)),
        K(0.07, m0),
        K(0.12, aida(m0, m2, 0.42, 0.24, 0.12)),
        K(0.16, aida(m1, m2, 0.8, 0.64, 0.52)),
        K(0.2, m2),
        K(0.24, m2, hy=m2["hy"] - 0.04, cyaw=m2["cyaw"] - 6),
        K(0.29, h1),
        K(0.32, aida(h1, h2, 0.42, 0.24, 0.12)),
        K(0.35, aida(h1, h2, 0.8, 0.64, 0.52)),
        K(0.38, h2),
        K(0.42, h2, hy=h2["hy"] - 0.04, cyaw=h2["cyaw"] + 6),
        K(0.47, k1),
        K(0.5, aida(k1, k2, 0.42, 0.24, 0.12)),
        K(0.53, aida(k1, k2, 0.8, 0.64, 0.52)),
        K(0.56, k2),
        K(0.6, aida(k2, a, 0.55, 0.5, 0.5)),
        K(0.655, a),
        K(0.69, aida(a, b, 0.4, 0.24, 0.1)),
        K(0.72, aida(a, b, 0.82, 0.66, 0.48)),
        K(0.75, b),
        K(0.8, c),
        K(0.86, s),
        K(1.0, s, hy=s["hy"] - 0.03, ru=0.32),
        K(1.2, d),
    ], fm, (0.68, 0.86), "於兎（操作）の C5。転がし連撃。走りながら左手・右手・左手と下手で巻物を転がし、最後に右の後ろへ振りかぶって左の上へ大きく薙ぎ払う")

    # ----- C6 口寄せ・跳ね兎（1.23 秒、0.5 で当たる）。両の掌を地面へ打ち付けて呼び、跳ね起きて前へ押し出す -----
    ha = owari(a5)
    a = M(P(
        sugu, hy=y0 + 0.08, hpitch=-4, cpitch=-10, hdpitch=0, hz=0.02,
        ro=0.44, ru=0.76, rf=0.34, relb=78, relbz=0.1, lo=0.44, lu=0.76, lf=0.34, lelb=78, lelbz=0.1,
    ), r=((0.1, 0.9, 0.4), (-0.3, -0.4, 0.86)), l=((0.1, 0.9, 0.4), (-0.3, -0.4, 0.86)))
    b = M(P(
        sugu, hy=-0.68, hz=0.06, hpitch=40, cpitch=20, hdpitch=-14,
        ro=0.12, ru=-0.8, rf=0.54, relb=60, relbz=0.0, lo=0.12, lu=-0.8, lf=0.54, lelb=60, lelbz=0.0,
    ), r=MAE_SHITA, l=MAE_SHITA)
    e = P(b, hy=-0.74, hpitch=43, hdpitch=-24)
    c = M(P(
        sugu, hy=y0 - 0.14, hz=0.2, hyaw=-4, hpitch=12, cyaw=-6, cpitch=2, hdpitch=-12,
        ro=0.16, ru=0.12, rf=0.95, relb=60, relbz=0.0, lo=0.16, lu=0.08, lf=0.95, lelb=60, lelbz=0.0,
    ), r=((0.0, 0.7, 0.7), (0, -0.6, 0.8)), l=((0.0, 0.7, 0.7), (0, -0.6, 0.8)))
    s = P(c, hy=y0 - 0.26, hz=0.12, hpitch=4, cpitch=-10, hdpitch=-8, ro=0.4, ru=0.3, rf=0.78, lo=0.4, lu=0.26, lf=0.78)
    d = M(P(
        sugu, hyaw=-10, cyaw=-8, hy=y0 - 0.1, hz=0.06, hpitch=2, cpitch=-6, hdpitch=-10,
        ro=0.16, ru=-0.02, rf=0.93, relb=55, relbz=0.0, lo=0.46, lu=-0.54, lf=0.0, lelb=85, lelbz=0.7,
    ), r=((0, 0.2, 0.98), (-1, 0, 0)), l=KOSHI_KOBUSHI)
    fm = (
        Fumi(ha, 1.5, 0.68)
        .oku("l", 0.06, p=40).oku("r", 0.06, p=40)
        .oku("l", 0.12, f=0.2, o=0.03, u=0.12, p=24, y=2).oku("r", 0.12, f=-0.06, o=0.03, u=0.1, p=50, y=2)
        .oku("l", 0.17, f=0.28, o=0.02, u=0.0, p=10).oku("r", 0.17, f=-0.05, o=0.02, u=0.0, p=56)
        .fumu("r", 0.36, 0.49, 0.42, o=0.04, y=8, takasa=0.14, keru=56).fumu("l", 0.5, 0.66, -0.2, o=0.06, y=16, takasa=0.07, p=30, keru=58)
    )
    c6 = waza("ChargeKogeki6", 1.23, 0.5, [
        K(0.0, ha),
        K(0.09, a),
        K(0.14, aida(a, b, 0.5, 0.45, 0.4)),
        K(0.18, b),
        K(0.22, e),
        K(0.3, e, hy=-0.71, hdpitch=-28),
        K(0.38, e, hy=-0.76, hpitch=45, hdpitch=-26),
        K(0.42, aida(e, c, 0.4, 0.28, 0.2, False)),
        K(0.46, aida(e, c, 0.8, 0.66, 0.5, False)),
        K(0.5, c),
        K(0.54, c, hy=c["hy"] - 0.04, hz=0.26, hpitch=16, rf=0.98, lf=0.98),
        K(0.62, s),
        K(0.8, s, hy=s["hy"] + 0.02, cpitch=-7),
        K(1.0, d, hy=y0 - 0.14),
        K(1.23, d),
    ], fm, (0.08, 0.2), "於兎（操作）の C6。口寄せ・跳ね兎。両手を振り上げて両の掌を足もとの陣へ打ち付け、左膝を前に立てて右膝を落としたまま大兎を見上げて溜め、跳ね起きて両手を前へ押し出す。着地の揺れに仰け反り、前を指して決める")

    # ----- 奥義 口寄せ・百兎走（2 秒。0.6 で走り出し、1.5 で大兎が落ちる） -----
    a = M(P(
        sugu, hy=y0 - 0.2, hpitch=14, cpitch=10, hdpitch=4,
        ro=-0.3, ru=-0.3, rf=0.62, relb=45, relbz=0.0, lo=-0.3, lu=-0.3, lf=0.62, lelb=45, lelbz=0.0,
    ), r=((-0.8, 0.4, 0.4), (0, 0.4, -0.9)), l=((-0.8, 0.4, 0.4), (0, 0.4, -0.9)))
    b = M(P(
        sugu, hy=0.4, hpitch=-10, cpitch=-18, hdpitch=-8,
        ro=0.62, ru=0.74, rf=0.0, relb=80, relbz=0.2, lo=0.62, lu=0.74, lf=0.0, lelb=80, lelbz=0.2,
    ), r=((0.6, 0.8, 0), (0, 0, 1)), l=((0.6, 0.8, 0), (0, 0, 1)))
    c = M(P(
        sugu, hy=0.0, hz=0.04, hpitch=20, cpitch=8, hdpitch=0,
        ro=0.22, ru=0.12, rf=0.9, relb=60, relbz=0.0, lo=0.22, lu=0.12, lf=0.9, lelb=60, lelbz=0.0,
    ), r=MAE_SHITA, l=MAE_SHITA)
    e = M(P(
        sugu, hy=-0.78, hz=0.02, hpitch=42, cpitch=22, hdpitch=-16,
        ro=0.12, ru=-0.84, rf=0.48, relb=60, relbz=0.0, lo=0.12, lu=-0.84, lf=0.48, lelb=60, lelbz=0.0,
    ), r=MAE_SHITA, l=MAE_SHITA)
    g = M(P(
        sugu, hyaw=-10, cyaw=-18, hy=0.24, hpitch=-6, cpitch=-12, hdpitch=-12,
        ro=0.46, ru=0.82, rf=0.08, relb=80, relbz=0.2, lo=0.5, lu=-0.52, lf=-0.06, lelb=85, lelbz=0.8,
    ), r=((0.3, 0.95, 0.1), (-0.9, 0.3, 0)), l=KOSHI_KOBUSHI)
    d = P(g, hyaw=-14, cyaw=-10, hy=y0 - 0.12, hpitch=0, cpitch=-8, hdpitch=-10, hdroll=6)
    fm = Fumi(tachi, 0.0, 1.6)
    # (足, 跳ぶ間の前後, しゃがみの前後, しゃがみの踵の上がり)
    for p, f, fk, pk in (("l", 0.08, 0.24, 10), ("r", -0.06, -0.2, 56)):
        (
            fm.oku(p, 0.17, p=20).oku(p, 0.22, u=0.02, p=58).oku(p, 0.29, f=f * 0.5, u=0.26, p=60)
            .oku(p, 0.38, f=f, o=0.04, u=0.5, p=50).oku(p, 0.52, f=fk * 0.8, o=0.03, u=0.2, p=36, y=2)
            .oku(p, 0.59, f=fk, o=0.02, u=0.0, p=pk).oku(p, 1.22, f=fk, u=0.0, p=pk + 4)
            .oku(p, 1.27, p=66).oku(p, 1.36, f=f * 1.4, o=0.06, u=0.34, p=46, y=10).oku(p, 1.47, f=f * 1.8, o=0.06, u=0.0, p=6, y=14)
        )
    ougi = waza("Ougi", 2.0, [0.6, 0.8, 1.0, 1.2, 1.5], [
        K(0.0, tachi),
        K(0.1, aida(tachi, a, 0.7, 0.6, 0.55, False)),
        K(0.17, a),
        K(0.22, aida(a, b, 0.3, 0.2, 0.15, False)),
        K(0.29, aida(a, b, 0.75, 0.65, 0.6, False)),
        K(0.38, b),
        K(0.46, b, hy=0.34, cpitch=-21),
        K(0.53, c),
        K(0.6, e),
        K(0.66, e, hy=-0.86, hdpitch=-20, hpitch=45),
        K(0.76, e, hy=-0.74, hdpitch=-30, hpitch=38, cpitch=17),
        K(0.84, e, hy=-0.84, hdpitch=-22, hpitch=44),
        K(0.96, e, hy=-0.74, hdpitch=-30, hpitch=38, cpitch=17, hdyaw=8),
        K(1.04, e, hy=-0.84, hdpitch=-22, hpitch=44, hdyaw=4),
        K(1.18, e, hy=-0.87, hdpitch=-24, hpitch=46),
        K(1.28, aida(e, g, 0.5, 0.4, 0.35)),
        K(1.36, g),
        K(1.48, d, hy=y0 - 0.26, hpitch=6),
        K(1.6, d),
        K(1.8, d, hy=y0 - 0.06, hdroll=8, ru=0.86, cpitch=-13),
        K(2.0, d, hy=y0 - 0.16, cpitch=-5),
    ], fm, (0.18, 0.6), "於兎（操作）の奥義。口寄せ・百兎走。胸の前で巻物を取って高く跳ねながら頭の上へ引き開き、両の掌を足もとの陣へ叩きつける。左膝を前に立てて右膝を落とした姿で群れを見送り、跳ね起きて巻物を高く掲げて決める")

    # ----- 返し（ガードカウンター。1.35 秒、1.0 秒で当たる。攻撃の速さで縮まない）。その場で受けて返す -----
    # 巻物を横一文字に張る両手。どの姿でも同じ手首の角度にする（姿ごとに向きから解くと、頭の上から腰へ引く間に手首が裏返る）
    YOKO = dict(rtw=-90, rwf=-75, rws=0, ltw=-90, lwf=-75, lws=0)
    ukeru = P(
        sugu, hy=y0 - 0.2, hz=-0.08, hpitch=8, cpitch=8, hdpitch=-8,
        ro=0.36, ru=0.12, rf=0.6, relb=88, relbz=0.0, lo=0.36, lu=0.12, lf=0.6, lelb=88, lelbz=0.0, **YOKO,
    )
    shizumu = P(ukeru, hy=y0 - 0.34, hz=-0.12, hpitch=14, cpitch=14, hdpitch=-14, rf=0.42, lf=0.42, ru=0.04, lu=0.04)
    kagamu = P(
        sugu, hy=y0 - 0.44, hz=-0.04, hpitch=20, cpitch=2, hdpitch=-14,
        ro=0.34, ru=0.92, rf=0.12, relb=88, relbz=0.0, lo=0.34, lu=0.92, lf=0.12, lelb=88, lelbz=0.0, **YOKO,
    )
    haneru = P(kagamu, hy=0.2, hz=0.04, hpitch=-6, cpitch=-16, hdpitch=-8, ru=0.97, lu=0.97, rf=-0.04, lf=-0.04)
    orosu = P(
        sugu, hy=y0 - 0.02, hz=0.08, hyaw=-6, hpitch=6, cyaw=-4, cpitch=-6, hdyaw=6, hdpitch=-12,
        ro=0.44, ru=0.36, rf=0.6, relb=90, relbz=0.0, lo=0.44, lu=0.36, lf=0.6, lelb=90, lelbz=0.0, **YOKO,
    )
    hiku = P(
        sugu, hy=y0 - 0.36, hz=0.08, hyaw=-14, hpitch=14, cyaw=-8, cpitch=-10, hdyaw=14, hdpitch=-14,
        ro=0.52, ru=-0.5, rf=0.36, relb=92, relbz=0.9, lo=0.52, lu=-0.5, lf=0.36, lelb=92, lelbz=0.9, **YOKO,
    )
    soru = P(hiku, hy=y0 - 0.16, hz=0.1, hpitch=0, cyaw=-12, cpitch=-22, hdpitch=-4, ro=0.58, lo=0.58, ru=-0.46, lu=-0.46, rf=0.2, lf=0.2)
    fm = Fumi(tachi, 0.0, 1.0)
    fm.fumu("l", 0.02, 0.12, 0.12, o=0.08, y=12, takasa=0.05, keru=24).fumu("r", 0.16, 0.3, -0.1, o=0.1, y=22, takasa=0.08, keru=34)
    for p, f in (("l", 0.1), ("r", -0.08)):
        (
            fm.kakato(p, 0.36, 26).kakato(p, 0.78, 34).oku(p, 0.83, u=0.03, p=56).oku(p, 0.88, f=f, o=0.1, u=0.24, p=58)
            .oku(p, 0.94, f=f * 2, o=0.14, u=0.2, p=30).oku(p, 1.0, f=f * 3, o=0.18, u=0.0, p=0, y=22).kakato(p, 1.35, 0)
        )
    kaeshi = waza("GuardCounter", 1.35, 1.0, [
        K(0.0, aida(tachi, ukeru, 0.6, 0.6, 0.6)),
        K(0.05, ukeru),
        K(0.13, shizumu),
        K(0.22, shizumu, hy=y0 - 0.36),
        K(0.34, aida(shizumu, kagamu, 0.6, 0.55, 0.5)),
        K(0.46, kagamu),
        K(0.62, kagamu, hy=y0 - 0.48, cpitch=5),
        K(0.78, kagamu, hy=y0 - 0.5, cpitch=6),
        K(0.83, aida(kagamu, haneru, 0.55, 0.5, 0.5)),
        K(0.88, haneru),
        K(0.905, haneru, hy=0.17),
        K(0.95, orosu),
        K(1.0, hiku),
        K(1.04, hiku, hy=y0 - 0.46, hpitch=18),
        K(1.12, soru),
        K(1.22, soru, hy=y0 - 0.18, cpitch=-24),
        K(1.35, aida(soru, ukeru, 0.5, 0.45, 0.4, False)),
    ], fm, (0.9, 1.06), "於兎（操作）の返し。兎跳ね返し。巻物を横一文字に張って受け、頭の上へ掲げて兎のように深く縮み、ひと跳ねして両足で踏み締めながら巻物を腰まで一気に引き下ろす。胸を張って残す")

    # 溜め（2026-12-27）。構えに早く着いて張りつめ、振りの速さは変えない。秒は Config の発生（Startup）の増えた分
    c1 = tameru(c1, 0.04, 0.13)
    c2 = tameru(c2, 0.1, 0.12, hari=dict(hy=-0.04, cyaw=-6))
    c3 = hiraku(tameru(c3, 0.14, 0.08, tsuku=0.12, hari=dict(hy=-0.04, cyaw=6, croll=-3), owari=0.76), owari(a2), 0.11)
    c4 = tameru(c4, 0.18, 0.055, tsuku=0.15, hari=dict(hyaw=-4, cyaw=-8, cpitch=-4, croll=3, hy=-0.02), ashi="issho")
    c5 = hiraku(tameru(c5, 0.14, 0.07, tsuku=0.12, hari=dict(hy=-0.04, cyaw=6, croll=-3, lf=-0.06)), owari(a4), 0.11)
    return [a1, a2, a3, a4, a5, a6, c1, c2, c3, c4, c5, c6, ougi, kaeshi]
