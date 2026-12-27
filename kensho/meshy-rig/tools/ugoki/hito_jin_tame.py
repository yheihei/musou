"""操作キャラクターの刃（手裏剣セット）の、チャージ攻撃の溜めの姿のキー。hito_clips.py の TAME が読む。

チャージの本体は公開したクリップのままで、振る前だけこの動きを全身に重ねる（Ugoki.luau の TAME）。長さは Config.luau の
Bukishu.Shuriken.ChargeKogeki の発生（攻撃の速さで割る前の秒）で、終わりの TOKU 秒でクリップへ溶けて抜ける。

6 つとも「沈む → 構えに早く着く → 張りつめる」の同じ拍子で、普段のカメラ（後ろの上）からの輪郭で描き分ける。頭が大きく胸元は
見えないので、頭の左右に出る手と、腰の低さで分ける（2026-12-27 Codex と相談）。
"""

from hito import Clip, K, P

# 構えに着く秒の割合（発生に対して）と、クリップへ溶けて抜ける秒
TSUKU = 0.38
TOKU = 0.1


def jin_tame(h):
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

    # C1 前蹴り。左足を前、右足を後ろに踵を上げ、低く前へ倒れた走り出しの姿。右の苦無は腰の後ろ
    k1 = P(
        tachi, hy=-0.27, hz=0.06, hyaw=-14, hpitch=16, cyaw=-24, cpitch=16, hdyaw=0, hdpitch=4,
        ro=0.5, ru=-0.3, rf=-0.74, relb=70, relbz=0.6,
        lo=0.22, lu=0.1, lf=0.82, lelb=75, lelbz=0.0,
        lgf=0.32, lgy=6, rgf=-0.52, rgo=0.05, rgp=48, rgy=10,
    )
    c1 = tame(1, 0.36, k1,
        dict(hy=-0.16, cyaw=-6, hpitch=8),
        dict(hy=-0.31, cyaw=-30, ru=-0.24, rf=-0.8, hz=0.02),
        dict(hy=-0.2, hz=0.2, hyaw=4, cyaw=-8),
        "C1 前蹴りの溜め。左足を前に低く倒れ、右足と右手を後ろへ引いた走り出しの姿")

    # C2 蹴り上げ。右足一本で沈み、左の踵を尻へ畳む。体は右へ傾け、両腕を斜めに開く
    k2 = P(
        tachi, hx=-0.16, hy=-0.2, hyaw=16, hroll=10, cyaw=26, croll=12, cpitch=6, hdyaw=0, hdroll=6,
        ro=0.66, ru=0.6, rf=0.1, relb=95, relbz=0.4,
        lo=0.86, lu=-0.36, lf=-0.2, lelb=60, lelbz=0.5,
        rgf=0.04, rgy=16, lgo=0.3, lgf=-0.42, lgu=0.5, lgp=78, lgy=18,
    )
    c2 = tame(2, 0.32, k2,
        dict(hy=-0.26, lgu=0.12, lgf=-0.3, lgp=40, cyaw=8, croll=2),
        dict(hy=-0.24, cyaw=32, hroll=13, lgu=0.54),
        dict(hy=-0.08, hyaw=-4, cyaw=10, lgf=-0.1),
        "C2 蹴り上げの溜め。右足一本で沈み、左の踵を尻へ畳んで両腕を斜めに開く")

    # C3 跳び蹴り。両足を開いて一番低く沈み、両腕を後ろへ翼のように引く
    k3 = P(
        tachi, hy=-0.44, hz=-0.04, hpitch=20, cpitch=18, hdpitch=-2,
        ro=0.72, ru=0.02, rf=-0.66, relb=80, relbz=0.4,
        lo=0.72, lu=0.02, lf=-0.66, lelb=80, lelbz=0.4,
        lgo=0.3, rgo=0.3, lgf=-0.1, rgf=0.08, lgy=24, rgy=24, lgp=22, rgp=16,
    )
    c3 = tame(3, 0.32, k3,
        dict(hy=-0.28, ru=-0.12, lu=-0.12),
        dict(hy=-0.49, ru=0.12, lu=0.12, cpitch=22),
        dict(hy=-0.14, hpitch=8, cpitch=6),
        "C3 跳び蹴りの溜め。両足を開いて一番低く沈み、両腕を後ろへ引く")

    # C4 煙玉。沈んでから右手を頭の上へ振りかぶり、胸を反らす。左手は狙う先
    k4 = P(
        tachi, hx=-0.06, hy=-0.14, hz=-0.12, hyaw=-20, hpitch=-6, cyaw=-34, cpitch=-14, croll=-8, hdyaw=0, hdpitch=-6,
        ro=0.52, ru=0.84, rf=-0.18, relb=95, relbz=0.5,
        lo=0.34, lu=-0.06, lf=0.88, lelb=70, lelbz=0.0,
        lgf=0.4, lgy=6, rgf=-0.34, rgy=26, rgp=12,
    )
    c4 = tame(4, 0.42, k4,
        dict(hy=-0.36, cpitch=12, ru=-0.1, rf=-0.6, hpitch=8),
        dict(hy=-0.18, cpitch=-19, cyaw=-40, rf=-0.26),
        dict(hy=-0.12, hz=0.08, hyaw=0, cyaw=-10, cpitch=6),
        "C4 煙玉の溜め。沈んでから右手を頭の上へ振りかぶり、胸を反らす")

    # C5 八方の手裏剣。円盤投げのように右へねじり、右腕を後ろへ長く引く
    k5 = P(
        tachi, hx=-0.18, hy=-0.28, hyaw=-34, cyaw=-46, cpitch=10, croll=-6, hdyaw=-14, hdpitch=2,
        ro=0.86, ru=0.12, rf=-0.42, relb=85, relbz=0.4,
        lo=0.16, lu=-0.22, lf=0.88, lelb=60, lelbz=0.0,
        lgo=0.36, lgf=0.24, lgy=20, rgo=0.24, rgf=-0.26, rgy=36,
    )
    c5 = tame(5, 0.32, k5,
        dict(hy=-0.18, hyaw=-10, cyaw=-12),
        dict(hy=-0.32, hyaw=-38, cyaw=-54, rf=-0.5),
        dict(hy=-0.18, hx=0.0, hyaw=10, cyaw=-16),
        "C5 八方へ撒く溜め。円盤投げのように腰から右へねじり、右腕を後ろへ長く引く")

    # C6 手裏剣の雨。左足を前に、両手の手裏剣を頭の両脇へ立てる
    k6 = P(
        tachi, hy=-0.22, hz=-0.06, hyaw=-6, cyaw=-6, cpitch=-8, hdpitch=0,
        ro=0.8, ru=0.5, rf=-0.06, relb=70, relbz=0.6,
        lo=0.8, lu=0.5, lf=-0.06, lelb=70, lelbz=0.6,
        lgf=0.42, lgy=6, rgf=-0.4, rgy=20, rgp=26,
    )
    c6 = tame(6, 0.42, k6,
        dict(hy=-0.34, ru=-0.3, lu=-0.3, rf=0.4, lf=0.4, cpitch=12),
        dict(hy=-0.27, cpitch=-13, rf=-0.16, lf=-0.16),
        dict(hy=-0.16, hz=0.06, cpitch=2, rf=0.3, lf=0.3),
        "C6 手裏剣の雨の溜め。左足を前に沈み、両手の手裏剣を頭の両脇へ立てる")
    return [c1, c2, c3, c4, c5, c6]
