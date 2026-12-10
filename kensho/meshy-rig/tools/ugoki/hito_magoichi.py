"""孫市（雑賀の首領・回転式の拳銃 2 丁・一発必中。#409）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #034）にあるのは、雑賀の首領で銃の名手・忍術「一発必中」・海賊さながらであることまで。武器は #408 の
回転式の拳銃 2 丁。所作の記述は無いので、下の所作は武器と立場からの開発の解釈（胸を張った首領の余裕。右の銃を肩に担ぎ、左の銃は
腰の横に下げて立つ。撃つたびに反動で腕が跳ね上がる。狙撃は半身で右腕を伸ばし切り、左手を添えて静かに狙う）。

- 両手に銃（銃口の向き = 指の向き、掌は体の内）。武器の見た目はまだ忍者刀（右手）
- 秒は Config.luau の Kata 節の Kojin の KariMagoichi（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻。二丁撃ち・乱れ撃ちは
  続けて当たる時刻の並び）
"""

from hito import K, P, Clip
from hito_clips import furi_no_kagi, furi_no_karada, kamae, mawaru

# 手の向き（指の向き = 銃口の向き, 掌の向く向き）。o 外・u 上・f 前
NERAU = ((0, 0.05, 1), (-1, 0, 0))  # 前へ構えた銃（銃口は前、掌は内）
HANE = ((0, 0.6, 0.8), (-1, 0, 0))  # 反動で跳ね上がった銃（銃口は前・上）
KATSUGU = ((0.1, 0.9, -0.42), (-0.95, 0.15, 0.1))  # 肩に担いだ銃（銃口は上・後ろ）
SAGERU = ((0.2, -0.95, 0.2), (-0.95, -0.2, 0.1))  # 腰の横に下げた銃（銃口は下）
TEN = ((0.15, 0.98, 0.1), (-0.95, 0.15, 0.2))  # 天へ向けた銃


def magoichi(h):
    M = h.mukeru
    # 立ち: 胸を張った首領。足を開いて重心を後ろへ置き、右の銃を右肩に担ぎ、左の銃は腰の横に下げる。顎を上げる
    tachi = M(dict(
        hyaw=-12, cyaw=-6, hy=-0.03, hpitch=-3, cpitch=-6, hdpitch=-6, hdyaw=8,
        ro=0.14, ru=-0.12, rf=0.4, relb=75, relbz=0.0,
        lo=0.3, lu=-0.86, lf=0.12, lelb=30, lelbz=0.3,
        lgo=0.06, rgo=0.06, lgf=0.1, rgf=-0.08, lgy=10, rgy=20,
    ), r=KATSUGU, l=SAGERU)
    sugu = P(tachi, hyaw=0, cyaw=0, hdyaw=0)
    # 両腕を前へそろえて構えた姿（二丁撃ちの土台）
    soroe = P(
        sugu, hy=-0.08, hz=0.04, hpitch=4, cpitch=-2, hdpitch=-2,
        ro=-0.1, ru=-0.12, rf=0.9, relb=40, relbz=0.0,
        lo=-0.1, lu=-0.12, lf=0.9, lelb=40, lelbz=0.0,
        lgf=0.18, rgf=-0.14, rgp=14,
    )

    # ----- 通常 1 段目（MagoichiJudai。0.8 秒、0.45 で当たる。前の箱 8×7）銃床打ち -----
    # 肩の銃をくるりと返して銃床を前へ向け、右の外へ引いてひねり、左足を踏み込んで右から左へ横に殴る。左の外へ振り抜く
    jk, ja, jn = furi_no_karada(sugu, 1, "l", fumu=0.24, shizumi=0.1, nobi=0.0)
    j_kaburi = M(P(
        jk, ro=0.74, ru=-0.04, rf=0.2, relb=75, relbz=0.5,
        lo=0.4, lu=-0.8, lf=0.1, lelb=30, lelbz=0.3,
    ), r=((-0.3, -0.2, -0.93), (0, -1, 0.2)), l=SAGERU)
    j_ataru = M(P(
        ja, ro=-0.06, ru=-0.1, rf=0.96, relb=60, relbz=0.0,
        lo=0.4, lu=-0.8, lf=0.1, lelb=30, lelbz=0.3,
    ), r=((-0.95, -0.1, -0.2), (0, -1, 0.1)), l=SAGERU)
    j_nuki = M(P(
        jn, ro=-0.62, ru=-0.04, rf=0.62, relb=50, relbz=0.0,
        lo=0.4, lu=-0.8, lf=0.1, lelb=30, lelbz=0.3,
    ), r=((-0.6, -0.1, -0.8), (0, -1, 0.1)), l=SAGERU)
    judai = Clip("MagoichiJudai", 0.8, furi_no_kagi(
        0.8, 0.45, tachi, j_kaburi, j_ataru, j_nuki,
        tame=dict(ro=0.78, cyaw=-50), nokoshi=dict(ro=-0.66, hpitch=12),
    ), utsu=0.45, memo="孫市の通常 1 段目（MagoichiJudai）。銃床打ち。肩の銃をくるりと返して銃床を前へ向け、右の外へ引いてひねり、左足を踏み込んで右から左へ横に殴る")

    # ----- 通常 2 段目（MagoichiNicho。0.85 秒、0.35 と 0.5 で当たる。細い直線 長さ 22・幅 3）二丁撃ち -----
    # 両手の銃を前へそろえて構え、右・左と 1 発ずつ撃つ（撃った腕が反動で跳ね上がり、体が少し後ろへ揺れる）。構えを解く
    n_kamae = M(soroe, r=NERAU, l=NERAU)
    n_migi = M(P(soroe, hz=0.0, cpitch=-5, ru=0.12, rf=0.84), r=HANE, l=NERAU)
    n_hidari = M(P(soroe, hz=-0.02, cpitch=-6, ru=-0.06, rf=0.88, lu=0.12, lf=0.84), r=NERAU, l=HANE)
    nicho = Clip("MagoichiNicho", 0.85, [
        K(0.0, tachi),
        K(0.2, n_kamae),
        K(0.33, n_kamae, hy=-0.09),
        K(0.35, n_kamae),
        K(0.4, n_migi),
        K(0.48, n_kamae, ru=-0.08),
        K(0.5, n_kamae),
        K(0.55, n_hidari),
        K(0.72, n_kamae, hy=-0.06),
        K(0.85, tachi),
    ], utsu=[0.35, 0.5], memo="孫市の通常 2 段目（MagoichiNicho）。二丁撃ち。両手の銃を前へそろえて構え、右・左と 1 発ずつ撃つ。撃った腕が反動で跳ね上がる")

    # ----- 通常 3 段目（MagoichiRensha。1.95 秒、0.6・0.72・0.84・0.96 で当たる。前の扇 半径 14・90 度）乱れ撃ち -----
    # 低く構えて二丁を右・左・右と振りながら撃ち（扇の右・左・右）、締めの 0.96 で二丁を正面にそろえて撃つ（反動で両腕が
    # 大きく跳ね、半歩下がる）。撃ち終えた姿を残して銃を回して担ぎ直す
    def r_utsu(muki, hane):
        # muki は銃口を振る向き（+ で体の右、- で左。o の向きで書く）、hane は反動の跳ね
        yubi = (-muki * 0.4, 0.05 + hane, 0.9)
        return M(P(
            soroe, hy=-0.16, hpitch=8, cyaw=-muki * 20,
            ro=-0.1 - muki * 0.3, ru=-0.1 + hane * 0.3, rf=0.86, relb=40, relbz=0.0,
            lo=-0.1 + muki * 0.3, lu=-0.1 + hane * 0.3, lf=0.86, lelb=40, lelbz=0.0,
        ), r=(yubi, (-1, 0, 0)), l=((muki * 0.4, 0.05 + hane, 0.9), (-1, 0, 0)))

    r_shime = M(P(soroe, hy=-0.1, hz=-0.06, hpitch=0, cpitch=-10, hdpitch=-8, ru=0.2, lu=0.2, rf=0.8, lf=0.8, rgf=-0.24, rgp=26), r=HANE, l=HANE)
    rensha = Clip("MagoichiRensha", 1.95, [
        K(0.0, tachi),
        K(0.3, r_utsu(0.0, 0.0)),
        K(0.55, r_utsu(0.6, 0.0)),
        K(0.6, r_utsu(0.6, 0.0)),
        K(0.65, r_utsu(0.3, 0.4)),
        K(0.72, r_utsu(-0.6, 0.0)),
        K(0.77, r_utsu(-0.3, 0.4)),
        K(0.84, r_utsu(0.6, 0.0)),
        K(0.9, r_utsu(0.2, 0.2)),
        K(0.96, r_utsu(0.0, 0.0)),
        K(1.04, r_shime),
        K(1.6, r_shime, hy=-0.08, ru=0.1, lu=0.1),
        K(1.8, tachi, hy=-0.05),
        K(1.95, tachi),
    ], utsu=[0.6, 0.72, 0.84, 0.96], fps=60, memo="孫市の通常 3 段目（MagoichiRensha）。乱れ撃ち。低く構えて二丁を右・左・右と振りながら撃ち、締めに二丁を正面にそろえて撃つ。反動で両腕が大きく跳ねて半歩下がる")

    # ----- チャージ（MagoichiKomeuchi。2.4 秒、1.2 で当たる。直線 長さ 30・幅 6）込め撃ち -----
    # 二丁を胸の前で交差して低く沈んで溜め（銃口は上）、1.2 で両腕を前へ突き出して銃口をそろえて太い 1 発。大きな反動で両腕が
    # 頭の上まで跳ね、のけぞって半歩下がる。体を起こして担ぎ直す
    c_kosa = M(P(
        sugu, hy=-0.2, hpitch=10, cpitch=6, hdpitch=4,
        ro=-0.4, ru=-0.3, rf=0.5, relb=50, relbz=0.0,
        lo=-0.4, lu=-0.24, lf=0.52, lelb=50, lelbz=0.0,
        lgo=0.1, rgo=0.1, lgf=0.12, rgf=-0.12, lgy=12, rgy=16,
    ), r=((-0.3, 0.9, 0.3), (-0.3, -0.3, 0.9)), l=((-0.3, 0.9, 0.3), (-0.3, -0.3, 0.9)))
    c_utsu = M(P(
        soroe, hy=-0.22, hz=0.1, hpitch=12, cpitch=0,
        ro=-0.12, ru=-0.08, rf=0.92, lo=-0.12, lu=-0.08, lf=0.92,
        lgf=0.3, rgf=-0.2, rgp=24,
    ), r=NERAU, l=NERAU)
    c_hane = M(P(
        sugu, hy=-0.14, hz=-0.12, hpitch=-6, cpitch=-14, hdpitch=-12,
        ro=0.0, ru=0.36, rf=0.78, relb=50, relbz=0.0,
        lo=0.0, lu=0.36, lf=0.78, lelb=50, lelbz=0.0,
        lgf=0.22, rgf=-0.3, rgp=30,
    ), r=((0, 0.85, 0.5), (-1, 0, 0)), l=((0, 0.85, 0.5), (-1, 0, 0)))
    komeuchi = Clip("MagoichiKomeuchi", 2.4, [
        K(0.0, tachi),
        K(0.35, c_kosa),
        K(1.05, c_kosa, hy=-0.24, cpitch=8),
        K(1.16, c_utsu, hy=-0.2),
        K(1.2, c_utsu),
        K(1.3, c_hane),
        K(1.9, c_hane, hy=-0.1, ru=0.26, lu=0.26),
        K(2.2, tachi, hy=-0.05),
        K(2.4, tachi),
    ], utsu=1.2, memo="孫市のチャージ（MagoichiKomeuchi）。込め撃ち。二丁を胸の前で交差して低く沈んで溜め、両腕を前へ突き出して銃口をそろえて太い 1 発。反動で両腕が跳ね上がり、のけぞって半歩下がる")

    # ----- 一発必中の狙撃（MagoichiSogeki。4.1 秒。判定なし。予備動作 3.0 の終わりに撃つ）-----
    # 左の銃を腰へ下げ、右足を引いた半身で右腕を前へ伸ばし切り、左手を右の手首に添えて狙う。狙う間は息を止めてほとんど動かず、
    # 帯が止まる頃（2.0）に頭をわずかに傾けて照準を絞り、3.0 で撃つ（反動で右腕が跳ねる）。銃口を吹いて肩へ担ぎ直す
    s_nerau = M(P(
        sugu, hyaw=-30, cyaw=6, hy=-0.08, hpitch=2, cpitch=0, hdyaw=18, hdpitch=0, hdroll=-4,
        ro=-0.14, ru=-0.04, rf=0.95, relb=40, relbz=0.0,
        lo=-0.5, lu=-0.12, lf=0.76, lelb=40, lelbz=0.0,
        lgf=0.18, rgf=-0.2, rgy=40, lgy=4, rgp=10,
    ), r=NERAU, l=((-0.6, 0.1, 0.8), (0, 1, 0)))
    s_hane = M(P(s_nerau, ru=0.22, rf=0.88, lu=0.04, lf=0.7, cpitch=-6, hdpitch=-6), r=HANE, l=((-0.6, 0.1, 0.8), (0, 1, 0)))
    s_fuku = M(P(
        sugu, hyaw=-14, hy=-0.04, hdpitch=0,
        ro=-0.04, ru=0.08, rf=0.66, relb=70, relbz=0.0,
        lo=0.3, lu=-0.86, lf=0.12, lelb=30, lelbz=0.3,
    ), r=TEN, l=SAGERU)
    sogeki = Clip("MagoichiSogeki", 4.1, [
        K(0.0, tachi),
        K(0.4, s_nerau),
        K(1.2, s_nerau, hy=-0.085, rf=0.94),
        K(2.0, s_nerau, hdroll=-8, hdpitch=2),
        K(2.96, s_nerau, hdroll=-8, hdpitch=2, hy=-0.09),
        K(3.0, s_nerau),
        K(3.08, s_hane),
        K(3.45, s_nerau, ru=0.1, rf=0.92),
        K(3.75, s_fuku),
        K(4.1, tachi),
    ], memo="孫市の一発必中の狙撃（MagoichiSogeki）。右足を引いた半身で右腕を伸ばし切り、左手を手首に添えて狙う。ほとんど動かずに照準を絞り、撃つ時に反動で右腕が跳ねる。銃口を吹いて担ぎ直す")

    # ----- 乱舞（MagoichiRanbu。5.8 秒。2.0 から 0.3 秒おきに 6 回。半径 20 の円）雑賀の銃雨 -----
    # 二丁を頭の上で交差して溜め、両腕を左右へ広げて回りながら全方位へ撃ちまくり（5 回）、3.5 に正面で二丁を天へ向けて撃つ
    # （弾が降り注ぐ）。天へ向けたまま残し、銃を回して担ぎ直す
    u_kosa = M(P(
        sugu, hy=-0.06, hpitch=-2, cpitch=-8, hdpitch=-14,
        ro=0.1, ru=0.6, rf=0.66, relb=70, relbz=0.0,
        lo=0.1, lu=0.56, lf=0.68, lelb=70, lelbz=0.0,
        lgo=0.1, rgo=0.1,
    ), r=((-0.6, 0.7, 0.3), (0, 0.4, -0.9)), l=((-0.6, 0.7, 0.3), (0, 0.4, -0.9)))

    def u_mawaru(spin, takasa, hane):
        return M(P(
            sugu, hy=takasa, hpitch=4, cpitch=-4, hdpitch=-2, spin=spin,
            ro=0.84, ru=-0.04 + hane, rf=0.3, relb=70, relbz=0.3,
            lo=0.84, lu=-0.04 + hane, lf=0.3, lelb=70, lelbz=0.3,
            lgo=0.12, rgo=0.12, lgp=16, rgp=16, rgy=16, lgy=16,
        ), r=((0.9, 0.1 + hane, 0.35), (0, -0.3, 0.95)), l=((0.9, 0.1 + hane, 0.35), (0, -0.3, 0.95)))

    u_ten = M(P(
        sugu, spin=360, hy=-0.1, hpitch=-4, cpitch=-12, hdpitch=-20,
        ro=0.4, ru=0.8, rf=0.3, relb=80, relbz=0.2,
        lo=0.4, lu=0.8, lf=0.3, lelb=80, lelbz=0.2,
        lgo=0.12, rgo=0.12,
    ), r=TEN, l=TEN)
    u_keys = [
        K(0.0, tachi),
        K(0.4, u_kosa),
        K(1.5, u_kosa, hy=-0.12, cpitch=-10),
        K(1.88, u_mawaru(-20, -0.12, 0.0)),
    ]
    for i in range(5):
        t = 2.0 + 0.3 * i
        u_keys.append(K(t, u_mawaru(60.0 * i + 40.0, -0.14, 0.0)))
        u_keys.append(K(t + 0.08, u_mawaru(60.0 * i + 52.0, -0.14, 0.2)))
    u_keys += [
        K(3.4, u_ten, hy=-0.14),
        K(3.5, u_ten),
        K(3.6, u_ten, ru=0.84, lu=0.84),
        K(4.6, u_ten, hy=-0.08),
        K(5.2, mawaru(tachi, 360), hy=-0.05),
        K(5.8, mawaru(tachi, 360)),
    ]
    ranbu = Clip("MagoichiRanbu", 5.8, u_keys, utsu=[2.0 + 0.3 * i for i in range(6)], memo="孫市の乱舞（MagoichiRanbu）。雑賀の銃雨。二丁を頭の上で交差して溜め、両腕を左右へ広げて回りながら全方位へ撃ちまくり、正面で二丁を天へ向けて撃つ")

    k = kamae(tachi, "孫市の構え。足を開いて重心を後ろへ置き、右の銃を右肩に担ぎ、左の銃は腰の横に下げる。顎を上げて胸を張る", length=3.0, iki=0.01, mune=1.2, naka=dict(hdyaw=-4))
    return [judai, nicho, rensha, komeuchi, sogeki, ranbu, k]
