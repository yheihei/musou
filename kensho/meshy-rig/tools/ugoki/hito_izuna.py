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
from hito_clips import MAE_SHITA, UE_MAE, UE_UCHI, furi_no_kagi, furi_no_karada, kamae
from hito_fumikomi import aida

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
    # 狐火に弾かれる反動（2026-12-15 の手直し。#556）。左脚に乗って体を左へ傾け、右足を浮かせて、両の掌で左の膝の前の低い所から
    # 狐火をすくう。腰 → 胸 → 腕の順に起こして右膝を引き上げ、つま先立ちで両腕を天へ掲げて止める。右足を外へ開いて 1.07 で広く
    # 踏み下ろし、着くと同時に胸が反って、両腕が頭上から左右へ弾き開く（指は腕より遅れて開く）。弾かれた腕は背の側へ流れ、
    # のけぞった首だけを先に相手へ戻す。体が遅れて前へ沈み、払った姿（md_hajike）を残してから、右足を上げて寄せて構える。
    # 前のひと回りの舞は外した（伊賀4 の久遠のチャージがひと回りなので重ねない。回る間は両足を地面に着けたまま引きずっていた。
    # 滑り 4.3・3.8）。左足は構えの所に着けたまま動かさず、右足だけを上げて運ぶ（足は md_ashi で毎キーに書く）
    md_sukuu = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=-0.1, hpitch=6, cpitch=8, hdyaw=0, hdroll=0, hdpitch=12,
        ro=-0.2, ru=-0.5, rf=0.56, relb=30, relbz=0.0,
        lo=-0.2, lu=-0.5, lf=0.56, lelb=30, lelbz=0.0,
    ), r=((-0.3, 0.1, 0.95), (0, 1, 0)), l=((-0.3, 0.1, 0.95), (0, 1, 0)))
    md_ten = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=0.02, hpitch=-3, cpitch=-8, hdyaw=0, hdroll=0, hdpitch=-12,
        ro=0.46, ru=0.84, rf=0.2, relb=80, relbz=0.2,
        lo=0.46, lu=0.84, lf=0.2, lelb=80, lelbz=0.2,
    ), r=((0.3, 0.9, 0.2), (-0.3, 0.2, 0.9)), l=((0.3, 0.9, 0.2), (-0.3, 0.2, 0.9)))
    md_hajike = M(P(
        tachi, hyaw=0, cyaw=0, hx=0, hroll=0, hy=-0.18, hz=0.04, hpitch=8, cpitch=10, hdyaw=0, hdroll=0, hdpitch=-8,
        ro=0.82, ru=-0.44, rf=0.14, relb=30, relbz=0.6,
        lo=0.82, lu=-0.44, lf=0.14, lelb=30, lelbz=0.6,
    ), r=HIRAKU, l=HIRAKU)

    md_r0 = (0.0, tachi["rgf"])  # 構えの右足（外・前）
    md_soto = (0.16, -0.18)  # すくう間、外・後ろへ流して浮かせる右足
    md_hiza = (-0.02, 0.1)  # 掲げる間、膝を引き上げた右足
    md_hiro = (0.22, -0.04)  # 踏み下ろして広く開いた右足

    def md_ashi(r=md_r0, ru_=0.0, rp=0.0, ry=tachi["rgy"], lp=0.0):
        # 左足は構えの所に着けたまま動かさない（踵だけ上げ下げする）。右足だけを上げて運ぶ
        return dict(lgo=0.0, lgf=tachi["lgf"], lgu=0.0, lgp=lp, lgy=tachi["lgy"], rgo=r[0], rgf=r[1], rgu=ru_, rgp=rp, rgy=ry)

    def md_te(a, b, w):
        # 手の向き（ねじりと手首）だけを、姿 a から b へ w だけ進めた値。指は腕より遅れて開く
        return {c: a[c] + (b[c] - a[c]) * w for c in ("rtw", "rwf", "rws", "ltw", "lwf", "lws")}

    # 左脚に乗って体を左へ傾け、左の膝の前の低い所で狐火をすくう（右足は外・後ろへ浮かせる）
    md_katamuku = P(
        md_sukuu, hx=0.1, hy=-0.15, hyaw=-6, cyaw=4, hroll=-10, croll=-8, hpitch=8, cpitch=10, hdroll=-8, hdpitch=14,
        ro=-0.28, ru=-0.52, lo=-0.12, lu=-0.52,
    )
    md_soko = P(md_katamuku, hx=0.11, hy=-0.2, hroll=-12, croll=-10, cpitch=13, hdpitch=18, ru=-0.58, rf=0.5, lu=-0.58, lf=0.5)
    # つま先立ちで両腕を天へ掲げる（右膝を引き上げる。腰を左のつま先の上へ寄せて、片足で立てる釣り合いにする）
    md_kakage = P(md_ten, hx=0.14, hy=0.015, hz=0.1, hyaw=7, cyaw=-3, hroll=0, croll=1, hdroll=2)
    # 踏み下ろして胸を反らせ、両腕を頭上から左右へ弾き開いた姿（右を高く、左を低く）
    md_hiraku = M(P(
        md_hajike, hx=-0.03, hy=-0.11, hz=0.03, hyaw=-3, cyaw=3, hpitch=-4, cpitch=-15, croll=-5, hdpitch=-12,
        ro=0.85, ru=0.32, rf=0.02, relb=0, relbz=3.0,
        lo=0.92, lu=-0.08, lf=0.06, lelb=0, lelbz=3.0,
    ), r=HIRAKU, l=HIRAKU)
    # 弾かれた腕が背の側へ流れ、のけぞって顔が上がる
    md_nagare = M(P(
        md_hiraku, hx=-0.05, hy=-0.08, hz=0.05, hyaw=0, cyaw=0, hpitch=-7, cpitch=-22, croll=0, hdpitch=-20,
        ro=0.64, ru=-0.12, rf=-0.55, relb=0, relbz=3.0,
        lo=0.62, lu=-0.32, lf=-0.5, lelb=0, lelbz=3.0,
    ), r=((0.75, -0.3, -0.6), (0.2, -0.5, 0.85)), l=((0.7, -0.45, -0.55), (0.2, -0.5, 0.85)))
    # 腕は背の側に残したまま、首だけを先に相手へ戻す
    md_kubi = P(
        md_nagare, hx=-0.04, hy=-0.13, hz=0.04, hpitch=-3, cpitch=-13, hdpitch=4, hdroll=4,
        ro=0.52, ru=-0.6, rf=-0.42, lo=0.5, lu=-0.66, lf=-0.36,
    )
    md_nokosu = P(md_hajike, hx=-0.04)

    madoibi = Clip("IzunaMadoibi", 2.3, [
        K(0.0, tachi),
        # 左脚に乗りながら、右の踵を浮かせて足を上げ、外・後ろへ流す
        K(0.06, aida(tachi, md_katamuku, 0.35, 0.25, 0.15), **md_ashi(rp=28)),
        K(0.12, aida(tachi, md_katamuku, 0.72, 0.6, 0.5), **md_ashi(ru_=0.07, rp=34)),
        K(0.2, md_katamuku, **md_ashi(md_soto, ru_=0.13, rp=40, ry=24)),
        # 低くすくって、ひと息止める
        K(0.3, md_soko, **md_ashi(md_soto, ru_=0.18, rp=44, ry=24)),
        K(0.37, md_soko, hy=-0.205, ru=-0.585, lu=-0.585, **md_ashi(md_soto, ru_=0.185, rp=44, ry=24)),
        # 腰 → 胸 → 腕の順に起こし、右膝を引き上げながら狐火を頭上へ
        K(0.46, aida(md_soko, md_kakage, 0.4, 0.25, 0.12), **md_ashi((0.08, -0.08), ru_=0.2, rp=46, ry=18, lp=6)),
        K(0.57, aida(md_soko, md_kakage, 0.78, 0.62, 0.46), **md_ashi((0.0, 0.04), ru_=0.25, rp=48, ry=12, lp=14)),
        K(0.68, aida(md_soko, md_kakage, 0.97, 0.9, 0.84), **md_ashi(md_hiza, ru_=0.3, rp=48, ry=10, lp=22)),
        K(0.77, md_kakage, **md_ashi(md_hiza, ru_=0.31, rp=46, ry=10, lp=26)),
        # 伸び切ってから、掲げたまま止める
        K(0.86, md_kakage, hy=0.028, cpitch=-10, hdpitch=-14, ru=0.855, lu=0.855, **md_ashi(md_hiza, ru_=0.32, rp=46, ry=10, lp=30)),
        K(0.98, md_kakage, hy=0.022, cpitch=-9, hdpitch=-13, ru=0.848, lu=0.848, **md_ashi(md_hiza, ru_=0.315, rp=46, ry=10, lp=28)),
        # 右膝を外へ開いて、踏み下ろす所の上へ運ぶ。腰が先に落ち始める
        K(1.03, aida(md_kakage, md_hiraku, 0.3, 0.0, 0.0, hpitch=-1, ru=0.855, lu=0.855), **md_ashi(md_hiro, ru_=0.12, rp=24, ry=26, lp=24)),
        # 踏み下ろす（1.07）。着くと同時に胸が反り、両腕が頭上から左右へ弾ける
        K(1.07, aida(md_kakage, md_hiraku, 0.88, 0.12, 0.05, hy=-0.16, hpitch=5, hyaw=-5), **md_ashi(md_hiro, ry=26)),
        K(1.085, aida(md_kakage, md_hiraku, 0.97, 0.5, 0.32, hy=-0.17, hpitch=1), **md_te(md_kakage, md_hiraku, 0.1), **md_ashi(md_hiro, ry=26)),
        K(1.1, aida(md_kakage, md_hiraku, 1.0, 0.86, 0.74, hy=-0.15), **md_te(md_kakage, md_hiraku, 0.4), **md_ashi(md_hiro, ry=26)),
        K(1.12, md_hiraku, **md_te(md_kakage, md_hiraku, 0.75), **md_ashi(md_hiro, ry=26)),
        # 弾かれた腕が背の側へ流れ、のけぞる
        K(1.17, aida(md_hiraku, md_nagare, 0.6, 0.55, 0.5), **md_ashi(md_hiro, ry=26)),
        K(1.25, md_nagare, **md_ashi(md_hiro, ry=26)),
        K(1.35, md_nagare, hy=-0.1, cpitch=-20, hdpitch=-12, ru=-0.3, lu=-0.44, **md_ashi(md_hiro, ry=26)),
        # 首だけ先に相手へ戻す
        K(1.47, md_kubi, **md_ashi(md_hiro, ry=26)),
        # 体が遅れて前へ沈み、払った姿を残す
        K(1.64, md_nokosu, **md_ashi(md_hiro, ry=26)),
        K(1.75, md_nokosu, hy=-0.2, ru=-0.48, lu=-0.48, **md_ashi(md_hiro, ry=26)),
        K(1.88, md_nokosu, hy=-0.19, hpitch=7, ru=-0.47, lu=-0.47, **md_ashi(md_hiro, ry=26)),
        # 左脚に乗り、右足を上げて構えの所へ寄せる
        K(1.95, aida(md_nokosu, tachi, 0.2, 0.2, 0.15, hx=0.02), **md_ashi(md_hiro, ru_=0.08, rp=22, ry=26)),
        K(2.04, aida(md_nokosu, tachi, 0.5, 0.5, 0.45, hx=0.03), **md_ashi(md_r0, ru_=0.08, rp=20)),
        K(2.1, aida(md_nokosu, tachi, 0.68, 0.68, 0.65, hx=0.01), **md_ashi(md_r0, rp=8)),
        K(2.3, tachi),
    ], utsu=1.1, fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), memo="イズナのチャージ（IzunaMadoibi。飯綱・惑い火）。左脚に乗って体を傾け、右足を浮かせて両の掌で低く狐火をすくい、右膝を引き上げながらつま先立ちで頭上へ掲げて止める。右足を広く踏み下ろすと同時に胸を反らせ、両腕を頭上から左右へ弾き開く。弾かれた腕が背の側へ流れ、首だけ先に相手へ戻し、遅れて前へ沈んで払った姿を残す")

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
