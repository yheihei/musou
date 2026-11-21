--!strict
-- 伊賀2 の新しい配置の区画をプレースへ置く道具（iga2shin_kukaku.luau）の検査（#154）。サーバーが作っていた灰箱の区画
-- （KukakuService.tsukuruKariKukaku）と同じ床・外周の壁・範囲が組めること、城の見た目が共有の部品の並びのとおりで見た目だけ
-- であること、前の状態を失わないことを確かめる。Studio の見た目の確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local Haichi = require("../../src/shared/Haichi")
local Iga2ShinShiro = require("../../src/shared/Iga2ShinShiro")
local Mejirushi = require("../../src/shared/Mejirushi")
local Iga2ShinKukaku = require("./iga2shin_kukaku")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance = roblox.Instance

local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi

type Sekai = { env: Iga2ShinKukaku.Env, stages: any, serverStorage: any, tags: { [any]: string } }

local function sekai(placeId: number?, isRunning: boolean?): Sekai
	local workspace = Instance.new("Folder")
	local stages = Instance.new("Folder")
	stages.Name = "Stages"
	stages.Parent = workspace
	local serverStorage = Instance.new("Folder")
	local tags: { [any]: string } = {}
	local env: Iga2ShinKukaku.Env = {
		placeId = placeId or Iga2ShinKukaku.PLACE_ID,
		isRunning = isRunning == true,
		workspace = workspace,
		serverStorage = serverStorage,
		shiro = Iga2ShinShiro,
		haichi = haichi,
		mon = Config.Mon,
		mejirushi = Mejirushi,
		addTag = function(instance: any, tag: string)
			tags[instance] = tag
		end,
		now = function()
			return "20261121-000000"
		end,
	}
	return { env = env, stages = stages, serverStorage = serverStorage, tags = tags }
end

local function aru(text: string, fragment: string): boolean
	return string.find(text, fragment, 1, true) ~= nil
end

test("灰箱の区画と同じ値を持つ（KukakuService の床の厚み・色・範囲の高さ）", function()
	local source = testkit.readFile("src/server/Services/KukakuService.luau") :: string
	expect(aru(source, `local KARI_YUKA_ATSUMI = {Iga2ShinKukaku.YUKA_ATSUMI}\n`)).toBe(true)
	local y = Iga2ShinKukaku.YUKA_COLOR
	expect(aru(source, `local KARI_YUKA_COLOR = Color3.fromRGB({y[1]}, {y[2]}, {y[3]})`)).toBe(true)
	expect(aru(source, `local KARI_BOUNDS_TAKASA = {Iga2ShinKukaku.BOUNDS_TAKASA}\n`)).toBe(true)
	local b = Iga2ShinKukaku.BOUNDS_COLOR
	expect(aru(source, `local KARI_BOUNDS_COLOR = Color3.fromRGB({b[1]}, {b[2]}, {b[3]})`)).toBe(true)
end)

test(
	"区画は床・外周の壁 4 枚・範囲の目印・城の見た目を持ち、床と壁だけが当たる",
	function()
		local s = sekai()
		local out = Iga2ShinKukaku.run(s.env, "place")
		expect(aru(out, "置いた（Workspace.Stages.Iga2Shin）")).toBe(true)
		local kukaku = s.stages:FindFirstChild("Iga2Shin") :: any
		expect(kukaku:GetAttribute(Iga2ShinKukaku.MARK)).toBe(Iga2ShinKukaku.VERSION)
		-- 床: 800 × 4 × 1300、上の面が 0、区画の中心 (0, -4500)
		local yuka = kukaku:FindFirstChild("Floor") :: any
		expect({ yuka.Size.X, yuka.Size.Y, yuka.Size.Z }).toEqual({ 800, 4, 1300 })
		local p = yuka.CFrame.Position
		expect({ p.X, p.Y, p.Z }).toEqual({ 0, -2, -4500 })
		expect(yuka.Anchored).toBe(true)
		expect(yuka.CanCollide).toBe(true)
		-- 外周の壁: 門の壁と同じ高さ・厚みで、床の縁の内側
		local kabe = 0
		for _, name in { "SotoKabeKita", "SotoKabeMinami", "SotoKabeHigashi", "SotoKabeNishi" } do
			local part = kukaku:FindFirstChild(name) :: any
			expect(part ~= nil).toBe(true)
			expect(part.Size.Y).toBe(Config.Mon.Takasa)
			expect(math.min(part.Size.X, part.Size.Z)).toBe(Config.Mon.Atsusa)
			expect(part.CFrame.Position.Y).toBe(Config.Mon.Takasa / 2)
			expect(math.abs(part.CFrame.Position.X) <= 400 and math.abs(part.CFrame.Position.Z + 4500) <= 650).toBe(
				true
			)
			expect(part.Anchored).toBe(true)
			expect(part.CanCollide).toBe(true)
			kabe += 1
		end
		expect(kabe).toBe(4)
		-- 範囲の目印: タグつきで、当たらない
		local bounds = kukaku:FindFirstChild("Mejirushi"):FindFirstChild("Bounds") :: any
		expect({ bounds.Size.X, bounds.Size.Z }).toEqual({ 800, 1300 })
		expect(s.tags[bounds]).toBe("Mejirushi")
		expect(bounds.CanCollide).toBe(false)
		expect(bounds.CanQuery).toBe(false)
		-- 拠点・つながり・出撃地点の目印は置かない（コードが出撃のたびに作る）
		expect(#kukaku:FindFirstChild("Mejirushi"):GetChildren()).toBe(1)
		-- 城の見た目: 共有の部品の並びのとおりで、見た目だけ
		local list = Iga2ShinShiro.buhinOf(Iga2ShinShiro.koseiOf(haichi) :: Iga2ShinShiro.Kosei)
		local shiro = kukaku:FindFirstChild(Iga2ShinShiro.FOLDER) :: any
		expect(shiro:GetAttribute(Iga2ShinShiro.MARK)).toBe(Iga2ShinShiro.VERSION)
		local parts, hi = 0, 0
		for _, d in shiro:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				expect(d.Anchored).toBe(true)
				expect(d.CanCollide).toBe(false)
				expect(d.CanTouch).toBe(false)
				expect(d.CanQuery).toBe(false)
				local ichi = d.CFrame.Position
				expect(math.abs(ichi.X) <= 400 and math.abs(ichi.Z + 4500) <= 650).toBe(true)
			elseif d:IsA("Fire") then
				hi += 1
			end
		end
		expect(parts).toBe(#list)
		expect(hi).toBe(3)
		expect(aru(out, `城の見た目 {#list}`)).toBe(true)
	end
)

test("確かめるだけ（check）では何も変えず、編集中のプレースの外では止まる", function()
	local s = sekai()
	local check = Iga2ShinKukaku.run(s.env, "check")
	expect(aru(check, "確かめただけ（何も変えていない）")).toBe(true)
	expect(s.stages:FindFirstChild("Iga2Shin")).toBe(nil)
	expect(#s.serverStorage:GetChildren()).toBe(0)
	expect(aru(Iga2ShinKukaku.run(sekai(nil, true).env, "place"), "止めた: テストプレイ中")).toBe(true)
	expect(aru(Iga2ShinKukaku.run(sekai(1).env, "place"), "止めた: プレース ID")).toBe(true)
	expect(aru(Iga2ShinKukaku.run(s.env, "okosu"), "止めた: MODE")).toBe(true)
	local nashi = sekai()
	nashi.stages:Destroy()
	expect(aru(Iga2ShinKukaku.run(nashi.env, "place"), "止めた: Workspace.Stages が無い")).toBe(true)
	local yomenai = sekai()
	yomenai.env.shiro = nil
	expect(aru(Iga2ShinKukaku.run(yomenai.env, "place"), "止めた: 配置の構成")).toBe(true)
	local config = sekai()
	config.env.mon = nil
	expect(aru(Iga2ShinKukaku.run(config.env, "place"), "止めた: Shared.Mejirushi か Shared.Config")).toBe(true)
end)

test(
	"印の無い区画は上書きせず、置き直しは前の区画を ServerStorage へ移す。外すと区画が無くなる（消さない）",
	function()
		local s = sekai()
		local te = Instance.new("Folder")
		te.Name = "Iga2Shin"
		te.Parent = s.stages
		expect(aru(Iga2ShinKukaku.run(s.env, "place"), "印なし")).toBe(true)
		expect(s.stages:FindFirstChild("Iga2Shin")).toBe(te)
		expect(aru(Iga2ShinKukaku.run(s.env, "remove"), "印なし")).toBe(true)
		te:Destroy()
		expect(aru(Iga2ShinKukaku.run(s.env, "remove"), "Iga2Shin は無い（何も変えていない）")).toBe(true)
		Iga2ShinKukaku.run(s.env, "place")
		local first = s.stages:FindFirstChild("Iga2Shin")
		local again = Iga2ShinKukaku.run(s.env, "place")
		expect(aru(again, "前の区画は ServerStorage.Iga2ShinKukakuHokan.20261121-000000 へ移した")).toBe(true)
		local second = s.stages:FindFirstChild("Iga2Shin")
		expect(second ~= nil and second ~= first).toBe(true)
		local hokan = s.serverStorage:FindFirstChild(Iga2ShinKukaku.HOKAN) :: any
		expect(first.Parent.Parent).toBe(hokan)
		local kazu = 0
		for _, child in s.stages:GetChildren() do
			if child.Name == "Iga2Shin" then
				kazu += 1
			end
		end
		expect(kazu).toBe(1)
		local removed = Iga2ShinKukaku.run(s.env, "remove")
		expect(aru(removed, "へ移した（サーバーが灰箱の区画を作る形へ戻る）")).toBe(true)
		expect(s.stages:FindFirstChild("Iga2Shin")).toBe(nil)
		expect(second.Parent.Parent).toBe(hokan)
	end
)

test("置き換えの途中で失敗したら、前の区画を元の場所へ戻す", function()
	local s = sekai()
	Iga2ShinKukaku.run(s.env, "place")
	local first = s.stages:FindFirstChild("Iga2Shin")
	s.env.hook = function(name: string)
		if name == "afterBackup" then
			error("わざと失敗", 0)
		end
	end
	local out = Iga2ShinKukaku.run(s.env, "place")
	expect(aru(out, "置き換えで失敗したので元へ戻した")).toBe(true)
	expect(s.stages:FindFirstChild("Iga2Shin")).toBe(first)
	expect(s.serverStorage:FindFirstChild(Iga2ShinKukaku.HOKAN)).toBe(nil)
end)
