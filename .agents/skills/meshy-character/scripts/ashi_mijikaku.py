#!/usr/bin/env python3
"""脚の骨（腿とすね）を k 倍に縮めて頭身を下げる（Bone は拡大できないので FBX を作り直す。標準ライブラリだけ）。

  python3 -I ashi_mijikaku.py SRC.fbx OUT.fbx k

股の関節は動かさない。膝は股から k 倍、足首は膝から k 倍の所へ移り、足と爪先はそのまま足首についていく（回転は変えない）。
頂点は骨の重みで同じ動きを混ぜる（腿は股から先だけ、すねは膝から足首までを骨の向きへ k 倍）。面・重み・UV・テクスチャは元のまま。
変えるのは Vertices と、膝・足首・爪先の骨の位置（Lcl Translation・TransformLink・Transform・BindPose・アニメーションの値）。
目の高さを保つと全身が拡大されるので、頭・胴・腕は太く大きく見えるようになる。
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fbxbin  # noqa: E402
import head_kogata as hk  # noqa: E402

SIDES = ("Left", "Right")


def sub(a, b):
    return tuple(a[i] - b[i] for i in range(3))


def link_pos(rig, name):
    m = rig.clusters[name].child(b"TransformLink").props[0].values()
    return (m[12], m[13], m[14])


def children_of(rig, name):
    mid = rig.models[name].obj_id()
    return [rig.byid[l[1]].obj_name() for l in rig.links if l[0] == b"OO" and l[2] == mid and rig.byid[l[1]].name == b"Model"]


def descendants(rig, name):
    out = []
    for c in children_of(rig, name):
        out += [c] + descendants(rig, c)
    return out


def move_bone(rig, name, delta):
    """骨の世界の位置を delta だけ動かす（回転は変えない）。"""
    cl = rig.clusters.get(name)
    if cl is not None:
        tl = cl.child(b"TransformLink").props[0]
        m = tl.values()
        for a in range(3):
            m[12 + a] += delta[a]
        tl.set_values(m)
        tr = cl.child(b"Transform").props[0]
        mi = tr.values()
        dr = hk.mul3(mi, delta)
        for a in range(3):
            mi[12 + a] -= dr[a]
        tr.set_values(mi)
    try:
        pm = rig.pose_matrix(name)
    except KeyError:
        return
    pmv = pm.values()
    for a in range(3):
        pmv[12 + a] += delta[a]
    pm.set_values(pmv)


def scale_local(rig, name, k):
    """親からの位置（Lcl Translation と、そのアニメーションの値）を k 倍にする。"""
    pp = rig.lcl(name)
    for a in (4, 5, 6):
        pp.props[a].value *= k
    try:
        node = rig.t_curve_node(name)
    except ValueError:
        return
    for pp2 in node.child(b"Properties70").children:
        if pp2.props[0].value in (b"d|X", b"d|Y", b"d|Z"):
            pp2.props[4].value *= k
    for curve, _ in rig.curves_of(node):
        kv = curve.child(b"KeyValueFloat").props[0]
        kv.set_values([x * k for x in kv.values()])


def build(src, out, k):
    fbx = fbxbin.read(src)
    rig = hk.Rig(fbx)
    vp = rig.vertices()
    v = vp.values()
    base = list(v)
    n = len(v) // 3
    add = [0.0] * len(v)
    for side in SIDES:
        up, leg, foot = f"{side}UpLeg", f"{side}Leg", f"{side}Foot"
        hip, knee, ankle = link_pos(rig, up), link_pos(rig, leg), link_pos(rig, foot)
        d1, d2 = sub(knee, hip), sub(ankle, knee)
        l1, l2 = sum(x * x for x in d1) ** 0.5, sum(x * x for x in d2) ** 0.5
        u1, u2 = tuple(x / l1 for x in d1), tuple(x / l2 for x in d2)
        dk = tuple((k - 1.0) * x for x in d1)  # 膝の動き
        da = tuple(dk[i] + (k - 1.0) * d2[i] for i in range(3))  # 足首から先の動き

        def shift(bone, p):
            if bone == up:
                t = min(max(sum((p[i] - hip[i]) * u1[i] for i in range(3)), 0.0), l1)
                return tuple((k - 1.0) * t * u1[i] for i in range(3))
            if bone == leg:
                t = min(sum((p[i] - knee[i]) * u2[i] for i in range(3)), l2)
                return tuple(dk[i] + (k - 1.0) * t * u2[i] for i in range(3))
            return da

        saki = [foot] + descendants(rig, foot)
        for bone in [up, leg] + saki:
            cl = rig.clusters.get(bone)
            if cl is None:
                continue
            for i, wt in zip(cl.child(b"Indexes").props[0].values(), cl.child(b"Weights").props[0].values()):
                if wt == 0.0:
                    continue
                s = shift(bone, base[i * 3 : i * 3 + 3])
                for a in range(3):
                    add[i * 3 + a] += wt * s[a]
        scale_local(rig, leg, k)
        scale_local(rig, foot, k)
        move_bone(rig, leg, dk)
        for bone in saki:
            move_bone(rig, bone, da)
    for i in range(len(v)):
        v[i] += add[i]
    vp.set_values(v)
    moved = sum(1 for i in range(n) if any(add[i * 3 + a] for a in range(3)))
    ys0, ys1 = base[1::3], v[1::3]
    print(f"動かした頂点 {moved} / {n}、高さ {max(ys0) - min(ys0):.2f} → {max(ys1) - min(ys1):.2f}、足の裏 {min(ys0):.2f} → {min(ys1):.2f}")
    # 親からたどった骨の位置と、書いた TransformLink がそろうこと
    worst = 0.0
    for name, cl in rig.clusters.items():
        w = hk.world_of(rig, name)
        m = cl.child(b"TransformLink").props[0].values()
        worst = max(worst, max(abs(w[12 + a] - m[12 + a]) for a in range(3)))
    print(f"骨の位置（親からの計算と TransformLink の差の最大） {worst:.1e}")
    if worst > 1e-3:
        raise SystemExit("骨の位置がそろわない")
    data = fbxbin.write_bytes(fbx)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if os.path.realpath(out) == os.path.realpath(src):
        raise SystemExit("元のファイルへは書かない")
    with open(out, "wb") as f:
        f.write(data)


if __name__ == "__main__":
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    build(os.path.expanduser(sys.argv[1]), os.path.expanduser(sys.argv[2]), float(sys.argv[3]))
