"""甲賀3 の敵として出る、伊賀の人物の無双乱舞の動きのキー（#696）。hito_clips.py の人物の関数から呼ばれる（紫苑は hito_shion.py）。

- 体は動かず、その場で出す。上忍なので、跳ぶ・踏み鳴らす・回るで重さを出す（浮いたままにしない）
- 予兆の間に「何をしてくるか」が後ろのカメラから読める姿を 1 つ置く: 餡音は串を天へ突き上げる（上から降る）、結は扇子を掲げてから
  低く巻き込む（まわりを回る）
- 秒は Config.luau の Kata 節の MikataKojin（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import MAE_SHITA, SOTO_SHITA, UE_MAE, UE_UCHI, mawaru


def yui_ranbu(h, tachi):
    """結の乱舞（YuiRanbu。6.2 秒。1.8・3.0・4.2 で当たる）花の渦。扇子を高く掲げてつま先で伸び上がり、低く沈んで右の後ろへ
    巻き込み、扇子を水平に大きく振るいながら 3 回舞う。振るたびに深く沈み、間で伸び上がる。最後は正面で両腕を開いて見得を切る"""
    M = h.mukeru
    ageru = M(P(
        tachi, hy=-0.1, hpitch=2, hdpitch=-4, cyaw=-14,
        ro=0.1, ru=0.1, rf=0.8, relb=60, relbz=0.0,
        lo=0.6, lu=-0.4, lf=0.3, lelb=30, lelbz=0.3,
    ), r=((0, 0.95, 0.3), (0, -0.3, 0.95)), l=SOTO_SHITA)
    kakageru = M(P(
        tachi, hy=0.05, hpitch=-5, cpitch=-10, hdpitch=-16,
        ro=0.24, ru=0.93, rf=0.14, relb=75, relbz=0.2,
        lo=0.7, lu=-0.5, lf=0.1, lelb=40, lelbz=0.4,
        lgp=30, rgp=30, lgf=0.05, rgf=-0.05,
    ), r=((0, 1, 0.1), (0, -0.1, 1)), l=SOTO_SHITA)
    # 低く沈み、扇子を右の後ろへ引いて巻き込む（左手は前へ）
    makikomu = M(P(
        tachi, hy=-0.3, hyaw=-24, cyaw=-44, hpitch=14, cpitch=8, hdyaw=40, hdpitch=-6,
        ro=0.74, ru=-0.24, rf=-0.42, relb=40, relbz=0.4,
        lo=-0.1, lu=-0.1, lf=0.86, lelb=40, lelbz=0.0,
        lgo=0.12, rgo=0.18, lgf=0.2, rgf=-0.24, lgy=0, rgy=30, rgp=20,
    ), r=((0.75, 0.25, -0.6), (0.5, -0.2, 0.84)), l=MAE_SHITA)

    def furu(spin, takasa=-0.24):
        # 扇子を外の前へ伸ばし切って、水平に薙ぐ。左腕は反対の後ろへ伸ばして釣り合う
        return M(P(
            tachi, hy=takasa, hyaw=10, cyaw=14, hpitch=8, cpitch=2, croll=-6, hdpitch=-4, spin=spin,
            ro=0.62, ru=0.04, rf=0.74, relb=40, relbz=0.3,
            lo=0.86, lu=0.1, lf=-0.36, lelb=40, lelbz=0.4,
            lgo=0.16, rgo=0.2, lgf=0.18, rgf=-0.2, lgy=6, rgy=26, rgp=26, lgp=8,
        ), r=((0.7, 0.35, 0.62), (-0.55, -0.2, 0.8)), l=((0.9, 0.05, -0.4), (0, -1, 0)))

    # 回っている間は足を体の軸の近くへそろえる（開いたまま回ると、足が地面を大きく滑る）
    soroe = dict(lgo=0.03, rgo=0.03, lgf=0.06, rgf=-0.06)
    # 振った直後は後ろの右足から寄せる（両足を一度に寄せると、2 つとも地面から浮く）
    yoseru = dict(rgo=0.03, rgf=-0.06)

    def mau(spin, takasa=0.05):
        # つま先で伸び上がって回る姿。扇子は頭の上、左腕は肩の高さで外へ
        return M(P(
            tachi, hy=takasa, hpitch=-3, cpitch=-6, hdpitch=-8, spin=spin,
            ro=0.46, ru=0.82, rf=0.2, relb=70, relbz=0.3,
            lo=0.9, lu=-0.02, lf=0.12, lelb=50, lelbz=0.3,
            lgp=36, rgp=36, lgf=0.05, rgf=-0.05, lgo=0.02, rgo=0.02,
        ), r=((0.25, 0.95, 0.1), (0, -0.1, 1)), l=SOTO_SHITA)

    def shizumu(spin):
        # 次の振りの前に沈み、扇子を右の腰の後ろへ下ろす
        return M(P(
            tachi, hy=-0.22, hyaw=-14, cyaw=-34, hpitch=10, cpitch=6, hdyaw=16, hdpitch=-4, spin=spin,
            ro=0.82, ru=-0.1, rf=-0.2, relb=40, relbz=0.4,
            lo=0.4, lu=0.0, lf=0.76, lelb=40, lelbz=0.2,
            **soroe, lgp=10, rgp=24, rgy=10,
        ), r=((0.9, 0.2, -0.2), (0.2, -0.2, 0.95)), l=MAE_SHITA)

    kime = M(P(
        tachi, hy=-0.2, hz=0.03, hpitch=4, cpitch=-8, hdpitch=-8, cyaw=6, spin=1080,
        ro=0.84, ru=0.46, rf=0.1, relb=40, relbz=0.4,
        lo=0.86, lu=-0.24, lf=0.34, lelb=40, lelbz=0.4,
        lgo=0.14, rgo=0.22, lgf=0.16, rgf=-0.16, lgy=14, rgy=30, rgp=18,
    ), r=((0.75, 0.65, 0.05), (-0.05, 0, 1)), l=SOTO_SHITA)
    keys = [
        K(0.0, tachi),
        K(0.3, ageru),
        K(0.68, kakageru),
        K(1.0, kakageru, hy=0.03, ru=0.9),
        K(1.36, makikomu),
        K(1.58, makikomu, hy=-0.33, cyaw=-48),
        K(1.8, furu(40)),
        K(2.02, furu(130, -0.12), ru=0.2, **yoseru),
        K(2.4, mau(240)),
        K(2.8, shizumu(345)),
        K(3.0, furu(420)),
        K(3.22, furu(510, -0.12), ru=0.2, **yoseru),
        K(3.6, mau(620)),
        K(4.0, shizumu(725)),
        K(4.2, furu(800, -0.3)),
        K(4.42, furu(930, -0.16), ru=0.24, **yoseru),
        K(4.72, kime, hy=-0.24),
        K(5.36, kime, hy=-0.18, ru=0.42, lu=-0.28),
        K(6.2, mawaru(tachi, 1080)),
    ]
    return Clip("YuiRanbu", 6.2, keys, utsu=[1.8, 3.0, 4.2], fps=60, furi=(1.6, 4.6), memo="結の乱舞（YuiRanbu）。花の渦。扇子を高く掲げて伸び上がり、低く沈んで右の後ろへ巻き込み、扇子を水平に大きく振るいながら 3 回舞う。振るたびに沈み、間で伸び上がる。最後は正面で両腕を開いて見得を切る")


def anne_ranbu(h, tachi):
    """餡音の乱舞（AnneRanbu。7.6 秒。印は 1.5 から 0.8 秒おきに 5 回出て、串はその 0.85 秒後に落ちる）団子の雨。担いだ串を頭の上で
    振り回してから、高く跳んで天へ突き上げる。その後は、串が落ちる拍に合わせて、足を踏み鳴らしながら串を上から下へ振り下ろす
    （左右の腰を替えて 4 回、最後は両手）。手でたたく動きに合わせて空から降る、と読ませる"""
    M = h.mukeru
    sugu = P(tachi, hx=0.0, hroll=0, croll=0, hdroll=0)
    shizumu = M(P(
        sugu, hy=-0.32, hpitch=16, cpitch=6, hdpitch=0,
        ro=0.36, ru=-0.4, rf=0.56, relb=50, relbz=0.0,
        lo=0.2, lu=-0.46, lf=0.5, lelb=50, lelbz=0.0,
        lgo=0.1, rgo=0.12, lgp=6, rgp=6,
    ), r=UE_UCHI, l=UE_UCHI)
    mawasu = M(P(
        sugu, hy=-0.06, hroll=6, croll=6, hdpitch=-12, cyaw=-20,
        ro=0.6, ru=0.76, rf=0.0, relb=70, relbz=0.4,
        lo=0.8, lu=-0.1, lf=0.2, lelb=30, lelbz=0.7,
        lgo=0.12, rgo=0.12,
    ), r=((0.6, 0.6, -0.5), (0, -0.6, 0.8)), l=SOTO_SHITA)
    # 天へ突き上げる（跳んだ頂点。右腕と串が一直線に上、左腕は下へ伸ばし、片膝を上げる）
    ten = M(P(
        sugu, hy=0.4, hpitch=-6, cpitch=-12, croll=-6, hdpitch=-22,
        ro=0.12, ru=0.97, rf=0.08, relb=80, relbz=0.3,
        lo=0.5, lu=-0.8, lf=-0.1, lelb=30, lelbz=0.8,
        lgu=0.72, lgf=0.2, lgp=20, rgu=0.4, rgf=-0.1, rgp=60,
    ), r=UE_UCHI, l=((0.5, -0.85, 0), (-0.8, -0.5, 0)))
    chakuchi = M(P(
        sugu, hy=-0.22, hpitch=6, cpitch=-6, hdpitch=-14,
        ro=0.16, ru=0.95, rf=0.1, relb=80, relbz=0.3,
        lo=0.7, lu=-0.5, lf=0.2, lelb=30, lelbz=0.7,
        lgo=0.18, rgo=0.18, lgf=0.06, rgf=-0.06, lgy=14, rgy=18,
    ), r=UE_UCHI, l=SOTO_SHITA)

    def ageru(muki):
        # 串を頭の上へ振り上げ、片足（muki が 1 なら左）を高く上げる
        ashi = dict(lgu=0.42, lgf=0.18, lgp=24, rgo=0.04) if muki > 0 else dict(rgu=0.42, rgf=0.18, rgp=24, lgo=0.04)
        return M(P(
            sugu, hy=0.04, hx=-0.05 * muki, hroll=-6 * muki, croll=5 * muki, hdroll=8 * muki, hpitch=-3, cpitch=-8, hdpitch=-10,
            ro=0.34, ru=0.9, rf=0.16, relb=75, relbz=0.3,
            lo=0.84, lu=0.24, lf=0.1, lelb=30, lelbz=0.7, **ashi,
        ), r=UE_MAE, l=SOTO_SHITA)

    def tataku(muki):
        # 踏み鳴らして、串を前へ振り下ろす（先は膝の高さで前。地面には入れない）
        ashi = dict(lgf=0.26, rgf=-0.14, rgp=20) if muki > 0 else dict(rgf=0.26, lgf=-0.14, lgp=20)
        return M(P(
            sugu, hy=-0.24, hx=0.05 * muki, hroll=6 * muki, hz=0.05, hpitch=16, cpitch=10, hdroll=-6 * muki, hdpitch=-4,
            ro=0.06, ru=-0.16, rf=0.92, relb=50, relbz=0.0,
            lo=0.84, lu=-0.1, lf=-0.4, lelb=30, lelbz=0.8,
            lgo=0.16, rgo=0.16, lgy=14, rgy=18, **ashi,
        ), r=((0.05, -0.3, 0.95), (0, -0.95, -0.3)), l=SOTO_SHITA)

    dai = M(P(
        sugu, hy=0.36, hpitch=-8, cpitch=-12, hdpitch=-12,
        ro=0.06, ru=0.94, rf=0.18, relb=80, relbz=0.2,
        lo=0.06, lu=0.9, lf=0.2, lelb=80, lelbz=0.2,
        lgu=0.56, rgu=0.5, lgf=0.1, rgf=-0.14, lgp=40, rgp=50,
    ), r=UE_UCHI, l=UE_UCHI)
    shita = ((0, -0.7, 0.7), (-1, 0, 0))
    oroshi = M(P(
        sugu, hy=-0.32, hz=0.04, hpitch=26, cpitch=16, hdpitch=0,
        ro=-0.2, ru=-0.36, rf=0.82, relb=40, relbz=0.0,
        lo=-0.2, lu=-0.32, lf=0.78, lelb=40, lelbz=0.0,
        lgo=0.2, rgo=0.2, rgf=0.0, lgy=20, rgy=24, lgp=14, rgp=14,
    ), r=shita, l=shita)
    haneoki = M(P(
        tachi, hy=0.1, hdroll=8, hdpitch=-6,
        ro=0.4, ru=0.8, rf=0.26, relb=75, lgu=0.15, rgu=0.15, lgp=30, rgp=30,
    ), r=UE_MAE)
    keys = [
        K(0.0, tachi),
        K(0.26, shizumu, hy=-0.2),
        K(0.5, mawasu),
        K(0.72, mawasu, cyaw=24, ro=0.3, rf=0.34, hroll=-6, croll=-6),
        K(0.98, shizumu),
        K(1.1, shizumu, hy=-0.36),
        K(1.28, ten),
        K(1.42, ten, hy=0.38),
        K(1.58, chakuchi),
        K(1.8, chakuchi, hy=-0.18),
    ]
    # 串が落ちる拍（2.35 から 0.8 秒おき）。4 回は片手、5 回目は跳んで両手
    for i in range(4):
        muki = 1 if i % 2 == 0 else -1
        at = 2.35 + 0.8 * i
        keys += [K(at - 0.3, ageru(muki)), K(at - 0.16, ageru(muki), hy=0.06, ru=0.93), K(at, tataku(muki)), K(at + 0.14, tataku(muki), hy=-0.27)]
    keys += [
        K(5.18, shizumu),
        K(5.36, dai),
        K(5.46, dai, hy=0.3),
        K(5.55, oroshi),
        K(5.68, oroshi, hy=-0.35),
        K(6.3, oroshi, hy=-0.31, hdpitch=-4),
        K(6.66, haneoki),
        K(6.86, tachi, hy=-0.12, hdroll=6),
        K(7.2, tachi, hdroll=-10, hy=-0.02),
        K(7.6, tachi),
    ]
    return Clip("AnneRanbu", 7.6, keys, fps=60, memo="餡音の乱舞（AnneRanbu）。団子の雨。担いだ串を頭の上で振り回し、高く跳んで天へ突き上げる。その後は、串が落ちる拍に合わせて、左右の足を交互に踏み鳴らしながら串を振り下ろし、最後は跳んで両手で叩き下ろす")
