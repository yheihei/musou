--!strict
-- 負荷の記録のクライアントの同時記録（#76 の PM判断 2026-10-21 11:50。前面で描画している間のフレーム時間と入力の遅れを、
-- サーバーの記録と同じ区間で数える）。サーバーの KotaiFukaService は StartKotaiFuka で記録を始めると出撃メンバーの Player の
-- Attribute の KotaiFukaBango（記録の番号）と KotaiFukaKiroku（ラベル）を書き、止めると KotaiFukaKiroku を消す。
-- この間だけ数え、止まったらまとめを LocalPlayer の Attribute の KotaiFukaClient に JSON で書く（サーバーには送らない。
-- テストプレイ中のコマンドバーのクライアント表示で読む）。数え方は ReplicatedStorage.Shared.KotaiFuka、値は Config.luau の
-- KotaiFuka 節にある。ゲームの動きは変えない。
--
-- - 描画: RenderStepped の間隔（フレーム時間。ミリ秒）の分布と回数、Heartbeat の回数、Interval ごとの ViewportSize。
--   描画の様子（KotaiFuka.byogaOf）は、1×1 の窓を最小化、RenderStepped 0 回を背面、Heartbeat より少ない描画を間引きとし、
--   ほかを前面（zenmen）にする
-- - 入力の反応: InputController が行動を送るたびに知らせを受け、待機（キャラクターの Attribute の Action が無い）の間に
--   前の送信から空けて送った行動から、サーバーが書く ActionStartedAt の変化（Action がある）が届くまでの秒を数える。
--   キー・ゲームパッド・タッチの操作ボタンから InputController を通った送信だけを数える（Remotes.Action を直に送った分は数えない）
-- - KotaiFukaClient には、始めたときに記録中（jotai Kiroku）を、止めたときにまとめ（jotai Teishi）を書く。止めた理由（owari）は
--   Server（サーバーが止めた）・Saikai（次の記録が始まった）・Jikan（MaxByo 秒を過ぎた）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local KotaiFuka = require(ReplicatedStorage.Shared.KotaiFuka)
local InputController = require(script.Parent.InputController)

local KotaiFukaController = {}

local BANGO_ATTRIBUTE = "KotaiFukaBango"
local KIROKU_ATTRIBUTE = "KotaiFukaKiroku"
local CLIENT_ATTRIBUTE = "KotaiFukaClient"

-- 1回の記録。時刻は os.clock
type Kiroku = {
	label: string,
	bango: number,
	startedAt: number,
	stoppedAt: number?,
	owari: string?,
	-- RenderStepped の間隔（ミリ秒）と回数、Heartbeat の回数
	frame: { number },
	render: number,
	heartbeat: number,
	-- ViewportSize を調べた回数と、1×1 以下だった回数、一番小さい・大きい大きさ
	viewport: number,
	saishoka: number,
	viewportMin: Vector2?,
	viewportMax: Vector2?,
	nextViewport: number,
	hannou: KotaiFuka.Hannou,
	connections: { RBXScriptConnection },
}

local kiroku: Kiroku? = nil

local function round(value: number, digits: number): number
	local scale = 10 ^ digits
	return math.round(value * scale) / scale
end

local function sizeOf(size: Vector2?): string?
	return if size then `{math.round(size.X)}x{math.round(size.Y)}` else nil
end

-- KotaiFukaClient に書くまとめ
local function describe(k: Kiroku): { [string]: any }
	local params = Config.KotaiFuka
	local now = k.stoppedAt or os.clock()
	local byo = now - k.startedAt
	local frame = KotaiFuka.marume(KotaiFuka.bunpu(k.frame), 2)
	local byoga = KotaiFuka.byogaOf(k.render, k.heartbeat, k.saishoka, params.KanbikiWariai)
	local hannou = KotaiFuka.hannouOf(k.hannou, now, params.HannouSaidai)
	local p95 = frame.p95
	return {
		label = k.label,
		bango = k.bango,
		jotai = if k.stoppedAt then "Teishi" else "Kiroku",
		owari = k.owari,
		byo = round(byo, 1),
		render = { kaisu = k.render, maiByo = if byo > 0 then round(k.render / byo, 1) else nil },
		heartbeat = { kaisu = k.heartbeat, maiByo = if byo > 0 then round(k.heartbeat / byo, 1) else nil },
		frame = frame,
		viewport = {
			kaisu = k.viewport,
			saishoka = k.saishoka,
			saisho = sizeOf(k.viewportMin),
			saidai = sizeOf(k.viewportMax),
		},
		byoga = byoga,
		zenmen = byoga == "Zenmen",
		kanbikiWariai = params.KanbikiWariai,
		keikai = { frameSen = params.KeikaiFrame, koeta = p95 ~= nil and p95 > params.KeikaiFrame },
		hannou = {
			soshin = hannou.soshin,
			taisho = hannou.taisho,
			kumi = hannou.kumi,
			nashi = hannou.nashi,
			machi = hannou.machi,
			ms = KotaiFuka.marume(hannou.ms, 1),
			kankaku = params.HannouKankaku,
			saidai = params.HannouSaidai,
		},
	}
end

local function publish(k: Kiroku)
	Players.LocalPlayer:SetAttribute(CLIENT_ATTRIBUTE, HttpService:JSONEncode(describe(k)))
end

-- 記録を止めてまとめを書く（2回目からは何もしない）
local function stop(k: Kiroku, reason: string)
	if k.stoppedAt then
		return
	end
	k.stoppedAt = os.clock()
	k.owari = reason
	for _, connection in k.connections do
		connection:Disconnect()
	end
	table.clear(k.connections)
	InputController.setSoshinListener(nil)
	publish(k)
end

-- キャラクターの行動の始まり（ActionStartedAt の変化で、Action がある）を入力の反応に知らせる
local function watchCharacter(k: Kiroku, character: Model)
	table.insert(
		k.connections,
		character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
			if k.stoppedAt == nil and character:GetAttribute("Action") ~= nil then
				KotaiFuka.hajimari(k.hannou, os.clock(), Config.KotaiFuka.HannouSaidai)
			end
		end)
	)
end

local function sampleViewport(k: Kiroku)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	k.viewport += 1
	if size.X <= 1 and size.Y <= 1 then
		k.saishoka += 1
	end
	local smallest, largest = k.viewportMin, k.viewportMax
	if not smallest or size.X * size.Y < smallest.X * smallest.Y then
		k.viewportMin = size
	end
	if not largest or size.X * size.Y > largest.X * largest.Y then
		k.viewportMax = size
	end
end

local function start(label: string, bango: number)
	local params = Config.KotaiFuka
	local k: Kiroku = {
		label = label,
		bango = bango,
		startedAt = os.clock(),
		stoppedAt = nil,
		owari = nil,
		frame = {},
		render = 0,
		heartbeat = 0,
		viewport = 0,
		saishoka = 0,
		viewportMin = nil,
		viewportMax = nil,
		nextViewport = 0,
		hannou = KotaiFuka.newHannou(),
		connections = {},
	}
	kiroku = k
	table.insert(
		k.connections,
		RunService.RenderStepped:Connect(function(dt: number)
			k.render += 1
			table.insert(k.frame, dt * 1000)
		end)
	)
	table.insert(
		k.connections,
		RunService.Heartbeat:Connect(function()
			k.heartbeat += 1
			local now = os.clock()
			if now >= k.nextViewport then
				k.nextViewport = now + params.Interval
				sampleViewport(k)
			end
			if now - k.startedAt >= params.MaxByo then
				stop(k, "Jikan")
			end
		end)
	)
	local player = Players.LocalPlayer
	local character = player.Character
	if character then
		watchCharacter(k, character)
	end
	table.insert(
		k.connections,
		player.CharacterAdded:Connect(function(added: Model)
			watchCharacter(k, added)
		end)
	)
	InputController.setSoshinListener(function()
		if k.stoppedAt then
			return
		end
		local current = player.Character
		local taiki = current ~= nil and current:GetAttribute("Action") == nil
		KotaiFuka.soshin(k.hannou, os.clock(), taiki, params.HannouKankaku, params.HannouSaidai)
	end)
	publish(k)
end

-- Player の Attribute を見て、記録を始める・止める・始め直す
local function sync()
	local player = Players.LocalPlayer
	local label = player:GetAttribute(KIROKU_ATTRIBUTE)
	local bango = player:GetAttribute(BANGO_ATTRIBUTE)
	local current = kiroku
	if type(label) == "string" and type(bango) == "number" then
		if current and current.bango == bango then
			-- 同じ記録（番号とラベルが別々に届いたときは、後から届いたラベルにする。止めた後は始め直さない）
			if current.stoppedAt == nil then
				current.label = label
			end
			return
		end
		if current then
			stop(current, "Saikai")
		end
		start(label, bango)
	elseif current then
		stop(current, "Server")
	end
end

function KotaiFukaController.start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(KIROKU_ATTRIBUTE):Connect(sync)
	player:GetAttributeChangedSignal(BANGO_ATTRIBUTE):Connect(sync)
	sync()
end

return KotaiFukaController
