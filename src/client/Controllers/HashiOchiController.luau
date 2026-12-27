--!strict
-- 戦闘中に橋が落ちる様子（#666）を、自分の画面に出す。いつ・どこの橋かは、サーバーの HashiService が workspace の Attribute
-- （区画の名前 HashiOchiKukaku と、爆ぜる時刻 HashiOchiAt。サーバーの時計）で知らせる。
--
-- - 爆ぜる Yokoku 秒前から、橋に火花を散らす。爆ぜる時に、勝った後のシーンの Kuzusu と同じ崩れ方（ShiinDogu.kuzusu）と爆発の輪
--   （BakuhatsuController.dasu）を出し、音を鳴らす。値は Config.luau の HashiOchi 節
-- - Attribute が消えたら（待機中に戻った・出撃し直した・窓口で戻した）、火花を消し、落とした部品を元の位置へ戻す
-- - 爆ぜてから読み込んだ人には崩れ方を出さない（サーバーが橋を透明にしている）
-- - 区画に橋の Model が無ければ何も出さない（灰箱）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HashiOchi = require(ReplicatedStorage.Shared.HashiOchi)
local KukakuDogu = require(ReplicatedStorage.Shared.KukakuDogu)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local HashiMiseba = require(script.Parent.Parent.HashiMiseba)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local ShiinDogu = require(script.Parent.Parent.ShiinDogu)
local BakuhatsuController = require(script.Parent.BakuhatsuController)

local HashiOchiController = {}

local KUKAKU_ATTRIBUTE = "HashiOchiKukaku"
local AT_ATTRIBUTE = "HashiOchiAt"
local HIBANA_E = "rbxasset://textures/particles/sparkles_main.dds"
local HIBANA_IRO = ColorSequence.new(Color3.fromRGB(255, 236, 160), Color3.fromRGB(255, 120, 40))

local folder: Folder? = nil
-- Attribute が替わるたびに進める通し番号。待っている間に替わったら、前の橋の様子を出さない
local kai = 0
-- ここで橋を落としたか（シーンが落とした橋は戻さない）
local otoshita = false

local function hibanaWoKesu()
	if folder then
		folder:Destroy()
		folder = nil
	end
end

-- 区画の橋。無ければ nil
local function hashiOf(kukaku: string): Model?
	local stages = workspace:FindFirstChild("Stages")
	local basho = stages and stages:FindFirstChild(kukaku)
	local model = basho and basho:FindFirstChild(KukakuDogu.HASHI)
	return if model and model:IsA("Model") then model else nil
end

-- 橋の長い向きに並べた所から、火花を散らす
local function hibanaWoDasu(model: Model)
	hibanaWoKesu()
	local def = Config.HashiOchi.Hibana
	local cframe, size = model:GetBoundingBox()
	local created = Instance.new("Folder")
	created.Name = "HashiOchiEnshutsu"
	local nagai = if size.X >= size.Z then Vector3.xAxis * size.X else Vector3.zAxis * size.Z
	for index = 1, def.Kazu do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.one
		part.Position = cframe:PointToWorldSpace(nagai * ((index - 0.5) / def.Kazu - 0.5))
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = HIBANA_E
		emitter.Color = HIBANA_IRO
		emitter.LightEmission = 1
		emitter.Rate = def.Rate
		emitter.Speed = NumberRange.new(def.Hayasa[1], def.Hayasa[2])
		emitter.Lifetime = NumberRange.new(def.Byo[1], def.Byo[2])
		emitter.Size = NumberSequence.new(def.Okisa, 0)
		emitter.SpreadAngle = Vector2.new(70, 70)
		emitter.Acceleration = Vector3.yAxis * -30
		emitter.Parent = part
		part.Parent = created
	end
	created.Parent = workspace
	folder = created
end

-- 見せ場（#674）のカメラを、爆ぜる時刻 at の Mae 秒前に始める。chigau は、待つ間に予定が替わったか
local function misebaWoMatsu(kukaku: string, at: number, chigau: () -> boolean)
	task.delay(math.max(at - workspace:GetServerTimeNow() - Config.HashiOchi.Miseba.Mae, 0), function()
		local model = hashiOf(kukaku)
		if chigau() or not model then
			return
		end
		local riyu = HashiMiseba.kamera(at, model:GetBoundingBox().Position)
		script:SetAttribute("SaigoMiseba", riyu or "Ok")
	end)
end

local function miru()
	kai += 1
	local ima = kai
	local kukaku, at = workspace:GetAttribute(KUKAKU_ATTRIBUTE), workspace:GetAttribute(AT_ATTRIBUTE)
	if type(kukaku) ~= "string" or type(at) ~= "number" then
		hibanaWoKesu()
		-- 橋を戻す・出撃し直す・戦闘の外に出た時は、見せ場の途中でもカメラと操作を返す
		MisebaMa.owaru()
		if otoshita then
			otoshita = false
			ShiinDogu.modosu()
		end
		return
	end
	local nokori = at - workspace:GetServerTimeNow()
	if nokori < -Config.HashiOchi.Kuzureru then
		return
	end
	task.delay(math.max(nokori - Config.HashiOchi.Yokoku, 0), function()
		local model = hashiOf(kukaku)
		if kai == ima and model and at > workspace:GetServerTimeNow() then
			hibanaWoDasu(model)
		end
	end)
	if workspace:GetAttribute(HashiOchi.MISEBA_ATTRIBUTE) == true then
		misebaWoMatsu(kukaku, at, function()
			return kai ~= ima
		end)
	end
	task.delay(math.max(nokori, 0), function()
		if kai ~= ima then
			return
		end
		hibanaWoKesu()
		local naka = ShiinDogu.kuzusu(kukaku, KukakuDogu.HASHI, Config.HashiOchi.Kuzureru)
		if naka then
			otoshita = true
			BakuhatsuController.dasu(naka, Config.EventSceneDogu.Kuzusu.Hankei)
			SoundPlayer.playAt(Config.HashiOchi.Oto, naka)
		end
	end)
end

function HashiOchiController.start()
	-- サーバーは、区画の名前を先に、時刻を後に書く
	workspace:GetAttributeChangedSignal(AT_ATTRIBUTE):Connect(miru)
	if workspace:GetAttribute(AT_ATTRIBUTE) ~= nil then
		miru()
	end
	-- 窓口の MisebaHashi（見せ場だけをもう 1 度）
	workspace:GetAttributeChangedSignal(HashiOchi.MOU_ATTRIBUTE):Connect(function()
		local kukaku, at = workspace:GetAttribute(KUKAKU_ATTRIBUTE), workspace:GetAttribute(HashiOchi.MOU_ATTRIBUTE)
		if type(kukaku) == "string" and type(at) == "number" then
			misebaWoMatsu(kukaku, at, function()
				return workspace:GetAttribute(HashiOchi.MOU_ATTRIBUTE) ~= at
			end)
		end
	end)
end

return HashiOchiController
