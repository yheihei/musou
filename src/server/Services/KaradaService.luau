--!strict
-- 骨の体（Meshy 製のモデルを骨のまま動かす体。#139）を、ServerStorage.Karada の型紙（assets/karada）から組む。
-- 型紙の決まりは Karada.luau。PlayerService が出現させるときに bodyOf でキャラクターの体を引き、その写しで出す。
--
-- - 起動時に型紙ごとに、char1（骨を持つ仮の Part）を AssetService:CreateMeshPartAsync で作った MeshPart に替えて骨を移し、
--   取り込み縮尺へ ScaleTo で縮め、HumanoidRootPart（透明。char1 と Weld でつなぐ）・Humanoid（R15）・Animator・
--   HumanoidRigDescription（R15 の関節を骨に対応づけ、R15 の待機と移動のモーションを骨へ移す）を足す。
--   組んだ体は ServerStorage.KaradaKumi に置く（メッシュと骨は kensho/meshy-rig/tools/testplay_jin.luau の buildJin と同じ組み方。
--   テストプレイで刃を StarterCharacter にしていた試作の手順は、これに替えて道具から外した）
-- - 立つ高さ・名札・武器は、出現した後に Appearance が骨の体として整える（isBoneBody）
-- - 体のモデルの縮尺は取り込み縮尺のまま残す（モーションの移動の量がこの縮尺で縮む）。Humanoid の歩きの加速と減速も
--   この縮尺で弱まるので、自分のクライアントの KaradaIdoController が R15 の体にそろえる（KaradaIdo.luau）
-- - イベントシーンの役者の雛形（EventSceneService）も、組んだ体の写しで作る。EventSceneService.start は start より先に呼ばれ
--   （init.server.luau）、組むのを待たずに雛形を作るので、組み終えたことを assembled で知らせ、待たない readyBodyOf で引かせる
-- - 上忍と首領の個体の雛形（JoninKotaiService）も、readyBodyOf で引いた組んだ体の写しで作る（#143。出し入れを止めないよう待たない）。
--   倒れたときの寝かせ方と待機と移動のモーションは JoninKotaiService が受け持つ（keepHeightOnDeath と watchFall はプレイヤーだけ）。
--   試験の上忍と首領の個体は、見た目を大きくした写しで出す（scaleBody）
-- - 組めなかった型紙（メッシュを読めない・骨が足りないなど）は warn して、そのキャラクターは R15 の体で出す
-- - 型紙の無いキャラクターは R15 の体のまま
-- - 獣の体の型紙（Attribute の Kemono。#383 #384。狐火・管狐）は、R15 の関節を求めず、Animator と HumanoidRigDescription を足さずに
--   組む（HipHeight は Config.luau の Kemono 節）。骨の Transform はクライアントの KemonoController が Kemono.luau の表から書く。
--   窓口の KemonoUgoki で、出ている獣の体に動きを流して確かめる
-- - 飾りの型紙（Attribute の Moto がある型紙。Karada.luau。#193）は、借りる型紙の組んだ体の写しに、飾りの部品を骨で付けて組む
--   （assembleKazari）。型紙にテクスチャがあれば借りた体の絵を差し替え、部品にメッシュがあればその MeshPart を作る。
--   狐白の体（咲耶の体の絵を狐白の色にし、Meshy で別に作った狐面を頭の骨に付ける）を窓口 SetKaradaDaiyaku で試験の上忍に着せて試す用
-- - 倒れた骨の体は、HumanoidRootPart が地面まで下りる分だけ、HumanoidRootPart と char1 の Weld を HipHeight まで持ち上げ、
--   立っていた高さに残す（keepHeightOnDeath）。倒れた姿はクライアントの MotionController がダウンのモーションで作り、
--   寝姿の沈みはクライアントの KaradaDownController が生きたままのダウンと同じく直す
-- - 落ちた骨の体は、体の消える高さに近づいたら体力を 0 にして倒れたことにする（watchFall）。骨の体は首の関節が無いので、
--   R15 の体のように頭が消えて倒れることが無い
-- - 窓口の DumpKarada で、組んだ体の様子を JSON で読む（確認用）
-- - 窓口の SetKaradaDaiyaku で、キャラクターの体を別の型紙の組んだ体で代役にできる（bodyOf・readyBodyOf がその体を返す）。
--   型紙のメッシュをアップロードする前に、酉花・下忍・ハヤテを骨の体で出す経路を刃の体で試す用（#141・#142・#143）。
--   テストプレイの中だけで、サーバーを止めると消える。イベントシーンの役者の雛形は替えない

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Karada = require(ReplicatedStorage.Shared.Karada)
local KaradaDown = require(ReplicatedStorage.Shared.KaradaDown)
local Kemono = require(ReplicatedStorage.Shared.Kemono)
local DebugCommand = require(script.Parent.Parent.DebugCommand)

local KaradaService = {}

-- 組んだ体を置くフォルダ（ServerStorage の子）の名前
local READY_FOLDER = "KaradaKumi"
-- 組み終わるのを出現が待つ秒数の上限
local WAIT_TIMEOUT = 15

-- キャラクター ID ごとの、組んだ体と、組んでいる途中か・組めなかった理由
local bodies: { [string]: Model } = {}
local pending: { [string]: boolean } = {}
local failures: { [string]: string } = {}
-- 窓口 SetKaradaDaiyaku の代役（キャラクター ID → 体を借りる型紙の ID）
local daiyaku: { [string]: string } = {}
-- 出撃したステージの本番の体（キャラクター ID → 型紙の ID。Stages.luau の karada。#193）。setStageKarada で入れ替える
local stageKarada: { [string]: string } = {}
-- 組み終えていないことを warn した型紙の ID（warnNotReady。サーバーごとに 1 回だけ）
local warnedNotReady: { [string]: boolean } = {}

local assembledEvent = Instance.new("BindableEvent")
-- 骨の体を組み終えたときに、キャラクター ID で発火する
KaradaService.assembled = assembledEvent.Event

-- 型紙 template から出現に使う体を組む。組めなければ error
local function assemble(template: Model): Model
	local mesh = template:GetAttribute(Karada.MESH_ATTRIBUTE)
	local texture = template:GetAttribute(Karada.TEXTURE_ATTRIBUTE)
	local scale = template:GetAttribute(Karada.SCALE_ATTRIBUTE)
	if type(mesh) ~= "string" or mesh == "" then
		error(`Attribute の {Karada.MESH_ATTRIBUTE} が無い`, 0)
	end
	if type(scale) ~= "number" or scale <= 0 then
		error(`Attribute の {Karada.SCALE_ATTRIBUTE} が無い`, 0)
	end
	local model = template:Clone()
	local holder = model:FindFirstChild(Karada.PART)
	if not holder or not holder:IsA("BasePart") then
		error(`{Karada.PART} が無い`, 0)
	end

	-- 骨を持つ仮の部品を、メッシュの MeshPart に替える（縮める前の大きさのまま）
	local part = AssetService:CreateMeshPartAsync(Content.fromUri(mesh))
	part.Name = Karada.PART
	if type(texture) == "string" and texture ~= "" then
		part.TextureContent = Content.fromUri(texture)
	end
	part.Size = holder.Size
	part.CFrame = holder.CFrame
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.Massless = true
	for _, child in holder:GetChildren() do
		child.Parent = part
	end
	holder:Destroy()
	part.Parent = model
	model.PrimaryPart = part
	model:ScaleTo(scale)

	local bones: { [string]: Bone } = {}
	local names: { string } = {}
	for _, descendant in part:GetDescendants() do
		if descendant:IsA("Bone") then
			bones[descendant.Name] = descendant
			table.insert(names, descendant.Name)
		end
	end
	-- 獣の体（#383 #384）は人の関節を持たないので、R15 の関節を求めない
	local kemono = template:GetAttribute(Karada.KEMONO_ATTRIBUTE)
	local isKemono = type(kemono) == "string" and kemono ~= ""
	local joints, missing = Karada.jointsOf(names)
	if not isKemono and #missing > 0 then
		error(`R15 の関節に対応する骨が無い: {table.concat(missing, "・")}`, 0)
	end

	local rootSize = Config.Appearance.BoneRootSize
	local hipHeight = if isKemono then Config.Kemono.HipHeight else Config.Appearance.BoneHipHeight
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(rootSize[1], rootSize[2], rootSize[3])
	root.Transparency = 1
	local lift = Karada.rootLiftOf(part.Size.Y, hipHeight, root.Size.Y)
	root.CFrame = CFrame.new(part.Position + Vector3.new(0, lift, 0)) * part.CFrame.Rotation
	root.Parent = model
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = part
	weld.C0 = CFrame.new(0, -lift, 0)
	weld.Parent = root

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = hipHeight
	humanoid.MaxSlopeAngle = Config.Appearance.MaxSlopeAngle
	humanoid.RequiresNeck = false
	humanoid.Parent = model
	model.PrimaryPart = root
	-- 獣の体はアニメーションを流さず（骨の Transform は KemonoController が書く）、R15 のモーションを骨へ移す対応も持たない
	if isKemono then
		return model
	end
	Instance.new("Animator").Parent = humanoid
	local description = Instance.new("HumanoidRigDescription")
	for joint, boneName in joints do
		(description :: any)[joint] = bones[boneName]
	end
	-- 型紙の脚の開きを、モーションを骨へ移すときだけ内へ寄せる（#387。表に行のある型紙だけ）
	for joint, kakudo in Karada.ashiYoseOf(template.Name) or {} do
		(description :: any)[`{joint}TposeAdjustment`] = CFrame.Angles(0, 0, kakudo)
	end
	description.Parent = model
	return model
end

-- 飾りの型紙 template（Attribute の Moto がある型紙。Karada.luau。#193）から、借りる型紙 moto の組んだ体の写しに、
-- 子の部品を Attribute の Hone の骨へ RigidConstraint で付けた体を組む（武器の mountOnBone と同じく、骨と部品の
-- Attachment をつなぐので、モーションで動く骨に付いていく）。部品は質量・当たり・判定を持たせない（立つ高さと攻撃の判定を変えない）。
-- 借りる体が組み終わるまで待つ。借りる体が無いか、部品を付ける骨が無ければ error
local function assembleKazari(template: Model, moto: string): Model
	if moto == template.Name then
		error("自分の型紙の体は借りられない", 0)
	end
	local started = os.clock()
	while pending[moto] and os.clock() - started < WAIT_TIMEOUT do
		task.wait()
	end
	local base = bodies[moto]
	if not base then
		error(`借りる {moto} の骨の体が無い（{failures[moto] or "型紙が無い"}）`, 0)
	end
	local model = base:Clone()
	model.Name = template.Name
	-- 飾りの型紙にテクスチャがあれば、借りた体の絵だけを差し替える（同じメッシュの色違い。狐白は咲耶の体）
	local texture = template:GetAttribute(Karada.TEXTURE_ATTRIBUTE)
	local body = model:FindFirstChild(Karada.PART)
	if type(texture) == "string" and texture ~= "" and body and body:IsA("MeshPart") then
		body.TextureContent = Content.fromUri(texture)
	end
	local bones: { [string]: Bone } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Bone") then
			bones[descendant.Name] = descendant
		end
	end
	local kazari = Instance.new("Model")
	kazari.Name = Karada.KAZARI
	for _, source in template:GetChildren() do
		if not source:IsA("BasePart") then
			continue
		end
		local name = source:GetAttribute(Karada.HONE_ATTRIBUTE)
		local bone = if type(name) == "string" then bones[name] else nil
		if not bone then
			error(`{source.Name} を付ける骨 {tostring(name)} が無い`, 0)
		end
		-- 部品にメッシュがあれば、その MeshPart を部品の大きさで作る（Meshy で別に作った狐面）。無ければ部品をそのまま写す
		local mesh = source:GetAttribute(Karada.MESH_ATTRIBUTE)
		local part: BasePart
		if type(mesh) == "string" and mesh ~= "" then
			local meshPart = AssetService:CreateMeshPartAsync(Content.fromUri(mesh), {
				CollisionFidelity = Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Precise,
			})
			meshPart.Name = source.Name
			meshPart.Size = source.Size
			local partTexture = source:GetAttribute(Karada.TEXTURE_ATTRIBUTE)
			if type(partTexture) == "string" and partTexture ~= "" then
				meshPart.TextureContent = Content.fromUri(partTexture)
			end
			part = meshPart
		else
			part = source:Clone()
		end
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = bone.WorldCFrame * source.CFrame
		local attachment = Instance.new("Attachment")
		attachment.Name = Karada.HONE_ATTRIBUTE
		attachment.CFrame = source.CFrame:Inverse()
		attachment.Parent = part
		local rigid = Instance.new("RigidConstraint")
		rigid.Attachment0 = bone
		rigid.Attachment1 = attachment
		rigid.Parent = part
		part.Parent = kazari
	end
	kazari.Parent = model
	return model
end

-- キャラクター characterId の骨の体（組んだもの。出現には写しを使う）。組んでいる途中なら組み終わるまで待つ。
-- 自分の型紙が無い操作キャラクターは、同じ人物の最初の ID（honnin）の型紙で組む（#596。於兎は将の於兎の体）。
-- 型紙が無いか組めなかったら nil（R15 の体で出す）
function KaradaService.bodyOf(characterId: string): Model?
	local id = daiyaku[characterId] or characterId
	if not pending[id] and not bodies[id] then
		id = Characters.honninOf(id)
	end
	local started = os.clock()
	while pending[id] and os.clock() - started < WAIT_TIMEOUT do
		task.wait()
	end
	return bodies[id]
end

-- キャラクター characterId の、組み終えた骨の体（bodyOf と違って待たない）。型紙が無い・組めなかった・組んでいる途中なら nil。
-- jibunDake なら窓口 SetKaradaDaiyaku の代役をたどらず、自分の型紙の体だけを返す（イベントシーンの役者）
function KaradaService.readyBodyOf(characterId: string, jibunDake: boolean?): Model?
	if jibunDake then
		return bodies[characterId]
	end
	local kari = daiyaku[characterId]
	if kari then
		return bodies[kari]
	end
	-- ステージの本番の体（#193）。組めていなければ自分の型紙の体（無ければ nil で、呼ぶ側が今までの体にする）
	local honban = stageKarada[characterId]
	return (if honban then bodies[honban] else nil) or bodies[characterId]
end

-- 型紙 id の体を組めていない（型紙が無い・組めなかった）ので代わりの体で出したことを、型紙ごとにサーバーで 1 回だけ warn する
-- （部隊の兵の体。#383 #384）。組んでいる途中なら言わない（組み終えた後に出す体から型紙の体になる）。what は何の体か
function KaradaService.warnNotReady(id: string, what: string)
	if warnedNotReady[id] or pending[id] or bodies[id] then
		return
	end
	warnedNotReady[id] = true
	local reason = failures[id] or `ServerStorage.{Karada.FOLDER} に型紙が無い`
	warn(`KaradaService: {what}の型紙 {id} の体を組めていないので、代わりの体で出す: {reason}`)
end

-- 出撃したステージの本番の体の表（キャラクター ID → 型紙の ID）を入れ替える（nil か空で外す。#193）。次に体を出すときから効く。
-- イベントシーンの役者（jibunDake）は替えない
function KaradaService.setStageKarada(map: { [string]: string }?)
	stageKarada = if map then table.clone(map) else {}
end

-- 今の本番の体の表で、キャラクター characterId に着せる型紙の ID（確認用）。無ければ nil
function KaradaService.stageKaradaOf(characterId: string): string?
	return stageKarada[characterId]
end

-- 組んだ体の写し model の見た目を scale 倍にする（試験の上忍と首領の個体。#143）。モデルの縮尺に掛けるので、モーションの移動の量と、
-- 先に付けた武器と握りの位置も同じだけ大きくなる。HumanoidRootPart の大きさと HipHeight は戻し、char1 の足もとが地面に着くよう
-- Weld を決め直す（立つ高さ・Hanno の standHeight・型の判定の上下の差を今の体と同じに保つ）。歩く速さは WalkSpeed と、
-- 縮尺によらない歩きの寄せ（BoneIdoKasoku）で決まるので変わらない。ScaleTo が Weld と HipHeight に掛けるかによらず書き直す
function KaradaService.scaleBody(model: Model, scale: number)
	Appearance.scaleBoneBody(model, scale)
end

-- 骨の体 character が倒れたら、char1 を立っていたときの高さに残す（#139 の PM判断 2026-10-29 17:45 の
-- 「既存のダウン素材を通す段階で限定対処」）。Humanoid は倒れると HipHeight で体を持ち上げなくなり、HumanoidRootPart が
-- 地面まで下りて、char1 も HipHeight だけ地面へ沈む（2026-10-30 の Studio で char1 の下の面が地面の下 2.00、腰の骨が地面の高さ）。
-- Weld を HipHeight だけ持ち上げると、ダウンのモーションの仰向けの姿が地面の上に来る（同じ日の Studio で骨の一番低い所が
-- 地面の下 0.32）。HumanoidRootPart は倒れる前と同じく地面に置かれたまま。
-- 持ち上げは、倒れたときから HumanoidRootPart が下りた分だけ足す（KaradaDown.shiboMochiageOf。#139 の PM判断 2026-10-31
-- 13:45）。倒れた瞬間に HipHeight を一度に足すと、HumanoidRootPart が地面まで落ちる約 0.36 秒の間、体が地面から約 2 浮いて
-- 見えた（2026-11-01 の Studio）。HipHeight に届くか体が消えたら見張りをやめる。
-- 倒れた瞬間に HumanoidRootPart の持ち主がサーバーへ移り、クライアントには HumanoidRootPart の落下がこの値より遅れて届くので、
-- 画面の持ち上げは各クライアントの KaradaDownController が自分の見ている下り幅で掛け直す（ここの値は掛け直さない画面の分）
local function keepHeightOnDeath(character: Model)
	if not Appearance.isBoneBody(character) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local weld = root and root:FindFirstChildOfClass("Weld")
	if
		not humanoid
		or not root
		or not root:IsA("BasePart")
		or not weld
		or not weld.Part1
		or weld.Part1.Name ~= Karada.PART
	then
		return
	end
	humanoid.Died:Once(function()
		local base = weld.C0
		local hipHeight = humanoid.HipHeight
		local taoretaY = root.Position.Y
		local connection: RBXScriptConnection
		connection = RunService.Heartbeat:Connect(function()
			if weld.Parent == nil or root.Parent ~= character then
				connection:Disconnect()
				return
			end
			local mochiage = KaradaDown.shiboMochiageOf(taoretaY, root.Position.Y, hipHeight)
			weld.C0 = base + Vector3.new(0, mochiage, 0)
			if mochiage >= hipHeight then
				connection:Disconnect()
			end
		end)
		character.Destroying:Once(function()
			connection:Disconnect()
		end)
	end)
end

-- 骨の体 character が落ちて、HumanoidRootPart が体の消える高さ（workspace.FallenPartsDestroyHeight）の
-- Config.luau の Appearance 節の BoneFallMargin だけ上まで来たら、体力を 0 にして R15 の体と同じく倒れたことにする
-- （Humanoid.Died。再出撃・ソロの初回死亡敗北・秘計の後始末がそれを受ける）。R15 の体は消える高さで頭が消えると首の関節が
-- 外れて倒れるが、骨の体は首の関節が無く RequiresNeck を切っているので倒れない（2026-10-30 の Studio で、刃は
-- HumanoidRootPart が消えた後も体力 312・Freefall のまま Died が来ず、1人の出撃でソロの初回死亡敗北にならずに約 5 秒後に
-- 出し直された。同じ落ち方の酉花は倒れて敗北）。気づく前に HumanoidRootPart が消えていても体力を 0 にする
local function watchFall(character: Model)
	if not Appearance.isBoneBody(character) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local margin = Config.Appearance.BoneFallMargin
	local connection = RunService.Heartbeat:Connect(function()
		if humanoid.Health <= 0 or not character:IsDescendantOf(workspace) then
			return
		end
		if root.Parent ~= character or root.Position.Y < workspace.FallenPartsDestroyHeight + margin then
			humanoid.Health = 0
		end
	end)
	humanoid.Died:Once(function()
		connection:Disconnect()
	end)
	character.Destroying:Once(function()
		connection:Disconnect()
	end)
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpKarada",
		"",
		"骨の体の型紙（ServerStorage.Karada）ごとに、組めたか（ready）・組めなかった理由（error）・骨の数・Model.Scale・"
			.. "char1 の大きさ・HipHeight・獣の体の印（kemono）を JSON で返す（確認用）。窓口の代役（daiyaku）と、出撃したステージの本番の体"
			.. "（stage と、その型紙を組めたか stageReady。#193）はキャラクター ID の項目に足す",
		function()
			local result = {}
			local folder = ServerStorage:FindFirstChild(Karada.FOLDER)
			for _, template in if folder then folder:GetChildren() else {} do
				local id = template.Name
				local body = bodies[id]
				local entry: { [string]: any } =
					{ ready = body ~= nil, pending = pending[id] == true, error = failures[id] }
				if body then
					local part = body:FindFirstChild(Karada.PART) :: BasePart?
					local count = 0
					for _, descendant in body:GetDescendants() do
						if descendant:IsA("Bone") then
							count += 1
						end
					end
					local humanoid = body:FindFirstChildOfClass("Humanoid")
					entry.bones = count
					entry.scale = body:GetScale()
					entry.size = if part then { part.Size.X, part.Size.Y, part.Size.Z } else nil
					entry.hipHeight = if humanoid then humanoid.HipHeight else nil
					local kazari = body:FindFirstChild(Karada.KAZARI)
					entry.kazari = if kazari then #kazari:GetChildren() else nil
				end
				entry.moto = template:GetAttribute(Karada.MOTO_ATTRIBUTE)
				entry.kemono = template:GetAttribute(Karada.KEMONO_ATTRIBUTE)
				result[id] = entry
			end
			for id, source in daiyaku do
				local entry = result[id] or {}
				entry.daiyaku = source
				result[id] = entry
			end
			-- 出撃したステージの本番の体（#193）。stage は着せる型紙の ID、stageReady はその型紙を組めたか（組めていなければ今までの体）
			for id, source in stageKarada do
				local entry = result[id] or {}
				entry.stage = source
				entry.stageReady = bodies[source] ~= nil
				result[id] = entry
			end
			return HttpService:JSONEncode(result)
		end
	)
	DebugCommand.register(
		"SetKaradaDaiyaku",
		"<キャラクター ID> <型紙の ID | off>",
		"キャラクター（下忍は Genin<クラン>）を、組めた型紙の骨の体で代役にする（次に体を出すときから。型紙のメッシュを"
			.. "アップロードする前に骨の体の経路を試す用。サーバーを止めると消える。イベントシーンの役者は替えない）。off で戻す",
		function(characterId, source)
			if type(characterId) ~= "string" or characterId == "" or type(source) ~= "string" or source == "" then
				error("<キャラクター ID> <型紙の ID | off> を渡す", 0)
			end
			if source == "off" then
				daiyaku[characterId] = nil
				local character = Characters.get(characterId)
				local own = if bodies[characterId]
					then "次に出す体から自分の型紙の骨の体"
					elseif character and character.shiken then "次に出す体から軍の下忍の型紙の骨の体"
					else "組めた型紙が無いので、次に出す体から R15 の体"
				return `{characterId} の代役をやめた（{own}）`
			end
			if source == characterId then
				error(`{characterId} を自分の代役にはできない`, 0)
			end
			if not bodies[source] then
				error(
					`{source} の骨の体が無い（組めた型紙は DumpKarada で ready が true のもの）`,
					0
				)
			end
			daiyaku[characterId] = source
			return `{characterId} を {source} の骨の体で代役にした（次に出す体から）`
		end
	)
end

-- 窓口の KemonoUgoki。出ている獣の体（workspace の Enemies と JoninKotai の子）に、動き mei を今から流す（off でやめる）。
-- 判定・ダメージには関わらない見た目の確認用。流した体の数を返す
local function kemonoUgoki(mei: string): string
	if mei ~= "off" and not Kemono.HYO.KitsuneBi.clips[mei] then
		local names: { string } = {}
		for name in Kemono.HYO.KitsuneBi.clips do
			table.insert(names, name)
		end
		table.sort(names)
		error(`動きは {table.concat(names, "・")} か off`, 0)
	end
	local kazu: { [string]: number } = {}
	for _, name in { "Enemies", "JoninKotai" } do
		local folder = workspace:FindFirstChild(name)
		for _, model in if folder then folder:GetChildren() else {} do
			local id = Kemono.idOf(model)
			if not id then
				continue
			end
			if mei == "off" then
				Kemono.kesu(model)
			else
				Kemono.kaku(model, mei, workspace:GetServerTimeNow())
			end
			kazu[id] = (kazu[id] or 0) + 1
		end
	end
	return HttpService:JSONEncode(kazu)
end

function KaradaService.start()
	registerDebugCommands()
	DebugCommand.register(
		"KemonoUgoki",
		"<動き | off>",
		"出ている獣の体（狐火・管狐。#383 #384）すべてに、動き（Taiki・Hashiru・Kamitsuki・Totsugeki・Shippo・Hirumu・Taoreru）を"
			.. "今から 1 回流す（見た目の確認用。判定は変えない）。off でやめる。型紙の ID ごとの体の数を JSON で返す",
		function(mei)
			if type(mei) ~= "string" or mei == "" then
				error("<動き | off> を渡す", 0)
			end
			return kemonoUgoki(mei)
		end
	)
	local function onPlayer(player: Player)
		local function onCharacter(character: Model)
			keepHeightOnDeath(character)
			watchFall(character)
		end
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			onCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	local folder = ServerStorage:FindFirstChild(Karada.FOLDER)
	if not folder then
		return
	end
	local ready = ServerStorage:FindFirstChild(READY_FOLDER) or Instance.new("Folder")
	ready.Name = READY_FOLDER
	ready.Parent = ServerStorage
	-- 飾りの型紙が借りる体の組み終わりを待てるよう、先に全部を組んでいる途中にしてから組む
	local templates: { Model } = {}
	for _, template in folder:GetChildren() do
		if template:IsA("Model") then
			table.insert(templates, template)
			pending[template.Name] = true
		end
	end
	for _, template in templates do
		local id = template.Name
		task.spawn(function()
			local moto = template:GetAttribute(Karada.MOTO_ATTRIBUTE)
			local ok, result
			if type(moto) == "string" and moto ~= "" then
				ok, result = pcall(assembleKazari, template, moto)
			else
				ok, result = pcall(assemble, template)
			end
			if ok then
				result.Parent = ready
				bodies[id] = result
			else
				failures[id] = tostring(result)
				warn(`KaradaService: {id} の骨の体を組めなかったので、R15 の体で出す: {result}`)
			end
			pending[id] = nil
			if ok then
				assembledEvent:Fire(id)
			end
		end)
	end
end

return KaradaService
