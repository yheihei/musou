--!strict
-- 将の体（上忍と首領の個体と、伊賀2 の味方の人物の体）が攻撃を受けたときの反応の、共通の作り。体の持ち主（JoninKotaiService・
-- TsuijuService）は、ここで反応の入れ物を作り、受けた当たりをここへ渡し、骨の体の被弾の反応のモーションもここで流す。
-- 誰の体でも、同じ当たりには同じ反応を返す（本人の依頼 2026-11-29「特別扱いの処理があったらやめて、共通化するように」）。
--
-- - 反応の入れ物（newBody）: 吹き飛びの倍率（EnemyReaction 節の JoninScale）、無双の最終段の倍率の種類、のけぞりの窓（Hirumi 節の
--   Jonin・Shuryo）、のけぞりの押し戻し（JoninFlinchPush）、骨の体の倒れ方と寝姿
-- - 当たりを反応にする（react）: 下忍の体の斬り（dakeIfBusy の当たり）は、飛んでいる・倒れている・起き上がる間は反応を足さず
--   （Kotaisen.hannoSuru）、立っていれば押し戻すだけ（#99 の PM判断 2026-10-30「兵の斬りでは将を止めない」）。ほかの当たりは
--   のけぞりの窓・吹き飛び・打ち上げを Combat/Hanno が決める
-- - 骨の体の被弾の反応のモーション（honeMotion）: 下忍の骨の体と同じ ID と区間を、型のモーションより上の優先度で流す（#143）
-- - 獣の体（#383 #384。Attribute の Kemono。狐火頭）は、寝姿を立った高さのまま回さず（Kemono.neOf）、倒れる姿・飛ぶ間の傾きを
--   体で作らない。被弾の反応は、アニメーションの代わりに怯みか倒れる動きを体の Attribute に書く（Kemono.hannoWo。KemonoController が描く）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Hirumi = require(ReplicatedStorage.Shared.Hirumi)
local JoninKarada = require(ReplicatedStorage.Shared.JoninKarada)
local Kemono = require(ReplicatedStorage.Shared.Kemono)
local Kotaisen = require(ReplicatedStorage.Shared.Kotaisen)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local Hanno = require(script.Parent.Hanno)

local ShoUke = {}

-- 反応の入れ物を作るときに、体の持ち主が渡すもの
export type BodyArgs = {
	-- 首領か（のけぞりの窓と、無双の最終段の倍率の種類）
	shuryo: boolean,
	-- 骨の体なら、着せた体の型紙の ID（寝姿を引く）。R15 の体は nil
	hone: string?,
	-- 水平の半径（押し戻しで壁の手前に残す）
	hankei: number,
	onFell: (() -> ())?,
	onStateChanged: ((state: Hanno.State?, previous: Hanno.State?) -> ())?,
}

-- 受けた当たり。Hanno.Hit に、下忍の体の斬りの印を足したもの
export type Hit = Hanno.Hit & {
	-- 飛んでいる・倒れている・起き上がる間は反応を足さず、立っていれば押し戻すだけにする当たりか（下忍の体の斬り）
	dakeIfBusy: boolean?,
}

-- 骨の体が流している被弾の反応のモーションの項目とトラック（体の持ち主が持つ）
export type HannoMotion = {
	hannoItem: string?,
	hannoTrack: AnimationTrack?,
}

-- 首領か上忍かで引く、のけぞりの窓の値（決まりは Shared.Hirumi の madoOf。Lune のテストからも同じ関数を読む）
function ShoUke.hirumiOf(shuryo: boolean): Config.HirumiDef
	return Hirumi.madoOf(shuryo)
end

-- 将の体の反応の入れ物を作る
function ShoUke.newBody(model: Model, humanoid: Humanoid, root: BasePart, args: BodyArgs): Hanno.Body
	local reaction = Config.EnemyReaction
	-- 型紙ごとの寝姿（体の比率で地面との隙間が違う。#143）。獣の体（#383 #384）は立った高さのまま回さない
	local kemono = Kemono.idOf(model) ~= nil
	local neTakasa, neKatamuki = JoninKarada.neOf(args.hone)
	if kemono then
		neTakasa, neKatamuki = Kemono.neOf(humanoid.HipHeight, root.Size.Y)
	end
	local hone = args.hone ~= nil and not kemono
	return Hanno.newBody(model, humanoid, root, {
		scale = reaction.JoninScale,
		futtobi = if args.shuryo then "Shuryo" else "Jonin",
		taore = hone,
		seni = hone,
		lieHeight = neTakasa,
		liePitch = neKatamuki,
		-- 地上の通常の当たりでは、のけぞりの窓でのけぞるか踏ん張るかを決める（#99 の PM判断 2026-10-30）
		hirumi = ShoUke.hirumiOf(args.shuryo),
		-- のけぞったら小さく押し戻す（#99 の PM判断 2026-10-23）
		pushDistance = reaction.JoninFlinchPush,
		radius = args.hankei,
		onFell = args.onFell,
		onStateChanged = args.onStateChanged,
	})
end

-- 当たり hit を、今の体に反応として足すか。下忍の体の斬りは、届いた時に飛んでいる・倒れている・起き上がる間ならダメージだけ
function ShoUke.hannoSuru(body: Hanno.Body, hit: Hit): boolean
	return not hit.dakeIfBusy or Kotaisen.hannoSuru(Hanno.kindOf(body))
end

-- 当たり hit の反応を始める（hannoSuru が true の当たりだけを渡す）。noFlinch はのけぞらない状態か、taeru は出している型が
-- 明示的に耐える間か。のけぞりの窓で決めたら、その決め方を返す
function ShoUke.react(body: Hanno.Body, hit: Hit, now: number, noFlinch: boolean, taeru: boolean): Hirumi.Kekka?
	return Hanno.react(body, hit, now, noFlinch, {
		taeru = taeru,
		oshiDake = hit.dakeIfBusy == true,
		tsuranuku = hit.tsuranuku,
	})
end

-- 骨の体の反応（Hanno）の状態が previous から state に変わったときに、被弾の反応のモーションを流す（#143）。
-- 下忍の骨の体と同じ ID と区間（Motions.geninContentOf・geninSourceOf の Bone）を、下忍と同じ決まりで流す。のけぞりと飛ぶ反応は
-- 受けるたびに流し直し、ダウンと起き上がりは種類が変わったときだけ流す。区間の終わりの姿で残し、反応が終わったら止める。
-- 型のモーションより上の優先度にする（のけぞったら型はやめる）。motion は体の持ち主が持つ入れ物、trackOf はその体の
-- アニメーションの ID からトラックを引く関数、model はその体（獣の体なら、トラックの代わりに動きを体の Attribute に書く）
function ShoUke.honeMotion(
	motion: HannoMotion,
	trackOf: (content: string) -> AnimationTrack,
	state: Hanno.State?,
	previous: Hanno.State?,
	model: Model?
)
	local kind = if state then state.kind else nil
	if not Motions.geninReactionRestarts(if previous then previous.kind else nil, kind) then
		return
	end
	local item = Motions.geninReactionOf(kind, if state then state.reaction else nil, state and state.taore)
	if model and Kemono.idOf(model) then
		motion.hannoItem = item
		Kemono.hannoWo(model, item, workspace:GetServerTimeNow())
		return
	end
	local params = Config.GeninMotion
	local fade = Motions.geninReactionFadeOf(motion.hannoItem, item, params.ActionFade, params.LandFade)
	local content = if item then Motions.geninContentOf(item, "Bone") else nil
	local track = if content then trackOf(content) else nil
	local before = motion.hannoTrack
	motion.hannoItem = item
	motion.hannoTrack = track
	-- のけぞり・飛ぶ・倒れている間は同じ写しなので、同じトラックなら止めずに流し直す
	if before and before ~= track then
		before:Stop(fade)
	end
	if not (item and track) then
		return
	end
	track.Priority = Enum.AnimationPriority.Action2
	MotionPlayer.play(track, {
		source = Motions.geninSourceOf(item, "Bone"),
		duration = Config.EnemyReaction.TaoreByo[item],
		fade = fade,
		looped = false,
		hold = true,
	})
end

return ShoUke
