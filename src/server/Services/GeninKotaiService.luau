--!strict
-- 実体化圏の下忍の個体（#76・#82）。出撃メンバーの近くに入った両軍の部隊から下忍を個体として出し、離れたら部隊に戻す。
-- 何体出すかの計算は ReplicatedStorage.Shared.GeninKotai（まとまりの分け方は KotaiHaibun、半径は Jittaikaken）、
-- 数値は Config.luau の GeninKotai・Jittaikaken・KotaiHaibun 節にある。
-- 体（Humanoid のモデル）の生成・消去・動き・被ダメージは EnemyService が持ち、ここは部隊ごとの個体の数だけを扱う。
--
-- 兵数と個体（両軍で同じ）
-- - 兵数は部隊の下忍の全体の数のまま。個体はそのうちの何人かを姿として出したもの（借り出し）で、兵数を超えない
-- - 消した個体は部隊に戻る（兵数は変わらない。返却）
-- - 個体が倒れたら（倒した人によらず）、部隊の兵数を1減らす（ButaiService.changeHeisu。減少の出どころ（プレイヤー・個体戦・
--   将の型・そのほか）を添える。#102）。減った兵数は拠点の耐久にも数える
--   （ButaiService.heisuLost を KyotenService が受ける）。倒れた位置を渡し、部隊の位置でなく倒れた位置が範囲の中の拠点を
--   減らさせる（#134）。秘計の爆破罠のとどめは、拠点の耐久に数えない（silent）
-- - 交戦中の部隊の出ている個体は、交戦の相手の部隊の個体と個体戦をする（#89 の PM判断 2026-10-21。動かすのは EnemyService、
--   相手の選び方と受け持ちの分け方は ReplicatedStorage.Shared.Kotaisen）。相手の部隊は同時にいくつもある（#89 の PM判断
--   2026-10-22 18:41。守備と援軍の個体が同じ敵の部隊の個体と斬り合う）。交戦の様子（相手の部隊ごとの1回の攻撃のダメージ）は
--   EnemyService.setKosenProvider で渡し、部隊ごとの出ている個体の数と、そのうち個体戦の相手を持つ数（加勢も数える）
--   （EnemyService.kirikomiCountOf）は ButaiService.setKotaiProvider で渡す。交戦の計算は相手を持つ個体を入れず、相手の部隊の
--   個体も出ていれば出ている個体を 1 体も入れないので（#644）、その兵数は個体が倒れたときだけ減る（同じ兵を二重に減らさない）。個体戦で相手の個体に倒された個体は、兵数を1減らした
--   うえで ButaiService.noteKotaisen で交戦の損害に数える（撃破数・救援数には数えない）
-- - 交戦の計算の損害を出ていない兵で受けきれない分（ButaiService.addKosenLostListener）は、その部隊の相手を持たない
--   出ている個体を同じ数だけ倒れさせる（EnemyService.defeatKotai。体力の多い個体から）。兵数は交戦の計算で減らし終えて
--   いるので、倒れさせた個体はすぐに個体の表から外し、倒れても兵数を減らさない（撃破数・拠点の耐久・救援数にも数えない）。
--   倒れさせた個体が受けていたダメージの割合は、交戦の計算の端数に足す（ButaiService.addKosenFraction。#89 の PM判断
--   2026-10-22 11:45。計算の損害1人を満ちた兵1人分に数え、出ていない兵が受けるときと同じにする。受けていたダメージを
--   消さない。決まりは ReplicatedStorage.Shared.Kotaisen の taoresaseru）
-- - それでも兵数が個体の数より少なければ（倒れさせられなかった分）、多い分の個体をすぐに部隊へ戻す
-- - 交戦中の部隊へ個体を戻すときは、個体が受けていたダメージの割合を交戦の計算の端数に足す（ButaiService.addKosenFraction。
--   出ている兵から出ていない兵へ移るときに、体力の減りを引き継ぐ）。出す個体はいつも体力が満タン
-- - 部隊がいなくなったら（敗走など）、その部隊の個体を消す。部隊 ID を別の軍の部隊が使い直したときも、前の軍の個体を消す
--
-- 出し入れ（戦闘のフェーズの間、Interval ごと）
-- - 守備が 0 になって補充した拠点（KyotenService.hojuDone）の範囲の中に出撃メンバーがいれば、間隔の残りを待たずに次の判断を
--   する（#134 の PM判断 2026-10-21 15:52。補充から個体が出るまでの待ちを縮め、拠点兵を倒し切ったらすぐ次の群れと戦える。
--   その後はまた Interval ごと）
-- - 対象は、両軍の部隊のうち潜んでいない伏兵でないもの。半径・視界・Spread・MaxPerTick の決まりは両軍で同じ
-- - 区画の中にいる倒れていない出撃メンバーとの距離で、部隊ごとの個体の数（目標）を決める（GeninKotai.planWaku）。
--   サーバー全体の上限は MaxKotai（両軍とパーティー全体の合計で既定 160 体。1人あたりでも敵軍だけでもない）。上限を先に
--   近いメンバーのまとまりごとに人数の比で分け（#85）、まとまりの取り分の MikataRate（25%。
--   MikataRateStage に書いたステージはその割合）までを味方軍の個体にする（25% で 1人なら 40 体、離れた2人なら 20 体ずつ）。
--   まとまりの枠は近くの部隊の兵数（味方軍はその上限まで）を超えず、余りはほかのまとまりへ回す
-- - 敵軍の目標は、まとまりの枠から味方軍が押さえている数（部隊ごとの max(出ている数, min(目標, 出ている数 + 返却の求め))
--   の和）を引いた残りで決める。まだ出ていない味方軍の目標だけでは、同じまとまりの敵軍を減らさない（ほかのまとまりへ回す
--   余りからは除く）。目標より多く視界の中に残る味方軍の個体は、同じまとまりの敵軍が返す（ほかのまとまりは減らさない。
--   使われていない共用枠に入った分は、下の共用枠のはみ出しとして需要に数えるので返さない）
-- - 返却の求めは、今出せる味方軍の部隊だけが持つ（GeninKotai.updateRequests）。今出せる = 部隊の周りに出し入れしてよい位置が
--   あり、まとまりの味方軍の予算（味方軍の目標 + はみ出し − まとまりの味方軍の出ている数。下の共用枠）が 1 以上。
--   今出せなくなったら求めを取り下げ、敵軍の補充も止めない。求めは足りない数とまとまりの味方軍の予算を超えず、
--   MikataReclaimStep 増やすのは、まとまりの前の返却が済んでいるとき（敵軍の出ている数 ≤ 今の求めで決めた敵軍の目標）の
--   1部隊だけ。目標が 0 になったら（部隊が離れたら）、部隊がいなくなったら取り消し、足りたら外す。メンバーが1人も重ならない
--   まとまりへ移ったら 0 から積み直す。返却を求めている味方軍の部隊がいるまとまりでは、敵軍を補充しない
-- - 目標より多い個体は、出撃メンバーから遠い個体から部隊へ戻す。味方軍の枠を空けるために敵軍を戻す分は、視界の外の個体
--   だけを戻す（遠くても視界の中の個体は消さないので、返せない間は味方軍が待つ）。
--   味方軍の部隊と、どのまとまりにも入らない敵軍の部隊は部隊ごとに戻す。まとまりに入る敵軍は、まとまりごとに
--   「敵軍の部隊の出ている数の合計 − 目標の合計」を、まとまりの敵軍の全部隊の個体から遠い順に戻す（returnExcess。
--   ある部隊の個体がすべて視界の中でも、ほかの部隊の視界の外の個体から返す。目標より多い部隊と少ない部隊は残ってよい）
-- - 目標に足りない部隊には、味方軍の部隊を先に、足りない数の多い部隊から順に、部隊の位置の周り（Spread の円の中、
--   区画の中、地面の上）に出す（GeninKotai.fill）。まとまりの枠の残り（味方軍は、まとまりの味方軍の予算の残りも）と、
--   MaxKotai の残りと、1回の判断の MaxPerTick 体を超えない。撃破などで空いた枠は、待っている味方軍に先に回る
-- - 出し入れする位置は、出撃メンバーの視界の外に限る（CameraViewService。#81）。ただし、出撃メンバー全員から
--   PopDistance より遠い位置なら、視界の中でも出し入れする（実体化圏の縁の遠くで、目立たないため。GeninKotai.canPop）。
--   味方軍の枠を空けるために敵軍の個体を戻すときだけは、遠くても視界の中では戻さない（GeninKotai.canReclaim）。
--   倒れたメンバーも、体が残っている間はカメラが戦場を映しているので、視界にも遠さの判定にも入れる。
--   部隊の位置の周り（Spread の円）に出せる位置が無ければ、Spread〜WideSpread の輪の視界の外に出す（#76。正面を向いて
--   いても、横や後ろから歩いて来る）。それでも無ければ、次の判断まで見送る（視界の中の出し入れの保留）
-- - 拠点の守備の部隊（両軍とも。#644）の個体は、部隊が自分の拠点の範囲の中にいて拠点が同じ軍の間、上の決まりに
--   よらず拠点の中央と四隅の歩ける点から、2〜3 体のかたまりで出す（#482 #631。本人 2026-12-10「入口で倒したあと拠点の外の背後から
--   補充される。中央から湧くように全ステージ一律」、2026-12-25「2,3人かたまりずつで拠点の真ん中、四隅のどこからか出る」。決まりは ReplicatedStorage.Shared.ShubiChuo、値は Config.luau の ShubiChuo 節）。
--   視界の中でもよく、見える位置は将の登場と同じ煙（Tojo 節。#336）を先に出し、Okure 秒の後の判断で体を出す（出した位置の
--   種類 Chuo）。歩ける点が無い拠点と、範囲の外にいる間（戻る途中など）は今までどおり。並び方の席（#356）は先に使う
-- - 空待ち（敵軍の拠点の範囲の中に出撃メンバーがいて、その拠点の敵軍の部隊に兵数が残るのに、個体が1体も出ていない。
--   GeninKotai.updateKaramachi）が KaramachiWait 秒続いたら、その拠点の敵軍の部隊の個体だけは、視界の中でも出撃メンバー
--   全員から KaramachiMinDistance より離れた位置に、煙玉の見た目（Vfx.smoke）を添えて出す（#76。攻める相手も耐久の減りも
--   無いまま待たせない。拠点の外と味方軍の拠点では、視界の中に出さない）。
--   守備が 0 になって補充した拠点（KyotenService.hojuDone）では、補充の待ちも空待ちに数え、空待ちの始まりを補充した時から
--   守備が目標を下回ってから補充するまでの秒（およそ Kyoten 節の HojuMachi。2026-10-24 JST の PM判断で補充は目標 10 を
--   下回ったときになったが、さかのぼらせるのは守備が 0 から補充した拠点だけのまま）さかのぼらせる（#134 の PM判断 2026-10-21 15:52。
--   補充の待ちと空待ちを重ねない。補充した後の次の判断で、範囲の中に出撃メンバーがいて個体が1体も出ていなければ、待たずに
--   視界の中にも出してよい）。さかのぼった分は空待ちの記録（karamachiLongest・窓口の秒・出力）に数えない
-- - 道の障壁（#129 の可逆の試験。MichiShohekiService）を置いている間は、個体を出す位置を通れる範囲の中（縁から
--   MichiShoheki 節の KotaiFuchi 内側）へ寄せてから、区画・地面・視界を確かめる（壁の外や壁の上に出さない）。
--   出す数と出し入れの決まりは変えない
-- - 出す位置がその部隊の軍を止める秘計の落石の岩の並びの中なら、部隊の位置の側の岩の外へ寄せてから、区画・地面・視界を確かめる
--   （RakusekiService.sotoOf。#99。地面の高さの計算は岩を数えないので、そのままだと柱の中に出て地面の下へ落ちる。部隊の側へ
--   寄せて、岩の向こうに出して部隊から切り離さない）。増援の部隊の個体も同じ。#114 の PM判断 2026-10-24 から、岩は両軍を止めるので
--   落石を使った軍の部隊も同じ。
--   部隊の位置から見てその岩の並びの向こうの位置（RakusekiService.yokogiru。部隊の周りの輪が岩の向こうへはみ出した所）と、
--   岩の外へ寄せた先がほかの体に重なる位置（EnemyService.kasanaru。寄せた先は並びの縁の外の線に集まる）は選ばず、ほかの候補を
--   探す（選ばなかった数は窓口の DumpRakuseki の miokuri。Mukou・Kasanari）
-- - 体の色は、味方軍は出撃したステージのストーリーのクランの色（Stages.clanOf）、敵軍はクランによらず軍の赤（Colors.Body。
--   #142 の PM判断 2026-10-23。EnemyService が渡した色によらず塗る）。体のクラン（Stages.clanOf）も渡し、そのクランの型紙の
--   骨の体を組めていれば、EnemyService が骨の体で出して塗らない（#142。両軍同じ）
-- - 味方軍の個体はプレイヤーを狙わず、交戦していなければ部隊の位置の周りの自分の位置へ戻る（部隊について歩く。EnemyService）。
--   交戦中は相手の部隊の個体と斬り合い、近くの単騎の敵軍の上忍の個体には交戦していなくても斬りかかる（#89・#102）
-- - 戦う相手がいない個体が戻る自分の位置（部隊の周りの Spread の円）が、その部隊の軍を止める落石の岩の並びにかかるときは、
--   円がかからない所まで部隊の側へ寄せた位置の周りへ戻る（RakusekiService.modoriOf を EnemyService.setHomeProvider で渡す。
--   #99。部隊のデータの位置は岩の並びの手前まで来たり、岩を落とした所にいたりして、並びの中や縁に来ることがあるので、自分の位置が
--   岩の中の個体が岩の面へ寄り集まらないように）。増援の部隊の個体も同じ（両軍）。部隊のデータは岩を越えない
--   （HoshinService・ButaiService。#99 の PM判断 2026-10-23 15:45、#114 の PM判断 2026-10-24）ので、データが岩の向こうへ動いて
--   個体が岩の手前に残ることは無い。岩を落とす前から岩の向こうで戦っていた個体は、今までどおり岩の面で止まる
-- - 部隊の位置から見てその部隊の軍を止める落石の岩の並びの向こうにいる個体（岩を落としたときに部隊のデータと反対の側にいた
--   個体など。岩に止められて部隊へ戻れない）は、出し入れの決まり（popSafe。視界の外か、戦場を見ているメンバー全員から
--   PopDistance より遠い）で部隊へ戻す（returnMukou。#99 の PM判断 2026-10-23 15:45 の見直し条件「岩の両側に部隊と兵が分離し
--   続ける」）。目標の数は変えないので、同じ判断で部隊の側へ出し直す（出す位置は岩の向こうを選ばない）。視界の中の近い個体
--   （目の前のプレイヤーと戦っている個体など）は残す。増援の部隊の個体も同じ（両軍）
-- - 増援の部隊（ButaiService.zoenOf。#181 の PM判断 2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）の個体は、部隊の周りと
--   輪に視界の外の位置が無ければ、空待ちと同じく視界の中でも出撃メンバー全員から KaramachiMinDistance より離れた位置に、煙玉の
--   見た目を添えて出す（出した位置の種類は Zoen。視界の外を待つだけで、走って合流する姿を出さずに終えない）。数と枠の決まり
--   （MaxKotai・MikataRate）はほかの部隊と同じで、増援の部隊も枠に数える
-- - 増援の部隊が将の部隊に合流したら（transfer）、出ている個体を消さずに、合流した部隊の個体にする（EnemyService.setButaiOf。
--   個体はそのまま合流した部隊の位置の周りの自分の位置へ歩く）。合流した部隊の兵数は合流した兵の分だけ先に増えている
-- - 増援の部隊の個体の歩く速さは、走る間だけ増援の部隊の速さ（Zoen 節の Speed）にそろえ（EnemyService.setKotaiSpeed）、合流して
--   将の部隊の個体になったら（上忍が撃破されて上忍なしの部隊になったときも）下忍の速さに戻す（#181 の PM判断 2026-10-23 朝
--   「増援が本当に駆けつける」。データの部隊だけが先に着いて、見えている兵が取り残されないように。全下忍は速くしない）。
--   出したとき・合流したとき・判断の間隔ごとにそろえる。窓口の SetZoenKotai off で比べるときはそろえない。
--   隊を率いる将の歩く速さで進めている部隊（ButaiService.setSpeed の kotai。#682）の個体も、同じ所でその速さにそろえ、外れたら戻す
-- - 増援の部隊の個体は、合流するまで両軍ともプレイヤーも個体戦の相手も狙わず、部隊について将へ走る（#181 の PM判断 2026-10-23 11:45
--   「増援として移動中の兵は、敵味方共通で合流を優先し、近くのプレイヤーや他部隊を自発的に追って攻撃しない」。決まりは
--   ReplicatedStorage.Shared.Zoen の neraiOsaeOf、動かすのは EnemyService.setZoenProvider）。被弾・反応・撃破はふだんどおりで、
--   合流したら今までの狙いと個体戦に戻る。窓口の SetZoenYusen off で、前の決まり（敵軍の増援の個体も近くのプレイヤーを狙う）と比べる。
--   合流を待つ上限で合流したとき（Machikiri）の、届かなかった兵の狙いと様子は kotaiYosuOf で ZoenService に渡す。
--   見えている兵 0 で合流したときの手がかりに、最後の判断の部隊ごとの一番近いメンバーまでの距離と目標を wakuOf で渡す（#181 の残件）
-- - 空いた枠は、近くの増援の部隊へ先に回す（#181 の PM判断 2026-10-23 17:45「増援速度24を維持、不可視便は別に直す」。決まりは
--   ReplicatedStorage.Shared.GeninKotai の bunpai・fill・pickReturns・kemuriOf）。増援の部隊の目標は、まとまりの中で先に兵数まで分け
--   （味方軍は、共用枠のあるまとまりでは共用枠の数まで。下の共用枠）、出す順も軍ごとに先にする。目標より多い個体を戻すときは、走っている増援の個体をほかの個体の後に見る。味方軍の増援の部隊が
--   枠の返却を求めるかを決める「今出せるか」には、出すときと同じく視界の中の煙玉の位置も数える。全体の上限（MaxKotai）・味方軍の
--   割合（MikataRate）・出し入れの決まり（視界の中の近い個体は戻さない）は変えないので、見えている兵で枠が埋まっている間は、
--   増援の個体は今までどおり出ない（目の前の交戦兵を消して枠を作らない）。窓口の SetZoenWaku off で前の決まりと比べる
-- - まとまりの味方軍の枠のうち少数（共用枠。Config.luau の GeninKotai 節の KyoyoWaku・KyoyoWariai で、1人なら 20 のうち 4）を、
--   増援の部隊と奇襲の戦いの間の伏兵部隊だけが使える枠にする（#181 の PM判断 2026-10-24 09:52 の見直し条件「20枠でも伏兵が枠待ちで
--   出ない」。決まりは ReplicatedStorage.Shared.GeninKotai の冒頭の「共用枠」）。ほかの味方軍の部隊の目標の合計は、味方軍の枠 − 共用枠
--   まで。増援・伏兵の部隊が先に取るのは合わせて共用枠の数まで（1人なら 4）で、残りの兵はほかの部隊と同じく兵数の比で分ける
--   （#181・#113 の PM判断 2026-10-24 11:52「先取りは共用枠分まで、残りは通常配分。伏兵だけで味方の目標20を独占させない」）。
--   奇襲の戦いの間の伏兵部隊（きっかけの敵将を追う間か、奇襲で交戦を始めた相手とまだ交戦している間）は、FukuheiService が
--   setKishuProvider で渡す関数で見分け、増援と同じく目標と出す順を先にする（GeninKotai.ButaiState の kishu）。全体の上限・
--   味方軍の割合・見えている個体を戻さない決まり・兵数の会計は変えない。窓口の SetKyoyoWaku で共用枠の数を替え、off で共用枠の前
--   （共用枠 0、伏兵の印なし）と比べる
-- - 使われていない共用枠（共用枠 − 先取り）を、ほかの部隊の目標より多く見えている個体が埋めている分（はみ出し）は、味方軍の
--   予算の上限と需要に数える（#181 の PM判断 2026-10-24 15:45「19/20なのに増援1人が見えずに合流は許容せず」。前は、その個体を
--   味方軍の予算とまとまりの枠の両方から引いて、味方軍の枠に1つ空きがあっても兵 1 の増援が出なかった。決まりは
--   ReplicatedStorage.Shared.GeninKotai の冒頭の「はみ出し」）。部隊ごとの目標は変えないので、ほかの部隊は共用枠へ出ない
-- - 敵将の戦闘の個体は、部隊の周りの全周でなく兵站の側から出す（#181 の PM判断 2026-11-01 17:04。本人の「敵の兵站側から補充されて
--   ほしい」。可逆の試験。切り分けと候補の順は ReplicatedStorage.Shared.HeitanHoju の冒頭、値は Config.luau の HeitanHoju 節）。
--   敵将が率いる部隊の個体（メンバーが SentoKyori の内。Sho）は、将から本陣へ戻る道筋（HoshinService.zoenMichiOf。増援を出すのと
--   同じ道）の向きの扇、その外側の輪、道の上のメンバー全員から遠い点の順に探す（Michi は遠ければ視界の中でも出す今の決まりのまま）。
--   走る増援の部隊の個体（Zoen）は来た側の扇から選び、煙玉も扇の中に出す。どちらも無ければ代わりの全周（Kawari）で、視界の外（遠ければ
--   視界の中も）かつメンバー全員から KawariMinKyori より離れた位置だけに出し、それも無ければ次の判断まで見送る。通常の個体化・拠点の
--   守備・将を失った部隊・味方軍と、空待ちの煙玉を使う部隊は今までのまま。数・枠・帳簿・合流は変えず、合流の後の移動と追跡による
--   包囲も残す。窓口の SetHeitanHoju で今までの全周と比べ、DumpHojuShutsugen で個体ごとの分類・候補・将からの向きを読む
-- - 個体を出すたびに、モデル・部隊 ID・軍・出した位置の種類（Near・Wide・Karamachi・Zoen・Michi・Kawari）を kotaiSpawned で知らせる
--   （HojuTempoService の補充のテンポの記録が、補充から接敵までと出し方ごとの数を数える。#134）
-- - 戦闘のフェーズが終わったら、個体の表を空にする（体は EnemyService が片付ける）
--
-- 窓口
-- - SetSpawning で出し入れを止める・再開する。止めても出ている個体は残る（ClearEnemies で部隊へ戻す）。
--   止めている間も、兵数より多い個体を戻すことと、いなくなった部隊の個体を消すことは続ける
-- - LogSpawn で、出した・戻した・見送った・倒れて兵数を減らした（個体戦で倒されたかを添える）・交戦の計算の損害で個体を
--   倒れさせたことと、枠の返却を求めた・減らした・取り下げた（今出せない）・外した（足りた）・取り消した（目標 0・
--   部隊がいない・出し入れを止めた）こと、
--   まとまりの敵軍の補充を止めた・再開したことを出力に出す（返却の求めと補充の停止は変わったときだけ。メンバーが1人でも
--   重なるまとまりは同じまとまりとみなす。敵軍の個体を戻した・見送ったことは、まとまりごとに部隊ごとの数を添えて出し、
--   倒れかけの個体は見送った数に入れない）
-- - DumpGeninKotai で両軍の部隊ごとの軍・兵数・個体の数・目標・まとまりの番号・返却の求めと軍ごとの個体の数、
--   この戦闘で部隊へ戻した個体の理由ごとの数（そのうち走っている増援の個体の数も）、
--   DumpZoenWaku で増援の部隊ごとの目標・出ている数・空き・足りない理由の手がかりとメンバーのカメラの向き（#181）、
--   DumpKotaiHaibun でまとまりごとの取り分・枠・味方軍の上限と目標・共用枠と増援・伏兵の部隊の目標と出ている数・押さえている数・
--   敵軍の枠・補充の停止を出す
-- - 拠点の守備の部隊の個体の様子（出ている数・最後の判断の目標・足りない理由の手がかり・一番近いメンバーまでの距離・この戦闘で
--   出した位置の種類ごとの数。jittaiOf）を KyotenService.setJittaiProvider で渡し、KyotenService の DumpKyoten の shubiButai に
--   出す（#134 の PM判断 2026-10-24 JST。帳簿の守備と、実体の数・出現の位置・枠不足を分けて読む）
-- - DumpKosenKotai で、交戦の組ごとに両部隊の個体戦の様子（個体ごとの相手とその部隊と距離と体力、交戦の相手の部隊の一覧、
--   相手を持つ数・プレイヤーを狙う数、
--   体力の平均）と、交戦を始めたときの兵数・交戦の損害の内訳（交戦の計算・個体戦）・それ以外の減り（プレイヤーの撃破など）・
--   計算の損害で倒れさせた個体が受けていたダメージの割合の和・今の個体戦の1撃のダメージと下忍を倒す回数を出す。
--   SetKosenAggro で、交戦中の敵軍の個体がプレイヤーを狙うかを切り替える
-- - SetKaramachi で、空待ちの対策（輪の視界の外と、空待ちが続いたときの視界の中の煙玉）を使うかを切り替える（使わなければ
--   #76 の前と同じ）。DumpGeninKotai に、今の空待ちの秒数・この戦闘で一番長かった空待ちの秒数・出した位置の種類ごとの数を出す
--
-- 上限を比べる設定（#76 の PM判断 2026-10-21。40 → 48 → 60 の段階の比較）
-- - 窓口の SetMaxKotai <上限|default> で、サーバー全体の上限（MaxKotai）だけを替える。既定は 10/21 15:49 の判断で 60 に、
--   2026-10-24 09:38 の判断（本人の指示）で 80 に、2026-11-27 の本人の指示で 160 にし、60・40・48 は測るときと戻すときに使う。味方軍の割合（MikataRate）・
--   返却の数（MikataReclaimStep）・まとまりの配分（#85）の決まりはそのままなので、1人の味方軍の枠は floor(上限 × 割合)。0.25 なら
--   40 で 10、48 で 12、60 で 15、80 で 20、既定の 160 で 40。先読みの数（KotaiPool 節の
--   Prewarm。出撃したステージの上限に合わせた数。GeninKotai.poolOf）も変えないので、ステージの上限より上げた分はプールが空の
--   ときに新しく作る。戦闘の間に打つと次の判断から効き、
--   出撃し直しても続き、テストプレイを止めれば消える（default で Config.luau の今のステージの上限に戻す）
-- - 窓口の SetMaxPerTick <数|default> で 1回の判断で出す個体の上限（MaxPerTick。ステージの値は MaxPerTickStage）を、
--   SetHojuTomeNokori <on|off|default> で、敵軍の補充を止めている間も味方軍の目標の分を残した枠の空きを敵軍へ出すか
--   （HojuTomeNokoriStage。GeninKotai.fill の tomeNokori）を替える（#203 の比べる設定。テストプレイを止めれば消える）
-- - DumpGeninKotai の saidai は、出撃してから（か DumpGeninKotai reset の後）の個体の数の最大（合計・軍ごと。出し入れの
--   判断のたびに数える。戦闘が終わった後も次の出撃まで読める）
-- - 敵軍の個体を出す速さの上限（#481。全ステージで同じ値 Config.luau の GeninKotai 節の TekiShutsugenJogen）。出撃メンバーの
--   まとまりごとに、直近 Byo 秒に新しく出した敵軍の個体（補充・新しい部隊・出し直しのどれも）を Kazu × まとまりの出撃メンバー
--   数までにする（#481 の PM判断 2026-12-10 20:10。窓口で替えた Kazu にも人数を掛ける）。数は
--   メンバーの名前ごとに持ち（TekiShutsugenJogen.luau）、残りを GeninKotai.fill の tekiNokori で敵軍へ出す数にだけ掛ける
--   （味方軍・1回の判断の上限・出す位置の決まりは変えない）。窓口の SetTekiShutsugenJogen <数|off|default> [秒] で替え、
--   DumpTekiShutsugen [reset] でまとまりごとの人数（ninzu）と上限（jogen）・窓の中の数・その最大・60 秒あたり・敵軍の個体の数・
--   上限で見送った数を読む
-- - 負荷の記録の間だけ（KotaiFukaService が setShindanListener で登録する）、判断ごとに上限・出ている数・まとまりの枠と需要・
--   出しに行った数と出した数・出す位置が無く出せなかった数・1回の上限で出しに行かなかった数・戻した数・判断にかかった時間を渡す
--   （上限に届かない理由は ReplicatedStorage.Shared.KotaiFuka が数える。出し方は変えない）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local GeninKotai = require(ReplicatedStorage.Shared.GeninKotai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local HeitanHoju = require(ReplicatedStorage.Shared.HeitanHoju)
local Jittaikaken = require(ReplicatedStorage.Shared.Jittaikaken)
local Kawa = require(ReplicatedStorage.Shared.Kawa)
local KotaiFuka = require(ReplicatedStorage.Shared.KotaiFuka)
local KotaiHaibun = require(ReplicatedStorage.Shared.KotaiHaibun)
local KotaiNarabi = require(ReplicatedStorage.Shared.KotaiNarabi)
local Kotaisen = require(ReplicatedStorage.Shared.Kotaisen)
local KyotenJufuku = require(ReplicatedStorage.Shared.KyotenJufuku)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local ShubiChuo = require(ReplicatedStorage.Shared.ShubiChuo)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local TekiShutsugenJogen = require(ReplicatedStorage.Shared.TekiShutsugenJogen)
local Zoen = require(ReplicatedStorage.Shared.Zoen)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local CameraViewService = require(script.Parent.CameraViewService)
local EnemyService = require(script.Parent.EnemyService)
local Kasanari = require(script.Parent.Parent.Kasanari)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local RakusekiService = require(script.Parent.RakusekiService)
local StageService = require(script.Parent.StageService)
local Vfx = require(script.Parent.Parent.Combat.Vfx)

local GeninKotaiService = {}

local kotaiSpawnedEvent = Instance.new("BindableEvent")
-- 個体を出したときに、モデル・部隊 ID・軍・出した位置の種類（Near は部隊の位置の周り、Wide は輪の視界の外、
-- Karamachi は空待ちが続いた拠点で視界の中、Zoen は増援の部隊の視界の中、Michi は兵站の道の上、Kawari は代わりの全周、
-- Narabi は並び方の席、Chuo は拠点の中央と四隅（#482 #631））で発火する
GeninKotaiService.kotaiSpawned = kotaiSpawnedEvent.Event

-- 部隊の今の交戦で、交戦の計算の損害を出ている個体が受けて倒れさせた数（taoshita）と、生きている個体が足りないので
-- 倒さなかった数（fusoku）と、倒れさせた個体が受けていたダメージの割合の和（hikitsugi。交戦の計算の端数に足した分）。
-- 交戦を始めたときと、交戦の相手が替わったときに数え直す
type KosenRecord = { aite: string, taoshita: number, fusoku: number, hikitsugi: number }

-- 出す位置が視界にかかるかを確かめる高さ。地面から下忍の体の中ほどまで（スタッド）
local BODY_CENTER_HEIGHT = 3
-- 1体を出す位置を探すときに試す回数
local TRIES_PER_KOTAI = 4
-- 味方軍の部隊の周りに出し入れしてよい位置があるかを確かめるときに試す回数
local SPAWNABLE_TRIES = 8
-- 空待ちで視界の中に出すときに比べる位置の数（出撃メンバーに近い位置を選ぶ。#76）
local KARAMACHI_CANDIDATES = 6

-- 最後の判断の枠と目標（窓口の確認用）。stopped はまとまりごとの、敵軍の補充を止めているか
type LastPlan = { plan: GeninKotai.WakuPlan, teki: GeninKotai.TekiPlan, stopped: { boolean } }

-- 部隊 ID ごとの、出している個体のモデル（両軍）
local kotai: { [string]: { Model } } = {}
-- 部隊 ID ごとの、出している個体の軍（部隊 ID を別の軍の部隊が使い直したときに、前の軍の個体を見分ける）
local kotaiGun: { [string]: Gun.Gun } = {}
-- 出し入れを続けるか。窓口の SetSpawning で切り替える
local enabled = true
-- 出した・戻した・見送った・倒れて兵数を減らした・枠の返却を求めたことなどを出力に出すか。窓口の LogSpawn で切り替える
local logEnabled = false
-- 最後に決めた枠と目標（窓口の確認用）
local lastPlan: LastPlan? = nil
-- 味方軍の部隊 ID ごとの、個体を出すために敵軍の個体に枠の返却を求めている数と、求めたまとまりのメンバー
-- （部隊 ID で持つので、まとまりの番号が判断ごとに変わっても引き継ぐ。GeninKotai.updateRequests）
local requests: GeninKotai.Requests = { counts = {}, members = {} }
-- 敵軍の補充を止めているまとまりのメンバー。記録を変わったときだけ出すのに使う（メンバーが1人でも重なるまとまりは、
-- 同じまとまりが続いているとみなし、メンバーが倒れた・合流しただけでは「止めた」「再開した」を出さない）
local stoppedGroups: { { string } } = {}
-- 部隊 ID ごとの、今の交戦で出ている個体を倒れさせた記録（窓口の確認用）
local kosenRecords: { [string]: KosenRecord } = {}

-- 出す位置の種類。Near は部隊の位置の周り（Spread の円）、Wide は Spread〜WideSpread の輪の視界の外、
-- Karamachi は空待ちが続いた拠点で視界の中に出した位置（#76）、Zoen は増援の部隊の個体を視界の中に出した位置（#181）、
-- Michi は敵将の部隊の個体を兵站の道の上に出した位置、Kawari は兵站の側に出せず代わりの全周に出した位置（#181 の HeitanHoju）、
-- Narabi は並び方のある部隊の個体を席に出した位置（#356）、Chuo は拠点の守備の個体を拠点の中央か四隅に出した位置（#482 #631）
type SpotKind = "Near" | "Wide" | "Karamachi" | "Zoen" | "Michi" | "Kawari" | "Narabi" | "Chuo"

-- 空待ちの対策（輪の視界の外と、空待ちが続いたときの視界の中の煙玉。#76）を使うか。窓口の SetKaramachi で切り替える
local karamachiEnabled = true
-- 拠点 ID ごとの、空待ちが始まった時刻（os.clock）。GeninKotai.updateKaramachi
local karamachiSince: { [string]: number } = {}
-- 空待ちが KaramachiWait 秒続いた（視界の中にも出してよい）拠点 ID
local karamachiAllowed: { [string]: boolean } = {}
-- 部隊 ID ごとの、視界の中にも出してよいか（空待ちが続いた拠点の範囲の中の敵軍の部隊）
local karamachiButai: { [string]: boolean } = {}
-- 空待ちが続いた拠点 ID ごとの、範囲の中の敵軍の部隊 ID
local karamachiButaiOf: { [string]: { string } } = {}
-- 空待ちが続いたのに、目標が 0 で出せなかった拠点 ID（記録を1回だけ出す）
local karamachiNoTarget: { [string]: boolean } = {}
-- この戦闘で、拠点 ID ごとの一番長かった空待ちの秒数（終わった分。窓口の確認用）
local karamachiLongest: { [string]: number } = {}
-- 拠点 ID から引く、守備が 0 になって補充した時刻（os.clock。KyotenService.hojuDone）と、守備が目標を下回ってから補充するまでの秒。
-- 次の判断の空待ちの始まりを、その秒だけさかのぼらせる（#134。補充の待ちと空待ちを重ねない）。次の判断で使い切る
local karamachiHoju: { [string]: { at: number, machi: number } } = {}
-- 拠点 ID から引く、今の空待ちの始まりをさかのぼらせた秒（空待ちの記録には数えない）
local karamachiSakanobori: { [string]: number } = {}
-- 守備が 0 になって補充した拠点の範囲の中に出撃メンバーがいたので、間隔の残りを待たずに次の判断をするか（#134）
local hayameru = false
-- この戦闘で出した個体の数を、出した位置の種類ごとに数える（窓口の確認用）
local spawnedBy: { [SpotKind]: number } =
	{ Near = 0, Wide = 0, Karamachi = 0, Zoen = 0, Michi = 0, Kawari = 0, Narabi = 0, Chuo = 0 }
-- 拠点の守備の個体を出す場所（#482 #631。ShubiChuo）。ban は 1 が拠点の中央、2〜5 が四隅、ten は歩ける点（高さは体の中ほど）
type Basho = { ban: number, ten: Vector3 }
-- 拠点 ID ごとの、個体を出す場所。中央の歩ける点が無い拠点は false。戦闘のフェーズが終わったら忘れる
local chuoTen: { [string]: { Basho } | false } = {}
-- 守備の個体を中央と四隅に散らす決まり（#631）の様子。yuko は散らすか（窓口の SetShubiChirasu）、fukuro は拠点 ID ごとの場所を引く
-- 袋、machi は 1 体だけの不足で出さずに待った判断の回数
local chirasu = {
	yuko = Config.ShubiChuo.Chirasu,
	fukuro = {} :: { [string]: ShubiChuo.Fukuro },
	machi = 0,
}
-- 拠点の守備の個体を出す位置と、その場所の番号（Basho の ban）
type Ichi = { spot: Vector3, ban: number }
-- 部隊 ID ごとの、煙を出して体を待つ予約（#482。ShubiChuo.susumiOf）。at は煙を出した時刻（os.clock）、spots は体を出す位置
local chuoYoyaku: { [string]: { at: number, spots: { Ichi } } } = {}
-- 並び方のある部隊（ButaiService.narabiOf。#356）の、席の番号ごとの個体（部隊 ID → 席の番号 → 体）
local narabiSeki: { [string]: { [number]: Model } } = {}
-- この戦闘で、部隊 ID ごとに出した個体の数を、出した位置の種類ごとに数える（#134 の窓口 DumpKyoten の守備の出現の位置）。
-- 部隊 ID を別の軍の部隊が使い直したら（取った拠点の守備の部隊 Shubi<拠点 ID> など）、数え直す
local spawnedByButai: { [string]: { gun: Gun.Gun, kinds: { [SpotKind]: number } } } = {}
-- この戦闘で、部隊の位置から見て落石の岩の向こうにいたので部隊へ戻した個体の数（returnMukou。窓口の確認用）
local iwaMukouModoshi = 0

-- 窓口の SetMaxKotai で替えたサーバー全体の上限（#76 の比べる設定）。nil なら Config.luau の MaxKotai
local maxKotaiOverride: number? = nil
-- 端末の倍率で下がる途中の上限（#204。susumeruCap が出し入れの判断のたびに進める。nil なら GeninKotai.capOf のまま）
local yuruyaka: { cap: number? } = {}
-- 窓口で替えた出す速さの設定（#203 の比べる設定。nil なら Config.luau の今のステージの値）。perTick は SetMaxPerTick の
-- 1回の判断で出す個体の上限、tomeNokori は SetHojuTomeNokori の、補充を止めている間も枠の空きを敵軍へ出すか。
-- jogenKazu・jogenByo・jogenOff は SetTekiShutsugenJogen の、敵軍の個体を出す速さの上限（#481）
local hayasaOverride: {
	perTick: number?,
	tomeNokori: boolean?,
	jogenKazu: number?,
	jogenByo: number?,
	jogenOff: boolean?,
} =
	{}
-- 敵軍の個体を出す速さの上限の記録（#481。TekiShutsugenJogen）。kiroku はメンバーごとの出した時刻で、上限を決める。
-- tokei は窓口の DumpTekiShutsugen の数（まとまりの印ごと。上限は変えない）で、since は数え始めた時刻。出撃したとき・
-- 戦闘が終わったときに両方を、窓口の reset（DumpTekiShutsugen・DumpGeninKotai）で tokei だけを数え直す
type TekiShutsugenTokei = {
	members: { string },
	ruikei: number,
	madoSaidai: number,
	tekiKotaiSaidai: number,
	jogenKai: number,
	miokuriSaigo: number,
}
local tekiShutsugen: {
	kiroku: TekiShutsugenJogen.Kiroku,
	tokei: { [string]: TekiShutsugenTokei },
	since: number,
} =
	{ kiroku = TekiShutsugenJogen.new(), tokei = {}, since = os.clock() }
-- 個体の数の最大（#203。窓口の DumpGeninKotai の saidai）。出し入れの判断のたびに数え、出撃したときと
-- DumpGeninKotai reset で数え直す。since は数え始めた時刻、at は合計が最大になった時刻
local saidai = { total = 0, Mikatagun = 0, Tekigun = 0, since = os.clock(), at = os.clock() }
-- 窓口の SetMaxKotai で替えられる上限の最大（GeninKotai.spec の「上限は数十体」の確かめと同じ 100）
local MAX_KOTAI_LIMIT = 320
-- 出し入れの判断ごとに様子を渡す関数（負荷の記録の間だけ KotaiFukaService が登録する）
local shindanListener: ((shindan: KotaiFuka.Shindan) -> ())? = nil
-- 今の判断で部隊へ戻した個体の数（判断の様子に添える）
local returnedThisTick = 0
-- 増援の部隊の個体の歩く速さを、走る間だけ増援の部隊の速さにそろえるか（#181。窓口の SetZoenKotai で比べるときに切る）
local zoenSpeedEnabled = true
-- 歩く速さを種類の速さから替えた個体と、当てた速さ、そのときの体を出した回の印（EnemyService.useOf。体を使い回したら別の個体とみなす）
local zoenSpeedOf: { [Model]: { use: number, hayasa: number } } = {}
-- 増援の部隊の個体が、合流するまで狙いを抑えて将へ走るか（#181 の PM判断 2026-10-23 11:45。窓口の SetZoenYusen で比べるときに切る）
local zoenYusenEnabled = true
-- 空いた枠を近くの増援の部隊へ先に回すか（#181 の PM判断 2026-10-23 17:45。目標と出す順を先にし、戻すときは後に見て、返却を求める
-- 「今出せるか」に煙玉の位置を数える。窓口の SetZoenWaku で前の決まりと比べるときに切る）
local zoenWakuEnabled = true
-- 共用枠を使うか（#181 の PM判断 2026-10-24 09:52 の見直し条件。窓口の SetKyoyoWaku off で、共用枠 0・奇襲中の伏兵の印なしの前の
-- 配分と比べるときに切る）と、窓口で替えた共用枠の決まり（nil なら Config.luau の KyoyoWaku・KyoyoWariai）
local kyoyoEnabled = true
local kyoyoOverride: GeninKotai.Kyoyo? = nil
-- 部隊が奇襲の戦いの間の伏兵部隊かを返す関数（FukuheiService が setKishuProvider で登録する）
local kishuProvider: ((butaiId: string) -> boolean)? = nil
-- 部隊が一度に出す個体の数の上限を返す関数（無ければ nil。TobidoguService が setJogenProvider で登録する。#532）
local jogenProvider: ((butaiId: string) -> number?)? = nil
-- 部隊 ID から属する軍団の ID を引く関数（GundanService が setGundanProvider で登録する。部隊の兵の体を、再編・増援で作り直した
-- 部隊にも引き継ぐ。#383 #384）
local gundanProvider: ((butaiId: string) -> string?)? = nil
-- 敵将の戦闘の個体を兵站の側から出す決まりの値（#181。Enabled が切り替え。窓口の SetHeitanHoju で替える）
local heitanParams: HeitanHoju.Params = Config.HeitanHoju
-- この戦闘で出した個体の記録（窓口の DumpHojuShutsugen）と、記録を始めた時刻（os.clock）
local heitanKiroku = HeitanHoju.newKiroku()
local heitanStartedAt = os.clock()
-- 上忍 ID ごとの、兵站の道と求めた時刻（os.clock）。出すときだけ、MichiKankaku 秒ごとに求め直す
local heitanMichi: { [string]: { at: number, michi: HeitanHoju.Michi? } } = {}

-- 個体を部隊へ戻した理由。Mokuhyo は目標より多い（味方軍によらない分）、Reclaim は味方軍の枠を空ける、Heisu は兵数が個体の数より
-- 少ない、Kieta は部隊がいなくなったか軍が替わった、Mukou は部隊から見て落石の岩の向こう
type ModoshiRiyu = "Mokuhyo" | "Reclaim" | "Heisu" | "Kieta" | "Mukou"
local function newModoshi(): { [ModoshiRiyu]: number }
	return { Mokuhyo = 0, Reclaim = 0, Heisu = 0, Kieta = 0, Mukou = 0 }
end
-- この戦闘で部隊へ戻した個体の数を理由ごとに数える。zoenModoshiBy はそのうち将へ走る増援の部隊の個体（窓口の確認用。#181）
local modoshiBy = newModoshi()
local zoenModoshiBy = newModoshi()
-- この戦闘で部隊へ戻した個体のうち、部隊 ID を別の軍の部隊が使い直していたので、受けていたダメージを新しい部隊の交戦の
-- 端数へ足さなかった数（#82。窓口の確認用）
local hikitsugiNashi = 0

local function log(message: string)
	if logEnabled then
		print(`[GeninKotai] {message}`)
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 戦闘のフェーズなら、出撃したステージの区画の範囲の目印。戦闘のフェーズでなければ nil
local function battleBounds(): BasePart?
	if StageService.getPhase() ~= "Battle" then
		return nil
	end
	local stageId = StageService.getStage()
	local stage = if stageId then Stages.get(stageId) else nil
	if not stage then
		return nil
	end
	return KukakuService.bounds(stage.kukaku)
end

local function insideBounds(bounds: BasePart, position: Vector3): boolean
	local offset = bounds.CFrame:PointToObjectSpace(position)
	return Mejirushi.insideBounds(offset.X, offset.Z, bounds.Size.X, bounds.Size.Z)
end

-- 出撃したステージの軍 gun のクランの色（味方軍はストーリーのクラン、敵軍は敵軍のクラン）。
-- 分からなければ nil（EnemyService の既定の色）。敵軍の体は、EnemyService が渡した色によらず軍の色（Colors.Body。#142）で塗る
local function kotaiColor(gun: Gun.Gun): Color3?
	local stageId = StageService.getStage()
	local stage = if stageId then Stages.get(stageId) else nil
	return if stage then Colors.Clan[Stages.clanOf(stage, gun)] else nil
end

-- 出撃したステージの軍 gun のクラン（味方軍はストーリーのクラン、敵軍は敵軍のクラン）。EnemyService が骨の体の型紙を選ぶ
-- （#142）。分からなければ nil（R15 の体）
local function kotaiClan(gun: Gun.Gun): Stages.ClanId?
	local stageId = StageService.getStage()
	local stage = if stageId then Stages.get(stageId) else nil
	return if stage then Stages.clanOf(stage, gun) else nil
end

-- 部隊 butaiId の兵に着せる体の型紙の ID（配置の heiKarada。#383 #384。Haichi.heiKaradaOf）。配置に同じ ID の部隊が無ければ
-- 属する軍団の部隊の欄。配置の無いステージ・ロビーと、欄の無い部隊は nil（クランの下忍の体）
local function kotaiHeiKarada(butaiId: string): string?
	local haichi = KyotenService.getHaichi()
	if not haichi then
		return nil
	end
	local provider = gundanProvider
	return Haichi.heiKaradaOf(haichi.butai, butaiId, if provider then provider(butaiId) else nil)
end

-- 区画の中にいる、倒れていない出撃メンバーの水平位置（id は名前）。倒れている間は個体の数の計算に数えない
local function membersInBounds(bounds: BasePart): { KotaiHaibun.Member }
	local points = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and humanoid and humanoid.Health > 0 and insideBounds(bounds, root.Position) then
			table.insert(points, { id = member.Name, x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

-- 部隊の個体の表から、消えた個体と、倒れたことを知らせ終えた個体を外して、残っている個体の数を返す。
-- 体力が 0 になってから倒れたことを知らせる（兵数を1減らす）までの個体は数に入れる（個体の数と兵数をずらさないため）
local function prune(butaiId: string): number
	local list = kotai[butaiId]
	if not list then
		return 0
	end
	for index = #list, 1, -1 do
		if not EnemyService.isPresent(list[index]) then
			table.remove(list, index)
		end
	end
	if #list == 0 then
		kotai[butaiId] = nil
		kotaiGun[butaiId] = nil
		return 0
	end
	return #list
end

local function totalCount(): number
	local total = 0
	for id in table.clone(kotai) do
		total += prune(id)
	end
	return total
end

-- 軍 gun の、今出している個体の数
local function countOfGun(gun: Gun.Gun): number
	local total = 0
	for id in table.clone(kotai) do
		local count = prune(id)
		if kotaiGun[id] == gun then
			total += count
		end
	end
	return total
end

-- 部隊の、今出している個体の数（秘計が部隊の兵数を割合で減らすとき、個体として出ていない分だけに掛けるのに使う。両軍）
function GeninKotaiService.countOf(butaiId: string): number
	return prune(butaiId)
end

-- 部隊 butaiId（位置 x, z）に個体が出ているか、出し入れの判断で個体を出せる距離にいるか（#567）。出ていなければ、出す部隊を
-- 選ぶ決まり（GeninKotai.planWaku。区画の中の倒れていない出撃メンバーとの水平の距離が AppearRadius の内）と同じ。外なら、
-- この部隊の個体は今は出ない
function GeninKotaiService.daseruKyoriKa(butaiId: string, x: number, z: number): boolean
	if prune(butaiId) > 0 then
		return true
	end
	local bounds = battleBounds()
	if not bounds then
		return false
	end
	local distance = Jittaikaken.nearestDistance({ x = x, z = z }, membersInBounds(bounds))
	return Jittaikaken.shouldAppear(false, distance)
end

-- 部隊 butaiId の出ている個体の歩く速さを、増援の部隊なら増援の速さに、将の歩く速さで進めている部隊（#682）ならその速さに、ほかの
-- 部隊なら下忍の速さにそろえる（#181。変えた個体だけ戻す）
local function syncZoenSpeed(butaiId: string)
	local list = kotai[butaiId]
	if not list then
		return
	end
	local hayasa = ButaiService.kotaiSpeedOf(butaiId)
	if ButaiService.goeiOf(butaiId) ~= nil then
		-- 付いてくる人物の部隊（#159）の個体も、プレイヤーの走りに置いていかれない速さにする（部隊が全滅するまで変わらない）
		hayasa = Config.Tsuiju.Butai.KotaiSpeed
	elseif zoenSpeedEnabled and ButaiService.zoenOf(butaiId) ~= nil then
		hayasa = Config.Zoen.Speed
	end
	for _, model in list do
		local use = EnemyService.useOf(model)
		local ateta = zoenSpeedOf[model]
		local applied = if use ~= nil and ateta ~= nil and ateta.use == use then ateta.hayasa else nil
		if hayasa and applied ~= hayasa then
			if use and EnemyService.setKotaiSpeed(model, hayasa) then
				zoenSpeedOf[model] = { use = use, hayasa = hayasa }
			end
		elseif not hayasa and applied then
			EnemyService.setKotaiSpeed(model, nil)
			zoenSpeedOf[model] = nil
		end
	end
end

-- 増援の部隊の個体の速さを増援の速さにそろえるか（#181 の比べる設定。窓口の SetZoenKotai）。切ったら、そろえていた個体を戻す
function GeninKotaiService.setZoenSpeed(value: boolean)
	zoenSpeedEnabled = value
	for id in kotai do
		syncZoenSpeed(id)
	end
	if not value then
		table.clear(zoenSpeedOf)
	end
end

-- 部隊 butaiId の出ている生きている個体の水平の位置（#181 の増援が、見えている兵が将に近づいたかを見る）。無ければ空
function GeninKotaiService.kotaiPointsOf(butaiId: string): { { x: number, z: number } }
	local points = {}
	for _, model in kotai[butaiId] or {} do
		local position = EnemyService.positionOf(model)
		if position then
			table.insert(points, { x = position.X, z = position.Z })
		end
	end
	return points
end

-- 最後の出し入れの判断での、部隊 butaiId の一番近い出撃メンバー（区画の中の倒れていない人）までの距離 kyori（いなければ nil）と
-- 個体の目標 mokuhyo（#181 の残件。見えている兵 0 で合流した増援の手がかり Zoen.mienaiRiyuOf に使う。動きは変えない）。
-- まだ判断していないか、出し入れを止めているか、最後の判断の後に足した部隊なら nil
function GeninKotaiService.wakuOf(butaiId: string): { kyori: number?, mokuhyo: number }?
	local last = lastPlan
	if not last or last.plan.heisuOf[butaiId] == nil then
		return nil
	end
	local mokuhyo = last.plan.mikataTargets[butaiId] or last.teki.targets[butaiId] or 0
	return { kyori = last.plan.distances[butaiId], mokuhyo = mokuhyo }
end

-- 増援の部隊の個体が、合流するまで狙いを抑えて将へ走るか（#181 の比べる設定。窓口の SetZoenYusen）。次に考えるときから効く
function GeninKotaiService.setZoenYusen(value: boolean)
	zoenYusenEnabled = value
end

function GeninKotaiService.zoenYusenEnabled(): boolean
	return zoenYusenEnabled
end

-- 見えている兵1体の、将の位置から見た様子と、届かなかった理由の手がかり（#181。窓口と出力の確認用）
export type ZoenKotai = {
	name: string,
	-- 将の位置からの距離
	kyori: number,
	-- 狙っているもの（プレイヤーの名前か、個体戦の相手の個体の名前）。無ければ nil
	nerai: string?,
	-- 被弾の反応の種類。反応の最中でなければ nil
	hanno: string?,
	-- 届かなかった理由の手がかり（Zoen.todokanaiRiyuOf。将の近くにいる兵にも付けるが、使うのは遠い兵だけ）
	riyu: Zoen.TodokanaiRiyu,
}

-- 部隊 butaiId の出ている生きている個体の、将の位置 target から見た様子（EnemyService.kotaiYosuOf）と届かなかった理由の手がかりを、
-- 将から遠い順に返す（#181 の合流を待つ上限で合流したときの記録と、窓口の DumpZoenKotai。動きは変えない）
function GeninKotaiService.kotaiYosuOf(butaiId: string, target: { x: number, z: number }): { ZoenKotai }
	local list: { ZoenKotai } = {}
	for _, model in kotai[butaiId] or {} do
		local yosu = EnemyService.kotaiYosuOf(model, target.x, target.z)
		if yosu then
			table.insert(list, {
				name = model.Name,
				kyori = yosu.kyori,
				nerai = yosu.nerai,
				hanno = yosu.hanno,
				riyu = Zoen.todokanaiRiyuOf(yosu),
			})
		end
	end
	table.sort(list, function(a, b)
		return a.kyori > b.kyori
	end)
	return list
end

-- 部隊 fromId の出ている個体を、同じ軍の部隊 toId の個体にする（#181 の PM判断 2026-10-23 00:38。増援の部隊が将の部隊に合流した
-- とき、個体を消さずにそのまま合流した部隊について歩かせる）。呼ぶ側は toId の兵数を先に合流した兵の分だけ増やしておく
-- （個体の数は兵数を超えない）。移した個体の数を返す。fromId に個体が無いか、toId の個体が別の軍なら 0
function GeninKotaiService.transfer(fromId: string, toId: string): number
	if prune(fromId) == 0 or fromId == toId then
		return 0
	end
	local gun = kotaiGun[fromId]
	if prune(toId) > 0 and kotaiGun[toId] ~= gun then
		return 0
	end
	local list = kotai[fromId] :: { Model }
	local target = kotai[toId] or {}
	local moved = 0
	for _, model in list do
		if EnemyService.setButaiOf(model, toId) then
			table.insert(target, model)
			moved += 1
		end
	end
	kotai[fromId] = nil
	kotaiGun[fromId] = nil
	if #target > 0 then
		kotai[toId] = target
		kotaiGun[toId] = gun
	end
	-- 合流した個体の歩く速さを下忍の速さに戻す
	syncZoenSpeed(toId)
	log(`増援の部隊 {fromId} の個体 {moved} 体を、合流した部隊 {toId} の個体にした`)
	return moved
end

-- 出撃メンバーに 1 人でもタッチの端末がいるか（#204。CameraViewService が持つ端末の種類。戦闘の外は誰もいないので false）
local function touchAriOf(): boolean
	return CameraViewService.touchAri(StageService.getMembers())
end

-- 今のサーバー全体の上限（窓口の SetMaxKotai で替えた値か、Config.luau の今のステージの上限に端末の倍率を掛けた数。
-- GeninKotai.capOf。#203・#204）。端末で下がるときは、出し入れの判断（susumeruCap）が今いる個体の減るのに合わせて下げた値
local function capOf(): number
	return maxKotaiOverride or yuruyaka.cap or GeninKotai.capOf(StageService.getStage(), touchAriOf())
end

-- 出し入れの判断のたびに、端末の倍率を掛けた上限へ今の上限を進める（GeninKotai.yuruyakaCap。#204）。戦闘の外と窓口の
-- SetMaxKotai の間は持たない（次の戦闘は最初から新しい上限）
local function susumeruCap(total: number): number
	if maxKotaiOverride or StageService.getPhase() ~= "Battle" then
		yuruyaka.cap = nil
		return capOf()
	end
	local cap = GeninKotai.yuruyakaCap(yuruyaka.cap, GeninKotai.capOf(StageService.getStage(), touchAriOf()), total)
	yuruyaka.cap = cap
	return cap
end

-- 今の 1回の判断で出す個体の上限（窓口の SetMaxPerTick で替えた値か、Config.luau の今のステージの値。#203）
local function perTickOf(): number
	return hayasaOverride.perTick or GeninKotai.maxPerTickOf(StageService.getStage())
end

-- まとまりの取り分のうち味方軍の個体に回す割合の上限（Config.luau の今のステージの値。GeninKotai.mikataRateOf。#704）
local function mikataRateOf(): number
	return GeninKotai.mikataRateOf(StageService.getStage())
end

-- 敵軍の補充を止めている間も、味方軍の目標の分を残した枠の空きを敵軍へ出すか（窓口の SetHojuTomeNokori で替えた値か、
-- Config.luau の今のステージの値。#203）
local function tomeNokoriOf(): boolean
	local override = hayasaOverride.tomeNokori
	if override ~= nil then
		return override
	end
	return GeninKotai.tomeNokoriOf(StageService.getStage())
end

-- 今の敵軍の個体を出す速さの上限（#481。窓口の SetTekiShutsugenJogen で替えた値か、Config.luau の値。全ステージで同じ）。
-- 上限を切っていれば Kazu が nil
local function jogenParamsOf(): TekiShutsugenJogen.Params
	local base = Config.GeninKotai.TekiShutsugenJogen
	return {
		Byo = hayasaOverride.jogenByo or base.Byo,
		Kazu = if hayasaOverride.jogenOff then nil else hayasaOverride.jogenKazu or base.Kazu,
	}
end

-- 出す速さの上限の数（窓口の DumpTekiShutsugen）を数え直す。zenbu なら上限を決める記録も捨てる（出撃・戦闘の終わり）
local function resetTekiShutsugen(zenbu: boolean)
	if zenbu then
		tekiShutsugen.kiroku = TekiShutsugenJogen.new()
	end
	tekiShutsugen.tokei = {}
	tekiShutsugen.since = os.clock()
end

-- 個体の数の最大を数え直す（今の数から）
local function resetSaidai()
	saidai.total, saidai.Mikatagun, saidai.Tekigun = 0, 0, 0
	saidai.since = os.clock()
	saidai.at = saidai.since
end

-- 今の個体の数で、最大を更新する（出し入れの判断の最後。個体の表を 1 回たどるだけ）
local function updateSaidai()
	local mikata, teki = 0, 0
	for id, list in kotai do
		if kotaiGun[id] == "Mikatagun" then
			mikata += #list
		else
			teki += #list
		end
	end
	if mikata + teki > saidai.total then
		saidai.total = mikata + teki
		saidai.at = os.clock()
	end
	saidai.Mikatagun = math.max(saidai.Mikatagun, mikata)
	saidai.Tekigun = math.max(saidai.Tekigun, teki)
end

-- 今の出す速さとプールの設定（負荷の記録の settei が使う。#203）。capDefault は今のステージの既定の上限、maxPerTick は
-- 1回の判断で出す個体の上限、tomeNokori は補充を止めている間も枠の空きを敵軍へ出すか、prewarm・maxIdle は今のステージの
-- プールの先読みの数と置ける数の上限
function GeninKotaiService.hayasaOf(): {
	capDefault: number,
	maxPerTick: number,
	tomeNokori: boolean,
	prewarm: { [Gun.Gun]: number },
	maxIdle: { [Gun.Gun]: number },
}
	local stageId = StageService.getStage()
	local prewarm: { [Gun.Gun]: number } = {}
	local maxIdle: { [Gun.Gun]: number } = {}
	local touchAri = touchAriOf()
	for _, gun in Gun.list do
		prewarm[gun], maxIdle[gun] = GeninKotai.poolOf(stageId, gun, nil, nil, touchAri)
	end
	return {
		capDefault = GeninKotai.capOf(stageId, touchAri),
		maxPerTick = perTickOf(),
		tomeNokori = tomeNokoriOf(),
		prewarm = prewarm,
		maxIdle = maxIdle,
	}
end

function GeninKotaiService.capOf(): number
	return capOf()
end

-- 今のステージの、味方軍の個体に回す割合の上限（負荷の記録と補充の記録に添える。#704）
function GeninKotaiService.mikataRateOf(): number
	return mikataRateOf()
end

-- 上限 cap のときの、1人（まとまりが1つ）の味方軍の枠（planWaku の mikataCap と同じ求め方）
local function soloMikataOf(cap: number): number
	return math.floor(cap * math.clamp(mikataRateOf(), 0, 1) + 1e-9)
end

function GeninKotaiService.soloMikataOf(cap: number): number
	return soloMikataOf(cap)
end

-- 今の共用枠の決まり（窓口の SetKyoyoWaku で替えた値か、Config.luau の KyoyoWaku・KyoyoWariai。off なら共用枠 0）
local function kyoyoOf(): GeninKotai.Kyoyo
	if not kyoyoEnabled then
		return { waku = 0, wariai = 0 }
	end
	return kyoyoOverride or { waku = Config.GeninKotai.KyoyoWaku, wariai = Config.GeninKotai.KyoyoWariai }
end

-- 部隊が奇襲の戦いの間の伏兵部隊かを返す関数を登録する（nil で外す。FukuheiService が登録する。#181・#113 の共用枠）
function GeninKotaiService.setKishuProvider(provider: ((butaiId: string) -> boolean)?)
	kishuProvider = provider
end

-- 部隊を奇襲の戦いの間の伏兵部隊として、目標と出す順を先にし、共用枠を使わせるか（窓口の SetKyoyoWaku off なら使わない）
local function kishuOf(butaiId: string): boolean
	local provider = kishuProvider
	return kyoyoEnabled and provider ~= nil and provider(butaiId)
end

-- 部隊が一度に出す個体の数の上限を返す関数を登録する（nil で外す。TobidoguService が登録する。#532。GeninKotai.luau の「出す数の
-- 上限」）
function GeninKotaiService.setJogenProvider(provider: ((butaiId: string) -> number?)?)
	jogenProvider = provider
end

-- 部隊 ID から属する軍団の ID を引く関数を登録する（nil で外す。GundanService が登録する。部隊の兵の体。#383 #384）
function GeninKotaiService.setGundanProvider(provider: ((butaiId: string) -> string?)?)
	gundanProvider = provider
end

-- 出し入れの判断ごとに様子を渡す関数を登録する（nil で外す。負荷の記録の間だけ KotaiFukaService が登録する）
function GeninKotaiService.setShindanListener(listener: ((shindan: KotaiFuka.Shindan) -> ())?)
	shindanListener = listener
end

-- 戦場を見ている出撃メンバーの体の水平位置。倒れていても、体が残っている間はカメラが戦場を映しているので入れる
local function watchersOf(): { KotaiHaibun.Member }
	local points = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			table.insert(points, { id = member.Name, x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

-- 戦場を見ているメンバー（watchers）全員から PopDistance より遠いか
local function farFromAll(position: Vector3, watchers: { KotaiHaibun.Member }): boolean
	for _, point in watchers do
		local dx, dz = point.x - position.X, point.z - position.Z
		if dx * dx + dz * dz <= Config.GeninKotai.PopDistance * Config.GeninKotai.PopDistance then
			return false
		end
	end
	return true
end

-- 出撃メンバーの誰かの視界にかかるか。視界は倒れているメンバーのカメラも含めて見る
local function seenByAnyone(position: Vector3): boolean
	return CameraViewService.seenByAny(StageService.getMembers(), position, Config.GeninKotai.ViewMargin)
end

-- 出し入れしてよい位置か（GeninKotai.canPop）。戦場を見ているメンバー全員から PopDistance より遠いか、誰の視界にもかからない。
-- 遠ければ視界を確かめない
local function popSafe(position: Vector3, watchers: { KotaiHaibun.Member }): boolean
	local far = farFromAll(position, watchers)
	return far or GeninKotai.canPop(seenByAnyone(position), far)
end

local function nearestDistance(position: Vector3, points: { KotaiHaibun.Member }): number
	local best = math.huge
	for _, point in points do
		local dx, dz = point.x - position.X, point.z - position.Z
		best = math.min(best, math.sqrt(dx * dx + dz * dz))
	end
	return best
end

-- 個体を部隊へ戻す（出ている兵を出ていない兵に移す）。交戦中の部隊なら、個体が受けていたダメージの割合を交戦の計算の端数に
-- 足して引き継ぐ（#89。戻すことで個体戦などのダメージを消さない）。部隊 ID を別の軍の部隊が使い直していたら（守備の
-- Shubi<拠点>）、前の軍の個体のダメージは新しい部隊へ足さない（#82）。戻した理由 riyu を数える（窓口の確認用）。戻したら true
local function returnKotai(model: Model, riyu: ModoshiRiyu): boolean
	local butaiId = EnemyService.butaiOf(model)
	local hidan = EnemyService.hidanOf(model)
	local butai = if butaiId then ButaiService.get(butaiId) else nil
	local tsukaiNaoshi = butai ~= nil and butai.gun ~= kotaiGun[butaiId :: string]
	if not EnemyService.remove(model) then
		return false
	end
	if butaiId and hidan > 0 then
		if tsukaiNaoshi then
			hikitsugiNashi += 1
		else
			ButaiService.addKosenFraction(butaiId, hidan)
		end
	end
	modoshiBy[riyu] += 1
	if butaiId and ButaiService.zoenOf(butaiId) ~= nil then
		zoenModoshiBy[riyu] += 1
	end
	return true
end

-- 制圧された拠点 kyotenId で敗走した部隊の個体を、中心から外へ吹き飛ばして消す（EnemyService.chirasu）
local function haisoTobasu(kyotenId: string)
	local center, range = KyotenService.positionOf(kyotenId), KyotenService.rangeOf(kyotenId)
	if not center or not range or StageService.getPhase() ~= "Battle" then
		return
	end
	local todoku = math.max(range.sizeX, range.sizeZ)
	for id, list in kotai do
		local butai = ButaiService.get(id)
		if butai and butai.gun == kotaiGun[id] then
			continue
		end
		for _, model in table.clone(list) do
			local position = EnemyService.positionOf(model)
			if
				position
				and Vector3.new(position.X - center.X, 0, position.Z - center.Z).Magnitude <= todoku
				and EnemyService.chirasu(model, Vector3.new(center.X, position.Y, center.Z))
			then
				modoshiBy.Kieta += 1
			end
		end
	end
end

-- 部隊の個体を count 体まで部隊へ戻す。戦場を見ているメンバー（watchers）から遠い個体から戻す。
-- force なら視界によらず戻す（兵数が個体の数より少なくなったとき、部隊がいなくなったとき）。riyu は戻した理由（数えるだけ）。
-- 戻した数と、視界にかかって残した数を返す
local function dematerialize(
	butaiId: string,
	count: number,
	watchers: { KotaiHaibun.Member },
	force: boolean,
	riyu: ModoshiRiyu
): (number, number)
	local list = kotai[butaiId]
	if not list or count <= 0 then
		return 0, 0
	end
	local order = {}
	for _, model in list do
		local position = EnemyService.positionOf(model)
		if position then
			table.insert(order, { model = model, position = position, distance = nearestDistance(position, watchers) })
		end
	end
	table.sort(order, function(a, b)
		return a.distance > b.distance
	end)
	local removed, kept = 0, 0
	for _, entry in order do
		if removed >= count then
			break
		end
		if force or popSafe(entry.position, watchers) then
			if returnKotai(entry.model, riyu) then
				removed += 1
				returnedThisTick += 1
			end
		else
			kept += 1
		end
	end
	prune(butaiId)
	return removed, kept
end

-- 軍 gun の部隊の位置 center の個体を出す位置 (x, z) を確かめる。
-- 道の障壁を置いている間は、通れる範囲の中へ寄せる。その軍を止める落石の岩の並びの中なら、部隊の位置の側の岩の外へ寄せる。
-- 部隊の位置から見てその岩の並びの向こうか、岩の外へ寄せた先がほかの体に重なるか、区画の外か、地面が無ければ nil。
-- 返す位置の高さは、視界にかかるかを確かめる高さ（地面から体の中ほど）
local function checkSpot(
	center: { x: number, z: number },
	gun: Gun.Gun,
	bounds: BasePart,
	spotX: number,
	spotZ: number
): Vector3?
	local x, z = spotX, spotZ
	if MichiShohekiService.isActive() then
		x, z = MichiShohekiService.clamp(x, z)
	end
	local yx, yz = RakusekiService.sotoOf(gun, x, z, center.x, center.z, "Genin")
	local yoseta = yx ~= x or yz ~= z
	x, z = yx, yz
	-- 部隊の位置から見て岩の向こうなら選ばない（岩に止められて部隊へ戻れず、部隊から切り離される）
	if RakusekiService.yokogiru(gun, center.x, center.z, x, z) then
		RakusekiService.noteMiokuri("Mukou", gun, center.x, center.z, x, z)
		return nil
	end
	-- 岩の外へ寄せた先がほかの体に重なるなら選ばない（寄せた先は並びの縁の外の線に集まるので、そこに体を重ねない。
	-- 重なった体の上から地面の高さを探すと、光線が体を外し直す上限を越えて地面が見つからないことがある）
	if yoseta and EnemyService.kasanaru(x, z) then
		RakusekiService.noteMiokuri("Kasanari", gun, center.x, center.z, x, z)
		return nil
	end
	-- 渡れない川（#658）の中には出さない（岸に上がれない）
	if Kawa.naka(KukakuService.kawaOf(StageService.getStage()), x, z) then
		return nil
	end
	local groundY = if insideBounds(bounds, Vector3.new(x, 0, z)) then Ground.heightAt(x, z) else nil
	return if groundY then Vector3.new(x, groundY + BODY_CENTER_HEIGHT, z) else nil
end

-- 個体を出す位置を選び直す回数の上限と、重ならないか確かめる下忍でない体の種類（#196）
local DASU_KOHO = 4
local DASU_YOKERU: { Kasanari.Shurui } = { "Jonin", "Goei", "Player" }

-- 軍 gun の部隊の位置 center から距離 inner〜outer の輪の中（inner が 0 なら円の中）から、個体を出す位置を1か所選ぶ（checkSpot）。
-- ougi を渡せば、その角度の範囲の中だけから選ぶ（兵站の側。#181 の HeitanHoju）
local function pickSpot(
	center: { x: number, z: number },
	gun: Gun.Gun,
	bounds: BasePart,
	inner: number,
	outer: number,
	ougi: HeitanHoju.Ougi?
): Vector3?
	-- 出ている体（両軍の下忍・上忍と首領・付いてくる人物・プレイヤー）に重ならない位置を、数か所まで選び直す（#196。
	-- 前は 1 か所だけ選んで、体の上に重ねて出すことがあった）。どこも重なるなら、最初に選べた位置に出す（出す数は減らさない）
	local saisho: Vector3? = nil
	for _ = 1, DASU_KOHO do
		local angle = if ougi
			then HeitanHoju.kakudoOf(ougi, math.random(), math.random())
			else math.random() * math.pi * 2
		local reach = GeninKotai.ringReach(math.random(), inner, outer)
		local spot =
			checkSpot(center, gun, bounds, center.x + math.cos(angle) * reach, center.z + math.sin(angle) * reach)
		if spot then
			saisho = saisho or spot
			if
				not EnemyService.kasanaru(spot.X, spot.Z)
				and not Kasanari.kasanaru(DASU_YOKERU, spot.X, spot.Z, Config.Kasanari.PlayerHankei)
			then
				return spot
			end
		end
	end
	return saisho
end

-- 橋が落ちた時（#666）に、出ている個体を部隊の今の位置の周りへ移す。zenbu の部隊は全部の個体を、ほかの部隊は、川（つないだ
-- 1 枚。KukakuService.kawaOf）の上にいるか、部隊との間を川が隔てる個体だけを移す。立てる位置が無いか、吹き飛んでいて移せない
-- 個体は、部隊へ戻す。移した数と戻した数を返す
function GeninKotaiService.kishiNaosu(zenbu: { [string]: boolean }): (number, number)
	local stageId = StageService.getStage()
	local kawa = KukakuService.kawaOf(stageId)
	local stage = Stages.get(stageId)
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	local utsushita, modoshita = 0, 0
	for id, list in kotai do
		local butai = ButaiService.get(id)
		if not butai or butai.gun ~= kotaiGun[id] then
			continue
		end
		for _, model in table.clone(list) do
			local position = EnemyService.positionOf(model)
			if
				not position
				or not (
					zenbu[id]
					or Kawa.naka(kawa, position.X, position.Z)
					or Kawa.kakaru(kawa, butai.position, { x = position.X, z = position.Z })
				)
			then
				continue
			end
			local spot = if bounds
				then pickSpot(butai.position, butai.gun, bounds, 0, Config.GeninKotai.Spread)
				else nil
			if spot and EnemyService.utsusu(model, spot.X, spot.Z) then
				utsushita += 1
			elseif returnKotai(model, "Mukou") then
				modoshita += 1
			end
		end
		prune(id)
	end
	return utsushita, modoshita
end

-- 戦場を見ているメンバー（watchers）全員から KaramachiMinDistance より離れているか（空待ちで視界の中に出すとき、目の前に出さない）
local function awayFromAll(position: Vector3, watchers: { KotaiHaibun.Member }): boolean
	local minDistance = Config.GeninKotai.KaramachiMinDistance
	for _, point in watchers do
		local dx, dz = point.x - position.X, point.z - position.Z
		if dx * dx + dz * dz < minDistance * minDistance then
			return false
		end
	end
	return true
end

-- WideSpread の円の中（ougi を渡せばその角度の範囲の中）の数か所から、視界の中に煙玉で出す位置を選ぶ。戦場を見ているメンバー全員から
-- KaramachiMinDistance より離れた位置のうち、メンバーに一番近い位置（目の前は避け、早く攻めて来られる位置）。無ければ nil
local function kemuriSpot(
	center: { x: number, z: number },
	gun: Gun.Gun,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart,
	ougi: HeitanHoju.Ougi?
): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _ = 1, KARAMACHI_CANDIDATES do
		local spot = pickSpot(center, gun, bounds, 0, Config.GeninKotai.WideSpread, ougi)
		if spot and awayFromAll(spot, watchers) then
			local distance = nearestDistance(spot, watchers)
			if distance < bestDistance then
				best, bestDistance = spot, distance
			end
		end
	end
	return best
end

-- 軍 gun の部隊の位置 center の周りから、個体を出す位置を1か所探す（pickSpot）。部隊の周り（Spread の円）、次に
-- Spread〜WideSpread の輪（空待ちの対策を使うときだけ）から、出し入れしてよい位置（popSafe）を選ぶ。karamachi（空待ちの
-- Karamachi か増援の Zoen）なら、どちらも視界の中のとき、WideSpread の円の中の数か所から、戦場を見ているメンバー全員から
-- KaramachiMinDistance より離れた位置のうち、メンバーに一番近い位置を選ぶ（視界の中に出す。目の前は避け、早く攻めて来られる
-- 位置にする）。
-- 見つからなければ nil。視界にかかって見送った位置の数を添える
local function findSpot(
	center: { x: number, z: number },
	gun: Gun.Gun,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart,
	karamachi: SpotKind?
): (Vector3?, SpotKind?, number)
	local seen = 0
	local near = pickSpot(center, gun, bounds, 0, Config.GeninKotai.Spread)
	if near then
		if popSafe(near, watchers) then
			return near, "Near", seen
		end
		seen += 1
	end
	if not karamachiEnabled then
		return nil, nil, seen
	end
	local wide = pickSpot(center, gun, bounds, Config.GeninKotai.Spread, Config.GeninKotai.WideSpread)
	if wide then
		if popSafe(wide, watchers) then
			return wide, "Wide", seen
		end
		seen += 1
	end
	if karamachi then
		local best = kemuriSpot(center, gun, watchers, bounds)
		if best then
			return best, karamachi, seen
		end
	end
	return nil, nil, seen
end

-- 拠点の守備の個体を出す場所の集まり（#482 #631。ShubiChuo）。kyoten は拠点 ID、basho は出す場所（最初が中央）、center は拠点の
-- 中央（目印の中心）
type Chuo = { kyoten: string, basho: { Basho }, center: Vector3 }

-- 兵站の側から出す個体の、候補を試す順と候補（#181。HeitanHoju.junOf）。ougi は兵站の側の扇、yoko はその外側、michi は道の上の候補
type Hoko = {
	jun: { HeitanHoju.Dan },
	ougi: HeitanHoju.Ougi?,
	yoko: HeitanHoju.Ougi?,
	michi: { HeitanHoju.MichiKoho },
}

-- 兵站の側から出す個体の位置を1か所探す（順は hoko.jun）。どの候補も出し入れしてよい位置（popSafe）で、メンバー全員から
-- KaramachiMinDistance（代わりの全周は KawariMinKyori）より離れた位置だけ。煙玉（Kemuri）は今までどおり視界の中に出す（kemuri は
-- 煙玉の理由）。位置・種類・視界にかかって見送った位置の数・選んだ候補・道の上の候補の道のりを返す。見つからなければ位置は nil
local function hojuSpot(
	center: { x: number, z: number },
	gun: Gun.Gun,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart,
	hoko: Hoko,
	kemuri: SpotKind?
): (Vector3?, SpotKind?, number, HeitanHoju.Koho?, number?)
	local seen = 0
	local function erabu(spot: Vector3?, minKyori: number): boolean
		if not spot then
			return false
		end
		if popSafe(spot, watchers) and nearestDistance(spot, watchers) >= minKyori then
			return true
		end
		seen += 1
		return false
	end
	local spread, wide = Config.GeninKotai.Spread, Config.GeninKotai.WideSpread
	local minKyori = Config.GeninKotai.KaramachiMinDistance
	for _, dan in hoko.jun do
		if dan == "OugiNear" then
			local spot = pickSpot(center, gun, bounds, 0, spread, hoko.ougi)
			if erabu(spot, minKyori) then
				return spot, "Near", seen, "Ougi", nil
			end
		elseif dan == "OugiWide" then
			local spot = pickSpot(center, gun, bounds, spread, wide, hoko.ougi)
			if erabu(spot, minKyori) then
				return spot, "Wide", seen, "Ougi", nil
			end
		elseif dan == "Yoko" then
			local spot = pickSpot(center, gun, bounds, spread, wide, hoko.yoko)
			if erabu(spot, minKyori) then
				return spot, "Wide", seen, "Yoko", nil
			end
		elseif dan == "Michi" then
			for _, koho in hoko.michi do
				local angle = math.random() * math.pi * 2
				local reach = GeninKotai.ringReach(math.random(), 0, heitanParams.MichiHaba)
				local x, z = koho.x + math.cos(angle) * reach, koho.z + math.sin(angle) * reach
				local spot = checkSpot(center, gun, bounds, x, z)
				if erabu(spot, minKyori) then
					return spot, "Michi", seen, "Michi", koho.michinori
				end
			end
		elseif dan == "Kemuri" then
			local spot = kemuriSpot(center, gun, watchers, bounds, hoko.ougi)
			if spot and kemuri then
				return spot, kemuri, seen, "Kemuri", nil
			end
		else
			local spot = pickSpot(center, gun, bounds, 0, wide)
			if erabu(spot, heitanParams.KawariMinKyori) then
				return spot, "Kawari", seen, "Kawari", nil
			end
		end
	end
	return nil, nil, seen, nil, nil
end

-- 部隊の個体の出どころの分類（HeitanHoju.bunruiOf）と、部隊の将（率いる上忍か、増援の部隊の合流する上忍）。最後の判断の距離で見る
local function bunruiOfButai(butaiId: string, gun: Gun.Gun): (HeitanHoju.Bunrui, string?)
	local butai = ButaiService.get(butaiId)
	local zoen = ButaiService.zoenOf(butaiId)
	local jonin = if butai then butai.jonin else nil
	local last = lastPlan
	local bunrui = HeitanHoju.bunruiOf({
		gun = gun,
		jonin = jonin,
		zoen = zoen,
		shubi = ButaiService.shubiKyotenOf(butaiId) ~= nil,
		kyori = if last then last.plan.distances[butaiId] else nil,
	}, heitanParams)
	return bunrui, zoen or jonin
end

-- 上忍 joninId の兵站の道（増援を出すのと同じ、将から本陣へ戻る道筋。HoshinService.zoenMichiOf）。孤立などで無ければ nil
local function shoMichiOf(joninId: string): HeitanHoju.Michi?
	local now = os.clock()
	local cached = heitanMichi[joninId]
	if cached and now - cached.at < heitanParams.MichiKankaku then
		return cached.michi
	end
	local jonin = JoninService.get(joninId)
	local michi = if jonin then HoshinService.zoenMichiOf(joninId, jonin.butai, Config.Zoen.Kyori) else nil
	heitanMichi[joninId] = { at = now, michi = michi }
	return michi
end

-- 部隊の個体を兵站の側から出すなら、候補（Hoko）。今までの全周のままなら nil（切り替えが切れている・SetKaramachi で輪を切っている・
-- 空待ちの煙玉を使う部隊・分類が対象でない）。道の上の候補は、メンバー全員から PopDistance より遠い点だけ
local function hokoOf(
	butaiId: string,
	bunrui: HeitanHoju.Bunrui,
	sho: string?,
	watchers: { KotaiHaibun.Member },
	karamachi: SpotKind?
): Hoko?
	if not heitanParams.Enabled or not karamachiEnabled or karamachi == "Karamachi" then
		return nil
	end
	local muki: number? = nil
	local michi: { HeitanHoju.MichiKoho } = {}
	if bunrui == "Sho" and sho then
		local shoMichi = shoMichiOf(sho)
		if shoMichi then
			muki = HeitanHoju.mukiOf(shoMichi.points, heitanParams)
			for _, koho in HeitanHoju.michiKoho(shoMichi.points, heitanParams) do
				if #michi >= heitanParams.MichiTameshi then
					break
				end
				if farFromAll(Vector3.new(koho.x, 0, koho.z), watchers) then
					table.insert(michi, koho)
				end
			end
		end
	elseif bunrui == "Zoen" then
		local butai = ButaiService.get(butaiId)
		local jonin = if sho then JoninService.get(sho) else nil
		if butai then
			muki = HeitanHoju.ushiroOf(butai.position, Butai.routeOf(butai)[1], if jonin then jonin.position else nil)
		end
	end
	local jun = HeitanHoju.junOf(bunrui, muki)
	if not jun then
		return nil
	end
	local ougiKakudo = heitanParams.OugiKakudo
	return {
		jun = jun,
		ougi = if muki then HeitanHoju.ougiOf(muki, 0, ougiKakudo) else nil,
		yoko = if muki then HeitanHoju.ougiOf(muki, ougiKakudo, heitanParams.YokoKakudo) else nil,
		michi = michi,
	}
end

-- 位置 spot の、一番近いメンバーのカメラの向きとの差（0 が画面の中央、180 が真後ろ。度。HeitanHoju.saOf）。メンバーがいなければ nil
local function kameraSaOf(spot: Vector3): number?
	local nearest: Player? = nil
	local best = math.huge
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local dx, dz = root.Position.X - spot.X, root.Position.Z - spot.Z
			if dx * dx + dz * dz < best then
				nearest, best = member, dx * dx + dz * dz
			end
		end
	end
	local view = if nearest then CameraViewService.viewOf(nearest) else nil
	if not view then
		return nil
	end
	local look = view.look
	local camera = view.position
	return HeitanHoju.saOf(math.atan2(spot.Z - camera.z, spot.X - camera.x), math.atan2(look.z, look.x))
end

-- 出した個体を記録する（窓口の DumpHojuShutsugen。#181）。味方軍は数えるだけで、位置の計算をしない。将の分類の個体は、将から見た
-- 方位と、将の兵站の側の向きとの差を添える（切り替えを切っているときも同じ物差しで比べられる）
local function kirokuShutsugen(
	model: Model,
	butaiId: string,
	bunrui: HeitanHoju.Bunrui,
	sho: string?,
	kind: SpotKind,
	koho: HeitanHoju.Koho,
	michinori: number?,
	spot: Vector3,
	center: { x: number, z: number },
	watchers: { KotaiHaibun.Member },
	chuo: Chuo?,
	ban: number?
)
	local dx, dz = spot.X - center.x, spot.Z - center.z
	local item: HeitanHoju.Item = {
		byo = round(os.clock() - heitanStartedAt),
		butai = butaiId,
		sho = sho,
		bunrui = bunrui,
		kind = kind,
		koho = koho,
		michinori = michinori,
		kyori = round(math.sqrt(dx * dx + dz * dz)),
		mie = false,
	}
	if chuo then
		item.kyoten = chuo.kyoten
		item.basho = ban
		item.chuoKyori = round(ShubiChuo.kyoriOf({ x = chuo.center.X, z = chuo.center.Z }, { x = spot.X, z = spot.Z }))
	end
	if bunrui ~= "Mikata" then
		item.playerKyori = if #watchers > 0 then round(nearestDistance(spot, watchers)) else nil
		local kamera = kameraSaOf(spot)
		item.kamera = if kamera then math.round(kamera) else nil
		item.mie = seenByAnyone(spot)
		item.karada = { model = model, use = EnemyService.useOf(model) }
		local jonin = if sho then JoninService.get(sho) else nil
		if jonin and sho then
			local at = { x = spot.X, z = spot.Z }
			item.hoi = math.round(HeitanHoju.hoiOf(jonin.position, at))
			local michi = shoMichiOf(sho)
			local muki = if michi then HeitanHoju.mukiOf(michi.points, heitanParams) else nil
			if michi then
				item.michi = michi.kyoten
			end
			if muki then
				local sa = HeitanHoju.saOf(math.atan2(at.z - jonin.position.z, at.x - jonin.position.x), muki)
				item.sa = math.round(sa)
				item.gawa = HeitanHoju.gawaOf(sa, heitanParams)
			end
		end
	end
	HeitanHoju.tsuika(heitanKiroku, item, heitanParams)
end

-- 出した個体 model を、部隊の個体の表と、出した位置の種類ごとの数（全体と部隊ごと）に足す
local function torokuKotai(butaiId: string, gun: Gun.Gun, model: Model, kind: SpotKind)
	local list = kotai[butaiId]
	if not list then
		list = {}
		kotai[butaiId] = list
		kotaiGun[butaiId] = gun
	end
	table.insert(list, model)
	spawnedBy[kind] += 1
	local byButai = spawnedByButai[butaiId]
	if not byButai or byButai.gun ~= gun then
		byButai = { gun = gun, kinds = {} }
		spawnedByButai[butaiId] = byButai
	end
	byButai.kinds[kind] = (byButai.kinds[kind] or 0) + 1
end

-- 部隊 id の個体を、部隊の周りと輪に視界の外の位置が無いときに、視界の中にも煙玉で出してよい理由（GeninKotai.kemuriOf。空待ちが
-- 続いた拠点の部隊は Karamachi、将へ走る増援の部隊は Zoen）。だめなら nil
local function kemuriOf(id: string): SpotKind?
	return GeninKotai.kemuriOf(karamachiButai[id] == true, ButaiService.zoenOf(id) ~= nil)
end

-- 軍 gun の部隊の位置 center の周りに、個体を出せる位置があるか（materialize と同じ選び方で数か所を試すだけで、出さない）。
-- karamachi（煙玉の理由。GeninKotai.kemuriOf）を渡せば、出すときと同じく視界の中の煙玉の位置も数える（#181 の PM判断 2026-10-23
-- 17:45。増援の部隊は周りがすべて視界の中でも煙玉で出せる）。味方軍の部隊が、個体を出すために敵軍の個体に枠の返却を求めるかを
-- 決めるのに使う
local function canMaterialize(
	center: { x: number, z: number },
	gun: Gun.Gun,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart,
	karamachi: SpotKind?
): boolean
	for _ = 1, SPAWNABLE_TRIES do
		if findSpot(center, gun, watchers, bounds, karamachi) then
			return true
		end
	end
	return false
end

-- 並び方の中心にする相手（上忍か首領）の今の位置。いない・まだ戦場に着いていない・倒れている間は nil（その間は席を使わない）
local function narabiChushinOf(narabi: KotaiNarabi.Narabi): { x: number, z: number }?
	local jonin = JoninService.get(narabi.jonin)
	if not jonin or jonin.health <= 0 or JoninService.isTochakuMachi(jonin.id) then
		return nil
	end
	return { x = jonin.position.x, z = jonin.position.z }
end

-- 並び方のある部隊（ButaiService.narabiOf。#356。決まりは ReplicatedStorage.Shared.KotaiNarabi）の個体を、空いている席へ count 体まで
-- 出す。席の場所は、ほかの個体と同じく checkSpot で確かめる（道の障壁・落石の岩・区画・地面）。視界の中の席は、空待ち・増援の
-- 個体と同じく、戦場を見ているメンバー全員から KaramachiMinDistance より離れていれば煙玉を添えて出す（囲みは見えている所に
-- 出来る。目の前の席は見送って次の判断でまた試す）。出した個体の戻る位置は席にする。出した数と、見送った席の数を返す
local function narabiDasu(
	butaiId: string,
	gun: Gun.Gun,
	narabi: KotaiNarabi.Narabi,
	center: { x: number, z: number },
	count: number,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart,
	color: Color3?,
	clan: Stages.ClanId?,
	heiKarada: string?,
	bunrui: HeitanHoju.Bunrui,
	sho: string?
): (number, number)
	local chushin = narabiChushinOf(narabi)
	if not chushin then
		return 0, 0
	end
	local seki = narabiSeki[butaiId]
	if not seki then
		seki = {}
		narabiSeki[butaiId] = seki
	end
	-- 席の個体がいなくなっていたら（倒れた・部隊へ戻した）席を空ける
	local ima = kotai[butaiId] or {}
	local umatta: { [number]: boolean } = {}
	for index, model in seki do
		if table.find(ima, model) then
			umatta[index] = true
		else
			seki[index] = nil
		end
	end
	local hx, hz = RakusekiService.modoriOf(gun, center.x, center.z)
	local spawned, seen = 0, 0
	for _, index in KotaiNarabi.akiOf(narabi, umatta) do
		if spawned >= count then
			break
		end
		local ten = KotaiNarabi.tenOf(narabi, chushin, index)
		local spot = if ten then checkSpot(center, gun, bounds, ten.x, ten.z) else nil
		if not spot then
			continue
		end
		local mieru = not popSafe(spot, watchers)
		if mieru and not awayFromAll(spot, watchers) then
			seen += 1
			continue
		end
		local model = EnemyService.spawnKotai(butaiId, gun, spot.X, spot.Z, color, clan, heiKarada)
		if model then
			seki[index] = model
			EnemyService.setKotaiZure(model, Vector3.new(spot.X - hx, 0, spot.Z - hz))
			torokuKotai(butaiId, gun, model, "Narabi")
			spawned += 1
			if mieru then
				Vfx.smoke(spot)
			end
			kirokuShutsugen(model, butaiId, bunrui, sho, "Narabi", "Zenshu", nil, spot, center, watchers)
			kotaiSpawnedEvent:Fire(model, butaiId, gun, "Narabi")
		end
	end
	return spawned, seen
end

-- 並び方の席を見直す（#356。出し入れの判断のたび）。欄が外れた・部隊がいなくなった・中心にする相手がいない部隊は、席の個体の
-- 戻る位置を今までどおり（部隊の周りの円の中）へ戻して、席を忘れる。欄のある部隊は、席の個体の戻る位置を今の中心に合わせる
-- （中心にする相手が動けば席も動く）。欄を付けたことの無い部隊には何もしない
local function narabiMinaosu()
	for butaiId, seki in narabiSeki do
		local butai = ButaiService.get(butaiId)
		local narabi = if butai then ButaiService.narabiOf(butaiId) else nil
		local chushin = if narabi then narabiChushinOf(narabi) else nil
		if not butai or not narabi or not chushin then
			for _, model in seki do
				EnemyService.setKotaiZure(model, nil)
			end
			narabiSeki[butaiId] = nil
			continue
		end
		local hx, hz = RakusekiService.modoriOf(butai.gun, butai.position.x, butai.position.z)
		local ima = kotai[butaiId] or {}
		for index, model in seki do
			local ten = KotaiNarabi.tenOf(narabi, chushin, index)
			if ten and table.find(ima, model) then
				EnemyService.setKotaiZure(model, Vector3.new(ten.x - hx, 0, ten.z - hz))
			else
				seki[index] = nil
			end
		end
	end
end

-- (x, z) の真上から当てた地面の高さ（個体を置くのと同じ当て方。Ground.placeCharacter）が、拠点の目印の下の面 kijun から
-- ShubiChuo 節の TakasaSa の内で、その上に体の箱が空いていれば、その高さ（#482。ShubiChuo.arukeruKa）。歩けなければ nil
local function chuoChimenOf(x: number, z: number, kijun: number, excluded: { Instance }): number?
	local result = Ground.raycast(Vector3.new(x, 1000, z), Vector3.new(0, -2000, 0), excluded)
	local chimen = if result then result.Position.Y else nil
	if not chimen or not ShubiChuo.takasaKa(chimen, kijun) then
		return nil
	end
	local params = Config.ShubiChuo
	local hako = Vector3.new(params.KaradaHaba, params.KaradaTakasa, params.KaradaHaba)
	local aiteru = Ground.isClear(CFrame.new(x, chimen + 0.5 + params.KaradaTakasa / 2, z), hako)
	return if ShubiChuo.arukeruKa(chimen, kijun, aiteru) then chimen else nil
end

-- 拠点 kyotenId の個体を出す場所（#482 #631）。中央と、四隅（ShubiChuo.sumiOf）のそれぞれに一番近い歩ける点（ShubiChuo.kohoOf の
-- 順に、区画と拠点の範囲の中で chuoChimenOf を確かめる）。拠点ごとに 1 回だけ探して覚える（マップの建物は動かない）。
-- 中央の歩ける点が無ければ nil（今までの決まりで出す）。歩ける点が無い隅と、ほかの場所に重なる隅は入れない
local function chuoTenOf(kyotenId: string, bounds: BasePart): { Basho }?
	local cached = chuoTen[kyotenId]
	if cached ~= nil then
		return cached or nil
	end
	local center = KyotenService.positionOf(kyotenId)
	local kijun = KyotenService.bottomOf(kyotenId)
	local range = KyotenService.rangeOf(kyotenId)
	local found: { Basho } = {}
	if center and kijun and range then
		local excluded = Ground.excludedOf()
		local function sagasu(ban: number, moto: ShubiChuo.Point, params: ShubiChuo.Params?)
			local chimenOf: { [ShubiChuo.Point]: number } = {}
			local ten = ShubiChuo.saishoOf(ShubiChuo.kohoOf(moto, params), function(point)
				if
					not insideBounds(bounds, Vector3.new(point.x, 0, point.z))
					or not KyotenService.contains(kyotenId, point)
				then
					return false
				end
				for _, hoka in found do
					local hanare = ShubiChuo.kyoriOf({ x = hoka.ten.X, z = hoka.ten.Z }, point)
					if hanare < Config.ShubiChuo.KatamariHankei * 2 then
						return false
					end
				end
				local chimen = chuoChimenOf(point.x, point.z, kijun, excluded)
				if chimen then
					chimenOf[point] = chimen
				end
				return chimen ~= nil
			end)
			if ten then
				local y = chimenOf[ten] + BODY_CENTER_HEIGHT
				table.insert(found, { ban = ban, ten = Vector3.new(ten.x, y, ten.z) })
			end
		end
		local moto = { x = center.X, z = center.Z }
		sagasu(1, moto)
		if #found > 0 then
			local sumiParams = table.clone(Config.ShubiChuo)
			sumiParams.SagasuHankei = Config.ShubiChuo.SumiSagasu
			for index, sumi in ShubiChuo.sumiOf(moto, range.sizeX, range.sizeZ, range.yaw) do
				sagasu(1 + index, sumi, sumiParams)
			end
		end
	end
	chuoTen[kyotenId] = if #found > 0 then found else false
	if #found > 0 then
		log(`拠点 {kyotenId} の守備の補充を出す場所は、中央と隅の {#found} か所（#631）`)
		return found
	end
	log(
		`拠点 {kyotenId} の中央から {Config.ShubiChuo.SagasuHankei} の中に歩ける点が無いので、守備の補充は今までの決まりで出す（#482）`
	)
	return nil
end

-- 部隊 butaiId の個体を拠点の中央と四隅から出すなら、その拠点の出す場所（#482 #631 #644。ShubiChuo.taishoKa。拠点の守備の部隊が自分の
-- 拠点の範囲の中にいて、拠点が同じ軍の間。両軍とも）。対象でないか、歩ける点が無ければ nil
local function chuoOf(butaiId: string, gun: Gun.Gun, bounds: BasePart): Chuo?
	local kyotenId = ButaiService.shubiKyotenOf(butaiId)
	if not kyotenId then
		return nil
	end
	local butai = ButaiService.get(butaiId)
	local kyoten = KyotenService.get(kyotenId)
	if
		not ShubiChuo.taishoKa({
			enabled = Config.ShubiChuo.Enabled,
			shubi = butai ~= nil and butai.jonin == nil and ButaiService.zoenOf(butaiId) == nil,
			onajiGun = kyoten ~= nil and kyoten.gun == gun,
			naka = butai ~= nil and KyotenService.contains(kyotenId, butai.position),
		})
	then
		return nil
	end
	local center = KyotenService.positionOf(kyotenId)
	local basho = chuoTenOf(kyotenId, bounds)
	if not center or not basho then
		return nil
	end
	return { kyoten = kyotenId, basho = basho, center = center }
end

-- 拠点 chuo の場所の歩ける点 moto から hankei の中に、個体を出す位置を1か所選ぶ（#482）。区画・道の障壁・岩は checkSpot で、拠点の
-- 範囲の中か（#631）は contains で、歩けるかは chuoChimenOf で確かめ、出ている体に重ならない位置を数か所まで選び直す（pickSpot と
-- 同じ）。同じ判断で選んだ位置 yoyaku（まだ体が無い）の近くは選ばない（ShubiChuo.hanareteKa）。
-- どこもだめなら歩ける点そのもの（そこも yoyaku の近くなら nil。この判断では見送る）
local function chuoSpotOf(
	chuo: Chuo,
	moto: Vector3,
	hankei: number,
	center: { x: number, z: number },
	gun: Gun.Gun,
	bounds: BasePart,
	excluded: { Instance },
	yoyaku: { ShubiChuo.Point }
): Vector3?
	local kijun = KyotenService.bottomOf(chuo.kyoten) or (moto.Y - BODY_CENTER_HEIGHT)
	local saisho: Vector3? = nil
	for _ = 1, DASU_KOHO * 2 do
		local angle = math.random() * math.pi * 2
		local reach = GeninKotai.ringReach(math.random(), 0, hankei)
		local x, z = moto.X + math.cos(angle) * reach, moto.Z + math.sin(angle) * reach
		local spot = checkSpot(center, gun, bounds, x, z)
		if
			spot
			and KyotenService.contains(chuo.kyoten, { x = spot.X, z = spot.Z })
			and ShubiChuo.hanareteKa({ x = spot.X, z = spot.Z }, yoyaku)
			and chuoChimenOf(spot.X, spot.Z, kijun, excluded)
		then
			saisho = saisho or spot
			if
				not EnemyService.kasanaru(spot.X, spot.Z)
				and not Kasanari.kasanaru(DASU_YOKERU, spot.X, spot.Z, Config.Kasanari.PlayerHankei)
			then
				return spot
			end
		end
	end
	if saisho then
		return saisho
	end
	local ten = checkSpot(center, gun, bounds, moto.X, moto.Z)
	return if ten and ShubiChuo.hanareteKa({ x = ten.X, z = ten.Z }, yoyaku) then ten else nil
end

-- 拠点 chuo の、次のかたまりを出す場所（#631）。散らさなければ中央。散らすなら、出撃メンバーから離れた場所のうち、この判断で
-- まだ使っていない場所（tsukatta。無ければ使った場所も）を袋から引く
local function chuoBashoOf(chuo: Chuo, watchers: { KotaiHaibun.Member }, tsukatta: { [number]: boolean }): Basho
	local basho = chuo.basho
	if not chirasu.yuko or #basho == 1 then
		return basho[1]
	end
	local points: { ShubiChuo.Point } = {}
	for index, item in basho do
		points[index] = { x = item.ten.X, z = item.ten.Z }
	end
	local tsukaeru = ShubiChuo.tsukaeruOf(points, watchers)
	local mada: { number } = {}
	for _, index in tsukaeru do
		if not tsukatta[index] then
			table.insert(mada, index)
		end
	end
	local fukuro = chirasu.fukuro[chuo.kyoten]
	if not fukuro then
		fukuro = { nokori = {}, mae = nil }
		chirasu.fukuro[chuo.kyoten] = fukuro
	end
	local index = ShubiChuo.hiku(fukuro, if #mada > 0 then mada else tsukaeru, #basho, math.random()) or 1
	tsukatta[index] = true
	return basho[index]
end

-- 拠点の守備の部隊 butaiId の個体を、拠点 chuo の中央と四隅から count 体まで、2〜3 体のかたまりで出す（#482 #631。決まりは
-- ShubiChuo の冒頭）。かたまりの全部が誰にも見られない位置ならすぐ出す。1 つでも見えるなら、将の登場と同じ煙（Tojo 節）を先に出して
-- かたまりごと予約し、Okure 秒の後の判断で予約した位置に出す（その判断を Okure 秒の後に早める）。予約が待っている間は、ほかの
-- かたまりも出さない。出した数を返す
local function chuoDasu(
	butaiId: string,
	gun: Gun.Gun,
	chuo: Chuo,
	center: { x: number, z: number },
	count: number,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart,
	color: Color3?,
	clan: Stages.ClanId?,
	heiKarada: string?,
	bunrui: HeitanHoju.Bunrui,
	sho: string?
): number
	if count <= 0 then
		return 0
	end
	local spawned = 0
	local function dasu(ichi: Ichi, kemuri: boolean)
		local spot = ichi.spot
		local model = EnemyService.spawnKotai(butaiId, gun, spot.X, spot.Z, color, clan, heiKarada)
		if not model then
			return
		end
		torokuKotai(butaiId, gun, model, "Chuo")
		spawned += 1
		-- 体を見せる瞬間にも同じ煙を重ねる（Tojo 節の Kasane。先の煙は Okure 秒で透けている）
		if kemuri and Config.Tojo.Kasane then
			Vfx.smoke(spot)
		end
		kirokuShutsugen(model, butaiId, bunrui, sho, "Chuo", "Chuo", nil, spot, center, watchers, chuo, ichi.ban)
		kotaiSpawnedEvent:Fire(model, butaiId, gun, "Chuo")
	end
	local now = os.clock()
	local yoyaku = chuoYoyaku[butaiId]
	local susumi = ShubiChuo.susumiOf(if yoyaku then yoyaku.at else nil, now, Config.Tojo.Okure)
	if susumi == "Matsu" then
		return 0
	end
	chuoYoyaku[butaiId] = nil
	if susumi == "Dasu" and yoyaku then
		for _, ichi in yoyaku.spots do
			if spawned >= count then
				break
			end
			dasu(ichi, true)
		end
	end
	local nokori = count - spawned
	if nokori <= 0 then
		return spawned
	end
	-- 1 体だけの不足は、場に残っていれば次の 1 体が欠けるまで待つ（五月雨に出さない）。味方軍は待たない: 足りない間は同じまとまりの
	-- 敵軍に枠の返却を求め続け、敵軍の補充が止まる（updateRequests）
	if chirasu.yuko and gun == "Tekigun" and ShubiChuo.matsuKa(nokori, prune(butaiId)) then
		chirasu.machi += 1
		return spawned
	end
	local hankei = if chirasu.yuko then Config.ShubiChuo.KatamariHankei else Config.ShubiChuo.Hankei
	local excluded = Ground.excludedOf()
	local mieru: { Ichi } = {}
	local yoyakuTen: { ShubiChuo.Point } = {}
	local tsukatta: { [number]: boolean } = {}
	for _, kazu in if chirasu.yuko then ShubiChuo.wakeru(nokori) else table.create(nokori, 1) do
		local basho = chuoBashoOf(chuo, watchers, tsukatta)
		local kumi: { Ichi } = {}
		local mie = false
		for _ = 1, kazu do
			local spot = chuoSpotOf(chuo, basho.ten, hankei, center, gun, bounds, excluded, yoyakuTen)
			if not spot then
				break
			end
			table.insert(kumi, { spot = spot, ban = basho.ban })
			table.insert(yoyakuTen, { x = spot.X, z = spot.Z })
			mie = mie or not popSafe(spot, watchers)
		end
		for _, ichi in kumi do
			if mie then
				table.insert(mieru, ichi)
			else
				dasu(ichi, false)
			end
		end
	end
	if #mieru > 0 then
		local sage = Vector3.new(0, Config.Tojo.Takasa - BODY_CENTER_HEIGHT, 0)
		for _, ichi in mieru do
			Vfx.smoke(ichi.spot + sage)
		end
		chuoYoyaku[butaiId] = { at = now, spots = mieru }
		task.delay(Config.Tojo.Okure, function()
			hayameru = true
		end)
	end
	return spawned
end

-- 軍 gun の部隊の位置の周りに個体を count 体まで出す。karamachi（空待ちが続いた拠点の部隊の Karamachi か、増援の部隊の Zoen）
-- なら、視界の中にも出す（煙玉の見た目を添える）。color は体の色、clan は体のクラン（骨の体の型紙を選ぶ。#142）、heiKarada は
-- 部隊の兵の体の型紙（#383 #384。組めていればクランの型紙の代わりに使う）。
-- 並び方のある部隊（#356）は、空いている席へ先に出し、残りを今までどおり出す。
-- 出した数と、視界にかかって見送った位置の数と、出した位置の種類ごとの数を返す
local function materialize(
	butaiId: string,
	gun: Gun.Gun,
	center: { x: number, z: number },
	count: number,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart,
	color: Color3?,
	clan: Stages.ClanId?,
	heiKarada: string?,
	karamachi: SpotKind?
): (number, number, { [SpotKind]: number })
	local spawned, seen = 0, 0
	local kinds: { [SpotKind]: number } = {}
	-- 敵将の戦闘の個体と増援の部隊の個体は、兵站の側から出す（#181）
	local bunrui, sho = bunruiOfButai(butaiId, gun)
	local hoko = hokoOf(butaiId, bunrui, sho, watchers, karamachi)
	local narabi = ButaiService.narabiOf(butaiId)
	if narabi then
		local dashita, mita =
			narabiDasu(butaiId, gun, narabi, center, count, watchers, bounds, color, clan, heiKarada, bunrui, sho)
		spawned += dashita
		seen += mita
		if dashita > 0 then
			kinds.Narabi = dashita
		end
	end
	-- 拠点の守備の部隊が拠点の範囲の中にいる間は、拠点の中央と四隅から出す（#482 #631）
	local chuo = chuoOf(butaiId, gun, bounds)
	if chuo then
		local dashita =
			chuoDasu(butaiId, gun, chuo, center, count - spawned, watchers, bounds, color, clan, heiKarada, bunrui, sho)
		spawned += dashita
		if dashita > 0 then
			kinds.Chuo = dashita
		end
		return spawned, seen, kinds
	end
	local misses = 0
	for _ = 1, count * TRIES_PER_KOTAI do
		if spawned >= count then
			break
		end
		-- 兵站の側の候補は1回に数か所を試すので、続けて見つからなければこの判断では見送る
		if hoko and misses >= TRIES_PER_KOTAI then
			break
		end
		local spot: Vector3?, kind: SpotKind?, seenHere: number
		local koho: HeitanHoju.Koho?, michinori: number? = nil, nil
		if hoko then
			spot, kind, seenHere, koho, michinori = hojuSpot(center, gun, watchers, bounds, hoko, karamachi)
		else
			spot, kind, seenHere = findSpot(center, gun, watchers, bounds, karamachi)
		end
		seen += seenHere
		misses = if spot then 0 else misses + 1
		if spot and kind then
			local model = EnemyService.spawnKotai(butaiId, gun, spot.X, spot.Z, color, clan, heiKarada)
			if model then
				torokuKotai(butaiId, gun, model, kind)
				spawned += 1
				kinds[kind] = (kinds[kind] or 0) + 1
				if kind == "Karamachi" or kind == "Zoen" then
					Vfx.smoke(spot)
				end
				kirokuShutsugen(model, butaiId, bunrui, sho, kind, koho or "Zenshu", michinori, spot, center, watchers)
				kotaiSpawnedEvent:Fire(model, butaiId, gun, kind)
			end
		end
	end
	if hoko then
		HeitanHoju.miokuru(heitanKiroku, bunrui, count - spawned)
	end
	-- 増援の部隊の個体は、走る間だけ増援の速さにそろえる（#181）
	if spawned > 0 then
		syncZoenSpeed(butaiId)
	end
	return spawned, seen, kinds
end

-- まとまりの印（メンバーの名前を名前の順につないだもの）。まとまりの番号は判断ごとに変わるので、記録はこの印で出す
local function groupKey(group: GeninKotai.WakuGroup): string
	return table.concat(group.members, "、")
end

-- 返却の求めと補充の停止を忘れる（出し入れを止めたとき、戦闘のフェーズが終わったとき）。
-- 求めていた数と、補充を止めていたまとまりは、変わったこととして記録に出す
local function forgetRequests(reason: string)
	if next(requests.counts) ~= nil then
		log(`{reason}ので、枠の返却の求めをすべて取り消した`)
	end
	for _, members in stoppedGroups do
		log(`まとまり（{table.concat(members, "、")}）の敵軍の補充を再開した（{reason}）`)
	end
	requests = { counts = {}, members = {} }
	stoppedGroups = {}
end

-- 味方軍の部隊ごとの返却の求めを、計画 plan と部隊の様子 states（present は今出ている数）で1回の判断ぶん進める
-- （規則は GeninKotai.updateRequests）。出せる位置は materialize と同じ選び方で確かめる。
-- 求めが変わったとき（増やした・減らした・取り下げた・外した・取り消した・積み直した）だけ記録を出す
local function updateRequests(
	states: { GeninKotai.ButaiState },
	plan: GeninKotai.WakuPlan,
	watchers: { KotaiHaibun.Member },
	bounds: BasePart
)
	local present: { [string]: number } = {}
	local centers: { [string]: { x: number, z: number } } = {}
	local guns: { [string]: Gun.Gun } = {}
	for _, state in states do
		present[state.id] = state.present
		centers[state.id] = { x = state.x, z = state.z }
		guns[state.id] = state.gun
	end
	local nextRequests, notes = GeninKotai.updateRequests(plan, present, requests, function(id: string): boolean
		-- 出すときと同じく、拠点の守備は中央と四隅（#644）、増援の部隊は視界の中の煙玉の位置も数える（#181。SetZoenWaku off なら
		-- 前の決まり）
		return chuoOf(id, guns[id], bounds) ~= nil
			or canMaterialize(centers[id], guns[id], watchers, bounds, if zoenWakuEnabled then kemuriOf(id) else nil)
	end, Config.GeninKotai.MikataReclaimStep)

	for id, note in notes do
		local index = plan.groupOf[id]
		local key = if index then groupKey(plan.groups[index]) else nil
		local before, after = note.before, note.after
		local movedFrom = note.movedFrom
		if movedFrom then
			log(
				`部隊 {id} がまとまり（{table.concat(movedFrom, "、")}）から（{key or "なし"}）へ移ったので、`
					.. `枠の返却の求め（{note.movedCount or 0} 体）を 0 から積み直す`
			)
		end
		if after and (before == nil or after > before) then
			log(
				`部隊 {id} の個体を出すために、まとまり（{key or "なし"}）の敵軍の個体に枠の返却を求めた`
					.. `（求め {after} 体、目標 {note.target}、出している数 {note.present}）`
			)
		elseif after and before and after < before then
			log(
				`部隊 {id} の枠の返却の求めを {after} 体に減らした`
					.. `（目標 {note.target}、出している数 {note.present}、まとまりの味方軍の空き {note.budget}）`
			)
		elseif before and not after then
			if note.target <= 0 then
				log(
					`部隊 {id} の目標が 0 になったので、枠の返却の求め（{before} 体）を取り消した`
				)
			elseif note.present >= note.target then
				log(
					`部隊 {id} は目標まで個体を出したので、枠の返却の求めを外した`
						.. `（目標 {note.target}、出している数 {note.present}）`
				)
			elseif note.budget <= 0 then
				log(
					`部隊 {id} はまとまりの味方軍の枠に空きが無く、今は個体を出せないので、`
						.. `枠の返却の求め（{before} 体）を取り下げた`
				)
			else
				log(
					`部隊 {id} は周りが視界の中で、今は個体を出せないので、枠の返却の求め（{before} 体）を取り下げた`
				)
			end
		end
	end
	for id, request in requests.counts do
		if notes[id] == nil then
			log(
				`味方軍の部隊 {id} がいなくなったので、枠の返却の求め（{request} 体）を取り消した`
			)
		end
	end
	requests = nextRequests
end

-- まとまりごとの敵軍の補充の停止が変わったときだけ、記録を出す。前の判断で止めていたまとまりとメンバーが1人でも重なる
-- まとまりは、同じまとまりが続いているとみなす（メンバーが倒れた・合流しただけでは出さない）
local function logStopped(plan: GeninKotai.WakuPlan, stopped: { boolean })
	local current: { { string } } = {}
	for index, group in plan.groups do
		if stopped[index] then
			table.insert(current, group.members)
			local continued = false
			for _, members in stoppedGroups do
				if GeninKotai.sharesMember(members, group.members) then
					continued = true
					break
				end
			end
			if not continued then
				local ids = {}
				for _, id in group.mikataButai do
					if (requests.counts[id] or 0) > 0 then
						table.insert(ids, id)
					end
				end
				local names = table.concat(ids, "、")
				log(
					`まとまり（{groupKey(group)}）の敵軍の補充を止めた（味方軍の部隊 {names} が枠の返却を求めている）`
				)
			end
		end
	end
	for _, members in stoppedGroups do
		local continued = false
		for _, now in current do
			if GeninKotai.sharesMember(members, now) then
				continued = true
				break
			end
		end
		if not continued then
			log(`まとまり（{table.concat(members, "、")}）の敵軍の補充を再開した`)
		end
	end
	stoppedGroups = current
end

-- 目標より多い個体を部隊へ戻す（force なし）。
-- - 味方軍の部隊と、どのまとまりにも入らない敵軍の部隊（目標 0）は、部隊ごとに遠い個体から、出し入れの決まり（popSafe。
--   視界の外か、戦場を見ているメンバー全員から PopDistance より遠い個体）で戻す
-- - まとまりに入る敵軍は、まとまりごとに「敵軍の部隊の出ている数の合計 − 目標の合計」を、まとまりの敵軍の全部隊の個体から
--   遠い順に戻す。そのうち味方軍の枠を空ける分（GeninKotai.returnCounts の reclaim）は視界の外の個体だけを戻し、遠くても
--   視界の中の個体は消さない（戻せない分は、空きが出るまで味方軍が待つ）。味方軍によらない分（normal。まとまりの枠が減った
--   など）は popSafe で戻す（GeninKotai.pickGroupReturns）。部隊の個体がすべて視界の中でも、ほかの部隊の視界の外の個体から返せる
local function returnExcess(
	butaiList: { Butai.Butai },
	plan: GeninKotai.WakuPlan,
	teki: GeninKotai.TekiPlan,
	watchers: { KotaiHaibun.Member }
)
	for _, butai in butaiList do
		local grouped = butai.gun ~= "Mikatagun" and plan.groupOf[butai.id] ~= nil
		if not grouped then
			local count = prune(butai.id)
			local target = if butai.gun == "Mikatagun"
				then plan.mikataTargets[butai.id] or 0
				else teki.targets[butai.id] or 0
			if count > target then
				local removed, kept = dematerialize(butai.id, count - target, watchers, false, "Mokuhyo")
				if removed > 0 then
					log(`部隊 {butai.id} の個体を {removed} 体部隊へ戻した（目標 {target}）`)
				end
				if kept > 0 then
					log(`部隊 {butai.id} の個体 {kept} 体は視界の中なので、戻すのを見送った`)
				end
			end
		end
	end

	for index, group in plan.groups do
		local present, target = 0, 0
		for _, id in group.tekiButai do
			present += prune(id)
			target += teki.targets[id] or 0
		end
		local excess = present - target
		if excess > 0 then
			local candidates: { GeninKotai.ReturnCandidate<{ model: Model, position: Vector3 }> } = {}
			for _, id in group.tekiButai do
				for _, model in kotai[id] or {} do
					local position = EnemyService.positionOf(model)
					if position then
						table.insert(candidates, {
							item = { model = model, position = position },
							butai = id,
							distance = nearestDistance(position, watchers),
							-- 将へ走る増援の個体は、ほかの個体の後に見る（#181）
							zoen = if zoenWakuEnabled and ButaiService.zoenOf(id) ~= nil then true else nil,
						})
					end
				end
			end
			-- 倒れかけ（体力 0 で、倒れたことを知らせる前）の個体は数に入っているが、すぐに表から外れるので戻さない。
			-- その分を戻す数から引く（見送った数にも混ぜない）
			local dying = present - #candidates
			-- 味方軍によらない分（normal）は出し入れの決まりで、味方軍の枠を空ける分（reclaim）は視界の外の個体だけを戻す
			local normal, reclaim = GeninKotai.returnCounts(plan, teki, index, present, dying)
			local count = normal + reclaim
			local picked, reclaimed, reclaimedSet = GeninKotai.pickGroupReturns(
				candidates,
				normal,
				reclaim,
				function(candidate): boolean
					return seenByAnyone(candidate.item.position)
				end,
				function(candidate): boolean
					return farFromAll(candidate.item.position, watchers)
				end
			)
			local removedOf: { [string]: number } = {}
			local removed = 0
			for _, candidate in picked do
				if returnKotai(candidate.item.model, if reclaimedSet[candidate] then "Reclaim" else "Mokuhyo") then
					removedOf[candidate.butai] = (removedOf[candidate.butai] or 0) + 1
					removed += 1
					returnedThisTick += 1
				end
			end
			for _, id in group.tekiButai do
				prune(id)
			end
			local key = groupKey(group)
			local quota = teki.quotas[index]
			if removed > 0 then
				local parts = {}
				for _, id in group.tekiButai do
					local fromButai = removedOf[id]
					if fromButai then
						table.insert(parts, `{id} から {fromButai} 体`)
					end
				end
				log(
					`まとまり（{key}）の敵軍の個体を {removed} 体部隊へ戻した`
						.. `（部隊 {table.concat(parts, "、")}。敵軍の枠 {quota}）`
				)
			end
			if removed < count then
				-- 味方軍の枠を空ける分で戻せなかった数（遠くても視界の中の個体は消さない）
				local reclaimKept = reclaim - reclaimed
				local detail = if reclaimKept > 0
					then `。味方軍の枠を空ける分 {reclaimKept} 体は、遠くても視界の中の個体を消さない`
					else ""
				log(
					`まとまり（{key}）の敵軍の個体 {count - removed} 体は視界の中なので、戻すのを見送った`
						.. `（敵軍の枠 {quota}{detail}）`
				)
			end
		end
	end
end

-- 部隊の位置から見て、その部隊の軍を止める落石の岩の並びの向こうにいる個体を、出し入れの決まり（popSafe）で部隊へ戻す
-- （#99 の PM判断 2026-10-23 15:45 の見直し条件「岩の両側に部隊と兵が分離し続ける」）。岩を落としたときにデータと反対の側に
-- いた個体は、岩に止められて部隊へ戻れず、目標の数の中なので returnExcess でも戻らない。見られていないときに戻し、目標の数の
-- まま部隊の側へ出し直す（pickSpot は岩の向こうを選ばない）。視界の中の近い個体（目の前のプレイヤーと戦っている個体など）は残す
local function returnMukou(butaiList: { Butai.Butai }, watchers: { KotaiHaibun.Member })
	for _, butai in butaiList do
		local list = kotai[butai.id]
		if list and #list > 0 then
			local removed = 0
			for _, model in table.clone(list) do
				local position = EnemyService.positionOf(model)
				if
					position
					and RakusekiService.yokogiru(butai.gun, butai.position.x, butai.position.z, position.X, position.Z)
					and popSafe(position, watchers)
					and returnKotai(model, "Mukou")
				then
					removed += 1
					returnedThisTick += 1
				end
			end
			if removed > 0 then
				prune(butai.id)
				iwaMukouModoshi += removed
				log(`部隊 {butai.id} の、岩の向こうにいた個体を {removed} 体部隊へ戻した`)
			end
		end
	end
end

-- 部隊の今の交戦で出ている個体を倒れさせた記録。交戦の相手が替わっていたら数え直す
local function kosenRecordOf(butaiId: string, aiteId: string): KosenRecord
	local record = kosenRecords[butaiId]
	if not record or record.aite ~= aiteId then
		record = { aite = aiteId, taoshita = 0, fusoku = 0, hikitsugi = 0 }
		kosenRecords[butaiId] = record
	end
	return record
end

-- 交戦の計算の損害を出ていない兵で受けきれない分 loss だけ、部隊の個体戦の相手を持たない個体を倒れさせる（足りなければ
-- いる分だけ。体力の多い個体、相手の部隊の位置に近い個体から。Kotaisen.taoresaseru）。兵数は交戦の計算で減らし終えて
-- いるので、倒れさせた個体はすぐに個体の表から外す（兵数と比べる個体の数に入れず、多い分を部隊へ戻す処理に回さない）。
-- 倒れても兵数は減らさない（EnemyService が kotaiDefeated で知らせない）。倒れさせた個体が受けていたダメージの割合は、
-- 部隊へ戻す個体（returnKotai）と同じく交戦の計算の端数に足す（決着した交戦の最後の損害では、交戦がもう無いので足さない）
local function onKosenLost(butaiId: string, gun: Gun.Gun, loss: number, aiteId: string)
	local record = kosenRecordOf(butaiId, aiteId)
	-- 部隊 ID を別の軍の部隊が使い直していたら、前の軍の個体は倒さない（次の判断で消す）
	if prune(butaiId) == 0 or kotaiGun[butaiId] ~= gun then
		record.fusoku += loss
		return
	end
	local butai = ButaiService.get(butaiId)
	local aite = ButaiService.get(aiteId) or butai
	local toward = if aite then Vector3.new(aite.position.x, 0, aite.position.z) else Vector3.zero
	local fallen, hidan = EnemyService.defeatKotai(butaiId, loss, toward)
	if hidan > 0 and ButaiService.addKosenFraction(butaiId, hidan) then
		record.hikitsugi += hidan
	end
	local list = kotai[butaiId]
	local names = {}
	for _, model in fallen do
		local index = if list then table.find(list, model) else nil
		if list and index then
			table.remove(list, index)
		end
		table.insert(names, model.Name)
	end
	prune(butaiId)
	record.taoshita += #fallen
	record.fusoku += loss - #fallen
	local heisu = if butai then butai.heisu else 0
	if #fallen > 0 then
		local nameList = table.concat(names, "、")
		local hikitsugi = math.round(hidan * 100) / 100
		local goukei = math.round(record.hikitsugi * 100) / 100
		log(
			`部隊 {butaiId} の交戦の計算の損害のうち、出ていない兵で受けきれない {loss} で、個体 {nameList} を倒れさせた`
				.. `（兵数 {heisu}、この交戦で倒れさせた数 {record.taoshita}、受けていたダメージ {hikitsugi} を計算の端数へ。`
				.. `この交戦で計 {goukei}）`
		)
	end
	if #fallen < loss then
		log(
			`部隊 {butaiId} の交戦の計算の損害のうち、個体が受ける {loss} のうち {loss - #fallen} は、生きている個体が足りないので`
				.. `倒さなかった（兵数 {heisu}）`
		)
	end
end

-- 空待ちの記録を忘れる（出し入れを止めたとき、空待ちの対策を止めたとき、戦闘のフェーズが終わったとき）
local function forgetKaramachi()
	table.clear(karamachiSince)
	table.clear(karamachiAllowed)
	table.clear(karamachiButai)
	table.clear(karamachiButaiOf)
	table.clear(karamachiNoTarget)
	table.clear(karamachiHoju)
	table.clear(karamachiSakanobori)
end

-- 拠点ごとの空待ちを1回の判断ぶん進め、視界の中にも出してよい部隊（karamachiButai）を決める（#76）。
-- 敵軍の拠点ごとに、範囲の中の倒れていない出撃メンバー（points）と、範囲の中の敵軍の部隊（butaiList。潜んでいる伏兵を
-- 除いたもの）の兵数と出ている個体の数で決める。始まった・視界の中にも出し始めた・終わったときだけ記録を出す
local function updateKaramachi(butaiList: { Butai.Butai }, points: { KotaiHaibun.Member })
	local now = os.clock()
	local kyotenList: { GeninKotai.KaramachiKyoten } = {}
	local butaiOf: { [string]: { string } } = {}
	local heisuOf: { [string]: number } = {}
	for _, state in KyotenService.list() do
		if state.gun == "Tekigun" then
			local memberInside = false
			for _, point in points do
				if KyotenService.contains(state.id, { x = point.x, z = point.z }) then
					memberInside = true
					break
				end
			end
			local heisu, present, ids = 0, 0, {}
			for _, butai in butaiList do
				if butai.gun == "Tekigun" and KyotenService.contains(state.id, butai.position) then
					heisu += butai.heisu
					present += prune(butai.id)
					table.insert(ids, butai.id)
				end
			end
			butaiOf[state.id] = ids
			heisuOf[state.id] = heisu
			table.insert(kyotenList, {
				id = state.id,
				tekigun = true,
				memberInside = memberInside,
				heisu = heisu,
				present = present,
			})
		end
	end
	-- 守備が 0 になって補充した拠点は、補充の待ちの分さかのぼって空待ちを始める（もう空待ちの拠点はそのまま）
	local since = karamachiSince
	local sakanobori: { [string]: number } = {}
	if next(karamachiHoju) ~= nil then
		since = table.clone(karamachiSince)
		for id, hoju in karamachiHoju do
			if since[id] == nil then
				since[id] = hoju.at - hoju.machi
				sakanobori[id] = hoju.machi
			end
		end
		table.clear(karamachiHoju)
	end
	local nextSince, allowed = GeninKotai.updateKaramachi(kyotenList, since, now, Config.GeninKotai.KaramachiWait)
	for id, seconds in sakanobori do
		if nextSince[id] ~= nil then
			karamachiSakanobori[id] = seconds
		end
	end
	for id in nextSince do
		if karamachiSince[id] == nil then
			local saki = karamachiSakanobori[id]
			local hojuText = if saki then `、補充の待ち {round(saki)} 秒を空待ちに数えた` else ""
			log(
				`拠点 {id} が空待ちになった（範囲の中の敵軍の兵数 {heisuOf[id]}、個体 0{hojuText}）`
			)
		end
	end
	for id in allowed do
		if not karamachiAllowed[id] then
			local names = table.concat(butaiOf[id], "、")
			log(
				`拠点 {id} の空待ちが {Config.GeninKotai.KaramachiWait} 秒続いたので、`
					.. `視界の中にも煙玉で出す（範囲の中の敵軍の部隊 {names}）`
			)
		end
	end
	for id, start in karamachiSince do
		if nextSince[id] == nil then
			local seconds = now - start - (karamachiSakanobori[id] or 0)
			karamachiSakanobori[id] = nil
			karamachiLongest[id] = math.max(karamachiLongest[id] or 0, seconds)
			karamachiNoTarget[id] = nil
			log(`拠点 {id} の空待ちが終わった（{round(seconds)} 秒）`)
		end
	end
	karamachiSince = nextSince
	karamachiAllowed = allowed
	table.clear(karamachiButai)
	table.clear(karamachiButaiOf)
	for id in allowed do
		karamachiButaiOf[id] = butaiOf[id]
		for _, butaiId in butaiOf[id] do
			karamachiButai[butaiId] = true
		end
	end
end

-- 出し入れを1回決める
-- まとまりごとの、敵軍の個体を出す速さの上限の残り（#481）。上限を切っていれば nil（GeninKotai.fill の tekiNokori）
local function tekiNokoriOf(plan: GeninKotai.WakuPlan, now: number): { number }?
	local jogen = jogenParamsOf()
	TekiShutsugenJogen.prune(tekiShutsugen.kiroku, now, jogen.Byo)
	if jogen.Kazu == nil then
		return nil
	end
	local nokori: { number } = {}
	for index, group in plan.groups do
		nokori[index] = TekiShutsugenJogen.nokoriOf(tekiShutsugen.kiroku, group.members, now, jogen, #group.members)
	end
	return nokori
end

-- この判断で出した敵軍の個体を、まとまりのメンバーの記録に足し、窓口の DumpTekiShutsugen の数を進める（#481）。
-- 上限を切っていても数える（測るため）。miokuri は GeninKotai.fill が返した、まとまりごとの上限で見送った数
local function kirokuTekiShutsugen(
	plan: GeninKotai.WakuPlan,
	spawnedOf: { [string]: number },
	gunOf: { [string]: Gun.Gun },
	miokuri: { number },
	now: number
)
	local byo = jogenParamsOf().Byo
	local deta: { [number]: number } = {}
	for id, count in spawnedOf do
		local index = plan.groupOf[id]
		if count > 0 and index and gunOf[id] == "Tekigun" then
			deta[index] = (deta[index] or 0) + count
		end
	end
	for index, group in plan.groups do
		local amount = deta[index] or 0
		if amount > 0 then
			TekiShutsugenJogen.record(tekiShutsugen.kiroku, group.members, amount, now, byo)
		end
		local key = groupKey(group)
		local tokei = tekiShutsugen.tokei[key]
		if tokei == nil then
			tokei = {
				members = table.clone(group.members),
				ruikei = 0,
				madoSaidai = 0,
				tekiKotaiSaidai = 0,
				jogenKai = 0,
				miokuriSaigo = 0,
			}
			tekiShutsugen.tokei[key] = tokei
		end
		local tekiKotai = 0
		for _, id in group.tekiButai do
			tekiKotai += prune(id)
		end
		local mado = TekiShutsugenJogen.countOf(tekiShutsugen.kiroku, group.members, now, byo)
		tokei.ruikei += amount
		tokei.madoSaidai = math.max(tokei.madoSaidai, mado)
		tokei.tekiKotaiSaidai = math.max(tokei.tekiKotaiSaidai, tekiKotai)
		tokei.miokuriSaigo = miokuri[index] or 0
		if tokei.miokuriSaigo > 0 then
			tokei.jogenKai += 1
		end
	end
end

local function tick()
	local bounds = battleBounds()
	if not bounds then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は、体を出し入れしない
	if SentoTomari.chuKa() then
		return
	end
	local started = os.clock()
	returnedThisTick = 0
	local watchers = watchersOf()
	-- いなくなった部隊の個体は消す（部隊 ID を別の軍の部隊が使い直していたら、前の軍の個体も消す）
	for id in table.clone(kotai) do
		local butai = ButaiService.get(id)
		if prune(id) > 0 and (not butai or butai.gun ~= kotaiGun[id]) then
			dematerialize(id, math.huge, watchers, true, "Kieta")
			if butai then
				-- 倒れかけ（体力 0 で、倒れたことを知らせる前）の前の軍の個体は消せずに残るので、表から外す。
				-- 残すと、使い直した部隊の個体の数に混ざり、新しい軍の個体が前の軍の表に入る。
				-- 外した個体が倒れても、軍が違うので兵数は減らさない（kotaiDefeated）
				kotai[id] = nil
				kotaiGun[id] = nil
				log(`部隊 ID {id} を別の軍の部隊が使い直したので、前の軍の個体を消した`)
			else
				log(`部隊 {id} がいなくなったので、個体を消した`)
			end
		end
	end
	-- 兵数が個体の数より少なくなったら、多い分をすぐに部隊へ戻す（出し入れを止めている間も行う）。
	-- 交戦の損害は前線の個体を倒れさせて数を合わせる（onKosenLost）ので、ここで戻すのは、前線の個体が足りずに
	-- 倒れさせられなかった分（プレイヤーを狙っていて前線にいなかった個体など）
	local butaiList = {}
	for _, butai in ButaiService.list() do
		if not butai.fukuhei then
			table.insert(butaiList, butai)
			local present = prune(butai.id)
			if present > butai.heisu then
				local removed = dematerialize(butai.id, present - butai.heisu, watchers, true, "Heisu")
				log(
					`部隊 {butai.id} の兵数 {butai.heisu} が個体の数より少ないので、{removed} 体を部隊へ戻した`
				)
			end
			-- 増援の部隊の個体の歩く速さをそろえる（上忍の撃破で上忍なしの部隊になった増援の個体も、ここで戻す。#181）
			syncZoenSpeed(butai.id)
		end
	end
	-- 並び方のある部隊の席（#356）を、今の欄と中心に合わせる（出し入れを止めている間も行う）
	narabiMinaosu()
	if not enabled then
		lastPlan = nil
		forgetRequests("出し入れを止めた")
		forgetKaramachi()
		return
	end

	-- 部隊から見て落石の岩の向こうにいる個体を、見られていなければ戻す（目標の数のまま、下で部隊の側へ出し直す）
	returnMukou(butaiList, watchers)

	-- 個体の数は、区画の中にいる倒れていないメンバーとの距離で決める。両軍の合計の上限を先にまとまりへ分け、
	-- まとまりの取り分の割合（mikataRateOf）までを味方軍にする（敵軍の目標は、味方軍が押さえている数を引いた残り）
	local points = membersInBounds(bounds)
	local states: { GeninKotai.ButaiState } = {}
	local positions: { [string]: { x: number, z: number } } = {}
	local gunOf: { [string]: Gun.Gun } = {}
	local present: { [string]: number } = {}
	for _, butai in butaiList do
		local count = prune(butai.id)
		positions[butai.id] = { x = butai.position.x, z = butai.position.z }
		gunOf[butai.id] = butai.gun
		present[butai.id] = count
		table.insert(states, {
			id = butai.id,
			gun = butai.gun,
			x = butai.position.x,
			z = butai.position.z,
			heisu = butai.heisu,
			present = count,
			-- 将へ走る増援の部隊は、目標と出す順を先にする（#181。SetZoenWaku off なら前の決まり）
			zoen = if zoenWakuEnabled and ButaiService.zoenOf(butai.id) ~= nil then true else nil,
			-- 奇襲の戦いの間の伏兵部隊も先にし、味方軍なら増援と同じく共用枠を使える（#181・#113。SetKyoyoWaku off なら前の決まり）
			kishu = if kishuOf(butai.id) then true else nil,
			-- 枠の優先のある部隊（#356。部隊の省ける欄）は、その数まで目標と出す順を先にする
			saki = ButaiService.wakuSakiOf(butai.id),
			-- 出す数の上限のある部隊（#532。鉄砲の組）は、その数まで
			jogen = if jogenProvider then jogenProvider(butai.id) else nil,
		})
	end
	-- 上限のある部隊へ走る増援は、合流した後も合わせて上限までにする（#532。GeninKotai.jogenWakeru）
	if jogenProvider then
		local stateOf: { [string]: GeninKotai.ButaiState } = {}
		for _, state in states do
			stateOf[state.id] = state
		end
		local zoenTo: { [string]: { GeninKotai.ButaiState } } = {}
		for _, state in states do
			local joninId = ButaiService.zoenOf(state.id)
			local jonin = if joninId then JoninService.get(joninId) else nil
			local saki = if jonin and jonin.butai then stateOf[jonin.butai] else nil
			if saki and saki.jogen then
				local list = zoenTo[saki.id] or {}
				zoenTo[saki.id] = list
				table.insert(list, state)
			end
		end
		for id, list in zoenTo do
			local saki = stateOf[id]
			local heisu: { number } = {}
			for index, state in list do
				heisu[index] = state.heisu
			end
			local jibun, watashi = GeninKotai.jogenWakeru(saki.jogen :: number, saki.present, heisu)
			saki.jogen = jibun
			for index, state in list do
				state.jogen = watashi[index]
			end
		end
	end
	-- 拠点ごとの空待ち（視界の中にも出してよい部隊）を決める
	if karamachiEnabled then
		updateKaramachi(butaiList, points)
	else
		forgetKaramachi()
	end
	local cap = susumeruCap(totalCount())
	local plan = GeninKotai.planWaku(states, points, cap, mikataRateOf(), { kyoyo = kyoyoOf() })
	-- 味方軍の部隊の返却の求めを増やし（減らし）てから、押さえている数で敵軍の目標を決める
	updateRequests(states, plan, watchers, bounds)
	local teki = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, requests.counts))
	local stopped = GeninKotai.hojuStopped(plan, requests.counts)
	logStopped(plan, stopped)
	lastPlan = { plan = plan, teki = teki, stopped = stopped }

	-- 目標より多い個体を戻す（遠い個体から、視界の外の個体だけ。敵軍はまとまりごと。戻した分が枠の空きになる）
	returnExcess(butaiList, plan, teki, watchers)

	-- 目標に足りない部隊へ出す。味方軍の部隊が先で、まとまりの枠の残りと、全体の上限と、1回の判断の上限まで。
	-- 返却を求めている味方軍の部隊がいるまとまりの敵軍には出さない
	local after: { [string]: number } = {}
	for _, butai in butaiList do
		after[butai.id] = prune(butai.id)
	end
	local budget = math.min(perTickOf(), cap - totalCount())
	-- 敵軍の個体を出す速さの上限（#481。まとまりの敵軍へ出す数だけを抑える。1回の判断の上限と出す位置の決まりはそのまま）
	local jogenNow = os.clock()
	local spawnedOf, fillNote, jogenMiokuri = GeninKotai.fill(
		plan,
		teki,
		after,
		requests.counts,
		budget,
		function(id: string, want: number): number
			local gun = gunOf[id]
			-- 空待ちが続いた拠点の部隊と、将へ走る増援の部隊（#181）は、視界の外が無ければ視界の中にも煙玉で出す
			local spawned, seen, kinds = materialize(
				id,
				gun,
				positions[id],
				want,
				watchers,
				bounds,
				kotaiColor(gun),
				kotaiClan(gun),
				kotaiHeiKarada(id),
				kemuriOf(id)
			)
			if spawned > 0 then
				local parts = {}
				if (kinds.Wide or 0) > 0 then
					table.insert(parts, `輪の視界の外に {kinds.Wide} 体`)
				end
				if (kinds.Karamachi or 0) > 0 then
					table.insert(parts, `空待ちで視界の中に煙玉で {kinds.Karamachi} 体`)
				end
				if (kinds.Zoen or 0) > 0 then
					table.insert(parts, `増援で視界の中に煙玉で {kinds.Zoen} 体`)
				end
				if (kinds.Michi or 0) > 0 then
					table.insert(parts, `兵站の道の上に {kinds.Michi} 体`)
				end
				if (kinds.Kawari or 0) > 0 then
					table.insert(parts, `代わりの全周に {kinds.Kawari} 体`)
				end
				if (kinds.Narabi or 0) > 0 then
					table.insert(parts, `並び方の席に {kinds.Narabi} 体`)
				end
				if (kinds.Chuo or 0) > 0 then
					table.insert(parts, `拠点の中央と四隅に {kinds.Chuo} 体`)
				end
				local detail = if #parts > 0 then `。うち{table.concat(parts, "、")}` else ""
				log(`部隊 {id} から個体を {spawned} 体出した（出している数 {prune(id)}{detail}）`)
			end
			if spawned < want and seen > 0 then
				log(`部隊 {id} の周りは視界の中なので、{seen} か所で出すのを見送った`)
			end
			return spawned
		end,
		tomeNokoriOf(),
		tekiNokoriOf(plan, jogenNow)
	)
	kirokuTekiShutsugen(plan, spawnedOf, gunOf, jogenMiokuri, jogenNow)
	updateSaidai()
	-- 空待ちが続いたのに、範囲の中の敵軍の部隊の目標が 0 で出せない拠点は、1回だけ記録に出す（枠の分け方の確かめ用）
	for id in karamachiAllowed do
		local wanted = false
		for _, butaiId in karamachiButaiOf[id] or {} do
			if spawnedOf[butaiId] ~= nil or ((teki.targets[butaiId] or 0) > (after[butaiId] or 0)) then
				wanted = true
				break
			end
		end
		if not wanted and not karamachiNoTarget[id] then
			karamachiNoTarget[id] = true
			log(
				`拠点 {id} は空待ちが続いているが、範囲の中の敵軍の部隊の目標が 0 なので出せない`
			)
		end
	end

	-- 負荷の記録の間だけ、この判断の様子を渡す（判断にかかった時間は、渡す前の数え直しを含めない）
	local listener = shindanListener
	if listener then
		local ms = (os.clock() - started) * 1000
		local quota, demand, mikataCap, mikataTarget = 0, 0, 0, 0
		for _, group in plan.groups do
			quota += group.quota
			demand += group.demand
			mikataCap += group.mikataCap
			mikataTarget += group.mikataTarget
		end
		local ok, err = pcall(listener, {
			cap = cap,
			present = totalCount(),
			mikata = countOfGun("Mikatagun"),
			teki = countOfGun("Tekigun"),
			quota = quota,
			demand = demand,
			mikataCap = mikataCap,
			mikataTarget = mikataTarget,
			groups = #plan.groups,
			members = #points,
			want = fillNote.want,
			spawned = fillNote.spawned,
			shutsugen = fillNote.miokuri,
			waku = fillNote.yosan,
			returned = returnedThisTick,
			ms = ms,
		})
		if not ok then
			warn(`GeninKotaiService: 出し入れの判断の様子を負荷の記録に渡せなかった: {err}`)
		end
	end
end

-- 交戦の組の片側の部隊の様子（交戦の計算に使う形。個体戦のダメージを決めるのに使う）。軍の強さは、交戦の計算の倍率
-- （Kosen 節の GunStrength。ButaiService の sideOf）でなく、個体どうしの1撃の倍率（Zensen 節の GunStrength。#89 の
-- PM判断 2026-10-22 09:45 で両軍 1）
local function kosenSideOf(butai: Butai.Butai)
	return {
		heisu = butai.heisu,
		shiki = butai.shiki,
		strength = Kotaisen.strengthOf(butai.gun),
		shihaiArea = ButaiService.shihaiAreaOf(butai),
		setsudan = ButaiService.heitanSetsudanOf(butai),
	}
end

-- 部隊 butai の個体が、相手の部隊 aite の個体に当てる個体戦の1撃。兵数の割に、斬り合える見えている兵が相手より少ない側ほど上がる（#645。
-- Kotaisen.hikaeBai）
local function ichigekiOf(butai: Butai.Butai, aite: Butai.Butai): number
	local function hikaeOf(b: Butai.Butai): Kotaisen.HikaeSide
		return { heisu = b.heisu, deteiru = if kotaiGun[b.id] == b.gun then prune(b.id) else 0 }
	end
	return Kotaisen.damage(kosenSideOf(butai), kosenSideOf(aite)) * Kotaisen.hikaeBai(hikaeOf(butai), hikaeOf(aite))
end

-- 交戦中の部隊の片側の様子（窓口の DumpKosenKotai）。個体ごとの個体戦の相手と距離、相手を持つ数（kirikomi）・加勢する数（kasei。#645）・プレイヤーを
-- 狙う数（player）・どちらでもない数（hoka）と、交戦を始めたときの兵数（kaishi）・交戦の損害の合計（songai）とその内訳
-- （交戦の計算の損害 shukei・個体戦で倒された数 kotaisen）・それ以外の減り（sonota = kaishi − heisu − songai。プレイヤーの撃破や
-- 秘計。補充で兵数が増えると負になる）・計算の担当の兵数（tanto。相手の部隊に出ている個体がいれば、出ていない兵の数。#644）・交戦の計算の損害で倒れさせた数（taoshita）と
-- その個体が受けていたダメージの割合の和（hikitsugi。計算の端数に足した分）・出ている個体の体力の平均（tairyokuHeikin）と、
-- どちらでもない個体の体力の平均（hokaHeikin）・今の個体戦の1撃のダメージ（ichigeki）と、体力の満ちた下忍を倒す1撃の回数（kaisu）。
-- 個体戦の相手の選び方（#89 の PM判断 2026-10-22 13:45 の前後を比べる）は、今の様子として互いに狙い合う個体の数（sogo）・
-- 控え（相手もプレイヤーも持たない個体）を追っている個体の数（oikake）・狙われている控えの数（nerawareHoka）と、この交戦の記録
-- として応戦した回数（osen）・生きている相手を替えた回数（kae）・相手を持つ時間（kirikomiByo）とそのうち控えを追う時間
-- （oikakeByo）・互いに狙い合う時間（sogoByo）・攻撃が届く距離にいる時間（todokuByo。どれも個体の数 × 秒）。kotaiList の個体には
-- 狙われている数（nerawareta）・互いに狙い合うか（sogo）・控えを追っているか（oikake）を添える
local function describeKosen(butai: Butai.Butai, aite: Butai.Butai): { [string]: any }
	local kotaiList = {}
	local kirikomi, player, hoka = 0, 0, 0
	local tairyoku, hokaTairyoku = 0, 0
	local sogo, oikake, nerawareHoka, kasei = 0, 0, 0, 0
	for _, entry in EnemyService.kosenKotaiOf(butai.id) do
		local distance = entry.distance
		table.insert(kotaiList, {
			name = entry.name,
			aite = entry.aite,
			aiteButai = entry.aiteButai,
			distance = if distance then round(distance) else nil,
			todoku = entry.todoku,
			player = if entry.player then entry.player.Name else nil,
			tairyoku = round(entry.health),
			nerawareta = entry.nerawareta,
			sogo = entry.sogo,
			oikake = entry.oikake,
			kasei = entry.kasei,
		})
		tairyoku += entry.health
		if entry.kasei then
			kasei += 1
		elseif entry.aite then
			kirikomi += 1
		elseif entry.player then
			player += 1
		else
			hoka += 1
			hokaTairyoku += entry.health
			if entry.nerawareta > 0 then
				nerawareHoka += 1
			end
		end
		if entry.sogo then
			sogo += 1
		end
		if entry.oikake then
			oikake += 1
		end
	end
	local kiroku = EnemyService.kirikomiKirokuOf(butai.id)
	local detail = ButaiService.kosenDetail(butai.id)
	local songai = ButaiService.kosenLoss(butai.id) or 0
	local record = kosenRecords[butai.id]
	local current = if record and record.aite == aite.id then record else nil
	local ichigeki = ichigekiOf(butai, aite)
	return {
		id = butai.id,
		gun = butai.gun,
		heisu = butai.heisu,
		-- 交戦の相手の部隊（組を始めた順。相手がいくつもあれば、この部隊はどの組の行にも出る）
		aiteList = ButaiService.aiteListOf(butai.id),
		ichigeki = math.round(ichigeki * 1000) / 1000,
		kaisu = if ichigeki > 0 then Kotaisen.kaisuOf(ichigeki, Config.Genin.MaxHealth) else nil,
		kotai = prune(butai.id),
		kaishi = if detail then detail.kaishi else nil,
		songai = songai,
		shukei = if detail then detail.shukei else nil,
		kotaisen = if detail then detail.kotaisen else nil,
		sonota = if detail then detail.kaishi - butai.heisu - songai else nil,
		tanto = ButaiService.tantoOf(butai.id),
		taoshita = if current then current.taoshita else 0,
		fusoku = if current then current.fusoku else 0,
		hikitsugi = if current then math.round(current.hikitsugi * 100) / 100 else 0,
		tairyokuHeikin = if #kotaiList > 0 then round(tairyoku / #kotaiList) else nil,
		hokaHeikin = if hoka > 0 then round(hokaTairyoku / hoka) else nil,
		kirikomi = kirikomi,
		kasei = kasei,
		player = player,
		hoka = hoka,
		sogo = sogo,
		oikake = oikake,
		nerawareHoka = nerawareHoka,
		osen = kiroku.osen,
		kae = kiroku.kae,
		kirikomiByo = round(kiroku.kirikomiByo),
		oikakeByo = round(kiroku.oikakeByo),
		sogoByo = round(kiroku.sogoByo),
		todokuByo = round(kiroku.todokuByo),
		kotaiList = kotaiList,
	}
end

-- 部隊の最後の出し入れの判断の枠（窓口の DumpZoenWaku と、#134 の DumpKyoten の守備の実体）。目標・まとまりの番号・まとまりの空き
-- （枠 − まとまりの出ている数）・味方軍の空き（味方軍の目標の合計 + はみ出し − まとまりの味方軍の出ている数。GeninKotai.mikataWakuOf。
-- 味方軍だけ。#181）と、出ている個体の数
-- kotaiCount と全体の空き zentaiAki から決めた足りない理由の手がかり（GeninKotai.akiRiyuOf）
type WakuYosu = {
	target: number,
	group: number?,
	matomariAki: number,
	mikataAki: number?,
	riyu: GeninKotai.AkiRiyu,
}

local function wakuYosuOf(butai: Butai.Butai, kotaiCount: number, zentaiAki: number): WakuYosu
	local last = lastPlan
	local index = if last then last.plan.groupOf[butai.id] else nil
	local group = if last and index then last.plan.groups[index] else nil
	local target = 0
	if last then
		target = if butai.gun == "Mikatagun"
			then last.plan.mikataTargets[butai.id] or 0
			else last.teki.targets[butai.id] or 0
	end
	local matomariAki = 0
	local mikataAki: number? = nil
	if last and index and group then
		local mikataKotai, tekiKotai = 0, 0
		local mikataPresent: { [string]: number } = {}
		for _, id in group.mikataButai do
			local count = prune(id)
			mikataPresent[id] = count
			mikataKotai += count
		end
		for _, id in group.tekiButai do
			tekiKotai += prune(id)
		end
		matomariAki = group.quota - mikataKotai - tekiKotai
		if butai.gun == "Mikatagun" then
			mikataAki = GeninKotai.mikataWakuOf(last.plan, index, mikataPresent) - mikataKotai
		end
	end
	return {
		target = target,
		group = index,
		matomariAki = matomariAki,
		mikataAki = mikataAki,
		riyu = GeninKotai.akiRiyuOf({
			target = target,
			present = kotaiCount,
			zentai = zentaiAki,
			matomari = matomariAki,
			mikata = mikataAki,
		}),
	}
end

-- 部隊の下忍の個体の様子（#134 の PM判断 2026-10-24 JST。窓口の DumpKyoten で、拠点の守備の帳簿の兵数と、実体の数・出現の位置・
-- 枠不足を分けて読む）。出ている個体の数・最後の判断の目標・足りない理由の手がかり・一番近い出撃メンバーまでの距離・この戦闘で
-- 出した個体の数の出した位置の種類ごとの内訳。部隊がいなければ nil
function GeninKotaiService.jittaiOf(butaiId: string): KyotenService.JittaiYosu?
	local butai = ButaiService.get(butaiId)
	if not butai then
		return nil
	end
	local kotaiCount = prune(butaiId)
	local waku = wakuYosuOf(butai, kotaiCount, capOf() - totalCount())
	local last = lastPlan
	local distance = if last then last.plan.distances[butaiId] else nil
	local byButai = spawnedByButai[butaiId]
	local dashikata: { [string]: number } = if byButai and byButai.gun == butai.gun
		then table.clone(byButai.kinds) :: any
		else {}
	return {
		kotai = kotaiCount,
		target = waku.target,
		riyu = waku.riyu,
		kyori = if distance then math.round(distance) else nil,
		dashikata = dashikata,
	}
end

-- 最後の判断のまとまり index の共用枠の様子（#181・#113。窓口の DumpKotaiHaibun・DumpZoenWaku）。共用枠の数 kyoyo、
-- 増援・奇襲中の伏兵でない味方軍の部隊の目標の合計 hokaTarget と出ている数 hokaKotai、増援・奇襲中の伏兵の部隊ごとの
-- 理由（Zoen 増援・Kishu 奇襲の戦いの間の伏兵）・兵数・目標・目標のうち先に分けた数（先取り sakidori。#181・#113 の PM判断
-- 2026-10-24 11:52）・出ている数 kyoyoButai、今の出ている数で数えたはみ出し hamidashi と味方軍の予算の上限 mikataWaku（#181 の
-- PM判断 2026-10-24 15:45。GeninKotai.mikataWakuOf）
local function kyoyoYosuOf(plan: GeninKotai.WakuPlan, index: number): { [string]: any }?
	local group = plan.groups[index]
	if not group then
		return nil
	end
	local hokaTarget, hokaKotai = 0, 0
	local kyoyoButai = {}
	local present: { [string]: number } = {}
	for _, id in group.mikataButai do
		local target = plan.mikataTargets[id] or 0
		local count = prune(id)
		present[id] = count
		if plan.yusen[id] then
			table.insert(kyoyoButai, {
				id = id,
				riyu = if plan.zoen[id] then "Zoen" else "Kishu",
				heisu = plan.heisuOf[id],
				target = target,
				sakidori = plan.sakidoriOf[id] or 0,
				kotai = count,
			})
		else
			hokaTarget += target
			hokaKotai += count
		end
	end
	local mikataWaku, hamidashi = GeninKotai.mikataWakuOf(plan, index, present)
	return {
		kyoyo = group.kyoyo,
		hokaTarget = hokaTarget,
		hokaKotai = hokaKotai,
		kyoyoButai = kyoyoButai,
		hamidashi = hamidashi,
		mikataWaku = mikataWaku,
	}
end

-- 今の共用枠の決まり（窓口の確認用）。使うか enabled・まとまりの共用枠の上限 waku・味方軍の上限のうちの割合 wariai と既定の値
local function kyoyoSetteiOf(): { [string]: any }
	local kyoyo = kyoyoOf()
	return {
		enabled = kyoyoEnabled,
		waku = kyoyo.waku,
		wariai = kyoyo.wariai,
		wakuDefault = Config.GeninKotai.KyoyoWaku,
		wariaiDefault = Config.GeninKotai.KyoyoWariai,
	}
end

-- 上限 cap で離れた1〜4人のときの、まとまりごとの共用枠の数（窓口 SetKyoyoWaku の返す文。「1人 4、離れた2人 2 ずつ」の形）
local function kyoyoKazuOf(cap: number, kyoyo: GeninKotai.Kyoyo): string
	local parts = {}
	for count = 1, Config.Party.MaxMembers do
		local weights, unlimited = {}, {}
		for index = 1, count do
			weights[index] = 1
			unlimited[index] = math.huge
		end
		local values: { string } = {}
		local same = true
		for index, share in KotaiHaibun.split(weights, unlimited, cap) do
			local mikataCap = math.floor(share * math.clamp(mikataRateOf(), 0, 1) + 1e-9)
			values[index] = tostring(GeninKotai.kyoyoOf(mikataCap, kyoyo))
			if values[index] ~= values[1] then
				same = false
			end
		end
		if count == 1 then
			table.insert(parts, `1人 {values[1]}`)
		elseif same then
			table.insert(parts, `離れた{count}人 {values[1]} ずつ`)
		else
			table.insert(parts, `離れた{count}人 {table.concat(values, "・")}`)
		end
	end
	return table.concat(parts, "、")
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetSpawning",
		"<true|false>",
		"実体化圏の両軍の下忍の個体の出し入れを止める・再開する。止めても出ている個体は残る（ClearEnemies で部隊へ戻す）（確認用）",
		function(value)
			enabled = value == true or value == "true"
			return `実体化圏の下忍の出し入れを{if enabled then "再開した" else "止めた"}`
		end
	)

	DebugCommand.register(
		"SetKaramachi",
		"<true|false>",
		"空待ちの対策（部隊の周りが視界の中のとき、Spread〜WideSpread の輪の視界の外に出すことと、敵軍の拠点の空待ちが "
			.. "KaramachiWait 秒続いたら視界の中にも煙玉で出すこと）を使う・止める。止めると #76 の前と同じ（確認用）",
		function(value)
			karamachiEnabled = value == true or value == "true"
			if not karamachiEnabled then
				forgetKaramachi()
			end
			return `空待ちの対策を{if karamachiEnabled then "使う" else "止めた（#76 の前と同じ）"}`
		end
	)

	DebugCommand.register(
		"SetMaxKotai",
		"<上限|default>",
		"サーバー全体で個体として出す下忍の上限（両軍とパーティー全体の合計。Config.luau の GeninKotai 節の MaxKotai）を替える"
			.. `（#76 の比べる設定。既定は {Config.GeninKotai.MaxKotai} で、測るときと戻すときに 60・40 などにする。`
			.. `1〜{MAX_KOTAI_LIMIT} の整数）。味方軍の割合（MikataRate・MikataRateStage）・返却の数・`
			.. "まとまりの配分の決まりと先読みの数（KotaiPool 節の Prewarm）は変えない。戦闘の間に打つと次の出し入れの判断から効く。"
			.. "default で既定に戻す。出撃し直しても続き、テストプレイを止めれば消える（比べる確認用）",
		function(value)
			local default = GeninKotai.capOf(StageService.getStage(), touchAriOf())
			if type(value) == "string" and string.lower(value) == "default" then
				maxKotaiOverride = nil
			else
				local wanted = tonumber(value)
				if wanted == nil or wanted ~= math.floor(wanted) or wanted < 1 or wanted > MAX_KOTAI_LIMIT then
					error(
						`上限は 1〜{MAX_KOTAI_LIMIT} の整数か default で指定する（{tostring(value)}）`,
						0
					)
				end
				maxKotaiOverride = wanted
			end
			local cap = capOf()
			local prewarm = GeninKotaiService.hayasaOf().prewarm
			local when = if StageService.getPhase() == "Battle"
				then "今の出撃の次の出し入れの判断から効く"
				else "次の出撃から効く（今は戦闘のフェーズでない）"
			local head = if maxKotaiOverride == nil
				then `サーバー全体の下忍の個体の上限を既定の {cap} 体に戻した`
				else `サーバー全体の下忍の個体の上限を {cap} 体にした（既定 {default}）`
			return `{head}。1人の味方軍の枠は {soloMikataOf(cap)} 体（割合 {mikataRateOf()}）、`
				.. `先読みは敵軍 {prewarm.Tekigun}・味方軍 {prewarm.Mikatagun} のまま。{when}`
		end
	)

	DebugCommand.register(
		"SetMaxPerTick",
		"<数|default>",
		"1回の出し入れの判断（Config.luau の GeninKotai 節の Interval 秒ごと）で出す個体の上限を替える（#203 の比べる設定。"
			.. `既定は MaxPerTick の {Config.GeninKotai.MaxPerTick} で、MaxPerTickStage に書いたステージはその値。1〜64 の整数）。`
			.. "次の判断から効く。default で既定に戻す。出撃し直しても続き、テストプレイを止めれば消える",
		function(value)
			if type(value) == "string" and string.lower(value) == "default" then
				hayasaOverride.perTick = nil
			else
				local wanted = tonumber(value)
				if wanted == nil or wanted ~= math.floor(wanted) or wanted < 1 or wanted > 64 then
					error(`上限は 1〜64 の整数か default で指定する（{tostring(value)}）`, 0)
				end
				hayasaOverride.perTick = wanted
			end
			local default = GeninKotai.maxPerTickOf(StageService.getStage())
			return `1回の判断で出す個体の上限を {perTickOf()} 体にした（今のステージの既定 {default}。`
				.. `1 秒に {math.floor(perTickOf() / Config.GeninKotai.Interval)} 体まで）`
		end
	)

	DebugCommand.register(
		"SetTekiShutsugenJogen",
		"<数|off|default> [秒]",
		"敵軍の個体を出す速さの上限（#481。Config.luau の GeninKotai 節の TekiShutsugenJogen。全ステージで同じ）を替える。"
			.. "出撃メンバーのまとまりごとに、直近の秒数に新しく出した敵軍の個体を数までにする（味方軍は抑えない）。"
			.. "数は 1〜2000 の整数、秒は 1〜600 で省くと今の秒数。off は上限なし（数えるのは続ける）、default は既定"
			.. "（数と秒の両方）。次の判断から効く。出撃し直しても続き、テストプレイを止めれば消える。数は DumpTekiShutsugen",
		function(value, byo)
			local text = if type(value) == "string" then string.lower(value) else tostring(value)
			if text == "default" then
				hayasaOverride.jogenKazu = nil
				hayasaOverride.jogenByo = nil
				hayasaOverride.jogenOff = nil
			elseif text == "off" then
				hayasaOverride.jogenOff = true
			else
				local wanted = tonumber(value)
				if wanted == nil or wanted ~= math.floor(wanted) or wanted < 1 or wanted > 2000 then
					error(`数は 1〜2000 の整数か off・default で指定する（{tostring(value)}）`, 0)
				end
				hayasaOverride.jogenKazu = wanted
				hayasaOverride.jogenOff = nil
			end
			if byo ~= nil and text ~= "default" then
				local seconds = tonumber(byo)
				if seconds == nil or seconds < 1 or seconds > 600 then
					error(`秒は 1〜600 で指定する（{tostring(byo)}）`, 0)
				end
				hayasaOverride.jogenByo = seconds
			end
			local jogen = jogenParamsOf()
			local base = Config.GeninKotai.TekiShutsugenJogen
			local head = if jogen.Kazu == nil
				then `敵軍の個体を出す速さの上限を切った（{jogen.Byo} 秒の窓で数えるのは続ける）`
				else `敵軍の個体を出す速さの上限を、まとまりごとに {jogen.Byo} 秒に {jogen.Kazu} 体にした`
			return `{head}（既定 {base.Byo} 秒に {base.Kazu} 体）`
		end
	)

	DebugCommand.register(
		"DumpTekiShutsugen",
		"[reset]",
		"敵軍の個体を出す速さの上限（#481）の様子を JSON で返す。今の決まり（byo・kazu。kazu が無ければ上限なし・"
			.. "kazuDefault・byoDefault）と、数え始めてからの秒数（byo0）と、出撃メンバーのまとまりの印ごとに、"
			.. "メンバー（members）・出撃メンバー数（ninzu）・まとまりの上限（jogen。kazu × ninzu）・"
			.. "今の窓の中に出した敵軍の個体の数（mado）・その最大（madoSaidai）・数え始めてから出した数"
			.. "（ruikei）とその 60 秒あたり（per60）・まとまりの敵軍の部隊の今の個体の数（tekiKotai）とその最大"
			.. "（tekiKotaiSaidai）・上限で見送った判断の回数（jogenKai。Interval 秒ごと）と最後の判断で見送った数"
			.. "（miokuriSaigo）・最後の判断のまとまりの番号（group。DumpKotaiHaibun の group）。全体の敵軍の個体の数は"
			.. "DumpGeninKotai の totals・saidai。reset を付けると今から数え直す（上限を決める窓の記録は捨てない。"
			.. "DumpGeninKotai reset でも数え直す）。出撃したときと戦闘が終わったときは窓の記録も捨てる",
		function(value)
			if type(value) == "string" and string.lower(value) == "reset" then
				resetTekiShutsugen(false)
			end
			local now = os.clock()
			local jogen = jogenParamsOf()
			local byo0 = now - tekiShutsugen.since
			local indexOf: { [string]: number } = {}
			local tekiKotaiOf: { [string]: number } = {}
			local last = lastPlan
			if last then
				for index, group in last.plan.groups do
					local key = groupKey(group)
					indexOf[key] = index
					local count = 0
					for _, id in group.tekiButai do
						count += prune(id)
					end
					tekiKotaiOf[key] = count
				end
			end
			local groups = {}
			for key, tokei in tekiShutsugen.tokei do
				table.insert(groups, {
					members = tokei.members,
					-- まとまりの出撃メンバー数と、それを掛けたまとまりの上限（kazu × ninzu。#481）
					ninzu = #tokei.members,
					jogen = TekiShutsugenJogen.kazuOf(jogen, #tokei.members),
					group = indexOf[key],
					mado = TekiShutsugenJogen.countOf(tekiShutsugen.kiroku, tokei.members, now, jogen.Byo),
					madoSaidai = tokei.madoSaidai,
					ruikei = tokei.ruikei,
					per60 = if byo0 > 0 then round(tokei.ruikei / byo0 * 60) else nil,
					tekiKotai = tekiKotaiOf[key],
					tekiKotaiSaidai = tokei.tekiKotaiSaidai,
					jogenKai = tokei.jogenKai,
					miokuriSaigo = tokei.miokuriSaigo,
				})
			end
			table.sort(groups, function(a, b)
				return table.concat(a.members, "、") < table.concat(b.members, "、")
			end)
			return HttpService:JSONEncode({
				byo = jogen.Byo,
				kazu = jogen.Kazu,
				byoDefault = Config.GeninKotai.TekiShutsugenJogen.Byo,
				kazuDefault = Config.GeninKotai.TekiShutsugenJogen.Kazu,
				byo0 = round(byo0),
				tekiTotal = countOfGun("Tekigun"),
				groups = groups,
			})
		end
	)

	DebugCommand.register(
		"SetHojuTomeNokori",
		"<on|off|default>",
		"味方軍の部隊が枠の返却を求めている間（敵軍の補充を止めている間）も、味方軍の目標の分を残した枠の空きを敵軍へ出すかを"
			.. "替える（#203 の比べる設定。既定は Config.luau の GeninKotai 節の HojuTomeNokoriStage に書いたステージだけ on）。"
			.. "off は今までどおり、求めがある間は敵軍へ 1 体も出さない。次の判断から効く。default で既定に戻す。"
			.. "出撃し直しても続き、テストプレイを止めれば消える",
		function(value)
			local text = if type(value) == "string" then string.lower(value) else tostring(value)
			if text == "default" then
				hayasaOverride.tomeNokori = nil
			elseif text == "on" or text == "true" then
				hayasaOverride.tomeNokori = true
			elseif text == "off" or text == "false" then
				hayasaOverride.tomeNokori = false
			else
				error(`on・off・default で指定する（{tostring(value)}）`, 0)
			end
			local default = GeninKotai.tomeNokoriOf(StageService.getStage())
			return `補充を止めている間の枠の空きを、敵軍へ{if tomeNokoriOf()
				then "出す"
				else "出さない"}` .. `（今のステージの既定は{if default then "出す" else "出さない"}）`
		end
	)

	DebugCommand.register(
		"LogSpawn",
		"<true|false>",
		"実体化圏の下忍の個体を出した・部隊へ戻した・視界の中で見送った・倒れて部隊の兵数を減らした・交戦の損害で前線の個体を倒したことと、"
			.. "味方軍の部隊が敵軍の個体に枠の返却を求めた・求めを減らした・今出せないので取り下げた・取り消した（外した）こと、"
			.. "まとまりの敵軍の補充を止めた・再開したことを出力に出す（返却の求めと補充の停止は変わったときだけ）（確認用）",
		function(value)
			logEnabled = value == true or value == "true"
			return `実体化圏の下忍の出し入れの記録を{if logEnabled then "出す" else "止めた"}`
		end
	)

	DebugCommand.register(
		"DumpGeninKotai",
		"[reset]",
		"両軍の部隊ごとの軍・兵数・出している個体の数（kotai）・目標（target）・一番近い出撃メンバーまでの距離（distance）・"
			.. "最後の判断で数えたまとまりの番号（group。DumpKotaiHaibun の group）・味方軍の部隊が敵軍の個体に求めている"
			.. "枠の返却の数（request）・空待ちで視界の中にも出してよいか（karamachi）と、全体の個体の数（total）・上限（cap。"
			.. "窓口の SetMaxKotai で替えた値）と既定の上限（capDefault）・"
			.. "まとまりの取り分のうち味方軍に回す割合（mikataRate）・軍ごとの個体の数（totals）・空待ちの対策を使うか"
			.. "（karamachiEnabled）・拠点ごとの今の空待ちの秒数（karamachiNow）・この戦闘で一番長かった空待ちの秒数"
			.. "（karamachiLongest。今の空待ちを含む）・この戦闘で出した個体の数の位置の種類ごとの内訳（spawnedBy。Near は部隊の周り、"
			.. "Wide は輪の視界の外、Karamachi は空待ちの視界の中、Zoen は増援の部隊の視界の中（#181）、Michi は兵站の道の上、"
			.. "Kawari は代わりの全周（DumpHojuShutsugen））・この戦闘で部隊から見て"
			.. "落石の岩の向こうにいたので部隊へ戻した個体の数（iwaMukou。#99）・この戦闘で部隊へ戻した個体の理由ごとの数（modoshi。"
			.. "Mokuhyo 目標より多い・Reclaim 味方軍の枠を空ける・Heisu 兵数より多い・Kieta 部隊がいない・Mukou 岩の向こう）と、そのうち"
			.. "将へ走る増援の部隊の個体（zoenModoshi）・戻した個体のうち部隊 ID を別の軍が使い直していたのでダメージを新しい部隊へ"
			.. "足さなかった数（hikitsugiNashi。#82）・空いた枠を増援へ先に回すか（zoenWaku。#181）を JSON で返す。部隊ごとの zoen は、"
			.. "将へ走る増援の部隊の向かう上忍、kishu は最後の判断で奇襲の戦いの間の伏兵部隊として目標と出す順を先にし、味方軍なら"
			.. "共用枠を使ったか（#181 の PM判断 2026-10-24 09:52 の見直し条件）。saidai は、出撃してから（か reset の後）の個体の数の"
			.. "最大（total 合計・Mikatagun・Tekigun。それぞれ別の時刻の最大）と、数え始めてからの秒数（byo）・合計が最大になった"
			.. "秒数（totalByo）で、reset を付けると今の数から数え直す（#203）。maxPerTick は 1回の判断で出す個体の上限"
			.. "（maxPerTickDefault は今のステージの既定）、tomeNokori は補充を止めている間も枠の空きを敵軍へ出すか"
			.. "（tomeNokoriDefault は今のステージの既定）",
		function(value)
			if type(value) == "string" and string.lower(value) == "reset" then
				resetSaidai()
				updateSaidai()
				resetTekiShutsugen(false)
			end
			local last = lastPlan
			local list = {}
			for _, butai in ButaiService.list() do
				local distance = if last then last.plan.distances[butai.id] else nil
				local target: number? = nil
				if last then
					target = if butai.gun == "Mikatagun"
						then last.plan.mikataTargets[butai.id]
						else last.teki.targets[butai.id]
				end
				table.insert(list, {
					id = butai.id,
					gun = butai.gun,
					heisu = butai.heisu,
					kotai = prune(butai.id),
					target = target,
					distance = if distance then math.round(distance) else nil,
					group = if last then last.plan.groupOf[butai.id] else nil,
					request = if butai.gun == "Mikatagun" then requests.counts[butai.id] or 0 else nil,
					karamachi = if karamachiButai[butai.id] then true else nil,
					fukuhei = butai.fukuhei,
					-- 将へ走る増援の部隊なら、向かう上忍の ID（#181）
					zoen = ButaiService.zoenOf(butai.id),
					-- 最後の判断で奇襲の戦いの間の伏兵部隊として先にしたか（#181・#113 の共用枠）
					kishu = if last and last.plan.kishu[butai.id] then true else nil,
				})
			end
			table.sort(list, function(a, b)
				if a.gun ~= b.gun then
					return a.gun < b.gun
				end
				return a.id < b.id
			end)
			local now = os.clock()
			local karamachiNow: { [string]: number } = {}
			local karamachiMost: { [string]: number } = {}
			for id, seconds in karamachiLongest do
				karamachiMost[id] = round(seconds)
			end
			for id, start in karamachiSince do
				local seconds = now - start - (karamachiSakanobori[id] or 0)
				karamachiNow[id] = round(seconds)
				karamachiMost[id] = math.max(karamachiMost[id] or 0, round(seconds))
			end
			return HttpService:JSONEncode({
				enabled = enabled,
				cap = capOf(),
				capDefault = GeninKotai.capOf(StageService.getStage(), touchAriOf()),
				-- 端末の倍率を掛ける前の上限と、出撃メンバーにタッチの端末がいるか、掛ける倍率（#204）
				capMoto = GeninKotai.maxKotaiOf(StageService.getStage()),
				touch = touchAriOf(),
				touchBairitsu = Config.GeninKotai.TouchBairitsu,
				mikataRate = mikataRateOf(),
				total = totalCount(),
				totals = { Mikatagun = countOfGun("Mikatagun"), Tekigun = countOfGun("Tekigun") },
				saidai = {
					total = saidai.total,
					Mikatagun = saidai.Mikatagun,
					Tekigun = saidai.Tekigun,
					byo = round(now - saidai.since),
					totalByo = round(saidai.at - saidai.since),
				},
				maxPerTick = perTickOf(),
				maxPerTickDefault = GeninKotai.maxPerTickOf(StageService.getStage()),
				tomeNokori = tomeNokoriOf(),
				tomeNokoriDefault = GeninKotai.tomeNokoriOf(StageService.getStage()),
				karamachiEnabled = karamachiEnabled,
				karamachiNow = karamachiNow,
				karamachiLongest = karamachiMost,
				spawnedBy = spawnedBy,
				iwaMukou = iwaMukouModoshi,
				modoshi = modoshiBy,
				zoenModoshi = zoenModoshiBy,
				hikitsugiNashi = hikitsugiNashi,
				zoenWaku = zoenWakuEnabled,
				butai = list,
			})
		end
	)

	DebugCommand.register(
		"DumpKotaiHaibun",
		"",
		"実体化圏の下忍の個体の枠を、最後の判断で出撃メンバーのまとまりに分けた結果を JSON で返す。まとまりごとに、"
			.. "番号（group）・メンバー（members）・人数の比の取り分（share）・味方軍の上限（mikataCap。share × mikataRate の切り捨て）・"
			.. "そのうち増援・奇襲中の伏兵の部隊だけが使える共用枠（kyoyo。#181 の PM判断 2026-10-24 09:52 の見直し条件）・"
			.. "近くの部隊の兵数（mikataHeisu・tekiHeisu と、そのうち増援・奇襲中の伏兵の味方軍の部隊の yusenHeisu）・需要（demand。"
			.. "tekiHeisu + min(p + min(mikataHeisu − p, mikataCap − kyoyo), mikataCap) + 計画のときのはみ出し。p は先取りの上限"
			.. "min(yusenHeisu, kyoyo) で、kyoyo 0 なら yusenHeisu）・枠（quota）・"
			.. "味方軍の目標（mikataTarget）・そのうち増援・奇襲中の伏兵の部隊へ先に分けた数（sakidori。p まで。#181・#113 の"
			.. "PM判断 2026-10-24 11:52）・増援・奇襲中の伏兵でない味方軍の部隊の目標の合計（hokaTarget。mikataCap − kyoyo まで）と"
			.. "出ている数（hokaKotai）・増援・奇襲中の伏兵の部隊ごとの理由（Zoen・Kishu）・兵数・目標・目標のうちの先取り（sakidori）・"
			.. "出ている数（kyoyoButai）・使われていない共用枠（kyoyo − sakidori）のうち、目標より多く出ている味方軍の個体が埋めている数"
			.. "（hamidashi。今の出ている数で数える。#181 の PM判断 2026-10-24 15:45）と味方軍の予算の上限（mikataWaku。"
			.. "mikataTarget + hamidashi。mikataWaku − mikataKotai が味方軍の空き）・"
			.. "味方軍が押さえている数（held）・敵軍の枠（tekiQuota。quota − held）・"
			.. "返却の求めの合計（request）・敵軍の補充を止めているか（tekiHojuStopped）・出している個体の数（kotai・"
			.. "mikataKotai・tekiKotai）・部隊（mikataButai・tekiButai）と、上限（cap。窓口の SetMaxKotai で替えた値）・共用枠の決まり"
			.. "（kyoyoSettei。窓口の SetKyoyoWaku）",
		function()
			local last = lastPlan
			if not last then
				return if enabled
					then "まだ出し入れを決めていない（戦闘のフェーズでない）"
					else "出し入れを止めている（SetSpawning false）"
			end
			local groups = {}
			for index, group in last.plan.groups do
				local mikataKotai, tekiKotai, request = 0, 0, 0
				for _, id in group.mikataButai do
					mikataKotai += prune(id)
					request += requests.counts[id] or 0
				end
				for _, id in group.tekiButai do
					tekiKotai += prune(id)
				end
				local kyoyo = kyoyoYosuOf(last.plan, index) or {}
				table.insert(groups, {
					group = index,
					members = group.members,
					share = group.share,
					mikataCap = group.mikataCap,
					kyoyo = group.kyoyo,
					mikataHeisu = group.mikataHeisu,
					tekiHeisu = group.tekiHeisu,
					yusenHeisu = group.yusenHeisu,
					demand = group.demand,
					quota = group.quota,
					mikataTarget = group.mikataTarget,
					sakidori = group.sakidori,
					hokaTarget = kyoyo.hokaTarget,
					hokaKotai = kyoyo.hokaKotai,
					kyoyoButai = kyoyo.kyoyoButai,
					hamidashi = kyoyo.hamidashi,
					mikataWaku = kyoyo.mikataWaku,
					held = last.teki.held[index],
					tekiQuota = last.teki.quotas[index],
					request = request,
					tekiHojuStopped = last.stopped[index],
					kotai = mikataKotai + tekiKotai,
					mikataKotai = mikataKotai,
					tekiKotai = tekiKotai,
					mikataButai = group.mikataButai,
					tekiButai = group.tekiButai,
				})
			end
			return HttpService:JSONEncode({
				enabled = enabled,
				cap = capOf(),
				mikataRate = mikataRateOf(),
				kyoyoSettei = kyoyoSetteiOf(),
				total = totalCount(),
				groups = groups,
			})
		end
	)

	DebugCommand.register(
		"DumpKosenKotai",
		"",
		"交戦中の組ごとに、両部隊の部隊 ID・軍・兵数・交戦の相手の部隊の一覧（aiteList。相手がいくつもある部隊は、どの組の行にも"
			.. "同じ値で出る）・出している個体の数（kotai）・個体戦の様子（kotaiList。個体の名前、"
			.. "攻めている相手の個体 aite とその部隊 aiteButai、相手までの距離 distance、攻撃が届く距離か todoku、狙っているプレイヤー player、"
			.. "体力 tairyoku）・出ている個体の体力の平均（tairyokuHeikin）とどちらでもない個体の体力の平均（hokaHeikin）・"
			.. "相手を持つ個体の数（kirikomi。加勢は数えない）・加勢する個体の数（kasei。#645。kotaiList の aite には加勢の相手も入り、"
			.. "その個体に kasei を添える）・プレイヤーを狙う数（player）・どちらでもない数（hoka）・交戦を始めたときの兵数（kaishi）・"
			.. "交戦の損害の合計（songai）とその内訳（交戦の計算の損害 shukei・個体戦で倒された数 kotaisen）・それ以外の減り"
			.. "（sonota = kaishi − heisu − songai。プレイヤーの撃破など）・計算の担当の兵数（tanto。相手の部隊に出ている個体がいれば、出ていない兵の数。#644）・"
			.. "交戦の計算の損害で倒れさせた数（taoshita）と倒さなかった数（fusoku）・倒れさせた個体が受けていたダメージの割合の和"
			.. "（hikitsugi。交戦の計算の端数に足した分）・今の個体戦の1撃のダメージ（ichigeki。"
			.. "Zensen 節の軍の強さと支配エリア・士気の差の倍率と、控えの倍率 Kotaisen.hikaeBai（#645）込み）と体力の満ちた下忍を倒す1撃の回数（kaisu）・"
			.. "互いに狙い合う個体の数（sogo）・控え（相手もプレイヤーも持たない個体）を追っている個体の数（oikake）・"
			.. "狙われている控えの数（nerawareHoka）と、この交戦で自分を狙う相手に応戦した回数（osen）・生きている相手を替えた回数（kae）・"
			.. "相手を持つ時間（kirikomiByo）とそのうち控えを追う時間（oikakeByo）・互いに狙い合う時間（sogoByo）・"
			.. "攻撃が届く距離にいる時間（todokuByo。どれも個体の数 × 秒）を JSON で返す。kotaiList の個体には、"
			.. "狙われている数（nerawareta）・互いに狙い合うか（sogo）・控えを追っているか（oikake）を添える",
		function()
			local result = {}
			for _, kumi in ButaiService.kumiList() do
				local first, second = ButaiService.get(kumi.a), ButaiService.get(kumi.b)
				if not first or not second then
					continue
				end
				-- 組の中の順は部隊 ID の順
				if second.id < first.id then
					first, second = second, first
				end
				table.insert(result, { butai = { describeKosen(first, second), describeKosen(second, first) } })
			end
			return HttpService:JSONEncode({ kosen = result })
		end
	)

	DebugCommand.register(
		"SetZoenWaku",
		"<true|false>",
		"空いた枠を近くの増援の部隊へ先に回すか（#181 の PM判断 2026-10-23 17:45。増援の部隊の目標をまとまりの中で先に兵数まで分けて"
			.. "（味方軍は共用枠のあるまとまりでは共用枠の数まで。SetKyoyoWaku）出す順も先にし、目標より多い個体を戻すときは走っている増援の個体を後に見て、味方軍の増援の部隊が枠の返却を求める"
			.. "「今出せるか」に視界の中の煙玉の位置を数える）を切り替える。false で前の決まりと比べる。次の出し入れの判断から効き、"
			.. "出撃し直しても続き、テストプレイを止めれば消える（比べる確認用）",
		function(value)
			zoenWakuEnabled = value == true or value == "true" or value == "on"
			local state = if zoenWakuEnabled then "使う" else "止めた（前の決まり）"
			return `空いた枠を近くの増援の部隊へ先に回すのを{state}`
		end
	)

	DebugCommand.register(
		"SetKyoyoWaku",
		"<数|off|default> [割合]",
		"まとまりの味方軍の枠のうち、将へ走る増援の部隊と奇襲の戦いの間の伏兵部隊だけが使える共用枠（#181 の PM判断 2026-10-24 09:52 の"
			.. "見直し条件。Config.luau の GeninKotai 節の KyoyoWaku・KyoyoWariai。まとまりごとに min(数, floor(味方軍の上限 × 割合))。"
			.. "ほかの味方軍の部隊の目標の合計は味方軍の上限 − 共用枠まで。増援・伏兵の部隊が先に取るのは合わせて共用枠の数まで）を"
			.. "替える。数は 0〜"
			.. `{MAX_KOTAI_LIMIT} の整数、割合は 0〜1（省くと今の割合）。0 なら共用枠は無く、奇襲の戦いの間の伏兵の部隊の目標を先に兵数まで`
			.. "分けて出す順も先にすることだけを使う。off で共用枠の前の配分（共用枠 0・伏兵を先にしない。増援を先にするかは SetZoenWaku のまま）、"
			.. "default で既定に戻す。次の出し入れの判断から効き、出撃し直しても続き、テストプレイを止めれば消える（比べる確認用）",
		function(value, rate)
			local text = if type(value) == "string" then string.lower(value) else nil
			if text == "off" then
				kyoyoEnabled = false
			elseif text == "default" then
				kyoyoEnabled = true
				kyoyoOverride = nil
			else
				local waku = tonumber(value)
				if waku == nil or waku ~= math.floor(waku) or waku < 0 or waku > MAX_KOTAI_LIMIT then
					error(
						`数は 0〜{MAX_KOTAI_LIMIT} の整数か off・default で指定する（{tostring(value)}）`,
						0
					)
				end
				local current = kyoyoOverride
				local wariai = if rate == nil
					then (if current then current.wariai else Config.GeninKotai.KyoyoWariai)
					else tonumber(rate)
				if wariai == nil or wariai < 0 or wariai > 1 then
					error(`割合は 0〜1 で指定する（{tostring(rate)}）`, 0)
				end
				kyoyoEnabled = true
				kyoyoOverride = { waku = waku, wariai = wariai }
			end
			local when = if StageService.getPhase() == "Battle"
				then "今の出撃の次の出し入れの判断から効く"
				else "次の出撃から効く（今は戦闘のフェーズでない）"
			if not kyoyoEnabled then
				local zoen = if zoenWakuEnabled then "使う" else "止めている"
				return "共用枠を止めた（共用枠 0、奇襲の戦いの間の伏兵を先にしない。増援を先にするのは SetZoenWaku のまま"
					.. `{zoen}）。{when}`
			end
			local kyoyo = kyoyoOf()
			local default = `既定 {Config.GeninKotai.KyoyoWaku}・{Config.GeninKotai.KyoyoWariai}`
			local head = if kyoyoOverride == nil
				then `共用枠を既定の {kyoyo.waku} まで（味方軍の枠の {kyoyo.wariai} まで）に戻した`
				else `共用枠を {kyoyo.waku} まで（味方軍の枠の {kyoyo.wariai} まで）にした（{default}）`
			return `{head}。上限 {capOf()} で {kyoyoKazuOf(capOf(), kyoyo)}。{when}`
		end
	)

	DebugCommand.register(
		"SetHeitanHoju",
		"<on|off|default> [扇の度] [広げる度]",
		"敵将の戦闘の個体（敵将の部隊でメンバーが SentoKyori の内）と増援の部隊の個体を、兵站の側から出すか（#181 の PM判断 2026-11-01 17:04。"
			.. "Config.luau の HeitanHoju 節）を切り替える。off で今までの全周と比べる。扇の度は兵站の側の扇の中心から左右それぞれの角度、"
			.. "広げる度は扇が視界の中のときに広げる角度（省くと今の値）。切り替えると DumpHojuShutsugen の記録を数え直す。次の出し入れの判断から"
			.. "効き、出撃し直しても続き、テストプレイを止めれば消える（比べる確認用）",
		function(value, ougi, yoko)
			local text = if type(value) == "string" then string.lower(value) else value
			if text == "default" then
				heitanParams = Config.HeitanHoju
			else
				if
					text ~= true
					and text ~= false
					and text ~= "on"
					and text ~= "off"
					and text ~= "true"
					and text ~= "false"
				then
					error(`on・off・default で指定する（{tostring(value)}）`, 0)
				end
				local ougiKakudo = if ougi == nil then heitanParams.OugiKakudo else tonumber(ougi)
				local yokoKakudo = if yoko == nil then heitanParams.YokoKakudo else tonumber(yoko)
				if
					ougiKakudo == nil
					or yokoKakudo == nil
					or ougiKakudo <= 0
					or ougiKakudo > yokoKakudo
					or yokoKakudo > 180
				then
					error(
						`角度は 0 < 扇 ≤ 広げる ≤ 180 で指定する（{tostring(ougi)}、{tostring(yoko)}）`,
						0
					)
				end
				local params = table.clone(Config.HeitanHoju)
				params.Enabled = text == true or text == "on" or text == "true"
				params.OugiKakudo = ougiKakudo
				params.YokoKakudo = yokoKakudo
				heitanParams = params
			end
			heitanKiroku = HeitanHoju.newKiroku()
			heitanStartedAt = os.clock()
			local state = if heitanParams.Enabled
				then `兵站の側から出す（扇 {heitanParams.OugiKakudo} 度・広げる {heitanParams.YokoKakudo} 度）`
				else "今までの全周に出す"
			return `敵将の戦闘の個体を{state}。記録を数え直した`
		end
	)

	DebugCommand.register(
		"SetShubiChirasu",
		"<on|off|default>",
		"両軍の拠点の守備の個体を、中央と四隅から 2〜3 体のかたまりで出すか（on。#631。Config.luau の ShubiChuo 節の Chirasu）、中央だけから"
			.. "出すか（off。#482）を切り替える。DumpHojuShutsugen の記録を数え直す。次の出し入れの判断から効き、テストプレイを止めれば消える"
			.. "（比べる確認用）",
		function(value)
			local text = string.lower(tostring(value))
			if text ~= "on" and text ~= "off" and text ~= "default" then
				error(`on・off・default で指定する（{tostring(value)}）`, 0)
			end
			chirasu.yuko = if text == "default" then Config.ShubiChuo.Chirasu else text == "on"
			chirasu.machi = 0
			table.clear(chuoYoyaku)
			heitanKiroku = HeitanHoju.newKiroku()
			heitanStartedAt = os.clock()
			return `拠点の守備の個体を{if chirasu.yuko
				then "中央と四隅からかたまりで"
				else "中央だけから"}出す。記録を数え直した`
		end
	)

	DebugCommand.register(
		"DumpHojuShutsugen",
		"[件数]",
		"この戦闘で出した個体の出どころを JSON で返す（#181 の PM判断 2026-11-01 17:04）。分類（bunrui）は Sho 敵将の戦闘・Zoen 増援の部隊・"
			.. "Tsujo 通常の個体化・Shubi 拠点の守備・Hoka 将を失った部隊など・Mikata 味方軍。候補（koho）は Ougi 兵站の側の扇・Yoko 扇の外側・"
			.. "Michi 兵站の道の上・Kemuri 扇の中の煙玉・Kawari 代わりの全周・Zenshu 今までの全周・Chuo 拠点の中央と四隅（#482 #631。拠点の守備）。"
			.. "分類ごとの出した位置の種類の数（kind）・候補の"
			.. "数（koho）・将から見た側の数（gawa。Heitan 扇の中・Yoko 横・Hantai 反対）・出す位置が無くて見送った数（miokuri。判断ごとに足す）と、"
			.. "将ごとの兵站の道（michi。終わりの拠点 kyoten・向きの方位 hoi・道のり nagasa）、両軍の拠点ごとの守備を出す場所（chuo。番号 ban は 1 が"
			.. "中央・2〜5 が四隅、点 x・z、拠点の中央からの距離 zure。中央に歩ける点が無ければ空）・散らしているか（chirasu）・1 体だけの"
			.. "不足で待った判断の回数（machi）、敵軍の個体の最後の件数（省くと 30。古い順）"
			.. "（kiroku）を出す。個体は、記録を始めてからの秒 byo・部隊 butai・将 sho・分類 bunrui・種類 kind・候補 koho・道の終わりの拠点 michi・"
			.. "道の上の候補の道のり michinori・将から見た方位 hoi（北から時計回りの度）・兵站の側の向きとの差 sa（度。0 が兵站の側）・側 gawa・"
			.. "部隊の位置からの距離 kyori・拠点の守備を出す場所から出した個体は拠点 kyoten・場所の番号 basho・拠点の中央からの距離 chuoKyori・"
			.. "一番近いメンバーからの距離 playerKyori・そのカメラの向きとの差 kamera（度。180 が真後ろ）・出したときに"
			.. "視界にかかっていたか mie と、今も生きていれば今の様子 ima（出てからの秒 byo・自分の部隊の位置までの距離 butaiKyori・メンバーまでの"
			.. "距離 playerKyori。詰まりを読む）",
		function(kensu)
			local list = heitanKiroku.list
			local count = math.clamp(math.floor(tonumber(kensu) or 30), 0, #list)
			local now = os.clock()
			local watchers = watchersOf()
			local items = {}
			for index = #list - count + 1, #list do
				local item = table.clone(list[index]) :: { [string]: any }
				local karada = item.karada
				item.karada = nil
				if karada and EnemyService.isAlive(karada.model) and EnemyService.useOf(karada.model) == karada.use then
					local position = EnemyService.positionOf(karada.model)
					local butaiId = EnemyService.butaiOf(karada.model)
					local butai = if butaiId then ButaiService.get(butaiId) else nil
					if position then
						item.ima = {
							byo = round(now - heitanStartedAt - item.byo),
							butaiKyori = if butai
								then round(Butai.distance(butai.position, { x = position.X, z = position.Z }))
								else nil,
							playerKyori = if #watchers > 0 then round(nearestDistance(position, watchers)) else nil,
						}
					end
				end
				table.insert(items, item)
			end
			-- 守備を出す場所（#482 #631 #644）。両軍の拠点ごとの、中央と四隅の歩ける点と、拠点の中央（目印の中心）からの距離 zure。
			-- まだ探していない拠点もここで探す
			local chuoBounds = battleBounds()
			if chuoBounds then
				for _, state in KyotenService.list() do
					chuoTenOf(state.id, chuoBounds)
				end
			end
			local chuoDump: { [string]: any } = {}
			for kyotenId, basho in chuoTen do
				local center = KyotenService.positionOf(kyotenId)
				local bashoDump = {}
				for _, item in basho or {} do
					local ten = item.ten
					table.insert(bashoDump, {
						ban = item.ban,
						x = round(ten.X),
						z = round(ten.Z),
						zure = if center
							then round(ShubiChuo.kyoriOf({ x = center.X, z = center.Z }, { x = ten.X, z = ten.Z }))
							else nil,
					})
				end
				chuoDump[kyotenId] = bashoDump
			end
			local michi: { [string]: any } = {}
			for joninId, cached in heitanMichi do
				local shoMichi = cached.michi
				if shoMichi then
					local points = shoMichi.points
					local ten = HeitanHoju.tenOf(points, heitanParams.MukiKyori) or points[#points]
					local nagasa = 0
					for index = 1, #points - 1 do
						nagasa += Butai.distance(points[index], points[index + 1])
					end
					michi[joninId] = {
						kyoten = shoMichi.kyoten,
						hoi = math.round(HeitanHoju.hoiOf(points[1], ten)),
						nagasa = round(nagasa),
					}
				end
			end
			return HttpService:JSONEncode({
				enabled = heitanParams.Enabled,
				ougiKakudo = heitanParams.OugiKakudo,
				yokoKakudo = heitanParams.YokoKakudo,
				byo = round(now - heitanStartedAt),
				kind = heitanKiroku.kind,
				koho = heitanKiroku.koho,
				gawa = heitanKiroku.gawa,
				miokuri = heitanKiroku.miokuri,
				michi = michi,
				chuo = chuoDump,
				chirasu = chirasu.yuko,
				machi = chirasu.machi,
				kiroku = items,
			})
		end
	)

	DebugCommand.register(
		"DumpZoenWaku",
		"",
		"将へ走る増援の部隊ごとの個体の枠（#181 の PM判断 2026-10-23 17:45 の確認用）を JSON で返す。増援の部隊（zoen）ごとに、部隊 ID・"
			.. "軍・向かう上忍（jonin）・兵数・最後の判断の目標（target）・出している個体の数（kotai）・一番近い出撃メンバーまでの距離"
			.. "（kyori）・データの位置が出撃メンバーの視界にかかるか（shikai）・まとまりの番号（group）・まとまりの空き（matomariAki。"
			.. "枠 − まとまりの出ている数）・味方軍の空き（mikataAki。味方軍の目標の合計 + はみ出し − まとまりの味方軍の出ている数。"
			.. "味方軍だけ。#181 の PM判断 2026-10-24 15:45）・"
			.. "枠の返却の求め（request。味方軍だけ）・足りない理由の手がかり（riyu。Taru 足りている・Mokuhyo0 目標 0・Zentai 全体の上限・"
			.. "Matomari まとまりの枠・Mikata 味方軍の枠・Dasenai 枠は空いているのに出ていない）と、全体の空き（zentaiAki。上限 − 出ている"
			.. "総数）・上限（cap）・軍ごとの個体の数（totals）・この戦闘で部隊へ戻した個体の理由ごとの数（modoshi）とそのうち増援の個体"
			.. "（zoenModoshi）・出撃メンバーのカメラ（kamera。名前・出どころ・水平の向き look と方位角 hoi。-Z を 0、+X を 90）・空いた枠を"
			.. "増援へ先に回すか（zoenWaku）と、味方軍の増援の部隊ごとのまとまりの共用枠の数（kyoyo）・増援・奇襲中の伏兵でない味方軍の"
			.. "部隊の出ている数（hokaKotai。#181 の PM判断 2026-10-24 09:52 の見直し条件）・はみ出し（hamidashi。使われていない共用枠を"
			.. "目標より多く出ている味方軍の個体が埋めている数。#181 の PM判断 2026-10-24 15:45）・共用枠の決まり（kyoyoSettei。窓口の"
			.. "SetKyoyoWaku）",
		function()
			local last = lastPlan
			local cap = capOf()
			local total = totalCount()
			local zentaiAki = cap - total
			local zoenList = {}
			for _, butai in ButaiService.list() do
				local jonin = ButaiService.zoenOf(butai.id)
				if jonin then
					local kotaiCount = prune(butai.id)
					local waku = wakuYosuOf(butai, kotaiCount, zentaiAki)
					local x, z = butai.position.x, butai.position.z
					local groundY = Ground.heightAt(x, z)
					local distance = if last then last.plan.distances[butai.id] else nil
					local kyoyo = if last and waku.group then kyoyoYosuOf(last.plan, waku.group) else nil
					table.insert(zoenList, {
						id = butai.id,
						gun = butai.gun,
						jonin = jonin,
						heisu = butai.heisu,
						target = waku.target,
						kotai = kotaiCount,
						kyori = if distance then math.round(distance) else nil,
						shikai = if groundY then seenByAnyone(Vector3.new(x, groundY + BODY_CENTER_HEIGHT, z)) else nil,
						group = waku.group,
						matomariAki = waku.matomariAki,
						mikataAki = waku.mikataAki,
						request = if butai.gun == "Mikatagun" then requests.counts[butai.id] or 0 else nil,
						riyu = waku.riyu,
						kyoyo = if kyoyo and butai.gun == "Mikatagun" then kyoyo.kyoyo else nil,
						hokaKotai = if kyoyo and butai.gun == "Mikatagun" then kyoyo.hokaKotai else nil,
						hamidashi = if kyoyo and butai.gun == "Mikatagun" then kyoyo.hamidashi else nil,
					})
				end
			end
			table.sort(zoenList, function(a, b)
				return a.id < b.id
			end)
			local kamera = {}
			for _, member in StageService.getMembers() do
				local view, source = CameraViewService.viewOf(member)
				if view then
					local lx, lz = view.look.x, view.look.z
					table.insert(kamera, {
						name = member.Name,
						source = source,
						look = { math.round(lx * 100) / 100, math.round(lz * 100) / 100 },
						hoi = if lx * lx + lz * lz > 1e-6 then math.round(math.deg(math.atan2(lx, -lz)) % 360) else nil,
					})
				end
			end
			return HttpService:JSONEncode({
				zoenWaku = zoenWakuEnabled,
				kyoyoSettei = kyoyoSetteiOf(),
				cap = cap,
				total = total,
				zentaiAki = zentaiAki,
				totals = { Mikatagun = countOfGun("Mikatagun"), Tekigun = countOfGun("Tekigun") },
				modoshi = modoshiBy,
				zoenModoshi = zoenModoshiBy,
				kamera = kamera,
				zoen = zoenList,
			})
		end
	)

	DebugCommand.register(
		"DumpNarabi",
		"",
		"個体の並び方（#356。ButaiService.setNarabi）か枠の優先（setWakuSaki）のある部隊を JSON で返す。部隊ごとに、部隊 ID・軍 gun・"
			.. "兵数 heisu・出ている個体の数 kotai・最後の判断の目標 mokuhyo・枠の優先 saki・並び方 narabi（shurui・中心にする相手 jonin・"
			.. "半径 hankei・席の数 kazu）・中心の今の位置 chushin（相手がいない・倒れている間は無い）・埋まっている席の数 seki・"
			.. "席の個体ごとの中心からの距離 kyori（席の番号の順。戦う相手がいない個体は半径とほぼ同じ）と、欄を外した後も席を"
			.. "覚えている部隊の数 nokori（次の判断で 0 になる）",
		function()
			local list = {}
			for _, butai in ButaiService.list() do
				local narabi = ButaiService.narabiOf(butai.id)
				local saki = ButaiService.wakuSakiOf(butai.id)
				if not narabi and not saki then
					continue
				end
				local last = lastPlan
				local mokuhyo = 0
				if last then
					mokuhyo = if butai.gun == "Mikatagun"
						then last.plan.mikataTargets[butai.id] or 0
						else last.teki.targets[butai.id] or 0
				end
				local chushin = if narabi then narabiChushinOf(narabi) else nil
				local umatta = 0
				local kyori: { number } = {}
				local ima = kotai[butai.id] or {}
				for index = 1, if narabi then KotaiNarabi.kazuOf(narabi) else 0 do
					local model = (narabiSeki[butai.id] or {})[index]
					local position = if model and table.find(ima, model) then EnemyService.positionOf(model) else nil
					if position then
						umatta += 1
						if chushin then
							local dx, dz = position.X - chushin.x, position.Z - chushin.z
							table.insert(kyori, round(math.sqrt(dx * dx + dz * dz)))
						end
					end
				end
				table.insert(list, {
					id = butai.id,
					gun = butai.gun,
					heisu = butai.heisu,
					kotai = prune(butai.id),
					mokuhyo = mokuhyo,
					saki = saki,
					narabi = if narabi
						then { shurui = narabi.shurui, jonin = narabi.jonin, hankei = narabi.hankei, kazu = narabi.kazu }
						else nil,
					chushin = if chushin then { x = round(chushin.x), z = round(chushin.z) } else nil,
					seki = umatta,
					kyori = kyori,
				})
			end
			local nokori = 0
			for id in narabiSeki do
				if not ButaiService.narabiOf(id) then
					nokori += 1
				end
			end
			return HttpService:JSONEncode({ butai = list, nokori = nokori })
		end
	)

	DebugCommand.register(
		"SetKosenAggro",
		"<true|false>",
		"交戦中の部隊の敵軍の個体が、近く（Config.luau の Zensen 節の AggroRange）のプレイヤーを狙うかを切り替える。"
			.. "止めると、個体戦の攻撃がプレイヤーに当たらないことを、攻撃トークンの攻撃と分けて確かめられる（確認用）",
		function(value)
			local aggro = value == true or value == "true"
			EnemyService.setKosenAggro(aggro)
			local result = if aggro then "再開した" else "止めた"
			return `交戦中の敵軍の個体がプレイヤーを狙うのを{result}`
		end
	)
end

function GeninKotaiService.start()
	-- 戦う相手がいない個体は、部隊の位置の周りへ戻る。部隊の周りの自分の位置（Spread の円）がその軍を止める落石の岩の並びに
	-- かかるときは、かからない所まで部隊の側へ寄せた位置の周りへ戻る（RakusekiService.modoriOf。#99。岩の面へ寄り集まらない）
	EnemyService.setHomeProvider(function(butaiId: string): Vector3?
		local butai = ButaiService.get(butaiId)
		if not butai then
			return nil
		end
		local x, z = RakusekiService.modoriOf(butai.gun, butai.position.x, butai.position.z)
		return Vector3.new(x, 0, z)
	end)

	-- 将へ走る増援の部隊の個体は、合流するまで両軍ともプレイヤーも個体戦の相手も狙わず、部隊について将へ走る（#181）
	EnemyService.setZoenProvider(function(butaiId: string): boolean
		return Zoen.neraiOsaeOf(ButaiService.zoenOf(butaiId), zoenYusenEnabled)
	end)

	-- 交戦中の部隊の個体は、交戦の相手の部隊の個体と個体戦をする（交戦が決着したら、部隊について歩く動きに戻る）。
	-- 1回の攻撃のダメージは、個体どうしの1撃の軍の強さ（Zensen 節の GunStrength）と、交戦の押す力と同じ支配エリア・士気の差の
	-- 倍率と、控えの倍率（Kotaisen.hikaeBai。#645）を掛けたもの
	EnemyService.setKosenProvider(function(butaiId: string): EnemyService.KosenInfo?
		local butai = ButaiService.get(butaiId)
		if not butai then
			return nil
		end
		-- 相手の部隊は同時にいくつもある（#89 の PM判断 2026-10-22 18:41）。士気の差の補正は相手ごとに違う
		local damages: { [string]: number } = {}
		local found = false
		for _, aiteId in ButaiService.aiteListOf(butaiId) do
			local aite = ButaiService.get(aiteId)
			if aite then
				damages[aite.id] = ichigekiOf(butai, aite)
				found = true
			end
		end
		return if found then { aite = damages } else nil
	end)

	-- 交戦の計算は、個体戦の相手を持つ個体を入れない（同じ兵を二重に減らさない）。損害は出ていない兵から先に受ける
	ButaiService.setKotaiProvider(function(butaiId: string): Kotaisen.Kotai
		local butai = ButaiService.get(butaiId)
		local count = prune(butaiId)
		if count == 0 or not butai or kotaiGun[butaiId] ~= butai.gun then
			return { deteiru = 0, kirikomi = 0 }
		end
		return { deteiru = count, kirikomi = math.min(EnemyService.kirikomiCountOf(butaiId), count) }
	end)

	-- 交戦の計算の損害を出ていない兵で受けきれなければ、その部隊の相手を持たない個体を同じ数だけ倒れさせる
	ButaiService.addKosenLostListener(onKosenLost)
	-- 窓口の DumpKyoten に、拠点の守備の部隊の個体の様子を渡す（#134。帳簿の守備と実体の数・出現の位置・枠不足を分けて読む）
	KyotenService.setJittaiProvider(GeninKotaiService.jittaiOf)
	-- 守備が 0 になって補充した拠点は、次の判断で補充の待ちも空待ちに数える（#134。補充の待ちと空待ちを重ねない）
	KyotenService.hojuDone:Connect(
		function(
			kyotenId: string,
			_butaiId: string,
			amount: number,
			_want: number,
			_kind: string,
			_created: boolean,
			shubiMae: number,
			_butaiMae: number,
			machiByo: number?
		)
			if amount <= 0 or shubiMae > 0 or StageService.getPhase() ~= "Battle" then
				return
			end
			if karamachiEnabled then
				karamachiHoju[kyotenId] = { at = os.clock(), machi = math.max(machiByo or 0, 0) }
			end
			-- 範囲の中に出撃メンバーがいれば、補充した兵の個体を次の判断を待たずに出す
			for _, member in StageService.getMembers() do
				local character = member.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and KyotenService.contains(kyotenId, { x = root.Position.X, z = root.Position.Z }) then
					hayameru = true
					break
				end
			end
		end
	)
	-- 制圧で敗走した部隊の個体は、黙って消さずに拠点の中心から外へ吹き飛ばして消す（#637 の PM判断 2026-12-25。倒れたことにしない
	-- のは今までどおり）。知らせが来た時には敗走した部隊はもういないので、いない部隊の個体のうち拠点の近くの体を飛ばす
	KyotenService.seiatsu:Connect(haisoTobasu)
	-- 交戦を始めたら、交戦していなかった部隊（相手がこの組の1つだけの部隊）の倒れさせた記録を数え直す（部隊 ID を使い直した
	-- 部隊が同じ相手と交戦しても前の数が混ざらない。交戦の損害は次の部隊の間隔から出るので、知らせが後の再開に回っても間に合う）。
	-- 交戦中の部隊に相手が加わったときは、その部隊の記録を続ける（#89 の PM判断 2026-10-22 18:41。相手は同時にいくつもある）
	ButaiService.kosenStarted:Connect(function(a: string, b: string)
		for _, id in { a, b } do
			if #ButaiService.aiteListOf(id) <= 1 then
				kosenRecords[id] = nil
				-- 個体戦の相手の選び方の記録（応戦・相手を替えた回数・相手を持つ時間）も、この交戦の分から数える
				EnemyService.resetKirikomiKiroku(id)
			end
		end
	end)

	-- 個体が倒れたら、部隊の兵数を1減らす（部隊 ID を別の軍の部隊が使い直していたら減らさない）。
	-- 拠点の耐久は、部隊の位置でなく倒れた位置で数えさせる（#134）。個体戦で相手の個体に倒されたら、交戦の損害にも数える
	-- （交戦の計算は出ている個体を入れていないので、この1回だけで減る）
	EnemyService.kotaiDefeated:Connect(
		function(
			model: Model,
			butaiId: string,
			gun: Gun.Gun,
			position: Vector3,
			attacker: Player?,
			silent: boolean,
			kotaisen: boolean?,
			sho: string?
		)
			local list = kotai[butaiId]
			if list then
				local index = table.find(list, model)
				if index then
					table.remove(list, index)
				end
			end
			local butai = ButaiService.get(butaiId)
			local shibo = { x = position.X, z = position.Z }
			-- 減少の出どころ（#102。拠点の耐久の重なりの記録と比較に KyotenService が使う）
			local dedokoro: KyotenJufuku.Dedokoro = if attacker
				then { shurui = "Player" }
				elseif kotaisen then { shurui = "Kotaisen" }
				elseif sho then { shurui = "Sho", sho = sho }
				else { shurui = "Hoka" }
			local heisu = if butai and butai.gun == gun
				then ButaiService.changeHeisu(butaiId, -1, silent, shibo, dedokoro)
				else nil
			if heisu and kotaisen and ButaiService.noteKotaisen(butaiId) then
				log(
					`部隊 {butaiId} の個体 {model.Name} が個体戦で相手の個体に倒されたので、兵数を1減らした`
						.. `（兵数 {heisu}、この交戦の損害の合計 {ButaiService.kosenLoss(butaiId) or 0}）`
				)
			elseif heisu then
				log(
					`部隊 {butaiId} の個体 {model.Name} が倒れたので、兵数を1減らした（兵数 {heisu}）`
				)
			elseif butai and butai.gun ~= gun then
				log(
					`部隊 ID {butaiId} の前の軍の個体 {model.Name} が倒れた（別の軍の部隊が使い直したので、兵数は減らさない）`
				)
			else
				log(`部隊 {butaiId} の個体 {model.Name} が倒れた（部隊はもういない）`)
			end
		end
	)

	-- 戦闘のフェーズが終わったら、個体の表を空にする（体は EnemyService が片付ける）
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next ~= "Battle" and next ~= "Ketchaku" then
			table.clear(kotai)
			table.clear(kotaiGun)
			table.clear(kosenRecords)
			table.clear(zoenSpeedOf)
			forgetRequests("戦闘のフェーズが終わった")
			forgetKaramachi()
			table.clear(karamachiLongest)
			spawnedBy = { Near = 0, Wide = 0, Karamachi = 0, Zoen = 0, Michi = 0, Kawari = 0, Narabi = 0, Chuo = 0 }
			table.clear(chuoTen)
			table.clear(chuoYoyaku)
			table.clear(chirasu.fukuro)
			chirasu.machi = 0
			table.clear(narabiSeki)
			heitanKiroku = HeitanHoju.newKiroku()
			heitanStartedAt = os.clock()
			table.clear(heitanMichi)
			table.clear(spawnedByButai)
			iwaMukouModoshi = 0
			modoshiBy = newModoshi()
			zoenModoshiBy = newModoshi()
			hikitsugiNashi = 0
			lastPlan = nil
			resetTekiShutsugen(true)
		end
	end)
	-- 個体の数の最大は、出撃したときに数え直す（戦闘が終わった後も、次の出撃まで読める。#203）
	StageService.started:Connect(function()
		resetSaidai()
		resetTekiShutsugen(true)
	end)

	registerDebugCommands()

	task.spawn(function()
		while true do
			-- 間隔を待つ。守備が 0 になって補充した拠点に出撃メンバーがいれば、残りを待たずに判断する（#134）
			local waited = 0
			while waited < Config.GeninKotai.Interval and not hayameru do
				waited += task.wait()
			end
			hayameru = false
			-- 1回の失敗で出し入れが止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(tick)
			if not ok then
				warn(`GeninKotaiService: 下忍の個体を出し入れできなかった: {err}`)
			end
		end
	end)
end

return GeninKotaiService
