#!/usr/bin/env python3
"""FBX の候補を全高 5 スタッドにそろえて、基準のカルマと実際の比率のまま並べて描く（標準ライブラリと magick だけ）。

  python3 -I karada_narabi.py OUTDIR 札=キャラ[:候補のFBX] [札=キャラ[:候補のFBX] ...]

キャラと候補のFBXは ~/musou-work/characters からの相対パス（例 刃0.80=jin:jin/head_kogata/s080/rig.fbx）。
色と姿勢はキャラの GLB、頭や体の形は候補の FBX と元の FBX の頂点の差を当てる。OUTDIR に front.png と q34.png ができる。

  python3 -I karada_narabi.py [--retsu 5] OUTDIR 札=キャラ[:候補のFBX]@ImportScale [...]

札のどれかに @ImportScale（型紙の取り込みの縮尺）を書くと、全員を実寸で描いて目の高さ 4.0 に線を引く（体格を比べる並べ方）。
このときカルマは自動で入らず、全員に @ImportScale が要る。--retsu は 1 段に並べる数（既定 4）。
"""

from __future__ import annotations

import importlib.util
import math
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fbxbin  # noqa: E402

spec = importlib.util.spec_from_file_location("render_glb", os.path.join(HERE, "render_glb.py"))
rg = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rg)

BASE = os.path.expanduser("~/musou-work/characters")
KIJUN = "カルマ=karma:karma/head_kogata/s060_h75/rig.fbx"
RIG_FBX = "rig.rigged_character_fbx.fbx"
FONT = "/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc"


def project_ext(view, p):
    """render_glb の視点に、\"az<角度>el<角度>\" を足す（az は +Z から +X の側へ回す。el は上から見下ろす）。"""
    if not view.startswith("az"):
        return rg.project(view, p)
    az_s, el_s = view[2:].split("el")
    az, el = math.radians(float(az_s)), math.radians(float(el_s))
    x, y, z = p
    x1 = math.cos(az) * x - math.sin(az) * z
    z1 = math.sin(az) * x + math.cos(az) * z
    y2 = math.cos(el) * y - math.sin(el) * z1
    z2 = math.sin(el) * y + math.cos(el) * z1
    return x1, y2, z2


def render_fixed(pos, uv, idx, tex, tex_size, view, width, height, scale, x_mid, y_mid, out, overlay_lines=()):
    """倍率を固定して描く。pos は描きたい単位のまま。overlay_lines は世界の y の水平線。"""
    pts = [project_ext(view, p) for p in pos]
    cx, cy = width / 2, height / 2
    rgb = bytearray(b"\xf2" * (width * height * 3))
    zbuf = [-1e9] * (width * height)
    light = (0.25, 0.45, 0.86)
    for t in range(0, len(idx), 3):
        a, b, c = idx[t], idx[t + 1], idx[t + 2]
        pa, pb, pc = pts[a], pts[b], pts[c]
        ax, ay = cx + (pa[0] - x_mid) * scale, cy - (pa[1] - y_mid) * scale
        bx, by = cx + (pb[0] - x_mid) * scale, cy - (pb[1] - y_mid) * scale
        ccx, ccy = cx + (pc[0] - x_mid) * scale, cy - (pc[1] - y_mid) * scale
        minx, maxx = max(int(min(ax, bx, ccx)), 0), min(int(max(ax, bx, ccx)) + 1, width - 1)
        miny, maxy = max(int(min(ay, by, ccy)), 0), min(int(max(ay, by, ccy)) + 1, height - 1)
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
                i = py * width + px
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
    for y_world in overlay_lines:
        py = int(cy - (y_world - y_mid) * scale)
        if 0 <= py < height:
            for px in range(width):
                j = (py * width + px) * 3
                rgb[j], rgb[j + 1], rgb[j + 2] = 90, 140, 220
    rg.write_png(out, width, height, rgb)
    print("wrote", out, flush=True)



def vertices(path):
    geo = next(c for c in fbxbin.read(path).child(b"Objects").children if c.name == b"Geometry")
    return geo.child(b"Vertices").props[0].values()


def glb_of(chara):
    """キャラの色と姿勢を読む GLB。クランの色違い（clan_colors.py の <キャラ>.glb）は最後に探す。"""
    for name in ("rig.animations.id0.animation_glb.glb", "rig.animations.0.animation_glb.glb", "rig.rigged_character_glb.glb", f"{chara}.glb"):
        path = f"{BASE}/{chara}/{name}"
        if os.path.exists(path):
            return path
    raise FileNotFoundError(chara)


def moto_fbx_of(chara):
    """候補と比べる元の FBX。クランの色違いは rig.rigged_character_fbx.fbx が無く、<キャラ>.fbx が元。"""
    for name in (RIG_FBX, f"{chara}.fbx"):
        path = f"{BASE}/{chara}/{name}"
        if os.path.exists(path):
            return path
    raise FileNotFoundError(f"{chara} の元の FBX")


def ateru(pos, chara, cand):
    """GLB の頂点 pos（m）に、候補の FBX と元の FBX の頂点の差（cm）を当てる。頂点の数が合わなければ止める。"""
    a, b = vertices(moto_fbx_of(chara)), vertices(f"{BASE}/{cand}")
    if not (len(a) == len(b) == len(pos) * 3):
        raise ValueError(f"頂点の数が合わない: GLB {len(pos)}・元の FBX {len(a) // 3}・候補 {len(b) // 3}（{chara}・{cand}）")
    return [
        (p[0] + (b[i * 3] - a[i * 3]) * 0.01, p[1] + (b[i * 3 + 1] - a[i * 3 + 1]) * 0.01, p[2] + (b[i * 3 + 2] - a[i * 3 + 2]) * 0.01)
        for i, p in enumerate(pos)
    ]


def job_jissun(args):
    """実寸（取り込みの縮尺）で描く。線は地面と目の高さ 4.0。"""
    label, chara, cand, view, outdir, index, import_scale = args
    pos, uv, idx, blob = rg.load(glb_of(chara))
    if cand:
        pos = ateru(pos, chara, cand)
    y0, k = min(p[1] for p in pos), import_scale * 100
    pts = [(p[0] * k, (p[1] - y0) * k, p[2] * k) for p in pos]
    tex = rg.decode_texture(blob, 1024)
    scale = 90
    out = f"{outdir}/{index:02d}_{view}.png"
    render_fixed(pts, uv, idx, tex, 1024, view, int(5.2 * scale), int(6.6 * scale), scale, 0.0, 2.9, out, overlay_lines=(0.0, 4.0))
    subprocess.run(["magick", out, "-gravity", "south", "-pointsize", "22", "-font", FONT, "-fill", "black", "-annotate", "+0+4", label, out], check=True)


def job(args):
    label, chara, cand, view, outdir, index = args
    pos, uv, idx, blob = rg.load(glb_of(chara))
    if cand:
        pos = ateru(pos, chara, cand)
    ys = [p[1] for p in pos]
    y0, k = min(ys), 5.0 / (max(ys) - min(ys))
    pts = [(p[0] * k, (p[1] - y0) * k, p[2] * k) for p in pos]
    tex = rg.decode_texture(blob, 1024)
    scale = 80
    out = f"{outdir}/{index:02d}_{view}.png"
    render_fixed(pts, uv, idx, tex, 1024, view, int(5.6 * scale), int(5.5 * scale), scale, 0.0, 2.6, out, overlay_lines=(0.0, 5.0))
    subprocess.run(["magick", out, "-gravity", "south", "-pointsize", "22", "-font", FONT, "-fill", "black", "-annotate", "+0+4", label, out], check=True)


def main():
    args = sys.argv[1:]
    retsu = 4
    if "--retsu" in args:
        i = args.index("--retsu")
        retsu = int(args[i + 1])
        del args[i : i + 2]
    if len(args) < 2:
        raise SystemExit(__doc__)
    outdir = args[0]
    os.makedirs(outdir, exist_ok=True)
    jissun = any("@" in text for text in args[1:])
    items = []
    for spec_text in ([] if jissun else [KIJUN]) + args[1:]:
        label, rest = spec_text.split("=", 1)
        rest, at, import_scale = rest.partition("@")
        if jissun and not at:
            raise SystemExit(f"実寸で並べるときは全員に @ImportScale が要る: {spec_text}")
        chara, _, cand = rest.partition(":")
        items.append((label, chara, cand or None) + ((float(import_scale),) if jissun else ()))
    jobs = [(l, c, f, v, outdir, i, *rest) for i, (l, c, f, *rest) in enumerate(items) for v in ("front", "q34")]
    with ProcessPoolExecutor(max_workers=8) as ex:
        list(ex.map(job_jissun if jissun else job, jobs))
    for view in ("front", "q34"):
        files = [f"{outdir}/{i:02d}_{view}.png" for i in range(len(items))]
        haikei = ["-background", "#f2f2f2"] if jissun else []
        subprocess.run(["magick", "montage", *files, *haikei, "-tile", f"{retsu}x", "-geometry", "+0+0", f"{outdir}/{view}.png"], check=True)
        print(f"{outdir}/{view}.png")


if __name__ == "__main__":
    main()
