--!strict
-- 自分の体力のゲージの、減った分の残像と、数の弾み（#637 の PM判断 2026-12-25。元は本人「より爽快により派手に」）。近くで殴られても、
-- 左下のゲージを見ないとどれだけ減ったかが分からなかったので、減った分を薄い金で少し残してから縮める。一度に大きく減った時だけ、
-- 体力の数を弾ませる。PC もタッチも HUDController の同じ部品。音は出さない。
--
-- - 残像の計算は、仲間の頭上のバーと同じ（NakamaTairyoku.stepZanzo。残す秒と縮める速さも Config.luau の NakamaTairyoku 節）
-- - 色と、数を弾ませる減り方は、Config.luau の TairyokuZanzo 節
-- - 演出の軽減の間は、数を弾ませない（残像は、減った量の知らせなので残す）

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local NakamaTairyoku = require(ReplicatedStorage.Shared.NakamaTairyoku)
local Ui = require(script.Parent.Ui)

local TairyokuZanzo = {}

local function isKeigen(): boolean
	local ok, reduced = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	local setting = Players.LocalPlayer:GetAttribute(GekihaEnshutsu.KEIGEN_ATTRIBUTE)
	return GekihaEnshutsu.isKeigen(setting, ok and reduced == true)
end

-- ゲージ bar の中身 fill の下に残像を敷き、体力の数 suu を弾ませられるようにする。体力の割合が変わるたびに呼ぶ関数を返す
function TairyokuZanzo.tsukeru(bar: Frame, fill: Frame, suu: TextLabel): (wariai: number) -> ()
	local def = Config.TairyokuZanzo
	local zanzo: Frame = Ui.create("Frame", {
		Name = "Zanzo",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3]),
		BackgroundTransparency = def.Toumei,
		BorderSizePixel = 0,
		ZIndex = fill.ZIndex,
		Visible = false,
	}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 3) }) })
	fill.ZIndex += 1
	zanzo.Parent = bar
	local bairitsu: UIScale = Ui.create("UIScale", { Name = "Hazumi", Parent = suu })
	local hazumi = TweenService:Create(
		bairitsu,
		TweenInfo.new(def.HazumiByo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)

	local state: NakamaTairyoku.Zanzo? = nil
	local connection: RBXScriptConnection? = nil

	local function kaku(ima: NakamaTairyoku.Zanzo)
		local nokoru = ima.zanzo > ima.wariai
		zanzo.Visible = nokoru
		if nokoru then
			zanzo.Size = UDim2.fromScale(ima.zanzo, 1)
		elseif connection then
			connection:Disconnect()
			connection = nil
		end
	end

	return function(wariai: number)
		local mae = state
		if not mae then
			state = NakamaTairyoku.newZanzo(wariai)
			return
		end
		local ima = NakamaTairyoku.stepZanzo(mae, wariai, 0)
		state = ima
		if mae.wariai - wariai >= def.Hazumu and not isKeigen() then
			hazumi:Cancel()
			bairitsu.Scale = def.Hazumi
			hazumi:Play()
		end
		if ima.zanzo > ima.wariai and not connection then
			connection = RunService.Heartbeat:Connect(function(dt)
				local tsugi = NakamaTairyoku.stepZanzo(state :: NakamaTairyoku.Zanzo, (state :: any).wariai, dt)
				state = tsugi
				kaku(tsugi)
			end)
		end
		kaku(ima)
	end
end

return TairyokuZanzo
