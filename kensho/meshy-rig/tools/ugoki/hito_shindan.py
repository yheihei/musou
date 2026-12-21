"""人物の動き（hito_clips.py の人物）の硬さ・足の滑り・段の継ぎ目を数で診る（2026-12-14。Skill の ugoki-motion）。Studio は要らない。

使い方（リポジトリの直下で）:
  python3 -B kensho/meshy-rig/tools/ugoki/hito_shindan.py Seori                 人物の全部の動き（くり返す構えは除く）
  python3 -B kensho/meshy-rig/tools/ugoki/hito_shindan.py Seori SeoriUchi        動きを選ぶ
  python3 -B kensho/meshy-rig/tools/ugoki/hito_shindan.py Seori --e /tmp/s.png   3 段を続けて並べた横の棒人形の画も書く

見るもの（長さはスタッド。体は型紙の ImportScale、踏み込みの距離と続きの型は Config.luau）:
- 滑り: 地面に着いた足が、サーバーの踏み込みで進む体と合わせて地面の上を動いた長さ（左・右）
- 上げ: 足を上げた高さ。踏み込む動きで 0 なら、足を引きずっている
- 静止: 全身のどこも 1 スタッド/秒より遅いコマの割合。0 が良いわけではない（溜めと決めは残す）
- 高低: 右手の高さの幅。水平の振りが平らに見えないか
- 山: 当たる時刻から見た、腰・胸・右手の速さの山の秒。同じ値なら全身が一斉に動いている
- 飛び: 1 コマ（1/60 秒）で回った一番大きい角度と、その骨・秒
- 届かない: 脚が届かず、足が書いた所に着いていないコマの秒
- 継ぎ目: 続きの型（Config の Tsugi）のある動きの、最後の姿と次の最初の姿のずれ
操作キャラクターの攻撃（hito_clips.py の SOSA）は、踏み込みを動きの adv から、続きを段の番号から読む（通常 n → n+1 と C(n+1)）
後ろの ← は目安を外れたもの。目安は見て決める手がかりで、合格の条件ではない
"""

import math
import os
import re
import subprocess
import sys

ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import hakaru  # noqa: E402
import hito_clips as H  # noqa: E402
import hito_e  # noqa: E402
from hito import BONES, FPS, Hito  # noqa: E402
from hito_fumikomi import SUSUMI  # noqa: E402
from rig import length, sub  # noqa: E402

CONFIG = open(os.path.join(H.REPO, "src", "shared", "Config.luau")).read()
KANSETSU = ("Hips", "Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot", "Spine")
# 足が地面に着いていると見る高さ（スタッド）
SETCHI = 0.08


def kata_of(mei):
    """Config.luau の型 mei の、踏み込みの距離と続きの型（無ければ 0 と None）"""
    m = re.search(r"\n\t+" + mei + r" = \{\n(.*?)\n\t+Hits = ", CONFIG, re.S)
    text = m.group(1) if m else ""
    f, t = re.search(r"Fumikomi = ([\d.]+)", text), re.search(r'Tsugi = "(\w+)"', text)
    return float(f.group(1)) if f else 0.0, t.group(1) if t else None


def tsugi_of(name, mei):
    """人物 name の動き mei から続けて出る動きの名前の並び。1 つ目は同じ組の次の段"""
    if name not in H.SOSA:
        tsugi = kata_of(mei)[1]
        return [tsugi] if tsugi else []
    m = re.fullmatch(r"Attack(\d)", mei)
    return [f"{kumi}{int(m.group(1)) + 1}" for kumi in ("Attack", "ChargeKogeki")] if m else []


def kaku(a, b):
    return math.degrees(2 * math.acos(min(1.0, abs(sum(x * y for x, y in zip(a, b))))))


def utsu_of(clip):
    return clip.utsu[0] if isinstance(clip.utsu, (list, tuple)) else clip.utsu


def miru(rig, hito, clip, baked, sc):
    pos, world, rots = baked["pos"], baked["world"], baked["rots"]
    n, utsu = len(pos), utsu_of(clip)
    fumikomi = clip.susumi(clip.length) * hito.leg * sc if clip.adv else kata_of(clip.name)[0] if utsu else 0.0

    def mae(i):
        if clip.adv:
            return clip.susumi(i / FPS) * hito.leg * sc
        t0, t1 = (utsu or 0.0) + SUSUMI[0], (utsu or 0.0) + SUSUMI[1]
        return fumikomi * max(0.0, min(1.0, (i / FPS - t0) / (t1 - t0)))

    suberi, age = [], []
    for side in ("Left", "Right"):
        toe = f"{side}ToeBase"
        y0, d = rig.rest_pos[toe][1], 0.0
        for i in range(1, n):
            p, q = pos[i - 1][toe], pos[i][toe]
            if (max(p[1], q[1]) - y0) * sc < SETCHI:
                d += math.hypot((q[0] - p[0]) * sc, (q[2] - p[2]) * sc + mae(i) - mae(i - 1))
        suberi.append(d)
        age.append(max((pos[i][toe][1] - y0) * sc for i in range(n)))
    hayasa = [max(length(sub(pos[i][j], pos[i - 1][j])) for j in KANSETSU) * sc * FPS for i in range(1, n)]
    seishi = sum(v < 1.0 for v in hayasa) / len(hayasa)
    te = [p["RightHand"][1] * sc for p in pos]
    tobi = max((kaku(rots[i - 1][k], rots[i][k]), BONES[k], i / FPS) for i in range(1, n) for k in range(len(BONES)))
    curves = clip.curves()
    todokanai = [i / FPS for i in range(n) if hito.pose(clip.channels_at(curves, i / FPS))[2]["short_leg"] > 0.25]

    def me(aru, text):
        return text + (" ←" if aru else "")

    out = [
        me(max(suberi) > 0.8, f"滑り {suberi[0]:.1f}・{suberi[1]:.1f}"),
        me(fumikomi > 0 and max(age) < 0.1, f"上げ {max(age):.2f}"),
        me(seishi > 0.35, f"静止 {100 * seishi:.0f}%"),
        f"高低 {max(te) - min(te):.1f}",
    ]
    if utsu and not isinstance(clip.utsu, (list, tuple)):
        lo, hi = max(1, int((utsu - 0.2) * FPS)), min(n, int((utsu + 0.05) * FPS))
        yama = [max(range(lo, hi), key=lambda i: kaku(world[i - 1][j], world[i][j])) / FPS - utsu for j in ("Hips", "Spine")]
        yama.append(max(range(lo, hi), key=lambda i: length(sub(pos[i]["RightHand"], pos[i - 1]["RightHand"]))) / FPS - utsu)
        out.append(me(yama[0] >= yama[2], f"山 腰{yama[0]:+.2f} 胸{yama[1]:+.2f} 手{yama[2]:+.2f}"))
    out.append(me(tobi[0] > 50, f"飛び {tobi[0]:.0f}度（{tobi[1]} {tobi[2]:.2f}）"))
    if todokanai:
        out.append(f"届かない {todokanai[0]:.2f}〜{todokanai[-1]:.2f} ←")
    out.append(me(clip.fps < 60, f"{clip.fps}コマ/秒"))
    print(f"{clip.name}（{clip.length:g} 秒" + (f"・当たり {utsu:g}" if utsu else "") + "）")
    print("  " + " / ".join(out))


def tsugime(clip, tsugi, baked, sc):
    a, b = baked[clip.name]["pos"][-1], baked[tsugi.name]["pos"][0]
    zure = max(length(sub(a[j], b[j])) for j in a) * sc
    shirushi = "つなぐ印あり" if clip.tsunagu else "つなぐ印なし（構えへ戻ってから次へ）←"
    print(f"継ぎ目 {clip.name} → {tsugi.name}: ずれ {zure:.2f}{' ←' if zure > 0.1 else ''} / {shirushi}")


def main():
    args = list(ARGS)
    e = None
    if "--e" in args:
        i = args.index("--e")
        e = args[i + 1]
        del args[i:i + 2]
    if not args or args[0] not in H.HITO:
        raise SystemExit(__doc__)
    name, erabu = args[0], args[1:]
    rig, clips, baked = H.solve(name)
    sc, hito = 1.0 / hakaru.stud_of(H.SOSA[name][0] if name in H.SOSA else name), Hito(rig)
    by = {c.name: c for c in clips}
    hyo = [c for c in clips if not c.loop and (not erabu or c.name in erabu)]
    for clip in hyo:
        miru(rig, hito, clip, baked[clip.name], sc)
    for clip in hyo:
        for tsugi in tsugi_of(name, clip.name):
            if tsugi in by:
                tsugime(clip, by[tsugi], baked, sc)
    if e:
        # 続きの型をたどって並べる（始めは、ほかの型の続きでない動き）
        def tsugi_no(clip):
            return by.get(next(iter(tsugi_of(name, clip.name)), None))

        ato = {tsugi_no(c) for c in clips}
        ima = next((c for c in hyo if c not in ato and tsugi_no(c)), hyo[0])
        tsunagi = {"pos": [], "world": []}
        while ima:
            for k in tsunagi:
                tsunagi[k] += baked[ima.name][k]
            ima = tsugi_no(ima)
        times = [i * 0.1 for i in range(int(len(tsunagi["pos"]) / FPS / 0.1) + 1)]
        hito_e.sheet(rig, tsunagi, times, e, name, cell=170)
        subprocess.run(["magick", e, "-gravity", "south", "-crop", "0x170+0+0", "+repage", "-gravity", "west", "-crop", f"{170 * 12}x170", "+repage", "-append", e], check=True)
        print(e)


if __name__ == "__main__":
    main()
