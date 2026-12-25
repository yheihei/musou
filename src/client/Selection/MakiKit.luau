--!strict
-- 出撃前の画面（#647）の各画面と、結果の画面・出撃の一枚絵に共通する型と部品。色・明朝の字・縦書き・麻の葉・枠・札の動き。
-- 状態は文字で書かず、枠の色・明るさ・印で見せる（本人 2026-11-13「選択中の文字はなくしてほしい」）。

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Moji = require(ReplicatedStorage.Shared.Moji)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Ui = require(script.Parent.Parent.Ui)

local MakiKit = {}

-- 画面を描くのに要る今の様子
export type Egaku = {
	s: SentakuMaki.Sunpo,
	-- 英語で出しているか（字の長さが違うので、題字の大きさを変える）
	eigo: boolean,
	state: RemoteSchema.PartyState,
	me: RemoteSchema.MemberState?,
	leader: boolean,
	stage: Stages.Stage?,
	-- 選んでいるシナリオのクラン
	clan: Characters.ClanId,
	-- この画面に入ったところか（入りの動きを付ける）
	iri: boolean,
	-- 組む範囲の右端から、画面の右端の外までの幅（出撃の帯を画面の端まで伸ばす）
	hamidashi: number,
}

-- 1 つの画面ぶんの部品
export type Bubun = {
	-- 中身を今の様子に合わせて描く
	egaku: (v: Egaku) -> (),
	-- この画面を開いた時に、ゲームパッドで選ぶボタン
	saisho: () -> GuiObject?,
}

local function iro(hex: string): Color3
	return Color3.fromHex(hex)
end

MakiKit.IRO = {
	-- 画面の地・札の地
	Ji = iro("15120f"),
	Men = iro("0c0a08"),
	-- 朱（決定・印）と、出撃の帯の縞の 2 色と字の影
	Shu = iro("c7301c"),
	-- 朱の縁（結果の画面の決定）
	ShuFuchi = iro("f0a08e"),
	ShuAkari = iro("d6371f"),
	ShuKurai = iro("c12b18"),
	ShuKage = iro("6e1408"),
	-- 選んだものの枠と塗り
	Kin = iro("ffc83c"),
	KinAkari = iro("fff0b8"),
	Erabi = iro("3a2d10"),
	-- 紙（字と、名札）
	Kami = iro("f4ecdc"),
	Moji = iro("f0dfb8"),
	Usu = iro("ddd2bd"),
	Kurai = iro("a89d8a"),
	-- 枠と、選んでいない札
	Waku = iro("8d8371"),
	Fuda = iro("1f1b16"),
	FudaWaku = iro("6d6250"),
	-- 押せない出撃の帯と、戻るの地
	Tomari = iro("1b1713"),
	TomariMoji = iro("5e5444"),
	-- 人数・シナリオ・ステージの画面の地の藍と、麻の葉・軸の金
	Ai = iro("2b3557"),
	Ito = iro("e2b352"),
	Jiku = iro("4d3512"),
}

-- 麻の葉（1 枚を敷き詰める）と王冠の絵。元の絵は assets/sentaku（2026-12-22 に upload_image で登録。#603）
local ASANOHA = "rbxassetid://114532096725919"
MakiKit.KANMURI = "rbxassetid://102178066129589"

-- 札の大きさ・場所が変わる動き（見た目の秒数）
MakiKit.HIROGARU = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- 動かしている部品と、その行き先
type Yukisaki = { position: UDim2, size: UDim2, tween: Tween? }
local yukisaki: { [GuiObject]: Yukisaki } = setmetatable({}, { __mode = "k" }) :: any

-- object を position・size へ置く。info を渡すとなめらかに動かす。行き先が今と同じなら、動きの途中でも触らない
function MakiKit.ugokasu(object: GuiObject, position: UDim2, size: UDim2, info: TweenInfo?)
	local mae = yukisaki[object]
	if mae and mae.position == position and mae.size == size then
		return
	end
	if mae and mae.tween then
		mae.tween:Cancel()
	end
	if not info or not mae then
		object.Position = position
		object.Size = size
		yukisaki[object] = { position = position, size = size }
		return
	end
	local tween = TweenService:Create(object, info, { Position = position, Size = size })
	yukisaki[object] = { position = position, size = size, tween = tween }
	tween:Play()
end

-- 場所と大きさ（組む大きさのピクセル）をすぐ置く
function MakiKit.oku(object: GuiObject, x: number, y: number, width: number, height: number)
	object.Position = UDim2.fromOffset(x, y)
	object.Size = UDim2.fromOffset(width, height)
end

-- 塗りだけの部品
function MakiKit.nuri(props: { [string]: any }, children: { Instance }?): Frame
	local kihon: { [string]: any } = { BorderSizePixel = 0 }
	for key, value in props do
		kihon[key] = value
	end
	return Ui.create("Frame", kihon, children)
end

-- 縁（部品の枠の線。字の縁にはしない）
function MakiKit.fuchi(futosa: number, color: Color3): UIStroke
	return Ui.create("UIStroke", {
		Color = color,
		Thickness = futosa,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Miter,
	})
end

-- 部品の内側に引く枠（端で切り取られる札の中で、枠を欠けさせない）
export type Uchiwaku = { frame: Frame, set: (futosa: number, color: Color3) -> () }
function MakiKit.uchiwaku(name: string, zIndex: number): Uchiwaku
	local stroke = MakiKit.fuchi(1, MakiKit.IRO.Kin)
	local frame = MakiKit.nuri({ Name = name, BackgroundTransparency = 1, ZIndex = zIndex }, { stroke })
	return {
		frame = frame,
		set = function(futosa: number, color: Color3)
			frame.Position = UDim2.fromOffset(futosa, futosa)
			frame.Size = UDim2.new(1, -futosa * 2, 1, -futosa * 2)
			stroke.Thickness = futosa
			stroke.Color = color
		end,
	}
end

-- 黒の影。yoko なら左から右へ、そうでなければ上から下へ、透け具合を points（位置と透明度の組）で変える
function MakiKit.kage(name: string, yoko: boolean, points: { { number } }): Frame
	local keys: { NumberSequenceKeypoint } = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return MakiKit.nuri({
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = MakiKit.IRO.Men,
	}, {
		Ui.create("UIGradient", {
			Rotation = if yoko then 0 else 90,
			Transparency = NumberSequence.new(keys),
		}),
	})
end

-- 麻の葉の地。1 枚の幅は haba で決める
export type Asanoha = { image: ImageLabel, haba: (a: number) -> () }
function MakiKit.asanoha(toumei: number): Asanoha
	local image: ImageLabel = Ui.create("ImageLabel", {
		Name = "Asanoha",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = ASANOHA,
		ImageColor3 = MakiKit.IRO.Ito,
		ImageTransparency = toumei,
		ScaleType = Enum.ScaleType.Tile,
	})
	return {
		image = image,
		haba = function(a: number)
			image.TileSize = UDim2.fromOffset(a, math.floor(a * 1.7320508 + 0.5))
		end,
	}
end

-- 明朝の書体
local MINCHO = Font.new(Config.Kata.Moji.Shotai, Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
MakiKit.MINCHO = MINCHO

-- 明朝の字（1 行か、折り返す題字）。書体は FontFace で決めるので Ui.text を通さない
function MakiKit.mincho(props: { [string]: any }): TextLabel
	local kihon: { [string]: any } = {
		BackgroundTransparency = 1,
		FontFace = MINCHO,
		TextSize = Ui.TextSize.Body,
		TextColor3 = Ui.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
	}
	for key, value in props do
		kihon[key] = value
	end
	return Ui.create("TextLabel", kihon)
end

-- 明朝の文の幅の、字の大きさに対する比。測り終えたもの
local habaHi: { [string]: number } = {}
-- 測る字の大きさ
local HAKARU = 50

-- 測り終えるまでの見込み（漢字とかなは 1、英数字は 0.6）
local function mikomi(text: string): number
	local kei = 0
	for _, code in utf8.codes(text) do
		kei += if code >= 0x2E80 then 1 else 0.6
	end
	return math.max(kei, 0.5)
end

-- 明朝の文 label を、幅 haba の 1 行に収まる大きさ（saidai まで）で出す。初めての文は見込みで出し、測り終えたら直す
local osame: { [TextLabel]: { haba: number, saidai: number } } = setmetatable({}, { __mode = "k" }) :: any
function MakiKit.osameru(label: TextLabel, haba: number, saidai: number)
	osame[label] = { haba = haba, saidai = saidai }
	local function kimeru()
		local o = osame[label]
		if o then
			local hi = habaHi[label.Text] or mikomi(label.Text)
			label.TextSize = math.max(math.min(o.saidai, math.floor(o.haba / hi)), 8)
		end
	end
	kimeru()
	local text = label.Text
	if text == "" or habaHi[text] then
		return
	end
	task.spawn(function()
		local params = Instance.new("GetTextBoundsParams")
		params.Text = text
		params.Font = MINCHO
		params.Size = HAKARU
		params.Width = 1e5
		local ok, size = pcall(function()
			return TextService:GetTextBoundsAsync(params)
		end)
		if ok then
			habaHi[text] = (size.X + 2) / HAKARU
			if label.Text == text then
				kimeru()
			end
		end
	end)
end

-- 縦書き。1 字ずつ上から並べ、frame の中央に置く
export type Tate = { frame: Frame, kaku: (text: string, size: number, color: Color3) -> () }
-- 右上へ寄せる小書きのかなと、横倒しにする長音
local KOGAKI = "ぁぃぅぇぉっゃゅょァィゥェォッャュョ"
local CHOON = "ー"
-- 字送り（字の大きさに対する比）と、TextSize の上限
local OKURI = 1.08
local JI_MAX = 100

function MakiKit.tate(name: string): Tate
	local frame = MakiKit.nuri({ Name = name, BackgroundTransparency = 1 })
	local mae = ""
	return {
		frame = frame,
		kaku = function(text: string, size: number, color: Color3)
			local key = `{text}/{size}/{color:ToHex()}`
			if key == mae then
				return
			end
			mae = key
			frame:ClearAllChildren()
			local ji: { string } = {}
			for _, code in utf8.codes(text) do
				table.insert(ji, utf8.char(code))
			end
			local okuri = size * OKURI
			-- 上限より大きい字は、上限の大きさで書いて拡大する
			local bai = math.max(size / JI_MAX, 1)
			for index, c in ji do
				local ko = string.find(KOGAKI, c, 1, true) ~= nil
				local label = MakiKit.mincho({
					Name = `Ji{index}`,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(
						0.5,
						if ko then size * 0.12 else 0,
						0.5,
						(index - (#ji + 1) / 2) * okuri - (if ko then size * 0.12 else 0)
					),
					Size = UDim2.fromOffset(okuri / bai, okuri / bai),
					TextSize = size / bai,
					TextColor3 = color,
					TextXAlignment = Enum.TextXAlignment.Center,
					Rotation = if c == CHOON then 90 else 0,
					Text = c,
					Parent = frame,
				})
				if bai > 1 then
					Ui.create("UIScale", { Scale = bai, Parent = label })
				end
			end
		end,
	}
end

-- ボタン。共通のボタン（選んでいる枠・選べる設定）の角だけを四角くする
function MakiKit.botan(props: { [string]: any }): (TextButton, UIStroke)
	local button = Ui.button(props)
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Destroy()
	end
	local stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	return button, stroke
end

-- ゲームパッドで選んでいる札の枠（SelectionImageObject に使う）。選んだ印の金の枠は札の内側なので、外側に太く出す
local fokasu: Frame? = nil
function MakiKit.fokasu(): Frame
	local frame = fokasu
		or MakiKit.nuri({
			Name = "SelectionFrame",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-3, -3),
			Size = UDim2.new(1, 6, 1, 6),
		}, { MakiKit.fuchi(5, Ui.Color.Focus) })
	fokasu = frame
	return frame
end

-- 札の中の、はみ出した絵を切り取る枠
function MakiKit.kiri(name: string, parent: GuiObject): Frame
	return MakiKit.nuri({
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = parent,
	})
end

-- 札の右上の、傾けた印。Kachi は勝った（朱に白い内枠）、Atarashii は次に遊ぶ（金。軽く弾む）
export type Shirushi = { egaku: (shurui: ("Kachi" | "Atarashii")?, s: SentakuMaki.Sunpo) -> () }
function MakiKit.shirushi(name: string, parent: GuiObject): Shirushi
	local uchi = MakiKit.uchiwaku("Uchi", 1)
	local label = Ui.text({
		Name = name,
		ZIndex = 5,
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 0,
		Font = Ui.Font.Heavy,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		Text = "",
		Parent = parent,
	})
	uchi.frame.Parent = label
	local scale: UIScale = Ui.create("UIScale", { Parent = label })
	local hazumu = TweenService:Create(
		scale,
		TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.1 }
	)
	local mae: string? = nil
	return {
		egaku = function(shurui: ("Kachi" | "Atarashii")?, s: SentakuMaki.Sunpo)
			label.Visible = shurui ~= nil
			if shurui ~= mae then
				mae = shurui
				if shurui == "Atarashii" then
					hazumu:Play()
				else
					hazumu:Cancel()
					scale.Scale = 1
				end
			end
			if not shurui then
				return
			end
			local kachi = shurui == "Kachi"
			local moji = if kachi then s.seal else math.floor(s.seal * 1.2)
			label.Text = Moji.get(`Selection.Maki.{shurui}`)
			label.TextSize = moji
			label.TextColor3 = if kachi then Color3.new(1, 1, 1) else MakiKit.IRO.Ji
			label.BackgroundColor3 = if kachi then MakiKit.IRO.Shu else MakiKit.IRO.Kin
			label.Rotation = if kachi then -8 else 6
			local hashi = if s.pc then 16 else 8
			label.Position = UDim2.new(1, -hashi, 0, hashi)
			label.Size = UDim2.fromOffset(math.ceil(moji * (if kachi then 3.5 else 2.7)), math.ceil(moji * 1.3))
			uchi.frame.Visible = kachi
			uchi.set(2, Color3.new(1, 1, 1))
		end,
	}
end

-- 押せる札の動き。札は真ん中を基準に置き、乗せる・選ぶと少し大きく、押すと小さくする。大きさは UIScale、横の揺れと入りの動きは
-- AnchorPoint で付けるので、置く場所（Position・Size）とぶつからない
export type Ugoki = {
	-- 左上からの場所と大きさで置く。info を渡すとなめらかに動かす
	oku: (rect: SentakuMaki.Rect, info: TweenInfo?) -> (),
	-- 画面に入る時の動き。jun は並びの順（後の札ほど少し遅れる）
	iri: (jun: number) -> (),
}
local MANNAKA = Vector2.new(0.5, 0.5)
local NOBI = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local OSU = 0.96
local NORU = 1.02
-- 入りの動きの秒・順ごとの遅れ・下げておく高さ（ピクセル）
local IRI = 0.26
local IRI_OKURE = 0.03
local IRI_TAKASA = 30

function MakiKit.ugoki(button: GuiButton): Ugoki
	button.AnchorPoint = MANNAKA
	local scale: UIScale = Ui.create("UIScale", { Name = "Nobi", Parent = button })
	local z = button.ZIndex
	local noru, osu = false, false
	local function awaseru()
		-- 選んでいる札を、隣の札の上に出す
		button.ZIndex = if noru then z + 2 else z
		TweenService:Create(scale, NOBI, { Scale = if osu then OSU elseif noru then NORU else 1 }):Play()
	end
	local function kaeru(n: boolean, o: boolean)
		if n ~= noru or o ~= osu then
			noru, osu = n, o
			awaseru()
		end
	end
	button.MouseEnter:Connect(function()
		kaeru(Ui.inputKind() ~= "Touch", osu)
	end)
	button.MouseLeave:Connect(function()
		kaeru(false, false)
	end)
	button.SelectionGained:Connect(function()
		kaeru(true, osu)
	end)
	button.SelectionLost:Connect(function()
		kaeru(false, false)
	end)
	button.MouseButton1Down:Connect(function()
		kaeru(noru, true)
	end)
	button.MouseButton1Up:Connect(function()
		kaeru(noru, false)
	end)
	return {
		oku = function(rect: SentakuMaki.Rect, info: TweenInfo?)
			MakiKit.ugokasu(
				button,
				UDim2.fromOffset(rect.x + rect.width / 2, rect.y + rect.height / 2),
				UDim2.fromOffset(rect.width, rect.height),
				info
			)
		end,
		iri = function(jun: number)
			local takasa = math.max(button.Size.Y.Offset, 1)
			button.AnchorPoint = Vector2.new(0.5, 0.5 - IRI_TAKASA / takasa)
			TweenService:Create(
				button,
				TweenInfo.new(IRI, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, jun * IRI_OKURE),
				{ AnchorPoint = MANNAKA }
			):Play()
		end,
	}
end

-- 選べない札を押した時に、横へ震わせる
local FURUE = { -9, 8, -6, 4, 0 }
function MakiKit.furueru(object: GuiObject)
	local haba = math.max(object.Size.X.Offset, 1)
	local moto = object.AnchorPoint
	if object:GetAttribute("Furue") then
		return
	end
	object:SetAttribute("Furue", true)
	task.spawn(function()
		for _, x in FURUE do
			local tween =
				TweenService:Create(object, TweenInfo.new(0.05), { AnchorPoint = moto - Vector2.new(x / haba, 0) })
			tween:Play()
			tween.Completed:Wait()
		end
		object:SetAttribute("Furue", nil)
	end)
end

-- 金の枠を明滅させる（選んである札・次に押す札）。返すのは、明滅するかを替える関数
function MakiKit.myaku(waku: Uchiwaku): (on: boolean) -> ()
	local stroke = waku.frame:FindFirstChildOfClass("UIStroke") :: UIStroke
	local tween = TweenService:Create(
		stroke,
		TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Color = MakiKit.IRO.KinAkari }
	)
	local ima = false
	return function(on: boolean)
		if on == ima then
			return
		end
		ima = on
		if on then
			stroke.Color = MakiKit.IRO.Kin
			tween:Play()
		else
			tween:Cancel()
		end
	end
end

-- 錠の印（未開放）。元は 18 × 20 で、bai で大きくする
function MakiKit.jo(color: Color3): (Frame, UIScale)
	local scale = Ui.create("UIScale", {}) :: UIScale
	local frame = MakiKit.nuri({
		Name = "Jo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(18, 20),
		BackgroundTransparency = 1,
	}, {
		scale,
		MakiKit.nuri({
			Name = "Tsuru",
			Position = UDim2.fromOffset(4, 1),
			Size = UDim2.fromOffset(10, 14),
			BackgroundTransparency = 1,
		}, {
			Ui.create("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Ui.create("UIStroke", { Color = color, Thickness = 2 }),
		}),
		MakiKit.nuri({
			Name = "Do",
			ZIndex = 2,
			Position = UDim2.fromOffset(1, 9),
			Size = UDim2.fromOffset(16, 11),
			BackgroundColor3 = color,
		}, { Ui.create("UICorner", { CornerRadius = UDim.new(0, 2) }) }),
	})
	return frame, scale
end

-- 番号の四角（忍計の枠と、選んだ札。角の丸い小さい四角）
function MakiKit.ban(name: string, ji: Color3, nuri: Color3): TextLabel
	local label = Ui.text({
		Name = name,
		BackgroundColor3 = nuri,
		BackgroundTransparency = 0,
		Font = Ui.Font.Heavy,
		TextColor3 = ji,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
	})
	Ui.create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = label })
	return label
end

return MakiKit
