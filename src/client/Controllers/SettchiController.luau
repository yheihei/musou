--!strict
-- 叩きつける型（Config.luau の Kata 節の Settchi）で、棍棒の先を判定の時刻に地面へ届かせる（#108 の PM判断 2026-11-04 07:34。決まりは ReplicatedStorage.Shared.Settchi）。
-- 物理を進める前（PreSimulation。Animator が Transform を書いた後）に、右手の骨を回す。Transform は複製されないので、全員の画面で書く。
-- 判定の時刻は個体の Attribute の KataHanteiAt、型は Kusari.KATA（JoninKotaiService が型の始めに書く）

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Buki = require(ReplicatedStorage.Shared.Buki)
local Config = require(ReplicatedStorage.Shared.Config)
local Kata = require(ReplicatedStorage.Shared.Kata)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local Settchi = require(ReplicatedStorage.Shared.Settchi)
local HoneKaki = require(script.Parent.Parent.HoneKaki)

local SettchiController = {}

local KOTAI_FOLDER = "JoninKotai"
local HANTEI_ATTRIBUTE = "KataHanteiAt"
-- 握る位置の骨の名前（Appearance.luau）
local GRIP_BONE = "BukiGrip"

local function kaku(model: Model, serverNow: number)
	local kataId = model:GetAttribute(Kusari.KATA)
	local hantei = model:GetAttribute(HANTEI_ATTRIBUTE)
	if model:GetAttribute(Kusari.AT) == nil or type(kataId) ~= "string" or type(hantei) ~= "number" then
		return
	end
	local t = serverNow - hantei
	local omomi = Settchi.omomiOf(t)
	local entry = Kata.get(kataId)
	if not entry or not entry.def.Settchi then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local te = model:FindFirstChild("RightHand", true)
	local hiji = te and te.Parent
	local grip = te and te:FindFirstChild(GRIP_BONE)
	local nigiri = Buki.boneNigiri.Club
	if not root or not humanoid or not (te and te:IsA("Bone")) or not (hiji and hiji:IsA("Bone")) then
		return
	end
	if not (grip and grip:IsA("Bone")) then
		return
	end
	-- 体の今の大きさ（巨人の一撃の間は大きい）。握る位置の骨の距離は体と一緒に伸びる
	local bai = grip.CFrame.Position.Magnitude / nigiri.ichi
	local gripWorld = grip.TransformedWorldCFrame
	local saki = gripWorld.Position - gripWorld.ZVector * (Buki.CLUB_SAKI * bai)
	local moto = te.TransformedWorldCFrame.Position
	local v = saki - moto
	local yoko = Vector3.new(v.X, 0, v.Z)
	local ground = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
	local mokuhyoY = ground + Config.Settchi.Uki - moto.Y
	-- 判定の前後のほかは、クリップの振り抜きで先が地面へ入るときだけ上げる（下へは引かない）
	if v.Y < mokuhyoY then
		omomi = 1
	elseif omomi <= 0 then
		return
	end
	local yokoBai, takasa = Settchi.mukiOf(yoko.Magnitude, v.Y, mokuhyoY)
	local mokuhyo = (yoko * yokoBai + Vector3.new(0, takasa, 0)).Unit
	local kaiten = CFrame.new():Lerp(HoneKaki.mukeruKaiten(v.Unit, mokuhyo), omomi)
	HoneKaki.mawasu(te, hiji.TransformedWorldCFrame, kaiten)
end

function SettchiController.start()
	RunService.PreSimulation:Connect(function()
		local folder = workspace:FindFirstChild(KOTAI_FOLDER)
		if not folder then
			return
		end
		local serverNow = workspace:GetServerTimeNow()
		for _, model in folder:GetChildren() do
			if model:IsA("Model") and model:GetAttribute(Kusari.AT) ~= nil then
				kaku(model, serverNow)
			end
		end
	end)
end

return SettchiController
