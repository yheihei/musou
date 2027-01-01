--!strict
-- 実体化圏の下忍の個体の数の計画。両軍の部隊ごとに、個体として出しておく下忍の数（目標）を決める。
-- 出す・消すの判定は Jittaikaken、まとまりの分け方と整数への分け方は KotaiHaibun、数値は Config.luau の
-- GeninKotai・Jittaikaken・KotaiHaibun 節にある。Roblox の API は使わない。位置は水平の (x, z)。
--
-- 兵数と個体の数え方
-- - 兵数は部隊の下忍の全体の数のまま持つ。個体は、そのうちの何人かを姿として出したもの（借り出し）
-- - 個体の数は兵数を超えない。消えた個体は部隊に戻る（兵数は変わらない。返却）
-- - 個体が倒れたら兵数を1減らす（呼ぶ側。ButaiService.changeHeisu）
--
-- 出す対象（両軍で同じ）
-- - 部隊が出撃メンバーの誰かから AppearRadius 以内に入ったら出す対象にし、全員から DisappearRadius より離れるまで
--   対象に残す（今の個体が1体以上いれば出ているとみなす。縁を行き来しても出入りを繰り返さない）。兵数 0 の部隊は出さない
-- - 出す対象の部隊は、一番近いメンバーのまとまりに数える（KotaiHaibun.group・assign。#85 と同じ）
--
-- 枠の分け方（planWaku）。両軍の合計の上限 cap を先にまとまりへ分け、まとまりの取り分の rate までを味方軍にする
-- - 取り分 S: cap をまとまりの人数の比で分けた数（兵数の制限なし）
-- - 味方軍の上限 c = floor(S × rate)。既定（cap 80・rate 0.25）で離れた2人なら S は 40 ずつで、味方軍は 10 ずつまで
-- - 共用枠 k = min(kyoyo.waku, floor(c × kyoyo.wariai))（kyoyoOf。下の「共用枠」）。既定で1人なら 4、離れた2人なら 2 ずつ
-- - 需要 D = 敵軍の兵数の合計 E + min(p + min(A − p, c − k), c) + x。A は味方軍の兵数の合計、p は増援・奇襲中の伏兵の部隊の
--   先取りの上限 min(Y, k)（Y はその部隊の兵数の合計。k = 0 なら p = Y で、x = 0 なので D = E + min(A, c)）、x は下の「はみ出し」
-- - 枠 Q: cap をまとまりの人数の比で、D を超えないように分けた数（#85 と同じ。余った分はほかのまとまりへ人数の比で回す。
--   味方軍だけのまとまりは味方軍の分しか取らず、残りはほかのまとまりの敵軍へ回る）
-- - 味方軍の目標の合計 a = min(p + min(A − p, c − k), c, Q)。まとまりの中の味方軍の部隊へ兵数の比で分ける（増援・奇襲中の
--   伏兵の部隊には先取りを先に分ける。下の「共用枠」）
-- - 敵軍の枠 C = Q − h。h は味方軍が押さえている数（heldOf。0〜Q に収める）。C をまとまりの中の敵軍の部隊へ兵数の比で分ける
--   （tekiTargets）。まだ出ていない味方軍の目標は h に入らない（同じまとまりの敵軍を、味方軍の予約だけでは減らさない）。
--   目標より多く出ている味方軍の個体（視界の中で戻せない個体）は h に数え、同じまとまりの敵軍が返す（ほかのまとまりは減らない）。
--   ただし、使われていない共用枠に入った分（はみ出し x）は D にも数えるので、その分は敵軍が返さない（#181）
-- - ただし D は味方軍の上限までの兵数を含むので、まだ出ていない味方軍の分も、ほかのまとまりへ回す余りからは除く
--   （味方軍は自分のまとまりの取り分から出し、ほかのまとまりの敵軍に返させない）
-- - 端数は KotaiHaibun.split と同じく、切り捨てた残りの大きい順に1つずつ足す
-- - まとまりごとに h + 敵軍の目標の合計 ≤ Q、Q の合計 ≤ cap。味方軍の目標の合計は c と Q を超えない
--
-- 枠の返却（updateRequests・heldOf・hojuStopped・pickReturns・fill）
-- - 返却の求めは、今出せる味方軍の部隊だけが持つ。今出せる = 部隊の周りに視界の外に出せる位置があり、
--   まとまりの味方軍の予算（a + x − まとまりの味方軍の出ている数。x は下の「はみ出し」）が 1 以上。今出せない部隊の求めは
--   取り下げ（予約は数えず、敵軍の補充も止めない）、また出せるようになったら step から積み直す。求めは足りない数と
--   まとまりの味方軍の予算を超えない
-- - 求めを step 増やすのは、まとまりの前の返却が済んでいる（まとまりの敵軍の出ている数の合計 ≤ 今の求めで決めた敵軍の目標の
--   合計）ときだけで、1回の判断で増やすのはまとまりの1部隊だけ（足りない数の多い部隊）。済んでいなければ増やさずに保つ。
--   出た味方軍の個体は求めから引かないので、敵軍が返し続ける間は、1回の判断で返す数は step のまま（a = 15 なら 2 体ずつ）。
--   待っている間に撃破で前の返却が済むと求めが1段増えるので、その後に返せるようになった判断では、求めの数まで返す
-- - 目標が 0 になったら（部隊が離れたら）取り消し、足りたら外す。前のまとまりとメンバーが1人も重ならないまとまりへ移ったら
--   0 から積み直す（sharesMember。移った先の敵軍に、前のまとまりで積んだ数を一度に返させない）
-- - h は、味方軍の部隊ごとの max(出ている数, min(目標, 出ている数 + 返却の求め)) の合計。求めが増えると敵軍の枠が減る
-- - 敵軍の個体は、まとまりごとにまとめて戻す。戻す数は、まとまりの敵軍の部隊の出ている数の合計 − 目標の合計で、
--   味方軍によらない分（normal。まとまりの枠が減ったなど）と、味方軍の枠を空ける分（reclaim。h のために減った分）に分ける
--   （returnCounts）。まとまりの敵軍の全部隊の個体を出撃メンバーから遠い順に並べ、reclaim は視界の外の個体だけから
--   （canReclaim。遠くても視界の中の個体は消さない）、normal は出し入れの決まり（canPop。視界の外か、全員から PopDistance
--   より遠い）で戻す（pickGroupReturns）。片方の部隊の個体がすべて視界の中でも、ほかの部隊の視界の外の個体から返せる。
--   将へ走る増援の個体は、ほかの個体の後に見る（#181）
-- - 敵軍の部隊ごとの目標は、出す側（fill の足りない数）にだけ使う。戻した結果、目標より多い部隊と少ない部隊が
--   残ってよい（まとまりの予算で出しすぎない）。味方軍の部隊と、どのまとまりにも入らない部隊は、部隊ごとに戻す
-- - 返却を求めている（今出せる）味方軍の部隊がいるまとまりでは、敵軍の補充を止める。空いた枠は待っている味方軍に先に回す
--   ただし fill に tomeNokori を渡したとき（Config.luau の GeninKotai 節の HojuTomeNokoriStage に書いたステージ。#203）は、
--   止めている間も、枠 Q − max(味方軍の目標の合計 a + はみ出し x, 味方軍が押さえている数 h) − 敵軍の出ている数 までは敵軍へ出す
--   （味方軍の目標の分は残すので、空いた枠が味方軍に先に回るのは同じ。枠が大きく空いている最初の数十秒に、味方軍の個体が
--   足りない・倒れ続けるだけで敵軍が 1 体も出ないのを防ぐ）
-- - 出す順（fill）は、味方軍の足りない部隊が先で、次に敵軍。まとまりの予算（Q − まとまりの出ている数）、味方軍の予算
--   （a + x − まとまりの味方軍の出ている数）、全体の予算（呼ぶ側が渡す）を超えない。出しに行った数・出した数・出す位置が無く
--   出せなかった数・全体の予算が尽きて出しに行かなかった数を内訳（FillNote）に添える（#76 の負荷の記録が使う。出し方は変えない）
--
-- 将へ走る増援の部隊（ButaiState の zoen。#181 の PM判断 2026-10-23 17:45「空いた枠を近傍の増援へ優先配分する。目の前の交戦兵を
-- 消して枠を作らない」）。全体の上限・味方軍の割合・まとまりの枠・返却の数（normal・reclaim）の決まりは変えない
-- - 部隊ごとの目標（味方軍の目標の合計 a と、敵軍の枠 C の分け方）は、まとまりの中の増援の部隊へ先に兵数まで分け（増援の部隊が
--   いくつもあれば、その間は兵数の比）、残りをほかの部隊へ兵数の比で分ける（bunpai。味方軍は、共用枠のあるまとまりでは先に
--   分けるのは共用枠の数まで。下の「共用枠」）。目標の合計は変わらないので、敵軍が
--   まとまりで戻す数も変わらない（空いた枠をどの部隊へ出すかだけが変わる）。味方軍の将の部隊は目標より多い個体を出し入れの
--   決まり（canPop）で戻すので、視界の中の近い個体は消えない
-- - 出す順（fill）は、軍ごとに増援の部隊を先にする（味方軍が先なのは今までどおり）
-- - 目標より多い個体を戻すとき（pickReturns）は、走っている増援の個体（ReturnCandidate の zoen）を、ほかの個体より後に見る
--   （遠い順のままだと、将の後ろから走る増援の個体が先に戻る）
-- - 増援の部隊は、部隊の周りに視界の外が無くても視界の中に煙玉で出せる（kemuriOf）。返却の求めを決める「今出せるか」にも数える
--
-- 共用枠（ButaiState の zoen・kishu。#181 の PM判断 2026-10-24 09:52 の見直し条件「20枠でも便全体が不可視のまま合流、または
-- 発動した伏兵が枠待ちで攻撃できない場合は、上限をさらに増やさず、同じ20枠内の少数の共用枠（増援・伏兵）の配分を次の修正対象に
-- する」）。開発者の Studio（試験用ステージ・上限 80）で、味方の部隊の見えている個体が味方軍の枠 20 を押さえ、発動した伏兵の個体が
-- 24 秒出なかった（#113）
-- - まとまりの味方軍の上限 c のうち k を、増援の部隊（zoen）と奇襲の戦いの間の伏兵部隊（kishu）だけが使える共用枠にする。
--   ほかの味方軍の部隊の目標の合計は c − k まで（需要 D の味方軍の分も、ほかの部隊は c − k までで数える）。ほかの部隊が先に
--   c − k まで出していれば、増援・伏兵が来た直後に共用枠の k 体を出せる
-- - 増援・伏兵の部隊が先に取る（先取り）のは、まとまりの増援・伏兵の部隊の合わせて共用枠の k 体まで（その部隊どうしは兵数の比。
--   1人なら 4 体）。増援・伏兵の部隊の残りの兵は、ほかの部隊と同じく c − k の中で、兵数の比で分ける（増援・伏兵の部隊は先取りを
--   除いた兵数で数える。bunpai。#181・#113 の PM判断 2026-10-24 11:52「先取りは共用枠分まで（1人なら合計4体）、残りは通常配分。
--   伏兵だけで味方の目標20を独占させない」。前の 78daabd は先に兵数まで分けていて、兵 20 の伏兵が奇襲すると、ほかの味方の部隊の
--   目標が 0 になった）。ほかの部隊の目標の合計は c − k までのまま
-- - 出す順（fill）は今までどおり軍ごとに増援・伏兵の部隊を先にする（目標まで）。敵軍の増援・伏兵は、目標も今までどおり先に
--   兵数まで分ける（共用枠は味方軍だけ）
-- - 共用枠が 0 のまとまり（窓口の SetKyoyoWaku 0・off、上限を小さくしたとき）は、先取りに上限を付けず、増援・伏兵の部隊へ先に
--   兵数まで分ける（共用枠の前と同じ）
-- - 使われていない共用枠の分は、需要に数えないので、今までどおり敵軍の目標へ回る（両軍の合計の上限 cap・味方軍の上限 c は変えない）。
--   敵軍が使っている間に増援・伏兵が来たら、今までどおり敵軍に視界の外の個体から枠を返させる（返却の求め）
-- - 見えている個体は急に消さない。目標が減ったほかの部隊の個体は、今までどおり視界の外へ出るか倒れるまで残る（目標より多い
--   味方軍の個体は押さえている数 h に数える）。兵数・借り出し・返却・撃破の数え方は変えない
-- - はみ出し（#181 の PM判断 2026-10-24 15:45「19/20なのに増援1人が見えずに合流は許容せず。優先枠の予約と実体の空きの二重計上を
--   含め原因確認。1枠空けば1人を見える増援に回し、残りの通常配分を奪い続けない」）。先取り s が共用枠 k より少ない（兵 1 の増援など）
--   と、使われていない共用枠 k − s は、ほかの部隊の目標（c − k まで）にも味方軍の目標の合計 a にも需要 D にも入らない。そこへ
--   ほかの部隊の目標より多く見えている個体（戻せない個体）が入ると、その個体を味方軍の予算（a − 味方軍の出ている数）とまとまりの
--   枠（Q − まとまりの出ている数。h で敵軍の枠も減る）の両方から引くので、味方軍の枠 c に空きがあっても、増援の先取りの分が
--   二重に埋まって出なかった（伊賀1で、見えている味方 19・ほかの部隊の目標 16 の所へ来た兵 1 の便が、0/1 Matomari のまま合流した）。
--   そこで、ほかの部隊（と増援・伏兵の部隊の先取りの後の分）の出ている数のうち a − s を超える分を、k − s まで（と Q − a まで）
--   はみ出し x とし、味方軍の予算の上限を a + x（mikataWakuOf。fill・updateRequests）、需要を D = E + min(p + min(A − p, c − k), c) + x
--   にする。部隊ごとの目標と先取り（a の分け方）は変えない。x > 0 のときはほかの部隊が目標より多く出ているので、味方軍の予算
--   a + x − 出ている数は増援・伏兵の先取りの足りない分を超えず、出す順の先の増援・伏兵が使う（ほかの部隊が共用枠へ出てこない。
--   残りの通常配分は奪わない）。a + x ≤ c（味方軍の上限を超えない）、まとまりの枠と全体の上限の決まりは今までどおり。見えている
--   味方軍がちょうど c なら今までどおり出ない。増援・伏兵のいない間も、はみ出しの分は需要に数える（増援が来た・合流したときに
--   敵軍の枠が上下しない。前は、ほかの部隊の見えている個体のはみ出しの分だけ、同じまとまりの視界の外の敵軍が返していた）
-- - 目標より多い個体を戻すとき（pickReturns）に後に見るのは、走っている増援の個体だけ（伏兵の個体は将のそばで戦うので遠い順のまま）
-- - k = 0 で伏兵の印（kishu）も無ければ、共用枠の前（f422f7d）と同じ配分（窓口の SetKyoyoWaku off。増援の印は SetZoenWaku のまま）
--
-- 先に出す数（ButaiState の saki。#356。部隊の省ける欄「枠の優先（その部隊の個体を先に出す数）」。付ける側は ButaiService.setWakuSaki）
-- - 欄のある部隊の目標は、まとまりの中で、増援・奇襲中の伏兵の先取りの次に、その数まで（兵数まで）先に分ける（bunpai）。残りの
--   兵は、ほかの部隊と同じ通常の配分で数える（先に分けた分を除いた兵数の比）。まとまりの枠・味方軍の目標の合計・需要・共用枠・
--   はみ出し・返却の数は変えない（空いた枠をどの部隊へ先に出すかだけが変わる）。両軍で同じ（味方軍は目標の合計 a の中で先に分ける）
-- - 出す順（fill）は、軍ごとに、増援・伏兵の次に、先に出す数まで出ていない部隊を先にする
-- - 返却を求めている味方軍の部隊がいるまとまり（敵軍の補充を止めている間）でも、敵軍の欄のある部隊は、先に出す数に足りない分だけ、
--   味方軍の目標の分を残した枠の空き（Q − max(a + はみ出し, h) − 敵軍の出ている数。tomeNokori と同じ空き）までは出す（味方軍の
--   個体が倒れ続ける間、その部隊の個体がずっと出ないのを防ぐ。味方軍の目標の分は残すので、空いた枠が味方軍に先に回るのは同じ）
-- - 欄の無い部隊だけなら、配分・出す順・補充の停止は今までと同じ（sakiOf が空なら、どの計算にも入らない）
--
-- 出す数の上限（ButaiState の jogen。#532。付ける側は GeninKotaiService.setJogenProvider。鉄砲の組の KotaiJogen）
-- - 欄のある部隊の目標は、兵数と上限の小さいほう（daseruOf）まで。配る重みは兵数のまま（上限を重みにすると、大きい部隊の近くで
--   取り分が 0 になる）。上限で出せない分の枠は、同じまとまりのほかの部隊へ兵数の比で回り、残ればほかのまとまりへ回る
-- - 需要（mikataHeisu・tekiHeisu・yusenHeisu）と返却の数も、上限までの数で数える。部隊の兵数は変えない
-- - 先に出す数（saki）より強い（先に出す数が上限より多くても、上限まで）。欄の無い部隊だけなら、今までと同じ配分
--
-- 出す位置と空待ち（ringReach・updateKaramachi。#76）
-- - 出す位置は部隊の位置の周り（Spread の円）から選び、出し入れしてよい位置（canPop）が無ければ、Spread〜WideSpread の輪の
--   視界の外から選ぶ（出撃メンバーの近くで正面を向いていても、横や後ろから歩いて来る）
-- - 空待ち: 敵軍の拠点の範囲の中に出撃メンバーがいて、その拠点の敵軍の部隊に兵数が残るのに、個体が1体も出ていない状態。
--   KaramachiWait 秒続いたら、その拠点の敵軍の部隊の個体は、視界の中でも出撃メンバーから KaramachiMinDistance より離れた
--   位置に出す（呼ぶ側が煙玉の見た目を添える）。全域では視界の中に出さない

local Config = require("./Config")
local Gun = require("./Gun")
local Jittaikaken = require("./Jittaikaken")
local KotaiHaibun = require("./KotaiHaibun")
local TekiShutsugenJogen = require("./TekiShutsugenJogen")

-- 共用枠の決まり（冒頭の「共用枠」）。waku はまとまりの共用枠の上限、wariai はまとまりの味方軍の上限のうち共用枠にする割合の上限（0〜1）
export type Kyoyo = { waku: number, wariai: number }

export type Params = {
	jittaikaken: Config.JittaikakenSection?,
	haibun: Config.KotaiHaibunSection?,
	-- 省くと Config.luau の GeninKotai 節の KyoyoWaku・KyoyoWariai
	kyoyo: Kyoyo?,
}

-- 部隊の今の様子。present は今出している個体の数、zoen は将へ走る増援の部隊か（目標と出す順を先にする。#181）、
-- kishu は奇襲の戦いの間の伏兵部隊か（増援と同じく先にする。#181・#113）。どちらも味方軍なら共用枠を使える。
-- saki は先に出す数（#356。冒頭の「先に出す数」。省くか 0 以下なら無い）、jogen は出す数の上限（#532。冒頭の「出す数の上限」。
-- 省けば無い）
export type ButaiState = {
	id: string,
	gun: Gun.Gun,
	x: number,
	z: number,
	heisu: number,
	present: number,
	zoen: boolean?,
	kishu: boolean?,
	saki: number?,
	jogen: number?,
}

-- まとまりの枠（窓口の確認用の値も含む）
export type WakuGroup = {
	-- まとまりのメンバーの id（名前の順）
	members: { string },
	-- 取り分 S（cap を人数の比で分けた数）
	share: number,
	-- 味方軍の上限 c = floor(S × rate)
	mikataCap: number,
	-- 共用枠 k = min(kyoyo.waku, floor(c × kyoyo.wariai))
	kyoyo: number,
	-- まとまりに数えた出す対象の部隊の兵数の合計（味方軍 A・敵軍 E）と、そのうち増援・奇襲中の伏兵の味方軍の部隊の兵数 Y
	-- （出す数の上限のある部隊は、上限まで。#532）
	mikataHeisu: number,
	tekiHeisu: number,
	yusenHeisu: number,
	-- 需要 D = E + min(p + min(A − p, c − k), c) + x。p は先取りの上限 min(Y, k)（k = 0 なら Y）、x は計画のときのはみ出し
	demand: number,
	-- 枠 Q
	quota: number,
	-- 味方軍の目標の合計 a = min(p + min(A − p, c − k), c, Q)
	mikataTarget: number,
	-- 増援・奇襲中の伏兵の部隊へ先に分けた数の合計（min(p, a)）
	sakidori: number,
	-- 計画のときのはみ出し x（冒頭の「はみ出し」。ほかの部隊の目標より多く出ている個体が埋めている、使われていない共用枠の数）と、
	-- 味方軍の予算の上限 a + x。出すときは今の出ている数で数え直す（mikataWakuOf）
	hamidashi: number,
	mikataWaku: number,
	-- まとまりに数えた出す対象の部隊の ID（名前の順）。yusenButai は mikataButai のうちの増援・奇襲中の伏兵の部隊
	mikataButai: { string },
	tekiButai: { string },
	yusenButai: { string },
}

export type WakuPlan = {
	-- 味方軍の部隊 ID ごとの目標（出す対象でない部隊は 0）
	mikataTargets: { [string]: number },
	-- 部隊 ID ごとの、一番近いメンバーまでの水平の距離（メンバーがいなければ入らない）
	distances: { [string]: number },
	-- 出す対象の部隊 ID ごとの、まとまりの番号（groups の添字。判断ごとに変わることがある）
	groupOf: { [string]: number },
	-- 部隊 ID ごとの兵数（0 以上の整数にしたもの）
	heisuOf: { [string]: number },
	-- 部隊 ID ごとの、個体として出せる数（兵数と、出す数の上限の小さいほう。#532）
	daseruOf: { [string]: number },
	-- 敵軍の部隊 ID（出す対象でない部隊も含む。渡した順）
	tekiButai: { string },
	-- 将へ走る増援の部隊 ID（ButaiState の zoen。#181）と、奇襲の戦いの間の伏兵部隊 ID（kishu）と、そのどちらか（yusen。目標と
	-- 出す順を先にする）
	zoen: { [string]: boolean },
	kishu: { [string]: boolean },
	yusen: { [string]: boolean },
	-- 先に出す数のある部隊 ID ごとの、その数（ButaiState の saki を 1 以上の整数にしたもの。#356。欄の無い部隊は入らない）
	sakiOf: { [string]: number },
	-- まとまりに数えた味方軍の増援・奇襲中の伏兵の部隊 ID ごとの、目標のうち先に分けた数（先取り。残りは通常の配分の分）
	sakidoriOf: { [string]: number },
	groups: { WakuGroup },
}

export type TekiPlan = {
	-- 敵軍の部隊 ID ごとの目標（出す対象でない部隊は 0）
	targets: { [string]: number },
	-- まとまりごとの、味方軍が押さえている数 h（0〜Q に収めたもの）
	held: { number },
	-- まとまりごとの、敵軍の枠 C = Q − h
	quotas: { number },
}

-- 味方軍の部隊ごとの返却の求め。部隊 ID で持つので、まとまりの番号が判断ごとに変わっても引き継ぐ
export type Requests = {
	-- 部隊 ID ごとの求めの数（求めていない部隊は入らない）
	counts: { [string]: number },
	-- 部隊 ID ごとの、求めたまとまりのメンバーの名前
	members: { [string]: { string } },
}

-- 1部隊の求めを決める材料（updateRequest）
export type RequestInput = {
	-- 今の求め（無ければ nil）
	prev: number?,
	target: number,
	present: number,
	-- 部隊の周りに、視界の外に出せる位置があるか
	spawnable: boolean,
	-- まとまりの味方軍の予算（a + はみ出し − まとまりの味方軍の出ている数）
	budget: number,
	-- この判断で求めを増やす番か（まとまりの前の返却が済んでいて、まとまりで増やす1部隊に選ばれた）
	grow: boolean,
	step: number,
}

-- 部隊ごとの求めの移り変わり（記録用）。before は前の判断の求め（別のまとまりへ移って積み直したら nil で、
-- 前の数とまとまりは movedFrom・movedCount）。spawnable は確かめたときだけ入る
export type RequestNote = {
	before: number?,
	after: number?,
	target: number,
	present: number,
	budget: number,
	spawnable: boolean?,
	movedFrom: { string }?,
	movedCount: number?,
}

local GeninKotai = {}

-- まとまりの味方軍の上限 mikataCap のうちの共用枠の数 min(waku, floor(mikataCap × wariai))（冒頭の「共用枠」。#181 の PM判断
-- 2026-10-24 09:52 の見直し条件）。kyoyo を省くと Config.luau の GeninKotai 節の KyoyoWaku・KyoyoWariai。mikataCap を超えない
function GeninKotai.kyoyoOf(mikataCap: number, kyoyo: Kyoyo?): number
	local waku = if kyoyo then kyoyo.waku else Config.GeninKotai.KyoyoWaku
	local wariai = if kyoyo then kyoyo.wariai else Config.GeninKotai.KyoyoWariai
	local cap = math.max(math.floor(mikataCap), 0)
	-- 割合の掛け算の誤差で1つ少なくならないよう、わずかに足してから切り捨てる
	return math.min(math.max(math.floor(waku), 0), math.floor(cap * math.clamp(wariai, 0, 1) + 1e-9))
end

-- まとまりの中の部隊 ids へ total を分ける（部隊の目標は兵数を超えない。ids と同じ並びで返す）。将へ走る増援の部隊と奇襲の戦いの間の
-- 伏兵部隊（yusen）があれば、先にその部隊へ合わせて limit まで（その部隊どうしは兵数の比）分け（先取り）、残りを全部の部隊へ兵数の比で
-- 分ける（yusen の部隊は先取りを除いた兵数で数える。#181・#113 の PM判断 2026-10-24 11:52「先取りは共用枠分まで、残りは通常配分」）。
-- limit を省くと先取りは兵数まで（残りはほかの部隊へ。共用枠の前と敵軍の決まり）。先にする部隊が無ければ、全部の部隊へ兵数の比で
-- 分ける（KotaiHaibun.split と同じ）。どれでも合計は min(total, 兵数の合計)。2つ目の返り値は ids と同じ並びの先取りの数。
-- sakiOf（先に出す数のある部隊。#356）を渡すと、先取りの次に、その部隊（yusen の部隊を除く）へ合わせて残りまで、その数（兵数まで）を
-- 先に分け（その部隊どうしは先に出す数の比）、残りを通常の配分で分ける（その部隊は先に分けた分を除いた兵数で数える）。先に分けた
-- 分は 2つ目の返り値（先取り）には入れない（共用枠とはみ出しの数え方を変えない）。ids に sakiOf の部隊が無ければ、渡さない時と同じ。
-- どの段でも、重みは兵数 heisuOf、部隊ごとの上限は出せる数 daseruOf（#532。出す数の上限の無い部隊は兵数と同じ）
local function bunpai(
	ids: { string },
	heisuOf: { [string]: number },
	daseruOf: { [string]: number },
	yusenOf: { [string]: boolean },
	total: number,
	limit: number?,
	sakiOf: { [string]: number }?
): ({ number }, { number })
	local whole = math.max(math.floor(total), 0)
	local function splitOf(
		positions: { number },
		weightOf: (number) -> number,
		limitOf: (number) -> number,
		amount: number
	): ({ number }, number)
		local weights, limits = {}, {}
		for _, position in positions do
			table.insert(weights, weightOf(position))
			table.insert(limits, limitOf(position))
		end
		local shares = KotaiHaibun.split(weights, limits, amount)
		local given = 0
		for _, share in shares do
			given += share
		end
		return shares, given
	end
	local function heisuAt(position: number): number
		return heisuOf[ids[position]]
	end
	local function daseruAt(position: number): number
		return daseruOf[ids[position]]
	end
	local sakidori: { number } = table.create(#ids, 0)
	local yusen = {}
	for position, id in ids do
		if yusenOf[id] then
			table.insert(yusen, position)
		end
	end
	local yusenShares, given =
		splitOf(yusen, heisuAt, daseruAt, if limit then math.min(whole, math.max(math.floor(limit), 0)) else whole)
	for index, position in yusen do
		sakidori[position] = yusenShares[index]
	end
	-- 先に出す数のある部隊（#356）。先取りの次に、その数まで（兵数まで）先に分ける。無ければ何も数えない
	local saki: { number }? = nil
	local sakiGiven = 0
	if sakiOf then
		local sakiPositions = {}
		for position, id in ids do
			if not yusenOf[id] and (sakiOf[id] or 0) > 0 then
				table.insert(sakiPositions, position)
			end
		end
		if #sakiPositions > 0 then
			local shares, sum = splitOf(sakiPositions, function(position: number): number
				return math.min(heisuAt(position), sakiOf[ids[position]])
			end, function(position: number): number
				return math.min(daseruAt(position), sakiOf[ids[position]])
			end, whole - given)
			local list: { number } = table.create(#ids, 0)
			for index, position in sakiPositions do
				list[position] = shares[index]
			end
			saki, sakiGiven = list, sum
		end
	end
	if not saki then
		-- 残りは、ほかの部隊と、先取りの後に兵が残る yusen の部隊へ（limit を省けば yusen の部隊は兵数まで取っているか、残りが 0）
		local rest = {}
		for position, id in ids do
			if not yusenOf[id] or daseruAt(position) > sakidori[position] then
				table.insert(rest, position)
			end
		end
		local restShares = splitOf(rest, function(position: number): number
			return heisuAt(position) - sakidori[position]
		end, function(position: number): number
			return daseruAt(position) - sakidori[position]
		end, whole - given)
		local result: { number } = table.clone(sakidori)
		for index, position in rest do
			result[position] += restShares[index]
		end
		return result, sakidori
	end
	-- 先に分けた分のある時の残り。先取りと先に分けた分を除いた兵数で、通常の配分をする
	local sakiList = saki
	local rest = {}
	for position, id in ids do
		if not yusenOf[id] or daseruAt(position) > sakidori[position] then
			table.insert(rest, position)
		end
	end
	local restShares = splitOf(rest, function(position: number): number
		return heisuAt(position) - sakidori[position] - sakiList[position]
	end, function(position: number): number
		return daseruAt(position) - sakidori[position] - sakiList[position]
	end, whole - given - sakiGiven)
	local result: { number } = table.clone(sakidori)
	for position in ids do
		result[position] += sakiList[position]
	end
	for index, position in rest do
		result[position] += restShares[index]
	end
	return result, sakidori
end

-- まとまりの増援・奇襲中の伏兵の部隊の先取りの上限 p = min(Y, k)。共用枠 k が 0 なら上限を付けず Y（共用枠の前と同じ）
local function sakidoriLimitOf(group: WakuGroup): number
	return if group.kyoyo > 0 then math.min(group.yusenHeisu, group.kyoyo) else group.yusenHeisu
end

-- まとまりの味方軍の需要 min(p + min(A − p, c − k), c)。増援・奇襲中の伏兵の部隊は先取りの p まで、残りの兵（増援・伏兵の部隊の
-- 先取りの後の兵とほかの部隊）は共用枠 k を除いた c − k までで数える
local function mikataJuyoOf(group: WakuGroup): number
	local sakidori = sakidoriLimitOf(group)
	local tsujo = math.min(group.mikataHeisu - sakidori, group.mikataCap - group.kyoyo)
	return math.min(sakidori + math.max(tsujo, 0), group.mikataCap)
end

-- 味方軍の部隊 ids の出ている数のうち、先取りの分（部隊ごとに min(出ている数, 先取り)）を除いた数。増援・奇襲中の伏兵でない部隊は
-- 出ている数のまま（sakidoriOf に入らない）
local function hokaKotaiOf(ids: { string }, sakidoriOf: { [string]: number }, present: { [string]: number }): number
	local total = 0
	for _, id in ids do
		local count = math.max(present[id] or 0, 0)
		total += count - math.min(count, sakidoriOf[id] or 0)
	end
	return total
end

-- はみ出し x = clamp(hokaKotai − (a − s), 0, min(k − s, Q − a))（冒頭の「はみ出し」。k = 0 なら 0）。a は味方軍の目標の合計、s は先取りの
-- 合計、hokaKotai は先取りの分を除いた味方軍の出ている数（hokaKotaiOf）
local function hamidashiOf(
	kyoyo: number,
	mikataTarget: number,
	sakidori: number,
	hokaKotai: number,
	quota: number
): number
	if kyoyo <= 0 then
		return 0
	end
	local limit = math.max(math.min(kyoyo - sakidori, quota - mikataTarget), 0)
	return math.clamp(hokaKotai - (mikataTarget - sakidori), 0, limit)
end

-- ステージ stageId の、個体として出せる下忍の上限（Config.luau の GeninKotai 節。#203）。MaxKotaiStage に書いたステージは
-- その値、ほかのステージとステージが無いとき（ロビー）は MaxKotai
function GeninKotai.maxKotaiOf(stageId: string?, params: Config.GeninKotaiSection?): number
	local p = params or Config.GeninKotai
	local stage = if stageId and p.MaxKotaiStage then p.MaxKotaiStage[stageId] else nil
	return stage or p.MaxKotai
end

-- ステージ stageId の、まとまりの取り分のうち味方軍の個体に回す割合の上限（Config.luau の GeninKotai 節。#704）。MikataRateStage に
-- 書いたステージはその値、ほかのステージとステージが無いときは MikataRate
function GeninKotai.mikataRateOf(stageId: string?, params: Config.GeninKotaiSection?): number
	local p = params or Config.GeninKotai
	local stage = if stageId and p.MikataRateStage then p.MikataRateStage[stageId] else nil
	return stage or p.MikataRate
end

-- ステージ stageId の、端末の倍率を掛けた個体の上限（#204 の PM判断 2026-11-29）。touchAri は出撃メンバーに 1 人でもタッチの端末
-- （スマホ・タブレット）がいるか（Tanmatsu.touchAri）。いれば maxKotaiOf に Config.luau の GeninKotai 節の TouchBairitsu を掛けて
-- 切り捨てる（160 → 112）。いなければ maxKotaiOf のまま。倍率が 1 なら端末を問わず同じ。味方軍の割合（mikataRateOf）は
-- この上限に掛かるので、割合は変わらない（112 で割合 0.25 なら 1 人の味方軍の枠は 28）。ステージ ID では分けない
function GeninKotai.capOf(stageId: string?, touchAri: boolean, params: Config.GeninKotaiSection?): number
	local p = params or Config.GeninKotai
	local moto = GeninKotai.maxKotaiOf(stageId, p)
	if not touchAri then
		return moto
	end
	-- 掛け算の誤差で 1 つ少なくならないよう、わずかに足してから切り捨てる（160 × 0.7 が 111.99… になる）
	return math.max(math.floor(moto * p.TouchBairitsu + 1e-9), 1)
end

-- 出し入れの判断に使う今の上限。mae は前の判断の上限（最初は nil）、mokuhyo は capOf の上限、total は今出ている個体の数。
-- 上がるとき（タッチの人が抜けた）と最初はすぐ mokuhyo。下がるとき（タッチの人が途中で入った・窓口で切り替えた）は、
-- 今いる個体を消さず、撃破で減るのに合わせて下げる（今出ている数より下げない。#204 の PM判断「下げた時は今いる個体を消さず、
-- 上限の下に減るまで新しく出さない」）
function GeninKotai.yuruyakaCap(mae: number?, mokuhyo: number, total: number): number
	if mae == nil or mokuhyo >= mae then
		return mokuhyo
	end
	return math.max(mokuhyo, math.min(mae, total))
end

-- ステージ stageId の、1回の判断で出す個体の上限（Config.luau の GeninKotai 節。#203）。MaxPerTickStage に書いたステージは
-- その値、ほかのステージとステージが無いときは MaxPerTick
function GeninKotai.maxPerTickOf(stageId: string?, params: Config.GeninKotaiSection?): number
	local p = params or Config.GeninKotai
	local stage = if stageId and p.MaxPerTickStage then p.MaxPerTickStage[stageId] else nil
	return stage or p.MaxPerTick
end

-- ステージ stageId は、敵軍の補充を止めている間も、味方軍の目標の分を残した枠の空きを敵軍へ出すか（fill の tomeNokori。
-- Config.luau の GeninKotai 節の HojuTomeNokoriStage。#203）。書いていないステージとステージが無いときは false
function GeninKotai.tomeNokoriOf(stageId: string?, params: Config.GeninKotaiSection?): boolean
	local p = params or Config.GeninKotai
	return stageId ~= nil and p.HojuTomeNokoriStage ~= nil and p.HojuTomeNokoriStage[stageId] == true
end

-- ステージ stageId の軍 gun の、個体の体のプールの先読みの数と置ける数の上限（Config.luau の KotaiPool 節の Prewarm・MaxIdle に、
-- そのステージの個体の上限 ÷ 既定の上限 MaxKotai を掛けた数。切り上げ。#203）。MaxKotaiStage に無いステージは Prewarm・MaxIdle
-- のまま。上限 200 のステージは、敵軍 200・味方軍 50 を先に作り、置けるのは 300・75 まで。touchAri（出撃メンバーにタッチの端末が
-- いるか。省くと false）なら、端末の倍率を掛けた上限（capOf）に合わせる（160 → 112 なら敵軍 112・味方軍 28、置けるのは 168・42。#204）。
-- 味方軍は、ステージの割合 mikataRateOf ÷ 既定の割合 MikataRate も掛ける（0.4 のステージは 64 を先に作り、置けるのは 96 まで。敵軍は
-- 近くに味方軍がいなければ上限まで出るので減らさない。#704）
function GeninKotai.poolOf(
	stageId: string?,
	gun: Gun.Gun,
	params: Config.GeninKotaiSection?,
	pool: Config.KotaiPoolSection?,
	touchAri: boolean?
): (number, number)
	local p = params or Config.GeninKotai
	local k = pool or Config.KotaiPool
	local bairitsu = if p.MaxKotai > 0 then GeninKotai.capOf(stageId, touchAri == true, p) / p.MaxKotai else 1
	if gun == "Mikatagun" and p.MikataRate > 0 then
		bairitsu *= GeninKotai.mikataRateOf(stageId, p) / p.MikataRate
	end
	-- 割り算の誤差で1つ多くならないよう、わずかに引いてから切り上げる
	return math.ceil(k.Prewarm[gun] * bairitsu - 1e-9), math.ceil(k.MaxIdle[gun] * bairitsu - 1e-9)
end

-- 出す数の上限 jogen のある部隊へ走る増援と、上限を分ける（#532。合流すると増援の個体はその部隊の個体になるので、合わせて上限まで
-- にする）。present は部隊の今の個体の数、zoen は増援の部隊ごとの兵数。部隊の空きを、増援へ順に兵数まで渡し、部隊自身の上限は
-- その分だけ下げる。部隊の上限と、zoen と同じ並びの増援の上限を返す
function GeninKotai.jogenWakeru(jogen: number, present: number, zoen: { number }): (number, { number })
	local aki = math.max(jogen - present, 0)
	local jibun = jogen
	local result: { number } = {}
	for index, heisu in zoen do
		local watasu = math.clamp(heisu, 0, aki)
		result[index] = watasu
		aki -= watasu
		jibun -= watasu
	end
	return jibun, result
end

-- 両軍の部隊の目標を決めるための枠の計画。cap は両軍とパーティー全体の合計の上限、rate はまとまりの取り分のうち
-- 味方軍に回す割合の上限（0〜1）。共用枠の決まりは params.kyoyo（省くと Config.luau）。敵軍の目標は、味方軍が押さえている数を
-- 渡して tekiTargets で決める
function GeninKotai.planWaku(
	butai: { ButaiState },
	members: { KotaiHaibun.Member },
	cap: number,
	rate: number,
	params: Params?
): WakuPlan
	local jittaikaken = if params and params.jittaikaken then params.jittaikaken else Config.Jittaikaken
	local haibun = if params and params.haibun then params.haibun else Config.KotaiHaibun
	local kyoyo = if params then params.kyoyo else nil
	local whole = math.max(math.floor(cap), 0)
	local mikataRate = math.clamp(rate, 0, 1)
	local points = {}
	for _, member in members do
		table.insert(points, { x = member.x, z = member.z })
	end

	local mikataTargets: { [string]: number } = {}
	local distances: { [string]: number } = {}
	local heisuOf: { [string]: number } = {}
	local daseruOf: { [string]: number } = {}
	local presentOf: { [string]: number } = {}
	local gunOf: { [string]: Gun.Gun } = {}
	local tekiButai: { string } = {}
	local zoen: { [string]: boolean } = {}
	local kishu: { [string]: boolean } = {}
	local yusen: { [string]: boolean } = {}
	local sakiOf: { [string]: number } = {}
	local eligible: { KotaiHaibun.ButaiInput } = {}
	for _, entry in butai do
		local heisu = math.max(math.floor(entry.heisu), 0)
		heisuOf[entry.id] = heisu
		local jogen = entry.jogen
		daseruOf[entry.id] = if jogen and jogen >= 0 then math.min(heisu, math.floor(jogen)) else heisu
		presentOf[entry.id] = math.max(math.floor(entry.present), 0)
		gunOf[entry.id] = entry.gun
		if entry.zoen then
			zoen[entry.id] = true
		end
		if entry.kishu then
			kishu[entry.id] = true
		end
		if entry.zoen or entry.kishu then
			yusen[entry.id] = true
		end
		local saki = entry.saki
		if saki and saki >= 1 then
			sakiOf[entry.id] = math.floor(saki)
		end
		if entry.gun == "Mikatagun" then
			mikataTargets[entry.id] = 0
		else
			table.insert(tekiButai, entry.id)
		end
		local distance = Jittaikaken.nearestDistance({ x = entry.x, z = entry.z }, points)
		if distance then
			distances[entry.id] = distance
		end
		if heisu > 0 and Jittaikaken.shouldAppear(entry.present > 0, distance, jittaikaken) then
			table.insert(eligible, { id = entry.id, x = entry.x, z = entry.z, heisu = heisu })
		end
	end

	-- 出す対象の部隊は誰かから消滅の半径の内にいるので、数える距離にその半径を渡す
	local memberGroups = KotaiHaibun.group(members, haibun.GroupDistance)
	local groupOf = KotaiHaibun.assign(memberGroups, eligible, jittaikaken.DisappearRadius)

	local weights: { number } = {}
	local unlimited: { number } = {}
	for index, group in memberGroups do
		weights[index] = #group
		unlimited[index] = math.huge
	end
	local shares = KotaiHaibun.split(weights, unlimited, whole)

	local groups: { WakuGroup } = {}
	for index, group in memberGroups do
		local ids = {}
		for _, member in group do
			table.insert(ids, member.id)
		end
		-- 割合の掛け算の誤差で1つ少なくならないよう、わずかに足してから切り捨てる
		local mikataCap = math.floor(shares[index] * mikataRate + 1e-9)
		groups[index] = {
			members = ids,
			share = shares[index],
			mikataCap = mikataCap,
			kyoyo = GeninKotai.kyoyoOf(mikataCap, kyoyo),
			mikataHeisu = 0,
			tekiHeisu = 0,
			yusenHeisu = 0,
			demand = 0,
			quota = 0,
			mikataTarget = 0,
			sakidori = 0,
			hamidashi = 0,
			mikataWaku = 0,
			mikataButai = {},
			tekiButai = {},
			yusenButai = {},
		}
	end
	for _, entry in eligible do
		local index = groupOf[entry.id]
		if index then
			local group = groups[index]
			if gunOf[entry.id] == "Mikatagun" then
				group.mikataHeisu += daseruOf[entry.id]
				table.insert(group.mikataButai, entry.id)
				if yusen[entry.id] then
					group.yusenHeisu += daseruOf[entry.id]
					table.insert(group.yusenButai, entry.id)
				end
			else
				group.tekiHeisu += daseruOf[entry.id]
				table.insert(group.tekiButai, entry.id)
			end
		end
	end

	local demands: { number } = {}
	for index, group in groups do
		table.sort(group.mikataButai)
		table.sort(group.tekiButai)
		table.sort(group.yusenButai)
		-- ほかの味方軍の部隊は共用枠を除いた分までで数える（使われていない共用枠は需要に入らず、敵軍へ回る）。ただし、ほかの部隊の
		-- 目標より多く出ている個体が埋めている共用枠の分（はみ出し。#181）は需要に数える。枠 Q がまだ無いので、a を需要の分とした
		-- ときの先取りで数える
		local juyo = mikataJuyoOf(group)
		local _, sakidori =
			bunpai(group.mikataButai, heisuOf, daseruOf, yusen, juyo, if group.kyoyo > 0 then group.kyoyo else nil)
		local sakidoriMae: { [string]: number } = {}
		local sakidoriSum = 0
		for position, id in group.mikataButai do
			if yusen[id] then
				sakidoriMae[id] = sakidori[position]
				sakidoriSum += sakidori[position]
			end
		end
		local hokaKotai = hokaKotaiOf(group.mikataButai, sakidoriMae, presentOf)
		group.demand = group.tekiHeisu + juyo + hamidashiOf(group.kyoyo, juyo, sakidoriSum, hokaKotai, math.huge)
		demands[index] = group.demand
	end
	local quotas = KotaiHaibun.split(weights, demands, whole)
	local sakidoriOf: { [string]: number } = {}
	for index, group in groups do
		group.quota = quotas[index]
		group.mikataTarget = math.min(mikataJuyoOf(group), group.quota)
		-- 増援・奇襲中の伏兵の部隊へ先取りの p まで先に分け、残りを全部の部隊へ通常の配分で分ける（#181・#113 の PM判断
		-- 2026-10-24 11:52）。先取りの後の分は mikataJuyoOf で c − k までになっている
		local targets, sakidori = bunpai(
			group.mikataButai,
			heisuOf,
			daseruOf,
			yusen,
			group.mikataTarget,
			if group.kyoyo > 0 then group.kyoyo else nil,
			sakiOf
		)
		for position, id in group.mikataButai do
			mikataTargets[id] = targets[position]
			if yusen[id] then
				sakidoriOf[id] = sakidori[position]
				group.sakidori += sakidori[position]
			end
		end
		group.hamidashi = hamidashiOf(
			group.kyoyo,
			group.mikataTarget,
			group.sakidori,
			hokaKotaiOf(group.mikataButai, sakidoriOf, presentOf),
			group.quota
		)
		group.mikataWaku = group.mikataTarget + group.hamidashi
	end

	return {
		mikataTargets = mikataTargets,
		distances = distances,
		groupOf = groupOf,
		heisuOf = heisuOf,
		daseruOf = daseruOf,
		tekiButai = tekiButai,
		zoen = zoen,
		kishu = kishu,
		yusen = yusen,
		sakiOf = sakiOf,
		sakidoriOf = sakidoriOf,
		groups = groups,
	}
end

-- まとまり index の味方軍の予算の上限 a + x と、はみ出し x（冒頭の「はみ出し」。#181 の PM判断 2026-10-24 15:45）。present は部隊 ID
-- ごとの今出ている数（無ければ 0）で、x は今の出ている数で数え直す。味方軍の予算は a + x − まとまりの味方軍の出ている数
-- （fill・updateRequests）。まとまりが無ければ 0, 0
function GeninKotai.mikataWakuOf(plan: WakuPlan, index: number, present: { [string]: number }): (number, number)
	local group = plan.groups[index]
	if not group then
		return 0, 0
	end
	local hamidashi = hamidashiOf(
		group.kyoyo,
		group.mikataTarget,
		group.sakidori,
		hokaKotaiOf(group.mikataButai, plan.sakidoriOf, present),
		group.quota
	)
	return group.mikataTarget + hamidashi, hamidashi
end

-- まとまりごとの、味方軍が押さえている数。味方軍の部隊ごとの max(出ている数, min(目標, 出ている数 + 返却の求め)) の合計。
-- present と requested は部隊 ID から引く（無ければ 0）。まだ出ていない味方軍の目標は、求めた分しか数えない。
-- 目標より多く出ている部隊（視界の中で戻せない個体）は、出ている数をそのまま数える
function GeninKotai.heldOf(plan: WakuPlan, present: { [string]: number }, requested: { [string]: number }): { number }
	local result: { number } = {}
	for index, group in plan.groups do
		local total = 0
		for _, id in group.mikataButai do
			local target = plan.mikataTargets[id] or 0
			local count = present[id] or 0
			total += math.max(count, math.min(target, count + (requested[id] or 0)))
		end
		result[index] = total
	end
	return result
end

-- 敵軍の部隊ごとの目標。held はまとまりごとの味方軍が押さえている数（heldOf）で、0〜Q に収めて使う。
-- 敵軍の枠 C = Q − h を、まとまりの中の敵軍の部隊へ兵数の比で分ける（部隊の目標は兵数を超えない。将へ走る増援の部隊と奇襲の戦いの
-- 間の伏兵部隊へ先に兵数まで分ける。#181・#113。その次に、先に出す数のある部隊へその数まで分ける。#356）
function GeninKotai.tekiTargets(plan: WakuPlan, held: { number }): TekiPlan
	local targets: { [string]: number } = {}
	for _, id in plan.tekiButai do
		targets[id] = 0
	end
	local heldResult: { number } = {}
	local quotas: { number } = {}
	for index, group in plan.groups do
		local h = math.clamp(math.floor(held[index] or 0), 0, group.quota)
		local quota = group.quota - h
		heldResult[index] = h
		quotas[index] = quota
		local shares = bunpai(group.tekiButai, plan.heisuOf, plan.daseruOf, plan.yusen, quota, nil, plan.sakiOf)
		for position, id in group.tekiButai do
			targets[id] = shares[position]
		end
	end
	return { targets = targets, held = heldResult, quotas = quotas }
end

-- 味方軍の部隊の、返却の求めの次の数（無ければ nil）。
-- - 目標が 0 以下なら取り消し、足りない数が 0 なら外す
-- - 今出せない（出せる位置が無いか、まとまりの味方軍の予算が 0）なら取り下げる（予約は数えず、補充も止めない）
-- - 増やす番なら step 増やし、そうでなければ保つ。どちらも足りない数とまとまりの味方軍の予算を超えない
function GeninKotai.updateRequest(input: RequestInput): number?
	if input.target <= 0 then
		return nil
	end
	local short = math.max(input.target - input.present, 0)
	if short <= 0 or not input.spawnable or input.budget <= 0 then
		return nil
	end
	local limit = math.min(short, input.budget)
	local base = math.max(input.prev or 0, 0)
	local nextValue = if input.grow then math.min(limit, base + math.max(input.step, 0)) else math.min(limit, base)
	return if nextValue > 0 then nextValue else nil
end

-- 2つのまとまりのメンバー（名前の一覧）が1人でも重なるか。重なれば、味方軍の部隊は同じまとまりにいるとみなし、
-- 返却の求めを引き継ぐ（メンバーが倒れた・合流した・離れただけでは積み直さない）
function GeninKotai.sharesMember(a: { string }, b: { string }): boolean
	for _, name in a do
		if table.find(b, name) then
			return true
		end
	end
	return false
end

-- まとまりごとの、敵軍の補充を止めているか（返却を求めている味方軍の部隊がいる）
function GeninKotai.hojuStopped(plan: WakuPlan, requested: { [string]: number }): { boolean }
	local result: { boolean } = {}
	for index, group in plan.groups do
		local stopped = false
		for _, id in group.mikataButai do
			if (requested[id] or 0) > 0 then
				stopped = true
				break
			end
		end
		result[index] = stopped
	end
	return result
end

-- 味方軍の部隊ごとの返却の求めを、1回の判断ぶん進める。present は部隊 ID ごとの今出ている数、prev は前の判断の求め、
-- spawnable(id) はその部隊の周りに視界の外に出せる位置があるか（足りない数があり、まとまりの味方軍の予算が 1 以上で、
-- 求めているか、まとまりの前の返却が済んでいる部隊についてだけ呼ぶ）、step は増やす数。
-- - メンバーが1人も重ならないまとまりへ移った部隊は、前の求めを 0 から積み直す
-- - まとまりの前の返却が済んでいれば（まとまりの敵軍の出ている数の合計 ≤ 前の求めで決めた敵軍の目標の合計）、
--   増やせる部隊のうち足りない数の多い1部隊（同じなら ID の順）だけを step 増やす
-- - 出す対象でない部隊（目標 0）と、いなくなった部隊の求めは残さない
-- 次の求めと、味方軍の部隊ごとの移り変わり（記録用）を返す
function GeninKotai.updateRequests(
	plan: WakuPlan,
	present: { [string]: number },
	prev: Requests,
	spawnable: (id: string) -> boolean,
	step: number
): (Requests, { [string]: RequestNote })
	-- 前のまとまりとメンバーが重ならないまとまりへ移った部隊は、前の求めを数えない
	local base: { [string]: number } = {}
	local movedFrom: { [string]: { string } } = {}
	for id, count in prev.counts do
		local index = plan.groupOf[id]
		local previous = prev.members[id]
		if index and plan.mikataTargets[id] then
			if previous and not GeninKotai.sharesMember(previous, plan.groups[index].members) then
				movedFrom[id] = previous
			else
				base[id] = count
			end
		end
	end
	local done = {}
	local before = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, base))
	for index, group in plan.groups do
		local tekiPresent, tekiTarget = 0, 0
		for _, id in group.tekiButai do
			tekiPresent += present[id] or 0
			tekiTarget += before.targets[id] or 0
		end
		done[index] = tekiPresent <= tekiTarget
	end

	local counts: { [string]: number } = {}
	local members: { [string]: { string } } = {}
	local notes: { [string]: RequestNote } = {}
	for id, target in plan.mikataTargets do
		notes[id] = {
			-- まとまりに入らない部隊（目標 0）の前の求めも、取り消したことが分かるよう入れる
			before = if movedFrom[id] then nil else prev.counts[id],
			after = nil,
			target = target,
			present = present[id] or 0,
			budget = 0,
			spawnable = nil,
			movedFrom = movedFrom[id],
			movedCount = if movedFrom[id] then prev.counts[id] else nil,
		}
	end
	for index, group in plan.groups do
		local mikataPresent = 0
		for _, id in group.mikataButai do
			mikataPresent += present[id] or 0
		end
		-- 予算の上限は a + はみ出し（#181。使われていない共用枠をほかの部隊の見えている個体が埋めていても、先取りの分を二重に引かない）
		local budget = math.max(GeninKotai.mikataWakuOf(plan, index, present) - mikataPresent, 0)
		-- 今出せる部隊を確かめ、まとまりで増やす1部隊を選ぶ
		local grower: string? = nil
		local growerShort = 0
		for _, id in group.mikataButai do
			local note = notes[id]
			note.budget = budget
			local short = math.max(note.target - note.present, 0)
			-- 求めていない部隊は、前の返却が済んでいなければ求めを始められないので、位置を確かめない
			if note.target > 0 and short > 0 and budget > 0 and (base[id] ~= nil or done[index]) then
				note.spawnable = spawnable(id)
				local room = math.min(short, budget) > (base[id] or 0)
				if note.spawnable and room and done[index] then
					if grower == nil or short > growerShort or (short == growerShort and id < (grower :: string)) then
						grower, growerShort = id, short
					end
				end
			end
		end
		for _, id in group.mikataButai do
			local note = notes[id]
			note.after = GeninKotai.updateRequest({
				prev = base[id],
				target = note.target,
				present = note.present,
				spawnable = note.spawnable == true,
				budget = budget,
				grow = grower == id,
				step = step,
			})
			local after = note.after
			if after then
				counts[id] = after
				members[id] = group.members
			end
		end
	end
	return { counts = counts, members = members }, notes
end

-- 目標より多い個体を戻すときの候補。item は呼ぶ側の個体（体のモデルなど）、butai はその部隊 ID、
-- distance は戦場を見ている出撃メンバーまでの一番近い水平の距離、zoen は将へ走る増援の部隊の個体か（ほかの候補より後に見る。#181）
export type ReturnCandidate<T> = { item: T, butai: string, distance: number, zoen: boolean? }

-- 戻す個体を、出撃メンバーから遠い順に count 体まで選ぶ（同じ距離なら部隊 ID の順、同じ部隊なら渡した順）。
-- 将へ走る増援の個体（zoen）は、ほかの候補をすべて見た後に、その中で遠い順に見る（#181 の PM判断 2026-10-23 17:45。遠い順だけだと、
-- 将の後ろから走って来る増援の個体が先に戻る）。
-- canReturn が false の候補（戻してはいけない個体。決まりは pickGroupReturns の canPop と canReclaim）は飛ばして、
-- 次に遠い候補を見る。
-- 戻せる候補が足りなければ、戻せる分だけを選ぶ。count 体を選び終えたら canReturn を呼ばない。選んだ候補を見た順に返す
function GeninKotai.pickReturns<T>(
	candidates: { ReturnCandidate<T> },
	count: number,
	canReturn: (ReturnCandidate<T>) -> boolean
): { ReturnCandidate<T> }
	local order = {}
	for index, candidate in candidates do
		table.insert(order, { candidate = candidate, index = index })
	end
	table.sort(order, function(a, b)
		local zoenA, zoenB = a.candidate.zoen == true, b.candidate.zoen == true
		if zoenA ~= zoenB then
			return zoenB
		end
		if a.candidate.distance ~= b.candidate.distance then
			return a.candidate.distance > b.candidate.distance
		end
		if a.candidate.butai ~= b.candidate.butai then
			return a.candidate.butai < b.candidate.butai
		end
		return a.index < b.index
	end)
	local limit = math.max(math.floor(count), 0)
	local picked: { ReturnCandidate<T> } = {}
	for _, entry in order do
		if #picked >= limit then
			break
		end
		if canReturn(entry.candidate) then
			table.insert(picked, entry.candidate)
		end
	end
	return picked
end

-- 部隊の位置から距離 inner〜outer の輪の中に、面積で一様に位置を選ぶときの、部隊の位置からの距離。u は 0〜1 の乱数。
-- inner が 0 なら円の中（部隊の周りの Spread の円）。outer が inner より小さければ inner を返す
function GeninKotai.ringReach(u: number, inner: number, outer: number): number
	local near = math.max(inner, 0)
	local far = math.max(outer, near)
	return math.sqrt(near * near + math.clamp(u, 0, 1) * (far * far - near * near))
end

-- 空待ちの判定に使う、拠点の様子
export type KaramachiKyoten = {
	id: string,
	-- 敵軍の拠点か（空待ちを見るのは敵軍の拠点だけ）
	tekigun: boolean,
	-- 範囲の中に倒れていない出撃メンバーがいるか
	memberInside: boolean,
	-- 範囲の中にいる敵軍の部隊（潜んでいる伏兵を除く）の兵数の合計と、出ている個体の数の合計
	heisu: number,
	present: number,
}

-- 拠点ごとの空待ちを1回の判断ぶん進める（#76）。空待ちは、敵軍の拠点の範囲の中に出撃メンバーがいて、その拠点の敵軍の部隊に
-- 兵数が残るのに、個体が1体も出ていない状態。攻撃できる敵が出ず、守備がいるので耐久も減らない（守備のいない拠点の減少は
-- 守備の兵数が 0 のときだけ）。since は拠点 ID ごとの空待ちが始まった時刻（前の判断の結果）、now は今の時刻、wait は
-- 視界の中に出してよくなるまでの秒数。次の since と、wait 秒以上続いた拠点 ID の集合（視界の中にも出してよい）を返す
function GeninKotai.updateKaramachi(
	kyotenList: { KaramachiKyoten },
	since: { [string]: number },
	now: number,
	wait: number
): ({ [string]: number }, { [string]: boolean })
	local nextSince: { [string]: number } = {}
	local allowed: { [string]: boolean } = {}
	for _, kyoten in kyotenList do
		if kyoten.tekigun and kyoten.memberInside and kyoten.heisu > 0 and kyoten.present <= 0 then
			local start = since[kyoten.id] or now
			nextSince[kyoten.id] = start
			if now - start >= wait then
				allowed[kyoten.id] = true
			end
		end
	end
	return nextSince, allowed
end

-- 出し入れしてよい位置か（出す・目標より多い個体を戻す、の決まり。#81）。誰の視界にもかからないか（seen が false）、
-- 戦場を見ているメンバー全員から PopDistance より遠い（far）なら出し入れしてよい（遠い位置は実体化圏の縁で目立たないので、
-- 視界の中でもよい）。GeninKotaiService の popSafe はこの決まりで決める
function GeninKotai.canPop(seen: boolean, far: boolean): boolean
	return far or not seen
end

-- 味方軍の枠を空けるために、敵軍の個体を部隊へ戻してよいか（#82）。視界の外の個体だけ。遠くても視界の中の個体は消さず、
-- 戻せる個体が無ければ、空きが出るまで味方軍が待つ
function GeninKotai.canReclaim(seen: boolean): boolean
	return not seen
end

-- 部隊の周りと輪に視界の外の位置が無いときに、視界の中にも煙玉で出してよい理由。Karamachi は空待ちが続いた拠点の敵軍の部隊（#76）、
-- Zoen は将へ走る増援の部隊（#181）
export type Kemuri = "Karamachi" | "Zoen"

-- 視界の中にも煙玉で出してよいか（karamachi は空待ちが続いた拠点の部隊か、zoen は将へ走る増援の部隊か）。出してよければその理由、
-- だめなら nil。個体を出すときと、味方軍の部隊が返却を求めるかを決める「今出せるか」の両方で同じ決まりを使う（#181 の PM判断
-- 2026-10-23 17:45。前は「今出せるか」が煙玉を数えず、周りがすべて視界の中の増援の部隊は、出せるのに返却を求めなかった）
function GeninKotai.kemuriOf(karamachi: boolean, zoen: boolean): Kemuri?
	if karamachi then
		return "Karamachi"
	end
	return if zoen then "Zoen" else nil
end

-- 将へ走る増援の部隊の個体が目標に足りない理由の手がかり（#181 の PM判断 2026-10-23 17:45 の確認用。窓口の DumpZoenWaku。動きは変えない）。
-- Taru は目標まで出ている、Mokuhyo0 は目標が 0（実体化圏の外など）、Zentai は全体の上限まで出ている、Matomari はまとまりの枠が
-- 埋まっている、Mikata は味方軍の枠が埋まっている（味方軍だけ）、Dasenai は枠は空いているのに出ていない（出す位置が無いか、
-- 次の判断を待っている）
export type AkiRiyu = "Taru" | "Mokuhyo0" | "Zentai" | "Matomari" | "Mikata" | "Dasenai"

export type AkiInput = {
	target: number,
	present: number,
	-- 全体の空き（上限 − 出ている総数）、まとまりの空き（枠 Q − まとまりの出ている数）、味方軍の空き（味方軍の目標の合計 a +
	-- はみ出し − まとまりの味方軍の出ている数。mikataWakuOf。敵軍の部隊は nil）
	zentai: number,
	matomari: number,
	mikata: number?,
}

function GeninKotai.akiRiyuOf(input: AkiInput): AkiRiyu
	if input.target <= 0 then
		return "Mokuhyo0"
	end
	if input.present >= input.target then
		return "Taru"
	end
	if input.zentai <= 0 then
		return "Zentai"
	end
	if input.matomari <= 0 then
		return "Matomari"
	end
	local mikata = input.mikata
	if mikata and mikata <= 0 then
		return "Mikata"
	end
	return "Dasenai"
end

-- まとまり index の敵軍の個体を部隊へ戻す数の内訳。present はまとまりの敵軍の部隊の出ている数の合計（倒れかけの個体を含む）、
-- dying はそのうちの倒れかけの個体の数（すぐに表から外れるので戻さない）。
-- - normal: 味方軍が何も押さえていないとき（h = 0）の敵軍の目標の合計（枠 Q を兵数の比で分けた数の合計）より多い分。
--   まとまりの枠が減った・部隊がまとまりから外れたなど、味方軍によらず戻す数で、出し入れの決まり（canPop）で戻す
-- - reclaim: 味方軍が押さえている数 h の分だけ減った敵軍の目標の分。味方軍の枠を空けるために戻す数で、視界の外の個体だけを戻す
--   （canReclaim）
-- 倒れかけの分は normal から先に引く。normal + reclaim は max(出ている数 − 倒れかけ − 敵軍の目標の合計, 0)
function GeninKotai.returnCounts(
	plan: WakuPlan,
	teki: TekiPlan,
	index: number,
	present: number,
	dying: number
): (number, number)
	local group = plan.groups[index]
	if not group then
		return 0, 0
	end
	local heisuList, daseruList = {}, {}
	local target = 0
	for _, id in group.tekiButai do
		table.insert(heisuList, plan.heisuOf[id])
		table.insert(daseruList, plan.daseruOf[id])
		target += teki.targets[id] or 0
	end
	-- 味方軍が押さえていないときの敵軍の目標の合計（tekiTargets と同じ分け方で、枠 Q をそのまま分けた合計。増援の部隊へ先に
	-- 分けても合計は同じ）
	local free = 0
	for _, share in KotaiHaibun.split(heisuList, daseruList, group.quota) do
		free += share
	end
	local alive = present - math.max(dying, 0)
	local total = math.max(alive - target, 0)
	local normal = math.min(math.max(alive - free, 0), total)
	return normal, total - normal
end

-- まとまりの敵軍の個体から、部隊へ戻す個体を選ぶ（returnCounts の内訳で）。候補は出撃メンバーから遠い順に見る（pickReturns）。
-- - reclaim 体は、視界の外の候補（canReclaim）だけから選ぶ。遠くても視界の中の個体は、味方軍の枠のためには消さない
-- - normal 体は、残りの候補のうち、出し入れしてよい候補（canPop）から選ぶ
-- reclaim を先に選ぶ（どちらにも使える視界の外の候補を normal に先に取られ、reclaim に視界の中の候補しか残らないのを防ぐ）。
-- isSeen と isFar は候補ごとの視界と遠さで、呼ぶ側が決める（見る必要のある候補にだけ、1回ずつ呼ぶ）。
-- 将へ走る増援の個体（zoen）は、どちらでもほかの候補の後に見る（#181）。
-- 選んだ候補を遠い順に返し、そのうち reclaim で選んだ数と、reclaim で選んだ候補の集合を添える
function GeninKotai.pickGroupReturns<T>(
	candidates: { ReturnCandidate<T> },
	normal: number,
	reclaim: number,
	isSeen: (ReturnCandidate<T>) -> boolean,
	isFar: (ReturnCandidate<T>) -> boolean
): ({ ReturnCandidate<T> }, number, { [ReturnCandidate<T>]: boolean })
	local seenOf: { [ReturnCandidate<T>]: boolean } = {}
	local function seen(candidate: ReturnCandidate<T>): boolean
		local cached = seenOf[candidate]
		if cached == nil then
			cached = isSeen(candidate)
			seenOf[candidate] = cached
		end
		return cached
	end
	local reclaimed = GeninKotai.pickReturns(candidates, reclaim, function(candidate): boolean
		return GeninKotai.canReclaim(seen(candidate))
	end)
	local taken: { [ReturnCandidate<T>]: boolean } = {}
	for _, candidate in reclaimed do
		taken[candidate] = true
	end
	local rest: { ReturnCandidate<T> } = {}
	for _, candidate in candidates do
		if not taken[candidate] then
			table.insert(rest, candidate)
		end
	end
	local normals = GeninKotai.pickReturns(rest, normal, function(candidate): boolean
		-- 視界の外なら遠さを見ない
		local isSeenNow = seen(candidate)
		return GeninKotai.canPop(isSeenNow, isSeenNow and isFar(candidate))
	end)
	local order: { [ReturnCandidate<T>]: number } = {}
	for index, candidate in candidates do
		order[candidate] = index
	end
	local picked: { ReturnCandidate<T> } = table.clone(reclaimed)
	for _, candidate in normals do
		table.insert(picked, candidate)
	end
	table.sort(picked, function(a, b)
		if a.distance ~= b.distance then
			return a.distance > b.distance
		end
		if a.butai ~= b.butai then
			return a.butai < b.butai
		end
		return order[a] < order[b]
	end)
	return picked, #reclaimed, taken
end

type Need = { id: string, group: number, mikata: boolean, yusen: boolean, saki: boolean, missing: number }

-- 1回の fill の内訳（#76 の負荷の記録が、上限に届かない理由を数えるのに使う）。want は出しに行った数、spawned は出した数、
-- miokuri は出す位置が無く出せなかった数（spawn が少なく返した分と、その部隊の全体の予算で抑えた分）、yosan は全体の予算が
-- 尽きてこの判断では出しに行かなかった数（足りない数を、まとまりの予算と味方軍の予算で抑えた数のうち、全体の予算を超えた分。
-- 同じまとまりの予算を二度数えない）
export type FillNote = { want: number, spawned: number, miokuri: number, yosan: number }

-- 目標に足りない部隊へ出す数を決め、spawn(部隊 ID, 出したい数) を呼ぶ。spawn は実際に出した数を返す
-- （視界の外に出せる位置が無ければ少ない）。present は部隊 ID ごとの今出ている数、budget は全体の予算
-- （1回の判断の上限と、cap − 出ている総数の小さい方）。
-- 味方軍の足りない部隊を先に（将へ走る増援の部隊と奇襲の戦いの間の伏兵部隊を先に。次に足りない数の多い順、同じなら ID の順。
-- #181・#113）、次に敵軍の足りない部隊を同じ順に回る（空いた枠は、近くの増援・伏兵の部隊へ先に出す）。
-- まとまりの予算（Q − まとまりの出ている数）、味方軍の予算（a + はみ出し − まとまりの味方軍の出ている数）、全体の予算を超えない。
-- 補充を止めているまとまり（hojuStopped）の敵軍には出さない。tomeNokori が true なら、止めているまとまりの敵軍にも、
-- 味方軍の目標の分を残した枠の空き（Q − max(a + はみ出し, 味方軍が押さえている数 h) − 敵軍の出ている数）までは出す（冒頭の
-- 「枠の返却」。#203）。先に出す数のある部隊（plan.sakiOf。#356）は、軍ごとに増援・伏兵の次に回り、止めているまとまりの敵軍でも、
-- 先に出す数に足りない分だけ同じ空きまでは出す（冒頭の「先に出す数」）。
-- tekiNokori はまとまりごとの、敵軍の個体を出す速さの上限の残り（#481。TekiShutsugenJogen.nokoriOf）で、まとまりの敵軍へ出す数は
-- これを超えない（味方軍は抑えない。nil なら上限なし）。部隊 ID ごとに出した数と、内訳（FillNote）と、まとまりごとの上限で
-- 見送った数（まとまりの敵軍の足りない数を、まとまりの枠の残りと全体の予算 budget で抑えた数のうち、上限の残りを超えた分。
-- 味方軍が先に使う予算と出す位置は数えない。tekiNokori が nil なら空）を返す
function GeninKotai.fill(
	plan: WakuPlan,
	teki: TekiPlan,
	present: { [string]: number },
	requested: { [string]: number },
	budget: number,
	spawn: (id: string, want: number) -> number,
	tomeNokori: boolean?,
	tekiNokori: { number }?
): ({ [string]: number }, FillNote, { number })
	local stopped = GeninKotai.hojuStopped(plan, requested)
	local jogenMiokuri: { number } = {}
	local groupBudget: { number } = {}
	local mikataBudget: { number } = {}
	-- 補充を止めているまとまりの、敵軍へ出せる数の残り（止めていないまとまりは制限なし）
	local tekiBudget: { number } = {}
	local needs: { Need } = {}
	for index, group in plan.groups do
		local mikataPresent, tekiPresent = 0, 0
		-- まとまりの敵軍の部隊の、出しに行ける足りない数の和（上限で見送った数を数える）
		local tekiFusoku = 0
		for _, id in group.mikataButai do
			mikataPresent += present[id] or 0
			local missing = (plan.mikataTargets[id] or 0) - (present[id] or 0)
			if missing > 0 then
				table.insert(needs, {
					id = id,
					group = index,
					mikata = true,
					yusen = plan.yusen[id] == true,
					saki = (plan.sakiOf[id] or 0) > (present[id] or 0),
					missing = missing,
				})
			end
		end
		for _, id in group.tekiButai do
			tekiPresent += present[id] or 0
			local missing = (teki.targets[id] or 0) - (present[id] or 0)
			-- 先に出す数に足りない分（欄の無い部隊は 0）
			local sakiNokori = (plan.sakiOf[id] or 0) - (present[id] or 0)
			if missing > 0 and (not stopped[index] or tomeNokori) then
				tekiFusoku += missing
				table.insert(needs, {
					id = id,
					group = index,
					mikata = false,
					yusen = plan.yusen[id] == true,
					saki = sakiNokori > 0,
					missing = missing,
				})
			elseif missing > 0 and sakiNokori > 0 then
				tekiFusoku += math.min(missing, sakiNokori)
				-- 補充を止めているまとまりでも、先に出す数に足りない分だけは回る（出せるのは下の tekiBudget まで）
				table.insert(needs, {
					id = id,
					group = index,
					mikata = false,
					yusen = plan.yusen[id] == true,
					saki = true,
					missing = math.min(missing, sakiNokori),
				})
			end
		end
		groupBudget[index] = math.max(group.quota - mikataPresent - tekiPresent, 0)
		-- 目標が減った味方軍の部隊の個体が視界の中で戻せずに残る間は、ほかの味方軍の部隊へ出さない。上限は a + はみ出し（#181。
		-- はみ出しがあるときの予算は増援・伏兵の先取りの足りない分を超えず、出す順の先の増援・伏兵が使う）
		local mikataWaku = (GeninKotai.mikataWakuOf(plan, index, present))
		mikataBudget[index] = math.max(mikataWaku - mikataPresent, 0)
		tekiBudget[index] = if stopped[index]
			then math.max(group.quota - math.max(mikataWaku, teki.held[index] or 0) - tekiPresent, 0)
			else math.huge
		local nokori = if tekiNokori then tekiNokori[index] else nil
		if nokori then
			jogenMiokuri[index] = TekiShutsugenJogen.miokuriOf(
				math.min(tekiFusoku, groupBudget[index], tekiBudget[index], math.max(math.floor(budget), 0)),
				nokori
			)
			tekiBudget[index] = math.min(tekiBudget[index], math.max(math.floor(nokori), 0))
		end
	end
	table.sort(needs, function(a, b)
		if a.mikata ~= b.mikata then
			return a.mikata
		end
		if a.yusen ~= b.yusen then
			return a.yusen
		end
		if a.saki ~= b.saki then
			return a.saki
		end
		if a.missing ~= b.missing then
			return a.missing > b.missing
		end
		return a.id < b.id
	end)

	local remaining = math.max(math.floor(budget), 0)
	local spawnedOf: { [string]: number } = {}
	local note: FillNote = { want = 0, spawned = 0, miokuri = 0, yosan = 0 }
	-- yosan を数えるための、まとまりと味方軍の予算の残り。出しに行かなかった数も出したことにして引き、同じ予算を二度数えない
	-- （出す数の決め方は groupBudget と mikataBudget のまま）
	local yosanGroup = table.clone(groupBudget)
	local yosanMikata = table.clone(mikataBudget)
	local yosanTeki = table.clone(tekiBudget)
	for _, need in needs do
		-- 全体の予算が尽きた後も、出しに行かなかった数を数えるために回る（spawn は呼ばない）
		local limit = math.min(need.missing, groupBudget[need.group])
		local yosanLimit = math.min(need.missing, yosanGroup[need.group])
		if need.mikata then
			limit = math.min(limit, mikataBudget[need.group])
			yosanLimit = math.min(yosanLimit, yosanMikata[need.group])
		else
			limit = math.min(limit, tekiBudget[need.group])
			yosanLimit = math.min(yosanLimit, yosanTeki[need.group])
		end
		local want = math.min(limit, remaining)
		local cut = math.max(yosanLimit - want, 0)
		local spawned = 0
		if want > 0 then
			spawned = math.clamp(math.floor(spawn(need.id, want)), 0, want)
			spawnedOf[need.id] = spawned
			groupBudget[need.group] -= spawned
			remaining -= spawned
			if need.mikata then
				mikataBudget[need.group] -= spawned
			else
				tekiBudget[need.group] -= spawned
			end
			note.want += want
			note.spawned += spawned
			note.miokuri += want - spawned
		end
		if want > 0 and spawned < want then
			-- 出しに行った数も出せなかった部隊（周りに出す位置が無い）は、予算があっても出せないので、予算で抑えた分も見送りに数える
			note.miokuri += cut
		else
			note.yosan += cut
		end
		yosanGroup[need.group] = math.max(yosanGroup[need.group] - cut - spawned, 0)
		if need.mikata then
			yosanMikata[need.group] = math.max(yosanMikata[need.group] - cut - spawned, 0)
		else
			yosanTeki[need.group] = math.max(yosanTeki[need.group] - cut - spawned, 0)
		end
	end
	return spawnedOf, note, jogenMiokuri
end

return GeninKotai
