"""イズナ（甲賀・武器なし・飯綱の法）の動きのキー（#298）。hito_clips.py の KOGA から呼ばれる。

公式（NINJAMCP #037）にあるのは忍術「飯綱の法」・武器なし・宇迦の姉・誕生日の由来までで、所作の記述は無い。所作は、飯綱の法
（管狐を使う術）と、巫女の装束・公式の立ち絵（右手の人差し指を頬の横に立て、左手は袖を垂らして外へ流す）からの開発の解釈。

- 武器を持たない術者。右手が術の手（印を立て、袖を振って管狐を放ち、掌に狐火を灯して投げ、指で相手を指す）。左手は袖を垂らす。
  狐火の玉（Mitame の Kitsunebi）は、判定の時刻の右手の関節から飛ぶ（NageShurikenController の teOf）ので、狐火を投げる
  2 つの型（IzunaKitsunebi・IzunaKudagitsune）は、判定の時刻に右手を相手へ伸ばし切る
- 姉らしい落ち着き。深く沈まず背を伸ばし、溜めで伸び上がり、放つ時だけ踏み込んで沈む。放った姿を残す
- 秒は Config.luau の Kata 節の Kojin の KariKogaBan4（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import MAE_SHITA, UE_MAE, UE_UCHI, furi_no_kagi, furi_no_karada, kamae, mawaru

# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
SODE = ((0.75, -0.6, 0.25), (-0.2, -0.5, -0.85))  # 垂らした袖の手（指は外・下、甲を前へ）
TENOHIRA_UE = ((0.25, 0.1, 0.95), (0, 1, 0))  # 掌を上へ向けて前へ差し出す（狐火を灯す掌）
SASU = ((0, -0.05, 1), (-1, 0, 0))  # 相手を指す手（指は前、掌は内）
HIRAKU = ((1, -0.1, 0.3), (0, -0.5, 0.85))  # 外へ払って開いた手（指は外、掌は前・下）
MAE_UCHI = ((-0.7, 0.55, 0.45), (0.1, 0.3, -0.95))  # 胸の前で交差させた手（指は内・上、掌は体の側）


def izuna(h):
    M = h.mukeru
    # 立ち: 背を伸ばして少し半身。右手は印（人差し指と中指を立てた手）を頬の横に立て、左手は袖を垂らして外へ流す。首を少し傾ける
    tachi = M(dict(
        hyaw=-12, cyaw=-4, hy=-0.01, hx=-0.02, hroll=-2, hdroll=6, hdyaw=8, hdpitch=-2,
        ro=0.04, ru=0.04, rf=0.46, relb=30, relbz=0.0,
        lo=0.42, lu=-0.76, lf=0.12, lelb=40, lelbz=0.3,
        lgf=0.08, rgf=-0.05, lgy=6, rgy=20,
    ), r=UE_UCHI, l=SODE)

    # 左手の印（右手で管狐を放つ間、胸の前に立てる）
    in_hidari = dict(lo=-0.4, lu=-0.24, lf=0.5, lelb=40, lelbz=0.0)

    # ----- 通常 1（IzunaKami。0.9 秒、0.45 で当たる。前の箱）管狐噛み -----
    # 左手で印を立て、右の袖を肩の後ろへ高く振りかぶり、左足を踏み込んで袖を前へしならせて管狐を放つ。袖は左下へ振り抜く
    kk, ka, kn = furi_no_karada(tachi, 1, "l", fumu=0.24, shizumi=0.09)
    km_kaburi = M(P(
        kk, hroll=0, hdroll=0,
        ro=0.42, ru=0.74, rf=-0.14, relb=80, relbz=0.3, rgp=18,
        **in_hidari,
    ), r=((0.2, 0.85, -0.5), (0.1, 0.5, 0.85)), l=UE_UCHI)
    km_ataru = M(P(
        ka, hroll=0, hdroll=0,
        ro=-0.04, ru=-0.06, rf=0.97, relb=55, relbz=0.0,
        **in_hidari,
    ), r=MAE_SHITA, l=UE_UCHI)
    km_nuki = M(P(
        kn, hroll=0, hdroll=0,
        ro=-0.5, ru=-0.5, rf=0.62, relb=40, relbz=0.0,
        **in_hidari,
    ), r=((-0.45, -0.55, 0.7), (-0.5, -0.6, -0.6)), l=UE_UCHI)
    kami = Clip("IzunaKami", 0.9, furi_no_kagi(
        0.9, 0.45, tachi, km_kaburi, km_ataru, km_nuki,
        tame=dict(ru=0.8, cyaw=-50), nokoshi=dict(ru=-0.54, hpitch=12),
    ), utsu=0.45, fps=30, memo="イズナの通常 1 段目（IzunaKami。管狐噛み）。左手で印を立て、右の袖を肩の後ろへ高く振りかぶり、左足を踏み込んで袖を前へしならせて管狐を放つ。袖は左下へ振り抜く")

    # ----- 通常 2（IzunaNihiki。0.8 秒、0.35 で当たる。前の扇）二匹走り -----
    # 両の袖を胸の前で交差させて沈み、右足を踏み込んで左右へ払って開き（両の袖から 2 匹が走る）、伸び上がって右手を高く・左手を低く斜めに広げた姿を残す
    nh_kosa = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=-0.13, hz=0.06, hpitch=8, cpitch=12, hdyaw=0, hdroll=0, hdpitch=8,
        ro=-0.44, ru=-0.2, rf=0.56, relb=40, relbz=0.0,
        lo=-0.44, lu=-0.34, lf=0.5, lelb=40, lelbz=0.0,
        lgf=0.3, rgf=-0.1, rgp=24, lgy=6, rgy=14,
    ), r=MAE_UCHI, l=MAE_UCHI)
    nh_harau = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=-0.12, hz=0.3, hpitch=8, cpitch=-2, hdyaw=0, hdroll=0, hdpitch=-2,
        ro=0.6, ru=0.08, rf=0.72, relb=60, relbz=0.0,
        lo=0.62, lu=-0.06, lf=0.72, lelb=60, lelbz=0.0,
        lgf=0.2, rgf=0.48, lgp=28, lgy=6, rgy=8,
    ), r=((0.7, 0, 0.7), (0, -1, 0)), l=((0.7, 0, 0.7), (0, -1, 0)))
    nh_hiraku = M(P(
        nh_harau, hy=-0.04, hz=0.32, hpitch=2, cpitch=-10, hdpitch=-6,
        ro=0.84, ru=0.34, rf=0.12, relb=75, relbz=0.3,
        lo=0.9, lu=-0.1, lf=0.18, lelb=70, lelbz=0.3,
        lgp=34, rgp=14,
    ), r=HIRAKU, l=HIRAKU)
    nihiki = Clip("IzunaNihiki", 0.8, [
        K(0.0, tachi),
        K(0.14, nh_kosa),
        K(0.25, nh_kosa, hy=-0.15, cpitch=15),
        K(0.35, nh_harau),
        K(0.44, nh_hiraku),
        K(0.68, nh_hiraku, ru=0.38, lu=-0.13, hy=-0.03),
        K(0.8, tachi),
    ], utsu=0.35, fps=30, memo="イズナの通常 2 段目（IzunaNihiki。二匹走り）。両の袖を胸の前で交差させて沈み、右足を踏み込んで左右へ払って開き、伸び上がって右手を高く・左手を低く斜めに広げた姿を残す")

    # ----- 通常 3（IzunaKitsunebi。1.7 秒、0.7 で狐火を放つ。直線）狐火 -----
    # 右の掌を上へ向けて顔の前に差し出して狐火を灯し、伸び上がって頭の横へ掲げて引き、左手で狙う。左足を大きく踏み込んで
    # 掌を前へ押し出して投げる。押し出した姿を残す（後隙 0.9 秒）
    kb_tomosu = M(P(
        tachi, hyaw=-16, cyaw=-10, hy=0.02, hz=-0.02, hpitch=-3, cpitch=-4, hroll=0, hdroll=4, hdyaw=10, hdpitch=4,
        ro=0.2, ru=0.16, rf=0.72, relb=45, relbz=0.0,
        lo=-0.32, lu=-0.3, lf=0.5, lelb=40, lelbz=0.0,
        lgp=10, rgp=10,
    ), r=TENOHIRA_UE, l=UE_UCHI)
    kb_kakage = M(P(
        tachi, hyaw=-30, cyaw=-34, hy=0.035, hz=-0.06, hpitch=-5, cpitch=-6, hroll=0, hdroll=0, hdyaw=22, hdpitch=-2,
        ro=0.4, ru=0.8, rf=0.08, relb=80, relbz=0.2,
        lo=0.04, lu=-0.1, lf=0.88, lelb=40, lelbz=0.0,
        lgf=0.02, rgf=-0.08, lgp=26, rgp=24,
    ), r=((0.3, 0.3, 0.9), (0, 1, -0.2)), l=MAE_SHITA)
    kb_nageru = M(P(
        tachi, hyaw=4, cyaw=26, hy=-0.14, hz=0.3, hx=0, hpitch=10, cpitch=2, hroll=0, hdroll=0, hdyaw=-4, hdpitch=-2,
        ro=-0.02, ru=0.0, rf=0.97, relb=55, relbz=0.0,
        lo=0.48, lu=-0.56, lf=-0.26, lelb=70, lelbz=1.0,
        lgf=0.5, lgy=8, rgf=-0.08, rgp=30, rgy=20,
    ), r=UE_MAE, l=SODE)
    kitsunebi = Clip("IzunaKitsunebi", 1.7, [
        K(0.0, tachi),
        K(0.22, kb_tomosu),
        K(0.34, kb_tomosu, ru=0.2, hy=0.025),
        K(0.5, kb_kakage),
        K(0.59, kb_kakage, ru=0.84, cyaw=-38, hy=0.03),
        K(0.7, kb_nageru),
        K(0.82, kb_nageru, hz=0.33, cyaw=34, hy=-0.16, ru=0.03),
        K(1.25, kb_nageru, hz=0.31, cyaw=30, hy=-0.13, hpitch=8),
        K(1.7, tachi),
    ], utsu=0.7, fps=30, memo="イズナの通常 3 段目（IzunaKitsunebi。狐火）。右の掌を上へ向けて狐火を灯し、伸び上がって頭の横へ掲げて引き、左手で狙う。左足を大きく踏み込んで掌を前へ押し出して投げ、押し出した姿を残す")

    # ----- チャージ（IzunaMadoibi。2.3 秒、1.1 で当たる。自分の周りの円）飯綱・惑い火 -----
    # 両の掌を腰の前で上へ向けて狐火をすくい、腕を左右へ広げながらつま先でひと回り舞って（神楽）狐火を巡らせ、正面で両腕を天へ
    # 掲げて止め、両腕を左右へ払い下ろして弾けさせる。払った姿を残す（後隙 1.1 秒）
    md_sukuu = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=-0.1, hpitch=6, cpitch=8, hdyaw=0, hdroll=0, hdpitch=12,
        ro=-0.2, ru=-0.5, rf=0.56, relb=30, relbz=0.0,
        lo=-0.2, lu=-0.5, lf=0.56, lelb=30, lelbz=0.0,
        lgf=0.02, rgf=-0.02, lgy=8, rgy=8,
    ), r=((-0.3, 0.1, 0.95), (0, 1, 0)), l=((-0.3, 0.1, 0.95), (0, 1, 0)))

    def md_mau(spin, takasa, migi, hidari):
        # つま先で回る姿。両腕を左右へ広げ、掌を上へ向ける。右手を高く、左手を肩の高さに（回るうちに両手が上がっていく）
        return M(P(
            tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=takasa, hpitch=-2, cpitch=-5, hdyaw=0, hdroll=0, hdpitch=-6, spin=spin,
            ro=(0.92 ** 2 - migi ** 2 - 0.28 ** 2) ** 0.5, ru=migi, rf=0.28, relb=70, relbz=0.2,
            lo=(0.92 ** 2 - hidari ** 2 - 0.26 ** 2) ** 0.5, lu=hidari, lf=0.26, lelb=70, lelbz=0.2,
            lgf=0.03, rgf=-0.03, lgp=26, rgp=26, lgy=8, rgy=8,
        ), r=((0.9, 0.2, 0.3), (0, 1, 0)), l=((0.9, 0.2, 0.3), (0, 1, 0)))

    md_ten = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=0.02, hpitch=-3, cpitch=-8, hdyaw=0, hdroll=0, hdpitch=-12, spin=360,
        ro=0.46, ru=0.84, rf=0.2, relb=80, relbz=0.2,
        lo=0.46, lu=0.84, lf=0.2, lelb=80, lelbz=0.2,
        lgp=34, rgp=34, lgy=8, rgy=8,
    ), r=((0.3, 0.9, 0.2), (-0.3, 0.2, 0.9)), l=((0.3, 0.9, 0.2), (-0.3, 0.2, 0.9)))
    md_hajike = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=-0.18, hz=0.04, hpitch=8, cpitch=10, hdyaw=0, hdroll=0, hdpitch=-8, spin=360,
        ro=0.82, ru=-0.44, rf=0.14, relb=30, relbz=0.6,
        lo=0.82, lu=-0.44, lf=0.14, lelb=30, lelbz=0.6,
        lgo=0.1, rgo=0.1, lgy=10, rgy=10,
    ), r=HIRAKU, l=HIRAKU)
    madoibi = Clip("IzunaMadoibi", 2.3, [
        K(0.0, tachi),
        K(0.2, md_sukuu),
        K(0.32, md_sukuu, hy=-0.12, ru=-0.46, lu=-0.46),
        K(0.5, md_mau(100, 0.0, 0.1, -0.14)),
        K(0.68, md_mau(230, 0.03, 0.36, 0.06)),
        K(0.84, md_mau(340, 0.04, 0.6, 0.4)),
        K(0.92, md_ten),
        K(1.0, md_ten, hy=0.025, ru=0.86, lu=0.86),
        K(1.1, md_hajike),
        K(1.22, md_hajike, hy=-0.2, ru=-0.48, lu=-0.48),
        K(1.75, md_hajike, hy=-0.15, hpitch=6),
        K(2.3, mawaru(tachi, 360)),
    ], utsu=1.1, fps=30, memo="イズナのチャージ（IzunaMadoibi。飯綱・惑い火）。両の掌で狐火をすくい、腕を広げながらつま先でひと回り舞って狐火を巡らせ、両腕を天へ掲げて止め、左右へ払い下ろして弾けさせる。払った姿を残す")

    # ----- 乱舞（IzunaKudagitsune。3.5 秒。1.2 から 0.3 秒おきに 3 発。直線）飯綱の法・管狐乱舞 -----
    # 両手で印を結んで念じ、右手で天を指して伸び上がる（頭上に管狐が回る）。指を振り下ろして相手を指すたびに 1 発（右手を頭の横へ
    # 跳ね上げては指す）。締めは左足を踏み込んで両の掌を前へ押し出す。押し出した姿を残し、袖を下ろして息をつき、袖を口もとへ寄せる
    rb_in = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=-0.05, hdyaw=0, hdroll=0, hdpitch=12, cpitch=3,
        ro=-0.42, ru=-0.26, rf=0.52, relb=40, relbz=0.0,
        lo=-0.42, lu=-0.34, lf=0.48, lelb=40, lelbz=0.0,
        lgf=0.04, rgf=-0.03, lgy=8, rgy=12,
    ), r=UE_UCHI, l=UE_UCHI)
    rb_ten = M(P(
        rb_in, hy=0.035, hpitch=-3, cpitch=-8, hdpitch=-14, hyaw=-8, cyaw=-6,
        ro=0.14, ru=0.95, rf=0.12, relb=80, relbz=0.0,
        lgp=34, rgp=34,
    ), r=((0, 1, 0.1), (-1, 0, 0)), l=UE_UCHI)

    def rb_sasu(fukasa, hineri):
        # 相手を指す姿。右腕を前へ伸ばし切る（狐火の玉は右手から飛ぶ）。左手は胸の前の印のまま
        return M(P(
            rb_in, hy=-0.08 - fukasa, hz=0.1 + fukasa, hpitch=7, cpitch=2, hdpitch=-2, hyaw=6, cyaw=16 + hineri,
            ro=-0.04, ru=0.0, rf=0.97, relb=55, relbz=0.0,
            lgf=0.26 + fukasa, rgf=-0.06, rgp=20,
        ), r=SASU, l=UE_UCHI)

    def rb_haneru(takasa):
        # 指した手を頭の横へ跳ね上げる（次の管狐を呼ぶ）
        return M(P(
            rb_in, hy=-0.02, hz=0.08, hpitch=0, cpitch=-4, hdpitch=-6, hyaw=-10, cyaw=-16,
            ro=0.3, ru=takasa, rf=0.42, relb=70, relbz=0.0,
            lgf=0.26, rgf=-0.06, rgp=10,
        ), r=((0.1, 0.95, 0.3), (-1, 0, 0)), l=UE_UCHI)

    rb_osu = M(P(
        rb_in, hy=-0.18, hz=0.32, hpitch=12, cpitch=4, hdpitch=-4, hyaw=2, cyaw=6,
        ro=-0.1, ru=0.02, rf=0.97, relb=55, relbz=0.0,
        lo=-0.1, lu=-0.1, lf=0.95, lelb=55, lelbz=0.0,
        lgf=0.52, rgf=-0.08, rgp=32, rgy=18,
    ), r=UE_MAE, l=UE_MAE)
    rb_iki = M(P(
        tachi, hyaw=-4, cyaw=0, hx=0, hroll=0, hy=-0.12, hz=0.12, hpitch=10, cpitch=12, hdyaw=0, hdroll=0, hdpitch=16,
        ro=0.2, ru=-0.86, rf=0.3, relb=30, relbz=0.0,
        lo=0.22, lu=-0.86, lf=0.28, lelb=30, lelbz=0.0,
        lgf=0.3, rgf=-0.06, rgp=14,
    ), r=((0.1, -0.9, 0.4), (-1, 0, 0)), l=((0.1, -0.9, 0.4), (-1, 0, 0)))
    rb_kuchi = M(P(
        tachi, hyaw=-8, cyaw=-2, hy=-0.03, hz=0.06, hpitch=2, cpitch=2, hdroll=8, hdyaw=6, hdpitch=4,
        ro=-0.26, ru=0.08, rf=0.5, relb=40, relbz=0.0,
        lgf=0.2, rgf=-0.05,
    ), r=((-0.5, 0.8, 0.2), (0.3, 0.1, -0.95)), l=SODE)
    kudagitsune = Clip("IzunaKudagitsune", 3.5, [
        K(0.0, tachi),
        K(0.26, rb_in),
        K(0.6, rb_in, hy=-0.1, hdpitch=18, cpitch=6),
        K(0.84, rb_ten),
        K(1.08, rb_ten, hy=0.04, ru=0.96),
        K(1.2, rb_sasu(0.0, 0)),
        K(1.35, rb_haneru(0.6)),
        K(1.5, rb_sasu(0.03, 8)),
        K(1.65, rb_haneru(0.72)),
        K(1.8, rb_osu),
        K(1.95, rb_osu, hz=0.35, hy=-0.2, ru=0.04, lu=-0.08),
        K(2.35, rb_osu, hz=0.33, hy=-0.17, hpitch=10),
        K(2.7, rb_iki),
        K(2.95, rb_iki, hy=-0.1, cpitch=8, hdpitch=10),
        K(3.2, rb_kuchi),
        K(3.5, tachi),
    ], utsu=[1.2, 1.5, 1.8], fps=30, memo="イズナの乱舞（IzunaKudagitsune。飯綱の法・管狐乱舞）。両手で印を結んで念じ、右手で天を指して伸び上がり、指を振り下ろして相手を指すたびに 1 発。締めは踏み込んで両の掌を前へ押し出す。袖を下ろして息をつき、袖を口もとへ寄せる")

    return [
        kami, nihiki, kitsunebi, madoibi, kudagitsune,
        kamae(
            tachi, "イズナの構え。背を伸ばした半身で、右手の印を頬の横に立て、左手は袖を垂らして外へ流す。首を少し傾ける",
            length=3.6, iki=0.008, mune=1.0, naka=dict(hdroll=9, hx=-0.035),
        ),
    ]
