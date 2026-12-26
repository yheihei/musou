--!strict
-- ステージの配置を、構成（ReplicatedStorage.Shared.Haichi）とプレースの目印から読み込む（ADR 0006）。
-- 拠点の目印は <区画>.Mejirushi.Kyoten の下に拠点 ID の名前で、つながりの道筋は <区画>.Mejirushi.Tsunagari の下の
-- フォルダ（Attribute の KyotenA・KyotenB）に経由点 1、2… を置く。構成と目印の食い違いは警告を出す。
--
-- - 構成にあって目印が無い拠点は読み込まない。目印が無いつながりは、拠点の間をまっすぐ結ぶ
-- - 同じ拠点・つながり・経由点の目印が2個以上あれば（Studio の複製は同じ名前のまま増える）、警告を出してどれか1個だけを使う。
--   拠点とつながりの重なりは DumpHaichi の warnings にも入る
-- - 試験用ステージの目印は構成に位置を持ち、テストプレイ中に作る（プレースには保存しない）。
--   目印が無ければ読み込むときに作り、窓口の PlaceShikenMejirushi でも作り直せる。
--   イベントシーンのカメラと役者の目印（<区画>.Mejirushi.EventScene）も一緒に作る。
--   出撃地点も構成に持つステージは、プレースの区画の出撃地点を構成の位置で置き換える。出撃する前に出撃地点を引けるよう、
--   サーバーが動き出したときに目印を作る（#117）
-- - 首領は Stages.luau の両軍の首領を、その軍の本陣から出す
-- - 落石地点と大火計地域は目印だけで完結させる（<区画>.Mejirushi.RakusekiChiten・DaikakeiChiiki）。
--   出撃したときに出撃したステージの区画の目印だけを読み、参照する拠点とつながりを構成と突き合わせて警告を出す。
--   使えない地点（ID の重複、無い拠点、結ばれていない区間）は読み込まない。目印は透明にし、当たり判定・接触・空間クエリから外す
-- - 秘計の発動者から Config.luau の距離（Hikei 節の TargetRange）以内で一番近い落石地点と大火計地域を返す
-- - 大火計地域は、道の障壁（#129）の通れる範囲と重ならないもの（誰も入れない地域）を選ばない（#124 の PM判断 2026-10-27 の
--   暫定 C。通れる範囲の外の地域へ空振りして使用回数だけ失わせない）。重なりの判定は MichiShohekiService が
--   setDaikakeiHairuProvider で渡す。障壁を置いていない間は全部の地域を選ぶ
-- - 再出撃の退避地点（<区画>.Mejirushi.TaihiChiten。#117）も目印だけで完結させ、出撃したときに読む。
--   Attribute の Kyoten が本陣を指す地点だけ使う（Haichi.checkTaihiChiten）。パーツの位置と向きが立つ場所と向き
-- - 窓口の WarpToHikeiChiten で移す先が秘計の落石の岩の並びの中なら（岩を落とした地点の中心へ移すとき）、移す前にいた側の岩の
--   外へ寄せる（#99。プレイヤーはどちらの軍の岩にも止まり、地面の高さの計算は岩を数えないので、そのままだと柱の中に立たせて
--   地面の下へ落とす。寄せる関数は RakusekiService が setPlayerSotoProvider で渡す）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local KawariJonin = require(ReplicatedStorage.Shared.KawariJonin)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local KukakuService = require(script.Parent.KukakuService)
local StageService = require(script.Parent.StageService)

export type LoadedKyoten = {
	id: string,
	honjin: boolean,
	gun: Gun.Gun,
	-- 拠点の範囲の中心と向き、大きさ
	cframe: CFrame,
	size: Vector3,
}

export type LoadedTsunagari = {
	kyotenA: string,
	kyotenB: string,
	-- kyotenA から kyotenB へたどる順の経由点（両端の拠点は含まない）
	keiyuten: { Vector3 },
}

export type LoadedShuryo = {
	gun: Gun.Gun,
	characterId: string,
	-- 出す本陣の拠点 ID
	kyoten: string,
}

export type LoadedRakuseki = {
	id: string,
	-- 塞ぐ区間（つながり）の両端の拠点 ID
	kyotenA: string,
	kyotenB: string,
	-- 岩を落とす位置
	position: Vector3,
	-- 罠だけの地点か（#665。目印の Attribute の WanaDake。秘計の落石の的にせず、使える場所にも数えない）
	wanaDake: boolean?,
}

export type LoadedDaikakei = {
	id: string,
	-- 範囲の中心と向き、大きさ
	cframe: CFrame,
	size: Vector3,
	-- 罠だけの地域か（#407。目印の Attribute の WanaDake。秘計の大火計の的にせず、使える場所にも数えない）
	wanaDake: boolean?,
}

export type LoadedTaihi = {
	id: string,
	-- 退避先にする本陣の拠点 ID
	kyoten: string,
	-- 目印の位置と向き。高さは目印の下の面（地面）
	position: Vector3,
	facing: Vector3,
}

export type LoadedTaihiChiten = {
	stageId: string,
	taihi: { LoadedTaihi },
	-- 使えない地点（警告に出したもの）
	warnings: { string },
}

export type LoadedHikeiMejirushi = {
	stageId: string,
	rakuseki: { LoadedRakuseki },
	daikakei: { LoadedDaikakei },
	-- 使えない地点（警告に出したもの）
	warnings: { string },
}

export type Loaded = {
	stageId: string,
	kyoten: { LoadedKyoten },
	tsunagari: { LoadedTsunagari },
	-- 兵站だけのつながり（Haichi.luau の heitanTsunagari）。兵站線と表示だけが読み、歩く経路には使わない。
	-- keiyuten は表示の線がたどる点
	heitanTsunagari: { LoadedTsunagari },
	butai: { Haichi.Butai },
	shuryo: { LoadedShuryo },
	-- 構成と目印の食い違い（警告に出したもの）
	warnings: { string },
}

local HaichiService = {}

-- 試験用ステージの拠点の目印の高さと、経由点の目印の大きさ（スタッド）
local KYOTEN_HEIGHT = 30
local KEIYUTEN_SIZE = 2
local KEIYUTEN_COLOR = Color3.fromRGB(255, 255, 255)
-- 試験用ステージの落石地点の目印の大きさと、大火計地域の目印の厚み（スタッド）
local RAKUSEKI_SIZE = 4
local DAIKAKEI_THICKNESS = 2
local RAKUSEKI_COLOR = Color3.fromRGB(150, 110, 70)
local DAIKAKEI_COLOR = Color3.fromRGB(230, 90, 30)
-- 試験用ステージのイベントシーンのカメラと役者の目印の大きさ（スタッド）
local CAMERA_SIZE = Vector3.new(1, 1, 2)
local YAKUSHA_SIZE = Vector3.new(2, 5, 1)
local CAMERA_COLOR = Color3.fromRGB(80, 200, 240)
local YAKUSHA_COLOR = Color3.fromRGB(240, 240, 120)
-- 試験用ステージの出撃地点の目印の大きさ（プレースの出撃地点と同じ。スタッド）
local SHUTSUGEKI_SIZE = Vector3.new(4, 1, 4)
local SHUTSUGEKI_COLOR = Color3.fromRGB(120, 230, 120)
-- 試験用ステージの飛び道具を遮る物の目印の高さ（スタッド）と色（#402）
local SAEGIRI_HEIGHT = 4
local SAEGIRI_COLOR = Color3.fromRGB(150, 140, 80)
-- 試験用ステージの退避地点の目印の大きさ（スタッド）と色
local TAIHI_SIZE = Vector3.new(4, 1, 4)
local TAIHI_COLOR = Color3.fromRGB(120, 200, 255)

-- 出撃しているステージの落石地点と大火計地域。ロビーでは nil
local currentHikei: LoadedHikeiMejirushi? = nil
-- 出撃しているステージの退避地点。ロビーでは nil
local currentTaihi: LoadedTaihiChiten? = nil
-- プレイヤーを移す位置 (x, z) と移す前にいた位置を受け、落石の岩の並びの中なら、移す前にいた側の岩の外へ寄せた位置を返す関数
-- （RakusekiService.sotoOfPlayer を RakusekiService が渡す。RakusekiService はこのモジュールを読むので、ここからは読めない）
local playerSotoProvider: Rakuseki.PlayerSoto? = nil
-- 大火計地域に誰かが入れるか（道の障壁の通れる範囲と重なるか）を返す関数（MichiShohekiService が渡す。
-- MichiShohekiService はこのモジュールを読むので、ここからは読めない）
local daikakeiHairuProvider: ((chiiki: LoadedDaikakei) -> boolean)? = nil
-- まだ出ていない大火計地域の ID（#278。setDaikakeiKakushi）。地面の枠を出さず、nearestDaikakeiChiiki が選ばない
local daikakeiKakushi: { [string]: boolean } = {}

local function makeMarker(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = 0.5
	CollectionService:AddTag(part, Mejirushi.TAG)
	part.Parent = parent
	return part
end

-- 区画の中心からの (x, z) の、ワールドでの地面の位置
local function groundPoint(center: Vector3, x: number, z: number): Vector3
	local worldX, worldZ = center.X + x, center.Z + z
	local y = Ground.heightAt(worldX, worldZ) or center.Y
	return Vector3.new(worldX, y, worldZ)
end

-- 試験用ステージの目印を、構成の位置から作り直す。作ったら true
function HaichiService.placeShikenMejirushi(stageId: string): boolean
	local stage = Stages.get(stageId)
	local haichi = Haichi.get(stageId)
	local mejirushi = haichi and haichi.shikenMejirushi
	if not stage or not haichi or not mejirushi then
		warn(`HaichiService: {stageId} は目印の位置をコードに持つ試験用ステージではない`)
		return false
	end
	local folder = KukakuService.mejirushiOf(stage.kukaku)
	local bounds = KukakuService.bounds(stage.kukaku)
	if not folder or not bounds then
		return false
	end
	if
		math.abs(bounds.Size.X - mejirushi.kukakuSizeX) > 0.5
		or math.abs(bounds.Size.Z - mejirushi.kukakuSizeZ) > 0.5
	then
		warn(
			`HaichiService: 区画 {stage.kukaku} の範囲（{bounds.Size.X} × {bounds.Size.Z}）が構成の大きさ（{mejirushi.kukakuSizeX} × {mejirushi.kukakuSizeZ}）と違う`
		)
	end
	for _, name in
		{
			Mejirushi.KYOTEN,
			Mejirushi.TSUNAGARI,
			Mejirushi.RAKUSEKI_CHITEN,
			Mejirushi.DAIKAKEI_CHIIKI,
			Mejirushi.TAIHI_CHITEN,
			Mejirushi.EVENT_SCENE,
		}
	do
		local old = folder:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local center = bounds.Position
	-- 出撃地点を構成に持つなら、プレースの区画の出撃地点に代えて置く
	local shutsugekiFolder: Folder? = nil
	if mejirushi.shutsugekiChiten then
		local old = folder:FindFirstChild(Mejirushi.SHUTSUGEKI_CHITEN)
		if old then
			old:Destroy()
		end
		local created = Instance.new("Folder")
		created.Name = Mejirushi.SHUTSUGEKI_CHITEN
		for number, ichi in mejirushi.shutsugekiChiten do
			local standing = groundPoint(center, ichi.x, ichi.z) + Vector3.new(0, SHUTSUGEKI_SIZE.Y / 2, 0)
			local facingX, facingZ = Haichi.facingOf(ichi.facing)
			makeMarker(
				tostring(number),
				SHUTSUGEKI_SIZE,
				CFrame.lookAt(standing, standing + Vector3.new(facingX, 0, facingZ)),
				SHUTSUGEKI_COLOR,
				created
			)
		end
		shutsugekiFolder = created
	end
	local kyotenFolder = Instance.new("Folder")
	kyotenFolder.Name = Mejirushi.KYOTEN
	for _, kyoten in haichi.kyoten do
		local ichi = mejirushi.kyoten[kyoten.id]
		if ichi then
			local ground = groundPoint(center, ichi.x, ichi.z)
			makeMarker(
				kyoten.id,
				Vector3.new(ichi.sizeX, KYOTEN_HEIGHT, ichi.sizeZ),
				CFrame.new(ground + Vector3.new(0, KYOTEN_HEIGHT / 2, 0)),
				Colors.Gun[kyoten.gun],
				kyotenFolder
			)
		end
	end
	local tsunagariFolder = Instance.new("Folder")
	tsunagariFolder.Name = Mejirushi.TSUNAGARI
	for _, tsunagari in mejirushi.tsunagari do
		local route = Instance.new("Folder")
		route.Name = `{tsunagari.kyotenA}-{tsunagari.kyotenB}`
		route:SetAttribute(Mejirushi.KYOTEN_A, tsunagari.kyotenA)
		route:SetAttribute(Mejirushi.KYOTEN_B, tsunagari.kyotenB)
		for index, point in tsunagari.keiyuten do
			local ground = groundPoint(center, point.x, point.z)
			makeMarker(
				tostring(index),
				Vector3.one * KEIYUTEN_SIZE,
				CFrame.new(ground + Vector3.new(0, KEIYUTEN_SIZE / 2, 0)),
				KEIYUTEN_COLOR,
				route
			)
		end
		route.Parent = tsunagariFolder
	end
	local rakusekiFolder = Instance.new("Folder")
	rakusekiFolder.Name = Mejirushi.RAKUSEKI_CHITEN
	for _, chiten in mejirushi.rakusekiChiten do
		local ground = groundPoint(center, chiten.x, chiten.z)
		local part = makeMarker(
			chiten.id,
			Vector3.one * RAKUSEKI_SIZE,
			CFrame.new(ground + Vector3.new(0, RAKUSEKI_SIZE / 2, 0)),
			RAKUSEKI_COLOR,
			rakusekiFolder
		)
		part:SetAttribute(Mejirushi.KYOTEN_A, chiten.kyotenA)
		part:SetAttribute(Mejirushi.KYOTEN_B, chiten.kyotenB)
		-- 罠だけの地点の印（#665。省いた地点には書かない）
		part:SetAttribute(Mejirushi.WANA_DAKE, if chiten.wanaDake then true else nil)
	end
	local daikakeiFolder = Instance.new("Folder")
	daikakeiFolder.Name = Mejirushi.DAIKAKEI_CHIIKI
	for _, chiiki in mejirushi.daikakeiChiiki do
		local ground = groundPoint(center, chiiki.x, chiiki.z)
		local part = makeMarker(
			chiiki.id,
			Vector3.new(chiiki.sizeX, DAIKAKEI_THICKNESS, chiiki.sizeZ),
			CFrame.new(ground + Vector3.new(0, DAIKAKEI_THICKNESS / 2, 0)),
			DAIKAKEI_COLOR,
			daikakeiFolder
		)
		-- 罠だけの地域の印（#407。省いた地域には書かない）
		part:SetAttribute(Mejirushi.WANA_DAKE, if chiiki.wanaDake then true else nil)
	end
	local taihiFolder = Instance.new("Folder")
	taihiFolder.Name = Mejirushi.TAIHI_CHITEN
	for _, chiten in mejirushi.taihiChiten or {} do
		local standing = groundPoint(center, chiten.x, chiten.z) + Vector3.new(0, TAIHI_SIZE.Y / 2, 0)
		local facingX, facingZ = Haichi.facingOf(chiten.facing)
		local part = makeMarker(
			chiten.id,
			TAIHI_SIZE,
			CFrame.lookAt(standing, standing + Vector3.new(facingX, 0, facingZ)),
			TAIHI_COLOR,
			taihiFolder
		)
		part:SetAttribute(Mejirushi.TAIHI_KYOTEN, chiten.kyoten)
	end
	local eventSceneFolder = Instance.new("Folder")
	eventSceneFolder.Name = Mejirushi.EVENT_SCENE
	for sceneId, scene in mejirushi.eventScene or {} do
		local sceneFolder = Instance.new("Folder")
		sceneFolder.Name = sceneId
		local cameraFolder = Instance.new("Folder")
		cameraFolder.Name = Mejirushi.CAMERA
		for name, shot in scene.camera do
			local position = groundPoint(center, shot.x, shot.z) + Vector3.new(0, shot.y, 0)
			local look = groundPoint(center, shot.lookX, shot.lookZ) + Vector3.new(0, shot.lookY, 0)
			makeMarker(name, CAMERA_SIZE, CFrame.lookAt(position, look), CAMERA_COLOR, cameraFolder)
		end
		local yakushaFolder = Instance.new("Folder")
		yakushaFolder.Name = Mejirushi.YAKUSHA
		for name, ichi in scene.yakusha do
			local standing = groundPoint(center, ichi.x, ichi.z) + Vector3.new(0, YAKUSHA_SIZE.Y / 2, 0)
			local facingX, facingZ = Haichi.facingOf(ichi.facing)
			makeMarker(
				name,
				YAKUSHA_SIZE,
				CFrame.lookAt(standing, standing + Vector3.new(facingX, 0, facingZ)),
				YAKUSHA_COLOR,
				yakushaFolder
			)
		end
		cameraFolder.Parent = sceneFolder
		yakushaFolder.Parent = sceneFolder
		sceneFolder.Parent = eventSceneFolder
	end
	-- 飛び道具の射線を遮る物（#402。竹束・土塁）。パーツの X が幅、Z が奥行きで、奥行きの向きが facing。構成に行のある
	-- ステージだけ作り直す（行の無いステージには何も足さず、プレースに置いた遮る物の目印にも触らない）
	if mejirushi.saegiri then
		local old = folder:FindFirstChild(Mejirushi.SAEGIRI)
		if old then
			old:Destroy()
		end
		local saegiriFolder = Instance.new("Folder")
		saegiriFolder.Name = Mejirushi.SAEGIRI
		for _, saegiri in mejirushi.saegiri do
			local ground = groundPoint(center, saegiri.x, saegiri.z) + Vector3.new(0, SAEGIRI_HEIGHT / 2, 0)
			local facingX, facingZ = Haichi.facingOf(saegiri.facing)
			makeMarker(
				saegiri.id,
				Vector3.new(saegiri.sizeX, SAEGIRI_HEIGHT, saegiri.sizeZ),
				CFrame.lookAt(ground, ground + Vector3.new(facingX, 0, facingZ)),
				SAEGIRI_COLOR,
				saegiriFolder
			)
		end
		saegiriFolder.Parent = folder
	end
	kyotenFolder.Parent = folder
	tsunagariFolder.Parent = folder
	rakusekiFolder.Parent = folder
	daikakeiFolder.Parent = folder
	taihiFolder.Parent = folder
	eventSceneFolder.Parent = folder
	if shutsugekiFolder then
		shutsugekiFolder.Parent = folder
	end
	return true
end

-- 目印のパーツを、透明（KukakuService がタグで透明にする）で当たり判定・接触・空間クエリの外に置き直す
local function settleMarker(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	if not CollectionService:HasTag(part, Mejirushi.TAG) then
		CollectionService:AddTag(part, Mejirushi.TAG)
	end
end

-- 目印のフォルダの下のパーツを名前の順に返す
local function markerParts(folder: Instance?): { BasePart }
	local parts = {}
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	table.sort(parts, function(a, b)
		return a.Name < b.Name
	end)
	return parts
end

-- ステージの落石地点と大火計地域を、出撃したステージの区画の目印だけから読み込む。
-- 構成と突き合わせて使えない地点は外し、警告を出す。構成か区画が無いステージでは nil（警告は出さない）
function HaichiService.loadHikeiMejirushi(stageId: string): LoadedHikeiMejirushi?
	local stage = Stages.get(stageId)
	local haichi = Haichi.get(stageId)
	if not stage or not haichi then
		return nil
	end
	local folder = KukakuService.mejirushiOf(stage.kukaku)
	if not folder then
		return nil
	end
	if haichi.shikenMejirushi and not folder:FindFirstChild(Mejirushi.RAKUSEKI_CHITEN) then
		HaichiService.placeShikenMejirushi(stageId)
	end
	local where = `ステージ {stageId} の`
	local loaded: LoadedHikeiMejirushi = { stageId = stageId, rakuseki = {}, daikakei = {}, warnings = {} }

	local rakusekiParts = markerParts(folder:FindFirstChild(Mejirushi.RAKUSEKI_CHITEN))
	local rakusekiMarks: { Haichi.RakusekiMejirushi } = {}
	for _, part in rakusekiParts do
		settleMarker(part)
		local kyotenA = part:GetAttribute(Mejirushi.KYOTEN_A)
		local kyotenB = part:GetAttribute(Mejirushi.KYOTEN_B)
		table.insert(rakusekiMarks, {
			id = part.Name,
			kyotenA = if type(kyotenA) == "string" then kyotenA else nil,
			kyotenB = if type(kyotenB) == "string" then kyotenB else nil,
		})
	end
	local usableRakuseki, rakusekiProblems = Haichi.checkRakusekiChiten(haichi, rakusekiMarks)
	for index, mark in rakusekiMarks do
		if usableRakuseki[mark.id] then
			usableRakuseki[mark.id] = nil
			table.insert(loaded.rakuseki, {
				id = mark.id,
				kyotenA = mark.kyotenA :: string,
				kyotenB = mark.kyotenB :: string,
				position = rakusekiParts[index].Position,
				wanaDake = if rakusekiParts[index]:GetAttribute(Mejirushi.WANA_DAKE) == true then true else nil,
			})
		end
	end

	local daikakeiParts = markerParts(folder:FindFirstChild(Mejirushi.DAIKAKEI_CHIIKI))
	local daikakeiIds = {}
	for _, part in daikakeiParts do
		settleMarker(part)
		part:SetAttribute(Mejirushi.KAKUSHI, if daikakeiKakushi[part.Name] then true else nil)
		table.insert(daikakeiIds, part.Name)
	end
	local usableDaikakei, daikakeiProblems = Haichi.checkDaikakeiChiiki(daikakeiIds)
	for _, part in daikakeiParts do
		if usableDaikakei[part.Name] then
			usableDaikakei[part.Name] = nil
			table.insert(loaded.daikakei, {
				id = part.Name,
				cframe = part.CFrame,
				size = part.Size,
				wanaDake = if part:GetAttribute(Mejirushi.WANA_DAKE) == true then true else nil,
			})
		end
	end

	for _, problems in { rakusekiProblems, daikakeiProblems } do
		for _, message in problems do
			table.insert(loaded.warnings, message)
			warn(`HaichiService: {where}秘計の目印: {message}`)
		end
	end
	return loaded
end

-- 出撃しているステージの落石地点と大火計地域。ロビーでは nil
function HaichiService.getHikeiMejirushi(): LoadedHikeiMejirushi?
	return currentHikei
end

-- ステージ stageId に読み込めた、秘計の対象にする場所の数（#359。HikeiService が出撃の時に、持ち込みのうち使える場所の無い
-- 秘計を外すのに使う。判断は Hikei.bashoAru）。秘計の発動が引くのと同じ読み込み済みの目印を数えるので、目印をプレースに持つ
-- ステージも、構成に位置を持つステージも同じに数える。StageService.started を受ける順に頼らないよう、このステージの目印を
-- まだ読んでいなければここで読む（読んだものは持たない。持つのは start の started の側）。構成か区画が無ければどちらも 0
function HaichiService.hikeiBashoOf(stageId: string): Hikei.Basho
	local current = currentHikei
	local loaded = if current and current.stageId == stageId then current else HaichiService.loadHikeiMejirushi(stageId)
	return {
		-- 罠だけの場所（#407 #665）は、使える場所に数えない
		rakusekiChiten = if loaded then Haichi.hikeiMatoKazu(loaded.rakuseki) else 0,
		daikakeiChiiki = if loaded then Haichi.hikeiMatoKazu(loaded.daikakei) else 0,
	}
end

-- ステージの退避地点を、出撃したステージの区画の目印だけから読み込む。構成と突き合わせて使えない地点は外し、
-- 警告を出す。構成か区画が無いステージでは nil（警告は出さない）
function HaichiService.loadTaihiChiten(stageId: string): LoadedTaihiChiten?
	local stage = Stages.get(stageId)
	local haichi = Haichi.get(stageId)
	if not stage or not haichi then
		return nil
	end
	local folder = KukakuService.mejirushiOf(stage.kukaku)
	if not folder then
		return nil
	end
	if haichi.shikenMejirushi and not folder:FindFirstChild(Mejirushi.TAIHI_CHITEN) then
		HaichiService.placeShikenMejirushi(stageId)
	end
	local loaded: LoadedTaihiChiten = { stageId = stageId, taihi = {}, warnings = {} }
	local parts = markerParts(folder:FindFirstChild(Mejirushi.TAIHI_CHITEN))
	local marks: { Haichi.TaihiMejirushi } = {}
	for _, part in parts do
		settleMarker(part)
		local kyoten = part:GetAttribute(Mejirushi.TAIHI_KYOTEN)
		table.insert(marks, { id = part.Name, kyoten = if type(kyoten) == "string" then kyoten else nil })
	end
	local usable, problems = Haichi.checkTaihiChiten(haichi, marks)
	for index, mark in marks do
		if usable[mark.id] then
			usable[mark.id] = nil
			local part = parts[index]
			local look = part.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			table.insert(loaded.taihi, {
				id = mark.id,
				kyoten = mark.kyoten :: string,
				position = part.Position - Vector3.new(0, part.Size.Y / 2, 0),
				facing = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1),
			})
		end
	end
	for _, message in problems do
		table.insert(loaded.warnings, message)
		warn(`HaichiService: ステージ {stageId} の退避地点の目印: {message}`)
	end
	return loaded
end

-- 出撃しているステージの退避地点。ロビーでは空
function HaichiService.getTaihiChiten(): { LoadedTaihi }
	return if currentTaihi then currentTaihi.taihi else {}
end

-- 出撃しているステージの落石地点のうち、position から距離の上限（Config.luau の Hikei 節の TargetRange.Rakuseki）以内で
-- 一番近いもの。罠だけの地点（#665）は選ばない。無ければ nil
function HaichiService.nearestRakusekiChiten(position: Vector3): LoadedRakuseki?
	local current = currentHikei
	if not current then
		return nil
	end
	local candidates = {}
	for _, chiten in current.rakuseki do
		if chiten.wanaDake then
			continue
		end
		local dx, dz = chiten.position.X - position.X, chiten.position.Z - position.Z
		table.insert(candidates, { id = chiten.id, distance = math.sqrt(dx * dx + dz * dz) })
	end
	local id = Hikei.nearest(candidates, Hikei.targetRangeOf("Rakuseki") or 0)
	for _, chiten in current.rakuseki do
		if chiten.id == id then
			return chiten
		end
	end
	return nil
end

-- 出撃しているステージの落石地点 id（罠だけの地点も返す。名指しの落石 = 窮地。#665）。無ければ nil
function HaichiService.rakusekiChitenOf(id: string): LoadedRakuseki?
	for _, chiten in if currentHikei then currentHikei.rakuseki else {} do
		if chiten.id == id then
			return chiten
		end
	end
	return nil
end

-- 出撃しているステージの大火計地域 id（#270 の罠の地域）。無ければ nil
function HaichiService.daikakeiChiikiOf(id: string): LoadedDaikakei?
	local current = currentHikei
	if not current then
		return nil
	end
	for _, chiiki in current.daikakei do
		if chiiki.id == id then
			return chiiki
		end
	end
	return nil
end

-- 出撃しているステージの大火計地域のうち、position から距離の上限（TargetRange.Daikakei）以内で一番近いもの。
-- 距離は地域の縁までの水平の距離で（高さは見ない）、地域の中なら 0。誰も入れない地域と、罠だけの地域（#407）は選ばない。
-- 無ければ nil
function HaichiService.nearestDaikakeiChiiki(position: Vector3): LoadedDaikakei?
	local current = currentHikei
	if not current then
		return nil
	end
	local hairu = daikakeiHairuProvider
	local candidates = {}
	for _, chiiki in current.daikakei do
		-- 罠だけの地域（#407）は選ばない
		if chiiki.wanaDake or daikakeiKakushi[chiiki.id] or (hairu and not hairu(chiiki)) then
			continue
		end
		local offset = chiiki.cframe:PointToObjectSpace(Vector3.new(position.X, chiiki.cframe.Position.Y, position.Z))
		table.insert(
			candidates,
			{ id = chiiki.id, distance = Hikei.distanceToArea(offset.X, offset.Z, chiiki.size.X, chiiki.size.Z) }
		)
	end
	local id = Hikei.nearest(candidates, Hikei.targetRangeOf("Daikakei") or 0)
	for _, chiiki in current.daikakei do
		if chiiki.id == id then
			return chiiki
		end
	end
	return nil
end

-- つながりの道筋の目印。フォルダごとに両端と経由点を返す
local function readTsunagari(folder: Instance?, where: string): { LoadedTsunagari }
	local result = {}
	if not folder then
		return result
	end
	for _, route in folder:GetChildren() do
		local kyotenA = route:GetAttribute(Mejirushi.KYOTEN_A)
		local kyotenB = route:GetAttribute(Mejirushi.KYOTEN_B)
		if type(kyotenA) ~= "string" or type(kyotenB) ~= "string" then
			warn(
				`HaichiService: {where}つながりの目印 {route.Name} に Attribute の {Mejirushi.KYOTEN_A}・{Mejirushi.KYOTEN_B} が無い`
			)
			continue
		end
		local parts: { [string]: BasePart } = {}
		local names = {}
		for _, child in route:GetChildren() do
			if child:IsA("BasePart") then
				parts[child.Name] = child
				table.insert(names, child.Name)
			end
		end
		local numbered, unknown, duplicated = Mejirushi.sortKeiyuten(names)
		if #unknown > 0 then
			warn(
				`HaichiService: {where}つながりの目印 {route.Name} の経由点の名前 {table.concat(
					unknown,
					"、"
				)} は番号として読めない`
			)
		end
		if #duplicated > 0 then
			warn(
				`HaichiService: {where}つながりの目印 {route.Name} の経由点 {table.concat(duplicated, "、")} が2個以上ある（1個だけ使う）`
			)
		end
		local keiyuten = {}
		for _, name in numbered do
			table.insert(keiyuten, parts[name].Position)
		end
		table.insert(result, { kyotenA = kyotenA, kyotenB = kyotenB, keiyuten = keiyuten })
	end
	return result
end

-- ステージの配置を読み込む。構成か区画が無ければ警告を出して nil。
-- partySize（出撃したときの人数。StartInfo の partySize）を渡すと、部隊の並びに加勢の上忍の部隊（#134。KaseiJonin.haichiOf）を
-- 足す。省くと配置の表の部隊だけ（拠点とつながりだけを読む呼び出しと、拠点の所属の拠点兵を決める KyotenService は省く）
-- kawari（StartInfo の kawari。#595）を渡すと、選ばれた味方の将の部隊を代わりの上忍が率いる
function HaichiService.load(stageId: string, partySize: number?, kawari: KawariJonin.Hyo?): Loaded?
	local stage = Stages.get(stageId)
	local haichi = Haichi.get(stageId)
	if not stage or not haichi then
		warn(`HaichiService: ステージ {stageId} の配置の構成が無い`)
		return nil
	end
	local folder = KukakuService.mejirushiOf(stage.kukaku)
	if not folder then
		return nil
	end
	if haichi.shikenMejirushi and not folder:FindFirstChild(Mejirushi.KYOTEN) then
		HaichiService.placeShikenMejirushi(stageId)
	end
	local where = `ステージ {stageId} の`
	local kyotenParts: { [string]: BasePart } = {}
	local kyotenNames = {}
	local kyotenFolder = folder:FindFirstChild(Mejirushi.KYOTEN)
	for _, child in if kyotenFolder then kyotenFolder:GetChildren() else {} do
		if child:IsA("BasePart") then
			kyotenParts[child.Name] = child
			table.insert(kyotenNames, child.Name)
		end
	end
	local routes = readTsunagari(folder:FindFirstChild(Mejirushi.TSUNAGARI), where)
	local warnings = Haichi.compareMejirushi(haichi, kyotenNames, routes)
	for _, message in warnings do
		warn(`HaichiService: {where}配置: {message}`)
	end

	local loaded: Loaded = {
		stageId = stageId,
		kyoten = {},
		tsunagari = {},
		heitanTsunagari = {},
		butai = table.clone(
			if partySize then KaseiJonin.haichiOf(haichi, partySize, nil, stage, kawari).butai else haichi.butai
		),
		shuryo = {},
		warnings = warnings,
	}
	for _, kyoten in haichi.kyoten do
		local part = kyotenParts[kyoten.id]
		if part then
			table.insert(loaded.kyoten, {
				id = kyoten.id,
				honjin = kyoten.honjin,
				gun = kyoten.gun,
				cframe = part.CFrame,
				size = part.Size,
			})
		end
	end
	local routeOf: { [string]: LoadedTsunagari } = {}
	for _, route in routes do
		routeOf[Haichi.pairKey(route.kyotenA, route.kyotenB)] = route
	end
	for _, tsunagari in haichi.tsunagari do
		local route = routeOf[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)]
		local keiyuten = {}
		if route then
			keiyuten = table.clone(route.keiyuten)
			-- 目印のフォルダが逆向きなら、経由点も逆にたどる
			if route.kyotenA ~= tsunagari.kyotenA then
				local reversed = {}
				for index = #keiyuten, 1, -1 do
					table.insert(reversed, keiyuten[index])
				end
				keiyuten = reversed
			end
		end
		table.insert(
			loaded.tsunagari,
			{ kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, keiyuten = keiyuten }
		)
	end
	-- 兵站だけのつながりは、両端の拠点の目印がある分だけ読む。表示の点は区画の中心からの位置で持つ
	local bounds = KukakuService.bounds(stage.kukaku)
	for _, tsunagari in haichi.heitanTsunagari or {} do
		if kyotenParts[tsunagari.kyotenA] and kyotenParts[tsunagari.kyotenB] then
			local keiyuten = {}
			if bounds then
				for _, point in tsunagari.keiyuten or {} do
					table.insert(keiyuten, groundPoint(bounds.Position, point.x, point.z))
				end
			end
			table.insert(
				loaded.heitanTsunagari,
				{ kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, keiyuten = keiyuten }
			)
		end
	end
	for _, gun in Gun.list do
		local characterId = if gun == "Mikatagun" then stage.shuryo.mikatagun else stage.shuryo.tekigun
		local honjin = Haichi.shuryoKyotenOf(haichi, stage, gun)
		if characterId and honjin then
			table.insert(loaded.shuryo, { gun = gun, characterId = characterId, kyoten = honjin })
		end
	end
	return loaded
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function summarize(loaded: Loaded, partySize: number?): { [string]: any }
	local kyoten = {}
	for _, item in loaded.kyoten do
		local position = item.cframe.Position
		table.insert(kyoten, {
			id = item.id,
			honjin = item.honjin,
			gun = item.gun,
			center = { round(position.X), round(position.Y), round(position.Z) },
			size = { round(item.size.X), round(item.size.Z) },
		})
	end
	local tsunagari = {}
	for _, item in loaded.tsunagari do
		table.insert(tsunagari, { pair = `{item.kyotenA}-{item.kyotenB}`, keiyuten = #item.keiyuten })
	end
	local heitanTsunagari = {}
	for _, item in loaded.heitanTsunagari do
		table.insert(heitanTsunagari, { pair = `{item.kyotenA}-{item.kyotenB}`, keiyuten = #item.keiyuten })
	end
	local butai = {}
	for _, item in loaded.butai do
		table.insert(butai, {
			id = item.id,
			gun = item.gun,
			jonin = item.jonin,
			hoshin = item.hoshin,
			kyoten = item.kyoten,
			heisu = Haichi.heisuOf(loaded.stageId, item.id, partySize),
		})
	end
	return {
		stageId = loaded.stageId,
		kyoten = kyoten,
		tsunagari = tsunagari,
		heitanTsunagari = heitanTsunagari,
		butai = butai,
		shuryo = loaded.shuryo,
		warnings = loaded.warnings,
	}
end

-- ima は出撃しているステージの読み込み済みのものか（そのときだけ、大火計地域に誰かが入れるか hairu を付ける）
local function describeHikei(loaded: LoadedHikeiMejirushi, ima: boolean): { [string]: any }
	local rakuseki = {}
	for _, chiten in loaded.rakuseki do
		table.insert(rakuseki, {
			id = chiten.id,
			kukan = `{chiten.kyotenA}-{chiten.kyotenB}`,
			position = { round(chiten.position.X), round(chiten.position.Y), round(chiten.position.Z) },
			wanaDake = chiten.wanaDake,
		})
	end
	local daikakei = {}
	for _, chiiki in loaded.daikakei do
		local position = chiiki.cframe.Position
		local _, yaw = chiiki.cframe:ToOrientation()
		local hairu = daikakeiHairuProvider
		table.insert(daikakei, {
			id = chiiki.id,
			center = { round(position.X), round(position.Y), round(position.Z) },
			size = { round(chiiki.size.X), round(chiiki.size.Z) },
			muki = round(math.deg(yaw)),
			hairu = if ima then (if hairu then hairu(chiiki) else true) else nil,
			kakushi = if ima and daikakeiKakushi[chiiki.id] then true else nil,
			wanaDake = chiiki.wanaDake,
		})
	end
	return { stageId = loaded.stageId, rakuseki = rakuseki, daikakei = daikakei, warnings = loaded.warnings }
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpHikeiMejirushi",
		"[ステージ ID]",
		"落石地点と大火計地域を JSON で返す（ステージ ID を省くと、出撃しているステージの読み込み済みのもの。そのときは大火計地域に誰かが入れるか hairu も）",
		function(stageId)
			local loaded = if type(stageId) == "string" then HaichiService.loadHikeiMejirushi(stageId) else currentHikei
			if not loaded then
				return "落石地点と大火計地域を読み込めなかった（出撃していないか、配置の構成が無い）"
			end
			return HttpService:JSONEncode(describeHikei(loaded, loaded == currentHikei))
		end
	)
	DebugCommand.register(
		"FindHikeiChiten",
		"<プレイヤー名>",
		"プレイヤーから距離の上限以内で一番近い落石地点と大火計地域を返す（出撃しているステージ）",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root then
				return `{player.Name} のキャラクターがいない`
			end
			if not currentHikei then
				return "出撃していないか、出撃したステージに配置の構成が無い"
			end
			local rakuseki = HaichiService.nearestRakusekiChiten(root.Position)
			local daikakei = HaichiService.nearestDaikakeiChiiki(root.Position)
			local position = root.Position
			return HttpService:JSONEncode({
				position = { round(position.X), round(position.Y), round(position.Z) },
				rakuseki = if rakuseki then rakuseki.id else nil,
				daikakei = if daikakei then daikakei.id else nil,
			})
		end
	)
	DebugCommand.register(
		"WarpToHikeiChiten",
		"<プレイヤー名> <地点 ID>",
		"プレイヤーを、出撃しているステージの落石地点か大火計地域の中心へ移す（秘計の確認用）",
		function(name, id)
			local player = DebugCommand.findPlayer(name)
			local character = player.Character
			if not character or not character:FindFirstChild("HumanoidRootPart") then
				return `{player.Name} のキャラクターがいない`
			end
			local current = currentHikei
			if not current then
				return "出撃していないか、出撃したステージに配置の構成が無い"
			end
			local target: Vector3? = nil
			for _, chiten in current.rakuseki do
				if chiten.id == id then
					target = chiten.position
				end
			end
			for _, chiiki in current.daikakei do
				if chiiki.id == id then
					target = chiiki.cframe.Position
				end
			end
			if not target then
				return `地点 {tostring(id)} は出撃しているステージの落石地点にも大火計地域にも無い`
			end
			local point = target :: Vector3
			local x, z = point.X, point.Z
			-- 岩を落とした地点の中心なら、移す前にいた側の岩の外へ寄せる（柱の中に立たせない。#99）
			local provider = playerSotoProvider
			local before = character:GetPivot().Position
			if provider then
				x, z = provider(x, z, before.X, before.Z)
			end
			local y = Ground.heightAt(x, z) or point.Y
			character:PivotTo(CFrame.new(x, y + 5, z))
			if x ~= point.X or z ~= point.Z then
				return `{player.Name} を {id} の落石の岩の外 ({round(x)}, {round(z)}) へ移した`
			end
			return `{player.Name} を {id} へ移した`
		end
	)
	DebugCommand.register(
		"DumpTaihiChiten",
		"[ステージ ID]",
		"再出撃の退避地点（id・kyoten・目印の下の面の位置 position・向き facing）と使えない地点の警告を JSON で返す"
			.. "（ステージ ID を省くと、出撃しているステージの読み込み済みのもの）",
		function(stageId)
			local loaded = if type(stageId) == "string" then HaichiService.loadTaihiChiten(stageId) else currentTaihi
			if not loaded then
				return "退避地点を読み込めなかった（出撃していないか、配置の構成が無い）"
			end
			local list = {}
			for _, taihi in loaded.taihi do
				table.insert(list, {
					id = taihi.id,
					kyoten = taihi.kyoten,
					position = { round(taihi.position.X), round(taihi.position.Y), round(taihi.position.Z) },
					facing = { round(taihi.facing.X), round(taihi.facing.Z) },
				})
			end
			return HttpService:JSONEncode({ stageId = loaded.stageId, taihi = list, warnings = loaded.warnings })
		end
	)
	DebugCommand.register(
		"PlaceShikenMejirushi",
		"[ステージ ID]",
		"試験用ステージの拠点・つながり・落石地点・大火計地域・退避地点・イベントシーン・出撃地点の目印を、構成の位置からテストプレイ中だけ作り直す（既定は Test）",
		function(stageId)
			local id = if type(stageId) == "string" then stageId else "Test"
			if not HaichiService.placeShikenMejirushi(id) then
				return `{id} の目印を作れなかった（警告を見る）`
			end
			return `{id} の目印を作った`
		end
	)
	DebugCommand.register(
		"DumpHaichi",
		"<ステージ ID> [人数]",
		"ステージの配置を構成と目印から読み込み、拠点・つながり・部隊・首領を JSON で返す。人数を付けると、その人数で出撃したときに"
			.. "足す加勢の上忍の部隊（#134。TekiKasei1〜）も butai に入れる（出撃せずに編成を読める）",
		function(stageId, ninzu)
			if type(stageId) ~= "string" then
				error("ステージ ID を指定する", 0)
			end
			local partySize = if ninzu ~= nil then math.floor(DebugCommand.toNumber(ninzu, "人数")) else nil
			local loaded = HaichiService.load(stageId, partySize)
			if not loaded then
				return `{stageId} の配置を読み込めなかった（警告を見る）`
			end
			return HttpService:JSONEncode(summarize(loaded, partySize))
		end
	)
end

-- 大火計地域 id を、まだ出ていない地域にする・戻す（#278。まだ出ていない罠の地域）。隠している間は、目印の Attribute
-- （Mejirushi.KAKUSHI）でクライアントが地面の枠を出さず、nearestDaikakeiChiiki が選ばない（大火計の的にならない）。
-- daikakeiChiikiOf は隠していても返す。出撃の前に呼んでもよい（目印を読み込む時に Attribute を書く）。呼んだ側が戻す
function HaichiService.setDaikakeiKakushi(id: string, kakusu: boolean)
	daikakeiKakushi[id] = if kakusu then true else nil
	local stage = if currentHikei then Stages.get(currentHikei.stageId) else nil
	local folder = if stage then KukakuService.mejirushiOf(stage.kukaku) else nil
	local chiikiFolder = if folder then folder:FindFirstChild(Mejirushi.DAIKAKEI_CHIIKI) else nil
	local part = if chiikiFolder then chiikiFolder:FindFirstChild(id) else nil
	if part and part:IsA("BasePart") then
		part:SetAttribute(Mejirushi.KAKUSHI, if kakusu then true else nil)
	end
end

function HaichiService.isDaikakeiKakushi(id: string): boolean
	return daikakeiKakushi[id] == true
end

-- 大火計地域に誰かが入れるか（道の障壁の通れる範囲と重なるか）を返す関数を登録する（MichiShohekiService が渡す。nil で外す）。
-- 入れない地域は nearestDaikakeiChiiki が選ばない（#124 の PM判断 2026-10-27 の暫定 C）
function HaichiService.setDaikakeiHairuProvider(provider: ((chiiki: LoadedDaikakei) -> boolean)?)
	daikakeiHairuProvider = provider
end

-- プレイヤーを移す位置 (x, z) と移す前にいた位置を受け、落石の岩の並びの中なら岩の外へ寄せた位置を返す関数を登録する
-- （RakusekiService が sotoOfPlayer を渡す。nil で外す）。窓口の WarpToHikeiChiten で移す位置を寄せる（#99）
function HaichiService.setPlayerSotoProvider(provider: Rakuseki.PlayerSoto?)
	playerSotoProvider = provider
end

function HaichiService.start()
	registerDebugCommands()
	-- 出撃地点を構成に持つ試験用ステージは、出撃する前に出撃地点を引けるよう、今のうちに目印を作る
	-- （作らなかった灰箱の区画のステージは、区画が無いので飛ばす。本番のサーバー）
	for stageId, haichi in Haichi.definitions do
		local stage = Stages.get(stageId)
		local nashi = stage ~= nil and KukakuService.isKariNashi(stage.kukaku)
		if haichi.shikenMejirushi and haichi.shikenMejirushi.shutsugekiChiten and not nashi then
			HaichiService.placeShikenMejirushi(stageId)
		end
	end
	-- 出撃したステージの区画の落石地点と大火計地域を読み、ロビーへ戻ったら手放す
	StageService.started:Connect(function(info: StageService.StartInfo)
		currentHikei = HaichiService.loadHikeiMejirushi(info.stageId)
		currentTaihi = HaichiService.loadTaihiChiten(info.stageId)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			currentHikei = nil
			currentTaihi = nil
		end
	end)
end

return HaichiService
