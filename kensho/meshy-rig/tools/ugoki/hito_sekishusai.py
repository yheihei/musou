"""敵将の石舟斎（甲賀3）の動き。通常 3 段（浮かし・転・片手突き）、チャージ（無刀取り）、大典太乱舞、構え。

操作キャラクターの石舟斎（hito_sekishusai_sosa.py）とは別の動き。同じなのは太刀の握りと足の幅の基準（sekishusai.py の CHUDAN）だけ。
打つ前の形を見せて止め、止めから当たりまでは 0.15 秒で一気に斬る。技ごとに、止めの時の太刀の向きを変える
（1 右の真横・2 左肩の上で立てる・3 相手へ水平・チャージは体の後ろへ隠して左の掌を見せる・乱舞は正面に真っすぐ立てる）。
秒は Config.luau の Kata 節の型から読む。足の運び fumi の書き方は hito_tezukuri.py と同じ。
"""

import math

import hakaru
import sekishusai as moto
from hito_fumikomi import SUSUMI
from hito_kanaoni import Kamae, MenSolver, Sho
from rig import add, frame_from, norm, qrot, qslerp
from solve import Curve, K, Weapon
from stance import P

C = moto.CHUDAN


class TenohiraSolver(MenSolver):
    """離した左手（lw が 0 の時）の向きを書ける Solver。c["_hira"] は (重み, 指の角度)。角度は 90 で指が上・掌が前、0 で指が前・掌が下。

    solve.py の離した左手は指を下へ垂らすので、腕を前へ出すと手首が折れる。手首の所は lhx・lhy・lhz のまま、手の向きだけを替える。"""

    def pose(self, c, root_z=0.0):
        c = dict(c)
        hira = c.pop("_hira", None)
        world, hips_pos, check = super().pose(c, root_z)
        if hira and hira[0] > 0.0 and c["lw"] <= 0.0:
            rig, mune, p = self.rig, world["Spine"], math.radians(hira[1])
            tekubi = add(add(check["chest"], qrot(mune, rig.bones["LeftShoulder"]["t"])), qrot(mune, (c["lhx"], c["lhy"], c["lhz"])))
            te = frame_from(None, rig.thumb["Left"], norm((0.0, math.sin(p), math.cos(p))), (-1.0, 0.0, 0.0))
            a = math.radians(c["lelb"])
            hiji = add((0.0, -math.cos(a), 0.0), qrot(mune, (math.sin(a), 0.0, 0.0)))
            world["LeftShoulder"], ude = self._sakotsu(check["chest"], mune, tekubi)
            self._arm("Left", ude, tekubi, hiji, qslerp(world["LeftHand"], te, min(1.0, hira[0])), world, mune)
        return world, hips_pos, check


class Hira(Sho):
    """左の掌の向きと、2 度の踏み込みを書ける Sho。hira は (秒, 重み, 指の角度) の並び、utsu2 は 2 つ目の判定の秒"""

    def __init__(self, *args, hira=None, utsu2=None, **kw):
        self.utsu2 = utsu2
        super().__init__(*args, **kw)
        self.hira = [Curve([(k[0], k[i]) for k in hira]) for i in (1, 2)] if hira else None

    def susumi(self, t):
        out = 0.0
        for u in (self.utsu, self.utsu2):
            if u is not None:
                t0, t1 = u + SUSUMI[0], u + SUSUMI[1]
                out += self.fumikomi * self.stud * max(0.0, min(1.0, (t - t0) / (t1 - t0)))
        return out

    def channels_at(self, t):
        c = super().channels_at(t)
        if self.hira:
            c["_hira"] = tuple(m.at(t) for m in self.hira)
        return c


# ===== 構え（無形の位）=====
# 右手だけで太刀を右前の低い所へ下げ、左手は腹の前で空ける
MUGYO = P(C, lfx=2.0, lfz=8.0, lfp=0.0, rfx=-4.0, rfz=-9.0, rfy=-22.0, gy=-54.0, gr=27.0, gh=58.0, ty=-60.0, tp=-4.0, tr=0.0, lw=0.0, lhx=10.0, lhy=-20.0, lhz=22.0, relb=30.0, lelb=28.0, hyaw=-12.0, cyaw=-14.0, hy=-3.0, hz=0.0, hpitch=0.0, cpitch=-2.0, hdyaw=0.0, hdpitch=-3.0)
L_KAMAE, R_KAMAE = (0.54, 0.43), (-0.50, -0.09)

# ===== 1 段目 浮かし =====
UKA_TAME = P(C, lfx=2, lfz=8, lfp=0, rfx=-4, rfz=-10, rfp=14, rfy=-20, gy=-58, gr=34, gh=54, ty=-82, tp=-14, tr=150, hyaw=-32, cyaw=-42, hy=-19, hz=-3, hpitch=8, cpitch=10, relb=24, lelb=18, hdyaw=0)
UKA_UTSU = P(C, rfz=14, lfz=-8, lfp=24, gy=-2, gr=50, gh=86, ty=0, tp=30, tr=150, hyaw=6, cyaw=8, hy=-12, hz=8, hpitch=6, cpitch=4)
UKA_NUKE = P(C, rfz=14, lfz=-8, lfp=24, gy=26, gr=36, gh=112, ty=-10, tp=86, tr=120, hyaw=18, cyaw=26, hy=-4, hz=5, hpitch=0, cpitch=-8, relb=40, lelb=54, hdpitch=-4)

# ===== 2 段目 転 =====
MARO_TAME = P(C, rfz=12, lfz=-8, lfp=16, gy=46, gr=28, gh=112, ty=40, tp=62, tr=20, hyaw=30, cyaw=46, croll=6, hy=-13, hz=-3, cpitch=-4, relb=22, lelb=62, hdyaw=-12)
MARO_UTSU = P(C, rfx=-4, rfz=-4, lfx=6, lfz=10, gy=-8, gr=48, gh=86, ty=-14, tp=18, tr=-26, hyaw=-8, cyaw=-14, hx=6, hy=-15, hz=4, hpitch=8, cpitch=12)
MARO_NUKE = P(C, rfx=-8, rfz=-12, rfy=-34, lfx=6, lfz=10, lfp=0, gy=-56, gr=36, gh=72, ty=-76, tp=-14, tr=-10, hyaw=-38, cyaw=-44, croll=6, hx=8, hy=-19, hz=-2, hpitch=8, cpitch=12, hdyaw=-8, relb=34, lelb=14)

# ===== 3 段目 片手突き =====
TSUKI_TAME = P(C, rfx=-8, rfz=-14, rfy=-34, lfx=6, lfz=10, lfp=0, gy=-64, gr=26, gh=92, ty=4, tp=-1, tr=-84, lw=0, lhx=6, lhy=-6, lhz=34, relb=78, lelb=30, hyaw=-38, cyaw=-44, hy=-16, hz=-8, hpitch=2, cpitch=2, hdyaw=6)
TSUKI_UTSU = P(C, rfx=-2, rfz=26, lfx=0, lfz=-14, lfp=34, lfy=24, gy=-4, gr=62, gh=98, ty=0, tp=0, tr=-84, lw=0, lhx=24, lhy=-6, lhz=-24, relb=40, lelb=40, hyaw=34, cyaw=46, hy=-18, hz=12, hpitch=8, cpitch=6, hdyaw=0)

# ===== チャージ 無刀取り =====
def hidarite(sugata, hidari, ue, mae):
    """左の手首を、左肩の付け根から見て、体の正面を基準に左へ hidari・上へ ue・前へ mae の所へ置く（lhx・lhz は胸のひねりと一緒に回るので戻す）"""
    a = math.radians(sugata["hyaw"] + sugata["cyaw"])
    return P(sugata, lhx=hidari * math.cos(a) - mae * math.sin(a), lhy=ue, lhz=hidari * math.sin(a) + mae * math.cos(a))


# 太刀を腰の後ろへ隠し、左の掌を胸の高さで前へ見せる
MUTO_MISERU = hidarite(P(C, gy=-82.0, gr=27.0, gh=72.0, ty=-150.0, tp=-7.0, tr=90.0, lw=0.0, relb=60.0, lelb=34.0, hyaw=-16.0, cyaw=-20.0, hy=-14.0, hz=-3.0, hpitch=4.0, cpitch=2.0, hdyaw=0.0, hdpitch=-2.0), -5.0, -5.0, 29.0)
MUTO_SHIZUMU = hidarite(P(MUTO_MISERU, hy=-22.0, hz=-5.0, hyaw=-18.0, cyaw=-22.0), -5.0, -5.0, 30.0)
# 左の肘を引く（来る合図）
MUTO_HIKU = hidarite(P(MUTO_MISERU, hyaw=-8.0, cyaw=-4.0, hy=-24.0, hz=-7.0, cpitch=4.0), 6.0, -11.0, 17.0)
MUTO_NOBASU = hidarite(P(MUTO_HIKU, hyaw=-14.0, cyaw=-14.0, hy=-20.0, hz=3.0), 2.0, -2.0, 27.0)
# 掴む
MUTO_TSUKAMU = hidarite(P(MUTO_MISERU, hyaw=-20.0, cyaw=-24.0, hy=-17.0, hz=9.0, hpitch=8.0, cpitch=8.0), 2.0, 1.0, 32.0)
# 左の腰へ引き落とす
MUTO_OTOSU = hidarite(P(MUTO_MISERU, gy=-64.0, gr=34.0, relb=25.0, ty=-134.0, hyaw=8.0, cyaw=10.0, hy=-23.0, hz=-2.0, hpitch=6.0, cpitch=10.0, lelb=30.0), 9.0, -22.0, 12.0)
MUTO_KAESU = hidarite(P(MUTO_OTOSU, gy=-74.0, gr=31.0, relb=40.0, ty=-146.0, hyaw=-8.0, cyaw=-8.0, hy=-22.0, hz=5.0), 4.0, -13.0, 20.0)
# 左の掌底
MUTO_SHOTEI = hidarite(P(MUTO_MISERU, gy=-88.0, gr=28.0, ty=-160.0, tp=-3.0, hyaw=-34.0, cyaw=-40.0, hy=-19.0, hz=13.0, hpitch=8.0, cpitch=8.0, hdyaw=0.0, lelb=24.0), -5.0, -2.0, 32.0)

# ===== 大典太乱舞 =====
RAN_TATSU = P(C, rfx=-4, rfz=0, rfy=-14, lfx=4, lfz=0, lfp=0, lfy=14, gy=-4, gr=34, gh=88, ty=0, tp=90, tr=70, relb=40, lelb=40, hy=-2, hyaw=0, cyaw=0, hdpitch=2)
RAN_HIKI = P(C, rfx=-10, rfz=-8, rfy=-34, lfx=8, lfz=10, lfp=0, lfy=6, gy=-74, gr=30, gh=66, ty=-110, tp=-8, tr=84, relb=36, lelb=14, hyaw=-36, cyaw=-46, hy=-26, hz=-3, hpitch=10, cpitch=12, hdyaw=-4)
# 回る間の土台。腕と腰の向きは MutoDoriController が上から書く
RAN_MAWARU = P(C, gy=-50.0, gr=44.0, gh=84.0, ty=-60.0, tp=5.0, tr=90.0, lw=0.0, lhx=30.0, lhy=-8.0, lhz=6.0, hyaw=0.0, cyaw=-10.0, hy=-12.0, hz=0.0, hpitch=3.0, cpitch=4.0)
RAN_SHIME = P(C, gy=0.0, gr=56.0, gh=82.0, ty=0.0, tp=4.0, tr=90.0, lw=0.0, lhx=28.0, lhy=-8.0, lhz=-8.0, hyaw=2.0, cyaw=4.0, hy=-24.0, hz=9.0, hpitch=8.0, cpitch=12.0, relb=30.0, lelb=30.0)
RAN_NUKE = P(C, gy=58.0, gr=38.0, gh=82.0, ty=98.0, tp=-2.0, tr=90.0, lw=0.0, lhx=24.0, lhy=-8.0, lhz=-20.0, hyaw=34.0, cyaw=48.0, hy=-27.0, hz=8.0, hpitch=8.0, cpitch=12.0, hdyaw=12.0, relb=18.0, lelb=36.0)
# 右の肩へ担いで一息つく
RAN_KATSUGI = P(C, gy=-46.0, gr=24.0, gh=98.0, ty=10.0, tp=128.0, tr=0.0, lw=0.0, lhx=20.0, lhy=-23.0, lhz=10.0, relb=70.0, lelb=24.0, hyaw=-8.0, cyaw=-10.0, hy=-4.0, hpitch=0.0, cpitch=-6.0, hdyaw=6.0, hdpitch=-8.0)


def sekishusai(h):
    solver = TenohiraSolver(h.rig, Weapon(moto.REPO, "Oodenta", 60, 0.2))
    st = hakaru.stud_of("Sekishusai")
    out = [
        Kamae([K(0.0, MUGYO), K(1.2, P(MUGYO, hy=-4.7, gh=56.5, cpitch=-0.5, lhy=-21.0)), K(2.4, MUGYO)], solver, st, "構え（無形の位）。右手だけで太刀を右前の低い所へ下げ、左手を空けて真っすぐ立つ")
    ]
    uka = Sho(
        "SekishusaiUkashi",
        [
            K(0.0, MUGYO),
            K(0.14, P(UKA_TAME, gy=-56.0, gr=31.0, gh=56.0, ty=-70.0, tp=-9.0, tr=75.0, lw=0.7, lelb=28.0, lhx=22.0, lhz=22.0, hyaw=-20.0, cyaw=-26.0, hy=-10.0, hpitch=4.0, cpitch=4.0)),
            K(0.32, UKA_TAME),
            K(0.50, P(UKA_TAME, gy=-60.0, ty=-88.0, hyaw=-35.0, cyaw=-46.0, hy=-21.0)),
            K(0.585, P(UKA_TAME, gy=-32.0, gr=44.0, gh=62.0, ty=-44.0, tp=-4.0, hyaw=-14.0, cyaw=-20.0, hy=-18.0, hz=3.0)),
            K(0.65, UKA_UTSU),
            K(0.72, UKA_NUKE),
            K(0.84, P(UKA_NUKE, gh=114.0, tp=90.0, hyaw=21.0, cyaw=31.0, hy=-3.0)),
            K(1.05, P(MARO_TAME, gr=31.0, ty=22.0, tp=74.0, hyaw=25.0, cyaw=38.0, hy=-9.0)),
        ],
        solver, st,
        {"r": [(0.44, 0.63, -0.50, 0.52, 0.30, -8.0)], "l": [(0.70, 0.92, 0.50, -0.20, 0.20, 14.0)]},
        tsunagu=True,
        memo="1 段目（浮かし）。空けていた左手を柄へ添え、太刀を右の真横へ引いて沈んで止まり、右足で踏み込みながら下から真上へ斬り上げる",
    )
    maro = Sho(
        "SekishusaiMarobashi",
        [
            K(0.0, P(MARO_TAME, gr=31.0, ty=22.0, tp=74.0, hyaw=25.0, cyaw=38.0, hy=-9.0)),
            K(0.20, MARO_TAME),
            K(0.52, P(MARO_TAME, gy=49.0, ty=46.0, tp=60.0, hyaw=34.0, cyaw=51.0, hy=-16.0)),
            K(0.63, P(MARO_TAME, gy=22.0, gr=42.0, gh=104.0, ty=16.0, tp=42.0, tr=0.0, hyaw=12.0, cyaw=18.0, hx=3.0, hy=-15.0, hz=1.0, cpitch=6.0, lelb=44.0)),
            K(0.70, MARO_UTSU),
            K(0.79, MARO_NUKE),
            K(0.90, P(MARO_NUKE, gy=-60.0, ty=-84.0, hyaw=-41.0, cyaw=-48.0, hy=-20.0)),
            K(1.10, P(MARO_NUKE, gy=-62.0, gr=31.0, gh=82.0, ty=-40.0, tp=-8.0, tr=-50.0, lw=0.6, hyaw=-38.0, cyaw=-44.0, hy=-17.0, hz=-5.0, hpitch=5.0, cpitch=7.0, relb=56.0, lelb=22.0)),
        ],
        solver, st,
        {"r": [(0.50, 0.70, -0.62, -0.62, 0.22, -34.0)], "l": [(0.72, 0.92, 0.56, 0.44, 0.16, 6.0)]},
        mae=uka, tsunagu=True,
        memo="2 段目（転）。左の肩の上で太刀を立てて止まり、右足を引いて体をかわしながら、左の上から右の下へ引き斬る",
    )
    tsuki = Hira(
        "SekishusaiKatatezuki",
        [
            K(0.0, P(MARO_NUKE, gy=-62.0, gr=31.0, gh=82.0, ty=-40.0, tp=-8.0, tr=-50.0, lw=0.6, hyaw=-38.0, cyaw=-44.0, hy=-17.0, hz=-5.0, hpitch=5.0, cpitch=7.0, relb=56.0, lelb=22.0)),
            K(0.24, TSUKI_TAME),
            K(0.66, P(TSUKI_TAME, gy=-70.0, gr=27.0, hyaw=-42.0, cyaw=-49.0, hy=-19.0, hz=-10.0)),
            K(0.78, P(TSUKI_TAME, gy=-36.0, gr=42.0, gh=95.0, ty=1.0, tp=0.0, lhx=30.0, lhy=-10.0, lhz=10.0, relb=60.0, hyaw=-4.0, cyaw=-6.0, hy=-19.0, hz=4.0, hpitch=6.0, cpitch=4.0)),
            K(0.85, TSUKI_UTSU),
            K(0.93, P(TSUKI_UTSU, gr=64.0, hyaw=37.0, cyaw=50.0, hz=14.0, hy=-20.0)),
            K(1.28, P(TSUKI_UTSU, gr=63.0, hyaw=35.0, cyaw=47.0, hz=12.0, hy=-18.0)),
            K(1.62, P(MUGYO, gy=-30.0, gr=38.0, gh=76.0, ty=-22.0, tp=-3.0, tr=-40.0, hyaw=6.0, cyaw=8.0, hy=-10.0, hz=4.0, lhx=28.0, lhy=-13.0, lhz=6.0)),
            K(2.05, MUGYO),
        ],
        solver, st,
        {
            "r": [(0.62, 0.825, -0.34, 0.90, 0.28, 0.0), (1.66, 1.90, *R_KAMAE, 0.16, -22.0)],
            "l": [(0.86, 1.02, 0.42, -0.62, 0.10, 20.0), (1.42, 1.64, *L_KAMAE, 0.16, 0.0)],
        },
        mae=maro,
        hira=[(0.0, 0.0, 20.0), (0.25, 0.0, 20.0), (0.40, 1.0, 20.0), (0.64, 1.0, 20.0), (0.78, 0.0, 0.0)],
        memo="3 段目（片手突き）。太刀を右の胸の横へ水平に引き、離した左手を切っ先の下へ差し出して止まり、右足で飛び込んで片手で突き抜く。突いた形のまま残り、静かに下げる",
    )
    muto = Hira(
        "SekishusaiMutodori",
        [
            K(0.0, MUGYO),
            K(0.34, MUTO_MISERU),
            K(0.92, MUTO_SHIZUMU),
            K(1.06, MUTO_HIKU),
            K(1.14, MUTO_NOBASU),
            K(1.20, MUTO_TSUKAMU),
            K(1.38, MUTO_OTOSU),
            K(1.45, MUTO_KAESU),
            K(1.50, MUTO_SHOTEI),
            K(1.58, P(MUTO_SHOTEI, hyaw=-37.0, cyaw=-44.0, hz=15.0, hy=-20.0)),
            K(2.05, P(MUTO_SHOTEI, hz=12.0, hy=-18.0)),
            K(2.45, P(MUGYO, gy=-76.0, gr=28.0, gh=64.0, ty=-96.0, tp=-7.0, tr=40.0, hy=-9.0, hz=4.0, hyaw=-20.0, cyaw=-24.0, lhx=12.0, lhy=-16.0, lhz=24.0)),
            K(3.0, MUGYO),
        ],
        solver, st,
        {
            "l": [(1.00, 1.185, 0.50, -1.00, 0.22, 8.0), (1.44, 1.66, 0.50, -0.62, 0.12, 16.0), (2.48, 2.72, *L_KAMAE, 0.16, 0.0)],
            "r": [(1.13, 1.30, -0.50, -2.05, 0.14, -20.0), (1.34, 1.49, -0.52, 0.60, 0.22, -6.0), (2.12, 2.38, *R_KAMAE, 0.16, -22.0)],
        },
        hira=[(0.0, 0.0, 40.0), (0.34, 1.0, 70.0), (0.92, 1.0, 70.0), (1.06, 1.0, 55.0), (1.20, 1.0, 25.0), (1.38, 1.0, 5.0), (1.50, 1.0, 72.0), (2.05, 1.0, 72.0), (2.45, 0.0, 30.0)],
        utsu2=1.5,
        memo="チャージ（無刀取り）。太刀を腰の後ろへ隠し、左の掌を前へ見せて沈む。左手で払って掴み、左の腰へ引き落とし、入れ替わりに右足を踏んで左の掌底で打つ",
    )
    ran = Sho(
        "SekishusaiOdentaRanbu",
        [
            K(0.0, MUGYO),
            K(0.26, P(RAN_TATSU, gy=-26.0, gr=36.0, gh=82.0, ty=-24.0, tp=40.0, tr=40.0, lw=0.5, hy=-6.0)),
            K(0.60, RAN_TATSU),
            K(1.55, P(RAN_TATSU, gh=90.0, hy=-1.0, cpitch=0.0)),
            K(1.88, RAN_HIKI),
            K(2.06, P(RAN_HIKI, gy=-78.0, ty=-116.0, hyaw=-40.0, cyaw=-50.0, hy=-28.0)),
            K(2.30, RAN_MAWARU),
            K(3.38, RAN_MAWARU),
            K(3.44, P(RAN_MAWARU, gy=-32.0, gr=48.0, gh=82.0, ty=-36.0, tp=5.0, hyaw=-6.0, cyaw=-10.0, hy=-20.0, hz=5.0, hpitch=6.0, cpitch=8.0)),
            K(3.50, RAN_SHIME),
            K(3.58, RAN_NUKE),
            K(3.70, P(RAN_NUKE, ty=106.0, hyaw=37.0, cyaw=52.0, hy=-29.0)),
            K(4.30, P(RAN_NUKE, ty=102.0, hyaw=34.0, cyaw=48.0, hy=-26.0)),
            K(4.46, P(RAN_KATSUGI, gy=-10.0, gr=38.0, gh=96.0, ty=30.0, tp=76.0, tr=40.0, lhx=29.0, lhy=-14.0, lhz=2.0, relb=50.0, hyaw=8.0, cyaw=12.0, hy=-12.0)),
            K(4.70, RAN_KATSUGI),
            K(5.05, P(RAN_KATSUGI, hy=-6.0, cpitch=-3.0, hdpitch=-5.0)),
            K(5.55, MUGYO),
        ],
        solver, st,
        {
            "r": [(0.10, 0.34, -0.42, 0.10, 0.14, -14.0), (1.62, 1.86, -0.72, -0.32, 0.16, -34.0), (2.20, 2.34, -0.56, 0.0, 0.10, -14.0), (3.38, 3.485, -0.50, 0.62, 0.16, 0.0), (4.56, 4.80, *R_KAMAE, 0.16, -22.0)],
            "l": [(0.36, 0.56, 0.42, 0.10, 0.14, 14.0), (1.88, 2.06, 0.62, 0.34, 0.10, 6.0), (4.30, 4.54, *L_KAMAE, 0.16, 0.0)],
        },
        memo="大典太乱舞。両足をそろえ、両手で太刀を正面に真っすぐ立てて止まる。沈みながら右の後ろへ引き、3 回まわって斬り刻み（回る腰と腕は MutoDoriController が書く）、左へ払い抜けて止まる。肩へ担いで一息つく",
    )
    return [*out, uka, maro, tsuki, muto, ran]
