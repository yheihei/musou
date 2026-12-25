--!strict
-- 当たりの止め（ヒットストップ）で、見た目の動きを何秒遅らせるかの計算。Roblox の API は使わない。
-- 判定・行動の時刻・受付はサーバーのまま動かさず、当てた本人の画面で、本人の体の動きだけを遅らせて追い付かせる
-- （時計はクライアントの MitameDokei、合図は Tegotae、値は Config.luau の Tegotae 節の Tome）。
--
-- - 止めの間も Susumi の割合だけ動かし続ける（止まり切ると、処理が落ちたように見える）
-- - 止めが済んだら Oitsuki 倍の速さで動かし、遅れを 0 に戻す。戻った後は元の動きと同じ時刻に重なる
-- - 止めの間に次の当たりが来たら足さず、長いほうの終わりまで止める。追い付く途中なら、残っている遅れから止め直す
-- - 遅れは Jogen 秒を超えない

local Config = require("./Config")

local AtariTome = {}

-- 1 つの行動の止め。kara は止め始めた時刻、byo は止める秒、moto は止め始めたときに残っていた遅れ（秒）
export type State = {
	kara: number,
	byo: number,
	moto: number,
}

function AtariTome.new(): State
	return { kara = -math.huge, byo = 0, moto = 0 }
end

-- 止めが済んだ時の遅れ（秒）
local function saidaiOf(state: State): number
	return state.moto + state.byo * (1 - Config.Tegotae.Tome.Susumi)
end

-- 時刻 now に、元の動きから何秒遅れているか（0 以上）
function AtariTome.zureOf(state: State, now: number): number
	local def = Config.Tegotae.Tome
	local t = now - state.kara
	if t < 0 or state.byo <= 0 then
		return 0
	end
	if t < state.byo then
		return state.moto + t * (1 - def.Susumi)
	end
	return math.max(saidaiOf(state) - (t - state.byo) * (def.Oitsuki - 1), 0)
end

-- 時刻 now から byo 秒止める
function AtariTome.tomeru(state: State, now: number, byo: number)
	local def = Config.Tegotae.Tome
	local ima = AtariTome.zureOf(state, now)
	local nokori = state.kara + state.byo - now
	-- 遅れの上限までに収まる秒
	local ato = (def.Jogen - ima) / (1 - def.Susumi)
	local tomeru = math.min(math.max(byo, nokori), ato)
	if tomeru <= 0 then
		return
	end
	state.kara = now
	state.byo = tomeru
	state.moto = ima
end

return AtariTome
