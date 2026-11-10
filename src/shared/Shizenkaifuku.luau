--!strict
-- プレイヤーの体力の自然回復の計算（#136）。Roblox が操作キャラクターに自動で入れる Health スクリプトと同じ式で、
-- 率と間隔を Config.Stats.Shizenkaifuku に置く（数値バランスは Config にだけ書く）。
-- 動かすのは PlayerService（体が出たときに既定の Health を外し、この式を回す）

local Shizenkaifuku = {}

export type Params = {
	Ritsu: number, -- 1 秒に戻る量（最大体力に対する割合）
	Kankaku: number, -- 戻す間隔（秒）
}

-- 回復を待っている体力か（0 より上の率で、最大より少ない）
function Shizenkaifuku.matsu(health: number, maxHealth: number, params: Params): boolean
	return params.Ritsu > 0 and health < maxHealth
end

-- dt 秒たった後の体力。最大体力 × 率 × 秒だけ戻し、最大体力を超えない
function Shizenkaifuku.tsugi(health: number, maxHealth: number, dt: number, params: Params): number
	if not Shizenkaifuku.matsu(health, maxHealth, params) then
		return health
	end
	return math.min(health + dt * params.Ritsu * maxHealth, maxHealth)
end

return Shizenkaifuku
