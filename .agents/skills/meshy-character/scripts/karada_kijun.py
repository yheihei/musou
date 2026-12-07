#!/usr/bin/env python3
"""骨の体の FBX を全高 5 スタッドで測り、基準のカルマと比べる。頭の倍率の候補も出す（標準ライブラリだけ）。

  python3 -I karada_kijun.py FBX [FBX...]     測って基準と並べる
  python3 -I karada_kijun.py --kouho FBX      頭の倍率ごとの値と、基準に入る倍率を出す

値はどれも全高 5 にそろえたときのスタッド。頭は Head・head_end・headfront の重みが 0.5 を超える頂点。
面積は正面から見た頭の塗りつぶしの広さで、とがった髪のすき間を数えない（幅と高さだけでは頭巾の丸い頭の大きさが出ない）。
太さは骨の軸から頂点までの平均の距離の 2 倍。

女性キャラの標準と比べるときは --kijun josei を付け、FBX ごとに取り込みの縮尺を @ImportScale で書く
（標準は目の高さ 4.0 の実寸なので、全高 5 では比べられない。札= は省ける）。

  python3 -I karada_kijun.py --kijun josei [--md] [札=]FBX@ImportScale [...]   実寸で測って標準と並べる
  python3 -I karada_kijun.py --kijun josei --kouho FBX@ImportScale            頭の倍率ごと（目の高さを保つ ImportScale を求め直す）
  python3 -I karada_kijun.py --kijun josei --gyo                              Skill 5 節の表の行を出す
  python3 -I karada_kijun.py --kensa                                          Skill 5 節の表が karada_kijun.json と同じか確かめる

実寸の項目: 全高、股（Hips の骨の高さ）、肩幅（左右の Arm の骨の間）、頭幅、頭高、頭面積、胴・腕・脚の太さ。
芯は、頭の正面の塗りから半径 0.45 の円が入らない出っ張り（耳・リボン・細い髪・小さい団子）を落としたもの。
幅 0.9 を超える団子と、背中へ広く下ろした髪は落ちない。
基準の値は同じ場所の karada_kijun.json にだけ置く（カルマも女性の標準も）。人物ごとの差は同じファイルの sabun に理由と書く。
合否に入れず参考として出すだけの項目は sanko に名前を書く（外れの % を付けない）。
"""
from __future__ import annotations

import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fbxbin  # noqa: E402

HEAD_BONES = ("Head", "head_end", "headfront")
GROUPS = {
    "胴": (("Hips", "Spine", "Spine01", "Spine02"), ("Hips", "Spine02")),
    "腕": (("LeftArm", "LeftForeArm"), ("LeftArm", "LeftHand")),
    "脚": (("LeftUpLeg", "LeftLeg"), ("LeftUpLeg", "LeftFoot")),
}
PX = 50  # 面積を数える 1 スタッドあたりのマス
# 基準の値は karada_kijun.json にだけ置く（Skill 5 節の表は --gyo の行を写し、--kensa で照らす）
with open(os.path.join(HERE, "karada_kijun.json"), encoding="utf-8") as _f:
    HYO = json.load(_f)
# 基準（2026-11-03 のカルマ。頭 0.60・胴 0.78・手足 0.70 の characters/karma/head_kogata/s060_h75/rig.fbx）
KIJUN = HYO["karma"]["atai"]
SHIN_R = 0.45  # 芯を取るときの円の半径（実寸のスタッド）


def read(path):
    fbx = fbxbin.read(os.path.expanduser(path))
    objs = fbx.child(b"Objects")
    geo = next(c for c in objs.children if c.name == b"Geometry")
    clusters = {c.obj_name(): c for c in objs.children if c.name == b"Deformer" and c.obj_class() == "Cluster"}
    verts = list(geo.child(b"Vertices").props[0].values())
    n = len(verts) // 3
    weight = {}
    for name, cl in clusters.items():
        arr = [0.0] * n
        for i, x in zip(cl.child(b"Indexes").props[0].values(), cl.child(b"Weights").props[0].values()):
            arr[i] = x
        weight[name] = arr
    bone = {}
    for name, cl in clusters.items():
        m = cl.child(b"TransformLink").props[0].values()
        bone[name] = (m[12], m[13], m[14])
    polys, cur = [], []
    for x in geo.child(b"PolygonVertexIndex").props[0].values():
        if x < 0:
            cur.append(-x - 1)
            polys.append(cur)
            cur = []
        else:
            cur.append(x)
    head = [sum(weight[b][i] for b in HEAD_BONES if b in weight) for i in range(n)]
    return {"v": verts, "n": n, "weight": weight, "bone": bone, "polys": polys, "head": head}


def percentile(values, p):
    values = sorted(values)
    return values[int(p * (len(values) - 1))]


def head_cells(pts, tris):
    """正面から見た頭の塗りのマス（1 スタッドを PX に割った格子）。"""
    seen = set()
    for a, b, c in tris:
        x1, y1, x2, y2, x3, y3 = a[0] * PX, a[1] * PX, b[0] * PX, b[1] * PX, c[0] * PX, c[1] * PX
        d = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
        if d == 0:
            continue
        for gy in range(int(min(y1, y2, y3)), int(max(y1, y2, y3)) + 1):
            for gx in range(int(min(x1, x2, x3)), int(max(x1, x2, x3)) + 1):
                l1 = ((y2 - y3) * (gx - x3) + (x3 - x2) * (gy - y3)) / d
                l2 = ((y3 - y1) * (gx - x3) + (x1 - x3) * (gy - y3)) / d
                if l1 >= 0 and l2 >= 0 and l1 + l2 <= 1:
                    seen.add((gx, gy))
    return seen


def head_area(pts, tris):
    return len(head_cells(pts, tris)) / (PX * PX)


def shin(cells, r):
    """塗りのマスから、半径 r（マス）の円が入らない所を落とす（円で開く）。"""
    n = int(r)
    chord = [(dy, int(math.sqrt(r * r - dy * dy))) for dy in range(-n, n + 1)]
    left, right = {}, {}
    for x, y in sorted(cells):
        left[(x, y)] = left.get((x - 1, y), 0) + 1
    for x, y in sorted(cells, reverse=True):
        right[(x, y)] = right.get((x + 1, y), 0) + 1
    naka = {
        (x, y)
        for x, y in cells
        if all(left.get((x, y + dy), 0) > h and right.get((x, y + dy), 0) > h for dy, h in chord)
    }
    out = set(naka)
    for x, y in naka:
        if all(q in naka for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
            continue
        for dy, h in chord:
            for dx in range(-h, h + 1):
                out.add((x + dx, y + dy))
    return out & cells


def thickness(rig, verts, bones, axis, k):
    pa, pb = rig["bone"][axis[0]], rig["bone"][axis[1]]
    d = tuple(pb[i] - pa[i] for i in range(3))
    dd = sum(x * x for x in d)
    total, count = 0.0, 0
    for i in range(rig["n"]):
        if sum(rig["weight"][b][i] for b in bones if b in rig["weight"]) <= 0.5:
            continue
        p = verts[i * 3 : i * 3 + 3]
        t = sum((p[j] - pa[j]) * d[j] for j in range(3)) / dd
        total += sum((p[j] - (pa[j] + t * d[j])) ** 2 for j in range(3)) ** 0.5
        count += 1
    return 2 * total / count * k if count else 0.0


def shrink_head(rig, s):
    if s == 1.0:
        return rig["v"]
    pv = rig["bone"]["Head"]
    v = list(rig["v"])
    for i, w in enumerate(rig["head"]):
        if w:
            for c in range(3):
                v[i * 3 + c] += w * (s - 1.0) * (v[i * 3 + c] - pv[c])
    return v


def measure(rig, s=1.0, area=True):
    v = shrink_head(rig, s)
    ys = v[1::3]
    y0, height = min(ys), max(ys) - min(ys)
    k = 5.0 / height
    sel = [i for i in range(rig["n"]) if rig["head"][i] > 0.5]
    hy = [v[i * 3 + 1] for i in sel]
    hx = [v[i * 3] for i in sel]
    out = {
        "ImportScale": k,
        "頭高比": (max(hy) - min(hy)) / height,
        "頭幅": (percentile(hx, 0.99) - percentile(hx, 0.01)) * k,
    }
    if area:
        pts = [(v[i * 3] * k, (v[i * 3 + 1] - y0) * k) for i in range(rig["n"])]
        tris = []
        for poly in rig["polys"]:
            if all(rig["head"][i] > 0.5 for i in poly):
                tris += [(pts[poly[0]], pts[poly[j]], pts[poly[j + 1]]) for j in range(1, len(poly) - 1)]
        out["頭面積"] = head_area(pts, tris)
    for name, (bones, axis) in GROUPS.items():
        out[name] = thickness(rig, v, bones, axis, k)
    return out


def line(label, m):
    print(
        f"{label:28s} 頭高比 {m['頭高比']:.3f}  頭面積 {m.get('頭面積', 0):.2f}  頭幅 {m['頭幅']:.2f}"
        f"  胴 {m['胴']:.2f}  腕 {m['腕']:.2f}  脚 {m['脚']:.2f}  ImportScale {m['ImportScale']:.6f}"
    )


def kouho(path):
    rig = read(path)
    print(f"基準（カルマ） 頭高比 {KIJUN['頭高比']:.3f}  頭面積 {KIJUN['頭面積']:.2f}")
    fit = None
    for pct in range(100, 54, -5):
        m = measure(rig, pct / 100)
        line(f"s={pct / 100:.2f}", m)
        if fit is None and m["頭高比"] <= KIJUN["頭高比"] + 0.005 and m["頭面積"] <= KIJUN["頭面積"]:
            fit = pct / 100
    print(f"基準に入る最初の倍率 {fit}（頭高比は 0.005 まで許す）")


JISSUN = ("全高", "股", "肩幅", "頭幅", "頭高", "頭面積", "芯の頭高", "芯の頭面積", "胴", "腕", "脚")
ATAMA = ("頭幅", "頭高", "頭面積", "芯の頭高", "芯の頭面積")


def measure_jissun(rig, scale, s=1.0):
    """取り込みの縮尺 scale（型紙の ImportScale）で実寸に直して測る。s は頭の倍率で、目の高さを保つ縮尺に求め直す。"""
    v = shrink_head(rig, s)
    ys = v[1::3]
    y0 = min(ys)
    head_y = rig["bone"]["Head"][1] - y0
    me = 4.0 / scale - head_y  # Head の骨から目まで（この縮尺で目が 4.0 にあるとして）
    k = 4.0 / (head_y + s * me)
    sel = [i for i in range(rig["n"]) if rig["head"][i] > 0.5]
    hy = [v[i * 3 + 1] for i in sel]
    hx = [v[i * 3] for i in sel]
    bone = rig["bone"]
    out = {
        "ImportScale": k,
        "全高": (max(ys) - y0) * k,
        "股": (bone["Hips"][1] - y0) * k,
        "肩幅": abs(bone["LeftArm"][0] - bone["RightArm"][0]) * k,
        "頭幅": (percentile(hx, 0.99) - percentile(hx, 0.01)) * k,
        "頭高": (max(hy) - min(hy)) * k,
    }
    out["頭高比"] = out["頭高"] / out["全高"]
    pts = [(v[i * 3] * k, (v[i * 3 + 1] - y0) * k) for i in range(rig["n"])]
    tris = []
    for poly in rig["polys"]:
        if all(rig["head"][i] > 0.5 for i in poly):
            tris += [(pts[poly[0]], pts[poly[j]], pts[poly[j + 1]]) for j in range(1, len(poly) - 1)]
    cells = head_cells(pts, tris)
    naka = shin(cells, SHIN_R * PX)
    out["頭面積"] = len(cells) / (PX * PX)
    out["芯の頭面積"] = len(naka) / (PX * PX)
    if naka:
        top, bottom = (max(c[1] for c in naka) + 1) / PX, min(c[1] for c in naka) / PX
        out["芯の頭高"] = top - bottom
        out["芯の頭高比"] = (top - bottom) / top
    else:
        out["芯の頭高"] = out["芯の頭高比"] = 0.0
    for name, (bones, axis) in GROUPS.items():
        out[name] = thickness(rig, v, bones, axis, k)
    return out


def hani(kijun, name, label=None):
    """基準の項目の（中心・下の端・上の端・差分の理由）。label が sabun の人物なら中心をずらす。"""
    item = kijun["komoku"].get(name)
    if item is None:
        return None
    mid, riyu = item["chushin"], ""
    for sa in kijun.get("sabun", []):
        if sa["hito"] == label and sa["komoku"] == name:
            mid, riyu = mid + sa["sa"], sa["riyu"]
    return mid, mid * (1 - item["haba"]), mid * (1 + item["haba"]), riyu


def hazure(kijun, name, value, label=None):
    """基準からの外れ。幅の中なら 0、外なら中心からの割合（上へ外れると正）。"""
    h = hani(kijun, name, label)
    if h is None or h[1] <= value <= h[2]:
        return 0.0
    return value / h[0] - 1


def hani_moji(kijun, name, h):
    """標準の行の 1 項目。合否に入れない項目（sanko）は中心だけを参考として出す。"""
    if name in kijun.get("sanko", ()):
        return f"{h[0]:.2f}（参考）"
    return f"{h[0]:.2f}（{h[1]:.2f}〜{h[2]:.2f}）"


def split_spec(text):
    """[札=]FBX@ImportScale を（札・パス・縮尺）へ。"""
    label, _, rest = text.rpartition("=")
    path, at, scale = rest.rpartition("@")
    if not at:
        raise SystemExit(f"実寸の基準と比べるには取り込みの縮尺が要る（FBX@ImportScale）: {text}")
    return label or path.split("characters/")[-1][:28], path, float(scale)


def kijun_gyo(key):
    """Skill 5 節の表の行。"""
    kijun = HYO[key]
    sanko = kijun.get("sanko", ())
    parts = [f"{name} {item['chushin']:.2f}（" + ("参考" if name in sanko else f"±{item['haba'] * 100:.0f}%") + "）" for name, item in kijun["komoku"].items()]
    return f"| {kijun['na']}（{kijun['tani']}） | {'、'.join(parts)} | {kijun['moto']} |"


def jissun_line(kijun, label, m, md):
    cells = []
    for name in JISSUN:
        d = 0.0 if name in kijun.get("sanko", ()) else hazure(kijun, name, m[name], label)
        cells.append(f"{m[name]:.2f}" + (f"（{d * 100:+.0f}%）" if d else ""))
    riyu = "; ".join(f"{sa['komoku']} {sa['sa']:+.2f} {sa['riyu']}" for sa in kijun.get("sabun", []) if sa["hito"] == label)
    if md:
        print(f"| {label} | " + " | ".join(cells) + f" | {m['頭高比']:.3f} | {m['芯の頭高比']:.3f} | {m['ImportScale']:.6f} |" + (f" {riyu} |" if riyu else ""))
    else:
        print(f"{label:12s} " + "  ".join(f"{n} {c}" for n, c in zip(JISSUN, cells)) + f"  頭高比 {m['頭高比']:.3f}  芯の頭高比 {m['芯の頭高比']:.3f}  ImportScale {m['ImportScale']:.6f}" + (f"  差分: {riyu}" if riyu else ""))


def jissun(key, specs, md):
    kijun = HYO[key]
    naka = {name: hani(kijun, name) for name in JISSUN}
    if md:
        print("| キャラ | " + " | ".join(JISSUN) + " | 頭高比 | 芯の頭高比 | ImportScale |")
        print("|---|" + "---|" * (len(JISSUN) + 3))
        print(f"| {kijun['na']} | " + " | ".join(hani_moji(kijun, n, h) if h else "" for n, h in naka.items()) + " | | | |")
    else:
        print(f"{kijun['na']}（{kijun['tani']}）: " + "  ".join(f"{n} {hani_moji(kijun, n, h)}" for n, h in naka.items() if h))
    for text in specs:
        label, path, scale = split_spec(text)
        jissun_line(kijun, label, measure_jissun(read(path), scale), md)


def kouho_jissun(key, text):
    """頭の倍率ごとの実寸。倍率は渡した FBX の頭に掛ける値（縮めた後の FBX を渡したら、そこからの倍率）。"""
    kijun = HYO[key]
    label, path, scale = split_spec(text)
    rig = read(path)
    print(f"{kijun['na']}: " + "  ".join(f"{n} {h[0]:.2f}（{h[1]:.2f}〜{h[2]:.2f}）" for n in JISSUN if (h := hani(kijun, n))))
    shita, ue = {}, {}
    for pct in range(100, 68, -2):
        m = measure_jissun(rig, scale, pct / 100)
        jissun_line(kijun, f"s={pct / 100:.2f}", m, False)
        for n in ATAMA:
            d = hazure(kijun, n, m[n])
            if d <= 0:
                shita.setdefault(n, pct / 100)
            if d < 0:
                ue.setdefault(n, pct / 100)
    komoku = [n for n in ATAMA if hani(kijun, n)]
    print("上の端より下になる最初の倍率: " + "  ".join(f"{n} {shita.get(n, '無し')}" for n in komoku))
    print("下の端を割る最初の倍率: " + "  ".join(f"{n} {ue.get(n, '無し')}" for n in komoku))
    print("芯の値は、団子が半径 0.45 の円より細くなる倍率で段になって下がる。図と一緒に読む")


def kensa():
    """Skill 5 節の表に、karada_kijun.json から作った行がそのままあるか。"""
    with open(os.path.join(HERE, "..", "SKILL.md"), encoding="utf-8") as f:
        skill = f.read()
    k = HYO["karma"]["atai"]
    want = [kijun_gyo(key) for key in HYO if "komoku" in HYO[key]]
    want += [f"| 頭高比（髪込みの頭の高さ ÷ 全高） | {k['頭高比']:.2f} |", f"| 頭面積（正面の塗りつぶし） | {k['頭面積']:.2f} |", f"| 胴・腕・脚の太さ | {k['胴']:.2f}・{k['腕']:.2f}・{k['脚']:.2f} |"]
    bad = [w for w in want if w not in skill]
    for w in bad:
        print("SKILL.md に無い:", w)
    print("NG" if bad else "ALL OK")
    return 1 if bad else 0


def main():
    args = sys.argv[1:]
    if not args:
        raise SystemExit(__doc__)
    if args[0] == "--kensa":
        raise SystemExit(kensa())
    key = None
    if "--kijun" in args:
        i = args.index("--kijun")
        key = args[i + 1]
        del args[i : i + 2]
        if key not in HYO:
            raise SystemExit(f"基準 {key} は karada_kijun.json に無い（{'・'.join(HYO)}）")
    if key and key != "karma":
        md = "--md" in args
        args = [a for a in args if a != "--md"]
        if args and args[0] == "--gyo":
            print(kijun_gyo(key))
        elif args and args[0] == "--kouho":
            kouho_jissun(key, args[1])
        else:
            jissun(key, args, md)
        return
    if args[0] == "--kouho":
        kouho(args[1])
        return
    print(f"基準（カルマ）               頭高比 {KIJUN['頭高比']:.3f}  頭面積 {KIJUN['頭面積']:.2f}  頭幅 {KIJUN['頭幅']:.2f}"
          f"  胴 {KIJUN['胴']:.2f}  腕 {KIJUN['腕']:.2f}  脚 {KIJUN['脚']:.2f}")
    for path in args:
        line(path.split("characters/")[-1][:28], measure(read(path)))


if __name__ == "__main__":
    main()
