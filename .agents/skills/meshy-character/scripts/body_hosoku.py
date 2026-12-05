#!/usr/bin/env python3
"""骨を動かさず、胴と手足の頂点を骨の軸へ寄せて体を細くする（Bone は拡大できないので頂点を変える。標準ライブラリだけ）。

  python3 -I body_hosoku.py SRC.fbx OUT.fbx 胴 手足 [首 手 [脚]]

1 より大きい値で太くなる。脚を書くと、手足の値は肩と腕だけに掛かり、脚には脚の値が掛かる。

p' = p + Σ w_j (k_j - 1) * (p から骨 j の軸までの垂線)。軸は骨から次の骨への直線で、長さの向きには動かさない。
頭と足は動かさない（足は裏が持ち上がると身長が変わる）。身長・骨・重み・面・UV・テクスチャは元のまま。変えるのは Vertices だけ。
"""
from __future__ import annotations
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fbxbin  # noqa: E402

AXIS = {
    "Hips": ("Hips", "Spine02"), "Spine": ("Hips", "Spine02"), "Spine01": ("Hips", "Spine02"), "Spine02": ("Hips", "Spine02"),
    "neck": ("neck", "Head"),
    "LeftShoulder": ("LeftShoulder", "LeftArm"), "RightShoulder": ("RightShoulder", "RightArm"),
    "LeftArm": ("LeftArm", "LeftForeArm"), "RightArm": ("RightArm", "RightForeArm"),
    "LeftForeArm": ("LeftForeArm", "LeftHand"), "RightForeArm": ("RightForeArm", "RightHand"),
    "LeftHand": ("LeftForeArm", "LeftHand"), "RightHand": ("RightForeArm", "RightHand"),
    "LeftUpLeg": ("LeftUpLeg", "LeftLeg"), "RightUpLeg": ("RightUpLeg", "RightLeg"),
    "LeftLeg": ("LeftLeg", "LeftFoot"), "RightLeg": ("RightLeg", "RightFoot"),
}
GROUP = {"Hips": "do", "Spine": "do", "Spine01": "do", "Spine02": "do", "neck": "kubi", "LeftHand": "te", "RightHand": "te"}
GROUP.update({name: "ashi" for name in ("LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg")})


def build(src, out, do, limb, kubi, te, ashi=None):
    fbx = fbxbin.read(src)
    objs = fbx.child(b"Objects")
    geo = next(c for c in objs.children if c.name == b"Geometry")
    clusters = {c.obj_name(): c for c in objs.children if c.name == b"Deformer" and c.obj_class() == "Cluster"}
    pos = {}
    for name, cl in clusters.items():
        m = cl.child(b"TransformLink").props[0].values()
        pos[name] = (m[12], m[13], m[14])
    k_of = {"do": do, "limb": limb, "kubi": kubi, "te": te, "ashi": limb if ashi is None else ashi}
    vp = geo.child(b"Vertices").props[0]
    v = vp.values()
    base = list(v)
    moved = set()
    for name, (a, b) in AXIS.items():
        k = k_of[GROUP.get(name, "limb")]
        if k == 1.0 or name not in clusters:
            continue
        pa, pb = pos[a], pos[b]
        d = tuple(pb[i] - pa[i] for i in range(3))
        dd = sum(x * x for x in d)
        cl = clusters[name]
        for i, wt in zip(cl.child(b"Indexes").props[0].values(), cl.child(b"Weights").props[0].values()):
            if wt == 0.0:
                continue
            p = base[i * 3 : i * 3 + 3]
            t = sum((p[j] - pa[j]) * d[j] for j in range(3)) / dd
            for j in range(3):
                c = pa[j] + t * d[j]
                v[i * 3 + j] += wt * (k - 1.0) * (p[j] - c)
            moved.add(i)
    vp.set_values(v)
    ys0, ys1 = base[1::3], v[1::3]
    print(f"動かした頂点 {len(moved)} / {len(v)//3}、高さ {max(ys0)-min(ys0):.2f} → {max(ys1)-min(ys1):.2f}、幅 {max(base[0::3])-min(base[0::3]):.2f} → {max(v[0::3])-min(v[0::3]):.2f}、奥 {max(base[2::3])-min(base[2::3]):.2f} → {max(v[2::3])-min(v[2::3]):.2f}")
    data = fbxbin.write_bytes(fbx)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if os.path.realpath(out) == os.path.realpath(src):
        raise SystemExit("元のファイルへは書かない")
    with open(out, "wb") as f:
        f.write(data)


if __name__ == "__main__":
    a = sys.argv
    do, limb = float(a[3]), float(a[4])
    kubi = float(a[5]) if len(a) > 5 else 1.0
    te = float(a[6]) if len(a) > 6 else 1.0
    ashi = float(a[7]) if len(a) > 7 else None
    build(os.path.expanduser(a[1]), os.path.expanduser(a[2]), do, limb, kubi, te, ashi)
