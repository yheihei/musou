"""Meshy のリグ（GLB）の骨を読み、武器と手足の目標から骨の回転を解く（#141 の手で作るモーション）。

座標は GLB のまま。単位はセンチ相当（背丈 170、1 スタッド = 34）、体の前が +Z、体の左が +X、上が +Y。
ゲームで骨に流す Pose への直し方は ugoki_clips.luau（glb_data.luau と同じ）。
"""

import json
import math
import os
import struct

STUD = 34.0


# ===== ベクトルと四元数（x, y, z, w）=====
def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def length(a):
    return math.sqrt(dot(a, a))


def norm(a):
    n = length(a)
    return (a[0] / n, a[1] / n, a[2] / n) if n > 1e-9 else (0.0, 0.0, 0.0)


def lerp(a, b, k):
    return (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k)


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (
        aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz,
    )


def qconj(q):
    return (-q[0], -q[1], -q[2], q[3])


def qrot(q, v):
    u = q[:3]
    t = mul(cross(u, v), 2.0)
    return add(add(v, mul(t, q[3])), cross(u, t))


def qaxis(axis, deg):
    half = math.radians(deg) / 2.0
    s = math.sin(half)
    a = norm(axis)
    return (a[0] * s, a[1] * s, a[2] * s, math.cos(half))


def qnorm(q):
    n = math.sqrt(q[0] ** 2 + q[1] ** 2 + q[2] ** 2 + q[3] ** 2)
    return (q[0] / n, q[1] / n, q[2] / n, q[3] / n)


def qslerp(a, b, k):
    d = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
    if d < 0:
        b = (-b[0], -b[1], -b[2], -b[3])
        d = -d
    if d > 0.9995:
        return qnorm(tuple(a[i] + (b[i] - a[i]) * k for i in range(4)))
    theta = math.acos(min(d, 1.0))
    s = math.sin(theta)
    wa, wb = math.sin((1 - k) * theta) / s, math.sin(k * theta) / s
    return tuple(a[i] * wa + b[i] * wb for i in range(4))


def qfrom_cols(x, y, z):
    """列が x・y・z の回転行列の四元数"""
    m00, m10, m20 = x
    m01, m11, m21 = y
    m02, m12, m22 = z
    tr = m00 + m11 + m22
    if tr > 0:
        s = math.sqrt(tr + 1.0) * 2
        return qnorm(((m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, 0.25 * s))
    if m00 > m11 and m00 > m22:
        s = math.sqrt(1.0 + m00 - m11 - m22) * 2
        return qnorm((0.25 * s, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s))
    if m11 > m22:
        s = math.sqrt(1.0 + m11 - m00 - m22) * 2
        return qnorm(((m01 + m10) / s, 0.25 * s, (m12 + m21) / s, (m02 - m20) / s))
    s = math.sqrt(1.0 + m22 - m00 - m11) * 2
    return qnorm(((m02 + m20) / s, (m12 + m21) / s, 0.25 * s, (m10 - m01) / s))


def qbetween(a, b):
    """向き a を向き b へ移す最小の回転"""
    a, b = norm(a), norm(b)
    d = dot(a, b)
    if d > 0.999999:
        return (0.0, 0.0, 0.0, 1.0)
    if d < -0.999999:
        axis = cross(a, (1.0, 0.0, 0.0))
        if length(axis) < 1e-6:
            axis = cross(a, (0.0, 1.0, 0.0))
        return qaxis(axis, 180.0)
    c = cross(a, b)
    return qnorm((c[0], c[1], c[2], 1.0 + d))


def euler(yaw=0.0, pitch=0.0, roll=0.0):
    """体の前（+Z）から見た回転。yaw は左へ、pitch は前へ倒す、roll は左肩を上げる"""
    return qmul(qmul(qaxis((0, 1, 0), yaw), qaxis((1, 0, 0), pitch)), qaxis((0, 0, 1), roll))


# ===== GLB =====
def load_glb_json(path):
    with open(path, "rb") as f:
        data = f.read()
    length_json = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20 : 20 + length_json])


def katagami_hone(path):
    """型紙（assets/karada/<人物>.rbxmx）の骨の休息（親から見た位置と回転）を、GLB の座標で返す。{骨の名前: (t, r)}。
    型紙は GLB を Y 軸まわりに 180 度回した向き（X と Z が逆）で、長さは GLB と同じ（ImportScale は部品にだけ掛かる）"""
    import re

    with open(path, encoding="utf-8") as f:
        text = f.read()
    out = {}
    pattern = (
        r'<Item class="Bone"[^>]*>\s*<Properties>\s*<string name="Name">([^<]*)</string>\s*'
        r'<CoordinateFrame name="CFrame">(.*?)</CoordinateFrame>'
    )
    for m in re.finditer(pattern, text, re.S):
        v = {k: float(x) for k, x in re.findall(r"<(\w+)>([-0-9.eE+]+)</\1>", m.group(2))}
        # M R M（M = diag(-1, 1, -1)）で GLB の向きへ戻す。列ごとに渡す
        col_x = (v["R00"], -v["R10"], v["R20"])
        col_y = (-v["R01"], v["R11"], -v["R21"])
        col_z = (v["R02"], -v["R12"], v["R22"])
        out[m.group(1)] = ((-v["X"], v["Y"], -v["Z"]), qfrom_cols(col_x, col_y, col_z))
    return out


def katagami_tsunagi(path):
    """型紙の骨の親（{骨の名前: 親の骨の名前}。根は None）と、根の骨の高さ（部品の下の面から。骨と同じ単位）を返す"""
    import xml.etree.ElementTree as ET

    oya, takasa = {}, None

    def walk(item, parent):
        nonlocal takasa
        props = item.find("Properties")
        name = props.findtext("string[@name='Name']") if props is not None else None
        hone = item.get("class") == "Bone"
        if hone:
            oya[name] = parent
        for ko in item.findall("Item"):
            if ko.get("class") == "Bone" and not hone:
                size = float(props.find("Vector3[@name='size']/Y").text)
                takasa = size / 2.0 + float(ko.find("Properties/CoordinateFrame[@name='CFrame']/Y").text)
            walk(ko, name if hone else None)

    root = ET.parse(path).getroot()
    for item in root.findall("Item"):
        walk(item, None)
    return oya, takasa


class Rig:
    def __init__(self, path, ashi=1.0, katagami=None, tarinai=False):
        """ashi は脚の骨（腿とすね）の倍率。FBX を ashi_mijikaku.py で縮めた体は、同じ値を渡して同じ骨にする（GLB は縮める前のまま）。
        katagami は型紙（rbxmx）のパス。渡すと、型紙にある骨の休息を型紙の値で上書きする（ゲームの体は型紙が正。GLB の後で
        骨を直した体のため。#463 の瀬織）。根の骨の位置と、型紙に無い骨（headfront など）は GLB のまま。
        tarinai が真なら、根の高さも型紙から読み、GLB に無い骨（つま先）を型紙から足す（Meshy の画面のリグを組み直した体は、部位で縮尺が違い、つま先の骨が無いものがある。#600 のネム）"""
        js = load_glb_json(path)
        nodes = js["nodes"]
        self.bones = {}
        self.order = []
        joints = set(js["skins"][0]["joints"])
        parent_of = {}
        for i, n in enumerate(nodes):
            for c in n.get("children", []):
                parent_of[c] = i

        def walk(index):
            n = nodes[index]
            parent = parent_of.get(index)
            self.bones[n["name"]] = {
                "parent": nodes[parent]["name"] if parent in joints else None,
                "t": tuple(n.get("translation", (0.0, 0.0, 0.0))),
                "r": qnorm(tuple(n.get("rotation", (0.0, 0.0, 0.0, 1.0)))),
                "children": [nodes[c]["name"] for c in n.get("children", [])],
            }
            self.order.append(n["name"])
            for c in n.get("children", []):
                walk(c)

        root = [i for i in joints if parent_of.get(i) not in joints][0]
        walk(root)
        if katagami:
            hone = katagami_hone(katagami)
            # 長さの単位が GLB と違う型紙（fal の骨組みへ組み直したゴコウは約 89.5 倍。#591）は、GLB の長さを型紙にそろえてから上書きする
            hi = sorted(
                length(t) / length(self.bones[name]["t"])
                for name, (t, _) in hone.items()
                if name in self.bones and self.bones[name]["parent"] and length(self.bones[name]["t"]) > 1e-6
            )
            bai = hi[len(hi) // 2]
            if bai > 2.0 or bai < 0.5:
                for b in self.bones.values():
                    b["t"] = mul(b["t"], bai)
            for name, (t, r) in hone.items():
                b = self.bones.get(name)
                if b is None:
                    continue
                if b["parent"]:
                    b["t"] = t
                b["r"] = r
            if tarinai:
                oya, takasa = katagami_tsunagi(katagami)
                for name, (t, r) in hone.items():
                    if name not in self.bones and oya[name] in self.bones:
                        self.bones[name] = {"parent": oya[name], "t": t, "r": r, "children": []}
                        self.bones[oya[name]]["children"].append(name)
                        self.order.append(name)
                ne = self.bones[self.order[0]]
                ne["t"] = (ne["t"][0], takasa, ne["t"][2])
        if ashi != 1.0:
            # 膝と足首を親から ashi 倍の所へ寄せ、足の裏が地面のままになるように根を下げる（ashi_mijikaku.py と同じ骨になる）
            agaru = []
            for side in ("Left", "Right"):
                hiza, kubi = self.bones[f"{side}Leg"], self.bones[f"{side}Foot"]
                up_r = self._rest_rot_of(f"{side}UpLeg")
                leg_r = qmul(up_r, hiza["r"])
                d = add(qrot(up_r, hiza["t"]), qrot(leg_r, kubi["t"]))
                agaru.append(-(1.0 - ashi) * d[1])
                hiza["t"] = mul(hiza["t"], ashi)
                kubi["t"] = mul(kubi["t"], ashi)
            ne = self.bones[self.order[0]]
            ne["t"] = (ne["t"][0], ne["t"][1] - sum(agaru) / len(agaru), ne["t"][2])
        # 休息の姿勢の世界の位置と回転
        self.rest_pos, self.rest_rot = {}, {}
        for name in self.order:
            b = self.bones[name]
            if b["parent"]:
                pp, pr = self.rest_pos[b["parent"]], self.rest_rot[b["parent"]]
                self.rest_pos[name] = add(pp, qrot(pr, b["t"]))
                self.rest_rot[name] = qmul(pr, b["r"])
            else:
                self.rest_pos[name] = b["t"]
                self.rest_rot[name] = b["r"]
        self.upper = {s: self.bones[f"{s}ForeArm"]["t"][1] for s in ("Left", "Right")}
        self.fore = {s: self.bones[f"{s}Hand"]["t"][1] for s in ("Left", "Right")}
        self.thigh = {s: self.bones[f"{s}Leg"]["t"][1] for s in ("Left", "Right")}
        self.shin = {s: self.bones[f"{s}Foot"]["t"][1] for s in ("Left", "Right")}
        # 関節の曲がる軸（骨から見た値）。T 字の腕は前へ曲がり、脚は膝が前へ出る
        self.hinge = {}
        for side, sign in (("Left", -1.0), ("Right", 1.0)):
            for bone in (f"{side}Arm", f"{side}ForeArm"):
                self.hinge[bone] = qrot(qconj(self.rest_rot[bone]), (0.0, sign, 0.0))
            for bone in (f"{side}UpLeg", f"{side}Leg"):
                self.hinge[bone] = qrot(qconj(self.rest_rot[bone]), (1.0, 0.0, 0.0))
        # 手の親指の向き（骨から見た値。T 字の親指は体の前）
        self.thumb = {}
        for side in ("Left", "Right"):
            q = self.rest_rot[f"{side}Hand"]
            local = qrot(qconj(q), (0.0, 0.0, 1.0))
            self.thumb[side] = norm((local[0], 0.0, local[2]))

    def _rest_rot_of(self, name):
        b = self.bones[name]
        return qmul(self._rest_rot_of(b["parent"]), b["r"]) if b["parent"] else b["r"]

    def rest_chain(self, name):
        return self.rest_pos[name], self.rest_rot[name]


# ===== 関節の計算 =====
def frame_from(rest_y_axis, hinge_local, y_world, hinge_world):
    """骨から見た y（0,1,0）と hinge_local が、世界の y_world・hinge_world になる回転"""
    yl = (0.0, 1.0, 0.0)
    hl = norm(sub(hinge_local, mul(yl, dot(hinge_local, yl))))
    nl = cross(yl, hl)
    yw = norm(y_world)
    hw = norm(sub(hinge_world, mul(yw, dot(hinge_world, yw))))
    nw = cross(yw, hw)
    # R * [yl hl nl] = [yw hw nw]
    world = qfrom_cols(yw, hw, nw)
    local = qfrom_cols(yl, hl, nl)
    return qmul(world, qconj(local))


def two_bone(start, target, len_a, len_b, pole):
    """start からの2本の骨の中間の関節の位置と、届かない分（cm）を返す。曲がる向きは pole の側"""
    to = sub(target, start)
    dist = length(to)
    reach = len_a + len_b - 1e-3
    short = 0.0
    if dist > reach:
        short = dist - reach
        dist = reach
    dist = max(dist, abs(len_a - len_b) + 1e-3)
    d = norm(to)
    a = (dist * dist + len_a * len_a - len_b * len_b) / (2 * dist)
    h = math.sqrt(max(len_a * len_a - a * a, 0.0))
    side = norm(sub(pole, mul(d, dot(pole, d))))
    mid = add(add(start, mul(d, a)), mul(side, h))
    end = add(start, mul(d, dist))
    return mid, end, short


def swing_twist_y(q):
    """四元数 q の y 軸まわりのねじれの角度（度）"""
    return math.degrees(2.0 * math.atan2(q[1], q[3]))


def default_cache_dir():
    return os.path.expanduser("~/musou-work/motions/ugoki")
