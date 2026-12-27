"""シンラ（根の国の発明家。手袋の赤い丸から仕掛けを撃ち出し、鬼兜に点火させる。NINJAMCP #041。#656・#662）の動きのキー。
hito_clips.py の HITO から呼ばれる。

相手を観察している余裕と、仕掛ける瞬間の速さの差で見せる。素手で殴るのでなく、手の甲と掌を「仕掛けを出す道具」として使う。
作る前に Codex（high）と桜井さんの動画の要点に相談した（#662 のコメント）。

- 腕が短い（肩から手首まで約 0.9 スタッド、頭の幅の半分より少し長い）ので、手は必ず頭と胴の外へ出す。大きさは腕でなく、
  腰の沈み・胸のひねり・踏み込みで出す
- 高低を段ごとに逆にする。1 段目は右の上から左の下へ、2 段目は左の下から右の上へ、3 段目は手をやめて下駄で踏む
- チャージと乱舞は、爆ぜる前から成功を確信した姿（顎を上げて胸を反らす）で見せる
- 秒は Config.luau の Kata 節の Kojin の KariShinra（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_fumikomi import SUSUMI, aida, fumikomu, saigo

# 脚の長さ（スタッド）。型紙の骨の 49.34 × ImportScale 0.031289
ASHI_STUD = 1.544
# 伸ばした腕の、肩から手首までの長さ（腕の長さの比）
N = 0.97


def shinra(h):
    def S(base, r=None, l=None, **over):
        """姿 base の腕を書き直す。r・l は (肩から手首への向き, 長さ, 指の向き, 掌の向く向き, 肘の向き, 肘を後ろへ引く分)。向きは
        o 外・u 上・f 前、肘は 0 が下・90 が外（省くと 40）、後ろへ引く分は省くと 0.25"""
        pose, te = P(base, **over), {}
        for pre, a in (("r", r), ("l", l)):
            if not a:
                continue
            (o, u, f), k, yubi, hira = a[:4]
            n = (o * o + u * u + f * f) ** 0.5
            pose.update({pre + "o": o / n * k, pre + "u": u / n * k, pre + "f": f / n * k, pre + "elb": a[4] if len(a) > 4 else 40, pre + "elbz": a[5] if len(a) > 5 else 0.25})
            te[pre] = (yubi, hira)
        return h.mukeru(pose, **te)

    # ----- 構え -----
    # 左足を少し前へ。右手は腰に当て、左手は胸の前で掌を上へ（仕掛けを見せびらかす）。顎を上げて相手を見る。ときどき右手の甲を
    # 顔の前へ上げ、手首を返して道具の調子を見る
    koshi_te = ((0.62, -0.72, 0.1), 0.74, (-0.6, -0.5, 0.3), (-0.6, 0.0, -0.6), 85)
    misebira = ((0.42, -0.36, 0.72), 0.86, (0.1, 0.25, 0.95), (-0.15, 0.95, -0.2), 30)
    tachi = S(dict(
        hy=-0.1, hyaw=-10, cyaw=-6, hpitch=2, cpitch=-7, croll=3, hdyaw=6, hdpitch=-7, hdroll=-5,
        lgo=0.12, rgo=0.14, lgf=0.2, rgf=-0.16, lgy=10, rgy=26, lgp=2, rgp=8,
    ), r=koshi_te, l=misebira)
    nagameru = S(tachi, r=((0.5, 0.12, 0.84), 0.8, (-0.35, 0.9, 0.1), (0.1, 0.1, 0.98), 60), hyaw=-2, cyaw=8, cpitch=-3, hdyaw=-14, hdpitch=0, hdroll=6)
    kamae = Clip("Kamae", 4.8, [
        K(0.0, tachi),
        K(0.8, tachi, hy=-0.125, cpitch=-5, lu=tachi["lu"] - 0.04),
        K(1.6, tachi, hx=-0.02, croll=5, hdroll=-7),
        K(2.1, tachi, hy=-0.12, cpitch=-5),
        K(2.45, nagameru, hy=-0.11),
        K(2.7, nagameru, rtw=nagameru["rtw"] + 34),
        K(2.95, nagameru, rtw=nagameru["rtw"] - 18, hdroll=9),
        K(3.3, nagameru, hy=-0.12),
        K(3.75, tachi, hy=-0.125),
        K(4.2, tachi, cpitch=-9, hdpitch=-9),
        K(4.8, tachi),
    ], loop=True, fps=20, lag=dict(head=0.05, left=0.04), memo="シンラの構え。右手を腰に当て、左の掌を上へ向けて胸の前に出し、顎を上げる。ときどき右手の甲を顔の前で返して眺める")

    # 型の間の立ち。胸を起こし、両手を体の横へ出しておく
    sugu = S(
        P(tachi, hyaw=0, cyaw=0, croll=0, hdyaw=0, hdroll=0, hdpitch=-2, cpitch=0),
        r=((0.7, -0.62, 0.35), 0.9, (0.2, -0.3, 0.9), (-0.7, -0.5, 0.1)), l=((0.62, -0.5, 0.6), 0.9, (0.1, 0.0, 0.98), (-0.6, -0.6, 0.0)),
    )

    # ----- 通常 1 段目（ShinraUchi。0.7 秒、0.4 で当たる）打ち込み -----
    # 右肩を引いて掌を高く構え、左足を踏み込んで、掌を右上から左下へ相手の腹へ押し込む。左手は前から脇腹へ引く
    a_kaburi = S(
        sugu, r=((0.8, 0.52, -0.42), N, (0.25, 0.85, 0.3), (0.1, -0.2, 0.95), 70), l=((0.12, 0.06, 1.0), N, (-0.1, 0.35, 0.93), (-0.3, -0.85, 0.4)),
        hyaw=-30, cyaw=-36, hpitch=0, cpitch=-8, hdyaw=4, hdpitch=0,
    )
    a_ataru = S(
        sugu, r=((-0.12, -0.12, 1.0), N, (0.15, 0.85, 0.45), (-0.1, -0.35, 0.93), 50), l=((0.62, -0.7, 0.0), 0.66, (-0.1, 0.1, 1.0), (-0.9, -0.1, 0.0), 15, 1.3),
        hy=-0.29, hyaw=16, cyaw=32, hpitch=20, cpitch=10, hdyaw=-4, hdpitch=-6,
    )
    a_nuki = S(
        sugu, r=((-0.62, -0.62, 0.5), 0.93, (-0.6, -0.1, 0.8), (-0.4, -0.85, 0.2), 60), l=((0.72, -0.44, -0.54), 0.92, (0.6, -0.4, -0.6), (-0.4, -0.8, 0.0), 10, 0.9),
        hy=-0.31, hyaw=24, cyaw=42, hpitch=22, cpitch=15, hdyaw=-6, hdpitch=-8,
    )
    uchi = fumikomu(
        "ShinraUchi", 0.7, 0.4, sugu, a_kaburi, a_ataru, a_nuki, "l", muki=1, susumu=1.2 / ASHI_STUD,
        kuse=dict(shizumi=1.15, katamuki=1.3, kaeshi=1.2, mae=0.42, takasa=0.18), furi=(0.3, 0.56), tsunagu=True,
        memo="シンラの通常 1 段目（ShinraUchi）。右肩を引いて掌を高く構え、左足を踏み込んで、掌を右上から左下へ押し込んで仕掛けを撃つ",
    )
    # ----- 通常 2 段目（ShinraHane。0.7 秒、0.35 で当たる）跳ね上げ -----
    # 左へひねって沈んだ姿のまま左手を膝の外まで落とし、右足を踏み込んで、左の下から右の上へすくい上げる。胸を反らして伸び上がる
    b_kaburi = S(
        sugu, r=((-0.3, -0.25, 0.9), 0.84, (-0.8, 0.2, 0.55), (-0.3, -0.9, 0.2), 60), l=((0.62, -0.76, -0.22), N, (0.35, -0.9, -0.1), (-0.5, 0.0, 0.85), 10, 0.6),
        hy=-0.42, hyaw=28, cyaw=40, hpitch=22, cpitch=16, croll=-8, hdyaw=-6, hdpitch=-12,
    )
    b_ataru = S(
        sugu, r=((0.62, -0.7, 0.0), 0.66, (-0.1, 0.1, 1.0), (-0.9, -0.1, 0.0), 15, 1.3), l=((0.06, 0.02, 1.0), N, (-0.1, 0.55, 0.83), (-0.2, 0.8, -0.5), 30),
        hy=-0.24, hyaw=-14, cyaw=-26, hpitch=8, cpitch=-2, hdyaw=4, hdpitch=-4,
    )
    b_nuki = S(
        sugu, r=((0.74, -0.5, -0.5), 0.94, (0.6, -0.5, -0.5), (-0.4, -0.8, 0.0), 10, 0.9), l=((0.56, 0.62, 0.56), N, (0.0, 0.95, 0.3), (0.2, 0.3, -0.93), 50),
        hy=-0.1, hyaw=-28, cyaw=-46, hpitch=0, cpitch=-16, croll=8, hdyaw=10, hdpitch=-12,
    )
    hane = fumikomu(
        "ShinraHane", 0.7, 0.35, sugu, b_kaburi, b_ataru, b_nuki, "r", muki=-1, susumu=1.0 / ASHI_STUD,
        kuse=dict(shizumi=0.4, katamuki=1.3, kaeshi=1.2, mae=0.4, takasa=0.18), furi=(0.25, 0.5), tsunagu=True, mae=uchi,
        memo="シンラの通常 2 段目（ShinraHane）。左へひねって沈んだまま左手を膝の外へ落とし、右足を踏み込んで、左の下から右の上へ仕掛けをすくい上げて伸び上がる",
    )

    # ----- 通常 3 段目（ShinraFumi。1.5 秒、0.55 で当たる）踏み爆ぜ -----
    # 右足一本に乗って左の膝を腰まで上げ、両腕を左右で段違いに振り上げて溜める。右足で跳んで、下駄を地面へ叩きつける。両腕を後ろへ
    # 払って低く残り、眼鏡へ手を添えながら起きる（後隙）
    f3 = 1.5 / ASHI_STUD
    c_hajime = saigo(hane)
    r0 = c_hajime["rgf"]
    c_shizumi = S(
        sugu, r=((0.3, -0.6, 0.66), 0.8, (-0.3, 0.0, 0.95), (-0.6, -0.6, 0.0)), l=((0.35, -0.5, 0.75), 0.86, (-0.1, 0.1, 1.0), (-0.6, -0.6, 0.0)),
        hy=-0.3, hx=-0.05, hyaw=-14, cyaw=-18, hpitch=16, cpitch=10,
    )
    c_hiza = S(
        sugu, r=((0.72, 0.3, 0.5), 0.8, (-0.2, 0.9, 0.35), (-0.3, 0.1, 0.95), 80), l=((0.7, 0.72, -0.1), N, (0.45, 0.88, 0.0), (0.0, 0.0, 1.0), 60),
        hx=-0.09, hy=-0.02, hz=0.12, hyaw=-20, cyaw=-10, hroll=6, croll=9, hpitch=-6, cpitch=-14, hdyaw=8, hdpitch=4, hdroll=-6,
    )
    c_ataru = S(
        sugu, r=((0.72, -0.4, -0.56), N, (0.6, -0.4, -0.6), (-0.4, -0.8, 0.0), 10, 0.9), l=((0.86, -0.18, -0.46), N, (0.75, -0.2, -0.6), (-0.3, -0.9, 0.0), 10, 0.9),
        hy=-0.34, hz=0.1, hyaw=14, cyaw=10, hroll=-4, croll=-7, hpitch=26, cpitch=20, hdpitch=-14,
    )
    c_nokori = P(c_ataru, hy=-0.46, hpitch=32, cpitch=24, hyaw=18, cyaw=16, ru=c_ataru["ru"] + 0.22, lu=c_ataru["lu"] + 0.3, hdpitch=-18)
    megane = S(
        sugu, r=((0.42, 0.42, 0.62), 0.74, (-0.5, 0.75, 0.2), (-0.6, -0.1, -0.7), 95), l=((0.66, -0.68, 0.05), 0.76, (-0.6, -0.5, 0.3), (-0.6, 0.0, -0.6), 85),
        hy=-0.16, hyaw=6, cyaw=-8, hpitch=2, cpitch=-10, croll=4, hdyaw=-8, hdpitch=-10, hdroll=8,
    )
    l3, r3 = f3 + 0.42, f3 - 0.34
    m_l, m_r = f3 + tachi["lgf"], f3 + tachi["rgf"]

    def asi(l, r, lu=0.0, ru=0.0, lp=4.0, rp=20.0, **over):
        return dict(dict(lgf=l, rgf=r, lgu=lu, rgu=ru, lgp=lp, rgp=rp, lgo=0.16, rgo=0.18, lgy=14, rgy=28), **over)

    fumi = Clip("ShinraFumi", 1.5, [
        K(0.0, c_hajime),
        K(0.12, c_shizumi, **asi(c_hajime["lgf"], r0, lp=50, rp=4)),
        K(0.2, aida(c_shizumi, c_hiza, 0.45, 0.4, 0.5), **asi(r0 - 0.3, r0, lu=0.34, lp=50, rp=4)),
        K(0.32, c_hiza, **asi(r0 + 0.12, r0, lu=0.8, lp=22, rp=8)),
        K(0.38, c_hiza, hy=0.03, cpitch=-18, croll=11, **asi(r0 + 0.16, r0, lu=0.86, lp=16, rp=16)),
        K(0.45, c_hiza, hy=0.07, cpitch=-19, croll=11, **asi(r0 + 0.2, r0, lu=0.88, lp=14, rp=40)),
        K(0.485, aida(c_hiza, c_ataru, 0.4, 0.25, 0.15), hy=0.1, **asi(r0 + (l3 - r0) * 0.5, r0 + 0.12, lu=0.74, ru=0.1, lp=8, rp=62)),
        K(0.52, aida(c_hiza, c_ataru, 0.78, 0.6, 0.5), hy=-0.06, **asi(r0 + (l3 - r0) * 0.82, r0 + (r3 - r0) * 0.45, lu=0.36, ru=0.16, lp=2, rp=60)),
        K(0.55, c_ataru, **asi(l3, r0 + (r3 - r0) * 0.75, lu=0.0, ru=0.12, lp=0, rp=56)),
        K(0.6, aida(c_ataru, c_nokori, 0.7, 0.6, 0.6), **asi(l3, r3, ru=0.02, lp=0, rp=48)),
        K(0.66, c_nokori, **asi(l3, r3, lp=0, rp=46)),
        K(0.8, c_nokori, hy=-0.43, cpitch=20, **asi(l3, r3, lp=0, rp=46)),
        K(0.94, c_nokori, hy=-0.45, cpitch=22, hdpitch=-20, **asi(l3, r3, lp=0, rp=46)),
        K(1.08, aida(c_nokori, megane, 0.6, 0.45, 0.6, False), **asi(l3, r3, lp=0, rp=38)),
        K(1.17, megane, **asi(l3, r3 + 0.1, ru=0.06, lp=0, rp=30)),
        K(1.24, megane, hdpitch=-13, ru=megane["ru"] + 0.05, **asi(l3, m_r, lp=0, rp=14)),
        K(1.32, megane, hy=-0.15, hdroll=10, **asi(l3, m_r, lp=2, rp=12)),
        K(1.41, aida(megane, tachi, 0.6, 0.55, 0.5, False), **asi((l3 + m_l) / 2, m_r, lu=0.06, lp=4, rp=10)),
        K(1.5, tachi, lgf=m_l, rgf=m_r),
    ], utsu=0.55, fps=60, furi=(0.44, 0.7), lag=dict(hips=-0.01, chest=0.0, head=0.02, left=0.015),
        adv=(0.55 + SUSUMI[0], 0.55 + SUSUMI[1], f3),
        memo="シンラの通常 3 段目（ShinraFumi）。右足一本に乗って左の膝を高く上げ、跳んで下駄を叩きつけ、両腕を後ろへ払って低く残る。眼鏡へ手を添えながら起きる")

    # 単発の攻撃（Kogeki。0.9 秒、0.3 で当たる。型を出さない設定の時だけ）
    kogeki = Clip("Kogeki", 0.9, [
        K(0.0, tachi),
        K(0.09, aida(tachi, a_kaburi, 0.55, 0.5, 0.45), lgf=0.2, rgf=-0.16, lgo=0.12, rgo=0.14),
        K(0.18, a_kaburi, lgf=0.2, rgf=-0.16, lgo=0.12, rgo=0.14),
        K(0.3, a_ataru, lgf=0.4, rgf=-0.24, rgp=40),
        K(0.38, a_nuki, lgf=0.4, rgf=-0.24, rgp=40),
        K(0.6, a_nuki, hy=-0.27, lgf=0.4, rgf=-0.24, rgp=36),
        K(0.9, tachi),
    ], utsu=0.3, fps=30, furi=(0.17, 0.44), memo="シンラの攻撃。踏み込んで右の掌を右上から左下へ押し込む")
    return [kogeki, uchi, hane, fumi, kamae]
