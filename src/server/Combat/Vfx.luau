--!strict
-- 仮エフェクト。本番アセットに差し替えるまでの目印として半透明パーツを一瞬出す。
-- 上忍と首領の型の予備動作（地面に描く判定の範囲と、体の光）も、予備動作の間だけ出す。
-- パーツはどれも固定し、当たり判定・接触・空間クエリから外す（プレイヤーにも個体にも当たらない）。
-- 判定に見た目（Config.luau の判定の Mitame）があれば、仮エフェクトの代わりに Vfx.mitame で出す（#49。今は手裏剣セットの
-- 手裏剣を投げる直線（3段目・5段目・C5・C6）で、武器の手裏剣のモデルを判定1つにつき1枚写して飛ばす。描くのはクライアントの
-- NageShurikenController で、Vfx.mitame は描かずに仮エフェクトだけを止める）。斬る・蹴る判定の Kiseki もクライアントの
-- KisekiController が手足に軌跡を引くので描かず（手足を動かすモーションの無い体は、CombatService が Vfx.mitame を呼ばずに
-- 仮エフェクトを出す。Kiseki.ugokuOf）、C4 の煙玉の Kemuri と C6 の締めの Shogeki はここで描く。無刀取りの足もとの半球の Hankyu も
-- クライアントの MutoDoriController が描くので描かない。命中には火花（Vfx.hibana）を添える。
-- 命中の火花・C4 の煙玉・C6 の締めの衝撃には、派手な版（#49 の PM判断 2026-10-30 23:32。値は Config.luau の HibanaHade 節、
-- 決め方は HibanaHade.luau）がある。workspace の Attribute の KisekiHade が false なら今までの見た目（hibanaMae・kemuriMae・
-- shogekiMae）、nil か true なら派手な版を出す。派手な版の C4 の煙玉と C4 の締めの火花は、Attribute の KemuriChosei が false なら
-- 重なりを抑える前の版（#49 の PM判断 2026-10-31 11:45 の比較。Config の KemuriKyu）にする。派手な版の命中は光と波紋で見せ、
-- 棒の線（命中の筋・一閃、C4 の芯から散る筋、C6 の一閃）は出さない（#49 の PM判断 2026-11-01 09:40）。締めは同じ技の1回の
-- 締めで最初の1体だけ強く光らせる。波紋は火花と煙玉の Model に種類（Hamon）と位置（Ichi）を書き、クライアントの HibanaController が
-- 描く。出した数は workspace の Folder の KogekiMitame の Attribute に書く（kazoeru）
-- ガードカウンターの閃きの案（#56 の PM判断 2026-11-10。GuardCounterEnshutsu）は、丸い効果を出さない。命中は当てた体を武器種の色で
-- 一瞬光らせるだけ（判定の hikari。Vfx.hit が色を替え、Vfx.hibana は芯・暈・波紋を出さずに数える）で、判定の時刻に前へ出す効果は
-- 刃の鋭い炸裂（Vfx.sakuretsu。先の尖った光の筋）と金鬼の地面の短い破片（Vfx.hahen。小さい石の欠片）

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Buki = require(ReplicatedStorage.Shared.Buki)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local GuardCounterEnshutsu = require(ReplicatedStorage.Shared.GuardCounterEnshutsu)
local Hibana = require(ReplicatedStorage.Shared.Hibana)
local HibashiraMitame = require(ReplicatedStorage.Shared.HibashiraMitame)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local YochoMitame = require(ReplicatedStorage.Shared.YochoMitame)
local Saegiri = require(script.Parent.Saegiri)

local Vfx = {}

-- 当てたと決めた判定（命中の火花の強さを決める。表は判定ごとに1つで、当たった体で同じものを使う）。
-- shime は締めの判定か（HibanaHade.isShime）、waza は記録に書く技（「ChargeKogeki 6」の形）、mitame は判定の見た目
-- （C4 の煙玉 Kemuri の締めの火花の芯と暈を替える。HibanaHade.hibanaOf）、kumi は締めの強い当たりを1つにまとめる組
-- （同じプレイヤーの同じ技の1回の締め。C5 の3回目の8方向は8つの判定でも1組。無ければ判定ごと）
export type Hantei = {
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	shime: boolean,
	waza: string,
	mitame: Config.Mitame?,
	kumi: string?,
	-- 酉花の毒の武器種の技か（命中の光を毒の色にする。#141）
	doku: boolean?,
	-- 当てた体を光らせる色と秒の差し替え（ガードカウンターの閃きの案。#56）。あれば、命中の芯・暈・波紋を出さない
	hikari: Config.GuardCounterMeichuDef?,
}

-- 扇を描く板の間隔（度）
local SECTOR_STEP = 20
-- 飛び道具の大きさ（スタッド）
local PROJECTILE_SIZE = Vector3.new(1.4, 0.2, 1.4)
-- 予備動作で地面に描く判定の範囲の板の厚み・地面から浮かせる高さ（スタッド）・透明度
local AREA_THICKNESS = 0.2
local AREA_LIFT = 0.15
local AREA_TRANSPARENCY = 0.76
-- 敵軍の型の予備動作の範囲に重ねて体の手前にも描く面の透明度（#108。群れの陰でも範囲が読めるように。見た目の値）
local AREA_ZENMEN_TRANSPARENCY = 0.88
-- 判定が出ている間に薄くした範囲の透明度（#108）
local AREA_USUKU_TRANSPARENCY = 0.9
local AREA_USUKU_ZENMEN_TRANSPARENCY = 0.96
-- 予備動作で扇の範囲を描く棒の間隔（度）と太さ（スタッド）
local AREA_STEP = 10
local AREA_BAR_WIDTH = 0.5
-- 輪の予兆（#108）。外周の線の細かさ（1 スタッドの画素）・太さ（画素）・明るさ・色へ混ぜる白の割合。
-- 線は夕闇の中でも輪の境目が読めるよう、光の影響を受けない SurfaceGui で描く（見た目の値）
local AREA_WA_FUCHI_PPS = 8
local AREA_WA_FUCHI_FUTOSA = 6
local AREA_WA_FUCHI_AKARUSA = 2
local AREA_WA_FUCHI_SHIRO = 0.45
-- 予備動作で光らせる体の塗りの透明度
local GLOW_FILL_TRANSPARENCY = 0.72
-- 予備動作で光らせる体の輪郭の透明度（#108 の PM判断 2026-11-04 07:34「赤黄予兆は薄く控えめに」）
local GLOW_OUTLINE_TRANSPARENCY = 0.35
-- 気絶の光の色と、火花を出す体の中心からの高さ（#108）
local KIZETSU_COLOR = Color3.fromRGB(230, 40, 70)
local KIZETSU_TAKASA = 3.6
-- 斬撃の色・長さ・太さ（スタッド）・体の中心から正面へ離す距離（スタッド）・傾き（度）・残す秒数
-- （交戦の前線の下忍の攻撃の動作。モーションが無い間の仮の見た目）
local SLASH_COLOR = Color3.fromRGB(235, 235, 245)
local SLASH_LENGTH = 3
local SLASH_WIDTH = 0.25
local SLASH_FORWARD = 2
local SLASH_TILT = 40
local SLASH_LIFETIME = 0.15
-- 煙玉の玉の数・色・広がり（スタッド）・はじめと終わりの大きさ（スタッド）・浮かせる高さの上限（スタッド）・透明度・残す秒数
-- （空待ちで下忍の個体を視界の中に出すときの見た目。#76）
local SMOKE_COUNT = 6
local SMOKE_COLOR = Color3.fromRGB(215, 215, 222)
local SMOKE_SPREAD = 1.5
local SMOKE_START_SIZE = 2.5
local SMOKE_END_SIZE = 6.5
local SMOKE_RISE = 2
local SMOKE_TRANSPARENCY = 0.2
local SMOKE_LIFETIME = 0.6
-- 踏ん張りの色・足元の輪の厚みと広げる幅（スタッド）・火花の板の長さと太さ（スタッド）・体の縁から攻撃元の側へ出す距離
-- （スタッド）・残す秒数（のけぞらない状態の上忍・首領が、地上で通常の当たりを受けて耐えたときの見た目。#99）
local FUNBARI_COLOR = Color3.fromRGB(255, 205, 90)
local FUNBARI_RING_THICKNESS = 0.2
local FUNBARI_RING_SPREAD = 1.5
-- 受け止めの波紋の芯を出す、体の縁から攻撃元の側へ出す距離・芯の光の大きさと秒。波紋を描くクライアントへ渡す Model の名前
local FUNBARI_HAMON_OUT = 0.3
local FUNBARI_SHIN = 1.2
local FUNBARI_SHIN_NOKORI = 0.06
local FUNBARI_NAME = "Funbari"
local FUNBARI_LIFETIME = 0.2
-- 敵のガードで防いだ見た目（#108）。攻撃元を向いた輪の色と厚み、始めと広がった後の直径、体の縁から外へ出す距離、秒
local TEKI_GUARD_COLOR = Color3.fromRGB(185, 225, 255)
local TEKI_GUARD_THICKNESS = 0.15
local TEKI_GUARD_HAJIME = 2
local TEKI_GUARD_HIROGARI = 5
local TEKI_GUARD_OUT = 0.3
local TEKI_GUARD_LIFETIME = 0.18
-- 投げた手裏剣（#49）。クライアントが写す武器のモデルの ID
local SHURIKEN_BUKI = "Shuriken"
-- 炎の塊の数と色
local FLAME_COUNT = 7
local FLAME_COLORS = {
	Color3.fromRGB(255, 90, 30),
	Color3.fromRGB(255, 160, 40),
	Color3.fromRGB(255, 220, 90),
}
-- 命中の火花（#49）。筋の色・長さ（スタッド。筋ごと）・太さ・左右に広げる角度と上下に傾ける角度（度。筋ごと）・
-- 体の中心から攻撃元の側へ出す距離（スタッド）・残す秒数。数の上限は Config.luau の Hibana 節
local HIBANA_NAME = "Hibana"
local HIBANA_COLOR = Color3.fromRGB(255, 244, 200)
local HIBANA_LENGTHS = { 1.3, 1.8, 1.3 }
local HIBANA_WIDTH = 0.14
local HIBANA_YAWS = { -40, 0, 40 }
local HIBANA_PITCHES = { 20, -5, -25 }
local HIBANA_OUT = 1.1
local HIBANA_LIFETIME = 0.1
-- 煙玉の炸裂（C4。#49）。玉の数・はじめの大きさ（スタッド）・判定の半径に対する、玉の中心のはじめと終わりの距離と
-- 終わりの大きさの割合・地面から浮かせる高さ（はじめと終わり。スタッド）・はじめの透明度・広がって消える秒数
local KEMURI_NAME = "Kemuri"
local KEMURI_COUNT = 10
local KEMURI_START_SIZE = 3
local KEMURI_START_RATIO = 0.15
local KEMURI_END_RATIO = 0.75
local KEMURI_SIZE_RATIO = 0.55
local KEMURI_START_LIFT = 1.5
local KEMURI_END_LIFT = 2.5
local KEMURI_TRANSPARENCY = 0.3
local KEMURI_LIFETIME = 0.45
-- 締めの衝撃（C6 の締めの球。#49）。地面に広がる輪を作る棒の数・棒の太さと厚み（スタッド）・判定の半径に対するはじめの
-- 半径の割合・地面から浮かせる高さ（スタッド）・色・はじめの透明度・広がって消える秒数
local SHOGEKI_NAME = "Shogeki"
local SHOGEKI_COUNT = 12
local SHOGEKI_WIDTH = 0.6
local SHOGEKI_THICKNESS = 0.2
local SHOGEKI_START_RATIO = 0.25
local SHOGEKI_LIFT = 0.15
local SHOGEKI_COLOR = Color3.fromRGB(235, 240, 255)
local SHOGEKI_TRANSPARENCY = 0.25
local SHOGEKI_LIFETIME = 0.25
-- 煙玉と衝撃を出す地面を、判定の原点（体の中心）から上下に探す範囲と、見つからないときに原点から下げる高さ（スタッド）
local JIMEN_ABOVE = 2
local JIMEN_BELOW = 10
local JIMEN_FALLBACK_DROP = 3
-- 派手な版（#49 の PM判断 2026-10-30 23:32。値は Config.luau の HibanaHade 節）。出した数を書く Folder の名前（workspace の子）
local KIROKU_NAME = "KogekiMitame"

local function flash(part: BasePart, lifetime: number, toumei: number?)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Transparency = toumei or 0.4
	part.Parent = workspace
	Debris:AddItem(part, lifetime)
end

-- 原点から direction の向きに length だけ延びる板
local function bar(from: Vector3, direction: Vector3, length: number, width: number, color: Color3, toumei: number?)
	local center = from + direction * (length / 2)
	local part = Instance.new("Part")
	part.Size = Vector3.new(width, 0.4, length)
	part.CFrame = CFrame.lookAt(center, center + direction)
	part.Color = color
	flash(part, 0.12, toumei)
end

function Vfx.ring(center: Vector3, radius: number, color: Color3, toumei: number?)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.4, radius * 2, radius * 2)
	part.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = color
	flash(part, 0.18, toumei)
end

-- 原点の向きの水平成分
local function forwardOf(origin: HitShape.Origin): Vector3
	local flat = Vector3.new(origin.look.X, 0, origin.look.Z)
	return if flat.Magnitude > 1e-6 then flat.Unit else Vector3.new(0, 0, -1)
end

-- 判定の形に合わせた仮エフェクト。直線は飛び道具が前へ飛ぶ。toumei は透明度（省くと 0.4）
function Vfx.shape(shape: HitShape.Shape, origin: HitShape.Origin, color: Color3, toumei: number?)
	local position: Vector3 = origin.position
	local forward = forwardOf(origin)

	if shape.kind == "Box" then
		bar(position, forward, shape.range, shape.width, color, toumei)
	elseif shape.kind == "Sphere" or shape.kind == "Hemisphere" then
		Vfx.ring(position, shape.radius, color, toumei)
	elseif shape.kind == "Sector" then
		local steps = math.max(math.ceil(shape.angle / SECTOR_STEP), 2)
		for i = 0, steps do
			local angle = math.rad(-shape.angle / 2 + shape.angle * i / steps)
			local direction = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(forward)
			bar(position, direction, shape.radius, 0.6, color, toumei)
		end
	elseif shape.kind == "Ring" then
		Vfx.ring(position, shape.outer, color, toumei)
	else
		local projectile = Instance.new("Part")
		projectile.Size = PROJECTILE_SIZE
		projectile.CFrame = CFrame.lookAt(position, position + forward)
		projectile.Color = color
		local seconds = shape.length / shape.speed
		flash(projectile, seconds, toumei)
		TweenService:Create(projectile, TweenInfo.new(seconds, Enum.EasingStyle.Linear), {
			CFrame = CFrame.lookAt(position + forward * shape.length, position + forward * (shape.length + 1))
				* CFrame.Angles(0, math.rad(720), 0),
		}):Play()
	end
end

-- 投げた手裏剣（#49 の PM判断 2026-10-30）。サーバーでは描かない。クライアントの NageShurikenController が、行動の Attribute と
-- サーバーの時間軸から、武器の手裏剣のモデル（ReplicatedStorage.Weapons）を写して判定の直線に沿って飛ばす（PM判断 2026-10-30
-- 15:45 の3。サーバーで写すと、クライアントには複製の遅れの分だけ後に、体から離れた所から見え始めたため）。
-- 直線で、写すモデルがあれば、クライアントが描くので true を返し、仮エフェクトを出させない（二重に出さない）。
-- 直線でないか、写すモデルが無ければ、クライアントも描かないので false を返す（呼び出し側が仮エフェクトを出す）
local function shuriken(shape: HitShape.Shape, _origin: HitShape.Origin): boolean
	if shape.kind ~= "Line" then
		return false
	end
	local folder = ReplicatedStorage:FindFirstChild(Buki.FOLDER)
	local template = folder and folder:FindFirstChild(SHURIKEN_BUKI)
	return template ~= nil and template:IsA("Model") and template:FindFirstChild(Buki.HANDLE) ~= nil
end

-- 判定の見た目（Config.luau の判定の Mitame。#49）を出す。出したら true。出せなければ false を返し、呼び出し側が仮エフェクト
-- （Vfx.shape など）を出す（見た目と仮エフェクトを二重に出さない）
-- iro は判定の欄 MitameIro（見た目 Hibashira の色。#544）
function Vfx.mitame(
	mitame: Config.Mitame,
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	doku: boolean?,
	iro: { number }?
): boolean
	if mitame == "Shuriken" then
		return shuriken(shape, origin)
	end
	-- 狐火の光る玉は、クライアントが部品で組んで判定の直線に沿って飛ばす（NageShurikenController。#293）ので、サーバーは何も描かない。
	-- 直線でなければクライアントも描かない
	-- 三味線の音の波（#488）も同じ
	if mitame == "Kitsunebi" or mitame == "Otonami" then
		return shape.kind == "Line"
	end
	-- 宙に書いた字（#487）も、クライアントが字の画で組んで飛ばす（NageShurikenController）
	if mitame == "Moji" then
		return shape.kind == "Line"
	end
	-- 斬る・蹴る判定は、クライアントが技の手足に軌跡を引く（KisekiController）ので、サーバーは何も描かない（軌跡を引かない体には
	-- CombatService がここを呼ばずに仮エフェクトを出す）
	if mitame == "Kiseki" then
		return true
	elseif mitame == "Hankyu" then
		-- 足もとの半球は、クライアントが輪郭と斬撃の弧・斬光を描く（MutoDoriController）。半球でなければクライアントも描かない
		return shape.kind == "Hemisphere"
	elseif mitame == "Kemuri" then
		return Vfx.kemuri(shape, origin, doku)
	elseif mitame == "Bakuen" then
		-- 刃の C4 の爆煙（#579）は、クライアントの WazaEgakuController（WazaEgaku/Bakuen）が行動の Attribute から描く
		return true
	elseif mitame == "Shogeki" then
		return Vfx.shogeki(shape, origin)
	elseif mitame == "Funshutsu" then
		return Vfx.funshutsu(shape, origin)
	elseif mitame == "Hanafubuki" then
		return Vfx.hanafubuki(shape, origin)
	elseif mitame == "Hibashira" then
		return Vfx.hibashira(shape, origin, iro)
	end
	return false
end

-- 予備動作の範囲の板を1枚置く。lifetime 秒で消える
local function plate(size: Vector3, cframe: CFrame, color: Color3, lifetime: number, shape: Enum.PartType?): BasePart
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.CastShadow = false
	flash(part, lifetime)
	part.Transparency = AREA_TRANSPARENCY
	return part
end

-- 地面の板は、カメラとの間に立つ下忍の陰で見えなくなるので、同じ形の面を体の手前（AlwaysOnTop）にも重ねる（#108）。
-- 板が消えるときに一緒に消える
local function zenmen(part: Part, color: Color3)
	local adornment: HandleAdornment
	if part.Shape == Enum.PartType.Cylinder then
		-- 板の円柱は X が軸、この面の円柱は Z が軸
		local cylinder = Instance.new("CylinderHandleAdornment")
		cylinder.Height = part.Size.X
		cylinder.Radius = part.Size.Y / 2
		cylinder.CFrame = CFrame.Angles(0, math.rad(90), 0)
		adornment = cylinder
	else
		local box = Instance.new("BoxHandleAdornment")
		box.Size = part.Size
		adornment = box
	end
	adornment.Adornee = part
	adornment.AlwaysOnTop = true
	adornment.ZIndex = 1
	adornment.Color3 = color
	adornment.Transparency = AREA_ZENMEN_TRANSPARENCY
	adornment.Parent = part
end

-- 輪の範囲の板（#108）。Part には穴を開けられないので、透明な台に穴のある円柱の面と外周の線を付ける。どちらも台と一緒に消える
local function waNoIta(
	center: Vector3,
	inner: number,
	outer: number,
	color: Color3,
	lifetime: number,
	temaeNimo: boolean
): BasePart
	local size = Vector3.new(outer * 2, AREA_THICKNESS, outer * 2)
	local dai = plate(size, CFrame.new(center), color, lifetime)
	dai.Transparency = 1
	local function men(toumei: number, temae: boolean, zIndex: number)
		local cylinder = Instance.new("CylinderHandleAdornment")
		cylinder.Height = AREA_THICKNESS
		cylinder.Radius = outer
		cylinder.InnerRadius = inner
		cylinder.CFrame = CFrame.Angles(math.rad(90), 0, 0)
		cylinder.Adornee = dai
		cylinder.AlwaysOnTop = temae
		cylinder.ZIndex = zIndex
		cylinder.Color3 = color
		cylinder.Transparency = toumei
		cylinder.Parent = dai
	end
	men(AREA_TRANSPARENCY, false, 0)
	if temaeNimo then
		men(AREA_ZENMEN_TRANSPARENCY, true, 1)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = YochoMitame.SEN_GUI
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = AREA_WA_FUCHI_PPS
	gui.LightInfluence = 0
	gui.Brightness = AREA_WA_FUCHI_AKARUSA
	gui.Adornee = dai
	gui.Parent = dai
	local maru = Instance.new("Frame")
	maru.Size = UDim2.fromScale(1, 1)
	maru.BackgroundTransparency = 1
	maru.Parent = gui
	local kado = Instance.new("UICorner")
	kado.CornerRadius = UDim.new(0.5, 0)
	kado.Parent = maru
	local sen = Instance.new("UIStroke")
	sen.Name = YochoMitame.SEN
	sen.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	sen.Thickness = AREA_WA_FUCHI_FUTOSA
	sen.Color = color:Lerp(Color3.new(1, 1, 1), AREA_WA_FUCHI_SHIRO)
	sen.Parent = maru
	dai:SetAttribute(YochoMitame.KATACHI_ATTRIBUTE, YochoMitame.KATACHI_WA)
	return dai
end

-- 板の外周に線を付ける（箱と直線の範囲。#108 の PM判断 2026-11-04 07:34。面を薄くした分、線で範囲を読ませる）。板と一緒に消える
local function fuchiWoTsukeru(part: BasePart, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = YochoMitame.SEN_GUI
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = AREA_WA_FUCHI_PPS
	gui.LightInfluence = 0
	gui.Brightness = AREA_WA_FUCHI_AKARUSA
	gui.Adornee = part
	gui.Parent = part
	local waku = Instance.new("Frame")
	waku.Size = UDim2.fromScale(1, 1)
	waku.BackgroundTransparency = 1
	waku.Parent = gui
	local sen = Instance.new("UIStroke")
	sen.Name = YochoMitame.SEN
	sen.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	sen.Thickness = AREA_WA_FUCHI_FUTOSA
	sen.Color = color:Lerp(Color3.new(1, 1, 1), AREA_WA_FUCHI_SHIRO)
	sen.Parent = waku
	part:SetAttribute(YochoMitame.KATACHI_ATTRIBUTE, YochoMitame.KATACHI_ITA)
end

-- 予兆の範囲の部品に印を付ける（#318）。闇と区画の景色で線を太く明るくするクライアントの YochoMitameController が、この印の
-- 部品を見張る（見た目はここでは変えない）。作り（輪・板・棒）は waNoIta と fuchiWoTsukeru が書き、書いていない部品は棒
local function yochoNoShirushi(parts: { BasePart }, temaeNimo: boolean): { BasePart }
	for _, part in parts do
		if part:GetAttribute(YochoMitame.KATACHI_ATTRIBUTE) == nil then
			part:SetAttribute(YochoMitame.KATACHI_ATTRIBUTE, YochoMitame.KATACHI_BO)
		end
		part:SetAttribute(YochoMitame.TEMAE_ATTRIBUTE, temaeNimo)
		CollectionService:AddTag(part, YochoMitame.TAG)
	end
	return parts
end

local function areaNoIta(
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	groundY: number,
	color: Color3,
	lifetime: number,
	temaeNimo: boolean?
): { BasePart }
	local position: Vector3 = origin.position
	local center = Vector3.new(position.X, groundY + AREA_LIFT, position.Z)
	local forward = forwardOf(origin)
	local parts: { BasePart } = {}
	-- from から direction の向きに length だけ延びる板
	local function strip(from: Vector3, direction: Vector3, length: number, width: number)
		local middle = from + direction * (length / 2)
		local size = Vector3.new(width, AREA_THICKNESS, length)
		table.insert(parts, plate(size, CFrame.lookAt(middle, middle + direction), color, lifetime))
	end
	-- 円板。面を薄くした分、外周の線で範囲を読ませる（#108 の PM判断 2026-11-04 07:34）
	local function disc(radius: number)
		table.insert(parts, waNoIta(center, 0, radius, color, lifetime, temaeNimo == true))
	end
	-- 原点の周りの from 度から to 度まで、inner から outer までの棒を並べる
	local function spokes(from: number, to: number, inner: number, outer: number)
		local steps = math.max(math.ceil((to - from) / AREA_STEP), 1)
		local length = math.max(outer - inner, AREA_BAR_WIDTH)
		for index = 0, steps do
			local angle = math.rad(from + (to - from) * index / steps)
			local direction = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(forward)
			strip(center + direction * inner, direction, length, AREA_BAR_WIDTH)
		end
	end

	if shape.kind == "Box" then
		strip(center, forward, shape.range, shape.width)
		fuchiWoTsukeru(parts[#parts], color)
	elseif shape.kind == "Line" then
		strip(center, forward, shape.length, shape.width)
		fuchiWoTsukeru(parts[#parts], color)
	elseif shape.kind == "Ring" then
		if shape.inner > 0 then
			return { waNoIta(center, shape.inner, shape.outer, color, lifetime, temaeNimo == true) }
		end
		disc(shape.outer)
	elseif shape.kind == "Sector" and shape.angle < 360 then
		spokes(-shape.angle / 2, shape.angle / 2, 0, shape.radius)
		parts[1]:SetAttribute(YochoMitame.OGI_ATTRIBUTE, shape.angle)
	else
		-- 球と、周り全体の扇
		disc(shape.radius)
	end
	if
		temaeNimo
		and shape.kind ~= "Sphere"
		and not (shape.kind == "Sector" and shape.angle >= 360)
		and shape.kind ~= "Ring"
	then
		for _, part in parts do
			zenmen(part :: Part, color)
		end
	end
	return parts
end

-- 判定の範囲を地面に描く（上忍と首領の型の予備動作）。高さ groundY の地面に薄い板で描き、lifetime 秒で消す。
-- 箱と直線は前へ延びる板、球と周り全体の扇は円板、扇は原点から放射状の棒、穴のある輪は輪の面で描く。描いた板を返す。
-- 板には予兆の印を付ける（yochoNoShirushi。#318）
function Vfx.area(
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	groundY: number,
	color: Color3,
	lifetime: number,
	temaeNimo: boolean?
): { BasePart }
	return yochoNoShirushi(areaNoIta(shape, origin, groundY, color, lifetime, temaeNimo), temaeNimo == true)
end

-- 描いた判定の範囲を薄くする（カルマの回しと無双。#108）。当たる範囲は残すが、判定が出ている間は戦う相手と足元を隠さない。
-- 輪の板は台を透明のままにし、面だけ薄くする。外周の線は境目を読ませるので残す
function Vfx.areaUsuku(parts: { BasePart })
	for _, part in parts do
		if part.Transparency < 1 then
			part.Transparency = AREA_USUKU_TRANSPARENCY
		end
		for _, child in part:GetChildren() do
			if child:IsA("HandleAdornment") then
				child.Transparency = if child.AlwaysOnTop
					then AREA_USUKU_ZENMEN_TRANSPARENCY
					else AREA_USUKU_TRANSPARENCY
			end
		end
	end
end

-- 体を光らせる（上忍と首領の型の予備動作）。lifetime 秒で消す。付けた Highlight を返す
function Vfx.glow(model: Model, color: Color3, lifetime: number): Highlight
	local highlight = Instance.new("Highlight")
	highlight.FillColor = color
	highlight.FillTransparency = GLOW_FILL_TRANSPARENCY
	highlight.OutlineColor = color
	highlight.OutlineTransparency = GLOW_OUTLINE_TRANSPARENCY
	highlight.Parent = model
	Debris:AddItem(highlight, lifetime)
	return highlight
end

-- 気絶の見た目（カルマの瞳術。#108）。体を暗い赤で光らせ、頭の上に赤い火花を散らす。tsuzuku が false を返したら（明けたか起きたら）消す
function Vfx.kizetsu(model: Model, root: BasePart, tsuzuku: () -> boolean)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = KIZETSU_COLOR
	highlight.FillTransparency = GLOW_FILL_TRANSPARENCY
	highlight.OutlineColor = KIZETSU_COLOR
	highlight.OutlineTransparency = 0
	highlight.Parent = model
	local attachment = Instance.new("Attachment")
	attachment.Name = "Kizetsu"
	attachment.Position = Vector3.new(0, KIZETSU_TAKASA, 0)
	attachment.Parent = root
	local hibana = Instance.new("ParticleEmitter")
	hibana.Color = ColorSequence.new(KIZETSU_COLOR)
	hibana.Size = NumberSequence.new(0.6, 0)
	hibana.Lifetime = NumberRange.new(0.5, 0.8)
	hibana.Rate = 18
	hibana.Speed = NumberRange.new(1, 2)
	hibana.SpreadAngle = Vector2.new(180, 180)
	hibana.LightEmission = 1
	hibana.Parent = attachment
	task.spawn(function()
		while model.Parent and tsuzuku() do
			task.wait(0.1)
		end
		highlight:Destroy()
		attachment:Destroy()
	end)
end

-- 体の頭の上へ光の粒が昇る見た目（#410。祝詞の間の鉄砲隊。値は Config.luau の Kata 節の NoboruHikari）。体の芯 root に
-- Attachment を頭の上の高さで付け、色 iro の粒を byo 秒だけ上へ昇らせて止め、粒が消えたら外す。地面には何も描かない（攻撃の
-- 予兆の足元の範囲と見分ける）。台の部品は置かず、出ている体に付ける（体と一緒に端末へ届く。世界の原点に置かない #428）。
-- 作った直後の Emit は端末へ写らないことがあるので、写る値（Rate・Enabled）で出して止める（#208）。出した Attachment を返す
function Vfx.noboruHikari(root: BasePart, iro: Color3, byo: number): Attachment
	local def = Config.Kata.NoboruHikari
	local attachment = Instance.new("Attachment")
	attachment.Name = "NoboruHikari"
	attachment.Position = Vector3.new(0, def.Takasa, 0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(iro, Color3.new(1, 1, 1))
	emitter.Size = NumberSequence.new(def.Okisa, 0)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.6, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(def.Jumyo[1], def.Jumyo[2])
	emitter.Speed = NumberRange.new(def.Hayasa[1], def.Hayasa[2])
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(def.Hirogari, def.Hirogari)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Rate = def.Rate
	emitter.Enabled = true
	emitter.Parent = attachment
	attachment.Parent = root
	task.delay(byo, function()
		emitter.Enabled = false
	end)
	Debris:AddItem(attachment, byo + def.Jumyo[2])
	return attachment
end

-- 炎の仮エフェクト。扇の中に炎の塊を散らす。扇でない形は形のとおりに描く
function Vfx.flame(shape: HitShape.Shape, origin: HitShape.Origin)
	if shape.kind ~= "Sector" then
		Vfx.shape(shape, origin, FLAME_COLORS[1])
		return
	end
	local position: Vector3 = origin.position
	local forward = forwardOf(origin)
	for _ = 1, FLAME_COUNT do
		local angle = math.rad((math.random() - 0.5) * shape.angle)
		local distance = shape.radius * (0.3 + 0.7 * math.random())
		local direction = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(forward)
		local size = 2 + distance * 0.25
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(size, size, size)
		part.CFrame = CFrame.new(position + direction * distance)
		part.Color = FLAME_COLORS[math.random(1, #FLAME_COLORS)]
		local fire = Instance.new("Fire")
		fire.Size = size * 1.5
		fire.Heat = 8
		fire.Parent = part
		flash(part, 0.2)
	end
end

-- 斬撃の仮エフェクト（交戦の前線の下忍の攻撃の動作）。体の中心 position から水平の向き look へ少し離した位置に、
-- 斜めの細い板を一瞬出す。見た目だけで、当たり判定は持たない
function Vfx.slash(position: Vector3, look: Vector3)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-6 then
		return
	end
	local forward = flat.Unit
	local center = position + forward * SLASH_FORWARD
	local part = Instance.new("Part")
	part.Size = Vector3.new(SLASH_LENGTH, SLASH_WIDTH, SLASH_WIDTH)
	-- 正面を向けた横長の板を、正面の軸の周りに傾けて斜めにする
	part.CFrame = CFrame.lookAt(center, center + forward) * CFrame.Angles(0, 0, math.rad(SLASH_TILT))
	part.Color = SLASH_COLOR
	part.CastShadow = false
	flash(part, SLASH_LIFETIME)
end

-- 煙玉の仮エフェクト（空待ちで、下忍の個体を視界の中に出すとき。#76）。position（体の中ほど）の周りに灰色の玉を出し、
-- 膨らませながら消す。見た目だけで、当たり判定は持たない
function Vfx.smoke(position: Vector3)
	for index = 1, SMOKE_COUNT do
		local angle = (index / SMOKE_COUNT + math.random() * 0.1) * math.pi * 2
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * SMOKE_SPREAD * math.random()
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * SMOKE_START_SIZE
		part.CFrame = CFrame.new(position + offset + Vector3.new(0, math.random() * SMOKE_RISE, 0))
		part.Color = SMOKE_COLOR
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = SMOKE_TRANSPARENCY
		part.CastShadow = false
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = workspace
		Debris:AddItem(part, SMOKE_LIFETIME)
		TweenService:Create(part, TweenInfo.new(SMOKE_LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * SMOKE_END_SIZE,
			Transparency = 1,
		}):Play()
	end
end

-- 鬼火の火の玉（#413。久遠の鬼火。KataOkiService が動かして消す）。位置 position に、大きさ ookisa・色 iro の光る玉を置いて返す。
-- 当たり判定は持たない（光線にも当てない）
function Vfx.onibi(position: Vector3, ookisa: number, iro: Color3): BasePart
	local part = Instance.new("Part")
	part.Name = "Onibi"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * ookisa
	part.Material = Enum.Material.Neon
	part.Color = iro
	part.Transparency = 0.15
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(position)
	local light = Instance.new("PointLight")
	light.Color = iro
	light.Range = 12
	light.Brightness = 2
	light.Parent = part
	local fire = Instance.new("Fire")
	fire.Color = iro
	fire.SecondaryColor = Color3.new(1, 1, 1)
	fire.Size = ookisa * 1.5
	fire.Heat = 4
	fire.Parent = part
	part.Parent = workspace
	return part
end

-- 現れの演出の目印（#331。Config.luau の Aura 節の Araware の種類 shurui）を、足元の位置 ashimoto に置く。見えない部品に
-- タグと種類の Attribute を付けるだけで、柱・輪・粒・音は各クライアントの AuraController が自分の画面に出す（サーバーで
-- 作った直後の粒はクライアントに写らないので、サーバーでは描かない）。当たり判定は持たない
function Vfx.araware(ashimoto: Vector3, shurui: string)
	local Aura = require(ReplicatedStorage.Shared.Aura)
	if not Aura.arawareOf(shurui) then
		return
	end
	local part = Instance.new("Part")
	part.Name = "Araware"
	part.Size = Vector3.one
	part.CFrame = CFrame.new(ashimoto)
	part.Transparency = 1
	part.CastShadow = false
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part:SetAttribute(Aura.ARAWARE_ATTRIBUTE, shurui)
	part:AddTag(Aura.ARAWARE_TAG)
	part.Parent = workspace
	Debris:AddItem(part, Config.Aura.ArawareNokoru)
end

-- 幻が消える煙（#159 の PM判断 2026-11-27 13:20「通常カメラで 1 秒以上見える煙」）。position（体の中ほど）の周りに、岩爺の術の
-- 玉と同じ紫の玉を足もとから頭の上まで重ねて出し、膨らませながら消す。はじめの 1 秒は濃いまま残し、その後に薄くする。
-- 見た目だけで、当たり判定は持たない。数（玉の数・広がり・大きさ・高さ・透明度・残す秒数）はこの関数の中だけで使う
function Vfx.maboroshiKemuri(position: Vector3)
	-- 光る玉を濃くすると白く飛んで周りの敵が 2 秒見えなくなった（2026-11-27 の Studio）ので、半分透かして小さめにする
	local kazu, hirogari, hajime, owari, takasa = 12, 2.2, 3, 7, 6
	local koi, nokosu, usuku = 0.5, 1.1, 0.7
	local iro = Color3.fromRGB(125, 85, 205)
	for index = 1, kazu do
		local angle = (index / kazu + math.random() * 0.1) * math.pi * 2
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * hirogari * math.random()
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * hajime
		part.CFrame = CFrame.new(position + offset + Vector3.new(0, (index / kazu - 0.4) * takasa, 0))
		part.Color = iro
		part.Material = Enum.Material.Neon
		part.Transparency = koi
		part.CastShadow = false
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = workspace
		Debris:AddItem(part, nokosu + usuku)
		TweenService:Create(part, TweenInfo.new(nokosu + usuku, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * owari,
		}):Play()
		task.delay(nokosu, function()
			if part.Parent then
				TweenService:Create(part, TweenInfo.new(usuku, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
			end
		end)
	end
end

-- 当てた体 model を一瞬光らせる。hikari を渡すと、白の代わりにその色・透明度・秒で光らせる（ガードカウンターの閃きの案の命中の光。#56）
function Vfx.hit(model: Model, hikari: Config.GuardCounterMeichuDef?)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = if hikari
		then Color3.fromRGB(hikari.Iro[1], hikari.Iro[2], hikari.Iro[3])
		else Color3.new(1, 1, 1)
	highlight.FillTransparency = if hikari then hikari.Toumei else 0.3
	highlight.OutlineTransparency = 1
	highlight.Parent = model
	Debris:AddItem(highlight, if hikari then hikari.Nokori else 0.08)
end

-- 判定の見た目の煙玉と衝撃（#49 の PM判断 2026-10-30 15:45 の4。Config.luau の判定の Mitame の Kemuri と Shogeki）と、
-- 命中の火花。どれも見た目だけで、当たり判定を持たない。出したものは名前（Kemuri・Shogeki・Hibana）のモデルにまとめ、
-- Attribute に大きさと当たった体を書く（Studio で数と位置を確かめるため）

-- 判定の原点 position の近くの地面の高さ。見つからなければ原点から JIMEN_FALLBACK_DROP 下げた高さ
local function jimenOf(position: Vector3): number
	local y = Ground.heightNear(position.X, position.Z, position.Y, JIMEN_ABOVE, JIMEN_BELOW)
	return y or position.Y - JIMEN_FALLBACK_DROP
end

-- 名前 name のモデルを作り、lifetime 秒で消す。部品を入れてから workspace に置く（まとめて複製する）
local function matome(name: string, lifetime: number): Model
	local model = Instance.new("Model")
	model.Name = name
	Debris:AddItem(model, lifetime)
	return model
end

-- 見た目だけの部品の決まり（固定し、当たり判定・接触・空間クエリ・影から外す）
local function mitameBuhin(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- 効果の台（Beam・粒・光の Attachment を付ける見えない部品）を ichi に向きなしで置き、model に入れて返す（#449）。
-- 台は効果の出る所に置く。世界の原点に置くと、原点から遠い区画では StreamingEnabled の読み込みの外になり、台ごと
-- クライアントへ届かず何も出ない（#428）。Attachment の位置は台からの差（世界の位置 - ichi）で書く。
-- サーバーで台を作る時はこの口を通す（tools/kouka_dai の spec が見張る）
local function daiWoOku(model: Model, ichi: Vector3): Part
	local dai = Instance.new("Part")
	dai.Name = "Dai"
	dai.Size = Vector3.one * 0.05
	dai.CFrame = CFrame.new(ichi)
	dai.Transparency = 1
	mitameBuhin(dai)
	dai.Parent = model
	return dai
end

-- 煙玉の炸裂（C4）の今までの見た目（KisekiHade が false のとき）。判定の球の中心の足もとから、灰色の玉を判定の半径の近くまで
-- 広げながら膨らませて消す。煙で判定の届く広さを見せ、KEMURI_LIFETIME 秒で消して敵を長く隠さない。球でなければ何も出さずに
-- false を返す
local function kemuriMae(shape: HitShape.Shape, origin: HitShape.Origin): boolean
	if shape.kind ~= "Sphere" then
		return false
	end
	local position: Vector3 = origin.position
	local groundY = jimenOf(position)
	local model = matome(KEMURI_NAME, KEMURI_LIFETIME)
	model:SetAttribute("Radius", shape.radius)
	local endSize = shape.radius * KEMURI_SIZE_RATIO
	local tween = TweenInfo.new(KEMURI_LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tweens: { Tween } = {}
	for index = 1, KEMURI_COUNT do
		local angle = (index + math.random() * 0.5) / KEMURI_COUNT * math.pi * 2
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local function at(ratio: number, lift: number): CFrame
			local flat = position + direction * shape.radius * ratio
			return CFrame.new(flat.X, groundY + lift, flat.Z)
		end
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * KEMURI_START_SIZE
		part.CFrame = at(KEMURI_START_RATIO, KEMURI_START_LIFT)
		part.Color = SMOKE_COLOR
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = KEMURI_TRANSPARENCY
		mitameBuhin(part)
		part.Parent = model
		table.insert(
			tweens,
			TweenService:Create(part, tween, {
				CFrame = at(KEMURI_END_RATIO, KEMURI_END_LIFT),
				Size = Vector3.one * endSize,
				Transparency = 1,
			})
		)
	end
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	return true
end

-- 締めの衝撃（C6 の締めの球）の今までの見た目（KisekiHade が false のとき）。判定の球の中心の足もとの地面に、細い棒を並べた輪を
-- 判定の半径まで広げながら消す。球でなければ何も出さずに false を返す
local function shogekiMae(shape: HitShape.Shape, origin: HitShape.Origin): boolean
	if shape.kind ~= "Sphere" then
		return false
	end
	local position: Vector3 = origin.position
	local center = Vector3.new(position.X, jimenOf(position) + SHOGEKI_LIFT, position.Z)
	local model = matome(SHOGEKI_NAME, SHOGEKI_LIFETIME)
	model:SetAttribute("Radius", shape.radius)
	local tween = TweenInfo.new(SHOGEKI_LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tweens: { Tween } = {}
	-- 半径 radius の輪の、index 番目の棒の位置と長さ（隣の棒と少し重ねて隙間を見せない）
	local function bou(index: number, radius: number): (CFrame, Vector3)
		local angle = index / SHOGEKI_COUNT * math.pi * 2
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local length = 2 * math.pi * radius / SHOGEKI_COUNT * 1.1
		local cframe = CFrame.lookAt(center + outward * radius, center + outward * (radius + 1))
		return cframe, Vector3.new(length, SHOGEKI_THICKNESS, SHOGEKI_WIDTH)
	end
	for index = 1, SHOGEKI_COUNT do
		local startCFrame, startSize = bou(index, shape.radius * SHOGEKI_START_RATIO)
		local endCFrame, endSize = bou(index, shape.radius)
		local part = Instance.new("Part")
		part.Size = startSize
		part.CFrame = startCFrame
		part.Color = SHOGEKI_COLOR
		part.Material = Enum.Material.Neon
		part.Transparency = SHOGEKI_TRANSPARENCY
		mitameBuhin(part)
		part.Parent = model
		table.insert(tweens, TweenService:Create(part, tween, { CFrame = endCFrame, Size = endSize, Transparency = 1 }))
	end
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	return true
end

-- 命中の火花（Hibana.luau）の今までの見た目（KisekiHade が false のとき）。当たった体 model の中心から攻撃元 moto の側の縁に、
-- 攻撃元の側へ開く短い筋を一瞬出す。攻撃元が真上か同じ位置なら、体の中心から体の正面の側へ出す。部品は動かさず（複製を
-- 増やさない）、HIBANA_LIFETIME 秒で消す
local function hibanaMae(model: Model, moto: Vector3)
	local pivot = model:GetPivot()
	local position, toward = Hibana.ichiOf(pivot.Position, moto, HIBANA_OUT)
	local forward = toward or pivot.LookVector
	local base = CFrame.lookAt(position, position + Vector3.new(forward.X, 0, forward.Z))
	local container = matome(HIBANA_NAME, HIBANA_LIFETIME)
	container:SetAttribute("Ate", model.Name)
	for index, length in HIBANA_LENGTHS do
		-- 攻撃元の側を向けた向きを、左右と上下に回して開く
		local direction = (
			base
			* CFrame.Angles(0, math.rad(HIBANA_YAWS[index] + (math.random() - 0.5) * 20), 0)
			* CFrame.Angles(math.rad(HIBANA_PITCHES[index]), 0, 0)
		).LookVector
		local middle = position + direction * (length / 2)
		local streak = Instance.new("Part")
		streak.Size = Vector3.new(HIBANA_WIDTH, HIBANA_WIDTH, length)
		streak.CFrame = CFrame.lookAt(middle, middle + direction)
		streak.Color = HIBANA_COLOR
		streak.Material = Enum.Material.Neon
		mitameBuhin(streak)
		streak.Parent = container
	end
	container.Parent = workspace
end

-- 派手な版（#49 の PM判断 2026-10-30 23:32「刃の軌跡を、さらに派手でスタイリッシュに仕上げる」）。前段は抑え、当たった瞬間に
-- 強く光らせて素早く消し、通常の段の命中と締めの判定の命中（Config の HibanaHade 節の ShimeWaza）に対比を付ける。
-- どれも見た目だけで、判定・威力・攻撃回数・発生は変えない。輪と煙は判定の半径の中に収める（HibanaHade.luau）。
-- 火花は部品を動かさず部品ごとの秒で消し（Debris。背面の Studio でも消える）、煙玉と衝撃は今までと同じく TweenService で
-- 広げて Debris でも消す（背面の Studio では広がらない）。秒と大きさは見た目の値で、画面で確かめた値ではない

-- 将が倒れた時に、倒れる体の代わりに出す見た目（#588。Characters.luau の taore の種類 → 描く関数）。position は体の芯、
-- muki は体の向き。種類を足す時はここに行を足す（人物の ID・ステージの ID では分けない）
local TAORE: { [string]: (position: Vector3, muki: CFrame) -> () } =
	{
		-- 変わり身の丸太: 共通の煙（Vfx.smoke）の中から丸太が落ちて、前へ少し転がり、薄れて消える。丸太は体の向きに対して横向き。
		-- 見た目だけの固定の部品を Tween で動かす（当たり判定なし。体を消した後なので、台は丸太そのもの = 出る所にある。#428）
		Maruta = function(position: Vector3, muki: CFrame)
			local nagasa, futosa = 4.2, 1.5
			local ochiru, korogaru, nokosu, usureru = 0.35, 0.9, 1.6, 0.6
			Vfx.smoke(position)
			local yuka = jimenOf(position) + futosa / 2
			local _, yaw = muki:ToOrientation()
			local moto = CFrame.new(position.X, yuka, position.Z) * CFrame.Angles(0, yaw, 0)
			local model = matome("TaoreMaruta", ochiru + korogaru + nokosu + usureru + 0.5)
			local maruta = Instance.new("Part")
			maruta.Name = "Maruta"
			maruta.Shape = Enum.PartType.Cylinder
			maruta.Size = Vector3.new(nagasa, futosa, futosa)
			maruta.Material = Enum.Material.Wood
			maruta.Color = Color3.fromRGB(156, 99, 53)
			maruta.CFrame = moto * CFrame.new(0, math.max(position.Y - yuka, 0) + 1.5, 0) * CFrame.Angles(-1.2, 0, 0.5)
			mitameBuhin(maruta)
			maruta.Parent = model
			model.Parent = workspace
			local chakuchi = moto * CFrame.Angles(-2.2, 0, 0)
			-- 転がる距離は、回る角度 × 半径（滑って見えないように）
			local kaku = 2.4
			local tomaru = moto * CFrame.new(0, 0, -kaku * futosa / 2) * CFrame.Angles(-2.2 - kaku, 0, 0)
			TweenService:Create(
				maruta,
				TweenInfo.new(ochiru, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ CFrame = chakuchi }
			):Play()
			task.delay(ochiru, function()
				if maruta.Parent == nil then
					return
				end
				TweenService:Create(
					maruta,
					TweenInfo.new(korogaru, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ CFrame = tomaru }
				):Play()
			end)
			task.delay(ochiru + korogaru + nokosu, function()
				if maruta.Parent == nil then
					return
				end
				TweenService:Create(maruta, TweenInfo.new(usureru), { Transparency = 1 }):Play()
			end)
		end,
	}

-- 将が倒れた時の見た目 shurui（Characters.luau の taore）を、体の芯 position と向き muki に出す。出したら true。種類が nil か
-- 表に無ければ何もせず false（呼ぶ側は今までどおり体を倒す）
function Vfx.taore(shurui: string?, position: Vector3, muki: CFrame): boolean
	local egaku = if shurui then TAORE[shurui] else nil
	if not egaku then
		return false
	end
	egaku(position, muki)
	return true
end

-- 今の見た目が派手な版か（workspace の Attribute の KisekiHade が false でなければ派手な版）
function Vfx.hade(): boolean
	return HibanaHade.hadeOf(workspace:GetAttribute(HibanaHade.ATTRIBUTE))
end

-- 締めの強い当たりをもう出した判定（組の無い判定は判定ごとに最初の1体だけ。判定の表は当たった体で同じものを使う。弱い参照）と、
-- もう出した組（Hantei.kumi。出した時刻。AKUSENTO_NOKORI 秒より古い組は次に数えるときに消す）
local akusentoZumi: { [Hantei]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local akusentoKumi: { [string]: number } = {}
local AKUSENTO_NOKORI = 5

-- 判定 hantei の締めの当たりを強い当たりとして出したかと、出したと覚える
local function akusentoZumiOf(hantei: Hantei): boolean
	local kumi = hantei.kumi
	if not kumi then
		return akusentoZumi[hantei] == true
	end
	local now = os.clock()
	for key, at in akusentoKumi do
		if now - at > AKUSENTO_NOKORI then
			akusentoKumi[key] = nil
		end
	end
	return akusentoKumi[kumi] ~= nil
end

local function akusentoOboeru(hantei: Hantei)
	akusentoZumi[hantei] = true
	local kumi = hantei.kumi
	if kumi then
		akusentoKumi[kumi] = os.clock()
	end
end

-- 派手な版の C4 の煙玉と締めの火花が、重なりを抑えた版か（workspace の Attribute の KemuriChosei が false でなければ抑えた版）
function Vfx.chosei(): boolean
	return HibanaHade.choseiOf(workspace:GetAttribute(HibanaHade.CHOSEI_ATTRIBUTE))
end

-- 出した数を書く Folder（workspace の KogekiMitame。サーバーが作り、クライアントへも複製される）。Attribute は、
-- Hibana（出した火花の数。どの版も。最後に書く）・Tsujo と Shime（派手な版の通常と締めの火花）・Akusento（同じ技の1回の
-- 締めの最初の1体の強い当たり）・Mae（今までの見た目の火花）・Osaeta（Hibana 節の上限で出さなかった当たり）・ShimeAtari（締めの判定で
-- 当てた数。上限で火花を出さなかった分も含む）・Kemuri と KemuriShin と KemuriChosei（C4 の煙玉と、そのうち派手な版の炸裂の芯と、
-- そのうち重なりを抑えた版）・Shogeki（C6 の締めの衝撃）と、最後の火花の版（Hade）・技（Waza）・種類（Shurui。Tsujo・Shime・
-- Mae・Hikari）。Hikari は芯・暈・波紋を出さずに体を光らせただけの当たり、Sakuretsu と Hahen は前への鋭い炸裂と地面の破片
-- （どれもガードカウンターの閃きの案。#56）、Tsumeato は刃の正面の爪痕（#428）
local kirokuFolder: Folder? = nil
local kirokuKazu: { [string]: number } = {
	Hibana = 0,
	Tsujo = 0,
	Shime = 0,
	Akusento = 0,
	Mae = 0,
	Osaeta = 0,
	ShimeAtari = 0,
	Kemuri = 0,
	KemuriShin = 0,
	KemuriChosei = 0,
	Shogeki = 0,
	Hikari = 0,
	Sakuretsu = 0,
	Tsumeato = 0,
	Hahen = 0,
	Hanafubuki = 0,
}

local function kirokuOf(): Folder
	local folder = kirokuFolder
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = KIROKU_NAME
	for name, value in kirokuKazu do
		created:SetAttribute(name, value)
	end
	created.Parent = workspace
	kirokuFolder = created
	return created
end

-- 数を1つ足して Folder に書く
local function kazoeru(name: string)
	kirokuKazu[name] += 1
	kirokuOf():SetAttribute(name, kirokuKazu[name])
end

-- 見た目だけの光る部品（Neon）を作って parent に入れ、lifetime 秒で消す。iro は 0〜255 の赤・緑・青
local function hikari(
	parent: Instance,
	kind: Enum.PartType,
	size: Vector3,
	cframe: CFrame,
	iro: { number },
	transparency: number,
	lifetime: number
): BasePart
	local part = Instance.new("Part")
	part.Shape = kind
	part.Size = size
	part.CFrame = cframe
	part.Color = Color3.fromRGB(iro[1], iro[2], iro[3])
	part.Material = Enum.Material.Neon
	part.Transparency = transparency
	mitameBuhin(part)
	part.Parent = parent
	Debris:AddItem(part, lifetime)
	return part
end

-- 派手な版の命中の光。当たった体 model の攻撃元 moto の側の縁（今までと同じ所）に、明るい芯の閃光を一瞬出す。締めの判定
-- （hantei.shime）は、強い当たり（akusento。同じ技の1回の締めの最初の1体）なら大きな芯に金の暈を重ね、ほかの体は少し大きい
-- 芯だけにする。
-- C4 の煙玉の締めは、重なりを抑えた版（chosei）なら芯を小さく短くして暈を出さない（HibanaHade.hibanaOf）。波紋の種類（Hamon）と
-- 芯の位置（Ichi）を Attribute に書き、クライアントの HibanaController が波紋を描く。入れ物の Model は波紋の秒まで残す（光の
-- 0.05 秒ほどで消すと、送るのが詰まったサーバーではクライアントへ届く前に消え、波紋が出ないことがある。光は hikari がそれぞれ消す）
local function hibanaHade(model: Model, moto: Vector3, hantei: Hantei, chosei: boolean, akusento: boolean)
	local def = HibanaHade.hibanaOf(hantei.shime, hantei.mitame, chosei, akusento)
	local position: Vector3 = Hibana.ichiOf(model:GetPivot().Position, moto, HIBANA_OUT)
	local hamon = HibanaHade.hamonKeyOf(hantei.shime, akusento)
	local hamonDef = HibanaHade.hamonDefOf(hamon)
	local container =
		matome(HIBANA_NAME, math.max(def.ShinNokori, def.KasaNokori, if hamonDef then hamonDef.Nokori else 0))
	container:SetAttribute("Ate", model.Name)
	container:SetAttribute("Shurui", if hantei.shime then "Shime" else "Tsujo")
	container:SetAttribute("Waza", hantei.waza)
	container:SetAttribute("Shin", def.Shin)
	container:SetAttribute("Akusento", akusento)
	container:SetAttribute("Hamon", hamon)
	container:SetAttribute("Ichi", position)
	-- 酉花の技は、芯を毒の緑にし、紫の暈を添える（#141）
	local doku = if hantei.doku then Config.HibanaHade.Doku else nil
	local shinIro = if doku then doku.ShinIro else def.ShinIro
	hikari(container, Enum.PartType.Ball, Vector3.one * def.Shin, CFrame.new(position), shinIro, 0, def.ShinNokori)
	if def.Kasa > 0 then
		local size = Vector3.one * def.Kasa
		local kasaIro = if doku then doku.KasaIro else def.KasaIro
		local kasaToumei = if doku then doku.KasaToumei else def.KasaToumei
		hikari(container, Enum.PartType.Ball, size, CFrame.new(position), kasaIro, kasaToumei, def.KasaNokori)
	elseif doku and hantei.mitame ~= "Kemuri" and hantei.mitame ~= "Bakuen" then
		-- C4 の煙玉と爆煙は当たる数が多く、暈を出さない版のまま（煙が毒の色なので足さない）
		local size = Vector3.one * doku.Kasa
		hikari(
			container,
			Enum.PartType.Ball,
			size,
			CFrame.new(position),
			doku.KasaIro,
			doku.KasaToumei,
			doku.KasaNokori
		)
	end
	container.Parent = workspace
end

-- 踏ん張りの見た目（#99 の PM判断 2026-10-23。のけぞらない状態の上忍・首領と、のけぞりの窓（Hirumi）で踏ん張る間の
-- 上忍・首領が、地上で通常の当たりを受けて押し戻されずに耐えたとき。#99 の PM判断 2026-10-30）。足元 feet に体の半径 radius の輪を
-- 出して外へ広げながら消し、胸 chest から攻撃元の側 toward（水平の単位ベクトル）の体の縁に、琥珀の芯の光を一瞬出して、
-- 受け止めの波紋（Config の HibanaHade.Hamon.Funbari）をクライアントの HibanaController に描かせる（命中の光と波紋と同じ描き方）。
-- 前は交差した2枚の短い板（黄色い×）を出していた（#49 の PM判断 2026-11-01 10:17「黄色い×だけ残っている」で替えた）。
-- 体の Highlight は使わない（上忍と首領の型の予備動作の光を隠さないため）。見た目だけで、当たり判定は持たない
function Vfx.funbari(feet: Vector3, chest: Vector3, toward: Vector3, radius: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(FUNBARI_RING_THICKNESS, radius * 2, radius * 2)
	ring.CFrame = CFrame.new(feet + Vector3.new(0, FUNBARI_RING_THICKNESS, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = FUNBARI_COLOR
	ring.CastShadow = false
	flash(ring, FUNBARI_LIFETIME)
	local spread = (radius + FUNBARI_RING_SPREAD) * 2
	TweenService:Create(ring, TweenInfo.new(FUNBARI_LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(FUNBARI_RING_THICKNESS, spread, spread),
		Transparency = 1,
	}):Play()
	local flat = Vector3.new(toward.X, 0, toward.Z)
	if flat.Magnitude < 1e-6 then
		return
	end
	local position = chest + flat.Unit * (radius + FUNBARI_HAMON_OUT)
	local hamonDef = HibanaHade.hamonDefOf("Funbari")
	local container = matome(FUNBARI_NAME, math.max(FUNBARI_SHIN_NOKORI, if hamonDef then hamonDef.Nokori else 0))
	container:SetAttribute("Hamon", "Funbari")
	container:SetAttribute("Ichi", position)
	local iro = { FUNBARI_COLOR.R * 255, FUNBARI_COLOR.G * 255, FUNBARI_COLOR.B * 255 }
	hikari(container, Enum.PartType.Ball, Vector3.one * FUNBARI_SHIN, CFrame.new(position), iro, 0, FUNBARI_SHIN_NOKORI)
	container.Parent = workspace
end

-- 敵のガードで防いだ見た目（#108 の PM判断 2026-11-04 20:48）。胸 chest から攻撃元の側 toward（水平の単位ベクトル）の体の縁に、攻撃元を向いた青白い輪を
-- 広げながら消す（踏ん張りの足元の琥珀の輪と見分ける。当たった白い光と命中の火花は出さない）。見た目だけで、当たり判定は持たない
function Vfx.tekiGuard(chest: Vector3, toward: Vector3, radius: number)
	local flat = Vector3.new(toward.X, 0, toward.Z)
	if flat.Magnitude < 1e-6 then
		return
	end
	local position = chest + flat.Unit * (radius + TEKI_GUARD_OUT)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(TEKI_GUARD_THICKNESS, TEKI_GUARD_HAJIME, TEKI_GUARD_HAJIME)
	-- 円柱の軸（X）を攻撃元の方へ向ける
	ring.CFrame = CFrame.lookAt(position, position + flat.Unit) * CFrame.Angles(0, math.rad(90), 0)
	ring.Color = TEKI_GUARD_COLOR
	ring.CastShadow = false
	flash(ring, TEKI_GUARD_LIFETIME)
	TweenService:Create(ring, TweenInfo.new(TEKI_GUARD_LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(TEKI_GUARD_THICKNESS, TEKI_GUARD_HIROGARI, TEKI_GUARD_HIROGARI),
		Transparency = 1,
	}):Play()
end

-- 派手な版の煙玉の炸裂（C4）。今までより濃い灰色の外の玉を判定の半径の手前まで広げ、内に暗い玉を足して煙に厚みを付け、
-- 足もとの上に炸裂の芯（閃光が膨らんで消える）を一瞬出し、芯から刃の周りへ大きな波紋を広げる（クライアントが描く）。外の玉は
-- 今までと同じ秒で消し、敵を長く隠さない。外の玉の縁・芯・波紋は判定の半径の中（HibanaHade.kemuriOf・Config の Hamon.Kemuri）。値は chosei で、重なりを抑えた版（刃の体の周りに玉の縁を入れず、
-- 玉を薄く、内の玉と芯を早く消す）か抑える前の版（HibanaHade.kemuriDefOf）。球でなければ何も出さずに false を返す
local function kemuriHade(shape: HitShape.Shape, origin: HitShape.Origin, chosei: boolean, doku: boolean?): boolean
	if shape.kind ~= "Sphere" then
		return false
	end
	local def = HibanaHade.kemuriDefOf(chosei)
	local position: Vector3 = origin.position
	local groundY = jimenOf(position)
	local okisa = HibanaHade.kemuriOf(shape.radius, def)
	local model = matome(KEMURI_NAME, math.max(def.Nokori, def.UchiNokori, def.ShinNokori))
	-- 酉花の C4 は毒の煙（#141）
	local dokuIro = if doku then Config.HibanaHade.Doku else nil
	model:SetAttribute("Radius", shape.radius)
	model:SetAttribute("Hade", true)
	model:SetAttribute("Chosei", chosei)
	local tweens: { Tween } = {}
	-- 玉を count 個、判定の原点の足もとから kyori の距離まで広げ、直径 endSize まで膨らませて nokori 秒で消す。zure は並べる角度のずれ
	local function tama(
		count: number,
		kyori: number,
		endSize: number,
		toumei: number,
		iro: { number },
		zure: number,
		nokori: number
	)
		local tween = TweenInfo.new(nokori, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		for index = 1, count do
			local angle = (index + zure + math.random() * 0.5) / count * math.pi * 2
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local function at(distance: number, lift: number): CFrame
				local flat = position + direction * distance
				return CFrame.new(flat.X, groundY + lift, flat.Z)
			end
			local part = Instance.new("Part")
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.one * okisa.hajimeOkisa
			part.CFrame = at(okisa.hajime, KEMURI_START_LIFT)
			part.Color = Color3.fromRGB(iro[1], iro[2], iro[3])
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = toumei
			mitameBuhin(part)
			part.Parent = model
			table.insert(
				tweens,
				TweenService:Create(part, tween, {
					CFrame = at(kyori, KEMURI_END_LIFT),
					Size = Vector3.one * endSize,
					Transparency = 1,
				})
			)
		end
	end
	tama(
		def.Tama,
		okisa.soto,
		okisa.sotoOkisa,
		def.Toumei,
		(if dokuIro then dokuIro.KemuriIro else def.Iro),
		0,
		def.Nokori
	)
	tama(
		def.Uchi,
		okisa.uchi,
		okisa.uchiOkisa,
		def.UchiToumei,
		(if dokuIro then dokuIro.KemuriUchiIro else def.UchiIro),
		0.5,
		def.UchiNokori
	)
	-- 炸裂の芯
	local kiten = Vector3.new(position.X, groundY + def.ShinTakasa, position.Z)
	local shin = hikari(
		model,
		Enum.PartType.Ball,
		Vector3.one * def.ShinHajime,
		CFrame.new(kiten),
		(if dokuIro then dokuIro.KemuriShinIro else def.ShinIro),
		0,
		def.ShinNokori
	)
	table.insert(
		tweens,
		TweenService:Create(shin, TweenInfo.new(def.ShinNokori, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * okisa.shin,
			Transparency = 1,
		})
	)
	-- 芯から刃の周りへ大きな波紋（クライアントの HibanaController が描く）
	model:SetAttribute("Hamon", "Kemuri")
	model:SetAttribute("Ichi", kiten)
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	return true
end

-- 派手な版の締めの衝撃（C6 の締めの球）。判定の球の中心の足もとの地面に、太い金の輪を外の縁が判定の半径に来るまで広げ、
-- 少し遅れて白い細い輪を後から追わせる（輪は判定の半径の中。HibanaHade.shogekiOf。体の中心の高さの一閃は #49 の PM判断
-- 2026-11-01 09:40 で消した）。球でなければ何も出さずに false を返す
local function shogekiHade(shape: HitShape.Shape, origin: HitShape.Origin): boolean
	if shape.kind ~= "Sphere" then
		return false
	end
	local def = Config.HibanaHade.Shogeki
	local position: Vector3 = origin.position
	local center = Vector3.new(position.X, jimenOf(position) + SHOGEKI_LIFT, position.Z)
	local wa, nami = HibanaHade.shogekiOf(shape.radius)
	local model = matome(SHOGEKI_NAME, def.Nokori + def.NamiOkure)
	model:SetAttribute("Radius", shape.radius)
	model:SetAttribute("Hade", true)
	model:SetAttribute("Soto", wa + def.Haba / 2)
	local tweens: { Tween } = {}
	-- count 本の棒の輪を、半径 kara から made まで広げながら消す（okure 秒遅れて広げ始める）
	local function waOf(
		count: number,
		haba: number,
		kara: number,
		made: number,
		iro: { number },
		toumei: number,
		okure: number
	)
		local info = TweenInfo.new(def.Nokori, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, okure)
		-- 半径 radius の輪の、index 番目の棒の位置と大きさ（隣の棒と少し重ねて隙間を見せない）
		local function bou(index: number, radius: number): (CFrame, Vector3)
			local angle = index / count * math.pi * 2
			local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local length = 2 * math.pi * radius / count * 1.1
			local cframe = CFrame.lookAt(center + outward * radius, center + outward * (radius + 1))
			return cframe, Vector3.new(length, def.Atsumi, haba)
		end
		for index = 1, count do
			local startCFrame, startSize = bou(index, kara)
			local endCFrame, endSize = bou(index, made)
			local part = Instance.new("Part")
			part.Size = startSize
			part.CFrame = startCFrame
			part.Color = Color3.fromRGB(iro[1], iro[2], iro[3])
			part.Material = Enum.Material.Neon
			part.Transparency = toumei
			mitameBuhin(part)
			part.Parent = model
			table.insert(
				tweens,
				TweenService:Create(part, info, { CFrame = endCFrame, Size = endSize, Transparency = 1 })
			)
		end
	end
	local hajime = shape.radius * def.Hajime
	waOf(def.Wa, def.Haba, hajime, wa, def.Iro, def.Toumei, 0)
	waOf(def.Nami, def.NamiHaba, hajime / 2, nami, def.NamiIro, def.NamiToumei, def.NamiOkure)
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	return true
end

-- 花吹雪（結の型。Config.luau の判定の Mitame の Hanafubuki。#208）。扇形は判定の原点から前へ、輪は中心から全周へ、
-- 花びらを判定の端まで舞わせて落とす。サーバーは見えない部品 1 つ（位置と向き）と値（届く距離・開き・枚数）を置くだけで、
-- 花びらの形の部品は各端末の HanabiraController が舞わせる。部品にはきらめきの粒の発生器も付け、花びらの間の光として
-- 1 回だけ少し出して消す（粒は各端末が描く）。扇形と輪でなければ何も出さずに false
function Vfx.hanafubuki(shape: HitShape.Shape, origin: HitShape.Origin): boolean
	if shape.kind ~= "Sector" and shape.kind ~= "Ring" then
		return false
	end
	local def = Config.Kata.Hanafubuki
	local wa = shape.kind == "Ring"
	local todoku = if shape.kind == "Ring" then shape.outer elseif shape.kind == "Sector" then shape.radius else 0
	local hirogari = if shape.kind == "Sector" then shape.angle / 2 else 180
	local position: Vector3 = origin.position
	local look: Vector3 = origin.look
	-- 花びらが舞っている間は、飛び道具の射線を遮る（#402。親 #398「結の桜吹雪が射線を遮る」）。遮る領域の窓口へ、判定と同じ
	-- 扇か輪を登録するだけで、型・当たり・見た目は変えない
	Saegiri.toroku({
		x = position.X,
		z = position.Z,
		hankei = todoku,
		mukiX = look.X,
		mukiZ = look.Z,
		hirogari = if wa then nil else hirogari,
	}, Config.Tobidogu.HanafubukiSaegiri)
	local HANAFUBUKI_DASU = 0.2
	local model =
		matome("Hanafubuki", math.max(def.Jumyo + HANAFUBUKI_DASU, def.Hanabira.Dasu + def.Hanabira.Jumyo) + 0.5)
	model:SetAttribute("Radius", todoku)
	model:SetAttribute("Wa", wa)
	-- 各端末の HanabiraController が、この値と部品の向きから花びらの形の部品を舞わせる（#208 の追加分）
	model:SetAttribute("Hirogari", hirogari)
	model:SetAttribute("Takasa", def.Takasa)
	model:SetAttribute("Hanabira", if wa then def.Hanabira.WaKazu else def.Hanabira.Kazu)
	local part = Instance.new("Part")
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.CFrame = CFrame.lookAt(
		Vector3.new(position.X, jimenOf(position) + def.Takasa, position.Z),
		Vector3.new(position.X + look.X, jimenOf(position) + def.Takasa, position.Z + look.Z)
	)
	mitameBuhin(part)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.EmissionDirection = Enum.NormalId.Front
	-- 粒は残る秒の間に判定の端まで届く（抵抗で減る分を見込んで少し速く出す）
	emitter.Lifetime = NumberRange.new(def.Jumyo * 0.7, def.Jumyo)
	emitter.Speed = NumberRange.new(todoku / def.Jumyo * 0.9, todoku / def.Jumyo * 1.5)
	emitter.Drag = 1.2
	emitter.SpreadAngle = Vector2.new(14, hirogari)
	emitter.Acceleration = Vector3.new(0, -def.Ochiru, 0)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-220, 220)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, def.Okisa * 0.6),
		NumberSequenceKeypoint.new(0.3, def.Okisa),
		NumberSequenceKeypoint.new(1, def.Okisa * 0.4),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(
		Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3]),
		Color3.fromRGB(def.Iro2[1], def.Iro2[2], def.Iro2[3])
	)
	emitter.LightEmission = 0.35
	emitter.LightInfluence = 0
	-- 作った直後の Emit は、発生器が端末へ写る前に呼ばれて粒が出ないことがある（2026-11-29 の Studio で 1 粒も写らなかった）ので、
	-- 写る値（Rate・Enabled）で短い間だけ出して止める。HANAFUBUKI_DASU 秒で数のぶんを出し切る
	emitter.Rate = (if wa then def.WaKazu else def.Kazu) / HANAFUBUKI_DASU
	emitter.Enabled = true
	emitter.Parent = part
	part.Parent = model
	model.Parent = workspace
	task.delay(HANAFUBUKI_DASU, function()
		emitter.Enabled = false
	end)
	kazoeru("Hanafubuki")
	return true
end

-- 煙玉の炸裂（C4。Config.luau の判定の Mitame の Kemuri）。派手な版（重なりを抑えた版か抑える前の版）か今までの見た目を出して
-- 数える。出したら true
function Vfx.kemuri(shape: HitShape.Shape, origin: HitShape.Origin, doku: boolean?): boolean
	local hade = Vfx.hade()
	local chosei = Vfx.chosei()
	local shown = if hade then kemuriHade(shape, origin, chosei, doku) else kemuriMae(shape, origin)
	if shown then
		if hade then
			kazoeru("KemuriShin")
			if chosei then
				kazoeru("KemuriChosei")
			end
		end
		kazoeru("Kemuri")
	end
	return shown
end

-- 締めの衝撃（C6 の締めの球。Mitame の Shogeki）。派手な版か今までの見た目を出して数える。出したら true
function Vfx.shogeki(shape: HitShape.Shape, origin: HitShape.Origin): boolean
	if not Vfx.hade() then
		local shown = shogekiMae(shape, origin)
		if shown then
			kazoeru("Shogeki")
		end
		return shown
	end
	local shown = shogekiHade(shape, origin)
	if shown then
		kazoeru("Shogeki")
	end
	return shown
end

-- 当たりの所に立つ火柱（#544。判定の見た目 Hibashira）の目印を、判定の中心の地面に置く。見えない部品にタグと半径・色の Attribute を
-- 付けるだけで、柱は各クライアントの Hibashira が自分の画面に立てる（操作キャラの手前に重なる柱をその画面だけで透かす。#307）。
-- 内の穴の無い輪か球でなければ置かず false を返す
function Vfx.hibashira(shape: HitShape.Shape, origin: HitShape.Origin, iro: { number }?): boolean
	local hankei: number
	if shape.kind == "Ring" and shape.inner <= 0 then
		hankei = shape.outer
	elseif shape.kind == "Sphere" then
		hankei = shape.radius
	else
		return false
	end
	local def = Config.Kata.Hibashira
	local position: Vector3 = origin.position
	local part = Instance.new("Part")
	part.Name = "Hibashira"
	part.Size = Vector3.one * 0.05
	part.CFrame = CFrame.new(position.X, jimenOf(position), position.Z)
	part.Transparency = 1
	mitameBuhin(part)
	local rgb = iro or def.Iro
	part:SetAttribute(HibashiraMitame.HANKEI, hankei)
	part:SetAttribute(HibashiraMitame.IRO, Color3.fromRGB(rgb[1], rgb[2], rgb[3]))
	part:AddTag(HibashiraMitame.TAG)
	part.Parent = workspace
	Debris:AddItem(part, def.Mejirushi)
	return true
end

-- 噴き上がる板1枚の、根元の位置と外の向きと横と奥の幅と遅れの秒
type Ita = { ichi: Vector3, muki: Vector3, yoko: number, oku: number, okure: number }

-- 地面から噴き上がる衝撃（アトザの型。Config.luau の判定の Mitame の Funshutsu と Kata 節の Funshutsu。#108）。輪は判定の輪の幅の中に、箱は判定の箱の中に
-- 板を立て、上へ伸ばしながら消す。判定の面の外には出さず、体からは何も出さない。箱は根元から先へ少しずつ遅らせる。輪か箱でなければ描かず false を返す。
-- 輪の板は、内側の半径で測った列ごとに半分ずらす（同心円の衝撃波の輪を幅ごとに描いても、板の切れ目が放射状に並ばない）
function Vfx.funshutsu(shape: HitShape.Shape, origin: HitShape.Origin): boolean
	local def = Config.Kata.Funshutsu
	local position: Vector3 = origin.position
	local ita: { Ita } = {}
	if shape.kind == "Ring" then
		local retsu = if shape.outer - shape.inner > def.RetsuHaba then 2 else 1
		local haba = (shape.outer - shape.inner) / retsu
		local zure = math.floor(shape.inner / haba)
		for r = 1, retsu do
			local radius = shape.inner + haba * (r - 0.5)
			local shuu = 2 * math.pi * radius
			local count = math.clamp(math.ceil(shuu / def.Kankaku), 4, def.Kazu)
			for i = 1, count do
				local angle = (i + ((r + zure) % 2) / 2) / count * math.pi * 2
				local muki = Vector3.new(math.cos(angle), 0, math.sin(angle))
				table.insert(ita, {
					ichi = position + muki * radius,
					muki = muki,
					yoko = shuu / count * def.Ume,
					oku = haba * def.Ume,
					okure = 0,
				})
			end
		end
	elseif shape.kind == "Box" then
		local muki = forwardOf(origin)
		local count = math.clamp(math.ceil(shape.range / def.Kankaku), 2, def.Kazu)
		for i = 1, count do
			table.insert(ita, {
				ichi = position + muki * (shape.range * (i - 0.5) / count),
				muki = muki,
				yoko = shape.width * def.Ume,
				oku = shape.range / count * def.Ume,
				okure = def.Okure * (i - 1) / count,
			})
		end
	else
		return false
	end
	local model = matome("Funshutsu", def.Nokori + def.Okure)
	local tweens: { Tween } = {}
	for _, one in ita do
		local ichi = Vector3.new(one.ichi.X, jimenOf(one.ichi), one.ichi.Z)
		local part = Instance.new("Part")
		part.Size = Vector3.new(one.yoko, SHOGEKI_THICKNESS, one.oku)
		part.CFrame = CFrame.lookAt(ichi, ichi + one.muki)
		part.Color = Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
		part.Material = Enum.Material.Neon
		part.Transparency = def.Toumei
		mitameBuhin(part)
		part.Parent = model
		local info = TweenInfo.new(def.Nokori, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, one.okure)
		table.insert(
			tweens,
			TweenService:Create(part, info, {
				Size = Vector3.new(one.yoko, def.Takasa, one.oku),
				CFrame = CFrame.lookAt(
					ichi + Vector3.yAxis * def.Takasa / 2,
					ichi + Vector3.yAxis * def.Takasa / 2 + one.muki
				),
				Transparency = 1,
			})
		)
	end
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	return true
end

-- 前への鋭い炸裂（ガードカウンターの閃きの案の刃。#56 の PM判断 2026-11-10）。判定の原点 origin の前の地面の少し上から、先の尖った細い
-- 光の筋（根元が太く先が 0 の Beam。カメラへ向ける）を判定の扇の中へ伸ばして、細らせて消す。筋の向きと長さは
-- GuardCounterEnshutsu.sakuretsuOf（扇の中に収まる）。玉・輪・煙は出さない。出したら true
function Vfx.sakuretsu(origin: HitShape.Origin, toge: { GuardCounterEnshutsu.Toge }): boolean
	if #toge == 0 then
		return false
	end
	local def = Config.GuardCounter.Hirameki.Sakuretsu
	local position: Vector3 = origin.position
	local forward = forwardOf(origin)
	local y = jimenOf(position) + def.Uki
	local model = matome(GuardCounterEnshutsu.SAKURETSU, def.Nokori + 0.05)
	model:SetAttribute("Kazu", #toge)
	-- 点の Attachment を付ける台（判定の原点。Attachment の位置は台からの差で書く）
	local dai = daiWoOku(model, position)
	local color = ColorSequence.new(
		Color3.fromRGB(def.ShinIro[1], def.ShinIro[2], def.ShinIro[3]),
		Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
	)
	local nobi = TweenInfo.new(def.Nobi, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local hosoru = TweenInfo.new(def.Nokori, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local agari = math.tan(math.rad(def.Agari))
	local tweens: { Tween } = {}
	local tooi = 0
	for _, hon in toge do
		local muki = CFrame.fromAxisAngle(Vector3.yAxis, -math.rad(hon.yaw)):VectorToWorldSpace(forward)
		local moto = Vector3.new(position.X, y, position.Z) + forward * hon.moto
		local ne = Instance.new("Attachment")
		ne.Position = moto + muki * hon.kara - position
		ne.Parent = dai
		local saki = Instance.new("Attachment")
		saki.Position = ne.Position + muki * 0.1
		saki.Parent = dai
		local beam = Instance.new("Beam")
		beam.Attachment0 = ne
		beam.Attachment1 = saki
		beam.Width0 = def.Haba
		beam.Width1 = 0
		beam.Color = color
		beam.Transparency = NumberSequence.new(def.Toumei)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Parent = dai
		local nagasa = hon.made - hon.kara
		local owari = moto + muki * hon.made + Vector3.new(0, nagasa * agari, 0)
		table.insert(tweens, TweenService:Create(saki, nobi, { Position = owari - position }))
		table.insert(tweens, TweenService:Create(beam, hosoru, { Width0 = 0 }))
		tooi = math.max(tooi, (Vector3.new(owari.X, position.Y, owari.Z) - position).Magnitude)
	end
	-- 一番遠い先の、判定の原点からの水平の距離（判定の半径の中かを Studio で確かめる）
	model:SetAttribute("Tooi", tooi)
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	kazoeru("Sakuretsu")
	return true
end

-- 正面の爪痕（ガードカウンターの閃きの案の刃。#428 の PM判断 2026-12-08）。判定の原点 origin の前に、斜めの太い裂け目を平行に並べて
-- 一度に出す。裂け目1本は、真ん中が太く両端が尖る光の帯（真ん中から両端へ細る Beam 2 本。カメラへ向ける）で、体に近い端は地面の
-- 少し上、遠い端は胸の高さ。Tamotsu 秒だけ太さを保ってから細らせて Nokori 秒で消す。裂け目の位置は GuardCounterEnshutsu.tsumeatoOf
-- （判定の扇の中に収まる）。1 回に Beam は裂け目の数の 2 倍だけで、粒・玉・輪・煙は出さない。出したら true
function Vfx.tsumeato(origin: HitShape.Origin, kizu: { GuardCounterEnshutsu.Kizu }): boolean
	if #kizu == 0 then
		return false
	end
	local def = Config.GuardCounter.Hirameki.Tsumeato
	local position: Vector3 = origin.position
	local forward = forwardOf(origin)
	local migi = forward:Cross(Vector3.yAxis)
	local model = matome(GuardCounterEnshutsu.TSUMEATO, def.Nokori + 0.05)
	model:SetAttribute("Kazu", #kizu)
	-- 点の Attachment を付ける台（判定の原点。Attachment の位置は台からの差で書く）
	local dai = daiWoOku(model, position)
	-- 真ん中（白い芯の色）から尖った端（刃の水色）へ
	local color = ColorSequence.new(
		Color3.fromRGB(def.ShinIro[1], def.ShinIro[2], def.ShinIro[3]),
		Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
	)
	local hosoru = TweenInfo.new(
		math.max(def.Nokori - def.Tamotsu, 0.01),
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In,
		0,
		false,
		def.Tamotsu
	)
	local tweens: { Tween } = {}
	local tooi = 0
	for _, hon in kizu do
		local motoFlat = position + migi * hon.motoMigi + forward * hon.motoMae
		local sakiFlat = position + migi * hon.sakiMigi + forward * hon.sakiMae
		local moto = Vector3.new(motoFlat.X, jimenOf(motoFlat) + def.Uki, motoFlat.Z)
		local saki = Vector3.new(sakiFlat.X, jimenOf(sakiFlat) + def.Takasa, sakiFlat.Z)
		local naka = Instance.new("Attachment")
		naka.Position = (moto + saki) / 2 - position
		naka.Parent = dai
		for _, hashi in { moto, saki } do
			local togari = Instance.new("Attachment")
			togari.Position = hashi - position
			togari.Parent = dai
			local beam = Instance.new("Beam")
			beam.Attachment0 = naka
			beam.Attachment1 = togari
			beam.Width0 = def.Haba
			beam.Width1 = 0
			beam.Color = color
			beam.Transparency = NumberSequence.new(def.Toumei)
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Parent = dai
			table.insert(tweens, TweenService:Create(beam, hosoru, { Width0 = 0 }))
			tooi = math.max(tooi, (Vector3.new(hashi.X, position.Y, hashi.Z) - position).Magnitude)
		end
	end
	-- 一番遠い端の、判定の原点からの水平の距離（判定の半径の中かを Studio で確かめる）
	model:SetAttribute("Tooi", tooi)
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	kazoeru("Tsumeato")
	return true
end

-- 地面の短い破片（ガードカウンターの閃きの案の金鬼。#56 の PM判断 2026-11-10）。判定の原点 origin の前の地面から、小さい石の欠片を
-- 跳ね上げて少し外へ動かし、回しながら Nokori 秒で消す。欠片の位置と大きさは GuardCounterEnshutsu.hahenOf（判定の扇の中に収まる）。
-- 光らせず（Neon にしない）、玉・輪は出さない。出したら true
function Vfx.hahen(origin: HitShape.Origin, kakera: { GuardCounterEnshutsu.Kakera }): boolean
	if #kakera == 0 then
		return false
	end
	local def = Config.GuardCounter.Hirameki.Hahen
	local position: Vector3 = origin.position
	local forward = forwardOf(origin)
	local groundY = jimenOf(position)
	local model = matome(GuardCounterEnshutsu.HAHEN, def.Nokori + 0.05)
	model:SetAttribute("Kazu", #kakera)
	local info = TweenInfo.new(def.Nokori, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tweens: { Tween } = {}
	local tooi = 0
	for index, ko in kakera do
		local muki = CFrame.fromAxisAngle(Vector3.yAxis, -math.rad(ko.yaw)):VectorToWorldSpace(forward)
		local flat = position + muki * ko.kyori
		local hajime = Vector3.new(flat.X, groundY + ko.okisa / 2, flat.Z)
		local owari = hajime + muki * def.Tobi + Vector3.new(0, def.Agari * (0.6 + 0.4 * (index % 2)), 0)
		local part = Instance.new("Part")
		part.Size = Vector3.new(ko.okisa, ko.okisa * 0.7, ko.okisa * 1.2)
		part.CFrame = CFrame.lookAt(hajime, hajime + muki) * CFrame.Angles(0, math.rad(index * 47), 0)
		part.Color = Color3.fromRGB(def.Iro[1], def.Iro[2], def.Iro[3])
		part.Material = Enum.Material.Slate
		mitameBuhin(part)
		part.Parent = model
		local kaiten = math.rad(def.Kaiten) * (if index % 2 == 0 then -1 else 1)
		table.insert(
			tweens,
			TweenService:Create(part, info, {
				CFrame = CFrame.lookAt(owari, owari + muki) * CFrame.Angles(kaiten, math.rad(index * 47), kaiten / 2),
				Transparency = 1,
			})
		)
		tooi = math.max(tooi, (Vector3.new(owari.X, position.Y, owari.Z) - position).Magnitude + ko.okisa / 2)
	end
	-- 一番遠い欠片の縁の、判定の原点からの水平の距離（判定の半径の中かを Studio で確かめる）
	model:SetAttribute("Tooi", tooi)
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	kazoeru("Hahen")
	return true
end

-- 命中の火花（Hibana.luau。CombatService が当てたと決めた体にだけ、Hibana 節の上限の中で呼ぶ）。当たった体 model に、攻撃元 moto
-- の側の火花を、派手な版（判定 hantei の締めかどうかで強さを分ける）か今までの見た目で出して数える
function Vfx.hibana(model: Model, moto: Vector3, hantei: Hantei)
	local hade = Vfx.hade()
	local shurui
	if hantei.hikari then
		-- 当てた体を光らせるだけ（Vfx.hit）。芯・暈・波紋・筋は出さない
		shurui = "Hikari"
		kazoeru(shurui)
	elseif hade then
		local akusento = HibanaHade.akusentoOf(hantei.shime, hantei.mitame, akusentoZumiOf(hantei))
		if akusento then
			akusentoOboeru(hantei)
		end
		hibanaHade(model, moto, hantei, Vfx.chosei(), akusento)
		shurui = if hantei.shime then "Shime" else "Tsujo"
		kazoeru(shurui)
		if akusento then
			kazoeru("Akusento")
		end
	else
		hibanaMae(model, moto)
		shurui = "Mae"
		kazoeru(shurui)
	end
	if hantei.shime then
		kazoeru("ShimeAtari")
	end
	local folder = kirokuOf()
	folder:SetAttribute("Hade", hade)
	folder:SetAttribute("Waza", hantei.waza)
	folder:SetAttribute("Shurui", shurui)
	kazoeru("Hibana")
end

-- 当てたが、火花の数の上限（Hibana 節）で火花を出さなかった判定 hantei の当たりを数える
function Vfx.osaeta(hantei: Hantei)
	kazoeru("Osaeta")
	if hantei.shime then
		kazoeru("ShimeAtari")
	end
end

return Vfx
