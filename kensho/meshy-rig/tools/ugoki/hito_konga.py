"""コンガ（甲賀・拳・影分身。#297）の動きのキー。hito_clips.py の KOGA が読む。

公式（NINJAMCP #030）は 甲賀・忍術「影分身」・武器「拳」・甲賀のくのいちを指導するコーチの役・誕生日が世界ゴリラの日（ゴリラの体）。
所作の記述は無く、拳とゴリラの体からの開発の解釈（docs/jinbutsu-ugoki.md のコンガの節）。
- 素手。リグに指の骨は無いので、手は開いたまま。拳の向き（手首から指の付け根）と甲の向きを、指の向きと掌の向きで書く
- 肩幅が広い（肩は体の真ん中から腕の長さの 0.6）。両手を体の真ん中で合わせるには ro・lo を -0.55 前後にする
- 腕は脚の 0.89 倍。下げた拳は腰の高さまでなので、拳を地面へつく姿は、深く沈んで胸を大きく前へ倒す
- 秒は Config.luau の Kata 節の Kojin の KariKogaBan2 に合わせる（src/shared/Ugoki.spec.luau が確かめる）
"""

from hito import DEFAULTS, K, P, Clip
from hito_clips import furi_no_karada, furi_no_kagi, kamae
from hito_fumikomi import aida

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
SAGE = ((0, -1, 0.25), (0, -0.25, -1))  # 下げた拳（指は下、甲を前へ。ゴリラの立ち姿）
KUMU = ((-0.35, 1, 0), (-1, -0.3, 0))  # 頭の上で組んだ拳（指は上、掌を内へ）
TATAKU = ((0, -1, 0.2), (-1, 0, 0))  # 地面へ叩きつける拳（指は下、掌を内へ）
KAKAGE = ((0.2, 1, 0), (0, 0, 1))  # 掲げた拳（指は上、掌を前へ）
KAGI = ((-0.8, 0, 0.6), (0, -1, 0))  # 横から振る拳（指は内と前、甲を上へ）
JIMEN = ((0, -1, 0.15), (0, -0.15, -1))  # 地面についた拳（指は下、甲を前へ）
J_ROLL = -8.0  # 地響きで右足を上げる間の、腰の傾き（度。- で腰の右が上がり、背が左脚の上へ寄る）


def massugu(o, u, f):
    """腕の向き（肩から手首。o 外・u 上・f 前）へ真っすぐ向けた拳（甲は上）。手首を横へ折らない"""
    return ((o, u, f), (0, -1, 0))


def konga(h):
    M = h.mukeru
    # 立ち: 足を広く開いて膝を緩め、胸を前へ倒して両の拳を体の前へ重く下げる（ゴリラの立ち姿）。顔は前を見据える
    tachi = M(dict(
        hy=-0.1, hpitch=10, cpitch=10, hdpitch=-2,
        ro=0.16, ru=-0.8, rf=0.36, relb=60, relbz=0.2,
        lo=0.16, lu=-0.8, lf=0.36, lelb=60, lelbz=0.2,
        lgo=0.14, rgo=0.14, lgy=18, rgy=18,
    ), r=SAGE, l=SAGE)
    # 脇へ引いた拳（引き手）。肘は後ろへ
    # 手は前腕の続きに握る（手首を折らない。rtw・ltw は前腕のねじりで、甲を外へ向ける）
    hiki_r = dict(ro=0.3, ru=-0.5, rf=-0.12, relb=30, relbz=1.4, rtw=50, rwf=0, rws=0)
    hiki_l = dict(lo=0.3, lu=-0.5, lf=-0.12, lelb=30, lelbz=1.4, ltw=50, lwf=0, lws=0)
    # 耳の後ろへ引いた拳（前腕の続きに握り、掌を頭の側へ）
    mimi_r = dict(rtw=90, rwf=10, rws=0)

    # ----- 通常 1 段目（KongaGoken。0.8 秒、0.45 で当たる）。剛拳 -----
    # 左手を前へ伸ばして狙い、右の拳を体の外から耳の後ろまで大きく引いて伸び上がり、左足を踏み込んで腰を返し、真っすぐ打ち抜く。
    # 打ち抜いた姿を残す
    g_kaburi, g_ataru, g_nuki = furi_no_karada(tachi, 1, "l", fumu=0.32, shizumi=0.16, nobi=0.04)
    g_soto = M(P(
        tachi, hyaw=-14, cyaw=-22, hy=tachi["hy"] + 0.02, hz=-0.04, hpitch=4, cpitch=4,
        ro=0.56, ru=-0.46, rf=-0.08, relb=20, relbz=1.0, rtw=30, rwf=0, rws=0,
        lo=-0.02, lu=-0.4, lf=0.7, lelb=55, lelbz=0.0,
    ), l=massugu(-0.02, -0.4, 0.7))
    g_kaburi = M(P(
        g_kaburi, cpitch=-2,
        ro=0.5, ru=0.3, rf=-0.4, relb=30, relbz=1.2, **mimi_r,
        lo=-0.2, lu=0.0, lf=0.86, lelb=50, lelbz=0.0,
    ), l=((0, 0.6, 0.8), (0, -0.8, 0.6)))
    g_ataru = M(P(
        g_ataru, hpitch=14, cpitch=8, cyaw=34,
        ro=-0.3, ru=0.02, rf=0.91, relb=70, relbz=0.0, **hiki_l,
    ), r=massugu(-0.2, 0.02, 0.91))
    g_nuki = M(P(
        g_nuki, hpitch=16, cpitch=10,
        ro=-0.42, ru=-0.06, rf=0.85, relb=70, relbz=0.0, **hiki_l,
    ), r=massugu(-0.3, -0.06, 0.85))
    goken = Clip("KongaGoken", 0.8, [
        K(0.0, tachi),
        K(0.1, g_soto),
        K(0.22, g_kaburi),
        K(0.35, g_kaburi, cyaw=-52, hy=tachi["hy"] + 0.06, ru=0.34),
        K(0.45, g_ataru),
        K(0.54, g_nuki),
        K(0.7, g_nuki, ru=-0.1),
        K(0.8, tachi),
    ], utsu=0.45, fps=20, memo="コンガの通常 1 段目（KongaGoken）。左手で狙い、右の拳を耳の後ろまで大きく引いて伸び上がり、左足を踏み込んで真っすぐ打ち抜く")

    # ----- 通常 2 段目（KongaKaeshi。0.75 秒、0.35 で当たる）。返し拳 -----
    # 打った体を右へ流して左の拳を外へ大きく引き、右足を踏み越えて腰を回し、横から水平に振り抜く。右の拳は顎の前に構える
    k_kaburi, k_ataru, k_nuki = furi_no_karada(tachi, -1, "r", fumu=0.28, shizumi=0.14, nobi=0.03)
    kamae_r = dict(ro=0.1, ru=-0.25, rf=0.55, relb=50, relbz=0.2, rtw=60, rwf=0, rws=0)
    k_kaburi = M(P(
        k_kaburi, cpitch=4,
        lo=0.84, lu=0.06, lf=-0.26, lelb=10, lelbz=1.0, ltw=0, lwf=0, lws=0, **kamae_r,
    ))
    k_ataru = M(P(
        k_ataru, hpitch=12, cpitch=8, cyaw=-30,
        lo=-0.3, lu=0.04, lf=0.84, lelb=88, lelbz=0.0, **kamae_r,
    ), l=KAGI)
    k_nuki = M(P(
        k_nuki, hpitch=12, cpitch=8,
        lo=-0.78, lu=0.1, lf=0.36, lelb=30, lelbz=0.3,
        ro=0.3, ru=-0.4, rf=0.3, relb=40, relbz=0.8, rtw=60, rwf=0, rws=0,
    ), l=massugu(-0.9, 0.1, 0.3))
    kaeshi = Clip(
        "KongaKaeshi", 0.75,
        furi_no_kagi(0.75, 0.35, tachi, k_kaburi, k_ataru, k_nuki, tame=dict(cyaw=52), nokoshi=dict(lu=0.14)),
        utsu=0.35, fps=60,
        memo="コンガの通常 2 段目（KongaKaeshi）。左の拳を外へ大きく引き、右足を踏み越えて腰を回し、横から水平に振り抜く",
    )

    # ----- 通常 3 段目（KongaTatakiwari。1.8 秒、0.7 で当たる）。叩き割り -----
    # 両の拳を体の前から頭の上へ振り上げて組み、つま先まで伸び上がって胸を反らして溜め、左足を踏み込んで深く沈みながら
    # 前の地面へ叩きつける。拳を地面についたまま残る（後隙）
    t_mae = M(P(
        tachi, hy=-0.08, hpitch=4, cpitch=2,
        ro=-0.3, ru=-0.1, rf=0.8, relb=60, relbz=0.0,
        lo=-0.3, lu=-0.1, lf=0.8, lelb=60, lelbz=0.0,
    ), r=((-0.3, 0.3, 1), (-1, 0, 0)), l=((-0.3, 0.3, 1), (-1, 0, 0)))
    t_kumu = M(P(
        tachi, hy=0.02, hz=-0.06, hpitch=-8, cpitch=-12, hdpitch=-10,
        ro=-0.5, ru=0.78, rf=-0.04, relb=85, relbz=0.2,
        lo=-0.5, lu=0.78, lf=-0.04, lelb=85, lelbz=0.2,
        lgp=24, rgp=24,
    ), r=KUMU, l=KUMU)
    t_furi = M(P(
        tachi, hy=-0.14, hz=0.1, hpitch=14, cpitch=8, hdpitch=-4,
        ro=-0.42, ru=0.3, rf=0.78, relb=70, relbz=0.0,
        lo=-0.42, lu=0.3, lf=0.78, lelb=70, lelbz=0.0,
        lgf=0.3, rgf=-0.14, rgp=30, lgo=0.18, rgo=0.18,
    ), r=((-0.3, 0.2, 1), (-1, 0, 0)), l=((-0.3, 0.2, 1), (-1, 0, 0)))
    t_ataru = M(P(
        tachi, hy=-0.56, hz=0.22, hpitch=46, cpitch=40, hdpitch=4,
        ro=-0.3, ru=-0.88, rf=0.28, relb=40, relbz=0.0,
        lo=-0.3, lu=-0.88, lf=0.28, lelb=40, lelbz=0.0,
        lgf=0.42, rgf=-0.22, rgp=40, lgo=0.2, rgo=0.2,
    ), r=TATAKU, l=TATAKU)
    tatakiwari = Clip("KongaTatakiwari", 1.8, [
        K(0.0, tachi),
        K(0.14, t_mae),
        K(0.34, t_kumu),
        K(0.58, t_kumu, hy=0.04, cpitch=-18, hpitch=-10, ru=0.82, lu=0.82),
        K(0.64, t_furi),
        K(0.7, t_ataru),
        K(0.8, t_ataru, hy=-0.59, hpitch=48),
        K(1.3, t_ataru, hy=-0.54, hpitch=42, cpitch=36, hdpitch=-4),
        K(1.8, tachi),
    ], utsu=0.7, fps=30, memo="コンガの通常 3 段目（KongaTatakiwari）。両の拳を頭の上で組んで伸び上がり、踏み込んで前の地面へ叩きつける。拳を地面についたまま残る")

    # ----- チャージ（KongaJihibiki。2.8 秒、1.3 で当たる。波は 1.7 まで）。地響き -----
    # 全体重を地面へ落とす（2026-12-15 の手直し。#556）。胸を張って吼え、両の拳で胸を交互に 6 回叩く（叩く側へ体を揺らす）。
    # 最後の一拍から左脚に乗り、右足を外へ高く上げながら両の拳を前から頭の上へ掲げて反って溜める（四股）。1.2 から腰 → 胸 → 腕の
    # 順に落とし、1.25 に右足を踏み鳴らして、1.3 に両の拳で足元の地面を叩く。拳は地面に着けたまま動かさず、肩と背だけがさらに
    # 沈み、波が走る間にゆっくり押し戻して顔を上げる。拳を離して立ち、右足を上げて寄せる。
    # 左足は始めから終わりまで立ちの所に着けたまま（踵とつま先の向きだけ動かす）。前は両足が開きながら地面を滑っていた
    j_r0 = (tachi["rgo"], 0.0)  # 立ちの右足（外・前）
    j_r1 = (0.35, 0.04)  # 踏み鳴らした右足

    def j_ashi(t, r, ru_=0.0, rp=0.0, ry=tachi["rgy"], lp=0.0, ly=tachi["lgy"]):
        # 足のキー（Clip の ashi。体のキーとは別の秒で書く）。上げてから運び、運んでから下ろす
        return (t, dict(lgo=tachi["lgo"], lgf=0.0, lgu=0.0, lgp=lp, lgy=ly, rgo=r[0], rgf=r[1], rgu=ru_, rgp=rp, rgy=ry))

    def j_oku(pose, ichi):
        # 姿 pose の両の手首を、世界の点 ichi（右・左。リグの長さ）に置いた値の表。体が沈んでも地面についた拳を動かさない
        c = {**DEFAULTS, **pose}
        for _ in range(8):
            pos = h.pose(c)[1]
            for pre, side, sign, saki in (("r", "Right", -1.0, ichi[0]), ("l", "Left", 1.0, ichi[1])):
                ima = pos[side + "Hand"]
                c[pre + "o"] += sign * (saki[0] - ima[0]) / h.arm[side]
                c[pre + "u"] += (saki[1] - ima[1]) / h.arm[side]
                c[pre + "f"] += (saki[2] - ima[2]) / h.arm[side]
        pos = h.pose(c)[1]
        zure = max(abs(a - b) for side, saki in (("Right", ichi[0]), ("Left", ichi[1])) for a, b in zip(pos[side + "Hand"], saki))
        if zure > 0.01 * h.arm["Right"]:
            raise ValueError(f"j_oku: 拳が地面に届かない（ずれ {zure / h.arm['Right']:.2f}）")
        return P(pose, **{pre + k: round(c[pre + k], 4) for pre in "rl" for k in "ouf"})

    j_haru = M(P(
        tachi, hy=-0.02, hpitch=-4, cpitch=-10, hdpitch=-14,
        ro=0.0, ru=-0.1, rf=0.62, relb=85, relbz=0.2, rtw=60, rwf=15, rws=0,
        lo=0.0, lu=-0.1, lf=0.62, lelb=85, lelbz=0.2, ltw=60, lwf=15, lws=0,
    ))
    j_keys = [K(0.0, tachi), K(0.1, P(tachi, hy=-0.15, hpitch=14, cpitch=12, hdpitch=2)), K(0.22, j_haru)]
    # 0.3 から 0.1 秒おきに、右・左・右・左・右・左と胸を叩く（叩く手は胸へ、もう片方は前へ離す）。叩く側の肩が落ちる。
    # 終わりの 2 拍で左脚へ乗り始める
    for i in range(6):
        t = 0.3 + 0.1 * i
        migi = i % 2 == 0
        utsu_te = dict(ro=-0.36, ru=-0.24, rf=0.34) if migi else dict(lo=-0.36, lu=-0.24, lf=0.34)
        j_keys.append(K(
            t, j_haru, cyaw=(-7 if migi else 7), croll=(2.5 if migi else -2.5), hy=-0.02 + 0.012 * (i % 2), hdpitch=-14 - i,
            hx=0.04 * max(0, i - 3), **utsu_te,
        ))
    # 左脚に乗り、右足を外へ高く上げる（腰の右が上がり、胸は左へ傾いて釣り合う）
    j_noru = dict(hx=0.17, hroll=J_ROLL, croll=-J_ROLL * 0.6)
    j_mae = M(P(
        j_haru, hy=-0.04, hpitch=0, cpitch=-4, hdpitch=-14,
        ro=0.2, ru=0.4, rf=0.72, relb=80, relbz=0.0, rtw=0, rwf=-10, rws=0,
        lo=0.2, lu=0.4, lf=0.72, lelb=80, lelbz=0.0, ltw=0, lwf=-10, lws=0,
    ))
    j_kakage = M(P(
        tachi, hy=-0.02, hz=-0.04, hpitch=-8, cpitch=-14, hdpitch=-18,
        ro=0.36, ru=0.9, rf=-0.04, relb=85, relbz=0.2,
        lo=0.36, lu=0.9, lf=-0.04, lelb=85, lelbz=0.2, **j_noru,
    ), r=KAKAGE, l=KAKAGE)
    j_tame = P(j_kakage, hx=0.19, hy=0.0, cpitch=-21, hpitch=-10, hdpitch=-22, ru=0.92, lu=0.92, ro=0.3, lo=0.3)
    # 落ちる途中の姿: 腰はもう折れて沈み、拳は前の高い所
    j_furi = M(P(
        tachi, hx=0.04, hy=-0.3, hz=0.06, hpitch=30, cpitch=10, hdpitch=-6,
        ro=0.1, ru=0.3, rf=0.88, relb=70, relbz=0.0,
        lo=0.1, lu=0.3, lf=0.88, lelb=70, lelbz=0.0,
    ), r=((0, 0.2, 1), (-1, 0, 0)), l=((0, 0.2, 1), (-1, 0, 0)))
    # 両の拳で地面を叩いた姿（当たり）。腰は踏み鳴らした右足の側へ落ちる
    j_ataru = M(P(
        tachi, hx=-0.1, hy=-0.58, hz=0.1, hpitch=46, cpitch=40, hdpitch=6,
        ro=0.02, ru=-0.9, rf=0.28, relb=50, relbz=0.0,
        lo=0.02, lu=-0.9, lf=0.28, lelb=50, lelbz=0.0,
    ), r=JIMEN, l=JIMEN)
    j_pos = h.pose({**DEFAULTS, **j_ataru})[1]
    j_jimen = (j_pos["RightHand"], j_pos["LeftHand"])  # 地面についた両の手首の所

    def j_tsuku(**over):
        return j_oku(P(j_ataru, **over), j_jimen)

    j_keys += [
        K(0.88, j_haru, hdpitch=-18, hx=0.12, hroll=J_ROLL * 0.4, croll=-J_ROLL * 0.2),
        K(0.95, j_mae, hx=0.15, hroll=J_ROLL * 0.7, croll=-J_ROLL * 0.4),
        K(1.04, j_kakage),
        K(1.17, j_tame),
        # 腰が先、胸、腕の順に落とす。拳は前を回って地面へ
        K(1.2, aida(j_tame, j_furi, 0.35, 0.15, 0.05)),
        K(1.235, aida(j_tame, j_furi, 0.9, 0.6, 0.45)),
        K(1.265, aida(j_furi, j_ataru, 0.5, 0.3, 0.12)),
        K(1.285, aida(j_furi, j_ataru, 0.88, 0.72, 0.55)),
        K(1.3, j_ataru),
        # 拳は地面のまま、肩と背がさらに沈む
        K(1.345, j_tsuku(hy=-0.65, hpitch=49, cpitch=46, hdpitch=12, relb=62, lelb=62)),
        K(1.4, j_tsuku(hy=-0.7, hpitch=51, cpitch=50, hdpitch=16, relb=72, lelb=72)),
        K(1.5, j_tsuku(hy=-0.71, hpitch=51, cpitch=51, hdpitch=18, relb=74, lelb=74)),
        # 波が走る間にゆっくり押し戻し、顔を上げて見送る（腕が伸び切る所まで）
        K(1.64, j_tsuku(hy=-0.655, hpitch=48.5, cpitch=45.5, hdpitch=6, relb=62, lelb=62)),
        K(1.78, j_tsuku(hy=-0.6, hpitch=46, cpitch=41, hdpitch=-8)),
        K(2.2, j_tsuku(hy=-0.59, hpitch=46, cpitch=40, hdpitch=-10)),
        # 拳を離して立ち、右足を寄せる
        K(2.34, aida(j_ataru, tachi, 0.3, 0.3, 0.3, hdpitch=-6)),
        K(2.5, aida(j_ataru, tachi, 0.68, 0.68, 0.72)),
        K(2.64, aida(j_ataru, tachi, 0.93, 0.93, 0.95)),
        K(2.8, tachi),
    ]
    jihibiki = Clip("KongaJihibiki", 2.8, j_keys, utsu=1.3, fps=60, lag=dict(head=0.02), ashi=[
        j_ashi(0.0, j_r0),
        j_ashi(0.72, j_r0),
        # 最後の一拍で踵を浮かせ、上げてから外へ運ぶ
        j_ashi(0.8, j_r0, rp=28),
        j_ashi(0.86, j_r0, ru_=0.09, rp=30),
        j_ashi(0.96, (0.3, 0.03), ru_=0.38, rp=20, ry=34, lp=8),
        j_ashi(1.06, (0.42, 0.05), ru_=0.55, rp=10, ry=42, lp=18),
        j_ashi(1.17, (0.43, 0.05), ru_=0.58, rp=10, ry=42, lp=24),
        # 踏み鳴らす
        j_ashi(1.215, (0.38, 0.04), ru_=0.3, rp=4, ry=40, lp=10),
        j_ashi(1.24, j_r1, ru_=0.05, ry=38, ly=24),
        j_ashi(1.25, j_r1, ry=38, ly=26),
        j_ashi(2.34, j_r1, ry=38, ly=26),
        j_ashi(2.38, j_r1, ru_=0.08, rp=16, ry=36, ly=24),
        j_ashi(2.46, ((j_r0[0] + j_r1[0]) / 2, 0.02), ru_=0.12, rp=12, ry=28, ly=20),
        j_ashi(2.54, j_r0, ru_=0.07, rp=6),
        j_ashi(2.58, j_r0),
        j_ashi(2.8, j_r0),
    ], memo="コンガのチャージ（KongaJihibiki）。胸を張って両の拳で胸を交互に叩き、最後の一拍から左脚に乗って右足を高く上げ、両の拳を頭の上へ掲げて溜める。右足を踏み鳴らしながら腰から落として足元の地面を両の拳で叩く。拳は地面に着けたまま肩と背がさらに沈み、ゆっくり押し戻して残す")

    # ----- 乱舞（KongaTosshin。3.3 秒。1.2・1.35・1.5 で当たる。体はサーバーが 1 回ごとに 6 スタッド前へ運ぶ）。影分身・百烈突進 -----
    # 左の拳を地面について低く構え（ナックルウォークの前傾）、右の拳を脇へ引いて溜める。前傾のまま右・左と突き出して走り、
    # 締めに右の拳を大きく振り抜く。振り抜いた姿を残し、肩で息をして立つ。体の前後（hz）は控えめ（体の移動はサーバー）
    s_kamae = M(P(
        tachi, hy=-0.5, hz=-0.04, hpitch=42, cpitch=34, hdpitch=-6, hyaw=-10, cyaw=-12,
        lo=-0.1, lu=-0.9, lf=0.28, lelb=40, lelbz=0.0,
        lgf=0.3, rgf=-0.34, rgp=48, lgo=0.16, rgo=0.16, **hiki_r,
    ), l=JIMEN)
    s_migi = M(P(
        tachi, hy=-0.3, hz=0.1, hpitch=30, cpitch=18, hdpitch=-8, hyaw=6, cyaw=30,
        ro=-0.3, ru=-0.1, rf=0.9, relb=70, relbz=0.0,
        lgf=0.46, rgf=-0.44, rgp=50, lgo=0.1, rgo=0.1, **hiki_l,
    ), r=massugu(-0.2, -0.1, 0.9))
    s_hidari = M(P(
        tachi, hy=-0.3, hz=0.1, hpitch=30, cpitch=18, hdpitch=-8, hyaw=-6, cyaw=-30,
        lo=-0.3, lu=-0.1, lf=0.9, lelb=70, lelbz=0.0,
        rgf=0.46, lgf=-0.44, lgp=50, lgo=0.1, rgo=0.1, **hiki_r,
    ), l=massugu(-0.2, -0.1, 0.9))
    s_kaburi = M(P(
        s_hidari, cyaw=-44, hy=-0.26,
        ro=0.52, ru=0.2, rf=-0.3, relb=30, relbz=1.2, **mimi_r,
        lo=-0.2, lu=-0.14, lf=0.8,
    ), l=massugu(-0.14, -0.14, 0.8))
    s_furu = M(P(
        tachi, hy=-0.26, hz=0.14, hpitch=22, cpitch=12, hdpitch=-4, hyaw=10, cyaw=40,
        ro=-0.34, ru=0.16, rf=0.86, relb=85, relbz=0.0,
        lgf=0.5, rgf=-0.42, rgp=50, lgo=0.12, rgo=0.12, **hiki_l,
    ), r=((-0.5, 0.2, 0.85), (0, -1, 0)))
    s_nuki = M(P(
        s_furu, hy=-0.3, hpitch=24, hyaw=18, cyaw=62, hdyaw=-12,
        ro=-0.8, ru=-0.12, rf=0.38, relb=30, relbz=0.3,
    ), r=massugu(-0.9, -0.1, 0.35))
    s_iki = M(P(
        tachi, hy=-0.2, hpitch=22, cpitch=18, hdpitch=10,
        ro=0.1, ru=-0.82, rf=0.34, lo=0.1, lu=-0.82, lf=0.34,
        lgo=0.18, rgo=0.18,
    ), r=SAGE, l=SAGE)
    tosshin = Clip("KongaTosshin", 3.3, [
        K(0.0, tachi),
        K(0.32, s_kamae),
        K(0.7, s_kamae, hy=-0.53, hpitch=44),
        K(1.02, s_kamae, hy=-0.56, hpitch=46, cyaw=-20, rf=-0.2),
        K(1.2, s_migi),
        K(1.35, s_hidari),
        K(1.42, s_kaburi),
        K(1.5, s_furu),
        K(1.6, s_nuki),
        K(1.95, s_nuki, hy=-0.28, ru=-0.16),
        K(2.3, s_iki),
        K(2.6, s_iki, hy=-0.23, cpitch=23, hdpitch=16),
        K(2.9, s_iki, hy=-0.2, cpitch=17, hdpitch=8),
        K(3.3, tachi),
    ], utsu=[1.2, 1.35, 1.5], fps=30, memo="コンガの乱舞（KongaTosshin）。左の拳を地面について低く構えて溜め、前傾のまま右・左と突き出して走り、締めに右の拳を大きく振り抜く。肩で息をして立つ")

    return [
        goken, kaeshi, tatakiwari, jihibiki, tosshin,
        kamae(tachi, "コンガの構え。足を広く開いて胸を前へ倒し、両の拳を体の前へ重く下げる（ゴリラの立ち姿）", length=3.6, iki=0.016, mune=2.0),
    ]
