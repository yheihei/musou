--!strict
-- 銃の見た目の部品（#476）。狙っている間の銃口のきらめき（kirameki）、撃った瞬間の火（hi）、弾の筋（tama）。射線の帯
-- （ShasenController。部隊の鉄砲と狙撃）と、孫市の型の描き手（KataEgaku/Magoichi。#469）が共通に使う。時間に沿った大きさと
-- 濃さと位置の計算は ReplicatedStorage.Shared.JukoMitame、値は Config.luau の Tobidogu 節の Juko。
--
-- - 部品は呼ぶ側の道具（Dogu。部品を作る buhin と、一定の時間だけ動かす tasu）で作って動かす。型の描き手は KataEgakuDogu の
--   道具をそのまま渡す（型の重さの記録 #317 に部品と秒が入る）。射線の帯は Juko.dogu() の、ここで持つ道具を使う
-- - 素材は部品の色（Neon）と BillboardGui の四角だけ。画像・メッシュは足さない
-- - きらめきと火の閃光は画面のピクセルの大きさ（遠くからも同じ大きさで見える。壁の向こうは隠れる）
-- - 煙は足さない（射線の帯はサーバーの煙、孫市の型は描き手が粒の煙を出す）。当たり・ダメージには触らない

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local JukoMitame = require(ReplicatedStorage.Shared.JukoMitame)

local Juko = {}

-- 一定の時間だけ動く見た目（hajime は os.clock() の時刻、nagasa は秒。koshin の t は hajime からの秒。KataEgakuDogu.Koka と同じ形）
export type Koka = { hajime: number, nagasa: number, koshin: (t: number) -> (), kesu: () -> () }

-- 部品を作って動かす道具（KataEgakuDogu.Dogu の buhin・tasu と同じ形）
export type Dogu = {
	buhin: (size: Vector3, color: Color3, toumei: number) -> Part,
	tasu: (koka: Koka) -> (),
}

-- 狙っている間のきらめき。koshin に撃つ時刻までの残りの秒を毎回渡し、kesu で片付ける。idou は位置を移す（手に持つ銃の銃口）
export type Kirameki = { koshin: (nokori: number) -> (), idou: (ichi: Vector3) -> (), kesu: () -> () }

-- ここで持つ道具の部品を置く Folder の名前（workspace の下。自分の画面だけ）
local FOLDER = "JukoMitame"
-- きらめきの十字の線の太さ（大きさに対する割合）と、閃光の明かりの明るさ
local SEN_FUTOSA = 0.12
local HIKARI_AKARUSA = 4

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local jibun: Dogu? = nil

-- ここで持つ道具（射線の帯が使う）。部品は workspace.JukoMitame の下、動かすのは Heartbeat（動かす物が無い間はつながない）
function Juko.dogu(): Dogu
	local aru = jibun
	if aru then
		return aru
	end
	local folder: Folder? = nil
	local list: { Koka } = {}
	local step: RBXScriptConnection? = nil
	local function folderOf(): Folder
		local f = folder
		if f and f.Parent then
			return f
		end
		local created = Instance.new("Folder")
		created.Name = FOLDER
		created.Parent = workspace
		folder = created
		return created
	end
	local function susumeru()
		local now = os.clock()
		for index = #list, 1, -1 do
			local koka = list[index]
			local t = now - koka.hajime
			if t >= koka.nagasa then
				table.remove(list, index)
				koka.kesu()
			else
				koka.koshin(t)
			end
		end
		if #list == 0 and step then
			step:Disconnect()
			step = nil
		end
	end
	local created: Dogu = {
		buhin = function(size: Vector3, color: Color3, toumei: number): Part
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part.Size = size
			part.Color = color
			part.Transparency = toumei
			part.Parent = folderOf()
			return part
		end,
		tasu = function(koka: Koka)
			table.insert(list, koka)
			koka.koshin(0)
			if not step then
				step = RunService.Heartbeat:Connect(susumeru)
			end
		end,
	}
	jibun = created
	return created
end

-- 画面のピクセルの大きさの十字の光（4 本の線と真ん中の点）を、見えない台 dai に付ける
local function juji(dai: BasePart, ookisa: number, iro: Color3): (BillboardGui, { Frame })
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(ookisa, ookisa)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Adornee = dai
	gui.Parent = dai
	local frames: { Frame } = {}
	local function sen(size: UDim2, rotation: number)
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = size
		frame.Rotation = rotation
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = iro
		frame.Parent = gui
		table.insert(frames, frame)
	end
	-- 長い十字と、45 度に倒した短い十字と、真ん中の点
	sen(UDim2.fromScale(1, SEN_FUTOSA), 0)
	sen(UDim2.fromScale(SEN_FUTOSA, 1), 0)
	sen(UDim2.fromScale(0.55, SEN_FUTOSA * 0.8), 45)
	sen(UDim2.fromScale(0.55, SEN_FUTOSA * 0.8), -45)
	sen(UDim2.fromScale(0.3, 0.3), 45)
	return gui, frames
end

local function toumeiWoKaku(frames: { Frame }, toumei: number)
	for _, frame in frames do
		frame.BackgroundTransparency = toumei
	end
end

-- 位置 ichi に、狙っている間のきらめきを出す。ookisa（ピクセル）と iro を省くと Kirameki の値
function Juko.kirameki(dogu: Dogu, ichi: Vector3, ookisa: number?, iro: Color3?): Kirameki
	local def = Config.Tobidogu.Juko.Kirameki
	local okisa = ookisa or def.Ookisa
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), iro or iroOf(def.Iro), 1)
	dai.CFrame = CFrame.new(ichi)
	local gui, frames = juji(dai, okisa, iro or iroOf(def.Iro))
	toumeiWoKaku(frames, 1)
	return {
		koshin = function(nokori: number)
			local wariai, toumei = JukoMitame.kiramekiOf(nokori)
			if not wariai or not toumei then
				toumeiWoKaku(frames, 1)
				return
			end
			gui.Size = UDim2.fromOffset(okisa * wariai, okisa * wariai)
			toumeiWoKaku(frames, toumei)
		end,
		idou = function(basho: Vector3)
			dai.CFrame = CFrame.new(basho)
		end,
		kesu = function()
			dai:Destroy()
		end,
	}
end

-- 銃口 ichi から向き muki へ、撃った瞬間の火を出す（光る部品・画面のピクセルの閃光・明かり）。ookisa は大きさの倍率
-- （省くと 1）、iro を省くと Hi の色、byo を省くと Hi の Byo
function Juko.hi(dogu: Dogu, ichi: Vector3, muki: Vector3, ookisa: number?, iro: Color3?, byo: number?)
	local def = Config.Tobidogu.Juko.Hi
	local bai = ookisa or 1
	local color = iro or iroOf(def.Iro)
	local nagasa = def.Nagasa * bai
	local futosa = def.Futosa * bai
	local mae = if muki.Magnitude > 1e-3 then muki.Unit else Vector3.new(0, 0, -1)
	local hi = dogu.buhin(Vector3.new(futosa, futosa, nagasa), color, def.Toumei)
	-- 楕円の玉（筒の向きに長い。HeiKumiController の銃口の火と同じ作り）
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = hi
	local base = CFrame.lookAt(ichi, ichi + mae, if math.abs(mae.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis)
	local function oku(wariai: number)
		local l = nagasa * wariai
		hi.Size = Vector3.new(futosa * wariai, futosa * wariai, l)
		hi.CFrame = base * CFrame.new(0, 0, -l / 2)
	end
	oku(0.5)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = def.Hikari * bai
	light.Brightness = HIKARI_AKARUSA
	light.Parent = hi
	local _, frames = juji(hi, def.Ookisa * bai, color)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = byo or def.Byo,
		koshin = function(t: number)
			local wariai, toumei = JukoMitame.hiOf(t, byo)
			if not wariai or not toumei then
				hi.Transparency = 1
				toumeiWoKaku(frames, 1)
				light.Enabled = false
				return
			end
			oku(wariai)
			hi.Transparency = toumei
			toumeiWoKaku(frames, toumei)
			light.Brightness = HIKARI_AKARUSA * (1 - toumei)
		end,
		kesu = function()
			hi:Destroy()
		end,
	})
end

-- kara から made へ、弾の筋を走らせる。hayasa・nagasa・futosa・iro を省くと Tama の値
function Juko.tama(
	dogu: Dogu,
	kara: Vector3,
	made: Vector3,
	hayasa: number?,
	nagasa: number?,
	futosa: number?,
	iro: Color3?
)
	local def = Config.Tobidogu.Juko.Tama
	local kyori = (made - kara).Magnitude
	if kyori < 0.1 then
		return
	end
	local muki = (made - kara).Unit
	-- 真上・真下へ走る筋（孫市の乱舞の弾の雨）は、上の向きを横にして向きを決める
	local ue = if math.abs(muki.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local f = futosa or def.Futosa
	local suji = dogu.buhin(Vector3.new(f, f, 0.1), iro or iroOf(def.Iro), 1)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = JukoMitame.tamaByoOf(kyori, hayasa, nagasa),
		koshin = function(t: number)
			local mae, ushiro = JukoMitame.tamaOf(kyori, t, hayasa, nagasa)
			if not mae or not ushiro or mae - ushiro < 0.05 then
				suji.Transparency = 1
				return
			end
			local naka = kara + muki * ((mae + ushiro) / 2)
			suji.Size = Vector3.new(f, f, mae - ushiro)
			suji.CFrame = CFrame.lookAt(naka, naka + muki, ue)
			suji.Transparency = def.Toumei
		end,
		kesu = function()
			suji:Destroy()
		end,
	})
end

return Juko
