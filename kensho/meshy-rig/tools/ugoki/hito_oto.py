"""於兎（甲賀・巻物・口寄せ。兎を呼ぶ。#294）の動きのキー。hito_clips.py の KOGA が読む。

公式（NINJAMCP #006）にあるのは、忍術「口寄せ」・武器「巻物」・「兎を召喚して戦う」・名の元の「於菟」が虎を指す語で勇猛さを
暗示すること・宇迦のライバルであることまで。所作の記述は無いので、下の所作は忍術と武器からの開発の解釈
（小柄で勇猛。兎のように跳ねて、思い切りよく大きく振る）。

右手の巻物は手の続きに持つ（Buki.luau の boneMigi の Makimono。巻物の伸びる向き = 指の向き）。右手の向き r は
(巻物の先の向き, 掌の向く向き)。於兎の体は腕が短く頭が大きい（腕の長さは頭の半径の 2 倍ほど）ので、頭の上へ上げる手は
肩の真上でなく外へ開く（真上は頭の球の中に入る）。腕で足りない大きさは、跳ねる・沈む・踏み込むで出す
"""

from hito import Clip, K, P
from hito_clips import MAE_SHITA, SOTO_SHITA, furi_no_karada
from hito_fumikomi import aida

# 握った左の拳を腰に当てる（肘を外へ張る）
KOSHI_KOBUSHI = ((-0.5, -0.5, 0.7), (-1, 0, -0.2))


def oto(h):
    M = h.mukeru
    # 立ち: 左足を前に出した半身。巻物を右手で右胸の前に離して斜めに立て（胸の真ん中の前に寄せると、垂れた紙と朱の印が
    # 頬に刺さる）、左腕は外の斜め下へすらっと伸ばして胸を張る。顎を上げる
    # （左手は手の向きを解かない既定の向き = 指は腕の続き、掌は体の側。#375）
    tachi = M(dict(
        hyaw=-20, cyaw=-6, hy=-0.02, hpitch=-2, hdpitch=-5,
        ro=0.22, ru=-0.38, rf=0.74, relb=50, relbz=0.0,
        lo=0.45, lu=-0.85, lf=0.05, lelb=20, lelbz=0.3,
        lgf=0.1, rgf=-0.08, rgy=30, lgy=4, rgo=0.03,
    ), r=((-0.2, 0.85, 0.5), (-0.95, -0.2, -0.1)))
    sugu = P(tachi, hyaw=0, cyaw=0)  # 半身を抜いた立ち（振る型の土台）
    ushiro = dict(lo=0.72, lu=-0.42, lf=-0.34, lelb=30, lelbz=0.9)  # 振る間、外・後ろへ伸ばす左腕

    # ----- 通常 1 段目（OtoHarai。0.8 秒、0.45 で当たる）。巻物払い -----
    # 巻物を左の腰の前へ低く引き付けて左へひねり（左腕は外へ張る）、右足を踏み込んで、手の甲から左下から右上へ斜めに大きく
    # 払い上げる。つま先で伸び上がり、巻物を右の頭上へ高く振り抜いた姿を残す（左腕は逆の左下へ伸ばす）
    hk, ha, hn = furi_no_karada(sugu, -1, "r", fumu=0.26, shizumi=0.14, nobi=-0.03)
    h_hiki = M(P(
        hk, hpitch=8, cpitch=4, hy=sugu["hy"] - 0.1,
        ro=-0.7, ru=-0.42, rf=0.44, relb=60, relbz=0.0,
        lo=0.8, lu=-0.1, lf=-0.1, lelb=40, lelbz=0.5,
    ), r=((-0.85, -0.35, -0.35), (0, -1, 0)), l=SOTO_SHITA)
    h_harau = M(P(
        ha, ro=0.2, ru=0.06, rf=0.96, relb=70, relbz=0.0, **ushiro
    ), r=((0.45, 0.15, 0.88), (-0.88, 0, 0.45)), l=SOTO_SHITA)
    h_nuki = M(P(
        hn, hy=0.02, hz=0.36, hpitch=0, cpitch=-6, hdpitch=-8, hdyaw=8,
        ro=0.8, ru=0.5, rf=0.12, relb=75, relbz=0.4,
        lo=0.74, lu=-0.5, lf=-0.2, lelb=20, lelbz=0.9,
        lgf=0.22, lgp=34, rgp=30,
    ), r=((0.7, 0.7, 0.05), (-0.2, 0.2, 0.95)), l=SOTO_SHITA)
    harai = Clip("OtoHarai", 0.8, [
        K(0.0, tachi),
        K(0.2, h_hiki),
        K(0.35, h_hiki, cyaw=52, hy=sugu["hy"] - 0.13, ro=-0.74),
        K(0.45, h_harau),
        K(0.54, h_nuki),
        K(0.7, h_nuki, hy=0.0, ru=0.53),
        K(0.8, tachi),
    ], utsu=0.45, fps=30, furi=(0.35, 0.58), memo="於兎の通常 1 段目（OtoHarai）。巻物払い。巻物を左の腰の前へ低く引き付け、右足を踏み込んで左下から右上へ斜めに大きく払い上げ、つま先で伸び上がって右の頭上へ振り抜く")

    # ----- 通常 2 段目（OtoKaeshi。0.8 秒、0.35 で当たる）。巻物返し -----
    # 右の頭上へ抜けた巻物をそのまま担いで跳ね、両足で着地しながら前へ叩きつける。深く沈んで、巻物を前の地面へ向けた姿を残す
    # （左腕は後ろの上へ跳ね上げる）
    k_tobu = M(P(
        sugu, hyaw=-24, cyaw=-34, hy=0.16, hz=0.06, hpitch=-8, cpitch=-10, hdpitch=-4, hdyaw=10,
        ro=0.56, ru=0.74, rf=-0.05, relb=75, relbz=0.3,
        lo=0.16, lu=-0.1, lf=0.84, lelb=40, lelbz=0.0,
        lgf=0.16, lgu=0.2, lgp=36, rgf=-0.1, rgu=0.26, rgp=44, rgy=20, lgy=4,
    ), r=((0.4, 0.8, -0.45), (0.2, 0.4, 0.9)), l=MAE_SHITA)
    k_tataku = M(P(
        sugu, hyaw=4, cyaw=20, hy=-0.24, hz=0.24, hpitch=22, cpitch=12, hdpitch=-8,
        ro=-0.04, ru=-0.36, rf=0.9, relb=50, relbz=0.0,
        lo=0.66, lu=0.3, lf=-0.5, lelb=40, lelbz=0.6,
        lgf=0.42, rgf=-0.16, rgp=40, lgy=6, rgy=24, lgo=0.04, rgo=0.04,
    ), r=((0, -0.45, 0.9), (0, -0.9, -0.45)), l=SOTO_SHITA)
    k_nuki = M(P(
        k_tataku, hy=-0.3, hpitch=26, cyaw=30,
        ro=-0.1, ru=-0.62, rf=0.74,
    ), r=((0, -0.7, 0.7), (0, -0.7, -0.7)), l=SOTO_SHITA)
    kaeshi = Clip("OtoKaeshi", 0.8, [
        K(0.0, tachi),
        K(0.14, k_tobu),
        K(0.25, k_tobu, hy=0.2, cyaw=-40, ru=0.77),
        K(0.35, k_tataku),
        K(0.44, k_nuki),
        K(0.68, k_nuki, hy=-0.28, lo=0.72, lu=-0.36, lf=-0.3, lelb=30, lelbz=0.9),
        K(0.8, tachi),
    ], utsu=0.35, fps=30, furi=(0.25, 0.48), memo="於兎の通常 2 段目（OtoKaeshi）。巻物返し。右の頭上の巻物を担いで跳ね、着地しながら前へ叩きつける。深く沈んで巻物を前の地面へ向けて残す")

    # ----- 通常 3 段目（OtoKorogashi。1.7 秒、0.7 で巻物を放す）。転がし巻 -----
    # 左膝を高く上げて右へひねり、巻物を右の頭上へ振りかぶって溜め、左足を大きく踏み込んで低く沈み、下手から前の地面へ
    # 投げ転がす。右手を前へ伸ばし切った低い姿を残して転がる先を見送り、跳ね起きる
    r_ageru = M(P(
        sugu, hyaw=-44, cyaw=-30, hy=-0.02, hz=-0.1, hpitch=-6, cpitch=-6, hdyaw=16, hdpitch=-4,
        ro=0.55, ru=0.74, rf=-0.1, relb=75, relbz=0.3,
        lo=0.04, lu=-0.04, lf=0.9, lelb=40, lelbz=0.0,
        lgf=0.2, lgu=0.34, lgp=30, rgf=-0.1, rgy=40, rgp=14, lgy=0,
    ), r=((0.4, 0.75, -0.5), (0.2, 0.4, 0.9)), l=MAE_SHITA)
    r_hiku = M(P(
        sugu, hyaw=-30, cyaw=-20, hy=-0.2, hz=0.1, hpitch=18, cpitch=8, hdpitch=-8, hdyaw=6,
        ro=0.4, ru=-0.5, rf=-0.66, relb=88, relbz=0.0,
        lo=0.1, lu=-0.3, lf=0.8, lelb=40, lelbz=0.0,
        lgf=0.46, rgf=-0.22, rgp=36, rgy=30, lgy=4,
    ), r=((0.3, -0.5, -0.8), (-0.9, 0, -0.3)), l=MAE_SHITA)
    r_hanasu = M(P(
        sugu, hyaw=6, cyaw=26, hy=-0.4, hz=0.34, hpitch=30, cpitch=14, hdpitch=-14,
        ro=-0.02, ru=-0.72, rf=0.66, relb=80, relbz=0.0,
        lo=0.7, lu=0.16, lf=-0.56, lelb=40, lelbz=0.6,
        lgf=0.6, rgf=-0.3, rgp=56, rgy=24, lgy=4,
    ), r=((0, -0.5, 0.87), (-1, 0, 0)), l=SOTO_SHITA)
    r_nuki = M(P(
        r_hanasu, hy=-0.42, hpitch=32, cyaw=36,
        ro=-0.06, ru=-0.14, rf=0.97, relb=50,
    ), r=((0, 0.2, 1), (-1, 0, 0)), l=SOTO_SHITA)
    r_okiru = M(P(
        sugu, hyaw=-10, hy=0.08, hz=0.1, hpitch=-4, hdpitch=-6,
        ro=0.3, ru=-0.5, rf=0.5, relb=40,
        lo=0.46, lu=-0.56, lf=0.0, lelb=85, lelbz=0.7,
        lgf=0.2, rgf=-0.04, lgu=0.1, rgu=0.12, lgp=30, rgp=30, rgy=24,
    ), r=((0.2, -0.6, 0.75), (-1, 0, 0)), l=KOSHI_KOBUSHI)
    korogashi = Clip("OtoKorogashi", 1.7, [
        K(0.0, tachi),
        K(0.26, r_ageru),
        K(0.44, r_ageru, hy=-0.01, cyaw=-36, lgu=0.38, ru=0.77),
        K(0.58, r_hiku),
        K(0.65, r_hiku, hy=-0.32, hz=0.24, hpitch=24, cyaw=4, hyaw=-10, ro=0.24, ru=-0.92, rf=-0.04, relb=88, relbz=0.0, lo=0.8, lu=-0.2, lf=0.2, lelb=40, lelbz=0.3, lgf=0.56),
        K(0.7, r_hanasu),
        K(0.8, r_nuki),
        K(1.25, r_nuki, hy=-0.4, ru=-0.1, hpitch=30, lo=0.72, lu=-0.4, lf=-0.3, lelb=30, lelbz=0.9),
        K(1.48, r_okiru),
        K(1.7, tachi),
    ], utsu=0.7, fps=30, memo="於兎の通常 3 段目（OtoKorogashi）。転がし巻。左膝を高く上げて巻物を右の頭上へ振りかぶり、左足を大きく踏み込んで低く沈み、下手から前の地面へ投げ転がす。伸ばし切った低い姿で見送って跳ね起きる")

    # ----- チャージ（OtoHaneUsagi。2.3 秒、1.1 で当たる）。口寄せ・跳ね兎 -----
    # 兎の二段跳び（2026-12-15 の手直し。#556）。右足、左足の順に上げて外へ開きながら、巻物を胸の前で両手に取って左右へ引き開く。
    # 開いた面を足もとへ向けて深くしゃがみ（足もとに陣）、踵が浮くまでもう一段縮む。腰 → 胸の順に伸びて真上へ跳ね、巻物は右の腰へ
    # 引き付けたまま体に遅れ、頂点（1.1）で前へ突き出す（行き過ぎてから戻す）。空中で足を前後に開いて着地し、膝を潰して受け、
    # 小さく跳ね返って、巻物で前を指したまま前傾で残す。左足を上げて引き付けて構える。
    # その場の技なので adv は無い。足は全部 c_fumi に書き、位置を変えるのは上げている間だけ（前は開く・しゃがむ・着地で地面を滑っていた）
    c_toru = M(P(
        sugu, hy=-0.05, hdpitch=8, cpitch=4,
        ro=-0.3, ru=-0.22, rf=0.62, relb=45, relbz=0.0,
        lo=-0.3, lu=-0.22, lf=0.62, lelb=45, lelbz=0.0,
        lgf=0.04, rgf=-0.04, rgy=14, lgy=10,
    ), r=((-0.9, 0.2, 0.3), (0, 0, 1)), l=((-0.9, 0.2, 0.3), (0, 0, 1)))
    c_hiraku = M(P(
        sugu, hy=0.02, hpitch=-4, cpitch=-6, hdpitch=-6,
        ro=0.74, ru=0.1, rf=0.56, relb=60, relbz=0.2,
        lo=0.74, lu=0.1, lf=0.56, lelb=60, lelbz=0.2,
        lgf=0.04, rgf=-0.04, rgy=14, lgy=10, lgp=16, rgp=16,
    ), r=((0.9, 0.3, 0.2), (0, 0, 1)), l=((0.9, 0.3, 0.2), (0, 0, 1)))
    c_shagamu = M(P(
        sugu, hy=-0.52, hz=0.04, hpitch=26, cpitch=12, hdpitch=6,
        ro=0.66, ru=-0.5, rf=0.5, relb=50, relbz=0.2,
        lo=0.66, lu=-0.5, lf=0.5, lelb=50, lelbz=0.2,
        lgf=0.1, rgf=-0.06, lgo=0.12, rgo=0.12, rgy=30, lgy=24, lgp=30, rgp=40,
    ), r=((0.85, -0.4, 0.3), (0, -0.7, 0.7)), l=((0.85, -0.4, 0.3), (0, -0.7, 0.7)))
    c_haneru = M(P(
        sugu, hyaw=6, cyaw=24, hy=0.26, hz=0.06, hpitch=-6, cpitch=-8, hdpitch=-8,
        ro=0.04, ru=0.3, rf=0.92, relb=60, relbz=0.0,
        lo=0.5, lu=-0.5, lf=-0.2, lelb=85, lelbz=0.8,
        lgf=0.1, lgu=0.4, lgp=44, rgf=-0.16, rgu=0.3, rgp=50, rgy=16, lgy=4,
    ), r=((0, 0.3, 0.95), (-1, 0, 0)), l=KOSHI_KOBUSHI)
    c_sasu = M(P(
        sugu, hyaw=8, cyaw=28, hy=-0.12, hz=0.16, hpitch=8, cpitch=2, hdpitch=-6,
        ro=0.02, ru=0.12, rf=0.97, relb=60, relbz=0.0,
        lo=0.46, lu=-0.56, lf=0.0, lelb=85, lelbz=0.7,
        lgf=0.36, rgf=-0.14, rgp=30, rgy=26, lgy=4,
    ), r=((0, 0.12, 1), (-1, 0, 0)), l=KOSHI_KOBUSHI)
    # 跳ねる間、巻物を右の腰の横へ引き付ける（胸はまだ丸めたまま右へひねる。左の拳は腰へ）
    c_hiki = M(P(
        c_haneru, hyaw=0, cyaw=-14, hy=-0.1, hz=0.04, hpitch=2, cpitch=22, hdpitch=-12,
        ro=0.5, ru=-0.66, rf=0.12, relb=60, relbz=0.4,
    ), r=((0.4, -0.25, 0.88), (-0.9, 0, 0.4)), l=KOSHI_KOBUSHI)
    # 踵が浮くまで縮む。顔だけ上げて前を見る
    c_tame = P(c_shagamu, hy=-0.6, hpitch=31, cpitch=16, hdpitch=-4, ru=-0.56, lu=-0.56)
    # 頂点で突き出した巻物が行き過ぎる
    c_koeru = P(c_haneru, hy=0.27, cyaw=31, cpitch=-11, hdpitch=-10, ro=-0.02, ru=0.37, rf=0.9)
    # 着地で膝を潰す
    c_tsubusu = P(c_sasu, hy=-0.36, hz=0.17, hpitch=18, cpitch=8, hdpitch=-2, ru=0.0, rf=0.96)
    # 前傾で残す（跳ね返りの後。前の左足を少し引いた足幅）
    c_zan = P(c_sasu, hy=-0.21, hz=0.14, hpitch=15, cpitch=5, hdpitch=-10, ru=0.1)

    # 足（体からの値。位置を変えるのは上げている間だけ）。右足を開く → 左足を開く → つま先立ち → しゃがんで踵が浮く → 跳ねる
    # → 前後に開いて着地 → 小さく跳ね返る → 左足を引き付ける
    c_fumi, c_ima = [], {c: tachi.get(c, 0.0) for c in ("lgo", "lgf", "lgu", "lgy", "lgp", "rgo", "rgf", "rgu", "rgy", "rgp")}
    for c_t, c_kae in (
        (0.0, {}),
        (0.04, dict(rgp=14)),
        (0.1, dict(rgo=0.08, rgf=-0.07, rgu=0.1, rgp=16)),
        (0.16, dict(rgo=0.12, rgf=-0.06, rgu=0.0, rgp=0)),
        (0.2, dict(lgp=14)),
        (0.26, dict(lgo=0.07, lgu=0.1, lgy=14)),
        (0.32, dict(lgo=0.12, lgu=0.0, lgp=0, lgy=24)),
        (0.4, dict(lgp=22, rgp=22)),
        (0.47, dict(lgp=28, rgp=28)),
        (0.64, dict(lgp=20, rgp=28)),
        (0.94, dict(lgp=34, rgp=44)),
        (0.99, dict(lgp=36, rgp=46)),
        (1.03, dict(lgp=58, rgp=62)),
        (1.045, dict(lgu=0.03, rgu=0.02)),
        (1.1, dict(lgo=0.03, lgf=0.1, lgu=0.4, lgp=44, lgy=4, rgo=0.05, rgf=-0.16, rgu=0.3, rgp=50, rgy=16)),
        (1.14, dict(lgf=0.16, lgu=0.42)),
        (1.2, dict(lgo=0.0, lgf=0.33, lgu=0.14, lgp=24, rgo=0.03, rgf=-0.14, rgu=0.1, rgp=44, rgy=26)),
        (1.235, dict(lgf=0.36, lgu=0.0, lgp=14, rgu=0.0, rgp=40)),
        (1.3, dict(lgp=0, rgp=30)),
        (1.37, dict(lgp=8, rgp=40)),
        (1.41, dict(lgp=30, rgp=52)),
        (1.47, dict(lgf=0.33, lgu=0.16, rgf=-0.11, rgu=0.14, rgp=44)),
        (1.53, dict(lgf=0.3, lgu=0.0, lgp=12, rgf=-0.08, rgu=0.0, rgp=32, rgy=30)),
        (1.6, dict(lgp=0, rgp=24)),
        (2.0, {}),
        (2.04, dict(lgp=16)),
        (2.1, dict(lgf=0.22, lgu=0.1, lgp=14, rgp=12)),
        (2.17, dict(lgf=0.12, lgu=0.06, lgp=6, rgp=4)),
        (2.2, dict(lgf=0.1, lgu=0.0, lgp=0, rgp=0)),
        (2.3, {}),
    ):
        c_ima = dict(c_ima, **c_kae)
        c_fumi.append((c_t, c_ima))

    c_hiraki = P(c_hiraku, hy=-0.01, cpitch=-9, hdpitch=-9, ro=0.8, lo=0.8, rf=0.46, lf=0.46)
    haneusagi = Clip("OtoHaneUsagi", 2.3, [
        K(0.0, tachi),
        # 巻物を胸の前で両手に取り、ひと息引き付けてから左右へ引き開く（つま先で伸び、開き切って少し行き過ぎる）
        K(0.08, aida(tachi, c_toru, 0.55, 0.5, 0.4)),
        K(0.18, c_toru),
        K(0.24, c_toru, hy=-0.085, cpitch=7, hdpitch=10, ro=-0.34, lo=-0.34),
        K(0.31, aida(c_toru, c_hiraku, 0.75, 0.6, 0.45, hy=-0.04)),
        K(0.4, c_hiraku, hy=-0.02),
        K(0.47, c_hiraki),
        # 腰から落ちてしゃがみ、開いた面を足もとへ向ける。重さで沈み過ぎて戻り、踵が浮くまでもう一段縮む
        K(0.56, aida(c_hiraki, c_shagamu, 0.7, 0.55, 0.4)),
        K(0.64, c_shagamu),
        K(0.7, c_shagamu, hy=-0.565, hpitch=28),
        K(0.8, c_shagamu, hy=-0.535, hpitch=27, hdpitch=4),
        K(0.94, c_tame),
        K(0.985, c_tame, hy=-0.615),
        # 腰 → 胸の順に伸びて跳ねる。巻物は右の腰へ引き付けたまま体に遅れる
        K(1.0, aida(c_tame, c_hiki, 0.18, 0.3, 0.3)),
        K(1.03, aida(c_tame, c_hiki, 0.75, 0.9, 0.85)),
        K(1.045, c_hiki),
        # 頂点で突き出す。胸が先にひねり戻り、腕が後から伸びる
        K(1.06, aida(c_hiki, c_haneru, 0.45, 0.25, 0.16, False)),
        K(1.075, aida(c_hiki, c_haneru, 0.72, 0.6, 0.46, False)),
        K(1.09, aida(c_hiki, c_haneru, 0.9, 0.9, 0.78, False)),
        K(1.1, aida(c_hiki, c_haneru, 0.97, 1.0, 0.93, False)),
        K(1.115, c_haneru),
        K(1.145, c_koeru),
        # 落ちて着地し、膝を潰して受ける。巻物は前を指したまま少し下がる
        K(1.19, aida(c_koeru, c_sasu, 0.4, 0.5, 0.6, hy=0.12)),
        K(1.235, c_sasu, hy=-0.05, hpitch=4),
        K(1.3, c_tsubusu),
        # 小さく跳ね返る
        K(1.37, c_tsubusu, hy=-0.2, hpitch=10, cpitch=4),
        K(1.41, c_sasu, hy=-0.06, hpitch=4, cpitch=0),
        K(1.47, c_sasu, hy=0.09, hz=0.15, hpitch=2, cpitch=-3, ru=0.22, rf=0.95),
        K(1.53, c_zan, hy=-0.1, hpitch=6, ru=0.16),
        K(1.6, c_zan, hy=-0.26, hpitch=18, cpitch=7, ru=0.05),
        # 前傾で残す
        K(1.7, c_zan),
        K(2.0, c_zan, hy=-0.2, ru=0.11),
        # 左足を引き付けて構える
        K(2.1, aida(c_zan, tachi, 0.35, 0.3, 0.25)),
        K(2.2, aida(c_zan, tachi, 0.8, 0.75, 0.7)),
        K(2.3, tachi),
    ], utsu=1.1, fps=60, lag=dict(hips=-0.02, feet=-0.02, chest=-0.01, head=0.02), ashi=c_fumi, memo="於兎のチャージ（OtoHaneUsagi）。口寄せ・跳ね兎。足を左右へ開きながら巻物を両手で引き開き、開いた面を足もとへ向けて踵が浮くまで深く縮む。真上へ跳ね、頂点で右手の巻物を前へ突き出す。着地で膝を潰し、小さく跳ね返って、前を指したまま前傾で残す")

    # ----- 乱舞（OtoUsagi。3.4 秒、1.0 で兎の群れが走り出る）。口寄せ・百兎走 -----
    # 巻物を両手で頭の上へ高く掲げて大きく開き（宙に紙の輪）、つま先で伸び上がって溜め、高く跳ねて、両の掌を足もとの陣へ
    # 叩きつける（1.0）。兎のようにしゃがんだまま顔を上げて群れを見送り、走り切る頃（1.8）に跳ね起きて巻物を高く突き上げる。
    # 着地して決め、膝に手をついて肩で息をする
    u_kakage = M(P(
        sugu, hy=0.0, hpitch=-4, cpitch=-8, hdpitch=-14,
        ro=0.5, ru=0.8, rf=0.12, relb=80, relbz=0.2,
        lo=0.5, lu=0.8, lf=0.12, lelb=80, lelbz=0.2,
        lgf=0.03, rgf=-0.03, rgy=14, lgy=10, lgp=22, rgp=22,
    ), r=((0.3, 0.95, 0), (0, 0, 1)), l=((0.3, 0.95, 0), (0, 0, 1)))
    u_hiraku = M(P(
        u_kakage, hy=0.02, cpitch=-12, hdpitch=-18,
        ro=0.78, ru=0.53, rf=0.06, lo=0.78, lu=0.53, lf=0.06,
        lgp=30, rgp=30,
    ), r=((0.8, 0.6, 0), (0, 0, 1)), l=((0.8, 0.6, 0), (0, 0, 1)))
    u_tobu = M(P(
        u_hiraku, hy=0.34, hpitch=-8, cpitch=-14, hdpitch=-10,
        ro=0.64, ru=0.68, rf=0.0, lo=0.64, lu=0.68, lf=0.0,
        lgu=0.44, rgu=0.4, lgf=0.12, rgf=-0.14, lgp=44, rgp=50,
    ), r=((0.6, 0.8, 0), (0, 0, 1)), l=((0.6, 0.8, 0), (0, 0, 1)))
    # 振り下ろす手は体の前を弧で通す（肩のそばを通すと肘が 1 コマで回る）
    u_furu = M(P(
        sugu, hy=-0.1, hz=0.04, hpitch=18, cpitch=8, hdpitch=0,
        ro=0.2, ru=0.1, rf=0.9, relb=60, relbz=0.0,
        lo=0.2, lu=0.1, lf=0.9, lelb=60, lelbz=0.0,
        lgu=0.16, rgu=0.14, lgf=0.06, rgf=-0.06, lgp=30, rgp=30, lgo=0.1, rgo=0.1, rgy=24, lgy=20,
    ), r=MAE_SHITA, l=MAE_SHITA)
    u_tsuku = M(P(
        sugu, hy=-0.82, hz=0.02, hpitch=44, cpitch=22, hdpitch=-16,
        ro=0.1, ru=-0.86, rf=0.46, relb=60, relbz=0.0,
        lo=0.1, lu=-0.86, lf=0.46, lelb=60, lelbz=0.0,
        lgf=0.1, rgf=-0.04, lgo=0.2, rgo=0.2, rgy=40, lgy=34, lgp=50, rgp=56,
    ), r=MAE_SHITA, l=MAE_SHITA)
    u_haneoki = M(P(
        sugu, hyaw=-10, cyaw=-16, hy=0.3, hpitch=-6, cpitch=-10, hdpitch=-12,
        ro=0.5, ru=0.78, rf=0.1, relb=80, relbz=0.2,
        lo=0.5, lu=-0.5, lf=-0.1, lelb=85, lelbz=0.8,
        lgu=0.36, rgu=0.42, lgf=0.12, rgf=-0.16, lgp=40, rgp=50, rgy=20, lgy=4,
    ), r=((0.3, 0.95, 0.1), (-0.9, 0.3, 0)), l=KOSHI_KOBUSHI)
    u_kime = M(P(
        sugu, hyaw=-14, cyaw=-10, hy=-0.06, hpitch=-3, cpitch=-6, hdpitch=-10, hdroll=6,
        ro=0.52, ru=0.76, rf=0.12, relb=80, relbz=0.2,
        lo=0.46, lu=-0.56, lf=0.0, lelb=85, lelbz=0.7,
        lgf=0.14, rgf=-0.1, rgy=30, lgy=4, lgo=0.04, rgo=0.04,
    ), r=((0.3, 0.95, 0.1), (-0.9, 0.3, 0)), l=KOSHI_KOBUSHI)
    u_iki = M(P(
        sugu, hy=-0.2, hz=0.02, hpitch=28, cpitch=16, hdpitch=14,
        ro=0.2, ru=-0.86, rf=0.4, relb=50, relbz=0.0,
        lo=0.2, lu=-0.86, lf=0.4, lelb=50, lelbz=0.0,
        lgf=0.06, rgf=-0.04, lgo=0.1, rgo=0.1, rgy=24, lgy=18,
    ), r=((0, -0.9, 0.4), (-1, 0, 0)), l=((0, -0.9, 0.4), (-1, 0, 0)))
    usagi = Clip("OtoUsagi", 3.4, [
        K(0.0, tachi),
        K(0.2, u_kakage),
        K(0.38, u_hiraku),
        K(0.64, u_hiraku, hy=-0.1, cpitch=-8, lgp=0, rgp=0, hpitch=4),
        K(0.8, u_tobu),
        K(0.92, u_furu),
        K(1.0, u_tsuku),
        K(1.12, u_tsuku, hy=-0.86, hdpitch=-20),
        K(1.7, u_tsuku, hy=-0.84, hdpitch=-24, hpitch=42),
        K(1.84, u_furu, hy=-0.2, ro=0.4, ru=0.3, rf=0.8, lo=0.4, lu=-0.3, lf=0.6, lgu=0.0, rgu=0.0),
        K(2.0, u_haneoki),
        K(2.2, u_kime),
        K(2.56, u_kime, hy=-0.04, ru=0.79),
        K(2.8, u_iki),
        K(2.98, u_iki, hy=-0.24, cpitch=20, hdpitch=18),
        K(3.16, u_iki, hy=-0.19, cpitch=13, hdpitch=10),
        K(3.4, tachi),
    ], utsu=1.0, fps=30, memo="於兎の乱舞（OtoUsagi）。口寄せ・百兎走。巻物を両手で頭の上へ掲げて大きく開き、高く跳ねて両の掌を足もとの陣へ叩きつける。しゃがんだまま群れを見送り、跳ね起きて巻物を高く突き上げて決め、膝に手をついて息をする")

    k = Clip("Kamae", 2.4, [
        K(0.0, tachi),
        K(0.6, tachi, hy=tachi["hy"] - 0.025, cpitch=1.5),
        K(1.2, tachi, hdroll=5),
        K(1.8, tachi, hy=tachi["hy"] - 0.025, cpitch=1.5, hdroll=2),
        K(2.4, tachi),
    ], loop=True, fps=10, memo="於兎の構え。左足を前に出した半身で、巻物を右手で右胸の前に離して斜めに立て、左腕は外の斜め下へすらっと伸ばして胸を張る。小さく弾む")
    return [harai, kaeshi, korogashi, haneusagi, usagi, k]
