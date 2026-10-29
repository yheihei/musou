--!nocheck
--# selene: allow(global_usage)
-- #16・#139 で、musou のテストプレイの中に実FBX の刃とクリップを組み直す手順（2026-10-29）。コマンドバーか execute_luau で、
-- 区切りごとに打つ。テストプレイを止めれば消える（Edit とプレースは変えない）。データは fbx_data.luau の文字列で、
-- 打つ前に _G.JinModelData（model）と _G.ClipData.id004 など（クリップ）に、文字列で入れておく（サーバー）。
-- 刃の試作のクリップを一時 ID で流すだけ（3）なら、jin_bundle.luau がデータとこの手順をまとめた2本を作る。
--
-- 1. サーバー（#16 の比べ方だけ）: 刃を workspace.Jin に組む（取り込んだときと同じ縮尺 1/34・大きさ・骨）
-- 2. サーバー（#16 の比べ方だけ）: クリップを ServerStorage.RBX_ANIMSAVES["rig.rigged_character_fbx"] に置き、Jin.AnimSaves
--    から指す（MeshyRig の探し方）。MeshyRig（server/MeshyRig/init.luau のコメントを除いたもの。末尾で _G.MeshyRig に入れる）の
--    saves・map・fukuro を流す（README の「取り込んだ FBX で確かめる」の表の 1・2・4・5 行目）
-- 3. サーバーとクライアント: サーバーはクリップの文字列を ReplicatedStorage の StringValue に置き（shareClips）、
--    クリップを KeyframeSequenceProvider に登録して一時 ID を作り（registerClips）、窓口の SetMotion で骨の体の項目
--    （_G.JinTests。jin_bundle.luau が Motions.luau の MeshySources から作る）に一時 ID と区間を入れる（setTests）。
--    クライアントも同じクリップを登録する（registerOnClient。一時 ID は登録した側でしか読めない）。流すのはゲームの
--    MotionController で、区間・抜き方・切り替えは通常の行動と同じ（#139 の PM判断 2026-10-29 17:45）。
--    登録の一時 ID はクリップの中身で決まるので、サーバーとクライアントで同じになる（2026-10-29 の Studio で確かめた）。
--    窓口の差し替えは公開した ID（BoneBukishu・BoneOugi。2026-10-30）より先に流れ、テストプレイを止めれば差し替えも登録も消える
-- - 刃を操作キャラクターにするのは、ゲームの KaradaService（骨の体の型紙 assets/karada から組み、刃を選んだ人だけに出す。
--   c87b3ba）。ここで StarterPlayer.StarterCharacter を刃にする手順（makeStarter）は、全員を刃の体にするので外した

-- ===== 1・2（サーバー）=====
local function nums(s)
	local t = {}
	for _, v in string.split(s, ",") do
		table.insert(t, tonumber(v))
	end
	return t
end
local function cframeOf(t, k)
	k = k or 1
	return CFrame.new(t[1] * k, t[2] * k, t[3] * k, t[4], t[5], t[6], t[7])
end
local function buildJin()
	local lines = string.split(_G.JinModelData, "\n")
	local m = string.split(lines[1], "|")
	local scale = tonumber(m[2])
	local size = nums(m[5])
	local part = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromUri(m[3]))
	part.Name = "char1"
	part.TextureID = m[4]
	part.Anchored = true
	part.CanCollide = false
	local model = Instance.new("Model")
	model.Name = "Jin"
	part.Parent = model
	model.PrimaryPart = part
	-- 縮める前の大きさで組んでから ScaleTo で縮める（Model.Scale を取り込んだときと同じ 1/34 にする）
	part.Size = Vector3.new(size[1], size[2], size[3]) / scale
	part.CFrame = cframeOf(nums(m[6]))
	local bones = {}
	for i = 2, #lines do
		local b = string.split(lines[i], "|")
		local bone = Instance.new("Bone")
		bone.Name = b[2]
		bone.CFrame = cframeOf(nums(b[4]), 1 / scale)
		bone.Parent = if b[3] == "char1" then part else bones[b[3]]
		bones[b[2]] = bone
	end
	local controller = Instance.new("AnimationController")
	controller.Parent = model
	Instance.new("Animator").Parent = controller
	model.Parent = workspace
	model:ScaleTo(scale)
	return model
end

-- クリップの文字列から KeyframeSequence を作る。腰の移動は抜かない（抜くときは fbx_data.luau の clipText が書く前に抜く）
local function buildClip(text)
	local ls = string.split(text, "\n")
	local s = string.split(ls[1], "\t")
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = s[2]
	sequence.Loop = s[3] == "true"
	sequence.Priority = Enum.AnimationPriority[s[4]]
	local order, parentOf = {}, {}
	for _, entry in string.split(string.split(ls[2], "\t")[2], ";") do
		local p = string.split(entry, ":")
		table.insert(order, p[1])
		parentOf[p[1]] = p[2]
	end
	for i = 3, #ls do
		local k = string.split(ls[i], "\t")
		local keyframe = Instance.new("Keyframe")
		keyframe.Time = tonumber(k[2])
		local poses = {}
		for j, value in string.split(k[3], ";") do
			if value ~= "-" then
				local name = order[j]
				local t = nums(value)
				local pose = Instance.new("Pose")
				pose.Name = name
				pose.Weight = if name == "char1" then 0 else 1
				pose.CFrame = cframeOf(t)
				pose.Parent = if parentOf[name] == "" then keyframe else poses[parentOf[name]]
				poses[name] = pose
			end
		end
		keyframe.Parent = sequence
	end
	return sequence, s[5]
end

local function placeClips(model)
	local ServerStorage = game:GetService("ServerStorage")
	local saves = ServerStorage:FindFirstChild("RBX_ANIMSAVES") or Instance.new("Folder")
	saves.Name = "RBX_ANIMSAVES"
	saves.Parent = ServerStorage
	for _, text in _G.ClipData do
		local sequence, holderName = buildClip(text)
		local holder = saves:FindFirstChild(holderName) or Instance.new("ObjectValue")
		holder.Name = holderName
		holder.Value = model
		holder.Parent = saves
		sequence.Parent = holder
		local link = model:FindFirstChild("AnimSaves") or Instance.new("ObjectValue")
		link.Name = "AnimSaves"
		link.Value = holder
		link.Parent = model
	end
end

-- ===== 3（サーバーとクライアント）=====
-- クリップの文字列を、クライアントが読めるよう ReplicatedStorage の StringValue（KenshoClip_id004 など）に置く
local function shareClips()
	local rs = game:GetService("ReplicatedStorage")
	for name, text in _G.ClipData do
		local value = rs:FindFirstChild(`KenshoClip_{name}`) or Instance.new("StringValue")
		value.Name = `KenshoClip_{name}`
		value.Value = text
		value.Parent = rs
	end
end

-- クリップの文字列 texts（名前ごと）を登録し、名前ごとの一時 ID を返す。腰の移動は jin_bundle.luau が MeshyRig.stripRoot と
-- 同じ抜き方で抜いた文字列を渡すので、ここでは抜かない（名前の後ろの @all は抜き方の違う写しの印）
local function registerClips(texts)
	local provider = game:GetService("KeyframeSequenceProvider")
	local ids = {}
	for name, text in texts do
		ids[name] = provider:RegisterKeyframeSequence((buildClip(text)))
	end
	return ids
end

-- サーバー: 窓口の SetMotion で、骨の体の項目 tests（{ label, clip, from, to }。jin_bundle.luau が _G.JinTests に置く）に
-- 一時 ID ids と区間を入れる。窓口の返す文を並べて返す
local function setTests(ids, tests)
	local command = game:GetService("ServerStorage").DebugCommand
	local lines = {}
	for _, t in tests do
		table.insert(lines, command:Invoke("SetMotion", t.label, ids[t.clip], tostring(t.from), tostring(t.to), "Bone"))
	end
	return lines
end

-- クライアント: サーバーが ReplicatedStorage に置いたクリップ（KenshoClip_id004 など）を登録する。名前ごとの一時 ID と、
-- 窓口の差し替え（Motions の Attribute の Test）のうち、その一時 ID を使う項目の数を返す
local function registerOnClient()
	local rs = game:GetService("ReplicatedStorage")
	local texts = {}
	for _, value in rs:GetChildren() do
		local name = string.match(value.Name, "^KenshoClip_(.+)$")
		if name and value:IsA("StringValue") then
			texts[name] = value.Value
		end
	end
	local ids = registerClips(texts)
	local registered = {}
	for _, id in ids do
		registered[id] = true
	end
	local matched = 0
	local raw = rs.Shared.Motions:GetAttribute("Test")
	if type(raw) == "string" and raw ~= "" then
		for _, test in game:GetService("HttpService"):JSONDecode(raw) do
			if test.content and registered[test.content] then
				matched += 1
			end
		end
	end
	return ids, matched
end

return {
	buildJin = buildJin,
	placeClips = placeClips,
	shareClips = shareClips,
	registerClips = registerClips,
	setTests = setTests,
	registerOnClient = registerOnClient,
}
