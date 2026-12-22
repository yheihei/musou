--!strict
-- 出撃前の画面（巻物。#603）の面に共通する型と部品。色・明朝の字・縦書き・麻の葉・巻いた面・面の枠。
-- 状態は文字で書かず、開いた幅・枠の色・印で見せる（本人 2026-11-13「選択中の文字はなくしてほしい」）。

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

-- 面の見え方。Hiraku は今の段で大きく開く、Tatamu は済んで細く畳む、Narabu は出撃の段で並べて開く、Maki はまだ巻いている
export type Mitame = "Hiraku" | "Tatamu" | "Narabu" | "Maki"

-- 面を描くのに要る今の様子
export type Egaku = {
	s: SentakuMaki.Sunpo,
	-- 英語で出しているか（字の長さが違うので、題字の大きさと札の向きを変える）
	eigo: boolean,
	state: RemoteSchema.PartyState,
	me: RemoteSchema.MemberState?,
	leader: boolean,
	stage: Stages.Stage?,
	-- 戦場の面に出しているストーリーのクラン
	clan: Characters.ClanId,
	mitame: Mitame,
	-- 面の幅（動き終わった後の幅）
	width: number,
	-- 段が移ったところか（場所と大きさをなめらかに動かす）
	ugoku: boolean,
}

local function iro(hex: string): Color3
	return Color3.fromHex(hex)
end

MakiKit.IRO = {
	-- 画面の地・面の地
	Ji = iro("15120f"),
	Men = iro("0c0a08"),
	-- 朱（今の段・決定・出撃）と、その縁
	Shu = iro("c7301c"),
	-- フォーカスのある決定の朱（#608）
	ShuAkari = iro("e8452b"),
	ShuFuchi = iro("f0a08e"),
	-- 選んだものの枠と塗り
	Kin = iro("ffc83c"),
	Erabi = iro("3a2d10"),
	-- 紙（字と、開いているタブ）
	Kami = iro("f4ecdc"),
	Moji = iro("f0dfb8"),
	Usu = iro("ddd2bd"),
	Kurai = iro("a89d8a"),
	-- 枠と、選んでいない札
	Waku = iro("8d8371"),
	Fuda = iro("1f1b16"),
	FudaWaku = iro("6d6250"),
	-- 押せない出撃の面
	Tomari = iro("1b1713"),
	TomariMoji = iro("5e5444"),
	-- 巻いた面の藍と、麻の葉・軸の金
	Ai = iro("2b3557"),
	Ito = iro("e2b352"),
	Jiku = iro("4d3512"),
}

-- 麻の葉（1 枚を敷き詰める）と王冠の絵。元の絵は assets/sentaku（2026-12-22 に upload_image で登録。#603）
local ASANOHA = "rbxassetid://114532096725919"
MakiKit.KANMURI = "rbxassetid://102178066129589"

-- 段が移る時と、キャラクターの面の幅が変わる時の秒数（見た目）
local UTSURU = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
MakiKit.HIROGARU = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- 面の上の題の札の下にかかる順（ZIndex）
local Z_NAKA = 1
local Z_MAKI = 3
local Z_FUDA = 5
local Z_OSU = 8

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

-- 段が移ったところなら、その動き。ほかは動かさない
function MakiKit.utsuru(v: Egaku): TweenInfo?
	return if v.ugoku then UTSURU else nil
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

-- 部品の内側に引く枠（端で切り取られる面の中で、枠を欠けさせない）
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

-- ゲームパッドで選んでいる枠を、部品の内側に出す（端が切り取られる面のボタン用。SelectionImageObject に使う）
function MakiKit.uchiFocus(): Frame
	return MakiKit.nuri({
		Name = "SelectionFrame",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(9, 9),
		Size = UDim2.new(1, -18, 1, -18),
	}, { MakiKit.fuchi(3, Ui.Color.Focus) })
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

-- 番号の四角（忍計の枠と、選んだ札）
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

-- 巻物の面。外枠 soto の中に、端で切り取る中身 naka・巻いた面の覆い・題の札・畳んだ面を押す所を持つ
export type Men = {
	soto: Frame,
	naka: Frame,
	-- 題の札・覆い・押す所を、見え方に合わせる。oseru は畳んだ面を押せるか（押せない面も、押すと onOsu を呼ぶ）
	egaku: (v: Egaku, rect: SentakuMaki.Rect, oseru: boolean) -> (),
	-- 畳んだ面を押す所（ゲームパッドでは、出撃の段の面だけ選べる）
	osu: TextButton,
}

-- key は題の文字の表のキー、onOsu は畳んだ面を押した時
function MakiKit.men(name: string, key: string, onOsu: () -> ()): Men
	local naka = MakiKit.nuri({
		Name = "Naka",
		ZIndex = Z_NAKA,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = MakiKit.IRO.Ji,
		ClipsDescendants = true,
	})
	-- 巻いた面の覆い。上下の軸は面の外へ出っぱる
	local jikuUe =
		MakiKit.nuri({ Name = "JikuUe", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0) })
	local jikuShita =
		MakiKit.nuri({ Name = "JikuShita", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1) })
	for _, jiku in { jikuUe, jikuShita } do
		jiku.BackgroundColor3 = Color3.new(1, 1, 1)
		Ui.create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = jiku })
		Ui.create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, MakiKit.IRO.Jiku),
				ColorSequenceKeypoint.new(0.38, MakiKit.IRO.Ito),
				ColorSequenceKeypoint.new(1, MakiKit.IRO.Jiku),
			}),
			Parent = jiku,
		})
	end
	local asanoha = MakiKit.asanoha(0.58)
	-- 巻いた紙の丸み（左右を暗く、左寄りに光）
	local maruMi = MakiKit.nuri({
		Name = "Marumi",
		ZIndex = 2,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, {
		Ui.create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new()),
				ColorSequenceKeypoint.new(0.2, Color3.new()),
				ColorSequenceKeypoint.new(0.34, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.48, Color3.new()),
				ColorSequenceKeypoint.new(1, Color3.new()),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.38),
				NumberSequenceKeypoint.new(0.2, 0.86),
				NumberSequenceKeypoint.new(0.34, 0.85),
				NumberSequenceKeypoint.new(0.48, 0.95),
				NumberSequenceKeypoint.new(0.58, 0.88),
				NumberSequenceKeypoint.new(1, 0.32),
			}),
		}),
	})
	local maki = MakiKit.nuri({
		Name = "Maki",
		ZIndex = Z_MAKI,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = MakiKit.IRO.Ai,
	}, { asanoha.image, maruMi, jikuUe, jikuShita })
	local sen = MakiKit.nuri({
		Name = "Sen",
		ZIndex = Z_MAKI + 1,
		Size = UDim2.new(0, 2, 1, 0),
		BackgroundColor3 = MakiKit.IRO.Men,
	})
	-- 題の札。日本語は縦書き、英語は横書き（小さい画面は横倒し）
	local tate = MakiKit.tate("Tate")
	tate.frame.Size = UDim2.fromScale(1, 1)
	local yoko = MakiKit.mincho({
		Name = "Yoko",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local fuda = MakiKit.nuri({ Name = "Fuda", ZIndex = Z_FUDA }, { tate.frame, yoko })
	local osu = Ui.create("TextButton", {
		Name = "Osu",
		ZIndex = Z_OSU,
		Size = UDim2.fromScale(1, 1),
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Selectable = false,
		SelectionImageObject = MakiKit.uchiFocus(),
		Text = "",
	}) :: TextButton
	osu.Activated:Connect(onOsu)
	-- マウスを乗せた面を少し明るくする（押すと戻れる）
	osu.MouseEnter:Connect(function()
		osu.BackgroundTransparency = if osu:GetAttribute("Oseru") then 0.9 else 1
	end)
	osu.MouseLeave:Connect(function()
		osu.BackgroundTransparency = 1
	end)
	local soto = MakiKit.nuri({ Name = name, BackgroundTransparency = 1 }, { naka, maki, sen, fuda, osu })

	return {
		soto = soto,
		naka = naka,
		osu = osu,
		egaku = function(v: Egaku, rect: SentakuMaki.Rect, oseru: boolean)
			local s = v.s
			MakiKit.ugokasu(
				soto,
				UDim2.fromOffset(rect.x, rect.y),
				UDim2.fromOffset(rect.width, rect.height),
				MakiKit.utsuru(v)
			)
			soto:SetAttribute("Mitame", v.mitame)
			maki.Visible = v.mitame == "Maki"
			asanoha.haba(s.a)
			for _, jiku in { jikuUe, jikuShita } do
				jiku.Size = UDim2.fromOffset(s.kw, s.knob)
			end
			sen.Visible = v.mitame ~= "Maki"

			local ima = v.mitame == "Hiraku"
			local color = if ima then Color3.new(1, 1, 1) else MakiKit.IRO.Moji
			fuda.BackgroundColor3 = if ima then MakiKit.IRO.Shu else MakiKit.IRO.Ji
			fuda.BackgroundTransparency = if v.mitame == "Maki" then 1 else 0
			tate.frame.Visible = not v.eigo
			yoko.Visible = v.eigo
			local text = Moji.get(key)
			if v.eigo then
				-- 大きい画面は畳んだ面の幅に横書き、小さい画面は横倒しにして縦の札に収める
				local w = if s.pc then s.c - 8 else s.tagW
				local h = if s.pc then 46 else 92
				MakiKit.oku(fuda, if s.pc then 4 else s.tagX, 0, w, h)
				yoko.Rotation = if s.pc then 0 else 90
				yoko.Size = if s.pc then UDim2.fromOffset(w, h) else UDim2.fromOffset(h, w)
				yoko.TextColor3 = color
				yoko.Text = text
				MakiKit.osameru(yoko, (if s.pc then w else h) - 8, if s.pc then 18 else 14)
			else
				MakiKit.oku(fuda, s.tagX, 0, s.tagW, s.tagH)
				tate.kaku(text, s.tagF, color)
			end

			osu.Visible = not ima
			osu.Active = not ima
			osu.Selectable = oseru and v.mitame == "Narabu"
			osu:SetAttribute("Oseru", oseru)
			if not oseru or ima then
				osu.BackgroundTransparency = 1
			end
		end,
	}
end

return MakiKit
