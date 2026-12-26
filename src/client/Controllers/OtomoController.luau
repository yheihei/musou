--!strict
-- 相棒（Otomo.luau。#598）を、全部のプレイヤーの体と、将と付いてくる人物の体（#661。シンラの鬼兜）について毎フレーム進める。
-- だれが何を連れるかは Config.luau の Otomo 節の Hito だけで決まる。見た目だけで、判定には触らない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local Otomo = require(script.Parent.Parent.Otomo)

local OtomoController = {}

local function characterIdOf(character: Model, player: Player?): string?
	local id = character:GetAttribute("CharacterId")
	if type(id) ~= "string" and player then
		id = player:GetAttribute("CharacterId")
	end
	return if type(id) == "string" then id else nil
end

function OtomoController.start()
	RunService.RenderStepped:Connect(function(dt: number)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character and character:IsDescendantOf(workspace) then
				Otomo.koshin(character, characterIdOf(character, player), dt)
			end
		end
		for _, name in KataEnshutsu.KOTAI_FOLDERS do
			local folder = workspace:FindFirstChild(name)
			if folder then
				for _, model in folder:GetChildren() do
					if model:IsA("Model") then
						Otomo.koshin(model, characterIdOf(model), dt)
					end
				end
			end
		end
		Otomo.katazuke()
	end)
end

return OtomoController
