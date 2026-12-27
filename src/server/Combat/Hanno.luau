--!strict
-- 攻撃を受けた NPC の個体の反応。両軍の下忍の個体と窓口で出した敵（EnemyService）と、上忍・首領の個体（JoninKotaiService）が共有する。
-- 数値は Config.luau の EnemyReaction 節、吹き飛びと打ち上げの軌道は ReplicatedStorage.Shared.Trajectory にある。
--
-- - のけぞりの攻撃を地上で受けると、下忍は Flinch 秒だけ動かず攻撃もしない（最中に受けたら、受けた時刻から Flinch 秒やり直す）
-- - 上忍と首領（個体ののけぞりの窓 hirumi を渡した体。Config.luau の Hirumi 節）は、地上でのけぞりの攻撃を受けたら、
--   ReplicatedStorage.Shared.Hirumi が決めた時刻までのけぞる。1つの連なりでのけぞった秒数の合計を使い切った後の踏ん張る間と、
--   明示的に耐える間（react の taeru。耐える型と、踏ん張る間に出し始めた型の判定の終わりまで）は、のけぞらずに押し戻しもせず
--   踏ん張る（#99 の PM判断 2026-10-30「敵がひるまない」）。下忍の体の斬り（react の oshiDake。単騎の上忍。#102）では
--   のけぞらせず、押し戻すだけにする（今までどおり）。吹き飛び・打ち上げの後の起き上がりが明けたら、窓に知らせる（連なりの続き）
-- - のけぞりの攻撃を地上で受けると、踏ん張るとき（下の鬼神化と、上忍と首領の踏ん張る間）のほかは、攻撃元から離れる向きへ
--   個体ごとの距離（pushDistance。下忍は EnemyReaction 節の FlinchPush、上忍と首領は JoninFlinchPush）を FlinchPushTime 秒で
--   押し戻す（#99 の PM判断 2026-10-23。計算は ReplicatedStorage.Shared.Oshimodoshi）。押し戻しは移動だけで、反応の状態（busy）は
--   のけぞりが決める（下忍の体の斬りを受けた上忍と首領は、押し戻されるだけで型を続ける）。
--   固定せずに、HumanoidRootPart にフレームごとの差分を足して動かす（歩く・向き直すほかの書き込みと重なっても打ち消さない）。
--   押し戻す向きの壁（受ける側の衝突のグループで止まる面。地面や建物・道の障壁・受ける側の軍を止める落石の岩）までの距離を
--   始めに1回だけ光線で測り、体の半径を残して打ち切る（壁を抜けない。打ち切るのは距離だけで、ダメージは足さない）。
--   押し戻しの間に次の当たりを受けたら、そこから押し直す。飛ぶ・倒れる・消えるときは押し戻しをやめる
-- - 敵のガードの構えで防いだ当たり（#108 の PM判断 2026-11-04 20:48）は guardOshi で押し戻す。反応の状態は変えず（のけぞらない）、移動だけ。距離と秒はプレイヤーの
--   ガードと共通（ReplicatedStorage.Shared.GuardOshi）で、壁と足元の床の端の手前で距離だけを打ち切る（FumikomiDosa.reach）
-- - のけぞらない状態（noFlinch。秘計の鬼神化の上忍と首領）は、地上でのけぞりの攻撃を受けても押し戻さずに踏ん張り、
--   攻撃元の側の琥珀の筆の輪（Vfx.funbari）で、当たったが耐えたことを見せる
-- - 吹き飛びと打ち上げは、物理演算に任せず、初速と重力から決めた軌道で動かす。初速には個体ごとの倍率（scale）を掛ける。
--   飛んでいる間は HumanoidRootPart を固定し、フレームごとに軌道の位置へ置く
-- - 空中で攻撃を受けたら、その位置から軌道をやり直す（追撃で再び浮く）。空中でののけぞりは浮かせ直す。
--   のけぞらない状態は、空中でのけぞりの攻撃を受けても浮かせ直さず、今の軌道のまま落ちる（吹き飛びと打ち上げはやり直す。
--   Trajectory.hitVelocity。#99 の PM判断 2026-10-28「鬼神化中の上忍・首領は空中でも通常Flinchで浮かせ直さない」）。
--   浮かせ直した回数は ukaseNaoshi に数える（窓口の確認用）
-- - 落ちている途中で足が地面（真下へ当てた光線。Ground.raycast）に届いたら着地し、仰向けに倒れる（ダウン）。
--   Down 秒たったら起き上がり、GetUp 秒たったら固定を外して動き出す。倒れている間に吹き飛びか打ち上げを受けると、また飛ぶ
-- - 飛んでいる間は、前のフレームの位置から今の位置へ光線を当て、物に当たったら手前で止める。床（上を向いた面）なら
--   そこに着地し、壁や天井なら面から少し離して、面へ向かう速さを消して面に沿って滑らせる（壁や屋根を通り抜けない）。
--   急な面（壁）の上には着地しない。床の無い急な面の間などで MAX_FLIGHT_TIME 秒たっても着地しなければ、その場に倒れる。
--   光線は当たり判定の無い部品（CanCollide が false）と、excludeFolder で渡したフォルダ（個体を置くフォルダ）には当てない
-- - 秘計の落石の岩（タグ Ground.IGNORE_TAG。地面の高さの計算から外してあるので Ground.raycast は当たらない）は、飛んでいる体の
--   衝突のグループで当てるもう1本の光線で探し、その体を止める岩を壁にする（#99 の PM判断 2026-10-23「壁・道の障壁・永続落石を
--   抜けない」。#114 の PM判断 2026-10-24 から、岩はどちらの軍の体も止める）。岩は上に足場の無い作りなので、岩には着地しない
--   （Trajectory.contactOf）。柱の切り立った面に当たったら、体の半径だけ岩から離して面に沿って落とし（岩の前に倒れる）、
--   頂の上を向いた面に当たったら、面に沿って滑らせ、岩から離れる水平の速さを EnemyReaction 節の RockSlideOff 以上にして
--   岩の外へ滑り落とす。着地の床は今までどおり Ground.raycast で探す（岩を床にしない）。岩の光線は、岩が1つも無ければ当てない
-- - 倒された個体（Humanoid の体力が 0）は、飛んでいれば着地まで飛び、倒れたまま残る。
--   倒れている間か起き上がる途中で倒されても、倒れたまま残る
-- - 立ったまま倒された骨の体の下忍（#142）と上忍・首領（#143）は、nekasu でその場に倒す（足の下に床が無ければ、落ちて着地してから）。
--   骨の体は当たり判定が HumanoidRootPart だけなので、R15 の体のように物理で倒れ込まず、char1 が地面に沈んで立ったまま残るため
-- - 倒された骨の体（Options の taore）は、着地でも立ったまま倒されても体を一度に寝かせず、立った高さで固定して倒れるモーションで
--   倒す（State の taore。#142 の PM判断 2026-11-02 16:12、本人「下忍がやられた時に急に倒れる」）。倒れた後の姿はモーションの
--   終わりの姿で、モーションの寝姿が地面へ沈む分だけ、立っているときの高さの Config.luau の EnemyReaction 節の TaoreAge の割合まで
--   体を上げる（TaoreAgeByo 秒かけて）
-- - 骨の体の上忍と首領（Options の seni）は、生きたまま倒れて起きるとき、体の傾きを一度に変えない（#143 の PM判断 2026-11-04 07:34、本人
--   「カルマやアトザ、アウン。ダウン時にいきなり倒れる」）。飛んでいる間は後ろへ傾け、着地から寝姿へ・寝姿から立つ姿へは Seni 節の秒で寄せる。
--   はめの無双の起き上がり（okosu）は今までどおりすぐ立つ。寝姿の高さと傾きは型紙ごと（Options の lieHeight・liePitch。Seni 節の Ne。#143 の PM判断 2026-11-04 10:37、
--   本人「ダウン時若干地面から浮いてる」）で、高さは向きと別の曲がり方で寄せる（JoninKarada.seniTakasaOf）
-- - 吹き飛ばす当たり（Hit の futtobi。無双の最終段と、敵キャラの 3 段目とチャージの締め）は、初速の倍率を個体の scale（上忍と首領は JoninScale）の代わりに Config.luau の MusouFuttobi 節の
--   受ける側の倍率（Options の futtobi）にする（#108 の PM判断 2026-11-04 21:04、本人「下忍がプレイヤーのC4食らった時ぐらいぶっ飛んで」）。
--   軌道・壁と岩の扱い・着地・ダウンの秒・seni の姿勢は今までどおりで、全部の攻撃の JoninScale は変えない。
--   飛びの結果は Combat/Futtobi に残す（窓口の DumpMusouFuttobi。C4 の基準も測れるよう、吹き飛びと打ち上げは全部）
-- - プレイヤーか将の攻撃で倒した骨の体の下忍は、その場に倒す代わりに shitome で飛ばす（#633 の PM判断 2026-12-25。飛び方は
--   ReplicatedStorage.Shared.Shitome、値は EnemyReaction 節の Shitome）。当たった姿で少し止め、近い体から順に、後ろへ反りながら飛ぶ。
--   着地は反った体の下の端で見て、1 回だけ小さく跳ね、背中で滑って仰向けのまま残る（倒れるモーションは流さない）。壁・天井・岩・
--   奈落の扱いはほかの飛び方と同じ。兵どうしの斬り合いや毒で倒れた体は、今までどおり nekasu でその場に倒す
-- - 奈落に落ちたら、個体の onFell を呼ぶ（無ければ体力を 0 にしてモデルを消す）
-- - 反応の最中は、近づくことも攻撃することもしない（busy で確かめる）
-- - 飛んでいる間の状態には、飛ばした攻撃の反応（吹き飛びか打ち上げ）を持たせる。空中でののけぞりで浮かせ直したときは、
--   前の飛び方を引き継ぐ
-- - 反応の状態を入れ替えたら（のけぞる・飛ぶ・倒れる・起き上がる・終わる）、個体の onStateChanged を呼ぶ
--   （下忍の個体は、被弾の反応のモーションを流す。#88）
-- - 倒れる・起き上がるの姿勢はスクリプトで決めるので、Humanoid の FallingDown と Ragdoll の状態は使わない（newBody で止める）。
--   使うと、仰向けに寝かせた時点で FallingDown に入って固定の間も残り、起き上がって固定を外した後に物理でもう一度倒れ込む
--   （約 1.3 秒、胴が 60〜75 度傾いて床へ沈む。#88 の 10/17 の計測）。固定を外すときにその状態が残っていれば立ち直らせる

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Hirumi = require(ReplicatedStorage.Shared.Hirumi)
local JoninKarada = require(ReplicatedStorage.Shared.JoninKarada)
local MusouFuttobi = require(ReplicatedStorage.Shared.MusouFuttobi)
local Oshimodoshi = require(ReplicatedStorage.Shared.Oshimodoshi)
local Shitome = require(ReplicatedStorage.Shared.Shitome)
local Trajectory = require(ReplicatedStorage.Shared.Trajectory)
local Chakuchi = require(script.Parent.Chakuchi)
local Futtobi = require(script.Parent.Futtobi)
local FumikomiDosa = require(script.Parent.FumikomiDosa)
local Vfx = require(script.Parent.Vfx)

-- 反応の種類。Flinch はのけぞり、Air は吹き飛びか打ち上げで飛んでいる間、Down は着地して倒れている間、GetUp は起き上がり
export type Kind = "Flinch" | "Air" | "Down" | "GetUp"

-- 反応の状態
export type State = {
	kind: Kind,
	-- この状態を始めた時刻（os.clock）
	startedAt: number,
	-- この状態が終わる時刻（os.clock）。Air は着地するまで続くので math.huge
	untilTime: number,
	-- 飛んでいる間の軌道
	trajectory: Trajectory.Trajectory?,
	-- 吹き飛びか打ち上げを受けた時刻（os.clock）。面に沿って滑らせても変えない
	flightStartedAt: number?,
	-- 飛んでいる間の、飛ばした攻撃の反応（Knockback か Launch）。空中でののけぞりで浮かせ直したときは、前の飛び方を引き継ぐ
	reaction: Config.Reaction?,
	-- Down の間の、倒している倒れるモーションの項目（体は立った高さのまま。立ったまま倒れたら Taore、着地して倒れたら TaoreChakuchi）
	taore: string?,
	-- 倒れるモーションの間に体を上げる元の高さ（HumanoidRootPart の中心。今の TaoreAge までの差は update で足す）
	taoreY: number?,
	-- 倒れる・起きるときの姿勢の遷移（Body の seni の体だけ。終わったら nil）
	seni: Seni?,
	-- 飛んでいる間の後ろへの傾き（度）と、最後に傾きを寄せた時刻（Body の seni の体だけ）
	katamuki: number?,
	katamukiAt: number?,
	-- 飛びの記録（Combat/Futtobi）
	kiroku: Futtobi.Kiroku?,
	-- とどめの吹き飛び（shitome）の飛び方と、飛び始める時刻（os.clock。面に沿って滑らせても変えない）。着地で跳ねたら、その時の向き
	shitome: Shitome.Tobi?,
	shitomeHajime: number?,
	haneMuki: CFrame?,
}

-- 倒れる・起きるときの姿勢の遷移の中身
type Seni = {
	kara: CFrame,
	made: CFrame,
	startedAt: number,
	byo: number,
}

-- 押し戻しの最中の中身
type Oshi = {
	-- 押し戻す水平の向き（単位ベクトル）
	direction: Vector3,
	-- 押し戻す距離（スタッド。壁で打ち切った後）
	distance: number,
	-- 押し戻しを始めた時刻（os.clock）
	startedAt: number,
	-- ここまでに動かした距離（スタッド）
	moved: number,
	-- 押し戻す秒。省くと Config.luau の EnemyReaction 節の FlinchPushTime（ガードで防いだ当たりは GuardOshi が決める。#108）
	byo: number?,
	-- 動かすたびに歩く先を今の位置へ移すか（構えの体。#108。止めたときの MoveTo の先が残っていて、押した分を歩いて戻った。2026-11-04 の Studio で
	-- 0.6 が 0.37、1.2 が 0 になった）
	tomeru: boolean?,
}

-- 最後にのけぞりの攻撃を地上で受けたときの、押し戻しか踏ん張りの記録（窓口の確認用）
export type OshiKiroku = {
	-- 押し戻す距離（スタッド。壁で打ち切る前。踏ん張ったら 0）
	kyori: number,
	-- 壁で打ち切った後の、動かす距離（スタッド）
	ugoki: number,
	-- 押し戻さずに踏ん張ったか
	funbari: boolean,
	-- 受けた時刻（os.clock）
	at: number,
}

-- 反応を受ける個体
export type Body = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	-- 立っているときの、地面から HumanoidRootPart の中心までの高さ
	standHeight: number,
	-- 倒れているときの、地面から HumanoidRootPart の中心までの高さ
	lieHeight: number,
	-- 仰向けの 90 度に足す度（頭の側が下がる）
	liePitch: number,
	-- 倒された体を、一度に寝かせず倒れるモーションで倒すか（骨の体）
	taore: boolean,
	-- 生きたまま倒れて起きるときに、体の傾きを一度に変えないか（骨の体の上忍と首領）
	seni: boolean,
	-- 吹き飛び・打ち上げ・浮かせ直しの初速に掛ける倍率
	scale: number,
	-- 無双の最終段の倍率を引く、受ける側の種類（Config.luau の MusouFuttobi 節）
	futtobi: MusouFuttobi.Taisho,
	-- 上忍と首領ののけぞりの窓（Config.luau の Hirumi 節の Jonin か Shuryo）。nil なら下忍（EnemyReaction 節の Flinch 秒のけぞる）
	hirumi: Config.HirumiDef?,
	-- のけぞりの窓の状態と、最後に地上でのけぞりの攻撃を受けたときの決め方と時刻、決め方ごとの回数（窓口の確認用）
	hirumiJotai: Hirumi.Jotai,
	hirumiSaigo: { kimekata: Hirumi.Kimekata, at: number }?,
	hirumiKazu: { [Hirumi.Kimekata]: number },
	-- 地上でのけぞりの攻撃を受けたときに押し戻す距離（スタッド）。0 なら押し戻さない
	pushDistance: number,
	-- 水平の半径（押し戻しで壁の手前に残す）
	radius: number,
	-- 押し戻しの最中なら、その中身
	oshi: Oshi?,
	-- 最後にのけぞりの攻撃を地上で受けたときの、押し戻しか踏ん張りの記録
	oshiKiroku: OshiKiroku?,
	-- 最後に踏ん張りの仮エフェクトを出した時刻（os.clock）
	funbariAt: number,
	-- 空中でのけぞりの攻撃を受けて浮かせ直した回数（窓口の確認用）
	ukaseNaoshi: number,
	-- 反応の最中なら、その状態
	state: State?,
	-- 飛んでいる間と倒れている間に保つ向き（回転だけの CFrame）
	facing: CFrame,
	-- 最後に着地した地面の高さ
	groundY: number?,
	-- 奈落に落ちたときに呼ぶ。nil なら体力を 0 にしてモデルを消す
	onFell: (() -> ())?,
	-- 反応の状態を入れ替えたときに、新しい状態（反応が終わったら nil）と前の状態で呼ぶ。nil なら呼ばない
	onStateChanged: ((state: State?, previous: State?) -> ())?,
}

-- 攻撃を受けた反応の決め方に添えるもの（上忍と首領の地上ののけぞりの窓で使う）
export type ReactOptions = {
	-- 明示的に耐える間か（耐える型と、踏ん張る間に出し始めた型の判定の終わりまで。のけぞらずに踏ん張る）
	taeru: boolean?,
	-- のけぞらせず、押し戻すだけにするか（下忍の体の斬り。単騎の上忍。#102）
	oshiDake: boolean?,
	-- 踏ん張る間を貫いてのけぞらせるか（無双。#108）
	tsuranuku: boolean?,
}

-- 攻撃を当てたときの反応の中身
export type Hit = {
	reaction: Config.Reaction,
	-- 攻撃元の位置。吹き飛ぶ向きを決める
	origin: Vector3,
	-- 技の吹き飛ばす強さ（Config.luau の HitDef の Knockback）
	force: number,
	-- のけぞりの押し戻しの倍率（Config.luau の HitDef の Oshi。#141）。省くと 1。負なら攻撃元へ引き寄せる（#251）
	oshi: number?,
	-- 踏ん張る間を貫いてのけぞらせるか（Config.luau の HitDef の Tsuranuku。#108）
	tsuranuku: boolean?,
	-- 吹き飛ばす当たりか（Config.luau の HitDef の Futtobi。#108）
	futtobi: boolean?,
	-- 吹き飛びと打ち上げの向き（Config.luau の HitDef の MaeHe。#623）。省くと攻撃元から離れる向き
	muki: Vector3?,
}

-- 個体を作るときの中身
export type Options = {
	-- 倒れているときの、地面から HumanoidRootPart の中心までの高さ。省くと LIE_HEIGHT
	lieHeight: number?,
	-- 仰向けの 90 度に足す度（頭の側が下がる。体の比率に合わせて頭と胴と脚を地面に着ける。#143）。省くと 0
	liePitch: number?,
	-- 倒された体を、一度に寝かせず倒れるモーションで倒すか（骨の体）。省くと倒さない
	taore: boolean?,
	-- 生きたまま倒れて起きるときに、体の傾きを一度に変えないか（骨の体の上忍と首領）。省くと今までどおり一度に変える
	seni: boolean?,
	scale: number?,
	-- 無双の最終段の倍率を引く、受ける側の種類。省くと Genin
	futtobi: MusouFuttobi.Taisho?,
	hirumi: Config.HirumiDef?,
	-- 押し戻す距離。省くと EnemyReaction 節の FlinchPush（下忍）
	pushDistance: number?,
	-- 水平の半径。省くと HumanoidRootPart の幅の半分
	radius: number?,
	onFell: (() -> ())?,
	onStateChanged: ((state: State?, previous: State?) -> ())?,
}

local Hanno = {}

-- 飛んでいる個体が床とみなす面の向き（面の法線の上向きの成分の下限）
local FLOOR_NORMAL_Y = 0.7
-- 壁や天井に当たったとき、当たった位置から面の外へ離す距離（スタッド）。細い隙間の向こうへ押し出さないよう小さくする
local SURFACE_GAP = 0.05
-- 面の外へ離すと別の面にぶつかるとき（鋭い角）に、当たった位置から来た向きへ戻す距離（スタッド）
local CONTACT_OFFSET = 0.1
-- 面に沿って滑る速さの上限（スタッド/秒）
local MAX_SLIDE_SPEED = 150
-- 吹き飛びか打ち上げを受けてから、着地しないまま飛んでいられる秒数。過ぎたらその場に倒れる
local MAX_FLIGHT_TIME = 5
-- 足の下の地面を探す光線を、立っているときの高さより少しだけ長くする（ちょうどの長さでは当たり損ねることがあるため）
local BELOW_MARGIN = 0.1
-- 倒れているときの、地面から HumanoidRootPart の中心までの高さの既定値
local LIE_HEIGHT = 1
-- 踏ん張りの仮エフェクトを続けて出さない秒数（多段の当たりで部品を重ねない）
local FUNBARI_INTERVAL = 0.1
-- 寝ている体をとどめの吹き飛びで飛ばす時、始めから反り切った姿にするために進めておく秒
local SORIKIRI = 1

-- 飛んでいるか、倒れているか、起き上がっている個体。フレームごとに動かす（倒された個体も着地するまで入る）
local reacting: { [Body]: boolean } = {}
-- 押し戻しの最中の個体。フレームごとに動かす
local pushing: { [Body]: boolean } = {}
-- 倒れるモーションの間に体を上げている個体。光線を当てないので、reacting と分けてフレームごとに動かす
local ageteiru: { [Body]: boolean } = {}
-- 押し戻す向きの壁を探す光線の設定（使い回す）
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true
-- 飛んでいる体が落石の岩（タグ Ground.IGNORE_TAG の部品）を探す光線の設定（使い回す）。岩だけに当て、衝突のグループは
-- 当てるたびに体のグループにする（その体の軍を止める岩だけに当たる）
local rockParams = RaycastParams.new()
rockParams.FilterType = Enum.RaycastFilterType.Include
rockParams.RespectCanCollide = true
-- このフレームの落石の岩の部品の数。0 なら岩の光線を当てない
local rockCount = 0
-- 光線を当てないフォルダ（個体を置くフォルダ）
local excludedFolders: { Instance } = {}
-- のけぞっている体（明ける時刻に立たせる）
local nokezoru: { [Body]: boolean } = {}
local heartbeat: RBXScriptConnection? = nil
-- フレームごとに動かす接続を、まだ無ければ作る（下で定義する）
local ensureHeartbeat: () -> ()

-- 光線を当てないフォルダを足す。個体を置くフォルダを渡す（個体どうしには当てない）
function Hanno.excludeFolder(folder: Instance)
	if not table.find(excludedFolders, folder) then
		table.insert(excludedFolders, folder)
	end
end

-- 個体の反応の入れ物を作る。立っているときの高さは今の Humanoid から求める
function Hanno.newBody(model: Model, humanoid: Humanoid, root: BasePart, options: Options?): Body
	local o = options or {}
	-- 倒れる姿勢はスクリプトで決めるので、物理で倒れ込む状態に入らないようにする
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	return {
		model = model,
		humanoid = humanoid,
		root = root,
		standHeight = humanoid.HipHeight + root.Size.Y / 2,
		lieHeight = o.lieHeight or LIE_HEIGHT,
		liePitch = o.liePitch or 0,
		taore = o.taore == true,
		seni = o.seni == true,
		scale = o.scale or 1,
		futtobi = o.futtobi or "Genin",
		hirumi = o.hirumi,
		hirumiJotai = Hirumi.new(),
		hirumiSaigo = nil,
		hirumiKazu = { Hirumu = 0, Taisei = 0, Taeru = 0 },
		pushDistance = o.pushDistance or Config.EnemyReaction.FlinchPush,
		radius = o.radius or math.max(root.Size.X, root.Size.Z) / 2,
		oshi = nil,
		oshiKiroku = nil,
		funbariAt = -math.huge,
		ukaseNaoshi = 0,
		state = nil,
		facing = root.CFrame.Rotation,
		groundY = nil,
		onFell = o.onFell,
		onStateChanged = o.onStateChanged,
	}
end

-- 反応の状態を state に入れ替え、個体の onStateChanged に知らせる。知らせた先が失敗しても反応を進められるよう、
-- 別のスレッドで呼ぶ（すぐに呼ばれる）
local function setState(body: Body, state: State?)
	local previous = body.state
	body.state = state
	local onStateChanged = body.onStateChanged
	if onStateChanged then
		task.spawn(onStateChanged, state, previous)
	end
end

-- 歩くのをやめさせる
function Hanno.stopWalking(body: Body)
	body.humanoid:MoveTo(body.root.Position)
	body.humanoid:Move(Vector3.zero)
end

-- HumanoidRootPart を固定し、軌道と倒れた姿勢をスクリプトで決められるようにする
local function anchor(body: Body)
	Hanno.stopWalking(body)
	body.root.Anchored = true
end

-- 倒れ込んだまま物理に戻ると、もう一度倒れる Humanoid の状態
local FALLEN_STATES = {
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.Physics] = true,
}

-- 固定を外し、物理をサーバーに持たせ直す。倒れ込んだ状態が残っていれば、立ち直らせてから外す
local function release(body: Body)
	if body.humanoid.Health > 0 and FALLEN_STATES[body.humanoid:GetState()] then
		body.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	body.root.AssemblyLinearVelocity = Vector3.zero
	body.root.AssemblyAngularVelocity = Vector3.zero
	body.root.Anchored = false
	-- 歩く先は固定したときの位置のまま。消さないと、飛ばされて起き上がった体がその位置へ歩いて戻る（#143）
	Hanno.stopWalking(body)
	pcall(function()
		body.root:SetNetworkOwner(nil)
	end)
end

-- 押し戻しをやめる（飛ぶ・消えるとき）
local function stopPush(body: Body)
	body.oshi = nil
	pushing[body] = nil
end

-- 押し戻しの最中の個体を、経過時間の分だけ押し戻す。前のフレームから進めた分の差分を HumanoidRootPart に足す
-- （固定しないので、歩く・向き直すほかの書き込みと重なっても打ち消さない）
local function updatePush(body: Body, now: number)
	local oshi = body.oshi
	if not oshi or body.root.Anchored or body.humanoid.Health <= 0 then
		stopPush(body)
		return
	end
	local duration = oshi.byo or Config.EnemyReaction.FlinchPushTime
	local elapsed = now - oshi.startedAt
	local moved = Oshimodoshi.progress(oshi.distance, duration, elapsed)
	local step = moved - oshi.moved
	if step > 0 then
		body.root.CFrame += oshi.direction * step
		oshi.moved = moved
		if oshi.tomeru then
			body.humanoid:MoveTo(body.root.Position)
		end
	end
	if elapsed >= duration then
		stopPush(body)
	end
end

-- 攻撃元 origin の方を向く向き（回転だけ）。向きが決まらなければ今の向き
local function facingToward(body: Body, origin: Vector3): CFrame
	local position = body.root.Position
	local back = Vector3.new(origin.X - position.X, 0, origin.Z - position.Z)
	if back.Magnitude < 0.01 then
		return body.root.CFrame.Rotation
	end
	return CFrame.lookAt(Vector3.zero, back.Unit)
end

-- 地面の高さ groundY の (x, z) に仰向けに寝かせたときの CFrame
local function lieCFrameOf(body: Body, x: number, groundY: number, z: number): CFrame
	return CFrame.new(x, groundY + body.lieHeight, z) * body.facing * CFrame.Angles(math.rad(90 + body.liePitch), 0, 0)
end

-- 地面の高さ groundY の (x, z) に仰向けに寝かせる
local function lieDown(body: Body, x: number, groundY: number, z: number)
	body.groundY = groundY
	body.root.CFrame = lieCFrameOf(body, x, groundY, z)
end

-- 姿勢の遷移を経過の分だけ進める。終わったら state から外す
local function updateSeni(body: Body, state: State, now: number)
	local seni = state.seni
	if not seni then
		return
	end
	local t = if seni.byo > 0 then math.clamp((now - seni.startedAt) / seni.byo, 0, 1) else 1
	local s = t * t * (3 - 2 * t)
	local kara, made = seni.kara, seni.made
	local y = kara.Y + (made.Y - kara.Y) * JoninKarada.seniTakasaOf(s, made.Y < kara.Y)
	local muki = kara:Lerp(made, s)
	body.root.CFrame = CFrame.new(muki.X, y, muki.Z) * muki.Rotation
	if t >= 1 then
		state.seni = nil
	end
end

-- とどめの吹き飛びの寝姿の、地面から中心までの高さと、仰向けの 90 度に足す度。将は型紙ごとの寝姿（体の比率で違う）、
-- 型紙の値が無い将と下忍は Shitome 節の値
local function shitomeNeOf(body: Body): (number, number)
	if body.hirumi and body.lieHeight ~= LIE_HEIGHT then
		return body.lieHeight, body.liePitch
	end
	local ne = Config.EnemyReaction.Shitome.Ne
	return ne.Takasa, ne.Katamuki
end

-- とどめの吹き飛びで、飛び始めの向きから後ろへ sori 度反らせ、縦の軸で hineri 度ひねり、横へ katamuki 度傾けた向き
local function shitomeMukiOf(body: Body, sori: number, hineri: number, katamuki: number): CFrame
	return body.facing
		* CFrame.Angles(0, math.rad(hineri), 0)
		* CFrame.Angles(math.rad(sori), 0, 0)
		* CFrame.Angles(0, 0, math.rad(katamuki))
end

-- 飛んでいる間の向き。Body の seni の体は、後ろへ傾きを寄せていく（倒された体は戻す。倒れるモーションは立った姿から流す）。
-- とどめの吹き飛びは、跳ねた後は仰向けの向きへ寄せていく
local function flightRotationOf(body: Body, state: State, now: number): CFrame
	local tobi = state.shitome
	if tobi then
		local haneMuki = state.haneMuki
		if haneMuki then
			local params = Config.EnemyReaction.Shitome
			local yose = 1 - math.exp(-3 * math.max(now - state.startedAt, 0) / params.SoriByo)
			local _, neKatamuki = shitomeNeOf(body)
			return haneMuki:Lerp(shitomeMukiOf(body, 90 + neKatamuki, tobi.hineri, 0), yose)
		end
		return shitomeMukiOf(body, Shitome.katachiOf(tobi, now - (state.shitomeHajime or state.startedAt)))
	end
	if not body.seni then
		return body.facing
	end
	local params = Config.EnemyReaction.Seni
	local mokuhyo = if body.humanoid.Health > 0 then params.SoraKakudo else 0
	local ima = state.katamuki or 0
	local haba = params.SoraSokudo * (now - (state.katamukiAt or now))
	ima += math.clamp(mokuhyo - ima, -haba, haba)
	state.katamuki = ima
	state.katamukiAt = now
	return body.facing * CFrame.Angles(math.rad(ima), 0, 0)
end

-- 倒された個体を倒れたまま残し、消えるのを待つ
local function stayDown(body: Body, now: number)
	setState(body, { kind = "Down", startedAt = now, untilTime = math.huge, trajectory = nil })
	reacting[body] = nil
end

-- 倒された体を、地面の高さ groundY の (x, z) に倒したまま残す（消えるのを待つ）。倒れるモーションのある体は立った高さで
-- 固定してモーション（item）で倒し、体を上げ終えるまで updateAge で動かす。ほかの体は仰向けに寝かせる
local function taosu(body: Body, x: number, groundY: number, z: number, now: number, item: string)
	if not body.taore then
		lieDown(body, x, groundY, z)
		stayDown(body, now)
		return
	end
	body.groundY = groundY
	local y = groundY + body.standHeight
	body.root.CFrame = CFrame.new(x, y, z) * body.facing
	setState(
		body,
		{ kind = "Down", startedAt = now, untilTime = math.huge, trajectory = nil, taore = item, taoreY = y }
	)
	reacting[body] = nil
	ageteiru[body] = true
	ensureHeartbeat()
end

-- 倒れるモーションの間、寝姿が地面へ沈まないよう体を上げる。上げ終えたらフレームごとに動かす対象から外す
local function updateAge(body: Body, state: State, now: number)
	local params = Config.EnemyReaction
	local t = if params.TaoreAgeByo > 0 then math.clamp((now - state.startedAt) / params.TaoreAgeByo, 0, 1) else 1
	local position = body.root.Position
	local y = (state.taoreY :: number) + body.standHeight * params.TaoreAge * t
	body.root.CFrame = CFrame.new(position.X, y, position.Z) * body.facing
	if t >= 1 then
		ageteiru[body] = nil
	end
end

-- とどめの吹き飛びの着地。落ちる速さが足りていれば 1 回だけ跳ね、その後は水平の向きへ背中で滑らせて、仰向けのまま残す
local function shitomeChakuchi(body: Body, state: State, x: number, groundY: number, z: number, now: number)
	local params = Config.EnemyReaction.Shitome
	local tobi = state.shitome :: Shitome.Tobi
	local velocity = Trajectory.velocityAt(state.trajectory :: Trajectory.Trajectory, now - state.startedAt)
	local neTakasa, neKatamuki = shitomeNeOf(body)
	if not state.haneMuki then
		Chakuchi.shiraseru(Vector3.new(x, groundY, z), -velocity.y)
	end
	local hane = Shitome.haneOf(velocity, if state.haneMuki then 1 else 0)
	if hane then
		-- 状態は入れ替えない（入れ替えると、飛んでいる間のモーションが頭から流れ直す）
		local moto = Vector3.new(x, math.max(body.root.Position.Y, groundY + neTakasa), z)
		state.trajectory = Trajectory.new(moto, hane)
		state.startedAt = now
		state.haneMuki = body.root.CFrame.Rotation
		return
	end
	local mukau = Vector3.new(velocity.x, 0, velocity.z)
	local saki = Vector3.new(x, groundY, z)
	if mukau.Magnitude > 1 then
		-- 滑る先の壁の手前で止め、先の地面の高さに合わせる
		local excluded = Ground.excludedOf(excludedFolders)
		local koshi = saki + Vector3.new(0, body.standHeight, 0)
		local susumi = mukau.Unit * params.Suberi.Kyori
		if not Ground.raycast(koshi, mukau.Unit * (params.Suberi.Kyori + body.radius), excluded, true) then
			local yuka = Ground.raycast(koshi + susumi, Vector3.new(0, -2 * body.standHeight, 0), excluded, true)
			if yuka and yuka.Normal.Y >= FLOOR_NORMAL_Y then
				saki = yuka.Position
			end
		end
	end
	body.groundY = saki.Y
	setState(body, {
		kind = "Down",
		startedAt = now,
		untilTime = math.huge,
		trajectory = nil,
		shitome = tobi,
		seni = {
			kara = body.root.CFrame,
			made = CFrame.new(saki + Vector3.new(0, neTakasa, 0))
				* shitomeMukiOf(body, 90 + neKatamuki, tobi.hineri, 0),
			startedAt = now,
			byo = params.Suberi.Byo,
		},
	})
end

-- 着地して仰向けに倒れる
local function land(body: Body, x: number, groundY: number, z: number, now: number)
	local kiroku = body.state and body.state.kiroku
	if kiroku then
		Futtobi.owaru(kiroku, now, Vector3.new(x, groundY + body.standHeight, z), "Chakuchi")
	end
	local mae = body.state
	if mae and mae.shitome then
		shitomeChakuchi(body, mae, x, groundY, z, now)
		return
	end
	if body.humanoid.Health <= 0 then
		taosu(body, x, groundY, z, now, "TaoreChakuchi")
		return
	end
	local untilTime = now + Config.EnemyReaction.Down
	if body.seni then
		-- 着地の足元から、今の傾きのまま寝姿へ寄せる
		body.groundY = groundY
		local rotation = body.root.CFrame.Rotation
		local kara = CFrame.new(x, groundY + body.standHeight, z) * rotation
		body.root.CFrame = kara
		setState(body, {
			kind = "Down",
			startedAt = now,
			untilTime = untilTime,
			trajectory = nil,
			seni = {
				kara = kara,
				made = lieCFrameOf(body, x, groundY, z),
				startedAt = now,
				byo = Config.EnemyReaction.Seni.NeruByo,
			},
		})
		return
	end
	lieDown(body, x, groundY, z)
	setState(body, { kind = "Down", startedAt = now, untilTime = untilTime, trajectory = nil })
end

-- 飛んでいる体の、中心から下の端までの長さ。とどめの吹き飛びは反っているので、立っているときの高さより短い
local function ashiOf(body: Body, state: State?, now: number): number
	local tobi = state and state.shitome
	if not state or not tobi then
		return body.standHeight
	end
	local sori = if state.haneMuki then 90 else Shitome.katachiOf(tobi, now - (state.shitomeHajime or state.startedAt))
	return Shitome.ashiOf(body.standHeight, shitomeNeOf(body), sori)
end

-- 足の下（HumanoidRootPart の中心から立っているときの高さまで。とどめの吹き飛びは反った体の下の端まで）に床（上を向いた面）が
-- あれば着地させ、true を返す。壁のような急な面には着地しない
local function landIfGrounded(body: Body, position: vector, now: number, excluded: { Instance }): boolean
	local ashi = ashiOf(body, body.state, now)
	local below = Ground.raycast(position, vector.create(0, -(ashi + BELOW_MARGIN), 0), excluded, true)
	if not below or below.Normal.Y < FLOOR_NORMAL_Y then
		return false
	end
	land(body, position.x, below.Position.Y, position.z, now)
	return true
end

-- 飛んでいる体が origin から direction へ当てる光線。地面や壁（Ground.raycast）と、その体の軍を止める落石の岩（地面の計算から
-- 外してあるので Ground.raycast は当たらない）のうち、近い方に当たった結果を返す。岩に当たったら2つ目の値が true
local function castFlight(
	body: Body,
	origin: Vector3,
	direction: Vector3,
	excluded: { Instance }
): (RaycastResult?, boolean)
	local hit = Ground.raycast(origin, direction, excluded, true)
	if rockCount == 0 then
		return hit, false
	end
	rockParams.CollisionGroup = body.root.CollisionGroup
	local rock = workspace:Raycast(origin, direction, rockParams)
	if rock and (not hit or rock.Distance < hit.Distance) then
		return rock, true
	end
	return hit, false
end

-- 飛んでいる途中で壁か天井か落石の岩に当たったら、面から少し離し、面へ向かう速さを消して面に沿って滑らせ直す。
-- 岩の切り立った面（RockWall）では体の半径だけ岩から離し、岩の頂（RockTop）では岩から離れる水平の速さを RockSlideOff 以上にする。
-- 離す先との間に別の面があるとき（鋭い角）は、もっと近い位置を試し、どれもだめなら来た向きへ少し戻す。
-- heading は動いてきた向きの単位ベクトル
local function slide(
	body: Body,
	state: State,
	hit: RaycastResult,
	contact: Trajectory.Contact,
	heading: Vector3,
	velocity: vector,
	now: number,
	excluded: { Instance }
)
	local normal = hit.Normal
	local away = if contact == "Wall" then nil else Trajectory.awayFrom(normal, heading, body.facing.LookVector)
	local before = hit.Position - heading * 0.01
	local candidates = { hit.Position + normal * SURFACE_GAP }
	if contact == "RockWall" and away then
		table.insert(candidates, 1, hit.Position + away * body.radius)
	end
	local position = hit.Position - heading * CONTACT_OFFSET
	for _, candidate in candidates do
		if not castFlight(body, before, candidate - before, excluded) then
			position = candidate
			break
		end
	end
	local along = Trajectory.slideVelocity(
		velocity,
		normal,
		MAX_SLIDE_SPEED,
		if contact == "RockTop" then away else nil,
		Config.EnemyReaction.RockSlideOff
	)
	state.trajectory = Trajectory.new(position, along)
	state.startedAt = now
	body.root.CFrame = CFrame.new(position) * if state.shitome then flightRotationOf(body, state, now) else body.facing
end

-- 奈落に落ちた個体を片付ける
local function fell(body: Body)
	reacting[body] = nil
	local kiroku = body.state and body.state.kiroku
	if kiroku then
		Futtobi.owaru(kiroku, os.clock(), body.root.Position, "Naraku")
	end
	local onFell = body.onFell
	if onFell then
		onFell()
		return
	end
	body.humanoid.Health = 0
	body.model:Destroy()
end

-- 飛んでいる個体を軌道の位置へ置く。途中で物に当たったら止め、落ちている途中で足が地面に届いたら着地させる
local function updateFlight(body: Body, state: State, now: number, excluded: { Instance })
	local from = body.root.Position
	if now - (state.flightStartedAt or state.startedAt) > MAX_FLIGHT_TIME then
		-- 床の無い急な面の間などで着地できないまま時間が過ぎたら、その場（今の高さのまま）に倒れる
		local sage = if body.taore and body.humanoid.Health <= 0 then body.standHeight else body.lieHeight
		land(body, from.X, from.Y - sage, from.Z, now)
		return
	end
	local trajectory = state.trajectory :: Trajectory.Trajectory
	local elapsed = now - state.startedAt
	local position = Trajectory.positionAt(trajectory, elapsed)
	local velocity = Trajectory.velocityAt(trajectory, elapsed)
	local step = position - from
	local kiroku = state.kiroku
	if kiroku then
		Futtobi.susumu(kiroku, from)
	end
	if step.Magnitude > 1e-3 then
		local hit, rock = castFlight(body, from, step, excluded)
		if hit then
			local contact = Trajectory.contactOf(hit.Normal.Y, rock, FLOOR_NORMAL_Y)
			if contact == "Land" then
				land(body, hit.Position.X, hit.Position.Y, hit.Position.Z, now)
				return
			end
			if kiroku then
				kiroku.kabe = true
			end
			slide(body, state, hit, contact, step.Unit, velocity, now, excluded)
			-- 滑らせた先の足の下に地面があれば、そこで着地する（斜めの天井と床の間で床を抜けない。岩の上は地面に数えない）
			landIfGrounded(body, body.root.Position, now, excluded)
			return
		end
	end
	if velocity.y <= 0 then
		if landIfGrounded(body, position, now, excluded) then
			return
		end
		if position.y < workspace.FallenPartsDestroyHeight then
			fell(body)
			return
		end
	end
	body.root.CFrame = CFrame.new(position) * flightRotationOf(body, state, now)
end

-- 飛んでいる・倒れている・起き上がっている個体を進める
-- 寝た姿勢から、立った高さへ戻す
local function standUp(body: Body)
	local position = body.root.Position
	local groundY = body.groundY or position.Y
	body.root.CFrame = CFrame.new(position.X, groundY + body.standHeight, position.Z) * body.facing
end

-- 起き上がりを終えて、固定を外して動き出す
local function finishGetUp(body: Body, now: number)
	setState(body, nil)
	reacting[body] = nil
	release(body)
	-- 上忍と首領ののけぞりの連なりは、起き上がりが明けてから Tsunagi 秒の中に受けたら続く
	if body.hirumi then
		body.hirumiJotai = Hirumi.aketa(body.hirumiJotai, now)
	end
end

local function update(body: Body, now: number, excluded: { Instance })
	local state = body.state
	if not state then
		reacting[body] = nil
		return
	end
	if state.kind ~= "Air" and body.humanoid.Health <= 0 then
		-- とどめの吹き飛びは、滑って仰向けになるまで進めてから残す
		if state.shitome and state.seni then
			updateSeni(body, state, now)
			if not state.seni then
				reacting[body] = nil
			end
			return
		end
		-- 起き上がる途中で倒された個体は、立った高さにいるので倒して残す。倒れている間に倒された個体は、寝たまま残す
		if state.kind == "GetUp" then
			local position = body.root.Position
			taosu(body, position.X, body.groundY or (position.Y - body.standHeight), position.Z, now, "TaoreChakuchi")
			return
		end
		-- 寝姿へ寄せている途中で倒されたら、寝姿にして残す
		local seni = state.seni
		if seni then
			body.root.CFrame = seni.made
		end
		stayDown(body, now)
		return
	end
	if state.kind == "Air" then
		updateFlight(body, state, now, excluded)
	elseif state.kind == "Down" and now >= state.untilTime then
		-- 起き上がる
		local neteiru = body.root.CFrame
		standUp(body)
		local seni: Seni? = nil
		if body.seni then
			seni = {
				kara = neteiru,
				made = body.root.CFrame,
				startedAt = now,
				byo = Config.EnemyReaction.Seni.OkiruByo,
			}
			body.root.CFrame = neteiru
		end
		setState(body, {
			kind = "GetUp",
			startedAt = now,
			untilTime = now + Config.EnemyReaction.GetUp,
			trajectory = nil,
			seni = seni,
		})
	elseif state.kind == "GetUp" and now >= state.untilTime then
		-- 遷移が残っていれば立つ姿にしてから動き出す
		local seni = state.seni
		if seni then
			body.root.CFrame = seni.made
		end
		finishGetUp(body, now)
	else
		updateSeni(body, state, now)
	end
end

-- のけぞりが明けた体を、その時刻に立たせる。個体の見直しの間隔（EnemyAI 節の AITickInterval）を待つと、のけぞる秒が
-- 最大 0.25 秒延びてばらつく。倒れた体（体力 0）は、のけぞりの姿のまま残すので触らない
local function akeru(now: number)
	for body in nokezoru do
		local state = body.state
		local mada = state and state.kind == "Flinch" and body.humanoid.Health > 0 and body.model.Parent
		if not mada or not Hanno.busy(body, now) then
			nokezoru[body] = nil
		end
	end
end

local function onHeartbeat()
	if next(nokezoru) ~= nil then
		akeru(os.clock())
	end
	if next(pushing) ~= nil then
		local now = os.clock()
		for body in pushing do
			if not body.model.Parent then
				stopPush(body)
				continue
			end
			local ok, err = pcall(updatePush, body, now)
			if not ok then
				stopPush(body)
				warn(`Hanno: {body.model.Name} を押し戻せなかった: {err}`)
			end
		end
	end
	if next(ageteiru) ~= nil then
		local now = os.clock()
		for body in ageteiru do
			local state = body.state
			if not body.model.Parent or not (state and state.taoreY) then
				ageteiru[body] = nil
				continue
			end
			local ok, err = pcall(updateAge, body, state, now)
			if not ok then
				ageteiru[body] = nil
				warn(`Hanno: {body.model.Name} を上げられなかった: {err}`)
			end
		end
	end
	if next(reacting) == nil then
		return
	end
	local now = os.clock()
	-- 光線を当てない部品の一覧はフレームごとに1回だけ作る。個体どうしには当てない
	local excluded = Ground.excludedOf(excludedFolders)
	-- 落石の岩の一覧もフレームごとに1回だけ読む（岩が無ければ岩の光線を当てない）
	local rocks = CollectionService:GetTagged(Ground.IGNORE_TAG)
	rockCount = #rocks
	if rockCount > 0 then
		rockParams.FilterDescendantsInstances = rocks
	end
	for body in reacting do
		if not body.model.Parent then
			reacting[body] = nil
			continue
		end
		local ok, err = pcall(update, body, now, excluded)
		if not ok then
			reacting[body] = nil
			setState(body, nil)
			release(body)
			-- 上忍と首領は、起き上がりが明けたときと同じく倒れ始めた時刻を消す（残すと、次に倒れて起き上がるときに古い時刻から
			-- 踏ん張る間を足す。#99）
			if body.hirumi then
				body.hirumiJotai = Hirumi.aketa(body.hirumiJotai, now)
			end
			warn(`Hanno: {body.model.Name} の反応を進められなかった: {err}`)
		end
	end
end

function ensureHeartbeat()
	if not heartbeat then
		heartbeat = RunService.Heartbeat:Connect(onHeartbeat)
	end
end

-- position から初速 velocity で飛ばす。reaction は飛ばした攻撃の反応（吹き飛びか打ち上げ）
local function startFlight(
	body: Body,
	velocity: vector,
	position: Vector3,
	attackOrigin: Vector3,
	now: number,
	reaction: Config.Reaction
)
	-- 傾きは前の状態から続ける（倒れているところから飛ばしても、一度に立たせない）
	local previous = body.state
	local katamuki = 0
	if body.seni and previous then
		if previous.kind == "Air" then
			katamuki = previous.katamuki or 0
		elseif previous.kind == "Down" or previous.kind == "GetUp" then
			-- 今の体の傾き。立ったまま倒すモーションの体（taore）は 0、寝姿へ寄せている途中と起きている途中は途中の傾き
			katamuki = math.deg(math.acos(math.clamp(body.root.CFrame.UpVector.Y, -1, 1)))
		end
	end
	body.facing = facingToward(body, attackOrigin)
	stopPush(body)
	anchor(body)
	body.root.CFrame = CFrame.new(position) * body.facing * CFrame.Angles(math.rad(katamuki), 0, 0)
	setState(body, {
		kind = "Air",
		startedAt = now,
		untilTime = math.huge,
		trajectory = Trajectory.new(position, velocity),
		flightStartedAt = now,
		reaction = reaction,
		katamuki = katamuki,
		katamukiAt = now,
	})
	reacting[body] = true
	ensureHeartbeat()
end

-- 押し戻す向き direction の壁までの、HumanoidRootPart の中心からの距離（length まで探す）。受ける側の衝突のグループで
-- 止まる面（地面や建物・道の障壁・受ける側の軍を止める落石の岩）だけに当て、体どうし・プレイヤー・当たり判定の無い部品と、
-- 床とみなす面（上を向いた面。坂）には当てない。落石の岩は地面の高さの計算（Ground）から外してあるので、Ground.raycast は
-- 使わない。無ければ nil
local function wallDistance(body: Body, direction: Vector3, length: number): number?
	wallParams.FilterDescendantsInstances = { body.model }
	wallParams.CollisionGroup = body.root.CollisionGroup
	local result = workspace:Raycast(body.root.Position, direction * length, wallParams)
	if not result or result.Normal.Y >= FLOOR_NORMAL_Y then
		return nil
	end
	return result.Distance
end

-- 攻撃元 origin から離れる向きへの押し戻しを始める。押し戻しの最中なら、今の位置から押し直す。
-- 壁までの距離は始めに1回だけ測り、体の半径を残して打ち切る（打ち切って 0 なら動かさない）
local function startPush(body: Body, origin: Vector3, now: number, oshi: number?)
	local root = body.root
	local away = Oshimodoshi.direction(origin, root.Position, -root.CFrame.LookVector)
	-- 倍率が負なら攻撃元へ引き寄せる（#251。Oshimodoshi.oshiOf）
	local aida = Vector3.new(root.Position.X - origin.X, 0, root.Position.Z - origin.Z).Magnitude
	local fugo, kyori = Oshimodoshi.oshiOf(body.pushDistance, oshi, aida)
	local direction = away * fugo
	local ugoki = 0
	if kyori > 0 and direction.Magnitude > 0.5 then
		local length = kyori + body.radius + Oshimodoshi.GAP
		ugoki = Oshimodoshi.clamp(kyori, wallDistance(body, direction, length), body.radius)
	end
	body.oshiKiroku = { kyori = kyori, ugoki = ugoki, funbari = false, at = now }
	if ugoki <= 0 then
		stopPush(body)
		return
	end
	body.oshi = { direction = direction, distance = ugoki, startedAt = now, moved = 0 }
	pushing[body] = true
	ensureHeartbeat()
end

-- 構えで防いだ当たりの押し戻し（#108。プレイヤーのガードと同じ距離 kyori と秒 byo。GuardOshi）。攻撃元 origin から離れる向きへ、反応の状態を変えずに動かす。
-- 押し戻しの最中なら、今の位置から押し直す。壁と足元の床の端の手前で距離だけを打ち切る。固定している体（飛んでいる・倒れている）は動かさない
function Hanno.guardOshi(body: Body, origin: Vector3, now: number, kyori: number, byo: number)
	local root = body.root
	if kyori <= 0 or root.Anchored then
		return
	end
	local direction = Oshimodoshi.direction(origin, root.Position, -root.CFrame.LookVector)
	local ugoki = 0
	if direction.Magnitude > 0.5 then
		-- プレイヤーと同じく足元の床の端に Hashi を残す（2026-11-04 の Studio で、体の中心が縁のちょうど上で止まった）
		local hashi = Config.Guard.Oshi.Hashi
		local todoku =
			FumikomiDosa.reach(root, direction, kyori + hashi, body.radius, body.standHeight, root.CollisionGroup)
		ugoki = math.clamp(todoku - hashi, 0, kyori)
	end
	body.oshiKiroku = { kyori = kyori, ugoki = ugoki, funbari = false, at = now }
	if ugoki <= 0 then
		stopPush(body)
		return
	end
	body.oshi = {
		direction = direction,
		distance = ugoki,
		startedAt = now,
		moved = 0,
		byo = byo * ugoki / kyori,
		tomeru = true,
	}
	pushing[body] = true
	ensureHeartbeat()
end

-- のけぞらない個体が、地上でのけぞりの攻撃を受けて踏ん張る。押し戻さずに、攻撃元の側の筆の輪で
-- 当たったが耐えたことを見せる（多段の当たりでは FUNBARI_INTERVAL 秒に1回だけ出す）
local function funbari(body: Body, origin: Vector3, now: number)
	body.oshiKiroku = { kyori = 0, ugoki = 0, funbari = true, at = now }
	if now - body.funbariAt < FUNBARI_INTERVAL then
		return
	end
	body.funbariAt = now
	local root = body.root
	local position = root.Position
	local toward = Oshimodoshi.direction(position, origin, root.CFrame.LookVector)
	Vfx.funbari(position, toward, body.radius)
end

-- 攻撃を受けた反応を始める。noFlinch なら、のけぞりの反応だけ起こさない（吹き飛びと打ち上げは受ける）。
-- 地上でのけぞりの攻撃を受けたら押し戻す（noFlinch なら押し戻さずに踏ん張る。Oshimodoshi.kimeru）。
-- noFlinch で空中でのけぞりの攻撃を受けたら、浮かせ直さずに今の軌道のまま落とす（Trajectory.hitVelocity が nil を返し、
-- 飛んでいる間は押し戻しも踏ん張りもしない。#99 の PM判断 2026-10-28。前は noFlinch を見る前に初速を決め、上へ浮かせ直した）。
-- 上忍と首領（hirumi を渡した体）が地上でのけぞりの攻撃を受けたら、のけぞるか踏ん張るかをのけぞりの窓（Hirumi.kimeru）で決め、
-- その決め方を返す（ほかは nil）。options の taeru は明示的に耐える間か、oshiDake はのけぞらせず押し戻すだけにするか
-- （下忍の体の斬り）
function Hanno.react(body: Body, hit: Hit, now: number, noFlinch: boolean?, options: ReactOptions?): Hirumi.Kekka?
	local state = body.state
	local airborne = state ~= nil and state.kind == "Air"
	local params = Config.EnemyReaction
	local position = body.root.Position
	-- 無双の最終段だけ、倍率を MusouFuttobi 節の値にする（#108 の PM判断 2026-11-04 21:04。全部の攻撃の JoninScale は変えない）
	local scale = if hit.futtobi then Futtobi.bairitsuOf(body.futtobi) else body.scale
	local velocity = Trajectory.hitVelocity(
		hit.reaction,
		hit.muki or (position - hit.origin),
		hit.force,
		airborne,
		noFlinch == true,
		scale
	)
	if velocity then
		-- 倒れているところから飛ばすときは、立っているときの高さから飛ばす
		local lying = state ~= nil and (state.kind == "Down" or state.kind == "GetUp")
		local from = if lying
			then Vector3.new(position.X, (body.groundY or position.Y) + body.standHeight, position.Z)
			else position
		-- 空中でののけぞりで浮かせ直すときは、回数を数え、前の飛び方（吹き飛びか打ち上げ）を引き継ぐ
		local reaction = hit.reaction
		if airborne and reaction == "Flinch" then
			body.ukaseNaoshi += 1
			if state and state.reaction then
				reaction = state.reaction
			end
		end
		local maeKiroku = state and state.kiroku
		startFlight(body, velocity, from, hit.origin, now, reaction)
		-- 飛びの記録。空中でののけぞりの浮かせ直しは同じ飛びとして測り、飛ばされ直したら新しい飛びにする
		local tobi = body.state :: State
		if hit.reaction == "Flinch" then
			tobi.kiroku = maeKiroku
		else
			if maeKiroku then
				Futtobi.owaru(maeKiroku, now, from, "Yarinaoshi")
			end
			tobi.kiroku = Futtobi.hajime(
				body.model.Name,
				body.futtobi,
				hit.reaction,
				hit.futtobi == true,
				hit.force,
				scale,
				velocity,
				from,
				now
			)
		end
		-- 上忍と首領は、倒れている間は踏ん張る間を減らさない（起き上がりが明けてから残りを踏ん張る。Hirumi.aketa）
		if body.hirumi then
			body.hirumiJotai = Hirumi.taoreta(body.hirumiJotai, now)
		end
		return
	end
	local kind = if state then state.kind else nil
	local kimekata = Oshimodoshi.kimeru(hit.reaction, kind, body.humanoid.Health > 0, noFlinch == true)
	if kimekata == "Funbari" then
		funbari(body, hit.origin, now)
		return nil
	elseif kimekata ~= "Oshi" then
		return nil
	end
	-- 攻撃の中断（のけぞり）と移動（押し戻し）は別に決める
	local o = options or {}
	local hirumi = body.hirumi
	local untilTime: number? = nil
	local kekka: Hirumi.Kekka? = nil
	if not hirumi then
		-- 下忍は Flinch 秒のけぞる
		untilTime = now + params.Flinch
	elseif not o.oshiDake then
		-- 上忍と首領は、のけぞりの窓で決める。踏ん張るなら押し戻さない
		local decided = Hirumi.kimeru(hirumi, body.hirumiJotai, now, o.taeru == true, o.tsuranuku == true)
		kekka = decided
		body.hirumiJotai = decided.jotai
		body.hirumiSaigo = { kimekata = decided.kimekata, at = now }
		body.hirumiKazu[decided.kimekata] += 1
		if decided.kimekata ~= "Hirumu" then
			funbari(body, hit.origin, now)
			return decided
		end
		untilTime = decided.akeru
	end
	if untilTime then
		Hanno.stopWalking(body)
		setState(body, { kind = "Flinch", startedAt = now, untilTime = untilTime, trajectory = nil })
		nokezoru[body] = true
		ensureHeartbeat()
	end
	if not body.root.Anchored then
		startPush(body, hit.origin, now, hit.oshi)
	end
	return kekka
end

-- とどめの吹き飛びで飛ばす体か。骨の体の下忍と将だけ（倒れる姿の作りが違う獣の体・R15 の体は今までどおり）
function Hanno.shitomeKa(body: Body): boolean
	return body.taore
end

-- 倒した当たり hit で飛ばす（とどめの吹き飛び。#633・#635）。shitomeKa の体だけに呼ぶ。のけぞりの窓のある体（将）は将の値で飛ばす。
-- 寝ている体は、立たせずに、その高さから反った姿のまま飛ばす（立ったまま倒し始めたばかりの体 taore は、まだ立っている）
function Hanno.shitome(body: Body, hit: Hit, now: number)
	local state = body.state
	local position = body.root.Position
	local muki = hit.muki or (position - hit.origin)
	local airborne = state ~= nil and state.kind == "Air"
	local neteiru = state ~= nil and state.taore == nil and (state.kind == "Down" or state.kind == "GetUp")
	local force = hit.force * if hit.futtobi then Futtobi.bairitsuOf(body.futtobi) else body.scale
	local kyori = Vector3.new(position.X - hit.origin.X, 0, position.Z - hit.origin.Z).Magnitude
	local tobi = Shitome.kimeru(
		hit.reaction,
		muki,
		force,
		kyori,
		airborne or neteiru,
		body.standHeight,
		math.random,
		nil,
		body.hirumi ~= nil
	)
	local maeKiroku = state and state.kiroku
	if maeKiroku then
		Futtobi.owaru(maeKiroku, now, position, "Yarinaoshi")
	end
	startFlight(body, tobi.shosoku, position, hit.origin, now, hit.reaction)
	local tobiState = body.state :: State
	tobiState.shitome = tobi
	tobiState.startedAt = now + tobi.okure
	tobiState.shitomeHajime = if neteiru then now - SORIKIRI else now + tobi.okure
	tobiState.kiroku = Futtobi.hajime(
		body.model.Name,
		body.futtobi,
		`Shitome{hit.reaction}`,
		hit.futtobi == true,
		hit.force,
		1,
		tobi.shosoku,
		position,
		now
	)
end

-- 反応の最中か（近づくことも攻撃することもしない）。のけぞりが明けていたら外して false を返す
function Hanno.busy(body: Body, now: number): boolean
	local state = body.state
	if not state then
		return false
	end
	if state.kind ~= "Flinch" or now < state.untilTime then
		return true
	end
	setState(body, nil)
	return false
end

-- のけぞり・倒れ・起き上がりの残りを待たずに、今すぐ立たせる（はめの無双。#108）。飛んでいる間は立たせない（着地を待つ）。
-- 立たせたら、それまでの反応の種類を返す。反応の最中でないか、飛んでいるか、倒されていれば nil
function Hanno.okosu(body: Body, now: number): Kind?
	local state = body.state
	if not state or state.kind == "Air" or body.humanoid.Health <= 0 then
		return nil
	end
	if state.kind == "Flinch" then
		setState(body, nil)
		return state.kind
	end
	if state.kind == "Down" or state.seni then
		standUp(body)
	end
	finishGetUp(body, now)
	return state.kind
end

-- 反応の種類。反応の最中でなければ nil
function Hanno.kindOf(body: Body): Kind?
	local state = body.state
	return if state then state.kind else nil
end

-- 最後にのけぞりの攻撃を地上で受けたときの、押し戻しか踏ん張りの記録（窓口の確認用）。距離 kyori・ugoki は 0.01 スタッド、
-- 受けてからの秒数 mae は 0.01 秒で丸める。まだ受けていなければ nil
function Hanno.oshiKirokuOf(body: Body, now: number): { kyori: number, ugoki: number, funbari: boolean, mae: number }?
	local kiroku = body.oshiKiroku
	if not kiroku then
		return nil
	end
	local function round(value: number): number
		return math.round(value * 100) / 100
	end
	return {
		kyori = round(kiroku.kyori),
		ugoki = round(kiroku.ugoki),
		funbari = kiroku.funbari,
		mae = round(now - kiroku.at),
	}
end

-- 上忍と首領ののけぞりの窓の状態（踏ん張る間に出し始めた型を判定の終わりまで耐えさせるのに使う）
function Hanno.hirumiJotaiOf(body: Body): Hirumi.Jotai
	return body.hirumiJotai
end

-- 上忍と首領ののけぞりの窓の記録（窓口の確認用）。のけぞりの窓の無い体（下忍）は nil。秒は 0.01 秒で丸める。
-- 最後に地上でのけぞりの攻撃を受けたときの決め方 saigo（Hirumu・Taisei・Taeru）と受けてからの秒数 mae、のけぞりの残り nokori、
-- 踏ん張る間の残り taisei、今の連なりでのけぞった秒数の合計 tsumi と回数 kaisu、連なりが続いているか tsuzuku、
-- 決め方ごとの回数 kazu（出てからの合計）
function Hanno.hirumiKirokuOf(body: Body, now: number): { [string]: any }?
	local hirumi = body.hirumi
	if not hirumi then
		return nil
	end
	local function round(value: number): number
		return math.round(value * 100) / 100
	end
	local jotai = body.hirumiJotai
	local saigo = body.hirumiSaigo
	local state = body.state
	local nokori = if state and state.kind == "Flinch" then math.max(state.untilTime - now, 0) else 0
	return {
		saigo = if saigo then saigo.kimekata else nil,
		mae = if saigo then round(now - saigo.at) else nil,
		nokori = round(nokori),
		taisei = round(math.max(jotai.taiseiMade - now, 0)),
		tsumi = round(jotai.tsumi),
		kaisu = jotai.kaisu,
		tsuzuku = Hirumi.tsuzuku(hirumi, jotai, now),
		kazu = table.clone(body.hirumiKazu),
	}
end

-- 立ったまま倒された個体を、その場に倒して、倒れたまま残す（骨の体の下忍と上忍・首領。#142・#143）。骨の体は当たり判定が
-- HumanoidRootPart だけで、Humanoid を自分で力を出さない状態（Physics）にしても R15 の体のように倒れ込まず、HumanoidRootPart が
-- 地面に着いて char1 が HipHeight だけ地面に沈み、立ったまま残る（HumanoidRootPart と char1 を Weld で持ち上げてつないでいる。
-- Karada.rootLiftOf）。そこで、HumanoidRootPart を固定して倒す（taosu）。足の下（立っているときの高さまで）に床が無ければ、その場から落として着地させてから寝かせる（奈落なら onFell）。
-- 体力が残っている個体と、飛んでいる・倒れている・起き上がっている個体は何もしない（update が着地させるか寝かせ直して、
-- 倒れたまま残す）
function Hanno.nekasu(body: Body, now: number)
	local state = body.state
	if body.humanoid.Health > 0 or (state and state.kind ~= "Flinch") then
		return
	end
	stopPush(body)
	local root = body.root
	local position = root.Position
	-- 倒す向きは今の向き（歩いて向きが変わっている。水平の向きだけ）
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	body.facing = if flat.Magnitude > 1e-3 then CFrame.lookAt(Vector3.zero, flat.Unit) else root.CFrame.Rotation
	local excluded = Ground.excludedOf(excludedFolders)
	local below = Ground.raycast(position, Vector3.new(0, -(body.standHeight + BELOW_MARGIN), 0), excluded, true)
	if not below or below.Normal.Y < FLOOR_NORMAL_Y then
		startFlight(body, vector.create(0, 0, 0), position, position, now, "Knockback")
		return
	end
	anchor(body)
	taosu(body, position.X, below.Position.Y, position.Z, now, "Taore")
end

-- フレームごとに動かす対象から外す（個体を消すとき）
function Hanno.forget(body: Body)
	reacting[body] = nil
	ageteiru[body] = nil
	stopPush(body)
end

return Hanno
