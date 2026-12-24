--!strict
-- 操作キャラクターに付いてくる相棒（#598。ネムのピヨチとウサピ、シャオランのリーリー）。だれが何を連れるかと付いてき方は Config.luau の Otomo 節、
-- メッシュは KataMesh（サーバーが作った元を写す）。骨は無く、体の左右に浮かせてコードで揺らす。Config に Hashiru のある相棒（リーリー）は、
-- 浮かせずに、骨を動かして地面を走らせる（OtomoHashiri。#599）。技の描き手が yobu を呼んでいる間だけ、浮く相棒と同じ体の横の場所へ飛び乗る。
--
-- - 見た目だけ。固定した部品を自分の画面にだけ置き、当たり・接触・空間クエリから外す（複製しない。ほかのプレイヤーの相棒は、
--   それぞれの画面が Attribute の CharacterId を読んで描く）。影は、地面を走る相棒だけが落とす
-- - 体の部品（骨の体の char1）を隠している間は、相棒も同じだけ透かす（イベントシーン・手前の透かし）
-- - 技の描き手は tanomu で居場所を頼める（#600 の突進・頭突き）。毎フレーム呼んでいる間だけそこに置き、呼ばなくなったら体の横へ戻る。
--   頼みは描く回ごとに 1 度で使い切る（描き手は Heartbeat、ここは RenderStepped で進む。秒で切ると、描画の遅い端末で途切れる）

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local OtomoHashiri = require(script.Parent.OtomoHashiri)

local Otomo = {}

local FOLDER_NAME = "Otomo"
-- 骨の体のメッシュの部品（KaradaService が組む）
local KARADA_BUHIN = "char1"
-- 出番でない別の姿（Sugata）を、元の姿の体の中へしまう大きさ（ふだんの高さに対して）
local SHIMAU = 0.35

type Hitotsu = {
	def: Config.OtomoDef,
	part: MeshPart,
	moto: Vector3,
	ichi: Vector3,
	muki: number,
	tanomi: CFrame?,
	tanomiBairitsu: number,
	-- 頼みの形の潰れ（縦横の倍率）。あれば、大きさも頼みの値をすぐに使う
	tanomiKatachi: Vector3?,
	bairitsu: number,
	-- この回に、技の頼みで置いたか
	deta: boolean,
	-- 地面を走っている間の様子（体の横にいる間と、技の間は nil）
	hashiri: OtomoHashiri.Jotai?,
	-- 骨と、ふだんの高さの時の休息の置き方（骨の無いメッシュは空）
	hone: { [Bone]: CFrame },
}

-- yobareta は、次に描く回に体の横へ呼ばれているか
type Kumi = { characterId: string, otomo: { Hitotsu }, yobareta: boolean }

local kumi: { [Model]: Kumi } = {}

local function folderOf(): Folder
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = workspace
	return created
end

-- ふだんの高さに対して bairitsu 倍（katachi は縦横の潰れ）にする。骨の位置は部品の大きさに付いてこないので、一緒に直す
local function ookisa(hitotsu: Hitotsu, bairitsu: number, katachi: Vector3?)
	local size = hitotsu.moto * bairitsu * (katachi or Vector3.one)
	if hitotsu.part.Size == size then
		return
	end
	hitotsu.part.Size = size
	for bone, cf in hitotsu.hone do
		bone.CFrame = CFrame.new(cf.Position * bairitsu) * cf.Rotation
	end
end

-- 骨に姿を当てる。sugata に無い骨は休息の姿
local function sugataWo(hitotsu: Hitotsu, sugata: OtomoHashiri.Sugata?)
	for bone in hitotsu.hone do
		bone.Transform = if sugata then sugata[bone.Name] or CFrame.identity else CFrame.identity
	end
end

-- 元のメッシュを写して高さ nagasa にする。まだ届いていなければ nil（次のフレームに作り直す）
local function utsusu(def: Config.OtomoDef): MeshPart?
	local oki = ReplicatedStorage:FindFirstChild(KataMesh.FOLDER)
	local moto = if oki then oki:FindFirstChild(def.Mesh) else nil
	if not moto or not moto:IsA("MeshPart") then
		return nil
	end
	local part = moto:Clone()
	local bairitsu = def.Nagasa / moto.MeshSize.Y
	part.Size = moto.MeshSize * bairitsu
	for _, bone in part:GetDescendants() do
		if bone:IsA("Bone") then
			bone.CFrame = CFrame.new(bone.Position * bairitsu) * bone.CFrame.Rotation
		end
	end
	-- 地面を走る相棒は、影が無いと浮いて見える
	part.CastShadow = def.Hashiru ~= nil
	part.Parent = folderOf()
	return part
end

local function kesu(character: Model)
	local item = kumi[character]
	if item then
		kumi[character] = nil
		for _, hitotsu in item.otomo do
			hitotsu.part:Destroy()
		end
	end
end

local function kumiOf(character: Model, characterId: string, root: BasePart): Kumi?
	local item = kumi[character]
	if item and item.characterId == characterId then
		return item
	end
	kesu(character)
	local otomo: { Hitotsu } = {}
	for _, def in Config.Otomo.Hito[characterId] do
		local part = utsusu(def)
		if not part then
			for _, hitotsu in otomo do
				hitotsu.part:Destroy()
			end
			return nil
		end
		local hone: { [Bone]: CFrame } = {}
		for _, bone in part:GetDescendants() do
			if bone:IsA("Bone") then
				hone[bone] = bone.CFrame
			end
		end
		table.insert(otomo, {
			def = def,
			part = part,
			moto = part.Size,
			ichi = root.Position,
			muki = 0,
			tanomiBairitsu = 1,
			bairitsu = 1,
			deta = false,
			hone = hone,
		})
	end
	-- 絵は映してから取りに行くので、先に読み込む（別の姿 Sugata は、これに加えて shimau でいつも描いておく）
	task.spawn(function()
		local parts: { Instance } = {}
		for _, hitotsu in otomo do
			table.insert(parts, hitotsu.part)
		end
		ContentProvider:PreloadAsync(parts)
	end)
	local atarashii: Kumi = { characterId = characterId, otomo = otomo, yobareta = false }
	kumi[character] = atarashii
	return atarashii
end

local function hitotsuOf(character: Model, mesh: string): Hitotsu?
	local item = kumi[character]
	if item then
		for _, hitotsu in item.otomo do
			if hitotsu.def.Mesh == mesh then
				return hitotsu
			end
		end
	end
	return nil
end

-- 体 character の相棒 mesh が今いる所。連れていない・まだ描いていなければ nil
function Otomo.ichiOf(character: Model, mesh: string): Vector3?
	local hitotsu = hitotsuOf(character, mesh)
	return if hitotsu then hitotsu.ichi else nil
end

-- 体 character の相棒 mesh の、ふだんの高さ（スタッド）。連れていなければ 1
function Otomo.nagasaOf(character: Model, mesh: string): number
	local hitotsu = hitotsuOf(character, mesh)
	return if hitotsu then hitotsu.def.Nagasa else 1
end

-- 体 character の相棒 mesh を、次に描く回は cframe に高さ takasa（スタッド）で置く（技の描き手が毎フレーム呼ぶ）。
-- katachi は形の潰れ（縦横の倍率）。省くと、大きさは今の値から滑らかに寄せる
function Otomo.tanomu(character: Model, mesh: string, cframe: CFrame, takasa: number, katachi: Vector3?)
	local hitotsu = hitotsuOf(character, mesh)
	if hitotsu then
		hitotsu.tanomi = cframe
		hitotsu.tanomiBairitsu = takasa / hitotsu.def.Nagasa
		hitotsu.tanomiKatachi = katachi
	end
end

-- 体 character の相棒を、次に描く回は体の横（Config の Migi・Mae・Ue）へ呼ぶ（相棒の出る技の間、描き手が毎フレーム呼ぶ）。
-- 地面を走る相棒が、構えの手もとへ飛び乗ってから技に出るように。もともと浮いている相棒は変わらない
function Otomo.yobu(character: Model)
	local item = kumi[character]
	if item then
		item.yobareta = true
	end
end

-- 別の姿（Sugata）が技に出ている間は、元の姿の居場所を合わせておく（技が終わったら、そこから戻る）。出番でない別の姿は、今見えている
-- 姿の体の中へ小さくしまう。透明にして隠すと描かれず、先に読み込んでも、初めて出す技の間ずっと灰色のことがある（#601）。
-- 体を透かしている間だけは中が見えるので消す
local function shimau(item: Kumi, sukashi: number)
	for _, moto in item.otomo do
		if moto.def.Sugata then
			continue
		end
		local mieru = moto
		for _, hitotsu in item.otomo do
			if hitotsu.def.Sugata == moto.def.Mesh and hitotsu.deta then
				mieru = hitotsu
				moto.ichi, moto.muki, moto.hashiri = hitotsu.ichi, hitotsu.muki, nil
				moto.bairitsu = hitotsu.bairitsu * hitotsu.def.Nagasa / moto.def.Nagasa
			end
		end
		local naka = mieru.part.CFrame
		for bone, cf in mieru.hone do
			-- 根の骨が傾けた分だけ、しまう所も動かす
			if bone.Parent == mieru.part then
				naka *= cf * bone.Transform * cf:Inverse()
			end
		end
		for _, hitotsu in item.otomo do
			if hitotsu.def.Sugata == moto.def.Mesh and not hitotsu.deta then
				hitotsu.part.CFrame = naka
				hitotsu.ichi, hitotsu.muki = moto.ichi, moto.muki
				hitotsu.bairitsu = SHIMAU
				ookisa(hitotsu, SHIMAU)
				hitotsu.part.LocalTransparencyModifier = if sukashi > 0 then 1 else 0
			end
		end
	end
end

-- 体 character の相棒を 1 フレーム進める。相棒の無い人物・消えた体・遠い体は片付ける
function Otomo.koshin(character: Model, characterId: string?, dt: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local kamera = workspace.CurrentCamera
	if
		not characterId
		or not Config.Otomo.Hito[characterId]
		or not root
		or not root:IsA("BasePart")
		or not humanoid
		or not kamera
		or (kamera.CFrame.Position - root.Position).Magnitude > Config.Otomo.Mieru
	then
		kesu(character)
		return
	end
	local item = kumiOf(character, characterId, root)
	if not item then
		return
	end
	local section = Config.Otomo
	local ima = os.clock()
	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local yoko = CFrame.Angles(0, yaw, 0)
	local ashimoto = root.Position - Vector3.yAxis * (root.Size.Y / 2 + humanoid.HipHeight)
	local hayasa = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	local karada = character:FindFirstChild(KARADA_BUHIN)
	local sukashi = if karada and karada:IsA("BasePart")
		then math.max(karada.LocalTransparencyModifier, karada.Transparency)
		else 0
	-- 同じ相棒の別の姿は、技が頼んだ回だけ出し、その間は元の姿を消す
	local kakusu: { [string]: boolean } = {}
	for _, hitotsu in item.otomo do
		local moto = hitotsu.def.Sugata
		if moto and hitotsu.tanomi then
			kakusu[moto] = true
		end
	end
	local yobareta = item.yobareta
	item.yobareta = false
	for _, hitotsu in item.otomo do
		local def = hitotsu.def
		local part = hitotsu.part
		part.LocalTransparencyModifier = if kakusu[def.Mesh] then 1 else sukashi
		local tanomi = hitotsu.tanomi
		hitotsu.deta = tanomi ~= nil
		local bairitsu = 1
		local hashiru = def.Hashiru
		-- 走りの足もとの置き方と、骨の回転
		local ashi: CFrame?, sugata: OtomoHashiri.Sugata? = nil, nil
		if tanomi or yobareta or not hashiru then
			hitotsu.hashiri = nil
		else
			local jotai = hitotsu.hashiri
				or OtomoHashiri.hajime(
					hitotsu.ichi - Vector3.yAxis * hitotsu.moto.Y * hitotsu.bairitsu / 2,
					hitotsu.muki
				)
			hitotsu.hashiri = jotai
			ashi, sugata = OtomoHashiri.koshin(
				jotai,
				hashiru,
				{ ashimoto = ashimoto, yaw = yaw, joge = root.AssemblyLinearVelocity.Y },
				section.Hanare,
				dt
			)
		end
		sugataWo(hitotsu, sugata)
		if tanomi then
			hitotsu.tanomi = nil
			bairitsu = hitotsu.tanomiBairitsu
			hitotsu.ichi = tanomi.Position
			local mae = tanomi.LookVector
			hitotsu.muki = math.atan2(-mae.X, -mae.Z)
			part.CFrame = tanomi
		elseif ashi and hitotsu.hashiri then
			local cframe = ashi * CFrame.new(0, hitotsu.moto.Y * hitotsu.bairitsu / 2, 0)
			hitotsu.ichi, hitotsu.muki = cframe.Position, hitotsu.hashiri.muki
			part.CFrame = cframe
		else
			local shu = (ima / section.YureByo + def.Zure) * 2 * math.pi
			local basho = ashimoto
				+ yoko:VectorToWorldSpace(Vector3.new(def.Migi, def.Ue + math.sin(shu) * section.YureHaba, -def.Mae))
			hitotsu.ichi = if (basho - hitotsu.ichi).Magnitude > section.Hanare
				then basho
				else hitotsu.ichi:Lerp(basho, 1 - math.exp(-section.Yose * dt))
			local sa = (yaw - hitotsu.muki + math.pi) % (2 * math.pi) - math.pi
			hitotsu.muki += sa * (1 - math.exp(-section.MukiYose * dt))
			local mae = math.rad(section.HashiriKaku) * math.min(hayasa / section.HashiriHayasa, 1)
			part.CFrame = CFrame.new(hitotsu.ichi)
				* CFrame.Angles(0, hitotsu.muki, 0)
				* CFrame.Angles(-mae, 0, math.cos(shu) * math.rad(section.YureKaku))
		end
		local katachi = hitotsu.tanomiKatachi
		if tanomi and katachi then
			hitotsu.bairitsu = bairitsu
			ookisa(hitotsu, bairitsu, katachi)
		else
			hitotsu.tanomiKatachi = nil
			hitotsu.bairitsu += (bairitsu - hitotsu.bairitsu) * (1 - math.exp(-24 * dt))
			if math.abs(bairitsu - hitotsu.bairitsu) < 0.01 then
				hitotsu.bairitsu = bairitsu
			end
			ookisa(hitotsu, hitotsu.bairitsu)
		end
	end
	shimau(item, sukashi)
end

-- 体が workspace から消えた相棒を片付ける
function Otomo.katazuke()
	for character in kumi do
		if not character:IsDescendantOf(workspace) then
			kesu(character)
		end
	end
end

return Otomo
