"""操作キャラクターのうち、休息の脚の開きが広い体（宇迦・ネム。#619）の足の運び。

体の脚の付け根と足首は、於兎の約 1.8 倍広い。於兎と同じ値で足を運ぶと、沈むたびに膝が左右へ開いてガニ股に見える。
ここでは、離して着け直した足から先を内へ寄せ、膝とつま先を前へ向け、離す時の踵の蹴り上げを抑える。
動きの頭の足（構えか前の段の終わり）はそのまま使うので、段のつなぎは飛ばない。
"""

from hito_oto_sosa import Fumi

# 休息の足の位置から内へ寄せる量（脚の長さの比。片足ぶん）
UCHI = 0.12
# キーに書いた外への開きを残す割合
HIRAKI = 0.35
# つま先の向き。キーに書いた外向きを残す割合と、内へ足す度（膝の向き solve.py の外向き 0.18 = 約 10 度を打ち消す）
MUKI, MUKI_UCHI = 0.35, 10.0
# 離す時の踵の蹴り上げを残す割合。足の高さはそのまま（下げると、運ぶ足が地面を擦って見える）
KERU = 0.6


def yose_o(o):
    return o * HIRAKI - UCHI


def yose_y(y):
    return y * MUKI - MUKI_UCHI


class YoseFumi(Fumi):
    def __init__(self, hajime, susumu, made):
        super().__init__(hajime, susumu, made)
        self.moto = {p: ks[0][1] for p, ks in self.keys.items()}

    def _kae(self, ashi, o, y, hanasu):
        """着け直す足の外への開きと向き。始めの足のまま着いている間は変えない"""
        mae = self.keys[ashi][-1][1]
        uchi = mae.get("yose", False)
        out = {}
        if o is not None:
            out["o"] = yose_o(o)
        elif hanasu and not uchi:
            out["o"] = min(mae["o"], -UCHI)
        if y is not None:
            out["y"] = yose_y(y)
        elif hanasu and not uchi:
            out["y"] = min(mae["y"], -MUKI_UCHI * 0.6)
        if hanasu or uchi:
            out["yose"] = True
        return out

    def oku(self, ashi, t, **kae):
        hanasu = kae.get("u", 0.0) > 0.0
        if self.keys[ashi][-1][1].get("yose") or hanasu:
            o, y = kae.pop("o", None), kae.pop("y", None)
            kae.update(self._kae(ashi, o, y, hanasu))
        return super().oku(ashi, t, **kae)

    def fumu(self, ashi, ageru, tsuku, f, o=None, y=None, takasa=0.12, p=0.0, keru=42.0):
        kae = self._kae(ashi, o, y, True)
        super().fumu(ashi, ageru, tsuku, f, o=kae.get("o"), y=kae.get("y"), takasa=takasa, p=p, keru=keru * KERU)
        self.keys[ashi][-1][1]["yose"] = True
        return self

    def made(self, nagasa):
        for ks in self.keys.values():
            for _, v in ks:
                v.pop("yose", None)
        return super().made(nagasa)
