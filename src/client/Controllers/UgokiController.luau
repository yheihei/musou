--!strict
-- 人物ごとの動き（#194。伊賀2 の咲耶・狐白・岩爺・令・結・餡音・紫苑）を、骨の体の骨の Transform に書く。動きの表と読み方は
-- ReplicatedStorage.Shared.Ugoki（公開したアニメーションの ID は使わない）。判定と命中はサーバーだけが決め、ここは見た目だけ。
--
-- - 上忍の個体（workspace.JoninKotai の子）と付いてくる人物（workspace.Tsuiju の子）の Attribute（Ugoki.MEI・AT。サーバーが
--   型と攻撃の始めに書く）を見張り、サーバーの時刻から動きの秒を出して、物理を進める前（PreSimulation。Animator が Transform を
--   書いた後）に 22 本の骨へ書く。Transform は複製されないので、全員の画面でここが書く
-- - 型の動きは全身に書く。付いてくる人物の攻撃は、歩いている間は上半身にだけ書く（足は下で流れている走りのまま）
-- - 構え（Ugoki.KAMAE）は合図なしで、立って止まっていて、行動のモーションが流れていない間だけくり返す（止まっている速さと
--   行動の重みの境は Config.luau の Taiki 節と同じ）
-- - のけぞり・ダウンなどの反応のモーション（優先度が Action 以上）が流れている間は、何も書かずに譲る
-- - 確かめる用に、自分の画面の workspace.UgokiKiroku の Attribute に、動きを書き始めた回数を「<キャラクター ID>_<動き>」で書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Config = require(ReplicatedStorage.Shared.Config)
local Karada = require(ReplicatedStorage.Shared.Karada)
local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)
local Ugoki = require(ReplicatedStorage.Shared.Ugoki)

local UgokiController = {}

local KOTAI_FOLDER = "JoninKotai"
local KIROKU_FOLDER = "UgokiKiroku"
-- 骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1
-- 骨の並びの中の、腰と脚の骨（歩いている間の攻撃では書かない）
local KAHANSHIN: { [string]: boolean } = {
	Hips = true,
	LeftUpLeg = true,
	LeftLeg = true,
	LeftFoot = true,
	LeftToeBase = true,
	RightUpLeg = true,
	RightLeg = true,
	RightFoot = true,
	RightToeBase = true,
}

type Entry = {
	nextTry: number,
	bones: { Bone }?,
	root: BasePart?,
	humanoid: Humanoid?,
	animator: Animator?,
	scale: number,
	-- 構えの度合いと、立って止まっている度合い（0〜1）
	kamae: number,
	tachi: number,
	-- 今の（か、やめた直後の）動きと、始めた時刻・今の秒・度合い
	clip: Ugoki.Clip?,
	at: number?,
	t: number,
	dosa: number,
	zenshin: boolean,
}

-- 体ごとの状態。弱い参照の表にすると、体が workspace にあっても途中で捨てられて度合いが 0 へ戻る（2026-11-23 の Studio で、
-- 攻撃 1 回に書き始めが 2 回数えられた）。強い参照で持ち、workspace から外れた体を katazukeru で外す
local entries: { [Model]: Entry } = {}
local kiroku: Folder? = nil
local kamaeAtai: { number } = table.create(Ugoki.ATAI, 0)
local dosaAtai: { number } = table.create(Ugoki.ATAI, 0)

local function sagasu(entry: Entry, model: Model)
	local part = model:FindFirstChild(Karada.PART)
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (part and part:IsA("BasePart") and root and root:IsA("BasePart") and humanoid) then
		return
	end
	if not Appearance.isBoneBody(model) then
		return
	end
	local found: { [string]: Bone } = {}
	for _, bone in part:GetDescendants() do
		if bone:IsA("Bone") then
			found[bone.Name] = bone
		end
	end
	local bones: { Bone } = {}
	for index, name in Ugoki.BONES do
		local bone = found[name]
		if not bone then
			return
		end
		bones[index] = bone
	end
	entry.bones, entry.root, entry.humanoid = bones, root, humanoid
	entry.animator = humanoid:FindFirstChildOfClass("Animator")
	entry.scale = model:GetScale()
end

-- 流れている行動のモーションの重みの合計（優先度が Action 以上。TaikiController と同じ数え方）
local function actionNoOmomi(animator: Animator?): number
	if not animator then
		return 0
	end
	local omomi = 0
	for _, track in animator:GetPlayingAnimationTracks() do
		local priority = track.Priority
		if priority ~= Enum.AnimationPriority.Core and priority.Value >= Enum.AnimationPriority.Action.Value then
			omomi += track.WeightCurrent
		end
	end
	return omomi
end

local function yoseru(ima: number, mokuhyo: number, haba: number): number
	return ima + math.clamp(mokuhyo - ima, -haba, haba)
end

-- 値の列 atai の骨 index 番の Transform。Hips だけ位置を持つ（型紙の長さなので体の縮尺を掛ける）
local function transformOf(atai: { number }, index: number, scale: number): CFrame
	local i = (index - 1) * 4
	if index == 1 then
		local k = Ugoki.KAITEN
		return CFrame.new(
			atai[k + 1] * scale,
			atai[k + 2] * scale,
			atai[k + 3] * scale,
			atai[i + 1],
			atai[i + 2],
			atai[i + 3],
			atai[i + 4]
		)
	end
	return CFrame.new(0, 0, 0, atai[i + 1], atai[i + 2], atai[i + 3], atai[i + 4])
end

local function kazoeru(characterId: string, mei: string)
	local folder = kiroku
	if not folder then
		return
	end
	local key = `{characterId}_{mei}`
	local kazu = folder:GetAttribute(key)
	folder:SetAttribute(key, (if type(kazu) == "number" then kazu else 0) + 1)
end

local function step(model: Model, characterId: string, serverNow: number, now: number, dt: number)
	local entry = entries[model]
	if not entry then
		entry = { nextTry = 0, scale = 1, kamae = 0, tachi = 0, t = 0, dosa = 0, zenshin = true }
		entries[model] = entry
	end
	local current = entry :: Entry
	if not current.bones and now >= current.nextTry then
		current.nextTry = now + SAGASU_KANKAKU
		sagasu(current, model)
	end
	local bones, root, humanoid = current.bones, current.root, current.humanoid
	if not bones or not root or not humanoid then
		return
	end
	local velocity = root.AssemblyLinearVelocity
	local hayasa = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local state = humanoid:GetState()
	local tatsu = humanoid.Health > 0
		and not root.Anchored
		and model:GetAttribute("Taoreta") ~= true
		and state ~= Enum.HumanoidStateType.Freefall
		and state ~= Enum.HumanoidStateType.Jumping
	local action = actionNoOmomi(current.animator)
	local yuzuru = action > Config.Taiki.ActionGendo

	-- 型か攻撃の動き
	local at = model:GetAttribute(Ugoki.AT)
	local mei = model:GetAttribute(Ugoki.MEI)
	local clip = if type(at) == "number" and type(mei) == "string" then Ugoki.clipOf(characterId, mei) else nil
	local dosaMokuhyo = 0
	if clip and type(at) == "number" and type(mei) == "string" then
		if current.at ~= at then
			current.at = at
			current.clip = clip
			current.zenshin = mei ~= Ugoki.KOGEKI
			kazoeru(characterId, mei)
		end
		current.t = serverNow - at
		dosaMokuhyo = Ugoki.omomiOf(clip, current.t)
	else
		current.at = nil
		current.t += dt
	end
	if yuzuru then
		dosaMokuhyo = 0
	end
	current.dosa = yoseru(current.dosa, dosaMokuhyo, dt / Ugoki.IRI)

	-- 構え
	local kamae = Ugoki.clipOf(characterId, Ugoki.KAMAE)
	local tomaru = tatsu and hayasa <= Config.Taiki.Hayasa
	current.tachi = yoseru(current.tachi, if tomaru then 1 else 0, dt / Config.Taiki.Byo)
	local kamaeMokuhyo = if kamae and tomaru and not yuzuru then 1 else 0
	current.kamae = yoseru(current.kamae, kamaeMokuhyo, dt / Ugoki.KAMAE_IRI)

	local dosaClip = current.clip
	local kamaeOmomi, dosaOmomi = current.kamae, if dosaClip then current.dosa else 0
	if kamaeOmomi <= 0 and dosaOmomi <= 0 then
		return
	end
	if kamae and kamaeOmomi > 0 then
		Ugoki.yomu(kamae, now, kamaeAtai)
	end
	if dosaClip and dosaOmomi > 0 then
		Ugoki.yomu(dosaClip, current.t, dosaAtai)
	end
	local scale = current.scale
	-- 歩いている間の攻撃は、腰と脚を走りのままにする
	local ashi = if current.zenshin then 1 else current.tachi
	for index, bone in bones do
		local transform = bone.Transform
		if kamaeOmomi > 0 then
			transform = transform:Lerp(transformOf(kamaeAtai, index, scale), kamaeOmomi)
		end
		if dosaOmomi > 0 then
			local omomi = if KAHANSHIN[bone.Name] then dosaOmomi * ashi else dosaOmomi
			if omomi > 0 then
				transform = transform:Lerp(transformOf(dosaAtai, index, scale), omomi)
			end
		end
		bone.Transform = transform
	end
end

local function subete(folder: Instance?, serverNow: number, now: number, dt: number)
	if not folder then
		return
	end
	for _, model in folder:GetChildren() do
		local characterId = model:GetAttribute("CharacterId")
		if model:IsA("Model") and type(characterId) == "string" and Ugoki.hitoOf(characterId) then
			step(model, characterId, serverNow, now, dt)
		end
	end
end

local function katazukeru()
	for model in entries do
		if not model:IsDescendantOf(workspace) then
			entries[model] = nil
		end
	end
end

function UgokiController.start()
	local created = Instance.new("Folder")
	created.Name = KIROKU_FOLDER
	created.Parent = workspace
	kiroku = created
	RunService.PreSimulation:Connect(function(dt: number)
		local serverNow = workspace:GetServerTimeNow()
		local now = os.clock()
		subete(workspace:FindFirstChild(KOTAI_FOLDER), serverNow, now, dt)
		subete(workspace:FindFirstChild(Tsuiju.FOLDER), serverNow, now, dt)
		katazukeru()
	end)
end

return UgokiController
