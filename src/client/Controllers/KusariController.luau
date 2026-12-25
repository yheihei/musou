--!strict
-- カルマの鎖鎌の見た目（#108 の PM判断 2026-11-02 23:00）。判定と命中はサーバーだけが決め、ここは見た目だけ。
-- 個体（workspace.JoninKotai の子）の Attribute（Kusari.KATA・AT・BAI。JoninKotaiService が型の始めに書き、型を終えたら消す）を
-- 見張り、位置は ReplicatedStorage.Shared.Kusari がサーバーの時間軸で決める。
--
-- - 分銅の型（Config.luau の Kata 節の型の Kusari）の間は、右手の分銅を隠して、同じ形の分銅を体の周りへ飛ばし、右手から鎖（Beam）で
--   つなぎ、通った跡（Trail）を引く。分銅の位置は判定の半径まで届く（Kusari.spec.luau）
-- - 分銅の型は、物理を進める前（PreSimulation。Animator が Transform を書いた後）に右腕と胸の骨の Transform を書き換えて、頭の上で回し、
--   薙ぎでは腕を分銅へ伸ばして胸を振る（KuchuUdeController と同じ。Transform は複製されないので、全員の画面でここが書く）
-- - 瞳術の型（Hitomi）は、両腕を下ろして頭と胸を書き（姿は Kusari.hitomiOf）、目の位置に赤い光の玉を2つ置いて脈打たせる。判定の時刻に
--   目から横へ光が走り、判定の半径の先の足元へ細い視線が伸びる。手からは何も出さない
-- - 炎の型（型の Kusari の Honoo。カルマの無双だけ。#108 の追加要件 2026-11-06）は、分銅を出している間、分銅から炎の粒を出して光らせ、
--   手元から分銅までの鎖に黄白の芯と橙の外炎の Beam を重ね、鎖に沿って並べた点からも炎の粒を出す。分銅の後ろには、通ってきた輪の上に
--   点を並べて Beam でつなぎ、黄白から橙・赤へ細く薄れる炎の弧を引く（Trail はコマの間を直線で結び、速く回る輪では弦になるので使わない）。
--   粒は世界に残るので、回る鎖の後ろにも炎が散る。部品はみな分銅の子なので、分銅を消せば（型の終わり・やめた・個体が消えた）炎も残らない。
--   判定・予兆・威力は変えない
-- - 部品は自分の画面の workspace.KusariMitame に置き、固定し、当たり判定・接触・空間クエリ・影から外す
-- - 確かめる用に Folder の Attribute に、分銅を出した回数（Kaisu）と目を光らせた回数（Hitomi）と炎をまとわせた回数（Honoo）と、
--   最後の分銅の体の中心からの水平の距離の最大（Saidai）を書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HoneKaki = require(script.Parent.Parent.HoneKaki)
local Buki = require(ReplicatedStorage.Shared.Buki)
local Kata = require(ReplicatedStorage.Shared.Kata)
local Kusari = require(ReplicatedStorage.Shared.Kusari)

local KusariController = {}

-- 部品を置く Folder と、個体の Folder の名前（JoninKotaiService の folder）
local FOLDER_NAME = "KusariMitame"
local KOTAI_FOLDER = "JoninKotai"
-- 飛ばす分銅の直径（手の分銅より大きくして遠くから読む）・鎖の幅・色
local FUNDO_SIZE = 1.1
local KUSARI_HABA = 0.32
local KUSARI_IRO = Color3.fromRGB(165, 160, 170)
local FUNDO_IRO = Color3.fromRGB(45, 43, 48)
local ATO_IRO = Color3.fromRGB(255, 225, 200)
local ATO_BYO = 0.2
-- 分銅が手の近くにあるとき、手の位置から離していく距離（スタッド）
local TE_KYORI = 3
-- 目の光の玉の直径・頭の骨（ATAMA_BONE）から見た両目の真ん中の位置と左右の幅・脈の速さ（回/秒）・色。仮の値で、直径と位置と幅は
-- カルマの型紙の体の目に合わせた（#143。頭を 0.60 倍にして全高を 5 にそろえた体は、頭の見かけが元の 0.722 倍なので値も同じ倍率）。体を替えたら測り直す
local HITOMI_SIZE = 0.116
local ATAMA_BONE = "Head"
local HITOMI_ICHI = Vector3.new(-0.043, 0.405, -0.578)
local HITOMI_YOKO = 0.26
local HITOMI_MYAKU = 4
local HITOMI_IRO = Color3.fromRGB(255, 25, 50)
-- 閃きの光の線の色・横と縦の長さ・根元の幅。視線の根元と先の幅。視線の先の高さ（体の中心から足元まで）
local HIRAMEKI_IRO = Color3.fromRGB(255, 170, 170)
local HIRAMEKI_YOKO = 3.2
local HIRAMEKI_TATE = 1.1
local HIRAMEKI_HABA = 0.2
local SHISEN_HABA = 0.14
local SHISEN_SAKI_HABA = 0.03
local ASHIMOTO = 3
-- 瞳術で腕を下ろす向き（体から見た外への開き）。肘から先は少し前へ
local ORO_UDE_SOTO = 0.3
local ORO_HIJI_SOTO = 0.15
local ORO_HIJI_MAE = 0.2
-- 上げた腕の向き。頭の上のときの水平の成分と、分銅へ伸ばしたときの高さの成分
local UDE_YOKO = 0.4
local UDE_NOBI_TATE = 0.1
-- 無双の炎。粒の絵（Studio に入っている炎の絵）・芯の黄白・炎の橙・先の赤
local HONOO_E = "rbxasset://textures/particles/fire_main.dds"
local HONOO_SHIN = Color3.fromRGB(255, 244, 196)
local HONOO_IRO = Color3.fromRGB(255, 150, 40)
local HONOO_SAKI = Color3.fromRGB(215, 55, 20)
-- 鎖に沿って炎の粒を出す点の数（手と分銅の間に等間隔）。鎖の芯と外炎の幅。分銅と鎖の点の粒の大きさと 1 秒の数
local HONOO_TEN = 6
local HONOO_SHIN_HABA = 0.45
local HONOO_SOTO_HABA = 1.3
local HONOO_FUNDO_TSUBU = 3
local HONOO_FUNDO_KAZU = 200
local HONOO_KUSARI_TSUBU = 2
local HONOO_KUSARI_KAZU = 90
-- 分銅の後ろの炎の弧の長さ（輪の角度。半周より短くして、輪の残りと予兆の円と地面を隠さない）・区切りの数。弧は橙の外炎と黄白の芯の2重で、
-- それぞれの分銅の所の幅と先の幅
local HONOO_ATO_KAKUDO = math.rad(160)
local HONOO_ATO_KUGIRI = 16
local HONOO_ATO_SOTO = { 2.4, 0.4 }
local HONOO_ATO_SHIN = { 0.8, 0.1 }
-- 外炎の光り方（加算の光を弱めて、明るい地面の上でも橙を保つ）。芯は 1
local HONOO_SOTO_HIKARI = 0.25
-- 分銅の光の届く距離と強さ
local HONOO_HIKARI_KYORI = 10
local HONOO_HIKARI_TSUYOSA = 2

type Mitame = {
	fundo: Part?,
	kusari: Beam?,
	saki: Attachment?,
	hitomi: { Part }?,
	-- 目の光の閃きの線の先（横に2つ・縦に2つの Attachment と Beam の組）と、視線の Beam と視線の先
	hirameki: { { saki: Attachment, beam: Beam, nagasa: number } }?,
	shisen: { Beam }?,
	mesaki: Part?,
	-- 炎の型で、鎖に沿って炎の粒を出す点（分銅の子。手元に近い順）と、分銅の後ろの炎の弧の点（分銅の子。分銅に近い順）
	honooTen: { Attachment }?,
	honooAto: { Attachment }?,
	-- 隠している右手の分銅の部品と、元の Transparency（LocalTransparencyModifier は、手前の体を薄くする TemaeTomeiController が書く）
	kakushita: { [BasePart]: number },
	kata: string,
	at: number,
}

local folder: Folder
local mitameOf: { [Model]: Mitame } = {}
-- 個体の骨（右腕と頭）の控え
local honeOf: { [Model]: { [string]: Bone } } = {}

local function buhinWoTsukuru(name: string, size: number, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(size, size, size)
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = folder
	return part
end

local function honooNoIro(): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, HONOO_SHIN),
		ColorSequenceKeypoint.new(0.35, HONOO_IRO),
		ColorSequenceKeypoint.new(1, HONOO_SAKI),
	})
end

-- 炎の弧の、分銅から先へ p（0〜1）の所の色
local function honooNoIroAt(p: number): Color3
	return if p < 0.35 then HONOO_SHIN:Lerp(HONOO_IRO, p / 0.35) else HONOO_IRO:Lerp(HONOO_SAKI, (p - 0.35) / 0.65)
end

-- 炎の粒。世界に残して（LockedToPart false）、回る分銅と鎖の後ろに軌跡を伸ばす。少し上へ昇らせる
local function honooNoTsubu(parent: Instance, ookisa: number, kazu: number): ParticleEmitter
	local tsubu = Instance.new("ParticleEmitter")
	tsubu.Name = "Honoo"
	tsubu.Texture = HONOO_E
	tsubu.Color = honooNoIro()
	tsubu.LightEmission = 0.5
	tsubu.LightInfluence = 0
	tsubu.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, ookisa),
		NumberSequenceKeypoint.new(0.6, ookisa * 0.7),
		NumberSequenceKeypoint.new(1, 0),
	})
	tsubu.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	tsubu.Lifetime = NumberRange.new(0.25, 0.45)
	tsubu.Rate = kazu
	tsubu.Speed = NumberRange.new(2, 4)
	tsubu.SpreadAngle = Vector2.new(30, 30)
	tsubu.Acceleration = Vector3.new(0, 6, 0)
	tsubu.Rotation = NumberRange.new(0, 360)
	tsubu.RotSpeed = NumberRange.new(-120, 120)
	tsubu.Parent = parent
	return tsubu
end

local function honooNoBeam(
	name: string,
	a0: Attachment,
	a1: Attachment,
	haba: { number },
	iro: ColorSequence,
	toumei: NumberSequence,
	hikari: number,
	parent: Instance
)
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = haba[1]
	beam.Width1 = haba[2]
	beam.Color = iro
	beam.Transparency = toumei
	beam.FaceCamera = true
	beam.LightEmission = hikari
	beam.LightInfluence = 0
	beam.Parent = parent
end

-- 分銅と鎖に炎をまとわせる。部品はみな分銅の子
local function honooWoMatou(fundo: Part, tesaki: Attachment, saki: Attachment, mitame: Mitame)
	honooNoTsubu(fundo, HONOO_FUNDO_TSUBU, HONOO_FUNDO_KAZU)
	local hikari = Instance.new("PointLight")
	hikari.Name = "Honoo"
	hikari.Color = HONOO_IRO
	hikari.Range = HONOO_HIKARI_KYORI
	hikari.Brightness = HONOO_HIKARI_TSUYOSA
	hikari.Parent = fundo
	local kusariSoto = ColorSequence.new(HONOO_IRO, HONOO_SAKI)
	local sotoHaba = { HONOO_SOTO_HABA, HONOO_SOTO_HABA }
	honooNoBeam("HonooSoto", tesaki, saki, sotoHaba, kusariSoto, NumberSequence.new(0.3), HONOO_SOTO_HIKARI, fundo)
	local shinHaba = { HONOO_SHIN_HABA, HONOO_SHIN_HABA }
	honooNoBeam("HonooShin", tesaki, saki, shinHaba, ColorSequence.new(HONOO_SHIN), NumberSequence.new(0.1), 1, fundo)
	local ten = {}
	for index = 1, HONOO_TEN do
		local point = Instance.new("Attachment")
		point.Name = `HonooTen{index}`
		point.Parent = fundo
		honooNoTsubu(point, HONOO_KUSARI_TSUBU, HONOO_KUSARI_KAZU)
		table.insert(ten, point)
	end
	mitame.honooTen = ten
	-- 分銅の後ろの炎の弧。分銅から先へ細く、薄く。外炎は橙から赤へ、芯は黄白から橙へ
	local ato = {}
	local mae = saki
	for index = 1, HONOO_ATO_KUGIRI do
		local point = Instance.new("Attachment")
		point.Name = `HonooAto{index}`
		point.Parent = fundo
		local p0, p1 = (index - 1) / HONOO_ATO_KUGIRI, index / HONOO_ATO_KUGIRI
		local function habaOf(haba: { number }): { number }
			return { haba[1] + (haba[2] - haba[1]) * p0, haba[1] + (haba[2] - haba[1]) * p1 }
		end
		local soto = ColorSequence.new(HONOO_IRO:Lerp(HONOO_SAKI, p0), HONOO_IRO:Lerp(HONOO_SAKI, p1))
		local sotoToumei = NumberSequence.new(0.15 + 0.85 * p0 ^ 1.5, 0.15 + 0.85 * p1 ^ 1.5)
		honooNoBeam(
			`HonooAtoSoto{index}`,
			mae,
			point,
			habaOf(HONOO_ATO_SOTO),
			soto,
			sotoToumei,
			HONOO_SOTO_HIKARI,
			fundo
		)
		local shin = ColorSequence.new(honooNoIroAt(p0), honooNoIroAt(p1))
		local shinToumei = NumberSequence.new(p0, p1)
		honooNoBeam(`HonooAtoShin{index}`, mae, point, habaOf(HONOO_ATO_SHIN), shin, shinToumei, 1, fundo)
		table.insert(ato, point)
		mae = point
	end
	mitame.honooAto = ato
	folder:SetAttribute("Honoo", (folder:GetAttribute("Honoo") or 0) :: number + 1)
end

-- 右手の分銅の持ち手の Attachment（Buki.KUSARI_SAKI）
local function tesakiOf(model: Model): Attachment?
	local migi = model:FindFirstChild("Buki")
	return if migi then migi:FindFirstChild(Buki.KUSARI_SAKI, true) :: Attachment? else nil
end

-- 分銅と鎖と跡を作る。honoo なら炎をまとわせる
local function fundoWoDasu(model: Model, mitame: Mitame, honoo: boolean)
	local tesaki = tesakiOf(model)
	if not tesaki then
		return
	end
	local migi = model:FindFirstChild("Buki")
	for _, part in (migi :: Instance):GetDescendants() do
		if part:IsA("BasePart") then
			mitame.kakushita[part] = part.Transparency
			part.Transparency = 1
		end
	end
	local fundo = buhinWoTsukuru("Fundo", FUNDO_SIZE, FUNDO_IRO, Enum.Material.Metal)
	local saki = Instance.new("Attachment")
	saki.Parent = fundo
	local kusari = Instance.new("Beam")
	kusari.Name = "Kusari"
	kusari.Attachment0 = tesaki
	kusari.Attachment1 = saki
	kusari.Width0 = KUSARI_HABA
	kusari.Width1 = KUSARI_HABA
	kusari.Color = ColorSequence.new(KUSARI_IRO)
	kusari.FaceCamera = true
	kusari.LightInfluence = 0.2
	kusari.Parent = fundo
	mitame.fundo, mitame.kusari, mitame.saki = fundo, kusari, saki
	if honoo then
		honooWoMatou(fundo, tesaki, saki, mitame)
	else
		local atoUe, atoShita = Instance.new("Attachment"), Instance.new("Attachment")
		atoUe.Position = Vector3.new(0, 0.3, 0)
		atoShita.Position = Vector3.new(0, -0.3, 0)
		atoUe.Parent = fundo
		atoShita.Parent = fundo
		local ato = Instance.new("Trail")
		ato.Attachment0 = atoUe
		ato.Attachment1 = atoShita
		ato.Lifetime = ATO_BYO
		ato.Color = ColorSequence.new(ATO_IRO)
		ato.Transparency = NumberSequence.new(0.2, 1)
		ato.LightEmission = 0.7
		ato.FaceCamera = true
		ato.Parent = fundo
	end
	folder:SetAttribute("Kaisu", (folder:GetAttribute("Kaisu") or 0) :: number + 1)
	folder:SetAttribute("Saidai", 0)
end

local function hitomiWoKesu(mitame: Mitame)
	for _, tama in mitame.hitomi or {} do
		tama:Destroy()
	end
	if mitame.mesaki then
		mitame.mesaki:Destroy()
	end
	mitame.hitomi, mitame.hirameki, mitame.shisen, mitame.mesaki = nil, nil, nil, nil
end

local function keshite(model: Model)
	local mitame = mitameOf[model]
	if not mitame then
		return
	end
	mitameOf[model] = nil
	if mitame.fundo then
		mitame.fundo:Destroy()
	end
	mitame.honooTen, mitame.honooAto = nil, nil
	hitomiWoKesu(mitame)
	for part, moto in mitame.kakushita do
		part.Transparency = moto
	end
end

local function boneOf(model: Model, name: string): Bone?
	local list = honeOf[model]
	if not list then
		local found: { [string]: Bone } = {}
		for _, item in model:GetDescendants() do
			if item:IsA("Bone") then
				found[item.Name] = item
			end
		end
		list = found
		-- まだ骨が届いていない体は覚えない（次のコマで探し直す）
		if found.Spine then
			honeOf[model] = found
		end
	end
	return (list :: { [string]: Bone })[name]
end

-- 背骨の 3 本に胸の回転を分けて掛けて、Spine の world の CFrame を返す。hineri は体の正面から右回り、mae は前へ倒す角度
local function muneWoMawasu(model: Model, root: BasePart, hineri: number, mae: number): CFrame?
	local hips = boneOf(model, "Hips")
	local list = { boneOf(model, "Spine02"), boneOf(model, "Spine01"), boneOf(model, "Spine") }
	if not hips or #list < 3 then
		return nil
	end
	local kaiten = CFrame.fromAxisAngle(Vector3.yAxis, -hineri / #list)
		* CFrame.fromAxisAngle(root.CFrame.RightVector, -mae / #list)
	local world = hips.TransformedWorldCFrame
	for _, hone in list do
		world = HoneKaki.mawasu(hone, world, kaiten)
	end
	return world
end

-- 右腕を頭の上へ上げて、分銅の向きへ少し傾ける。nobasu の分だけ分銅の方へ伸ばす。重み ude で今のモーションの姿と混ぜる
local function udeWoAgeru(model: Model, root: BasePart, jotai: Kusari.Jotai, spineWorld: CFrame)
	local kata, ude, hiji = boneOf(model, "RightShoulder"), boneOf(model, "RightArm"), boneOf(model, "RightForeArm")
	if not kata or not ude or not hiji then
		return
	end
	local omomi = jotai.ude
	local yoko = UDE_YOKO + (1 - UDE_YOKO) * jotai.nobasu
	local tate = 1 + (UDE_NOBI_TATE - 1) * jotai.nobasu
	local muki =
		root.CFrame:VectorToWorldSpace(Vector3.new(math.sin(jotai.kakudo) * yoko, tate, -math.cos(jotai.kakudo) * yoko))
	kata.Transform = kata.Transform:Lerp(CFrame.identity, omomi)
	local udeBase = spineWorld * kata.CFrame * kata.Transform * ude.CFrame
	ude.Transform = ude.Transform:Lerp(HoneKaki.mukeru(udeBase, muki), omomi)
	local hijiBase = udeBase * ude.Transform * hiji.CFrame
	hiji.Transform = hiji.Transform:Lerp(HoneKaki.mukeru(hijiBase, muki), omomi)
end

-- 両腕を下ろす。重み omomi で今のモーションの姿と混ぜる
local function udeWoOrosu(model: Model, root: BasePart, omomi: number, spineWorld: CFrame)
	for _, side in { "Left", "Right" } do
		local soto = if side == "Left" then -1 else 1
		local kata, ude, hiji =
			boneOf(model, `{side}Shoulder`), boneOf(model, `{side}Arm`), boneOf(model, `{side}ForeArm`)
		if not kata or not ude or not hiji then
			continue
		end
		kata.Transform = kata.Transform:Lerp(CFrame.identity, omomi)
		local udeBase = spineWorld * kata.CFrame * kata.Transform * ude.CFrame
		local udeMuki = root.CFrame:VectorToWorldSpace(Vector3.new(soto * ORO_UDE_SOTO, -1, 0))
		ude.Transform = ude.Transform:Lerp(HoneKaki.mukeru(udeBase, udeMuki), omomi)
		local hijiBase = udeBase * ude.Transform * hiji.CFrame
		local hijiMuki = root.CFrame:VectorToWorldSpace(Vector3.new(soto * ORO_HIJI_SOTO, -1, -ORO_HIJI_MAE))
		hiji.Transform = hiji.Transform:Lerp(HoneKaki.mukeru(hijiBase, hijiMuki), omomi)
	end
end

-- 頭を相手の方（体の正面）へ miru の重みで向け、kubi だけ伏せて、頭の world の CFrame を返す
local function atamaWoMukeru(model: Model, root: BasePart, jotai: Kusari.HitomiJotai, spineWorld: CFrame): CFrame?
	local kubi, atama = boneOf(model, "neck"), boneOf(model, ATAMA_BONE)
	if not kubi or not atama then
		return nil
	end
	local kubiWorld = spineWorld * kubi.CFrame * kubi.Transform
	local kao = -(kubiWorld * atama.CFrame * atama.Transform).ZVector
	local hoshii = root.CFrame.LookVector
	local jiku = kao:Cross(hoshii)
	local kaiten = CFrame.fromAxisAngle(root.CFrame.RightVector, -jotai.kubi)
	if jiku.Magnitude > 1e-4 then
		kaiten *= CFrame.fromAxisAngle(jiku.Unit, math.atan2(jiku.Magnitude, kao:Dot(hoshii)) * jotai.miru)
	end
	return HoneKaki.mawasu(atama, kubiWorld, kaiten)
end

local function hikariSen(a0: Attachment, a1: Attachment, iro: Color3): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = 0
	beam.Width1 = 0
	beam.Color = ColorSequence.new(iro)
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Parent = a0.Parent
	return beam
end

local function hitomiWoDasu(mitame: Mitame)
	local tama = {}
	local hirameki = {}
	local shisen = {}
	local mesaki = buhinWoTsukuru("Mesaki", 0.1, HITOMI_IRO, Enum.Material.SmoothPlastic)
	mesaki.Transparency = 1
	local sakiA = Instance.new("Attachment")
	sakiA.Parent = mesaki
	for index = 1, 2 do
		local part = buhinWoTsukuru(`Hitomi{index}`, HITOMI_SIZE, HITOMI_IRO, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = HITOMI_IRO
		light.Range = 5
		light.Brightness = 0
		light.Parent = part
		local naka = Instance.new("Attachment")
		naka.Parent = part
		for _, sen in
			{ { 1, 0, HIRAMEKI_YOKO }, { -1, 0, HIRAMEKI_YOKO }, { 0, 1, HIRAMEKI_TATE }, { 0, -1, HIRAMEKI_TATE } }
		do
			local saki = Instance.new("Attachment")
			saki.Name = "Saki"
			saki.Position = Vector3.new(sen[1], sen[2], 0)
			saki.Parent = part
			table.insert(hirameki, { saki = saki, beam = hikariSen(naka, saki, HIRAMEKI_IRO), nagasa = sen[3] })
		end
		table.insert(shisen, hikariSen(naka, sakiA, HITOMI_IRO))
		table.insert(tama, part)
	end
	mitame.hitomi, mitame.hirameki, mitame.shisen, mitame.mesaki = tama, hirameki, shisen, mesaki
	folder:SetAttribute("Hitomi", (folder:GetAttribute("Hitomi") or 0) :: number + 1)
end

-- 目の光と閃きと視線を、頭の world の CFrame atama に合わせて置く。hankei は判定の半径（視線の届く所）
local function hitomiWoKaku(
	mitame: Mitame,
	atama: CFrame,
	root: BasePart,
	jotai: Kusari.HitomiJotai,
	t: number,
	hankei: number
)
	local myaku = 1 + 0.25 * math.sin(2 * math.pi * HITOMI_MYAKU * t) ^ 2
	local size = HITOMI_SIZE * jotai.me * myaku * (1 + 0.3 * jotai.hirameki)
	for index, tama in mitame.hitomi or {} do
		local yoko = if index == 1 then -HITOMI_YOKO else HITOMI_YOKO
		tama.Size = Vector3.new(size, size, size)
		tama.CFrame = atama * CFrame.new(HITOMI_ICHI + Vector3.new(yoko, 0, 0))
		local light = tama:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = 1.2 * jotai.hikari + 2.5 * jotai.hirameki
		end
	end
	for _, sen in mitame.hirameki or {} do
		sen.saki.Position = sen.saki.Position.Unit * (sen.nagasa * jotai.hirameki + 0.01)
		sen.beam.Width0 = HIRAMEKI_HABA * jotai.hirameki
	end
	if mitame.mesaki then
		mitame.mesaki.CFrame = CFrame.new(root.Position + root.CFrame.LookVector * hankei - Vector3.yAxis * ASHIMOTO)
	end
	for _, beam in mitame.shisen or {} do
		beam.Width0 = SHISEN_HABA * jotai.hirameki
		beam.Width1 = SHISEN_SAKI_HABA * jotai.hirameki
	end
end

-- 体の CFrame から見た、角度 kakudo・半径 hankei・高さ takasa の輪の上の位置
local function waNoIchi(cframe: CFrame, kakudo: number, hankei: number, takasa: number): Vector3
	return cframe.Position
		+ (cframe.LookVector * math.cos(kakudo) + cframe.RightVector * math.sin(kakudo)) * hankei
		+ Vector3.yAxis * takasa
end

local function step()
	local kotaiFolder = workspace:FindFirstChild(KOTAI_FOLDER)
	if not kotaiFolder then
		return
	end
	local serverNow = workspace:GetServerTimeNow()
	for model, _ in mitameOf do
		if not model:IsDescendantOf(workspace) or not model:GetAttribute(Kusari.AT) then
			keshite(model)
		end
	end
	for model, _ in honeOf do
		if not model:IsDescendantOf(workspace) then
			honeOf[model] = nil
		end
	end
	for _, model in kotaiFolder:GetChildren() do
		local at = model:GetAttribute(Kusari.AT)
		if not model:IsA("Model") or type(at) ~= "number" then
			continue
		end
		local kataId = model:GetAttribute(Kusari.KATA)
		local entry = if type(kataId) == "string" then Kata.get(kataId) else nil
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not entry or not root then
			continue
		end
		local mitame = mitameOf[model]
		if mitame and mitame.at ~= at then
			keshite(model)
			mitame = nil
		end
		if not mitame then
			local created: Mitame = { kakushita = {}, kata = entry.id, at = at }
			mitameOf[model] = created
			mitame = created
		end
		local current = mitame :: Mitame
		local bai = model:GetAttribute(Kusari.BAI)
		-- 型の速さ（#426。将の強さの組で型を速く出す時にサーバーが個体へ書く）も、サーバーと同じ写しで掛ける
		local timeline = Kata.timelineOf(entry.def, if type(bai) == "number" then bai else 1, Kata.kotaiHayasaOf(model))
		local t = serverNow - at
		local kusariDef = entry.def.Kusari
		local jotai = if kusariDef then Kusari.jotaiOf(kusariDef, timeline, t) else nil
		if jotai then
			if not current.fundo then
				fundoWoDasu(model :: Model, current, (kusariDef :: Kusari.Def).Honoo == true)
			end
			local fundo = current.fundo
			if fundo then
				local cframe = root.CFrame
				local wa = waNoIchi(cframe, jotai.kakudo, jotai.hankei, jotai.takasa)
				local tesaki = tesakiOf(model :: Model)
				local te = if tesaki then tesaki.WorldPosition else wa
				local nobi = math.clamp(jotai.hankei / TE_KYORI, 0, 1)
				fundo.CFrame = CFrame.new(te:Lerp(wa, nobi))
				-- 炎の点は手元から分銅までの鎖の上に等間隔に、弧の点は今の輪の上の分銅の後ろ（回ってきた側）に置く
				local ten = current.honooTen
				if ten then
					for index, point in ten do
						point.WorldPosition = te:Lerp(fundo.Position, index / (#ten + 1))
					end
				end
				local ato = current.honooAto
				if ato then
					for index, point in ato do
						local kakudo = jotai.kakudo - HONOO_ATO_KAKUDO * index / #ato
						point.WorldPosition = te:Lerp(waNoIchi(cframe, kakudo, jotai.hankei, jotai.takasa), nobi)
					end
				end
				local saidai = folder:GetAttribute("Saidai") :: number?
				if not saidai or jotai.hankei > saidai then
					folder:SetAttribute("Saidai", jotai.hankei)
				end
			end
			if jotai.ude > 0 or jotai.hineri ~= 0 or jotai.mae ~= 0 then
				local spineWorld = muneWoMawasu(model :: Model, root, jotai.hineri, jotai.mae)
				if spineWorld then
					udeWoAgeru(model :: Model, root, jotai, spineWorld)
				end
			end
		elseif current.fundo then
			current.fundo:Destroy()
			current.fundo = nil
			current.honooTen, current.honooAto = nil, nil
			for part, moto in current.kakushita do
				part.Transparency = moto
			end
			table.clear(current.kakushita)
		end
		local hitomi = if entry.def.Hitomi then Kusari.hitomiOf(timeline, t) else nil
		if hitomi then
			local spineWorld = muneWoMawasu(model :: Model, root, 0, -hitomi.mune)
			if spineWorld then
				udeWoOrosu(model :: Model, root, hitomi.ude, spineWorld)
				local atama = atamaWoMukeru(model :: Model, root, hitomi, spineWorld)
				if atama then
					-- 骨の無い体（R15 の代わりの体や、まだ届いていない体）は目の位置が分からないので出さない
					if not current.hitomi then
						hitomiWoDasu(current)
					end
					local shape = entry.def.Hits[1].Shape :: any
					hitomiWoKaku(current, atama, root, hitomi, t, shape.Radius)
				end
			end
		elseif current.hitomi then
			hitomiWoKesu(current)
		end
	end
end

function KusariController.start()
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = workspace
	folder = created
	RunService.PreSimulation:Connect(step)
end

return KusariController
