"""手で作るモーションの本体。キーの値（Channels）から毎コマの骨の回転を解く（#141）。

Clip は体・刀の持ち方・足のキーを持ち、bake で 30 コマ/秒の骨の回転（GLB のトラックと同じ意味）にする。
両手は柄の上に置き（右手が握る位置 g、左手は切っ先の逆へ lgap）、腕は2本の骨の計算で解く。足は置いた場所から動かさない。
"""

import json
import math
import os

from rig import (
    STUD,
    add,
    cross,
    dot,
    euler,
    frame_from,
    length,
    lerp,
    mul,
    norm,
    qaxis,
    qbetween,
    qconj,
    qfrom_cols,
    qmul,
    qrot,
    qslerp,
    sub,
    swing_twist_y,
    two_bone,
)

FPS = 30
FLIP = (0.0, 1.0, 0.0, 0.0)
OYAYUBI_R = (-math.sqrt(0.5), 0.0, -math.sqrt(0.5))

# チャンネルの既定の値（休息の姿勢に近い立ち）
DEFAULTS = {
    "spin": 0.0,
    "hx": 0.0, "hy": 0.0, "hz": 0.0, "hyaw": 0.0, "hpitch": 0.0, "hroll": 0.0,
    "cyaw": 0.0, "cpitch": 0.0, "croll": 0.0,
    "hdyaw": 0.0, "hdpitch": 0.0, "hdroll": 0.0,
    "gy": 0.0, "gr": 30.0, "gh": 90.0, "gx": 0.0,
    "ty": 0.0, "tp": 15.0, "tr": 0.0,
    "lgap": 22.0, "lw": 1.0, "lhx": 20.0, "lhy": -30.0, "lhz": 6.0,
    "relb": 30.0, "lelb": 30.0,
    "rfx": 0.0, "rfz": 0.0, "rfu": 0.0, "rfy": 0.0, "rfp": 0.0, "rfw": 0.0,
    "lfx": 0.0, "lfz": 0.0, "lfu": 0.0, "lfy": 0.0, "lfp": 0.0, "lfw": 0.0,
}

# 時間をずらす組（lag で遅らせる。重い動きは腰が先で切っ先が後）
GROUPS = {
    "hips": ("spin", "hx", "hy", "hz", "hyaw", "hpitch", "hroll"),
    "chest": ("cyaw", "cpitch", "croll"),
    "head": ("hdyaw", "hdpitch", "hdroll"),
    "grip": ("gy", "gr", "gh", "gx", "lgap", "lw", "lhx", "lhy", "lhz", "relb", "lelb"),
    "tip": ("ty", "tp", "tr"),
    "feet": ("rfx", "rfz", "rfu", "rfy", "rfp", "rfw", "lfx", "lfz", "lfu", "lfy", "lfp", "lfw"),
}
GROUP_OF = {c: g for g, cs in GROUPS.items() for c in cs}


class Curve:
    """時刻と値の単調な3次の補間（行き過ぎない。折り返しの点で速さ 0）"""

    def __init__(self, keys):
        self.t = [k[0] for k in keys]
        self.v = [k[1] for k in keys]
        n = len(keys)
        self.m = [0.0] * n
        if n < 2:
            return
        h = [self.t[i + 1] - self.t[i] for i in range(n - 1)]
        d = [(self.v[i + 1] - self.v[i]) / h[i] if h[i] > 0 else 0.0 for i in range(n - 1)]
        for i in range(1, n - 1):
            if d[i - 1] * d[i] <= 0:
                self.m[i] = 0.0
            else:
                w1 = 2 * h[i] + h[i - 1]
                w2 = h[i] + 2 * h[i - 1]
                self.m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def at(self, t):
        ts = self.t
        if t <= ts[0]:
            return self.v[0]
        if t >= ts[-1]:
            return self.v[-1]
        i = 0
        while t > ts[i + 1]:
            i += 1
        h = ts[i + 1] - ts[i]
        s = (t - ts[i]) / h
        s2, s3 = s * s, s * s * s
        return (
            (2 * s3 - 3 * s2 + 1) * self.v[i]
            + (s3 - 2 * s2 + s) * h * self.m[i]
            + (-2 * s3 + 3 * s2) * self.v[i + 1]
            + (s3 - s2) * h * self.m[i + 1]
        )


def K(t, pose=None, **over):
    """キー。pose（値の表）に over を重ねる"""
    values = dict(pose or {})
    values.update(over)
    return (t, values)


class Weapon:
    def __init__(self, repo, name, taoshi, ichi, left_taoshi=None):
        with open(os.path.join(repo, "assets", "weapons", f"{name}.model.json")) as f:
            model = json.load(f)
        self.name = name
        handle = [c for c in model["Children"] if c["Name"] == "Handle"][0]
        grip = [c for c in handle["Children"] if c["Name"] == "Grip"][0]
        self.grip_z = grip["Properties"]["CFrame"]["CFrame"]["position"][2]
        handle_len = handle["Properties"]["Size"][2]
        tip = 0.0
        for part in model["Children"]:
            cf = part["Properties"].get("CFrame")
            if cf and part["ClassName"] in ("Part", "WedgePart"):
                z = cf["CFrame"]["position"][2] - part["Properties"]["Size"][2] / 2
                tip = min(tip, z)
        # 握る位置から切っ先までと、握る位置から柄の端まで（cm）
        self.tip = (self.grip_z - tip) * STUD
        self.butt = (handle_len / 2 - self.grip_z) * STUD
        self.ichi = ichi * STUD
        self.taoshi = taoshi
        self.left_taoshi = left_taoshi if left_taoshi is not None else taoshi
        angle = math.radians(taoshi)
        yubi = (0.0, 1.0, 0.0)
        mae = add(mul(yubi, math.cos(angle)), mul(OYAYUBI_R, math.sin(angle)))
        ha = norm(sub(yubi, mul(mae, dot(yubi, mae))))
        ue = mul(ha, -1.0)
        migi = cross(mae, ue)
        # 手の骨（FBX の向き）から見た武器の向き。列は 右・峰・手前
        self.mount = qfrom_cols(migi, ue, mul(mae, -1.0))


def tip_axes(yaw, pitch, roll):
    """切っ先の向き（yaw は左へ、pitch は上へ。90 を超えると頭の後ろへ倒れる）と刃の向き（roll 0 で切っ先を下げる側）"""
    sy, cy = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
    sp, cp = math.sin(math.radians(pitch)), math.cos(math.radians(pitch))
    tip = (cp * sy, sp, cp * cy)
    e_p = (-sp * sy, cp, -sp * cy)
    e_y = (cy, 0.0, -sy)
    sr, cr = math.sin(math.radians(roll)), math.cos(math.radians(roll))
    ha = add(mul(e_p, -cr), mul(e_y, sr))
    return tip, ha


class Solver:
    def __init__(self, rig, weapon):
        self.rig = rig
        self.weapon = weapon
        self.twist = {}

    def _arm(self, side, shoulder_world, wrist, pole, hand_world, out, chest_rot):
        rig = self.rig
        arm, forearm, hand = f"{side}Arm", f"{side}ForeArm", f"{side}Hand"
        # 肘の向きの目標が腕の向きに近いと曲がる向きが飛ぶので、体の横の向きを足す
        d0 = norm(sub(wrist, shoulder_world))
        perp = length(sub(pole, mul(d0, dot(pole, d0)))) / max(length(pole), 1e-6)
        if perp < 0.5:
            outward = qrot(chest_rot, (1.0 if side == "Left" else -1.0, 0.0, 0.0))
            pole = add(pole, mul(outward, (0.5 - perp) * 2.0))
        mid, end, short = two_bone(shoulder_world, wrist, rig.upper[side], rig.fore[side], pole)
        d = norm(sub(end, shoulder_world))
        s = norm(sub(pole, mul(d, dot(pole, d))))
        hinge = cross(s, d)
        upper = frame_from(None, rig.hinge[arm], sub(mid, shoulder_world), hinge)
        lower = frame_from(None, rig.hinge[forearm], sub(end, mid), hinge)
        # 手のねじれは前のコマから続く値にして、半分より少し多くを前腕で受ける（±180 度で飛ばさない）
        twist = swing_twist_y(qmul(qconj(lower), hand_world))
        last = self.twist.get(side)
        if last is not None:
            while twist - last > 180.0:
                twist -= 360.0
            while twist - last < -180.0:
                twist += 360.0
        self.twist[side] = twist
        lower = qmul(lower, qaxis((0, 1, 0), 0.6 * twist))
        out[arm] = upper
        out[forearm] = lower
        out[hand] = hand_world
        return short

    def _leg(self, side, hip_world, ankle, foot_world, yaw, out, hips_rot):
        rig = self.rig
        up, lo = f"{side}UpLeg", f"{side}Leg"
        sign = 1.0 if side == "Left" else -1.0
        fwd = qrot(qaxis((0, 1, 0), yaw), (sign * 0.18, 0.0, 1.0))
        pole = add(fwd, mul(qrot(hips_rot, (0, 0, 1)), 0.4))
        mid, end, short = two_bone(hip_world, ankle, rig.thigh[side], rig.shin[side], pole)
        d = norm(sub(end, hip_world))
        s = norm(sub(pole, mul(d, dot(pole, d))))
        hinge = cross(s, d)
        out[up] = frame_from(None, rig.hinge[up], sub(mid, hip_world), hinge)
        out[lo] = frame_from(None, rig.hinge[lo], sub(end, mid), hinge)
        out[f"{side}Foot"] = foot_world
        return short

    def pose(self, c, root_z=0.0):
        """チャンネルの値 c から、骨の世界の回転の表と Hips の位置と確かめの値を返す"""
        rig, w = self.rig, self.weapon
        world = {}
        qs = qaxis((0, 1, 0), c["spin"])

        # 腰
        hips_pos = add(rig.rest_pos["Hips"], (c["hx"], c["hy"], c["hz"]))
        hips_q = qmul(qmul(qs, euler(c["hyaw"], c["hpitch"], c["hroll"])), rig.rest_rot["Hips"])
        world["Hips"] = hips_q

        # 背骨（胸の回転を3本に分ける）
        pos = {"Hips": hips_pos}
        parent_q, parent_pos = hips_q, hips_pos
        for name, part in (("Spine02", 0.25), ("Spine01", 0.35), ("Spine", 0.4)):
            b = rig.bones[name]
            p = add(parent_pos, qrot(parent_q, b["t"]))
            q = qmul(qmul(parent_q, b["r"]), euler(c["cyaw"] * part, c["cpitch"] * part, c["croll"] * part))
            world[name], pos[name] = q, p
            parent_q, parent_pos = q, p
        chest_q, chest_pos = parent_q, parent_pos

        # 首と頭（見る向き。体の回転の半分を首で受ける）
        look = qmul(qs, euler(c["hdyaw"], c["hdpitch"], c["hdroll"]))
        neck_b = rig.bones["neck"]
        neck_base = qmul(chest_q, neck_b["r"])
        neck_q = qslerp(neck_base, qmul(look, rig.rest_rot["neck"]), 0.5)
        world["neck"] = neck_q
        neck_pos = add(chest_pos, qrot(chest_q, neck_b["t"]))
        world["Head"] = qmul(look, rig.rest_rot["Head"])
        head_pos = add(neck_pos, qrot(neck_q, rig.bones["Head"]["t"]))
        pos["Head"] = head_pos

        # 刀（g は右手の握る位置）。胴の回転と一緒に動かさず、腰の水平の位置からの円柱の座標で書く
        ang = math.radians(c["gy"])
        g = (
            hips_pos[0] - rig.rest_pos["Hips"][0] + c["gx"] + c["gr"] * math.sin(ang),
            c["gh"],
            hips_pos[2] - rig.rest_pos["Hips"][2] + c["gr"] * math.cos(ang),
        )
        spin_q = qs
        g_rel = sub(g, (hips_pos[0], g[1], hips_pos[2]))
        g = add((hips_pos[0], g[1], hips_pos[2]), qrot(spin_q, g_rel))
        tip, ha = tip_axes(c["ty"] + c["spin"], c["tp"], c["tr"])
        ue = mul(ha, -1.0)
        migi = cross(tip, ue)
        weapon_q = qfrom_cols(migi, ue, mul(tip, -1.0))
        right_q = qmul(qmul(weapon_q, qconj(w.mount)), FLIP)
        fingers_r = qrot(right_q, (0, 1, 0))

        # 左手の向き（指は刃の側、親指は切っ先の側）
        a = math.radians(w.left_taoshi)
        fingers_l = add(mul(tip, math.cos(a)), mul(ha, math.sin(a)))
        thumb_l = add(mul(tip, math.sin(a)), mul(ha, -math.cos(a)))
        left_q = frame_from(None, rig.thumb["Left"], fingers_l, thumb_l)

        # 鎖骨は手の向きへ少し動かす。届かなければ握る位置を肩へ寄せ、両手を柄に残す
        def clav(side, wrist):
            b = rig.bones[f"{side}Shoulder"]
            start = add(chest_pos, qrot(chest_q, b["t"]))
            base = qmul(chest_q, b["r"])
            y0 = qrot(base, (0, 1, 0))
            to = norm(sub(wrist, start))
            k = 0.3
            newy = norm(lerp(y0, to, k))
            q = qmul(qbetween(y0, newy), base)
            arm_t = rig.bones[f"{side}Arm"]["t"]
            return q, add(start, qrot(q, arm_t))

        lgap = c["lgap"]
        side_r = qrot(chest_q, (-1.0, 0.0, 0.0))
        side_l = qrot(chest_q, (1.0, 0.0, 0.0))
        down = (0.0, -1.0, 0.0)
        pole_r = add(mul(down, math.cos(math.radians(c["relb"]))), mul(side_r, math.sin(math.radians(c["relb"]))))
        pole_l = add(mul(down, math.cos(math.radians(c["lelb"]))), mul(side_l, math.sin(math.radians(c["lelb"]))))
        # 左手の重み lw。1 で柄の上、0 で胸から見た (lhx, lhy, lhz) へ離す（担ぐ間は下げ、片手で振る間は広げて釣り合いを取る）
        lw = max(0.0, min(1.0, c["lw"]))
        free_left_q = qmul(chest_q, qmul(qconj(rig.rest_rot["Spine"]), rig.rest_rot["LeftHand"]))
        free_left_q = qmul(free_left_q, qaxis((0, 0, 1), -70.0))
        moved = 0.0
        for _ in range(8):
            wrist_r = sub(g, mul(fingers_r, w.ichi))
            hilt_l = sub(g, mul(tip, lgap))
            wrist_l = sub(hilt_l, mul(fingers_l, w.ichi))
            b_l = rig.bones["LeftShoulder"]
            free_at = add(add(chest_pos, qrot(chest_q, b_l["t"])), qrot(chest_q, (c["lhx"], c["lhy"], c["lhz"])))
            wrist_l = lerp(free_at, wrist_l, lw)
            # 離す途中と握り直す途中は肩の外を回す（まっすぐ移すと手が肩を通り、腕が1コマで裏返る）
            bulge = math.sin(math.pi * lw)
            wrist_l = add(wrist_l, qrot(chest_q, (24.0 * bulge, -10.0 * bulge, 6.0 * bulge)))
            qc_r, sh_r = clav("Right", wrist_r)
            qc_l, sh_l = clav("Left", wrist_l)
            over_r = length(sub(wrist_r, sh_r)) - (rig.upper["Right"] + rig.fore["Right"] - 0.5)
            over_l = 0.0 if lw < 0.5 else length(sub(wrist_l, sh_l)) - (rig.upper["Left"] + rig.fore["Left"] - 0.5)
            if over_r <= 0.01 and over_l <= 0.01:
                break
            if over_r >= over_l:
                step = mul(norm(sub(sh_r, wrist_r)), over_r)
            else:
                step = mul(norm(sub(sh_l, wrist_l)), over_l)
            g = add(g, step)
            moved += length(step)

        world["RightShoulder"], world["LeftShoulder"] = qc_r, qc_l
        short_r = self._arm("Right", sh_r, wrist_r, pole_r, right_q, world, chest_q)
        left_q = qslerp(free_left_q, left_q, lw)
        short_l = self._arm("Left", sh_l, wrist_l, pole_l, left_q, world, chest_q)

        # 足
        shorts = 0.0
        for side, pre, sign in (("Left", "lf", 1.0), ("Right", "rf", -1.0)):
            foot, toe = f"{side}Foot", f"{side}ToeBase"
            yaw, heel = c[pre + "y"], c[pre + "p"]
            ball_rest = rig.rest_pos[toe]
            ball = (
                ball_rest[0] + c[pre + "x"],
                ball_rest[1] + c[pre + "u"],
                ball_rest[2] + c[pre + "z"] + c[pre + "w"] - root_z,
            )
            turn = qaxis((0, 1, 0), yaw)
            foot_q = qmul(qmul(turn, qaxis((1, 0, 0), heel)), rig.rest_rot[foot])
            ankle = add(ball, qrot(qmul(turn, qaxis((1, 0, 0), heel)), sub(rig.rest_pos[foot], ball_rest)))
            hip_t = rig.bones[f"{side}UpLeg"]["t"]
            hip_world = add(hips_pos, qrot(hips_q, hip_t))
            shorts = max(shorts, self._leg(side, hip_world, ankle, foot_q, yaw, world, hips_q))
            world[toe] = qmul(turn, rig.rest_rot[toe])

        # 確かめる値
        tip_pos = add(g, mul(tip, w.tip))
        check = {
            "tip": tip_pos,
            "g": g,
            "moved": moved,
            "short_r": short_r,
            "short_l": short_l,
            "short_leg": shorts,
            "head": head_pos,
            "chest": chest_pos,
            "tipdir": tip,
        }
        return world, hips_pos, check

    def locals_of(self, world, hips_pos):
        """世界の回転から、GLB のトラックと同じ親から見た回転にする"""
        rig = self.rig
        tracks = {}
        for name in rig.order:
            if name not in world:
                continue
            parent = rig.bones[name]["parent"]
            if parent:
                tracks[name] = qmul(qconj(world[parent]), world[name])
            else:
                tracks[name] = world[name]
        return tracks, hips_pos


class Clip:
    def __init__(self, name, length_s, keys, hits=(), adv=None, lag=None, label="", base=None):
        self.name = name
        self.length = length_s
        self.keys = keys
        self.hits = list(hits)
        self.adv = adv
        self.lag = lag or {}
        self.label = label
        self.base = base or {}

    def curves(self):
        channels = {}
        for t, values in self.keys:
            for name, value in values.items():
                if name not in DEFAULTS:
                    raise ValueError(f"{self.name}: チャンネル {name} は無い")
                channels.setdefault(name, []).append((t, value))
        return {name: Curve(sorted(keys, key=lambda k: k[0])) for name, keys in channels.items()}

    def root_z(self, t):
        if not self.adv:
            return 0.0
        t0, t1, dist = self.adv
        if t <= t0:
            return 0.0
        if t >= t1:
            return dist
        return dist * (t - t0) / (t1 - t0)

    def channels_at(self, curves, t):
        values = dict(DEFAULTS)
        values.update(self.base)
        for name, curve in curves.items():
            lag = self.lag.get(GROUP_OF[name], 0.0)
            values[name] = curve.at(t - lag)
        return values


def bake(clip, solver):
    """クリップを毎コマの骨の回転にする。返すのは JSON にする表"""
    curves = clip.curves()
    solver.twist = {}
    last_q = {}
    pop = 0.0
    frames = int(round(clip.length * FPS)) + 1
    tracks = {}
    hips = []
    tips = []
    worst = {"moved": 0.0, "short_r": 0.0, "short_l": 0.0, "short_leg": 0.0, "head": 1e9, "ground": 1e9}
    for i in range(frames):
        t = i / FPS
        c = clip.channels_at(curves, t)
        world, hips_pos, check = solver.pose(c, clip.root_z(t))
        local, hp = solver.locals_of(world, hips_pos)
        for name, q in local.items():
            tracks.setdefault(name, []).append([round(x, 5) for x in q])
            if name in last_q and ("Arm" in name or "Hand" in name):
                d = abs(sum(a * b for a, b in zip(q, last_q[name])))
                pop = max(pop, math.degrees(2.0 * math.acos(min(1.0, d))))
            last_q[name] = q
        hips.append([round(x, 3) for x in hp])
        tips.append([round(x, 1) for x in check["tip"]])
        for key in ("moved", "short_r", "short_l", "short_leg"):
            worst[key] = max(worst[key], check[key])
        worst["ground"] = min(worst["ground"], check["tip"][1])
        # 刃と頭の近さ（頭の中心は Head の骨から上へ 24 cm）
        center = add(check["head"], (0.0, 24.0, 2.0))
        g, tip = check["g"], check["tip"]
        ab = sub(tip, g)
        k = max(0.0, min(1.0, dot(sub(center, g), ab) / dot(ab, ab)))
        worst["head"] = min(worst["head"], length(sub(center, add(g, mul(ab, k)))))
    return {
        "name": clip.name,
        "label": clip.label,
        "fps": FPS,
        "length": clip.length,
        "frames": frames,
        "hits": clip.hits,
        "adv": clip.adv,
        "hips": hips,
        "tracks": tracks,
        "tips": tips,
        "check": {**{k: round(v, 2) for k, v in worst.items()}, "pop": round(pop, 1)},
    }


def build_all(rig, weapon, clips, out_path):
    solver = Solver(rig, weapon)
    result = {"weapon": weapon.name, "taoshi": weapon.taoshi, "ichi": weapon.ichi, "clips": {}}
    for clip in clips:
        result["clips"][clip.name] = bake(clip, solver)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "w") as f:
        json.dump(result, f, separators=(",", ":"))
    return result
