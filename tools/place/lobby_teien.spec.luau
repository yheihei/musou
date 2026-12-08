--!strict
-- ロビーを屋敷の庭園にする道具（lobby_teien.luau）の検査（#337）。部品の数・明かり・読む場所と通り道・区画との間・控えの扱いと、
-- 出陣の庭を出る位置の正面に置く並び（#422。庭・入口・高札との重なりと見通し）を確かめる。
-- Studio での見え方（出る位置からの画、低画質での欠け、歩いた手触り）の確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local Haichi = require("../../src/shared/Haichi")
local Mejirushi = require("../../src/shared/Mejirushi")
local LobbyKosatsu2 = require("./lobby_kosatsu2")
local LobbyKosatsuOku = require("./lobby_kosatsu_oku")
local LobbyTeien = require("./lobby_teien")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Enum

local function part(name: string, cframe: any, size: any, parent: any): any
	local created = Instance.new("Part")
	created.Name = name
	created.Size = size
	created.CFrame = cframe
	created.Anchored = true
	created.Parent = parent
	return created
end

local function kukakuOku(stages: any, name: string, x: number, z: number, sizeX: number, sizeZ: number)
	local kukaku = Instance.new("Folder")
	kukaku.Name = name
	local folder = Instance.new("Folder")
	folder.Name = Mejirushi.FOLDER
	folder.Parent = kukaku
	part(Mejirushi.BOUNDS, CFrame.new(x, 25, z), Vector3.new(sizeX, 100, sizeZ), folder)
	kukaku.Parent = stages
end

-- 今のプレースと同じ形（2026-12-05 21:50 に Edit で読んだ値）。ロビーに床・出る位置・高札、区画は伊賀1・伊賀2・伊賀3・試験用。
-- 高札は lobby_kosatsu_oku.luau で出陣の庭の奥に 3 枚並べた後の場所（#422）。mae が true なら動かす前の場所（2 枚）
local function makePlace(mae: boolean?): any
	local workspace = Instance.new("Folder")
	local serverStorage = Instance.new("Folder")
	local lobby = Instance.new("Folder")
	lobby.Name = Mejirushi.LOBBY
	lobby.Parent = workspace
	local floor = part("Floor", CFrame.new(0, 0, 0), Vector3.new(200, 2, 200), lobby)
	local spawn = part(Mejirushi.LOBBY_SPAWN, CFrame.new(0, 1.5, 0), Vector3.new(12, 1, 12), lobby)
	-- 操作の高札（#277。動かす前は板の中心 (3, 10.5, -16)）と 2 枚目の高札（#335。その右どなり、間 4）
	local motoCFrame, motoSize = CFrame.new(3, 10.5, -16), Vector3.new(32, 16, 0.6)
	local hyo = {
		LobbyKosatsuOku.buhinOf(motoCFrame, 16, 2, 0.6, 0),
		LobbyKosatsu2.haichi(motoCFrame, motoSize, { sukima = 4, muki = 0, takasa = 0 }).buhin,
	}
	local namae = { "Kosatsu", "Kosatsu2" }
	if not mae then
		local ita, h = LobbyKosatsuOku.itaOf(spawn.CFrame.Position, 1, LobbyKosatsuOku.OKU, LobbyKosatsuOku.NIWA, 16)
		for i, f in LobbyKosatsuOku.FUDA_HYO do
			hyo[i] = LobbyKosatsuOku.buhinOf(ita[i], h, #f.e, 0.6, 0)
			namae[i] = f.name
		end
	end
	local fuda = {}
	for i, name in namae do
		local model = Instance.new("Model")
		model.Name = name
		for _, b in hyo[i] do
			part(b.name, b.cframe, b.size, model)
		end
		if not mae then
			model:SetAttribute(LobbyKosatsuOku.HAN, LobbyKosatsuOku.VERSION)
		end
		model.Parent = lobby
		fuda[i] = model
	end
	local kosatsu, kosatsu2, kosatsu3 = fuda[1], fuda[2], fuda[3]
	local stages = Instance.new("Folder")
	stages.Name = Mejirushi.STAGES
	stages.Parent = workspace
	kukakuOku(stages, "Iga1", 3000, -110, 1100, 1620)
	kukakuOku(stages, "Test", -3000, 0, 800, 800)
	for _, id in { "Iga2Shin", "Iga3" } do
		local m = Haichi.get(id).shikenMejirushi
		kukakuOku(stages, id, m.kariKukaku.x, m.kariKukaku.z, m.kukakuSizeX, m.kukakuSizeZ)
	end
	return {
		workspace = workspace,
		serverStorage = serverStorage,
		lobby = lobby,
		stages = stages,
		floor = floor,
		spawn = spawn,
		kosatsu = kosatsu,
		kosatsu2 = kosatsu2,
		kosatsu3 = kosatsu3,
		fuda = fuda,
		clock = 0,
		yasumu = 0,
	}
end

local function makeEnv(place: any, overrides: { [string]: any }?): any
	local env: { [string]: any } = {
		placeId = LobbyTeien.PLACE_ID,
		isRunning = false,
		workspace = place.workspace,
		serverStorage = place.serverStorage,
		now = function(): string
			place.clock += 1
			return `kai{place.clock}`
		end,
		yasumu = function()
			place.yasumu += 1
		end,
	}
	for key, value in overrides or {} do
		env[key] = value
	end
	return env
end

local function aru(text: string, kotoba: string): boolean
	return string.find(text, kotoba, 1, true) ~= nil
end

-- 触れてはいけない物の写し（名前・CFrame・大きさ・子の数）
local function utsushi(place: any): { any }
	local out = {}
	for _, root in { place.spawn, table.unpack(place.fuda) } do
		table.insert(out, { root.Name, root.Parent == place.lobby, #root:GetDescendants() })
		for _, d in { root, table.unpack(root:GetDescendants()) } do
			if d:IsA("BasePart") then
				local p, s = d.CFrame.Position, d.Size
				table.insert(out, { d.Name, p.X, p.Y, p.Z, s.X, s.Y, s.Z })
			end
		end
	end
	return out
end

local function partsOf(root: any): { any }
	local list = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

local GENTEN = Vector3.new(0, 1, 0)

test("目印の名前は Mejirushi.luau と同じ、道具は 60KB 以下", function()
	expect(LobbyTeien.STAGES).toBe(Mejirushi.STAGES)
	expect(LobbyTeien.MEJIRUSHI).toBe(Mejirushi.FOLDER)
	expect(LobbyTeien.BOUNDS).toBe(Mejirushi.BOUNDS)
	local source = testkit.readFile("tools/place/lobby_teien.luau") :: string
	expect(#source <= 60000).toBe(true)
	-- 画像・メッシュの ID、粒、スクリプトを作る行が無い
	for _, kotoba in { "rbxassetid", "ParticleEmitter", '"Fire"', '"Smoke"', '"Script"', "SpecialMesh" } do
		expect(aru(source, kotoba)).toBe(false)
	end
end)

test(
	"組んだ庭は部品 1500 以下・明かり 6 以下で、全部固定、粒もスクリプトも無く、物ごとに Atomic の Model",
	function()
		local kumi = LobbyTeien.kumu(GENTEN)
		local buhin, akari = #kumi.boshu, 0
		local namae: { [string]: boolean } = {}
		for _, model in kumi.teien do
			expect(model.ClassName).toBe("Model")
			expect(model.ModelStreamingMode).toBe(Enum.ModelStreamingMode.Atomic)
			expect(model.Parent).toBe(nil)
			-- 物の名前は重ならない
			expect(namae[model.Name]).toBe(nil)
			namae[model.Name] = true
			expect(#model:GetChildren() > 0).toBe(true)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					buhin += 1
					expect(d.Anchored).toBe(true)
					expect(d.CanTouch).toBe(false)
					expect(d.ClassName).toBe("Part")
				else
					expect(d.ClassName).toBe("PointLight")
					akari += 1
				end
			end
		end
		expect(buhin <= LobbyTeien.BUHIN_MAX).toBe(true)
		expect(buhin > 400).toBe(true)
		expect(akari <= LobbyTeien.AKARI_MAX).toBe(true)
		expect(akari).toBe(6)
		-- 屋敷の庭園の物がそろっている（#337 の表の 1〜9）
		for _, name in
			{
				"Jimen",
				"NureEn",
				"Tobiishi",
				"Omoya",
				"Omotemon",
				"HeiKitaNishi",
				"HeiKitaHigashi",
				"HeiNishi",
				"HeiHigashi",
				"HeiMinami",
				"Karesansui",
				"Ike",
				"Taikobashi",
				"Yukimi1",
				"Shishiodoshi",
				"Jin1",
				"Jin2",
				"Jin3",
				"Jinmaku",
				"Jindaiko",
				"Matsu1",
				"Momiji1",
				"Tooyama",
			}
		do
			expect(namae[name]).toBe(true)
		end
	end
)

test(
	"募集エリアの目印は 3 つ。14 × 14 の当たりなしの薄い板で、出る場所の正面に横一列（真ん中が真正面、約 5 メートル先）",
	function()
		local kumi = LobbyTeien.kumu(GENTEN)
		expect(#kumi.boshu).toBe(3)
		local basho = { Niwa1 = { -22, -20 }, Niwa2 = { 0, -20 }, Niwa3 = { 22, -20 } }
		local cam = LobbyTeien.CAMERA
		for _, p in kumi.boshu do
			local b = basho[p.Name]
			expect(p.CFrame.Position.X).toBeNear(b[1], 1e-4)
			expect(p.CFrame.Position.Z).toBeNear(b[2], 1e-4)
			expect(p.Size.X).toBe(14)
			expect(p.Size.Z).toBe(14)
			expect(p.CanCollide).toBe(false)
			expect(p.CanQuery).toBe(false)
			expect(p.Anchored).toBe(true)
			expect(p.Transparency).toBe(0)
			-- 地面（y 1）のすぐ上
			expect(p.CFrame.Position.Y - p.Size.Y / 2 >= 1).toBe(true)
			expect(p.CFrame.Position.Y + p.Size.Y / 2 < 1.3).toBe(true)
			-- 出る場所の中心から、いちばん近い縁まで歩いて 2 秒ほど（いちばん遅い操作キャラクターの速さ 22）
			local kyori = math.sqrt(b[1] * b[1] + b[2] * b[2]) - 7
			expect(kyori < 22 * 2.1).toBe(true)
			-- 出た直後の画面に入る: カメラ（体の 12.1 後ろ）から、手前の外の角まで 51 度以内（16:9 の画面の端）。
			-- iPad（画面の端 45 度。#368 の計測）では手前の外の角だけ切れ、柱・札（幅 8）・エリアの奥の半分は入る
			local function kaku(x: number, z: number): number
				return math.deg(math.atan2(math.abs(x), cam.ushiro - z))
			end
			expect(kaku(math.abs(b[1]) + 7, b[2] + 7) <= 51).toBe(true)
			expect(kaku(math.abs(b[1]) + 4, b[2]) <= 45).toBe(true)
			expect(kaku(math.abs(b[1]) + 7, b[2]) <= 45).toBe(true)
			-- 出る場所に立った体から柱（エリアの真ん中）まで、柱が薄くならない距離（Boshu 節の ChikaKyori + ChikaHaba）
			local hikari = Config.Boshu.Hikari
			expect(math.sqrt(b[1] * b[1] + b[2] * b[2]) >= hikari.ChikaKyori + hikari.ChikaHaba).toBe(true)
		end
		-- 真ん中のエリアは真正面で、5 メートル（18 スタッド）先はエリアの中。出る場所（12 × 12）の縁からは 7 離れる
		expect(basho.Niwa2[1]).toBe(0)
		expect(-basho.Niwa2[2] - 7 < 18 and 18 < -basho.Niwa2[2] + 7).toBe(true)
		expect(-basho.Niwa2[2] - 7 - 6 >= 7).toBe(true)
		-- となりのエリアとの空きは、出たとみなす余白（DeruYohaku）2 つぶんより広く、通り道の幅（庭の間を歩いて高札の前へ出られる）
		expect(basho.Niwa2[1] - basho.Niwa1[1] - 14 >= Config.Boshu.DeruYohaku * 2 + 2).toBe(true)
		expect(basho.Niwa2[1] - basho.Niwa1[1] - 14 >= LobbyTeien.MICHI_HABA).toBe(true)
		-- 仮のエリア（目印が無い時。Config の Kari）と同じ数・同じ一辺
		expect(#kumi.boshu).toBe(Config.Boshu.Kari.Kazu)
		expect(LobbyTeien.BOSHU_HEN).toBe(Config.Boshu.Kari.Hen)
	end
)

test(
	"出陣の庭の入口は出る場所の側。縁の切れ目・敷石・金の矢印・石柱と幟 2 本があり、どれも当たりなし",
	function()
		local kumi = LobbyTeien.kumu(GENTEN)
		local jin = 0
		for _, model in kumi.teien do
			local index = tonumber(string.match(model.Name, "^Jin(%d)$"))
			if index then
				jin += 1
				local a = LobbyTeien.BOSHU_AREA[index]
				local mae = a.z + 7
				local kazu: { [string]: number } = {}
				for _, p in model:GetChildren() do
					kazu[p.Name] = (kazu[p.Name] or 0) + 1
					expect(p.CanCollide).toBe(false)
					local q = p.CFrame.Position
					local hx, hy, hz = LobbyTeien.hanOf(p)
					if p.Name == "Fuchi" then
						-- 手前の縁は、真ん中の IRIGUCHI を空ける
						if q.Z > mae then
							expect(math.abs(q.X - a.x) - hx >= LobbyTeien.IRIGUCHI / 2 - 1e-4).toBe(true)
						end
					elseif p.Name == "Shikiishi" then
						-- 敷石は入口の幅で、エリアの手前の縁から石畳の先（濡れ縁の先）まで
						expect(q.X).toBeNear(a.x, 1e-4)
						expect(hx * 2).toBeNear(LobbyTeien.IRIGUCHI, 1e-4)
						expect(q.Z - hz).toBeNear(mae, 1e-4)
						expect(q.Z + hz).toBeNear(LobbyTeien.ISHIDATAMI, 1e-4)
					elseif p.Name == "Yajirushi" then
						-- 矢印は敷石の上で光る（Neon）。入口の幅の内
						expect(p.Material).toBe(Enum.Material.Neon)
						expect(math.abs(q.X - a.x) + hx <= LobbyTeien.IRIGUCHI / 2).toBe(true)
						expect(q.Z - hz > mae and q.Z + hz < LobbyTeien.ISHIDATAMI).toBe(true)
						expect(q.Y - hy > 1.1 and q.Y + hy < 1.3).toBe(true)
					elseif p.Name == "Nuno" then
						-- 幟の布は入口の外どなりで、面は出る場所（+Z）へ向く（薄い向きが z）。上の端は NOBORI まで
						expect(math.abs(q.X - a.x) - hx >= LobbyTeien.IRIGUCHI / 2).toBe(true)
						expect(math.abs(q.X - a.x) + hx <= 7).toBe(true)
						expect(hz < 0.1 and hx > 1).toBe(true)
						expect(q.Z > mae).toBe(true)
					end
					expect(q.Y + hy <= 1 + LobbyTeien.NOBORI + 1e-4).toBe(true)
				end
				expect(kazu.Fuchi).toBe(5)
				expect(kazu.Shikiishi).toBe(1)
				expect(kazu.Yajirushi).toBe(4)
				expect(kazu.Ishibashira).toBe(2)
				expect(kazu.Nuno).toBe(2)
				expect(kazu.Sao).toBe(2)
			elseif model.Name == "Jinmaku" then
				-- 陣幕は左右と奥の角だけ。手前（入口の側）と、奥の真ん中（高札の側）は空ける
				for _, p in model:GetChildren() do
					local q = p.CFrame.Position
					local hx, hy, hz = LobbyTeien.hanOf(p)
					expect(p.CanCollide).toBe(false)
					expect(q.Y + hy <= 1 + LobbyTeien.MAKU + 0.4 + 1e-4).toBe(true)
					expect(math.abs(q.X) + hx > 22).toBe(true)
					expect(q.Z + hz <= -20 + 7 + 0.6 + 0.2).toBe(true)
					-- エリア（余白 1 まで）には掛からない
					expect(math.abs(q.X) - hx > 22 + 8 or q.Z + hz < -20 - 8).toBe(true)
				end
			end
		end
		expect(jin).toBe(3)
	end
)

test(
	"読む場所（板の手前 22）・出る場所の周り・募集エリア・そこへの通り道に、当たりのある物が無い",
	function()
		local place = makePlace()
		local kumi = LobbyTeien.kumu(GENTEN)
		local zones, michi = LobbyTeien.zonesOf(place.lobby, place.spawn, kumi.boshu)
		local byName: { [string]: any } = {}
		for _, zone in zones do
			byName[zone.name] = zone
		end
		-- 板の前の面（板の面 OKU.z の 0.3 手前）から 22、左右は柱の外まで（庭の奥の縁から板までの広場と、出陣の庭が入る）
		local oki = LobbyKosatsuOku.okiOf(LobbyKosatsuOku.OKU, LobbyKosatsuOku.NIWA, 16)
		local mae = LobbyKosatsuOku.OKU.z + 0.3
		for i, f in LobbyKosatsuOku.FUDA_HYO do
			local yomu = byName[`yomu:{f.name}`]
			expect(yomu.z0).toBeNear(mae, 1e-3)
			expect(yomu.z1).toBeNear(mae + 22, 1e-3)
			expect(yomu.x0).toBeNear(oki[i].x0 - 1.5, 1e-3)
			expect(yomu.x1).toBeNear(oki[i].x1 + 1.5, 1e-3)
		end
		expect(byName.spawn.x0).toBe(-12)
		expect(byName.spawn.z0).toBe(-12)
		expect(byName["boshu:Niwa2"].z1).toBe(-12)
		expect(#zones).toBe(7)
		expect(#michi).toBe(6)
		local parts = {}
		for _, model in kumi.teien do
			for _, p in partsOf(model) do
				table.insert(parts, p)
			end
		end
		expect(LobbyTeien.fusagu(parts, 1, zones, michi)).toEqual({})
		-- 検査が効いていること: 通り道に柱を 1 本立てると掛かる
		local jama = Instance.new("Model")
		jama.Name = "Jama"
		part("Hashira", CFrame.new(13, 3, -11.1), Vector3.new(1, 4, 1), jama)
		expect(LobbyTeien.fusagu(partsOf(jama), 1, zones, michi)).toEqual({
			"michi:Kosatsu3: Jama.Hashira",
			"michi:Niwa3: Jama.Hashira",
		})
		jama.Hashira.CFrame = CFrame.new(60, 3, -30)
		expect(LobbyTeien.fusagu(partsOf(jama), 1, zones, michi)).toEqual({
			"yomu:Kosatsu3: Jama.Hashira",
			"michi:Kosatsu3: Jama.Hashira",
		})
		-- 当たりなし・床の高さの物は掛からない
		jama.Hashira.CanCollide = false
		expect(LobbyTeien.fusagu(partsOf(jama), 1, zones, michi)).toEqual({})
		-- 読む場所の中にあるのは、当たりなしの物（砂利・石畳・出陣の庭・飛び石）だけ
		for _, name in { "yomu:Kosatsu", "yomu:Kosatsu2", "yomu:Kosatsu3" } do
			local yomu = byName[name]
			for _, p in parts do
				local q = p.CFrame.Position
				if p.Parent.Name ~= "Jimen" and q.X > yomu.x0 and q.X < yomu.x1 and q.Z > yomu.z0 and q.Z < yomu.z1 then
					expect(p.CanCollide).toBe(false)
				end
			end
		end
	end
)

-- 検査（kensa）と同じ分け方: 出陣の庭（Jin で始まる Model の部品と目印）・庭園のほかの物（地面と砂利のほか）・高札
local function wakeru(place: any, kumi: any): ({ any }, { any }, { any }, { any })
	local niwa, hoka, fuda, zenbu = table.clone(kumi.boshu), {}, {}, {}
	for _, model in kumi.teien do
		for _, p in partsOf(model) do
			table.insert(zenbu, p)
			if string.sub(model.Name, 1, 3) == "Jin" then
				table.insert(niwa, p)
			elseif model.Name ~= "Jimen" and model.Name ~= "Jari" then
				table.insert(hoka, p)
			end
		end
	end
	for _, model in place.fuda do
		for _, p in partsOf(model) do
			table.insert(fuda, p)
		end
	end
	return niwa, hoka, fuda, zenbu
end

test(
	"出陣の庭・石畳・高札は、庭園のほかの物（池・橋・木・屋敷・枯山水・灯籠）と重ならない。重ねた薄い板は同じ高さにしない",
	function()
		local place = makePlace()
		local kumi = LobbyTeien.kumu(GENTEN)
		local niwa, hoka, fuda, zenbu = wakeru(place, kumi)
		expect(#niwa > 60).toBe(true)
		expect(#fuda).toBe(18)
		expect(LobbyTeien.kasanari(niwa, hoka)).toEqual({})
		expect(LobbyTeien.kasanari(fuda, hoka)).toEqual({})
		expect(LobbyTeien.kasanari(fuda, niwa)).toEqual({})
		-- 出陣の庭の土と石畳（砂利の Model の中）も、ほかの物と重ならない
		local ishi = {}
		for _, p in zenbu do
			if p.Parent.Name == "Jari" and p.Name ~= "Mae" then
				table.insert(ishi, p)
			end
		end
		expect(#ishi).toBe(2)
		expect(LobbyTeien.kasanari(ishi, hoka)).toEqual({})
		expect(LobbyTeien.kasanari(ishi, fuda)).toEqual({})
		-- 検査が効いていること: 木をエリアに立てる、薄い板を目印と同じ高さに敷く、高札の前へ枝を出す
		local jama = Instance.new("Model")
		jama.Name = "Jama"
		local miki = part("Miki", CFrame.new(22, 6, -20), Vector3.new(1.3, 10, 1.3), jama)
		expect(LobbyTeien.kasanari(niwa, { miki })).toEqual({ "Boshu.Niwa3 x Jama.Miki" })
		local ita = part("Ita", CFrame.new(-15, 1.3, -20), Vector3.new(6, 0.1, 6), jama)
		expect(LobbyTeien.kasanari(niwa, { ita })).toEqual({ "Boshu.Niwa1 x Jama.Ita", "Jin1.Fuchi x Jama.Ita" })
		local eda = part("Eda", CFrame.new(40, 20, -39), Vector3.new(8, 8, 8), jama)
		expect(LobbyTeien.kasanari(fuda, { eda })).toEqual({ "Kosatsu3.Ita x Jama.Eda" })
		eda.CFrame = CFrame.new(40, 33, -39)
		expect(LobbyTeien.kasanari(fuda, { eda })).toEqual({})
		-- 重ねた薄い板（砂利・土・石畳・敷石・矢印・目印・縁）は、重なる所で上の面の高さが 0.01 以上ちがう（ちらつかない）
		local usui = {}
		for _, p in zenbu do
			local oya = p.Parent.Name
			if (oya == "Jari" or string.sub(oya, 1, 3) == "Jin" or oya == "NureEn") and p.Size.Y < 0.3 then
				table.insert(usui, p)
			end
		end
		for _, p in kumi.boshu do
			table.insert(usui, p)
		end
		expect(#usui > 40).toBe(true)
		for i, a in usui do
			local p = a.CFrame.Position
			local ax, ay, az = LobbyTeien.hanOf(a)
			for j = i + 1, #usui do
				local b = usui[j]
				local q = b.CFrame.Position
				local bx, by, bz = LobbyTeien.hanOf(b)
				local kasanaru = math.abs(p.X - q.X) < ax + bx - 0.01 and math.abs(p.Z - q.Z) < az + bz - 0.01
				-- 濡れ縁の中どうし・矢印の山形の先どうしは前からの作り（同じ物の中で重ねている）
				local onaji = a.Parent ~= nil
					and a.Parent == b.Parent
					and (a.Parent.Name == "NureEn" or a.Name == "Yajirushi")
				if kasanaru and not onaji then
					expect(math.abs((p.Y + ay) - (q.Y + by)) >= 0.01).toBe(true)
				end
			end
		end
	end
)

test(
	"高札の板は、出た直後のカメラと庭ごとの手前から、庭の物（幟・陣幕・太鼓・木）に遮られずに見える",
	function()
		local place = makePlace()
		local kumi = LobbyTeien.kumu(GENTEN)
		local _, _, _, zenbu = wakeru(place, kumi)
		local miru = LobbyTeien.miruOf(place.spawn, kumi.boshu)
		expect(#miru).toBe(4)
		-- 出た直後のカメラは体の 12.1 後ろ・地面から 8.7。庭の手前は、手前の縁（z -13）の 1 手前に立った時
		expect(miru[1][1]).toBe("spawn")
		expect((miru[1][2] - Vector3.new(0, 9.7, 12.1)).Magnitude < 1e-4).toBe(true)
		expect(miru[3][1]).toBe("Niwa2")
		expect((miru[3][2] - Vector3.new(0, 9.7, -12 + 12.1)).Magnitude < 1e-4).toBe(true)
		for _, m in miru do
			for _, model in place.fuda do
				expect(LobbyTeien.saegiru(zenbu, 1, m[2], model.Ita)).toBe(nil)
			end
		end
		-- 検査が効いていること: 入口に高い幟を立てると、出た直後の板が隠れる。床の高さの物・板より奥の物は遮らない
		local jama = Instance.new("Model")
		jama.Name = "Jama"
		local nobori = part("Nobori", CFrame.new(-12, 8.5, -12.7), Vector3.new(2, 15, 0.2), jama)
		expect(LobbyTeien.saegiru({ nobori }, 1, miru[1][2], place.kosatsu.Ita)).toBe("Jama.Nobori")
		expect(LobbyTeien.saegiru({ nobori }, 1, miru[1][2], place.kosatsu2.Ita)).toBe(nil)
		nobori.Size = Vector3.new(2, LobbyTeien.NOBORI, 0.2)
		nobori.CFrame = CFrame.new(-12, 1 + LobbyTeien.NOBORI / 2, -12.7)
		expect(LobbyTeien.saegiru({ nobori }, 1, miru[1][2], place.kosatsu.Ita)).toBe(nil)
		nobori.Size = Vector3.new(40, 30, 1)
		nobori.CFrame = CFrame.new(-25, 15, -48)
		expect(LobbyTeien.saegiru({ nobori }, 1, miru[1][2], place.kosatsu.Ita)).toBe(nil)
		-- 奥の角の陣幕の上の端をカメラの高さまで上げると、出た直後の板の下の端が隠れる。今の高さ（MAKU）なら隠れない
		local maku = part("Maku", CFrame.new(-27, 5.5, -29.4), Vector3.new(8.4, 9, 0.2), jama)
		expect(LobbyTeien.saegiru({ maku }, 1, miru[1][2], place.kosatsu.Ita)).toBe("Jama.Maku")
		maku.Size = Vector3.new(8.4, LobbyTeien.MAKU, 0.2)
		maku.CFrame = CFrame.new(-27, 1 + LobbyTeien.MAKU / 2, -29.4)
		expect(LobbyTeien.saegiru({ maku }, 1, miru[1][2], place.kosatsu.Ita)).toBe(nil)
	end
)

test(
	"池は 2 枚目の読む場所の外（右の端より右）で、水は 1 枚の板。太鼓橋の両端は地面の高さ",
	function()
		local place = makePlace()
		local kumi = LobbyTeien.kumu(GENTEN)
		local zones = LobbyTeien.zonesOf(place.lobby, place.spawn, kumi.boshu)
		local migi = -math.huge
		for _, zone in zones do
			if string.sub(zone.name, 1, 5) == "yomu:" then
				migi = math.max(migi, zone.x1)
			end
		end
		local mizu, itaTakai, itaHikui = 0, -math.huge, math.huge
		for _, model in kumi.teien do
			for _, p in partsOf(model) do
				local q = p.CFrame.Position
				local hx, hy = LobbyTeien.hanOf(p)
				if model.Name == "Ike" or model.Name == "Taikobashi" then
					expect(q.X - hx > migi + 8).toBe(true)
				end
				if p.Name == "Mizu" and model.Name == "Ike" then
					mizu += 1
					expect(p.Transparency > 0).toBe(true)
					expect(p.CanCollide).toBe(false)
					-- 水の面は地面より下、底（地面から IKE_FUKASA 下）より上
					expect(q.Y + hy < 1).toBe(true)
					expect(q.Y + hy > 1 - LobbyTeien.IKE_FUKASA).toBe(true)
				end
				if model.Name == "Taikobashi" and p.Name == "Ita" then
					expect(p.CanCollide).toBe(true)
					itaTakai, itaHikui = math.max(itaTakai, q.Y + hy), math.min(itaHikui, q.Y - hy)
				end
			end
		end
		expect(mizu).toBe(1)
		-- 弧の頂は地面から 5、たもとは地面（y 1）に届く
		expect(itaTakai).toBeNear(6, 0.2)
		expect(itaHikui < 1).toBe(true)
		expect(LobbyTeien.IKE.x0 > 93).toBe(true)
	end
)

test(
	"当たりのある壁は出る場所の 18 より後ろで、カメラの前に柱も無い。屋根は当たりなしで、表門の棟は 36.5 より高い",
	function()
		local kumi = LobbyTeien.kumu(GENTEN)
		local munaTakasa = 0
		for _, model in kumi.teien do
			for _, p in partsOf(model) do
				local q = p.CFrame.Position
				local _, hy, hz = LobbyTeien.hanOf(p)
				-- 出る場所の後ろ 6〜18、左右 18 の内で、頭より上まである当たり（カメラの後ろに来る壁）は無い
				if p.CanCollide and math.abs(q.X) < 18 and q.Z + hz > 6 and q.Z - hz < 18 then
					expect(q.Y + hy <= 1 + 1.5 + 1e-3).toBe(true)
				end
				if string.sub(p.Name, 1, 4) == "Yane" or p.Name == "Hisashi" or string.sub(p.Name, 1, 5) == "Koshi" then
					if p.Name ~= "Koshi" then
						expect(p.CanCollide).toBe(false)
					end
				end
				if model.Name == "Omotemon" and p.Name == "Mune" then
					munaTakasa = q.Y + hy - 1
				end
				-- カメラの前（出る場所の真後ろ、高さ 3〜11）には、当たりの無い柱も置かない（正面の画に写る）
				local hx = LobbyTeien.hanOf(p)
				local mae = math.abs(q.X) - hx < 8 and q.Z + hz > 6 and q.Z - hz < 14
				expect(mae and q.Y + hy > 1 + 3 and q.Y - hy < 1 + 11).toBe(false)
			end
		end
		-- カメラ (0, 9.7, 12) から高札の屋根ごしに表門を見ると、棟が見える高さ
		expect(munaTakasa > 38).toBe(true)
		-- 表門と北の塀は、元の場所（門の中心 z -51、塀 z -52）から同じだけ奥（#422）。門の腰の屋根の先は高札の板より奥
		expect(LobbyTeien.HEI.z0).toBe(-52 - LobbyTeien.MON_OKU)
		local monMae = math.huge
		for _, model in kumi.teien do
			if model.Name == "Omotemon" then
				for _, p in partsOf(model) do
					local _, _, hz = LobbyTeien.hanOf(p)
					monMae = math.min(monMae, -(p.CFrame.Position.Z + hz))
					if p.Name == "Mune" then
						expect(p.CFrame.Position.Z).toBeNear(-51 - LobbyTeien.MON_OKU, 1e-4)
					end
				end
			end
		end
		expect(monMae).toBeNear(39 + LobbyTeien.MON_OKU, 1)
		expect(-LobbyKosatsuOku.OKU.z + 1.5 < monMae).toBe(true)
	end
)

test(
	"ロビーを包む箱は遠くの山の影まで入れても、どの区画とも 1024 以上離れる",
	function()
		local place = makePlace()
		local kumi = LobbyTeien.kumu(GENTEN)
		local k = LobbyTeien.kensa(makeEnv(place), place.lobby, place.spawn, kumi, partsOf(place.kosatsu2))
		expect(k.mondai).toEqual({})
		expect(k.aida >= LobbyTeien.HANARE_MIN).toBe(true)
		expect(k.tonari).toBe("Iga1Chikei")
		-- 区画の道具（iga3_kukaku.luau の tonariOf）と同じ式（部品のいちばん長い辺の半分）で取った箱より狭くない
		local parts = {}
		for _, model in kumi.teien do
			for _, p in partsOf(model) do
				table.insert(parts, p)
			end
		end
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, p in parts do
			local q, han = p.CFrame.Position, math.max(p.Size.X, p.Size.Y, p.Size.Z) / 2
			x0, x1, z0, z1 =
				math.min(x0, q.X - han), math.max(x1, q.X + han), math.min(z0, q.Z - han), math.max(z1, q.Z + han)
		end
		expect(k.hako.x0 <= x0 and k.hako.x1 >= x1 and k.hako.z0 <= z0 and k.hako.z1 >= z1).toBe(true)
		-- 伊賀1 の地形（x 1976 から）・試験用（x -2600 まで）・伊賀2（z -3500 まで）のどれにも 1024 以上
		expect(LobbyTeien.IGA1_CHIKEI.x0 - k.hako.x1 >= 1024).toBe(true)
		expect(k.hako.x0 - -2600 >= 1024).toBe(true)
		expect(k.hako.z0 - -3500 >= 1024).toBe(true)
		-- 近すぎる区画があれば止まる
		kukakuOku(place.stages, "Chikai", 1400, 0, 800, 800)
		local out = LobbyTeien.run(makeEnv(place), "place", false)
		expect(aru(out, "NG: Chikai is")).toBe(true)
		expect(aru(out, "STOP: 1 problem(s). nothing changed")).toBe(true)
		expect(place.lobby:FindFirstChild("Teien")).toBe(nil)
		expect(place.floor.Parent).toBe(place.lobby)
	end
)

test("MODE check は何も変えず、数・箱・区画との間・物ごとの一覧を ASCII で返す", function()
	local place = makePlace()
	local mae = utsushi(place)
	local out = LobbyTeien.run(makeEnv(place), "check", false)
	expect(aru(out, "kensa ok")).toBe(true)
	expect(aru(out, "check: nothing changed")).toBe(true)
	expect(aru(out, "spawn (0.0, 1.5, 0.0) ground y 1.00")).toBe(true)
	expect(aru(out, "lights 6 (max 6)")).toBe(true)
	expect(aru(out, "nearest stage Iga1Chikei")).toBe(true)
	expect(aru(out, "Floor exists (Han nil). place moves it to ServerStorage")).toBe(true)
	expect(aru(out, "\nOmoya (")).toBe(true)
	expect(aru(out, "\nBoshu.Niwa3 (22.0, 1.1, -20.0) 14.0 x 0.2 x 14.0 n=1")).toBe(true)
	expect(aru(out, "\nJin2 (")).toBe(true)
	expect(string.find(out, "[\128-\255]")).toBe(nil)
	expect(#place.lobby:GetChildren()).toBe(5)
	expect(#place.serverStorage:GetChildren()).toBe(0)
	expect(utsushi(place)).toEqual(mae)
	expect(place.yasumu).toBe(0)
	-- Baseplate（既定は上の面 y 0）があっても、外の地面（y 0.2）と池の底（y 0.25）はその上に出る。上にあれば知らせる（止めない）
	expect(aru(out, "no Workspace.Baseplate")).toBe(true)
	local baseplate = part("Baseplate", CFrame.new(0, -8, 0), Vector3.new(2048, 16, 2048), place.workspace)
	local out2 = LobbyTeien.run(makeEnv(place), "check", false)
	expect(aru(out2, "\nBaseplate top y 0.00 (outer ground y 0.20, pond bottom y 0.25), size 2048 x 2048")).toBe(true)
	baseplate.CFrame = CFrame.new(0, -7.5, 0)
	local out3 = LobbyTeien.run(makeEnv(place), "check", false)
	expect(aru(out3, "WARN: Baseplate top y 0.50")).toBe(true)
	expect(aru(out3, "kensa ok")).toBe(true)
end)

test(
	"MODE place は庭と目印を置き、床を控えへ移す。出る場所と高札 3 枚には触れない",
	function()
		local place = makePlace()
		local mae = utsushi(place)
		local out = LobbyTeien.run(makeEnv(place), "place", false)
		expect(aru(out, "moved Floor to ServerStorage.LobbyTeienHokan.kai1")).toBe(true)
		expect(aru(out, "placed Workspace.Lobby.Teien")).toBe(true)
		expect(string.find(out, "[\128-\255]")).toBe(nil)
		local teien = place.lobby:FindFirstChild("Teien")
		expect(teien.ClassName).toBe("Folder")
		expect(teien:GetAttribute("Han")).toBe(LobbyTeien.VERSION)
		expect(teien:GetAttribute("Moto")).toBe(LobbyTeien.MOTO)
		expect(teien:GetAttribute("Jotai")).toBe("sumi")
		local boshu = place.lobby:FindFirstChild("Boshu")
		expect(boshu:GetAttribute("Han")).toBe(LobbyTeien.VERSION)
		-- 目印のフォルダの直下は BasePart 3 つだけ（BoshuService.yomuMejirushi が全部エリアとして読む）
		expect(#boshu:GetChildren()).toBe(3)
		for _, child in boshu:GetChildren() do
			expect(child:IsA("BasePart")).toBe(true)
		end
		-- 庭の直下は Model だけ。合間に休みを挟む
		for _, child in teien:GetChildren() do
			expect(child.ClassName).toBe("Model")
		end
		expect(place.yasumu > 10).toBe(true)
		expect(place.floor.Parent).toBe(place.serverStorage.LobbyTeienHokan.kai1)
		expect(place.lobby:FindFirstChild("Floor")).toBe(nil)
		-- 出る場所の真下に新しい地面（上の面 y 1）がある
		local nishi = teien.Jimen.Nishi
		expect(nishi.CanCollide).toBe(true)
		expect(nishi.CFrame.Position.Y + nishi.Size.Y / 2).toBeNear(1, 1e-4)
		expect(math.abs(nishi.CFrame.Position.X) < nishi.Size.X / 2).toBe(true)
		expect(utsushi(place)).toEqual(mae)
		-- スクリプトも粒も無い
		for _, d in place.lobby:GetDescendants() do
			expect(d:IsA("LuaSourceContainer")).toBe(false)
			expect(d.ClassName == "ParticleEmitter" or d.ClassName == "Fire" or d.ClassName == "Smoke").toBe(false)
		end
	end
)

test(
	"置き直すと前の庭と目印は控えへ移る（消さない）。remove で床が戻り、ロビーは置く前と同じになる",
	function()
		local place = makePlace()
		local mae = utsushi(place)
		LobbyTeien.run(makeEnv(place), "place", false)
		local teien1, boshu1 = place.lobby.Teien, place.lobby.Boshu
		local out2 = LobbyTeien.run(makeEnv(place), "place", false)
		expect(aru(out2, `Teien exists (Han {LobbyTeien.VERSION})`)).toBe(true)
		expect(place.lobby.Teien == teien1).toBe(false)
		expect(teien1.Parent).toBe(place.serverStorage.LobbyTeienHokan.kai2)
		expect(boshu1.Parent).toBe(place.serverStorage.LobbyTeienHokan.kai2)
		expect(place.floor.Parent).toBe(place.serverStorage.LobbyTeienHokan.kai1)
		local teien2 = place.lobby.Teien
		local out3 = LobbyTeien.run(makeEnv(place), "remove", false)
		expect(aru(out3, "restored Floor from ServerStorage.LobbyTeienHokan.kai1")).toBe(true)
		expect(place.floor.Parent).toBe(place.lobby)
		expect(place.floor.CFrame.Position.Y).toBe(0)
		expect(teien2.Parent).toBe(place.serverStorage.LobbyTeienHokan.kai3)
		expect(place.lobby:FindFirstChild("Teien")).toBe(nil)
		expect(place.lobby:FindFirstChild("Boshu")).toBe(nil)
		expect(#place.lobby:GetChildren()).toBe(5)
		expect(utsushi(place)).toEqual(mae)
		-- 庭が無ければ remove は何もしない
		local out4 = LobbyTeien.run(makeEnv(place), "remove", false)
		expect(aru(out4, "no Teien. nothing changed")).toBe(true)
		expect(#place.serverStorage.LobbyTeienHokan:GetChildren()).toBe(3)
	end
)

test("remove は、戻す床が控えに無ければ何も動かさずに止まる", function()
	local place = makePlace()
	LobbyTeien.run(makeEnv(place), "place", false)
	place.floor.Parent = nil
	local out = LobbyTeien.run(makeEnv(place), "remove", false)
	expect(aru(out, "STOP: no Floor in ServerStorage.LobbyTeienHokan. nothing changed")).toBe(true)
	expect(place.lobby:FindFirstChild("Teien") ~= nil).toBe(true)
	expect(place.lobby:FindFirstChild("Boshu") ~= nil).toBe(true)
end)

test(
	"プレースがちがう・テストプレイ中・出る場所か高札が無い・向きがちがうときは、何も変えずに止まる",
	function()
		for _, overrides in { { placeId = 1 }, { isRunning = true } } :: { any } do
			local place = makePlace()
			local out = LobbyTeien.run(makeEnv(place, overrides), "place", false)
			expect(aru(out, "STOP:")).toBe(true)
			expect(place.lobby:FindFirstChild("Teien")).toBe(nil)
			expect(place.floor.Parent).toBe(place.lobby)
		end
		local kowasu: { (place: any) -> () } = {
			function(place)
				place.spawn.Parent = nil
			end,
			function(place)
				place.kosatsu.Parent = nil
			end,
			function(place)
				place.spawn.CFrame = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, math.rad(90), 0)
			end,
			function(place)
				-- 2 枚目の高札が手前（+Z）へ動くと、読む場所（板の手前 22）に灯籠が掛かる
				for _, p in partsOf(place.kosatsu2) do
					p.CFrame = p.CFrame + Vector3.new(0, 0, 12)
				end
			end,
			function(place)
				-- 高札が奥へ動くと、表門の腰の屋根に重なる
				for _, p in partsOf(place.kosatsu) do
					p.CFrame = p.CFrame + Vector3.new(0, 0, -5)
				end
			end,
			function(place)
				-- 高札が低いと、出た直後のカメラから幟と陣幕に隠れる
				for _, p in partsOf(place.kosatsu) do
					p.CFrame = p.CFrame + Vector3.new(0, -5, 0)
				end
			end,
		}
		for _, fn in kowasu do
			local place = makePlace()
			fn(place)
			local out = LobbyTeien.run(makeEnv(place), "place", false)
			expect(aru(out, "STOP:")).toBe(true)
			expect(place.lobby:FindFirstChild("Teien")).toBe(nil)
			expect(place.floor.Parent).toBe(place.lobby)
			expect(#place.serverStorage:GetChildren()).toBe(0)
		end
		local place = makePlace()
		expect(aru(LobbyTeien.run(makeEnv(place), "oku", false), "STOP: MODE is oku")).toBe(true)
		-- 高札を動かす前（lobby_kosatsu_oku の前）と、出る位置を回したまま（lobby_deru_muki の modosu の前）は、先に流す道具を返す
		local mae = makePlace(true)
		local out = LobbyTeien.run(makeEnv(mae), "place", false)
		expect(aru(out, "STOP: Kosatsu is not moved behind the areas. run lobby_kosatsu_oku.luau MODE place first")).toBe(
			true
		)
		expect(mae.lobby:FindFirstChild("Teien")).toBe(nil)
		mae.spawn.CFrame = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, math.rad(25), 0)
		local out2 = LobbyTeien.run(makeEnv(mae), "check", false)
		expect(aru(out2, "STOP: SpawnLocation does not face -Z. run lobby_deru_muki.luau MODE modosu first")).toBe(true)
	end
)

test("TAMESHI はテストプレイのサーバーでだけ通る（プレース ID は問わない）", function()
	local place = makePlace()
	local edit = LobbyTeien.run(makeEnv(place), "place", true)
	expect(aru(edit, "STOP:")).toBe(true)
	local play = LobbyTeien.run(makeEnv(place, { isRunning = true, placeId = 0 }), "place", true)
	expect(aru(play, "placed Workspace.Lobby.Teien")).toBe(true)
	expect(place.lobby.Teien:GetAttribute("Jotai")).toBe("sumi")
end)
