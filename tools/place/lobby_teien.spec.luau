--!strict
-- ロビーを屋敷の庭園にする道具（lobby_teien.luau）の検査（#337）。部品の数・明かり・読む場所と通り道・区画との間・控えの扱いを確かめる。
-- Studio での見え方（出る位置からの画、低画質での欠け、歩いた手触り）の確かめの代わりにはしない
local Haichi = require("../../src/shared/Haichi")
local Mejirushi = require("../../src/shared/Mejirushi")
local LobbyKosatsu2 = require("./lobby_kosatsu2")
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

-- 今のプレースと同じ形（2026-12-05 21:50 に Edit で読んだ値）。ロビーに床・出る位置・高札 2 枚、区画は伊賀1・伊賀2・伊賀3・試験用
local function makePlace(): any
	local workspace = Instance.new("Folder")
	local serverStorage = Instance.new("Folder")
	local lobby = Instance.new("Folder")
	lobby.Name = Mejirushi.LOBBY
	lobby.Parent = workspace
	local floor = part("Floor", CFrame.new(0, 0, 0), Vector3.new(200, 2, 200), lobby)
	local spawn = part(Mejirushi.LOBBY_SPAWN, CFrame.new(0, 1.5, 0), Vector3.new(12, 1, 12), lobby)
	-- 操作の高札（#277。包む箱 38 × 21.6 × 3、中心 (3, 10.8, -16)）
	local kosatsu = Instance.new("Model")
	kosatsu.Name = "Kosatsu"
	local ita = part("Ita", CFrame.new(3, 10.5, -16), Vector3.new(32, 16, 0.6), kosatsu)
	part("HashiraHidari", CFrame.new(-13.7, 10, -16), Vector3.new(1.4, 20, 1.4), kosatsu)
	part("HashiraMigi", CFrame.new(19.7, 10, -16), Vector3.new(1.4, 20, 1.4), kosatsu)
	part("Kasagi", CFrame.new(3, 20.5, -16), Vector3.new(38, 1, 3), kosatsu)
	part("Yane", CFrame.new(3, 21.3, -16), Vector3.new(36, 0.6, 2), kosatsu)
	kosatsu.Parent = lobby
	-- 2 枚目の高札（#335。道具の置き方 SUKIMA 4・MUKI 0・TAKASA 0）
	local kosatsu2 = Instance.new("Model")
	kosatsu2.Name = "Kosatsu2"
	for _, b in LobbyKosatsu2.haichi(ita.CFrame, ita.Size, { sukima = 4, muki = 0, takasa = 0 }).buhin do
		part(b.name, b.cframe, b.size, kosatsu2)
	end
	kosatsu2.Parent = lobby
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
	for _, root in { place.spawn, place.kosatsu, place.kosatsu2 } do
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
	"募集エリアの目印は 3 つ。14 × 14 の当たりなしの薄い板で、決めた場所（出る場所から見て左手）",
	function()
		local kumi = LobbyTeien.kumu(GENTEN)
		expect(#kumi.boshu).toBe(3)
		local basho = { Niwa1 = { -30, -4 }, Niwa2 = { -50, -4 }, Niwa3 = { -40, -24 } }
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
		end
		-- 幟は 1 エリアに 1 本
		local sao = 0
		for _, model in kumi.teien do
			if string.match(model.Name, "^Jin%d$") then
				expect(model:FindFirstChild("Nuno") ~= nil).toBe(true)
				sao += 1
			end
		end
		expect(sao).toBe(3)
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
		-- 板の前の面 z -15.7 から 22、左右は柱の外まで
		expect(byName["yomu:Kosatsu"].z0).toBeNear(-15.7, 1e-3)
		expect(byName["yomu:Kosatsu"].z1).toBeNear(6.3, 1e-3)
		expect(byName["yomu:Kosatsu"].x0).toBeNear(-14.5, 1e-3)
		expect(byName["yomu:Kosatsu2"].x0).toBeNear(24.3, 1e-3)
		expect(byName["yomu:Kosatsu2"].x1).toBeNear(91.3, 1e-3)
		expect(byName["yomu:Kosatsu2"].z1).toBeNear(6.3, 1e-3)
		expect(byName.spawn.x0).toBe(-12)
		expect(byName.spawn.z0).toBe(-12)
		expect(#zones).toBe(6)
		expect(#michi).toBe(5)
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
		part("Hashira", CFrame.new(-20, 3, -12), Vector3.new(1, 4, 1), jama)
		expect(LobbyTeien.fusagu(partsOf(jama), 1, zones, michi)).toEqual({ "michi:Niwa3: Jama.Hashira" })
		jama.Hashira.CFrame = CFrame.new(60, 3, 0)
		expect(LobbyTeien.fusagu(partsOf(jama), 1, zones, michi)).toEqual({ "yomu:Kosatsu2: Jama.Hashira" })
		-- 当たりなし・床の高さの物は掛からない
		jama.Hashira.CanCollide = false
		expect(LobbyTeien.fusagu(partsOf(jama), 1, zones, michi)).toEqual({})
		-- 読む場所の中にあるのは、当たりなしの薄い物（砂利・濡れ縁・飛び石）だけ
		local yomu = byName["yomu:Kosatsu2"]
		for _, p in parts do
			local q = p.CFrame.Position
			if p.Parent.Name ~= "Jimen" and q.X > yomu.x0 and q.X < yomu.x1 and q.Z > yomu.z0 and q.Z < yomu.z1 then
				expect(p.CanCollide).toBe(false)
			end
		end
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
		-- カメラ (0, 9.7, 12) から高札の屋根（z -16、高さ 21.6）ごしに z -51 を見ると、36.5 より上が見える
		expect(munaTakasa > 38).toBe(true)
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
	expect(aru(out, "\nBoshu.Niwa3 (-40.0, 1.1, -24.0) 14.0 x 0.2 x 14.0 n=1")).toBe(true)
	expect(string.find(out, "[\128-\255]")).toBe(nil)
	-- 池は出る場所から、2 枚目の板の右の端より右に見える
	local hashi, ike = string.match(out, "Kosatsu2 right end (%d+) deg, pond (%d+)%.%.")
	expect(tonumber(ike) :: number > tonumber(hashi) :: number).toBe(true)
	expect(#place.lobby:GetChildren()).toBe(4)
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
	"MODE place は庭と目印を置き、床を控えへ移す。出る場所と高札 2 枚には触れない",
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
		expect(#place.lobby:GetChildren()).toBe(4)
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
				-- 2 枚目の高札が手前（+Z）へ動くと、読む場所が母屋の縁側に掛かる
				for _, p in partsOf(place.kosatsu2) do
					p.CFrame = p.CFrame + Vector3.new(0, 0, 6)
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
