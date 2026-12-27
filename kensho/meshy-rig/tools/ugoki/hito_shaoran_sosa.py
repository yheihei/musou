"""操作キャラクターのシャオラン（太極拳。#601）の攻撃とガード・返し・のけぞりの動きのキー。hito_clips.py の SOSA が読む。

動きの名前は行動と段（Attack1〜6・ChargeKogeki1〜6・Ougi。Ugoki.luau の actionMeiOf）で、秒は Config.luau の
Bukishu.Taikyoku と Ougi.Timelines.RiriKuchiyose の、攻撃の速さで割る前の値（長さ = 発生 + 持続 + 復帰）。

つなぎ方・前進の扱いは於兎（hito_oto_sosa.py。#596）と同じ。所作は円でつなぐ: 溜めはゆっくり沈み、出る時だけ速い。突きは腰 →
胸 → 掌の順に遅らせ、出し切った後も掌で押し続けて止めない。武器は無いので、右手・左手の向きは (指の向き, 掌の向く向き)
"""

import math

from hito import Clip, K, P, hayameru, tameru
from hito_fumikomi import aida
from hito_oto_sosa import ASHI as OTO_ASHI
from hito_oto_sosa import LAG, Fumi, owari
from hito_shaoran import OSAE, TATE, UKE, shaoran
from hito_yose import YoseFumi
from rig import add, length, qaxis, qmul, qrot, sub
from solve import Curve

# 脚の長さ（スタッド）
ASHI = 1.98

# 掌の向き（指の向き, 掌の向く向き）
OSU = ((0.05, 0.86, 0.5), (0, -0.5, 0.86))  # 指を立てて掌を真っすぐ前へ
SUKUU = ((-0.2, 0.2, 0.96), (0, 0.98, -0.2))  # 掌を上へ向けてすくう
AGERU = ((-0.2, 0.8, 0.5), (0, 0.5, -0.86))  # 振り上げた手（掌は後ろの上）
HIRAKU = ((0.7, 0.6, 0.3), (0.3, -0.3, 0.9))  # 横へ開いた手
IN = ((-0.1, 0.98, 0.1), (-1, 0, 0))  # 印。指を立てて掌を合わせる


class AshiFumi(YoseFumi):
    """休息の足の幅が於兎と同じなので、内へは少ししか寄せない"""

    uchi, muki_uchi = 0.03, 5.0

    def __init__(self, hajime, susumu, made):
        super().__init__(hajime, susumu * OTO_ASHI / ASHI, made)

    def harau(self, ashi, t, **kae):
        """足で払う・踏み替えて回る間の足。寄せずに、書いた値のまま置く"""
        Fumi.oku(self, ashi, t, **kae)
        self.keys[ashi][-1][1]["yose"] = True
        return self


def keru(h, karada, fm, t0, t1, michi, tsuku, ashi="r"):
    """脚 ashi を高く振る間の足を、股関節から見た向き・高さ・伸びで書く。足の前後左右で書くと、振る途中で脚が縮むか届かなくなる。
    karada は足のキーの無い体の動き、t0 は離す秒、t1 は着ける秒、michi は間の (秒, 向き（正面 0・脚の外 90・内 -90）, 高さの角度, 伸び
    （脚の長さの比）, つま先の外向き, 踵)、tsuku は着ける足の値（f・o・y・p）。離す所と着ける所は、地面の足の位置から逆に解く。
    体を回す（spin）動きでも、向きと足の値は、回る前の体の正面から見て書く"""
    rig, cur = h.rig, karada.curves()
    side, hoko = ("Right", -1.0) if ashi == "r" else ("Left", 1.0)
    ne_ashi, ne_yubi = rig.rest_pos[side + "Foot"], rig.rest_pos[side + "ToeBase"]

    def mata(t):
        return h.pose(karada.channels_at(cur, t))[1][side + "UpLeg"]

    def kubi(y, p):
        """親指の付け根から足首まで"""
        return qrot(qmul(qaxis((0, 1, 0), hoko * y), qaxis((1, 0, 0), p)), sub(ne_ashi, ne_yubi))

    def jimen(t, f, o, y, p, saki):
        """地面の足を (秒, 向き, 高さの角度, 伸び, つま先, 踵) に直す。saki は続く向き（近い側の角度を選ぶ）"""
        x, u, z = sub(add(add(ne_yubi, (hoko * o * h.leg, 0.0, f * h.leg)), kubi(y, p)), mata(t))
        muki = math.degrees(math.atan2(hoko * x, z))
        muki += 360 * round((saki - muki) / 360)
        return (t, muki, math.degrees(math.atan2(u, math.hypot(x, z))), length((x, u, z)) / h.leg, y, p)

    ima = fm.keys[ashi][-1][1]
    ten = [jimen(t0, ima["f"] - fm.b(t0), ima["o"], ima["y"], ima["p"], michi[0][1]), *michi, jimen(t1, saki=michi[-1][1], **tsuku)]
    sen = [Curve([(k[0], k[i]) for k in ten]) for i in range(1, 6)]
    koma = [i / 60 for i in range(math.ceil(t0 * 60 + 0.01), math.ceil(t1 * 60 - 0.01))]
    for t in koma:
        muki, taka, nobi, y, p = (c.at(t) for c in sen)
        m, k, n = math.radians(muki), math.radians(taka), nobi * h.leg
        saki = add(mata(t), (hoko * math.sin(m) * math.cos(k) * n, math.sin(k) * n, math.cos(m) * math.cos(k) * n))
        x, u, z = sub(sub(saki, kubi(y, p)), ne_yubi)
        fm.harau(ashi, t, f=z / h.leg, o=hoko * x / h.leg, u=max(u / h.leg, 0.05), y=y, p=p)  # 着く前に地面へ潜らせない
    fm.harau(ashi, t1, u=0.0, **tsuku)


def mawaru_ashi(h, karada, fm, nagasa):
    """回る前の体の正面から見て書いた足 fm を、体の回転（spin）に合わせて 1 コマごとに書き直す。回る体の値で書くと、軸足が地面に残らない"""
    cur, moto = karada.curves(), fm.made(nagasa)
    sen = {c: Curve([(t, v[c]) for t, v in moto]) for c in moto[0][1]}
    ne = h.rig.rest_pos
    jiku = (ne["Hips"][0], 0.0, ne["Hips"][2])
    out = []
    for i in range(math.ceil(nagasa * 60) + 1):
        t = min(i / 60, nagasa)
        spin, susumi = karada.channels_at(cur, t)["spin"], karada.susumi(t)
        v = {c: s.at(t) for c, s in sen.items()}
        for pre, side, hoko in (("lg", "Left", 1.0), ("rg", "Right", -1.0)):
            yubi = sub(ne[side + "ToeBase"], jiku)
            basho = add(yubi, (hoko * v[pre + "o"] * h.leg, 0.0, (v[pre + "f"] - susumi) * h.leg))
            x, _, z = sub(qrot(qaxis((0, 1, 0), -spin), basho), yubi)
            v[pre + "o"], v[pre + "f"], v[pre + "y"] = hoko * x / h.leg, z / h.leg + susumi, v[pre + "y"] - hoko * spin
        out.append((t, v))
    return out


def shaoran_sosa(h):
    M = h.mukeru
    tachi = dict(shaoran(h)[0].keys[0][1])
    y0 = tachi["hy"]
    sugu = P(
        tachi, hx=0, hz=0, hyaw=0, hroll=0, hpitch=0, cyaw=0, cpitch=0, croll=0, hdyaw=0, hdpitch=-4, hdroll=0,
        lgf=0, rgf=0, lgy=0, rgy=0, lgo=0, rgo=0, lgp=0, rgp=0,
    )
    hidari_koshi = dict(lo=0.36, lu=-0.46, lf=0.12, lelb=62, lelbz=0.9)  # 腰に引いた左の掌
    hidari_ushiro = dict(lo=0.68, lu=-0.26, lf=-0.3, lelb=60, lelbz=0.8)  # 後ろの外へ張った左の掌（後ろのカメラから見える）
    migi_ushiro = dict(ro=0.68, ru=-0.26, rf=-0.3, relb=60, relbz=0.8)
    migi_koshi = dict(ro=0.36, ru=-0.46, rf=0.12, relb=62, relbz=0.9)

    def waza(mei, nagasa, utsu, keys, fumi, furi, memo):
        return Clip(mei, nagasa, keys, utsu=utsu, fps=60, furi=furi, memo=memo, lag=LAG, adv=fumi.adv(), tsunagu=True, ashi=fumi.made(nagasa))

    # ----- 1 段目 右の掌（0.43 秒、0.15 で当たる）。一歩踏み込んで、右の掌で前を押す -----
    a = M(P(
        sugu, hx=-0.04, hy=y0 - 0.12, hz=-0.08, hyaw=-26, hpitch=4, cyaw=-38, cpitch=0, croll=-4, hdyaw=30,
        ro=0.42, ru=-0.16, rf=0.06, relb=66, relbz=1.0, lo=0.06, lu=0.04, lf=0.86, lelb=44, lelbz=0.0,
    ), r=((0.0, 0.8, 0.6), (-0.1, -0.6, 0.8)), l=TATE)
    b = M(P(
        sugu, hy=y0 - 0.22, hz=0.2, hyaw=10, hpitch=10, cyaw=16, cpitch=3, croll=2, hdyaw=-8, hdpitch=-8,
        ro=0.1, ru=0.12, rf=0.95, relb=50, relbz=0.0, **{**hidari_ushiro, "lu": -0.12, "lf": 0.26},
    ), r=OSU, l=OSAE)
    c = P(b, hy=y0 - 0.26, hz=0.27, hyaw=20, cyaw=30, hdyaw=-18, hpitch=12, ru=0.16, rf=0.97, lu=-0.2, lf=0.0)
    s = P(c, hz=0.24, cyaw=27, ru=0.19, rf=0.93, lu=-0.24, lf=-0.24)
    fm = AshiFumi(tachi, 2.4, 0.23).fumu("r", 0.02, 0.16, 0.52, y=6, takasa=0.13, keru=36).fumu("l", 0.13, 0.3, -0.3, y=20, takasa=0.09, p=36, keru=52)
    a1 = waza("Attack1", 0.43, 0.15, [
        K(0.0, tachi),
        K(0.03, aida(tachi, a, 0.55, 0.45, 0.4, False)),
        K(0.075, a),
        K(0.1, aida(a, b, 0.46, 0.34, 0.26, False)),
        K(0.125, aida(a, b, 0.85, 0.72, 0.62, False)),
        K(0.15, b),
        K(0.19, c),
        K(0.26, s),
        K(0.35, s, hy=s["hy"] + 0.03, ru=0.15, rf=0.9, lu=-0.34, lf=-0.06),
        K(0.43, aida(s, sugu, 0.12, 0.14, 0.1, False, hy=s["hy"] + 0.03, lo=0.5, lu=-0.44, lf=0.2)),
    ], fm, (0.09, 0.22), "シャオランの 1 段目。右の掌。右の掌を脇へ引き、右足で一歩踏み込んで、腰の回りで掌を真っすぐ前へ押し出す")

    # ----- 2 段目 左の回し蹴り（0.43 秒、0.15 で当たる）。右足を継いで、上体を立てたまま左脚を左の外から右の上へ振り抜く -----
    ha = owari(a1)
    a = M(P(
        sugu, hx=0.02, hy=y0 - 0.32, hz=0.04, hyaw=30, hpitch=8, cyaw=26, cpitch=4, croll=-4, hdyaw=-30, hdpitch=-8,
        lo=0.8, lu=-0.06, lf=-0.2, lelb=10, lelbz=1.2, ro=0.02, ru=0.06, rf=0.82, relb=50, relbz=0.0,
    ), l=HIRAKU, r=TATE)
    b = M(P(
        sugu, hx=-0.08, hy=y0 - 0.02, hz=0.04, hyaw=-26, hpitch=-6, hroll=12, cyaw=14, cpitch=-6, croll=8, hdyaw=-8, hdpitch=-4, hdroll=8,
        lo=0.74, lu=-0.46, lf=-0.3, lelb=10, lelbz=1.2, ro=0.06, ru=0.16, rf=0.66, relb=60, relbz=0.1,
    ), l=OSAE, r=TATE)
    c = P(b, hx=0.1, hy=y0 + 0.02, hyaw=-104, hroll=22, hpitch=-20, cyaw=20, cpitch=-12, croll=14, hdyaw=-34, hdroll=16, lo=0.84, lu=-0.3, lf=0.0, ro=-0.06, ru=0.14, rf=0.64)
    s = M(P(
        sugu, hx=0.0, hy=y0 - 0.3, hz=0.1, hyaw=-84, hpitch=6, cyaw=-6, cpitch=4, croll=-2, hdyaw=-16, hdpitch=-8,
        lo=0.42, lu=-0.24, lf=0.6, lelb=54, lelbz=0.3, ro=0.62, ru=-0.12, rf=0.34, relb=56, relbz=0.6,
    ), l=OSAE, r=OSAE)
    keys = [
        K(0.0, ha),
        K(0.03, aida(ha, a, 0.66, 0.6, 0.56, False)),
        K(0.06, a),
        K(0.09, aida(a, b, 0.42, 0.3, 0.34)),
        K(0.12, aida(a, b, 0.82, 0.7, 0.72)),
        K(0.15, b),
        K(0.185, aida(b, c, 0.68, 0.56, 0.52)),
        K(0.215, c),
        K(0.25, c, hyaw=-108),
        K(0.29, aida(c, s, 0.5, 0.46, 0.44)),
        K(0.33, s),
        K(0.37, s, hy=y0 - 0.34),
        K(0.43, s, hy=y0 - 0.33, hyaw=-86),
    ]
    fm = (
        AshiFumi(ha, 1.8, 0.23)
        .harau("r", 0.015, p=24).harau("r", 0.055, f=0.32, o=0.0, u=0.12, p=14, y=18).harau("r", 0.095, f=0.44, u=0.0, p=4, y=30)
        .kakato("l", 0.02, 40).kakato("l", 0.04, 48)
    )
    ima = fm.keys["r"][-1][1]
    fm.keys["r"] += [(0.15, dict(ima, p=20, y=46)), (0.23, dict(ima, p=30, y=78)), (0.3, dict(ima, p=28, y=74)), (0.36, dict(ima, p=30, y=64))]
    keru(h, Clip("Attack2", 0.43, keys, lag=LAG, adv=fm.adv()), fm, 0.04, 0.335, [
        # 秒, 向き（正面 0・左 90・右 -90）, 高さの角度, 伸び, つま先の外向き, 踵。左はリーリーの下を通し、右へ抜けるほど高くする
        (0.083, 126, -36, 0.84, 60, 38),
        (0.112, 100, -14, 0.96, 56, 28),
        (0.15, 70, 12, 0.985, 32, 24),
        (0.172, 26, 30, 0.985, -14, 24),
        (0.188, -20, 40, 0.985, -60, 24),
        (0.207, -64, 43, 0.985, -104, 24),
        (0.23, -84, 39, 0.985, -124, 24),
        (0.253, -90, 26, 0.975, -134, 22),
        (0.28, -80, -4, 0.88, -138, 16),
        (0.308, -46, -38, 0.79, -120, 10),
    ], dict(f=0.32, o=-0.16, y=-82, p=6), ashi="l")
    a2 = waza("Attack2", 0.43, 0.15, keys, fm, (0.08, 0.26), "シャオランの 2 段目。左の回し蹴り。右足を継いで踏み込み、上体を立てたまま、伸ばし切った左脚を左の外の低い所から右の上まで振り抜き、左足を右の前へ着いて右へ巻いたまま残る")

    # ----- 3 段目 右の後ろ回し蹴り（0.47 秒、0.17 で当たる）。左足を軸に、右回りで背中から回り、右の踵を左の外から右まで頭の高さで払う -----
    ha = owari(a2)

    def mawari(spin, hyaw, kubi, **over):
        """回る間の姿。上体は蹴る脚と反対（体の左）へ倒し、頭は右肩ごしに先へ回す。kubi は腰より先へ回す頭の角度"""
        return M(P(
            sugu, spin=spin, hyaw=hyaw, hdyaw=hyaw - kubi, **{**dict(
                hx=0.06, hz=0.02, cpitch=-4, hdpitch=-2,
                ro=0.7, ru=-0.42, rf=0.2, relb=14, relbz=1.0, lo=0.8, lu=0.3, lf=0.2, lelb=60, lelbz=0.3,
            ), **over},
        ), r=OSAE, l=HIRAKU)

    maku = mawari(-105, -40, 40, hx=0.0, hy=y0 - 0.3, hpitch=10, hroll=-6, cyaw=-22, cpitch=6, croll=-6, ro=0.3, ru=-0.3, rf=0.6, lo=0.3, lu=-0.1, lf=0.74)
    b = mawari(-206, -20, 62, hy=y0 - 0.03, hpitch=-6, hroll=-28, cyaw=-22, croll=-24, hdroll=-20)
    c = mawari(-318, -10, 24, hy=y0 + 0.02, hpitch=-8, hroll=-28, cyaw=2, croll=-24, hdroll=-18, ro=0.76, ru=-0.36, rf=-0.2, lo=0.86, lu=0.2, lf=0.24)
    s = M(P(
        sugu, spin=-360, hx=0.0, hy=y0 - 0.38, hz=0.04, hyaw=-14, hpitch=12, cyaw=-10, cpitch=4, croll=-2, hdyaw=6, hdpitch=-10,
        ro=0.72, ru=-0.26, rf=-0.24, relb=56, relbz=0.8, lo=0.4, lu=-0.02, lf=0.7, lelb=52, lelbz=0.2,
    ), r=OSAE, l=TATE)
    keys = [
        K(0.0, ha),
        K(0.05, aida(ha, maku, 0.46, 0.5, 0.52, False)),
        K(0.09, maku),
        K(0.13, aida(maku, b, 0.58, 0.5, 0.5)),
        K(0.17, b),
        K(0.21, aida(b, c, 0.44, 0.44, 0.46)),
        K(0.255, c),
        K(0.305, aida(c, s, 0.6, 0.42, 0.4)),
        K(0.36, s),
        K(0.4, s, hy=y0 - 0.42),
        K(0.47, s, hy=y0 - 0.38, hyaw=-16),
    ]
    fm = (
        AshiFumi(ha, 2.0, 0.25)
        .harau("l", 0.02, p=26).harau("l", 0.06, f=0.4, o=-0.02, u=0.08, p=20, y=-92).harau("l", 0.095, f=0.5, u=0.0, p=14, y=-136)
        .kakato("r", 0.02, 44).harau("r", 0.05, p=52, y=78)
    )
    ima = fm.keys["l"][-1][1]
    fm.keys["l"] += [(0.17, dict(ima, p=22, y=-206)), (0.255, dict(ima, p=30, y=-306)), (0.33, dict(ima, p=28, y=-340)), (0.4, dict(ima, p=26, y=-338))]
    karada = Clip("Attack3", 0.47, keys, lag=LAG, adv=fm.adv())
    keru(h, karada, fm, 0.05, 0.36, [
        # 秒, 向き（正面 0・右 90・真後ろ 180・左 270・正面 360・右 450）, 高さの角度, 伸び, つま先の外向き, 踵。踵が先に走る
        (0.09, 212, -30, 0.7, 140, 40),
        (0.12, 246, -4, 0.8, 178, 26),
        (0.147, 272, 14, 0.94, 205, 10),
        (0.17, 294, 28, 0.985, 228, 4),
        (0.197, 330, 40, 0.985, 264, 4),
        (0.217, 366, 43, 0.985, 300, 4),
        (0.24, 414, 40, 0.985, 348, 4),
        (0.262, 442, 32, 0.985, 378, 6),
        (0.29, 456, 10, 0.95, 394, 10),
        (0.32, 452, -28, 0.86, 390, 12),
    ], dict(f=0.06, o=0.18, y=374, p=8))
    fm.kakato("r", 0.39, 0)
    a3 = Clip(
        "Attack3", 0.47, keys, utsu=0.17, fps=60, furi=(0.09, 0.28), lag=LAG, adv=fm.adv(), tsunagu=True, ashi=mawaru_ashi(h, karada, fm, 0.47),
        memo="シャオランの 3 段目。右の後ろ回し蹴り。前へ継いだ左足を軸に、右回りで敵へ背中を向け、上体を大きく倒しながら、伸ばし切った右脚の踵を左の外から右まで頭の高さで払い、ひと回りして右足を横へ着く",
    )

    # ----- 4 段目 靠（0.52 秒、0.18 で当たる）。右足で深く踏み込み、右の肩から体ごと当たる。体は真横まで開くが、顔は敵へ向けたまま -----
    ha = owari(a3)
    a = M(P(
        sugu, hx=-0.02, hy=y0 - 0.34, hz=-0.14, hyaw=-24, hpitch=16, cyaw=-26, cpitch=10, croll=-4, hdyaw=0, hdpitch=-12,
        ro=0.3, ru=-0.5, rf=0.36, relb=56, relbz=0.8, lo=0.12, lu=0.02, lf=0.7, lelb=52, lelbz=0.1,
    ), r=OSAE, l=TATE)
    b = M(P(
        sugu, hx=0.0, hy=y0 - 0.4, hz=0.3, hyaw=42, hpitch=10, hroll=-6, cyaw=44, cpitch=4, croll=-14, hdyaw=0, hdpitch=-6,
        ro=0.16, ru=-0.78, rf=0.28, relb=34, relbz=0.3, lo=-0.2, lu=0.06, lf=0.46, lelb=62, lelbz=0.0,
    ), r=((-0.1, -0.8, 0.5), (-0.9, 0, -0.2)), l=((-0.4, 0.85, 0.2), (0.0, -0.2, 0.95)))
    c = P(b, hy=y0 - 0.46, hz=0.28, hyaw=50, cyaw=52, croll=-18)
    s = P(c, hy=y0 - 0.42, hz=0.1, croll=-12)
    fm = (
        AshiFumi(ha, 3.4, 0.28)
        .fumu("r", 0.03, 0.18, 0.7, y=2, takasa=0.18, keru=46)
        .fumu("l", 0.12, 0.31, -0.36, y=26, takasa=0.12, p=42, keru=54)
    )
    a4 = waza("Attack4", 0.52, 0.18, [
        K(0.0, ha),
        K(0.045, aida(ha, a, 0.6, 0.52, 0.5)),
        K(0.09, a),
        K(0.12, aida(a, b, 0.42, 0.3, 0.26)),
        K(0.15, aida(a, b, 0.82, 0.72, 0.66)),
        K(0.18, b),
        K(0.22, c),
        K(0.3, s),
        K(0.4, s, hy=y0 - 0.37, hz=0.06),
        K(0.52, aida(s, sugu, 0.4, 0.36, 0.34, False, hy=y0 - 0.26)),
    ], fm, (0.1, 0.26), "シャオランの 4 段目。靠。低く縮めた体を、右足の深い踏み込みと一緒に開き、右の肩と背で前へ体ごと当たる")

    # ----- 5 段目 大円（0.55 秒、0.19 で当たる）。両手で大きな玉を抱え、左へひと回りして周りを払う -----
    ha = owari(a4)

    def mau(spin, hy, migi, hidari, **over):
        """回る間の姿。右手は上、左手は下で、大きな玉を抱える"""
        return M(P(
            sugu, spin=spin, hy=hy, hpitch=6, cpitch=2, hdpitch=-5,
            ro=migi[0], ru=migi[1], rf=migi[2], relb=70, relbz=0.2, lo=hidari[0], lu=hidari[1], lf=hidari[2], lelb=54, lelbz=0.3, **over,
        ), r=((0.0, 0.5, 0.86), (-0.2, -0.8, 0.5)), l=((-0.2, 0.0, 0.98), (-0.2, 0.96, 0.1)))

    a = mau(-12, y0 - 0.4, (0.34, 0.02, 0.6), (0.2, -0.5, 0.56), hyaw=-8, cyaw=-22, hdyaw=16)
    t = mau(360, y0 - 0.14, (0.78, 0.36, 0.42), (0.74, -0.2, 0.42), hyaw=8, cyaw=16, hdyaw=-10, croll=4)
    s = P(t, hy=y0 - 0.2, cyaw=22, ru=0.28, lu=-0.24, rf=0.46)
    fm = (
        AshiFumi(ha, 1.4, 0.32)
        .oku("l", 0.03, p=30).oku("r", 0.05, p=16)
        .harau("l", 0.1, f=0.04, o=0.0, u=0.06, p=40).harau("r", 0.09, f=-0.06, o=0.06, u=0.06, p=36)
        .harau("l", 0.19, f=0.06, o=0.0, u=0.12, p=44).harau("r", 0.19, f=-0.1, o=0.26, u=0.14, p=34)
        .harau("l", 0.28, f=0.06, o=0.0, u=0.11, p=40).harau("r", 0.28, f=-0.12, o=0.28, u=0.14, p=30)
        .harau("l", 0.36, f=0.13, o=0.0, u=0.0, p=4, y=8).harau("r", 0.4, f=-0.14, o=0.08, u=0.0, p=22, y=24)
    )
    a5 = waza("Attack5", 0.55, 0.19, [
        K(0.0, ha),
        K(0.06, a),
        K(0.1, mau(18, y0 - 0.36, (0.5, 0.1, 0.62), (0.36, -0.44, 0.62), cyaw=-16)),
        K(0.145, mau(88, y0 - 0.24, (0.64, 0.2, 0.62), (0.52, -0.36, 0.62), cyaw=-10)),
        K(0.19, mau(168, y0 - 0.14, (0.74, 0.28, 0.56), (0.66, -0.3, 0.58), cyaw=-6)),
        K(0.25, mau(262, y0 - 0.1, (0.8, 0.34, 0.46), (0.74, -0.24, 0.5), cyaw=0)),
        K(0.3, mau(330, y0 - 0.1, (0.8, 0.36, 0.42), (0.76, -0.2, 0.44), cyaw=8)),
        K(0.35, t),
        K(0.41, s),
        K(0.48, s, hy=s["hy"] - 0.04, ru=0.22),
        K(0.55, aida(s, P(sugu, spin=360), 0.12, 0.14, 0.12, False, hy=s["hy"] - 0.06)),
    ], fm, (0.09, 0.34), "シャオランの 5 段目。大円。両手で大きな玉を抱える形のまま、低く沈んで左へひと回りし、玉をふくらませるように両手を開く")

    # ----- 6 段目 双掌（0.86 秒、0.32 で当たる）。両手を上から腰へ回して深く沈み、両掌を突き出す -----
    ha = owari(a5)
    hiraku = M(P(
        sugu, hx=0.0, hy=y0 + 0.02, hz=-0.02, hyaw=-6, hpitch=-3, cyaw=-6, cpitch=-8, hdpitch=-2,
        ro=0.6, ru=0.5, rf=0.42, relb=70, relbz=0.4, lo=0.6, lu=0.5, lf=0.42, lelb=70, lelbz=0.4,
    ), r=((0.2, 0.9, 0.3), (-0.2, -0.2, 0.95)), l=((0.2, 0.9, 0.3), (-0.2, -0.2, 0.95)))
    a = M(P(
        sugu, hy=y0 - 0.46, hz=-0.16, hyaw=-10, hpitch=18, cyaw=-10, cpitch=10, hdyaw=8, hdpitch=-18, **{**migi_koshi, **hidari_koshi},
    ), r=((0.0, 0.5, 0.86), (0, -0.86, 0.5)), l=((0.0, 0.5, 0.86), (0, -0.86, 0.5)))
    a = P(a, ru=-0.34, lu=-0.34, rf=0.16, lf=0.16)
    b = M(P(
        sugu, hy=y0 - 0.32, hz=0.3, hyaw=2, hpitch=16, cyaw=2, cpitch=4, hdpitch=-16,
        ro=0.36, ru=0.14, rf=0.9, relb=60, relbz=0.1, lo=0.36, lu=0.14, lf=0.9, lelb=60, lelbz=0.1,
    ), r=OSU, l=OSU)
    c = P(b, hy=y0 - 0.38, hz=0.38, hpitch=19, ro=0.42, lo=0.42, ru=0.22, lu=0.22, rf=0.9, lf=0.9)
    osameru = M(P(
        sugu, hy=y0 - 0.1, hz=0.02, hyaw=-10, hpitch=2, cyaw=-4, cpitch=-2, hdyaw=8, hdpitch=-5,
        ro=0.24, ru=-0.5, rf=0.5, relb=66, relbz=0.4, lo=0.24, lu=-0.46, lf=0.52, lelb=66, lelbz=0.4,
    ), r=OSAE, l=OSAE)
    fm = (
        AshiFumi(ha, 2.8, 0.42)
        .kakato("r", 0.1, 34).kakato("l", 0.12, 8)
        .fumu("r", 0.18, 0.31, 0.56, y=4, takasa=0.18, keru=44).fumu("l", 0.27, 0.42, -0.3, y=20, takasa=0.07, p=38, keru=52)
        .fumu("l", 0.62, 0.76, 0.0, y=12, takasa=0.09, p=6, keru=34)
    )
    a6 = waza("Attack6", 0.86, 0.32, [
        K(0.0, ha),
        K(0.05, aida(ha, hiraku, 0.6, 0.55, 0.5, False)),
        K(0.095, hiraku),
        K(0.145, aida(hiraku, a, 0.55, 0.5, 0.5, False)),
        K(0.195, a),
        K(0.235, a, hy=a["hy"] - 0.05, hz=-0.18, hpitch=20),
        K(0.265, aida(a, b, 0.42, 0.3, 0.22, False)),
        K(0.293, aida(a, b, 0.84, 0.72, 0.62, False)),
        K(0.32, b),
        K(0.37, c),
        K(0.47, c, hy=c["hy"] + 0.02, rf=0.87, lf=0.87),
        K(0.58, c, hy=c["hy"] + 0.04, hz=0.34, rf=0.83, lf=0.83),
        K(0.72, aida(c, osameru, 0.7, 0.62, 0.6, False)),
        K(0.8, osameru),
        K(0.86, osameru, hy=y0 - 0.12, ru=-0.54, lu=-0.5),
    ], fm, (0.25, 0.4), "シャオランの 6 段目。双掌。両手を頭の横へ開いてから腰へ回して深く沈み、右足の踏み込みで両掌を真っすぐ突き出す。押し切ってから両手を臍の前へ収める")

    # ----- C1 リーリーの頭突き（0.84 秒、0.32 で当たる）。左の肩のリーリーへ手を添え、前へ送り出す -----
    a = M(P(
        sugu, hx=0.08, hy=y0 - 0.22, hz=-0.12, hyaw=26, hpitch=2, hroll=6, cyaw=40, cpitch=-6, croll=14, hdyaw=-4, hdpitch=-6, hdroll=4,
        lo=0.74, lu=0.56, lf=-0.06, lelb=96, lelbz=0.5, ro=0.56, ru=-0.5, rf=0.4, relb=60, relbz=0.3,
    ), l=((-0.3, 0.9, 0.3), (-0.5, -0.4, 0.76)), r=OSAE)
    fukaku = P(a, hx=0.1, hy=y0 - 0.32, hz=-0.17, hyaw=31, cyaw=47, croll=18, lu=0.62, lf=-0.14)
    b = M(P(
        sugu, hx=0.0, hy=y0 - 0.28, hz=0.26, hyaw=-12, hpitch=13, cyaw=-20, cpitch=4, croll=-2, hdyaw=14, hdpitch=-12,
        lo=0.14, lu=0.16, lf=0.95, lelb=54, lelbz=0.0, **{**migi_ushiro, "ru": -0.12, "rf": 0.3},
    ), l=OSU, r=OSAE)
    c = P(b, hy=y0 - 0.34, hz=0.34, hyaw=-18, cyaw=-30, hdyaw=22, lu=0.19, lf=0.96, ru=-0.2, rf=0.0)
    fm = (
        AshiFumi(tachi, 3.0, 0.42)
        .fumu("r", 0.005, 0.1, 0.41, y=20, takasa=0.1, keru=34).fumu("l", 0.18, 0.31, 0.56, y=4, takasa=0.17, keru=46)
        .fumu("r", 0.34, 0.52, -0.22, y=22, takasa=0.1, p=30, keru=52)
    )
    c1 = waza("ChargeKogeki1", 0.84, 0.32, [
        K(0.0, tachi),
        K(0.045, aida(tachi, a, 0.62, 0.55, 0.52)),
        K(0.14, a),
        K(0.22, fukaku),
        K(0.255, aida(fukaku, b, 0.42, 0.28, 0.16)),
        K(0.288, aida(fukaku, b, 0.84, 0.7, 0.55)),
        K(0.32, b),
        K(0.38, c),
        K(0.45, c, hy=c["hy"] + 0.01, ru=-0.26, rf=-0.24),
        K(0.54, c, hy=c["hy"] + 0.03, lu=0.16, lf=0.93, ru=-0.34, rf=-0.06),
        K(0.66, aida(c, osameru, 0.6, 0.52, 0.5, False, ro=0.5, ru=-0.4, rf=0.24)),
        K(0.76, osameru),
        K(0.84, osameru, hy=y0 - 0.12, ru=-0.54, lu=-0.5),
    ], fm, (0.24, 0.4), "シャオランの C1。リーリーの頭突き。左へ深く巻いて右へ傾き、左の肘を張って肩のリーリーへ手を添え、左足の踏み込みで掌ごと前へ送り出す")

    # ----- C2 すくい上げ（0.8 秒、0.26 で当たる）。地面まで沈み、両手ですくって頭の上まで持ち上げる -----
    ha = owari(a1)
    a = M(P(
        sugu, hx=0.0, hy=y0 - 0.58, hz=-0.02, hyaw=-12, hpitch=28, cyaw=-10, cpitch=22, croll=-5, hdpitch=-22,
        ro=0.56, ru=-0.76, rf=0.1, relb=70, relbz=0.4, lo=0.5, lu=-0.76, lf=0.34, lelb=70, lelbz=0.4,
    ), r=((-0.3, -0.4, 0.86), (0, 0.9, 0.4)), l=((-0.3, -0.4, 0.86), (0, 0.9, 0.4)))
    b = M(P(
        sugu, hy=y0 - 0.2, hz=0.14, hyaw=0, hpitch=6, cyaw=0, cpitch=0, hdpitch=-14,
        ro=0.14, ru=0.0, rf=0.92, relb=50, relbz=0.0, lo=0.14, lu=0.0, lf=0.92, lelb=50, lelbz=0.0,
    ), r=SUKUU, l=SUKUU)
    c = M(P(
        sugu, hy=0.03, hz=0.04, hyaw=4, hpitch=-8, cyaw=4, cpitch=-20, hdpitch=-20,
        ro=0.44, ru=0.84, rf=0.16, relb=78, relbz=0.3, lo=0.44, lu=0.84, lf=0.16, lelb=78, lelbz=0.3,
    ), r=AGERU, l=AGERU)
    s = P(c, hy=0.05, cpitch=-26, hpitch=-10, rf=0.06, lf=0.06, ro=0.5, lo=0.5)
    fm = (
        AshiFumi(ha, 1.8, 0.34)
        .fumu("l", 0.005, 0.095, 0.507, y=12, takasa=0.09, p=0, keru=36)
        .fumu("r", 0.14, 0.24, 0.16, y=14, takasa=0.09, p=10, keru=40).kakato("l", 0.26, 20).kakato("r", 0.26, 24).kakato("l", 0.33, 56).kakato("r", 0.33, 60)
        .kakato("l", 0.44, 50).kakato("r", 0.44, 54).kakato("l", 0.58, 6).kakato("r", 0.58, 20)
    )
    c2 = waza("ChargeKogeki2", 0.8, 0.26, [
        K(0.0, ha),
        K(0.04, aida(ha, a, 0.46, 0.4, 0.38)),
        K(0.08, aida(ha, a, 0.82, 0.76, 0.74)),
        K(0.13, a),
        K(0.18, a, hy=a["hy"] - 0.04, hpitch=28),
        K(0.21, aida(a, b, 0.42, 0.32, 0.28)),
        K(0.235, aida(a, b, 0.84, 0.72, 0.64)),
        K(0.26, b),
        K(0.3, aida(b, c, 0.68, 0.56, 0.48)),
        K(0.35, c),
        K(0.4, s),
        K(0.48, s, hy=0.04, cpitch=-24),
        K(0.62, aida(s, osameru, 0.6, 0.55, 0.45, False, hy=y0 - 0.12)),
        K(0.72, osameru),
        K(0.8, osameru, hy=y0 - 0.12, ru=-0.54, lu=-0.5),
    ], fm, (0.18, 0.36), "シャオランの C2。すくい上げ。両手を膝の外の地面近くまで下げて深く沈み、つま先立ちになるまで伸び上がって、両手で頭の上まですくい上げる")

    # ----- C3 玉ころがし（1.16 秒、0.3 で転がし始める）。両手で大きく円を描いて玉を丸め、押し出して、転がる間も手で送る -----
    ha = owari(a2)

    def en(ro, ru, rf, lo, lu, lf, w, hy, **over):
        """円を描く手の拍。w は体の振り（正が左）"""
        return M(P(
            sugu, hx=0.04 * w, hy=hy, hz=over.pop("hz", 0.0), hyaw=14 * w, hpitch=over.pop("hpitch", 5), cyaw=22 * w, cpitch=2, croll=6 * w, hdyaw=-10 * w, hdpitch=-8,
            ro=ro, ru=ru, rf=rf, relb=60, relbz=0.2, lo=lo, lu=lu, lf=lf, lelb=60, lelbz=0.2,
        ), r=((-0.1, 0.5, 0.86), (-0.3, -0.7, 0.6)), l=((-0.1, 0.3, 0.94), (-0.3, 0.6, 0.6)))

    # 溜め: 右の頭の横と左の膝の前で、大きな玉を上下から抱える。円を描く筆（当たりの 0.2 秒前から）と手の円がそろうよう、円はこの後に回す
    kakaeru = M(P(
        sugu, hx=0.05, hy=y0 - 0.4, hz=-0.08, hyaw=-26, hpitch=10, cyaw=-30, cpitch=4, croll=-6, hdyaw=2, hdpitch=-8,
        ro=0.74, ru=0.6, rf=0.14, relb=84, relbz=0.3, lo=0.0, lu=-0.64, lf=0.56, lelb=60, lelbz=0.2,
    ), r=((-0.25, 0.66, 0.7), (-0.4, -0.7, 0.55)), l=((-0.4, 0.1, 0.9), (-0.3, 0.9, 0.2)))
    e2 = en(0.12, 0.56, 0.62, 0.2, -0.5, 0.6, 0.0, y0 - 0.34)
    e3 = en(-0.12, 0.0, 0.72, 0.62, -0.1, 0.44, 0.8, y0 - 0.4)
    a = M(P(
        sugu, hy=y0 - 0.44, hz=-0.12, hyaw=-14, hpitch=18, cyaw=-16, cpitch=8, hdyaw=14, hdpitch=-16,
        ro=0.36, ru=-0.3, rf=0.2, relb=58, relbz=0.8, lo=0.26, lu=-0.34, lf=0.34, lelb=58, lelbz=0.7,
    ), r=((0.0, 0.5, 0.86), (0, -0.86, 0.5)), l=((0.0, 0.5, 0.86), (0, -0.86, 0.5)))
    b = M(P(
        sugu, hy=y0 - 0.4, hz=0.28, hyaw=4, hpitch=20, cyaw=4, cpitch=8, hdpitch=-20,
        ro=0.34, ru=-0.1, rf=0.9, relb=56, relbz=0.0, lo=0.34, lu=-0.12, lf=0.9, lelb=56, lelbz=0.0,
    ), r=OSU, l=OSU)

    def okuru(t0, w):
        """転がる玉を手で送る 1 拍。右手と左手が前で上下に回る"""
        ue, shita = (0.34, 0.82), (-0.24, 0.78)
        migi, hidari = (ue, shita) if w > 0 else (shita, ue)
        return K(t0, M(P(
            sugu, hy=y0 - 0.3, hz=0.24, hyaw=10 * w, hpitch=13, cyaw=16 * w, cpitch=4, croll=4 * w, hdyaw=-8 * w, hdpitch=-14,
            ro=0.4, ru=migi[0], rf=migi[1], relb=60, relbz=0.1, lo=0.4, lu=hidari[0], lf=hidari[1], lelb=60, lelbz=0.1,
        ), r=OSU, l=OSU))

    fm = (
        AshiFumi(ha, 2.2, 0.8)
        .kakato("r", 0.1, 24).fumu("r", 0.14, 0.29, 0.5, y=6, takasa=0.15, keru=44).fumu("l", 0.32, 0.5, -0.22, y=20, takasa=0.09, p=30, keru=48)
        .kakato("l", 0.7, 40).fumu("l", 0.78, 0.94, 0.04, y=10, takasa=0.1, p=6, keru=40)
    )
    c3 = waza("ChargeKogeki3", 1.16, [0.3, 0.4, 0.5, 0.6], [
        K(0.0, ha),
        K(0.045, aida(ha, kakaeru, 0.6, 0.56, 0.56, False)),
        K(0.08, kakaeru),
        K(0.115, e2),
        K(0.152, e3),
        K(0.212, a),
        K(0.235, a, hy=a["hy"] - 0.03),
        K(0.258, aida(a, b, 0.44, 0.34, 0.28, False)),
        K(0.28, aida(a, b, 0.84, 0.74, 0.66, False)),
        K(0.3, b),
        K(0.35, b, hz=0.34, hy=y0 - 0.44, rf=0.93, lf=0.93),
        okuru(0.46, 1),
        okuru(0.58, -1),
        okuru(0.7, 1),
        K(0.8, b, hy=y0 - 0.26, hz=0.24, hpitch=12, ru=0.06, lu=0.04),
        K(0.94, aida(b, osameru, 0.7, 0.6, 0.6, False)),
        K(1.05, osameru),
        K(1.16, osameru, hy=y0 - 0.12, ru=-0.54, lu=-0.5),
    ], fm, (0.05, 0.36), "シャオランの C3。玉ころがし。右手を頭の横、左手を膝の前にして大きな玉を抱えて沈み、両手で円を描いて玉を丸め、深く踏み込んで低く押し出し、転がっていく玉を右手と左手で交互に送る")

    # ----- C4 大振り（0.88 秒、0.28 で当たる）。リーリーの両手を取り、腕を伸ばしたまま左へひと回りして振り回す。その場 -----
    ha = owari(a3)

    def furu(spin, hy, te, hpitch=-6, **over):
        """両手で前の物を握って振り回す姿。体は外へ引かれて反る。te は手の高さ"""
        return M(P(
            sugu, spin=spin, hy=hy, hz=-0.12, hpitch=hpitch, cpitch=-4, hdpitch=-2,
            ro=0.08, ru=te, rf=0.96, relb=46, relbz=0.0, lo=0.08, lu=te, lf=0.96, lelb=46, lelbz=0.0, **over,
        ), r=((-0.05, 0.1, 1), (-0.8, -0.5, 0)), l=((-0.05, 0.1, 1), (-0.8, -0.5, 0)))

    a = M(P(
        sugu, spin=-14, hy=y0 - 0.4, hz=-0.02, hyaw=-6, hpitch=12, cyaw=-26, cpitch=8, croll=-6, hdyaw=16, hdpitch=-8,
        ro=0.3, ru=-0.3, rf=0.7, relb=50, relbz=0.4, lo=-0.24, lu=-0.24, lf=0.72, lelb=50, lelbz=0.0,
    ), r=OSAE, l=OSAE)
    # 溜め: 両手をそろえて右の後ろへ引き切り、腰は左へ残して右の踵を上げる
    hiku = M(P(
        sugu, spin=-14, hx=0.16, hy=y0 - 0.42, hz=-0.04, hyaw=-24, hpitch=8, hroll=-8, cyaw=-42, cpitch=4, croll=-18, hdyaw=12, hdpitch=-8,
        ro=0.94, ru=0.04, rf=-0.04, relb=40, relbz=0.3, lo=-0.84, lu=0.0, lf=0.34, lelb=50, lelbz=0.0,
    ), r=OSAE, l=OSAE)
    tomeru = M(P(
        sugu, spin=360, hy=y0 - 0.3, hz=0.12, hyaw=8, hpitch=8, cyaw=14, cpitch=2, hdyaw=-8, hdpitch=-10,
        ro=0.3, ru=0.1, rf=0.86, relb=60, relbz=0.2, lo=0.6, lu=0.06, lf=0.62, lelb=60, lelbz=0.4,
    ), r=OSU, l=HIRAKU)
    fm = (
        AshiFumi(ha, 0.0, 0.4)
        .harau("l", 0.04, p=18).harau("r", 0.04, p=34).harau("l", 0.058, p=16).harau("r", 0.058, p=40)
        .harau("l", 0.095, f=0.06, o=0.02, u=0.05, p=30).harau("r", 0.095, f=0.04, o=0.06, u=0.05, p=30)
        .harau("l", 0.2, f=0.12, o=0.04, u=0.09, p=20).harau("r", 0.2, f=0.12, o=0.14, u=0.1, p=24)
        .harau("l", 0.3, f=0.12, o=0.04, u=0.09, p=20).harau("r", 0.3, f=0.12, o=0.14, u=0.1, p=24)
        .harau("l", 0.385, f=0.12, o=0.02, u=0.0, p=4, y=8).harau("r", 0.42, f=-0.14, o=0.06, u=0.0, p=20, y=24)
    )
    c4 = waza("ChargeKogeki4", 0.88, 0.28, [
        K(0.0, ha),
        K(0.03, aida(ha, hiku, 0.6, 0.55, 0.55)),
        K(0.055, hiku),
        K(0.1, a),
        K(0.15, furu(52, y0 - 0.3, -0.06, 0)),
        K(0.2, furu(140, y0 - 0.2, 0.06)),
        K(0.24, furu(216, y0 - 0.16, 0.12, -10)),
        K(0.28, furu(288, y0 - 0.16, 0.14, -10)),
        K(0.33, furu(346, y0 - 0.2, 0.1, -4)),
        K(0.38, tomeru),
        K(0.46, tomeru, hy=y0 - 0.34, hz=0.16, cyaw=20),
        K(0.58, tomeru, hy=y0 - 0.28, cyaw=17),
        K(0.72, P(aida(tomeru, P(osameru, spin=360), 0.7, 0.62, 0.62, False), spin=360)),
        K(0.8, P(osameru, spin=360)),
        K(0.88, P(osameru, spin=360), hy=y0 - 0.12, ru=-0.54, lu=-0.5),
    ], fm, (0.1, 0.36), "シャオランの C4。大振り。両手をそろえて右の後ろへ引き切ってからリーリーの両手を取り、腕を伸ばして体を反らせながら、左へひと回り振り回す。止まる勢いで両手を開いて送り出す")

    # ----- C5 連ね掌（1.24 秒。0.18・0.29・0.4・0.51・0.62 で右と左の掌を交互に、0.82 で両掌） -----
    ha = owari(a4)

    def tsuku(migi, ue=0.0, hy=0.0):
        """片方の掌を突き出し、もう片方を腰へ引く拍。migi が真なら右の掌"""
        w = 1 if migi else -1
        deru = dict(o=0.16, u=0.1 + ue, f=0.92, elb=52, elbz=0.0)
        hiku = dict(o=0.6, u=-0.24, f=0.06, elb=62, elbz=0.9)
        r, l = (deru, hiku) if migi else (hiku, deru)
        return M(P(
            sugu, hx=0.03 * w, hy=y0 - 0.2 + hy, hz=0.18, hyaw=12 * w, hpitch=11, cyaw=24 * w, cpitch=3, croll=5 * w, hdyaw=-14 * w, hdpitch=-10,
            **{"r" + c: v for c, v in r.items()}, **{"l" + c: v for c, v in l.items()},
        ), r=OSU if migi else ((0, 0.6, 0.8), (0, -0.8, 0.6)), l=((0, 0.6, 0.8), (0, -0.8, 0.6)) if migi else OSU)

    # 溜め: 低く腰を割り、左の掌を左の前へ張り出し、右の掌を右の後ろへ弓のように引く
    g0 = M(P(
        sugu, hx=-0.04, hy=y0 - 0.46, hz=-0.12, hyaw=-30, hpitch=12, cyaw=-40, cpitch=8, croll=6, hdyaw=0, hdpitch=-10,
        lo=0.78, lu=0.1, lf=0.56, lelb=50, lelbz=0.0, ro=0.74, ru=-0.14, rf=-0.46, relb=28, relbz=0.2,
    ), l=TATE, r=((0.1, 0.5, 0.86), (0, -0.86, 0.5)))
    g = [tsuku(True, 0.02), tsuku(False, 0.12, 0.04), tsuku(True, -0.1, -0.05), tsuku(False, 0.02), tsuku(True, 0.14, 0.05)]
    a = M(P(
        sugu, hy=y0 - 0.44, hz=-0.1, hyaw=-10, hpitch=18, cyaw=-10, cpitch=8, hdyaw=8, hdpitch=-16,
        ro=0.38, ru=-0.3, rf=0.16, relb=62, relbz=0.9, lo=0.38, lu=-0.3, lf=0.16, lelb=62, lelbz=0.9,
    ), r=((0.0, 0.5, 0.86), (0, -0.86, 0.5)), l=((0.0, 0.5, 0.86), (0, -0.86, 0.5)))
    b = M(P(
        sugu, hy=y0 - 0.3, hz=0.28, hyaw=2, hpitch=15, cyaw=2, cpitch=4, hdpitch=-16,
        ro=0.42, ru=0.2, rf=0.85, relb=62, relbz=0.1, lo=0.42, lu=0.2, lf=0.85, lelb=62, lelbz=0.1,
    ), r=OSU, l=OSU)
    c = P(b, hy=y0 - 0.36, hz=0.36, hpitch=18, ro=0.58, lo=0.58, ru=0.3, lu=0.3, rf=0.74, lf=0.74)
    fm = AshiFumi(ha, 2.4, 0.86)
    fm.fumu("r", 0.06, 0.2, 0.34, o=0.05, y=12, takasa=0.11, p=4, keru=40)
    fm.fumu("l", 0.22, 0.4, 0.3, o=0.05, y=12, takasa=0.11, p=4, keru=42).kakato("r", 0.5, 26)
    fm.fumu("r", 0.66, 0.81, 0.54, o=0.04, y=6, takasa=0.16, keru=42).kakato("l", 0.82, 36)
    keys = [K(0.0, ha), K(0.05, aida(ha, g0, 0.62, 0.56, 0.56, False)), K(0.1, g0)]
    # 溜めから右の掌を出す間。引いた手が脇を通るよう、2 つに分けて寄せる
    keys += [K(0.126, aida(g0, g[0], 0.4, 0.34, 0.32, False)), K(0.152, aida(g0, g[0], 0.76, 0.7, 0.68, False)), K(0.18, g[0])]
    mae, t_mae = g[0], 0.18
    for t_, p in zip((0.29, 0.4, 0.51, 0.62), g[1:]):
        keys += [K(round(t_mae + (t_ - t_mae) * 0.55, 4), aida(mae, p, 0.6, 0.5, 0.4, False)), K(t_, p)]
        mae, t_mae = p, t_
    c5 = waza("ChargeKogeki5", 1.24, [0.18, 0.29, 0.4, 0.51, 0.62, 0.82], keys + [
        K(0.675, aida(mae, a, 0.6, 0.55, 0.55, False)),
        K(0.72, a),
        K(0.76, aida(a, b, 0.42, 0.28, 0.16, False)),
        K(0.79, aida(a, b, 0.84, 0.7, 0.56, False)),
        K(0.82, b),
        K(0.87, c),
        K(0.98, c, hy=c["hy"] + 0.03, rf=0.7, lf=0.7),
        K(1.1, aida(c, osameru, 0.6, 0.55, 0.55, False)),
        K(1.24, osameru),
    ], fm, (0.12, 0.9), "シャオランの C5。連ね掌。低く腰を割り、左の掌を張り出し右の掌を弓のように引いて溜め、二歩進みながら右と左の掌を交互に 5 つ突き、腰まで両手を引いて沈んでから、両掌を開いて押し飛ばす")

    # ----- C6 空からリーリー（1.26 秒、0.54 で落ちる）。両手で真上へ放り投げて見上げ、下を指す -----
    ha = owari(a5)
    a = M(P(
        sugu, hx=0.03, hy=y0 - 0.5, hz=0.0, hyaw=16, hpitch=20, cyaw=22, cpitch=14, croll=6, hdyaw=-18, hdpitch=-12,
        ro=-0.1, ru=-0.72, rf=0.44, relb=44, relbz=0.1, lo=0.4, lu=-0.7, lf=0.3, lelb=44, lelbz=0.4,
    ), r=((-0.3, -0.2, 0.9), (0, 0.95, 0.2)), l=((-0.2, -0.2, 0.9), (0, 0.95, 0.2)))
    ue = M(P(
        sugu, hy=0.08, hz=0.02, hyaw=-4, hpitch=-10, cyaw=-4, cpitch=-24, hdpitch=-26,
        ro=0.36, ru=0.9, rf=0.1, relb=80, relbz=0.2, lo=0.36, lu=0.9, lf=0.1, lelb=80, lelbz=0.2,
    ), r=AGERU, l=AGERU)
    miru = M(P(
        sugu, hx=-0.02, hy=y0 + 0.02, hz=-0.04, hyaw=-20, hpitch=-6, cyaw=-26, cpitch=-18, croll=-4, hdyaw=30, hdpitch=-24,
        ro=0.5, ru=0.84, rf=0.0, relb=80, relbz=0.4, lo=0.4, lu=0.2, lf=0.66, lelb=60, lelbz=0.2,
    ), r=((0.1, 0.98, 0.1), (-0.5, 0, 0.86)), l=TATE)
    b = M(P(
        sugu, hy=y0 - 0.44, hz=0.24, hyaw=16, hpitch=22, cyaw=24, cpitch=12, croll=4, hdyaw=-18, hdpitch=-20,
        ro=0.06, ru=-0.3, rf=0.92, relb=46, relbz=0.0, lo=0.66, lu=-0.1, lf=-0.3, lelb=56, lelbz=0.8,
    ), r=((-0.05, -0.36, 0.93), (-0.4, -0.86, -0.3)), l=HIRAKU)
    haneru = P(b, hy=y0 - 0.24, hz=0.18, hpitch=14, cpitch=4, ru=-0.18, lu=0.06)
    s = P(b, hy=y0 - 0.38, hz=0.24, hpitch=19, cpitch=9)
    fm = (
        AshiFumi(ha, 1.6, 0.74)
        .kakato("r", 0.12, 20).kakato("l", 0.24, 54).kakato("r", 0.24, 58).kakato("l", 0.33, 6).kakato("r", 0.33, 24)
        .fumu("r", 0.38, 0.53, 0.54, y=4, takasa=0.22, keru=42).kakato("l", 0.54, 40)
        .fumu("l", 0.94, 1.08, 0.0, y=12, takasa=0.1, p=6, keru=40)
    )
    c6 = waza("ChargeKogeki6", 1.26, 0.54, [
        K(0.0, ha),
        K(0.055, aida(ha, a, 0.55, 0.5, 0.5)),
        K(0.115, a),
        K(0.15, a, hy=a["hy"] - 0.03),
        K(0.18, aida(a, ue, 0.4, 0.3, 0.28)),
        K(0.21, aida(a, ue, 0.8, 0.7, 0.68)),
        K(0.245, ue),
        K(0.32, aida(ue, miru, 0.6, 0.55, 0.5)),
        K(0.39, miru),
        K(0.45, miru, hy=y0 + 0.05, ru=0.88),
        K(0.482, aida(miru, b, 0.42, 0.3, 0.2)),
        K(0.512, aida(miru, b, 0.84, 0.72, 0.6)),
        K(0.54, b),
        K(0.6, haneru),
        K(0.68, s),
        K(0.82, s, hy=y0 - 0.35),
        K(0.94, s, hy=y0 - 0.32, cyaw=22),
        K(1.08, aida(s, osameru, 0.7, 0.62, 0.62, False)),
        K(1.17, osameru),
        K(1.26, osameru, hy=y0 - 0.12, ru=-0.54, lu=-0.5),
    ], fm, (0.46, 0.6), "シャオランの C6。空からリーリー。沈んで両手でリーリーを真上へ放り投げ、伸び上がって見上げてから、右手で前の地面をまっすぐ指す。落ちた地響きで体が弾む")
    # のけぞり（0.8 秒）の中に 5 段目から余裕を持って届くよう、当たりを 0.05 秒早める（0.49 秒。2026-12-27 本人「速くしよか」）。
    # リーリーは当たりの 0.34 秒前に飛び出す（Config の Hayame）ので、放り投げから後はそのまま前へ寄せ、沈む間だけを詰める
    c6 = hayameru(c6, 0.05, made=0.15)

    # ----- 奥義 リーリーの口寄せ（2.65 秒。0.75 で押し出し、1.35〜1.44 で奥のリーリーが溜め、1.95 で腹から落ちる） -----
    # 印: 両手を横へ開いて胸の前で合わせ、ゆっくり沈む
    hiraku_o = M(P(
        sugu, hy=y0 + 0.03, hz=-0.02, hpitch=-3, cpitch=-8, hdpitch=-4,
        ro=0.82, ru=0.24, rf=0.28, relb=70, relbz=0.3, lo=0.82, lu=0.24, lf=0.28, lelb=70, lelbz=0.3,
    ), r=HIRAKU, l=HIRAKU)
    musubu = M(P(
        sugu, hy=y0 - 0.12, hz=0.0, hpitch=4, cpitch=4, hdpitch=2,
        ro=-0.1, ru=0.04, rf=0.52, relb=84, relbz=0.2, lo=-0.1, lu=0.04, lf=0.52, lelb=84, lelbz=0.2,
    ), r=IN, l=IN)
    shizumu = P(musubu, hy=y0 - 0.34, hpitch=9, hdpitch=0, ru=0.02, lu=0.02, rf=0.48, lf=0.48)
    a = M(P(
        sugu, hy=y0 - 0.52, hz=-0.2, hyaw=-12, hpitch=20, cyaw=-14, cpitch=10, hdyaw=12, hdpitch=-18,
        ro=0.38, ru=-0.3, rf=0.12, relb=62, relbz=0.9, lo=0.38, lu=-0.3, lf=0.12, lelb=62, lelbz=0.9,
    ), r=((0.0, 0.5, 0.86), (0, -0.86, 0.5)), l=((0.0, 0.5, 0.86), (0, -0.86, 0.5)))
    b = M(P(
        sugu, hy=y0 - 0.42, hz=0.36, hyaw=3, hpitch=20, cyaw=3, cpitch=6, hdpitch=-20,
        ro=0.36, ru=0.1, rf=0.9, relb=60, relbz=0.0, lo=0.36, lu=0.1, lf=0.9, lelb=60, lelbz=0.0,
    ), r=OSU, l=OSU)
    c = P(b, hy=y0 - 0.48, hz=0.44, hpitch=23, ro=0.44, lo=0.44, rf=0.88, lf=0.88, ru=0.18, lu=0.18)
    # 跳ね上がらせる: 溜めに合わせて両手を低くすくい、跳ぶのに合わせてつま先立ちで頭の上へ
    suku = M(P(
        sugu, hy=y0 - 0.36, hz=0.34, hpitch=16, cpitch=10, hdpitch=-14,
        ro=0.34, ru=-0.5, rf=0.7, relb=46, relbz=0.3, lo=0.34, lu=-0.5, lf=0.7, lelb=46, lelbz=0.3,
    ), r=SUKUU, l=SUKUU)
    ageru = M(P(
        sugu, hy=0.02, hz=0.4, hpitch=-6, cpitch=-20, hdpitch=-18,
        ro=0.62, ru=0.76, rf=0.06, relb=80, relbz=0.3, lo=0.62, lu=0.76, lf=0.06, lelb=80, lelbz=0.3,
    ), r=((0.0, 0.9, 0.4), (0, -0.4, 0.9)), l=((0.0, 0.9, 0.4), (0, -0.4, 0.9)))
    otosu = M(P(
        sugu, hy=y0 - 0.56, hz=0.62, hpitch=30, cpitch=18, hdpitch=-28,
        ro=0.46, ru=-0.36, rf=0.76, relb=60, relbz=0.2, lo=0.46, lu=-0.36, lf=0.76, lelb=56, lelbz=0.0,
    ), r=((0.0, 0.3, 0.95), (0, -0.95, 0.3)), l=((0.0, 0.3, 0.95), (0, -0.95, 0.3)))
    haneru = P(otosu, hy=y0 - 0.36, hz=0.54, hpitch=22, cpitch=10, ru=-0.24, lu=-0.24)
    s = P(otosu, hy=y0 - 0.5, hz=0.6, hpitch=27, cpitch=15)
    fm = AshiFumi(P(tachi, lgf=0.13), 0.0, 2.05)  # 左足は立ち姿より少し前に着いて始める（1.1 秒まで動かさないので、溜めの足幅が決まる）
    (
        fm.fumu("r", 0.06, 0.2, 0.02, o=0.06, y=14, takasa=0.08, p=0, keru=24).kakato("l", 0.2, 0)
        .fumu("r", 0.6, 0.74, 0.52, o=0.04, y=6, takasa=0.22, p=0, keru=46).kakato("l", 0.6, 20).kakato("l", 0.76, 44)
        .fumu("l", 1.1, 1.28, 0.34, o=0.04, y=8, takasa=0.09, p=6, keru=44).kakato("l", 1.57, 46).kakato("r", 1.57, 42)
        .oku("l", 1.65, p=46).oku("l", 1.77, f=0.6, u=0.34, p=26).oku("l", 1.87, f=0.86, u=0.24, p=12).oku("l", 1.94, f=0.94, u=0.0, p=0, y=6)
        .kakato("r", 1.75, 30).kakato("r", 1.95, 52).kakato("r", 2.2, 46)
        .fumu("l", 2.25, 2.39, 0.12, o=0.0, y=6, takasa=0.1, p=4, keru=30).fumu("r", 2.39, 2.53, -0.1, o=0.05, y=24, takasa=0.1, p=0, keru=44)
    )
    ougi = waza("Ougi", 2.65, [0.75, 0.95, 1.15, 1.95], [
        K(0.0, tachi),
        K(0.1, aida(tachi, hiraku_o, 0.6, 0.55, 0.5, False)),
        K(0.18, hiraku_o),
        K(0.27, aida(hiraku_o, musubu, 0.6, 0.55, 0.55, False)),
        K(0.34, musubu),
        K(0.52, shizumu),
        K(0.59, aida(shizumu, a, 0.7, 0.62, 0.6, False)),
        K(0.645, a),
        K(0.685, aida(a, b, 0.42, 0.28, 0.16, False)),
        K(0.72, aida(a, b, 0.84, 0.7, 0.56, False)),
        K(0.75, b),
        K(0.81, c),
        K(1.08, c, hy=c["hy"] + 0.04, rf=0.84, lf=0.84),
        K(1.25, aida(c, suku, 0.6, 0.55, 0.55, False)),
        K(1.36, suku),
        K(1.42, suku, hy=y0 - 0.42),
        K(1.5, aida(suku, ageru, 0.45, 0.4, 0.42)),
        K(1.59, aida(suku, ageru, 0.85, 0.8, 0.82)),
        K(1.66, ageru),
        K(1.78, ageru, hy=0.05, cpitch=-25, hpitch=-10, rf=-0.02, lf=-0.02),
        K(1.84, aida(ageru, otosu, 0.34, 0.26, 0.16)),
        K(1.9, aida(ageru, otosu, 0.8, 0.7, 0.58)),
        K(1.95, otosu),
        K(2.02, haneru),
        K(2.1, s),
        K(2.27, s, hy=y0 - 0.46),
        K(2.43, aida(s, osameru, 0.66, 0.6, 0.6, False)),
        K(2.54, osameru),
        K(2.65, osameru, hy=y0 - 0.12, ru=-0.54, lu=-0.5),
    ], fm, (0.6, 2.05), "シャオランの奥義。リーリーの口寄せ。両手を大きく開いて胸の前で合わせ、印を結んで沈む。右足の踏み込みで両掌を押し出して玉になったリーリーを転がし、両手ですくい上げて奥のリーリーを跳ね上がらせ、床を踏み鳴らして両手を振り下ろす。地響きで弾んでから、両手を臍の前へ収める")

    # 溜め（2026-12-27）。構えに早く着いて張りつめ、振りの速さは変えない。秒は Config の発生（Startup）の増えた分。相棒の絵と筆は当たりの
    # C2 0.12・C3 0.2・C4 0.17 秒前に始まるので、それに合わせる動き（すくう・円を描く・回る）は構えの秒より後ろに置く
    c1 = tameru(c1, 0.04, 0.14)
    c2 = tameru(c2, 0.08, 0.13, owari=0.4)
    c3 = tameru(c3, 0.06, 0.08, tsuku=0.1, hari=dict(hy=-0.03, cyaw=-4), owari=0.72)
    c4 = tameru(c4, 0.16, 0.055, tsuku=0.125, hari=dict(hx=0.03, hy=-0.04, cyaw=-6), ashi="issho", owari=0.38)
    c5 = tameru(c5, 0.16, 0.1, tsuku=0.13, hari=dict(hy=-0.05, hyaw=-4, cyaw=-6))
    return [a1, a2, a3, a4, a5, a6, c1, c2, c3, c4, c5, c6, ougi, *uke(h, tachi, sugu, y0)]


def uke(h, tachi, sugu, y0):
    """ガードとガードで受けた瞬間（両掌で球を抱えて受ける掤の構え）、返し、のけぞり。共通のクリップは腰を大きくひねる半身で、腰の骨の休息が前後に 18 度傾いた
    シャオランの体では、体ごと左へ 10 度倒れた。真後ろのカメラで守りと分かるように、腰を落とし、両肘を胴の左右へ丸く張る。体の中心は両足の
    真ん中に置き、左右へは揺らさない。リーリーが左肩の後ろに居るので、左の掌は低く、右の掌を頬の外へ立てる"""
    M = h.mukeru
    ashi = dict(lgo=0.13, lgf=0.22, lgy=6, rgo=0.13, rgf=-0.2, rgy=22, rgp=8)
    mamoru = M(P(
        sugu, **ashi, hy=y0 - 0.11, hz=0.0, hyaw=-18, hpitch=3, cyaw=6, cpitch=3, hdyaw=12, hdpitch=-5,
        lo=0.3, lu=-0.1, lf=0.56, lelb=84, lelbz=0.1, ro=0.44, ru=0.22, rf=0.46, relb=78, relbz=0.0,
    ), l=((-0.55, 0.55, 0.6), (-0.1, -0.35, 0.93)), r=TATE)
    iki = P(mamoru, hy=mamoru["hy"] - 0.012, cpitch=4, lf=0.585, rf=0.485)
    guard = Clip("Guard", 2.4, [K(0.0, mamoru), K(1.2, iki), K(2.4, mamoru)], loop=True, fps=20, tsunagu=True,
                 memo="シャオランのガード。腰を落とし、左の掌を胸の前、右の掌を頬の外へ立て、両肘を丸く張って球を抱えるように受ける。左右へは揺れない")
    # 受けた 1 コマ目から、両腕を胸へ引き付けて深く沈む。ガードの硬直（Action 節の GuardHit。0.25 秒）の終わりに構えへ戻る
    tojiru = P(mamoru, hy=y0 - 0.25, hz=-0.14, hpitch=12, cpitch=14, hdpitch=-12, lf=0.36, lu=-0.02, lo=0.16, rf=0.3, ru=0.16, ro=0.3)
    osu = P(mamoru, hy=y0 - 0.13, hz=0.03, cpitch=1, lf=0.66, rf=0.56)
    guard_hit = Clip("GuardHit", 0.3, [K(0.0, aida(mamoru, tojiru, 0.6, 0.6, 0.6)), K(0.04, tojiru), K(0.1, tojiru, hy=y0 - 0.27), K(0.2, osu), K(0.3, mamoru)],
                     fps=60, tsunagu=True, memo="シャオランがガードで受けた瞬間。両腕を胸へ引き付けて深く沈み、掌で押し返して構えへ戻る")
    # 返し（GuardCounter。1.35 秒、1.0 秒で当たる）。左の後ろ回し蹴り。受けて沈み、足を踏み替えて敵へ背中を向け、膝を畳んだまま一度止まる。
    # 通常の 3 段目（右脚・右回り）とは逆に回り、伸ばすのは最後の 0.06 秒だけにして、溜めた力が踵へ抜けるように見せる
    def mawari(spin, hyaw, kubi, **over):
        """左へ回る間の姿。上体は蹴る脚と反対（体の右）へ倒し、頭は左肩ごしに先へ回す"""
        return M(P(
            sugu, spin=spin, hyaw=hyaw, hdyaw=hyaw + kubi, **{**dict(
                hx=-0.06, hz=0.02, cpitch=-4, hdpitch=-2,
                lo=0.7, lu=-0.42, lf=0.2, lelb=14, lelbz=1.0, ro=0.8, ru=0.3, rf=0.2, relb=60, relbz=0.3,
            ), **over},
        ), l=OSAE, r=HIRAKU)

    nagasu = M(P(
        mamoru, hy=y0 - 0.2, hz=0.0, hyaw=-14, hpitch=5, cyaw=-10, cpitch=5, hdyaw=4, hdpitch=-6,
        lo=0.16, lu=-0.02, lf=0.6, lelb=70, ro=0.68, ru=0.14, rf=0.3, relb=72, relbz=0.4,
    ), l=TATE, r=((0.3, 0.85, 0.42), (0.1, -0.4, 0.9)))
    tame = mawari(96, 26, 56, hx=0.0, hz=0.0, hy=y0 - 0.32, hpitch=12, hroll=4, cyaw=20, cpitch=8, croll=4, lo=0.34, lu=-0.3, lf=0.56, lelb=50, ro=0.34, ru=-0.06, rf=0.72)
    agaru = mawari(146, 24, 60, hx=-0.03, hy=y0 - 0.2, hpitch=6, hroll=12, cyaw=22, cpitch=4, croll=12, hdroll=8, lo=0.42, lu=-0.36, lf=0.44, ro=0.5, ru=0.06, rf=0.56)
    b = mawari(212, 20, 58, hy=y0 - 0.03, hpitch=-6, hroll=28, cyaw=22, croll=24, hdroll=20)
    c = mawari(322, 10, 22, hy=y0 + 0.02, hpitch=-8, hroll=28, cyaw=-2, croll=24, hdroll=18, lo=0.76, lu=-0.36, lf=-0.2, ro=0.86, ru=0.2, rf=0.24)
    s = M(P(
        sugu, spin=360, hx=0.0, hy=y0 - 0.38, hz=0.0, hyaw=10, hpitch=12, cyaw=8, cpitch=4, croll=2, hdyaw=-6, hdpitch=-10,
        lo=0.62, lu=-0.22, lf=0.1, lelb=56, lelbz=0.6, ro=0.42, ru=0.04, rf=0.68, relb=52, relbz=0.2,
    ), l=OSAE, r=TATE)
    mamoru1 = P(mamoru, spin=360)
    keys = [
        K(0.0, aida(mamoru, tojiru, 0.6, 0.6, 0.6)),
        K(0.05, tojiru),
        K(0.14, tojiru, hy=y0 - 0.27),
        K(0.24, aida(tojiru, nagasu, 0.7, 0.55, 0.45)),
        K(0.32, nagasu),
        K(0.42, aida(nagasu, tame, 0.55, 0.45, 0.45)),
        K(0.53, tame),
        K(0.66, tame, hy=y0 - 0.35, spin=102),
        K(0.8, tame, hy=y0 - 0.36, spin=106),
        K(0.91, agaru),
        K(0.96, aida(agaru, b, 0.5, 0.42, 0.42)),
        K(1.0, b),
        K(1.04, aida(b, c, 0.44, 0.44, 0.46)),
        K(1.085, c),
        K(1.135, aida(c, s, 0.6, 0.42, 0.4)),
        K(1.19, s),
        K(1.24, s, hy=y0 - 0.42),
        K(1.35, aida(s, mamoru1, 0.7, 0.7, 0.7, False)),
    ]
    fm = AshiFumi(mamoru, 0.0, 1.0)
    fm.harau("r", 0.17, p=30).harau("r", 0.25, f=0.0, o=0.02, u=0.1, p=24, y=-24).harau("r", 0.34, f=0.13, o=-0.04, u=0.0, p=6, y=-58)
    ima = fm.keys["r"][-1][1]
    fm.keys["r"] += [(t, dict(ima, p=p, y=y)) for t, p, y in (
        (0.53, 10, -96), (0.8, 10, -106), (0.91, 16, -148), (1.0, 22, -210), (1.085, 30, -308), (1.16, 28, -344), (1.24, 22, -346), (1.35, 8, -350),
    )]
    fm.harau("l", 0.33, p=26).harau("l", 0.41, f=-0.02, o=0.1, u=0.06, p=30, y=50).harau("l", 0.49, f=-0.18, o=0.08, u=0.0, p=34, y=78).harau("l", 0.8, p=44, y=92)
    karada = Clip("GuardCounter", 1.35, keys, lag=LAG)
    keru(h, karada, fm, 0.82, 1.19, [
        # 秒, 向き（正面 0・左 90・真後ろ 180・右 270・正面 360・左 450）, 高さの角度, 伸び, つま先の外向き, 踵。0.96 秒までは膝を畳んで運ぶ
        (0.88, 206, -44, 0.68, 134, 44),
        (0.93, 236, -20, 0.6, 170, 30),
        (0.965, 266, 6, 0.66, 200, 14),
        (1.0, 300, 28, 0.985, 234, 4),
        (1.027, 334, 38, 0.985, 268, 4),
        (1.047, 368, 41, 0.985, 302, 4),
        (1.07, 414, 39, 0.985, 348, 4),
        (1.092, 442, 31, 0.985, 378, 6),
        (1.12, 456, 10, 0.95, 394, 10),
        (1.15, 452, -28, 0.86, 390, 12),
    ], dict(f=0.02, o=0.2, y=374, p=8), ashi="l")
    fm.kakato("l", 1.24, 0)
    kaeshi = Clip(
        "GuardCounter", 1.35, keys, utsu=1.0, fps=60, furi=(0.92, 1.12), lag=LAG, tsunagu=True, ashi=mawaru_ashi(h, karada, fm, 1.35),
        memo="シャオランの返し。左の後ろ回し蹴り。両腕で受けて沈み、右の掌で外へ受け流しながら右足を継いで敵へ背中を向け、膝を畳んで止まる。左回りに腰から回り、最後に左の踵を走らせて右から左まで頭の高さで払い、深く沈んで回転を止める",
    )
    # のけぞり（0.35 秒）。胸を突かれて後ろへ反る。1 コマ目から大きく変え、左右へは倒さない
    noke = P(
        sugu, lgo=0.1, lgf=0.16, lgy=6, rgo=0.1, rgf=-0.2, rgy=18, rgp=14, hy=y0 - 0.1, hz=-0.14, hyaw=8, hpitch=-6, cyaw=6, cpitch=-22, hdyaw=0, hdpitch=-16,
        lo=0.74, lu=-0.12, lf=0.34, lelb=62, lelbz=0.4, ro=0.76, ru=0.12, rf=0.28, relb=66, relbz=0.4,
    )
    kagamu = P(
        noke, hy=y0 - 0.2, hz=-0.1, hyaw=-6, hpitch=10, cyaw=-2, cpitch=14, hdyaw=4, hdpitch=14,
        lo=0.4, lu=-0.42, lf=0.4, ro=0.42, ru=-0.4, rf=0.4,
    )
    nokezori = Clip("Flinch", 0.35, [
        K(0.0, aida(tachi, noke, 0.7, 0.7, 0.6)),
        K(0.04, noke),
        K(0.1, noke, hz=-0.18, cpitch=-25, hdpitch=-24),
        K(0.21, kagamu),
        K(0.35, aida(kagamu, tachi, 0.6, 0.6, 0.6)),
    ], fps=60, tsunagu=True, memo="シャオランののけぞり。胸を突かれて頭と両腕が後ろへ跳ね、腰を引いて前へかがんで踏みとどまる。左右へは倒れない")
    return [guard, guard_hit, kaeshi, nokezori]
