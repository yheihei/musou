"""久遠（雑賀・鬼火・猫の目の選択。#413）の動きのキー（#463）。hito_clips.py の IGA4 から呼ばれる。

公式（NINJAMCP #033）にあるのは、忍術「猫の目の選択」・武器「鬼火」・猫又と同郷で年上・神出鬼没・「幸福な未来」を選び取る
ことまで。所作の記述は無いので、下の所作は忍術と武器と人柄からの開発の解釈（猫のように低く構え、手を前足のように丸めて鬼火を
まとう。打つ時はしなやかに伸びて、打った後は猫のように軽く跳び退く。猫の目は手で目の前に輪を作って行く末を覗く）。

- 武器を持たない。両手に鬼火をまとう（見た目は描き手の役目で、今は無い）。武器の見た目はまだ忍者刀
- 秒は Config.luau の Kata 節の Kojin の KariKuon（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import SOTO_SHITA, UE_MAE, furi_no_karada, kamae, mawaru
from hito_fumikomi import aida, fumikaeru, fumikomu, saigo

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
MAEASHI = ((-0.2, -0.45, 0.85), (0, -0.88, -0.45))  # 前足のように丸めた手（指は前・下、掌は下）
TSUME = ((0, 0.4, 0.9), (0, -0.9, 0.4))  # 爪を立てて前へ出す手（指は前・上、掌は前・下）
UE = ((0.2, 0.1, 0.97), (0, 1, 0))  # 掌を上へ向けて差し出す手（鬼火を載せる）
HIRAKU = ((1, -0.1, 0.3), (0, -0.4, 0.9))  # 外へ払って開いた手（指は外、掌は前）


def kuon(h):
    M = h.mukeru
    # 立ち: 猫のように腰を落として少し前へ傾け、両手を前足のように胸の前で丸める。首をかしげる
    tachi = M(dict(
        hyaw=-12, cyaw=-4, hy=-0.1, hz=0.0, hpitch=10, cpitch=6, hdpitch=-8, hdroll=8, hdyaw=4,
        ro=-0.06, ru=-0.42, rf=0.58, relb=40, relbz=0.0,
        lo=0.02, lu=-0.5, lf=0.52, lelb=40, lelbz=0.0,
        lgf=0.12, rgf=-0.1, rgp=20, lgy=6, rgy=14,
    ), r=MAEASHI, l=MAEASHI)
    sugu = P(tachi, hyaw=0, cyaw=0, hdyaw=0, hdroll=0)
    ushiro = dict(lo=0.56, lu=-0.62, lf=-0.2, lelb=40, lelbz=0.8)  # 打つ間、外・後ろへ流す左腕

    mae_ude = dict(lo=0.2, lu=-0.3, lf=0.7, lelb=40, lelbz=0.0)  # 振りかぶりで前へ出す左の前足
    # 踏み込みの距離（Config.luau の Fumikomi）÷ 脚の長さ 1.98。猫のように深く沈んでから、高く足を上げて跳ね出す
    f15, f10 = 1.5 / 1.98, 1.0 / 1.98
    kuse = dict(shizumi=1.25, takasa=0.17)

    # ----- 通常 1 段目（KuonTsume。0.75 秒、0.4 で当たる。前の箱 8×6）猫の爪 -----
    # 右の前足を頭の横へ振りかぶり（爪を立てる）、右足を踏み込んで右上から左下へ引っ掻き下ろす。左の腰の前へ掻き抜く
    tk, ta, tn = furi_no_karada(sugu, 1, "r", fumu=0.26, shizumi=0.08, nobi=0.0)
    t_kaburi = M(P(
        tk, ro=0.46, ru=0.52, rf=0.56, relb=75, relbz=0.2, **mae_ude,
    ), r=((0.2, 0.95, 0.2), (0, 0.2, 0.97)), l=SOTO_SHITA)
    t_ataru = M(P(
        ta, ro=-0.06, ru=-0.24, rf=0.94, relb=50, relbz=0.0, **ushiro,
    ), r=TSUME, l=SOTO_SHITA)
    t_nuki = M(P(
        tn, ro=-0.5, ru=-0.6, rf=0.5, relb=40, relbz=0.0, **ushiro,
    ), r=((-0.4, -0.7, 0.6), (-0.3, -0.6, -0.75)), l=SOTO_SHITA)
    tsume = fumikomu("KuonTsume", 0.75, 0.4, tachi, t_kaburi, t_ataru, t_nuki, "r", susumu=f15, kuse=kuse, memo="久遠の通常 1 段目（KuonTsume）。猫の爪。右の前足を頭の横へ振りかぶって爪を立て、右足を踏み込んで右上から左下へ引っ掻き下ろす", tsunagu=True)

    # ----- 通常 2 段目（KuonHarai。0.75 秒、0.35 で当たる。前の扇 半径 10・120 度）鬼火払い -----
    # 右の掌に鬼火を載せて左の胸の前へ引き、左足を踏み込んで左から右へ水平に払う。右手を右の外へ払い抜く（左手は前足のまま）
    nk, na, nn = furi_no_karada(sugu, -1, "l", fumu=0.22, shizumi=0.1, nobi=0.0)
    n_kaburi = M(P(
        nk, ro=-0.56, ru=-0.5, rf=0.55, relb=45, relbz=0.0,
        lo=0.3, lu=-0.6, lf=0.3, lelb=40, lelbz=0.3,
    ), r=((-0.8, 0.1, 0.55), (0, 1, 0)), l=MAEASHI)
    n_ataru = M(P(
        na, ro=-0.04, ru=-0.12, rf=0.96, relb=55, relbz=0.0,
        lo=0.3, lu=-0.6, lf=0.3, lelb=40, lelbz=0.3,
    ), r=((0.1, 0.05, 0.99), (0, 1, 0)), l=MAEASHI)
    n_nuki = M(P(
        nn, ro=0.66, ru=0.3, rf=0.52, relb=70, relbz=0.4,
        lo=0.3, lu=-0.6, lf=0.3, lelb=40, lelbz=0.3,
    ), r=((0.8, 0.4, 0.45), (-0.3, 0.9, 0)), l=MAEASHI)
    harai = fumikomu("KuonHarai", 0.75, 0.35, tachi, n_kaburi, n_ataru, n_nuki, "l", muki=-1, susumu=f10, kuse=dict(kuse, shizumi=1.0), memo="久遠の通常 2 段目（KuonHarai）。鬼火払い。右の掌に鬼火を載せて左の胸の前へ引き、左足を踏み込んで左から右へ水平に払い、右の外へ払い抜く", mae=tsume, tsunagu=True)

    # ----- 通常 3 段目（KuonHaze。1.6 秒、0.6 で当たる。足元の円 半径 9）鬼火爆ぜ -----
    # 両手を頭の上へ跳ね上げて鬼火を掲げ、つま先で伸び上がってから、深くしゃがみながら両の掌で足元の地面へ叩き落とす。
    # 爆ぜた後、猫のように四つ足の低い姿で残り、後ろへ軽く跳び退いて構え直す
    z_kakage = M(P(
        sugu, hy=0.0, hpitch=-4, cpitch=-8, hdpitch=-14,
        ro=0.4, ru=0.7, rf=0.5, relb=80, relbz=0.2,
        lo=0.4, lu=0.7, lf=0.5, lelb=80, lelbz=0.2,
        lgp=26, rgp=26,
    ), r=((0.2, 0.7, 0.7), (0, 0.7, -0.7)), l=((0.2, 0.7, 0.7), (0, 0.7, -0.7)))
    z_tataku = M(P(
        sugu, hy=-0.6, hz=0.08, hpitch=36, cpitch=20, hdpitch=-14,
        ro=0.06, ru=-0.84, rf=0.44, relb=50, relbz=0.0,
        lo=0.06, lu=-0.84, lf=0.44, lelb=50, lelbz=0.0,
        lgf=0.16, rgf=-0.1, lgo=0.12, rgo=0.12, rgp=50, lgp=40, rgy=24, lgy=20,
    ), r=((0, -0.6, 0.8), (0, -0.8, -0.6)), l=((0, -0.6, 0.8), (0, -0.8, -0.6)))
    z_tobu = M(P(
        sugu, hy=-0.02, hz=-0.14, hpitch=-2, cpitch=0, hdpitch=-8,
        ro=0.2, ru=-0.5, rf=0.5, relb=50, relbz=0.0,
        lo=0.2, lu=-0.5, lf=0.5, lelb=50, lelbz=0.0,
        lgu=0.22, rgu=0.18, lgf=0.1, rgf=-0.04, lgp=30, rgp=36,
    ), r=MAEASHI, l=MAEASHI)
    # 沈んで力を溜め、両足で跳び上がり、落ちる勢いで叩く。叩いた後は止めず、弾んでから息を整える
    z_shizumi = P(tachi, hy=-0.28, hpitch=20, cpitch=14, hdpitch=-12, ru=-0.7, lu=-0.74, rf=0.2, lf=0.2)
    z_tobiage = P(z_kakage, hy=0.07, cpitch=-12, ru=0.74, lu=0.74, lgu=0.2, rgu=0.16, lgf=0.16, rgf=-0.06, lgp=34, rgp=40)
    z_hajime = saigo(harai)
    haze = Clip("KuonHaze", 1.6, [
        K(0.0, z_hajime),
        K(0.15, aida(z_hajime, z_shizumi, 0.85, 0.8, 0.8)),
        K(0.34, z_kakage, hy=-0.05),
        K(0.44, z_tobiage),
        K(0.53, aida(z_tobiage, z_tataku, 0.5, 0.5, 0.25), lgu=0.14, rgu=0.12),
        K(0.6, z_tataku),
        K(0.67, z_tataku, hy=-0.64, hpitch=39),
        K(0.8, z_tataku, hy=-0.54, hpitch=30, cpitch=16, hdpitch=-8),
        K(0.95, z_tataku, hy=-0.6, hpitch=34, croll=4, hdroll=-6, hdpitch=-16),
        K(1.12, z_tataku, hy=-0.64, croll=2, hdroll=-2, hdpitch=-20),
        K(1.3, z_tobu),
        K(1.43, tachi, hy=-0.2, hpitch=16),
        K(1.6, tachi),
    ], utsu=0.6, fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), ashi=fumikaeru(z_hajime, P(tachi, lgp=20, rgp=26), 0.34), memo="久遠の通常 3 段目（KuonHaze）。鬼火爆ぜ。両手を頭の上へ跳ね上げて鬼火を掲げ、深くしゃがみながら両の掌で足元の地面へ叩き落とす。四つ足の低い姿で残り、後ろへ軽く跳び退く")

    # ----- チャージ（KuonOnibiWa。2.4 秒、1.2 で当たる。足元の円 半径 12）鬼火の輪 -----
    # 両の掌を上へ向けて腰の前で鬼火をすくい、両腕を左右へ広げてつま先でひと回りして鬼火を体の周りに巡らせ、正面で両手を胸の前へ
    # 寄せて縮こまって溜め、1.2 で両腕を左右へ弾き開いて鬼火を外へ弾く。開いた姿を残す
    w_sukuu = M(P(
        sugu, hy=-0.16, hpitch=14, cpitch=10, hdpitch=8,
        ro=-0.16, ru=-0.56, rf=0.5, relb=35, relbz=0.0,
        lo=-0.16, lu=-0.56, lf=0.5, lelb=35, lelbz=0.0,
    ), r=UE, l=UE)

    def w_mau(spin, takasa):
        return M(P(
            sugu, hy=takasa, hpitch=2, cpitch=-4, hdpitch=-6, spin=spin,
            ro=0.82, ru=-0.1, rf=0.36, relb=70, relbz=0.2,
            lo=0.82, lu=-0.1, lf=0.36, lelb=70, lelbz=0.2,
            lgf=0.04, rgf=-0.04, lgp=26, rgp=26, lgy=8, rgy=8,
        ), r=((0.9, 0.1, 0.3), (0, 1, 0)), l=((0.9, 0.1, 0.3), (0, 1, 0)))

    w_chijimu = M(P(
        sugu, spin=360, hy=-0.3, hpitch=20, cpitch=16, hdpitch=12,
        ro=-0.3, ru=-0.4, rf=0.48, relb=40, relbz=0.0,
        lo=-0.3, lu=-0.44, lf=0.46, lelb=40, lelbz=0.0,
        lgo=0.06, rgo=0.06, rgp=20, lgp=20,
    ), r=MAEASHI, l=MAEASHI)
    w_hajiku = M(P(
        sugu, spin=360, hy=-0.14, hz=0.02, hpitch=0, cpitch=-8, hdpitch=-10,
        ro=0.86, ru=0.06, rf=0.3, relb=60, relbz=0.4,
        lo=0.86, lu=0.06, lf=0.3, lelb=60, lelbz=0.4,
        lgo=0.14, rgo=0.14, lgy=12, rgy=12,
    ), r=HIRAKU, l=HIRAKU)
    onibiwa = Clip("KuonOnibiWa", 2.4, [
        K(0.0, tachi),
        K(0.22, w_sukuu),
        K(0.42, w_mau(90, -0.06)),
        K(0.62, w_mau(210, -0.04)),
        K(0.82, w_mau(330, -0.06)),
        K(0.95, w_chijimu),
        K(1.12, w_chijimu, hy=-0.34, cpitch=20),
        K(1.2, w_hajiku),
        K(1.32, w_hajiku, hy=-0.16, ru=0.1, lu=0.1),
        K(1.95, w_hajiku, hy=-0.14, ru=-0.1, lu=-0.1),
        K(2.4, mawaru(tachi, 360)),
    ], utsu=1.2, memo="久遠のチャージ（KuonOnibiWa）。鬼火の輪。両の掌で腰の前の鬼火をすくい、両腕を広げてつま先でひと回りして巡らせ、正面で縮こまって溜め、両腕を左右へ弾き開いて鬼火を外へ弾く")

    # ----- 猫の目の選択（KuonNekonome。2.1 秒。判定なし。予備動作 1.2 の終わりに鬼火の柱が立つ）-----
    # 右手の指で輪を作って右目の前へ寄せ、首をかしげて目を細め、相手の行く末を覗く（体を少し左右へ揺らして読む）。
    # 読み切った 1.2 で右手で印の所を指し、指したまま残して前足の構えへ戻る
    n_nozoku = M(P(
        sugu, hyaw=-10, hy=-0.08, hpitch=2, cpitch=-4, hdpitch=-4, hdroll=14, hdyaw=-6,
        ro=-0.12, ru=0.32, rf=0.8, relb=60, relbz=0.0,
        lo=0.0, lu=-0.5, lf=0.5, lelb=40, lelbz=0.0,
    ), r=((-0.2, 0.3, 0.93), (-0.4, -0.85, 0.3)), l=MAEASHI)
    n_sasu = M(P(
        sugu, hyaw=6, cyaw=20, hy=-0.14, hz=0.16, hpitch=10, hdpitch=-2,
        ro=-0.04, ru=-0.14, rf=0.96, relb=50, relbz=0.0,
        lo=0.5, lu=-0.66, lf=-0.1, lelb=40, lelbz=0.7,
        lgf=0.34, rgf=-0.1, rgp=24,
    ), r=((0, -0.1, 1), (-1, 0, 0)), l=SOTO_SHITA)
    nekonome = Clip("KuonNekonome", 2.1, [
        K(0.0, tachi),
        K(0.25, n_nozoku),
        K(0.55, n_nozoku, hx=0.04, hdroll=18, hroll=3),
        K(0.85, n_nozoku, hx=-0.04, hdroll=10, hroll=-3),
        K(1.08, n_nozoku, hy=-0.1, hdroll=16),
        K(1.2, n_sasu),
        K(1.7, n_sasu, hy=-0.12),
        K(2.1, tachi),
    ], memo="久遠の猫の目の選択（KuonNekonome）。右手の指の輪を右目の前へ寄せ、首をかしげて目を細め、体を左右へ揺らして相手の行く末を覗く。読み切ったら右手で印の所を指す")

    # ----- 鬼火（KuonOnibi。1.5 秒。判定なし。予備動作 0.8 の終わりに火の玉を放つ）-----
    # 両の掌を胸の前で合わせるように寄せて鬼火を育て、右手に載せて右の腰の後ろへ引き、0.8 で左足を踏み込んで下手から前へ
    # ふわりと放る。放った手を前へ差し出したまま見送る
    o_sodateru = M(P(
        sugu, hy=-0.14, hpitch=12, cpitch=10, hdpitch=10,
        ro=-0.24, ru=-0.36, rf=0.52, relb=40, relbz=0.0,
        lo=-0.24, lu=-0.3, lf=0.54, lelb=40, lelbz=0.0,
    ), r=UE, l=((0.2, 0.1, 0.97), (0, -1, 0)))
    o_hiku = M(P(
        sugu, hyaw=-24, cyaw=-30, hy=-0.18, hz=-0.04, hpitch=12, cpitch=6, hdyaw=24,
        ro=0.46, ru=-0.72, rf=-0.1, relb=40, relbz=0.4,
        lo=-0.2, lu=-0.3, lf=0.7, lelb=40, lelbz=0.0,
        lgf=0.16, rgf=-0.16, rgp=24,
    ), r=((0.1, 0.05, 0.99), (0, 1, 0)), l=UE_MAE)
    o_hanasu = M(P(
        sugu, hyaw=6, cyaw=20, hy=-0.16, hz=0.26, hpitch=8, cpitch=-2, hdpitch=-8,
        ro=-0.04, ru=-0.16, rf=0.92, relb=50, relbz=0.0,
        lo=0.5, lu=-0.66, lf=-0.1, lelb=40, lelbz=0.7,
        lgf=0.42, lgy=6, rgf=-0.12, rgp=30,
    ), r=UE, l=SOTO_SHITA)
    onibi = Clip("KuonOnibi", 1.5, [
        K(0.0, tachi),
        K(0.25, o_sodateru),
        K(0.45, o_sodateru, hy=-0.16, ru=-0.32, lu=-0.26),
        K(0.66, o_hiku),
        K(0.8, o_hanasu),
        K(1.2, o_hanasu, hy=-0.14, ru=-0.1),
        K(1.5, tachi),
    ], memo="久遠の鬼火（KuonOnibi）。両の掌を胸の前で寄せて鬼火を育て、右手に載せて右の腰の後ろへ引き、左足を踏み込んで下手から前へふわりと放る。差し出した手で見送る")

    # ----- 乱舞（KuonRanbu。5.8 秒。2.0 から 0.3 秒おきに 6 回。半径 20 の円）百鬼の鬼火 -----
    # 両手を頭の上へ掲げて鬼火を呼び集め（縮こまっては伸び上がる猫の伸び）、両腕を左右へ広げて回りながら鬼火を撒き散らし（5 回）、
    # 3.5 に正面で両の掌を足元へ叩きつけて締める。四つ足の低い姿で残り、立って首をかしげる
    r_atsume = M(P(
        sugu, hy=-0.04, hpitch=-4, cpitch=-10, hdpitch=-16,
        ro=0.44, ru=0.72, rf=0.46, relb=80, relbz=0.2,
        lo=0.44, lu=0.72, lf=0.46, lelb=80, lelbz=0.2,
        lgp=20, rgp=20,
    ), r=((0.2, 0.7, 0.7), (0, 0.7, -0.7)), l=((0.2, 0.7, 0.7), (0, 0.7, -0.7)))

    def r_mawaru(spin, takasa, ude):
        return M(P(
            sugu, hy=takasa, hpitch=6, cpitch=-2, hdpitch=-2, spin=spin,
            ro=0.84, ru=ude, rf=0.3, relb=70, relbz=0.3,
            lo=0.84, lu=-ude * 0.5 - 0.1, lf=0.3, lelb=70, lelbz=0.3,
            lgf=0.08, rgf=-0.08, lgo=0.1, rgo=0.1, lgp=24, rgp=24, rgy=16, lgy=16,
        ), r=HIRAKU, l=HIRAKU)

    r_keys = [
        K(0.0, tachi),
        K(0.3, w_sukuu),
        K(0.7, r_atsume),
        K(1.1, w_chijimu, spin=0),
        K(1.5, r_atsume, hy=-0.02),
        K(1.88, r_mawaru(-20, -0.12, 0.1)),
    ]
    for i in range(5):
        r_keys.append(K(2.0 + 0.3 * i, r_mawaru(60.0 * i + 40.0, -0.16 + (0.04 if i % 2 == 0 else -0.04), 0.2 if i % 2 == 0 else -0.1)))
    r_keys += [
        K(3.38, z_kakage, spin=340),
        K(3.5, z_tataku, spin=360),
        K(3.62, z_tataku, spin=360, hy=-0.62),
        K(4.3, z_tataku, spin=360, hy=-0.58, hdpitch=-18),
        K(4.9, tachi, spin=360, hy=-0.14, hdroll=14),
        K(5.3, tachi, spin=360, hy=-0.12, hdroll=-6),
        K(5.8, mawaru(tachi, 360)),
    ]
    ranbu = Clip("KuonRanbu", 5.8, r_keys, utsu=[2.0 + 0.3 * i for i in range(6)], memo="久遠の乱舞（KuonRanbu）。百鬼の鬼火。両手を頭の上へ掲げて鬼火を呼び集め、両腕を左右へ広げて回りながら撒き散らし、正面で両の掌を足元へ叩きつける。四つ足の低い姿で残り、立って首をかしげる")

    k = kamae(tachi, "久遠の構え。猫のように腰を落として少し前へ傾け、両手を前足のように胸の前で丸め、首をかしげる。ゆっくり首を振る", length=3.2, iki=0.012, mune=1.2, naka=dict(hdroll=-4, hdyaw=-8))
    return [tsume, harai, haze, onibiwa, nekonome, onibi, ranbu, k]
