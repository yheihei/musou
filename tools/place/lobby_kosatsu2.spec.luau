--!strict
-- ロビーの 2 枚目の高札を立てる道具（lobby_kosatsu2.luau）の検査（#335）。置く場所の決まりと、今の高札・前の物を失わないことを確かめる。
-- Studio での見え方（出る位置から読めるか）の確かめの代わりにはしない
local LobbyKosatsu2 = require("./lobby_kosatsu2")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame

-- 今の高札（#277。版 2026-12-04.3）の板
local MOTO_CF = CFrame.new(3, 10.5, -16)
local MOTO_SIZE = Vector3.new(32, 16, 0.6)
local KIHON = { sukima = 4, muki = 0, takasa = 0 }
local IDS = { "rbxassetid://11", "rbxassetid://22", "rbxassetid://33", "rbxassetid://44" }

local function part(name: string, cframe: any, size: any, parent: any): any
	local created = Instance.new("Part")
	created.Name = name
	created.Size = size
	created.CFrame = cframe
	created.Parent = parent
	return created
end

-- 今のプレースと同じ形（ロビーに床・出る位置・操作の高札）
local function makePlace(motoCFrame: any?): any
	local workspace = Instance.new("Folder")
	local serverStorage = Instance.new("Folder")
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = workspace
	part("Floor", CFrame.new(0, -0.5, 0), Vector3.new(200, 1, 200), lobby)
	part("SpawnLocation", CFrame.new(3, 0.5, 4), Vector3.new(12, 1, 12), lobby)
	local kosatsu = Instance.new("Model")
	kosatsu.Name = "Kosatsu"
	kosatsu.Parent = lobby
	part("Ita", motoCFrame or MOTO_CF, MOTO_SIZE, kosatsu)
	return { workspace = workspace, serverStorage = serverStorage, lobby = lobby, kosatsu = kosatsu, clock = 0 }
end

local function makeEnv(place: any, overrides: { [string]: any }?): any
	local env: { [string]: any } = {
		placeId = LobbyKosatsu2.PLACE_ID,
		isRunning = false,
		workspace = place.workspace,
		serverStorage = place.serverStorage,
		now = function(): string
			place.clock += 1
			return `kai{place.clock}`
		end,
	}
	for key, value in overrides or {} do
		env[key] = value
	end
	return env
end

local function byName(haichi: any): { [string]: any }
	local out = {}
	for _, b in haichi.buhin do
		out[b.name] = b
	end
	return out
end

test("板は 4:1 で、今の高札と同じ高さ・同じ面の右どなりに置く", function()
	local haichi = LobbyKosatsu2.haichi(MOTO_CF, MOTO_SIZE, KIHON)
	expect(haichi.itaSize.X).toBe(64)
	expect(haichi.itaSize.Y).toBe(16)
	expect(haichi.itaSize.Z).toBeNear(0.6, 1e-4)
	-- 今の板の右の端 19 + 柱 1.4 + 間 4 + 柱 1.4 = 25.8 が左の端
	expect(haichi.ita.Position.X).toBeNear(25.8 + 32, 1e-4)
	expect(haichi.ita.Position.Y).toBeNear(10.5, 1e-4)
	expect(haichi.ita.Position.Z).toBeNear(-16, 1e-4)
end)

test(
	"部品は今の高札と同じ作り（柱は地面から板の上 1.5 まで、笠木・屋根・貫）",
	function()
		local b = byName(LobbyKosatsu2.haichi(MOTO_CF, MOTO_SIZE, KIHON))
		expect(#LobbyKosatsu2.haichi(MOTO_CF, MOTO_SIZE, KIHON).buhin).toBe(6)
		for _, name in { "HashiraHidari", "HashiraMigi" } do
			local h = b[name]
			expect(h.size.Y).toBeNear(20, 1e-4)
			expect(h.cframe.Position.Y - h.size.Y / 2).toBeNear(0, 1e-4)
		end
		-- 左の柱は、今の高札の右の柱（外の端 x 20.4）から間 4 だけ離れる
		expect(b.HashiraHidari.cframe.Position.X - 0.7).toBeNear(20.4 + 4, 1e-4)
		expect(b.HashiraMigi.cframe.Position.X + 0.7).toBeNear(25.8 + 64 + 1.4, 1e-4)
		expect(b.Kasagi.size.X).toBe(70)
		expect(b.Kasagi.cframe.Position.Y).toBeNear(20.5, 1e-4)
		expect(b.Yane.cframe.Position.Y).toBeNear(21.3, 1e-4)
		expect(b.Nuki.cframe.Position.Y).toBeNear(2.1, 1e-4)
	end
)

test("MUKI を入れると、左の端はそのままで右の端が手前（+Z）へ来る", function()
	local haichi = LobbyKosatsu2.haichi(MOTO_CF, MOTO_SIZE, { sukima = 4, muki = 30, takasa = 0 })
	local hidari = (haichi.ita * CFrame.new(-32, 0, 0)).Position
	local migi = (haichi.ita * CFrame.new(32, 0, 0)).Position
	expect(hidari.X).toBeNear(25.8, 1e-3)
	expect(hidari.Z).toBeNear(-16, 1e-3)
	expect(migi.X).toBeNear(25.8 + 64 * math.cos(math.rad(30)), 1e-3)
	expect(migi.Z).toBeNear(-16 + 32, 1e-3)
	-- 絵の面（+Z）は読む人の側（-X 寄り・+Z）を向く
	local men = (haichi.ita * CFrame.new(0, 0, 1)).Position - haichi.ita.Position
	expect(men.X < 0 and men.Z > 0).toBe(true)
end)

test("TAKASA を入れると板は 4:1 のまま小さくなり、下の端は今の板とそろう", function()
	local haichi = LobbyKosatsu2.haichi(MOTO_CF, MOTO_SIZE, { sukima = 4, muki = 0, takasa = 8 })
	expect(haichi.itaSize.X).toBe(32)
	expect(haichi.itaSize.Y).toBe(8)
	expect(haichi.ita.Position.Y - 4).toBeNear(2.5, 1e-4)
end)

test("今の高札が回っていても、その板の右どなりに置く", function()
	-- 板が +X を向く（絵の面 +Z が +X になる回し方）。読む人から見て右は -Z
	local moto = CFrame.new(0, 10.5, 0) * CFrame.Angles(0, math.rad(90), 0)
	local haichi = LobbyKosatsu2.haichi(moto, MOTO_SIZE, KIHON)
	expect(haichi.ita.Position.X).toBeNear(0, 1e-3)
	expect(haichi.ita.Position.Z).toBeNear(-(25.8 - 3 + 32), 1e-3)
end)

test("足もとの四隅は柱の外まで含む", function()
	local haichi = LobbyKosatsu2.haichi(MOTO_CF, MOTO_SIZE, KIHON)
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, q in haichi.ashimoto do
		minX, maxX = math.min(minX, q.X), math.max(maxX, q.X)
		minZ, maxZ = math.min(minZ, q.Z), math.max(maxZ, q.Z)
	end
	expect(minX).toBeNear(24.4, 1e-3)
	expect(maxX).toBeNear(91.2, 1e-3)
	expect(minZ).toBeNear(-16.7, 1e-3)
	expect(maxZ).toBeNear(-15.3, 1e-3)
end)

test("mie: 出る位置から、今の板は左右対称、となりの板は右に見える", function()
	local me = Vector3.new(3, 3, 4)
	local a = LobbyKosatsu2.mie(me, MOTO_CF.Position, MOTO_CF, MOTO_SIZE)
	expect(a.hidari).toBeNear(-math.deg(math.atan(16 / 20)), 1e-3)
	expect(a.migi).toBeNear(math.deg(math.atan(16 / 20)), 1e-3)
	expect(a.naname).toBeNear(0, 1e-3)
	expect(a.kyori).toBeNear(20, 1e-3)
	local haichi = LobbyKosatsu2.haichi(MOTO_CF, MOTO_SIZE, KIHON)
	local b = LobbyKosatsu2.mie(me, MOTO_CF.Position, haichi.ita, haichi.itaSize)
	expect(b.hidari).toBeNear(math.deg(math.atan(22.8 / 20)), 1e-3)
	expect(b.migi).toBeNear(math.deg(math.atan(86.8 / 20)), 1e-3)
	expect(b.naname > 60).toBe(true)
end)

test("MODE check は何も変えず、置く場所と見え方を返す", function()
	local place = makePlace()
	local result = LobbyKosatsu2.run(makeEnv(place), "check", false, IDS, KIHON)
	expect(string.find(result, "check: nothing changed", 1, true) ~= nil).toBe(true)
	expect(string.find(result, "Kosatsu2.Ita: pos (57.8, 10.5, -16.0) size 64.0 x 16.0", 1, true) ~= nil).toBe(true)
	expect(string.find(result, "from spawn:", 1, true) ~= nil).toBe(true)
	expect(place.lobby:FindFirstChild("Kosatsu2")).toBe(nil)
	expect(#place.serverStorage:GetChildren()).toBe(0)
	-- 返す文字は ASCII だけ
	expect(string.find(result, "[\128-\255]")).toBe(nil)
end)

test("MODE place は部品 6 つと絵 4 枚を置き、スクリプトは作らない", function()
	local place = makePlace()
	local result = LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, KIHON)
	expect(string.find(result, "placed Workspace.Lobby.Kosatsu2 (11 descendants)", 1, true) ~= nil).toBe(true)
	local model = place.lobby:FindFirstChild("Kosatsu2")
	expect(model ~= nil and model:IsA("Model")).toBe(true)
	expect(model:GetAttribute("Han")).toBe(LobbyKosatsu2.VERSION)
	expect(model.PrimaryPart == model.Ita).toBe(true)
	local parts, labels = 0, 0
	for _, d in model:GetDescendants() do
		expect(d:IsA("LuaSourceContainer")).toBe(false)
		if d:IsA("BasePart") then
			parts += 1
			expect(d.Anchored).toBe(true)
		elseif d:IsA("ImageLabel") then
			labels += 1
		end
	end
	expect(parts).toBe(6)
	expect(labels).toBe(4)
	local gui = model.Ita.E
	expect(gui.Face).toBe(roblox.Enum.NormalId.Back)
	expect(gui.PixelsPerStud).toBe(64)
	for i, id in IDS do
		local label = gui:FindFirstChild(`E{i}`)
		expect(label.Image).toBe(id)
		expect(label.Size.X.Scale).toBe(0.25)
		expect(label.Position.X.Scale).toBe((i - 1) / 4)
	end
	-- 今の高札には触れない
	expect(place.kosatsu.Ita.CFrame.Position.X).toBe(3)
	expect(#place.kosatsu:GetChildren()).toBe(1)
end)

test("置き直すと、前の物は ServerStorage へ移す（消さない）", function()
	local place = makePlace()
	LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, KIHON)
	local first = place.lobby:FindFirstChild("Kosatsu2")
	LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, { sukima = 4, muki = 20, takasa = 0 })
	local second = place.lobby:FindFirstChild("Kosatsu2")
	expect(second == first).toBe(false)
	expect(place.serverStorage.LobbyKosatsu2Hokan.kai1:FindFirstChild("Kosatsu2") == first).toBe(true)
end)

test(
	"SUKIMA が負なら今ある 2 枚目の場所のまま置き直す（無ければ間 4）。柱は今の高札の柱の下の端まで延ばす（#422）",
	function()
		-- 2 枚目が無ければ間 4。今の高札に柱が無ければ、柱は板の下 2.5 まで
		local place = makePlace()
		local out = LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, { sukima = -1, muki = 0, takasa = 0 })
		expect(string.find(out, "sukima 4.00, posts 2.50 below the board", 1, true) ~= nil).toBe(true)
		local first = place.lobby.Kosatsu2
		expect(first.Ita.CFrame.Position.X).toBeNear(3 + 16 + 1.4 + 4 + 1.4 + 32, 1e-4)
		-- 2 枚目を右へ 10 動かし、今の高札を柱ごと 4 持ち上げた形（柱の下の端は y 0 のまま）から置き直す
		for _, child in first:GetChildren() do
			child.CFrame = child.CFrame + Vector3.new(10, 4, 0)
		end
		place.kosatsu.Ita.CFrame = MOTO_CF + Vector3.new(0, 4, 0)
		part("HashiraHidari", CFrame.new(-13.7, 12, -16), Vector3.new(1.4, 24, 1.4), place.kosatsu)
		expect(LobbyKosatsu2.sukimaOf(place.kosatsu.Ita.CFrame, MOTO_SIZE, first.Ita.CFrame, first.Ita.Size)).toBeNear(
			14,
			1e-4
		)
		local out2 = LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, { sukima = -1, muki = 0, takasa = 0 })
		expect(string.find(out2, "sukima 14.00, posts 6.50 below the board", 1, true) ~= nil).toBe(true)
		local second = place.lobby.Kosatsu2
		expect(second == first).toBe(false)
		expect((second.Ita.CFrame.Position - first.Ita.CFrame.Position).Magnitude < 1e-3).toBe(true)
		local hashira = second.HashiraMigi
		expect(hashira.CFrame.Position.Y - hashira.Size.Y / 2).toBeNear(0, 1e-4)
		expect(hashira.CFrame.Position.Y + hashira.Size.Y / 2).toBeNear(14.5 + 8 + 1.5, 1e-4)
		-- 今の 2 枚目が操作の高札に重なっていたら、間を読まずに止まる
		for _, child in second:GetChildren() do
			child.CFrame = child.CFrame + Vector3.new(-40, 0, 0)
		end
		local out3 = LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, { sukima = -1, muki = 0, takasa = 0 })
		expect(string.find(out3, "STOP: Kosatsu2 now overlaps Kosatsu", 1, true) ~= nil).toBe(true)
		expect(place.lobby.Kosatsu2).toBe(second)
	end
)

test("MODE remove は ServerStorage へ移すだけにする。無ければ何もしない", function()
	local place = makePlace()
	local nashi = LobbyKosatsu2.run(makeEnv(place), "remove", false, IDS, KIHON)
	expect(string.find(nashi, "nothing changed", 1, true) ~= nil).toBe(true)
	LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, KIHON)
	LobbyKosatsu2.run(makeEnv(place), "remove", false, IDS, KIHON)
	expect(place.lobby:FindFirstChild("Kosatsu2")).toBe(nil)
	expect(place.serverStorage.LobbyKosatsu2Hokan.kai1:FindFirstChild("Kosatsu2") ~= nil).toBe(true)
	expect(place.lobby:FindFirstChild("Kosatsu") ~= nil).toBe(true)
end)

test(
	"ID が足りない・形がちがう・プレースがちがう・今の高札が無いときは、何も変えずに止まる",
	function()
		for _, case in
			{
				{ ids = { "rbxassetid://11", "rbxassetid://22", "rbxassetid://33" }, env = {} },
				{ ids = { "rbxassetid://11", "", "rbxassetid://33", "rbxassetid://44" }, env = {} },
				{ ids = IDS, env = { placeId = 1 } },
				{ ids = IDS, env = { isRunning = true } },
			} :: { any }
		do
			local place = makePlace()
			local result = LobbyKosatsu2.run(makeEnv(place, case.env), "place", false, case.ids, KIHON)
			expect(string.find(result, "STOP:", 1, true) ~= nil).toBe(true)
			expect(place.lobby:FindFirstChild("Kosatsu2")).toBe(nil)
		end
		local place = makePlace()
		place.kosatsu.Parent = nil
		local result = LobbyKosatsu2.run(makeEnv(place), "place", false, IDS, KIHON)
		expect(string.find(result, "STOP: Workspace.Lobby.Kosatsu.Ita not found", 1, true) ~= nil).toBe(true)
	end
)

test("TAMESHI はテストプレイのサーバーでだけ通る（プレース ID は問わない）", function()
	local place = makePlace()
	local edit = LobbyKosatsu2.run(makeEnv(place), "place", true, IDS, KIHON)
	expect(string.find(edit, "STOP:", 1, true) ~= nil).toBe(true)
	local play = LobbyKosatsu2.run(makeEnv(place, { isRunning = true, placeId = 0 }), "place", true, IDS, KIHON)
	expect(string.find(play, "placed Workspace.Lobby.Kosatsu2", 1, true) ~= nil).toBe(true)
end)
