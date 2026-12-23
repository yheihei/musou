"""ネム（甲賀・絵筆・動植綵絵。#600）の構えのキー。hito_clips.py の KOGA が読む。攻撃は hito_nemu_sosa.py。

公式（NINJAMCP #026）にあるのは、忍術「動植綵絵」・武器「絵筆」・自由気ままな人柄・猫の耳と尾まで。所作の記述は無いので、下の所作は
そこからの開発の解釈（片足に体を預けて気ままに立ち、筆先を外の上へ遊ばせる。技の終わりに筆をくるりと回す）。

絵筆は指の続きに持つ（Buki.luau の boneMigi の Efude。筆先の向き = 指の向き）。腕が短く頭が大きい体なので、頭の上へ上げる手は外へ開く。
"""

from hito import P
from hito_clips import kamae

# 握った左の拳を腰に当てる（肘を外へ張る）
KOSHI_KOBUSHI = ((-0.5, -0.5, 0.7), (-1, 0, -0.2))


def nemu(h):
    M = h.mukeru
    # 立ち: 左足へ体を預けて腰を横へ抜き、右の筆を顔の外で立て、左の拳を腰に当てる。首を少しかしげる
    tachi = M(P(
        {}, hyaw=-14, cyaw=-6, hx=0.04, hy=-0.03, hroll=-3, hpitch=-2, cpitch=-2, croll=4, hdpitch=-3, hdroll=5,
        ro=0.5, ru=-0.24, rf=0.6, relb=48, relbz=0.2, lo=0.5, lu=-0.62, lf=0.02, lelb=85, lelbz=0.7,
        lgf=0.06, lgy=6, rgf=-0.08, rgy=28, rgo=0.05, rgp=14,
    ), r=((0.3, 0.86, 0.4), (-0.9, 0.3, 0.1)), l=KOSHI_KOBUSHI)
    return [
        kamae(tachi, "ネムの構え。左足に体を預けて腰を抜き、筆先を外の上へ遊ばせて左の拳を腰に当て、首をかしげて立つ", iki=0.018, naka=dict(hdroll=-2, rws=tachi["rws"] * 0.4, croll=2)),
    ]
