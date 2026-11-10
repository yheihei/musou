--!strict
-- 伊賀1の出撃地点を移す道具（iga1_shutsugeki.luau）の検査（#117）。移す先の決まりと、前の位置を失わないことを確かめる。
-- Studio での立ち位置・カメラ・手触りの確かめの代わりにはしない
local Iga1Shutsugeki = require("./iga1_shutsugeki")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame

local CENTER_X = 3000
local HONJIN = { x = CENTER_X, z = 520, sizeX = 110, sizeZ = 110 }

local function part(name: string, position: any, size: any, parent: any): any
	local created = Instance.new("Part")
	created.Name = name
	created.Size = size
	-- 回転なしは北（-Z）向き
	created.CFrame = CFrame.new(position)
	created.Parent = parent
	return created
end

local function folder(name: string, parent: any): any
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = parent
	return created
end

-- 今のプレースと同じ形（出撃地点は z 440 に 4 つ、本陣は (3000, 520) の 110 × 110）
local function makePlace(): any
	local workspace = Instance.new("Folder")
	local kukaku = folder("Iga1", folder("Stages", workspace))
	part("Floor", Vector3.new(CENTER_X, -0.5, -110), Vector3.new(1100, 1, 1620), kukaku)
	local mejirushi = folder("Mejirushi", kukaku)
	part("IgaHonjin", Vector3.new(HONJIN.x, 15, HONJIN.z), Vector3.new(110, 30, 110), folder("Kyoten", mejirushi))
	local chiten = folder("ShutsugekiChiten", mejirushi)
	local parts = {}
	for number, x in { -18, -6, 6, 18 } do
		parts[number] = part(tostring(number), Vector3.new(CENTER_X + x, 0.5, 440), Vector3.new(4, 1, 4), chiten)
	end
	return { workspace = workspace, mejirushi = mejirushi, chiten = chiten, parts = parts }
end

local function makeEnv(place: any, overrides: { [string]: any }?): any
	local env: { [string]: any } = {
		placeId = Iga1Shutsugeki.PLACE_ID,
		isRunning = false,
		workspace = place.workspace,
		jimen = function(_floor: any, _x: number, _z: number): number?
			return 0
		end,
		fusagu = function(_center: any, _size: any, _nozoku: any): string?
			return nil
		end,
	}
	for key, value in overrides or {} do
		env[key] = value
	end
	return env
end

local function ichi(place: any): string
	local list = {}
	for _, p in place.parts do
		local position = p.CFrame.Position
		table.insert(list, string.format("%.0f,%.1f,%.0f", position.X - CENTER_X, position.Y, position.Z))
	end
	return table.concat(list, " ")
end

local MAE = "-18,0.5,440 -6,0.5,440 6,0.5,440 18,0.5,440"
local ATO = "-18,0.5,532 -6,0.5,532 6,0.5,532 18,0.5,532"

test("移す先はハヤテ（本陣の中心）の南 10〜15 で、今と同じ間隔の横一列", function()
	local points, problems = Iga1Shutsugeki.ichiOf(HONJIN)
	expect(#problems).toBe(0)
	expect(#points).toBe(4)
	expect(Iga1Shutsugeki.MINAMI >= 10 and Iga1Shutsugeki.MINAMI <= 15).toBe(true)
	for number, x in { -18, -6, 6, 18 } do
		expect(points[number].x).toBe(HONJIN.x + x)
		expect(points[number].z).toBe(HONJIN.z + Iga1Shutsugeki.MINAMI)
	end
end)

test("本陣の範囲が狭くて縁に掛かるなら問題にする", function()
	local _, problems = Iga1Shutsugeki.ichiOf({ x = CENTER_X, z = 520, sizeX = 50, sizeZ = 110 })
	expect(#problems > 0).toBe(true)
	local _, minami = Iga1Shutsugeki.ichiOf({ x = CENTER_X, z = 520, sizeX = 110, sizeZ = 40 })
	expect(#minami > 0).toBe(true)
end)

test("check は移す先を出すだけで何も変えない", function()
	local place = makePlace()
	local report = Iga1Shutsugeki.run(makeEnv(place), "check", false)
	expect(string.find(report, "check なので何も変えていない", 1, true) ~= nil).toBe(true)
	expect(string.find(report, "→ (3006.0, 0.5, 532.0)", 1, true) ~= nil).toBe(true)
	expect(ichi(place)).toBe(MAE)
	expect(place.parts[1]:GetAttribute("Iga1ShutsugekiMaeIchi")).toBe(nil)
end)

test("move は 4 つを本陣の中心の南へ移して北を向け、前の位置を残す", function()
	local place = makePlace()
	local report = Iga1Shutsugeki.run(makeEnv(place), "move", false)
	expect(string.find(report, "止めた", 1, true)).toBe(nil)
	expect(ichi(place)).toBe(ATO)
	for _, p in place.parts do
		expect(math.abs(p.CFrame.LookVector.Z + 1) < 1e-4).toBe(true)
		expect(p:GetAttribute("Iga1ShutsugekiMaeIchi").Z).toBe(440)
	end
	expect(#place.chiten:GetChildren()).toBe(4)
end)

test("move を 2 回流しても、残した前の位置は最初のまま", function()
	local place = makePlace()
	Iga1Shutsugeki.run(makeEnv(place), "move", false)
	Iga1Shutsugeki.run(makeEnv(place), "move", false)
	expect(ichi(place)).toBe(ATO)
	expect(place.parts[3]:GetAttribute("Iga1ShutsugekiMaeIchi").Z).toBe(440)
end)

test(
	"modosu は残した位置と向きへ戻して印を外す。残していなければ何も変えない",
	function()
		local place = makePlace()
		local nothing = Iga1Shutsugeki.run(makeEnv(place), "modosu", false)
		expect(string.find(nothing, "何も変えていない", 1, true) ~= nil).toBe(true)
		Iga1Shutsugeki.run(makeEnv(place), "move", false)
		local report = Iga1Shutsugeki.run(makeEnv(place), "modosu", false)
		expect(string.find(report, "4 個を移す前へ戻した", 1, true) ~= nil).toBe(true)
		expect(ichi(place)).toBe(MAE)
		for _, p in place.parts do
			expect(p:GetAttribute("Iga1ShutsugekiMaeIchi")).toBe(nil)
			expect(p:GetAttribute("Iga1ShutsugekiMaeMuki")).toBe(nil)
			expect(math.abs(p.CFrame.LookVector.Z + 1) < 1e-4).toBe(true)
		end
	end
)

test("止める条件では何も変えない", function()
	local cases: { { name: string, env: { [string]: any }?, mode: string?, tameshi: boolean?, edit: ((any) -> ())? } } =
		{
			{ name = "プレース ID", env = { placeId = 1 } },
			{ name = "テストプレイ中", env = { isRunning = true } },
			{ name = "TAMESHI が true のまま", tameshi = true },
			{ name = "MODE が", mode = "place" },
			{
				name = "床が無い",
				env = {
					jimen = function(): number?
						return nil
					end,
				},
			},
			{
				name = "が当たる",
				env = {
					fusagu = function(): string?
						return "Workspace.Stages.Iga1.Keshiki.Yagura"
					end,
				},
			},
			{
				name = "出撃地点の目印 Mejirushi.ShutsugekiChiten.4 が無い",
				edit = function(place: any)
					place.parts[4].Parent = nil
				end,
			},
			{
				name = "知らない物を動かさない",
				edit = function(place: any)
					part("5", Vector3.new(CENTER_X, 0.5, 440), Vector3.new(4, 1, 4), place.chiten)
				end,
			},
			{
				name = "本陣の目印",
				edit = function(place: any)
					place.mejirushi.Kyoten.IgaHonjin.Parent = nil
				end,
			},
		}
	for _, case in cases do
		local place = makePlace()
		if case.edit then
			case.edit(place)
		end
		local report = Iga1Shutsugeki.run(makeEnv(place, case.env), case.mode or "move", case.tameshi or false)
		expect(string.find(report, "止めた", 1, true) ~= nil).toBe(true)
		expect(string.find(report, case.name, 1, true) ~= nil).toBe(true)
		expect(ichi(place)).toBe(MAE)
	end
end)

test("TAMESHI はテストプレイ中だけ移せる", function()
	local place = makePlace()
	local report = Iga1Shutsugeki.run(makeEnv(place, { isRunning = true }), "move", true)
	expect(string.find(report, "止めた", 1, true)).toBe(nil)
	expect(ichi(place)).toBe(ATO)
end)
