"""宇迦（甲賀・護符・九尾の焔。NINJAMCP #015）の動き（#295）。hito_clips.py の KOGA から呼ばれる。

秒は Config.luau の Kata 節の Kojin の KariUka に合わせる（動きの長さ = YobiDosa + Active + Recovery、utsu = 判定の時刻。
src/shared/Ugoki.spec.luau が確かめる）。動きの名前は型 ID と同じ。根拠と所作の解釈は docs/jinbutsu-ugoki.md の「宇迦（#295）」。

右手の護符（Buki.luau の boneMigi の Gofu）は開いた掌の続きに持つ（札の伸びる向き = 指の向き、札の面の法線 = 掌の向く向き）。
右手の向き r は (札の先の向き, 札の面の向く向き)。構えと溜めでは札を立てて面を相手へ見せ、打つ瞬間は指を前へ向けて掌を下へ返す。
"""

from hito import K, P, Clip
from hito_clips import MAE_SHITA, SOTO_SHITA, UE_MAE, UE_UCHI, furi_no_kagi, furi_no_karada, kamae
from hito_fumikomi import aida

# 札を立てて面を斜め前へ見せる右手（構え）
FUDA_TATE = ((0, 1, 0.1), (-0.6, 0, 0.8))
# 打った後に流れる右手（指は前・下、掌は体の内）
FUDA_NAGARE = ((-0.2, -0.75, 0.63), (-0.9, 0.1, -0.2))
# 胸の前で交差させた手（指は内・上、甲を前へ）
KOSA = ((-1, 0.35, 0.1), (0, 0, -1))
# 指を前へ向けて、掌を下・少し外へ（二枚返しの放す手）
HIRAKU = ((0.3, 0, 1), (0, -1, 0))


def uka(h):
    M = h.mukeru
    # 立ち: 左足を前にした半身で、かかとを浮かせ気味に軽く立つ。護符を右の頬の横に立てて面を相手へ見せ、左手は間合いを測るように
    # 前へ低く差し出す。首を少しかしげる（狐のしなやかさ）
    tachi = M(dict(
        hyaw=-16, cyaw=-6, hx=-0.02, hy=-0.03, hroll=-2, hdroll=5, hdyaw=4,
        ro=0.5, ru=0.1, rf=0.62, relb=40, relbz=0.2,
        lo=0.16, lu=-0.52, lf=0.44, lelb=50, lelbz=0.2,
        lgf=0.12, rgf=-0.08, rgy=26, lgy=4, rgp=8,
    ), r=FUDA_TATE, l=MAE_SHITA)
    # 打つ間、腰の後ろへ引く左手
    hiku = dict(lo=0.44, lu=-0.58, lf=-0.24, lelb=70, lelbz=1.0)

    # ----- 通常 1 段目（UkaFudaUchi。0.8 秒、0.45 で放す）。札打ち -----
    # 伸び上がって護符を右の頭の横・後ろへ高く振りかぶり（札は立てたまま）、左手で狙い、左足を踏み込んで手首を返して前へ打つ。
    # 打った手は左下へ流して残す
    fk, fa, fn = furi_no_karada(tachi, 1, "l", fumu=0.24, shizumi=0.1)
    f_kaburi = M(P(
        fk, ro=0.7, ru=0.6, rf=-0.2, relb=80, relbz=0.3, rgp=22,
        lo=0.04, lu=-0.06, lf=0.9, lelb=40, lelbz=0.0,
    ), r=((0.15, 0.9, -0.4), (0.2, 0.3, 0.93)), l=MAE_SHITA)
    f_ataru = M(P(fa, ro=-0.03, ru=-0.02, rf=0.98, relb=55, relbz=0.0, **hiku), r=MAE_SHITA)
    f_nuki = M(P(fn, ro=-0.36, ru=-0.5, rf=0.74, relb=45, relbz=0.0, **hiku), r=FUDA_NAGARE)
    fudauchi = Clip("UkaFudaUchi", 0.8, furi_no_kagi(
        0.8, 0.45, tachi, f_kaburi, f_ataru, f_nuki, tame=dict(ru=0.64, cyaw=-52, hy=tachi["hy"] + 0.04), nokoshi=dict(ru=-0.54, hpitch=13),
    ), utsu=0.45, fps=60, memo="宇迦の通常 1 段目（UkaFudaUchi）。札打ち。伸び上がって護符を右の頭の横へ高く振りかぶり、左手で狙い、左足を踏み込んで手首を返して前へ打つ。打った手を左下へ流して残す")

    # ----- 通常 2 段目（UkaNimai。0.8 秒、0.35 で放す）。二枚返し -----
    # 流れた手を返して両手を胸の前で交差させて沈み、右足を踏み込んで両腕を左右へ開いて 2 枚を打つ。胸を張って、右手を高く左手を低く斜めに大きく開いた姿を残す
    n_kosa = M(P(
        tachi, hyaw=-4, cyaw=10, hx=0.0, hy=-0.16, hz=-0.02, hpitch=10, cpitch=8, hroll=0, hdroll=0, hdyaw=0, hdpitch=6,
        ro=-0.5, ru=-0.06, rf=0.5, relb=40, relbz=0.0,
        lo=-0.5, lu=-0.18, lf=0.44, lelb=40, lelbz=0.0,
        lgf=0.1, rgf=-0.08,
    ), r=KOSA, l=KOSA)
    n_hanasu = M(P(
        tachi, hyaw=6, cyaw=0, hx=0.0, hy=-0.13, hz=0.22, hpitch=10, cpitch=2, hroll=0, hdroll=0, hdyaw=0, hdpitch=-2,
        ro=0.36, ru=0.02, rf=0.9, relb=60, relbz=0.0,
        lo=0.36, lu=0.0, lf=0.9, lelb=60, lelbz=0.0,
        lgf=-0.06, rgf=0.42, rgy=8, lgy=10, lgp=30, rgp=0,
    ), r=HIRAKU, l=HIRAKU)
    n_hiraku = M(P(
        n_hanasu, hyaw=-6, cyaw=-10, hy=-0.05, hz=0.25, hpitch=2, cpitch=-8, croll=-8, hdpitch=-6, hdyaw=6,
        ro=0.8, ru=0.44, rf=0.2, relb=75, relbz=0.3,
        lo=0.86, lu=-0.3, lf=0.24, lelb=40, lelbz=0.5,
    ), r=((0.75, 0.6, 0.2), (0.2, -0.5, 0.85)), l=SOTO_SHITA)
    nimai = Clip("UkaNimai", 0.8, [
        K(0.0, tachi),
        K(0.14, n_kosa),
        K(0.25, n_kosa, hy=-0.2, cpitch=12, ro=-0.56, lo=-0.56),
        K(0.35, n_hanasu),
        K(0.44, n_hiraku),
        K(0.7, n_hiraku, hy=-0.04, ru=0.48, lu=-0.34),
        K(0.8, tachi),
    ], utsu=0.35, fps=60, memo="宇迦の通常 2 段目（UkaNimai）。二枚返し。両手を胸の前で交差させて沈み、右足を踏み込んで両腕を左右へ開いて 2 枚を打つ。胸を張って、右手を高く左手を低く斜めに大きく開いた姿を残す")

    # ----- 通常 3 段目（UkaKitsunebi。1.7 秒、0.7 で燃え上がる）。狐火の札 -----
    # 伸び上がって護符を頭の上へ掲げ、片膝をついて前の地面へ叩きつけて貼り（0.45）、左手を腰へ引いてから顔の前へ片手の印を
    # 切り上げる（0.7。狐火が走って燃え上がる）。札を押さえた右手は立つまで動かさず（腰と胸は貼った姿のまま）、印を残して立ち上がる
    k_kakage = M(P(
        tachi, hyaw=-8, cyaw=-10, hx=0.0, hy=-0.01, hz=-0.04, hpitch=-5, cpitch=-8, hroll=0, hdroll=0, hdyaw=0, hdpitch=-8,
        ro=0.5, ru=0.8, rf=0.1, relb=80, relbz=0.2,
        lo=0.1, lu=-0.3, lf=0.7, lelb=40, lelbz=0.0,
        lgf=0.12, rgf=-0.1, lgp=26, rgp=30,
    ), r=UE_MAE, l=MAE_SHITA)
    k_haru = M(P(
        tachi, hyaw=-4, cyaw=6, hx=0.0, hy=-0.76, hz=0.12, hpitch=44, cpitch=24, hroll=0, hdroll=0, hdyaw=0, hdpitch=2,
        ro=-0.04, ru=-0.93, rf=0.3, relb=60, relbz=0.0,
        lo=0.3, lu=-0.62, lf=0.1, lelb=60, lelbz=0.6,
        lgf=0.32, rgf=-0.42, rgp=62, rgy=6, lgy=4,
    ), r=((0, -0.75, 0.66), (0, -0.66, -0.75)), l=((0, -0.6, 0.8), (-1, 0, 0)))
    # 掲げた手は体の前を弧で振り下ろす（肩のそばを通すと肘が 1 コマで回る）
    k_furu = M(P(
        k_kakage, hy=-0.3, hz=0.06, hpitch=18, cpitch=8, hdpitch=0,
        ro=0.04, ru=0.14, rf=0.92, relb=60, relbz=0.0,
        lgf=0.24, rgf=-0.26, lgp=0, rgp=40,
    ), r=MAE_SHITA)
    k_in = M(P(
        k_haru, hdpitch=-18,
        lo=-0.3, lu=0.02, lf=0.6, lelb=40, lelbz=0.0,
    ), l=UE_UCHI)
    k_tatsu = M(P(
        tachi, hx=0.0, hy=-0.3, hz=0.06, hpitch=14, cpitch=6, hroll=0, hdroll=0,
        ro=0.1, ru=-0.5, rf=0.6, relb=45, relbz=0.0,
        lo=-0.2, lu=-0.2, lf=0.5, lelb=45, lelbz=0.0,
        lgf=0.24, rgf=-0.26, rgp=30,
    ), r=((0, 0.3, 0.95), (-0.9, 0, 0.3)), l=UE_UCHI)
    kitsunebi = Clip("UkaKitsunebi", 1.7, [
        K(0.0, tachi),
        K(0.2, k_kakage),
        K(0.3, k_kakage, hy=0.01, cpitch=-11),
        K(0.38, k_furu),
        K(0.45, k_haru),
        K(0.58, k_haru, hy=-0.78, lu=-0.66),
        K(0.7, k_in),
        K(0.82, k_in, lu=0.06, hy=-0.77),
        K(1.25, k_in, hy=-0.76, hdpitch=-12),
        K(1.5, k_tatsu),
        K(1.7, tachi),
    ], utsu=0.7, fps=30, memo="宇迦の通常 3 段目（UkaKitsunebi）。狐火の札。伸び上がって護符を頭の上へ掲げ、片膝をついて前の地面へ叩きつけて貼り、左手で顔の前へ片手の印を切り上げる。地面に手をついたまま印を残す")

    # ----- チャージ（UkaHomuraOgi。2.3 秒、1.1 で放つ）。焔札・扇 -----
    # 扇を払う踏み替え（2026-12-15 の手直し。#556）。両手を胸の前で合わせながら、左足を上げて引き寄せてつま先だけ着き、後ろの右足へ
    # 沈む。左手の片手拝みを胸の前に残したまま、右手を外から頭の上へ回して護符を掲げ（札の面を相手へ）、右へ巻いて溜める。
    # 左足を上げて左の横へ置き、腰 → 胸 → 腕の順に、右上から前を通って左へ扇の形に払って放つ（右足は母指球で回る。左手は腰の
    # 後ろへ引く）。右手は当たりで止めず、左の膝の外まで低く抜けて沈む。袖を返すように掌を上へ返しながら静かに起き、左足を
    # 上げて引き付けて構える。
    # その場の技なので adv は無い。足は全部 h_fumi に書き、位置を変えるのは上げている間だけ（前は左足が前へ 1.4 滑っていた）
    hk, ha, hn = furi_no_karada(tachi, 1, "l", fumu=0.34, shizumi=0.2, nobi=0.04)
    h_awase = M(P(
        tachi, hyaw=-6, cyaw=6, hx=0.0, hy=-0.1, hpitch=6, hroll=0, hdroll=0, hdyaw=0, hdpitch=8,
        ro=-0.34, ru=-0.2, rf=0.58, relb=45, relbz=0.0,
        lo=-0.34, lu=-0.3, lf=0.52, lelb=45, lelbz=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    # 後ろの右足へ沈む
    h_shizumu = P(h_awase, hyaw=-10, hx=-0.05, hy=-0.14, hz=-0.04, hroll=-2, hpitch=8, hdpitch=10)
    h_hiroge = M(P(
        tachi, hyaw=-22, cyaw=-22, hx=-0.055, hy=-0.13, hz=-0.06, hroll=-3, hdroll=0, hdyaw=12,
        ro=0.86, ru=0.22, rf=0.36, relb=70, relbz=0.2,
        lo=-0.38, lu=-0.25, lf=0.52, lelb=42, lelbz=0.0,
    ), r=((0.5, 0.85, 0.1), (0.1, -0.1, 1)), l=UE_UCHI)
    h_kakage = M(P(
        hk, cyaw=-28, hx=-0.06, hy=-0.14, hroll=-3, ro=0.72, ru=0.58, rf=-0.06, relb=80, relbz=0.3,
        lo=-0.4, lu=-0.22, lf=0.52, lelb=40, lelbz=0.0,
    ), r=((0.2, 0.95, -0.2), (0.1, 0.2, 0.97)), l=UE_UCHI)
    # 右へ巻き切って溜める
    h_tame = P(h_kakage, cyaw=-36, hy=-0.17, ru=0.61, lu=-0.18)
    h_ataru = M(P(
        ha, hx=0.08, hy=-0.25, hz=0.08, hroll=3, ro=-0.08, ru=-0.06, rf=0.97, relb=60, relbz=0.0, **hiku
    ), r=((-0.2, 0.1, 1), (0, -1, 0.1)))
    h_nuki = M(P(
        hn, hx=0.12, hy=-0.28, hz=0.1, hroll=4, ro=-0.62, ru=-0.1, rf=0.7, relb=55, relbz=0.0, **hiku
    ), r=((-0.8, 0, 0.6), (0, -1, 0)))
    # 右手が左の膝の外まで抜けて、深く沈む
    h_hiza = M(P(
        h_nuki, hyaw=18, cyaw=62, hx=0.14, hy=-0.4, hpitch=18, cpitch=10, hdpitch=2, hdroll=-6,
        ro=-0.6, ru=-0.75, rf=0.25, relb=50, relbz=0.0,
    ), r=((-0.6, -0.6, 0.5), (0, -0.7, -0.7)))
    # 袖を返す（前腕を一度だけ外へ返して掌を上・前へ向けながら、体の左の前へ手を上げ始める）。手の向きは角度で直に書く
    # （掌を上へ返し切る向きを解くと、前腕のねじりが 110 度を超えて、次の姿との間ですぐ逆へ戻る）
    h_kaesu = P(
        h_hiza, hyaw=12, cyaw=44, hx=0.11, hy=-0.33, hpitch=13, cpitch=6, hdpitch=0, hdroll=-2,
        ro=-0.5, ru=-0.44, rf=0.6, relb=45, relbz=0.0, rtw=42, rwf=2, rws=2,
    )
    # 起きながら護符を胸の前へ立てる（返した手のねじりを、構えの向きへゆっくり戻す）
    h_okiru = P(M(P(
        tachi, hyaw=-4, cyaw=10, hx=0.05, hy=-0.16, hz=0.05, hpitch=5, hroll=0, hdroll=2, hdyaw=0,
        ro=0.06, ru=-0.14, rf=0.66, relb=45, relbz=0.1,
        lo=0.36, lu=-0.6, lf=0.06, lelb=60, lelbz=0.6,
    ), l=MAE_SHITA), rtw=30, rwf=-18, rws=18)

    # 足（体からの値。位置を変えるのは上げている間だけ）。左足を引き寄せてつま先だけ着く → 左足を上げて左の横へ置く（右足は母指球で回る）
    # → 左足を引き付ける
    h_fumi, h_ima = [], {c: tachi.get(c, 0.0) for c in ("lgo", "lgf", "lgu", "lgy", "lgp", "rgo", "rgf", "rgu", "rgy", "rgp")}
    for h_t, h_kae in (
        (0.0, {}),
        (0.08, dict(lgp=14)),
        (0.16, dict(lgo=-0.01, lgf=0.07, lgu=0.1, lgp=22, rgp=4)),
        (0.26, dict(lgo=-0.02, lgf=0.02, lgu=0.0, lgp=30, rgp=0)),
        (0.68, dict(lgp=32)),
        (0.96, dict(lgp=36)),
        (1.0, dict(lgp=40)),
        (1.045, dict(lgo=0.14, lgf=0.1, lgu=0.14, lgp=16, lgy=16, rgp=6)),
        (1.09, dict(lgo=0.3, lgf=0.18, lgu=0.0, lgp=0, lgy=30, rgp=18, rgy=18)),
        (1.2, dict(rgp=34, rgy=8)),
        (1.3, dict(rgp=38, rgy=6)),
        (1.62, {}),
        (1.78, dict(rgp=30, rgy=10)),
        (1.94, dict(lgp=12, rgp=20, rgy=18)),
        (2.02, dict(lgo=0.16, lgf=0.16, lgu=0.12, lgp=10, lgy=16, rgp=12, rgy=24)),
        (2.1, dict(lgo=0.0, lgf=0.12, lgu=0.0, lgp=0, lgy=4, rgp=8, rgy=26)),
        (2.3, {}),
    ):
        h_ima = dict(h_ima, **h_kae)
        h_fumi.append((h_t, h_ima))

    h_shiboru = P(h_tame, hy=-0.2, hx=-0.07, cyaw=-38, ru=0.6)
    homuraogi = Clip("UkaHomuraOgi", 2.3, [
        K(0.0, tachi),
        # 両手を胸の前で合わせながら、後ろの右足へ沈む
        K(0.1, aida(tachi, h_awase, 0.5, 0.45, 0.35)),
        K(0.22, h_awase, hx=-0.03),
        K(0.32, h_shizumu),
        # 左手の拝みを残して、右手を外から頭の上へ回して掲げる
        K(0.42, aida(h_shizumu, h_hiroge, 0.6, 0.5, 0.45)),
        K(0.52, h_hiroge),
        K(0.6, aida(h_hiroge, h_kakage, 0.6, 0.55, 0.5)),
        K(0.68, h_kakage),
        K(0.76, h_kakage, ru=0.63, cyaw=-32, hy=-0.15),
        K(0.96, h_tame),
        K(1.0, h_shiboru),
        # 左足を横へ置きながら、腰 → 胸 → 腕の順に払う
        K(1.03, aida(h_shiboru, h_ataru, 0.25, 0.08, 0.03)),
        K(1.06, aida(h_shiboru, h_ataru, 0.6, 0.3, 0.16)),
        K(1.085, aida(h_shiboru, h_ataru, 0.9, 0.7, 0.5)),
        K(1.1, aida(h_shiboru, h_ataru, 1.0, 0.95, 0.82)),
        K(1.12, aida(h_ataru, h_nuki, 0.2, 0.15, 0.08)),
        K(1.16, aida(h_ataru, h_nuki, 0.75, 0.65, 0.55)),
        K(1.2, h_nuki),
        # 止めずに左の膝の外まで抜けて沈み、残す
        K(1.28, h_hiza),
        K(1.38, h_hiza, hy=-0.42, ro=-0.58, ru=-0.77, rf=0.24, cyaw=64),
        K(1.62, h_hiza, hy=-0.41, hdroll=-8),
        # 袖を返して静かに起きる
        K(1.78, h_kaesu),
        K(1.95, h_okiru),
        K(2.12, aida(h_okiru, tachi, 0.75, 0.75, 0.7)),
        K(2.3, tachi),
    ], utsu=1.1, fps=60, lag=dict(hips=-0.02, feet=-0.02, chest=-0.01, head=0.02), ashi=h_fumi, memo="宇迦のチャージ（UkaHomuraOgi）。焔札・扇。両手を胸の前で合わせて後ろの右足へ沈み、左手の片手拝みを残して右手の護符を右上へ掲げて溜める。左足を上げて左の横へ置き、腰から右上・前・左へ扇の形に払って放つ。右手は左の膝の外まで抜け、袖を返すように静かに起きる")

    # ----- 乱舞（UkaKyubi。4.1 秒。1.4 から 0.35 秒おきに 3 回）。九尾の焔 -----
    # 両手で印を結んで深く沈み（尾を呼ぶ）、伸び上がりながら両腕を下から左右へ大きく開いて頭の上へ掲げる（背の尾が開く）。
    # 右腕、左腕、両腕の順に、踏み込みながら前へ振り下ろす（1 回ごとに尾が 3 本ずつ落ちて火柱になる）。両腕を前へ叩きつけた姿を
    # 残し、護符を頬の横へ戻して胸を張って決め、片膝で息を整える
    r_in = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=-0.08, hroll=0, hdroll=0, hdyaw=0, hdpitch=10,
        ro=-0.38, ru=-0.18, rf=0.56, relb=45, relbz=0.0,
        lo=-0.38, lu=-0.26, lf=0.5, lelb=45, lelbz=0.0,
        lgf=0.06, rgf=-0.04, rgy=14, lgy=8, rgp=0,
    ), r=UE_UCHI, l=UE_UCHI)
    r_shizumu = P(r_in, hy=-0.3, hpitch=12, cpitch=8, hdpitch=18)
    yoko = ((0.9, 0.2, 0.3), (0, -0.3, 0.95))  # 左右へ開いた手（指は外、掌は前）
    r_hiraku = M(P(
        r_in, hy=-0.14, hpitch=2, cpitch=-6, hdpitch=-4,
        ro=0.9, ru=-0.3, rf=0.16, relb=30, relbz=0.6,
        lo=0.9, lu=-0.3, lf=0.16, lelb=30, lelbz=0.6,
        lgo=0.06, rgo=0.06,
    ), r=yoko, l=yoko)
    ue = ((0.45, 0.85, 0.1), (0, -0.1, 1))  # 頭の上へ開いて掲げた手（指は上・外、掌は前）
    r_kakage = M(P(
        r_in, hy=0.0, hpitch=-5, cpitch=-12, hdpitch=-16,
        ro=0.6, ru=0.7, rf=0.06, relb=75, relbz=0.3,
        lo=0.6, lu=0.7, lf=0.06, lelb=75, lelbz=0.3,
        lgo=0.06, rgo=0.06, lgp=26, rgp=26,
    ), r=ue, l=ue)

    def r_orosu(migi, fukasa, mae):
        # 片腕を前へ振り下ろす姿。migi なら右腕を振り下ろして左腕を掲げたまま残す。fukasa は沈み、mae は前へ出る分
        furu = dict(o=-0.06, u=-0.3, f=0.92, elb=50, elbz=0.0)
        nokosu = dict(o=0.62, u=0.68, f=-0.04, elb=75, elbz=0.3)
        a, b = (furu, nokosu) if migi else (nokosu, furu)
        pose = P(
            r_in, hyaw=4 if migi else -4, cyaw=26 if migi else -26, hy=-fukasa, hz=mae, hpitch=12, cpitch=6, hdpitch=-4,
            ro=a["o"], ru=a["u"], rf=a["f"], relb=a["elb"], relbz=a["elbz"],
            lo=b["o"], lu=b["u"], lf=b["f"], lelb=b["elb"], lelbz=b["elbz"],
            lgf=0.3 if migi else -0.1, rgf=-0.14 if migi else 0.34, lgp=0 if migi else 30, rgp=28 if migi else 0,
            lgo=0.06, rgo=0.06,
        )
        shita = ((0, -0.45, 0.9), (0, -0.9, -0.45))
        if migi:
            return M(pose, r=shita, l=ue)
        return M(pose, l=shita, r=ue)

    r_migi = r_orosu(True, 0.16, 0.12)
    r_hidari = r_orosu(False, 0.18, 0.2)
    r_ryote_ue = M(P(
        r_kakage, hy=0.02, hz=0.2, hpitch=-8, cpitch=-14, hdpitch=-18,
        ro=0.4, ru=0.84, rf=0.02, lo=0.4, lu=0.84, lf=0.02,
        lgf=0.1, rgf=0.1, lgp=34, rgp=34,
    ), r=ue, l=ue)
    shita2 = ((0.1, -0.5, 0.86), (0, -0.86, -0.5))
    r_tataki = M(P(
        r_in, hy=-0.34, hz=0.34, hpitch=24, cpitch=12, hdpitch=-12,
        ro=0.14, ru=-0.42, rf=0.82, relb=40, relbz=0.0,
        lo=0.14, lu=-0.42, lf=0.82, lelb=40, lelbz=0.0,
        lgf=0.46, rgf=-0.2, rgp=40, lgo=0.08, rgo=0.08,
    ), r=shita2, l=shita2)
    r_kime = M(P(
        tachi, hx=0.0, hy=-0.02, hz=0.2, hpitch=-4, cpitch=-8, hdroll=8, hdyaw=8, hdpitch=-6,
        ro=0.3, ru=0.2, rf=0.52, relb=45, relbz=0.2,
        lo=0.84, lu=-0.36, lf=-0.1, lelb=30, lelbz=0.6,
        lgf=0.3, rgf=-0.12, rgp=16,
    ), r=FUDA_TATE, l=SOTO_SHITA)
    r_hiza = M(P(
        tachi, hyaw=-6, cyaw=0, hx=0.0, hroll=0, hdroll=0, hdyaw=0, hy=-0.56, hz=0.12, hpitch=16, cpitch=14, hdpitch=16,
        ro=0.12, ru=-0.5, rf=0.6, relb=40, relbz=0.0,
        lo=0.2, lu=-0.84, lf=0.3, lelb=30, lelbz=0.0,
        lgf=0.34, rgf=-0.34, rgp=64, lgy=4, rgy=10,
    ), r=((0, 0.5, 0.86), (-0.9, 0, 0.3)), l=((0, -1, 0.3), (-1, 0, 0)))
    kyubi = Clip("UkaKyubi", 4.1, [
        K(0.0, tachi),
        K(0.22, r_in),
        K(0.55, r_shizumu),
        K(0.8, r_hiraku),
        K(1.05, r_kakage),
        K(1.28, r_kakage, hy=0.01, cpitch=-15, ru=0.73, lu=0.73, lgp=30, rgp=30),
        K(1.4, r_migi),
        K(1.6, r_migi, hy=-0.1, hz=0.14, ro=0.3, ru=-0.5, rf=0.5, relb=40),
        K(1.75, r_hidari),
        K(1.93, r_ryote_ue),
        K(2.1, r_tataki),
        K(2.22, r_tataki, hy=-0.38, ru=-0.46, lu=-0.46),
        K(2.55, r_tataki, hy=-0.34, hpitch=20),
        K(2.85, r_kime),
        K(3.15, r_kime, hy=-0.03),
        K(3.4, r_hiza),
        K(3.7, r_hiza, hy=-0.58, cpitch=18, hdpitch=20),
        K(3.9, r_hiza, hy=-0.5, cpitch=10, hdpitch=8),
        K(4.1, tachi),
    ], utsu=[1.4, 1.75, 2.1], fps=20, memo="宇迦の乱舞（UkaKyubi）。九尾の焔。両手で印を結んで深く沈み、伸び上がりながら両腕を左右へ開いて頭の上へ掲げ、右腕・左腕・両腕の順に踏み込みながら前へ振り下ろす。護符を頬の横へ戻して決め、片膝で息を整える")

    return [fudauchi, nimai, kitsunebi, homuraogi, kyubi, kamae(tachi, "宇迦の構え。左足を前にした半身で軽く立ち、護符を右の頬の横に立てて面を相手へ見せる。左手は前へ低く差し出す。首を少しかしげる", length=3.0, iki=0.01, mune=1.2, naka=dict(hdroll=7))]
