"""動きの名前から、Config.luau の型（踏み込みの距離・当たる秒・続きの型・単独で出るか）を引く。対応は Ugoki.luau の KATA"""

import os
import re

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", ".."))
_CONFIG = open(os.path.join(REPO, "src", "shared", "Config.luau")).read()
_UGOKI = open(os.path.join(REPO, "src", "shared", "Ugoki.luau")).read()
# 型 ID → 動きの名前、動きの名前 → 型 ID
MEI = dict(re.findall(r'\n\t(\w+) = "(\w+)"', re.search(r"Ugoki\.KATA = \{(.*?)\n\}", _UGOKI, re.S).group(1)))
KATA = {mei: kata for kata, mei in MEI.items()}
_oboe = {}


def kata_of(mei):
    """動き mei の型の表。型で出す動きでなければ None。tsugi は続きの動きの名前、omomi は単独で選ぶ重さ（0 は続きだけ）"""
    if mei in _oboe:
        return _oboe[mei]
    out = None
    m = re.search(r"\n(\t+)" + KATA.get(mei, mei) + r" = \{\n((?:(?!\n\1\}).)*?)\n\1\t(?:Hits|Kumi|Maki|Teki) = ", _CONFIG, re.S) if mei in KATA else None
    if m:
        text = "\n" + m.group(2)
        kata = lambda ran, moto=r"([\d.]+)": re.search(r"\n" + m.group(1) + r"\t" + ran + " = " + moto, text)  # noqa: E731
        f, t, w = kata("Fumikomi"), kata("Tsugi", r'"(\w+)"'), kata("Weight")
        out = dict(fumikomi=float(f.group(1)) if f else 0.0, tsugi=MEI.get(t.group(1), t.group(1)) if t else None, omomi=float(w.group(1)) if w else 0.0)
    _oboe[mei] = out
    return out
