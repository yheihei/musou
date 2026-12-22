--!strict
-- 画面いっぱいの障子の絵（#605）。左右 2 枚ずつの戸が、まん中で閉まり、両端へ開く。
-- 出撃でサーバーを移る間の覆いと戦場へ出るときの暗転（KuroMaku）と、出撃の一枚絵の幕（ShutsujinMaku）が同じ絵を使う
-- （閉まった姿が同じなので、幕から覆いへ替わっても絵が動かない）。
-- 起動していちばん先に出し、Roblox の移動画面にも引き継ぐので、画像を使わず枠だけで組む。いつ動かすかは使う側が決める

local ShojiE = {}

export type Shoji = {
	frame: Frame,
	-- toji は閉まり具合（1 で閉まり、0 で画面の外）
	oku: (toji: number) -> (),
}

local WAKU = Color3.fromHex("2a1a11")
local SAN = Color3.fromHex("4a3020")
local KOSHI = Color3.fromHex("3a2316")
local KAGE = Color3.fromHex("0d0805")
local KIN = Color3.fromHex("c9a052")
-- 紙。上から下へ、裏の灯で暖かくなる
local KAMI = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("f4ead3")),
	ColorSequenceKeypoint.new(0.55, Color3.fromHex("f1dfb9")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("dfb878")),
})
-- 画面の高さに対する、框と桟の太さ
local WAKU_HI = 0.024
local SAN_HI = 0.0065
-- 腰板の高さ（戸の高さに対する割合）と、紙のます目の数
local KOSHI_HI = 0.15
local TATE = 3
local YOKO = 6
-- 開いた時に画面の外へ出しておく余り（画面の幅に対する割合。戸の影の分）
local SOTO = 0.03

local function nuri(name: string, parent: Instance?, color: Color3, position: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.Position = position
	frame.Size = size
	frame.Parent = parent
	return frame
end

-- 横へ薄くなる影。hidari なら左へ薄くなる
local function kage(parent: Instance, x: UDim2, haba: UDim2, hidari: boolean)
	local frame = nuri("Kage", parent, KAGE, x, haba)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new(if hidari then 1 else 0.45, if hidari then 0.45 else 1)
	gradient.Parent = frame
end

-- 戸 1 枚
local function to(parent: Frame, x: number, waku: number, san: number): Frame
	local frame = nuri("To", parent, WAKU, UDim2.fromScale(x, 0), UDim2.fromScale(0.5, 1))
	local kami = nuri(
		"Kami",
		frame,
		Color3.new(1, 1, 1),
		UDim2.fromOffset(waku, waku),
		UDim2.new(1, -waku * 2, 1 - KOSHI_HI, -waku * 2)
	)
	local iro = Instance.new("UIGradient")
	iro.Color = KAMI
	iro.Rotation = 90
	iro.Parent = kami
	for index = 1, TATE - 1 do
		nuri("Tate", kami, SAN, UDim2.new(index / TATE, -san / 2, 0, 0), UDim2.new(0, san, 1, 0))
	end
	for index = 1, YOKO - 1 do
		nuri("Yoko", kami, SAN, UDim2.new(0, 0, index / YOKO, -san / 2), UDim2.new(1, 0, 0, san))
	end
	nuri("Koshi", frame, KOSHI, UDim2.new(0, waku, 1 - KOSHI_HI, 0), UDim2.new(1, -waku * 2, KOSHI_HI, -waku))
	return frame
end

function ShojiE.build(parent: Instance?): Shoji
	local camera = workspace.CurrentCamera
	local takasa = math.max(if camera then camera.ViewportSize.Y else 720, 300)
	local waku = math.max(math.round(takasa * WAKU_HI), 6)
	local san = math.max(math.round(takasa * SAN_HI), 2)
	local frame = nuri("Shoji", parent, WAKU, UDim2.new(), UDim2.fromScale(1, 1))
	frame.BackgroundTransparency = 1
	frame.ClipsDescendants = true
	-- 片側の 2 枚。まん中の 1 画素の隙間を出さないよう、少し重ねる
	local function gawa(name: string, hidari: boolean): Frame
		local group = nuri(name, frame, WAKU, UDim2.new(), UDim2.new(0.5, 1, 1, 0))
		group.BackgroundTransparency = 1
		-- 外の戸を先に置き、まん中の戸を上に重ねる
		local soto = to(group, if hidari then 0 else 0.5, waku, san)
		soto.ZIndex = 1
		local uchi = to(group, if hidari then 0.5 else 0, waku, san)
		uchi.ZIndex = 2
		local haba = UDim2.new(0, waku * 2, 1, 0)
		-- まん中の戸が外の戸へ落とす影と、動いている間に戸の先が奥へ落とす影
		kage(soto, if hidari then UDim2.new(1, -waku * 2, 0, 0) else UDim2.new(), haba, hidari)
		kage(group, if hidari then UDim2.fromScale(1, 0) else UDim2.fromOffset(-waku * 2, 0), haba, not hidari)
		-- 引手
		local hikite = nuri(
			"Hikite",
			uchi,
			KAGE,
			UDim2.new(if hidari then 1 else 0, if hidari then -waku / 2 else waku / 2, 0.69, 0),
			UDim2.fromOffset(waku * 0.6, waku * 1.8)
		)
		hikite.AnchorPoint = Vector2.new(0.5, 0.5)
		local maru = Instance.new("UICorner")
		maru.CornerRadius = UDim.new(1, 0)
		maru.Parent = hikite
		local fuchi = Instance.new("UIStroke")
		fuchi.Color = KIN
		fuchi.Thickness = math.max(waku * 0.08, 1)
		fuchi.Parent = hikite
		return group
	end
	local hidari = gawa("Hidari", true)
	local migi = gawa("Migi", false)
	local function oku(toji: number)
		local soto = (1 - toji) * (0.5 + SOTO)
		hidari.Position = UDim2.fromScale(-soto, 0)
		migi.Position = UDim2.new(0.5 + soto, -1, 0, 0)
	end
	oku(1)
	return { frame = frame, oku = oku }
end

return ShojiE
