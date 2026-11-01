"""石舟斎の刀セットのモーション（#141。剣道を土台にした両手持ち）

時刻は Config.luau の Katana のタイムラインと同じ（打つコマが Startup）。頭が大きく腕が短いので、頭の真上へは手が届かない。
真っ向の振りかぶりは顔の前まで、大きな振りかぶりは右肩の上の八相を通す。
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from rig import STUD, Rig, default_cache_dir
from solve import K, Clip, Weapon, build_all
from stance import P, Stance

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
RIG = os.path.expanduser("~/musou-work/characters/sekishusai/rig.rigged_character_glb.glb")
OUT = os.path.join(default_cache_dir(), "sekishusai.json")

# 足。右足を前、左足を後ろで踵を浮かせる
FEET = dict(rfx=2.0, rfz=10.0, rfu=0.0, rfp=0.0, rfy=0.0, lfx=-2.0, lfz=-10.0, lfu=0.0, lfp=22.0, lfy=0.0, rfw=0.0, lfw=0.0)
BODY = dict(hx=0.0, hy=-5.0, hz=0.0, hyaw=0.0, hpitch=2.0, hroll=0.0, cyaw=0.0, cpitch=0.0, croll=0.0, hdyaw=0.0, hdpitch=0.0, hdroll=0.0, spin=0.0)
ARM = dict(relb=25.0, lelb=25.0, lgap=20.0, gx=-3.0)

# 中段の構え。腰は相手へ正対し、左手は臍の前、切っ先は相手の喉
CHUDAN = {**FEET, **BODY, **ARM, "gy": 0.0, "gr": 44.0, "gh": 88.0, "ty": 0.0, "tp": 14.0, "tr": 0.0}
# 真っ向の振りかぶり。手を顔の前へ上げ、刀を立てる
JODAN = P(CHUDAN, gy=-7.0, gr=36.0, gh=113.0, gx=-2.0, tp=86.0, relb=55.0, lelb=48.0, hy=-2.0, cpitch=-6.0, hdpitch=-4.0)
# 打った所。腕を伸ばし、刀はほぼ水平で止める
UCHI = P(CHUDAN, gr=46.0, gh=94.0, tp=12.0, hy=-9.0, hz=6.0, cpitch=8.0, gx=-2.0)
# 八相。右肩の上で刀を立てて後ろへ倒す
HASSO = P(CHUDAN, gy=-34.0, gr=27.0, gh=113.0, gx=0.0, ty=24.0, tp=112.0, relb=72.0, lelb=18.0, hyaw=-10.0, cyaw=-22.0, cpitch=-3.0, hy=-6.0, hdyaw=8.0)
# 袈裟の終わり。左下へ斬り抜ける
KESA_END = P(CHUDAN, gy=28.0, gr=40.0, gh=74.0, ty=55.0, tp=-22.0, tr=52.0, hyaw=14.0, cyaw=28.0, hy=-12.0, cpitch=6.0, hdyaw=8.0, relb=15.0, lelb=25.0)
# 胴の振り出し。切っ先を左の後ろへ倒し、刃を右へ向ける
DO_LEFT = P(CHUDAN, gy=46.0, gr=34.0, gh=86.0, ty=98.0, tp=6.0, tr=-82.0, hyaw=22.0, cyaw=36.0, hy=-9.0, relb=15.0, lelb=38.0, hdyaw=12.0)
DO_MID = P(CHUDAN, gy=0.0, gr=46.0, gh=90.0, ty=-5.0, tp=4.0, tr=-90.0, hyaw=0.0, cyaw=-4.0, hy=-10.0, hz=4.0, cpitch=5.0)
DO_RIGHT = P(CHUDAN, gy=-50.0, gr=38.0, gh=90.0, ty=-98.0, tp=9.0, tr=-90.0, hyaw=-22.0, cyaw=-34.0, hy=-9.0, hdyaw=-12.0, relb=42.0, lelb=12.0)
# 突き
TSUKI_DRAW = P(CHUDAN, gy=-34.0, gr=12.0, gh=84.0, ty=-4.0, tp=7.0, hyaw=-14.0, cyaw=-20.0, hy=-11.0, hz=-8.0, cpitch=-6.0, relb=50.0, lelb=30.0)
TSUKI = P(CHUDAN, gy=-1.0, gr=54.0, gh=96.0, ty=0.0, tp=4.0, hyaw=6.0, hy=-12.0, hz=12.0, cpitch=14.0, relb=20.0, lelb=20.0)
# 下段。切っ先を床へ下げ、刃を上へ向ける（斬り上げの始め）
GEDAN = P(CHUDAN, gy=-14.0, gr=34.0, gh=62.0, ty=-12.0, tp=-48.0, tr=178.0, hy=-18.0, cpitch=14.0, relb=18.0, lelb=18.0)
# 脇構え。切っ先を右の後ろへ
WAKI = P(CHUDAN, gy=-72.0, gr=26.0, gh=80.0, ty=-150.0, tp=-6.0, tr=90.0, hyaw=-28.0, cyaw=-40.0, hy=-14.0, hdyaw=-6.0, relb=40.0, lelb=15.0)


def attack(stance):
    s = stance
    return [
        # 1段目 正面打ち。振りかぶって真っ向を打ち、右足で踏み込む
        Clip(
            "A1", 0.50,
            [
                K(0.00, CHUDAN),
                K(0.10, JODAN, rfu=6.0, rfw=16.0, lfw=8.0, lfp=30.0),
                K(0.20, UCHI, rfw=46.0, lfw=26.0, lfp=32.0),
                K(0.26, UCHI, tp=-8.0, gh=88.0, gr=46.0, hy=-11.0, hz=6.0, rfw=51.0, lfw=40.0, lfp=30.0),
                K(0.36, UCHI, tp=4.0, gh=90.0, hy=-7.0, hz=3.0, rfw=51.0, lfw=51.0),
                K(0.50, CHUDAN, tp=12.0, rfw=51.0, lfw=51.0),
            ],
            hits=[0.20], adv=(0.0, 0.28, 1.5 * STUD), label="1 正面打ち", base={"lgap": 20.0},
        ),
        # 2段目 袈裟斬り。右肩の上へ振りかぶり、左下へ斬り抜ける
        Clip(
            "A2", 0.48,
            [
                K(0.00, CHUDAN),
                K(0.09, HASSO, rfu=5.0, rfw=14.0, lfw=8.0, lfp=28.0),
                K(0.18, CHUDAN, gy=-2.0, gr=44.0, gh=96.0, ty=12.0, tp=30.0, tr=38.0, cyaw=4.0, hy=-9.0, hz=5.0, cpitch=6.0, rfw=42.0, lfw=24.0, lfp=30.0),
                K(0.26, KESA_END, hz=5.0, rfw=51.0, lfw=42.0),
                K(0.48, KESA_END, gh=76.0, tp=-14.0, ty=50.0, hy=-10.0, rfw=51.0, lfw=51.0),
            ],
            hits=[0.18], adv=(0.0, 0.26, 1.5 * STUD), label="2 袈裟斬り",
        ),
        # 3段目 胴。左の後ろへ引いた刀を右へ水平に払う
        Clip(
            "A3", 0.50,
            [
                K(0.00, KESA_END, gh=76.0, tp=-14.0, ty=50.0, hy=-10.0),
                K(0.09, DO_LEFT, rfw=8.0, lfw=4.0),
                K(0.18, DO_MID, rfw=22.0, lfw=14.0),
                K(0.27, DO_RIGHT, rfw=34.0, lfw=28.0),
                K(0.50, DO_RIGHT, gr=34.0, ty=-84.0, tp=3.0, tr=-74.0, rfw=34.0, lfw=34.0),
            ],
            hits=[0.18], adv=(0.0, 0.28, 1.0 * STUD), label="3 胴",
        ),
        # 4段目 諸手突き。脇へ引いてから体ごと飛び込む
        Clip(
            "A4", 0.54,
            [
                K(0.00, DO_RIGHT, gr=34.0, ty=-84.0, tp=3.0, tr=-74.0),
                K(0.13, TSUKI_DRAW, rfw=14.0, lfw=8.0),
                K(0.22, TSUKI, rfw=86.0, lfw=54.0, lfp=34.0),
                K(0.30, TSUKI, gr=56.0, rfw=102.0, lfw=88.0, lfp=30.0),
                K(0.42, CHUDAN, gr=46.0, gh=92.0, tp=10.0, hy=-7.0, hz=3.0, rfw=102.0, lfw=102.0),
                K(0.54, CHUDAN, rfw=102.0, lfw=102.0),
            ],
            hits=[0.22], adv=(0.0, 0.30, 3.0 * STUD), label="4 諸手突き",
        ),
        # 5段目 回転斬り。右へ引いて一周する
        Clip(
            "A5", 0.56,
            [
                K(0.00, CHUDAN),
                K(0.08, CHUDAN, **s.turned(-30.0, CHUDAN), spin=-30.0, gy=-44.0, gr=36.0, gh=88.0, ty=-76.0, tp=4.0, tr=88.0, hy=-11.0, rfw=2.0, lfw=2.0),
                K(0.18, CHUDAN, **s.turned(60.0, CHUDAN), spin=60.0, gy=-40.0, gr=44.0, gh=90.0, ty=-52.0, tp=6.0, tr=90.0, hy=-12.0, rfw=14.0, lfw=14.0),
                K(0.27, CHUDAN, **s.turned(200.0, CHUDAN), spin=200.0, gy=-38.0, gr=44.0, gh=92.0, ty=-52.0, tp=8.0, tr=90.0, hy=-11.0, rfw=24.0, lfw=24.0, rfu=4.0),
                K(0.36, CHUDAN, **s.turned(330.0, CHUDAN), spin=330.0, gy=-24.0, gr=42.0, gh=90.0, ty=-30.0, tp=8.0, tr=70.0, hy=-10.0, rfw=30.0, lfw=30.0),
                K(0.46, CHUDAN, **s.turned(360.0, CHUDAN), spin=360.0, gy=-8.0, gr=42.0, gh=88.0, ty=-8.0, tp=8.0, tr=20.0, hy=-8.0, rfw=34.0, lfw=34.0),
                K(0.56, CHUDAN, **s.turned(360.0, CHUDAN), spin=360.0, rfw=34.0, lfw=34.0),
            ],
            hits=[0.18], adv=(0.0, 0.32, 1.0 * STUD), label="5 回転斬り",
        ),
        # 6段目 唐竹割り。大きく振りかぶって床まで斬り下ろす
        Clip(
            "A6", 0.94,
            [
                K(0.00, CHUDAN),
                K(0.12, CHUDAN, gy=-12.0, gr=34.0, gh=100.0, tp=60.0, relb=45.0, lelb=38.0, hy=-11.0, hz=-3.0, rfw=4.0),
                K(0.27, JODAN, gy=-15.0, gr=30.0, gh=117.0, ty=10.0, tp=118.0, cyaw=-10.0, cpitch=-10.0, hy=-3.0, hz=-4.0, rfu=11.0, rfw=30.0, lfw=14.0, lfp=32.0, hdpitch=-6.0),
                K(0.34, UCHI, gy=-2.0, gr=46.0, gh=86.0, tp=4.0, hy=-16.0, hz=8.0, cpitch=22.0, rfw=60.0, lfw=34.0, lfp=34.0),
                K(0.40, UCHI, gy=-1.0, gr=46.0, gh=64.0, tp=-26.0, hy=-21.0, hz=9.0, cpitch=30.0, rfw=68.0, lfw=48.0, lfp=36.0, hdpitch=-10.0),
                K(0.72, UCHI, gy=-1.0, gr=46.0, gh=65.0, tp=-24.0, hy=-20.0, hz=8.0, cpitch=28.0, rfw=68.0, lfw=62.0, lfp=30.0, hdpitch=-10.0),
                K(0.94, CHUDAN, gr=46.0, gh=78.0, tp=-6.0, hy=-11.0, hz=3.0, cpitch=8.0, rfw=68.0, lfw=68.0),
            ],
            hits=[0.34], adv=(0.0, 0.44, 2.0 * STUD), label="6 唐竹割り",
        ),
    ]


def charge(stance):
    s = stance
    return [
        # C1 脇構えに溜めて、飛び込みながら一文字に斬る
        Clip(
            "C1", 0.93,
            [
                K(0.00, CHUDAN),
                K(0.20, WAKI, rfw=8.0, lfw=4.0),
                K(0.30, WAKI, gh=78.0, hy=-16.0, rfw=30.0, lfw=20.0, lfp=34.0),
                K(0.38, CHUDAN, gy=-6.0, gr=50.0, gh=92.0, ty=-8.0, tp=6.0, tr=90.0, hyaw=4.0, cyaw=10.0, hy=-14.0, hz=10.0, cpitch=12.0, rfw=110.0, lfw=72.0, lfp=34.0),
                K(0.46, CHUDAN, gy=56.0, gr=42.0, gh=94.0, ty=96.0, tp=12.0, tr=90.0, hyaw=26.0, cyaw=36.0, hy=-14.0, hz=8.0, cpitch=8.0, relb=15.0, lelb=38.0, rfw=136.0, lfw=108.0, lfp=30.0, hdyaw=6.0),
                K(0.93, CHUDAN, gy=50.0, gr=38.0, gh=86.0, ty=86.0, tp=0.0, tr=80.0, hyaw=22.0, cyaw=30.0, hy=-10.0, hz=2.0, relb=15.0, lelb=38.0, rfw=136.0, lfw=136.0, hdyaw=6.0),
            ],
            hits=[0.38], adv=(0.0, 0.48, 4.0 * STUD), label="C1 一文字",
        ),
        # C2 下段から斬り上げて打ち上げる
        Clip(
            "C2", 0.88,
            [
                K(0.00, CHUDAN),
                K(0.17, GEDAN, rfw=6.0, lfw=3.0),
                K(0.28, CHUDAN, gy=-2.0, gr=48.0, gh=96.0, ty=0.0, tp=24.0, tr=180.0, hy=-6.0, hz=4.0, rfw=22.0, lfw=14.0, rfp=8.0, lfp=30.0),
                K(0.38, JODAN, gr=33.0, gh=118.0, tp=88.0, tr=180.0, hy=5.0, hz=2.0, cpitch=-8.0, rfw=30.0, lfw=24.0, rfp=16.0, lfp=34.0, hdpitch=-14.0),
                K(0.88, JODAN, gr=35.0, gh=108.0, tp=74.0, tr=150.0, hy=-3.0, rfw=34.0, lfw=34.0, hdpitch=-8.0),
            ],
            hits=[0.28], adv=(0.0, 0.38, 1.0 * STUD), label="C2 斬り上げ",
        ),
        # C3 斬り上げてから連続で面を打つ
        Clip(
            "C3", 1.14,
            [
                K(0.00, KESA_END, gh=76.0, tp=-14.0, ty=50.0, hy=-10.0),
                K(0.13, GEDAN, gy=-20.0, ty=-24.0, tp=-36.0, tr=170.0, gh=68.0),
                K(0.24, CHUDAN, gy=-3.0, gr=46.0, gh=100.0, tp=38.0, tr=178.0, hy=-5.0, rfw=10.0),
                K(0.30, JODAN, gr=38.0, gh=114.0, tp=84.0, tr=70.0, hy=0.0, rfw=12.0),
                K(0.36, UCHI, tp=14.0, rfw=14.0, lfw=10.0),
                K(0.42, JODAN, gr=40.0, gh=108.0, tp=66.0, hy=-4.0, rfw=18.0, lfw=14.0),
                K(0.48, UCHI, tp=12.0, gh=92.0, rfw=22.0, lfw=18.0),
                K(0.54, JODAN, gr=40.0, gh=110.0, tp=72.0, hy=-4.0, rfw=26.0, lfw=22.0),
                K(0.60, UCHI, gr=48.0, tp=6.0, gh=90.0, hy=-13.0, hz=8.0, cpitch=14.0, rfw=30.0, lfw=26.0),
                K(0.70, UCHI, gr=48.0, tp=-18.0, gh=76.0, hy=-15.0, hz=8.0, cpitch=18.0, rfw=34.0, lfw=30.0),
                K(1.14, CHUDAN, gr=46.0, gh=82.0, tp=2.0, hy=-9.0, hz=3.0, cpitch=6.0, rfw=34.0, lfw=34.0),
            ],
            hits=[0.24, 0.36, 0.48, 0.60], adv=(0.0, 0.74, 1.0 * STUD), label="C3 連続面",
        ),
        # C4 深く沈んで捻り、大きく一周する
        Clip(
            "C4", 0.94,
            [
                K(0.00, DO_RIGHT, gr=34.0, ty=-84.0, tp=3.0, tr=-74.0),
                K(0.23, CHUDAN, **s.turned(-80.0, CHUDAN), spin=-80.0, gy=-40.0, gr=42.0, gh=76.0, ty=-90.0, tp=-4.0, tr=90.0, hy=-17.0, cpitch=8.0),
                K(0.32, CHUDAN, **s.turned(30.0, CHUDAN), spin=30.0, gy=-36.0, gr=48.0, gh=84.0, ty=-52.0, tp=6.0, tr=90.0, hy=-16.0, cpitch=6.0),
                K(0.42, CHUDAN, **s.turned(200.0, CHUDAN), spin=200.0, gy=-36.0, gr=48.0, gh=86.0, ty=-52.0, tp=8.0, tr=90.0, hy=-15.0, cpitch=6.0, rfu=4.0),
                K(0.54, CHUDAN, **s.turned(360.0, CHUDAN), spin=360.0, gy=-30.0, gr=46.0, gh=82.0, ty=-46.0, tp=4.0, tr=82.0, hy=-16.0, cpitch=8.0),
                K(0.94, CHUDAN, **s.turned(360.0, CHUDAN), spin=360.0, gy=-16.0, gr=44.0, gh=82.0, ty=-22.0, tp=4.0, tr=30.0, hy=-11.0, cpitch=4.0),
            ],
            hits=[0.32], label="C4 大回転",
        ),
        # C5 右と左から斬り交わす乱れ斬りの後に、横へ大きく払う
        Clip(
            "C5", 1.18,
            [
                K(0.00, CHUDAN),
                K(0.11, HASSO, gy=-24.0, gr=34.0, gh=108.0, ty=-16.0, tp=70.0, tr=30.0, hy=-6.0, rfw=6.0, lfw=3.0),
                K(0.18, CHUDAN, gy=-2.0, gr=46.0, gh=94.0, ty=8.0, tp=20.0, tr=42.0, cyaw=6.0, hy=-9.0, hz=4.0, rfw=9.0, lfw=6.0),
                K(0.23, KESA_END, gy=26.0, gh=78.0, ty=46.0, tp=-16.0, tr=110.0, hz=4.0, rfw=11.0, lfw=8.0),
                K(0.28, CHUDAN, gy=6.0, gr=46.0, gh=92.0, ty=12.0, tp=22.0, tr=150.0, cyaw=6.0, hy=-9.0, hz=4.0, rfw=13.0, lfw=10.0),
                K(0.33, HASSO, gy=20.0, gr=36.0, gh=106.0, ty=16.0, tp=70.0, tr=30.0, hyaw=4.0, cyaw=10.0, hy=-7.0, hdyaw=4.0, rfw=15.0, lfw=12.0, relb=45.0, lelb=45.0),
                K(0.38, CHUDAN, gy=2.0, gr=46.0, gh=94.0, ty=-8.0, tp=20.0, tr=-30.0, cyaw=-6.0, hy=-9.0, hz=4.0, rfw=18.0, lfw=14.0),
                K(0.43, DO_RIGHT, gy=-26.0, gr=42.0, gh=78.0, ty=-46.0, tp=-16.0, tr=-110.0, hyaw=-10.0, cyaw=-22.0, hz=4.0, hy=-12.0, rfw=20.0, lfw=16.0),
                K(0.48, CHUDAN, gy=-6.0, gr=46.0, gh=92.0, ty=-12.0, tp=22.0, tr=-150.0, cyaw=-6.0, hy=-9.0, hz=4.0, rfw=22.0, lfw=18.0),
                K(0.53, HASSO, gy=-24.0, gr=34.0, gh=108.0, ty=-16.0, tp=72.0, tr=-30.0, hy=-6.0, rfw=24.0, lfw=20.0),
                K(0.58, CHUDAN, gy=-2.0, gr=46.0, gh=94.0, ty=8.0, tp=20.0, tr=30.0, cyaw=6.0, hy=-9.0, hz=4.0, rfw=26.0, lfw=22.0),
                K(0.66, DO_LEFT, gr=40.0, rfw=30.0, lfw=26.0),
                K(0.73, DO_MID, gr=50.0, hy=-13.0, hz=8.0, cpitch=8.0, rfw=56.0, lfw=40.0),
                K(0.81, DO_RIGHT, gr=42.0, hy=-13.0, hz=6.0, rfw=68.0, lfw=56.0),
                K(1.18, DO_RIGHT, gr=34.0, ty=-84.0, tp=2.0, tr=-74.0, rfw=68.0, lfw=68.0),
            ],
            hits=[0.18, 0.28, 0.38, 0.48, 0.58, 0.73], adv=(0.0, 0.78, 2.0 * STUD), label="C5 乱れ斬り",
        ),
        # C6 大きく振りかぶって溜め、床まで斬り下ろす
        Clip(
            "C6", 1.32,
            [
                K(0.00, CHUDAN),
                K(0.20, JODAN, gy=-15.0, gr=28.0, gh=117.0, ty=12.0, tp=120.0, cyaw=-12.0, cpitch=-10.0, hy=-8.0, hz=-6.0, rfz=14.0, lfz=-16.0, lfp=26.0, hdpitch=-6.0),
                K(0.44, JODAN, gy=-16.0, gr=27.0, gh=118.0, ty=14.0, tp=128.0, cyaw=-14.0, cpitch=-12.0, hy=-11.0, hz=-7.0, rfz=14.0, lfz=-16.0, lfp=30.0, rfw=32.0, lfw=14.0, hdpitch=-6.0),
                K(0.52, UCHI, gy=-2.0, gr=48.0, gh=88.0, tp=2.0, hy=-18.0, hz=10.0, cpitch=22.0, rfz=14.0, lfz=-16.0, rfw=76.0, lfw=40.0, lfp=36.0),
                K(0.62, UCHI, gy=-1.0, gr=48.0, gh=58.0, tp=-34.0, hy=-24.0, hz=11.0, cpitch=33.0, rfz=14.0, lfz=-16.0, rfw=102.0, lfw=70.0, lfp=38.0, hdpitch=-12.0),
                K(1.00, UCHI, gy=-1.0, gr=48.0, gh=59.0, tp=-32.0, hy=-23.0, hz=10.0, cpitch=31.0, rfz=14.0, lfz=-16.0, rfw=102.0, lfw=94.0, lfp=32.0, hdpitch=-12.0),
                K(1.32, CHUDAN, gr=46.0, gh=76.0, tp=-8.0, hy=-12.0, hz=3.0, cpitch=9.0, rfw=102.0, lfw=102.0),
            ],
            hits=[0.52, 0.62], adv=(0.0, 0.72, 3.0 * STUD), label="C6 大上段",
        ),
    ]


def others(stance):
    return [
        # ジャンプ攻撃。空中で振りかぶって落ち、着地で打つ
        Clip(
            "J", 0.64,
            [
                K(0.00, JODAN, tp=96.0, hy=4.0, rfu=16.0, lfu=20.0, rfz=14.0, lfz=-6.0, lfp=10.0),
                K(0.12, JODAN, tp=100.0, gh=116.0, hy=2.0, rfu=10.0, lfu=14.0, rfz=14.0, lfz=-8.0, lfp=10.0),
                K(0.20, UCHI, gr=44.0, gh=88.0, tp=4.0, hy=-20.0, hz=6.0, cpitch=20.0, rfz=14.0, lfz=-14.0, lfp=30.0),
                K(0.28, UCHI, gr=44.0, gh=66.0, tp=-26.0, hy=-24.0, hz=6.0, cpitch=28.0, rfz=14.0, lfz=-14.0, lfp=30.0, hdpitch=-10.0),
                K(0.64, CHUDAN, gr=44.0, gh=78.0, tp=-6.0, hy=-12.0, hz=2.0, cpitch=8.0),
            ],
            hits=[0.20], label="ジャンプ攻撃",
        ),
        # ガード。刀を顔の前で横にして、刃を前へ向けて受ける
        Clip(
            "Guard", 1.2,
            [
                K(0.00, CHUDAN, gy=-6.0, gr=34.0, gh=108.0, ty=-68.0, tp=18.0, tr=90.0, hy=-9.0, hz=-2.0, cyaw=-6.0, relb=50.0, lelb=40.0),
                K(0.60, CHUDAN, gy=-6.0, gr=34.0, gh=107.0, ty=-68.0, tp=17.0, tr=90.0, hy=-10.0, hz=-2.0, cyaw=-6.0, relb=50.0, lelb=40.0),
                K(1.20, CHUDAN, gy=-6.0, gr=34.0, gh=108.0, ty=-68.0, tp=18.0, tr=90.0, hy=-9.0, hz=-2.0, cyaw=-6.0, relb=50.0, lelb=40.0),
            ],
            label="ガード",
        ),
        # ガードの被弾。受けて押し下がる
        Clip(
            "GuardHit", 0.60,
            [
                K(0.00, CHUDAN, gy=-6.0, gr=34.0, gh=108.0, ty=-68.0, tp=18.0, tr=90.0, hy=-9.0, hz=-2.0, cyaw=-6.0, relb=50.0, lelb=40.0),
                K(0.08, CHUDAN, gy=-8.0, gr=25.0, gh=113.0, ty=-62.0, tp=26.0, tr=90.0, hy=-12.0, hz=-8.0, cpitch=-10.0, cyaw=-10.0, relb=55.0, lelb=45.0, lfp=10.0),
                K(0.60, CHUDAN, gy=-6.0, gr=34.0, gh=108.0, ty=-68.0, tp=18.0, tr=90.0, hy=-9.0, hz=-2.0, cyaw=-6.0, relb=50.0, lelb=40.0),
            ],
            label="ガードの被弾",
        ),
        # 構え。Kamae は止まっている間（足まで）、KamaeUe は走る間（腕だけ。testplay_text の upper_only）
        Clip("Kamae", 2.0, [K(0.0, CHUDAN), K(1.0, P(CHUDAN, hy=-6.0, gh=87.5)), K(2.0, CHUDAN)], label="中段の構え"),
        Clip("KamaeUe", 1.0, [K(0.0, CHUDAN), K(1.0, CHUDAN)], label="走る間の中段"),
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
