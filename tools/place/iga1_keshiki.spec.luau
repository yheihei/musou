--!strict
-- 伊賀1の景色の道具（iga1_keshiki.luau）の、位置だけで決まる確かめ。目印の位置は仮版の道具（iga1_kari.luau）が置く位置。
-- 地形と置く物が道の障壁の通れる範囲と大火計地域をふさがず、拠点の範囲の板の高さを読み違えさせず、部品の数が上限に収まること。
-- Studio の見た目の確かめの代わりにはしない
local MichiShoheki = require("../../src/shared/MichiShoheki")
local Iga1Kari = require("./iga1_kari")
local Iga1Keshiki = require("./iga1_keshiki")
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
