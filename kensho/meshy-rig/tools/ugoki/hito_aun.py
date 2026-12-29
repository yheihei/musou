"""アウン（伊賀1 の敵将・棍棒。#572）のチャージ（AunSenpu）の動きのキー。hito_clips.py の IGA1 から呼ばれる。

公式（NINJAMCP #029）にあるのは、風魔・武器「棍棒」・アトザの弟であることまで。所作の記述は無いので、下の所作は大きな体と
重い棍棒からの開発の解釈（棍棒を右の肩に担いで立つ。旋風は、右の後ろへ大きく巻いて溜め、左足を体の真下へ踏み込んで軸にし、
腰から解いて棍棒を腰の高さで水平にひと回り振り回す）。

- 右手が棍棒の手（Buki.luau の boneNigiri の Club。先を指の向きから親指の側へ 58 度倒す握りで、ken の 58.6 度とほぼ同じ。
  先の向きを ken の切っ先の向きで書く）
- 体は型紙 assets/karada/Aun.rbxmx の骨で解く（hito_clips.py の RIG_OF の行）
- 秒は Config.luau の Kata 節の Kojin の AunSenpu の書いた秒（予兆 0.95・判定 0.1・後隙 1.2。動きの長さ 2.25、当たり 0.95）。
  遊ぶ時は攻撃の速さで割る（Ugoki.BAI）
- 構え（Kamae）は書かない（待機は公開したクリップのまま。担ぎ）。始めと終わりは、その担ぎに近い姿
"""

import math

from hito import DEFAULTS, K, P, Clip
from hito_clips import KEN_TAOSHI, SOTO_SHITA, ken, mawaru
from hito_fumikomi import aida
from hito_kanabo import tsujo
from rig import norm, qaxis, qconj, qmul, qrot

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
MAE_SHITA = ((0, -0.1, 1), (0, -1, 0))  # 前へ伸ばして狙う左手（指は前、掌は下）
DARARI = ((0.1, -1, 0.1), (-1, 0, 0))  # 下げた左手（指は下、掌は内）


def aun(h):
    M = h.mukeru
    taoshi = math.radians(KEN_TAOSHI)

    def konbo(c):
        # 値の表 c の、棍棒の先の向き（右手の o 外・u 上・f 前。spin の前の体の軸）
        q = qmul(qconj(qaxis((0, 1, 0), c["spin"])), h.pose(c)[0]["RightHand"])
        y, o = qrot(q, (0.0, 1.0, 0.0)), qrot(q, h.rig.thumb["Right"])
        d = norm(tuple(math.cos(taoshi) * a + math.sin(taoshi) * b for a, b in zip(y, o)))
        return (-d[0], d[1], d[2])

    yasumi = h.rig.rest_pos
    # 左足の親指の付け根を、回る軸（腰の真下）に置く足のずれ。ここに着けた足は、体が回っても地面の上を動かない（hito_kuon.py）
    jiku = (
        round(-(yasumi["LeftToeBase"][0] - yasumi["Hips"][0]) / h.leg, 4),
        round(-(yasumi["LeftToeBase"][2] - yasumi["Hips"][2]) / h.leg, 4),
    )

    # 立ち: 足を広めに開き、棍棒を右の肩に担ぐ（右手は肩の前、先は後ろの上）。左手は体の横へ下げる。公開した待機（担ぎ）に近い姿
    katsugi = ken((-0.15, 0.5, -0.85), (0.1, 0.85, 0.5))
    tachi = M(dict(
        hy=-0.04, hpitch=3, cpitch=3, hdpitch=0,
        ro=-0.02, ru=-0.2, rf=0.36, relb=95, relbz=0.2,
        lo=0.28, lu=-0.88, lf=0.12, lelb=25, lelbz=0.3,
    ), r=katsugi, l=DARARI)
    L0, R0 = (0.08, 0.06), (0.08, -0.06)  # 立ちの足（外・前。脚の長さの比）
    LY, RY = 10.0, 16.0  # つま先を外へ開く角度

    # 沈んで、棍棒を肩から浮かせる
    shizumu = M(P(
        tachi, hy=-0.13, hpitch=9, cpitch=7, hdpitch=4, hyaw=-6, cyaw=-6,
        ro=0.05, ru=-0.1, rf=0.3, relb=100,
        lo=0.1, lu=-0.6, lf=0.4, lelb=35,
    ), r=ken((0.0, 0.65, -0.75), (0.2, 0.85, 0.4)), l=DARARI)
    # 振りかぶり: 右脚（後ろへ引いた足）に乗り、腰と胸を右の後ろへ大きく巻く。棍棒は右の肩の後ろの高い所で後ろへ寝かせ、
    # 左手は前へ伸ばして相手を指す。顔は相手に残す
    kaburi = M(P(
        tachi, hx=-0.1, hy=-0.14, hz=-0.04, hyaw=-38, cyaw=-40, hroll=-3, croll=4, hpitch=4, cpitch=-6,
        hdyaw=40, hdpitch=-2,
        ro=0.4, ru=0.38, rf=-0.42, relb=75, relbz=0.4,
        lo=-0.2, lu=-0.02, lf=0.85, lelb=25, lelbz=0.1,
    ), r=ken((-0.25, 0.1, -0.96), (0.3, 0.7, -0.6)), l=MAE_SHITA)
    tame = P(kaburi, hy=-0.17, hyaw=-46, cyaw=-46, hdyaw=46, ru=0.44, rf=-0.46, cpitch=-8)

    def motsu(pose, saki, tw, haba=60):
        # 棍棒の先を saki へ向ける右手の角度を、前腕のねじり tw の近くで探す（mukeru で解くと、振りかぶりから当たりまでの間で
        # ねじりが裏返る。間を角度で補間すると棍棒が立つ）
        c = {**DEFAULTS, **pose}
        best = None
        for t in range(tw - haba, tw + haba + 1, 5):
            for wf in range(-80, 81, 10):
                for ws in range(-35, 36, 7):
                    c.update(rtw=t, rwf=wf, rws=ws)
                    d = konbo(c)
                    e = sum((a - b) ** 2 for a, b in zip(d, saki)) + 1e-5 * (abs(t - tw) + abs(wf) + abs(ws))
                    if best is None or e < best[0]:
                        best = (e, t, wf, ws)
        return P(pose, rtw=best[1], rwf=best[2], rws=best[3])

    def okureru(pose, te, relb, saki, tw):
        # 解く途中の右腕。肘から先に出て、棍棒は水平のまま後ろに遅れて付いてくる
        return motsu(P(pose, ro=te[0], ru=te[1], rf=te[2], relb=relb, relbz=0.2), saki, tw)

    # 当たり（0.95）: 体は左へ 26 度回り、腰と胸は解けて左を向く。右腕を胸の前へ伸ばし切り、棍棒は腕から右へ 58 度遅れて
    # （握りの倒れのまま）腰の高さで水平に前を払う。左腕は反対の後ろへ振って釣り合う。
    # 振りかぶりから回り終えるまで、棍棒はいつも腕の向きから右へ遅れて付いてくる（前腕を返さないので、途中で棍棒が立たない）
    ataru = M(P(
        tachi, spin=26, hx=0.0, hy=-0.2, hz=0.04, hyaw=24, cyaw=10, hroll=2, croll=-6, hpitch=8, cpitch=6,
        hdyaw=-18, hdpitch=0,
        ro=-0.4, ru=-0.28, rf=0.8, relb=10, relbz=0.0,
        lo=0.72, lu=-0.25, lf=-0.3, lelb=40, lelbz=0.6,
    ), l=SOTO_SHITA)
    ataru = motsu(ataru, (0.52, -0.05, 0.86), 80)

    def mawari(spin, hy, hyaw, cyaw, ru, **over):
        # 回る間の姿。棍棒の重さに引かれて右腕は伸び切り、先は遅れて付いてくる
        return P(ataru, spin=spin, hy=hy, hyaw=hyaw, cyaw=cyaw, ru=ru, **over)

    # 回り終えて棍棒に引かれ、上体が左へ流れて沈む（行き過ぎ）。右腕は左の前の低い所へ流れ、棍棒は前に残る
    nagare = M(P(
        tachi, spin=360, hx=0.04, hy=-0.26, hz=0.06, hyaw=16, cyaw=32, hroll=3, croll=-8, hpitch=12, cpitch=12,
        hdyaw=-14, hdpitch=6,
        ro=-0.5, ru=-0.42, rf=0.68, relb=20, relbz=0.0,
        lo=0.6, lu=-0.45, lf=-0.2, lelb=40, lelbz=0.6,
    ), l=SOTO_SHITA)
    nagare = motsu(nagare, (0.3, -0.12, 0.94), 80)
    # 踏ん張って起き、棍棒を引き戻して肩へ担ぎ直す
    modosu = M(P(
        tachi, spin=360, hy=-0.16, hyaw=6, cyaw=8, hpitch=8, cpitch=8, hdpitch=4,
        ro=0.12, ru=-0.15, rf=0.5, relb=80, relbz=0.2,
        lo=0.3, lu=-0.8, lf=0.15, lelb=30, lelbz=0.3,
    ), r=ken((0.2, 0.75, -0.6), (0.1, 0.8, 0.6)), l=DARARI)
    owari = mawaru(tachi, 360)

    keys = [
        K(0.0, tachi),
        K(0.14, shizumu),
        # 右足を後ろへ引きながら、腰 → 胸 → 腕の順に右の後ろへ巻く
        K(0.3, aida(shizumu, kaburi, 0.55, 0.4, 0.3)),
        K(0.46, aida(shizumu, kaburi, 0.9, 0.82, 0.75)),
        K(0.52, kaburi),
        # 溜め: さらに巻いて沈み、止める
        K(0.62, tame),
        K(0.72, tame, hy=-0.175, cpitch=-8.5),
        # 左足を軸へ踏み込み、腰から解く（体はまだ回さない。右足は着いたまま）
        K(0.77, aida(tame, ataru, 0.12, 0.03, 0.02, spin=0)),
        K(0.83, aida(tame, ataru, 0.7, 0.14, 0.08, spin=0)),
        # 肘から先に出て、右腕が右の後ろから前へ回る。棍棒は水平のまま遅れて付いてくる
        K(0.875, okureru(aida(tame, ataru, 0.93, 0.58, 0.33, spin=4), (0.8, 0.12, -0.14), 30, (0.37, 0.0, -0.93), 90)),
        K(0.905, okureru(aida(tame, ataru, 0.99, 0.82, 0.62, spin=10), (0.78, -0.06, 0.45), 20, (0.88, -0.02, -0.47), 85)),
        K(0.93, okureru(aida(tame, ataru, 1.0, 0.95, 0.88, spin=18), (0.16, -0.2, 0.88), 14, (0.93, -0.03, 0.37), 80)),
        K(0.95, ataru),
        # 右足を浮かせ、左のつま先を軸にひと回り。棍棒に引かれて、当たった後は少し遅くなる
        K(1.05, mawari(85, -0.19, 16, 8, -0.32)),
        K(1.15, mawari(155, -0.17, 12, 6, -0.28)),
        K(1.25, mawari(228, -0.18, 8, 6, -0.3)),
        K(1.35, mawari(298, -0.2, 8, 10, -0.34)),
        K(1.44, aida(mawari(345, -0.22, 10, 18, -0.38), nagare, 0.2, 0.2, 0.2, spin=345)),
        K(1.5, aida(mawari(360, -0.24, 12, 24, -0.42), nagare, 0.5, 0.5, 0.45, spin=360)),
        K(1.6, nagare),
        # 棍棒の重さで上体がもう一段流れる
        K(1.7, nagare, hy=-0.28, cyaw=36, croll=-10, hdyaw=-10),
        K(1.84, aida(nagare, modosu, 0.6, 0.5, 0.4)),
        K(1.96, modosu),
        K(2.06, modosu, hy=-0.155),
        K(2.16, aida(modosu, owari, 0.8, 0.8, 0.85)),
        K(2.25, owari),
    ]

    def ashi(t, l, r, lu=0.0, ru_=0.0, lp=0.0, rp=0.0):
        # 足のキー（Clip の ashi。体のキーとは別の秒で書く）。上げてから運び、運んでから下ろす
        return (t, dict(lgo=l[0], lgf=l[1], lgu=lu, lgp=lp, lgy=LY, rgo=r[0], rgf=r[1], rgu=ru_, rgp=rp, rgy=RY))

    def naka(a, b, w):
        return (a[0] + (b[0] - a[0]) * w, a[1] + (b[1] - a[1]) * w)

    R_hiku = (0.14, -0.3)  # 振りかぶりで後ろへ引いた右足
    R_ue = (0.02, -0.14)  # 回る間、浮かせて軸足の後ろへ寄せる右足
    ashi_keys = [
        ashi(0.0, L0, R0),
        ashi(0.2, L0, R0, rp=12),
        # 右足を上げて後ろへ引く
        ashi(0.27, L0, naka(R0, R_hiku, 0.3), ru_=0.1, rp=18),
        ashi(0.34, L0, naka(R0, R_hiku, 0.8), ru_=0.08, rp=10),
        ashi(0.4, L0, R_hiku, lp=4),
        ashi(0.66, L0, R_hiku, lp=12),
        # 左足を上げて、回る軸（体の真下）へ踏み込む
        ashi(0.71, naka(L0, jiku, 0.3), R_hiku, lu=0.12, lp=10),
        ashi(0.77, naka(L0, jiku, 0.85), R_hiku, lu=0.07, lp=6, rp=8),
        ashi(0.8, jiku, R_hiku, lp=8, rp=16),
        # 右の踵を上げて蹴り、浮かせる
        ashi(0.85, jiku, R_hiku, lp=14, rp=34),
        ashi(0.89, jiku, naka(R_hiku, R_ue, 0.3), ru_=0.12, lp=18, rp=30),
        ashi(0.97, jiku, naka(R_hiku, R_ue, 0.8), ru_=0.19, lp=22, rp=20),
        ashi(1.15, jiku, R_ue, ru_=0.2, lp=24, rp=16),
        ashi(1.35, jiku, naka(R_ue, R0, 0.5), ru_=0.18, lp=20, rp=12),
        # 回り終えて右足を踏み下ろす
        ashi(1.45, jiku, naka(R_ue, R0, 0.92), ru_=0.06, lp=12, rp=6),
        ashi(1.5, jiku, R0, lp=8),
        # 棍棒に引かれてよろけ、左足を上げて元の所へ踏み直す
        ashi(1.66, jiku, R0, lp=14),
        ashi(1.72, naka(jiku, L0, 0.35), R0, lu=0.11, lp=10),
        ashi(1.8, naka(jiku, L0, 0.9), R0, lu=0.05, lp=4),
        ashi(1.84, L0, R0),
        ashi(2.25, L0, R0),
    ]
    for _, v in ashi_keys:
        assert set(v) == {c for c in DEFAULTS if c[1] == "g" and c[0] in "lr" and len(c) == 3}

    senpu = Clip(
        "AunSenpu", 2.25, keys, utsu=0.95, fps=60, ashi=ashi_keys, furi=(0.78, 1.5), lag=dict(head=0.02),
        memo="アウンのチャージ（AunSenpu）。旋風。沈んで右足を後ろへ引き、棍棒を右の肩の後ろへ高く引いて腰と胸を右の後ろへ大きく巻いて溜める。"
        "左足を体の真下へ踏み込んで軸にし、腰 → 胸 → 腕の順に解いて棍棒を腰の高さで水平に払い、右足を浮かせてひと回りする。"
        "棍棒に引かれて上体が左へ流れ、左足を踏み直して担ぎ直す",
    )
    return [*tsujo(h, "Aun"), senpu]
