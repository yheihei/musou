"""敵将の金鬼（#703。甲賀3）の動き。通常 3 段（槌打ち・焼き入れ・研ぎ上げ）、チャージ（鍛え直し）、金遁、構え。

操作キャラクターの金鬼（hito_kanaoni_sosa.py）とは別の動き。同じなのは包丁の担ぎ方（kanaoni.py の KATSUGI）と両手の握りの解き方（solve.py）だけで、
攻撃のキーはここに新しく書く。刀づくりの手順（打つ → 冷やす → 研ぐ → 鍛え直す）を大きな振りにし、振り終わった後の隙に、面を押さえて顔を
背ける乙女の仕草を入れる（攻撃の読みやすさは崩さない）。

秒は Config.luau の Kata 節の型から読む。足の運び fumi の書き方は hito_tezukuri.py と同じ。面に当てる左手（te）は、solve.py の左手では
手首が折れるので、頭から見た所へ腕を解き直す。
"""

import math
import os
import re

import hakaru
import kanaoni as moto_kanaoni
from hito_fumikomi import SUSUMI
from hito_tezukuri import Tezukuri
from rig import add, cross, dot, frame_from, lerp, mul, norm, qaxis, qbetween, qconj, qmul, qrot, qslerp, sub, swing_twist_y, two_bone
from solve import Clip, Curve, K, Solver, Weapon
from stance import P

KATSUGI = {**moto_kanaoni.KATSUGI, "lhx": 20.0, "lhy": -30.0, "lhz": 6.0}
# 腰が先に回り、胸・腕と続いて、刃は最後に付いてくる
LAG = {"hips": -0.05, "chest": -0.025, "grip": -0.01}

with open(os.path.join(moto_kanaoni.REPO, "src", "shared", "Config.luau")) as _f:
    _CONFIG = _f.read()


def kata_of(mei):
    """Config.luau の型 mei の (予備動作, 判定, 後隙, 踏み込み)"""
    i = _CONFIG.index(f"\n\t\t\t\t{mei} = {{\n")
    kata = _CONFIG[i : _CONFIG.index("\n\t\t\t\t\tHits = {", i)]

    def yomu(ran):
        m = re.search(r"\n\t\t\t\t\t" + ran + r" = ([\d.]+)", kata)
        return float(m.group(1)) if m else 0.0

    return tuple(yomu(ran) for ran in ("YobiDosa", "Active", "Recovery", "Fumikomi"))


# 面に当てた時の、指の向きと親指の向き（顔から見て。指は上へ・少し内へ、掌は顔へ）と、肘の向き（胸から見て）
MEN_YUBI, MEN_OYA, MEN_HIJI = (-0.42, 1.0, 0.05), (-0.15, 0.1, -1.0), (0.55, -0.8, 0.25)


class MenSolver(Solver):
    """左手を面へ当てられる Solver。c["_te"] は (重み, 右左, 上下, 前後) で、頭の骨から見た手首の所（GLB の長さ）。

    solve.py は、左手を柄から離す途中の手の向きを世界の向きのまま混ぜるので、前腕が 1 コマで裏返ることがある。ここでは、柄を持つ姿・下げた姿・
    面に当てた姿を別々に解いて、手首の所・肘の向き・前腕から見た手の向き・ねじれを分けて混ぜる（_mazeru）。"""

    def _arm(self, side, *args):
        # 前腕と手のねじれは半周の内の値に決める。前のコマから続けると、始めと終わりの姿の腕が 1 周ぶん違ってしまう
        self.twist[side] = 0.0
        return super()._arm(side, *args)

    def pose(self, c, root_z=0.0):
        c = dict(c)
        te = c.pop("_te", None)
        lw = max(0.0, min(1.0, c["lw"]))
        world, hips_pos, check = super().pose(dict(c, lw=0.0 if lw < 1.0 else 1.0), root_z)
        if 0.0 < lw < 1.0:
            motsu, _, check1 = super().pose(dict(c, lw=1.0), root_z)
            hidari = self._mazeru(check["chest"], world, motsu, lw, (24.0, -10.0, 6.0))
            for name in ("RightShoulder", "RightArm", "RightForeArm", "RightHand"):
                world[name] = qslerp(world[name], motsu[name], lw)
            world.update(hidari)
            for key in ("short_r", "short_l", "moved"):
                check[key] = max(check[key], check1[key])
        if te and te[0] > 0.0:
            rig, atama = self.rig, world["Head"]
            # 頭の骨の休息の向きを外した、顔の向き（前が +Z）
            kao = qmul(atama, qconj(rig.rest_rot["Head"]))
            tekubi = add(check["head"], qrot(kao, te[1:]))
            hand = frame_from(None, rig.thumb["Left"], norm(qrot(kao, MEN_YUBI)), norm(qrot(kao, MEN_OYA)))
            men = dict(world)
            men["LeftShoulder"], ude = self._sakotsu(check["chest"], world["Spine"], tekubi)
            self._arm("Left", ude, tekubi, qrot(world["Spine"], MEN_HIJI), hand, men, world["Spine"])
            world.update(self._mazeru(check["chest"], world, men, min(1.0, te[0]), (10.0, 0.0, 14.0)))
        return world, hips_pos, check

    def _sakotsu(self, mune_pos, mune, tekubi):
        """手首の所へ少し向けた左の鎖骨と、腕の付け根の所"""
        bones = self.rig.bones
        kata = add(mune_pos, qrot(mune, bones["LeftShoulder"]["t"]))
        base = qmul(mune, bones["LeftShoulder"]["r"])
        y0 = qrot(base, (0, 1, 0))
        q = qmul(qbetween(y0, norm(lerp(y0, norm(sub(tekubi, kata)), 0.3))), base)
        return q, add(kata, qrot(q, bones["LeftArm"]["t"]))

    def _hineri_nashi(self, ude, hiji, tekubi):
        """ねじれを入れない前腕の向き（solve.py の _arm と同じ決め方）"""
        d = norm(sub(tekubi, ude))
        s = sub(hiji, ude)
        s = norm(sub(s, mul(d, dot(s, d))))
        return frame_from(None, self.rig.hinge["LeftForeArm"], sub(tekubi, hiji), cross(s, d)), s

    def _mazeru(self, mune_pos, a, b, w, fukure):
        """左腕の 2 つの姿 a・b を w で混ぜる。途中は胸から見て fukure だけ外を回す"""
        bones, mune = self.rig.bones, a["Spine"]
        kata = add(mune_pos, qrot(mune, bones["LeftShoulder"]["t"]))
        sugata = []
        for x in (a, b):
            ude = add(kata, qrot(x["LeftShoulder"], bones["LeftArm"]["t"]))
            hiji = add(ude, qrot(x["LeftArm"], bones["LeftForeArm"]["t"]))
            tekubi = add(hiji, qrot(x["LeftForeArm"], bones["LeftHand"]["t"]))
            mae, s = self._hineri_nashi(ude, hiji, tekubi)
            te = qmul(qconj(mae), x["LeftHand"])
            neji = swing_twist_y(te)
            neji = (neji + 180.0) % 360.0 - 180.0
            sugata.append((tekubi, s, qmul(te, qaxis((0, 1, 0), -neji)), neji))
        (ta, sa, qa, na), (tb, sb, qb, nb) = sugata
        maru = math.sin(math.pi * w)
        tekubi = add(lerp(ta, tb, w), qrot(mune, mul(fukure, maru)))
        sakotsu, ude = self._sakotsu(mune_pos, mune, tekubi)
        neji, te = na + (nb - na) * w, qslerp(qa, qb, w)
        mid, end, _ = two_bone(ude, tekubi, self.rig.upper["Left"], self.rig.fore["Left"], norm(lerp(sa, sb, w)))
        mae, _ = self._hineri_nashi(ude, mid, end)
        d = norm(sub(end, ude))
        s = sub(mid, ude)
        s = norm(sub(s, mul(d, dot(s, d))))
        return {
            "LeftShoulder": sakotsu,
            "LeftArm": frame_from(None, self.rig.hinge["LeftArm"], sub(mid, ude), cross(s, d)),
            "LeftForeArm": qmul(mae, qaxis((0, 1, 0), 0.6 * neji)),
            "LeftHand": qmul(qmul(mae, te), qaxis((0, 1, 0), neji)),
        }


class Sho(Tezukuri):
    """将の型の動き。moto のキーは Config の秒でそのまま書く。te は左手を面へ当てる (秒, 重み, 右左, 上下, 前後) の並び"""

    def __init__(self, mei, keys, solver, stud, fumi, mae=None, tsunagu=False, te=None, memo="", lag=LAG):
        yobi, hantei, kougeki, fumikomi = kata_of(mei)
        self.fumikomi = fumikomi
        moto = Clip(mei, round(yobi + hantei + kougeki, 4), keys, hits=[yobi], lag=lag)
        dan = {"Startup": yobi, "Active": hantei, "Recovery": kougeki, "Advance": fumikomi, "AdvanceFrom": 0.0}
        super().__init__(mei, moto, solver, dan, stud, fumi=fumi, mae=mae, tsunagu=tsunagu, memo=memo)
        if keys[-1][0] > self.length + 1e-6:
            raise ValueError(f"{mei}: キーが型の長さ {self.length} を超える")
        self.te = [Curve([(k[0], k[i]) for k in te]) for i in range(1, 5)] if te else None

    def susumi(self, t):
        """サーバーの踏み込みが画面に出る間（hito_fumikomi.py の SUSUMI）に、体が前へ進んだ長さ"""
        t0, t1 = self.utsu + SUSUMI[0], self.utsu + SUSUMI[1]
        return self.fumikomi * self.stud * max(0.0, min(1.0, (t - t0) / (t1 - t0)))

    def channels_at(self, t):
        c = super().channels_at(t)
        if self.te:
            c["_te"] = tuple(m.at(t) for m in self.te)
        return c


class Kamae(Sho):
    """くり返す構え"""

    def __init__(self, keys, solver, stud, memo):
        moto = Clip("Kamae", keys[-1][0], keys)
        dan = {"Startup": 0.0, "Active": 0.0, "Recovery": moto.length, "Advance": 0.0, "AdvanceFrom": 0.0}
        moto.hits = [0.0]
        Tezukuri.__init__(self, "Kamae", moto, solver, dan, stud, memo=memo)
        self.fumikomi, self.te, self.loop, self.utsu, self.fps = 0.0, None, True, None, 30

    def susumi(self, t):
        return 0.0


# 構えの足（腰の真下から。kanaoni.py の FEET）
L_KAMAE, R_KAMAE = (0.68, -0.09), (-0.64, 0.30)

# ===== 1 段目 槌打ち =====
TSUCHI_KABURI = P(KATSUGI, gy=-72.0, gr=20.0, gh=120.0, ty=14.0, tp=136.0, tr=10.0, lw=1.0, relb=86.0, lelb=24.0, hyaw=-26.0, cyaw=-32.0, hx=-4.0, hy=-15.0, hz=-4.0, hpitch=-2.0, cpitch=-10.0, croll=5.0, hdyaw=2.0, hdpitch=-2.0)
TSUCHI_UTSU = P(KATSUGI, gy=6.0, gr=62.0, gh=56.0, ty=8.0, tp=-12.0, tr=62.0, lw=1.0, relb=40.0, lelb=36.0, hyaw=10.0, cyaw=14.0, hx=3.0, hy=-25.0, hz=9.0, hpitch=13.0, cpitch=17.0, croll=-4.0, hdyaw=2.0, hdpitch=4.0)
# 金床の上で跳ね返り、左へ流れて溜まる
TSUCHI_HANERU = P(TSUCHI_UTSU, gy=20.0, gr=56.0, gh=72.0, ty=28.0, tp=-3.0, tr=40.0, hy=-20.0, hyaw=20.0, cyaw=24.0, cpitch=13.0, hpitch=11.0, hdpitch=2.0)
TSUCHI_OWARI = P(TSUCHI_HANERU, gy=44.0, gr=40.0, gh=66.0, ty=74.0, tp=-7.0, tr=-40.0, hy=-22.0, hyaw=30.0, cyaw=36.0, cpitch=15.0, hdyaw=6.0)

# ===== 2 段目 焼き入れ =====
# 左の下の水桶へ、刃を沈めて溜める
YAKI_HIKI = P(KATSUGI, gy=62.0, gr=38.0, gh=54.0, ty=122.0, tp=-9.0, tr=-84.0, lw=1.0, relb=20.0, lelb=36.0, hyaw=38.0, cyaw=52.0, hx=5.0, hy=-27.0, hz=2.0, hpitch=10.0, cpitch=14.0, croll=6.0, hdyaw=16.0, hdpitch=4.0)
YAKI_NAKA = P(KATSUGI, gy=2.0, gr=48.0, gh=60.0, ty=2.0, tp=-9.0, tr=-92.0, lw=1.0, relb=24.0, lelb=24.0, hyaw=-4.0, cyaw=-4.0, hx=0.0, hy=-25.0, hz=8.0, hpitch=12.0, cpitch=15.0, hdyaw=0.0, hdpitch=2.0)
YAKI_NUKE = P(KATSUGI, gy=-70.0, gr=37.0, gh=82.0, ty=-132.0, tp=6.0, tr=-90.0, lw=1.0, relb=40.0, lelb=18.0, hyaw=-36.0, cyaw=-54.0, hx=-4.0, hy=-19.0, hz=5.0, hpitch=8.0, cpitch=8.0, croll=-6.0, hdyaw=-18.0)
YAKI_OWARI = P(YAKI_NUKE, gy=-74.0, gr=35.0, gh=66.0, ty=-150.0, tp=-5.0, tr=-20.0, hy=-23.0, hyaw=-40.0, cyaw=-56.0, hdyaw=-14.0)

# ===== 3 段目 研ぎ上げ =====
TOGI_HIKI = P(KATSUGI, gy=-78.0, gr=36.0, gh=60.0, ty=-160.0, tp=-6.0, tr=84.0, lw=1.0, relb=34.0, lelb=16.0, hyaw=-46.0, cyaw=-60.0, hx=-7.0, hy=-30.0, hz=-3.0, hpitch=10.0, cpitch=14.0, croll=-8.0, hdyaw=-16.0, hdpitch=2.0)
TOGI_NAKA = P(KATSUGI, gy=-2.0, gr=48.0, gh=82.0, ty=-4.0, tp=5.0, tr=94.0, lw=1.0, relb=20.0, lelb=22.0, hyaw=4.0, cyaw=6.0, hx=0.0, hy=-19.0, hz=9.0, hpitch=8.0, cpitch=9.0, hdyaw=0.0)
TOGI_NUKE = P(KATSUGI, gy=66.0, gr=36.0, gh=112.0, ty=112.0, tp=28.0, tr=80.0, lw=1.0, relb=22.0, lelb=56.0, hyaw=36.0, cyaw=54.0, hx=3.0, hy=-9.0, hz=7.0, hpitch=2.0, cpitch=-4.0, croll=8.0, hdyaw=18.0, hdpitch=-6.0)
# かざした刃の出来を見る（刃は左の前に立てる）
TOGI_MIRU = P(KATSUGI, gy=8.0, gr=40.0, gh=106.0, ty=44.0, tp=72.0, tr=40.0, lw=1.0, relb=40.0, lelb=34.0, hyaw=8.0, cyaw=6.0, hy=-6.0, hz=2.0, hpitch=0.0, cpitch=-5.0, hdyaw=16.0, hdpitch=-14.0, hdroll=5.0)
# 見られていると気づいて、刃を肩へ引き寄せ、面を押さえて顔を左へ背ける（刃のある右へ背けると、面が刃に当たる）
TOGI_HAJI = P(KATSUGI, lw=1.0, lelb=30.0, gy=-46.0, gr=36.0, gh=106.0, ty=4.0, tp=118.0, hyaw=10.0, cyaw=14.0, hy=-14.0, hpitch=5.0, cpitch=9.0, croll=4.0, hdyaw=34.0, hdpitch=15.0, hdroll=6.0, lhx=16.0, lhy=-26.0, lhz=12.0)

# ===== チャージ 鍛え直し =====
KITAE_SHIZUMU = P(KATSUGI, gy=-52.0, gr=32.0, gh=94.0, ty=0.0, tp=112.0, lw=0.85, relb=50.0, lelb=20.0, hyaw=-24.0, cyaw=-32.0, hx=-8.0, hy=-27.0, hz=-4.0, hpitch=8.0, cpitch=8.0, hdyaw=4.0)
KITAE_KABURI = P(KATSUGI, gy=-30.0, gr=10.0, gh=134.0, ty=6.0, tp=146.0, lw=1.0, relb=82.0, lelb=70.0, hyaw=-12.0, cyaw=-14.0, hx=-7.0, hy=-3.0, hz=-6.0, hpitch=-6.0, cpitch=-14.0, hdyaw=0.0, hdpitch=-4.0)
KITAE_TAME = P(KITAE_KABURI, gh=135.0, gr=7.0, tp=154.0, cpitch=-20.0, hpitch=-8.0, hz=-8.0, hx=-8.0, hy=-6.0, hyaw=-15.0, cyaw=-18.0)
KITAE_UTSU = P(KATSUGI, gy=2.0, gr=66.0, gh=44.0, ty=1.0, tp=-9.0, lw=1.0, relb=48.0, lelb=44.0, hyaw=4.0, cyaw=6.0, hx=1.0, hy=-32.0, hz=12.0, hpitch=18.0, cpitch=22.0, hdpitch=8.0)
KITAE_OSU = P(KITAE_UTSU, gh=40.0, tp=-8.0, hy=-35.0, hpitch=21.0, cpitch=27.0, hdpitch=16.0, hdroll=5.0)
# 面がずれたのに気づいて顔を上げ、左手で直す（右手は刺さった包丁を放さない）
KITAE_HATTO = P(KATSUGI, gy=-10.0, gr=52.0, gh=56.0, ty=-3.0, tp=-12.0, lw=1.0, relb=38.0, lelb=34.0, hyaw=-8.0, cyaw=-10.0, hx=-1.0, hy=-22.0, hz=5.0, hpitch=11.0, cpitch=13.0, hdyaw=-4.0, hdpitch=-2.0, hdroll=10.0, lhx=16.0, lhy=-24.0, lhz=16.0)
KITAE_NAOSU = P(KITAE_HATTO, gh=62.0, gy=-18.0, ty=-10.0, lw=0.0, hy=-18.0, hyaw=-14.0, cyaw=-16.0, cpitch=14.0, hdyaw=-30.0, hdpitch=10.0, hdroll=-6.0)

# ===== 金遁 =====
# 構え: 包丁を体の前へ下ろして、炉の鞴のように 2 度、腰で押す
FUIGO_HIKU = P(KATSUGI, gy=-14.0, gr=30.0, gh=84.0, ty=16.0, tp=34.0, lw=1.0, relb=48.0, lelb=48.0, hyaw=-10.0, cyaw=-12.0, hy=-16.0, hz=-5.0, hpitch=2.0, cpitch=-2.0, hdpitch=2.0)
FUIGO_OSU = P(KATSUGI, gy=2.0, gr=44.0, gh=70.0, ty=4.0, tp=16.0, lw=1.0, relb=34.0, lelb=34.0, hyaw=2.0, cyaw=2.0, hy=-28.0, hz=4.0, hpitch=12.0, cpitch=15.0, hdpitch=8.0)
KIN_KABURI = P(KITAE_KABURI, gh=139.0, gr=8.0, tp=128.0, hy=2.0, hx=0.0, hz=-3.0, hyaw=0.0, cyaw=0.0, gy=-24.0, hdpitch=-8.0)
KIN_UTSU = P(KITAE_UTSU, gh=39.0, gr=64.0, hy=-37.0, hz=9.0, tp=-8.0, cpitch=24.0, hdpitch=14.0)
KIN_KAGAMU = P(KIN_UTSU, gh=35.0, tp=-7.0, hy=-39.0, cpitch=28.0, hdpitch=20.0)
# 締めの大きな牛刀と一緒に、腕を天へ上げ切る
KIN_AGE = P(KATSUGI, gy=-12.0, gr=24.0, gh=140.0, ty=0.0, tp=84.0, lw=1.0, relb=92.0, lelb=84.0, hyaw=2.0, cyaw=4.0, hy=3.0, hz=2.0, hpitch=-6.0, cpitch=-14.0, hdpitch=-14.0)
# ぺこりと頭を下げる
KIN_REI = P(KATSUGI, gy=-38.0, gr=33.0, gh=100.0, ty=14.0, tp=118.0, hyaw=-4.0, cyaw=-6.0, hy=-15.0, hz=-4.0, hpitch=18.0, cpitch=22.0, hdyaw=-4.0, hdpitch=30.0, lhx=9.0, lhy=-36.0, lhz=18.0)


def kanaoni(h):
    solver = MenSolver(h.rig, Weapon(moto_kanaoni.REPO, "Gyuto", 70, 0.2))
    st = hakaru.stud_of("KanaOni")
    # 面に当てる左手首の所（頭の骨から。左の頬・前）
    hoo = (13.0, -3.0, 17.0)
    out = [
        Kamae([K(0.0, KATSUGI), K(1.0, P(KATSUGI, hy=-10.0, gh=107.5, cpitch=4.0)), K(2.0, KATSUGI)], solver, st, "構え。包丁を右肩に担ぐ（操作の金鬼の担ぎと同じ姿）")
    ]
    tsuchi = Sho(
        "KanaOniTsuchiuchi",
        [
            K(0.0, KATSUGI),
            K(0.16, P(KATSUGI, gy=-44.0, gr=33.0, gh=106.0, tp=124.0, lw=0.55, hy=-19.0, hyaw=-14.0, cyaw=-18.0, hx=-2.0, cpitch=2.0)),
            K(0.36, TSUCHI_KABURI),
            K(0.52, P(TSUCHI_KABURI, gh=122.0, gr=18.0, tp=143.0, hyaw=-29.0, cyaw=-37.0, hy=-13.0, cpitch=-12.0)),
            K(0.585, P(TSUCHI_KABURI, gy=-26.0, gr=44.0, gh=114.0, ty=6.0, tp=92.0, tr=30.0, relb=70.0, hyaw=-14.0, cyaw=-20.0, hy=-18.0, cpitch=2.0, hpitch=6.0)),
            K(0.65, TSUCHI_UTSU),
            K(0.71, P(TSUCHI_UTSU, gh=52.0, tp=-11.5, hy=-28.0, cpitch=20.0, hyaw=13.0, cyaw=18.0)),
            K(0.83, TSUCHI_HANERU),
            K(1.05, TSUCHI_OWARI),
        ],
        solver, st,
        {"l": [(0.36, 0.625, 0.78, 0.42, 0.46, 20.0)], "r": [(0.60, 0.80, -0.72, -0.42, 0.24, -20.0)]},
        tsunagu=True,
        memo="1 段目（槌打ち）。右の肩の上へ引き上げて沈み、腰から回して、包丁の腹を前の地面へ短く打ち下ろす。跳ね返った刃は左へ流れる",
    )
    yaki = Sho(
        "KanaOniYakiire",
        [
            K(0.0, TSUCHI_OWARI),
            K(0.24, YAKI_HIKI),
            K(0.42, P(YAKI_HIKI, gy=68.0, ty=134.0, tp=-9.0, gh=51.0, hy=-32.0, hyaw=42.0, cyaw=57.0)),
            K(0.49, P(YAKI_HIKI, gy=48.0, gr=44.0, ty=88.0, tp=-12.0, tr=-88.0, gh=58.0, hyaw=22.0, cyaw=30.0, hy=-28.0)),
            K(0.55, YAKI_NAKA),
            K(0.62, P(YAKI_NAKA, gy=-48.0, gr=42.0, gh=67.0, ty=-88.0, tp=-2.0, tr=-92.0, hyaw=-26.0, cyaw=-38.0, hdyaw=-8.0, hy=-21.0)),
            K(0.70, YAKI_NUKE),
            K(0.82, P(YAKI_NUKE, gy=-77.0, gh=86.0, ty=-146.0, tp=8.0, tr=-70.0, hyaw=-41.0, cyaw=-60.0, hy=-21.0)),
            K(1.0, YAKI_OWARI),
        ],
        solver, st,
        {"r": [(0.27, 0.525, -0.74, 0.46, 0.38, -16.0)], "l": [(0.50, 0.70, 0.78, -0.42, 0.24, 24.0)]},
        mae=tsuchi, tsunagu=True,
        memo="2 段目（焼き入れ）。左の下へ刃を沈めて溜め、右足で踏み込みながら、低く深い弧で右へ引いて薙ぐ",
    )
    togi = Sho(
        "KanaOniTogiage",
        [
            K(0.0, YAKI_OWARI),
            K(0.30, TOGI_HIKI),
            K(0.60, P(TOGI_HIKI, gy=-84.0, ty=-170.0, tp=-7.0, gh=58.0, hy=-33.0, hyaw=-51.0, cyaw=-66.0)),
            K(0.68, P(TOGI_HIKI, gy=-56.0, gr=43.0, gh=66.0, ty=-102.0, tp=-7.0, tr=92.0, hyaw=-26.0, cyaw=-36.0, hy=-28.0, hx=-3.0)),
            K(0.75, TOGI_NAKA),
            K(0.82, P(TOGI_NAKA, gy=48.0, gr=42.0, gh=102.0, ty=78.0, tp=21.0, tr=92.0, hyaw=26.0, cyaw=38.0, hy=-12.0, hpitch=4.0, cpitch=0.0, lelb=44.0, hdyaw=8.0)),
            K(0.91, TOGI_NUKE),
            K(1.04, P(TOGI_NUKE, gy=72.0, ty=124.0, tp=34.0, gh=115.0, hyaw=40.0, cyaw=59.0, hy=-7.0)),
            K(1.20, P(TOGI_NUKE, gy=50.0, gr=38.0, ty=96.0, tp=48.0, tr=60.0, gh=113.0, hyaw=28.0, cyaw=38.0, hy=-8.0, lelb=46.0)),
            K(1.38, TOGI_MIRU),
            K(1.52, P(TOGI_MIRU, tp=75.0, hdpitch=-16.0, hdyaw=18.0)),
            K(1.68, TOGI_HAJI),
            K(1.90, P(TOGI_HAJI, lw=0.0, hy=-16.0, cpitch=11.0, hdyaw=37.0, hdpitch=18.0)),
            K(2.05, KATSUGI),
        ],
        solver, st,
        {
            "l": [(0.44, 0.725, 0.80, 0.46, 0.44, 18.0), (1.62, 1.84, *L_KAMAE, 0.18, 18.0)],
            "r": [(0.70, 0.93, -0.76, -0.50, 0.26, -20.0), (1.36, 1.58, *R_KAMAE, 0.18, -18.0)],
        },
        mae=yaki,
        te=[(1.50, 0.0, *hoo), (1.70, 1.0, *hoo), (1.88, 1.0, *hoo), (2.03, 0.0, *hoo)],
        memo="3 段目（研ぎ上げ）。右の下へ深く引いて溜め、左足で踏み込み、右の下から前を通して左の上へ薙ぎ上げる。かざした刃の出来を見て、見られていると気づいて面を押さえ、顔を左へ背ける",
    )
    zure = (12.0, 2.0, 18.0)
    kitae = Sho(
        "KanaOniKitaenaoshi",
        [
            K(0.0, KATSUGI),
            K(0.34, KITAE_SHIZUMU),
            K(0.80, KITAE_KABURI),
            K(1.24, KITAE_TAME),
            K(1.32, P(KITAE_KABURI, gy=-8.0, gr=46.0, gh=118.0, ty=4.0, tp=88.0, hy=-16.0, hz=2.0, hpitch=6.0, cpitch=0.0, hyaw=-6.0, cyaw=-6.0, relb=72.0, lelb=62.0)),
            K(1.40, KITAE_UTSU),
            K(1.48, KITAE_OSU),
            K(1.78, P(KITAE_OSU, hy=-33.0, cpitch=25.0, hdpitch=14.0, hdroll=8.0)),
            K(2.02, KITAE_HATTO),
            K(2.18, P(KITAE_HATTO, hdroll=2.0, hdyaw=-12.0)),
            K(2.32, P(KITAE_NAOSU, hdroll=8.0, lw=0.4)),
            K(2.46, KITAE_NAOSU),
            K(2.68, P(KATSUGI, gy=-36.0, gr=36.0, gh=92.0, ty=-6.0, tp=74.0, hy=-16.0, hyaw=-10.0, cyaw=-14.0, hdyaw=-20.0, hdpitch=8.0, lhx=16.0, lhy=-26.0, lhz=10.0)),
            K(2.90, KATSUGI),
        ],
        solver, st,
        {
            "l": [(0.52, 1.415, 0.82, 0.44, 0.62, 16.0), (2.52, 2.72, *L_KAMAE, 0.2, 18.0)],
            "r": [(1.34, 1.56, -0.80, -0.46, 0.26, -20.0), (2.26, 2.48, *R_KAMAE, 0.2, -18.0)],
        },
        te=[(1.92, 0.0, *zure), (2.16, 1.0, *zure), (2.26, 1.0, 14.0, -4.0, 17.0), (2.38, 1.0, 12.0, 3.0, 18.0), (2.50, 1.0, *hoo), (2.70, 0.0, *hoo)],
        memo="チャージ（鍛え直し）。右足へ深く乗って沈み、左足を上げながら両手で頭の上へ振りかぶり、左足を踏み鳴らして体の重さごと打ち込む。ずれた面に気づいて、慌てて左手で直す",
    )
    kin = Sho(
        "KanaOniKinton",
        [
            K(0.0, KATSUGI),
            K(0.34, FUIGO_HIKU),
            K(0.60, FUIGO_OSU),
            K(0.88, P(FUIGO_HIKU, gh=88.0, hy=-14.0)),
            K(1.14, P(FUIGO_OSU, gh=66.0, hy=-31.0)),
            K(1.36, P(FUIGO_OSU, gh=68.0, hy=-30.0, tp=20.0)),
            K(1.72, KIN_KABURI),
            K(1.86, P(KIN_KABURI, gh=141.0, tp=136.0, hy=4.0, cpitch=-17.0)),
            K(1.93, P(KIN_KABURI, gy=-6.0, gr=46.0, gh=116.0, tp=86.0, relb=70.0, lelb=60.0, hy=-14.0, hz=2.0, hpitch=6.0, cpitch=0.0)),
            K(2.00, KIN_UTSU),
            K(2.10, KIN_KAGAMU),
            K(2.50, P(KIN_KAGAMU, gh=37.0, hy=-37.0)),
            K(2.64, P(KIN_KAGAMU, gy=-4.0, gr=54.0, gh=88.0, tp=24.0, relb=60.0, lelb=56.0, hy=-20.0, hpitch=10.0, cpitch=12.0, hdpitch=4.0)),
            K(2.80, KIN_AGE),
            K(2.94, P(KIN_AGE, gh=143.0, tp=92.0, cpitch=-17.0, hy=5.0)),
            K(3.24, P(KIN_AGE, gh=141.0, tp=90.0, cpitch=-15.0)),
            K(3.60, P(KATSUGI, hy=-10.0, hdyaw=4.0, hdpitch=2.0, lhx=16.0, lhy=-34.0, lhz=10.0)),
            K(3.92, KIN_REI),
            K(4.14, P(KIN_REI, hdpitch=32.0, cpitch=23.0)),
            K(4.42, P(TOGI_HAJI, lw=0.0, hdyaw=28.0, hdpitch=12.0)),
            K(4.66, P(TOGI_HAJI, lw=0.0, hdyaw=32.0, hdpitch=14.0, hy=-15.0)),
            K(4.90, KATSUGI),
        ],
        solver, st,
        {
            "l": [(0.40, 0.62, 0.98, 0.10, 0.22, 24.0), (4.20, 4.42, *L_KAMAE, 0.18, 18.0)],
            "r": [(0.16, 0.38, -0.98, 0.10, 0.22, -24.0), (3.50, 3.74, *R_KAMAE, 0.18, -18.0)],
        },
        te=[(4.22, 0.0, *hoo), (4.44, 1.0, *hoo), (4.68, 1.0, *hoo), (4.88, 0.0, *hoo)],
        memo="金遁。包丁を前へ下ろし、炉の鞴を押すように腰で 2 度溜め、頭の上から地面へ打ち込む。屈んだまま輪を広げ、締めで腕を天へ上げ切る。終わると、ぺこりと頭を下げて面を押さえる",
    )
    return [*out, tsuchi, yaki, togi, kitae, kin]
