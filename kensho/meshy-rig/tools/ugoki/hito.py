"""人物ごとの動き（#194）の本体。両手を自由に置けるキーから、毎コマの骨の回転を解く。

solve.py（#141。両手を柄に置く）と違い、武器は要らない。手首の位置と手の向きを左右べつべつに書く。
座標は GLB のまま（体の前が +Z、体の左が +X、上が +Y）。長さは体ごとの比で書くので、同じキーを違う体格のリグで解ける。

- 腰の位置と足のずれ: 脚の長さ（腿 + 脛）を 1 とした比
- 手首の位置: 肩（Arm の骨の根元）から、腕の長さ（上腕 + 前腕）を 1 とした比。向きは体の正面を向いた軸（spin だけ回る。
  胸をひねっても軸は回らないので、相手のいる正面へ向けた突きや投げをそのまま書ける）
- o は体の外（左手は +X、右手は -X）、u は上、f は前

出力は Bone.Transform の値（FBX で取り込んだ骨の体。glb_data.luau・testplay_text.py と同じ直し方）で、
src/shared/Ugoki<人物>.luau に書く（hito_clips.py）。公開もアップロードもしない。
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from rig import (  # noqa: E402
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
    qmul,
    qrot,
    qslerp,
    sub,
    two_bone,
)
from solve import Curve, Solver  # noqa: E402

# 解くコマ数/秒。書き出すコマ数（Clip.fps）はこれを割り切る数
FPS = 60
FLIP = (0.0, 1.0, 0.0, 0.0)
SKIP = ("head_end", "headfront")
# 骨の並び（src/shared/Ugoki.luau の BONES と同じ順）
BONES = (
    "Hips",
    "Spine02",
    "Spine01",
    "Spine",
    "neck",
    "Head",
    "LeftShoulder",
    "LeftArm",
    "LeftForeArm",
    "LeftHand",
    "RightShoulder",
    "RightArm",
    "RightForeArm",
    "RightHand",
    "LeftUpLeg",
    "LeftLeg",
    "LeftFoot",
    "LeftToeBase",
    "RightUpLeg",
    "RightLeg",
    "RightFoot",
    "RightToeBase",
)

# チャンネルの既定の値（腕を体の横へ下ろした立ち）
DEFAULTS = {
    "spin": 0.0,
    "hx": 0.0, "hy": 0.0, "hz": 0.0, "hyaw": 0.0, "hpitch": 0.0, "hroll": 0.0,
    "cyaw": 0.0, "cpitch": 0.0, "croll": 0.0,
    "hdyaw": 0.0, "hdpitch": 0.0, "hdroll": 0.0,
    # 手首の位置（o 外・u 上・f 前）、肘の向き（0 が下、90 が外）と後ろへ引く分。
    # 手の向きは前腕から見た角度で書く（世界の向きで書くと、腕の向きと重なる所で 1 コマで裏返る）。
    # tw は前腕のねじり（0 は T 字の姿のまま = 下げた腕で掌が体の側、前へ出した腕で掌が下。+ で親指が外・上へ回る）、
    # wf は手首を掌の側へ折る角度（- で甲の側）、ws は親指の側へ傾ける角度
    "ro": 0.22, "ru": -0.93, "rf": 0.06, "relb": 35.0, "relbz": 0.3, "rtw": 0.0, "rwf": 0.0, "rws": 0.0,
    "lo": 0.22, "lu": -0.93, "lf": 0.06, "lelb": 35.0, "lelbz": 0.3, "ltw": 0.0, "lwf": 0.0, "lws": 0.0,
    # 足（親指の付け根のずれ。o 外・f 前・u 上げる）、つま先を外へ開く角度、かかとを上げる角度
    "rgo": 0.0, "rgf": 0.0, "rgu": 0.0, "rgy": 0.0, "rgp": 0.0,
    "lgo": 0.0, "lgf": 0.0, "lgu": 0.0, "lgy": 0.0, "lgp": 0.0,
}

GROUPS = {
    "hips": ("spin", "hx", "hy", "hz", "hyaw", "hpitch", "hroll"),
    "chest": ("cyaw", "cpitch", "croll"),
    "head": ("hdyaw", "hdpitch", "hdroll"),
    "right": ("ro", "ru", "rf", "relb", "relbz", "rtw", "rwf", "rws"),
    "left": ("lo", "lu", "lf", "lelb", "lelbz", "ltw", "lwf", "lws"),
    "feet": ("rgo", "rgf", "rgu", "rgy", "rgp", "lgo", "lgf", "lgu", "lgy", "lgp"),
}
GROUP_OF = {c: g for g, cs in GROUPS.items() for c in cs}

from hito_nameraka import NARASU_CH, OKURE, TEKUBI, TEKUBI_CH, kakudo, kubi, modosu, narasu, okure_of  # noqa: E402


def K(t, pose=None, **over):
    """キー。pose（値の表）に over を重ねる"""
    values = dict(pose or {})
    values.update(over)
    return (t, values)


def P(base, **over):
    values = dict(base)
    values.update(over)
    return values


class Clip:
    """name は Ugoki の動きの名前。length は秒。utsu は当たる時刻（無ければ None）。loop はくり返すか。
    lag は組（GROUPS）ごとに遅らせる秒。fps は書き出すコマ数/秒。furi は刃の軌跡を引く間（始めと終わりの秒）。
    adv は踏み込みでサーバーが体を前へ動かす間（始めの秒・終わりの秒・脚の長さを 1 とした距離）。渡した動きだけ、足の前後
    （lgf・rgf）を「始めに立っていた地面から」の値として読み、体が進んだ分を引いて書き出す（地面に着けた足が滑らない）。
    秒は画面で体が進む時刻（サーバーの時刻より少し遅れて届く）で書く。
    tsunagu は次の段へつなぐ動きか（終わりで構えへ戻さない。Ugoki.luau の TSUNAGI）。ashi は始めの足の踏み替え
    （(秒, 足のチャンネルの値の表) の並び）で、最後の秒までの足のキーをこれに置き換える。de は終わりで抜ける秒
    （無ければ Ugoki.DE。溜めの姿の TAME が短く抜ける）"""

    def __init__(self, name, length_s, keys, utsu=None, loop=False, lag=None, fps=20, memo="", furi=None, adv=None, tsunagu=False, ashi=None, de=None):
        self.name = name
        # 刃の軌跡を引く間（始めと終わりの秒。武器を振っている間。無ければ引かない）
        self.furi = furi
        self.length = length_s
        self.keys = keys
        self.utsu = utsu
        self.loop = loop
        self.lag = lag or {}
        self.fps = fps
        self.memo = memo
        self.adv = adv
        self.tsunagu = tsunagu
        self.ashi = ashi
        self.de = de
        # 姿から姿への移りを滑らかにするか（hito_nameraka.py。hito_clips.py の NAMERAKA の人物だけ。無ければ前と同じ表になる）
        self.nameraka = False
        # 滑らかにする動きに、組ごとの時差も足すか
        self.jisa = True
        # 組み直した足の運び（チャンネル → キーの並び。hito_ashi.py の okikae）
        self.ashi_kumi = None
        # 足が届くように腰を寄せて下げる割合（1/60 秒ごと。hito_ashi.py の todokaseru）
        self.koshi_tasu = None

    def susumi(self, t):
        """秒 t までに体が前へ進んだ長さ（脚の長さを 1 とした比。adv が無ければ 0）"""
        if not self.adv:
            return 0.0
        # 何度も踏み込む動き（乱舞）は、間の並び
        return sum(kyori * max(0.0, min(1.0, (t - t0) / (t1 - t0))) for t0, t1, kyori in (self.adv if isinstance(self.adv, list) else [self.adv]))

    def curves(self):
        channels = {}
        # キーは姿の全部（書いていない値は既定の値）。前後のキーの値を引き継がない
        for t, values in self.keys:
            for name in values:
                if name not in DEFAULTS:
                    raise ValueError(f"{self.name}: チャンネル {name} は無い")
            full = dict(DEFAULTS)
            full.update(values)
            for name, value in full.items():
                channels.setdefault(name, []).append((t, value))
        if self.ashi:
            made = self.ashi[-1][0]
            for name in GROUPS["feet"]:
                channels[name] = [(t, v[name]) for t, v in self.ashi] + [k for k in channels[name] if k[0] > made + 1e-6]
        channels.update(self.ashi_kumi or {})
        return {name: Curve(sorted(keys, key=lambda k: k[0])) for name, keys in channels.items()}

    def channels_at(self, curves, t):
        values = dict(DEFAULTS)
        kiki = okure_of(self, t) if self.nameraka and self.jisa else 0.0
        for name, curve in curves.items():
            kumi = GROUP_OF[name]
            lag = self.lag.get(kumi, 0.0)
            if kiki:
                if kumi not in self.lag:
                    lag += OKURE.get(kumi, 0.0) * kiki
                if name[1:] in TEKUBI_CH:
                    lag += TEKUBI * kiki
            values[name] = curve.at(t - lag)
            # 踵の上げ下げ・つま先の向き・体の回りは、1 コマで立ち上がらないように前後のコマとならす（着けたつま先は動かない）
            if self.nameraka and name in NARASU_CH and 1 / FPS <= t <= self.length - 1 / FPS:
                values[name] = (curve.at(t - lag - 1 / FPS) + 2 * values[name] + curve.at(t - lag + 1 / FPS)) / 4
        if self.nameraka:
            kubi(values)
        if self.adv:
            for name in ("lgf", "rgf"):
                values[name] -= self.susumi(t)
        if self.koshi_tasu:
            from hito_ashi import yoseru

            i = min(len(self.koshi_tasu) - 1, max(0, int(round(t * FPS))))
            values = yoseru(values, self.koshi_tasu[i])
        return values


def hayameru(clip, byo, made=None):
    """当たる時刻を byo 秒早めた写しを返す。始めから made 秒（無ければ当たる時刻）までを同じ割合で詰め、その後は形と速さを変えずに
    前へ寄せる。物を放る動きのように、当たりから決まった秒だけ前に始まる見た目があるときは、放り始めの秒を made に渡す"""
    owari = clip.utsu if made is None else made

    def toki(t):
        return t * (owari - byo) / owari if t <= owari else t - byo

    return Clip(
        clip.name, toki(clip.length), [(toki(t), v) for t, v in clip.keys], utsu=toki(clip.utsu), loop=clip.loop, lag=clip.lag, fps=clip.fps,
        memo=clip.memo, furi=clip.furi and tuple(toki(t) for t in clip.furi), adv=clip.adv and (toki(clip.adv[0]), toki(clip.adv[1]), clip.adv[2]),
        tsunagu=clip.tsunagu, ashi=clip.ashi and [(toki(t), v) for t, v in clip.ashi], de=clip.de,
    )


def tameru(clip, nobasu, kara, tsuku=None, hari=None, ashi="okure", owari=None):
    """当たりを nobasu 秒遅らせ、構えで張りつめる間を入れた写しを返す（チャージの溜め）。振りの速さと、当たりから先の形は変えない。

    kara は地面に立った構えに着く秒（元の動きの時刻）、tsuku は写しで構えに着く秒（無ければ、新しい当たりの 38% と kara の早い方。刃の溜めと
    同じ拍子）。hari は張りつめた終わりの姿（構えの値に足す差。無ければ構えのまま）。ashi は足の写し方で、"okure" は足の運びを
    丸ごと nobasu 秒遅らせ（溜めの間は前の足のまま立ち、振りに合わせて踏み込む。体が進む間 adv も遅らせるので、Config の AdvanceFrom も
    nobasu にする）、"issho" は体と同じ時刻に写す（その場で跳ぶ・沈む技）。owari は最後に当たる動きの終わる秒（元の時刻。無ければ最後の
    当たりの 0.06 秒後）で、そこから先を縮めて長さを同じにする"""
    utsu = list(clip.utsu) if isinstance(clip.utsu, (list, tuple)) else [clip.utsu]
    if owari is None:
        owari = utsu[-1] + 0.06
    tsuku = min(kara, (utsu[0] + nobasu) * 0.38) if tsuku is None else tsuku
    if not 0.0 < kara < utsu[0] <= owari < clip.length - nobasu or not 0.0 < tsuku < kara + nobasu:
        raise ValueError(f"{clip.name}: 溜めの秒の並びが合わない kara={kara} tsuku={tsuku} owari={owari}")

    def ato(t):
        """構えの後の時刻。当たりの動きが終わるまではそのまま遅らせ、戻りを縮める"""
        if t <= owari:
            return t + nobasu
        return clip.length - (clip.length - t) * (clip.length - owari - nobasu) / (clip.length - owari)

    def toki(t):
        return t * tsuku / kara if t <= kara else ato(t)

    curves = Clip(clip.name, clip.length, clip.keys).curves()
    kamae = {name: curve.at(kara) for name, curve in curves.items()}
    haru = {name: value + (hari or {}).get(name, 0.0) for name, value in kamae.items()}
    keys = [(toki(t), v) for t, v in clip.keys if t < kara - 1e-6] + [(tsuku, kamae), (kara + nobasu, haru)]
    keys += [(toki(t), v) for t, v in clip.keys if t > kara + 1e-6]
    fumi = clip.ashi
    if fumi and ashi == "okure":
        fumi = [(0.0, fumi[0][1])] + [(ato(t), v) for t, v in fumi]
    elif fumi:
        # 構えに着いた時の足で、張りつめる間は立つ
        maru = {name: Curve([(t, v[name]) for t, v in fumi]).at(kara) for name in fumi[0][1]}
        fumi = [(toki(t), v) for t, v in fumi if t < kara - 1e-6] + [(tsuku, maru), (kara + nobasu, maru)] + [(ato(t), v) for t, v in fumi if t > kara + 1e-6]
    shin = [round(t + nobasu, 4) for t in utsu]
    return Clip(
        clip.name, clip.length, keys, utsu=shin if isinstance(clip.utsu, (list, tuple)) else shin[0], loop=clip.loop, lag=clip.lag, fps=clip.fps,
        memo=clip.memo, furi=clip.furi and tuple(round(toki(t), 4) for t in clip.furi),
        adv=clip.adv and (clip.adv[0] + nobasu, clip.adv[1] + nobasu, clip.adv[2]), tsunagu=clip.tsunagu, ashi=fumi, de=clip.de,
    )


class Hito:
    def __init__(self, rig):
        self.rig = rig
        self.arms = Solver(rig, None)
        self.leg = (rig.thigh["Left"] + rig.shin["Left"] + rig.thigh["Right"] + rig.shin["Right"]) / 2.0
        self.arm = {s: rig.upper[s] + rig.fore[s] for s in ("Left", "Right")}
        # 休息の姿の、前腕から見た手の回転
        self.te = {
            s: qmul(qconj(rig.rest_rot[f"{s}ForeArm"]), rig.rest_rot[f"{s}Hand"]) for s in ("Left", "Right")
        }

    def reset(self):
        self.arms.twist = {}

    def pose(self, c):
        """チャンネルの値 c から、骨の世界の回転の表・骨の世界の位置の表・届かなかった長さを返す"""
        rig = self.rig
        world = {}
        qs = qaxis((0, 1, 0), c["spin"])
        pivot = (rig.rest_pos["Hips"][0], 0.0, rig.rest_pos["Hips"][2])

        hips_pos = add(rig.rest_pos["Hips"], qrot(qs, mul((c["hx"], c["hy"], c["hz"]), self.leg)))
        hips_q = qmul(qmul(qs, euler(c["hyaw"], c["hpitch"], c["hroll"])), rig.rest_rot["Hips"])
        world["Hips"] = hips_q
        pos = {"Hips": hips_pos}

        parent_q, parent_pos = hips_q, hips_pos
        for name, part in (("Spine02", 0.25), ("Spine01", 0.35), ("Spine", 0.4)):
            b = rig.bones[name]
            p = add(parent_pos, qrot(parent_q, b["t"]))
            q = qmul(qmul(parent_q, b["r"]), euler(c["cyaw"] * part, c["cpitch"] * part, c["croll"] * part))
            world[name], pos[name] = q, p
            parent_q, parent_pos = q, p
        chest_q, chest_pos = parent_q, parent_pos

        look = qmul(qs, euler(c["hdyaw"], c["hdpitch"], c["hdroll"]))
        neck_b = rig.bones["neck"]
        neck_q = qslerp(qmul(chest_q, neck_b["r"]), qmul(look, rig.rest_rot["neck"]), 0.5)
        world["neck"] = neck_q
        pos["neck"] = add(chest_pos, qrot(chest_q, neck_b["t"]))
        world["Head"] = qmul(look, rig.rest_rot["Head"])
        pos["Head"] = add(pos["neck"], qrot(neck_q, rig.bones["Head"]["t"]))

        shorts = {}
        for side, pre, sign in (("Left", "l", 1.0), ("Right", "r", -1.0)):
            b = rig.bones[f"{side}Shoulder"]
            start = add(chest_pos, qrot(chest_q, b["t"]))
            base = qmul(chest_q, b["r"])
            arm_t = rig.bones[f"{side}Arm"]["t"]
            sh0 = add(start, qrot(base, arm_t))
            a = self.arm[side]

            def jiku(o, u, f):
                return qrot(qs, (sign * o, u, f))

            wrist = add(sh0, mul(jiku(c[pre + "o"], c[pre + "u"], c[pre + "f"]), a))
            # 鎖骨は手の向きへ少し動かす
            y0 = qrot(base, (0, 1, 0))
            newy = norm(lerp(y0, norm(sub(wrist, start)), 0.25))
            clav_q = qmul(qbetween(y0, newy), base)
            sh = add(start, qrot(clav_q, arm_t))
            # 鎖骨で肩が動いた分、手首も一緒に動かす（腕の伸び具合を書いた値のままにする）
            wrist = add(wrist, sub(sh, sh0))
            world[f"{side}Shoulder"] = clav_q
            pos[f"{side}Shoulder"], pos[f"{side}Arm"] = start, sh
            rad = math.radians(c[pre + "elb"])
            pole = add(
                add(mul((0.0, -1.0, 0.0), math.cos(rad)), mul(jiku(1.0, 0.0, 0.0), math.sin(rad))),
                mul(jiku(0.0, 0.0, -1.0), c[pre + "elbz"]),
            )
            # 肘の向きの目標が腕の向きに近いと曲がる向きが飛ぶので、腕の向きに直交する後ろか下の向きを足す
            d0 = norm(sub(wrist, sh))
            perp = length(sub(pole, mul(d0, dot(pole, d0)))) / max(length(pole), 1e-6)
            if perp < 0.6:
                ushiro = jiku(0.0, 0.0, -1.0)
                shita = (0.0, -1.0, 0.0)
                tasu = ushiro if abs(dot(ushiro, d0)) < abs(dot(shita, d0)) else shita
                pole = add(pole, mul(tasu, (0.6 - perp) * 3.0))
            reach = min(length(sub(wrist, sh)), a - 1e-3)
            mid, end, short = two_bone(sh, wrist, rig.upper[side], rig.fore[side], pole)
            d = norm(sub(end, sh))
            yoko = norm(sub(pole, mul(d, dot(pole, d))))
            hinge = cross(yoko, d)
            arm, forearm, hand = f"{side}Arm", f"{side}ForeArm", f"{side}Hand"
            upper = frame_from(None, rig.hinge[arm], sub(mid, sh), hinge)
            lower = frame_from(None, rig.hinge[forearm], sub(end, mid), hinge)
            # 手は、休息の姿の前腕との関係に、ねじりと手首の曲げを足す。ねじりの 6 割は前腕で受ける
            twist = -sign * c[pre + "tw"]
            oya = rig.thumb[side]
            tenohira = cross((0.0, 1.0, 0.0), oya)
            mage = qmul(qaxis(oya, -sign * c[pre + "wf"]), qaxis(tenohira, c[pre + "ws"]))
            hand_q = qmul(qmul(qmul(lower, qaxis((0, 1, 0), twist)), self.te[side]), mage)
            world[arm] = upper
            world[forearm] = qmul(lower, qaxis((0, 1, 0), 0.6 * twist))
            world[hand] = hand_q
            shorts[side] = short
            d = norm(sub(wrist, sh))
            pos[f"{side}Hand"] = add(sh, mul(d, reach))
            pos[f"{side}ForeArm"] = add(sh, qrot(world[f"{side}Arm"], rig.bones[f"{side}ForeArm"]["t"]))

        short_leg = 0.0
        for side, pre, sign in (("Left", "lg", 1.0), ("Right", "rg", -1.0)):
            foot, toe = f"{side}Foot", f"{side}ToeBase"
            yaw = sign * c[pre + "y"] + c["spin"]
            heel = c[pre + "p"]
            rest_ball = rig.rest_pos[toe]
            off = mul((sign * c[pre + "o"], c[pre + "u"], c[pre + "f"]), self.leg)
            ball = add(add(pivot, qrot(qs, sub(rest_ball, pivot))), qrot(qs, off))
            turn = qmul(qaxis((0, 1, 0), yaw), qaxis((1, 0, 0), heel))
            foot_q = qmul(turn, rig.rest_rot[foot])
            ankle = add(ball, qrot(turn, sub(rig.rest_pos[foot], rest_ball)))
            hip_world = add(hips_pos, qrot(hips_q, rig.bones[f"{side}UpLeg"]["t"]))
            short_leg = max(short_leg, self.arms._leg(side, hip_world, ankle, foot_q, yaw, world, hips_q))
            world[toe] = qmul(qaxis((0, 1, 0), yaw), rig.rest_rot[toe])
            pos[f"{side}UpLeg"] = hip_world
            pos[f"{side}Leg"] = add(hip_world, qrot(world[f"{side}UpLeg"], rig.bones[f"{side}Leg"]["t"]))
            pos[foot] = add(pos[f"{side}Leg"], qrot(world[f"{side}Leg"], rig.bones[foot]["t"]))
            pos[toe] = add(pos[foot], qrot(foot_q, rig.bones[toe]["t"]))
        return world, pos, {"short_r": shorts["Right"], "short_l": shorts["Left"], "short_leg": short_leg}

    def te_no_muki(self, c, side):
        """チャンネルの値 c の手の、指の向きと掌の向く向き（o 外・u 上・f 前。spin の前の体の軸）"""
        world, _, _ = self.pose(c)
        sign = 1.0 if side == "Left" else -1.0
        q = qmul(qconj(qaxis((0, 1, 0), c["spin"])), world[f"{side}Hand"])
        yubi = qrot(q, (0.0, 1.0, 0.0))
        hira = qrot(q, mul(cross((0.0, 1.0, 0.0), self.rig.thumb[side]), sign))
        return (sign * yubi[0], yubi[1], yubi[2]), (sign * hira[0], hira[1], hira[2])

    def mukeru(self, pose, r=None, l=None):
        """立ちの値 pose の手を、指の向きと掌の向く向き（o 外・u 上・f 前）に一番近いねじりと手首の角度にした値の表を返す。
        r・l は (指の向き, 掌の向き)。キーの姿でだけ解き、間は角度で補間する（世界の向きで補間すると途中で裏返る）"""
        out = dict(pose)
        for side, pre, want in (("Right", "r", r), ("Left", "l", l)):
            if not want:
                continue
            yubi, hira = norm(want[0]), norm(want[1])

            def zure(tw, wf, ws):
                c = dict(DEFAULTS)
                c.update(out)
                c[pre + "tw"], c[pre + "wf"], c[pre + "ws"] = tw, wf, ws
                y, h = self.te_no_muki(c, side)
                # 手首を大きく折るほど少し損にして、同じ向きなら楽な角度を選ぶ
                return 2.0 * (1.0 - dot(y, yubi)) + (1.0 - dot(h, hira)) + 1e-5 * (abs(tw) + 2 * abs(wf) + 2 * abs(ws))

            best = None
            for tw in range(-150, 151, 30):
                for wf in range(-70, 71, 35):
                    for ws in (-30, 0, 30):
                        e = zure(tw, wf, ws)
                        if best is None or e < best[0]:
                            best = (e, tw, wf, ws)
            step = (15.0, 17.0, 15.0)
            for _ in range(5):
                _, tw0, wf0, ws0 = best
                for dt in (-step[0], 0.0, step[0]):
                    for df in (-step[1], 0.0, step[1]):
                        for ds in (-step[2], 0.0, step[2]):
                            tw = max(-160.0, min(160.0, tw0 + dt))
                            wf = max(-80.0, min(80.0, wf0 + df))
                            ws = max(-35.0, min(35.0, ws0 + ds))
                            e = zure(tw, wf, ws)
                            if e < best[0]:
                                best = (e, tw, wf, ws)
                step = (step[0] / 2, step[1] / 2, step[2] / 2)
            out[pre + "tw"], out[pre + "wf"], out[pre + "ws"] = round(best[1], 1), round(best[2], 1), round(best[3], 1)
        return out

    def transforms(self, world, hips_pos):
        """骨の世界の回転から、Bone.Transform の回転（骨の並び BONES の順）と Hips のずれ（GLB の長さ）にする"""
        rig = self.rig
        out = []
        for name in BONES:
            parent = rig.bones[name]["parent"]
            local = qmul(qconj(world[parent]), world[name]) if parent else world[name]
            rest = rig.bones[name]
            out.append(qmul(qmul(FLIP, qmul(qconj(rest["r"]), local)), FLIP))
        rest = rig.bones["Hips"]
        moved = qrot(FLIP, qrot(qconj(rest["r"]), sub(hips_pos, rest["t"])))
        return out, moved


def bake(clip, hito):
    """クリップを FPS コマ/秒で解く。返すのは、コマごとの Transform の回転・Hips のずれ・骨の位置と、確かめの値"""
    curves = clip.curves()
    hito.reset()
    frames = int(round(clip.length * FPS)) + 1
    rots, hips, positions, worlds = [], [], [], []
    worst = {"short_r": 0.0, "short_l": 0.0, "short_leg": 0.0, "pop": 0.0}
    last = None
    for i in range(frames):
        c = clip.channels_at(curves, i / FPS)
        world, pos, check = hito.pose(c)
        qs, moved = hito.transforms(world, pos["Hips"])
        if last:
            fixed = []
            for q, p in zip(qs, last):
                d = sum(a * b for a, b in zip(q, p))
                if d < 0:
                    q = tuple(-x for x in q)
                    d = -d
                worst["pop"] = max(worst["pop"], math.degrees(2.0 * math.acos(min(1.0, d))))
                fixed.append(q)
            qs = fixed
        last = qs
        rots.append(qs)
        hips.append(moved)
        positions.append(pos)
        worlds.append(world)
        for key in ("short_r", "short_l", "short_leg"):
            worst[key] = max(worst[key], check[key])
    if clip.nameraka:
        rots = narasu(clip, rots, {"Left": [curves["lgu"].at(i / FPS) for i in range(frames)], "Right": [curves["rgu"].at(i / FPS) for i in range(frames)]})
        worst["pop"] = max(kakudo(a, b) for m, r in zip(rots, rots[1:]) for a, b in zip(m, r))
        for i, r in enumerate(rots):
            worlds[i], positions[i] = modosu(hito.rig, r, positions[i]["Hips"])
    return {"rots": rots, "hips": hips, "pos": positions, "world": worlds, "check": {k: round(v, 2) for k, v in worst.items()}}
