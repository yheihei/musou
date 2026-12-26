--!strict
-- 渡れない川（#658。配置の目印の欄 kawa の四角）の計算。橋の所は四角を分けて空けてある。
--
-- - naka: 点が川の中か（下忍の体を出さない）
-- - kakaru: まっすぐの道筋が川に掛かるか
-- - soto: 川の中の点を、いちばん近い岸か橋へ寄せる（将の体を出す時）
-- - michi: 拠点の外にいる将が拠点へ歩く時の経由点。まっすぐの道が川に掛かる時だけ、橋を通る道（拠点を結ぶつながり）の途中から
--   たどる
-- - tsunagu: 橋の所で分けた四角を 1 枚につなぐ（橋が落ちた後。#666）
-- - doko・temae・narabiOf: つないだ川から見て点がどちらの岸か、道筋を岸の手前で切った並び、部隊のデータを止める並びの四角（#666）
-- 四角と点は同じ座標（世界か、区画の中心から）で渡す

local Butai = require("./Butai")

export type Shikaku = { x: number, z: number, sizeX: number, sizeZ: number }

-- 拠点へ続く道 1 本。start は相手側の拠点の中心、keiyuten は start から目指す拠点への順の経由点
export type Michi = { start: Butai.Point, keiyuten: { Butai.Point } }

-- 基準の点から見た、点のいる所。Kawa は川（橋）の上、Kochira は基準と同じ岸、Mukou は川の向こう
export type Doko = "Kawa" | "Kochira" | "Mukou"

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

-- 点 a から b への線が四角 shikaku に掛かり始める所（a が 0、b が 1）。掛からなければ nil（縁に触れるだけなら掛からない）
local function kakariOf(shikaku: Shikaku, a: Butai.Point, b: Butai.Point): number?
	local hajime, owari = 0, 1
	for _, jiku in
		{
			{ a.x - shikaku.x, b.x - a.x, shikaku.sizeX / 2 },
			{ a.z - shikaku.z, b.z - a.z, shikaku.sizeZ / 2 },
		}
	do
		local p, d, hankei = jiku[1], jiku[2], jiku[3]
		if d == 0 then
			if math.abs(p) >= hankei then
				return nil
			end
		else
			local t1, t2 = (-hankei - p) / d, (hankei - p) / d
			hajime = math.max(hajime, math.min(t1, t2))
			owari = math.min(owari, math.max(t1, t2))
		end
	end
	return if hajime < owari then hajime else nil
end

-- 点 a と b を結ぶ線が、川の四角のどれかに掛かるか（縁に触れるだけなら掛からない）
function Kawa.kakaru(kawa: { Shikaku }, a: Butai.Point, b: Butai.Point): boolean
	for _, shikaku in kawa do
		if kakariOf(shikaku, a, b) then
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

-- 2 枚が同じ流れの川か。長い辺の向きが同じで、川幅の向きに重なる（並んで流れる別の川はつながない）
local function onajiNagareKa(a: Shikaku, b: Shikaku): boolean
	local yoko = a.sizeX >= a.sizeZ
	if yoko ~= (b.sizeX >= b.sizeZ) then
		return false
	end
	if yoko then
		return math.abs(a.z - b.z) < (a.sizeZ + b.sizeZ) / 2
	end
	return math.abs(a.x - b.x) < (a.sizeX + b.sizeX) / 2
end

-- 2 枚の四角を囲む 1 枚
local function kakomu(a: Shikaku, b: Shikaku): Shikaku
	local x0 = math.min(a.x - a.sizeX / 2, b.x - b.sizeX / 2)
	local x1 = math.max(a.x + a.sizeX / 2, b.x + b.sizeX / 2)
	local z0 = math.min(a.z - a.sizeZ / 2, b.z - b.sizeZ / 2)
	local z1 = math.max(a.z + a.sizeZ / 2, b.z + b.sizeZ / 2)
	return { x = (x0 + x1) / 2, z = (z0 + z1) / 2, sizeX = x1 - x0, sizeZ = z1 - z0 }
end

-- 橋の所で分けた四角を、同じ流れの物どうしで 1 枚につなぐ（橋が落ちた後の川。#666）。元の表は変えない
function Kawa.tsunagu(kawa: { Shikaku }): { Shikaku }
	local list: { Shikaku } = {}
	for _, shikaku in kawa do
		local current = shikaku
		local index = 1
		while index <= #list do
			local other = list[index]
			if onajiNagareKa(current, other) then
				-- つないだ四角は大きくなるので、前の物から見直す
				current = kakomu(other, current)
				table.remove(list, index)
				index = 1
			else
				index += 1
			end
		end
		table.insert(list, current)
	end
	return list
end

-- 川 kawa（tsunagu でつないだ物）から見て、点 (x, z) が基準の点 kijun と同じ岸か、川の向こうか、川の上か
function Kawa.doko(kawa: { Shikaku }, kijun: Butai.Point, x: number, z: number): Doko
	if Kawa.naka(kawa, x, z) then
		return "Kawa"
	end
	return if Kawa.kakaru(kawa, kijun, { x = x, z = z }) then "Mukou" else "Kochira"
end

-- 点の並び points（最初が今いる所）を、初めて川に掛かる所の手前 yohaku で切った並び。掛からなければそのままの写し
function Kawa.temae(kawa: { Shikaku }, points: { Butai.Point }, yohaku: number): { Butai.Point }
	local result: { Butai.Point } = {}
	for index, point in points do
		local mae = result[#result]
		if index > 1 and mae then
			local kakari: number? = nil
			for _, shikaku in kawa do
				local t = kakariOf(shikaku, mae, point)
				if t and (kakari == nil or t < kakari) then
					kakari = t
				end
			end
			if kakari then
				local nagasa = Butai.distance(mae, point)
				local t = math.max(kakari - (if nagasa > 0 then yohaku / nagasa else 0), 0)
				if t > 0 then
					table.insert(result, { x = mae.x + (point.x - mae.x) * t, z = mae.z + (point.z - mae.z) * t })
				end
				return result
			end
		end
		table.insert(result, { x = point.x, z = point.z })
	end
	return result
end

-- 四角を、部隊のデータの一歩を止める並び（Rakuseki.luau の Narabi。長い辺が並びの向き）にした物
function Kawa.narabiOf(shikaku: Shikaku): { x: number, z: number, ux: number, uz: number, hu: number, hv: number }
	if shikaku.sizeX >= shikaku.sizeZ then
		return { x = shikaku.x, z = shikaku.z, ux = 1, uz = 0, hu = shikaku.sizeX / 2, hv = shikaku.sizeZ / 2 }
	end
	return { x = shikaku.x, z = shikaku.z, ux = 0, uz = 1, hu = shikaku.sizeZ / 2, hv = shikaku.sizeX / 2 }
end

return Kawa
