--!strict
-- 奥義ゲージとストックの表示の判断（#182・#178 の PM判断 10/21 09:50。HUD の監査の 8）。Roblox の API は使わない。
-- 左下の HUD（HUDController）とタッチの奥義のボタン（TouchControlsController）が、Player の Attribute の OugiStock（本数）と
-- OugiGauge（次の1本までの量）から、ゲージの割合と、ストックの丸と奥義のボタンの札をどちらの系統で出すかを決める。
--
-- - 使える奥義のストックの丸・タッチの奥義のボタンの札（本数が 1 以上）・満タンの奥義ゲージは「使える」の系統（金）で出し、
--   空のストックの丸と 0 本の札は「使えない」の系統（弱い金属の色）で出す。体力が危ないときの赤とは別の系統にする
--   （色はクライアントの HudIsho の jotaiIroOf）
-- - 色だけに頼らない。丸は使える本数だけ塗り（空の丸は縁だけ）、札には本数の数字を出す（0 本の奥義のボタンは暗くする）
-- - ゲージは次の1本までの量を出し、本数が上限なら満タン（割合 1）で出す。ためている途中のゲージは橙のまま
-- - 本数・消費・溜まり方は変えない（表示だけの判断）

local Config = require("./Config")

local OugiHyoji = {}

-- 丸と札の系統。Tsukaeru は使える（金）、Tsukaenai は空・使えない（弱い金属の色）
export type Jotai = "Tsukaeru" | "Tsukaenai"
-- 奥義ゲージの系統。Tameru はためている途中（橙）、Manten は本数が上限の満タン（使えるの系統）
export type Gauge = "Tameru" | "Manten"

export type Hyoji = {
	-- 本数（0 から上限まで）
	stock: number,
	-- 次の1本までのゲージの割合（0 から 1。本数が上限なら 1）
	ratio: number,
	gauge: Gauge,
	-- ストックの丸ごとの系統（上限の本数だけ、左から順に）
	maru: { Jotai },
	-- タッチの奥義のボタンの札の系統
	fuda: Jotai,
}

-- stock と gauge は Player の Attribute の OugiStock と OugiGauge（数でなければ 0 とみなす）。params を省くと Config.luau の Ougi 節
function OugiHyoji.of(stock: unknown, gauge: unknown, params: Config.OugiSection?): Hyoji
	local p = params or Config.Ougi
	local hon = if type(stock) == "number" then math.clamp(math.floor(stock), 0, p.MaxStock) else 0
	local amount = if type(gauge) == "number" then gauge else 0
	local full = hon >= p.MaxStock
	local maru: { Jotai } = {}
	for index = 1, p.MaxStock do
		table.insert(maru, if index <= hon then "Tsukaeru" else "Tsukaenai")
	end
	return {
		stock = hon,
		ratio = if full then 1 else math.clamp(amount / p.PerStock, 0, 1),
		gauge = if full then "Manten" else "Tameru",
		maru = maru,
		fuda = if hon > 0 then "Tsukaeru" else "Tsukaenai",
	}
end

return OugiHyoji
