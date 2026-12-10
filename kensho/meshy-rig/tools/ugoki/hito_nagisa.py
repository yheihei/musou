"""凪紗（雑賀・巻物・影分身。#411）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #008）にあるのは、忍術「影分身」・武器「巻物」・口数の少ない内気な密偵であることまで。所作の記述は無いので、下の
所作は忍術と武器と人柄からの開発の解釈（内気で身を縮めて立ち、打つ時だけ鋭く伸びる。影分身の印は巻物を口にくわえて結ぶ）。

- 右手が巻物の手（伸びる向き = 指の向き。於兎の巻物と同じ持ち方）。左手は巻物の端を添えるか、印を結ぶ
- 秒は Config.luau の Kata 節の Kojin の KariNagisa（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
- 影分身の写し（KagebunshinService・BunshinController）は本体の骨の姿を写すので、写しも同じ動きをする
"""

from hito import K, P, Clip
from hito_clips import MAE_SHITA, SOTO_SHITA, UE_UCHI, furi_no_kagi, furi_no_karada, kamae, mawaru

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
DAKU = ((-0.2, 0.95, 0.2), (-0.95, -0.2, -0.1))  # 巻物を胸の前に縦に抱える右手（指は上、掌は内）
SOERU = ((-0.8, 0.1, 0.55), (0.1, 1, 0.1))  # 巻物の下の端に添える左手（指は内・前、掌は上）
TSUKU = ((0, 0.05, 1), (-1, 0, 0))  # 巻物の先を前へ突き出す手（指は前、掌は内）


def nagisa(h):
    M = h.mukeru
    # 立ち: 内気な密偵。足を小さくそろえ、背を少し丸めて顔を伏せ気味にし、巻物を両手で胸の前に縦に抱える
    tachi = M(dict(
        hyaw=-10, cyaw=-6, hy=-0.03, hpitch=3, cpitch=6, hdpitch=9, hdyaw=-6,
        ro=-0.14, ru=-0.4, rf=0.5, relb=35, relbz=0.0,
        lo=-0.06, lu=-0.62, lf=0.44, lelb=30, lelbz=0.0,
        lgf=0.04, rgf=-0.04, lgy=-2, rgy=6,
    ), r=DAKU, l=SOERU)
    sugu = P(tachi, hyaw=0, cyaw=0, hdyaw=0)  # 半身を抜いた立ち（振る型の土台）
    ushiro = dict(lo=0.6, lu=-0.6, lf=-0.2, lelb=40, lelbz=0.8)  # 振る間、外・後ろへ流す左腕

    # ----- 通常 1 段目（NagisaUchi。0.75 秒、0.4 で当たる。前の箱 8×6）巻物打ち -----
    # 巻いたままの巻物を右の腰へ引いて身を縮め、右足を踏み込んで、胸の高さへまっすぐ突き出す。伸び切った姿を残す
    u_hiku = M(P(
        sugu, hyaw=-24, cyaw=-30, hy=-0.1, hz=-0.06, hpitch=6, cpitch=8, hdpitch=4, hdyaw=20,
        ro=0.32, ru=-0.6, rf=-0.12, relb=40, relbz=0.6,
        lo=-0.3, lu=-0.3, lf=0.6, lelb=40, lelbz=0.0,
        lgf=0.18, rgf=-0.2, rgp=24, rgy=24,
    ), r=((0.1, 0.2, 0.97), (-1, 0, 0)), l=((0, 0.6, 0.8), (-1, 0, 0)))
    u_ataru = M(P(
        sugu, hyaw=8, cyaw=30, hy=-0.16, hz=0.32, hpitch=10, cpitch=2, hdpitch=-4, hdyaw=-14,
        ro=-0.08, ru=-0.12, rf=0.95, relb=40, relbz=0.0,
        **ushiro,
        rgf=0.48, rgy=8, lgf=-0.1, lgp=30,
    ), r=TSUKU, l=SOTO_SHITA)
    u_nuki = M(P(u_ataru, hy=-0.18, hz=0.35, cyaw=34, ru=-0.1, rf=0.96), r=TSUKU, l=SOTO_SHITA)
    uchi = Clip("NagisaUchi", 0.75, [
        K(0.0, tachi),
        K(0.16, u_hiku),
        K(0.3, u_hiku, hy=-0.14, cyaw=-36, ro=0.36),
        K(0.4, u_ataru),
        K(0.48, u_nuki),
        K(0.64, u_nuki, hy=-0.16, ru=-0.2),
        K(0.75, tachi),
    ], utsu=0.4, furi=(0.3, 0.5), memo="凪紗の通常 1 段目（NagisaUchi）。巻物打ち。巻いたままの巻物を右の腰へ引いて身を縮め、右足を踏み込んで胸の高さへまっすぐ突き出す")

    # ----- 通常 2 段目（NagisaHarai。0.75 秒、0.35 で当たる。前の扇 半径 10・140 度）巻物払い -----
    # 巻物をほどいて右の外へ大きく振りかぶり（左手は胸の前で端を放す）、左足を踏み込んで右から左へ水平に薙ぐ。左の外へ振り抜く
    hk, ha, hn = furi_no_karada(sugu, 1, "l", fumu=0.2, shizumi=0.1, nobi=0.0)
    h_kaburi = M(P(
        hk, ro=0.72, ru=0.06, rf=0.1, relb=70, relbz=0.6,
        lo=-0.3, lu=-0.3, lf=0.6, lelb=40, lelbz=0.0,
    ), r=((0.6, 0.1, -0.78), (0.78, 0, 0.6)), l=((0, 0.6, 0.8), (-1, 0, 0)))
    h_ataru = M(P(
        ha, ro=-0.06, ru=-0.12, rf=0.98, relb=60, relbz=0.0, **ushiro,
    ), r=TSUKU, l=SOTO_SHITA)
    h_nuki = M(P(
        hn, ro=-0.62, ru=-0.04, rf=0.62, relb=50, relbz=0.0, **ushiro,
    ), r=((-0.8, 0.1, 0.58), (-0.58, 0, -0.8)), l=SOTO_SHITA)
    harai = Clip("NagisaHarai", 0.75, furi_no_kagi(
        0.75, 0.35, tachi, h_kaburi, h_ataru, h_nuki,
        tame=dict(ro=0.76, cyaw=-50), nokoshi=dict(ro=-0.66, hpitch=12),
    ), utsu=0.35, furi=(0.25, 0.46), memo="凪紗の通常 2 段目（NagisaHarai）。巻物払い。巻物をほどいて右の外へ大きく振りかぶり、左足を踏み込んで右から左へ水平に薙ぎ、左の外へ振り抜く")

    # ----- 通常 3 段目（NagisaMakiuchi。1.6 秒、0.6 で当たる。前の細い箱 13×4）巻き打ち -----
    # 広げた巻物を両手で右の腰へ巻き戻しながら低く沈んで右へひねり、左足を大きく踏み込んで両手で前へまっすぐ打ち出す。
    # 両腕を伸ばし切った低い姿を後隙の間残し、身を縮めて巻物を胸へ抱え直す
    m_maku = M(P(
        sugu, hyaw=-30, cyaw=-40, hy=-0.2, hz=-0.08, hpitch=12, cpitch=10, hdpitch=2, hdyaw=30,
        ro=0.34, ru=-0.56, rf=0.2, relb=40, relbz=0.4,
        lo=-0.36, lu=-0.54, lf=0.36, lelb=40, lelbz=0.0,
        lgf=0.16, rgf=-0.22, rgp=30, rgy=30,
    ), r=((0.2, 0.1, 0.97), (-0.97, 0, 0.2)), l=((0.6, 0, 0.8), (0, 1, 0)))
    m_ataru = M(P(
        sugu, hyaw=4, cyaw=10, hy=-0.3, hz=0.4, hpitch=16, cpitch=4, hdpitch=-8, hdyaw=0,
        ro=-0.16, ru=-0.16, rf=0.93, relb=40, relbz=0.0,
        lo=-0.2, lu=-0.2, lf=0.92, lelb=40, lelbz=0.0,
        lgf=0.56, lgy=6, rgf=-0.16, rgp=36,
    ), r=TSUKU, l=((0, 0.05, 1), (1, 0, 0)))
    m_nuki = M(P(m_ataru, hy=-0.33, hz=0.44, rf=0.95, lf=0.94, ru=-0.12, lu=-0.16))
    makiuchi = Clip("NagisaMakiuchi", 1.6, [
        K(0.0, tachi),
        K(0.2, m_maku),
        K(0.48, m_maku, hy=-0.26, cyaw=-48, hyaw=-36),
        K(0.6, m_ataru),
        K(0.7, m_nuki),
        K(1.2, m_nuki, hy=-0.3, hpitch=14),
        K(1.42, tachi, hy=-0.08, hpitch=6, cpitch=10, hdpitch=14),
        K(1.6, tachi),
    ], utsu=0.6, furi=(0.48, 0.72), memo="凪紗の通常 3 段目（NagisaMakiuchi）。巻き打ち。広げた巻物を両手で右の腰へ巻き戻しながら低く沈んでひねり、左足を大きく踏み込んで両手で前へまっすぐ打ち出す。伸ばし切った低い姿を残す")

    # ----- チャージ（NagisaKagenui。2.4 秒、1.2 で当たる。足元の円 半径 12）影縫い -----
    # 片膝をついて巻物を前の地面へ広げ、胸の前で両手の印を結んで顔を伏せて溜め、両の掌を巻物へ打ちつけて影を噴き上げ、
    # 噴き上がる影と一緒に両腕を左右の上へ払い上げて伸び上がる。払った姿を残して身を縮める
    k_hirogeru = M(P(
        sugu, hy=-0.42, hz=0.06, hpitch=24, cpitch=18, hdpitch=14,
        ro=0.0, ru=-0.82, rf=0.48, relb=40, relbz=0.0,
        lo=0.0, lu=-0.82, lf=0.48, lelb=40, lelbz=0.0,
        lgf=0.3, rgf=-0.34, rgp=60, lgy=4, rgy=10,
    ), r=MAE_SHITA, l=MAE_SHITA)
    k_in = M(P(
        sugu, hy=-0.5, hz=0.02, hpitch=14, cpitch=12, hdpitch=20,
        ro=-0.4, ru=-0.3, rf=0.5, relb=40, relbz=0.0,
        lo=-0.4, lu=-0.36, lf=0.48, lelb=40, lelbz=0.0,
        lgf=0.3, rgf=-0.36, rgp=64, lgy=4, rgy=10,
    ), r=UE_UCHI, l=UE_UCHI)
    k_utsu = M(P(
        sugu, hy=-0.54, hz=0.08, hpitch=30, cpitch=22, hdpitch=10,
        ro=0.06, ru=-0.86, rf=0.4, relb=50, relbz=0.0,
        lo=0.06, lu=-0.86, lf=0.4, lelb=50, lelbz=0.0,
        lgf=0.3, rgf=-0.36, rgp=64, lgy=4, rgy=10,
    ), r=MAE_SHITA, l=MAE_SHITA)
    k_harau = M(P(
        sugu, hy=-0.12, hz=0.04, hpitch=-2, cpitch=-8, hdpitch=-12,
        ro=0.62, ru=0.5, rf=0.4, relb=70, relbz=0.2,
        lo=0.62, lu=0.5, lf=0.4, lelb=70, lelbz=0.2,
        lgf=0.12, rgf=-0.12, lgo=0.08, rgo=0.08, rgp=20, lgy=8, rgy=8,
    ), r=((0.6, 0.7, 0.4), (0.3, 0.3, -0.9)), l=((0.6, 0.7, 0.4), (0.3, 0.3, -0.9)))
    kagenui = Clip("NagisaKagenui", 2.4, [
        K(0.0, tachi),
        K(0.3, k_hirogeru),
        K(0.48, k_hirogeru, hy=-0.46, ru=-0.84, lu=-0.84, rf=0.5, lf=0.5),
        K(0.7, k_in),
        K(1.05, k_in, hy=-0.53, hdpitch=26, cpitch=16),
        K(1.2, k_utsu),
        K(1.3, k_utsu, hy=-0.5),
        K(1.48, k_harau),
        K(1.95, k_harau, hy=-0.14, ru=0.46, lu=0.46),
        K(2.2, tachi, hy=-0.06, cpitch=10, hdpitch=14),
        K(2.4, tachi),
    ], utsu=1.2, memo="凪紗のチャージ（NagisaKagenui）。影縫い。片膝をついて巻物を前の地面へ広げ、両手の印を結んで顔を伏せて溜め、両の掌を巻物へ打ちつけて影を噴き上げ、両腕を左右の上へ払い上げて伸び上がる")

    # ----- 影分身の術（NagisaKagebunshin。1.6 秒。判定なし。予備動作の終わりの 1.0 に写しが出る）-----
    # 巻物を口にくわえ（右手を口の前へ）、胸の前で両手の印を結んで身を縮めて念じ、1.0 で足を開いて印を顔の前へ突き上げる
    # （写しが左右に並ぶ）。印を下ろして巻物を胸へ抱え直す
    b_kuwaeru = M(P(
        sugu, hy=-0.04, cpitch=2, hdpitch=0,
        ro=-0.3, ru=0.06, rf=0.62, relb=50, relbz=0.0,
        lo=-0.36, lu=-0.3, lf=0.5, lelb=40, lelbz=0.0,
    ), r=((-0.97, 0.05, 0.2), (0, -0.2, -0.97)), l=UE_UCHI)
    b_in = M(P(
        sugu, hy=-0.08, hpitch=6, cpitch=10, hdpitch=8,
        ro=-0.42, ru=-0.24, rf=0.52, relb=40, relbz=0.0,
        lo=-0.42, lu=-0.3, lf=0.5, lelb=40, lelbz=0.0,
        lgf=0.02, rgf=-0.02,
    ), r=UE_UCHI, l=UE_UCHI)
    b_kime = M(P(
        sugu, hy=-0.14, hpitch=2, cpitch=-4, hdpitch=-8,
        ro=-0.36, ru=0.02, rf=0.64, relb=50, relbz=0.0,
        lo=-0.36, lu=-0.04, lf=0.62, lelb=50, lelbz=0.0,
        lgo=0.14, rgo=0.14, lgy=12, rgy=12,
    ), r=UE_UCHI, l=UE_UCHI)
    kagebunshin = Clip("NagisaKagebunshin", 1.6, [
        K(0.0, tachi),
        K(0.2, b_kuwaeru),
        K(0.4, b_in),
        K(0.85, b_in, hy=-0.12, cpitch=14, hdpitch=14),
        K(1.0, b_kime),
        K(1.3, b_kime, hy=-0.13, ru=0.0, lu=-0.06),
        K(1.6, tachi),
    ], memo="凪紗の影分身の術（NagisaKagebunshin）。巻物を口にくわえ、胸の前で両手の印を結んで身を縮めて念じ、写しの出る時に足を開いて印を顔の前へ突き上げる")

    # ----- 乱舞（NagisaRanbu。5.8 秒。2.0 から 0.3 秒おきに 6 回。半径 20 の円）影分身・巻物乱舞 -----
    # 印を結んでから巻物を頭の上で回して溜め（分身が左右に並ぶ）、右腕を外へ水平に伸ばして回りながら 5 回薙ぎ、
    # 正面で頭の上から巻物を叩き付けて締める。低く残し、身を縮めて巻物を胸へ抱え直す
    r_mawasu1 = M(P(
        sugu, hy=-0.02, hpitch=-2, cpitch=-6, hdpitch=-10,
        ro=0.5, ru=0.76, rf=0.26, relb=80, relbz=0.2,
        lo=-0.3, lu=-0.3, lf=0.6, lelb=40, lelbz=0.0,
    ), r=((0.9, 0.1, -0.4), (0, -1, 0)), l=((0, 0.6, 0.8), (-1, 0, 0)))
    r_mawasu2 = M(P(
        r_mawasu1, ro=0.38, ru=0.78, rf=0.4,
    ), r=((-0.4, 0.1, 0.9), (0, -1, 0)), l=((0, 0.6, 0.8), (-1, 0, 0)))

    def r_mawaru(spin, takasa, ude):
        # 回りながら薙ぐ姿。右腕を外へ水平に伸ばし、巻物の先を回る向き（体の前）へ向ける。左腕は後ろへ流す
        return M(P(
            sugu, hyaw=0, cyaw=-14, hy=takasa, hpitch=6, hdpitch=2, spin=spin,
            ro=0.84, ru=ude, rf=0.26, relb=75, relbz=0.5,
            lo=0.4, lu=-0.6, lf=-0.3, lelb=60, lelbz=1.0,
            lgf=0.1, rgf=-0.1, lgo=0.1, rgo=0.1, lgp=20, rgp=20, rgy=20, lgy=10,
        ), r=((0.3, 0.05, 0.95), (0, -1, 0)), l=SOTO_SHITA)

    r_kaburi = M(P(
        sugu, spin=340, hy=-0.03, hz=-0.04, hpitch=-4, cpitch=-8, hdpitch=-8,
        ro=0.3, ru=0.72, rf=0.6, relb=70, relbz=0.0,
        lo=0.6, lu=-0.5, lf=-0.2, lelb=60, lelbz=0.9,
    ), r=((0, 0.5, -0.86), (0, -0.86, -0.5)), l=SOTO_SHITA)
    r_tataku = M(P(
        sugu, spin=360, hy=-0.3, hz=0.28, hpitch=22, cpitch=12, hdpitch=-8,
        ro=-0.04, ru=-0.5, rf=0.86, relb=50, relbz=0.0,
        lo=0.7, lu=-0.4, lf=-0.3, lelb=50, lelbz=0.9,
        lgf=0.5, rgf=-0.2, rgp=40, lgy=6,
    ), r=((0, -0.6, 0.8), (0, -0.8, -0.6)), l=SOTO_SHITA)
    r_iki = M(P(
        sugu, spin=360, hy=-0.2, hpitch=20, cpitch=16, hdpitch=18,
        ro=-0.14, ru=-0.5, rf=0.5, relb=35, relbz=0.0,
        lo=-0.06, lu=-0.66, lf=0.42, lelb=30, lelbz=0.0,
    ), r=DAKU, l=SOERU)
    r_keys = [
        K(0.0, tachi),
        K(0.2, b_in),
        K(0.55, b_in, hy=-0.1),
        K(0.8, r_mawasu1),
        K(1.1, r_mawasu2),
        K(1.4, r_mawasu1, hy=-0.03),
        K(1.7, r_mawasu2, hy=-0.03),
        K(1.88, r_mawaru(-20, -0.08, 0.1)),
    ]
    # 2.0 から 0.3 秒おきに 5 回（回りながら薙ぐ）。高さを交互に変え、6 回目（3.5）は正面で叩き付ける
    for i in range(5):
        r_keys.append(K(2.0 + 0.3 * i, r_mawaru(60.0 * i + 40.0, -0.14 + (0.04 if i % 2 == 0 else -0.04), 0.04 if i % 2 == 0 else -0.12)))
    r_keys += [
        K(3.38, r_kaburi),
        K(3.5, r_tataku),
        K(3.62, r_tataku, hy=-0.33),
        K(4.3, r_tataku, hy=-0.32, hpitch=20),
        K(4.8, r_iki),
        K(5.3, r_iki, hy=-0.16, cpitch=12, hdpitch=14),
        K(5.8, mawaru(tachi, 360)),
    ]
    ranbu = Clip("NagisaRanbu", 5.8, r_keys, utsu=[2.0 + 0.3 * i for i in range(6)], furi=(1.88, 3.62), memo="凪紗の乱舞（NagisaRanbu）。影分身・巻物乱舞。印を結んで巻物を頭の上で回して溜め、右腕を外へ水平に伸ばして回りながら薙ぎ、正面で頭の上から叩き付ける。低く残し、身を縮めて巻物を抱え直す")

    k = kamae(tachi, "凪紗の構え。足を小さくそろえ、背を少し丸めて顔を伏せ気味に、巻物を両手で胸の前に縦に抱える。ときどき目を上げる", length=3.0, iki=0.01, mune=1.5, naka=dict(hdpitch=2, hdyaw=-12))
    return [uchi, harai, makiuchi, kagenui, kagebunshin, ranbu, k]
