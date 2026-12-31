"""手で作ったクリップ（石舟斎の sekishusai.py・金鬼の kanaoni.py。#141 で公開した物）を、骨の表へ焼く共通の部品（#689）。

姿のキーと両手の握りの解き方（solve.py）はそのまま使い、秒だけを Config.luau の段の長さへ等倍で合わせる。公開したクリップと違い、
足の運びを今の前進（Advance・AdvanceFrom）に合わせて組み直せる（fumi）。書き出しは hito_clips.py から呼ぶ。

足の運び fumi は、足（"l"・"r"）ごとの (離れる秒, 着く秒, 左右, 前後, 高さ, 向き[, 回り道]) の並び。秒は Config の秒。左右と前後は「体が進み切った時の、
腰の真下から見た」つま先の所（スタッド。左が正・前が正）、向きはつま先の向き（度。左へ開くのが正）、回り道は運ぶ途中で左右へふくらむ幅。書いていない間、足は地面に着けたまま動かさない。
体より後ろに残った足は、踵が自然に上がる。脚が届かないコマは腰を下げる。
"""

import math
import os
import re

import hito
from hito_nameraka import kakudo, modosu
from rig import add, length, qaxis, qmul, qrot, sub
from solve import Curve, Solver

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", ".."))
FPS = hito.FPS
# 自分の体が画面で進み始めるのは、Config の秒よりこれだけ遅い（2026-12-29 の Studio の骨の記録。金鬼・石舟斎とも 0.016〜0.019）
OKURERU = 0.017
# 体より後ろに残った足の、踵の上がり（度。体から 1.3 スタッド離れた時）と、脚を伸ばす限り（脚の長さとの比）
KAKATO = 50.0
NOBI = 0.985
# 運ぶ足の、離れる時と着く時の速さを地面の速さへ寄せる割合
KEIKO = 0.25
# 運ぶ足の形（秒の割合 → 進んだ割合・高さの割合）。先に上げてから運び、運び終えてから下ろす
_susumi = Curve([(0.0, 0.0), (0.14, 0.03), (0.5, 0.52), (0.84, 0.97), (1.0, 1.0)])
_takasa = Curve([(0.0, 0.0), (0.2, 0.62), (0.45, 1.0), (0.78, 0.6), (1.0, 0.0)])


def dan_of(bukishu, dan, kodo="Attack"):
    """Config.luau の武器種 bukishu の行動の dan 段目の秒と前進"""
    with open(os.path.join(REPO, "src", "shared", "Config.luau")) as f:
        text = f.read()
    i = text.index(f"\n\t\t{bukishu} = {{\n", text.index("Bukishu = {"))
    i = text.index(f"\n\t\t\t{kodo} = {{", i)
    retsu = re.split(r"\n\t\t\t\t\{\n", text[i : text.index("\n\t\t\t},", i)])[1:]
    kata = "\n" + retsu[dan - 1]

    def yomu(ran):
        m = re.search(r"\n\t\t\t\t\t" + ran + r" = ([\d.]+)", kata)
        return float(m.group(1)) if m else 0.0

    return {ran: yomu(ran) for ran in ("Startup", "Active", "Recovery", "Advance", "AdvanceFrom")}


class Tezukuri:
    hajime = None

    """moto は solve.py の Clip。dan は dan_of の表、stud は 1 スタッドに当たる GLB の長さ。mae は前の段（足の始めを、その終わりから続ける）"""

    def __init__(self, name, moto, solver, dan, stud, fumi=None, mae=None, tsunagu=False, memo=""):
        self.name, self.moto, self.solver, self.dan, self.memo, self.tsunagu = name, moto, solver, dan, memo, tsunagu
        self.length = round(dan["Startup"] + dan["Active"] + dan["Recovery"], 4)
        self.bai = moto.length / self.length
        self.utsu = dan["Startup"]
        zure = moto.hits[0] / self.bai - self.utsu
        if abs(zure) > 0.004:
            raise ValueError(f"{name}: 打つ時刻が Config と {zure:.3f} 秒ずれる（等倍で合わせられない）")
        self.fps, self.loop, self.furi, self.de = 60, False, None, None
        self.stud, self.fumi, self.mae = stud, fumi, mae
        self._curves = moto.curves()
        self._sage = None

    def susumi(self, t):
        """秒 t までに、画面で体が前へ進んだ長さ（GLB の長さ）"""
        d = self.dan
        t0, t1 = d["AdvanceFrom"] + OKURERU, d["Startup"] + d["Active"] + OKURERU
        return d["Advance"] * self.stud * max(0.0, min(1.0, (t - t0) / (t1 - t0)))

    def moto_no_ashi(self, t, pre):
        """元のクリップの足（体から見た左右・前後・高さ・向き・踵）"""
        c = self.moto.channels_at(self._curves, t * self.bai)
        return c[pre + "x"], c[pre + "z"] + c[pre + "w"] - self.moto.root_z(t * self.bai), c[pre + "u"], c[pre + "y"], c[pre + "p"]

    def koshi_z(self, t):
        """腰の、休息の姿からの前後のずれ（GLB の長さ）"""
        return self.moto.channels_at(self._curves, t * self.bai)["hz"]

    def ashi(self, t, pre):
        """足の、体から見た (左右, 前後, 高さ, 向き, 踵)"""
        if not self.fumi or pre[0] not in self.fumi:
            return self.moto_no_ashi(t, pre)
        rig, st = self.solver.rig, self.stud
        side = "Left" if pre == "lf" else "Right"
        toe, koshi = rig.rest_pos[f"{side}ToeBase"], rig.rest_pos["Hips"]
        if self.mae:
            ax, az, au, muki, _ = self.mae.ashi(self.mae.length, pre)
        elif self.hajime:
            # 待機の足（左右・前後・向き。腰の休息の真下から）で始める
            x, z, muki = self.hajime[pre[0]]
            ax, az, au = koshi[0] + x * st - toe[0], koshi[2] + z * st - toe[2], 0.0
        else:
            ax, az, au, muki, _ = self.moto_no_ashi(0.0, pre)
        muki = (muki + 180.0) % 360.0 - 180.0
        zentai, ima = self.susumi(9.0), self.susumi(t)
        chuu = 0.0
        for hanareru, tsuku, x, z, takasa, saki, *mawari in self.fumi[pre[0]]:
            if t <= hanareru:
                break
            w = min(1.0, (t - hanareru) / (tsuku - hanareru))
            s = _susumi.at(w)
            ax += (koshi[0] + x * st - toe[0] - ax) * s + (mawari[0] * st * math.sin(math.pi * s) if mawari else 0.0)
            saki_z = koshi[2] + z * st - toe[2] + zentai
            if w < 1.0:
                # 運ぶ間は体から見た道筋で動かす（地面から見て運ぶと、体が追い付く前に足だけ前へ出て脚が伸び切る）。離れる・着く時は地面の速さに近づける
                k = tsuku - hanareru
                v0, v1 = ((self.susumi(q + 0.004) - self.susumi(q - 0.004)) / 0.008 * k * KEIKO for q in (hanareru + 0.004, tsuku - 0.004))
                a, b = az - self.susumi(hanareru), saki_z - self.susumi(tsuku)
                az = ima + a * (2 * w**3 - 3 * w**2 + 1) - v0 * (w**3 - 2 * w**2 + w) + b * (3 * w**2 - 2 * w**3) - v1 * (w**3 - w**2)
            else:
                az = saki_z
            au, chuu = takasa * st * _takasa.at(w), 1.0 if w >= 1.0 else 0.0
            muki += (saki - muki) * s
            if w < 1.0:
                # 運ぶ足のつま先は、後ろで蹴った踵の上がりを残して抜け、前へ着く時に平らになる
                chuu = -(1.0 - s)
                break
        # 腰の真下から見て、体より後ろに残るほど踵を上げる
        ushiro = (self.koshi_z(t) - (az - ima + toe[2] - koshi[2])) / st
        kakato = KAKATO * max(0.0, min(1.0, (ushiro - 0.35) / 0.95))
        if chuu < 0.0:
            kakato = max(kakato * -chuu, KAKATO * 0.5 * -chuu * _takasa.at(min(1.0, w * 1.6)))
        return ax, az - ima, au, muki, kakato

    def sageru(self, t):
        """脚が届くように腰を下げる長さ（GLB の長さ）"""
        if self._sage is None:
            n = int(round(self.length * FPS)) + 1
            iru = [self._tarinai(min(self.length, i / FPS)) for i in range(n)]
            hiro = [max(iru[max(0, i - 3):i + 4]) for i in range(n)]
            naka = [sum(hiro[max(0, i - 3):i + 4]) / len(hiro[max(0, i - 3):i + 4]) for i in range(n)]
            self._sage = Curve([(i / FPS, max(a, b)) for i, (a, b) in enumerate(zip(naka, iru))])
        return self._sage.at(t)

    def _tarinai(self, t):
        c = self._motomeru(t)
        for d in range(0, 40):
            if self.nobi(dict(c, hy=c["hy"] - d * 0.02 * self.stud)) <= NOBI:
                return d * 0.02 * self.stud
        return 0.8 * self.stud

    def nobi(self, c):
        """脚の伸び（脚の長さとの比。長いほう）"""
        rig = self.solver.rig
        world, hips_pos, _ = self.solver.pose(c, 0.0)
        out = 0.0
        for side, pre in (("Left", "lf"), ("Right", "rf")):
            foot, toe = rig.rest_pos[f"{side}Foot"], rig.rest_pos[f"{side}ToeBase"]
            turn = qmul(qaxis((0, 1, 0), c[pre + "y"]), qaxis((1, 0, 0), c[pre + "p"]))
            ball = add(toe, (c[pre + "x"], c[pre + "u"], c[pre + "z"]))
            hip = add(hips_pos, qrot(world["Hips"], rig.bones[f"{side}UpLeg"]["t"]))
            out = max(out, length(sub(add(ball, qrot(turn, sub(foot, toe))), hip)) / (rig.thigh[side] + rig.shin[side]))
        return out

    def _motomeru(self, t):
        c = self.moto.channels_at(self._curves, t * self.bai)
        for pre in ("lf", "rf"):
            c[pre + "x"], c[pre + "z"], c[pre + "u"], c[pre + "y"], c[pre + "p"] = self.ashi(t, pre)
            c[pre + "w"] = 0.0
        return c

    def channels_at(self, t):
        c = self._motomeru(t)
        if self.fumi:
            c["hy"] -= self.sageru(t)
        return c

    def yaku(self, h):
        """hito.py の bake と同じ形の表にする"""
        self.solver.twist = {}
        rots, hips, positions, worlds, last = [], [], [], [], None
        warui = {"short_r": 0.0, "short_l": 0.0, "short_leg": 0.0, "pop": 0.0}
        for i in range(int(round(self.length * FPS)) + 1):
            world, hips_pos, check = self.solver.pose(self.channels_at(min(self.length, i / FPS)), 0.0)
            qs, moved = h.transforms(world, hips_pos)
            if last:
                qs = [tuple(-x for x in q) if sum(a * b for a, b in zip(q, p)) < 0 else q for q, p in zip(qs, last)]
                warui["pop"] = max(warui["pop"], max(kakudo(a, b) for a, b in zip(qs, last)))
            last = qs
            rots.append(qs)
            hips.append(moved)
            w, p = modosu(h.rig, qs, hips_pos)
            worlds.append(w)
            positions.append(p)
            for key in ("short_r", "short_l", "short_leg"):
                warui[key] = max(warui[key], check[key])
        return {"rots": rots, "hips": hips, "pos": positions, "world": worlds, "check": {k: round(v, 2) for k, v in warui.items()}}


def hakaru_ashi(clip, b):
    """着いた足の滑り（スタッド）を足ごとに。体の進みを足して地面から見る"""
    out = {}
    for side in ("Left", "Right"):
        toe = f"{side}ToeBase"
        yuka = clip.solver.rig.rest_pos[toe][1]
        kei = 0.0
        for i in range(1, len(b["pos"])):
            p, q = b["pos"][i - 1][toe], b["pos"][i][toe]
            if max(p[1], q[1]) - yuka < 0.08 * clip.stud:
                d = sub(add(q, (0, 0, clip.susumi(i / FPS))), add(p, (0, 0, clip.susumi((i - 1) / FPS))))
                kei += length((d[0], 0.0, d[2]))
        out[side] = round(kei / clip.stud, 2)
    return out


def main():
    """点検。python3 -B hito_tezukuri.py [KanaOniSosa …]（hito_tenken.py は、この形の動きを見ない）"""
    import sys

    import hito_clips

    for name in sys.argv[1:] or [*hito_clips.TEZUKURI, "Aun", "Atoza"]:
        _, clips, baked = hito_clips.solve(name)
        for c in [c for c in clips if hasattr(c, "yaku") and not c.loop]:
            n, u = len(baked[c.name]["pos"]), round(c.utsu * FPS)
            sage = [c.sageru(min(c.length, i / FPS)) / c.stud if c.fumi else 0.0 for i in range(n)]
            nobi = max(c.nobi(c.channels_at(min(c.length, i / FPS))) for i in range(n))
            ashi = hakaru_ashi(c, baked[c.name])
            hazure = max(ashi.values()) > 0.8 or max(sage) > 0.3 or nobi > 1.0
            print(name, c.name, f"滑り 左{ashi['Left']} 右{ashi['Right']} 腰の下げ 最大{max(sage):.2f} 当たり{sage[u]:.2f} 脚の伸び {nobi:.3f}", baked[c.name]["check"], "← 外れ" if hazure else "")


if __name__ == "__main__":
    main()
