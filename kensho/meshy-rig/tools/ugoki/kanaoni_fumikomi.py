"""金鬼の前進を大きくした分の足の運び（#141 の PM判断 2026-11-02 13:31）

kanaoni.py のクリップは足の位置を前の前進で解いてあるので、Config の Zanbato の前進（1歩 3〜5 スタッド）のまま流すと足が地面を滑る。
ここでは kanaoni.py を変えずに、前進の区間と足の運びだけを重ねた本を組む。公開は本人の承認の後で、ここでは公開しない。

使い方: python3 -I kensho/meshy-rig/tools/ugoki/kanaoni_fumikomi.py <出力の JSON>
前足は前進の始めに離れて打つ所で着き、後ろ足は前足が着く前に寄せ始める（寄せ足）。足の終わりの位置（体からの差）は元のクリップと同じ。
時刻は実時間（Config のタイムライン ÷ 攻撃の速さ 0.8）。
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from kanaoni import RIG, REPO, attack, charge, others
from rig import STUD, Rig
from solve import K, Clip, Weapon, build_all
from stance import Stance

# 名前: 前進（スタッド）、前進の始めと終わり、足の運び（足, 動き始め, 着く, その足の分の割合）の並び。割合は前進のうちその動きで進む分。
# 時刻は脚の届かなさ（check の short_leg）が前のクリップより増えないように探した値
STEPS = {
    "A1": (3.0, 0.30, 0.625, [("l", 0.22, 0.54, 1.0), ("r", 0.38, 0.66, 1.0)]),
    "A2": (3.0, 0.20, 0.50, [("r", 0.20, 0.44, 1.0), ("l", 0.24, 0.48, 1.0)]),
    "A3": (3.5, 0.325, 0.625, [("l", 0.245, 0.52, 1.0), ("r", 0.40, 0.60, 1.0)]),
    "A4": (3.5, 0.20, 0.50, [("r", 0.20, 0.46, 1.0), ("l", 0.22, 0.54, 1.0)]),
    "A5": (3.0, 0.20, 0.60, [("r", 0.12, 0.46, 1.0), ("l", 0.26, 0.56, 1.0)]),
    "A6": (5.0, 0.3125, 0.6875, [("l", 0.2325, 0.6025, 1.0), ("r", 0.3125, 0.60, 1.0)]),
    "C1": (4.0, 0.425, 0.775, [("l", 0.345, 0.66, 1.0), ("r", 0.52, 0.74, 1.0)]),
    "C2": (2.0, 0.30, 0.625, [("r", 0.22, 0.50, 1.0), ("l", 0.40, 0.62, 1.0)]),
    "C3": (3.0, 0.25, 1.20, [("l", 0.25, 0.48, 0.45), ("r", 0.42, 0.72, 0.65), ("l", 0.68, 0.95, 0.55), ("r", 0.92, 1.24, 0.35)]),
    "C5": (4.0, 0.25, 1.325, [("l", 0.25, 0.45, 0.45), ("r", 0.40, 0.70, 0.60), ("l", 0.72, 1.20, 0.55), ("r", 1.10, 1.38, 0.40)]),
    "C6": (5.0, 0.625, 1.125, [("l", 0.625, 0.915, 1.0), ("r", 0.74, 1.18, 1.0)]),
}
# 動いている足を上げる高さ（cm）。低いと地面を引きずる
LIFT = 14.0


def w_end(clip, side):
    """元のクリップの終わりの、足の前の位置"""
    return clip.channels_at(clip.curves(), clip.length)[f"{side}fw"]


def stepped(clip):
    step = STEPS.get(clip.name)
    if not step:
        return clip
    dist, t0, t1, moves = step
    old_dist = clip.adv[2] / STUD if clip.adv else 0.0
    delta = (dist - old_dist) * STUD
    keys = []
    for t, values in clip.keys:
        # 足の前の位置だけ元のキーから外す
        keys.append((t, {k: v for k, v in values.items() if k not in ("rfw", "lfw")}))
    curves = clip.curves()
    for side in ("l", "r"):
        channel = f"{side}fw"
        start = clip.channels_at(curves, 0.0)[channel]
        end = w_end(clip, side) + delta
        keys.append(K(0.0, **{channel: start}))
        mine = [m for m in moves if m[0] == side]
        total = sum(m[3] for m in mine)
        at = start
        for _, begin, land, share in mine:
            keys.append(K(begin, **{channel: at}))
            at += (end - start) * share / total
            keys.append(K(land, **{channel: at}))
        keys.append(K(clip.length, **{channel: end}))
        # 動いている足を少し上げる（元のクリップで上げていない所）
        up = f"{side}fu"
        base = sorted({round(t, 4) for t, v in clip.keys if up in v})
        for _, begin, land, _share in mine:
            mid = round((begin + land) / 2, 4)
            if mid not in base and clip.channels_at(curves, mid)[up] < LIFT:
                keys.append(K(mid, **{up: LIFT}))
    return Clip(clip.name, clip.length, keys, hits=clip.hits, adv=(t0, t1, dist * STUD), lag=clip.lag, label=clip.label, base=clip.base)


def main(out):
    rig = Rig(RIG)
    weapon = Weapon(REPO, "Gyuto", 70, 0.2)
    stance = Stance(rig)
    clips = attack(stance) + charge(stance) + others(stance)
    result = build_all(rig, weapon, [stepped(c) for c in clips], out)
    for name in STEPS:
        print(name, result["clips"][name]["check"])


if __name__ == "__main__":
    main(sys.argv[1])
