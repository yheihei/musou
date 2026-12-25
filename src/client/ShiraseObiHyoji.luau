--!strict
-- 知らせの帯の見た目（画面の左右いっぱいの 1 行。体力の枠のすぐ上）。知らせの順番・消える時刻・音は HikeiNoticeController が
-- 今までどおり札（並びの中の枠）で決め、ここは札 1 枚につき帯を 1 本描くだけ。色・太さ・字の範囲の計算は ShiraseObi、値は
-- Config.luau の ShiraseObi 節。
--
-- - 帯は HUD・操作ボタン・標準のジャンプボタン・立ち絵より奥に描く（Ui.Layer.ShiraseObi）。押せる部品は置かない
-- - 太い帯はノッチの外まで地を伸ばす。細い帯は字のまわりだけを見せて左右へ薄れさせる
-- - 札が見えたコマで開き、良い知らせは光が左から右へ走り、悪い知らせは 2 回またたく（演出を軽減する人には出さない）
-- - 確認用に、ScreenGui の Attribute に最後に出した帯の色（Iro）・細いか（Hosoi）・字の大きさ（Moji）・字を置ける幅と文の幅
--   （Aki・Haba）・文（Bun）を書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Shared.Config)
local HikeiNoticeOrikaeshi = require(ReplicatedStorage.Shared.HikeiNoticeOrikaeshi)
local ShiraseObi = require(ReplicatedStorage.Shared.ShiraseObi)
local Ui = require(script.Parent.Ui)

local ShiraseObiHyoji = {}

local P = Config.ShiraseObi
local MINCHO = Font.new(Config.Kata.Moji.Shotai, Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
-- 太い帯の地を、安全な範囲の外（ノッチの側）へ伸ばす幅
local HAMIDASHI = 200
-- 文の幅を測る字の大きさ
local HAKARU = 50
-- 文の候補を替えずに字を縮めてよい割合
local CHIJIMI = 0.75
-- 帯の置き場所が変わった時に、1 秒で寄せる速さ
local YOSE = 18

-- 帯に出すもの。koho は文の候補（長い順。入る最初のものを出す）、namae は色を付ける名前
export type Obi = { koho: { string }, sugata: ShiraseObi.Sugata, namae: { ShiraseObi.Namae } }

type Ban = {
	waku: Frame,
	chi: Frame,
	usure: { UIGradient },
	hikari: Frame,
	matataki: Frame,
	sen: { Frame },
	moji: TextLabel,
	fuchi: UIStroke,
	iro: Config.ShiraseObiIro,
	-- 見せ始めた時刻（見せていなければ nil）、光とまたたきの始まり、消し始めた時刻
	at: number?,
	hikariAt: number,
	kieruAt: number?,
	-- 今の下端
	shita: number?,
	-- 出している文と、その置き方（同じなら書き直さない）
	kagi: string,
	takasa: number,
	chuo: number,
	size: number,
}

local obiOf: { [Frame]: Obi } = {}
local banOf: { [Frame]: Ban } = {}
local gui: ScreenGui? = nil

local function rgb(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

-- 文の幅の、字の大きさに対する比。測り終えたもの（nil なら測っている途中で、見込みを使う）
local habaHi: { [string]: number | false } = {}
local function hiOf(text: string): number
	local hi = habaHi[text]
	if hi then
		return hi
	end
	if hi == nil then
		habaHi[text] = false
		task.spawn(function()
			local params = Instance.new("GetTextBoundsParams")
			params.Text = text
			params.Font = MINCHO
			params.Size = HAKARU
			params.Width = 1e5
			local ok, size = pcall(function()
				return TextService:GetTextBoundsAsync(params)
			end)
			habaHi[text] = if ok then (size.X + 2) / HAKARU else nil
		end)
	end
	return ShiraseObi.nagasaOf(text)
end

local function guiOf(): ScreenGui
	local aru = gui
	if aru then
		return aru
	end
	local atarashii = Ui.screenGui("ShiraseObi", Ui.Layer.ShiraseObi)
	atarashii.ClipToDeviceSafeArea = false
	gui = atarashii
	return atarashii
end

local function nuri(props: { [string]: any }, children: { Instance }?): Frame
	props.BorderSizePixel = 0
	props.Active = false
	return Ui.create("Frame", props, children)
end

local function tsukuru(sugata: ShiraseObi.Sugata): Ban
	local iro = P.Iro[sugata.iro]
	local ue, shita = rgb(iro.Ue), rgb(iro.Shita)
	local chi = nuri({ Name = "Chi", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	local usure: { UIGradient } = {}
	local sen: { Frame } = {}
	for index, name in { "SenUe", "SenShita" } do
		local each = nuri({
			Name = name,
			AnchorPoint = Vector2.new(0, index - 1),
			Position = UDim2.fromScale(0, index - 1),
			BackgroundColor3 = rgb(iro.Sen),
			ZIndex = 3,
		})
		table.insert(sen, each)
	end
	if sugata.hosoi then
		-- 横へ薄れさせるので、地の色は 1 色（1 つの部品に縦の色と横の透明度は重ねられない）
		chi.BackgroundColor3 = ue:Lerp(shita, 0.5)
		for _, each in { chi, sen[1], sen[2] } do
			table.insert(usure, Ui.create("UIGradient", { Name = "Usure", Parent = each }))
		end
	else
		Ui.create("UIGradient", { Name = "Iro", Rotation = 90, Color = ColorSequence.new(ue, shita), Parent = chi })
	end
	local hikari = nuri({
		Name = "Hikari",
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
		Visible = false,
	}, {
		Ui.create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	local matataki = nuri({
		Name = "Matataki",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(iro.Sen),
		ZIndex = 2,
		Visible = false,
	})
	local fuchi = Ui.create("UIStroke", {
		Color = rgb(iro.Fuchi),
		LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	}) :: UIStroke
	local moji = Ui.create("TextLabel", {
		Name = "Moji",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		FontFace = MINCHO,
		RichText = true,
		TextColor3 = rgb(iro.Ji),
		TextWrapped = false,
		ZIndex = 4,
		Active = false,
		Text = "",
	}, { fuchi }) :: TextLabel
	local waku = nuri({
		Name = "Obi",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Visible = false,
		Parent = guiOf(),
	}, { chi, hikari, matataki, sen[1], sen[2], moji })
	return {
		waku = waku,
		chi = chi,
		usure = usure,
		hikari = hikari,
		matataki = matataki,
		sen = sen,
		moji = moji,
		fuchi = fuchi,
		iro = iro,
		at = nil,
		hikariAt = 0,
		kieruAt = nil,
		shita = nil,
		kagi = "",
		takasa = 0,
		chuo = 0,
		size = 0,
	}
end

-- 札 panel の帯を決める（見せるのは maiko）。もう出している札に呼ぶと、文を替えて光をもう 1 度走らせる
function ShiraseObiHyoji.kimeru(panel: Frame, obi: Obi)
	obiOf[panel] = obi
	local ban = banOf[panel]
	if ban and ban.at then
		ban.hikariAt = os.clock()
	end
end

-- 札 panel の帯の文（いちばん長い候補）。帯で出していない札は nil
function ShiraseObiHyoji.bunOf(panel: Frame): string?
	local obi = obiOf[panel]
	return if obi then obi.koho[1] else nil
end

-- 札 panel の帯を、薄れさせて消し始める
function ShiraseObiHyoji.kieru(panel: Frame)
	local ban = banOf[panel]
	if ban and ban.at and not ban.kieruAt then
		ban.kieruAt = os.clock()
	end
end

-- 札 panel の帯をすぐ片付ける
function ShiraseObiHyoji.kesu(panel: Frame)
	local ban = banOf[panel]
	if ban then
		ban.waku:Destroy()
	end
	banOf[panel] = nil
	obiOf[panel] = nil
end

-- 今の画面（安全な範囲の実際のピクセル）の幅と高さと、出している操作ボタン（出していなければ nil）
local function gamenOf(): (number, number, { ShiraseObi.Shikaku }?)
	local layout = Ui.touchLayout()
	local placement = layout.placement
	if not layout.active or not placement then
		local size = Ui.realSafeAreaSize()
		return size.X, size.Y, nil
	end
	local botan: { ShiraseObi.Shikaku }? = nil
	if layout.botan then
		local narabi: { ShiraseObi.Shikaku } = {}
		for _, each in HikeiNoticeOrikaeshi.buhinOf(placement, nil, true) do
			table.insert(narabi, each.rect)
		end
		botan = narabi
	end
	return placement.width * placement.scale, placement.height * placement.scale, botan
end

-- 文・字の大きさ・置き場所を決めて書く。同じ置き方なら何もしない
local function okuBan(ban: Ban, obi: Obi, shita: number, haba: number, takasa: number, botan: { ShiraseObi.Shikaku }?)
	local moji = takasa * P.MojiBai
	local hidari, aki = ShiraseObi.akiOf(haba, shita - (takasa + moji) / 2, shita - (takasa - moji) / 2, botan)
	local bun = obi.koho[#obi.koho]
	for _, each in obi.koho do
		if aki / hiOf(each) >= moji * CHIJIMI then
			bun = each
			break
		end
	end
	local hi = hiOf(bun)
	local size = ShiraseObi.mojiOf(takasa, aki, hi)
	local kagi = `{bun}/{size}/{hi}/{hidari}/{aki}/{haba}/{takasa}`
	if ban.kagi == kagi then
		return
	end
	ban.kagi = kagi
	ban.takasa = takasa
	ban.size = size
	local hosoi = obi.sugata.hosoi
	local chuo = hidari + aki / 2
	-- 細い帯は字の中央を帯の中央にする。太い帯は画面の幅いっぱい（ノッチの外まで伸ばす）
	ban.chuo = if hosoi then haba / 2 else chuo + HAMIDASHI
	ban.waku.Position = UDim2.fromOffset(if hosoi then chuo - haba / 2 else -HAMIDASHI, 0)
	ban.waku.Size = if hosoi then UDim2.fromOffset(haba, takasa) else UDim2.new(1, HAMIDASHI * 2, 0, takasa)
	for _, each in ban.usure do
		-- 字の幅が広ければ、濃い所を字の外まで広げる
		local koi = math.clamp(math.max(0.5 - P.HosoiMieru[2], (hi / 2 + 1) * size / haba), 0.05, 0.48)
		local soto = math.min(koi + P.HosoiMieru[2] - P.HosoiMieru[1], 0.49)
		each.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5 - soto, 1),
			NumberSequenceKeypoint.new(0.5 - koi, 0),
			NumberSequenceKeypoint.new(0.5 + koi, 0),
			NumberSequenceKeypoint.new(0.5 + soto, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	for _, each in ban.sen do
		each.Size = UDim2.new(1, 0, 0, math.max(math.round(takasa * P.SenBai), 1))
	end
	ban.moji.Size = UDim2.fromOffset(haba, takasa)
	ban.moji.TextSize = size
	ban.fuchi.Thickness = math.max(takasa * P.FuchiBai * size / moji, 1)
	-- 朱の帯の上の敵の名前は、地と紛れないよう薄い赤にする
	local iro = table.clone(P.NamaeIro)
	if obi.sugata.iro == "Warui" then
		iro.Tekigun = iro.TekigunWarui
	end
	ban.moji.Text = ShiraseObi.nuruOf(bun, obi.namae, iro)
	local g = guiOf()
	g:SetAttribute("Iro", obi.sugata.iro)
	g:SetAttribute("Hosoi", hosoi)
	g:SetAttribute("Moji", size)
	g:SetAttribute("Aki", aki)
	g:SetAttribute("Haba", hi * size)
	g:SetAttribute("Bun", bun)
end

-- 出始めからの割合 0〜1（終わりへ向けて緩む）
local function susumi(keika: number, byo: number): number
	local t = math.clamp(keika / byo, 0, 1)
	return 1 - (1 - t) * (1 - t)
end

-- 1 本の帯の、今のコマの開き具合・字・光・またたき・薄れ具合
local function ugokasu(ban: Ban, sugata: ShiraseObi.Sugata, now: number, keigen: boolean)
	local at = ban.at :: number
	local kie = if ban.kieruAt then math.clamp((now - ban.kieruAt) / P.KieruByo, 0, 1) else 0
	local koi = 1 - kie
	local takasa = ban.takasa * susumi(now - at, P.HirakuByo) * (1 - kie / 2)
	local shita = ban.shita :: number
	ban.waku.Position = UDim2.fromOffset(ban.waku.Position.X.Offset, shita - ban.takasa / 2)
	ban.waku.Size = UDim2.new(ban.waku.Size.X, UDim.new(0, math.round(takasa)))
	ban.chi.BackgroundTransparency = 1 - (1 - ban.iro.Tomei) * koi
	for _, each in ban.sen do
		each.BackgroundTransparency = kie
	end
	local ji = susumi(now - at - P.JiMachiByo, P.JiByo)
	ban.moji.Position = UDim2.new(0, ban.chuo - (1 - ji) * P.JiZure * ban.size, 0.5, 0)
	ban.moji.TextTransparency = 1 - ji * koi
	ban.fuchi.Transparency = 1 - ji * koi
	local kazaru = not sugata.hosoi and not keigen and kie == 0
	local hashiri = (now - ban.hikariAt - P.HikariMachiByo) / P.HikariByo
	ban.hikari.Visible = kazaru and sugata.iro == "Yoi" and hashiri > 0 and hashiri < 1
	if ban.hikari.Visible then
		ban.hikari.Size = UDim2.fromScale(P.HikariHaba, 1)
		ban.hikari.Position = UDim2.fromScale(-P.HikariHaba + hashiri * (1 + P.HikariHaba), 0)
		ban.hikari.BackgroundTransparency = P.HikariTomei
	end
	local mata = (now - ban.hikariAt - P.HirakuByo) / P.MatatakiByo
	ban.matataki.Visible = kazaru and sugata.iro == "Warui" and mata > 0 and mata < 1
	if ban.matataki.Visible then
		ban.matataki.BackgroundTransparency = 1 - (1 - P.MatatakiTomei) * math.abs(math.sin(mata * math.pi * 2))
	end
end

-- 毎コマ呼ぶ。narabi は札の並び（上から順）、mieru は札が今見えているか、keigen は演出を軽減するか。見えている札の帯を、
-- 知らせの下端（Ui.obiShiraseShita）から上へ積む。足元に知らせを出せない狭い画面では、帯を出さない
function ShiraseObiHyoji.maiko(narabi: { Frame }, mieru: (panel: Frame) -> boolean, keigen: boolean, dt: number)
	if next(obiOf) == nil then
		return
	end
	local shita = Ui.obiShiraseShita()
	local haba, takasa, botan = gamenOf()
	local futoi, hosoi = ShiraseObi.takasaOf(takasa)
	local now = os.clock()
	for index = #narabi, 1, -1 do
		local panel = narabi[index]
		local obi = obiOf[panel]
		if not obi then
			continue
		end
		local ban = banOf[panel]
		if not shita or not mieru(panel) then
			if ban and ban.at then
				ban.at, ban.shita = nil, nil
				ban.waku.Visible = false
			end
			continue
		end
		if not ban then
			ban = tsukuru(obi.sugata)
			banOf[panel] = ban
		end
		if not ban.at then
			ban.at, ban.hikariAt = now, now
			ban.waku.Visible = true
		end
		local h = if obi.sugata.hosoi then hosoi else futoi
		okuBan(ban, obi, shita, haba, h, botan)
		local mae = ban.shita
		ban.shita = if mae and math.abs(shita - mae) > 0.5 then mae + (shita - mae) * math.min(dt * YOSE, 1) else shita
		ugokasu(ban, obi.sugata, now, keigen)
		shita -= h + P.Aida
	end
end

return ShiraseObiHyoji
