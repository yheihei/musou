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

    # ----- チャージ（BentenGenha。2.4 秒、1.2 で当たる。前へ飛ぶ直線の音の波 長さ 26・幅 8・速さ 65）弦波 -----
    # 右足を上げて後ろへ引き、片膝をついて三味線を抱え込む。撥で弦をかき鳴らし（0.15 秒ごとに弾き下ろす。Enshutsu の粒と同じ間）、
    # 撥の振れと頭の拍を次第に大きくしながら背を起こしていく。0.9 の一撥の後、撥を右の腰の後ろへ引いて右肩を大きく引き、棹を
    # 相手へ突き出して 1.05 で止める（さらに少し絞る）。1.12 から腰 → 胸 → 腕の順にひねり戻し、撥が腰の横の弦をすくい上げて、
    # 1.2 に体の前で音の波を放つ（左脚に乗って腰が浮く）。撥は右の斜め上へ抜け、棹は逆に胸へ引きつける。右腕が背の側へ流れて
    # 体が沈み、掲げた撥を下ろしながら音を見送って残す。顔を先に相手へ戻し、右足を引き付けて立つ（2026-12-15 の手直し。#554）
    g_l0, g_ly = tachi["lgf"], tachi["lgy"]
    g_hiza = -0.5  # 後ろへ引いて膝をついた右足（つま先を立てる）

    def g_ashi(r=g_hiza, ru_=0.0, rp=60, ry=10):
        # 左足は立ちの所に着けたまま動かさない。右足だけを上げて運ぶ
        return dict(lgf=g_l0, lgu=0.0, lgp=0.0, lgy=g_ly, rgf=r, rgu=ru_, rgp=rp, rgy=ry)

    # かき鳴らす姿: 膝をついて背を丸め、目を伏せて三味線を抱え込む
    g_hiku = M(P(
        sugu, hyaw=-10, cyaw=-6, hy=-0.5, hz=-0.16, hpitch=14, cpitch=5, hdpitch=13, hdyaw=6, hdroll=-3,
        ro=-0.02, ru=-0.42, rf=0.52, relb=40, relbz=0.2,
        lo=0.24, lu=-0.1, lf=0.64, lelb=40, lelbz=0.0,
        **g_ashi(),
    ), r=BACHI, l=SAO)

    def g_naru(w, d, sao_=0.0):
        # w は溜めの進み（0〜1。背を起こし、顔を上げていく）、d は撥の上下（- が弾き下ろし）、sao_ は棹の上を滑らせる左手。
        # 弾き下ろすたびに右肩が落ちて頭が拍を打つ（進むほど大きく）
        shita = d < 0
        nori = (1.0 if shita else -0.6) * (0.3 + 0.7 * w)
        return P(
            g_hiku, hy=-0.5 + 0.06 * w, hz=-0.16 - 0.03 * w, hpitch=14 - 4 * w, cpitch=5 - 11 * w + 2.0 * nori,
            cyaw=-6 + 3.0 * nori, croll=3.0 * nori, hdpitch=13 - 12 * w + 4.0 * nori, hdroll=-3 - 2.0 * nori,
            ru=-0.42 + d, rf=0.52 + 0.25 * abs(d), rwf=g_hiku["rwf"] + 110 * -d,
            lo=0.24 + 0.5 * sao_, lu=-0.1 + sao_, lf=0.64 - 0.2 * sao_,
        )

    # 撥を右の腰の後ろへ引いた姿: 右膝の側へ乗って低く絞り、右肩を引いて棹を相手へ突き出す。顔は相手へ上げる
    g_hiki = M(P(
        g_hiku, hyaw=-24, cyaw=-36, hy=-0.53, hz=-0.21, hx=-0.03, hpitch=17, cpitch=2, croll=-4, hdpitch=2, hdyaw=0, hdroll=5,
        ro=0.6, ru=-0.42, rf=-0.5, relb=88, relbz=0.3, rtw=-10, rwf=8, rws=0,
        lo=0.14, lu=-0.1, lf=0.74,
    ), l=SAO)
    g_tame = P(g_hiki, hyaw=-25, cyaw=-38, hy=-0.538, ru=-0.41, rf=-0.515)
    # 撥が腰の横の弦を通る姿（すくい上げる弧の底）
    g_soko = M(P(
        g_hiku, hyaw=0, cyaw=-10, hy=-0.52, hz=-0.15, hpitch=15, cpitch=3, croll=-2, hdpitch=0, hdyaw=0, hdroll=2,
        ro=0.08, ru=-0.7, rf=0.2, relb=80, relbz=0.5, rtw=10, rwf=10, rws=0,
        lo=0.18, lu=-0.08, lf=0.66,
    ), l=SAO)
    # 音の波を放つ姿: 左脚に乗って腰が浮き、撥は体の前を斜め上へ抜けていく。棹は胸へ引きつける
    g_hanatsu = M(P(
        g_hiku, hyaw=8, cyaw=16, hy=-0.45, hz=-0.07, hx=0.02, hpitch=8, cpitch=-5, croll=4, hdpitch=-3, hdyaw=0, hdroll=0,
        ro=-0.02, ru=-0.1, rf=0.9, relb=40, relbz=0.0,
        lo=0.2, lu=-0.04, lf=0.52,
    ), r=((0, 0.35, 0.94), (-0.85, 0.45, 0.2)), l=SAO)
    # 撥が右の斜め上へ抜けた姿: 胸が開いて顔が上がる
    g_nuki = M(P(
        g_hiku, hyaw=13, cyaw=32, hy=-0.35, hz=-0.04, hx=0.03, hpitch=2, cpitch=-16, croll=7, hdpitch=-14, hdyaw=-6, hdroll=-3,
        ro=0.5, ru=0.7, rf=0.36, relb=70, relbz=0.3,
        lo=0.18, lu=-0.06, lf=0.46,
    ), r=((0.3, 0.85, 0.4), (-0.9, 0.3, 0.2)), l=SAO)
    # 右腕が背の側へ流れた姿: 腕に引かれて胸が右へ戻り、膝へ沈む
    g_nagare = M(P(
        g_hiku, hyaw=6, cyaw=6, hy=-0.47, hz=-0.1, hx=0.0, hpitch=8, cpitch=-9, croll=-3, hdpitch=-8, hdyaw=-4, hdroll=4,
        ro=0.84, ru=0.42, rf=-0.14, relb=60, relbz=0.5, rtw=105, rwf=0, rws=10,
        lo=0.22, lu=-0.08, lf=0.56,
    ), l=SAO)
    g_keys = [
        K(0.0, tachi),
        # 左脚に乗り、右足を上げて後ろへ引く
        K(0.1, aida(tachi, g_hiku, 0.22, 0.2, 0.3, hx=0.03, hz=-0.02), **g_ashi((tachi["rgf"] + g_hiza) * 0.4, ru_=0.09, rp=24, ry=12)),
        K(0.2, aida(tachi, g_hiku, 0.62, 0.55, 0.7, hx=0.01), **g_ashi(g_hiza, ru_=0.0, rp=36)),
        # 膝をつく（重さを膝で受けて少し沈み、戻る）。撥が弦に触れる
        K(0.3, g_naru(0.0, -0.05), hy=-0.53),
        K(0.375, g_naru(0.0, 0.05)),
    ]
    # 0.45 から 0.9 まで 0.15 秒ごとに弾き下ろす。振れを次第に大きくし、左手は棹の上を滑らせる
    for i, sao_ in enumerate((0.0, 0.05, -0.03, 0.06)):
        t, w = 0.45 + 0.15 * i, (i + 1) / 4
        g_keys.append(K(t, g_naru(w, -0.06 - 0.015 * i, sao_)))
        if i < 3:
            g_keys.append(K(t + 0.075, g_naru(w + 0.1, 0.07 + 0.02 * i, sao_)))
    g_keys += [
        # 弾き下ろした撥をそのまま右の腰の後ろへ引き、止める
        K(0.98, aida(g_naru(1.0, -0.105, 0.06), g_hiki, 0.6, 0.5, 0.55)),
        K(1.05, g_hiki),
        K(1.1, g_tame),
        # 腰が先、胸、腕の順にひねり戻す。撥は弦をすくって前へ
        K(1.13, aida(g_tame, g_soko, 0.5, 0.2, 0.08)),
        K(1.16, aida(g_tame, g_soko, 1.0, 0.8, 0.75)),
        K(1.18, aida(g_soko, g_hanatsu, 0.6, 0.5, 0.4)),
        K(1.2, g_hanatsu),
        K(1.27, g_nuki),
        # 右腕が背の側へ流れ、腕に引かれて体が膝へ沈む。沈み切ってから少し起き、掲げた撥を下ろしながら音を見送る
        K(1.45, g_nagare),
        K(1.57, g_nagare, hy=-0.505, hx=-0.02, cpitch=-6, croll=-6, cyaw=2, hdroll=7, hdpitch=-3, ro=0.86, ru=0.37, rf=-0.2),
        K(1.74, g_nagare, hy=-0.475, hx=-0.01, cpitch=-8, croll=-4, cyaw=3, hdroll=7, hdpitch=0, ro=0.84, ru=0.33, rf=-0.15),
        # 顔を先に相手へ戻す
        K(1.9, g_nagare, hy=-0.47, hx=0.0, cpitch=-6, croll=-1, cyaw=4, hdroll=0, hdyaw=4, hdpitch=4, ro=0.8, ru=0.24, rf=-0.06),
        # 左脚で立ち上がり、右足を引き付ける。撥は弦へ戻す
        K(2.04, aida(g_nagare, tachi, 0.3, 0.3, 0.45, hy=-0.36, hz=-0.08, hx=0.03), **g_ashi(g_hiza, rp=44)),
        K(2.16, aida(g_nagare, tachi, 0.62, 0.62, 0.8, hy=-0.2, hz=-0.03, hx=0.03), **g_ashi((tachi["rgf"] + g_hiza) * 0.55, ru_=0.09, rp=22, ry=12)),
        K(2.28, aida(g_nagare, tachi, 0.9, 0.9, 0.95, hy=-0.08), **g_ashi(tachi["rgf"], rp=6, ry=tachi["rgy"])),
        K(2.4, tachi),
    ]
    genha = Clip(
        "BentenGenha", 2.4, g_keys, utsu=1.2, furi=(1.1, 1.36), fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02),
        memo="弁天のチャージ（BentenGenha）。弦波。右足を引いて片膝をつき、三味線を抱え込んでかき鳴らしながら背を起こす。撥を右の腰の後ろへ引いて止め、腰からひねり戻して弦をすくい上げ、体の前で音の波を放って右の斜め上へ振り抜く。掲げた撥を下ろしながら残す",
    )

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
