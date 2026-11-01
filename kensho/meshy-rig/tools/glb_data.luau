--!strict
-- #68・#121 の Meshy のクリップの GLB から、クリップ編集で読み込んだときと同じ KeyframeSequence を Lune で組む（2026-11-01）。
-- glb_clips.luau が使う。GLB の読み方は glb_to_luau.py と同じ。
--
-- クリップ編集のクリップとの対応（取り込み済みの 23 本と比べて確かめた。README の「GLB からクリップを組む」）
-- - FBX の骨は、GLB の骨を骨から見た Y 軸まわりに 180 度ねじった向き（FLIP）
-- - Pose の回転は FLIP *（休息の回転の逆 * クリップの回転）* FLIP。休息は、リグの GLB のノードの値
-- - Pose の移動は FLIP * 休息の回転の逆 *（クリップの移動 - 休息の移動）。単位は GLB のノードのまま（取り込みの縮尺を掛ける前。背丈 170）
-- - GLB は 1/30 秒からのコマで、クリップ編集のクリップは同じコマを 0 秒から並べる（最後の時刻が GLB より 1/30 秒早い）
-- - Keyframe の下は Pose の char1（Weight 0）とその下の骨の階層、Pose の Armature（Weight 1）。char1 と Armature は移動も回転も無し
-- - 末尾の Keyframe の名前は End。Loop は false、Priority は Action、AuthoredHipHeight は 2

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local FbxData = require("./fbx_data")

local CFrame = roblox.CFrame :: any
local Enum = roblox.Enum :: any
local Instance = roblox.Instance :: any
local Vector3 = roblox.Vector3 :: any

local GlbData = {}

local FPS = 30
local ROOT_BONE = "Hips"
local ROOT_PART = "char1"
local ARMATURE = "Armature"
-- 骨から見た Y 軸まわりの 180 度
local FLIP = CFrame.new(0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1)
-- GLB の scale のトラックは Pose に写せない。1 からこれ以上ずれていれば止める
local SCALE_LIMIT = 1e-3

type Glb = { json: any, data: buffer, bin: number }
export type Rig =
	{ rest: { [string]: { cframe: any, inverse: any, t: { number } } }, children: { [string]: { string } } }

local function read(path: string): Glb
	local data = buffer.fromstring(fs.readFile(path))
	assert(buffer.readstring(data, 0, 4) == "glTF", `{path} は GLB ではない`)
	local length, offset = buffer.readu32(data, 8), 12
	local json, bin = nil, nil
	while offset < length do
		local size, kind = buffer.readu32(data, offset), buffer.readstring(data, offset + 4, 4)
		if kind == "JSON" then
			json = serde.decode("json", buffer.readstring(data, offset + 8, size))
		elseif kind == "BIN\0" then
			bin = offset + 8
		end
		offset += 8 + size
	end
	assert(json and bin, `{path} に JSON か BIN の塊が無い`)
	return { json = json, data = data, bin = bin :: number }
end

local COMPONENTS = { SCALAR = 1, VEC3 = 3, VEC4 = 4 }

-- accessor（0 番から）の値を、コマごとの数の並びにする
local function accessor(glb: Glb, index: number): { { number } }
	local a = glb.json.accessors[index + 1]
	assert(a.componentType == 5126, "float32 以外の accessor は扱わない")
	local view = glb.json.bufferViews[a.bufferView + 1]
	local n = COMPONENTS[a.type]
	local base = glb.bin + (view.byteOffset or 0) + (a.byteOffset or 0)
	local stride = view.byteStride or 4 * n
	local values = table.create(a.count)
	for i = 0, a.count - 1 do
		local row = table.create(n)
		for k = 0, n - 1 do
			row[k + 1] = buffer.readf32(glb.data, base + i * stride + 4 * k)
		end
		values[i + 1] = row
	end
	return values
end

local function rotationOf(q: { number }): any
	local length = math.sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
	return CFrame.new(0, 0, 0, q[1] / length, q[2] / length, q[3] / length, q[4] / length)
end

-- リグの GLB（rig.rigged_character_glb.glb）の休息の姿勢と骨の階層。クリップの GLB のノードの値はクリップごとに違うので使わない
function GlbData.readRig(path: string): Rig
	local glb = read(path)
	local nodes = glb.json.nodes
	local rest, children = {}, {}
	for _, joint in glb.json.skins[1].joints do
		local node = nodes[joint + 1]
		local rotation = rotationOf(node.rotation or { 0, 0, 0, 1 })
		rest[node.name] = { cframe = rotation, inverse = rotation:Inverse(), t = node.translation or { 0, 0, 0 } }
		local names = {}
		for _, child in node.children or {} do
			table.insert(names, nodes[child + 1].name)
		end
		children[node.name] = names
	end
	assert(rest[ROOT_BONE], `{path} に骨 {ROOT_BONE} が無い`)
	return { rest = rest, children = children }
end

-- クリップの GLB から、クリップ編集で読み込んだのと同じ形の KeyframeSequence を組む（腰の移動は抜かない）。
-- 名前は取り込みと同じ「id097_Armature|Armature|Left_Slash|baselayer」。label はアニメーションの名前の2つ目（Left_Slash）。
-- rigData（AnimationRigData）を渡すと、その写しを子に入れる（公開する写しの形）
function GlbData.build(rig: Rig, path: string, clip: number, rigData: any?): (any, string)
	local glb = read(path)
	local anim = glb.json.animations[1]
	local label = string.split(anim.name, "|")[2]
	assert(label, `{path} のアニメーションの名前 {anim.name} の形が違う`)

	local tracks: { [string]: any } = {}
	local frames = 0
	for _, channel in anim.channels do
		local name = glb.json.nodes[channel.target.node + 1].name
		local sampler = anim.samplers[channel.sampler + 1]
		assert((sampler.interpolation or "LINEAR") == "LINEAR", `{path} の {name} の補間が LINEAR でない`)
		local times = accessor(glb, sampler.input)
		frames = if frames == 0 then #times else frames
		assert(#times == frames, `{path} の {name} のコマの数が {#times}（ほかは {frames}）`)
		for i, row in times do
			assert(math.abs(row[1] - i / FPS) < 1e-4, `{path} の {name} の {i} コマ目の時刻が {row[1]}`)
		end
		local values = accessor(glb, sampler.output)
		if channel.target.path == "scale" then
			for _, row in values do
				for _, value in row do
					assert(math.abs(value - 1) < SCALE_LIMIT, `{path} の {name} に大きさの変化がある`)
				end
			end
		else
			local track = tracks[name] or {}
			track[channel.target.path] = values
			tracks[name] = track
		end
	end

	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = string.format("id%03d_Armature|%s", clip, anim.name)
	sequence.Loop = false
	sequence.Priority = Enum.AnimationPriority.Action
	sequence.AuthoredHipHeight = 2

	local function addPose(parent: any, name: string, cframe: any, weight: number): any
		local pose = Instance.new("Pose")
		pose.Name = name
		pose.CFrame = cframe
		pose.Weight = weight
		pose.EasingStyle = Enum.PoseEasingStyle.Linear
		pose.EasingDirection = Enum.PoseEasingDirection.In
		pose.Parent = parent
		return pose
	end

	local function addBone(parent: any, name: string, frame: number)
		local track = tracks[name]
		if not track then
			-- head_end・headfront にはトラックが無く、クリップ編集のクリップにも Pose が無い
			return
		end
		local rest = rig.rest[name]
		assert(rest and track.translation and track.rotation, `{path} の骨 {name} の値が足りない`)
		local t = track.translation[frame]
		local moved = Vector3.new(t[1] - rest.t[1], t[2] - rest.t[2], t[3] - rest.t[3])
		local position = FLIP:VectorToWorldSpace(rest.inverse:VectorToWorldSpace(moved))
		local rotation = FLIP * rest.inverse * rotationOf(track.rotation[frame]) * FLIP
		local pose = addPose(parent, name, CFrame.new(position) * rotation, 1)
		for _, child in rig.children[name] do
			addBone(pose, child, frame)
		end
	end

	for frame = 1, frames do
		local keyframe = Instance.new("Keyframe")
		keyframe.Name = if frame == frames then "End" else "Keyframe"
		keyframe.Time = (frame - 1) / FPS
		addBone(addPose(keyframe, ROOT_PART, CFrame.new(), 0), ROOT_BONE, frame)
		addPose(keyframe, ARMATURE, CFrame.new(), 1)
		keyframe.Parent = sequence
	end
	if rigData then
		rigData:Clone().Parent = sequence
	end
	return sequence, label
end

-- sequence の写しの腰の移動を mode（xz か all）のとおり抜く（MeshyRig.stripRoot と同じ抜き方。元は変えない）
function GlbData.stripped(sequence: any, mode: string, rest: any): any
	local copy = sequence:Clone()
	for _, pose in copy:GetDescendants() do
		if pose:IsA("Pose") and pose.Name == ROOT_BONE then
			pose.CFrame = FbxData.stripHips(pose.CFrame, mode, rest)
		end
	end
	return copy
end

return GlbData
