--!strict
-- イベントシーンの役者の仕草（#590）。倒れた姿と起き上がり、両目の赤い光、相手の手を取る腕。手順は ReplicatedStorage.Shared.EventScenes の
-- Appear の taoreta・Okiru・MeHikari・Tsukamu で、EventSceneController が呼ぶ。どのシーンのどの役者にも使える。
--
-- - 倒れた姿は、倒された体と同じモーション（Motions.BoneGenin の Taore）の終わりの姿で止める。優先度が Action 以上なので、
--   人物ごとの立ち姿（TachiKarada の入口で書く UgokiController など）は譲る。寝姿は地面へ沈むので、サーバーの Hanno と同じ
--   割合（Config.luau の EnemyReaction 節の TaoreAge）だけ体を上げる
-- - 起き上がりは、下忍の起き上がりのモーション（BoneGenin の GetUp）へつなぎ、体の高さを戻す
-- - 腕と目の光は、立ち姿が骨へ書かれた後に合わせるので、始めた時につなぐ PreSimulation で書く（起動時につなぐコントローラーより後）
-- - 骨の体だけ。骨の無い体（R15）には何もしない

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local HoneKaki = require(script.Parent.HoneKaki)

local YakushaShigusa = {}

-- 倒れた姿の、体が起き上がるときに重ねて移る秒数
local OKIRU_FADE = 0.15
local OKIRU_END_FADE = 0.3
-- 目の光の玉の直径・頭の骨から見た両目の真ん中の位置と左右の幅・色（瞳術の目の光。KusariController）。値は 0.90 倍の頭の
-- 骨の体（狐白・咲耶ほか）の目に合わせた仮の値。体を替えたら測り直す
local ME_SIZE = 0.2
local ME_ICHI = Vector3.new(0, 0.5, -0.62)
local ME_YOKO = 0.3
local ME_IRO = Color3.fromRGB(255, 25, 50)
-- 目の光の出入りにかける秒数と、脈の速さ（回/秒）
local ME_DEIRI = 0.25
local ME_MYAKU = 2
-- 手を取る高さ（二人の肩の高さの真ん中から下げるスタッド）
local TE_SAGE = 0.55

export type Taore = {
	track: AnimationTrack,
	-- 起き上がりのモーション。起き上がる時に読み込みを待たないよう、倒れた姿を作る時に読み始めておく
	getUp: AnimationTrack?,
	-- 終わりの姿で止まっているか（読み込みが済んで、姿が決まった）
	kimatta: () -> boolean,
}

local function boneOf(model: Model, name: string): Bone?
	local found = model:FindFirstChild(name, true)
	return if found and found:IsA("Bone") then found else nil
end

local function trackOf(model: Model, item: string): AnimationTrack?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local id = Motions.geninIdOf(item, "Bone")
	if not animator or id <= 0 or not boneOf(model, "Hips") then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = `rbxassetid://{id}`
	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if not ok then
		return nil
	end
	track.Priority = Enum.AnimationPriority.Action2
	return track
end

-- 体 model を、仰向けに倒れた終わりの姿にして止める。骨の体でなければ nil
function YakushaShigusa.taoreru(model: Model): Taore?
	local track = trackOf(model, "Taore")
	if not track then
		return nil
	end
	local source = Motions.geninSourceOf("Taore", "Bone")
	MotionPlayer.play(track, {
		source = source,
		fade = 0,
		hold = true,
		-- 倒れる動きは見せない（区間を通り過ぎた経過を渡して、終わりの姿から始める）
		elapsed = 60,
	})
	return {
		track = track,
		getUp = trackOf(model, "GetUp"),
		kimatta = function()
			return track.Length > 0 and track.IsPlaying
		end,
	}
end

-- 倒れた姿で地面から体を上げる高さ。tatsu は立っているときの HumanoidRootPart の高さ
function YakushaShigusa.taoreAge(tatsu: number): number
	return tatsu * Config.EnemyReaction.TaoreAge
end

-- 倒れた姿 taore の体 model を、立っているときの位置 home へ time 秒で起き上がらせる
function YakushaShigusa.okiru(model: Model, taore: Taore, home: CFrame, time: number): Tween?
	local root = model.PrimaryPart
	if not root then
		return nil
	end
	local getUp = taore.getUp
	if getUp then
		MotionPlayer.play(getUp, {
			source = Motions.geninSourceOf("GetUp", "Bone"),
			duration = time,
			fade = OKIRU_FADE,
			endFade = OKIRU_END_FADE,
		})
	end
	taore.track:Stop(OKIRU_FADE)
	local tween = TweenService:Create(
		root,
		TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ CFrame = home }
	)
	tween:Play()
	return tween
end

-- 体 model の両目を time 秒だけ赤く光らせる。光は parent の下に置く。止める関数を返す
function YakushaShigusa.meHikari(model: Model, parent: Instance, time: number): () -> ()
	local atama = boneOf(model, "Head")
	if not atama then
		return function() end
	end
	local tama: { Part } = {}
	for _ = 1, 2 do
		local part = Instance.new("Part")
		part.Name = "MeHikari"
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * 0.05
		part.Material = Enum.Material.Neon
		part.Color = ME_IRO
		part.CastShadow = false
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		local light = Instance.new("PointLight")
		light.Color = ME_IRO
		light.Range = 5
		light.Brightness = 0
		light.Parent = part
		part.Parent = parent
		table.insert(tama, part)
	end
	local hajime = os.clock()
	local connection: RBXScriptConnection? = nil
	local function yameru()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		for _, part in tama do
			part:Destroy()
		end
	end
	connection = RunService.PreSimulation:Connect(function()
		local t = os.clock() - hajime
		if t >= time or not model:IsDescendantOf(workspace) then
			yameru()
			return
		end
		local tsuyosa = math.clamp(math.min(t, time - t) / ME_DEIRI, 0, 1)
		local myaku = 1 + 0.25 * math.sin(2 * math.pi * ME_MYAKU * t) ^ 2
		local sekai = atama.TransformedWorldCFrame
		for index, part in tama do
			local yoko = if index == 1 then -ME_YOKO else ME_YOKO
			part.Size = Vector3.one * math.max(ME_SIZE * tsuyosa * myaku, 0.05)
			part.CFrame = sekai * CFrame.new(ME_ICHI + Vector3.new(yoko, 0, 0))
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = 3 * tsuyosa * myaku
			end
		end
	end)
	return yameru
end

-- 体 model の、位置 saki に近い側の腕の骨（上腕・前腕）
local function chikaiUde(model: Model, saki: Vector3): (Bone?, Bone?)
	local root = model.PrimaryPart
	local migi = root ~= nil and root.CFrame:PointToObjectSpace(saki).X >= 0
	local side = if migi then "Right" else "Left"
	return boneOf(model, `{side}Arm`), boneOf(model, `{side}ForeArm`)
end

-- 骨 hone から先を、重み omomi だけ位置 saki の方へまっすぐ向ける
local function mukeru(hone: Bone, saki: Vector3, omomi: number)
	local oya = hone.Parent
	if not oya or not oya:IsA("Bone") then
		return
	end
	local base = oya.TransformedWorldCFrame * hone.CFrame
	local direction = saki - base.Position
	if direction.Magnitude > 1e-3 then
		hone.Transform = hone.Transform:Lerp(HoneKaki.mukeru(base, direction), omomi)
	end
end

-- 体 model が相手 aite の手を取る。二人の近い側の腕を、time 秒で二人の間の 1 点へ伸ばし、止めるまで続ける。止める関数を返す
function YakushaShigusa.tsukamu(model: Model, aite: Model, time: number): () -> ()
	local rootA, rootB = model.PrimaryPart, aite.PrimaryPart
	if not rootA or not rootB then
		return function() end
	end
	local udeA, hijiA = chikaiUde(model, rootB.Position)
	local udeB, hijiB = chikaiUde(aite, rootA.Position)
	if not udeA or not hijiA or not udeB or not hijiB then
		return function() end
	end
	local hajime = os.clock()
	local connection: RBXScriptConnection? = nil
	local function yameru()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
	connection = RunService.PreSimulation:Connect(function()
		if not model:IsDescendantOf(workspace) or not aite:IsDescendantOf(workspace) then
			yameru()
			return
		end
		local omomi = math.clamp((os.clock() - hajime) / math.max(time, 0.01), 0, 1)
		omomi = 1 - (1 - omomi) ^ 2
		local saki = udeA.TransformedWorldCFrame.Position:Lerp(udeB.TransformedWorldCFrame.Position, 0.5)
			- Vector3.yAxis * TE_SAGE
		for _, hone in { udeA, hijiA, udeB, hijiB } do
			mukeru(hone, saki, omomi)
		end
	end)
	return yameru
end

return YakushaShigusa
