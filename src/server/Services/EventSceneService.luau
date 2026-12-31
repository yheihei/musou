--!strict
-- イベントシーンの役者とカメラの位置を区画の目印から読み、PlayEventScene に添えてクライアントへ渡す（ADR 0006）。
-- 役者の見た目の雛形を ReplicatedStorage.Yakusha に置き、クライアントが写して動かす。
-- 台本は ReplicatedStorage.Shared.EventScenes、再生はクライアントの EventSceneController が行う。
--
-- - 目印は <区画>.Mejirushi.EventScene.<シーン ID> の Camera（ショットの名前）と Yakusha（役者の名前）のパーツ
-- - 試験用ステージは目印の位置をコードに持ち（Haichi.luau）、シーンの目印が無ければ流す前に作る
-- - 目印の無い役者は、プレイヤーは出撃地点に、NPC は1番の出撃地点の前に並べる。
--   目印の無いショットは、1番の出撃地点の後ろの上から前を見る位置にする（どちらも警告を出す）
-- - 出撃したプレイヤーの役者（Player1〜Player4）は、出撃した順のメンバーが今使っているキャラクターを演じる
-- - 雛形は起動時に全キャラクターの分を作る。台本に出る NPC の雛形が無ければ流す前に作る
-- - 雛形の見た目は戦場と同じにする。骨の体（#139）を組み終えたキャラクター（今は刃）は KaradaService が組んだ体の写しに
--   名札と武器を付け、ほかは Appearance の仮の見た目（R15）にする。骨の体をまだ組んでいる途中（起動の直後）なら、
--   組み終わりを待たずに仮の見た目の雛形を先に置き、組み終えたら（KaradaService.assembled）骨の体の雛形に替える。
--   待つと、その間に流したイベントシーンでは雛形が無く、クライアントが雛形を待ったうえで役者を出せないので、出撃の流れと
--   役者を欠かさない方を選んだ（KaradaService.start はこの start より後に呼ばれる。init.server.luau）。
--   組めなかったキャラクターと型紙の無いキャラクターは仮の見た目のまま
-- - 台本の hei の役者（下忍の体。#699）は、クランの下忍の型紙の体に下忍の武器だけを付けた雛形（名前は Genin<クラン>）を、流す前に
--   作る。体を組めていなければ警告を出し、その役者を出さない
-- - 窓口の DumpYakusha で、雛形ごとに骨の体か・立つ高さ・Animate・名札・武器を JSON で読む（確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local EventScenes = require(ReplicatedStorage.Shared.EventScenes)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local JoninKarada = require(ReplicatedStorage.Shared.JoninKarada)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local HaichiService = require(script.Parent.HaichiService)
local KaradaService = require(script.Parent.KaradaService)
local KukakuService = require(script.Parent.KukakuService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)
local TochakuService = require(script.Parent.TochakuService)

-- PlayEventScene に添える中身
export type Setting = {
	-- 再生を始める時刻（workspace:GetServerTimeNow の時刻）
	startedAt: number,
	-- ショットの名前から引くカメラの位置と向き
	camera: { [string]: CFrame },
	-- 役者の名前から引く立ち位置と向き
	yakusha: { [string]: CFrame },
	-- 役者と話者の名前から引く、演じるキャラクター ID。出撃した人数より後ろのプレイヤーの役者は入れない
	characters: { [string]: string },
	-- 流す手順を決める条件（出撃しているキャラクターと、最終離脱した上忍。#184）
	joken: EventScenes.Joken,
	-- ステージの区画の名前（場の置物を探す。手順 Kuzusu。#660）
	kukaku: string,
}

local EventSceneService = {}

-- 役者の雛形を置くフォルダ（ReplicatedStorage の下）の名前
EventSceneService.FOLDER = "Yakusha"

-- 目印の無い NPC を並べる、1番の出撃地点からの前の距離と横の間隔（スタッド）
local FALLBACK_FRONT = 12
local FALLBACK_SPACING = 6
-- 目印の無いショットの、1番の出撃地点からの後ろの距離と高さ、見る先の前の距離と高さ（スタッド）
local FALLBACK_CAMERA_BACK = 16
local FALLBACK_CAMERA_UP = 8
local FALLBACK_LOOK_FRONT = 10
local FALLBACK_LOOK_UP = 3
-- 拠点のそばに出すときの、カメラの拠点の中心からの水平の距離の範囲と、地面からの高さ、見る先の高さ、役者の横の間隔（スタッド）
local BASHO_CAMERA_MIN = 14
local BASHO_CAMERA_MAX = 34
local BASHO_CAMERA_RATE = 0.35
local BASHO_CAMERA_UP = 9
local BASHO_LOOK_UP = 4
local BASHO_SPACING = 7

local folder: Folder

-- 役者の雛形に、どの型紙の体の写しかを書く Attribute（#457。後から組み終えた、先に使う型紙の体へ替えるときに読む）
local KARADA_ATTRIBUTE = "YakushaKarada"

-- 骨の体の役者の雛形。組んだ骨の体 body の写しに、名札と武器を付ける（Appearance.createModel と同じく。
-- applyToCharacter の ApplyDescription は当てないので、HipHeight は組んだときの値のまま）。戦いの中の個体の雛形
-- （JoninKotaiService の honeTemplateOf）と同じく、下忍の型紙を借りる仮の役は大きくし、武器を持たない体には武器を付けない
local function boneTemplateOf(characterId: string, body: Model): Model
	local model = body:Clone()
	model.Name = characterId
	model:SetAttribute("CharacterId", characterId)
	model:SetAttribute(KARADA_ATTRIBUTE, body.Name)
	if not JoninKarada.bukiNashiKa(body.Name) then
		Appearance.attachBuki(model, characterId)
	end
	local scale = JoninKarada.scaleOf(characterId, body.Name)
	if scale ~= 1 then
		KaradaService.scaleBody(model, scale)
	end
	Appearance.attachNameTag(model, characterId)
	return model
end

-- キャラクター characterId の役者に着せる、組み終えた骨の体と、候補の中の順番（#457。JoninKarada.yakushaKaradaOf）。無ければ nil
local function yakushaBodyOf(characterId: string): (Model?, number?)
	for index, karada in JoninKarada.yakushaKaradaOf(characterId) do
		local body = KaradaService.readyBodyOf(karada, true)
		if body then
			return body, index
		end
	end
	return nil, nil
end

-- 役者の雛形を作る。骨の体を組み終えていればその写し、ほかは仮の見た目（R15）
local function createTemplate(characterId: string): Model
	local body = yakushaBodyOf(characterId)
	if body then
		return boneTemplateOf(characterId, body)
	end
	return Appearance.createModel(characterId)
end

-- 下忍の体の役者（台本の hei。#699）の雛形を返す。無ければ、組み終えた型紙 karada の体に下忍の武器を付けて作る。体が無ければ nil
local function heiTemplate(karada: string): Model?
	local existing = folder:FindFirstChild(karada)
	if existing and existing:IsA("Model") then
		return existing
	end
	local body = KaradaService.readyBodyOf(karada, true)
	if not body then
		return nil
	end
	local model = body:Clone()
	model.Name = karada
	model:SetAttribute("CharacterId", karada)
	model:SetAttribute(KARADA_ATTRIBUTE, karada)
	Appearance.attachGeninBuki(model)
	model.Parent = folder
	return model
end

-- 役者の雛形を返す。無ければ作る
local function ensureTemplate(characterId: string): Model?
	local existing = folder:FindFirstChild(characterId)
	if existing and existing:IsA("Model") then
		return existing
	end
	if not Characters.get(characterId) then
		warn(`EventSceneService: 役者 {characterId} はキャラクターの定義表に無い`)
		return nil
	end
	local ok, model = pcall(createTemplate, characterId)
	if not ok then
		warn(`EventSceneService: 役者 {characterId} の雛形を作れなかった: {model}`)
		return nil
	end
	if folder:FindFirstChild(characterId) then
		-- 作っている間に別のスレッドが作った
		model:Destroy()
		return folder:FindFirstChild(characterId) :: Model
	end
	model.Parent = folder
	return model
end

-- 型紙 karada の骨の体を組み終えたので、その体を着せる役者の雛形を骨の体の雛形に替える（先に置いた仮の見た目の雛形と、
-- 後の順番の型紙の体の雛形は外す。仮の見た目を作っている途中なら、作り終えた方が骨の体の雛形を見つけて自分のモデルを捨てる）。
-- 役者は自分の型紙のほか、ステージの本番の体や借りる下忍の型紙も着る（#457。JoninKarada.yakushaKaradaOf）。
-- 替える前に写した役者は、そのシーンの終わりまで前の見た目のまま
local function useBoneBody(karada: string)
	for characterId in Characters.definitions do
		local kohos = JoninKarada.yakushaKaradaOf(characterId)
		if not table.find(kohos, karada) then
			continue
		end
		local body, index = yakushaBodyOf(characterId)
		if not body or body.Name ~= karada then
			continue
		end
		local existing = folder:FindFirstChild(characterId)
		if existing and existing:IsA("Model") and Appearance.isBoneBody(existing) then
			local ima = existing:GetAttribute(KARADA_ATTRIBUTE)
			local imaIndex = if type(ima) == "string" then table.find(kohos, ima) else nil
			if imaIndex and index and imaIndex <= index then
				continue
			end
		end
		local ok, model = pcall(boneTemplateOf, characterId, body)
		if not ok then
			warn(
				`EventSceneService: 役者 {characterId} の骨の体の雛形を作れなかったので、仮の見た目のまま: {model}`
			)
			continue
		end
		if existing then
			existing:Destroy()
		end
		model.Parent = folder
	end
end

-- 目印のフォルダの下のパーツの CFrame を名前で引く
local function readMarkers(container: Instance?): { [string]: CFrame }
	local result: { [string]: CFrame } = {}
	for _, child in if container then container:GetChildren() else {} do
		if child:IsA("BasePart") then
			result[child.Name] = child.CFrame
		end
	end
	return result
end

-- 目印の無いショットと役者を、シーンの shotBasho・yakushaBasho の拠点のそばに置く（#184）。カメラは拠点の内側（味方の出撃地点の側）から
-- 拠点の中心を見て、役者は拠点の中心の横に並べてカメラの方を向かせる。camera と yakusha を書き換える（目印のあるものは触らない）
local function bashoHaichi(
	stage: Stages.Stage,
	scene: EventScenes.EventScene,
	camera: { [string]: CFrame },
	yakusha: { [string]: CFrame },
	base: CFrame,
	names: { string }
)
	local loaded = HaichiService.load(stage.id)
	if not loaded then
		return
	end
	local kyotenOf: { [string]: { cframe: CFrame, size: Vector3 } } = {}
	for _, kyoten in loaded.kyoten do
		kyotenOf[kyoten.id] = { cframe = kyoten.cframe, size = kyoten.size }
	end
	-- 拠点 id の中心、地面の高さ、カメラの置き場所の向き（水平）
	local function hanteiOf(id: string): (Vector3?, number, Vector3)
		local kyoten = kyotenOf[id]
		if not kyoten then
			return nil, 0, Vector3.new(0, 0, 1)
		end
		local center = kyoten.cframe.Position
		local y = Ground.heightAt(center.X, center.Z, center.Y + 60) or center.Y
		local toward = Vector3.new(base.Position.X - center.X, 0, base.Position.Z - center.Z)
		return center, y, if toward.Magnitude > 1 then toward.Unit else Vector3.new(0, 0, 1)
	end
	-- 寄せたショット（シーンの欄 yori。#415 の side④）は、役者が画の高さの割合に写る距離まで拠点の中心へ寄せ、目の高さから
	-- 体の中ほどを見る
	local yori = EventScenes.yoriOf(scene)
	for shot, id in scene.shotBasho or {} do
		if not camera[shot] then
			local center, y, toward = hanteiOf(id)
			local kyoten = kyotenOf[id]
			if center and yori then
				local eyeX, eyeZ = center.X + toward.X * yori.kyori, center.Z + toward.Z * yori.kyori
				local jimen = Ground.heightAt(eyeX, eyeZ, y + 60) or y
				local eyeY = math.max(y + yori.takasa, jimen + yori.jimen)
				camera[shot] =
					CFrame.lookAt(Vector3.new(eyeX, eyeY, eyeZ), Vector3.new(center.X, y + yori.miru, center.Z))
			elseif center and kyoten then
				local kyori = math.clamp(
					math.min(kyoten.size.X, kyoten.size.Z) * BASHO_CAMERA_RATE,
					BASHO_CAMERA_MIN,
					BASHO_CAMERA_MAX
				)
				local eyeX, eyeZ = center.X + toward.X * kyori, center.Z + toward.Z * kyori
				local eyeY = (Ground.heightAt(eyeX, eyeZ, y + 60) or y) + BASHO_CAMERA_UP
				camera[shot] =
					CFrame.lookAt(Vector3.new(eyeX, eyeY, eyeZ), Vector3.new(center.X, y + BASHO_LOOK_UP, center.Z))
			end
		end
	end
	-- 同じ拠点に出す役者を横に並べる
	local narabi: { [string]: { string } } = {}
	for _, name in names do
		local id = scene.yakushaBasho and scene.yakushaBasho[name]
		if id and not yakusha[name] then
			narabi[id] = narabi[id] or {}
			table.insert(narabi[id], name)
		end
	end
	for id, list in narabi do
		local center, y, toward = hanteiOf(id)
		if center then
			local right = Vector3.new(toward.Z, 0, -toward.X)
			for index, name in list do
				local offset = (index - (#list + 1) / 2) * BASHO_SPACING
				local position = Vector3.new(center.X + right.X * offset, y, center.Z + right.Z * offset)
				yakusha[name] = CFrame.lookAt(position, position + toward)
			end
		end
	end
end

-- シーンの目印のフォルダ。試験用ステージで無ければ作る
local function sceneFolderOf(stage: Stages.Stage, sceneId: string): Instance?
	local function find(): Instance?
		local mejirushi = KukakuService.mejirushiOf(stage.kukaku)
		local eventScene = mejirushi and mejirushi:FindFirstChild(Mejirushi.EVENT_SCENE)
		return eventScene and eventScene:FindFirstChild(sceneId)
	end
	local found = find()
	if found then
		return found
	end
	local haichi = Haichi.get(stage.id)
	local shiken = haichi and haichi.shikenMejirushi
	if shiken and shiken.eventScene and shiken.eventScene[sceneId] then
		HaichiService.placeShikenMejirushi(stage.id)
		return find()
	end
	return nil
end

-- 流す手順を決める条件（差し込みとアウンの生死の分岐。#184）。members は出撃して残っているメンバー
local function jokenOf(members: { Player }): EventScenes.Joken
	local sortied: { [string]: boolean } = {}
	for _, member in members do
		sortied[PlayerService.getCharacterId(member)] = true
	end
	return { sortied = sortied, taijo = TochakuService.taijoOf() }
end

-- PlayEventScene に添える中身を作る。members は出撃して残っているメンバー（出撃した順）
local function settingFor(stageId: string, sceneId: string, members: { Player }): Setting?
	local stage = Stages.get(stageId)
	local scene = EventScenes.get(sceneId)
	if not stage or not scene then
		return nil
	end
	local sceneFolder = sceneFolderOf(stage, sceneId)
	local camera = readMarkers(sceneFolder and sceneFolder:FindFirstChild(Mejirushi.CAMERA))
	local yakusha = readMarkers(sceneFolder and sceneFolder:FindFirstChild(Mejirushi.YAKUSHA))
	local chiten: { [number]: CFrame } = {}
	for _, point in KukakuService.shutsugekiChiten(stage.kukaku) do
		chiten[point.number] = point.cframe
	end
	local base = chiten[1] or CFrame.new()
	local where = `区画 {stage.kukaku} のイベントシーン {sceneId} に`
	local joken = jokenOf(members)

	local characters: { [string]: string } = {}
	local npcIndex = 0
	local names = EventScenes.yakushaOf(scene, joken)
	bashoHaichi(stage, scene, camera, yakusha, base, names)
	for _, name in names do
		local playerIndex = EventScenes.playerIndexOf(name)
		if playerIndex then
			local member = members[playerIndex]
			if member then
				characters[name] = PlayerService.getCharacterId(member)
			end
		else
			local hinagata = EventScenes.hinagataOf(scene, name)
			if hinagata == name or heiTemplate(hinagata) then
				characters[name] = hinagata
			else
				-- 渡すと、端末が来ない雛形を待つ
				warn(
					`EventSceneService: {where}出す下忍の体 {hinagata} を組めていないので、役者 {name} を出さない`
				)
			end
		end
		if not yakusha[name] and characters[name] then
			warn(`EventSceneService: {where}役者 {name} の目印が無いので、出撃地点の近くに出す`)
			if playerIndex and chiten[playerIndex] then
				yakusha[name] = chiten[playerIndex]
			else
				npcIndex += 1
				local offset = (npcIndex - 1) * FALLBACK_SPACING
				-- 1番の出撃地点の前に、出撃地点の方を向けて並べる
				yakusha[name] = base * CFrame.new(offset, 0, -FALLBACK_FRONT) * CFrame.Angles(0, math.pi, 0)
			end
		end
	end
	-- 姿を出さずに台詞だけ言うプレイヤーの役者も、演じるキャラクターを決める
	for _, step in scene.steps or {} do
		local speaker = step.speaker
		local playerIndex = if speaker then EventScenes.playerIndexOf(speaker) else nil
		local member = if playerIndex then members[playerIndex] else nil
		if speaker and member and not characters[speaker] then
			characters[speaker] = PlayerService.getCharacterId(member)
		end
	end
	for _, shot in EventScenes.shotsOf(scene) do
		if not camera[shot] then
			warn(
				`EventSceneService: {where}カメラ {shot} の目印が無いので、出撃地点の後ろから映す`
			)
			local eye = base * Vector3.new(0, FALLBACK_CAMERA_UP, FALLBACK_CAMERA_BACK)
			local look = base * Vector3.new(0, FALLBACK_LOOK_UP, -FALLBACK_LOOK_FRONT)
			camera[shot] = CFrame.lookAt(eye, look)
		end
	end
	for _, characterId in characters do
		if not folder:FindFirstChild(characterId) then
			task.spawn(ensureTemplate, characterId)
		end
	end
	return {
		startedAt = workspace:GetServerTimeNow(),
		camera = camera,
		yakusha = yakusha,
		characters = characters,
		joken = joken,
		kukaku = stage.kukaku,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpYakusha",
		"",
		"イベントシーンの役者の雛形（ReplicatedStorage.Yakusha）ごとに、骨の体か（bone）・HipHeight・HumanoidRootPart の高さ"
			.. "（rootHeight）・Animate があるか・名札の文（nameTag）・武器の ID（buki）を JSON で返す（確認用）",
		function()
			local result = {}
			for _, template in folder:GetChildren() do
				if not template:IsA("Model") then
					continue
				end
				local humanoid = template:FindFirstChildOfClass("Humanoid")
				local root = template:FindFirstChild("HumanoidRootPart")
				local buki = template:FindFirstChild("Buki")
				result[template.Name] = {
					bone = Appearance.isBoneBody(template),
					hipHeight = if humanoid then humanoid.HipHeight else nil,
					rootHeight = if root and root:IsA("BasePart") then root.Size.Y else nil,
					animate = template:FindFirstChild("Animate") ~= nil,
					nameTag = Appearance.nameTagTextOf(template),
					karada = template:GetAttribute(KARADA_ATTRIBUTE),
					buki = if buki then buki:GetAttribute("BukiId") else nil,
				}
			end
			return HttpService:JSONEncode(result)
		end
	)
end

function EventSceneService.start()
	local created = Instance.new("Folder")
	created.Name = EventSceneService.FOLDER
	created.Parent = ReplicatedStorage
	folder = created

	registerDebugCommands()
	StageService.setSceneSettingProvider(settingFor)
	StageService.setJokenProvider(jokenOf)
	-- 骨の体を組み終えたら、その役者の雛形を骨の体に替える
	KaradaService.assembled:Connect(useBoneBody)
	-- 雛形は作るのに時間がかかるので、起動時に全キャラクターの分を作っておく
	task.spawn(function()
		local ids = {}
		for id in Characters.definitions do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			ensureTemplate(id)
		end
	end)
end

return EventSceneService
