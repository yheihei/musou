--!strict
-- ガードを始めたときに、カメラの水平の向きをキャラクターの正面へそろえる計算（#56 の PM判断 2026-10-24 13:27）。
-- クライアントの GuardCameraController が使う。数値は Config.luau の GuardCamera 節にある。
-- Roblox の API は使わない（向きは vector、時刻は秒の数）。
--
-- - ガードの押下を覚え、サーバーがガードを始めたと分かったときに1回だけそろえる（press・release・observe）。
--   そろえたら押下を忘れるので、ガードで受けた硬直や緊急回避の後にガードへ戻っても、押し直すまでそろえない
-- - 押してすぐ離しても、離してから RELEASE_GRACE 秒の内にガードが始まったと届けばそろえる（届くまでの遅れの分）。
--   それより後は押下を忘れる（攻撃中の先行入力を離して、ガードが始まらなかったとき）
-- - 回すのは水平の向き（ヨー）だけで、最短の向きへ回す。上下の角度は、カメラの向きの縦の成分をそのまま残す
-- - 向きの角度は atan2(x, z)（z の + が 0、x の + が +90 度。ラジアン）
-- - 回し方は始めが速く終わりがゆっくりの2次の曲線で、Duration 秒の時点で正面の向きちょうどになる
-- - 標準のカメラの更新の後の向きが、その前に書いた向きから MANUAL_TOLERANCE より外れていたら、手動の視点操作が
--   入ったとみなして打ち切る（moved）
-- - 回している途中に緊急回避が始まったら打ち切り、その時点のカメラの向きのまま操作の方向に任せる（cancels。
--   #56 の PM判断 2026-10-24 15:45「回避の後に勝手に回し続けない」）
-- - 標準のカメラが Follow の動かし方（タッチの端末の既定）かを、PlayerModule の CameraModule と同じ決め方で読む（isFollow。
--   #56 の PM判断 2026-10-31 本人のスマホ・タブレットの試遊）。Follow の標準のカメラは、毎フレーム前のフレームのカメラの
--   位置から体への水平の向きへ戻すので、書いた向きが残らない

local Actions = require("./Actions")
local Config = require("./Config")

export type Params = Config.GuardCameraSection

-- 回している途中の向き
export type Turn = {
	-- 回し始めのカメラの水平の角度（ラジアン）
	from: number,
	-- 回す角度（ラジアン。最短の向きなので -π より大きく π 以下）
	delta: number,
	-- 回し始めた時刻（秒）
	startedAt: number,
	-- 回し終わるまでの秒数
	duration: number,
}

-- 標準のカメラの動かし方を決める設定。値はどれも Enum の Name（Roblox の API を使わずに確かめるため）
export type Settei = {
	-- タッチで操作しているか（クライアントの Ui.isTouchInput。実機では UserInputService.PreferredInput が Touch かと同じで、
	-- 窓口の SetTouchControls で上書きできる。#222）
	touch: boolean,
	-- 一人称に固定しているか（Player.CameraMode が LockFirstPerson）
	ichininsho: boolean,
	-- Player.DevTouchCameraMode と UserGameSettings.TouchCameraMovementMode
	devTouch: string,
	userTouch: string,
	-- Player.DevComputerCameraMode と UserGameSettings.ComputerCameraMovementMode
	devComputer: string,
	userComputer: string,
}

-- 覚えているガードの押下
export type Arm = {
	-- 押下を覚えていて、まだそろえていないか
	armed: boolean,
	-- 覚えている押下を離した時刻（秒）。押している間は nil
	releasedAt: number?,
}

local GuardCamera = {}

-- 押下を離した後も、ガードが始まったと届くのを待つ秒数（サーバーとの往復の遅れの分）
GuardCamera.RELEASE_GRACE = 0.5
-- 書いた向きと標準のカメラの更新の後の向きの、水平の角度（ラジアン）と縦の成分の許し。丸めの誤差より大きく、
-- マウスの1ピクセルの回転（0.5 度）より小さい
GuardCamera.MANUAL_TOLERANCE = 1e-3

-- 水平の成分の長さがこれ未満の向きは、水平の角度を決められない
local EPSILON = 1e-6
local TAU = 2 * math.pi

-- 向き direction の水平の角度（ラジアン）。真上か真下を向いていて決められなければ nil
function GuardCamera.yawOf(direction: vector): number?
	if math.sqrt(direction.x * direction.x + direction.z * direction.z) < EPSILON then
		return nil
	end
	return math.atan2(direction.x, direction.z)
end

-- 水平の角度 from から to へ最短の向きで回す角度（ラジアン。-π より大きく π 以下）
function GuardCamera.shortestDelta(from: number, to: number): number
	local delta = (to - from) % TAU
	if delta > math.pi then
		delta -= TAU
	end
	return delta
end

-- 水平の角度 yaw を向き、縦の成分が y の向き（長さ 1）
function GuardCamera.lookOf(yaw: number, y: number): vector
	local vertical = math.clamp(y, -1, 1)
	local horizontal = math.sqrt(1 - vertical * vertical)
	return vector.create(math.sin(yaw) * horizontal, vertical, math.cos(yaw) * horizontal)
end

-- カメラの向き look を、キャラクターの向き facing の水平の向きへ回し始める。どちらかの水平の向きが決められないか、
-- 差が MinAngle 度より小さければ回さない（nil）
function GuardCamera.begin(look: vector, facing: vector, now: number, params: Params?): Turn?
	local p = params or Config.GuardCamera
	local from = GuardCamera.yawOf(look)
	local to = GuardCamera.yawOf(facing)
	if from == nil or to == nil then
		return nil
	end
	local delta = GuardCamera.shortestDelta(from, to)
	if math.abs(delta) < math.rad(p.MinAngle) then
		return nil
	end
	return { from = from, delta = delta, startedAt = now, duration = p.Duration }
end

-- 時刻 now までに回した割合（0〜1）。始めが速く終わりがゆっくり
function GuardCamera.progress(turn: Turn, now: number): number
	if turn.duration <= 0 then
		return 1
	end
	local t = math.clamp((now - turn.startedAt) / turn.duration, 0, 1)
	return 1 - (1 - t) * (1 - t)
end

-- 時刻 now のカメラの水平の角度と、回し終わったか
function GuardCamera.yawAt(turn: Turn, now: number): (number, boolean)
	local p = GuardCamera.progress(turn, now)
	return turn.from + turn.delta * p, p >= 1
end

-- 書いた向き written から、標準のカメラの更新の後の向き actual が、水平の角度か縦の成分で tolerance より外れたか
function GuardCamera.moved(written: vector, actual: vector, tolerance: number?): boolean
	local limit = tolerance or GuardCamera.MANUAL_TOLERANCE
	if math.abs(actual.y - written.y) > limit then
		return true
	end
	local a = GuardCamera.yawOf(written)
	local b = GuardCamera.yawOf(actual)
	if a == nil or b == nil then
		return a ~= b
	end
	return math.abs(GuardCamera.shortestDelta(a, b)) > limit
end

-- 設定の名前 name を、CameraModule が比べる動かし方の名前にする（CameraUtils.ConvertCameraModeEnumToStandard と同じ）。
-- 利用者の設定の Default は、タッチ（touchUser）なら Follow、キーボードとマウスなら Classic
local function hoshikiOf(name: string, touchUser: boolean): string
	if name == "Default" then
		return if touchUser then "Follow" else "Classic"
	end
	return name
end

-- 設定 settei で、標準のカメラ（CameraType が Custom の ClassicCamera）が Follow の動かし方か。CameraModule の
-- GetCameraMovementModeFromSettings と同じく、一人称に固定なら Classic、開発側の設定が UserChoice なら利用者の設定、
-- そうでなければ開発側の設定で決める。タッチの端末の利用者の既定（Default）は Follow
function GuardCamera.isFollow(settei: Settei): boolean
	if settei.ichininsho then
		return false
	end
	local dev, user
	if settei.touch then
		dev = hoshikiOf(settei.devTouch, false)
		user = hoshikiOf(settei.userTouch, true)
	else
		dev = hoshikiOf(settei.devComputer, false)
		user = hoshikiOf(settei.userComputer, false)
	end
	local hoshiki = if dev == "UserChoice" then user else dev
	return hoshiki == "Follow"
end

-- サーバーがキャラクターの行動を action にしたら、回している途中の向き合わせを打ち切るか。緊急回避だけ打ち切る
-- （回避の向きと回避の後の移動を、回避を入れた時点のカメラの向きに合わせ、回し続けて曲げない）
function GuardCamera.cancels(action: string?): boolean
	return action == Actions.KinkyuKaihi
end

-- 押下を覚えていない状態
function GuardCamera.newArm(): Arm
	return { armed = false, releasedAt = nil }
end

-- ガードを押し始めた。前の押下は忘れて、この押下を覚える
function GuardCamera.press(): Arm
	return { armed = true, releasedAt = nil }
end

-- ガードを離した。覚えている押下は、離した時刻から RELEASE_GRACE 秒まで残す
function GuardCamera.release(arm: Arm, now: number): Arm
	if not arm.armed or arm.releasedAt ~= nil then
		return arm
	end
	return { armed = true, releasedAt = now }
end

-- サーバーがキャラクターの行動を書いた（今の行動 action）。覚えている押下でガードが始まったなら、押下を忘れて
-- そろえる合図（true）を返す
function GuardCamera.observe(arm: Arm, action: string?, now: number): (Arm, boolean)
	if not arm.armed then
		return arm, false
	end
	local releasedAt = arm.releasedAt
	if releasedAt ~= nil and now - releasedAt > GuardCamera.RELEASE_GRACE then
		return GuardCamera.newArm(), false
	end
	if action == Actions.Guard then
		return GuardCamera.newArm(), true
	end
	return arm, false
end

return GuardCamera
