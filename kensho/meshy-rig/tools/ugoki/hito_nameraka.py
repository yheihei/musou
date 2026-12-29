"""姿から姿への移りを滑らかにする共通の部品（2026-12-29 本人の「スライドスムースを適用しつつ、全キャラ直して」）。

キー（姿と秒）は変えず、間の作り方だけを直す。hito_clips.py の NAMERAKA にある人物の、くり返さない動きに効く（芝居・溜めの姿・兵の組は除く）。
- 時差: 腰 → 胸 → 腕 → 手首の順に、組ごとに少しずつずらす（OKURE）。もう lag を書いた動きは、書いていない組だけに足す。始めと終わりの
  HASHI 秒と当たる時刻では 0 へ戻し、段の継ぎ目・構えへの戻り・当たりの姿は変えない
- 止まり: 同じ姿で止まる所に、引き絞る・行き過ぎて戻る動きを残す（tomenai。伊賀4 の fumikomu と同じ考え。TOMENAI の人物だけ）
- 首: 胸から見た頭の向きを KUBI 度で緩く止める。胸を深くひねった姿で、頭だけが真後ろを向かない
- 跳ね: 腕の骨と、浮いている脚の骨の回る速さが 1 コマで急に変わる所だけを、前後のコマへならす。当たりの前後 MAMORU 秒は触らない
  （振りの切れを残す）
- コマ: 3 秒までの動きは 60 コマ/秒、長い動きは 30 コマ/秒で書き出す
"""

import math

import hito
from rig import add, qconj, qmul, qrot, qslerp

BONES, FLIP, FPS = hito.BONES, hito.FLIP, hito.FPS

# 組ごとの遅れ（秒。- は先に動く）
OKURE = dict(hips=-0.02, chest=-0.008, right=0.006, left=0.006, head=0.015)
# 手首（手の向き）が、腕の動きにさらに遅れる秒
TEKUBI = 0.012
TEKUBI_CH = ("tw", "wf", "ws")
# 前後のコマとならす値（踵の上げ下げ・つま先の向き・体の回り）
NARASU_CH = ("lgp", "rgp", "lgy", "rgy", "spin")
HASHI = 0.12
# 当たる時刻の前と後で、遅れを 0 へ戻す・戻った所からまた出す秒
ATARU = (0.1, 0.08)
KUBI = (70.0, 85.0)
MAMORU = (0.05, 0.05)
# ならし始める、速さの変わり方（度/コマ）
HANE = 13.0
# これより長く同じ姿で止まる所に、動きを残す秒
TOMARI = 0.13
# 1 コマで回ってよい角度（度）。当たりの前後でも、これを超えた分は前後のコマへ分ける
TOBI = 49.0
ASHI = {s: tuple(BONES.index(s + b) for b in ("UpLeg", "Leg", "Foot", "ToeBase")) for s in ("Left", "Right")}
# 足が浮いていると見る高さ（脚の長さの比）
UKI = 0.02
UDE = tuple(BONES.index(s + b) for s in ("Left", "Right") for b in ("Shoulder", "Arm", "ForeArm", "Hand"))


def okure_of(clip, t):
    """秒 t での、遅れの効き（始めと終わりと当たる時刻で 0、間で 1）。当たりの姿は書いたままになる"""
    w = max(0.0, min(1.0, t / HASHI, (clip.length - t) / HASHI))
    for u in utsu_list(clip):
        w = min(w, max(0.0, min(1.0, (u - t) / ATARU[0] if t <= u else (t - u) / ATARU[1])))
    return w


def utsu_list(clip):
    return list(clip.utsu) if isinstance(clip.utsu, (list, tuple)) else [] if clip.utsu is None else [clip.utsu]


def kubi(values):
    """胸から見た頭の向き hdyaw を、KUBI の始めから緩め、終わりの角度を超えないようにする"""
    mune = values["hyaw"] + values["cyaw"]
    d = values["hdyaw"] - mune
    a, b = KUBI
    if abs(d) > a:
        d = math.copysign(a + (b - a) * (1.0 - math.exp(-(abs(d) - a) / (b - a))), d)
        values["hdyaw"] = mune + d


def kakudo(a, b):
    return math.degrees(2.0 * math.acos(min(1.0, abs(sum(x * y for x, y in zip(a, b))))))


def narasu(clip, rots, takasa):
    """腕の骨と、浮いている間の脚の骨の跳ねをならした、コマごとの回転の並び（骨ごと）を返す。takasa は左右の足の高さ（コマごと）"""
    utsu = utsu_list(clip)
    n = len(rots)
    mamoru = [any(u - MAMORU[0] <= i / FPS <= u + MAMORU[1] for u in utsu) for i in range(n)]
    atari = {int(round(u * FPS)) for u in utsu}
    out = [list(r) for r in rots]
    hone = [(k, None) for k in UDE] + [(k, s) for s in ASHI for k in ASHI[s]]
    for k, ashi in hone:
        # 着けた足は動かさない
        # （手で書いた足の運びは低く運ぶ一歩があるので、離れ際と着き際も触らない）
        tonari = 0 if clip.ashi_kumi else 1
        uku = [ashi is None or all(takasa[ashi][j] > UKI for j in range(max(0, i - tonari), min(n, i + tonari + 1))) for i in range(n)]
        for _ in range(12):
            v = [0.0] + [kakudo(out[i - 1][k], out[i][k]) for i in range(1, n)]
            hane = [0.0] * n
            for i in range(2, n):
                d = abs(v[i] - v[i - 1])
                if d > HANE:
                    w = min(0.6, (d - HANE) / d)
                    for j in (i - 2, i - 1, i):
                        if not mamoru[j]:
                            hane[j] = max(hane[j], w)
                if v[i] > TOBI:
                    for j in (i - 1, i):
                        if j not in atari:
                            hane[j] = max(hane[j], min(0.4, (v[i] - TOBI) / TOBI * 2))
            ugoku = [i for i in range(1, n - 1) if hane[i] > 0 and uku[i]]
            if not ugoku:
                break
            mae = [out[i][k] for i in range(n)]
            for i in ugoku:
                out[i][k] = qslerp(mae[i], qslerp(mae[i - 1], mae[i + 1], 0.5), hane[i])
    return out


def modosu(rig, rots, hips_pos):
    """Transform の回転（BONES の順）から、骨の世界の回転と位置を組み直す（点検と下見に使う）"""
    world, pos = {}, {"Hips": hips_pos}
    for name, q in zip(BONES, rots):
        b = rig.bones[name]
        local = qmul(b["r"], qmul(qmul(qconj(FLIP), q), qconj(FLIP)))
        oya = b["parent"]
        world[name] = qmul(world[oya], local) if oya in world else local
        if name != "Hips":
            pos[name] = add(pos[oya], qrot(world[oya], b["t"]))
    return world, pos


def tomari(a, b):
    """姿 a と b が、ほぼ同じ（止まっている）か"""
    for c in hito.DEFAULTS:
        if c in hito.GROUPS["feet"]:
            continue
        haba = 0.05 if c in ("hx", "hy", "hz") or c[1:] in ("o", "u", "f") else 0.5 if c.endswith("elbz") else 7.0
        if abs(a[c] - b[c]) > haba:
            return False
    return True


def tomenai(clip):
    """同じ姿のまま TOMARI 秒より長く止まる所に、動きを残す。振りかぶりの後は当たりへ向けてさらに引き絞り、振り抜いた後は行き過ぎてから
    少し戻る。足と当たりの姿は変えない"""
    full = [(t, {**hito.DEFAULTS, **v}) for t, v in sorted(clip.keys, key=lambda k: k[0])]
    utsu = utsu_list(clip)
    out = [full[0]]
    ugokasu = [c for c in hito.DEFAULTS if c not in hito.GROUPS["feet"] and c not in ("spin",) and c[1:] not in ("elb", "elbz", "tw", "wf", "ws")]

    def nobasu(moto, saki, w):
        v = dict(saki)
        for c in ugokasu:
            d = (saki[c] - moto[c]) * w
            gendo = 0.05 if c in ("hx", "hy", "hz") or c[1:] in ("o", "u", "f") else 9.0
            v[c] = saki[c] + max(-gendo, min(gendo, d))
        # 腕の長さは、書いた姿より伸ばさない（肘が伸び切って飛ぶ）
        for pre in "rl":
            n0, n1 = (sum(x[pre + k] ** 2 for k in "ouf") ** 0.5 for x in (saki, v))
            if n1 > n0 > 0.2:
                for k in "ouf":
                    v[pre + k] *= n0 / n1
        return v

    for i in range(1, len(full)):
        (t0, a), (t1, b) = full[i - 1], full[i]
        mae = full[i - 2][1] if i >= 2 else None
        tomaru = mae and t1 - t0 >= TOMARI and tomari(a, b) and not tomari(mae, a)
        if tomaru and any(abs(u - t1) < 0.2 and u > t0 for u in utsu) and t1 not in utsu:
            # 引き絞る（止めの終わりの姿を、振りかぶった向きへ少し進める）
            out.append((t1, P_(nobasu(mae, b, 0.09), hy=b["hy"] - 0.02)))
        elif tomaru and utsu and t0 > utsu[-1]:
            t_iki = t0 + min(0.08, (t1 - t0) * 0.35)
            out.append((t_iki, P_(nobasu(mae, a, 0.3), hy=a["hy"] - 0.015)))
            out.append((t1, P_(nobasu(mae, b, -0.12), hy=b["hy"] + 0.02)))
        else:
            out.append((t1, b))
    clip.keys = out


def P_(v, **over):
    return {**v, **over}


def tsunageru(mae, tsugi, tandoku):
    """段 mae の終わりを、構えへ戻り切らずに段 tsugi へ続ける。tandoku は、tsugi が単独でも出るか（出るなら tsugi の始めは構えのまま、
    mae の体だけを構えの近くまで戻し、残りは再生の混ぜ方がつなぐ）"""
    from hito_fumikomi import aida, saigo

    t, owari = mae.keys[-1]
    nokori = mae.keys[-2][1]
    mae.tsunagu = True
    ashi = {c: v for c, v in {**hito.DEFAULTS, **owari}.items() if c in hito.GROUPS["feet"]}
    if tandoku:
        mae.keys[-1] = (t, {**aida(nokori, owari, 0.7, 0.6, 0.5, False), **ashi})
        return
    # 振り抜いた足のまま、体を少しだけ巻き戻して次を待つ
    ashi = {c: v for c, v in {**hito.DEFAULTS, **nokori}.items() if c in hito.GROUPS["feet"]}
    mae.keys[-1] = (t, {**aida(nokori, owari, 0.24, 0.34, 0.22, False), **ashi})
    tsugi.keys[0] = (tsugi.keys[0][0], saigo(mae))
    # 続ける先の名前（足の運びが、前の段の終わりの足から始める）
    mae.tsuzuki = tsugi.name
