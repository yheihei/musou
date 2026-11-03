#!/usr/bin/env python3
"""GLB を正投影で描く（標準ライブラリと magick だけ）。形と顔の向きを目で見るための道具。

  python3 -I render_glb.py IN.glb OUT_PREFIX [--size 640] [--views front,back,left,right] [--zoom-head]

front は +Z から見た図。面の陰影は平らな光で、テクスチャは GLB に埋め込まれたものを読む。
"""

from __future__ import annotations

import argparse
import json
import math
import struct
import subprocess
import tempfile
import zlib
from pathlib import Path

COMP = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NUM = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load(path: str):
    data = Path(path).read_bytes()
    jl, _ = struct.unpack("<I4s", data[12:20])
    g = json.loads(data[20:20 + jl])
    off = 20 + jl
    bl, _ = struct.unpack("<I4s", data[off:off + 8])
    bin_ = data[off + 8:off + 8 + bl]

    def accessor(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        fmt, size = COMP[a["componentType"]]
        n = NUM[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = v.get("byteStride", size * n)
        out = []
        for k in range(a["count"]):
            out.append(struct.unpack_from("<" + fmt * n, bin_, start + k * stride))
        return out

    prim = g["meshes"][0]["primitives"][0]
    pos = accessor(prim["attributes"]["POSITION"])
    uv = accessor(prim["attributes"]["TEXCOORD_0"])
    idx = [t[0] for t in accessor(prim["indices"])]

    mesh_node = next((n for n in g["nodes"] if n.get("mesh") == 0), None)
    if mesh_node and "matrix" in mesh_node and "skin" not in mesh_node:
        m = mesh_node["matrix"]
        pos = [
            (
                m[0] * x + m[4] * y + m[8] * z + m[12],
                m[1] * x + m[5] * y + m[9] * z + m[13],
                m[2] * x + m[6] * y + m[10] * z + m[14],
            )
            for x, y, z in pos
        ]

    material = g["materials"][prim["material"]]
    tex_index = material["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image = g["images"][g["textures"][tex_index]["source"]]
    view = g["bufferViews"][image["bufferView"]]
    blob = bin_[view.get("byteOffset", 0) : view.get("byteOffset", 0) + view["byteLength"]]
    return pos, uv, idx, blob


def decode_texture(blob: bytes, size: int = 1024) -> bytes:
    with tempfile.TemporaryDirectory() as d:
        src = Path(d) / "tex"
        src.write_bytes(blob)
        raw = Path(d) / "tex.rgb"
        subprocess.run(
            ["magick", str(src), "-resize", f"{size}x{size}!", "-depth", "8", f"rgb:{raw}"],
            check=True,
        )
        return raw.read_bytes()


def write_png(path: str, w: int, h: int, rgb: bytearray) -> None:
    rows = b"".join(b"\0" + bytes(rgb[y * w * 3 : (y + 1) * w * 3]) for y in range(h))

    def chunk(t: bytes, d: bytes) -> bytes:
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))

    Path(path).write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(rows, 6))
        + chunk(b"IEND", b"")
    )


def project(view: str, p):
    x, y, z = p
    if view == "front":
        return x, y, z
    if view == "back":
        return -x, y, -z
    if view == "right":  # +X から見る（画面の左が +Z）
        return -z, y, x
    if view == "left":  # -X から見る
        return z, y, -x
    if view == "q34":  # 斜め前
        c, s = math.cos(math.radians(35)), math.sin(math.radians(35))
        return c * x + s * z, y, -s * x + c * z
    raise ValueError(view)


def render(pos, uv, idx, tex, tex_size, view, size, y_min=None, y_max=None, out=""):
    pts = [project(view, p) for p in pos]
    ymin = min(p[1] for p in pts) if y_min is None else y_min
    ymax = max(p[1] for p in pts) if y_max is None else y_max
    xs = [p[0] for p in pts if ymin <= p[1] <= ymax]
    xmid = (min(xs) + max(xs)) / 2
    span = max(ymax - ymin, max(xs) - min(xs)) * 1.06
    scale = size / span
    cx, cy = size / 2, size / 2
    ymid = (ymin + ymax) / 2

    rgb = bytearray(b"\xf2" * (size * size * 3))
    zbuf = [-1e9] * (size * size)
    light = (0.25, 0.45, 0.86)

    for t in range(0, len(idx), 3):
        a, b, c = idx[t], idx[t + 1], idx[t + 2]
        pa, pb, pc = pts[a], pts[b], pts[c]
        ax, ay = cx + (pa[0] - xmid) * scale, cy - (pa[1] - ymid) * scale
        bx, by = cx + (pb[0] - xmid) * scale, cy - (pb[1] - ymid) * scale
        ccx, ccy = cx + (pc[0] - xmid) * scale, cy - (pc[1] - ymid) * scale
        minx, maxx = max(int(min(ax, bx, ccx)), 0), min(int(max(ax, bx, ccx)) + 1, size - 1)
        miny, maxy = max(int(min(ay, by, ccy)), 0), min(int(max(ay, by, ccy)) + 1, size - 1)
        if minx > maxx or miny > maxy:
            continue
        d = (bx - ax) * (ccy - ay) - (ccx - ax) * (by - ay)
        if abs(d) < 1e-9:
            continue
        ux, uy, uz = pb[0] - pa[0], pb[1] - pa[1], pb[2] - pa[2]
        vx, vy, vz = pc[0] - pa[0], pc[1] - pa[1], pc[2] - pa[2]
        nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        nl = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
        shade = 0.62 + 0.42 * abs(nx * light[0] + ny * light[1] + nz * light[2]) / nl
        ta, tb, tc = uv[a], uv[b], uv[c]
        for py in range(miny, maxy + 1):
            for px in range(minx, maxx + 1):
                x_, y_ = px + 0.5, py + 0.5
                w1 = ((x_ - ax) * (ccy - ay) - (ccx - ax) * (y_ - ay)) / d
                w2 = ((bx - ax) * (y_ - ay) - (x_ - ax) * (by - ay)) / d
                w0 = 1 - w1 - w2
                if w0 < 0 or w1 < 0 or w2 < 0:
                    continue
                z = w0 * pa[2] + w1 * pb[2] + w2 * pc[2]
                i = py * size + px
                if z <= zbuf[i]:
                    continue
                zbuf[i] = z
                u_ = w0 * ta[0] + w1 * tb[0] + w2 * tc[0]
                v_ = w0 * ta[1] + w1 * tb[1] + w2 * tc[1]
                tx = int((u_ % 1.0) * (tex_size - 1))
                ty = int((v_ % 1.0) * (tex_size - 1))
                k = (ty * tex_size + tx) * 3
                j = i * 3
                rgb[j] = min(int(tex[k] * shade), 255)
                rgb[j + 1] = min(int(tex[k + 1] * shade), 255)
                rgb[j + 2] = min(int(tex[k + 2] * shade), 255)
    write_png(out, size, size, rgb)
    print("wrote", out)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("glb")
    parser.add_argument("out_prefix")
    parser.add_argument("--size", type=int, default=640)
    parser.add_argument("--views", default="front,back,left,right")
    parser.add_argument("--zoom-head", action="store_true", help="頭だけを大きく描く")
    args = parser.parse_args()

    pos, uv, idx, blob = load(args.glb)
    tex_size = 1024
    tex = decode_texture(blob, tex_size)
    ys = [p[1] for p in pos]
    print("tris", len(idx) // 3, "x", min(p[0] for p in pos), max(p[0] for p in pos), "y", min(ys), max(ys), "z", min(p[2] for p in pos), max(p[2] for p in pos))
    for view in args.views.split(","):
        if args.zoom_head:
            top = max(ys)
            height = top - min(ys)
            render(pos, uv, idx, tex, tex_size, view, args.size, top - height * 0.52, top, f"{args.out_prefix}_{view}_head.png")
        else:
            render(pos, uv, idx, tex, tex_size, view, args.size, out=f"{args.out_prefix}_{view}.png")


if __name__ == "__main__":
    main()
