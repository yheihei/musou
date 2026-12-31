"""甲賀3 の敵として出る、伊賀の人物の無双乱舞の動きのキー（#696。令は #697）。hito_clips.py の人物の関数から呼ばれる（紫苑は hito_shion.py）。

- 体は動かず、その場で出す。上忍なので、跳ぶ・踏み鳴らす・回るで重さを出す（浮いたままにしない）
- 予兆の間に「何をしてくるか」が後ろのカメラから読める姿を 1 つ置く: 餡音は串を天へ突き上げる（上から降る）、結は扇子を掲げてから
  低く巻き込む（まわりを回る）。令は匕首を捧げて膝をつき、祈る（最後の大技）
- 秒は Config.luau の Kata 節の MikataKojin（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import MAE_SHITA, SOTO_SHITA, UE_MAE, UE_UCHI, mawaru, sakate
from hito_fumikomi import aida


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


def rei_ranbu(h, tachi):
    """令の乱舞（ReiRanbu。12.9 秒）人身御供。匕首を両手で捧げ、天へ掲げてから片膝をついて祈る。2.4 に匕首を地へ突き立てて棘を呼び
    （0.8 秒おきに 4 回。空いた左手を振るたびに咲く）、抜き上げて天を指し、降る串に合わせて 3 回突き下ろす（6.05 から 0.8 秒おき）。
    両腕で身を抱いて溜め、9.3 と 10.5 に開いて花の渦を放つ。判定の終わり（10.7。代償の時刻）に力が抜けて膝が落ち、匕首にすがる"""
    M = h.mukeru
    sasage = ((0.1, 0.35, 1), (0, 1, -0.35))  # 捧げる左手（指は前、掌は上）
    mune = ((-1, 0.35, 0), (0, 0, -1))  # 胸に当てた手（指は内、掌は体へ）
    chi_saki = sakate((0.0, -1, 0.12), (-0.1, 0.12, 1))  # 切っ先を地へ
    mae_ue = sakate((0.1, 0.6, 1), (0, 1, -0.5))  # 両手で振りかぶる時の切っ先（前の上。後ろへ向けると頭を通る）
    hiza = -0.56  # 後ろへ引いて膝をついた右足（つま先を立てる）
    tsuki = dict(rgf=hiza, rgu=0.0, rgp=62, rgy=tachi["rgy"])
    mawari = dict(rgf=(tachi["rgf"] + hiza) / 2, rgu=0.14, rgp=26, rgy=tachi["rgy"])

    # ----- 祈り -----
    # 匕首を横たえ、両手で額の前へ捧げる
    sasageru = M(P(
        tachi, hy=-0.02, hyaw=0, cyaw=0, hpitch=2, cpitch=4, hdpitch=8,
        ro=-0.16, ru=0.2, rf=0.6, relb=70, relbz=0.0,
        lo=-0.12, lu=0.12, lf=0.6, lelb=70, lelbz=0.0,
    ), r=sakate((-1, 0.05, 0.12), (0, 0.8, 0.6)), l=sasage)
    # 天へ掲げて伸び上がる
    kakageru = M(P(
        sasageru, hy=0.05, hpitch=-4, cpitch=-14, hdpitch=-18,
        ro=0.0, ru=0.86, rf=0.32, relb=80, relbz=0.2,
        lo=0.04, lu=0.8, lf=0.34, lelb=80, lelbz=0.2,
        lgp=22, rgp=26,
    ), r=sakate((-1, 0.1, 0.1), (0, 0.8, 0.6)), l=sasage)
    # 片膝をついて、匕首を立てて握り込み、頭を垂れる
    inoru = M(P(
        tachi, hyaw=0, cyaw=0, hy=-0.52, hz=-0.2, hpitch=12, cpitch=12, hdpitch=22,
        ro=-0.3, ru=0.02, rf=0.42, relb=45, relbz=0.0,
        lo=-0.34, lu=-0.02, lf=0.46, lelb=45, lelbz=0.0,
        **tsuki,
    ), r=chi_saki, l=UE_UCHI)
    # 匕首を頭の上へ振り上げる（膝はついたまま）
    furiage = M(P(
        inoru, hy=-0.36, hz=-0.22, hpitch=-4, cpitch=-14, hdpitch=-10,
        ro=0.02, ru=0.88, rf=0.3, relb=85, relbz=0.2,
        lo=-0.06, lu=0.84, lf=0.32, lelb=85, lelbz=0.2,
    ), r=mae_ue, l=UE_UCHI)

    # ----- 棘 -----
    # 地へ突き立てる
    tsukitate = M(P(
        inoru, hy=-0.57, hz=-0.1, hpitch=32, cpitch=22, hdpitch=-6,
        ro=-0.14, ru=-0.66, rf=0.6, relb=50, relbz=0.0,
        lo=-0.2, lu=-0.6, lf=0.62, lelb=50, lelbz=0.0,
    ), r=chi_saki, l=MAE_SHITA)
    # 左手を身へ引き寄せる / 咲かせる向きへ振る（右手は匕首を握ったまま）
    tameru = M(P(
        tsukitate, hy=-0.6, cyaw=-12, cpitch=26, hdpitch=0,
        lo=-0.2, lu=-0.4, lf=0.4, lelb=60, lelbz=0.0,
    ), r=chi_saki, l=mune)
    saku1 = M(P(
        tsukitate, hy=-0.53, cyaw=18, cpitch=12, hdpitch=-12,
        lo=0.62, lu=-0.1, lf=0.7, lelb=30, lelbz=0.3,
    ), r=chi_saki, l=((0.5, 0.4, 0.8), (0.2, 0.9, -0.4)))
    saku2 = M(P(
        tsukitate, hy=-0.5, cyaw=30, cpitch=6, hdyaw=-16, hdpitch=-14,
        lo=0.92, lu=0.3, lf=0.0, lelb=30, lelbz=0.5,
    ), r=chi_saki, l=((0.9, 0.5, 0), (0.3, -0.4, 0.8)))
    # 両手で握り直して沈み、抜き上げて立つ（右腕は頭の横の外、切っ先は上。手の角度は ReiKaeshi の振り抜きと同じ）
    nigiru = M(P(tsukitate, hy=-0.61, hpitch=36, cpitch=26, hdpitch=4), r=chi_saki, l=MAE_SHITA)
    nukiage = M(P(
        tachi, hy=0.05, hyaw=6, cyaw=10, hpitch=-6, cpitch=-12, croll=-4, hdpitch=-16,
        ro=0.8, ru=0.5, rf=0.2, relb=85, relbz=0.3, rtw=-90, rwf=-14, rws=30,
        lo=0.66, lu=-0.5, lf=-0.1, lelb=30, lelbz=0.8,
        lgp=20, rgp=30,
    ), l=SOTO_SHITA)

    # ----- 串 -----
    # 空いた左手を天へ伸ばして串を呼ぶ（顔も天へ）。右の匕首は外へ開いて残す
    ten = M(P(
        nukiage, hy=0.0, hyaw=-4, cyaw=-10, croll=8, hpitch=-5, cpitch=-14, hdpitch=-24,
        ro=0.86, ru=0.16, rf=0.1,
        lo=0.2, lu=0.95, lf=0.16, lelb=80, lelbz=0.2, lgp=0, rgp=8,
    ), l=UE_MAE)

    def ageru(muki):
        # 逆手の匕首を頭の上へ振りかぶり、片足（muki が 1 なら左）を上げる（突き下ろす時に踏み鳴らす）
        ashi = dict(lgu=0.34, lgp=20, rgp=8) if muki > 0 else dict(rgu=0.34, rgp=20, lgp=8)
        return M(P(
            tachi, hy=0.02, hx=0.03 * muki, hroll=-4 * muki, hyaw=-10 * muki, cyaw=-18 * muki, hpitch=-3, cpitch=-10, hdpitch=-10,
            ro=0.3, ru=0.86, rf=0.1, relb=80, relbz=0.3,
            lo=0.4, lu=0.1, lf=0.74, lelb=40, lelbz=0.2, **ashi,
        ), r=sakate((0.1, 0.2, -1), (0, 1, 0.2)), l=MAE_SHITA)

    def tsuku(muki):
        # 膝を落として、匕首を前の下へ突き下ろす。左腕は後ろへ引く
        return M(P(
            tachi, hy=-0.28, hx=0.03 * muki, hyaw=12 * muki, cyaw=24 * muki, hroll=5 * muki, croll=6 * muki, hpitch=16, cpitch=12, hdpitch=-6,
            ro=0.3 if muki > 0 else -0.3, ru=-0.24, rf=0.84, relb=55, relbz=0.0,
            lo=0.66, lu=-0.36, lf=-0.4, lelb=30, lelbz=1.0,
        ), r=sakate((-0.1, -0.86, 0.45), (0, 0.4, 0.9)), l=SOTO_SHITA)

    dai = M(P(
        tachi, hy=0.07, hyaw=0, cyaw=0, hpitch=-6, cpitch=-14, hdpitch=-14,
        ro=0.0, ru=0.92, rf=0.2, relb=85, relbz=0.2,
        lo=-0.04, lu=0.88, lf=0.22, lelb=85, lelbz=0.2, lgp=26, rgp=30,
    ), r=mae_ue, l=UE_UCHI)
    oroshi = M(P(
        tachi, hy=-0.36, hz=0.03, hyaw=0, cyaw=0, hpitch=26, cpitch=18, hdpitch=-4,
        ro=-0.16, ru=-0.46, rf=0.78, relb=50, relbz=0.0,
        lo=-0.2, lu=-0.42, lf=0.78, lelb=50, lelbz=0.0,
    ), r=chi_saki, l=MAE_SHITA)

    # ----- 渦 -----
    # もう一度、胸の前に匕首を立てて祈る
    gassho = M(P(
        tachi, hy=0.0, hyaw=0, cyaw=0, hpitch=2, cpitch=2, hdpitch=16,
        ro=-0.3, ru=-0.02, rf=0.46, relb=60, relbz=0.0,
        lo=-0.34, lu=-0.04, lf=0.5, lelb=60, lelbz=0.0,
    ), r=chi_saki, l=UE_UCHI)
    # 両腕を交差させて身を抱き、沈む
    daku = M(P(
        tachi, hy=-0.3, hyaw=0, cyaw=-10, hpitch=16, cpitch=20, hdpitch=20,
        ro=-0.62, ru=-0.12, rf=0.36, relb=50, relbz=0.0,
        lo=-0.6, lu=-0.2, lf=0.42, lelb=50, lelbz=0.0,
    ), r=sakate((-0.6, -0.7, 0.2), (-0.8, 0.5, 0.2)), l=mune)
    # 両腕を開いて放つ
    hanatsu = M(P(
        tachi, hy=0.0, hyaw=0, cyaw=6, hpitch=-4, cpitch=-16, hdpitch=-14,
        ro=0.95, ru=0.1, rf=0.12, relb=50, relbz=0.4,
        lo=0.95, lu=0.1, lf=0.12, lelb=50, lelbz=0.4, lgp=14, rgp=20,
    ), r=sakate((0.5, -0.8, 0.1), (0.8, 0.5, 0.1)), l=((0.9, 0.3, 0.3), (0, 0.4, 0.9)))
    hanatsu2 = M(P(
        hanatsu, hy=0.06, cyaw=0, hpitch=-8, cpitch=-20, hdpitch=-22,
        ro=0.72, ru=0.66, rf=0.0, lo=0.72, lu=0.66, lf=0.0, lgp=26, rgp=30,
    ), r=sakate((0.7, 0.5, -0.4), (0.5, -0.8, 0)), l=((0.6, 0.8, 0), (0, 0, 1)))

    # ----- 代償 -----
    # 胸を突かれたように身が折れる
    oreru = M(P(
        tachi, hy=-0.2, hyaw=0, cyaw=-6, hpitch=18, cpitch=24, hdpitch=16,
        ro=0.3, ru=-0.5, rf=0.4, relb=50, relbz=0.2,
        lo=-0.4, lu=-0.24, lf=0.34, lelb=50, lelbz=0.0,
        **mawari,
    ), r=sakate((0.1, -0.9, 0.4), (0, 0.4, 0.9)), l=mune)
    # 膝をつき、突き立てた匕首にすがって頭を垂れる。左手は胸
    sugaru = M(P(
        inoru, hy=-0.6, hz=-0.12, hpitch=30, cpitch=28, hdpitch=30, cyaw=-8,
        ro=-0.02, ru=-0.42, rf=0.66, relb=60, relbz=0.0,
        lo=-0.42, lu=-0.3, lf=0.3, lelb=50, lelbz=0.0,
    ), r=chi_saki, l=mune)
    okiru = P(aida(sugaru, tachi, 0.5, 0.45, 0.4), **mawari)
    keys = [
        K(0.0, tachi),
        K(0.42, sasageru),
        K(0.9, kakageru),
        K(1.08, kakageru, hy=0.03),
        K(1.26, aida(kakageru, inoru, 0.5, 0.45, 0.45), **mawari),
        K(1.46, inoru, hy=-0.56),
        K(1.66, inoru),
        K(2.0, inoru, hy=-0.55, cpitch=17, hdpitch=28),
        K(2.22, furiage),
        K(2.3, furiage, hy=-0.35, cpitch=-17),
        K(2.4, tsukitate),
        K(2.54, tsukitate, hy=-0.6, cpitch=26),
        K(2.96, tameru),
        K(3.2, saku1),
        K(3.36, saku1, cyaw=21, lu=-0.06),
        K(3.76, tameru, cyaw=-15),
        K(4.0, saku2),
        K(4.16, saku2, cyaw=33, lu=0.34),
        K(4.52, nigiru),
        K(4.64, nigiru, hy=-0.63),
        K(4.72, aida(nigiru, nukiage, 0.5, 0.4, 0.35), **mawari),
        K(4.8, nukiage),
        K(4.98, nukiage, hy=0.07, ru=0.54),
        K(5.24, ten),
        K(5.5, ten, hy=-0.02, hdpitch=-26),
        K(5.78, ageru(1)),
        K(5.92, ageru(1), hy=0.04, cpitch=-13),
        K(6.05, tsuku(1)),
        K(6.19, tsuku(1), hy=-0.31),
        K(6.58, ageru(-1)),
        K(6.72, ageru(-1), hy=0.04, cpitch=-13),
        K(6.85, tsuku(-1)),
        K(6.99, tsuku(-1), hy=-0.31),
        K(7.38, dai),
        K(7.52, dai, hy=0.09, cpitch=-17),
        K(7.65, oroshi),
        K(7.8, oroshi, hy=-0.4),
        K(8.02, oroshi, hy=-0.36, hdpitch=0),
        K(8.4, gassho),
        K(8.66, gassho, hy=0.02, hdpitch=20),
        K(9.0, daku),
        K(9.16, daku, hy=-0.34, cpitch=24),
        K(9.3, hanatsu),
        K(9.46, hanatsu, hy=0.03, ru=0.16, lu=0.16, cpitch=-19),
        K(9.76, hanatsu, hy=-0.06, ru=0.02, lu=0.02, cpitch=-8, hdpitch=-6),
        K(10.2, daku),
        K(10.36, daku, hy=-0.34, cpitch=24),
        K(10.5, hanatsu2),
        K(10.7, hanatsu2, hy=0.08, cpitch=-22),
        K(10.86, oreru),
        K(11.04, sugaru),
        K(11.16, sugaru, hy=-0.64, cpitch=33, hdpitch=36),
        K(11.5, sugaru),
        K(11.8, sugaru, hy=-0.625, cpitch=32, hdpitch=33),
        K(12.1, sugaru, hy=-0.59, cpitch=25, hdpitch=24),
        K(12.5, okiru),
        K(12.9, tachi),
    ]
    return Clip("ReiRanbu", 12.9, keys, utsu=[2.4, 3.2, 4.0, 4.8, 9.3, 10.5], fps=30, furi=(2.3, 7.7), memo="令の乱舞（ReiRanbu）。人身御供。匕首を両手で捧げて天へ掲げ、片膝をついて祈る。匕首を地へ突き立てて棘を咲かせ、抜き上げて天を指し、降る串に合わせて 3 回突き下ろす。両腕で身を抱いて溜め、2 度開いて花の渦を放つ。終わりに力が抜けて膝が落ち、匕首にすがる")
