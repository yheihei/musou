"""石舟斎の刀セットのモーション（#141。剣道を土台にして、無双らしく大きく動く）

時刻は Config.luau の Katana のタイムラインと同じ（打つコマが Startup）。頭が大きく腕が短いので、頭の真上へは手が届かない。
真っ向の振りかぶりは顔の前まで、大きな振りかぶりは肩の上の八相を通す。腰と胸を刃より少し先に動かし（LAG）、踏み込みは
前足を先に着いて後ろ足を残す。片手で振る技は左手を離して広げ、腕を刃より先へ伸ばす（切っ先は腕より 60 度遅れる握り）。
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from rig import STUD, Rig, default_cache_dir
from solve import K, Clip, Weapon, build_all
from stance import P, Stance

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
RIG = os.path.expanduser("~/musou-work/characters/sekishusai/rig.rigged_character_glb.glb")
OUT = os.path.join(default_cache_dir(), "sekishusai.json")
LAG = {"hips": -0.03, "chest": -0.015, "grip": -0.005}

# 足。右足を前、左足を後ろで踵を浮かせる
FEET = dict(rfx=2.0, rfz=10.0, rfu=0.0, rfp=0.0, rfy=0.0, lfx=-2.0, lfz=-10.0, lfu=0.0, lfp=22.0, lfy=0.0, rfw=0.0, lfw=0.0)
BODY = dict(hx=0.0, hy=-5.0, hz=0.0, hyaw=0.0, hpitch=2.0, hroll=0.0, cyaw=0.0, cpitch=0.0, croll=0.0, hdyaw=0.0, hdpitch=0.0, hdroll=0.0, spin=0.0)
ARM = dict(relb=42.0, lelb=32.0, lgap=17.0, gx=-4.0, lw=1.0, lhx=20.0, lhy=-30.0, lhz=6.0)
# 片手で振る間の左腕。後ろへ広げて釣り合いを取る
HIRAKI = dict(lw=0.0, lhx=26.0, lhy=-8.0, lhz=-16.0)

# 青眼の構え。肘を曲げて手を臍の前まで下げ、切っ先を相手の目へ上げる（腕と刀を一直線にしない。本人の見本の写真 2026-11-01）
CHUDAN = {**FEET, **BODY, **ARM, "hyaw": 4.0, "cpitch": 2.0, "gy": -2.0, "gr": 29.0, "gh": 75.0, "ty": 2.0, "tp": 27.0, "tr": 0.0}
# 真っ向の振りかぶり。手を顔の前へ上げ、胸を反らして重心を後ろへ
JODAN = P(CHUDAN, gy=-7.0, gr=36.0, gh=116.0, gx=-2.0, tp=98.0, relb=60.0, lelb=50.0, hy=1.0, hz=-5.0, cpitch=-10.0, hdpitch=-6.0)
# 打った所。腕を伸ばし、前足へ体を預ける
UCHI = P(CHUDAN, gr=52.0, gh=94.0, tp=12.0, hy=-14.0, hz=12.0, hpitch=8.0, cpitch=16.0, gx=-2.0)
# 八相。右肩の上で刀を立てて後ろへ倒す。腰と胸を右へ捻り切る
HASSO = P(CHUDAN, gy=-44.0, gr=28.0, gh=115.0, gx=0.0, ty=30.0, tp=116.0, relb=76.0, lelb=18.0, hyaw=-26.0, cyaw=-42.0, croll=-6.0, cpitch=-6.0, hy=-6.0, hz=-5.0, hdyaw=14.0)
# 左の八相。左肩の上へ担ぐ
HASSO_L = P(CHUDAN, gy=38.0, gr=28.0, gh=112.0, gx=0.0, ty=-26.0, tp=112.0, relb=24.0, lelb=60.0, hyaw=24.0, cyaw=38.0, croll=6.0, cpitch=-6.0, hy=-6.0, hz=-5.0, hdyaw=-12.0)
# 右袈裟。前を通る所と、左下へ斬り抜けた所
KESA_MID = P(CHUDAN, gy=-2.0, gr=52.0, gh=96.0, ty=14.0, tp=28.0, tr=42.0, hyaw=-2.0, cyaw=6.0, hy=-15.0, hz=12.0, hpitch=8.0, cpitch=16.0)
KESA_END = P(CHUDAN, gy=50.0, gr=44.0, gh=66.0, ty=92.0, tp=-28.0, tr=60.0, hyaw=30.0, cyaw=48.0, croll=-8.0, hy=-22.0, hz=10.0, hpitch=10.0, cpitch=20.0, hdyaw=12.0, relb=15.0, lelb=30.0)
KESA_HOLD = P(KESA_END, gh=70.0, tp=-20.0, ty=84.0, hy=-16.0, hz=6.0, cpitch=14.0)
# 左袈裟。右袈裟の左右を返したもの
GYAKU_MID = P(CHUDAN, gy=0.0, gr=52.0, gh=96.0, ty=-14.0, tp=28.0, tr=-42.0, hyaw=2.0, cyaw=-6.0, hy=-15.0, hz=12.0, hpitch=8.0, cpitch=16.0)
GYAKU_END = P(CHUDAN, gy=-52.0, gr=44.0, gh=66.0, ty=-92.0, tp=-28.0, tr=-60.0, hyaw=-30.0, cyaw=-48.0, croll=8.0, hy=-22.0, hz=10.0, hpitch=10.0, cpitch=20.0, hdyaw=-12.0, relb=30.0, lelb=15.0)
# 胴。切っ先を左の後ろへ倒し、右へ水平に払う
DO_LEFT = P(CHUDAN, gy=52.0, gr=34.0, gh=86.0, ty=118.0, tp=6.0, tr=-84.0, hyaw=32.0, cyaw=50.0, croll=6.0, hy=-12.0, hz=-3.0, relb=15.0, lelb=38.0, hdyaw=14.0)
DO_MID = P(CHUDAN, gy=0.0, gr=52.0, gh=90.0, ty=-5.0, tp=4.0, tr=-90.0, cyaw=-4.0, hy=-16.0, hz=10.0, hpitch=8.0, cpitch=12.0)
DO_RIGHT = P(CHUDAN, gy=-56.0, gr=44.0, gh=92.0, ty=-118.0, tp=12.0, tr=-90.0, hyaw=-32.0, cyaw=-50.0, croll=-6.0, hy=-16.0, hz=6.0, hpitch=6.0, cpitch=8.0, hdyaw=-14.0, relb=44.0, lelb=12.0)
DO_HOLD = P(DO_RIGHT, gr=36.0, ty=-100.0, tp=6.0, tr=-76.0, hy=-11.0, hz=2.0)
# 突き。脇へ大きく引いて、体ごと飛び込む
TSUKI_DRAW = P(CHUDAN, gy=-40.0, gr=10.0, gh=84.0, ty=-4.0, tp=7.0, hyaw=-22.0, cyaw=-30.0, hy=-14.0, hz=-10.0, cpitch=-8.0, relb=56.0, lelb=30.0)
TSUKI = P(CHUDAN, gy=-1.0, gr=62.0, gh=96.0, ty=0.0, tp=4.0, hyaw=10.0, cyaw=14.0, hy=-19.0, hz=18.0, hpitch=12.0, cpitch=22.0, relb=20.0, lelb=20.0)
# 下段。切っ先を床へ下げ、刃を上へ向ける（斬り上げの始め）
GEDAN = P(CHUDAN, gy=-14.0, gr=36.0, gh=56.0, ty=-12.0, tp=-48.0, tr=178.0, hy=-24.0, hz=2.0, hpitch=10.0, cpitch=20.0, relb=18.0, lelb=18.0, hdpitch=-8.0)
# 脇構え。切っ先を右の後ろへ、腰を落として捻る
WAKI = P(CHUDAN, gy=-78.0, gr=26.0, gh=78.0, ty=-152.0, tp=-6.0, tr=90.0, hyaw=-40.0, cyaw=-54.0, croll=-6.0, hy=-20.0, hz=-8.0, hpitch=6.0, hdyaw=-8.0, relb=40.0, lelb=15.0)


def attack(stance):
    s = stance

    def spun(deg, base=CHUDAN, **over):
        return P(base, **s.turned(deg, base), spin=deg, **over)

    return [
        # 1段目 正面打ち。胸を反らして振りかぶり、前足で踏み込んで真っ向を打つ
        Clip(
            "A1", 0.50,
            [
                K(0.00, CHUDAN),
                K(0.11, JODAN, rfu=11.0, rfw=20.0, lfw=6.0, lfp=34.0),
                K(0.20, UCHI, rfw=52.0, lfw=24.0, lfp=40.0),
                K(0.27, UCHI, tp=-14.0, gh=84.0, hy=-18.0, hz=14.0, cpitch=20.0, rfw=52.0, lfw=36.0, lfp=38.0),
                K(0.38, UCHI, tp=2.0, gh=90.0, hy=-10.0, hz=6.0, cpitch=8.0, rfw=52.0, lfw=51.0),
                K(0.50, CHUDAN, rfw=52.0, lfw=51.0),
            ],
            hits=[0.20], adv=(0.0, 0.28, 1.5 * STUD), lag=LAG, label="1 正面打ち",
        ),
        # 2段目 袈裟斬り。右肩の上へ捻り上げ、左下へ斬り抜ける
        Clip(
            "A2", 0.48,
            [
                K(0.00, CHUDAN),
                K(0.09, HASSO, rfu=8.0, rfw=18.0, lfw=6.0, lfp=32.0),
                K(0.18, KESA_MID, rfw=52.0, lfw=22.0, lfp=38.0),
                K(0.26, KESA_END, rfw=52.0, lfw=40.0, lfp=36.0),
                K(0.48, KESA_HOLD, rfw=52.0, lfw=51.0),
            ],
            hits=[0.18], adv=(0.0, 0.26, 1.5 * STUD), lag=LAG, label="2 袈裟斬り",
        ),
        # 3段目 胴。左の後ろへ引いた刀を、踏み出して右へ水平に払う
        Clip(
            "A3", 0.50,
            [
                K(0.00, KESA_HOLD),
                K(0.09, DO_LEFT, rfu=5.0, rfw=10.0, lfw=4.0),
                K(0.18, DO_MID, rfx=-6.0, rfw=34.0, lfw=14.0, lfp=34.0),
                K(0.27, DO_RIGHT, rfx=-8.0, rfw=35.0, lfw=26.0, lfp=30.0),
                K(0.50, DO_HOLD, rfx=-6.0, rfw=35.0, lfw=34.0),
            ],
            hits=[0.18], adv=(0.0, 0.28, 1.0 * STUD), lag=LAG, label="3 胴",
        ),
        # 4段目 諸手突き。脇へ引いて沈み、体ごと飛び込む
        Clip(
            "A4", 0.54,
            [
                K(0.00, DO_HOLD, rfx=-6.0),
                K(0.14, TSUKI_DRAW, rfu=8.0, rfw=18.0, lfw=10.0, lfp=30.0),
                K(0.22, TSUKI, rfw=88.0, lfw=66.0, lfp=42.0),
                K(0.30, TSUKI, gr=64.0, rfw=103.0, lfw=90.0, lfp=40.0),
                K(0.42, CHUDAN, gr=38.0, gh=84.0, tp=18.0, hy=-9.0, hz=4.0, cpitch=6.0, rfw=103.0, lfw=102.0),
                K(0.54, CHUDAN, rfw=103.0, lfw=102.0),
            ],
            hits=[0.22], adv=(0.0, 0.30, 3.0 * STUD), lag=LAG, label="4 諸手突き",
        ),
        # 5段目 回転斬り。右へ引いて片手を離し、跳ねながら一周する
        Clip(
            "A5", 0.56,
            [
                K(0.00, CHUDAN),
                K(0.08, spun(-40.0, gy=-50.0, gr=38.0, gh=86.0, ty=-100.0, tp=5.0, tr=88.0, hy=-17.0, cpitch=8.0, rfw=2.0, lfw=2.0)),
                K(0.18, spun(70.0, **HIRAKI, gy=8.0, gr=58.0, gh=94.0, ty=-50.0, tp=8.0, tr=90.0, hy=-8.0, cpitch=6.0, relb=45.0, rfw=14.0, lfw=14.0)),
                K(0.27, spun(200.0, **HIRAKI, gy=8.0, gr=58.0, gh=98.0, ty=-52.0, tp=10.0, tr=90.0, hy=7.0, cpitch=2.0, relb=45.0, rfu=10.0, lfu=8.0, rfw=24.0, lfw=24.0)),
                K(0.36, spun(320.0, **HIRAKI, gy=8.0, gr=56.0, gh=92.0, ty=-50.0, tp=6.0, tr=90.0, hy=-8.0, cpitch=6.0, relb=45.0, rfw=30.0, lfw=30.0)),
                K(0.45, spun(362.0, gy=-10.0, gr=40.0, gh=82.0, ty=-12.0, tp=12.0, tr=24.0, hy=-15.0, hz=4.0, cpitch=10.0, rfw=34.0, lfw=34.0)),
                K(0.56, spun(360.0, rfw=34.0, lfw=34.0)),
            ],
            hits=[0.18], adv=(0.0, 0.32, 1.0 * STUD), lag=LAG, label="5 回転斬り",
        ),
        # 6段目 唐竹割り。沈んで跳ね上がり、床まで斬り下ろす
        Clip(
            "A6", 0.94,
            [
                K(0.00, CHUDAN),
                K(0.13, CHUDAN, gy=-10.0, gr=34.0, gh=94.0, tp=48.0, relb=45.0, lelb=38.0, hy=-18.0, hz=-4.0, cpitch=6.0, rfw=4.0),
                K(0.27, JODAN, gy=-15.0, gr=30.0, gh=118.0, ty=10.0, tp=120.0, cyaw=-12.0, cpitch=-14.0, hy=10.0, hz=-4.0, rfu=18.0, lfu=14.0, rfw=30.0, lfw=18.0, lfp=16.0, hdpitch=-6.0),
                K(0.34, UCHI, gy=-2.0, gr=52.0, gh=88.0, tp=4.0, hy=-22.0, hz=12.0, cpitch=28.0, rfw=69.0, lfw=42.0, lfp=40.0),
                K(0.40, UCHI, gy=-1.0, gr=52.0, gh=62.0, tp=-24.0, hy=-28.0, hz=14.0, cpitch=36.0, rfw=69.0, lfw=50.0, lfp=40.0, hdpitch=-12.0),
                K(0.72, UCHI, gy=-1.0, gr=52.0, gh=63.0, tp=-22.0, hy=-27.0, hz=13.0, cpitch=34.0, rfw=69.0, lfw=62.0, lfp=32.0, hdpitch=-12.0),
                K(0.94, CHUDAN, gr=36.0, gh=72.0, tp=6.0, hy=-11.0, hz=3.0, cpitch=8.0, rfw=69.0, lfw=68.0),
            ],
            hits=[0.34], adv=(0.0, 0.44, 2.0 * STUD), lag=LAG, label="6 唐竹割り",
        ),
    ]


def charge(stance):
    s = stance

    def spun(deg, base=CHUDAN, **over):
        return P(base, **s.turned(deg, base), spin=deg, **over)

    return [
        # C1 脇構えに沈んで溜め、飛び込みながら一文字に斬り、片手で振り抜く
        Clip(
            "C1", 0.93,
            [
                K(0.00, CHUDAN),
                K(0.20, WAKI, rfw=57.0, lfw=54.0),
                K(0.30, WAKI, gh=76.0, hy=-23.0, rfu=8.0, rfw=92.0, lfw=78.0, lfp=36.0),
                K(0.38, CHUDAN, gy=-6.0, gr=56.0, gh=92.0, ty=-8.0, tp=6.0, tr=90.0, hyaw=4.0, cyaw=10.0, hy=-20.0, hz=16.0, hpitch=10.0, cpitch=18.0, rfw=124.0, lfw=94.0, lfp=40.0),
                K(0.46, CHUDAN, **HIRAKI, gy=70.0, gr=58.0, gh=100.0, ty=100.0, tp=18.0, tr=90.0, hyaw=34.0, cyaw=50.0, hy=-18.0, hz=14.0, hpitch=8.0, cpitch=10.0, relb=40.0, rfw=137.0, lfw=118.0, lfp=36.0, hdyaw=8.0),
                K(0.70, CHUDAN, **HIRAKI, gy=68.0, gr=56.0, gh=96.0, ty=96.0, tp=10.0, tr=88.0, hyaw=32.0, cyaw=46.0, hy=-16.0, hz=10.0, hpitch=6.0, cpitch=8.0, relb=40.0, rfw=137.0, lfw=130.0, lfp=30.0, hdyaw=8.0),
                K(0.93, CHUDAN, **HIRAKI, gy=56.0, gr=48.0, gh=88.0, ty=78.0, tp=0.0, tr=70.0, hyaw=24.0, cyaw=34.0, hy=-10.0, hz=2.0, relb=35.0, rfw=137.0, lfw=136.0, hdyaw=6.0),
            ],
            hits=[0.38], adv=(0.0, 0.48, 4.0 * STUD), lag=LAG, label="C1 一文字",
        ),
        # C2 下段に沈み、斬り上げながら跳ぶ
        Clip(
            "C2", 0.88,
            [
                K(0.00, CHUDAN),
                K(0.17, GEDAN, rfw=6.0, lfw=3.0),
                K(0.28, CHUDAN, gy=-2.0, gr=52.0, gh=98.0, ty=0.0, tp=26.0, tr=180.0, hy=-4.0, hz=6.0, cpitch=4.0, rfw=22.0, lfw=14.0, rfp=8.0, lfp=30.0),
                K(0.38, JODAN, gr=33.0, gh=118.0, tp=92.0, tr=180.0, hy=16.0, hz=4.0, cpitch=-16.0, rfw=30.0, lfw=24.0, rfu=20.0, lfu=24.0, lfp=10.0, hdpitch=-20.0),
                K(0.50, JODAN, gr=33.0, gh=118.0, tp=106.0, tr=170.0, hy=14.0, hz=2.0, cpitch=-14.0, rfw=34.0, lfw=30.0, rfu=18.0, lfu=22.0, lfp=10.0, hdpitch=-16.0),
                K(0.66, JODAN, gr=36.0, gh=110.0, tp=88.0, tr=150.0, hy=-10.0, cpitch=2.0, rfw=34.0, lfw=34.0, hdpitch=-8.0),
                K(0.88, JODAN, gr=38.0, gh=104.0, tp=70.0, tr=120.0, hy=-6.0, cpitch=0.0, rfw=34.0, lfw=34.0, hdpitch=-4.0),
            ],
            hits=[0.28], adv=(0.0, 0.38, 1.0 * STUD), lag=LAG, label="C2 斬り上げ",
        ),
        # C3 斬り上げてから、右袈裟、左袈裟、面と踏み込みながら打つ
        Clip(
            "C3", 1.30,
            [
                K(0.00, KESA_HOLD),
                K(0.13, GEDAN, gy=-22.0, ty=-26.0, tp=-36.0, tr=170.0, gh=64.0, rfw=2.0),
                K(0.24, CHUDAN, gy=-3.0, gr=50.0, gh=102.0, tp=40.0, tr=170.0, hy=-5.0, hz=4.0, rfw=8.0, lfw=4.0, lfp=30.0),
                K(0.31, HASSO, tr=60.0, rfu=8.0, rfw=14.0, lfw=8.0, lfp=32.0),
                K(0.38, HASSO, tp=122.0, hyaw=-30.0, cyaw=-46.0, hy=-9.0, rfu=6.0, rfw=22.0, lfw=12.0, lfp=34.0),
                K(0.44, KESA_MID, rfw=36.0, lfw=20.0, lfp=38.0),
                K(0.51, KESA_END, rfw=36.0, lfw=28.0, lfp=36.0),
                K(0.60, HASSO_L, rfw=36.0, lfw=34.0, lfu=9.0, lfp=10.0),
                K(0.66, GYAKU_MID, rfw=44.0, lfw=48.0, lfp=30.0),
                K(0.73, GYAKU_END, rfw=48.0, lfw=50.0, lfp=30.0),
                K(0.82, JODAN, tp=104.0, gh=118.0, hy=3.0, hz=-6.0, cpitch=-12.0, rfu=12.0, rfw=56.0, lfw=50.0, lfp=36.0),
                K(0.88, UCHI, gr=54.0, hy=-19.0, hz=14.0, cpitch=22.0, rfw=69.0, lfw=54.0, lfp=40.0),
                K(0.96, UCHI, gr=54.0, tp=-22.0, gh=74.0, hy=-25.0, hz=15.0, cpitch=28.0, rfw=69.0, lfw=60.0, lfp=38.0, hdpitch=-8.0),
                K(1.10, UCHI, gr=54.0, tp=-20.0, gh=76.0, hy=-23.0, hz=13.0, cpitch=26.0, rfw=69.0, lfw=66.0, lfp=32.0, hdpitch=-8.0),
                K(1.30, CHUDAN, gr=34.0, gh=74.0, tp=16.0, hy=-9.0, hz=3.0, cpitch=6.0, rfw=69.0, lfw=68.0),
            ],
            hits=[0.24, 0.44, 0.66, 0.88], adv=(0.0, 0.90, 2.0 * STUD), lag=LAG, label="C3 右袈裟・左袈裟・面",
        ),
        # C4 深く沈んで捻り、片手を離して低く一周する
        Clip(
            "C4", 0.94,
            [
                K(0.00, DO_HOLD, rfx=-6.0),
                K(0.23, spun(-90.0, gy=-40.0, gr=44.0, gh=70.0, ty=-112.0, tp=-8.0, tr=90.0, hy=-25.0, hpitch=8.0, cpitch=12.0, croll=-6.0)),
                K(0.32, spun(30.0, **HIRAKI, gy=10.0, gr=60.0, gh=84.0, ty=-50.0, tp=4.0, tr=90.0, hy=-22.0, hpitch=8.0, cpitch=10.0, relb=45.0)),
                K(0.42, spun(200.0, **HIRAKI, gy=10.0, gr=60.0, gh=88.0, ty=-52.0, tp=8.0, tr=90.0, hy=-16.0, hpitch=6.0, cpitch=6.0, relb=45.0, rfu=6.0)),
                K(0.54, spun(360.0, **HIRAKI, gy=10.0, gr=60.0, gh=82.0, ty=-50.0, tp=2.0, tr=90.0, hy=-23.0, hpitch=8.0, cpitch=10.0, relb=45.0)),
                K(0.66, spun(392.0, **HIRAKI, gy=24.0, gr=58.0, gh=76.0, ty=-30.0, tp=-6.0, tr=86.0, hy=-26.0, hpitch=10.0, cpitch=14.0, relb=45.0)),
                K(0.94, spun(360.0, gy=-12.0, gr=34.0, gh=74.0, ty=-14.0, tp=16.0, tr=20.0, hy=-11.0, cpitch=4.0)),
            ],
            hits=[0.32], lag=LAG, label="C4 大回転",
        ),
        # C5 左手を離し、片手で右へ左へ大きく斬り交わしてから、両手に戻して横へ払う
        Clip(
            "C5", 1.40,
            [
                K(0.00, CHUDAN),
                K(0.12, CHUDAN, **HIRAKI, gy=-72.0, gr=36.0, gh=116.0, ty=-22.0, tp=95.0, tr=40.0, hyaw=-24.0, cyaw=-38.0, croll=-6.0, hy=-8.0, hz=-4.0, relb=70.0, rfu=7.0, rfw=10.0),
                # 1 右上から左下へ
                K(0.20, CHUDAN, **HIRAKI, gy=12.0, gr=58.0, gh=98.0, ty=-10.0, tp=26.0, tr=44.0, hyaw=2.0, cyaw=10.0, hy=-15.0, hz=10.0, cpitch=14.0, relb=40.0, rfw=26.0, lfw=6.0),
                K(0.265, CHUDAN, **HIRAKI, gy=68.0, gr=46.0, gh=78.0, ty=62.0, tp=-20.0, tr=70.0, hyaw=26.0, cyaw=44.0, croll=-6.0, hy=-20.0, hz=8.0, cpitch=16.0, relb=30.0, rfw=26.0, lfu=8.0, lfw=14.0, lfp=8.0),
                # 2 左下から右上へ返す
                K(0.33, CHUDAN, **HIRAKI, gy=-6.0, gr=58.0, gh=98.0, ty=10.0, tp=22.0, tr=150.0, hyaw=4.0, cyaw=4.0, hy=-13.0, hz=8.0, cpitch=8.0, relb=40.0, rfw=26.0, lfw=36.0, lfp=16.0),
                K(0.395, CHUDAN, **HIRAKI, gy=-76.0, gr=40.0, gh=116.0, ty=-46.0, tp=66.0, tr=120.0, hyaw=-28.0, cyaw=-46.0, croll=-6.0, hy=-6.0, hz=4.0, cpitch=-4.0, relb=70.0, rfu=8.0, rfw=30.0, lfw=36.0, lfp=16.0),
                # 3 右から左へ水平に
                K(0.46, CHUDAN, **HIRAKI, gy=26.0, gr=60.0, gh=90.0, ty=-6.0, tp=6.0, tr=90.0, hyaw=2.0, cyaw=10.0, hy=-17.0, hz=12.0, cpitch=14.0, relb=40.0, rfw=54.0, lfw=36.0, lfp=30.0),
                K(0.525, CHUDAN, **HIRAKI, gy=82.0, gr=48.0, gh=90.0, ty=74.0, tp=8.0, tr=90.0, hyaw=34.0, cyaw=54.0, croll=-6.0, hy=-16.0, hz=8.0, cpitch=8.0, relb=30.0, rfw=54.0, lfu=8.0, lfw=44.0, lfp=10.0),
                # 4 左から右へ水平に
                K(0.59, CHUDAN, **HIRAKI, gy=-26.0, gr=60.0, gh=96.0, ty=6.0, tp=10.0, tr=-90.0, hyaw=-2.0, cyaw=-6.0, hy=-15.0, hz=10.0, cpitch=10.0, relb=50.0, rfw=54.0, lfw=62.0, lfp=16.0),
                K(0.655, CHUDAN, **HIRAKI, gy=-84.0, gr=44.0, gh=114.0, ty=-68.0, tp=34.0, tr=-60.0, hyaw=-34.0, cyaw=-54.0, croll=-6.0, hy=-5.0, hz=4.0, cpitch=-2.0, relb=72.0, rfu=8.0, rfw=56.0, lfw=62.0, lfp=16.0),
                # 5 跳ねて右上から左下へ
                K(0.72, CHUDAN, **HIRAKI, gy=12.0, gr=60.0, gh=98.0, ty=-8.0, tp=22.0, tr=44.0, hyaw=2.0, cyaw=10.0, hy=-14.0, hz=12.0, cpitch=16.0, relb=40.0, rfw=74.0, lfw=62.0, lfp=30.0),
                K(0.79, CHUDAN, **HIRAKI, gy=62.0, gr=48.0, gh=72.0, ty=64.0, tp=-24.0, tr=66.0, hyaw=28.0, cyaw=46.0, croll=-8.0, hy=-24.0, hz=10.0, cpitch=20.0, relb=30.0, rfw=74.0, lfw=62.0, lfp=30.0),
                # 両手に戻して左の後ろへ引き、右へ大きく払う
                K(0.88, DO_LEFT, gr=38.0, rfw=74.0, lfw=64.0),
                K(0.95, DO_MID, gr=56.0, hy=-20.0, hz=14.0, cpitch=14.0, rfw=70.0, lfw=64.0),
                K(1.03, DO_RIGHT, gr=48.0, hy=-20.0, hz=10.0, rfw=70.0, lfw=66.0),
                K(1.40, DO_HOLD, rfw=70.0, lfw=68.0),
            ],
            hits=[0.20, 0.33, 0.46, 0.59, 0.72, 0.95], adv=(0.0, 1.0, 2.0 * STUD), lag=LAG, label="C5 乱れ斬り",
        ),
        # C6 大きく反って溜め、踏み込んで床まで斬り下ろす
        Clip(
            "C6", 1.32,
            [
                K(0.00, CHUDAN),
                K(0.20, JODAN, gy=-15.0, gr=28.0, gh=117.0, ty=12.0, tp=122.0, cyaw=-14.0, cpitch=-14.0, hy=-8.0, hz=-8.0, rfz=14.0, lfz=-16.0, lfp=26.0, rfw=28.0, lfw=28.0, hdpitch=-6.0),
                K(0.44, JODAN, gy=-16.0, gr=27.0, gh=118.0, ty=14.0, tp=132.0, cyaw=-18.0, cpitch=-18.0, hy=-13.0, hz=-11.0, rfz=14.0, lfz=-16.0, lfp=30.0, rfu=8.0, rfw=66.0, lfw=60.0, hdpitch=-6.0),
                K(0.52, UCHI, gy=-2.0, gr=54.0, gh=88.0, tp=2.0, hy=-25.0, hz=14.0, cpitch=28.0, rfz=14.0, lfz=-16.0, rfw=90.0, lfw=66.0, lfp=40.0),
                K(0.62, UCHI, gy=-1.0, gr=54.0, gh=56.0, tp=-30.0, hy=-33.0, hz=16.0, cpitch=40.0, rfz=14.0, lfz=-16.0, rfw=102.0, lfw=76.0, lfp=40.0, hdpitch=-14.0),
                K(1.00, UCHI, gy=-1.0, gr=54.0, gh=57.0, tp=-28.0, hy=-32.0, hz=15.0, cpitch=38.0, rfz=14.0, lfz=-16.0, rfw=102.0, lfw=94.0, lfp=32.0, hdpitch=-14.0),
                K(1.32, CHUDAN, gr=36.0, gh=70.0, tp=4.0, hy=-12.0, hz=3.0, cpitch=9.0, rfw=102.0, lfw=102.0),
            ],
            hits=[0.52, 0.62], adv=(0.0, 0.72, 3.0 * STUD), lag=LAG, label="C6 大上段",
        ),
    ]


def hashiri_channels(phase):
    """走りの1周の位相 phase（0〜1）の値。右足が前に着く所が 0、左足が前に着く所が 0.5。低い姿勢で、右手の刀は後ろへ流す"""

    def foot(pre, ph, side):
        # 前に着いてから後ろへ蹴り出すまでが接地、そこから振り戻す
        if ph < 0.5:
            k = ph / 0.5
            z = 26.0 - 50.0 * k
            up = 0.0
            heel = 44.0 * max(0.0, (k - 0.55) / 0.45) ** 1.5
        else:
            k = (ph - 0.5) / 0.5
            ease = k * k * (3.0 - 2.0 * k)
            z = -24.0 + 50.0 * ease
            up = 22.0 * math.sin(math.pi * k) ** 0.8
            heel = 44.0 * (1.0 - k) ** 1.2 - 16.0 * k ** 3
        return {pre + "x": side * 4.0, pre + "z": z, pre + "u": up, pre + "p": heel, pre + "y": 0.0, pre + "w": 0.0}

    c2, s2 = math.cos(2.0 * math.pi * phase), math.sin(2.0 * math.pi * phase)
    c4 = math.cos(4.0 * math.pi * phase)
    values = dict(
        spin=0.0, hx=0.0, hy=-19.0 + 3.0 * c4, hz=9.0, hyaw=10.0 * c2 - 4.0, hpitch=24.0, hroll=-3.0 * s2,
        cyaw=-13.0 * c2 - 6.0, cpitch=24.0 - 2.0 * c4, croll=2.0 * s2,
        hdyaw=2.0, hdpitch=6.0, hdroll=0.0,
        gx=0.0, gy=-122.0 + 4.0 * c2, gr=31.0, gh=60.0 + 2.0 * c4, ty=-156.0 + 4.0 * c2, tp=12.0 + 4.0 * s2, tr=0.0,
        lgap=17.0, relb=18.0, lelb=38.0, lw=0.0, lhx=16.0, lhy=-21.0 - 3.0 * c2, lhz=7.0 + 17.0 * c2,
    )
    values.update(foot("rf", phase, 1.0))
    values.update(foot("lf", (phase + 0.5) % 1.0, -1.0))
    return values


def hashiri_keys(period):
    """1周ぶんのキー。つなぎ目でも速さがつながるよう、前後へ少しはみ出して置く"""
    keys = []
    steps = int(round(period * 30))
    for i in range(-2, steps + 3):
        keys.append(K(i / 30.0, hashiri_channels((i / steps) % 1.0)))
    return keys


def others(stance):
    kuchu = hashiri_channels(0.25)
    kuchu.update(hpitch=8.0, hz=0.0, hy=0.0, hyaw=-4.0, cyaw=-8.0, cpitch=12.0, gh=74.0, tp=12.0, lhz=-10.0, lhy=-14.0)
    guard = P(CHUDAN, gy=-6.0, gr=34.0, gh=108.0, ty=-68.0, tp=18.0, tr=90.0, hy=-9.0, hz=-2.0, cyaw=-6.0, relb=50.0, lelb=40.0)
    return [
        # ジャンプ攻撃。空中で反って振りかぶり、着地で床まで打つ
        Clip(
            "J", 0.64,
            [
                K(0.00, JODAN, tp=104.0, hy=6.0, cpitch=-14.0, rfu=16.0, lfu=20.0, rfz=14.0, lfz=-6.0, lfp=10.0),
                K(0.12, JODAN, tp=112.0, gh=118.0, hy=4.0, cpitch=-16.0, rfu=10.0, lfu=14.0, rfz=14.0, lfz=-8.0, lfp=10.0),
                K(0.20, UCHI, gr=48.0, gh=88.0, tp=4.0, hy=-24.0, hz=6.0, cpitch=24.0, rfz=14.0, lfz=-14.0, lfp=30.0),
                K(0.28, UCHI, gr=48.0, gh=64.0, tp=-24.0, hy=-30.0, hz=8.0, cpitch=34.0, rfz=14.0, lfz=-14.0, lfp=30.0, hdpitch=-12.0),
                K(0.64, CHUDAN, gr=36.0, gh=72.0, tp=6.0, hy=-12.0, hz=2.0, cpitch=8.0),
            ],
            hits=[0.20], lag=LAG, label="ジャンプ攻撃",
        ),
        # ガード。刀を顔の前で横にして、刃を前へ向けて受ける
        Clip("Guard", 1.2, [K(0.00, guard), K(0.60, P(guard, hy=-10.0, gh=107.0, tp=17.0)), K(1.20, guard)], label="ガード"),
        # ガードの被弾。受けて押し下がる
        Clip(
            "GuardHit", 0.60,
            [
                K(0.00, guard),
                K(0.08, P(guard, gy=-8.0, gr=25.0, gh=113.0, ty=-62.0, tp=26.0, hy=-12.0, hz=-8.0, cpitch=-10.0, cyaw=-10.0, relb=55.0, lelb=45.0, lfp=10.0)),
                K(0.60, guard),
            ],
            label="ガードの被弾",
        ),
        # 構え。Kamae は止まっている間（足まで）、KamaeHashiri は走る間（足まで。腰を落として刀を後ろへ流す）、
        # KamaeKuchu は空中（腕と胴だけ。testplay_text の upper_only）
        Clip("Kamae", 2.0, [K(0.0, CHUDAN), K(1.0, P(CHUDAN, hy=-7.0, gh=74.5, tp=26.0)), K(2.0, CHUDAN)], label="青眼の構え"),
        Clip("KamaeHashiri", 0.4, hashiri_keys(0.4), label="走り"),
        Clip("KamaeKuchu", 1.0, [K(0.0, kuchu), K(0.5, P(kuchu, tp=16.0, lhz=-14.0)), K(1.0, kuchu)], label="空中"),
    ]


def main():
    rig = Rig(RIG)
    weapon = Weapon(REPO, "Oodenta", 60, 0.2)
    stance = Stance(rig)
    clips = attack(stance) + charge(stance) + others(stance)
    result = build_all(rig, weapon, clips, OUT)
    for name, clip in result["clips"].items():
        print(name, clip["length"], clip["hits"], clip["check"])


if __name__ == "__main__":
    main()
