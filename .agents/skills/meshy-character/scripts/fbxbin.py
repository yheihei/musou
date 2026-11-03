#!/usr/bin/env python3
"""Binary FBX を丸ごと読んで木にし、書き戻す（標準ライブラリだけ）。

配列のプロパティは圧縮されたままの生バイトを持ち、変えた配列だけ圧縮し直す。
変えなければ元とバイト単位で同じに戻る（roundtrip で確かめる）。
"""

from __future__ import annotations

import struct
import zlib
from array import array
from pathlib import Path

HEAD_MAGIC = b"Kaydara FBX Binary  \x00\x1a\x00"
FOOT_MAGIC = b"\xf8\x5a\x8c\x6a\xde\xf5\xd9\x7e\xec\xe9\x0c\xe3\x75\x8f\x29\x0b"
SCALAR = {b"Y": ("<h", 2), b"C": ("<B", 1), b"I": ("<i", 4), b"F": ("<f", 4), b"D": ("<d", 8), b"L": ("<q", 8)}
ARR = {b"f": ("f", 4), b"d": ("d", 8), b"l": ("q", 8), b"i": ("i", 4), b"b": ("b", 1)}


class Prop:
    __slots__ = ("code", "value", "raw", "enc", "n")

    def __init__(self, code, value=None, raw=None, enc=0, n=0):
        self.code = code
        self.value = value  # スカラー・文字列のとき
        self.raw = raw  # 配列のとき: 書かれているままのバイト
        self.enc = enc
        self.n = n

    def is_array(self):
        return self.code in ARR

    def values(self):
        """配列の中身を読む。"""
        typecode, size = ARR[self.code]
        data = zlib.decompress(self.raw) if self.enc == 1 else self.raw
        if len(data) != self.n * size:
            raise ValueError(f"array size mismatch {len(data)} != {self.n}*{size}")
        out = array(typecode)
        out.frombytes(data)
        return out

    def set_values(self, seq):
        """配列を差し替える。元の符号化（zlib か生か）を保つ。"""
        typecode, size = ARR[self.code]
        out = array(typecode, seq)
        data = out.tobytes()
        self.n = len(out)
        self.raw = zlib.compress(data, 9) if self.enc == 1 else data

    def to_bytes(self):
        c = self.code
        if c in SCALAR:
            return c + struct.pack(SCALAR[c][0], self.value)
        if c in (b"S", b"R"):
            return c + struct.pack("<I", len(self.value)) + self.value
        if c in ARR:
            return c + struct.pack("<III", self.n, self.enc, len(self.raw)) + self.raw
        raise ValueError(c)


class Node:
    __slots__ = ("name", "props", "children", "has_null")

    def __init__(self, name, props=None, children=None, has_null=False):
        self.name = name
        self.props = props or []
        self.children = children or []
        self.has_null = has_null

    def child(self, name):
        for c in self.children:
            if c.name == name:
                return c
        return None

    def all(self, name):
        return [c for c in self.children if c.name == name]

    def obj_id(self):
        return self.props[0].value

    def obj_name(self):
        """b"Head\\x00\\x01Model" の形の名前の頭を返す。"""
        return self.props[1].value.split(b"\x00\x01")[0].decode("utf-8", "replace")

    def obj_class(self):
        return self.props[2].value.decode("utf-8", "replace") if len(self.props) > 2 else ""


class FBX:
    def __init__(self, version, root_children, foot_id):
        self.version = version
        self.children = root_children
        self.foot_id = foot_id

    def child(self, name):
        for c in self.children:
            if c.name == name:
                return c
        return None


def _read_prop(d, p):
    code = d[p:p + 1]
    p += 1
    if code in SCALAR:
        fmt, size = SCALAR[code]
        return Prop(code, struct.unpack_from(fmt, d, p)[0]), p + size
    if code in (b"S", b"R"):
        n = struct.unpack_from("<I", d, p)[0]
        p += 4
        return Prop(code, d[p:p + n]), p + n
    if code in ARR:
        n, enc, clen = struct.unpack_from("<III", d, p)
        p += 12
        return Prop(code, raw=d[p:p + clen], enc=enc, n=n), p + clen
    raise ValueError(f"unknown prop {code!r} at {p - 1}")


def _read_node(d, p):
    end, nprops, plen, nlen = struct.unpack_from("<IIIB", d, p)
    if end == 0:
        return None, p + 13
    q = p + 13
    name = d[q:q + nlen]
    q += nlen
    start_props = q
    props = []
    for _ in range(nprops):
        pr, q = _read_prop(d, q)
        props.append(pr)
    if q != start_props + plen:
        raise ValueError(f"prop list length mismatch at {p}")
    node = Node(name, props)
    while q < end:
        ch, q = _read_node(d, q)
        if ch is None:
            node.has_null = True
            break
        node.children.append(ch)
    if q != end:
        raise ValueError(f"node end mismatch at {p}: {q} != {end} ({name!r})")
    return node, end


def read(path):
    d = Path(path).read_bytes()
    if d[: len(HEAD_MAGIC)] != HEAD_MAGIC:
        raise ValueError("not binary FBX")
    version = struct.unpack_from("<I", d, len(HEAD_MAGIC))[0]
    if version >= 7500:
        raise ValueError("このスクリプトは 64 ビットの節の形（7500 以上）を扱わない")
    p = len(HEAD_MAGIC) + 4
    kids = []
    while True:
        ch, p = _read_node(d, p)
        if ch is None:
            break
        kids.append(ch)
    foot_id = d[p:p + 16]
    return FBX(version, kids, foot_id)


def _write_node(buf, node):
    head_at = len(buf)
    buf += b"\0" * 13
    name = node.name
    buf += name
    start_props = len(buf)
    for pr in node.props:
        buf += pr.to_bytes()
    plen = len(buf) - start_props
    for ch in node.children:
        _write_node(buf, ch)
    if node.has_null:
        buf += b"\0" * 13
    struct.pack_into("<IIIB", buf, head_at, len(buf), len(node.props), plen, len(name))


def write_bytes(fbx):
    buf = bytearray()
    buf += HEAD_MAGIC + struct.pack("<I", fbx.version)
    for ch in fbx.children:
        _write_node(buf, ch)
    buf += b"\0" * 13
    buf += fbx.foot_id
    buf += b"\0" * 4
    pad = ((len(buf) + 15) & ~15) - len(buf)
    if pad == 0:
        pad = 16
    buf += b"\0" * pad
    buf += struct.pack("<I", fbx.version)
    buf += b"\0" * 120
    buf += FOOT_MAGIC
    return bytes(buf)
