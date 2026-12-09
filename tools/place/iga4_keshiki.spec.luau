--!strict
-- 伊賀4 の地形と林の道具（iga4_keshiki.luau。#400）の検査。Terrain は書き込みを数える偽物で代える。check が何も変えないこと、
-- place が林・竹束・沢の水面・見えない壁・地形と印を置き、前の物を控えへ移すこと、ほかの区画・ロビー・ほかの区画の地形から
-- 1024 以上離れること、自分の範囲（今の範囲と前の版の範囲を包む箱）だけを消すこと、段の倍率 0 でも置けること、remove で
-- 前の形へ戻ることを確かめる。
-- Studio の見た目と、坂の上の体の動きの確かめの代わりにはしない
local Chikei = require("../../src/shared/Chikei")
local Hayashi = require("../../src/shared/Hayashi")
local Iga4Chikei = require("../../src/shared/Iga4Chikei")
local Iga4Enkei = require("../../src/shared/Iga4Enkei")
local Haichi = require("../../src/shared/Haichi")
local Mejirushi = require("../../src/shared/Mejirushi")
local Iga4Keshiki = require("./iga4_keshiki")
local Iga4Kukaku = require("./iga4_kukaku")
local Iga3Keshiki = require("./iga3_keshiki")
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

local MAE_NO_SHIRUSHI = {
	Iga1KeshikiChikei = "2026-11-07.1",
	Iga3KeshikiChikei = "2026-12-06.1",
	Iga3KeshikiChikeiHani = "-960,960,-9472,-6592",
}

type Sekai = {
	env: Iga4Keshiki.Env,
	workspace: any,
	stages: any,
	kukaku: any,
	serverStorage: any,
	terrain: any,
	tags: { [any]: string },
}

-- 区画の道具が置いた伊賀4 と、伊賀2・伊賀3・ロビーのあるプレース。Terrain には伊賀1・伊賀3 の地形の印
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
	kukakuOku("Iga3", 0, -8000, 800, 1000)
	local kukaku = kukakuOku("Iga4", 0, -11500, 1000, 1200)
	kukaku:SetAttribute(Iga4Kukaku.MARK, Iga4Kukaku.VERSION)
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	local yuka = Instance.new("Part")
	yuka.Size = Vector3.new(200, 4, 200)
	yuka.CFrame = CFrame.new(0, -2, 0)
	yuka.Parent = lobby
	lobby.Parent = workspace
	local t = terrain or terrainOf(1000, MAE_NO_SHIRUSHI)
	local tags: { [any]: string } = {}
	local env: Iga4Keshiki.Env = {
		placeId = Iga4Keshiki.PLACE_ID,
		isRunning = false,
		workspace = workspace,
		serverStorage = serverStorage,
		terrain = t,
		chikei = Chikei,
		hayashi = Hayashi,
		iga4Chikei = Iga4Chikei,
		haichi = Haichi.get("Iga4"),
		mejirushi = Mejirushi,
		addTag = function(instance: any, tag: string)
			tags[instance] = tag
		end,
		now = function()
			return "20261208-120000"
		end,
		kasa = nil,
		hajimeru = function(fn: () -> ())
			fn()
		end,
		yasumu = function() end,
	}
	return {
		env = env,
		workspace = workspace,
		stages = stages,
		kukaku = kukaku,
		serverStorage = serverStorage,
		terrain = t,
		tags = tags,
	}
end

local function aru(text: string, fragment: string): boolean
	return string.find(text, fragment, 1, true) ~= nil
end

local def = Iga4Chikei.defOf()
local kazu = Chikei.kazoeru(def)
-- 消す塊の数（今の範囲と前の版の範囲を包む箱。前の版の 1394 塊）
local kesuKazu = #Chikei.chunkListOf(Iga4Chikei.MAE_NO_HANI)
local ki = Hayashi.moriOf(Iga4Chikei.moriDefOf())
local takezabaKazu = 0
for _, okimono in Iga4Chikei.OKIMONO do
	if okimono.kind == "Takezaba" then
		takezabaKazu += 1
	end
end

test(
	"名前は区画の道具と合い、伊賀1・伊賀3 の道具とぶつからない。進み具合の Attribute は地形の印に読まれない。流す値の既定は check",
	function()
		expect(Iga4Keshiki.PLACE_ID).toBe(Iga4Kukaku.PLACE_ID)
		expect(Iga4Keshiki.KUKAKU_MARK).toBe(Iga4Kukaku.MARK)
		-- 区画の道具は、この道具が置く Keshiki と遠景 Enkei を置き直しのとき引き継ぐ（#401）
		expect(Iga4Kukaku.HIKITSUGU).toEqual({ Iga4Keshiki.FOLDER, Iga4Enkei.MODEL })
		expect(Iga4Kukaku.CHIKEI_MARK).toBe(Iga4Chikei.MARK)
		expect(Iga4Keshiki.HOKAN).toBe("Iga4KeshikiHokan")
		expect(Iga4Keshiki.HOKAN ~= Iga4Kukaku.HOKAN and Iga4Keshiki.HOKAN ~= Iga3Keshiki.HOKAN).toBe(true)
		expect(Iga4Keshiki.MARK ~= Iga4Kukaku.MARK and Iga4Keshiki.MARK ~= Iga3Keshiki.MARK).toBe(true)
		expect(Iga4Chikei.MARK ~= Iga1Keshiki.CHIKEI_MARK).toBe(true)
		expect(Iga4Keshiki.JOTAI ~= Iga3Keshiki.JOTAI).toBe(true)
		local list, fumei = Chikei.haniListOf({
			[Iga4Keshiki.JOTAI] = "done",
			[Iga4Keshiki.RETSU] = 1,
			[Iga4Keshiki.CELLS] = 1,
		})
		expect(#list + #fumei).toBe(0)
		-- 林の上限は伊賀1 の林の合計
		local goukei = 0
		for _, n in Iga1Keshiki.KI_KAZU do
			goukei += n
		end
		expect(Iga4Keshiki.KI_MAX).toBe(goukei)
		-- 地面の高さの計算から外すタグ（Ground.luau）
		local ground = testkit.readFile("src/shared/Ground.luau") :: string
		expect(aru(ground, `Ground.IGNORE_TAG = "{Iga4Keshiki.NOT_GROUND}"`)).toBe(true)
		local source = testkit.readFile("tools/place/iga4_keshiki.luau") :: string
		expect(aru(source, 'local MODE: "check" | "place" | "remove" | "chikei" | "buhin" | "enkei" = "check"\n')).toBe(
			true
		)
		expect(aru(source, "local DAN: number? = nil\n")).toBe(true)
	end
)

test(
	"check は何も変えず、範囲・塊とマスの数・木と部品の数・離れ・歩く面の見張り・見え方を ASCII で返す",
	function()
		local s = sekai()
		local out = Iga4Keshiki.run(s.env, "check")
		expect(string.find(out, "[\128-\255]") == nil).toBe(true)
		expect(aru(out, "STOP")).toBe(false)
		expect(
			aru(
				out,
				"terrain range x -1088..1088 z -12588..-10540 (local x -1088..1088 z -1088..960), nearest Iga3KeshikiChikei 1068 (need 1024)"
			)
		).toBe(true)
		expect(aru(out, "dan 1\n")).toBe(true)
		expect(
			aru(out, "clear range x -1088..1088 z -13164..-10540 (this range and the range of the previous version)")
		).toBe(true)
		expect(
			aru(
				out,
				`terrain chunks 1088 (with terrain {kazu.kaku}), columns {kazu.retsu}, cells {kazu.cells}, top {kazu.ue}`
			)
		).toBe(true)
		expect(aru(out, "walk surfaces: kyoten flat err 0.00, path slope max 0.29 (")).toBe(true)
		expect(aru(out, "gate mouth err 0.00, gap under gate walls 0.00")).toBe(true)
		expect(aru(out, `trees {#ki} (`)).toBe(true)
		expect(aru(out, `takezaba parts {takezabaKazu * 9}`)).toBe(true)
		expect(aru(out, "view (max terrain elevation, ignores trees and walls): HonjinKita within450 ")).toBe(true)
		expect(aru(out, "deg@") and aru(out, " within1000 ") and aru(out, "; HonjinNishi within450 ")).toBe(true)
		expect(aru(out, "checked only (nothing changed)")).toBe(true)
		expect(s.kukaku:FindFirstChild("Keshiki")).toBe(nil)
		expect(s.terrain.kaita + s.terrain.kesita + s.terrain.iro).toBe(0)
		expect(s.terrain.attrs).toEqual(MAE_NO_SHIRUSHI)
		expect(#s.serverStorage:GetChildren()).toBe(0)
	end
)

test(
	"place は林・竹束・沢の水面・見えない壁を区画の Keshiki に置き、地形を自分の範囲だけ消して描き、印と範囲を書く。2 回目は前の Keshiki を控えへ",
	function()
		local s = sekai()
		local out = Iga4Keshiki.run(s.env, "place")
		expect(string.find(out, "[\128-\255]") == nil).toBe(true)
		expect(aru(out, "STOP")).toBe(false)
		local keshiki = s.kukaku:FindFirstChild("Keshiki")
		expect(keshiki:GetAttribute(Iga4Keshiki.MARK)).toBe(Iga4Keshiki.VERSION)
		expect(keshiki:GetAttribute("Dan")).toBe(1)
		-- 林: 1 本 1 Model（Atomic）、当たり・接触・空間クエリなし。足元は地形の高さ
		local hon, kiParts = 0, 0
		for _, group in keshiki:GetChildren() do
			if string.sub(group.Name, 1, 4) ~= "Mori" then
				continue
			end
			for _, model in group:GetChildren() do
				hon += 1
				expect(model:IsA("Model")).toBe(true)
				expect(model.ModelStreamingMode).toBe(roblox.Enum.ModelStreamingMode.Atomic)
				for _, d in model:GetDescendants() do
					expect(d:IsA("BasePart")).toBe(true)
					expect(d.Anchored and not d.CanCollide and not d.CanTouch and not d.CanQuery).toBe(true)
					kiParts += 1
				end
			end
		end
		expect(hon).toBe(#ki)
		-- 竹束: 表の行ごとに 1 Model（竹 5・縄 2・支え 2）。置き場所の Attribute。当たりなし。竹の足元は地形の高さの近く
		local takezaba = keshiki:FindFirstChild(Iga4Keshiki.TAKEZABA)
		expect(#takezaba:GetChildren()).toBe(takezabaKazu)
		local takezabaParts = 0
		local bango = 0
		for _, okimono in Iga4Chikei.OKIMONO do
			if okimono.kind ~= "Takezaba" then
				continue
			end
			bango += 1
			local model = takezaba:FindFirstChild(`Takezaba{bango}`)
			expect({
				model:GetAttribute("Kind"),
				model:GetAttribute("X"),
				model:GetAttribute("Z"),
				model:GetAttribute("Yaw"),
				model:GetAttribute("Nagasa"),
			}).toEqual({ "Takezaba", okimono.x, okimono.z, okimono.yaw, okimono.nagasa })
			expect(#model:GetChildren()).toBe(9)
			local jimen = Iga4Chikei.takasa(okimono.x, okimono.z)
			for _, d in model:GetChildren() do
				takezabaParts += 1
				expect(d.Anchored and not d.CanCollide and not d.CanTouch and not d.CanQuery).toBe(true)
				local p = d.CFrame.Position
				-- 置き場所から 9 以内、地面から上へ 9 以内
				expect(math.abs(p.X - okimono.x) < 9 and math.abs(p.Z - (Iga4Chikei.CENTER.z + okimono.z)) < 9).toBe(
					true
				)
				expect(p.Y > jimen - 4 and p.Y < jimen + 9).toBe(true)
			end
		end
		-- 沢の水面: 見た目だけの板。上の面は平野より低い
		local sawa = keshiki:FindFirstChild(Iga4Keshiki.SAWA)
		local mizu = Iga4Chikei.sawaMizuOf(1)
		expect(#sawa:GetChildren()).toBe(#mizu)
		for _, d in sawa:GetChildren() do
			expect(d.Anchored and not d.CanCollide and not d.CanTouch and not d.CanQuery).toBe(true)
			expect(d.Transparency > 0 and not d.CastShadow).toBe(true)
			expect(math.abs(d.CFrame.Position.Y + d.Size.Y / 2 - (Iga4Chikei.HEIYA - Iga4Chikei.SAWA.mizu)) < 1e-4).toBe(
				true
			)
		end
		-- 見えない壁: フォルダにタグ NotGround。外周 4 と門の壁の四角。透明で当たりがあり、地形のいちばん高い所より上まで。
		-- 門の口（幅）には掛からない
		local kabe = keshiki:FindFirstChild(Iga4Keshiki.MIENAI_KABE)
		expect(s.tags[kabe]).toBe(Iga4Keshiki.NOT_GROUND)
		local kabeList = Iga4Chikei.kabeOf(1)
		expect(#kabe:GetChildren()).toBe(4 + #kabeList)
		local mihari = Iga4Chikei.mihari(1)
		for _, d in kabe:GetChildren() do
			expect(d.Anchored and d.CanCollide and not d.CanTouch and d.Transparency == 1 and not d.CastShadow).toBe(
				true
			)
			local p = d.CFrame.Position
			expect(p.Y + d.Size.Y / 2 > mihari.ue + 60).toBe(true)
			expect(p.Y - d.Size.Y / 2 < 0).toBe(true)
			if string.sub(d.Name, 1, 4) ~= "Soto" then
				for _, mon in Iga4Chikei.MON do
					if p.Z - Iga4Chikei.CENTER.z == mon.z then
						local hanare = math.abs(p.X - mon.x) - d.Size.X / 2
						expect(hanare >= mon.haba / 2 - 1e-6).toBe(true)
					end
				end
			end
		end
		-- 部品の数: Attribute の合計と同じ。木は種類ごとの 1 本の部品の数どおり。合計は 2600 以下（区画・門・後の景色と合わせて
		-- 伊賀3 並みの約 4000 に収める）
		local goukei = kiParts + takezabaParts + #mizu + 4 + #kabeList
		expect(keshiki:GetAttribute("Kazu")).toBe(goukei)
		expect(takezabaParts).toBe(takezabaKazu * 9)
		local sukunai, ooi = 0, 0
		for _, m in ki do
			local a, b = Hayashi.buhinKazuOf(m.kind)
			sukunai += a
			ooi += b
		end
		expect(kiParts >= sukunai and kiParts <= ooi).toBe(true)
		expect(goukei <= 2600).toBe(true)
		expect(aru(out, `parts total {goukei}`)).toBe(true)
		-- 地形: 今の範囲と前の版の範囲を包む箱の塊をすべて消し（前の版の峰を北に残さない）、今の範囲の塊をすべて描く。
		-- 消した所は、ほかの区画の地形から 1024 以上。ほかの区画の印は残る
		local t = s.terrain
		expect(kesuKazu > kazu.chunks).toBe(true)
		expect(t.kesita).toBe(kesuKazu)
		expect(t.kaita).toBe(kazu.kaku)
		expect(t.iro).toBe(7)
		local kesuHako = { name = "kesu", x0 = -1088, x1 = 1088, z0 = -13164, z1 = -10540 }
		expect(t.kesuHako).toEqual({ x0 = kesuHako.x0, x1 = kesuHako.x1, z0 = kesuHako.z0, z1 = kesuHako.z1 })
		for _, hako in Chikei.haniListOf(MAE_NO_SHIRUSHI) do
			expect(Chikei.aida(kesuHako, hako) >= 1024).toBe(true)
		end
		expect(t.attrs).toEqual({
			Iga1KeshikiChikei = "2026-11-07.1",
			Iga3KeshikiChikei = "2026-12-06.1",
			Iga3KeshikiChikeiHani = "-960,960,-9472,-6592",
			Iga4KeshikiChikei = Iga4Chikei.VERSION,
			Iga4KeshikiChikeiHani = "-1088,1088,-12588,-10540",
			Iga4KeshikiJotai = "done",
			Iga4KeshikiRetsu = kazu.retsu,
			Iga4KeshikiCells = kazu.cells,
		})
		-- 2 回目（Keshiki だけ）: 前の Keshiki は控えへ（消さない）
		local again = Iga4Keshiki.run(s.env, "buhin")
		expect(aru(again, "moved the old Keshiki to ServerStorage.Iga4KeshikiHokan.20261208-120000")).toBe(true)
		local hokan = s.serverStorage:FindFirstChild(Iga4Keshiki.HOKAN):FindFirstChild("20261208-120000")
		expect(keshiki.Parent).toBe(hokan)
		expect(s.kukaku:FindFirstChild("Keshiki") ~= keshiki).toBe(true)
		expect(t.kaita).toBe(kazu.kaku)
	end
)

test(
	"ほかの区画・ロビー・ほかの区画の地形から 1024 より近いか、範囲の分からない印・印の無い地形があれば止める。伊賀3 の地形とは 1068",
	function()
		local iga4 = Chikei.haniOf(def)
		expect(iga4).toEqual({ name = "Iga4KeshikiChikei", x0 = -1088, x1 = 1088, z0 = -12588, z1 = -10540 })
		local list = Chikei.haniListOf(MAE_NO_SHIRUSHI)
		for _, hako in list do
			expect(Chikei.aida(iga4, hako) >= 1024).toBe(true)
		end
		local s = sekai()
		-- 伊賀3 の区画を 600 北へ寄せる（南の端から 440）
		local bounds = s.stages:FindFirstChild("Iga3"):FindFirstChild("Mejirushi"):FindFirstChild("Bounds")
		bounds.CFrame = CFrame.new(0, 25, -9600)
		expect(aru(Iga4Keshiki.run(s.env, "place"), "STOP: terrain range is 440 from Iga3 (need 1024 or more)")).toBe(
			true
		)
		bounds.CFrame = CFrame.new(0, 25, -8000)
		-- ほかの区画の地形の範囲（南へ）
		s.terrain.attrs.SonotaChikei = "v"
		s.terrain.attrs.SonotaChikeiHani = "-500,500,-10400,-9900"
		expect(aru(Iga4Keshiki.run(s.env, "check"), "STOP: terrain range is 140 from SonotaChikei")).toBe(true)
		s.terrain.attrs.SonotaChikeiHani = nil
		expect(aru(Iga4Keshiki.run(s.env, "check"), "STOP: terrain marks with unknown range: SonotaChikei")).toBe(true)
		expect(s.terrain.kaita + s.terrain.kesita).toBe(0)
		-- 地形があるのに印が一つも無い
		local u = sekai(terrainOf(5, {}))
		expect(aru(Iga4Keshiki.run(u.env, "place"), "STOP: terrain has 5 cells and no mark")).toBe(true)
		expect(u.terrain.kaita + u.terrain.kesita).toBe(0)
		expect(u.kukaku:FindFirstChild("Keshiki")).toBe(nil)
	end
)

test(
	"編集中のプレースで、区画の道具の区画があり、配置の構成と形が合うときだけ流せる。印の無い Keshiki は上書きしない",
	function()
		local s = sekai()
		s.env.isRunning = true
		expect(aru(Iga4Keshiki.run(s.env, "place"), "STOP: a playtest is running")).toBe(true)
		s.env.isRunning = false
		s.env.placeId = 1
		expect(aru(Iga4Keshiki.run(s.env, "place"), "STOP: place id is 1")).toBe(true)
		s.env.placeId = Iga4Keshiki.PLACE_ID
		expect(aru(Iga4Keshiki.run(s.env, "nani"), "STOP: MODE is nani")).toBe(true)
		expect(aru(Iga4Keshiki.run(s.env, "check", 2), "STOP: DAN is 2")).toBe(true)
		local te = Instance.new("Folder")
		te.Name = "Keshiki"
		te.Parent = s.kukaku
		expect(aru(Iga4Keshiki.run(s.env, "place"), "STOP: Keshiki has no mark of this tool")).toBe(true)
		te:Destroy()
		s.kukaku:SetAttribute(Iga4Kukaku.MARK, nil)
		expect(aru(Iga4Keshiki.run(s.env, "place"), "placed by iga4_kukaku is missing")).toBe(true)
		s.kukaku:SetAttribute(Iga4Kukaku.MARK, Iga4Kukaku.VERSION)
		-- 配置の構成の拠点が動いていたら止める
		local haichi = Haichi.get("Iga4") :: any
		local mejirushi = table.clone(haichi.shikenMejirushi)
		mejirushi.kyoten = table.clone(mejirushi.kyoten)
		mejirushi.kyoten.SekiJin = { x = 10, z = 330, sizeX = 90, sizeZ = 90 }
		local ugoita = table.clone(haichi)
		ugoita.shikenMejirushi = mejirushi
		s.env.haichi = ugoita
		expect(aru(Iga4Keshiki.run(s.env, "place"), "STOP: Haichi Iga4 does not match Iga4Chikei: kyoten SekiJin")).toBe(
			true
		)
		s.env.haichi = haichi
		expect(s.terrain.kaita + s.terrain.kesita).toBe(0)
		expect(s.kukaku:FindFirstChild("Keshiki")).toBe(nil)
		s.env.iga4Chikei = nil
		expect(aru(Iga4Keshiki.run(s.env, "check"), "are not readable")).toBe(true)
	end
)

test(
	"段の倍率 0（DAN）でも置ける: 歩く面は平野の高さ、印の版に倍率が付く。chikei は地形だけ、remove は Keshiki を控えへ移して地形と印を消す",
	function()
		local s = sekai()
		local out = Iga4Keshiki.run(s.env, "chikei", 0)
		expect(aru(out, "STOP")).toBe(false)
		expect(aru(out, "dan 0\n")).toBe(true)
		expect(aru(out, "path slope max 0.00")).toBe(true)
		expect(s.kukaku:FindFirstChild("Keshiki")).toBe(nil)
		expect(s.terrain.attrs.Iga4KeshikiChikei).toBe(Iga4Chikei.versionOf(0))
		expect(s.terrain.attrs.Iga4KeshikiJotai).toBe("done")
		local kaita = s.terrain.kaita
		expect(kaita).toBe(kazu.chunks)
		Iga4Keshiki.run(s.env, "buhin", 0)
		local keshiki = s.kukaku:FindFirstChild("Keshiki")
		expect(keshiki:GetAttribute("Dan")).toBe(0)
		expect(s.terrain.kaita).toBe(kaita)
		-- 倍率 0 の竹束は、どれも平野の高さの近く（坂の上の行も。道の脇の山肌の裾に掛かる行は、その地面の上）
		local hira = Iga4Chikei.takasaOf(0)
		for _, model in keshiki:FindFirstChild(Iga4Keshiki.TAKEZABA):GetChildren() do
			local jimen = hira(model:GetAttribute("X"), model:GetAttribute("Z"))
			expect(jimen < Iga4Chikei.HEIYA + 8).toBe(true)
			for _, d in model:GetChildren() do
				expect(d.CFrame.Position.Y < jimen + 9).toBe(true)
			end
		end
		-- remove
		s.env.now = function()
			return "20261208-130000"
		end
		local kesita = s.terrain.kesita
		local removed = Iga4Keshiki.run(s.env, "remove", 0)
		expect(string.find(removed, "[\128-\255]") == nil).toBe(true)
		local hokan = s.serverStorage:FindFirstChild(Iga4Keshiki.HOKAN)
		expect(keshiki.Parent).toBe(hokan:FindFirstChild("20261208-130000"))
		expect(s.kukaku:FindFirstChild("Keshiki")).toBe(nil)
		expect(s.terrain.kesita - kesita).toBe(kesuKazu)
		expect(s.terrain.attrs.Iga4KeshikiChikei).toBe(nil)
		expect(s.terrain.attrs.Iga4KeshikiChikeiHani).toBe(nil)
		expect(s.terrain.attrs.Iga4KeshikiJotai).toBe(nil)
		expect(s.terrain.attrs.Iga1KeshikiChikei).toBe("2026-11-07.1")
		expect(s.terrain.attrs.Iga3KeshikiChikei).toBe("2026-12-06.1")
		expect(s.terrain.kesuHako).toEqual({ x0 = -1088, x1 = 1088, z0 = -13164, z1 = -10540 })
	end
)

test(
	"enkei は遠景だけを置き、同じ版なら何もしない。違う版は控えへ移す（消さない）。place も遠景を置く（#401）",
	function()
		local s = sekai()
		s.env.iga4Enkei = Iga4Enkei
		local out = Iga4Keshiki.run(s.env, "enkei")
		expect(aru(out, `placed Enkei {Iga4Enkei.VERSION}`)).toBe(true)
		local enkei = s.kukaku:FindFirstChild(Iga4Enkei.MODEL)
		expect(enkei ~= nil).toBe(true)
		expect(enkei:GetAttribute(Iga4Enkei.MARK)).toBe(Iga4Enkei.VERSION)
		local parts = 0
		for _, d in enkei:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		expect(parts).toBe(#Iga4Enkei.buhinOf(Iga4Chikei.defOf().takasa))
		expect(parts <= Iga4Enkei.BUHIN_MAX).toBe(true)
		-- 地形と Keshiki には触れない
		expect(s.terrain.kaita + s.terrain.kesita).toBe(0)
		expect(s.kukaku:FindFirstChild("Keshiki")).toBe(nil)
		-- 同じ版なら置き換えない
		local again = Iga4Keshiki.run(s.env, "enkei")
		expect(aru(again, `Enkei: already version {Iga4Enkei.VERSION}`)).toBe(true)
		expect(s.kukaku:FindFirstChild(Iga4Enkei.MODEL)).toBe(enkei)
		-- 違う版は控えへ
		enkei:SetAttribute(Iga4Enkei.MARK, "old")
		local kae = Iga4Keshiki.run(s.env, "enkei")
		expect(aru(kae, "moved the old Enkei to ServerStorage.Iga4KeshikiHokan.20261208-120000")).toBe(true)
		expect(enkei.Parent).toBe(s.serverStorage:FindFirstChild(Iga4Keshiki.HOKAN):FindFirstChild("20261208-120000"))
		-- 遠景の並びが読めなければ止める
		s.env.iga4Enkei = nil
		expect(aru(Iga4Keshiki.run(s.env, "enkei"), "STOP: Shared.Iga4Enkei is not readable")).toBe(true)
	end
)
