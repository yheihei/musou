#!/usr/bin/env python3
"""骨の体の FBX を全高 5 スタッドで測り、基準のカルマと比べる。頭の倍率の候補も出す（標準ライブラリだけ）。

  python3 -I karada_kijun.py FBX [FBX...]     測って基準と並べる
  python3 -I karada_kijun.py --kouho FBX      頭の倍率ごとの値と、基準に入る倍率を出す

値はどれも全高 5 にそろえたときのスタッド。頭は Head・head_end・headfront の重みが 0.5 を超える頂点。
面積は正面から見た頭の塗りつぶしの広さで、とがった髪のすき間を数えない（幅と高さだけでは頭巾の丸い頭の大きさが出ない）。
太さは骨の軸から頂点までの平均の距離の 2 倍。
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fbxbin  # noqa: E402

HEAD_BONES = ("Head", "head_end", "headfront")
GROUPS = {
    "胴": (("Hips", "Spine", "Spine01", "Spine02"), ("Hips", "Spine02")),
    "腕": (("LeftArm", "LeftForeArm"), ("LeftArm", "LeftHand")),
    "脚": (("LeftUpLeg", "LeftLeg"), ("LeftUpLeg", "LeftFoot")),
}
PX = 50  # 面積を数える 1 スタッドあたりのマス
# 基準（2026-11-03 のカルマ。頭 0.60・胴 0.78・手足 0.70 の characters/karma/head_kogata/s060_h75/rig.fbx）
KIJUN = {"頭高比": 0.400, "頭面積": 2.52, "頭幅": 1.56, "胴": 0.97, "腕": 0.39, "脚": 0.63}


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


def head_area(pts, tris):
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
    return len(seen) / (PX * PX)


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


def main():
    args = sys.argv[1:]
    if not args:
        raise SystemExit(__doc__)
    if args[0] == "--kouho":
        kouho(args[1])
        return
    print(f"基準（カルマ）               頭高比 {KIJUN['頭高比']:.3f}  頭面積 {KIJUN['頭面積']:.2f}  頭幅 {KIJUN['頭幅']:.2f}"
          f"  胴 {KIJUN['胴']:.2f}  腕 {KIJUN['腕']:.2f}  脚 {KIJUN['脚']:.2f}")
    for path in args:
        line(path.split("characters/")[-1][:28], measure(read(path)))


if __name__ == "__main__":
    main()
