--!strict
-- 敵の罠（#270）。表と判定は ReplicatedStorage.Shared.Wana、値は Config.luau の Wana 節にある。
--
-- - 出撃したステージに罠の表があれば、罠ごとに置物（見えない錨の箱と札。部品の模型は、クライアントの描き手
--   OkimonoEgakuController が Model の Attribute の Mitame・Ichi・Jotai から描く。#304）を地域の外に置く。地域は配置の
--   大火計地域（HaichiService）
-- - Config の Wana 節の間隔（Interval が無いので 0.5 秒）ごとに、置物の近くの味方軍の部隊の兵数と操作キャラの人数、地域の中に
--   いる味方軍の部隊と操作キャラ（ID の集まり。外から入った時だけかかる。#275）を数えて Wana.susumeru に渡す
-- - かかった: 敵軍の側で秘計を地域の中心で使う（HikeiService.useAt。大火計は 2 秒の予兆と知らせ。#269）。味方の士気 −ShikiKakaru
-- - 外した: 味方の士気 +ShikiHazusu
-- - 掛け手（おえん）が生きている間は ModoruByo 秒で置物が戻る（倒れたら戻らない）
-- - 出る段（表の dan。#278）のある罠は、その段に入るまで置物を置かず、地域も隠す（HaichiService.setDaikakeiKakushi。地面の枠を
--   出さず、大火計の的にもならない）。段に入った見回りで置物を置き、地域を戻す
-- - 味方の軍は一度かかった罠を覚え、置物が立っている間、行き先への道筋がその地域に入る部隊が先に壊しに行く（#289。
--   HoshinService.setWanaProvider に場所を渡す。Wana.luau の kowashiniIkuKa）
-- - 発動の条件のある罠（行の欄 hatsudo。#407）: 条件の拠点の耐久が割合を上から下へ越えた時（KyotenService.addTaikyuListener。
--   その拠点が敵軍のものの間で、置物が立っている間）に印を付け、次の見回りで Wana.susumeru へ渡す（そこから先は同じ）
-- - 窓口: DumpWana（罠ごとの状態と記録、知っている罠 shitteru、壊しに向かっている部隊 kowashini）、KowasuWana <罠 id>（置物を外す）、HairuWana <罠 id>（かかったことにする）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kyoten = require(ReplicatedStorage.Shared.Kyoten)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Wana = require(ReplicatedStorage.Shared.Wana)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local HaichiService = require(script.Parent.HaichiService)
local HikeiService = require(script.Parent.HikeiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local ShikiService = require(script.Parent.ShikiService)
local HoshinService = require(script.Parent.HoshinService)
local StageService = require(script.Parent.StageService)

local WanaService = {}

local INTERVAL = 0.5
local MIKATA = "Mikatagun"
local TEKI = "Tekigun"
local FOLDER = Wana.FOLDER
local HAKO_SIZE = Vector3.new(6, 4, 6)
local KIROKU_MAX = 60

type Okimono = {
	teigi: Wana.Teigi,
	jotai: Wana.Jotai,
	chiiki: HaichiService.LoadedDaikakei,
	ichi: Vector3,
	model: Model,
	hako: Part,
	fuda: TextLabel,
	-- 発動の条件（行の欄 hatsudo。#407）がそろったか。条件の無い罠は nil
	hatsudo: boolean?,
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
-- 今、罠の置物を壊しに向かっている部隊 ID → 罠 ID（窓口の DumpWana に出す。判断のたびに書き直す）
local kowashini: { [string]: string } = {}
-- 味方の軍が知っている罠の ID（#289。一度かかった罠。置物が立っている間、道筋がその地域に入る部隊が壊しに行く）
local shitteru: { [string]: boolean } = {}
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
	table.clear(shitteru)
	table.clear(kowashini)
	local folder = workspace:FindFirstChild(FOLDER)
	if folder then
		folder:ClearAllChildren()
	end
end

local function miseru(okimono: Okimono)
	local kakatte = okimono.jotai.kakatte
	okimono.model:SetAttribute("Jotai", if kakatte then Wana.KAKATTE else Wana.HAZURE)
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
	-- 見た目の Attribute は、クライアントが Model を受け取った時に読めるよう、親に付ける前に書く（#304）
	model:SetAttribute("Mitame", teigi.mitame)
	model:SetAttribute("Ichi", ichi)
	model:SetAttribute("Jotai", Wana.KAKATTE)
	local hako = Instance.new("Part")
	hako.Name = "Hako"
	hako.Anchored = true
	hako.CanCollide = false
	hako.CanTouch = false
	hako.CanQuery = false
	-- 見えない錨（札の Adornee と PrimaryPart）
	hako.Transparency = 1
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
		model = model,
		hako = hako,
		fuda = fuda,
		hatsudo = if teigi.hatsudo then false else nil,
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
		-- 味方の軍がこの罠を覚える（#289。次からは、道筋がこの地域に入る部隊が先に置物を壊しに行く）
		shitteru[id] = true
		nokosu("KakattaDare", `{id}:{table.concat(haitta or {}, ",")}`)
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
		local hazure = okimono.chiiki.cframe.Position
		local kekka =
			ShikiService.ageru(MIKATA, Config.Wana.ShikiHazusu, "WanaHazushita", { x = hazure.X, z = hazure.Z })
		nokosu("ShikiAgeru", `{MIKATA}:{if kekka then `{kekka.mae}>{kekka.ato}` else "-"}`)
		print(`[Wana] 罠 {id} を外した`)
	elseif dekigoto == "Modotta" then
		-- 発動の条件のある罠（#407）は、掛け直されたら条件を数え直す
		if okimono.teigi.hatsudo then
			okimono.hatsudo = false
		end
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
			-- 増援の小隊は罠を起こさない・かからない（#301。Wana.kakaruKa）
			if chiikiNaka(okimono.chiiki, x, z) and Wana.kakaruKa(ButaiService.zoenOf(butai.id)) then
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
			hatsudo = okimono.hatsudo,
		})
		if dekigoto then
			okosu(okimono, dekigoto, haitta)
		elseif math.ceil(mae) ~= math.ceil(okimono.jotai.taikyu) then
			miseru(okimono)
		end
	end
end

-- 発動の条件のある罠（行の欄 hatsudo。#407）: 条件の拠点の耐久が、書き換えで割合を上から下へ越えるなら印を付ける（その拠点が
-- 敵軍のものの間で、置物が立っている間だけ。次の見回りがかかったことにする）
local function onTaikyuChanging(kyotenId: string, before: number, after: number)
	for _, okimono in list do
		local joken = okimono.teigi.hatsudo
		if not joken or joken.kyoten ~= kyotenId or okimono.hatsudo or not okimono.jotai.kakatte then
			continue
		end
		local kyoten = KyotenService.get(kyotenId)
		if kyoten and kyoten.gun == TEKI and Wana.hatsudoKoeta(joken, before, after, Kyoten.maxTaikyu(kyoten)) then
			okimono.hatsudo = true
			nokosu("Hatsudo", `{okimono.teigi.id}:{kyotenId}:{math.round(before)}>{math.round(after)}`)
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
		"出撃したステージの敵の罠（#270）: 罠ごとの掛かっているか kakatte・耐久 taikyu・戻るまでの秒 modoru・地域 chiiki・置物の位置・"
			.. "発動の条件がそろったか hatsudo（条件のある罠だけ。#407）、"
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
					hatsudo = okimono.hatsudo,
				})
			end
			-- まだ出ていない罠（出る段の前。#278）
			local mada = {}
			for _, teigi in machi do
				table.insert(mada, { id = teigi.id, dan = teigi.dan, chiiki = teigi.chiiki })
			end
			-- 味方の軍が知っている罠（#289）と、今その置物を壊しに向かっている部隊（部隊 ID → 罠 ID）
			local shitteruList = {}
			for wanaId in shitteru do
				table.insert(shitteruList, wanaId)
			end
			table.sort(shitteruList)
			return HttpService:JSONEncode({
				kakete = kakete,
				ikiteru = kaketeIkiteru(),
				shitteru = shitteruList,
				kowashini = kowashini,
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
	DebugCommand.register(
		"HairuWana",
		"<罠 id> [部隊 ID]",
		"罠にかかったことにする（確認用）。部隊 ID を渡すと、その部隊が地域へ外から入ったことにする（見回りと同じ判断を通す。"
			.. "増援の小隊は罠を起こさないので Kakaranai を返す。#301）",
		function(id, butaiId)
			local okimono = find(id)
			local naka: { [string]: boolean } = { Madoguchi = true }
			if butaiId ~= nil then
				local butai = if type(butaiId) == "string" then ButaiService.get(butaiId) else nil
				if not butai then
					return "NoButai"
				end
				if not Wana.kakaruKa(ButaiService.zoenOf(butai.id)) then
					return `罠 {okimono.teigi.id}: Kakaranai（増援の小隊 {butai.id}）`
				end
				naka = { [butai.id] = true }
			end
			local dekigoto = Wana.susumeru(okimono.jotai, {
				now = os.clock(),
				dt = 0,
				heisu = 0,
				ninzu = 0,
				naka = naka,
				kaketeIkiteru = kaketeIkiteru(),
			})
			if dekigoto then
				okosu(okimono, dekigoto)
			end
			return `罠 {okimono.teigi.id}: {tostring(dekigoto)}`
		end
	)
end

-- 味方の部隊 butai が、行き先 saki へ向かう前に壊しに行く罠の置物の場所（#289。HoshinService へ渡す）。味方の軍が知っている
-- 罠のうち、置物が立っていて、行き先への道筋がその地域に入り、置物への道筋が地域を横切らないもの（Wana.kowashiniIkuKa）。
-- 無ければ nil。道筋は道の障壁の範囲の中を通る道筋（MichiShohekiService.route。障壁が無ければまっすぐ）
function WanaService.kowasuIchiOf(butai: Butai.Butai, saki: Butai.Point): Butai.Point?
	kowashini[butai.id] = nil
	if butai.gun ~= MIKATA or butai.heisu <= 0 or next(shitteru) == nil then
		return nil
	end
	local x, z = butai.position.x, butai.position.z
	local sakiRoute: { Butai.Point }? = nil
	for _, okimono in list do
		local id = okimono.teigi.id
		if not shitteru[id] or not okimono.jotai.kakatte then
			continue
		end
		-- 地域の向きで測る（地域の中心が原点）
		local cframe = okimono.chiiki.cframe
		local function michisujiOf(route: { Butai.Point }): { { x: number, z: number } }
			local michisuji = {}
			for _, point in { { x = x, z = z }, table.unpack(route) } do
				local offset = cframe:PointToObjectSpace(Vector3.new(point.x, cframe.Position.Y, point.z))
				table.insert(michisuji, { x = offset.X, z = offset.Z })
			end
			return michisuji
		end
		local route = sakiRoute or MichiShohekiService.route(x, z, { { x = saki.x, z = saki.z } })
		sakiRoute = route
		local okimonoRoute = MichiShohekiService.route(x, z, { { x = okimono.ichi.X, z = okimono.ichi.Z } })
		local size = okimono.chiiki.size
		local chiiki = { x = 0, z = 0, sizeX = size.X, sizeZ = size.Z }
		if Wana.kowashiniIkuKa(true, true, michisujiOf(route), michisujiOf(okimonoRoute), chiiki) then
			kowashini[butai.id] = id
			return { x = okimono.ichi.X, z = okimono.ichi.Z }
		end
	end
	return nil
end

function WanaService.start()
	registerDebugCommands()
	HoshinService.setWanaProvider(WanaService.kowasuIchiOf)
	KyotenService.addTaikyuListener(onTaikyuChanging)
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
