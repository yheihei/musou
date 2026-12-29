"""ハヤテ（伊賀の首領・味方の大将。#572）の型の動きのキー。hito_clips.py の IGA1 が読む。

公式の画は素手で、左の前腕に籠手。相棒の鷹ナルカミ（NarukamiController）。首領だけが出す型（Config.luau の Kata 節の Shuryo）と、
共通の旋風（Senpu）の 3 本を書く。構え（Kamae）は書かない（待機は公開したクリップのまま）。
- 秒は Config.luau の書いた秒（攻撃の速さ 1.44 で割る前）。再生の側が同じ倍で縮める（Ugoki.BAI）
- 素手。リグに指の骨は無いので、手は開いたまま。拳と掌の向きを、指の向きと掌の向きで書く
- 腕は脚の約 0.73 倍。拳を地面へ着けるのは、片膝を落として胸を大きく前へ倒した姿だけ
- 3 本とも踏み込み（Fumikomi）の無いその場の型。足は上げて運び、着けた足は動かさない（Clip の ashi）
"""

from hito import DEFAULTS, K, P, Clip
from hito_fumikomi import aida
from hito_hayate_tsujo import tsujo

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
SAGE = ((0, -1, 0.3), (-0.3, -0.3, -0.9))  # 下げて軽く握った拳
KAKAGE = ((0.1, 1, 0.1), (0, 0, 1))  # 頭の上へ掲げた拳（指は上、掌を前へ）
JIMEN = ((0, -1, 0.2), (0, -0.2, -1))  # 地面を打った拳（指は下、甲を前へ）
KAMAE = ((-0.3, 0.6, 0.75), (-0.9, 0.1, 0.2))  # 顔の前に立てた拳（籠手の構え）
OSU = ((-0.15, 0.8, 0.55), (0, -0.55, 0.85))  # 前へ押し放つ掌（指は上、掌を前へ）
TAMERU_R = ((-0.2, 0.0, 1), (-0.85, 0.5, 0))  # 腰へ引いた右の掌（指は前、掌を内・上へ）
TAMERU_L = ((0.2, -0.1, 1), (0.4, -0.9, 0))  # 腰へ引いた左の掌（右の掌の上に重ねる。掌を下へ）
SOTO = ((1, -0.2, 0.2), (0, -1, 0))  # 外へ開いた手（指は外、掌は下）


def massugu(o, u, f):
    """腕の向き（肩から手首。o 外・u 上・f 前）へ真っすぐ向けた拳（甲は上）"""
    return ((o, u, f), (0, -1, 0))


def hayate(h):
    M = h.mukeru

    def oku(pose, r=None, l=None):
        # 姿 pose の手首を、世界の点 r・l（リグの長さ）に置いた値の表。体が沈んでも、地面や前へ出した手を動かさない
        c = {**DEFAULTS, **pose}
        tsuku = [x for x in (("r", "Right", -1.0, r), ("l", "Left", 1.0, l)) if x[3] is not None]
        for _ in range(10):
            pos = h.pose(c)[1]
            for pre, side, sign, saki in tsuku:
                ima = pos[side + "Hand"]
                c[pre + "o"] += sign * (saki[0] - ima[0]) / h.arm[side]
                c[pre + "u"] += (saki[1] - ima[1]) / h.arm[side]
                c[pre + "f"] += (saki[2] - ima[2]) / h.arm[side]
        pos = h.pose(c)[1]
        for pre, side, sign, saki in tsuku:
            zure = max(abs(a - b) for a, b in zip(pos[side + "Hand"], saki))
            if zure > 0.01 * h.arm[side]:
                raise ValueError(f"oku: {side} の手が届かない（ずれ {zure / h.arm[side]:.2f}）")
        return P(pose, **{pre + k: round(c[pre + k], 4) for pre, _, _, _ in tsuku for k in "ouf"})

    def te_no_ichi(pose, side):
        return h.pose({**DEFAULTS, **pose})[1][side + "Hand"]

    # 立ち: 左足を少し前に置いて膝を緩め、腰を右へ少し開く。左の籠手を腹の前へ出し、右の拳は腰の横に下げる。顔は前
    T_ASHI = dict(lgo=0.04, lgf=0.08, lgu=0.0, lgp=0.0, lgy=10.0, rgo=0.06, rgf=-0.06, rgu=0.0, rgp=0.0, rgy=20.0)
    tachi = M(dict(
        hyaw=-8, cyaw=-4, hy=-0.05, hpitch=4, cpitch=3, hdyaw=6, hdpitch=-2,
        ro=0.2, ru=-0.8, rf=0.26, relb=45, relbz=0.3,
        lo=0.04, lu=-0.62, lf=0.48, lelb=55, lelbz=0.1,
        **T_ASHI,
    ), r=SAGE, l=((0, -0.6, 0.8), (-0.3, -0.8, -0.5)))

    def ashi(t, l=None, r=None, lu=0.0, ru=0.0, lp=0.0, rp=0.0, ly=None, ry=None):
        # 足のキー（Clip の ashi）。l・r は (外, 前)。無ければ立ちの所
        lo_, lf_ = l or (T_ASHI["lgo"], T_ASHI["lgf"])
        ro_, rf_ = r or (T_ASHI["rgo"], T_ASHI["rgf"])
        return (t, dict(
            lgo=lo_, lgf=lf_, lgu=lu, lgp=lp, lgy=T_ASHI["lgy"] if ly is None else ly,
            rgo=ro_, rgf=rf_, rgu=ru, rgp=rp, rgy=T_ASHI["rgy"] if ry is None else ry,
        ))

    # ===== 旋風（Senpu。1.8 秒、0.9 で当たる。周り 360 度・半径 9）=====
    # 腰を落として上体を右へ大きくひねって溜め、腰から戻しながら跳び上がる。宙で左へひと回りしながら右脚を高く伸ばして
    # 周りを薙ぎ、0.9 に右脚が体の左前を払う。脚をたたんで両足で重く着地し、沈んで残してから立つ
    # 回る間（spin）は両足が地面を離れている間だけ。着いた足を回さない（足は回った体の軸で書くので、回すと地面を滑る）
    s_maki = M(P(
        tachi, hy=-0.24, hz=-0.04, hyaw=-30, cyaw=-34, hpitch=12, cpitch=10, hdyaw=10, hdpitch=0,
        ro=0.5, ru=-0.4, rf=-0.36, relb=85, relbz=0.2,
        lo=-0.46, lu=-0.18, lf=0.5, lelb=85, lelbz=0.0,
    ), r=massugu(0.5, -0.4, -0.36), l=massugu(-0.46, -0.18, 0.5))
    s_tame = P(s_maki, hy=-0.29, hyaw=-34, cyaw=-42, hpitch=14, cpitch=12, ro=0.54, rf=-0.42)
    # 跳び立つ姿: 腰はもう正面へ戻り、胸と腕が後から左へ振られる
    s_tobu = M(P(
        tachi, hy=0.12, hz=0.02, hyaw=6, cyaw=-6, hpitch=-2, cpitch=-6, hdyaw=8, hdpitch=-4,
        ro=0.12, ru=-0.24, rf=0.55, relb=70, relbz=0.0,
        lo=0.56, lu=0.0, lf=0.45, lelb=40, lelbz=0.2,
    ), r=massugu(0.12, -0.24, 0.55), l=((0.4, 0.3, 0.85), (-0.9, 0.1, 0.3)))

    # 蹴りの姿（spin は呼ぶ側で足す）: 右脚を外へ高く伸ばし、腰の右が上がって上体は左へ逃げる。左の籠手は顔の前、右腕は後ろへ流す
    def s_keri(spin, hy=0.3):
        return M(P(
            tachi, spin=spin, hy=hy, hz=0.0, hyaw=-4, cyaw=6, hpitch=-6, hroll=-18, croll=14, cpitch=-4, hdyaw=0, hdpitch=0,
            ro=-0.05, ru=-0.15, rf=0.45, relb=70, relbz=0.0,
            lo=-0.12, lu=0.2, lf=0.62, lelb=85, lelbz=0.0,
        ), r=massugu(-0.05, -0.15, 0.45), l=KAMAE)

    # 着地の姿: 両足で深く沈み、両腕は前で釣り合う
    s_chaku = M(P(
        tachi, spin=360, hy=-0.32, hz=0.02, hyaw=4, cyaw=8, hpitch=18, cpitch=14, hdpitch=-6, hdyaw=0,
        ro=0.24, ru=-0.5, rf=0.5, relb=50, relbz=0.2,
        lo=0.1, lu=-0.3, lf=0.66, lelb=70, lelbz=0.0,
    ), r=massugu(0.24, -0.5, 0.5), l=((0, -0.3, 0.95), (-0.3, -0.9, -0.3)))
    tachi360 = P(tachi, spin=360)
    senpu = Clip("Senpu", 1.8, [
        K(0.0, tachi),
        # 腰から沈んで右へひねる
        K(0.12, aida(tachi, s_maki, 0.6, 0.4, 0.3)),
        K(0.3, s_maki),
        K(0.5, s_tame),
        K(0.6, s_tame, hy=-0.3, cyaw=-44, hdyaw=12),
        # 腰から戻しながら伸び上がる（足はまだ地面）
        K(0.66, aida(s_tame, s_tobu, 0.45, 0.25, 0.12)),
        K(0.71, aida(s_tame, s_tobu, 0.9, 0.7, 0.55, hy=-0.04)),
        K(0.75, s_tobu, hy=0.16),
        # 両足が離れてから回る
        K(0.8, s_keri(30, hy=0.3)),
        K(0.85, s_keri(80, hy=0.36)),
        K(0.9, s_keri(135, hy=0.38)),
        K(0.95, s_keri(195, hy=0.37)),
        K(1.0, s_keri(255, hy=0.32)),
        K(1.05, s_keri(310, hy=0.22)),
        K(1.1, aida(s_keri(350, hy=0.1), s_chaku, 0.3, 0.2, 0.3, spin=350, hy=0.08)),
        K(1.14, aida(s_keri(360, hy=0.0), s_chaku, 0.55, 0.45, 0.5, spin=360, hy=-0.06)),
        # 着地: 沈み過ぎてから戻す
        K(1.2, s_chaku),
        K(1.26, s_chaku, hy=-0.36, hpitch=21, cpitch=17),
        K(1.36, s_chaku, hy=-0.3, hpitch=17, cpitch=13, hdpitch=-8),
        K(1.5, s_chaku, hy=-0.27, hpitch=15, cpitch=11, hdpitch=-6),
        K(1.62, aida(s_chaku, tachi360, 0.6, 0.5, 0.45)),
        K(1.72, aida(s_chaku, tachi360, 0.95, 0.9, 0.88)),
        K(1.8, tachi360),
    ], utsu=0.9, fps=60, furi=(0.78, 1.05), ashi=[
        ashi(0.0),
        ashi(0.5),
        ashi(0.6, lp=8, rp=8),
        # 右足から蹴って膝を抱え、左のつま先で跳ぶ
        ashi(0.66, lp=18, rp=30),
        ashi(0.71, ru=0.1, rp=34, lp=34),
        ashi(0.75, r=(0.16, 0.02), ru=0.42, rp=40, lu=0.17, lp=30),
        # 右脚を外へ高く伸ばし、左膝はたたむ
        ashi(0.8, l=(0.04, 0.0), r=(0.44, 0.17), ru=1.0, rp=52, ry=38, lu=0.46, lp=30),
        ashi(0.85, l=(0.04, -0.02), r=(0.64, 0.16), ru=1.45, rp=60, ry=45, lu=0.56, lp=32),
        ashi(0.95, l=(0.04, -0.02), r=(0.64, 0.16), ru=1.45, rp=60, ry=45, lu=0.56, lp=32),
        ashi(1.0, l=(0.04, 0.0), r=(0.52, 0.14), ru=1.2, rp=55, ry=42, lu=0.48, lp=30),
        # 脚をたたんで下ろす
        ashi(1.06, l=(0.08, 0.06), r=(0.22, 0.0), ru=0.38, rp=30, ry=30, lu=0.22, lp=20),
        ashi(1.12, l=(0.12, 0.12), r=(0.14, -0.1), ru=0.12, rp=12, ry=24, lu=0.07, lp=8),
        ashi(1.15, l=(0.12, 0.13), r=(0.14, -0.12), ru=0.03, rp=4, ry=24, ly=12),
        ashi(1.17, l=(0.12, 0.13), r=(0.14, -0.13), ry=24, ly=12),
        ashi(1.52, l=(0.12, 0.13), r=(0.14, -0.13), ry=24, ly=12),
        # 右足、左足の順に立ちの所へ寄せる
        ashi(1.56, l=(0.12, 0.13), r=(0.12, -0.12), ru=0.07, rp=10, ry=22, ly=12),
        ashi(1.62, l=(0.12, 0.13), ry=20, ly=12),
        ashi(1.65, l=(0.09, 0.11), lu=0.06, lp=8, ly=11),
        ashi(1.71, ly=10),
        ashi(1.8),
    ], memo="ハヤテの旋風（Senpu）。腰を落として上体を右へひねって溜め、腰から戻しながら跳び上がる。宙で左へひと回りしながら右脚を高く伸ばして周りを薙ぎ、両足で重く着地して沈んで残す")

    # ===== 大地割り（Daichiwari。2.828 秒、1.728 で当たる。周り 360 度・半径 14）=====
    # 右の拳を頭の上へ突き上げて溜め、上体を右へ巻いて左のつま先へ伸び上がり、右膝を引き上げる。腰から一気に落ちて右膝を
    # 地面へ着き、右の拳で足元の地面を打つ。拳は地面に着けたまま肩と背が沈み、押し戻して立つ
    d_hiku = M(P(
        tachi, hy=-0.12, hpitch=8, cpitch=6, hdpitch=0,
        ro=0.34, ru=-0.5, rf=-0.1, relb=30, relbz=1.2,
        lo=0.04, lu=-0.5, lf=0.6, lelb=55, lelbz=0.1,
    ), r=massugu(0.34, -0.5, -0.1), l=((0, -0.5, 0.85), (-0.3, -0.8, -0.5)))
    d_kakage = M(P(
        tachi, hx=0.05, hy=-0.02, hyaw=-4, cyaw=-6, hpitch=-2, cpitch=-10, croll=-4, hdpitch=-6, hdyaw=4,
        ro=0.12, ru=0.96, rf=0.06, relb=85, relbz=0.2,
        lo=0.04, lu=-0.16, lf=0.82, lelb=40, lelbz=0.0,
    ), r=KAKAGE, l=((0, -0.1, 1), (0, -1, -0.1)))
    # 巻いて伸び上がる: 上体を右へ巻き、左のつま先に乗って右膝を引き上げる。拳はさらに高く後ろへ
    d_maki = M(P(
        tachi, hx=0.12, hy=0.02, hyaw=-16, cyaw=-22, hpitch=-4, cpitch=-16, croll=-6, hroll=-6, hdpitch=-8, hdyaw=10,
        ro=0.16, ru=0.95, rf=-0.14, relb=85, relbz=0.4,
        lo=0.1, lu=-0.06, lf=0.86, lelb=40, lelbz=0.0,
    ), r=KAKAGE, l=((0, 0, 1), (0, -1, 0)))
    # 落ちる途中: 腰は折れて沈み、拳は体の前の高い所
    d_otosu = M(P(
        tachi, hx=0.02, hy=-0.4, hz=-0.06, hyaw=4, cyaw=6, hpitch=28, cpitch=14, hdpitch=4,
        ro=0.1, ru=0.05, rf=0.95, relb=80, relbz=0.3,
        lo=0.5, lu=-0.3, lf=0.3, lelb=30, lelbz=0.6,
    ), r=((0, 0.0, 1), (-1, 0, 0)), l=SOTO)
    # 地面を打った姿: 右膝を着いた片膝。拳は右膝の前
    hara = h.rig.rest_pos["Hips"]
    d_ten = (hara[0] - 0.22 * h.leg, 0.15 * h.leg, hara[2] + 0.42 * h.leg)  # 拳を着く手首の所（世界。腰の真下から右・上・前）
    d_ataru0 = M(P(
        tachi, hx=0.0, hy=-0.74, hz=-0.2, hyaw=6, cyaw=10, hpitch=44, cpitch=34, hdpitch=10,
        ro=0.0, ru=-0.9, rf=0.3, relb=80, relbz=0.5,
        lo=0.62, lu=-0.36, lf=-0.2, lelb=25, lelbz=0.8,
    ), r=JIMEN, l=SOTO)
    d_ataru = oku(d_ataru0, r=d_ten)
    d_jimen = te_no_ichi(d_ataru, "Right")

    def d_tsuku(**over):
        return oku(P(d_ataru, **over), r=d_jimen)

    d_keys = [
        K(0.0, tachi),
        # 沈んで右の拳を腰へ引き、腰から伸び上がって頭の上へ突き上げる
        K(0.12, aida(tachi, d_hiku, 0.7, 0.5, 0.4)),
        K(0.24, d_hiku),
        K(0.36, aida(d_hiku, d_kakage, 0.7, 0.45, 0.35)),
        K(0.48, aida(d_hiku, d_kakage, 0.97, 0.9, 0.85)),
        K(0.56, d_kakage, hy=0.0, cpitch=-12, ru=0.97),
        # 溜め: 息を吸って胸を張り、拳を震わせて高くする
        K(0.68, d_kakage, hy=-0.08, hpitch=2, cpitch=-5, hdpitch=-2, ru=0.9, rf=0.14),
        K(0.84, d_kakage, hy=0.01, cpitch=-14, hdpitch=-8, ru=0.98, rf=0.0),
        K(0.92, d_kakage, hy=-0.01, cpitch=-12, hdpitch=-6),
        # 上体を右へ巻いて伸び上がる（腰が先）
        K(1.02, aida(d_kakage, d_maki, 0.55, 0.3, 0.2)),
        K(1.16, aida(d_kakage, d_maki, 0.92, 0.8, 0.72)),
        K(1.26, d_maki),
        K(1.42, d_maki, hy=0.035, cpitch=-18, ru=0.97, rf=-0.16),
        K(1.5, d_maki, hy=0.03, cpitch=-18.5, ru=0.97, rf=-0.17),
        # 腰から一気に落ちる。胸、腕の順に続く。拳は体の前を弧で振り下ろす
        K(1.56, aida(d_maki, d_otosu, 0.4, 0.2, 0.08)),
        K(1.61, aida(d_maki, d_otosu, 0.85, 0.65, 0.5)),
        K(1.66, d_otosu),
        K(1.69, aida(d_otosu, d_ataru, 0.6, 0.45, 0.4)),
        K(1.71, aida(d_otosu, d_ataru, 0.9, 0.82, 0.78)),
        K(1.728, d_ataru),
        # 拳は地面のまま、肩と背がさらに沈む
        K(1.77, d_tsuku(hy=-0.79, hpitch=48, cpitch=40, hdpitch=16)),
        K(1.84, d_tsuku(hy=-0.83, hpitch=51, cpitch=45, hdpitch=18)),
        K(1.96, d_tsuku(hy=-0.81, hpitch=49, cpitch=43, hdpitch=8)),
        # 顔を上げて押し戻す
        K(2.1, d_tsuku(hy=-0.77, hpitch=46, cpitch=38, hdpitch=-2)),
        K(2.18, aida(d_ataru, tachi, 0.2, 0.2, 0.25, hdpitch=-4)),
        K(2.32, aida(d_ataru, tachi, 0.5, 0.45, 0.55)),
        K(2.5, aida(d_ataru, tachi, 0.82, 0.78, 0.85)),
        K(2.66, aida(d_ataru, tachi, 1.02, 1.0, 0.98)),
        K(2.828, tachi),
    ]
    d_hiza = (0.04, -0.6)  # 後ろへ引いて膝を着いた右足（外・前）
    daichiwari = Clip("Daichiwari", 2.828, d_keys, utsu=1.728, fps=60, furi=(1.56, 1.75), lag=dict(head=0.02), ashi=[
        ashi(0.0),
        ashi(0.9),
        # 左のつま先へ乗り、右膝を引き上げる
        ashi(1.0, rp=20),
        ashi(1.08, r=(0.06, -0.04), ru=0.1, rp=30, ry=18),
        ashi(1.2, r=(0.05, 0.04), ru=0.32, rp=36, ry=12, lp=14),
        ashi(1.26, r=(0.05, 0.05), ru=0.36, rp=38, ry=12, lp=18),
        ashi(1.5, r=(0.05, 0.05), ru=0.37, rp=38, ry=12, lp=20),
        # 右足を後ろへ落として膝を着く
        ashi(1.58, r=(0.05, -0.12), ru=0.3, rp=46, ry=10, lp=10),
        ashi(1.66, r=(0.04, -0.46), ru=0.12, rp=58, ry=8, lp=2),
        ashi(1.71, r=d_hiza, rp=62, ry=8),
        ashi(2.2, r=d_hiza, rp=62, ry=8),
        # 右足を上げて前へ戻す
        ashi(2.27, r=(0.05, -0.56), ru=0.07, rp=52, ry=10),
        ashi(2.36, r=(0.06, -0.3), ru=0.11, rp=30, ry=16),
        ashi(2.44, r=(0.06, -0.1), ru=0.05, rp=12, ry=19),
        ashi(2.48),
        ashi(2.828),
    ], memo="ハヤテの大地割り（Daichiwari）。右の拳を頭の上へ突き上げて溜め、上体を右へ巻いて右膝を引き上げる。腰から落ちて右膝を着き、足元の地面を右の拳で打つ。拳を着けたまま肩が沈み、押し戻して立つ")

    # ===== 衝撃波（Shogekiha。2.396 秒、1.296 で当たる。前へ長さ 22・幅 6 の箱）=====
    # 腰を深く落として上体を右へひねり、両の掌を右の腰へ引いて重ねて溜める。左足を上げて前へ踏み出し、腰 → 胸 → 腕の順に
    # 返して両の掌を前へ押し放つ。判定の 0.2 秒は押し込んだまま保ち、掌を引いて左足を戻して立つ
    g_tame = M(P(
        tachi, hy=-0.28, hz=-0.06, hyaw=-26, cyaw=-34, hpitch=10, cpitch=6, hdyaw=4, hdpitch=0,
        ro=0.3, ru=-0.6, rf=-0.16, relb=30, relbz=1.2,
        lo=-0.5, lu=-0.5, lf=0.12, lelb=60, lelbz=0.3,
    ), r=TAMERU_R, l=TAMERU_L)
    g_tame2 = M(P(
        g_tame, hy=-0.33, hz=-0.1, hyaw=-30, cyaw=-40, hpitch=12, cpitch=8,
        ro=0.34, ru=-0.56, rf=-0.24, lo=-0.46, lu=-0.46, lf=0.04,
    ), r=TAMERU_R, l=TAMERU_L)
    g_osu = M(P(
        tachi, hy=-0.26, hz=0.26, hyaw=8, cyaw=12, hpitch=16, cpitch=12, hdyaw=0, hdpitch=-6,
        ro=-0.1, ru=-0.1, rf=0.96, relb=80, relbz=0.0,
        lo=-0.1, lu=-0.04, lf=0.96, lelb=80, lelbz=0.0,
    ), r=OSU, l=OSU)
    # 気を集める姿: 沈みながら両の掌を前で大きく開いてすくう
    g_atsume = M(P(
        tachi, hy=-0.16, hz=0.02, hyaw=-6, cyaw=-4, hpitch=8, cpitch=2, hdpitch=0,
        ro=0.5, ru=-0.1, rf=0.62, relb=70, relbz=0.0,
        lo=0.5, lu=-0.04, lf=0.64, lelb=70, lelbz=0.0,
    ), r=((0.3, 0.1, 1), (0, 1, 0)), l=((0.3, 0.1, 1), (0, 1, 0)))
    g_hiku = M(P(
        tachi, hy=-0.16, hz=0.1, hyaw=0, cyaw=2, hpitch=8, cpitch=6, hdpitch=0,
        ro=0.1, ru=-0.4, rf=0.5, relb=55, relbz=0.2,
        lo=0.04, lu=-0.36, lf=0.56, lelb=55, lelbz=0.1,
    ), r=((0, -0.2, 1), (-0.5, -0.8, 0)), l=((0, -0.3, 1), (-0.5, -0.8, 0)))
    g_keys = [
        K(0.0, tachi),
        # 沈みながら両の掌を前で開いてすくい、腰から右へひねって右の腰へ引き込む
        K(0.12, aida(tachi, g_atsume, 0.6, 0.45, 0.35)),
        K(0.26, g_atsume),
        K(0.38, aida(g_atsume, g_tame, 0.6, 0.4, 0.3)),
        K(0.5, aida(g_atsume, g_tame, 0.95, 0.88, 0.82)),
        K(0.58, g_tame),
        # 溜め: さらに沈んで引き絞る
        K(0.8, aida(g_tame, g_tame2, 0.6, 0.5, 0.45)),
        K(0.96, g_tame2),
        K(1.04, g_tame2, hy=-0.34, hz=-0.12, cyaw=-42),
        # 左足を踏み出しながら、腰 → 胸 → 腕の順に返して押し放つ
        K(1.12, aida(g_tame2, g_osu, 0.25, 0.1, 0.03)),
        K(1.2, aida(g_tame2, g_osu, 0.6, 0.38, 0.24)),
        K(1.245, aida(g_tame2, g_osu, 0.85, 0.7, 0.55)),
        K(1.272, aida(g_tame2, g_osu, 0.96, 0.9, 0.82)),
        K(1.296, g_osu),
        # 押し込んで行き過ぎ、判定の終わり（1.496）まで押し続ける
        K(1.33, g_osu, hz=0.3, hy=-0.28, hpitch=18, cpitch=15, rf=0.98, lf=0.98, ru=-0.08, lu=-0.02),
        # 押し返されるのをこらえて、もうひと押し
        K(1.4, g_osu, hz=0.24, hy=-0.25, hpitch=14, cpitch=8, rf=0.9, lf=0.9, relb=70, lelb=70),
        K(1.48, g_osu, hz=0.29, hy=-0.28, hpitch=17, cpitch=14, rf=0.98, lf=0.98),
        # 掌を引いて腰を戻し、左足を戻して立つ
        K(1.6, aida(g_osu, g_hiku, 0.4, 0.45, 0.55)),
        K(1.74, g_hiku),
        K(1.96, aida(g_hiku, tachi, 0.6, 0.55, 0.5)),
        K(2.14, aida(g_hiku, tachi, 0.9, 0.88, 0.85)),
        K(2.26, aida(g_hiku, tachi, 1.03, 1.03, 1.02)),
        K(2.396, tachi),
    ]
    g_fumi = (0.06, 0.42)  # 踏み出した左足（外・前）
    shogekiha = Clip("Shogekiha", 2.396, g_keys, utsu=1.296, fps=60, furi=(1.2, 1.5), ashi=[
        ashi(0.0),
        ashi(1.04),
        # 左足を上げて前へ運び、当たりの直前に着く
        ashi(1.08, l=(0.05, 0.1), lu=0.06, lp=10),
        ashi(1.15, l=(0.06, 0.24), lu=0.16, lp=12, ly=8),
        ashi(1.21, l=(0.06, 0.38), lu=0.09, lp=6, ly=8, rp=10),
        ashi(1.25, l=g_fumi, ly=8, rp=18),
        ashi(1.5, l=g_fumi, ly=8, rp=22),
        ashi(1.66, l=g_fumi, ly=8, rp=8),
        # 左足を上げて立ちの所へ戻す
        ashi(1.76, l=(0.06, 0.36), lu=0.08, lp=8, ly=9),
        ashi(1.84, l=(0.05, 0.2), lu=0.1, lp=8, ly=10),
        ashi(1.9, l=(0.04, 0.1), lu=0.03, lp=2),
        ashi(1.94),
        ashi(2.396),
    ], memo="ハヤテの衝撃波（Shogekiha）。腰を深く落として上体を右へひねり、両の掌を右の腰へ引いて溜める。左足を踏み出し、腰から返して両の掌を前へ押し放つ。押し込んだまま保ち、掌を引いて立つ")

    return [*tsujo(h), senpu, daichiwari, shogekiha]
