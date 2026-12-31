"""甲賀3 の始まりのシーン（Koga3Start。#701）の芝居の動きのキー。hito_shibai.py の人物ごとの関数が、終わりに足す。

- 岩爺はこのシーンで一度も片手拝みをしない（いつもと違う、と体で読ませる）。3 人の顔を見る動きも書かない
- 咲耶はどの動きでも、うなだれた頭（KUBI）を変えない。手を引かれても取られても、腕だけが動く
- 岩爺と咲耶は同じ速さで歩く。1 歩の秒 PPO と 1 歩の長さ HOHABA（スタッド）を 2 人で同じにし、台本の Move の秒と距離は
  歩数 × PPO・歩数 × HOHABA に合わせる。つなぐ手・取る手の位置は、2 人の骨の位置から計算で合わせた
"""

from hito import K, P, Clip
from hito_fumikomi import aida
from hito_shibai import TARASU, aruki, yurete

PPO, HOHABA = 0.48, 1.0
# 脚の長さ（スタッド）で割って、1 歩の長さを脚の長さの比にする
HOBA_GANZI, HOBA_SAKUYA = HOHABA / 1.432, HOHABA / 1.783
YUKU_PPO, YUKU_HOHABA = 0.46, 1.15  # 一人で先を行く岩爺
KUBI = dict(hdpitch=46, hdroll=8)  # カメラが顔より低いので、深めに垂らさないと目が合って見える

NIGIRI = ((0, -0.8, 0.5), (-1, 0, 0))  # 軽く握って下げた手
HIRAKU = ((0.1, 0.25, 1), (0, 1, -0.2))  # 掌を上へ開いた手
OSAERU = ((0.05, 1, 0.45), (0, -0.4, 1))  # 掌を相手へ向けて、まあ待ってと抑える手


def ganzi(h):
    M = h.mukeru
    tatsu = M(dict(
        hy=-0.02, hpitch=1, cpitch=2, hdpitch=2, lgo=0.05, rgo=0.05, lgy=12, rgy=12,
        ro=0.2, ru=-0.93, rf=0.1, relb=30, relbz=0.4, lo=0.2, lu=-0.93, lf=0.1, lelb=30, lelbz=0.4,
    ), l=NIGIRI, r=NIGIRI)
    # 手を引く歩き: 前のめりに先を急ぎ、左手は後ろの咲耶の右手を握ったまま
    hiku = M(P(tatsu, hy=-0.05, hpitch=5, cpitch=7, hdpitch=3, cyaw=9, lo=0.14, lu=-0.5, lf=-0.66, lelb=70, lelbz=0.0), l=((0.1, -0.6, -0.75), (-0.9, 0.1, -0.1)))
    tehiku = aruki("TeHiku", hiku, 9, PPO, HOBA_GANZI, 0.12, 1.0, "岩爺。咲耶の手を引いて、先を急ぐように歩く", yure=0.7)
    tomaru = aruki("TeHikuTomaru", hiku, 3, PPO, HOBA_GANZI, 0.12, 4.6, "岩爺。手を引いて 3 歩で止まる", yure=0.7, fps=20)

    # 咲耶を見下ろす: 首だけを左下へ落とす。腰はかがめず、手も添えない。言い終える前に、もう前（北）へ目を戻す
    mioro = P(tatsu, hdyaw=58, hdpitch=24, cyaw=16, cpitch=3)
    miorosu = Clip("Miorosu", 5.2, [
        K(0.0, mioro, hdpitch=20), K(0.6, mioro), K(2.0, mioro, hdpitch=26), K(3.5, mioro), K(4.1, tatsu, hdyaw=14, hdpitch=0), K(5.2, tatsu, hdyaw=0, hdpitch=-3),
    ], fps=12, tsunagu=True, memo="岩爺。首だけで咲耶を見下ろし、言い終わりに前へ目を戻す")
    # 3 人の間を通り越した遠く（北）を見る。顎が上がり、胸が張る
    tooi = P(tatsu, hdpitch=-7, cpitch=-5, hy=0.0)
    tooku = Clip("TookuMiru", 9.2, [
        K(0.0, tatsu, hdyaw=10, hdpitch=4), K(0.7, tooi), K(2.4, tooi, hdpitch=-5), K(3.0, tooi, hdpitch=-9, cpitch=-7), K(9.2, tooi, hdpitch=-8, cpitch=-6),
    ], fps=12, tsunagu=True, memo="岩爺。誰の顔も見ずに、遠くを見据える")
    # さえぎる: 左腕を右の胸の前から外へ鋭く払い、コンガの前で止める。顔は前のまま
    tame = M(P(tooi, cyaw=-16, cpitch=2, hy=-0.05, hdpitch=0, lo=-0.62, lu=-0.18, lf=0.42, lelb=70, lelbz=0.0), l=((-1, 0.1, 0.2), (0, 0, -1)))
    harau = M(P(tooi, cyaw=20, cpitch=3, hy=-0.07, hdyaw=8, hdpitch=-2, lo=0.6, lu=-0.24, lf=0.74, lelb=30, lelbz=0.0), l=((0.65, 0.05, 0.75), (0.7, -0.1, -0.7)))
    saegiru = Clip("Saegiru", 4.8, [
        K(0.0, tooi), K(0.14, tame), K(0.2, tame), K(0.32, harau, lo=0.72, cyaw=27), K(0.44, harau), K(2.9, harau, lu=-0.27), K(3.5, tatsu, hdyaw=2, hdpitch=-3), K(4.8, tatsu, hdpitch=-3),
    ], fps=30, tsunagu=True, memo="岩爺。左腕を外へ鋭く払って、コンガをさえぎる。顔は向けない")
    # 一人で先を行く。両腕を下げたまま、歩調は変わらない
    yuku = aruki("SakiYuku", P(tatsu, hy=-0.05, hpitch=5, cpitch=5, hdpitch=1), 12, YUKU_PPO, YUKU_HOHABA / 1.432, 0.12, 0.5, "岩爺。一人で先を行く", yure=0.8)
    return [tehiku, tomaru, miorosu, tooku, saegiru, yuku]


def sakuya(h):
    M = h.mukeru
    tareru = M(dict(
        KUBI, hy=-0.01, hpitch=2, cpitch=9,
        lo=0.14, lu=-0.96, lf=0.08, lelb=20, lelbz=0.2,
        ro=0.14, ru=-0.96, rf=0.08, relb=20, relbz=0.2,
        lgy=4, rgy=4,
    ), l=TARASU, r=TARASU)
    # 引かれる歩き: 右腕だけが前へ引かれ、体は遅れて付いていく
    hikareru = M(P(tareru, hpitch=5, cpitch=12, cyaw=12, ro=0.1, ru=-0.75, rf=0.47, relb=20, relbz=0.2), r=((-0.1, -0.35, 1), (-0.9, -0.1, 0.1)))
    tehikareru = aruki("TeHikareru", hikareru, 9, PPO, HOBA_SAKUYA, 0.08, 1.0, "咲耶。右手を引かれ、頭を垂れたまま付いていく", yure=1.2, hajime="l")
    tomaru = aruki("TeHikareruTomaru", hikareru, 3, PPO, HOBA_SAKUYA, 0.08, 4.6, "咲耶。右手を引かれて 3 歩で止まる", yure=1.2, hajime="l", fps=20)
    # 於兎に左手を取られる: 腕だけが持ち上がる。頭も体も動かない
    torareta = M(P(tareru, lo=0.62, lu=-0.7, lf=0.16, lelb=40, lelbz=0.2), l=((0.9, -0.3, 0.2), (0.1, -0.9, 0.3)))
    torareru = Clip("TeTorareru", 10.6, [K(0.0, tareru), K(0.35, tareru), K(0.75, torareta), K(10.6, torareta)], fps=12, tsunagu=True, memo="咲耶。於兎に左手を取られる。腕だけが持ち上がり、頭は動かない")
    utsumuku = yurete(tareru, 3.4, "Utsumuku", "咲耶。うなだれたまま立つ。息だけ", cpitch=1.0)
    return [tehikareru, tomaru, torareru, utsumuku]


def konga(h):
    M = h.mukeru
    tatsu = M(dict(
        hy=-0.02, hpitch=2, cpitch=5, hdpitch=0, lgo=0.1, rgo=0.1, lgy=14, rgy=14,
        ro=0.32, ru=-0.88, rf=0.16, relb=45, relbz=0.4, lo=0.32, lu=-0.88, lf=0.16, lelb=45, lelbz=0.4,
    ), l=NIGIRI, r=NIGIRI)
    # 道の先を見続けて、影に気づく: 首が前へ出て、半歩踏み出す
    nozoku = P(tatsu, hz=0.1, hpitch=8, cpitch=2, hdpitch=-6, rgf=-0.12, rgp=10, lgf=0.2, ro=0.36, rf=0.26, ru=-0.78, lo=0.36, lf=0.3, lu=-0.76)
    michi = Clip("MichiMiru", 4.4, [
        K(0.0, tatsu), K(1.3, tatsu, cpitch=7, hy=-0.035), K(2.45, tatsu), K(2.62, tatsu, hdpitch=-8, cpitch=0), K(2.8, tatsu, hdpitch=-8, cpitch=0, hz=0.05, lgf=0.16, lgu=0.08), K(3.05, nozoku), K(4.4, nozoku, hz=0.13),
    ], fps=12, tsunagu=True, memo="コンガ。道の先を見続け、影に気づいて首が前へ出る")
    # 駆けつけて止まる: 足で勢いを受けて、開いた両手を差し出しかける
    tomeru = P(tatsu, hy=-0.13, hz=-0.12, hpitch=-3, cpitch=2, lgf=0.4, rgf=-0.12, lgp=-10, ro=0.42, ru=-0.5, rf=0.42, lo=0.42, lu=-0.5, lf=0.42)
    mukae = M(P(tatsu, hy=-0.05, hz=0.08, hpitch=9, cpitch=6, hdpitch=-5, lgf=0.22, rgf=-0.14, rgp=12, ro=0.26, ru=-0.42, rf=0.66, relb=45, lo=0.26, lu=-0.42, lf=0.66, lelb=45), r=HIRAKU, l=HIRAKU)
    kake = Clip("KakeTsuke", 5.2, [
        K(0.0, tomeru, hz=0.02, hpitch=6), K(0.14, tomeru), K(0.5, mukae, hz=0.11), K(0.8, mukae), K(1.5, mukae, ru=-0.36, lu=-0.36), K(2.0, mukae), K(3.4, mukae, hdyaw=-14, hdpitch=0), K(5.2, mukae, hdyaw=-14, ru=-0.5, lu=-0.5, rf=0.6, lf=0.6),
    ], fps=20, tsunagu=True, memo="コンガ。駆けつけて止まり、開いた両手を差し出しかける")
    # 顔を見合わせる: 於兎の声へ首が先に向き、肩が遅れて付いていく。最後にまた岩爺へ戻る
    sage = M(P(tatsu, hpitch=4, ro=0.24, ru=-0.72, rf=0.42, lo=0.24, lu=-0.72, lf=0.42, lgf=0.1, rgf=-0.06), r=HIRAKU, l=HIRAKU)
    kao = Clip("KaoMiru", 8.9, [
        K(0.0, sage, hdyaw=0, hdpitch=-4), K(0.75, sage, hdyaw=-2, hdpitch=-2), K(1.05, sage, hdyaw=-34, hdpitch=2, cyaw=-4), K(1.35, sage, hdyaw=-38, hdpitch=4, cyaw=-16),
        K(2.5, sage, hdyaw=-38, hdpitch=5, cyaw=-16), K(2.8, sage, hdyaw=-62, hdpitch=4, cyaw=-20), K(8.9, sage, hdyaw=-64, hdpitch=4, cyaw=-24),
    ], fps=20, tsunagu=True, memo="コンガ。於兎と宇迦の顔を見る")
    # 思わず前へ出る: 2 歩で詰め、両の掌を岩爺へ向けて抑える（台本の Move は 1.5 スタッド・0.5 秒）
    SUSUMU = 1.5 / 1.536
    osae = M(P(
        tatsu, hy=-0.11, hpitch=10, cpitch=8, hdpitch=-8, ro=0.34, ru=-0.36, rf=0.66, relb=55, lo=0.34, lu=-0.36, lf=0.66, lelb=55,
        lgf=SUSUMU + 0.24, rgf=SUSUMU - 0.2, rgp=14,
    ), r=OSAERU, l=OSAERU)
    deru = P(tatsu, hy=-0.08, hpitch=8, rgf=-0.14, lgf=0.1)
    nadameru = Clip("Nadameru", 5.0, [
        K(0.0, deru), K(0.2, aida(deru, osae, 0.4, 0.4, 0.45), lgf=SUSUMU * 0.75, lgu=0.12, rgf=-0.14, rgp=22), K(0.36, aida(deru, osae, 0.8, 0.8, 0.85), lgf=SUSUMU + 0.24, rgf=0.4, rgu=0.08, rgp=26), K(0.52, osae),
        K(0.9, osae, ru=-0.46, lu=-0.46), K(1.3, osae), K(2.0, osae, hdroll=5, ru=-0.32, lu=-0.32), K(2.4, osae, hdroll=5, ru=-0.46, lu=-0.46), K(3.2, osae, hdroll=3), K(5.0, osae),
    ], fps=30, adv=(0.0, 0.5, SUSUMU), tsunagu=True, memo="コンガ。思わず前へ出て、両の掌を岩爺へ向けて抑える")
    osae0 = P(osae, lgf=0.24, rgf=-0.2)
    # さえぎられて息をのむ: 手が止まって胸へ引かれ、肩が上がったまま固まる
    nomu = P(osae0, hz=-0.12, hy=-0.05, hpitch=-3, cpitch=-5, hdpitch=4, ro=0.36, ru=-0.42, rf=0.36, relb=70, lo=0.36, lu=-0.42, lf=0.36, lelb=70)
    iki = Clip("IkiNomu", 5.2, [
        K(0.0, osae0), K(0.24, osae0, rf=0.7, lf=0.7), K(0.38, nomu, hz=-0.17), K(0.55, nomu), K(2.4, nomu, hdpitch=5), K(3.6, nomu, ru=-0.5, lu=-0.5, hpitch=2, cpitch=4, hdpitch=8), K(5.2, nomu, ru=-0.62, lu=-0.62, hpitch=2, cpitch=6, hdpitch=9),
    ], fps=30, tsunagu=True, memo="コンガ。さえぎられて手が止まり、肩を上げたまま固まる")
    mimamoru = yurete(sage, 3.2, "MiMamoru", "コンガ。開いた手を出したまま見守る", cpitch=1.6)
    # 背を見送る
    miokuru = P(tatsu, cpitch=6, hdpitch=2)
    semiru = Clip("SeMiru", 5.0, [K(0.0, miokuru, hdyaw=-30), K(0.9, miokuru, hdyaw=10), K(2.2, miokuru, hdyaw=16), K(3.0, miokuru, hdyaw=8, hdpitch=7), K(5.0, miokuru, hdyaw=8, hdpitch=8)], fps=12, tsunagu=True, memo="コンガ。先を行く岩爺の背を見送る")
    # 咲耶を見て、決める: 首が落ち、右の拳を胸の前で握り、顔を上げる
    miru = P(tatsu, hdyaw=-52, hdpitch=20, cyaw=-22, cpitch=9)
    kobushi = M(P(miru, ro=-0.02, ru=-0.55, rf=0.5, relb=50, relbz=0.2), r=((-0.4, 0.9, 0.2), (-0.3, 0, -1)))
    kimeru = Clip("Kimeru", 8.4, [
        K(0.0, tatsu, hdyaw=20, hdpitch=4), K(0.55, miru), K(1.7, miru, hdpitch=23, cpitch=11), K(2.15, kobushi), K(2.35, kobushi, ru=-0.59, hdpitch=24), K(3.2, kobushi),
        K(3.75, kobushi, hdyaw=64, hdpitch=-3, cyaw=22, hyaw=16, cpitch=1), K(8.4, kobushi, hdyaw=66, hdpitch=-4, cyaw=24, hyaw=18, cpitch=0, hy=0.0),
    ], fps=12, tsunagu=True, memo="コンガ。うつむいた咲耶を見て、拳を握り、顔を上げる")
    return [michi, kake, kao, nadameru, iki, mimamoru, semiru, kimeru]


def oto(h):
    M = h.mukeru
    tatsu = M(dict(
        hy=-0.02, cpitch=2, hdpitch=0, lgy=6, rgy=6, lgo=0.02, rgo=0.02,
        lo=0.18, lu=-0.92, lf=0.12, lelb=30, lelbz=0.3, ro=0.18, ru=-0.92, rf=0.12, relb=30, relbz=0.3,
    ), l=NIGIRI, r=NIGIRI)
    KASANE = ((-0.7, -0.6, 0.3), (0, 0, -1))
    kasane = M(P(tatsu, lo=-0.4, lu=-0.6, lf=0.4, lelb=50, ro=-0.4, ru=-0.62, rf=0.36, relb=50), l=KASANE, r=KASANE)
    hisoba = yurete(P(kasane, cpitch=12, hdpitch=26, hy=-0.05), 3.2, "HiSoba", "於兎。篝火のそばで、手を前に重ねてうつむく", cpitch=2.0, hdpitch=2.0)
    # 駆けつける: 両手を胸の前で組んで、弾むように止まる
    KUCHI = ((-0.75, 0.6, -0.1), (0, 0.1, -1))  # 口元を押さえる手
    MUNE = ((-0.5, 0.75, 0.3), (-0.6, 0, -0.8))
    tomeru = P(tatsu, hy=-0.14, hz=-0.1, hpitch=-2, lgf=0.34, rgf=-0.12, lo=0.2, lu=-0.5, lf=0.4, ro=0.2, ru=-0.5, rf=0.4)
    yoroko = M(P(tatsu, hy=0.0, hz=0.06, hpitch=6, hdpitch=-6, rgp=18, lgp=18, lo=-0.36, lu=-0.24, lf=0.42, lelb=50, ro=-0.36, ru=-0.26, rf=0.42, relb=50), l=MUNE, r=MUNE)
    kake = Clip("KakeTsuke", 5.0, [K(0.0, tomeru, hz=0.0, hpitch=6), K(0.13, tomeru), K(0.4, yoroko, hy=0.03), K(0.6, yoroko, hy=-0.03, rgp=4, lgp=4), K(0.8, yoroko, hy=0.0, rgp=8, lgp=8), K(1.1, yoroko, rgp=0, lgp=0, hy=-0.02), K(5.0, yoroko, rgp=0, lgp=0, hy=-0.02)], fps=20, tsunagu=True, memo="於兎。駆けつけて、両手を胸の前で組む")
    # 咲耶の手を両手で取り、のぞき込む。返事がなく、膝を折って目の高さを下げても、咲耶は顔を上げない
    TORU_L, TORU_R = ((-0.4, -0.35, 0.9), (-0.2, 0.9, 0.3)), ((-0.5, -0.3, 0.85), (-0.3, -0.9, -0.2))
    nobasu = M(P(tatsu, hz=0.08, hpitch=8, cpitch=5, hdpitch=4, lo=-0.12, lu=-0.66, lf=0.62, lelb=40, ro=-0.36, ru=-0.6, rf=0.62, relb=40), l=TORU_L, r=TORU_R)
    toru = P(nobasu, hz=0.12, lu=-0.66, lf=0.38, ru=-0.57, rf=0.35)
    nozoku = P(toru, hy=-0.2, hz=0.16, hpitch=12, cpitch=8, hdpitch=-12, hdroll=-13, lgf=0.2, rgf=-0.16, rgp=24, lu=-0.47, lf=0.27, ru=-0.4, rf=0.26)
    teto = Clip("TeToru", 10.6, [
        K(0.0, tatsu, hz=0.03), K(0.35, nobasu), K(0.6, toru), K(1.2, toru, hdroll=5, hdpitch=2), K(2.0, toru, hdpitch=4), K(2.35, toru, hdpitch=6), K(3.0, nozoku), K(3.3, nozoku, hdroll=-15), K(4.9, nozoku, hdroll=-15),
        K(5.6, nozoku, hdroll=-8, hy=-0.18), K(10.6, nozoku, hdroll=-6, hy=-0.18),
    ], fps=12, tsunagu=True, memo="於兎。咲耶の手を両手で取り、膝を折って顔をのぞき込む")
    # 岩爺へ聞き返し、コンガの顔を見る
    mune = M(P(tatsu, lo=-0.4, lu=-0.3, lf=0.38, lelb=60, lelbz=0.2), l=((-1, 0.35, 0), (0, 0, -1)))
    kiki = Clip("KikiKaesu", 4.5, [
        K(0.0, mune, hdyaw=-44, hdpitch=10), K(0.3, mune, hdyaw=-28, hdpitch=-8, cpitch=-3), K(1.25, mune, hdyaw=-28, hdpitch=-7, cpitch=-2), K(1.6, mune, hdyaw=36, hdpitch=0, cyaw=6), K(1.9, mune, hdyaw=44, hdpitch=0, cyaw=16), K(4.5, mune, hdyaw=44, hdpitch=3, cyaw=16),
    ], fps=12, tsunagu=True, memo="於兎。岩爺を見上げて聞き返し、コンガの顔を見る")
    kuchi = M(P(tatsu, cpitch=0, hdpitch=-2, lo=-0.4, lu=0.12, lf=0.4, lelb=30, ro=-0.36, ru=0.1, rf=0.44, relb=30), l=KUCHI, r=KUCHI)
    tatsumiru = yurete(kuchi, 3.0, "MiMamoru", "於兎。口元を両手で押さえて見守る", cpitch=1.5)
    nomu = P(kuchi, hy=0.01, hz=-0.08, hpitch=-3, cpitch=-6, hdpitch=5)
    iki = Clip("IkiNomu", 5.2, [K(0.0, kuchi), K(0.3, kuchi), K(0.45, nomu, hz=-0.11), K(0.62, nomu), K(2.8, nomu), K(5.2, nomu, cpitch=0, hdpitch=8)], fps=30, tsunagu=True, memo="於兎。息をのんで固まる")
    return [hisoba, kake, teto, kiki, tatsumiru, iki]


def uka(h):
    M = h.mukeru
    KASANE = ((-0.7, -0.7, 0.2), (0, 0, -1))
    tatsu = M(dict(
        hy=-0.02, cpitch=1, hdpitch=-2, lgy=6, rgy=6,
        ro=-0.42, ru=-0.62, rf=0.34, relb=50, relbz=0.2, lo=-0.42, lu=-0.6, lf=0.38, lelb=50, lelbz=0.2,
    ), r=KASANE, l=KASANE)
    hisoba = yurete(P(tatsu, cpitch=9, hdpitch=24, hdyaw=8), 3.6, "HiSoba", "宇迦。篝火のそばで、手を重ねてうつむく", cpitch=1.6, hdpitch=2.0)
    tomeru = P(tatsu, hy=-0.12, hz=-0.08, hpitch=-2, lgf=0.3, rgf=-0.12, lo=0.2, lu=-0.6, lf=0.36, ro=0.2, ru=-0.6, rf=0.36)
    kake = Clip("KakeTsuke", 5.0, [K(0.0, tomeru, hz=0.0, hpitch=5), K(0.13, tomeru), K(0.5, tatsu, hz=0.05, hpitch=4, hdpitch=-5), K(5.0, tatsu, hdpitch=-3)], fps=20, tsunagu=True, memo="宇迦。駆けつけて、手を前に重ねる")
    # 於兎の声から、コンガの顔へ
    kao = Clip("KaoMiru", 4.5, [
        K(0.0, tatsu, hdyaw=0, hdpitch=-4), K(0.55, tatsu, hdyaw=0, hdpitch=-3), K(0.85, tatsu, hdyaw=-34, hdpitch=0, cyaw=-6), K(1.9, tatsu, hdyaw=-36, hdpitch=2, cyaw=-10), K(2.25, tatsu, hdyaw=44, hdpitch=0, cyaw=4), K(2.6, tatsu, hdyaw=50, hdpitch=0, cyaw=16), K(4.5, tatsu, hdyaw=50, hdpitch=2, cyaw=18),
    ], fps=20, tsunagu=True, memo="宇迦。於兎を見て、コンガの顔を見る")
    mimamoru = yurete(tatsu, 3.0, "MiMamoru", "宇迦。手を重ねて見守る", cpitch=1.5)
    nomu = P(tatsu, hz=-0.07, hpitch=-3, cpitch=-6, hdpitch=5, ru=-0.44, lu=-0.42)
    iki = Clip("IkiNomu", 5.2, [K(0.0, tatsu), K(0.33, tatsu), K(0.48, nomu, hz=-0.1), K(0.65, nomu), K(2.8, nomu), K(5.2, nomu, cpitch=0, hdpitch=6)], fps=30, tsunagu=True, memo="宇迦。息をのんで固まる")
    # 小声: 岩爺の背から目を離さずに、コンガの肩へ寄る
    yoru = M(P(tatsu, hz=0.2, hx=0.05, hpitch=11, cpitch=8, hdpitch=0, hdyaw=0, rgf=-0.16, rgp=22, lgf=0.2, lo=-0.1, lu=0.08, lf=0.42, lelb=70, lelbz=0.0), l=((-0.35, 0.9, 0.2), (-0.6, -0.1, -0.7)))
    koso = Clip("Kosogoe", 5.0, [K(0.0, tatsu, hdyaw=-20), K(0.6, tatsu, hdyaw=6), K(1.05, yoru), K(1.9, yoru, hdyaw=22, hdpitch=2), K(2.6, yoru, hdyaw=4), K(5.0, yoru, hdyaw=4, hdpitch=-1)], fps=20, tsunagu=True, memo="宇迦。岩爺の背を見たまま、コンガの肩へ寄って小声で言う")
    return [hisoba, kake, kao, mimamoru, iki, koso]
