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
-- - 段の欄 mikaeri のある段（#474。伊賀4 の策 5 つ）は、目標の行のすぐ下に見返りの 1 行（「落とせば: …」）を小さく出す
--   （workspace の Attribute。Dankai.mikaeriBunOf）。目標の文を差し替えている間と、欄の無い段は出さない
-- - 出している行の高さと文字のある範囲を Ui.setMokuhyoGyo に知らせる（上部の会話の枠は高さの分だけ下げ、タッチの配置の
--   知らせの並びと固定札は、会話の枠を出していない間も行の範囲をよけて下へ寄る。KaiwaMado）。見返りの 1 行を出している
--   間は、高さと範囲にその行も含める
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
-- 2026-12-10「目的のフォントもう少し大きくしてもいいかも。ちっさすぎる」で 18・14 から 24・18。いちばん狭いスマホの横持ち
-- 560×320（行の実際の幅 560 × 倍率 0.5 = 280px）でも 1 行に収まるよう、英語の目標は 18px（「◆ 」込み）で 280px 以内に
-- 短くしてある（docs/i18n/hud.md。見張りは MokuhyoGyoEigo.spec）
local MOJI = 24
local MOJI_MIN = 18
local YOHAKU = 6
local AIDA = 2
-- 文の頭の印（ミニマップの下の将の詳細と同じ菱形）
local SHIRUSHI = "◆ "
-- 文を確かめ直す間隔（秒）
local MIRU = 0.3
-- 目標の指示の知らせの帯と同じ金
local IRO = Color3.fromRGB(255, 226, 120)
-- 見返りの 1 行（#474）の文字の大きさの、目標の行の文字に対する割合と、色（目標の行の金より控えめな淡い金）
local MIKAERI_WARIAI = 0.75
-- 見返りの行の実際の字の下限（タッチの配置で縮んでも。#479 の本人「ちっさすぎる」で目標の行は 18、見返りは 16）
local MIKAERI_MIN = 16
local MIKAERI_IRO = Color3.fromRGB(240, 228, 190)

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
	-- 見返りの 1 行（#474）。目標の行のすぐ下に置く（位置と大きさは出す時に合わせる）
	local mikaeriLabel = Ui.text({
		Name = "MokuhyoMikaeri",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, AIDA + MOJI + YOHAKU),
		Size = UDim2.new(1, 0, 0, MOJI + YOHAKU),
		Font = Ui.Font.Bold,
		TextSize = MOJI,
		TextColor3 = MIKAERI_IRO,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = HudIsho.Color.Rinkaku,
		TextStrokeTransparency = 0.35,
		Visible = false,
	})
	mikaeriLabel.Parent = panel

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
			mikaeriLabel.Visible = false
			mikaeriLabel:SetAttribute("Bun", "")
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
		-- 見返りの 1 行（#474）。目標の行の文字の大きさに割合を掛けた大きさで、すぐ下に出す
		local mikaeri = Dankai.mikaeriBunOf(workspace:GetAttribute(Dankai.MIKAERI_ATTRIBUTE), bun)
		local mikaeriTakasa = 0
		if mikaeri then
			local mikaeriMoji = math.max(math.floor(moji * MIKAERI_WARIAI + 0.5), math.ceil(MIKAERI_MIN / scale))
			mikaeriTakasa = mikaeriMoji + YOHAKU
			mikaeriLabel.TextSize = mikaeriMoji
			mikaeriLabel.Position = UDim2.new(0.5, 0, 1, AIDA + moji + YOHAKU)
			mikaeriLabel.Size = UDim2.new(1, 0, 0, mikaeriTakasa)
			mikaeriLabel.Text = mikaeri
		end
		mikaeriLabel.Visible = mikaeri ~= nil
		mikaeriLabel:SetAttribute("Bun", mikaeri or "")
		-- 文字のある幅だけの範囲（行の左右の空きは、ほかの部品を寄せない）。見返りの行を出していれば、2 行を合わせた範囲
		local position, size = label.AbsolutePosition, label.AbsoluteSize
		local mojiHaba = label.TextBounds.X
		if mikaeri then
			mojiHaba = math.max(mojiHaba, mikaeriLabel.TextBounds.X)
		end
		local haba = math.min(mojiHaba * scale, size.X)
		Ui.setMokuhyoGyo(math.ceil((moji + YOHAKU + AIDA + mikaeriTakasa) * scale), {
			x = math.floor(position.X + (size.X - haba) / 2),
			y = math.floor(position.Y),
			width = math.ceil(haba),
			height = math.ceil(size.Y + mikaeriTakasa * scale),
		})
	end

	workspace:GetAttributeChangedSignal(Dankai.MOKUHYO_ATTRIBUTE):Connect(awaseru)
	workspace:GetAttributeChangedSignal(Dankai.MIKAERI_ATTRIBUTE):Connect(awaseru)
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
