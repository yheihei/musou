"""アトザ（風魔・棍棒・伊賀1 の首領。NINJAMCP #013）のチャージ 2 本の動きのキー（#572）。hito_clips.py の IGA1 が読む。

通常 3 段・逢魔刻・構え（待機）は公開したクリップのまま。ここはチャージの地割り（AtozaJiwari）と衝撃（AtozaShogeki）だけを書く。
本人の言葉は「大きな金槌みたいなので豪快に殴ってくる感じ」（2026-11-29）。とげ付きの長い棍棒（握りから先まで 4.82 スタッド）を
両手で担ぎ上げ、体重ごと地面へ落とす。

- 右手が棍棒の手（Buki.luau の boneNigiri の Club。先を指の向きから親指の側へ 58 度倒す握りで、ken の 58.6 度とほぼ同じ。
  先の向きを ken の切っ先の向きで書く）
- 両手で握る時は、左手を右手の柄の頭の側へ並べる（ryote。握りの後ろは 0.3 スタッドで輪なので、元の側には握れない）。
  アトザは肩幅が広く腕が短い（肩の半分の幅が腕の長さの 0.53、腕は 1.19 スタッド）ので、手首は体の前の点（スタッド）で書いて
  腕の値を解く（oku）
- 始めと終わりの姿は待機の姿（Config.luau の Taiki 節の Poses.Atoza。足を開いて膝を少し曲げ、棍棒を右手で低く前へ下げる）
- 秒は Config.luau の Kata 節の Kojin の Atoza の書いた秒（攻撃の速さで割る前。Ugoki.BAI）。動きの長さ・当たる時刻は親の指定
- 踏み込み（Fumikomi）の無いその場の型。足は ashi のキーで上げてから運び、着けた足は動かさない
"""

import hakaru
from hito import DEFAULTS, GROUPS, K, P, Clip
from hito_clips import ken
from hito_fumikomi import aida
from hito_kanabo import tsujo

# 両手で握る時の、右手首から左手首までの柄の上の間（スタッド）
NIGIRI_AIDA = 0.2
FEET = GROUPS["feet"]


def atoza(h):
    M = h.mukeru
    stud = hakaru.stud_of("Atoza")
    hx0, hz0 = h.rig.rest_pos["Hips"][0], h.rig.rest_pos["Hips"][2]

    def ten(yoko, takasa, mae):
        # 体の前の点（スタッド。yoko は右、takasa は地面から、mae は腰の真下から前）を GLB の点へ
        return (hx0 - yoko * stud, takasa * stud, hz0 + mae * stud)

    def oku(pose, r_ten, l_ten):
        # 姿 pose の両の手首を世界の点に置いた値の表（コンガの j_oku と同じ解き方）。届かなければ止める
        c = {**DEFAULTS, **pose}
        for _ in range(10):
            pos = h.pose(c)[1]
            for pre, side, sign, saki in (("r", "Right", -1.0, r_ten), ("l", "Left", 1.0, l_ten)):
                ima = pos[side + "Hand"]
                c[pre + "o"] += sign * (saki[0] - ima[0]) / h.arm[side]
                c[pre + "u"] += (saki[1] - ima[1]) / h.arm[side]
                c[pre + "f"] += (saki[2] - ima[2]) / h.arm[side]
        pos = h.pose(c)[1]
        zure = max(abs(a - b) for side, saki in (("Right", r_ten), ("Left", l_ten)) for a, b in zip(pos[side + "Hand"], saki))
        if zure > 0.02 * h.arm["Right"]:
            kata = [tuple(round(v, 2) for v in ((hx0 - p[0]) / stud, p[1] / stud, (p[2] - hz0) / stud)) for p in (pos["RightArm"], pos["LeftArm"])]
            raise ValueError(f"oku: 手が届かない（ずれ {zure / stud:.2f} スタッド。肩 右 {kata[0]}・左 {kata[1]}、腕 {h.arm['Right'] / stud:.2f}）")
        return P(pose, **{pre + k: round(c[pre + k], 4) for pre in "rl" for k in "ouf"})

    def kata_naka(pose):
        # 姿 pose の両肩の真ん中（スタッド。ten と同じ軸）
        pos = h.pose({**DEFAULTS, **pose})[1]
        r, l = pos["RightArm"], pos["LeftArm"]
        return ((hx0 - (r[0] + l[0]) / 2) / stud, (r[1] + l[1]) / 2 / stud, ((r[2] + l[2]) / 2 - hz0) / stud)

    def te_of(pose):
        # 姿 pose の右手首の所（スタッド。ten と同じ軸）
        p = h.pose({**DEFAULTS, **pose})[1]["RightHand"]
        return ((hx0 - p[0]) / stud, p[1] / stud, (p[2] - hz0) / stud)

    def ryote(pose, te, saki, ude_muki, relb=40.0, lelb=None, relbz=0.2, zettai=False):
        # 右手首を、両肩の真ん中から te（スタッド。右・上・前）の所に置き、棍棒の先を saki（右手の o 外・u 上・f 前）へ向けて、
        # 両手で柄を握った姿。zettai なら te は ten と同じ軸の点。左手首は右手首から柄の頭の側へ NIGIRI_AIDA。
        # 指は右手と同じ向き、掌は逆
        n = sum(x * x for x in saki) ** 0.5
        s = tuple(x / n for x in saki)
        base = P(pose, relb=relb, relbz=relbz, lelb=relb if lelb is None else lelb, lelbz=relbz)
        if not zettai:
            te = tuple(a + b for a, b in zip(kata_naka(base), te))
        hidari = tuple(a + NIGIRI_AIDA * b for a, b in zip(te, s))
        r = ken(s, ude_muki)
        (yo, yu, yf), (ho, hu, hf) = r
        return M(oku(base, ten(*te), ten(*hidari)), r=r, l=((-yo, yu, yf), (ho, -hu, -hf)))

    def ashi(t, l=(0.0, 0.12), r=(0.0, -0.1), lu=0.0, ru_=0.0, lp=0.0, rp=0.0, ly=18.0, ry=22.0):
        # 足のキー（Clip の ashi。体のキーとは別の秒で書く）。l・r は (外, 前)
        return (t, dict(lgo=l[0], lgf=l[1], lgu=lu, lgp=lp, lgy=ly, rgo=r[0], rgf=r[1], rgu=ru_, rgp=rp, rgy=ry))

    # 立ち（待機の姿 Taiki.Poses.Atoza）: 足を開いて膝を少し曲げ、棍棒を右手で低く前へ下げる。左手は体の前へ下げる
    tachi = M(dict(
        hy=-0.08, hpitch=5, cpitch=-1,
        ro=0.25, ru=-0.9, rf=0.3, relb=25, relbz=0.3,
        lo=0.15, lu=-0.9, lf=0.4, lelb=30, lelbz=0.3,
    ), r=ken((0.42, -0.22, 0.88), (0.25, -0.9, 0.3)))

    # ----- チャージ（AtozaJiwari。3.028 秒、1.728 で当たる。周りの円 半径 14）地割り -----
    # 沈んで左手を柄へ添え、棍棒を体の前から頭の上へゆっくり担ぎ上げる。背を反らせて踵を上げ、左膝を高く引き上げて片脚で
    # 止まり、棍棒の重さに小さく震える。1.6 から腰 → 胸 → 腕の順に落とし、左足を踏み鳴らすと同時に目の前の地面へ叩きつける。
    # 衝撃で体がさらに深く沈み（棍棒の頭は地面に着けたまま）、後隙の間は沈んだまま息をつき、顔を上げて起き上がる
    j_shizumu = ryote(P(tachi, hy=-0.17, hpitch=13, cpitch=9, hdpitch=6), (0.0, -0.55, 0.45), (0.1, -0.3, 0.95), (-0.2, -0.8, 0.5), relb=30)
    j_mae = ryote(P(tachi, hy=-0.1, hz=-0.02, hpitch=2, cpitch=-4, hdpitch=-4), (0.0, -0.2, 0.6), (0.05, 0.95, 0.3), (-0.2, 0.3, 0.93), relb=40)
    j_ue = ryote(P(tachi, hy=0.0, hz=-0.04, hpitch=-5, cpitch=-14, hdpitch=-12), (0.0, 0.75, 0.1), (0.0, 0.77, -0.64), (-0.1, 0.9, 0.3), relb=20, relbz=-0.3)
    noru = dict(hx=-0.15, hroll=7.0, croll=-4.0)  # 右脚に乗る（腰の左が上がり、胸は右へ傾いて釣り合う）
    j_kata = ryote(P(tachi, hy=0.02, hz=-0.06, hpitch=-7, cpitch=-18, hdpitch=-14, **noru), (0.0, 0.7, 0.0), (0.0, 0.45, -0.89), (-0.1, 1.0, 0.05), relb=20, relbz=-0.3)
    j_tame = P(j_kata, cpitch=-21, hpitch=-8, hdpitch=-16)
    # 落ちる途中: 腰はもう折れて沈み、棍棒は頭の上の前
    j_furi = ryote(P(tachi, hx=-0.04, hy=-0.2, hz=0.03, hpitch=18, cpitch=6, hdpitch=-4), (0.0, 0.4, 0.5), (0.0, 0.9, -0.4), (-0.1, 0.6, 0.8), relb=20, relbz=-0.3)
    # 叩きつけた姿（当たり）: 深く沈んで胸を前へ倒し、棍棒の頭を目の前の地面へ
    ataru_te, ataru_saki = (0.0, -0.6, 0.42), (0.0, -0.2, 0.98)
    j_ataru = ryote(P(tachi, hy=-0.42, hz=0.06, hpitch=30, cpitch=24, hdpitch=10), ataru_te, ataru_saki, (-0.2, -0.6, 0.75), relb=25)

    j_ataru_te = te_of(j_ataru)

    def j_tsuku(**over):
        # 当たった後の姿。手首は当たりの所に置いたまま（棍棒の頭は地面）、体だけ動かす
        return ryote(P(j_ataru, **over), j_ataru_te, (0.0, -0.15, 0.99), (-0.2, -0.6, 0.75), relb=over.get("relb", 25), zettai=True)

    j_keys = [
        K(0.0, tachi),
        K(0.18, aida(tachi, j_shizumu, 1.0, 0.9, 0.8)),
        K(0.3, j_shizumu),
        # 体の前から担ぎ上げる。腰が先に起き、腕が遅れる
        K(0.52, aida(j_shizumu, j_mae, 0.8, 0.6, 0.5)),
        K(0.7, j_mae),
        K(0.88, aida(j_mae, j_ue, 0.9, 0.75, 0.6)),
        K(1.0, j_ue),
        # 右脚に乗って左膝を引き上げ、反りを深める
        K(1.1, aida(j_ue, j_kata, 0.8, 0.6, 0.5)),
        K(1.2, j_kata),
    ]
    # 1.26 から 1.56 まで、棍棒の重さに小さく震えながらもう一段反る
    for i, t in enumerate((1.26, 1.32, 1.38, 1.44, 1.5, 1.56)):
        d = (0.008 + 0.003 * i) * (1 if i % 2 == 0 else -1)
        j_keys.append(K(t, j_tame, cpitch=-19 - 0.5 * i, ru=j_tame["ru"] + d, lu=j_tame["lu"] + d))
    j_keys += [
        # 腰が先、胸、腕の順に落とす
        K(1.61, aida(j_tame, j_furi, 0.4, 0.15, 0.05)),
        K(1.65, aida(j_tame, j_furi, 0.85, 0.55, 0.35)),
        K(1.685, aida(j_furi, j_ataru, 0.45, 0.25, 0.15)),
        K(1.71, aida(j_furi, j_ataru, 0.85, 0.7, 0.6)),
        K(1.728, j_ataru),
        # 衝撃で胸と肩がさらに沈む（棍棒の頭は地面のまま）
        K(1.78, j_tsuku(hy=-0.5, hpitch=35, cpitch=30, hdpitch=14, relb=35)),
        K(1.86, j_tsuku(hy=-0.48, hpitch=34, cpitch=28, hdpitch=8, relb=32)),
        # 沈んだまま息をつき（後隙の反撃の機会）、顔を上げて棍棒を引き起こしながら立つ
        K(2.1, j_tsuku(hy=-0.47, hpitch=33, cpitch=27, hdpitch=4, relb=31)),
        K(2.35, j_tsuku(hy=-0.45, hpitch=32, cpitch=26, hdpitch=-2, relb=30)),
        K(2.55, aida(j_ataru, tachi, 0.35, 0.3, 0.25)),
        K(2.78, aida(j_ataru, tachi, 0.8, 0.75, 0.7)),
        K(3.028, tachi),
    ]
    l0, r0 = (0.0, 0.12), (0.0, -0.1)
    jiwari = Clip("AtozaJiwari", 3.028, j_keys, utsu=1.728, fps=60, lag=dict(head=0.02), furi=(1.58, 1.76), ashi=[
        ashi(0.0),
        ashi(0.3, rp=4, lp=4),
        # 担ぎ上げながら踵を上げる
        ashi(0.85, lp=12, rp=10),
        ashi(1.0, lp=18, rp=8),
        # 左膝を引き上げる
        ashi(1.08, l=(0.01, 0.13), lu=0.1, lp=24, rp=4),
        ashi(1.14, l=(0.02, 0.16), lu=0.3, lp=16),
        ashi(1.22, l=(0.02, 0.17), lu=0.36, lp=10),
        ashi(1.56, l=(0.02, 0.17), lu=0.37, lp=10),
        # 踏み鳴らす
        ashi(1.64, l=(0.01, 0.15), lu=0.25, lp=6),
        ashi(1.7, l=l0, lu=0.03),
        ashi(1.712, l=l0, ly=20),
        ashi(1.728, l=l0, ly=20, rp=6),
        ashi(1.9, l=l0, ly=20, rp=4),
        ashi(2.45, l=l0, ly=20, rp=4),
        ashi(2.8, l=l0, r=r0),
        ashi(3.028, l=l0, r=r0),
    ], memo="アトザのチャージ（AtozaJiwari）。地割り。左手を添えて棍棒を体の前から頭の上へ担ぎ上げ、背を反らせて左膝を引き上げて止まる。腰から落として左足を踏み鳴らし、目の前の地面へ叩きつけて深く沈む")

    # ----- チャージ（AtozaShogeki。2.64 秒、1.44 で当たる。前の箱 24×6）衝撃 -----
    # 右脚へ乗って体を右へひねり、棍棒を両手で右の肩の上の後ろへ振りかぶって溜める（左肩を相手へ向け、棍棒の重さに震える）。
    # 1.26 に左足を上げて前へ大きく踏み出し、腰 → 胸 → 腕の順に戻して前の地面へまっすぐ打ち下ろす。打った棍棒を地面に
    # 着けたまま前へ押し出し、体も前へ倒れ込んで走る衝撃を見送る。棍棒を引き上げ、左足を戻して立つ
    s_shizumu = ryote(P(tachi, hy=-0.15, hz=-0.04, hyaw=-14, cyaw=-18, hpitch=10, cpitch=6, hdpitch=4, hdyaw=6), (0.2, -0.5, 0.4), (0.35, -0.3, 0.89), (0.0, -0.8, 0.6), relb=30)
    hineri = dict(hx=-0.06, hyaw=-30, cyaw=-42, hdyaw=26, hroll=-3, croll=4)  # 右へひねって右脚に乗り、顔は相手へ残す
    s_kaburi = ryote(P(tachi, hy=-0.06, hz=-0.06, hpitch=-3, cpitch=-8, hdpitch=-6, **hineri), (0.4, 0.45, -0.05), (0.35, 0.6, -0.72), (0.1, 0.95, 0.1), relb=40, relbz=-0.2)
    s_tame = ryote(P(tachi, hy=-0.12, hz=-0.09, hpitch=-6, cpitch=-14, hdpitch=-8, **dict(hineri, hyaw=-36, cyaw=-52, hdyaw=32)), (0.42, 0.4, -0.12), (0.3, 0.42, -0.86), (0.1, 1.0, 0.0), relb=40, relbz=-0.2)
    # 打ち下ろす途中: 腰はもう前へ戻って踏み込み、棍棒は頭の上
    s_furi = ryote(P(tachi, hy=-0.34, hz=0.17, hyaw=0, cyaw=-12, hpitch=26, cpitch=6, hdpitch=-4), (0.15, 0.42, 0.45), (0.15, 0.9, -0.4), (0.0, 0.6, 0.8), relb=20, relbz=-0.3)
    # 打ち下ろした姿（当たり）: 踏み出した左足に乗り、棍棒の頭を前の地面へ
    s_ataru = ryote(P(tachi, hy=-0.47, hz=0.2, hyaw=2, cyaw=4, hpitch=33, cpitch=27, hdpitch=4), (0.0, -0.6, 0.42), (0.0, -0.2, 0.98), (-0.2, -0.6, 0.75), relb=25)
    s_te = te_of(s_ataru)

    def s_oshi(mae, saki, sage=0.0, **over):
        # 当たった後: 棍棒を地面に着けたまま前へ mae スタッド押し出し（手は sage スタッド下げる）、体も前へ倒れ込む
        return ryote(P(s_ataru, **over), (s_te[0], s_te[1] - sage, s_te[2] + mae), saki, (-0.2, -0.6, 0.75), relb=over.get("relb", 25), zettai=True)

    s_oshi_1 = s_oshi(0.1, (0.0, -0.17, 0.99), hy=-0.5, hz=0.28, hpitch=36, cpitch=31, hdpitch=-6, relb=32)
    # 押し出した後の姿は手首を 1.52 の角度のまま（解き直すと手首が返って棍棒が回る）
    s_tekubi = {k: s_oshi_1[k] for k in ("rtw", "rwf", "rws", "ltw", "lwf", "lws")}

    s_keys = [
        K(0.0, tachi),
        K(0.14, aida(tachi, s_shizumu, 0.9, 0.7, 0.6)),
        K(0.26, s_shizumu),
        # 腰からひねって振りかぶる。棍棒は体の右を回って肩の上の後ろへ
        K(0.46, aida(s_shizumu, s_kaburi, 0.8, 0.55, 0.4)),
        K(0.66, aida(s_shizumu, s_kaburi, 1.0, 0.9, 0.8)),
        K(0.8, s_kaburi),
        K(1.0, s_tame),
    ]
    # 1.06 から 1.22 まで、棍棒を小さく震わせて溜める
    for i, t in enumerate((1.06, 1.12, 1.18, 1.22)):
        d = (0.015 + 0.005 * i) * (1 if i % 2 == 0 else -1)
        s_keys.append(K(t, s_tame, ru=s_tame["ru"] + d, lu=s_tame["lu"] + d, cyaw=s_tame["cyaw"] - 0.8 * (i + 1)))
    s_keys += [
        # 左足を踏み出しながら、腰が先、胸、腕の順に戻して打ち下ろす
        K(1.29, aida(s_tame, s_furi, 0.5, 0.2, 0.08)),
        K(1.35, aida(s_tame, s_furi, 1.0, 0.65, 0.45)),
        K(1.395, aida(s_furi, s_ataru, 0.7, 0.3, 0.15)),
        K(1.42, aida(s_furi, s_ataru, 0.95, 0.75, 0.6)),
        K(1.44, s_ataru),
        # 棍棒を前へ押し出し、体も前へ倒れ込んで衝撃を見送る（顔は前の遠くへ）
        K(1.52, s_oshi_1),
        K(1.7, P(s_oshi(0.32, (0.0, -0.15, 0.99), sage=0.11, hy=-0.48, hz=0.36, hpitch=40, cpitch=36, hdpitch=-16, relb=40), **s_tekubi)),
        K(1.95, P(s_oshi(0.34, (0.0, -0.15, 0.99), sage=0.11, hy=-0.47, hz=0.37, hpitch=40, cpitch=35, hdpitch=-18, relb=40), **s_tekubi)),
        # 棍棒を引き上げて起き、左足を戻して立つ
        K(2.12, aida(s_ataru, tachi, 0.3, 0.3, 0.35, hz=0.18)),
        K(2.3, aida(s_ataru, tachi, 0.65, 0.65, 0.7)),
        K(2.46, aida(s_ataru, tachi, 0.9, 0.9, 0.92)),
        K(2.64, tachi),
    ]
    l_fumu = (0.03, 0.6)  # 踏み出した左足（外, 前）
    shogeki = Clip("AtozaShogeki", 2.64, s_keys, utsu=1.44, fps=60, lag=dict(head=0.02), furi=(1.28, 1.47), ashi=[
        ashi(0.0),
        ashi(0.26, rp=4),
        # 右脚に乗り、左の踵を上げてつま先を内へ
        ashi(0.66, lp=14, ly=10),
        ashi(1.0, lp=22, ly=6),
        ashi(1.22, lp=24, ly=6),
        # 左足を上げて前へ大きく踏み出す（右の踵は蹴って上がる）
        ashi(1.27, l=(0.01, 0.15), lu=0.12, lp=18, ly=8, rp=6),
        ashi(1.33, l=(0.02, 0.36), lu=0.2, lp=8, ly=12, rp=16),
        ashi(1.39, l=(0.03, 0.54), lu=0.08, ly=14, rp=24),
        ashi(1.42, l=l_fumu, ly=14, rp=28),
        ashi(1.44, l=l_fumu, ly=14, rp=30),
        ashi(2.0, l=l_fumu, ly=14, rp=26),
        # 左足を上げて戻す
        ashi(2.14, l=l_fumu, lu=0.03, lp=16, ly=14, rp=14),
        ashi(2.24, l=(0.02, 0.4), lu=0.14, lp=10, ly=16, rp=6),
        ashi(2.34, l=(0.01, 0.2), lu=0.08, lp=4, ly=18),
        ashi(2.4, l=(0.0, 0.12)),
        ashi(2.64),
    ], memo="アトザのチャージ（AtozaShogeki）。衝撃。右へひねって棍棒を両手で右の肩の上の後ろへ振りかぶって溜め、左足を大きく踏み出して前の地面へまっすぐ打ち下ろす。棍棒を地面に着けたまま前へ押し出し、倒れ込んで走る衝撃を見送る")

    return [*tsujo(h, "Atoza"), jiwari, shogeki]
