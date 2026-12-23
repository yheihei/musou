--!strict
-- 操作キャラクターの相棒（Otomo.luau。#598）を、全部のプレイヤーの体について毎フレーム進める。見た目だけで、判定には触らない

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Otomo = require(script.Parent.Parent.Otomo)

local OtomoController = {}

local function characterIdOf(character: Model, player: Player): string?
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" then
			return id
		end
	end
	return nil
end

function OtomoController.start()
	RunService.RenderStepped:Connect(function(dt: number)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character and character:IsDescendantOf(workspace) then
				Otomo.koshin(character, characterIdOf(character, player), dt)
			end
		end
		Otomo.katazuke()
	end)
end

return OtomoController
