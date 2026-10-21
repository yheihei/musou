--!strict
-- 伊賀1の仮版の目印の位置（iga1_kari.luau が置く位置）で、道の障壁（#129 の PM判断 2026-10-21 20:08。
-- src/shared/MichiShoheki.luau）の通れる範囲を作り、確認条件のうち位置だけで決まるものを確かめる。
-- 8拠点・10のつながりと出撃・退避の地点を行き来でき、拠点の戦う広さを削らず、落石の岩で道を塞げ、
-- 別の道の部隊が壁を挟んで交戦しないこと。Studio の歩きと戦いの確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local MichiShoheki = require("../../src/shared/MichiShoheki")
local Iga1Kari = require("./iga1_kari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- プレースの出撃地点（iga1_kari.spec.luau と同じ。伊賀の本陣の北の外、z = 440、x = -18・-6・6・18）
local SHUTSUGEKI = { { x = -18, z = 440 }, { x = -6, z = 440 }, { x = 6, z = 440 }, { x = 18, z = 440 } }

-- 落石の岩の並び（RakusekiService）。真ん中の岩の直径、左右の岩の直径と真ん中からの間隔、地面に沈める割合
local ROCK_SIDE_DIAMETER = 10
local ROCK_SIDE_OFFSET = 11
local ROCK_SINK = 0.25

local function nyuryoku(): MichiShoheki.Nyuryoku
	local haichi = Iga1Kari.HAICHI
	local kyoten = {}
	for _, item in haichi.kyoten do
		table.insert(kyoten, { id = item.id, x = item.x, z = item.z, sizeX = item.size, sizeZ = item.size })
	end
	local tsunagari = {}
	for _, item in haichi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.a, kyotenB = item.b, keiyuten = item.keiyuten })
	end
	local shutsugeki = {}
	for index, chiten in SHUTSUGEKI do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	local taihi = {}
	for _, item in haichi.taihi do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	local rakuseki = {}
	for _, item in haichi.rakuseki do
		table.insert(rakuseki, { id = item.id, kyotenA = item.a, kyotenB = item.b, x = item.x, z = item.z })
	end
	return { kyoten = kyoten, tsunagari = tsunagari, shutsugeki = shutsugeki, taihi = taihi, rakuseki = rakuseki }
end

local function centerOf(id: string): MichiShoheki.Point
	for _, item in Iga1Kari.HAICHI.kyoten do
		if item.id == id then
			return { x = item.x, z = item.z }
		end
	end
	error(`拠点 {id} が無い`)
end

-- つながりの道筋（拠点の中心 → 経由点 → 相手の拠点の中心）
local function michisujiOf(item: any): { MichiShoheki.Point }
	local points = { centerOf(item.a) }
	for _, point in item.keiyuten do
		table.insert(points, point)
	end
	table.insert(points, centerOf(item.b))
	return points
end

local function allClear(hani: MichiShoheki.TsukoHani, from: MichiShoheki.Point, route: { MichiShoheki.Point }): boolean
	local x, z = from.x, from.z
	for _, point in route do
		if not MichiShoheki.segmentClear(hani, x, z, point.x, point.z, 0) then
			return false
		end
		x, z = point.x, point.z
	end
	return true
end

local hani = MichiShoheki.build(nyuryoku())

test(
	"伊賀1の仮版の目印で範囲を作ると、問題も、つながりに無い重なり（近道）も無い",
	function()
		expect(hani.mondai).toEqual({})
		expect(MichiShoheki.chikamichiOf(hani)).toEqual({})
		local kinds: { [string]: number } = {}
		for _, shikaku in hani.shikaku do
			kinds[shikaku.kind] = (kinds[shikaku.kind] or 0) + 1
		end
		-- 拠点 8、道は10本のつながりの区間 20、足場は出撃地点の1つと退避地点の3つ、本陣の外の退避地点をつなぐ通路 3
		expect(kinds).toEqual({ Kyoten = 8, Michi = 20, Ashiba = 4, Tsuro = 3 })
		-- 落石地点 5 か所の両側に狭めの岩
		expect(#hani.sebame).toBe(10)
	end
)

test(
	"10本のつながりの道筋（部隊が経由点をたどる線）は、どれも範囲の中だけを通り、狭めの岩にかからない",
	function()
		expect(#Iga1Kari.HAICHI.tsunagari).toBe(10)
		for _, item in Iga1Kari.HAICHI.tsunagari do
			local points = michisujiOf(item)
			for index = 1, #points - 1 do
				local a, b = points[index], points[index + 1]
				expect(MichiShoheki.segmentClear(hani, a.x, a.z, b.x, b.z, 0)).toBe(true)
			end
		end
	end
)

test("8拠点の中の戦う広さ（通常拠点 80 × 80・本陣 110 × 110）は、どこも通れる", function()
	for _, item in Iga1Kari.HAICHI.kyoten do
		local half = item.size / 2
		for dx = -half, half, 5 do
			for dz = -half, half, 5 do
				expect(MichiShoheki.contains(hani, item.x + dx, item.z + dz)).toBe(true)
			end
		end
	end
end)

test(
	"出撃地点と退避地点に立て、伊賀の本陣と範囲の中だけを通って行き来できる",
	function()
		local honjin = centerOf("IgaHonjin")
		local chitenList = table.clone(SHUTSUGEKI)
		for _, item in Iga1Kari.HAICHI.taihi do
			table.insert(chitenList, { x = item.x, z = item.z })
		end
		for _, chiten in chitenList do
			expect(MichiShoheki.contains(hani, chiten.x, chiten.z, Config.MichiShoheki.AshibaYoyu - 1)).toBe(true)
			local iki = MichiShoheki.route(hani, honjin.x, honjin.z, { chiten }, 0)
			expect(allClear(hani, honjin, iki)).toBe(true)
			local kaeri = MichiShoheki.route(hani, chiten.x, chiten.z, { honjin }, 0)
			expect(allClear(hani, chiten, kaeri)).toBe(true)
		end
	end
)

test(
	"どの拠点からどの拠点へも、範囲の中だけを通る道筋があり、個体も壁を回り込んで着く",
	function()
		local list = Iga1Kari.HAICHI.kyoten
		for _, a in list do
			for _, b in list do
				if a ~= b then
					local route = MichiShoheki.route(hani, a.x, a.z, { { x = b.x, z = b.z } }, 0)
					expect(allClear(hani, { x = a.x, z = a.z }, route)).toBe(true)
					expect(route[#route]).toEqual({ x = b.x, z = b.z })
				end
			end
		end
		-- 個体の歩き（縁から KotaiFuchi 内側）でも、伊賀の本陣から風魔の本陣へ次の点をたどって着く
		local fuchi = Config.MichiShoheki.KotaiFuchi
		local from, to = centerOf("IgaHonjin"), centerOf("FumaHonjin")
		local x, z = from.x, from.z
		local arrived = false
		for _ = 1, 60 do
			local nx, nz = MichiShoheki.nextPoint(hani, x, z, to.x, to.z, fuchi)
			expect(MichiShoheki.segmentClear(hani, x, z, nx, nz, fuchi)).toBe(true)
			x, z = nx, nz
			if math.abs(x - to.x) < 1e-6 and math.abs(z - to.z) < 1e-6 then
				arrived = true
				break
			end
		end
		expect(arrived).toBe(true)
	end
)

test(
	"落石地点では、岩の並ぶ線の上の道を落石の岩の並びより狭め、岩で塞げる",
	function()
		-- 左右の岩の、地面の高さでの外の端（真ん中からの距離）
		local radius = ROCK_SIDE_DIAMETER / 2
		local lift = ROCK_SIDE_DIAMETER * (0.5 - ROCK_SINK)
		local rockHalf = ROCK_SIDE_OFFSET + math.sqrt(radius * radius - lift * lift)
		expect(Config.MichiShoheki.SebameHaba / 2 < rockHalf).toBe(true)
		for _, item in Iga1Kari.HAICHI.rakuseki do
			local a, b = centerOf(item.a), centerOf(item.b)
			local dx, dz = b.x - a.x, b.z - a.z
			local length = math.sqrt(dx * dx + dz * dz)
			local plus, minus = MichiShoheki.habaAlong(hani, item.x, item.z, -dz / length, dx / length)
			expect(plus <= rockHalf).toBe(true)
			expect(minus <= rockHalf).toBe(true)
			-- 岩を落とさなければ、狭めの間を通れる
			expect(plus >= Config.MichiShoheki.SebameHaba / 2 - 0.5).toBe(true)
			expect(minus >= Config.MichiShoheki.SebameHaba / 2 - 0.5).toBe(true)
		end
	end
)

test(
	"別のつながりの道の部隊が、壁を挟んで交戦を始める距離（Kosen 節の StartDistance）まで近づかない",
	function()
		local samples: { { tsunagari: number, x: number, z: number } } = {}
		for index, item in Iga1Kari.HAICHI.tsunagari do
			local points = michisujiOf(item)
			for k = 1, #points - 1 do
				local a, b = points[k], points[k + 1]
				local length = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
				local steps = math.ceil(length / 4)
				for step = 0, steps do
					local t = step / steps
					table.insert(samples, { tsunagari = index, x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t })
				end
			end
		end
		local limit = Config.Kosen.StartDistance
		local across = 0
		for i = 1, #samples do
			local p = samples[i]
			for j = i + 1, #samples do
				local q = samples[j]
				if p.tsunagari ~= q.tsunagari then
					local dx, dz = p.x - q.x, p.z - q.z
					if
						dx * dx + dz * dz < limit * limit and not MichiShoheki.segmentClear(hani, p.x, p.z, q.x, q.z, 0)
					then
						across += 1
					end
				end
			end
		end
		expect(across).toBe(0)
	end
)
