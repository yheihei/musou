--!strict
-- 伊賀1の景色の道具（iga1_keshiki.luau）の、位置だけで決まる確かめ。目印の位置は仮版の道具（iga1_kari.luau）が置く位置。
-- 地形と置く物が道の障壁の通れる範囲と大火計地域をふさがず、拠点の範囲の板の高さを読み違えさせず、部品の数が上限に収まること。
-- Studio の見た目の確かめの代わりにはしない
local Chikei = require("../../src/shared/Chikei")
local MichiShoheki = require("../../src/shared/MichiShoheki")
local Iga1Kari = require("./iga1_kari")
local Iga1Keshiki = require("./iga1_keshiki")
local LobbyTeien = require("./lobby_teien")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- プレースの出撃地点（iga1_michi.spec.luau と同じ）
local SHUTSUGEKI = { { x = -18, z = 440 }, { x = -6, z = 440 }, { x = 6, z = 440 }, { x = 18, z = 440 } }
local YUKA = { halfX = 550, minZ = -920, maxZ = 700 }
-- 景色の部品の数の上限（スマホの重さを見て決めた仮の値）
local BUHIN_MAX = 5200

local function nyuryoku(): any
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

local daikakei = {}
for _, item in Iga1Kari.HAICHI.daikakei do
	table.insert(daikakei, Iga1Keshiki.rectOf(item.x, item.z, item.yaw, item.sizeX, item.sizeZ))
end
local igaOf = {}
for _, item in Iga1Kari.HAICHI.kyoten do
	igaOf[item.id] = item.gun == "Mikatagun"
end
local ctx = Iga1Keshiki.ctxOf(nyuryoku(), daikakei, YUKA, igaOf)
local list = Iga1Keshiki.haichiOf(ctx)

-- 通れる範囲の中に置いてよい物（壁ぎわ・拠点の中の小物）
local NAKA = {
	Jinmaku = true,
	Kagaribi = true,
	Hyoro = true,
	NoboriMon = true,
	Taiko = true,
	Nobori = true,
	Toro = true,
	Ya = true,
	Torii = true,
}

local function inYuka(x: number, z: number): boolean
	return math.abs(x) <= YUKA.halfX and z >= YUKA.minZ and z <= YUKA.maxZ
end

test(
	"地形は通れる範囲と大火計地域の縁から 14 の内に描かず、その外も近くは壁より低い",
	function()
		local naka, chikaku = 0, 0
		for x = -540, 540, 6 do
			for z = -910, 690, 6 do
				local d = Iga1Keshiki.kyori(ctx, x, z)
				local h, mizu = Iga1Keshiki.takasa(ctx, x, z)
				if d < 14 then
					naka += 1
					expect(h).toBe(0)
					expect(mizu).toBe(nil)
				elseif d < 24 then
					chikaku += 1
					expect(h <= 1 + (d - 14) * 1.15 + 1e-9).toBe(true)
					expect(h < 13).toBe(true)
				end
			end
		end
		expect(naka > 1000).toBe(true)
		expect(chikaku > 500).toBe(true)
		-- 出撃地点・拠点の中心・経由点の上には地形が無い
		for _, chiten in SHUTSUGEKI do
			expect((Iga1Keshiki.takasa(ctx, chiten.x, chiten.z))).toBe(0)
		end
		for _, kyoten in Iga1Kari.HAICHI.kyoten do
			expect((Iga1Keshiki.takasa(ctx, kyoten.x, kyoten.z))).toBe(0)
		end
		for _, item in Iga1Kari.HAICHI.tsunagari do
			for _, point in item.keiyuten do
				expect((Iga1Keshiki.takasa(ctx, point.x, point.z))).toBe(0)
			end
		end
	end
)

test("床の外は地面か川で、虚空を見せない。北には峠の山、東には川が流れる", function()
	for x = -1000, 1000, 40 do
		for z = -1450, 1190, 40 do
			if not inYuka(x, z) then
				local h, mizu = Iga1Keshiki.takasa(ctx, x, z)
				expect(h >= 1.5 or mizu ~= nil).toBe(true)
			end
		end
	end
	local yama = Iga1Keshiki.takasa(ctx, -300, -1300)
	expect(yama > 120).toBe(true)
	local _, kawa = Iga1Keshiki.takasa(ctx, Iga1Keshiki.kawaX(0), 0)
	expect(kawa ~= nil).toBe(true)
end)

test("置く物の一覧は毎回同じで、種類ごとに置かれる", function()
	local again = Iga1Keshiki.haichiOf(ctx)
	expect(#again).toBe(#list)
	for index = 1, #list, 97 do
		expect(again[index].kind).toBe(list[index].kind)
		expect(again[index].x).toBe(list[index].x)
		expect(again[index].z).toBe(list[index].z)
	end
	local kinds: { [string]: number } = {}
	for _, m in list do
		kinds[m.kind] = (kinds[m.kind] or 0) + 1
	end
	for _, kind in
		{
			"Sugi",
			"Matsu",
			"Momiji",
			"Take",
			"Jinmaku",
			"Kagaribi",
			"Yagura",
			"Nobori",
			"Toro",
			"Ya",
			"Torii",
			"Hokora",
			"Minka",
			"Gojunoto",
			"YaguraYake",
			"MinkaYake",
			"JinmakuTatsu",
			"Taimatsu",
			"Takibi",
			"Kemuri",
			"Kiri",
		}
	do
		expect((kinds[kind] or 0) > 0).toBe(true)
	end
	-- 鳥居は出撃地点と門前の間の道の上
	local torii = 0
	for _, m in list do
		if m.kind == "Torii" and m.z > 300 and m.z < 440 then
			torii += 1
			expect(MichiShoheki.contains(ctx.hani, m.x, m.z, 0)).toBe(true)
		end
	end
	expect(torii).toBe(1)
end)

test("外に置く物は通れる範囲から離れ、中に置く物は壁ぎわか拠点の中", function()
	for _, m in list do
		local d = Iga1Keshiki.kyori(ctx, m.x, m.z)
		local jin = m.z < -840
		if m.kind == "Sugi" or m.kind == "Matsu" or m.kind == "Momiji" or m.kind == "Take" then
			expect(d >= 24).toBe(true)
		elseif not NAKA[m.kind] or jin or d > 0 then
			-- 外に置く物（中に置く種類でも、祠の灯籠・里の鳥居・北の陣の物は外）
			expect(d >= 8).toBe(true)
		elseif m.kind == "Nobori" or m.kind == "Toro" then
			expect(MichiShoheki.contains(ctx.hani, m.x, m.z, 1)).toBe(true)
			expect(MichiShoheki.contains(ctx.hani, m.x, m.z, 4.5)).toBe(false)
		elseif m.kind == "Ya" then
			expect(MichiShoheki.contains(ctx.hani, m.x, m.z, 2.5)).toBe(true)
		elseif m.kind ~= "Jinmaku" then
			expect(MichiShoheki.contains(ctx.hani, m.x, m.z, 0)).toBe(true)
		end
	end
end)

test("陣幕は道の岩壁の端の面の後ろへ回らない（門の脇でちらつかない）", function()
	for _, m in list do
		if m.kind ~= "Jinmaku" then
			continue
		end
		-- 陣幕の両端（布の長さは len から両端 0.3 を引いた分）が、岩壁の部品の体の外
		local ux, uz = -math.sin(m.yaw), math.cos(m.yaw)
		for _, sign in { -1, 1 } do
			local half = ((m.len :: number) - 0.6) / 2
			local ex, ez = m.x + sign * ux * half, m.z + sign * uz * half
			for _, q in ctx.kabe do
				if q.kind == "Iwakabe" then
					local dx, dz = ex - q.x, ez - q.z
					local u = math.abs(dx * q.ux + dz * q.uz) - q.nagasa / 2
					local v = math.abs(-dx * q.uz + dz * q.ux) - q.atsusa / 2
					expect(u > 0 or v > -0.5).toBe(true)
				end
			end
		end
	end
end)

test("陣幕は拠点の柵の部品ごとに、柵の内の面に沿う", function()
	local saku = 0
	for _, piece in ctx.kabe do
		if piece.kind == "Saku" and piece.nagasa >= 5 then
			saku += 1
		end
	end
	local jinmaku = 0
	for _, m in list do
		if m.kind == "Jinmaku" then
			jinmaku += 1
			-- 柵の内の面のすぐ内側（通れる範囲の縁から 0.5 の内）
			expect(MichiShoheki.contains(ctx.hani, m.x, m.z, -0.5)).toBe(true)
			expect(MichiShoheki.contains(ctx.hani, m.x, m.z, 0.5)).toBe(false)
			expect(m.kyoten ~= nil).toBe(true)
		end
	end
	-- 門の脇の角ではみ出す短い部品と、岩壁の端で切ると短くなりすぎる部品には掛けない
	expect(jinmaku <= saku).toBe(true)
	expect(jinmaku >= saku * 0.8).toBe(true)
	expect(jinmaku > 40).toBe(true)
end)

-- 組み立て（火と煙と光と紋と笠のメッシュは Studio だけ。ここでは四角の部品で代わりに組む）
local center = roblox.Vector3.new(3000, 0, 0)
local groups = Iga1Keshiki.build(list, { center = center, kasa = nil, effects = false })

test(
	"部品は当たり判定・接触・空間クエリが無く、数が上限に収まる。所属の色の布は拠点 ID を持つ",
	function()
		local parts = 0
		local iro = 0
		local ids: { [string]: boolean } = {}
		for _, item in Iga1Kari.HAICHI.kyoten do
			ids[item.id] = true
		end
		for _, group in groups do
			for _, d in group:GetDescendants() do
				if d:IsA("BasePart") then
					parts += 1
					expect(d.Anchored).toBe(true)
					expect(d.CanCollide).toBe(false)
					expect(d.CanTouch).toBe(false)
					expect(d.CanQuery).toBe(false)
					if d:HasTag("KyotenIro") then
						iro += 1
						expect(ids[d:GetAttribute("Kyoten") :: string]).toBe(true)
					end
				elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
					error(`スクリプトがある: {d:GetFullName()}`)
				end
			end
		end
		expect(parts > 2000).toBe(true)
		expect(parts <= BUHIN_MAX).toBe(true)
		expect(iro > 100).toBe(true)
	end
)

test(
	"拠点の範囲の中に、上面が床から ±0.5 の見える部品が無い（範囲の板の高さを読み違えない）",
	function()
		for _, group in groups do
			for _, d in group:GetDescendants() do
				if not d:IsA("BasePart") or d.Transparency >= 1 then
					continue
				end
				local frame = d.CFrame
				local half = d.Size / 2
				local top = frame.Position.Y
					+ math.abs(frame.RightVector.Y) * half.X
					+ math.abs(frame.UpVector.Y) * half.Y
					+ math.abs(frame.LookVector.Y) * half.Z
				if math.abs(top) > 0.5 then
					continue
				end
				local x, z = frame.Position.X - center.X, frame.Position.Z
				for _, kyoten in Iga1Kari.HAICHI.kyoten do
					local inside = math.abs(x - kyoten.x) < kyoten.size / 2 + 2
						and math.abs(z - kyoten.z) < kyoten.size / 2 + 2
					if inside then
						error(`{d:GetFullName()} の上面 {top} が拠点 {kyoten.id} の中`)
					end
				end
			end
		end
	end
)

test(
	"軍の紋の画像は、クランの紋の共通の表（Kamon.luau）から引いても前と同じ ID。拠点の所属の色の布は紋の面を持たない（拠点を取っても色だけが替わる。#351）",
	function()
		-- 前は道具の中に直に書いていた ID（2026-11-07.1 でプレースに置いた景色と同じ）
		expect(Iga1Keshiki.MON).toEqual({
			Iga = "rbxassetid://140684420660618",
			Fuma = "rbxassetid://94582445217497",
		})
		expect(Iga1Keshiki.VERSION).toBe("2026-11-07.1")
		local mon = 0
		for _, group in groups do
			for _, d in group:GetDescendants() do
				if d:IsA("BasePart") and d:HasTag("KyotenIro") then
					-- KyotenService が張り替えるのは、印つきの部品の子の、名前が Kamon の Decal だけ
					expect(d:FindFirstChild("Kamon")).toBe(nil)
					expect(d.Name ~= "Mon").toBe(true)
				elseif d:IsA("BasePart") and d.Name == "Mon" then
					-- 紋の板（本陣の陣幕と幟・北の陣）は印の無い別の部品で、色も紋も替えない
					mon += 1
					expect(d:HasTag("KyotenIro")).toBe(false)
					expect(d.Transparency).toBe(1)
				end
			end
		end
		expect(mon > 0).toBe(true)
	end
)

----------------------------------------------------------------------------------------------------------------------
-- 地形と林の描き方を共通の部品（src/shared/Chikei.luau・Hayashi.luau）へ載せ替えた前後で、伊賀1 の地形・林が同じ（#370）。
-- プレースの伊賀1 の地形には控えが無く、描き直さない前提なので、載せ替える前の道具（main 7fdb77d4）の写し
-- （iga1_keshiki_mae.luau）と今の道具を、同じ目印から同じ実行の中で組み、値を完全一致で比べる（浮動小数の最後の桁は OS で
-- 変わることがあるので、値の表は持たない）

local Mae = require("./iga1_keshiki_mae")

local maeDaikakei = {}
for _, item in Iga1Kari.HAICHI.daikakei do
	table.insert(maeDaikakei, Mae.rectOf(item.x, item.z, item.yaw, item.sizeX, item.sizeZ))
end
local maeCtx = Mae.ctxOf(nyuryoku(), maeDaikakei, YUKA, igaOf)
local chikeiDef = Iga1Keshiki.chikeiDefOf(ctx)

-- 点 (x, z) の高さ・水面・材質（材質の傾きは、地形を描くときと同じ 4 離れた高さの差）。今は共通の部品へ渡す関数から、
-- 前は写しの関数から読む
local function imaOf(x: number, z: number): (number, number?, string)
	local t, mizu = chikeiDef.takasa(x, z)
	local ax = chikeiDef.takasa(x + 4, z) - chikeiDef.takasa(x - 4, z)
	local az = chikeiDef.takasa(x, z + 4) - chikeiDef.takasa(x, z - 4)
	local k = math.sqrt(ax * ax + az * az) / 8
	return t, mizu, chikeiDef.zairyo(x, z, t, k, mizu)
end
local function maeOf(x: number, z: number): (number, number?, string)
	local t, mizu = Mae.takasa(maeCtx, x, z)
	local ax = Mae.takasa(maeCtx, x + 4, z) - Mae.takasa(maeCtx, x - 4, z)
	local az = Mae.takasa(maeCtx, x, z + 4) - Mae.takasa(maeCtx, x, z - 4)
	local k = math.sqrt(ax * ax + az * az) / 8
	return t, mizu, Mae.zairyo(x, z, t, k, Mae.kyori(maeCtx, x, z), mizu)
end

test(
	"高さ・水面・材質の関数（共通の部品へ渡す形）は、載せ替える前の写しと同じ（16 ごとの格子 21801 点と乱数の 4000 点）",
	function()
		local kazu, chigai = 0, 0
		local function kuraberu(x: number, z: number)
			kazu += 1
			local t1, m1, z1 = imaOf(x, z)
			local t0, m0, z0 = maeOf(x, z)
			if t1 ~= t0 or m1 ~= m0 or z1 ~= z0 then
				chigai += 1
				if chigai <= 3 then
					print(`違う ({x}, {z}): 今 {t1} {m1} {z1} / 前 {t0} {m0} {z0}`)
				end
			end
		end
		for x = -1024, 1024, 16 do
			for z = -1472, 1216, 16 do
				kuraberu(x + 0.37, z + 0.61)
			end
		end
		local seed = 12345
		for _ = 1, 4000 do
			seed = (seed * 1103515245 + 12345) % 2147483648
			local x = -1024 + seed / 2147483648 * 2048
			seed = (seed * 1103515245 + 12345) % 2147483648
			local z = -1472 + seed / 2147483648 * 2688
			kuraberu(x, z)
		end
		expect(kazu).toBe(25801)
		expect(chigai).toBe(0)
	end
)

-- WriteVoxels と FillRegion に渡した物を取っておく Terrain の偽物
local function utsushiTerrain(): any
	local t: any = {}
	function t:WriteVoxels(region: any, resolution: number, mats: any, occs: any)
		self.region, self.resolution, self.mats, self.occs = region, resolution, mats, occs
	end
	return t
end

test(
	"地形の塊（共通の Chikei.kaku が WriteVoxels へ渡す範囲・材質・埋まり方）は、載せ替える前の写しの writeChunk と同じ（1344 塊のすべてのマス）",
	function()
		local api = {
			Vector3 = roblox.Vector3,
			Region3 = roblox.Region3,
			Color3 = roblox.Color3,
			Enum = roblox.Enum,
		}
		local list0 = Mae.chunkList()
		expect(list0).toEqual(Chikei.chunkListOf(Iga1Keshiki.CHIKEI))
		expect(#list0).toBe(1344)
		local kaita, masu, chigai = 0, 0, 0
		for _, chunk in list0 do
			local a, b = utsushiTerrain(), utsushiTerrain()
			local retsu0 = Mae.writeChunk(maeCtx, a, center, chunk[1], chunk[2])
			local retsu1 = Chikei.kaku(api, b, chikeiDef, chunk[1], chunk[2])
			expect(retsu1).toBe(retsu0)
			expect(b.mats == nil).toBe(a.mats == nil)
			if not a.mats then
				continue
			end
			kaita += 1
			expect(b.resolution).toBe(a.resolution)
			expect(b.region.CFrame.Position).toBe(a.region.CFrame.Position)
			expect(b.region.Size).toBe(a.region.Size)
			expect(#b.mats).toBe(#a.mats)
			for i, plane in a.mats do
				expect(#b.mats[i]).toBe(#plane)
				for k, row in plane do
					expect(#b.mats[i][k]).toBe(#row)
					for j, material in row do
						masu += 1
						if b.mats[i][k][j] ~= material or b.occs[i][k][j] ~= a.occs[i][k][j] then
							chigai += 1
						end
					end
				end
			end
		end
		expect(kaita > 1300).toBe(true)
		expect(masu > 1000000).toBe(true)
		expect(chigai).toBe(0)
	end
)

test(
	"置く物の一覧（林を含む）と、組み立てた部品（林とほかの物）は、載せ替える前の写しと同じ",
	function()
		local maeList = Mae.haichiOf(maeCtx)
		expect(#list).toBe(#maeList)
		local ki = 0
		for index, m in list do
			local m0 = maeList[index]
			if m.kind == "Sugi" or m.kind == "Matsu" or m.kind == "Momiji" or m.kind == "Take" then
				ki += 1
			end
			for _, key in { "kind", "x", "z", "y", "yaw", "s", "seed", "kyoten", "iga", "honjin", "len" } do
				if (m :: any)[key] ~= (m0 :: any)[key] then
					error(`置く物 {index} の {key} が {(m :: any)[key]}（前は {(m0 :: any)[key]}）`)
				end
			end
		end
		expect(ki > 400).toBe(true)
		local maeGroups = Mae.build(maeList, { center = center, kasa = nil, effects = false })
		expect(#groups).toBe(#maeGroups)
		local buhin = 0
		for g, group in groups do
			local group0 = maeGroups[g]
			expect(group.Name).toBe(group0.Name)
			local d1, d0 = group:GetDescendants(), group0:GetDescendants()
			expect(#d1).toBe(#d0)
			for index, d in d1 do
				local e = d0[index]
				local name = `{group.Name}/{(d.Parent :: any).Name}/{d.Name}`
				expect(d.ClassName).toBe(e.ClassName)
				expect(d.Name).toBe(e.Name)
				expect((d.Parent :: any).Name).toBe((e.Parent :: any).Name)
				if d:IsA("BasePart") then
					buhin += 1
					local same = d.Size == e.Size
						and d.CFrame == e.CFrame
						and d.Color == e.Color
						and d.Material == e.Material
						and d.Transparency == e.Transparency
						and d.Anchored == e.Anchored
						and d.CanCollide == e.CanCollide
						and d.CanTouch == e.CanTouch
						and d.CanQuery == e.CanQuery
						and d.CastShadow == e.CastShadow
						and (not d:IsA("Part") or (d :: any).Shape == (e :: any).Shape)
					if not same then
						error(`{name} が前と違う`)
					end
				elseif d:IsA("Model") then
					expect((d :: any).ModelStreamingMode).toBe((e :: any).ModelStreamingMode)
				end
			end
		end
		expect(buhin > 4000).toBe(true)
	end
)

test(
	"プレースの伊賀1 の印（Iga1KeshikiChikei。範囲の Attribute なし）は、共通の部品の表で伊賀1 の範囲として読める。ロビーの道具の伊賀1 の地形とも同じ",
	function()
		local hako = Chikei.haniOf(chikeiDef)
		expect(hako).toEqual({ name = "Iga1KeshikiChikei", x0 = 1976, x1 = 4024, z0 = -1472, z1 = 1216 })
		local list2, fumei = Chikei.haniListOf({ Iga1KeshikiChikei = "2026-11-07.1" })
		expect(fumei).toEqual({})
		expect(list2).toEqual({ hako })
		expect(LobbyTeien.IGA1_CHIKEI).toEqual({ x0 = hako.x0, x1 = hako.x1, z0 = hako.z0, z1 = hako.z1 })
		-- 描くときに書く範囲の Attribute があれば、そちらを読む
		local list3 = Chikei.haniListOf({ Iga1KeshikiChikei = "x", Iga1KeshikiChikeiHani = Chikei.haniMojiOf(hako) })
		expect(list3).toEqual({ hako })
		-- 消す高さは、描く高さより上
		expect(Chikei.kazoeru(chikeiDef).ue < Chikei.UE).toBe(true)
	end
)
