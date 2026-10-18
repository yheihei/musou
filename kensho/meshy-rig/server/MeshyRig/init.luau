--!strict
-- #16 の検証用プレースの道具。Meshy のリグ（骨）と R15 のあいだで、Adaptive Animation による往復の再生を確かめる。
-- テストプレイ（F5）か実行（F8）の間に、コマンドバー（サーバー表示）から呼ぶ。musou のプレースには入れない。
--
--   local MeshyRig = require(game.ServerStorage.MeshyRig)
--   print(MeshyRig.demo())               -- 合成した刃の骨と R15 を並べ、往路と復路を 6 秒ずつ交互に流す
--   print(MeshyRig.orai())               -- 往路。R15 のモーション（Ninja の待機と走り）を刃の骨で流し、手足の向きを R15 と比べる
--   print(MeshyRig.fukuro())             -- 復路。刃の攻撃（Meshy のクリップ id004）を R15 で流し、手足の向きを刃の骨と比べる
--   print(MeshyRig.fukuro(nil, "id219"))  -- 復路を Jin.luau のほかのクリップで（下忍の6項目は 219・179・182・007・189・003）
--   print(MeshyRig.map(workspace.Jin))   -- 取り込んだモデルの 22 関節を、骨の名前で HumanoidRigDescription に対応づける
--   print(MeshyRig.saves(workspace.Jin))  -- クリップ編集の保存先と中のクリップを、探す順に並べる
--   print(MeshyRig.orai(workspace.Jin))  -- 取り込んだモデルで往路
--   print(MeshyRig.fukuro(workspace.Jin))  -- 取り込んだモデルで復路（クリップ編集で読み込んだ id004 を保存先から探す）
--   print(MeshyRig.fukuro(workspace.Jin, nil, { scalePose = true }))  -- Pose の移動に刃の Scale を掛けた写しを R15 へ移す
--   print(MeshyRig.fukuro(workspace.Jin, nil, { speed = 0.25 }))  -- 見せる速さを落とす（測る値は変わらない）
--   print(MeshyRig.hikaku("Knockback"))  -- #88。下忍の項目を、原本と腰の移動を抜いた版の R15 で、ゲームの体の扱いと時間どおりに比べる
--   print(MeshyRig.hikaku("Knockback", workspace.Jin, nil, 0.25))  -- 取り込んだ刃のクリップで比べ、0.25 倍の速さで見せる
--   print(MeshyRig.hikaku("Knockback", workspace.Jin, nil, { speed = 0.25, scalePose = true }))  -- 縮尺を掛けた写しで比べる
--   print(MeshyRig.hikaku("Down", nil, { Down = "pose" }))  -- 抜き方を差し替えて比べる（xz・all・pose）
--   print(MeshyRig.clear())              -- 片づけ、動かした取り込みのモデルを元の場所へ戻す
--
-- 比べる体は出現地点の前の床の上に並べる。出力の最後の「カメラ」の1行をクライアント表示のコマンドバーに打つと、全身が画面に収まる。
--
-- 分かっていること（2026-10-16、musou のテストプレイで合成した骨で確かめた）
-- - 骨のモデルに HumanoidRigDescription があれば、公開済みの R15 のモーションが骨へ移る（AnimationController でも Humanoid でも同じ）
-- - 体の正面は、根元の部品（骨の親の部品）の -Z として扱われる。根元の部品だけを回すと脚が後ろへ曲がる
-- - 骨の名前のクリップは、HumanoidRigDescription の有無によらず骨にそのまま効く。R15 には効かない
-- - クリップに AnimationRigData（AnimationRigData:LoadFromModel で骨のモデルから作る）を付けると、R15 に移る
-- - 公開済みの R15 のモーションには、元の体の AnimationRigData（AnimationRigDataBlocky）が入っている
-- - KeyframeSequenceProvider:RegisterKeyframeSequence の一時 ID でも、AnimationRigData があれば移る（公開しなくてよい）
-- - トラックを止めても骨の姿勢は残る（次のトラックが流れると戻る）
-- 分かっていること（2026-10-18、本人が保存した meshy-rig.rbxl の写しを読んだ）
-- - クリップ編集は、保存先（RBX_ANIMSAVES の子）を取り込んだときのモデルの名前で作り、モデルの AnimSaves（ObjectValue）から指す。
--   刃は取り込み後に Jin へ改名したので、保存先は rig.rigged_character_fbx のまま
-- - クリップ編集のクリップの Pose の移動は、モデルの縮尺（刃は Model.Scale 0.0294 = 1/34）を掛ける前の値で入る。
--   AnimationRigData は縮尺を掛けた後の骨の長さなので、そのまま R15 へ移すと移動が 34 倍で効く（R15 が床の下へ沈んで
--   見えなかった最有力の候補。scalePose = true で、掛けた写しと原本を比べられる）
-- - 床（Floor）の中心が y=0 にあり、上の面は y=2（プロジェクトの Position は書き出されない）

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Jin = require(script:WaitForChild("Jin"))

local MeshyRig = {}

-- HumanoidRigDescription の関節と、Meshy のリグの骨の名前（Meshy の骨は 24 本で、22 関節すべてが埋まる）
MeshyRig.JOINTS = {
	Root = "Hips",
	Waist = "Spine02",
	Spine = "Spine01",
	Chest = "Spine",
	Neck = "neck",
	HeadBase = "Head",
	LeftClavicle = "LeftShoulder",
	LeftShoulder = "LeftArm",
	LeftElbow = "LeftForeArm",
	LeftWrist = "LeftHand",
	RightClavicle = "RightShoulder",
	RightShoulder = "RightArm",
	RightElbow = "RightForeArm",
	RightWrist = "RightHand",
	LeftHip = "LeftUpLeg",
	LeftKnee = "LeftLeg",
	LeftAnkle = "LeftFoot",
	LeftToeBase = "LeftToeBase",
	RightHip = "RightUpLeg",
	RightKnee = "RightLeg",
	RightAnkle = "RightFoot",
	RightToeBase = "RightToeBase",
} :: { [string]: string }

-- R15 の関節の位置は、部品の RigAttachment で読む
local R15_ATTACHMENTS: { [string]: { string } } = {
	Root = { "LowerTorso", "RootRigAttachment" },
	Neck = { "Head", "NeckRigAttachment" },
	LeftShoulder = { "LeftUpperArm", "LeftShoulderRigAttachment" },
	LeftElbow = { "LeftLowerArm", "LeftElbowRigAttachment" },
	LeftWrist = { "LeftHand", "LeftWristRigAttachment" },
	RightShoulder = { "RightUpperArm", "RightShoulderRigAttachment" },
	RightElbow = { "RightLowerArm", "RightElbowRigAttachment" },
	RightWrist = { "RightHand", "RightWristRigAttachment" },
	LeftHip = { "LeftUpperLeg", "LeftHipRigAttachment" },
	LeftKnee = { "LeftLowerLeg", "LeftKneeRigAttachment" },
	LeftAnkle = { "LeftFoot", "LeftAnkleRigAttachment" },
	RightHip = { "RightUpperLeg", "RightHipRigAttachment" },
	RightKnee = { "RightLowerLeg", "RightKneeRigAttachment" },
	RightAnkle = { "RightFoot", "RightAnkleRigAttachment" },
}

-- 比べる手足（関節から関節への向き）
local SEGMENTS: { { string } } = {
	{ "胴", "Root", "Neck" },
	{ "左上腕", "LeftShoulder", "LeftElbow" },
	{ "左前腕", "LeftElbow", "LeftWrist" },
	{ "右上腕", "RightShoulder", "RightElbow" },
	{ "右前腕", "RightElbow", "RightWrist" },
	{ "左太もも", "LeftHip", "LeftKnee" },
	{ "左すね", "LeftKnee", "LeftAnkle" },
	{ "右太もも", "RightHip", "RightKnee" },
	{ "右すね", "RightKnee", "RightAnkle" },
}

-- 往路で流す R15 のモーション（Ninja アニメーションパッケージ。src/shared/Motions.luau と同じ ID）
MeshyRig.R15_ANIMATIONS = {
	{ id = 10921155160, name = "Ninja の待機" },
	{ id = 10921157929, name = "Ninja の走り" },
}

local FOLDER_NAME = "MeshyRigCheck"
local SAMPLES = 5
local SETTLE = 0.5

-- 比べる場所。出現地点（原点）の前（-Z）の床の上に、左に骨のモデル、右に R15 を、こちら（+Z）を向けて置く。
-- 出現地点のカメラで、プレイヤーの体に隠れない幅（±7）にする。カメラの1行で寄せたときも、カメラが出現地点のプレイヤーより前に来る
local COMPARE_X = 7
local COMPARE_Z = -18
-- 下忍の項目の比較（hikaku）の場所。2体は同じ軌道で左（-X）へ飛ぶ。カメラを2体の前へ寄せても、
-- 出現地点のプレイヤーの体がカメラより前に入らない所まで離す
local HIKAKU_Z = -32
-- hikaku の2体の根元の部品の間（倒れた体の長さ 5.3 に間を足す）
local HIKAKU_GAP = 9
-- hikaku の間、骨のモデルを置いておく所（出現地点の後ろ。どちらのカメラにも入らない）
local PARK_OFFSET = Vector3.new(0, 0, 28)
-- 体の正面（-Z）をこちら（+Z）へ向ける回転
local TO_CAMERA = CFrame.Angles(0, math.pi, 0)
-- 合成した刃の骨の高さ（glb_to_luau.py の HEIGHT_STUDS）
local JIN_HEIGHT = 5
-- カメラの向き（見る所からカメラへ）。並べた2体は正面から 10 度見下ろす。hikaku は横から、体の正面の側へ 20 度回して見下ろす
local FRONT_VIEW = Vector3.new(0, math.sin(math.rad(10)), math.cos(math.rad(10)))
local SIDE_VIEW = Vector3.new(
	math.sin(math.rad(20)) * math.cos(math.rad(10)),
	math.sin(math.rad(10)),
	math.cos(math.rad(20)) * math.cos(math.rad(10))
)
-- 名札。体の上の面から TAG_GAP だけ離し、高さ TAG_HEIGHT（スタッド）で出す
local TAG_GAP = 1.2
local TAG_HEIGHT = 1.1
local LABEL_COLOR = Color3.fromRGB(35, 35, 40)
local ORIGINAL_COLOR = Color3.fromRGB(226, 140, 90)
local REMOVED_COLOR = Color3.fromRGB(100, 150, 225)
local ROOT_COLOR = Color3.fromRGB(255, 220, 80)
-- 往路の見本で流す走り
local RUN_ID = "rbxassetid://10921157929"

type Home = { pivot: CFrame, scale: number, anchored: { [BasePart]: boolean } }

local state = {
	sticks = nil :: RBXScriptConnection?,
	demoToken = 0,
	-- 動かした取り込みのモデルの、動かす前の置き場所（MeshyRig.clear で戻す）
	homes = {} :: { [Model]: Home },
}

local function folder(): Folder
	local found = workspace:FindFirstChild(FOLDER_NAME)
	if found and found:IsA("Folder") then
		return found
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = workspace
	return created
end

local function findBone(model: Instance, name: string): Bone?
	local found = model:FindFirstChild(name, true)
	if found and found:IsA("Bone") then
		return found
	end
	return nil
end

-- 骨の親をたどって、根元の部品を返す
local function rootPartOf(bone: Instance): BasePart?
	local current: Instance? = bone.Parent
	while current do
		if current:IsA("BasePart") then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function isR15(model: Model): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil
		and humanoid.RigType == Enum.HumanoidRigType.R15
		and model:FindFirstChild("LowerTorso") ~= nil
end

local function animatorOf(model: Model): Animator
	local controller: Instance? = model:FindFirstChildOfClass("Humanoid")
		or model:FindFirstChildOfClass("AnimationController")
	if not controller then
		local created = Instance.new("AnimationController")
		created.Parent = model
		controller = created
	end
	assert(controller, "AnimationController が無い")
	local animator = controller:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end
	return animator :: Animator
end

-- 関節の位置（ワールド）と、比べるときの基準の部品
local function jointPositions(model: Model): ({ [string]: Vector3 }, BasePart)
	local positions = {}
	if isR15(model) then
		for joint, where in R15_ATTACHMENTS do
			local part = model:FindFirstChild(where[1])
			local attachment = part and part:FindFirstChild(where[2])
			assert(attachment and attachment:IsA("Attachment"), `{model.Name} に {where[1]}.{where[2]} が無い`)
			positions[joint] = attachment.WorldPosition
		end
		local root = model:FindFirstChild("HumanoidRootPart")
		assert(root and root:IsA("BasePart"), `{model.Name} に HumanoidRootPart が無い`)
		return positions, root
	end
	local description = model:FindFirstChildOfClass("HumanoidRigDescription")
	assert(description, `{model.Name} に HumanoidRigDescription が無い（先に MeshyRig.map で対応づける）`)
	for joint in R15_ATTACHMENTS do
		local bone = (description :: any)[joint]
		assert(bone and bone:IsA("Bone"), `{model.Name} の関節 {joint} が対応づいていない`)
		positions[joint] = bone.TransformedWorldCFrame.Position
	end
	local hips = (description :: any).Root
	local root = rootPartOf(hips)
	assert(root, `{model.Name} の骨の根元の部品が無い`)
	return positions, root
end

-- 手足の向き（基準の部品から見た向き。置き場所と向きによらず比べられる）
local function directions(model: Model): { [string]: Vector3 }
	local positions, root = jointPositions(model)
	local result = {}
	for _, segment in SEGMENTS do
		local world = positions[segment[3]] - positions[segment[2]]
		result[segment[1]] = root.CFrame:VectorToObjectSpace(world).Unit
	end
	return result
end

local function angleBetween(a: Vector3, b: Vector3): number
	return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1)))
end

-- 合成した骨を棒で見せる（骨の位置を毎フレーム部品に写す）
local function startSticks()
	if state.sticks then
		return
	end
	state.sticks = RunService.Heartbeat:Connect(function()
		local root = workspace:FindFirstChild(FOLDER_NAME)
		if not root then
			return
		end
		for _, stick in root:GetDescendants() do
			if stick:IsA("BasePart") and stick:GetAttribute("StickFrom") then
				local model = stick:FindFirstAncestorOfClass("Model")
				local from = model and findBone(model, stick:GetAttribute("StickFrom") :: string)
				local to = model and findBone(model, stick:GetAttribute("StickTo") :: string)
				if from and to then
					local p0 = from.TransformedWorldCFrame.Position
					local p1 = to.TransformedWorldCFrame.Position
					local length = (p1 - p0).Magnitude
					if length > 0.01 then
						stick.Size = Vector3.new(stick.Size.X, stick.Size.Y, length)
						stick.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
					end
				end
			end
		end
	end)
end

-- ===== 置き場所・名札・カメラ =====

-- 比べる場所の原点。床の上の面の高さが Y。nil なら、出現地点の前の床を光線で探す（ほかのプレースで試すときに差し替えられる）
MeshyRig.ORIGIN = nil :: Vector3?

-- (x, z) の真下の床の上の面の高さ。比べる体、プレイヤーの体、ignore の中は見ない。何も無ければ 0
local function floorY(x: number, z: number, ignore: { Instance }?): number
	local list: { Instance } = { folder() }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	for _, instance in ignore or {} do
		table.insert(list, instance)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = list
	local hit = workspace:Raycast(Vector3.new(x, 500, z), Vector3.new(0, -1000, 0), params)
	return if hit then hit.Position.Y else 0
end

-- 比べる場所の原点（X・Z は出現地点、Y は z の所の床の上の面）
local function originAt(z: number, ignore: { Instance }?): Vector3
	local fixed = MeshyRig.ORIGIN
	if fixed then
		return fixed
	end
	return Vector3.new(0, floorY(0, z, ignore), 0)
end

-- 取り込んだモデルの、動かす前の置き場所・縮尺・固定を覚える（初めて動かすときだけ）
local function remember(model: Model): Home
	local home = state.homes[model]
	if home then
		return home
	end
	local anchored = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			anchored[part] = part.Anchored
		end
	end
	local created: Home = { pivot = model:GetPivot(), scale = model:GetScale(), anchored = anchored }
	state.homes[model] = created
	return created
end

-- モデルを縦軸で回して体の正面（根元の部品の -Z）を toward へ向け、外形の底を spot の高さに、外形の中心を spot の真上に置く。
-- 物理で倒れないよう、部品を固定する（MeshyRig.clear で元の固定に戻す）
local function standModel(model: Model, spot: Vector3, toward: Vector3)
	local home = remember(model)
	for part in home.anchored do
		part.Anchored = true
	end
	local hips = findBone(model, "Hips")
	local front = (hips and rootPartOf(hips)) or model.PrimaryPart
	if front then
		local look = front.CFrame.LookVector
		if Vector3.new(look.X, 0, look.Z).Magnitude > 1e-3 then
			local turn = math.atan2(-toward.X, -toward.Z) - math.atan2(-look.X, -look.Z)
			local pivot = model:GetPivot()
			model:PivotTo(CFrame.new(pivot.Position) * CFrame.Angles(0, turn, 0) * pivot.Rotation)
		end
	end
	local box, size = model:GetBoundingBox()
	local bottom = box.Position.Y - size.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(spot.X - box.Position.X, spot.Y - bottom, spot.Z - box.Position.Z))
end

-- モデルの高さが height の 0.8〜1.25 倍の外なら、height に合うよう縮尺を変える。変えた倍率を返す（変えなければ nil）
local function matchHeight(model: Model, height: number): number?
	local current = model:GetExtentsSize().Y
	if current <= 0 then
		return nil
	end
	local ratio = height / current
	if ratio > 0.8 and ratio < 1.25 then
		return nil
	end
	remember(model)
	model:ScaleTo(model:GetScale() * ratio)
	return ratio
end

local function stopAll(model: Model)
	for _, track in animatorOf(model):GetPlayingAnimationTracks() do
		track:Stop(0)
	end
end

-- 動かした取り込みのモデルを、縮尺・置き場所・固定を戻して止める。戻したモデルの名前を返す
local function restoreHomes(): { string }
	local names = {}
	for model, home in state.homes do
		if model.Parent then
			stopAll(model)
			-- トラックを止めても骨の姿勢は残るので、休息の姿勢に戻す
			for _, bone in model:GetDescendants() do
				if bone:IsA("Bone") then
					bone.Transform = CFrame.identity
				end
			end
			if math.abs(model:GetScale() - home.scale) > 1e-6 then
				model:ScaleTo(home.scale)
			end
			model:PivotTo(home.pivot)
			for part, anchored in home.anchored do
				if part.Parent then
					part.Anchored = anchored
				end
			end
			table.insert(names, model.Name)
		end
	end
	table.clear(state.homes)
	return names
end

local function minVector(a: Vector3, b: Vector3): Vector3
	return Vector3.new(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
end

local function maxVector(a: Vector3, b: Vector3): Vector3
	return Vector3.new(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
end

-- モデルの部品（skip を除く）を囲む、軸にそろえた箱で lo〜hi を広げる。near を渡すと、そこから reach より遠い部品は入れない
local function widen(
	lo: Vector3,
	hi: Vector3,
	model: Model,
	skip: BasePart?,
	near: Vector3?,
	reach: number?
): (Vector3, Vector3)
	for _, part in model:GetDescendants() do
		if
			part:IsA("BasePart")
			and part ~= skip
			and (near == nil or (part.CFrame.Position - near).Magnitude <= (reach or math.huge))
		then
			local cf = part.CFrame
			local half = part.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local extent = Vector3.new(
				math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z,
				math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z,
				math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
			)
			lo = minVector(lo, cf.Position - extent)
			hi = maxVector(hi, cf.Position + extent)
		end
	end
	return lo, hi
end

-- モデルの部品（skip を除く）の最も高い点
local function topOf(model: Model, skip: BasePart?): number
	local _, hi = widen(Vector3.one * math.huge, Vector3.one * -math.huge, model, skip)
	return hi.Y
end

type Label = { part: BasePart, text: TextLabel }

-- 名札。BillboardGui の大きさはスタッドで、体と同じに遠近で縮む。置く位置は呼ぶ側が、体の上の面より上に決める
local function makeLabel(name: string, size: Vector2, color: Color3): Label
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size.X, size.Y)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = color
	text.BackgroundTransparency = 0.15
	text.BorderSizePixel = 0
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Font = Enum.Font.SourceSansBold
	text.TextScaled = true
	text.Text = ""
	text.Parent = gui
	gui.Parent = part
	part.Parent = folder()
	return { part = part, text = text }
end

-- lo〜hi の箱を、dir（見る所からカメラへの向き）から画面に収めるカメラの1行。クライアント表示のコマンドバーで打つ。
-- 画角（FieldOfView、縦）と画面の縦横比は、打ったクライアントで読む
local function cameraLine(lo: Vector3, hi: Vector3, dir: Vector3): string
	local center = (lo + hi) / 2
	local back = dir.Unit
	local look = -back
	local right = look:Cross(Vector3.yAxis).Unit
	local up = right:Cross(look).Unit
	local hx, hy, hz = 0, 0, 0
	for _, x in { lo.X, hi.X } do
		for _, y in { lo.Y, hi.Y } do
			for _, z in { lo.Z, hi.Z } do
				local v = Vector3.new(x, y, z) - center
				hx = math.max(hx, math.abs(v:Dot(right)))
				hy = math.max(hy, math.abs(v:Dot(up)))
				hz = math.max(hz, v:Dot(back))
			end
		end
	end
	return string.format(
		"local c = workspace.CurrentCamera c.CameraType = Enum.CameraType.Scriptable local t = math.tan(math.rad(c.FieldOfView) / 2) local a = c.ViewportSize.X / c.ViewportSize.Y local p = Vector3.new(%.2f, %.2f, %.2f) c.CFrame = CFrame.lookAt(p + Vector3.new(%.3f, %.3f, %.3f) * (math.max(%.2f / (t * a), %.2f / t) + %.2f), p)",
		center.X,
		center.Y,
		center.Z,
		back.X,
		back.Y,
		back.Z,
		hx * 1.06 + 0.4,
		hy * 1.06 + 0.4,
		hz + 0.5
	)
end

-- 出力の終わりに、カメラの1行を足す（説明の行と、そのまま写して打つ行）
local function addCamera(lines: { string }, lo: Vector3, hi: Vector3, dir: Vector3)
	table.insert(
		lines,
		"- カメラ: 次の1行をクライアント表示のコマンドバーに打つと、全身が画面に収まる（戻すのは workspace.CurrentCamera.CameraType = Enum.CameraType.Custom）"
	)
	table.insert(lines, cameraLine(lo, hi, dir))
end

-- 見せる速さ（倍率）。省くと 1
local function speedOf(value: any): number
	if value == nil then
		return 1
	end
	assert(
		type(value) == "number" and value > 0 and value <= 4,
		`見せる速さは 0 より大きく 4 以下の倍率（例: 0.25）。{tostring(value)}`
	)
	return value
end

-- HumanoidRigDescription を作り（あれば使い）、22 関節を骨の名前で対応づける。報告の文字列を返す
function MeshyRig.map(model: Model): string
	assert(typeof(model) == "Instance" and model:IsA("Model"), "モデルを渡す（例: workspace.Jin）")
	local description = model:FindFirstChildOfClass("HumanoidRigDescription")
	if not description then
		description = Instance.new("HumanoidRigDescription")
		description.Parent = model
	end
	assert(description, "HumanoidRigDescription を作れない")
	-- 関節のプロパティ（Root・Waist など）は名前で書くので any で扱う
	local joints: any = description
	local missing = {}
	local count = 0
	for joint, boneName in MeshyRig.JOINTS do
		local bone = findBone(model, boneName)
		if bone then
			joints[joint] = bone
			count += 1
		else
			table.insert(missing, `{joint}（{boneName}）`)
		end
	end
	table.sort(missing)
	animatorOf(model)
	local lines = {
		`{model.Name} の関節を {count}/22 対応づけた（足りない骨: {if #missing > 0
			then table.concat(missing, "、")
			else "なし"}）`,
	}
	-- 体の正面（Head から headfront への向き）が、根元の部品の -Z からどれだけずれているか
	local head = findBone(model, "Head")
	local front = findBone(model, "headfront")
	local hips = findBone(model, "Hips")
	local root = hips and rootPartOf(hips)
	if head and front and root then
		local localDir = root.CFrame:VectorToObjectSpace(
			front.TransformedWorldCFrame.Position - head.TransformedWorldCFrame.Position
		)
		local flat = Vector3.new(localDir.X, 0, localDir.Z)
		if flat.Magnitude > 0.001 then
			local off = angleBetween(flat.Unit, Vector3.new(0, 0, -1))
			table.insert(
				lines,
				`体の正面は、根元の部品 {root.Name} の -Z から {string.format("%.0f", off)} 度（45 度を超えると往路の脚が崩れる）`
			)
		end
	end
	return table.concat(lines, "\n")
end

-- 合成した刃の骨（Jin.luau）を組む。cframe は根元の部品の置き場所で、根元の部品の -Z が正面
function MeshyRig.buildJin(cframe: CFrame?): Model
	local model = Instance.new("Model")
	model.Name = "JinBones"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Size = Vector3.new(1, 0.2, 1)
	root.Transparency = 0.5
	root.CFrame = cframe or CFrame.new(originAt(COMPARE_Z) + Vector3.new(-COMPARE_X, 0.1, COMPARE_Z)) * TO_CAMERA
	root.Parent = model
	model.PrimaryPart = root
	local bones: { [string]: Bone } = {}
	for _, row in Jin.bones do
		local bone = Instance.new("Bone")
		bone.Name = row[1]
		bone.CFrame = CFrame.new(row[3], row[4], row[5], row[6], row[7], row[8], row[9])
		bone.Parent = if row[2] == "" then root else bones[row[2]]
		bones[row[1]] = bone
		if row[2] ~= "" then
			local stick = Instance.new("Part")
			stick.Name = `Stick_{row[1]}`
			stick.Anchored = true
			stick.CanCollide = false
			stick.CanQuery = false
			stick.CanTouch = false
			stick.Size = Vector3.new(0.18, 0.18, 0.5)
			stick.Material = Enum.Material.SmoothPlastic
			stick.Color = if row[1] == "headfront" then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(40, 60, 130)
			stick:SetAttribute("StickFrom", row[2])
			stick:SetAttribute("StickTo", row[1])
			stick.Parent = model
		end
	end
	model.Parent = folder()
	MeshyRig.map(model)
	startSticks()
	return model
end

-- R15 の見本（既定の体）を組む。feet は足もとの床の位置と体の向き（省くと、比べる場所の右にこちらを向けて置く）。
-- HumanoidRootPart は固定する。color を渡すと体を塗る（hikaku で原本と除去版を見分ける）
function MeshyRig.buildR15(feet: CFrame?, color: Color3?): Model
	local description = Instance.new("HumanoidDescription")
	if color then
		description.HeadColor = color
		description.TorsoColor = color
		description.LeftArmColor = color
		description.RightArmColor = color
		description.LeftLegColor = color
		description.RightLegColor = color
	end
	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	model.Name = "R15"
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	model.PrimaryPart = root
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local place = feet or CFrame.new(originAt(COMPARE_Z) + Vector3.new(COMPARE_X, 0, COMPARE_Z)) * TO_CAMERA
	model:PivotTo(place + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
	model.Parent = folder()
	animatorOf(model)
	return model
end

type View = { subject: Model, r15: Model, origin: Vector3, tagTop: number, lines: { string } }

-- 比べる2体（左に骨のモデル、右に R15）を、出現地点の前の床の上に、こちら（+Z）を向けて並べ、頭の上に名札を出す。
-- 前の比較は片づける（見本の再生も止まる）。target は取り込んだモデル（省くと合成した刃の骨を組む）
local function arrange(target: Model?, subjectRole: string, r15Role: string): View
	MeshyRig.clear()
	state.demoToken += 1
	local origin = originAt(COMPARE_Z, if target then { target :: Instance } else nil)
	local left = origin + Vector3.new(-COMPARE_X, 0, COMPARE_Z)
	local right = origin + Vector3.new(COMPARE_X, 0, COMPARE_Z)
	local r15 = MeshyRig.buildR15(CFrame.new(right) * TO_CAMERA)
	local r15Height = r15:GetExtentsSize().Y
	local lines = {}
	local subject: Model
	local subjectHeight = JIN_HEIGHT
	if target then
		subject = target
		local ratio = matchHeight(target, r15Height)
		standModel(target, left, Vector3.zAxis)
		subjectHeight = target:GetExtentsSize().Y
		if ratio then
			table.insert(
				lines,
				string.format(
					"- 高さ: %s を R15 の高さに合わせて %.3f 倍にした（MeshyRig.clear() で戻す）",
					target.Name,
					ratio
				)
			)
		end
	else
		subject = MeshyRig.buildJin(CFrame.new(left + Vector3.new(0, 0.1, 0)) * TO_CAMERA)
	end
	if not subject:FindFirstChildOfClass("HumanoidRigDescription") then
		MeshyRig.map(subject)
	end
	-- 名札は、高い方の頭の上から TAG_GAP 離す（攻撃で振りかぶった手より上）
	local tagY = origin.Y + math.max(subjectHeight, r15Height) + TAG_GAP + 0.8
	local subjectTag = makeLabel(`Tag_{subject.Name}`, Vector2.new(8, 1.6), LABEL_COLOR)
	subjectTag.text.Text = `{subject.Name}\n{subjectRole}`
	subjectTag.part.CFrame = CFrame.new(left.X, tagY, left.Z)
	local r15Tag = makeLabel("Tag_R15", Vector2.new(8, 1.6), LABEL_COLOR)
	r15Tag.text.Text = `R15\n{r15Role}`
	r15Tag.part.CFrame = CFrame.new(right.X, tagY, right.Z)
	table.insert(
		lines,
		1,
		string.format(
			"- 並び: 出現地点の前 %d スタッドの床の上に、左に %s（高さ %.2f）、右に R15（高さ %.2f）。どちらもこちらを向く",
			-COMPARE_Z,
			subject.Name,
			subjectHeight,
			r15Height
		)
	)
	local view: View = { subject = subject, r15 = r15, origin = origin, tagTop = tagY + 0.8, lines = lines }
	return view
end

-- 並べた2体を収めるカメラの1行を、出力に足す
local function addArrangeCamera(lines: { string }, view: View, top: number?)
	local origin = view.origin
	local lo = Vector3.new(origin.X - COMPARE_X - 4, origin.Y - 0.3, origin.Z + COMPARE_Z - 2)
	local hi = Vector3.new(origin.X + COMPARE_X + 4, (top or view.tagTop) + 0.3, origin.Z + COMPARE_Z + 2)
	addCamera(lines, lo, hi, FRONT_VIEW)
end

local function play(model: Model, animationId: string): AnimationTrack
	stopAll(model)
	local animation = Instance.new("Animation")
	animation.AnimationId = animationId
	local track = animatorOf(model):LoadAnimation(animation)
	track.Looped = true
	track:Play(0)
	return track
end

local function waitLength(track: AnimationTrack)
	local waited = 0
	while track.Length == 0 and waited < 3 do
		waited += task.wait(0.1)
	end
end

type Stat = { sum: number, max: number }

-- reference と subject に同じ時刻の姿勢を取らせ、subject の手足の向きの reference との差を測る。
-- 測るときはトラックを止めて姿を取らせるので、値は見せる速さ speed によらない。測った後は speed で流す
-- waist に R15 を渡すと、その腰（LowerTorso）の HumanoidRootPart からの離れと、床（floorHeight）からの高さも測り、2つ目の値で返す
local function measure(
	reference: Model,
	referenceTrack: AnimationTrack,
	subject: Model,
	subjectTrack: AnimationTrack,
	speed: number,
	waist: Model?,
	floorHeight: number?
): (string, string)
	waitLength(referenceTrack)
	waitLength(subjectTrack)
	local length = referenceTrack.Length
	local stats: { [string]: Stat } = {}
	local first: { [string]: Vector3 }? = nil
	local moved = 0
	local waistMax, waistDownMin, waistDownMax, lowMin, lowMax = 0, math.huge, -math.huge, math.huge, -math.huge
	for index = 1, SAMPLES do
		local position = length * (index - 0.5) / SAMPLES
		for _, track in { referenceTrack, subjectTrack } do
			track.TimePosition = position
			track:AdjustSpeed(0)
		end
		task.wait(SETTLE)
		local ref = directions(reference)
		local sub = directions(subject)
		if not first then
			first = ref
		end
		if waist then
			local root = waist:FindFirstChild("HumanoidRootPart") :: BasePart
			local lower = waist:FindFirstChild("LowerTorso") :: BasePart
			local d = lower.CFrame.Position - root.CFrame.Position
			waistMax = math.max(waistMax, d.Magnitude)
			waistDownMin = math.min(waistDownMin, d.Y)
			waistDownMax = math.max(waistDownMax, d.Y)
			local height = lower.CFrame.Position.Y - (floorHeight or 0)
			lowMin = math.min(lowMin, height)
			lowMax = math.max(lowMax, height)
		end
		for _, segment in SEGMENTS do
			local name = segment[1]
			local diff = angleBetween(ref[name], sub[name])
			local stat = stats[name] or { sum = 0, max = 0 }
			stat.sum += diff
			stat.max = math.max(stat.max, diff)
			stats[name] = stat
			moved = math.max(moved, angleBetween((first :: any)[name], ref[name]))
		end
	end
	for _, track in { referenceTrack, subjectTrack } do
		track:AdjustSpeed(speed)
	end
	local parts = {}
	local overall = 0
	for _, segment in SEGMENTS do
		local stat = stats[segment[1]]
		overall = math.max(overall, stat.max)
		table.insert(parts, string.format("%s %.0f/%.0f", segment[1], stat.sum / SAMPLES, stat.max))
	end
	local waistText = ""
	if waist then
		waistText = string.format(
			"%s の腰（LowerTorso）の HumanoidRootPart からの離れ 最大 %.2f（縦 %.2f〜%.2f）、腰の中心の床からの高さ %.2f〜%.2f%s",
			waist.Name,
			waistMax,
			waistDownMin,
			waistDownMax,
			lowMin,
			lowMax,
			if lowMin < 0 then "（腰が床の下に沈む）" else ""
		)
	end
	return string.format(
		"%.2f 秒、%s の手足は最大 %.0f 度動く。差の最大 %.0f 度（平均/最大: %s）",
		length,
		reference.Name,
		moved,
		overall,
		table.concat(parts, "、")
	),
		waistText
end

-- 往路。R15 のモーションを骨のモデルで流し、手足の向きを R15 と比べる
function MeshyRig.orai(target: Model?): string
	local view = arrange(target, "R15 のモーションを移す", "そのまま流す")
	local r15, subject = view.r15, view.subject
	local lines =
		{ `往路（R15 のモーションを {subject.Name} で流す。手足の向きの R15 との差）` }
	for _, entry in MeshyRig.R15_ANIMATIONS do
		local id = `rbxassetid://{entry.id}`
		local referenceTrack = play(r15, id)
		local subjectTrack = play(subject, id)
		local result = measure(r15, referenceTrack, subject, subjectTrack, 1)
		table.insert(lines, `- {entry.name}（{entry.id}）: {result}`)
	end
	for _, line in view.lines do
		table.insert(lines, line)
	end
	addArrangeCamera(lines, view)
	return table.concat(lines, "\n")
end

-- Jin.luau のクリップから、骨の名前の KeyframeSequence を作る
local function clipToKeyframeSequence(clipName: string): KeyframeSequence
	local clip = Jin.clips[clipName]
	assert(clip, `Jin.luau にクリップ {clipName} が無い`)
	local parentOf: { [string]: string } = {}
	for _, row in Jin.bones do
		parentOf[row[1]] = row[2]
	end
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = `{clipName}_{clip.name}`
	sequence.Loop = false
	sequence.Priority = Enum.AnimationPriority.Action
	for _, line in clip.frames do
		local values = string.split(line, ",")
		local keyframe = Instance.new("Keyframe")
		keyframe.Time = tonumber(values[1]) :: number
		local rootPose = Instance.new("Pose")
		rootPose.Name = "Root"
		rootPose.Weight = 0
		rootPose.Parent = keyframe
		local poses: { [string]: Pose } = {}
		for index, boneName in clip.order do
			local base = 1 + (index - 1) * 7
			local n = function(offset: number): number
				return tonumber(values[base + offset]) :: number
			end
			local pose = Instance.new("Pose")
			pose.Name = boneName
			pose.Weight = 1
			pose.CFrame = CFrame.new(n(1), n(2), n(3), n(4), n(5), n(6), n(7))
			poses[boneName] = pose
		end
		for boneName, pose in poses do
			local parentName = parentOf[boneName]
			pose.Parent = if parentName == "" or poses[parentName] == nil then rootPose else poses[parentName]
		end
		keyframe.Parent = sequence
	end
	return sequence
end

-- 骨のモデル（HumanoidRigDescription つき）から AnimationRigData を作る。LoadFromModel は型の定義に無いので any で呼ぶ
local function rigDataFor(model: Model): Instance
	local rigData: any = Instance.new("AnimationRigData")
	rigData.Name = `AnimationRigData{model.Name}`
	rigData:LoadFromModel(model)
	return rigData
end

local function withoutRigData(sequence: KeyframeSequence): KeyframeSequence
	local copy = sequence:Clone()
	for _, child in copy:GetChildren() do
		if child:IsA("AnimationRigData") then
			child:Destroy()
		end
	end
	return copy
end

-- KeyframeSequence の写しの、すべての骨の移動（Pose の位置）を factor 倍にする（回転はそのまま）。
-- クリップ編集のクリップは、モデルの縮尺（Model.Scale）を掛ける前の値で入っている。モデル自身は流すときに縮尺を掛けるが、
-- R15 へ移すときは掛からないので、先に掛けて、モデルが自分で流す姿と同じ大きさの移動にそろえる。元のクリップは変えない
function MeshyRig.scaleMoves(sequence: KeyframeSequence, factor: number): KeyframeSequence
	local copy = sequence:Clone()
	if factor ~= 1 then
		for _, pose in copy:GetDescendants() do
			if pose:IsA("Pose") then
				pose.CFrame = CFrame.new(pose.CFrame.Position * factor) * pose.CFrame.Rotation
			end
		end
	end
	return copy
end

-- ===== クリップ編集のクリップの探索 =====
-- クリップ編集は、保存先（ServerStorage.RBX_ANIMSAVES の子）を取り込んだときのモデルの名前で作り、モデルの AnimSaves
-- （ObjectValue）から指す。取り込んだ後にモデルの名前を変えると、保存先の名前と合わない（刃は rig.rigged_character_fbx）。
-- ここでは探すだけで、RBX_ANIMSAVES を写す・改名する・消す・書き換えることはしない（流すのは Clone した写し）

-- KeyframeSequence の Keyframe の数と、最初と最後の時刻
local function keyframeInfo(sequence: KeyframeSequence): (number, number, number)
	local count, first, last = 0, math.huge, 0
	for _, child in sequence:GetChildren() do
		if child:IsA("Keyframe") then
			count += 1
			first = math.min(first, child.Time)
			last = math.max(last, child.Time)
		end
	end
	return count, if count > 0 then first else 0, last
end

-- 比べられるクリップか（取り込みのときにできる 1 Keyframe・長さ 0 の clip0 を選ばない）
local function usable(count: number, first: number, last: number): boolean
	return count >= 2 and last > first
end

-- Keyframe の数の書き方（1 は Keyframe、ほかは Keyframes）
local function keyframesText(count: number): string
	return if count == 1 then "1 Keyframe" else `{count} Keyframes`
end

local function savesFolder(): Instance?
	return ServerStorage:FindFirstChild("RBX_ANIMSAVES")
end

local function holderText(holder: Instance): string
	return `RBX_ANIMSAVES["{holder.Name}"]`
end

type Holder = { holder: Instance, how: string }

-- クリップ編集の保存先を、探す順に返す。モデルと同じ名前のもの、モデルの AnimSaves が指すもの、
-- モデルを指すもの（ObjectValue の Value）、ほか（名前の順）
local function saveHolders(model: Model?): { Holder }
	local saves = savesFolder()
	local result: { Holder } = {}
	if not saves then
		return result
	end
	local seen: { [Instance]: boolean } = {}
	local function add(holder: Instance?, how: string)
		if holder and holder.Parent == saves and not seen[holder] then
			seen[holder] = true
			table.insert(result, { holder = holder, how = how })
		end
	end
	local rest = saves:GetChildren()
	table.sort(rest, function(a, b)
		return a.Name < b.Name
	end)
	if model then
		add(saves:FindFirstChild(model.Name), `{model.Name} と同じ名前の保存先`)
		local link = model:FindFirstChild("AnimSaves")
		if link and link:IsA("ObjectValue") then
			add(link.Value, `{model.Name} の AnimSaves が指す保存先`)
		end
		for _, child in rest do
			if child:IsA("ObjectValue") and child.Value == model then
				add(child, `{model.Name} を指す保存先`)
			end
		end
	end
	for _, child in rest do
		add(child, "ほかの保存先")
	end
	return result
end

export type Found = {
	sequence: KeyframeSequence,
	holder: Instance,
	how: string,
	keyframes: number,
	first: number,
	last: number,
}

-- クリップ編集で読み込んだクリップを、クリップ ID の頭（"id004" なら "id004_" で始まる名前）で、保存先を saveHolders の
-- 順に探す。1つの保存先に複数あれば長いもの。見つからなければ nil と、探した保存先の説明を返す
function MeshyRig.findClip(model: Model?, clipId: string): (Found?, string)
	local prefix = `{clipId}_`
	local holders = saveHolders(model)
	for _, entry in holders do
		local best: Found? = nil
		for _, child in entry.holder:GetDescendants() do
			if child:IsA("KeyframeSequence") and string.sub(child.Name, 1, #prefix) == prefix then
				local count, first, last = keyframeInfo(child)
				if usable(count, first, last) and (best == nil or last - first > best.last - best.first) then
					best = {
						sequence = child,
						holder = entry.holder,
						how = entry.how,
						keyframes = count,
						first = first,
						last = last,
					}
				end
			end
		end
		if best then
			return best, ""
		end
	end
	local names = {}
	for _, entry in holders do
		table.insert(names, entry.holder.Name)
	end
	if #names == 0 then
		return nil, "ServerStorage.RBX_ANIMSAVES が無い"
	end
	return nil, `RBX_ANIMSAVES の保存先 {#names} つ（{table.concat(names, "、")}）`
end

-- クリップ編集で読み込んだクリップ（MeshyRig.findClip）の KeyframeSequence。clipId を省くと id004（刃の攻撃）
function MeshyRig.savedClip(model: Model?, clipId: string?): KeyframeSequence?
	local found = MeshyRig.findClip(model, clipId or "id004")
	return if found then found.sequence else nil
end

local function describeFound(found: Found): string
	return string.format(
		"クリップ編集で読み込んだもの（%s の %s、%s、%.2f〜%.2f 秒。%s）",
		holderText(found.holder),
		found.sequence.Name,
		keyframesText(found.keyframes),
		found.first,
		found.last,
		found.how
	)
end

local function describeMissing(clipId: string, searched: string): string
	return `クリップ編集で読み込んだものが無い。GLB の代替（Jin.luau の {clipId}）を使う（{searched}に、{clipId}_ で始まる 2 Keyframes 以上のクリップが無い）`
end

-- 直接渡された KeyframeSequence の説明。RBX_ANIMSAVES の下にあれば、その保存先を書く
local function describePassed(sequence: KeyframeSequence): string
	local count, first, last = keyframeInfo(sequence)
	local saves = savesFolder()
	local where = if sequence.Parent then sequence.Parent:GetFullName() else "親の無い所"
	if saves and sequence:IsDescendantOf(saves) then
		local holder: Instance = sequence
		while holder.Parent and holder.Parent ~= saves do
			holder = holder.Parent :: Instance
		end
		where = holderText(holder)
	end
	return string.format(
		"渡された KeyframeSequence（%s の %s、%s、%.2f〜%.2f 秒）",
		where,
		sequence.Name,
		keyframesText(count),
		first,
		last
	)
end

-- クリップ編集の保存先と中のクリップを、探す順に並べる（model を渡すと、そのモデルの保存先を先にする）
function MeshyRig.saves(model: Model?): string
	local holders = saveHolders(model)
	if #holders == 0 then
		return "ServerStorage.RBX_ANIMSAVES が無い（クリップ編集で読み込んだクリップが無い）"
	end
	local lines = { `クリップ編集の保存先 {#holders} つ（探す順）` }
	for index, entry in holders do
		table.insert(lines, `{index}. {holderText(entry.holder)}（{entry.how}）`)
		local sequences = {}
		for _, child in entry.holder:GetDescendants() do
			if child:IsA("KeyframeSequence") then
				table.insert(sequences, child)
			end
		end
		table.sort(sequences, function(a, b)
			return a.Name < b.Name
		end)
		for _, sequence in sequences do
			local count, first, last = keyframeInfo(sequence)
			table.insert(
				lines,
				string.format(
					"   - %s、%s、%.2f〜%.2f 秒%s",
					sequence.Name,
					keyframesText(count),
					first,
					last,
					if usable(count, first, last) then "" else "（選ばない）"
				)
			)
		end
	end
	return table.concat(lines, "\n")
end

-- R15 へ移すクリップの Pose の移動の扱い（出力に書く）。fromSave はクリップ編集のクリップ（RBX_ANIMSAVES 由来）か
local function poseNote(subject: Model, fromSave: boolean, scalePose: boolean): string
	local modelScale = subject:GetScale()
	local scaledModel = math.abs(modelScale - 1) > 1e-6
	if not fromSave then
		return if scalePose
			then "Pose の移動はクリップのまま（RBX_ANIMSAVES 由来でないので Scale を掛けない）"
			else "Pose の移動はクリップのまま"
	elseif scalePose and scaledModel then
		return string.format(
			"Pose の移動に %s の Scale（%.4f）を掛けた写し（親なし・保存しない）で R15 へ移す",
			subject.Name,
			modelScale
		)
	elseif scaledModel then
		return string.format(
			"Pose の移動はクリップのまま（原本。%s の Scale %.4f を掛けていないので、R15 では移動が %.0f 倍で効く。scalePose = true で掛けた写しを流せる）",
			subject.Name,
			modelScale,
			1 / modelScale
		)
	end
	return `Pose の移動はクリップのまま（{subject.Name} の Scale が 1）`
end

-- 復路で流すクリップを決める。KeyframeSequence、出力に書く説明、クリップ編集のクリップか（移動にモデルの縮尺を掛けるか）を返す
local function pickClip(
	target: Model?,
	sequence: (KeyframeSequence | string)?,
	defaultId: string
): (KeyframeSequence, string, boolean)
	if typeof(sequence) == "Instance" then
		local instance = sequence :: Instance
		assert(
			instance:IsA("KeyframeSequence"),
			'クリップは KeyframeSequence か、クリップ ID（"id004" など）で渡す'
		)
		local given = instance :: KeyframeSequence
		local count, first, last = keyframeInfo(given)
		assert(
			usable(count, first, last),
			`{given.Name} は {keyframesText(count)}・長さ {last - first} 秒なので比べられない`
		)
		local saves = savesFolder()
		return given, describePassed(given), saves ~= nil and given:IsDescendantOf(saves)
	end
	local clipId = if type(sequence) == "string" then sequence else defaultId
	if target then
		local found, searched = MeshyRig.findClip(target, clipId)
		if found then
			return found.sequence, describeFound(found), true
		end
		return clipToKeyframeSequence(clipId), describeMissing(clipId, searched), false
	end
	return clipToKeyframeSequence(clipId), `合成した刃の骨の値（Jin.luau の {clipId}）`, false
end

export type FukuroOptions = {
	-- 見せる速さ（倍率）。測る値は止めた姿で測るので変わらない
	speed: number?,
	-- true なら、クリップ編集のクリップ（RBX_ANIMSAVES 由来）を、Pose の移動にモデルの Scale を掛けた写し（親なし・保存しない）で
	-- R15 へ移す（骨のモデルは原本を流す）。省くと原本のまま
	scalePose: boolean?,
}

-- 復路。Meshy のクリップを骨のモデルでそのまま流し、AnimationRigData を付けた同じクリップを R15 で流して比べる。
-- sequence を省くか、クリップ ID（"id004" など）を渡すと、target（取り込んだモデル）ではクリップ編集の保存先から
-- MeshyRig.findClip で探し、無ければ Jin.luau の値を使う（出力の「クリップ」の行で分かる）。KeyframeSequence を直接渡してもよい。
-- target を省くと合成した刃の骨で、Jin.luau の値を使う
function MeshyRig.fukuro(target: Model?, sequence: (KeyframeSequence | string)?, options: FukuroOptions?): string
	local speed = speedOf(options and options.speed)
	local view = arrange(target, "クリップをそのまま流す", "AnimationRigData で移す")
	local subject, r15 = view.subject, view.r15
	local source, note, fromSave = pickClip(target, sequence, "id004")
	local scalePose = options ~= nil and options.scalePose == true
	local modelScale = subject:GetScale()
	local factor = if scalePose and fromSave then modelScale else 1
	local plain = withoutRigData(source)
	local rigged = withoutRigData(if factor ~= 1 then MeshyRig.scaleMoves(source, factor) else source)
	rigDataFor(subject).Parent = rigged
	local plainId = KeyframeSequenceProvider:RegisterKeyframeSequence(plain)
	local riggedId = KeyframeSequenceProvider:RegisterKeyframeSequence(rigged)
	local subjectTrack = play(subject, plainId)
	local referenceTrack = play(r15, riggedId)
	local result, waist = measure(subject, subjectTrack, r15, referenceTrack, speed, r15, view.origin.Y)
	local lines = {
		`復路（{source.Name} を R15 で流す。R15 の手足の向きの {subject.Name} との差）`,
		`- クリップ: {note}`,
		`- 移動: {poseNote(subject, fromSave, scalePose)}`,
		`- {result}`,
		`- {waist}`,
	}
	for _, line in view.lines do
		table.insert(lines, line)
	end
	if speed ~= 1 then
		table.insert(
			lines,
			string.format(
				"- 見せる速さ: %s 倍（測る値は止めた姿で測るので変わらない）",
				tostring(speed)
			)
		)
	end
	addArrangeCamera(lines, view)
	return table.concat(lines, "\n")
end

-- 合成した刃の骨と R15 を並べ、往路（Ninja の走り）と復路（刃の攻撃）を 6 秒ずつ交互に流す。
-- 復路の用意（AnimationRigData:LoadFromModel）がスクリプトの権限で止まるときは、往路だけを流す
function MeshyRig.demo(): string
	local view = arrange(nil, "合成した刃の骨", "既定の体")
	local token = state.demoToken
	local jin, r15 = view.subject, view.r15
	local label = makeLabel("Label", Vector2.new(15, 1.2), LABEL_COLOR)
	local labelY = view.tagTop + 0.6 + 0.6
	label.part.CFrame = CFrame.new(view.origin.X, labelY, view.origin.Z + COMPARE_Z)
	local cameraLines = {}
	addArrangeCamera(cameraLines, view, labelY + 0.6)
	local cameraText = "\n" .. table.concat(cameraLines, "\n")
	local ok, attackPlain, attackRigged = pcall(function(): (string, string)
		local rigged = clipToKeyframeSequence("id004")
		rigDataFor(jin).Parent = rigged
		return KeyframeSequenceProvider:RegisterKeyframeSequence(clipToKeyframeSequence("id004")),
			KeyframeSequenceProvider:RegisterKeyframeSequence(rigged)
	end)
	if not ok then
		label.text.Text = "往路: R15 の Ninja の走り（右）を、刃の骨（左）で流す"
		play(r15, RUN_ID)
		play(jin, RUN_ID)
		return `左に刃の骨（青い棒、白い棒が顔の正面）、右に R15 を出し、往路（Ninja の走り）だけを流す。復路の用意がこの文脈で通らない（{attackPlain}）。コマンドバーで MeshyRig.demo() を打つと、往路と復路を交互に流す`
			.. cameraText
	end
	task.spawn(function()
		local orai = true
		while state.demoToken == token and jin.Parent do
			if orai then
				label.text.Text = "往路: R15 の Ninja の走り（右）を、刃の骨（左）で流す"
				play(r15, RUN_ID)
				play(jin, RUN_ID)
			else
				label.text.Text = "復路: 刃の攻撃（左）を、R15（右）で流す"
				play(jin, attackPlain)
				play(r15, attackRigged)
			end
			orai = not orai
			task.wait(6)
		end
	end)
	return "左に刃の骨（青い棒、白い棒が顔の正面）、右に R15 を出し、往路と復路を 6 秒ずつ交互に流す（止めるのは MeshyRig.clear()）"
		.. cameraText
end

-- ===== 下忍の6項目の比較（#88。原本と、腰の移動を抜いた版を、ゲームの体の扱いと時間どおりに流す）=====
-- PM判断（2026-10-17）: 吹き飛び・打ち上げは腰の移動を全軸、ダウン・起き上がり・攻撃・のけぞりは水平だけ抜く。原本を残して比べる。
-- 確かめること: 二重移動（腰が根元の部品から離れる）、床への沈み・浮き、二重回転（倒れた体がさらに回る）。
-- 区間は musou の Motions.luau（MeshySources.Genin）、反応の秒数・軌道は Config.luau の EnemyReaction 節と Trajectory.luau を、
-- meshy-rig.project.json で ReplicatedStorage.Shared に入れた src/shared から引く（ゲームと同じ定義）

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config")) :: any
local GameMotions = require(Shared:WaitForChild("Motions")) :: any
local GameTrajectory = require(Shared:WaitForChild("Trajectory")) :: any

-- 抜き方の既定（Motions.luau の strip が無い古い Shared のとき）
local DEFAULT_STRIP = {
	Attack = "xz",
	Flinch = "xz",
	Knockback = "all",
	Launch = "all",
	Down = "pose",
	GetUp = "all",
} :: { [string]: string }

-- 下忍の6項目。clip は Jin.luau のクリップ、remove は腰の抜き方、flow はゲームでの体の扱い（Hanno）。
-- Air は手裏剣セットのチャージ攻撃（charge 段目）の吹き飛ばす強さで飛ばし、着地したら倒れて起き上がる。
-- 抜き方は musou の Motions.luau の MeshySources.Genin の strip から引く（PM判断 2026-10-17。ダウンは pose、起き上がりは all。
-- 水平だけ抜くと、ダウンは二重回転して沈み、起き上がりは沈む。hikaku の modes で xz に戻して比べられる）
local GENIN_SOURCES = GameMotions.MeshySources.Genin
local function stripOf(item: string): string
	return GENIN_SOURCES[item].strip or DEFAULT_STRIP[item]
end
MeshyRig.GENIN = {
	Attack = { clip = "id219", remove = stripOf("Attack"), flow = "Stand" },
	Flinch = { clip = "id179", remove = stripOf("Flinch"), flow = "Flinch" },
	Knockback = { clip = "id182", remove = stripOf("Knockback"), flow = "Air", reaction = "Knockback", charge = 1 },
	Launch = { clip = "id007", remove = stripOf("Launch"), flow = "Air", reaction = "Launch", charge = 2 },
	Down = { clip = "id189", remove = stripOf("Down"), flow = "Down" },
	GetUp = { clip = "id003", remove = stripOf("GetUp"), flow = "Down" },
} :: { [string]: any }

-- 倒れた体の根元の部品の高さ（EnemyService の LIE_HEIGHT と下忍の Scale 1）
local LIE_HEIGHT = 1
-- Hanno が着地を確かめる光線を、立っているときの高さより長くする分
local BELOW_MARGIN = 0.1
-- 二重移動とみなす腰の水平のずれ、沈む・浮くとみなす床からの高さ、二重回転とみなす胴の傾き
local DRIFT_LIMIT = 1
local SINK_LIMIT = -0.3
local FLOAT_LIMIT = 0.5
local TURN_LIMIT = 135
-- 待機（Ninja の待機。起き上がりの後に戻る）
local IDLE_ID = "rbxassetid://10921155160"
-- 吹き飛ばす向き。攻撃元は体の右（+X）にいて、体は攻撃元を向き、左（-X）へ飛ぶ。値は向きによらない（縦軸まわりに回しても同じ）
local FORWARD = Vector3.new(-1, 0, 0)
local FACING = CFrame.lookAt(Vector3.zero, -FORWARD)
-- 見せる流れの繰り返しの間（ゲームの秒）
local CYCLE_GAP = 1
-- カメラの枠に入れる、根元の部品からの部品の離れ（スタッド）。縮尺を掛ける前の移動で体が数十〜数百スタッド
-- 飛んで行くときは、枠を根元の部品と、近くにいる体に合わせる（縮尺を掛けた写しの二重移動 13 前後と手足は入る）
local FRAME_REACH = 20

-- 腰の抜き方の説明（比べた結果の文に書く）
local REMOVE_NAMES = {
	xz = "腰の水平の移動を抜く",
	all = "腰の移動を全軸で抜く",
	pose = "腰の移動と回転を抜く（体の向きは Hanno の根元の部品に任せる）",
} :: { [string]: string }

-- KeyframeSequence の腰（Hips）の移動を抜いた写しを返す。mode は "xz"（水平だけ）、"all"（移動をすべて）、
-- "pose"（移動と回転をすべて。手足の姿だけを残す）。
-- 移動は腰の骨の休息の向きの中の値なので、model の腰の骨の向きで親の部品の向きへ直してから抜き、戻す
function MeshyRig.stripRoot(sequence: KeyframeSequence, mode: string, model: Model?): KeyframeSequence
	assert(REMOVE_NAMES[mode], `抜き方は xz・all・pose のどれか（{tostring(mode)}）`)
	local hips = model and findBone(model, "Hips")
	local rest = if hips then hips.CFrame.Rotation else CFrame.identity
	local copy = sequence:Clone()
	copy.Name = `{sequence.Name}_{mode}`
	for _, pose in copy:GetDescendants() do
		if pose:IsA("Pose") and pose.Name == "Hips" then
			if mode == "pose" then
				pose.CFrame = CFrame.identity
			else
				local moved = rest:VectorToWorldSpace(pose.CFrame.Position)
				moved = if mode == "xz" then Vector3.new(0, moved.Y, 0) else Vector3.zero
				pose.CFrame = CFrame.new(rest:VectorToObjectSpace(moved)) * pose.CFrame.Rotation
			end
		end
	end
	return copy
end

-- Jin.luau のクリップの KeyframeSequence（骨の名前）。ほかのプレースで試すとき（musou の SetGeninMotion の一時 ID）に使う
function MeshyRig.clip(name: string): KeyframeSequence
	return clipToKeyframeSequence(name)
end

-- 骨のモデルの AnimationRigData。KeyframeSequence の子にすると、骨の名前のクリップが R15 に移る
function MeshyRig.rigData(model: Model): Instance
	return rigDataFor(model)
end

-- 段の流れ。item は流すクリップの項目（nil は待機）、seconds はゲームでその状態が続く秒数、
-- root は根元の部品の扱い（Stand は立つ、Air は軌道、Lie は仰向けに寝かせる）
type Phase = { name: string, item: string?, seconds: number, root: string }

local function flowOf(item: string, entry: any, flight: number): { Phase }
	local reaction = GameConfig.EnemyReaction
	local after = {
		{ name = "倒れる", item = "Down", seconds = reaction.Down, root = "Lie" },
		{ name = "起き上がる", item = "GetUp", seconds = reaction.GetUp, root = "Stand" },
		{ name = "待機", item = nil, seconds = 0.6, root = "Stand" },
	}
	if entry.flow == "Air" then
		table.insert(after, 1, { name = "飛ぶ", item = item, seconds = flight, root = "Air" })
		return after
	elseif entry.flow == "Down" then
		return after
	elseif entry.flow == "Flinch" then
		return {
			{ name = "のけぞる", item = item, seconds = reaction.Flinch, root = "Stand" },
			{ name = "待機", item = nil, seconds = 0.6, root = "Stand" },
		}
	end
	local source = GameMotions.MeshySources.Genin[item]
	return {
		{ name = "攻撃", item = item, seconds = source.to - source.from, root = "Stand" },
		{ name = "待機", item = nil, seconds = 0.6, root = "Stand" },
	}
end

-- 比べる体1つ（原本か除去版）
type Body = {
	label: string,
	model: Model,
	root: BasePart,
	lower: BasePart,
	standHeight: number,
	-- 立っているときの体の最も高い点の、床からの高さ（名札をこれより下げない）
	standTop: number,
	-- 何も流していないときの、根元の部品から見た腰（LowerTorso）の位置
	restOffset: Vector3,
	-- 根元の部品の真下の床の位置（飛び始める所）
	base: Vector3,
	tracks: { [string]: AnimationTrack },
	idle: AnimationTrack,
	tag: Label,
	-- 名札の文（段で変わる。除去版は抜き方を付ける）
	tagText: string,
}

-- 根元の部品の置き場所（Hanno と同じ。体は攻撃元の方を向き、倒れると仰向けに寝て頭が飛ぶ向きへ行く）
local function rootAt(body: Body, phase: Phase, tau: number, trajectory: any, landing: Vector3): CFrame
	local base = body.base
	if phase.root == "Air" then
		local p = GameTrajectory.positionAt(trajectory, tau)
		return CFrame.new(base.X + p.x, base.Y + p.y, base.Z + p.z) * FACING
	end
	local spot = if phase.name == "攻撃" or phase.name == "のけぞる" then base else base + landing
	if phase.root == "Lie" then
		return CFrame.new(spot.X, base.Y + LIE_HEIGHT, spot.Z) * FACING * CFrame.Angles(math.rad(90), 0, 0)
	end
	return CFrame.new(spot.X, base.Y + body.standHeight, spot.Z) * FACING
end

-- 終わりの姿で残すときに止める位置を、トラックの終わりからこの秒だけ手前にする（MotionPlayer の HOLD_MARGIN と同じ）
local HOLD_MARGIN = 1 / 30

-- 段の中の時刻 tau に流しているクリップの位置（区間の頭から等速、区間の終わりで止めて残す）。
-- track を渡すと、止める位置をトラックの終わりの手前に収める
local function clipPosition(item: string, tau: number, track: AnimationTrack?): number
	local source = GameMotions.MeshySources.Genin[item]
	local stop = source.to
	if track and track.Length > 0 then
		stop = math.min(stop, track.Length - HOLD_MARGIN)
	end
	return math.min(source.from + tau, stop)
end

-- 体の様子。腰の根元の部品からの水平のずれと縦のずれ、体の最も低い点の床からの高さ、胴（腰から頭）の鉛直からの傾き（度）
local function bodyStats(body: Body): (number, number, number, number)
	local model = body.model
	local lower = body.lower
	local head = model:FindFirstChild("Head") :: BasePart
	local d = lower.CFrame.Position - body.root.CFrame:PointToWorldSpace(body.restOffset)
	local lowest = math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= body.root then
			local half = part.Size / 2
			for _, corner in
				{
					Vector3.new(-1, -1, -1),
					Vector3.new(-1, -1, 1),
					Vector3.new(-1, 1, -1),
					Vector3.new(-1, 1, 1),
					Vector3.new(1, -1, -1),
					Vector3.new(1, -1, 1),
					Vector3.new(1, 1, -1),
					Vector3.new(1, 1, 1),
				}
			do
				lowest = math.min(lowest, part.CFrame:PointToWorldSpace(corner * half).Y)
			end
		end
	end
	local up = (head.CFrame.Position - lower.CFrame.Position).Unit
	local tilt = math.deg(math.acos(math.clamp(up:Dot(Vector3.yAxis), -1, 1)))
	return Vector3.new(d.X, 0, d.Z).Magnitude, d.Y, lowest - body.base.Y, tilt
end

-- 体に、段の時刻 tau の姿勢を取らせる（測るとき。トラックは止めた位置で残す）
local function poseAt(body: Body, phase: Phase, tau: number, trajectory: any, landing: Vector3)
	body.root.CFrame = rootAt(body, phase, tau, trajectory, landing)
	for item, track in body.tracks do
		if item ~= phase.item then
			track:Stop(0)
		end
	end
	local track = if phase.item then body.tracks[phase.item] else body.idle
	if phase.item == nil then
		for _, other in body.tracks do
			other:Stop(0)
		end
	else
		body.idle:Stop(0)
	end
	if not track.IsPlaying then
		track:Play(0, 1, 0)
	end
	track.TimePosition = if phase.item then clipPosition(phase.item, tau, track) else tau
	track:AdjustSpeed(0)
end

-- 名札を、体の真上（腰の水平の位置）の、立った頭か今の体の最も高い点の高い方から TAG_GAP 離した所に置く。
-- 腰が根元の部品から FRAME_REACH より離れたら（縮尺の前の移動で体が飛んで行ったとき）、根元の部品の上に残し、離れを書く
local function placeTag(body: Body)
	local at = body.lower.CFrame.Position
	local away = (at - body.root.CFrame.Position).Magnitude
	if away > FRAME_REACH then
		local root = body.root.CFrame.Position
		local top = math.max(body.base.Y + body.standTop, root.Y + 1.5)
		body.tag.part.CFrame = CFrame.new(root.X, top + TAG_GAP + TAG_HEIGHT / 2, root.Z)
		body.tag.text.Text = string.format("%s（腰が %.0f 先）", body.tagText, away)
		return
	end
	local top = math.max(body.base.Y + body.standTop, topOf(body.model, body.root))
	body.tag.part.CFrame = CFrame.new(at.X, top + TAG_GAP + TAG_HEIGHT / 2, at.Z)
	body.tag.text.Text = body.tagText
end

type HikakuStat = {
	hMax: number,
	vMin: number,
	vMax: number,
	lowMin: number,
	lowMax: number,
	tiltMin: number,
	tiltMax: number,
}

local function newStat(): HikakuStat
	return {
		hMax = 0,
		vMin = math.huge,
		vMax = -math.huge,
		lowMin = math.huge,
		lowMax = -math.huge,
		tiltMin = math.huge,
		tiltMax = -math.huge,
	}
end

local function describeStat(stat: HikakuStat, phase: Phase): string
	local flags = {}
	if stat.hMax > DRIFT_LIMIT then
		table.insert(flags, "二重移動")
	end
	if stat.lowMin < SINK_LIMIT then
		table.insert(flags, "沈む")
	end
	if phase.root ~= "Air" and stat.lowMin > FLOAT_LIMIT then
		table.insert(flags, "浮く")
	end
	if stat.tiltMax > TURN_LIMIT then
		table.insert(flags, "二重回転")
	end
	return string.format(
		"腰のずれ 水平 最大 %.2f・縦 %.2f〜%.2f、床から %.2f〜%.2f、胴の傾き %.0f〜%.0f 度%s",
		stat.hMax,
		stat.vMin,
		stat.vMax,
		stat.lowMin,
		stat.lowMax,
		stat.tiltMin,
		stat.tiltMax,
		if #flags > 0 then `（{table.concat(flags, "・")}）` else ""
	)
end

-- R15 の体を1つ組み、項目のクリップのトラックを読み込む。base は根元の部品の真下の床の位置。
-- 根元の部品（当たり判定の位置）を薄い黄色の箱で見せ、腰がそこから離れる二重移動を見て分かるようにする
local function buildBody(
	label: string,
	base: Vector3,
	sequences: { [string]: KeyframeSequence },
	subject: Model,
	color: Color3
): Body
	local model = MeshyRig.buildR15(CFrame.new(base) * FACING, color)
	model.Name = `R15_{label}`
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Transparency = 0.8
	root.Color = ROOT_COLOR
	root.CastShadow = false
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local lower = model:FindFirstChild("LowerTorso") :: BasePart
	local standHeight = humanoid.HipHeight + root.Size.Y / 2
	root.CFrame = CFrame.new(base + Vector3.new(0, standHeight, 0)) * FACING
	task.wait(0.3)
	local restOffset = root.CFrame:PointToObjectSpace(lower.CFrame.Position)
	local standTop = topOf(model, root) - base.Y
	local animator = animatorOf(model)
	local tracks: { [string]: AnimationTrack } = {}
	for item, sequence in sequences do
		local rigged = withoutRigData(sequence)
		rigDataFor(subject).Parent = rigged
		local animation = Instance.new("Animation")
		animation.AnimationId = KeyframeSequenceProvider:RegisterKeyframeSequence(rigged)
		local track = animator:LoadAnimation(animation)
		-- 終わりに着いても止まって姿が戻らないよう、くり返しにして止める位置で速さを 0 にする（MotionPlayer と同じ）
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action
		tracks[item] = track
	end
	local idleAnimation = Instance.new("Animation")
	idleAnimation.AnimationId = IDLE_ID
	local idle = animator:LoadAnimation(idleAnimation)
	idle.Looped = true
	idle.Priority = Enum.AnimationPriority.Idle
	local tag = makeLabel(`Tag_{label}`, Vector2.new(5, TAG_HEIGHT), color)
	tag.text.Text = label
	local body: Body = {
		label = label,
		model = model,
		root = root,
		lower = lower,
		standHeight = standHeight,
		standTop = standTop,
		restOffset = restOffset,
		base = base,
		tracks = tracks,
		idle = idle,
		tag = tag,
		tagText = label,
	}
	placeTag(body)
	return body
end

-- 段を移るときに重ねる秒数（ゲームの秒）。ゲームと同じく、吹き飛び・打ち上げからダウンへは LandFade、ほかは ActionFade
local function fadeBetween(previous: string?, nextItem: string?): number
	local motion = GameConfig.GeninMotion or {}
	local actionFade = motion.ActionFade or 0.1
	local landFade = motion.LandFade or 0
	if GameMotions.geninReactionFadeOf then
		return GameMotions.geninReactionFadeOf(previous, nextItem, actionFade, landFade)
	end
	if nextItem == "Down" and (previous == "Knockback" or previous == "Launch") then
		return landFade
	end
	return actionFade
end

export type HikakuOptions = {
	-- 見せる速さ（倍率）。測る値は止めた姿で測るので変わらない
	speed: number?,
	-- true なら、クリップ編集のクリップ（RBX_ANIMSAVES 由来）を、Pose の移動にモデルの Scale を掛けた写し（親なし・保存しない）で
	-- R15 へ移す。省くと原本のまま（2026-10-17 の比べ方と同じ）
	scalePose: boolean?,
}

-- 下忍の項目 item を、原本（左）と腰の移動を抜いた版（右）の R15 で、ゲームの体の扱いと時間どおりに比べる。
-- target を省くと合成した刃の骨（Jin.luau の GLB の値）、渡すと取り込んだモデル（クリップ編集で読み込んだクリップを
-- MeshyRig.findClip で探し、無ければ Jin.luau の値）。modes で項目ごとの抜き方を差し替えられる（例: { Down = "pose" }）。
-- options は見せる速さの倍率（例: 0.25）か { speed = 0.25, scalePose = true }。測った後は、2体が同じ流れを繰り返す（止めるのは MeshyRig.clear()）
function MeshyRig.hikaku(
	item: string,
	target: Model?,
	modes: { [string]: string }?,
	options: (number | HikakuOptions)?
): string
	local entry = MeshyRig.GENIN[item]
	assert(entry, `項目は Attack・Flinch・Knockback・Launch・Down・GetUp のどれか（{tostring(item)}）`)
	local opts: HikakuOptions = if type(options) == "table" then options else { speed = options }
	local playSpeed = speedOf(opts.speed)
	MeshyRig.clear()
	state.demoToken += 1
	local token = state.demoToken
	local origin = originAt(HIKAKU_Z, if target then { target :: Instance } else nil)
	-- 骨のモデルは AnimationRigData と腰の骨の向きに使うだけなので、比べる場所から外して出現地点の後ろに置く
	local park = origin + PARK_OFFSET
	local subject: Model
	if target then
		subject = target
		standModel(target, park, Vector3.new(0, 0, -1))
	else
		subject = MeshyRig.buildJin(CFrame.new(park + Vector3.new(0, 0.1, 0)))
	end
	if not subject:FindFirstChildOfClass("HumanoidRigDescription") then
		MeshyRig.map(subject)
	end
	local modelScale = subject:GetScale()
	local scaled = opts.scalePose == true and math.abs(modelScale - 1) > 1e-6
	-- 流れ。飛ぶ時間は、立っているときの高さから軌道で飛び、足が床に届くまで（Hanno と同じ）
	local probe =
		Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	local probeRoot = probe:FindFirstChild("HumanoidRootPart") :: BasePart
	local standHeight = (probe:FindFirstChildOfClass("Humanoid") :: Humanoid).HipHeight + probeRoot.Size.Y / 2
	probe:Destroy()
	local trajectory: any = nil
	local flight = 0
	local landing = Vector3.zero
	if entry.flow == "Air" then
		local hit = GameConfig.Bukishu.Shuriken.ChargeKogeki[entry.charge].Hits[1]
		local velocity = GameTrajectory.initialVelocity(
			entry.reaction,
			vector.create(FORWARD.X, FORWARD.Y, FORWARD.Z),
			hit.Knockback,
			false,
			1
		)
		trajectory = GameTrajectory.new(vector.create(0, standHeight, 0), velocity)
		flight = GameTrajectory.landingTime(trajectory, standHeight + BELOW_MARGIN) or 0
		local landed = GameTrajectory.positionAt(trajectory, flight)
		landing = Vector3.new(landed.x, 0, landed.z)
	end
	local phases = flowOf(item, entry, flight)
	-- クリップ（原本と除去版）。段で使う項目ごと
	local originals: { [string]: KeyframeSequence } = {}
	local removed: { [string]: KeyframeSequence } = {}
	local modeOf: { [string]: string } = {}
	local clipLines = {}
	for _, phase in phases do
		local phaseItem = phase.item
		if phaseItem and not originals[phaseItem] then
			local phaseEntry = MeshyRig.GENIN[phaseItem]
			local found: Found? = nil
			local searched = ""
			if target then
				found, searched = MeshyRig.findClip(target, phaseEntry.clip)
			end
			-- クリップ編集のクリップは移動がモデルの縮尺の前の値。scalePose なら縮尺を掛けた写しを原本として、除去版もそこから作る
			local original = if found
				then (if scaled then MeshyRig.scaleMoves(found.sequence, modelScale) else found.sequence)
				else clipToKeyframeSequence(phaseEntry.clip)
			local mode = if modes and modes[phaseItem] then modes[phaseItem] else phaseEntry.remove
			originals[phaseItem] = original
			removed[phaseItem] = MeshyRig.stripRoot(original, mode, subject)
			modeOf[phaseItem] = mode
			local source = GameMotions.MeshySources.Genin[phaseItem]
			local clipText
			if found then
				clipText = `{describeFound(found)}。{poseNote(subject, true, opts.scalePose == true)}`
			elseif target then
				clipText = describeMissing(phaseEntry.clip, searched)
			else
				clipText = `合成した刃の骨の値（Jin.luau の {phaseEntry.clip}）`
			end
			table.insert(
				clipLines,
				string.format(
					"- クリップ %s: %s。区間 %.2f〜%.2f 秒、除去版は%s",
					phaseItem,
					clipText,
					source.from,
					source.to,
					REMOVE_NAMES[mode]
				)
			)
		end
	end
	-- 並び。2体は同じ軌道を同じ時刻に動くので、根元の部品の間は HIKAKU_GAP のまま変わらない。
	-- 原本は飛ぶ向き（左）の側に置き、腰が飛ぶ向きへ先に行く二重移動が除去版に重ならないようにする
	local travel = landing.Magnitude
	local removedBase = origin + Vector3.new((HIKAKU_GAP + travel) / 2, 0, HIKAKU_Z)
	local originalBase = removedBase + FORWARD * HIKAKU_GAP
	local bodies = {
		buildBody("原本", originalBase, originals, subject, ORIGINAL_COLOR),
		buildBody("除去版", removedBase, removed, subject, REMOVED_COLOR),
	}
	local stage = makeLabel("Stage", Vector2.new(16, 2.4), LABEL_COLOR)
	stage.part.CFrame = CFrame.new(origin + Vector3.new(0, 10, HIKAKU_Z))
	local flowText = {}
	for _, phase in phases do
		local clipText = if phase.item
			then string.format(
				"、%s の %.2f〜%.2f 秒",
				MeshyRig.GENIN[phase.item].clip,
				GameMotions.MeshySources.Genin[phase.item].from,
				clipPosition(phase.item, phase.seconds)
			)
			else ""
		table.insert(flowText, string.format("%s %.2f 秒%s", phase.name, phase.seconds, clipText))
	end
	local lines = {
		`比較 {item}（左が原本、右が除去版。ゲームの体の扱いと時間どおり。{subject.Name} の AnimationRigData で R15 へ移す）`,
	}
	for _, line in clipLines do
		table.insert(lines, line)
	end
	table.insert(lines, `- 流れ: {table.concat(flowText, " → ")}`)
	-- 段ごとに、段の中の 3 つの時刻で測る（待機は 1 つ）
	for phaseIndex, phase in phases do
		local stats = { newStat(), newStat() }
		local fractions = if phase.item == nil then { 0.5 } else { 0.15, 0.5, 0.95 }
		for _, fraction in fractions do
			stage.text.Text = string.format(
				"%s を測っている\n%d/%d %s の %.0f%%（止めた姿）",
				item,
				phaseIndex,
				#phases,
				phase.name,
				fraction * 100
			)
			local tau = phase.seconds * fraction
			for _, body in bodies do
				poseAt(body, phase, tau, trajectory, landing)
			end
			task.wait(SETTLE)
			for index, body in bodies do
				placeTag(body)
				local h, v, low, tilt = bodyStats(body)
				local stat = stats[index]
				stat.hMax = math.max(stat.hMax, h)
				stat.vMin = math.min(stat.vMin, v)
				stat.vMax = math.max(stat.vMax, v)
				stat.lowMin = math.min(stat.lowMin, low)
				stat.lowMax = math.max(stat.lowMax, low)
				stat.tiltMin = math.min(stat.tiltMin, tilt)
				stat.tiltMax = math.max(stat.tiltMax, tilt)
			end
		end
		table.insert(
			lines,
			`- {phase.name}: 原本 {describeStat(stats[1], phase)} / 除去版 {describeStat(stats[2], phase)}`
		)
	end
	-- 見せる範囲。流れを細かく止めて、根元の部品と、その近く（FRAME_REACH まで）の体と名札が通る所を囲む（値には使わない）
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	local farthest = { 0, 0 }
	for _, phase in phases do
		for step = 0, 8 do
			local tau = phase.seconds * step / 8
			for _, body in bodies do
				poseAt(body, phase, tau, trajectory, landing)
			end
			task.wait(0.05)
			for index, body in bodies do
				local rootAtNow = body.root.CFrame.Position
				lo, hi = widen(lo, hi, body.model, nil, rootAtNow, FRAME_REACH)
				farthest[index] = math.max(farthest[index], (body.lower.CFrame.Position - rootAtNow).Magnitude)
				placeTag(body)
				local tagAt = body.tag.part.CFrame.Position
				lo = minVector(lo, tagAt - Vector3.new(2.5, TAG_HEIGHT / 2, 0))
				hi = maxVector(hi, tagAt + Vector3.new(2.5, TAG_HEIGHT / 2, 0))
			end
		end
	end
	lo = minVector(lo, Vector3.new(lo.X, origin.Y, lo.Z))
	-- 段の名札は、2体の名札より上の、全体の真ん中に置く
	local stageAt = Vector3.new((lo.X + hi.X) / 2, hi.Y + 0.6 + 1.2, origin.Z + HIKAKU_Z)
	stage.part.CFrame = CFrame.new(stageAt)
	lo = minVector(lo, stageAt - Vector3.new(8, 1.2, 0.5))
	hi = maxVector(hi, stageAt + Vector3.new(8, 1.2, 0.5))
	-- 見るための再生。同じ流れを、CYCLE_GAP の間を空けて繰り返す。時刻はゲームの秒で、playSpeed 倍で進める。
	-- 根元の部品とクリップの位置を毎フレーム同じゲームの時刻から決めるので、速さを変えても姿の並びは変わらない
	local total = 0
	for _, phase in phases do
		total += phase.seconds
	end
	local cycle = total + CYCLE_GAP
	local started = os.clock()
	local shown: { [Body]: number } = {}
	local connection: RBXScriptConnection? = nil
	connection = RunService.Heartbeat:Connect(function()
		if state.demoToken ~= token then
			if connection then
				connection:Disconnect()
			end
			return
		end
		local t = ((os.clock() - started) * playSpeed) % cycle
		local index, tau, resting = #phases, phases[#phases].seconds, true
		local sum = 0
		for i, phase in phases do
			if t < sum + phase.seconds then
				index, tau, resting = i, t - sum, false
				break
			end
			sum += phase.seconds
		end
		local phase = phases[index]
		local phaseItem = phase.item
		for _, body in bodies do
			if not body.model.Parent then
				continue
			end
			body.root.CFrame = rootAt(body, phase, tau, trajectory, landing)
			local previousIndex = shown[body]
			if previousIndex ~= index then
				shown[body] = index
				local previousItem = if previousIndex then phases[previousIndex].item else nil
				local fade = fadeBetween(previousItem, phaseItem) / playSpeed
				for trackItem, track in body.tracks do
					if trackItem ~= phaseItem and track.IsPlaying then
						track:Stop(fade)
					end
				end
				if phaseItem then
					if body.idle.IsPlaying then
						body.idle:Stop(fade)
					end
					body.tracks[phaseItem]:Play(fade, 1, 0)
				else
					body.idle:Play(fade, 1, playSpeed)
				end
				body.tagText = if body.label == "除去版" and phaseItem
					then `除去版 {modeOf[phaseItem]}`
					else body.label
			end
			if phaseItem then
				local track = body.tracks[phaseItem]
				track.TimePosition = clipPosition(phaseItem, tau, track)
			end
			placeTag(body)
		end
		local detail = if phaseItem
			then string.format(
				"%s の %.2f 秒",
				MeshyRig.GENIN[phaseItem].clip,
				clipPosition(phaseItem, tau, bodies[1].tracks[phaseItem])
			)
			else "Ninja の待機"
		stage.text.Text = string.format(
			"%s  %d/%d %s  %.2f / %.2f 秒\n%s・%s 倍%s",
			item,
			index,
			#phases,
			phase.name,
			tau,
			phase.seconds,
			detail,
			tostring(playSpeed),
			if resting then "・次の繰り返しの前" else ""
		)
	end)
	local moveText = if travel > 0
		then string.format(
			"根元の部品の間 %d スタッドのまま、左へ %.1f スタッド飛ぶ",
			HIKAKU_GAP,
			travel
		)
		else string.format("根元の部品の間 %d スタッド", HIKAKU_GAP)
	table.insert(
		lines,
		string.format(
			"- 並び: 出現地点の前 %d スタッドの床の上に、左に原本（橙）、右に除去版（青）。%s。薄い黄色の箱が根元の部品（当たり判定の位置）",
			-HIKAKU_Z,
			moveText
		)
	)
	for index, body in bodies do
		if farthest[index] > FRAME_REACH then
			table.insert(
				lines,
				string.format(
					"- 枠: %sの腰が根元の部品から最大 %.1f スタッド離れるので、%sの体はカメラの枠に入れず、名札を根元の部品の上に残す",
					body.label,
					farthest[index],
					body.label
				)
			)
		end
	end
	table.insert(
		lines,
		if target
			then `- {subject.Name} は比べる間、出現地点の後ろ {PARK_OFFSET.Z} スタッドに置く（MeshyRig.clear() で元の場所へ戻す）`
			else `- 合成した刃の骨は、出現地点の後ろ {PARK_OFFSET.Z} スタッドに組む（AnimationRigData に使うだけ）`
	)
	table.insert(
		lines,
		string.format(
			"- 見せる速さ: %s 倍（1 回り %.1f 秒）。測る値は止めた姿で測るので、速さによらない",
			tostring(playSpeed),
			cycle / playSpeed
		)
	)
	table.insert(
		lines,
		"左右の2体が同じ流れを繰り返す（止めるのは MeshyRig.clear()）。腰のずれは根元の部品（当たり判定の位置）からの離れ、床からは体の最も低い点"
	)
	addCamera(lines, lo, hi, SIDE_VIEW)
	return table.concat(lines, "\n")
end

-- 片づける。比べる体を消し、動かした取り込みのモデルを元の場所・縮尺・固定へ戻して止める
function MeshyRig.clear(): string
	state.demoToken += 1
	if state.sticks then
		state.sticks:Disconnect()
		state.sticks = nil
	end
	local found = workspace:FindFirstChild(FOLDER_NAME)
	if found then
		found:Destroy()
	end
	local restored = restoreHomes()
	if #restored > 0 then
		return `MeshyRigCheck を片づけ、{table.concat(restored, "・")} を元の場所に戻した`
	end
	return "MeshyRigCheck を片づけた"
end

return MeshyRig
