"""着けた足を地面に残すように、足の運びを組み直す共通の部品（2026-12-29 本人の「スライドスムースを適用しつつ、全キャラ直して」）。

キーに書いた足の置き場所（決めの姿）はそのままに、置き場所から置き場所への移り方だけを作り直す。キーどうしの間で足が地面を
こすって動いていた所を、上げて運ぶ一歩に替える。体が前へ進む型（Config の Fumikomi）は、進んだ分を足して地面からの置き場所で見る。

- 置き場所: キーの時刻の足を順に見て、YOSERU より近い置き場所はまとめる（細かい置き直しで足踏みをしない）。当たる時刻の置き場所は動かさない
- 踏み込み: 踏み込む足は当たる KAKARU 秒前に上げ、当たる時刻に着く。後ろに残る足は、当たるまでつま先を地面に残して踵だけ上げ、当たってから蹴って引き付ける
- 両足が同じ間に動く所は、片足ずつに分ける。間が短ければ、止まっている間から早めに運び始める（もともと両足が浮く跳びは分けない）
- 足の向き（gy）と踵の上げ（gp）は、書いた値を運びの秒に合わせて使う
"""

import math

from hito import DEFAULTS, GROUPS, Curve
from hito_fumikomi import SUSUMI
from rig import dot, length, norm, sub

# これより近い置き場所は同じ所と見る（脚の長さの比。約 0.12 スタッド）
YOSERU = 0.055
# これより高く書いた足は、もともと上げている
UKI = 0.02
KAKARU = 0.115
# 後ろに残る足を引き付ける間（当たる時刻から）
HIKU = (0.02, 0.13)
# 後ろに残る足のつま先が、体より後ろへ残ってよい長さ（脚の長さの比）と、その間に上げる踵（度）
NOKORU, KAKATO = 0.8, 34.0
# 一歩でまたげない、1 回の当たりで進む長さ（脚の長さの比）
TOBI_KYORI = 2.2
# 脚が届かないと見る長さ（リグの長さ）と、腰を寄せる・下げる上限（脚の長さの比）
TARINAI, YOSE, SAGE = 0.2, 0.16, 0.2
# 伸び切ると見る脚の伸び（脚の長さとの比）と、そこで直す膝の速さの変わり方（度/コマ）
NOBI, HIZA_HANE = 0.965, 18.0
# 一歩の形（秒の割合, 進んだ割合, 高さの割合）。先に上げてから運び、運び終えてから下ろす
AYUMI = ((0.0, 0.0, 0.0), (0.16, 0.02, 0.6), (0.48, 0.5, 1.0), (0.8, 0.96, 0.62), (0.9, 0.995, 0.25), (1.0, 1.0, 0.0))
_susumi_wari, _takasa_wari = Curve([(w, s) for w, s, _ in AYUMI]), Curve([(w, h) for w, _, h in AYUMI])
# 踏み込みで、足が体（立ちの足の所）より前へ出る長さと、後ろへ残る長さの上限（脚の長さの比）
SAKI, ATO = 0.82, 0.66
# 当たる直前の、途中の姿と見る秒
TOCHU = 0.15
# 前の段から続けてすぐ当たる段（この秒より早い）
SUGU = 0.48
# 一歩の秒の下限と上限
IPPO = (0.1, 0.24)


def _kyori(a, b):
    return ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5


def utsu_list(clip):
    return list(clip.utsu) if isinstance(clip.utsu, (list, tuple)) else [] if clip.utsu is None else [clip.utsu]


def susumu_wo(clip, kyori):
    """動き clip に、当たるたびに体が kyori（脚の長さの比）だけ前へ進む間を付ける。足のキーは体からの値のまま（okikae が地面からに直す）"""
    clip.adv = [(u + SUSUMI[0], u + SUSUMI[1], kyori) for u in utsu_list(clip)]


def okikae(clip, jimen=False, mae=None, kakeru=False):
    """足の運びを組み直して clip.ashi_kumi に入れる。jimen は、足のキーが地面からの値（もとから adv のある動き）か。
    mae は前の段の動き（その終わりの足から続ける。先に okikae を済ませておく）。
    kakeru は、一歩ではまたげない長さを続けて突っ込む動きか（体からの足の運びは書いたままで、体が進む間だけ両足を地面から浮かせる）"""
    moto = clip.curves()
    toki = sorted({round(t, 4) for t, _ in clip.keys} | {round(t, 4) for t, _ in (clip.ashi or [])})
    utsu = utsu_list(clip)
    clip.kakeru = kakeru
    uku = [(u + SUSUMI[0], u + SUSUMI[1]) for u in utsu] if kakeru else []
    toki = sorted(set(toki) | {round(t, 4) for x in uku for t in x})
    adv = [] if kakeru else clip.adv if isinstance(clip.adv, list) else [clip.adv] if clip.adv else []

    def takasa(pre, t):
        return max(moto[pre + "gu"].at(t), 0.1 if any(a - 1e-3 <= t <= b + 1e-3 for a, b in uku) else 0.0)

    def tasu(t):
        """キーの時刻 t の足に足す、体の進み。当たる時刻のキーは、進み終えた所に置く"""
        if jimen:
            return 0.0
        return sum(k for (t0, _, k), u in zip(adv, utsu) if t >= u - 0.021)

    ashi = {}
    for pre in ("l", "r"):
        ten = [(t, (moto[pre + "go"].at(t), moto[pre + "gf"].at(t) + tasu(t)), takasa(pre, t)) for t in toki]
        # 体が進み終わる所にキーが無い時も、進んだ後の置き場所を足す
        for (_, t1, _), u in zip(adv, utsu):
            if not jimen and not any(u - 0.021 <= t <= t1 + 0.02 for t in toki):
                ten.append((t1, (moto[pre + "go"].at(t1), moto[pre + "gf"].at(t1) + tasu(t1)), moto[pre + "gu"].at(t1)))
        ten.sort(key=lambda x: x[0])
        # 置き場所の組: [始めの秒, 終わりの秒, 所, 当たりを含むか]。浮いているキーは間の通り道
        kumi, tori = [], []
        for t, p, u in ten:
            if u > UKI:
                tori.append((t, p, u))
                continue
            ataru = any(abs(t - x) < 0.021 for x in utsu)
            aida_ni = any(kumi and kumi[-1][1] < x[0] < t for x in tori)
            if kumi and not aida_ni and _kyori(kumi[-1][2], p) < YOSERU:
                kumi[-1][1] = t
                if ataru and not kumi[-1][3]:
                    kumi[-1][2], kumi[-1][3] = p, True
            else:
                kumi.append([t, t, p, ataru])
        if mae:
            # 前の段の終わりの足から続ける。すぐに当たる段は、振りかぶる間の細かい踏み替えをやめ、残した足をそのまま次の一歩に使う
            owari = mae.susumi(mae.length)
            kumi[0][2] = (mae.ashi_kumi[pre + "go"][-1][1], mae.ashi_kumi[pre + "gf"][-1][1] - owari)
            if utsu[0] < SUGU and not tori:
                kumi[1:] = [k for k in kumi[1:] if k[1] >= utsu[0] - 0.03]
        # 当たる直前（KAKARU より近く）の途中の姿は、着く所でなく通り道と見る
        kumi = kumi[:1] + [k for k in kumi[1:] if not any(u - TOCHU <= k[0] and k[1] < u - 0.021 for u in utsu)]
        ashi[pre] = (kumi, tori)

    # 一歩の並び: 足ごとに (上げる秒, 着く秒, 前の所, 次の所, 通り道)
    ippo = {}
    for pre, (kumi, tori) in ashi.items():
        # 同じ所に立ち続けている間の始まり（細かい浮きは立っていると見る）
        tachi = []
        for i, k in enumerate(kumi):
            onaji = i > 0 and _kyori(kumi[i - 1][2], k[2]) < YOSERU and not any(kumi[i - 1][1] < x[0] < k[0] and x[2] > 0.12 for x in tori)
            tachi.append(tachi[-1] if onaji else k[0])
        ippo[pre] = [
            [a[1], b[0], a[2], b[2], [x for x in tori if a[1] < x[0] < b[0]], b[3], s, None, b[1]]
            for a, b, s in zip(kumi, kumi[1:], tachi)
        ]

    def isshoni(x, y):
        return min(x[1], y[1]) - max(x[0], y[0]) > 0.02

    # 片足ずつに分ける
    for a in ippo["l"]:
        for b in ippo["r"]:
            if a[4] or b[4] or not isshoni(a, b):
                continue
            t0, t1 = max(a[0], b[0]), min(a[1], b[1])
            u = next((x for x in utsu if abs(t1 - x) < 0.021), None)
            if u is not None:
                # 踏み込み。前へ出る足が当たる時刻に着き、もう片方は当たってから引き付ける
                mae, ato = (a, b) if a[3][1] >= b[3][1] else (b, a)
                nagai = [max(0.0, _kyori(x[2], x[3]) - x0) for x, x0 in ((mae, 0.8), (ato, 0.6))]
                mae[0], mae[1] = u - KAKARU - min(0.05, 0.06 * nagai[0]), u
                hanare = [t for t in (u - 0.1 + i / 120 for i in range(12)) if clip.susumi(t) - ato[2][1] > NOKORU]
                ato[0], ato[1] = min([u + HIKU[0]] + [t - 0.02 for t in hanare[:1]]) - min(0.05, 0.1 * nagai[1]), u + HIKU[1] + min(0.04, 0.05 * nagai[1])
                ato[7] = u + SUSUMI[0]
            elif t1 - t0 >= 0.17:
                # 前へ行くなら後ろの足から、後ろへ戻るなら前の足から
                muki = (a[3][1] - a[2][1]) + (b[3][1] - b[2][1])
                saki = min((a, b), key=lambda x: x[2][1]) if muki >= 0 else max((a, b), key=lambda x: x[2][1])
                nochi = b if saki is a else a
                naka = (t0 + t1) / 2
                saki[1], nochi[0] = naka, naka
            else:
                # 間が短い。前の姿と次の姿で止まっている間も使って、片足ずつ運ぶ
                hayai = min(t0, max([t1 - 0.24, a[6] + 0.02, b[6] + 0.02] + [x + 0.14 for x in utsu if x < t1]))
                osoi = max(t1, min([t1 + 0.1, a[8], b[8]] + [x - 0.1 for x in utsu if x > t1]))
                if osoi - hayai >= 0.16:
                    if osoi - hayai > 0.24:
                        hayai = max(hayai, min(t0, osoi - 0.24))
                    muki = (a[3][1] - a[2][1]) + (b[3][1] - b[2][1])
                    saki = min((a, b), key=lambda x: x[2][1]) if muki >= 0 else max((a, b), key=lambda x: x[2][1])
                    nochi = b if saki is a else a
                    naka = (osoi + hayai) / 2
                    saki[0], saki[1], nochi[0], nochi[1] = hayai, naka, naka, osoi
                    # 前の浮きが同じ所へ下りるだけなら、早めに下ろして次の一歩に間に合わせる
                    for pre, x in (("l", a), ("r", b)):
                        i = next(k for k, y in enumerate(ippo[pre]) if y is x)
                        if i and ippo[pre][i - 1][1] > x[0]:
                            maeno = ippo[pre][i - 1]
                            maeno[1] = max(x[0], max([y[0] for y in maeno[4]], default=maeno[0]) + 0.05)

    kumi_out = {}
    for pre in ("l", "r"):
        o, f, u, p, y = [], [], [], [], []
        kumi, _ = ashi[pre]
        ima = kumi[0][2]
        o.append((0.0, ima[0]))
        f.append((0.0, ima[1]))
        u.append((0.0, 0.0))
        owari_mae = 0.0
        yubi = [(t, moto[pre + "gp"].at(t)) for t in toki]
        for t0, t1, a, b, tori, ataru, _, nebaru, _ in ippo[pre]:
            d = _kyori(a, b)
            if tori:
                # もともと上げて運ぶ所は、書いた通り道を使う
                ten = [(t0, a, 0.0)] + list(tori) + [(t1, b, 0.0)]
            else:
                hiroi = max(IPPO[0], min(IPPO[1], 0.1 + 0.2 * d))
                if t1 - t0 > hiroi:
                    if ataru:
                        t0 = t1 - hiroi
                    else:
                        naka = (t0 + t1) / 2
                        t0, t1 = naka - hiroi / 2, naka + hiroi / 2
                h = max(0.065, min(0.13, d * 0.24))
                if nebaru is not None and any(t0 < x - 0.005 for x in utsu if x < t1):
                    # 踏み込みが大きくて当たるまで残せない後ろ足は、つま先を地面すれすれに引き付ける
                    h = 0.076
                if ataru and b[1] > a[1]:
                    # 体が追い付くまでは、脚の届く所より先に着けない
                    while b[1] - clip.susumi(t1) > SAKI and any(t1 - u < 0.05 for u in utsu):
                        t1 += 1 / 120
                n = t1 - t0
                ten = [(t0, a, 0.0)]
                for i in range(1, 9):
                    w = i / 9
                    s = _susumi_wari.at(w)
                    mae_he = a[1] + (b[1] - a[1]) * s
                    if clip.adv and b[1] > a[1]:
                        ima_susumi = clip.susumi(t0 + n * w)
                        mae_he = max(min(mae_he, ima_susumi + SAKI), min(b[1], ima_susumi - ATO))
                    ten.append((t0 + n * w, (a[0] + (b[0] - a[0]) * s, mae_he), h * _takasa_wari.at(w)))
                ten.append((t1, b, 0.0))
                if nebaru is not None and t0 > nebaru + 0.02:
                    # 体が前へ出る間、つま先を残して踵を上げる
                    yubi = [x for x in yubi if not nebaru - 1e-3 < x[0] < t0 + n]
                    yubi += [(nebaru, moto[pre + "gp"].at(nebaru)), (t0, max(KAKATO, moto[pre + "gp"].at(t0))), (t0 + n * 0.45, KAKATO * 0.7), (t0 + n, moto[pre + "gp"].at(t0 + n))]
                elif d > 0.12:
                    yubi += [(t0, moto[pre + "gp"].at(t0) + 14), (t0 + n * 0.45, moto[pre + "gp"].at((t0 + t1) / 2) + 8)]
            if ten[0][0] <= owari_mae + 1e-4:
                ten = [(max(t, owari_mae + 0.008 * (i + 1)), q, z) for i, (t, q, z) in enumerate(ten)]
            for t, q, z in ten:
                o.append((t, q[0]))
                f.append((t, q[1]))
                u.append((t, z))
            owari_mae = ten[-1][0]
        for name, keys in ((pre + "go", o), (pre + "gf", f), (pre + "gu", u)):
            kumi_out[name] = _toosu(keys, clip.length)
        y = [(t, moto[pre + "gy"].at(t)) for t in toki]
        kumi_out[pre + "gy"] = _toosu(y, clip.length)
        kumi_out[pre + "gp"] = _toosu(yubi, clip.length)
    clip.ashi_kumi = kumi_out
    return clip


def magari(a, b, c):
    """関節 b の曲がり（度。まっすぐが 0）"""
    u, v = norm(sub(b, a)), norm(sub(c, b))
    return math.degrees(math.acos(max(-1.0, min(1.0, dot(u, v)))))


def todokaseru(clip, hito, hiza_mo=False):
    """hiza_mo は、膝の跳ねも直すか。足が届かないコマで、腰を足の間へ寄せて下げる（腰の分だけなので、腕と胸の形は変わらない）。足した量を clip.koshi_tasu に入れる"""
    curves = clip.curves()
    n = int(round(clip.length * 60)) + 1
    iru = [0.0] * n
    c0 = [clip.channels_at(curves, i / 60) for i in range(n)]

    def nobi(pos):
        """脚の伸び（脚の長さとの比。長いほう）"""
        return max(
            length(sub(pos[s + "Foot"], pos[s + "UpLeg"])) / (hito.rig.thigh[s] + hito.rig.shin[s]) for s in ("Left", "Right")
        )

    def hiza(pos):
        return [magari(pos[s + "UpLeg"], pos[s + "Leg"], pos[s + "Foot"]) for s in ("Left", "Right")]

    toku = [hito.pose(c) for c in c0]
    kaku = [hiza(p[1]) for p in toku]
    # 伸び切った脚は、腰が少し動くだけで膝が大きく曲がる。膝の速さが急に変わるコマの前後だけ、伸び切る手前に抑える
    hane = set()
    for s in (0, 1) if hiza_mo else ():
        v = [0.0] + [kaku[i][s] - kaku[i - 1][s] for i in range(1, n)]
        for i in range(2, n):
            if abs(v[i] - v[i - 1]) > HIZA_HANE and max(nobi(toku[j][1]) for j in (i - 2, i - 1, i)) > NOBI:
                hane.update(range(max(0, i - 3), min(n, i + 2)))
    for i, c in enumerate(c0):
        def yoi(pose):
            return pose[2]["short_leg"] <= TARINAI and (i not in hane or nobi(pose[1]) <= NOBI)

        if yoi(toku[i]):
            continue
        lo, hi = 0.0, 1.0
        for _ in range(7):
            mid = (lo + hi) / 2
            lo, hi = (lo, mid) if yoi(hito.pose(yoseru(c, mid))) else (mid, hi)
        iru[i] = hi
    if not any(iru):
        return
    # 前後へなだらかに広げる（急に沈まない）
    haba = 7
    hiro = [max(iru[max(0, i - haba):i + haba + 1]) for i in range(n)]
    naka = [sum(hiro[max(0, i - haba):i + haba + 1]) / len(hiro[max(0, i - haba):i + haba + 1]) * min(1.0, i / 8, (n - 1 - i) / 8) for i in range(n)]
    clip.koshi_tasu = [max(a, b) for a, b in zip(naka, iru)]


def yoseru(c, w):
    """値の表 c の腰を、割合 w だけ足の間へ寄せて下げた写し"""
    out = dict(c)
    for k, g, sg in (("hz", ("lgf", "rgf"), (1, 1)), ("hx", ("lgo", "rgo"), (1, -1))):
        saki = (c[g[0]] * sg[0] + c[g[1]] * sg[1]) / 2
        out[k] += max(-YOSE, min(YOSE, saki - c[k])) * w
    out["hy"] -= SAGE * w
    return out


def _toosu(keys, length):
    """秒の順に並べ、近すぎるキーを後の値にまとめ、終わりまで伸ばす"""
    out = []
    for t, v in sorted(keys, key=lambda k: k[0]):
        if out and t - out[-1][0] < 0.004:
            out[-1] = (out[-1][0], v)
        else:
            out.append((t, v))
    if out[-1][0] < length:
        out.append((length, out[-1][1]))
    return out
