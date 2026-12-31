"""紫苑（伊賀・両手の鉤爪・人見知り。#193・#209）の動きのキー（#602）。hito_clips.py の HITO から呼ばれる。

わいへい 2026-12-22「通常は右薙、左薙、クロスして薙ぎみたいに。チャージの回転はそのままでいいが、もっと手足を伸ばして躍動感出そか。
全体的に縮こまってるので手足伸ばして躍動感よくやってね」。前の版（#207・#209）は、背を丸めて両手を胸に畳んだ構えから毎回始まって
毎回そこへ戻り、足は揃ったまま滑っていた。

- 腕は振りかぶり・当たり・振り抜きのどれでも伸ばし切る（肩から手首が腕の長さの 0.93 以上）。振らない側の腕も、前へ突き出すか後ろへ
  投げ出して、両手と両足が離れた大きな形にする
- 通常は段ごとに足と手を左右で替え、構えへ戻さずにつなぐ（tsunagu）。1 段目は高い所から低い所へ、2 段目は低い所から胸の高さへ抜く
- 爪は両手の甲にある（Buki.luau の Kagizume。爪の伸びる向き = 指の向き）。水平に薙ぐ間は親指を上へ向け、3 本の爪跡を縦に並べる
- 肘は下へ向ける。水平に伸ばした腕で外へ向けると、腕が真横を通る所で肘が 1 コマで裏返る
- 顔を少し伏せてそらすのは構え（Kamae）だけに残す（人見知り）
- 秒は Config.luau の Kata 節の MikataKojin の KariShion（動きの長さ = 予兆 + 判定 + 後隙、utsu = 判定の時刻）
"""

from hito import K, P, Clip
from hito_clips import furi_no_karada, kamae, mawaru
from hito_fumikomi import SUSUMI, aida, fumikomu, saigo

# 伸ばす腕の、肩から手首までの長さ（腕の長さの比。1 だと肘の向きが決まらない）
NOBASU = 0.985
# 踏み込みの距離（Config.luau の Fumikomi）÷ 脚の長さ（スタッド）
ASHI_STUD = 1.94


def nobasu(pose):
    """姿 pose の腕のうち、伸ばすつもりで書いた腕（0.92 以上）を NOBASU の長さにそろえる"""
    out = dict(pose)
    for pre in "rl":
        nagasa = sum(out[pre + c] ** 2 for c in "ouf") ** 0.5
        if nagasa > 0.92:
            for c in "ouf":
                out[pre + c] *= NOBASU / nagasa
    return out


def shion(h):
    def M(pose, **te):
        return h.mukeru(nobasu(pose), **te)

    # 手の向き（爪の先の向き, 掌の向く向き）。o 外・u 上・f 前
    yoko = ((1, 0.05, 0), (0, 0, 1))  # 横へ伸ばした爪（掌は前 = これから薙ぐ向き）
    mae = ((0, 0, 1), (-1, 0, 0))  # 前へ伸ばした爪（掌は内 = 薙ぐ向き）
    uchi = ((-0.75, 0, 0.66), (-0.66, 0, -0.75))  # 体の前を横切って抜いた爪
    ushiro = ((0.8, 0, -0.6), (0.2, -0.95, 0))  # 後ろへ投げ出した爪

    # 立ち: 足を前後と左右に開いて膝をゆるめ、両の爪を外の前へ低く構える。顔だけを少し伏せてそらす
    tachi = M(dict(
        hy=-0.12, hyaw=-14, hpitch=6, cpitch=4, hdpitch=8, hdyaw=-8, hdroll=-3,
        lgo=0.08, rgo=0.12, lgf=0.16, rgf=-0.2, lgy=6, rgy=22, rgp=12,
        ro=0.62, ru=-0.55, rf=0.3, relb=25, relbz=0.25,
        lo=0.42, lu=-0.42, lf=0.66, lelb=25, lelbz=0.25,
    ), r=((0.5, -0.45, 0.74), (-0.4, -0.85, -0.3)), l=((0.15, -0.2, 0.97), (-0.3, -0.93, -0.2)))
    sugu = P(tachi, hyaw=0, hdyaw=0, hdroll=0, hdpitch=-2)
    hiraku = dict(lgo=0.1, rgo=0.1)
    kuse = dict(shizumi=1.15, katamuki=1.0, kaeshi=1.3, mae=0.5, takasa=0.15)
    f1, f15 = 1.0 / ASHI_STUD, 1.5 / ASHI_STUD

    # ----- 通常 1 段目（ShionKaki。0.6 秒、0.3 で当たる）右薙 -----
    # 左の爪を相手へ突き出し、右腕を右の後ろの高い所へ伸ばし切って引く。左足を踏み込み、右の爪で右から左へ水平に薙ぎ、左の低い所へ
    # 抜く。左腕は入れ替わりに後ろへ投げ出す
    mk, ma, mn = furi_no_karada(sugu, 1, "l", fumu=0.26, shizumi=0.12, nobi=0.04)
    m_kaburi = M(P(mk, **hiraku, ro=0.8, ru=0.42, rf=-0.32, relb=25, relbz=0.25, lo=0.05, lu=0.02, lf=0.96, lelb=25, lelbz=0.25), r=yoko, l=mae)
    m_ataru = M(P(ma, **hiraku, ro=0.1, ru=0.02, rf=0.97, relb=25, relbz=0.25, lo=0.78, lu=0.0, lf=-0.5, lelb=25, lelbz=0.25), r=mae, l=ushiro)
    m_nuki = M(P(mn, **hiraku, ro=-0.68, ru=-0.2, rf=0.64, relb=25, relbz=0.25, lo=0.8, lu=0.18, lf=-0.5, lelb=25, lelbz=0.25), r=uchi, l=ushiro)
    migi = fumikomu("ShionKaki", 0.6, 0.3, tachi, m_kaburi, m_ataru, m_nuki, "l", susumu=f1, kuse=kuse, furi=(0.17, 0.46), memo="紫苑の通常 1 段目（ShionKaki）。右薙。左の爪を相手へ突き出して右腕を右の後ろの高い所へ伸ばし、左足を踏み込んで右の爪で右から左へ水平に薙ぎ、左の低い所へ抜く", tsunagu=True)

    # ----- 通常 2 段目（ShionKaeshi。0.6 秒、0.3 で当たる）左薙 -----
    # 後ろへ投げ出した左腕をそのまま低い所の振りかぶりに使い、右足を踏み込んで左の爪で左から右へ薙ぎ上げ、胸の高さで右へ抜く（それより上げると手が口もとに重なる）。
    # 右腕は入れ替わりに後ろへ投げ出す
    hk, ha, hn = furi_no_karada(sugu, -1, "r", fumu=0.26, shizumi=0.12, nobi=0.0)
    h_kaburi = M(P(hk, **hiraku, lo=0.82, lu=-0.4, lf=-0.34, lelb=25, lelbz=0.25, ro=0.02, ru=0.0, rf=0.96, relb=25, relbz=0.25), l=yoko, r=mae)
    h_ataru = M(P(ha, **hiraku, lo=0.1, lu=-0.1, lf=0.97, lelb=25, lelbz=0.25, ro=0.78, ru=0.0, rf=-0.5, relb=25, relbz=0.25), l=mae, r=ushiro)
    h_nuki = M(P(hn, **hiraku, lo=-0.6, lu=0.08, lf=0.76, lelb=25, lelbz=0.25, ro=0.8, ru=-0.2, rf=-0.48, relb=25, relbz=0.25), l=uchi, r=ushiro)
    hidari = fumikomu("ShionKaeshi", 0.6, 0.3, tachi, h_kaburi, h_ataru, h_nuki, "r", muki=-1, susumu=f1, kuse=kuse, furi=(0.17, 0.46), memo="紫苑の通常 2 段目（ShionKaeshi）。左薙。後ろへ投げ出した左腕を低く引き、右足を踏み込んで左の爪で左から右へ薙ぎ上げ、右へ抜く", mae=migi, tsunagu=True)
    # 振る手が左なので、遅れて付いてくる腕は右
    hidari.lag = dict(hidari.lag, left=0.0, right=0.03)

    # ----- 通常 3 段目（ShionKosa。1.0 秒、0.4 で当たる）交差の薙ぎ -----
    # 低く沈んで両腕を胸の前で深く交差させ（右の爪は左へ、左の爪は右へ）、左の膝を高く上げて溜める。大きく踏み込みながら体を起こし、
    # 両の爪を同時に左右へ薙ぎ開く。胸を張り、両腕と後ろ脚を伸ばし切った大の字を残す
    hajime = saigo(hidari)
    s_l, s_r = hajime["lgf"], hajime["rgf"]
    l1, r1 = 0.55 + f15, -0.36 + f15
    muki_r = ((-0.8, 0.0, 0.6), (-0.6, 0, -0.8))
    k_kosa = M(P(
        sugu, hy=-0.34, hz=0.02, hyaw=-8, cyaw=-10, hpitch=20, cpitch=16, hdpitch=-4,
        ro=-0.5, ru=-0.14, rf=0.74, relb=25, relbz=0.25,
        lo=-0.5, lu=0.02, lf=0.76, lelb=25, lelbz=0.25,
    ), r=muki_r, l=muki_r)
    k_ataru = M(P(
        sugu, hy=-0.2, hz=0.28, hyaw=4, cyaw=4, hpitch=4, cpitch=-4, hdpitch=-4,
        ro=0.42, ru=0.06, rf=0.87, relb=25, relbz=0.25,
        lo=0.42, lu=0.06, lf=0.87, lelb=25, lelbz=0.25,
    ), r=((0.45, 0, 0.9), (-0.9, 0, 0.45)), l=((0.45, 0, 0.9), (-0.9, 0, 0.45)))
    k_hiraki = M(P(
        k_ataru, hy=-0.26, hz=0.3, hyaw=6, cyaw=8, hpitch=0, cpitch=-14, hdpitch=-6,
        ro=0.95, ru=0.16, rf=-0.12, relb=25, relbz=0.25,
        lo=0.95, lu=0.16, lf=-0.12, lelb=25, lelbz=0.25,
    ), r=((1, 0.1, -0.05), (0, 0, 1)), l=((1, 0.1, -0.05), (0, 0, 1)))
    k_sugi = P(k_hiraki, hy=-0.3, cpitch=-18, hdpitch=-8, ro=0.88, ru=0.26, rf=-0.36, lo=0.88, lu=0.26, lf=-0.36)

    def ashi(l, r, lu=0.0, ru_=0.0, lp=0.0, rp=0.0, lo=0.24, ro=0.24):
        return dict(lgf=l, rgf=r, lgu=lu, rgu=ru_, lgp=lp, rgp=rp, lgo=lo, rgo=ro, lgy=8, rgy=20)

    m_l, m_r = tachi["lgf"] + f15, tachi["rgf"] + f15  # 構えへ戻った時の足
    kosa = Clip("ShionKosa", 1.0, [
        K(0.0, hajime),
        K(0.12, aida(hajime, k_kosa, 0.7, 0.6, 0.55, False), **ashi(s_l + 0.1, s_r, lu=0.08, lp=30, rp=0, lo=0.1, ro=0.1)),
        K(0.22, k_kosa, **ashi(0.08, s_r - 0.02, lu=0.3, lp=34, rp=0, lo=0.1, ro=0.1)),
        K(0.3, k_kosa, hy=-0.38, cyaw=-13, hz=0.04, **ashi(0.2, s_r - 0.02, lu=0.34, lp=20, rp=18, lo=0.14, ro=0.1)),
        K(0.35, aida(k_kosa, k_ataru, 0.7, 0.5, 0.35, True), **ashi(0.2 + (l1 - 0.2) * 0.6, s_r - 0.02, lu=0.2, lp=0, rp=40, lo=0.2, ro=0.1)),
        K(0.4, k_ataru, **ashi(l1, s_r + 0.08, lu=0.01, ru_=0.05, rp=52, ro=0.17)),
        K(0.46, k_hiraki, **ashi(l1, r1, rp=46)),
        K(0.54, k_sugi, **ashi(l1, r1, rp=46)),
        K(0.66, k_sugi, hy=-0.27, ru=0.22, lu=0.22, cpitch=-15, **ashi(l1, r1, rp=44)),
        K(0.78, k_sugi, hy=-0.29, ru=0.18, lu=0.2, cpitch=-13, hdpitch=-4, **ashi(l1, r1, rp=44)),
        K(0.84, aida(k_sugi, tachi, 0.3, 0.3, 0.25, False), **ashi((l1 + m_l) / 2, r1, lu=0.1, lp=10, rp=36, lo=0.16)),
        K(0.9, aida(k_sugi, tachi, 0.65, 0.65, 0.6, False), **ashi(m_l, r1, rp=30, lo=0.08)),
        K(0.95, aida(k_sugi, tachi, 0.88, 0.88, 0.85, False), **ashi(m_l, (r1 + m_r) / 2, ru_=0.08, rp=22, lo=0.08, ro=0.18)),
        K(1.0, tachi, lgf=m_l, rgf=m_r),
    ], utsu=0.4, fps=60, furi=(0.31, 0.6), lag=dict(hips=-0.02, chest=-0.01, head=0.02),
        adv=(0.4 + SUSUMI[0], 0.4 + SUSUMI[1], f15),
        memo="紫苑の通常 3 段目（ShionKosa）。交差の薙ぎ。低く沈んで両腕を胸の前で交差させ、左の膝を上げて溜め、大きく踏み込んで両の爪を同時に左右へ薙ぎ開き、両腕と後ろ脚を伸ばし切った姿を残す")

    # ----- チャージ（ShionAzami。1.25 秒、0.55 で当たる）野アザミ -----
    # 流れと秒は前の版のまま（跳ぶ → 掻き下ろす → ひと回り）。沈む姿は両腕を後ろへ翼のように伸ばし、跳ぶ間は脚を前後へ大きく割って
    # 両の爪を頭の上へ伸ばし、深く踏み割って前へ掻き下ろす。そこから跳ね起き、両腕と右脚を伸ばし切ってひと回りし、足を開いて着地する
    a_shizumi = M(P(
        sugu, hy=-0.4, hz=-0.04, hpitch=30, cpitch=14, hdpitch=-8,
        ro=0.55, ru=-0.15, rf=-0.78, relb=25, relbz=0.25,
        lo=0.55, lu=-0.15, lf=-0.78, lelb=25, lelbz=0.25,
        lgo=0.1, rgo=0.12, lgf=0.2, rgf=-0.26, rgp=36, lgp=6,
    ), r=((0.5, -0.1, -0.85), (0, -1, 0)), l=((0.5, -0.1, -0.85), (0, -1, 0)))
    ue = ((0.35, 0.93, 0.1), (0, -0.1, 1))
    a_tobu = M(P(
        sugu, hy=0.54, hz=0.14, hpitch=-8, cpitch=-18, hdpitch=-4,
        ro=0.42, ru=0.86, rf=-0.06, relb=40, relbz=0.8,
        lo=0.42, lu=0.86, lf=-0.06, lelb=40, lelbz=0.8,
        lgo=0.06, rgo=0.08, lgf=0.58, lgu=0.76, lgp=10, rgf=-0.64, rgu=0.72, rgp=70, rgy=10,
    ), r=ue, l=ue)
    shita = ((0.15, -0.62, 0.77), (0, -0.77, -0.62))
    a_orosu = M(P(
        sugu, hy=-0.42, hz=0.14, hpitch=26, cpitch=16, hdpitch=-6,
        ro=0.22, ru=-0.5, rf=0.8, relb=25, relbz=0.25,
        lo=0.22, lu=-0.5, lf=0.8, lelb=25, lelbz=0.25,
        lgo=0.16, rgo=0.2, lgf=0.5, rgf=-0.42, rgp=48, rgy=16, lgy=6,
    ), r=shita, l=shita)
    # 掻き下ろした爪を左右へ開きながら、回る力を溜める
    a_tame = M(P(
        a_orosu, hy=-0.44, hyaw=-10, cyaw=-22, hpitch=18, cpitch=8,
        ro=0.86, ru=-0.4, rf=0.12, relb=25, relbz=0.25,
        lo=0.4, lu=-0.36, lf=0.8, lelb=25, lelbz=0.25,
    ), r=((0.88, -0.4, 0.2), (0.1, -0.3, 0.95)), l=((0.4, -0.3, 0.86), (-0.86, 0, 0.4)))

    def a_mawaru(spin, takasa, ude, ashi_u):
        # 回る姿。両腕を左右へ伸ばし切り（右を ude だけ上、左を同じだけ下）、右脚を横へ伸ばして振り回す。左脚は軸で、地面から少し浮く
        soto = (1.0 - ude * ude - 0.1 * 0.1) ** 0.5 * 0.97
        return M(P(
            sugu, hy=takasa, hz=0.0, hpitch=4, cpitch=-6, croll=-8, hroll=-10, hdpitch=-2, spin=spin,
            ro=soto, ru=ude, rf=0.1, relb=25, relbz=0.25,
            lo=soto, lu=-ude, lf=0.1, lelb=25, lelbz=0.25,
            lgo=-0.18, lgf=-0.04, lgu=0.14, lgp=46, lgy=0,
            rgo=0.7, rgf=-0.12, rgu=ashi_u, rgp=50, rgy=40,
        ), r=((soto, ude, 0.1), (0, 0, 1)), l=((soto, -ude, 0.1), (0, 0, 1)))

    a_kime = M(P(
        sugu, hy=-0.36, hz=0.04, hyaw=10, cyaw=14, hpitch=8, cpitch=-6, croll=4, hdpitch=-6, spin=360,
        ro=0.86, ru=0.4, rf=-0.2, relb=25, relbz=0.25,
        lo=0.84, lu=-0.36, lf=0.3, lelb=25, lelbz=0.25,
        lgo=0.3, rgo=0.42, lgf=0.2, rgf=-0.2, lgy=24, rgy=34, rgp=20,
    ), r=((0.9, 0.42, -0.1), (0, -0.2, 0.97)), l=((0.9, -0.36, 0.3), (-0.1, -0.7, -0.7)))
    azami = Clip("ShionAzami", 1.25, [
        K(0.0, tachi),
        K(0.16, a_shizumi),
        K(0.27, a_shizumi, hy=-0.45, hpitch=34, ru=-0.05, lu=-0.05),
        K(0.42, a_tobu),
        K(0.55, a_orosu),
        K(0.63, a_tame),
        K(0.69, aida(a_tame, a_mawaru(0, 0.06, 0.28, 0.42), 0.55, 0.5, 0.4), spin=46, lgo=0.0, lgf=0.2, lgu=0.12, lgp=30, rgo=0.5, rgf=-0.3, rgu=0.2, rgp=50),
        K(0.8, a_mawaru(190, 0.06, 0.28, 0.42)),
        K(0.95, a_mawaru(352, 0.0, -0.24, 0.24), rgo=0.55, lgo=0.1, lgu=0.08),
        K(1.02, a_kime),
        K(1.11, a_kime, hy=-0.37, ru=0.385, lu=-0.37),
        K(1.15, aida(a_kime, mawaru(tachi, 360), 0.3, 0.3, 0.25, False), lgo=0.2, lgf=0.18, lgu=0.08, rgo=0.42, rgf=-0.2, rgu=0.0),
        K(1.19, aida(a_kime, mawaru(tachi, 360), 0.65, 0.65, 0.6, False), lgo=0.08, lgf=0.16, lgu=0.0, rgo=0.27, rgf=-0.2, rgu=0.09),
        K(1.25, mawaru(tachi, 360)),
    ], utsu=0.55, fps=60, furi=(0.4, 0.97), memo="紫苑のチャージ（ShionAzami）。野アザミ。両腕を後ろへ伸ばして沈み、脚を前後へ割って高く跳び、両の爪を頭の上から前へ掻き下ろして着地する。跳ね起きながら両腕と右脚を伸ばし切ってひと回りして周りを掻き払い、足を開いて着地して両の爪を広げた姿を残す")

    # ----- 無双乱舞（ShionRanbu。6.4 秒。2.0・2.8・3.6・4.4 で棘の花が咲く。#696）棘の花 -----
    # 高く跳んで両の爪を地面へ突き立て、低いまま力を送り込む（この間に蕾が外へ這う）。咲く拍ごとに、右・左・右と爪を地面から掻き
    # 上げてはまた突き立て、最後は両腕を胸の前で深く交差させてから、両の爪を天へ掻き上げて体を開く
    tsuki = ((0.05, -0.9, 0.42), (0, -0.42, -0.9))
    r_sasu = M(P(
        sugu, hy=-0.5, hz=0.06, hpitch=42, cpitch=20, hdpitch=-34,
        ro=0.24, ru=-0.72, rf=0.62, relb=30, relbz=0.25,
        lo=0.24, lu=-0.72, lf=0.62, lelb=30, lelbz=0.25,
        lgo=0.22, rgo=0.24, lgf=0.3, rgf=-0.4, rgp=48, rgy=20, lgy=14,
    ), r=tsuki, l=tsuki)

    def r_kaku(muki):
        # muki が 1 なら右の爪を外の上へ掻き上げる（左は突き立てたまま）。-1 で左右を替える
        ue_te = dict(o=0.7, u=0.66, f=0.18)
        shita_te = dict(o=0.24, u=-0.76, f=0.56)
        r_, l_ = (ue_te, shita_te) if muki > 0 else (shita_te, ue_te)
        te_ue, te_shita = ((0.7, 0.7, 0.05), (0.1, -0.1, 0.99)), tsuki
        return M(P(
            sugu, hy=-0.4, hz=0.08, hyaw=-10 * muki, cyaw=-26 * muki, hpitch=26, cpitch=6, croll=-10 * muki, hdyaw=16 * muki, hdpitch=-18,
            ro=r_["o"], ru=r_["u"], rf=r_["f"], relb=30, relbz=0.25,
            lo=l_["o"], lu=l_["u"], lf=l_["f"], lelb=30, lelbz=0.25,
            lgo=0.22, rgo=0.24, lgf=0.3, rgf=-0.4, rgp=48, rgy=20, lgy=14,
        ), r=te_ue if muki > 0 else te_shita, l=te_shita if muki > 0 else te_ue)

    r_kosa = M(P(
        k_kosa, hy=-0.5, hyaw=0, cyaw=0, hpitch=30, cpitch=22, hdpitch=-14,
        lgo=0.22, rgo=0.24, lgf=0.3, rgf=-0.4, rgp=48, rgy=20, lgy=14,
    ), r=muki_r, l=muki_r)
    r_hiraku = M(P(
        sugu, hy=-0.12, hz=0.1, hpitch=-4, cpitch=-20, hdpitch=-12,
        ro=0.66, ru=0.7, rf=0.06, relb=30, relbz=0.4,
        lo=0.66, lu=0.7, lf=0.06, lelb=30, lelbz=0.4,
        lgo=0.22, rgo=0.24, lgf=0.3, rgf=-0.4, rgp=30, rgy=24, lgy=14,
    ), r=((0.62, 0.78, 0.0), (0, 0, 1)), l=((0.62, 0.78, 0.0), (0, 0, 1)))
    ranbu = Clip("ShionRanbu", 6.4, [
        K(0.0, tachi),
        K(0.26, a_shizumi),
        K(0.42, a_shizumi, hy=-0.45, hpitch=34, ru=-0.05, lu=-0.05),
        K(0.64, a_tobu),
        K(0.76, a_tobu, hy=0.5, cpitch=-20),
        K(0.92, r_sasu),
        K(1.04, r_sasu, hy=-0.53, cpitch=23),
        K(1.5, r_sasu, hy=-0.49, cpitch=17, cyaw=5),
        K(1.84, r_sasu, hy=-0.54, cpitch=24, cyaw=-4),
        K(2.0, r_kaku(1)),
        K(2.2, r_kaku(1), hy=-0.38, ru=0.7),
        K(2.5, r_sasu, hy=-0.5),
        K(2.64, r_sasu, hy=-0.53),
        K(2.8, r_kaku(-1)),
        K(3.0, r_kaku(-1), hy=-0.38, lu=0.7),
        K(3.3, r_sasu, hy=-0.5),
        K(3.44, r_sasu, hy=-0.53),
        K(3.6, r_kaku(1)),
        K(3.78, r_kaku(1), hy=-0.38, ru=0.7),
        K(4.08, r_kosa),
        K(4.24, r_kosa, hy=-0.54, cpitch=25),
        K(4.4, r_hiraku),
        K(4.56, r_hiraku, hy=-0.08, cpitch=-24, ru=0.74, lu=0.74),
        K(5.2, r_hiraku, hy=-0.14, cpitch=-18, ru=0.68, lu=0.68),
        K(5.8, tachi, hy=-0.2, hdpitch=14, cpitch=8),
        K(6.4, tachi),
    ], utsu=[2.0, 2.8, 3.6, 4.4], fps=60, furi=(0.6, 4.7), memo="紫苑の乱舞（ShionRanbu）。棘の花。脚を割って高く跳び、両の爪を地面へ突き立てて力を送り込む。花の咲く拍ごとに右・左・右と爪を地面から掻き上げ、最後は両腕を胸の前で交差させてから天へ掻き上げて体を開く")

    # 単発の攻撃（Kogeki。0.9 秒、0.3 で当たる。型を出さない設定の時だけ）。1 段目と同じ右薙
    kogeki = Clip("Kogeki", 0.9, [
        K(0.0, tachi),
        K(0.17, m_kaburi),
        K(0.3, m_ataru),
        K(0.4, m_nuki),
        K(0.62, m_nuki, ru=-0.24),
        K(0.9, tachi),
    ], utsu=0.3, fps=30, furi=(0.17, 0.46), memo="紫苑の攻撃。左の爪を突き出して右腕を後ろへ伸ばし、踏み込んで右の爪で水平に薙ぐ")
    return [kogeki, migi, hidari, kosa, azami, ranbu, kamae(tachi, "紫苑の構え。足を開いて膝をゆるめ、両の鉤爪を外の前へ低く構え、顔を少し伏せてそらす", length=2.8, iki=0.014, naka=dict(hdyaw=-4, hdpitch=6, ru=-0.52, lu=-0.39))]
