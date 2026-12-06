--!strict
-- 伊賀3 の遠景の部品の並び（#350・#370。Iga3Enkei.luau。東西の段々畑の上の城下の家）の検査。山・丘・段々畑・田畑は地形
-- （Iga3Chikei.spec.luau）。組み立て（Model 1 つ・当たりなし・影なし・読み込み方）は置く道具の検査
-- （tools/place/iga3_kukaku.spec.luau・iga3_keshiki.spec.luau）

local Haichi = require("./Haichi")
local Iga3Chikei = require("./Iga3Chikei")
local Iga3Enkei = require("./Iga3Enkei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local list = Iga3Enkei.buhinOf()
local haichi = Haichi.get(Iga3Enkei.STAGE) :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi

-- 部品の水平の外接の箱（上から見て回した部品も入る）
local function hakoOf(buhin: Iga3Enkei.Buhin): (number, number, number, number)
	local rad = math.rad(buhin.yaw)
	local c, s = math.abs(math.cos(rad)), math.abs(math.sin(rad))
	local hx, hz = (c * buhin.sx + s * buhin.sz) / 2, (s * buhin.sx + c * buhin.sz) / 2
	return buhin.x - hx, buhin.x + hx, buhin.z - hz, buhin.z + hz
end

local function hajimari(text: string, prefix: string): boolean
	return string.sub(text, 1, #prefix) == prefix
end

test(
	"遠景は城下の家 16 軒（体 1・屋根 2）の 48 部品で、くさびの山・段々畑の箱・田畑の板（#350）は無い。形は箱とくさびだけで、明かり・炎・所属の印を持たない",
	function()
		expect(Iga3Enkei.buhinOf()).toEqual(list)
		expect(Iga3Enkei.VERSION).toBe("2026-12-06.2")
		expect(#list).toBe(48)
		expect(#list <= Iga3Enkei.BUHIN_MAX).toBe(true)
		local names: { [string]: boolean } = {}
		local kazu: { [string]: number } = {}
		for _, buhin in list do
			expect(buhin.group).toBe(Iga3Enkei.MODEL)
			expect(names[buhin.name]).toBe(nil)
			names[buhin.name] = true
			expect(buhin.shape == nil or buhin.shape == "Wedge").toBe(true)
			expect(buhin.pitch).toBe(nil)
			expect(buhin.roll).toBe(nil)
			expect(buhin.akari).toBe(nil)
			expect(buhin.honoo).toBe(nil)
			expect(buhin.kyotenIro).toBe(nil)
			expect(buhin.mon).toBe(nil)
			local shu = string.match(buhin.name, "^(%a-)[NSEW]%d*$") :: string
			kazu[shu] = (kazu[shu] or 0) + 1
		end
		expect(kazu).toEqual({ Ie = 16, Yane = 32 })
		expect((Iga3Enkei :: any).YAMA).toBe(nil)
	end
)

test(
	"家は区画の外で、段々畑のいちばん上の段（地形の平らな所）にちょうど載る。西の段々畑は東より低い（夕暮れの影）",
	function()
		expect(Iga3Enkei.KUKAKU).toEqual({ sizeX = mejirushi.kukakuSizeX, sizeZ = mejirushi.kukakuSizeZ })
		local hanX, hanZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
		for _, buhin in list do
			local x0, x1, z0, z1 = hakoOf(buhin)
			if not (x0 >= hanX or x1 <= -hanX or z0 >= hanZ or z1 <= -hanZ) then
				error(`{buhin.name} が区画の中にかかる（{x0}〜{x1}, {z0}〜{z1}）`)
			end
			if hajimari(buhin.name, "Ie") then
				local shita = buhin.y - buhin.sy / 2
				-- 体の足もとの四隅と真ん中の地形が、家の床と同じ高さ
				for _, ten in { { x0, z0 }, { x0, z1 }, { x1, z0 }, { x1, z1 }, { buhin.x, buhin.z } } do
					local h = Iga3Chikei.takasa(ten[1], ten[2])
					if math.abs(h - shita) > 1e-6 then
						error(`{buhin.name} の足もと ({ten[1]}, {ten[2]}) の地形が {h}（家の床 {shita}）`)
					end
				end
			end
		end
		local ue: { [string]: number } = {}
		for _, tanada in Iga3Enkei.TANADA do
			ue[tanada.muki] = math.max(ue[tanada.muki] or 0, tanada.dan * tanada.takasa)
		end
		expect(ue).toEqual({ W = 28, E = 52 })
	end
)

test(
	"遠景を包む箱は、ほかの区画（配置の構成に区画の中心を持つステージ）の範囲から 1024 以上離れる",
	function()
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, buhin in list do
			local a, b, c, d = hakoOf(buhin)
			x0, x1, z0, z1 = math.min(x0, a), math.max(x1, b), math.min(z0, c), math.max(z1, d)
		end
		local chushin = mejirushi.kariKukaku :: { x: number, z: number }
		expect({ chushin.x, chushin.z }).toEqual({ 0, -8000 })
		local aida: { [string]: number } = {}
		for id, teigi in Haichi.definitions do
			local m = teigi.shikenMejirushi
			local c = if m then m.kariKukaku else nil
			if id == Iga3Enkei.STAGE or not m or not c then
				continue
			end
			local dx = math.max(c.x - m.kukakuSizeX / 2 - (chushin.x + x1), chushin.x + x0 - (c.x + m.kukakuSizeX / 2))
			local dz = math.max(c.z - m.kukakuSizeZ / 2 - (chushin.z + z1), chushin.z + z0 - (c.z + m.kukakuSizeZ / 2))
			aida[id] = math.floor(math.max(dx, dz))
			if aida[id] < 1024 then
				error(`遠景が {id} の区画から {aida[id]}`)
			end
		end
		expect(aida.Iga2Shin).toBe(2215)
		expect(aida.Iga4 >= 1024).toBe(true)
	end
)
