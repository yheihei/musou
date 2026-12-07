--!strict
-- 伊賀3 の区画をプレースへ置く道具（iga3_kukaku.luau）の検査（#240）。サーバーが作っていた灰箱の区画
-- （KukakuService.tsukuruKariKukaku）と同じ床・外周の壁・範囲が組めること、甲賀の城の見た目が共有の部品の並びのとおりで
-- 見た目だけであること、拠点・門の座標が地図（docs/map/iga-3.md）と合うこと、ほかの区画とロビーに触れず前の状態を
-- 失わないことを確かめる。Studio の見た目の確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local Haichi = require("../../src/shared/Haichi")
local Iga2ShinShiroKumitate = require("../../src/shared/Iga2ShinShiroKumitate")
local Iga3Enkei = require("../../src/shared/Iga3Enkei")
local Iga3Shiro = require("../../src/shared/Iga3Shiro")
local Kamon = require("../../src/shared/Kamon")
local Mejirushi = require("../../src/shared/Mejirushi")
local Iga3Kukaku = require("./iga3_kukaku")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

local haichi = Haichi.get("Iga3") :: Haichi.Haichi

type Sekai = { env: Iga3Kukaku.Env, workspace: any, stages: any, serverStorage: any, tags: { [any]: string } }

local function sekai(placeId: number?, isRunning: boolean?): Sekai
	local workspace = Instance.new("Folder")
	local stages = Instance.new("Folder")
	stages.Name = "Stages"
	stages.Parent = workspace
	local serverStorage = Instance.new("Folder")
	local tags: { [any]: string } = {}
	local env: Iga3Kukaku.Env = {
		placeId = placeId or Iga3Kukaku.PLACE_ID,
		isRunning = isRunning == true,
		workspace = workspace,
		serverStorage = serverStorage,
		shiro = Iga3Shiro,
		kumitate = Iga2ShinShiroKumitate,
		enkei = Iga3Enkei,
		haichi = haichi,
		mon = Config.Mon,
		mejirushi = Mejirushi,
		addTag = function(instance: any, tag: string)
			tags[instance] = tag
		end,
		now = function()
			return "20261204-000000"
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

-- 今のプレースと同じ並び: ロビー（原点）、伊賀2（中心 (0, -4500)、800 × 2000）、試験用ステージ（中心 (-3000, 0)、800 × 800）
local function honmono(): Sekai
	local s = sekai()
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	local yuka = Instance.new("Part")
	yuka.Size = Vector3.new(200, 4, 200)
	yuka.CFrame = CFrame.new(0, -2, 0)
	yuka.Parent = lobby
	lobby.Parent = s.workspace
	kukakuOku(s, "Iga2Shin", 0, -4500, 800, 2000)
	kukakuOku(s, "Test", -3000, 0, 800, 800)
	return s
end

local function aru(text: string, fragment: string): boolean
	return string.find(text, fragment, 1, true) ~= nil
end

test("灰箱の区画と同じ値を持つ（KukakuService の床の厚み・色・範囲の高さ）", function()
	local source = testkit.readFile("src/server/Services/KukakuService.luau") :: string
	expect(aru(source, `local KARI_YUKA_ATSUMI = {Iga3Kukaku.YUKA_ATSUMI}\n`)).toBe(true)
	local y = Iga3Kukaku.YUKA_COLOR
	expect(aru(source, `local KARI_YUKA_COLOR = Color3.fromRGB({y[1]}, {y[2]}, {y[3]})`)).toBe(true)
	expect(aru(source, `local KARI_BOUNDS_TAKASA = {Iga3Kukaku.BOUNDS_TAKASA}\n`)).toBe(true)
	local b = Iga3Kukaku.BOUNDS_COLOR
	expect(aru(source, `local KARI_BOUNDS_COLOR = Color3.fromRGB({b[1]}, {b[2]}, {b[3]})`)).toBe(true)
end)

test(
	"地図の写し（ZU）は docs/map/iga-3.md の拠点 14・門 5 の表と同じで、配置の構成（Haichi の Iga3）とも合う。違えば置かずに止める",
	function()
		local zu = Iga3Kukaku.ZU
		local doc = testkit.readFile("docs/map/iga-3.md") :: string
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
			-- | 拠点 | `ID` | 開始時の軍 | 図 | (x, z) | 大きさ |
			expect(gyo[id] ~= nil).toBe(true)
			if not aru(gyo[id], `| ({item.x}, {item.z}) | {item.sizeX} × {item.sizeZ} |`) then
				error(`地図の拠点 {id} の行が写しと違う: {gyo[id]}`)
			end
		end
		for id, item in zu.mon do
			monKazu += 1
			-- | 門 | `ID` | 図 | (x, z) | 幅 | …
			expect(gyo[id] ~= nil).toBe(true)
			if not aru(gyo[id], `| ({item.x}, {item.z}) | {item.haba} |`) then
				error(`地図の門 {id} の行が写しと違う: {gyo[id]}`)
			end
		end
		expect({ kyotenKazu, monKazu }).toEqual({ 14, 5 })
		expect(aru(doc, "区画は 800 × 1000")).toBe(true)
		expect(aru(doc, "区画の中心はワールドの (0, -8000)")).toBe(true)
		expect({ zu.chushin.x, zu.chushin.z, zu.sizeX, zu.sizeZ }).toEqual({ 0, -8000, 800, 1000 })
		-- 構成と合う
		expect(Iga3Kukaku.awaseOf(haichi)).toEqual({})
		-- 構成の拠点か門が動いていたら、違う所を返して止める
		local mejirushi = table.clone(haichi.shikenMejirushi :: Haichi.ShikenMejirushi)
		mejirushi.kyoten = table.clone(mejirushi.kyoten)
		mejirushi.kyoten.Honmaru = { x = 0, z = -360, sizeX = 90, sizeZ = 90 }
		local mon = table.clone(mejirushi.mon :: { Haichi.MonIchi })
		mon[2] = table.clone(mon[2])
		mon[2].x = 10
		mejirushi.mon = mon
		local zureta = table.clone(haichi)
		zureta.shikenMejirushi = mejirushi
		expect(Iga3Kukaku.awaseOf(zureta)).toEqual({
			"拠点 Honmaru が (0, -360) 90 × 90（地図は (0, -355) 90 × 90）",
			"門 OteMon が (10, 65) 幅 40（地図は (0, 65) 幅 40）",
		})
		local s = sekai()
		s.env.haichi = zureta
		local out = Iga3Kukaku.run(s.env, "place")
		expect(aru(out, "止めた: 拠点・門の座標が docs/map/iga-3.md と合わない: 拠点 Honmaru")).toBe(
			true
		)
		expect(s.stages:FindFirstChild("Iga3")).toBe(nil)
		expect(Iga3Kukaku.awaseOf({})).toEqual({ "配置の構成に shikenMejirushi が無い" })
	end
)

test(
	"check は何も変えず、部品数・区画・拠点と門の座標の突き合わせ・ほかの区画との間を 1 行で出す",
	function()
		local s = honmono()
		local out = Iga3Kukaku.run(s.env, "check")
		local list = Iga3Shiro.buhinOf(Iga3Shiro.koseiOf(haichi) :: Iga3Shiro.Kosei)
		local lines = string.split(out, "\n")
		-- 貼る画像（#373）は、Config の ShiroHari 節の ID が 0 より大きい画像の面の数（ID を書く前は 0）
		local hari = 0
		for _, buhin in list do
			for _, item in buhin.hari or {} do
				if ((Config.ShiroHari :: { [string]: number })[item.gazo] or 0) > 0 then
					hari += #item.men
				end
			end
		end
		expect(#lines).toBe(4)
		expect(lines[1]).toBe(`[Iga3Kukaku] 版 {Iga3Kukaku.VERSION}、MODE check`)
		expect(lines[2]).toBe(
			`床 1、外周の壁 4、範囲 1、城の見た目 {#list}（版 {Iga3Shiro.VERSION}、まとまり 335、明かり 44、炎 24、煙 0、所属で替える印 119、紋の面 180、貼る画像 {hari}）、区画 800 × 1000・中心 (0, -8000)、拠点 14・門 5 の座標は docs/map/iga-3.md と合う、ほかの区画とロビーまで 1024 以上（いちばん近い Iga2Shin まで 2000）`
		)
		-- 拠点の陣の飾り 212（まとまり 14）を足した（#351。前は 1372・まとまり 134）。陣・道・曲輪・本丸の小物 1992
		-- （まとまり 121）を足した（#347。前は 1584・まとまり 148・明かり 38・炎 20）
		-- 罠の地域にかかる拠点の飾り 87（まとまり 3）を足した（#373。前は 3576・まとまり 269）。貼る画像は Config の ShiroHari 節の
		-- ID が 0 の間は 0
		-- 戦場に刺さった矢・刀・槍 292（まとまり 63）を足した（#374）
		-- 罠の地域の飾りを床を覆う巣と柵の巣の増しで 123 にした（2026-12-06.5。前は 87 で 3955）
		-- 中の櫓台（管狐の部隊の持ち場）の床の巣を外し、垂れ糸を 1 つ足して 124（2026-12-07.1）
		expect(#list).toBe(3992)
		-- 遠景（#350）の 1 行: 数・版・Model の名前・読み込み方・置く範囲・ほかの区画との間（遠景を包む箱から測る）
		expect(lines[3]).toBe(
			"遠景 48（版 2026-12-06.2、Model Enkei、読み込み Persistent、区画の中心から x -583〜583・z -259〜285、いちばん近い Iga2Shin まで 2215）"
		)
		expect(lines[4]).toBe("確かめただけ（何も変えていない）")
		expect(s.stages:FindFirstChild("Iga3")).toBe(nil)
		expect(#s.serverStorage:GetChildren()).toBe(0)
		expect(#s.stages:GetChildren()).toBe(2)
		-- 比べる区画もロビーも無いプレース（検査の空の世界）でも通る
		expect(aru(Iga3Kukaku.run(sekai().env, "check"), "（比べる区画なし）")).toBe(true)
	end
)

test(
	"ほかの区画・ロビーとの間は、範囲の目印とロビーの部品から測る。1024 より近ければ置かずに止める",
	function()
		local s = honmono()
		local zu = Iga3Kukaku.ZU
		-- 伊賀3 は z -8500〜-7500。伊賀2 の北の縁 z -5500 まで 2000、試験用ステージの北の縁 z -400 まで 7100、
		-- ロビー（±100）まで 7400（間は、東西と南北の離れている方）
		expect({ Iga3Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Iga2Shin", 2000 })
		s.stages:FindFirstChild("Iga2Shin"):Destroy()
		expect({ Iga3Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Test", 7100 })
		s.stages:FindFirstChild("Test"):Destroy()
		expect({ Iga3Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Lobby", 7400 })
		-- 自分（前に置いた Iga3）は数えない
		kukakuOku(s, "Iga3", 0, -8000, 800, 1000):SetAttribute(Iga3Kukaku.MARK, "mae")
		expect({ Iga3Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Lobby", 7400 })
		-- 近すぎる区画（北へ 600 の所に次の区画）があれば止める。重なれば間は負
		kukakuOku(s, "Chikai", 0, -9600, 800, 1000)
		local out = Iga3Kukaku.run(s.env, "place")
		expect(aru(out, "止めた: Chikai との間が 600（1024 以上離す）")).toBe(true)
		expect(s.stages:FindFirstChild("Iga3"):GetAttribute(Iga3Kukaku.MARK)).toBe("mae")
		kukakuOku(s, "Kasanaru", 300, -8200, 800, 1000)
		local name, aida = Iga3Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ)
		expect(name).toBe("Kasanaru")
		expect(aida < 0).toBe(true)
	end
)

test(
	"区画は床・外周の壁 4 枚・範囲の目印・甲賀の城の見た目を持ち、床と壁だけが当たる。ほかの区画とロビーには触れない",
	function()
		local s = honmono()
		local iga2 = s.stages:FindFirstChild("Iga2Shin")
		local lobby = s.workspace:FindFirstChild("Lobby")
		local out = Iga3Kukaku.run(s.env, "place")
		expect(aru(out, "置いた（Workspace.Stages.Iga3）")).toBe(true)
		-- 伊賀2・試験用・ロビーは同じ物のまま
		expect(s.stages:FindFirstChild("Iga2Shin")).toBe(iga2)
		expect(#iga2:GetDescendants()).toBe(2)
		expect(s.workspace:FindFirstChild("Lobby")).toBe(lobby)
		expect(#lobby:GetDescendants()).toBe(1)
		expect(#s.stages:GetChildren()).toBe(3)
		expect(#s.serverStorage:GetChildren()).toBe(0)
		local kukaku = s.stages:FindFirstChild("Iga3") :: any
		expect(kukaku:GetAttribute(Iga3Kukaku.MARK)).toBe(Iga3Kukaku.VERSION)
		-- 床: 800 × 4 × 1000、上の面が 0、区画の中心 (0, -8000)
		local yuka = kukaku:FindFirstChild("Floor") :: any
		expect({ yuka.Size.X, yuka.Size.Y, yuka.Size.Z }).toEqual({ 800, 4, 1000 })
		local p = yuka.CFrame.Position
		expect({ p.X, p.Y, p.Z }).toEqual({ 0, -2, -8000 })
		expect(yuka.Anchored).toBe(true)
		expect(yuka.CanCollide).toBe(true)
		-- 草の模様の材質（#349。床 1 つに付ける。素の材質と色はそのまま）
		expect(yuka.Material).toBe(roblox.Enum.Material.Grass)
		expect(yuka.MaterialVariant).toBe(Iga3Shiro.YUKA_MOYO)
		expect(yuka.MaterialVariant).toBe("Kusa")
		-- 外周の壁: 門の壁と同じ高さ・厚みで、床の縁の内側
		local kabe = 0
		for _, name in { "SotoKabeKita", "SotoKabeMinami", "SotoKabeHigashi", "SotoKabeNishi" } do
			local part = kukaku:FindFirstChild(name) :: any
			expect(part ~= nil).toBe(true)
			expect(part.Size.Y).toBe(Config.Mon.Takasa)
			expect(math.min(part.Size.X, part.Size.Z)).toBe(Config.Mon.Atsusa)
			expect(part.CFrame.Position.Y).toBe(Config.Mon.Takasa / 2)
			expect(math.abs(part.CFrame.Position.X) <= 400 and math.abs(part.CFrame.Position.Z + 8000) <= 500).toBe(
				true
			)
			expect(part.Anchored).toBe(true)
			expect(part.CanCollide).toBe(true)
			kabe += 1
		end
		expect(kabe).toBe(4)
		-- 範囲の目印: タグつきで、当たらない
		local bounds = kukaku:FindFirstChild("Mejirushi"):FindFirstChild("Bounds") :: any
		expect({ bounds.Size.X, bounds.Size.Z }).toEqual({ 800, 1000 })
		expect({ bounds.CFrame.Position.X, bounds.CFrame.Position.Z }).toEqual({ 0, -8000 })
		expect(s.tags[bounds]).toBe("Mejirushi")
		expect(bounds.CanCollide).toBe(false)
		expect(bounds.CanQuery).toBe(false)
		-- 拠点・つながり・出撃地点の目印は置かない（コードが出撃のたびに作る）
		expect(#kukaku:FindFirstChild("Mejirushi"):GetChildren()).toBe(1)
		-- 城の見た目: 共有の部品の並びのとおりで、見た目だけ。明かりと炎（篝火と石灯籠。#283）は並びの数のとおりで、
		-- 伊賀2 と同じ上限の内。煙は無い
		local list = Iga3Shiro.buhinOf(Iga3Shiro.koseiOf(haichi) :: Iga3Shiro.Kosei)
		local kazu = Iga3Shiro.kazuOf(list)
		local shiro = kukaku:FindFirstChild(Iga3Shiro.FOLDER) :: any
		expect(shiro:GetAttribute(Iga3Shiro.MARK)).toBe(Iga3Shiro.VERSION)
		expect(shiro:GetAttribute("Kazu")).toBe(#list)
		expect(shiro:GetAttribute("Akari")).toBe(kazu.akari)
		expect(shiro:GetAttribute("Honoo")).toBe(kazu.honoo)
		-- 小物（#347）で、篝火の炎 4・石灯籠の明かり 2 が増えた（前は 38 と 20）
		expect({ kazu.akari, kazu.honoo, kazu.kemuri }).toEqual({ 44, 24, 0 })
		local parts, akari, honoo, hinoko, kemuri = 0, 0, 0, 0, 0
		local iro, men = 0, 0
		for _, d in shiro:GetDescendants() do
			if d:IsA("Decal") and d.Name == Iga2ShinShiroKumitate.HARI then
				-- 貼る画像（#373。蜘蛛の巣）。Config の ShiroHari 節の ID が 0 の間は無い
				expect(d.Parent:IsA("BasePart")).toBe(true)
			elseif d:IsA("Decal") then
				-- 紋の面（#351）。名前は Kamon で、白い紋に生成りの白を掛ける
				men += 1
				expect(d.ClassName).toBe("Decal")
				expect(d.Name).toBe(Kamon.MEN)
				expect(d.Parent:IsA("BasePart")).toBe(true)
			elseif d:IsA("BasePart") then
				parts += 1
				if d:HasTag("KyotenIro") then
					iro += 1
				end
				expect(d.Anchored).toBe(true)
				expect(d.CanCollide).toBe(false)
				expect(d.CanTouch).toBe(false)
				expect(d.CanQuery).toBe(false)
				local ichi = d.CFrame.Position
				expect(math.abs(ichi.X) <= 400 and math.abs(ichi.Z + 8000) <= 500).toBe(true)
				expect(ichi.Y > -1).toBe(true)
			elseif d:IsA("PointLight") then
				akari += 1
				expect(d.Shadows).toBe(false)
				expect(d.Range <= 60).toBe(true)
			elseif d:IsA("ParticleEmitter") then
				if d.Name == "Honoo" then
					honoo += 1
				elseif d.Name == "Hinoko" then
					hinoko += 1
				elseif d.Name == "Kemuri" then
					kemuri += 1
				end
			end
			expect(d:IsA("Fire") or d:IsA("Smoke")).toBe(false)
		end
		expect(parts).toBe(#list)
		expect({ iro, men }).toEqual({ 119, 180 })
		expect({ akari, honoo, hinoko, kemuri }).toEqual({ kazu.akari, kazu.honoo, kazu.honoo, 0 })
		expect(akari <= Iga3Shiro.AKARI_MAX and honoo <= Iga3Shiro.HONOO_MAX).toBe(true)
		expect(Iga3Shiro.AKARI_MAX <= 66 and Iga3Shiro.HONOO_MAX <= 51).toBe(true)
		-- まとまりごとの Model（Atomic。天守だけ Persistent）で、部品の位置が並びのとおり
		local tsujoKyoten: { [string]: boolean } = {}
		for _, kyoten in haichi.kyoten do
			tsujoKyoten[kyoten.id] = not kyoten.honjin
		end
		local groups: { [string]: boolean } = {}
		for _, buhin in list do
			groups[buhin.group] = true
			local part = (shiro:FindFirstChild(buhin.group) :: any):FindFirstChild(buhin.name) :: any
			expect(part ~= nil).toBe(true)
			local q = part.CFrame.Position
			expect(math.abs(q.X - buhin.x) < 0.01 and math.abs(q.Y - buhin.y) < 0.01).toBe(true)
			expect(math.abs(q.Z - (buhin.z - 8000)) < 0.01).toBe(true)
			expect(part.Shape).toBe((roblox.Enum.PartType :: any)[buhin.shape or "Block"])
			-- 所属で替える印（伊賀1 の拠点の布と同じタグと Attribute）は、欄 kyotenIro を持つ部品だけ。拠点 ID は配置の拠点
			expect(part:HasTag("KyotenIro")).toBe(buhin.kyotenIro ~= nil)
			expect(part:GetAttribute("Kyoten")).toBe(buhin.kyotenIro)
			if buhin.kyotenIro then
				-- 本陣でない拠点（本陣の布は替えない）
				expect(tsujoKyoten[buhin.kyotenIro]).toBe(true)
			end
			-- 紋の面は欄 mon の面の数だけ。替えない紋（本陣）は紋の表の画像、所属で替える紋は空（サーバーが貼る）
			local mon = buhin.mon
			local kamon = {}
			local hari = {}
			for _, child in part:GetChildren() do
				if child:IsA("Decal") then
					table.insert(if child.Name == Iga2ShinShiroKumitate.HARI then hari else kamon, child)
				end
			end
			-- 貼る画像（#373）は欄 hari の 1 枚ごとに面の数だけ（画像の ID が 0 の 1 枚は無い）。くり返す 1 枚は Texture
			local mitai: { { any } } = {}
			for _, item in buhin.hari or {} do
				local hariId = (Config.ShiroHari :: { [string]: number })[item.gazo] or 0
				if hariId > 0 then
					for _ in item.men do
						table.insert(mitai, { `rbxassetid://{hariId}`, if item.tile then "Texture" else "Decal" })
					end
				end
			end
			local deta: { { any } } = {}
			for _, child in hari do
				table.insert(deta, { child.Texture, child.ClassName })
			end
			expect(deta).toEqual(mitai)
			expect(#kamon).toBe(if mon then #mon.men else 0)
			if mon then
				for index, child in kamon do
					expect(child.Face).toBe((roblox.Enum.NormalId :: any)[mon.men[index]])
					expect(child.Texture).toBe(Kamon.gazoOf(mon.kamon))
					expect(child.Texture ~= "").toBe(mon.kamon ~= nil)
				end
			end
		end
		local matomari = 0
		for _, model in shiro:GetChildren() do
			matomari += 1
			expect(model:IsA("Model")).toBe(true)
			expect(groups[model.Name]).toBe(true)
			local mode = if model.Name == "Tenshu"
				then roblox.Enum.ModelStreamingMode.Persistent
				else roblox.Enum.ModelStreamingMode.Atomic
			expect(model.ModelStreamingMode).toBe(mode)
			-- 戦場に刺さった物の塊（#374）だけ、遠くでは粗い形（StreamingMesh）
			local lod = if string.sub(model.Name, 1, 6) == "Sasari"
				then roblox.Enum.ModelLevelOfDetail.StreamingMesh
				else roblox.Enum.ModelLevelOfDetail.Automatic
			expect(model.LevelOfDetail).toBe(lod)
		end
		-- 罠の地域にかかる拠点の飾り（#373）の 3 と、戦場に刺さった矢・刀・槍（#374）の 63 を足した（前は 269）
		expect(matomari).toBe(335)
	end
)

test("編集中のプレースの外・読めない構成では止まる", function()
	local s = sekai()
	expect(aru(Iga3Kukaku.run(sekai(nil, true).env, "place"), "止めた: テストプレイ中")).toBe(true)
	expect(aru(Iga3Kukaku.run(sekai(1).env, "place"), "止めた: プレース ID")).toBe(true)
	expect(aru(Iga3Kukaku.run(s.env, "okosu"), "止めた: MODE")).toBe(true)
	local nashi = sekai()
	nashi.stages:Destroy()
	expect(aru(Iga3Kukaku.run(nashi.env, "place"), "止めた: Workspace.Stages が無い")).toBe(true)
	local yomenai = sekai()
	yomenai.env.shiro = nil
	expect(aru(Iga3Kukaku.run(yomenai.env, "place"), "止めた: 配置の構成")).toBe(true)
	local kumenai = sekai()
	kumenai.env.kumitate = nil
	expect(aru(Iga3Kukaku.run(kumenai.env, "place"), "止めた: 配置の構成")).toBe(true)
	local config = sekai()
	config.env.mon = nil
	expect(aru(Iga3Kukaku.run(config.env, "place"), "止めた: Shared.Mejirushi か Shared.Config")).toBe(true)
end)

test(
	"印の無い区画は上書きせず、置き直しは前の区画を ServerStorage へ移す。外すと区画が無くなる（消さない）",
	function()
		local s = sekai()
		local te = Instance.new("Folder")
		te.Name = "Iga3"
		te.Parent = s.stages
		expect(aru(Iga3Kukaku.run(s.env, "place"), "印なし")).toBe(true)
		expect(s.stages:FindFirstChild("Iga3")).toBe(te)
		expect(aru(Iga3Kukaku.run(s.env, "remove"), "印なし")).toBe(true)
		te:Destroy()
		expect(aru(Iga3Kukaku.run(s.env, "remove"), "Iga3 は無い（何も変えていない）")).toBe(true)
		Iga3Kukaku.run(s.env, "place")
		local first = s.stages:FindFirstChild("Iga3")
		local again = Iga3Kukaku.run(s.env, "place")
		expect(aru(again, "前の区画は ServerStorage.Iga3KukakuHokan.20261204-000000 へ移した")).toBe(true)
		local second = s.stages:FindFirstChild("Iga3")
		expect(second ~= nil and second ~= first).toBe(true)
		local hokan = s.serverStorage:FindFirstChild(Iga3Kukaku.HOKAN) :: any
		expect(first.Parent.Parent).toBe(hokan)
		local kazu = 0
		for _, child in s.stages:GetChildren() do
			if child.Name == "Iga3" then
				kazu += 1
			end
		end
		expect(kazu).toBe(1)
		local removed = Iga3Kukaku.run(s.env, "remove")
		expect(aru(removed, "へ移した（サーバーが灰箱の区画を作る形へ戻る）")).toBe(true)
		expect(s.stages:FindFirstChild("Iga3")).toBe(nil)
		expect(second.Parent.Parent).toBe(hokan)
	end
)

test("置き換えの途中で失敗したら、前の区画を元の場所へ戻す", function()
	local s = sekai()
	Iga3Kukaku.run(s.env, "place")
	local first = s.stages:FindFirstChild("Iga3")
	s.env.hook = function(name: string)
		if name == "afterBackup" then
			error("わざと失敗", 0)
		end
	end
	local out = Iga3Kukaku.run(s.env, "place")
	expect(aru(out, "置き換えで失敗したので元へ戻した")).toBe(true)
	expect(s.stages:FindFirstChild("Iga3")).toBe(first)
	expect(s.serverStorage:FindFirstChild(Iga3Kukaku.HOKAN)).toBe(nil)
end)

test(
	"ほかの区画の地形（Terrain の塗った印ごとの範囲。#370）からも 1024 以上離す。自分の地形の印は数えない。範囲の分からない印があれば止める",
	function()
		local Chikei = require("../../src/shared/Chikei")
		local s = honmono()
		local zu = Iga3Kukaku.ZU
		s.stages:FindFirstChild("Iga2Shin"):Destroy()
		s.stages:FindFirstChild("Test"):Destroy()
		-- 伊賀1 の印（範囲の Attribute なし。共通の部品の表で x 1976〜4024・z -1472〜1216）は、区画の南の縁から 6028。
		-- 自分の地形（伊賀3 の印。区画を囲む）は数えない
		s.env.chikeiHani = (
			Chikei.haniListOf({
				Iga1KeshikiChikei = "2026-11-07.1",
				Iga3KeshikiChikei = "v",
				Iga3KeshikiChikeiHani = "-960,960,-9472,-6592",
			})
		)
		expect(Iga3Kukaku.CHIKEI_MARK).toBe("Iga3KeshikiChikei")
		expect({ Iga3Kukaku.tonariOf(s.env, zu.chushin, zu.sizeX, zu.sizeZ) }).toEqual({ "Iga1KeshikiChikei", 6028 })
		-- ほかの区画の地形が北へ 700 なら止める
		table.insert(s.env.chikeiHani :: any, { name = "SonotaChikei", x0 = -500, x1 = 500, z0 = -9900, z1 = -9200 })
		expect(aru(Iga3Kukaku.run(s.env, "check"), "止めた: SonotaChikei との間が 700（1024 以上離す）")).toBe(
			true
		)
		s.env.chikeiHani = nil
		s.env.chikeiFumei = { "NazoChikei" }
		expect(
			aru(
				Iga3Kukaku.run(s.env, "check"),
				"止めた: 範囲の分からない地形の印がある（NazoChikei）"
			)
		).toBe(true)
		expect(s.stages:FindFirstChild("Iga3")).toBe(nil)
	end
)

test(
	"置き直しは、前の区画の林（地形と林の道具が置いた Keshiki）を新しい区画へ移す。置き換えで失敗したら前の区画へ戻す",
	function()
		expect(Iga3Kukaku.HIKITSUGU).toEqual({ "Keshiki" })
		local s = sekai()
		Iga3Kukaku.run(s.env, "place")
		local first = s.stages:FindFirstChild("Iga3") :: any
		local keshiki = Instance.new("Folder")
		keshiki.Name = "Keshiki"
		keshiki.Parent = first
		s.env.hook = function(name: string)
			if name == "afterParent" then
				error("わざと失敗", 0)
			end
		end
		expect(aru(Iga3Kukaku.run(s.env, "place"), "置き換えで失敗したので元へ戻した")).toBe(true)
		expect(s.stages:FindFirstChild("Iga3")).toBe(first)
		expect(keshiki.Parent).toBe(first)
		s.env.hook = nil
		local again = Iga3Kukaku.run(s.env, "place")
		expect(aru(again, "前の区画の Keshiki は新しい区画へ移した")).toBe(true)
		local second = s.stages:FindFirstChild("Iga3")
		expect(second ~= first).toBe(true)
		expect(keshiki.Parent).toBe(second)
		expect(first:FindFirstChild("Keshiki")).toBe(nil)
	end
)

test(
	"伊賀2 の区画の道具と名前がぶつからない（区画・印・控えのフォルダが別。同じプレースで両方を流せる）",
	function()
		local Iga2ShinKukaku = require("./iga2shin_kukaku")
		expect(Iga3Kukaku.PLACE_ID).toBe(Iga2ShinKukaku.PLACE_ID)
		expect(Iga3Kukaku.STAGE ~= Iga2ShinKukaku.STAGE).toBe(true)
		expect(Iga3Kukaku.MARK ~= Iga2ShinKukaku.MARK).toBe(true)
		expect(Iga3Kukaku.HOKAN ~= Iga2ShinKukaku.HOKAN).toBe(true)
	end
)

test(
	"遠景（#350）は区画のフォルダの下の Model 1 つ。部品は並びのとおりで、区画の外にあり、当たり・接触・空間クエリ・影が無い。読み込み方は Persistent（省いた時）・LevelOfDetail・Atomic で替えられ、ほかの値は止まる",
	function()
		local list = Iga3Enkei.buhinOf()
		local function okuOf(streaming: string?): any
			local s = honmono()
			local out = Iga3Kukaku.run(s.env, "place", streaming)
			expect(aru(out, "置いた（Workspace.Stages.Iga3）")).toBe(true)
			expect(aru(out, `読み込み {streaming or "Persistent"}`)).toBe(true)
			return (s.stages:FindFirstChild("Iga3") :: any):FindFirstChild(Iga3Enkei.MODEL)
		end
		local enkei = okuOf(nil)
		expect(enkei:IsA("Model")).toBe(true)
		expect(enkei:GetAttribute(Iga3Enkei.MARK)).toBe(Iga3Enkei.VERSION)
		expect(enkei:GetAttribute("Kazu")).toBe(#list)
		expect(enkei:GetAttribute("Streaming")).toBe("Persistent")
		expect(enkei.ModelStreamingMode).toBe(roblox.Enum.ModelStreamingMode.Persistent)
		expect(enkei.LevelOfDetail).toBe(roblox.Enum.ModelLevelOfDetail.Automatic)
		local parts = enkei:GetChildren()
		expect(#parts).toBe(#list)
		expect(#enkei:GetDescendants()).toBe(#list)
		for index, part in parts do
			local buhin = list[index]
			expect(part:IsA("BasePart")).toBe(true)
			expect(part.Name).toBe(buhin.name)
			expect(part.Anchored).toBe(true)
			expect(part.CanCollide).toBe(false)
			expect(part.CanTouch).toBe(false)
			expect(part.CanQuery).toBe(false)
			expect(part.CastShadow).toBe(false)
			expect(part.Shape).toBe(
				if buhin.shape == "Wedge" then roblox.Enum.PartType.Wedge else roblox.Enum.PartType.Block
			)
			local p = part.CFrame.Position
			expect(math.abs(p.X - buhin.x) < 0.01 and math.abs(p.Z - (-8000 + buhin.z)) < 0.01).toBe(true)
			expect(math.abs(p.Y - buhin.y) < 0.01).toBe(true)
			-- 区画（中心 (0, -8000)、800 × 1000）の外
			expect(math.abs(p.X) >= 400 or math.abs(p.Z + 8000) >= 500).toBe(true)
		end
		-- LevelOfDetail: 遠くでは粗い形（StreamingMesh）。近づくと読み込む（Atomic）
		local lod = okuOf("LevelOfDetail")
		expect(lod.ModelStreamingMode).toBe(roblox.Enum.ModelStreamingMode.Atomic)
		expect(lod.LevelOfDetail).toBe(roblox.Enum.ModelLevelOfDetail.StreamingMesh)
		expect(lod:GetAttribute("Streaming")).toBe("LevelOfDetail")
		local atomic = okuOf("Atomic")
		expect(atomic.ModelStreamingMode).toBe(roblox.Enum.ModelStreamingMode.Atomic)
		expect(atomic.LevelOfDetail).toBe(roblox.Enum.ModelLevelOfDetail.Automatic)
		-- ほかの値は何も変えずに止まる
		local s = honmono()
		local out = Iga3Kukaku.run(s.env, "place", "Itsumo")
		expect(aru(out, "止めた: ENKEI_STREAMING が Itsumo")).toBe(true)
		expect(s.stages:FindFirstChild("Iga3")).toBe(nil)
		expect(Iga3Kukaku.ENKEI_KITEI).toBe("Persistent")
	end
)

test(
	"遠景がほかの区画の範囲から 1024 より近ければ置かずに止まる（区画どうしは離れていても、遠景を包む箱で測る）。遠景の並びが読めなくても止まる。外すと遠景も区画と一緒に控えへ移る",
	function()
		-- 伊賀3 の区画（x -400〜400）から 1100 東の区画: 区画どうしは 1024 以上離れているが、遠景（東西の家。x ±583）とは 917
		local s = honmono()
		kukakuOku(s, "Higashi", 1900, -8000, 800, 1000)
		local out = Iga3Kukaku.run(s.env, "place")
		expect(aru(out, "止めた: 遠景と Higashi との間が 917")).toBe(true)
		expect(s.stages:FindFirstChild("Iga3")).toBe(nil)
		-- 伊賀4 の場所（中心 (0, -11500)、1000 × 1200）なら置ける
		local t = honmono()
		kukakuOku(t, "Iga4", 0, -11500, 1000, 1200)
		expect(aru(Iga3Kukaku.run(t.env, "place"), "置いた（Workspace.Stages.Iga3）")).toBe(true)
		-- 遠景の並び（Shared.Iga3Enkei）が読めない
		local u = honmono();
		(u.env :: any).enkei = nil
		expect(aru(Iga3Kukaku.run(u.env, "check"), "止めた: 配置の構成")).toBe(true)
		-- 外す: 区画ごと控えへ（遠景も一緒）
		expect(aru(Iga3Kukaku.run(t.env, "remove"), "へ移した")).toBe(true)
		expect(t.stages:FindFirstChild("Iga3")).toBe(nil)
		local hokan = t.serverStorage:FindFirstChild(Iga3Kukaku.HOKAN) :: any
		local utsushita = hokan:GetChildren()[1]:FindFirstChild("Iga3") :: any
		expect(utsushita:FindFirstChild(Iga3Enkei.MODEL) ~= nil).toBe(true)
	end
)
