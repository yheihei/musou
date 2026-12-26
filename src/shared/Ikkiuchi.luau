--!strict
-- 首領との一騎打ちの計算（#654 の本人の依頼 2026-12-26「砦の中に最初からコハクがいるようにしといて。ずっとこはくと咲耶は戦ってるの」）。
-- 配置の部隊の欄 ikkiuchi（Haichi.luau）を書いた将が、相手の軍の首領と戦う。動かすのは IkkiuchiService。Roblox に依存しない
--
-- - 首領は遠くのデータの戦い（JoninService の fightJonin）に入らないので、どちらの体も出ていない間は、同じ将どうしの式
--   （Kosen.joninDamage）で、将から首領へだけ減らす。首領の体が出ている間は、型が当たった時だけ減る（#650 と同じ）
-- - データの戦いでは、首領の体力を下限（上限 × ShitaRate）より下へ減らさない。見ていない所で負けが決まらない
-- - 門が閉じている間は、助けに入れないので、型の当たりでも 2 人の体力を下限より下へ減らさない（JoninService.setShita）

local Config = require("./Config")
local Kosen = require("./Kosen")

local Ikkiuchi = {}

-- 体力の下限（上限 max に対して）
function Ikkiuchi.shitaOf(max: number): number
	return math.max(max, 0) * math.clamp(Config.Ikkiuchi.ShitaRate, 0, 1)
end

-- データの戦いで dt 秒戦った後の、首領の体力。下限より下にはしない（もう下限より下なら、そのまま）
function Ikkiuchi.susumeru(sho: Kosen.JoninSide, shuryo: Kosen.JoninSide, max: number, dt: number): number
	local shita = math.min(Ikkiuchi.shitaOf(max), shuryo.health)
	local songai = Kosen.joninDamage(sho, shuryo) * Config.Ikkiuchi.Bai * math.max(dt, 0)
	return math.max(shuryo.health - songai, shita)
end

-- 体力の下限 shita がある将の体力を before から value にする時の、書いてよい値。回復と、下限より下からの書き込みでは変えない
function Ikkiuchi.tomeru(before: number, value: number, shita: number?): number
	if shita == nil or value >= before then
		return value
	end
	return math.max(value, math.min(shita, before))
end

return Ikkiuchi
