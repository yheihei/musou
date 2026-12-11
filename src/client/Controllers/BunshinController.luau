--!strict
-- 分身の見た目（#293。コンガの突進）。判定と命中はサーバーだけが決め、ここは見た目だけ。
-- 個体（workspace.JoninKotai の子）の Attribute（Bunshin.KATA・KARA・MADE。JoninKotaiService が型の始めに書き、型をやめたら MADE を消す）を
-- 見張り、型の Bunshin（Config.luau の BunshinDef）のある型の、判定の出ている間（Active）だけ、体の写しを左右に並べる。
-- 出る間と並べ方と透明度は ReplicatedStorage.Shared.Bunshin がサーバーの時間軸で決める。人物や型 ID では分けない。
--
-- - 写しは、個体の見える部品（HumanoidRootPart と見えない部品を除く。骨の体は char1 と飾りと武器、R15 の代わりの体は体の部品）を
--   1 つずつ写して作る。写した部品は固定し、当たり判定・接触・空間クエリ・影から外し、半透明にする（Bunshin.tomeiOf）
-- - 写した部品の中は、骨（Bone）・表面（SurfaceAppearance）・形（SpecialMesh など）・貼り絵（Decal・Texture）だけを残す。名札と
--   体力バー（頭の骨の BillboardGui）・スクリプト・音・光・粒・関節と溶接・武器を留める Attachment は消す。Humanoid は写さない
--   （個体の Model ごとは写さない）ので、写しは動かず、名前も出ない。タグも外す
-- - 写しは workspace の Folder の BunshinMitame（自分の画面にだけある）に置く。個体のフォルダには置かない（ほかの見た目が個体と
--   数えない）。サーバーの体は変えないので複製は増えない
-- - 毎コマ、元の部品の位置と向きを、体の右（HumanoidRootPart の右。水平）へ横のずれだけ動かして写しに書き、骨の体は元の骨の
--   Transform（モーションの姿）を同じ名前の骨へ写す。体が踏み込めば写しも一緒に進む
-- - 出る間が終わるか、型がやめられるか（MADE が消える）、体が読み込みから外れたら、写しを消す
-- - 画面が描かれていない間も進むよう Heartbeat で動かす。そのコマのモーションと位置が決まった後に写す
-- - 確かめる用に、写しの Model（名前は Bunshin）の Attribute に元の個体の名前（Moto）と横のずれ（Yoko）を、Folder の Attribute に
--   分身を出した回数（Kaisu。型 1 回で 1）を書く
-- - 影分身の術（#411。凪紗。型の欄 Kagebunshin。ReplicatedStorage.Shared.Kagebunshin）の写しも同じ作り方で描く。個体の Attribute
--   （Kagebunshin.KATA・KARA・MADE・MIGI・NOKORI。サーバーの KagebunshinService が書く）を見張り、出る時刻から消える時刻まで、
--   残っている写し（NOKORI が "1" の番）だけを、並べる右の向き（MIGI。出した時の体の右で止めた向き）へずらして並べる。
--   攻撃が届いて消えた写しはその番だけ消す（煙はサーバーが出す）。写しのある間、本体の足元にだけ輪の印（KageShirushi）を出す。
--   写しの出た瞬間（出る時刻から DERU_OKURE 秒の内に見え始めた時だけ）、写しの所に水色の煙を少しだけ出す（#470。部品は写し 1 体に 1 つ）

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bunshin = require(ReplicatedStorage.Shared.Bunshin)
local Kagebunshin = require(ReplicatedStorage.Shared.Kagebunshin)
local Kata = require(ReplicatedStorage.Shared.Kata)

local BunshinController = {}

-- 個体を置くフォルダ（JoninKotaiService.FOLDER）、写しを置く Folder、写しの Model の名前
local KOTAI_FOLDER = "JoninKotai"
local FOLDER_NAME = "BunshinMitame"
local UTSUSHI_NAME = "Bunshin"

-- 元の部品と写した部品の組。hone は元の骨と写した骨の組（骨の体の char1 だけ）
type Buhin = {
	moto: BasePart,
	utsushi: BasePart,
	hone: { { moto: Bone, utsushi: Bone } },
}

-- 写し 1 体
type Utsushi = {
	model: Model,
	-- 体の右への横のずれ（スタッド。左は負）
	yoko: number,
	buhin: { Buhin },
}

-- 分身を出している個体。made は消えるサーバーの時刻（出した型の見分け）
type Jotai = {
	made: number,
	utsushi: { Utsushi },
}

local jotaiOf: { [Model]: Jotai } = {}

-- 影分身の写しを出している個体（#411）。made は消えるサーバーの時刻（出した回の見分け）、utsushi は写しの番 → 写し、shirushi は
-- 本体の足元の輪の印
type Kage = {
	made: number,
	migi: Vector3,
	utsushi: { [number]: Utsushi },
	shirushi: BasePart,
}
local kageOf: { [Model]: Kage } = {}
local SHIRUSHI_NAME = "KageShirushi"
-- 写しの出た瞬間の煙（#470）。出る時刻からこの秒より後に見え始めた写しには出さない。粒の数・大きさ・残る秒・名前
local DERU_OKURE = 0.4
local DERU_KAZU = 6
local DERU_OKISA = 2.4
local DERU_NOKORU = 1.2
local DERU_NAME = "KageDeru"
local KEMURI = "rbxasset://textures/particles/smoke_main.dds"
local container: Folder? = nil
local kaisu = 0

local function folderOf(): Folder
	local folder = container
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created:SetAttribute("Kaisu", kaisu)
	created.Parent = workspace
	container = created
	return created
end

-- 個体 model の、写す部品（見える部品。HumanoidRootPart は写さない）
local function mieruBuhinOf(model: Model, root: BasePart): { BasePart }
	local list: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant ~= root and descendant.Transparency < 1 then
			table.insert(list, descendant)
		end
	end
	return list
end

-- 部品 moto を写して、写しの部品にする。写せなければ nil
local function utsusu(moto: BasePart, def: Bunshin.Def): Buhin?
	local copy = moto:Clone()
	if not copy then
		return nil
	end
	-- 同じ名前の元の骨（骨の名前は体の中で重ならない）
	local motoHone: { [string]: Bone } = {}
	for _, descendant in moto:GetDescendants() do
		if descendant:IsA("Bone") then
			motoHone[descendant.Name] = descendant
		end
	end
	local hone: { { moto: Bone, utsushi: Bone } } = {}
	for _, descendant in copy:GetDescendants() do
		if not descendant:IsDescendantOf(copy) then
			-- 消した物の中にあった物
			continue
		elseif descendant:IsA("Bone") then
			local aite = motoHone[descendant.Name]
			if aite then
				table.insert(hone, { moto = aite, utsushi = descendant })
			end
		elseif descendant:IsA("Decal") then
			descendant.Transparency = Bunshin.tomeiOf(def, descendant.Transparency)
		elseif not descendant:IsA("SurfaceAppearance") and not descendant:IsA("DataModelMesh") then
			-- 名札・体力バー・スクリプト・音・光・粒・関節・溶接・中の部品（別に写す）など
			descendant:Destroy()
		end
	end
	for _, tag in copy:GetTags() do
		copy:RemoveTag(tag)
	end
	copy.Anchored = true
	copy.CanCollide = false
	copy.CanQuery = false
	copy.CanTouch = false
	copy.CastShadow = false
	copy.Transparency = Bunshin.tomeiOf(def, moto.Transparency)
	return { moto = moto, utsushi = copy, hone = hone }
end

-- 写しの部品を、元の部品の今の位置と姿から、体の右へ yoko だけずらした所へ置く。kotei を渡すと、体の今の右の代わりにその
-- 向きへずらす（影分身。#411）
local function oku(utsushi: Utsushi, root: BasePart, kotei: Vector3?)
	local migi = kotei or root.CFrame.RightVector
	local suihei = Vector3.new(migi.X, 0, migi.Z)
	local zure = if suihei.Magnitude > 1e-6 then suihei.Unit * utsushi.yoko else Vector3.zero
	for _, buhin in utsushi.buhin do
		-- 読み込みから外れた元の部品は、最後の姿のまま残す
		if buhin.moto.Parent then
			buhin.utsushi.CFrame = buhin.moto.CFrame + zure
			for _, kumi in buhin.hone do
				kumi.utsushi.Transform = kumi.moto.Transform
			end
		end
	end
end

-- 個体 model の写しを作って並べる。体がまだ届いていなければ nil（次のコマで作り直す）
local function tsukuru(model: Model, def: Bunshin.Def): { Utsushi }?
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local motoBuhin = mieruBuhinOf(model, root)
	if #motoBuhin == 0 then
		return nil
	end
	local list: { Utsushi } = {}
	for _, yoko in Bunshin.yokoOf(def) do
		local utsushiModel = Instance.new("Model")
		utsushiModel.Name = UTSUSHI_NAME
		utsushiModel:SetAttribute("Moto", model.Name)
		utsushiModel:SetAttribute("Yoko", yoko)
		local utsushi: Utsushi = { model = utsushiModel, yoko = yoko, buhin = {} }
		for _, moto in motoBuhin do
			local buhin = utsusu(moto, def)
			if buhin then
				buhin.utsushi.Parent = utsushiModel
				table.insert(utsushi.buhin, buhin)
			end
		end
		oku(utsushi, root)
		utsushiModel.Parent = folderOf()
		table.insert(list, utsushi)
	end
	kaisu += 1
	folderOf():SetAttribute("Kaisu", kaisu)
	return list
end

local function kesu(model: Model)
	local jotai = jotaiOf[model]
	if not jotai then
		return
	end
	jotaiOf[model] = nil
	for _, utsushi in jotai.utsushi do
		utsushi.model:Destroy()
	end
end

-- 個体 model が今、分身を出す間にいれば、その型の分身の決まりと消える時刻
local function imaOf(model: Model, now: number): (Bunshin.Def?, number?)
	local kataId = model:GetAttribute(Bunshin.KATA)
	local kara = model:GetAttribute(Bunshin.KARA)
	local made = model:GetAttribute(Bunshin.MADE)
	if type(kataId) ~= "string" or type(kara) ~= "number" or type(made) ~= "number" then
		return nil, nil
	end
	if not Bunshin.deteiruOf(kara, made, now) then
		return nil, nil
	end
	local entry = Kata.get(kataId)
	return if entry then entry.def.Bunshin else nil, made
end

-- 影分身（#411）: 個体 model が今、写しを出す間にいれば、その型の影分身の決まりと消える時刻と並べる右の向きと残っている写し
local function kageImaOf(model: Model, now: number): (Kagebunshin.Def?, number?, Vector3?, { boolean }?)
	local kataId = model:GetAttribute(Kagebunshin.KATA)
	local kara = model:GetAttribute(Kagebunshin.KARA)
	local made = model:GetAttribute(Kagebunshin.MADE)
	local migi = model:GetAttribute(Kagebunshin.MIGI)
	if type(kataId) ~= "string" or type(kara) ~= "number" or type(made) ~= "number" or typeof(migi) ~= "Vector3" then
		return nil, nil, nil, nil
	end
	if not Bunshin.deteiruOf(kara, made, now) then
		return nil, nil, nil, nil
	end
	local entry = Kata.get(kataId)
	local def = if entry then entry.def.Kagebunshin else nil
	if not def then
		return nil, nil, nil, nil
	end
	local moji = model:GetAttribute(Kagebunshin.NOKORI)
	return def, made, migi, Kagebunshin.nokoriOf(def, if type(moji) == "string" then moji else nil)
end

local function kageKesu(model: Model)
	local kage = kageOf[model]
	if not kage then
		return
	end
	kageOf[model] = nil
	for _, utsushi in kage.utsushi do
		utsushi.model:Destroy()
	end
	kage.shirushi:Destroy()
end

-- 本体の足元の輪の印を作る
local function shirushiWoTsukuru(model: Model, def: Kagebunshin.Def): BasePart
	local part = Instance.new("Part")
	part.Name = SHIRUSHI_NAME
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.15, def.Wa * 2, def.Wa * 2)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(def.Iro[1] or 255, def.Iro[2] or 255, def.Iro[3] or 255)
	part.Transparency = 0.35
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part:SetAttribute("Moto", model.Name)
	part.Parent = folderOf()
	return part
end

-- 写しの出た瞬間の煙を、並べる右の向き migi の写しの所に出す（#470。粒を 1 回だけ散らし、DERU_NOKORU 秒で片付ける）
local function deruKemuri(def: Kagebunshin.Def, root: BasePart, migi: Vector3)
	local here = root.Position
	local iro = Color3.fromRGB(def.Iro[1] or 255, def.Iro[2] or 255, def.Iro[3] or 255)
	for index in Kagebunshin.yokoOf(def) do
		local x, z = Kagebunshin.ichiOf(def, index, here.X, here.Z, migi.X, migi.Z)
		local part = Instance.new("Part")
		part.Name = DERU_NAME
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Position = Vector3.new(x, here.Y, z)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = KEMURI
		emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), iro)
		emitter.LightEmission = 0.5
		emitter.LightInfluence = 0
		emitter.Size = NumberSequence.new(DERU_OKISA * 0.6, DERU_OKISA)
		emitter.Transparency = NumberSequence.new(0.3, 1)
		emitter.Lifetime = NumberRange.new(0.5, 0.8)
		emitter.Speed = NumberRange.new(2, 4)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Rate = 0
		emitter.Parent = part
		part.Parent = folderOf()
		emitter:Emit(DERU_KAZU)
		task.delay(DERU_NOKORU, function()
			part:Destroy()
		end)
	end
end

-- 本体の足元（体の下端）に印を置く
local function shirushiWoOku(kage: Kage, model: Model, root: BasePart)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local takasa = if humanoid then humanoid.HipHeight + root.Size.Y / 2 else 3
	local ashimoto = root.Position - Vector3.new(0, takasa - 0.1, 0)
	kage.shirushi.CFrame = CFrame.new(ashimoto) * CFrame.Angles(0, 0, math.pi / 2)
end

-- 影分身の写しを、出す間の個体ごとに作る・並べる・消す
local function kageStep(now: number, folder: Instance)
	for model, kage in kageOf do
		local def: Kagebunshin.Def?, made: number? = nil, nil
		if model:IsDescendantOf(workspace) then
			def, made = kageImaOf(model, now)
		end
		if not def or made ~= kage.made then
			kageKesu(model)
		end
	end
	for _, child in folder:GetChildren() do
		if not child:IsA("Model") then
			continue
		end
		local def, made, migi, nokori = kageImaOf(child, now)
		local root = child:FindFirstChild("HumanoidRootPart")
		if not def or not made or not migi or not nokori or not root or not root:IsA("BasePart") then
			continue
		end
		local kage = kageOf[child]
		if not kage then
			local list = tsukuru(child, Kagebunshin.bunshinOf(def))
			if not list then
				continue
			end
			local utsushi: { [number]: Utsushi } = table.clone(list)
			kage = { made = made, migi = migi, utsushi = utsushi, shirushi = shirushiWoTsukuru(child, def) }
			kageOf[child] = kage
			local kara = child:GetAttribute(Kagebunshin.KARA)
			if type(kara) == "number" and now - kara <= DERU_OKURE then
				deruKemuri(def, root, migi)
			end
		end
		local ima = kage :: Kage
		-- 攻撃が届いて消えた写しを消す
		for index, utsushi in ima.utsushi do
			if not nokori[index] then
				utsushi.model:Destroy()
				ima.utsushi[index] = nil
			end
		end
		for _, utsushi in ima.utsushi do
			oku(utsushi, root, ima.migi)
		end
		shirushiWoOku(ima, child, root)
	end
end

local function step()
	local now = workspace:GetServerTimeNow()
	-- 出る間の終わった分身と、やめた型の分身と、読み込みから外れた体の分身を消す
	for model, jotai in jotaiOf do
		local def: Bunshin.Def?, made: number? = nil, nil
		if model:IsDescendantOf(workspace) then
			def, made = imaOf(model, now)
		end
		if not def or made ~= jotai.made then
			kesu(model)
		end
	end
	local folder = workspace:FindFirstChild(KOTAI_FOLDER)
	if not folder then
		for model in kageOf do
			kageKesu(model)
		end
		return
	end
	kageStep(now, folder)
	for _, child in folder:GetChildren() do
		if not child:IsA("Model") then
			continue
		end
		local def, made = imaOf(child, now)
		if not def or not made then
			continue
		end
		local jotai = jotaiOf[child]
		if not jotai then
			local utsushi = tsukuru(child, def)
			if utsushi then
				jotaiOf[child] = { made = made, utsushi = utsushi }
			end
			continue
		end
		local root = child:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			for _, utsushi in jotai.utsushi do
				oku(utsushi, root)
			end
		end
	end
end

function BunshinController.start()
	folderOf()
	RunService.Heartbeat:Connect(step)
end

return BunshinController
