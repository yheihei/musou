--!strict
-- 攻撃を当てたときのカメラの揺れ（#141 の PM判断 2026-11-01 16:07「金鬼は重さ」。ずれの形は KameraYure.luau）。
-- サーバーの CombatService が本人の Player に書く Attribute（KameraYureTsuyosa と KameraYureKaisu）を読み、
-- 標準のカメラが位置を決めた後のフレームで、カメラを水平と縦にだけずらす。
-- 判定と命中はサーバーが決める。揺れている間だけ RenderStep に入れる。OS の「動きを減らす」の設定では揺らさない。

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local KameraYure = require(ReplicatedStorage.Shared.KameraYure)

local KameraYureController = {}

local STEP_NAME = "KameraYure"

local tsuyosa = 0
local hajime = 0
local bound = false

local function step()
	local t = os.clock() - hajime
	if t >= Config.KameraYure.Nagasa then
		RunService:UnbindFromRenderStep(STEP_NAME)
		bound = false
		return
	end
	local camera = workspace.CurrentCamera
	if camera and camera.CameraType == Enum.CameraType.Custom then
		local x, y = KameraYure.zureOf(tsuyosa, t)
		camera.CFrame *= CFrame.new(x, y, 0)
	end
end

-- 強さ kyosa で揺らす。巨人の一撃の KyojinController は、当てた本人でなくても近くのカメラを揺らすのでここを直に呼ぶ（#108）
function KameraYureController.yureru(kyosa: number)
	if kyosa <= 0 or GuiService.ReducedMotionEnabled then
		return
	end
	tsuyosa = kyosa
	hajime = os.clock()
	if not bound then
		bound = true
		RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
	end
end

function KameraYureController.start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("KameraYureKaisu"):Connect(function()
		local kyosa = player:GetAttribute("KameraYureTsuyosa")
		if type(kyosa) == "number" then
			KameraYureController.yureru(kyosa)
		end
	end)
end

return KameraYureController
