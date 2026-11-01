"""金鬼の斬馬刀セットのモーション（#141）

刃が重いので、腰が先に回り、胸・腕と続いて刃は最後に付いてくる（LAG で腰と胸を前へずらす。刃のキーは打つコマの通り）。
振りかぶりに時間を掛け、打つ所で一番速く、振り抜いた後は刃に引かれて体が流れ、踏ん張って止める。
時刻は実時間（Config.luau の Zanbato のタイムライン ÷ 攻撃の速さ 0.8）。
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from rig import STUD, Rig, default_cache_dir
from solve import K, Clip, Weapon, build_all
from stance import P, Stance

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
RIG = os.path.expanduser("~/musou-work/characters/kanaoni/rig.rigged_character_glb.glb")
OUT = os.path.join(default_cache_dir(), "kanaoni.json")
LAG = {"hips": -0.06, "chest": -0.03, "grip": -0.012}

FEET = dict(rfx=-5.0, rfz=6.0, rfu=0.0, rfp=0.0, rfy=-18.0, lfx=5.0, lfz=-6.0, lfu=0.0, lfp=0.0, lfy=18.0, rfw=0.0, lfw=0.0)
BODY = dict(hx=0.0, hy=-9.0, hz=0.0, hyaw=0.0, hpitch=4.0, hroll=0.0, cyaw=0.0, cpitch=3.0, croll=0.0, hdyaw=0.0, hdpitch=0.0, hdroll=0.0, spin=0.0)
ARM = dict(relb=38.0, lelb=38.0, lgap=26.0, gx=0.0, lw=1.0)

# 担ぎ。右手だけで柄を持ち、刃を右肩に乗せる。左手は下げる
KATSUGI = {**FEET, **BODY, **ARM, "gy": -40.0, "gr": 36.0, "gh": 110.0, "ty": 12.0, "tp": 126.0, "tr": 0.0, "lw": 0.0, "relb": 52.0, "cyaw": -8.0, "hyaw": -4.0}

# 右の後ろへ引き絞った所。切っ先は右の後ろ、刃は左を向く（右から左へ払う）
HIKI_R = P(KATSUGI, gy=-68.0, gr=36.0, gh=82.0, ty=-138.0, tp=6.0, tr=90.0, lw=1.0, hyaw=-34.0, cyaw=-48.0, hy=-16.0, hroll=-4.0, hdyaw=-14.0, relb=30.0, lelb=18.0, hpitch=6.0, cpitch=6.0)
# 前を通る所。腕は伸び切り、腰は前へ
HARAI_MID = P(KATSUGI, gy=0.0, gr=52.0, gh=82.0, ty=4.0, tp=3.0, tr=90.0, lw=1.0, hyaw=4.0, cyaw=4.0, hy=-17.0, hz=6.0, hpitch=8.0, cpitch=9.0, relb=20.0, lelb=20.0, hdyaw=0.0)
# 振り抜いて左の後ろへ流れた所。刃に引かれて体が開く
NUKE_L = P(KATSUGI, gy=74.0, gr=40.0, gh=84.0, ty=146.0, tp=-2.0, tr=90.0, lw=1.0, hyaw=42.0, cyaw=62.0, hy=-15.0, hz=6.0, hroll=4.0, hpitch=8.0, cpitch=6.0, hdyaw=26.0, relb=18.0, lelb=40.0)
# 左の後ろへ引いた所（左から右へ返す）
HIKI_L = P(NUKE_L, tr=-90.0, gy=70.0, ty=138.0, tp=4.0)
HARAI_MID_R = P(HARAI_MID, ty=-4.0, tr=-90.0, gh=88.0, tp=5.0, hyaw=-4.0, cyaw=-4.0)
NUKE_R = P(KATSUGI, gy=-74.0, gr=38.0, gh=88.0, ty=-146.0, tp=4.0, tr=-90.0, lw=1.0, hyaw=-42.0, cyaw=-60.0, hy=-14.0, hz=4.0, hroll=-4.0, hpitch=7.0, cpitch=5.0, hdyaw=-24.0, relb=40.0, lelb=18.0)
# 上段。右の頭の横まで手を上げ、刃を後ろへ倒す
JOU = P(KATSUGI, gy=-44.0, gr=32.0, gh=118.0, ty=22.0, tp=124.0, tr=0.0, lw=1.0, hyaw=-14.0, cyaw=-22.0, hy=-5.0, hz=-4.0, hpitch=-2.0, cpitch=-9.0, hdyaw=4.0, hdpitch=-4.0, relb=72.0, lelb=22.0)
# 叩きつけの途中と、床まで落ちた所
OROSHI = P(KATSUGI, gy=-3.0, gr=50.0, gh=88.0, ty=0.0, tp=-2.0, tr=0.0, lw=1.0, hyaw=2.0, cyaw=2.0, hy=-18.0, hz=8.0, hpitch=12.0, cpitch=16.0, relb=24.0, lelb=24.0)
YUKA = P(OROSHI, gh=62.0, gr=52.0, tp=-14.0, hy=-26.0, hz=10.0, hpitch=20.0, cpitch=26.0, hdpitch=-14.0)


def attack(stance):
    s = stance
    return [
        # 1段目 右の後ろへ引き絞り、腰から回して右から左へ大きく払う
        Clip(
            "A1", 1.05,
            [
                K(0.00, KATSUGI),
                K(0.16, P(KATSUGI, gy=-52.0, gr=34.0, gh=98.0, ty=-40.0, tp=88.0, tr=20.0, lw=0.7, hyaw=-18.0, cyaw=-26.0, hy=-11.0)),
                K(0.36, HIKI_R, lfu=7.0, lfw=4.0),
                K(0.44, P(HIKI_R, gy=-54.0, gr=42.0, ty=-112.0, tp=4.0, hyaw=-24.0, cyaw=-34.0), lfu=3.0, lfw=12.0),
                K(0.50, HARAI_MID, lfw=20.0),
                K(0.58, NUKE_L, lfw=26.0, lfx=12.0, rfp=20.0),
                K(0.70, P(NUKE_L, gy=80.0, ty=158.0, tp=-7.0, gh=78.0, hyaw=46.0, cyaw=66.0, hy=-19.0), lfw=26.0, lfx=12.0, rfp=24.0),
                K(1.05, P(NUKE_L, gy=74.0, ty=150.0, tp=-9.0, gh=78.0, hy=-16.0, hyaw=40.0, cyaw=56.0), lfw=26.0, lfx=12.0, rfp=10.0),
            ],
            hits=[0.50], adv=(0.0, 0.625, 0.5 * STUD), lag=LAG, label="1 右から払う",
        ),
        # 2段目 流れた刃を引き戻し、左から右へ返す
        Clip(
            "A2", 0.875,
            [
                K(0.00, P(NUKE_L, tr=90.0, gy=74.0, ty=150.0, tp=-9.0, gh=78.0, hy=-16.0, hyaw=40.0, cyaw=56.0), lfw=0.0, lfx=12.0, rfp=10.0),
                K(0.14, P(NUKE_L, tr=-30.0, gy=78.0, ty=146.0, tp=-2.0, gh=80.0, hy=-20.0, hyaw=44.0, cyaw=64.0), lfx=12.0, rfu=5.0),
                K(0.30, P(HIKI_L, hy=-17.0, hyaw=30.0, cyaw=46.0, gy=60.0, gr=42.0, ty=122.0), lfx=12.0, rfu=6.0, rfw=6.0),
                K(0.375, HARAI_MID_R, lfx=8.0, rfw=14.0),
                K(0.455, NUKE_R, lfx=8.0, rfw=20.0, rfx=-10.0, lfp=20.0),
                K(0.60, P(NUKE_R, gy=-80.0, ty=-158.0, tp=-3.0, gh=82.0, hyaw=-46.0, cyaw=-64.0, hy=-18.0), lfx=8.0, rfw=20.0, rfx=-10.0, lfp=24.0),
                K(0.875, P(NUKE_R, gy=-76.0, ty=-150.0, tp=-6.0, gh=82.0, hy=-15.0, hyaw=-40.0, cyaw=-54.0), lfx=8.0, rfw=20.0, rfx=-10.0, lfp=8.0),
            ],
            hits=[0.375], adv=(0.0, 0.5, 0.5 * STUD), lag=LAG, label="2 左から返す",
        ),
        # 3段目 頭の上まで担ぎ上げ、床へ叩きつける
        Clip(
            "A3", 1.10,
            [
                K(0.00, P(NUKE_R, gy=-76.0, ty=-150.0, tp=-6.0, gh=82.0, hy=-15.0, hyaw=-40.0, cyaw=-54.0), rfw=0.0, rfx=-10.0, lfp=8.0),
                K(0.18, P(NUKE_R, gy=-66.0, gr=32.0, gh=100.0, ty=-120.0, tp=60.0, tr=-30.0, hy=-16.0, hyaw=-32.0, cyaw=-44.0, relb=55.0), rfx=-10.0),
                K(0.40, JOU, rfx=-8.0, lfu=9.0, lfw=4.0),
                K(0.46, P(JOU, gh=112.0, gr=34.0, tp=88.0, gy=-18.0, hy=-10.0, cpitch=-2.0), rfx=-6.0, lfu=4.0, lfw=10.0),
                K(0.50, OROSHI, lfw=17.0, lfp=0.0),
                K(0.54, YUKA, lfw=17.0, rfp=14.0),
                K(0.80, P(YUKA, hy=-24.0, cpitch=23.0), lfw=17.0, rfp=10.0),
                K(1.10, P(YUKA, gh=70.0, tp=-12.0, hy=-18.0, cpitch=16.0, hpitch=14.0), lfw=17.0),
            ],
            hits=[0.50], adv=(0.0, 0.5, 0.5 * STUD), lag=LAG, label="3 叩きつけ",
        ),
        # 4段目 床から引き抜き、左下から右上へ払い上げる
        Clip(
            "A4", 0.90,
            [
                K(0.00, P(YUKA, gh=70.0, tp=-12.0, hy=-18.0, cpitch=16.0, hpitch=14.0)),
                K(0.14, P(YUKA, gy=34.0, gr=46.0, gh=68.0, ty=60.0, tp=-12.0, tr=-110.0, hy=-20.0, hyaw=20.0, cyaw=30.0, cpitch=14.0, hpitch=12.0, hdyaw=8.0)),
                K(0.28, P(NUKE_L, gy=62.0, gr=40.0, gh=70.0, ty=118.0, tp=-10.0, tr=-120.0, hy=-20.0, hyaw=34.0, cyaw=50.0), rfu=4.0),
                K(0.35, P(HARAI_MID_R, gh=88.0, tp=16.0, tr=-110.0, hy=-14.0), rfw=12.0),
                K(0.43, P(NUKE_R, gy=-66.0, gr=36.0, gh=106.0, ty=-124.0, tp=44.0, tr=-120.0, hy=-6.0, relb=62.0), rfw=24.0, rfx=-10.0, lfp=24.0),
                K(0.60, P(NUKE_R, gy=-70.0, gr=34.0, gh=112.0, ty=-134.0, tp=56.0, tr=-110.0, hy=-5.0, relb=66.0), rfw=30.0, rfx=-10.0, lfp=26.0, lfw=20.0),
                K(0.90, P(NUKE_R, gy=-60.0, gr=30.0, gh=108.0, ty=-120.0, tp=62.0, tr=-80.0, hy=-9.0, relb=62.0, hyaw=-30.0, cyaw=-44.0), rfw=34.0, rfx=-10.0, lfw=34.0, lfp=4.0),
            ],
            hits=[0.35], adv=(0.0, 0.45, 1.0 * STUD), lag=LAG, label="4 払い上げ",
        ),
        # 5段目 刃の勢いに乗って一周する
        Clip(
            "A5", 1.0,
            [
                K(0.00, P(NUKE_R, gy=-60.0, gr=30.0, gh=108.0, ty=-120.0, tp=62.0, tr=-80.0, hy=-9.0, relb=62.0, hyaw=-30.0, cyaw=-44.0), rfx=-10.0),
                K(0.26, P(HIKI_R, hy=-18.0, gy=-60.0), **s.turned(-30.0, FEET), spin=-30.0),
                K(0.375, P(HARAI_MID, gy=-36.0, gr=50.0, ty=-44.0, hy=-18.0), **s.turned(40.0, FEET), spin=40.0),
                K(0.50, P(HARAI_MID, gy=-36.0, gr=50.0, ty=-46.0, hy=-16.0), **s.turned(170.0, FEET), spin=170.0, rfu=5.0),
                K(0.62, P(HARAI_MID, gy=-36.0, gr=50.0, ty=-48.0, hy=-16.0), **s.turned(300.0, FEET), spin=300.0, lfu=5.0),
                K(0.74, P(HARAI_MID, gy=-30.0, gr=48.0, ty=-40.0, hy=-18.0), **s.turned(372.0, FEET), spin=372.0),
                K(1.00, P(HARAI_MID, gy=-30.0, gr=44.0, ty=-36.0, tp=-3.0, gh=78.0, hy=-16.0), **s.turned(360.0, FEET), spin=360.0),
            ],
            hits=[0.375], adv=(0.0, 0.55, 0.5 * STUD), lag=LAG, label="5 回転薙ぎ",
        ),
        # 6段目 跳んで右前へ叩き下ろし、着地で衝撃を出す。引き抜いて肩へ担ぎ直す
        Clip(
            "A6", 1.60,
            [
                K(0.00, P(HARAI_MID, gy=-30.0, gr=44.0, ty=-36.0, tp=-3.0, gh=78.0, hy=-16.0)),
                K(0.22, P(JOU, gy=-40.0, gr=30.0, gh=100.0, ty=-50.0, tp=70.0, tr=-20.0, hy=-22.0, hyaw=-20.0, cyaw=-26.0, hpitch=12.0, cpitch=8.0)),
                K(0.42, JOU, hy=12.0, rfu=16.0, lfu=20.0, lfw=8.0, rfw=8.0),
                K(0.50, P(JOU, gh=114.0, gr=34.0, tp=92.0, gy=-16.0, hy=4.0, cpitch=2.0), rfu=6.0, lfu=8.0, lfw=14.0, rfw=14.0),
                K(0.5625, OROSHI, lfw=17.0, rfw=17.0),
                K(0.62, YUKA, hy=-30.0, lfw=17.0, rfw=17.0, lfx=9.0, rfx=-9.0),
                K(1.00, P(YUKA, hy=-27.0, cpitch=24.0), lfw=17.0, rfw=17.0, lfx=9.0, rfx=-9.0),
                K(1.28, P(JOU, gy=-40.0, gr=32.0, gh=98.0, ty=-50.0, tp=70.0, tr=-10.0, hy=-16.0, hyaw=-14.0, cyaw=-20.0, cpitch=6.0), lfw=17.0, rfw=17.0, lfx=9.0, rfx=-9.0),
                K(1.60, KATSUGI, lfw=17.0, rfw=17.0),
            ],
            hits=[0.5625, 0.625], adv=(0.0, 0.6875, 1.0 * STUD), lag=LAG, label="6 跳び叩き",
        ),
    ]


def charge(stance):
    s = stance
    a1_end = P(NUKE_L, gy=74.0, ty=150.0, tp=-9.0, gh=78.0, hy=-16.0, hyaw=40.0, cyaw=56.0)
    a2_end = P(NUKE_R, gy=-76.0, ty=-150.0, tp=-6.0, gh=82.0, hy=-15.0, hyaw=-40.0, cyaw=-54.0)
    a3_end = P(YUKA, gh=70.0, tp=-12.0, hy=-18.0, cpitch=16.0, hpitch=14.0)
    a4_end = P(NUKE_R, gy=-60.0, gr=30.0, gh=108.0, ty=-120.0, tp=62.0, tr=-80.0, hy=-9.0, relb=62.0, hyaw=-30.0, cyaw=-44.0)
    a5_end = P(HARAI_MID, gy=-30.0, gr=44.0, ty=-36.0, tp=-3.0, gh=78.0, hy=-16.0)
    return [
        # C1 深く引き絞って溜め、踏み込んで前の群れを払い飛ばす
        Clip(
            "C1", 1.40,
            [
                K(0.00, KATSUGI),
                K(0.22, P(KATSUGI, gy=-52.0, gr=34.0, gh=98.0, ty=-40.0, tp=88.0, tr=20.0, lw=0.7, hyaw=-18.0, cyaw=-26.0, hy=-13.0)),
                K(0.48, P(HIKI_R, hy=-23.0, hyaw=-40.0, cyaw=-54.0, ty=-146.0, gy=-72.0), lfu=9.0, lfw=8.0),
                K(0.58, P(HIKI_R, hy=-21.0, hyaw=-30.0, cyaw=-40.0, gy=-58.0, gr=42.0, ty=-118.0), lfu=4.0, lfw=34.0),
                K(0.65, P(HARAI_MID, gh=86.0, hy=-21.0, hz=10.0), lfw=58.0, rfw=30.0, rfp=14.0),
                K(0.74, P(NUKE_L, hy=-19.0, hz=10.0), lfw=68.0, lfx=14.0, rfw=46.0, rfp=24.0),
                K(0.95, P(NUKE_L, gy=82.0, ty=162.0, tp=-8.0, gh=78.0, hyaw=48.0, cyaw=68.0, hy=-22.0, hz=8.0), lfw=68.0, lfx=14.0, rfw=60.0, rfp=20.0),
                K(1.40, P(a1_end, hz=4.0), lfw=68.0, lfx=12.0, rfw=68.0, rfp=6.0),
            ],
            hits=[0.65], adv=(0.0, 0.775, 2.0 * STUD), lag=LAG, label="C1 溜め払い",
        ),
        # C2 屈んで溜め、床から真上へ斬り上げて打ち上げる
        Clip(
            "C2", 1.3125,
            [
                K(0.00, a1_end, lfx=12.0, rfp=10.0),
                K(0.26, P(YUKA, gy=-18.0, gr=44.0, gh=56.0, ty=-26.0, tp=-14.0, tr=178.0, hy=-28.0, hyaw=-8.0, cyaw=-10.0, hpitch=18.0, cpitch=20.0, hdpitch=-8.0)),
                K(0.42, P(YUKA, gy=-14.0, gr=46.0, gh=54.0, ty=-20.0, tp=-15.0, tr=178.0, hy=-31.0, hyaw=-6.0, cyaw=-8.0, hpitch=20.0, cpitch=22.0, hdpitch=-6.0)),
                K(0.50, P(OROSHI, gy=-3.0, gr=52.0, gh=92.0, tp=28.0, tr=180.0, hy=-12.0, hpitch=6.0, cpitch=4.0), rfw=9.0, lfw=4.0),
                K(0.60, P(JOU, gy=-14.0, gr=34.0, gh=118.0, ty=2.0, tp=84.0, tr=180.0, hy=3.0, hz=2.0, hyaw=0.0, cyaw=0.0, cpitch=-8.0, hdpitch=-16.0, relb=55.0, lelb=48.0), rfw=14.0, lfw=10.0, rfp=14.0, lfp=22.0),
                K(0.82, P(JOU, gy=-20.0, gr=32.0, gh=118.0, ty=6.0, tp=112.0, tr=150.0, hy=0.0, hz=0.0, hyaw=-6.0, cyaw=-10.0, cpitch=-8.0, hdpitch=-12.0), rfw=17.0, lfw=17.0, rfp=4.0),
                K(1.3125, P(JOU, tr=40.0, hy=-8.0), rfw=17.0, lfw=17.0),
            ],
            hits=[0.50], adv=(0.0, 0.625, 0.5 * STUD), lag=LAG, label="C2 斬り上げ",
        ),
        # C3 払ってから、頭の上へ担ぎ上げて2回叩きつける
        Clip(
            "C3", 1.70,
            [
                K(0.00, a2_end, rfx=-10.0, lfp=8.0),
                K(0.28, P(HIKI_R, hy=-19.0), lfu=6.0),
                K(0.38, P(HIKI_R, gy=-54.0, gr=42.0, ty=-112.0, tp=4.0, hyaw=-24.0, cyaw=-34.0), lfw=6.0),
                K(0.45, HARAI_MID, lfw=12.0),
                K(0.54, P(NUKE_L, gh=98.0, tp=20.0, tr=60.0, relb=30.0), lfw=14.0),
                K(0.68, P(JOU, gy=-20.0, gr=32.0, ty=12.0, tp=102.0, hy=-7.0), lfw=14.0, lfu=6.0),
                K(0.75, OROSHI, lfw=17.0),
                K(0.79, YUKA, lfw=17.0, hy=-27.0),
                K(0.98, P(JOU, gy=-24.0, gr=32.0, ty=12.0, tp=96.0, hy=-8.0, cpitch=-5.0), lfw=17.0, rfu=8.0, rfw=6.0),
                K(1.05, P(OROSHI, hy=-22.0), lfw=17.0, rfw=17.0),
                K(1.10, P(YUKA, hy=-33.0, cpitch=28.0), lfw=17.0, rfw=17.0, lfx=9.0, rfx=-9.0),
                K(1.40, P(YUKA, hy=-30.0, cpitch=25.0), lfw=17.0, rfw=17.0, lfx=9.0, rfx=-9.0),
                K(1.70, P(YUKA, gh=70.0, tp=-12.0, hy=-20.0, cpitch=17.0, hpitch=14.0), lfw=17.0, rfw=17.0, lfx=5.0, rfx=-5.0),
            ],
            hits=[0.45, 0.75, 1.05], adv=(0.0, 1.1, 0.5 * STUD), lag=LAG, label="C3 払いと叩きつけ",
        ),
        # C4 大きく捻って溜め、周りを吹き飛ばす一周
        Clip(
            "C4", 1.375,
            [
                K(0.00, a3_end),
                K(0.40, P(HIKI_R, hy=-25.0, gy=-58.0, ty=-96.0, tp=4.0), **s.turned(-60.0, FEET), spin=-60.0),
                K(0.50, P(HIKI_R, hy=-25.0, gy=-52.0, gr=44.0, ty=-84.0, tp=4.0), **s.turned(-44.0, FEET), spin=-44.0),
                K(0.575, P(HARAI_MID, gy=-36.0, gr=52.0, ty=-46.0, hy=-23.0), **s.turned(45.0, FEET), spin=45.0),
                K(0.70, P(HARAI_MID, gy=-36.0, gr=52.0, ty=-48.0, hy=-21.0), **s.turned(190.0, FEET), spin=190.0, rfu=6.0),
                K(0.84, P(HARAI_MID, gy=-36.0, gr=52.0, ty=-48.0, hy=-21.0), **s.turned(330.0, FEET), spin=330.0, lfu=6.0),
                K(0.98, P(HARAI_MID, gy=-30.0, gr=48.0, ty=-40.0, hy=-23.0), **s.turned(388.0, FEET), spin=388.0),
                K(1.375, P(HARAI_MID, gy=-28.0, gr=44.0, ty=-32.0, tp=-4.0, gh=76.0, hy=-18.0), **s.turned(360.0, FEET), spin=360.0),
            ],
            hits=[0.575], lag=LAG, label="C4 大回転",
        ),
        # C5 左右へ重く2回払い、深く引き絞ってから払い飛ばす
        Clip(
            "C5", 1.85,
            [
                K(0.00, a4_end, rfx=-10.0),
                K(0.30, HIKI_R, lfu=5.0, lfw=3.0),
                K(0.37, P(HIKI_R, gy=-54.0, gr=42.0, ty=-112.0, tp=4.0, hyaw=-24.0, cyaw=-34.0), lfw=8.0),
                K(0.425, HARAI_MID, lfw=12.0),
                K(0.52, NUKE_L, lfw=14.0, rfp=14.0),
                K(0.70, P(HIKI_L, gy=66.0, ty=130.0, hyaw=34.0, cyaw=50.0), lfw=14.0, rfp=6.0, rfu=5.0),
                K(0.77, P(HIKI_L, gy=50.0, gr=44.0, ty=108.0, hyaw=22.0, cyaw=30.0), lfw=14.0, rfw=6.0, rfu=3.0),
                K(0.825, HARAI_MID_R, lfw=14.0, rfw=12.0),
                K(0.92, NUKE_R, lfw=14.0, rfw=14.0, lfp=14.0),
                K(1.14, P(HIKI_R, hy=-24.0, ty=-146.0, gy=-72.0, hyaw=-38.0, cyaw=-54.0), lfw=18.0, lfu=8.0, rfw=14.0),
                K(1.22, P(HIKI_R, hy=-22.0, gy=-56.0, gr=44.0, ty=-112.0, hyaw=-26.0, cyaw=-36.0), lfw=24.0, rfw=14.0),
                K(1.275, P(HARAI_MID, gr=54.0, hy=-22.0, hz=10.0), lfw=30.0, rfw=20.0, rfp=14.0),
                K(1.37, P(NUKE_L, hy=-20.0, hz=10.0), lfw=34.0, lfx=14.0, rfw=26.0, rfp=24.0),
                K(1.56, P(NUKE_L, gy=82.0, ty=162.0, tp=-8.0, gh=78.0, hyaw=48.0, cyaw=68.0, hy=-23.0, hz=8.0), lfw=34.0, lfx=14.0, rfw=30.0, rfp=20.0),
                K(1.85, P(a1_end, hz=4.0), lfw=34.0, lfx=12.0, rfw=34.0, rfp=6.0),
            ],
            hits=[0.425, 0.825, 1.275], adv=(0.0, 1.32, 1.0 * STUD), lag=LAG, label="C5 重い連撃",
        ),
        # C6 ゆっくり担ぎ上げて溜め、渾身の力で床へ叩きつける
        Clip(
            "C6", 2.0,
            [
                K(0.00, a5_end),
                K(0.34, P(JOU, gy=-40.0, gr=30.0, gh=100.0, ty=-40.0, tp=76.0, tr=-20.0, hy=-20.0, hyaw=-20.0, cyaw=-26.0, cpitch=8.0)),
                K(0.70, P(JOU, hy=-10.0, tp=132.0, cpitch=-12.0), lfu=10.0, lfw=8.0, rfz=10.0),
                K(0.80, P(JOU, hy=-14.0, tp=140.0, cpitch=-14.0, hz=-6.0), lfu=14.0, lfw=20.0, rfz=10.0),
                K(0.875, P(OROSHI, hy=-22.0, hz=10.0), lfw=38.0, rfw=20.0, rfz=10.0),
                K(0.94, P(YUKA, hy=-33.0, hz=12.0, cpitch=30.0), lfw=44.0, rfw=30.0, rfz=10.0),
                K(1.00, P(YUKA, hy=-36.0, hz=12.0, cpitch=32.0, gh=58.0), lfw=51.0, rfw=38.0, rfz=10.0, lfx=9.0, rfx=-9.0, rfp=12.0),
                K(1.50, P(YUKA, hy=-33.0, hz=11.0, cpitch=29.0, gh=60.0), lfw=51.0, rfw=46.0, rfz=10.0, lfx=9.0, rfx=-9.0),
                K(2.00, P(YUKA, hy=-20.0, hz=6.0, cpitch=16.0, hpitch=14.0, gh=70.0, tp=-12.0), lfw=51.0, rfw=51.0, lfx=5.0, rfx=-5.0),
            ],
            hits=[0.875, 1.0], adv=(0.0, 1.125, 1.5 * STUD), lag=LAG, label="C6 渾身の叩きつけ",
        ),
    ]


def others(stance):
    guard = P(KATSUGI, gy=-14.0, gr=30.0, gh=90.0, gx=-4.0, ty=-6.0, tp=84.0, tr=90.0, lw=1.0, hyaw=-6.0, cyaw=-8.0, hy=-16.0, hz=-2.0, hpitch=6.0, cpitch=8.0, relb=45.0, lelb=38.0, hdyaw=10.0)
    return [
        # ジャンプ攻撃。空中で頭の上に上げ、落ちながら叩きつける
        Clip(
            "J", 0.925,
            [
                K(0.00, JOU, hy=2.0, rfu=16.0, lfu=20.0, rfz=10.0, lfz=-2.0),
                K(0.14, P(JOU, tp=132.0, hy=0.0), rfu=10.0, lfu=14.0, rfz=10.0, lfz=-4.0),
                K(0.225, P(OROSHI, hy=-24.0), rfz=8.0, lfz=-6.0),
                K(0.30, P(YUKA, hy=-34.0, cpitch=30.0), rfz=8.0, lfz=-6.0, lfx=9.0, rfx=-9.0),
                K(0.62, P(YUKA, hy=-31.0, cpitch=27.0), rfz=8.0, lfz=-6.0, lfx=9.0, rfx=-9.0),
                K(0.925, P(YUKA, gh=70.0, tp=-12.0, hy=-20.0, cpitch=17.0, hpitch=14.0), lfx=5.0, rfx=-5.0),
            ],
            hits=[0.225], label="ジャンプ攻撃",
        ),
        # ガード。幅の広い刃を立てて、盾にする
        Clip(
            "Guard", 1.2,
            [K(0.00, guard), K(0.60, P(guard, hy=-17.0)), K(1.20, guard)],
            label="ガード",
        ),
        Clip(
            "GuardHit", 0.75,
            [
                K(0.00, guard),
                K(0.10, P(guard, gr=20.0, gh=94.0, tp=90.0, hy=-20.0, hz=-9.0, cpitch=-6.0, hpitch=0.0), lfp=12.0),
                K(0.75, guard),
            ],
            label="ガードの被弾",
        ),
        # ガードカウンター。立てた刃をそのまま叩き落とす（判定が 0.05 秒なので振りかぶりは無い）
        Clip(
            "GC", 0.4375,
            [K(0.00, P(guard, tr=0.0)), K(0.0625, OROSHI), K(0.12, YUKA), K(0.4375, P(YUKA, hy=-20.0, cpitch=18.0, gh=68.0, tp=-12.0))],
            hits=[0.0625], label="ガードカウンター",
        ),
        # 構え。Kamae は止まっている間（足まで）、KamaeUe は走る間（腕だけ）
        Clip("Kamae", 2.0, [K(0.0, KATSUGI), K(1.0, P(KATSUGI, hy=-10.0, gh=107.5)), K(2.0, KATSUGI)], label="担ぎ"),
        Clip("KamaeUe", 1.0, [K(0.0, KATSUGI), K(1.0, KATSUGI)], label="走る間の担ぎ"),
    ]


def main():
    rig = Rig(RIG)
    weapon = Weapon(REPO, "Gyuto", 70, 0.2)
    print("握りから切っ先", round(weapon.tip, 1), "柄の端", round(weapon.butt, 1))
    for n in ("Hips", "Spine", "Head", "LeftArm", "RightArm", "LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"):
        print(n, [round(x, 1) for x in rig.rest_pos[n]])
    stance = Stance(rig)
    clips = attack(stance) + charge(stance) + others(stance)
    result = build_all(rig, weapon, clips, OUT)
    for name, clip in result["clips"].items():
        print(name, clip["length"], clip["hits"], clip["check"])


if __name__ == "__main__":
    main()
