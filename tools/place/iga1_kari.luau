--!strict
-- 伊賀第1ステージの仮版（#179）の目印と最小の装飾を、プレースの Workspace.Stages.Iga1 に置く道具。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。
--
-- - 編集中のプレースに置くとき: Studio のコマンドバー（編集）に貼って実行し、ファイル > Roblox に保存する
-- - 保存せずに試すとき: テストプレイのサーバーで流す（止めれば消える）。出撃する前に流す
--
-- 置くもの（位置は区画の中心からのスタッド。X は東、Z は南が +。配置図は docs/map/iga-1.md の「仮版」）
-- - 目印（ADR 0006）: 拠点 8・つながり 10・退避地点 3・落石地点 5・大火計地域 3
-- - 装飾（KariSenjo の下）: 道・拠点の広場・低い柵・門・旗・木箱。基本の Part だけで、スクリプトは入れない
--
-- - 装飾は当たり判定・接触・空間クエリを切る（通れなくなる・挟まる・地面の高さや足場を読み違えるのを避ける）
-- - 旗の布はタグ KyotenIro と Attribute の Kyoten（拠点 ID）を付け、出撃している間はサーバーが今の所属の軍の色に塗る
-- - 床（Floor）・区画の範囲（Bounds）・出撃地点（ShutsugekiChiten）と、ほかの物には触れない
-- - 置き直すときは、この道具が作った物（Attribute の Iga1Kari が付いたフォルダ）だけを消して作り直す。
--   同じ名前のフォルダがこの道具で作った物でなければ、何も変えずに止まる（手で置いた目印を消さない）
-- - ReplicatedStorage.Shared.Haichi があれば、構成（拠点の ID・軍・本陣か、つながり）と突き合わせ、食い違えば置かずに止まる
-- - MODE を "remove" にすると、この道具が作った物を消すだけにする

local MODE: "place" | "remove" = "place"

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KUKAKU = "Iga1"
-- この道具が作ったフォルダに付ける Attribute（値は道具の版）
local MARK = "Iga1Kari"
local VERSION = "2026-10-18"
-- 目印のタグと、旗を塗るタグ（Shared の Mejirushi.luau と同じ名前）
local MEJIRUSHI_TAG = "Mejirushi"
local IRO_TAG = "KyotenIro"

local GUN_COLOR = {
	Mikatagun = Color3.fromRGB(60, 130, 230),
	Tekigun = Color3.fromRGB(220, 60, 50),
}

type Kyoten = { id: string, gun: string, honjin: boolean, x: number, z: number, size: number }
type Point = { x: number, z: number }
type Tsunagari = { a: string, b: string, keiyuten: { Point } }

-- 拠点。size は柵の内側の広さ（拠点の目印の大きさ）
local KYOTEN: { Kyoten } = {
	{ id = "IgaHonjin", gun = "Mikatagun", honjin = true, x = 0, z = 520, size = 110 },
	{ id = "Monzen", gun = "Mikatagun", honjin = false, x = 0, z = 300, size = 80 },
	{ id = "Chikurin", gun = "Mikatagun", honjin = false, x = -300, z = 80, size = 80 },
	{ id = "Kawabe", gun = "Mikatagun", honjin = false, x = 300, z = 60, size = 80 },
	{ id = "Fumoto", gun = "Tekigun", honjin = false, x = 0, z = -200, size = 80 },
	{ id = "Gakeshita", gun = "Tekigun", honjin = false, x = -280, z = -330, size = 80 },
	{ id = "Kawakami", gun = "Tekigun", honjin = false, x = 280, z = -330, size = 80 },
	{ id = "FumaHonjin", gun = "Tekigun", honjin = true, x = 0, z = -540, size = 110 },
}

-- つながり。経由点は a から b へたどる順
local TSUNAGARI: { Tsunagari } = {
	{ a = "IgaHonjin", b = "Monzen", keiyuten = {} },
	{ a = "Monzen", b = "Chikurin", keiyuten = { { x = -170, z = 230 } } },
	{ a = "Monzen", b = "Kawabe", keiyuten = { { x = 170, z = 220 } } },
	{ a = "Chikurin", b = "Fumoto", keiyuten = { { x = -150, z = -60 } } },
	{ a = "Kawabe", b = "Fumoto", keiyuten = { { x = 150, z = -80 } } },
	{ a = "Chikurin", b = "Gakeshita", keiyuten = { { x = -330, z = -120 } } },
	{ a = "Kawabe", b = "Kawakami", keiyuten = { { x = 330, z = -130 } } },
	{ a = "Fumoto", b = "FumaHonjin", keiyuten = { { x = 40, z = -300 }, { x = -30, z = -400 } } },
	{ a = "Gakeshita", b = "FumaHonjin", keiyuten = { { x = -170, z = -450 } } },
	{ a = "Kawakami", b = "FumaHonjin", keiyuten = { { x = 170, z = -450 } } },
}

-- 再出撃の退避地点。伊賀の本陣（南の縁は z 575）の南の外に、北を向けて置く。facing は北から時計回りの度
local TAIHI = {
	{ id = "T1", kyoten = "IgaHonjin", x = 0, z = 615, facing = 0 },
	{ id = "T2", kyoten = "IgaHonjin", x = -110, z = 580, facing = 0 },
	{ id = "T3", kyoten = "IgaHonjin", x = 110, z = 580, facing = 0 },
}

-- 落石地点（塞ぐ区間の両端と岩を落とす位置）
local RAKUSEKI = {
	{ id = "R1", a = "Monzen", b = "Chikurin", x = -170, z = 230 },
	{ id = "R2", a = "Monzen", b = "Kawabe", x = 170, z = 220 },
	{ id = "R3", a = "Fumoto", b = "FumaHonjin", x = -30, z = -400 },
	{ id = "R4", a = "Gakeshita", b = "FumaHonjin", x = -170, z = -450 },
	{ id = "R5", a = "Kawakami", b = "FumaHonjin", x = 170, z = -450 },
}

-- 大火計地域（中心と大きさ）
local DAIKAKEI = {
	{ id = "D1", x = 30, z = -310, sizeX = 50, sizeZ = 80 },
	{ id = "D2", x = 0, z = 215, sizeX = 110, sizeZ = 50 },
	{ id = "D3", x = -330, z = -110, sizeX = 50, sizeZ = 110 },
}

-- 目印の大きさ（試験用ステージの目印と同じ。スタッド）
local KYOTEN_HEIGHT = 30
local KEIYUTEN_SIZE = 2
local TAIHI_SIZE = Vector3.new(4, 1, 4)
local RAKUSEKI_SIZE = 4
local DAIKAKEI_THICKNESS = 2

-- 装飾の大きさ（スタッド）と色
local ROAD_WIDTH = 16
local ROAD_TOP = 0.1 -- 床から道の上の面まで（床と同じ高さにするとちらつく）
local HIROBA_TOP = 0.15
local FENCE_MARGIN = 1 -- 拠点の範囲の縁から柵まで
local FENCE_HEIGHT = 3
local FENCE_THICKNESS = 0.8
local GAP_WIDTH = 20 -- 道が着くところに開ける出入り口の幅
local ROAD_COLOR = Color3.fromRGB(150, 118, 80)
local HIROBA_COLOR = Color3.fromRGB(181, 156, 116)
local WOOD_COLOR = Color3.fromRGB(120, 85, 50)
local DARK_WOOD_COLOR = Color3.fromRGB(85, 58, 38)
local CRATE_COLOR = Color3.fromRGB(160, 120, 75)
local POLE_COLOR = Color3.fromRGB(70, 60, 50)

local stages = workspace:FindFirstChild("Stages")
local kukaku = stages and stages:FindFirstChild(KUKAKU)
local mejirushi = kukaku and kukaku:FindFirstChild("Mejirushi")
local bounds = mejirushi and mejirushi:FindFirstChild("Bounds")
assert(kukaku and mejirushi, `Workspace.Stages.{KUKAKU}.Mejirushi が無い`)
assert(bounds and bounds:IsA("BasePart"), `Workspace.Stages.{KUKAKU}.Mejirushi.Bounds が無い`)
local center = bounds.Position
local halfX, halfZ = bounds.Size.X / 2, bounds.Size.Z / 2

local OWNED = { "Kyoten", "Tsunagari", "TaihiChiten", "RakusekiChiten", "DaikakeiChiiki" }

-- この道具が作ったフォルダ（目印のフォルダ5つと装飾）。手で置いたものが同じ名前であれば止まる
local function ownedFolders(): { Instance }
	local result = {}
	local blocked = {}
	local function look(parent: Instance, name: string)
		local found = parent:FindFirstChild(name)
		if found then
			if found:GetAttribute(MARK) ~= nil then
				table.insert(result, found)
			else
				table.insert(blocked, found:GetFullName())
			end
		end
	end
	for _, name in OWNED do
		look(mejirushi :: Instance, name)
	end
	look(kukaku :: Instance, "KariSenjo")
	if #blocked > 0 then
		error(
			`この道具で作っていない {table.concat(blocked, "、")} がある。手で置いた物を消さないよう止めた（移すか消してから流す）`,
			0
		)
	end
	return result
end

local existing = ownedFolders()
for _, folder in existing do
	folder:Destroy()
end
if MODE == "remove" then
	print(`[Iga1Kari] この道具が作ったフォルダ {#existing} 個を消した`)
	return
end

-- 構成（Shared.Haichi）との突き合わせ
local byId: { [string]: Kyoten } = {}
for _, kyoten in KYOTEN do
	byId[kyoten.id] = kyoten
end
local shared = ReplicatedStorage:FindFirstChild("Shared")
local haichiModule = shared and shared:FindFirstChild("Haichi")
if haichiModule and haichiModule:IsA("ModuleScript") then
	local Haichi = (require :: any)(haichiModule)
	local haichi = Haichi.get(KUKAKU)
	assert(haichi, "Shared.Haichi に Iga1 の構成が無い（構成のコードが同期されていない）")
	local problems = {}
	local defined: { [string]: boolean } = {}
	for _, kyoten in haichi.kyoten do
		defined[kyoten.id] = true
		local placed = byId[kyoten.id]
		if not placed then
			table.insert(problems, `構成の拠点 {kyoten.id} がこの道具に無い`)
		elseif placed.gun ~= kyoten.gun or placed.honjin ~= kyoten.honjin then
			table.insert(problems, `拠点 {kyoten.id} の軍か本陣かが構成と違う`)
		end
	end
	for id in byId do
		if not defined[id] then
			table.insert(problems, `この道具の拠点 {id} は構成に無い`)
		end
	end
	local remaining: { [string]: boolean } = {}
	for _, tsunagari in haichi.tsunagari do
		remaining[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] = true
	end
	for _, tsunagari in TSUNAGARI do
		local key = Haichi.pairKey(tsunagari.a, tsunagari.b)
		if not remaining[key] then
			table.insert(problems, `この道具のつながり {key} は構成に無い`)
		end
		remaining[key] = nil
	end
	for key in remaining do
		table.insert(problems, `構成のつながり {key} がこの道具に無い`)
	end
	if #problems > 0 then
		error(`構成と食い違うので置かなかった: {table.concat(problems, "／")}`, 0)
	end
else
	warn("[Iga1Kari] ReplicatedStorage.Shared.Haichi が無いので、構成との突き合わせを飛ばした")
end

-- 区画の範囲に収まるか
local function inside(x: number, z: number, sizeX: number?, sizeZ: number?): boolean
	local sx, sz = (sizeX or 0) / 2, (sizeZ or 0) / 2
	return math.abs(x) + sx <= halfX and math.abs(z) + sz <= halfZ
end
for _, kyoten in KYOTEN do
	assert(inside(kyoten.x, kyoten.z, kyoten.size + 2 * FENCE_MARGIN, kyoten.size + 2 * FENCE_MARGIN), kyoten.id)
end
for _, list in { TAIHI, RAKUSEKI, DAIKAKEI } :: { { any } } do
	for _, item in list do
		assert(inside(item.x, item.z, item.sizeX, item.sizeZ), item.id)
	end
end

-- 地面の高さ（目印・この道具の装飾・キャラクターと、当たり判定の無い物は数えない）
local excluded: { Instance } = CollectionService:GetTagged(MEJIRUSHI_TAG)
for _, player in Players:GetPlayers() do
	if player.Character then
		table.insert(excluded, player.Character)
	end
end
local enemies = workspace:FindFirstChild("Enemies")
if enemies then
	table.insert(excluded, enemies)
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local function groundY(x: number, z: number): number
	params.FilterDescendantsInstances = excluded
	local worldX, worldZ = center.X + x, center.Z + z
	local result = workspace:Raycast(Vector3.new(worldX, center.Y + 500, worldZ), Vector3.new(0, -1500, 0), params)
	assert(result, `({x}, {z}) の下に地面が無い`)
	return result.Position.Y
end
local function world(x: number, y: number, z: number): Vector3
	return Vector3.new(center.X + x, y, center.Z + z)
end

local function newFolder(name: string, parent: Instance?): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	if parent then
		folder.Parent = parent
	end
	return folder
end

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local created = Instance.new("Part")
	created.Name = name
	created.Anchored = true
	created.CanCollide = false
	created.CanTouch = false
	created.CanQuery = false
	created.Size = size
	created.CFrame = cframe
	created.Color = color
	created.TopSurface = Enum.SurfaceType.Smooth
	created.BottomSurface = Enum.SurfaceType.Smooth
	created.Parent = parent
	return created
end

local function marker(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local created = part(name, size, cframe, color, parent)
	created.Material = Enum.Material.SmoothPlastic
	created.CastShadow = false
	created.Transparency = 0.5
	CollectionService:AddTag(created, MEJIRUSHI_TAG)
	return created
end

local function facing(degrees: number): Vector3
	local angle = math.rad(degrees)
	return Vector3.new(math.sin(angle), 0, -math.cos(angle))
end

-- 目印
local made = {}
local kyotenFolder = newFolder("Kyoten")
for _, kyoten in KYOTEN do
	local y = groundY(kyoten.x, kyoten.z)
	marker(
		kyoten.id,
		Vector3.new(kyoten.size, KYOTEN_HEIGHT, kyoten.size),
		CFrame.new(world(kyoten.x, y + KYOTEN_HEIGHT / 2, kyoten.z)),
		GUN_COLOR[kyoten.gun],
		kyotenFolder
	)
end
table.insert(made, kyotenFolder)

local tsunagariFolder = newFolder("Tsunagari")
for _, tsunagari in TSUNAGARI do
	local route = newFolder(`{tsunagari.a}-{tsunagari.b}`, tsunagariFolder)
	route:SetAttribute("KyotenA", tsunagari.a)
	route:SetAttribute("KyotenB", tsunagari.b)
	for index, point in tsunagari.keiyuten do
		local y = groundY(point.x, point.z)
		marker(
			tostring(index),
			Vector3.one * KEIYUTEN_SIZE,
			CFrame.new(world(point.x, y + KEIYUTEN_SIZE / 2, point.z)),
			Color3.new(1, 1, 1),
			route
		)
	end
end
table.insert(made, tsunagariFolder)

local taihiFolder = newFolder("TaihiChiten")
for _, chiten in TAIHI do
	local standing = world(chiten.x, groundY(chiten.x, chiten.z) + TAIHI_SIZE.Y / 2, chiten.z)
	local created = marker(
		chiten.id,
		TAIHI_SIZE,
		CFrame.lookAt(standing, standing + facing(chiten.facing)),
		Color3.fromRGB(120, 200, 255),
		taihiFolder
	)
	created:SetAttribute("Kyoten", chiten.kyoten)
end
table.insert(made, taihiFolder)

local rakusekiFolder = newFolder("RakusekiChiten")
for _, chiten in RAKUSEKI do
	local y = groundY(chiten.x, chiten.z)
	local created = marker(
		chiten.id,
		Vector3.one * RAKUSEKI_SIZE,
		CFrame.new(world(chiten.x, y + RAKUSEKI_SIZE / 2, chiten.z)),
		Color3.fromRGB(150, 110, 70),
		rakusekiFolder
	)
	created:SetAttribute("KyotenA", chiten.a)
	created:SetAttribute("KyotenB", chiten.b)
end
table.insert(made, rakusekiFolder)

local daikakeiFolder = newFolder("DaikakeiChiiki")
for _, chiiki in DAIKAKEI do
	local y = groundY(chiiki.x, chiiki.z)
	marker(
		chiiki.id,
		Vector3.new(chiiki.sizeX, DAIKAKEI_THICKNESS, chiiki.sizeZ),
		CFrame.new(world(chiiki.x, y + DAIKAKEI_THICKNESS / 2, chiiki.z)),
		Color3.fromRGB(230, 90, 30),
		daikakeiFolder
	)
end
table.insert(made, daikakeiFolder)

-- 装飾
local kazari = newFolder("KariSenjo")
local michiFolder = newFolder("Michi", kazari)
local hirobaFolder = newFolder("Hiroba", kazari)
local sakuFolder = newFolder("Saku", kazari)
local monFolder = newFolder("Mon", kazari)
local hataFolder = newFolder("Hata", kazari)
local hakoFolder = newFolder("Hako", kazari)

-- 道。拠点の中心から経由点を通って相手の拠点の中心まで、区間ごとに1枚（つなぎ目が切れないよう道幅だけ延ばす）
local function routeOf(tsunagari: Tsunagari): { Point }
	local a, b = byId[tsunagari.a], byId[tsunagari.b]
	local points: { Point } = { { x = a.x, z = a.z } }
	for _, point in tsunagari.keiyuten do
		table.insert(points, point)
	end
	table.insert(points, { x = b.x, z = b.z })
	return points
end
for _, tsunagari in TSUNAGARI do
	local points = routeOf(tsunagari)
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local dx, dz = to.x - from.x, to.z - from.z
		local length = math.sqrt(dx * dx + dz * dz)
		local midX, midZ = (from.x + to.x) / 2, (from.z + to.z) / 2
		local y = groundY(midX, midZ) + ROAD_TOP - 0.1
		local middle = world(midX, y, midZ)
		local road = part(
			`{tsunagari.a}-{tsunagari.b}-{index}`,
			Vector3.new(ROAD_WIDTH, 0.2, length + ROAD_WIDTH),
			CFrame.lookAt(middle, middle + Vector3.new(dx, 0, dz)),
			ROAD_COLOR,
			michiFolder
		)
		road.Material = Enum.Material.Ground
		road.CastShadow = false
	end
end

-- 拠点から道が出ていく向き（中心から、道の次の点への向き）
local function exitsOf(kyoten: Kyoten): { Point }
	local result = {}
	for _, tsunagari in TSUNAGARI do
		local points = routeOf(tsunagari)
		local nextPoint: Point? = nil
		if tsunagari.a == kyoten.id then
			nextPoint = points[2]
		elseif tsunagari.b == kyoten.id then
			nextPoint = points[#points - 1]
		end
		if nextPoint then
			local dx, dz = nextPoint.x - kyoten.x, nextPoint.z - kyoten.z
			local length = math.sqrt(dx * dx + dz * dz)
			table.insert(result, { x = dx / length, z = dz / length })
		end
	end
	return result
end

-- 柵の辺。中心からの向き（normal）と、辺に沿った向き（along）
local SIDES = {
	{ name = "Kita", normal = { x = 0, z = -1 }, along = { x = 1, z = 0 } },
	{ name = "Minami", normal = { x = 0, z = 1 }, along = { x = 1, z = 0 } },
	{ name = "Higashi", normal = { x = 1, z = 0 }, along = { x = 0, z = 1 } },
	{ name = "Nishi", normal = { x = -1, z = 0 }, along = { x = 0, z = 1 } },
}

local function crate(name: string, x: number, z: number, size: number, parent: Instance)
	local y = groundY(x, z)
	local created = part(
		name,
		Vector3.one * size,
		CFrame.new(world(x, y + size / 2, z)) * CFrame.Angles(0, math.rad((x * 7 + z * 3) % 40 - 20), 0),
		CRATE_COLOR,
		parent
	)
	created.Material = Enum.Material.WoodPlanks
end

for _, kyoten in KYOTEN do
	local y = groundY(kyoten.x, kyoten.z)
	local half = kyoten.size / 2 + FENCE_MARGIN

	-- 広場
	local hiroba = part(
		kyoten.id,
		Vector3.new(kyoten.size, 0.2, kyoten.size),
		CFrame.new(world(kyoten.x, y + HIROBA_TOP - 0.1, kyoten.z)),
		HIROBA_COLOR,
		hirobaFolder
	)
	hiroba.Material = Enum.Material.Ground
	hiroba.CastShadow = false

	-- 道が柵を横切る位置（辺ごとの、辺に沿った位置）
	local gaps: { [string]: { number } } = { Kita = {}, Minami = {}, Higashi = {}, Nishi = {} }
	for _, exit in exitsOf(kyoten) do
		-- 中心から exit の向きに進んで、最初に当たる辺
		local tX = if math.abs(exit.x) > 1e-6 then half / math.abs(exit.x) else math.huge
		local tZ = if math.abs(exit.z) > 1e-6 then half / math.abs(exit.z) else math.huge
		if tX < tZ then
			table.insert(gaps[if exit.x > 0 then "Higashi" else "Nishi"], exit.z * tX)
		else
			table.insert(gaps[if exit.z > 0 then "Minami" else "Kita"], exit.x * tZ)
		end
	end

	for _, side in SIDES do
		-- 辺の上の [-half, half] から出入り口を抜いた区間
		local cuts = {}
		for _, offset in gaps[side.name] do
			local from = math.clamp(offset - GAP_WIDTH / 2, -half, half)
			local to = math.clamp(offset + GAP_WIDTH / 2, -half, half)
			table.insert(cuts, { from = from, to = to })
		end
		table.sort(cuts, function(p, q)
			return p.from < q.from
		end)
		local segments = {}
		local cursor = -half
		for _, cut in cuts do
			if cut.from > cursor then
				table.insert(segments, { from = cursor, to = cut.from })
			end
			cursor = math.max(cursor, cut.to)
		end
		if cursor < half then
			table.insert(segments, { from = cursor, to = half })
		end
		local baseX = kyoten.x + side.normal.x * half
		local baseZ = kyoten.z + side.normal.z * half
		for index, segment in segments do
			local length = segment.to - segment.from
			if length < 1 then
				continue
			end
			local mid = (segment.from + segment.to) / 2
			local x, z = baseX + side.along.x * mid, baseZ + side.along.z * mid
			local middle = world(x, y + FENCE_HEIGHT / 2, z)
			local fence = part(
				`{kyoten.id}-{side.name}-{index}`,
				Vector3.new(FENCE_THICKNESS, FENCE_HEIGHT, length),
				CFrame.lookAt(middle, middle + Vector3.new(side.along.x, 0, side.along.z)),
				WOOD_COLOR,
				sakuFolder
			)
			fence.Material = Enum.Material.WoodPlanks
		end
		-- 出入り口の両脇の柱。本陣は高い門（柱2本と笠木）
		for index, cut in cuts do
			local postHeight = if kyoten.honjin then 14 else 6
			local postSize = if kyoten.honjin then 2 else 1.5
			for _, offset in { cut.from, cut.to } do
				local x, z = baseX + side.along.x * offset, baseZ + side.along.z * offset
				local post = part(
					`{kyoten.id}-{side.name}-{index}-Hashira`,
					Vector3.new(postSize, postHeight, postSize),
					CFrame.new(world(x, y + postHeight / 2, z)),
					DARK_WOOD_COLOR,
					monFolder
				)
				post.Material = Enum.Material.Wood
			end
			if kyoten.honjin then
				local mid = (cut.from + cut.to) / 2
				local x, z = baseX + side.along.x * mid, baseZ + side.along.z * mid
				local middle = world(x, y + 14.5, z)
				local beam = part(
					`{kyoten.id}-{side.name}-{index}-Kasagi`,
					Vector3.new(1.5, 1.5, cut.to - cut.from + 6),
					CFrame.lookAt(middle, middle + Vector3.new(side.along.x, 0, side.along.z)),
					DARK_WOOD_COLOR,
					monFolder
				)
				beam.Material = Enum.Material.Wood
			end
		end
	end

	-- 旗（四隅の内側）。布は所属の軍の色で、出撃している間はサーバーが塗り直す
	local inset = kyoten.size / 2 - 4
	local poleHeight = if kyoten.honjin then 20 else 16
	for index, corner in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local x, z = kyoten.x + corner[1] * inset, kyoten.z + corner[2] * inset
		local base = groundY(x, z)
		local pole = part(
			`{kyoten.id}-{index}-Sao`,
			Vector3.new(0.6, poleHeight, 0.6),
			CFrame.new(world(x, base + poleHeight / 2, z)),
			POLE_COLOR,
			hataFolder
		)
		pole.Material = Enum.Material.Wood
		local cloth = part(
			`{kyoten.id}-{index}-Nuno`,
			Vector3.new(0.2, 6, 4),
			CFrame.new(world(x, base + poleHeight - 3.5, z + 2.3)),
			GUN_COLOR[kyoten.gun],
			hataFolder
		)
		cloth.Material = Enum.Material.Fabric
		CollectionService:AddTag(cloth, IRO_TAG)
		cloth:SetAttribute("Kyoten", kyoten.id)
	end

	-- 木箱（中の2隅）
	local boxInset = kyoten.size / 2 - 10
	crate(`{kyoten.id}-1`, kyoten.x - boxInset, kyoten.z - boxInset + 4, 4, hakoFolder)
	crate(`{kyoten.id}-2`, kyoten.x - boxInset + 5, kyoten.z - boxInset, 3, hakoFolder)
	crate(`{kyoten.id}-3`, kyoten.x + boxInset, kyoten.z + boxInset - 4, 4, hakoFolder)
end

-- 作った物に印を付けて、区画へ置く
for _, folder in made do
	folder:SetAttribute(MARK, VERSION)
	folder.Parent = mejirushi
end
kazari:SetAttribute(MARK, VERSION)
kazari.Parent = kukaku

local counts = {}
for _, folder in { kyotenFolder, tsunagariFolder, taihiFolder, rakusekiFolder, daikakeiFolder } :: { Instance } do
	local n = 0
	for _, descendant in folder:GetDescendants() do
		if descendant:IsA("BasePart") then
			n += 1
		end
	end
	table.insert(counts, `{folder.Name} {n}`)
end
local decor = 0
for _, descendant in kazari:GetDescendants() do
	if descendant:IsA("BasePart") then
		decor += 1
	end
end
print(
	`[Iga1Kari] 置いた（版 {VERSION}）。目印: {table.concat(counts, "、")}。装飾 {decor} 個（KariSenjo）`
)
