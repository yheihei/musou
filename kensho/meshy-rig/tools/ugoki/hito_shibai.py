"""イベントシーンの芝居の動き（#687。甲賀2 の勝った後）のキー。hito_clips.py の SHIBAI が読む。

型・構えの表（Ugoki<人物>.luau）とは別の表（Ugoki<人物>Shibai.luau）に書く。戦闘では使わず、台本の手順 Shibai だけが出す。
- どの動きも tsunagu（終わりで構えへ戻らない。待機の構えに戻ると芝居が切れる）。次の動きが来るまで残す姿は、動きを長めに書くか、
  くり返す動き（loop）にする
- 歩き（aruku）は、台本の Move が体を同じ速さで動かす間だけ足を運ぶ。足の前後は地面からの値（Clip の adv）なので、台本の
  距離・秒と、ここの HOSU・HOBA・PPO を必ずそろえる
- 長さは脚・腕の長さを 1 とした比
"""

import math

from hito import K, P, Clip
from hito_clips import KOSHI, MAE_SHITA, UE_MAE, UE_UCHI, ken
from hito_fumikomi import aida

TARASU = ((0.05, -1, 0.05), (-1, 0, 0))  # 力なく下げた手（指は下、掌は体へ）
SASHIDASU = ((-0.1, 0.05, 1), (0.1, 1, -0.05))  # 差し出した手（指は前、掌は上）
MUNE_ATE = ((-1, 0.35, 0), (0, 0, -1))  # 胸に当てた手（指は内、掌は体へ）


def yurete(base, length, name, memo, fps=10, **hizumi):
    """姿 base から hizumi だけ動いて戻る、くり返す動き（息と揺れ）"""
    naka = dict(base)
    for key, value in hizumi.items():
        naka[key] = naka.get(key, 0.0) + value
    return Clip(name, length, [K(0.0, base), K(length / 2, naka), K(length, base)], loop=True, fps=fps, tsunagu=True, memo=memo)


# ===== 岩爺 =====
def ganzi(h):
    M = h.mukeru
    # 立ち（hito_clips.py の岩爺の構えと同じ姿）: 左手は胸の前の片手拝み、右手は背へ回す
    tachi = M(dict(
        hdpitch=6, hy=-0.01,
        lo=-0.46, lu=-0.36, lf=0.46, lelb=40, lelbz=0.0,
        ro=-0.2, ru=-0.8, rf=-0.3, relb=75, relbz=1.2,
        lgy=14, rgy=14,
    ), l=UE_UCHI, r=((-1, -0.3, 0), (0, 0, -1)))
    # 船を送る: 高く上げた左手を、川の先へ大きく振り下ろす（遠くの船から見える大きさ）
    ageru = M(P(
        tachi, hpitch=-3, cpitch=-6, cyaw=-10, hdpitch=-8, hy=0.0,
        lo=0.34, lu=0.86, lf=0.2, lelb=60, lelbz=0.3, lgo=0.1, rgo=0.06,
    ), l=UE_MAE)
    ike = M(P(
        ageru, hpitch=8, cpitch=6, cyaw=14, hdpitch=0, hy=-0.07, hz=0.06,
        lo=0.1, lu=0.12, lf=0.95, lelb=50, lelbz=0.0, lgf=0.16,
    ), l=((0, 0.25, 1), (0, -1, 0.25)))
    ike_ato = P(ike, hy=-0.085, cyaw=17, lu=0.02)
    okuru = Clip("Okuru", 5.6, [
        K(0.0, ageru), K(0.7, ageru, lo=0.42, croll=3), K(1.3, ageru, lo=0.26, croll=-3, cyaw=-14),
        K(1.48, aida(ageru, ike, 0.5, 0.4, 0.35)), K(1.62, ike), K(1.74, ike_ato), K(2.7, ike, lu=0.06), K(3.6, tachi, hdpitch=10), K(5.6, tachi, hdpitch=6),
    ], fps=20, tsunagu=True, memo="岩爺。高く上げた左手を川の先へ振り下ろし、船を先へ行かせる")

    # 船を見送った顔: ゆっくりうなずき、後ろの足音に頭から振り向く（体は台本の Muku が回す）
    kiku = P(tachi, hdyaw=46, hdpitch=2, cyaw=14, hy=-0.03)
    mukau = P(tachi, hy=-0.09, hpitch=6, hdpitch=0, lgo=0.12, rgo=0.12)
    unazuku = Clip("Unazuku", 6.0, [
        K(0.0, tachi, hdpitch=0, cpitch=-2), K(0.35, tachi, hdpitch=1, cpitch=-2), K(0.85, tachi, hdpitch=25, cpitch=5, hy=-0.02), K(1.15, tachi, hdpitch=23, cpitch=4, hy=-0.02),
        K(1.6, tachi, hdpitch=2, cpitch=0), K(1.85, tachi, hdpitch=3), K(2.05, kiku), K(2.35, kiku, hdyaw=50),
        K(2.6, kiku, hdyaw=62, cyaw=26, hy=-0.06), K(3.05, mukau, hdyaw=10), K(3.3, mukau, hy=-0.11), K(3.6, mukau), K(6.0, mukau),
    ], fps=20, lag=dict(chest=0.03), tsunagu=True, memo="岩爺。船へ深くうなずき、後ろの足音に頭から振り向いて追手へ向き直る")
    machi = yurete(mukau, 2.4, "Mukau", "岩爺。追手の前に腰を落として立つ。片手拝みのまま", cpitch=2.0, hy=-0.012)

    # 咲耶に気づく: 顔が先に上がって止まり、遅れて肩が落ち、拝む手がほどけて下がる
    hodoku = M(P(
        tachi, hy=-0.03, hdpitch=-3, cpitch=7,
        lo=-0.22, lu=-0.74, lf=0.42, lelb=35, lelbz=0.1,
    ), l=((-0.4, -0.3, 1), (-0.8, 0.5, 0)))
    kizuku = Clip("Kizuku", 4.0, [
        K(0.0, mukau), K(0.3, mukau, hdpitch=1), K(0.46, mukau, hdpitch=-9, cpitch=-4, hy=-0.05), K(0.85, mukau, hdpitch=-8, cpitch=-3, hy=-0.05),
        K(1.15, aida(mukau, hodoku, 0.6, 0.6, 0.3), hdpitch=-5), K(1.7, hodoku), K(4.0, hodoku, hdpitch=-2),
    ], fps=20, tsunagu=True, memo="岩爺。歩いてくるのが咲耶だと気づき、拝む手がほどけて下がる")

    # 手を差し出す: 左足を踏み出して腰を落とし、掌を上にした左手を咲耶の高さへ。右手は背のまま
    nobasu = M(P(
        tachi, hy=-0.17, hz=0.16, hpitch=13, cpitch=10, cyaw=-12, hdpitch=4, hdroll=5,
        lo=-0.06, lu=-0.3, lf=0.86, lelb=20, lelbz=0.1,
        lgf=0.46, rgf=-0.05, rgp=16, lgy=4,
    ), l=SASHIDASU)
    fumi = P(aida(hodoku, nobasu, 0.45, 0.4, 0.25), lgf=0.26, lgu=0.12, lgp=6)
    sashidasu = Clip("Sashidasu", 9.0, [
        K(0.0, hodoku), K(0.35, hodoku, hy=-0.05, hdpitch=2), K(0.62, fumi), K(0.85, aida(hodoku, nobasu, 0.85, 0.75, 0.55), lgf=0.46, rgf=-0.05, rgp=10),
        K(1.25, nobasu), K(1.5, nobasu, hy=-0.18, lf=0.88), K(2.6, nobasu, lu=-0.27), K(3.0, nobasu, lu=-0.31, hdroll=7), K(4.4, nobasu, lu=-0.28, hdroll=6), K(9.0, nobasu, lu=-0.31),
    ], fps=20, tsunagu=True, memo="岩爺。左足を踏み出して腰を落とし、掌を上にした左手を咲耶へ差し出す")

    # 手が止まる: もう少し伸ばそうとして、背の右手を後ろへ引かれ、体ごと止まる
    motto = P(nobasu, hz=0.22, hpitch=17, cyaw=-18, lf=0.95, lu=-0.24, hdpitch=0)
    hikareru = M(P(
        nobasu, hz=0.08, hy=-0.14, hpitch=5, cpitch=0, cyaw=-30, hyaw=-8, croll=-4, hdpitch=-8, hdroll=0,
        lo=0.02, lu=-0.2, lf=0.74, lelb=30,
        ro=0.0, ru=-0.72, rf=-0.52, relb=70, relbz=1.2,
    ), l=((-0.1, 0.35, 1), (0.1, 1, -0.3)), r=((-0.6, -0.5, -0.7), (0, 0.6, -0.8)))
    tomaru = Clip("Tomaru", 5.0, [
        K(0.0, nobasu), K(0.3, nobasu, lf=0.88), K(1.0, motto), K(1.12, motto, hz=0.225), K(1.2, hikareru, hdpitch=4), K(1.32, hikareru, hz=0.05, cyaw=-34), K(1.5, hikareru),
        K(3.0, hikareru, lu=-0.24), K(5.0, hikareru, lu=-0.22),
    ], fps=30, tsunagu=True, memo="岩爺。もう少し伸ばした所で、背の右手を後ろへ引かれて止まる")
    # 肩越しに後ろをうかがう（正面の寄り）。頭がゆっくり右へ回る
    ukagau = Clip("Ukagau", 8.0, [
        K(0.0, hikareru), K(0.45, hikareru, hdyaw=-4), K(1.3, hikareru, hdyaw=-34, hdpitch=0, cyaw=-34), K(1.7, hikareru, hdyaw=-38, hdpitch=2, cyaw=-34),
        K(4.0, hikareru, hdyaw=-36, hdpitch=6, lu=-0.36, cyaw=-33), K(8.0, hikareru, hdyaw=-36, hdpitch=7, lu=-0.38, cyaw=-33),
    ], fps=20, tsunagu=True, memo="岩爺。右の肩越しに後ろをうかがい、差し出した手が力なく下がる")
    return [okuru, unazuku, machi, kizuku, sashidasu, tomaru, ukagau, *ganzi_koga3(h, tachi)] + koga3start.ganzi(h)


# ===== 咲耶 =====
# 歩き: 歩数・1 歩の秒・1 歩の長さ（脚の長さの比）。台本の Move の距離（HOSU × HOBA × 脚の長さ）と秒（HOSU × PPO）に合わせる
HOSU, PPO, HOBA = 9, 0.6, 0.62


def aruki(name, base, hosu, ppo, hoba, ageru, ato, memo, yure=1.0, hajime="r", fps=30):
    """姿 base のまま hosu 歩だけ歩いて止まる動き。体は 0 秒から hosu × ppo 秒まで同じ速さで進む。歩いている途中（両足が着き、hajime の足が
    半歩後ろ）から始まり、着く足はいつも体の半歩先へ出す。最後の足は体の真下に着けて止まり、もう片方は半歩後ろに残る（tomari_no_ashi）。
    ageru は足を上げる高さ、ato は止まった後の秒、yure は体の揺れの倍率"""
    byo, kyori = hosu * ppo, hosu * hoba
    ma0 = {"l": "r", "r": "l"}[hajime]
    ichi = {hajime: -0.5 * hoba, ma0: 0.5 * hoba}
    keys = []

    def key(t, f, u, p, hy, hoka):
        c = P(base, **hoka)
        c["hy"] = base.get("hy", 0.0) + hy
        for pre in ("l", "r"):
            c[pre + "gf"], c[pre + "gu"], c[pre + "gp"] = f[pre], u[pre], p[pre]
        keys.append(K(round(t, 4), c))

    pre = hajime
    for i in range(hosu):
        saki = (i + 1.5) * hoba if i < hosu - 1 else kyori
        moto = ichi[pre]
        ma = {"l": "r", "r": "l"}[pre]
        muki = 1.0 if pre == "l" else -1.0
        # w は 1 歩の中の割合。f 足の進み、u 上げ、pp 上げる足のかかと、mp 乗っている足のかかと、hy 腰の高さ
        for w, f, u, pp, mp, hy in (
            (0.0, 0.0, 0.0, 26.0, -8.0, -0.055),
            (0.14, 0.04, 0.03, 36.0, 0.0, -0.06),
            (0.34, 0.3, ageru, 26.0, 0.0, -0.025),
            (0.56, 0.66, ageru * 0.8, 6.0, 0.0, -0.01),
            (0.8, 0.95, ageru * 0.35, -10.0, 8.0, -0.03),
        ):
            nosu = math.sin(math.pi * min(1.0, w + 0.1))  # 乗っている足の上へ寄る割合
            furi = 2 * w - 1
            key((i + w) * ppo, {pre: moto + (saki - moto) * f, ma: ichi[ma]}, {pre: u, ma: 0.0}, {pre: pp, ma: mp}, hy, dict(
                hx=-0.035 * muki * nosu * yure, hroll=2.4 * muki * nosu * yure, croll=-2.8 * muki * nosu * yure,
                hyaw=-5.0 * muki * furi, cyaw=2.5 * muki * furi, hdroll=base.get("hdroll", 0.0) + 5.0 * muki * nosu * yure,
                lf=base["lf"] - 0.05 * muki * furi, rf=base["rf"] + 0.05 * muki * furi,
            ))
        ichi[pre] = saki
        pre = ma
    # 止まる: 最後の足に乗って一度沈み、体が前へ行きかけて戻る
    tome = tomari(base, hoba, {"l": "r", "r": "l"}[pre])
    chigai = dict(ichi)
    for dt, hy, hz in ((0.0, -0.05, 0.0), (0.14, -0.065, 0.05), (0.45, -0.03, 0.0), (ato, -0.03, 0.0)):
        c = P(tome, hz=tome["hz"] + hz)
        c["hy"] = base.get("hy", 0.0) + hy
        c["lgf"], c["rgf"] = chigai["l"], chigai["r"]
        keys.append(K(round(byo + dt, 4), c))
    return Clip(name, round(byo + ato, 4), keys, fps=fps, lag=dict(head=0.1, left=0.07, right=0.07), adv=(0.0, byo, kyori), tsunagu=True, memo=memo)


def tomari(base, hoba, mae):
    """歩き終えた姿: mae の足が体の真下、もう片方が半歩後ろでかかとを上げて残る"""
    ato = {"l": "r", "r": "l"}[mae]
    c = P(base, hy=base.get("hy", 0.0) - 0.03, hz=-0.06)
    c[mae + "gf"], c[ato + "gf"], c[ato + "gp"] = 0.0, -0.5 * hoba, 14.0
    return c


def sakuya(h):
    M = h.mukeru
    # 操られた立ち: 頭が前へ落ちて傾き、両腕は力なく下がる。右手の手裏剣も下げたまま
    tareru = M(dict(
        hy=-0.01, hpitch=2, cpitch=9, hdpitch=27, hdroll=9,
        lo=0.14, lu=-0.96, lf=0.08, lelb=20, lelbz=0.2,
        ro=0.14, ru=-0.96, rf=0.08, relb=20, relbz=0.2,
        lgy=4, rgy=4,
    ), l=TARASU, r=TARASU)
    aruku = aruki("Aruku", tareru, HOSU, PPO, HOBA, 0.1, 6.0, "咲耶。頭を垂れ、腕を下げたまま、一歩ずつ歩いてきて止まる", yure=1.0)
    matsu = Clip("Matsu", 2.0, [K(0.0, aruku.keys[0][1]), K(2.0, aruku.keys[0][1])], loop=True, fps=1, tsunagu=True, memo="咲耶。歩き出す前の姿（Aruku の始め）")
    # 顔だけがゆっくり上がる。体は動かない
    tome = tomari(tareru, HOBA, "r")
    ageta = P(tome, hdpitch=-3, hdroll=13, cpitch=5)
    miageru = Clip("Miageru", 8.0, [
        K(0.0, tome), K(0.3, tome), K(1.25, ageta), K(8.0, ageta),
    ], fps=20, tsunagu=True, memo="咲耶。顔だけがゆっくり上がり、首を傾げたまま動かない")
    tatsu = Clip("Tatsu", 2.0, [K(0.0, ageta), K(2.0, ageta)], loop=True, fps=1, tsunagu=True, memo="咲耶。首を傾げたまま動かない")
    return [matsu, aruku, miageru, tatsu] + koga3start.sakuya(h)


# ===== 狐白 =====
def kohaku(h):
    M = h.mukeru
    # 岩爺の背に隠れて低く寄り、右手（カメラから見て手前）で、背へ回した右の前腕をつかむ。つかむ所は岩爺の Tomaru の骨の位置から出した
    TSUKAMU_TE = ((-0.35, -0.1, 1), (-1, 0.0, -0.35))
    hisomu = M(dict(
        hyaw=-14, cyaw=-6, hy=-0.2, hz=0.1, hpitch=14, cpitch=8, hdpitch=8,
        ro=-0.1, ru=-0.62, rf=0.4, relb=40, relbz=0.4,
        lo=0.12, lu=-0.85, lf=0.12, lelb=20, lelbz=0.3,
        lgf=0.24, rgf=-0.2, rgy=30, lgy=0, rgp=20, rgo=0.04,
    ), l=TARASU, r=TSUKAMU_TE)
    nobasu = M(P(hisomu, cyaw=20, hz=0.16, ro=-0.3, ru=-0.58, rf=0.74), r=TSUKAMU_TE)
    hiku = M(P(nobasu, cyaw=2, hz=0.06, ro=-0.43, ru=-0.5, rf=0.34, relb=50), r=TSUKAMU_TE)
    # 始めの約 1 秒は体 2 つ分だけ後ろで待つ（画の外）。岩爺の右手が引かれる 1.12〜1.2 秒に、届いて引く
    matsu = P(hisomu, hz=-1.5, hy=-0.24, lgf=-1.2, rgf=-1.7)
    machi = Clip("Matsu", 2.0, [K(0.0, matsu), K(2.0, matsu)], loop=True, fps=1, tsunagu=True, memo="狐白。踏み込む前に、画の外で待つ姿（Tsukamu の始め）")
    tsukamu = Clip("Tsukamu", 6.0, [
        K(0.0, matsu), K(0.92, matsu), K(1.03, aida(matsu, nobasu, 0.6, 0.6, 0.7), lgf=0.0, lgu=0.1, rgf=-0.6), K(1.12, nobasu), K(1.2, hiku), K(1.32, hiku, hz=0.03), K(1.55, hiku), K(6.0, hiku),
    ], fps=30, tsunagu=True, memo="狐白。岩爺の背の後ろから踏み込み、右手で、背へ回した右の前腕をつかんで引く")
    # 肩の後ろから面がゆっくりのぞき、左手が岩爺の右の肩に乗る
    nozoku = M(P(
        hiku, hy=0.0, hx=-0.22, hz=0.14, hpitch=8, cpitch=6, hroll=6, croll=10, hdroll=14, hdpitch=0, hdyaw=6, rgp=30,
        ro=-0.55, ru=-0.6, rf=0.35, lo=0.12, lu=-0.11, lf=0.49, lelb=40, lelbz=0.0,
    ), l=((0.0, -0.35, 1), (0.0, -1, -0.35)))
    nozoki = Clip("Nozoku", 8.0, [
        K(0.0, hiku), K(0.5, hiku, hy=-0.18, lu=-0.6, lf=0.3), K(1.15, nozoku, lu=0.02), K(1.35, nozoku), K(1.6, nozoku, hdroll=16), K(8.0, nozoku, hdroll=17, hdyaw=8),
    ], fps=20, tsunagu=True, memo="狐白。つかんだまま、岩爺の右の肩の後ろから狐面をのぞかせ、左手を肩に乗せる")
    return [machi, tsukamu, nozoki, *kohaku_koga3(h)]


# ===== コンガ =====
def konga(h):
    M = h.mukeru
    NIGIRU_R = ((-0.4, 0.1, 0.9), (-0.5, -0.8, -0.1))
    NIGIRU_L = ((-0.4, 0.1, 0.9), (-0.5, -0.8, -0.1))
    tatsu = dict(
        hy=-0.08, hpitch=6, cpitch=6, hdpitch=-4,
        ro=-0.24, ru=-0.42, rf=0.6, relb=50, relbz=0.3,
        lo=-0.3, lu=-0.32, lf=0.64, lelb=50, lelbz=0.3,
        lgf=0.2, rgf=-0.18, lgo=0.1, rgo=0.14, lgy=10, rgy=26, rgp=8,
    )
    osu = M(P(tatsu, hz=0.14, hy=-0.14, hpitch=14, cpitch=12, cyaw=-10, rf=0.76, lf=0.8, ru=-0.42, lu=-0.32, rgp=26), r=NIGIRU_R, l=NIGIRU_L)
    hiku = M(P(tatsu, hz=-0.1, hy=-0.1, hpitch=-2, cpitch=0, cyaw=12, rf=0.42, lf=0.46, ru=-0.42, lu=-0.32), r=NIGIRU_R, l=NIGIRU_L)
    kogu = Clip("Kogu", 2.2, [K(0.0, hiku), K(0.95, osu), K(1.2, osu, hz=0.13), K(2.2, hiku)], loop=True, fps=20, lag=dict(chest=0.04, left=0.06, right=0.06), tsunagu=True, memo="コンガ。艫で櫓を両手で押し引きする")
    # 櫓の手が止まり、岸へ身を乗り出す
    nori = M(P(tatsu, hz=0.12, hy=-0.05, hpitch=9, cpitch=2, hdpitch=-8, rf=0.56, lf=0.6), r=NIGIRU_R, l=NIGIRU_L)
    tomeru = Clip("Tomeru", 8.0, [
        K(0.0, hiku), K(0.8, osu), K(1.1, aida(osu, nori, 0.3, 0.2, 0.3)), K(1.5, nori), K(2.6, nori, hz=0.17, hdpitch=-10), K(8.0, nori, hz=0.17, hdpitch=-10),
    ], fps=20, tsunagu=True, memo="コンガ。櫓を押す手が止まり、岸へ身を乗り出す")
    # 台詞: 岸を見たまま話し、「その頭領が」のあたりで櫓から手が落ちて、肩と頭が落ちる
    otosu = M(P(
        tatsu, hy=-0.13, hz=0.02, hpitch=8, cpitch=20, hdpitch=26, hdroll=-3,
        ro=0.16, ru=-0.94, rf=0.2, relb=40, relbz=0.2, lo=0.16, lu=-0.94, lf=0.2, lelb=40, lelbz=0.2,
    ), l=((0, -1, 0.2), (-0.6, 0, -0.8)), r=((0, -1, 0.2), (-0.6, 0, -0.8)))
    unadareru = Clip("Unadareru", 12.0, [
        K(0.0, nori, hz=0.17, hdpitch=-10), K(0.8, nori, hdpitch=-6, hz=0.15), K(1.5, nori, hdpitch=0, hdroll=4, hz=0.13), K(2.4, nori, hdpitch=-6, hz=0.15),
        K(3.0, nori, hdpitch=-4, hz=0.13), K(3.6, aida(nori, otosu, 0.5, 0.4, 0.55), hdpitch=6), K(4.3, otosu, hdpitch=20), K(4.7, otosu), K(12.0, otosu, hdpitch=29),
    ], fps=20, lag=dict(head=0.08), tsunagu=True, memo="コンガ。岸を見たまま話し、櫓から手が落ちて、肩と頭が落ちる")
    return [kogu, tomeru, unadareru, *konga_koga3(h)] + koga3start.konga(h)


# ===== 於兎 =====
def oto(h):
    M = h.mukeru
    # 船べりから岸へ身を乗り出し、左手を胸に当てる。右手の巻物は下げる
    miru = M(dict(
        hy=-0.05, hz=0.08, hpitch=10, cpitch=2, hdpitch=-6,
        lo=-0.42, lu=-0.3, lf=0.36, lelb=60, lelbz=0.2,
        ro=0.24, ru=-0.86, rf=0.2, relb=35, relbz=0.2,
        lgf=0.18, rgf=-0.12, rgp=14, rgy=16,
    ), l=MUNE_ATE, r=((0, -0.6, 0.8), (-1, 0, 0)))
    okuru = yurete(miru, 2.6, "Miru", "於兎。左手を胸に当て、岸へ身を乗り出して見る", hy=-0.02, cpitch=2.0, hdroll=3.0)
    fuseta = P(miru, hy=-0.09, hz=0.02, hpitch=6, cpitch=16, hdpitch=30, hdroll=5, lu=-0.36)
    fuseru = Clip("Fuseru", 12.0, [K(0.0, miru), K(0.6, miru, hdpitch=-3), K(1.5, fuseta), K(1.8, fuseta, hdpitch=32), K(12.0, fuseta)], fps=20, tsunagu=True, memo="於兎。胸に手を当てたまま、頭と肩が落ちる")
    return [okuru, fuseru, *oto_koga3(h)] + koga3start.oto(h)


# ===== 宇迦 =====
def uka(h):
    M = h.mukeru
    # 両手を前で重ね、まっすぐ岸を見る
    miru = M(dict(
        hy=-0.02, cpitch=1, hdpitch=-2,
        ro=-0.42, ru=-0.62, rf=0.34, relb=50, relbz=0.2,
        lo=-0.42, lu=-0.6, lf=0.38, lelb=50, lelbz=0.2,
        lgy=6, rgy=6,
    ), r=((-0.7, -0.7, 0.2), (0, 0, -1)), l=((-0.7, -0.7, 0.2), (0, 0, -1)))
    okuru = yurete(miru, 3.0, "Miru", "宇迦。両手を前で重ね、まっすぐ岸を見る", hy=-0.012, cpitch=1.5)
    fuseta = P(miru, cpitch=7, hdpitch=20, hdyaw=10, hy=-0.04)
    fuseru = Clip("Fuseru", 12.0, [K(0.0, miru), K(0.9, miru), K(1.9, fuseta), K(12.0, fuseta, hdpitch=22)], fps=20, tsunagu=True, memo="宇迦。目を伏せる")
    return [okuru, fuseru, *uka_koga3(h)] + koga3start.uka(h)


# ===== 根の国の忍（下忍の体を大きくした追手の頭） =====
def shinobi(h):
    M = h.mukeru
    # 走り込んだ勢いを右足で受けて低く沈み、刀を右の下段に、左手を前へ
    ukeru = M(dict(
        hyaw=-34, cyaw=-6, hy=-0.32, hz=-0.2, hpitch=2, cpitch=4, hdpitch=-2,
        ro=0.6, ru=-0.5, rf=-0.34, relb=40, relbz=0.9,
        lo=0.1, lu=-0.24, lf=0.8, lelb=40, lelbz=0.2,
        lgf=0.42, rgf=-0.4, lgo=0.08, rgo=0.12, rgy=44, lgy=0, rgp=14,
    ), r=ken((0.4, -0.35, -0.85), (0.6, -0.5, -0.34)), l=UE_MAE)
    kamaeru = P(ukeru, hy=-0.27, hz=0.0, hpitch=10, cpitch=8, hdpitch=0)
    keru = P(ukeru, hy=-0.12, hz=-0.1, hpitch=-4, lgf=0.4, lgu=0.1, lgp=-14, rgf=-0.2)
    tomaru = Clip("Tomaru", 9.0, [
        K(0.0, keru), K(0.12, ukeru, hy=-0.24), K(0.26, ukeru, hy=-0.35), K(0.6, kamaeru), K(1.8, kamaeru, hy=-0.285, cpitch=9), K(3.4, kamaeru), K(6.0, kamaeru, hy=-0.285), K(9.0, kamaeru),
    ], fps=30, tsunagu=True, memo="根の国の忍。走り込んだ勢いを足で受けて沈み、刀を下段に、左手を前へ構える")
    # 後ろの足音に頭を回し、立ち上がりながら半身で退いて道を開け、頭を垂れる
    tatsu = M(P(
        ukeru, hyaw=-58, cyaw=-10, hy=-0.05, hz=-0.06, hpitch=3, cpitch=8, hdpitch=20, hdyaw=-40,
        ro=0.26, ru=-0.9, rf=0.02, relb=35, relbz=0.4, lo=0.2, lu=-0.92, lf=0.06, lelb=35, lelbz=0.3,
        lgf=-0.02, rgf=-0.34, lgo=0.02, lgy=-30, rgy=70, rgp=0,
    ), r=ken((0.25, -0.75, 0.6), (0.2, -0.9, 0.1)), l=TARASU)
    akeru = Clip("Akeru", 14.0, [
        K(0.0, kamaeru), K(0.25, kamaeru, hdyaw=-46, hdpitch=-2), K(0.6, kamaeru, hdyaw=-60, hy=-0.25),
        K(0.95, aida(kamaeru, tatsu, 0.5, 0.45, 0.4), hdyaw=-60, hdpitch=0, lgu=0.12, lgf=0.16, lgp=10, rgf=-0.4),
        K(1.25, aida(kamaeru, tatsu, 0.9, 0.85, 0.85), hdpitch=4, lgu=0.0, lgf=-0.02, rgf=-0.36), K(1.6, tatsu), K(2.0, tatsu, hdpitch=24), K(14.0, tatsu, hdpitch=23),
    ], fps=20, tsunagu=True, memo="根の国の忍。後ろの足音に頭を回し、半身で退いて道を開け、頭を垂れる")
    return [tomaru, akeru]


# ===== 甲賀3 の勝った後（#699。台本 Koga3Kachi） =====
# 岩爺・狐白・コンガ・於兎・宇迦は上の関数の並びの末尾に足し、令・アトザ・ハヤテ・下忍はここの関数が全部を返す
KOBUSHI_MAE = ((0, 0.1, 1), (-1, 0, 0))  # 前へ出した握り（指は前、掌は体の内）
TSUKU_TE = ((-0.2, -0.5, 0.85), (0, -0.85, -0.5))  # 地面や体に置く手（指は前の下、掌は下）
KUDARI = dict(lgf=-0.6, lgp=64, lgo=0.02, lgy=8)  # 左の膝をついた脚（つま先を立てる）


def furimuku(name, base, memo, hidari=True, ageta=None):
    """後ろの音へ振り向く。体は台本の Muku が約 0.5 秒で回すので、頭と胸が先に回って戻り、足を片方ずつ踏み替える"""
    s = 1.0 if hidari else -1.0
    ato = P(ageta or base, hdpitch=-6)
    saki, tsugi = ("l", "r") if hidari else ("r", "l")
    return Clip(name, 3.4, [
        K(0.0, base), K(0.1, base, hdyaw=s * 34, hdpitch=-4), K(0.22, base, hdyaw=s * 44, hdpitch=-6, cyaw=s * 18, hy=base.get("hy", 0.0) - 0.03, **{saki + "gu": 0.1}),
        K(0.36, base, hdyaw=s * 26, hdpitch=-6, cyaw=s * 10, hy=base.get("hy", 0.0) - 0.04, **{tsugi + "gu": 0.1}), K(0.52, ato, hdyaw=s * 8, hy=base.get("hy", 0.0) - 0.05), K(0.8, ato), K(3.4, ato, hdpitch=-8),
    ], fps=20, tsunagu=True, memo=memo)


def ganzi_koga3(h, tachi):
    M = h.mukeru
    # 膝をついた令を見下ろす。拝む手のまま、あごだけを引く
    miorosu = yurete(P(tachi, hdpitch=20, cpitch=6), 2.6, "HizaMiorosu", "岩爺。拝む手のまま、膝をついた令を見下ろす", hy=-0.012, cpitch=1.6)
    # 逃げる足取り: 急ぎ足で来て、倒れた兵の手の前で止まる
    isogu = P(tachi, hpitch=7, cpitch=5, hdpitch=2)
    kuru = aruki("Kuru", isogu, 3, 0.4, 0.8, 0.12, 0.6, "岩爺。急ぎ足で来て、倒れた兵の手の前で止まる（3 歩。脚の長さの 2.4 倍を 1.2 秒）", yure=0.8)
    tomatta = tomari(isogu, 0.8, "r")
    miru = P(tomatta, hdpitch=34, cpitch=9, hpitch=8)
    mikudasu = Clip("Mikudasu", 3.8, [
        K(0.0, tomatta), K(0.12, tomatta, hy=tomatta["hy"] - 0.02), K(0.42, miru), K(0.6, miru, hdpitch=32), K(1.9, miru, hdpitch=33),
        K(2.25, miru, hdpitch=4, cpitch=4), K(3.8, miru, hdpitch=3, cpitch=4),
    ], fps=20, tsunagu=True, memo="岩爺。足もとの手を見下ろし、目を先へ戻す")
    # 足を高く上げてまたぎ、そのまま行く
    matagu = aruki("Matagu", P(isogu, hdpitch=4), 4, 0.44, 1.0, 0.13, 0.5, "岩爺。左足、右足の順に高く上げて手をまたぎ、そのまま先へ行く（4 歩。脚の長さの 4 倍を 1.76 秒）", yure=0.8, hajime="l")
    for t, c in matagu.keys:
        if 0.0 < t < 0.44:
            c["lgu"] *= 2.8 if t < 0.25 else 6.4
            c["hy"] += 0.02
            c["hpitch"] = 2
        elif 0.44 < t < 0.88:
            c["rgu"] *= 3.6
    furi = furimuku("Furimuku", P(tachi, hdpitch=20, cpitch=6), "岩爺。鬨の声へ振り向く", hidari=False, ageta=tachi)
    return [miorosu, furi, kuru, mikudasu, matagu]


def kohaku_koga3(h):
    M = h.mukeru
    HIKUI_ASHI = dict(lgf=0.42, rgf=-0.34, lgo=0.04, rgo=0.08, rgy=34, lgy=0, rgp=30)
    NOBASU_TE = ((-0.1, -0.05, 1), (-0.8, -0.6, 0))
    # 低く寄って、右手（カメラの側）をゆっくり伸ばす。左手は膝の上
    hikui = M(dict(
        hyaw=-10, cyaw=-6, hy=-0.44, hz=0.02, hpitch=22, cpitch=14, hdpitch=8,
        ro=0.02, ru=-0.52, rf=0.44, relb=60, relbz=0.4,
        lo=0.0, lu=-0.72, lf=0.42, lelb=40, lelbz=0.2, **HIKUI_ASHI,
    ), r=NOBASU_TE, l=TSUKU_TE)
    todoku = M(P(hikui, cyaw=16, hz=0.16, hpitch=26, ro=-0.06, ru=-0.42, rf=0.88, hdpitch=10), r=NOBASU_TE)
    nobasu = Clip("Nobasu", 3.4, [
        K(0.0, hikui), K(0.5, hikui, rf=0.5), K(1.3, aida(hikui, todoku, 0.45, 0.4, 0.45)), K(1.7, aida(hikui, todoku, 0.5, 0.48, 0.5)),
        K(2.5, aida(hikui, todoku, 0.92, 0.9, 0.9)), K(2.9, todoku), K(3.4, todoku, rf=0.9),
    ], fps=20, tsunagu=True, memo="狐白。低く寄り、令の巻物へ右手をゆっくり伸ばす。指先が届く手前まで")
    # 棍棒が落ちて、手を引く。伸ばした姿のまま 0.28 秒、0.4 秒で引き切る
    hiku = M(P(
        hikui, hyaw=-22, cyaw=-20, hy=-0.34, hz=-0.24, hpitch=0, cpitch=0, hdpitch=-8, hdyaw=-10,
        ro=0.3, ru=-0.36, rf=0.3, relb=60, relbz=0.8, lo=0.3, lu=-0.5, lf=0.3,
    ), r=((-0.2, 0.7, 0.7), (-0.6, 0.0, 0.6)), l=UE_MAE)
    ochitsuku = P(hiku, hy=-0.38, hz=-0.2, hpitch=6, cpitch=4, hdpitch=-8, hdyaw=-6)
    hikkomeru = Clip("Hikkomeru", 6.2, [
        K(0.0, todoku), K(0.27, todoku, rf=0.92), K(0.33, aida(todoku, hiku, 0.35, 0.3, 0.55)), K(0.42, hiku), K(0.5, hiku, hy=-0.3, hz=-0.28), K(0.9, ochitsuku),
        K(2.6, ochitsuku, hy=-0.39), K(4.4, ochitsuku), K(6.2, ochitsuku, hy=-0.39),
    ], fps=30, tsunagu=True, memo="狐白。目の前に落ちた棍棒から手を引き、腰を引いてアトザを見上げる")
    # 後ろへ跳びのく。台本が着く所へ置くので、始めは 1.65 前にいる
    MAE = 1.65
    kagamu = P(hiku, hz=MAE - 0.24, hy=-0.5, hpitch=14, lgf=MAE + 0.42, rgf=MAE - 0.34)
    tobu = M(P(
        hiku, hz=0.8, hy=-0.02, hpitch=-6, cpitch=10, hdpitch=0, hdyaw=10, ro=0.6, ru=-0.35, rf=0.3, lo=0.6, lu=-0.3, lf=0.3,
        lgf=1.0, lgu=0.34, lgp=30, rgf=0.55, rgu=0.4, rgp=46,
    ), r=MAE_SHITA, l=MAE_SHITA)
    tsuita = M(P(
        hikui, hyaw=-20, cyaw=-8, hy=-0.5, hz=-0.02, hpitch=20, cpitch=10, hdpitch=0, hdyaw=0,
        ro=0.42, ru=-0.55, rf=-0.2, relbz=0.8, lo=0.1, lu=-0.62, lf=0.55, lgf=0.4, rgf=-0.4,
    ), r=TARASU, l=TSUKU_TE)
    tatsu = P(tsuita, hy=-0.26, hz=-0.04, hpitch=9, cpitch=4, hdpitch=0)
    tobinoku = Clip("Tobinoku", 4.2, [
        K(0.0, kagamu), K(0.1, kagamu, hy=-0.54), K(0.2, aida(kagamu, tobu, 0.5, 0.4, 0.4), lgf=MAE + 0.3, lgu=0.1, rgf=MAE - 0.4, rgu=0.16),
        K(0.3, tobu), K(0.44, aida(tobu, tsuita, 0.6, 0.6, 0.5), lgu=0.12, rgu=0.02, lgf=0.6, rgf=-0.3), K(0.52, tsuita, hy=-0.46), K(0.6, tsuita, hy=-0.56, hz=-0.08),
        K(1.0, tatsu, hy=-0.3), K(1.3, tatsu), K(3.0, tatsu, hdpitch=3, hy=-0.27), K(4.2, tatsu),
    ], fps=30, tsunagu=True, memo="狐白。後ろへ跳びのいて低く着き、顔を上げて令の巻物を見る（体は始めの所から脚の長さの 1.65 倍だけ下がる）")
    return [nobasu, hikkomeru, tobinoku]


def konga_koga3(h):
    M = h.mukeru
    # 息を切らして立つ（戦った後）
    iki = M(dict(
        hy=-0.1, hpitch=10, cpitch=10, hdpitch=-2,
        ro=0.24, ru=-0.86, rf=0.24, relb=40, relbz=0.4, lo=0.24, lu=-0.86, lf=0.24, lelb=40, lelbz=0.4,
        lgo=0.14, rgo=0.14, lgf=0.12, rgf=-0.1, lgy=16, rgy=22,
    ), l=KOBUSHI_MAE, r=KOBUSHI_MAE)
    kiku = yurete(iki, 1.5, "Kiku", "コンガ。肩で息をする", hy=-0.02, cpitch=4, hdpitch=2)
    # 灯を見回す: 左、右、上
    odoroku = Clip("Odoroku", 5.2, [
        K(0.0, iki, hdpitch=-6), K(0.5, iki, hdyaw=34, hdpitch=-8, cyaw=12, hy=-0.07), K(1.3, iki, hdyaw=38, hdpitch=-8, cyaw=14, hy=-0.07),
        K(1.9, iki, hdyaw=-36, hdpitch=-8, cyaw=-14, hy=-0.08), K(3.2, iki, hdyaw=-40, hdpitch=-9, cyaw=-14), K(5.2, iki, hdyaw=-38, hdpitch=-8, cyaw=-14),
    ], fps=20, lag=dict(chest=0.06), tsunagu=True, memo="コンガ。囲む灯を、左から右へ見回す")
    # 走ってきた勢いで膝をつき、兵の背に両手を置く。台詞の終わりに頭が落ちる
    tsuku = M(dict(
        hy=-0.62, hz=0.02, hpitch=26, cpitch=20, hdpitch=30,
        ro=-0.1, ru=-0.62, rf=0.74, relb=50, relbz=0.2, lo=-0.06, lu=-0.66, lf=0.7, lelb=50, lelbz=0.2,
        rgf=0.36, rgo=0.14, rgy=18, **KUDARI,
    ), r=TSUKU_TE, l=TSUKU_TE)
    hashiri = P(iki, hy=-0.12, hpitch=16, lgf=0.4, rgf=-0.45, rgp=40, lgy=0, rgy=6)
    hizamazuku = Clip("Hizamazuku", 7.2, [
        K(0.0, hashiri), K(0.16, aida(hashiri, tsuku, 0.5, 0.4, 0.3), lgf=0.0, lgu=0.12, rgf=0.3, lgp=30), K(0.32, tsuku, hy=-0.58, cpitch=12, hdpitch=20), K(0.42, tsuku, hy=-0.65),
        K(0.7, tsuku), K(1.9, tsuku, hdpitch=26, cpitch=18), K(3.2, tsuku, hdpitch=30), K(3.9, tsuku, hdpitch=48, cpitch=30, hy=-0.64), K(7.2, tsuku, hdpitch=50, cpitch=31, hy=-0.64),
    ], fps=20, tsunagu=True, memo="コンガ。走ってきた勢いで膝をつき、倒れた兵に両手を置く。台詞の終わりに頭が落ちる")
    return [kiku, furimuku("Furimuku", iki, "コンガ。鬨の声へ振り向く", hidari=False), odoroku, hizamazuku]


def oto_koga3(h):
    M = h.mukeru
    tatsu = M(dict(
        hy=-0.06, hpitch=4, cpitch=2, hdpitch=-2,
        lo=0.0, lu=-0.62, lf=0.5, lelb=50, lelbz=0.2, ro=0.26, ru=-0.84, rf=0.24, relb=35, relbz=0.3,
        lgf=0.12, rgf=-0.14, rgp=6, rgy=20, lgy=6,
    ), l=((-0.4, 0.3, 0.85), (-0.7, 0, -0.4)), r=((0, -0.6, 0.8), (-1, 0, 0)))
    kiku = yurete(tatsu, 1.9, "Kiku", "於兎。巻物を下げ、半身で立つ", hy=-0.018, cpitch=3)
    # 南の灯から北の旗へ、体ごと見回す。左手が胸の前へ上がる
    ageru = M(P(tatsu, lo=-0.24, lu=-0.24, lf=0.5, cpitch=-4), l=((-0.5, 0.8, 0.2), (0, 0, -1)))
    odoroku = Clip("Odoroku", 5.2, [
        K(0.0, tatsu, hdyaw=30), K(0.4, tatsu, hdyaw=44, hdpitch=-8, cyaw=16), K(1.1, tatsu, hdyaw=46, hdpitch=-8, cyaw=18),
        K(1.6, ageru, hdyaw=-20, hdpitch=-10, cyaw=-8, hy=-0.03), K(2.1, ageru, hdyaw=-46, hdpitch=-10, cyaw=-20), K(3.0, ageru, hdyaw=-48, hdpitch=-11, cyaw=-20),
        K(3.6, ageru, hdyaw=-6, hdpitch=-12, cyaw=-4), K(5.2, ageru, hdyaw=-4, hdpitch=-12),
    ], fps=20, lag=dict(chest=0.05), tsunagu=True, memo="於兎。左の灯から右の旗へ見回し、左手が胸の前へ上がる")
    # しゃがんで、倒れた兵へ左手を伸ばす
    kagami = M(P(
        tatsu, hy=-0.6, hz=0.0, hpitch=24, cpitch=16, hdpitch=26, lo=0.02, lu=-0.5, lf=0.8, ro=0.2, ru=-0.8, rf=0.3,
        rgf=0.24, rgo=0.06, rgp=0, rgy=10, **KUDARI,
    ), l=TSUKU_TE)
    hashiri = P(tatsu, hy=-0.1, hpitch=14, lgf=0.4, rgf=-0.45, rgp=40)
    kagamu = Clip("Kagamu", 7.2, [
        K(0.0, hashiri), K(0.2, aida(hashiri, kagami, 0.45, 0.4, 0.3), lgf=0.0, lgu=0.12, lgp=30, rgf=0.16), K(0.4, kagami, hy=-0.56, cpitch=8), K(0.55, kagami, hy=-0.62), K(0.8, kagami),
        K(2.8, kagami, hdpitch=28), K(3.6, kagami, hdpitch=34, cpitch=19), K(7.2, kagami, hdpitch=35, cpitch=19),
    ], fps=20, tsunagu=True, memo="於兎。駆け寄ってしゃがみ、倒れた兵へ左手を伸ばす")
    return [kiku, furimuku("Furimuku", tatsu, "於兎。鬨の声へ振り向く"), odoroku, kagamu]


def uka_koga3(h):
    M = h.mukeru
    tatsu = M(dict(
        hy=-0.05, hpitch=4, cpitch=3, hdpitch=-2,
        ro=0.12, ru=-0.8, rf=0.36, relb=40, relbz=0.3, lo=0.14, lu=-0.86, lf=0.26, lelb=40, lelbz=0.3,
        lgf=-0.1, rgf=0.12, lgp=6, lgy=18, rgy=6,
    ), r=KOBUSHI_MAE, l=TARASU)
    kiku = yurete(tatsu, 2.2, "Kiku", "宇迦。半身で立つ", hy=-0.015, cpitch=2.5)
    odoroku = Clip("Odoroku", 5.2, [
        K(0.0, tatsu, hdyaw=-20), K(0.6, tatsu, hdyaw=-40, hdpitch=-8, cyaw=-14), K(1.7, tatsu, hdyaw=-42, hdpitch=-8, cyaw=-15),
        K(2.3, tatsu, hdyaw=36, hdpitch=-8, cyaw=14, hy=-0.03), K(5.2, tatsu, hdyaw=40, hdpitch=-9, cyaw=15),
    ], fps=20, lag=dict(chest=0.05), tsunagu=True, memo="宇迦。右の旗から左の灯へ見回す")
    kagami = M(P(
        tatsu, hy=-0.6, hpitch=22, cpitch=14, hdpitch=26, ro=0.0, ru=-0.55, rf=0.76, lo=-0.1, lu=-0.66, lf=0.5,
        rgf=0.3, rgo=0.06, rgy=10, **KUDARI,
    ), r=TSUKU_TE, l=TSUKU_TE)
    hashiri = P(tatsu, hy=-0.1, hpitch=14, lgf=0.4, rgf=-0.45, rgp=40, lgp=0)
    kagamu = Clip("Kagamu", 7.2, [
        K(0.0, hashiri), K(0.22, aida(hashiri, kagami, 0.45, 0.4, 0.3), lgf=0.0, lgu=0.12, lgp=30, rgf=0.18), K(0.44, kagami, hy=-0.56, cpitch=8), K(0.6, kagami, hy=-0.62), K(0.85, kagami),
        K(3.0, kagami, hdpitch=28), K(7.2, kagami, hdpitch=33),
    ], fps=20, tsunagu=True, memo="宇迦。駆け寄ってしゃがみ、倒れた兵へ右手を伸ばす")
    return [kiku, furimuku("Furimuku", tatsu, "宇迦。鬨の声へ振り向く", hidari=False), odoroku, kagamu]


# ===== 令 =====
def rei(h):
    M = h.mukeru
    MOTSU = ((-0.1, -0.1, 1), (-1, 0.1, 0))  # 筒を握った左手（指は前、掌は内。筒は立つ）
    # 立っていられず、左の膝（カメラの側）から落ちる。左手に巻物、右手は膝に置く
    yoromeku = M(dict(
        hy=-0.12, hx=0.03, hpitch=10, cpitch=12, hdpitch=16, hdroll=4,
        lo=0.02, lu=-0.72, lf=0.44, lelb=50, lelbz=0.3, ro=0.2, ru=-0.86, rf=0.2, relb=40, relbz=0.4,
        lgf=-0.2, rgf=0.18, lgp=14, lgy=10, rgy=10,
    ), l=MOTSU, r=TARASU)
    hiza = M(P(
        yoromeku, hx=0.0, hy=-0.62, hpitch=8, cpitch=16, hdpitch=18, hdroll=0,
        lo=0.06, lu=-0.62, lf=0.5, ro=0.08, ru=-0.82, rf=0.12, rgf=0.26, rgo=0.08, rgy=12, **KUDARI,
    ), l=MOTSU, r=TSUKU_TE)
    hizamazuku = Clip("Hizamazuku", 5.6, [
        K(0.0, yoromeku), K(0.3, yoromeku, hy=-0.16, hdpitch=20), K(0.56, aida(yoromeku, hiza, 0.5, 0.45, 0.4), lgf=-0.45, lgu=0.05, lgp=46), K(0.74, hiza, hy=-0.6), K(0.84, hiza, hy=-0.655, cpitch=21, hdpitch=26),
        K(1.2, hiza), K(1.8, hiza, cpitch=18), K(2.35, hiza), K(2.6, hiza, hdpitch=0, cpitch=9), K(3.2, hiza, hdpitch=-4, cpitch=8), K(5.6, hiza, hdpitch=-3, cpitch=9),
    ], fps=30, tsunagu=True, memo="令。よろけて左の膝をつき、巻物を握ったまま、鬨の声に顔を上げる")
    # 顔だけを左の後ろ（北の旗）へ向ける。前へ下げた巻物から目が離れる
    miru = P(hiza, hdyaw=92, hdpitch=-8, cyaw=26, cpitch=6)
    kita = Clip("MiruKita", 5.6, [
        K(0.0, hiza, hdpitch=-3, cpitch=9), K(0.3, miru, hdyaw=60, cyaw=14), K(0.6, miru), K(3.0, miru, hdpitch=-9), K(5.6, miru),
    ], fps=20, tsunagu=True, memo="令。膝をついたまま、顔だけを後ろの旗へ向ける。左手の巻物は前に残る")
    mita = yurete(miru, 2.8, "KitaWoMita", "令。後ろの旗を見たまま。巻物へ伸びる手に気づかない（MiruKita の続き）", cpitch=2)
    # 棍棒の音に振り向いて、巻物を両腕で抱え込む
    kakae = M(P(
        hiza, hy=-0.62, hz=-0.12, hpitch=0, cpitch=14, cyaw=-6, hdpitch=4, hdyaw=0,
        lo=-0.42, lu=-0.38, lf=0.42, lelb=55, lelbz=0.0, ro=-0.44, ru=-0.5, rf=0.42, relb=55, relbz=0.0,
    ), l=((-1, 0.15, 0.15), (0, 0, -1)), r=((-1, 0.2, 0.1), (0, 0, -1)))
    kakaeru = Clip("Kakaeru", 6.2, [
        K(0.0, miru), K(0.29, miru), K(0.4, aida(miru, kakae, 0.6, 0.5, 0.3), hdyaw=10), K(0.54, kakae, hz=-0.17, hdpitch=0), K(0.75, kakae, hdpitch=2), K(2.8, kakae, cpitch=15),
        K(5.0, kakae), K(6.2, kakae),
    ], fps=30, tsunagu=True, memo="令。棍棒の音に振り向き、巻物を両腕で胸に抱え込む")
    kakaeta = yurete(kakae, 2.6, "Kakaeta", "令。巻物を両腕で抱え込んだまま（Kakaeru の続き）", cpitch=2)
    # 狐白の消えた所から、腕の中の巻物へ目を落とす
    dakishimeru = Clip("Dakishimeru", 3.2, [
        K(0.0, kakae), K(0.5, kakae, hdpitch=4), K(1.2, kakae, hdpitch=30, cpitch=19), K(3.2, kakae, hdpitch=32, cpitch=20),
    ], fps=20, tsunagu=True, memo="令。腕の中の巻物へ目を落とし、抱え直す")
    return [hizamazuku, kita, mita, kakaeru, kakaeta, dakishimeru]


# ===== アトザ =====
def atoza(h):
    M = h.mukeru
    # 棍棒を体の右へ突き立て、左の拳で胸を打って名乗る
    TSUE = ((0.55, -0.8, 0.25), (0.5, -0.4, 0.7))
    tsue = M(dict(
        hy=-0.1, hpitch=2, cpitch=-4, hdpitch=-2, hyaw=6,
        ro=0.62, ru=-0.42, rf=0.4, relb=70, relbz=0.4, lo=0.2, lu=-0.84, lf=0.2, lelb=40, lelbz=0.4,
        lgo=0.16, rgo=0.18, lgf=0.12, rgf=-0.12, lgy=16, rgy=26,
    ), r=ken(*TSUE), l=KOBUSHI_MAE)
    ageta = P(tsue, hy=-0.02, cpitch=-8, ru=0.0, rf=0.44, hdpitch=-6)
    mune = M(P(tsue, cyaw=-10, cpitch=-8, hdpitch=-4, lo=-0.42, lu=-0.26, lf=0.34, lelb=60), l=((-1, 0.2, 0), (0, 0, -1)))
    nanoru = Clip("Nanoru", 4.6, [
        K(0.0, tsue, hy=-0.2, cpitch=4, hdpitch=4), K(0.12, tsue, hy=-0.22, cpitch=5, hdpitch=2), K(0.5, tsue), K(0.72, tsue, cyaw=8, lo=0.1, lu=-0.3, lf=0.6), K(0.9, mune), K(1.0, mune, cyaw=-12, lf=0.31), K(1.3, mune),
        K(2.4, mune, hdpitch=-2), K(3.0, tsue), K(4.6, tsue),
    ], fps=30, tsunagu=True, memo="アトザ。棍棒を右の地面へ突き立て、左の拳を胸に当てて名乗る")
    # 頭の上から、手と巻物の間へ振り下ろす（0.3 秒で地面）。地面に置いたまま狐白をにらむ
    ue = M(P(tsue, hyaw=0, hy=-0.04, hpitch=-6, cpitch=-14, hdpitch=8, ro=0.1, ru=0.78, rf=0.3, relb=40, relbz=-0.2, lo=0.3, lu=-0.4, lf=0.4, lgf=0.1, rgf=-0.2), r=ken((0.0, 0.7, -0.5), (0.0, 0.9, 0.3)))
    naka = M(P(ue, hy=-0.14, hpitch=10, cpitch=4, ru=0.3, rf=0.86), r=ken((0.0, 0.62, 0.75), (0.0, 0.3, 0.9)))
    tsuita = M(P(
        ue, hy=-0.3, hz=0.12, hpitch=20, cpitch=16, cyaw=12, hdpitch=8, hdyaw=-14, ro=0.0, ru=-0.8, rf=0.3, relb=60, relbz=0.2,
        lo=0.34, lu=-0.6, lf=0.0, lelbz=0.8, lgf=0.46, rgf=-0.36, rgp=16, lgy=4,
    ), r=ken((-0.06, -0.1, 0.99), (-0.2, -0.6, 0.75)))
    niramu = M(P(tsuita, hy=-0.24, hpitch=14, cpitch=10, hdpitch=4, hdyaw=-24), r=ken((-0.06, -0.15, 0.98), (-0.2, -0.6, 0.75)))
    furiorosu = Clip("Furiorosu", 6.2, [
        K(0.0, ue), K(0.1, ue, cpitch=-16), K(0.19, aida(ue, naka, 0.8, 0.8, 0.7)), K(0.24, naka), K(0.3, tsuita), K(0.38, tsuita, hy=-0.34, cpitch=19), K(0.7, tsuita),
        K(1.1, niramu), K(2.0, niramu, hdpitch=8, cpitch=13), K(2.3, niramu), K(3.6, niramu, hdpitch=7, cpitch=12), K(4.4, niramu), K(6.2, niramu),
    ], fps=30, tsunagu=True, memo="アトザ。棍棒を頭の上から手と巻物の間の地面へ落とし、置いたまま狐白をにらむ")
    nirami = yurete(niramu, 2.8, "Niramu", "アトザ。棍棒を地面に置いたまま、狐白をにらむ（Furiorosu の続き）", cpitch=2)
    tsueru = yurete(tsue, 2.8, "Tsueru", "アトザ。突き立てた棍棒を握って立つ（Nanoru の続き）", cpitch=2)
    return [nanoru, tsueru, furiorosu, nirami]


# ===== ハヤテ =====
def hayate(h):
    M = h.mukeru
    # 駆けてきた勢いを片膝で受け、右の拳を地面に着けて頭を下げ、顔を上げる
    hashiri = M(dict(
        hy=-0.14, hpitch=18, cpitch=8, hdpitch=-4, ro=0.2, ru=-0.6, rf=0.5, relb=40, relbz=0.5, lo=0.2, lu=-0.7, lf=-0.3, lelb=40, lelbz=0.8,
        lgf=0.42, rgf=-0.42, rgp=40, lgy=0, rgy=6,
    ), r=KOBUSHI_MAE, l=KOBUSHI_MAE)
    tsuki = M(P(
        hashiri, hy=-0.66, hz=0.0, hpitch=20, cpitch=14, hdpitch=-6, ro=0.1, ru=-0.86, rf=0.42, relbz=0.3, lo=-0.1, lu=-0.6, lf=0.6, lelbz=0.2,
        lgf=0.32, lgo=0.1, lgy=10, rgf=-0.56, rgp=64, rgo=0.02, rgy=8,
    ), r=((-0.1, -1, 0.1), (0, 0, -1)), l=TSUKU_TE)
    tsuku = Clip("Tsuku", 4.0, [
        K(0.0, hashiri), K(0.14, hashiri, hy=-0.24, hz=-0.06, hpitch=6), K(0.3, tsuki, hy=-0.6, hdpitch=20), K(0.4, tsuki, hy=-0.7, hdpitch=30, cpitch=20), K(0.62, tsuki, hdpitch=20),
        K(0.95, tsuki), K(2.4, tsuki, hdpitch=-9, cpitch=11), K(4.0, tsuki, hdpitch=-8, cpitch=11),
    ], fps=30, tsunagu=True, memo="ハヤテ。駆けてきた勢いを片膝で受け、右の拳を地面に着けて、顔を上げる")
    return [tsuku]


# ===== 下忍（どのクランも同じ骨。Ugoki.luau の SHIBAI の Genin<クラン> が同じ表を引く） =====
def genin(h):
    M = h.mukeru
    # 刀を杖にして座り込む
    suwari = M(dict(
        hy=-0.86, hz=-0.1, hpitch=10, cpitch=22, hdpitch=34, hdroll=6,
        ro=0.1, ru=-0.5, rf=0.66, relb=50, relbz=0.2, lo=0.1, lu=-0.7, lf=0.4, lelb=40, lelbz=0.2,
        lgf=0.42, lgo=0.2, lgy=30, rgf=-0.42, rgp=66, rgo=0.06, rgy=14,
    ), r=ken((0.0, -0.9, 0.3), (0.0, -0.4, 0.9)), l=TSUKU_TE)
    suwaru = yurete(suwari, 2.4, "Suwaru", "下忍。刀を杖にして座り込み、肩で息をする", hy=-0.012, cpitch=4, hdpitch=3)
    # 立っているが、左手で右の脇を押さえて前へ折れる
    yorokeru = yurete(M(dict(
        hy=-0.14, hpitch=16, cpitch=22, hdpitch=26, hx=-0.04, hroll=-3,
        lo=-0.5, lu=-0.62, lf=0.36, lelb=60, lelbz=0.0, ro=0.24, ru=-0.9, rf=0.16, relb=35, relbz=0.3,
        lgf=0.16, rgf=-0.16, lgy=10, rgy=26, rgp=8, lgo=0.06, rgo=0.08,
    ), r=ken((0.2, -0.85, 0.5), (0.2, -0.9, 0.1)), l=((-1, 0, 0.1), (0, 0, -1))), 1.8, "Yorokeru", "下忍。左手で脇を押さえ、前へ折れて立つ", hy=-0.02, cpitch=4, hx=0.03, hdpitch=4)
    # うつ伏せに倒れたまま、右手を前へ伸ばす。手は震えて、力なく落ちる
    fuse = M(dict(
        hy=-0.98, hz=-0.2, hpitch=86, cpitch=-2, hyaw=4, hdyaw=84, hdpitch=-22, hdroll=80,
        lo=0.9, lu=0.12, lf=0.24, lelb=60, lelbz=-0.4, ro=0.36, ru=-0.18, rf=0.3, relb=88, relbz=0.0,
        lgf=-1.22, rgf=-1.3, lgp=108, rgp=112, lgo=0.12, rgo=0.1, lgy=14, rgy=10,
    ), l=((1, 0.25, 0.2), (0.2, -1, 0)), r=((-0.5, 0, 0.85), (0, -1, 0)))
    ochita = M(P(fuse, lu=-0.14, cpitch=3, hdpitch=8), l=((1, -0.1, 0.2), (-0.1, -1, 0)))
    te = Clip("TeNobasu", 6.6, [
        K(0.0, fuse, lu=-0.04, lo=0.84), K(0.5, fuse), K(0.75, fuse, lu=0.08), K(1.0, fuse, lu=0.16), K(1.25, fuse, lu=0.1), K(1.5, fuse, lu=0.18, lo=0.94), K(2.6, fuse, lu=0.15, lo=0.94),
        K(2.85, fuse, lu=0.05, hdpitch=-10), K(3.08, ochita), K(3.16, ochita, lu=-0.1), K(3.26, ochita), K(6.6, ochita),
    ], fps=20, tsunagu=True, memo="下忍。うつ伏せに倒れて顔を左へ向けたまま、左手を横へ伸ばし、約 3 秒で力なく落ちて、動かなくなる")
    # 倒れて動かない（手が落ちた後の姿）
    taoreru = Clip("Taoreta", 2.0, [K(0.0, ochita), K(2.0, ochita)], loop=True, fps=1, tsunagu=True, memo="下忍。うつ伏せに倒れて動かない（TeNobasu の終わり）")
    # 鬨の声: 刀を高く突き上げてくり返す
    toki = M(dict(
        hy=-0.06, cpitch=-4, hdpitch=-8, ro=0.3, ru=0.62, rf=0.34, relb=60, relbz=0.1, lo=0.3, lu=-0.8, lf=0.1, lelb=40, lelbz=0.5,
        lgo=0.14, rgo=0.14, lgf=0.1, rgf=-0.08, lgy=14, rgy=20,
    ), r=ken((0.1, 0.98, 0.1), (0.2, 0.8, 0.5)), l=KOBUSHI_MAE)
    tsukiageru = P(toki, hy=-0.01, cpitch=-8, ru=0.9, rf=0.24)
    kakageru = Clip("Kakageru", 1.6, [K(0.0, toki), K(0.35, tsukiageru), K(0.6, tsukiageru), K(1.1, toki, hy=-0.09), K(1.6, toki)], loop=True, fps=15, tsunagu=True, memo="下忍。刀を高く突き上げて鬨の声を上げる")
    return [suwaru, yorokeru, te, taoreru, kakageru]


# ステージごとの芝居のキー。このファイルの道具（aruki・yurete など）を使うので、終わりで読む
import hito_shibai_koga3start as koga3start  # noqa: E402
