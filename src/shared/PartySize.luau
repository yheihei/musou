--!strict
-- 人数による調整。出撃したときのパーティーの人数で、敵軍の上忍と首領の体力と、敵将の率いる兵数と、兵力を増やし、
-- 1人でも4人でも同じくらいの難しさにする。倍率の表は Config.luau の PartySize 節にある。Roblox の API は使わない。
--
-- - 人数は出撃したときのパーティーの人数で決め、途中で抜けても変えない（呼ぶ側が出撃したときの人数を渡す）
-- - 人数は 1 から表の長さまでに収める
-- - 味方軍の上忍と首領は人数で変えない
-- - 兵力（再出撃の残り回数）は倍率ではなく、表の人数の位置の回数をそのまま使う（#276）
-- - 難易度は M1 では「普通」の1つだけなので、難易度による違いは持たない

local Config = require("./Config")
local Gun = require("./Gun")
local Stats = require("./Stats")

export type Params = Config.PartySizeSection

local PartySize = {}

-- 表の人数 count の倍率。人数は 1 から表の長さまでに収める。表が空なら 1
function PartySize.multiplier(list: { number }, count: number): number
	if #list == 0 then
		return 1
	end
	local index = math.clamp(math.floor(count), 1, #list)
	return list[index]
end

-- 敵軍の上忍と首領の体力の倍率
function PartySize.joninHealthOf(count: number, params: Params?): number
	local p = params or Config.PartySize
	return PartySize.multiplier(p.JoninHealth, count)
end

-- 敵将（敵軍の上忍）が率いる部隊の開始時の兵数の倍率
function PartySize.joninHeisuOf(count: number, params: Params?): number
	local p = params or Config.PartySize
	return PartySize.multiplier(p.JoninHeisu, count)
end

-- 人数 count で出撃したときの兵力（パーティーで共有する再出撃の残り回数）。表の人数の位置の回数で、表の外の人数は端の値。
-- 表が空なら 0
function PartySize.heiryokuOf(count: number, params: Params?): number
	local p = params or Config.PartySize
	if #p.Heiryoku == 0 then
		return 0
	end
	return math.max(0, math.floor(PartySize.multiplier(p.Heiryoku, count)))
end

-- 人数 count で出撃したときの、上忍と首領の能力値の補正。敵軍だけ体力の最大を上げ、味方軍は空。
-- 体力の補正を敵軍だけにする差は残す（PM の仮の判断 2026-12-01 #226。理由は未記録）
function PartySize.modifiersOf(gun: Gun.Gun, count: number, params: Params?): { Stats.Modifier }
	if gun ~= "Tekigun" then
		return {}
	end
	local multiplier = PartySize.joninHealthOf(count, params)
	if multiplier == 1 then
		return {}
	end
	return { { stat = "MaxHealth", multiply = multiplier } }
end

return PartySize
