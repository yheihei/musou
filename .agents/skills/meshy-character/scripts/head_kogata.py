#!/usr/bin/env python3
"""Meshy の FBX の頭だけを縮めた候補を作り、読み直して確かめる（標準ライブラリだけ）。head_end が無い体（アウン・アトザ）も扱う。
head_end の骨はあるがクラスタ（重みのある頂点）が無い体（於兎・孫市・弁天）は、骨の位置（Lcl・BindPose・アニメ）だけ動かし、クラスタの行列は飛ばす。

  python3 -I head_kogata.py build  SRC.fbx OUT.fbx 0.75
  python3 -I head_kogata.py verify SRC.fbx OUT.fbx 0.75

変える所:
  - Geometry の Vertices: p' = p + w*(s-1)*(p-pivot)（w は Head・head_end・headfront の重みの合計）
  - head_end・headfront の骨の位置: Lcl Translation、クラスタの TransformLink と Transform、
    BindPose の Matrix、AnimationCurveNode の既定値、AnimationCurve の値
"""

from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fbxbin  # noqa: E402

HEAD_BONES = ("Head", "head_end", "headfront")
MOVED_BONES = ("head_end", "headfront")


class Rig:
    def __init__(self, fbx):
        self.fbx = fbx
        self.objs = fbx.child(b"Objects")
        self.byid = {c.obj_id(): c for c in self.objs.children}
        self.geo = next(c for c in self.objs.children if c.name == b"Geometry")
        self.models = {c.obj_name(): c for c in self.objs.children if c.name == b"Model"}
        self.clusters = {c.obj_name(): c for c in self.objs.children if c.name == b"Deformer" and c.obj_class() == "Cluster"}
        self.pose = next(c for c in self.objs.children if c.name == b"Pose")
        self.links = [[p.value for p in c.props] for c in fbx.child(b"Connections").children]
        # 接続でクラスタの骨を確かめる
        for name, cl in self.clusters.items():
            bones = [l[1] for l in self.links if l[0] == b"OO" and l[2] == cl.obj_id() and self.byid[l[1]].name == b"Model"]
            if len(bones) != 1 or self.byid[bones[0]].obj_name() != name:
                raise ValueError(f"cluster {name} の骨が名前と違う: {bones}")

    def vertices(self):
        return self.geo.child(b"Vertices").props[0]

    def head_weight(self):
        vp = self.vertices()
        w = [0.0] * (vp.n // 3)
        for name in HEAD_BONES:
            cl = self.clusters.get(name)
            if cl is None:
                continue
            for i, wt in zip(cl.child(b"Indexes").props[0].values(), cl.child(b"Weights").props[0].values()):
                w[i] += wt
        return w

    def pivot(self):
        m = self.clusters["Head"].child(b"TransformLink").props[0].values()
        return (m[12], m[13], m[14])

    def pose_matrix(self, name):
        mid = self.models[name].obj_id()
        for pn in self.pose.all(b"PoseNode"):
            if pn.child(b"Node").props[0].value == mid:
                return pn.child(b"Matrix").props[0]
        raise KeyError(name)

    def lcl(self, name, what=b"Lcl Translation"):
        for pp in self.models[name].child(b"Properties70").children:
            if pp.props[0].value == what:
                return pp
        raise KeyError(what)

    def t_curve_node(self, name):
        mid = self.models[name].obj_id()
        out = [l[1] for l in self.links if l[0] == b"OP" and l[2] == mid and l[3] == b"Lcl Translation"]
        if len(out) != 1:
            raise ValueError(f"{name} の T の AnimationCurveNode が {len(out)} 個")
        return self.byid[out[0]]

    def curves_of(self, node):
        return [(self.byid[l[1]], l[3]) for l in self.links if l[0] == b"OP" and l[2] == node.obj_id()]


def mul3(m, v):
    """列優先の 4x4 の回転の部分を v に掛ける。"""
    return (
        m[0] * v[0] + m[4] * v[1] + m[8] * v[2],
        m[1] * v[0] + m[5] * v[1] + m[9] * v[2],
        m[2] * v[0] + m[6] * v[1] + m[10] * v[2],
    )


def mat_mul(a, b):
    out = [0.0] * 16
    for c in range(4):
        for r in range(4):
            out[c * 4 + r] = sum(a[k * 4 + r] * b[c * 4 + k] for k in range(4))
    return out


def build(src, out, s):
    fbx = fbxbin.read(src)
    rig = Rig(fbx)
    w = rig.head_weight()
    pv = rig.pivot()

    # 頂点
    vp = rig.vertices()
    v = vp.values()
    k = s - 1.0
    changed = 0
    for i, wi in enumerate(w):
        if wi == 0.0:
            continue
        changed += 1
        for a in range(3):
            v[i * 3 + a] += wi * k * (v[i * 3 + a] - pv[a])
    vp.set_values(v)

    # Head より先の骨
    for name in [b for b in MOVED_BONES if b in rig.models]:
        # Lcl Translation（Head の子なので、そのまま s 倍で pivot へ寄る）
        pp = rig.lcl(name)
        for a in (4, 5, 6):
            pp.props[a].value *= s

        cl = rig.clusters.get(name)
        if cl is not None:
            tl = cl.child(b"TransformLink").props[0]
            m = tl.values()
            old_t = (m[12], m[13], m[14])
            new_t = tuple(pv[a] + s * (old_t[a] - pv[a]) for a in range(3))
            for a in range(3):
                m[12 + a] = new_t[a]
            tl.set_values(m)

            # Transform はファイルの中では骨の空間（TransformLink の逆 × メッシュの行列）
            tr = cl.child(b"Transform").props[0]
            mi = tr.values()
            delta = tuple(new_t[a] - old_t[a] for a in range(3))
            dr = mul3(mi, delta)
            for a in range(3):
                mi[12 + a] -= dr[a]
            tr.set_values(mi)
        else:
            print(f"{name}: クラスタなし。Lcl・BindPose・アニメの値だけ動かす")

        # BindPose の行列
        pm = rig.pose_matrix(name)
        pmv = pm.values()
        for a in range(3):
            pmv[12 + a] = pv[a] + s * (pmv[12 + a] - pv[a])
        pm.set_values(pmv)

        # アニメーションの値（2 キーの定数）
        node = rig.t_curve_node(name)
        for pp2 in node.child(b"Properties70").children:
            if pp2.props[0].value in (b"d|X", b"d|Y", b"d|Z"):
                pp2.props[4].value *= s
        for curve, _ in rig.curves_of(node):
            kv = curve.child(b"KeyValueFloat").props[0]
            kv.set_values([x * s for x in kv.values()])

    data = fbxbin.write_bytes(fbx)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    src_real = os.path.realpath(src)
    if os.path.realpath(out) == src_real:
        raise SystemExit("元のファイルへは書かない")
    with open(out, "wb") as f:
        f.write(data)
    print(f"wrote {out} {len(data)} bytes, 動かした頂点 {changed} / {len(w)}, pivot {pv}")


def walk_diff(a, b, path, out):
    """2 つの節を並べて歩き、中身の違う節の道を集める。形が違えば例外。"""
    if a.name != b.name or len(a.children) != len(b.children) or len(a.props) != len(b.props) or a.has_null != b.has_null:
        raise ValueError(f"形が違う {path}/{a.name!r} {b.name!r}")
    for pa, pb in zip(a.props, b.props):
        if pa.code != pb.code:
            raise ValueError(f"型が違う {path}/{a.name!r}")
    if any(pa.to_bytes() != pb.to_bytes() for pa, pb in zip(a.props, b.props)):
        out.append((path + "/" + a.name.decode(), a, b))
    for ca, cb in zip(a.children, b.children):
        walk_diff(ca, cb, path + "/" + a.name.decode() + _label(a), out)


def _label(n):
    if len(n.props) >= 2 and n.props[1].code == b"S":
        return "[" + n.obj_name() + "]"
    return ""


def euler_matrix(r, t, sc):
    """FBX の既定の順（eEulerXYZ: R = Rz*Ry*Rx）で局所の行列を組む（列優先）。"""
    rx, ry, rz = [math.radians(x) for x in r]
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    m00 = cz * cy
    m01 = cz * sy * sx - sz * cx
    m02 = cz * sy * cx + sz * sx
    m10 = sz * cy
    m11 = sz * sy * sx + cz * cx
    m12 = sz * sy * cx - cz * sx
    m20 = -sy
    m21 = cy * sx
    m22 = cy * cx
    return [
        m00 * sc[0], m10 * sc[0], m20 * sc[0], 0.0,
        m01 * sc[1], m11 * sc[1], m21 * sc[1], 0.0,
        m02 * sc[2], m12 * sc[2], m22 * sc[2], 0.0,
        t[0], t[1], t[2], 1.0,
    ]


def world_of(rig, name):
    node = rig.models[name]
    get = lambda what: tuple(rig.lcl(name, what).props[a].value for a in (4, 5, 6))
    local = euler_matrix(get(b"Lcl Rotation"), get(b"Lcl Translation"), get(b"Lcl Scaling"))
    parents = [
        l[2]
        for l in rig.links
        if l[0] == b"OO" and l[1] == node.obj_id() and (l[2] == 0 or rig.byid[l[2]].name == b"Model")
    ]
    if len(parents) != 1:
        raise ValueError(name)
    if parents[0] == 0:
        return local
    return mat_mul(world_of(rig, rig.byid[parents[0]].obj_name()), local)


def verify(src, out, s):
    a = fbxbin.read(src)
    b = fbxbin.read(out)
    ra, rb = Rig(a), Rig(b)
    ok = True

    def check(cond, msg):
        nonlocal ok
        print(("OK  " if cond else "NG  ") + msg)
        ok = ok and cond

    # 1. 違う節はこの一覧のものだけ
    diffs = []
    if len(a.children) != len(b.children):
        raise ValueError("top")
    for ca, cb in zip(a.children, b.children):
        walk_diff(ca, cb, "", diffs)
    allowed = 0
    names = []
    for path, na, nb in diffs:
        names.append(path)
    print("違う節:", len(names))
    for p in names:
        print("    ", p)
    want_suffix = {
        "Vertices": 1,
    }
    n_vert = sum(1 for p in names if p.endswith("/Vertices"))
    n_tl = sum(1 for p in names if p.endswith("/TransformLink"))
    n_tr = sum(1 for p in names if p.endswith("/Transform"))
    n_pm = sum(1 for p in names if p.endswith("/Matrix"))
    n_lcl = sum(1 for p in names if p.endswith("/P") and "[head" in p and "Model" in p)
    n_cn = sum(1 for p in names if p.endswith("/P") and "AnimationCurveNode" in p)
    n_kv = sum(1 for p in names if p.endswith("/KeyValueFloat"))
    n_cl = sum(1 for nm in MOVED_BONES if nm in rb.clusters)  # クラスタのある骨の数だけ TransformLink・Transform が変わる
    check(n_vert == 1 and n_tl == n_cl and n_tr == n_cl and n_pm == 2 and n_lcl == 2 and n_cn == 6 and n_kv == 6 and len(names) == 1 + n_cl + n_cl + 2 + 2 + 6 + 6,
          f"違う節は Vertices 1・TransformLink {n_cl}・Transform {n_cl}・Matrix 2・Lcl 2・CurveNode 6・Curve 6 だけ（{len(names)} 個）")

    # 2. 数
    va, vb = ra.vertices().values(), rb.vertices().values()
    check(len(va) == len(vb), f"頂点数 {len(va)//3} = {len(vb)//3}")
    pa, pb = ra.geo.child(b"PolygonVertexIndex").props[0], rb.geo.child(b"PolygonVertexIndex").props[0]
    check(pa.raw == pb.raw, f"面の配列がバイト単位で同じ（{sum(1 for x in pb.values() if x < 0)} 面）")
    check(len(ra.clusters) == len(rb.clusters), f"クラスタ数 {len(ra.clusters)} = {len(rb.clusters)}")
    for name in ra.clusters:
        for key in (b"Indexes", b"Weights"):
            if ra.clusters[name].child(key).props[0].raw != rb.clusters[name].child(key).props[0].raw:
                check(False, f"{name} の {key} が違う")
    check(True, "全クラスタの Indexes と Weights はバイト単位で同じ")

    # 3. 頂点
    w = ra.head_weight()
    pv = ra.pivot()
    k = s - 1.0
    moved_zero = 0
    worst = 0.0
    n0 = 0
    for i, wi in enumerate(w):
        for c in range(3):
            if wi == 0.0:
                n0 += 1
                if va[i * 3 + c] != vb[i * 3 + c]:
                    moved_zero += 1
            else:
                e = va[i * 3 + c] + wi * k * (va[i * 3 + c] - pv[c])
                worst = max(worst, abs(e - vb[i * 3 + c]))
    check(moved_zero == 0, f"頭と無関係な {n0 // 3} 頂点の座標は元と完全に同じ")
    check(worst < 1e-9, f"頭の重みのある頂点は式どおり（最大の誤差 {worst:.2e}）")

    # 4. 高さの比
    def ratios(vv):
        n = len(vv) // 3
        ys = vv[1::3]
        H = max(ys) - min(ys)
        sel = [i for i in range(n) if w[i] > 0.5]
        hx = [vv[i * 3] for i in sel]
        hy = [vv[i * 3 + 1] for i in sel]
        hz = [vv[i * 3 + 2] for i in sel]
        return H, (max(hy) - min(hy)) / H, (max(hx) - min(hx)) / H, (max(hz) - min(hz)) / H

    Ha, ra_h, ra_w, ra_d = ratios(va)
    Hb, rb_h, rb_w, rb_d = ratios(vb)
    print(f"元   身長 {Ha:.3f}  頭高/身長 {ra_h:.4f}  頭幅/身長 {ra_w:.4f}  頭奥/身長 {ra_d:.4f}")
    print(f"候補 身長 {Hb:.3f}  頭高/身長 {rb_h:.4f}  頭幅/身長 {rb_w:.4f}  頭奥/身長 {rb_d:.4f}")
    check(rb_h < ra_h if s < 1 else rb_h >= ra_h, "頭高/身長が倍率の向きに変わった")

    # 5. 骨: 親からたどった世界の行列と、書いた TransformLink・Transform・BindPose がそろう
    for name in MOVED_BONES + ("Head",):
        if name not in rb.clusters:
            pm = list(rb.pose_matrix(name).values())
            om = list(ra.pose_matrix(name).values())
            wm = world_of(rb, name)
            d_chain = max(abs(pm[12 + c] - wm[12 + c]) for c in range(3))
            d_rot = max(abs(pm[c] - om[c]) for c in range(12))
            want = [pv[c] + s * (om[12 + c] - pv[c]) for c in range(3)]
            d_want = max(abs(pm[12 + c] - want[c]) for c in range(3))
            print(f"     {name}（クラスタなし）: BindPose の位置 ({pm[12]:.4f}, {pm[13]:.4f}, {pm[14]:.4f}) 親からの計算との差 {d_chain:.1e}, pivot へ s 倍で寄せた位置との差 {d_want:.1e}, 回転の変化 {d_rot:.1e}")
            check(d_chain < 1e-3 and d_want < 1e-9 and d_rot == 0, f"{name} の行列がそろう（クラスタなし）")
            continue
        cl = rb.clusters[name]
        tl = list(cl.child(b"TransformLink").props[0].values())
        tr = list(cl.child(b"Transform").props[0].values())
        pm = list(rb.pose_matrix(name).values())
        wm = world_of(rb, name)
        d_chain = max(abs(tl[12 + c] - wm[12 + c]) for c in range(3))
        d_pose = max(abs(tl[12 + c] - pm[12 + c]) for c in range(3))
        prod = mat_mul(tl, tr)
        ident = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
        d_id = max(abs(prod[c] - ident[c]) for c in range(16))
        ol = list(ra.clusters[name].child(b"TransformLink").props[0].values())
        oprod = mat_mul(ol, list(ra.clusters[name].child(b"Transform").props[0].values()))
        d_id0 = max(abs(oprod[c] - ident[c]) for c in range(16))
        d_rot = max(abs(tl[c] - ol[c]) for c in range(12))
        print(f"     {name}: 位置 ({tl[12]:.4f}, {tl[13]:.4f}, {tl[14]:.4f}) 親からの計算との差 {d_chain:.1e}, BindPose との差 {d_pose:.1e}, Link*Transform と単位行列の差 {d_id:.1e}（元は {d_id0:.1e}）, 回転の変化 {d_rot:.1e}")
        check(d_chain < 1e-3 and d_pose < 1e-3 and d_id < max(1e-3, d_id0 * 2) and d_rot == 0, f"{name} の行列がそろう")
    for name in MOVED_BONES:
        node = rb.t_curve_node(name)
        lcl = [rb.lcl(name).props[a].value for a in (4, 5, 6)]
        vals = {pp.props[0].value: pp.props[4].value for pp in node.child(b"Properties70").children}
        cur = [(l, list(c.child(b"KeyValueFloat").props[0].values())) for c, l in rb.curves_of(node)]
        d = max(abs(vals[b"d|" + ax] - lcl[i]) for i, ax in enumerate((b"X", b"Y", b"Z")))
        d2 = 0.0
        for l, vs in cur:
            i = {b"d|X": 0, b"d|Y": 1, b"d|Z": 2}[l]
            for x in vs:
                d2 = max(d2, abs(x - lcl[i]))
        check(d < 1e-5 and d2 < 1e-5, f"{name} のアニメの値が Lcl と同じ（差 {max(d, d2):.1e}）")

    # 6. そのほかの大きな配列
    ga, gb = ra.geo, rb.geo
    for key, kid in ((b"LayerElementNormal", b"Normals"), (b"LayerElementUV", b"UV"), (b"LayerElementUV", b"UVIndex")):
        same = ga.child(key).child(kid).props[0].raw == gb.child(key).child(kid).props[0].raw
        check(same, f"{kid.decode()} はバイト単位で同じ")
    va_c = next(c for c in ra.objs.children if c.name == b"Video").child(b"Content").props[0].value
    vb_c = next(c for c in rb.objs.children if c.name == b"Video").child(b"Content").props[0].value
    check(va_c == vb_c, f"埋め込みのテクスチャはバイト単位で同じ（{len(va_c)} bytes）")

    # 7. 書いたものをもう一度書いて同じか（end offset が読みと書きで一致）
    with open(out, "rb") as f:
        raw = f.read()
    check(fbxbin.write_bytes(b) == raw, f"読み直して書くとバイト単位で同じ（{len(raw)} bytes）")
    return ok


def main():
    cmd, src, out, s = sys.argv[1], os.path.expanduser(sys.argv[2]), os.path.expanduser(sys.argv[3]), float(sys.argv[4])
    if cmd == "build":
        build(src, out, s)
    else:
        print("ALL OK" if verify(src, out, s) else "FAILED")


if __name__ == "__main__":
    main()
