--!strict
-- キャラクターの仮の見た目。標準の R15 体型をキャラクターの色で塗り、頭上に名札を出し、右手に武器を持たせる
-- （刃は持たせない。#47）。
-- 待機と移動のモーションは Motions.luau の Ninja パックにする。
-- 操作キャラクターにも、NPC の上忍・首領・役者にも同じ関数を使う。M2 で本番の見た目に差し替える。
-- 敵軍の上忍と首領の個体は、胴と腕をキャラクターの色の代わりに軍の色（Colors.Body）で塗る（createModel の color。#142）。
-- 名札の縁取りはキャラクターの色のまま。
-- 名札の文はキャラクターの表示名。戦場に出る上忍と首領の個体は、戦場の名前（上忍のデータの displayName）に
-- 替え（setNameTagText。#119）、名札の下に体力バーを足す（attachHealthBar）。
-- 色は Colors.luau から、武器のモデルは ReplicatedStorage.Weapons（Buki.luau）から引く。
-- 骨の体（Meshy 製の本番キャラクター。HumanoidRigDescription で関節を骨に対応づけ、R15 の部品を持たない体。#139）には、
-- 頭の部品の代わりに頭の骨（Bone の Head）へ名札を付け、右手の部品の代わりに右手の骨（Bone の RightHand）へ武器を付け、
-- ApplyDescription が書き換える HipHeight を当てる前の値へ戻す（isBoneBody）。R15 の体の扱いは変えない。
-- 下忍の体のひな形にも、同じ付け方で下忍の武器を持たせる（attachGeninBuki。#142）。
-- Roblox の API を使うので、Lune のテストからは読まない。

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buki = require("./Buki")
local Characters = require("./Characters")
local Colors = require("./Colors")
local Config = require("./Config")
local Karada = require("./Karada")
local MojiFuda = require("./MojiFuda")
local Motions = require("./Motions")
local TairyokuBar = require("./TairyokuBar")

local Appearance = {}

-- 顔と手足の色。体と腕はキャラクターの色で塗る
local SKIN_COLOR = Color3.fromRGB(234, 190, 150)
local LEG_SHADE = 0.45
-- 色の定義が無いキャラクターの色
local FALLBACK_COLOR = Color3.fromRGB(128, 128, 128)

local NAME_TAG = "NameTag"
-- 名札の下に足す体力バーの名前と、名札の文字の高さ・バーの大きさ（ピクセル）
local HEALTH_BAR = "HealthBar"
local HEALTH_FILL = "Fill"
local NAME_HEIGHT = 28
local BAR_WIDTH = 100
local BAR_HEIGHT = 8
local BAR_GAP = 2
local BAR_BACKGROUND = Color3.fromRGB(30, 30, 30)
-- キャラクターに付けた武器のモデルの名前
local BUKI_NAME = "Buki"
-- 武器を握る向き。右手の握りの Attachment（RightGripAttachment）は前が指先、上が手の前なので、
-- X 軸まわりに 90 度回して、武器の刃先（Grip の前）を拳の前へ、峰（Grip の上）を腕の上へ向ける
local BUKI_MOUNT = CFrame.Angles(math.rad(90), 0, 0)
-- 骨の体で武器を握る位置の骨の名前と、右手の骨から見たその位置と向き。
-- 2026-10-29 の Studio のテストプレイで、刃の右手の骨の子にこの骨を作って手裏剣を付け、走りの間も骨に追従した値。
-- 切っ先が肘へ向く握りなので、刃のある武器は Buki.boneMountOf の握りにする（boneMountOf）
local BONE_GRIP_NAME = "BukiGrip"
-- カルマの鎖の幅・色・たるみ（Beam の CurveSize。#108）
local KUSARI_HABA = 0.14
local KUSARI_IRO = Color3.fromRGB(70, 68, 72)
local KUSARI_TARUMI = 1.5
local BONE_BUKI_MOUNT = CFrame.new(0, 0.12, 0) * CFrame.Angles(math.rad(-90), 0, 0)

-- 骨の体か。HumanoidRigDescription があり、R15 の部品（LowerTorso）を持たない体。
-- R15 の体は、HumanoidRigDescription があっても骨の体にしない
function Appearance.isBoneBody(model: Model): boolean
	return model:FindFirstChild("LowerTorso") == nil
		and model:FindFirstChildWhichIsA("HumanoidRigDescription", true) ~= nil
end

-- 行動のモーションを選ぶときの体の種類（Motions.Body。#16）。骨の体は Bone、ほかは R15
function Appearance.motionBodyOf(model: Model): Motions.Body
	return if Appearance.isBoneBody(model) then "Bone" else "R15"
end

-- 骨の体の中の、名前が name の骨。無ければ nil
local function boneOf(model: Model, name: string): Bone?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Bone") and descendant.Name == name then
			return descendant
		end
	end
	return nil
end

-- 頭上の表示（名札・体力バー・動揺の札）を付ける頭。R15 の体は Head の部品、骨の体は Head の骨、獣の体（#383 #384）は
-- Config.luau の Kemono 節の AtamaHone の骨。無ければ nil
function Appearance.headOf(model: Model): Instance?
	local head = model:FindFirstChild("Head")
	if head then
		return head
	end
	if Appearance.isBoneBody(model) then
		return boneOf(model, "Head")
	end
	if model:GetAttribute(Karada.KEMONO_ATTRIBUTE) ~= nil then
		return boneOf(model, Config.Kemono.AtamaHone)
	end
	return nil
end

-- 頭上の表示の StudsOffset に足す高さ。頭の骨は頭の付け根にあるので、骨の体だけ Config.luau の Appearance 節の
-- BoneHeadLift だけ上げ、R15 の頭の部品（頭の中心）に付けたときと同じくらいの高さにする。R15 の体は 0
function Appearance.headLiftOf(head: Instance): Vector3
	return if head:IsA("Bone") then Vector3.new(0, Config.Appearance.BoneHeadLift, 0) else Vector3.zero
end

-- 頭（headOf が返すもの）の今の位置（ワールド）。名札の画面の上の位置を求める所（名札のずらし・仲間の体力バー）が使う。
-- 骨は描画するときの頭の位置（TransformedWorldCFrame）を使う。2026-10-30 の Studio の観測（待機、攻撃の1段目と3段目）では
-- Bone.WorldPosition との差は最大 0.008 でほぼ同じだった。ほかのモーションは測っていない（武器を骨に付けるときも
-- TransformedWorldCFrame で合わせ、走りの間も骨に追従した）。R15 の体は頭の部品の位置。部品でも骨でもなければ nil
function Appearance.headPositionOf(head: Instance): Vector3?
	if head:IsA("Bone") then
		return head.TransformedWorldCFrame.Position
	elseif head:IsA("BasePart") then
		return head.Position
	end
	return nil
end

-- 頭（headOf が返すもの）の今の向きと位置（ワールド）。頭に付けた BillboardGui の StudsOffsetWorldSpace は、名前と違い
-- この向きで回してから足される（2026-10-30 の Studio で、骨の体の刃の頭の骨と、90 度回した部品で確かめた）ので、
-- ワールドの向きで寄せたい量はこの向きに直して書く（仲間の体力バー）。骨は headPositionOf と同じく TransformedWorldCFrame
-- （向きは同じ日の攻撃の3段目に Bone.WorldCFrame と最大約 41 度違った）、R15 の体は頭の部品の CFrame。部品でも骨でもなければ nil
function Appearance.headCFrameOf(head: Instance): CFrame?
	if head:IsA("Bone") then
		return head.TransformedWorldCFrame
	elseif head:IsA("BasePart") then
		return head.CFrame
	end
	return nil
end

-- キャラクター ID から、服も装飾も無く、待機と移動が Ninja パックの HumanoidDescription を作る。
-- bodyColor を渡すと、キャラクターの色の代わりにその色で胴と腕を塗る（脚はその色を暗くする）
function Appearance.describe(characterId: string, bodyColor: Color3?): HumanoidDescription
	local color = bodyColor or Colors.Character[characterId] or FALLBACK_COLOR
	local legColor = color:Lerp(Color3.new(0, 0, 0), LEG_SHADE)
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = SKIN_COLOR
	description.TorsoColor = color
	description.LeftArmColor = color
	description.RightArmColor = color
	description.LeftLegColor = legColor
	description.RightLegColor = legColor
	local locomotion = Motions.Locomotion
	description.IdleAnimation = locomotion.Idle
	description.WalkAnimation = locomotion.Walk
	description.RunAnimation = locomotion.Run
	description.JumpAnimation = locomotion.Jump
	description.FallAnimation = locomotion.Fall
	description.ClimbAnimation = locomotion.Climb
	description.SwimAnimation = locomotion.Swim
	return description
end

-- 頭（headOf が返すもの）に付けた名札の StudsOffset（attachNameTag と同じ、頭の上 2.4 と骨の体の headLiftOf）。体を大きくする間は
-- これに倍率を掛ける（アウンの巨人の一撃。KyojinController。#69）
function Appearance.nameTagOffsetOf(head: Instance): Vector3
	return Vector3.new(0, 2.4, 0) + Appearance.headLiftOf(head)
end

-- 頭上に名札を付け、Roblox の既定の頭上表示（名前と体力）を消す。付け直すときは古い名札を外す
function Appearance.attachNameTag(model: Model, characterId: string)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local head = Appearance.headOf(model)
	if not head then
		return
	end
	local old = head:FindFirstChild(NAME_TAG)
	if old then
		old:Destroy()
	end

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.TextStrokeColor3 = Colors.Character[characterId] or FALLBACK_COLOR
	-- 名札の文は名前の符号で書き、見る画面が今の言語の名前にする（MojiFuda。#392）。Text には日本語の名前が入る
	MojiFuda.kaku(label, Characters.nameFugoOf(characterId))

	local tag = Instance.new("BillboardGui")
	tag.Name = NAME_TAG
	tag.Size = UDim2.fromOffset(160, 28)
	tag.StudsOffset = Vector3.new(0, 2.4, 0)
	tag.StudsOffset += Appearance.headLiftOf(head)
	tag.LightInfluence = 0
	tag.MaxDistance = 120
	tag.Adornee = head
	label.Parent = tag
	tag.Parent = head
end

-- 名札の文字の TextLabel。名札が無ければ nil
local function nameTagLabelOf(model: Model): TextLabel?
	local head = Appearance.headOf(model)
	local tag = head and head:FindFirstChild(NAME_TAG)
	return if tag then tag:FindFirstChildOfClass("TextLabel") else nil
end

-- 名札の文を text にする。戦場の上忍と首領の個体に、戦場の名前（「カルマ」「敵首領」）を出す。名札が無ければ何もしない。
-- text は名前の符号（上忍のデータの displayFugo・Characters.nameFugoOf。見る画面が今の言語の名前にする。#392）か、
-- そのまま出す名前（プレイヤーの表示名）。どちらも MojiFuda で書く（Text だけを書くと、画面が前の符号の名前へ書き戻す）
function Appearance.setNameTagText(model: Model, text: string)
	local label = nameTagLabelOf(model)
	if label then
		MojiFuda.kaku(label, text)
	end
end

-- 名札の文（確認用。サーバーでは日本語の名前）。名札が無ければ nil
function Appearance.nameTagTextOf(model: Model): string?
	local label = nameTagLabelOf(model)
	return if label then label.Text else nil
end

-- 名札の下に体力バーを足す。color はバーの色（軍の色など）。名札が無ければ何もしない。付け直すときは古いバーを外す。
-- maxDistance を渡すと、名札とバーを見せる距離（スタッド）をその値にする
function Appearance.attachHealthBar(model: Model, color: Color3, maxDistance: number?)
	local head = Appearance.headOf(model)
	local tag = head and head:FindFirstChild(NAME_TAG) :: BillboardGui?
	if not tag then
		return
	end
	local old = tag:FindFirstChild(HEALTH_BAR)
	if old then
		old:Destroy()
	end
	if maxDistance then
		tag.MaxDistance = maxDistance
	end
	-- 名札の文字を上に寄せ、その下にバーを置く
	tag.Size = UDim2.fromOffset(tag.Size.X.Offset, NAME_HEIGHT + BAR_GAP + BAR_HEIGHT)
	local label = tag:FindFirstChildOfClass("TextLabel")
	if label then
		label.Size = UDim2.new(1, 0, 0, NAME_HEIGHT)
	end
	local bar = Instance.new("Frame")
	bar.Name = HEALTH_BAR
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, NAME_HEIGHT + BAR_GAP)
	bar.Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT)
	bar.BackgroundColor3 = BAR_BACKGROUND
	bar.BorderSizePixel = 0
	local fill = Instance.new("Frame")
	fill.Name = HEALTH_FILL
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = bar
	bar.Parent = tag
end

-- 体力バーの残りを rate（0〜1）にする。バーが無ければ何もしない。中身の幅は、頭上のバーに共通の決まり（TairyokuBar.nakamiOf。
-- 体力が 0 より上なら最小の幅を残す。#214）で決める
function Appearance.setHealthBar(model: Model, rate: number)
	local head = Appearance.headOf(model)
	local tag = head and head:FindFirstChild(NAME_TAG)
	local bar = tag and tag:FindFirstChild(HEALTH_BAR)
	local fill = bar and bar:FindFirstChild(HEALTH_FILL) :: Frame?
	if fill then
		fill.Size = UDim2.fromScale(TairyokuBar.nakamiOf(rate), 1)
		-- 倒れた体の上に、空のバーを残さない（#635）
		local waku = bar :: Frame
		waku.Visible = rate > 0
	end
end

-- 武器を R15 の右手の部品の握りの Attachment に溶接する
local function weldToHand(buki: Model, handle: BasePart, grip: Attachment, hand: BasePart, handGrip: Attachment)
	-- 先に握る位置へ動かしてから溶接する
	local mount = handGrip.CFrame * BUKI_MOUNT
	buki:PivotTo(hand.CFrame * mount * grip.CFrame:Inverse() * handle.CFrame:ToObjectSpace(buki:GetPivot()))
	local weld = Instance.new("Weld")
	weld.Name = "BukiWeld"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = mount
	weld.C1 = grip.CFrame
	weld.Parent = handle
end

-- 武器 bukiId を骨の体の右手の骨で握る位置と向き
local function boneMountOf(bukiId: string): CFrame
	local mount = Buki.boneMountOf(bukiId)
	if not mount then
		return BONE_BUKI_MOUNT
	end
	local migi: Vector3, ue: Vector3, mae: Vector3 = mount.migi, mount.ue, mount.mae
	return CFrame.fromMatrix(Vector3.new(0, mount.ichi, 0), migi, ue, -mae)
end

-- 武器 bukiId を骨の体の左手の骨で握る位置と向き（#108）
local function boneMountHidariOf(bukiId: string): CFrame
	local mount = Buki.boneHidari[bukiId]
	if not mount then
		return BONE_BUKI_MOUNT
	end
	local migi: Vector3, ue: Vector3, mae: Vector3 = mount.migi, mount.ue, mount.mae
	return CFrame.fromMatrix(Vector3.new(0, mount.ichi, 0), migi, ue, -mae)
end

-- 武器を骨の体の右手の骨に付ける。右手の骨の子に握る位置の骨を作り（mount は右手の骨から見たその位置と向き）、
-- その骨と武器の Grip を RigidConstraint でつなぐ
local function mountOnBone(buki: Model, handle: BasePart, grip: Attachment, handBone: Bone, mount: CFrame)
	local gripBone = Instance.new("Bone")
	gripBone.Name = BONE_GRIP_NAME
	gripBone.CFrame = mount
	gripBone.Parent = handBone
	-- 先に握る位置（今のモーションの右手の骨）へ動かしてから付ける
	buki:PivotTo(
		handBone.TransformedWorldCFrame * mount * grip.CFrame:Inverse() * handle.CFrame:ToObjectSpace(buki:GetPivot())
	)
	local rigid = Instance.new("RigidConstraint")
	rigid.Name = "BukiRigid"
	rigid.Attachment0 = gripBone
	rigid.Attachment1 = grip
	rigid.Parent = handle
end

-- 骨の体の下忍の武器の握りの位置と向き（Config.luau の Appearance 節の GeninBukiIchi・GeninBukiMuki）
local function geninBoneMount(): CFrame
	local ichi = Config.Appearance.GeninBukiIchi
	local muki = Config.Appearance.GeninBukiMuki
	return CFrame.new(ichi[1], ichi[2], ichi[3])
		* CFrame.Angles(math.rad(muki[1]), math.rad(muki[2]), math.rad(muki[3]))
end

-- 武器のモデル bukiId を右手に溶接する（nil なら付けない）。付け直すときは古い武器を外す。
-- 骨の体は、右手の骨の子に握る位置の骨を作り、RigidConstraint で武器の Grip を付ける（Bone は Attachment の仲間）。
-- boneMount は、骨の体で右手の骨から見た握る位置と向き。hidari が true なら左手に付け、モデルの名前は Buki.HIDARI にする（#108）
local function mountBuki(model: Model, bukiId: string?, boneMount: CFrame, hidari: boolean?)
	local name = if hidari then Buki.HIDARI else BUKI_NAME
	local side = if hidari then "Left" else "Right"
	local old = model:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local hand = model:FindFirstChild(`{side}Hand`) :: BasePart?
	local handGrip = hand and hand:FindFirstChild(`{side}GripAttachment`) :: Attachment?
	local handBone = if not hand and Appearance.isBoneBody(model) then boneOf(model, `{side}Hand`) else nil
	if handBone then
		local oldGrip = handBone:FindFirstChild(BONE_GRIP_NAME)
		if oldGrip then
			oldGrip:Destroy()
		end
	end
	if not bukiId or not ((hand and handGrip) or handBone) then
		return
	end
	local folder = ReplicatedStorage:FindFirstChild(Buki.FOLDER)
	local template = folder and folder:FindFirstChild(bukiId)
	if not template or not template:IsA("Model") then
		warn(`Appearance: 武器のモデル {bukiId} が ReplicatedStorage.{Buki.FOLDER} に無い`)
		return
	end
	local buki = template:Clone()
	local handle = buki:FindFirstChild(Buki.HANDLE) :: BasePart?
	local grip = handle and handle:FindFirstChild(Buki.GRIP) :: Attachment?
	if not handle or not grip then
		warn(`Appearance: 武器のモデル {bukiId} に {Buki.HANDLE} と {Buki.GRIP} が無い`)
		buki:Destroy()
		return
	end
	buki.Name = name
	buki.PrimaryPart = handle
	buki:SetAttribute("BukiId", bukiId)
	if handBone then
		mountOnBone(buki, handle, grip, handBone, boneMount)
	else
		weldToHand(buki, handle, grip, hand :: BasePart, handGrip :: Attachment)
	end
	buki.Parent = model
end

-- 左手の武器の Attachment（Buki.KUSARI_MOTO）と右手の武器の Attachment（Buki.KUSARI_SAKI）を鎖でつなぐ。たるんで見せる見た目だけ
local function kusariWoTsunagu(model: Model)
	local hidari = model:FindFirstChild(Buki.HIDARI)
	local migi = model:FindFirstChild(BUKI_NAME)
	local moto = hidari and hidari:FindFirstChild(Buki.KUSARI_MOTO, true) :: Attachment?
	local saki = migi and migi:FindFirstChild(Buki.KUSARI_SAKI, true) :: Attachment?
	if not moto or not saki then
		return
	end
	local kusari = Instance.new("Beam")
	kusari.Name = Buki.KUSARI
	kusari.Attachment0 = moto
	kusari.Attachment1 = saki
	kusari.Width0 = KUSARI_HABA
	kusari.Width1 = KUSARI_HABA
	kusari.Color = ColorSequence.new(KUSARI_IRO)
	kusari.FaceCamera = true
	kusari.Segments = 16
	kusari.CurveSize0 = KUSARI_TARUMI
	kusari.CurveSize1 = -KUSARI_TARUMI
	kusari.LightInfluence = 0.5
	kusari.Parent = moto.Parent
end

-- キャラクターの右手に持つ武器のモデル（Characters.teBukiOf）を右手に溶接する。持たないキャラクター（武器の無いキャラクターと酉花）
-- には付けない
function Appearance.attachBuki(model: Model, characterId: string)
	local bukiId = Characters.teBukiOf(characterId)
	-- 下忍の武器を持つキャラクター（試験の上忍と首領。#143）は、下忍と同じ握りにする
	if bukiId == Buki.GENIN then
		Appearance.attachGeninBuki(model)
		return
	end
	-- 刃のクナイも、指で握って切っ先を親指の側へ向ける下忍と同じ握りにする（骨は同じ名前の 24 本）
	if bukiId == Buki.KUNAI then
		mountBuki(model, bukiId, geninBoneMount())
		return
	end
	local hidari = Characters.hidariBukiOf(characterId)
	if hidari then
		-- 左手の武器と右手の武器（カルマの鎌と分銅）を鎖でつなぐ（#108。鎖の両端の Attachment のある武器だけ）
		-- 右手の握りが決まっている武器（紫苑の鉤爪。#209）はその握り、無ければ分銅の握り
		mountBuki(
			model,
			bukiId,
			if bukiId and Buki.boneMountOf(bukiId) then boneMountOf(bukiId) else CFrame.new(0, 0.3, 0)
		)
		mountBuki(model, hidari, boneMountHidariOf(hidari), true)
		kusariWoTsunagu(model)
		return
	end
	mountBuki(model, bukiId, if bukiId then boneMountOf(bukiId) else BONE_BUKI_MOUNT)
end

-- 下忍の体に下忍の武器（Buki.GENIN）を持たせる（#142）。EnemyService が体のひな形に1回だけ付け、複製した体が持ち回る。
-- R15 の体はキャラクターと同じ握りの Attachment、骨の体は Config.luau の Appearance 節の GeninBukiIchi・GeninBukiMuki で握る
function Appearance.attachGeninBuki(model: Model)
	mountBuki(model, Buki.GENIN, geninBoneMount())
end

-- 体 model の左手に、物 bukiId（Buki.luau のモデル。握りは Buki.boneHidari）を持たせる（#699。イベントシーンの役者）。nil なら外す。
-- キャラクターが左手に持つ武器（Characters の hidariBuki）も同じ名前で付くので、持っている人物に使うと替わる
function Appearance.motaseruHidari(model: Model, bukiId: string?)
	mountBuki(model, bukiId, if bukiId then boneMountHidariOf(bukiId) else BONE_BUKI_MOUNT, true)
end

-- NPC（上忍・首領・役者）のモデルを作る。置き場所は呼び出し側が決める。
-- bodyColor を渡すと、胴と腕をキャラクターの色の代わりにその色で塗る（敵軍の上忍と首領の個体。名札と武器は同じ）
function Appearance.createModel(characterId: string, bodyColor: Color3?): Model
	local model = Players:CreateHumanoidModelFromDescription(
		Appearance.describe(characterId, bodyColor),
		Enum.HumanoidRigType.R15
	)
	model.Name = characterId
	model:SetAttribute("CharacterId", characterId)
	Appearance.attachNameTag(model, characterId)
	Appearance.attachBuki(model, characterId)
	return model
end

-- 出現した操作キャラクターに見た目を当て、武器を持たせる。アバターの服と装飾は外れる。
-- 骨の体には、待機と移動の Ninja パックを Animate に入れるために同じく ApplyDescription を当てるが、
-- ApplyDescription が HipHeight を書き換える（10/29 の Studio で 2 から -1 になり、体が浮けずに落下のままだった）ので、
-- 当てる前の値へ戻す。
-- ApplyDescription は待つことがあるので、呼び出し側は別スレッドで呼ぶ。
-- 当て終わる前にキャラクターが置き換わった（ロビーへ戻してすぐ出撃し直すなど）ら、古いキャラクターには当てずに終える。
-- 新しいキャラクターは出現したときに別に当てる（#102 の 10/23 の Studio で、続けて出撃し直す間に
-- 「DataModel was not available」の警告が出ていた）
function Appearance.applyToCharacter(model: Model, characterId: string)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if not model:IsDescendantOf(workspace) then
		model.AncestryChanged:Wait()
		if not model:IsDescendantOf(workspace) then
			return
		end
	end
	local boneBody = Appearance.isBoneBody(model)
	local hipHeight = humanoid.HipHeight
	local ok, err = pcall(function()
		humanoid:ApplyDescription(Appearance.describe(characterId))
	end)
	if boneBody then
		humanoid.HipHeight = hipHeight
	end
	if not model:IsDescendantOf(workspace) then
		return
	end
	if not ok then
		warn(`Appearance: {characterId} の見た目を当てられなかった: {err}`)
	end
	model:SetAttribute("CharacterId", characterId)
	Appearance.attachNameTag(model, characterId)
	Appearance.attachBuki(model, characterId)
end

-- 骨の体 model の見た目を今の scale 倍にする（KaradaService.scaleBody とアウンの巨人の一撃の KyojinController。#108）。
-- HumanoidRootPart の大きさと HipHeight は保って、足を地面に残す
function Appearance.scaleBoneBody(model: Model, scale: number)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local part = model:FindFirstChild(Karada.PART) :: BasePart
	local weld = root:FindFirstChildOfClass("Weld") :: Weld
	local hipHeight, rootSize = humanoid.HipHeight, root.Size
	model:ScaleTo(model:GetScale() * scale)
	humanoid.HipHeight = hipHeight
	root.Size = rootSize
	weld.C0 = CFrame.new(0, -Karada.rootLiftOf(part.Size.Y, hipHeight, rootSize.Y), 0)
end

return Appearance
