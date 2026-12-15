--!strict
-- 遠くの交戦の損害の倍率（#563。本人 2026-12-15「プレイヤーと軍団が離れてる場合に自動戦闘が行われると思うのだがあれの進行が
-- 早すぎる。現状の30%ぐらいの速さで進行しても良い」）。Roblox の API は使わない。値は Config.luau の Enkei 節。
--
-- - 損害を受ける側（部隊・将）の位置と、いちばん近い出撃メンバーとの水平の距離で決める（複数人ならいちばん近い人）
-- - Chikai 以内は 1、Toi より遠いか出撃メンバーがいなければ Bai、その間は直線でつなぐ
-- - 掛けるのは Kosen（部隊どうし・将どうし）と Tanki（単騎の将と部隊の両向き）の損害。Side の songaiBai に入れて渡す
-- - 飛び道具（鉄砲の隊・櫓・伏兵の鉄砲・狙撃）が将と部隊に与える損害にも掛ける（#569。TobidoguService）

local Config = require("./Config")
local Jittaikaken = require("./Jittaikaken")

export type Params = Config.EnkeiSection
export type Point = { x: number, z: number }

local Enkei = {}

-- いちばん近い出撃メンバーとの距離 kyori（いなければ nil）での損害の倍率
function Enkei.baiOf(kyori: number?, params: Params?): number
	local p = params or Config.Enkei
	local bai = math.clamp(p.Bai, 0, 1)
	if kyori == nil or kyori ~= kyori then
		return bai
	end
	if kyori <= p.Chikai then
		return 1
	end
	if kyori >= p.Toi or p.Toi <= p.Chikai then
		return bai
	end
	local t = (kyori - p.Chikai) / (p.Toi - p.Chikai)
	return 1 + (bai - 1) * t
end

-- 位置 position の損害の倍率。points は出撃メンバーの水平の位置
function Enkei.baiAt(position: Point, points: { Point }, params: Params?): number
	return Enkei.baiOf(Jittaikaken.nearestDistance(position, points), params)
end

-- 整数の損害 songai（兵数）に倍率 bai を掛けて、今回減らす兵数と次へ持ち越す 1 未満の端数を返す。hasu は前から持ち越した
-- 端数（#569。飛び道具の斉射は 1 回ずつ整数で減らすので、Kosen と同じく端数を持ち越す）。減らす数は songai を超えない
function Enkei.heisuOf(songai: number, bai: number, hasu: number?): (number, number)
	if songai <= 0 then
		return 0, hasu or 0
	end
	local value = songai * math.clamp(bai, 0, 1) + math.clamp(hasu or 0, 0, 1)
	local whole = math.min(math.floor(value), songai)
	return whole, math.clamp(value - whole, 0, 1 - 1e-9)
end

return Enkei
