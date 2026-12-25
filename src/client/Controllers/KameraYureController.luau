--!strict
-- カメラの揺れを描く（#141 の PM判断 2026-11-01 16:07「金鬼は重さ」。ずれの形は KameraYure.luau）。
-- 標準のカメラが位置を決めた後のフレームで、カメラを水平と縦にだけずらす。自分の攻撃の当たりは TegotaeController、敵の技や巨人の
-- 一撃はそれぞれの描き手がここを呼ぶ。揺れている間だけ RenderStep に入れる。OS の「動きを減らす」の設定では揺らさない。

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local KameraYure = require(ReplicatedStorage.Shared.KameraYure)

local KameraYureController = {}

local STEP_NAME = "KameraYure"

local tsuyosa = 0
local hajime = 0
local katachi: KameraYure.Katachi = Config.KameraYure
local bound = false

local function step()
	local t = os.clock() - hajime
	if t >= katachi.Nagasa then
		RunService:UnbindFromRenderStep(STEP_NAME)
		bound = false
		return
	end
	local camera = workspace.CurrentCamera
	if camera and camera.CameraType == Enum.CameraType.Custom then
		local x, y = KameraYure.zureOf(tsuyosa, t, katachi)
		camera.CFrame *= CFrame.new(x, y, 0)
	end
end

-- 強さ kyosa で揺らす（kata は揺れの形。省くと強い揺れの形）。巨人の一撃の KyojinController は、当てた本人でなくても近くのカメラを
-- 揺らすのでここを直に呼ぶ（#108）
function KameraYureController.yureru(kyosa: number, kata: KameraYure.Katachi?)
	if kyosa <= 0 or GuiService.ReducedMotionEnabled then
		return
	end
	tsuyosa = kyosa
	katachi = kata or Config.KameraYure
	hajime = os.clock()
	if not bound then
		bound = true
		RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
	end
end

-- 強さ kyosa で揺らす。ただし今の揺れの残り（KameraYure.zureOf と同じ落ち方）のほうが強ければ揺らし直さない（#506。敵将の技を
-- 派手にする層の当たりの揺れが、締めの当たりの強い揺れを弱い揺れで上書きしない）
function KameraYureController.kasaneru(kyosa: number, kata: KameraYure.Katachi?)
	if bound then
		local t = os.clock() - hajime
		local nokori = 1 - math.clamp(t / katachi.Nagasa, 0, 1)
		if tsuyosa * nokori * nokori >= kyosa then
			return
		end
	end
	KameraYureController.yureru(kyosa, kata)
end

return KameraYureController
