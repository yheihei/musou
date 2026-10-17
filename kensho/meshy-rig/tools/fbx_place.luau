--!strict
-- #16 の検証用プレース（rbxl）から、取り込んだ実FBX のモデル（既定は Workspace.Jin）の骨と、クリップ編集で読み込んだ
-- クリップ（ServerStorage.RBX_ANIMSAVES の KeyframeSequence）を、Studio を使わずに読み出して比べる。
--
-- 使い方（リポジトリの直下で。rbxl は読むだけだが、元のプレースではなく写しを渡す）:
--   lune run kensho/meshy-rig/tools/fbx_place <rbxl> > fbx.json
--   lune run kensho/meshy-rig/tools/fbx_place <rbxl> <Jin.luau>
--   lune run kensho/meshy-rig/tools/fbx_place <rbxl> <motions のフォルダ>
--
-- - 1つ目は、骨（名前・親・Bone.CFrame・根元の部品から見た休息の姿勢）と、クリップごとの各 Keyframe の Pose（骨の名前ごとの
--   CFrame と Weight）、取り込みでできた InitialPoses、クリップに入っている AnimationRigData を JSON で出す。
--   CFrame は GetComponents の 12 個
-- - 2つ目は、glb_to_luau.py で刃の GLB から作った骨とクリップ（Jin.luau）と比べ、座標系・骨の対応・休息の姿勢・
--   Pose の回転・Pose の移動の単位の表を出す。クリップは名前の頭の idNNN で Jin.luau の鍵と組にする。
--   Pose の回転の詳しい表は --clip=idNNN のクリップ（既定は id004）
-- - 3つ目は、src/shared/Motions.luau の MeshySources の項目ごとに、クリップの FBX（idNNN.fbx）がフォルダにあるかと、
--   rbxl に取り込み済みかを、Issue ごとに出す
-- - --model=名前 でモデルを変えられる（既定は Jin）

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local CFrame = roblox.CFrame :: any

-- MeshyRig.JOINTS と同じ（HumanoidRigDescription の関節と、Meshy のリグの骨の名前）。並びは表の順
local JOINTS: { { string } } = {
	{ "Root", "Hips" },
	{ "Waist", "Spine02" },
	{ "Spine", "Spine01" },
	{ "Chest", "Spine" },
	{ "Neck", "neck" },
	{ "HeadBase", "Head" },
	{ "LeftClavicle", "LeftShoulder" },
	{ "LeftShoulder", "LeftArm" },
	{ "LeftElbow", "LeftForeArm" },
	{ "LeftWrist", "LeftHand" },
	{ "RightClavicle", "RightShoulder" },
	{ "RightShoulder", "RightArm" },
	{ "RightElbow", "RightForeArm" },
	{ "RightWrist", "RightHand" },
	{ "LeftHip", "LeftUpLeg" },
	{ "LeftKnee", "LeftLeg" },
	{ "LeftAnkle", "LeftFoot" },
	{ "LeftToeBase", "LeftToeBase" },
	{ "RightHip", "RightUpLeg" },
	{ "RightKnee", "RightLeg" },
	{ "RightAnkle", "RightFoot" },
	{ "RightToeBase", "RightToeBase" },
}

-- MeshyRig の SEGMENTS と同じ手足（関節から関節への向き）を、骨の名前で書いたもの
local SEGMENTS: { { string } } = {
	{ "胴", "Hips", "neck" },
	{ "左上腕", "LeftArm", "LeftForeArm" },
	{ "左前腕", "LeftForeArm", "LeftHand" },
	{ "右上腕", "RightArm", "RightForeArm" },
	{ "右前腕", "RightForeArm", "RightHand" },
	{ "左太もも", "LeftUpLeg", "LeftLeg" },
	{ "左すね", "LeftLeg", "LeftFoot" },
	{ "右太もも", "RightUpLeg", "RightLeg" },
	{ "右すね", "RightLeg", "RightFoot" },
}

-- 休息の姿勢と Pose の回転を比べる腕の骨
local ARM_BONES = {
	"LeftShoulder",
	"LeftArm",
	"LeftForeArm",
	"LeftHand",
	"RightShoulder",
	"RightArm",
	"RightForeArm",
	"RightHand",
}

-- MeshyRig.measure と同じく、クリップの長さの (i - 0.5) / SAMPLES の時刻で測る
local SAMPLES = 5
-- glTF の +Z（正面）を Roblox の -Z にする Y 軸まわりの 180 度（glb_to_luau.py が Hips に入れる回転）
local FLIP = CFrame.Angles(0, math.pi, 0)
-- FBX のコマ（30 コマ/秒）と GLB のコマの時刻のずれの候補
local FRAME = 1 / 30

type Bone = { name: string, parent: string, cframe: any, rest: any }
type Keyframe = { time: number, poses: { [string]: any }, weights: { [string]: number } }
type Clip = { name: string, holder: string, length: number, keyframes: { Keyframe }, rigData: any? }
type Place = {
	path: string,
	model: string,
	rootPart: any,
	scale: number,
	bones: { Bone },
	byName: { [string]: Bone },
	initialPoses: { [string]: any },
	clips: { Clip },
	findBone: (name: string) -> (boolean, string),
}
type Glb = { bones: { Bone }, byName: { [string]: Bone }, clips: { [string]: Clip } }
type Pair = { key: string, clip: Clip, glb: Clip, offset: number, best: number, other: number }

local function components(cf: any): { number }
	return { cf:GetComponents() }
end

local function fmt(value: number, digits: number?): string
	local text = string.format(`%.{digits or 2}f`, value)
	if string.sub(text, 1, 1) == "-" and tonumber(text) == 0 then
		text = string.sub(text, 2)
	end
	return text
end

local function vec(v: any): string
	return `({fmt(v.X)}, {fmt(v.Y)}, {fmt(v.Z)})`
end

local function row(cells: { string }): string
	return `| {table.concat(cells, " | ")} |`
end

local function head(lines: { string }, cells: { string })
	table.insert(lines, row(cells))
	table.insert(lines, row(table.create(#cells, "---")))
end

local function angleBetween(a: any, b: any): number
	return math.deg(math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1)))
end

-- 回転の角度（0〜180 度）と軸
local function axisAngle(cf: any): (any, number)
	local axis, angle = cf.Rotation:ToAxisAngle()
	local degrees = math.deg(angle) % 360
	if degrees > 180 then
		return -axis, 360 - degrees
	end
	return axis, degrees
end

local function rotationAngle(cf: any): number
	local _, angle = axisAngle(cf)
	return angle
end

-- 2つの向き a・b の、骨の向き（Y 軸）まわりの X 軸のねじれの差（度、0〜180）
local function twist(a: any, b: any): number
	local axis = (a.YVector + b.YVector).Unit
	local function flat(v: any): any
		return (v - axis * v:Dot(axis)).Unit
	end
	local xa, xb = flat(a.XVector), flat(b.XVector)
	return math.abs(math.deg(math.atan2(xa:Cross(xb):Dot(axis), xa:Dot(xb))))
end

-- GLB の Pose を、実FBX の骨の向き（骨から見た Y 軸まわりに 180 度ねじれている）に直したもの
local function aligned(glbPose: any): any
	return FLIP * glbPose.Rotation * FLIP:Inverse()
end

local function median(values: { number }): number
	local sorted = table.clone(values)
	table.sort(sorted)
	return sorted[math.max(1, math.ceil(#sorted / 2))]
end

local function range(values: { number }, digits: number): string
	local sorted = table.clone(values)
	table.sort(sorted)
	return `{fmt(sorted[1], digits)}〜{fmt(sorted[#sorted], digits)}`
end

local function clipKey(name: string): string?
	return string.match(name, "^(id%d+)")
end

-- ===== rbxl を読む =====

-- AnimationRigData の BinaryString（name・parent・label・preTransform）を読む。並びは骨ごとで、0 番は名前の無い根元
local function decodeRigData(rigData: any): any
	local function blob(name: string): buffer?
		local ok, value = pcall(function()
			return rigData[name]
		end)
		return if ok and type(value) == "string" then buffer.fromstring(value) else nil
	end
	local names, parents, labels, pre = blob("name"), blob("parent"), blob("label"), blob("preTransform")
	if not (names and parents and labels and pre) then
		return { name = rigData.Name }
	end
	local count = buffer.readu32(names, 4)
	local offset = 8 + 4 * count
	local rows = {}
	for index = 0, count - 1 do
		local length = buffer.readu32(names, 8 + 4 * index)
		local name = buffer.readstring(names, offset, length)
		offset += length
		local v = {}
		for k = 1, 12 do
			v[k] = buffer.readf32(pre, 8 + 48 * index + 4 * (k - 1))
		end
		table.insert(rows, {
			name = name,
			-- parent は親の番号 + 1（0 は親なし）
			parent = buffer.readu16(parents, 8 + 2 * index) - 1,
			label = buffer.readu32(labels, 8 + 4 * index),
			-- preTransform は回転の 9 個のあとに位置の 3 個
			preTransform = CFrame.new(v[10], v[11], v[12], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9]),
		})
	end
	return { name = rigData.Name, bones = rows }
end

local function readClip(sequence: any, holderName: string): Clip
	local keyframes: { Keyframe } = {}
	local rigData = nil
	for _, child in sequence:GetChildren() do
		if child:IsA("Keyframe") then
			local poses, weights = {}, {}
			for _, pose in child:GetDescendants() do
				if pose:IsA("Pose") and poses[pose.Name] == nil then
					poses[pose.Name] = pose.CFrame
					weights[pose.Name] = pose.Weight
				end
			end
			table.insert(keyframes, { time = child.Time, poses = poses, weights = weights })
		elseif child:IsA("AnimationRigData") then
			rigData = decodeRigData(child)
		end
	end
	table.sort(keyframes, function(a, b)
		return a.time < b.time
	end)
	return {
		name = sequence.Name,
		holder = holderName,
		length = if #keyframes > 0 then keyframes[#keyframes].time else 0,
		keyframes = keyframes,
		rigData = rigData,
	}
end

local function readPlace(path: string, modelName: string): Place
	local game = roblox.deserializePlace(fs.readFile(path)) :: any
	local model = game:GetService("Workspace"):FindFirstChild(modelName)
	assert(model and model:IsA("Model"), `Workspace に Model {modelName} が無い`)
	-- MeshyRig.rootPartOf と同じく、腰の骨（Hips）の祖先の最初の BasePart を根元の部品にする
	local hips = model:FindFirstChild("Hips", true)
	assert(hips and hips:IsA("Bone"), `{modelName} に骨 Hips が無い`)
	local rootPart = hips.Parent
	while rootPart and not rootPart:IsA("BasePart") do
		rootPart = rootPart.Parent
	end
	assert(rootPart, `{modelName} の骨の根元の部品が無い`)
	local ok, scale = pcall(function()
		return model.Scale
	end)

	-- 骨。親から順に、根元の部品から見た休息の姿勢（Bone.CFrame を親から掛けたもの）を付ける
	local bones: { Bone } = {}
	local byName: { [string]: Bone } = {}
	local function walk(parent: any, parentName: string, parentRest: any)
		for _, child in parent:GetChildren() do
			if child:IsA("Bone") then
				local bone = {
					name = child.Name,
					parent = parentName,
					cframe = child.CFrame,
					rest = parentRest * child.CFrame,
				}
				table.insert(bones, bone)
				byName[child.Name] = bone
				walk(child, child.Name, bone.rest)
			end
		end
	end
	walk(rootPart, "", CFrame.new())

	local initialPoses = {}
	local folder = model:FindFirstChild("InitialPoses")
	for _, value in if folder then folder:GetChildren() else {} do
		if value:IsA("CFrameValue") then
			initialPoses[value.Name] = value.Value
		end
	end

	-- クリップ編集の保存先。Value がモデルの ObjectValue（名前は取り込んだ FBX の名前のまま）か、モデルと同じ名前のもの
	local clips: { Clip } = {}
	local saves = game:GetService("ServerStorage"):FindFirstChild("RBX_ANIMSAVES")
	for _, holder in if saves then saves:GetChildren() else {} do
		local value = if holder:IsA("ObjectValue") then holder.Value else nil
		if (value and value:GetFullName() == model:GetFullName()) or holder.Name == modelName then
			for _, sequence in holder:GetChildren() do
				if sequence:IsA("KeyframeSequence") then
					table.insert(clips, readClip(sequence, holder.Name))
				end
			end
		end
	end
	table.sort(clips, function(a, b)
		return a.name < b.name
	end)

	-- MeshyRig.map の findBone と同じ探し方（名前で最初に見つかる子孫が Bone か）
	local function findBone(name: string): (boolean, string)
		local found = model:FindFirstChild(name, true)
		if not found then
			return false, "無い"
		end
		return found:IsA("Bone"), found.ClassName
	end

	return {
		path = path,
		model = modelName,
		rootPart = rootPart,
		scale = if ok and type(scale) == "number" then scale else 1,
		bones = bones,
		byName = byName,
		initialPoses = initialPoses,
		clips = clips,
		findBone = findBone,
	}
end

local function dumpJson(place: Place): string
	local root = place.rootPart
	local bones = {}
	for _, bone in place.bones do
		table.insert(bones, {
			name = bone.name,
			parent = bone.parent,
			cframe = components(bone.cframe),
			rest = components(bone.rest),
		})
	end
	local initialPoses = {}
	for name, cf in place.initialPoses do
		initialPoses[name] = components(cf)
	end
	local clips = {}
	for _, clip in place.clips do
		local keyframes = {}
		for _, keyframe in clip.keyframes do
			local poses = {}
			for name, cf in keyframe.poses do
				poses[name] = { cframe = components(cf), weight = keyframe.weights[name] }
			end
			table.insert(keyframes, { time = keyframe.time, poses = poses })
		end
		local rigData = nil
		if clip.rigData and clip.rigData.bones then
			local rows = {}
			for _, bone in clip.rigData.bones do
				table.insert(rows, {
					name = bone.name,
					parent = bone.parent,
					label = bone.label,
					preTransform = components(bone.preTransform),
				})
			end
			rigData = { name = clip.rigData.name, bones = rows }
		end
		table.insert(clips, {
			name = clip.name,
			holder = clip.holder,
			length = clip.length,
			keyframes = keyframes,
			rigData = rigData,
		})
	end
	local ok, initialSize = pcall(function()
		return { root.InitialSize.X, root.InitialSize.Y, root.InitialSize.Z }
	end)
	return serde.encode("json", {
		place = place.path,
		model = place.model,
		scale = place.scale,
		rootPart = {
			name = root.Name,
			className = root.ClassName,
			size = { root.Size.X, root.Size.Y, root.Size.Z },
			initialSize = if ok then initialSize else nil,
			cframe = components(root.CFrame),
		},
		bones = bones,
		initialPoses = initialPoses,
		clips = clips,
	}, false)
end

-- ===== GLB から作った骨とクリップ（glb_to_luau.py の出力）を読む =====

local function readGlb(path: string): Glb
	local data = luau.load(fs.readFile(path), { debugName = path })() :: any
	local bones: { Bone } = {}
	local byName: { [string]: Bone } = {}
	for _, r in data.bones do
		local cframe = CFrame.new(r[3], r[4], r[5], r[6], r[7], r[8], r[9])
		local parent = if r[2] == "" then CFrame.new() else byName[r[2]].rest
		local bone = { name = r[1], parent = r[2], cframe = cframe, rest = parent * cframe }
		table.insert(bones, bone)
		byName[bone.name] = bone
	end
	local clips: { [string]: Clip } = {}
	for key, clip in data.clips do
		local keyframes: { Keyframe } = {}
		for _, line in clip.frames do
			local values = string.split(line, ",")
			local poses = {}
			for index, boneName in clip.order do
				local base = 1 + (index - 1) * 7
				local function n(k: number): number
					return tonumber(values[base + k]) :: number
				end
				poses[boneName] = CFrame.new(n(1), n(2), n(3), n(4), n(5), n(6), n(7))
			end
			table.insert(keyframes, { time = tonumber(values[1]) :: number, poses = poses, weights = {} })
		end
		clips[key] = { name = clip.name, holder = "", length = clip.length, keyframes = keyframes }
	end
	return { bones = bones, byName = byName, clips = clips }
end

-- ===== 順運動学 =====

-- 時刻 t の Pose（キーフレームの間は線形。KeyframeSequence の Linear と同じ）
local function sampleAt(keyframes: { Keyframe }, t: number): { [string]: any }
	if t <= keyframes[1].time then
		return keyframes[1].poses
	end
	for index = 1, #keyframes - 1 do
		local a, b = keyframes[index], keyframes[index + 1]
		if t <= b.time then
			local alpha = (t - a.time) / (b.time - a.time)
			local poses = {}
			for name, cf in a.poses do
				local other = b.poses[name]
				poses[name] = if other then cf:Lerp(other, alpha) else cf
			end
			return poses
		end
	end
	return keyframes[#keyframes].poses
end

-- 骨のワールドの姿勢（根元の部品から見たもの）。Pose の移動に translationScale を掛けてから Bone.Transform にする
local function forward(bones: { Bone }, poses: { [string]: any }, translationScale: number): { [string]: any }
	local world = {}
	for _, bone in bones do
		local parent = if bone.parent == "" then CFrame.new() else world[bone.parent]
		local pose = poses[bone.name]
		local transform = if pose then CFrame.new(pose.Position * translationScale) * pose.Rotation else CFrame.new()
		world[bone.name] = parent * bone.cframe * transform
	end
	return world
end

type Segment = { dir: any, length: number }

local function segmentsOf(world: { [string]: any }): { [string]: Segment }
	local result = {}
	for _, segment in SEGMENTS do
		local v = world[segment[3]].Position - world[segment[2]].Position
		result[segment[1]] = { dir = v.Unit, length = v.Magnitude }
	end
	return result
end

local function sampleTimes(length: number): { number }
	local times = {}
	for index = 1, SAMPLES do
		table.insert(times, length * (index - 0.5) / SAMPLES)
	end
	return times
end

-- 実FBX のクリップの時刻 t が GLB のどの時刻にあたるか（0 か 1 コマのずれ）。腕の骨の Pose の回転の差が小さいほうを選ぶ
local function pairOf(key: string, clip: Clip, glbClip: Clip): Pair
	local means = {}
	for _, offset in { 0, FRAME } do
		local sum, count = 0, 0
		for _, keyframe in glbClip.keyframes do
			local t = keyframe.time - offset
			if t >= 0 and t <= clip.length then
				local poses = sampleAt(clip.keyframes, t)
				for _, name in ARM_BONES do
					local pose, glbPose = poses[name], keyframe.poses[name]
					if pose and glbPose then
						sum += rotationAngle(pose.Rotation:Inverse() * aligned(glbPose))
						count += 1
					end
				end
			end
		end
		table.insert(means, if count > 0 then sum / count else math.huge)
	end
	local offset = if means[2] < means[1] then FRAME else 0
	local best, other = math.min(means[1], means[2]), math.max(means[1], means[2])
	return { key = key, clip = clip, glb = glbClip, offset = offset, best = best, other = other }
end

-- GLB のコマごとに、同じ時刻の実FBX の Pose と組にして渡す
local function eachFrame(pair: Pair, callback: (t: number, poses: { [string]: any }, glbPoses: { [string]: any }) -> ())
	for _, keyframe in pair.glb.keyframes do
		local t = keyframe.time - pair.offset
		if t >= 0 and t <= pair.clip.length then
			callback(t, sampleAt(pair.clip.keyframes, t), keyframe.poses)
		end
	end
end

-- ===== 比べる =====

local function coordinateSection(lines: { string }, place: Place, glb: Glb, matched: { Pair })
	local s = place.scale
	local root = place.rootPart
	local ratios = {}
	for _, bone in place.bones do
		local other = glb.byName[bone.name]
		if other and bone.parent ~= "" and other.cframe.Position.Magnitude > 0.05 then
			table.insert(ratios, bone.cframe.Position.Magnitude / other.cframe.Position.Magnitude)
		end
	end
	local k = median(ratios)
	-- 比で縮めた GLB を Hips で重ねたときの骨の位置の食い違い（軸の入れ替えや左右の反転があれば大きくなる）
	local worst = 0
	local fbxHips, glbHips = place.byName.Hips.rest.Position, glb.byName.Hips.rest.Position
	for _, bone in place.bones do
		local other = glb.byName[bone.name]
		if other then
			local miss = ((bone.rest.Position - fbxHips) - (other.rest.Position - glbHips) * k).Magnitude
			worst = math.max(worst, miss)
		end
	end
	local function facing(byName: { [string]: Bone }): string
		return vec((byName.headfront.rest.Position - byName.Head.rest.Position).Unit)
	end
	local function left(byName: { [string]: Bone }): string
		return `{fmt(byName.LeftArm.rest.X, 3)}・{fmt(byName.LeftUpLeg.rest.X, 3)}`
	end
	local ok, initialSize = pcall(function()
		return root.InitialSize
	end)
	table.insert(lines, "## 座標系")
	table.insert(lines, "")
	head(lines, { "項目", "実FBX（rbxl）", "GLB（Jin.luau）" })
	table.insert(
		lines,
		row({
			"縮尺",
			`Model.Scale {fmt(s, 5)}（1/{fmt(1 / s, 1)}）。{root.Name} の高さ {if ok
				then fmt(initialSize.Y, 1)
				else "?"} → {fmt(root.Size.Y)}`,
			"背丈（head_end）を 5 スタッドにした",
		})
	)
	table.insert(
		lines,
		row({
			"骨の長さの比（実FBX / GLB、親からの位置）",
			`{range(ratios, 4)}（中央 {fmt(k, 4)}）`,
			"1",
		})
	)
	table.insert(
		lines,
		row({
			"Hips から見た骨の位置の食い違い（GLB を比で縮めて重ねる）",
			`最大 {fmt(worst, 4)} スタッド`,
			"-",
		})
	)
	table.insert(lines, row({ "正面（Head → headfront の向き）", facing(place.byName), facing(glb.byName) }))
	table.insert(
		lines,
		row({ "左（LeftArm・LeftUpLeg の休息の位置の X）", left(place.byName), left(glb.byName) })
	)
	for _, name in { "Armature_Original", "Armature_Composited", `{root.Name}_Original` } do
		local cf = place.initialPoses[name]
		if cf then
			local axis, angle = axisAngle(cf)
			table.insert(lines, row({ `InitialPoses の {name}`, `{fmt(angle, 1)} 度、軸 {vec(axis)}`, "-" }))
		end
	end
	-- 休息の姿勢の回転の差。GLB に骨から見た Y 軸まわりの 180 度を掛けたものと同じなら、骨の向きは同じで、ねじれだけが違う
	local restDiffs, flipDiffs = {}, {}
	for _, bone in place.bones do
		local other = glb.byName[bone.name]
		if other then
			table.insert(restDiffs, rotationAngle(other.rest.Rotation:Inverse() * bone.rest.Rotation))
			table.insert(flipDiffs, rotationAngle((other.rest.Rotation * FLIP):Inverse() * bone.rest.Rotation))
		end
	end
	table.insert(
		lines,
		row({
			`休息の姿勢の回転の差（全 {#restDiffs} 骨）`,
			`{range(restDiffs, 1)} 度。GLB に骨から見た Y 軸まわり 180 度を掛けると {range(
				flipDiffs,
				2
			)} 度`,
			"-",
		})
	)
	for _, pair in matched do
		local units = {}
		eachFrame(pair, function(_t, poses, glbPoses)
			local hipsPose = glbPoses.Hips
			if poses.Hips and hipsPose and hipsPose.Position.Magnitude > 0.05 then
				table.insert(units, poses.Hips.Position.Magnitude / hipsPose.Position.Magnitude)
			end
		end)
		-- 取り込んだときの単位（縮める前）のままなら、骨の長さの比 / Scale 倍になる
		table.insert(
			lines,
			row({
				`Pose の Hips の移動の大きさの比（{pair.key}、実FBX / GLB）`,
				`中央 {fmt(median(units))} 倍（縮める前の単位なら 骨の長さの比 / Scale = {fmt(k / s)}）`,
				"スタッド",
			})
		)
	end
	for _, pair in matched do
		table.insert(
			lines,
			row({
				`時刻（{pair.key}）`,
				`{#pair.clip.keyframes} コマ、0〜{fmt(pair.clip.length, 3)} 秒。GLB の t + {fmt(pair.offset, 4)} 秒と合う（腕の Pose の回転の差の平均 {fmt(
					pair.best
				)} 度、もう一方は {fmt(pair.other, 1)} 度）`,
				`{#pair.glb.keyframes} コマ（10 コマ/秒）`,
			})
		)
	end
	for _, clip in place.clips do
		local rows = clip.rigData and clip.rigData.bones
		if rows then
			local worstPre = 0
			local labeled = {}
			for _, bone in rows do
				local own = place.byName[bone.name]
				if own then
					worstPre = math.max(worstPre, (bone.preTransform.Position - own.cframe.Position).Magnitude)
				end
				if bone.label ~= 0 then
					table.insert(labeled, `{bone.name}={bone.label}`)
				end
			end
			table.insert(
				lines,
				row({
					`クリップの AnimationRigData（{clip.rigData.name}）`,
					`preTransform と Bone.CFrame の位置の差 最大 {fmt(worstPre, 5)}（縮めた後のスタッド）。label は {table.concat(
						labeled,
						"・"
					)}`,
					"-",
				})
			)
			break
		end
	end
end

local function jointSection(lines: { string }, place: Place, glb: Glb)
	table.insert(lines, "## 骨の対応（MeshyRig.JOINTS）")
	table.insert(lines, "")
	head(lines, {
		"関節",
		"骨",
		"実FBX（MeshyRig.map の探し方）",
		"実FBX の親",
		"実FBX の X",
		"GLB の親",
		"GLB の X",
		"左右",
	})
	local mismatches = 0
	for _, joint in JOINTS do
		local boneName = joint[2]
		local isBone, className = place.findBone(boneName)
		local fbx, other = place.byName[boneName], glb.byName[boneName]
		local side = if string.match(joint[1], "^Left") then -1 elseif string.match(joint[1], "^Right") then 1 else 0
		local verdict = "中央"
		if side ~= 0 then
			local ok = fbx ~= nil and other ~= nil and fbx.rest.X * side > 0 and other.rest.X * side > 0
			verdict = if ok then "正しい" else "取り違え"
			mismatches += if ok then 0 else 1
		end
		table.insert(
			lines,
			row({
				joint[1],
				boneName,
				if isBone then "Bone" else className,
				if fbx then fbx.parent else "-",
				if fbx then fmt(fbx.rest.X, 3) else "-",
				if other then other.parent else "-",
				if other then fmt(other.rest.X, 3) else "-",
				verdict,
			})
		)
	end
	table.insert(lines, "")
	table.insert(lines, `左右の取り違え {mismatches} 件（正面が -Z なので、体の左は -X）`)
end

local function restSection(lines: { string }, place: Place, glb: Glb)
	table.insert(lines, "## 休息の姿勢（腕と手の骨。根元の部品から見たワールドの向き）")
	table.insert(lines, "")
	head(lines, {
		"骨",
		"骨の向き（実FBX、Y 軸）",
		"骨の向き（GLB）",
		"向きの差",
		"ねじれの差（Y 軸まわり）",
		"回転の差（GLB⁻¹・実FBX、骨から見た軸）",
	})
	for _, name in ARM_BONES do
		local fbx, other = place.byName[name], glb.byName[name]
		if fbx and other then
			local axis, angle = axisAngle(other.rest.Rotation:Inverse() * fbx.rest.Rotation)
			table.insert(
				lines,
				row({
					name,
					vec(fbx.rest.YVector),
					vec(other.rest.YVector),
					`{fmt(angleBetween(fbx.rest.YVector, other.rest.YVector))} 度`,
					`{fmt(twist(other.rest, fbx.rest), 1)} 度`,
					`{fmt(angle, 1)} 度、{vec(axis)}`,
				})
			)
		end
	end
end

local function rotationSection(lines: { string }, place: Place, glb: Glb, pair: Pair)
	local s = place.scale
	table.insert(
		lines,
		`## {pair.key} の Pose の回転（実FBX の t と GLB の t + {fmt(pair.offset, 4)} 秒。GLB のコマごと）`
	)
	table.insert(lines, "")
	head(lines, {
		"骨",
		"実FBX の Pose の回転",
		"GLB の回転",
		"差（そのまま）",
		"差（GLB のねじれをそろえた後）",
		"ワールドの骨の向きの差",
		"ワールドのねじれの差",
	})
	for _, name in ARM_BONES do
		local fbxAngles, glbAngles, direct, alignedDiffs, directions, twists = {}, {}, {}, {}, {}, {}
		eachFrame(pair, function(_t, poses, glbPoses)
			local pose, glbPose = poses[name], glbPoses[name]
			if pose and glbPose then
				table.insert(fbxAngles, rotationAngle(pose))
				table.insert(glbAngles, rotationAngle(glbPose))
				table.insert(direct, rotationAngle(pose.Rotation:Inverse() * glbPose.Rotation))
				table.insert(alignedDiffs, rotationAngle(pose.Rotation:Inverse() * aligned(glbPose)))
				local fbxWorld = forward(place.bones, poses, s)[name]
				local glbWorld = forward(glb.bones, glbPoses, 1)[name]
				table.insert(directions, angleBetween(fbxWorld.YVector, glbWorld.YVector))
				table.insert(twists, twist(glbWorld, fbxWorld))
			end
		end)
		table.insert(
			lines,
			row({
				name,
				`{range(fbxAngles, 0)} 度`,
				`{range(glbAngles, 0)} 度`,
				`{range(direct, 0)} 度`,
				`{range(alignedDiffs, 2)} 度`,
				`{range(directions, 2)} 度`,
				`{range(twists, 1)} 度`,
			})
		)
	end
	table.insert(lines, "")
	table.insert(
		lines,
		"前腕（GLB のコマのうち、MeshyRig.measure の5つの時刻にいちばん近いもの。時刻は実FBX の t）"
	)
	table.insert(lines, "")
	head(lines, {
		"骨",
		"時刻",
		"実FBX の Pose の回転",
		"GLB の回転",
		"差（ねじれをそろえた後）",
		"ワールドの骨の向き（実FBX）",
		"ワールドの骨の向きの差",
	})
	for _, name in { "LeftForeArm", "RightForeArm" } do
		for _, target in sampleTimes(pair.clip.length) do
			local nearest = pair.glb.keyframes[1]
			for _, keyframe in pair.glb.keyframes do
				if math.abs(keyframe.time - pair.offset - target) < math.abs(nearest.time - pair.offset - target) then
					nearest = keyframe
				end
			end
			local t = nearest.time - pair.offset
			local poses = sampleAt(pair.clip.keyframes, t)
			local pose, glbPose = poses[name], nearest.poses[name]
			local fbxWorld = forward(place.bones, poses, s)[name]
			local glbWorld = forward(glb.bones, nearest.poses, 1)[name]
			table.insert(
				lines,
				row({
					name,
					fmt(t, 3),
					`{fmt(rotationAngle(pose), 1)} 度`,
					`{fmt(rotationAngle(glbPose), 1)} 度`,
					`{fmt(rotationAngle(pose.Rotation:Inverse() * aligned(glbPose)))} 度`,
					vec(fbxWorld.YVector),
					`{fmt(angleBetween(fbxWorld.YVector, glbWorld.YVector))} 度`,
				})
			)
		end
	end
end

-- Pose の移動に Scale を掛けた骨（a）と掛けない骨（b）で、MeshyRig.measure と同じ手足の向きと長さを比べる
local function unitSection(lines: { string }, place: Place, glb: Glb, clip: Clip, pair: Pair?)
	local s = place.scale
	local restSegments = segmentsOf(forward(place.bones, {}, 1))
	local stats: { [string]: { sum: number, max: number, a: number, b: number } } = {}
	local firstA: { [string]: Segment }?, firstB: { [string]: Segment }? = nil, nil
	local movedA, movedB, hipsA, hipsB = 0, 0, 0, 0
	local restHips = place.byName.Hips.rest.Position
	for _, t in sampleTimes(clip.length) do
		local poses = sampleAt(clip.keyframes, t)
		local worldA, worldB = forward(place.bones, poses, s), forward(place.bones, poses, 1)
		local a, b = segmentsOf(worldA), segmentsOf(worldB)
		local fa, fb = firstA or a, firstB or b
		firstA, firstB = fa, fb
		hipsA = math.max(hipsA, (worldA.Hips.Position - restHips).Magnitude)
		hipsB = math.max(hipsB, (worldB.Hips.Position - restHips).Magnitude)
		for _, segment in SEGMENTS do
			local name = segment[1]
			local diff = angleBetween(a[name].dir, b[name].dir)
			local stat = stats[name] or { sum = 0, max = 0, a = a[name].length, b = b[name].length }
			stat.sum += diff
			stat.max = math.max(stat.max, diff)
			stats[name] = stat
			movedA = math.max(movedA, angleBetween(fa[name].dir, a[name].dir))
			movedB = math.max(movedB, angleBetween(fb[name].dir, b[name].dir))
		end
	end
	-- (a) と GLB は、GLB のコマの時刻で比べる
	local glbDiffs: { [string]: { number } } = {}
	if pair then
		eachFrame(pair, function(_t, poses, glbPoses)
			local a = segmentsOf(forward(place.bones, poses, s))
			local g = segmentsOf(forward(glb.bones, glbPoses, 1))
			for _, segment in SEGMENTS do
				local list = glbDiffs[segment[1]] or {}
				table.insert(list, angleBetween(a[segment[1]].dir, g[segment[1]].dir))
				glbDiffs[segment[1]] = list
			end
		end)
	end
	table.insert(lines, `### {clip.name}（{fmt(clip.length)} 秒）`)
	table.insert(lines, "")
	table.insert(
		lines,
		`- 手足の動きの最大（1つ目の時刻から）は (a) {fmt(movedA, 0)} 度、(b) {fmt(movedB, 0)} 度`
	)
	table.insert(
		lines,
		`- 腰（Hips）の休息の位置からの離れの最大は (a) {fmt(hipsA)}、(b) {fmt(hipsB)} スタッド`
	)
	table.insert(lines, "")
	head(lines, {
		"手足",
		"休息の長さ",
		"子の骨の Pose の移動（骨の向き、縮める前の単位）",
		"(a) の長さ",
		"(b) の長さ",
		"(a) と (b) の向きの差 平均/最大",
		"(a) と GLB の向きの差 平均/最大",
	})
	local firstPoses = clip.keyframes[1].poses
	for _, segment in SEGMENTS do
		local name = segment[1]
		local stat = stats[name]
		-- 子の骨の Pose の移動を、親から見た向きに直して、親から子への向きの成分にする（胴は骨が4本なので出さない）
		local child = place.byName[segment[3]]
		local along = "-"
		if child.parent == segment[2] and firstPoses[child.name] then
			local moved = child.cframe.Rotation * firstPoses[child.name].Position
			along = fmt(moved:Dot(child.cframe.Position.Unit), 4)
		end
		local diffs = glbDiffs[name]
		local glbText = "-"
		if diffs then
			local sum = 0
			for _, value in diffs do
				sum += value
			end
			glbText = `{fmt(sum / #diffs)}/{fmt(math.max(table.unpack(diffs)))} 度（{#diffs} コマ）`
		end
		table.insert(
			lines,
			row({
				name,
				fmt(restSegments[name].length, 3),
				along,
				fmt(stat.a, 3),
				fmt(stat.b, 3),
				`{fmt(stat.sum / SAMPLES, 0)}/{fmt(stat.max, 0)} 度`,
				glbText,
			})
		)
	end
end

local function compare(place: Place, glb: Glb, detailKey: string): string
	local matched: { Pair } = {}
	local pairOfClip: { [Clip]: Pair } = {}
	for _, clip in place.clips do
		local key = clipKey(clip.name)
		local glbClip = key and glb.clips[key]
		if key and glbClip and #clip.keyframes > 1 then
			local pair = pairOf(key, clip, glbClip)
			table.insert(matched, pair)
			pairOfClip[clip] = pair
		end
	end
	local lines = { `# 実FBX（{place.model}）と GLB の比較`, "" }
	coordinateSection(lines, place, glb, matched)
	table.insert(lines, "")
	jointSection(lines, place, glb)
	table.insert(lines, "")
	restSection(lines, place, glb)
	for _, pair in matched do
		if pair.key == detailKey then
			table.insert(lines, "")
			rotationSection(lines, place, glb, pair)
		end
	end
	table.insert(lines, "")
	table.insert(lines, "## Pose の移動の単位と手足の向き（MeshyRig.measure と同じ5つの時刻）")
	table.insert(lines, "")
	table.insert(
		lines,
		`(a) は Pose の移動に Model.Scale（{fmt(place.scale, 5)}）を掛けて骨に当てたもの。(b) は掛けずにスタッドとして当てたもの`
	)
	table.insert(
		lines,
		"Bone.CFrame と AnimationRigData の preTransform は縮めた後のスタッド。Pose の移動は縮める前の単位"
	)
	for _, clip in place.clips do
		if #clip.keyframes > 1 then
			table.insert(lines, "")
			unitSection(lines, place, glb, clip, pairOfClip[clip])
		end
	end
	return table.concat(lines, "\n")
end

-- ===== MeshySources の取り込み状況 =====

local function status(place: Place, folder: string): string
	local Motions = require("../../../src/shared/Motions") :: any
	local sources = Motions.MeshySources
	local imported: { [string]: boolean } = {}
	for _, clip in place.clips do
		local key = clipKey(clip.name)
		if key and #clip.keyframes > 1 then
			imported[key] = true
		end
	end
	local function bukishu(set: string, label: string, attack: boolean): { { any } }
		local section = sources.Bukishu[set]
		local items = {}
		if attack then
			for step, source in section.Attack do
				table.insert(items, { `{label} {step}段目`, source })
			end
			for step, source in section.ChargeKogeki do
				table.insert(items, { `{label} C{step}`, source })
			end
			table.insert(items, { `{label} JumpAttack`, section.JumpAttack })
		else
			for _, name in { "Guard", "GuardHit", "KinkyuKaihi", "Flinch", "Down", "GetUp" } do
				table.insert(items, { `{label} {name}`, section[name] })
			end
		end
		return items
	end
	local function named(label: string, section: any, names: { string }): { { any } }
		local items = {}
		for _, name in names do
			table.insert(items, { `{label} {name}`, section[name] })
		end
		return items
	end
	local function join(a: { { any } }, b: { { any } }): { { any } }
		local all = table.clone(a)
		table.move(b, 1, #b, #all + 1, all)
		return all
	end
	local issues = {
		{ "#67 手裏剣の攻撃", bukishu("Shuriken", "手裏剣", true) },
		{ "#68 刀の攻撃", bukishu("Katana", "刀", true) },
		{
			"#120 手裏剣の防御・被弾・奥義",
			join(bukishu("Shuriken", "手裏剣", false), named("奥義", sources.Ougi, { "Katon", "PoisonShuriken" })),
		},
		{
			"#121 刀の防御・被弾・奥義",
			join(bukishu("Katana", "刀", false), named("奥義", sources.Ougi, { "MutoDori", "Kinton" })),
		},
		{
			"#88 下忍",
			named("下忍", sources.Genin, { "Attack", "Flinch", "Knockback", "Launch", "Down", "GetUp" }),
		},
	}
	local lines = {
		`# MeshySources の取り込み状況（FBX は {folder}、取り込みは {place.path} の {place.model}）`,
	}
	local all: { [string]: boolean } = {}
	for _, issue in issues do
		table.insert(lines, "")
		table.insert(lines, `## {issue[1]}`)
		table.insert(lines, "")
		head(lines, { "項目", "クリップ", "区間（秒）", "FBX", "rbxl に取り込み済み" })
		local seen: { [string]: boolean } = {}
		local clips, withFbx, done = 0, 0, 0
		for _, entry in issue[2] do
			local source = entry[2]
			local key = string.format("id%03d", source.clip)
			local hasFbx = fs.isFile(`{folder}/{key}.fbx`)
			all[key] = true
			if not seen[key] then
				seen[key] = true
				clips += 1
				withFbx += if hasFbx then 1 else 0
				done += if imported[key] then 1 else 0
			end
			table.insert(
				lines,
				row({
					entry[1],
					key,
					`{fmt(source.from, 3)}〜{fmt(source.to, 3)}`,
					if hasFbx then "ある" else "無い",
					if imported[key] then "済み" else "まだ",
				})
			)
		end
		table.insert(lines, "")
		table.insert(
			lines,
			`項目 {#issue[2]}、クリップ {clips} 本（FBX あり {withFbx}、取り込み済み {done}）`
		)
	end
	local keys = {}
	for key in all do
		table.insert(keys, key)
	end
	table.sort(keys)
	local missing, waiting = {}, {}
	for _, key in keys do
		if not fs.isFile(`{folder}/{key}.fbx`) then
			table.insert(missing, key)
		elseif not imported[key] then
			table.insert(waiting, key)
		end
	end
	table.insert(lines, "")
	table.insert(lines, `全体はクリップ {#keys} 本`)
	table.insert(lines, `- FBX はあるが取り込んでいない {#waiting} 本（{table.concat(waiting, "・")}）`)
	table.insert(
		lines,
		`- FBX も無い {#missing} 本{if #missing > 0 then `（{table.concat(missing, "・")}）` else ""}`
	)
	return table.concat(lines, "\n")
end

-- ===== 入口 =====

local placePath: string? = nil
local second: string? = nil
local modelName = "Jin"
local detailKey = "id004"
for _, arg in process.args do
	local option, value = string.match(arg, "^%-%-(%w+)=(.+)$")
	if option == "model" then
		modelName = value
	elseif option == "clip" then
		detailKey = value
	elseif placePath == nil then
		placePath = arg
	else
		second = arg
	end
end
if placePath == nil then
	print(
		"使い方: lune run kensho/meshy-rig/tools/fbx_place <rbxl> [<Jin.luau> | <motions のフォルダ>] [--model=名前] [--clip=idNNN]"
	)
	process.exit(1)
end
local place = readPlace(placePath :: string, modelName)
if second == nil then
	print(dumpJson(place))
elseif fs.isDir(second :: string) then
	print(status(place, second :: string))
else
	print(compare(place, readGlb(second :: string), detailKey))
end
