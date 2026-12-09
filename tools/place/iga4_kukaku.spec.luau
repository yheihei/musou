--!strict
-- 伊賀4 の区画を置く道具（iga4_kukaku.luau）の検査（#362 #399）。サーバーが作る灰箱の区画（KukakuService.tsukuruKariKukaku）と同じ
-- 床・外周の壁・範囲が組めること、拠点・門の座標が地図（docs/map/iga-4.md）と合い区画の内に収まること、ほかの区画と
-- ロビーに触れず前の状態を失わないこと、TAMESHI はテストプレイのサーバーでだけ通り、サーバーの灰箱を置き換えて目印を
-- 引き継ぐこと、建物（#423。Iga4Jin の部品の並び）が区画の下の Jin に組まれ、地形の塗った印の版と照らされることを確かめる。
-- Studio の確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local Haichi = require("../../src/shared/Haichi")
local Iga2ShinShiroKumitate = require("../../src/shared/Iga2ShinShiroKumitate")
local Iga4Chikei = require("../../src/shared/Iga4Chikei")
local Iga4Jin = require("../../src/shared/Iga4Jin")
local Kamon = require("../../src/shared/Kamon")
local Mejirushi = require("../../src/shared/Mejirushi")
local Iga4Kukaku = require("./iga4_kukaku")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

local haichi = Haichi.get("Iga4") :: Haichi.Haichi

type Sekai = { env: Iga4Kukaku.Env, workspace: any, stages: any, serverStorage: any, tags: { [any]: string } }

local function sekai(placeId: number?, isRunning: boolean?, isServer: boolean?): Sekai
	local workspace = Instance.new("Folder")
	local stages = Instance.new("Folder")
	stages.Name = "Stages"
	stages.Parent = workspace
	local serverStorage = Instance.new("Folder")
	local tags: { [any]: string } = {}
	local kai = 0
	local env: Iga4Kukaku.Env = {
		placeId = placeId or Iga4Kukaku.PLACE_ID,
		isRunning = isRunning == true,
		isServer = isServer ~= false,
		workspace = workspace,
		serverStorage = serverStorage,
		haichi = haichi,
		jin = Iga4Jin,
		kumitate = Iga2ShinShiroKumitate,
		chikei = Iga4Chikei,
		-- 地形が塗ってあるプレース（印の版は今の地形の版）
		chikeiShirushi = Iga4Chikei.versionOf(nil),
		mon = Config.Mon,
		mejirushi = Mejirushi,
		addTag = function(instance: any, tag: string)
			tags[instance] = tag
		end,
		-- 呼ぶたびに 1 秒進む時刻（控えのフォルダの名前が重ならない）
		now = function()
			kai += 1
			return string.format("20261208-0000%02d", kai)
		end,
	}
	return { env = env, workspace = workspace, stages = stages, serverStorage = serverStorage, tags = tags }
end

-- ほかの区画（範囲の目印つき）を置く。中心 (x, z)、大きさ sizeX × sizeZ
local function kukakuOku(s: Sekai, name: string, x: number, z: number, sizeX: number, sizeZ: number): any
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
	kukaku.Parent = s.stages
	return kukaku
end

-- 今のプレースと同じ並び: ロビー（原点）、伊賀2（中心 (0, -4500)、800 × 2000）、伊賀3（中心 (0, -8000)、800 × 1000）、
-- 試験用ステージ（中心 (-3000, 0)、800 × 800）
local function honmono(isRunning: boolean?): Sekai
	local s = sekai(nil, isRunning)
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	local yuka = Instance.new("Part")
	yuka.Size = Vector3.new(200, 4, 200)
	yuka.CFrame = CFrame.new(0, -2, 0)
	yuka.Parent = lobby
	lobby.Parent = s.workspace
	kukakuOku(s, "Iga2Shin", 0, -4500, 800, 2000)
	kukakuOku(s, "Iga3", 0, -8000, 800, 1000)
	kukakuOku(s, "Test", -3000, 0, 800, 800)
	return s
end

-- テストプレイのサーバーが作った灰箱の区画（印 KariKukaku）と、HaichiService が中に作った目印（拠点・出撃地点）を置く
local function kariOku(s: Sekai): any
	local zu = Iga4Kukaku.ZU
	local kukaku = kukakuOku(s, "Iga4", zu.chushin.x, zu.chushin.z, zu.sizeX, zu.sizeZ)
	kukaku:SetAttribute("KariKukaku", "Iga4")
	local folder = kukaku:FindFirstChild("Mejirushi")
	for _, name in { "Kyoten", "Tsunagari", "ShutsugekiChiten" } do
		local child = Instance.new("Folder")
		child.Name = name
		child.Parent = folder
	end
	return kukaku
end

local function aru(text: string, fragment: string): boolean
	return string.find(text, fragment, 1, true) ~= nil
end

test(
	"灰箱の区画と同じ値を持つ（KukakuService の床の厚み・色・範囲の高さ・灰箱の印の名前）",
	function()
		local source = testkit.readFile("src/server/Services/KukakuService.luau") :: string
		expect(aru(source, `local KARI_YUKA_ATSUMI = {Iga4Kukaku.YUKA_ATSUMI}\n`)).toBe(true)
		local y = Iga4Kukaku.YUKA_COLOR
		expect(aru(source, `local KARI_YUKA_COLOR = Color3.fromRGB({y[1]}, {y[2]}, {y[3]})`)).toBe(true)
		expect(aru(source, `local KARI_BOUNDS_TAKASA = {Iga4Kukaku.BOUNDS_TAKASA}\n`)).toBe(true)
		local b = Iga4Kukaku.BOUNDS_COLOR
		expect(aru(source, `local KARI_BOUNDS_COLOR = Color3.fromRGB({b[1]}, {b[2]}, {b[3]})`)).toBe(true)
		expect(aru(source, `local KARI_ATTRIBUTE = "{Iga4Kukaku.KARI_MARK}"\n`)).toBe(true)
	end
)

test(
	"地図の写し（ZU）は docs/map/iga-4.md の拠点 20・門 7 の表と同じで、配置の構成（Haichi の Iga4）とも合い、全部が区画の内。違えば置かずに止める",
	function()
		local zu = Iga4Kukaku.ZU
		local doc = testkit.readFile("docs/map/iga-4.md") :: string
		local gyo: { [string]: string } = {}
		for line in string.gmatch(doc, "[^\n]+") do
			local id = string.match(line, "^|[^|]*| `(%w+)` |")
			if id and not gyo[id] then
				gyo[id] = line
			end
		end
		local kyotenKazu, monKazu = 0, 0
		for id, item in zu.kyoten do
			kyotenKazu += 1
			-- | 拠点 | `ID` | 画面の名前 | 開始時の軍 | (x, z) | 大きさ | 案の図 |
			expect(gyo[id] ~= nil).toBe(true)
			if not aru(gyo[id], `| ({item.x}, {item.z}) | {item.sizeX} × {item.sizeZ} |`) then
				error(`地図の拠点 {id} の行が写しと違う: {gyo[id]}`)
			end
		end
		for id, item in zu.mon do
			monKazu += 1
			-- | 門 | `ID` | 種類 | (x, z) | 幅 | …
			expect(gyo[id] ~= nil).toBe(true)
			if not aru(gyo[id], `| ({item.x}, {item.z}) | {item.haba} |`) then
				error(`地図の門 {id} の行が写しと違う: {gyo[id]}`)
			end
		end
		expect({ kyotenKazu, monKazu }).toEqual({ 20, 7 })
		expect(aru(doc, "区画は 1000 × 1200")).toBe(true)
		expect(aru(doc, "区画の中心はワールドの (0, -11500)")).toBe(true)
		expect({ zu.chushin.x, zu.chushin.z, zu.sizeX, zu.sizeZ }).toEqual({ 0, -11500, 1000, 1200 })
		-- 構成と合い、区画の内
		expect(Iga4Kukaku.awaseOf(haichi)).toEqual({})
		expect(Iga4Kukaku.hamidashiOf(Config.Mon.Atsusa)).toEqual({})
		-- 壁を厚くすると、縁に近い物からはみ出す（南の縁から 40 の雨乞いの祭壇、南北の縁から 50 の両軍の本陣、東西の縁から
		-- 55 の両翼の山の拠点）
		expect(Iga4Kukaku.hamidashiOf(45)).toEqual({ "kyoten Saidan" })
		expect(Iga4Kukaku.hamidashiOf(58)).toEqual({
			"kyoten HigashiFumoto",
			"kyoten KohakuJin",
			"kyoten OneGuchi",
			"kyoten OneToride",
			"kyoten RengoJin",
			"kyoten Saidan",
			"kyoten SaikaHonjin",
		})
		-- 構成の拠点・門が動いていたら、違う所を返して止める
		local mejirushi = table.clone(haichi.shikenMejirushi :: Haichi.ShikenMejirushi)
		mejirushi.kyoten = table.clone(mejirushi.kyoten)
		mejirushi.kyoten.SaikaHonjin = { x = 0, z = -505, sizeX = 100, sizeZ = 100 }
		local mon = table.clone(mejirushi.mon :: { Haichi.MonIchi })
		mon[3] = table.clone(mon[3])
		mon[3].haba = 60
		mejirushi.mon = mon
		local zureta = table.clone(haichi)
		zureta.shikenMejirushi = mejirushi
		expect(Iga4Kukaku.awaseOf(zureta)).toEqual({
			"kyoten SaikaHonjin is (0, -505) 100 x 100 (map: (0, -500) 100 x 100)",
			"mon SakuMonNaka is (0, -40) haba 60 (map: (0, -40) haba 40)",
		})
		local s = sekai()
		s.env.haichi = zureta
		local out = Iga4Kukaku.run(s.env, "place", false)
		expect(aru(out, "STOP: coordinates differ from docs/map/iga-4.md: kyoten SaikaHonjin")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(nil)
		expect(Iga4Kukaku.awaseOf({})).toEqual({ "haichi has no shikenMejirushi" })
		-- 構成に無い拠点・門、地図に無い拠点・門も違いに出る
		local kaketa = table.clone(haichi)
		local kaketaMejirushi = table.clone(haichi.shikenMejirushi :: Haichi.ShikenMejirushi)
		kaketaMejirushi.kyoten = table.clone(kaketaMejirushi.kyoten)
		kaketaMejirushi.kyoten.Saidan = nil
		kaketaMejirushi.kyoten.Nazo = { x = 0, z = 0, sizeX = 10, sizeZ = 10 }
		local kaketaMon = table.clone(kaketaMejirushi.mon :: { Haichi.MonIchi })
		table.remove(kaketaMon, 7)
		kaketaMejirushi.mon = kaketaMon
		kaketa.shikenMejirushi = kaketaMejirushi
		expect(Iga4Kukaku.awaseOf(kaketa)).toEqual({
			"kyoten Nazo is not in the map",
			"kyoten Saidan is not in haichi",
			"mon HonjinKido is not in haichi",
		})
	end
)

test(
	"check は何も変えず、部品数・区画・座標の突き合わせ・ほかの区画との間を出す。返す文字は ASCII だけ",
	function()
		local s = honmono()
		local out = Iga4Kukaku.run(s.env, "check", false)
		local lines = string.split(out, "\n")
		-- 建物の行（#423）: 合計・版・上限・まとまり・明かり・炎・所属で替える印・紋の面と、拠点ごと・門ごと・壁ごとの数、屋根の下
		local kosei = Iga4Jin.koseiOf(haichi)
		local kazu = Iga4Jin.kazuOf(Iga4Jin.buhinOf(kosei))
		local uchiwake = Iga4Jin.uchiwakeOf(kosei)
		local kyotenWa, monWa, kabeWa = 0, 0, 0
		for _, n in uchiwake.kyoten do
			kyotenWa += n
		end
		for _, n in uchiwake.mon do
			monWa += n
		end
		for _, n in uchiwake.kabe do
			kabeWa += n
		end
		expect(kyotenWa + monWa + kabeWa).toBe(kazu.buhin)
		expect(#lines).toBe(9)
		expect(lines[1]).toBe(`[Iga4Kukaku] version {Iga4Kukaku.VERSION} MODE check`)
		expect(lines[2]).toBe(
			"floor 1, outer walls 4, bounds 1, kukaku 1000 x 1200 center (0, -11500), kyoten 20 mon 7 match docs/map/iga-4.md and are inside, nearest Iga3 2400 (need 1024)"
		)
		expect(aru(lines[3], `jin {kazu.buhin} parts (version {Iga4Jin.VERSION}, max {Iga4Jin.BUHIN_MAX}; models `)).toBe(
			true
		)
		expect(aru(lines[3], `lights {kazu.akari}, fires {kazu.honoo}, kyoten-colored `)).toBe(true)
		expect(aru(lines[3], `heights of terrain {Iga4Chikei.VERSION} (terrain mark matches)`)).toBe(true)
		expect(aru(lines[4], `jin kyoten {kyotenWa}: Emakigura={uchiwake.kyoten.Emakigura} `)).toBe(true)
		expect(aru(lines[4], ` Yagura={uchiwake.kyoten.Yagura}`)).toBe(true)
		expect(aru(lines[5], `jin mon {monWa}: HigashiMon={uchiwake.mon.HigashiMon} `)).toBe(true)
		expect(aru(lines[6], `jin kabe {kabeWa}: HigashiMon={uchiwake.kabe.HigashiMon} `)).toBe(true)
		expect(aru(lines[7], "jin yane-shita Yagura: center (")).toBe(true)
		expect(aru(lines[8], "jin yane-shita Yagura: center (")).toBe(true)
		expect(lines[9]).toBe("checked only (nothing changed)")
		expect(string.match(out, "[\128-\255]")).toBe(nil)
		expect(s.stages:FindFirstChild("Iga4")).toBe(nil)
		expect(#s.serverStorage:GetChildren()).toBe(0)
		expect(#s.stages:GetChildren()).toBe(3)
		-- 比べる区画もロビーも無いプレース（検査の空の世界）でも通る
		expect(aru(Iga4Kukaku.run(sekai().env, "check", false), "nearest none")).toBe(true)
	end
)

test(
	"ほかの区画・ロビーとの間は、範囲の目印とロビーの部品から測る。1024 より近ければ置かずに止める",
	function()
		local s = honmono()
		local zu = Iga4Kukaku.ZU
		-- 伊賀4 は z -12100〜-10900。伊賀3 の北の縁 z -8500 まで 2400、伊賀2 の北の縁 z -5500 まで 5400、ロビー（±100）まで 10800
		expect({ Iga4Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Iga3", 2400 })
		s.stages:FindFirstChild("Iga3"):Destroy()
		expect({ Iga4Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Iga2Shin", 5400 })
		s.stages:FindFirstChild("Iga2Shin"):Destroy()
		s.stages:FindFirstChild("Test"):Destroy()
		expect({ Iga4Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Lobby", 10800 })
		-- 自分（前に置いた Iga4）は数えない
		kukakuOku(s, "Iga4", 0, -11500, 1000, 1200):SetAttribute(Iga4Kukaku.MARK, "mae")
		expect({ Iga4Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Lobby", 10800 })
		-- ほかの区画の地形（Terrain の塗った印ごとの範囲。#370）も数える。伊賀3 の地形（z -9472〜-6592）は南へ 1428
		local Chikei = require("../../src/shared/Chikei")
		s.env.chikeiHani = (
			Chikei.haniListOf({
				Iga1KeshikiChikei = "2026-11-07.1",
				Iga3KeshikiChikei = "v",
				Iga3KeshikiChikeiHani = "-960,960,-9472,-6592",
			})
		)
		expect({ Iga4Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Iga3KeshikiChikei", 1428 })
		s.env.chikeiFumei = { "NazoChikei" }
		expect(aru(Iga4Kukaku.run(s.env, "check", false), "STOP: terrain marks with unknown range: NazoChikei")).toBe(
			true
		)
		s.env.chikeiHani, s.env.chikeiFumei = nil, nil
		-- 近すぎる区画（南へ 600 の所に別の区画）があれば止める
		kukakuOku(s, "Chikai", 0, -9800, 800, 1000)
		local out = Iga4Kukaku.run(s.env, "place", false)
		expect(aru(out, "STOP: Chikai is 600 away (need 1024 or more)")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4"):GetAttribute(Iga4Kukaku.MARK)).toBe("mae")
	end
)

test(
	"区画は床・外周の壁 4 枚・範囲の目印を持ち、灰箱の区画と同じ大きさと位置。ほかの区画とロビーには触れない",
	function()
		local s = honmono()
		local iga3 = s.stages:FindFirstChild("Iga3")
		local lobby = s.workspace:FindFirstChild("Lobby")
		local out = Iga4Kukaku.run(s.env, "place", false)
		expect(aru(out, "placed Workspace.Stages.Iga4")).toBe(true)
		expect(string.match(out, "[\128-\255]")).toBe(nil)
		expect(s.stages:FindFirstChild("Iga3")).toBe(iga3)
		expect(#iga3:GetDescendants()).toBe(2)
		expect(s.workspace:FindFirstChild("Lobby")).toBe(lobby)
		expect(#lobby:GetDescendants()).toBe(1)
		expect(#s.stages:GetChildren()).toBe(4)
		expect(#s.serverStorage:GetChildren()).toBe(0)
		local kukaku = s.stages:FindFirstChild("Iga4") :: any
		expect(kukaku:GetAttribute(Iga4Kukaku.MARK)).toBe(Iga4Kukaku.VERSION)
		expect(kukaku:GetAttribute("KariKukaku")).toBe(nil)
		-- 床・外周の壁 4 枚・目印のフォルダ・建物（Jin）
		expect(#kukaku:GetChildren()).toBe(7)
		-- 床: 1000 × 4 × 1200、上の面が 0、区画の中心 (0, -11500)
		local yuka = kukaku:FindFirstChild("Floor") :: any
		expect({ yuka.Size.X, yuka.Size.Y, yuka.Size.Z }).toEqual({ 1000, 4, 1200 })
		local p = yuka.CFrame.Position
		expect({ p.X, p.Y, p.Z }).toEqual({ 0, -2, -11500 })
		expect(yuka.Anchored).toBe(true)
		expect(yuka.CanCollide).toBe(true)
		-- 外周の壁: 門の壁と同じ高さ・厚みで、床の縁の内側
		for _, name in { "SotoKabeKita", "SotoKabeMinami", "SotoKabeHigashi", "SotoKabeNishi" } do
			local part = kukaku:FindFirstChild(name) :: any
			expect(part ~= nil).toBe(true)
			expect(part.Size.Y).toBe(Config.Mon.Takasa)
			expect(math.min(part.Size.X, part.Size.Z)).toBe(Config.Mon.Atsusa)
			expect(math.max(part.Size.X, part.Size.Z)).toBe(if part.Size.X > part.Size.Z then 1000 else 1200)
			expect(part.CFrame.Position.Y).toBe(Config.Mon.Takasa / 2)
			expect(math.abs(part.CFrame.Position.X) <= 500 and math.abs(part.CFrame.Position.Z + 11500) <= 600).toBe(
				true
			)
			expect(part.Anchored).toBe(true)
			expect(part.CanCollide).toBe(true)
		end
		-- 範囲の目印: タグつきで、当たらない。編集中のプレースでは薄く見える
		local bounds = kukaku:FindFirstChild("Mejirushi"):FindFirstChild("Bounds") :: any
		expect({ bounds.Size.X, bounds.Size.Y, bounds.Size.Z }).toEqual({ 1000, 100, 1200 })
		expect({ bounds.CFrame.Position.X, bounds.CFrame.Position.Y, bounds.CFrame.Position.Z }).toEqual({
			0,
			25,
			-11500,
		})
		expect(s.tags[bounds]).toBe("Mejirushi")
		expect(bounds.CanCollide).toBe(false)
		expect(bounds.CanQuery).toBe(false)
		expect(math.abs(bounds.Transparency - 0.9) < 1e-6).toBe(true)
		-- 拠点・つながり・出撃地点の目印は置かない（コードが構成から作る）
		expect(#kukaku:FindFirstChild("Mejirushi"):GetChildren()).toBe(1)
	end
)

test(
	"違うプレース・テストプレイ中・TAMESHI の取り違え・知らない MODE・読めない構成では止まる",
	function()
		expect(aru(Iga4Kukaku.run(sekai(nil, true).env, "place", false), "STOP: playtest is running")).toBe(true)
		expect(aru(Iga4Kukaku.run(sekai(1).env, "place", false), "STOP: place id is 1")).toBe(true)
		expect(aru(Iga4Kukaku.run(sekai().env, "okosu", false), "STOP: MODE is okosu")).toBe(true)
		-- TAMESHI のまま編集中のプレースで流すと止まる（置くと保存される）。テストプレイのクライアントでも止まる
		for _, mode in { "check", "place", "remove" } do
			local edit = sekai()
			expect(aru(Iga4Kukaku.run(edit.env, mode, true), "STOP: TAMESHI is true but this is Edit")).toBe(true)
			expect(#edit.stages:GetChildren()).toBe(0)
			local client = sekai(nil, true, false)
			expect(aru(Iga4Kukaku.run(client.env, mode, true), "STOP: TAMESHI must run on the playtest server")).toBe(
				true
			)
			expect(#client.stages:GetChildren()).toBe(0)
		end
		local nashi = sekai()
		nashi.stages:Destroy()
		expect(aru(Iga4Kukaku.run(nashi.env, "place", false), "STOP: Workspace.Stages not found")).toBe(true)
		local yomenai = sekai()
		yomenai.env.haichi = nil
		expect(aru(Iga4Kukaku.run(yomenai.env, "place", false), "STOP: Haichi Iga4")).toBe(true)
		local config = sekai()
		config.env.mon = nil
		expect(aru(Iga4Kukaku.run(config.env, "place", false), "STOP: Shared.Mejirushi or Shared.Config")).toBe(true)
	end
)

test(
	"印の無い区画は上書きせず、置き直しは前の区画を ServerStorage へ移す。外すと区画が無くなる（消さない）",
	function()
		local s = sekai()
		local te = Instance.new("Folder")
		te.Name = "Iga4"
		te.Parent = s.stages
		expect(aru(Iga4Kukaku.run(s.env, "place", false), "has no mark of this tool")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(te)
		expect(aru(Iga4Kukaku.run(s.env, "remove", false), "has no mark of this tool")).toBe(true)
		te:Destroy()
		expect(aru(Iga4Kukaku.run(s.env, "remove", false), "is not placed (nothing changed)")).toBe(true)
		Iga4Kukaku.run(s.env, "place", false)
		local first = s.stages:FindFirstChild("Iga4")
		local again = Iga4Kukaku.run(s.env, "place", false)
		expect(aru(again, `current: version {Iga4Kukaku.VERSION}`)).toBe(true)
		expect(aru(again, "previous kukaku moved to ServerStorage.Iga4KukakuHokan.20261208-")).toBe(true)
		-- 編集中のプレースでは、目印を引き継がない（コードが構成から作る）
		expect(aru(again, "carried over")).toBe(false)
		local second = s.stages:FindFirstChild("Iga4")
		expect(second ~= nil and second ~= first).toBe(true)
		local hokan = s.serverStorage:FindFirstChild(Iga4Kukaku.HOKAN) :: any
		expect(first.Parent.Parent).toBe(hokan)
		local kazu = 0
		for _, child in s.stages:GetChildren() do
			if child.Name == "Iga4" then
				kazu += 1
			end
		end
		expect(kazu).toBe(1)
		local removed = Iga4Kukaku.run(s.env, "remove", false)
		expect(aru(removed, "moved Iga4 to ServerStorage.Iga4KukakuHokan.")).toBe(true)
		expect(aru(removed, "the server makes its own kukaku again from the next playtest")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(nil)
		expect(second.Parent.Parent).toBe(hokan)
		-- 編集中のプレースにサーバーの灰箱の印が付いた区画があっても（あるはずは無い）、TAMESHI でなければ上書きしない
		local kari = kariOku(s)
		expect(aru(Iga4Kukaku.run(s.env, "place", false), "has no mark of this tool")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(kari)
	end
)

test(
	"TAMESHI: テストプレイのサーバーで、サーバーが作った灰箱の区画をこの道具の区画に置き換え、中の目印を引き継ぐ。プレース ID は問わない。remove は灰箱を戻す",
	function()
		local s = honmono(true)
		s.env.placeId = 0
		local kari = kariOku(s)
		-- check は何も変えない
		local check = Iga4Kukaku.run(s.env, "check", true)
		expect(aru(check, "MODE check TAMESHI")).toBe(true)
		expect(aru(check, "current: server-made kukaku (KariKukaku)")).toBe(true)
		expect(aru(check, "checked only (nothing changed)")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(kari)
		expect(#s.serverStorage:GetChildren()).toBe(0)
		-- place: 灰箱は控えへ、道具の区画が置かれ、拠点・つながり・出撃地点の目印が新しい区画へ移る
		local out = Iga4Kukaku.run(s.env, "place", true)
		expect(aru(out, "placed Workspace.Stages.Iga4")).toBe(true)
		expect(aru(out, "mejirushi carried over: 3 (or rebuild with DebugCommand PlaceShikenMejirushi Iga4)")).toBe(
			true
		)
		expect(string.match(out, "[\128-\255]")).toBe(nil)
		local oita = s.stages:FindFirstChild("Iga4") :: any
		expect(oita ~= kari).toBe(true)
		expect(oita:GetAttribute(Iga4Kukaku.MARK)).toBe(Iga4Kukaku.VERSION)
		local folder = oita:FindFirstChild("Mejirushi") :: any
		for _, name in { "Bounds", "Kyoten", "Tsunagari", "ShutsugekiChiten" } do
			expect(folder:FindFirstChild(name) ~= nil).toBe(true)
		end
		expect(#folder:GetChildren()).toBe(4)
		-- テストプレイの中の範囲の目印は、サーバーの目印と同じく見えない
		expect(folder:FindFirstChild("Bounds").Transparency).toBe(1)
		expect(s.tags[folder:FindFirstChild("Bounds")]).toBe("Mejirushi")
		local hokan = s.serverStorage:FindFirstChild(Iga4Kukaku.HOKAN) :: any
		expect(kari.Parent.Parent).toBe(hokan)
		expect(#kari:FindFirstChild("Mejirushi"):GetChildren()).toBe(1)
		-- ほかの区画には触れない
		expect(#s.stages:GetChildren()).toBe(4)
		-- remove: 道具の区画を控えへ移し、灰箱と目印を戻す
		local removed = Iga4Kukaku.run(s.env, "remove", true)
		expect(aru(removed, "restored the server-made kukaku (mejirushi carried over: 3)")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(kari)
		expect(#kari:FindFirstChild("Mejirushi"):GetChildren()).toBe(4)
		expect(oita.Parent.Parent).toBe(hokan)
		-- 灰箱だけの時の remove は何も変えない
		expect(aru(Iga4Kukaku.run(s.env, "remove", true), "is not placed (nothing changed)")).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(kari)
	end
)

test(
	"置き直しは、前の区画の Keshiki と遠景 Enkei（地形と林の道具が置いた物）を新しい区画へ移す。置き換えで失敗したら前の区画へ戻す",
	function()
		expect(Iga4Kukaku.HIKITSUGU).toEqual({ "Keshiki", "Enkei" })
		local s = sekai()
		Iga4Kukaku.run(s.env, "place", false)
		local first = s.stages:FindFirstChild("Iga4") :: any
		local keshiki = Instance.new("Folder")
		keshiki.Name = "Keshiki"
		keshiki.Parent = first
		local enkei = Instance.new("Model")
		enkei.Name = "Enkei"
		enkei.Parent = first
		s.env.hook = function(name: string)
			if name == "afterParent" then
				error("fail on purpose", 0)
			end
		end
		expect(string.find(Iga4Kukaku.run(s.env, "place", false), "failed while replacing, restored", 1, true) ~= nil).toBe(
			true
		)
		expect(s.stages:FindFirstChild("Iga4")).toBe(first)
		expect(keshiki.Parent).toBe(first)
		expect(enkei.Parent).toBe(first)
		s.env.hook = nil
		local again = Iga4Kukaku.run(s.env, "place", false)
		for _, name in { "Keshiki", "Enkei" } do
			expect(aru(again, `{name} of the previous kukaku carried over to the new one`)).toBe(true)
		end
		local second = s.stages:FindFirstChild("Iga4")
		expect(second ~= first).toBe(true)
		expect(keshiki.Parent).toBe(second)
		expect(enkei.Parent).toBe(second)
		expect(first:FindFirstChild("Keshiki")).toBe(nil)
		expect(first:FindFirstChild("Enkei")).toBe(nil)
	end
)

test("置き換えの途中で失敗したら、前の区画を元の場所へ戻す", function()
	local s = sekai()
	Iga4Kukaku.run(s.env, "place", false)
	local first = s.stages:FindFirstChild("Iga4")
	s.env.hook = function(name: string)
		if name == "afterBackup" then
			error("waza to", 0)
		end
	end
	local out = Iga4Kukaku.run(s.env, "place", false)
	expect(aru(out, "STOP: failed while replacing, restored: waza to")).toBe(true)
	expect(s.stages:FindFirstChild("Iga4")).toBe(first)
	expect(s.serverStorage:FindFirstChild(Iga4Kukaku.HOKAN)).toBe(nil)
end)

test(
	"伊賀2・伊賀3 の区画の道具と名前がぶつからない（区画・印・控えのフォルダが別。同じプレースで流せる）。流す人が変える値の既定は check で、TAMESHI は切",
	function()
		local Iga2ShinKukaku = require("./iga2shin_kukaku")
		local Iga3Kukaku = require("./iga3_kukaku")
		for _, hoka in { Iga2ShinKukaku :: any, Iga3Kukaku } do
			expect(Iga4Kukaku.PLACE_ID).toBe(hoka.PLACE_ID)
			expect(Iga4Kukaku.STAGE ~= hoka.STAGE).toBe(true)
			expect(Iga4Kukaku.MARK ~= hoka.MARK).toBe(true)
			expect(Iga4Kukaku.HOKAN ~= hoka.HOKAN).toBe(true)
		end
		local source = testkit.readFile("tools/place/iga4_kukaku.luau") :: string
		expect(aru(source, 'local MODE: "place" | "check" | "remove" = "check"\n')).toBe(true)
		expect(aru(source, "local TAMESHI = false\n")).toBe(true)
	end
)

test(
	"建物（#423）は区画の下の Jin に、部品の並び（Iga4Jin）のとおりに組まれる。どれも見た目だけで、版・数・地形の版の Attribute を持つ",
	function()
		local s = honmono()
		Iga4Kukaku.run(s.env, "place", false)
		local kukaku = s.stages:FindFirstChild("Iga4") :: any
		local jin = kukaku:FindFirstChild(Iga4Jin.FOLDER) :: any
		expect(jin ~= nil).toBe(true)
		local list = Iga4Jin.buhinOf(Iga4Jin.koseiOf(haichi))
		expect(jin:GetAttribute(Iga4Jin.MARK)).toBe(Iga4Jin.VERSION)
		expect(jin:GetAttribute("Kazu")).toBe(#list)
		expect(jin:GetAttribute("Chikei")).toBe(Iga4Chikei.VERSION)
		local kazu = Iga4Jin.kazuOf(list)
		expect(jin:GetAttribute("Akari")).toBe(kazu.akari)
		expect(jin:GetAttribute("Honoo")).toBe(kazu.honoo)
		-- まとまり（Model）ごとに部品が入り、全部品が見た目だけ
		local parts, iro, yaneShita, saika = 0, 0, 0, 0
		for _, model in jin:GetChildren() do
			expect(model.ClassName).toBe("Model")
			for _, part in model:GetChildren() do
				parts += 1
				expect(part.Anchored).toBe(true)
				expect(part.CanCollide).toBe(false)
				expect(part.CanTouch).toBe(false)
				expect(part.CanQuery).toBe(false)
				if part:GetAttribute(Mejirushi.KYOTEN_IRO_KYOTEN) ~= nil then
					iro += 1
				end
				if string.match(part.Name, "^YaneShita%d*$") then
					yaneShita += 1
					expect(part.Transparency).toBe(1)
					expect(part.CastShadow).toBe(false)
				end
				for _, men in part:GetChildren() do
					-- 替えない紋の面（クラン Saika）は、画像の行ができるまで空
					if men.Name == Kamon.MEN and part:GetAttribute(Mejirushi.KYOTEN_IRO_KYOTEN) == nil then
						saika += 1
					end
				end
			end
		end
		expect(parts).toBe(#list)
		expect(iro > 0).toBe(true)
		expect(saika > 0).toBe(true)
		expect(yaneShita).toBe(#Iga4Jin.yaneShitaOf(Iga4Jin.koseiOf(haichi)))
		-- 位置は区画の中心 (0, -11500) からで、高さは床の上の面から（部品の並びの y そのまま）
		local saisho = list[1]
		local part = jin:FindFirstChild(saisho.group):FindFirstChild(saisho.name) :: any
		local p = part.CFrame.Position
		expect(math.abs(p.X - saisho.x) < 1e-3).toBe(true)
		expect(math.abs(p.Y - saisho.y) < 1e-3).toBe(true)
		expect(math.abs(p.Z - (-11500 + saisho.z)) < 1e-3).toBe(true)
		-- 雑賀の本陣の大櫓だけ、遠くからも見せる（Persistent）
		local tooku = 0
		for _, model in jin:GetChildren() do
			if model.ModelStreamingMode == roblox.Enum.ModelStreamingMode.Persistent then
				tooku += 1
				expect(model.Name).toBe("OyaguraSaikaHonjin")
			end
		end
		expect(tooku).toBe(1)
	end
)

test(
	"地形の塗った印の版が、建物の読んだ高さの版と違えば置かずに止める。印が無ければ WARN を出して置く。DAN は地形の道具と同じ値",
	function()
		-- 前の版の地形が塗ってある
		local s = honmono()
		s.env.chikeiShirushi = "2026-12-08.1"
		local out = Iga4Kukaku.run(s.env, "place", false)
		expect(
			aru(
				out,
				`STOP: terrain mark Iga4KeshikiChikei is 2026-12-08.1 but jin reads heights of {Iga4Chikei.VERSION}`
			)
		).toBe(true)
		expect(s.stages:FindFirstChild("Iga4")).toBe(nil)
		-- 地形がまだ無い（地形の道具は区画を先に確かめる）
		s.env.chikeiShirushi = nil
		out = Iga4Kukaku.run(s.env, "place", false)
		expect(aru(out, "WARN: no terrain mark Iga4KeshikiChikei")).toBe(true)
		expect(aru(out, "placed Workspace.Stages.Iga4")).toBe(true)
		expect(string.match(out, "[\128-\255]")).toBe(nil)
		-- 段の倍率 0 の地形（歩く面が全部平野の高さ）: 印は「版-dan0」。DAN を渡さないと止まり、渡すと平野の高さで組む
		local t = honmono()
		t.env.chikeiShirushi = Iga4Chikei.versionOf(0)
		expect(aru(Iga4Kukaku.run(t.env, "place", false), "STOP: terrain mark")).toBe(true)
		out = Iga4Kukaku.run(t.env, "place", false, 0)
		expect(aru(out, " DAN 0")).toBe(true)
		expect(aru(out, "placed Workspace.Stages.Iga4")).toBe(true)
		local jin = t.stages:FindFirstChild("Iga4"):FindFirstChild(Iga4Jin.FOLDER) :: any
		expect(jin:GetAttribute("Chikei")).toBe(Iga4Chikei.versionOf(0))
		-- 絵巻蔵（段の倍率 1 では高さ 95）の建物も、平野の高さ（4）の近くに立つ
		local takai = -math.huge
		for _, part in jin:FindFirstChild("JinEmakigura"):GetChildren() do
			takai = math.max(takai, part.CFrame.Position.Y)
		end
		expect(takai < Iga4Chikei.HEIYA + 40).toBe(true)
	end
)

test("建物の部品の表か組み立てが読めなければ止まる", function()
	local s = honmono()
	s.env.jin = nil
	expect(aru(Iga4Kukaku.run(s.env, "check", false), "STOP: Shared.Iga4Jin")).toBe(true)
	local t = honmono()
	t.env.chikei = nil
	expect(aru(Iga4Kukaku.run(t.env, "place", false), "STOP: Shared.Iga4Jin")).toBe(true)
	expect(t.stages:FindFirstChild("Iga4")).toBe(nil)
end)
