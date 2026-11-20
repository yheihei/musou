--!strict
-- ロビーと区画の取得。ロビーは Workspace.Lobby、区画は Workspace.Stages の下にプレースで置き、
-- Git では管理しない（ADR 0006）。区画や目印が欠けていたら警告を出す。
-- 目印の名前と検証は ReplicatedStorage.Shared.Mejirushi にある。
--
-- - 起動時に、灰箱の区画（配置の構成の shikenMejirushi.kariKukaku。#159）がプレースに無ければ、平らな床と範囲の目印だけの
--   区画を作る（プレースには保存しない。拠点などの目印は HaichiService が構成の位置から作る）。プレースに同じ名前の区画が
--   あれば何もしない。作るのは開発確認用の欄を出している間（Studio。Stages.SHIKEN_ENTRY）だけで、本番のサーバーには
--   床を作らず、その区画の検査を省き、そのステージへの出撃を断る（#159 の PM判断 2026-11-17 19:54）
-- - 起動時にタグ Mejirushi のパーツを透明にする（プレースには編集しやすいよう半透明で保存する）
-- - 起動時に、ロビーの SpawnLocation がプレースで唯一か、ステージの定義表の区画に出撃地点がそろっているかを確かめる

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)

local KukakuService = {}

-- 目印を見せるか。窓口の ShowMejirushi で切り替える
local showMejirushi = false

-- サーバーが作った灰箱の区画（区画名 → ステージ ID）
local kariKukaku: { [string]: string } = {}
-- 開発確認用の欄を出していないので作らなかった灰箱の区画（区画名 → ステージ ID）
local kariNashi: { [string]: string } = {}
-- 灰箱の区画に付ける Attribute（作ったステージ ID）
local KARI_ATTRIBUTE = "KariKukaku"
-- 灰箱の区画の床の厚みと色、範囲の目印の高さ（プレースの試験用ステージの区画と同じ）
local KARI_YUKA_ATSUMI = 4
local KARI_YUKA_COLOR = Color3.fromRGB(107, 140, 71)
local KARI_BOUNDS_TAKASA = 100
-- 灰箱の区画の外周の壁の色（門の壁と同じ。高さと厚みも Config.luau の Mon 節を使う）
local KARI_SOTO_KABE_COLOR = Color3.fromRGB(Config.Mon.KabeColor[1], Config.Mon.KabeColor[2], Config.Mon.KabeColor[3])
local KARI_BOUNDS_COLOR = Color3.fromRGB(120, 180, 255)

local function hide(instance: Instance)
	if instance:IsA("BasePart") then
		instance.Transparency = if showMejirushi then 0.5 else 1
	end
end

-- ロビーの SpawnLocation。無ければ警告を出して nil
function KukakuService.lobbySpawn(): SpawnLocation?
	local lobby = workspace:FindFirstChild(Mejirushi.LOBBY)
	local spawn = lobby and lobby:FindFirstChild(Mejirushi.LOBBY_SPAWN)
	if not spawn or not spawn:IsA("SpawnLocation") then
		warn(`KukakuService: Workspace.{Mejirushi.LOBBY}.{Mejirushi.LOBBY_SPAWN} が無い`)
		return nil
	end
	return spawn
end

-- 区画のフォルダ。無ければ警告を出して nil
function KukakuService.get(name: string): Instance?
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = stages and stages:FindFirstChild(name)
	if not kukaku then
		warn(`KukakuService: 区画 {name} が Workspace.{Mejirushi.STAGES} に無い`)
		return nil
	end
	return kukaku
end

-- 区画の目印のフォルダ。区画か目印のフォルダが無ければ警告を出して nil
function KukakuService.mejirushiOf(name: string): Instance?
	local kukaku = KukakuService.get(name)
	if not kukaku then
		return nil
	end
	local folder = kukaku:FindFirstChild(Mejirushi.FOLDER)
	if not folder then
		warn(`KukakuService: 区画 {name} に目印のフォルダ {Mejirushi.FOLDER} が無い`)
		return nil
	end
	return folder
end

-- 区画の範囲のパーツ。無ければ警告を出して nil
function KukakuService.bounds(name: string): BasePart?
	local folder = KukakuService.mejirushiOf(name)
	if not folder then
		return nil
	end
	local bounds = folder:FindFirstChild(Mejirushi.BOUNDS)
	if not bounds or not bounds:IsA("BasePart") then
		warn(`KukakuService: 区画 {name} に範囲の目印 {Mejirushi.BOUNDS} が無い`)
		return nil
	end
	return bounds
end

export type ShutsugekiChiten = {
	number: number,
	cframe: CFrame,
}

-- 区画の出撃地点を番号の順に返す。欠けた番号や読めない名前があれば警告を出す。区画が無ければ空
function KukakuService.shutsugekiChiten(name: string): { ShutsugekiChiten }
	local folder = KukakuService.mejirushiOf(name)
	if not folder then
		return {}
	end
	local container = folder:FindFirstChild(Mejirushi.SHUTSUGEKI_CHITEN)
	if not container then
		warn(`KukakuService: 区画 {name} に出撃地点のフォルダ {Mejirushi.SHUTSUGEKI_CHITEN} が無い`)
		return {}
	end
	local parts: { [string]: BasePart } = {}
	local names = {}
	for _, child in container:GetChildren() do
		if child:IsA("BasePart") then
			parts[child.Name] = child
			table.insert(names, child.Name)
		end
	end
	local check = Mejirushi.checkShutsugekiChiten(names, Config.Party.MaxMembers)
	local where = `区画 {name} の出撃地点`
	if #check.missing > 0 then
		warn(`KukakuService: {where}に {table.concat(check.missing, "、")} が無い`)
	end
	if #check.duplicated > 0 then
		warn(`KukakuService: {where}の {table.concat(check.duplicated, "、")} が2つ以上ある`)
	end
	if #check.unknown > 0 then
		warn(`KukakuService: {where}の名前 {table.concat(check.unknown, "、")} は番号として読めない`)
	end
	local result = {}
	for _, number in check.numbers do
		table.insert(result, { number = number, cframe = parts[tostring(number)].CFrame })
	end
	return result
end

-- 区画の拠点の目印（<区画>.Mejirushi.Kyoten の下のパーツ）の数。区画か目印のフォルダが無ければ 0（警告は出さない）
function KukakuService.kyotenMejirushiCount(name: string): number
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = stages and stages:FindFirstChild(name)
	local folder = kukaku and kukaku:FindFirstChild(Mejirushi.FOLDER)
	local kyoten = folder and folder:FindFirstChild(Mejirushi.KYOTEN)
	local count = 0
	for _, child in if kyoten then kyoten:GetChildren() else {} do
		if child:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

-- 灰箱の区画（#159）を作る。配置の構成に kariKukaku があり、プレースにその区画が無いステージだけ。作った区画名を返す。
-- 開発確認用の欄を出していない間（本番のサーバー。Haichi.kariKukakuWake）は作らず、作らなかった区画を覚える
function KukakuService.tsukuruKariKukaku(): { string }
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	if not stages then
		warn(`KukakuService: Workspace.{Mejirushi.STAGES} が無いので、灰箱の区画を作れない`)
		return {}
	end
	local wake = Haichi.kariKukakuWake(Stages.SHIKEN_ENTRY)
	for _, stageId in wake.tsukuranai do
		local stage = Stages.get(stageId)
		if stage and not stages:FindFirstChild(stage.kukaku) then
			kariNashi[stage.kukaku] = stageId
		end
	end
	local made = {}
	for _, stageId in wake.tsukuru do
		local stage = Stages.get(stageId)
		local mejirushi = Haichi.definitions[stageId].shikenMejirushi
		local chushin = if mejirushi then mejirushi.kariKukaku else nil
		if not stage or not mejirushi or not chushin or stages:FindFirstChild(stage.kukaku) then
			continue
		end
		local kukaku = Instance.new("Folder")
		kukaku.Name = stage.kukaku
		kukaku:SetAttribute(KARI_ATTRIBUTE, stageId)
		local yuka = Instance.new("Part")
		yuka.Name = "Floor"
		yuka.Anchored = true
		yuka.Size = Vector3.new(mejirushi.kukakuSizeX, KARI_YUKA_ATSUMI, mejirushi.kukakuSizeZ)
		yuka.Position = Vector3.new(chushin.x, -KARI_YUKA_ATSUMI / 2, chushin.z)
		yuka.Material = Enum.Material.Grass
		yuka.Color = KARI_YUKA_COLOR
		yuka.TopSurface = Enum.SurfaceType.Smooth
		yuka.BottomSurface = Enum.SurfaceType.Smooth
		yuka.Parent = kukaku
		-- 外周の壁（#154・#159 の PM判断 2026-11-20 09:45「don't accept falling off world as intended gate feedback」）。灰箱の床は
		-- 縁が開いていて、門の壁の端を回り込もうとすると床から落ちてソロの敗北になった（2026-11-20 の Studio）。床の縁の内側に、
		-- 門の壁（MonService）と同じ高さ・厚み・色の壁を 4 枚立てて、区画の外へ出られなくする
		local atsusa = Config.Mon.Atsusa
		local takasa = Config.Mon.Takasa
		local hanX = mejirushi.kukakuSizeX / 2 - atsusa / 2
		local hanZ = mejirushi.kukakuSizeZ / 2 - atsusa / 2
		local sotoKabe = {
			{ name = "SotoKabeKita", x = 0, z = -hanZ, sizeX = mejirushi.kukakuSizeX, sizeZ = atsusa },
			{ name = "SotoKabeMinami", x = 0, z = hanZ, sizeX = mejirushi.kukakuSizeX, sizeZ = atsusa },
			{ name = "SotoKabeHigashi", x = hanX, z = 0, sizeX = atsusa, sizeZ = mejirushi.kukakuSizeZ },
			{ name = "SotoKabeNishi", x = -hanX, z = 0, sizeX = atsusa, sizeZ = mejirushi.kukakuSizeZ },
		}
		for _, item in sotoKabe do
			local kabe = Instance.new("Part")
			kabe.Name = item.name
			kabe.Anchored = true
			kabe.CanTouch = false
			kabe.CastShadow = false
			kabe.Size = Vector3.new(item.sizeX, takasa, item.sizeZ)
			kabe.Position = Vector3.new(chushin.x + item.x, takasa / 2, chushin.z + item.z)
			kabe.Material = Enum.Material.Concrete
			kabe.Color = KARI_SOTO_KABE_COLOR
			kabe.TopSurface = Enum.SurfaceType.Smooth
			kabe.BottomSurface = Enum.SurfaceType.Smooth
			kabe.Parent = kukaku
		end
		local folder = Instance.new("Folder")
		folder.Name = Mejirushi.FOLDER
		local bounds = Instance.new("Part")
		bounds.Name = Mejirushi.BOUNDS
		bounds.Anchored = true
		bounds.CanCollide = false
		bounds.CanTouch = false
		bounds.CanQuery = false
		bounds.CastShadow = false
		bounds.Locked = true
		bounds.Size = Vector3.new(mejirushi.kukakuSizeX, KARI_BOUNDS_TAKASA, mejirushi.kukakuSizeZ)
		bounds.Position = Vector3.new(chushin.x, KARI_BOUNDS_TAKASA / 4, chushin.z)
		bounds.Material = Enum.Material.SmoothPlastic
		bounds.Color = KARI_BOUNDS_COLOR
		bounds.Transparency = 0.9
		CollectionService:AddTag(bounds, Mejirushi.TAG)
		bounds.Parent = folder
		folder.Parent = kukaku
		kukaku.Parent = stages
		kariKukaku[stage.kukaku] = stageId
		table.insert(made, stage.kukaku)
	end
	return made
end

-- 区画 name がサーバーの作った灰箱の区画か
function KukakuService.isKariKukaku(name: string): boolean
	return kariKukaku[name] ~= nil
end

-- 区画 name が、開発確認用の欄を出していないので作らなかった灰箱の区画か（本番のサーバー）。
-- この区画は無いのが正しいので、目印を探さない（警告を出さない）。出撃は StageService が断る
function KukakuService.isKariNashi(name: string): boolean
	return kariNashi[name] ~= nil
end

-- ロビーと、ステージの定義表の全区画の目印を確かめる。欠けていれば警告を出す
function KukakuService.validate()
	local lobby = KukakuService.lobbySpawn()
	local spawns = 0
	for _, descendant in workspace:GetDescendants() do
		if descendant:IsA("SpawnLocation") then
			spawns += 1
		end
	end
	if lobby and spawns > 1 then
		warn(
			`KukakuService: SpawnLocation がロビーのほかに {spawns - 1} 個ある。ロビーの1個だけにする`
		)
	end
	local names = {}
	for _, stage in Stages.definitions do
		if not table.find(names, stage.kukaku) then
			table.insert(names, stage.kukaku)
		end
	end
	table.sort(names)
	for _, name in names do
		-- 作らなかった灰箱の区画は、無いのが正しい
		if kariNashi[name] then
			continue
		end
		KukakuService.bounds(name)
		-- 灰箱の区画の出撃地点は、この後に HaichiService が構成の位置から作る
		if not kariKukaku[name] then
			KukakuService.shutsugekiChiten(name)
		end
	end
end

local function describe(name: string): { [string]: any }
	if kariNashi[name] then
		return { kukaku = name, kariNashi = kariNashi[name] }
	end
	local bounds = KukakuService.bounds(name)
	local chiten = {}
	for _, point in KukakuService.shutsugekiChiten(name) do
		local position = point.cframe.Position
		local look = point.cframe.LookVector
		table.insert(chiten, {
			number = point.number,
			position = { math.round(position.X), math.round(position.Y), math.round(position.Z) },
			look = { math.round(look.X * 100) / 100, math.round(look.Z * 100) / 100 },
		})
	end
	local result: { [string]: any } = { kukaku = name, shutsugekiChiten = chiten, kari = kariKukaku[name] }
	if bounds then
		local position = bounds.Position
		result.bounds = {
			center = { math.round(position.X), math.round(position.Y), math.round(position.Z) },
			size = { bounds.Size.X, bounds.Size.Y, bounds.Size.Z },
		}
	end
	return result
end

local function registerDebugCommands()
	DebugCommand.register(
		"ShowMejirushi",
		"<true|false>",
		"目印（タグ Mejirushi のパーツ）を半透明で見せるか、透明に戻すかを切り替える",
		function(value)
			showMejirushi = value == true or value == "true"
			local count = 0
			for _, instance in CollectionService:GetTagged(Mejirushi.TAG) do
				hide(instance)
				count += 1
			end
			return `目印 {count} 個を{if showMejirushi then "見せた" else "透明にした"}`
		end
	)
	DebugCommand.register(
		"DumpKukaku",
		"[区画名]",
		"区画の範囲と出撃地点を JSON で返す（区画名を省くと、ロビーと区画の一覧）",
		function(name)
			if name ~= nil then
				if type(name) == "string" and kariNashi[name] then
					return HttpService:JSONEncode(describe(name))
				end
				if type(name) ~= "string" or not KukakuService.get(name) then
					return `区画 {tostring(name)} が Workspace.{Mejirushi.STAGES} に無い（警告を出した）`
				end
				return HttpService:JSONEncode(describe(name))
			end
			local stages = workspace:FindFirstChild(Mejirushi.STAGES)
			local names = {}
			for _, child in if stages then stages:GetChildren() else {} do
				table.insert(names, child.Name)
			end
			table.sort(names)
			local lobby = KukakuService.lobbySpawn()
			return HttpService:JSONEncode({
				lobby = if lobby
					then { math.round(lobby.Position.X), math.round(lobby.Position.Y), math.round(lobby.Position.Z) }
					else nil,
				kukaku = names,
			})
		end
	)
end

function KukakuService.start()
	local made = KukakuService.tsukuruKariKukaku()
	if #made > 0 then
		print(`[Kukaku] 灰箱の区画を作った（{table.concat(made, "、")}）`)
	end
	local nashi = {}
	for name in kariNashi do
		table.insert(nashi, name)
	end
	if #nashi > 0 then
		table.sort(nashi)
		print(
			`[Kukaku] 灰箱の区画を作らなかった（{table.concat(nashi, "、")}。開発確認用の欄を出していないサーバー）`
		)
	end
	for _, instance in CollectionService:GetTagged(Mejirushi.TAG) do
		hide(instance)
	end
	-- 窓口のコマンドがテストプレイ中に作る目印も透明にする
	CollectionService:GetInstanceAddedSignal(Mejirushi.TAG):Connect(hide)
	registerDebugCommands()
	KukakuService.validate()
end

return KukakuService
