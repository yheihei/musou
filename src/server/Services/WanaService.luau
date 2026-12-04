--!strict
-- 敵の罠（#270）。表と判定は ReplicatedStorage.Shared.Wana、値は Config.luau の Wana 節にある。
--
-- - 出撃したステージに罠の表があれば、罠ごとに置物（灰箱と札）を地域の外に置く。地域は配置の大火計地域（HaichiService）
-- - Config の Wana 節の間隔（Interval が無いので 0.5 秒）ごとに、置物の近くの味方軍の部隊の兵数と操作キャラの人数、地域の中に
--   いる味方軍の部隊と操作キャラ（ID の集まり。外から入った時だけかかる。#275）を数えて Wana.susumeru に渡す
-- - かかった: 敵軍の側で秘計を地域の中心で使う（HikeiService.useAt。大火計は 2 秒の予兆と知らせ。#269）。味方の士気 −ShikiKakaru
-- - 外した: 味方の士気 +ShikiHazusu
-- - 掛け手（おえん）が生きている間は ModoruByo 秒で置物が戻る（倒れたら戻らない）
-- - 出る段（表の dan。#278）のある罠は、その段に入るまで置物を置かず、地域も隠す（HaichiService.setDaikakeiKakushi。地面の枠を
--   出さず、大火計の的にもならない）。段に入った見回りで置物を置き、地域を戻す
-- - 罠にかかった味方の部隊は、置物が立っている間、壊しに行く（#289。HoshinService.setWanaProvider に場所を渡す。Wana.luau）
-- - 窓口: DumpWana（罠ごとの状態と記録、壊しに行く部隊 kowashini）、KowasuWana <罠 id>（置物を外す）、HairuWana <罠 id>（かかったことにする）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Wana = require(ReplicatedStorage.Shared.Wana)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local HaichiService = require(script.Parent.HaichiService)
local HikeiService = require(script.Parent.HikeiService)
local JoninService = require(script.Parent.JoninService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local ShikiService = require(script.Parent.ShikiService)
local HoshinService = require(script.Parent.HoshinService)
local StageService = require(script.Parent.StageService)

local WanaService = {}

local INTERVAL = 0.5
local MIKATA = "Mikatagun"
local TEKI = "Tekigun"
local FOLDER = "Wana"
local HAKO_SIZE = Vector3.new(6, 4, 6)
local HAKO_COLOR = Color3.fromRGB(120, 60, 40)
local HAZURE_COLOR = Color3.fromRGB(70, 65, 60)
local KIROKU_MAX = 60

type Okimono = {
	teigi: Wana.Teigi,
	jotai: Wana.Jotai,
	chiiki: HaichiService.LoadedDaikakei,
	ichi: Vector3,
	hako: Part,
	fuda: TextLabel,
}

local stageId: string? = nil
local kakete: string? = nil
local list: { Okimono } = {}
-- まだ置いていない罠（大火計地域の目印は出撃の後に読み込まれるので、見回りのたびに置き直しを試す）
local machi: { Wana.Teigi } = {}
-- ステージの段の ID の並び（出る段と比べる。#278）
local danJun: { string } = {}
-- 隠している地域の ID（まだ出ていない罠の地域。#278）
local kakushi: { [string]: boolean } = {}
local kiroku: { { at: number, dekigoto: string, id: string } } = {}
-- 罠にかかった味方の部隊 ID → その罠 ID（#289。置物が立っている間、壊しに行く。置物を外したら消す）
local kowashini: { [string]: string } = {}
local startAt = os.clock()

local function folderOf(): Folder
	local folder = workspace:FindFirstChild(FOLDER)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	made.Parent = workspace
	return made
end

local function nokosu(dekigoto: string, id: string)
	table.insert(kiroku, { at = math.round((os.clock() - startAt) * 10) / 10, dekigoto = dekigoto, id = id })
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
end

local function clear()
	stageId = nil
	kakete = nil
	table.clear(list)
	table.clear(machi)
	table.clear(danJun)
	for id in kakushi do
		HaichiService.setDaikakeiKakushi(id, false)
	end
	table.clear(kakushi)
	table.clear(kowashini)
	local folder = workspace:FindFirstChild(FOLDER)
	if folder then
		folder:ClearAllChildren()
	end
end

local function miseru(okimono: Okimono)
	local kakatte = okimono.jotai.kakatte
	okimono.hako.Color = if kakatte then HAKO_COLOR else HAZURE_COLOR
	okimono.hako.Size = if kakatte then HAKO_SIZE else Vector3.new(HAKO_SIZE.X, 1, HAKO_SIZE.Z)
	local y = okimono.ichi.Y
	okimono.hako.CFrame = CFrame.new(okimono.ichi.X, y + okimono.hako.Size.Y / 2, okimono.ichi.Z)
	okimono.fuda.Text = if kakatte then `{okimono.teigi.name} {math.ceil(okimono.jotai.taikyu)}` else okimono.teigi.name
	okimono.fuda.TextTransparency = if kakatte then 0 else 0.5
end

local function oku(teigi: Wana.Teigi): Okimono?
	local chiiki = HaichiService.daikakeiChiikiOf(teigi.chiiki)
	if not chiiki then
		return nil
	end
	local center = chiiki.cframe.Position
	local x, z = center.X + teigi.okimono.x, center.Z + teigi.okimono.z
	local ichi = Vector3.new(x, Ground.heightAt(x, z) or center.Y, z)
	local model = Instance.new("Model")
	model.Name = teigi.id
	local hako = Instance.new("Part")
	hako.Name = "Hako"
	hako.Anchored = true
	hako.CanCollide = false
	hako.CanTouch = false
	hako.CanQuery = false
	hako.Material = Enum.Material.Wood
	hako.Parent = model
	model.PrimaryPart = hako
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Fuda"
	billboard.Size = UDim2.fromOffset(120, 24)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	billboard.MaxDistance = 200
	billboard.Adornee = hako
	local fuda = Instance.new("TextLabel")
	fuda.Name = "Namae"
	fuda.Size = UDim2.fromScale(1, 1)
	fuda.BackgroundTransparency = 1
	fuda.Font = Enum.Font.GothamBold
	fuda.TextScaled = true
	fuda.TextColor3 = Color3.fromRGB(255, 170, 120)
	fuda.TextStrokeTransparency = 0.3
	fuda.Parent = billboard
	billboard.Parent = model
	model.Parent = folderOf()
	local okimono: Okimono = {
		teigi = teigi,
		jotai = Wana.shoki(),
		chiiki = chiiki,
		ichi = ichi,
		hako = hako,
		fuda = fuda,
	}
	miseru(okimono)
	return okimono
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local teigi = Wana.get(info.stageId)
	if not teigi then
		return
	end
	stageId = info.stageId
	kakete = teigi.kakete
	startAt = os.clock()
	table.clear(kiroku)
	local dankai = Dankai.get(info.stageId)
	for _, dan in if dankai then dankai.dan else {} do
		table.insert(danJun, dan.id)
	end
	-- 出撃の時の今の段は最初の段（DankaiService の受け手が後に走っても、最初の段として見る）
	local ima = DankaiService.imaOf() or danJun[1]
	for _, item in teigi.list do
		table.insert(machi, item)
		-- 出る段の前の罠の地域は、出撃の時から隠す（開幕に地面の枠を見せない。#278）
		if not Wana.deteiruOf(item, danJun, ima) then
			kakushi[item.chiiki] = true
			HaichiService.setDaikakeiKakushi(item.chiiki, true)
		end
	end
end

-- まだ置いていない罠を、出る段に入っていて（#278）地域が読み込まれていれば置く
local function okiNaosu()
	local ima = DankaiService.imaOf()
	for index = #machi, 1, -1 do
		local teigi = machi[index]
		if not Wana.deteiruOf(teigi, danJun, ima) then
			continue
		end
		local okimono = oku(teigi)
		if okimono then
			if kakushi[teigi.chiiki] then
				kakushi[teigi.chiiki] = nil
				HaichiService.setDaikakeiKakushi(teigi.chiiki, false)
			end
			table.insert(list, okimono)
			table.remove(machi, index)
			nokosu("Oita", okimono.teigi.id)
		end
	end
end

local function kaketeIkiteru(): boolean
	local id = kakete
	if not id then
		return false
	end
	local jonin = JoninService.get(id)
	return jonin ~= nil and not Jonin.isDefeated(jonin)
end

local function chiikiNaka(chiiki: HaichiService.LoadedDaikakei, x: number, z: number): boolean
	local offset = chiiki.cframe:PointToObjectSpace(Vector3.new(x, chiiki.cframe.Position.Y, z))
	return math.abs(offset.X) <= chiiki.size.X / 2 and math.abs(offset.Z) <= chiiki.size.Z / 2
end

local function okosu(okimono: Okimono, dekigoto: Wana.Dekigoto, haitta: { string }?)
	local id = okimono.teigi.id
	nokosu(dekigoto, id)
	if dekigoto == "Kakatta" then
		-- かかった味方の部隊は、置物が立っている間、壊しに行く（#289。操作キャラと窓口は除く）
		for _, haittaId in haitta or {} do
			local butai = ButaiService.get(haittaId)
			if butai and butai.gun == MIKATA then
				kowashini[haittaId] = id
				nokosu("KowashiniIku", `{id}:{haittaId}`)
			end
		end
		local center = okimono.chiiki.cframe.Position
		-- 地域を渡すので、どの秘計も地域の形で効く（予兆は地域の枠の点滅。#275）
		local ok, failure =
			HikeiService.useAt(`Wana:{id}`, okimono.teigi.name, TEKI, okimono.teigi.hikei, center, okimono.chiiki.id)
		if not ok then
			nokosu("HatsudoShippai", `{id}:{tostring(failure)}`)
		end
		local mae, ato =
			ShikiService.sageru(MIKATA, Config.Wana.ShikiKakaru, "WanaKakatta", { x = center.X, z = center.Z })
		nokosu("ShikiSageru", `{MIKATA}:{tostring(mae)}>{tostring(ato)}`)
		print(`[Wana] 罠 {id} にかかった`)
	elseif dekigoto == "Hazureta" then
		for butaiId, wanaId in kowashini do
			if wanaId == id then
				kowashini[butaiId] = nil
			end
		end
		local hazure = okimono.chiiki.cframe.Position
		local kekka =
			ShikiService.ageru(MIKATA, Config.Wana.ShikiHazusu, "WanaHazushita", { x = hazure.X, z = hazure.Z })
		nokosu("ShikiAgeru", `{MIKATA}:{if kekka then `{kekka.mae}>{kekka.ato}` else "-"}`)
		print(`[Wana] 罠 {id} を外した`)
	elseif dekigoto == "Modotta" then
		print(`[Wana] 罠 {id} が掛け直された`)
	end
	miseru(okimono)
end

local function susumeru(dt: number)
	if not stageId or StageService.getPhase() ~= "Battle" then
		return
	end
	if #machi > 0 then
		okiNaosu()
	end
	local ikiteru = kaketeIkiteru()
	local now = os.clock()
	local players: { { id: string, position: Vector3 } } = {}
	for _, player in StageService.getMembers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			table.insert(players, { id = `Player:{player.UserId}`, position = root.Position })
		end
	end
	local butaiList = ButaiService.list()
	local kyori = Config.Wana.KowasuKyori
	for _, okimono in list do
		local heisu, ninzu = 0, 0
		local naka: { [string]: boolean } = {}
		local ichi = okimono.ichi
		for _, butai in butaiList do
			if butai.gun ~= MIKATA or butai.heisu <= 0 then
				continue
			end
			local x, z = butai.position.x, butai.position.z
			if chiikiNaka(okimono.chiiki, x, z) then
				naka[butai.id] = true
			end
			if (Vector2.new(x, z) - Vector2.new(ichi.X, ichi.Z)).Magnitude <= kyori then
				heisu += butai.heisu
			end
		end
		for _, item in players do
			local position = item.position
			if chiikiNaka(okimono.chiiki, position.X, position.Z) then
				naka[item.id] = true
			end
			if (Vector2.new(position.X, position.Z) - Vector2.new(ichi.X, ichi.Z)).Magnitude <= kyori then
				ninzu += 1
			end
		end
		local mae = okimono.jotai.taikyu
		local dekigoto, haitta = Wana.susumeru(okimono.jotai, {
			now = now,
			dt = dt,
			heisu = heisu,
			ninzu = ninzu,
			naka = naka,
			kaketeIkiteru = ikiteru,
		})
		if dekigoto then
			okosu(okimono, dekigoto, haitta)
		elseif math.ceil(mae) ~= math.ceil(okimono.jotai.taikyu) then
			miseru(okimono)
		end
	end
end

local function find(id: unknown): Okimono
	for _, okimono in list do
		if okimono.teigi.id == id then
			return okimono
		end
	end
	error(`罠 {tostring(id)} は出撃したステージに無い`, 0)
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpWana",
		"",
		"出撃したステージの敵の罠（#270）: 罠ごとの掛かっているか kakatte・耐久 taikyu・戻るまでの秒 modoru・地域 chiiki・置物の位置、"
			.. "まだ出ていない罠 mada（出る段 dan の前。#278）と今の段 ima、"
			.. "掛け手 kakete と生きているか ikiteru、記録 kiroku（Kakatta・Hazureta・Modotta・士気）を JSON で返す",
		function()
			local HttpService = game:GetService("HttpService")
			local now = os.clock()
			local wana = {}
			for _, okimono in list do
				local modoruAt = okimono.jotai.modoruAt
				table.insert(wana, {
					id = okimono.teigi.id,
					kakatte = okimono.jotai.kakatte,
					taikyu = math.round(okimono.jotai.taikyu * 10) / 10,
					modoru = if modoruAt then math.round((modoruAt - now) * 10) / 10 else nil,
					chiiki = okimono.teigi.chiiki,
					x = math.round(okimono.ichi.X),
					z = math.round(okimono.ichi.Z),
				})
			end
			-- まだ出ていない罠（出る段の前。#278）
			local mada = {}
			for _, teigi in machi do
				table.insert(mada, { id = teigi.id, dan = teigi.dan, chiiki = teigi.chiiki })
			end
			-- かかって置物を壊しに行く部隊（#289。部隊 ID → 罠 ID と、今向かっているか iku）
			local kowashiniList = {}
			for butaiId, wanaId in kowashini do
				table.insert(
					kowashiniList,
					{ butai = butaiId, wana = wanaId, iku = WanaService.kowasuIchiOf(butaiId) ~= nil }
				)
			end
			return HttpService:JSONEncode({
				kakete = kakete,
				ikiteru = kaketeIkiteru(),
				kowashini = kowashiniList,
				ima = DankaiService.imaOf(),
				wana = wana,
				mada = mada,
				kiroku = kiroku,
			})
		end
	)
	DebugCommand.register(
		"KowasuWana",
		"<罠 id>",
		"罠の置物を外す（壊したことにする。確認用）",
		function(id)
			local okimono = find(id)
			if not okimono.jotai.kakatte then
				return `罠 {okimono.teigi.id} はもう外れている`
			end
			okimono.jotai.taikyu = 0.001
			local dekigoto = Wana.susumeru(okimono.jotai, {
				now = os.clock(),
				dt = 1,
				heisu = 0,
				ninzu = 1,
				naka = okimono.jotai.naka,
				kaketeIkiteru = kaketeIkiteru(),
			})
			if dekigoto then
				okosu(okimono, dekigoto)
			end
			return `罠 {okimono.teigi.id}: {tostring(dekigoto)}`
		end
	)
	DebugCommand.register("HairuWana", "<罠 id>", "罠にかかったことにする（確認用）", function(id)
		local okimono = find(id)
		local dekigoto = Wana.susumeru(okimono.jotai, {
			now = os.clock(),
			dt = 0,
			heisu = 0,
			ninzu = 0,
			naka = { Madoguchi = true },
			kaketeIkiteru = kaketeIkiteru(),
		})
		if dekigoto then
			okosu(okimono, dekigoto)
		end
		return `罠 {okimono.teigi.id}: {tostring(dekigoto)}`
	end)
end

-- 部隊 butaiId が壊しに行く罠の置物の場所（#289。HoshinService へ渡す）。かかった罠の置物が立っていて、部隊から置物への道筋が
-- 地域を横切らない間だけ返す（Wana.kowashiniIkuKa）。置物が倒れて戻らない（掛け手が倒れた）なら、覚えを消す
function WanaService.kowasuIchiOf(butaiId: string): { x: number, z: number }?
	local wanaId = kowashini[butaiId]
	if not wanaId then
		return nil
	end
	local okimono = nil
	for _, item in list do
		if item.teigi.id == wanaId then
			okimono = item
		end
	end
	if not okimono then
		kowashini[butaiId] = nil
		return nil
	end
	-- 部隊が今いなくても覚えは残す（再編で同じ ID の部隊が出直したら、また置物へ向かう）
	local butai = ButaiService.get(butaiId)
	if not butai or butai.heisu <= 0 then
		return nil
	end
	local jotai = okimono.jotai
	if not jotai.kakatte and not jotai.modoruAt then
		kowashini[butaiId] = nil
		return nil
	end
	-- 部隊の位置から置物までの道筋（道の障壁があれば範囲の中を通る）を、地域の向きで測る（地域の中心が原点）
	local cframe = okimono.chiiki.cframe
	local function chiikiKara(x: number, z: number): { x: number, z: number }
		local offset = cframe:PointToObjectSpace(Vector3.new(x, cframe.Position.Y, z))
		return { x = offset.X, z = offset.Z }
	end
	local michisuji = { chiikiKara(butai.position.x, butai.position.z) }
	local route =
		MichiShohekiService.route(butai.position.x, butai.position.z, { { x = okimono.ichi.X, z = okimono.ichi.Z } })
	for _, point in route do
		table.insert(michisuji, chiikiKara(point.x, point.z))
	end
	local size = okimono.chiiki.size
	if not Wana.kowashiniIkuKa(jotai.kakatte, michisuji, { x = 0, z = 0, sizeX = size.X, sizeZ = size.Z }) then
		return nil
	end
	return { x = okimono.ichi.X, z = okimono.ichi.Z }
end

function WanaService.start()
	registerDebugCommands()
	HoshinService.setWanaProvider(WanaService.kowasuIchiOf)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(INTERVAL)
			local now = os.clock()
			local dt = now - mae
			mae = now
			local ok, problem = pcall(susumeru, dt)
			if not ok then
				warn(`[Wana] 罠を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return WanaService
