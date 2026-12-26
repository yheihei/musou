--!strict
-- 渡れない川（#658。配置の目印の欄 kawa の四角）の計算。橋の所は四角を分けて空けてある。
--
-- - naka: 点が川の中か（下忍の体を出さない）
-- - kakaru: まっすぐの道筋が川に掛かるか
-- - soto: 川の中の点を、いちばん近い岸か橋へ寄せる（将の体を出す時）
-- - michi: 拠点の外にいる将が拠点へ歩く時の経由点。まっすぐの道が川に掛かる時だけ、橋を通る道（拠点を結ぶつながり）の途中から
--   たどる
-- 四角と点は同じ座標（世界か、区画の中心から）で渡す

local Butai = require("./Butai")

export type Shikaku = { x: number, z: number, sizeX: number, sizeZ: number }

-- 拠点へ続く道 1 本。start は相手側の拠点の中心、keiyuten は start から目指す拠点への順の経由点
export type Michi = { start: Butai.Point, keiyuten: { Butai.Point } }

local Kawa = {}

-- 点 position から線分 a–b までの距離
local function senKyori(position: Butai.Point, a: Butai.Point, b: Butai.Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	local nagasa2 = dx * dx + dz * dz
	local t = if nagasa2 > 0 then math.clamp(((position.x - a.x) * dx + (position.z - a.z) * dz) / nagasa2, 0, 1) else 0
	return Butai.distance(position, { x = a.x + dx * t, z = a.z + dz * t })
end

-- 点 (x, z) が、川の四角のどれかの中か（縁を含む）
function Kawa.naka(kawa: { Shikaku }, x: number, z: number): boolean
	for _, shikaku in kawa do
		if math.abs(x - shikaku.x) <= shikaku.sizeX / 2 and math.abs(z - shikaku.z) <= shikaku.sizeZ / 2 then
			return true
		end
	end
	return false
end

-- 点 a と b を結ぶ線が、川の四角のどれかに掛かるか（縁に触れるだけなら掛からない）
function Kawa.kakaru(kawa: { Shikaku }, a: Butai.Point, b: Butai.Point): boolean
	for _, shikaku in kawa do
		local hajime, owari = 0, 1
		local hazure = false
		for _, jiku in
			{
				{ a.x - shikaku.x, b.x - a.x, shikaku.sizeX / 2 },
				{ a.z - shikaku.z, b.z - a.z, shikaku.sizeZ / 2 },
			}
		do
			local p, d, hankei = jiku[1], jiku[2], jiku[3]
			if d == 0 then
				hazure = hazure or math.abs(p) >= hankei
			else
				local t1, t2 = (-hankei - p) / d, (hankei - p) / d
				hajime = math.max(hajime, math.min(t1, t2))
				owari = math.min(owari, math.max(t1, t2))
			end
		end
		if not hazure and hajime < owari then
			return true
		end
	end
	return false
end

-- 川の中の点 (x, z) を、四角のいちばん近い縁から yohaku だけ外へ寄せた点。川の外の点はそのまま
function Kawa.soto(kawa: { Shikaku }, x: number, z: number, yohaku: number): (number, number)
	for _, shikaku in kawa do
		local hu, hv = shikaku.sizeX / 2, shikaku.sizeZ / 2
		local dx, dz = x - shikaku.x, z - shikaku.z
		if math.abs(dx) <= hu and math.abs(dz) <= hv then
			if hu - math.abs(dx) < hv - math.abs(dz) then
				return shikaku.x + (if dx < 0 then -1 else 1) * (hu + yohaku), z
			end
			return x, shikaku.z + (if dz < 0 then -1 else 1) * (hv + yohaku)
		end
	end
	return x, z
end

-- 点 position から拠点の中心 goal へ歩く経由点（goal は含まない）。まっすぐの道が川に掛からなければ空。掛かるなら、goal へ続く道
-- michiList のうち position にいちばん近い道の、近い区間の先からたどる。その点へも川に掛かるなら、掛からない手前の点から
function Kawa.michi(kawa: { Shikaku }, michiList: { Michi }, goal: Butai.Point, position: Butai.Point): { Butai.Point }
	if not Kawa.kakaru(kawa, position, goal) then
		return {}
	end
	local best: { Butai.Point }? = nil
	local bestIndex, bestGap = 1, math.huge
	for _, michi in michiList do
		local points: { Butai.Point } = { michi.start }
		for _, point in michi.keiyuten do
			table.insert(points, point)
		end
		table.insert(points, goal)
		for index = 1, #points - 1 do
			local gap = senKyori(position, points[index], points[index + 1])
			if gap < bestGap then
				best, bestIndex, bestGap = points, index, gap
			end
		end
	end
	if not best then
		return {}
	end
	local hajime = bestIndex + 1
	while hajime > 1 and Kawa.kakaru(kawa, position, best[hajime]) do
		hajime -= 1
	end
	local result: { Butai.Point } = {}
	for index = hajime, #best - 1 do
		table.insert(result, { x = best[index].x, z = best[index].z })
	end
	return result
end

return Kawa
