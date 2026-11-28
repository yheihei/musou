--!strict
-- 今の目標の 1 行。上部の戦況の帯のすぐ下・中央に、今の目標の文を金の字で 1 行だけ残して出す（#182 の PM判断 2026-11-28。
-- 本人「軍団の撃破や指令表示が右上にあり、目に入ってこない」「この案で実装」。指令が出た瞬間の知らせは今までどおり知らせの
-- 並びに出て時間で消え、その後もここで今の目標を読める）。枠も地も付けない（静かな通常の画面を保つ。字の縁取りだけ）。
--
-- - 段階の目標のあるステージは、今の段の文（workspace の Attribute。Dankai.nokosuBunOf）。段の無いステージは、最後に出た
--   目標の指示（MokuhyoKanri.teijiSareta）の文を、その対象がまだ済んでいない間（MokuhyoKanri.hikariTaisho）
-- - 出すのは戦闘の出撃メンバーの間（GekihaHyoji.isActive）で、タッチの配置を出していない画面（PC）だけ。タッチの配置は
--   上部に会話の枠と知らせが並ぶので、今は出さない（今までどおり知らせの並びに残る）
-- - 戦況の帯（PlayerGui.BattleStatus.Panel）の子にして、帯の置き場所（トップバーの空きへ寄せる）にそのまま付いていく
-- - 出している行の高さを Ui.setMokuhyoGyo に知らせる（狭い窓の上部の会話の枠は、その分だけ下げて重ねない）
-- - 確かめる用に、行（MokuhyoGyo）の Attribute の Bun に今の文（出していなければ空）を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dankai = require(ReplicatedStorage.Shared.Dankai)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local HudIsho = require(script.Parent.Parent.HudIsho)
local MokuhyoKanri = require(script.Parent.Parent.MokuhyoKanri)
local Ui = require(script.Parent.Parent.Ui)

local MokuhyoGyoController = {}

-- 文字の大きさ、行の高さ、戦況の帯との間（ピクセル）
local MOJI = 18
local TAKASA = 24
local AIDA = 2
-- 文の頭の印（ミニマップの下の将の詳細と同じ菱形）
local SHIRUSHI = "◆ "
-- 文を確かめ直す間隔（秒）
local MIRU = 0.3
-- 目標の指示の知らせの帯と同じ金
local IRO = Color3.fromRGB(255, 226, 120)

function MokuhyoGyoController.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local panel = playerGui:WaitForChild("BattleStatus"):WaitForChild("Panel") :: Frame
	local label = Ui.text({
		Name = "MokuhyoGyo",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, AIDA),
		Size = UDim2.new(1, 0, 0, TAKASA),
		Font = Ui.Font.Bold,
		TextSize = MOJI,
		TextColor3 = IRO,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = HudIsho.Color.Rinkaku,
		TextStrokeTransparency = 0.35,
		Visible = false,
	})
	label.Parent = panel

	-- 最後に出た目標の指示（段の無いステージの文に使う）
	local saigo: { taisho: string, text: string }? = nil
	MokuhyoKanri.teijiSareta:Connect(function(taisho: string, text: string)
		saigo = { taisho = taisho, text = text }
	end)

	local function bunOf(): string?
		if not GekihaHyoji.isActive() then
			return nil
		end
		local dankai = Dankai.nokosuBunOf(workspace:GetAttribute(Dankai.MOKUHYO_ATTRIBUTE), true)
		if dankai then
			return dankai
		end
		local ima = saigo
		if ima and table.find(MokuhyoKanri.hikariTaisho(), ima.taisho) then
			return ima.text
		end
		return nil
	end

	local function awaseru()
		local bun = bunOf()
		local layout = Ui.touchLayout()
		local dasu = bun ~= nil and not (layout.active and layout.placement ~= nil)
		if dasu and bun then
			label.Text = SHIRUSHI .. bun
		end
		label.Visible = dasu
		label:SetAttribute("Bun", if dasu and bun then bun else "")
		Ui.setMokuhyoGyo(if dasu then TAKASA + AIDA else 0)
	end

	task.spawn(function()
		while true do
			awaseru()
			task.wait(MIRU)
		end
	end)
end

return MokuhyoGyoController
