"""鉄砲の組（#403。飛び道具の欄のある部隊の下忍の個体）の動きのキー。hito_clips.py の HEI が読む。

Meshy のクリップが取れるまでの仮の動き。構え（Kamae）・狙う（Nerai）・撃つ（Utsu）・込め直し（Komenaoshi）の 4 つを、
下忍の体のリグ（4 クランとも同じ骨。genin_saika.glb）で解いて src/shared/HeiKumiTeppo.luau に書く。公開もアップロードもしない。

鉄砲（assets/weapons/Teppo.model.json）は右手の続きに持つ（Buki.luau の boneMigi の Teppo。筒の先 = 指の向き、鉄砲の上 =
親指の向き、鉄砲は掌の側）。左手は台の下を支える。足は 4 つとも同じ半身（左足が前）で、動きの間に滑らない。

- 構え: 鉄砲を腰の前に斜めに持つ（筒の先は前の上の左）。息の上下だけのくり返し
- 狙う: 構えから 0.4 秒で頬の高さへ上げ、筒を正面へ水平に向けて止まる（終わりの姿で止まる。狙う秒が延びても同じ）
- 撃つ: 狙った姿から 0.06 秒で後ろへ跳ね（筒の先が上がり、胸が反る）、狙った姿へ戻ってから鉄砲を下ろし始める
- 込め直し: 鉄砲を体の前に立て、左手を腰の袋へやり、筒の先へ運び（火薬と玉）、筒に沿って 3 回突き（さく杖）、
  台へ戻して構えへ。右手は鉄砲を持ったまま（鉄砲は右手に付いている）
"""

from hito import DEFAULTS, Clip, K, P
from rig import add, cross, dot, length, mul, norm, qrot, sub

# 下忍の体の 1 スタッド（GLB の長さ）。型紙（assets/karada/Genin*.rbxmx）の骨は GLB の長さのままで、取り込み縮尺
# （Attribute の ImportScale）が 1/34、下忍の体の倍率（Config.luau の Genin 節の Scale）が 1
STUD = 34.0
# 右手の骨から見た、親指の向きと掌の向く向き（Buki.luau の MIGI_OYAYUBI・MIGI_HIRA を GLB の向きへ直したもの）
OYA = (0.7071, 0.0, 0.7071)
HIRA = (-0.7071, 0.0, 0.7071)
# 鉄砲の握り（Buki.luau の boneMigi の Teppo の ichi と、モデルの Grip の位置）: 手首から指の向きへ ICHI、掌の側へ ATSUMI
ICHI = 0.4 * STUD
ATSUMI = 0.11 * STUD
# 握りから筒の先までと、握りから台尻まで（モデルの寸法）
SAKI = 2.1 * STUD
SHIRI = 0.5 * STUD
# 左手が台を支える所（握りから筒の先の側へ）と、台の下へ下げる長さ、掌の中心が手首から離れる長さ
SOE = 0.65 * STUD
SOE_SHITA = 0.16 * STUD
TE_NAKA = 0.3 * STUD
# 右の手首を親指の側・小指の側へ傾ける角度の上限（度）。鉄砲の上が親指の向きなので、筒の上下はこの傾きで決まる。指の骨の無い
# 手なので、hito.py の mukeru の 35 度より広く取る
WS_MAX = 55.0


def _c(pose):
    c = dict(DEFAULTS)
    c.update(pose)
    return c


def ju(h, pose):
    """姿 pose の鉄砲の、握りの位置・筒の先の向き・上の向き（世界。体の前が +Z、左が +X、上が +Y）"""
    world, pos, _ = h.pose(_c(pose))
    q = world["RightHand"]
    saki = qrot(q, (0.0, 1.0, 0.0))
    ue = qrot(q, OYA)
    hira = qrot(q, HIRA)
    nigiri = add(add(pos["RightHand"], mul(saki, ICHI)), mul(hira, ATSUMI))
    return nigiri, saki, ue


def oku(h, pose, side, ten):
    """姿 pose の手首（side は Left か Right）を、世界の点 ten に置いた値の表。届かなければ腕を伸ばした所で止まる"""
    pre, sign = ("l", 1.0) if side == "Left" else ("r", -1.0)
    out = dict(pose)
    a = h.arm[side]
    for _ in range(6):
        _, pos, _ = h.pose(_c(out))
        d = mul(sub(ten, pos[f"{side}Arm"]), 1.0 / a)
        n = length(d)
        if n > 0.985:
            d = mul(d, 0.985 / n)
        out[pre + "o"], out[pre + "u"], out[pre + "f"] = sign * d[0], d[1], d[2]
    return out


def motsu(h, pose, nigiri, saki, ue=(0.0, 1.0, 0.0)):
    """右手で鉄砲を持つ姿。握りを世界の点 nigiri に置き、筒の先を世界の向き saki へ、鉄砲の上を ue の側へ向ける。
    ねじりと手首の角度を探し、握りが点に来るよう手首を置き直す（2 回くり返す）"""
    saki = norm(saki)
    ue = norm(sub(ue, mul(saki, dot(ue, saki))))
    out = dict(pose)

    def zure(tw, wf, ws):
        c = dict(out)
        c["rtw"], c["rwf"], c["rws"] = tw, wf, ws
        _, s, u = ju(h, c)
        return 2.0 * (1.0 - dot(s, saki)) + (1.0 - dot(u, ue)) + 1e-5 * (abs(tw) + 2 * abs(wf) + 2 * abs(ws))

    for _ in range(2):
        # 手首の位置: 握りから、指の向きと掌の向きの分を戻す（今の手の向きで）
        n0, s0, _ = ju(h, out)
        _, pos, _ = h.pose(_c(out))
        out = oku(h, out, "Right", add(pos["RightHand"], sub(nigiri, n0)))
        best = None
        for tw in range(-150, 151, 30):
            for wf in range(-70, 71, 35):
                for ws in (-30, 0, 30):
                    e = zure(tw, wf, ws)
                    if best is None or e < best[0]:
                        best = (e, tw, wf, ws)
        step = (15.0, 17.0, 15.0)
        for _ in range(5):
            _, tw0, wf0, ws0 = best
            for dt in (-step[0], 0.0, step[0]):
                for df in (-step[1], 0.0, step[1]):
                    for ds in (-step[2], 0.0, step[2]):
                        tw = max(-160.0, min(160.0, tw0 + dt))
                        wf = max(-85.0, min(85.0, wf0 + df))
                        ws = max(-WS_MAX, min(WS_MAX, ws0 + ds))
                        e = zure(tw, wf, ws)
                        if e < best[0]:
                            best = (e, tw, wf, ws)
            step = (step[0] / 2, step[1] / 2, step[2] / 2)
        out["rtw"], out["rwf"], out["rws"] = round(best[1], 1), round(best[2], 1), round(best[3], 1)
    n0, _, _ = ju(h, out)
    _, pos, _ = h.pose(_c(out))
    out = oku(h, out, "Right", add(pos["RightHand"], sub(nigiri, n0)))
    for key in ("ro", "ru", "rf"):
        out[key] = round(out[key], 3)
    return out


def soeru(h, pose, wari=None, shita=SOE_SHITA):
    """左手を鉄砲に添えた姿。wari は握りから筒の先までの割合（省くと台を支える所 SOE）、shita は鉄砲の下へ下げる長さ。
    左手の向き（ねじり ltw・手首 lwf・lws）は pose に書いた値のまま（手の向きを姿ごとに解くと、近い姿の間で手首が裏返る）"""
    nigiri, saki, ue = ju(h, pose)
    saki_made = SOE if wari is None else SAKI * wari
    out = dict(pose)
    for _ in range(2):
        world, _, _ = h.pose(_c(out))
        yubi = qrot(world["LeftHand"], (0.0, 1.0, 0.0))
        ten = sub(sub(add(nigiri, mul(saki, saki_made)), mul(ue, shita)), mul(yubi, TE_NAKA))
        out = oku(h, out, "Left", ten)
    for key in ("lo", "lu", "lf"):
        out[key] = round(out[key], 3)
    return out


def e_no_sen(pos, world):
    """棒人形の下見（hito_e.py の sheet）に足す線: 鉄砲の台（茶）と筒（黒）"""
    q = world["RightHand"]
    saki = qrot(q, (0.0, 1.0, 0.0))
    ue = qrot(q, OYA)
    hira = qrot(q, HIRA)
    nigiri = add(add(pos["RightHand"], mul(saki, ICHI)), mul(hira, ATSUMI))
    shiri = sub(nigiri, mul(saki, SHIRI))
    dai = add(nigiri, mul(saki, 1.5 * STUD))
    tsutsu0 = add(sub(nigiri, mul(saki, 0.2 * STUD)), mul(ue, 0.16 * STUD))
    tsutsu1 = add(add(nigiri, mul(saki, SAKI)), mul(ue, 0.16 * STUD))
    return [(shiri, dai, "#8a5a2b", 7), (tsutsu0, tsutsu1, "#222222", 4)]


def teppo(h, kakunin=None):
    # 半身（左足が前、右足を引いて外へ開く）。腰と胸を右へ回し、顔は正面
    ashi = dict(lgf=0.26, lgo=0.04, lgy=4, rgf=-0.2, rgo=0.14, rgy=52)
    dodai = dict(ashi, hy=-0.05, hz=0.02, hyaw=-22, cyaw=-22)
    # 左手の向き。台を下から支える手（掌を上へ回す。指は前腕の続き）と、筒の口へ運ぶ・筒に沿って突く手（掌を体の内へ）
    shita_te = dict(ltw=105, lwf=10, lws=0)
    kuchi_te = dict(ltw=40, lwf=-25, lws=0)

    # ----- 構え（Kamae）: 鉄砲を腰の前に斜めに持つ -----
    kamae0 = motsu(h, dict(dodai, relb=40, relbz=0.5, hdpitch=2), (-12.0, 70.0, 9.0), (0.36, 0.5, 0.79))
    kamae0 = soeru(h, dict(kamae0, lelb=50, lelbz=0.2, **shita_te))
    kamae = Clip("Kamae", 3.2, [
        K(0.0, kamae0),
        K(1.6, kamae0, hy=kamae0["hy"] - 0.012, cpitch=1.5),
        K(3.2, kamae0),
    ], loop=True, fps=10, memo="鉄砲の組の構え。左足を前にした半身で、鉄砲を腰の前に斜めに持つ（筒の先は前の上の左、左手は台の下）。息の上下だけ")

    # ----- 狙う（Nerai）: 頬の高さへ上げて筒を正面へ -----
    nerai0 = motsu(
        h,
        dict(ashi, hy=-0.07, hz=0.05, hyaw=-26, cyaw=-26, cpitch=4, hdroll=-6, hdpitch=3, relb=78, relbz=0.2),
        (-7.5, 105.0, 17.0),
        (0.0, 0.0, 1.0),
    )
    nerai0 = soeru(h, dict(nerai0, lelb=20, lelbz=0.1, **shita_te))
    nerai1 = P(nerai0, hy=nerai0["hy"] - 0.008)  # 狙い終わりの姿（撃つ姿の始め）
    nerai = Clip("Nerai", 1.2, [
        K(0.0, kamae0),
        K(0.4, nerai0),
        K(1.2, nerai1),
    ], fps=20, memo="鉄砲の組の狙う姿。構えから 0.4 秒で鉄砲を頬の高さへ上げ、筒を正面へ水平に向けて止まる（左手は台の下、右の肘を外へ張る）")

    # ----- 撃つ（Utsu）: 後ろへ跳ねて、狙った姿へ戻り、鉄砲を下ろし始める -----
    hane = motsu(
        h,
        dict(nerai0, hz=-0.01, cpitch=-5, hdpitch=-3, hy=-0.05),
        (-7.5, 107.5, 12.5),
        (0.0, 0.2, 0.98),
    )
    hane = soeru(h, hane)
    orosu = motsu(h, dict(dodai, relb=55, relbz=0.4, hdpitch=4), (-10.0, 84.0, 12.0), (0.2, 0.32, 0.93))
    orosu = soeru(h, dict(orosu, lelb=40, lelbz=0.2, **shita_te))
    utsu = Clip("Utsu", 0.5, [
        K(0.0, nerai1),
        K(0.06, hane),
        K(0.24, nerai0, hy=nerai0["hy"] + 0.01),
        K(0.5, orosu),
    ], utsu=0.0, fps=30, memo="鉄砲の組の撃つ姿。狙った姿から 0.06 秒で後ろへ跳ね（筒の先が上がり胸が反る）、狙った姿へ戻ってから鉄砲を下ろし始める")

    # ----- 込め直し（Komenaoshi）: 鉄砲を体の前に斜めに立て、左手で火薬と玉を込めて突く -----
    # 握りから筒の先までは腕の長さの 1.85 倍あり、まっすぐ立てると左手が筒の先に届かない。右手を右の腰に置き、筒の先を
    # 左の上へ向けて体の前に斜めに渡すと、筒の先が左の肩の前に来て左手が届く
    tate_dodai = dict(ashi, hy=-0.08, hz=0.03, hyaw=-12, cyaw=-10, cpitch=6, hdpitch=10, hdyaw=14, relb=30, relbz=0.8)
    tate = motsu(h, tate_dodai, (-13.0, 64.0, 8.0), (0.72, 0.62, 0.3))
    sasae = soeru(h, dict(tate, lelb=40, lelbz=0.2, **shita_te))  # 立てた鉄砲の台を支える
    fukuro = h.mukeru(
        oku(h, dict(tate, lelb=55, lelbz=0.6, hdyaw=20, hdpitch=16), "Left", (19.0, 64.0, 5.0)),
        l=((-0.3, -0.85, 0.4), (-1.0, 0.0, 0.0)),
    )  # 左手を腰の袋へ
    saki_te = soeru(h, dict(tate, lelb=50, lelbz=0.0, **kuchi_te), wari=0.87, shita=-0.1 * STUD)  # 筒の口へ
    tsuki_ue = soeru(h, dict(tate, lelb=50, lelbz=0.0, **kuchi_te), wari=0.88, shita=-0.1 * STUD)
    tsuki_shita = soeru(h, dict(tate, lelb=50, lelbz=0.0, hy=tate["hy"] - 0.015, **kuchi_te), wari=0.58, shita=-0.1 * STUD)
    komenaoshi = Clip("Komenaoshi", 3.0, [
        K(0.0, orosu),
        K(0.35, sasae),
        K(0.7, fukuro),
        K(0.85, fukuro),
        K(1.15, saki_te),
        K(1.4, saki_te, hy=tate["hy"] - 0.01),
        K(1.55, tsuki_ue),
        K(1.7, tsuki_shita),
        K(1.85, tsuki_ue),
        K(2.0, tsuki_shita),
        K(2.15, tsuki_ue),
        K(2.3, tsuki_shita),
        K(2.65, sasae),
        K(3.0, kamae0),
    ], fps=15, memo="鉄砲の組の込め直し。鉄砲を体の前に斜めに立て（筒の先は左の上）、左手を腰の袋へやり、筒の口へ運び、筒に沿って 3 回突いて、台へ戻して構えへ")

    if kakunin is not None:
        # 解いた姿の鉄砲の向きと、左手の届き具合（確かめ用）
        for mei, pose in (("kamae", kamae0), ("nerai", nerai0), ("hane", hane), ("orosu", orosu), ("tate", tate),
                          ("sasae", sasae), ("fukuro", fukuro), ("saki_te", saki_te), ("tsuki_ue", tsuki_ue),
                          ("tsuki_shita", tsuki_shita)):
            n, s_, u = ju(h, pose)
            c = _c(pose)
            l = (c["lo"] ** 2 + c["lu"] ** 2 + c["lf"] ** 2) ** 0.5
            r = (c["ro"] ** 2 + c["ru"] ** 2 + c["rf"] ** 2) ** 0.5
            kakunin.append((mei, tuple(round(x, 1) for x in n), tuple(round(x, 2) for x in s_), tuple(round(x, 2) for x in u),
                            round(r, 2), round(l, 2), pose["rtw"], pose["rwf"], pose["rws"]))

    return [kamae, nerai, utsu, komenaoshi]
