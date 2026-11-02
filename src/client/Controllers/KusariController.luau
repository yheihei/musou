--!strict
-- カルマの鎖鎌の見た目（#108 の PM判断 2026-11-02 23:00）。判定と命中はサーバーだけが決め、ここは見た目だけ。
-- 個体（workspace.JoninKotai の子）の Attribute（Kusari.KATA・AT・BAI。JoninKotaiService が型の始めに書き、型を終えたら消す）を
-- 見張り、位置は ReplicatedStorage.Shared.Kusari がサーバーの時間軸で決める。
--
-- - 分銅の型（Config.luau の Kata 節の型の Kusari）の間は、右手の分銅を隠して、同じ形の分銅を体の周りへ飛ばし、右手から鎖（Beam）で
--   つなぎ、通った跡（Trail）を引く。分銅の位置は判定の半径まで届く（Kusari.spec.luau）
-- - 回す型（Mawashi）は、物理を進める前（PreSimulation。Animator が Transform を書いた後）に右腕の骨の Transform を書き換えて
--   頭の上で回す（KuchuUdeController と同じ。Transform は複製されないので、全員の画面でここが書く）
-- - 瞳術の型（Hitomi）は、判定の時刻まで顔の骨の位置に赤い光の玉を2つ置いて、脈打たせる
-- - 部品は自分の画面の workspace.KusariMitame に置き、固定し、当たり判定・接触・空間クエリ・影から外す
-- - 確かめる用に Folder の Attribute に、分銅を出した回数（Kaisu）と目を光らせた回数（Hitomi）と、最後の分銅の体の中心からの
--   水平の距離の最大（Saidai）を書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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
-- 目の光の玉の直径・顔の骨（FACE_BONE）から見た左右の位置・脈の速さ（回/秒）・色。仮の体（下忍の型紙を 1.2 倍）の顔に合わせた値
local HITOMI_SIZE = 0.34
local HITOMI_YOKO = 0.42
local FACE_BONE = "headfront"
local HITOMI_MYAKU = 4
local HITOMI_IRO = Color3.fromRGB(255, 25, 50)

type Mitame = {
	fundo: Part?,
	kusari: Beam?,
	saki: Attachment?,
	hitomi: { Part }?,
	-- 隠している右手の分銅の部品
	kakushita: { BasePart },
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

-- 右手の分銅の持ち手の Attachment（Buki.KUSARI_SAKI）
local function tesakiOf(model: Model): Attachment?
	local migi = model:FindFirstChild("Buki")
	return if migi then migi:FindFirstChild(Buki.KUSARI_SAKI, true) :: Attachment? else nil
end

-- 分銅と鎖と跡を作る
local function fundoWoDasu(model: Model, mitame: Mitame)
	local tesaki = tesakiOf(model)
	if not tesaki then
		return
	end
	local migi = model:FindFirstChild("Buki")
	for _, part in (migi :: Instance):GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = 1
			table.insert(mitame.kakushita, part)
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
	mitame.fundo, mitame.kusari, mitame.saki = fundo, kusari, saki
	folder:SetAttribute("Kaisu", (folder:GetAttribute("Kaisu") or 0) :: number + 1)
	folder:SetAttribute("Saidai", 0)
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
	for _, tama in mitame.hitomi or {} do
		tama:Destroy()
	end
	for _, part in mitame.kakushita do
		part.LocalTransparencyModifier = 0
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

-- 骨の長さの向き（+Y）を、world の向き direction へ向ける Transform（KuchuUdeController と同じ）
local function mukeru(base: CFrame, direction: Vector3): CFrame
	local d = base:VectorToObjectSpace(direction).Unit
	local axis = Vector3.new(d.Z, 0, -d.X)
	local length = axis.Magnitude
	if length < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis / length, math.atan2(length, d.Y))
end

-- 右腕を頭の上へ上げて、分銅の向きへ少し傾ける。重み ude で今のモーションの姿と混ぜる
local function udeWoAgeru(model: Model, root: BasePart, jotai: Kusari.Jotai)
	local spine = boneOf(model, "Spine")
	local kata, ude, hiji = boneOf(model, "RightShoulder"), boneOf(model, "RightArm"), boneOf(model, "RightForeArm")
	if not spine or not kata or not ude or not hiji then
		return
	end
	local omomi = jotai.ude
	local muki =
		root.CFrame:VectorToWorldSpace(Vector3.new(math.sin(jotai.kakudo) * 0.4, 1, -math.cos(jotai.kakudo) * 0.4))
	kata.Transform = kata.Transform:Lerp(CFrame.identity, omomi)
	local udeBase = spine.TransformedWorldCFrame * kata.CFrame * kata.Transform * ude.CFrame
	ude.Transform = ude.Transform:Lerp(mukeru(udeBase, muki), omomi)
	local hijiBase = udeBase * ude.Transform * hiji.CFrame
	hiji.Transform = hiji.Transform:Lerp(mukeru(hijiBase, muki), omomi)
end

local function hitomiWoDasu(mitame: Mitame)
	local tama = {}
	for index = 1, 2 do
		local part = buhinWoTsukuru(`Hitomi{index}`, HITOMI_SIZE, HITOMI_IRO, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = HITOMI_IRO
		light.Range = 8
		light.Brightness = 3
		light.Parent = part
		table.insert(tama, part)
	end
	mitame.hitomi = tama
	folder:SetAttribute("Hitomi", (folder:GetAttribute("Hitomi") or 0) :: number + 1)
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
		local timeline = Kata.timelineOf(entry.def, if type(bai) == "number" then bai else 1)
		local t = serverNow - at
		local kusariDef = entry.def.Kusari
		local jotai = if kusariDef then Kusari.jotaiOf(kusariDef, timeline, t) else nil
		if jotai then
			if not current.fundo then
				fundoWoDasu(model :: Model, current)
			end
			local fundo = current.fundo
			if fundo then
				local cframe = root.CFrame
				local mae, migi = cframe.LookVector, cframe.RightVector
				local wa = cframe.Position
					+ (mae * math.cos(jotai.kakudo) + migi * math.sin(jotai.kakudo)) * jotai.hankei
					+ Vector3.yAxis * jotai.takasa
				local tesaki = tesakiOf(model :: Model)
				local te = if tesaki then tesaki.WorldPosition else wa
				fundo.CFrame = CFrame.new(te:Lerp(wa, math.clamp(jotai.hankei / TE_KYORI, 0, 1)))
				local saidai = folder:GetAttribute("Saidai") :: number?
				if not saidai or jotai.hankei > saidai then
					folder:SetAttribute("Saidai", jotai.hankei)
				end
			end
			if jotai.ude > 0 then
				udeWoAgeru(model :: Model, root, jotai)
			end
		elseif current.fundo then
			current.fundo:Destroy()
			current.fundo = nil
			for _, part in current.kakushita do
				part.LocalTransparencyModifier = 0
			end
			table.clear(current.kakushita)
		end
		if entry.def.Hitomi then
			if t < timeline.Startup + timeline.Active then
				if not current.hitomi then
					hitomiWoDasu(current)
				end
				local face = boneOf(model :: Model, FACE_BONE)
				if face and current.hitomi then
					local base = face.TransformedWorldCFrame
					local size = HITOMI_SIZE * (1 + 0.5 * math.sin(2 * math.pi * HITOMI_MYAKU * t) ^ 2)
					for index, tama in current.hitomi do
						local yoko = if index == 1 then -HITOMI_YOKO else HITOMI_YOKO
						tama.Size = Vector3.new(size, size, size)
						tama.CFrame = CFrame.new(base.Position + root.CFrame.RightVector * yoko)
					end
				end
			elseif current.hitomi then
				for _, tama in current.hitomi do
					tama:Destroy()
				end
				current.hitomi = nil
			end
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
