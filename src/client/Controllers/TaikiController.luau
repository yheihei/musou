--!strict
-- 骨の体の待機の姿を、止まっている間だけ骨の Transform で描く（#143 の PM判断 2026-11-04 07:34。決まりは ReplicatedStorage.Shared.Taiki、姿の値は
-- Config.luau の Taiki 節）。新しいアニメの公開はしない。下で流れている待機のモーション（Ninja パック）へ度合いで重ねる。
--
-- - 物理を進める前（PreSimulation。Animator が Transform を書いた後）に、腰から手足の先までの骨の Transform を書き換える。Transform は複製されないので、
--   上忍と首領の個体と全員のキャラクターを、各クライアントが自分の画面で書く
-- - 足は地面に置いたまま膝を曲げる（足首の位置から 2 本の骨で膝を解く）。足首の高さは、骨の基本の姿の高さ
-- - 手は腕の向きへ伸ばし、武器のある手は武器の向きも合わせる（握りは Buki.luau。切っ先の向きは Taiki 節の Buki）
-- - 姿の向きは体（HumanoidRootPart）から見た向きで書く。{ 右, 上, 前 }
-- - 顔を上げる処理（KaradaKaoController）は omomiOf の分だけ弱める（頭の向きは姿に含める）
-- - TachiKarada の入口で渡された体（イベントシーンの役者。#495）にも同じ決まりで書く。渡された体は HumanoidRootPart を固定して
--   台本が動かすので、速さは位置の変わりで測り、固定を倒れたとは見ない（TachiKarada.hayasaOf）
-- - 初めて書く体は、度合いを溶かし込まずに目標から始める（#521。Taiki.yoseOf の hajime）
-- - 骨の表の動き（UgokiController）の間は、待機の姿を下に敷いたままにする（#689）。UgokiController が後から上に書くので、動きは
--   出だしから表のとおりに見え、終わりは待機の姿へそのまま戻る（抜いてしまうと、標準の立ちへ一度流れて足が滑る）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Buki = require(ReplicatedStorage.Shared.Buki)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Karada = require(ReplicatedStorage.Shared.Karada)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local Taiki = require(ReplicatedStorage.Shared.Taiki)
local HoneKaki = require(script.Parent.Parent.HoneKaki)
local TachiKarada = require(script.Parent.Parent.TachiKarada)
local UgokiController = require(script.Parent.UgokiController)

local TaikiController = {}

local KOTAI_FOLDER = "JoninKotai"
-- 骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1

type Entry = {
	omomi: number,
	nextTry: number,
	bones: { [string]: Bone }?,
	part: BasePart?,
	root: BasePart?,
	humanoid: Humanoid?,
	animator: Animator?,
	-- 足の骨の基本の姿の、体から見た向き
	restAshi: { [string]: CFrame },
	-- 足首の基本の姿の、地面からの高さ
	ashikubi: number,
	-- 手で握る武器の切っ先の向き（手の骨から見た向き）
	mae: { [string]: Vector3 },
	-- TachiKarada で渡された体か（#495）と、その体の前のコマの HumanoidRootPart の位置（速さを位置の変わりで測る）
	yakusha: boolean,
	maeIchi: Vector3?,
	-- まだ度合いを一度も決めていないか（#521。骨が見つかって初めて決めるコマで false にする）
	hajime: boolean,
}

local entries: { [Model]: Entry } = setmetatable({}, { __mode = "k" }) :: any

local function kaitenOf(t: { number }?): CFrame
	if not t then
		return CFrame.identity
	end
	return CFrame.fromEulerAnglesYXZ(math.rad(t[1]), math.rad(t[2]), math.rad(t[3]))
end

-- 体から見た向き { 右, 上, 前 } の world の単位ベクトル
local function mukiOf(rr: CFrame, t: { number }): Vector3
	return rr:VectorToWorldSpace(Vector3.new(t[1], t[2], -t[3])).Unit
end

-- 体から見た回転 t の world の回転
local function sekaiKaitenOf(rr: CFrame, t: { number }?): CFrame
	return rr * kaitenOf(t) * rr:Inverse()
end

-- 向き a を +Y に、向き b（a に直交へ直す）を +X にした向き
local function wakuOf(a: Vector3, b: Vector3): CFrame
	local x = (b - a * b:Dot(a)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, a, x:Cross(a))
end

local function sagasu(entry: Entry, model: Model, characterId: string)
	local part = model:FindFirstChild(Karada.PART)
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (part and part:IsA("BasePart") and root and root:IsA("BasePart") and humanoid) then
		return
	end
	if not Appearance.isBoneBody(model) then
		return
	end
	local bones: { [string]: Bone } = {}
	for _, bone in part:GetDescendants() do
		if bone:IsA("Bone") then
			bones[bone.Name] = bone
		end
	end
	for _, name in Config.Taiki.Hone do
		if not bones[name] then
			return
		end
	end
	-- 足の基本の姿
	local ground = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
	for _, side in { "Left", "Right" } do
		local rest = bones.Hips.CFrame
			* bones[`{side}UpLeg`].CFrame
			* bones[`{side}Leg`].CFrame
			* bones[`{side}Foot`].CFrame
		entry.restAshi[side] = root.CFrame.Rotation:Inverse() * part.CFrame.Rotation * rest.Rotation
		entry.ashikubi = (part.CFrame * rest).Position.Y - ground
	end
	-- 手で握る武器
	local migi = Characters.teBukiOf(characterId)
	local migiMount = if migi then Buki.boneMountOf(migi) else nil
	if migiMount then
		local mae = migiMount.mae
		entry.mae.Right = Vector3.new(mae.x, mae.y, mae.z)
	end
	local hidari = Characters.hidariBukiOf(characterId)
	local hidariMount = if hidari then Buki.boneHidari[hidari] else nil
	if hidariMount then
		local mae = hidariMount.mae
		entry.mae.Left = Vector3.new(mae.x, mae.y, mae.z)
	end
	entry.bones, entry.part, entry.root, entry.humanoid = bones, part, root, humanoid
	entry.animator = humanoid:FindFirstChildOfClass("Animator")
end

local function ude(
	entry: Entry,
	side: string,
	mune: CFrame,
	def: Config.TaikiUde,
	rr: CFrame,
	set: (Bone, CFrame) -> ()
)
	local bones = entry.bones :: { [string]: Bone }
	local kata, udeBone, hiji, te =
		bones[`{side}Shoulder`], bones[`{side}Arm`], bones[`{side}ForeArm`], bones[`{side}Hand`]
	set(kata, CFrame.identity)
	local base = mune * kata.CFrame * udeBone.CFrame
	local t = HoneKaki.mukeru(base, mukiOf(rr, def.Ude))
	set(udeBone, t)
	base = base * t * hiji.CFrame
	t = HoneKaki.mukeru(base, mukiOf(rr, def.Hiji))
	set(hiji, t)
	base = base * t * te.CFrame
	t = HoneKaki.mukeru(base, mukiOf(rr, def.Te))
	local mae = entry.mae[side]
	if def.Buki and mae then
		local sekai = wakuOf(mukiOf(rr, def.Te), mukiOf(rr, def.Buki)) * wakuOf(Vector3.yAxis, mae):Inverse()
		t = base.Rotation:Inverse() * sekai
	end
	set(te, t)
end

local function ashi(
	entry: Entry,
	side: string,
	koshi: CFrame,
	def: Config.TaikiAshi,
	root: CFrame,
	ground: number,
	set: (Bone, CFrame) -> ()
)
	local bones = entry.bones :: { [string]: Bone }
	local momo, sune, kakato = bones[`{side}UpLeg`], bones[`{side}Leg`], bones[`{side}Foot`]
	local rr = root.Rotation
	local base = koshi * momo.CFrame
	local nekko = base.Position
	local oki = root.Position + rr:VectorToWorldSpace(Vector3.new(def.Oku[1], 0, -def.Oku[2]))
	local mokuhyo = Vector3.new(oki.X, ground + entry.ashikubi, oki.Z)
	local e = mokuhyo - nekko
	local along, hiza, d = Taiki.hizaOf(sune.CFrame.Position.Magnitude, kakato.CFrame.Position.Magnitude, e.Magnitude)
	local u = e.Unit
	local mae = rr:VectorToWorldSpace(Vector3.new(def.Hiza or 0, 0, -1)).Unit
	local hizaMuki = (mae - u * mae:Dot(u)).Unit
	local hizaAt = nekko + u * along + hizaMuki * hiza
	local t = HoneKaki.mukeru(base, (hizaAt - nekko).Unit)
	set(momo, t)
	base = base * t * sune.CFrame
	t = HoneKaki.mukeru(base, (nekko + u * d - hizaAt).Unit)
	set(sune, t)
	base = base * t * kakato.CFrame
	local sekai = rr * CFrame.Angles(0, math.rad(def.Tsumasaki), 0) * entry.restAshi[side]
	set(kakato, base.Rotation:Inverse() * sekai)
	set(bones[`{side}ToeBase`], CFrame.identity)
end

local function kaku(entry: Entry, pose: Config.TaikiPose, omomi: number, now: number)
	local bones = entry.bones :: { [string]: Bone }
	local part = entry.part :: BasePart
	local rootPart = entry.root :: BasePart
	local humanoid = entry.humanoid :: Humanoid
	local root = rootPart.CFrame
	local rr = root.Rotation
	local function set(bone: Bone, t: CFrame)
		bone.Transform = bone.Transform:Lerp(t, omomi)
	end
	local hipsBase = part.CFrame * bones.Hips.CFrame
	local zure = pose.Koshi
	local koshi = CFrame.new(
		hipsBase.Position + rr:VectorToWorldSpace(Vector3.new(zure[1], zure[2] + Taiki.ikiOf(now), -zure[3]))
	) * (sekaiKaitenOf(rr, pose.KoshiKaiten) * hipsBase.Rotation)
	set(bones.Hips, hipsBase:ToObjectSpace(koshi))
	local mune = koshi
	for _, name in { "Spine02", "Spine01", "Spine" } do
		local base = mune * bones[name].CFrame
		local t = base.Rotation:Inverse() * sekaiKaitenOf(rr, pose.Mune) * base.Rotation
		set(bones[name], t)
		mune = base * t
	end
	local kubiBase = mune * bones.neck.CFrame
	set(bones.neck, CFrame.identity)
	local atamaBase = kubiBase * bones.Head.CFrame
	set(bones.Head, atamaBase.Rotation:Inverse() * sekaiKaitenOf(rr, pose.Atama) * atamaBase.Rotation)
	ude(entry, "Left", mune, pose.Hidari, rr, set)
	ude(entry, "Right", mune, pose.Migi, rr, set)
	local ground = root.Position.Y - humanoid.HipHeight - rootPart.Size.Y / 2
	ashi(entry, "Left", koshi, pose.HidariAshi, root, ground, set)
	ashi(entry, "Right", koshi, pose.MigiAshi, root, ground, set)
end

local function actionNoOmomi(animator: Animator?): number
	if not animator then
		return 0
	end
	local omomi = 0
	for _, track in animator:GetPlayingAnimationTracks() do
		-- 標準の Animate の待機と移動の優先度は Core で、Value は Action より大きい（1000）
		local priority = track.Priority
		if priority ~= Enum.AnimationPriority.Core and priority.Value >= Enum.AnimationPriority.Action.Value then
			omomi += track.WeightCurrent
		end
	end
	return omomi
end

local function step(model: Model, characterId: string, kata: boolean, now: number, dt: number)
	local pose = Taiki.poseOf(characterId)
	if not pose then
		return
	end
	local entry = entries[model]
	if not entry then
		entry = {
			omomi = 0,
			nextTry = 0,
			restAshi = {},
			ashikubi = 0,
			mae = {},
			yakusha = TachiKarada.ka(model),
			hajime = true,
		}
		entries[model] = entry
	end
	local current = entry :: Entry
	if not current.bones and now >= current.nextTry then
		current.nextTry = now + SAGASU_KANKAKU
		sagasu(current, model, characterId)
	end
	local root, humanoid = current.root, current.humanoid
	if not current.bones or not root or not humanoid then
		return
	end
	local hayasa: number, tatsu: boolean
	if current.yakusha then
		-- 渡された体は固定のまま台本が動かす（跳ばず落ちない）ので、位置の変わりで速さを測る
		local ichi = root.Position
		hayasa = TachiKarada.hayasaOf(current.maeIchi, ichi, dt)
		current.maeIchi = ichi
		tatsu = humanoid.Health > 0
	else
		local velocity = root.AssemblyLinearVelocity
		hayasa = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local state = humanoid:GetState()
		tatsu = humanoid.Health > 0
			and not root.Anchored
			and state ~= Enum.HumanoidStateType.Freefall
			and state ~= Enum.HumanoidStateType.Jumping
	end
	local mokuhyo = Taiki.mokuhyoOf({
		hayasa = hayasa,
		action = actionNoOmomi(current.animator),
		kata = kata,
		tatsu = tatsu,
	})
	-- 初めて決めるコマは溶かし込まずに目標から（#521。出たばかりの体・イベントシーンの役者は最初のコマから待機の姿）
	current.omomi = Taiki.yoseOf(current.omomi, mokuhyo, dt, current.hajime)
	current.hajime = false
	if current.omomi > 0 then
		kaku(current, pose, current.omomi, now)
	end
end

-- 今見えている待機の姿の度合い（0〜1。上に書く骨の表の動きの分は除く）。待機の姿の無い体は 0。KaradaKaoController が顔を上げる分を
-- 弱めるのに使う
function TaikiController.omomiOf(model: Model): number
	local entry = entries[model]
	return if entry then entry.omomi * (1 - UgokiController.dosaOf(model)) else 0
end

function TaikiController.start()
	RunService.PreSimulation:Connect(function(dt: number)
		local now = os.clock()
		local folder = workspace:FindFirstChild(KOTAI_FOLDER)
		if folder then
			for _, model in folder:GetChildren() do
				local characterId = model:GetAttribute("CharacterId")
				if model:IsA("Model") and type(characterId) == "string" then
					local kata = model:GetAttribute(Kusari.AT) ~= nil
						and not UgokiController.hyoGaAruKa(model, characterId, false)
					step(model, characterId, kata, now, dt)
				end
			end
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				local characterId = character:GetAttribute("CharacterId") or player:GetAttribute("CharacterId")
				if type(characterId) == "string" then
					local kata = character:GetAttribute("Action") ~= nil
						and not UgokiController.hyoGaAruKa(character, characterId, true)
					step(character, characterId, kata, now, dt)
				end
			end
		end
		for _, model in TachiKarada.list() do
			local characterId = model:GetAttribute("CharacterId")
			if type(characterId) == "string" then
				step(model, characterId, false, now, dt)
			end
		end
	end)
end

return TaikiController
