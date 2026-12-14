"""踏み込んで振る型の体の運び（伊賀4 の敵将の通常の型。2026-12-14 本人の「硬さがある気がする」の手直し）。

孫市の 1 段目（MagoichiJudai）で確かめた運びを、人物が重さと癖を選んで使う部品にしたもの。人物のファイルは振りかぶり・当たり・
振り抜きの 3 つの姿（腕と手の向き）を渡し、ここが体と足を足す。伊賀2・伊賀3 の人物（確定した型）は使わない。

- 運び: 沈んで勢いを受ける → 振りかぶって後ろへ乗る → 足を上げて踏み込む → 腰・胸・腕の順に回して当てる → 振り抜いて少し
  行き過ぎる → 後ろ足を引き付けて構えへ戻る
- 足: 前後は始めに立っていた地面からの値（Clip の adv）。体が前へ進む間も、着けた足は地面に残る
- つなぎ: 前の段（mae）を渡すと、その最後の姿から始める。tsunagu の段は振り抜いた姿のまま終わり、次の段を待つ（Ugoki.luau の TSUNAGI）
- 秒は当たる時刻 utsu と長さから決める。当たる時刻・長さ・判定は Config.luau の型のまま
"""

import math

from hito import DEFAULTS, GROUPS, K, P, Clip

# 踏み込みで体が画面の上を前へ進む間（当たる時刻から。表の秒。サーバーの踏み込みは当たる時刻までの 0.12 秒で、画面には少し遅れて
# 届く。2026-12-14 の Studio の実測）
SUSUMI = (-0.095, 0.045)
# 後ろ足を体からここまで後ろに残す（脚の長さの比。これより離れる時は、蹴って引き付ける）
USHIRO_MADE = -0.36


def aida(a, b, koshi, mune, ude, yumi=True, **over):
    """姿 a から b への間の姿。腰・胸・ほか（腕と頭）の進み具合を分ける。yumi は手を肩のまわりの弧で動かす（False は真っすぐ）"""
    va, vb = {**DEFAULTS, **a}, {**DEFAULTS, **b}
    w = {c: (koshi if c in GROUPS["hips"] else mune if c in GROUPS["chest"] else ude) for c in DEFAULTS}
    out = {c: va[c] + (vb[c] - va[c]) * w[c] for c in DEFAULTS}
    if yumi:
        for pre in ("r", "l"):
            ck = [pre + c for c in "ouf"]
            nagasa = [math.sqrt(sum(v[c] ** 2 for c in ck)) for v in (va, vb)]
            ima = math.sqrt(sum(out[c] ** 2 for c in ck))
            hosii = nagasa[0] + (nagasa[1] - nagasa[0]) * ude
            if ima > 0.25:
                for c in ck:
                    out[c] *= min(hosii / ima, 1.35)
    return P(out, **over)


def saigo(clip):
    """動き clip の最後の姿（値の表。足の前後は、体が進んだ分を引いた体からの値）。次の段の始めの姿に使う"""
    _, values = max(clip.keys, key=lambda k: k[0])
    out = {**DEFAULTS, **values}
    for c in ("lgf", "rgf"):
        out[c] -= clip.susumi(clip.length)
    return out


def fumikaeru(hajime, saki, made):
    """姿 hajime の足から姿 saki の足へ、made 秒までに片足ずつ踏み替える並び（Clip の ashi）。後ろにある足から動かす"""
    feet = GROUPS["feet"]
    a = {c: {**DEFAULTS, **hajime}[c] for c in feet}
    b = {c: {**DEFAULTS, **saki}[c] for c in feet}
    jun = ("l", "r") if a["lgf"] < a["rgf"] else ("r", "l")
    out = [(0.0, dict(a))]
    ima = dict(a)
    for ban, pre in enumerate(jun):
        tsugi = dict(ima, **{c: b[c] for c in feet if c.startswith(pre)})
        naka = {c: (ima[c] + tsugi[c]) / 2 for c in feet}
        kyori = abs(tsugi[pre + "gf"] - ima[pre + "gf"]) + abs(tsugi[pre + "go"] - ima[pre + "go"])
        naka[pre + "gu"] = min(kyori * 0.35, 0.11)
        out += [(round(made * (0.25 + 0.5 * ban), 3), naka), (round(made * (0.5 + 0.5 * ban), 3), tsugi)]
        ima = tsugi
    return out


def fumikomu(mei, nagasa, utsu, tachi, kaburi, ataru, nuki, ashi, muki=1, susumu=0.0, kuse=None, yumi=True, furi=None, memo="", mae=None, tsunagu=False):
    """踏み込んで振る型の Clip。ashi は踏み込む足（"l" か "r"）、muki は振る向き（1 = 体の右から左）、susumu は踏み込みの距離
    （脚の長さの比。Config の Fumikomi ÷ 脚の長さ）。kuse は人物の癖:
    shizumi 沈む深さの倍率・katamuki 横の傾きの倍率・kaeshi 行き過ぎの倍率・mae 踏み込んだ足の前への距離・
    takasa 足を上げる高さ・nokoshi 振り抜いた後に残す終わりの秒（構えへ戻り始める秒。無ければすぐ戻る）"""
    k = dict(shizumi=1.0, katamuki=1.0, kaeshi=1.0, mae=0.4, takasa=0.13, nokoshi=None)
    k.update(kuse or {})
    y0 = tachi.get("hy", 0.0)
    sz, kt, ks = k["shizumi"], k["katamuki"] * muki, k["kaeshi"]

    # 体を重ねた姿
    shita = P(tachi, hpitch=tachi.get("hpitch", 0.0) + 12, hy=y0 - 0.08 * sz)
    shizumi = P(shita, hy=y0 - 0.15 * sz, hyaw=-18 * muki, cyaw=-16 * muki, hpitch=tachi.get("hpitch", 0.0) + 14)
    ka = P(kaburi, hx=-0.05 * kt, hy=min(kaburi.get("hy", 0.0), y0 - 0.05 * sz), hz=-0.08, hroll=-5 * kt, croll=-9 * kt, hdroll=7 * kt)
    tame = P(ka, hy=ka["hy"] - 0.05 * sz, hz=-0.1, hyaw=ka.get("hyaw", 0.0) - 4 * muki, cyaw=ka.get("cyaw", 0.0) - 7 * muki)
    at = P(ataru, hx=0.06 * kt, hy=min(ataru.get("hy", 0.0), y0 - 0.12 * sz), hroll=4 * kt, croll=8 * kt)
    nu = P(nuki, hx=0.08 * kt, hy=min(nuki.get("hy", 0.0), y0 - 0.17 * sz), croll=10 * kt)
    sg = P(nu, hy=nu["hy"] - 0.02, hyaw=nu.get("hyaw", 0.0) + 4 * muki * ks, cyaw=nu.get("cyaw", 0.0) + 9 * muki * ks)
    for c in "ouf":
        sg["r" + c] = nu["r" + c] + (nu["r" + c] - at["r" + c]) * 0.12 * ks

    # 足（前後は地面からの値）
    ato = "l" if ashi == "r" else "r"
    tatsu = {"l": tachi.get("lgf", 0.0) + 0.1, "r": tachi.get("rgf", 0.0) - 0.1}  # 型の間の足の開き
    hajime = saigo(mae) if mae else None
    s0, o0 = tatsu[ashi], tatsu[ato]
    fumikae = None
    if hajime and k["nokoshi"]:
        # 締めの段は予兆が長いので、振りかぶる間に足を踏み替えてから踏み込む
        fumikae = fumikaeru(hajime, P(ka, **{ashi + "gf": s0, ato + "gf": o0, ashi + "gp": 10, ato + "gp": 14}), round(utsu * 0.56, 3))
    elif hajime:
        # 前の段で後ろに残した足を、そのまま次の踏み込みに使う
        s0, o0 = hajime[ashi + "gf"], hajime[ato + "gf"]
        # 足を大きく開いたままなので、腰は引かずに低く保つ
        ka = P(ka, hy=ka["hy"] - 0.07, hz=0.05)
        tame = P(tame, hy=tame["hy"] - 0.05, hz=0.05)
    s1 = k["mae"] + susumu  # 踏み込んだ足の着く所
    o1 = max(o0, USHIRO_MADE + susumu)  # 後ろ足の残る所
    keru = o1 - o0 > 0.04
    modoru_s, modoru_o = tatsu[ashi] + susumu, tatsu[ato] + susumu

    def kutsu(f, o, su=0.0, ou=0.0, sp=0.0, op=20.0):
        return {ashi + "gf": f, ashi + "gu": su, ashi + "gp": sp, ato + "gf": o, ato + "gu": ou, ato + "gp": op}

    def s(w):
        return s0 + (s1 - s0) * w

    tk = k["takasa"]
    owari = k["nokoshi"] or utsu + 0.15
    naka = owari + (nagasa - owari) * 0.5
    if hajime:
        # 振り抜いた姿から、止まらずに沈みながら次の振りかぶりへ
        hajimari = [
            K(0.0, hajime),
            K(round(utsu * 0.25, 3), aida(hajime, ka, 0.4, 0.25, 0.2, False, hy=min(hajime["hy"], y0 - 0.15 * sz)), **kutsu(s0, o0, sp=hajime[ashi + "gp"] * 0.6, op=14)),
        ]
    else:
        hajimari = [
            K(0.0, shita, **kutsu(s0, o0, op=14)),
            K(round(utsu * 0.22, 3), shizumi, **kutsu(s0, o0, op=14)),
        ]
    keys = hajimari + [
        K(round(utsu * 0.51, 3), ka, **kutsu(s0, o0, sp=10, op=14)),
        K(round(utsu - 0.115, 3), tame, **kutsu(s0, o0, sp=24, op=20)),
        K(round(utsu - 0.065, 3), aida(tame, at, 0.6, 0.42, 0.25, yumi), **kutsu(s(0.48), o0, su=tk, sp=8, op=38)),
        K(round(utsu - 0.03, 3), aida(tame, at, 0.92, 0.8, 0.62, yumi), **kutsu(s(0.85), o0 + (0.04 if keru else 0), su=tk * 0.5, ou=0.03 if keru else 0, sp=4, op=50)),
        K(utsu, at, **kutsu(s1, o0 + (o1 - o0) * 0.48, su=0.01, ou=0.08 if keru else 0, op=52)),
        K(round(utsu + 0.06, 3), aida(at, nu, 0.9, 0.85, 0.85, yumi), **kutsu(s1, o1, op=44)),
        K(round(utsu + 0.08, 3), nu, **kutsu(s1, o1, op=44)),
        K(round(utsu + 0.15, 3), sg, **kutsu(s1, o1, op=42)),
    ]
    if k["nokoshi"]:
        # 決めの姿を残す。止めずに、起きかけてからゆっくり沈む
        keys += [
            K(round(utsu + 0.29, 3), aida(sg, shita, 0.1, 0.12, 0.05, False, hy=nu["hy"] + 0.02), **kutsu(s1, o1, op=40)),
            K(owari, aida(sg, shita, 0.06, 0.08, 0.1, False, hy=nu["hy"] - 0.02), **kutsu(s1, o1, op=42)),
        ]
    if tsunagu:
        # 次の段へつなぐ。止めずに、一度沈んでから次の振りかぶりへ体を巻き戻し始める
        keys += [
            K(round((utsu + 0.15 + nagasa) / 2, 3), aida(sg, shita, 0.08, 0.14, 0.08, False, hy=sg["hy"] - 0.015), **kutsu(s1, o1, op=42)),
            K(nagasa, aida(sg, shita, 0.24, 0.36, 0.24, False, hy=sg["hy"] + 0.035), **kutsu(s1, o1, op=42)),
        ]
    # 戻り。後ろ足を引き付けてから、踏み込んだ足を引く
    keys += [] if tsunagu else [
        K(round((owari + naka) / 2, 3), aida(sg, shita, 0.25, 0.25, 0.25, False), **kutsu(s1, (o1 + modoru_o) / 2, ou=0.07, op=30)),
        K(round(naka, 3), aida(sg, shita, 0.5, 0.5, 0.5, False), **kutsu(s1, modoru_o, op=20)),
        K(round((naka + nagasa) / 2, 3), aida(sg, shita, 0.78, 0.78, 0.78, False), **kutsu((s1 + modoru_s) / 2, modoru_o, su=0.08, sp=8, op=16)),
        K(nagasa, shita, **kutsu(modoru_s, modoru_o, op=14)),
    ]
    return Clip(
        mei, nagasa, keys, utsu=utsu, fps=60, furi=furi, memo=memo,
        lag=dict(hips=-0.02, chest=-0.01, left=0.03, head=0.02),
        adv=(utsu + SUSUMI[0], utsu + SUSUMI[1], susumu) if susumu else None, tsunagu=tsunagu, ashi=fumikae,
    )
