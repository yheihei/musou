"""凪紗（雑賀・巻物・影分身。#411）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #008）にあるのは、忍術「影分身」・武器「巻物」・口数の少ない内気な密偵であることまで。所作の記述は無いので、下の
所作は忍術と武器と人柄からの開発の解釈（内気で身を縮めて立ち、打つ時だけ鋭く伸びる。影分身の印は巻物を口にくわえて結ぶ）。

- 右手が巻物の手（伸びる向き = 指の向き。於兎の巻物と同じ持ち方）。左手は巻物の端を添えるか、印を結ぶ
- 秒は Config.luau の Kata 節の Kojin の KariNagisa（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
- 影分身の写し（KagebunshinService・BunshinController）は本体の骨の姿を写すので、写しも同じ動きをする
"""

from hito import K, P, Clip
from hito_clips import MAE_SHITA, SOTO_SHITA, UE_UCHI, furi_no_karada, kamae, mawaru
from hito_fumikomi import aida, fumikomu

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

    # 踏み込みの距離（Config.luau の Fumikomi）÷ 脚の長さ 1.96。しなやかに、深めに行き過ぎる
    f15, f10 = 1.5 / 1.96, 1.0 / 1.96
    kuse = dict(kaeshi=1.2)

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
    uchi = fumikomu("NagisaUchi", 0.75, 0.4, tachi, u_hiku, u_ataru, u_nuki, "r", susumu=f15, kuse=dict(kuse, katamuki=0.6), yumi=False, furi=(0.3, 0.5), memo="凪紗の通常 1 段目（NagisaUchi）。巻物打ち。巻いたままの巻物を右の腰へ引いて身を縮め、右足を踏み込んで胸の高さへまっすぐ突き出す", tsunagu=True)

    # ----- 通常 2 段目（NagisaHarai。0.75 秒、0.35 で当たる。前の扇 半径 10・140 度）巻物払い -----
    # 巻物をほどいて右の外へ大きく振りかぶり（左手は胸の前で端を放す）、左足を踏み込んで右から左へ水平に薙ぐ。左の外へ振り抜く
    hk, ha, hn = furi_no_karada(sugu, 1, "l", fumu=0.2, shizumi=0.1, nobi=0.0)
    h_kaburi = M(P(
        hk, ro=0.68, ru=0.36, rf=0.14, relb=75, relbz=0.5,
        lo=-0.3, lu=-0.3, lf=0.6, lelb=40, lelbz=0.0,
    ), r=((0.5, 0.4, -0.75), (0.78, 0, 0.6)), l=((0, 0.6, 0.8), (-1, 0, 0)))
    h_ataru = M(P(
        ha, ro=-0.06, ru=-0.12, rf=0.98, relb=60, relbz=0.0, **ushiro,
    ), r=TSUKU, l=SOTO_SHITA)
    h_nuki = M(P(
        hn, ro=-0.54, ru=-0.4, rf=0.62, relb=50, relbz=0.0, **ushiro,
    ), r=((-0.75, -0.3, 0.58), (-0.58, 0, -0.8)), l=SOTO_SHITA)
    harai = fumikomu("NagisaHarai", 0.75, 0.35, tachi, h_kaburi, h_ataru, h_nuki, "l", susumu=f10, kuse=kuse, furi=(0.25, 0.46), memo="凪紗の通常 2 段目（NagisaHarai）。巻物払い。巻物をほどいて右の外へ大きく振りかぶり、左足を踏み込んで右から左へ水平に薙ぎ、左の外へ振り抜く", mae=uchi, tsunagu=True)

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
    makiuchi = fumikomu(
        "NagisaMakiuchi", 1.6, 0.6, tachi, m_maku, m_ataru, m_nuki, "l", kuse=dict(kuse, mae=0.56, katamuki=0.6, nokoshi=1.12), yumi=False, furi=(0.48, 0.72),
        memo="凪紗の通常 3 段目（NagisaMakiuchi）。巻き打ち。広げた巻物を両手で右の腰へ巻き戻しながら低く沈んでひねり、左足を大きく踏み込んで両手で前へまっすぐ打ち出す。伸ばし切った低い姿を残す", mae=harai)

    # ----- チャージ（NagisaKagenui。2.4 秒、1.2 で当たる。足元の円 半径 12）影縫い -----
    # 身を縮めて右足を上げて後ろへ引き、片膝をついて巻物を前の地面へ置く。右手で巻物を前へ押し広げ（体も前へ伸びる）、0.9 で
    # 鋭く身を起こして胸の前に両手の印を結ぶ。そのまま頭を伏せて背を丸め、膝へ沈み込んで溜める。1.1 から腰を折り、両手を一度
    # 顔の前へ上げてから、1.2 に両の掌を巻物へ打ちつける（腰 → 胸 → 腕の順）。肘が潰れて頭と肩が掌の上へ落ち、噴き上がる影に
    # 引かれるように両手 → 胸 → 頭の順に跳ね上がって反る。腕は外へ開いて下り、片膝のまま沈んで顔だけを相手へ上げて残す。
    # 巻物を引き寄せ、右足を引き付けて立つ（2026-12-15 の手直し。#554）
    k_l0, k_ly = tachi["lgf"], tachi["lgy"]
    k_hiza = -0.56  # 後ろへ引いて膝をついた右足（つま先を立てる）

    def k_ashi(r=k_hiza, ru_=0.0, rp=62, ry=10):
        # 左足は立ちの所に着けたまま動かさない。右足だけを上げて運ぶ
        return dict(lgf=k_l0, lgu=0.0, lgp=0.0, lgy=k_ly, rgf=r, rgu=ru_, rgp=rp, rgy=ry)

    # 巻物を前の地面へ置く姿
    k_oku = M(P(
        sugu, hy=-0.5, hz=-0.2, hpitch=20, cpitch=16, hdpitch=16,
        ro=-0.06, ru=-0.8, rf=0.34, relb=40, relbz=0.0,
        lo=-0.04, lu=-0.8, lf=0.3, lelb=40, lelbz=0.0,
        **k_ashi(),
    ), r=MAE_SHITA, l=MAE_SHITA)
    # 右手で巻物を前へ押し広げた姿: 右肩から前へ伸び、左手は手前の端を押さえる
    k_hirogeru = M(P(
        k_oku, hyaw=4, cyaw=16, hy=-0.53, hz=-0.1, hpitch=30, cpitch=22, hdpitch=8,
        ro=-0.04, ru=-0.7, rf=0.66, relb=40,
        lo=0.0, lu=-0.8, lf=0.28,
    ), r=MAE_SHITA, l=MAE_SHITA)
    # 胸の前で印を結んだ姿: 膝の上へ身を起こす
    k_in = M(P(
        k_oku, hy=-0.46, hz=-0.22, hpitch=9, cpitch=6, hdpitch=12,
        ro=-0.4, ru=-0.3, rf=0.5, relb=40, relbz=0.0,
        lo=-0.4, lu=-0.36, lf=0.48, lelb=40, lelbz=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    # 印のまま頭を伏せ、背を丸めて膝へ沈み込んだ姿
    k_komoru = P(k_in, hy=-0.535, hz=-0.2, hpitch=17, cpitch=21, hdpitch=31, ru=-0.26, lu=-0.32, rf=0.44, lf=0.42)
    # 腰を折りながら、両手を顔の前へ上げて掌を開いた姿（胸は一度起きる）
    k_ageru = P(
        k_komoru, hy=-0.515, hz=-0.15, hpitch=28, cpitch=5, hdpitch=8,
        ro=-0.26, ru=-0.02, rf=0.5, relb=70, lo=-0.26, lu=-0.06, lf=0.48, lelb=70,
        rtw=-25, rwf=-62, rws=8, ltw=-27, lwf=-64, lws=8,
    )
    # 両の掌を巻物へ打ちつけた姿
    k_utsu = M(P(
        k_oku, hy=-0.56, hz=-0.1, hpitch=33, cpitch=25, hdpitch=10,
        ro=0.08, ru=-0.84, rf=0.44, relb=50, relbz=0.0,
        lo=0.08, lu=-0.84, lf=0.44, lelb=50, lelbz=0.0,
    ), r=MAE_SHITA, l=MAE_SHITA)
    # 肘が潰れた姿: 掌は地面に残り、頭と肩が掌の上へ落ちる
    k_tsubure = P(
        k_utsu, hy=-0.6, hz=-0.07, hpitch=37, cpitch=31, hdpitch=20,
        ro=0.14, ru=-0.72, rf=0.4, relb=95, lo=0.14, lu=-0.72, lf=0.4, lelb=95,
    )
    # 影に引かれて跳ね上がった姿: 両腕が頭の上の外へ、胸が反って顔が上がる（膝はついたまま腰が浮く）
    k_hane = P(
        k_oku, hy=-0.36, hz=-0.24, hpitch=-5, cpitch=-17, hdpitch=-22,
        ro=0.4, ru=0.84, rf=0.2, relb=70, relbz=0.2, rtw=-30, rwf=-16, rws=0,
        lo=0.4, lu=0.84, lf=0.2, lelb=70, lelbz=0.2, ltw=-30, lwf=-16, lws=0,
        **k_ashi(rp=54),
    )
    # 腕が外へ開いた姿
    k_hiraku = P(
        k_oku, hy=-0.43, hz=-0.22, hpitch=2, cpitch=-9, hdpitch=-14,
        ro=0.88, ru=0.28, rf=0.06, relb=70, relbz=0.3, rtw=-25, rwf=-4, rws=-10,
        lo=0.88, lu=0.28, lf=0.06, lelb=70, lelbz=0.3, ltw=-25, lwf=-4, lws=-10,
    )
    # 片膝のまま沈み、腕を外の低い所へ下ろして顔だけを相手へ上げた姿
    k_nokoru = M(P(
        k_oku, hy=-0.5, hz=-0.2, hpitch=12, cpitch=8, hdpitch=-8,
        ro=0.66, ru=-0.5, rf=0.14, relb=50, relbz=0.3,
        lo=0.66, lu=-0.5, lf=0.14, lelb=50, lelbz=0.3,
    ), r=SOTO_SHITA, l=SOTO_SHITA)
    k_hikiyoseru = M(P(
        k_oku, hy=-0.47, hz=-0.16, hpitch=18, cpitch=14, hdpitch=10,
        ro=-0.08, ru=-0.74, rf=0.46, relb=40,
        lo=-0.06, lu=-0.72, lf=0.34,
    ), r=MAE_SHITA, l=MAE_SHITA)
    kagenui = Clip("NagisaKagenui", 2.4, [
        K(0.0, tachi),
        # 身を縮めて左脚に乗り、右足を上げて後ろへ引く
        K(0.1, aida(tachi, k_oku, 0.2, 0.25, 0.1, hx=0.03, hz=-0.02), **k_ashi((tachi["rgf"] + k_hiza) * 0.4, ru_=0.1, rp=24, ry=8)),
        K(0.2, aida(tachi, k_oku, 0.6, 0.55, 0.35, hx=0.01), **k_ashi(k_hiza, rp=38)),
        # 膝をつき、巻物を地面へ置く（重さを膝で受けて少し沈む）
        K(0.34, k_oku, hy=-0.54),
        K(0.44, k_oku),
        # 右手で巻物を前へ押し広げる
        K(0.66, k_hirogeru),
        K(0.71, k_hirogeru, hy=-0.535, rf=0.67),
        # 鋭く身を起こして印を結ぶ
        K(0.79, aida(k_hirogeru, k_in, 0.6, 0.5, 0.35, False)),
        K(0.87, k_in),
        K(0.91, k_in, hy=-0.465),
        # 頭を伏せ、背を丸めて沈み込み、止まる
        K(1.01, k_komoru),
        K(1.085, k_komoru, hy=-0.54, hdpitch=32),
        # 腰を折りながら両手を顔の前へ上げ、打ちつける。腰が先、胸、腕の順
        K(1.13, k_ageru),
        K(1.152, aida(k_ageru, k_utsu, 0.5, 0.25, 0.2, False)),
        K(1.172, aida(k_ageru, k_utsu, 0.78, 0.55, 0.5, False)),
        K(1.188, aida(k_ageru, k_utsu, 0.94, 0.82, 0.8, False)),
        K(1.2, k_utsu),
        # 肘が潰れ、頭と肩が掌の上へ落ちる
        K(1.27, k_tsubure),
        # 影に引かれるように、両手 → 胸 → 頭の順に跳ね上がる（手は手首から引かれ、指が遅れて付いて行く）
        K(1.35, aida(k_tsubure, k_hane, 0.3, 0.3, 0.62), hdpitch=6, rwf=40, lwf=40),
        K(1.46, k_hane),
        # 腕が外へ開いて下り、体が膝へ沈む
        K(1.6, k_hiraku),
        K(1.77, k_nokoru, hdpitch=14),
        # 片膝のまま顔だけを相手へ上げて残す
        K(1.9, k_nokoru, hy=-0.49),
        K(1.98, k_nokoru, hy=-0.495),
        # 巻物を引き寄せて胸へ抱え直し、右足を引き付けて立つ
        K(2.08, k_hikiyoseru),
        K(2.18, aida(k_hikiyoseru, tachi, 0.45, 0.45, 0.6, hy=-0.3, hz=-0.08, hx=0.03), **k_ashi((tachi["rgf"] + k_hiza) * 0.55, ru_=0.1, rp=24, ry=8)),
        K(2.29, aida(k_hikiyoseru, tachi, 0.85, 0.85, 0.92, hy=-0.1), **k_ashi(tachi["rgf"], rp=6, ry=tachi["rgy"])),
        K(2.4, tachi),
    ], utsu=1.2, furi=(1.27, 1.5), fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), memo="凪紗のチャージ（NagisaKagenui）。影縫い。右足を引いて片膝をつき、巻物を前の地面へ押し広げ、鋭く身を起こして両手の印を結び、頭を伏せて沈み込む。両の掌を巻物へ打ちつけて肘が潰れ、噴き上がる影に引かれて両腕と胸が跳ね上がる。片膝のまま顔だけ上げて残す")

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
