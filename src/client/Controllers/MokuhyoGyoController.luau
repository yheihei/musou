--!strict
-- 今の目標の 1 行。上部の戦況の帯のすぐ下・中央に、今の目標の文を金の字で 1 行だけ残して出す（#182 の PM判断 2026-11-28。
-- 本人「軍団の撃破や指令表示が右上にあり、目に入ってこない」「この案で実装」。指令が出た瞬間の知らせは今までどおり知らせの
-- 並びに出て時間で消え、その後もここで今の目標を読める）。枠も地も付けない（静かな通常の画面を保つ。字の縁取りだけ）。
--
-- - 段階の目標のあるステージは、今の段の文（workspace の Attribute。Dankai.nokosuBunOf）。段の無いステージは、最後に出た
--   目標の指示（MokuhyoKanri.teijiSareta）の文を、その対象がまだ済んでいない間（MokuhyoKanri.hikariTaisho）
-- - 出すのは戦闘の出撃メンバーの間（GekihaHyoji.isActive）。PC もタッチの配置（スマホ・タブレット）も同じ場所
-- - 戦況の帯（PlayerGui.BattleStatus.Panel）の子にして、帯の置き場所（トップバーの空きへ寄せる）と、タッチの配置の倍率に
--   そのまま付いていく。タッチの配置で縮んでも、文字は実際の大きさで MOJI_MIN より小さくしない
-- - 出している行の高さと文字のある範囲を Ui.setMokuhyoGyo に知らせる（上部の会話の枠は高さの分だけ下げ、タッチの配置の
--   知らせの並びと固定札は、会話の枠を出していない間も行の範囲をよけて下へ寄る。KaiwaMado）
-- - 確かめる用に、行（MokuhyoGyo）の Attribute の Bun に今の文（出していなければ空）を書く。文が替わった時刻（os.clock）を
--   Players.LocalPlayer の Attribute の MokuhyoBunT に書き、ObiKanri.rireki に「MB」を残す（#314。目標の音の時刻
--   MokuhyoOtoT・「MO」と同じ時計で比べる）。目標の文の Attribute が替わったらその場で合わせ直す（間隔を待たない）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dankai = require(ReplicatedStorage.Shared.Dankai)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local HudIsho = require(script.Parent.Parent.HudIsho)
local MokuhyoKanri = require(script.Parent.Parent.MokuhyoKanri)
local ObiKanri = require(script.Parent.Parent.ObiKanri)
local Ui = require(script.Parent.Parent.Ui)

local MokuhyoGyoController = {}

-- 文字の大きさ、タッチの配置で縮んだときの実際の文字の下限、行の高さに足す余白、戦況の帯との間（ピクセル）。#479 の本人
-- 2026-12-10「目的のフォントもう少し大きくしてもいいかも。ちっさすぎる」で 18・14 から 24・16。下限は、いちばん長い英語の
-- 目標（Serifu.DankaiIga2ShinKyushutsu。GothamBold 18px で 342px、16px で約 304px）が、スマホの横持ち 749×388・667×375
-- （行の実際の幅 560 × 倍率 = 339・328px）で 1 行に収まる大きさ（18 だと 667×375 で 4 つはみ出す）
local MOJI = 24
local MOJI_MIN = 16
local YOHAKU = 6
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
		Size = UDim2.new(1, 0, 0, MOJI + YOHAKU),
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

	-- 前に合わせた文（替わった時刻を書くため。出していなければ空）
	local mae = ""
	local function awaseru()
		local bun = bunOf()
		if (bun or "") ~= mae then
			mae = bun or ""
			Players.LocalPlayer:SetAttribute("MokuhyoBunT", os.clock())
			ObiKanri.rireki(if bun then "MB" else "MB -")
		end
		if not bun then
			label.Visible = false
			label:SetAttribute("Bun", "")
			Ui.setMokuhyoGyo(0, nil)
			return
		end
		-- タッチの配置で帯ごと縮む間は、実際の文字が MOJI_MIN より小さくならない大きさにする
		local layout = Ui.touchLayout()
		local scale = if layout.active then math.max(layout.scale, 0.01) else 1
		local moji = math.max(MOJI, math.ceil(MOJI_MIN / scale))
		label.TextSize = moji
		label.Size = UDim2.new(1, 0, 0, moji + YOHAKU)
		-- 文は符号で届く（#392）。今の言語の文に解いて出し、幅もその文で測る。確認用の Attribute にも出した文を書く
		local hyoji = Dankai.hyojiBunOf(bun)
		label.Text = SHIRUSHI .. hyoji
		label.Visible = true
		label:SetAttribute("Bun", hyoji)
		-- 文字のある幅だけの範囲（行の左右の空きは、ほかの部品を寄せない）
		local position, size = label.AbsolutePosition, label.AbsoluteSize
		local haba = math.min(label.TextBounds.X * scale, size.X)
		Ui.setMokuhyoGyo(math.ceil((moji + YOHAKU + AIDA) * scale), {
			x = math.floor(position.X + (size.X - haba) / 2),
			y = math.floor(position.Y),
			width = math.ceil(haba),
			height = math.ceil(size.Y),
		})
	end

	workspace:GetAttributeChangedSignal(Dankai.MOKUHYO_ATTRIBUTE):Connect(awaseru)
	-- 言語が変わったら、出したままの目標の行の文を引き直す（#392）
	GengoKanri.onKawatta(awaseru)
	task.spawn(function()
		while true do
			awaseru()
			task.wait(MIRU)
		end
	end)
end

return MokuhyoGyoController
