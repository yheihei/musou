--!strict
-- 手で作ったクリップ（sekishusai.py・kanaoni.py の JSON）を、公開を待つ KeyframeSequence の rbxl にする（#141）。
-- Pose の直し方は glb_data.luau と同じ。公開はこの道具ではしない（kensho/meshy-rig/README.md の「刃の骨の体のクリップを公開する手順」）。
--
-- 使い方（リポジトリの直下で）:
--   python3 -I kensho/meshy-rig/tools/ugoki/sekishusai.py
--   python3 -I kensho/meshy-rig/tools/ugoki/kanaoni.py
--   lune run kensho/meshy-rig/tools/ugoki/ugoki_clips <出力.rbxl> [--mei=名前の頭] [クリップの番号 ...]
-- 番号を渡すとその本だけを書く（直した本だけ公開し直すとき）。--mei を渡すと名前を「<頭>_<技>」にする（数字の並びは Roblox の
-- 文字の検閲で # に伏せられることがあり、同じ名前の公開も避ける）

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local GlbData = require("../glb_data")

local CFrame = roblox.CFrame :: any
local Enum = roblox.Enum :: any
local Instance = roblox.Instance :: any
local Vector3 = roblox.Vector3 :: any

local HOME = process.env.HOME
local FOLDER = "KoukaiMachi"
local FLIP = CFrame.new(0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1)
local ROOT_BONE = "Hips"
local ROOT_PART = "char1"
local ARMATURE = "Armature"
-- 走る間の構えは腰から下を入れない（走りに重ねる）
local LOWER = {
	LeftUpLeg = true,
	LeftLeg = true,
	LeftFoot = true,
	LeftToeBase = true,
	RightUpLeg = true,
	RightLeg = true,
	RightFoot = true,
	RightToeBase = true,
}

-- クリップの番号（Motions.luau の ugoki と KamaeClips）と、JSON の名前
local NAMES = { "A1", "A2", "A3", "A4", "A5", "A6" }
local CHARGES = { "C1", "C2", "C3", "C4", "C5", "C6" }

-- 石舟斎の走る間の構え（クリップ 1126）。刃と同じ Ninja の走りに、右腕と右手だけを重ねて刀を後ろへ流す（1本の姿のくり返し）。
-- 値は Pose の回転（x, y, z, w）。2026-11-01 のテストプレイで、走っている間の右の肩の骨の向きの平均から、腕の向き
-- (0.45, -0.25, 0.86)、前腕の向き (0.35, -0.45, 0.82)、切っ先の向き (0.28, 0.12, 0.95)（根元から見た右・上・後ろ）で計算した
local HASHIRI_CLIP = 1126
local HASHIRI = {
	{ "RightArm", { 0.1197, 0, -0.45914, 0.88026 } },
	{ "RightForeArm", { -0.04654, 0.65977, -0.19545, 0.72411 } },
	{ "RightHand", { 0.10404, 0.49832, -0.22731, 0.83017 } },
}
local HASHIRI_PARENTS = { "Hips", "Spine02", "Spine01", "Spine", "RightShoulder" }

type Item = { chara: string, name: string, clip: number }

local items: { Item } = {}
local function add(chara: string, base: number, others: { [string]: number })
	for index, name in NAMES do
		table.insert(items, { chara = chara, name = name, clip = base + index })
	end
	for index, name in CHARGES do
		table.insert(items, { chara = chara, name = name, clip = base + 10 + index })
	end
	for name, offset in others do
		table.insert(items, { chara = chara, name = name, clip = base + offset })
	end
end
add("sekishusai", 1100, { J = 21, Guard = 22, GuardHit = 23, Kamae = 24 })
add("kanaoni", 1200, { J = 21, Guard = 22, GuardHit = 23, GC = 24, Kamae = 25, KamaeUe = 26 })
table.sort(items, function(a, b)
	return a.clip < b.clip
end)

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

local function build(rig: GlbData.Rig, item: Item, clip: any): any
	local stance = string.sub(item.name, 1, 5) == "Kamae"
	local upper = item.name == "KamaeUe"
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = string.format("Ugoki_%d_%s_%s", item.clip, item.chara, item.name)
	sequence.Loop = stance
	sequence.Priority = if stance then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Action
	sequence.AuthoredHipHeight = 2

	local function addBone(parent: any, name: string, frame: number)
		local track = clip.tracks[name]
		if not track or (upper and LOWER[name]) then
			return
		end
		local rest = rig.rest[name]
		local q = track[frame]
		local rotation = FLIP * rest.inverse * CFrame.new(0, 0, 0, q[1], q[2], q[3], q[4]) * FLIP
		local position = CFrame.new()
		if name == ROOT_BONE and not upper then
			local h = clip.hips[frame]
			local moved = Vector3.new(h[1] - rest.t[1], h[2] - rest.t[2], h[3] - rest.t[3])
			position = CFrame.new(FLIP:VectorToWorldSpace(rest.inverse:VectorToWorldSpace(moved)))
		end
		local pose = addPose(parent, name, position * rotation, 1)
		for _, child in rig.children[name] do
			addBone(pose, child, frame)
		end
	end

	for frame = 1, clip.frames do
		local keyframe = Instance.new("Keyframe")
		keyframe.Name = if frame == clip.frames then "End" else "Keyframe"
		keyframe.Time = (frame - 1) / clip.fps
		addBone(addPose(keyframe, ROOT_PART, CFrame.new(), 0), ROOT_BONE, frame)
		addPose(keyframe, ARMATURE, CFrame.new(), 1)
		keyframe.Parent = sequence
	end
	return sequence
end

local function buildHashiri(name: string): any
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = name
	sequence.Loop = true
	sequence.Priority = Enum.AnimationPriority.Movement
	sequence.AuthoredHipHeight = 2
	for _, time in { 0, 1 } do
		local keyframe = Instance.new("Keyframe")
		keyframe.Name = if time == 1 then "End" else "Keyframe"
		keyframe.Time = time
		-- 親の骨は重み 0 で、Ninja の走りのまま
		local pose = addPose(keyframe, ROOT_PART, CFrame.new(), 0)
		for _, parent in HASHIRI_PARENTS do
			pose = addPose(pose, parent, CFrame.new(), 0)
		end
		for _, entry in HASHIRI do
			local q = entry[2] :: { number }
			pose = addPose(pose, entry[1] :: string, CFrame.new(0, 0, 0, q[1], q[2], q[3], q[4]), 1)
		end
		addPose(keyframe, ARMATURE, CFrame.new(), 1)
		keyframe.Parent = sequence
	end
	return sequence
end

local outPath = process.args[1]
assert(outPath, "引数は <出力.rbxl> [--mei=名前の頭] [クリップの番号 ...]")
local only: { [number]: boolean }? = nil
local mei: string? = nil
for index = 2, #process.args do
	local arg = process.args[index]
	local head = string.match(arg, "^%-%-mei=(.+)$")
	if head then
		mei = head
	else
		local chosen = only or {}
		chosen[tonumber(arg) :: number] = true
		only = chosen
	end
end

local game = Instance.new("DataModel")
local folder = Instance.new("Folder")
folder.Name = FOLDER
folder.Parent = game:GetService("ServerStorage")

local rigs: { [string]: GlbData.Rig } = {}
local data: { [string]: any } = {}
for _, item in items do
	if not only or only[item.clip] then
		if not rigs[item.chara] then
			rigs[item.chara] = GlbData.readRig(`{HOME}/musou-work/characters/{item.chara}/rig.rigged_character_glb.glb`)
			data[item.chara] =
				serde.decode("json", fs.readFile(`{HOME}/musou-work/motions/ugoki/{item.chara}.json`)).clips
		end
		local clip = assert(data[item.chara][item.name], `{item.chara} の {item.name} が無い`)
		local sequence = build(rigs[item.chara], item, clip)
		if mei then
			sequence.Name = `{mei}_{item.name}`
		end
		sequence.Parent = folder
		print(sequence.Name, clip.length, clip.frames)
	end
end
if not only or only[HASHIRI_CLIP] then
	local sequence = buildHashiri(if mei then `{mei}_KamaeHashiri` else `Ugoki_{HASHIRI_CLIP}_sekishusai_KamaeHashiri`)
	sequence.Parent = folder
	print(sequence.Name, 1, 2)
end
fs.writeFile(outPath, roblox.serializePlace(game))
print(`{outPath} に {#folder:GetChildren()} 本を書いた`)
