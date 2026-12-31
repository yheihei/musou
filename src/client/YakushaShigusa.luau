--!strict
-- イベントシーンの役者の仕草（#590）。倒れた姿と起き上がり、両目の赤い光、相手の手を取る腕、下ろした腕。手順は ReplicatedStorage.Shared.EventScenes の
-- Appear の taoreta・Okiru・MeHikari・Tsukamu・UdeOrosu で、EventSceneController が呼ぶ。どのシーンのどの役者にも使える。
--
-- - 倒れた姿は、倒された体と同じモーション（Motions.BoneGenin の Taore）の終わりの姿で止める。優先度が Action 以上なので、
--   人物ごとの立ち姿（TachiKarada の入口で書く UgokiController など）は譲る。寝姿は地面へ沈むので、サーバーの Hanno と同じ
--   割合（Config.luau の EnemyReaction 節の TaoreAge）だけ体を上げる
-- - 起き上がりは、下忍の起き上がりのモーション（BoneGenin の GetUp）へつなぎ、体の高さを戻す
-- - 腕と目の光は、立ち姿が骨へ書かれた後（コントローラーの PreSimulation の後）に合わせるので、描く前（PreRender）に書く。PreSimulation の
--   中では、後からつないでも先に呼ばれて、立ち姿に上書きされる（2026-12-22 の Studio で腕が動かなかった）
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
-- 目の光の玉の直径・両目の真ん中の位置と左右の幅・色（瞳術の目の光。KusariController）。面（飾りの部品 MEN）を着けた体は面から、
-- 着けていない体は頭の骨から見た位置。面の値は狐白の面で測った（2026-12-22）。頭の骨の値は 0.90 倍の頭の体に合わせた仮の値
local ME_SIZE = 0.24
local MEN = "Men"
local ME_ICHI_MEN = Vector3.new(0, -0.11, -0.04)
local ME_ICHI = Vector3.new(0, 0.5, -0.62)
local ME_YOKO = 0.31
-- 人物（キャラクター ID）ごとの目の位置（Config.luau の EventSceneDogu 節の MeIchi）。書いた目だけを光らせる。書いていない人物は上の両目
local ME_HITO = Config.EventSceneDogu.MeIchi
-- 目の光が周りを照らす距離（スタッド）と明るさ。そばの人まで染めない
local ME_HANI = 1.6
local ME_AKARUSA = 1
local ME_IRO = Color3.fromRGB(255, 25, 50)
-- 目の光の出入りにかける秒数と、脈の速さ（回/秒）
local ME_DEIRI = 0.25
local ME_MYAKU = 2
-- 手を取る高さ（二人の肩の高さの真ん中から下げるスタッド）
local TE_SAGE = 0.4
-- 下ろした右腕の向き（体から見て。右が +X、前が -Z）。上腕は体の横の斜め下、前腕は少し前
local OROSU_UDE = Vector3.new(0.4, -1, 0.05)
local OROSU_HIJI = Vector3.new(0.25, -1, -0.3)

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

-- 体 model の光らせる目の位置。面を着けた体は面から、着けていない体は頭の骨から見る
local function meIchiOf(model: Model, men: BasePart?): { Vector3 }
	local characterId = model:GetAttribute("CharacterId")
	local hito = if not men and type(characterId) == "string" then ME_HITO[characterId] else nil
	if hito then
		local list = {}
		for _, me in hito do
			table.insert(list, Vector3.new(me[1], me[2], me[3]))
		end
		return list
	end
	local ichi = if men then ME_ICHI_MEN else ME_ICHI
	return { ichi - Vector3.new(ME_YOKO, 0, 0), ichi + Vector3.new(ME_YOKO, 0, 0) }
end

-- 体 model の両目（人物ごとの位置があれば、その目）を time 秒だけ赤く光らせる。光は parent の下に置く。
-- bai は玉の大きさの倍率（省くと 1。顔の寄りでは小さくする）。止める関数を返す
function YakushaShigusa.meHikari(model: Model, parent: Instance, time: number, bai: number?): () -> ()
	local size = ME_SIZE * (bai or 1)
	local atama = boneOf(model, "Head")
	if not atama then
		return function() end
	end
	local buhin = model:FindFirstChild(MEN, true)
	local men = if buhin and buhin:IsA("BasePart") then buhin else nil
	local ichi = meIchiOf(model, men)
	local tama: { Part } = {}
	for _ = 1, #ichi do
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
		light.Range = ME_HANI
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
	connection = RunService.PreRender:Connect(function()
		local t = os.clock() - hajime
		if t >= time or not model:IsDescendantOf(workspace) then
			yameru()
			return
		end
		local tsuyosa = math.clamp(math.min(t, time - t) / ME_DEIRI, 0, 1)
		local myaku = 1 + 0.25 * math.sin(2 * math.pi * ME_MYAKU * t) ^ 2
		local sekai = if men then men.CFrame else atama.TransformedWorldCFrame
		for index, part in tama do
			part.Size = Vector3.one * math.max(size * tsuyosa * myaku, 0.05)
			part.CFrame = sekai * CFrame.new(ichi[index])
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = ME_AKARUSA * tsuyosa * myaku
			end
		end
	end)
	return yameru
end

-- 体 model の、位置 saki に肩が近い側の腕の骨（上腕・前腕）
local function chikaiUde(model: Model, saki: Vector3): (Bone?, Bone?)
	local hidari, migi = boneOf(model, "LeftArm"), boneOf(model, "RightArm")
	if not hidari or not migi then
		return nil, nil
	end
	local migika = (migi.TransformedWorldCFrame.Position - saki).Magnitude
		< (hidari.TransformedWorldCFrame.Position - saki).Magnitude
	if migika then
		return migi, boneOf(model, "RightForeArm")
	end
	return hidari, boneOf(model, "LeftForeArm")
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

-- 下ろし続けている腕の付け根の骨。同じ腕を相手に取られた時（tsukamu）は、下ろした姿を書いた後に、取られる手を書く
local oroshiteiru: { [Bone]: boolean } = {}

-- 体 model の右腕（武器の手）を、time 秒で体の横の斜め下へ下ろし、止めるまで続ける（構えの武器が顔に重なる人物の顔を見せる。
-- #611）。止める関数を返す
function YakushaShigusa.udeOrosu(model: Model, time: number): () -> ()
	local ude, hiji = boneOf(model, "RightArm"), boneOf(model, "RightForeArm")
	local root = model.PrimaryPart
	if not ude or not hiji or not root then
		return function() end
	end
	local hajime = os.clock()
	local connection: { RBXScriptConnection } = {}
	local function yameru()
		for _, item in connection do
			item:Disconnect()
		end
		table.clear(connection)
		oroshiteiru[ude] = nil
	end
	local function kaku()
		if #connection == 0 then
			return
		end
		if not model:IsDescendantOf(workspace) then
			yameru()
			return
		end
		local omomi = if time > 0 then math.clamp((os.clock() - hajime) / time, 0, 1) else 1
		omomi = 1 - (1 - omomi) ^ 2
		for _, item in { { hone = ude, muki = OROSU_UDE }, { hone = hiji, muki = OROSU_HIJI } } do
			local kara = item.hone.TransformedWorldCFrame.Position
			mukeru(item.hone, kara + root.CFrame:VectorToWorldSpace(item.muki), omomi)
		end
	end
	-- 手の武器は物理を進める時に骨へ付くので、その前にも書く（描く前だけだと、腕だけ下りて武器が構えの位置に残る）。立ち姿も
	-- PreSimulation で骨へ書かれ、後からつないだこちらが先に呼ばれるので、全員が書き終えた後へ送る
	table.insert(
		connection,
		RunService.PreSimulation:Connect(function()
			task.defer(kaku)
		end)
	)
	table.insert(connection, RunService.PreRender:Connect(kaku))
	oroshiteiru[ude] = true
	return yameru
end

-- 体 model が相手 aite の手を取る。model の左腕（武器は右手に持つ）と、それに近い側の相手の腕を、time 秒で二人の間の 1 点へ伸ばし、
-- 止めるまで続ける。止める関数を返す
function YakushaShigusa.tsukamu(model: Model, aite: Model, time: number): () -> ()
	local udeA, hijiA = boneOf(model, "LeftArm"), boneOf(model, "LeftForeArm")
	if not udeA or not hijiA then
		return function() end
	end
	local udeB, hijiB = chikaiUde(aite, udeA.TransformedWorldCFrame.Position)
	if not udeB or not hijiB then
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
	local function kaku()
		if not connection then
			return
		end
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
	end
	connection = RunService.PreRender:Connect(function()
		if oroshiteiru[udeB] then
			task.defer(kaku)
		else
			kaku()
		end
	end)
	return yameru
end

return YakushaShigusa
