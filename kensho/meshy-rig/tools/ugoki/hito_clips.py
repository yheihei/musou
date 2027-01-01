"""人物ごとの動き（#194）のキーと書き出し。伊賀2 の 7 人（咲耶・狐白・岩爺・令・結・餡音・紫苑）。

使い方（リポジトリの直下で）:
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py                      全員を解いて src/shared/Ugoki<人物>.luau を書く
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py <人物>...             その人物だけを書く（例 Oto）
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py Teppo                 兵の組（鉄砲の組。#403）を src/shared/HeiKumiTeppo.luau に書く
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py e <人物> <動き> <出力.png> [コマ数] [始め 終わり]   棒人形の下見（hito_e.py）
  python3 -I kensho/meshy-rig/tools/ugoki/hito_clips.py te <人物> <動き> <秒>...   その秒の手の向き（指・掌）を出す

リグは ~/musou-work/characters/<id>/rig.rigged_character_glb.glb（狐白の体は咲耶の体の写しなので咲耶のリグ）。
動きの根拠（人物ごとの公式の設定と解釈の資料）は docs/jinbutsu-ugoki.md。秒は Config.luau の型と付いてくる人物の攻撃に合わせる
（src/shared/Ugoki.spec.luau が確かめる）。公開もアップロードもしない。
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from hito import BONES, FPS, Clip, Hito, K, P, bake  # noqa: E402
from rig import Rig  # noqa: E402

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", ".."))
CHARA = os.path.expanduser("~/musou-work/characters")
RIG_OF = {
    "Sakuya": "sakuya",
    "Kohaku": "sakuya",
    "Ganzi": "ganzi",
    "Rei": "rei",
    "Yui": "yui",
    "Anne": "anne",
    "Shion": "shion",
    # 伊賀3 の甲賀の敵将 5 人（#294〜#298）。キーは人物ごとの別のファイル（下の KOGA）
    "Oto": "oto",
    "Uka": "uka",
    "Oen": "oen",
    "Konga": "konga",
    "Izuna": "izuna",
    # 伊賀4 の雑賀の敵将（#463）。キーは人物ごとの別のファイル（下の IGA4）
    "Nagisa": "nagisa",
    "Ichiya": "ichiya",
    "Kuon": "kuon",
    "Magoichi": "magoichi",
    "Benten": "benten",
    # 瀬織の体は GLB の後で腕の付け根を肩へ直した（#408 の 62972609）。行を (GLB のフォルダ, 型紙のパス) にすると、型紙にある
    # 骨の休息を型紙の値で上書きして解く（ゲームの体は型紙が正。型紙に無い headfront は GLB のまま）
    "Seori": ("seori/v1", "assets/karada/Seori.rbxmx"),
    # 伊賀1 の将（#572。チャージだけ。通常・乱舞は公開したクリップのまま）。体は GLB の後で頭・体つきを直したので型紙で解く
    "Aun": ("aun", "assets/karada/Aun.rbxmx"),
    "Atoza": ("atoza", "assets/karada/Atoza.rbxmx"),
    "Hayate": ("hayate", "assets/karada/Hayate.rbxmx"),
    # 甲賀1 のゴコウ（#591）。型紙は骨の長さの単位が GLB と違うので、rig.py が単位をそろえてから上書きする
    "Goko": ("goko", "assets/karada/Goko.rbxmx"),
    # 甲賀2 のシンラ（#662）。GLB の後で手足・胴を太くし、肩を台の体に合わせて組み直した（#661）ので、骨は型紙から読む
    "Shinra": ("shinra", "assets/karada/Shinra.rbxmx", True),
    # 甲賀の操作キャラクターのネム（#600）。3 つ目が真なら、根の高さと GLB に無いつま先の骨も型紙から読む
    "Nemu": ("nemu", "assets/karada/Nemu.rbxmx", True),
    # シャオラン（#601）も同じ。脚の長さと体の太さを GLB の後で直したので、骨は型紙から読む
    "Shaoran": ("shaoran", "assets/karada/Shaoran.rbxmx", True),
}
# 脚の骨を縮めた体（#326。Skill meshy-character の ashi_mijikaku.py の値）。GLB は縮める前のままなので、解く前に同じ値で骨を縮める
ASHI = {"Oto": 0.70, "Oen": 0.75, "Uka": 0.73}
# 操作キャラクターの攻撃の動き（#596）。将と同じ体で、将の表とは別の表 Ugoki<名前>.luau に書く。(将の名前, キーのファイル hito_<id>.py)
SOSA = {"OtoSosa": ("Oto", "oto_sosa"), "UkaSosa": ("Uka", "uka_sosa"), "NemuSosa": ("Nemu", "nemu_sosa"), "ShaoranSosa": ("Shaoran", "shaoran_sosa")}
# 石舟斎・金鬼は、手で作ったクリップのキーを骨の表へ焼く（hito_tezukuri.py。#689）。通常攻撃だけ
RIG_OF["KanaOni"] = "kanaoni"
RIG_OF["Sekishusai"] = "sekishusai"
SOSA["KanaOniSosa"] = ("KanaOni", "kanaoni_sosa")
SOSA["SekishusaiSosa"] = ("Sekishusai", "sekishusai_sosa")
RIG_OF["Jin"] = ("jin", "assets/karada/Jin.rbxmx", True)
RIG_OF["Torika"] = ("torika", "assets/karada/Torika.rbxmx", True)
SOSA["TorikaSosa"] = ("Torika", "torika_sosa")
TEZUKURI = ("KanaOniSosa", "SekishusaiSosa", "TorikaSosa")
# 生成物の頭に書く Issue の番号（無ければ #596）
SOSA_NO_ISSUE = {"KanaOniSosa": "#689", "SekishusaiSosa": "#689", "TorikaSosa": "#689", "UkaSosa": "#597", "NemuSosa": "#600", "ShaoranSosa": "#601"}
for _name, (_moto, _) in SOSA.items():
    RIG_OF[_name] = RIG_OF[_moto]
    if _moto in ASHI:
        ASHI[_name] = ASHI[_moto]
# 操作キャラクターのチャージの溜めの姿。本体は公開したクリップのままで、振る前だけ重ねる（Ugoki.luau の TAME）。形は SOSA と同じ
TAME = {"JinTame": ("Jin", "jin_tame"), "TorikaTame": ("Torika", "torika_tame")}
for _name, (_moto, _) in TAME.items():
    RIG_OF[_name] = RIG_OF[_moto]
ALPHA = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
KIZAMI = 1900


def kamae(base, memo, length=3.2, iki=0.012, mune=1.5, naka=None, fps=10):
    """立ちの姿 base を、息の上下を付けてくり返す構えにする。naka は真ん中のコマに重ねる値"""
    mid = P(base, hy=base.get("hy", 0.0) - iki, cpitch=base.get("cpitch", 0.0) + mune)
    if naka:
        mid.update(naka)
    return Clip("Kamae", length, [K(0.0, base), K(length / 2, mid), K(length, base)], loop=True, fps=fps, memo=memo)


# 手の向き（指の向き, 掌の向く向き）。o 外・u 上・f 前
UE_UCHI = ((0, 1, 0.15), (-1, 0, 0))  # 指を立てて掌を体の内へ（印・拝む手）
UE_MAE = ((0, 1, 0.1), (0, 0, 1))  # 指を立てて掌を前へ
MAE_SHITA = ((0, 0, 1), (0, -1, 0))  # 指を前へ、掌を下へ
SOTO_SHITA = ((1, 0, 0.3), (0, -1, 0))  # 指を外へ、掌を下へ
KOSHI = ((-0.5, -0.5, 0.7), (-1, 0, -0.2))  # 腰に当てた手


# 忍者刀の握り（Config.luau の Appearance 節の GeninBukiMuki = 37・30・160 度）では、切っ先は拳の向き（手首から指の付け根）から
# 親指の側へ約 59 度倒れている（手の骨から見た切っ先は 拳 0.52・親指の側 0.85）
KEN_TAOSHI = 58.6


def ken(saki, ude):
    """刀を握った右手の向き。saki は切っ先を向けたい向き、ude は前腕のおおよその向き（o 外・u 上・f 前。saki と平行にしない）。
    切っ先から前腕の側へ KEN_TAOSHI 度戻した向きを拳にし、掌は拳と親指の側（切っ先の拳に直交する成分）から決める"""
    import math

    def norm3(v):
        n = sum(x * x for x in v) ** 0.5
        return tuple(x / n for x in v)

    b = norm3(saki)
    d = sum(x * y for x, y in zip(ude, b))
    p_ = norm3(tuple(x - d * y for x, y in zip(ude, b)))
    a = math.radians(KEN_TAOSHI)
    f = tuple(math.cos(a) * x + math.sin(a) * y for x, y in zip(b, p_))
    d = sum(x * y for x, y in zip(b, f))
    t = norm3(tuple(x - d * y for x, y in zip(b, f)))
    hira = (f[1] * t[2] - f[2] * t[1], f[2] * t[0] - f[0] * t[2], f[0] * t[1] - f[1] * t[0])
    return (f, hira)


def mawaru(pose, spin):
    """姿 pose を体ごと spin 度回した値の表（回り終えた後のキーにも同じ spin を書く。キーは姿の全部なので、書かないと 0 へ戻る）"""
    return P(pose, spin=spin)


# ===== 大きく振る型の共通の部品（#207）=====
# 本人の試遊 2026-12-02「アンネの攻撃モーション、もうすこしかっこよくなんないかな？ 令と、シオンもなんかモーションが縮こまっていて
# かっこわるかった。結はめっちゃいい！」。結の通常の 2 段（YuiAogi・YuiKaeshi）と 3 人の差を hakaru.py で測り、結にあって 3 人に
# 無かったものを、令・餡音・紫苑の通常の 2 段（6 本）へ同じ決まりで当てる。結のキーは変えず、結はこの部品を呼ばない。
# 人物ごとに書くのは腕と手の向きだけ。チャージ（3 本）は人物ごとのキーのまま（値と根拠は docs/jinbutsu-ugoki.md の 2026-12-02 の節）
# - 間（furi_no_kagi）: 振りかぶった姿を溜めて見せてから FURI["furu"] 秒で当て、振り抜いた姿を動きの終わりの FURI["modoru"] 秒前まで
#   保つ（結のあおぎは振りかぶりを 0.1 秒溜めて 0.1 秒で当て、2 段とも振り抜いた姿を 0.18〜0.2 秒残す。3 人は振りかぶりから
#   当たりまでと、振り抜きから構えまでを 1 本の補間で通していて、止まって見える姿が無かった）
# - 体（furi_no_karada）: 振りかぶりで伸び上がって後ろへ乗り、当たりで踏み込んで沈み、振り抜きで胸を逆へひねる
#   （結は当たりでも頭をほとんど下げない。令と紫苑は深く沈んだまま腕だけを振っていた）
# - 高さ（人物ごとの腕）: 振りかぶりか振り抜きのどちらかで手首を肩より上へ上げ、先が頭より上を通る斜めの弧にする
#   （結の扇子の先は膝の高さから頭の上までを動く。令の匕首の先は胸の高さの水平の帯の中だけを動いていた）
# 秒（長さ・当たる時刻）は Config.luau の型のまま変えない。動きの終わりの 0.18 秒は UgokiController が重みを下げて構えへなじませる
# （Ugoki.luau の DE）ので、振り抜いた姿がそのまま（重み 1 で）見えるのは「当たる時刻 + FURI["nuki"]」から「長さ - 0.18」まで。
# 後隙 0.2 秒の 1 段目は 0.03 秒、後隙 0.35 秒の 2 段目は 0.18 秒で、その後は構えへなじみながら薄れていく
FURI = dict(
    furu=0.1,  # 溜めた姿から当たるまでの秒
    tame=0.6,  # 当たる FURI["furu"] 秒前までの間のうち、振りかぶるのに使う割合（残りは溜めて見せる）
    nuki=0.09,  # 当たってから振り抜くまでの秒
    modoru=0.1,  # 動きの終わりの、構えへ戻る秒（その手前まで振り抜いた姿を保つ）
    hineri=(30, 46),  # 振りかぶりで腰と胸を回す角度（度。振る向きの逆へ）
    kaeshi=(14, 56),  # 振り抜きで腰と胸を回す角度（度。振る向きへ）
    nobi=0.05,  # 振りかぶりで腰を立ちより上げる分（脚の長さの比）
    shizumi=0.12,  # 当たりで腰を立ちより下げる分
    fumu=0.3,  # 当たりで腰を前へ出す分
    ashi=0.5,  # 踏み込む足を前へ出す分
)


def furi_no_karada(tachi, muki, ashi, fumu=None, shizumi=None, nobi=None):
    """大きく振る型の体（腰・胸・頭・足）を立ち tachi に重ねた、振りかぶり・当たり・振り抜きの値の表。
    muki は振る向き（1 = 体の右から左へ、-1 = 左から右へ）、ashi は踏み込む足（"r" か "l"）。腕と手の向きは人物が重ねて書く"""
    fumu = FURI["fumu"] if fumu is None else fumu
    shizumi = FURI["shizumi"] if shizumi is None else shizumi
    nobi = FURI["nobi"] if nobi is None else nobi
    mae, ushiro = (ashi + "g", ("l" if ashi == "r" else "r") + "g")
    takasa = tachi.get("hy", 0.0)
    kaburi = P(
        tachi, hyaw=-muki * FURI["hineri"][0], cyaw=-muki * FURI["hineri"][1],
        hx=0.0, hy=takasa + nobi, hz=-0.08, hpitch=-3, hroll=0, cpitch=-4, croll=0,
        hdyaw=muki * 14, hdpitch=-2, hdroll=0,
    )
    kaburi[mae + "f"] = tachi.get(mae + "f", 0.0) - 0.1
    kaburi[mae + "p"] = 20
    ataru = P(
        tachi, hyaw=muki * 4, cyaw=muki * 22,
        hx=0.0, hy=takasa - shizumi, hz=fumu, hpitch=9, hroll=0, cpitch=2, croll=0,
        hdyaw=0, hdpitch=-2, hdroll=0,
    )
    ataru[mae + "f"] = FURI["ashi"]
    ataru[mae + "y"] = 8
    ataru[ushiro + "f"] = min(tachi.get(ushiro + "f", 0.0), 0.0)
    ataru[ushiro + "p"] = 28
    nuki = P(
        ataru, hyaw=muki * FURI["kaeshi"][0], cyaw=muki * FURI["kaeshi"][1],
        hy=takasa - shizumi - 0.02, hz=fumu + 0.03, hpitch=11, hdyaw=-muki * 10,
    )
    return kaburi, ataru, nuki


def furi_no_kagi(length, utsu, tachi, kaburi, ataru, nuki, nokoshi=None, tame=None, owari=None):
    """大きく振る型のキーの並び。振りかぶり kaburi → 溜め → 当たり ataru（utsu）→ 振り抜き nuki → 残し → 構え。
    tame は溜めの終わりの姿に重ねる値（無ければ振りかぶった姿のまま）、nokoshi は残しの終わりの姿に重ねる値、
    owari は終わりの姿（無ければ立ち tachi）"""
    t_tame = utsu - FURI["furu"]
    t_kaburi = round(t_tame * FURI["tame"], 3)
    t_nuki = utsu + FURI["nuki"]
    t_nokoshi = length - FURI["modoru"]
    if not (0 < t_kaburi < t_tame < utsu < t_nuki < t_nokoshi < length):
        raise ValueError(f"furi_no_kagi: 秒が並ばない（長さ {length}・当たる時刻 {utsu}）")
    return [
        K(0.0, tachi),
        K(t_kaburi, kaburi),
        K(t_tame, kaburi, **(tame or {})),
        K(utsu, ataru),
        K(t_nuki, nuki),
        K(t_nokoshi, nuki, **(nokoshi or {})),
        K(length, owari or tachi),
    ]


# ===== 咲耶（甲賀・手裏剣・口寄せ）=====
def sakuya(h):
    M = h.mukeru
    # 立ち: 半身で左手を腰に当て、右手の手裏剣を肩の前に構える
    tachi = M(dict(
        hyaw=-18, cyaw=-8, hx=-0.03, hy=-0.02, hroll=-2, hdroll=4,
        lo=0.42, lu=-0.6, lf=0.02, lelb=85, lelbz=0.7,
        ro=0.28, ru=-0.02, rf=0.6, relb=30, relbz=0.2,
        lgf=0.12, rgf=-0.06, rgy=28, lgy=4,
    ), r=((0, 1, 0.2), (-0.6, 0, 0.8)), l=KOSHI)

    # 投げ（KariSakuyaNage。2.1 秒、0.62 で右手を離す）。横打ち: 右手を左肩の前へ引き、左手で狙い、胸を返して水平に打つ
    hiki = M(P(
        tachi, hyaw=12, cyaw=42, hy=-0.07, hz=-0.03, hdyaw=0,
        ro=-0.72, ru=0.08, rf=0.5, relb=60, relbz=0.0,
        lo=0.08, lu=-0.12, lf=0.9, lelb=40, lelbz=0.0,
        lgf=0.2, rgf=-0.1, rgp=10,
    ), r=((-1, 0.2, -0.1), (0, -1, 0)), l=MAE_SHITA)
    toru = M(P(
        hiki, cyaw=8, hyaw=-6, hz=0.05, ro=-0.2, ru=0.08, rf=0.88, lo=0.3, lu=-0.4, lf=0.35,
    ), r=((-0.5, 0, 1), (0, -1, 0)))
    hanasu = M(P(
        tachi, hyaw=-22, cyaw=-30, hy=-0.1, hz=0.1, hpitch=8,
        ro=0.12, ru=0.02, rf=0.98, relb=50, relbz=0.0,
        lo=0.4, lu=-0.55, lf=-0.25, lelb=70, lelbz=1.0,
        lgf=0.3, rgf=-0.12, rgp=25,
    ), r=((0.2, 0, 1), (0, -1, 0)), l=((0, -0.7, 0.6), (-1, 0, 0)))
    nuki = M(P(
        hanasu, hyaw=-30, cyaw=-55, hpitch=10, ro=0.82, ru=-0.08, rf=0.5, relb=70,
    ), r=SOTO_SHITA)
    zanshin = M(P(nuki, hyaw=-26, cyaw=-40, hpitch=4, hy=-0.08, ro=0.86, ru=0.0, rf=0.36), r=SOTO_SHITA)
    # 決め: 打った手を顔の横へ返して胸を張る
    kime = M(P(
        tachi, hyaw=-14, cyaw=-4, hy=-0.01, hz=0.03, hpitch=-4, hdroll=9, hdyaw=6,
        ro=0.34, ru=0.22, rf=0.62, relb=55, lgf=0.2, rgf=-0.08,
    ), r=((0, 1, 0.1), (-0.3, 0, 1)))
    nage = Clip("Nage", 2.1, [
        K(0.0, tachi),
        K(0.3, hiki),
        K(0.42, hiki, cyaw=46, hy=-0.08),
        K(0.54, toru),
        K(0.62, hanasu),
        K(0.76, nuki),
        K(1.0, zanshin),
        K(1.3, zanshin, hy=-0.07),
        K(1.58, kime),
        K(1.85, kime, hdroll=7),
        K(2.1, tachi),
    ], utsu=0.62, memo="咲耶の投げ（KariSakuyaNage）。右手を左肩の前へ引いて左手で狙い、胸を返して水平に打つ横打ち。打った手を返して決める")

    # 口寄せ（KariSakuyaKuchiyose。1.87 秒、0.9 で自分の周りの円）片膝の口寄せ（2026-12-15 の手直し。#556）
    # 胸の前に両手の印を結んで沈み、息を止める。左のつま先へ伸び上がりながら右の掌を高く掲げ、右膝を引き上げて止める。腰から
    # 一気に落ち、右足を後ろへ着いて片膝をつき、胸、腕の順に続いて、0.9 に右の掌を地面へ打ちつける。掌は地面に残したまま肘が
    # 潰れて胸が沈み、顔だけを上げて術の先を見て残す。掌を離し、右足を上げて前へ戻して立つ。左足は初めから終わりまで動かさない。
    # 前は立ちから印・片膝へ両足が地面を滑り（滑り 1.1・1.5）、右膝が地面の下へ出て、掌は地面の上 0.3 に浮いていた
    # in_ は乱舞（SakuyaRanbu）も使う姿。変えない
    in_ = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hy=-0.05, hroll=0, hdroll=0, hdpitch=10,
        ro=-0.4, ru=-0.2, rf=0.56, relb=45, relbz=0.0,
        lo=-0.4, lu=-0.28, lf=0.5, lelb=45, lelbz=0.0,
        lgf=0.06, rgf=-0.03, rgy=14, lgy=8,
    ), r=UE_UCHI, l=UE_UCHI)
    import math

    from hito import DEFAULTS
    from hito_fumikomi import aida

    ku_l, ku_r0 = (0.0, tachi["lgf"]), (0.0, tachi["rgf"])  # 構えの足（外・前）
    ku_hiza = (0.02, -0.63)  # 後ろへ引いて膝をついた右足（つま先を立てる）

    def ku_ashi(r, ru_=0.0, rp=0.0, ry=28.0, lp=0.0):
        # 左足は構えの所に着けたまま動かさない（踵だけ浮かす）。右足だけを上げて運ぶ
        return dict(lgo=ku_l[0], lgf=ku_l[1], lgu=0.0, lgp=lp, lgy=4, rgo=r[0], rgf=r[1], rgu=ru_, rgp=rp, rgy=ry)

    # 足だけの並び（Clip の ashi。動きの終わりまで書くので、足は下のキーでなくここで決まる）
    ku_fumi = [
        (0.0, ku_ashi(ku_r0)),
        (0.5, ku_ashi(ku_r0)),
        # 左のつま先へ乗り、右膝を引き上げる
        (0.54, ku_ashi(ku_r0, rp=22, lp=4)),
        (0.58, ku_ashi((0.0, -0.05), ru_=0.07, rp=32, ry=22, lp=10)),
        (0.65, ku_ashi((0.0, 0.03), ru_=0.24, rp=40, ry=14, lp=22)),
        (0.72, ku_ashi((0.0, 0.05), ru_=0.3, rp=40, ry=12, lp=26)),
        # 後ろへ落として片膝をつく
        (0.78, ku_ashi((0.01, -0.2), ru_=0.26, rp=50, ry=10, lp=14)),
        (0.84, ku_ashi((0.02, -0.6), ru_=0.08, rp=60, ry=10, lp=2)),
        (0.87, ku_ashi(ku_hiza, rp=62, ry=10)),
        (1.42, ku_ashi(ku_hiza, rp=62, ry=10)),
        # 右足を上げて前へ戻す
        (1.47, ku_ashi((0.02, -0.61), ru_=0.07, rp=52, ry=12)),
        (1.55, ku_ashi((0.01, -0.34), ru_=0.11, rp=32, ry=20)),
        (1.62, ku_ashi((0.0, -0.09), ru_=0.05, rp=14, ry=26)),
        (1.66, ku_ashi(ku_r0, rp=4)),
        (1.87, ku_ashi(ku_r0)),
    ]

    def ku_oku(pose, ten):
        # 姿 pose の右の手首を、世界の点 ten（脚の長さの比。左・上・前）に置く ro・ru・rf を解いた値の表
        out = dict(pose)
        for _ in range(8):
            ima = h.pose({**DEFAULTS, **out})[1]["RightHand"]
            d = [(t * h.leg - p) / h.arm["Right"] for t, p in zip(ten, ima)]
            out["ro"], out["ru"], out["rf"] = out["ro"] - d[0], out["ru"] + d[1], out["rf"] + d[2]
        if max(abs(x) for x in d) > 0.005:
            raise ValueError(f"ku_oku: 手が {ten} に届かない（残り {d}）")
        return out

    def ku_ko(kaku):
        # 振り下ろす右手の所（肩から見上げる角度 kaku 度。体の前の弧の上）
        r = math.radians(kaku)
        return dict(ro=0.2, ru=0.96 * math.sin(r), rf=0.96 * math.cos(r))

    ku_te = (-0.32, 0.08, 0.58)  # 掌を着く所（右膝の前の外）
    # 印を結んで沈んだ姿（両手は in_ のまま。足は構えの所）
    ku_in = P(in_, hy=-0.1, hdpitch=15, cpitch=4)
    # 右の掌を高く掲げた姿: 左のつま先へ伸び上がり、右肩を引いて胸を反らす
    ku_kakage = M(P(
        in_, hy=0.03, hx=0.04, hyaw=-8, cyaw=-12, hpitch=-3, cpitch=-8, croll=-3, hdpitch=-8,
        ro=0.28, ru=0.93, rf=0.16, relb=70,
    ), r=UE_MAE)
    # 掌を地面へ打ちつけた姿: 右の踵に腰を落とした片膝。腕は伸びている
    ku_tsuku = ku_oku(M(P(
        in_, hy=-0.8, hz=-0.34, hx=0.0, hyaw=4, cyaw=10, hpitch=52, cpitch=34, hdpitch=32,
        ro=0.0, ru=-0.9, rf=0.3, relb=70,
        lo=-0.26, lu=-0.3, lf=0.5,
    ), r=MAE_SHITA, l=UE_UCHI), ku_te)
    # 肘が潰れた姿: 掌は地面に残り、胸と頭が掌の上へ沈む
    ku_tsubure = ku_oku(P(ku_tsuku, hy=-0.82, hz=-0.33, hpitch=58, cpitch=40, hdpitch=42, relb=88), ku_te)
    # 顔だけを上げて術の先を見る姿
    ku_miru = ku_oku(P(ku_tsuku, hy=-0.8, hz=-0.34, hpitch=52, cpitch=30, hdpitch=8, relb=80), ku_te)
    kuchiyose = Clip("Kuchiyose", 1.87, [
        K(0.0, tachi),
        # 両手を胸の前へ打ち合わせて印を結び、沈んで止まる
        K(0.08, aida(tachi, in_, 0.5, 0.4, 0.35)),
        K(0.16, in_),
        K(0.24, ku_in, hy=-0.12),
        K(0.3, ku_in),
        K(0.46, ku_in, hy=-0.105, hdpitch=16),
        # 小さく沈んでから、左のつま先へ伸び上がって右の掌を掲げる
        K(0.52, ku_in, hy=-0.14, hpitch=4, ru=-0.24),
        K(0.6, aida(ku_in, ku_kakage, 0.6, 0.45, 0.4)),
        K(0.68, ku_kakage),
        K(0.74, ku_kakage, hy=0.035, cpitch=-10, ru=0.93, rf=0.12),
        # 腰から一気に落ちる。胸、腕の順に続く。掲げた手は体の前を弧で振り下ろす（肩のそばを通すと肘が 1 コマで回る）
        K(0.78, aida(ku_kakage, ku_tsuku, 0.28, 0.14, 0.05), **ku_ko(64)),
        K(0.83, aida(ku_kakage, ku_tsuku, 0.66, 0.52, 0.3), **ku_ko(20)),
        K(0.87, aida(ku_kakage, ku_tsuku, 0.94, 0.88, 0.7), **ku_ko(-36)),
        K(0.9, ku_tsuku),
        # 掌を残したまま肘が潰れて胸が沈み、顔だけを上げる
        K(0.97, ku_tsubure),
        K(1.1, ku_miru),
        K(1.38, ku_miru, hdpitch=6),
        # 掌を離して立つ
        K(1.5, aida(ku_miru, tachi, 0.35, 0.3, 0.3, hx=0.03)),
        K(1.66, aida(ku_miru, tachi, 0.85, 0.85, 0.85)),
        K(1.87, tachi),
    ], utsu=0.9, fps=60, lag=dict(head=0.02), ashi=ku_fumi, memo="咲耶の口寄せ（KariSakuyaKuchiyose）。片膝の口寄せ。両手で印を結んで沈み、左のつま先へ伸び上がって右の掌を高く掲げ、右膝を引き上げて止める。腰から一気に片膝へ落ち、右の掌を地面へ打ちつける。掌を残したまま胸が沈み、顔だけ上げて術の先を見る")
    # ----- 通常の連撃・乱舞（#194 の本人の試遊 2026-11-24「通常攻撃とチャージが既製品のまま」「無双乱舞を撃ってこない」）-----
    # 1 段目（SakuyaUchi。0.75 秒、0.4 で右手を離す）。直打ち: 右手を頭の横へ振りかぶり、左手で狙って、上から前へ打ち下ろす
    u_kaburi = M(P(
        tachi, hyaw=-30, cyaw=-24, hy=-0.04, hz=-0.04, hdyaw=10,
        ro=0.28, ru=0.74, rf=-0.12, relb=75, relbz=0.2,
        lo=0.06, lu=-0.08, lf=0.88, lelb=40, lelbz=0.0,
        lgf=0.16, rgf=-0.1,
    ), r=((0, 1, -0.2), (0.2, 0, 1)), l=MAE_SHITA)
    u_hanasu = M(P(
        tachi, hyaw=2, cyaw=26, hy=-0.1, hz=0.1, hpitch=10, hdyaw=-6,
        ro=-0.04, ru=-0.12, rf=0.98, relb=50, relbz=0.0,
        lo=0.4, lu=-0.6, lf=-0.2, lelb=70, lelbz=1.0,
        lgf=0.24, rgf=-0.14, rgp=22,
    ), r=MAE_SHITA, l=KOSHI)
    u_nuki = M(P(u_hanasu, cyaw=38, hpitch=14, ro=-0.3, ru=-0.55, rf=0.7), r=((0, -0.7, 0.7), (0, -0.7, -0.7)))
    uchi = Clip("Uchi", 0.75, [
        K(0.0, tachi),
        K(0.2, u_kaburi),
        K(0.28, u_kaburi, cyaw=-28, hy=-0.05),
        K(0.4, u_hanasu),
        K(0.5, u_nuki),
        K(0.75, tachi),
    ], utsu=0.4, fps=60, memo="咲耶の通常 1 段目（SakuyaUchi）。直打ち。右手を頭の横へ振りかぶり、左手で狙って、上から前へ打ち下ろす")

    # 2 段目（SakuyaKaeshi。0.65 秒、0.3 で左手を離す）。打った体の返しで、左手を右肩の前から水平に払って打つ
    k_tame = M(P(
        tachi, hyaw=-10, cyaw=-44, hy=-0.1, hz=0.04,
        lo=-0.7, lu=0.06, lf=0.48, lelb=60, lelbz=0.0,
        ro=-0.1, ru=-0.5, rf=0.5, relb=50, relbz=0.0,
        lgf=0.2, rgf=-0.12,
    ), l=((-1, 0.2, -0.1), (0, -1, 0)), r=MAE_SHITA)
    k_hanasu = M(P(
        tachi, hyaw=14, cyaw=30, hy=-0.11, hz=0.1, hpitch=8,
        lo=0.1, lu=0.0, lf=0.98, lelb=50, lelbz=0.0,
        ro=0.4, ru=-0.55, rf=-0.25, relb=70, relbz=1.0,
        lgf=0.22, rgf=-0.14, rgp=20,
    ), l=((0.2, 0, 1), (0, -1, 0)), r=KOSHI)
    k_nuki = M(P(k_hanasu, hyaw=22, cyaw=52, lo=0.84, lu=-0.04, lf=0.46, lelb=70), l=SOTO_SHITA)
    kaeshi = Clip("Kaeshi", 0.65, [
        K(0.0, tachi),
        K(0.14, k_tame),
        K(0.3, k_hanasu),
        K(0.4, k_nuki),
        K(0.65, tachi),
    ], utsu=0.3, fps=60, memo="咲耶の通常 2 段目（SakuyaKaeshi）。打った体の返しで、左手を右肩の前から水平に払って打つ")

    # 3 段目（SakuyaTobi。1.4 秒、0.5 で右手を離す）。沈んで跳び上がり、宙で胸を反らして、上から打ち下ろす。着地で低く残す
    t_shizumu = M(P(
        tachi, hyaw=-6, cyaw=0, hy=-0.3, hpitch=14, hdpitch=4,
        ro=-0.3, ru=-0.3, rf=0.5, relb=50, relbz=0.0,
        lo=-0.3, lu=-0.38, lf=0.46, lelb=50, lelbz=0.0,
        lgf=0.08, rgf=-0.08,
    ), r=UE_UCHI, l=UE_UCHI)
    t_tobu = M(P(
        tachi, hyaw=-26, cyaw=-30, hy=0.36, hpitch=-8, cpitch=-10, hdpitch=10, hx=0.0,
        ro=0.3, ru=0.86, rf=-0.2, relb=75, relbz=0.2,
        lo=0.1, lu=-0.3, lf=0.8, lelb=40, lelbz=0.0,
        lgf=0.2, lgu=0.5, lgp=40, rgf=-0.26, rgu=0.42, rgp=50, lgy=4, rgy=20,
    ), r=((0, 1, -0.2), (0.2, 0, 1)), l=MAE_SHITA)
    t_hanasu = M(P(
        tachi, hyaw=0, cyaw=28, hy=0.26, hpitch=22, cpitch=14, hdpitch=14, hx=0.0,
        ro=-0.02, ru=-0.4, rf=0.9, relb=50, relbz=0.0,
        lo=0.5, lu=0.2, lf=-0.4, lelb=60, lelbz=0.6,
        lgf=0.3, lgu=0.42, lgp=30, rgf=-0.34, rgu=0.5, rgp=60, lgy=4, rgy=20,
    ), r=((0, -0.6, 0.8), (0, -0.8, -0.6)), l=SOTO_SHITA)
    t_chakuchi = M(P(
        tachi, hyaw=-8, cyaw=18, hy=-0.34, hz=0.06, hpitch=20, cpitch=8, hdpitch=-6, hx=0.0,
        ro=-0.2, ru=-0.8, rf=0.5, relb=40, relbz=0.0,
        lo=0.8, lu=-0.3, lf=-0.2, lelb=30, lelbz=0.8,
        lgf=0.3, rgf=-0.3, rgp=50, lgy=6, rgy=24,
    ), r=((0, -0.9, 0.4), (-1, 0, 0)), l=SOTO_SHITA)
    tobi = Clip("Tobi", 1.4, [
        K(0.0, tachi),
        K(0.16, t_shizumu),
        K(0.36, t_tobu),
        K(0.5, t_hanasu),
        K(0.68, t_chakuchi),
        K(1.0, t_chakuchi, hy=-0.3, hdpitch=-2),
        K(1.4, tachi),
    ], utsu=0.5, fps=30, memo="咲耶の通常 3 段目（SakuyaTobi）。沈んで跳び上がり、宙で胸を反らして上から打ち下ろす。着地で低く残す")

    # 乱舞（SakuyaRanbu。5.8 秒。2.1 から 0.3 秒おきに 6 回）。印を結んで沈み、両腕を胸の前に交差して溜め、浮いて回りながら
    # 左右の手で交互に撒き、最後は着地して両腕を広げて一斉に放つ。片膝をついて息を整える
    r_kosa = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hroll=0, hdroll=0, hy=-0.2, hpitch=10, hdpitch=12,
        ro=-0.62, ru=-0.1, rf=0.4, relb=40, relbz=0.0,
        lo=-0.62, lu=-0.2, lf=0.34, lelb=40, lelbz=0.0,
        lgf=0.04, rgf=-0.04, rgy=16, lgy=10,
    ), r=((-1, 0.3, 0), (0, 0, -1)), l=((-1, 0.3, 0), (0, 0, -1)))

    def r_maku(migi, spin, takasa):
        # 回りながら撒く姿。migi なら右手を外へ振り切り、左手を胸に畳む
        soto = dict(o=0.95, u=0.05, f=0.2, elb=70)
        uchi_ = dict(o=-0.5, u=-0.1, f=0.42, elb=40)
        a, b = (soto, uchi_) if migi else (uchi_, soto)
        pose = P(
            tachi, hyaw=0, hx=0.0, hroll=0, hdroll=0, hy=takasa, hpitch=4, hdpitch=2, spin=spin,
            cyaw=-24 if migi else 24,
            ro=a["o"], ru=a["u"], rf=a["f"], relb=a["elb"], relbz=0.0,
            lo=b["o"], lu=b["u"], lf=b["f"], lelb=b["elb"], lelbz=0.0,
            lgf=0.06, lgu=0.24, lgp=30, rgf=-0.1, rgu=0.34, rgp=40, lgy=6, rgy=14,
        )
        if migi:
            return M(pose, r=SOTO_SHITA, l=((-1, 0.3, 0), (0, 0, -1)))
        return M(pose, l=SOTO_SHITA, r=((-1, 0.3, 0), (0, 0, -1)))

    r_hiroge = M(P(
        tachi, hyaw=0, cyaw=0, hx=0.0, hroll=0, hdroll=0, hy=-0.3, hz=0.06, hpitch=16, hdpitch=-8, spin=720,
        ro=0.8, ru=-0.1, rf=0.56, relb=40, relbz=0.2,
        lo=0.8, lu=-0.1, lf=0.56, lelb=40, lelbz=0.2,
        lgf=0.2, rgf=-0.24, rgp=40, lgy=10, rgy=24,
    ), r=SOTO_SHITA, l=SOTO_SHITA)
    r_hiza = M(P(
        tachi, hyaw=-6, cyaw=0, hx=0.0, hroll=0, hdroll=0, hy=-0.56, hz=0.02, hpitch=16, cpitch=14, hdpitch=16, spin=720,
        ro=0.1, ru=-0.86, rf=0.4, relb=30, relbz=0.0,
        lo=-0.1, lu=-0.5, lf=0.56, lelb=40, lelbz=0.0,
        lgf=0.3, rgf=-0.36, rgp=64, lgy=4, rgy=10,
    ), r=((0, -1, 0.3), (-1, 0, 0)), l=MAE_SHITA)
    r_keys = [
        K(0.0, tachi),
        K(0.28, in_),
        K(0.7, in_, hy=-0.1, hdpitch=16, cpitch=4),
        K(1.0, r_kosa),
        K(1.9, r_kosa, hy=-0.32, hpitch=14, hdpitch=4),
    ]
    # 2.0 で跳び、2.1 から 0.3 秒おきに半回りごとに左右の手で撒く（5 回で 2 回り半。最後の 1 回は着地して両手）
    for i in range(5):
        t = 2.1 + 0.3 * i
        r_keys.append(K(t, r_maku(i % 2 == 0, 144.0 * (i + 0.5), 0.3 + (0.04 if i % 2 == 0 else -0.02))))
    r_keys += [
        K(3.6, r_hiroge),
        K(3.9, r_hiroge, hy=-0.34, hdpitch=-4),
        K(4.3, r_hiza),
        K(4.8, r_hiza, hy=-0.58, cpitch=18, hdpitch=20),
        K(5.3, r_hiza, hy=-0.54, cpitch=10, hdpitch=8),
        K(5.8, mawaru(tachi, 720)),
    ]
    ranbu = Clip("Ranbu", 5.8, r_keys, utsu=[2.1 + 0.3 * i for i in range(6)], memo="咲耶の乱舞（SakuyaRanbu）。印を結んで沈み、両腕を胸の前に交差して溜め、浮いて回りながら左右の手で交互に撒き、最後は着地して両腕を広げて一斉に放つ。片膝をついて息を整える")
    return [nage, kuchiyose, uchi, kaeshi, tobi, ranbu, kamae(tachi, "咲耶の構え。半身で左手を腰に当て、右手の手裏剣を肩の前に構える", naka=dict(hdroll=6))]


# ===== 狐白（風魔・刀・変わり身）=====
def kohaku(h):
    M = h.mukeru
    # 立ち: 右足を引いた半身。刀を右の下段に下げ、左手は力を抜く
    tachi = dict(
        hyaw=-30, cyaw=-6, hy=-0.03, hdpitch=4,
        ro=0.32, ru=-0.84, rf=0.22, relb=30, relbz=0.4,
        lo=0.2, lu=-0.9, lf=0.1, lelb=30,
        lgf=0.1, rgf=-0.16, rgy=38, lgy=0, rgo=0.05,
    )
    # 変わり身（KariKohakuKawarimi。1.2 秒。0.25〜0.65 にサーバーが体を左へ 10 スタッドずらす）。
    # 左手で素早く片手の印を結び、沈んで横へ抜け、止まった所で切っ先を相手へ向ける
    in_ = M(P(
        tachi, hyaw=-18, hy=-0.07, hdpitch=10,
        lo=-0.42, lu=-0.1, lf=0.6, lelb=40, lelbz=0.0,
        ro=0.4, ru=-0.72, rf=-0.28, relb=50, relbz=0.8,
    ), l=UE_UCHI)
    shizumu = P(in_, hyaw=40, cyaw=18, hy=-0.24, hx=0.12, hpitch=12, hdpitch=6, lgo=0.3, lgy=40, rgp=20)
    nukeru = P(
        in_, hyaw=78, cyaw=12, hy=-0.32, hx=0.1, hpitch=22, hdpitch=0,
        lo=-0.36, lu=-0.16, lf=0.5,
        ro=0.9, ru=-0.42, rf=0.0, relb=10, relbz=1.0,
        lgo=0.45, lgy=70, rgo=0.3, rgy=-40, rgp=30,
    )
    tomaru = M(P(
        tachi, hyaw=-26, cyaw=-10, hy=-0.2, hx=0.04, hpitch=8, hdpitch=2,
        ro=-0.08, ru=-0.3, rf=0.82, relb=45, relbz=0.0,
        lo=0.72, lu=-0.42, lf=0.08, lelb=40, lelbz=0.3,
        lgo=0.18, rgo=0.18, lgf=0.18, rgf=-0.2, rgy=40,
    ), l=SOTO_SHITA)
    kawarimi = Clip("Kawarimi", 1.2, [
        K(0.0, tachi),
        K(0.12, in_),
        K(0.25, shizumu),
        K(0.45, nukeru),
        K(0.65, tomaru),
        K(0.9, tomaru, hy=-0.17),
        K(1.2, tachi),
    ], fps=30, memo="狐白の変わり身（KariKohakuKawarimi）。左手で素早く片手の印を結び、沈んで横へ抜け、止まった所で切っ先を相手へ向ける")
    # ----- 通常の連撃・チャージ・乱舞（#194 の本人の試遊 2026-11-24「通常攻撃とチャージが既製品のまま」「無双乱舞を撃ってこない」）-----
    # 1 段目（KohakuKesa。0.7 秒、0.4 で当たる）。右肩の上へ振りかぶり、踏み込んで左下へ袈裟に斬る
    ke_kaburi = M(P(
        tachi, hyaw=-44, cyaw=-22, hy=-0.04, hz=-0.04, hdyaw=18,
        ro=0.3, ru=0.72, rf=-0.14, relb=80, relbz=0.2,
        lo=0.06, lu=-0.2, lf=0.7, lelb=40, lelbz=0.0,
        lgf=0.16, rgf=-0.16,
    ), r=ken((-0.2, 0.55, -0.8), (0, 1, -0.2)), l=MAE_SHITA)
    ke_ataru = M(P(
        tachi, hyaw=-6, cyaw=20, hy=-0.11, hz=0.1, hpitch=8, hdyaw=-4,
        ro=0.0, ru=-0.12, rf=0.84, relb=55, relbz=0.0,
        lo=0.46, lu=-0.6, lf=-0.2, lelb=60, lelbz=0.9,
        lgf=0.26, rgf=-0.16, rgp=22,
    ), r=ken((-0.75, -0.3, 0.6), (-0.46, 0.2, 0.87)))
    ke_nuki = M(P(
        ke_ataru, hyaw=8, cyaw=42, hy=-0.15, hpitch=13,
        ro=-0.56, ru=-0.6, rf=0.42, relb=30,
    ), r=ken((-0.5, -0.85, 0.2), (-0.83, -0.27, 0.48)))
    kesa = Clip("Kesa", 0.7, [
        K(0.0, tachi),
        K(0.2, ke_kaburi),
        K(0.28, ke_kaburi, cyaw=-26, hy=-0.05),
        K(0.4, ke_ataru),
        K(0.49, ke_nuki),
        K(0.7, tachi),
    ], utsu=0.4, fps=30, memo="狐白の通常 1 段目（KohakuKesa）。右肩の上へ振りかぶり、踏み込んで左下へ袈裟に斬る")

    # 2 段目（KohakuNagi。0.6 秒、0.3 で当たる）。左の腰へ流れた刀を返し、左から右へ水平に薙ぐ
    na_tame = M(P(
        tachi, hyaw=16, cyaw=46, hy=-0.15, hz=0.02, hpitch=8, hdyaw=-20,
        ro=-0.62, ru=-0.32, rf=0.36, relb=50, relbz=0.0,
        lo=0.3, lu=-0.6, lf=0.2, lelb=40, lelbz=0.2,
        lgf=0.2, rgf=-0.12,
    ), r=ken((-0.6, 0.1, -0.8), (-0.8, -0.2, 0.5)))
    na_ataru = M(P(
        tachi, hyaw=-14, cyaw=-12, hy=-0.14, hz=0.12, hpitch=6,
        ro=0.34, ru=-0.04, rf=0.86, relb=70, relbz=0.0,
        lo=0.5, lu=-0.5, lf=-0.3, lelb=60, lelbz=0.9,
        lgf=0.26, rgf=-0.16, rgp=20,
    ), r=ken((-0.3, 0.05, 0.95), (0.9, 0, 0.4)))
    na_nuki = M(P(
        na_ataru, hyaw=-34, cyaw=-48,
        ro=0.9, ru=0.02, rf=0.2, relb=75, relbz=0.2,
    ), r=ken((0.5, 0.1, 0.86), (0.95, 0, -0.2)))
    nagi = Clip("Nagi", 0.6, [
        K(0.0, tachi),
        K(0.14, na_tame),
        K(0.3, na_ataru),
        K(0.39, na_nuki),
        K(0.6, tachi),
    ], utsu=0.3, fps=30, memo="狐白の通常 2 段目（KohakuNagi）。左の腰へ流れた刀を返し、左から右へ水平に薙ぐ")

    # 3 段目（KohakuOroshi。1.6 秒、0.6 で当たる）。伸び上がって頭の上へ刀を掲げ、大きく踏み込んで真っ向から斬り下ろす。低く残す
    or_kakage = M(P(
        tachi, hyaw=-10, cyaw=-6, hy=0.04, hz=-0.05, hpitch=-6, cpitch=-8, hdpitch=-4,
        ro=0.1, ru=0.94, rf=-0.06, relb=80, relbz=0.2,
        lo=0.14, lu=0.86, lf=0.0, lelb=80, lelbz=0.2,
        lgf=0.1, rgf=-0.14, lgp=24, rgp=30,
    ), r=ken((0, 0.5, -0.86), (0, 1, 0)), l=UE_UCHI)
    or_ataru = M(P(
        tachi, hyaw=-4, cyaw=6, hy=-0.3, hz=0.2, hpitch=22, cpitch=10, hdpitch=-8,
        ro=-0.1, ru=-0.5, rf=0.74, relb=30, relbz=0.0,
        lo=0.0, lu=-0.56, lf=0.7, lelb=30, lelbz=0.0,
        lgf=0.42, rgf=-0.3, rgp=40,
    ), r=ken((0, -0.1, 1), (0, -0.7, 0.7)), l=MAE_SHITA)
    oroshi = Clip("Oroshi", 1.6, [
        K(0.0, tachi),
        K(0.3, or_kakage),
        K(0.48, or_kakage, hy=0.06, cpitch=-12),
        K(0.6, or_ataru),
        K(0.72, or_ataru, hy=-0.33, ru=-0.56),
        K(1.1, or_ataru, hy=-0.3, hpitch=18),
        K(1.6, tachi),
    ], utsu=0.6, fps=30, memo="狐白の通常 3 段目（KohakuOroshi）。伸び上がって頭の上へ刀を掲げ、大きく踏み込んで真っ向から斬り下ろす。低く残す")

    # チャージ（KohakuIai。2.2 秒、0.95 で当たる。前の扇 半径 12・160 度）腰を切る居合（2026-12-15 の手直し。#556）
    # 左足を上げて後ろへ引き、刀を左の腰へ納めて腰を低く畳む（左の踵を浮かせた居合腰。鞘口の光は刀の根元に付くので、抜く直前まで
    # 刀は左の腰）。息を止めて溜め、0.7 からもう一段絞って右足を浮かす。右足をわずかに開いて踏み出し、腰が先に切れた直後に
    # 胸、腕の順で左から右へ抜き打つ（左手は鞘を後ろへ引く）。右腕は背の側まで抜けて行き過ぎ、戻って低いまま残心。左手は鞘を
    # 引いたまま動かさない。切っ先をゆっくり右の下段へ下ろし、左足、右足の順に上げて運んで構えへ戻る。
    # 前は立ちから納めた姿へ両足が地面を滑って入れ替わり（滑り 1.1・1.7）、納めた姿のまま 0.54 秒止まっていた。顔は体と逆へ
    # 振れていた（頭の向きは体でなく正面からの角度）ので、相手へ向け直した
    from hito_fumikomi import aida

    ia_l0, ia_r0 = (0.0, tachi["lgf"]), (tachi["rgo"], tachi["rgf"])  # 構えの足（外・前）
    ia_lu, ia_rm = (0.03, -0.36), (0.12, 0.2)  # 後ろへ引いた左足、わずかに開いて踏み出した右足

    def ia_ashi(l, r, lu=0.0, ru_=0.0, lp=0.0, rp=0.0, ly=0.0, ry=38.0):
        return dict(lgo=l[0], lgf=l[1], lgu=lu, lgp=lp, lgy=ly, rgo=r[0], rgf=r[1], rgu=ru_, rgp=rp, rgy=ry)

    def ia_naka(a, b, w):
        return (a[0] + (b[0] - a[0]) * w, a[1] + (b[1] - a[1]) * w)

    # 足だけの並び（Clip の ashi。動きの終わりまで書くので、足は下のキーでなくここで決まる）。運ぶ足は先に上げ、着く所の上で下ろす
    ia_fumi = [
        (0.0, ia_ashi(ia_l0, ia_r0)),
        # 左足を上げて後ろへ引き、つま先で着く。右足はつま先を前へ向け直す
        (0.04, ia_ashi(ia_l0, ia_r0, lp=16)),
        (0.09, ia_ashi(ia_naka(ia_l0, ia_lu, 0.1), ia_r0, lu=0.07, lp=24, ly=6)),
        (0.17, ia_ashi(ia_naka(ia_l0, ia_lu, 0.6), ia_r0, lu=0.11, lp=34, ly=18, ry=32)),
        (0.24, ia_ashi(ia_naka(ia_l0, ia_lu, 0.95), ia_r0, lu=0.05, lp=44, ly=28, ry=24)),
        (0.28, ia_ashi(ia_lu, ia_r0, lp=46, ly=30, ry=18)),
        (0.4, ia_ashi(ia_lu, ia_r0, lp=50, ly=30, ry=12)),
        (0.7, ia_ashi(ia_lu, ia_r0, lp=50, ly=30, ry=12)),
        # 右足を浮かせ、わずかに開いて踏み出す（当たりの直前に着く）
        (0.82, ia_ashi(ia_lu, ia_r0, lp=54, ly=30, rp=18, ry=12)),
        (0.85, ia_ashi(ia_lu, ia_naka(ia_r0, ia_rm, 0.1), ru_=0.07, lp=54, ly=30, rp=20, ry=14)),
        (0.885, ia_ashi(ia_lu, ia_naka(ia_r0, ia_rm, 0.6), ru_=0.1, lp=54, ly=30, rp=8, ry=20)),
        (0.915, ia_ashi(ia_lu, ia_naka(ia_r0, ia_rm, 0.96), ru_=0.04, lp=56, ly=30, rp=-4, ry=24)),
        (0.935, ia_ashi(ia_lu, ia_rm, lp=58, ly=30, ry=26)),
        (1.5, ia_ashi(ia_lu, ia_rm, lp=56, ly=30, ry=26)),
        # 左足を上げて前へ戻す
        (1.54, ia_ashi(ia_naka(ia_lu, ia_l0, 0.06), ia_rm, lu=0.07, lp=40, ly=26, ry=26)),
        (1.63, ia_ashi(ia_naka(ia_lu, ia_l0, 0.55), ia_rm, lu=0.11, lp=24, ly=12, ry=26)),
        (1.72, ia_ashi(ia_naka(ia_lu, ia_l0, 0.95), ia_rm, lu=0.05, lp=8, ly=2, ry=26)),
        (1.77, ia_ashi(ia_l0, ia_rm, ry=26)),
        # 右足を上げて後ろへ引く
        (1.84, ia_ashi(ia_l0, ia_rm, rp=14, ry=26)),
        (1.88, ia_ashi(ia_l0, ia_naka(ia_rm, ia_r0, 0.06), ru_=0.07, rp=20, ry=28)),
        (1.97, ia_ashi(ia_l0, ia_naka(ia_rm, ia_r0, 0.55), ru_=0.1, rp=24, ry=32)),
        (2.07, ia_ashi(ia_l0, ia_naka(ia_rm, ia_r0, 0.95), ru_=0.05, rp=18, ry=36)),
        (2.13, ia_ashi(ia_l0, ia_r0, rp=6)),
        (2.2, ia_ashi(ia_l0, ia_r0)),
    ]

    # 刀を左の腰へ納めて腰を低く畳んだ姿（右手は左の腰の柄、左手は鞘口。顔は相手へ向けたまま顎を引く）
    ia_osame = M(P(
        tachi, hyaw=30, cyaw=12, hy=-0.34, hz=-0.2, hpitch=16, cpitch=6, hdyaw=-4, hdpitch=8,
        ro=-0.58, ru=-0.5, rf=0.3, relb=40, relbz=0.0,
        lo=0.12, lu=-0.62, lf=0.14, lelb=70, lelbz=0.6,
    ), r=ken((-0.4, -0.2, -0.9), (-0.7, -0.6, 0.3)), l=((0, -0.6, 0.8), (-1, 0, 0)))
    # もう一段絞った姿: 腰と胸をさらに左へ巻き、後ろの左脚へ乗って沈む。目だけ上げる
    ia_shibori = P(ia_osame, hyaw=37, cyaw=20, hy=-0.41, hz=-0.23, hx=0.02, hpitch=20, cpitch=9, hdyaw=-2, hdpitch=3, ro=-0.62, ru=-0.47, rf=0.26, lf=0.18)
    # 当たりの姿: 腰が切れ、刀は体の前を水平に通る。左手は鞘を後ろへ引く
    ia_ataru = M(P(
        tachi, hyaw=-18, cyaw=-24, hy=-0.28, hz=0.0, hx=-0.02, hpitch=10, cpitch=2, croll=-3, hdyaw=-6, hdpitch=0,
        ro=0.56, ru=0.02, rf=0.76, relb=70, relbz=0.0,
        lo=0.3, lu=-0.66, lf=-0.36, lelb=70, lelbz=1.0,
    ), r=ken((-0.1, 0.08, 1), (0.9, 0, 0.4)), l=((0, -0.6, 0.8), (-1, 0, 0)))
    # 抜き切った姿（残心）: 右腕は右の真横、胸は右へ開く
    ia_nuki = M(P(
        ia_ataru, hyaw=-27, cyaw=-42, hy=-0.31, hz=0.03, hpitch=9, cpitch=0, croll=-2, hdyaw=-14, hdpitch=1,
        ro=0.84, ru=0.08, rf=0.14, relb=45, relbz=0.5,
        lf=-0.42,
    ), r=ken((0.7, 0.2, 0.7), (0.9, 0.1, -0.4)))
    # 行き過ぎた姿: 右腕が背の側まで抜け、腕に引かれて胸がさらに開く。踏み出した右脚へ沈む
    ia_sugi = P(
        ia_nuki, hyaw=-33, cyaw=-54, hy=-0.36, hz=0.05, hpitch=12, cpitch=-3, croll=-5, hdyaw=-24, hdpitch=2,
        ro=0.8, ru=0.14, rf=-0.22, relb=35, relbz=0.3, rwf=ia_nuki["rwf"] + 10,
        lf=-0.46,
    )
    # 切っ先を右の下段へ下ろした姿
    ia_sageru = M(P(
        ia_nuki, hyaw=-28, cyaw=-22, hy=-0.22, hz=0.06, hpitch=7, cpitch=2, croll=0, hdyaw=-4, hdpitch=4,
        ro=0.62, ru=-0.6, rf=0.22, relb=50, relbz=0.5,
        lo=0.2, lu=-0.74, lf=-0.1, lelb=50, lelbz=0.6,
    ), r=ken((0.5, -0.75, 0.45), (0.6, -0.6, 0.1)))
    iai = Clip("Iai", 2.2, [
        K(0.0, tachi),
        # 右脚に乗って左足を引きながら、腰から先に巻いて刀を左の腰へ運ぶ
        K(0.1, aida(tachi, ia_osame, 0.3, 0.2, 0.12, hx=-0.04)),
        K(0.2, aida(tachi, ia_osame, 0.66, 0.56, 0.48, hx=-0.03)),
        K(0.32, aida(tachi, ia_osame, 0.94, 0.9, 0.88)),
        # 納めて沈み（重さを受けて少し沈み過ぎ、戻る）、息を止める
        K(0.4, ia_osame, hy=-0.37),
        K(0.49, ia_osame),
        K(0.7, ia_osame, hy=-0.345, cyaw=13),
        # もう一段絞る
        K(0.81, ia_shibori),
        K(0.85, ia_shibori, hy=-0.415, hyaw=36),
        # 腰が先に切れ、胸、腕の順で抜く
        K(0.88, aida(ia_shibori, ia_ataru, 0.34, 0.1, 0.03)),
        K(0.905, aida(ia_shibori, ia_ataru, 0.66, 0.34, 0.18)),
        K(0.93, aida(ia_shibori, ia_ataru, 0.92, 0.72, 0.54)),
        K(0.95, ia_ataru),
        K(0.985, ia_nuki, hy=-0.3),
        # 右腕が背の側まで抜けて行き過ぎ、戻って残心
        K(1.05, ia_sugi),
        K(1.24, ia_nuki, hdyaw=-12),
        K(1.48, ia_nuki, hy=-0.3, hdyaw=-10, ru=0.06),
        # 切っ先をゆっくり下ろしながら、左足、右足の順に戻す
        K(1.8, ia_sageru),
        K(2.04, aida(ia_sageru, tachi, 0.62, 0.62, 0.66)),
        K(2.2, tachi),
    ], utsu=0.95, fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), ashi=ia_fumi, memo="狐白のチャージ（KohakuIai）。腰を切る居合。左足を引いて刀を左の腰へ納め、腰を低く畳んで溜める。もう一段絞って右足をわずかに開いて踏み出し、腰が先に切れた直後に左から右へ抜き打つ。右腕が背の側まで抜けて行き過ぎ、左手は鞘を引いたまま低く残心。切っ先をゆっくり下ろして構えへ戻る")

    # 乱舞（KohakuRanbu。5.8 秒。2.1 から 0.3 秒おきに 6 回）。左手で片手の印を結び、刀を脇へ引いて低く沈んで溜め、
    # 刀を水平に伸ばして回りながら斬り続け（半回りごとに 1 回）、最後に頭の上から斬り下ろす。刀を下げて片膝で息を整える
    rb_waki = M(P(
        tachi, hyaw=-40, cyaw=-30, hy=-0.3, hz=-0.04, hpitch=14, hdyaw=36, hdpitch=2,
        ro=0.6, ru=-0.5, rf=-0.4, relb=60, relbz=0.8,
        lo=-0.4, lu=-0.06, lf=0.6, lelb=40, lelbz=0.0,
        lgf=0.24, rgf=-0.24, rgp=30, rgy=40,
    ), r=ken((0.3, -0.2, -0.93), (0.6, -0.6, -0.4)), l=UE_UCHI)

    def rb_mawaru(spin, takasa, ude):
        # 回りながら斬る姿。右腕を外へ水平に伸ばし、切っ先を回る向き（体の前）へ向ける
        return M(P(
            tachi, hyaw=0, cyaw=-16, hy=takasa, hpitch=6, hdyaw=0, hdpitch=2, spin=spin,
            ro=0.84, ru=ude, rf=0.24, relb=75, relbz=0.5,
            lo=0.4, lu=-0.6, lf=-0.3, lelb=60, lelbz=1.0,
            lgf=0.1, rgf=-0.1, lgo=0.1, rgo=0.1, lgp=20, rgp=20, rgy=20, lgy=10,
        ), r=ken((0.3, 0.05, 0.95), (1, 0, 0)), l=SOTO_SHITA)

    # 締めは片手で斬り下ろす（左手は回る間の腰の後ろから横へ開くだけ。頭の上へ回すと肩のそばを通って肘が 1 コマで回る）
    rb_kaburi = M(P(
        or_kakage, spin=960, hy=0.0, lo=0.6, lu=-0.5, lf=-0.2, lelb=60, lelbz=0.9,
    ), r=ken((0, 0.5, -0.86), (0, 1, 0)), l=SOTO_SHITA)
    rb_oroshi = M(P(or_ataru, spin=1080, lo=0.74, lu=-0.36, lf=-0.3, lelb=50, lelbz=0.9), l=SOTO_SHITA)
    rb_hiza = M(P(
        tachi, hyaw=-10, cyaw=0, hy=-0.56, hz=0.02, hpitch=18, cpitch=14, hdpitch=18, spin=1080,
        ro=0.2, ru=-0.84, rf=0.36, relb=30, relbz=0.0,
        lo=-0.06, lu=-0.5, lf=0.56, lelb=40, lelbz=0.0,
        lgf=0.3, rgf=-0.36, rgp=64, lgy=4, rgy=10,
    ), r=ken((0.1, -0.9, 0.4), (0.3, -0.2, 0.9)), l=MAE_SHITA)
    rb_keys = [
        K(0.0, tachi),
        K(0.25, in_),
        K(0.7, in_, hy=-0.1),
        K(1.1, rb_waki),
        K(1.7, rb_waki, hy=-0.35, cyaw=-36, hpitch=18),
        K(1.95, rb_waki, hy=-0.36, cyaw=-38, hpitch=18, lo=0.4, lu=-0.6, lf=-0.1, lelb=60, lelbz=0.8),
    ]
    # 2.1 から 0.3 秒おきに半回りずつ（5 回）。同じ速さで回りながら振りかぶり、3 回り目の終わりに正面で斬り下ろす
    for i in range(5):
        t = 2.1 + 0.3 * i
        rb_keys.append(K(t, rb_mawaru(180.0 * i + 60.0, -0.16 + (0.05 if i % 2 == 0 else -0.03), 0.02 if i % 2 == 0 else -0.14)))
    rb_keys += [
        K(3.45, rb_kaburi),
        K(3.6, rb_oroshi),
        K(3.75, rb_oroshi, hy=-0.33),
        K(4.3, rb_hiza),
        K(4.8, rb_hiza, hy=-0.58, cpitch=18, hdpitch=22),
        K(5.3, rb_hiza, hy=-0.54, cpitch=10, hdpitch=10),
        K(5.8, mawaru(tachi, 1080)),
    ]
    ranbu = Clip("Midare", 5.8, rb_keys, utsu=[2.1 + 0.3 * i for i in range(6)], memo="狐白の乱舞（KohakuRanbu）。左手で片手の印を結び、刀を脇へ引いて低く沈んで溜め、刀を水平に伸ばして回りながら斬り続け、最後に頭の上から斬り下ろす。刀を下げて片膝で息を整える")
    return [kawarimi, kesa, nagi, oroshi, iai, ranbu, kamae(tachi, "狐白の構え。右足を引いた半身で、刀を右の下段に下げる", iki=0.008, mune=1.0)]


# ===== 岩爺（甲賀・数珠・幻術 漆黒）=====
def ganzi(h):
    M = h.mukeru
    # 立ち: 背を伸ばして動じず、数珠を掛けた左手を胸の前に立てる片手拝み。右手は背へ回す
    tachi = M(dict(
        hdpitch=6, hy=-0.01,
        lo=-0.46, lu=-0.36, lf=0.46, lelb=40, lelbz=0.0,
        ro=-0.2, ru=-0.8, rf=-0.3, relb=75, relbz=1.2,
        lgy=14, rgy=14,
    ), l=UE_UCHI, r=((-1, -0.3, 0), (0, 0, -1)))
    # 術（KariGanziJutsu。2.7 秒、1.87 で自分の周りの円）念を解き放つ踏ん張り（2026-12-15 の手直し。#556）
    # 背の右手を前へ回して合掌し、腰を落として数珠を擦りながら念じる（0.1 秒ごとに両手を互い違いに上下）。擦りながら、左足、
    # 右足の順に上げて外へ踏み開き（着くたびに体が沈む）、頭を垂れて背を丸めていく。1.4 で擦る手を止め、合掌を顔の前へ上げ
    # ながら顔を上げて胸いっぱいに吸い、止める。1.74 から腰を落として腹を突き出し、胸、腕の順に両の掌を左右へ押し開く。
    # 開き切ってからさらに反って止まり、重い息とともに腕を下ろして背を丸める。左足、右足の順に上げて寄せ、片手拝みへ戻る。
    # 老人なので、足は小さく低く運び、速く動くのは押し開く所だけ。前は足が一度も地面を離れず、合掌から広げるまでが一息だった
    # gassho と hira は乱舞（GanziShikkoku）も使う。変えない
    gassho = M(P(
        tachi, hy=-0.03, hdpitch=18, cpitch=4,
        ro=-0.47, ru=-0.34, rf=0.5, relb=40, relbz=0.0,
        lo=-0.47, lu=-0.34, lf=0.5,
    ), r=UE_UCHI, l=UE_UCHI)
    hira = ((1, -0.1, 0.3), (0, -0.5, 0.85))
    import math

    from hito_fumikomi import aida

    ju_soto = 0.12  # 外へ踏み開く幅（脚の長さの比）

    def ju_ashi(l=0.0, r=0.0, lu=0.0, ru_=0.0, lp=0.0, rp=0.0):
        # 足は外へ開く幅だけを書く（前後は構えのまま）。開くほどつま先も外へ向ける
        return dict(lgo=l, lgf=0.0, lgu=lu, lgp=lp, lgy=14 + 70 * l, rgo=r, rgf=0.0, rgu=ru_, rgp=rp, rgy=14 + 70 * r)

    def ju_fumu(t0, t1, l, r, hidari):
        # t0 に離れて t1 に着く一歩（足 hidari が True なら左）。l・r は (前の幅, 後の幅)。先に上げ、着く所の上で下ろす
        out = []
        for w, u, p, t in ((0.0, 0.0, 10, t0), (0.08, 0.07, 14, t0 + 0.04), (0.55, 0.13, 10, (t0 + t1) / 2), (0.96, 0.06, 2, t1 - 0.04), (1.0, 0.0, 0, t1)):
            lw, rw = l[0] + (l[1] - l[0]) * w, r[0] + (r[1] - r[0]) * w
            out.append((round(t, 3), ju_ashi(lw, rw, lu=u, lp=p) if hidari else ju_ashi(lw, rw, ru_=u, rp=p)))
        return out

    # 足だけの並び（Clip の ashi。動きの終わりまで書くので、足は下のキーでなくここで決まる）
    ju_fumi = (
        [(0.0, ju_ashi()), (0.6, ju_ashi())]
        + ju_fumu(0.64, 0.86, (0.0, ju_soto), (0.0, 0.0), True)
        + [(1.0, ju_ashi(ju_soto, 0.0))]
        + ju_fumu(1.04, 1.26, (ju_soto, ju_soto), (0.0, ju_soto), False)
        + [(2.28, ju_ashi(ju_soto, ju_soto))]
        + ju_fumu(2.32, 2.49, (ju_soto, 0.0), (ju_soto, ju_soto), True)
        + ju_fumu(2.5, 2.67, (0.0, 0.0), (ju_soto, 0.0), False)
        + [(2.7, ju_ashi())]
    )

    def ju_nen(t):
        # 数珠を擦る間（0.45〜1.4）の体。次第に沈んで頭を垂れ、上げた足の逆の脚へ乗り、着いた所で沈む
        w = (t - 0.45) / 0.95
        yoko = 0.0
        for a, b, muki in ((0.56, 0.9, -1.0), (0.96, 1.3, 1.0)):
            if a < t < b:
                yoko = muki * 0.06 * math.sin(math.pi * (t - a) / (b - a))
        shizumi = 0.035 if abs(t - 0.9) < 0.01 or abs(t - 1.3) < 0.01 else 0.0
        return dict(
            hy=-0.05 - 0.1 * w - shizumi, hx=yoko, hroll=-40 * yoko, croll=30 * yoko, hpitch=2 + 5 * w,
            cpitch=4 + 8 * w, hdpitch=18 + 12 * w,
        )

    keys = [
        K(0.0, tachi),
        # 背の右手は、右の腰の外を回して前へ出す（真っすぐ運ぶと腹を突き抜ける）
        K(0.12, aida(tachi, gassho, 0.3, 0.25, 0.25), ro=0.34, ru=-0.74, rf=-0.1, relb=70, relbz=0.9),
        K(0.24, aida(tachi, gassho, 0.62, 0.55, 0.6), ro=0.24, ru=-0.6, rf=0.4, relb=55, relbz=0.3),
        K(0.34, aida(tachi, gassho, 0.9, 0.85, 0.88), ro=-0.2, ru=-0.42, rf=0.56, relb=45, relbz=0.1),
        K(0.42, gassho, **ju_nen(0.45)),
        K(0.47, gassho, **ju_nen(0.45)),
    ]
    # 数珠を擦る（0.5 から 0.1 秒ごとに両手を互い違いに上下）
    for i in range(10):
        t = 0.5 + 0.1 * i
        zure = 0.045 if i % 2 == 0 else -0.045
        keys.append(K(t, gassho, ru=-0.34 + zure, lu=-0.34 - zure, **ju_nen(t)))
    ju_owari = P(gassho, **ju_nen(1.4))
    # 胸いっぱいに吸った姿: 合掌を顔の前へ上げ、顔を上げて胸を張る
    ju_suu = P(
        gassho, hy=-0.07, hpitch=0, cpitch=-6, hdpitch=-9,
        ro=-0.47, ru=-0.1, rf=0.62, lo=-0.47, lu=-0.1, lf=0.62,
    )
    # 両の掌を左右へ押し開いた姿: 腰を落として腹を突き出し、胸を反らす
    ju_hiraku = M(P(
        tachi, hy=-0.15, hz=0.07, hpitch=-8, cpitch=-12, hdpitch=-10,
        ro=0.82, ru=-0.24, rf=0.36, relb=20, relbz=0.8,
        lo=0.82, lu=-0.24, lf=0.36, lelb=20, lelbz=0.8,
    ), r=hira, l=hira)
    # 開き切ってからさらに反った姿
    ju_soru = P(ju_hiraku, hy=-0.165, hz=0.085, hpitch=-10, cpitch=-15, hdpitch=-15, ro=0.87, ru=-0.18, rf=0.2, lo=0.87, lu=-0.18, lf=0.2)
    # 重い息とともに腕を下ろした姿: 背を丸めて頭が下がる
    ju_orosu = P(ju_hiraku, hy=-0.12, hz=0.03, hpitch=5, cpitch=10, hdpitch=8, ro=0.72, ru=-0.52, rf=0.3, lo=0.72, lu=-0.52, lf=0.3)
    keys += [
        # 擦る手を止め、合掌を上げながら顔を上げて吸う
        K(1.5, aida(ju_owari, ju_suu, 0.45, 0.4, 0.3)),
        K(1.62, ju_suu),
        K(1.74, ju_suu, hy=-0.065, cpitch=-7.5, hdpitch=-11, ru=-0.09, lu=-0.09),
        # 腰を落として腹を突き出し、胸、腕の順に押し開く
        K(1.78, aida(ju_suu, ju_hiraku, 0.4, 0.16, 0.1)),
        K(1.815, aida(ju_suu, ju_hiraku, 0.78, 0.5, 0.36)),
        K(1.845, aida(ju_suu, ju_hiraku, 0.95, 0.85, 0.72)),
        K(1.87, ju_hiraku),
        # さらに反って止まる
        K(1.97, ju_soru),
        K(2.16, ju_soru, hy=-0.16, hdpitch=-13, ru=-0.2, lu=-0.2),
        # 重い息とともに下ろす
        K(2.34, ju_orosu),
        K(2.44, ju_orosu, hy=-0.11, cpitch=8, ru=-0.55, lu=-0.55),
        K(2.58, aida(ju_orosu, tachi, 0.6, 0.6, 0.6)),
        K(2.7, tachi),
    ]
    jutsu = Clip("Jutsu", 2.7, keys, utsu=1.87, fps=60, lag=dict(hips=-0.02, chest=-0.01, head=0.02), ashi=ju_fumi, memo="岩爺の術（KariGanziJutsu）。念を解き放つ踏ん張り。合掌して腰を落とし、数珠を擦りながら左足、右足の順に上げて外へ踏み開き、頭を垂れていく。顔を上げて胸いっぱいに吸って止め、腹を突き出して反りながら両の掌を左右へ押し開く。反ったまま止まり、重い息とともに腕を下ろして片手拝みへ戻る")
    # ----- 通常の連撃・乱舞（#194 の本人の試遊 2026-11-24「通常攻撃とチャージが既製品のまま」「無双乱舞を撃ってこない」）-----
    # 数珠は右手に下げて打つ。左手は片手拝みのまま動かさない（動じない老人）
    # 1 段目（GanziHarai。0.9 秒、0.55 で当たる）。背の右手を外へ大きく引き、数珠を右から左へ水平に払う
    ha_hiki = M(P(
        tachi, cyaw=-34, hyaw=-10, hy=-0.03, hdyaw=14,
        ro=0.86, ru=0.1, rf=-0.12, relb=75, relbz=0.9,
    ), r=((1, 0.2, -0.3), (0, 0, 1)))
    ha_waki = P(tachi, cyaw=-14, ro=0.56, ru=-0.62, rf=-0.2, relb=75, relbz=0.9)
    ha_ataru = M(P(
        tachi, cyaw=16, hyaw=4, hy=-0.06, hz=0.08, hpitch=5,
        ro=0.04, ru=-0.04, rf=0.96, relb=60, relbz=0.0,
        lgf=0.18, rgf=-0.06,
    ), r=((-0.3, 0, 1), (-1, 0, -0.3)))
    ha_nuki = M(P(
        ha_ataru, cyaw=40, hyaw=10,
        ro=-0.62, ru=-0.14, rf=0.56, relb=50,
    ), r=((-1, 0, 0.3), (-0.3, 0, -1)))
    harai = Clip("Harai", 0.9, [
        K(0.0, tachi),
        K(0.14, ha_waki),
        K(0.3, ha_hiki),
        K(0.42, ha_hiki, cyaw=-38),
        K(0.55, ha_ataru),
        K(0.66, ha_nuki),
        K(0.9, tachi),
    ], utsu=0.55, fps=30, memo="岩爺の通常 1 段目（GanziHarai）。背の右手を外へ大きく引き、数珠を右から左へ水平に払う。左手は片手拝みのまま")

    # 2 段目（GanziKaeshi。0.75 秒、0.4 で当たる）。左肩の前へ流れた数珠を、手の甲から左から右へ打ち返す
    ka_tame = M(P(
        tachi, cyaw=40, hyaw=10, hy=-0.06, hz=0.04, hdyaw=-16,
        ro=-0.66, ru=0.12, rf=0.5, relb=60, relbz=0.0,
        lgf=0.16, rgf=-0.06,
    ), r=((-1, 0.2, 0.1), (0, 0, -1)))
    ka_ataru = M(P(
        tachi, cyaw=-12, hyaw=-4, hy=-0.07, hz=0.1, hpitch=5,
        ro=0.22, ru=0.0, rf=0.95, relb=70, relbz=0.0,
        lgf=0.2, rgf=-0.06,
    ), r=((0.3, 0, 1), (-1, 0, 0.3)))
    ka_nuki = M(P(
        ka_ataru, cyaw=-36, hyaw=-10,
        ro=0.84, ru=-0.04, rf=0.24, relb=75, relbz=0.5,
    ), r=((1, 0, 0.2), (-0.2, 0, 1)))
    kaeshi = Clip("Uchikaeshi", 0.75, [
        K(0.0, tachi),
        K(0.16, ka_tame),
        K(0.4, ka_ataru),
        K(0.5, ka_nuki),
        K(0.63, ha_waki, cyaw=-16),
        K(0.75, tachi),
    ], utsu=0.4, fps=60, memo="岩爺の通常 2 段目（GanziKaeshi）。左肩の前へ流れた数珠を、手の甲から左から右へ打ち返す")

    # 3 段目（GanziKatsu。1.9 秒、0.8 で当たる）。両手を腰の脇へ引いて胸を張って息を吸い、踏み込んで両の掌を前へ突き出す（喝）
    kt_hiki = M(P(
        tachi, hy=-0.07, hz=-0.04, hpitch=-4, cpitch=-8, hdpitch=-8,
        ro=0.3, ru=-0.5, rf=-0.22, relb=60, relbz=1.2,
        lo=0.3, lu=-0.5, lf=-0.22, lelb=60, lelbz=1.2,
    ), r=UE_MAE, l=UE_MAE)
    kt_osu = M(P(
        tachi, hy=-0.12, hz=0.14, hpitch=12, cpitch=6, hdpitch=2,
        ro=-0.08, ru=0.0, rf=0.97, relb=60, relbz=0.0,
        lo=-0.08, lu=0.0, lf=0.97, lelb=60, lelbz=0.0,
        lgf=0.26, rgf=-0.12, rgp=24,
    ), r=UE_MAE, l=UE_MAE)
    katsu = Clip("Katsu", 1.9, [
        K(0.0, tachi),
        K(0.32, kt_hiki),
        K(0.68, kt_hiki, hy=-0.09, cpitch=-12, hdpitch=-10),
        K(0.8, kt_osu),
        K(0.92, kt_osu, hz=0.16, ru=0.03, lu=0.03),
        K(1.35, kt_osu, hy=-0.1, hpitch=9),
        K(1.9, tachi),
    ], utsu=0.8, fps=30, memo="岩爺の通常 3 段目（GanziKatsu）。両手を腰の脇へ引いて胸を張って息を吸い、踏み込んで両の掌を前へ突き出す（喝）")

    # 乱舞（GanziShikkoku。6.0 秒。2.3 から 0.35 秒おきに 5 回）。幻術 漆黒。合掌して数珠を擦りながら深く念じ、数珠を頭の上へ
    # 掲げ、両腕を左右へ払い下ろしては掲げ直して闇を広げ、最後に両手を前で打ち合わせる。合掌のまま肩で息をする
    kakageru = M(P(
        tachi, hy=0.0, hdpitch=-14, cpitch=-8,
        ro=0.16, ru=0.95, rf=0.1, relb=80, relbz=0.0,
        lo=0.16, lu=0.95, lf=0.1, lelb=80, lelbz=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    harau = M(P(
        tachi, hy=-0.12, hz=0.03, hdpitch=-4, cpitch=8,
        ro=0.84, ru=-0.36, rf=0.3, relb=20, relbz=0.8,
        lo=0.84, lu=-0.36, lf=0.3, lelb=20, lelbz=0.8,
        lgo=0.08, rgo=0.08,
    ), r=hira, l=hira)
    utsu_te = M(P(
        gassho, hy=-0.16, hz=0.08, hpitch=14, cpitch=10, hdpitch=4,
        ro=-0.44, ru=-0.1, rf=0.74, lo=-0.44, lu=-0.1, lf=0.74,
        lgf=0.2, rgf=-0.08,
    ), r=UE_UCHI, l=UE_UCHI)
    sk_keys = [K(0.0, tachi), K(0.45, gassho)]
    for i in range(12):
        t = 0.5 + 0.1 * i
        zure = 0.035 if i % 2 == 0 else -0.035
        fukasa = i / 11.0
        sk_keys.append(K(t, gassho, ru=-0.34 + zure, lu=-0.34 - zure, hy=-0.03 - 0.08 * fukasa, hdpitch=18 + 12 * fukasa, cpitch=4 + 8 * fukasa))
    sk_keys.append(K(2.08, kakageru))
    for i in range(4):
        t = 2.3 + 0.35 * i
        sk_keys.append(K(t, harau, hy=-0.12 - 0.02 * i))
        sk_keys.append(K(t + 0.2, kakageru, hy=-0.02))
    sk_keys += [
        K(3.7, utsu_te),
        K(3.95, utsu_te, hy=-0.18, hdpitch=10),
        K(4.5, gassho, hy=-0.12, hpitch=10, hdpitch=24, cpitch=12),
        K(5.0, gassho, hy=-0.09, hpitch=8, hdpitch=18, cpitch=6),
        K(5.5, gassho, hy=-0.1, hpitch=8, hdpitch=22, cpitch=11),
        K(6.0, tachi),
    ]
    shikkoku = Clip("Shikkoku", 6.0, sk_keys, utsu=[2.3 + 0.35 * i for i in range(5)], memo="岩爺の乱舞（GanziShikkoku）。幻術 漆黒。合掌して数珠を擦りながら深く念じ、数珠を頭の上へ掲げ、両腕を左右へ払い下ろしては掲げ直して闇を広げ、最後に両手を前で打ち合わせる。合掌のまま肩で息をする")
    return [jutsu, harai, kaeshi, katsu, shikkoku, kamae(tachi, "岩爺の構え。背を伸ばして動じず、左手を胸の前に立てる片手拝み。右手は背へ回す", length=4.0, iki=0.006, mune=0.8)]


# ===== 令（伊賀・匕首・里を守る立場）=====
def sakate(saki, ude):
    """逆手に握った右手の向き（Buki.luau の boneMigi の Aikuchi。切っ先が小指の側 = 親指の逆へ出る）。saki は切っ先を向けたい向き、
    ude は指（拳）のおおよその向き（o 外・u 上・f 前。saki と平行にしない）。指は saki に直交させ、掌は指と親指の側（切っ先の逆）から決める"""

    def norm3(v):
        n = sum(x * x for x in v) ** 0.5
        return tuple(x / n for x in v)

    b = norm3(saki)
    d = sum(x * y for x, y in zip(ude, b))
    f = norm3(tuple(x - d * y for x, y in zip(ude, b)))
    # 掌 = 指 × 親指の側（ken と同じ）。親指の側は切っ先の逆
    hira = (f[2] * b[1] - f[1] * b[2], f[0] * b[2] - f[2] * b[0], f[1] * b[0] - f[0] * b[1])
    return (f, hira)


def rei(h):
    M = h.mukeru
    # 右手に逆手の匕首（#210 の本人の試遊 2026-11-29「何やってるか明確になるようにモーションと武器再検討して」）。右手の向きは
    # sakate(切っ先の向き, 拳のおおよその向き)。振りの間は切っ先を外・下へ向け、刃の根元から切っ先までの帯（軌跡）が上からも横からも見える
    # 立ち: 膝を落として足を開き、逆手の匕首を胸の前に横たえ（切っ先は左前）、左腕を後ろへ広げて背の者をかばう
    tachi = M(dict(
        hy=-0.07, hyaw=-14, cyaw=-6, hpitch=3, hdpitch=2,
        ro=-0.02, ru=-0.24, rf=0.62, relb=55, relbz=0.2,
        lo=0.6, lu=-0.62, lf=-0.22, lelb=20, lelbz=1.0,
        lgo=0.1, rgo=0.08, lgf=0.12, rgf=-0.1, rgy=24, lgy=6,
    ), r=sakate((-0.8, -0.25, 0.55), (-0.2, 0.6, 0.6)), l=((0.5, -0.8, -0.2), (0, 0, -1)))
    uke = ((-0.8, 0.6, 0), (0, 0, 1))  # 受けの左手
    # 攻撃（1.0 秒、0.3 で当たる。型を出さない設定の間だけ）。左腕で受けを作って踏み込み、逆手の匕首を右から左へ横に斬り、すぐ守りへ戻る
    tame = M(P(
        tachi, hyaw=-24, cyaw=-34, hy=-0.1,
        ro=0.8, ru=0.1, rf=0.1, relb=70, relbz=0.6,
        lo=-0.05, lu=-0.1, lf=0.66, lelb=50, lelbz=0.0,
    ), r=sakate((0.6, -0.4, -0.7), (1, 0.3, -0.1)), l=uke)
    kiru = M(P(
        tachi, hyaw=0, cyaw=16, hy=-0.14, hz=0.12, hpitch=8,
        ro=0.0, ru=0.0, rf=0.95, relb=65, relbz=0.0,
        lo=0.55, lu=-0.45, lf=-0.2,
        rgf=0.26, rgy=10, lgp=18,
    ), r=sakate((-0.35, -0.6, 0.72), (0, 0.6, 0.6)))
    nuki = M(P(kiru, hyaw=10, cyaw=46, ro=-0.7, ru=-0.1, rf=0.5), r=sakate((-0.75, -0.3, -0.6), (-0.6, 0.5, 0.3)))
    kogeki = Clip("Kogeki", 1.0, [
        K(0.0, tachi),
        K(0.15, tame),
        K(0.3, kiru),
        K(0.42, nuki),
        K(0.62, nuki, hy=-0.1, ru=-0.14),
        K(1.0, tachi),
    ], utsu=0.3, fps=30, furi=(0.15, 0.48), memo="令の攻撃。左腕で受けを作って踏み込み、逆手の匕首を右から左へ横に斬り、すぐ守りへ戻る")
    # ----- 型（#207・#210）-----
    # 型は Config.luau の Kata 節の MikataKojin（#332 で Tsuiju 節の Kata の Kojin から移した）。動きの名前は型 ID と同じ。秒・当たりは #207 のまま。
    # 2026-12-02（#207 の本人の試遊「令のモーションが縮こまっていてかっこわるかった」）に、大きく振る型の共通の部品
    # （furi_no_karada・furi_no_kagi）で作り直した。前は膝を落としたまま匕首を胸の高さで水平に振っていた。
    # 1 段目は高い所から斜めに斬り下ろし、2 段目は低い所から斜めに斬り上げて、先が頭の上と膝の高さを行き来する
    ushiro = dict(lo=0.62, lu=-0.38, lf=-0.36, lelb=30, lelbz=1.0)  # 斬る間、後ろへ流す左腕
    # 1 段目（ReiNagi。0.6 秒、0.3 で当たる）。伸び上がって匕首を右肩の上へ高く振りかぶり（切っ先は上・後ろ）、右足を大きく踏み込んで
    # 右上から左下へ斜めに斬り下ろし、左の腰の外まで振り抜いて残す
    nk, na, nn = furi_no_karada(tachi, 1, "r")
    # 振りかぶった手は肩より上・体の外。手の角度は、切っ先が上・後ろを向き、匕首が頭に掛からない組を
    # 総当たりで選んで書いた（手を頭のすぐ横まで寄せると、握った匕首の根元が頭に掛かる）
    n_hiki = M(P(
        nk, ro=0.9, ru=0.34, rf=-0.2, relb=85, relbz=0.4, rtw=-45, rwf=-42, rws=30,
        lo=-0.05, lu=-0.02, lf=0.82, lelb=50, lelbz=0.0,
    ), l=uke)
    n_ataru = M(P(na, ro=-0.06, ru=0.04, rf=0.97, relb=65, relbz=0.0, **ushiro), r=sakate((-0.6, -0.3, 0.74), (0.3, 0.5, 0.8)))
    n_nuki = M(P(nn, ro=-0.8, ru=-0.42, rf=0.36, relb=45, relbz=0.0, **ushiro), r=sakate((-0.55, -0.45, -0.7), (-0.7, -0.5, 0.3)))
    nagi = Clip("ReiNagi", 0.6, furi_no_kagi(
        0.6, 0.3, tachi, n_hiki, n_ataru, n_nuki, tame=dict(ru=0.38, cyaw=-50), nokoshi=dict(ru=-0.46, hpitch=13),
    ), utsu=0.3, fps=30, furi=(0.14, 0.44), memo="令の通常 1 段目（ReiNagi）。伸び上がって匕首を右肩の上へ高く振りかぶり、右足を大きく踏み込んで右上から左下へ斜めに斬り下ろし、左の腰の外まで振り抜いて残す")

    # 2 段目（ReiKaeshi。0.7 秒、0.25 で当たる）。左の腰へ流れた匕首を低く溜め、左足で大きく踏み込んで左下から右上へ斜めに斬り上げ、
    # 伸び上がって匕首を右の頭上へ高く残す（左腕は逆の左下へ伸ばす）
    kk, ka, kn = furi_no_karada(tachi, -1, "l", nobi=-0.12)
    k_tame = M(P(
        kk, hpitch=8, cpitch=4,
        ro=-0.72, ru=-0.42, rf=0.4, relb=50, relbz=0.0,
        lo=0.5, lu=-0.5, lf=-0.1, lelb=30, lelbz=0.8,
    ), r=sakate((-0.55, -0.5, -0.65), (-0.7, -0.4, 0.4)))
    k_ataru = M(P(
        ka, ro=0.14, ru=0.12, rf=0.96, relb=70, relbz=0.0,
        lo=0.4, lu=-0.55, lf=-0.4, lelb=40, lelbz=1.0,
    ), r=sakate((0.55, 0.3, 0.78), (-0.3, 0.6, 0.7)))
    # 残す手も頭の横・外。手の角度は 1 段目の振りかぶりと同じ決め方（切っ先は上・少し後ろ）
    k_nuki = P(
        kn, hy=tachi["hy"] + 0.04, hpitch=2, cpitch=-6, hdpitch=-6,
        ro=0.8, ru=0.5, rf=0.2, relb=85, relbz=0.3, rtw=-90, rwf=-14, rws=30,
        lo=0.62, lu=-0.6, lf=-0.2, lelb=30, lelbz=0.8,
        lgp=10, rgp=36,
    )
    kaeshi = Clip("ReiKaeshi", 0.7, furi_no_kagi(
        0.7, 0.25, tachi, k_tame, k_ataru, k_nuki, tame=dict(hy=tachi["hy"] - 0.15), nokoshi=dict(ru=0.54, hy=tachi["hy"] + 0.02),
    ), utsu=0.25, fps=30, furi=(0.11, 0.42), memo="令の通常 2 段目（ReiKaeshi）。左の腰へ流れた匕首を低く溜め、左足で大きく踏み込んで左下から右上へ斜めに斬り上げ、伸び上がって匕首を右の頭上へ高く残す")

    # チャージ（ReiMawari。1.3 秒、0.6 で当たる）。右へ体をねじって深く沈み、匕首を持つ腕を外へ伸ばして、沈んだ所から伸び上がりながら
    # ひと回りして周りを斬り払い（軌跡が昇る渦になる）、頭上まで上がった匕首を左下へ斬り下ろして残し、守りの構えへ戻る
    m_shizumu = M(P(
        tachi, hyaw=-34, cyaw=-44, hy=-0.36, hpitch=12, hdpitch=4,
        ro=0.8, ru=-0.3, rf=-0.2, relb=30, relbz=0.6,
        lo=-0.3, lu=-0.2, lf=0.56, lelb=50, lelbz=0.0,
        lgo=0.16, rgo=0.14,
    ), r=sakate((0.6, -0.5, -0.6), (0.8, 0.5, 0.2)), l=uke)

    def m_mawaru(spin, takasa, ude, te=None):
        # 回りながら斬り払う姿。右腕を外へ伸ばし、切っ先を外へ。左腕は後ろへ流す。takasa と ude を上げていくと昇る渦になる。
        # te は前の姿の手の角度（ねじりと手首）。渡すと解き直さずにそのまま使う（回る間に前腕が裏返らない）
        soto = (1.0 - ude * ude - 0.25 * 0.25) ** 0.5 * 0.97
        pose = P(
            tachi, hyaw=0, cyaw=-12, hy=takasa, hpitch=6, spin=spin,
            ro=soto, ru=ude, rf=0.25, relb=75, relbz=0.4,
            lo=0.5, lu=-0.56, lf=-0.3, lelb=40, lelbz=1.0,
            lgo=0.1, rgo=0.1, lgf=0.06, rgf=-0.06, lgp=16, rgp=16,
        )
        if te:
            return P(pose, rtw=te["rtw"], rwf=te["rwf"], rws=te["rws"])
        return M(pose, r=sakate((0.9, -0.42, 0.1), (0.7, 0.7, 0.0)))

    m_hikui = m_mawaru(170, -0.24, -0.12)
    m_zanshin = M(P(
        tachi, hyaw=8, cyaw=50, hy=-0.24, hz=0.1, hpitch=11, spin=360,
        ro=-0.76, ru=-0.4, rf=0.42, relb=45, relbz=0.0,
        lo=0.6, lu=-0.42, lf=-0.3, lelb=30, lelbz=1.0,
        lgo=0.14, rgo=0.12, rgf=0.2, lgp=20,
    ), r=sakate((-0.55, -0.45, -0.7), (-0.7, -0.5, 0.3)))
    mawari = Clip("ReiMawari", 1.3, [
        K(0.0, tachi),
        K(0.2, m_shizumu),
        K(0.42, m_shizumu, hy=-0.4, cyaw=-50, hpitch=14),
        K(0.6, m_hikui),
        K(0.78, m_mawaru(360, -0.02, 0.5, m_hikui)),
        K(0.92, m_zanshin),
        K(1.14, m_zanshin, hy=-0.22, ru=-0.44),
        K(1.3, mawaru(tachi, 360)),
    ], utsu=0.6, fps=30, furi=(0.4, 0.98), memo="令のチャージ（ReiMawari）。右へ体をねじって深く沈み、匕首を持つ腕を外へ伸ばして、伸び上がりながらひと回りして周りを斬り払い、頭上まで上がった匕首を左下へ斬り下ろして残す")
    import hito_koga3_ranbu

    ranbu = hito_koga3_ranbu.rei_ranbu(h, tachi)
    return [kogeki, nagi, kaeshi, mawari, ranbu, kamae(tachi, "令の構え。膝を落として足を開き、逆手の匕首を胸の前に横たえ、左腕を後ろへ広げて背の者をかばう", iki=0.01)]


# ===== 結（伊賀・扇子・花吹雪・後方支援）=====
def yui(h):
    M = h.mukeru
    # 右手の扇子は開いた掌の続きに持つ（Buki.luau の boneMigi の Sensu。扇の伸びる向き = 指の向き、面の法線 = 掌の向く向き）。
    # 手の向き r は (扇の先の向き, 面の向く向き)。当たるコマでは面を前（相手）へ向ける（#208 の本人の試遊 2026-11-29
    # 「通常攻撃した時に扇子の面が敵に当たるように」）
    # 立ち: 足をそろえて背を伸ばし、開いた扇子を胸の前に立てて面を前へ向ける。左手は袖を押さえるように体の横へ下ろす。顎を上げる
    tachi = M(dict(
        hpitch=-2, hdpitch=-5,
        ro=-0.18, ru=-0.24, rf=0.5, relb=50, relbz=0.0,
        lo=0.3, lu=-0.8, lf=0.1, lelb=35, lelbz=0.3,
        lgy=8, rgy=8,
    ), r=((-0.25, 0.95, 0.15), (0.05, -0.15, 1)))
    # 攻撃（1.1 秒、0.3 で当たる。型を出さない設定の間だけ）。その場から動かず、扇子を左肩の前へ引き寄せ、前へ押し出してあおぐ
    hiku = M(P(
        tachi, cyaw=22, hdpitch=0, ro=-0.56, ru=-0.04, rf=0.5, lo=0.2, lu=-0.6, lf=0.3,
    ), r=((-0.4, 0.9, 0.1), (0.3, 0, 0.95)))
    osu = M(P(
        tachi, hz=0.05, hpitch=7, cpitch=6, hdpitch=2, hy=-0.03, cyaw=-10,
        ro=0.0, ru=0.06, rf=0.97, relb=60,
        lo=0.4, lu=-0.6, lf=-0.1, lelb=30,
    ), r=((0, 0.8, 0.6), (0, -0.6, 0.8)))
    kogeki = Clip("Kogeki", 1.1, [
        K(0.0, tachi),
        K(0.16, hiku),
        K(0.3, osu),
        K(0.48, osu, ru=-0.1, hpitch=9),
        K(0.76, osu, ru=-0.14, hpitch=6),
        K(1.1, tachi),
    ], utsu=0.3, fps=30, memo="結の攻撃。その場から動かず、扇子を左肩の前へ引き寄せ、面を前へ向けて押し出してあおぐ")
    # ----- 型（#207・#208 の本人の依頼 2026-11-29「扇子をつかって花吹雪で攻撃する感じ。範囲大きめで」）-----
    # 足は動かさない（後方支援）。腰と胸で大きく振る
    # 1 段目（YuiAogi。0.9 秒、0.4 で当たる）。扇子を右肩の後ろへ高く振りかぶり、面を前へ向けたまま前へ大きくあおぎ下ろして
    # 花吹雪を前へ送る。左下へ振り抜く
    a_hiki = M(P(
        tachi, hyaw=-10, cyaw=-34, hy=-0.05, hdyaw=10, hdpitch=-2,
        ro=0.5, ru=0.62, rf=-0.2, relb=80, relbz=0.5,
        lo=0.1, lu=-0.15, lf=0.8, lelb=40, lelbz=0.0,
    ), r=((0.3, 0.8, -0.5), (0.1, 0.5, 0.85)), l=MAE_SHITA)
    a_aogu = M(P(
        tachi, hyaw=4, cyaw=14, hy=-0.1, hz=0.05, hpitch=8, hdpitch=-2,
        ro=0.0, ru=0.12, rf=0.97, relb=60, relbz=0.0,
        lo=0.5, lu=-0.6, lf=-0.15, lelb=30, lelbz=0.6,
    ), r=((0, 0.8, 0.6), (0, -0.6, 0.8)), l=SOTO_SHITA)
    a_nuki = M(P(
        a_aogu, hyaw=10, cyaw=40, hy=-0.14, hpitch=12, hdyaw=-8,
        ro=-0.45, ru=-0.5, rf=0.7, relb=45, relbz=0.0,
    ), r=((-0.3, -0.2, 0.93), (-0.2, -0.95, -0.25)))
    aogi = Clip("YuiAogi", 0.9, [
        K(0.0, tachi),
        K(0.2, a_hiki),
        K(0.3, a_hiki, cyaw=-40, ru=0.68, hy=-0.06),
        K(0.4, a_aogu),
        K(0.5, a_nuki),
        K(0.68, a_nuki, ru=-0.54, hy=-0.12),
        K(0.9, tachi),
    ], utsu=0.4, fps=30, memo="結の通常 1 段目（YuiAogi）。扇子を右肩の後ろへ高く振りかぶり、面を前へ向けたまま前へ大きくあおぎ下ろして花吹雪を送る。足は動かさない")

    # 2 段目（YuiKaeshi。0.9 秒、0.35 で当たる）。左の腰へ流れた扇子を、手の甲から前へ大きくあおぎ上げて返し、右上へ高く振り抜く。
    # 左手が後を追って前へ伸びる
    y_hiki = M(P(
        tachi, hyaw=10, cyaw=44, hy=-0.1, hdyaw=-10,
        ro=-0.6, ru=-0.45, rf=0.45, relb=50, relbz=0.0,
        lo=0.4, lu=-0.66, lf=0.0, lelb=30, lelbz=0.4,
    ), r=((-0.7, -0.4, 0.6), (-0.3, -0.3, -0.9)), l=SOTO_SHITA)
    y_aogu = M(P(
        tachi, hyaw=-4, cyaw=-12, hy=-0.08, hz=0.05, hpitch=4, hdpitch=-2,
        ro=0.12, ru=0.2, rf=0.95, relb=60, relbz=0.0,
        lo=0.2, lu=-0.3, lf=0.6, lelb=50, lelbz=0.0,
    ), r=((0.1, 0.9, 0.4), (0, 0.4, -0.9)), l=MAE_SHITA)
    y_nuki = M(P(
        y_aogu, hyaw=-12, cyaw=-46, hdyaw=10, hy=-0.04, hpitch=-2,
        ro=0.78, ru=0.48, rf=0.1, relb=75, relbz=0.3,
        lo=0.3, lu=-0.15, lf=0.8, lelb=50, lelbz=0.0,
    ), r=((0.6, 0.8, 0.0), (-0.3, 0.2, -0.93)), l=MAE_SHITA)
    kaeshi = Clip("YuiKaeshi", 0.9, [
        K(0.0, tachi),
        K(0.18, y_hiki),
        K(0.35, y_aogu),
        K(0.46, y_nuki),
        K(0.66, y_nuki, lu=-0.2, lo=0.22, ru=0.52),
        K(0.9, tachi),
    ], utsu=0.35, fps=30, memo="結の通常 2 段目（YuiKaeshi）。左の腰へ流れた扇子を、面を前へ向けて前へ大きくあおぎ上げて返し、右上へ高く振り抜く。左手が後を追って前へ伸びる")

    # チャージ（YuiHanafubuki。1.6 秒、0.8 で当たる）。扇子を頭の上へ掲げ、面を外へ見せながらつま先でひと回り舞い、正面で面を前へ
    # 向けて振り下ろし、両腕を左右へ大きく開いて花吹雪を周りへ散らす。開いた扇子の面を前へ見せて少し残す
    h_ageru = M(P(
        tachi, hy=-0.06, hdpitch=-8, cyaw=-10,
        ro=0.2, ru=0.4, rf=0.7, relb=60, relbz=0.0,
        lo=0.6, lu=-0.4, lf=0.3, lelb=30, lelbz=0.3,
    ), r=((0, 0.95, 0.3), (0, -0.3, 0.95)), l=SOTO_SHITA)

    def h_mau(spin, takasa):
        # つま先で回る姿。扇子を頭の上に立てて面を前へ、左腕は肩の高さで外へ
        return M(P(
            tachi, hy=takasa, hpitch=-3, cpitch=-6, hdpitch=-10, spin=spin,
            ro=0.25, ru=0.9, rf=0.2, relb=75, relbz=0.2,
            lo=0.84, lu=-0.1, lf=0.1, lelb=60, lelbz=0.3,
            lgp=26, rgp=26, lgf=0.04, rgf=-0.04,
        ), r=((0, 1, 0.1), (0, -0.1, 1)), l=SOTO_SHITA)

    h_furu = M(P(
        tachi, hy=-0.1, hz=0.03, hpitch=5, hdpitch=-6, spin=360,
        ro=0.3, ru=0.3, rf=0.85, relb=60, relbz=0.2,
        lo=0.66, lu=0.0, lf=0.66, lelb=60, lelbz=0.2,
        lgo=0.05, rgo=0.05,
    ), r=((0.1, 0.75, 0.65), (0, -0.65, 0.75)), l=SOTO_SHITA)
    h_hiraku = M(P(
        h_furu, hy=-0.17, hpitch=8, cpitch=4, hdpitch=-2,
        ro=0.86, ru=-0.1, rf=0.4, relb=40, relbz=0.4,
        lo=0.86, lu=-0.18, lf=0.4, lelb=40, lelbz=0.4,
    ), r=((0.9, 0.3, 0.3), (-0.3, 0, 0.95)), l=SOTO_SHITA)
    hanafubuki = Clip("YuiHanafubuki", 1.6, [
        K(0.0, tachi),
        K(0.18, h_ageru),
        K(0.44, h_mau(180, 0.03)),
        K(0.68, h_mau(360, 0.04)),
        K(0.8, h_furu),
        K(0.92, h_hiraku),
        K(1.25, h_hiraku, hy=-0.15, ru=-0.14, lu=-0.22),
        K(1.6, mawaru(tachi, 360)),
    ], utsu=0.8, fps=30, memo="結のチャージ（YuiHanafubuki）。扇子を頭の上へ掲げて面を見せながらつま先でひと回り舞い、正面で面を前へ向けて振り下ろし、両腕を左右へ大きく開く。開いた姿を少し残す")
    # 無双乱舞（YuiRanbu。#696）は、甲賀3 の乱舞の別のファイルに書く
    import hito_koga3_ranbu

    ranbu = hito_koga3_ranbu.yui_ranbu(h, tachi)
    return [kogeki, aogi, kaeshi, hanafubuki, ranbu, kamae(tachi, "結の構え。足をそろえて背を伸ばし、開いた扇子を胸の前に立てて面を前へ向ける。左手は体の横", iki=0.007, mune=1.0)]


# ===== 餡音（伊賀・団子の串・影縫い・陽気でお調子者）=====
def anne(h):
    M = h.mukeru
    # 右手に団子の串（#207 の PM判断 2026-11-29 17:15。Buki.luau の boneMigi の Dango。串の伸びる向き = 指の向き）。右手の向き r は
    # (串の先の向き, 掌の向く向き)。握りから先まで 2.8 スタッド（体の高さの半分ほど）あるので、団子が頭と地面に入らない向きにする。
    # 突きと払いは振りの間（furi）だけ軌跡を引く（串に沿う帯と、先を掌の向く向きに横切る帯。UgokiController）
    # 立ち: 団子の串を右肩に担ぎ（先は上・外・少し後ろ。団子が頭の右に出る）、左手を腰に当て、腰を振って立つ
    KATSUGU = ((0.5, 0.78, -0.37), (-0.8, 0.55, 0.15))
    tachi = M(dict(
        hx=0.04, hroll=5, hdroll=-8, croll=-3,
        ro=0.16, ru=0.02, rf=0.36, relb=20, relbz=0.0,
        lo=0.42, lu=-0.6, lf=0.0, lelb=85, lelbz=0.7,
        lgy=10, rgy=22, rgf=0.06, rgo=0.04,
    ), r=KATSUGU, l=KOSHI)
    # 攻撃（1.0 秒、0.3 で当たる）。跳ねて串を頭の上へ掲げ、片足を上げて相手の足もとの影へ投げつけ（影縫い）、跳ね起きて串を掲げる
    haneru = M(P(
        tachi, hx=0.0, hroll=0, hy=0.05, hdroll=0, hdpitch=-6, croll=0,
        ro=0.34, ru=0.94, rf=0.24, relb=75,
        lo=0.82, lu=-0.1, lf=0.2, lelb=20, lelbz=0.8,
        lgp=28, rgp=28, rgf=0.0, rgo=0.0,
    ), r=UE_MAE, l=SOTO_SHITA)
    nuu = M(P(
        tachi, hx=0.02, hroll=0, hy=-0.12, hz=0.06, hpitch=24, cpitch=18, hdroll=0, hdpitch=6, croll=0,
        ro=0.0, ru=-0.5, rf=0.84, relb=60,
        lo=0.86, lu=-0.2, lf=-0.3, lelb=20, lelbz=0.9,
        rgf=0.1, rgo=0.0, lgf=-0.34, lgu=0.26, lgp=50,
    ), r=((0, -0.7, 0.7), (0, -0.7, -0.7)))
    kakageru = M(P(
        tachi, hy=0.03, hdroll=10, hdpitch=-4, ro=0.42, ru=0.72, rf=0.3, relb=75, lgp=16, rgp=16,
    ), r=UE_MAE)
    kogeki = Clip("Kogeki", 1.0, [
        K(0.0, tachi),
        K(0.14, haneru),
        K(0.3, nuu),
        K(0.5, nuu, hy=-0.08, lgu=0.2),
        K(0.74, kakageru),
        K(1.0, tachi),
    ], utsu=0.3, fps=30, memo="餡音の攻撃。跳ねて串を頭の上へ掲げ、片足を上げて相手の足もとの影へ投げつけ（影縫い）、跳ね起きて串を掲げる")
    # 構えは弾む（1 回のくり返しに 2 回）
    hazumu = P(tachi, hy=-0.035, hdroll=-3)
    k = Clip("Kamae", 2.4, [
        K(0.0, tachi), K(0.6, hazumu), K(1.2, tachi, hdroll=6, hroll=3), K(1.8, hazumu, hdroll=2), K(2.4, tachi),
    ], loop=True, fps=10, memo="餡音の構え。団子の串を右肩に担ぎ、左手を腰に当て、弾みながら首を左右に傾ける")
    # ----- 型（#207 の本人の試遊 2026-11-29）-----
    # 2026-12-02（#207 の本人の試遊「アンネの攻撃モーション、もうすこしかっこよくなんないかな？」）に、通常の 2 段を大きく振る型の
    # 共通の部品（furi_no_karada・furi_no_kagi）で作り直した。前は突きが腰の高さからの短い突き出し、払いが肩の高さの水平の弧で、
    # どちらも当てた後すぐ構えへ戻っていた。突きは串を耳の横まで引き絞って深い踏み込みで突き抜き、払いは左下から右上へ斜めに
    # 払い上げて、伸びた姿を残す
    sugu = P(tachi, hx=0.0, hroll=0, croll=0, hdroll=0)  # 腰の振りを抜いた立ち
    tsuki_te = ((0, 0, 1), (-1, 0, 0))  # 串を前へ向けた拳
    # 1 段目（AnneTsuki。0.6 秒、0.3 で当たる）。ぴょんと跳ねて串を右の耳の横まで引き絞り（先は相手へ向けたまま）、右足を大きく
    # 踏み込んで深く沈み、真っすぐ前へ突き抜いて、左腕を後ろへ伸ばした姿を残す
    tk, ta, tn = furi_no_karada(sugu, 1, "r", fumu=0.4, shizumi=0.2, nobi=0.14)
    t_hiki = M(P(
        tk, hdroll=5,
        ro=0.56, ru=0.14, rf=-0.1, relb=75, relbz=0.9,
        lo=0.0, lu=-0.02, lf=0.84, lelb=40, lelbz=0.0,
        lgu=0.2, rgu=0.22, lgp=34, rgp=34,
    ), r=((0, -0.1, 1), (-1, 0, 0)), l=MAE_SHITA)
    nobasu = dict(lo=0.86, lu=-0.2, lf=-0.3, lelb=20, lelbz=0.9)  # 突く間、外・後ろへ伸ばす左腕
    t_tsuku = M(P(ta, cyaw=36, hyaw=10, ro=-0.06, ru=0.02, rf=0.98, relb=50, relbz=0.0, **nobasu), r=tsuki_te, l=SOTO_SHITA)
    t_nuku = M(P(
        tn, cyaw=44, hyaw=12, ro=-0.05, ru=0.08, rf=0.98, relb=50, relbz=0.0, **nobasu
    ), r=((0, 0.12, 1), (-1, 0, 0)), l=SOTO_SHITA)
    tsuki = Clip("AnneTsuki", 0.6, furi_no_kagi(
        0.6, 0.3, tachi, t_hiki, t_tsuku, t_nuku, tame=dict(rf=-0.14, cyaw=-52, hy=sugu.get("hy", 0.0) + 0.1), nokoshi=dict(hpitch=13),
    ), utsu=0.3, fps=30, furi=(0.15, 0.36), memo="餡音の通常 1 段目（AnneTsuki）。ぴょんと跳ねて串を右の耳の横まで引き絞り、右足を大きく踏み込んで深く沈み、真っすぐ前へ突き抜いて残す")

    # 2 段目（AnneHarai。0.7 秒、0.25 で当たる）。串を左の腰の外へ低く回し、左足を踏み込んで左下から右上へ斜めに大きく払い上げ、
    # つま先で跳ね上がって串を右の頭上へ高く残す（左腕は逆の左下へ伸ばす）
    hk, ha, hn = furi_no_karada(sugu, -1, "l", nobi=-0.12)
    h_tame = M(P(
        hk, hpitch=8, cpitch=4,
        ro=-0.62, ru=-0.28, rf=0.46, relb=60, relbz=0.0,
        lo=0.6, lu=-0.4, lf=-0.1, lelb=20, lelbz=0.9,
    ), r=((-0.85, -0.35, -0.35), (0, -1, 0)), l=SOTO_SHITA)
    h_harau = M(P(
        ha, ro=0.24, ru=0.1, rf=0.94, relb=70, relbz=0.0,
        lo=0.86, lu=-0.2, lf=-0.3, lelb=20, lelbz=0.9,
    ), r=((0.35, 0.2, 0.9), (0, -1, 0)), l=SOTO_SHITA)
    h_nuki = M(P(
        hn, hy=0.08, hpitch=0, cpitch=-6, hdpitch=-6, hdroll=8,
        ro=0.84, ru=0.44, rf=0.14, relb=75, relbz=0.4,
        lo=0.8, lu=-0.46, lf=-0.2, lelb=20, lelbz=0.9,
        lgp=30, rgp=34, lgu=0.06, rgu=0.08,
    ), r=((0.75, 0.65, 0.05), (0, -1, 0)), l=SOTO_SHITA)
    harai = Clip("AnneHarai", 0.7, furi_no_kagi(
        0.7, 0.25, tachi, h_tame, h_harau, h_nuki, tame=dict(hy=-0.16), nokoshi=dict(hy=0.02, ru=0.5, lgu=0.0, rgu=0.0),
    ), utsu=0.25, fps=30, furi=(0.11, 0.4), memo="餡音の通常 2 段目（AnneHarai）。串を左の腰の外へ低く回し、左足を踏み込んで左下から右上へ斜めに大きく払い上げ、跳ね上がって串を右の頭上へ高く残す")

    # チャージ（AnneKagenui。1.3 秒、0.6 で当たる）。沈んで高く跳び、両手で串を頭の上へ掲げ、着地と一緒に足もとの影へ
    # 突き立てる（影縫い）。跳ね起きて串を掲げる。当たる時刻に、各端末が足もとへ影の輪を出す（Ugoki.luau の KAGE_WA）
    g_shizumu = M(P(
        sugu, hy=-0.3, hpitch=14, hdpitch=4,
        ro=-0.2, ru=-0.4, rf=0.5, relb=50, relbz=0.0,
        lo=-0.2, lu=-0.46, lf=0.46, lelb=50, lelbz=0.0,
        rgf=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    g_tobu = M(P(
        sugu, hy=0.42, hpitch=-8, cpitch=-12, hdpitch=-12,
        ro=0.06, ru=0.93, rf=0.2, relb=80, relbz=0.2,
        lo=0.06, lu=0.88, lf=0.22, lelb=80, lelbz=0.2,
        lgu=0.62, rgu=0.56, lgf=0.1, rgf=-0.16, lgp=40, rgp=50, rgo=0.0,
    ), r=UE_UCHI, l=UE_UCHI)
    # 掲げた串は、体の前を弧で振り下ろす（肩のそばを通すと肘が 1 コマで回る）
    g_furu = M(P(
        sugu, hy=-0.06, hpitch=16, cpitch=6, hdpitch=0,
        ro=-0.04, ru=0.2, rf=0.92, relb=60, relbz=0.0,
        lo=-0.04, lu=0.14, lf=0.92, lelb=60, lelbz=0.0,
        lgu=0.2, rgu=0.18, lgf=0.04, rgf=-0.06, lgp=30, rgp=30, lgo=0.08, rgo=0.08,
    ), r=MAE_SHITA, l=MAE_SHITA)
    # 突き立てる姿は、串の先だけが前の地面に入る高さと向きにする（串を真下へ向けて手を地面まで下ろすと、団子が 3 つとも地面に潜る）。
    # 手は握りから先までの長さの分だけ地面から離し、串を前下へ斜めに立てる。左手は右手のすぐ横に添える
    shita = ((0, -0.8, 0.6), (-1, 0, 0))
    g_sasu = M(P(
        sugu, hy=-0.31, hz=0.04, hpitch=28, cpitch=18, hdpitch=8,
        ro=-0.2, ru=-0.4, rf=0.8, relb=40, relbz=0.0,
        lo=-0.2, lu=-0.36, lf=0.76, lelb=40, lelbz=0.0,
        lgo=0.16, rgo=0.16, rgf=0.0, lgy=20, rgy=24, lgp=20, rgp=20,
    ), r=shita, l=shita)
    g_haneoki = M(P(
        tachi, hy=0.1, hdroll=8, hdpitch=-6,
        ro=0.4, ru=0.8, rf=0.26, relb=75,
        lgu=0.15, rgu=0.15, lgp=30, rgp=30,
    ), r=UE_MAE)
    kagenui = Clip("AnneKagenui", 1.3, [
        K(0.0, tachi),
        K(0.16, g_shizumu),
        K(0.36, g_tobu),
        K(0.48, g_tobu, hy=0.36, lgu=0.5, rgu=0.46, cpitch=-16),
        K(0.54, g_furu),
        K(0.6, g_sasu),
        K(0.7, g_sasu, hy=-0.33, hpitch=30),
        K(0.9, g_sasu, hy=-0.3),
        K(1.08, g_haneoki),
        K(1.2, g_haneoki, hy=0.06, lgu=0.08, rgu=0.08),
        K(1.3, tachi),
    ], utsu=0.6, fps=30, memo="餡音のチャージ（AnneKagenui）。沈んで高く跳び、両手で串を頭の上へ掲げ、着地と一緒に足もとの影へ突き立てる（影縫い）。跳ね起きて串を掲げる")
    # 無双乱舞（AnneRanbu。#696）は、甲賀3 の乱舞の別のファイルに書く
    import hito_koga3_ranbu

    ranbu = hito_koga3_ranbu.anne_ranbu(h, tachi)
    return [kogeki, tsuki, harai, kagenui, ranbu, k]


HITO = {
    "Sakuya": sakuya,
    "Kohaku": kohaku,
    "Ganzi": ganzi,
    "Rei": rei,
    "Yui": yui,
    "Anne": anne,
}

# 伊賀3 の甲賀の敵将 5 人（#294〜#298。於兎・宇迦・おえん・コンガ・イズナ）のキーは、人物ごとの別のファイル hito_<id>.py に書く
# （このファイルと同じフォルダ。関数名は <id>。例 hito_oto.py の oto(h)）。そのファイルは部品（K・P・Clip・kamae・mawaru・
# furi_no_karada・furi_no_kagi・手の向きの定数）を `from hito_clips import ...` で読む。ファイルのある人物だけを足す
KOGA = {"Oto": "oto", "Uka": "uka", "Oen": "oen", "Konga": "konga", "Izuna": "izuna"}


def _koga(mod):
    def yobu(h):
        import importlib

        return getattr(importlib.import_module("hito_" + mod), mod)(h)

    return yobu


# 伊賀の紫苑（#602 で作り直した）のキーも、KOGA と同じ形の別のファイル hito_shion.py に書く
HITO["Shion"] = _koga("shion")

for _name, _mod in KOGA.items():
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), f"hito_{_mod}.py")):
        HITO[_name] = _koga(_mod)

for _name, (_, _mod) in {**SOSA, **TAME}.items():
    HITO[_name] = _koga(_mod)

# 将としては出ない操作キャラクターの構え（#600）。KOGA と同じ形の別のファイル hito_<id>.py に、構え（Kamae）だけを書く
SOSA_KAMAE = {"Nemu": "nemu", "Shaoran": "shaoran"}
SOSA_KAMAE_NO_ISSUE = {"Nemu": "#600", "Shaoran": "#601"}
for _name, _mod in SOSA_KAMAE.items():
    HITO[_name] = _koga(_mod)

# 伊賀4 の雑賀の敵将（#463。#408 の体が入った人物）のキーも、KOGA と同じ形の別のファイル hito_<id>.py に書く
IGA4 = {
    "Nagisa": "nagisa",
    "Ichiya": "ichiya",
    "Kuon": "kuon",
    "Magoichi": "magoichi",
    "Benten": "benten",
    "Seori": "seori",
}
for _name, _mod in IGA4.items():
    HITO[_name] = _koga(_mod)

# 伊賀1 の将（#572）のチャージの動き（ハヤテは上忍・首領の共通の型のチャージ）。KOGA と同じ形の別のファイル hito_<id>.py（ファイルのある人物だけ）。構え（Kamae）は書かない
# （待機は公開したクリップのまま）。型は攻撃の速さで秒を割るので、表は Config の書いた秒（割る前）で書く（Ugoki.BAI）
IGA1 = {"Aun": "aun", "Atoza": "atoza", "Hayate": "hayate"}
for _name, _mod in IGA1.items():
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), f"hito_{_mod}.py")):
        HITO[_name] = _koga(_mod)

# 甲賀1 の敵将（#591。#585 の甲賀編の人物）のキーも、KOGA と同じ形の別のファイル hito_<id>.py に書く
KOGA1 = {"Goko": "goko"}
for _name, _mod in KOGA1.items():
    HITO[_name] = _koga(_mod)

# 甲賀2 の敵将（#662）も同じ
KOGA2 = {"Shinra": "shinra"}
for _name, _mod in KOGA2.items():
    HITO[_name] = _koga(_mod)

# 甲賀3 の敵将（#703・#708）も同じ。操作キャラクターの KanaOniSosa・SekishusaiSosa とは別の動き
KOGA3 = {"KanaOni": "kanaoni", "Sekishusai": "sekishusai"}
KOGA3_NO_ISSUE = {"KanaOni": "#703", "Sekishusai": "#708"}
for _name, _mod in KOGA3.items():
    HITO[_name] = _koga(_mod)

# 兵の組（#403。飛び道具の欄のある部隊の下忍の個体が、合図に合わせて流す動き）。人物ではないので Ugoki<人物>.luau でなく
# src/shared/HeiKumi<組>.luau に書く（読むのは HeiKumi.luau）。キーは hito_<id>.py（関数名は <id>）、リグは下忍の体
# （4 クランとも同じ骨。~/musou-work/characters/genin_saika/genin_saika.glb）。全員を書く時（引数なし）には書かない
HEI = {"Teppo": "teppo"}
HEI_RIG = {"Teppo": ("genin_saika", "genin_saika.glb")}
for _name, _mod in HEI.items():
    HITO[_name] = _koga(_mod)


# イベントシーンの芝居（#687）。型・構えの表とは別の表 Ugoki<名前>.luau に書き、Ugoki.luau の SHIBAI が引く。形は (元の人物, hito_shibai.py の
# 関数の名前)。根の国の忍（NeShinobi）は下忍の体なので、兵の組と同じくリグを直に指す
SHIBAI = {
    "GanziShibai": ("Ganzi", "ganzi"),
    "SakuyaShibai": ("Sakuya", "sakuya"),
    "KohakuShibai": ("Kohaku", "kohaku"),
    "KongaShibai": ("Konga", "konga"),
    "OtoShibai": ("Oto", "oto"),
    "UkaShibai": ("Uka", "uka"),
    "NeShinobiShibai": (None, "shinobi"),
    # 甲賀3 の勝った後（#699）。下忍はどのクランも同じ骨なので、1 つの表を Genin<クラン> が引く
    "ReiShibai": ("Rei", "rei"),
    "AtozaShibai": ("Atoza", "atoza"),
    "HayateShibai": ("Hayate", "hayate"),
    "GeninShibai": (None, "genin"),
}
HEI_RIG["NeShinobiShibai"] = ("genin_nenokuni", "genin_nenokuni.glb")
HEI_RIG["GeninShibai"] = ("genin_koga", "genin_koga.glb")


def _shibai(kansu):
    def yobu(h):
        import importlib

        return getattr(importlib.import_module("hito_shibai"), kansu)(h)

    return yobu


for _name, (_moto, _kansu) in SHIBAI.items():
    if _moto:
        RIG_OF[_name] = RIG_OF[_moto]
        if _moto in ASHI:
            ASHI[_name] = ASHI[_moto]
    HITO[_name] = _shibai(_kansu)


def encode(value):
    n = int(round((max(-1.0, min(1.0, value)) + 1.0) * KIZAMI))
    return ALPHA[n // 62] + ALPHA[n % 62]


def luau_of(name, clips, baked):
    lines = [
        "--!strict",
        f"-- {name} の動き（{SOSA_NO_ISSUE.get(name, '#596') + '。操作キャラクターの攻撃' if name in SOSA else '操作キャラクターのチャージの溜めの姿' if name in TAME else '#403。兵の組' if name in HEI else '#687。イベントシーンの芝居。キーは hito_shibai.py' if name in SHIBAI else '#294〜#298' if name in KOGA else '#463' if name in IGA4 else '#572' if name in IGA1 else '#591' if name in KOGA1 else '#662' if name in KOGA2 else KOGA3_NO_ISSUE[name] if name in KOGA3 else SOSA_KAMAE_NO_ISSUE[name] if name in SOSA_KAMAE else '#194'}）。kensho/meshy-rig/tools/ugoki/hito_clips.py が書いた生成物で、手では直さない。",
        "-- 形と読み方は Ugoki.luau。koma は 1 コマ 1 行で、骨 22 本の Bone.Transform の回転（x・y・z・w を 2 文字ずつ）、",
        "-- koshi は 1 コマに 3 つで、Hips の Transform の位置（型紙の骨の長さ。体の縮尺を掛けて使う）",
        "",
        "return {",
    ]
    for clip in clips:
        b = baked[clip.name]
        step = FPS // clip.fps
        picked = list(range(0, len(b["rots"]), step))
        lines.append(f"\t-- {clip.memo}")
        lines.append(f"\t{clip.name} = {{")
        lines.append(f"\t\tfps = {clip.fps},")
        lines.append(f"\t\tlength = {clip.length:g},")
        lines.append(f"\t\tloop = {'true' if clip.loop else 'false'},")
        if isinstance(clip.utsu, (list, tuple)):
            # 続けて当たる動き（乱舞）。utsu は最初の時刻、utsuRetsu は全部の時刻
            lines.append(f"\t\tutsu = {clip.utsu[0]:g},")
            lines.append("\t\tutsuRetsu = { " + ", ".join(f"{t:g}" for t in clip.utsu) + " },")
        elif clip.utsu is not None:
            lines.append(f"\t\tutsu = {clip.utsu:g},")
        if clip.furi:
            lines.append(f"\t\tfuri = {{ {clip.furi[0]:g}, {clip.furi[1]:g} }},")
        if clip.tsunagu:
            lines.append("\t\ttsunagu = true,")
        if clip.de:
            lines.append(f"\t\tde = {clip.de:g},")
        lines.append("\t\tkoshi = {")
        for i in picked:
            x, y, z = b["hips"][i]
            lines.append(f"\t\t\t{fmt(x)},")
            lines.append(f"\t\t\t{fmt(y)},")
            lines.append(f"\t\t\t{fmt(z)},")
        lines.append("\t\t},")
        lines.append("\t\tkoma = {")
        for i in picked:
            text = "".join(encode(v) for q in b["rots"][i] for v in q)
            lines.append(f'\t\t\t"{text}",')
        lines.append("\t\t},")
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def fmt(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def rig_path(name):
    if name in HEI_RIG:
        return os.path.join(CHARA, *HEI_RIG[name])
    row = RIG_OF[name]
    folder = row[0] if isinstance(row, tuple) else row
    return os.path.join(CHARA, folder, "rig.rigged_character_glb.glb")


def make_rig(name):
    """人物のリグ。RIG_OF の行が (GLB のフォルダ, 型紙のパス) なら、型紙の骨の休息で上書きする"""
    row = RIG_OF.get(name)
    katagami = os.path.join(REPO, row[1]) if isinstance(row, tuple) else None
    return Rig(rig_path(name), ASHI.get(name, 1.0), katagami=katagami, tarinai=bool(row) and len(row) > 2 and row[2])


# 姿から姿への移りを滑らかにする人物（hito_nameraka.py・hito_ashi.py。2026-12-29 本人の「全キャラ直して」）。値は、人物ごとの外し方:
# jisa・ashi・tsunagi・tomenai は、時差・足の運び・段のつなぎ・止まりの動きを効かせない動きの名前（True で全部）、nozoku は何も効かせない動き（確定した形）。
# くり返す動き（構え）には効かせない
NAMERAKA = {
    mei: {}
    for mei in (
        "Sakuya", "Kohaku", "Ganzi", "Oto", "Uka", "Oen", "Konga", "Izuna", "Rei", "Yui", "Anne", "Shion",
        "Nagisa", "Ichiya", "Kuon", "Magoichi", "Benten", "Seori", "Goko", "Shinra", "Aun", "Atoza", "Hayate",
        "OtoSosa", "UkaSosa", "NemuSosa", "ShaoranSosa",
    )
}
# 本人が良いと言った形（伊賀4 の通常 18 本・紫苑の 3 段・シャオランの回し蹴りと奥義）には効かせない
for _name, _mei in {
    "Nagisa": ("NagisaUchi", "NagisaHarai", "NagisaMakiuchi"),
    "Ichiya": ("IchiyaHarai", "IchiyaHane", "IchiyaHitofude"),
    "Kuon": ("KuonTsume", "KuonHarai", "KuonHaze"),
    "Magoichi": ("MagoichiJudai", "MagoichiNicho", "MagoichiRensha"),
    "Benten": ("BentenBachi", "BentenKaeshi", "BentenTsurune"),
    "Seori": ("SeoriUchi", "SeoriNagi", "SeoriKuiuchi"),
    "Shion": ("ShionKaki", "ShionKaeshi", "ShionKosa"),
    "ShaoranSosa": ("Attack2", "Attack3", "Ougi"),
}.items():
    NAMERAKA[_name] = {"nozoku": _mei}
# 時差を足すと振りの一番速い所が 1 割より落ちる動き（放る・手をつく・舞う・撃つ・叩く）
for _name, _mei in {
    "Sakuya": ("Kuchiyose",), "Kohaku": ("Nagi", "Oroshi"), "Yui": ("YuiHanafubuki",), "Oto": ("OtoUsagi",),
    "Magoichi": ("MagoichiKomeuchi",), "Hayate": ("Daichiwari",),
}.items():
    NAMERAKA[_name] = {**NAMERAKA[_name], "jisa": _mei}
# 伸び切った脚の膝が急に動く動き。腰を少し落として直す
for _name, _mei in {"Konga": ("KongaKaeshi",), "Hayate": ("Senpu",), "OtoSosa": ("Attack4",), "Uka": ("UkaNimai", "UkaKitsunebi")}.items():
    NAMERAKA[_name] = {**NAMERAKA[_name], "hiza": _mei}
# 締めの止めが目安（15%）より短くなる動き。書いた止めをそのまま残す
for _name, _mei in {"Sakuya": ("Tobi",), "Rei": ("ReiMawari",)}.items():
    NAMERAKA[_name] = {**NAMERAKA[_name], "tomenai": _mei}
# 操作キャラクターの足の運びと時差は手で作り込んであるので、跳ね・首・届かない足だけを直す
for _name in SOSA:
    if _name in NAMERAKA:
        NAMERAKA[_name] = {**NAMERAKA[_name], "ashi": True, "jisa": True}


# 姿の止まりに動きを残す人物（伊賀2・伊賀3 の敵将と、令・餡音。結は本人が良いと言った止めを残す）
TOMENAI = ("Sakuya", "Kohaku", "Ganzi", "Oto", "Uka", "Oen", "Konga", "Izuna", "Rei", "Anne")


def nameraka_ni(name, hito, clips, stud):
    """人物 name の動きに、滑らかにする部品を効かせる（踏み込みと続きの型は Config.luau から読む）"""
    import hito_ashi
    import hito_kata
    from hito_nameraka import tomenai, tsunageru

    hyo = NAMERAKA[name]

    def hazusu(kumi, mei):
        v = hyo.get(kumi, ())
        return v is True or mei in v or mei in hyo.get("nozoku", ())

    taisho = {c.name: c for c in clips if not c.loop and c.name not in hyo.get("nozoku", ())}
    jimen = {mei for mei, c in taisho.items() if c.adv}
    for mei, c in taisho.items():
        if name in TOMENAI and not hazusu("tomenai", mei):
            tomenai(c)
    for mei, c in taisho.items():
        kata = hito_kata.kata_of(mei)
        if kata and not hazusu("tsunagi", mei) and not c.tsunagu and kata["tsugi"] in taisho:
            tsugi = kata["tsugi"]
            tsunageru(c, taisho[tsugi], hito_kata.kata_of(tsugi)["omomi"] > 0)
        # 踏み込みを Config から付ける（もう adv を書いた動きはそのまま）
        if kata and kata["fumikomi"] and not c.adv and not hazusu("ashi", mei):
            hito_ashi.susumu_wo(c, kata["fumikomi"] * stud / hito.leg)
    mae_of = {c.tsuzuki: c for c in taisho.values() if getattr(c, "tsuzuki", None)}
    for mei, c in taisho.items():
        # 足のキーを手で書いた動き（ashi）は、もう一歩ずつ運んでいる
        if not hazusu("ashi", mei) and (c.ashi is None or mei in hyo.get("ashi_yaru", ())):
            mae = mae_of.get(mei)
            kakeru = isinstance(c.adv, list) and (c.adv[0][2] > hito_ashi.TOBI_KYORI or len(c.adv) > 1)
            if kakeru:
                c.adv = None
            hito_ashi.okikae(c, jimen=mei in jimen, mae=mae if mae and mae.ashi_kumi else None, kakeru=kakeru)
        c.nameraka = True
        c.jisa = not hazusu("jisa", mei)
        hito_ashi.todokaseru(c, hito, mei in hyo.get("hiza", ()))
        c.fps = 60 if c.length <= 3.05 else 30


def solve(name):
    rig = make_rig(name)
    hito = Hito(rig)
    clips = HITO[name](hito)
    baked = {}
    if name in NAMERAKA:
        import hakaru

        nameraka_ni(name, hito, [c for c in clips if not hasattr(c, "yaku")], hakaru.stud_of(SOSA[name][0] if name in SOSA else name))
    for clip in clips:
        if FPS % clip.fps != 0:
            raise ValueError(f"{name} {clip.name}: fps は {FPS} を割り切る数")
        baked[clip.name] = clip.yaku(hito) if hasattr(clip, "yaku") else bake(clip, hito)
    return rig, clips, baked


def main():
    args = sys.argv[1:]
    if args and args[0] == "e":
        from hito_e import sheet

        name, mei, out = args[1], args[2], args[3]
        kazu = int(args[4]) if len(args) > 4 else 10
        rig, clips, baked = solve(name)
        clip = [c for c in clips if c.name == mei][0]
        times = [clip.length * i / (kazu - 1) for i in range(kazu)]
        utsu = clip.utsu if isinstance(clip.utsu, (list, tuple)) else ([] if clip.utsu is None else [clip.utsu])
        if len(args) > 6:
            # 区間だけを見る（長い動きの下見）
            t0, t1 = float(args[5]), float(args[6])
            times = [t0 + (t1 - t0) * i / (kazu - 1) for i in range(kazu)]
        for u in utsu:
            # 当たる時刻に一番近いコマを当たる時刻にずらす
            near = min(range(kazu), key=lambda i: abs(times[i] - u))
            if abs(times[near] - u) < (times[-1] - times[0]) / kazu:
                times[near] = u
        tasu = None
        if name in HEI:
            import importlib

            # 持ち物の線（鉄砲の台と筒）を棒人形に足す
            tasu = getattr(importlib.import_module("hito_" + HEI[name]), "e_no_sen", None)
        sheet(rig, baked[mei], times, out, f"{name} {mei} {clip.length}s utsu={clip.utsu} {baked[mei]['check']}", tasu=tasu)
        print(out, baked[mei]["check"])
        return
    if args and args[0] == "te":
        # 手の向きの確かめ: te <人物> <動き> <秒>...。右手と左手の、指の向きと掌の向く向き（o 外・u 上・f 前。回る前の体の軸）
        name, mei = args[1], args[2]
        rig = make_rig(name)
        hito = Hito(rig)
        clip = [c for c in HITO[name](hito) if c.name == mei][0]
        curves = clip.curves()
        hito.reset()
        for t in [float(a) for a in args[3:]] or [clip.utsu or 0.0]:
            c = clip.channels_at(curves, t)
            for side in ("Right", "Left"):
                yubi, hira = hito.te_no_muki(c, side)
                print(f"{name} {mei} {t:.2f} {side} yubi=({yubi[0]:.2f},{yubi[1]:.2f},{yubi[2]:.2f}) hira=({hira[0]:.2f},{hira[1]:.2f},{hira[2]:.2f})")
        return
    # 引数に人物の名前を並べると、その人物だけを書く（例: hito_clips.py Oto）
    for name in args or [n for n in HITO if n not in HEI]:
        rig, clips, baked = solve(name)
        path = os.path.join(REPO, "src", "shared", f"{'HeiKumi' if name in HEI else 'Ugoki'}{name}.luau")
        with open(path, "w") as f:
            f.write(luau_of(name, clips, baked))
        for clip in clips:
            print(name, clip.name, clip.length, baked[clip.name]["check"])
    assert len(BONES) == 22


if __name__ == "__main__":
    main()
