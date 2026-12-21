--!strict
-- 出撃地点と再出撃の拠点に出現し直したら、カメラを体の後ろへ戻し、体の向き（出撃地点は敵の側）を見せる（#117）。
-- サーバーは出現し直した体を立たせた後に、体の Attribute の SpawnFacing へ立たせた向きを書く（PlayerService.spawnAt）。
-- ロビーへの出現し直し（SpawnFacing を書かない）とイベントシーンの再生中は、カメラを動かさない。
-- 開始のイベントシーンが終わったら、最後のショットの向きのまま戦闘を始めず、同じ向きを書き直す（#117 の PM判断 2026-11-01）。
-- 遠く（CameraView 節の SakiDistance より先）へ出現し直すときは、体が届くより先にカメラを行き先へ行かせる（#592）。カメラが
-- 遠くにいる間に届いた地形は、遠景の粗い形で描かれたまま残り、体が埋まって見える。行き先は、サーバーが体を動かす前に
-- プレイヤーの Attribute の SpawnSaki に書く（PlayerService）。体の後ろへ戻すまで置き続ける。SpawnSaki が消えるのは体が届くのと
-- 同時なので、そこで離すと、標準のカメラが新しい体に付くまでの数フレームだけロビーへ戻り、その間に地形が届く
--
-- - Roblox 標準のカメラは、出現し直した体に付いたときの向き（ロビーの出現地点の向き）のまま、体を移しても向きを変えない。
--   そのままだと、敵の側に背を向けて戦場に出ることがある（2026-10-17 の Studio。試験用ステージで西を向いていた）
-- - 標準のカメラは、カメラの CFrame を書いても次のフレームで自分の向きに戻す。Scriptable にしてから向きを書き、
--   Custom に戻すと、書いた向きから続ける（2026-10-17 の Studio で確かめた）
-- - 向きは CameraView.behindLookOf（体の向きを Config.luau の CameraView 節の SpawnPitch 度だけ見下ろす）。
--   カメラと体の離れ（ズーム）は今のまま

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraView = require(ReplicatedStorage.Shared.CameraView)
local Config = require(ReplicatedStorage.Shared.Config)
local EventSceneController = require(script.Parent.EventSceneController)
local Stages = require(ReplicatedStorage.Shared.Stages)

local SpawnCameraController = {}

-- サーバーが立たせた向きを書く、体の Attribute
local ATTRIBUTE = "SpawnFacing"
-- サーバーが出現し直しの間だけ行き先を書く、プレイヤーの Attribute
local SAKI_ATTRIBUTE = "SpawnSaki"
-- カメラを行き先に置き続ける、描画の前の処理の名前
local SAKI_BIND = "SpawnSakiCamera"
-- 行き先に置き続ける秒数の上限
local SAKI_KIGEN = 6
-- 出現し直した体に標準のカメラが付くまで待つ秒数の上限
local SUBJECT_WAIT = 3
-- カメラと体の離れが分からないときの離れ（スタッド。Roblox 標準のカメラの初めの離れ）
local DEFAULT_DISTANCE = 12.5
-- カメラを向ける、体の中心からの高さ（スタッド）
local FOCUS_HEIGHT = 1.5

local function sakiOwari()
	RunService:UnbindFromRenderStep(SAKI_BIND)
end

-- 体を待たずに、カメラを行き先 saki に置く。標準のカメラが新しい体に付くときに CameraType と CFrame を書き直すので、
-- 標準のカメラの後で毎フレーム置く
local function sakiE(saki: CFrame)
	local focus = saki.Position + Vector3.new(0, FOCUS_HEIGHT, 0)
	local direction = CameraView.behindLookOf(saki.LookVector, Config.CameraView.SpawnPitch)
	local hajime = os.clock()
	RunService:BindToRenderStep(SAKI_BIND, Enum.RenderPriority.Camera.Value + 1, function()
		-- 体が届かなかったとき（出現し直しがやめになったときなど）に、行き先へ置いたままにしない
		if os.clock() - hajime > SAKI_KIGEN then
			sakiOwari()
			return
		end
		local camera = workspace.CurrentCamera
		if camera and not EventSceneController.isPlaying() then
			camera.CFrame = CFrame.lookAt(focus - direction * DEFAULT_DISTANCE, focus)
			camera.Focus = CFrame.new(focus)
		end
	end)
end

-- カメラを体 character の後ろへ戻し、向き facing を見下ろさせる
local function face(character: Model, facing: Vector3)
	local camera = workspace.CurrentCamera
	-- 出撃では、立たせた向きを書いた体がまとめて届き、届いた時点では HumanoidRootPart がまだ無いことがある
	-- （2026-10-17 の Studio）。体の部品が届くまで待つ
	local humanoid = character:WaitForChild("Humanoid", SUBJECT_WAIT)
	local root = character:WaitForChild("HumanoidRootPart", SUBJECT_WAIT)
	if not camera or not humanoid or not humanoid:IsA("Humanoid") or not root or not root:IsA("BasePart") then
		sakiOwari()
		return
	end
	-- 標準のカメラが新しい体に付くまで待つ（付く前に向きを書くと、付いたときの向きに戻る）
	local waited = 0
	while camera.CameraSubject ~= humanoid and waited < SUBJECT_WAIT and character.Parent do
		waited += task.wait()
	end
	task.wait()
	if
		not character.Parent
		or camera.CameraSubject ~= humanoid
		or camera.CameraType ~= Enum.CameraType.Custom
		or EventSceneController.isPlaying()
	then
		sakiOwari()
		return
	end
	local direction = CameraView.behindLookOf(facing, Config.CameraView.SpawnPitch)
	-- 今のカメラと注視点の離れ（ズーム）を保つ。ズームの範囲の外（描画が止まっていて古いときなど）は初めの離れ
	local player = Players.LocalPlayer
	local distance = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	if not (distance >= player.CameraMinZoomDistance and distance <= player.CameraMaxZoomDistance) then
		distance = DEFAULT_DISTANCE
	end
	local focus = root.Position + Vector3.new(0, FOCUS_HEIGHT, 0)
	sakiOwari()
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(focus - direction * distance, focus)
	camera.Focus = CFrame.new(focus)
	task.wait()
	-- 待つ間にイベントシーンがカメラを使い始めていたら、そのままにする
	if camera.CameraType == Enum.CameraType.Scriptable and not EventSceneController.isPlaying() then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function watch(character: Model)
	local function onFacing()
		local facing = character:GetAttribute(ATTRIBUTE)
		if typeof(facing) == "Vector3" then
			task.spawn(face, character, facing)
		end
	end
	character:GetAttributeChangedSignal(ATTRIBUTE):Connect(onFacing)
	onFacing()
end

function SpawnCameraController.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
	player:GetAttributeChangedSignal(SAKI_ATTRIBUTE):Connect(function()
		local saki = player:GetAttribute(SAKI_ATTRIBUTE)
		local camera = workspace.CurrentCamera
		if
			typeof(saki) == "CFrame"
			and camera
			and (saki.Position - camera.CFrame.Position).Magnitude > Config.CameraView.SakiDistance
		then
			sakiOwari()
			sakiE(saki)
		end
	end)
	local sceneId: string? = nil
	EventSceneController.started:Connect(function(id: string)
		sceneId = id
	end)
	EventSceneController.stopped:Connect(function()
		local character = player.Character
		local facing = character and character:GetAttribute(ATTRIBUTE)
		if character and sceneId and Stages.isStartScene(sceneId) and typeof(facing) == "Vector3" then
			task.spawn(face, character, facing)
		end
	end)
end

return SpawnCameraController
