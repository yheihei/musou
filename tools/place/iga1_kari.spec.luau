--!strict
-- 伊賀1の仮版を置く道具（iga1_kari.luau）の検査（#179 の PM判断 2026-10-18）。
-- @lune/roblox のインスタンスで今のプレースと同じ形の区画（床・範囲・出撃地点、ほかの区画とロビー）を組み、
-- 初回・再実行・競合・途中失敗・誤プレース・テストプレイ中で、前の状態を失わないことを確かめる。
-- 床の当たりは、模型の床と通れない物の箱で見る（Studio では Raycast と GetPartBoundsInBox）
local roblox = require("@lune/roblox")
local Haichi = require("../../src/shared/Haichi")
local Iga1Kari = require("./iga1_kari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame

local OWNED = { "Kyoten", "Tsunagari", "TaihiChiten", "RakusekiChiten", "DaikakeiChiiki" }

type Place = {
	game: any,
	workspace: any,
	serverStorage: any,
	stages: any,
	kukaku: any,
	mejirushi: any,
	floor: any,
	bounds: any,
	-- 床として当たる部品と、通れない物として当たる部品
	ground: { any },
	obstacles: { any },
	terrainCells: number,
	-- 取り消しの記録の呼ばれ方
	recordings: { string },
	clock: number,
}

local function folder(name: string, parent: any): any
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = parent
	return created
end

local function block(name: string, size: any, cframe: any, parent: any, collide: boolean): any
	local created = Instance.new("Part")
	created.Name = name
	created.Size = size
	created.CFrame = cframe
	created.Anchored = true
	created.CanCollide = collide
	created.CanTouch = collide
	created.CanQuery = collide
	created.Parent = parent
	return created
end

-- 2026-10-18 のプレースの床と範囲を北へ延ばした形（伊賀1は床 1100 × 1620、Z の中心 -110、上の面 y = 0、範囲、出撃地点4つだけ）
local function makePlace(): Place
	local game = Instance.new("DataModel")
	local workspace = game:GetService("Workspace")
	local serverStorage = game:GetService("ServerStorage")
	local stages = folder("Stages", workspace)
	local kukaku = folder("Iga1", stages)
	local mejirushi = folder("Mejirushi", kukaku)
	local bounds = block("Bounds", Vector3.new(1100, 200, 1620), CFrame.new(3000, 60, -110), mejirushi, false)
	bounds:AddTag("Mejirushi")
	local chiten = folder("ShutsugekiChiten", mejirushi)
	for index, x in { -18, -6, 6, 18 } do
		local at = Vector3.new(3000 + x, 0.5, 440)
		local spawn =
			block(tostring(index), Vector3.new(4, 1, 4), CFrame.lookAt(at, at + Vector3.new(0, 0, -1)), chiten, false)
		spawn:AddTag("Mejirushi")
	end
	local floor = block("Floor", Vector3.new(1100, 4, 1620), CFrame.new(3000, -2, -110), kukaku, true)
	local testZone = folder("Test", stages)
	local testMejirushi = folder("Mejirushi", testZone)
	local testBounds = block("Bounds", Vector3.new(400, 200, 400), CFrame.new(-3000, 60, 0), testMejirushi, false)
	testBounds:AddTag("Mejirushi")
	local testFloor = block("Floor", Vector3.new(400, 4, 400), CFrame.new(-3000, -2, 0), testZone, true)
	local lobby = folder("Lobby", workspace)
	block("SpawnLocation", Vector3.new(12, 1, 12), CFrame.new(0, 0.5, 0), lobby, true)
	return {
		game = game,
		workspace = workspace,
		serverStorage = serverStorage,
		stages = stages,
		kukaku = kukaku,
		mejirushi = mejirushi,
		floor = floor,
		bounds = bounds,
		ground = { floor, testFloor },
		obstacles = {},
		terrainCells = 0,
		recordings = {},
		clock = 0,
	}
end

local function inWorld(place: Place, part: any): boolean
	return part.CanCollide and part:IsDescendantOf(place.workspace)
end

local function makeEnv(place: Place, overrides: { [string]: any }?): Iga1Kari.Env
	local env: { [string]: any } = {
		placeId = Iga1Kari.PLACE_ID,
		isStudio = true,
		isEdit = true,
		isRunning = false,
		isServer = false,
		workspace = place.workspace,
		serverStorage = place.serverStorage,
		haichi = Haichi,
		haichiError = nil,
		raycastDown = function(x: number, z: number, fromY: number): (number?, any)
			local bestY, best = nil, nil
			for _, piece in place.ground do
				if inWorld(place, piece) then
					local position, size = piece.CFrame.Position, piece.Size
					local top = position.Y + size.Y / 2
					if
						math.abs(x - position.X) <= size.X / 2
						and math.abs(z - position.Z) <= size.Z / 2
						and top <= fromY
						and (bestY == nil or top > bestY)
					then
						bestY, best = top, piece
					end
				end
			end
			return bestY, best
		end,
		obstacles = function(cframe: any, size: any): { any }
			local found = {}
			local center = cframe.Position
			for _, piece in place.obstacles do
				if inWorld(place, piece) then
					local position, extent = piece.CFrame.Position, piece.Size
					if
						math.abs(center.X - position.X) <= (size.X + extent.X) / 2
						and math.abs(center.Y - position.Y) <= (size.Y + extent.Y) / 2
						and math.abs(center.Z - position.Z) <= (size.Z + extent.Z) / 2
					then
						table.insert(found, piece)
					end
				end
			end
			return found
		end,
		terrainCells = function(): number
			return place.terrainCells
		end,
		recording = {
			begin = function(): string?
				table.insert(place.recordings, "begin")
				return "rec"
			end,
			finish = function(_id: string, commit: boolean)
				table.insert(place.recordings, if commit then "commit" else "cancel")
			end,
		},
		now = function(): string
			place.clock += 1
			return `20261018-1700{string.format("%02d", place.clock)}`
		end,
		print = function(_message: string) end,
		warn = function(_message: string) end,
	}
	for key, value in overrides or {} do
		env[key] = if value == "nil" then nil else value
	end
	return env :: any
end

local function options(overrides: { [string]: any }?): Iga1Kari.Options
	local result: { [string]: any } = { mode = "place", tameshi = false }
	for key, value in overrides or {} do
		result[key] = value
	end
	return result :: any
end

local function run(place: Place, envOverrides: { [string]: any }?, optionOverrides: { [string]: any }?): Iga1Kari.Result
	return Iga1Kari.run(makeEnv(place, envOverrides), options(optionOverrides))
end

-- プレースの中身（Workspace と ServerStorage の子孫の名前・種類・形・位置・色・当たり判定・Attribute・タグ）を並べた文
local function dump(place: Place): string
	local lines = {}
	for _, root in { place.workspace, place.serverStorage } do
		for _, instance in root:GetDescendants() do
			local line = `{instance:GetFullName()}|{instance.ClassName}`
			if instance:IsA("BasePart") then
				local components = { instance.CFrame:GetComponents() }
				for index, value in components do
					components[index] = string.format("%.3f", value)
				end
				line ..= `|{instance.Size}|{table.concat(components, ",")}|{instance.Color}|{instance.Material.Name}`
				line ..= `|{instance.Transparency}|{instance.Anchored}{instance.CanCollide}{instance.CanTouch}{instance.CanQuery}`
			end
			local attributes = {}
			for key, value in instance:GetAttributes() do
				table.insert(attributes, `{key}={tostring(value)}`)
			end
			table.sort(attributes)
			local tags = instance:GetTags()
			table.sort(tags)
			table.insert(lines, `{line}|{table.concat(attributes, ";")}|{table.concat(tags, ";")}`)
		end
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

local function hasProblem(result: Iga1Kari.Result, text: string): boolean
	for _, problem in result.problems do
		if string.find(problem, text, 1, true) then
			return true
		end
	end
	return false
end

local function expectProblem(result: Iga1Kari.Result, text: string)
	if not hasProblem(result, text) then
		error(`止めた理由に「{text}」が無い: {table.concat(result.problems, "／")}`, 2)
	end
end

-- 何も変えずに止まった
local function expectStopped(place: Place, before: string, result: Iga1Kari.Result, text: string)
	expect(result.ok).toBe(false)
	expect(result.rolledBack).toBe(false)
	expectProblem(result, text)
	if dump(place) ~= before then
		error("止まったのにプレースの中身が変わった", 2)
	end
end

-- 前に置いた物の参照（再実行・途中失敗で、同じインスタンスが元の場所にあるかを見る）
local function ownedFolders(place: Place): { [string]: any }
	local result = {}
	for _, name in OWNED do
		result[name] = place.mejirushi:FindFirstChild(name)
	end
	result.KariSenjo = place.kukaku:FindFirstChild("KariSenjo")
	return result
end

local function partsIn(root: any): number
	local count = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

-- 初回

test("初回: 目印 38 と装飾 276 を置き、前に置いた物の保管は作らない", function()
	local place = makePlace()
	local result = run(place)
	expect(result.ok).toBe(true)
	expect(result.stage).toBe("done")
	expect(result.counts).toEqual({
		Kyoten = 11,
		Tsunagari = 11,
		TaihiChiten = 3,
		RakusekiChiten = 5,
		DaikakeiChiiki = 3,
	})
	expect(result.decor).toBe(276)
	expect(result.replaced).toBe(0)
	expect(result.backup).toBe(nil)
	expect(place.serverStorage:FindFirstChild("Iga1KariHokan")).toBe(nil)
	local placed = ownedFolders(place)
	for name, found in placed do
		expect(found ~= nil).toBe(true)
		expect(found:GetAttribute("Iga1Kari")).toBe(Iga1Kari.VERSION)
		local hash, count = Iga1Kari.fingerprint(found)
		expect(found:GetAttribute("Iga1KariHash")).toBe(hash)
		expect(found:GetAttribute("Iga1KariKazu")).toBe(count)
		expect(found.Parent).toBe(if name == "KariSenjo" then place.kukaku else place.mejirushi)
	end
	expect(#place.mejirushi.Kyoten:GetChildren()).toBe(11)
	expect(#place.mejirushi.Tsunagari:GetChildren()).toBe(13)
	expect(partsIn(place.kukaku.KariSenjo)).toBe(276)
end)

test(
	"初回: 床・範囲・出撃地点・ほかの区画・ロビーは同じインスタンスのまま変えない",
	function()
		local place = makePlace()
		local floor, bounds = place.floor, place.bounds
		local function others(): string
			local lines = {}
			for _, root in
				{
					place.floor,
					place.bounds,
					place.mejirushi.ShutsugekiChiten,
					place.stages.Test,
					place.workspace.Lobby,
				}
			do
				table.insert(lines, `{root:GetFullName()}={Iga1Kari.fingerprint(root)}`)
			end
			return table.concat(lines, "\n")
		end
		local before = others()
		expect(run(place).ok).toBe(true)
		expect(place.kukaku.Floor).toBe(floor)
		expect(place.mejirushi.Bounds).toBe(bounds)
		expect(others()).toBe(before)
	end
)

test(
	"初回: 置いた部品はどれも固定で当たり判定・接触・空間クエリが切れ、目印にだけタグ Mejirushi、旗の布に KyotenIro",
	function()
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		for name, root in ownedFolders(place) do
			for _, descendant in root:GetDescendants() do
				if descendant:IsA("BasePart") then
					expect(descendant.Anchored).toBe(true)
					expect(descendant.CanCollide).toBe(false)
					expect(descendant.CanTouch).toBe(false)
					expect(descendant.CanQuery).toBe(false)
					expect(descendant:HasTag("Mejirushi")).toBe(name ~= "KariSenjo")
					if descendant:HasTag("KyotenIro") then
						expect(type(descendant:GetAttribute("Kyoten"))).toBe("string")
					end
				else
					expect(descendant.ClassName).toBe("Folder")
				end
			end
		end
		local flags = 0
		for _, descendant in place.kukaku.KariSenjo.Hata:GetChildren() do
			if descendant:HasTag("KyotenIro") then
				flags += 1
			end
		end
		expect(flags).toBe(44)
	end
)

test(
	"初回: 置いた目印はゲームの検証（構成との突き合わせ・落石地点・退避地点）を通る",
	function()
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		local haichi = Haichi.get("Iga1") :: Haichi.Haichi
		local names, routes = {}, {}
		for _, child in place.mejirushi.Kyoten:GetChildren() do
			table.insert(names, child.Name)
		end
		for _, route in place.mejirushi.Tsunagari:GetChildren() do
			table.insert(routes, { kyotenA = route:GetAttribute("KyotenA"), kyotenB = route:GetAttribute("KyotenB") })
		end
		expect(Haichi.compareMejirushi(haichi, names, routes)).toEqual({})
		local rakuseki = {}
		for _, child in place.mejirushi.RakusekiChiten:GetChildren() do
			table.insert(
				rakuseki,
				{ id = child.Name, kyotenA = child:GetAttribute("KyotenA"), kyotenB = child:GetAttribute("KyotenB") }
			)
		end
		local _, rakusekiProblems = Haichi.checkRakusekiChiten(haichi, rakuseki)
		expect(rakusekiProblems).toEqual({})
		local taihi = {}
		for _, child in place.mejirushi.TaihiChiten:GetChildren() do
			table.insert(taihi, { id = child.Name, kyoten = child:GetAttribute("Kyoten") })
			-- 下の面を床（y = 0）に合わせる。向き（北）は Studio で確かめる
			-- （Lune 0.10.5 の CFrame.lookAt は z の向きの目標で LookVector が逆になり、Roblox と合わない）
			expect(child.CFrame.Position.Y - child.Size.Y / 2).toBeNear(0, 1e-3)
		end
		local _, taihiProblems = Haichi.checkTaihiChiten(haichi, taihi)
		expect(taihiProblems).toEqual({})
	end
)

test(
	"初回: 大火計地域の目印は中心・大きさ・向き（前の向きが yaw）で置き、D2 は門前–川辺の道の上で道に沿う（#124）",
	function()
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		local chiiki = place.mejirushi.DaikakeiChiiki
		expect(#chiiki:GetChildren()).toBe(#Iga1Kari.HAICHI.daikakei)
		for _, item in Iga1Kari.HAICHI.daikakei do
			local part = chiiki[item.id]
			expect(part.Size).toEqual(Vector3.new(item.sizeX, 2, item.sizeZ))
			local position, look = part.CFrame.Position, part.CFrame.LookVector
			expect(position.X).toBeNear(3000 + item.x, 1e-3)
			expect(position.Z).toBeNear(item.z, 1e-3)
			expect(position.Y - part.Size.Y / 2).toBeNear(0, 1e-3)
			expect(look.X).toBeNear(math.sin(math.rad(item.yaw)), 1e-4)
			expect(look.Y).toBeNear(0, 1e-4)
			expect(look.Z).toBeNear(-math.cos(math.rad(item.yaw)), 1e-4)
		end
		-- ゲームと同じ、目印の中の座標での判定（DaikakeiService）。門前の中心と経由点 (170, 220) の間の道の真ん中は中で、
		-- 前の D2 の中心（門前の北 (0, 215)）と門前の中心は外
		local d2 = chiiki.D2
		local function naka(x: number, z: number): boolean
			local offset = d2.CFrame:PointToObjectSpace(Vector3.new(3000 + x, d2.CFrame.Position.Y, z))
			return math.abs(offset.X) <= d2.Size.X / 2 and math.abs(offset.Z) <= d2.Size.Z / 2
		end
		expect(naka(85, 260)).toBe(true)
		expect(naka(0, 215)).toBe(false)
		expect(naka(0, 300)).toBe(false)
	end
)

test("初回: 取り消しの記録を1つ作って閉じ、床の検査の結果を残す", function()
	local place = makePlace()
	local result = run(place)
	expect(place.recordings).toEqual({ "begin", "commit" })
	expect(result.recording).toBe("commit")
	expect(#result.notes).toBe(1)
	expect(string.find(result.notes[1], "床の検査", 1, true) ~= nil).toBe(true)
	expect(string.find(result.notes[1], "Workspace.Stages.Iga1.Floor", 1, true) ~= nil).toBe(true)
end)

-- 再実行

test(
	"再実行: 前に置いた物を ServerStorage.Iga1KariHokan へ移して残し、同じ中身を置き直す",
	function()
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		local old = ownedFolders(place)
		local oldHashes = {}
		for name, found in old do
			oldHashes[name] = found:GetAttribute("Iga1KariHash")
		end
		local result = run(place)
		expect(result.ok).toBe(true)
		expect(result.replaced).toBe(6)
		local hokan = place.serverStorage:FindFirstChild("Iga1KariHokan")
		expect(hokan ~= nil).toBe(true)
		expect(hokan:GetAttribute("Iga1KariHokan")).toBe(true)
		expect(#hokan:GetChildren()).toBe(1)
		local backup = hokan:GetChildren()[1]
		expect(result.backup).toBe(backup:GetFullName())
		local new = ownedFolders(place)
		for name, found in old do
			-- 前の物は消さずに保管へ移り、元の場所が残る
			expect(found.Parent).toBe(backup)
			expect(found:GetAttribute("Iga1KariMoto")).toBe(
				if name == "KariSenjo" then "Workspace.Stages.Iga1" else "Workspace.Stages.Iga1.Mejirushi"
			)
			expect(Iga1Kari.fingerprint(found)).toBe(oldHashes[name])
			-- 新しい物は別のインスタンスで、同じ中身
			expect(new[name] ~= found).toBe(true)
			expect(new[name]:GetAttribute("Iga1KariHash")).toBe(oldHashes[name])
		end
	end
)

test("再実行を重ねると保管は回ごとに増え、どの回も消さない", function()
	local place = makePlace()
	for _ = 1, 3 do
		expect(run(place).ok).toBe(true)
	end
	expect(#place.serverStorage.Iga1KariHokan:GetChildren()).toBe(2)
	for _, backup in place.serverStorage.Iga1KariHokan:GetChildren() do
		expect(#backup:GetChildren()).toBe(6)
	end
end)

test(
	"再実行: 前の版（2026-10-18.2。大火計地域 D2 が門前の北）で置いた物も保管へ移して残し、今の版の D2 で置き直す（#124）",
	function()
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		-- 前の版の道具が置いたのと同じ物にする（D2 は (0, 215) の 110 × 50、向きなし）。中身の印は置いた物から取り直す
		local d2 = place.mejirushi.DaikakeiChiiki.D2
		d2.Size = Vector3.new(110, 2, 50)
		d2.CFrame = CFrame.new(3000, 1, 215)
		for _, found in ownedFolders(place) do
			found:SetAttribute("Iga1Kari", "2026-10-18.2")
			local hash, count = Iga1Kari.fingerprint(found)
			found:SetAttribute("Iga1KariHash", hash)
			found:SetAttribute("Iga1KariKazu", count)
		end
		local result = run(place)
		expect(result.ok).toBe(true)
		expect(result.replaced).toBe(6)
		local backup = place.serverStorage.Iga1KariHokan:GetChildren()[1]
		expect(backup.DaikakeiChiiki:GetAttribute("Iga1Kari")).toBe("2026-10-18.2")
		expect(backup.DaikakeiChiiki.D2.CFrame.Position).toEqual(Vector3.new(3000, 1, 215))
		local placed = place.mejirushi.DaikakeiChiiki
		expect(placed:GetAttribute("Iga1Kari")).toBe(Iga1Kari.VERSION)
		expect(Iga1Kari.VERSION ~= "2026-10-18.2").toBe(true)
		expect(placed.D2.Size).toEqual(Vector3.new(40, 2, 76))
		-- 今の版で置いた物は、次の再実行でも置き直せる
		expect(run(place).ok).toBe(true)
	end
)

-- 競合

test(
	"競合: 印の無い同じ名前のフォルダ（手で置いた物）があれば、何も変えずに止まる",
	function()
		for _, name in { "Kyoten", "Tsunagari", "KariSenjo" } do
			local place = makePlace()
			local parent = if name == "KariSenjo" then place.kukaku else place.mejirushi
			local hand = folder(name, parent)
			block("Tede", Vector3.new(2, 2, 2), CFrame.new(3000, 1, 0), hand, false)
			local before = dump(place)
			local result = run(place)
			expectStopped(place, before, result, "この道具の印（Attribute の Iga1Kari）が無い")
			expect(parent:FindFirstChild(name)).toBe(hand)
			-- 手で置いた物は前に置いた物に数えない（一部だけある、とは言わない）
			expect(hasProblem(result, "一部だけある")).toBe(false)
		end
		-- 前に置いた物のうち1つだけが手で置いた物に替わっていれば、一部だけあるとも言う
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		place.kukaku.KariSenjo.Parent = nil
		folder("KariSenjo", place.kukaku)
		local before = dump(place)
		local result = run(place)
		expectStopped(place, before, result, "この道具の印（Attribute の Iga1Kari）が無い")
		expectProblem(result, "前に置いた物が一部だけある（KariSenjo が無い）")
	end
)

test(
	"競合: 前に置いた物を手で直していたら（動かす・足す・名前を変える・消す）、何も変えずに止まる",
	function()
		local edits = {
			function(place: Place)
				local fence = place.kukaku.KariSenjo.Saku:GetChildren()[1]
				fence.CFrame = fence.CFrame + Vector3.new(0, 0, 3)
			end,
			function(place: Place)
				block("Tede", Vector3.new(2, 2, 2), CFrame.new(3000, 1, 0), place.kukaku.KariSenjo.Hako, false)
			end,
			function(place: Place)
				place.mejirushi.Kyoten.Monzen.Name = "Monzen2"
			end,
			function(place: Place)
				place.mejirushi.RakusekiChiten.R5:Destroy()
			end,
			function(place: Place)
				place.mejirushi.TaihiChiten.T1:SetAttribute("Kyoten", "Monzen")
			end,
		}
		for _, edit in edits do
			local place = makePlace()
			expect(run(place).ok).toBe(true)
			edit(place)
			local before = dump(place)
			expectStopped(place, before, run(place), "の中身が置いたときと違う（子孫 ")
		end
	end
)

test(
	"出撃のときにサーバーが下げた飾りの床は中身の印を変えず、手で動かした床は変える",
	function()
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		local kazari = place.kukaku.KariSenjo
		local before = Iga1Kari.fingerprint(kazari)
		local ban = kazari.Hiroba:GetChildren()[1]
		ban:SetAttribute("YukaSageta", 0.1)
		ban.CFrame -= Vector3.new(0, 0.1, 0)
		expect((Iga1Kari.fingerprint(kazari))).toBe(before)
		ban:SetAttribute("YukaSageta", nil)
		expect((Iga1Kari.fingerprint(kazari)) ~= before).toBe(true)
	end
)

test("競合: 印の型・版が違う、印はあるが中身の印が無いときは止まる", function()
	local cases = {
		{ value = 1, text = "が文字列でない" },
		{ value = "2026-10-18", text = "の版 2026-10-18 は" },
		{ value = "2099-01-01", text = "の版 2099-01-01 は" },
	}
	for _, case in cases do
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		place.mejirushi.Kyoten:SetAttribute("Iga1Kari", case.value)
		local before = dump(place)
		expectStopped(place, before, run(place), case.text)
	end
	local place = makePlace()
	expect(run(place).ok).toBe(true)
	place.kukaku.KariSenjo:SetAttribute("Iga1KariHash", nil)
	local before = dump(place)
	expectStopped(place, before, run(place), "置いたときの中身の印（Iga1KariHash・Iga1KariKazu）が無い")
end)

test(
	"競合: 同じ名前が2つある・一部だけある・置いた回が混ざる・決まった場所の外に印の付いた物があるときは止まる",
	function()
		do
			local place = makePlace()
			expect(run(place).ok).toBe(true)
			local copy = place.mejirushi.Kyoten:Clone()
			copy.Parent = place.mejirushi
			local before = dump(place)
			expectStopped(place, before, run(place), "に Kyoten が 2 個ある")
		end
		do
			local place = makePlace()
			expect(run(place).ok).toBe(true)
			place.kukaku.KariSenjo.Parent = place.workspace
			local before = dump(place)
			expectStopped(place, before, run(place), "前に置いた物が一部だけある（KariSenjo が無い）")
		end
		do
			local place = makePlace()
			expect(run(place).ok).toBe(true)
			place.mejirushi.Kyoten:SetAttribute("Iga1KariKai", "20261017-000000")
			local before = dump(place)
			expectStopped(place, before, run(place), "置いた回（Attribute の Iga1KariKai）が混ざっている")
		end
		do
			local place = makePlace()
			local stray = folder("Kyoten", place.kukaku)
			stray:SetAttribute("Iga1Kari", Iga1Kari.VERSION)
			local before = dump(place)
			expectStopped(
				place,
				before,
				run(place),
				"にこの道具の印が付いている（決まった場所の外）"
			)
		end
	end
)

test("競合: ServerStorage.Iga1KariHokan を手で作っていたら（印が無い）止まる", function()
	local place = makePlace()
	expect(run(place).ok).toBe(true)
	folder("Iga1KariHokan", place.serverStorage)
	local before = dump(place)
	expectStopped(place, before, run(place), "ServerStorage.Iga1KariHokan にこの道具の印が無い")
end)

-- 途中失敗

test("途中失敗: 組む途中で失敗しても、プレースは何も変わらない", function()
	local place = makePlace()
	local before = dump(place)
	local result = run(place, nil, { failAt = "build" })
	expectStopped(place, before, result, "build の段で失敗した（何も変えていない）")
	expect(place.recordings).toEqual({})
end)

test(
	"途中失敗: 置き直しの途中（保管の後・置いた後・置いた後の確認）で失敗したら、前に置いた物を元の場所へ戻す",
	function()
		for _, stage in { "backup", "parent", "verify" } do
			local place = makePlace()
			expect(run(place).ok).toBe(true)
			local old = ownedFolders(place)
			place.recordings = {}
			local before = dump(place)
			local result = run(place, nil, { failAt = stage })
			expect(result.ok).toBe(false)
			expect(result.rolledBack).toBe(true)
			expect(result.stage).toBe("swap")
			expectProblem(result, `検査用の途中失敗（{stage}）`)
			expect(#result.problems).toBe(1)
			expect(result.recording).toBe("cancel")
			expect(place.recordings).toEqual({ "begin", "cancel" })
			-- 同じインスタンスが元の場所に戻り、プレースの中身は置く前と同じ（保管のフォルダも残らない）
			for name, found in ownedFolders(place) do
				expect(found).toBe(old[name])
			end
			expect(dump(place)).toBe(before)
			expect(place.serverStorage:FindFirstChild("Iga1KariHokan")).toBe(nil)
		end
	end
)

test(
	"途中失敗: 前の保管がある再実行で失敗しても、前の保管は残り、今回の保管だけ外す",
	function()
		local place = makePlace()
		expect(run(place).ok).toBe(true)
		expect(run(place).ok).toBe(true)
		local before = dump(place)
		local result = run(place, nil, { failAt = "verify" })
		expect(result.rolledBack).toBe(true)
		expect(dump(place)).toBe(before)
		expect(#place.serverStorage.Iga1KariHokan:GetChildren()).toBe(1)
	end
)

test("途中失敗: 初回の置く途中で失敗したら、何も残さずに戻す", function()
	local place = makePlace()
	local before = dump(place)
	local result = run(place, nil, { failAt = "parent" })
	expect(result.rolledBack).toBe(true)
	expect(dump(place)).toBe(before)
end)

test("途中失敗: 置いた後の確認で床が変わっていたら、置いた物を外して止まる", function()
	local place = makePlace()
	expect(run(place).ok).toBe(true)
	local old = ownedFolders(place)
	local result = run(place, nil, {
		hooks = {
			afterParent = function()
				place.floor.Size = Vector3.new(1100, 4, 1000)
			end,
		},
	})
	expect(result.ok).toBe(false)
	expect(result.rolledBack).toBe(true)
	expectProblem(
		result,
		"床・範囲・出撃地点・ほかの目印・ほかの区画・ロビー・地形のどれかが、置く前と変わった"
	)
	-- この道具は床を戻さないが、置いた物は外して前の物を戻す
	for name, found in ownedFolders(place) do
		expect(found).toBe(old[name])
		expect(found.Parent ~= nil).toBe(true)
	end
	expect(place.serverStorage:FindFirstChild("Iga1KariHokan")).toBe(nil)
end)

test("途中失敗: 置いた後の確認で地形が変わっていても戻す", function()
	local place = makePlace()
	local before = dump(place)
	local result = run(place, nil, {
		hooks = {
			afterParent = function()
				place.terrainCells = 10
			end,
		},
	})
	expect(result.rolledBack).toBe(true)
	expect(dump(place)).toBe(before)
end)

-- 誤プレース・テストプレイ中

test("誤プレース: プレース ID が違えば、何も変えずに止まる", function()
	for _, placeId in { 0, 123 } do
		local place = makePlace()
		local before = dump(place)
		expectStopped(place, before, run(place, { placeId = placeId }), `プレース ID が {placeId}`)
	end
end)

test(
	"テストプレイ中: TAMESHI でなければ止まり、TAMESHI ならサーバーで置ける。クライアントでは止まる",
	function()
		local playing = { isEdit = false, isRunning = true, isServer = true, recording = "nil" }
		do
			local place = makePlace()
			local before = dump(place)
			expectStopped(
				place,
				before,
				run(place, playing),
				"テストプレイ中（止めると消え、保存されない）"
			)
		end
		do
			local place = makePlace()
			local result = run(place, playing, { tameshi = true })
			expect(result.ok).toBe(true)
			expect(result.recording).toBe("none")
			expect(string.find(result.target, "テストプレイのサーバー", 1, true) ~= nil).toBe(true)
		end
		do
			local place = makePlace()
			local before = dump(place)
			local client = { isEdit = false, isRunning = true, isServer = false, recording = "nil" }
			expectStopped(
				place,
				before,
				run(place, client, { tameshi = true }),
				"クライアント表示で流している"
			)
		end
	end
)

test("編集中に TAMESHI が true なら止まる。Studio の外でも止まる", function()
	local place = makePlace()
	local before = dump(place)
	expectStopped(
		place,
		before,
		run(place, nil, { tameshi = true }),
		"TAMESHI が true のまま編集中のプレース"
	)
	expectStopped(place, before, run(place, { isStudio = false }), "Studio の外で流している")
end)

-- 構成・区画・範囲・床

test("構成: Shared.Haichi が無い・Iga1 の構成が無い・食い違うときは止まる", function()
	local place = makePlace()
	local before = dump(place)
	expectStopped(
		place,
		before,
		run(place, { haichi = "nil", haichiError = "モジュールが無い" }),
		"ReplicatedStorage.Shared.Haichi を読めない（モジュールが無い）"
	)
	local noStage = setmetatable({
		get = function(_id: string)
			return nil
		end,
	}, { __index = Haichi })
	expectStopped(place, before, run(place, { haichi = noStage }), "Shared.Haichi に Iga1 の構成が無い")
	local real = Haichi.get("Iga1") :: Haichi.Haichi
	local changed = table.clone(real)
	changed.tsunagari = table.clone(real.tsunagari)
	table.remove(changed.tsunagari)
	local fewer = setmetatable({
		get = function(_id: string)
			return changed
		end,
	}, { __index = Haichi })
	expectStopped(place, before, run(place, { haichi = fewer }), "この道具のつながり")
end)

test("区画: 範囲・床・出撃地点が無いときは止まる", function()
	do
		local place = makePlace()
		place.bounds:Destroy()
		local before = dump(place)
		expectStopped(place, before, run(place), "Mejirushi.Bounds が無い")
	end
	do
		local place = makePlace()
		place.floor:Destroy()
		local before = dump(place)
		expectStopped(place, before, run(place), "Floor が無い（この道具は床を作らない）")
	end
	do
		local place = makePlace()
		place.mejirushi.ShutsugekiChiten:ClearAllChildren()
		local before = dump(place)
		expectStopped(place, before, run(place), "出撃地点が無い")
	end
end)

test("範囲: 区画の範囲に収まらなければ止まる", function()
	local place = makePlace()
	place.bounds.Size = Vector3.new(600, 200, 1400)
	local before = dump(place)
	expectStopped(place, before, run(place), "が区画の範囲からはみ出す")
end)

test(
	"床: 経路・拠点の中・出撃地点・退避地点の下に床が無い、段がある、通れない物があるときは止まる",
	function()
		do
			local place = makePlace()
			place.floor.Size = Vector3.new(1100, 4, 1000)
			local before = dump(place)
			local result = run(place)
			expectStopped(place, before, result, "の下に歩ける床が無い")
			-- 多いときは種類ごとに数をまとめる
			expect(#result.problems <= 8).toBe(true)
			expectProblem(result, "（yuka はほかに")
		end
		do
			local place = makePlace()
			local step = block("Dan", Vector3.new(40, 6, 40), CFrame.new(3000, 3, 400), place.kukaku, true)
			table.insert(place.ground, step)
			local before = dump(place)
			expectStopped(place, before, run(place), "の段がある")
		end
		do
			local place = makePlace()
			local wall = block("Kabe", Vector3.new(30, 10, 2), CFrame.new(3000, 5, 380), place.kukaku, true)
			table.insert(place.obstacles, wall)
			local before = dump(place)
			expectStopped(place, before, run(place), "経路 IgaHonjin-Monzen の (0, ")
			expectProblem(run(place), "に通れない物 Workspace.Stages.Iga1.Kabe がある")
		end
		do
			local place = makePlace()
			local rock = block("Iwa", Vector3.new(6, 6, 6), CFrame.new(3000, 3, 615), place.kukaku, true)
			table.insert(place.obstacles, rock)
			local before = dump(place)
			expectStopped(place, before, run(place), "退避地点 T1 の (0, 615) に通れない物")
		end
	end
)

-- MODE "check"（置く前の確かめ）

test(
	"check: 確かめて組むだけで何も変えず、置けば何を置くかと前に置いた物の数を返す",
	function()
		local place = makePlace()
		local before = dump(place)
		local result = run(place, nil, { mode = "check" })
		expect(result.ok).toBe(true)
		expect(result.decor).toBe(276)
		expect(result.counts.Kyoten).toBe(11)
		expect(result.replaced).toBe(0)
		expect(dump(place)).toBe(before)
		expect(place.recordings).toEqual({})
		expect(run(place).ok).toBe(true)
		local placed = dump(place)
		local again = run(place, nil, { mode = "check" })
		expect(again.ok).toBe(true)
		expect(again.replaced).toBe(6)
		expect(dump(place)).toBe(placed)
		-- 止める条件は place と同じ
		local stopped = run(place, { placeId = 0 }, { mode = "check" })
		expect(stopped.ok).toBe(false)
		local env = makeEnv(place)
		local text = Iga1Kari.report(Iga1Kari.run(env, options({ mode = "check" })), env)
		expect(
			string.find(text, "確かめた（何も変えていない）。置けば 目印: Kyoten 11", 1, true)
				~= nil
		).toBe(true)
		expect(string.find(text, "前に置いた物 6 個は保管へ移る", 1, true) ~= nil).toBe(true)
	end
)

-- MODE "remove"（今回は使わない）

test(
	"remove: この道具が置いた物を保管へ移すだけで消さず、無ければ何も変えない",
	function()
		local place = makePlace()
		local before = dump(place)
		local empty = run(place, nil, { mode = "remove" })
		expect(empty.ok).toBe(true)
		expect(dump(place)).toBe(before)
		expect(run(place).ok).toBe(true)
		local old = ownedFolders(place)
		local result = run(place, nil, { mode = "remove" })
		expect(result.ok).toBe(true)
		expect(result.replaced).toBe(6)
		for name, found in old do
			expect(found.Parent.Parent).toBe(place.serverStorage.Iga1KariHokan)
			expect(ownedFolders(place)[name]).toBe(nil)
		end
	end
)

-- 結果の文

test("結果の文: 置いた・止めた・戻したを1行目で分け、止めた理由を並べる", function()
	local place = makePlace()
	local env = makeEnv(place)
	local placed = Iga1Kari.report(Iga1Kari.run(env, options()), env)
	expect(
		string.find(
			placed,
			"置いた。目印: Kyoten 11、Tsunagari 11、TaihiChiten 3、RakusekiChiten 5、DaikakeiChiiki 3。装飾 276 個",
			1,
			true
		) ~= nil
	).toBe(true)
	expect(string.find(placed, "前に置いた物は無かった（初めて置いた）", 1, true) ~= nil).toBe(true)
	local replaced = Iga1Kari.report(Iga1Kari.run(env, options()), env)
	expect(string.find(replaced, "前に置いた物 6 個を ServerStorage.Iga1KariHokan.", 1, true) ~= nil).toBe(true)
	local stopped = Iga1Kari.report(Iga1Kari.run(makeEnv(place, { placeId = 0 }), options()), env)
	expect(string.find(stopped, "止めた（何も変えていない。止めた段: check）", 1, true) ~= nil).toBe(
		true
	)
	local rolled = Iga1Kari.report(Iga1Kari.run(env, options({ failAt = "verify" })), env)
	expect(
		string.find(rolled, "置き換えの途中で失敗したので、置く前の状態へ戻した", 1, true)
			~= nil
	).toBe(true)
end)

-- 床と範囲を北へ延ばす（MODE の encho。#117 の PM判断 2026-11-04 09:02）

local function maeNoKatachi(place: Place)
	place.floor.Size = Vector3.new(1100, 4, 1400)
	place.floor.CFrame = CFrame.new(3000, -2, 0)
	place.bounds.Size = Vector3.new(1100, 200, 1400)
	place.bounds.CFrame = CFrame.new(3000, 60, 0)
end

test(
	"encho: 延ばす前の形の床と範囲を、南の縁と東西と高さを変えずに北へ 220 延ばす。延ばす前には置けず、延ばせば置け、もう一度流しても何も変えない",
	function()
		local place = makePlace()
		maeNoKatachi(place)
		local before = dump(place)
		local stopped = run(place)
		expect(stopped.ok).toBe(false)
		expect(string.find(table.concat(stopped.problems, "\n"), "区画の範囲からはみ出す", 1, true) ~= nil).toBe(
			true
		)
		expect(dump(place)).toBe(before)

		local result = run(place, nil, { mode = "encho" })
		expect(result.ok).toBe(true)
		expect(place.recordings).toEqual({ "begin", "commit" })
		for _, part in { place.floor, place.bounds } do
			local position = part.CFrame.Position
			expect(part.Size.Z).toBe(1620)
			expect(position.Z).toBe(-110)
			expect(position.Z + part.Size.Z / 2).toBe(700)
			expect(position.Z - part.Size.Z / 2).toBe(-920)
			expect(part.Size.X).toBe(1100)
			expect(position.X).toBe(3000)
		end
		expect(place.floor.Size.Y).toBe(4)
		expect(place.floor.CFrame.Position.Y).toBe(-2)
		expect(place.bounds.Size.Y).toBe(200)
		expect(place.bounds.CFrame.Position.Y).toBe(60)

		local extended = dump(place)
		local again = run(place, nil, { mode = "encho" })
		expect(again.ok).toBe(true)
		expect(string.find(again.notes[1], "もう延ばしてある", 1, true) ~= nil).toBe(true)
		expect(dump(place)).toBe(extended)
		expect(place.recordings).toEqual({ "begin", "commit" })

		expect(run(place).ok).toBe(true)
	end
)

test(
	"encho: 床か範囲が延ばす前と延ばした後のどちらの形でもなければ、どちらも変えずに止める",
	function()
		local place = makePlace()
		maeNoKatachi(place)
		place.floor.Size = Vector3.new(1100, 4, 1500)
		local before = dump(place)
		local result = run(place, nil, { mode = "encho" })
		expect(result.ok).toBe(false)
		expect(
			string.find(
				table.concat(result.problems, "\n"),
				"手で直した物を変えないよう止めた",
				1,
				true
			) ~= nil
		).toBe(true)
		expect(dump(place)).toBe(before)
		expect(place.recordings).toEqual({})
	end
)

test(
	"encho: テストプレイの中では TAMESHI のときだけ流せ、プレース ID が違えば止める",
	function()
		local place = makePlace()
		maeNoKatachi(place)
		local before = dump(place)
		local playing = { isRunning = true, isEdit = false, isServer = true }
		expect(run(place, playing, { mode = "encho" }).ok).toBe(false)
		expect(run(place, { placeId = 0 }, { mode = "encho" }).ok).toBe(false)
		expect(dump(place)).toBe(before)
		expect(run(place, playing, { mode = "encho", tameshi = true }).ok).toBe(true)
		expect(place.floor.Size.Z).toBe(1620)
	end
)
