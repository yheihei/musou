"""手で作ったクリップを、テストプレイの中で一時 ID にする文字列（testplay_jin.luau の buildClip の形）にする（#141）"""

from rig import add, mul, qconj, qmul, qrot, sub

FLIP = (0.0, 1.0, 0.0, 0.0)
SKIP = ("head_end", "headfront")


def fmt(values):
    out = []
    for v in values:
        s = f"{v:.4f}".rstrip("0").rstrip(".")
        out.append("0" if s in ("-0", "") else s)
    return ",".join(out)


def clip_text(rig, clip, name, priority="Action", loop=False):
    """クリップ clip（bake の結果）を文字列にする"""
    order = []
    parent_of = {"char1": ""}

    def walk(bone, parent):
        if bone in SKIP:
            return
        order.append(bone)
        parent_of[bone] = parent
        for child in rig.bones[bone]["children"]:
            walk(child, bone)

    walk("Hips", "char1")
    names = ["char1"] + order + ["Armature"]
    parent_of["Armature"] = ""
    header = ";".join(f"{n}:{parent_of[n]}" for n in names)
    lines = [f"S\t{name}\t{str(loop).lower()}\t{priority}\tugoki\t{clip['frames']}\t{clip['length']}", "O\t" + header]
    for i in range(clip["frames"]):
        t = i / clip["fps"]
        values = ["0,0,0,0,0,0,1"]
        for bone in order:
            track = clip["tracks"].get(bone)
            if track is None:
                values.append("-")
                continue
            rest = rig.bones[bone]
            q = qmul(qmul(FLIP, qmul(qconj(rest["r"]), tuple(track[i]))), FLIP)
            pos = (0.0, 0.0, 0.0)
            if bone == "Hips":
                moved = sub(tuple(clip["hips"][i]), rest["t"])
                pos = qrot(FLIP, qrot(qconj(rest["r"]), moved))
            values.append(fmt(pos + q))
        values.append("0,0,0,0,0,0,1")
        lines.append(f"K\t{t:.4f}\t" + ";".join(values))
    return "\n".join(lines)
