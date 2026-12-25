--!strict
-- 奥義がたまった合図（#634 の PM判断 2026-12-25。文字は出さない）。左下の HUD のストックの丸とゲージ（HUDController が pc で渡す）と、
-- タッチの奥義のボタンと本数の札（TouchControlsController が touch で渡す）に、同じ合図を出す。本数は Player の Attribute の
-- OugiStock をここだけが見張る。いつ出すかは ReplicatedStorage.Shared.OugiMiseba の aizuOf、値は Config.luau の OugiMiseba 節の Gauge。
--
-- - 1 本たまったら、その丸（札）を大きく出して戻し、金の輪を広げて消す。一度に何本増えても 1 回にまとめる
-- - 満タンになった時だけ、ゲージ（ボタンの縁）に光を左から右へ走らせ、満タンの間は縁の光をゆっくり弱く明滅させる
-- - 出撃の初めの本数・復活・戦闘の外とイベントシーンの間の増減では出さない（基準にするだけ。戦闘に入ってからと、体が出てから Machi 秒は
--   同じ扱いにする）
-- - 演出の軽減の間は、動く飾りを出さない（本数と満タンは、丸・札・ゲージの色で分かる）
-- - 音（#638）も同じ時に 1 回鳴らす（1 本は鍔鳴り、満タンは抜刀の響き）。知らせの音なので HokokuOtoKanri.hyoji から鳴らし、
--   演出の軽減の間も鳴らす
-- - 本数の塗りと色は渡した側が決める。ここは上に重ねる飾りを動かすだけで、押せる部品も入力を受け取る部品も足さない

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local GekihaEnshutsu = require(ReplicatedStorage.Shared.GekihaEnshutsu)
local HokokuOto = require(ReplicatedStorage.Shared.HokokuOto)
local OugiHyoji = require(ReplicatedStorage.Shared.OugiHyoji)
local OugiMiseba = require(ReplicatedStorage.Shared.OugiMiseba)
local GekihaHyoji = require(script.Parent.GekihaHyoji)
local HokokuOtoKanri = require(script.Parent.HokokuOtoKanri)
local HudIsho = require(script.Parent.HudIsho)
local Ui = require(script.Parent.Ui)

local OugiAizu = {}

local player = Players.LocalPlayer
local G = Config.OugiMiseba.Gauge
local KIN = HudIsho.Color.Kin
local USU_KIN = HudIsho.Color.UsuKin
-- 飾りの重なり順。HUD ではゲージの中身より前、タッチのボタンでは本数の札と字より後ろ
local HUD_ZINDEX, BOTAN_ZINDEX = 5, 0
-- 走る光の幅（ゲージの長さの割合）
local HASHIRU_HABA = 0.4
local HAYAKU = TweenInfo.new(G.MaruByo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HIROGARU = TweenInfo.new(G.WaByo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HASHIRU = TweenInfo.new(G.HashiruByo, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local MEIMETSU = TweenInfo.new(G.MeimetsuByo / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

-- 合図を出す場所 1 つ（左下の HUD か、タッチのボタン）。tamaru は maru 番目の 1 本がたまった、hashiru は満タンになった、
-- meimetsu は満タンの間の明滅を始める・止める
type Basho = {
	tamaru: (maru: number) -> (),
	hashiru: () -> (),
	meimetsu: (dasu: boolean) -> (),
}

local basho: { Basho } = {}
-- 前に読んだ本数と、基準にするだけの間が終わる時刻
local mae: number? = nil
local kijunMade = 0
local dashiteiru = false
local started = false

-- 一度だけの動き（前の動きが残っていれば、同じプロパティの Tween が置き換わって止まる）
local function ugokasu(instance: Instance, info: TweenInfo, goal: { [string]: any })
	TweenService:Create(instance, info, goal):Play()
end

-- 部品 parent の真ん中に重ねる、同じ大きさの飾り。kado は角の丸み、zIndex は parent の中の重なり順
local function kazari(name: string, parent: GuiObject, kado: UDim, zIndex: number, children: { Instance }): Frame
	local frame = Ui.create("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = zIndex,
	}, children) :: Frame
	Ui.create("UICorner", { CornerRadius = kado, Parent = frame })
	frame.Parent = parent
	return frame
end

local function fuchi(thickness: number, color: Color3, children: { Instance }?): UIStroke
	return Ui.create("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, children)
end

-- 部品 parent から広がって消える金の輪。呼ぶたびに hiroga 倍へ広がる
local function wa(parent: GuiObject, kado: UDim, zIndex: number, thickness: number, hiroga: number): () -> ()
	local sen = fuchi(thickness, USU_KIN)
	local bai = Ui.create("UIScale", {}) :: UIScale
	kazari("AizuWa", parent, kado, zIndex, { sen, bai })
	return function()
		bai.Scale = 1
		sen.Transparency = 0.1
		ugokasu(bai, HIROGARU, { Scale = hiroga })
		ugokasu(sen, HIROGARU, { Transparency = 1 })
	end
end

-- 部品 parent の縁の、満タンの間の明滅。始める（true）・止める（false）
local function meimetsuOf(parent: GuiObject, kado: UDim, zIndex: number, thickness: number): (dasu: boolean) -> ()
	local sen = fuchi(thickness, KIN)
	kazari("AizuManten", parent, kado, zIndex, { sen })
	local tween = TweenService:Create(sen, MEIMETSU, { Transparency = G.Meimetsu[2] })
	return function(dasu: boolean)
		tween:Cancel()
		if dasu then
			sen.Transparency = G.Meimetsu[1]
			tween:Play()
		else
			sen.Transparency = 1
		end
	end
end

-- 満タンの間の明滅を、全部の場所で始める・止める
local function meimetsuWoKimeru(dasu: boolean)
	if dasu == dashiteiru then
		return
	end
	dashiteiru = dasu
	for _, b in basho do
		b.meimetsu(dasu)
	end
end

-- 今の本数を読み、増えていれば合図を出す。明滅も今の様子に合わせる
local function yomu()
	local jogen = Config.Ougi.MaxStock
	local ima = OugiHyoji.of(player:GetAttribute("OugiStock"), player:GetAttribute("OugiGauge")).stock
	local active = GekihaHyoji.isActive()
	local dashiteYoi = active and not GekihaHyoji.isKeigen()
	local kijun = if active and os.clock() >= kijunMade then mae else nil
	mae = ima
	local maru, manten = OugiMiseba.aizuOf(kijun, ima, jogen)
	if maru then
		HokokuOtoKanri.hyoji(HokokuOto.otoOugi(manten))
		for _, b in if dashiteYoi then basho else {} do
			b.tamaru(maru)
			if manten then
				b.hashiru()
			end
		end
	end
	meimetsuWoKimeru(dashiteYoi and ima >= jogen)
end

-- 今の本数を基準にし直し、しばらくの増減では合図を出さない（出撃の初めの本数と、復活）
local function kijunNiSuru()
	kijunMade = os.clock() + G.Machi
	yomu()
end

local function hajimeru()
	if started then
		return
	end
	started = true
	player:GetAttributeChangedSignal("OugiStock"):Connect(yomu)
	player:GetAttributeChangedSignal(GekihaEnshutsu.KEIGEN_ATTRIBUTE):Connect(yomu)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(yomu)
	player.CharacterAdded:Connect(kijunNiSuru)
	GekihaHyoji.onHairu(kijunNiSuru)
	GekihaHyoji.onHazureru(yomu)
	kijunNiSuru()
end

local function tasu(b: Basho)
	table.insert(basho, b)
	if dashiteiru then
		b.meimetsu(true)
	end
	hajimeru()
end

-- 左下の HUD。gauge は奥義ゲージの枠、maru はストックの丸（左から順）
function OugiAizu.pc(gauge: GuiObject, maru: { GuiObject })
	local marui = UDim.new(0.5, 0)
	local dasu: { () -> () } = {}
	for _, each in maru do
		-- 丸は並べる部品（UIListLayout）の中にあり、丸そのものを広げると隣が動くので、上に重ねた金の丸を動かす
		local bai = Ui.create("UIScale", {}) :: UIScale
		local tama = kazari("AizuMaru", each, marui, HUD_ZINDEX, { bai })
		local hirogeru = wa(each, marui, HUD_ZINDEX, 2, G.WaBai)
		table.insert(dasu, function()
			bai.Scale = G.MaruBai
			tama.BackgroundColor3 = Color3.new(1, 1, 1)
			tama.BackgroundTransparency = 0
			ugokasu(bai, HAYAKU, { Scale = 1 })
			ugokasu(tama, HAYAKU, { BackgroundColor3 = KIN })
			-- 戻りきる頃に消し、下の丸の塗りに任せる
			ugokasu(
				tama,
				TweenInfo.new(0.08, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, G.MaruByo),
				{ BackgroundTransparency = 1 }
			)
			hirogeru()
		end)
	end
	-- ゲージの上を走る光
	local hikari = Ui.create("Frame", {
		Name = "Hikari",
		Position = UDim2.fromScale(-HASHIRU_HABA, 0),
		Size = UDim2.fromScale(HASHIRU_HABA, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Active = false,
	}, {
		Ui.create("UIGradient", { Transparency = HudIsho.sequence({ { 0, 1 }, { 0.6, 0.1 }, { 1, 1 } }) }),
	}) :: Frame
	local kado = UDim.new(0, 3)
	local kiri = kazari("AizuHashiru", gauge, kado, HUD_ZINDEX, { hikari })
	kiri.ClipsDescendants = true
	tasu({
		tamaru = function(index)
			local f = dasu[index]
			if f then
				f()
			end
		end,
		hashiru = function()
			hikari.Position = UDim2.fromScale(-HASHIRU_HABA, 0)
			ugokasu(hikari, HASHIRU, { Position = UDim2.fromScale(1, 0) })
		end,
		meimetsu = meimetsuOf(gauge, kado, HUD_ZINDEX, 2),
	})
end

-- タッチの奥義のボタン（丸い）と、本数の札
function OugiAizu.touch(button: GuiObject, fuda: GuiObject)
	local marui = UDim.new(0.5, 0)
	local bai = Ui.create("UIScale", { Name = "AizuBai", Parent = fuda }) :: UIScale
	local hirogeru = wa(button, marui, BOTAN_ZINDEX, 3, G.WaBaiBotan)
	-- 縁を走る光。線の色の並びを左から右へずらす
	local iro = Ui.create("UIGradient", {
		Transparency = HudIsho.sequence({ { 0, 1 }, { 0.5, 0 }, { 1, 1 } }),
		Offset = Vector2.new(-1, 0),
	}) :: UIGradient
	local sen = fuchi(4, Color3.new(1, 1, 1), { iro })
	kazari("AizuHashiru", button, marui, BOTAN_ZINDEX, { sen })
	tasu({
		tamaru = function()
			bai.Scale = G.MaruBai
			ugokasu(bai, HAYAKU, { Scale = 1 })
			hirogeru()
		end,
		hashiru = function()
			sen.Transparency = 0
			iro.Offset = Vector2.new(-1, 0)
			ugokasu(iro, HASHIRU, { Offset = Vector2.new(1, 0) })
		end,
		meimetsu = meimetsuOf(button, marui, BOTAN_ZINDEX, 3),
	})
end

return OugiAizu
