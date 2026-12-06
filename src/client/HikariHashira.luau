--!strict
-- 金色の光の柱と、地面の明滅する印（自分の画面だけの部品）。戦場の目標の光（MokuhyoHikariController。#201）の柱と拠点の円を
-- 作る・置く・濃さを当てる・隠す・消す部分を、ここに出した（#368）。ロビーの出陣の庭の柱と四角の縁（BoshuHikariController）も
-- 同じ部品で描く。何を光らせるかは呼ぶ側が決め、ここは描くだけを受け持つ。
-- 値は Config.luau の Mokuhyo 節の Hikari（透明度・発光・円の大きさ・明滅）と、呼ぶ側が渡す柱の高さ・太さ・薄くする距離と縁の幅。
--
-- - 柱は、見えない小さな部品（moto）に、下の端（Shita）と上の端（Ue）の Attachment と、カメラを向く Beam（Hikari）を持たせる。
--   上へ行くほど薄れる。カメラか自分の体が軸に近いときは薄くし（Mokuhyo.hikariToumeiOf）、遠いほど太く・高くする
--   （Mokuhyo.hikariFutosaOf・hikariTakasaOf）
-- - 地面の印は、ゆっくり明滅する円（Neon の円柱を寝かせた部品 1 つ）か、四角の縁（見えない薄い板 1 つの上の面に、縁に沿う
--   4 本の線を SurfaceGui で描く）。明滅はどちらも Mokuhyo.hikariEnToumeiOf
-- - 当たり判定・接触・空間クエリの対象にせず、影も落とさない。Highlight・粒・PointLight は使わない
-- - 透明度・太さ・高さは、前に当てた値から刻みより大きく変わったときだけ書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)

local HikariHashira = {}

-- ミニマップの丸い強調の輪（MinimapController の MOKUHYO_MARU_COLOR）と同じ明るい金
HikariHashira.IRO = Color3.fromRGB(255, 226, 120)
-- 透明度を書き直す刻み（これより小さい変化では書かない）
local TOUMEI_KIZAMI = 0.01
-- 柱の太さを書き直す刻み（スタッド。これより小さい変化では書かない）
local FUTOSA_KIZAMI = 0.25
-- 柱の高さを書き直す刻み（スタッド。これより小さい変化では書かない）
local TAKASA_KIZAMI = 2
-- 四角の縁の板の厚みと、縁の線を描く面の細かさ（1 スタッドあたりのピクセル。線の幅は板の長さに対する割合で決める）
local SHIKAKU_ATSUMI = 0.05
local SHIKAKU_PIXEL = 20

local params = Config.Mokuhyo.Hikari

export type Hashira = {
	-- 柱の下の端に置く見えない部品（柱の両端の Attachment と Beam を持つ）
	moto: Part,
	hikari: Beam,
	-- 柱の上の端（遠いほど高くする）
	ue: Attachment,
	-- 最後に当てた透明度（同じなら書き直さない。隠したら -1）
	toumei: number,
	-- 元の太さと、今当てている太さ（遠いほど太くする）
	futosa: number,
	futosaIma: number,
	-- 元の高さと、今当てている高さ（遠くだけ高くする）
	takasa: number,
	takasaIma: number,
	-- 薄くする距離（Mokuhyo.hikariToumeiOf。nil なら戦場の目標の光の値）
	chikaKyori: number?,
	chikaHaba: number?,
}

export type Yuka = {
	part: Part,
	-- 地面の高さから部品の中心までの高さと、部品の向き
	uki: number,
	muki: CFrame,
	-- 最後に当てた透明度（同じなら書き直さない）
	toumei: number,
	-- 作った時刻（明滅を数える）
	hajime: number,
	-- 四角の縁の 4 本の線（濃さはこれに当てる）。円なら nil（部品に当てる）
	sen: { Frame }?,
}

local function buhin(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	return part
end

-- 柱を 1 本作って parent の下に置く（まだ出さない。HikariHashira.ateru で出す）。takasa と futosa は元の高さと太さ（スタッド）。
-- chikaKyori と chikaHaba は近いときに薄くする距離（Mokuhyo.hikariToumeiOf。渡さなければ戦場の目標の光の値）
function HikariHashira.hashira(
	parent: Instance,
	name: string,
	takasa: number,
	futosa: number,
	chikaKyori: number?,
	chikaHaba: number?
): Hashira
	local moto = buhin(name)
	moto.Transparency = 1
	moto.Size = Vector3.new(0.2, 0.2, 0.2)
	local shita = Instance.new("Attachment")
	shita.Name = "Shita"
	shita.Parent = moto
	local ue = Instance.new("Attachment")
	ue.Name = "Ue"
	ue.Position = Vector3.new(0, takasa, 0)
	ue.Parent = moto
	local hikari = Instance.new("Beam")
	hikari.Name = "Hikari"
	hikari.Attachment0 = shita
	hikari.Attachment1 = ue
	hikari.FaceCamera = true
	hikari.Segments = 1
	hikari.Width0 = futosa
	hikari.Width1 = futosa
	hikari.Color = ColorSequence.new(HikariHashira.IRO)
	hikari.Transparency = NumberSequence.new(params.Toumei, params.ToumeiUe)
	hikari.LightEmission = params.Hakko
	hikari.LightInfluence = 0
	hikari.Enabled = false
	hikari.Parent = moto
	moto.Parent = parent
	return {
		moto = moto,
		hikari = hikari,
		ue = ue,
		toumei = -1,
		futosa = futosa,
		futosaIma = futosa,
		takasa = takasa,
		takasaIma = takasa,
		chikaKyori = chikaKyori,
		chikaHaba = chikaHaba,
	}
end

-- カメラの位置と、自分の体（HumanoidRootPart）の位置。無ければ nil
function HikariHashira.shiten(): (Vector3?, Vector3?)
	local currentCamera = workspace.CurrentCamera
	local camera = if currentCamera then currentCamera.CFrame.Position else nil
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local karada = if root and root:IsA("BasePart") then root.Position else nil
	return camera, karada
end

-- 位置 ichi の光の軸から、カメラと自分の体のうち近いほうまでの水平の距離
function HikariHashira.kyoriOf(ichi: Vector3, camera: Vector3?, karada: Vector3?): number
	local kyori = math.huge
	if camera then
		kyori = math.min(kyori, Vector2.new(camera.X - ichi.X, camera.Z - ichi.Z).Magnitude)
	end
	if karada then
		kyori = math.min(kyori, Vector2.new(karada.X - ichi.X, karada.Z - ichi.Z).Magnitude)
	end
	return kyori
end

-- 柱の下の端を ichi に置き、透明度・太さ・高さを当てて出す（毎フレーム。部品は作らない）。camera と karada は
-- HikariHashira.shiten の値。軸からカメラと自分の体のうち近いほうまでの水平の距離を返す（地面の印の濃さに使う）
function HikariHashira.ateru(hashira: Hashira, ichi: Vector3, camera: Vector3?, karada: Vector3?): number
	hashira.moto.Position = ichi
	local kyori = HikariHashira.kyoriOf(ichi, camera, karada)
	local toumei = Mokuhyo.hikariToumeiOf(params.Toumei, kyori, hashira.chikaKyori, hashira.chikaHaba)
	if math.abs(toumei - hashira.toumei) >= TOUMEI_KIZAMI then
		hashira.toumei = toumei
		hashira.hikari.Transparency = NumberSequence.new(toumei, math.max(toumei, params.ToumeiUe))
	end
	-- 遠くの柱は画面の上で細くなって見えなくなるので、カメラからの距離に合わせて太くする（2026-11-28 の Studio で、
	-- 440 スタッド先の将の柱が 3 ピクセルに満たず見えなかった）
	local cameraKyori = if camera then Vector2.new(camera.X - ichi.X, camera.Z - ichi.Z).Magnitude else kyori
	local futosaIma = Mokuhyo.hikariFutosaOf(hashira.futosa, cameraKyori)
	if math.abs(futosaIma - hashira.futosaIma) >= FUTOSA_KIZAMI then
		hashira.futosaIma = futosaIma
		hashira.hikari.Width0 = futosaIma
		hashira.hikari.Width1 = futosaIma
	end
	-- 遠くの柱は高くもする（下の濃い所が手前の建物に隠れても、上に出ている所が濃く見える）
	local takasaIma = Mokuhyo.hikariTakasaOf(hashira.takasa, cameraKyori)
	if math.abs(takasaIma - hashira.takasaIma) >= TAKASA_KIZAMI then
		hashira.takasaIma = takasaIma
		hashira.ue.Position = Vector3.new(0, takasaIma, 0)
	end
	hashira.hikari.Enabled = true
	return kyori
end

-- 柱を隠す（部品は残す）
function HikariHashira.kakusu(hashira: Hashira)
	hashira.hikari.Enabled = false
	hashira.toumei = -1
end

function HikariHashira.kesu(hashira: Hashira)
	hashira.moto:Destroy()
end

-- 地面の明滅する円を 1 つ作って parent の下に置く（まだ見えない。HikariHashira.okuYuka で置き、ateruYuka で濃さを当てる）
function HikariHashira.en(parent: Instance, name: string): Yuka
	local maru = buhin(name)
	maru.Shape = Enum.PartType.Cylinder
	maru.Material = Enum.Material.Neon
	maru.Color = HikariHashira.IRO
	maru.Size = Vector3.new(params.EnAtsumi, params.EnHankei * 2, params.EnHankei * 2)
	maru.Transparency = 1
	maru.Parent = parent
	return {
		part = maru,
		uki = params.EnUki + params.EnAtsumi / 2,
		-- 円柱の軸（部品の X）を上へ向けて寝かせる
		muki = CFrame.Angles(0, 0, math.rad(90)),
		toumei = -1,
		hajime = os.clock(),
		sen = nil,
	}
end

-- 地面の明滅する四角の縁を 1 つ作って parent の下に置く。sizeX と sizeZ は四角の X と Z の長さ、haba は縁の線の幅、uki は地面から
-- 浮かせる高さ（スタッド）。線は四角の内側に沿う（まだ見えない。HikariHashira.okuYuka で置き、ateruYuka で濃さを当てる）
function HikariHashira.shikaku(
	parent: Instance,
	name: string,
	sizeX: number,
	sizeZ: number,
	haba: number,
	uki: number
): Yuka
	local ita = buhin(name)
	ita.Transparency = 1
	ita.Size = Vector3.new(sizeX, SHIKAKU_ATSUMI, sizeZ)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Waku"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = SHIKAKU_PIXEL
	gui.LightInfluence = 0
	-- 線の幅を、面の幅と奥行きに対する割合にする（上の面の横は部品の X、縦は Z）
	local x = math.clamp(haba / math.max(sizeX, 1e-6), 0, 0.5)
	local z = math.clamp(haba / math.max(sizeZ, 1e-6), 0, 0.5)
	local sen: { Frame } = {}
	-- 上下の 2 本は端から端まで、左右の 2 本は上下の線の間だけ（角で重ねない）
	for _, waku in
		{
			{ UDim2.fromScale(0, 0), UDim2.fromScale(1, z) },
			{ UDim2.fromScale(0, 1 - z), UDim2.fromScale(1, z) },
			{ UDim2.fromScale(0, z), UDim2.fromScale(x, 1 - 2 * z) },
			{ UDim2.fromScale(1 - x, z), UDim2.fromScale(x, 1 - 2 * z) },
		}
	do
		local frame = Instance.new("Frame")
		frame.Name = "Sen"
		frame.Position = waku[1]
		frame.Size = waku[2]
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = HikariHashira.IRO
		frame.BackgroundTransparency = 1
		frame.Parent = gui
		table.insert(sen, frame)
	end
	gui.Parent = ita
	ita.Parent = parent
	return {
		part = ita,
		uki = uki + SHIKAKU_ATSUMI / 2,
		muki = CFrame.identity,
		toumei = -1,
		hajime = os.clock(),
		sen = sen,
	}
end

-- 地面の印の濃さを書く（円は部品、四角の縁は 4 本の線）
local function nuru(yuka: Yuka, toumei: number)
	local sen = yuka.sen
	if sen then
		for _, frame in sen do
			frame.BackgroundTransparency = toumei
		end
	else
		yuka.part.Transparency = toumei
	end
end

-- 地面の印を、地面の位置 ichi のすぐ上に置く
function HikariHashira.okuYuka(yuka: Yuka, ichi: Vector3)
	yuka.part.CFrame = CFrame.new(ichi + Vector3.new(0, yuka.uki, 0)) * yuka.muki
end

-- 地面の印の、時刻 now（os.clock）と距離 kyori（軸からカメラと自分の体のうち近いほうまで）での明滅の濃さを当てる（毎フレーム）
function HikariHashira.ateruYuka(yuka: Yuka, now: number, kyori: number)
	local toumei = Mokuhyo.hikariEnToumeiOf(now - yuka.hajime, kyori)
	if math.abs(toumei - yuka.toumei) >= TOUMEI_KIZAMI then
		yuka.toumei = toumei
		nuru(yuka, toumei)
	end
end

-- 地面の印を見えなくする（部品は残す）
function HikariHashira.kakusuYuka(yuka: Yuka)
	if yuka.toumei ~= 1 then
		yuka.toumei = 1
		nuru(yuka, 1)
	end
end

function HikariHashira.kesuYuka(yuka: Yuka)
	yuka.part:Destroy()
end

return HikariHashira
