"""キーの値を組むときの助け（#141）"""

import math


def P(base, **over):
    """値の表 base に over を重ねた表"""
    values = dict(base)
    values.update(over)
    return values


class Stance:
    """立ち位置を回すときの足の値を出す。足の位置は休息の親指の付け根からのずれ"""

    def __init__(self, rig):
        self.rig = rig

    def turned(self, deg, pose):
        """pose の足を、体の軸のまわりに deg 度（左回り）回した値"""
        rig = self.rig
        out = {}
        rad = math.radians(deg)
        c, s = math.cos(rad), math.sin(rad)
        for side, pre in (("Left", "lf"), ("Right", "rf")):
            rest = rig.rest_pos[f"{side}ToeBase"]
            x = rest[0] + pose.get(pre + "x", 0.0)
            z = rest[2] + pose.get(pre + "z", 0.0)
            nx = x * c + z * s
            nz = -x * s + z * c
            out[pre + "x"] = nx - rest[0]
            out[pre + "z"] = nz - rest[2]
            out[pre + "y"] = deg
        return out
