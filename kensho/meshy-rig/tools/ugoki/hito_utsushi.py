"""金鬼の手作りのクリップ（kanaoni.py）を借りていた将の通常を、その人物の骨の表へ写す部品（#689）。

骨の回転は、公開したクリップを流していた時と同じ（金鬼の体で解いた Bone.Transform を、そのまま相手の骨に当てる）。区間と打つコマの合わせ方も
Motions.luau の knotsOf と同じ。足だけを、サーバーの踏み込み（Fumikomi）に合わせて相手の体で解き直す。fumi の書き方は hito_tezukuri.py と同じ。
秒は Config.luau の Kata 節の、攻撃の速さで割る前の秒。
"""

import math

from hito import Hito
from hito_fumikomi import SUSUMI
from hito_nameraka import BONES, kakudo, modosu
from hito_tezukuri import FPS, Tezukuri
from rig import add, cross, dot, length, mul, norm, qaxis, qmul, qnorm, qrot, qslerp, sub
from solve import Curve, Solver

# 攻撃の速さが 1.2 倍の将で測った SUSUMI を、画面の秒へ戻す割合
SUSUMI_HAYASA = 1.2
# 公開したクリップの腰の移動の、1 スタッドへの倍率（刃の Model.Scale）
KOUKAI_SHAKUDO = 1 / 34
ASHI = ("UpLeg", "Leg", "Foot", "ToeBase")


def _mawasu(a, b):
    """向き a を向き b へ、一番短く回す回転"""
    a, b = norm(a), norm(b)
    c = cross(a, b)
    return qnorm((c[0], c[1], c[2], 1.0 + dot(a, b)))


class Utsushi(Tezukuri):
    """moto は solve.py の Clip、moto_solver はそれを解く金鬼の体。rig は写す先の体。kata は (予兆, 判定, 後隙, 踏み込み)、kukan は Motions の区間 (from, to, kamae, utsu, zan)、hayasa は攻撃の速さ（クリップと踏み込みは、割った後の秒で流れる）"""

    def __init__(self, name, moto, moto_solver, rig, kata, kukan, hayasa, stud, fumi=None, hajime=None, mae=None, tsunagu=False, memo=""):
        yobi, hantei, kougeki, fumikomi = kata
        self.name, self.moto, self.moto_solver, self.memo, self.tsunagu = name, moto, moto_solver, memo, tsunagu
        self.length, self.utsu, self.fumikomi = round(yobi + hantei + kougeki, 4), yobi, fumikomi
        self.hayasa = hayasa
        self.fps, self.loop, self.furi, self.de = 60, False, None, None
        self.stud, self.fumi, self.hajime, self.mae = stud, fumi, hajime, mae
        self.solver, self.moto_hito = Solver(rig, None), Hito(moto_solver.rig)
        self._curves, self._sage, self._oboe = moto.curves(), None, {}
        hajime, owari, kamae, utsu, zan = kukan
        b = hayasa
        self._toki = [(0.0, hajime), (yobi - (utsu - kamae) * b, kamae), (yobi, utsu), (yobi + (zan - utsu) * b, zan), (self.length, owari)]

    def susumi(self, t):
        k = self.hayasa / SUSUMI_HAYASA
        t0, t1 = self.utsu + SUSUMI[0] * k, self.utsu + SUSUMI[1] * k
        return self.fumikomi * self.stud * max(0.0, min(1.0, (t - t0) / (t1 - t0)))

    def clip_no_byo(self, t):
        for (a, x), (b, y) in zip(self._toki, self._toki[1:]):
            if t <= b:
                return x + (y - x) * (t - a) / (b - a)
        return self._toki[-1][1]

    def utsusu(self, t):
        """秒 t の (Transform の回転, Hips のずれ, 骨の世界の回転, 骨の位置)。足を直す前"""
        k = round(t, 5)
        if k not in self._oboe:
            byo = self.clip_no_byo(t)
            world, hips, _ = self.moto_solver.pose(self.moto.channels_at(self._curves, byo), self.moto.root_z(byo))
            qs, moved = self.moto_hito.transforms(world, hips)
            rig = self.solver.rig
            zure = sub(hips, self.moto_solver.rig.rest_pos["Hips"])
            self._oboe[k] = (qs, zure, *modosu(rig, qs, add(rig.rest_pos["Hips"], zure)))
        return self._oboe[k]

    def moto_no_ashi(self, t, pre):
        rig, side = self.solver.rig, "Left" if pre == "lf" else "Right"
        _, _, world, pos = self.utsusu(t)
        toe, foot = f"{side}ToeBase", f"{side}Foot"
        zure = sub(pos[toe], rig.rest_pos[toe])
        a, b = sub(pos[toe], pos[foot]), sub(rig.rest_pos[toe], rig.rest_pos[foot])
        muki = math.degrees(math.atan2(a[0], a[2]) - math.atan2(b[0], b[2]))
        kakato = math.degrees(math.atan2(-a[1], math.hypot(a[0], a[2])) - math.atan2(-b[1], math.hypot(b[0], b[2])))
        return zure[0], zure[2], max(0.0, zure[1]), muki, max(0.0, kakato)

    def koshi_z(self, t):
        return self.utsusu(t)[1][2]

    def moto_ka(self, pre):
        """足 pre（lf・rf）を元のクリップのまま動かすか"""
        return not self.fumi or pre[0] not in self.fumi

    def oroshi(self, pre, t):
        """元のクリップのままの足の、着く所をずらす長さ（無ければ None）"""
        return None

    def _orosu(self, side, hip, ankle, moto_world, moto_pos, world):
        """足首を ankle へ移す。膝の向きと足の向きは元のクリップのまま（_leg は膝の向きを決め直すので、途中から使うと脚が回る）"""
        momo, sune = f"{side}UpLeg", f"{side}Leg"
        rig = self.solver.rig
        a, b = rig.thigh[side], rig.shin[side]
        muki = sub(ankle, hip)
        d = min(length(muki), (a + b) * 0.999)
        n = norm(muki)
        hiza0 = sub(moto_pos[sune], moto_pos[momo])
        yoko = sub(hiza0, mul(n, dot(hiza0, n)))
        x = (a * a - b * b + d * d) / (2 * d)
        hiza = add(mul(n, x), mul(norm(yoko), math.sqrt(max(0.0, a * a - x * x))))
        sune0 = sub(moto_pos[f"{side}Foot"], moto_pos[sune])
        world[momo] = qmul(_mawasu(hiza0, hiza), moto_world[momo])
        world[sune] = qmul(_mawasu(sune0, sub(mul(n, d), hiza)), moto_world[sune])

    def _motomeru(self, t):
        c = {"hy": 0.0, "t": t}
        for pre in ("lf", "rf"):
            c[pre + "x"], c[pre + "z"], c[pre + "u"], c[pre + "y"], c[pre + "p"] = self.ashi(t, pre)
        return c

    def tokihogusu(self, c):
        """値の表 c（_motomeru の形）の姿。骨の世界の回転・Hips の位置・脚の伸び（脚の長さとの比）"""
        rig = self.solver.rig
        _, _, moto_world, moto_pos = self.utsusu(c["t"])
        world, hips = dict(moto_world), add(moto_pos["Hips"], (0.0, c["hy"], 0.0))
        nobi = 0.0
        for side, pre in (("Left", "lf"), ("Right", "rf")):
            foot, toe = f"{side}Foot", f"{side}ToeBase"
            if self.moto_ka(pre):
                # 元のクリップのままの足。腰を下げた分だけ脚を曲げ直す
                hip = add(hips, qrot(world["Hips"], rig.bones[f"{side}UpLeg"]["t"]))
                zure = self.oroshi(pre, c["t"])
                if zure:
                    self._orosu(side, hip, add(moto_pos[foot], zure), moto_world, moto_pos, world)
                elif c["hy"]:
                    self.solver._leg(side, hip, moto_pos[foot], moto_world[foot], c[pre + "y"], world, world["Hips"])
                    world[toe] = moto_world[toe]
                continue
            turn = qaxis((0, 1, 0), c[pre + "y"])
            katamuki = qmul(turn, qaxis((1, 0, 0), c[pre + "p"]))
            ankle = add(add(rig.rest_pos[toe], (c[pre + "x"], c[pre + "u"], c[pre + "z"])), qrot(katamuki, sub(rig.rest_pos[foot], rig.rest_pos[toe])))
            hip = add(hips, qrot(world["Hips"], rig.bones[f"{side}UpLeg"]["t"]))
            self.solver._leg(side, hip, ankle, qmul(katamuki, rig.rest_rot[foot]), c[pre + "y"], world, world["Hips"])
            world[toe] = qmul(turn, rig.rest_rot[toe])
            nobi = max(nobi, length(sub(ankle, hip)) / (rig.thigh[side] + rig.shin[side]))
        return world, hips, nobi

    def nobi(self, c):
        return self.tokihogusu(c)[2]

    def yaku(self, h):
        rots, hips, positions, worlds, last, tobi = [], [], [], [], None, 0.0
        for i in range(int(round(self.length * FPS)) + 1):
            t = min(self.length, i / FPS)
            moto_qs = self.utsusu(t)[0]
            if self.fumi:
                world, koshi, _ = self.tokihogusu(self.channels_at(t))
                toita, moved = h.transforms(world, koshi)
                # 上半身は写した値をそのまま使う
                qs = [b if any(a in n for a in ASHI) and "Arm" not in n else a_ for n, a_, b in zip(BONES, moto_qs, toita)]
            else:
                koshi = self.utsusu(t)[3]["Hips"]
                qs, moved = list(moto_qs), h.transforms(self.utsusu(t)[2], koshi)[1]
            if last:
                qs = [tuple(-x for x in q) if sum(a * b for a, b in zip(q, p)) < 0 else q for q, p in zip(qs, last)]
                tobi = max(tobi, max(kakudo(a, b) for a, b in zip(qs, last)))
            last = qs
            rots.append(qs)
            hips.append(moved)
            w, p = modosu(h.rig, qs, koshi)
            worlds.append(w)
            positions.append(p)
        return {"rots": rots, "hips": hips, "pos": positions, "world": worlds, "check": {"short_r": 0.0, "short_l": 0.0, "short_leg": 0.0, "pop": round(tobi, 2)}}


class UtsushiKoukai(Utsushi):
    """公開したクリップを流していた操作キャラクターの段を、その人物の骨の表へ写す。path は公開したクリップのキー（骨ごとの Pose の回転軸・角・位置。
    Studio の AnimationClipProvider で読んだ物。手元の GLB とは骨が 10〜30 度違うので使わない）、kukan は Motions.luau の MeshySources の区間 (from, to, utsu)、
    dan は dan_of の表。fumi に書かない足は、元のクリップのまま動かす"""

    def __init__(self, name, path, rig, dan, kukan, stud, fumi=None, mae=None, tsunagu=False, memo=""):
        self.name, self.memo, self.tsunagu, self.dan = name, memo, tsunagu, dan
        self.length, self.utsu = round(dan["Startup"] + dan["Active"] + dan["Recovery"], 4), dan["Startup"]
        self.fps, self.loop, self.furi, self.de = 60, False, None, None
        self.stud, self.fumi, self.mae = stud, fumi, mae
        self.solver, self._sage, self._oboe = Solver(rig, None), None, {}
        hajime, owari, utsu = kukan
        self._toki = [(0.0, hajime), (self.utsu, utsu), (self.length, owari)]
        self._yomu(path)

    def _yomu(self, path):
        self._koma = []
        with open(path) as f:
            for line in f:
                byo, hone = line.strip().split("|")
                kaiten, koshi = {}, None
                for x in hone.split(";"):
                    mei, *v = x.split()
                    v = [float(a) for a in v]
                    s = math.sin(v[3] / 2)
                    kaiten[mei] = qnorm((v[0] * s, v[1] * s, v[2] * s, math.cos(v[3] / 2)))
                    if mei == "Hips":
                        koshi = v[4:]
                self._koma.append((float(byo), kaiten, koshi))

    def susumi(self, t):
        return Tezukuri.susumi(self, t)

    def utsusu(self, t):
        k = round(t, 5)
        if k not in self._oboe:
            byo = self.clip_no_byo(t)
            i = min(max(j for j, x in enumerate(self._koma) if x[0] <= byo), len(self._koma) - 2)
            (t0, a, p), (t1, b, q) = self._koma[i], self._koma[i + 1]
            w = min(1.0, (byo - t0) / (t1 - t0))
            qs = [qslerp(a[n], b[n], w) if n in a else (0.0, 0.0, 0.0, 1.0) for n in BONES]
            rig = self.solver.rig
            zure = (0.0, (p[1] + (q[1] - p[1]) * w) * KOUKAI_SHAKUDO * self.stud, 0.0)
            self._oboe[k] = (qs, zure, *modosu(rig, qs, add(rig.rest_pos["Hips"], zure)))
        return self._oboe[k]


class UtsushiKata(UtsushiKoukai):
    """公開したクリップを流していた将の型を写す。kata は (当たる秒の並び, 長さ, 1 回の当たりごとの踏み込み) で、秒は攻撃の速さ hayasa で割る前。
    kukan は Motions.luau の MeshySources の区間 (from, to, 打つ秒の並び)。hajime は待機の足。oroshi は、元のまま動かす足（蹴り足など）を下ろす所
    {"r": (ずらし始める秒, 着く秒, 左右, 前後)}。着いた後はそこに残す。susumi_ma は体が前へ進む間（当たる秒から。省くと SUSUMI）"""

    def __init__(self, name, path, rig, kata, kukan, hayasa, stud, fumi=None, hajime=None, oroshi=None, susumi_ma=None, memo=""):
        utsu, nagasa, self.fumikomi = kata
        self._oroshi = oroshi or {}
        self._ma = susumi_ma or tuple(x * hayasa / SUSUMI_HAYASA for x in SUSUMI)
        self.name, self.memo, self.tsunagu, self.hayasa = name, memo, False, hayasa
        self.length, self.utsu = nagasa, list(utsu) if len(utsu) > 1 else utsu[0]
        self.fps, self.loop, self.furi, self.de = 60, False, None, None
        self.stud, self.fumi, self.hajime, self.mae = stud, fumi, hajime, None
        self.solver, self._sage, self._oboe = Solver(rig, None), None, {}
        self._utsu = list(utsu)
        self._toki = [(0.0, kukan[0]), *zip(utsu, kukan[2]), (self.length, kukan[1])]
        self._yomu(path)

    def susumi(self, t):
        out = 0.0
        for u in self._utsu:
            t0, t1 = u + self._ma[0], u + self._ma[1]
            out += self.fumikomi * self.stud * max(0.0, min(1.0, (t - t0) / (t1 - t0)))
        return out

    def oroshi(self, pre, t):
        if pre[0] not in self._oroshi or t <= self._oroshi[pre[0]][0]:
            return None
        t0, t1, x, z = self._oroshi[pre[0]]
        rig, st = self.solver.rig, self.stud
        toe, koshi = self.utsusu(t)[3]["LeftToeBase" if pre == "lf" else "RightToeBase"], rig.rest_pos["Hips"]
        w = min(1.0, (t - t0) / (t1 - t0))
        w = w * w * (3 - 2 * w)
        return ((koshi[0] + x * st - toe[0]) * w, 0.0, (koshi[2] + z * st - toe[2]) * w)
