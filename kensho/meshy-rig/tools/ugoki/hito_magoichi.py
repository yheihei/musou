"""孫市（雑賀の首領・回転式の拳銃 2 丁・一発必中。#409）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #034）にあるのは、雑賀の首領で銃の名手・忍術「一発必中」・海賊さながらであることまで。武器は #408 の
回転式の拳銃 2 丁。所作の記述は無いので、下の所作は武器と立場からの開発の解釈（胸を張った首領の余裕。右の銃を肩に担ぎ、左の銃は
腰の横に下げて立つ。撃つたびに反動で腕が跳ね上がる。狙撃は半身で右腕を伸ばし切り、左手を添えて静かに狙う）。

- 両手に銃（銃口の向き = 指の向き、掌は体の内）。武器の見た目はまだ忍者刀（右手）
- 秒は Config.luau の Kata 節の Kojin の KariMagoichi（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻。二丁撃ち・乱れ撃ちは
  続けて当たる時刻の並び）
"""

from hito import K, P, Clip
from hito_clips import furi_no_karada, kamae, mawaru
from hito_fumikomi import aida, fumikaeru, saigo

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
    # 走りの勢いを沈んで受け、肩の銃を返して右の高い所へ振りかぶり、左足を上げて大きく踏み込み、腰→胸→腕の順に回して右の上から
    # 左の下へ殴る。後ろ足は蹴った後に引き付ける（2026-12-14 本人の「硬さがある気がする」の手直し。値の根拠は docs/jinbutsu-ugoki.md）
    jk, ja, jn = furi_no_karada(sugu, 1, "l", fumu=0.24, shizumi=0.1, nobi=0.0)
    j_ushiro = dict(lo=0.62, lu=-0.5, lf=-0.3, lelb=60, lelbz=0.9)  # 当たりで後ろへ引く左腕
    j_shita = P(tachi, hpitch=14, hy=-0.12)
    j_kaburi = M(P(
        jk, hx=-0.06, hy=-0.08, hz=-0.08, hroll=-5, croll=-9, hdroll=7,
        ro=0.66, ru=0.34, rf=0.22, relb=75, relbz=0.5,
        lo=0.5, lu=-0.45, lf=0.35, lelb=60, lelbz=0.3,
    ), r=((-0.55, 0.15, -0.8), (-0.1, -1, 0.1)), l=SAGERU)
    j_tame = P(j_kaburi, hy=-0.13, hz=-0.1, hyaw=-34, cyaw=-54, ro=0.68, ru=0.37)
    j_ataru = M(P(
        ja, hx=0.07, hy=-0.16, hroll=4, croll=8,
        ro=-0.06, ru=-0.06, rf=0.96, relb=60, relbz=0.0, **j_ushiro,
    ), r=((-0.95, -0.1, -0.2), (0, -1, 0.1)), l=SAGERU)
    j_nuki = M(P(
        jn, hx=0.09, hy=-0.21, croll=10,
        ro=-0.5, ru=-0.42, rf=0.6, relb=50, relbz=0.0, **j_ushiro,
    ), r=((-0.6, -0.5, -0.6), (0, -1, 0.1)), l=SAGERU)
    j_sugi = P(j_nuki, hy=-0.23, hyaw=j_nuki["hyaw"] + 4, cyaw=j_nuki["cyaw"] + 9, ro=-0.56, ru=-0.48)

    def j_ashi(lf, lu, lp, rf, ru, rp):
        # 足。前後は始めに立っていた地面からの値（Clip の adv）。左が踏み込む足、右が蹴る足
        return dict(lgf=lf, lgu=lu, lgp=lp, rgf=rf, rgu=ru, rgp=rp)

    J_FUMU = 0.824  # 踏み込み 1.5 スタッド（Config.luau の Fumikomi）÷ 孫市の脚の長さ 1.82
    judai = Clip("MagoichiJudai", 0.8, [
        K(0.0, j_shita, **j_ashi(0.22, 0, 0, -0.2, 0, 16)),
        K(0.1, j_shita, hy=-0.2, hyaw=-18, cyaw=-16, hpitch=16, **j_ashi(0.22, 0, 0, -0.2, 0, 16)),
        K(0.23, j_kaburi, **j_ashi(0.22, 0, 10, -0.2, 0, 14)),
        K(0.335, j_tame, **j_ashi(0.22, 0, 24, -0.2, 0, 20)),
        K(0.385, aida(j_tame, j_ataru, 0.6, 0.42, 0.25, ro=0.58, ru=0.32, rf=0.34), **j_ashi(0.72, 0.13, 8, -0.2, 0, 40)),
        K(0.42, aida(j_tame, j_ataru, 0.92, 0.8, 0.62, ro=0.36, ru=0.14, rf=0.8), **j_ashi(1.06, 0.07, 4, -0.16, 0.03, 54)),
        K(0.45, j_ataru, **j_ashi(1.2, 0.01, 0, 0.1, 0.08, 56)),
        K(0.51, aida(j_ataru, j_nuki, 0.9, 0.85, 0.85), **j_ashi(1.2, 0, 0, 0.46, 0, 46)),
        K(0.53, j_nuki, **j_ashi(1.2, 0, 0, 0.46, 0, 46)),
        K(0.6, j_sugi, **j_ashi(1.2, 0, 0, 0.46, 0, 44)),
        K(0.7, aida(j_sugi, j_shita, 0.08, 0.14, 0.08, False, hy=j_sugi["hy"] - 0.015), **j_ashi(1.2, 0, 0, 0.46, 0, 42)),
        K(0.8, aida(j_sugi, j_shita, 0.24, 0.36, 0.24, False, hy=j_sugi["hy"] + 0.035), **j_ashi(1.2, 0, 0, 0.46, 0, 42)),
    ], utsu=0.45, fps=60, lag=dict(hips=-0.02, chest=-0.01, left=0.03, head=0.02), adv=(0.355, 0.495, J_FUMU), tsunagu=True, memo="孫市の通常 1 段目（MagoichiJudai）。銃床打ち。沈んで勢いを受け、肩の銃を返して右の高い所へ振りかぶり、左足を上げて大きく踏み込み、腰から先に回して右の上から左の下へ殴り、後ろ足を引き付ける")

    # ----- 通常 2 段目（MagoichiNicho。0.85 秒、0.35 と 0.5 で当たる。細い直線 長さ 22・幅 3）二丁撃ち -----
    # 両手の銃を前へそろえて構え、右・左と 1 発ずつ撃つ（撃った腕が反動で跳ね上がり、体が少し後ろへ揺れる）。構えを解く
    n_kamae = M(soroe, r=NERAU, l=NERAU)
    # 撃った側の肩が後ろへ持っていかれ、膝で受ける
    n_migi = M(P(soroe, hy=-0.11, hz=-0.02, hyaw=-5, cyaw=-15, croll=-5, cpitch=-6, hdyaw=3, ru=0.2, rf=0.78), r=HANE, l=NERAU)
    n_hidari = M(P(soroe, hy=-0.12, hz=-0.05, hyaw=5, cyaw=15, croll=5, cpitch=-8, hdyaw=-3, ru=-0.06, rf=0.88, lu=0.2, lf=0.78), r=NERAU, l=HANE)
    # 1 段目を振り抜いた姿から、後ろ足を寄せながら二丁をそろえる。撃ち終えても銃は前に残して 3 段目へ
    n_hajime = saigo(judai)
    nicho = Clip("MagoichiNicho", 0.85, [
        K(0.0, n_hajime),
        K(0.1, aida(n_hajime, n_kamae, 0.5, 0.5, 0.4, hy=-0.16)),
        K(0.22, n_kamae, hy=-0.06, cpitch=-5, lgf=0.2),
        K(0.32, n_kamae, hy=-0.12, hz=0.06, lgf=0.2),
        K(0.35, n_kamae, hy=-0.12, hz=0.06, lgf=0.2),
        K(0.395, n_migi, lgf=0.2),
        K(0.47, n_kamae, hy=-0.1, cyaw=4, ru=-0.1, lgf=0.2),
        K(0.5, n_kamae, hy=-0.11, cyaw=2, lgf=0.2),
        K(0.545, n_hidari, lgf=0.2),
        K(0.65, n_kamae, hy=-0.05, hz=-0.02, cyaw=-3, ru=-0.16, lu=-0.18, lgf=0.2, hdpitch=-6),
        K(0.85, n_kamae, hy=-0.12, hz=0.0, cyaw=-10, ru=-0.12, lu=-0.14, lgf=0.2),
    ], utsu=[0.35, 0.5], fps=60, tsunagu=True, ashi=fumikaeru(n_hajime, P(n_kamae, lgf=0.2), 0.24), memo="孫市の通常 2 段目（MagoichiNicho）。二丁撃ち。両手の銃を前へそろえて構え、右・左と 1 発ずつ撃つ。撃った腕が反動で跳ね上がる")

    # ----- 通常 3 段目（MagoichiRensha。1.95 秒、0.6・0.72・0.84・0.96 で当たる。前の扇 半径 14・90 度）乱れ撃ち -----
    # 低く構えて二丁を右・左・右と振りながら撃ち（扇の右・左・右）、締めの 0.96 で二丁を正面にそろえて撃つ（反動で両腕が
    # 大きく跳ね、半歩下がる）。撃ち終えた姿を残して銃を回して担ぎ直す
    def r_utsu(muki, hane):
        # muki は銃口を振る向き（+ で体の右、- で左。o の向きで書く）、hane は反動の跳ね
        yubi = (-muki * 0.4, 0.05 + hane, 0.9)
        return M(P(
            soroe, hy=-0.16, hz=-0.05 * hane, hx=-0.06 * muki, hroll=-5 * muki, hpitch=8, hyaw=-muki * 8, cyaw=-muki * 22, croll=-muki * 5,
            lgo=0.04, rgo=0.06,
            ro=-0.1 - muki * 0.3, ru=-0.1 + hane * 0.3, rf=0.86, relb=40, relbz=0.0,
            lo=-0.1 + muki * 0.3, lu=-0.1 + hane * 0.3, lf=0.86, lelb=40, lelbz=0.0,
        ), r=(yubi, (-1, 0, 0)), l=((muki * 0.4, 0.05 + hane, 0.9), (-1, 0, 0)))

    r_shime = M(P(soroe, hy=-0.1, hz=-0.06, hpitch=0, cpitch=-10, hdpitch=-8, ru=0.2, lu=0.2, rf=0.8, lf=0.8, rgf=-0.24, rgp=26), r=HANE, l=HANE)
    # 低く沈んで左右の足へ体重を移しながら撃ち、締めの反動で両足が浮いて半歩下がる
    r_soru = P(r_shime, hy=-0.02, hz=-0.1, cpitch=-15, ru=0.3, lu=0.3)
    r_hajime = saigo(nicho)
    rensha = Clip("MagoichiRensha", 1.95, [
        K(0.0, r_hajime),
        K(0.14, r_hajime, hy=-0.2, hpitch=9, cyaw=-18, ru=-0.3, lu=-0.3, rf=0.7, lf=0.7),
        K(0.28, r_utsu(0.0, 0.2), hy=-0.1, cyaw=8),
        K(0.4, r_utsu(0.0, 0.0), hy=-0.18),
        K(0.54, r_utsu(0.6, 0.0), hy=-0.21),
        K(0.6, r_utsu(0.6, 0.0), hy=-0.21),
        K(0.65, r_utsu(0.3, 0.4), hy=-0.13),
        K(0.72, r_utsu(-0.6, 0.0), hy=-0.2),
        K(0.77, r_utsu(-0.3, 0.4), hy=-0.13),
        K(0.84, r_utsu(0.6, 0.0), hy=-0.2),
        K(0.89, r_utsu(0.2, 0.3), hy=-0.14),
        K(0.96, r_utsu(0.0, 0.0), hy=-0.2, hz=0.06),
        K(1.03, r_soru, lgf=0.1, lgu=0.07, rgf=-0.24, rgu=0.06),
        K(1.12, r_shime, hy=-0.2, hz=-0.1, hpitch=6, cpitch=-4, lgf=0.04, rgf=-0.32, ru=0.14, lu=0.14),
        K(1.3, r_shime, hy=-0.1, hz=-0.1, cpitch=-9, lgf=0.04, rgf=-0.32, ru=0.2, lu=0.2),
        K(1.58, r_shime, hy=-0.14, hz=-0.09, cpitch=-6, hdyaw=6, lgf=0.04, rgf=-0.32, ru=0.08, lu=0.06),
        K(1.7, aida(r_shime, tachi, 0.45, 0.4, 0.35), lgf=0.04, rgf=-0.2, rgu=0.06),
        K(1.82, aida(r_shime, tachi, 0.8, 0.75, 0.75), hy=-0.1, lgf=0.07, lgu=0.04, rgf=-0.08),
        K(1.95, tachi, hy=-0.05),
    ], utsu=[0.6, 0.72, 0.84, 0.96], fps=60, ashi=fumikaeru(r_hajime, r_utsu(0.0, 0.0), 0.3), memo="孫市の通常 3 段目（MagoichiRensha）。乱れ撃ち。低く構えて二丁を右・左・右と振りながら撃ち、締めに二丁を正面にそろえて撃つ。反動で両腕が大きく跳ねて半歩下がる")

    # ----- チャージ（MagoichiKomeuchi。2.4 秒、1.2 で当たる。直線 長さ 30・幅 6）込め撃ち -----
    # 肩の銃を下ろしながら右足を半歩引いて沈み、二丁を胸の前で交差する（銃口は上。弾を込める）。0.85 まで後ろの右脚へ乗って息を
    # 吸い（胸が開き、交差した銃が上がり、前の左足は踵が浮く）、1.05 まで息を止めて動かない。1.1 で左足を上げて踏み鳴らし、
    # 腰 → 胸 → 両腕の順に前へ突き出して、銃口をそろえて太い 1 発。反動は手首 → 肘 → 肩 → 胸の順に跳ね、右足を上げて半歩引いて
    # 膝で受ける。体を起こして左足を引き付け、左の銃は相手へ向けたまま、右の銃だけ高く残して相手を見る。左の銃を下げてから右の
    # 銃を肩へ担ぎ直す（2026-12-15 の手直し。#554。その場の技なので adv は無い。足は全部 c_fumi に書き、動かす時は上げて運ぶ）
    KOSA = ((-0.35, 0.8, 0.5), (-0.9, -0.2, -0.3))  # 胸の前で交差した銃（銃口は上・少し前、掌は内。前へ倒すだけで狙う向きになる）
    HIDARI = ("lo", "lu", "lf", "lelb", "lelbz", "ltw", "lwf", "lws")

    def c_aida(a, b, koshi, mune, migi, hidari, **over):
        # 姿 a から b への間の姿。腰・胸・右腕（と頭）・左腕の進み具合を分ける。手は真っすぐ動かす
        h = aida(a, b, koshi, mune, hidari, False)
        return P(aida(a, b, koshi, mune, migi, False), **{c: h[c] for c in HIDARI}, **over)

    def c_ue(y, f):
        # 反動で跳ねた銃（銃口の上と前の向き、掌は内）
        return ((0, y, f), (-1, 0, 0))

    c_kosa = M(P(
        sugu, hy=-0.24, hz=-0.02, hyaw=-10, cyaw=-4, hpitch=13, cpitch=9, hdpitch=10, hdyaw=2,
        ro=-0.46, ru=-0.4, rf=0.46, relb=50, relbz=0.0,
        lo=-0.46, lu=-0.34, lf=0.48, lelb=50, lelbz=0.0,
    ), r=KOSA, l=KOSA)
    # 後ろの右脚に乗って息を吸う。胸が開き、交差した銃が上がる
    c_tame = M(P(
        c_kosa, hx=-0.04, hy=-0.11, hz=-0.12, hyaw=-26, cyaw=-8, hpitch=-1, cpitch=-11, hdpitch=-3, hdyaw=4,
        ro=-0.42, ru=-0.1, rf=0.42, lo=-0.42, lu=-0.04, lf=0.44,
    ), r=KOSA, l=KOSA)
    c_tomeru = P(c_tame, hy=-0.125, hyaw=-27, cpitch=-12, ru=-0.095, lu=-0.035)
    # 撃つ直前に、もう一段沈んで肘を引く
    c_hiki = M(P(
        c_tame, hy=-0.21, hz=-0.12, hyaw=-29, cyaw=-10, hpitch=5, cpitch=-2, hdpitch=0,
        ro=-0.36, ru=-0.2, rf=0.38, lo=-0.36, lu=-0.14, lf=0.4,
    ), r=KOSA, l=KOSA)
    c_utsu = M(P(
        sugu, hy=-0.23, hz=0.1, hyaw=-3, cyaw=1, hpitch=12, cpitch=1, hdpitch=1,
        ro=-0.12, ru=-0.06, rf=0.95, relb=40, relbz=0.0,
        lo=-0.12, lu=-0.06, lf=0.95, lelb=40, lelbz=0.0,
    ), r=NERAU, l=NERAU)
    # 反動の頂点。両肩が後ろへ持っていかれて胸が反る（右の銃のほうが高く跳ね、右肩が余計に引かれる）
    c_hane = P(
        sugu, hx=-0.02, hy=-0.15, hz=-0.09, hyaw=-8, cyaw=-8, hpitch=-7, cpitch=-22, croll=-3, hdpitch=-14, hdyaw=2,
        ro=0.04, ru=0.5, rf=0.6, relb=55, relbz=0.0,
        lo=0.02, lu=0.34, lf=0.72, lelb=50, lelbz=0.0,
    )
    # 引いた右脚の膝で受ける
    c_uke = M(P(
        c_hane, hy=-0.3, hz=-0.15, hyaw=-10, cyaw=-6, hpitch=4, cpitch=-9, croll=0, hdpitch=-3,
        ro=0.08, ru=0.42, rf=0.56, lu=0.14, lf=0.8,
    ), r=c_ue(0.97, 0.24), l=c_ue(0.45, 0.89))
    # 残心。体を起こし、左の銃は相手へ向けたまま、右の銃だけ頭の横に高く残す
    c_zan = M(P(
        sugu, hx=-0.02, hy=-0.1, hz=-0.15, hyaw=-14, cyaw=-6, hpitch=-3, cpitch=-8, hdpitch=-4, hdyaw=6,
        ro=0.26, ru=0.38, rf=0.34, relb=65, relbz=0.0,
        lo=0.0, lu=-0.24, lf=0.84, lelb=40, lelbz=0.0,
    ), r=TEN, l=((0, -0.12, 1), (-1, 0, 0)))
    c_zan2 = P(c_zan, hy=-0.095, cpitch=-8.5, ru=0.35, lu=-0.34, lf=0.78, hdyaw=3, hdpitch=-5)

    # 足（体からの値。位置を変えるのは上げている間だけ）。右足を引く → 左足を踏み鳴らす → 反動で右足を引く → 左足を引き付ける
    # → 右足を戻す
    c_fumi, c_ima = [], {c: tachi.get(c, 0.0) for c in ("lgo", "lgf", "lgu", "lgy", "lgp", "rgo", "rgf", "rgu", "rgy", "rgp")}
    for c_t, c_kae in (
        (0.0, {}),
        (0.1, dict(rgp=12)),
        (0.17, dict(rgf=-0.11, rgu=0.07, rgp=16, rgo=0.07, rgy=22)),
        (0.27, dict(rgf=-0.23, rgu=0.06, rgp=8, rgo=0.09, rgy=28)),
        (0.34, dict(rgf=-0.26, rgu=0.0, rgp=0, rgo=0.1, rgy=30)),
        (0.45, {}),
        (0.85, dict(lgp=14)),
        (1.05, dict(lgp=16)),
        (1.09, dict(lgp=20)),
        (1.125, dict(lgf=0.15, lgu=0.09, lgp=6)),
        (1.165, dict(lgf=0.27, lgu=0.06, lgp=0, rgp=14)),
        (1.19, dict(lgf=0.3, lgu=0.0, rgp=24)),
        (1.225, dict(rgp=30)),
        (1.26, dict(rgf=-0.3, rgu=0.07, rgp=20)),
        (1.31, dict(rgf=-0.39, rgu=0.05, rgp=8)),
        (1.35, dict(rgf=-0.42, rgu=0.0, rgp=0)),
        (1.45, dict(lgp=10)),
        (1.49, dict(lgf=0.26, lgu=0.07, lgp=8)),
        (1.55, dict(lgf=0.13, lgu=0.05, lgp=4)),
        (1.59, dict(lgf=0.1, lgu=0.0, lgp=0)),
        (2.02, dict(rgp=16)),
        (2.07, dict(rgf=-0.37, rgu=0.08, rgp=14, rgo=0.09, rgy=28)),
        (2.17, dict(rgf=-0.12, rgu=0.06, rgp=4, rgo=0.065, rgy=21)),
        (2.23, dict(rgf=-0.08, rgu=0.0, rgp=0, rgo=0.06, rgy=20)),
        (2.4, {}),
    ):
        c_ima = dict(c_ima, **c_kae)
        c_fumi.append((c_t, c_ima))

    komeuchi = Clip("MagoichiKomeuchi", 2.4, [
        K(0.0, tachi),
        # 胸を張って息を入れてから、肩の銃を下ろす。右腕が先、左腕が後
        K(0.12, tachi, hy=-0.012, cpitch=-8, ru=-0.08, lu=-0.8, lf=0.2),
        K(0.22, c_aida(tachi, c_kosa, 0.5, 0.4, 0.6, 0.3)),
        K(0.33, c_aida(tachi, c_kosa, 0.92, 0.85, 1.0, 0.75)),
        K(0.42, c_kosa),
        # 銃を打ち合わせて込める
        K(0.5, c_kosa, hy=-0.25, ru=-0.42, lu=-0.36, hdpitch=11),
        # 後ろ脚へ乗って息を吸い、止める
        K(0.85, c_tame),
        K(1.05, c_tomeru),
        K(1.11, c_hiki),
        # 腰 → 胸 → 両腕の順に突き出す（腰が先に開く間、胸は残す）
        K(1.135, c_aida(c_hiki, c_utsu, 0.4, 0.12, 0.05, 0.05, cyaw=-18)),
        K(1.165, c_aida(c_hiki, c_utsu, 0.8, 0.5, 0.36, 0.36)),
        K(1.188, c_aida(c_hiki, c_utsu, 0.97, 0.9, 0.82, 0.82)),
        K(1.2, c_utsu),
        # 反動。手首 → 肘 → 肩 → 胸の順に跳ね、体はまだ前へ押している
        K(1.222, M(P(c_utsu, hy=-0.24, hz=0.115, ru=-0.03, lu=-0.035), r=c_ue(0.4, 0.92), l=c_ue(0.4, 0.92))),
        K(1.25, M(c_aida(c_utsu, c_hane, 0.08, 0.15, 0.42, 0.38, hy=-0.235), r=c_ue(0.72, 0.7), l=c_ue(0.68, 0.73))),
        K(1.29, M(c_aida(c_utsu, c_hane, 0.4, 0.6, 0.85, 0.8), r=c_ue(0.86, 0.5), l=c_ue(0.82, 0.57))),
        K(1.34, M(c_hane, r=c_ue(0.93, 0.36), l=c_ue(0.88, 0.47))),
        K(1.42, c_uke),
        K(1.58, c_zan),
        K(1.78, c_zan, hy=-0.115, cpitch=-6.5, ru=0.36, lu=-0.3, lf=0.81, hdyaw=4),
        K(1.95, c_zan2),
        # 左の銃を下げてから、右の銃を肩へ担ぎ直す
        K(2.08, c_aida(c_zan2, tachi, 0.3, 0.3, 0.12, 0.55)),
        K(2.2, c_aida(c_zan2, tachi, 0.75, 0.7, 0.5, 0.95)),
        K(2.31, c_aida(c_zan2, tachi, 0.96, 0.95, 0.92, 1.0, hy=-0.045, hdyaw=tachi["hdyaw"], hdpitch=tachi["hdpitch"])),
        K(2.4, tachi),
    ], utsu=1.2, fps=60, lag=dict(head=0.02), ashi=c_fumi, memo="孫市のチャージ（MagoichiKomeuchi）。込め撃ち。右足を引いて沈み、二丁を胸の前で交差して後ろ脚に乗って溜め、息を止めてから左足を踏み鳴らして両腕を前へ突き出し、銃口をそろえて太い 1 発。反動で手首から順に跳ね上がって半歩下がり、右の銃だけ高く残して相手を見る")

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
