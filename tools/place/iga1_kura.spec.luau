--!strict
-- 伊賀1の蔵の道具（iga1_kura.luau）の検査（#184）。目印の位置は仮版の道具（iga1_kari.luau）、柵の内の物は景色の道具（iga1_keshiki.luau）の組み立てと、
-- 仮版の旗・木箱の位置で作る。置き場所の決まりと、前の状態を失わないことを確かめる。Studio の見た目の確かめの代わりにはしない
local Iga1Kari = require("./iga1_kari")
local Iga1Keshiki = require("./iga1_keshiki")
local Iga1Kura = require("./iga1_kura")
local roblox = require("@lune/roblox")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect
local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame

local CENTER_X = 3000
local SHUTSUGEKI = { { x = -18, z = 440 }, { x = -6, z = 440 }, { x = 6, z = 440 }, { x = 18, z = 440 } }
local YUKA = { halfX = 550, minZ = -920, maxZ = 700 }

local kyotenList = {}
for _, item in Iga1Kari.HAICHI.kyoten do
	table.insert(kyotenList, { id = item.id, x = item.x, z = item.z, sizeX = item.size, sizeZ = item.size })
end
table.sort(kyotenList, function(a, b)
	return a.id < b.id
end)
local byId = {}
for _, item in kyotenList do
	byId[item.id] = item
end
local tsunagariList = {}
for _, item in Iga1Kari.HAICHI.tsunagari do
	table.insert(tsunagariList, { kyotenA = item.a, kyotenB = item.b, keiyuten = item.keiyuten })
end
local chitenList = {}
for _, point in SHUTSUGEKI do
	table.insert(chitenList, point)
end
for _, item in Iga1Kari.HAICHI.taihi do
	table.insert(chitenList, { x = item.x, z = item.z })
end

local function folder(name: string, parent: any): any
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = parent
	return created
end

local function block(name: string, size: any, cframe: any, parent: any): any
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	return part
end

-- 仮版の旗と木箱（iga1_kari.luau の build と同じ位置）と広場の板
local function makeKari(parent: any): any
	local kari = folder("KariSenjo", parent)
	local hiroba = folder("Hiroba", kari)
	local hata = folder("Hata", kari)
	local hako = folder("Hako", kari)
	for _, item in Iga1Kari.HAICHI.kyoten do
		block(item.id, Vector3.new(item.size, 0.2, item.size), CFrame.new(CENTER_X + item.x, 0.05, item.z), hiroba)
		local inset = item.size / 2 - 4
		local poleHeight = if item.honjin then 20 else 16
		for index, corner in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			local x, z = item.x + corner[1] * inset, item.z + corner[2] * inset
			block(
				`{item.id}-{index}-Sao`,
				Vector3.new(0.6, poleHeight, 0.6),
				CFrame.new(CENTER_X + x, poleHeight / 2, z),
				hata
			)
			block(
				`{item.id}-{index}-Nuno`,
				Vector3.new(0.2, 6, 4),
				CFrame.new(CENTER_X + x, poleHeight - 3.5, z + 2.3),
				hata
			)
		end
		local boxInset = item.size / 2 - 10
		for index, box in
			{
				{ item.x - boxInset, item.z - boxInset + 4, 4 },
				{ item.x - boxInset + 5, item.z - boxInset, 3 },
				{ item.x + boxInset, item.z + boxInset - 4, 4 },
			}
		do
			local yaw = math.rad((box[1] * 7 + box[2] * 3) % 40 - 20)
			block(
				`{item.id}-{index}`,
				Vector3.one * box[3],
				CFrame.new(CENTER_X + box[1], box[3] / 2, box[2]) * CFrame.Angles(0, yaw, 0),
				hako
			)
		end
	end
	return kari
end

-- 景色の道具が置く物（Studio のプレースの Keshiki と同じ組み立て）
local function makeKeshiki(parent: any): any
	local keshikiKyoten = {}
	for _, item in Iga1Kari.HAICHI.kyoten do
		table.insert(keshikiKyoten, { id = item.id, x = item.x, z = item.z, sizeX = item.size, sizeZ = item.size })
	end
	local keshikiTsunagari = {}
	for _, item in Iga1Kari.HAICHI.tsunagari do
		table.insert(keshikiTsunagari, { kyotenA = item.a, kyotenB = item.b, keiyuten = item.keiyuten })
	end
	local shutsugeki, taihi, rakuseki, daikakei, igaOf = {}, {}, {}, {}, {}
	for index, point in SHUTSUGEKI do
		table.insert(shutsugeki, { id = tostring(index), x = point.x, z = point.z })
	end
	for _, item in Iga1Kari.HAICHI.taihi do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	for _, item in Iga1Kari.HAICHI.rakuseki do
		table.insert(rakuseki, { id = item.id, kyotenA = item.a, kyotenB = item.b, x = item.x, z = item.z })
	end
	for _, item in Iga1Kari.HAICHI.daikakei do
		table.insert(daikakei, Iga1Keshiki.rectOf(item.x, item.z, item.yaw, item.sizeX, item.sizeZ))
	end
	for _, item in Iga1Kari.HAICHI.kyoten do
		igaOf[item.id] = item.gun == "Mikatagun"
	end
	local ctx = Iga1Keshiki.ctxOf({
		kyoten = keshikiKyoten,
		tsunagari = keshikiTsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
	}, daikakei, YUKA, igaOf)
	local keshiki = folder("Keshiki", parent)
	local groups = Iga1Keshiki.build(
		Iga1Keshiki.haichiOf(ctx),
		{ center = Vector3.new(CENTER_X, 0, 0), kasa = nil, effects = false }
	)
	for _, group in groups do
		group.Parent = keshiki
	end
	return keshiki
end

-- 今のプレースと同じ形の区画
local function makePlace(): any
	local game = Instance.new("DataModel")
	local workspace = game:GetService("Workspace")
	local serverStorage = game:GetService("ServerStorage")
	local stages = folder("Stages", workspace)
	local kukaku = folder("Iga1", stages)
	local mejirushi = folder("Mejirushi", kukaku)
	local floor = block("Floor", Vector3.new(1100, 4, 1620), CFrame.new(CENTER_X, -2, -110), kukaku)
	local kyotenFolder = folder("Kyoten", mejirushi)
	for _, item in kyotenList do
		block(item.id, Vector3.new(item.sizeX, 10, item.sizeZ), CFrame.new(CENTER_X + item.x, 5, item.z), kyotenFolder)
	end
	local tsunagariFolder = folder("Tsunagari", mejirushi)
	for _, route in tsunagariList do
		local model = folder(`{route.kyotenA}-{route.kyotenB}`, tsunagariFolder)
		model:SetAttribute("KyotenA", route.kyotenA)
		model:SetAttribute("KyotenB", route.kyotenB)
		for index, point in route.keiyuten do
			block(tostring(index), Vector3.one, CFrame.new(CENTER_X + point.x, 1, point.z), model)
		end
	end
	local shutsugekiFolder = folder("ShutsugekiChiten", mejirushi)
	for index, point in SHUTSUGEKI do
		block(tostring(index), Vector3.one, CFrame.new(CENTER_X + point.x, 1, point.z), shutsugekiFolder)
	end
	local taihiFolder = folder("TaihiChiten", mejirushi)
	for _, item in Iga1Kari.HAICHI.taihi do
		block(item.id, Vector3.one, CFrame.new(CENTER_X + item.x, 1, item.z), taihiFolder)
	end
	local kari = makeKari(kukaku)
	local keshiki = makeKeshiki(kukaku)
	return {
		game = game,
		workspace = workspace,
		serverStorage = serverStorage,
		kukaku = kukaku,
		floor = floor,
		roots = { keshiki, kari },
		clock = 0,
	}
end

local function makeEnv(place: any, overrides: { [string]: any }?): any
	local env: { [string]: any } = {
		placeId = Iga1Kura.PLACE_ID,
		isRunning = false,
		workspace = place.workspace,
		serverStorage = place.serverStorage,
		jimen = function(_floor: any, _x: number, _z: number): number?
			return 0
		end,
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

local shared = makePlace()
local mono = Iga1Kura.monoOf(shared.roots, kyotenList, 0)
local sen, senProblems = Iga1Kura.senOf(kyotenList, tsunagariList, chitenList)
local haichi, haichiProblems = Iga1Kura.haichiOf(kyotenList, sen, mono)

test("全 11 拠点に 1 棟ずつ置ける", function()
	expect(#senProblems).toBe(0)
	expect(table.concat(haichiProblems, " / ")).toBe("")
	expect(#haichi).toBe(11)
	local seen = {}
	for _, item in haichi do
		expect(seen[item.id]).toBe(nil)
		seen[item.id] = true
		expect(byId[item.id] ~= nil).toBe(true)
	end
end)

test("蔵の外形は内寸の中で、四隅の旗の竿より内にある", function()
	for _, item in haichi do
		local kyoten = byId[item.id]
		local soto = Iga1Kura.sotoOf(item.x, item.z)
		local halfX, halfZ = kyoten.sizeX / 2 - Iga1Kura.SUMI_YOYU, kyoten.sizeZ / 2 - Iga1Kura.SUMI_YOYU
		expect(soto.minX >= kyoten.x - halfX - 1e-6).toBe(true)
		expect(soto.maxX <= kyoten.x + halfX + 1e-6).toBe(true)
		expect(soto.minZ >= kyoten.z - halfZ - 1e-6).toBe(true)
		expect(soto.maxZ <= kyoten.z + halfZ + 1e-6).toBe(true)
	end
end)

test("蔵の外形は拠点の中心から十分離れる", function()
	for _, item in haichi do
		local kyoten = byId[item.id]
		local soto = Iga1Kura.sotoOf(item.x, item.z)
		local dx = math.max(soto.minX - kyoten.x, 0, kyoten.x - soto.maxX)
		local dz = math.max(soto.minZ - kyoten.z, 0, kyoten.z - soto.maxZ)
		expect(math.sqrt(dx * dx + dz * dz) >= Iga1Kura.CHUSHIN_HANARE).toBe(true)
	end
end)

-- 道具の距離の式を使わず、線の上を細かくたどって確かめる
test("蔵の外形はどの道の線からも十分離れる", function()
	local lines = {}
	for _, route in tsunagariList do
		local a, b = byId[route.kyotenA], byId[route.kyotenB]
		local points = { { x = a.x, z = a.z } }
		for _, point in route.keiyuten do
			table.insert(points, point)
		end
		table.insert(points, { x = b.x, z = b.z })
		table.insert(lines, points)
	end
	-- 退避地点の通路（本陣の南の縁と南西・南東の角へ）と、出撃地点の足場から本陣の北の縁へ
	local honjin = byId.IgaHonjin
	for _, item in Iga1Kari.HAICHI.taihi do
		local edge = {
			x = math.clamp(item.x, honjin.x - honjin.sizeX / 2, honjin.x + honjin.sizeX / 2),
			z = math.clamp(item.z, honjin.z - honjin.sizeZ / 2, honjin.z + honjin.sizeZ / 2),
		}
		table.insert(lines, { { x = item.x, z = item.z }, edge, { x = honjin.x, z = honjin.z } })
	end
	for _, point in SHUTSUGEKI do
		table.insert(lines, { point, { x = point.x, z = honjin.z - honjin.sizeZ / 2 }, { x = honjin.x, z = honjin.z } })
	end
	for _, item in haichi do
		local soto = Iga1Kura.sotoOf(item.x, item.z)
		local nearest = math.huge
		for _, line in lines do
			for index = 1, #line - 1 do
				local a, b = line[index], line[index + 1]
				local length = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
				local steps = math.max(1, math.ceil(length / 0.25))
				for step = 0, steps do
					local t = step / steps
					local x, z = a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
					local dx = math.max(soto.minX - x, 0, x - soto.maxX)
					local dz = math.max(soto.minZ - z, 0, z - soto.maxZ)
					nearest = math.min(nearest, math.sqrt(dx * dx + dz * dz))
				end
			end
		end
		expect(nearest >= Iga1Kura.MICHI_HANARE - 0.01).toBe(true)
		expect(nearest).toBeNear(item.michi, 0.15)
	end
end)

test("柵の内の物と半端に重ならない（旗の竿と布は外、低い物は胴の中）", function()
	expect(#mono > 0).toBe(true)
	local naka = 0
	for _, item in haichi do
		for _, m in mono do
			local kind = Iga1Kura.hantei(item.x, item.z, m)
			expect(kind == "kasanari").toBe(false)
			if kind == "naka" then
				naka += 1
				expect(m.takasa < 10).toBe(true)
			end
		end
	end
	expect(naka > 0).toBe(true)
end)

test("戸は拠点の中心の側を向く", function()
	for _, item in haichi do
		local kyoten = byId[item.id]
		local model = Iga1Kura.build(item, 0)
		local to = model:FindFirstChild("To") :: any
		local dz = to.CFrame.Position.Z - item.z
		expect((kyoten.z - item.z) * dz > 0).toBe(true)
		expect(item.muki == (if kyoten.z > item.z then "S" else "N")).toBe(true)
	end
end)

test("1 棟は 15 部品以下で、すべて固定・当たりなし。戸は To の 1 枚", function()
	local item = haichi[1]
	local model = Iga1Kura.build(item, 3)
	expect(model.Name).toBe(item.id)
	local count, wedges, doors = 0, 0, 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local part = d :: any
			count += 1
			expect(part.Anchored).toBe(true)
			expect(part.CanCollide).toBe(false)
			expect(part.CanTouch).toBe(false)
			expect(part.CanQuery).toBe(false)
			if part:IsA("WedgePart") then
				wedges += 1
			end
			if part.Name == "To" then
				doors += 1
			end
		else
			expect(d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript")).toBe(false)
		end
	end
	expect(count <= Iga1Kura.BUHIN_MAX).toBe(true)
	expect(wedges >= 2).toBe(true)
	expect(doors).toBe(1)
end)

test("部品は軒まで含めた外形の中に収まり、屋根の高い辺は棟に集まる", function()
	for _, item in haichi do
		local soto = Iga1Kura.sotoOf(item.x, item.z)
		local model = Iga1Kura.build(item, 0)
		for _, d in model:GetDescendants() do
			local part = d :: any
			local cf, size = part.CFrame, part.Size
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local hx = (math.abs(r.X) * size.X + math.abs(u.X) * size.Y + math.abs(l.X) * size.Z) / 2
			local hz = (math.abs(r.Z) * size.X + math.abs(u.Z) * size.Y + math.abs(l.Z) * size.Z) / 2
			local x, z = cf.Position.X - CENTER_X, cf.Position.Z
			expect(x - hx >= soto.minX - 0.01 and x + hx <= soto.maxX + 0.01).toBe(true)
			expect(z - hz >= soto.minZ - 0.01 and z + hz <= soto.maxZ + 0.01).toBe(true)
			-- 屋根と妻の三角は、ローカルの +Z の上の辺（WedgePart の高い辺）が棟の線（x が蔵の中心）に来る
			if string.match(part.Name, "^Yane") or string.match(part.Name, "^Tsuma") then
				local takai = cf * Vector3.new(0, size.Y / 2, size.Z / 2)
				expect(takai.X - CENTER_X).toBeNear(item.x, 0.01)
			end
		end
	end
end)

test("MODE check は何も変えない", function()
	local place = makePlace()
	local result = Iga1Kura.run(makeEnv(place), "check", false)
	expect(string.find(result, "確かめただけ", 1, true) ~= nil).toBe(true)
	expect(place.kukaku:FindFirstChild("Kura")).toBe(nil)
	expect(place.serverStorage:FindFirstChild("Iga1KuraHokan")).toBe(nil)
end)

test("MODE place は 11 棟を置き、版の Attribute を付ける", function()
	local place = makePlace()
	local result = Iga1Kura.run(makeEnv(place), "place", false)
	expect(string.find(result, "置いた", 1, true) ~= nil).toBe(true)
	local kura = place.kukaku:FindFirstChild("Kura")
	expect(kura ~= nil).toBe(true)
	expect(kura:GetAttribute("Iga1Kura")).toBe(Iga1Kura.VERSION)
	expect(kura:GetAttribute("Iga1KuraKai")).toBe("kai1")
	expect(#kura:GetChildren()).toBe(11)
	for _, item in kyotenList do
		local model = kura:FindFirstChild(item.id)
		expect(model ~= nil and model:IsA("Model")).toBe(true)
		expect(model:FindFirstChild("To") ~= nil).toBe(true)
	end
end)

test("置き直すと、前の物は ServerStorage へ移す", function()
	local place = makePlace()
	Iga1Kura.run(makeEnv(place), "place", false)
	local first = place.kukaku:FindFirstChild("Kura")
	Iga1Kura.run(makeEnv(place), "place", false)
	local second = place.kukaku:FindFirstChild("Kura")
	expect(second == first).toBe(false)
	local moved = place.serverStorage.Iga1KuraHokan.kai2:FindFirstChild("Kura")
	expect(moved == first).toBe(true)
end)

test("置き換えの途中で失敗したら、前の状態へ戻す", function()
	for _, stage in { "afterBackup", "afterParent" } do
		local place = makePlace()
		Iga1Kura.run(makeEnv(place), "place", false)
		local first = place.kukaku:FindFirstChild("Kura")
		local result = Iga1Kura.run(
			makeEnv(place, {
				hook = function(name: string)
					if name == stage then
						error("試しの失敗")
					end
				end,
			}),
			"place",
			false
		)
		expect(string.find(result, "元へ戻した", 1, true) ~= nil).toBe(true)
		expect(place.kukaku:FindFirstChild("Kura") == first).toBe(true)
		expect(#place.kukaku:GetChildren()).toBe(5)
		expect(place.serverStorage:FindFirstChild("Iga1KuraHokan")).toBe(nil)
	end
end)

test("床に当たらない足元があれば、何も変えない", function()
	local place = makePlace()
	Iga1Kura.run(makeEnv(place), "place", false)
	local first = place.kukaku:FindFirstChild("Kura")
	local result = Iga1Kura.run(
		makeEnv(place, {
			jimen = function(_floor: any, x: number, z: number): number?
				local item = haichi[#haichi]
				if x == CENTER_X + item.x and z == item.z then
					return nil
				end
				return 0
			end,
		}),
		"place",
		false
	)
	expect(string.find(result, "床が無い", 1, true) ~= nil).toBe(true)
	expect(place.kukaku:FindFirstChild("Kura") == first).toBe(true)
	expect(place.serverStorage:FindFirstChild("Iga1KuraHokan")).toBe(nil)
end)

test("足元の高さの差が大きいと止まる", function()
	local place = makePlace()
	local result = Iga1Kura.run(
		makeEnv(place, {
			jimen = function(_floor: any, _x: number, z: number): number?
				return if z == haichi[1].z then 3 else 0
			end,
		}),
		"check",
		false
	)
	expect(string.find(result, "高さの差", 1, true) ~= nil).toBe(true)
end)

test("印の無い Kura があれば、何も変えずに止まる", function()
	local place = makePlace()
	local manual = folder("Kura", place.kukaku)
	for _, mode in { "place", "check", "remove" } do
		local result = Iga1Kura.run(makeEnv(place), mode, false)
		expect(string.find(result, "印なし", 1, true) ~= nil).toBe(true)
	end
	expect(place.kukaku:FindFirstChild("Kura") == manual).toBe(true)
	expect(place.serverStorage:FindFirstChild("Iga1KuraHokan")).toBe(nil)
end)

test("MODE remove は Kura を ServerStorage へ移すだけにする。無ければ何もしない", function()
	local place = makePlace()
	local empty = Iga1Kura.run(makeEnv(place), "remove", false)
	expect(string.find(empty, "何も変えていない", 1, true) ~= nil).toBe(true)
	Iga1Kura.run(makeEnv(place), "place", false)
	local first = place.kukaku:FindFirstChild("Kura")
	local result = Iga1Kura.run(makeEnv(place), "remove", false)
	expect(string.find(result, "移した", 1, true) ~= nil).toBe(true)
	expect(place.kukaku:FindFirstChild("Kura")).toBe(nil)
	expect(place.serverStorage.Iga1KuraHokan.kai3:FindFirstChild("Kura") == first).toBe(true)
end)

test(
	"違うプレース・テストプレイ中・TAMESHI の取り違え・知らない MODE では止まる",
	function()
		local place = makePlace()
		local typo = Iga1Kura.run(makeEnv(place), "plase", false)
		expect(string.find(typo, "MODE が plase", 1, true) ~= nil).toBe(true)
		local other = Iga1Kura.run(makeEnv(place, { placeId = 1 }), "place", false)
		expect(string.find(other, "プレース ID", 1, true) ~= nil).toBe(true)
		local running = Iga1Kura.run(makeEnv(place, { isRunning = true }), "place", false)
		expect(string.find(running, "テストプレイ中", 1, true) ~= nil).toBe(true)
		local edit = Iga1Kura.run(makeEnv(place), "place", true)
		expect(string.find(edit, "TAMESHI", 1, true) ~= nil).toBe(true)
		expect(place.kukaku:FindFirstChild("Kura")).toBe(nil)
		local tameshi = Iga1Kura.run(makeEnv(place, { isRunning = true }), "place", true)
		expect(string.find(tameshi, "置いた", 1, true) ~= nil).toBe(true)
		expect(place.kukaku:FindFirstChild("Kura") ~= nil).toBe(true)
	end
)

test("目印が足りないときは何も変えない", function()
	local place = makePlace()
	place.kukaku.Mejirushi.Kyoten.Monzen:Destroy()
	local result = Iga1Kura.run(makeEnv(place), "place", false)
	expect(string.find(result, "拠点の目印が 10", 1, true) ~= nil).toBe(true)
	expect(place.kukaku:FindFirstChild("Kura")).toBe(nil)
end)

test("kyoriSen は道が四角を通れば 0、離れていれば最短の距離", function()
	local r = { minX = 0, maxX = 10, minZ = 0, maxZ = 10 }
	expect(Iga1Kura.kyoriSen(r, { { x = -5, z = 5 }, { x = 15, z = 5 } })).toBe(0)
	expect(Iga1Kura.kyoriSen(r, { { x = 13, z = -4 }, { x = 13, z = 20 } })).toBeNear(3, 1e-6)
	expect(Iga1Kura.kyoriSen(r, { { x = 13, z = 14 }, { x = 20, z = 20 } })).toBeNear(5, 1e-6)
end)
