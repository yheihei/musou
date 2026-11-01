--!strict
-- 仮エフェクト。本番アセットに差し替えるまでの目印として半透明パーツを一瞬出す。
-- 上忍と首領の型の予備動作（地面に描く判定の範囲と、体の光）も、予備動作の間だけ出す。
-- パーツはどれも固定し、当たり判定・接触・空間クエリから外す（プレイヤーにも個体にも当たらない）。
-- 判定に見た目（Config.luau の判定の Mitame）があれば、仮エフェクトの代わりに Vfx.mitame で出す（#49。今は手裏剣セットの
-- 手裏剣を投げる直線（3段目・5段目・C5・C6）で、武器の手裏剣のモデルを判定1つにつき1枚写して飛ばす。描くのはクライアントの
-- NageShurikenController で、Vfx.mitame は描かずに仮エフェクトだけを止める）。斬る・蹴る判定の Kiseki もクライアントの
-- KisekiController が手足に軌跡を引くので描かず（手足を動かすモーションの無い体は、CombatService が Vfx.mitame を呼ばずに
-- 仮エフェクトを出す。Kiseki.ugokuOf）、C4 の煙玉の Kemuri と C6 の締めの Shogeki はここで描く。命中には火花（Vfx.hibana）を添える。
-- 命中の火花・C4 の煙玉・C6 の締めの衝撃には、派手な版（#49 の PM判断 2026-10-30 23:32。値は Config.luau の HibanaHade 節、
-- 決め方は HibanaHade.luau）がある。workspace の Attribute の KisekiHade が false なら今までの見た目（hibanaMae・kemuriMae・
-- shogekiMae）、nil か true なら派手な版を出す。派手な版の C4 の煙玉と C4 の締めの火花は、Attribute の KemuriChosei が false なら
-- 重なりを抑える前の版（#49 の PM判断 2026-10-31 11:45 の比較。Config の KemuriKyu）にする。派手な版の命中の線は、Attribute の
-- HibanaKata（#49 の PM判断 2026-11-01 08:58。HibanaHade.kataOf）で、Suji なら今までの筋・一閃・C4 の芯から散る筋・C6 の一閃を出し、
-- Hikari（既定）と Tobichiri は出さずに光だけにして、締めの判定は判定ごとの最初の1体だけ強く光らせる。Tobichiri は火花の Model に
-- 飛び散る火花の種類・位置・向きを書き、クライアントの HibanaController が外へ飛んで細りながら消える火花を描く。出した数は
-- workspace の Folder の KogekiMitame の Attribute に書く（kazoeru）

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Buki = require(ReplicatedStorage.Shared.Buki)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Hibana = require(ReplicatedStorage.Shared.Hibana)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)
local HitShape = require(ReplicatedStorage.Shared.HitShape)

local Vfx = {}

-- 当てたと決めた判定（命中の火花の派手な版で、攻撃の向きを決め、締めの一閃を判定の形の中に収めるのに使う）。
-- shime は締めの判定か（HibanaHade.isShime）、waza は記録に書く技（「ChargeKogeki 6」の形）、mitame は判定の見た目
-- （C4 の煙玉 Kemuri の締めの火花の芯と暈を替える。HibanaHade.hibanaOf）
export type Hantei = {
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	shime: boolean,
	waza: string,
	mitame: Config.Mitame?,
}

-- 扇を描く板の間隔（度）
local SECTOR_STEP = 20
-- 飛び道具の大きさ（スタッド）
local PROJECTILE_SIZE = Vector3.new(1.4, 0.2, 1.4)
-- 金属の刃の色・太さ・高さの範囲・並べる間隔（スタッド）・突き出す秒数・残す秒数
local BLADE_COLOR = Color3.fromRGB(200, 200, 215)
local BLADE_WIDTH = 0.8
local BLADE_MIN_HEIGHT = 3
local BLADE_MAX_HEIGHT = 6
local BLADE_SPACING = 2.5
local BLADE_RISE_TIME = 0.1
local BLADE_LIFETIME = 0.5
-- 刃を出す地面が見つからないとき、判定の原点から下げる高さ（スタッド）
local BLADE_FALLBACK_DROP = 3
-- 予備動作で地面に描く判定の範囲の板の厚み・地面から浮かせる高さ（スタッド）・透明度
local AREA_THICKNESS = 0.2
local AREA_LIFT = 0.15
local AREA_TRANSPARENCY = 0.55
-- 予備動作で扇と輪の範囲を描く棒の間隔（度）と太さ（スタッド）
local AREA_STEP = 10
local AREA_BAR_WIDTH = 0.5
-- 予備動作で光らせる体の塗りの透明度
local GLOW_FILL_TRANSPARENCY = 0.45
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
local FUNBARI_SPARK_LENGTH = 2.2
local FUNBARI_SPARK_WIDTH = 0.25
local FUNBARI_SPARK_OUT = 0.3
local FUNBARI_LIFETIME = 0.2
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
-- 派手な版（#49 の PM判断 2026-10-30 23:32。値は Config.luau の HibanaHade 節）。出した数を書く Folder の名前（workspace の子）・
-- 火花の筋の左右の角度の揺らぎの幅（度）・筋を芯から離して出し始める距離（スタッド）・一閃に重ねる淡い光の板の厚み（スタッド）・
-- 煙玉の芯から散る筋の上向きの角度（度。筋の順に繰り返す）
local KIROKU_NAME = "KogekiMitame"
local SUJI_YURE = 16
local SUJI_HANARE = 0.2
local KASA_ATSUMI = 0.05
local KEMURI_SUJI_AGE = { 12, 30, 20, 40 }

local function flash(part: BasePart, lifetime: number)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Transparency = 0.4
	part.Parent = workspace
	Debris:AddItem(part, lifetime)
end

-- 原点から direction の向きに length だけ延びる板
local function bar(from: Vector3, direction: Vector3, length: number, width: number, color: Color3)
	local center = from + direction * (length / 2)
	local part = Instance.new("Part")
	part.Size = Vector3.new(width, 0.4, length)
	part.CFrame = CFrame.lookAt(center, center + direction)
	part.Color = color
	flash(part, 0.12)
end

function Vfx.ring(center: Vector3, radius: number, color: Color3)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.4, radius * 2, radius * 2)
	part.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = color
	flash(part, 0.18)
end

-- 原点の向きの水平成分
local function forwardOf(origin: HitShape.Origin): Vector3
	local flat = Vector3.new(origin.look.X, 0, origin.look.Z)
	return if flat.Magnitude > 1e-6 then flat.Unit else Vector3.new(0, 0, -1)
end

-- 判定の形に合わせた仮エフェクト。直線は飛び道具が前へ飛ぶ
function Vfx.shape(shape: HitShape.Shape, origin: HitShape.Origin, color: Color3)
	local position: Vector3 = origin.position
	local forward = forwardOf(origin)

	if shape.kind == "Box" then
		bar(position, forward, shape.range, shape.width, color)
	elseif shape.kind == "Sphere" then
		Vfx.ring(position, shape.radius, color)
	elseif shape.kind == "Sector" then
		local steps = math.max(math.ceil(shape.angle / SECTOR_STEP), 2)
		for i = 0, steps do
			local angle = math.rad(-shape.angle / 2 + shape.angle * i / steps)
			local direction = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(forward)
			bar(position, direction, shape.radius, 0.6, color)
		end
	elseif shape.kind == "Ring" then
		Vfx.ring(position, shape.outer, color)
	else
		local projectile = Instance.new("Part")
		projectile.Size = PROJECTILE_SIZE
		projectile.CFrame = CFrame.lookAt(position, position + forward)
		projectile.Color = color
		local seconds = shape.length / shape.speed
		flash(projectile, seconds)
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
function Vfx.mitame(mitame: Config.Mitame, shape: HitShape.Shape, origin: HitShape.Origin): boolean
	if mitame == "Shuriken" then
		return shuriken(shape, origin)
	end
	-- 斬る・蹴る判定は、クライアントが技の手足に軌跡を引く（KisekiController）ので、サーバーは何も描かない（軌跡を引かない体には
	-- CombatService がここを呼ばずに仮エフェクトを出す）
	if mitame == "Kiseki" then
		return true
	elseif mitame == "Kemuri" then
		return Vfx.kemuri(shape, origin)
	elseif mitame == "Shogeki" then
		return Vfx.shogeki(shape, origin)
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

-- 判定の範囲を地面に描く（上忍と首領の型の予備動作）。高さ groundY の地面に薄い板で描き、lifetime 秒で消す。
-- 箱と直線は前へ延びる板、球と周り全体の扇は円板、扇は原点から放射状の棒、輪は内側から外側への棒で描く。描いた板を返す
function Vfx.area(
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	groundY: number,
	color: Color3,
	lifetime: number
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
	local function disc(radius: number)
		local size = Vector3.new(AREA_THICKNESS, radius * 2, radius * 2)
		local cframe = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
		table.insert(parts, plate(size, cframe, color, lifetime, Enum.PartType.Cylinder))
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
	elseif shape.kind == "Line" then
		strip(center, forward, shape.length, shape.width)
	elseif shape.kind == "Ring" then
		if shape.inner <= 0 then
			disc(shape.outer)
		else
			spokes(0, 360 - AREA_STEP, shape.inner, shape.outer)
		end
	elseif shape.kind == "Sector" and shape.angle < 360 then
		spokes(-shape.angle / 2, shape.angle / 2, 0, shape.radius)
	else
		-- 球と、周り全体の扇
		disc(shape.radius)
	end
	return parts
end

-- 体を光らせる（上忍と首領の型の予備動作）。lifetime 秒で消す。付けた Highlight を返す
function Vfx.glow(model: Model, color: Color3, lifetime: number): Highlight
	local highlight = Instance.new("Highlight")
	highlight.FillColor = color
	highlight.FillTransparency = GLOW_FILL_TRANSPARENCY
	highlight.OutlineColor = color
	highlight.OutlineTransparency = 0
	highlight.Parent = model
	Debris:AddItem(highlight, lifetime)
	return highlight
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

-- 金属の刃の仮エフェクト（金遁）。輪の内側と外側の半径の間に、地面から刃を突き出す。輪でない形は形のとおりに描く
function Vfx.blades(shape: HitShape.Shape, origin: HitShape.Origin)
	if shape.kind ~= "Ring" then
		Vfx.shape(shape, origin, BLADE_COLOR)
		return
	end
	local position: Vector3 = origin.position
	local middle = (shape.inner + shape.outer) / 2
	local count = math.clamp(math.floor(2 * math.pi * math.max(middle, 1) / BLADE_SPACING), 6, 48)
	-- 地面の高さは刃ごとに光線を当てて引く。地面が無ければ警告を出さずに判定の原点の下に置く
	local excluded = Ground.excludedOf()
	for index = 1, count do
		local angle = (index + math.random() * 0.5) * 2 * math.pi / count
		local distance = shape.inner + math.random() * (shape.outer - shape.inner)
		local x = position.X + math.cos(angle) * distance
		local z = position.Z + math.sin(angle) * distance
		local hit = Ground.raycast(Vector3.new(x, position.Y + 5, z), Vector3.new(0, -50, 0), excluded)
		local groundY = if hit then hit.Position.Y else position.Y - BLADE_FALLBACK_DROP
		local height = BLADE_MIN_HEIGHT + math.random() * (BLADE_MAX_HEIGHT - BLADE_MIN_HEIGHT)
		local blade = Instance.new("Part")
		blade.Size = Vector3.new(BLADE_WIDTH, height, BLADE_WIDTH)
		-- 外へ少し傾けて、地面の下から突き出す
		local tilt = CFrame.Angles(0, -angle, 0) * CFrame.Angles(0, 0, math.rad(-12))
		local up = CFrame.new(x, groundY + height / 2, z) * tilt
		blade.CFrame = up - Vector3.new(0, height, 0)
		blade.Color = BLADE_COLOR
		flash(blade, BLADE_LIFETIME)
		blade.Material = Enum.Material.Metal
		blade.Transparency = 0
		TweenService:Create(blade, TweenInfo.new(BLADE_RISE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = up,
		}):Play()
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

-- 踏ん張りの仮エフェクト（#99 の PM判断 2026-10-23。のけぞらない状態の上忍・首領と、のけぞりの窓（Hirumi）で踏ん張る間の
-- 上忍・首領が、地上で通常の当たりを受けて押し戻されずに耐えたとき。#99 の PM判断 2026-10-30）。足元 feet に体の半径 radius の輪を出して外へ広げながら消し、胸 chest から攻撃元の側
-- toward（水平の単位ベクトル）の体の縁に、交差した2枚の短い板（受け止めた火花）を一瞬出す。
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
	local forward = flat.Unit
	local center = chest + forward * (radius + FUNBARI_SPARK_OUT)
	for _, tilt in { 45, -45 } do
		local spark = Instance.new("Part")
		spark.Size = Vector3.new(FUNBARI_SPARK_LENGTH, FUNBARI_SPARK_WIDTH, FUNBARI_SPARK_WIDTH)
		-- 攻撃元の側を向けた横長の板を、正面の軸の周りに傾けて X の形にする
		spark.CFrame = CFrame.lookAt(center, center + forward) * CFrame.Angles(0, 0, math.rad(tilt))
		spark.Color = FUNBARI_COLOR
		spark.CastShadow = false
		flash(spark, FUNBARI_LIFETIME)
	end
end

function Vfx.hit(model: Model)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.3
	highlight.OutlineTransparency = 1
	highlight.Parent = model
	Debris:AddItem(highlight, 0.08)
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
-- どれも見た目だけで、判定・威力・攻撃回数・発生は変えない。一閃・輪・煙は判定の形と半径の中に収める（HibanaHade.luau）。
-- 火花は部品を動かさず部品ごとの秒で消し（Debris。背面の Studio でも消える）、煙玉と衝撃は今までと同じく TweenService で
-- 広げて Debris でも消す（背面の Studio では広がらない）。秒と大きさは見た目の値で、画面で確かめた値ではない

-- 今の見た目が派手な版か（workspace の Attribute の KisekiHade が false でなければ派手な版）
function Vfx.hade(): boolean
	return HibanaHade.hadeOf(workspace:GetAttribute(HibanaHade.ATTRIBUTE))
end

-- 派手な版の今の命中の線の版（workspace の Attribute の HibanaKata。無ければ既定の Hikari）
function Vfx.kata(): HibanaHade.Kata
	return HibanaHade.kataOf(workspace:GetAttribute(HibanaHade.KATA_ATTRIBUTE))
end

-- 締めの強い当たりをもう出した判定（判定ごとに最初の1体だけ。判定の表は当たった体で同じものを使う。弱い参照）
local akusentoZumi: { [Hantei]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- 派手な版の C4 の煙玉と締めの火花が、重なりを抑えた版か（workspace の Attribute の KemuriChosei が false でなければ抑えた版）
function Vfx.chosei(): boolean
	return HibanaHade.choseiOf(workspace:GetAttribute(HibanaHade.CHOSEI_ATTRIBUTE))
end

-- 出した数を書く Folder（workspace の KogekiMitame。サーバーが作り、クライアントへも複製される）。Attribute は、
-- Hibana（出した火花の数。どの版も。最後に書く）・Tsujo と Shime（派手な版の通常と締めの火花）・Issen（締めの火花のうち一閃を
-- 引いた数）・Mae（今までの見た目の火花）・Osaeta（Hibana 節の上限で出さなかった当たり）・ShimeAtari（締めの判定で当てた数。
-- 上限で火花を出さなかった分も含む）・Kemuri と KemuriShin と KemuriChosei（C4 の煙玉と、そのうち派手な版の炸裂の芯と、
-- そのうち重なりを抑えた版）・Shogeki と ShogekiIssen（C6 の締めの衝撃と、そのうち派手な版の一閃）と、最後の火花の版（Hade）・
-- 技（Waza）・種類（Shurui。Tsujo・Shime・Mae）・命中の線の版（Kata）。Akusento（Hikari・Tobichiri の締めの強い当たり）と
-- Tobichiri（飛び散る火花を書いた火花と C4 の煙玉）も数える
local kirokuFolder: Folder? = nil
local kirokuKazu: { [string]: number } = {
	Hibana = 0,
	Tsujo = 0,
	Shime = 0,
	Issen = 0,
	Mae = 0,
	Osaeta = 0,
	ShimeAtari = 0,
	Kemuri = 0,
	KemuriShin = 0,
	KemuriChosei = 0,
	Shogeki = 0,
	ShogekiIssen = 0,
	Akusento = 0,
	Tobichiri = 0,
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

-- 派手な版の命中の火花。当たった体 model の攻撃元 moto の側の縁（今までと同じ所）に、明るい芯の閃光を一瞬出し、攻撃の向き
-- （HibanaHade.mukiOf。箱と直線は判定の向き、扇と球は攻撃元から体への向き）へ鋭く散る細い筋を出す。締めの判定（hantei.shime）
-- なら、大きな芯に金の暈を重ね、金の長い筋を散らし、当たった体を傾けた一閃で横切る（判定の形の中だけ。HibanaHade.issenOf）。
-- C4 の煙玉の締めは、重なりを抑えた版（chosei）なら芯を小さく短くして暈を出さない（HibanaHade.hibanaOf）。
-- 芯が先に消え、筋と一閃が少し残る。命中の線の版 kata が Suji でなければ、筋と一閃を出さず、締めの判定は強い当たり（akusento。
-- 判定の最初の1体）だけ締めの芯と暈、ほかの体は小さい芯だけにする（HibanaHade.kataHibanaOf）。Tobichiri なら、飛び散る火花の
-- 種類（Tobichiri）・芯の位置（Ichi）・攻撃の向き（Muki）を Attribute に書く。引いた一閃の長さを返す（引かなければ 0）
local function hibanaHade(
	model: Model,
	moto: Vector3,
	hantei: Hantei,
	chosei: boolean,
	kata: HibanaHade.Kata,
	akusento: boolean
): number
	local def =
		HibanaHade.kataHibanaOf(HibanaHade.hibanaOf(hantei.shime, hantei.mitame, chosei), kata, hantei.shime, akusento)
	local center = model:GetPivot().Position
	local position: Vector3 = Hibana.ichiOf(center, moto, HIBANA_OUT)
	local muki: Vector3 = HibanaHade.mukiOf(hantei.shape.kind, hantei.origin.look, moto, center)
	local base = CFrame.lookAt(position, position + muki)
	local lifetime = math.max(def.ShinNokori, def.KasaNokori, def.SujiNokori, def.IssenNokori)
	local container = matome(HIBANA_NAME, lifetime)
	container:SetAttribute("Ate", model.Name)
	container:SetAttribute("Shurui", if hantei.shime then "Shime" else "Tsujo")
	container:SetAttribute("Waza", hantei.waza)
	container:SetAttribute("Shin", def.Shin)
	container:SetAttribute("Kata", kata)
	container:SetAttribute("Akusento", akusento and kata ~= "Suji")
	if kata == "Tobichiri" then
		container:SetAttribute("Tobichiri", HibanaHade.tobichiriKeyOf(hantei.shime, akusento))
		container:SetAttribute("Ichi", position)
		container:SetAttribute("Muki", muki)
	end
	hikari(container, Enum.PartType.Ball, Vector3.one * def.Shin, CFrame.new(position), def.ShinIro, 0, def.ShinNokori)
	if def.Kasa > 0 then
		local size = Vector3.one * def.Kasa
		hikari(container, Enum.PartType.Ball, size, CFrame.new(position), def.KasaIro, def.KasaToumei, def.KasaNokori)
	end
	for index = 1, def.Suji do
		local yaw, pitch, wariai = HibanaHade.sujiOf(index, def.Suji, def.SujiHiraki)
		local direction = (
			base
			* CFrame.Angles(0, math.rad(yaw + (math.random() - 0.5) * SUJI_YURE), 0)
			* CFrame.Angles(math.rad(pitch), 0, 0)
		).LookVector
		local length = def.SujiMijikai + (def.SujiNagai - def.SujiMijikai) * wariai
		local middle = position + direction * (SUJI_HANARE + length / 2)
		local size = Vector3.new(def.SujiHaba, def.SujiHaba, length)
		hikari(
			container,
			Enum.PartType.Block,
			size,
			CFrame.lookAt(middle, middle + direction),
			def.SujiIro,
			0,
			def.SujiNokori
		)
	end
	local issen = 0
	if def.Issen > 0 then
		-- 攻撃の向きに直交する水平の線を、当たりごとに左右どちらかへ傾ける
		local katamuki = if math.random() < 0.5 then def.IssenKatamuki else -def.IssenKatamuki
		local sen: Vector3 = HibanaHade.senOf(muki, katamuki)
		local ushiro, mae = HibanaHade.issenOf(hantei.shape, hantei.origin, position, sen, def.Issen, def.IssenSaisho)
		issen = ushiro + mae
		if issen > 0 then
			local middle = position + sen * ((mae - ushiro) / 2)
			-- X を線の向き、Z を攻撃元の側へ向ける（淡い光の板を攻撃元の側から見せる）
			local frame = CFrame.fromMatrix(middle, sen, (-muki):Cross(sen))
			local shin = Vector3.new(issen, def.IssenHaba, def.IssenHaba)
			hikari(container, Enum.PartType.Block, shin, frame, def.IssenIro, 0, def.IssenNokori)
			if def.IssenKasa > 0 then
				local kasa = Vector3.new(issen, def.IssenKasa, KASA_ATSUMI)
				hikari(container, Enum.PartType.Block, kasa, frame, def.KasaIro, def.KasaToumei, def.IssenNokori)
			end
		end
	end
	container:SetAttribute("Issen", math.round(issen * 100) / 100)
	container.Parent = workspace
	return issen
end

-- 派手な版の煙玉の炸裂（C4）。今までより濃い灰色の外の玉を判定の半径の手前まで広げ、内に暗い玉を足して煙に厚みを付け、
-- 足もとの上に炸裂の芯（閃光が膨らんで消える）と、芯から外へ散る金の筋を一瞬出す。外の玉は今までと同じ秒で消し、敵を長く隠さない。
-- 外の玉の縁・芯・筋は判定の半径の中（HibanaHade.kemuriOf）。値は chosei で、重なりを抑えた版（刃の体の周りに玉の縁を入れず、
-- 玉を薄く、内の玉と芯を早く消す）か抑える前の版（HibanaHade.kemuriDefOf）。球でなければ何も出さずに false を返す
local function kemuriHade(
	shape: HitShape.Shape,
	origin: HitShape.Origin,
	chosei: boolean,
	kata: HibanaHade.Kata
): boolean
	if shape.kind ~= "Sphere" then
		return false
	end
	local def = HibanaHade.kemuriDefOf(chosei)
	local position: Vector3 = origin.position
	local groundY = jimenOf(position)
	local okisa = HibanaHade.kemuriOf(shape.radius, def)
	local model = matome(KEMURI_NAME, math.max(def.Nokori, def.UchiNokori, def.ShinNokori, def.SujiNokori))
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
	tama(def.Tama, okisa.soto, okisa.sotoOkisa, def.Toumei, def.Iro, 0, def.Nokori)
	tama(def.Uchi, okisa.uchi, okisa.uchiOkisa, def.UchiToumei, def.UchiIro, 0.5, def.UchiNokori)
	-- 炸裂の芯と、芯から散る筋
	local kiten = Vector3.new(position.X, groundY + def.ShinTakasa, position.Z)
	local shin = hikari(
		model,
		Enum.PartType.Ball,
		Vector3.one * def.ShinHajime,
		CFrame.new(kiten),
		def.ShinIro,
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
	-- 芯から散る筋は、命中の線の版が Suji のときだけ（Tobichiri は飛び散る火花をクライアントが描く。Hikari は出さない）
	model:SetAttribute("Kata", kata)
	if kata == "Tobichiri" then
		model:SetAttribute("Tobichiri", "Kemuri")
		model:SetAttribute("Ichi", kiten)
		model:SetAttribute("Muki", forwardOf(origin))
	end
	local suji = if kata == "Suji" then def.Suji else 0
	for index = 1, suji do
		local angle = (index + math.random() * 0.4) / def.Suji * math.pi * 2
		local age = KEMURI_SUJI_AGE[(index - 1) % #KEMURI_SUJI_AGE + 1]
		local direction = (CFrame.Angles(0, angle, 0) * CFrame.Angles(math.rad(age), 0, 0)).LookVector
		local middle = kiten + direction * (okisa.suji / 2)
		local size = Vector3.new(def.SujiHaba, def.SujiHaba, okisa.suji)
		hikari(
			model,
			Enum.PartType.Block,
			size,
			CFrame.lookAt(middle, middle + direction),
			def.SujiIro,
			0,
			def.SujiNokori
		)
	end
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	return true
end

-- 派手な版の締めの衝撃（C6 の締めの球）。判定の球の中心の足もとの地面に、太い金の輪を外の縁が判定の半径に来るまで広げ、
-- 少し遅れて白い細い輪を後から追わせ、体の中心の高さに、正面に直交して左右へ延びる一閃（白い芯と金の淡い光）を出して細くしながら
-- 消す（輪と一閃は判定の半径の中。HibanaHade.shogekiOf）。一閃は命中の線の版 kata が Suji のときだけ出す。
-- 球でなければ何も出さずに false と 0 を返す。出したら true と一閃の長さ（出さなければ 0）
local function shogekiHade(shape: HitShape.Shape, origin: HitShape.Origin, kata: HibanaHade.Kata): (boolean, number)
	if shape.kind ~= "Sphere" then
		return false, 0
	end
	local def = Config.HibanaHade.Shogeki
	local position: Vector3 = origin.position
	local center = Vector3.new(position.X, jimenOf(position) + SHOGEKI_LIFT, position.Z)
	local wa, nami, issen = HibanaHade.shogekiOf(shape.radius)
	local model = matome(SHOGEKI_NAME, math.max(def.Nokori + def.NamiOkure, def.IssenNokori))
	model:SetAttribute("Radius", shape.radius)
	model:SetAttribute("Hade", true)
	model:SetAttribute("Soto", wa + def.Haba / 2)
	model:SetAttribute("Issen", if kata == "Suji" then issen * 2 else 0)
	model:SetAttribute("Kata", kata)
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
	if kata ~= "Suji" then
		model.Parent = workspace
		for _, played in tweens do
			played:Play()
		end
		return true, 0
	end
	-- 一閃。X を正面に直交する左右の向きにして、体の中心の高さに置く
	local forward = forwardOf(origin)
	local frame = CFrame.lookAt(position, position + forward)
	local nagasa = issen * 2
	local info = TweenInfo.new(def.IssenNokori, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local shin = Vector3.new(nagasa, def.IssenHaba, def.IssenHaba)
	local shinPart = hikari(model, Enum.PartType.Block, shin, frame, def.IssenIro, 0, def.IssenNokori)
	table.insert(
		tweens,
		TweenService:Create(shinPart, info, { Size = Vector3.new(nagasa, 0.02, 0.02), Transparency = 1 })
	)
	local kasa = Vector3.new(nagasa, def.IssenKasa, KASA_ATSUMI)
	local kasaPart =
		hikari(model, Enum.PartType.Block, kasa, frame, def.IssenKasaIro, def.IssenKasaToumei, def.IssenNokori)
	table.insert(
		tweens,
		TweenService:Create(kasaPart, info, { Size = Vector3.new(nagasa, 0.02, KASA_ATSUMI), Transparency = 1 })
	)
	model.Parent = workspace
	for _, played in tweens do
		played:Play()
	end
	return true, nagasa
end

-- 煙玉の炸裂（C4。Config.luau の判定の Mitame の Kemuri）。派手な版（重なりを抑えた版か抑える前の版）か今までの見た目を出して
-- 数える。出したら true
function Vfx.kemuri(shape: HitShape.Shape, origin: HitShape.Origin): boolean
	local hade = Vfx.hade()
	local chosei = Vfx.chosei()
	local kata = Vfx.kata()
	local shown = if hade then kemuriHade(shape, origin, chosei, kata) else kemuriMae(shape, origin)
	if shown then
		if hade then
			kazoeru("KemuriShin")
			if chosei then
				kazoeru("KemuriChosei")
			end
			if kata == "Tobichiri" then
				kazoeru("Tobichiri")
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
	local shown, issen = shogekiHade(shape, origin, Vfx.kata())
	if shown then
		if issen > 0 then
			kazoeru("ShogekiIssen")
		end
		kazoeru("Shogeki")
	end
	return shown
end

-- 命中の火花（Hibana.luau。CombatService が当てたと決めた体にだけ、Hibana 節の上限の中で呼ぶ）。当たった体 model に、攻撃元 moto
-- の側の火花を、派手な版（判定 hantei の締めかどうかで強さを分ける）か今までの見た目で出して数える
function Vfx.hibana(model: Model, moto: Vector3, hantei: Hantei)
	local hade = Vfx.hade()
	local kata = Vfx.kata()
	local shurui
	if hade then
		local akusento = HibanaHade.akusentoOf(hantei.shime, hantei.mitame, akusentoZumi[hantei] == true)
		if akusento then
			akusentoZumi[hantei] = true
		end
		local issen = hibanaHade(model, moto, hantei, Vfx.chosei(), kata, akusento)
		shurui = if hantei.shime then "Shime" else "Tsujo"
		kazoeru(shurui)
		if issen > 0 then
			kazoeru("Issen")
		end
		if akusento and kata ~= "Suji" then
			kazoeru("Akusento")
		end
		if kata == "Tobichiri" then
			kazoeru("Tobichiri")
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
	folder:SetAttribute("Kata", kata)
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
