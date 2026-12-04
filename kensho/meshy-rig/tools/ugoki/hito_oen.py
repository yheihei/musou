"""おえん（甲賀・笈・糸脈）の動きのキー（#296）。hito_clips.py の KOGA から読まれる。

公式（NINJAMCP #036）は 忍術「糸脈」・武器「笈（背負う箱）」・雑賀の出で甲賀で修行中、まで。所作の記述は無く、下は開発の解釈。
右手の持ち物は笈の糸（Buki.luau の boneMigi の OiIto。小さな木の箱と光る糸が指の向きへ 2 スタッド伸びる）なので、右手の
指の向き = 糸の伸びる向き。打つ姿では指を糸の走る向きへ向ける。
秒は Config.luau の Kata 節の Kojin の KariOen（動きの名前は型 ID と同じ。src/shared/Ugoki.spec.luau が確かめる）。

  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py Oen
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py e Oen OenIto docs/shots/296/2026-12-05-OenIto.png 9
"""

from hito import K, P, Clip
from hito_clips import MAE_SHITA, SOTO_SHITA, UE_UCHI, furi_no_kagi, furi_no_karada, kamae


def oen(h):
    M = h.mukeru
    # 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
    nigiri = ((-0.6, 0.6, 0.3), (-0.3, 0.2, -0.9))  # 糸の端をつまむ左手（指は内・上、掌は体の側）
    tsuku = ((0.1, -0.9, 0.4), (0, -0.4, -0.9))  # 地面へ向けた手（指は下・前）
    hiraku = ((0.75, 0.6, 0.2), (0, -0.3, 0.95))  # 外・上へ開いた手（掌は前）
    hau = ((0.8, -0.55, 0.25), (0.3, -0.7, -0.6))  # 糸を地面へ走らせる手（指は外・下）

    # 立ち: 左足を前にした半身で膝を少し落とし、右手を右胸の前に上げ、左手を左の腰の前に下げて、両手の間に糸を斜めに張る
    # （公式の絵は両の拳を胸の前に寄せて笈の肩紐を握る姿）。右手の指は左手の方（内・下）へ向ける
    tachi = M(dict(
        hyaw=-14, cyaw=-6, hy=-0.04, hpitch=2, hdyaw=10, hdpitch=-2,
        ro=0.2, ru=0.02, rf=0.6, relb=60, relbz=0.2,
        lo=0.22, lu=-0.66, lf=0.42, lelb=40, lelbz=0.2,
        lgf=0.12, rgf=-0.08, lgo=0.04, rgo=0.06, rgy=24, lgy=6,
    ), r=((-0.8, -0.58, -0.1), (0.1, 0.1, -1)), l=nigiri)
    ushiro = dict(lo=0.56, lu=-0.5, lf=-0.3, lelb=35, lelbz=0.9)  # 振る間、後ろへ流す左腕

    # ----- 通常の 3 段 -----
    # 1 段目（OenItomuchi。0.8 秒、0.45 で当たる）。伸び上がって右手の糸を右肩の後ろへ高く引き出し（左手は前へ伸ばして狙う）、
    # 右足を踏み込んで右上から左下へ斜めに鞭打ち、手首を返して左の腰の外まで振り抜いて残す
    mk, ma, mn = furi_no_karada(tachi, 1, "r", nobi=0.03)
    m_hiki = M(P(
        mk, hz=-0.04, lgp=14, ro=0.62, ru=0.66, rf=-0.2, relb=80, relbz=0.5,
        lo=-0.02, lu=-0.06, lf=0.84, lelb=45, lelbz=0.0,
    ), r=((0.35, 0.6, -0.72), (0.3, 0.6, 0.74)), l=MAE_SHITA)
    m_ataru = M(P(ma, ro=-0.06, ru=0.06, rf=0.97, relb=60, relbz=0.0, **ushiro), r=((-0.3, -0.25, 0.92), (0.2, -0.95, -0.2)))
    m_nuki = M(P(mn, ro=-0.72, ru=-0.46, rf=0.42, relb=45, relbz=0.0, **ushiro), r=((-0.7, -0.6, -0.4), (0.3, -0.7, 0.65)))
    itomuchi = Clip("OenItomuchi", 0.8, furi_no_kagi(
        0.8, 0.45, tachi, m_hiki, m_ataru, m_nuki, tame=dict(ru=0.72, cyaw=-52), nokoshi=dict(ru=-0.5, hpitch=13),
    ), utsu=0.45, fps=20, furi=(0.3, 0.62), memo="おえんの通常 1 段目（OenItomuchi。糸鞭）。伸び上がって右手の糸を右肩の後ろへ高く引き出し、右足を踏み込んで右上から左下へ斜めに鞭打ち、左の腰の外まで振り抜いて残す")

    # 2 段目（OenKaeshi。0.75 秒、0.35 で当たる）。左の腰へ流れた糸を低く溜め、左足を踏み込んで左下から右上へ手首を返して
    # 打ち返し、伸び上がって右手を右の頭の横へ高く残す（左腕は逆の左下へ伸ばす）
    kk, ka, kn = furi_no_karada(tachi, -1, "l", nobi=-0.1)
    k_tame = M(P(
        kk, hpitch=8, cpitch=4,
        ro=-0.7, ru=-0.46, rf=0.4, relb=50, relbz=0.0,
        lo=0.5, lu=-0.5, lf=-0.1, lelb=30, lelbz=0.8,
    ), r=((-0.6, -0.5, -0.62), (0.3, -0.8, 0.5)))
    k_ataru = M(P(
        ka, ro=0.12, ru=0.14, rf=0.96, relb=70, relbz=0.0,
        lo=0.42, lu=-0.55, lf=-0.38, lelb=40, lelbz=1.0,
    ), r=((0.3, 0.3, 0.9), (-0.9, 0.2, 0.25)))
    k_nuki = M(P(
        kn, hy=tachi["hy"] + 0.02, hpitch=2, cpitch=-6, hdpitch=-6,
        ro=0.8, ru=0.5, rf=0.16, relb=85, relbz=0.3,
        lo=0.6, lu=-0.62, lf=-0.2, lelb=30, lelbz=0.8,
        lgp=10, rgp=36,
    ), r=((0.6, 0.75, -0.3), (-0.6, 0.2, -0.75)))
    kaeshi = Clip("OenKaeshi", 0.75, furi_no_kagi(
        0.75, 0.35, tachi, k_tame, k_ataru, k_nuki, tame=dict(hy=tachi["hy"] - 0.14), nokoshi=dict(ru=0.54, hy=tachi["hy"] + 0.01),
    ), utsu=0.35, fps=60, furi=(0.2, 0.52), memo="おえんの通常 2 段目（OenKaeshi。返し糸）。左の腰へ流れた糸を低く溜め、左足を踏み込んで左下から右上へ打ち返し、伸び上がって右手を右の頭の横へ高く残す")

    # 3 段目（OenKarame。2.1 秒、0.7 で糸が届いて引き寄せ、1.1 で打ち払う）。右手を右耳の後ろへ引いて左手で狙い、左足を大きく
    # 踏み込んで糸を前へまっすぐ投げる。届いた糸を左手でもつかみ、両手で右の腰へ一気に手繰り寄せ（体を右へひねって後ろへ乗る）、
    # その溜めから右足を踏み込んで、右から左へ水平に打ち払って吹き飛ばす。振り抜いた姿を残す
    r_hiki = M(P(
        tachi, hyaw=-34, cyaw=-40, hy=-0.01, hz=-0.06, hpitch=-4, cpitch=-5, hdyaw=30, hdpitch=-2,
        ro=0.5, ru=0.56, rf=-0.34, relb=80, relbz=0.5,
        lo=-0.04, lu=-0.02, lf=0.88, lelb=45, lelbz=0.0,
        lgf=0.06, rgf=-0.1, lgp=22, rgp=12, rgy=30,
    ), r=((0.3, 0.5, -0.8), (0.4, 0.6, 0.7)), l=MAE_SHITA)
    r_nageru = M(P(
        tachi, hyaw=16, cyaw=36, hy=-0.2, hz=0.3, hpitch=14, cpitch=4, hdyaw=-14, hdpitch=-6,
        ro=-0.04, ru=0.02, rf=0.98, relb=55, relbz=0.0,
        lo=0.16, lu=-0.46, lf=0.56, lelb=40, lelbz=0.2,
        lgf=0.56, lgy=4, rgf=-0.14, rgp=34, rgy=20,
    ), r=((-0.05, -0.05, 1), (0, -1, 0)), l=MAE_SHITA)
    # 届いた糸を左手でもつかむ（両手が前）
    r_tsukamu = M(P(
        r_nageru, cyaw=20, hy=-0.22, hz=0.32,
        lo=-0.2, lu=-0.1, lf=0.86, lelb=45, lelbz=0.0,
    ), l=((-0.3, 0.1, 0.95), (-0.9, 0, -0.3)))
    # 手繰る: 両手を右の腰へ引き付け、体を右へひねって後ろ足へ乗る
    r_taguru = M(P(
        tachi, hyaw=-34, cyaw=-50, hy=-0.2, hz=-0.14, hpitch=-8, cpitch=-6, hdyaw=40, hdpitch=-2,
        ro=0.6, ru=-0.5, rf=-0.22, relb=75, relbz=0.9,
        lo=-0.36, lu=-0.2, lf=0.7, lelb=50, lelbz=0.0,
        lgf=0.44, lgy=4, rgf=-0.2, rgy=34, rgp=0,
    ), r=((0.1, -0.2, 0.97), (-0.9, 0.1, 0.2)), l=((-0.5, 0.1, 0.86), (-0.7, 0, -0.7)))
    r_utsu = M(P(
        tachi, hyaw=10, cyaw=30, hy=-0.2, hz=0.3, hpitch=10, cpitch=2, hdyaw=-8, hdpitch=-2,
        ro=0.0, ru=0.0, rf=0.98, relb=70, relbz=0.0,
        lgf=-0.06, lgp=30, rgf=0.52, rgy=8,
        **ushiro,
    ), r=((-0.45, 0, 0.9), (0, -1, 0)))
    r_nuki = M(P(
        r_utsu, hyaw=20, cyaw=62, hy=-0.22, hz=0.33, hpitch=12, hdyaw=-20,
        ro=-0.8, ru=0.06, rf=0.34, relb=55, relbz=0.0,
    ), r=((-0.9, 0.1, -0.4), (0.1, -0.95, -0.2)))
    karame = Clip("OenKarame", 2.1, [
        K(0.0, tachi),
        K(0.26, r_hiki),
        K(0.5, r_hiki, cyaw=-46, hy=0.0, ru=0.6),
        K(0.62, r_nageru),
        K(0.7, r_tsukamu),
        K(0.74, r_tsukamu, hz=0.3),
        K(0.9, r_taguru),
        K(1.0, r_taguru, cyaw=-56, hy=-0.22, ro=0.64, rf=-0.26),
        K(1.1, r_utsu),
        K(1.19, r_nuki),
        K(1.7, r_nuki, hy=-0.2, ru=0.02, hpitch=10),
        K(2.1, tachi),
    ], utsu=[0.7, 1.1], fps=30, furi=(0.5, 1.26), memo="おえんの通常 3 段目（OenKarame。絡め取り）。右手を右耳の後ろへ引いて左手で狙い、左足を踏み込んで糸を前へ投げ、届いた糸を両手で右の腰へ手繰り寄せ、右足を踏み込んで右から左へ打ち払う。振り抜いた姿を残す")

    # ----- チャージ（OenItowana。2.5 秒、1.3 で当たる）-----
    # 伸び上がって右手を右肩の後ろ（背の笈）へ回して糸をつかみ、頭の上へ引き出してから、片膝をついて右手を地面につく（左手は胸の前に
    # 立てる）。網が張られる間は手をついたまま低く溜め、立ち上がりながら右手を右上へ・左手を左下へ引き分けて糸を引き絞る。
    # 引き絞った姿を残す
    w_oi = M(P(
        tachi, hyaw=-8, cyaw=-22, hy=0.0, hpitch=-4, cpitch=-6, hdyaw=8, hdpitch=-8,
        ro=0.4, ru=0.72, rf=-0.3, relb=80, relbz=0.4,
        lo=-0.1, lu=-0.3, lf=0.7, lelb=45, lelbz=0.0,
        lgf=0.07, rgf=-0.05, lgp=22, rgp=24,
    ), r=((0.1, 0.4, -0.9), (0.2, 0.9, 0.4)), l=MAE_SHITA)
    w_hiku = M(P(
        tachi, hyaw=0, cyaw=4, hy=0.03, hpitch=-3, cpitch=-8, hdyaw=0, hdpitch=-12,
        ro=0.3, ru=0.9, rf=0.28, relb=75, relbz=0.2,
        lo=-0.1, lu=-0.4, lf=0.6, lelb=45, lelbz=0.0,
        lgf=0.07, rgf=-0.05, lgp=30, rgp=32,
    ), r=((0, 0.95, 0.3), (0, -0.3, 0.95)), l=MAE_SHITA)
    w_furu = M(P(
        w_hiku, hy=-0.3, hz=0.05, hpitch=18, cpitch=8, hdpitch=2,
        ro=0.06, ru=0.1, rf=0.94, relb=60, relbz=0.0,
        lgf=0.24, rgf=-0.3, rgp=40, lgp=0,
    ), r=((0, -0.3, 0.95), (0, -0.95, -0.3)))
    w_tsuku = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=-0.78, hz=0.1, hpitch=40, cpitch=20, hdyaw=0, hdpitch=4,
        ro=-0.1, ru=-0.96, rf=0.22, relb=60, relbz=0.0,
        lo=-0.36, lu=-0.3, lf=0.5, lelb=45, lelbz=0.0,
        lgf=0.3, rgf=-0.42, rgp=62, rgy=4, lgy=8,
    ), r=tsuku, l=UE_UCHI)
    w_shibori = M(P(
        tachi, hyaw=-10, cyaw=-22, hy=-0.08, hz=-0.02, hpitch=-5, cpitch=-8, hdyaw=10, hdpitch=-8,
        ro=0.66, ru=0.62, rf=0.12, relb=80, relbz=0.4,
        lo=0.5, lu=-0.66, lf=0.36, lelb=30, lelbz=0.3,
        lgf=0.2, rgf=-0.16, lgo=0.08, rgo=0.1, rgy=28, rgp=14,
    ), r=((0.5, 0.8, -0.3), (-0.5, 0.1, -0.85)), l=((0.4, -0.8, 0.4), (-0.6, 0.1, -0.8)))
    itowana = Clip("OenItowana", 2.5, [
        K(0.0, tachi),
        K(0.2, w_oi),
        K(0.38, w_hiku),
        K(0.5, w_furu),
        K(0.6, w_tsuku),
        K(0.85, w_tsuku, hy=-0.8, hdpitch=0, lu=-0.26),
        K(1.1, w_tsuku, hy=-0.82, hdpitch=-6, cpitch=22, lu=-0.24),
        K(1.2, w_tsuku, hy=-0.6, hpitch=30, cpitch=14, ro=-0.06, ru=-0.8, rf=0.4),
        K(1.3, w_shibori),
        K(1.4, w_shibori, hy=-0.06, ru=0.68, lu=-0.7, cyaw=-28),
        K(1.95, w_shibori, hy=-0.09, ru=0.6, cyaw=-20),
        K(2.5, tachi),
    ], utsu=1.3, fps=30, memo="おえんのチャージ（OenItowana。糸罠）。背の笈から糸を頭の上へ引き出し、片膝をついて右手を地面について網を張り、立ち上がりながら右手を右上へ・左手を左下へ引き分けて引き絞る。引き絞った姿を残す")

    # ----- 乱舞（OenIto。糸脈・千筋。3.5 秒。1.5 で引き絞り、1.8 で弾く）-----
    # 伸び上がって両手を肩の後ろ（背の笈）へ回し、両腕を外・上へ大きく広げてから、足を開いて低く沈みながら両手を外・下へ払って
    # 糸を地面へ走らせる。網が張られる間は低いまま両手で糸を繰る（左右の手を互い違いに上下）。両手を握って胸の前で交差させて
    # 引き絞り（網が締まる）、0.3 秒後に伸び上がって両腕を外・上へ開いて弾く。開いた姿を残し、膝に手をついて息を整える
    s_oi = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=0.02, hpitch=-5, cpitch=-8, hdyaw=0, hdpitch=-10,
        ro=0.42, ru=0.72, rf=-0.28, relb=80, relbz=0.4,
        lo=0.42, lu=0.72, lf=-0.28, lelb=80, lelbz=0.4,
        lgf=0.0, rgf=0.0, lgo=0.04, rgo=0.04, lgy=10, rgy=10, lgp=30, rgp=30,
    ), r=((0.1, 0.4, -0.9), (0.2, 0.9, 0.4)), l=((0.1, 0.4, -0.9), (0.2, 0.9, 0.4)))
    s_hiroge = M(P(
        s_oi, hy=0.03, hpitch=-6, cpitch=-10, hdpitch=-14,
        ro=0.74, ru=0.58, rf=0.2, relb=80, relbz=0.3,
        lo=0.74, lu=0.58, lf=0.2, lelb=80, lelbz=0.3,
    ), r=hiraku, l=hiraku)
    s_hau = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=-0.42, hz=0.02, hpitch=14, cpitch=8, hdyaw=0, hdpitch=-8,
        ro=0.78, ru=-0.4, rf=0.3, relb=30, relbz=0.5,
        lo=0.78, lu=-0.4, lf=0.3, lelb=30, lelbz=0.5,
        lgf=0.06, rgf=-0.06, lgo=0.3, rgo=0.3, lgy=22, rgy=22,
    ), r=hau, l=hau)
    s_shibori = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=-0.5, hz=0.0, hpitch=20, cpitch=14, hdyaw=0, hdpitch=10,
        ro=-0.62, ru=0.06, rf=0.5, relb=45, relbz=0.0,
        lo=-0.62, lu=-0.14, lf=0.56, lelb=45, lelbz=0.0,
        lgf=0.06, rgf=-0.06, lgo=0.26, rgo=0.26, lgy=22, rgy=22,
    ), r=((-0.7, 0.6, 0.3), (0.2, 0.3, -0.9)), l=((-0.7, 0.6, 0.3), (0.2, 0.3, -0.9)))
    s_hajiku = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=0.02, hz=0.0, hpitch=-7, cpitch=-12, hdyaw=0, hdpitch=-16,
        ro=0.76, ru=0.58, rf=0.16, relb=80, relbz=0.3,
        lo=0.76, lu=0.58, lf=0.16, lelb=80, lelbz=0.3,
        lgf=0.04, rgf=-0.04, lgo=0.1, rgo=0.1, lgy=18, rgy=18, lgp=34, rgp=34,
    ), r=hiraku, l=hiraku)
    s_iki = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=-0.26, hz=0.0, hpitch=20, cpitch=16, hdyaw=0, hdpitch=18,
        ro=0.1, ru=-0.86, rf=0.4, relb=40, relbz=0.0,
        lo=0.1, lu=-0.86, lf=0.4, lelb=40, lelbz=0.0,
        lgf=0.04, rgf=-0.04, lgo=0.16, rgo=0.16, lgy=16, rgy=16,
    ), r=tsuku, l=tsuku)
    s_keys = [
        K(0.0, tachi),
        K(0.22, s_oi),
        K(0.44, s_hiroge),
        K(0.54, s_hiroge, hy=0.035, ru=0.62, lu=0.62),
        K(0.8, s_hau),
    ]
    # 網が張られる間、低いまま両手で糸を繰る（左右の手を互い違いに上下。だんだん深く）
    for i in range(5):
        t = 0.9 + 0.1 * i
        zure = 0.09 if i % 2 == 0 else -0.09
        s_keys.append(K(t, s_hau, ru=-0.4 + zure, lu=-0.4 - zure, hy=-0.42 - 0.012 * i, cyaw=6 if i % 2 == 0 else -6))
    s_keys += [
        K(1.4, s_hau, hy=-0.46, ro=0.7, lo=0.7, ru=-0.3, lu=-0.3, rf=0.5, lf=0.5),
        K(1.5, s_shibori),
        K(1.7, s_shibori, hy=-0.54, hpitch=22, ro=-0.66, lo=-0.66),
        K(1.75, s_shibori, hy=-0.3, hpitch=8, cpitch=2, hdpitch=-4, ro=0.1, lo=0.1, ru=0.36, lu=0.36, rf=0.84, lf=0.84, relb=70, lelb=70),
        K(1.8, s_hajiku),
        K(1.9, s_hajiku, hy=0.02, ru=0.61, lu=0.61),
        K(2.35, s_hajiku, hy=-0.03, ru=0.5, lu=0.5, lgp=6, rgp=6, hdpitch=-10),
        K(2.7, s_iki),
        K(2.95, s_iki, hy=-0.29, cpitch=20, hdpitch=22),
        K(3.2, s_iki, hy=-0.25, cpitch=14, hdpitch=14),
        K(3.5, tachi),
    ]
    ito = Clip("OenIto", 3.5, s_keys, utsu=[1.5, 1.8], fps=30, memo="おえんの乱舞（OenIto。糸脈・千筋）。背の笈へ両手を回して両腕を大きく広げ、足を開いて低く沈みながら糸を地面へ走らせ、両手で糸を繰る。胸の前で両手を交差させて引き絞り、伸び上がって両腕を外・上へ開いて弾く。膝に手をついて息を整える")

    return [itomuchi, kaeshi, karame, itowana, ito, kamae(tachi, "おえんの構え。左足を前にした半身で膝を少し落とし、右手を右胸の前、左手を左の腰の前に置いて、両手の間に糸を斜めに張る", iki=0.01, mune=1.2)]
