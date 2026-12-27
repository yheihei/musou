"""操作キャラクターの酉花（毒の手裏剣）の、チャージ攻撃の溜めの姿のキー。hito_clips.py の TAME が読む。

作りは刃（hito_jin_tame.py）と同じで、チャージの本体は公開したクリップのまま、振る前だけこの動きを全身に重ねる（Ugoki.luau の TAME）。
長さは Config.luau の Bukishu.Doku（手裏剣セットの写し）の ChargeKogeki の発生。クリップは刃と違う（Motions.luau の MeshySources の Doku）
ので、終わりの姿 toku は酉花のクリップの振り始めへ寄せる。

普段のカメラ（後ろの上）からの輪郭で描き分ける。C1 は左膝が横へ出た一本足、C2 は両腕を開いて深く屈む、C3 は左上から右下への斜めの線、
C4 は低く広い構えで右手が頭の右上、C5 は両手を右の腰の後ろへ引いた低い捻り、C6 は爪先で伸び上がった縦の線。
"""

from hito import Clip, K, P

# 構えに着く秒の割合（発生に対して）と、クリップへ溶けて抜ける秒
TSUKU = 0.38
TOKU = 0.1


def torika_tame(h):
    tachi = dict(hy=-0.04)

    def tame(c, utsu, kamae, shizumi, hari, toku, memo):
        """発生 utsu 秒の溜め。kamae は構え、shizumi は始めの沈み、hari は張りつめた終わり、toku は解き始めに重ねる値"""
        t1 = round(utsu * TSUKU, 3)
        t2 = round(utsu - TOKU, 3)
        return Clip(f"ChargeKogeki{c}", utsu, [
            K(0.0, kamae, **shizumi),
            K(t1, kamae),
            K(t2, kamae, **hari),
            K(utsu, kamae, **toku),
        ], utsu=utsu, fps=60, de=TOKU, memo=memo)

    # C1 回し蹴り。右足一本に乗って体を右へ倒し、左膝を横へ高く畳む。右手は右下へ長く伸ばして釣り合いを取る
    k1 = P(
        tachi, hx=-0.2, hy=-0.14, hyaw=-16, hroll=16, cyaw=-14, croll=14, cpitch=4, hdyaw=0, hdroll=8,
        ro=0.86, ru=-0.36, rf=-0.16, relb=10, relbz=0.6,
        lo=0.3, lu=0.16, lf=0.6, lelb=90, lelbz=0.0,
        rgy=26, lgo=0.62, lgu=0.62, lgf=-0.02, lgy=74, lgp=50,
    )
    c1 = tame(1, 0.36, k1,
        dict(hy=-0.24, lgu=0.2, lgo=0.34, croll=2, hroll=4),
        dict(hy=-0.19, hroll=19, croll=18, lgu=0.68),
        dict(hy=-0.08, hyaw=-26, lgo=0.24, lgf=0.5, lgu=0.8, lgy=30, lgp=20),
        "C1 回し蹴りの溜め。右足一本に乗って体を右へ倒し、左膝を横へ高く畳む")

    # C2 跳んで蹴り上げ。右足で深く屈み、左膝を正面へ抱える。両腕を左右の斜め後ろへ大きく開く
    k2 = P(
        tachi, hx=-0.06, hy=-0.52, hz=-0.1, hyaw=-8, hpitch=16, cyaw=-12, cpitch=16, croll=-6, hdpitch=-4, hdroll=-6,
        ro=0.76, ru=0.5, rf=-0.24, relb=10, relbz=0.6,
        lo=0.88, lu=0.16, lf=-0.24, lelb=10, lelbz=0.6,
        rgo=0.12, rgf=-0.12, rgy=26, rgp=30, lgo=0.06, lgf=0.4, lgu=0.12, lgy=8, lgp=-6,
    )
    c2 = tame(2, 0.32, k2,
        dict(hy=-0.32, ru=-0.3, lu=-0.36, cpitch=6),
        dict(hy=-0.58, ru=0.57, lu=0.22, cpitch=20),
        dict(hy=-0.1, hpitch=2, cpitch=0, rf=0.1, ro=0.6, ru=0.4, lf=0.1, lgu=0.5, lgf=0.4, rgp=10),
        "C2 跳んで蹴り上げる溜め。右足で深く屈み、左膝を正面へ抱えて両腕を開く")

    # C3 跳んで回って払う。左腕を高く右腕を低く、斜めの一本の線にして左へ捻る（回る向きは右）
    k3 = P(
        tachi, hx=0.1, hy=-0.26, hyaw=22, hroll=10, cyaw=26, croll=18, cpitch=2, hdyaw=4, hdroll=10,
        ro=0.76, ru=-0.5, rf=0.2, relb=130, relbz=0.2,
        lo=0.62, lu=0.72, lf=-0.12, lelb=10, lelbz=0.6,
        lgo=0.22, lgf=-0.12, lgy=34, rgo=0.34, rgf=0.18, rgy=10,
    )
    c3 = tame(3, 0.32, k3,
        dict(hy=-0.36, lu=0.0, cyaw=6, croll=4, hyaw=8),
        dict(hy=-0.31, cyaw=34, hyaw=26, croll=21),
        dict(hy=-0.2, hyaw=-34, cyaw=-20, cpitch=20, croll=0, lu=0.2, lf=0.5, ru=-0.1, rf=-0.4),
        "C3 跳んで回って払う溜め。左腕を高く右腕を低く、斜めの線にして左へ捻る")

    # C4 毒の煙玉。右足へ深く乗り、左足を左前へ長く出した低く広い構え。右手の煙玉を頭の右上へ、左腕は真横へ伸ばす
    k4 = P(
        tachi, hx=-0.24, hy=-0.4, hz=-0.1, hyaw=-24, hroll=6, cyaw=-30, cpitch=-8, croll=10, hdyaw=0, hdroll=6,
        ro=0.62, ru=0.72, rf=-0.06, relb=60, relbz=1.4,
        lo=0.93, lu=0.0, lf=0.18, lelb=10, lelbz=0.6,
        lgo=0.43, lgf=0.22, lgy=26, rgo=0.12, rgf=-0.16, rgy=40, rgp=8,
    )
    c4 = tame(4, 0.42, k4,
        dict(hy=-0.5, ro=0.5, ru=-0.3, rf=0.1, cpitch=10, lo=0.6, lu=-0.3, lf=0.4),
        dict(hy=-0.45, cyaw=-37, cpitch=-13, croll=13, ru=0.74, rf=-0.14),
        dict(hx=0.0, hy=-0.16, hyaw=4, hroll=0, cyaw=4, croll=0, cpitch=8, ru=0.84, rf=0.1, ro=0.4, lf=0.5, lo=0.7),
        "C4 毒の煙玉の溜め。低く広く構え、右手の煙玉を頭の右上へ、左腕を真横へ伸ばす")

    # C5 八方へ撒く。両手を右の腰の後ろへ引き、腰から右へ低く捻る（回る向きは左）
    k5 = P(
        tachi, hx=-0.1, hy=-0.46, hyaw=-40, cyaw=-44, cpitch=20, croll=10, hpitch=8, hdyaw=-10, hdpitch=2, hdroll=8,
        ro=0.76, ru=-0.34, rf=-0.44, relb=130, relbz=0.3,
        lo=-0.56, lu=-0.42, lf=0.14, lelb=60, lelbz=0.6,
        lgo=0.26, lgf=0.26, lgy=0, lgp=18, rgo=0.28, rgf=-0.14, rgy=54,
    )
    c5 = tame(5, 0.32, k5,
        dict(hy=-0.24, hyaw=-12, cyaw=-12),
        dict(hy=-0.53, hyaw=-46, cyaw=-54, croll=13, rf=-0.52),
        dict(hx=0.0, hy=-0.16, hyaw=16, cyaw=0, cpitch=4, croll=0, hpitch=0, hdroll=0, lo=0.4, lu=-0.7, lf=0.2, rf=-0.1, ru=-0.76, ro=0.4, lgp=0),
        "C5 八方へ撒く溜め。両手を右の腰の後ろへ引き、腰から右へ低く捻る")

    # C6 毒の手裏剣の雨。沈んでから爪先で伸び上がり、右手を真上の天へ、左手を前へ差し出す。胸を反らした縦の線
    k6 = P(
        tachi, hy=0.0, hz=0.06, hyaw=-10, hpitch=-6, cyaw=-12, cpitch=-13, croll=-8, hdyaw=0, hdpitch=-12, hdroll=-4,
        ro=0.26, ru=0.93, rf=-0.02, relb=80, relbz=0.2,
        lo=0.2, lu=0.0, lf=0.88, lelb=60, lelbz=0.0,
        lgo=-0.04, lgf=0.18, lgy=6, lgp=30, rgf=-0.12, rgy=20, rgp=44,
    )
    c6 = tame(6, 0.42, k6,
        dict(hy=-0.34, hpitch=8, cpitch=14, ru=-0.2, rf=0.5, ro=0.3, lu=-0.4, lf=0.6),
        dict(hy=0.035, hz=0.08, cyaw=-20, cpitch=-21, hdpitch=-16, lf=0.94, rgp=50, lgp=36),
        dict(hy=0.0, hpitch=0, cpitch=-4, ro=0.44, ru=0.8, lo=0.6, lu=-0.3, lf=0.5, rgf=-0.3),
        "C6 毒の手裏剣の雨の溜め。沈んでから爪先で伸び上がり、右手を天へ、左手を前へ")
    return [c1, c2, c3, c4, c5, c6]
