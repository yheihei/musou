"""獣の体（#383 #384。狐火 KitsuneBi・管狐 Kudagitsune）の動きを、Meshy の GLB のクリップから書き出す。

    python3 -I tools/kemono/kemono_clips.py [素材のフォルダ（既定 ~/musou-work/props/kitsune/meshy）]

リポジトリの直下で打つ。src/shared/Kemono<ID>.luau を書く（生成物。形と読み方は src/shared/Kemono.luau）。
GLB と、同じ GLB を Roblox に取り込んだモデルの書き出し（<名前>_asset.json。tools/kemono/build.luau も読む）を読むだけ。

- 値は骨の Bone.Transform（休息の姿から見た骨の向きと位置。rest⁻¹ · 動いた姿）。GLB の骨は休息の向きがすべて回っていないので、
  回転は GLB の値のまま、位置は根の骨（root）だけが動き、GLB の長さ（1 メートル = 縮める前の 1 スタッド）で書く
- Roblox の取り込みは体を Y 軸で 180 度回し、その回転を根の骨の CFrame に持たせる（ほかの骨の CFrame は GLB の位置のまま）。
  根の骨の Transform は根の骨の向きの中で掛かるので、GLB の差分がそのまま使える。書き出しの前に、取り込んだ骨の CFrame と
  GLB の休息の姿が合うことと、Roblox の骨の並びに書いた値で前から順に骨を動かした位置が GLB の動いた位置を回したものと
  合うことを確かめる（合わなければ止まる）
- どのクリップでも回らない骨（耳の先・尻尾の先など）は書かない（休息の姿のまま）
- クリップは元のリグ（豹）の根の動きのままだと足が地面へ潜るので、各コマで一番低い脚の骨が休息の姿の一番低い骨より下がる分だけ
  根を持ち上げる（下がらないコマはそのまま）。倒れる動きは脚でなく全部の骨で見る（横倒しの耳・頭）。管狐の長い尻尾は立っている間も
  地面へ垂れるので、立つ動きでは見ない
- 30 コマ/秒で、回転は x・y・z・w を (値 + 1) × 1900 の 62 進 2 文字、根の位置は (値 + 8) × 10000 の 62 進 3 文字にする
"""

import json
import math
import os
import struct
import sys

FPS = 30
ALPHA = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
KIZAMI = 1900
ICHI_HABA = 8.0
ICHI_KIZAMI = 10000

KARADA = [
    {"id": "KitsuneBi", "glb": "kitsunebi.glb", "dump": "kitsunebi_asset.json", "na": "狐火"},
    {"id": "Kudagitsune", "glb": "kudagitsune.glb", "dump": "kudagitsune_asset.json", "na": "管狐"},
]

# 役の名前、元のクリップ、くり返すか、終わりの姿で止めるか、決めの姿の秒（utsu。噛みつく・飛びかかる・尻尾が前を払う・
# 縮こまりきる・地面に倒れきる時。GLB の骨の動きを前から順に求めて読んだ値）、炎を出す間（尻尾振りだけ）、説明
CLIPS = [
    ("Taiki", "fox_mon_xiaohuli_01_idle", True, False, None, None, "待機。立って見回す"),
    ("Hashiru", "fox_mon_xiaohuli_01_run", True, False, None, None, "走り"),
    ("Kamitsuki", "leopard_skill_feipu", False, False, 0.45, None, "噛みつき。伸び上がって前へ跳び、口を突き出す"),
    ("Totsugeki", "leopard_skill2", False, False, 1.4, None, "飛びかかり。身を沈めて溜め、大きく前へ跳んで戻る"),
    ("Shippo", "leopard_skill_shuaiwei", False, False, 1.87, (1.6, 2.4), "尻尾振り。溜めてから身を翻して尻尾で全周を払う"),
    ("Hirumu", "leopard_sesuo", False, False, 0.3, None, "怯み。身を縮めて伏せ、戻る"),
    ("Taoreru", "leopard_dead", False, True, 1.25, None, "倒れる。よろけて横倒しになり、そのまま"),
]


# ===== 四元数（x, y, z, w）とベクトル =====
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


def qnorm(q):
    n = math.sqrt(sum(c * c for c in q))
    return tuple(c / n for c in q)


def qrot(q, v):
    x, y, z, w = q
    tx = 2 * (y * v[2] - z * v[1])
    ty = 2 * (z * v[0] - x * v[2])
    tz = 2 * (x * v[1] - y * v[0])
    return (v[0] + w * tx + (y * tz - z * ty), v[1] + w * ty + (z * tx - x * tz), v[2] + w * tz + (x * ty - y * tx))


def qslerp(a, b, k):
    d = sum(a[i] * b[i] for i in range(4))
    if d < 0:
        b = tuple(-c for c in b)
        d = -d
    if d > 0.9995:
        return qnorm(tuple(a[i] + (b[i] - a[i]) * k for i in range(4)))
    th = math.acos(min(d, 1.0))
    s = math.sin(th)
    wa, wb = math.sin((1 - k) * th) / s, math.sin(k * th) / s
    return tuple(a[i] * wa + b[i] * wb for i in range(4))


def qfrom_rows(r):
    """行が r[0..2] の回転行列の四元数"""
    m00, m01, m02 = r[0]
    m10, m11, m12 = r[1]
    m20, m21, m22 = r[2]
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


def angle_of(q):
    return math.degrees(2 * math.acos(min(1.0, abs(q[3]))))


# ===== GLB =====
class Glb:
    def __init__(self, path):
        with open(path, "rb") as f:
            data = f.read()
        length = struct.unpack_from("<I", data, 12)[0]
        self.js = json.loads(data[20 : 20 + length])
        off = 20 + length
        blen = struct.unpack_from("<I", data, off)[0]
        self.bin = data[off + 8 : off + 8 + blen]
        nodes = self.js["nodes"]
        joints = self.js["skins"][0]["joints"]
        parent = {}
        for i, n in enumerate(nodes):
            for c in n.get("children", []):
                parent[c] = i
        self.name = {j: nodes[j]["name"] for j in joints}
        self.parent = {}
        self.order = []

        def walk(i):
            self.order.append(nodes[i]["name"])
            for c in nodes[i].get("children", []):
                if c in joints:
                    self.parent[nodes[c]["name"]] = nodes[i]["name"]
                    walk(c)

        roots = [j for j in joints if parent.get(j) not in joints]
        assert len(roots) == 1, roots
        walk(roots[0])
        self.rest_t = {}
        self.rest_r = {}
        for j in joints:
            n = nodes[j]
            assert "matrix" not in n, n["name"]
            assert n.get("scale", [1, 1, 1]) == [1, 1, 1] or max(abs(s - 1) for s in n["scale"]) < 1e-6, n["name"]
            self.rest_t[n["name"]] = tuple(n.get("translation", (0.0, 0.0, 0.0)))
            self.rest_r[n["name"]] = qnorm(tuple(n.get("rotation", (0.0, 0.0, 0.0, 1.0))))
        # 骨の親（根の骨の上の armature）は動かない
        top = parent.get(roots[0])
        if top is not None:
            tn = nodes[top]
            assert "matrix" not in tn and not tn.get("translation") and not tn.get("rotation") and not tn.get("scale"), tn
        self.anims = {a["name"]: a for a in self.js["animations"]}

    def accessor(self, index):
        a = self.js["accessors"][index]
        bv = self.js["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        assert a["componentType"] == 5126
        start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = bv.get("byteStride", 4 * n)
        return [struct.unpack_from("<%df" % n, self.bin, start + k * stride) for k in range(a["count"])]

    def clip(self, name):
        """クリップの長さと、骨ごとの (times, values) の位置・回転・大きさ"""
        a = self.anims[name]
        nodes = self.js["nodes"]
        channels = {}
        length = 0.0
        for c in a["channels"]:
            bone = nodes[c["target"]["node"]]["name"]
            s = a["samplers"][c["sampler"]]
            assert s.get("interpolation", "LINEAR") == "LINEAR", s
            times = [t[0] for t in self.accessor(s["input"])]
            values = self.accessor(s["output"])
            channels[(bone, c["target"]["path"])] = (times, values)
            length = max(length, times[-1])
        return length, channels


def sample(channel, t, rot):
    times, values = channel
    if t <= times[0]:
        return values[0]
    if t >= times[-1]:
        return values[-1]
    lo, hi = 0, len(times) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if times[mid] <= t:
            lo = mid
        else:
            hi = mid
    k = (t - times[lo]) / (times[hi] - times[lo])
    a, b = values[lo], values[hi]
    if rot:
        return qslerp(qnorm(a), qnorm(b), k)
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(len(a)))


def pose_at(glb, channels, t):
    """骨ごとの GLB の (位置, 回転)（親から見た値）"""
    pose = {}
    for bone in glb.order:
        tr = channels.get((bone, "translation"))
        ro = channels.get((bone, "rotation"))
        sc = channels.get((bone, "scale"))
        if sc:
            s = sample(sc, t, False)
            assert max(abs(c - 1) for c in s) < 1e-4, (bone, s)
        pose[bone] = (
            sample(tr, t, False) if tr else glb.rest_t[bone],
            sample(ro, t, True) if ro else glb.rest_r[bone],
        )
    return pose


def world_of(glb, pose):
    """骨ごとの世界の位置と回転（GLB の armature の中）"""
    out = {}
    for bone in glb.order:
        t, r = pose[bone]
        p = glb.parent.get(bone)
        if p:
            pp, pr = out[p]
            out[bone] = (tuple(pp[i] + qrot(pr, t)[i] for i in range(3)), qmul(pr, r))
        else:
            out[bone] = (tuple(t), r)
    return out


def transform_of(glb, bone, t, r):
    """Bone.Transform（rest⁻¹ · 動いた姿）の位置と回転"""
    rt, rr = glb.rest_t[bone], glb.rest_r[bone]
    inv = qconj(rr)
    return qrot(inv, tuple(t[i] - rt[i] for i in range(3))), qnorm(qmul(inv, r))


# ===== 取り込んだ骨との照らし合わせ =====
def roblox_bones(dump):
    bones = {}
    for b in dump["bones"]:
        c = b["cframe"]
        bones[b["name"]] = {
            "parent": b["parent"],
            "pos": (c[0], c[1], c[2]),
            "rot": qfrom_rows(((c[3], c[4], c[5]), (c[6], c[7], c[8]), (c[9], c[10], c[11]))),
        }
    return bones


def check_rest(glb, rbx, pivot):
    """取り込んだ骨の CFrame が、GLB の休息の姿を Y 軸で 180 度回して部品の中心を引いたものと合うか"""
    flip = (0.0, 1.0, 0.0, 0.0)
    rest = world_of(glb, {b: (glb.rest_t[b], glb.rest_r[b]) for b in glb.order})
    worst = 0.0
    for bone in glb.order:
        rb = rbx[bone]
        parent = glb.parent.get(bone)
        assert (rb["parent"] == parent) or (parent is None), (bone, rb["parent"], parent)
        if parent is None:
            want = tuple(qrot(flip, rest[bone][0])[i] - pivot[i] for i in range(3))
            want_r = qmul(flip, rest[bone][1])
        else:
            want, want_r = glb.rest_t[bone], glb.rest_r[bone]
        worst = max(worst, max(abs(rb["pos"][i] - want[i]) for i in range(3)))
        d = abs(sum(rb["rot"][i] * want_r[i] for i in range(4)))
        assert d > 1 - 1e-6, (bone, rb["rot"], want_r)
    assert worst < 2e-4, worst
    return worst


def check_motion(glb, rbx, pivot, channels, length, bones):
    """Roblox の骨の並びで CFrame · Transform を前から掛けた位置が、GLB の動いた位置を回したものと合うか（数コマ）"""
    flip = (0.0, 1.0, 0.0, 0.0)
    worst = 0.0
    for k in range(5):
        t = length * k / 4
        pose = pose_at(glb, channels, t)
        world = world_of(glb, pose)
        out = {}
        for bone in glb.order:
            rb = rbx[bone]
            if bone in bones:
                tt, tr = transform_of(glb, bone, *pose[bone])
            else:
                tt, tr = (0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0)
            pos = tuple(rb["pos"][i] + qrot(rb["rot"], tt)[i] for i in range(3))
            rot = qmul(rb["rot"], tr)
            parent = glb.parent.get(bone)
            if parent:
                pp, pr = out[parent]
                pos = tuple(pp[i] + qrot(pr, pos)[i] for i in range(3))
                rot = qmul(pr, rot)
            out[bone] = (pos, rot)
            want = tuple(qrot(flip, world[bone][0])[i] - pivot[i] for i in range(3))
            worst = max(worst, max(abs(pos[i] - want[i]) for i in range(3)))
    assert worst < 2e-3, worst
    return worst


# ===== 書き出し =====
def moji2(v):
    n = int(round((max(-1.0, min(1.0, v)) + 1.0) * KIZAMI))
    return ALPHA[n // 62] + ALPHA[n % 62]


def moji3(v):
    assert abs(v) < ICHI_HABA, v
    n = int(round((v + ICHI_HABA) * ICHI_KIZAMI))
    return ALPHA[n // 3844] + ALPHA[(n // 62) % 62] + ALPHA[n % 62]


# 脚の骨の名前に含まれる語（地面に着く高さを見る骨）
ASHI = ("Toe", "Foot", "Leg", "Horselink", "Lwr", "Upr")


def lowest(world, ashi_dake=False):
    return min(p[1] for b, (p, _) in world.items() if not ashi_dake or any(w in b for w in ASHI))


def ashi_hayasa(glb, channels, length):
    """走りのクリップを等速で流したときの足の速さ（GLB の長さ/秒）。足の先の骨が一番低い所にいる間の前後の速さの中央値"""
    tips = [b for b in glb.order if not any(glb.parent.get(c) == b for c in glb.order) and "Toe" in b]
    frames = [world_of(glb, pose_at(glb, channels, i / FPS)) for i in range(int(round(length * FPS)) + 1)]
    speeds = []
    for tip in tips:
        ys = [f[tip][0][1] for f in frames]
        low = min(ys)
        for i in range(len(frames) - 1):
            if ys[i] < low + 0.03 and ys[i + 1] < low + 0.03:
                speeds.append(abs(frames[i + 1][tip][0][2] - frames[i][tip][0][2]) * FPS)
    speeds.sort()
    return speeds[len(speeds) // 2]


def bake(glb, rbx, pivot, karada):
    rest_world = world_of(glb, {b: (glb.rest_t[b], glb.rest_r[b]) for b in glb.order})
    rest_low = lowest(rest_world, True)
    clips = {}
    moving = set()
    for role, src, loop, hold, utsu, furi, setsumei in CLIPS:
        length, channels = glb.clip(src)
        kazu = int(round(length * FPS)) + 1
        frames = []
        lifts = []
        for i in range(kazu):
            t = min(i / FPS, length)
            pose = pose_at(glb, channels, t)
            low = lowest(world_of(glb, pose), not hold)
            lift = max(0.0, rest_low - low)
            lifts.append(lift)
            frame = {}
            for bone in glb.order:
                tt, tr = transform_of(glb, bone, *pose[bone])
                if bone == glb.order[0]:
                    tt = (tt[0], tt[1] + lift, tt[2])
                elif max(abs(c) for c in tt) > 1e-5:
                    raise SystemExit(f"{karada['id']} の {src} で根でない骨 {bone} が動く")
                frame[bone] = (tt, tr)
                if angle_of(tr) > 1e-3:
                    moving.add(bone)
            frames.append(frame)
        clips[role] = {
            "src": src,
            "length": length,
            "loop": loop,
            "hold": hold,
            "utsu": utsu,
            "furi": furi,
            "setsumei": setsumei,
            "frames": frames,
            "lift": max(lifts),
            "channels": channels,
        }
    bones = [b for b in glb.order if b == glb.order[0] or b in moving]
    return clips, bones


def write(path, karada, glb_name, clips, bones, hayasa):
    lines = [
        "--!strict",
        f"-- {karada['na']}（{karada['id']}）の獣の動き（#383 #384）。tools/kemono/kemono_clips.py が Meshy の GLB（{glb_name}）から",
        "-- 書いた生成物で、手では直さない。形と読み方は Kemono.luau。hone は値を書く骨の並び（最初が根の骨）、hashiru は走りを",
        "-- 等速で流したときの足の速さ（GLB の長さ/秒。体の縮尺を掛けてスタッド/秒）。koma は 1 コマ 1 行で、骨ごとの Bone.Transform の",
        "-- 回転（x・y・z・w を 2 文字ずつ）と、最後に根の骨の位置（x・y・z を 3 文字ずつ。GLB の長さで、体の縮尺を掛けて使う）",
        "",
        "return {",
        "\thone = {",
    ]
    for b in bones:
        lines.append(f'\t\t"{b}",')
    lines.append("\t},")
    lines.append(f"\thashiru = {hayasa:.3f},")
    lines.append("\tclips = {")
    for role, _, _, _, _, _, _ in CLIPS:
        c = clips[role]
        lines.append(f"\t\t-- {c['setsumei']}（{c['src']}）")
        lines.append(f"\t\t{role} = {{")
        lines.append(f"\t\t\tfps = {FPS},")
        lines.append(f"\t\t\tlength = {c['length']:.4f},")
        lines.append(f"\t\t\tloop = {'true' if c['loop'] else 'false'},")
        if c["hold"]:
            lines.append("\t\t\thold = true,")
        if c["utsu"] is not None:
            lines.append(f"\t\t\tutsu = {c['utsu']},")
        if c["furi"] is not None:
            lines.append(f"\t\t\tfuri = {{ {c['furi'][0]}, {c['furi'][1]} }},")
        lines.append("\t\t\tkoma = {")
        prev = {}
        for frame in c["frames"]:
            text = []
            for b in bones:
                q = frame[b][1]
                # 前のコマと同じ側の向きにそろえる（混ぜるときに遠回りしない）
                p = prev.get(b)
                if p and sum(p[i] * q[i] for i in range(4)) < 0:
                    q = tuple(-v for v in q)
                prev[b] = q
                text.append("".join(moji2(v) for v in q))
            root_t = frame[bones[0]][0]
            text.append("".join(moji3(v) for v in root_t))
            lines.append(f'\t\t\t\t"{"".join(text)}",')
        lines.append("\t\t\t},")
        lines.append("\t\t},")
    lines.append("\t},")
    lines.append("}")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/musou-work/props/kitsune/meshy")
    if not os.path.isdir("src/shared"):
        raise SystemExit("リポジトリの直下で打つ")
    for karada in KARADA:
        glb = Glb(os.path.join(src, karada["glb"]))
        with open(os.path.join(src, karada["dump"]), encoding="utf-8") as f:
            dump = json.load(f)
        assert len(dump["meshparts"]) == 1
        c = dump["meshparts"][0]["cframe"]
        assert max(abs(v) for v in (c[4], c[5], c[6], c[8], c[9], c[10])) < 1e-6, "取り込んだ部品が回っている"
        pivot = (c[0], c[1], c[2])
        rbx = roblox_bones(dump)
        rest_err = check_rest(glb, rbx, pivot)
        clips, bones = bake(glb, rbx, pivot, karada)
        motion_err = max(
            check_motion(glb, rbx, pivot, c["channels"], c["length"], set(bones)) for c in clips.values()
        )
        hayasa = ashi_hayasa(glb, clips["Hashiru"]["channels"], clips["Hashiru"]["length"])
        out = f"src/shared/Kemono{karada['id']}.luau"
        write(out, karada, karada["glb"], clips, bones, hayasa)
        lifts = ", ".join(f"{r} {clips[r]['lift']:.2f}" for r, *_ in CLIPS)
        print(
            f"{out}: 骨 {len(bones)}/{len(glb.order)} 本、休息の姿の差 {rest_err:.1e}、動いた位置の差 {motion_err:.1e}、"
            f"足の速さ {hayasa:.2f}/秒、根の持ち上げの最大 [{lifts}]、{os.path.getsize(out)} バイト"
        )


if __name__ == "__main__":
    main()
