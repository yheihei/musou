"""瀬織（雑賀・木槌・丑の刻参り。#414）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #032）にあるのは、忍術「丑の刻参り」・武器「木槌」・パートナーの「ミタマ」を伴うこと・名前は祓いの神の瀬織津姫に
ちなむことまで。所作の記述は無いので、下の所作は忍術と武器からの開発の解釈（丑の刻参りの呪い師。背を少し丸めて木槌を右の腰の
前に立てて持ち、左手は胸の前で釘をつまむ。打つ型は木槌を振りかぶって打ち下ろし、重い型は両手で握って地面を打つ。呪いの釘は
片膝をついて地面の釘を打つ）。

- 右手が木槌の手（Buki.luau の boneNigiri の Kizuchi。頭を指の向きから親指の側へ 60 度倒す握りで、ken の 58.6 度とほぼ同じ。
  頭の向きを ken の切っ先の向きで書く）
- 両手で握る時は、左手を右手の柄の元の側（頭の逆）へ並べる（ryote）
- 体は型紙 assets/karada/Seori.rbxmx の骨で解く（腕の付け根を肩へ直した体。hito_clips.py の RIG_OF の行）
- 秒は Config.luau の Kata 節の Kojin の KariSeori（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

import math

from hito import K, P, Clip
from hito_clips import SOTO_SHITA, furi_no_karada, kamae, ken, mawaru
from hito_fumikomi import SUSUMI, aida, fumikaeru, fumikomu, saigo

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
KUGI = ((-0.3, 0.5, 0.8), (-0.85, 0.1, 0.3))  # 胸の前で釘をつまむ左手（指は内・上・前、掌は内）
OSAERU = ((-0.2, -0.3, 0.93), (0, -1, 0))  # 地面の釘を押さえる左手（指は前、掌は下）

# 両手で握る時の、右手から左手までの柄の上の間（腕の長さを 1 とした比）と、肩の半分の幅（型紙の骨で 0.35〜0.37）
NIGIRI_AIDA = 0.25
KATA_HABA = 0.36


def ryote(ude, saki, ude_muki, relb=30.0):
    """右手の位置 ude（ro・ru・rf）と木槌の頭の向き saki（右手の o 外・u 上・f 前）から、両手で柄を握る両腕の値と手の向きを返す。
    左手は右手から柄の元の側へ NIGIRI_AIDA だけ離れた所（胸をひねると肩が動くので、近い所）。指は右手と同じ向き、掌は逆"""
    ro, ru, rf = ude
    so, su, sf = saki
    lo = -2 * KATA_HABA - ro + NIGIRI_AIDA * so
    lu = ru - NIGIRI_AIDA * su
    lf = rf - NIGIRI_AIDA * sf
    r = ken(saki, ude_muki)
    (yo, yu, yf), (ho, hu, hf) = r
    l = ((-yo, yu, yf), (ho, -hu, -hf))
    vals = dict(ro=ro, ru=ru, rf=rf, relb=relb, relbz=0.2, lo=lo, lu=lu, lf=lf, lelb=relb, lelbz=0.2)
    return vals, r, l


def seori(h):
    M = h.mukeru
    # 立ち: 丑の刻参りの呪い師。背を少し丸めて顔を伏せ、木槌を右の腰の前に立てて持ち（頭は右の肩の前）、左手は胸の前で釘をつまむ
    motsu = ken((0.15, 0.85, 0.4), (0, 0.2, 1))
    tachi = M(dict(
        hyaw=-10, cyaw=-4, hy=-0.03, hpitch=2, cpitch=6, hdpitch=10, hdyaw=6, hdroll=-3,
        lgf=0.06, rgf=-0.08, lgy=6, rgy=14,
        ro=-0.02, ru=-0.5, rf=0.5, relb=50, relbz=0.2,
        lo=0.02, lu=-0.38, lf=0.6, lelb=75, lelbz=0.2,
    ), r=motsu, l=KUGI)
    sugu = P(tachi, hyaw=0, cyaw=0, hdyaw=0, hdroll=0)
    hiraku = dict(lo=0.6, lu=-0.45, lf=0.15, lelb=40, lelbz=0.6)  # 振る間、外へ開いて釣り合いを取る左腕

    mae_ude = dict(lo=0.4, lu=-0.3, lf=0.6, lelb=45, lelbz=0.2)  # 振りかぶりで前へ出して釣り合いを取る左腕
    ushiro_ude = dict(lo=0.6, lu=-0.45, lf=-0.25, lelb=60, lelbz=0.9)  # 当たりで後ろへ引く左腕
    # 踏み込みの距離（Config.luau の Fumikomi）÷ 脚の長さ 2.12。木槌の重さに引かれて、当たった後も大きく沈む
    f15, f10 = 1.5 / 2.12, 1.0 / 2.12
    kuse = dict(shizumi=1.2, kaeshi=1.5, takasa=0.12)

    # ----- 通常 1 段目（SeoriUchi。0.8 秒、0.45 で当たる。前の箱 7×6）木槌打ち -----
    # 木槌を右の頭の上の後ろへ振り上げ、左足を踏み込んで前へまっすぐ打ち下ろす。頭を前の低い所へ振り抜いて残す
    uk, ua, un = furi_no_karada(sugu, 1, "l", fumu=0.24, shizumi=0.12, nobi=0.02)
    u_kaburi = M(P(uk, ro=0.38, ru=0.74, rf=0.2, relb=95, relbz=0.2, **mae_ude), r=ken((0, 0.3, -0.95), (0, 1, 0.1)), l=SOTO_SHITA)
    u_ataru = M(P(ua, ro=-0.05, ru=-0.2, rf=0.95, relb=50, relbz=0.0, **ushiro_ude), r=ken((0, -0.5, 0.87), (0, 0.2, 1)), l=SOTO_SHITA)
    u_nuki = M(P(un, ro=-0.1, ru=-0.6, rf=0.68, relb=50, relbz=0.0, **ushiro_ude), r=ken((0, -0.85, 0.5), (0, -0.4, 0.9)), l=SOTO_SHITA)
    uchi = fumikomu("SeoriUchi", 0.8, 0.45, tachi, u_kaburi, u_ataru, u_nuki, "l", susumu=f15, kuse=dict(kuse, katamuki=0.6), furi=(0.3, 0.56), memo="瀬織の通常 1 段目（SeoriUchi）。木槌打ち。木槌を右の頭の上の後ろへ振り上げ、左足を踏み込んで前へまっすぐ打ち下ろし、前の低い所へ振り抜く", tsunagu=True)

    # ----- 通常 2 段目（SeoriNagi。0.75 秒、0.35 で当たる。前の扇 半径 9・140 度）横薙ぎ -----
    # 打ち下ろした木槌を返して左の腰の後ろへ引き、右足を踏み込んで左から右へ水平に薙ぐ。右の外へ払い抜いて残す
    nk, na, nn = furi_no_karada(sugu, -1, "r", fumu=0.22, shizumi=0.1, nobi=0.0)
    n_kaburi = M(P(nk, ro=-0.55, ru=-0.5, rf=0.5, relb=45, relbz=0.0, **mae_ude), r=ken((-0.85, 0.05, -0.5), (-0.6, 0, 0.8)), l=SOTO_SHITA)
    n_ataru = M(P(na, ro=0.0, ru=-0.12, rf=0.98, relb=15, relbz=0.0, **ushiro_ude), r=ken((0.5, 0.05, 0.86), (0, 0.1, 1)), l=SOTO_SHITA)
    n_nuki = M(P(nn, ro=0.7, ru=0.26, rf=0.5, relb=50, relbz=0.3, **ushiro_ude), r=ken((0.95, 0.05, -0.25), (0.8, 0, 0.6)), l=SOTO_SHITA)
    nagi = fumikomu("SeoriNagi", 0.75, 0.35, tachi, n_kaburi, n_ataru, n_nuki, "r", muki=-1, susumu=f10, kuse=kuse, furi=(0.25, 0.46), memo="瀬織の通常 2 段目（SeoriNagi）。横薙ぎ。木槌を返して左の腰の後ろへ引き、右足を踏み込んで左から右へ水平に薙ぎ、右の外へ払い抜く", mae=uchi, tsunagu=True)

    # ----- 通常 3 段目（SeoriKuiuchi。1.6 秒、0.6 で当たる。足元の円 半径 8）杭打ち -----
    # 木槌を両手で握って頭の上へ上げ（伸び上がる）、0.6 で腰を深く落として足元の前の地面へ真下に打ち下ろす（杭を打つ）。
    # 打ち込んだ低い姿のまま地面を見て残し、木槌を引き上げて立つ
    ka_ude, ka_r, ka_l = ryote((-0.3, 0.75, 0.2), (0, 0.3, -0.95), (0, 1, 0.1), relb=85)
    k_age = M(P(sugu, hy=0.0, hz=-0.04, hpitch=-4, cpitch=-8, hdpitch=-12, lgp=18, rgp=18, **ka_ude), r=ka_r, l=ka_l)
    ko_ude, ko_r, ko_l = ryote((-0.3, -0.72, 0.6), (0, -0.95, 0.3), (0, -0.6, 0.8), relb=65)
    k_utsu = M(P(
        sugu, hy=-0.34, hz=0.06, hpitch=22, cpitch=18, hdpitch=14,
        lgf=0.2, rgf=-0.16, lgo=0.1, rgo=0.1, rgp=24, lgy=10, rgy=16, **ko_ude,
    ), r=ko_r, l=ko_l)
    # 沈んでから木槌を引き上げ、左足を浮かせて伸び上がり、踏み込む足と一緒に打ち下ろす。木槌の跳ね返りに体が持ち上がり、もう一度沈む
    k_shizumi = P(tachi, hy=-0.2, hpitch=14, cpitch=12, hdpitch=8)
    k_nobi = P(k_age, hy=0.02, hz=-0.07, hpitch=-7, cpitch=-13, ru=0.8, lu=0.725, lgf=0.14, lgu=0.12, lgo=0.05, lgp=10)
    k_hajime = saigo(nagi)
    k_hiku = P(k_age, lgf=0.08, rgf=-0.16)
    kuiuchi = Clip("SeoriKuiuchi", 1.6, [
        K(0.0, k_hajime),
        K(0.15, aida(k_hajime, k_shizumi, 0.8, 0.8, 0.75)),
        K(0.36, k_hiku),
        K(0.49, k_nobi, rgf=-0.16),
        K(0.555, aida(k_nobi, k_utsu, 0.6, 0.48, 0.6, True), lgf=0.18, lgu=0.07, rgf=-0.16),
        K(0.6, k_utsu),
        K(0.67, k_utsu, hy=-0.4, hpitch=26, cpitch=21),
        K(0.79, k_utsu, hy=-0.29, hpitch=16, cpitch=13, hdpitch=10),
        K(0.94, k_utsu, hy=-0.37, hpitch=23, cpitch=18, hdpitch=16),
        K(1.18, k_utsu, hy=-0.34, hpitch=21, hdpitch=20, croll=-3),
        K(1.33, aida(k_utsu, tachi, 0.45, 0.4, 0.35), lgu=0.06, rgf=-0.16),
        K(1.45, tachi, hy=-0.09, rgf=-0.1, rgu=0.03),
        K(1.6, tachi),
    ], utsu=0.6, furi=(0.5, 0.68), fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), ashi=fumikaeru(k_hajime, k_hiku, 0.36), memo="瀬織の通常 3 段目（SeoriKuiuchi）。杭打ち。木槌を両手で握って頭の上へ上げ、腰を深く落として足元の前の地面へ真下に打ち下ろす。低い姿のまま地面を見て残す")

    # ----- チャージ（SeoriHarae。2.4 秒、1.2 で当たる。前の箱 14×8。踏み込み 2）祓え打ち -----
    # 沈んで右足を後ろへ引き、木槌を両手で背まで担いで右脚に乗る（胸を反らし、木槌を小さく震わせて溜める）。1.1 で左足を上げて
    # 大きく踏み込み、腰 → 胸 → 両腕の順に落として前の地面へ叩きつける。頭と肩が木槌を追い越して沈み、膝で受けて、地面の木槌に
    # 体を預けたまま相手を見上げて残す。木槌を引き剥がして担ぎ直す（2026-12-15 の手直し。#554）
    ha_ude, ha_r, ha_l = ryote((-0.28, 0.68, -0.05), (0, -0.5, -0.85), (0, 1, -0.2), relb=90)
    h_kaburi = M(P(
        sugu, hy=-0.07, hz=-0.06, hyaw=-10, cyaw=-8, hpitch=-8, cpitch=-14, hdpitch=-10,
        lgp=10, rgp=14, rgy=18, **ha_ude,
    ), r=ha_r, l=ha_l)
    hu_ude, hu_r, hu_l = ryote((-0.3, -0.45, 0.8), (0, -0.7, 0.7), (0, -0.3, 0.95), relb=65)
    h_utsu = M(P(
        sugu, hy=-0.3, hz=0.25, hyaw=5, cyaw=7, hpitch=24, cpitch=18, hdpitch=8,
        rgp=30, lgy=6, rgy=16, **hu_ude,
    ), r=hu_r, l=hu_l)
    f20 = 2.0 / 2.12  # 踏み込みの距離（Config の Fumikomi 2）÷ 脚の長さ
    l0, r0 = tachi["lgf"], tachi["rgf"]
    r_hiku = -0.24  # 溜めで後ろへ引いた右足
    l_fumu = 0.4 + f20  # 踏み込んだ左足の着く所（始めに立っていた地面から）
    r_nokoru = -0.36 + f20  # 当たった後に右足を引き付ける所

    def h_ashi(l, r, lu=0.0, ru_=0.0, lp=0.0, rp=0.0):
        return dict(lgf=l, rgf=r, lgu=lu, rgu=ru_, lgp=lp, rgp=rp)

    def h_te(d):
        # 両手を同じだけ上下させる（木槌の震え・地面に預ける高さ）
        return dict(ru=ha_ude["ru"] + d, lu=ha_ude["lu"] + d)

    def h_shita(d):
        return dict(ru=hu_ude["ru"] + d, lu=hu_ude["lu"] + d)

    h_fukai = P(h_kaburi, hy=-0.13, hz=-0.13, hyaw=-14, cyaw=-12, hpitch=-11, cpitch=-21, hdpitch=-3)
    h_keys = [
        K(0.0, tachi),
        # 沈んで勢いを作る
        K(0.22, aida(tachi, h_kaburi, 0.0, 0.0, 0.2, hy=-0.17, hpitch=13, cpitch=10, hdpitch=8), **h_ashi(l0, r0, rp=10)),
        # 右足を引きながら木槌を担ぎ上げる
        K(0.38, aida(tachi, h_kaburi, 0.55, 0.45, 0.6, hy=-0.1), **h_ashi(l0, (r0 + r_hiku) / 2, ru_=0.08, rp=24)),
        K(0.55, h_kaburi, **h_ashi(l0, r_hiku, lp=6, rp=10)),
        # 右脚に乗って反りを深める
        K(0.9, h_fukai, **h_ashi(l0, r_hiku, lp=16, rp=6)),
    ]
    # 0.94 から 1.08 まで、木槌を小さく震わせながらもう一段反る（震えは次第に大きく）
    for i, t in enumerate((0.94, 0.975, 1.01, 1.045, 1.08)):
        d = (0.016 + 0.006 * i) * (1 if i % 2 == 0 else -1)
        h_keys.append(K(t, h_fukai, cpitch=-21 - 0.8 * (i + 1), hy=-0.13 - 0.006 * (i + 1), **h_te(d), **h_ashi(l0, r_hiku, lp=16 + 2 * i, rp=6)))
    h_tame = P(h_fukai, cpitch=-25, hy=-0.16, hz=-0.14)
    h_nuki = P(h_utsu, hy=-0.39, hz=0.28, hpitch=31, cpitch=26, hdpitch=0, **h_shita(0.09))
    h_keys += [
        # 左足を上げて踏み込む。腰が先、胸、腕の順。右足も蹴って付いて行く（2 スタッドの飛び込み）
        K(1.105, aida(h_tame, h_utsu, 0.3, 0.14, 0.1), **h_ashi(l0 + 0.2, r_hiku, lu=0.15, lp=4, rp=28)),
        K(1.15, aida(h_tame, h_utsu, 0.72, 0.52, 0.42), **h_ashi(l0 + (l_fumu - l0) * 0.62, r_hiku + (r_nokoru - r_hiku) * 0.12, lu=0.12, ru_=0.03, rp=44)),
        K(1.185, aida(h_tame, h_utsu, 0.95, 0.86, 0.8), **h_ashi(l_fumu, r_hiku + (r_nokoru - r_hiku) * 0.42, lu=0.02, ru_=0.07, rp=50)),
        K(1.2, h_utsu, **h_ashi(l_fumu, r_hiku + (r_nokoru - r_hiku) * 0.68, ru_=0.08, rp=52)),
        # 頭と肩が木槌を追い越して沈む
        K(1.27, h_nuki, **h_ashi(l_fumu, r_nokoru, rp=44)),
        # 膝で受けて少し起き、木槌に体を預けてもう一度沈む
        K(1.5, h_utsu, hy=-0.29, hpitch=20, cpitch=14, hdpitch=10, **h_shita(0.02), **h_ashi(l_fumu, r_nokoru, rp=40)),
        K(1.72, h_utsu, hy=-0.35, hpitch=25, cpitch=20, hdpitch=16, croll=-3, **h_shita(0.05), **h_ashi(l_fumu, r_nokoru, rp=42)),
        # 低いまま顔だけ上げて相手を見る
        K(1.95, h_utsu, hy=-0.32, hpitch=22, cpitch=15, hdpitch=-10, hdyaw=4, croll=-2, **h_shita(0.03), **h_ashi(l_fumu, r_nokoru, rp=40)),
        # 木槌を引き剥がして担ぎ直す。右足を引き付けてから左足を引く
        K(2.1, aida(h_utsu, tachi, 0.35, 0.3, 0.4, hy=-0.24), **h_ashi(l_fumu, (r_nokoru + r0 + f20) / 2, ru_=0.08, rp=30)),
        K(2.2, aida(h_utsu, tachi, 0.6, 0.6, 0.7, hy=-0.15), **h_ashi(l_fumu, r0 + f20, rp=14)),
        K(2.3, aida(h_utsu, tachi, 0.85, 0.85, 0.9, hy=-0.08), **h_ashi((l_fumu + l0 + f20) / 2, r0 + f20, lu=0.08, lp=8)),
        K(2.4, tachi, **h_ashi(l0 + f20, r0 + f20)),
    ]
    harae = Clip(
        "SeoriHarae", 2.4, h_keys, utsu=1.2, furi=(1.1, 1.32), fps=60,
        lag=dict(hips=-0.02, chest=-0.01, head=0.02), adv=(1.2 + SUSUMI[0], 1.2 + SUSUMI[1], f20),
        memo="瀬織のチャージ（SeoriHarae）。祓え打ち。沈んで右足を引き、木槌を両手で背まで担いで反り、震わせて溜め、左足を大きく踏み込んで前の地面へ叩きつける。木槌に体を預けて残す",
    )

    # ----- 呪いの釘（SeoriKugi。2.6 秒、1.5 で当たる。足元の円 半径 11）-----
    # 片膝をついて左手で前の地面の釘を押さえ、木槌で小さく 2 度打ち（0.65・1.0）、1.5 の 3 度目は高く振り上げて強く打ち込む。
    # 打ち込んだ姿のまま釘を見つめて残し、立つ
    def kugi_shisei(ude, saki, ude_muki, relb, hikui):
        return M(P(
            sugu, hy=-0.5 - hikui, hz=0.04, hpitch=16 + hikui * 40, cpitch=14 + hikui * 30, hdpitch=18,
            lgf=0.3, rgf=-0.34, rgp=60, lgy=4, rgy=10,
            ro=ude[0], ru=ude[1], rf=ude[2], relb=relb, relbz=0.2,
            lo=-0.1, lu=-0.8, lf=0.55, lelb=10, lelbz=0.2,
        ), r=ken(saki, ude_muki), l=OSAERU)

    g_age = kugi_shisei((0.1, 0.0, 0.45), (0, 0.6, -0.8), (0, 0.8, 0.6), 95, 0.0)
    g_utsu = kugi_shisei((-0.12, -0.6, 0.62), (0, -0.8, 0.6), (0, -0.5, 0.86), 55, 0.06)
    g_takai = kugi_shisei((0.2, 0.6, 0.2), (0, 0.3, -0.95), (0, 1, 0.1), 100, -0.02)
    kugi = Clip("SeoriKugi", 2.6, [
        K(0.0, tachi),
        K(0.4, g_age),
        K(0.65, g_utsu),
        K(0.8, g_age),
        K(1.0, g_utsu),
        K(1.25, g_takai),
        K(1.4, g_takai, ru=0.66, cpitch=8),
        K(1.5, g_utsu, hy=-0.6),
        K(1.6, g_utsu, hy=-0.62),
        K(2.15, g_utsu, hy=-0.6, hdpitch=22),
        K(2.45, tachi, hy=-0.06),
        K(2.6, tachi),
    ], utsu=1.5, memo="瀬織の呪いの釘（SeoriKugi）。片膝をついて左手で地面の釘を押さえ、木槌で小さく 2 度打ち、3 度目は高く振り上げて強く打ち込む。打ち込んだ姿のまま釘を見つめる")

    # ----- 乱舞（SeoriRanbu。5.8 秒。2.0 から 0.3 秒おきに 6 回。半径 18 の円）丑三つの乱れ打ち -----
    # 木槌を両手で頭の上へ掲げ、頭の上で大きく 2 回まわして溜め、回りながら周りの地面へ 0.3 秒ごとに打ち下ろし（5 回で 4/6 回り）、
    # 3.5 に正面で両手の大槌を叩きつけて決める。低く残し、立って木槌を立てて息をつく
    te_ude, te_r, te_l = ryote((-0.3, 0.72, 0.15), (0.1, 0.95, 0.3), (0, 1, -0.3), relb=85)
    r_ten = M(P(sugu, hy=-0.02, hpitch=-4, cpitch=-10, hdpitch=-18, lgp=20, rgp=20, **te_ude), r=te_r, l=te_l)

    def r_meguru(kaku):
        # 頭の上で木槌をまわす姿。右手を頭の上で円に動かし、木槌の頭を外へ向ける。左手は胸の前で釘をつまむ
        c, s = math.cos(math.radians(kaku)), math.sin(math.radians(kaku))
        return M(P(
            sugu, hy=-0.02, hpitch=-2, cpitch=-6, hdpitch=-14,
            ro=-0.15 + 0.3 * c, ru=0.72, rf=0.25 + 0.3 * s, relb=60, relbz=0.2,
            lo=0.02, lu=-0.38, lf=0.6, lelb=75, lelbz=0.2,
        ), r=ken((c, 0.3, s), (0, 1, 0)), l=KUGI)

    def r_age(spin):
        return M(P(
            sugu, spin=spin, hy=-0.1, hpitch=2, cpitch=-4, hdpitch=-4,
            ro=0.2, ru=0.72, rf=0.3, relb=85, relbz=0.2, **hiraku,
            lgf=0.1, rgf=-0.1, lgo=0.08, rgo=0.08, lgp=20, rgp=20,
        ), r=ken((0, 0.4, -0.9), (0, 1, 0.1)), l=SOTO_SHITA)

    def r_utsu(spin):
        return M(P(
            sugu, spin=spin, hy=-0.26, hz=0.08, hpitch=16, cpitch=12, hdpitch=10,
            ro=0.0, ru=-0.55, rf=0.75, relb=55, relbz=0.0, **hiraku,
            lgf=0.2, rgf=-0.12, lgo=0.1, rgo=0.1, rgp=24, lgy=8, rgy=16,
        ), r=ken((0, -0.85, 0.5), (0, -0.5, 0.86)), l=SOTO_SHITA)

    ra_ude, ra_r, ra_l = ryote((-0.3, 0.75, 0.2), (0, 0.3, -0.95), (0, 1, 0.1), relb=85)
    r_kaburi = M(P(sugu, spin=330, hy=-0.04, hz=-0.03, hpitch=-6, cpitch=-12, hdpitch=-10, lgp=16, rgp=16, **ra_ude), r=ra_r, l=ra_l)
    ro_ude, ro_r, ro_l = ryote((-0.3, -0.62, 0.7), (0, -0.85, 0.5), (0, -0.5, 0.86), relb=65)
    r_oroshi = M(P(
        sugu, spin=360, hy=-0.36, hz=0.22, hpitch=24, cpitch=18, hdpitch=10,
        lgf=0.45, rgf=-0.22, rgp=36, lgy=6, rgy=16, **ro_ude,
    ), r=ro_r, l=ro_l)
    r_iki = M(P(tachi, spin=360, hy=-0.08, hpitch=8, cpitch=12, hdpitch=14), r=motsu, l=KUGI)
    r_keys = [
        K(0.0, tachi),
        K(0.4, r_ten),
        K(0.6, r_meguru(0)),
    ]
    # 0.72 から 1.56 まで、0.12 秒ごとに 90 度ずつ、頭の上で木槌を 2 回まわす
    for i in range(1, 9):
        r_keys.append(K(0.6 + 0.12 * i, r_meguru(90.0 * i)))
    r_keys += [K(1.85, r_age(0))]
    # 2.0 から 0.3 秒おきに 5 回: 当たりで打ち下ろし、間で振り上げながら 60 度ずつ回る（5 回目の後は 3.38 の両手の振りかぶりへ）
    for i in range(5):
        t = 2.0 + 0.3 * i
        r_keys.append(K(t, r_utsu(60.0 * i)))
        if i < 4:
            r_keys.append(K(t + 0.15, r_age(60.0 * i + 30.0)))
    r_keys += [
        K(3.38, r_kaburi),
        K(3.5, r_oroshi),
        K(3.62, r_oroshi, hy=-0.39),
        K(4.3, r_oroshi, hy=-0.37, hdpitch=16),
        K(4.9, r_iki),
        K(5.3, r_iki, hy=-0.1, cpitch=14, hdpitch=16),
        K(5.8, mawaru(tachi, 360)),
    ]
    ranbu = Clip("SeoriRanbu", 5.8, r_keys, utsu=[2.0 + 0.3 * i for i in range(6)], furi=(1.85, 3.62), memo="瀬織の乱舞（SeoriRanbu）。丑三つの乱れ打ち。木槌を両手で頭の上へ掲げ、頭の上で大きく 2 回まわして溜め、回りながら周りの地面へ打ち下ろし続け、正面で両手の大槌を叩きつけて決める")

    k = kamae(tachi, "瀬織の構え。背を少し丸めて顔を伏せ、木槌を右の腰の前に立てて持ち、左手は胸の前で釘をつまむ。肩で小さく息をする", length=3.4, iki=0.012, mune=1.5, naka=dict(hdroll=-6, hdpitch=12))
    return [uchi, nagi, kuiuchi, harae, kugi, ranbu, k]
