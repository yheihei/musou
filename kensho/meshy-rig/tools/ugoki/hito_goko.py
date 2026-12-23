"""ゴコウ（根の国・両手の小刀・百足の忍。NINJAMCP #040。#585・#591）の動きのキー。hito_clips.py の HITO から呼ばれる。

ノリノリの悪ガキ。待っている間も足先で跳ね、両の刃を左右へ開いて顔と胴を見せる。技は跳ねる・回る・地を這う・笑うで作り、
決めのあとの後隙は「笑って隙を見せる」時間にする（反撃の機会）。

- 刃の向きは切っ先で書く。小刀は拳の向きから親指の側へ 60 度倒れて付く（Buki.luau の boneNigiri・boneHidari の Kogatana。左右は鏡）
  ので、ken（忍者刀の握り。58.6 度）で切っ先から手の向きを決める
- 通常は 1 段で 2 度斬る（判定も 2 回）。右・左 → 回って右・左 → 飛びかかって両刃を交差
- チャージは体を地面すれすれへ倒したまま走り、左右の刃を代わる代わる振る（百足の脚）。体はサーバーが 1 打ごとに前へ運び、相手の手前で
  止めることもあるので、走る間の足は地面に留めず（adv を使わず）、着く時だけ低くする
- 乱舞は、頭上で両の刃を擦り合わせてから地面へ突き立て、体の左右へ刃の列を走らせる。体は中心から動かない
- 秒は Config.luau の Kata 節の Kojin の KariGoko（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import ken
from hito_fumikomi import SUSUMI, aida, saigo

# 脚の長さ（スタッド）。型紙の骨の 54.7 × ImportScale 0.031943
ASHI_STUD = 1.747
# 伸ばした腕の、肩から手首までの長さ（腕の長さの比）
N = 0.97


def e_no_sen(pos, world):
    """棒人形の下見に足す線: 両手の小刀（握りから切っ先まで約 2 スタッド）"""
    from rig import add, mul, norm, qrot

    out = []
    for side, x in (("Right", -1.0), ("Left", 1.0)):
        q = world[f"{side}Hand"]
        oya = qrot(q, OYA[side])
        saki = norm(add(mul(qrot(q, (0.0, 1.0, 0.0)), 0.5), mul(oya, 0.866)))
        moto = add(pos[f"{side}Hand"], mul(qrot(q, (0.0, 1.0, 0.0)), 9.0))
        out.append((moto, add(moto, mul(saki, 58.0)), "#e07818" if side == "Right" else "#18a0b0", 5))
    return out


OYA = {}


def goko(h):
    OYA.update(h.rig.thumb)

    def S(base, r=None, l=None, **over):
        """姿 base の腕を書き直す。r・l は (肩から手首への向き, 長さ, 切っ先の向き)。向きは o 外・u 上・f 前"""
        pose, te = P(base, **over), {}
        for pre, a in (("r", r), ("l", l)):
            if not a:
                continue
            (o, u, f), k, saki = a
            n = (o * o + u * u + f * f) ** 0.5
            pose.update({pre + "o": o / n * k, pre + "u": u / n * k, pre + "f": f / n * k, pre + "elb": 25, pre + "elbz": 0.25})
            te[pre] = ken(saki, (o, u, f))
        return h.mukeru(pose, **te)

    # ----- 構え -----
    # 足を開いて膝をゆるめ、両の刃を左右へ低く開く。刃先は外の上へ。顔と胴の前には何も置かない
    hiraki = ((0.86, -0.42, 0.3), 0.9, (0.72, 0.42, 0.55))
    tachi = S(dict(
        hy=-0.15, hpitch=8, cpitch=-2, hyaw=-8, cyaw=4, hdpitch=-3, hdroll=6,
        lgo=0.14, rgo=0.16, lgf=0.18, rgf=-0.2, lgy=14, rgy=22, lgp=8, rgp=18,
    ), r=hiraki, l=hiraki)
    haneru = dict(hy=-0.07, lgp=16, rgp=28, cpitch=-4)
    kamae = Clip("Kamae", 1.6, [
        K(0.0, tachi),
        K(0.2, tachi, **haneru, ru=tachi["ru"] + 0.05, lu=tachi["lu"] + 0.05),
        K(0.4, tachi, hy=-0.17, hyaw=-4, cyaw=0, hdroll=1),
        K(0.6, tachi, **haneru, hyaw=0, cyaw=-4, hdroll=-3, ru=tachi["ru"] + 0.05, lu=tachi["lu"] + 0.05),
        K(0.8, tachi, hy=-0.16, hyaw=0, cyaw=-4, hdroll=-6),
        K(1.0, tachi, **haneru, hyaw=0, cyaw=-4, hdroll=-5, ru=tachi["ru"] + 0.05, lu=tachi["lu"] + 0.05),
        K(1.2, tachi, hy=-0.17, hyaw=-4, cyaw=0, hdroll=0),
        K(1.4, tachi, **haneru, hdroll=4, ru=tachi["ru"] + 0.05, lu=tachi["lu"] + 0.05),
        K(1.6, tachi),
    ], loop=True, fps=20, memo="ゴコウの構え。足先で小さく跳ねながら、両の小刀を左右へ低く開く。刃は顔と胴の前に来ない")

    sugu = P(tachi, hyaw=0, cyaw=0, hdroll=0, hdpitch=-2)

    def ashi(l, r, lu=0.0, ru=0.0, lp=6.0, rp=14.0, lo=0.14, ro=0.16):
        return dict(lgf=l, rgf=r, lgu=lu, rgu=ru, lgp=lp, rgp=rp, lgo=lo, rgo=ro)

    # ----- 通常 1 段目（GokoKiri。0.75 秒、0.35・0.47 で当たる）右・左の二連 -----
    # 左足を踏み込んで右の刃を右上から左下へ、続けて右足を踏み込んで左の刃を左下から右上へ斬り上げる
    f1 = 2 * 0.8 / ASHI_STUD
    a_shizumi = P(tachi, hy=-0.27, hyaw=-16, cyaw=-12, hpitch=14, hdroll=0)
    a_kaburi = S(
        sugu, r=((0.72, 0.62, -0.34), N, (0.25, 0.75, -0.6)), l=((0.3, -0.12, 0.95), N, (0.25, 0.2, 0.95)),
        hy=-0.2, hz=-0.06, hyaw=-30, cyaw=-34, croll=-8, hpitch=4, cpitch=-2,
    )
    a_migi = S(
        sugu, r=((0.1, 0.0, 1.0), N, (-0.25, -0.05, 0.97)), l=((0.84, -0.42, -0.35), N, (0.75, -0.35, -0.55)),
        hy=-0.28, hz=0.12, hyaw=8, cyaw=24, croll=8, hpitch=12, cpitch=6,
    )
    a_nuku = S(
        sugu, r=((-0.62, -0.52, 0.58), 0.92, (-0.9, -0.38, 0.2)), l=((0.72, -0.36, 0.45), N, (0.85, -0.2, 0.5)),
        hy=-0.3, hz=0.16, hyaw=8, cyaw=26, croll=9, hpitch=12, cpitch=8,
    )
    a_hidari = S(
        sugu, r=((-0.5, -0.66, 0.5), 0.86, (-0.95, -0.25, 0.1)), l=((0.08, 0.08, 1.0), N, (-0.25, 0.15, 0.96)),
        hy=-0.24, hz=0.18, hyaw=-10, cyaw=-22, croll=-7, hpitch=10, cpitch=2,
    )
    a_owari = S(
        sugu, r=((-0.45, -0.7, 0.45), 0.84, (-0.96, -0.2, 0.05)), l=((-0.55, 0.5, 0.66), N, (-0.72, 0.66, 0.15)),
        hy=-0.24, hz=0.2, hyaw=-20, cyaw=-46, croll=-9, hpitch=8, cpitch=-2, hdyaw=8,
    )
    t_l, t_r = tachi["lgf"], tachi["rgf"]
    l1, r1 = f1 * 0.365 + 0.34, f1 + 0.36  # 左足・右足の着く所（始めに立っていた地面から）
    kiri = Clip("GokoKiri", 0.75, [
        K(0.0, tachi),
        K(0.1, a_shizumi, **ashi(t_l, t_r, lp=10, rp=14)),
        K(0.2, a_kaburi, **ashi(t_l, t_r, lp=24, rp=16)),
        K(0.26, a_kaburi, hyaw=-32, cyaw=-40, hy=-0.23, **ashi(t_l + 0.1, t_r, lu=0.12, lp=16, rp=26)),
        K(0.31, aida(a_kaburi, a_migi, 0.7, 0.55, 0.42), **ashi(t_l + (l1 - t_l) * 0.7, t_r + 0.02, lu=0.12, lp=2, rp=38)),
        K(0.35, a_migi, **ashi(l1, t_r + 0.12, lu=0.01, ru=0.08, lp=2, rp=50)),
        K(0.4, a_nuku, **ashi(l1, t_r + (r1 - t_r) * 0.42, ru=0.2, lp=8, rp=34)),
        K(0.44, aida(a_nuku, a_hidari, 0.7, 0.6, 0.55), **ashi(l1, t_r + (r1 - t_r) * 0.8, ru=0.14, lp=22, rp=8)),
        K(0.47, a_hidari, **ashi(l1, r1, ru=0.02, lp=34, rp=2)),
        K(0.53, a_owari, **ashi(l1, r1, lp=42, rp=2)),
        K(0.6, a_owari, hyaw=-24, cyaw=-54, lu=a_owari["lu"] + 0.05, **ashi(l1, r1, lp=42, rp=2)),
        K(0.75, a_owari, hy=-0.3, hyaw=-28, cyaw=-48, hpitch=12, lu=a_owari["lu"] - 0.1, **ashi(l1, r1, lp=40, rp=2)),
    ], utsu=[0.35, 0.47], fps=60, furi=(0.24, 0.6), lag=dict(hips=-0.02, chest=-0.01, head=0.02),
        adv=(0.35 + SUSUMI[0], 0.47 + SUSUMI[1], f1), tsunagu=True,
        memo="ゴコウの通常 1 段目（GokoKiri）。左足を踏み込んで右の刃を右上から左下へ、続けて右足を踏み込んで左の刃を左下から右上へ斬り上げる")

    # ----- 通常 2 段目（GokoKoma。0.8 秒、0.3・0.42 で当たる）独楽 -----
    # 交差した腕のまま右へ巻いて沈み、跳ねて左へひと回りしながら両の刃を開く。右の刃、左の刃の順に相手の前を通る。低く着く
    b_hajime = dict(saigo(kiri), spin=0.0)
    b_maki = S(
        sugu, r=((-0.55, -0.45, 0.6), 0.8, (-0.95, 0.1, 0.2)), l=((-0.5, 0.05, 0.8), 0.84, (-0.9, 0.35, 0.2)),
        hy=-0.36, hz=0.06, hyaw=-34, cyaw=-44, hpitch=16, cpitch=8,
    )

    def b_mawaru(spin, hy, ude, **over):
        # 回る姿。両腕を左右へ伸ばし切り、右を ude だけ上、左を同じだけ下にして、独楽の軸を傾ける
        return S(
            sugu, r=((1.0, ude, 0.12), N, (0.94, ude + 0.1, 0.3)), l=((1.0, -ude, 0.12), N, (0.94, -ude + 0.1, 0.3)),
            spin=spin, hy=hy, hpitch=4, cpitch=-4, hroll=-6, croll=-6, hdroll=0, **over,
        )

    tatamu = dict(lgf=0.12, lgo=0.1, lgu=0.42, lgp=34, rgf=-0.22, rgo=0.16, rgu=0.34, rgp=60)
    b_chakuchi = S(
        sugu, r=((0.8, -0.4, -0.35), N, (0.7, -0.3, -0.6)), l=((0.72, -0.36, 0.45), N, (0.75, -0.1, 0.6)),
        spin=360, hy=-0.42, hyaw=10, cyaw=18, hpitch=18, cpitch=6,
        lgo=0.3, rgo=0.32, lgf=0.26, rgf=-0.24, lgy=24, rgy=34, lgp=2, rgp=24,
    )
    b_owari = S(
        sugu, r=((0.62, -0.42, -0.66), N, (0.5, -0.2, -0.82)), l=((0.62, -0.42, -0.5), N, (0.5, -0.2, -0.8)),
        spin=360, hy=-0.44, hyaw=4, cyaw=4, hpitch=26, cpitch=10,
        lgo=0.26, rgo=0.28, lgf=0.26, rgf=-0.24, lgy=22, rgy=32, lgp=4, rgp=28,
    )
    koma = Clip("GokoKoma", 0.8, [
        K(0.0, b_hajime),
        K(0.1, b_maki, lgf=b_hajime["lgf"], rgf=b_hajime["rgf"], lgp=30, rgp=6),
        K(0.17, b_maki, spin=6, hyaw=-24, cyaw=-40, hy=-0.2, lgf=b_hajime["lgf"], rgf=b_hajime["rgf"], lgp=44, rgp=34),
        K(0.23, aida(b_maki, b_mawaru(0, 0.0, 0.2), 0.7, 0.55, 0.35), spin=30, hy=0.02, lgf=b_hajime["lgf"] + 0.16, lgu=0.2, lgp=50, rgf=b_hajime["rgf"] - 0.12, rgu=0.12, rgp=50),
        K(0.3, b_mawaru(98, 0.2, 0.22), **tatamu),
        K(0.36, b_mawaru(188, 0.24, 0.05), **tatamu),
        K(0.42, b_mawaru(272, 0.18, -0.12), **tatamu),
        K(0.48, b_mawaru(334, 0.0, -0.22), lgo=0.24, rgo=0.24, lgf=0.2, rgf=-0.2, lgu=0.16, rgu=0.16, lgp=20, rgp=36),
        K(0.54, b_chakuchi),
        K(0.61, b_chakuchi, hyaw=14, cyaw=28, hy=-0.45),
        K(0.8, b_owari),
    ], utsu=[0.3, 0.42], fps=60, furi=(0.2, 0.56), lag=dict(chest=0.01, head=-0.02), tsunagu=True,
        memo="ゴコウの通常 2 段目（GokoKoma）。交差した腕のまま右へ巻いて沈み、跳ねて左へひと回りしながら両の刃を開き、足を開いて低く着く")

    # ----- 通常 3 段目（GokoTobi。1.5 秒、0.5 で当たる）飛びかかり -----
    # 両の刃を後ろへ引いて沈み、頭の上まで跳び上がって振りかぶり、飛びかかりながら両の刃を交差させて叩き落とす。刃を払って立ち、
    # 胸を反らして肩を揺らして笑う（後隙）
    f3 = 3.0 / ASHI_STUD
    c_hajime = dict(saigo(koma), spin=0.0)
    ushiro = ((0.5, -0.3, -0.82), N, (0.3, -0.05, -0.95))
    c_shizumi = S(sugu, r=ushiro, l=ushiro, hy=-0.52, hz=-0.02, hpitch=36, cpitch=14, hdpitch=-8, lgo=0.24, rgo=0.26, lgf=0.26, rgf=-0.24, lgy=20, rgy=28, lgp=8, rgp=32)
    kaburu = ((0.42, 0.88, -0.1), N, (-0.5, 0.65, -0.3))
    c_tobu = S(sugu, r=kaburu, l=kaburu, hy=0.72, hz=0.0, hpitch=-6, cpitch=-20, hdpitch=4)
    c_oroshi = S(
        sugu, r=((-0.3, -0.42, 0.86), N, (-0.75, -0.2, 0.6)), l=((-0.3, -0.42, 0.86), N, (-0.75, -0.2, 0.6)),
        hy=-0.36, hz=0.12, hpitch=26, cpitch=22, hdpitch=-4,
    )
    c_sokode = S(
        sugu, r=((-0.42, -0.72, 0.54), 0.94, (-0.85, -0.35, 0.35)), l=((-0.42, -0.72, 0.54), 0.94, (-0.85, -0.35, 0.35)),
        hy=-0.52, hz=0.14, hpitch=34, cpitch=24, hdpitch=-8,
    )
    harau = ((0.88, -0.36, 0.05), N, (0.86, 0.02, -0.2))
    c_harau = S(sugu, r=harau, l=harau, hy=-0.42, hz=0.1, hpitch=16, cpitch=-2, hdpitch=-6)
    ryote = ((0.84, -0.5, 0.05), 0.92, (0.86, 0.3, 0.3))
    c_warau = S(sugu, r=ryote, l=ryote, hy=-0.19, hz=0.0, hpitch=-4, cpitch=-18, hdpitch=-16, hdroll=8)
    chaku = dict(lgo=0.26, rgo=0.28, lgy=18, rgy=30)
    l3, r3 = f3 + 0.36, f3 - 0.3
    m_l, m_r = f3 + t_l, f3 + t_r

    def sora(l, r, u, lp, rp):
        return dict(lgf=l, rgf=r, lgu=u, rgu=u - 0.06, lgp=lp, rgp=rp, lgo=0.2, rgo=0.22, lgy=16, rgy=24)

    def warai(t0, kazu, pose, **asi):
        # 肩と腹を小刻みに揺らす（1 回 0.13 秒）
        out = []
        for i in range(kazu):
            t = t0 + 0.13 * i
            out.append(K(round(t, 3), pose, **asi))
            out.append(K(round(t + 0.065, 3), pose, hy=pose["hy"] - 0.03, cpitch=pose["cpitch"] + 7, hdpitch=pose["hdpitch"] + 5, ru=pose["ru"] + 0.03, lu=pose["lu"] + 0.03, **asi))
        return out

    tobi = Clip("GokoTobi", 1.5, [
        K(0.0, c_hajime),
        K(0.13, c_shizumi, lgf=c_hajime["lgf"], rgf=c_hajime["rgf"]),
        K(0.19, c_shizumi, hy=-0.55, hpitch=38, lgf=c_hajime["lgf"], rgf=c_hajime["rgf"]),
        K(0.26, aida(c_shizumi, c_tobu, 0.62, 0.5, 0.45), hy=0.12, **sora(0.2, -0.26, 0.2, 40, 58)),
        K(0.35, c_tobu, **sora(0.22, -0.2, 0.92, 26, 66)),
        K(0.405, c_tobu, hy=0.7, cpitch=-24, **sora(0.24 + f3 * 0.06, -0.18 + f3 * 0.06, 0.9, 22, 62)),
        K(0.44, aida(c_tobu, c_oroshi, 0.34, 0.36, 0.33), hy=0.44, **sora(0.28 + f3 * 0.24, -0.19 + f3 * 0.24, 0.66, 17, 54)),
        K(0.47, aida(c_tobu, c_oroshi, 0.66, 0.68, 0.68), hy=0.08, **sora(0.32 + f3 * 0.46, -0.23 + f3 * 0.46, 0.36, 11, 46)),
        K(0.5, c_oroshi, **sora(0.34 + f3 * 0.68, -0.26 + f3 * 0.68, 0.12, 6, 40)),
        K(0.545, c_sokode, **chaku, lgf=l3, rgf=r3, lgp=2, rgp=36),
        K(0.62, c_sokode, hy=-0.55, cpitch=27, **chaku, lgf=l3, rgf=r3, lgp=2, rgp=38),
        K(0.71, aida(c_sokode, c_harau, 0.7, 0.6, 0.62), **chaku, lgf=l3, rgf=r3, lgp=2, rgp=34),
        K(0.77, c_harau, **chaku, lgf=l3, rgf=r3, lgp=2, rgp=30),
        K(0.84, aida(c_harau, c_warau, 0.55, 0.5, 0.5, False), **chaku, lgf=l3, rgf=r3, lgp=2, rgp=24),
    ] + warai(0.91, 3, c_warau, **chaku, lgf=l3, rgf=r3, lgp=2, rgp=20) + [
        K(1.3, c_warau, hdroll=2, **chaku, lgf=l3, rgf=r3, lgp=2, rgp=20),
        K(1.37, aida(c_warau, tachi, 0.45, 0.45, 0.45, False), lgf=(l3 + m_l) / 2, rgf=r3, lgu=0.07, rgu=0, lgp=10, rgp=20, lgo=0.2, rgo=0.28),
        K(1.42, aida(c_warau, tachi, 0.75, 0.75, 0.75, False), lgf=m_l, rgf=(r3 + m_r) / 2, lgu=0, rgu=0.06, lgp=8, rgp=20, lgo=0.14, rgo=0.22),
        K(1.5, tachi, lgf=m_l, rgf=m_r),
    ], utsu=0.5, fps=60, furi=(0.4, 0.8), lag=dict(hips=-0.01, head=0.02),
        adv=(0.5 + SUSUMI[0], 0.5 + SUSUMI[1], f3),
        memo="ゴコウの通常 3 段目（GokoTobi）。両の刃を後ろへ引いて沈み、高く跳んで振りかぶり、飛びかかって両の刃を交差させて叩き落とす。刃を左右へ払って立ち、胸を反らし肩を揺らして笑う")

    # ----- チャージ（GokoMukade。2.8 秒、1.1 から 0.12 秒おきに 5 回当たる）百足走り -----
    # ひと跳ねして地面へ伏せ、両の刃を左右の地面へ広げて体を左右へくねらせる（予兆）。伏せたまま走り抜けながら左右の刃を代わる代わる振り、
    # 最後に両の刃を大きく薙ぎ開いて滑り込む。片膝の姿を残し、立って肩で笑う
    hau = ((0.9, -0.42, 0.12), N, (0.82, -0.2, 0.55))
    d_fuse = S(
        sugu, r=hau, l=hau, hy=-0.62, hz=-0.02, hpitch=50, cpitch=16, hdpitch=-6,
        lgo=0.42, rgo=0.44, lgf=0.16, rgf=-0.3, lgy=34, rgy=40, lgp=10, rgp=46,
    )

    def d_kune(w, **over):
        # 伏せたまま体を左右へくねらせる。w は 1 が左、-1 が右
        return P(d_fuse, hx=0.07 * w, hyaw=13 * w, cyaw=-20 * w, hroll=5 * w, croll=-9 * w, hdroll=-7 * w, hdyaw=4 * w,
                 ru=d_fuse["ru"] + 0.1 * max(w, 0), lu=d_fuse["lu"] + 0.1 * max(-w, 0), **over)

    def d_hashiru(w, ashi_u):
        # 走りながら斬る姿。w = 1 は右の刃が前を左へ抜け、左足が前。左の刃は後ろへ引く
        mae = ((-0.2, -0.36, 0.9), N, (-0.62, -0.28, 0.72))
        ato = ((0.82, 0.0, -0.5), N, (0.7, 0.3, -0.62))
        pre, soto = ("lg", "rg") if w > 0 else ("rg", "lg")
        p = S(
            sugu, r=mae if w > 0 else ato, l=ato if w > 0 else mae,
            hy=-0.46, hz=0.04, hyaw=14 * w, cyaw=34 * w, croll=8 * w, hroll=3 * w, hpitch=46, cpitch=14, hdpitch=-8, hdroll=-5 * w,
        )
        p.update({pre + "f": 0.5, pre + "u": ashi_u, pre + "p": 0, pre + "o": 0.16, soto + "f": -0.55, soto + "u": 0.24, soto + "p": 74, soto + "o": 0.16})
        return p

    def d_aida(w):
        # 足の入れ替わる間の姿（後ろの足を引き上げて運び、着いた足で蹴る）
        a, b = d_hashiru(w, 0.05), d_hashiru(-w, 0.05)
        p = aida(a, b, 0.5, 0.45, 0.42)
        mae, ato = ("lg", "rg") if w > 0 else ("rg", "lg")
        p.update({mae + "f": -0.1, mae + "u": 0.05, mae + "p": 34, ato + "f": 0.06, ato + "u": 0.3, ato + "p": 50, "hy": -0.4})
        return p

    d_tame = d_kune(-1, hy=-0.64, hz=-0.12)
    d_tame = P(d_tame, hyaw=-20, cyaw=-34)
    d_susumu = dict(lgo=0.24, rgo=0.3, lgf=0.5, rgf=-0.52, lgy=8, rgy=26, lgp=0, rgp=56)
    d_shime = S(
        sugu, r=((0.3, -0.2, 0.92), N, (0.0, -0.1, 1.0)), l=((0.3, -0.2, 0.92), N, (0.0, -0.1, 1.0)),
        hy=-0.52, hz=0.06, hpitch=40, cpitch=14, hdpitch=-8, **d_susumu,
    )
    tsubasa = ((0.82, 0.12, -0.5), N, (0.72, 0.34, -0.6))
    d_hiraki = S(sugu, r=tsubasa, l=tsubasa, hy=-0.58, hz=0.08, hpitch=34, cpitch=0, hdpitch=-10, **d_susumu)
    muki = dict(lgo=0.24, rgo=0.3, lgf=0.3, rgf=-0.34, lgy=10, rgy=28, lgp=0, rgp=24)
    d_warau = S(sugu, r=ryote, l=ryote, hy=-0.14, hpitch=-2, cpitch=-16, hdpitch=-14, hdroll=-8, **muki)
    mukade = Clip("GokoMukade", 2.8, [
        K(0.0, tachi),
        K(0.1, tachi, hy=-0.28, hpitch=16, ru=tachi["ru"] - 0.1, lu=tachi["lu"] - 0.1),
        K(0.22, tachi, hy=0.2, hpitch=2, ru=tachi["ru"] + 0.4, lu=tachi["lu"] + 0.4, lgu=0.26, rgu=0.26, lgp=40, rgp=50, lgo=0.2, rgo=0.22),
        K(0.36, d_fuse, hy=-0.5),
        K(0.44, d_fuse, hy=-0.66),
        K(0.56, d_kune(1)),
        K(0.68, d_kune(-1)),
        K(0.8, d_kune(1, hy=-0.65)),
        K(0.92, d_tame),
        K(1.0, d_tame, hz=-0.16, hyaw=-24, cyaw=-40, lgu=0.06, rgu=0.06),
        K(1.055, aida(d_tame, d_hashiru(1, 0.05), 0.65, 0.5, 0.45), lgf=0.36, lgu=0.16, lgo=0.24, rgf=-0.46, rgu=0.08, rgp=66, rgo=0.3),
        K(1.1, d_hashiru(1, 0.05)),
        K(1.16, d_aida(1)),
        K(1.22, d_hashiru(-1, 0.05)),
        K(1.28, d_aida(-1)),
        K(1.34, d_hashiru(1, 0.05)),
        K(1.4, d_aida(1)),
        K(1.46, d_hashiru(-1, 0.05)),
        K(1.52, aida(d_hashiru(-1, 0.05), d_shime, 0.55, 0.5, 0.5), lgf=0.2, lgu=0.24, lgp=30, rgf=0.0, rgu=0.08, rgp=40, hy=-0.44),
        K(1.58, d_shime, lgu=0.12, rgu=0.12),
        K(1.67, d_hiraki),
        K(1.72, d_hiraki, hy=-0.6, cpitch=-5, ru=d_hiraki["ru"] + 0.1, lu=d_hiraki["lu"] + 0.1),
        K(1.95, d_hiraki, hy=-0.58, cpitch=-2),
        K(2.05, aida(d_hiraki, d_warau, 0.45, 0.4, 0.4, False), **dict(muki, lgf=0.4, rgf=-0.52, rgp=50, lgu=0.05)),
        K(2.12, aida(d_hiraki, d_warau, 0.8, 0.75, 0.75, False), **dict(muki, rgf=-0.42, rgu=0.07, rgp=40)),
    ] + warai(2.2, 3, d_warau) + [
        K(2.59, d_warau, hdroll=-3),
        K(2.67, aida(d_warau, tachi, 0.45, 0.45, 0.45, False), lgf=0.24, lgu=0.06, rgf=-0.34, rgu=0, rgo=0.3, lgo=0.18),
        K(2.74, aida(d_warau, tachi, 0.8, 0.8, 0.8, False), lgf=t_l, lgu=0, rgf=-0.26, rgu=0.05, rgo=0.22, lgo=0.14),
        K(2.8, tachi),
    ], utsu=[1.1, 1.22, 1.34, 1.46, 1.58], fps=60, furi=(1.02, 1.74), lag=dict(chest=0.01, head=0.01),
        memo="ゴコウのチャージ（GokoMukade）。ひと跳ねして地面へ伏せ、両の刃を左右の地面へ広げて体をくねらせてから、伏せたまま走り抜けて左右の刃を代わる代わる振り、最後に両の刃を大きく薙ぎ開いて滑り込む。立って肩を揺らして笑う")

    # ----- 乱舞（GokoRanbu。5.8 秒、2 秒から 0.3 秒おきに 6 回当たる）千本百足 -----
    # 両腕を開いて笑い、頭の上で両の刃を交差させて擦り合わせ、跳んで足元へ突き立てる（1 回目）。刃を引き抜いて右・左・右へ振って
    # 刃の列を走らせ、跳ねてひと回りし（5 回目）、もう一度突き立てる（締め）。突き立てたまま息をつき、笑って立つ
    e_warau = S(sugu, r=((0.9, 0.1, 0.1), N, (0.8, 0.55, 0.2)), l=((0.9, 0.1, 0.1), N, (0.8, 0.55, 0.2)), hy=-0.1, hpitch=-4, cpitch=-18, hdpitch=-16, hdroll=6, lgo=0.22, rgo=0.24)
    ue = ((-0.02, 0.96, 0.2), 0.86, (-0.62, 0.78, 0.05))
    e_awase = S(sugu, r=ue, l=ue, hy=-0.09, hpitch=-4, cpitch=-14, hdpitch=-10, lgo=0.2, rgo=0.22, lgp=22, rgp=30)
    e_tobu = S(sugu, r=((0.3, 0.92, -0.1), N, (-0.5, 0.65, -0.3)), l=((0.3, 0.92, -0.1), N, (-0.5, 0.65, -0.3)), hy=0.5, hpitch=-6, cpitch=-18, hdpitch=2, lgo=0.24, rgo=0.26, lgu=0.62, rgu=0.58, lgf=0.12, rgf=-0.2, lgp=30, rgp=60)
    sasu = ((0.42, -0.82, 0.42), 0.95, (0.12, -0.8, 0.59))
    fumu = dict(lgo=0.36, rgo=0.38, lgf=0.12, rgf=-0.16, lgy=30, rgy=36, lgp=4, rgp=22)
    e_sasu = S(sugu, r=sasu, l=sasu, hy=-0.6, hz=-0.02, hpitch=44, cpitch=18, hdpitch=-6, **fumu)

    def e_furu(w, takasa):
        # 刃を外へ振って、列をその側へ走らせる。w = 1 は右の刃で右へ、-1 は左の刃で左へ
        soto = ((0.94, takasa, 0.22), N, (0.9, takasa + 0.15, 0.3))
        uchi = ((0.3, -0.62, 0.66), 0.9, (0.0, -0.6, 0.8))
        return S(sugu, r=soto if w > 0 else uchi, l=uchi if w > 0 else soto, hy=-0.4, hx=-0.08 * w, hyaw=-16 * w, cyaw=-34 * w, croll=-10 * w, hpitch=20, cpitch=2, hdpitch=-6, hdyaw=-16 * w, **fumu)

    def e_hiku(w):
        # 次に振る側へ体を巻く間の姿
        soto = ((-0.5, -0.42, 0.72), 0.9, (-0.85, -0.3, 0.42))
        uchi = ((0.7, -0.4, 0.4), 0.94, (0.8, -0.3, 0.45))
        return S(sugu, r=soto if w > 0 else uchi, l=uchi if w > 0 else soto, hy=-0.5, hx=0.04 * w, hyaw=14 * w, cyaw=24 * w, hpitch=30, cpitch=12, hdpitch=-6, **fumu)

    def e_mawaru(spin, hy, ude):
        return P(b_mawaru(spin, hy, ude), **tatamu)

    e_iki = S(sugu, r=((0.5, -0.78, 0.36), 0.95, (0.2, -0.78, 0.59)), l=((0.5, -0.78, 0.36), 0.95, (0.2, -0.78, 0.59)), spin=360, hy=-0.5, hpitch=36, cpitch=22, hdpitch=10, **fumu)
    e_shime = P(e_sasu, spin=360)
    e_tatsu = P(c_warau, spin=360, lgo=0.24, rgo=0.26, lgf=0.12, rgf=-0.16)
    e_owari = P(tachi, spin=360)
    ranbu = Clip("GokoRanbu", 5.8, [
        K(0.0, tachi),
        K(0.14, tachi, hy=-0.26, cpitch=8),
        K(0.3, e_warau, hy=-0.06),
    ] + warai(0.36, 4, e_warau) + [
        K(0.9, e_warau, hdroll=0),
        K(1.0, e_warau, hy=-0.24, cpitch=-4, hdpitch=-6),
        K(1.2, e_awase),
        K(1.32, e_awase, ro=e_awase["ro"] + 0.16, lo=e_awase["lo"] + 0.16, ru=e_awase["ru"] - 0.05, lu=e_awase["lu"] - 0.05),
        K(1.44, e_awase, cpitch=-16),
        K(1.56, e_awase, hy=-0.08, ro=e_awase["ro"] + 0.16, lo=e_awase["lo"] + 0.16, ru=e_awase["ru"] - 0.05, lu=e_awase["lu"] - 0.05),
        K(1.68, e_awase, hy=-0.2, hpitch=8, cpitch=-6, lgp=8, rgp=14),
        K(1.83, e_tobu),
        K(1.88, e_tobu, hy=0.48, cpitch=-22),
        K(1.94, aida(e_tobu, e_sasu, 0.5, 0.5, 0.5), hy=0.04, lgu=0.24, rgu=0.22),
        K(2.0, e_sasu),
        K(2.06, e_sasu, hy=-0.64, cpitch=22),
        K(2.19, e_hiku(1)),
        K(2.3, e_furu(1, 0.12)),
        K(2.37, e_furu(1, 0.24), cyaw=-44),
        K(2.49, e_hiku(-1)),
        K(2.6, e_furu(-1, 0.12)),
        K(2.67, e_furu(-1, 0.24), cyaw=44),
        K(2.79, e_hiku(1)),
        K(2.9, e_furu(1, 0.12)),
        K(2.96, e_furu(1, 0.2), cyaw=-44),
        K(3.05, aida(e_furu(1, 0.1), e_mawaru(0, 0.0, 0.1), 0.6, 0.5, 0.5), spin=14, hy=-0.12, lgu=0.1, rgu=0.1, lgp=40, rgp=50),
        K(3.13, e_mawaru(110, 0.2, 0.18)),
        K(3.2, e_mawaru(210, 0.26, 0.0)),
        K(3.28, e_mawaru(320, 0.34, -0.1)),
        K(3.35, e_tobu, spin=360, hy=0.53),
        K(3.385, e_tobu, spin=360, hy=0.5, cpitch=-22),
        K(3.44, aida(P(e_tobu, spin=360), e_shime, 0.5, 0.5, 0.5), hy=0.04, lgu=0.24, rgu=0.22),
        K(3.5, e_shime),
        K(3.57, e_shime, hy=-0.65, cpitch=24),
        K(3.9, e_shime, hy=-0.6, cpitch=20),
        K(4.15, e_iki),
        K(4.4, e_iki, hy=-0.46, cpitch=14, hdpitch=4),
        K(4.65, e_iki, hy=-0.5, cpitch=22),
        K(4.85, aida(e_iki, e_tatsu, 0.55, 0.5, 0.45, False), lgp=4, rgp=20),
    ] + warai(5.0, 3, e_tatsu) + [
        K(5.42, e_tatsu, hdroll=2),
        K(5.54, aida(e_tatsu, e_owari, 0.4, 0.4, 0.4, False), lgu=0.05, lgf=0.16, rgf=-0.16),
        K(5.66, aida(e_tatsu, e_owari, 0.75, 0.75, 0.75, False), lgu=0, lgf=t_l, rgu=0.05, rgf=-0.19),
        K(5.8, e_owari),
    ], utsu=[2.0, 2.3, 2.6, 2.9, 3.2, 3.5], fps=30, furi=(1.8, 3.62), lag=dict(chest=0.01, head=0.02),
        memo="ゴコウの乱舞（GokoRanbu）。両腕を開いて笑い、頭の上で両の刃を擦り合わせ、跳んで足元へ突き立てる。刃を右・左・右へ振って刃の列を走らせ、跳ねてひと回りし、もう一度突き立てる。息をついてから笑って立つ")

    # 単発の攻撃（Kogeki。0.9 秒、0.3 で当たる。型を出さない設定の時だけ）
    kogeki = Clip("Kogeki", 0.9, [
        K(0.0, tachi),
        K(0.17, a_kaburi, **{c: tachi[c] for c in ("lgf", "rgf", "lgp", "rgp", "lgo", "rgo")}),
        K(0.3, a_migi, lgf=0.4, rgf=-0.24, rgp=40),
        K(0.38, a_nuku, lgf=0.4, rgf=-0.24, rgp=40),
        K(0.6, a_nuku, hy=-0.26, lgf=0.4, rgf=-0.24, rgp=36),
        K(0.9, tachi),
    ], utsu=0.3, fps=30, furi=(0.17, 0.44), memo="ゴコウの攻撃。踏み込んで右の刃を右上から左下へ斬る")
    return [kogeki, kiri, koma, tobi, mukade, ranbu, kamae]
