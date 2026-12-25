--!strict
-- 三味線の音の波（判定の Mitame の Otonami。#488。弁天の通常 3 段とチャージ）の見た目（#649）。大きな音符の絵の札が、金と朱の筆の弧を
-- 引き連れて飛ぶ。NageShurikenController が、波の元（motoOf）を写して判定の直線に沿って動かし、毎フレーム ugokasu の関数を呼ぶ。
-- 値は Config.luau の Kata 節の Otonami、音符の数・大きさ・置く所は判定の直線の幅から BentenEnshutsu.onpuOf。
--
-- - 音符の札（BillboardGui。ArashiDogu.ONPU の 4 コマ）: 芯。後ろのカメラで、操作キャラの左右と頭の上を抜ける所に置く
-- - 筆の弧（Beam。KataKazari.E.HITO）: 脇。虹の形に立てた一筆を 2 本、描く向きを互い違いに重ねる。それぞれ下に濃い同じ筆を敷く。
--   光は足し込まない（前は絵の無い光る帯 3 本で、白金の板に見えた）
-- - 出た時は小さく、一瞬で広がりきる。操作キャラの手前に重なる所とカメラのすぐ前は透かし、届く距離の終わりで薄れて消える
-- - 宙の札の絵は、初めて出してから約 0.4 秒写らない。絵を持ち続け（yomu）、波の元の札は見えない濃さ（ATATAME）にしてあるので、
--   予備動作の間に写しを先に出しておける
-- 台の座標は、前（-Z）が飛ぶ向き、+X が撃つ人の右（向き合うカメラでは左）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BentenEnshutsu = require(ReplicatedStorage.Shared.BentenEnshutsu)
local Config = require(ReplicatedStorage.Shared.Config)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)
local ArashiDogu = require(script.Parent.ArashiDogu)
local KataKazari = require(script.Parent.KataKazari)

local Otonami = {}

-- 波の Model の名前と、写しの中の物の名前（番号を付ける）
Otonami.NAME = "NageOtonami"
local MOTO, SAKI, SHITA, UE = "Moto", "Saki", "Shita", "Ue"
local BASHO, FUDA, LABEL = "Basho", "Fuda", "Label"
-- 波の元の Attribute（判定の直線の幅）
local HABA = "Haba"
-- 先に出しておく札の透明度
local ATATAME = 0.98
-- 弧の筆の描く順（ZOffset。下の濃い筆・上の筆）と節の数、透明度の刻みの数
local SHITA_OKU = 0.2
local UE_OKU = 0.3
local FUSHI = 16
local KIZAMI = 8
-- 操作キャラの体の真ん中から頭の上までの高さ。後ろのカメラでこれより上に写る札は、手前に来ても透かさない
local ATAMA = 2.5
-- 持ち続ける絵の札の大きさ（px）と透明度（全部透かすと読みに行かない）
local MOTSU_PX = 4
local MOTSU_TOUMEI = 0.95

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function daiOf(name: string): Part
	local dai = Instance.new("Part")
	dai.Name = name
	dai.Size = Vector3.one * 0.2
	dai.Transparency = 1
	dai.Anchored = true
	dai.CanCollide = false
	dai.CanQuery = false
	dai.CanTouch = false
	dai.CastShadow = false
	return dai
end

local function beamOf(dai: Part, name: string, moto: Attachment, saki: Attachment, iro: { number }, oku: number): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.Segments = FUSHI
	beam.FaceCamera = true
	beam.Texture = KataKazari.E.HITO
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(iroOf(iro))
	beam.LightEmission = Config.Kata.Otonami.Hado.Hikari
	beam.LightInfluence = 0
	beam.ZOffset = oku
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = dai
	return beam
end

-- 波の元（幅ごとに 1 回だけ組む）
local motoHyo: { [string]: Model } = {}

-- 判定の直線の幅 haba の波の元。弧は透明、札は見えない濃さで、広がりきった時の大きさと所に置いてある
function Otonami.motoOf(haba: number): Model
	local key = string.format("%.2f", haba)
	local cached = motoHyo[key]
	if cached then
		return cached
	end
	local def = Config.Kata.Otonami
	local model = Instance.new("Model")
	model.Name = Otonami.NAME
	model:SetAttribute(HABA, haba)
	local dai = daiOf("Dai")
	for ban, kasane in def.Hado.Kasane do
		local moto, saki = Instance.new("Attachment"), Instance.new("Attachment")
		moto.Name, saki.Name = MOTO .. ban, SAKI .. ban
		moto.Parent, saki.Parent = dai, dai
		beamOf(dai, SHITA .. ban, moto, saki, def.Hado.Shita.Iro, SHITA_OKU)
		beamOf(dai, UE .. ban, moto, saki, kasane.Iro, UE_OKU)
	end
	for ban, onpu in BentenEnshutsu.onpuOf(haba) do
		local iro = if onpu.shu then def.Onpu.Iro2 else def.Onpu.Iro
		local fuda = ArashiDogu.fuda(dai, ArashiDogu.ONPU, onpu.koma, iroOf(iro))
		fuda.basho.Name, fuda.gui.Name, fuda.label.Name = BASHO .. ban, FUDA .. ban, LABEL
		fuda.basho.Position = Vector3.new(onpu.yoko, onpu.ue, -def.Onpu.Mae)
		fuda.gui.Size = UDim2.fromScale(onpu.okisa, onpu.okisa)
		fuda.gui.Enabled = true
		fuda.label.Rotation = onpu.katamuki
		fuda.label.ImageTransparency = ATATAME
	end
	dai.Parent = model
	model.PrimaryPart = dai
	motoHyo[key] = model
	return model
end

-- カメラから kyori の所の、カメラに近くて薄くする割合（0 で全部見える、1 で消える）
local function chikaiOf(chikai: { number }, kyori: number): number
	return 1 - math.clamp((kyori - chikai[1]) / (chikai[2] - chikai[1]), 0, 1)
end

type HadoItem = { moto: Attachment, saki: Attachment, shita: Beam, ue: Beam, mawari: number, bai: number, aida: number }
type OnpuItem = { basho: Attachment, gui: BillboardGui, label: ImageLabel, onpu: BentenEnshutsu.Onpu }

-- 写した波 model を動かす関数を返す（t は飛び始めてからの秒、seconds は飛び終える秒）。波の位置は先に呼ぶ側が動かしておく
function Otonami.ugokasu(model: Model, seconds: number): (t: number) -> ()
	local def = Config.Kata.Otonami
	local hado, onpuDef = def.Hado, def.Onpu
	local dai = model.PrimaryPart :: BasePart
	local haba = model:GetAttribute(HABA) :: number
	local k = ShurikenMitame.okisaOf("Otonami", haba)
	local function wo(name: string): any
		return dai:FindFirstChild(name)
	end
	local hadoList: { HadoItem } = {}
	for ban, kasane in hado.Kasane do
		hadoList[ban] = {
			moto = wo(MOTO .. ban),
			saki = wo(SAKI .. ban),
			shita = wo(SHITA .. ban),
			ue = wo(UE .. ban),
			-- 筆の始めの側（互い違い）
			mawari = if ban % 2 == 1 then 1 else -1,
			bai = kasane.Bai,
			aida = kasane.Aida * k,
		}
	end
	local onpuList: { OnpuItem } = {}
	for ban, onpu in BentenEnshutsu.onpuOf(haba) do
		local gui = wo(FUDA .. ban)
		onpuList[ban] = { basho = wo(BASHO .. ban), gui = gui, label = gui:FindFirstChild(LABEL), onpu = onpu }
	end
	local maeBai = 0

	return function(t: number)
		local hiraku = 1 - (1 - math.clamp(t / def.Hiraku, 0, 1)) ^ 2
		local bai = def.Hajime + (1 - def.Hajime) * hiraku
		local kie = math.clamp(1 - (1 - t / seconds) / def.Kie, 0, 1)
		local kawaru = math.abs(bai - maeBai) > 0.001
		maeBai = bai
		local base = dai.CFrame
		local camera = workspace.CurrentCamera
		local me = if camera then camera.CFrame.Position else base.Position + Vector3.new(0, 0, 100)
		local character = Players.LocalPlayer.Character
		local chara = if character then character:GetPivot().Position else nil

		for _, one in hadoList do
			local okisa = one.bai * bai
			local hashi = one.mawari * haba / 2 * hado.Hiraki * okisa
			-- 弧の真ん中は、両端の向きへ延ばした制御点の 0.75 倍まで張り出す
			local seigyo = Vector3.new(0, hado.Takasa, -hado.Sori) * k * okisa / 0.75
			if kawaru then
				local sage = -hado.Sage * k * bai
				local x = seigyo.Unit
				local y = Vector3.new(0, -x.Z, x.Y)
				one.moto.CFrame = CFrame.fromMatrix(Vector3.new(hashi, sage, one.aida), x, y)
				one.saki.CFrame = CFrame.fromMatrix(Vector3.new(-hashi, sage, one.aida), x, y)
				for _, beam in { one.shita, one.ue } do
					beam.CurveSize0 = seigyo.Magnitude
					beam.CurveSize1 = -seigyo.Magnitude
				end
				local futosa = hado.Futosa * k * okisa
				one.ue.Width0, one.ue.Width1 = futosa, futosa
				one.shita.Width0, one.shita.Width1 = futosa * hado.Shita.Haba, futosa * hado.Shita.Haba
			end
			local usui = math.max(kie, chikaiOf(hado.Chikai, (base * Vector3.new(0, 0, one.aida) - me).Magnitude))
			local ueNarabi, shitaNarabi = {}, {}
			for index = 0, KIZAMI do
				local u = index / KIZAMI
				local mieru = 0
				-- 払いの端は消す
				if index < KIZAMI and usui < 1 then
					mieru = 1 - usui
					if chara then
						local v = 1 - u
						local ichi = base
							* Vector3.new(
								hashi * (v * v * v + 3 * v * v * u - 3 * v * u * u - u * u * u),
								0,
								one.aida + seigyo.Z * 3 * u * v
							)
						mieru *= 1 - def.Temae * KataEnshutsu.temaeOf(
							me.X,
							me.Z,
							chara.X,
							chara.Z,
							ichi.X,
							ichi.Z,
							hado.TemaeHaba
						)
					end
				end
				ueNarabi[index + 1] = NumberSequenceKeypoint.new(u, 1 - (1 - hado.Toumei) * mieru)
				shitaNarabi[index + 1] = NumberSequenceKeypoint.new(u, 1 - (1 - hado.Shita.Toumei) * mieru)
			end
			one.ue.Transparency = NumberSequence.new(ueNarabi)
			one.shita.Transparency = NumberSequence.new(shitaNarabi)
		end

		for _, one in onpuList do
			local onpu = one.onpu
			if kawaru then
				one.basho.Position = Vector3.new(onpu.yoko * bai, onpu.ue * bai, -onpuDef.Mae)
				one.gui.Size = UDim2.fromScale(onpu.okisa * bai, onpu.okisa * bai)
			end
			local ichi = base * one.basho.Position
			local usui = math.max(kie, chikaiOf(onpuDef.Chikai, (ichi - me).Magnitude))
			if chara then
				local temae =
					KataEnshutsu.temaeOf(me.X, me.Z, chara.X, chara.Z, ichi.X, ichi.Z, onpu.hanhaba * onpuDef.TemaeHaba)
				if temae > 0 then
					-- 札の下の縁が、操作キャラの所でどの高さに写るか。頭より上を抜ける札は体を隠さない
					local toChara = Vector3.new(chara.X - me.X, 0, chara.Z - me.Z)
					local oku = math.max((ichi - me):Dot(toChara.Unit), 0.1)
					local shita = me.Y + (ichi.Y - onpu.okisa * bai * 0.38 - me.Y) * toChara.Magnitude / oku
					usui = math.max(usui, def.Temae * temae * math.clamp(chara.Y + ATAMA - shita, 0, 1))
				end
			end
			one.label.ImageTransparency = usui
		end
	end
end

-- 音符の絵を、宙の小さい札に貼ったまま持っておく（WazaIkimono.yomu と同じ。初めて弾いた音から絵が写るように）
function Otonami.yomu()
	local dai = daiOf("OtonamiE")
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(MOTSU_PX, MOTSU_PX)
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.ImageTransparency = MOTSU_TOUMEI
	label.Size = UDim2.fromScale(1, 1)
	label.Image = ArashiDogu.ONPU.image
	label.Parent = gui
	gui.Parent = dai
	dai.Parent = workspace
end

return Otonami
