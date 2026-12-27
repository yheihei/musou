--!strict
-- 見せ場（MisebaMa。#674）の間のカメラ。標準のカメラを止めて、渡された位置と向きを毎コマ書き、終わったら体の後ろへ戻す。
--
-- - 始めるのは、自分が戦闘のフェーズの出撃メンバーで生きていて、イベントシーンの再生中でなく、標準のカメラが動いている時だけ
-- - 終わる時: 秒が済んだ・倒れた・体が替わった（再出撃）・戦闘のフェーズでなくなった（決着）・イベントシーンが始まった・書く処理が
--   失敗した・呼ぶ側が owaru を呼んだ。どれも MisebaMa.owaru を通る。秒は MisebaMa の時計とここの毎コマの両方で見る
-- - 戻し方は SpawnCameraController と同じ（Scriptable のまま体の後ろの向きを書き、次のコマで Custom に戻すと、標準のカメラがその向き
--   から続ける）。離れは始める前のズーム。タッチの Follow などの動かし方はプレイヤーの設定なので、Custom に戻せば元のまま続く。
--   画角（Gakaku が書く）と CameraSubject には触らない
-- - 上下の黒帯を出し、いつも出したままの知らせの画面（KAKUSU）を隠す。HUD などは MisebaMa.changed で自分で隠れる
-- - 揺れは yurasu。KameraYureController は標準のカメラの間だけ動くので、同じ計算（KameraYure.zureOf）をここで足す。演出の軽減の
--   間は揺らさない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraView = require(ReplicatedStorage.Shared.CameraView)
local Config = require(ReplicatedStorage.Shared.Config)
local KameraYure = require(ReplicatedStorage.Shared.KameraYure)
local EventSceneController = require(script.Parent.Controllers.EventSceneController)
local GekihaHyoji = require(script.Parent.GekihaHyoji)
local MisebaMa = require(script.Parent.MisebaMa)
local PartyClient = require(script.Parent.PartyClient)
local Ui = require(script.Parent.Ui)

local MisebaCamera = {}

export type Miseba = {
	-- 見せる秒
	byo: number,
	-- 始めてからの秒から、カメラの位置と向きを返す
	cframe: (keika: number) -> CFrame,
	-- 戻した時にカメラが向く水平の向き
	muki: Vector3,
	-- 終わった時に、カメラを戻した後で呼ぶ
	owari: (() -> ())?,
}

local STEP = "MisebaCamera"
-- いつも出したまま（Enabled を替える物がいない）の、知らせ・台詞・カットインの画面。間だけ隠して、終わりに必ず出す
local KAKUSU = { "ShiraseObi", "HikeiNotice", "BattleSerifu", "Sumiobi", "UchitoriEnshutsu", "UtaretaMuki" }
-- 体の後ろへ戻す時の、カメラを向ける高さ（体の中心から）と、離れが分からない時の離れ（SpawnCameraController と同じ）
local FOCUS_HEIGHT = 1.5
local DEFAULT_DISTANCE = 12.5
-- 始めの秒が済んでから、毎コマの処理が自分で終える秒
local YOYU = 0.2

local kuroobi: ScreenGui? = nil
local yure: { hajime: number, tsuyosa: number }? = nil

local function kuroobiOf(): ScreenGui
	local found = kuroobi
	if found then
		return found
	end
	local created = Ui.screenGui("MisebaKuroobi", Ui.Layer.Letterbox)
	created.IgnoreGuiInset = true
	created.Enabled = false
	for index = 0, 1 do
		Ui.create("Frame", {
			Name = if index == 0 then "Ue" else "Shita",
			AnchorPoint = Vector2.new(0, index),
			Position = UDim2.fromScale(0, index),
			Size = UDim2.fromScale(1, Config.HashiOchi.Miseba.Kuroobi),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			Parent = created,
		})
	end
	kuroobi = created
	return created
end

local function gamenWoDasu(dasu: boolean)
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, name in KAKUSU do
		local screen = playerGui and playerGui:FindFirstChild(name)
		if screen and screen:IsA("ScreenGui") then
			screen.Enabled = dasu
		end
	end
end

-- 生きている自分の体
local function karadaOf(): (Humanoid?, BasePart?)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

local function sentoChu(): boolean
	local state, me = PartyClient.get(), PartyClient.me()
	return state ~= nil and state.phase == "Battle" and me ~= nil and not me.waiting
end

-- カメラを体の後ろへ置き、次のコマで標準のカメラへ渡す
local function modosu(muki: Vector3, kyori: number)
	local camera = workspace.CurrentCamera
	if not camera or EventSceneController.isPlaying() then
		return
	end
	task.spawn(function()
		task.wait()
		-- 待つ間にほかの物がカメラを使い始めていたら、そのままにする
		if
			camera.CameraType == Enum.CameraType.Scriptable
			and not EventSceneController.isPlaying()
			and not MisebaMa.isChu()
		then
			camera.CameraType = Enum.CameraType.Custom
		end
	end)
	local _, root = karadaOf()
	if root and camera.CameraType == Enum.CameraType.Scriptable then
		local direction = CameraView.behindLookOf(muki, Config.CameraView.SpawnPitch)
		local focus = root.Position + Vector3.new(0, FOCUS_HEIGHT, 0)
		camera.CFrame = CFrame.lookAt(focus - direction * kyori, focus)
		camera.Focus = CFrame.new(focus)
	end
end

-- 見せ場のカメラを揺らす。間でなければ何もしない
function MisebaCamera.yurasu(tsuyosa: number)
	if MisebaMa.isChu() and not GekihaHyoji.isKeigen() then
		yure = { hajime = os.clock(), tsuyosa = tsuyosa }
	end
end

-- 今、見せ場を始めてよいか。だめなら理由（半角の文字。確認用）
function MisebaCamera.dameOf(): string?
	local camera = workspace.CurrentCamera
	if MisebaMa.isChu() then
		return "MisebaChu"
	elseif not sentoChu() then
		return "NotBattle"
	elseif EventSceneController.isPlaying() then
		return "EventScene"
	elseif not karadaOf() then
		return "Taoreta"
	elseif
		not camera or (camera.CameraType ~= Enum.CameraType.Custom and camera.CameraType ~= Enum.CameraType.Track)
	then
		return "Camera"
	end
	return nil
end

-- 見せ場を始める。始められなければ false（呼ぶ側は、カメラを奪わずに絵と音だけを出す）
function MisebaCamera.hajimeru(miseba: Miseba): boolean
	local humanoid = karadaOf()
	local camera = workspace.CurrentCamera
	if MisebaCamera.dameOf() or not humanoid or not camera then
		return false
	end
	local player = Players.LocalPlayer
	local kyori = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	if not (kyori >= player.CameraMinZoomDistance and kyori <= player.CameraMaxZoomDistance) then
		kyori = DEFAULT_DISTANCE
	end
	local connections: { RBXScriptConnection } = {}
	local hajimatta = MisebaMa.hajimeru(miseba.byo, function()
		RunService:UnbindFromRenderStep(STEP)
		for _, connection in connections do
			connection:Disconnect()
		end
		yure = nil
		gamenWoDasu(true)
		kuroobiOf().Enabled = false
		modosu(miseba.muki, kyori)
		if miseba.owari then
			miseba.owari()
		end
	end)
	if not hajimatta then
		return false
	end
	table.insert(connections, humanoid.Died:Connect(MisebaMa.owaru))
	table.insert(connections, player.CharacterRemoving:Connect(MisebaMa.owaru))
	table.insert(connections, player.CharacterAdded:Connect(MisebaMa.owaru))
	table.insert(connections, EventSceneController.started:Connect(MisebaMa.owaru))
	table.insert(
		connections,
		PartyClient.changed:Connect(function()
			if not sentoChu() then
				MisebaMa.owaru()
			end
		end)
	)

	local hajime = os.clock()
	local function kaku()
		local keika = os.clock() - hajime
		if EventSceneController.isPlaying() or keika > miseba.byo + YOYU then
			MisebaMa.owaru()
			return
		end
		local ima = workspace.CurrentCamera
		if not ima then
			return
		end
		local frame = miseba.cframe(keika)
		local ugoki = yure
		if ugoki then
			local migi, ue =
				KameraYure.zureOf(ugoki.tsuyosa, os.clock() - ugoki.hajime, Config.HashiOchi.Miseba.Yure.Katachi)
			frame *= CFrame.new(migi, ue, 0)
		end
		-- 標準のカメラは、体に付き直した時に CameraType を書き直すことがある
		if ima.CameraType ~= Enum.CameraType.Scriptable then
			ima.CameraType = Enum.CameraType.Scriptable
		end
		ima.CFrame = frame
		ima.Focus = frame * CFrame.new(0, 0, -10)
	end
	local function step()
		local ok, err = pcall(kaku)
		if not ok then
			warn(`[MisebaCamera] カメラを動かせなかったので、見せ場をやめた: {err}`)
			MisebaMa.owaru()
		end
	end
	local ok, err = pcall(function()
		gamenWoDasu(false)
		kuroobiOf().Enabled = true
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, step)
	end)
	if not ok then
		warn(`[MisebaCamera] 見せ場を始められなかった: {err}`)
		MisebaMa.owaru()
		return false
	end
	step()
	return MisebaMa.isChu()
end

return MisebaCamera
