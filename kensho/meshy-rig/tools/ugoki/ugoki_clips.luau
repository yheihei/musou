--!strict
-- 手で作ったクリップ（sekishusai.py・kanaoni.py の JSON）を、公開を待つ KeyframeSequence の rbxl にする（#141）。
-- Pose の直し方は glb_data.luau と同じ。公開はこの道具ではしない（kensho/meshy-rig/README.md の「刃の骨の体のクリップを公開する手順」）。
--
-- 使い方（リポジトリの直下で）:
--   python3 -I kensho/meshy-rig/tools/ugoki/sekishusai.py
--   python3 -I kensho/meshy-rig/tools/ugoki/kanaoni.py
--   lune run kensho/meshy-rig/tools/ugoki/ugoki_clips <出力.rbxl> [クリップの番号 ...]
-- 番号を渡すとその本だけを書く（直した本だけ公開し直すとき）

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
add("sekishusai", 1100, { J = 21, Guard = 22, GuardHit = 23, Kamae = 24, KamaeHashiri = 26, KamaeKuchu = 27 })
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
	local upper = item.name == "KamaeUe" or item.name == "KamaeKuchu"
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

local outPath = process.args[1]
assert(outPath, "引数は <出力.rbxl> [クリップの番号 ...]")
local only: { [number]: boolean }? = nil
if process.args[2] then
	local chosen: { [number]: boolean } = {}
	for index = 2, #process.args do
		chosen[tonumber(process.args[index]) :: number] = true
	end
	only = chosen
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
		sequence.Parent = folder
		print(sequence.Name, clip.length, clip.frames)
	end
end
fs.writeFile(outPath, roblox.serializePlace(game))
print(`{outPath} に {#folder:GetChildren()} 本を書いた`)
