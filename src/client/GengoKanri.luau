--!strict
-- 画面の文字の言語を決める（#391）。決める計算は ReplicatedStorage.Shared.Moji の gengoOf、文を引くのは Moji.get。
--
-- - Roblox の言語（LocalizationService.RobloxLocaleId）が日本語なら ja、それ以外は en
-- - 窓口の SetGengo が Player の Attribute（Moji.ATTRIBUTE）に "ja"・"en" を書いたら、その言語に決める（確認用。auto で消す）
-- - 読み込んだ時に決めるので、クライアントの入口はほかの画面のモジュールより先にこれを読む（待たない）
-- - 言語が変わったら onKawatta へ知らせる。出したままの画面は、これを聞いて文を引き直す
-- - 言語で絵や音を替える所（ロビーの高札。#394）も ima と onKawatta を読む。ステージや画面ごとに言語を決めない
-- - 作ったまま書き直さない文字（見出し・ボタン）は kaku で書く。今の言語で Text を書き、言語が変わったら書き直す（#392）
-- - サーバーが作って全員に見せる札（BillboardGui の TextLabel。Moji.FUDA_TAG の付いたもの）は、Attribute（Moji.FUDA_ATTRIBUTE）の
--   符号を今の言語で解いて Text に書く。サーバーが Text を書き直しても書き戻す
-- - PlayerGui の直下の画面（ScreenGui・BillboardGui・SurfaceGui）は AutoLocalize を false にする。文は Moji の表だけで訳し、
--   Roblox の自動翻訳が二重に当たらないようにする（docs/i18n/README.md の「Roblox の自動翻訳」。画面ごとに書かない）

local CollectionService = game:GetService("CollectionService")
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

-- kaku で書いた文字（言語が変わったら書き直す）。消えたら（Destroying）忘れる
type Moji_ = TextLabel | TextButton | TextBox
local kakite: { [Moji_]: () -> string } = {}

-- 文字の Text を今の言語で書き、言語が変わったら書き直す。bun は Moji.get で文を引いて返す（呼ぶたびに今の言語で引く）。
-- 同じ文字にもう一度呼ぶと、文を替える
function GengoKanri.kaku(moji: Moji_, bun: () -> string)
	if kakite[moji] == nil then
		moji.Destroying:Once(function()
			kakite[moji] = nil
		end)
	end
	kakite[moji] = bun
	moji.Text = bun()
end

kawatta.Event:Connect(function()
	for moji, bun in kakite do
		moji.Text = bun()
	end
end)

-- サーバーが作った札（Moji.FUDA_TAG）。Attribute の符号を今の言語で解いて Text に書く
local fuda: { [Instance]: { RBXScriptConnection } } = {}

local function kakuFuda(label: Instance)
	if not (label:IsA("TextLabel") or label:IsA("TextButton")) then
		return
	end
	local bun = Moji.tokuMoshi(label:GetAttribute(Moji.FUDA_ATTRIBUTE))
	if bun ~= nil and label.Text ~= bun then
		label.Text = bun
	end
end

local function tsukeruFuda(label: Instance)
	if fuda[label] or not (label:IsA("TextLabel") or label:IsA("TextButton")) then
		return
	end
	label.AutoLocalize = false
	fuda[label] = {
		label:GetAttributeChangedSignal(Moji.FUDA_ATTRIBUTE):Connect(function()
			kakuFuda(label)
		end),
		-- サーバーが Text を書き直したら（日本語の文が届く）、今の言語の文へ書き戻す
		label:GetPropertyChangedSignal("Text"):Connect(function()
			kakuFuda(label)
		end),
	}
	kakuFuda(label)
end

local function hazusuFuda(label: Instance)
	local list = fuda[label]
	if list then
		fuda[label] = nil
		for _, connection in list do
			connection:Disconnect()
		end
	end
end

CollectionService:GetInstanceAddedSignal(Moji.FUDA_TAG):Connect(tsukeruFuda)
CollectionService:GetInstanceRemovedSignal(Moji.FUDA_TAG):Connect(hazusuFuda)
for _, label in CollectionService:GetTagged(Moji.FUDA_TAG) do
	tsukeruFuda(label)
end
kawatta.Event:Connect(function()
	for label in fuda do
		kakuFuda(label)
	end
end)

-- PlayerGui の直下の画面は、Roblox の自動翻訳を当てない（文は Moji の表だけで訳す）
local function jidoHonyakuNashi(gui: Instance)
	if gui:IsA("GuiBase2d") then
		gui.AutoLocalize = false
	end
end
task.spawn(function()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(jidoHonyakuNashi)
	for _, gui in playerGui:GetChildren() do
		jidoHonyakuNashi(gui)
	end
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
