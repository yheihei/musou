--!strict
-- #68 刀セット（と毒手裏剣・無刀取り・金遁）の骨の体のクリップを、Studio のクリップ編集を通さずに Meshy の GLB から組む（2026-11-01）。
-- 組むものは刃の骨の体へ公開した 20 本（ServerStorage.JinKokai）と同じ形で、残るのは公開だけになる。公開はこの道具ではしない。
--
-- 使い方（リポジトリの直下で。<rbxl> は meshy-rig-torikomi.rbxl の写しで、読むだけ。<刃> は ~/musou-work/characters/jin）:
--   lune run kensho/meshy-rig/tools/glb_clips kuraberu <rbxl> <刃>
--   lune run kensho/meshy-rig/tools/glb_clips build <rbxl> <刃> <出力.rbxl> [--overwrite]
--   lune run kensho/meshy-rig/tools/glb_clips bundle <rbxl> <刃> <出力のフォルダ>
--
-- - kuraberu は答え合わせ。写しの RBX_ANIMSAVES の 23 本と JinKokai の 20 本を、同じクリップの GLB から組んだものと比べた表を出す
-- - build は公開を待つクリップの rbxl を書く（ServerStorage.KoukaiMachi。名前は Jin_Bone_idNNN_<クリップの名前>、丸ごと 30 コマ/秒）。
--   腰の移動は Motions.luau の項目の strip のとおり抜く。同じクリップの項目で strip が2つあれば2本にする（xz でないほうの名前の
--   後ろに _all）。すでにあるファイルは --overwrite が無ければ上書きしない。写しから使うのは Hips の休息の向きと
--   AnimationRigData だけ。書いた後に読み直して組んだものと比べる
-- - bundle はテストプレイで一時 ID を試す本を書く（jin_bundle.luau と同じ形で、項目は刀セットと3つの奥義。打ち方は
--   README の「GLB からクリップを組む」）。公開済みの id240・id003 を使う項目も、ID が 0 の間は流れないので GLB から組んで入れる

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local ClipBundle = require("./clip_bundle")
local FbxData = require("./fbx_data")
local GlbData = require("./glb_data")
local Motions = require("../../../src/shared/Motions") :: any

local Instance = roblox.Instance :: any

-- 公開を待つクリップ。刀セットとほかの奥義のクリップのうち、刃の骨の体の写しを公開していないもの
local KOUKAI_MACHI = { 97, 99, 105, 4, 242, 221, 102, 91, 241, 128, 149, 148, 157, 178, 189, 202, 125 }
local FOLDER = "KoukaiMachi"
-- 刃の骨の体の写し（AnimationRigData の取り元）
local TEMPLATE = "Jin_Bone_id219_Right_Hand_Sword_Slash"
-- 取り込みの縮尺（背丈 170 を 5 スタッドに）
local STUD = 5 / 170
-- 公開の後の毒手裏剣の項目
local POISON_SHURIKEN = { clip = 91, from = 1.5, to = 4.9, strip = "xz" }

local command, placePath, jinDir = process.args[1], process.args[2], process.args[3]
assert(command and placePath and jinDir, "引数は kuraberu|build|bundle <rbxl> <刃のフォルダ> ...")

local game = roblox.deserializePlace(fs.readFile(placePath)) :: any
local rig = GlbData.readRig(`{jinDir}/rig.rigged_character_glb.glb`)
local hipsRest = FbxData.hipsRest(game, "Jin")

local function glbPath(clip: number): string
	return string.format("%s/motions/id%03d.glb", jinDir, clip)
end

-- 刀セットと、刃の火遁のほかの奥義の項目。毒手裏剣は Motions.luau で公開済みの id397 を暫定で流している（#141）ので、公開を待つ
-- id91 の区間（Motions.luau のコメントの「公開の後」）に置き換える
local function katanaSlots(): { any }
	local slots = Motions.meshySlots("Katana")
	for _, slot in Motions.meshySlots("Ougi") do
		if slot.item == "PoisonShuriken" then
			slot.source = POISON_SHURIKEN
		end
		if slot.item ~= "Katon" then
			table.insert(slots, slot)
		end
	end
	return slots
end

-- 刃の手裏剣セットと火遁の項目（公開した 20 本）
local function jinSlots(): { any }
	local slots = Motions.meshySlots("Shuriken")
	for _, slot in Motions.meshySlots("Ougi") do
		if slot.item == "Katon" then
			table.insert(slots, slot)
		end
	end
	return slots
end

local function fmt(value: number, digits: number): string
	return string.format(`%.{digits}f`, value)
end

local function row(cells: { string }): string
	return `| {table.concat(cells, " | ")} |`
end

local function head(cells: { string })
	print(row(cells))
	print(row(table.create(#cells, "---")))
end

-- 回転の差（度）。acos は小さい角で丸めに負けるので atan2 で出す
local function rotationDiff(a: any, b: any): number
	local _, _, _, m00, m01, m02, m10, m11, m12, m20, m21, m22 = (a.Rotation:Inverse() * b.Rotation):GetComponents()
	local x, y, z = m21 - m12, m02 - m20, m10 - m01
	return math.deg(math.atan2(math.sqrt(x * x + y * y + z * z) / 2, (m00 + m11 + m22 - 1) / 2))
end

local function keyframesOf(sequence: any): { any }
	local keyframes = {}
	for _, child in sequence:GetChildren() do
		if child:IsA("Keyframe") then
			table.insert(keyframes, child)
		end
	end
	table.sort(keyframes, function(a, b)
		return a.Time < b.Time
	end)
	return keyframes
end

local function posesOf(keyframe: any): { [string]: any }
	local poses = {}
	for _, pose in keyframe:GetDescendants() do
		if pose:IsA("Pose") then
			poses[pose.Name] = pose
		end
	end
	return poses
end

-- Keyframe の下の Pose の階層と、重みと補間を1行にする
local function shapeOf(parent: any): string
	local parts = {}
	for _, child in parent:GetChildren() do
		if child:IsA("Pose") then
			table.insert(
				parts,
				`{child.Name}[{child.Weight},{child.EasingStyle.Name},{child.EasingDirection.Name}]({shapeOf(child)})`
			)
		end
	end
	table.sort(parts)
	return table.concat(parts, ",")
end

-- 骨ごとの差（全コマ）
type BoneDiff = { rotMax: number, rotSum: number, count: number, moveMax: number }
type Diff = {
	frames: number,
	bones: { [string]: BoneDiff },
	boneCount: number,
	rotMax: number,
	rotMean: number,
	worstBone: string,
	hipsMax: number,
	moveMax: number,
	timeMax: number,
	-- 形の違い。無ければ空
	shape: { string },
}

local function compare(built: any, other: any): Diff
	local shape = {}
	for _, property in { "Loop", "AuthoredHipHeight" } do
		if built[property] ~= other[property] then
			table.insert(shape, `{property} {built[property]} と {other[property]}`)
		end
	end
	if built.Priority ~= other.Priority then
		table.insert(shape, "Priority")
	end
	local builtRig, otherRig =
		built:FindFirstChildOfClass("AnimationRigData"), other:FindFirstChildOfClass("AnimationRigData")
	if (builtRig and builtRig.Name) ~= (otherRig and otherRig.Name) then
		table.insert(shape, "AnimationRigData")
	end
	local a, b = keyframesOf(built), keyframesOf(other)
	if #a ~= #b then
		table.insert(shape, `コマの数 {#a} と {#b}`)
	end
	local bones: { [string]: BoneDiff } = {}
	local timeMax = 0
	for index = 1, math.min(#a, #b) do
		local x, y = a[index], b[index]
		timeMax = math.max(timeMax, math.abs(x.Time - y.Time))
		if x.Name ~= y.Name then
			table.insert(shape, `{index} コマ目の名前 {x.Name} と {y.Name}`)
		end
		if shapeOf(x) ~= shapeOf(y) then
			table.insert(shape, `{index} コマ目の Pose の階層`)
		end
		local others = posesOf(y)
		for name, pose in posesOf(x) do
			local counterpart = others[name]
			if counterpart then
				local diff = bones[name] or { rotMax = 0, rotSum = 0, count = 0, moveMax = 0 }
				local angle = rotationDiff(pose.CFrame, counterpart.CFrame)
				diff.rotMax = math.max(diff.rotMax, angle)
				diff.rotSum += angle
				diff.count += 1
				diff.moveMax = math.max(diff.moveMax, (pose.CFrame.Position - counterpart.CFrame.Position).Magnitude)
				bones[name] = diff
			end
		end
	end
	local rotMax, rotSum, count, moveMax, worstBone, boneCount = 0, 0, 0, 0, "", 0
	for name, diff in bones do
		if name ~= "char1" and name ~= "Armature" then
			boneCount += 1
			rotSum += diff.rotSum
			count += diff.count
			if diff.rotMax > rotMax then
				rotMax, worstBone = diff.rotMax, name
			end
			if name ~= "Hips" then
				moveMax = math.max(moveMax, diff.moveMax)
			end
		end
	end
	return {
		frames = #a,
		bones = bones,
		boneCount = boneCount,
		rotMax = rotMax,
		rotMean = if count > 0 then rotSum / count else 0,
		worstBone = worstBone,
		hipsMax = if bones.Hips then bones.Hips.moveMax else math.huge,
		moveMax = moveMax,
		timeMax = timeMax,
		shape = shape,
	}
end

local function templateRigData(): any
	local folder = game:GetService("ServerStorage"):FindFirstChild("JinKokai")
	local sequence = folder and folder:FindFirstChild(TEMPLATE)
	local rigData = sequence and sequence:FindFirstChildOfClass("AnimationRigData")
	assert(rigData, `写しの ServerStorage.JinKokai.{TEMPLATE} に AnimationRigData が無い`)
	return rigData
end

local function kuraberu()
	local rigData = templateRigData()
	local saves = game:GetService("ServerStorage").RBX_ANIMSAVES:GetChildren()[1]
	local totals: { [string]: BoneDiff } = {}
	local worst: { rotMax: number, hipsMax: number, moveMax: number } = { rotMax = 0, hipsMax = 0, moveMax = 0 }
	local failures = 0

	local function addRow(label: string, against: string, built: any, other: any)
		local diff = compare(built, other)
		print(row({
			label,
			against,
			tostring(diff.frames),
			tostring(diff.boneCount),
			fmt(diff.rotMax, 3),
			fmt(diff.rotMean, 4),
			diff.worstBone,
			`{fmt(diff.hipsMax, 4)}（{fmt(diff.hipsMax * STUD, 5)}）`,
			`{fmt(diff.moveMax, 4)}（{fmt(diff.moveMax * STUD, 5)}）`,
			fmt(diff.timeMax, 6),
			if #diff.shape == 0 then "同じ" else table.concat(diff.shape, "・"),
		}))
		if #diff.shape > 0 then
			failures += 1
		end
		worst.rotMax = math.max(worst.rotMax, diff.rotMax)
		worst.hipsMax = math.max(worst.hipsMax, diff.hipsMax)
		worst.moveMax = math.max(worst.moveMax, diff.moveMax)
		for name, bone in diff.bones do
			local total = totals[name] or { rotMax = 0, rotSum = 0, count = 0, moveMax = 0 }
			total.rotMax = math.max(total.rotMax, bone.rotMax)
			total.rotSum += bone.rotSum
			total.count += bone.count
			total.moveMax = math.max(total.moveMax, bone.moveMax)
			totals[name] = total
		end
	end

	print(
		"クリップごとの差（移動の差は GLB から組んだものと相手の Pose の移動の差。括弧の中はスタッド）"
	)
	print("")
	head({
		"クリップ",
		"相手",
		"コマ",
		"骨",
		"回転の差の最大（度）",
		"平均（度）",
		"最大の骨",
		"腰の移動の差の最大",
		"ほかの骨の移動の差の最大",
		"時刻の差",
		"形",
	})

	-- 写しのクリップ（クリップ編集で読み込んだ元）
	local jinStrips = {}
	for _, slot in jinSlots() do
		jinStrips[slot.source.clip] = slot.source.strip
	end
	local builtByClip, published = {}, {}
	local saved: { { clip: number, sequence: any } } = {}
	for _, sequence in saves:GetChildren() do
		local id = string.match(sequence.Name, "^id(%d+)_")
		if sequence:IsA("KeyframeSequence") and id then
			table.insert(saved, { clip = tonumber(id) :: number, sequence = sequence })
		end
	end
	table.sort(saved, function(a, b)
		return a.clip < b.clip
	end)
	for _, entry in saved do
		local built = GlbData.build(rig, glbPath(entry.clip), entry.clip, rigData)
		builtByClip[entry.clip] = built
		addRow(string.format("id%03d", entry.clip), "RBX_ANIMSAVES（元）", built, entry.sequence)
	end

	-- 公開した写し（腰を抜いたもの）
	local kokai = game:GetService("ServerStorage").JinKokai:GetChildren()
	table.sort(kokai, function(a, b)
		return a.Name < b.Name
	end)
	for _, sequence in kokai do
		local clip = tonumber(string.match(sequence.Name, "^Jin_Bone_id(%d+)_")) :: number
		local strip = jinStrips[clip]
		assert(strip, `{sequence.Name} の抜き方が Motions.luau に無い`)
		published[clip] = true
		local built = GlbData.stripped(builtByClip[clip], strip, hipsRest)
		addRow(string.format("id%03d", clip), `JinKokai（{strip}）`, built, sequence)
	end

	-- 公開していない、公開を待つクリップは、元を同じように抜いたものと比べる
	for _, entry in saved do
		if table.find(KOUKAI_MACHI, entry.clip) and not published[entry.clip] then
			local built = GlbData.stripped(builtByClip[entry.clip], "xz", hipsRest)
			local other = GlbData.stripped(entry.sequence, "xz", hipsRest)
			addRow(string.format("id%03d", entry.clip), "元を xz で抜いたもの", built, other)
		end
	end

	print("")
	print("骨ごとの差（上の全行）")
	print("")
	head({ "骨", "回転の差の最大（度）", "平均（度）", "移動の差の最大" })
	local names = {}
	for name in totals do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local total = totals[name]
		print(row({
			name,
			fmt(total.rotMax, 3),
			fmt(total.rotSum / total.count, 4),
			`{fmt(total.moveMax, 4)}（{fmt(total.moveMax * STUD, 5)}）`,
		}))
	end
	print("")
	print(
		`全体の最大: 回転 {fmt(worst.rotMax, 3)} 度、腰の移動 {fmt(worst.hipsMax, 4)}（{fmt(
			worst.hipsMax * STUD,
			5
		)} スタッド）、`
			.. `ほかの骨の移動 {fmt(worst.moveMax, 4)}（{fmt(worst.moveMax * STUD, 5)} スタッド）。形の違う行 {failures}`
	)
	if failures > 0 then
		process.exit(1)
	end
end

-- 公開を待つクリップの名前と抜き方と、項目の名前
local function koukaiList(): { any }
	local list = {}
	local slots = katanaSlots()
	for _, clip in KOUKAI_MACHI do
		local strips, labels = {}, {}
		for _, slot in slots do
			if slot.source.clip == clip then
				local strip = slot.source.strip
				if not labels[strip] then
					labels[strip] = {}
					table.insert(strips, strip)
				end
				table.insert(labels[strip], Motions.meshySlotLabel(slot))
			end
		end
		assert(#strips > 0, `id{clip} を使う項目が Motions.luau に無い`)
		table.sort(strips, function(a, b)
			return if a == "xz" then b ~= "xz" else b ~= "xz" and a < b
		end)
		local info = Motions.MeshyClips[clip]
		assert(info, `id{clip} が MeshyClips に無い`)
		for _, strip in strips do
			local name = string.format("Jin_Bone_id%03d_%s", clip, info.name)
			table.insert(list, {
				clip = clip,
				label = info.name,
				length = info.length,
				strip = strip,
				name = if strip ~= "xz" and #strips > 1 then `{name}_{strip}` else name,
				items = labels[strip],
			})
		end
	end
	-- 一覧に無いクリップの項目は、公開した写しで同じ抜き方のものが要る
	local publishedIds = {}
	for _, slot in jinSlots() do
		if slot.boneId and slot.boneId ~= 0 then
			publishedIds[`{slot.source.clip}@{slot.source.strip}`] = slot.boneId
		end
	end
	for _, slot in slots do
		if not table.find(KOUKAI_MACHI, slot.source.clip) then
			local id = publishedIds[`{slot.source.clip}@{slot.source.strip}`]
			assert(
				id,
				`{Motions.meshySlotLabel(slot)} の id{slot.source.clip} が公開も一覧への追加もされていない`
			)
			print(`{Motions.meshySlotLabel(slot)} は公開済みの id{slot.source.clip} の写し {id} を使う`)
		end
	end
	return list
end

local function build(outPath: string, overwrite: boolean)
	assert(overwrite or not fs.isFile(outPath), `{outPath} がすでにある（作り直すときは --overwrite）`)
	local rigData = templateRigData()
	local list = koukaiList()
	print("")
	local out = Instance.new("DataModel")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = out:GetService("ServerStorage")
	local built = {}
	for _, entry in list do
		local raw, label = GlbData.build(rig, glbPath(entry.clip), entry.clip, rigData)
		assert(
			label == entry.label,
			`id{entry.clip} の GLB の名前 {label} が MeshyClips の {entry.label} と違う`
		)
		local sequence = GlbData.stripped(raw, entry.strip, hipsRest)
		sequence.Name = entry.name
		sequence.Parent = folder
		built[entry.name] = sequence
	end
	fs.writeFile(outPath, roblox.serializePlace(out))

	-- 書いたファイルを読み直して、組んだものと比べる
	local again = roblox.deserializePlace(fs.readFile(outPath)) :: any
	local readBack = again:GetService("ServerStorage"):FindFirstChild(FOLDER):GetChildren()
	assert(#readBack == #list, `読み直すと {#readBack} 本（{#list} 本のはず）`)
	local rotMax, moveMax = 0, 0
	head({ "名前", "抜き方", "コマ", "長さ（最後のコマ）", "MeshyClips の長さ", "項目" })
	for _, entry in list do
		local sequence = again:GetService("ServerStorage"):FindFirstChild(FOLDER):FindFirstChild(entry.name)
		assert(sequence, `読み直すと {entry.name} が無い`)
		local diff = compare(built[entry.name], sequence)
		assert(#diff.shape == 0, `{entry.name} を読み直すと形が違う: {table.concat(diff.shape, "・")}`)
		rotMax, moveMax = math.max(rotMax, diff.rotMax), math.max(moveMax, diff.hipsMax, diff.moveMax)
		local keyframes = keyframesOf(sequence)
		assert(
			math.abs(#keyframes / 30 - entry.length) < 0.02,
			`{entry.name} のコマ {#keyframes} が MeshyClips の長さ {entry.length} と合わない`
		)
		print(row({
			entry.name,
			entry.strip,
			tostring(#keyframes),
			fmt(keyframes[#keyframes].Time, 3),
			fmt(entry.length, 3),
			table.concat(entry.items, "・"),
		}))
	end
	print("")
	print(
		`{outPath} を書いた（ServerStorage.{FOLDER} に {#list} 本、{#fs.readFile(outPath)} バイト）。`
			.. `読み直しの差は回転 {fmt(rotMax, 4)} 度・移動 {fmt(moveMax, 5)}`
	)
end

local function bundle(outDir: string)
	local slots = katanaSlots()
	-- clipText が読む入れ物。GLB から組んだクリップだけを置く（腰の移動は clipText が抜く）
	local holderGame = Instance.new("DataModel")
	local saves = Instance.new("Model")
	saves.Name = "RBX_ANIMSAVES"
	saves.Parent = holderGame:GetService("ServerStorage")
	local holder = Instance.new("ObjectValue")
	holder.Name = "rig.rigged_character_fbx"
	holder.Parent = saves
	local done = {}
	for _, slot in slots do
		local clip = slot.source.clip
		if not done[clip] then
			done[clip] = true
			GlbData.build(rig, glbPath(clip), clip).Parent = holder
		end
	end
	ClipBundle.write({
		game = holderGame,
		hipsRest = hipsRest,
		slots = slots,
		outDir = outDir,
		prefix = "katana",
		madeBy = "glb_clips.luau が作った（#68）",
		karadaCheck = table.concat({
			'local karada = game:GetService("ServerStorage"):FindFirstChild("Karada")',
			'for _, name in { "Sekishusai", "KanaOni", "Torika" } do',
			"\tif not (karada and karada:FindFirstChild(name)) then",
			"\t\twarn(`ServerStorage.Karada.{name}（骨の体の型紙）が無い。main を同期したプレースで打つ（骨の体で出ず、差し替えは流れない）`)",
			"\tend",
			"end",
		}, "\n"),
	})
end

if command == "kuraberu" then
	kuraberu()
elseif command == "build" then
	local outPath = process.args[4]
	assert(outPath, "引数は build <rbxl> <刃のフォルダ> <出力.rbxl> [--overwrite]")
	build(outPath, process.args[5] == "--overwrite")
elseif command == "bundle" then
	local outDir = process.args[4]
	assert(outDir, "引数は bundle <rbxl> <刃のフォルダ> <出力のフォルダ>")
	bundle(outDir)
else
	error(`{command} は kuraberu・build・bundle のどれでもない`)
end
