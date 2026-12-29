"""全員の動きを同じ物差しで点検し、外れがあれば終了コード 1 で止まる（2026-12-29。Skill の ugoki-motion の「点検」）。Studio は要らない。

使い方（リポジトリの直下で）:
  python3 -B kensho/meshy-rig/tools/ugoki/hito_tenken.py                      全員（兵の組・芝居を含む）
  python3 -B kensho/meshy-rig/tools/ugoki/hito_tenken.py Konga Izuna            人物を選ぶ
  ... --json /tmp/ato.json          数を残す
  ... --mae /tmp/mae.json           前に残した数と並べ、悪くなった所を ↓ で出す
  ... --hyo                         外れの無い動きと、注意も出す

見るもの（長さはスタッド）。動きの種類ごとに見る項目を分ける:
- 滑り: 着けた足が地面の上を動いた長さ。体の進み（adv・Config の Fumikomi）を足して数える。その場で回る間（spin）の足は数えない
- 浮き: 書いた高さより足が浮いたまま当たる、両足が同時に浮く（跳ぶ動きに書いた高さは数えない）
- 飛び: 1 コマ（1/60 秒）で回った一番大きい角度
- 折れ: 1 コマごとの回る速さが、1 コマで急に変わった量（度/コマ）。当たりの前後 0.05 秒は、打った衝撃なので数えない
- 可動: 肘・膝の曲げ、手首の折れ（掌の側・親指の側）、首と胸のひねりの差が、人の動く範囲を超えたコマ
- 届かない: 脚が届かず、足が書いた所から 0.03 スタッドより離れたコマ
- 時差: 振りの速さの山が 腰 → 胸 → 肘 → 手 の順か（当たる時刻が 1 つの動きだけ。放る・撃つ・蹴る技は順が違ってよいので、注意に留める）
- 継ぎ目: 次の段（Config の Tsugi、操作キャラの段）の始めの姿とのずれ（次の段が単独でも出る型は、つなぐ印だけを見る）。くり返す動きは、終わりと始めの姿と速さのずれ
- 速さ: 当たりの前の、右手の一番速い所（スタッド/秒）。滑らかにした後に落ちていれば、振りがぬるくなっている（--mae で見る）
"""

import json
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import hakaru  # noqa: E402
import hito_clips as H  # noqa: E402
import hito_kata  # noqa: E402
import hito_shindan as S  # noqa: E402
from hito import BONES, FPS, Clip, Hito  # noqa: E402
from hito_fumikomi import SUSUMI  # noqa: E402
from rig import dot, length, norm, qconj, qmul, qrot, sub  # noqa: E402

SETCHI = 0.08
# 足が浮いていると見る高さ（スタッド）
UKI = 0.09
# 目安。外れたら終了コード 1。飛び・折れ・首は、本人が良いと言った伊賀4 の通常 18 本の一番大きい値（51.2・24.8・121.7）に合わせた。
# 膝は操作の於兎の奥義の深いしゃがみ（#596。162.3）に合わせた。肘・手首の動く範囲は、武器を振る誇張と深いしゃがみの分だけ広く取る
MEYASU = dict(suberi=0.8, tobi=52.0, ore=25.0, hiji=160.0, hiza=163.0, te_wf=85.0, te_ws=45.0, kubi=122.0, tsugime=0.12, loop=0.03, loop_hayasa=0.6, atari_uki=0.16, ryoashi=2)
# 芝居と溜めの姿は、時差と速さを見ない（振りではない）
FURANAI = set(H.SHIBAI) | set(H.TAME) | set(H.HEI)


def magari(a, b, c):
    """関節 b の曲げ（度。真っすぐで 0）"""
    return math.degrees(math.acos(max(-1.0, min(1.0, dot(norm(sub(b, a)), norm(sub(c, b)))))))


def hineri(rig, world):
    """首のひねり（度）。胸から見た頭の回転の、背骨の軸まわりの分（体を深く倒しても、向きの読み違いが出ない）"""
    mune = qmul(world["Spine"], qconj(rig.rest_rot["Spine"]))
    q = qmul(qconj(mune), qmul(world["Head"], qconj(rig.rest_rot["Head"])))
    d = abs(math.degrees(2.0 * math.atan2(q[1], q[3])))
    return min(d, 360.0 - d)


def hakaru_clip(name, rig, hito, clip, baked, sc):
    pos, world, rots = baked["pos"], baked["world"], baked["rots"]
    n = len(pos)
    utsu = list(clip.utsu) if isinstance(clip.utsu, (list, tuple)) else [] if clip.utsu is None else [clip.utsu]
    curves = clip.curves()
    ch = [clip.channels_at(curves, i / FPS) for i in range(n)]
    susumu = clip.susumi(clip.length) * hito.leg * sc if clip.adv else S.kata_of(clip.name)[0] if utsu and name not in H.SOSA else 0.0

    def mae(i):
        if clip.adv:
            return clip.susumi(i / FPS) * hito.leg * sc
        # 何度も当たる型は、当たるたびに進む
        haba = SUSUMI[1] - SUSUMI[0]
        return sum(susumu * max(0.0, min(1.0, (i / FPS - u - SUSUMI[0]) / haba)) for u in utsu)

    out = dict(nagasa=clip.length, fps=clip.fps, loop=clip.loop, susumu=round(susumu, 2))
    # 足の滑り。つま先と踵の低い方が地面に着いているコマだけ。回っている間（1 コマに 1 度より速い spin）は別に数える
    suberi, mawari = [], []
    for side in ("Left", "Right"):
        toe = f"{side}ToeBase"
        y0, d, m = rig.rest_pos[toe][1], 0.0, 0.0
        for i in range(1, n):
            p, q = pos[i - 1][toe], pos[i][toe]
            if (max(p[1], q[1]) - y0) * sc < SETCHI:
                s = math.hypot((q[0] - p[0]) * sc, (q[2] - p[2]) * sc + mae(i) - mae(i - 1))
                if abs(ch[i]["spin"] - ch[i - 1]["spin"]) > 1.0:
                    m += s
                else:
                    d += s
        suberi.append(round(d, 2))
        mawari.append(round(m, 2))
    out["suberi"], out["mawari"] = suberi, mawari
    out["age"] = round(max(max((pos[i][f"{s}ToeBase"][1] - rig.rest_pos[f"{s}ToeBase"][1]) * sc for i in range(n)) for s in ("Left", "Right")), 2)

    # 書いた高さより浮いた足。当たるコマの浮きと、両足が同時に浮くコマ（一歩ではまたげない突進は、体が進む間だけ浮かせるので見ない）
    kaita = Clip(clip.name, clip.length, clip.keys, ashi=clip.ashi).curves()
    uki = [[(pos[i][f"{s}ToeBase"][1] - rig.rest_pos[f"{s}ToeBase"][1]) * sc - max(0.0, kaita[g].at(i / FPS)) * hito.leg * sc for s, g in (("Left", "lgu"), ("Right", "rgu"))] for i in range(n)]
    if getattr(clip, "kakeru", False):
        out["atari_uki"], out["ryoashi"] = 0.0, 0
    else:
        out["atari_uki"] = round(max((max(uki[min(n - 1, int(round(u * FPS)))]) for u in utsu), default=0.0), 2)
        kaita_uki = [min(kaita["lgu"].at(i / FPS), kaita["rgu"].at(i / FPS)) > 0.02 for i in range(n)]
        out["ryoashi"] = sum(min(u) > UKI and not any(kaita_uki[max(0, i - 4) : i + 5]) for i, u in enumerate(uki))

    hayasa = [[S.kaku(rots[i - 1][k], rots[i][k]) for k in range(len(BONES))] for i in range(1, n)]
    tobi = max((v, BONES[k], round((i + 1) / FPS, 2)) for i, r in enumerate(hayasa) for k, v in enumerate(r))
    out["tobi"] = [round(tobi[0], 1), tobi[1], tobi[2]]
    ore = (0.0, "-", 0.0)
    for i in range(1, len(hayasa)):
        t = (i + 1) / FPS
        if any(-0.05 <= t - u <= 0.067 for u in utsu):
            continue
        for k in range(len(BONES)):
            v = abs(hayasa[i][k] - hayasa[i - 1][k])
            if v > ore[0]:
                ore = (v, BONES[k], round(t, 2))
    out["ore"] = [round(ore[0], 1), ore[1], ore[2]]

    kadou = {}
    for i in range(n):
        p = pos[i]
        for side, pre in (("Left", "l"), ("Right", "r")):
            for key, v in (
                ("hiji", magari(p[f"{side}Arm"], p[f"{side}ForeArm"], p[f"{side}Hand"])),
                ("hiza", magari(p[f"{side}UpLeg"], p[f"{side}Leg"], p[f"{side}Foot"])),
                ("te_wf", abs(ch[i][pre + "wf"])),
                ("te_ws", abs(ch[i][pre + "ws"])),
            ):
                if v > kadou.get(key, (0.0,))[0]:
                    kadou[key] = (round(v, 1), side, round(i / FPS, 2))
        v = hineri(rig, world[i])
        if v > kadou.get("kubi", (0.0,))[0]:
            kadou["kubi"] = (round(v, 1), "Head", round(i / FPS, 2))
    out["kadou"] = kadou

    todokanai = [round(i / FPS, 2) for i in range(n) if hito.pose(ch[i])[2]["short_leg"] > 1.0]
    out["todokanai"] = [todokanai[0], todokanai[-1], len(todokanai)] if todokanai else None

    if len(utsu) == 1 and name not in FURANAI:
        u = utsu[0]
        lo, hi = max(1, int(round((u - 0.2) * FPS))), min(n, int(round((u + 0.06) * FPS)) + 1)

        def yama(f):
            return round(max(range(lo, hi), key=f) / FPS - u, 3)

        te = "RightHand" if max(length(sub(pos[i]["RightHand"], pos[i - 1]["RightHand"])) for i in range(lo, hi)) >= max(length(sub(pos[i]["LeftHand"], pos[i - 1]["LeftHand"])) for i in range(lo, hi)) else "LeftHand"
        hiji = te.replace("Hand", "ForeArm")
        out["yama"] = dict(
            koshi=yama(lambda i: S.kaku(world[i - 1]["Hips"], world[i]["Hips"])), mune=yama(lambda i: S.kaku(world[i - 1]["Spine"], world[i]["Spine"])),
            hiji=yama(lambda i: length(sub(pos[i][hiji], pos[i - 1][hiji]))), te=yama(lambda i: length(sub(pos[i][te], pos[i - 1][te]))),
            tekubi=yama(lambda i: S.kaku(world[i - 1][te], world[i][te])), dotti=te,
        )
        out["hayasa"] = round(max(length(sub(pos[i][te], pos[i - 1][te])) for i in range(lo, hi)) * sc * FPS, 1)
    if clip.loop:
        zure = max(length(sub(pos[0][j], pos[-1][j])) for j in pos[0]) * sc
        hv = max(length(sub(sub(pos[1][j], pos[0][j]), sub(pos[-1][j], pos[-2][j]))) for j in pos[0]) * sc * FPS
        out["loop_zure"], out["loop_hayasa"] = round(zure, 3), round(hv, 3)
    return out


def hitori(name):
    rig, clips, baked = H.solve(name)
    # 手で作ったクリップを焼いた動きは、形が違うので hito_tezukuri.py で点検する
    clips = [c for c in clips if not hasattr(c, "yaku")]
    sc = 1.0 / (hakaru.stud_of(name) if name in H.RIG_OF and name not in H.SOSA and name not in H.TAME and name not in H.SHIBAI else hakaru.stud_of(moto_of(name))) if moto_of(name) else 1.0 / 34.0
    hito = Hito(rig)
    by = {c.name: c for c in clips}
    out = {c.name: hakaru_clip(name, rig, hito, c, baked[c.name], sc) for c in clips}
    for c in clips:
        for tsugi in S.tsugi_of(name, c.name):
            if tsugi in by:
                a, b = baked[c.name]["pos"][-1], baked[tsugi]["pos"][0]
                kata = hito_kata.kata_of(tsugi)
                tandoku = bool(kata and kata["omomi"] > 0)
                out[c.name].setdefault("tsugime", {})[tsugi] = [0.0 if tandoku else round(max(length(sub(a[j], b[j])) for j in a) * sc, 3), bool(c.tsunagu)]
    return name, out


def moto_of(name):
    for hyo in (H.SOSA, H.TAME, H.SHIBAI):
        if name in hyo:
            return hyo[name][0]
    return None if name in H.HEI_RIG else name


# 目安から外してよい項目と、その理由
NOZOKU = {
    "te_ws": {"Teppo": "両手で銃を支える手首"},
    "suberi": {n: "体を動かすのは場面の台本なので、動きだけでは滑りが分からない" for n in H.SHIBAI},
}


def kakutei(name, mei):
    """本人が良いと言って確定した形か（外れても直さない。注意として出す）"""
    return mei in H.NAMERAKA.get(name, {}).get("nozoku", ())


def chui(r):
    """外れにはしない、注意の並び"""
    y = r.get("yama")
    if y and not (y["koshi"] <= y["mune"] + 0.001 and y["mune"] <= y["te"] + 0.001 and y["koshi"] < y["te"]):
        return [f"時差 腰{y['koshi']:+.2f} 胸{y['mune']:+.2f} 肘{y['hiji']:+.2f} 手{y['te']:+.2f} 手首{y['tekubi']:+.2f}"]
    return []


def hazure(name, r):
    m, out = MEYASU, []
    if max(r["suberi"]) > m["suberi"] and name not in NOZOKU["suberi"]:
        out.append(f"滑り {r['suberi'][0]}・{r['suberi'][1]}")
    if r["atari_uki"] > m["atari_uki"]:
        out.append(f"当たりで足が浮く {r['atari_uki']}")
    if r["ryoashi"] > m["ryoashi"]:
        out.append(f"両足が浮く {r['ryoashi']} コマ")
    if r["tobi"][0] > m["tobi"]:
        out.append("飛び {}度（{} {}）".format(*r["tobi"]))
    if r["ore"][0] > m["ore"]:
        out.append("折れ {}度（{} {}）".format(*r["ore"]))
    for key, v in r["kadou"].items():
        if v[0] > m[key] and name not in NOZOKU.get(key, ()):
            out.append(f"可動 {key} {v[0]}度（{v[1]} {v[2]}）")
    if r["todokanai"]:
        out.append("届かない {}〜{}（{} コマ）".format(*r["todokanai"]))
    for tsugi, (z, shirushi) in r.get("tsugime", {}).items():
        if z > m["tsugime"] or not shirushi:
            out.append(f"継ぎ目 → {tsugi} {z}{'' if shirushi else '・つなぐ印なし'}")
    if r["loop"] and (r["loop_zure"] > m["loop"] or r["loop_hayasa"] > m["loop_hayasa"]):
        out.append(f"くり返し ずれ {r['loop_zure']} 速さ {r['loop_hayasa']}")
    return out


def main():
    args, opt = [], {}
    it = iter(ARGS)
    for a in it:
        if a in ("--json", "--mae"):
            opt[a] = next(it)
        elif a == "--hyo":
            opt[a] = True
        else:
            args.append(a)
    names = args or [n for n in H.HITO if n not in H.TEZUKURI]
    kekka = {}
    with ProcessPoolExecutor(min(8, os.cpu_count() or 4)) as pool:
        for name, r in pool.map(hitori, names):
            kekka[name] = r
    mae = json.load(open(opt["--mae"])) if "--mae" in opt else {}
    kazu = warui = 0
    for name, r in kekka.items():
        for mei, v in r.items():
            kazu += 1
            hz = hazure(name, v)
            if kakutei(name, mei):
                if hz:
                    print(f"{name} {mei}: 確定した形なので直さない（{' / '.join(hz)}）")
                hz = []
            warui += bool(hz)
            m = mae.get(name, {}).get(mei)
            sa = []
            if m:
                if "hayasa" in v and "hayasa" in m and v["hayasa"] < m["hayasa"] * 0.9:
                    sa.append(f"↓速さ {m['hayasa']}→{v['hayasa']}")
                if max(v["suberi"]) > max(m["suberi"]) + 0.1:
                    sa.append(f"↓滑り {max(m['suberi'])}→{max(v['suberi'])}")
                if v["tobi"][0] > m["tobi"][0] + 5:
                    sa.append(f"↓飛び {m['tobi'][0]}→{v['tobi'][0]}")
            ch = chui(v)
            if hz or sa or "--hyo" in opt:
                print(f"{name} {mei}: " + (" / ".join(hz) or "良い") + ("  " + " ".join(sa) if sa else "") + ("  注意 " + " ".join(ch) if ch and "--hyo" in opt else ""))
    print(f"{kazu} 本のうち外れ {warui} 本")
    if "--json" in opt:
        json.dump(kekka, open(opt["--json"], "w"), ensure_ascii=False)
    sys.exit(1 if warui else 0)


if __name__ == "__main__":
    main()
