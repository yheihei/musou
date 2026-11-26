--!strict
-- 出撃札に Roblox の画像を描く。読み込み・審査待ちや失敗の間は GUI 部品だけで描いた影絵を使う。
local ContentProvider = game:GetService("ContentProvider")

local StageEyecatch = {}

-- 承認済みの v2。Creator Dashboard の画像 ID（デカール本体ではない）、yhei_hei 所有、Restricted。
local IMAGES: { [string]: string } = {
	Invasion = "rbxassetid://122422701212895",
	BurningCastle = "rbxassetid://83658618284250",
}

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

local function addFallback(parent: Frame, style: string)
	local fire = style == "BurningCastle"
	local dark = color(if fire then "211116" else "121c22")
	local horizon = color(if fire then "813321" else "4c6667")
	local glow = color(if fire then "f1a44d" else "e0c485")
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, dark),
		ColorSequenceKeypoint.new(0.67, horizon),
		ColorSequenceKeypoint.new(1, dark),
	})
	grad.Parent = parent
	round(box(parent, if fire then 0.64 else 0.58, 0.13, 0.20, 0.38, glow))
	-- 遠景の稜線と地面
	for i = 0, 11 do
		local y = 0.60 + 0.10 * math.sin(i * 0.92)
		box(parent, i / 12, y, 1 / 12 + 0.001, 0.91 - y, horizon:Lerp(dark, 0.43))
	end
	box(parent, 0, 0.81, 1, 0.19, dark)
	if fire then
		-- 城を囲む火と火の粉。黒い瓦と橙の輪郭を小さい札でも見分けられるようにする。
		for i = 0, 14 do
			local x = 0.16 + i * 0.048
			local h = 0.12 + (i * 7 % 11) * 0.022
			local ember = if i % 2 == 0 then color("d0502c") else glow
			round(box(parent, x, 0.83 - h, 0.047, h, ember))
			round(box(parent, x + 0.02, 0.54 - (i * 13 % 9) * 0.044, 0.009, 0.017, glow))
		end
		castle(parent, 0.48, 0.22, dark, color("ffb762"))
	else
		-- 風魔襲来。夕暮れの城門と、手前へ迫る旗列。
		local ink = color("19292d")
		roof(parent, 0.57, 0.40, 0.28, 0.18, ink)
		box(parent, 0.60, 0.56, 0.07, 0.25, ink)
		box(parent, 0.75, 0.56, 0.07, 0.25, ink)
		box(parent, 0.60, 0.57, 0.22, 0.045, ink)
		for i = 0, 4 do
			local x = 0.10 + i * 0.087
			local y = 0.32 + i * 0.055
			box(parent, x, y, 0.014, 0.86 - y, dark)
			box(parent, x + 0.014, y + 0.012, 0.055, 0.19, color(if i % 2 == 0 then "a56945" else "745848"))
			round(box(parent, x - 0.023, 0.73, 0.045, 0.10, dark))
			box(parent, x - 0.023, 0.81, 0.045, 0.12, dark)
		end
	end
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

-- 44px の開発確認ボタンと縦並びの選択画面用の小さい絵。
function StageEyecatch.thumbnail(parent: GuiObject, style: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Eyecatch"
	frame.AnchorPoint = Vector2.new(0, 0.5)
	frame.Position = UDim2.new(0, 4, 0.5, 0)
	frame.Size = UDim2.new(0, 58, 1, -8)
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Parent = parent
	StageEyecatch.add(frame, style)
	return frame
end

return StageEyecatch
