--!strict
-- ロビーの出る位置の向きを回す道具（lobby_deru_muki.luau）の検査（#368）。向きだけを回し、控えから何度流しても同じ角度になり、
-- 戻せること。Studio での見え方（出た直後に柱が画面に入るか）の確かめの代わりにはしない
local LobbyDeruMuki = require("./lobby_deru_muki")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame

local function part(name: string, cframe: any, parent: any): any
	local created = Instance.new("Part")
	created.Name = name
	created.Size = Vector3.new(12, 1, 12)
	created.CFrame = cframe
	created.Parent = parent
	return created
end

-- 今のプレースと同じ形（出る位置は原点で北向き、出陣の庭は西、高札は北）
local function makePlace(): any
	local workspace = Instance.new("Folder")
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = workspace
	local spawn = part("SpawnLocation", CFrame.new(0, 1.5, 0), lobby)
	local boshu = Instance.new("Folder")
	boshu.Name = "Boshu"
	boshu.Parent = lobby
	part("Niwa1", CFrame.new(-30, 0.7, -4), boshu)
	part("Niwa2", CFrame.new(-50, 0.7, -4), boshu)
	part("Niwa3", CFrame.new(-40, 0.7, -24), boshu)
	local kosatsu = Instance.new("Model")
	kosatsu.Name = "Kosatsu"
	kosatsu.Parent = lobby
	part("Ita", CFrame.new(3, 10.5, -16), kosatsu)
	return {
		env = { placeId = LobbyDeruMuki.PLACE_ID, isRunning = false, workspace = workspace },
		spawn = spawn,
		lobby = lobby,
	}
end

local function hogaku(v: any): number
	return math.deg(math.atan2(-v.X, -v.Z))
end

test("角度は北向きを 0 とし、左（西）が正。真西は 90、真東は -90、真南は 180", function()
	local look = Vector3.new(0, 0, -1)
	local o = Vector3.new(0, 0, 0)
	expect(LobbyDeruMuki.kakudo(look, o, Vector3.new(-10, 0, 0))).toBeNear(90, 1e-9)
	expect(LobbyDeruMuki.kakudo(look, o, Vector3.new(10, 0, 0))).toBeNear(-90, 1e-9)
	expect(LobbyDeruMuki.kakudo(look, o, Vector3.new(0, 0, 10))).toBeNear(180, 1e-9)
	expect(LobbyDeruMuki.kakudo(look, o, Vector3.new(0, 5, -10))).toBeNear(0, 1e-9)
end)

test("左へ回すと、向きが左へ muki 度回り、位置は変わらない", function()
	local moto = CFrame.new(3, 1.5, 4)
	local ato = LobbyDeruMuki.mawasu(moto, 25)
	expect(hogaku(ato.LookVector)).toBeNear(25, 0.01)
	expect((ato.Position - moto.Position).Magnitude).toBeNear(0, 1e-9)
end)

test(
	"今の庭の置き方では、北向きの時 Niwa3 が左 57 度で、左へ 25 度回すと 32 度（ipad の画面の端 45 度の内）になる",
	function()
		local p = makePlace()
		local look = Vector3.new(0, 0, -1)
		local me = Vector3.new(0, 1.5, 0)
		local niwa3 = Vector3.new(-40, 0.7, -24)
		expect(math.round(LobbyDeruMuki.kakudo(look, me, niwa3))).toBe(59)
		local ato = LobbyDeruMuki.mawasu(p.spawn.CFrame, 25)
		expect(math.round(LobbyDeruMuki.kakudo(ato.LookVector, me, niwa3))).toBe(34)
		-- カメラ（体の後ろ 12.5）から見ると角度は小さい
		local ushiro = me - Vector3.new(ato.LookVector.X, 0, ato.LookVector.Z).Unit * LobbyDeruMuki.USHIRO
		expect(LobbyDeruMuki.kakudo(ato.LookVector, ushiro, niwa3) < 34).toBe(true)
	end
)

test("check は何も変えない", function()
	local p = makePlace()
	local before = p.spawn.CFrame
	local out = LobbyDeruMuki.run(p.env, "check", 25)
	expect(string.find(out, "check: nothing changed", 1, true) ~= nil).toBe(true)
	expect(p.spawn.CFrame == before).toBe(true)
	expect(p.spawn:GetAttribute(LobbyDeruMuki.MAE)).toBe(nil)
end)

test(
	"place は元を控えて左へ回し、何度流しても控えからの角度になる。modosu で元へ戻る",
	function()
		local p = makePlace()
		local moto = p.spawn.CFrame
		LobbyDeruMuki.run(p.env, "place", 25)
		expect(hogaku(p.spawn.CFrame.LookVector)).toBeNear(25, 0.01)
		expect(p.spawn:GetAttribute(LobbyDeruMuki.MAE) == moto).toBe(true)
		expect(p.spawn:GetAttribute(LobbyDeruMuki.MUKI)).toBe(25)
		LobbyDeruMuki.run(p.env, "place", 25)
		expect(hogaku(p.spawn.CFrame.LookVector)).toBeNear(25, 0.01)
		LobbyDeruMuki.run(p.env, "place", 30)
		expect(hogaku(p.spawn.CFrame.LookVector)).toBeNear(30, 0.01)
		expect((p.spawn.CFrame.Position - moto.Position).Magnitude).toBeNear(0, 1e-6)
		local out = LobbyDeruMuki.run(p.env, "modosu", 25)
		expect(string.find(out, "restored", 1, true) ~= nil).toBe(true)
		expect(p.spawn.CFrame == moto).toBe(true)
		expect(p.spawn:GetAttribute(LobbyDeruMuki.MAE)).toBe(nil)
		expect(p.spawn:GetAttribute(LobbyDeruMuki.MUKI)).toBe(nil)
	end
)

test(
	"プレース ID が違う・テストプレイ中・控えの無い modosu は、何も変えずに止まる",
	function()
		local p = makePlace()
		local before = p.spawn.CFrame
		local env = p.env
		expect(
			string.find(
				LobbyDeruMuki.run({ placeId = 1, isRunning = false, workspace = env.workspace }, "place", 25),
				"stopped",
				1,
				true
			) ~= nil
		).toBe(true)
		expect(
			string.find(
				LobbyDeruMuki.run({ placeId = env.placeId, isRunning = true, workspace = env.workspace }, "place", 25),
				"stopped",
				1,
				true
			) ~= nil
		).toBe(true)
		expect(string.find(LobbyDeruMuki.run(env, "modosu", 25), "stopped", 1, true) ~= nil).toBe(true)
		expect(p.spawn.CFrame == before).toBe(true)
	end
)

test(
	"#422 の並び（出陣の庭が正面、高札がその奥）では、正面へ戻すと真ん中の庭が真正面で、左右の庭と操作の高札も画面に入る",
	function()
		local p = makePlace()
		-- lobby_teien.luau の BOSHU_AREA と、lobby_kosatsu_oku.luau が決める板の中心
		for name, x in { Niwa1 = -22, Niwa2 = 0, Niwa3 = 22 } do
			p.lobby.Boshu[name].CFrame = CFrame.new(x, 1.12, -20)
		end
		p.lobby.Kosatsu.Ita.CFrame = CFrame.new(-18.43, 16, -42.5)
		LobbyDeruMuki.run(p.env, "place", 25)
		local out = LobbyDeruMuki.run(p.env, "modosu", 25)
		expect(string.find(out, "after modosu: heading 0 deg", 1, true) ~= nil).toBe(true)
		expect(string.find(out, "Boshu.Niwa2: 0 deg from spawn, 0 deg from camera", 1, true) ~= nil).toBe(true)
		-- 左が正。カメラ（体の 12.5 後ろ）から、庭の柱は 34 度、操作の高札の板の中心は 19 度（画面の端は ipad で 45 度）
		expect(string.find(out, "Boshu.Niwa1: 48 deg from spawn, 34 deg from camera", 1, true) ~= nil).toBe(true)
		expect(string.find(out, "Boshu.Niwa3: -48 deg from spawn, -34 deg from camera", 1, true) ~= nil).toBe(true)
		expect(string.find(out, "Kosatsu.Ita: 23 deg from spawn, 19 deg from camera", 1, true) ~= nil).toBe(true)
		expect(p.spawn.CFrame.LookVector.Z).toBeNear(-1, 1e-6)
	end
)

test("TAMESHI はテストプレイのサーバーでだけ通る（プレース ID は問わない）", function()
	local p = makePlace()
	LobbyDeruMuki.run(p.env, "place", 25)
	local edit = LobbyDeruMuki.run(p.env, "modosu", 25, true)
	expect(string.find(edit, "stopped: TAMESHI is true but this is Edit", 1, true) ~= nil).toBe(true)
	expect(hogaku(p.spawn.CFrame.LookVector)).toBeNear(25, 0.01)
	local play = LobbyDeruMuki.run({ placeId = 0, isRunning = true, workspace = p.env.workspace }, "modosu", 25, true)
	expect(string.find(play, "restored", 1, true) ~= nil).toBe(true)
	expect(p.spawn.CFrame.LookVector.Z).toBeNear(-1, 1e-6)
end)
