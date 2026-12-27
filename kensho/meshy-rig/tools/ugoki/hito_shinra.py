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
from hito_fumikomi import aida, fumikomu, saigo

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
    # 作りかけ（通常 2・3・チャージ・乱舞は、この下に足す）
    _ = (aida, saigo)
    return [uchi, kamae]
