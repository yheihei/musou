"""イチヤ（雑賀・筆・忍びいろは。#412）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #025）にあるのは、忍術「忍びいろは」・武器「筆」・伝令が専門で「筆で綴る虹色の文字が空を舞い、離れた場所へ
メッセージを届ける」ことまで。所作の記述は無いので、下の所作は忍術と武器と役目からの開発の解釈（身軽な伝令。つま先で弾み、
筆は書の運び（入り・送り・撥ね）で大きく振る。忍びいろはは頭の上の宙に 3 画を書いてから、筆先で相手を指して飛ばす）。

- 右手が筆の手（筆先の向き = 指の向き）。左手は腰に当てるか、書く間は外へ開いて釣り合いを取る
- 秒は Config.luau の Kata 節の Kojin の KariIchiya（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import KOSHI, SOTO_SHITA, UE_UCHI, furi_no_karada, kamae, mawaru
from hito_fumikomi import aida, fumikomu

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
MOTSU = ((-0.1, 0.9, 0.4), (-0.95, 0, 0.2))  # 筆を立てて持つ右手（筆先は上・前、掌は内）
SASU = ((0, 0.05, 1), (-1, 0, 0))  # 筆先で前を指す手（指は前、掌は内）
SHITA_MAE = ((0, -0.6, 0.8), (-1, 0, 0))  # 筆先を前の地面へ向ける手


def ichiya(h):
    M = h.mukeru
    # 立ち: 身軽な伝令。右足を少し引いてつま先に乗り、筆を右の胸の前に立てて持ち、左手は腰に当てる。顔は上げる
    tachi = M(dict(
        hyaw=-14, cyaw=-4, hy=-0.02, hpitch=-1, cpitch=-2, hdpitch=-4, hdyaw=6,
        ro=-0.02, ru=-0.34, rf=0.5, relb=40, relbz=0.2,
        lo=0.34, lu=-0.62, lf=-0.1, lelb=85, lelbz=0.7,
        lgf=0.08, rgf=-0.08, rgp=16, lgy=4, rgy=18,
    ), r=MOTSU, l=KOSHI)
    sugu = P(tachi, hyaw=0, cyaw=0, hdyaw=0)
    hiraku = dict(lo=0.66, lu=-0.42, lf=0.2, lelb=40, lelbz=0.5)  # 振る間、外へ開いて釣り合いを取る左腕

    mae_ude = dict(lo=0.4, lu=-0.3, lf=0.6, lelb=45, lelbz=0.2)  # 振りかぶりで前へ出して釣り合いを取る左腕
    ushiro_ude = dict(lo=0.66, lu=-0.36, lf=-0.3, lelb=60, lelbz=0.9)  # 当たりで後ろへ引く左腕
    # 踏み込みの距離（Config.luau の Fumikomi）÷ 脚の長さ 1.68。筆の勢いで体ごと大きく傾き、軽く高く足を上げる
    f15, f10 = 1.5 / 1.68, 1.0 / 1.68
    kuse = dict(katamuki=1.3, kaeshi=1.3, takasa=0.15)

    # ----- 通常 1 段目（IchiyaHarai。0.75 秒、0.4 で当たる。前の箱 8×6）筆払い -----
    # 筆を右の頭の横へ高く振りかぶり（入り）、左足を踏み込んで右上から左下へ斜めに大きく払う（送り）。左の腰の下へ払い抜く
    hk, ha, hn = furi_no_karada(sugu, 1, "l", fumu=0.24, shizumi=0.1, nobi=0.0)
    h_kaburi = M(P(
        hk, ro=0.5, ru=0.56, rf=0.6, relb=75, relbz=0.2, **mae_ude,
    ), r=((0.3, 0.6, -0.75), (0.95, 0, 0.3)), l=SOTO_SHITA)
    h_ataru = M(P(
        ha, ro=-0.1, ru=-0.24, rf=0.95, relb=55, relbz=0.0, **ushiro_ude,
    ), r=((-0.3, -0.3, 0.9), (-0.95, 0, -0.3)), l=SOTO_SHITA)
    h_nuki = M(P(
        hn, ro=-0.56, ru=-0.62, rf=0.46, relb=40, relbz=0.0, **ushiro_ude,
    ), r=((-0.6, -0.7, 0.4), (-0.4, 0, -0.9)), l=SOTO_SHITA)
    harai = fumikomu("IchiyaHarai", 0.75, 0.4, tachi, h_kaburi, h_ataru, h_nuki, "l", susumu=f15, kuse=kuse, furi=(0.3, 0.5), memo="イチヤの通常 1 段目（IchiyaHarai）。筆払い。筆を右の頭の横へ高く振りかぶり、左足を踏み込んで右上から左下へ斜めに大きく払い、左の腰の下へ払い抜く", tsunagu=True)

    # ----- 通常 2 段目（IchiyaHane。0.75 秒、0.35 で当たる。前の扇 半径 10・100 度）撥ね筆 -----
    # 左の腰の下の筆を返して低く沈み、右足を踏み込んで左下から右上へ撥ね上げる（墨が扇に飛ぶ）。つま先で伸び上がって右の上へ抜く
    nk, na, nn = furi_no_karada(sugu, -1, "r", fumu=0.22, shizumi=0.12, nobi=0.0)
    n_kaburi = M(P(
        nk, hy=sugu["hy"] - 0.08, hpitch=8,
        ro=-0.6, ru=-0.6, rf=0.4, relb=40, relbz=0.0, **mae_ude,
    ), r=((-0.7, -0.5, 0.5), (0, -0.7, -0.7)), l=SOTO_SHITA)
    n_ataru = M(P(
        na, ro=0.0, ru=-0.1, rf=0.98, relb=55, relbz=0.0, **ushiro_ude,
    ), r=((0.4, 0.3, 0.86), (0, 0.95, -0.3)), l=SOTO_SHITA)
    n_nuki = M(P(
        nn, hy=sugu["hy"] - 0.02, hpitch=2, cpitch=-6, hdpitch=-8,
        ro=0.6, ru=0.4, rf=0.6, relb=75, relbz=0.3, **ushiro_ude,
    ), r=((0.7, 0.6, 0.3), (0.3, 0.1, -0.95)), l=SOTO_SHITA)
    hane = fumikomu("IchiyaHane", 0.75, 0.35, tachi, n_kaburi, n_ataru, n_nuki, "r", muki=-1, susumu=f10, kuse=dict(kuse, shizumi=0.7), furi=(0.25, 0.46), memo="イチヤの通常 2 段目（IchiyaHane）。撥ね筆。左の腰の下の筆を返して低く沈み、右足を踏み込んで左下から右上へ撥ね上げ、つま先で伸び上がって右の上へ抜く", mae=harai, tsunagu=True)

    # ----- 通常 3 段目（IchiyaHitofude。1.6 秒、0.6 で当たる。前の直線 長さ 18・幅 4）一筆書き -----
    # 筆を右の後ろへ大きく引いて右へひねり、左足を大きく踏み込んで低く沈み、筆先を地面すれすれに前へまっすぐ走らせる。
    # 筆を前へ伸ばし切った低い姿で墨の線を見送り、筆を立てて戻す
    f_hiku = M(P(
        sugu, hyaw=-30, cyaw=-44, hy=-0.12, hz=-0.08, hpitch=6, cpitch=2, hdyaw=36,
        ro=0.62, ru=-0.5, rf=-0.28, relb=80, relbz=0.2,
        lo=-0.2, lu=-0.2, lf=0.8, lelb=40, lelbz=0.0,
        lgf=0.2, rgf=-0.24, rgp=30, rgy=30,
    ), r=((0.4, -0.3, -0.85), (0, -1, 0)), l=((0, 0.3, 0.95), (-1, 0, 0)))
    f_ataru = M(P(
        sugu, hyaw=6, cyaw=18, hy=-0.32, hz=0.4, hpitch=22, cpitch=12, hdpitch=-10,
        ro=-0.04, ru=-0.56, rf=0.78, relb=50, relbz=0.0, **hiraku,
        lgf=0.56, lgy=6, rgf=-0.16, rgp=40,
    ), r=SHITA_MAE, l=SOTO_SHITA)
    f_nuki = M(P(f_ataru, hy=-0.34, hz=0.43, ru=-0.5, rf=0.84), r=((0, -0.4, 0.92), (-1, 0, 0)), l=SOTO_SHITA)
    hitofude = fumikomu(
        "IchiyaHitofude", 1.6, 0.6, tachi, f_hiku, f_ataru, f_nuki, "l", kuse=dict(kuse, mae=0.56, katamuki=0.7, nokoshi=1.12), furi=(0.48, 0.72),
        memo="イチヤの通常 3 段目（IchiyaHitofude）。一筆書き。筆を右の後ろへ大きく引いてひねり、左足を大きく踏み込んで低く沈み、筆先を地面すれすれに前へまっすぐ走らせる。伸ばし切った低い姿で見送る", mae=hane)

    # ----- チャージ（IchiyaOmoji。2.4 秒、1.2 で当たる。前の直線 長さ 28・幅 7）大筆の一文字 -----
    # 前の宙へ大筆で漢字一字（伝）を素早く書き（#487。わいへい 2026-12-10「チャージ攻撃時は素早く漢字を描いてその漢字が
    # ぶっとんでくる」。0.12〜0.65 の間に 7 画。字は前から読む向きなので、書く本人から見て裏返し: 亻は右、云は真ん中寄り。腕が体の真ん中を越えると前腕が返るので越えない）、
    # 筆を両手で頭の上へ掲げて墨を溜め（つま先立ち）、前の地面へ書き下ろして、書いた字を前へ打ち出す。体と足の運びは下の節
    def o_kaku(ro, ru, rf, yubi):
        return M(P(
            sugu, hyaw=-6, cyaw=-4, hy=-0.03, hz=0.06, hpitch=2, cpitch=-2, hdpitch=-8,
            ro=ro, ru=ru, rf=rf, relb=75, relbz=0.2,
            lo=0.6, lu=-0.5, lf=0.2, lelb=40, lelbz=0.5,
            lgp=10,
        ), r=(yubi, (0, -0.3, -0.95) if yubi[2] > 0.5 else (0, 0, 1)), l=SOTO_SHITA)

    # 書く間は手首を決めた 1 つの姿のまま、腕の先の位置だけを動かす（キーごとに手の向きを解くと、前腕のねじりが別の解へ跳ぶ）
    o_kaki = o_kaku(0.3, 0.4, 0.78, (0.2, 0.7, 0.7))

    # 全身を使った大書（2026-12-15 の手直し。#554）。書く手の秒と形（0.12〜0.65 の 7 画）は前のまま、その下で体を運ぶ: 亻は右脚に
    # 乗って縦の画で沈み、云は伸び上がって左脚へ移り、点でもう一度沈む。書き終えたら右足を上げて後ろへ引き、筆を両手で頭の上へ
    # 掲げてつま先立ちになり、1.06 で反って筆先を背の後ろへ倒す。左足を上げて半歩踏み出し、踵を落として腰を折り、腰 → 胸 → 両腕の
    # 順に前の地面へ書き下ろす（筆先は手元より遅れて走る）。筆は左手を離れて地面すれすれを左へ流れ、低い姿のまま飛んだ字を見届けて、
    # 筆を立てて戻す。足は上げて運ぶ（前は踏み込む左足を地面に着けたまま前へ滑らせていた。滑り 1.7）
    l0, r0 = tachi["lgf"], tachi["rgf"]
    r_hiku = -0.34  # 掲げる間に後ろへ引いた右足
    l_fumu = 0.34  # 書き下ろしで半歩踏み出した左足

    def o_ashi(l, r, lu=0.0, ru_=0.0, lp=0.0, rp=0.0):
        return dict(lgf=l, rgf=r, lgu=lu, rgu=ru_, lgp=lp, rgp=rp)

    def o_karada(hx, hy, cyaw, croll, hdpitch, hidari):
        # 書く間の体（腰の左右と上下・胸のひねりと傾き・筆先を追う顔）と、釣り合いを取る左腕の高さ
        return dict(hx=hx, hy=hy, hroll=croll * 0.4, cyaw=cyaw, croll=croll, hdyaw=cyaw * 0.5, hdpitch=hdpitch, lu=hidari)

    o_modosu = M(P(sugu, hx=0.04, hy=-0.08, hz=0.03, ro=0.1, ru=0.2, rf=0.6, relb=70, relbz=0.2, lo=0.6, lu=-0.44, lf=0.24, lelb=40, lelbz=0.5), r=MOTSU, l=SOTO_SHITA)
    # 筆を両手で頭の上へ掲げて、つま先立ちで伸び上がる（筆先は上）
    o_kakage = M(P(
        sugu, hy=-0.05, hz=-0.12, hpitch=-3, cpitch=-8, hdpitch=-12,
        ro=0.2, ru=0.88, rf=0.36, relb=70, relbz=0.0,
        lo=0.06, lu=0.84, lf=0.42, lelb=70, lelbz=0.0,
    ), r=((0, 0.9, -0.44), (-0.95, -0.2, -0.2)), l=((0, 0.9, -0.44), (0.95, -0.2, -0.2)))
    # 反って右脚に乗り、筆先を背の後ろへ倒す
    o_tare = M(P(
        sugu, hy=-0.05, hz=-0.15, hyaw=-6, cyaw=-6, hpitch=-8, cpitch=-19, hdpitch=-8,
        ro=0.2, ru=0.86, rf=0.14, relb=70, relbz=0.0,
        lo=0.06, lu=0.82, lf=0.2, lelb=70, lelbz=0.0,
    ), r=((0, 0.1, -1.0), (-0.95, -0.2, -0.1)), l=((0, 0.1, -1.0), (0.95, -0.2, -0.1)))
    # 踵を落として腰を折り、両手の筆を前の地面へ書き下ろす
    o_utsu = M(P(
        sugu, hy=-0.34, hz=0.1, hyaw=4, cyaw=6, hpitch=33, cpitch=21, hdpitch=-14,
        ro=-0.1, ru=-0.68, rf=0.68, relb=50, relbz=0.0,
        lo=-0.16, lu=-0.62, lf=0.72, lelb=50, lelbz=0.0,
        lgy=6,
    ), r=SHITA_MAE, l=((0, -0.6, 0.8), (1, 0, 0)))
    o_shizumu = P(o_utsu, hy=-0.41, hz=0.12, hpitch=38, cpitch=27, hdpitch=-8, ru=-0.62, lu=-0.56)
    # 筆が左手を離れて、地面すれすれを左へ流れる。左腕は後ろへ開いて釣り合いを取る
    o_nagare = M(P(
        sugu, hx=0.03, hy=-0.37, hz=0.1, hyaw=10, cyaw=28, hpitch=29, cpitch=17, croll=5, hdpitch=-12,
        ro=-0.6, ru=-0.62, rf=0.38, relb=40, relbz=0.0, **ushiro_ude,
        lgy=6,
    ), r=((-0.6, -0.7, 0.4), (-0.4, 0, -0.9)), l=SOTO_SHITA)
    # 低い姿のまま顔を上げて、飛んだ字を見届ける
    o_miru = P(o_nagare, hy=-0.31, hpitch=22, cpitch=11, cyaw=22, croll=3, hdpitch=-16, hdroll=5, ro=-0.52, ru=-0.56, rf=0.42)

    def o_te(a, b, w):
        # 手の向き（ねじりと手首）だけを、姿 a から b へ w だけ進めた値。筆先は手元より遅れて走る
        return {c: a[c] + (b[c] - a[c]) * w for c in ("rtw", "rwf", "rws", "ltw", "lwf", "lws")}

    omoji = Clip("IchiyaOmoji", 2.4, [
        K(0.0, tachi),
        # 亻: 払い（右上から外の下へ）・縦。右脚に乗り、縦の画で沈む
        K(0.12, o_kaki, ro=0.4, ru=0.5, rf=0.7, **o_karada(-0.06, 0.0, -12, -4, -12, -0.42), **o_ashi(l0, r0, lp=6, rp=24)),
        K(0.2, o_kaki, ro=0.5, ru=0.32, rf=0.7, **o_karada(-0.07, -0.05, -14, -6, -6, -0.4), **o_ashi(l0, r0, lp=4, rp=20)),
        K(0.28, o_kaki, ro=0.38, ru=0.42, rf=0.74, **o_karada(-0.06, -0.03, -12, -4, -10, -0.44), **o_ashi(l0, r0, lp=6, rp=22)),
        K(0.36, o_kaki, ro=0.38, ru=0.14, rf=0.82, **o_karada(-0.04, -0.13, -8, -3, 0, -0.52), **o_ashi(l0, r0, lp=2, rp=14)),
        # 云: 横 2 本（右から左へ）・ムの折れと底・点。伸び上がって左脚へ移り、点でもう一度沈む
        K(0.44, o_kaki, ro=0.24, ru=0.5, rf=0.76, **o_karada(-0.01, -0.01, -4, 0, -12, -0.4), **o_ashi(l0, r0, lp=12, rp=22)),
        K(0.5, o_kaki, ro=0.02, ru=0.46, rf=0.8, **o_karada(0.04, -0.04, 4, 4, -10, -0.44), **o_ashi(l0, r0, lp=14, rp=18)),
        K(0.58, o_kaki, ro=0.14, ru=0.28, rf=0.84, **o_karada(0.06, -0.09, 6, 5, -4, -0.5), **o_ashi(l0, r0, lp=10, rp=14)),
        K(0.65, o_kaki, ro=0.0, ru=0.14, rf=0.84, **o_karada(0.07, -0.15, 8, 6, 2, -0.56), **o_ashi(l0, r0, lp=6, rp=10)),
        # 書き終えた筆を、立てて持つ手に戻してから両手で掲げる（前腕のねじりを一気に返さない）。右足を上げて後ろへ引く
        K(0.75, o_modosu, **o_ashi(l0, r0, ru_=0.1, lp=4, rp=30)),
        K(0.81, aida(o_modosu, o_kakage, 0.45, 0.4, 0.35), **o_ashi(l0, r_hiku, ru_=0.1, lp=8, rp=30)),
        K(0.85, aida(o_modosu, o_kakage, 0.7, 0.65, 0.65), **o_ashi(l0, r_hiku, lp=14, rp=30)),
        # つま先立ちで掲げ、反って筆先を背の後ろへ倒す
        K(0.93, o_kakage, **o_ashi(l0, r_hiku, lp=26, rp=30)),
        K(1.0, o_kakage, hy=-0.035, hz=-0.13, cpitch=-11, ru=0.9, lu=0.86, **o_te(o_kakage, o_tare, 0.2), **o_ashi(l0, r_hiku, lp=30, rp=32)),
        K(1.06, o_tare, **o_ashi(l0, r_hiku, lp=26, rp=22)),
        K(1.1, o_tare, hy=-0.06, cpitch=-21, **o_ashi(l0, r_hiku, lp=24, rp=20)),
        # 左足を上げて半歩踏み出し、踵を落として書き下ろす。腰 → 胸 → 両腕の順
        K(1.125, aida(o_tare, o_utsu, 0.28, 0.1, 0.15), **o_te(o_tare, o_utsu, 0.0), **o_ashi(l0 + 0.06, r_hiku, lu=0.1, lp=10, rp=30)),
        K(1.155, aida(o_tare, o_utsu, 0.66, 0.42, 0.44), **o_te(o_tare, o_utsu, 0.08), **o_ashi(l_fumu - 0.04, r_hiku, lu=0.1, lp=4, rp=40)),
        K(1.18, aida(o_tare, o_utsu, 0.92, 0.78, 0.71), **o_te(o_tare, o_utsu, 0.3), **o_ashi(l_fumu, r_hiku, lu=0.01, rp=46)),
        K(1.2, aida(o_tare, o_utsu, 1.0, 0.96, 0.9), **o_te(o_tare, o_utsu, 0.6), **o_ashi(l_fumu, r_hiku, rp=48)),
        K(1.225, o_utsu, **o_te(o_tare, o_utsu, 0.9), **o_ashi(l_fumu, r_hiku, rp=48)),
        # 頭と肩が筆を追って沈み、筆は左へ流れる
        K(1.28, o_shizumu, **o_ashi(l_fumu, r_hiku, rp=44)),
        K(1.38, aida(o_shizumu, o_nagare, 0.5, 0.45, 0.55), **o_ashi(l_fumu, r_hiku, rp=42)),
        K(1.5, o_nagare, **o_ashi(l_fumu, r_hiku, rp=40)),
        # 低いまま字を見届ける
        K(1.68, o_miru, **o_ashi(l_fumu, r_hiku, rp=38)),
        K(1.9, o_miru, hy=-0.33, hpitch=24, hdpitch=-18, hdroll=7, ru=-0.58, **o_ashi(l_fumu, r_hiku, rp=40)),
        # 筆を立てて戻す。左足を引いてから、右足を寄せる
        K(1.98, aida(o_miru, tachi, 0.12, 0.15, 0.12, False), **o_ashi(l_fumu, r_hiku, lu=0.1, lp=6, rp=40)),
        K(2.06, aida(o_miru, tachi, 0.32, 0.35, 0.34, False), **o_ashi(l0, r_hiku, lu=0.1, lp=6, rp=34)),
        K(2.1, aida(o_miru, tachi, 0.42, 0.45, 0.45, False), **o_ashi(l0, r_hiku, rp=32)),
        K(2.16, aida(o_miru, tachi, 0.58, 0.6, 0.62, False), **o_ashi(l0, r_hiku, ru_=0.1, rp=30)),
        K(2.24, aida(o_miru, tachi, 0.78, 0.8, 0.82, False), **o_ashi(l0, r0, ru_=0.1, rp=24)),
        K(2.28, aida(o_miru, tachi, 0.87, 0.88, 0.9, False), **o_ashi(l0, r0, rp=18)),
        K(2.4, tachi),
    ], utsu=1.2, furi=(1.1, 1.5), fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), memo="イチヤのチャージ（IchiyaOmoji）。大筆の一文字。体ごと沈んでは伸びて前の宙へ漢字一字を素早く書き、右足を引いて筆を両手で頭の上へ掲げ、つま先立ちで反って筆先を背の後ろへ倒す。左足を半歩踏み出して踵を落とし、腰を折って前の地面へ書き下ろし、書いた字を打ち出す。筆は地面すれすれを左へ流れ、低い姿で字を見届ける")

    # ----- 忍びいろは（IchiyaIroha。2.7 秒。判定なし。予備動作 1.8 の終わりに字が飛ぶ）-----
    # 筆を頭の上の宙へ掲げ、横・縦・払いの 3 画を宙に書き（1 画ずつ光る）、書き終えた 1.8 に左足を踏み込んで筆先で相手を指し、
    # 字を飛ばす。指した姿を残して筆を立てて戻す
    def i_kaku(ro, ru, rf, yubi):
        return M(P(
            sugu, hyaw=-8, cyaw=-6, hy=-0.02, hpitch=-3, cpitch=-8, hdpitch=-18,
            ro=ro, ru=ru, rf=rf, relb=75, relbz=0.2,
            lo=0.6, lu=-0.5, lf=0.2, lelb=40, lelbz=0.5,
            lgp=10,
        ), r=(yubi, (0, -0.3, -0.95) if yubi[2] > 0.5 else (0, 0, 1)), l=SOTO_SHITA)

    i_sasu = M(P(
        sugu, hyaw=8, cyaw=26, hy=-0.14, hz=0.3, hpitch=10, cpitch=0, hdpitch=-4,
        ro=-0.04, ru=0.0, rf=0.97, relb=50, relbz=0.0,
        lo=0.64, lu=-0.5, lf=-0.2, lelb=40, lelbz=0.8,
        lgf=0.48, lgy=6, rgf=-0.12, rgp=30,
    ), r=SASU, l=SOTO_SHITA)
    iroha = Clip("IchiyaIroha", 2.7, [
        K(0.0, tachi),
        K(0.25, i_kaku(0.4, 0.5, 0.76, (0.2, 0.7, 0.7))),
        # 1 画目（横）: 右から左へ
        K(0.5, i_kaku(0.4, 0.5, 0.76, (0.3, 0.6, 0.75))),
        K(0.75, i_kaku(-0.12, 0.5, 0.84, (0.3, 0.6, 0.75))),
        # 2 画目（縦）: 上から下へ
        K(0.95, i_kaku(0.16, 0.6, 0.74, (0.2, 0.7, 0.7))),
        K(1.25, i_kaku(0.2, 0.3, 0.9, (0.2, 0.6, 0.78))),
        # 3 画目（払い）: 左下へ払って撥ねる
        K(1.45, i_kaku(0.26, 0.5, 0.8, (0.2, 0.7, 0.7))),
        K(1.65, i_kaku(-0.2, 0.36, 0.86, (0.1, 0.6, 0.8))),
        K(1.8, i_sasu),
        K(2.3, i_sasu, hy=-0.16, ru=-0.04),
        K(2.7, tachi),
    ], memo="イチヤの忍びいろは（IchiyaIroha）。筆を頭の上の宙へ掲げて横・縦・払いの 3 画を書き、書き終えた時に左足を踏み込んで筆先で相手を指して字を飛ばす")

    # ----- 乱舞（IchiyaRanbu。5.8 秒。2.0 から 0.3 秒おきに 6 回。半径 18 の円）いろは歌 -----
    # 筆を天へ掲げて伸び上がり、筆先で頭の上に大きな円を描いて溜め、右腕を外へ伸ばして回りながら周りの宙へ字を書き散らし（5 回）、
    # 3.5 に正面で頭の上から最後の一筆を振り下ろして決める。低く残し、立って筆を立てて息をつく
    t_ten = M(P(
        sugu, hy=-0.02, hpitch=-4, cpitch=-10, hdpitch=-18,
        ro=0.34, ru=0.8, rf=0.4, relb=80, relbz=0.2,
        lo=0.34, lu=-0.62, lf=-0.1, lelb=85, lelbz=0.7,
        lgp=24, rgp=24,
    ), r=((0.1, 0.95, 0.2), (-0.95, 0, 0.2)), l=KOSHI)
    t_en = M(P(t_ten, ro=0.6, ru=0.66, rf=0.4), r=((0.5, 0.8, 0.2), (-0.8, 0.5, 0.2)), l=KOSHI)

    def t_mawaru(spin, takasa, ude):
        # 回りながら宙へ書き散らす姿。右腕を外へ伸ばし、筆先を回る向き（体の前）へ向ける。左腕は外へ開く
        return M(P(
            sugu, hyaw=0, cyaw=-12, hy=takasa, hpitch=4, hdpitch=-2, spin=spin,
            ro=0.82, ru=ude, rf=0.3, relb=75, relbz=0.5,
            lo=0.5, lu=-0.5, lf=-0.2, lelb=50, lelbz=0.9,
            lgf=0.1, rgf=-0.1, lgo=0.08, rgo=0.08, lgp=24, rgp=24, rgy=16, lgy=10,
        ), r=((0.3, 0.2, 0.93), (0, -1, 0.2)), l=SOTO_SHITA)

    t_kaburi = M(P(
        sugu, spin=340, hy=-0.03, hz=-0.04, hpitch=-4, cpitch=-8, hdpitch=-10,
        ro=0.3, ru=0.72, rf=0.6, relb=70, relbz=0.0,
        lo=0.6, lu=-0.5, lf=-0.2, lelb=60, lelbz=0.9,
    ), r=((0, 0.5, -0.86), (0, -0.86, -0.5)), l=SOTO_SHITA)
    t_oroshi = M(P(
        sugu, spin=360, hy=-0.3, hz=0.3, hpitch=22, cpitch=12, hdpitch=-8,
        ro=-0.06, ru=-0.56, rf=0.8, relb=50, relbz=0.0,
        lo=0.7, lu=-0.4, lf=-0.3, lelb=50, lelbz=0.9,
        lgf=0.5, rgf=-0.2, rgp=40, lgy=6,
    ), r=SHITA_MAE, l=SOTO_SHITA)
    t_iki = M(P(
        tachi, spin=360, hy=-0.08, hpitch=8, cpitch=10, hdpitch=10,
    ), r=MOTSU, l=KOSHI)
    t_keys = [
        K(0.0, tachi),
        K(0.35, t_ten),
        K(0.75, t_en),
        K(1.15, t_ten, ro=0.2, ru=0.78, rf=0.56),
        K(1.55, t_en),
        K(1.88, t_mawaru(-20, -0.08, 0.14)),
    ]
    for i in range(5):
        t_keys.append(K(2.0 + 0.3 * i, t_mawaru(60.0 * i + 40.0, -0.1 + (0.04 if i % 2 == 0 else -0.04), 0.3 if i % 2 == 0 else -0.06)))
    t_keys += [
        K(3.38, t_kaburi),
        K(3.5, t_oroshi),
        K(3.62, t_oroshi, hy=-0.33),
        K(4.3, t_oroshi, hy=-0.32, hpitch=20),
        K(4.9, t_iki),
        K(5.3, t_iki, hy=-0.1, cpitch=12, hdpitch=12),
        K(5.8, mawaru(tachi, 360)),
    ]
    ranbu = Clip("IchiyaRanbu", 5.8, t_keys, utsu=[2.0 + 0.3 * i for i in range(6)], furi=(1.88, 3.62), memo="イチヤの乱舞（IchiyaRanbu）。いろは歌。筆を天へ掲げて伸び上がり、頭の上に大きな円を描いて溜め、右腕を外へ伸ばして回りながら周りの宙へ字を書き散らし、正面で頭の上から最後の一筆を振り下ろす")

    k = kamae(tachi, "イチヤの構え。右足を少し引いてつま先に乗り、筆を右の胸の前に立てて持ち、左手は腰に当てる。顔を上げて小さく弾む", length=2.0, iki=0.02, mune=1.0, naka=dict(rgp=22, hdroll=4))
    return [harai, hane, hitofude, omoji, iroha, ranbu, k]
