--!strict
-- 画面の文字の言語を決める（#391）。決める計算は ReplicatedStorage.Shared.Moji の gengoOf、文を引くのは Moji.get。
--
-- - Roblox の言語（LocalizationService.RobloxLocaleId）が日本語なら ja、それ以外は en
-- - 窓口の SetGengo が Player の Attribute（Moji.ATTRIBUTE）に "ja"・"en" を書いたら、その言語に決める（確認用。auto で消す）
-- - 読み込んだ時に決めるので、クライアントの入口はほかの画面のモジュールより先にこれを読む（待たない）
-- - 言語が変わったら onKawatta へ知らせる。出したままの画面は、これを聞いて文を引き直す
-- - 言語で絵や音を替える所（ロビーの高札。#394）も ima と onKawatta を読む。ステージや画面ごとに言語を決めない

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moji = require(ReplicatedStorage.Shared.Moji)

local GengoKanri = {}

-- Roblox の言語（"ja-jp"・"en-us" など）。読めなければ nil（en になる）
local function localeId(): string?
	local ok, value = pcall(function(): string
		return LocalizationService.RobloxLocaleId
	end)
	return if ok and type(value) == "string" then value else nil
end

local kawatta = Instance.new("BindableEvent")

local function kimeru()
	local gengo = Moji.gengoOf(localeId(), Players.LocalPlayer:GetAttribute(Moji.ATTRIBUTE))
	if Moji.setGengo(gengo) then
		kawatta:Fire(gengo)
	end
end

kimeru()
Players.LocalPlayer:GetAttributeChangedSignal(Moji.ATTRIBUTE):Connect(kimeru)
-- Roblox の言語が後から変わったら決め直す。つなげなくても起動は止めない（言語は読み込んだ時の値のまま）
pcall(function()
	LocalizationService:GetPropertyChangedSignal("RobloxLocaleId"):Connect(kimeru)
end)

-- 今の言語
function GengoKanri.ima(): Moji.Gengo
	return Moji.gengo()
end

-- 言語が変わったときに呼ぶ
function GengoKanri.onKawatta(callback: (Moji.Gengo) -> ()): RBXScriptConnection
	return kawatta.Event:Connect(callback)
end

return GengoKanri
