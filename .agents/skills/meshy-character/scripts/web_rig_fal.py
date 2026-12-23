#!/usr/bin/env python3
"""Meshy の画面（ワークスペースのアニメーション化）のリグの FBX を、fal の Meshy のリグと同じ骨組みに組み直す（標準ライブラリだけ）。

公開済みのモーション・Ugoki の表・型紙・この Skill の道具は、どれも fal のリグの骨組み（22 本 + head_end・headfront、
単位 cm、Armature が X 軸まわりに -90 度、骨の軸まわりの向き）を前提にしている。画面のリグは名前とつながりは同じで、骨の Y 軸が子を
向くのも同じだが、軸まわりの向き（腕で約 90 度、脚で 180 度）・単位（m）・Armature の向きが違い、指と髪の骨が足される。
そのまま型紙にするとモーションがねじれる。

そこで、fal のリグの体（台。既定は刃）を器にして、中身だけを画面のリグの物に入れ替える。

  - メッシュ（頂点・面・法線・UV）と絵: 画面のリグの物。頂点は高さ 170（fal の --height 1.7）に直す
  - 骨の位置: 画面のリグの位置
  - 骨の向き: 台の同じ名前の骨の向きを、Y 軸が子の骨を向くよう最小の回転で向け直す（軸まわりの向きは台のまま）。
    手と頭は画面のリグの Y 軸へ、つま先は台の向きのまま
  - 重み: 画面のリグの物。台に無い骨（指・髪・裾など）の重みは、名前のある一番近い親の骨へ足す
  - 画面のリグにつま先の骨が無い時（#598。2026-12-23 のネムは足首で終わっていた）は、足の頂点から補う。位置は床の高さで、
    足首から靴の先までの TSUMASAKI の所。そこから先の足の重みを、幅 TSUMASAKI_HABA でなだらかにつま先へ移す
  - head_end は頭の頂点のいちばん上、headfront は頭の骨の前。どちらも重みは持たない（クラスタを消す）

使い方: python3 -I web_rig_fal.py [--kata] <画面のリグの FBX> <書く FBX> [台の FBX（既定 ~/musou-work/characters/jin/rig.rigged_character_fbx.fbx）]
          --kata … 肩の骨の付け根を、腕の付け根との長さを保ったまま、台と同じ傾きになる所へ動かす。画面のリグの肩が下がって
          付いていて（#598 のネムは 29 度）、公開済みのモーションで腕の向きがずれる時に付ける
        python3 -I web_rig_fal.py --kurabe <FBX> <比べる FBX>   … 2 つの骨組みの、骨ごとの軸の開き（度）と位置の差を出す
        python3 -I web_rig_fal.py --glb <画面のリグの GLB> <組み直した FBX> <書く GLB>   … GLB の頂点を FBX の位置（m）に合わせる。
          karada_narabi.py・me_takasa.py・render_glb.py が色を読む rig.rigged_character_glb.glb にする
"""

from __future__ import annotations

import json
import math
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fbxbin  # noqa: E402

DAI = Path.home() / "musou-work/characters/jin/rig.rigged_character_fbx.fbx"
TAKASA = 170.0
# 骨の Y 軸が向く子
KO = {
    "Hips": "Spine02",
    "Spine02": "Spine01",
    "Spine01": "Spine",
    "Spine": "neck",
    "neck": "Head",
    **{f"{s}{a}": f"{s}{b}" for s in ("Left", "Right") for a, b in (
        ("Shoulder", "Arm"), ("Arm", "ForeArm"), ("ForeArm", "Hand"), ("UpLeg", "Leg"), ("Leg", "Foot"), ("Foot", "ToeBase"))},
}
# 子の無い骨のうち、画面のリグの Y 軸へ向けるもの
SAKI = ("LeftHand", "RightHand", "Head")
KAZARI = ("head_end", "headfront")
# つま先の骨を補う時の、足首から靴の先までの割合と、重みを移す帯の幅（高さ 170 の単位）
TSUMASAKI = 0.6
TSUMASAKI_HABA = 5.0


# 4x4 は列優先の 16 個（FBX の行列と同じ並び）。(行 r, 列 c) は m[4*c + r]
def mul(a, b):
    return [sum(a[4 * k + r] * b[4 * c + k] for k in range(4)) for c in range(4) for r in range(4)]


def inv_rigid(m):
    out = [0.0] * 16
    for r in range(3):
        for c in range(3):
            out[4 * c + r] = m[4 * r + c]
        out[12 + r] = -sum(m[4 * r + k] * m[12 + k] for k in range(3))
    out[15] = 1.0
    return out


def trs(t, rdeg, s):
    rx, ry, rz = (math.radians(x) for x in rdeg)
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    rot = [
        [cy * cz, sx * sy * cz - cx * sz, cx * sy * cz + sx * sz],
        [cy * sz, sx * sy * sz + cx * cz, cx * sy * sz - sx * cz],
        [-sy, sx * cy, cx * cy],
    ]
    m = [0.0] * 16
    for r in range(3):
        for c in range(3):
            m[4 * c + r] = rot[r][c] * s[c]
    m[12:15] = list(t)
    m[15] = 1.0
    return m


def euler_xyz(m):
    ry = math.asin(-max(-1.0, min(1.0, m[2])))
    return [math.degrees(math.atan2(m[6], m[10])), math.degrees(ry), math.degrees(math.atan2(m[1], m[0]))]


def norm(v):
    n = math.sqrt(sum(x * x for x in v))
    return [x / n for x in v]


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def rmin(a, b):
    """単位ベクトル a を b へ向ける最小の回転（3x3、行優先）。"""
    v = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
    k = [[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]
    f = 1.0 / (1.0 + dot(a, b))
    return [
        [(1.0 if i == j else 0.0) + k[i][j] + f * sum(k[i][q] * k[q][j] for q in range(3)) for j in range(3)]
        for i in range(3)
    ]


def rot_apply(r3, m):
    out = list(m)
    for c in range(3):
        for r in range(3):
            out[4 * c + r] = sum(r3[r][k] * m[4 * c + k] for k in range(3))
    return out


def props70(o):
    return {pr.props[0].value: pr for pr in o.child(b"Properties70").children}


def vec3(pr):
    return [pr.props[4 + i].value for i in range(3)]


def set_vec3(pr, v):
    for i in range(3):
        pr.props[4 + i].value = float(v[i])


class Rig:
    def __init__(self, path):
        self.f = fbxbin.read(path)
        self.objs = self.f.child(b"Objects")
        self.conns = self.f.child(b"Connections")
        kids = self.objs.children
        self.models = {o.obj_id(): o for o in kids if o.name == b"Model"}
        self.by_name = {o.obj_name(): i for i, o in self.models.items()}
        defs = {o.obj_id(): o for o in kids if o.name == b"Deformer"}
        self.parent, self.cluster = {}, {}
        for c in self.conns.children:
            v = [p.value for p in c.props]
            if v[0] != b"OO" or v[1] not in self.models:
                continue
            nm = self.models[v[1]].obj_name()
            if v[2] in self.models:
                self.parent[nm] = self.models[v[2]].obj_name()
            elif v[2] in defs and defs[v[2]].obj_class() == "Cluster":
                self.cluster[nm] = defs[v[2]]
        self.geo = [o for o in kids if o.name == b"Geometry"][0]
        self.verts = list(self.geo.child(b"Vertices").props[0].values())

    def bones(self):
        return [o.obj_name() for o in self.models.values() if o.obj_class() == "LimbNode"]

    def local(self, nm):
        p = props70(self.models[self.by_name[nm]])
        s = vec3(p[b"Lcl Scaling"]) if b"Lcl Scaling" in p else [1, 1, 1]
        t = vec3(p[b"Lcl Translation"]) if b"Lcl Translation" in p else [0, 0, 0]
        r = vec3(p[b"Lcl Rotation"]) if b"Lcl Rotation" in p else [0, 0, 0]
        return trs(t, r, s)

    def globals(self):
        out = {}

        def get(nm):
            if nm not in out:
                par = self.parent.get(nm)
                out[nm] = mul(get(par), self.local(nm)) if par else self.local(nm)
            return out[nm]

        for nm in self.by_name:
            get(nm)
        return out

    def weights(self, nm):
        cl = self.cluster.get(nm)
        if cl is None or cl.child(b"Indexes") is None:
            return {}
        return dict(zip(cl.child(b"Indexes").props[0].values(), cl.child(b"Weights").props[0].values()))


def kumu(web_path, dst, dai_path, kata=False):
    dai, web = Rig(dai_path), Rig(web_path)
    G0, W = dai.globals(), web.globals()
    names = [n for n in dai.bones() if n not in KAZARI]
    nai = [n for n in names if n not in W]
    assert all(n.endswith("ToeBase") for n in nai), f"画面のリグに無い骨: {nai}"

    ys = web.verts[1::3]
    s, y0 = TAKASA / (max(ys) - min(ys)), min(ys)
    ten = [s * (v - (y0 if i % 3 == 1 else 0.0)) for i, v in enumerate(web.verts)]
    pos = {n: [s * W[n][12], s * (W[n][13] - y0), s * W[n][14]] for n in names if n in W}

    if kata:
        for m in ("Left", "Right"):
            a, b = pos[f"{m}Shoulder"], pos[f"{m}Arm"]
            nagasa = math.sqrt(sum((y - x) ** 2 for x, y in zip(a, b)))
            muki = norm([G0[f"{m}Arm"][12 + i] - G0[f"{m}Shoulder"][12 + i] for i in range(3)])
            pos[f"{m}Shoulder"] = [b[i] - nagasa * muki[i] for i in range(3)]
            print(f"{m}Shoulder を動かした: {[round(v, 1) for v in a]} → {[round(v, 1) for v in pos[f'{m}Shoulder']]}")

    # 重み: 台に無い骨は、名前のある一番近い親へ
    omomi: dict[str, dict[int, float]] = {n: {} for n in names}
    yose: dict[str, list[str]] = {}
    for b in web.bones():
        w = web.weights(b)
        to = b
        while to not in omomi:
            to = web.parent.get(to)
            assert to is not None, f"{b} の親に名前のある骨が無い"
        if to != b and w:
            yose.setdefault(to, []).append(b)
        for k, x in w.items():
            omomi[to][k] = omomi[to].get(k, 0.0) + x

    # つま先の骨が無ければ、足の頂点から補う
    for n in nai:
        ashi = n.replace("ToeBase", "Foot")
        kutsu = [k for k, x in omomi[ashi].items() if x > 0.5 and ten[3 * k + 1] < pos[ashi][1]]
        z0, z1 = pos[ashi][2], max(ten[3 * k + 2] for k in kutsu)
        saki = [k for k in kutsu if ten[3 * k + 2] > z0 + 0.5 * (z1 - z0)]
        z = z0 + TSUMASAKI * (z1 - z0)
        pos[n] = [sum(ten[3 * k] for k in saki) / len(saki), 0.0, z]
        for k, x in list(omomi[ashi].items()):
            t = max(0.0, min(1.0, (ten[3 * k + 2] - z) / TSUMASAKI_HABA + 0.5))
            t = t * t * (3 - 2 * t)
            if t > 0:
                omomi[n][k] = x * t
                omomi[ashi][k] = x * (1 - t)
        print(f"{n} を補った: 位置 {[round(v, 1) for v in pos[n]]}、靴の先 {z1:.1f}、移した重み {sum(omomi[n].values()):.1f}")

    # 骨の向き
    newG = dict(G0)
    for n in names:
        g = list(G0[n])
        y = norm(g[4:7])
        if n in KO:
            muki = norm([pos[KO[n]][i] - pos[n][i] for i in range(3)])
            g = rot_apply(rmin(y, muki), g)
        elif n in SAKI:
            g = rot_apply(rmin(y, norm(W[n][4:7])), g)
        g[12:15] = pos[n]
        newG[n] = g
    atama = [k for k, x in omomi["Head"].items() if x > 0.5]
    ue = max(ten[3 * k + 1] for k in atama)
    mae = max(ten[3 * k + 2] for k in atama)
    for n, p in (
        ("head_end", [pos["Head"][i] + newG["Head"][4 + i] * (ue - pos["Head"][1]) / newG["Head"][5] for i in range(3)]),
        ("headfront", [pos["Head"][0], pos["Head"][1], mae]),
    ):
        g = list(newG["Head"] if n == "head_end" else G0[n])
        g[12:15] = p
        newG[n] = g

    # 器に書く: 骨の Lcl・クラスタ・BindPose・休みの姿の曲線
    for n in names + list(KAZARI):
        lm = mul(inv_rigid(newG[dai.parent[n]]), newG[n])
        p = props70(dai.models[dai.by_name[n]])
        set_vec3(p[b"Lcl Translation"], lm[12:15])
        set_vec3(p[b"Lcl Rotation"], euler_xyz(lm))
    keshi = set()
    for n, cl in dai.cluster.items():
        if n in KAZARI:
            keshi.add(cl.obj_id())
            continue
        keys = sorted(omomi[n])
        cl.child(b"Indexes").props[0].set_values(keys)
        cl.child(b"Weights").props[0].set_values([omomi[n][k] for k in keys])
        cl.child(b"TransformLink").props[0].set_values(newG[n])
        cl.child(b"Transform").props[0].set_values(inv_rigid(newG[n]))
    assert all(n in dai.cluster for n in names if omomi[n]), "台にクラスタの無い骨に重みがある"
    id_name = {i: o.obj_name() for i, o in dai.models.items()}
    for pn in dai.objs.child(b"Pose").all(b"PoseNode"):
        nm = id_name.get(pn.child(b"Node").props[0].value)
        if nm in newG:
            pn.child(b"Matrix").props[0].set_values(newG[nm])

    cn = {o.obj_id(): o for o in dai.objs.children if o.name == b"AnimationCurveNode"}
    cv = {o.obj_id(): o for o in dai.objs.children if o.name == b"AnimationCurve"}
    links = [[p.value for p in c.props] for c in dai.conns.children]
    jiku = {b"d|X": 0, b"d|Y": 1, b"d|Z": 2}
    for v in links:
        if v[0] == b"OP" and v[1] in cn and v[2] in dai.models and dai.models[v[2]].obj_name() in newG:
            moto = props70(dai.models[v[2]])
            if v[3] not in moto:
                continue
            val = vec3(moto[v[3]])
            cp = props70(cn[v[1]])
            for key, a in jiku.items():
                if key in cp:
                    cp[key].props[4].value = float(val[a])
            for w in links:
                if w[0] == b"OP" and w[1] in cv and w[2] == v[1]:
                    kv = cv[w[1]].child(b"KeyValueFloat").props[0]
                    kv.set_values([val[jiku[w[3]]]] * kv.n)

    # メッシュと絵を入れ替える（ID・名前・つながりは器のまま）
    dai.geo.children = web.geo.children
    dai.geo.child(b"Vertices").props[0].set_values(ten)
    for kind in (b"Video",):
        a = [o for o in dai.objs.children if o.name == kind][0]
        b = [o for o in web.objs.children if o.name == kind][0]
        a.child(b"Content").props = b.child(b"Content").props
    dai.objs.children = [o for o in dai.objs.children if not (o.name == b"Deformer" and o.obj_id() in keshi)]
    dai.conns.children = [c for c in dai.conns.children if c.props[1].value not in keshi and c.props[2].value not in keshi]
    defs = dai.f.child(b"Definitions")
    for ot in defs.all(b"ObjectType"):
        if ot.props[0].value == b"Deformer":
            ot.child(b"Count").props[0].value -= len(keshi)
    if defs.child(b"Count") is not None:
        defs.child(b"Count").props[0].value -= len(keshi)
    Path(dst).parent.mkdir(parents=True, exist_ok=True)
    Path(dst).write_bytes(fbxbin.write_bytes(dai.f))

    # 読み直して確かめる
    out = Rig(dst)
    g2 = out.globals()
    sa = max(
        max(abs(a - b) for a, b in zip(g2[n], cl.child(b"TransformLink").props[0].values())) for n, cl in out.cluster.items()
    )
    muki = min(dot(norm(g2[a][4:7]), norm([g2[b][12 + i] - g2[a][12 + i] for i in range(3)])) for a, b in KO.items())
    total: dict[int, float] = {}
    for n in out.cluster:
        for k, x in out.weights(n).items():
            total[k] = total.get(k, 0.0) + x
    nv = len(out.verts) // 3
    ok = sa < 1e-3 and muki > 0.9999 and len(total) == nv and 0.99 < min(total.values()) and max(total.values()) < 1.01
    print(f"頂点 {nv}・三角形 {out.geo.child(b'PolygonVertexIndex').props[0].n // 3}・倍率 {s:.4f}・骨 {len(out.bones())}")
    print(f"寄せた骨: " + ("、".join(f"{t} ← {len(b)} 本" for t, b in yose.items()) or "なし"))
    print(f"Lcl と TransformLink の差 {sa:.1e}、Y 軸と子の向きの cos の最小 {muki:.5f}")
    print(f"重みのある頂点 {len(total)}/{nv}、1 頂点の合計 {min(total.values()):.4f}〜{max(total.values()):.4f}")
    print("ALL OK" if ok else "NG")
    return 0 if ok else 1


def kurabe(a_path, b_path):
    a, b = Rig(a_path), Rig(b_path)
    ga, gb = a.globals(), b.globals()
    print("骨              X の開き Y の開き Z の開き（度）  位置の差（cm）")
    for n in b.bones():
        if n not in ga:
            continue
        d = [math.degrees(math.acos(max(-1.0, min(1.0, dot(norm(ga[n][4 * c:4 * c + 3]), norm(gb[n][4 * c:4 * c + 3])))))) for c in range(3)]
        print(f"{n:15s} {d[0]:7.1f} {d[1]:7.1f} {d[2]:7.1f}      {math.dist(ga[n][12:15], gb[n][12:15]):6.1f}")
    return 0


def awase_glb(glb_path, fbx_path, dst):
    """画面のリグの GLB の頂点を、組み直した FBX の頂点（cm）の 1/100 に置き換える。並びが違えば書かずに止まる"""
    geo = next(c for c in fbxbin.read(fbx_path).child(b"Objects").children if c.name == b"Geometry")
    v = geo.child(b"Vertices").props[0].values()
    data = bytearray(Path(glb_path).read_bytes())
    n = struct.unpack("<I", data[12:16])[0]
    j = json.loads(data[20 : 20 + n])
    prims = [q for m in j["meshes"] for q in m["primitives"]]
    acc = j["accessors"][prims[0]["attributes"]["POSITION"]]
    view = j["bufferViews"][acc["bufferView"]]
    off = 20 + n + 8 + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    step = view.get("byteStride", 12)
    if len(prims) != 1 or acc["count"] * 3 != len(v):
        sys.exit(f"頂点の数が合わない（GLB {acc['count']}・FBX {len(v) // 3}・部品 {len(prims)}）")
    moto = [struct.unpack_from("<3f", data, off + i * step) for i in range(acc["count"])]
    ys = v[1::3]
    k = (max(ys) - min(ys)) / (acc["max"][1] - acc["min"][1])
    sa = max(
        max(abs(q[0] * k - v[3 * i]), abs((q[1] - acc["min"][1]) * k - (v[3 * i + 1] - min(ys))), abs(q[2] * k - v[3 * i + 2]))
        for i, q in enumerate(moto)
    )
    if sa > 1.0:
        sys.exit(f"頂点の並びが違う（差の最大 {sa:.2f} cm）")
    for i in range(len(moto)):
        struct.pack_into("<3f", data, off + i * step, *(v[3 * i + a] * 0.01 for a in range(3)))
    Path(dst).write_bytes(data)
    print(f"{dst} を書いた（頂点 {len(moto)}・差の最大 {sa:.3f} cm）")


if __name__ == "__main__":
    if sys.argv[1] == "--kurabe":
        sys.exit(kurabe(sys.argv[2], sys.argv[3]))
    if sys.argv[1] == "--glb":
        sys.exit(awase_glb(sys.argv[2], sys.argv[3], sys.argv[4]))
    kata = "--kata" in sys.argv
    hiki = [a for a in sys.argv[1:] if a != "--kata"]
    sys.exit(kumu(hiki[0], hiki[1], hiki[2] if len(hiki) > 2 else DAI, kata))
