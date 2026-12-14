--!strict
-- 画面の上部の会話の枠。戦闘中の台詞（SerifuController）と、戦闘画面のまま流す勝利の会話（Dialogue の上部の形）が同じ枠を使い、
-- 顔グラフィック・話者の名前・本文を並べる（#125・#126 の PM判断 2026-11-10 18:03。本人「白い枠のところに大きく出してほしい。
-- 左下の会話の枠は廃止」）。入力を受け取らない表示だけなので、出している間も操作・カメラ・HUD はそのまま。
--
-- - 置き場所と文字と顔の大きさは ReplicatedStorage.Shared.KaiwaWaku が、今の画面の部品の位置から決める。PC は
--   TouchLayout.pcScreensOf の上部の戦況とミニマップ、タッチの配置は Ui.touchLayout の placement の倍率を掛けた上部の戦況・
--   ミニマップ・左上の撃破数と秘計の枚（持ち込んだ数だけ）。値は Config.luau の KaiwaWaku 節
-- - 文字は戦闘の画面の倍率で縮めない（スマホでも本文は MojiMin 以上）。長い文は折り返して枠を下へ伸ばし、高さの上限を超える
--   ときだけ文字を MojiMin まで小さくする
-- - 出している枠の範囲を Ui.setKaiwaWaku に知らせる（同じ場所に出る秘計の知らせと拠点の固定札が、その間だけ下へ寄る）。
--   複数の枠を同時に出しているときは、後から出したほうの範囲
-- - 話者の名前は本文と同じ大きさで1行に出し、本文の幅に入らない長い名前だけを小さくする（下限は Config の NamaeMin。それでも
--   入らなければ2行に折り返す。KaiwaWaku.namaeAwaseOf。本文は小さくしない）
-- - スマホの小さい画面のタッチの配置（Ui.isSumaho で、タッチの配置を出している間）の上部の枠は、右上（上部の戦況の帯の右・ミニマップの上。
--   上端はトップバーの空きの中）へ小さく置く（#125・#126 の PM判断 2026-11-12 17:21。KaiwaWaku の sumahoOf。戦闘中の台詞は
--   2026-11-29 から下の足元の帯に出し、2026-11-30 から勝利の会話と幅 700 未満の画面も足元の帯なので、タッチで遊んでいる間はこの枠を使わない）。枠の高さは名前の行と
--   本文 SumahoGyo 行で固定し、収まらない文は自然な区切りで分けて（ReplicatedStorage.Shared.KaiwaBunkatsu）順に出す。文字は
--   MojiMin のまま縮めず、文は削らない。勝利の会話の間はタッチの配置を出していない（決着のフェーズ）ので、スマホでタッチで遊んで
--   いる人（右上にスキップのボタン）には同じ小さい枠を戦況の帯の下・スキップの左へ置く。スマホにゲームパッドをつないだ間・PC・
--   タブレットは今までの置き方
-- - 分けた文の送りは、戦闘中の台詞は matsu（出しておく秒数を部分の文字の数で分け、読める下限まで延ばす）、勝利の会話は
--   Dialogue が jikanOf と susumeru で進める（台本の秒数は変えない）。画面の配置が変わったら okinaosu で分け直し、出していた
--   部分の先頭の文字がある部分から続ける（最初へ戻さない）。dasu と kesu で世代（sedai）が進み、前の文の送りは枠に触らない
-- - 足元の帯（#182 の PM判断 2026-11-28。本人「会話が目に付く場所になく、展開がわかりにくい」）。new(true) で作った枠
--   （戦闘中の台詞）は、上部の枠でなく、自キャラの足元（左下の体力の枠の行のすぐ上・画面の中央）の横長の帯に出す。
--   置き場所と大きさは ReplicatedStorage.Shared.KaiwaObi、値は Config.luau の KaiwaObi 節。顔・
--   話者の名前・本文を横に並べて中央へ寄せ、地は左右へ薄れ、上の縁に細い金属の線を引く（四角い縁は出さない）。話者の名前は
--   軍の色（味方は青、敵は赤。dasu の gun。分からない話者は今までの色）。本文は GyoMax 行までで、超える文は KaiwaBunkatsu で
--   分けて順に出す。帯は上部の部品と重ならないので、Ui.setKaiwaWaku には知らせない（知らせ・固定札・墨帯は寄らない）。
--   タッチの配置（スマホ・タブレット）も PC と同じ決まりで同じ帯に出す（#182 の PM判断 2026-11-29 17:15。本人「スマホと
--   タブレット表示時、会話と情報が右上とかにでたりしてる。下の真ん中中央に統一したい」「パソコンと同じ配置でいいからね」。
--   材料は KaiwaObi.touchInputOf。サムスティック・操作ボタン・秘計の枚に重なっても、位置と大きさを変えない）。
--   勝利の会話（Dialogue）も同じ帯に出す（本人 2026-11-30「撃破したとき、右上にも中央下にも情報がでる」「中央下に統一して
--   ほしい」。タッチの配置の幅 700 未満の画面も、帯の幅を下限まで広げて同じ帯。KaiwaObi.okibaOf）。
--   帯にできない狭い画面（PC の、右下の部品をよけると幅が足りない窓）だけ、今までの上部の枠
-- - 左下の立ち絵と細い帯（#515）。new(true, true) で作った枠（戦闘中の台詞・勝利の会話 #542）は、PC・タブレットで左下の大きな立ち絵
--   （mado.tachie。panel の奥）と、その右下に重なる細い帯に「名前「本文」」を出す。置き場所は ReplicatedStorage.Shared.KaiwaTachie、
--   値は Config.luau の KaiwaTachie 節。スマホと細い帯を置けない画面は足元の中央の帯（さらに置けなければ上部の枠）
-- - 確かめる用に、枠（Panel）の Attribute に Moji（本文の文字の大きさ）・Kao（顔の一辺。出していなければ 0）・Gyo（本文の高さ）・
--   Shita（左上の部品の下へ回したか）・Namae（名前の文字の大きさ）・NamaeOri（名前を2行に折り返したか）・Basho（置き場所。Moto・
--   Ue・Yoko・足元の帯は Ashimoto）・Bubun（分けた数）・Ban（出している部分の番号）・Topbar（Roblox のトップバーの実際の高さ・使ってよい横の左端と右端。
--   Vector3）・Sugata（見た目。足元の帯は Ashimoto、上部の枠は Waku）を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local KaiwaBunkatsu = require(ReplicatedStorage.Shared.KaiwaBunkatsu)
local KaiwaObi = require(ReplicatedStorage.Shared.KaiwaObi)
local KaiwaTachie = require(ReplicatedStorage.Shared.KaiwaTachie)
local KaiwaWaku = require(ReplicatedStorage.Shared.KaiwaWaku)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local HudIsho = require(script.Parent.HudIsho)
local KaoSakiyomi = require(script.Parent.KaoSakiyomi)
local Ui = require(script.Parent.Ui)

local KaiwaMado = {}

-- 顔の枠の黒い地の透け具合（画像を読み終えるまでは出さない。KaoSakiyomi.ji）
local KAO_JI_TOMEI = 0.5
-- 本文の書体。戦場の上でも読めるよう太い書体にする
local HONBUN_FONT = Ui.Font.Bold
-- 名前の書体と、測った幅に足す余裕（ピクセル。測り方の端数で名前の右端が切れないように）
local NAMAE_FONT = Ui.Font.Heavy
local NAMAE_YOYU = 2
-- 文字を小さくして収めるときの刻み
local MOJI_KIZAMI = 2
-- 折り返しの測り方の端数で最後の行が切れないよう、本文の高さに足す余裕（ピクセル）
local TAKASA_YOYU = 2
-- 行数を数えるときの、1行の高さの端数の許し（ピクセル）
local GYO_YURUSHI = 0.5
-- 足元の帯の話者の名前の色（味方は青、敵は赤。見本の色。暗い地の上で読める明るさ）
local OBI_NAMAE_IRO: { [string]: Color3 } = {
	Mikatagun = Color3.fromRGB(143, 186, 255),
	Tekigun = Color3.fromRGB(255, 147, 138),
}
-- 細い帯（#515）の名前と本文の影の透明度
local HONBUN_KAGE = 0.35
-- 足元の帯の本文の幅に足す余裕（ピクセル。測り方の端数で 1 行の文が折り返されないように）
local OBI_HABA_YOYU = 4

-- 今出している文（置き直しと、分けた文の送りに使う）
type Ima = {
	speaker: string,
	name: string,
	hyojo: RemoteSchema.Hyojo,
	line: string,
	sukippu: boolean,
	-- 話者の軍（足元の帯の名前の色。分からなければ nil）
	gun: string?,
}

export type Mado = {
	panel: Frame,
	face: ImageLabel,
	name: TextLabel,
	text: TextLabel,
	-- 今出している範囲（出していなければ nil）
	rect: KaiwaWaku.Rect?,
	-- 今出している文（出していなければ nil）と、枠に収まるよう分けた部分と、出している部分の番号
	ima: Ima?,
	bubun: { string },
	ban: number,
	-- dasu と kesu のたびに進む番号（前の文の送りが、次の文の枠に触らないように）
	sedai: number,
	-- 足元の帯に出す枠か（new で決める）と、今、足元の帯として出しているか
	ashimoto: boolean,
	obi: boolean,
	-- 足元の帯の地の薄れと、上の縁の線
	usure: UIGradient,
	sen: Frame,
	-- 左下の立ち絵と細い帯に出す枠か（new で決める。戦闘中の台詞。#515）と、その立ち絵（panel の兄弟で、帯より奥。呼ぶ側が
	-- panel と同じ親に入れる）。今、立ち絵と細い帯として出しているか
	tachieMode: boolean,
	tachie: ImageLabel,
	hosoi: boolean,
	-- 細い帯にする前の見た目（ほかの姿へ戻すときに使う）
	moto: { iro: Color3, kado: UDim?, fuchiIro: Color3?, fuchiTomei: number?, fuchiFuto: number?, honbunIro: Color3 },
}

-- 出している枠（後から出したものが後ろ）
local dashiteiru: { Mado } = {}

-- 足元の帯は上部の部品と重ならないので、上部の枠として知らせない。
-- タッチの配置で上部の枠を出していない間は、戦況の帯の下の今の目標の 1 行（Ui.mokuhyoGyoRect）を枠の代わりに知らせる
-- （同じ場所に出る知らせの並びと固定札が、行に重ならないよう下へ寄る。#182 の PM判断 2026-11-28）
local function shiraseru()
	local saigo = dashiteiru[#dashiteiru]
	local rect = if saigo and not saigo.obi then saigo.rect else nil
	if not rect and Ui.touchLayout().active then
		rect = Ui.mokuhyoGyoRect()
	end
	Ui.setKaiwaWaku(rect)
end
Ui.onMokuhyoGyoChanged(shiraseru)
Ui.onTouchLayoutChanged(function()
	shiraseru()
end)

-- 左右へ薄れる透明度（hashi は薄れる部分の幅の割合）
local function usureOf(hashi: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(hashi, 0),
		NumberSequenceKeypoint.new(1 - hashi, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- 枠を作る（親は呼ぶ側が決める。作ったときは隠れている）。ashimoto が true の枠は足元の帯に出す。tachie も true の枠は、
-- 左下の大きな立ち絵と細い帯に出す（#515。立ち絵の ImageLabel は mado.tachie で、呼ぶ側が panel と同じ親に入れる）
function KaiwaMado.new(ashimoto: boolean?, tachie: boolean?): Mado
	local face = Ui.create("ImageLabel", {
		Name = "Face",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = KAO_JI_TOMEI,
	}, {
		Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Shirase.Corner) }),
	})
	local name = Ui.text({
		Name = "SpeakerName",
		Font = NAMAE_FONT,
		TextColor3 = Ui.Color.Accent,
	})
	local text = Ui.text({
		Name = "Line",
		Font = HONBUN_FONT,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local usure = Ui.create("UIGradient", {
		Name = "Usure",
		Enabled = false,
		Transparency = usureOf(Config.KaiwaObi.HashiWariai),
	}) :: UIGradient
	local sen = Ui.create("Frame", {
		Name = "Sen",
		BackgroundColor3 = HudIsho.Color.Kinzoku,
		BackgroundTransparency = Config.KaiwaObi.SenTomei,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		Visible = false,
	}, {
		Ui.create("UIGradient", { Transparency = usureOf(Config.KaiwaObi.HashiWariai * 1.6) }),
	}) :: Frame
	local panel = HudIsho.shirase({
		Name = "Panel",
		BackgroundTransparency = Config.KaiwaWaku.JiTomei,
		Visible = false,
	}, { usure, sen, face, name, text })
	-- 立ち絵は絵だけ（入力を受け取らない）。下の UsureWariai を透明へ薄れさせる。帯（panel）より奥
	local tachieE = Ui.create("ImageLabel", {
		Name = "Tachie",
		Active = false,
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 0,
		Visible = false,
	}, {
		Ui.create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1 - Config.KaiwaTachie.UsureWariai, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	}) :: ImageLabel
	local fuchi = panel:FindFirstChild("Fuchi")
	local kado = panel:FindFirstChildOfClass("UICorner")
	local moto = {
		iro = panel.BackgroundColor3,
		kado = if kado then kado.CornerRadius else nil,
		fuchiIro = if fuchi and fuchi:IsA("UIStroke") then fuchi.Color else nil,
		fuchiTomei = if fuchi and fuchi:IsA("UIStroke") then fuchi.Transparency else nil,
		fuchiFuto = if fuchi and fuchi:IsA("UIStroke") then fuchi.Thickness else nil,
		honbunIro = text.TextColor3,
	}
	return {
		panel = panel,
		face = face :: ImageLabel,
		name = name,
		text = text,
		rect = nil,
		ima = nil,
		bubun = {},
		ban = 1,
		sedai = 0,
		ashimoto = ashimoto == true,
		obi = false,
		usure = usure,
		sen = sen,
		tachieMode = ashimoto == true and tachie == true,
		tachie = tachieE,
		hosoi = false,
		moto = moto,
	}
end

local function scaled(r: TouchLayout.Rect, s: number): KaiwaWaku.Rect
	return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
end

-- 戦況の帯のすぐ下に今の目標の 1 行を出している間は、その高さだけ帯を下へ延ばして見る（枠を行に重ねない。#182）
local function gyoTasu(jokyo: KaiwaWaku.Rect): KaiwaWaku.Rect
	local gyo = Ui.mokuhyoGyo()
	if gyo <= 0 then
		return jokyo
	end
	return { x = jokyo.x, y = jokyo.y, width = jokyo.width, height = jokyo.height + gyo }
end

-- Roblox のトップバーの空き（安全な範囲の座標として読む。右端は配置に使う画面の幅 width まで）。
-- ノッチのある端末で GuiService.TopbarInset の横の値が安全な範囲の左端からの値かは、実機で測っていない
local function topbarOf(width: number): { height: number, left: number, right: number }
	local bar = Ui.topbar()
	return { height = bar.height, left = bar.left, right = math.min(bar.right, width) }
end

-- 今の画面の、置き場所を決める材料。sukippu は右上のスキップのボタンを出している間か（勝利の会話）
local function inputOf(sukippu: boolean): KaiwaWaku.Input
	local player = Players.LocalPlayer
	local hikeiCount = #Hikei.decodeList(player:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local layout = Ui.touchLayout()
	local placement = layout.placement
	local migiue: KaiwaWaku.Rect? = nil
	if sukippu and Ui.isTouchInput() then
		local size = Ui.safeAreaSize()
		migiue = SmallScreen.skipOf(size.X, size.Y)
	end
	if layout.active and placement then
		local s = placement.scale
		local screens = TouchLayout.screensOf(placement.width, placement.height, nil, s)
		-- 中にいる拠点の固定札（スマホの右上の枠は、右上に置いた固定札に重ねない）
		local fuda = placement.koteiFuda
		-- 左上の撃破数と、その下の秘計の枚（持ち込んだ数だけ）
		local hidari = screens.Gekihasu
		local migi = hidari.x + hidari.width
		local shita = hidari.y + hidari.height
		for slot = 1, math.min(hikeiCount, #placement.hikei) do
			local mai = placement.hikei[slot]
			migi = math.max(migi, mai.x + mai.width)
			shita = math.max(shita, mai.y + mai.height)
		end
		return {
			width = placement.width * s,
			height = placement.height * s,
			jokyo = gyoTasu(scaled(screens.BattleStatus, s)),
			minimap = scaled(screens.Minimap, s),
			hidariue = scaled({ x = hidari.x, y = hidari.y, width = migi - hidari.x, height = shita - hidari.y }, s),
			migiue = migiue,
			hashi = HudKankaku.Hashi * s,
			-- スマホの小さい画面は右上へ小さく置く。トップバーの空きは、配置に使う画面の幅（窓口の SetScreenSize の仮の大きさ）まで
			sumaho = Ui.isSumaho(),
			topbar = topbarOf(placement.width * s),
			yokeru = if fuda then { scaled(fuda, s) } else nil,
		}
	end
	-- 勝利の会話の間（決着のフェーズ）はタッチの配置を出していないので、スマホでタッチで遊んでいる人（右上にスキップのボタン）
	-- には、ここでスマホの小さい枠にする。スマホかはフェーズで変わらない（Ui.isSumaho）。このときの画面の大きさは、スキップの
	-- ボタン（SkipController と上の migiue）と同じ Ui.safeAreaSize にそろえる（#125。前はここだけ実際の窓の大きさで、窓口の
	-- SetScreenSize の間はスキップのボタンと違う大きさで枠を決めた。Studio の 1179×761 の窓で、844×332 の 287×76 でなく
	-- 400×106 になった原因。仮の大きさが無ければ同じ値）
	local sumahoSukippu = migiue ~= nil and Ui.isSumaho()
	local size = if sumahoSukippu then Ui.safeAreaSize() else Ui.realSafeAreaSize()
	local screens = TouchLayout.pcScreensOf(size.X, size.Y, hikeiCount, Ui.topbar())
	return {
		width = size.X,
		height = size.Y,
		jokyo = gyoTasu(screens.BattleStatus),
		minimap = screens.Minimap,
		hidariue = nil,
		migiue = migiue,
		hashi = HudKankaku.Hashi,
		-- スマホの小さい枠は、戦況の帯の下・スキップの左（右上はスキップのボタンがあるので使わない）。
		-- スマホにゲームパッドをつないだ間はスキップのボタンを出さないので、今までの置き方
		sumaho = sumahoSukippu,
	}
end

-- 文字の大きさ size で1行に出した名前の幅
local function namaeHabaOf(text: string, size: number): number
	return TextService:GetTextSize(text, size, NAMAE_FONT, Vector2.new(8192, 8192)).X + NAMAE_YOYU
end

-- 部分 ban の文を本文に出す（全部見える状態）
local function bubunDasu(mado: Mado, ban: number)
	mado.ban = math.clamp(ban, 1, math.max(#mado.bubun, 1))
	mado.text.MaxVisibleGraphemes = -1
	mado.text.Text = mado.bubun[mado.ban] or ""
	mado.panel:SetAttribute("Bubun", #mado.bubun)
	mado.panel:SetAttribute("Ban", mado.ban)
end

-- 今の画面の、足元の帯の置き場所を決める材料。タッチの配置を出している間は、その配置の実際の画面と左下の体力の枠
-- （KaiwaObi.touchInputOf。よける部品は無い）。出していない画面（PC）は、実際の窓と右下の部品。
-- タッチで遊んでいる人は、操作ボタンを出していない間（決着の演出の勝利の会話）も、戦闘中と同じタッチの配置で決める
-- （Ui.touchHaichi。PC の置き方で決めると、スマホは右下の部品をよけて幅が足りず、上部の枠＝右上に出る）
-- 端末の種類（立ち絵の置き方を使うかは KaiwaTachie.okibaOf が Config.KaiwaTachie.Tsukau で決める。#518）
local function tanmatsuOf(): KaiwaObi.Tanmatsu
	if Ui.isSumaho() then
		return "Sumaho"
	elseif Ui.isTablet() then
		return "Tablet"
	end
	return "Pc"
end

local function obiInputOf(): KaiwaObi.Input
	local placement = Ui.touchHaichi()
	if placement then
		local input = KaiwaObi.touchInputOf(placement, Ui.hudLift())
		input.tanmatsu = tanmatsuOf()
		return input
	end
	local hikeiCount = #Hikei.decodeList(Players.LocalPlayer:GetAttribute(Hikei.MOCHIKOMI_ATTRIBUTE))
	local size = Ui.realSafeAreaSize()
	local screens = TouchLayout.pcScreensOf(size.X, size.Y, hikeiCount, Ui.topbar())
	local yokeru: { KaiwaObi.Rect } = {}
	for _, name in { "Hikei", "Gekihasu" } do
		if screens[name] then
			table.insert(yokeru, screens[name])
		end
	end
	return {
		width = size.X,
		height = size.Y,
		tairyoku = screens.Status,
		yokeru = yokeru,
		lift = Ui.hudLift(),
		tanmatsu = tanmatsuOf(),
	}
end

-- 今の画面の、足元の帯の置き場所。帯にできない狭い画面は nil。PC もタッチの配置も同じ決まり（KaiwaObi.okibaOf）
local function obiOf(): KaiwaObi.Obi?
	local input = obiInputOf()
	-- 既定の戦闘のカメラで自キャラの足元が映る高さ（見込み。3D はトップバーの下も描くので、安全な範囲の座標へ直す）。
	-- 帯が足元に掛かるなら、幅を変えずに下げられる窓だけ下げる（#182 の PM判断 2026-11-29。KaiwaObi.okibaOf）
	local ue = Ui.topbar().height
	input.ashi = KaiwaObi.ashiOf(input.height + ue) - ue
	return KaiwaObi.okibaOf(input)
end

-- 知らせの並び（HikeiNoticeController）を足元に積むときの下端。帯を出している間は帯の上、出していなければ帯の下端の位置
-- （2026-11-29 からは「帯は 1 本・1 つずつ」で、知らせはふだん帯を出していない間だけ出る。ObiKanri。帯の上に積むのは、
-- 台詞が知らせの消えるのを待ちきれずに出たときだけ）
-- 2 つ目の値は並びの横の中央（帯の中央）。#515 から戦闘中の台詞は左下の立ち絵の右の細い帯なので、知らせもその帯の上
-- （顔の右）に積む。帯を出していなければ細い帯の場所、細い帯を置けない画面は今までの足元の帯の場所（中央は nil＝画面の中央）
Ui.setObiShiraseProvider(function(): (number?, number?)
	-- 帯にできない狭い画面は、出している枠の様子によらず nil（今までの右上。画面の大きさが変わる前に出した帯の位置を
	-- 持ったままの枠があっても、足元に積まない。タッチの配置の幅の狭いスマホで、右上の並びの下端に知らせが寄った。#182）
	local input = obiInputOf()
	local hosoi = KaiwaTachie.okibaOf(input, "Tachie")
	local obi = if hosoi then nil else obiOf()
	if not hosoi and not obi then
		return nil
	end
	for i = #dashiteiru, 1, -1 do
		local mado = dashiteiru[i]
		local rect = mado.rect
		if mado.obi and rect then
			return rect.y - Config.KaiwaObi.ShiraseAida, if mado.hosoi then rect.x + rect.width / 2 else nil
		end
	end
	if hosoi then
		return hosoi.shita, hosoi.x + hosoi.width / 2
	end
	return if obi then obi.shita else nil, nil
end)

-- 枠の見た目を、足元の帯（obi が true）か上部の枠にする。hosoi も true なら左下の立ち絵の右の細い帯（#515）。
-- 帯は四角い縁を出さず、地を左右へ薄れさせて上の縁に細い線を引き、話者の名前を軍の色 gun にする。
-- 細い帯は一様な半透明の地に 1px の明るい縁、角を少し丸め、本文は白に濃い影（Config の KaiwaTachie 節）
local function sugata(mado: Mado, obi: boolean, gun: string?, hosoi: boolean?)
	local t = Config.KaiwaTachie
	local h = obi and hosoi == true
	mado.obi = obi
	mado.hosoi = h
	mado.usure.Enabled = obi and not h
	mado.sen.Visible = obi and not h
	if not h then
		mado.tachie.Visible = false
	end
	local fuchi = mado.panel:FindFirstChild("Fuchi")
	if fuchi and fuchi:IsA("UIStroke") then
		fuchi.Enabled = not obi or h
		fuchi.Color = if h then rgb(t.FuchiIro) else mado.moto.fuchiIro or fuchi.Color
		fuchi.Transparency = if h then t.FuchiTomei else mado.moto.fuchiTomei or fuchi.Transparency
		fuchi.Thickness = if h then 1 else mado.moto.fuchiFuto or fuchi.Thickness
		local iro = fuchi:FindFirstChildOfClass("UIGradient")
		if iro then
			iro.Enabled = not h
		end
	end
	local kado = mado.panel:FindFirstChildOfClass("UICorner")
	if kado then
		kado.CornerRadius = if h then UDim.new(0, t.Kado) else mado.moto.kado or kado.CornerRadius
	end
	mado.panel.BackgroundColor3 = if h then rgb(t.JiIro) else mado.moto.iro
	mado.panel.BackgroundTransparency = if h
		then t.JiTomei
		elseif obi then Config.KaiwaObi.JiTomei
		else Config.KaiwaWaku.JiTomei
	mado.text.TextYAlignment = if obi then Enum.TextYAlignment.Center else Enum.TextYAlignment.Top
	mado.text.TextColor3 = if h then rgb(t.HonbunIro) else mado.moto.honbunIro
	mado.text.TextStrokeColor3 = Color3.new(0, 0, 0)
	mado.text.TextStrokeTransparency = if h then HONBUN_KAGE else 1
	local namaeIro = if h
			and gun
			and t.NamaeIro[gun]
		then rgb(t.NamaeIro[gun])
		elseif obi and gun then OBI_NAMAE_IRO[gun]
		else nil
	mado.name.TextColor3 = namaeIro or Ui.Color.Accent
	mado.name.TextStrokeColor3 = Color3.new(0, 0, 0)
	mado.name.TextStrokeTransparency = if h then HONBUN_KAGE else 1
	mado.panel:SetAttribute("Sugata", if h then "Tachie" elseif obi then "Ashimoto" else "Waku")
end

-- 出している枠の並びの末尾へ入れて、範囲を知らせる
local function narabeNaosu(mado: Mado)
	local index = table.find(dashiteiru, mado)
	if index then
		table.remove(dashiteiru, index)
	end
	table.insert(dashiteiru, mado)
	shiraseru()
	Ui.fireObiShiraseChanged()
end

-- 今の文を足元の帯 obi に置く。本文は GyoMax 行までで、超える文は分け、moji0 文字目のある部分を出す。
-- 帯の大きさは分けた部分のいちばん広い幅・いちばん高い行数に合わせ、部分を送っても動かさない
local function okuObi(mado: Mado, ima: Ima, moji0: number, obi: KaiwaObi.Obi)
	local image = KaoGraphic.imageOf(ima.speaker, ima.hyojo)
	local kaoAri = image ~= nil
	local namaeHaba = TextService:GetTextSize(ima.name, obi.namae, NAMAE_FONT, Vector2.new(8192, 8192)).X + NAMAE_YOYU
	local habaMax = KaiwaObi.honbunMaxOf(obi, kaoAri, namaeHaba)
	local ichigyo = TextService:GetTextSize("あ", obi.moji, HONBUN_FONT, Vector2.new(8192, 8192)).Y
	local function hakaru(bun: string): Vector2
		return TextService:GetTextSize(bun, obi.moji, HONBUN_FONT, Vector2.new(habaMax, math.huge))
	end
	local bubun = KaiwaBunkatsu.wakeru(ima.line, function(bun: string): boolean
		return hakaru(bun).Y <= ichigyo * obi.gyoMax + GYO_YURUSHI
	end)
	local honbunHaba = 0
	local honbun = ichigyo
	for _, bun in bubun do
		local bounds = hakaru(bun)
		honbunHaba = math.max(honbunHaba, bounds.X)
		honbun = math.max(honbun, bounds.Y)
	end
	honbunHaba = math.min(honbunHaba + OBI_HABA_YOYU, habaMax)
	local takasa = KaiwaObi.takasaOf(obi, honbun)
	local narabi = KaiwaObi.narabiOf(obi, kaoAri, namaeHaba, honbunHaba, takasa)
	local rect = KaiwaObi.rectOf(obi, takasa)
	sugata(mado, true, ima.gun)
	mado.face.Visible = kaoAri
	mado.face.Image = if kaoAri then image or "" else ""
	KaoSakiyomi.ji(mado.face, KAO_JI_TOMEI)
	mado.face.Position = UDim2.fromOffset(narabi.kaoX, narabi.kaoY)
	mado.face.Size = UDim2.fromOffset(obi.kao, obi.kao)
	mado.name.Text = ima.name
	mado.name.TextSize = obi.namae
	mado.name.TextWrapped = false
	mado.name.Position = UDim2.fromOffset(narabi.namaeX, 0)
	mado.name.Size = UDim2.fromOffset(namaeHaba, takasa)
	mado.text.TextSize = obi.moji
	mado.bubun = bubun
	bubunDasu(mado, KaiwaBunkatsu.banOf(bubun, moji0))
	mado.text.Position = UDim2.fromOffset(narabi.honbunX, 0)
	mado.text.Size = UDim2.fromOffset(honbunHaba, takasa)
	mado.panel.AnchorPoint = Vector2.zero
	mado.panel.Position = UDim2.fromOffset(rect.x, rect.y)
	mado.panel.Size = UDim2.fromOffset(rect.width, rect.height)
	mado.panel:SetAttribute("Moji", obi.moji)
	mado.panel:SetAttribute("Kao", if kaoAri then obi.kao else 0)
	mado.panel:SetAttribute("Gyo", honbun)
	mado.panel:SetAttribute("Shita", false)
	mado.panel:SetAttribute("Namae", obi.namae)
	mado.panel:SetAttribute("NamaeOri", false)
	mado.panel:SetAttribute("Basho", "Ashimoto")
	-- 確認用。足元をよけて下げた高さと、いちばん高い帯が見込みの足元に掛かったまま残る高さ（KaiwaObi.okibaOf）
	mado.panel:SetAttribute("ObiSageta", obi.sageta)
	mado.panel:SetAttribute("AshiKakari", obi.ashiKakari)
	mado.panel.Visible = true
	mado.rect = rect
	narabeNaosu(mado)
end

-- 話者の顔の種類（立ち絵の登録があれば立ち絵、無ければ今の四角い顔、それも無ければ無し）と、その画像
local function kaoShuruiOf(ima: Ima): (KaiwaTachie.Kao, string?)
	local tachie = KaoGraphic.tachieOf(ima.speaker)
	if tachie then
		return "Tachie", `rbxassetid://{tachie}`
	end
	local image = KaoGraphic.imageOf(ima.speaker, ima.hyojo)
	if image then
		return "Kao", image
	end
	return "Nashi", nil
end

-- 今の文を、左下の立ち絵と細い帯 okiba に置く（#515）。名前と本文は帯の中に 1 行で「名前「本文」」。本文は GyoMax 行までで、
-- 超える文は分け、moji0 文字目のある部分を出す。帯の高さは分けた部分のいちばん高い行数に合わせ、部分を送っても動かさない
local function okuTachie(mado: Mado, ima: Ima, moji0: number, okiba: KaiwaTachie.Okiba, image: string?)
	local namaeHaba = TextService:GetTextSize(ima.name, okiba.namae, NAMAE_FONT, Vector2.new(8192, 8192)).X + NAMAE_YOYU
	local habaMax = KaiwaTachie.honbunMaxOf(okiba, namaeHaba)
	local ichigyo = TextService:GetTextSize("あ", okiba.moji, HONBUN_FONT, Vector2.new(8192, 8192)).Y
	local function hakaru(bun: string): Vector2
		return TextService:GetTextSize(bun, okiba.moji, HONBUN_FONT, Vector2.new(habaMax, math.huge))
	end
	-- かぎかっこは日本語のときだけ
	local zenbun = if Moji.gengo() == "ja" then `「{ima.line}」` else ima.line
	local bubun = KaiwaBunkatsu.wakeru(zenbun, function(bun: string): boolean
		return hakaru(bun).Y <= ichigyo * okiba.gyoMax + GYO_YURUSHI
	end)
	local honbun = ichigyo
	for _, bun in bubun do
		honbun = math.max(honbun, hakaru(bun).Y)
	end
	local takasa = KaiwaTachie.takasaOf(okiba, honbun)
	local narabi = KaiwaTachie.narabiOf(okiba, namaeHaba)
	local rect = { x = okiba.x, y = okiba.shita - takasa, width = okiba.width, height = takasa }
	local honbunY = math.floor((takasa - honbun) / 2)
	sugata(mado, true, ima.gun, true)
	local tachieAri = okiba.tachie > 0 and image ~= nil
	mado.tachie.Image = if tachieAri then image or "" else ""
	mado.tachie.Position = UDim2.fromOffset(okiba.tachieX, okiba.tachieShita - okiba.tachie)
	mado.tachie.Size = UDim2.fromOffset(okiba.tachie, okiba.tachie)
	mado.tachie.Visible = tachieAri
	local kaoAri = okiba.kao > 0 and image ~= nil
	mado.face.Visible = kaoAri
	mado.face.Image = if kaoAri then image or "" else ""
	KaoSakiyomi.ji(mado.face, KAO_JI_TOMEI)
	mado.face.Position = UDim2.fromOffset(narabi.kaoX, math.floor((takasa - okiba.kao) / 2))
	mado.face.Size = UDim2.fromOffset(okiba.kao, okiba.kao)
	mado.name.Text = ima.name
	mado.name.TextSize = okiba.namae
	mado.name.TextWrapped = false
	mado.name.Position = UDim2.fromOffset(narabi.namaeX, honbunY)
	mado.name.Size = UDim2.fromOffset(namaeHaba, ichigyo)
	mado.text.TextSize = okiba.moji
	mado.text.TextYAlignment = Enum.TextYAlignment.Top
	mado.bubun = bubun
	bubunDasu(mado, KaiwaBunkatsu.banOf(bubun, moji0))
	mado.text.Position = UDim2.fromOffset(narabi.honbunX, honbunY)
	mado.text.Size = UDim2.fromOffset(habaMax, honbun + TAKASA_YOYU)
	mado.panel.AnchorPoint = Vector2.zero
	mado.panel.Position = UDim2.fromOffset(rect.x, rect.y)
	mado.panel.Size = UDim2.fromOffset(rect.width, rect.height)
	mado.panel:SetAttribute("Moji", okiba.moji)
	mado.panel:SetAttribute("Kao", if kaoAri then okiba.kao else 0)
	mado.panel:SetAttribute("Tachie", if tachieAri then okiba.tachie else 0)
	mado.panel:SetAttribute("Gyo", honbun)
	mado.panel:SetAttribute("Shita", false)
	mado.panel:SetAttribute("Namae", okiba.namae)
	mado.panel:SetAttribute("NamaeOri", false)
	mado.panel:SetAttribute("Basho", "Tachie")
	mado.panel.Visible = true
	mado.rect = rect
	narabeNaosu(mado)
end

-- 今の文（mado.ima）を、今の画面の置き場所に置く。行数の上限のある枠（スマホの小さい枠）は文を分け、moji 文字目（文の先頭から。
-- 空白は数えない）のある部分を出す
local function oku(mado: Mado, ima: Ima, moji0: number)
	if mado.ashimoto then
		-- 戦闘中の台詞は左下の立ち絵と細い帯（#515）。置けない画面だけ今までの足元の帯
		if mado.tachieMode then
			local kao, image = kaoShuruiOf(ima)
			local okiba = KaiwaTachie.okibaOf(obiInputOf(), kao)
			if okiba then
				okuTachie(mado, ima, moji0, okiba, image)
				return
			end
		end
		local obi = obiOf()
		if obi then
			okuObi(mado, ima, moji0, obi)
			return
		end
	end
	sugata(mado, false, ima.gun)
	local image = KaoGraphic.imageOf(ima.speaker, ima.hyojo)
	local kihon = KaiwaWaku.kihonOf(inputOf(ima.sukippu))
	local kaoAri = image ~= nil and not kihon.kaoNashi
	local waku = KaiwaWaku.namaeAwaseOf(kihon, ima.name, kaoAri, namaeHabaOf)
	local hidari = KaiwaWaku.honbunHidariOf(waku, kaoAri)
	local haba = KaiwaWaku.honbunHabaOf(waku, kaoAri)
	local moji = waku.moji
	local honbun: number
	local takasa: number
	local bubun: { string }
	local gyoMax = waku.gyoMax
	if gyoMax then
		-- 枠の高さは変えず、収まらない文は分ける（文字は小さくしない）
		local ichigyo = TextService:GetTextSize("あ", moji, HONBUN_FONT, Vector2.new(8192, 8192)).Y
		honbun = math.max(KaiwaWaku.honbunTakasaOf(waku, moji) or 0, ichigyo * gyoMax)
		takasa = KaiwaWaku.takasaOf(waku, honbun, moji, kaoAri)
		bubun = KaiwaBunkatsu.wakeru(ima.line, function(bun: string): boolean
			local bounds = TextService:GetTextSize(bun, moji, HONBUN_FONT, Vector2.new(haba, math.huge))
			return bounds.Y <= ichigyo * gyoMax + GYO_YURUSHI
		end)
	else
		-- 高さの上限を超える長い文だけ、文字を下限まで小さくする
		while true do
			local bounds = TextService:GetTextSize(ima.line, moji, HONBUN_FONT, Vector2.new(haba, math.huge))
			honbun = bounds.Y + TAKASA_YOYU
			takasa = KaiwaWaku.takasaOf(waku, honbun, moji, kaoAri)
			if takasa <= waku.takasaMax or moji <= waku.mojiMin then
				break
			end
			moji = math.max(moji - MOJI_KIZAMI, waku.mojiMin)
		end
		bubun = { ima.line }
	end
	local namaeTakasa = KaiwaWaku.namaeTakasaOf(waku)
	mado.face.Visible = kaoAri
	mado.face.Image = if kaoAri then image or "" else ""
	KaoSakiyomi.ji(mado.face, KAO_JI_TOMEI)
	mado.face.Position = UDim2.fromOffset(waku.yohaku, waku.yohaku)
	mado.face.Size = UDim2.fromOffset(waku.kao, waku.kao)
	mado.name.Text = ima.name
	mado.name.TextSize = waku.namae
	mado.name.TextWrapped = waku.namaeOri
	mado.name.Position = UDim2.fromOffset(hidari, waku.yohaku)
	mado.name.Size = UDim2.fromOffset(haba, namaeTakasa)
	mado.text.TextSize = moji
	mado.bubun = bubun
	bubunDasu(mado, KaiwaBunkatsu.banOf(bubun, moji0))
	mado.text.Position = UDim2.fromOffset(hidari, waku.yohaku + namaeTakasa + Config.KaiwaWaku.NamaeAida)
	mado.text.Size =
		UDim2.fromOffset(haba, takasa - waku.yohaku - waku.yohakuShita - namaeTakasa - Config.KaiwaWaku.NamaeAida)
	mado.panel.AnchorPoint = Vector2.zero
	mado.panel.Position = UDim2.fromOffset(waku.x, waku.y)
	mado.panel.Size = UDim2.fromOffset(waku.width, takasa)
	mado.panel:SetAttribute("Moji", moji)
	mado.panel:SetAttribute("Kao", if kaoAri then waku.kao else 0)
	mado.panel:SetAttribute("Gyo", honbun)
	mado.panel:SetAttribute("Shita", waku.shita)
	mado.panel:SetAttribute("Namae", waku.namae)
	mado.panel:SetAttribute("NamaeOri", waku.namaeOri)
	mado.panel:SetAttribute("Basho", waku.basho or "Moto")
	-- 右上（Ue）に置くかを決めた、Roblox のトップバーの実際の値（高さ・使ってよい横の範囲）。実機で枠が切れないかを確かめる用
	local bar = Ui.topbar()
	mado.panel:SetAttribute("Topbar", Vector3.new(bar.height, bar.left, bar.right))
	mado.panel.Visible = true
	mado.rect = KaiwaWaku.rectOf(waku, takasa)
	narabeNaosu(mado)
end

-- 枠に話者（キャラクター ID）・名前・表情・本文を出して置く。sukippu は右上のスキップのボタンを避けるか。
-- gun は話者の軍（足元の帯の名前の色。分からなければ省く）。
-- 本文は全部見える状態で出す（1文字ずつ出すなら、呼んだ後に text の MaxVisibleGraphemes を進める）。
-- 枠に収まらない文（スマホの小さい枠）は分けた最初の部分を出す。続きは matsu か susumeru で出す
function KaiwaMado.dasu(
	mado: Mado,
	speaker: string,
	name: string,
	hyojo: RemoteSchema.Hyojo,
	line: string,
	sukippu: boolean?,
	gun: string?
)
	local ima: Ima =
		{ speaker = speaker, name = name, hyojo = hyojo, line = line, sukippu = sukippu == true, gun = gun }
	mado.sedai += 1
	mado.ima = ima
	oku(mado, ima, 0)
end

-- 出している文を、今の画面の置き場所に置き直す（画面の大きさ・タッチの配置が変わったとき）。分けた文は分け直し、出していた
-- 部分の先頭の文字がある部分から続ける。出していなければ何もしない
function KaiwaMado.okinaosu(mado: Mado)
	local ima = mado.ima
	if ima and mado.rect then
		oku(mado, ima, KaiwaBunkatsu.sentoOf(mado.bubun, mado.ban))
	end
end

-- 分けた部分の数（分けていなければ 1）と、出している部分の番号
function KaiwaMado.bubunOf(mado: Mado): (number, number)
	return math.max(#mado.bubun, 1), mado.ban
end

-- 出している部分の文
function KaiwaMado.bunOf(mado: Mado): string
	return mado.bubun[mado.ban] or ""
end

-- 次の部分を出す（全部見える状態）。最後の部分を出していたら何もせず false
function KaiwaMado.susumeru(mado: Mado): boolean
	if mado.rect == nil or mado.ban >= #mado.bubun then
		return false
	end
	bubunDasu(mado, mado.ban + 1)
	return true
end

-- 文を出しておく秒数 zentai のうち、出している部分を出しておく秒数（文字の数で分ける）。yuka が true なら読める下限まで延ばす
function KaiwaMado.jikanOf(mado: Mado, zentai: number, yuka: boolean?): number
	local jikan = KaiwaBunkatsu.jikanOf(zentai, mado.bubun, yuka)
	return jikan[math.clamp(mado.ban, 1, #jikan)]
end

-- dasu で出した文を zentai 秒出しておく（その間は待つ）。分けた文は、部分ごとの秒数（読める下限まで延ばす）で順に出すので、
-- 合計は zentai より延びることがある。待っている間に次の文を出したか枠を隠したら、枠には触らず、zentai 秒たつまで待って戻る
function KaiwaMado.matsu(mado: Mado, zentai: number)
	local sedai = mado.sedai
	local owari = os.clock() + zentai
	while mado.sedai == sedai do
		task.wait(KaiwaMado.jikanOf(mado, zentai, true))
		if mado.sedai == sedai and not KaiwaMado.susumeru(mado) then
			return
		end
	end
	local nokori = owari - os.clock()
	if nokori > 0 then
		task.wait(nokori)
	end
end

-- 枠を隠す
function KaiwaMado.kesu(mado: Mado)
	mado.panel.Visible = false
	mado.tachie.Visible = false
	mado.rect = nil
	mado.sedai += 1
	mado.ima = nil
	mado.bubun = {}
	mado.ban = 1
	local index = table.find(dashiteiru, mado)
	if index then
		table.remove(dashiteiru, index)
		shiraseru()
		Ui.fireObiShiraseChanged()
	end
end

-- 枠を出しているか
function KaiwaMado.isDashiteiru(mado: Mado): boolean
	return mado.rect ~= nil
end

-- 画面の大きさ・タッチの配置・トップバーの空き・持ち込んだ秘計の数・左下の HUD の上の再出撃の保護の表示の高さ（足元の帯が
-- よける）が変わったとき（置き場所を決め直すとき）に呼ぶ
function KaiwaMado.onHaichiChanged(callback: () -> ()): { RBXScriptConnection }
	return {
		Ui.onHudLiftChanged(function()
			callback()
		end),
		Ui.onMokuhyoGyoChanged(callback),
		Ui.onTouchLayoutChanged(callback),
		Ui.onSafeAreaChanged(callback),
		Ui.onTopbarChanged(callback),
		Players.LocalPlayer:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(callback),
	}
end

return KaiwaMado
