--!strict
-- 伊賀3 の地形と林の道具（iga3_keshiki.luau。#370）の検査。Terrain は書き込みを数える偽物で代える。check が何も変えないこと、
-- place が林・遠景・地形と印を置き、前の物を控えへ移すこと、ほかの区画・ロビー・ほかの区画の地形から 1024 以上離れること、
-- 伊賀1 と伊賀3 の道具が互いの地形を消さないこと、remove で前の形へ戻ることを確かめる。Studio の見た目の確かめの代わりにはしない
local Chikei = require("../../src/shared/Chikei")
local Hayashi = require("../../src/shared/Hayashi")
local Iga3Chikei = require("../../src/shared/Iga3Chikei")
local Iga3Enkei = require("../../src/shared/Iga3Enkei")
local Haichi = require("../../src/shared/Haichi")
local Mejirushi = require("../../src/shared/Mejirushi")
local Iga3Keshiki = require("./iga3_keshiki")
local Iga3Kukaku = require("./iga3_kukaku")
local Iga1Keshiki = require("./iga1_keshiki")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

-- 書き込みを数える Terrain の偽物
local function terrainOf(cells: number?, attributes: { [string]: any }?): any
	local t: any = {
		attrs = table.clone(attributes or {}),
		cells = cells or 0,
		kaita = 0,
		kesita = 0,
		iro = 0,
		-- 消した塊の範囲（ワールドの x・z）
		kesuHako = { x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge },
	}
	function t:GetAttributes()
		return table.clone(self.attrs)
	end
	function t:GetAttribute(name: string)
		return self.attrs[name]
	end
	function t:SetAttribute(name: string, value: any)
		self.attrs[name] = value
	end
	function t:CountCells()
		return self.cells
	end
	function t:WriteVoxels(_region: any, resolution: number, mats: any, occs: any)
		assert(resolution == 4 and #mats == #occs, "WriteVoxels の引数")
		self.kaita += 1
	end
	function t:FillRegion(region: any, resolution: number, material: any)
		assert(resolution == 4 and material == roblox.Enum.Material.Air, "FillRegion の引数")
		self.kesita += 1
		local c, s = region.CFrame.Position, region.Size
		local h = self.kesuHako
		h.x0, h.x1 = math.min(h.x0, c.X - s.X / 2), math.max(h.x1, c.X + s.X / 2)
		h.z0, h.z1 = math.min(h.z0, c.Z - s.Z / 2), math.max(h.z1, c.Z + s.Z / 2)
	end
	function t:SetMaterialColor(_material: any, _color: any)
		self.iro += 1
	end
	return t
end

type Sekai = { env: Iga3Keshiki.Env, workspace: any, stages: any, kukaku: any, serverStorage: any, terrain: any }

-- 区画の道具が置いた伊賀3（前の版の遠景つき）と、伊賀2・ロビーのあるプレース
local function sekai(terrain: any?): Sekai
	local workspace = Instance.new("Folder")
	local stages = Instance.new("Folder")
	stages.Name = "Stages"
	stages.Parent = workspace
	local serverStorage = Instance.new("Folder")
	local function kukakuOku(name: string, x: number, z: number, sizeX: number, sizeZ: number): any
		local kukaku = Instance.new("Folder")
		kukaku.Name = name
		local folder = Instance.new("Folder")
		folder.Name = "Mejirushi"
		local bounds = Instance.new("Part")
		bounds.Name = "Bounds"
		bounds.Size = Vector3.new(sizeX, 100, sizeZ)
		bounds.CFrame = CFrame.new(x, 25, z)
		bounds.Parent = folder
		folder.Parent = kukaku
		kukaku.Parent = stages
		return kukaku
	end
	kukakuOku("Iga2Shin", 0, -4500, 800, 2000)
	local kukaku = kukakuOku("Iga3", 0, -8000, 800, 1000)
	kukaku:SetAttribute(Iga3Kukaku.MARK, "2026-12-06.3")
	-- 前の版の遠景（#350。くさびの山など 144）
	local enkei = Instance.new("Model")
	enkei.Name = "Enkei"
	enkei:SetAttribute(Iga3Enkei.MARK, "2026-12-06.1")
	enkei:SetAttribute("Streaming", "Persistent")
	for index = 1, 144 do
		local part = Instance.new("Part")
		part.Name = if index <= 74 then `YamaN{index}` else `Hoka{index}`
		part.Parent = enkei
	end
	enkei.Parent = kukaku
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	local yuka = Instance.new("Part")
	yuka.Size = Vector3.new(200, 4, 200)
	yuka.CFrame = CFrame.new(0, -2, 0)
	yuka.Parent = lobby
	lobby.Parent = workspace
	local t = terrain or terrainOf(1000, { Iga1KeshikiChikei = "2026-11-07.1" })
	local env: Iga3Keshiki.Env = {
		placeId = Iga3Keshiki.PLACE_ID,
		isRunning = false,
		workspace = workspace,
		serverStorage = serverStorage,
		terrain = t,
		chikei = Chikei,
		hayashi = Hayashi,
		iga3Chikei = Iga3Chikei,
		enkei = Iga3Enkei,
		haichi = Haichi.get("Iga3"),
		mejirushi = Mejirushi,
		now = function()
			return "20261206-120000"
		end,
		kasa = nil,
		hajimeru = function(fn: () -> ())
			fn()
		end,
		yasumu = function() end,
		taiyo = function(): (number, number, any)
			return 14, 41.73, Vector3.new(-0.5, 0.648, 0.575)
		end,
	}
	return {
		env = env,
		workspace = workspace,
		stages = stages,
		kukaku = kukaku,
		serverStorage = serverStorage,
		terrain = t,
	}
end

local function aru(text: string, fragment: string): boolean
	return string.find(text, fragment, 1, true) ~= nil
end

local def = Iga3Chikei.defOf()
local kazu = Chikei.kazoeru(def)

test(
	"名前は区画の道具と合い、伊賀1 の道具とぶつからない。進み具合の Attribute は地形の印に読まれない",
	function()
		expect(Iga3Keshiki.PLACE_ID).toBe(Iga3Kukaku.PLACE_ID)
		expect(Iga3Keshiki.KUKAKU_MARK).toBe(Iga3Kukaku.MARK)
		expect(Iga3Kukaku.HIKITSUGU).toEqual({ Iga3Keshiki.FOLDER })
		expect(Iga3Kukaku.CHIKEI_MARK).toBe(Iga3Chikei.MARK)
		expect(Iga3Keshiki.HOKAN ~= Iga3Kukaku.HOKAN).toBe(true)
		expect(Iga3Keshiki.MARK ~= Iga3Kukaku.MARK).toBe(true)
		expect(Iga3Chikei.MARK ~= Iga1Keshiki.CHIKEI_MARK).toBe(true)
		local list, fumei = Chikei.haniListOf({
			[Iga3Keshiki.JOTAI] = "done",
			[Iga3Keshiki.RETSU] = 1,
			[Iga3Keshiki.CELLS] = 1,
		})
		expect(#list + #fumei).toBe(0)
		-- 林の上限は伊賀1 の林の合計
		local goukei = 0
		for _, n in Iga1Keshiki.KI_KAZU do
			goukei += n
		end
		expect(Iga3Keshiki.KI_MAX).toBe(goukei)
	end
)

test(
	"check は何も変えず、範囲・塊とマスの数・木の数・離れ・遠景・影・見え方を ASCII で返す",
	function()
		local s = sekai()
		local out = Iga3Keshiki.run(s.env, "check")
		expect(string.find(out, "[\128-\255]") == nil).toBe(true)
		expect(aru(out, "STOP")).toBe(false)
		expect(
			aru(
				out,
				"terrain range x -960..960 z -9472..-6592 (local x -960..960 z -1472..1408), nearest Iga2Shin 1092 (need 1024)"
			)
		).toBe(true)
		expect(
			aru(
				out,
				`terrain chunks 1350 (with terrain {kazu.kaku}), columns {kazu.retsu}, cells {kazu.cells}, top {kazu.ue}`
			)
		).toBe(true)
		expect(
			aru(out, "trees 390 (Matsu 130, Sugi 260), parts 1690, trees without shadow (top above the shadow cap) 113")
		).toBe(true)
		-- 日の向きの見込みと、今の Lighting（読むだけ）の GetSunDirection
		expect(aru(out, "sun model at Ninomaru 16.537h lat 55: (-0.928, 0.214, 0.306)")).toBe(true)
		expect(
			aru(
				out,
				"sun now: Lighting ClockTime 14.000 lat 41.73 GetSunDirection (-0.500, 0.648, 0.575) model (-0.500, 0.646, 0.576)"
			)
		).toBe(true)
		expect(
			aru(
				out,
				"Enkei: replace version 2026-12-06.1 (parts 144) with 2026-12-06.2 (parts 48, streaming Persistent)"
			)
		).toBe(true)
		expect(aru(out, "checked only (nothing changed)")).toBe(true)
		expect(s.kukaku:FindFirstChild("Keshiki")).toBe(nil)
		expect(s.kukaku:FindFirstChild("Enkei"):GetAttribute(Iga3Enkei.MARK)).toBe("2026-12-06.1")
		expect(s.terrain.kaita + s.terrain.kesita + s.terrain.iro).toBe(0)
		expect(s.terrain.attrs).toEqual({ Iga1KeshikiChikei = "2026-11-07.1" })
		expect(#s.serverStorage:GetChildren()).toBe(0)
	end
)

test(
	"place は林を区画の下に、前の遠景を控えへ移して今の遠景を置き、地形を自分の範囲だけ消して描き、印と範囲を書く",
	function()
		local s = sekai()
		local maeNoEnkei = s.kukaku:FindFirstChild("Enkei")
		local out = Iga3Keshiki.run(s.env, "place")
		expect(string.find(out, "[\128-\255]") == nil).toBe(true)
		expect(aru(out, "STOP")).toBe(false)
		-- 林: 390 本、1 本 1 Model（Atomic）、当たり・接触・空間クエリなし。足元は地形の高さ
		local mori = s.kukaku:FindFirstChild("Keshiki")
		expect(mori:GetAttribute(Iga3Keshiki.MARK)).toBe(Iga3Keshiki.VERSION)
		local ki, parts = 0, 0
		for _, group in mori:GetChildren() do
			expect(string.sub(group.Name, 1, 4)).toBe("Mori")
			for _, model in group:GetChildren() do
				ki += 1
				expect(model:IsA("Model")).toBe(true)
				expect(model.ModelStreamingMode).toBe(roblox.Enum.ModelStreamingMode.Atomic)
				for _, d in model:GetDescendants() do
					expect(d:IsA("BasePart")).toBe(true)
					expect(d.Anchored and not d.CanCollide and not d.CanTouch and not d.CanQuery).toBe(true)
					parts += 1
				end
			end
		end
		expect(ki).toBe(390)
		expect(mori:GetAttribute("Kazu")).toBe(parts)
		-- 上の端が影の上限より高い木（113 本）は影を落とさない。木の上の端は足元から高さの目安の 1.2 倍の内
		local kagenashi = 0
		local counts: { [string]: number } = {}
		for index, m in Hayashi.moriOf(Iga3Chikei.moriDefOf()) do
			counts[m.kind] = (counts[m.kind] or 0) + 1
			local group = mori:FindFirstChild(`Mori{math.floor((index - 1) / Iga3Keshiki.MORI_HITOMATOMARI) + 1}`)
			local model = group:FindFirstChild(`{m.kind}{counts[m.kind]}`)
			local kage = not Iga3Chikei.kiNoKage(m)
			if not kage then
				kagenashi += 1
			end
			for _, d in model:GetDescendants() do
				expect(d.CastShadow).toBe(kage)
				local ue = d.CFrame.Position.Y + math.max(d.Size.X, d.Size.Y, d.Size.Z) / 2
				expect(ue <= m.y + Iga3Chikei.KI_UE * m.s).toBe(true)
			end
		end
		expect(kagenashi).toBe(113)
		expect(mori:GetAttribute("KageNashi")).toBe(113)
		-- 1 本あたり、杉 4・松 5
		expect(parts).toBe(260 * 4 + 130 * 5)
		-- 遠景: 前の版は控えへ（消さない）、今の版（家 48）を同じ読み込み方で
		local hokan = s.serverStorage:FindFirstChild(Iga3Keshiki.HOKAN):FindFirstChild("20261206-120000")
		expect(maeNoEnkei.Parent).toBe(hokan)
		expect(#maeNoEnkei:GetChildren()).toBe(144)
		local enkei = s.kukaku:FindFirstChild("Enkei")
		expect(enkei:GetAttribute(Iga3Enkei.MARK)).toBe(Iga3Enkei.VERSION)
		expect(enkei:GetAttribute("Streaming")).toBe("Persistent")
		expect(enkei:GetAttribute("Kazu")).toBe(48)
		-- 地形: 範囲の塊をすべて消し、地形のある塊を描く。消した所は自分の範囲の内
		local t = s.terrain
		expect(t.kesita).toBe(kazu.chunks)
		expect(t.kaita).toBe(kazu.kaku)
		expect(t.iro).toBe(7)
		expect(t.kesuHako).toEqual({ x0 = -960, x1 = 960, z0 = -9472, z1 = -6592 })
		expect(t.attrs).toEqual({
			Iga1KeshikiChikei = "2026-11-07.1",
			Iga3KeshikiChikei = Iga3Chikei.VERSION,
			Iga3KeshikiChikeiHani = "-960,960,-9472,-6592",
			Iga3KeshikiJotai = "done",
			Iga3KeshikiRetsu = kazu.retsu,
			Iga3KeshikiCells = kazu.cells,
		})
		-- 2 回目: 遠景はもう今の版なのでそのまま、林は前の物を控えへ
		local maeNoMori = mori
		local again = Iga3Keshiki.run(s.env, "place")
		expect(aru(again, `Enkei: already version {Iga3Enkei.VERSION} (parts 48), keep`)).toBe(true)
		expect(s.kukaku:FindFirstChild("Enkei")).toBe(enkei)
		expect(maeNoMori.Parent).toBe(hokan)
		-- 区画の道具で置き直しても、林は新しい区画へ引き継がれる（iga3_kukaku.spec が確かめる）
	end
)

test(
	"伊賀1 と伊賀3 の地形の範囲は重ならず 1024 以上離れ、それぞれの道具は自分の範囲だけを消す",
	function()
		local iga3 = Chikei.haniOf(def)
		local list = Chikei.haniListOf({ Iga1KeshikiChikei = "2026-11-07.1" })
		local iga1 = list[1]
		expect(Chikei.aida(iga1, iga3) >= 1024).toBe(true)
		-- 伊賀1 の道具の範囲は印の表と同じ（iga1_keshiki.spec が描き方の前後一致も確かめる）
		local c = Iga1Keshiki.CHIKEI
		expect({ iga1.x0, iga1.x1, iga1.z0, iga1.z1 }).toEqual({
			Iga1Keshiki.CENTER_X + c.minX,
			Iga1Keshiki.CENTER_X + c.maxX,
			c.minZ,
			c.maxZ,
		})
		-- 伊賀3 の道具が消す所は伊賀3 の範囲だけ（place の検査で、消した塊の箱が範囲と同じ）
		expect(iga3).toEqual({ name = "Iga3KeshikiChikei", x0 = -960, x1 = 960, z0 = -9472, z1 = -6592 })
		-- 伊賀3 の範囲は Chikei.CHUNK の倍数
		for _, v in { def.hani.minX, def.hani.maxX, def.hani.minZ, def.hani.maxZ } do
			expect(v % Chikei.CHUNK).toBe(0)
		end
	end
)

test(
	"ほかの区画・ロビー・ほかの区画の地形から 1024 より近いか、範囲の分からない印・印の無い地形があれば止める",
	function()
		local s = sekai()
		-- 伊賀2 の北の縁を 100 北へ寄せる（間 992）
		local bounds = s.stages:FindFirstChild("Iga2Shin"):FindFirstChild("Mejirushi"):FindFirstChild("Bounds")
		bounds.CFrame = CFrame.new(0, 25, -4600)
		expect(aru(Iga3Keshiki.run(s.env, "place"), "STOP: terrain range is 992 from Iga2Shin (need 1024 or more)")).toBe(
			true
		)
		bounds.CFrame = CFrame.new(0, 25, -4500)
		-- ほかの区画の地形の範囲（北へ）
		s.terrain.attrs.SonotaChikei = "v"
		s.terrain.attrs.SonotaChikeiHani = "-500,500,-10400,-9900"
		expect(aru(Iga3Keshiki.run(s.env, "check"), "STOP: terrain range is 428 from SonotaChikei")).toBe(true)
		s.terrain.attrs.SonotaChikeiHani = nil
		expect(aru(Iga3Keshiki.run(s.env, "check"), "STOP: terrain marks with unknown range: SonotaChikei")).toBe(true)
		-- 地形があるのに印が一つも無い
		local u = sekai(terrainOf(5, {}))
		expect(aru(Iga3Keshiki.run(u.env, "place"), "STOP: terrain has 5 cells and no mark")).toBe(true)
		expect(u.terrain.kaita + u.terrain.kesita).toBe(0)
		-- 地形が空なら印が無くても描ける
		local v = sekai(terrainOf(0, {}))
		expect(aru(Iga3Keshiki.run(v.env, "check"), "STOP")).toBe(false)
	end
)

test(
	"編集中のプレースで、区画の道具の区画があるときだけ流せる。印の無い林は上書きしない",
	function()
		local s = sekai()
		s.env.isRunning = true
		expect(aru(Iga3Keshiki.run(s.env, "place"), "STOP: a playtest is running")).toBe(true)
		s.env.isRunning = false
		s.env.placeId = 1
		expect(aru(Iga3Keshiki.run(s.env, "place"), "STOP: place id is 1")).toBe(true)
		s.env.placeId = Iga3Keshiki.PLACE_ID
		expect(aru(Iga3Keshiki.run(s.env, "nani"), "STOP: MODE is nani")).toBe(true)
		local te = Instance.new("Folder")
		te.Name = "Keshiki"
		te.Parent = s.kukaku
		expect(aru(Iga3Keshiki.run(s.env, "place"), "STOP: Keshiki has no mark of this tool")).toBe(true)
		te:Destroy()
		s.kukaku:SetAttribute(Iga3Kukaku.MARK, nil)
		expect(aru(Iga3Keshiki.run(s.env, "place"), "placed by iga3_kukaku is missing")).toBe(true)
		expect(s.terrain.kaita + s.terrain.kesita).toBe(0)
		s.env.iga3Chikei = nil
		expect(aru(Iga3Keshiki.run(s.env, "check"), "are not readable")).toBe(true)
	end
)

test(
	"remove は林を控えへ移し、自分の範囲の地形を消して印を外し、控えの前の遠景を戻す。伊賀1 の印は残す",
	function()
		local s = sekai()
		local maeNoEnkei = s.kukaku:FindFirstChild("Enkei")
		Iga3Keshiki.run(s.env, "place")
		local mori = s.kukaku:FindFirstChild("Keshiki")
		local imaNoEnkei = s.kukaku:FindFirstChild("Enkei")
		s.env.now = function()
			return "20261206-130000"
		end
		local kesita = s.terrain.kesita
		local out = Iga3Keshiki.run(s.env, "remove")
		expect(string.find(out, "[\128-\255]") == nil).toBe(true)
		local hokan = s.serverStorage:FindFirstChild(Iga3Keshiki.HOKAN)
		expect(mori.Parent).toBe(hokan:FindFirstChild("20261206-130000"))
		expect(imaNoEnkei.Parent).toBe(hokan:FindFirstChild("20261206-130000"))
		expect(maeNoEnkei.Parent).toBe(s.kukaku)
		expect(s.terrain.kesita - kesita).toBe(kazu.chunks)
		expect(s.terrain.attrs.Iga3KeshikiChikei).toBe(nil)
		expect(s.terrain.attrs.Iga3KeshikiChikeiHani).toBe(nil)
		expect(s.terrain.attrs.Iga1KeshikiChikei).toBe("2026-11-07.1")
		expect(aru(out, "restored Enkei from ServerStorage.Iga3KeshikiHokan.20261206-120000")).toBe(true)
	end
)

test("chikei は地形だけ、buhin は林と遠景だけを置き直す", function()
	local s = sekai()
	Iga3Keshiki.run(s.env, "chikei")
	expect(s.kukaku:FindFirstChild("Keshiki")).toBe(nil)
	expect(s.kukaku:FindFirstChild("Enkei"):GetAttribute(Iga3Enkei.MARK)).toBe("2026-12-06.1")
	expect(s.terrain.kaita).toBe(kazu.kaku)
	local u = sekai()
	Iga3Keshiki.run(u.env, "buhin")
	expect(u.kukaku:FindFirstChild("Keshiki") ~= nil).toBe(true)
	expect(u.kukaku:FindFirstChild("Enkei"):GetAttribute(Iga3Enkei.MARK)).toBe(Iga3Enkei.VERSION)
	expect(u.terrain.kaita + u.terrain.kesita).toBe(0)
	expect(u.terrain.attrs.Iga3KeshikiChikei).toBe(nil)
end)
