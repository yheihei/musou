--!strict
-- 戦闘中に橋が落ちる様子（#666）を、自分の画面に出す。いつ・どこの橋かは、サーバーの HashiService が workspace の Attribute
-- （区画の名前 HashiOchiKukaku と、爆ぜる時刻 HashiOchiAt。サーバーの時計）で知らせる。
--
-- - 爆ぜる Yokoku 秒前から、橋に火花を散らす。爆ぜる時に、勝った後のシーンの Kuzusu と同じ崩れ方（ShiinDogu.kuzusu）と爆発の輪
--   （BakuhatsuController.dasu）を出し、音を鳴らす。値は Config.luau の HashiOchi 節
-- - Attribute が消えたら（待機中に戻った・出撃し直した・窓口で戻した）、火花を消し、落とした部品を元の位置へ戻す
-- - 爆ぜてから読み込んだ人には崩れ方を出さない（サーバーが橋を透明にしている）
-- - 区画に橋の Model が無ければ何も出さない（灰箱）
-- - 見せ場（#674。workspace の MISEBA_ATTRIBUTE が true）なら、上の崩れ方の代わりに、導火線の火から水柱までの絵（HashiKuzure）と
--   カメラ（HashiMiseba）を出し、曲を下げ、川に残骸を残す（HashiZangai）。最後の見せ場でカメラを奪ったかは、このモジュールの
--   Attribute の SaigoMiseba（Ok か、奪わなかった理由）に書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HashiOchi = require(ReplicatedStorage.Shared.HashiOchi)
local KukakuDogu = require(ReplicatedStorage.Shared.KukakuDogu)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local BgmOnryo = require(script.Parent.Parent.BgmOnryo)
local HashiKuzure = require(script.Parent.Parent.HashiKuzure)
local HashiMiseba = require(script.Parent.Parent.HashiMiseba)
local HashiZangai = require(script.Parent.Parent.HashiZangai)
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

-- 見せ場の曲の下げ方の名前（予兆の間の下げと、カメラを奪う間の無音）
local KYOKU = "HashiOchi"
local KYOKU_MA = "HashiOchiMa"
-- 爆ぜる時刻をこれだけ過ぎてから知った人には、崩れる絵を出さない（秒）
local OSOI = 0.3
-- 見せ場の絵と、曲を切る予約
local enshutsu: HashiKuzure.Enshutsu? = nil
local kyokuYotei: thread? = nil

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

-- 見せ場（#674）の曲を下げ、カメラが替わる間だけ切って、手元へ戻る時に戻す
local function kyokuWoSageru(nokori: number)
	local def = Config.HashiOchi.Miseba
	local k = def.Kyoku
	if nokori > def.Mae then
		BgmOnryo.sageru(KYOKU, k.Bai, k.Iri, math.max(nokori - def.Mae - k.Iri, 0) + 0.5, k.Modoshi)
	end
	return task.delay(math.max(nokori - def.Mae, 0), function()
		BgmOnryo.sageru(KYOKU_MA, 0, k.Ma, math.max(math.min(nokori, def.Mae) + def.Ato - k.Ma, 0), k.Modoshi)
	end)
end

-- 見せ場を予定する。at は爆ぜる時刻、utsushi は橋の写しで見せるか（窓口）、chigau は待つ間に予定が替わったか。
-- 橋か置き場所が無ければ false（呼ぶ側が今までの崩れ方を出す）
local function misebaWoYotei(kukaku: string, at: number, utsushi: boolean, chigau: () -> boolean): boolean
	local basho = HashiMiseba.bashoOf()
	local model = hashiOf(kukaku)
	if not basho or not model then
		script:SetAttribute("SaigoMiseba", if basho then "HashiNashi" else "BashoNashi")
		return false
	end
	local def = Config.HashiOchi.Miseba
	local nokori = at - workspace:GetServerTimeNow()
	task.delay(math.max(nokori - def.Kyoku.Mae, 0), function()
		if not chigau() then
			kyokuYotei = kyokuWoSageru(at - workspace:GetServerTimeNow())
		end
	end)
	task.delay(math.max(nokori - HashiKuzure.maeOf(), 0), function()
		if chigau() then
			return
		end
		if enshutsu then
			enshutsu.tomeru()
		end
		enshutsu = HashiKuzure.hajimeru(model, basho, at, utsushi)
	end)
	task.delay(math.max(nokori - def.Mae, 0), function()
		if not chigau() then
			script:SetAttribute("SaigoMiseba", HashiMiseba.kamera(at, model:GetBoundingBox().Position) or "Ok")
		end
	end)
	if not utsushi then
		task.delay(math.max(nokori, 0), function()
			if not chigau() then
				HashiZangai.dasu(HashiKuzure.wakuOf(model, basho), at)
			end
		end)
	end
	return true
end

-- 見せ場の途中でも、カメラと操作と曲を返し、絵を片付けて橋を戻す
local function misebaWoYameru()
	MisebaMa.owaru()
	if enshutsu then
		enshutsu.tomeru()
		enshutsu = nil
	end
	if kyokuYotei then
		pcall(task.cancel, kyokuYotei)
		kyokuYotei = nil
	end
	BgmOnryo.modosu(KYOKU, Config.HashiOchi.Miseba.Kyoku.Modoshi)
	BgmOnryo.modosu(KYOKU_MA, Config.HashiOchi.Miseba.Kyoku.Modoshi)
	HashiZangai.kesu()
end

local function miru()
	kai += 1
	local ima = kai
	local kukaku, at = workspace:GetAttribute(KUKAKU_ATTRIBUTE), workspace:GetAttribute(AT_ATTRIBUTE)
	if type(kukaku) ~= "string" or type(at) ~= "number" then
		hibanaWoKesu()
		misebaWoYameru()
		if otoshita then
			otoshita = false
			ShiinDogu.modosu()
		end
		return
	end
	local nokori = at - workspace:GetServerTimeNow()
	if workspace:GetAttribute(HashiOchi.MISEBA_ATTRIBUTE) == true then
		if nokori < -OSOI then
			-- 爆ぜた後に読み込んだ人には、残骸だけを出す。橋の Model が後から届くこともあるので待つ
			task.spawn(function()
				local basho = HashiMiseba.bashoOf()
				local model = hashiOf(kukaku)
				while basho and not model and kai == ima do
					task.wait(1)
					model = hashiOf(kukaku)
				end
				if basho and model and kai == ima then
					HashiZangai.dasu(HashiKuzure.wakuOf(model, basho), at)
				end
			end)
			return
		elseif misebaWoYotei(kukaku, at, false, function()
			return kai ~= ima
		end) then
			return
		end
	end
	if nokori < -Config.HashiOchi.Kuzureru then
		return
	end
	task.delay(math.max(nokori - Config.HashiOchi.Yokoku, 0), function()
		local model = hashiOf(kukaku)
		if kai == ima and model and at > workspace:GetServerTimeNow() then
			hibanaWoDasu(model)
		end
	end)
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
	-- 窓口の MisebaHashi（見せ場だけをもう 1 度。橋の写しで見せる）
	workspace:GetAttributeChangedSignal(HashiOchi.MOU_ATTRIBUTE):Connect(function()
		local kukaku, at = workspace:GetAttribute(KUKAKU_ATTRIBUTE), workspace:GetAttribute(HashiOchi.MOU_ATTRIBUTE)
		if type(kukaku) == "string" and type(at) == "number" then
			misebaWoYotei(kukaku, at, true, function()
				return workspace:GetAttribute(HashiOchi.MOU_ATTRIBUTE) ~= at
			end)
		end
	end)
end

return HashiOchiController
