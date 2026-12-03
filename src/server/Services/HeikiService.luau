--!strict
-- 攻城兵器（#244 の PM判断 2026-12-03 17:10。伊賀3 の 3 段の投石機・衝車・火矢台）を出して進める。表と状態の移り・ダメージの
-- 計算は ReplicatedStorage.Shared.Heiki、秒・耐久・士気は Config.luau の Heiki 節。ステージ ID の分岐は無い（兵器の表のある
-- ステージだけ動く）。
--
-- - 出撃（StageService.started）で、出撃したステージの兵器の表から記録を作る。置く場所は、区画の範囲の目印の中心 + 表の位置
--   （門と同じ決め方。MonService）。ロビーへ戻ったら片付ける
-- - 戦闘のフェーズの間、Interval 秒ごとに進める（Heiki.susumu）。兵器の段の番か（DankaiService.imaOf）、手前の拠点が味方軍の
--   ものか（KyotenService）、壊しに来る部隊のダメージ（配置の heiki がこの兵器の部隊。HoshinService.heikiOf。兵数・兵器までの
--   距離・交戦しているか ButaiService.aiteOf）を渡す
-- - 出たら、置く場所に灰箱の箱（当たり・接触・空間クエリなし。地面の高さの計算に入らない）と頭上の帯（BillboardGui。名前・
--   耐久の帯・残り秒）を workspace.Heiki の下に置く。壊されたら箱を薄くして「再設置まで N 秒」、出し直したら元に戻す。
--   働いたら「作動」（帯は働いた時の耐久のまま）。段の番が過ぎたら、働いていない兵器は消す（働いた兵器は残す）
-- - 壊しに来る部隊は、兵器を守っている間だけ兵器の場所へ向かう（HoshinService.setHeikiProvider に場所を返す関数を渡す）
-- - 働いたら、表の働き（門を開ける MonService.akeru・士気を下げる ShikiService.sageru）を並べた順に起こし、味方軍の士気を
--   ShikiMamotta だけ上げ（ShikiService.ageru。「味方の士気が上昇！」の知らせ）、DankaiService.heikiHataraita で段の条件
--   （HeikiZenin）へ知らせる。門を先に開けてから段へ知らせる
-- - 壊されたら、敵軍の士気を ShikiKowasareta だけ上げる（「敵の士気が上昇！」の知らせ）
-- - 耐久が減って危ない時（Heiki の Kiki）は、フォルダの Attribute（Heiki.KIKI_ATTRIBUTE）に連番と兵器を書く。クライアント
--   （HikeiNoticeController）が「<名前>が危ない！ 救援を」の札を出す（守る人物の瀕死と同じ形。新しい Remote は作らない）
-- - 箱の Model の Attribute に、DisplayName・Jotai・Taikyu・MaxTaikyu・Nokori（残り秒の切り上げ）を書く
--
-- 窓口
-- - DumpHeiki で、兵器ごとの状態（id・jotai・taikyu・maxTaikyu・nokori・deta・kowasareta・hataraita・ban・kyotenMikata・
--   壊しに来る部隊の兵数と距離と交戦）と、出来事の記録を JSON で返す（文字は ASCII だけ）
-- - SetHeikiTaikyu <兵器 ID> <耐久> で、守っている兵器の耐久を決める（0 で、次に進めた時に壊される）
-- - DamageHeiki <兵器 ID> <量> で、守っている兵器に、次に進めた時のダメージを足す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Heiki = require(ReplicatedStorage.Shared.Heiki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local HoshinService = require(script.Parent.HoshinService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local MonService = require(script.Parent.MonService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

local HeikiService = {}

-- 兵器を持つ軍（守る側）と、壊しに来る軍
local MOCHINUSHI: Gun.Gun = "Mikatagun"

-- 灰箱の箱の大きさ（スタッド）と色、頭上の帯の高さ（箱の上から）と大きさ（ピクセル）
local HAKO_SIZE = Vector3.new(10, 8, 10)
local HAKO_COLOR = Color3.fromRGB(150, 130, 100)
local KOWARE_COLOR = Color3.fromRGB(70, 65, 60)
local OBI_TAKASA = 6
local OBI_SIZE = Vector2.new(170, 50)
local OBI_COLOR = Color3.fromRGB(110, 190, 120)

type Okimono = {
	teigi: Heiki.Teigi,
	state: Heiki.State,
	-- 置く場所（ワールド）
	x: number,
	z: number,
	model: Model?,
	-- 窓口で足した、次に進めた時のダメージ
	tashi: number,
}

-- この出撃の兵器（表の順）。兵器の表の無いステージとロビーでは空
local okimonoList: { Okimono } = {}
local stageId: string? = nil
-- 危機の合図の連番（サーバーを止めるまで増やす）
local kikiKaisu = 0
-- 出来事の記録（窓口用。出撃ごとに空にする）
local kiroku: { { at: number, dekigoto: string, id: string } } = {}
local battleAt: number? = nil

local function folderOf(): Folder
	local folder = workspace:FindFirstChild(Heiki.FOLDER)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = Heiki.FOLDER
	made.Parent = workspace
	return made
end

local function nokosu(dekigoto: string, id: string)
	local kara = battleAt
	table.insert(kiroku, {
		at = if kara then math.round((os.clock() - kara) * 10) / 10 else 0,
		dekigoto = dekigoto,
		id = id,
	})
end

local function find(id: unknown): Okimono?
	for _, okimono in okimonoList do
		if okimono.teigi.id == id then
			return okimono
		end
	end
	return nil
end

local function label(name: string, y: number, height: number, parent: Instance): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Position = UDim2.fromOffset(0, y)
	text.Size = UDim2.new(1, 0, 0, height)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = ""
	text.Parent = parent
	return text
end

-- 置く場所に、灰箱の箱と頭上の帯を作る。もうあれば作らない
local function tsukuru(okimono: Okimono): Model
	local old = okimono.model
	if old and old.Parent then
		return old
	end
	local y = Ground.heightAt(okimono.x, okimono.z) or 0
	local model = Instance.new("Model")
	model.Name = okimono.teigi.id
	model:SetAttribute("DisplayName", okimono.teigi.name)
	local hako = Instance.new("Part")
	hako.Name = "Hako"
	hako.Anchored = true
	-- 当たり・接触・空間クエリを切る（道の上に置くので、個体が箱の上に置かれたり引っ掛かったりしないように）
	hako.CanCollide = false
	hako.CanTouch = false
	hako.CanQuery = false
	hako.Material = Enum.Material.Wood
	hako.Color = HAKO_COLOR
	hako.Size = HAKO_SIZE
	hako.CFrame = CFrame.new(okimono.x, y + HAKO_SIZE.Y / 2, okimono.z)
	hako.Parent = model
	model.PrimaryPart = hako
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Obi"
	billboard.Size = UDim2.fromOffset(OBI_SIZE.X, OBI_SIZE.Y)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, HAKO_SIZE.Y / 2 + OBI_TAKASA, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 400
	label("Namae", 0, 20, billboard).Text = okimono.teigi.name
	local waku = Instance.new("Frame")
	waku.Name = "Waku"
	waku.Position = UDim2.fromOffset(0, 22)
	waku.Size = UDim2.new(1, 0, 0, 8)
	waku.BackgroundColor3 = Color3.new(0, 0, 0)
	waku.BackgroundTransparency = 0.35
	waku.BorderSizePixel = 0
	waku.Parent = billboard
	local nakami = Instance.new("Frame")
	nakami.Name = "Nakami"
	nakami.Size = UDim2.fromScale(1, 1)
	nakami.BackgroundColor3 = OBI_COLOR
	nakami.BorderSizePixel = 0
	nakami.Parent = waku
	label("Nokori", 32, 18, billboard)
	billboard.Adornee = hako
	billboard.Parent = model
	model.Parent = folderOf()
	okimono.model = model
	return model
end

local function kesu(okimono: Okimono)
	local model = okimono.model
	okimono.model = nil
	if model then
		model:Destroy()
	end
end

-- 今の状態を、箱と頭上の帯と Attribute に写す
local function utsusu(okimono: Okimono)
	local state = okimono.state
	local jotai = state.jotai
	if jotai == "Machi" or jotai == "Owari" then
		kesu(okimono)
		return
	end
	local model = tsukuru(okimono)
	model:SetAttribute("Jotai", jotai)
	model:SetAttribute("Taikyu", math.ceil(state.taikyu))
	model:SetAttribute("MaxTaikyu", Config.Heiki.MaxTaikyu)
	model:SetAttribute("Nokori", math.ceil(state.nokori))
	local hako = model:FindFirstChild("Hako")
	if hako and hako:IsA("BasePart") then
		local koware = jotai == "Kowasareta"
		hako.Color = if koware then KOWARE_COLOR else HAKO_COLOR
		hako.Transparency = if koware then 0.6 else 0
	end
	local billboard = model:FindFirstChild("Obi")
	local waku = if billboard then billboard:FindFirstChild("Waku") else nil
	local nakami = if waku then waku:FindFirstChild("Nakami") else nil
	if nakami and nakami:IsA("Frame") then
		nakami.Size = UDim2.fromScale(Heiki.wariaiOf(state), 1)
	end
	local nokori = if billboard then billboard:FindFirstChild("Nokori") else nil
	if nokori and nokori:IsA("TextLabel") then
		nokori.Text = Heiki.nokoriTextOf(state)
	end
end

-- 兵器 okimono を壊しに来る部隊（配置の heiki がこの兵器の、相手の軍の部隊）
local function kogekiteOf(okimono: Okimono): { Heiki.Kogekite }
	local result: { Heiki.Kogekite } = {}
	for _, butai in ButaiService.list() do
		if butai.gun ~= MOCHINUSHI and HoshinService.heikiOf(butai.id) == okimono.teigi.id then
			local dx, dz = butai.position.x - okimono.x, butai.position.z - okimono.z
			table.insert(result, {
				heisu = butai.heisu,
				kyori = math.sqrt(dx * dx + dz * dz),
				kosen = ButaiService.aiteOf(butai.id) ~= nil,
			})
		end
	end
	return result
end

local function kyotenMikata(okimono: Okimono): boolean
	local kyoten = KyotenService.get(okimono.teigi.kyoten)
	return kyoten ~= nil and kyoten.gun == MOCHINUSHI
end

-- 働いた兵器の働きを、表の順に起こす
local function hataraku(okimono: Okimono, stage: string)
	local teigi = okimono.teigi
	for _, hataraki in teigi.hataraki do
		if hataraki.shurui == "MonAkeru" then
			local mon = hataraki.mon :: string
			nokosu(if MonService.akeru(mon) then "MonAkeru" else "MonAkeruShippai", mon)
		elseif hataraki.shurui == "ShikiSageru" then
			local gun = hataraki.gun :: Gun.Gun
			local mae, ato = ShikiService.sageru(gun, Heiki.shikiSageOf(stage, teigi.id) or 0)
			nokosu("ShikiSageru", `{gun}:{tostring(mae)}>{tostring(ato)}`)
		end
	end
	local kekka = ShikiService.ageru(MOCHINUSHI, Config.Heiki.ShikiMamotta)
	nokosu("ShikiMamotta", `{MOCHINUSHI}:{if kekka then `{kekka.mae}>{kekka.ato}` else "-"}`)
	DankaiService.heikiHataraita(teigi.id)
end

local function okosu(okimono: Okimono, dekigoto: Heiki.Dekigoto, stage: string)
	local id = okimono.teigi.id
	nokosu(dekigoto, id)
	if dekigoto == "Hataraita" then
		print(`[Heiki] {stage} の兵器 {id} が働いた`)
		hataraku(okimono, stage)
	elseif dekigoto == "Kowasareta" then
		print(`[Heiki] {stage} の兵器 {id} が壊された（{okimono.state.kowasareta} 回目）`)
		local aite = Gun.opponentOf(MOCHINUSHI)
		local kekka = ShikiService.ageru(aite, Config.Heiki.ShikiKowasareta)
		nokosu("ShikiKowasareta", `{aite}:{if kekka then `{kekka.mae}>{kekka.ato}` else "-"}`)
	elseif dekigoto == "Kiki" then
		kikiKaisu += 1
		folderOf():SetAttribute(Heiki.KIKI_ATTRIBUTE, Heiki.kikiTextOf(kikiKaisu, id))
	end
end

-- dt 秒だけ進める。戦闘のフェーズの間だけ
local function susumeru(dt: number)
	local stage = stageId
	if not stage or #okimonoList == 0 or StageService.getPhase() ~= "Battle" then
		return
	end
	if not battleAt then
		battleAt = os.clock()
	end
	-- 段の番は、この回の初めに 1 度だけ読む（兵器が働いて段が進んでも、同じ回のほかの兵器は前の番のまま進める）
	local ima = DankaiService.imaOf()
	for _, okimono in okimonoList do
		local state = okimono.state
		local damage = okimono.tashi
		okimono.tashi = 0
		if state.jotai == "Mamoru" then
			damage += Heiki.damageOf(kogekiteOf(okimono), dt)
		end
		local dekigotoList = Heiki.susumu(state, dt, {
			ban = ima == okimono.teigi.dan,
			kyotenMikata = kyotenMikata(okimono),
			damage = damage,
		})
		-- 見た目を先に写してから、働きと士気を起こす（1 件が失敗しても、ほかの兵器を止めない）
		utsusu(okimono)
		for _, dekigoto in dekigotoList do
			local ok, problem = pcall(okosu, okimono, dekigoto, stage)
			if not ok then
				nokosu("Shippai", `{okimono.teigi.id}:{dekigoto}`)
				warn(`[Heiki] 兵器 {okimono.teigi.id} の {dekigoto} が失敗した: {problem}`)
			end
		end
	end
end

local function clear()
	for _, okimono in okimonoList do
		kesu(okimono)
	end
	table.clear(okimonoList)
	table.clear(kiroku)
	stageId = nil
	battleAt = nil
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local list = Heiki.listOf(info.stageId)
	if #list == 0 then
		return
	end
	local stage = Stages.get(info.stageId)
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if not bounds then
		warn(`HeikiService: ステージ {info.stageId} の区画の範囲が無いので、兵器を置けない`)
		return
	end
	stageId = info.stageId
	local chushin = bounds.Position
	for _, teigi in list do
		table.insert(okimonoList, {
			teigi = teigi,
			state = Heiki.new(teigi.id),
			x = chushin.X + teigi.x,
			z = chushin.Z + teigi.z,
			model = nil,
			tashi = 0,
		})
	end
end

-- 兵器 heikiId が出て守られている間、その場所（ワールド）。ほかは nil（壊しに来る部隊の判断へ渡す。HoshinService）
function HeikiService.ichiOf(heikiId: string): Butai.Point?
	local okimono = find(heikiId)
	if not okimono or not Heiki.nerauKa(okimono.state) then
		return nil
	end
	return { x = okimono.x, z = okimono.z }
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpHeiki",
		"",
		"攻城兵器（#244）ごとの状態（jotai は Machi・Mamoru・Hataraita・Kowasareta・Owari）・耐久・残り秒・出た回数・壊された回数・"
			.. "働いたか・段の番か・手前の拠点が味方軍か・壊しに来る部隊（兵数・距離・交戦）と、出来事の記録を JSON で返す",
		function()
			local ima = DankaiService.imaOf()
			local list = {}
			for _, okimono in okimonoList do
				local state = okimono.state
				local kogekite = {}
				for _, butai in ButaiService.list() do
					if butai.gun ~= MOCHINUSHI and HoshinService.heikiOf(butai.id) == okimono.teigi.id then
						local dx, dz = butai.position.x - okimono.x, butai.position.z - okimono.z
						table.insert(kogekite, {
							id = butai.id,
							heisu = butai.heisu,
							kyori = round(math.sqrt(dx * dx + dz * dz)),
							kosen = ButaiService.aiteOf(butai.id) ~= nil,
						})
					end
				end
				table.insert(list, {
					id = okimono.teigi.id,
					jotai = state.jotai,
					taikyu = round(state.taikyu),
					maxTaikyu = Config.Heiki.MaxTaikyu,
					nokori = round(state.nokori),
					deta = state.deta,
					kowasareta = state.kowasareta,
					hataraita = state.jotai == "Hataraita",
					kiki = state.kiki,
					dan = okimono.teigi.dan,
					ban = ima == okimono.teigi.dan,
					kyoten = okimono.teigi.kyoten,
					kyotenMikata = kyotenMikata(okimono),
					x = round(okimono.x),
					z = round(okimono.z),
					model = okimono.model ~= nil,
					kogekite = kogekite,
				})
			end
			return HttpService:JSONEncode({
				stage = stageId or StageService.getStage(),
				ima = ima,
				heiki = list,
				kiroku = kiroku,
			})
		end
	)
	DebugCommand.register(
		"SetHeikiTaikyu",
		"<兵器 ID> <耐久>",
		"守っている攻城兵器（#244）の耐久を決める（0 から上限まで。0 にすると、次に進めた時に壊される）。"
			.. "決めたら Set:<耐久>、守っていなければ NotMamoru、兵器が無ければ NoHeiki を返す",
		function(id: unknown, value: unknown)
			local okimono = find(id)
			if not okimono then
				return "NoHeiki"
			end
			if not Heiki.setTaikyu(okimono.state, DebugCommand.toNumber(value, "耐久")) then
				return "NotMamoru"
			end
			utsusu(okimono)
			return `Set:{okimono.state.taikyu}`
		end
	)
	DebugCommand.register(
		"DamageHeiki",
		"<兵器 ID> <量>",
		"守っている攻城兵器（#244）に、次に進めた時のダメージを足す。足したら Damage:<量>、守っていなければ NotMamoru、"
			.. "兵器が無ければ NoHeiki を返す",
		function(id: unknown, value: unknown)
			local okimono = find(id)
			if not okimono then
				return "NoHeiki"
			end
			if okimono.state.jotai ~= "Mamoru" then
				return "NotMamoru"
			end
			local ryo = DebugCommand.toNumber(value, "量")
			okimono.tashi += ryo
			return `Damage:{ryo}`
		end
	)
end

function HeikiService.start()
	registerDebugCommands()
	HoshinService.setHeikiProvider(HeikiService.ichiOf)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(Config.Heiki.Interval)
			local now = os.clock()
			local dt = now - mae
			mae = now
			-- 1 回の失敗で、兵器を進める繰り返しを止めない
			local ok, problem = pcall(susumeru, dt)
			if not ok then
				warn(`[Heiki] 兵器を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return HeikiService
