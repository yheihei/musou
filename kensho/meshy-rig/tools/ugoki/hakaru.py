"""人物の攻撃の動きの大きさを数で並べる（#207 の PM判断 2026-12-02「結と 3 人の差を数で並べる」）。

使い方（リポジトリの直下で）:
  python3 -I kensho/meshy-rig/tools/ugoki/hakaru.py                 付いてくる 4 人（結・令・餡音・紫苑）の攻撃と型
  python3 -I kensho/meshy-rig/tools/ugoki/hakaru.py Rei Yui         人物を選ぶ
  python3 -I kensho/meshy-rig/tools/ugoki/hakaru.py --kijun Yui     割合の基準にする人物（既定は結）
  python3 -I kensho/meshy-rig/tools/ugoki/hakaru.py --ki <木>       別の木（git archive で出した前の版など）のキー・武器・Config を測る

hito_clips.py のキーを同じリグで解き（src/shared/Ugoki<人物>.luau に書く値と同じ姿）、60 コマ/秒で次を測る。
同じ道具を直す前と後に流して比べる（前の版は --ki で指す）。Studio は要らない。

- 先: 右手の武器の先（武器のモデルの一番先。assets/weapons/<武器>.model.json と Buki.luau の握り）。左手にも武器があれば左も測る
- 道のり: 先が動いた長さ。「振り」は当たる時刻の前後 FURI_MADO 秒ずつ（キーの時刻に依らない同じ長さの窓。人物どうしと、
  直す前と後を同じ物差しで比べるため）、「全体」は動きの始めから終わりまで
- 角度: 肩（上腕の根元）から見た先の向きが振りの間に回った角度の合計と、振りの間の一番離れた 2 つの向きの角度
- 振れ幅: 動きの間の先の位置のうち、一番離れた 2 点の距離。「届く上限比」は、腕を伸ばし切って左右へ振った幅（2 ×（腕 + 手から先））で割った値
  （1 に近いほど腕ではもう増やせず、増やすには体を動かすしかない）
- 踏み込み: 腰（Hips）が始めの位置から水平に動いた一番大きい距離と、そのうち前へ出た分
- 伸び: 手首が胴の軸（腰を通る縦の線）から水平に一番離れたコマの時刻・手首の高さ・軸からの距離・腕の伸び（肩から手首 ÷ 腕の長さ）と、
  同じコマの先の高さと軸からの距離
- 姿の大きさ: 骨・頭の球・先を全部入れた箱の、動きの間の一番大きい幅（左右）・高さ・奥行き。頭の一番低い高さ
- 頭と地面: 手首と武器（握り〜先の線）が頭の球（hito_e.py の棒人形と同じ球。髪は入らない）の表面に一番近づいた距離（負は球の中）と、
  先の一番低い高さ（負は地面の下）
- 見た目: 軌跡を引く間（furi）と帯の数・幅・残る秒、その間に帯の両端（KisekiMoto〜KisekiSaki）が掃いた面積、
  型の当たりの形と見た目（Config.luau の Kata 節の MikataKojin）

長さはスタッド。体は型紙（assets/karada/<人物>.rbxmx）の ImportScale で GLB の長さからスタッドへ直す（武器は体の縮尺に
掛からない実寸なので、体と武器を同じ物差しで比べるため。型紙を読めない人物は rig.py の STUD = 34）。体の大きさで割った値
（÷ 頭の先の高さ。髪は入らない骨の高さ）も出す。
"""

import base64
import json
import math
import os
import re
import struct
import sys

ARGS = sys.argv[1:]
KI = None
if "--ki" in ARGS:
    _i = ARGS.index("--ki")
    KI = os.path.abspath(ARGS[_i + 1])
    del ARGS[_i:_i + 2]
# 測る木の道具（キー・解き方・リグの読み方）を使う
sys.path.insert(
    0,
    os.path.join(KI, "kensho", "meshy-rig", "tools", "ugoki") if KI else os.path.dirname(os.path.abspath(__file__)),
)

import hito_clips  # noqa: E402
from hito import FPS  # noqa: E402
from rig import STUD, add, cross, dot, length, mul, norm, qrot, sub  # noqa: E402

REPO = KI or hito_clips.REPO
YONIN = ("Yui", "Rei", "Anne", "Shion")
# 人物の武器（Config.luau の Tsuiju 節の Kata の Buki と Characters.luau の teBuki・hidariBuki）
BUKI = {"Yui": ("Sensu", None), "Rei": ("Aikuchi", None), "Anne": ("Dango", None), "Shion": ("Kagizume", "Kagizume")}
# 握る位置（手の骨から指の向きへの距離。Buki.luau の boneMigi・boneHidari の ichi）
ICHI = {"Sensu": 0.5, "Aikuchi": 0.5, "Dango": 0.5, "Kagizume": 0.45}
# 型の入れ物の人物 ID
CHARA = {"Yui": "KariYui", "Rei": "KariRei", "Anne": "KariAnne", "Shion": "KariShion"}
DAN = ("攻撃", "通常1", "通常2", "チャージ")
# 「振り」の窓（当たる時刻の前と後の秒）
FURI_MADO = 0.12


def stud_of(name):
    """人物 name の体の、1 スタッドに当たる GLB の長さ（型紙の Attribute ImportScale の逆数）"""
    # 甲賀の型紙は、シーンの名前（KariOto など）で置いてある
    for path in (os.path.join(REPO, "assets", "karada", f"{n}.rbxmx") for n in (name, f"Kari{name}")):
        if not os.path.exists(path):
            continue
        with open(path) as f:
            text = f.read()
        for m in re.finditer(r'<BinaryString name="AttributesSerialize">(.*?)</BinaryString>', text, re.S):
            raw = m.group(1).strip()
            if raw.startswith("<![CDATA["):
                raw = raw[9:-3]
            data = base64.b64decode(raw)
            i = data.find(b"ImportScale")
            # 名前の次の 1 バイトが型（6 = 倍精度の数）
            if i >= 0 and data[i + 11] == 6:
                return 1.0 / struct.unpack_from("<d", data, i + 12)[0]
    return STUD


def jiku_of(buki, yubi, oya, hira):
    """武器の右・峰・切っ先の向き（Buki.luau の boneMigi・boneHidari と同じ決め方）。yubi・oya・hira は手の指・親指・掌の向き"""
    if buki == "Aikuchi":
        # 逆手: 切っ先が小指の側、峰が手首の側
        return cross(oya, yubi), mul(yubi, -1.0), mul(oya, -1.0)
    if buki == "Kagizume":
        # 手の甲に載せる: 爪が指の向き、板の上が手の甲
        ue = mul(hira, -1.0)
        return cross(yubi, ue), ue, yubi
    # 扇子・団子の串: 掌の続きに持つ。右が掌の向く向き
    return hira, cross(hira, yubi), yubi


class Buki:
    """武器のモデルの、握り（Grip）から見た先と、軌跡の帯の両端（Handle の座標。スタッド）"""

    def __init__(self, name, stud=STUD):
        self.name = name
        self.stud = stud
        with open(os.path.join(REPO, "assets", "weapons", f"{name}.model.json")) as f:
            data = json.load(f)
        saki, att = 0.0, {}

        def walk(x):
            nonlocal saki
            props = x.get("Properties", {})
            ichi = props.get("CFrame", {}).get("CFrame", {}).get("position")
            if x.get("ClassName") == "Attachment" and ichi:
                att[x.get("Name")] = tuple(ichi)
            elif "Size" in props and ichi:
                # 部品は回して置いてあるものがあるので、一番長い辺の半分を先までの長さに取る
                saki = min(saki, ichi[2] - max(props["Size"]) / 2)
            for c in x.get("Children", []):
                walk(c)

        walk(data)
        self.grip = att.get("Grip", (0.0, 0.0, 0.0))
        self.saki = (self.grip[0], self.grip[1], saki)
        self.nagasa = self.grip[2] - saki
        self.obi = []
        for key, moto in sorted(att.items()):
            if key.startswith("KisekiMoto"):
                s = att.get("KisekiSaki" + key[len("KisekiMoto"):])
                if s:
                    self.obi.append((moto, s))

    def haba(self):
        return [length(sub(a, b)) for a, b in self.obi]

    def te_kara(self, p, rig, side):
        """Handle の点 p の、手の骨から見た位置（GLB の長さ）"""
        sign = 1.0 if side == "Left" else -1.0
        yubi = (0.0, 1.0, 0.0)
        oya = rig.thumb[side]
        hira = mul(cross(yubi, oya), sign)
        migi, ue, mae = jiku_of(self.name, yubi, oya, hira)
        d = sub(p, self.grip)
        v = add(add(mul(migi, d[0]), mul(ue, d[1])), mul(mae, -d[2]))
        return mul(add(mul(yubi, ICHI[self.name]), v), self.stud)


def kata_of(chara):
    """Config.luau の Kata 節の MikataKojin（#332 で Tsuiju 節の Kata の Kojin から移した）から、型 ID → (予備動作, 当たり, 後隙, 形, 見た目)"""
    with open(os.path.join(REPO, "src", "shared", "Config.luau")) as f:
        text = f.read()
    start = text.index(f"\t{chara} = {{", text.index("\tMikataKojin = {"))
    out = {}
    for m in re.finditer(r"\n\t{4}(\w+) = \{\n(.*?)\n\t{4}\},", text[start:start + 6000], re.S):
        body = m.group(2)

        def num(key):
            v = re.search(rf"{key} = ([\d.]+)", body)
            return float(v.group(1)) if v else 0.0

        shape = re.search(r"Shape = \{ (.*?) \}", body)
        mitame = re.search(r'Mitame = "(\w+)"', body)
        out[m.group(1)] = (
            num("YobiDosa"), num("Active"), num("Recovery"),
            shape.group(1) if shape else "", mitame.group(1) if mitame else "",
        )
        if len(out) == 3:
            break
    return out


def kiseki_of():
    """Ugoki.luau の軌跡の帯の残る秒（KISEKI.JUMYO）"""
    with open(os.path.join(REPO, "src", "shared", "Ugoki.luau")) as f:
        m = re.search(r"Ugoki\.KISEKI = \{\s*JUMYO = ([\d.]+)", f.read())
    return float(m.group(1)) if m else 0.0


def suihei(v):
    return math.hypot(v[0], v[2])


def kakudo(a, b):
    return math.degrees(math.acos(max(-1.0, min(1.0, dot(norm(a), norm(b))))))


def sen_to_ten(a, b, p):
    """線分 a〜b と点 p の一番近い距離"""
    ab = sub(b, a)
    n = dot(ab, ab)
    k = 0.0 if n < 1e-9 else max(0.0, min(1.0, dot(sub(p, a), ab) / n))
    return length(sub(p, add(a, mul(ab, k))))


def sankaku(a, b, c):
    return length(cross(sub(b, a), sub(c, a))) / 2.0


def atama_of(rig, pos, world):
    """頭の球の中心と半径（hito_e.py の棒人形と同じ）"""
    r = abs(rig.bones["headfront"]["t"][2]) * 0.95
    return add(pos["Head"], mul(qrot(world["Head"], (0, 1, 0)), r * 0.75)), r


def hakaru(name):
    """人物 name の攻撃と型の動きを測り、動きごとの値の表の並びを返す"""
    rig, clips, baked = hito_clips.solve(name)
    migi, hidari = BUKI.get(name, (None, None))
    stud = stud_of(name)
    buki = {b: Buki(b, stud) for b in (migi, hidari) if b}
    takasa = max(p[1] for p in rig.rest_pos.values())
    yuka = min(p[1] for p in rig.rest_pos.values())
    ude = {s: rig.upper[s] + rig.fore[s] for s in ("Left", "Right")}
    ashi = (rig.thigh["Left"] + rig.shin["Left"] + rig.thigh["Right"] + rig.shin["Right"]) / 2.0
    kata = kata_of(CHARA[name]) if name in CHARA else {}
    rows = []
    for clip in clips:
        if clip.loop:
            continue
        b = baked[clip.name]
        utsu = clip.utsu[0] if isinstance(clip.utsu, (list, tuple)) else clip.utsu
        frames = len(b["pos"])
        t0, t1 = max(0.0, utsu - FURI_MADO), min(clip.length, utsu + FURI_MADO)
        i0, i1 = int(round(t0 * FPS)), int(round(t1 * FPS))
        atama = [atama_of(rig, b["pos"][i], b["world"][i]) for i in range(frames)]
        row = {
            "hito": name, "mei": clip.name, "length": clip.length, "utsu": utsu, "furi_mado": (t0, t1),
            "furi": clip.furi, "check": b["check"], "takasa": takasa / stud, "ude": ude["Right"] / stud, "ashi": ashi / stud, "stud": stud,
            "buki": {k: v.nagasa for k, v in buki.items()}, "obi": {k: v.haba() for k, v in buki.items()},
            "menseki": 0.0, "atama_chikai": 1e9, "saki_hikui": 1e9,
        }
        hips0 = b["pos"][0]["Hips"]
        for side, bk, tag in (("Right", migi, "r"), ("Left", hidari, "l")):
            if side == "Left" and not bk:
                continue
            w = buki.get(bk)

            def ten(i, p):
                return add(b["pos"][i][f"{side}Hand"], qrot(b["world"][i][f"{side}Hand"], w.te_kara(p, rig, side)))

            te = [b["pos"][i][f"{side}Hand"] for i in range(frames)]
            saki = [ten(i, w.saki) for i in range(frames)] if w else te
            nigiri = [ten(i, w.grip) for i in range(frames)] if w else te
            kata_pos = [b["pos"][i][f"{side}Arm"] for i in range(frames)]
            muki = [sub(s, k) for s, k in zip(saki, kata_pos)]
            todoku = (ude[side] + (length(w.te_kara(w.saki, rig, side)) if w else 0.0)) / stud
            row[tag + "_michi"] = sum(length(sub(saki[i + 1], saki[i])) for i in range(frames - 1)) / stud
            row[tag + "_michi_furi"] = sum(length(sub(saki[i + 1], saki[i])) for i in range(i0, i1)) / stud
            row[tag + "_kaku_furi"] = sum(kakudo(muki[i], muki[i + 1]) for i in range(i0, i1))
            row[tag + "_kaku_haba"] = max(kakudo(muki[i], muki[j]) for i in range(i0, i1 + 1) for j in range(i, i1 + 1))
            row[tag + "_haba"] = max(length(sub(saki[i], saki[j])) for i in range(frames) for j in range(i, frames)) / stud
            row[tag + "_jogen"] = row[tag + "_haba"] / (2.0 * todoku)
            row[tag + "_hayasa"] = max(length(sub(saki[i + 1], saki[i])) for i in range(frames - 1)) * FPS / stud
            row[tag + "_saki_takasa"] = (
                (min(p[1] for p in saki) - yuka) / stud, (max(p[1] for p in saki) - yuka) / stud,
            )
            # 一番伸びたコマ（手首が胴の軸から水平に一番遠い）
            jiku = [(b["pos"][i]["Hips"][0], b["pos"][i]["Hips"][2]) for i in range(frames)]
            toi = [math.hypot(te[i][0] - jiku[i][0], te[i][2] - jiku[i][1]) for i in range(frames)]
            k = max(range(frames), key=lambda i: toi[i])
            row[tag + "_nobi"] = {
                "t": k / FPS,
                "te_takasa": (te[k][1] - yuka) / stud,
                "te_toi": toi[k] / stud,
                "ude": length(sub(te[k], kata_pos[k])) / ude[side],
                "saki_takasa": (saki[k][1] - yuka) / stud,
                "saki_toi": math.hypot(saki[k][0] - jiku[k][0], saki[k][2] - jiku[k][1]) / stud,
            }
            row[tag + "_ude_max"] = max(length(sub(te[i], kata_pos[i])) / ude[side] for i in range(frames))
            row[tag + "_te_takasa"] = (
                (min(p[1] for p in te) - yuka) / stud, (max(p[1] for p in te) - yuka) / stud,
            )
            row[tag + "_saki"] = saki
            # 頭の球と地面
            for i in range(frames):
                c, r = atama[i]
                near = min(length(sub(te[i], c)), sen_to_ten(nigiri[i], saki[i], c)) - r
                row["atama_chikai"] = min(row["atama_chikai"], near / stud)
            row["saki_hikui"] = min(row["saki_hikui"], row[tag + "_saki_takasa"][0])
            # 軌跡の帯が掃いた面積（furi の間）
            if w and clip.furi:
                f0, f1 = int(round(clip.furi[0] * FPS)), min(frames - 1, int(round(clip.furi[1] * FPS)))
                for moto, s in w.obi:
                    for i in range(f0, f1):
                        a0, a1, b0, b1 = ten(i, moto), ten(i + 1, moto), ten(i, s), ten(i + 1, s)
                        row["menseki"] += (sankaku(a0, b0, b1) + sankaku(a0, b1, a1)) / stud / stud
        ugoki = [sub(b["pos"][i]["Hips"], hips0) for i in range(frames)]
        row["fumikomi"] = max(suihei(v) for v in ugoki) / stud
        row["fumikomi_mae"] = max(v[2] for v in ugoki) / stud
        row["koshi_takasa"] = (
            (min(b["pos"][i]["Hips"][1] for i in range(frames)) - yuka) / stud,
            (max(b["pos"][i]["Hips"][1] for i in range(frames)) - yuka) / stud,
        )
        row["atama_hikui"] = (min(b["pos"][i]["Head"][1] for i in range(frames)) - yuka) / stud
        row["atama_tachi"] = (b["pos"][0]["Head"][1] - yuka) / stud
        # 姿の箱（骨・頭の球・先）
        hako = [0.0, 0.0, 0.0]
        for i in range(frames):
            pts = list(b["pos"][i].values()) + [row[t + "_saki"][i] for t in ("r", "l") if t + "_saki" in row]
            c, r = atama[i]
            for axis in range(3):
                vs = [p[axis] for p in pts]
                hako[axis] = max(hako[axis], max(vs + [c[axis] + r]) - min(vs + [c[axis] - r]))
        row["hako"] = tuple(v / stud for v in hako)
        row["kata"] = kata.get(clip.name)
        rows.append(row)
    return rows


def f(v, keta=2):
    return f"{v:.{keta}f}"


def hyo(all_rows, kijun):
    jumyo = kiseki_of()
    out = []
    out.append("# 攻撃の動きの大きさ（hakaru.py）。長さはスタッド。割合は同じ段（攻撃・通常 1・通常 2・チャージ）の " + kijun + " に対する値")
    out.append("")
    # 段（表の中の順）で基準と対にする
    moto = {DAN[i]: r for i, r in enumerate(all_rows.get(kijun, []))}

    def kijun_of(i):
        return moto.get(DAN[i]) if i < len(DAN) else None

    def hi(r, m, key):
        return f"{r[key] / m[key] * 100:.0f}%" if m and m[key] > 1e-6 else "—"

    out.append("## 体")
    for name, rows in all_rows.items():
        r = rows[0]
        out.append(
            f"- {name}: 1 スタッド = GLB の長さ {f(r['stud'])}・頭の先の高さ {f(r['takasa'])}・腕 {f(r['ude'])}・脚 {f(r['ashi'])}・武器 "
            + "、".join(f"{b} 握りから先 {f(n)}" for b, n in r["buki"].items())
        )
    out.append("")
    out.append("## 武器の先（右手）")
    out.append(f"| 人物 | 動き | 長さ・当たる時刻 | 振りの窓（当たる時刻 ± {FURI_MADO:g} 秒） | 先の道のり 振り（÷体・基準比） | 先の道のり 全体（基準比） | 肩まわりの角度 振りの合計（基準比）・振りの幅 | 先の振れ幅（基準比・届く上限比） | 先の高さ 低〜高 | 先の一番速い時（/秒） |")
    out.append("|---|---|---|---|---|---|---|---|---|---|")
    for name, rows in all_rows.items():
        for i, r in enumerate(rows):
            m = kijun_of(i)
            out.append(
                f"| {name} | {r['mei']} | {r['length']:g}・{r['utsu']:g} | {r['furi_mado'][0]:g}〜{r['furi_mado'][1]:g} "
                f"| {f(r['r_michi_furi'])}（{f(r['r_michi_furi'] / r['takasa'])}・{hi(r, m, 'r_michi_furi')}） "
                f"| {f(r['r_michi'])}（{hi(r, m, 'r_michi')}） "
                f"| {r['r_kaku_furi']:.0f}°（{hi(r, m, 'r_kaku_furi')}）・{r['r_kaku_haba']:.0f}° "
                f"| {f(r['r_haba'])}（{hi(r, m, 'r_haba')}・{f(r['r_jogen'])}） "
                f"| {f(r['r_saki_takasa'][0])}〜{f(r['r_saki_takasa'][1])} | {f(r['r_hayasa'], 1)} |"
            )
    if any("l_michi" in r for rows in all_rows.values() for r in rows):
        out.append("")
        out.append("## 武器の先（左手。左手にも武器を持つ人物）")
        out.append("| 人物 | 動き | 先の道のり 振り | 先の道のり 全体 | 肩まわりの角度 振りの合計・幅 | 先の振れ幅（届く上限比） | 先の高さ 低〜高 |")
        out.append("|---|---|---|---|---|---|---|")
        for name, rows in all_rows.items():
            for r in rows:
                if "l_michi" in r:
                    out.append(
                        f"| {name} | {r['mei']} | {f(r['l_michi_furi'])} | {f(r['l_michi'])} "
                        f"| {r['l_kaku_furi']:.0f}°・{r['l_kaku_haba']:.0f}° | {f(r['l_haba'])}（{f(r['l_jogen'])}） "
                        f"| {f(r['l_saki_takasa'][0])}〜{f(r['l_saki_takasa'][1])} |"
                    )
    out.append("")
    out.append("## 踏み込みと姿")
    out.append("| 人物 | 動き | 踏み込み 水平の最大（前へ・基準比） | 腰の高さ 低〜高 | 頭の高さ 立ち → 一番低い | 姿の箱 幅×高さ×奥行き（基準比） | 手首の高さ 低〜高（幅） | 腕の伸びの最大 | 頭の球との近さ・先の一番低い高さ |")
    out.append("|---|---|---|---|---|---|---|---|---|")
    for name, rows in all_rows.items():
        for i, r in enumerate(rows):
            m = kijun_of(i)
            hhi = "×".join(f"{r['hako'][a] / m['hako'][a] * 100:.0f}%" for a in range(3)) if m else "—"
            out.append(
                f"| {name} | {r['mei']} | {f(r['fumikomi'])}（{f(r['fumikomi_mae'])}・{hi(r, m, 'fumikomi')}） "
                f"| {f(r['koshi_takasa'][0])}〜{f(r['koshi_takasa'][1])} | {f(r['atama_tachi'])} → {f(r['atama_hikui'])} "
                f"| {f(r['hako'][0])}×{f(r['hako'][1])}×{f(r['hako'][2])}（{hhi}） "
                f"| {f(r['r_te_takasa'][0])}〜{f(r['r_te_takasa'][1])}（{f(r['r_te_takasa'][1] - r['r_te_takasa'][0])}） "
                f"| {f(r['r_ude_max'])} | {f(r['atama_chikai'])}・{f(r['saki_hikui'])} |"
            )
    out.append("")
    out.append("## 一番伸びたコマ（右の手首が胴の軸から水平に一番遠いコマ）")
    out.append("| 人物 | 動き | 時刻（秒） | 手首の高さ | 手首の軸からの距離（基準比） | 腕の伸び | 先の高さ | 先の軸からの距離（基準比） |")
    out.append("|---|---|---|---|---|---|---|---|")
    for name, rows in all_rows.items():
        for i, r in enumerate(rows):
            m = kijun_of(i)
            n = r["r_nobi"]
            thi = f"{n['te_toi'] / m['r_nobi']['te_toi'] * 100:.0f}%" if m else "—"
            shi = f"{n['saki_toi'] / m['r_nobi']['saki_toi'] * 100:.0f}%" if m else "—"
            out.append(
                f"| {name} | {r['mei']} | {n['t']:.2f} | {f(n['te_takasa'])} | {f(n['te_toi'])}（{thi}） | {f(n['ude'])} "
                f"| {f(n['saki_takasa'])} | {f(n['saki_toi'])}（{shi}） |"
            )
    out.append("")
    out.append("## 見た目の効果と型（型の秒・形は Config.luau の Kata 節の MikataKojin）")
    out.append(f"軌跡の帯の残る秒（Ugoki.KISEKI.JUMYO）= {jumyo:g}")
    out.append("| 人物 | 動き | 軌跡を引く間（furi） | 帯の数・幅 | 帯が掃いた面積 | 型の秒（予備・当たり・後隙） | 当たりの形 | 当たりの見た目 | 確かめ（届かない長さ・pop） |")
    out.append("|---|---|---|---|---|---|---|---|---|")
    for name, rows in all_rows.items():
        for r in rows:
            furi = f"{r['furi'][0]:g}〜{r['furi'][1]:g}（{r['furi'][1] - r['furi'][0]:.2f} 秒）" if r["furi"] else "なし"
            obi = "・".join(f"{b} {len(w)} 本 幅 {'/'.join(f(x) for x in w)}" for b, w in r["obi"].items() if w) or "なし"
            if not r["furi"]:
                obi = "（引かない）"
            k = r["kata"]
            byo = f"{k[0]:g}・{k[1]:g}・{k[2]:g}" if k else "—"
            c = r["check"]
            out.append(
                f"| {name} | {r['mei']} | {furi} | {obi} | {f(r['menseki'], 1) if r['furi'] else '—'} | {byo} | {k[3] if k else '—'} "
                f"| {(k[4] or 'なし') if k else '—'} | 右 {c['short_r']}・左 {c['short_l']}・脚 {c['short_leg']}・pop {c['pop']} |"
            )
    return "\n".join(out) + "\n"


def main():
    args = list(ARGS)
    kijun = "Yui"
    if "--kijun" in args:
        i = args.index("--kijun")
        kijun = args[i + 1]
        del args[i:i + 2]
    names = args or list(YONIN)
    if kijun not in names:
        names = [kijun] + names
    all_rows = {name: hakaru(name) for name in names}
    sys.stdout.write(hyo(all_rows, kijun))


if __name__ == "__main__":
    main()
