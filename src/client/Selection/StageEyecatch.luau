--!strict
-- 出撃札に Roblox の画像を描く。読み込み・審査待ちや失敗の間は GUI 部品だけで描いた影絵を使う。
local ContentProvider = game:GetService("ContentProvider")

local StageEyecatch = {}

-- 承認済みの v2。Creator Dashboard の画像 ID（デカール本体ではない）、yhei_hei 所有、Restricted。
-- Siege は伊賀3「甲賀の城 総攻め」（#327。絵と指示文は assets/eyecatch/iga3）。MountainStorm は伊賀4「雑賀の山の決戦」
-- （#461。絵と指示文は assets/eyecatch/iga4。孫市のキセルと煙を消した 2 回目）。MistyFort は甲賀1「消えた咲耶」（#617。絵と指示文は assets/eyecatch/koga1）。
-- SunsetBridge は甲賀2「岩爺の追撃」（#663。絵と指示文は assets/eyecatch/koga2）。DuskGate は甲賀3「望まぬ進軍」（#700。絵と
-- 指示文は assets/eyecatch/koga3）
local IMAGES: { [string]: string } = {
	Invasion = "rbxassetid://122422701212895",
	BurningCastle = "rbxassetid://83658618284250",
	Siege = "rbxassetid://134802272224010", -- 2026-12-05 に upload_image で登録（1672×941）
	MountainStorm = "rbxassetid://78013124479407", -- 2026-12-10 に upload_image で登録（1672×941）
	MistyFort = "rbxassetid://92556647770507", -- 2026-12-23 に Open Cloud で登録（1672×941。鳥居を外した 2 回目）
	SunsetBridge = "rbxassetid://92123606123163", -- 2026-12-26 に Open Cloud で登録（1672×941）
	DuskGate = "rbxassetid://123636441271545", -- 2026-12-31 に Open Cloud で登録（1672×941）
}

-- 絵のどこを見せるか（0〜1。0 が左・上の端）。Hiraku は出撃前の画面の大きく開いた面、Hosoi は細く畳んだ面、Fuda は小さい札
export type Mie = "Hiraku" | "Hosoi" | "Fuda"
local MIE: { [string]: { [Mie]: Vector2 } } = {
	Invasion = { Hosoi = Vector2.new(0.8, 0.5), Fuda = Vector2.new(0.86, 0.3) },
	BurningCastle = { Hosoi = Vector2.new(0.33, 0.5), Fuda = Vector2.new(0.3, 0.38) },
	Siege = { Hosoi = Vector2.new(0.24, 0.5), Fuda = Vector2.new(0.2, 0.45) },
	MountainStorm = { Hosoi = Vector2.new(0.21, 0.5), Fuda = Vector2.new(0.2, 0.38) },
	MistyFort = { Hosoi = Vector2.new(0.86, 0.5), Fuda = Vector2.new(0.88, 0.45) },
	SunsetBridge = { Hosoi = Vector2.new(0.2, 0.5), Fuda = Vector2.new(0.14, 0.4) },
	DuskGate = { Hosoi = Vector2.new(0.8, 0.5), Fuda = Vector2.new(0.86, 0.4) },
}
local MIE_KIHON: { [Mie]: Vector2 } =
	{ Hiraku = Vector2.new(0.5, 0.3), Hosoi = Vector2.new(0.5, 0.5), Fuda = Vector2.new(0.5, 0.4) }

-- 絵の画像 ID。登録が無ければ nil
function StageEyecatch.imageOf(style: string?): string?
	return if style then IMAGES[style] else nil
end

-- 絵のどこを見せるか
function StageEyecatch.mieOf(style: string?, mie: Mie): Vector2
	local hyo = if style then MIE[style] else nil
	return if hyo and hyo[mie] then hyo[mie] else MIE_KIHON[mie]
end

local function color(hex: string): Color3
	return Color3.fromHex(hex)
end

local function box(parent: Frame, x: number, y: number, w: number, h: number, fill: Color3): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = fill
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(w, h)
	frame.Parent = parent
	return frame
end

local function round(frame: Frame)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
end

local function roof(parent: Frame, x: number, y: number, w: number, h: number, fill: Color3)
	box(parent, x, y + h * 0.72, w, h * 0.28, fill)
	box(parent, x + w * 0.10, y + h * 0.45, w * 0.80, h * 0.27, fill)
	box(parent, x + w * 0.23, y + h * 0.20, w * 0.54, h * 0.25, fill)
	box(parent, x + w * 0.35, y, w * 0.30, h * 0.20, fill)
end

local function castle(parent: Frame, x: number, y: number, fill: Color3, lit: Color3)
	for tier = 0, 2 do
		local w = 0.18 + tier * 0.065
		local top = y + tier * 0.125
		box(parent, x - w * 0.39, top + 0.075, w * 0.78, 0.09, fill)
		roof(parent, x - w * 0.5, top, w, 0.10, fill)
		for side = -1, 1 do
			box(parent, x + side * w * 0.18 - 0.008, top + 0.105, 0.016, 0.028, lit)
		end
	end
end

-- 影絵の色と、空の明かりの丸の左端。絵の主な色に合わせ、読み込みの前後で札の色が飛ばないようにする
type Iro = { dark: Color3, horizon: Color3, glow: Color3, glowX: number }
local IRO: { [string]: Iro } = {
	Invasion = { dark = color("121c22"), horizon = color("4c6667"), glow = color("e0c485"), glowX = 0.58 },
	BurningCastle = { dark = color("211116"), horizon = color("813321"), glow = color("f1a44d"), glowX = 0.64 },
	Siege = { dark = color("0f1d1b"), horizon = color("2d5a4f"), glow = color("c9d483"), glowX = 0.50 },
	MountainStorm = { dark = color("181a1c"), horizon = color("56504a"), glow = color("d8b56a"), glowX = 0.64 },
	MistyFort = { dark = color("24121d"), horizon = color("8a4a63"), glow = color("f0a58c"), glowX = 0.43 },
	SunsetBridge = { dark = color("1d1410"), horizon = color("7d5526"), glow = color("ffcf6a"), glowX = 0.50 },
	DuskGate = { dark = color("1a1124"), horizon = color("5d3a78"), glow = color("a878c8"), glowX = 0.20 },
}

-- 段に積んだ山の形。上ほど細い
local function yama(parent: Frame, cx: number, base: number, w: number, h: number, fill: Color3)
	for dan = 0, 5 do
		local ww = w * (1 - dan * 0.16)
		box(parent, cx - ww * 0.5, base - h * (dan + 1) / 6, ww, h / 6 + 0.002, fill)
	end
end

-- 絵ごとの前景。空・明かり・稜線・地面は addFallback が共通で描く
local ZENKEI: { [string]: (parent: Frame, iro: Iro) -> () } = {
	-- 風魔襲来。夕暮れの城門と、手前へ迫る旗列。
	Invasion = function(parent: Frame, iro: Iro)
		local ink = color("19292d")
		roof(parent, 0.57, 0.40, 0.28, 0.18, ink)
		box(parent, 0.60, 0.56, 0.07, 0.25, ink)
		box(parent, 0.75, 0.56, 0.07, 0.25, ink)
		box(parent, 0.60, 0.57, 0.22, 0.045, ink)
		for i = 0, 4 do
			local x = 0.10 + i * 0.087
			local y = 0.32 + i * 0.055
			box(parent, x, y, 0.014, 0.86 - y, iro.dark)
			box(parent, x + 0.014, y + 0.012, 0.055, 0.19, color(if i % 2 == 0 then "a56945" else "745848"))
			round(box(parent, x - 0.023, 0.73, 0.045, 0.10, iro.dark))
			box(parent, x - 0.023, 0.81, 0.045, 0.12, iro.dark)
		end
	end,
	-- 炎上する天守。城を囲む火と火の粉。黒い瓦と橙の輪郭を小さい札でも見分けられるようにする。
	BurningCastle = function(parent: Frame, iro: Iro)
		for i = 0, 14 do
			local x = 0.16 + i * 0.048
			local h = 0.12 + (i * 7 % 11) * 0.022
			local ember = if i % 2 == 0 then color("d0502c") else iro.glow
			round(box(parent, x, 0.83 - h, 0.047, h, ember))
			round(box(parent, x + 0.02, 0.54 - (i * 13 % 9) * 0.044, 0.009, 0.017, iro.glow))
		end
		castle(parent, 0.48, 0.22, iro.dark, color("ffb762"))
	end,
	-- 甲賀の城攻め。高石垣の天守（火は最上重だけ）へ、三方から寄せる旗の列と火矢。
	Siege = function(parent: Frame, iro: Iro)
		local ink = color("12211f")
		local hi = color("f1a44d")
		-- 最上重の煙（風下の東へ流れる）と火
		for i = 0, 3 do
			round(box(parent, 0.72 + i * 0.055, 0.075 - i * 0.012, 0.08 + i * 0.012, 0.08, color("40504b")))
		end
		round(box(parent, 0.685, 0.06, 0.05, 0.085, color("d0502c")))
		round(box(parent, 0.70, 0.085, 0.028, 0.055, hi))
		castle(parent, 0.69, 0.12, ink, color("e8dca0"))
		-- 三段の高石垣
		for step = 0, 2 do
			local w = 0.33 + step * 0.045
			box(parent, 0.69 - w * 0.5, 0.53 + step * 0.10, w, 0.105, iro.horizon:Lerp(ink, 0.30 + step * 0.12))
		end
		-- 東からの火矢
		for i = 0, 5 do
			round(box(parent, 0.965 - i * 0.022, 0.30 - 0.11 * math.sin(i * 0.52), 0.012, 0.022, hi))
		end
		-- 西・大手・東の三つの旗の列。城へ近いほど小さい
		local kara = { 0.04, 0.30, 0.93 }
		local made = { 0.21, 0.43, 0.83 }
		for retsu = 1, 3 do
			for i = 0, 2 do
				local s = 1 - i * 0.17
				local x = kara[retsu] + (made[retsu] - kara[retsu]) * i / 2
				local y = 0.50 + i * 0.05
				box(parent, x, y, 0.013 * s, 0.88 - y, iro.dark)
				box(
					parent,
					x + 0.013 * s,
					y + 0.012,
					0.052 * s,
					0.18 * s,
					color(if (retsu + i) % 2 == 0 then "34386a" else "7d2c38")
				)
				round(box(parent, x - 0.02 * s, 0.76, 0.04 * s, 0.09, iro.dark))
			end
		end
	end,
	-- 雑賀の山の決戦（伊賀4）。城は無く、三方の山と本山の柵・鉄砲櫓の斉射、南東の小山の雨乞いの祭壇、雷と降り出す雨。
	MountainStorm = function(parent: Frame, iro: Iro)
		local ink = color("1b2226")
		local hi = color("f2d36b")
		-- 低く垂れる雨雲
		for i = 0, 6 do
			round(box(parent, -0.05 + i * 0.17, 0.02 + (i * 5 % 3) * 0.025, 0.24, 0.12, color("2c3338")))
		end
		-- 西の空の雷
		local inazuma = { { 0.300, 0.08, 25 }, { 0.300, 0.16, -30 }, { 0.290, 0.24, 25 }, { 0.290, 0.32, -30 } }
		for _, p in inazuma do
			box(parent, p[1], p[2], 0.010, 0.095, color("f4efd2")).Rotation = p[3]
		end
		-- 西の尾根・東の山・北の本山
		yama(parent, 0.12, 0.66, 0.42, 0.26, iro.horizon:Lerp(ink, 0.35))
		yama(parent, 0.86, 0.66, 0.40, 0.28, iro.horizon:Lerp(ink, 0.35))
		yama(parent, 0.50, 0.66, 0.56, 0.40, ink)
		-- 本山の柵と鉄砲櫓、柵に沿う斉射の火と硝煙
		box(parent, 0.33, 0.43, 0.34, 0.035, color("2a2620"))
		for i = 0, 8 do
			box(parent, 0.335 + i * 0.04, 0.41, 0.008, 0.05, color("2a2620"))
		end
		box(parent, 0.555, 0.25, 0.01, 0.19, ink)
		box(parent, 0.615, 0.25, 0.01, 0.19, ink)
		roof(parent, 0.535, 0.21, 0.11, 0.06, color("3a3326"))
		for i = 0, 5 do
			local x = 0.35 + i * 0.05
			round(box(parent, x, 0.415, 0.014, 0.022, hi))
			round(box(parent, x + 0.012, 0.385 - (i % 2) * 0.02, 0.05, 0.04, color("8c9094")))
		end
		-- 南東の小山の雨乞いの祭壇と灯の輪、まっすぐ上る香の煙
		yama(parent, 0.80, 0.84, 0.26, 0.12, color("2a2220"))
		box(parent, 0.765, 0.67, 0.07, 0.035, color("6b4a2e"))
		box(parent, 0.77, 0.655, 0.06, 0.012, color("e8e0c8"))
		for i = 0, 4 do
			round(box(parent, 0.745 + i * 0.024, 0.705, 0.012, 0.02, hi))
		end
		box(parent, 0.797, 0.30, 0.006, 0.35, color("9aa0a3")).BackgroundTransparency = 0.5
		-- 田の畦を上る旗の列
		for i = 0, 3 do
			local x = 0.10 + i * 0.075
			local y = 0.58 + i * 0.03
			box(parent, x, y, 0.012, 0.88 - y, iro.dark)
			box(parent, x + 0.012, y + 0.012, 0.048, 0.16, color(if i % 2 == 0 then "34386a" else "7d2c38"))
			round(box(parent, x - 0.02, 0.76, 0.04, 0.09, iro.dark))
		end
		-- 斜めに降る雨
		for i = 0, 13 do
			local rain = box(parent, 0.03 + i * 0.072, 0.12 + (i * 7 % 5) * 0.11, 0.003, 0.16, color("aab4ba"))
			rain.Rotation = 15
			rain.BackgroundTransparency = 0.45
		end
	end,
	-- 消えた咲耶（甲賀1）。朝霧の山の木の砦（開いた門と二つの物見櫓）、門へ登る曲がり道、左右の斜面と道を上る赤い忍びの列、右手前の狐火の霧。
	MistyFort = function(parent: Frame, iro: Iro)
		local ink = color("2b1a22")
		local aka = color("7d2430")
		local kiri = color("d98aa4")
		-- 朝焼けの空と霧、左右の山、砦の立つ高台
		for i = 0, 3 do
			box(parent, 0, 0.16 + i * 0.11, 1, 0.115, iro.horizon:Lerp(iro.dark, 0.72 - i * 0.14)).ZIndex = 0
		end
		yama(parent, 0.10, 0.70, 0.46, 0.40, iro.horizon:Lerp(ink, 0.45))
		yama(parent, 0.90, 0.70, 0.44, 0.38, iro.horizon:Lerp(ink, 0.45))
		for i = 0, 2 do
			local w = 0.40 + i * 0.09
			box(parent, 0.522 - w * 0.5, 0.31 + i * 0.11, w, 0.13, iro.horizon:Lerp(ink, 0.65))
		end
		-- 柵と、開いた門の両脇の物見櫓
		for i = 0, 15 do
			local x = 0.34 + i * 0.024
			if x < 0.495 or x > 0.55 then
				box(parent, x, 0.235, 0.018, 0.085, ink)
			end
		end
		for side = -1, 1, 2 do
			local x = 0.522 + side * 0.125
			box(parent, x - 0.032, 0.13, 0.008, 0.18, ink)
			box(parent, x + 0.024, 0.13, 0.008, 0.18, ink)
			box(parent, x - 0.036, 0.165, 0.072, 0.02, ink)
			roof(parent, x - 0.05, 0.06, 0.10, 0.075, ink)
			box(parent, 0.522 + side * 0.038 - 0.012, 0.19, 0.024, 0.13, ink)
		end
		round(box(parent, 0.64, 0.143, 0.014, 0.022, color("ffc46a")))
		-- 霧の帯
		for i = 0, 3 do
			local obi = box(parent, 0.02 + i * 0.21, 0.40 + (i * 3 % 4) * 0.055, 0.34, 0.035, kiri)
			round(obi)
			obi.BackgroundTransparency = 0.55
		end
		-- 斜面を上る赤い忍びの列。砦へ近いほど小さい
		for retsu = 0, 1 do
			for i = 0, 4 do
				local s = 1 - i * 0.14
				local x = if retsu == 0 then 0.20 + i * 0.045 else 0.80 - i * 0.045
				local y = 0.66 - i * 0.055
				round(box(parent, x, y, 0.026 * s, 0.05 * s, aka))
				box(parent, x - 0.004 * s, y + 0.04 * s, 0.034 * s, 0.075 * s, aka:Lerp(ink, 0.35))
			end
		end
		-- 門へ登る曲がり道と、駆け上がる忍び（手前ほど大きい）
		local michi = iro.horizon:Lerp(iro.glow, 0.2)
		for i = 0, 15 do
			local w = 0.022 + i * 0.006
			local x = 0.522 - i * 0.004 + math.sin(i * 0.62) * (0.018 + i * 0.002)
			box(parent, x - w * 0.5, 0.318 + i * 0.033, w, 0.034, michi)
		end
		for i, x in { 0.57, 0.51, 0.45 } do
			local s = 0.75 + i * 0.25
			local y = 0.46 + i * 0.065
			round(box(parent, x, y, 0.026 * s, 0.05 * s, aka))
			box(parent, x - 0.004 * s, y + 0.04 * s, 0.034 * s, 0.075 * s, aka:Lerp(ink, 0.35))
		end
		-- 右手前の狐火の霧
		for i = 0, 5 do
			local hi = box(parent, 0.60 + i * 0.066, 0.90 - (i * 5 % 4) * 0.045, 0.10, 0.032, kiri)
			round(hi)
			hi.Rotation = -14
			hi.BackgroundTransparency = 0.3
		end
	end,
	-- 岩爺の追撃。沈む日を背にした赤い大軍と、奥へ延びる橋。手前の左に、橋に残る岩爺の影。
	SunsetBridge = function(parent: Frame, iro: Iro)
		local ink = color("17100d")
		local aka = color("6e2126")
		local kawa = color("b98a3c")
		-- 大軍。奥の列ほど細かい
		for retsu = 0, 2 do
			local kazu = 24 - retsu * 6
			local haba = 0.66 / kazu
			for i = 0, kazu - 1 do
				local x = 0.34 + i * haba
				local y = 0.45 + retsu * 0.035 + (i * 5 % 3) * 0.006
				round(box(parent, x, y, haba * 0.8, 0.04 + retsu * 0.008, aka:Lerp(ink, 0.45 - retsu * 0.15)))
			end
		end
		-- 川と、日の映り
		box(parent, 0, 0.60, 1, 0.24, iro.horizon:Lerp(ink, 0.35))
		for i = 0, 5 do
			local hikari = box(parent, 0.52 - i * 0.012, 0.615 + i * 0.035, 0.12 + i * 0.024, 0.012, kawa)
			round(hikari)
			hikari.BackgroundTransparency = 0.25
		end
		-- 橋。奥ほど細く、両側に欄干の柱
		for i = 0, 11 do
			local t = i / 11
			local y = 0.56 + t * 0.40
			local w = 0.07 + t * 0.34
			local x = 0.80 - t * 0.12
			box(parent, x - w * 0.5, y, w, 0.034, color("6b4526"):Lerp(ink, if i % 2 == 0 then 0.25 else 0.4))
			if i % 2 == 0 then
				local h = 0.05 + t * 0.11
				for side = -1, 1, 2 do
					box(parent, x + side * w * 0.5 - 0.004 - t * 0.008, y - h, 0.008 + t * 0.016, h + 0.034, ink)
				end
			end
		end
		-- 岩爺。立てた髷・張った眉・大きなひげ・合わせた両手
		local kami = color("6f6a68")
		for i = -1, 1 do
			local mage = box(parent, 0.235 + i * 0.035, 0.10, 0.04, 0.17, kami)
			mage.Rotation = i * 24
		end
		round(box(parent, 0.17, 0.20, 0.18, 0.32, kami))
		box(parent, 0.20, 0.355, 0.13, 0.035, ink)
		round(box(parent, 0.165, 0.40, 0.21, 0.22, color("8d8783")))
		round(box(parent, 0.10, 0.56, 0.32, 0.50, ink))
		box(parent, 0.06, 0.74, 0.40, 0.26, ink)
		round(box(parent, 0.245, 0.55, 0.05, 0.15, color("d8a177")))
		for i = 0, 3 do
			round(box(parent, 0.225 + i * 0.024, 0.68, 0.02, 0.03, color("a8431f")))
		end
	end,
	-- 望まぬ進軍。南の山に並ぶ松明の列と、閉じた門。右の手前に門を背にした令、左の手前に足の止まった於兎の影。
	DuskGate = function(parent: Frame, iro: Iro)
		local ink = color("150e1d")
		local ishi = iro.horizon:Lerp(ink, 0.55)
		local hi = color("ffb45a")
		-- 南の山と、尾根をつたう松明の列
		yama(parent, 0.22, 0.60, 0.62, 0.36, iro.horizon:Lerp(ink, 0.35))
		for i = 0, 17 do
			round(box(parent, 0.10 + i * 0.017, 0.335 - i * 0.004 + (i * 5 % 3) * 0.004, 0.006, 0.013, hi))
		end
		-- 城の塀と、閉じた門
		box(parent, 0, 0.50, 0.46, 0.20, ishi)
		box(parent, 0, 0.485, 0.47, 0.022, ink)
		roof(parent, 0.38, 0.14, 0.62, 0.17, ink)
		box(parent, 0.44, 0.31, 0.50, 0.42, ishi)
		box(parent, 0.475, 0.36, 0.20, 0.37, color("33222f"))
		box(parent, 0.572, 0.36, 0.006, 0.37, ink)
		for i = 0, 2 do
			box(parent, 0.475, 0.42 + i * 0.11, 0.20, 0.014, ink)
		end
		-- 石段
		for i = 0, 4 do
			box(parent, 0.36 - i * 0.05, 0.72 + i * 0.056, 0.40 + i * 0.07, 0.05, ishi:Lerp(ink, i * 0.13))
		end
		-- 門の脇の篝火
		box(parent, 0.434, 0.60, 0.006, 0.13, ink)
		round(box(parent, 0.422, 0.545, 0.030, 0.065, hi))
		-- 令。大きな髷・額当て・広い袖
		local kimono = color("6f6d7c")
		round(box(parent, 0.735, 0.03, 0.13, 0.20, ink))
		round(box(parent, 0.685, 0.16, 0.23, 0.42, ink))
		box(parent, 0.70, 0.255, 0.20, 0.05, color("2c5450"))
		round(box(parent, 0.725, 0.31, 0.15, 0.22, color("d9b29c")))
		round(box(parent, 0.62, 0.56, 0.36, 0.60, kimono))
		box(parent, 0.735, 0.72, 0.13, 0.07, color("52307a"))
		-- 於兎。垂れた長い耳と、桃色の髪
		local momo = color("c98ab0")
		for side = -1, 1, 2 do
			local mimi = box(parent, 0.215 + side * 0.075, 0.36, 0.045, 0.21, momo)
			round(mimi)
			mimi.Rotation = side * 38
		end
		round(box(parent, 0.155, 0.46, 0.165, 0.27, momo))
		round(box(parent, 0.195, 0.57, 0.10, 0.14, color("e6cdbf")))
		round(box(parent, 0.16, 0.71, 0.155, 0.38, color("bfa3b8")))
	end,
}

local function addFallback(parent: Frame, style: string)
	local iro, zenkei = IRO[style], ZENKEI[style]
	if not iro or not zenkei then
		return
	end
	local dark, horizon = iro.dark, iro.horizon
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, dark),
		ColorSequenceKeypoint.new(0.67, horizon),
		ColorSequenceKeypoint.new(1, dark),
	})
	grad.Parent = parent
	round(box(parent, iro.glowX, 0.13, 0.20, 0.38, iro.glow))
	-- 遠景の稜線と地面
	for i = 0, 11 do
		local y = 0.60 + 0.10 * math.sin(i * 0.92)
		box(parent, i / 12, y, 1 / 12 + 0.001, 0.91 - y, horizon:Lerp(dark, 0.43))
	end
	box(parent, 0, 0.81, 1, 0.19, dark)
	zenkei(parent, iro)
end

-- 影絵の上に画像を重ねる。読み込む前の ImageLabel は何も描かないので、下の影絵がそのまま見える。
-- 画像を透明にして読み込みを待つと、エンジンが描かない画像を取りに行かず、IsLoaded も変化を知らせないので、ずっと影絵の
-- ままになる（2026-11-24 に Studio で確認）。取得の結果は Attribute の Fetch に残し、失敗は Output に出す
function StageEyecatch.add(parent: Frame, style: string): ()
	addFallback(parent, style)
	local content = IMAGES[style]
	if not content then
		return
	end
	local image = Instance.new("ImageLabel")
	image.Name = "StageArtwork"
	image.BackgroundTransparency = 1
	image.BorderSizePixel = 0
	image.Size = UDim2.fromScale(1, 1)
	image.ScaleType = Enum.ScaleType.Crop
	image.ZIndex = 2
	image.Active = false
	image.Image = content
	image.Parent = parent
	task.spawn(function()
		ContentProvider:PreloadAsync({ image }, function(id: string, status: Enum.AssetFetchStatus)
			image:SetAttribute("Fetch", status.Name)
			if status ~= Enum.AssetFetchStatus.Success then
				warn(`[StageEyecatch] 画像を読み込めない（影絵のまま） {style} {id} {status.Name}`)
			end
		end)
	end)
end

return StageEyecatch
