"""弁天（雑賀・三味線・祝詞。#410）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #023）にあるのは、忍術「祝詞」・武器「三味線」・孫市から雑賀の里の管理を任されていることまで。武器は #408 の
三味線と撥。所作の記述は無いので、下の所作は武器と立場からの開発の解釈（里を預かる落ち着いた奏者。三味線の胴を右の腰に、棹を左の
肩の前へ斜めに立て、右手の撥で弾く。打つ型は撥で打ち、音の型は撥を強く振り下ろしてかき鳴らす）。

- 右手が撥の手、左手が棹を持つ手（武器の見た目はまだ忍者刀を右手に持つ）
- 秒は Config.luau の Kata 節の Kojin の KariBenten（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import furi_no_karada, kamae
from hito_fumikomi import aida, fumikaeru, fumikomu, saigo

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
BACHI = ((-0.6, -0.4, 0.69), (0, -0.87, -0.5))  # 撥を弦へ当てる右手（指は内・下・前）
SAO = ((-0.3, 0.7, 0.65), (-0.8, -0.1, -0.26))  # 棹を握る左手（指は内・上・前）
FURIAGE = ((0.2, 0.9, 0.4), (-0.95, 0.1, 0.3))  # 撥を高く振り上げた右手


def benten(h):
    M = h.mukeru
    # 弾く構えの腕: 三味線の胴を右の腰に、棹を左の肩の前へ斜めに立て、右手の撥を胴の前に置く
    hiku = dict(
        ro=-0.04, ru=-0.5, rf=0.5, relb=40, relbz=0.2,
        lo=0.2, lu=-0.18, lf=0.62, lelb=40, lelbz=0.0,
    )
    # 立ち: 里を預かる落ち着いた奏者。左足を少し前に出して背を伸ばし、三味線を弾く構えで持つ。目を伏せ気味に
    tachi = M(dict(
        hyaw=-16, cyaw=-6, hy=-0.02, hpitch=0, cpitch=-2, hdpitch=4, hdyaw=10, hdroll=-4, hroll=2,
        lgf=0.1, rgf=-0.06, lgy=-4, rgy=14,
        **hiku,
    ), r=BACHI, l=SAO)
    sugu = P(tachi, hyaw=0, cyaw=0, hdyaw=0, hdroll=0, hroll=0)
    sao = dict(lo=0.2, lu=-0.18, lf=0.62, lelb=40, lelbz=0.0)  # 撥で打つ間も棹を持ったままの左手

    # 踏み込みの距離（Config.luau の Fumikomi）÷ 脚の長さ 2.01。三味線を抱えたまま、傾きを抑えて優雅に運ぶ
    f15, f10 = 1.5 / 2.01, 1.0 / 2.01
    kuse = dict(shizumi=0.8, katamuki=0.7, kaeshi=1.2, takasa=0.11)

    # ----- 通常 1 段目（BentenBachi。0.75 秒、0.4 で当たる。前の箱 8×6）撥打ち -----
    # 撥を右の頭の上へ高く振りかぶり、左足を踏み込んで前へまっすぐ打ち下ろす。撥を前の低い所へ振り抜いて残す
    bk, ba, bn = furi_no_karada(sugu, 1, "l", fumu=0.24, shizumi=0.1, nobi=0.0)
    b_kaburi = M(P(
        bk, hyaw=-14, cyaw=-22, ro=0.4, ru=0.66, rf=0.5, relb=80, relbz=0.2, **sao,
    ), r=FURIAGE, l=SAO)
    b_ataru = M(P(
        ba, hyaw=4, cyaw=8, ro=-0.04, ru=-0.18, rf=0.93, relb=50, relbz=0.0, **sao,
    ), r=((0, -0.5, 0.86), (-1, 0, 0)), l=SAO)
    b_nuki = M(P(
        bn, hyaw=6, cyaw=14, ro=-0.1, ru=-0.6, rf=0.62, relb=40, relbz=0.0, **sao,
    ), r=((-0.2, -0.9, 0.4), (-0.95, 0.2, 0)), l=SAO)
    bachi = fumikomu("BentenBachi", 0.75, 0.4, tachi, b_kaburi, b_ataru, b_nuki, "l", susumu=f15, kuse=kuse, furi=(0.3, 0.5), memo="弁天の通常 1 段目（BentenBachi）。撥打ち。撥を右の頭の上へ高く振りかぶり、左足を踏み込んで前へまっすぐ打ち下ろし、前の低い所へ振り抜く", tsunagu=True)

    # ----- 通常 2 段目（BentenKaeshi。0.75 秒、0.35 で当たる。前の扇 半径 9・120 度）返し撥 -----
    # 低い所の撥を返して左の腰の前へ引き、右足を踏み込んで左から右へ水平に払う。右の外へ払い抜いて残す
    kk, ka, kn = furi_no_karada(sugu, -1, "r", fumu=0.22, shizumi=0.1, nobi=0.0)
    k_kaburi = M(P(
        kk, ro=-0.5, ru=-0.6, rf=0.5, relb=40, relbz=0.0, **sao,
    ), r=((-0.8, -0.2, 0.55), (0, -1, 0)), l=SAO)
    k_ataru = M(P(
        ka, ro=0.0, ru=-0.14, rf=0.96, relb=55, relbz=0.0, **sao,
    ), r=((0.2, 0, 0.98), (0, -1, 0)), l=SAO)
    k_nuki = M(P(
        kn, ro=0.64, ru=0.34, rf=0.5, relb=70, relbz=0.4, **sao,
    ), r=((0.75, 0.5, 0.45), (0.4, -0.8, 0)), l=SAO)
    kaeshi = fumikomu("BentenKaeshi", 0.75, 0.35, tachi, k_kaburi, k_ataru, k_nuki, "r", muki=-1, susumu=f10, kuse=kuse, furi=(0.25, 0.46), memo="弁天の通常 2 段目（BentenKaeshi）。返し撥。撥を返して左の腰の前へ引き、右足を踏み込んで左から右へ水平に払い、右の外へ払い抜く", mae=bachi, tsunagu=True)

    # ----- 通常 3 段目（BentenTsurune。1.6 秒、0.6 で当たる。足元の円 半径 9）弦音 -----
    # 三味線を胸の前へ高く構え直し、撥を頭の横へ振り上げて溜め、0.6 で弦へ強く振り下ろして一撥かき鳴らす（腰を落とす）。
    # 撥を振り抜いた姿で音の波を見送り、弾く構えへ戻る
    t_kamae = M(P(
        sugu, hy=-0.04, cpitch=-4, hdpitch=-4,
        ro=0.3, ru=0.4, rf=0.66, relb=80, relbz=0.2,
        lo=0.26, lu=-0.06, lf=0.66, lelb=40, lelbz=0.0,
    ), r=FURIAGE, l=SAO)
    t_naru = M(P(
        sugu, hy=-0.2, hpitch=8, cpitch=4, hdpitch=10,
        ro=-0.06, ru=-0.62, rf=0.5, relb=40, relbz=0.2,
        lo=0.26, lu=-0.06, lf=0.66, lelb=40, lelbz=0.0,
        lgo=0.08, rgo=0.08, lgy=8, rgy=16,
    ), r=BACHI, l=SAO)
    t_nuki = M(P(t_naru, hy=-0.22, ro=0.3, ru=-0.76, rf=0.3, relb=35), r=((0.3, -0.9, 0.3), (-0.9, -0.3, 0.2)), l=SAO)
    # 左足を浮かせて撥を振り上げ、足を踏み鳴らすのと一緒に弾き下ろす。音を聞くように、残す間も体をゆっくり揺らす
    t_ukasu = P(t_kamae, hx=-0.05, hy=-0.03, hroll=-4, croll=-8, cyaw=-16, hdroll=6, ru=0.48, lgf=0.12, lgu=0.11, lgp=8)
    t_fumu = P(t_naru, hx=0.04, hroll=3, croll=6, cyaw=10, lgf=0.14, rgp=20)
    t_yoin = P(t_nuki, hx=0.05, hroll=4, croll=9, cyaw=18, hdroll=-6, lgf=0.14, rgp=24)
    t_hajime = saigo(kaeshi)
    tsurune = Clip("BentenTsurune", 1.6, [
        K(0.0, t_hajime),
        K(0.14, aida(t_hajime, t_ukasu, 0.45, 0.4, 0.4), hy=-0.12),
        K(0.36, t_ukasu, lgu=0.0),
        K(0.49, t_ukasu, hy=-0.01, croll=-11, cyaw=-22, ru=0.54),
        K(0.555, aida(t_ukasu, t_fumu, 0.65, 0.5, 0.3), lgu=0.06),
        K(0.6, t_fumu),
        K(0.69, t_yoin),
        K(0.8, t_yoin, hy=-0.25, cyaw=26, ro=0.4, ru=-0.8),
        K(1.0, t_yoin, hy=-0.18, hx=0.01, croll=2, cyaw=10, hdroll=2, hdpitch=0),
        K(1.22, t_yoin, hy=-0.2, hx=-0.03, croll=-4, cyaw=2, hdroll=5, hdpitch=-4),
        K(1.34, aida(t_yoin, tachi, 0.4, 0.4, 0.4), lgu=0.05),
        K(1.46, tachi, hy=-0.07),
        K(1.6, tachi),
    ], utsu=0.6, fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), ashi=fumikaeru(t_hajime, P(t_ukasu, lgu=0.0), 0.36), memo="弁天の通常 3 段目（BentenTsurune）。弦音。三味線を胸の前へ高く構え直し、撥を頭の横へ振り上げて溜め、弦へ強く振り下ろして一撥かき鳴らす。振り抜いた姿で見送る")

    # ----- チャージ（BentenGenha。2.4 秒、1.2 で当たる。足元の円 半径 12）弦波 -----
    # 片膝をついて三味線を立て、撥で速くかき鳴らし続け（撥が上下に細かく動く）、1.2 の締めの一撥で撥を右の外の上へ大きく
    # 振り抜く（音の輪が弾ける）。振り抜いた姿を残して立つ
    def g_hiku(ue):
        return M(P(
            sugu, hy=-0.5, hz=0.04, hpitch=14, cpitch=-2, hdpitch=6,
            ro=-0.02, ru=-0.42 + ue, rf=0.52, relb=40, relbz=0.2,
            lo=0.24, lu=-0.1, lf=0.64, lelb=40, lelbz=0.0,
            lgf=0.3, rgf=-0.34, rgp=60, lgy=4, rgy=10,
        ), r=BACHI, l=SAO)

    g_nuku = M(P(
        sugu, hy=-0.46, hz=0.04, hpitch=6, cpitch=-10, hdpitch=-12,
        ro=0.78, ru=0.36, rf=0.3, relb=75, relbz=0.4,
        lo=0.24, lu=-0.1, lf=0.64, lelb=40, lelbz=0.0,
        lgf=0.3, rgf=-0.34, rgp=60, lgy=4, rgy=10,
    ), r=((0.8, 0.5, 0.3), (0, 0.5, -0.86)), l=SAO)
    g_keys = [K(0.0, tachi), K(0.3, g_hiku(0.0))]
    # 0.4 から 1.05 まで、撥を 0.1 秒ごとに上下させて速くかき鳴らす
    for i in range(7):
        g_keys.append(K(0.4 + 0.1 * i, g_hiku(0.12 if i % 2 == 0 else -0.08)))
    g_keys += [
        K(1.12, g_hiku(0.18)),
        K(1.2, g_nuku),
        K(1.3, g_nuku, ru=0.42),
        K(1.9, g_nuku, hy=-0.44, ru=0.3),
        K(2.2, tachi, hy=-0.08),
        K(2.4, tachi),
    ]
    genha = Clip("BentenGenha", 2.4, g_keys, utsu=1.2, memo="弁天のチャージ（BentenGenha）。弦波。片膝をついて三味線を立て、撥で速くかき鳴らし続け、締めの一撥で撥を右の外の上へ大きく振り抜く")

    # ----- 祝詞（BentenNorito。2.6 秒。判定なし。予備動作 2.0 の間に唱える）-----
    # 三味線をゆったり弾きながら顔を上げて祝詞を唱える（撥は大きくゆっくり、体は左右へ小さく揺れる）。唱え終えた 2.0 で撥を
    # 胸の前に止めて目を伏せ、弾く構えへ戻る
    def n_hiku(ue, yure):
        return M(P(
            tachi, hy=-0.03, hroll=yure, hdroll=-yure * 2, hdpitch=-10, cpitch=-4,
            ru=-0.5 + ue,
        ), r=BACHI, l=SAO)

    n_keys = [K(0.0, tachi)]
    for i in range(6):
        n_keys.append(K(0.25 + 0.3 * i, n_hiku(0.12 if i % 2 == 0 else -0.1, 3 if i % 2 == 0 else -3)))
    n_keys += [
        K(2.0, tachi, hdpitch=12, hy=-0.05),
        K(2.3, tachi, hdpitch=10),
        K(2.6, tachi),
    ]
    norito = Clip("BentenNorito", 2.6, n_keys, memo="弁天の祝詞（BentenNorito）。三味線をゆったり弾きながら顔を上げて祝詞を唱え、体を左右へ小さく揺らす。唱え終えて撥を止め、目を伏せる")

    # ----- 乱舞（BentenRanbu。5.8 秒。2.0 から 0.3 秒おきに 6 回。半径 20 の円）弁財天の調べ -----
    # 三味線を頭の上へ掲げて溜め（撥も高く）、構え直して乱れ弾きで 0.3 秒ごとに撥を大きく振り下ろし（体を左右へ振って
    # 弾く）、3.5 の最後の一撥で撥を右の外の上へ振り抜いて決める。振り抜いた姿を残し、弾く構えへ戻って一礼する
    r_kakage = M(P(
        sugu, hy=-0.02, hpitch=-4, cpitch=-10, hdpitch=-16,
        ro=0.34, ru=0.72, rf=0.5, relb=80, relbz=0.2,
        lo=0.4, lu=0.7, lf=0.46, lelb=80, lelbz=0.2,
        lgp=20, rgp=20,
    ), r=FURIAGE, l=((0.1, 0.95, 0.3), (0.95, -0.1, 0)))

    def r_furu(muki, ue):
        return M(P(
            sugu, hyaw=muki * 14, cyaw=muki * 12, hy=-0.16, hpitch=6, hdpitch=0,
            ro=0.1 + (0.2 if ue > 0 else 0.0), ru=-0.6 + ue, rf=0.5 + (0.1 if ue > 0 else 0.0), relb=50 + ue * 40, relbz=0.2,
            lo=0.26, lu=-0.06, lf=0.66, lelb=40, lelbz=0.0,
            lgo=0.1, rgo=0.1, lgy=10, rgy=16,
        ), r=FURIAGE if ue > 0.5 else BACHI, l=SAO)

    r_kime = M(P(
        sugu, hy=-0.12, hpitch=2, cpitch=-10, hdpitch=-12,
        ro=0.8, ru=0.36, rf=0.3, relb=75, relbz=0.4,
        lo=0.26, lu=-0.06, lf=0.66, lelb=40, lelbz=0.0,
        lgo=0.1, rgo=0.1, lgy=10, rgy=16,
    ), r=((0.8, 0.5, 0.3), (0, 0.5, -0.86)), l=SAO)
    r_rei = M(P(tachi, hy=-0.06, hpitch=14, cpitch=10, hdpitch=16), r=BACHI, l=SAO)
    r_keys = [
        K(0.0, tachi),
        K(0.4, r_kakage),
        K(1.2, r_kakage, hy=0.0, cpitch=-12),
        K(1.6, r_furu(0, 0.9)),
        K(1.85, r_furu(0, 1.0)),
    ]
    # 2.0 から 0.3 秒おきに 5 回: 当たりで撥を振り下ろし、間で振り上げる。体を左右へ交互に振る
    for i in range(5):
        t = 2.0 + 0.3 * i
        muki = 1 if i % 2 == 0 else -1
        r_keys.append(K(t, r_furu(muki, 0.0)))
        r_keys.append(K(t + 0.16, r_furu(-muki, 0.9)))
    r_keys += [
        K(3.5, r_kime),
        K(3.62, r_kime, ru=0.42),
        K(4.4, r_kime, hy=-0.1, ru=0.3),
        K(4.9, tachi),
        K(5.3, r_rei),
        K(5.8, tachi),
    ]
    ranbu = Clip("BentenRanbu", 5.8, r_keys, utsu=[2.0 + 0.3 * i for i in range(6)], memo="弁天の乱舞（BentenRanbu）。弁財天の調べ。三味線を頭の上へ掲げて溜め、構え直して乱れ弾きで撥を大きく振り下ろし続け、最後の一撥で撥を右の外の上へ振り抜いて決める。一礼する")

    k = kamae(tachi, "弁天の構え。左足を少し前に出して背を伸ばし、三味線の胴を右の腰に、棹を左の肩の前へ斜めに立てて持つ。目を伏せ気味に、腰を小さく揺らす", length=3.2, iki=0.01, mune=1.0, naka=dict(hroll=-1, hdroll=2))
    return [bachi, kaeshi, tsurune, genha, norito, ranbu, k]
