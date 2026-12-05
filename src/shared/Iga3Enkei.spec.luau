--!strict
-- 伊賀3 の遠景の部品の並び（#350。Iga3Enkei.luau）の検査。歩く所からの見え方（本陣から北・本丸から南・西曲輪から西）は、
-- 城の部品と道の障壁の並びを持つ Iga3Shiro.spec.luau が計算する。組み立て（Model 1 つ・当たりなし・影なし・読み込み方）は
-- 置く道具の検査（tools/place/iga3_kukaku.spec.luau）

local Haichi = require("./Haichi")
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
	"遠景の部品は 150 以内で、Model 1 つにまとまる。形は箱とくさびだけで、明かり・炎・所属の印を持たない。同じ並びを返す",
	function()
		expect(Iga3Enkei.buhinOf()).toEqual(list)
		expect(Iga3Enkei.VERSION).toBe("2026-12-06.1")
		expect(Iga3Enkei.BUHIN_MAX).toBe(150)
		expect(#list).toBe(144)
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
			expect(buhin.tooku).toBe(nil)
			expect(buhin.kyotenIro).toBe(nil)
			expect(buhin.mon).toBe(nil)
			expect(buhin.transparency).toBe(nil)
			expect(buhin.sx >= 1 and buhin.sy >= 1 and buhin.sz >= 1).toBe(true)
			-- Roblox の部品の大きさの限り（2048）の内
			expect(math.max(buhin.sx, buhin.sy, buhin.sz) <= 2048).toBe(true)
			local shu = string.match(buhin.name, "^(%a-)[NSEW]%d*$") :: string
			kazu[shu] = (kazu[shu] or 0) + 1
		end
		-- 山 37（くさび 2 枚ずつ）、段々畑 4 か所（4 段ずつ）、城下の屋根 16 軒（体 1・屋根 2）、田畑 6
		expect(kazu).toEqual({ Yama = 74, Tanada = 16, Ie = 16, Yane = 32, Ta = 6 })
		expect(#Iga3Enkei.YAMA).toBe(37)
	end
)

test(
	"どの部品も区画（800 × 1000）の外で、区画の縁から北・南へ 1300、東西へ 1000 の内。足もとは床の上の面より下へ沈み、田畑のほかは平たくない",
	function()
		expect(Iga3Enkei.KUKAKU).toEqual({ sizeX = mejirushi.kukakuSizeX, sizeZ = mejirushi.kukakuSizeZ })
		local hanX, hanZ = mejirushi.kukakuSizeX / 2, mejirushi.kukakuSizeZ / 2
		local H = Iga3Enkei.HIROGARI
		for _, buhin in list do
			local x0, x1, z0, z1 = hakoOf(buhin)
			if not (x0 >= hanX or x1 <= -hanX or z0 >= hanZ or z1 <= -hanZ) then
				error(`{buhin.name} が区画の中にかかる（{x0}〜{x1}, {z0}〜{z1}）`)
			end
			expect(x0 >= -hanX - H.yoko and x1 <= hanX + H.yoko).toBe(true)
			expect(z0 >= -hanZ - H.kita and z1 <= hanZ + H.minami).toBe(true)
			local shita, ue = buhin.y - buhin.sy / 2, buhin.y + buhin.sy / 2
			if hajimari(buhin.name, "Ta") and not hajimari(buhin.name, "Tanada") then
				expect(ue).toBe(Iga3Enkei.TA.ue)
			elseif hajimari(buhin.name, "Ie") or hajimari(buhin.name, "Yane") then
				-- 屋根は段々畑のいちばん上の段の上
				expect(shita >= 40).toBe(true)
			else
				expect(shita).toBe(-Iga3Enkei.SHIZUMI)
				expect(ue >= 12).toBe(true)
			end
		end
	end
)

test(
	"遠景を包む箱は、ほかの区画（配置の構成に区画の中心を持つステージ）の範囲から 1024 以上離れる。伊賀2 は南へ 1330、伊賀4 は北へ 1709。ロビーと伊賀1（z -1472 より南）からも離れる",
	function()
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, buhin in list do
			local a, b, c, d = hakoOf(buhin)
			x0, x1, z0, z1 = math.min(x0, a), math.max(x1, b), math.min(z0, c), math.max(z1, d)
		end
		local chushin = mejirushi.kariKukaku :: { x: number, z: number }
		expect({ chushin.x, chushin.z }).toEqual({ 0, -8000 })
		local aida: { [string]: number } = {}
		local kazu = 0
		for id, teigi in Haichi.definitions do
			local m = teigi.shikenMejirushi
			local c = if m then m.kariKukaku else nil
			if id == Iga3Enkei.STAGE or not m or not c then
				continue
			end
			kazu += 1
			-- 縁どうしの間（東西か南北の離れている方）
			local dx = math.max(c.x - m.kukakuSizeX / 2 - (chushin.x + x1), chushin.x + x0 - (c.x + m.kukakuSizeX / 2))
			local dz = math.max(c.z - m.kukakuSizeZ / 2 - (chushin.z + z1), chushin.z + z0 - (c.z + m.kukakuSizeZ / 2))
			aida[id] = math.floor(math.max(dx, dz))
			if aida[id] < 1024 then
				error(`遠景が {id} の区画から {aida[id]}`)
			end
		end
		expect(kazu >= 2).toBe(true)
		expect(aida.Iga2Shin).toBe(1330)
		expect(aida.Iga4).toBe(1709)
		-- ロビー（原点）・伊賀1 の地形（tools/place/iga1_keshiki.luau の CHIKEI。z -1472〜1216）は、ずっと南
		expect(chushin.z + z1 < -1472 - 1024).toBe(true)
	end
)

test(
	"山はくさび 2 枚で、高い端が頂で合う。層は遠いほど高く、色は淡い（近い層は濃い青緑、遠い層は灰に近い）。北と南の遠い層は 290 以上",
	function()
		-- 層の色: 遠いほど明るく、彩りは薄い
		local so = Iga3Enkei.SO
		expect(#so).toBe(3)
		for index = 1, #so do
			local c = so[index].color
			expect(math.max(c[1], c[2], c[3]) - math.min(c[1], c[2], c[3]) <= 30).toBe(true)
			-- 緑がいちばん強いか、青と並ぶ（青緑〜灰）
			expect(c[2] >= c[1] and c[3] >= c[1]).toBe(true)
			if index > 1 then
				local mae = so[index - 1].color
				expect(c[1] + c[2] + c[3] > mae[1] + mae[2] + mae[3]).toBe(true)
			end
		end
		local yama: { Iga3Enkei.Buhin } = {}
		for _, buhin in list do
			if hajimari(buhin.name, "Yama") then
				table.insert(yama, buhin)
				expect(buhin.shape).toBe("Wedge")
			end
		end
		expect(#yama).toBe(2 * #Iga3Enkei.YAMA)
		local saikou: { [string]: { number } } = {}
		for index, teigi in Iga3Enkei.YAMA do
			local a, b = yama[index * 2 - 1], yama[index * 2]
			-- くさびの高い端（ローカルの +Z の側。Ry(yaw) で (sin yaw, 0, cos yaw)）の真ん中が、2 枚で同じ点（頂の真下）
			local function takaiOf(buhin: Iga3Enkei.Buhin): (number, number)
				local rad = math.rad(buhin.yaw)
				return buhin.x + math.sin(rad) * buhin.sz / 2, buhin.z + math.cos(rad) * buhin.sz / 2
			end
			local ax, az = takaiOf(a)
			local bx, bz = takaiOf(b)
			expect(math.abs(ax - bx) < 0.01 and math.abs(az - bz) < 0.01).toBe(true)
			expect(a.y + a.sy / 2).toBe(teigi.takasa)
			expect(b.y + b.sy / 2).toBe(teigi.takasa)
			expect(a.color).toEqual(so[teigi.so].color)
			local t = saikou[teigi.muki]
			if not t then
				t = { 0, 0, 0 }
				saikou[teigi.muki] = t
			end
			t[teigi.so] = math.max(t[teigi.so], teigi.takasa)
		end
		-- 向きごとの、層のいちばん高い頂（近い・中・遠い）
		expect(saikou).toEqual({
			N = { 195, 285, 360 },
			S = { 190, 300, 400 },
			W = { 140, 230, 0 },
			E = { 135, 220, 0 },
		})
		for _, teigi in Iga3Enkei.YAMA do
			if teigi.so == 3 then
				expect(teigi.takasa >= 290).toBe(true)
			end
			-- 遠い層ほど奥
			expect(teigi.oku >= (if teigi.so == 1 then 100 elseif teigi.so == 2 then 300 else 500)).toBe(true)
		end
	end
)
