--!strict
-- ガードを始めたときに、キャラクターの向きは変えず、カメラの水平の向きだけをキャラクターの正面へ短く回してそろえる
-- （#56 の PM判断 2026-10-24 13:27）。押している間ずっと固定はせず、敵へ向けもしない（自動のロックオンではない）。
-- 計算は ReplicatedStorage.Shared.GuardCamera、秒数は Config.luau の GuardCamera 節にある。
--
-- - ガードの押下（InputController.guardChanged。キー・ゲームパッド・タッチの操作ボタンの共通の入口）を覚え、サーバーが
--   ガードを始めた（自分のキャラクターの Attribute の Action が Guard になった）ときに1回だけそろえる。攻撃中の先行入力なら
--   攻撃の後に実際にガードが始まったとき。ガードで受けた硬直・緊急回避・のけぞりの後にガードへ戻っても、押し直すまで回さない
-- - 回すのは自分のカメラだけ。ほかのプレイヤーのガードでは回さない
-- - 標準のカメラ（Custom）のまま、標準のカメラの更新（RenderPriority.Camera）の直前に Camera.CFrame の向きを書く。
--   標準のカメラ（PlayerModule の ClassicCamera）は毎フレーム今の Camera.CFrame.LookVector から続けて、注視点・ズームの
--   距離・壁の手前へ寄せる処理（Poppercam）を当て直すので、ズームと衝突の回避は標準のまま。上下の角度は今の向きの縦の成分を残す。
--   標準のカメラを止める Scriptable には替えない（SpawnCameraController の Scriptable → Custom は使わない。出撃の SpawnPitch も
--   使わない）
-- - 標準のカメラが Follow の動かし方（タッチの端末の既定。GuardCamera.isFollow）のときは、回している間だけ CameraType を Track に
--   して、同じ ClassicCamera を Classic の動かし方で動かし、回し終えたら Custom に戻す（#56 の PM判断 2026-10-31 本人のスマホ・
--   タブレットの試遊）。Follow の ClassicCamera は、毎フレーム前のフレームのカメラの位置から体への水平の向きへ戻すので、
--   書いた向きが毎フレーム元に戻り、回し始めの1フレームで打ち切っていた（スマホとタブレットでガードの向き合わせが効かなかった）。
--   CameraModule は Track を Classic の動かし方に読み替え、同じ ClassicCamera を使い続けるので、ズーム・上下の角度・壁の手前へ
--   寄せる処理と、Custom に戻した後の Follow の続きは標準のまま。Track に替えたのが自分で、まだ Track のときだけ Custom に戻す
--   （その間に出撃の向き合わせやイベントシーンが Scriptable にしたら触らない）。Classic の動かし方のときは今までどおり替えない
-- - 標準のカメラの更新の後の向きが書いた向きと違えば（マウスの右ドラッグ・右スティック・タッチのドラッグで回した）、
--   そこで打ち切って手動の視点操作に任せる
-- - 回している途中に緊急回避を入れたら（InputController.kinkyuKaihiSent）、そのフレームで打ち切り、カメラはその時点の
--   向きのまま残す。回避の向きと回避の後の移動は、その時点の操作の方向のまま曲がらない。サーバーが行動を緊急回避にした
--   知らせでも打ち切る（#56 の PM判断 2026-10-24 15:45）。押下はそろえ始めたときに忘れているので、回避の後にガードへ
--   戻っても回し直さない
-- - 戦闘の操作を受け付けている間（InputController.isActive。ロビー・リザルト・待機中は外れる）だけで、イベントシーンの再生中・
--   倒れている間・カメラが Custom でないか自分の体を見ていないとき（出撃の向き合わせ・イベントシーン）は始めない。
--   途中でそうなったら、その知らせか、遅くとも次のフレームの書く前にやめる（Follow の動かし方で Track に替えていれば、上のとおり
--   まだ Track のときだけ Custom に戻す）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GuardCamera = require(ReplicatedStorage.Shared.GuardCamera)
local Ui = require(script.Parent.Parent.Ui)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local EventSceneController = require(script.Parent.EventSceneController)
local InputController = require(script.Parent.InputController)

local GuardCameraController = {}

-- 標準のカメラの更新の直前に向きを書く処理と、直後に向きを確かめる処理の名前
local WRITE_STEP = "GuardCameraWrite"
local CHECK_STEP = "GuardCameraCheck"

-- 覚えているガードの押下
local arm: GuardCamera.Arm = GuardCamera.newArm()
-- 回している途中の向きと、回しているキャラクター
local turn: GuardCamera.Turn? = nil
local turnCharacter: Model? = nil
-- このフレームで書く前の向きと書いた向き、書いた向きが正面ちょうど（回し終わり）か
local before: Vector3? = nil
local written: Vector3? = nil
local writtenFinal = false
local bound = false
-- 回している間、CameraType を Track に替えているか。替えた直後のフレームか（CameraModule が動かし方を替える前の
-- 1フレームは、書いた向きを使わなくても打ち切らない）
local track = false
local trackFresh = false
-- 標準のカメラが書いた向きを使わなかったことを1回だけ知らせる
local warned = false

local function aliveHumanoidOf(character: Model?): Humanoid?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
		return humanoid
	end
	return nil
end

-- 自分のキャラクター character を見る標準のカメラを、今動かしてよいか
local function canControl(character: Model?): boolean
	local camera = workspace.CurrentCamera
	local humanoid = aliveHumanoidOf(character)
	return camera ~= nil
		and humanoid ~= nil
		and character == Players.LocalPlayer.Character
		and InputController.isActive()
		and not EventSceneController.isPlaying()
		and not MisebaMa.isChu()
		and (camera.CameraType == Enum.CameraType.Custom or (track and camera.CameraType == Enum.CameraType.Track))
		and camera.CameraSubject == humanoid
end

-- 標準のカメラが Follow の動かし方か（CameraModule と同じ設定から決める）。タッチの設定とキーボードとマウスの設定のどちらを
-- 読むかは、タッチで操作しているか（Ui.isTouchInput。端末と入力の 4 つの問いの 1 つ。#222 の PM判断 2026-12-02）で決める。
-- 実機では UserInputService.PreferredInput が Touch かと同じ答えで、窓口の SetTouchControls の上書きが効く。上書きの間は
-- CameraModule が実際に読む設定とずれることがある（on でキーボードとマウスなら、Classic のカメラでも Follow と答えて、回す間だけ
-- Track に替える。Classic の動かし方のままなので向き合わせは効く。off と、Studio の端末の模擬で SetTouchControls on を打って
-- いない間は、Follow のカメラでも Classic と答えて向き合わせが残らない。Studio でタッチのカメラを確かめるときは on にする）
local function isFollow(): boolean
	local player = Players.LocalPlayer
	local userGameSettings = UserSettings():GetService("UserGameSettings")
	return GuardCamera.isFollow({
		touch = Ui.isTouchInput(),
		ichininsho = player.CameraMode == Enum.CameraMode.LockFirstPerson,
		devTouch = player.DevTouchCameraMode.Name,
		userTouch = userGameSettings.TouchCameraMovementMode.Name,
		devComputer = player.DevComputerCameraMode.Name,
		userComputer = userGameSettings.ComputerCameraMovementMode.Name,
	})
end

-- 回すのをやめる。カメラは書いた向きのまま、標準のカメラが続ける。Track に替えていたら Custom に戻す
local function stop()
	turn = nil
	turnCharacter = nil
	before = nil
	written = nil
	writtenFinal = false
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(WRITE_STEP)
		RunService:UnbindFromRenderStep(CHECK_STEP)
	end
	if track then
		track = false
		trackFresh = false
		local camera = workspace.CurrentCamera
		if camera and camera.CameraType == Enum.CameraType.Track then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
end

-- 標準のカメラの更新の直前に、今の時刻の水平の角度を書く。注視点からの離れと縦の成分は今のまま
local function writeStep()
	local current = turn
	local camera = workspace.CurrentCamera
	if not current or not camera or not canControl(turnCharacter) then
		stop()
		return
	end
	local yaw, final = GuardCamera.yawAt(current, os.clock())
	local frame = camera.CFrame
	local look = GuardCamera.lookOf(yaw, frame.LookVector.Y)
	local focus = camera.Focus.Position
	local distance = (frame.Position - focus).Magnitude
	before = frame.LookVector
	written = look
	writtenFinal = final
	camera.CFrame = CFrame.lookAlong(focus - look * distance, look)
end

-- 標準のカメラの更新の後に、書いた向きのまま進んだかを見る。手動の視点操作で回っていたら打ち切り、回し終わりなら終える
local function checkStep()
	local camera = workspace.CurrentCamera
	local wrote = written
	if not turn or not camera or not wrote then
		stop()
		return
	end
	local actual = camera.CFrame.LookVector
	local fresh = trackFresh
	trackFresh = false
	if GuardCamera.moved(wrote, actual) then
		local previous = before
		local ignored = previous ~= nil and not GuardCamera.moved(previous, actual)
		if ignored and fresh then
			-- Track に替えた直後で、まだ Follow の動かし方のままだった。次のフレームから書き直す
			return
		end
		if ignored and not warned then
			-- 手動で回したのではなく、書く前の向きのまま続けた
			warned = true
			warn(
				"GuardCameraController: 標準のカメラが書いた向きを使わなかったので、カメラをそろえるのをやめた"
			)
		end
		stop()
		return
	end
	if writtenFinal then
		stop()
	end
end

-- 自分のキャラクター character の正面へ、カメラの水平の向きを回し始める
local function begin(character: Model)
	local camera = workspace.CurrentCamera
	local root = character:FindFirstChild("HumanoidRootPart")
	if not camera or not root or not root:IsA("BasePart") or not canControl(character) then
		return
	end
	local started = GuardCamera.begin(camera.CFrame.LookVector, root.CFrame.LookVector, os.clock())
	if not started then
		-- もう正面とほぼ同じ向き。前の押下で回している途中なら、そのまま回し終える
		return
	end
	-- 前の押下で回している途中なら、今の向きから回し直す
	stop()
	if camera.CameraType == Enum.CameraType.Custom and isFollow() then
		track = true
		trackFresh = true
		camera.CameraType = Enum.CameraType.Track
	end
	turn = started
	turnCharacter = character
	bound = true
	RunService:BindToRenderStep(WRITE_STEP, Enum.RenderPriority.Camera.Value - 1, writeStep)
	RunService:BindToRenderStep(CHECK_STEP, Enum.RenderPriority.Camera.Value + 1, checkStep)
end

-- 押下を忘れ、回すのをやめる（戦闘の操作の外・イベントシーン・出現し直し）
local function reset()
	arm = GuardCamera.newArm()
	stop()
end

local function watch(character: Model)
	reset()
	-- サーバーは行動を書くたびに、最後に ActionStartedAt を書く（待機に戻ったときも変わる。ActionService.publish）
	character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
		if character ~= Players.LocalPlayer.Character then
			return
		end
		local value = character:GetAttribute("Action")
		local action = if type(value) == "string" then value else nil
		if turn and GuardCamera.cancels(action) then
			stop()
		end
		local fire: boolean
		arm, fire = GuardCamera.observe(arm, action, os.clock())
		if fire then
			begin(character)
		end
	end)
end

function GuardCameraController.start()
	local player = Players.LocalPlayer
	InputController.guardChanged:Connect(function(pressed: boolean)
		if not pressed then
			arm = GuardCamera.release(arm, os.clock())
		elseif InputController.isActive() and not EventSceneController.isPlaying() then
			arm = GuardCamera.press()
		end
	end)
	-- 回している途中に緊急回避を入れたら、回避の向きを決めた時点のカメラの向きで止める
	InputController.kinkyuKaihiSent:Connect(stop)
	InputController.activeChanged:Connect(function(active: boolean)
		if not active then
			reset()
		end
	end)
	EventSceneController.started:Connect(reset)
	MisebaMa.changed:Connect(reset)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return GuardCameraController
