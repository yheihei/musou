"""シンラ（根の国の発明家。NINJAMCP #041。#656・#662）の動きのキー。hito_clips.py の HITO から呼ばれる。

本人は指図するだけで、攻撃は全部、肩に浮いている鬼兜がする（本人 2026-12-27）。だから踏み込まず、足は立った所から動かさない。鬼兜の動きは
src/shared/ShinraEnshutsu.luau の秒ごとの表で、ここの動きはその秒に合わせる。作る前に Codex（high）と桜井さんの動画の要点に相談した
（#662 のコメント）。

- 指図が先、鬼兜が後。手が動き出して 0.05 秒で鬼兜が応じる。指図は小さく短く、その後の余波（自分の腕に振られる・地響きで跳ねる・
  爆風に押される・頭を抱える）を大きく見せて、ひ弱さを出す
- 段が進むほど崩れる: 頭突きは余裕、角の薙ぎは自分の腕に振られてけんけん、落としは地響きでへっぴり腰。置き火薬は知らん顔で拍に乗り、
  乱舞は指揮者の身ぶりから、最後は大きすぎる鬼兜に気づいて頭を抱えてしゃがむ
- 腕が短い（肩から手首まで約 0.9 スタッド）ので、手は必ず頭と胴の外へ出す
- 秒は Config.luau の Kata 節の Kojin の KariShinra（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_fumikomi import aida, saigo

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
    # 左足を少し前へ。右手は腰に当て、左手は胸の前で掌を上へ（仕組みを説いて聞かせる手つき）。顎を上げて相手を見る。ときどき右手の甲を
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

    # 足。両足とも構えの所に置いたまま。kakato は両方のかかとの上がり（度）、uku は両足が地面から浮く高さ（スタッド）、uchi はつま先を
    # 内へ向ける角度（へっぴり腰）
    def ashi(l=2.0, r=8.0, lu=0.0, ru=0.0, uchi=None, **over):
        out = {c: tachi[c] for c in ("lgo", "rgo", "lgf", "rgf", "lgy", "rgy")}
        out.update(lgp=l, rgp=r, lgu=lu / ASHI_STUD, rgu=ru / ASHI_STUD)
        if uchi is not None:
            out.update(lgy=-uchi, rgy=-uchi)
        out.update(over)
        return out

    def sizumi(x):
        """腰の沈み（スタッド）を hy へ"""
        return tachi["hy"] - x / ASHI_STUD

    # よく使う手（肩から手首への向き, 長さ, 指の向き, 掌の向く向き, 肘の向き, 肘を引く分）
    mune_te = ((0.05, 0.05, 0.95), 0.82, (-0.3, 0.6, 0.75), (-0.6, 0.3, -0.7), 45)
    yoko_te = ((0.7, -0.4, 0.4), 0.85, (0.4, -0.3, 0.85), (-0.5, -0.8, 0.0), 40)

    # ----- 通常 1 段目（ShinraZutsuki。0.8 秒、0.45 で当たる）「行け」 -----
    # 左手を耳の横へ引き、前の外へ指す。右手は腰に当てたまま。鬼兜が耳の横を抜ける風で、首だけすくめる
    a_hiku = S(
        tachi, l=((0.6, 0.62, -0.1), 0.84, (-0.1, 0.96, 0.2), (-0.3, 0.1, 0.95), 80, 0.4),
        hx=-0.05, hy=sizumi(0.08), hyaw=8, cyaw=18, cpitch=-9, croll=6, hdyaw=0, hdpitch=-8, hdroll=-4,
    )
    a_sasu = S(
        tachi, l=((0.62, 0.3, 0.72), N, (0.6, 0.25, 0.76), (-0.2, -0.95, 0.2), 60),
        hx=0.03, hy=sizumi(0.04), hyaw=-10, cyaw=-24, cpitch=2, croll=5, hdyaw=0, hdpitch=-11, hdroll=-3,
    )
    a_haneru = S(
        a_sasu, l=((0.64, 0.42, 0.66), 0.95, (0.45, 0.8, 0.4), (0.3, -0.35, 0.9), 65),
        cyaw=-19, cpitch=-4, hdpitch=-14, hdroll=-7,
    )
    a_owari = S(tachi, l=mune_te, hyaw=-2, cyaw=0, cpitch=-5, croll=0, hdyaw=0, hdpitch=-8, hdroll=0)
    zutsuki = Clip("ShinraZutsuki", 0.8, [
        K(0.0, tachi),
        K(0.05, aida(tachi, a_hiku, 0.6, 0.6, 0.6), **ashi()),
        K(0.1, a_hiku, **ashi(l=8, r=4)),
        K(0.24, a_hiku, cyaw=21, **ashi(l=10, r=4)),
        K(0.36, a_hiku, hy=sizumi(0.13), cyaw=24, cpitch=-11, **ashi(l=12, r=4)),
        K(0.41, aida(a_hiku, a_sasu, 0.62, 0.55, 0.5), hdroll=-13, hdyaw=9, hdpitch=-2, **ashi(l=6, r=8)),
        K(0.45, a_sasu, hdroll=-9, hdyaw=5, **ashi(l=2, r=14)),
        K(0.51, a_sasu, cyaw=-27, **ashi(l=2, r=16)),
        K(0.58, a_haneru, **ashi(l=2, r=14)),
        K(0.66, a_haneru, cyaw=-16, hdpitch=-11, **ashi(l=2, r=12)),
        K(0.74, aida(a_haneru, a_owari, 0.6, 0.6, 0.6), **ashi()),
        K(0.8, a_owari, **ashi()),
    ], utsu=0.45, fps=60, furi=(0.36, 0.52), tsunagu=True, lag=dict(head=0.01),
        memo="シンラの通常 1 段目（ShinraZutsuki。鬼兜の頭突き）。左手を耳の横へ引いて、前へ「行け」と指さす。右手は腰に当てたまま、足は動かさない。鬼兜が耳の横を抜ける風で首をすくめる")

    # ----- 通常 2 段目（ShinraNagi。0.8 秒、0.4 で当たる）「しっしっ」 -----
    # 左手を右の胸の前へ溜め、甲で外へ払う。払った腕に体ごと振られ、両手をばたつかせて左足だけでけんけんする
    b_hajime = saigo(zutsuki)
    b_tame = S(
        tachi, l=((-0.45, 0.12, 0.88), 0.92, (-0.9, 0.2, 0.35), (-0.2, -0.2, -0.95), 60),
        hx=0.05, hy=sizumi(0.15), hyaw=-14, cyaw=-30, cpitch=4, croll=-4, hdyaw=0, hdpitch=-4, hdroll=4,
    )
    b_harau = S(
        tachi, r=((0.82, -0.3, 0.0), 0.85, (0.6, -0.4, 0.5), (-0.5, -0.7, 0.4), 65), l=((0.95, 0.12, 0.28), N, (0.95, 0.15, 0.25), (0.1, -0.35, -0.93), 60),
        hx=0.04, hy=sizumi(0.05), hyaw=10, cyaw=24, cpitch=0, croll=-6, hdyaw=0, hdpitch=-6, hdroll=0,
    )
    b_furare = S(
        tachi, r=((0.85, 0.5, -0.1), 0.95, (0.8, 0.6, 0.1), (0.0, -0.4, 0.9), 70), l=((0.95, 0.12, -0.2), N, (0.95, 0.1, -0.3), (-0.1, -0.9, -0.3), 60),
        hx=0.13, hy=sizumi(0.0), hyaw=34, cyaw=44, cpitch=-6, croll=-12, hroll=-5, hdyaw=10, hdpitch=4, hdroll=-10,
    )
    b_ken = S(
        b_furare, r=((0.9, -0.1, 0.25), 0.95, (0.9, -0.1, 0.3), (-0.1, -0.9, 0.3), 60), l=((0.8, 0.62, 0.05), 0.95, (0.75, 0.65, 0.1), (0.0, -0.4, 0.9), 70),
        hx=0.11, hyaw=22, cyaw=24, croll=10, hroll=4, hdyaw=4, hdpitch=8, hdroll=9,
    )
    b_owari = S(tachi, r=yoko_te, l=yoko_te, hyaw=0, cyaw=0, cpitch=2, croll=0, hdyaw=0, hdpitch=-14, hdroll=0)
    nagi = Clip("ShinraNagi", 0.8, [
        K(0.0, b_hajime),
        K(0.06, aida(b_hajime, b_tame, 0.65, 0.6, 0.6), **ashi()),
        K(0.12, b_tame, **ashi(l=2, r=16)),
        K(0.27, b_tame, hy=sizumi(0.2), cyaw=-35, cpitch=7, **ashi(l=2, r=20)),
        K(0.34, aida(b_tame, b_harau, 0.5, 0.4, 0.25), **ashi(l=2, r=20)),
        K(0.4, b_harau, **ashi(l=2, r=26)),
        K(0.46, aida(b_harau, b_furare, 0.6, 0.6, 0.55), **ashi(l=2, r=34, ru=0.18)),
        K(0.52, b_furare, **ashi(l=6, r=40, ru=0.45, rgo=0.26, rgf=-0.3)),
        K(0.58, aida(b_furare, b_ken, 0.5, 0.5, 0.5), hy=sizumi(-0.12), **ashi(l=26, r=36, lu=0.12, ru=0.5, rgo=0.27, rgf=-0.26)),
        K(0.65, b_ken, hy=sizumi(0.1), **ashi(l=4, r=30, ru=0.4, rgo=0.25, rgf=-0.2)),
        K(0.73, aida(b_ken, b_owari, 0.65, 0.65, 0.6), hy=sizumi(0.02), **ashi(l=4, r=18, ru=0.14, rgo=0.18, rgf=-0.17)),
        K(0.8, b_owari, **ashi()),
    ], utsu=0.4, fps=60, furi=(0.3, 0.5), tsunagu=True, lag=dict(head=0.02),
        memo="シンラの通常 2 段目（ShinraNagi。鬼兜の角の薙ぎ）。左手を右の胸の前へ溜め、「しっしっ」と甲で外へ払う。払った腕に体ごと振られ、右足が浮いて左足だけで 1 回けんけんする")

    # ----- 通常 3 段目（ShinraOtoshi。1.7 秒、0.6 で当たる）「上、下」 -----
    # 右の指を高く上げ、つま先立ちで鬼兜を目で追って背伸びでふらつく。振り下ろすと、落ちた地響きで両足が浮き、へっぴり腰で着く。刺さって
    # もがく鬼兜を見て首をかしげ、眼鏡へ手を添えてごまかす
    c_hajime = saigo(nagi)
    c_tame = S(
        tachi, r=((0.55, -0.7, 0.4), 0.86, (0.2, -0.6, 0.75), (-0.7, -0.5, 0.0), 40), l=koshi_te,
        hy=sizumi(0.2), hyaw=0, cyaw=-6, hpitch=4, cpitch=8, croll=0, hdyaw=0, hdpitch=-8, hdroll=0,
    )
    c_ageru = S(
        tachi, r=((0.62, 0.78, 0.1), N, (0.25, 0.96, 0.1), (-0.2, -0.1, 0.97), 80), l=koshi_te,
        hx=0.0, hy=sizumi(-0.09), hyaw=6, cyaw=14, hpitch=-3, cpitch=-13, croll=-6, hdyaw=0, hdpitch=-26, hdroll=0,
    )
    c_orosu = S(
        tachi, r=((0.6, -0.55, 0.6), N, (0.45, -0.75, 0.5), (-0.5, -0.6, -0.6), 50), l=((0.7, -0.4, -0.5), 0.9, (0.6, -0.4, -0.65), (-0.4, -0.8, 0.0), 15, 0.8),
        hy=sizumi(0.25), hyaw=-4, cyaw=-12, hpitch=10, cpitch=12, croll=4, hdyaw=0, hdpitch=-6, hdroll=0,
    )
    c_tobu = S(
        tachi, r=((0.85, 0.12, 0.45), 0.92, (0.7, 0.5, 0.5), (0.0, -0.3, 0.95), 70), l=((0.86, 0.5, -0.05), 0.95, (0.7, 0.7, 0.1), (0.0, -0.2, 0.97), 75),
        hy=sizumi(-0.3), hyaw=0, cyaw=0, hpitch=-4, cpitch=-14, croll=0, hdyaw=0, hdpitch=8, hdroll=0,
    )
    c_heppiri = S(
        tachi, r=((0.55, 0.05, 0.83), 0.9, (0.2, 0.75, 0.6), (-0.1, -0.5, 0.85), 60), l=((0.6, -0.12, 0.8), 0.86, (0.2, 0.65, 0.7), (-0.1, -0.6, 0.8), 55),
        hy=sizumi(0.45), hz=-0.16, hyaw=0, cyaw=4, hpitch=28, cpitch=-4, croll=3, hdyaw=0, hdpitch=-2, hdroll=0,
    )
    megane = S(
        tachi, r=((0.42, 0.42, 0.62), 0.74, (-0.5, 0.75, 0.2), (-0.6, -0.1, -0.7), 95), l=koshi_te,
        hy=sizumi(0.06), hyaw=6, cyaw=-8, hpitch=2, cpitch=-10, croll=4, hdyaw=-8, hdpitch=-10, hdroll=8,
    )
    otoshi = Clip("ShinraOtoshi", 1.7, [
        K(0.0, c_hajime),
        K(0.1, c_tame, **ashi()),
        K(0.2, aida(c_tame, c_ageru, 0.6, 0.55, 0.5), **ashi(l=18, r=20)),
        K(0.3, c_ageru, **ashi(l=36, r=36)),
        K(0.38, c_ageru, hx=0.03, croll=-9, hdpitch=-29, **ashi(l=34, r=40)),
        K(0.46, c_ageru, hx=-0.03, croll=-2, hdpitch=-29, **ashi(l=40, r=34)),
        K(0.52, c_ageru, hy=sizumi(-0.1), cpitch=-16, hdpitch=-24, **ashi(l=40, r=38)),
        K(0.56, aida(c_ageru, c_orosu, 0.55, 0.45, 0.4), **ashi(l=20, r=20)),
        K(0.6, c_orosu, **ashi(l=0, r=6)),
        K(0.63, aida(c_orosu, c_tobu, 0.5, 0.45, 0.4), **ashi(l=16, r=18, lu=0.14, ru=0.14, uchi=0)),
        K(0.68, c_tobu, **ashi(l=26, r=26, lu=0.36, ru=0.36, uchi=14)),
        K(0.76, aida(c_tobu, c_heppiri, 0.6, 0.6, 0.6), hy=sizumi(0.1), **ashi(l=4, r=4, uchi=15)),
        K(0.83, c_heppiri, hy=sizumi(0.52), **ashi(l=0, r=2, uchi=15)),
        K(0.92, c_heppiri, **ashi(l=0, r=2, uchi=15)),
        K(1.02, c_heppiri, hdroll=13, hdyaw=4, **ashi(l=0, r=2, uchi=15)),
        K(1.12, c_heppiri, hdroll=12, hdyaw=4, cpitch=-1, **ashi(l=0, r=2, uchi=15)),
        K(1.22, c_heppiri, hdroll=-10, hdyaw=-4, hdpitch=-6, **ashi(l=2, r=6, uchi=8)),
        K(1.32, aida(c_heppiri, megane, 0.7, 0.65, 0.65), **ashi(l=6, r=10, uchi=-8)),
        K(1.41, megane, **ashi()),
        K(1.52, megane, hdpitch=-14, hdroll=10, **ashi()),
        K(1.62, aida(megane, tachi, 0.6, 0.6, 0.55, False), **ashi()),
        K(1.7, tachi),
    ], utsu=0.6, fps=60, furi=(0.52, 0.64), lag=dict(head=0.015),
        memo="シンラの通常 3 段目（ShinraOtoshi。鬼兜の落とし）。右の指を高く上げ、つま先立ちで鬼兜を見上げてふらつき、振り下ろす。落ちた地響きで両足が浮いてへっぴり腰で着き、刺さってもがく鬼兜に首をかしげ、眼鏡へ手を添えてごまかす")

    # ----- チャージ（ShinraKayaku。2.9 秒、1.8 で爆ぜる）知らん顔 -----
    # 左の掌でヘッドホンを押さえ、右手を腰に当てて、拍に乗って待つ。鬼兜の会釈に気づかず顔をそらし、爆風に上体だけ押される。背中で鬼兜が
    # 落ちた音に肩が跳ね、顔だけ右の後ろへ向ける
    mimi = ((0.72, 0.42, 0.12), 0.72, (-0.45, 0.88, 0.1), (-0.93, -0.2, -0.1), 75, 0.5)
    d_noru = S(
        tachi, l=mimi, hx=-0.03, hy=sizumi(0.0), hyaw=-6, cyaw=2, cpitch=-11, croll=5, hdyaw=4, hdpitch=-10, hdroll=-13,
    )

    def d_haku(t0, kazu, haba=0.38, **over):
        """1 拍 haba 秒。拍の頭で沈んで顎を引き、裏で伸びて顎を上げる。右のかかとで拍を取る"""
        out = []
        for i in range(kazu):
            t = t0 + haba * i
            gawa = 1 if i % 2 == 0 else -1
            out.append(K(round(t, 3), d_noru, hy=sizumi(0.1), hdpitch=-3, hdroll=-15, croll=5 + 2 * gawa, **dict(ashi(r=2), **over)))
            out.append(K(round(t + haba * 0.5, 3), d_noru, hy=sizumi(-0.02), hdpitch=-14, hdroll=-10, croll=5 - 2 * gawa, **dict(ashi(r=30), **over)))
        return out
    d_soreru = P(d_noru, hdyaw=24, hdpitch=-13, hdroll=-10)
    kayaku = Clip("ShinraKayaku", 2.9, [
        K(0.0, tachi),
        K(0.07, aida(tachi, d_noru, 0.6, 0.6, 0.6), **ashi()),
        K(0.14, d_noru, **ashi()),
    ] + d_haku(0.3, 3) + [
        K(1.42, d_soreru, hy=sizumi(0.09), hdpitch=-6, **ashi(r=2)),
        K(1.6, d_soreru, hy=sizumi(-0.02), hdpitch=-16, **ashi(r=30)),
        K(1.72, d_soreru, hy=sizumi(0.05), hdyaw=18, **ashi(r=10)),
        K(1.8, d_noru, cpitch=-17, hdyaw=10, hdpitch=-18, **ashi()),
        K(1.87, d_noru, hz=-0.09, hpitch=-9, cpitch=-24, hdyaw=8, hdpitch=-20, hdroll=-8, **ashi(l=16, r=4)),
        K(2.04, d_noru, cpitch=-14, hdpitch=-17, **ashi()),
        K(2.2, d_noru, cpitch=-15, hdpitch=-19, hdroll=-15, **ashi()),
        K(2.4, d_noru, cpitch=-13, hdpitch=-17, **ashi()),
        K(2.46, d_noru, hy=sizumi(-0.12), cpitch=-4, lu=d_noru["lu"] + 0.12, ru=d_noru["ru"] + 0.12, hdyaw=0, hdpitch=-2, hdroll=0, **ashi(l=22, r=22)),
        K(2.56, d_noru, hy=sizumi(0.08), cyaw=-14, cpitch=-4, hdyaw=-42, hdpitch=0, hdroll=4, **ashi()),
        K(2.7, d_noru, hy=sizumi(0.05), cyaw=-15, cpitch=-6, hdyaw=-44, hdpitch=-3, hdroll=6, **ashi()),
        K(2.8, aida(d_noru, tachi, 0.6, 0.6, 0.6, False), hdyaw=-14, **ashi()),
        K(2.9, tachi),
    ], utsu=1.8, fps=30, lag=dict(head=0.02),
        memo="シンラのチャージ（ShinraKayaku。鬼兜の置き火薬）。左の掌でヘッドホンを押さえ、右手を腰に当てて拍に乗って待つ。会釈した鬼兜に気づかず顔をそらし、爆ぜると胸を反らして爆風に押される。背中で鬼兜が落ちた音に肩が跳ねて、右の後ろを見る")

    # ----- 乱舞（ShinraRanbu。5.6 秒、2.0・2.3・2.56・2.78・2.96 で体当たり、3.8 で締め）指揮者 -----
    # 鬼兜と向き合って一礼し、譜面台をたたいて、両手を広げる。左から右へ手を払って 5 拍を振り、両手を高く上げて見得を切る。大きすぎると
    # 気づいて手が下がり、頭を抱えてしゃがむ。震えが収まると顔だけ上げてうかがい、白衣を払って何もなかった顔に戻る
    r_mae = ((0.55, 0.2, 0.75), 0.86)
    r_rei = S(tachi, r=(*r_mae, (0.1, 0.75, 0.6), (-0.4, -0.3, 0.85), 60), l=(*r_mae, (0.1, 0.75, 0.6), (-0.4, -0.3, 0.85), 60),
              hy=sizumi(0.05), hyaw=0, cyaw=0, hpitch=6, cpitch=12, croll=0, hdyaw=0, hdpitch=12, hdroll=0)
    r_tataku = P(r_rei, hpitch=2, cpitch=-4, hdpitch=-6)
    takai = ((0.75, 0.64, 0.18), N, (0.5, 0.85, 0.15), (-0.1, -0.2, 0.97), 75)
    r_hiraku = S(tachi, r=takai, l=takai, hy=sizumi(-0.07), hyaw=0, cyaw=0, hpitch=-2, cpitch=-14, croll=0, hdyaw=0, hdpitch=-14, hdroll=0)
    r_tame = S(
        tachi, r=((0.72, 0.66, 0.05), 0.95, (0.45, 0.88, 0.1), (-0.2, -0.1, 0.97), 75), l=((-0.2, 0.62, 0.7), 0.9, (-0.6, 0.75, 0.3), (-0.2, -0.5, 0.85), 80),
        hx=-0.06, hy=sizumi(0.05), hyaw=-14, cyaw=-26, hpitch=0, cpitch=-8, croll=8, hdyaw=6, hdpitch=-10, hdroll=-6,
    )
    sage = ((0.92, -0.25, 0.3), N, (0.85, -0.3, 0.4), (-0.1, -0.95, 0.1), 60)
    uchi_te = ((-0.2, 0.12, 0.92), 0.92, (-0.6, 0.35, 0.7), (-0.3, -0.75, 0.55), 60)
    r_1 = S(tachi, r=takai, l=sage, hx=0.05, hy=sizumi(0.14), hyaw=14, cyaw=26, hpitch=2, cpitch=4, croll=-8, hdyaw=22, hdpitch=-2, hdroll=-5)
    r_2 = S(tachi, r=uchi_te, l=takai, hx=0.03, hy=sizumi(0.1), hyaw=6, cyaw=12, hpitch=2, cpitch=0, croll=6, hdyaw=12, hdpitch=-3, hdroll=4)
    r_3 = S(
        tachi, r=((0.62, -0.5, 0.6), 0.95, (0.5, -0.5, 0.7), (-0.2, -0.9, -0.3), 50), l=((0.62, -0.5, 0.6), 0.95, (0.5, -0.5, 0.7), (-0.2, -0.9, -0.3), 50),
        hy=sizumi(0.24), hyaw=0, cyaw=0, hpitch=8, cpitch=8, croll=0, hdyaw=0, hdpitch=-6, hdroll=0,
    )
    r_4 = S(tachi, r=takai, l=uchi_te, hx=-0.03, hy=sizumi(0.1), hyaw=-6, cyaw=-14, hpitch=2, cpitch=0, croll=-6, hdyaw=-12, hdpitch=-3, hdroll=-4)
    r_5 = S(tachi, r=sage, l=takai, hx=-0.05, hy=sizumi(0.14), hyaw=-14, cyaw=-28, hpitch=2, cpitch=4, croll=8, hdyaw=-22, hdpitch=-2, hdroll=5)
    r_mitaka = P(r_hiraku, hy=sizumi(-0.1), cpitch=-20, hdpitch=-30)
    r_kizuku = S(
        tachi, r=((0.72, 0.36, 0.45), 0.86, (0.2, 0.95, 0.2), (0.0, -0.1, 0.98), 75), l=((0.72, 0.36, 0.45), 0.86, (0.2, 0.95, 0.2), (0.0, -0.1, 0.98), 75),
        hy=sizumi(0.08), hz=-0.06, hyaw=0, cyaw=0, hpitch=-4, cpitch=-14, croll=0, hdyaw=0, hdpitch=-26, hdroll=0,
    )
    kakae = ((0.72, 0.5, 0.42), 0.8, (-0.55, 0.8, -0.1), (-0.85, -0.3, -0.4), 95, 0.0)
    r_kakaeru = S(
        tachi, r=kakae, l=kakae, hy=sizumi(0.92), hz=-0.1, hyaw=0, cyaw=0, hpitch=26, cpitch=24, croll=0, hdyaw=0, hdpitch=30, hdroll=0,
    )
    r_ukagau = P(r_kakaeru, hy=sizumi(0.7), hpitch=18, cpitch=10, hdpitch=0)
    r_harau = S(
        tachi, r=((-0.05, -0.25, 0.75), 0.78, (-0.6, -0.5, 0.6), (-0.4, 0.1, -0.9), 60), l=koshi_te,
        hy=sizumi(0.04), hyaw=0, cyaw=6, hpitch=2, cpitch=4, croll=0, hdyaw=0, hdpitch=10, hdroll=0,
    )
    hiza = dict(lgo=0.09, rgo=0.09, lgf=0.06, rgf=-0.06, lgy=2, rgy=6)

    def r_furueru(t0, kazu, haba=0.09):
        """頭を抱えたままの震え（だんだん弱く）"""
        out = []
        for i in range(kazu):
            y = 2.6 * (1 - i / kazu) * (1 if i % 2 == 0 else -1)
            out.append(K(round(t0 + haba * i, 3), r_kakaeru, croll=y, hdroll=-y * 1.4, **ashi(l=22, r=26, **hiza)))
        return out
    ranbu = Clip("ShinraRanbu", 5.6, [
        K(0.0, tachi),
        K(0.14, aida(tachi, r_rei, 0.6, 0.6, 0.6, False), **ashi()),
        K(0.3, r_rei, **ashi()),
        K(0.42, r_tataku, **ashi()),
        K(0.5, r_tataku, rtw=r_tataku["rtw"] - 26, ru=r_tataku["ru"] - 0.08, hdpitch=-2, **ashi()),
        K(0.58, r_tataku, **ashi()),
        K(0.68, r_tataku, rtw=r_tataku["rtw"] - 26, ru=r_tataku["ru"] - 0.08, hdpitch=-2, **ashi()),
        K(0.78, r_tataku, **ashi()),
        K(1.1, aida(r_tataku, r_hiraku, 0.7, 0.65, 0.6), **ashi(l=12, r=14)),
        K(1.34, r_hiraku, **ashi(l=30, r=30)),
        K(1.6, r_hiraku, cpitch=-17, hdpitch=-18, hy=sizumi(-0.09), **ashi(l=36, r=36)),
        K(1.76, r_tame, **ashi(l=16, r=4)),
        K(1.88, r_tame, cyaw=-31, hy=sizumi(0.1), **ashi(l=20, r=4)),
        K(2.0, r_1, **ashi(l=2, r=22)),
        K(2.05, r_1, cyaw=30, **ashi(l=2, r=24)),
        K(2.17, aida(r_1, r_2, 0.5, 0.5, 0.5), hy=sizumi(-0.04), **ashi(l=8, r=16)),
        K(2.3, r_2, **ashi(l=4, r=12)),
        K(2.34, r_2, cyaw=9, **ashi(l=4, r=12)),
        K(2.45, aida(r_2, r_3, 0.35, 0.35, 0.3), hy=sizumi(-0.08), **ashi(l=16, r=16)),
        K(2.56, r_3, **ashi()),
        K(2.6, r_3, hy=sizumi(0.27), **ashi()),
        K(2.69, aida(r_3, r_4, 0.5, 0.5, 0.5), hy=sizumi(-0.04), **ashi(l=12, r=10)),
        K(2.78, r_4, **ashi(l=12, r=4)),
        K(2.86, aida(r_4, r_5, 0.4, 0.4, 0.35), hy=sizumi(0.0), **ashi(l=14, r=4)),
        K(2.96, r_5, **ashi(l=22, r=2)),
        K(3.03, r_5, cyaw=-33, hy=sizumi(0.17), **ashi(l=24, r=2)),
        K(3.18, aida(r_5, r_mitaka, 0.7, 0.65, 0.65), **ashi(l=26, r=24)),
        K(3.28, r_mitaka, **ashi(l=38, r=38)),
        K(3.42, r_mitaka, hdpitch=-33, **ashi(l=40, r=40)),
        K(3.52, r_kizuku, **ashi(l=4, r=8)),
        K(3.6, r_kizuku, hz=-0.1, cpitch=-18, hdpitch=-24, **ashi(l=6, r=6)),
        K(3.7, aida(r_kizuku, r_kakaeru, 0.7, 0.65, 0.75), **ashi(l=14, r=16, **hiza)),
        K(3.8, r_kakaeru, **ashi(l=22, r=26, **hiza)),
        K(3.86, r_kakaeru, hy=sizumi(0.76), **ashi(l=24, r=28, lu=0.14, ru=0.14, **hiza)),
        K(3.94, r_kakaeru, hy=sizumi(0.98), **ashi(l=22, r=26, **hiza)),
    ] + r_furueru(4.03, 8) + [
        K(4.76, r_kakaeru, **ashi(l=22, r=26, **hiza)),
        K(4.88, r_ukagau, hdyaw=0, **ashi(l=18, r=22, **hiza)),
        K(4.99, r_ukagau, hdyaw=27, **ashi(l=18, r=22, **hiza)),
        K(5.08, r_ukagau, hdyaw=25, **ashi(l=18, r=22, **hiza)),
        K(5.18, r_ukagau, hdyaw=-26, **ashi(l=16, r=20, **hiza)),
        K(5.26, aida(r_ukagau, r_harau, 0.6, 0.6, 0.6), hdyaw=-14, **ashi(l=6, r=12)),
        K(5.34, r_harau, **ashi()),
        K(5.41, r_harau, ru=r_harau["ru"] - 0.3, rtw=r_harau["rtw"], **ashi()),
        K(5.49, aida(r_harau, tachi, 0.5, 0.5, 0.45, False), **ashi()),
        K(5.6, tachi),
    ], utsu=[2.0, 2.3, 2.56, 2.78, 2.96, 3.8], fps=30, lag=dict(head=0.02),
        memo="シンラの乱舞（ShinraRanbu。鬼兜の体当たり 5 回と、大きくなって落ちる締め）。鬼兜と向き合って一礼し、譜面台をたたいて両手を広げ、指揮者のように左から右へ 5 拍を振る。両手を高く上げて見得を切るが、大きすぎると気づいて頭を抱えてしゃがみ、震える。左右をうかがい、白衣を払って構えへ戻る")

    # 単発の攻撃（Kogeki。0.9 秒、0.3 で当たる。型を出さない設定の時だけ）。頭突きと同じ「行け」
    kogeki = Clip("Kogeki", 0.9, [
        K(0.0, tachi),
        K(0.1, a_hiku, **ashi(l=8, r=4)),
        K(0.2, a_hiku, cyaw=22, **ashi(l=10, r=4)),
        K(0.3, a_sasu, **ashi(l=2, r=14)),
        K(0.42, a_haneru, **ashi(l=2, r=14)),
        K(0.62, a_haneru, cyaw=-15, **ashi(l=2, r=10)),
        K(0.9, tachi),
    ], utsu=0.3, fps=30, furi=(0.2, 0.36), memo="シンラの攻撃。左手を耳の横へ引いて、前へ「行け」と指さす")
    return [kogeki, zutsuki, nagi, otoshi, kayaku, ranbu, kamae]
