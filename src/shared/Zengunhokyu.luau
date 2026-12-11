--!strict
-- 秘計の全軍補給（#524）の対象と戻す体力。使った人の軍の、倒れていない将（上忍・首領）とプレイヤーの体力を、
-- 最大体力の割合だけ戻す（上限は最大体力）。割合は Config.luau の Zengunhokyu 節にある。Roblox の API は使わない。
--
-- - 対象は発動者と同じ軍のものだけ。倒れている（体力 0。将の一時退避・プレイヤーの復活待ちを含む）ものは戻さない
-- - もう満タンのものは対象に数えない。対象が 1 つも無ければ発動できない（NoTarget）

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.ZengunhokyuSection

-- 全軍補給の対象の候補。プレイヤーは UserId の文字列、上忍と首領はキャラクター ID
export type Candidate = {
	id: string,
	gun: Gun.Gun,
	health: number,
	maxHealth: number,
}

local Zengunhokyu = {}

-- 体力 health・最大体力 maxHealth のものに全軍補給を使った後の体力。最大体力の Rate の割合を足し、最大体力で止める。
-- 倒れている（体力 0 以下）か、最大体力が 0 以下なら変えない
function Zengunhokyu.kaifukuOf(health: number, maxHealth: number, params: Params?): number
	if health <= 0 or maxHealth <= 0 then
		return health
	end
	local rate = (params or Config.Zengunhokyu).Rate
	return math.min(health + maxHealth * math.max(rate, 0), maxHealth)
end

-- 候補のうち、gun の軍の発動者の全軍補給で体力が戻るもの（同じ軍・倒れていない・満タンでない）を、候補の順に返す
function Zengunhokyu.taishoOf(gun: Gun.Gun, candidates: { Candidate }): { Candidate }
	local result = {}
	for _, candidate in candidates do
		if candidate.gun == gun and candidate.health > 0 and candidate.health < candidate.maxHealth then
			table.insert(result, candidate)
		end
	end
	return result
end

return Zengunhokyu
