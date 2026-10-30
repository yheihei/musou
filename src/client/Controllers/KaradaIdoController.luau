--!strict
-- 骨の体（#139）の自分のキャラクターの、歩きの加速と止まり方を R15 の体にそろえる（理由と計算は ReplicatedStorage.Shared.KaradaIdo）。
-- 自分のキャラクターの物理の持ち主は自分のクライアントなので、物理を進める前（PreSimulation）に HumanoidRootPart の水平の速さを、
-- Humanoid の目標の速さ（MoveDirection × WalkSpeed）へ Config.luau の Appearance 節の BoneIdoKasoku で寄せる。
-- サーバーの拘束（HumanoidRootPart の子の Push）がある間・倒れた体・空中と地上のほかの状態では寄せない。
-- R15 の体（Appearance.isBoneBody でない体）には何もしない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Config = require(ReplicatedStorage.Shared.Config)
local KaradaIdo = require(ReplicatedStorage.Shared.KaradaIdo)

local KaradaIdoController = {}

-- サーバーが HumanoidRootPart に置く拘束（ServerScriptService.Server.Combat.Push）の名前
local PUSH = "Push"

-- 骨の体だと分かったキャラクター（毎フレーム子孫を探さない。R15 の体は LowerTorso があるのですぐ分かる）
local boneCharacter: Model? = nil

function KaradaIdoController.start()
	local kasoku = Config.Appearance.BoneIdoKasoku
	RunService.PreSimulation:Connect(function(dt: number)
		local character = Players.LocalPlayer.Character
		if not character then
			return
		end
		if character ~= boneCharacter then
			if not Appearance.isBoneBody(character) then
				return
			end
			boneCharacter = character
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or not root:IsA("BasePart") or root.Anchored then
			return
		end
		if not KaradaIdo.yoseruka(humanoid:GetState().Name, humanoid.Health, root:FindFirstChild(PUSH) ~= nil) then
			return
		end
		local velocity = root.AssemblyLinearVelocity
		local target = humanoid.MoveDirection * humanoid.WalkSpeed
		local x, z = KaradaIdo.yose(velocity.X, velocity.Z, target.X, target.Z, kasoku * dt)
		root.AssemblyLinearVelocity = Vector3.new(x, velocity.Y, z)
	end)
end

return KaradaIdoController
