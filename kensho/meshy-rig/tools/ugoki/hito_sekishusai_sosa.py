"""操作キャラクターの石舟斎の通常攻撃 6 段（#689）。姿のキーは sekishusai.py（#141）のまま、骨の表へ焼く。足だけを、今の前進に合わせて組み直す。"""

import hakaru
import sekishusai
from hito_tezukuri import Tezukuri, dan_of
from solve import Solver, Weapon
from stance import Stance

MEMO = (
    "1段目 正面打ち。胸を反らして振りかぶり、前足で踏み込んで真っ向を打つ",
    "2段目 袈裟斬り。右肩の上へ捻り上げ、左下へ斬り抜ける",
    "3段目 胴。左の後ろへ引いた刀を、踏み出して右へ水平に払う",
    "4段目 諸手突き。脇へ引いて沈み、体ごと飛び込む",
    "5段目 回転斬り。右へ引いて片手を離し、跳ねながら一周する",
    "6段目 唐竹割り。沈んで跳ね上がり、床まで斬り下ろす",
)
# 足の運び（hito_tezukuri.py）。どの段も右足が前の送り足。右足で飛び込んで当たりに着き、左足は蹴った後、当たりの後に引き付けて
# 青眼の構えの幅へ戻す（次の段と、構えへの戻りで足が動かない）
MIGI, HIDARI = (-0.33, 0.49), (0.36, -0.13)
FUMI = {
    1: {"r": [(0.03, 0.185, *MIGI, 0.34, 0.0)], "l": [(0.10, 0.31, *HIDARI, 0.20, 0.0)]},
    2: {"r": [(0.02, 0.167, *MIGI, 0.30, 0.0)], "l": [(0.09, 0.29, *HIDARI, 0.20, 0.0)]},
    3: {"r": [(0.02, 0.160, *MIGI, 0.22, 0.0)], "l": [(0.12, 0.31, *HIDARI, 0.18, 0.0)]},
    # 突きは低く長く飛び込む
    4: {"r": [(0.03, 0.216, *MIGI, 0.26, 0.0)], "l": [(0.095, 0.34, *HIDARI, 0.26, 0.0)]},
    # 右足を左前へ着いて当て、跳ねながら回って、左足・右足の順に着く
    5: {
        "r": [(0.03, 0.165, 0.18, -0.45, 0.24, 100.0), (0.22, 0.40, *MIGI, 0.32, 360.0)],
        "l": [(0.10, 0.33, *HIDARI, 0.32, 360.0, -0.8)],
    },
    # 左足を引き付けて沈み、跳んで床まで斬り下ろす
    6: {
        "l": [(0.02, 0.13, 0.36, -2.25, 0.14, 0.0), (0.165, 0.345, 0.36, -0.45, 0.50, 0.0), (0.68, 0.80, *HIDARI, 0.12, 0.0)],
        "r": [(0.13, 0.318, *MIGI, 0.62, 0.0)],
    },
}


def sekishusai_sosa(h):
    solver = Solver(h.rig, Weapon(sekishusai.REPO, "Oodenta", 60, 0.2))
    stud, out = hakaru.stud_of("Sekishusai"), []
    for i, moto in enumerate(sekishusai.attack(Stance(h.rig))[:6], 1):
        out.append(Tezukuri(f"Attack{i}", moto, solver, dan_of("Katana", i), stud, fumi=FUMI.get(i), mae=out[-1] if out else None, tsunagu=i < 6, memo=MEMO[i - 1]))
    return out
