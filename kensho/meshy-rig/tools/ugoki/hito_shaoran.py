"""シャオラン（甲賀・太極拳・リーリーの口寄せ。#601）の構えのキー。hito_clips.py の SOSA_KAMAE が読む。攻撃は hito_shaoran_sosa.py。

太極拳の弓歩でない楽な立ち。後ろの右足へ重さを預け、左の掌を前へ立て、右の掌は臍の前で地面を押さえる。体は半身のまま、顔（hdyaw。体に足す
角度でなく、正面からの絶対の角度）は敵へ向け、足の前後の開きは小さくする（2026-12-25 本人「ちょっと横向いてる」）。相棒のリーリーは左肩の後ろ
（Config.luau の Otomo 節）なので、左腕は低めに置いて顔を隠さない。
"""

from hito import P
from hito_clips import kamae

# 掌の向き（指の向き, 掌の向く向き。o 外・u 上・f 前）
TATE = ((-0.1, 0.9, 0.42), (-0.25, -0.42, 0.88))  # 指を立てて掌を前へ（突き出す掌）
OSAE = ((-0.45, 0.05, 0.88), (0, -1, 0.05))  # 指を前の内へ、掌を下へ（押さえる手）
UKE = ((-0.3, 0.1, 0.94), (-0.1, 1, 0))  # 掌を上へ（受ける・すくう手）


def shaoran(h):
    M = h.mukeru
    tachi = M(P(
        {}, hyaw=-20, cyaw=-8, hx=-0.02, hz=-0.02, hy=-0.07, hpitch=2, cpitch=0, croll=2, hdyaw=0, hdpitch=-4, hdroll=-2,
        lo=0.2, lu=-0.1, lf=0.74, lelb=40, lelbz=0.2, ro=0.2, ru=-0.5, rf=0.46, relb=62, relbz=0.4,
        lgf=0.065, lgo=0.0, lgy=4, rgf=-0.065, rgo=0.02, rgy=16, lgp=6,
    ), r=OSAE, l=TATE)
    return [
        kamae(tachi, "シャオランの構え。後ろの右足へ重さを預け、左の掌を前へ立て、右の掌で臍の前を押さえて、ゆっくり息をする", iki=0.022, mune=2.0, naka=dict(lu=-0.06, ru=-0.45, lf=0.76)),
    ]
