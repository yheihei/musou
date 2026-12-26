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
--   スマホの小さい画面（Ui.isSumaho）では出さない（本人 2026-12-25「見にくくて」。PC とタブレットは出す）
-- - 出している行の高さと文字のある範囲を Ui.setMokuhyoGyo に知らせる（上部の会話の枠は高さの分だけ下げ、タッチの配置の
--   知らせの並びと固定札は、会話の枠を出していない間も行の範囲をよけて下へ寄る。KaiwaMado）。見返りの 1 行を出している
--   間は、高さと範囲にその行も含める
-- - 確かめる用に、行（MokuhyoGyo）の Attribute の Bun に今の文（出していなければ空）を書く。文が替わった時刻（os.clock）を
--   Players.LocalPlayer の Attribute の MokuhyoBunT に書き、ObiKanri.rireki に「MB」を残す（#314。目標の音の時刻
--   MokuhyoOtoT・「MO」と同じ時計で比べる）。目標の文の Attribute が替わったらその場で合わせ直す（間隔を待たない）
-- - 制限時間のある段（#473。段の欄 seigenByo。伊賀4 の策）は、目標の行の右に残りの秒を「m:ss」で出す（workspace の
--   Attribute の制限時間と番の来た時刻。Dankai.seigenNokoriOf）。見るのは制限時間の有無だけ（段・ステージで分けない）。
--   残りが Config.Dankai.SeigenKiken 秒以下で色を替える。目標の文は真ん中のまま、秒はその右に置き、右へはみ出す時は
--   行ごと左へ寄せ、入らなければ字を MOJI_MIN まで縮め、それでも入らない狭い画面では文と秒を合わせて真ん中に置く。
--   確かめる用に、秒の札（MokuhyoNokori）の Attribute の Nokori に出している秒（出していなければ空）を書く
-- - 残りの秒を出す耐える段（#667。段の欄 nokoriByo）も同じ札に出す。過ぎれば済む秒なので、残りが少なくなっても色は替えない
--   （Attribute の Dankai.SEIGEN_TAERU_ATTRIBUTE）
-- - 隊の到着の段（#657。条件 TaiTochaku）は、同じ札にまだ着いていない隊の数を「あと 2 隊」と出す（workspace の Attribute。
--   Dankai.nokoriTaiFugoOf）。数が減った時は、札の字を少しの間だけ大きくする（1 隊ずつ渡り切るのが目に入るように）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local GekihaHyoji = require(script.Parent.Parent.GekihaHyoji)
local GengoKanri = require(script.Parent.Parent.GengoKanri)
local HudIsho = require(script.Parent.Parent.HudIsho)
local Moji = require(ReplicatedStorage.Shared.Moji)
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
-- 残りの秒（#473）の札の幅と、目標の文との間（文字の大きさに対する割合。「0:00」が入る幅）、秒を書き直す間隔（秒）
local NOKORI_HABA = 2.3
local NOKORI_AIDA = 0.5
-- 残りの隊の数（#657）の札の幅（文字の大きさに対する割合。「あと 3 隊」が入る幅）と、数が減った時に大きくする倍率・秒
local NOKORI_TAI_HABA = 4.6
local NOKORI_TAI_BAI = 1.35
local NOKORI_TAI_BYO = 0.35
local NOKORI_MIRU = 0.1
local NOKORI_KIKEN_IRO =
	Color3.fromRGB(Config.Dankai.SeigenKikenIro[1], Config.Dankai.SeigenKikenIro[2], Config.Dankai.SeigenKikenIro[3])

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
	-- 残りの秒（#473）。目標の行の右に置く（位置と大きさは出す時に合わせる）
	local nokoriLabel = Ui.text({
		Name = "MokuhyoNokori",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0.5, 0, 1, AIDA),
		Size = UDim2.fromOffset(0, MOJI + YOHAKU),
		Font = Ui.Font.Bold,
		TextSize = MOJI,
		TextColor3 = IRO,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeColor3 = HudIsho.Color.Rinkaku,
		TextStrokeTransparency = 0.35,
		Visible = false,
	})
	nokoriLabel.Parent = panel

	-- 今の段の制限時間の残り（秒）。制限時間の無い段は nil
	local function nokoriOf(): number?
		return Dankai.seigenNokoriOf(
			workspace:GetAttribute(Dankai.SEIGEN_BYO_ATTRIBUTE),
			workspace:GetAttribute(Dankai.SEIGEN_HAJIME_ATTRIBUTE),
			workspace:GetServerTimeNow()
		)
	end

	-- まだ着いていない隊の数の文（#657）。隊の到着の段でなければ nil
	local function nokoriTaiOf(): string?
		local fugo = Dankai.nokoriTaiFugoOf(workspace:GetAttribute(Dankai.NOKORI_TAI_ATTRIBUTE))
		return if fugo then Moji.toku(fugo) else nil
	end

	-- 残りの秒の札の文と色を書き直す（出している間だけ。位置と大きさは変えない）
	local function nokoriKaku()
		if not nokoriLabel.Visible then
			return
		end
		local nokori = nokoriOf()
		if not nokori then
			local tai = nokoriTaiOf()
			if tai then
				nokoriLabel.Text = tai
				nokoriLabel.TextColor3 = IRO
				nokoriLabel:SetAttribute("Nokori", tai)
			end
			return
		end
		local text = BattleStatus.formatRemaining(nokori)
		nokoriLabel.Text = text
		local kiken = math.ceil(nokori) <= Config.Dankai.SeigenKiken
			and workspace:GetAttribute(Dankai.SEIGEN_TAERU_ATTRIBUTE) ~= true
		nokoriLabel.TextColor3 = if kiken then NOKORI_KIKEN_IRO else IRO
		nokoriLabel:SetAttribute("Nokori", text)
	end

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
			nokoriLabel.Visible = false
			nokoriLabel:SetAttribute("Nokori", "")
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
		-- 残りの秒（#473）。行の幅（帯の幅。縮める前のピクセル）に、文・間・秒の札が入らなければ字を縮める（実際の字は
		-- MOJI_MIN より小さくしない。#479）
		local byoAri = nokoriOf() ~= nil
		local nokori = byoAri or nokoriTaiOf() ~= nil
		local habaRate = if byoAri then NOKORI_HABA else NOKORI_TAI_HABA
		-- TextBounds は帯の倍率（タッチの配置）を掛けた後の実際のピクセルなので、縮める前のピクセルへ戻して比べる（#526。
		-- 戻さないとスマホで文の幅を倍率の分だけ短く見て、秒の札が文の末尾に重なった）
		local gyoHaba = panel.AbsoluteSize.X / scale
		local bunHaba = label.TextBounds.X / scale
		local aida, nokoriHaba = 0, 0
		if nokori then
			aida, nokoriHaba = math.ceil(moji * NOKORI_AIDA), math.ceil(moji * habaRate)
			local zentai = bunHaba + aida + nokoriHaba
			if zentai > gyoHaba then
				moji = math.max(math.floor(moji * gyoHaba / zentai), math.ceil(MOJI_MIN / scale))
				label.TextSize = moji
				label.Size = UDim2.new(1, 0, 0, moji + YOHAKU)
				bunHaba = label.TextBounds.X / scale
				aida, nokoriHaba = math.ceil(moji * NOKORI_AIDA), math.ceil(moji * habaRate)
			end
		end
		-- 文は真ん中のまま、秒の札が右へはみ出す分だけ行ごと左へ寄せる。縮めても入らない時は、文と秒を合わせて真ん中に
		-- 置く（帯の左右へ同じだけはみ出す）
		local yose = if nokori
			then math.clamp(gyoHaba / 2 + bunHaba / 2 + aida + nokoriHaba - gyoHaba, 0, (aida + nokoriHaba) / 2)
			else 0
		label.Position = UDim2.new(0.5, -yose, 1, AIDA)
		nokoriLabel.Visible = nokori
		if nokori then
			nokoriLabel.TextSize = moji
			nokoriLabel.Size = UDim2.fromOffset(nokoriHaba, moji + YOHAKU)
			nokoriLabel.Position = UDim2.new(0.5, bunHaba / 2 + aida - yose, 1, AIDA)
			nokoriKaku()
		else
			nokoriLabel:SetAttribute("Nokori", "")
		end
		-- 見返りの 1 行（#474）。目標の行の文字の大きさに割合を掛けた大きさで、すぐ下に出す
		-- スマホの小さい画面では出さない
		local mikaeri = if Ui.isSumaho()
			then nil
			else Dankai.mikaeriBunOf(workspace:GetAttribute(Dankai.MIKAERI_ATTRIBUTE), bun)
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
		-- 文字のある幅だけの範囲（行の左右の空きは、ほかの部品を寄せない）。見返りの行を出していれば、2 行を合わせた範囲。
		-- 残りの秒を出していれば、その札まで（#473）。幅は縮める前のピクセルで測り、帯の幅で切る
		local hidari = gyoHaba / 2 - bunHaba / 2 - yose
		local migi = gyoHaba / 2 + bunHaba / 2 + aida + nokoriHaba - yose
		if mikaeri then
			local mikaeriHaba = mikaeriLabel.TextBounds.X / scale
			hidari = math.min(hidari, gyoHaba / 2 - mikaeriHaba / 2)
			migi = math.max(migi, gyoHaba / 2 + mikaeriHaba / 2)
		end
		hidari, migi = math.max(hidari, 0), math.min(migi, gyoHaba)
		local position, size = label.AbsolutePosition, label.AbsoluteSize
		local x = panel.AbsolutePosition.X
		Ui.setMokuhyoGyo(math.ceil((moji + YOHAKU + AIDA + mikaeriTakasa) * scale), {
			x = math.floor(x + hidari * scale),
			y = math.floor(position.Y),
			width = math.ceil((migi - hidari) * scale),
			height = math.ceil(size.Y + mikaeriTakasa * scale),
		})
	end

	workspace:GetAttributeChangedSignal(Dankai.MOKUHYO_ATTRIBUTE):Connect(awaseru)
	workspace:GetAttributeChangedSignal(Dankai.MIKAERI_ATTRIBUTE):Connect(awaseru)
	-- 制限時間の段に替わった・外れた時も、その場で秒の札を出し入れする（#473）
	workspace:GetAttributeChangedSignal(Dankai.SEIGEN_BYO_ATTRIBUTE):Connect(awaseru)
	workspace:GetAttributeChangedSignal(Dankai.SEIGEN_HAJIME_ATTRIBUTE):Connect(awaseru)
	-- 着いた隊の分だけ残りの数が減ったら、その場で書き直し、札を少しの間だけ大きくする（#657）
	local nokoriScale = Instance.new("UIScale")
	nokoriScale.Parent = nokoriLabel
	local maeTai = 0
	workspace:GetAttributeChangedSignal(Dankai.NOKORI_TAI_ATTRIBUTE):Connect(function()
		local ima = workspace:GetAttribute(Dankai.NOKORI_TAI_ATTRIBUTE)
		local kazu = if type(ima) == "number" then ima else 0
		local hetta = kazu > 0 and kazu < maeTai
		maeTai = kazu
		awaseru()
		if hetta then
			nokoriScale.Scale = NOKORI_TAI_BAI
			TweenService:Create(nokoriScale, TweenInfo.new(NOKORI_TAI_BYO, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end
	end)
	-- 言語が変わったら、出したままの目標の行の文を引き直す（#392）
	GengoKanri.onKawatta(awaseru)
	task.spawn(function()
		while true do
			awaseru()
			task.wait(MIRU)
		end
	end)
	-- 残りの秒は、目標の行を確かめ直す間隔より細かく書き直す（1 秒ごとに揃って減って見えるように。#473）
	task.spawn(function()
		while true do
			nokoriKaku()
			task.wait(NOKORI_MIRU)
		end
	end)
end

return MokuhyoGyoController
