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
-- - 確かめる用に、枠（Panel）の Attribute に Moji（本文の文字の大きさ）・Kao（顔の一辺。出していなければ 0）・Gyo（本文の高さ）・
--   Shita（左上の部品の下へ回したか）・Namae（名前の文字の大きさ）・NamaeOri（名前を2行に折り返したか）を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local HudKankaku = require(ReplicatedStorage.Shared.HudKankaku)
local KaiwaWaku = require(ReplicatedStorage.Shared.KaiwaWaku)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local TouchLayout = require(ReplicatedStorage.Shared.TouchLayout)
local HudIsho = require(script.Parent.HudIsho)
local Ui = require(script.Parent.Ui)

local KaiwaMado = {}

-- 本文の書体。戦場の上でも読めるよう太い書体にする
local HONBUN_FONT = Ui.Font.Bold
-- 名前の書体と、測った幅に足す余裕（ピクセル。測り方の端数で名前の右端が切れないように）
local NAMAE_FONT = Ui.Font.Heavy
local NAMAE_YOYU = 2
-- 文字を小さくして収めるときの刻み
local MOJI_KIZAMI = 2
-- 折り返しの測り方の端数で最後の行が切れないよう、本文の高さに足す余裕（ピクセル）
local TAKASA_YOYU = 2

export type Mado = {
	panel: Frame,
	face: ImageLabel,
	name: TextLabel,
	text: TextLabel,
	-- 今出している範囲（出していなければ nil）
	rect: KaiwaWaku.Rect?,
}

-- 出している枠（後から出したものが後ろ）
local dashiteiru: { Mado } = {}

local function shiraseru()
	local saigo = dashiteiru[#dashiteiru]
	Ui.setKaiwaWaku(if saigo then saigo.rect else nil)
end

-- 枠を作る（親は呼ぶ側が決める。作ったときは隠れている）
function KaiwaMado.new(): Mado
	local face = Ui.create("ImageLabel", {
		Name = "Face",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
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
	local panel = HudIsho.shirase({
		Name = "Panel",
		BackgroundTransparency = Config.KaiwaWaku.JiTomei,
		Visible = false,
	}, { face, name, text })
	return {
		panel = panel,
		face = face :: ImageLabel,
		name = name,
		text = text,
		rect = nil,
	}
end

local function scaled(r: TouchLayout.Rect, s: number): KaiwaWaku.Rect
	return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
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
			jokyo = scaled(screens.BattleStatus, s),
			minimap = scaled(screens.Minimap, s),
			hidariue = scaled({ x = hidari.x, y = hidari.y, width = migi - hidari.x, height = shita - hidari.y }, s),
			migiue = migiue,
			hashi = HudKankaku.Hashi * s,
		}
	end
	local size = Ui.realSafeAreaSize()
	local screens = TouchLayout.pcScreensOf(size.X, size.Y, hikeiCount, Ui.topbar())
	return {
		width = size.X,
		height = size.Y,
		jokyo = screens.BattleStatus,
		minimap = screens.Minimap,
		hidariue = nil,
		migiue = migiue,
		hashi = HudKankaku.Hashi,
	}
end

-- 文字の大きさ size で1行に出した名前の幅
local function namaeHabaOf(text: string, size: number): number
	return TextService:GetTextSize(text, size, NAMAE_FONT, Vector2.new(8192, 8192)).X + NAMAE_YOYU
end

-- 枠に話者（キャラクター ID）・名前・表情・本文を出して置く。sukippu は右上のスキップのボタンを避けるか。
-- 本文は全部見える状態で出す（1文字ずつ出すなら、呼んだ後に text の MaxVisibleGraphemes を進める）
function KaiwaMado.dasu(
	mado: Mado,
	speaker: string,
	name: string,
	hyojo: RemoteSchema.Hyojo,
	line: string,
	sukippu: boolean?
)
	local image = KaoGraphic.imageOf(speaker, hyojo)
	local kaoAri = image ~= nil
	local waku = KaiwaWaku.namaeAwaseOf(KaiwaWaku.kihonOf(inputOf(sukippu == true)), name, kaoAri, namaeHabaOf)
	local hidari = KaiwaWaku.honbunHidariOf(waku, kaoAri)
	local haba = KaiwaWaku.honbunHabaOf(waku, kaoAri)
	-- 高さの上限を超える長い文だけ、文字を下限まで小さくする
	local moji = waku.moji
	local honbun: number
	local takasa: number
	while true do
		local bounds = TextService:GetTextSize(line, moji, HONBUN_FONT, Vector2.new(haba, math.huge))
		honbun = bounds.Y + TAKASA_YOYU
		takasa = KaiwaWaku.takasaOf(waku, honbun, moji, kaoAri)
		if takasa <= waku.takasaMax or moji <= waku.mojiMin then
			break
		end
		moji = math.max(moji - MOJI_KIZAMI, waku.mojiMin)
	end
	local namaeTakasa = KaiwaWaku.namaeTakasaOf(waku)
	mado.face.Visible = kaoAri
	mado.face.Image = image or ""
	mado.face.Position = UDim2.fromOffset(waku.yohaku, waku.yohaku)
	mado.face.Size = UDim2.fromOffset(waku.kao, waku.kao)
	mado.name.Text = name
	mado.name.TextSize = waku.namae
	mado.name.TextWrapped = waku.namaeOri
	mado.name.Position = UDim2.fromOffset(hidari, waku.yohaku)
	mado.name.Size = UDim2.fromOffset(haba, namaeTakasa)
	mado.text.TextSize = moji
	mado.text.MaxVisibleGraphemes = -1
	mado.text.Text = line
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
	mado.panel.Visible = true
	mado.rect = KaiwaWaku.rectOf(waku, takasa)
	local index = table.find(dashiteiru, mado)
	if index then
		table.remove(dashiteiru, index)
	end
	table.insert(dashiteiru, mado)
	shiraseru()
end

-- 枠を隠す
function KaiwaMado.kesu(mado: Mado)
	mado.panel.Visible = false
	mado.rect = nil
	local index = table.find(dashiteiru, mado)
	if index then
		table.remove(dashiteiru, index)
		shiraseru()
	end
end

-- 枠を出しているか
function KaiwaMado.isDashiteiru(mado: Mado): boolean
	return mado.rect ~= nil
end

-- 画面の大きさ・タッチの配置・トップバーの空き・持ち込んだ秘計の数が変わったとき（置き場所を決め直すとき）に呼ぶ
function KaiwaMado.onHaichiChanged(callback: () -> ()): { RBXScriptConnection }
	return {
		Ui.onTouchLayoutChanged(callback),
		Ui.onSafeAreaChanged(callback),
		Ui.onTopbarChanged(callback),
		Players.LocalPlayer:GetAttributeChangedSignal(Hikei.MOCHIKOMI_ATTRIBUTE):Connect(callback),
	}
end

return KaiwaMado
