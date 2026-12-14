--!strict
-- 足元の予兆を、画面が沈む場面で読みやすくする（#318。方針「派手さを出しつつ、何を避ければいいかは見失わせない」）。
-- 型の間の闇（岩爺の幻術 漆黒。YamiController）の間と、区画の景色の行に予兆の倍率の欄がある間、サーバーが描いた予兆の
-- 範囲の部品（Combat/Vfx.area。印は YochoMitame.TAG）の線を太く明るくし、外周の内側に縁を足す。自分の画面だけで、
-- 判定と当たりには関係しない。倍率の計算は ReplicatedStorage.Shared.YochoMitame、値は Config.luau の Kata 節の YamiMitame の
-- Yocho・YochoMitame と、Keshiki 節の行の Yocho。
--
-- - 対象は印の付いた全部の予兆（上忍・首領・付いてくる人物の型の範囲）。人物 ID・ステージ ID・型 ID の分岐は書かない。
--   罠の地域の枠の点滅（HikeiMejirushiController）も、ここの今の倍率（ima）を読んで同じ倍率で太らせる
-- - 闇は型の始め（濃さ 0）から溜めの間に付くので、予兆を作る時の濃さでは足りない。出ている予兆も、倍率が変わるたびに
--   書き直す（倍率は YochoMitame.kizamu で刻み、同じ刻みの間は書かない。毎フレーム作り直さない）
-- - 部品の作り（Attribute の YochoMitame.KATACHI_ATTRIBUTE）ごとの当て方:
--   | 作り | 太さ | 明るさ | 縁 |
--   |---|---|---|---|
--   | 輪（円・穴のある輪） | 外周の線（UIStroke）の Thickness | 線の SurfaceGui の Brightness | 外周の内側に輪の面を 1 つ足す |
--   | 板（箱・直線） | 外周の線の Thickness | 線の SurfaceGui の Brightness | 外周の内側に線の SurfaceGui を 1 つ足す |
--   | 棒（扇） | 棒と手前の面の幅 | 色へ縁の色を混ぜる | 足さない（棒が多いので部品を増やさない） |
--   面（薄い塗り）は変えない（判定が出ている間にサーバーが薄くする Vfx.areaUsuku と取り合わない）。足す縁は予兆 1 つに 1 つで、
--   光の影響を受けない色と幅で見せる（低い画質でも読める。Neon のにじみに頼らない）。体の手前にも描く予兆（敵軍の型。
--   Attribute の YochoMitame.TEMAE_ATTRIBUTE）は上の表の縁を YochoTemae の画面の線に替える（扇の弧と両端も描く。#535）
-- - 1 倍の間は何も書かず、何も足さない（闇も景色の欄も無いステージは今までどおり）。1 倍へ戻る時は、元の値へ書き戻して
--   足した縁を消す
-- - 部品の子（線の SurfaceGui と UIStroke）は部品より後に届くことがあるので、届くまで毎フレーム当て直す
-- - 確かめるときは Lighting の Attribute の YochoFutosa・YochoAkarusa・YochoFuchi（今の倍率）と YochoKazu（見張っている
--   予兆の部品の数）、予兆の部品（敵の型は PlayerGui.YochoTemae）の子の YochoFuchi（足した縁）を読む
-- - 値を Studio で試すときは、Lighting の Attribute の YochoBairitsuTameshi に Vector3（太さ, 明るさ, 縁 0〜1）を書く。
--   ある間は景色の行の値の代わりに使う（闇とは大きいほうを取り、上限で切るのは同じ）。nil を書くと行の値へ戻る

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local YochoMitame = require(ReplicatedStorage.Shared.YochoMitame)
local YochoTemae = require(script.Parent.Parent.YochoTemae)
local KeshikiController = require(script.Parent.KeshikiController)
local YamiController = require(script.Parent.YamiController)

local YochoMitameController = {}

-- 足した縁の名前（予兆の部品の子）
local FUCHI_NAME = "YochoFuchi"
-- 輪の縁の面の厚み（スタッド。予兆の面より少し厚くして、同じ高さで面とちらつかせない）
local FUCHI_ATSUMI = 0.3
-- 輪の面より上に描く縁の重なりの順
local FUCHI_ZINDEX = 2

-- 見張っている予兆の部品 1 つ。元の値は、最初に当てる時に読む（サーバーは作った後、線・幅・色を書き換えない）
type Kiroku = {
	part: BasePart,
	-- 今の倍率を当て終えたか（子が届いていなければ false のまま、次のフレームで当て直す）
	sumi: boolean,
	-- 外周の線（輪と板）と、その元の太さ・明るさ
	gui: SurfaceGui?,
	sen: UIStroke?,
	motoFutosa: number,
	motoAkarusa: number,
	-- 棒の元の大きさと色、手前の面とその元の大きさと色
	motoSize: Vector3?,
	motoIro: Color3?,
	temae: BoxHandleAdornment?,
	temaeSize: Vector3?,
	temaeIro: Color3?,
	-- 足した縁（輪は面、板は線の SurfaceGui）
	fuchi: Instance?,
}

local kirokuOf: { [Instance]: Kiroku } = {}
local kazu = 0
local ima: YochoMitame.Bai = YochoMitame.ichi()

local function fuchiIro(): Color3
	local rgb = Config.Kata.YochoMitame.Fuchi.Iro
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function fuchiWoKesu(kiroku: Kiroku)
	YochoTemae.kesu(kiroku.part)
	local fuchi = kiroku.fuchi
	if fuchi then
		kiroku.fuchi = nil
		fuchi:Destroy()
	end
end

-- 外周の線（サーバーが付けた SurfaceGui と UIStroke）を探して、元の値を覚える。まだ届いていなければ false
local function senWoSagasu(kiroku: Kiroku): boolean
	if kiroku.gui and kiroku.sen then
		return true
	end
	local gui = kiroku.part:FindFirstChild(YochoMitame.SEN_GUI)
	local sen = if gui then gui:FindFirstChild(YochoMitame.SEN, true) else nil
	if not (gui and gui:IsA("SurfaceGui") and sen and sen:IsA("UIStroke")) then
		return false
	end
	kiroku.gui = gui
	kiroku.sen = sen
	kiroku.motoFutosa = sen.Thickness
	kiroku.motoAkarusa = gui.Brightness
	return true
end

-- 外周の線を倍率 bai に合わせる（輪と板）
local function senWoAwaseru(kiroku: Kiroku, bai: YochoMitame.Bai)
	local gui, sen = kiroku.gui, kiroku.sen
	if gui and sen then
		sen.Thickness = kiroku.motoFutosa * bai.futosa
		gui.Brightness = kiroku.motoAkarusa * bai.akarusa
	end
end

-- 輪の縁。外周の内側に、光の影響を受けない輪の面を 1 つ足す（幅 haba スタッド、透明度 toumei）
local function waNoFuchi(kiroku: Kiroku, haba: number, toumei: number)
	local part = kiroku.part
	local soto = part.Size.X / 2
	local fuchi = kiroku.fuchi
	local men: CylinderHandleAdornment
	if fuchi and fuchi:IsA("CylinderHandleAdornment") then
		men = fuchi
	else
		fuchiWoKesu(kiroku)
		men = Instance.new("CylinderHandleAdornment")
		men.Name = FUCHI_NAME
		men.Height = FUCHI_ATSUMI
		men.Radius = soto
		-- 予兆の輪の面と同じ向き（円柱の面は Z が軸なので寝かせる）
		men.CFrame = CFrame.Angles(math.rad(90), 0, 0)
		men.Color3 = fuchiIro()
		men.ZIndex = FUCHI_ZINDEX
		men.Adornee = part
		men.Parent = part
		kiroku.fuchi = men
	end
	-- 縁の幅は、半径の 1/4 を越えない（小さい円を縁で埋めない）
	men.InnerRadius = soto - math.min(haba, soto / 4)
	men.Transparency = toumei
end

-- 板の縁。外周の内側に、光の影響を受けない線の SurfaceGui を 1 つ足す（線は枠の外へ出るので、枠を線の太さだけ内へ寄せて、
-- 面の中に収める）
local function itaNoFuchi(kiroku: Kiroku, haba: number, toumei: number, bai: YochoMitame.Bai)
	local part = kiroku.part
	local moto = kiroku.gui
	local fuchi = kiroku.fuchi
	local gui: SurfaceGui
	if fuchi and fuchi:IsA("SurfaceGui") then
		gui = fuchi
	else
		fuchiWoKesu(kiroku)
		gui = Instance.new("SurfaceGui")
		gui.Name = FUCHI_NAME
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = if moto then moto.PixelsPerStud else 8
		gui.LightInfluence = 0
		gui.Adornee = part
		local waku = Instance.new("Frame")
		waku.Name = "Waku"
		waku.AnchorPoint = Vector2.new(0.5, 0.5)
		waku.Position = UDim2.fromScale(0.5, 0.5)
		waku.BackgroundTransparency = 1
		waku.Parent = gui
		local sen = Instance.new("UIStroke")
		sen.Name = "Sen"
		sen.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		sen.Color = fuchiIro()
		sen.Parent = waku
		gui.Parent = part
		kiroku.fuchi = gui
	end
	local waku = gui:FindFirstChild("Waku")
	local sen = if waku then waku:FindFirstChild("Sen") else nil
	if not (waku and waku:IsA("Frame") and sen and sen:IsA("UIStroke")) then
		return
	end
	-- 線の太さ（画素）は、板の短い辺の 1/4 を越えない（細い直線を縁で埋めない）
	local mijikai = math.min(part.Size.X, part.Size.Z) * gui.PixelsPerStud
	local futosa = math.clamp(math.round(haba * gui.PixelsPerStud), 1, math.max(math.floor(mijikai / 4), 1))
	gui.Brightness = kiroku.motoAkarusa * bai.akarusa
	waku.Size = UDim2.new(1, -2 * futosa, 1, -2 * futosa)
	sen.Thickness = futosa
	sen.Transparency = toumei
end

-- 扇の棒。幅を太らせ、色へ縁の色を混ぜる（手前の面も同じ。部品は足さない）
local function boWoAwaseru(kiroku: Kiroku, bai: YochoMitame.Bai)
	local part = kiroku.part
	local def = Config.Kata.YochoMitame
	if not kiroku.motoSize then
		kiroku.motoSize = part.Size
		kiroku.motoIro = part.Color
	end
	local temae = kiroku.temae
	if not temae then
		local found = part:FindFirstChildOfClass("BoxHandleAdornment")
		if found then
			temae = found
			kiroku.temae = found
			kiroku.temaeSize = found.Size
			kiroku.temaeIro = found.Color3
		end
	end
	local maze = YochoMitame.boMazeOf(def, bai)
	local iro = fuchiIro()
	local size, moto = kiroku.motoSize, kiroku.motoIro
	if size and moto then
		part.Size = Vector3.new(size.X * bai.futosa, size.Y, size.Z)
		part.Color = moto:Lerp(iro, maze)
	end
	local temaeSize, temaeIro = kiroku.temaeSize, kiroku.temaeIro
	if temae and temaeSize and temaeIro then
		temae.Size = Vector3.new(temaeSize.X * bai.futosa, temaeSize.Y, temaeSize.Z)
		temae.Color3 = temaeIro:Lerp(iro, maze)
	end
end

-- 予兆の部品 1 つを倍率 bai に合わせる。当て終えたら true（子か作りの Attribute がまだ届いていなければ false）
local function ateru(kiroku: Kiroku, bai: YochoMitame.Bai): boolean
	local part = kiroku.part
	local katachi = part:GetAttribute(YochoMitame.KATACHI_ATTRIBUTE)
	local temae = part:GetAttribute(YochoMitame.TEMAE_ATTRIBUTE)
	if katachi == nil or temae == nil then
		return false
	end
	if temae and bai.fuchi > 0 then
		local haba = YochoMitame.fuchiOf(Config.Kata.YochoMitame, bai)
		YochoTemae.ateru(part, katachi, fuchiIro(), haba * bai.fuchi)
	else
		YochoTemae.kesu(part)
	end
	if katachi == YochoMitame.KATACHI_BO then
		-- 1 倍で、まだ何も書いていない棒には触らない
		if kiroku.motoSize or not YochoMitame.ichiKa(bai) then
			boWoAwaseru(kiroku, bai)
			-- 体の手前にも描く棒の、手前の面がまだ届いていなければ当て直す
			if temae and not kiroku.temae then
				return false
			end
		end
		return true
	end
	if katachi ~= YochoMitame.KATACHI_WA and katachi ~= YochoMitame.KATACHI_ITA then
		return true
	end
	if YochoMitame.ichiKa(bai) then
		-- 1 倍: 元の値へ戻して縁を消す（まだ何も書いていなければ触らない）
		senWoAwaseru(kiroku, bai)
		fuchiWoKesu(kiroku)
		return true
	end
	if temae and bai.futosa == 1 and bai.akarusa == 1 then
		senWoAwaseru(kiroku, bai)
		return true
	end
	if not senWoSagasu(kiroku) then
		return false
	end
	senWoAwaseru(kiroku, bai)
	if temae then
		return true
	end
	if bai.fuchi <= 0 then
		fuchiWoKesu(kiroku)
		return true
	end
	local haba, toumei = YochoMitame.fuchiOf(Config.Kata.YochoMitame, bai)
	if katachi == YochoMitame.KATACHI_WA then
		waNoFuchi(kiroku, haba, toumei)
	else
		itaNoFuchi(kiroku, haba, toumei, bai)
	end
	return true
end

local function add(instance: Instance)
	if kirokuOf[instance] or not instance:IsA("BasePart") then
		return
	end
	local kiroku: Kiroku = { part = instance, sumi = false, motoFutosa = 1, motoAkarusa = 1 }
	kirokuOf[instance] = kiroku
	kazu += 1
	-- 1 倍の間は触らない（当て終えた扱い）
	kiroku.sumi = YochoMitame.ichiKa(ima) or ateru(kiroku, ima)
end

local function remove(instance: Instance)
	local kiroku = kirokuOf[instance]
	if kiroku then
		kirokuOf[instance] = nil
		kazu -= 1
		fuchiWoKesu(kiroku)
	end
end

-- 今の倍率（闇と、景色の行か試しの値の、大きいほう。刻んである）
local function baiOf(): YochoMitame.Bai
	local def = Config.Kata.YochoMitame
	local yami = YochoMitame.yamiOf(Config.Kata.YamiMitame, YamiController.omo(), GuiService.ReducedMotionEnabled)
	local keshiki: YochoMitame.Bai? = nil
	local tameshi = Lighting:GetAttribute(YochoMitame.TAMESHI_ATTRIBUTE)
	if typeof(tameshi) == "Vector3" then
		keshiki = YochoMitame.tameshiOf(tameshi.X, tameshi.Y, tameshi.Z)
	end
	if not keshiki then
		local row, susumi, omomi = KeshikiController.jotai()
		keshiki = YochoMitame.keshikiOf(row, susumi, omomi)
	end
	return YochoMitame.kizamu(def, YochoMitame.awaseru(def, yami, keshiki))
end

local function step()
	local bai = baiOf()
	local kawatta = not YochoMitame.onajiKa(bai, ima)
	if kawatta then
		ima = bai
		Lighting:SetAttribute("YochoFutosa", bai.futosa)
		Lighting:SetAttribute("YochoAkarusa", bai.akarusa)
		Lighting:SetAttribute("YochoFuchi", bai.fuchi)
	end
	if Lighting:GetAttribute("YochoKazu") ~= kazu then
		Lighting:SetAttribute("YochoKazu", kazu)
	end
	for _, kiroku in kirokuOf do
		if kawatta or not kiroku.sumi then
			kiroku.sumi = ateru(kiroku, bai)
		end
	end
end

-- 今の倍率（罠の地域の枠の点滅など、自分で予兆を描く描き手が読む共通の口）
function YochoMitameController.ima(): YochoMitame.Bai
	return ima
end

function YochoMitameController.start()
	CollectionService:GetInstanceAddedSignal(YochoMitame.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(YochoMitame.TAG):Connect(remove)
	for _, instance in CollectionService:GetTagged(YochoMitame.TAG) do
		add(instance)
	end
	Lighting:SetAttribute("YochoFutosa", ima.futosa)
	Lighting:SetAttribute("YochoAkarusa", ima.akarusa)
	Lighting:SetAttribute("YochoFuchi", ima.fuchi)
	RunService.Heartbeat:Connect(step)
end

return YochoMitameController
