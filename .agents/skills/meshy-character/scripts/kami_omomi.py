#!/usr/bin/env python3
"""Meshy の FBX の、腕や肩の骨に引かれている髪の重みを、頭の骨へ付け直す（#621。標準ライブラリだけ）。

  python3 -I kami_omomi.py SRC.fbx            今の具合を数えるだけ
  python3 -I kami_omomi.py SRC.fbx OUT.fbx    付け直して書き、読み直して確かめる
  python3 -I kami_omomi.py SRC.fbx OUT.fbx 0.35 0.6   混ぜ始めと頭だけになる境目を変える

Meshy の自動のリグは、肩の近くまで下がる髪（ボブ・鉢巻の結びなど）に腕と肩の重みを混ぜる。腕を上げると髪が縮み、下げると伸びて、
攻撃の間ずっと頭が揺れて見える。髪は体の面とつながっていない（頭の皮を通ってだけ首へ続く）ので、メッシュの辺をたどった長さで
頭に近い頂点と体に近い頂点を分け、頭に近い側だけを Head の重み 1 へ寄せる。首の途中はなだらかに混ぜる。
襟足が首の途中から生える体（宇迦）は、毛先が頭と体の中間と判定されて体の重みが残るので、境目を下げる（宇迦 0.35 0.6）。
於兎は元の境目のほうが首の伸びが小さい。どちらにするかは、首より上の辺の伸びと絵で決める。

変えるのはクラスタの Indexes と Weights だけ。頂点・面・UV・骨は同じ。
"""

from __future__ import annotations

import heapq
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fbxbin  # noqa: E402

ATAMA = ("Head", "head_end", "headfront")
# 頭側の割合（体までの長さ ÷ 頭までと体までの長さの合計）が、これより下は元のまま、これより上は頭だけ
HAJIME, OWARI = 0.45, 0.8


def yomu(path):
    fbx = fbxbin.read(path)
    objs = fbx.child(b"Objects")
    geo = next(c for c in objs.children if c.name == b"Geometry")
    clusters = {c.obj_name(): c for c in objs.children if c.name == b"Deformer" and c.obj_class() == "Cluster"}
    v = geo.child(b"Vertices").props[0].values()
    pos = [tuple(v[i : i + 3]) for i in range(0, len(v), 3)]
    omomi = [{} for _ in pos]
    for name, cl in clusters.items():
        ix, wt = cl.child(b"Indexes"), cl.child(b"Weights")
        if ix is None:
            continue
        for i, w in zip(ix.props[0].values(), wt.props[0].values()):
            if w > 0:
                omomi[i][name] = omomi[i].get(name, 0.0) + w
    hen, men = set(), []
    for x in geo.child(b"PolygonVertexIndex").props[0].values():
        men.append(x if x >= 0 else -x - 1)
        if x < 0:
            hen.update((min(a, b), max(a, b)) for a, b in zip(men, men[1:] + men[:1]) if a != b)
            men = []
    hone = {n: tuple(cl.child(b"TransformLink").props[0].values()[12:15]) for n, cl in clusters.items()}
    return fbx, clusters, pos, omomi, hen, hone


def nagasa(kazu, tonari, hajime):
    """hajime の頂点からの、辺をたどった長さ"""
    d = [float("inf")] * kazu
    q = [(0.0, i) for i in hajime]
    for _, i in q:
        d[i] = 0.0
    heapq.heapify(q)
    while q:
        x, a = heapq.heappop(q)
        if x > d[a]:
            continue
        for b, l in tonari[a]:
            if x + l < d[b]:
                d[b] = x + l
                heapq.heappush(q, (x + l, b))
    return d


def atama_wari(pos, omomi, hen, hone):
    """頂点ごとの頭側の割合（0 が体、1 が頭）"""
    ys = [p[1] for p in pos]
    h = max(ys) - min(ys)
    # 絵の継ぎ目で分かれた、同じ位置の頂点をまとめる
    na, wel = {}, []
    for p in pos:
        wel.append(na.setdefault(tuple(round(c / h * 1e5) for c in p), len(na)))
    moto = [None] * len(na)
    kao = [0.0] * len(na)
    for i, k in enumerate(wel):
        moto[k] = pos[i]
        kao[k] = max(kao[k], sum(omomi[i].get(b, 0.0) for b in ATAMA + ("neck",)))
    tonari = [[] for _ in na]
    for a, b in {(min(wel[a], wel[b]), max(wel[a], wel[b])) for a, b in hen if wel[a] != wel[b]}:
        l = sum((x - y) ** 2 for x, y in zip(moto[a], moto[b])) ** 0.5
        tonari[a].append((b, l))
        tonari[b].append((a, l))
    atama = [k for k, p in enumerate(moto) if p[1] > hone["Head"][1] + 0.03 * h]
    karada = [k for k, p in enumerate(moto) if p[1] < hone["neck"][1] - 0.02 * h and kao[k] < 0.05]
    # 首の線より下へ垂れた毛先は、腕の重みが付いていても体ではない
    karada = ookii_katamari(karada, tonari)
    da, dk = nagasa(len(na), tonari, atama), nagasa(len(na), tonari, karada)
    # 体とつながっていない部品（離れた飾り）は、体までの長さが無限になる = 頭
    return [1.0 if dk[k] == float("inf") else 0.0 if da[k] == float("inf") else dk[k] / max(da[k] + dk[k], 1e-9) for k in wel]


def ookii_katamari(ks, tonari):
    """頂点の集まり ks を、その中だけの辺でつながるかたまりに分け、いちばん大きいもの（胴と手足）を返す"""
    nokori, ichiban = set(ks), []
    while nokori:
        st = [nokori.pop()]
        kata = list(st)
        while st:
            for b, _ in tonari[st.pop()]:
                if b in nokori:
                    nokori.discard(b)
                    kata.append(b)
                    st.append(b)
        ichiban = max(ichiban, kata, key=len)
    return ichiban


def kazoeru(fuda, omomi, wari, owari):
    kami = [i for i, s in enumerate(wari) if s > owari]
    kake = [1.0 - sum(omomi[i].get(b, 0.0) for b in ATAMA) for i in kami]
    print(f"{fuda}: 頭の側の頂点 {len(kami)}、頭でない骨の重みが 0.1 より多い {sum(k > 0.1 for k in kake)}、最大 {max(kake):.2f}")
    return max(kake)


def main():
    src = sys.argv[1]
    hajime, owari = (float(v) for v in sys.argv[3:5]) if len(sys.argv) > 4 else (HAJIME, OWARI)
    fbx, clusters, pos, omomi, hen, hone = yomu(src)
    wari = atama_wari(pos, omomi, hen, hone)
    kazoeru("今", omomi, wari, owari)
    if len(sys.argv) < 3:
        return
    out = sys.argv[2]
    kaeta = 0
    for i, s in enumerate(wari):
        t = max(0.0, min(1.0, (s - hajime) / (owari - hajime)))
        t = t * t * (3 - 2 * t)
        if t <= 0:
            continue
        mae = omomi[i]
        goukei = sum(mae.values()) or 1.0
        ato = {b: w / goukei * (1 - t) for b, w in mae.items() if w / goukei * (1 - t) > 1e-4}
        ato["Head"] = ato.get("Head", 0.0) + 1.0 - sum(ato.values())
        kaeta += any(abs(ato.get(b, 0.0) - mae.get(b, 0.0) / goukei) > 1e-3 for b in set(ato) | set(mae))
        omomi[i] = ato
    for name, cl in clusters.items():
        ix, wt = cl.child(b"Indexes"), cl.child(b"Weights")
        if ix is None:
            continue
        kumi = [(i, w[name]) for i, w in enumerate(omomi) if name in w]
        ix.props[0].set_values([i for i, _ in kumi])
        wt.props[0].set_values([w for _, w in kumi])
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, "wb") as f:
        f.write(fbxbin.write_bytes(fbx))
    # 読み直して確かめる
    _, _, pos2, omomi2, hen2, hone2 = yomu(out)
    assert pos2 == pos and hen2 == hen and hone2 == hone, "頂点・面・骨が変わった"
    assert all(abs(sum(w.values()) - 1.0) < 1e-3 for w in omomi2), "重みの合計が 1 でない"
    assert kazoeru("後", omomi2, wari, owari) < 0.01
    print(f"重みを変えた頂点 {kaeta} / {len(pos)} -> {out}")


if __name__ == "__main__":
    main()
