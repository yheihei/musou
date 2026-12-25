--!strict
-- 大きい攻撃を受けて倒された・気絶した瞬間の、自分の画面の手応え（#633 の PM判断 2026-12-25。桜井氏の動画 #140「被弾は大げさに」）。
-- 自分のキャラクターの行動（Attribute の Action）が Down か Kizetsu に替わった時に、画面の色を短く沈め、カメラと手元を 1 回揺らす。
-- 小さいのけぞりでは何もしない（群れの中で受け続けるので、毎回動かすと疲れる）。被弾の判定・音・体の動きはサーバーと今までの
-- 演出のまま。値は Config.luau の Uketa 節。
--
-- - 敵将の技の揺れ（KataHadeKaki）と重なっても、強いほうだけが残る（KameraYureController.kasaneru）
-- - 色は GamenIro の 1 枚に足す。OS の「動きを減らす」の設定では揺らさず、色の動きは半分になる

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GamenIro = require(script.Parent.Parent.GamenIro)
local Shindo = require(script.Parent.Parent.Shindo)
local KameraYureController = require(script.Parent.KameraYureController)

local UketaController = {}

local player = Players.LocalPlayer

local function tsunagu(character: Model)
	local mae: unknown = nil
	character:GetAttributeChangedSignal("Action"):Connect(function()
		local action = character:GetAttribute("Action")
		local def = if type(action) == "string" then Config.Uketa[action] else nil
		if def and action ~= mae then
			GamenIro.osu("Uketa", def.Iro, def.Iri, def.Tamotsu, def.Modoshi)
			KameraYureController.kasaneru(def.Yure)
			Shindo.narasu(action :: string)
		end
		mae = action
	end)
end

function UketaController.start()
	player.CharacterAdded:Connect(tsunagu)
	local character = player.Character
	if character then
		tsunagu(character)
	end
end

return UketaController
