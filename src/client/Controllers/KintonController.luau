--!strict
-- 金鬼の金遁の見た目（#107 #141 の PM判断 2026-11-02 17:53「今の周囲の棒状のものではなく、包丁と読める形・演出」）。判定の輪に合わせて
-- 包丁を内から外へ地面から抜き、締めの判定に合わせて大きな牛刀で1周払う。形と配置と動きの計算は KintonMitame.luau、値は Config.luau の
-- KintonMitame 節。判定と命中はサーバーだけが決め、ここは見た目だけ。サーバーは描かず（複製しない）、新しい Remote は使わず、プレイヤーの
-- キャラクターの行動の Attribute（Action・ActionDuration・ActionStartedAt）をサーバーの時間軸（GetServerTimeNow）で読む。
--
-- - 自分とほかのプレイヤーのキャラクターを Heartbeat の接続1つで見回り、金遁を始めたら（ActionStartedAt が変わったら）予定を引く
-- - 判定の時刻に、そのときの体の位置を中心に輪の包丁を地面から抜く。抜けた瞬間は焼けた鉄の色で、短く冷めて鋼になる（鍛冶の焼き入れ）。
--   根元の地面には割れ目と火花を出す。カメラとプレイヤーの間の包丁は透かし、カメラのすぐ前の包丁は隠す
-- - 判定の時刻を過ぎてから知った包丁は、抜け始めてからの秒の所から出し、終わっていれば出さない
-- - 大きな牛刀はカメラの向こう側に構え（刃の全面を見せる）、切っ先の星を光らせて1周払い、締めの判定の時刻に回り切る。払いの帯（Trail）が
--   判定の円を塗る。回り切った時刻に立っている輪の包丁は真上へ打ち上げ、刃から火花を散らす
-- - サーバーは判定の時刻までに行動が変わっていたら判定を出さない。ここも、締めの判定の前に行動が変わったか、体が無くなったか倒れたら、
--   次の輪と大きな牛刀を出さず、立っている包丁を沈める
-- - 部品は固定し、当たり判定・接触・空間クエリ（カメラの寄りを含む）・影から外す。Heartbeat が止まっても残らないよう Debris にも渡す。
--   同時に出す部品は BuhinJogen までで、超える包丁は出さない
-- - 確かめる用に、workspace の Folder の KintonMitame（自分の画面にだけある）に輪の包丁を Hocho、大きな牛刀を Okina の名前で置き、
--   包丁の Attribute に、輪（Wa）・根元と切っ先の水平の距離（Moto・Saki）・全長（Nagasa）を、大きな牛刀の Attribute に、締めの判定の半径
--   （Saki）・全長（Nagasa）・今の切っ先の水平の距離（Ima）を、Folder の Attribute に、始めた奥義の数（Kaisu）・
--   出した包丁の数（Hocho）・大きな牛刀の数（Okina）・出さなかった包丁の数（Owatte は知ったときに終わっていた、Yameta は技が止まった、
--   Jogen は上限を超えた）・同時に出した部品の数の最大（BuhinSaidai）を書く

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local KintonMitame = require(ReplicatedStorage.Shared.KintonMitame)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)

local KintonController = {}

local DEF = Config.KintonMitame
local FOLDER_NAME = "KintonMitame"
local HOCHO_NAME = "Hocho"
local OKINA_NAME = "Okina"
local NETSU_NAME = "Netsu"
-- 焼ける円の直径の下限（Part の大きさの下限より少し大きく）
local NETSU_SAISHO = 0.1
local WARE_NAME = "Ware"
-- 地面を探す範囲（スタッド）
local JIMEN_ABOVE = 5
local JIMEN_BELOW = 50
-- 火花の秒と速さと広がり（度）と重力（スタッド/秒^2）と大きさ（スタッド）
local HIBANA_LIFETIME = NumberRange.new(0.25, 0.5)
local HIBANA_SPEED = NumberRange.new(10, 24)
local HIBANA_SPREAD = Vector2.new(35, 35)
local HIBANA_GRAVITY = Vector3.new(0, -60, 0)
local HIBANA_SIZE = 0.55
-- Heartbeat が止まったときに消すまでの余り（秒）
local DEBRIS_AMARI = 0.5

local function iroOf(name: string): Color3
	local iro = DEF.Iro[name]
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

-- 焼けた鉄の色から鋼へ冷ます部品
type Hagane = {
	part: BasePart,
	iro: Color3,
}

type Kai = {
	character: Model,
	hajime: number,
	yotei: KintonMitame.Yotei,
	-- 次に出す輪の番号
	tsugi: number,
	yameta: boolean,
	uchiageta: boolean,
	netsu: BasePart?,
	okina: Okina?,
	okinaDeta: boolean,
	kirari: number,
	hibanaDeta: boolean,
}

type Hocho = {
	kai: Kai,
	model: Model,
	parts: { BasePart },
	hagane: { Hagane },
	-- 落ち着いた所
	sue: CFrame,
	-- 沈めている深さ（スタッド）
	takasa: number,
	-- 抜け始めるサーバーの時刻と、打ち上げる時刻、途中で沈め始める秒
	at: number,
	uchiage: number?,
	nokori: number?,
	zure: number,
	-- 透かしている濃さ（LocalTransparencyModifier）
	toumei: number,
}

type Okina = {
	model: Model,
	parts: { BasePart },
	hagane: { Hagane },
	center: Vector3,
	kamae: number,
	trail: Trail,
	hibana: ParticleEmitter,
	kirari: ParticleEmitter,
}

local container: Folder? = nil
local genkei: { [string]: Model } = {}
local lastHajime: { [Model]: number } = {}
local kaiList: { Kai } = {}
local hochoList: { Hocho } = {}
local kazu: { [string]: number } =
	{ Kaisu = 0, Hocho = 0, Okina = 0, Owatte = 0, Yameta = 0, Jogen = 0, BuhinSaidai = 0 }
-- 今出している部品の数
local ikiteiru = 0

local function folderOf(): Folder
	local folder = container
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	for name, value in kazu do
		created:SetAttribute(name, value)
	end
	created.Parent = workspace
	container = created
	return created
end

local function count(name: string, amount: number?)
	kazu[name] += amount or 1
	folderOf():SetAttribute(name, kazu[name])
end

-- 部品を固定し、当たり判定・接触・空間クエリ・影から外す
local function koteiSuru(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function materialOf(iro: string): Enum.Material
	if iro == "Ha" then
		return Enum.Material.Neon
	elseif iro == "Tsuka" then
		return Enum.Material.Wood
	end
	return Enum.Material.Metal
end

-- 全長 nagasa の包丁の写す元。柄尻が Model のピボットで、部品は固定して当たり判定・接触・空間クエリ・影から外す
local function genkeiOf(nagasa: number, okina: boolean): Model
	local key = `{nagasa}:{okina}`
	local cached = genkei[key]
	if cached then
		return cached
	end
	local model = Instance.new("Model")
	for _, def in KintonMitame.katachiOf(nagasa, okina) do
		local part: BasePart = if def.kind == "Wedge" then Instance.new("WedgePart") else Instance.new("Part")
		part.Name = def.name
		part.Size = def.size :: any
		local cframe = CFrame.new(def.position :: any)
		if def.flip then
			cframe *= CFrame.Angles(0, 0, math.pi)
		end
		if def.tilt ~= 0 then
			cframe *= CFrame.Angles(def.tilt, 0, 0)
		end
		part.CFrame = cframe
		part.Color = iroOf(def.iro)
		part.Material = materialOf(def.iro)
		part:SetAttribute("Hagane", def.hagane)
		koteiSuru(part)
		part.Parent = model
	end
	model.WorldPivot = CFrame.identity
	genkei[key] = model
	return model
end

-- 写した包丁の部品と、冷ます部品。冷ます部品は焼けた鉄の色で始める
-- 今のカメラから見た、位置 position の包丁の透かす濃さ。fallback は見ている人の体が無いときの奥行きの基準の位置
local function temaeNow(position: Vector3, fallback: Vector3): number
	local camera = workspace.CurrentCamera
	if not camera then
		return 0
	end
	local cf = camera.CFrame
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local kara = position - cf.Position
	local look = cf.LookVector
	return KintonMitame.temaeOf(
		kara:Dot(look),
		((if root then root.Position else fallback) - cf.Position):Dot(look),
		kara:Dot(cf.RightVector)
	)
end

local function buhinOf(model: Model, toumei: number): ({ BasePart }, { Hagane })
	local parts: { BasePart } = {}
	local hagane: { Hagane } = {}
	local atsui = iroOf("Atsui")
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(parts, child)
			child.LocalTransparencyModifier = toumei
			if child:GetAttribute("Hagane") == true then
				table.insert(hagane, { part = child, iro = child.Color })
				child.Color = atsui
				child.Material = Enum.Material.Neon
			end
		end
	end
	return parts, hagane
end

-- 抜け始めてから t 秒の熱さで、冷ます部品の色と材質を替える。冷め切ったら一覧を空にして、次のコマから触らない
local function samasu(hagane: { Hagane }, t: number, bai: number)
	if #hagane == 0 then
		return
	end
	local atsusa = KintonMitame.atsusaOf(t, bai)
	local atsui = iroOf("Atsui")
	for _, item in hagane do
		item.part.Color = item.iro:Lerp(atsui, atsusa)
		if atsusa < 0.5 then
			item.part.Material = Enum.Material.Metal
		end
	end
	if atsusa <= 0 then
		table.clear(hagane)
	end
end

local function hibanaOf(spread: Vector2?): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = HIBANA_LIFETIME
	emitter.Speed = HIBANA_SPEED
	emitter.SpreadAngle = spread or HIBANA_SPREAD
	emitter.Acceleration = HIBANA_GRAVITY
	emitter.Drag = 1
	emitter.Color = ColorSequence.new(iroOf("Hibana"), iroOf("HibanaSaki"))
	emitter.Size = NumberSequence.new(HIBANA_SIZE, 0.05)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.EmissionDirection = Enum.NormalId.Top
	return emitter
end

-- (x, z) の地面の高さ。無ければ体の高さから JimenSage だけ下げる
local function jimenOf(x: number, y: number, z: number, excluded: { Instance }): number
	local hit = Ground.raycast(Vector3.new(x, y + JIMEN_ABOVE, z), Vector3.new(0, -JIMEN_BELOW, 0), excluded)
	return if hit then hit.Position.Y else y - DEF.JimenSage
end

-- 包丁の根元の地面の割れ目と火花
local function wareru(position: Vector3, soto: Vector3, haba: number)
	local def = DEF.Ware
	local part = Instance.new("Part")
	part.Name = WARE_NAME
	part.Size = Vector3.new(haba + def.Yoyu, def.Atsumi, def.Okuyuki)
	part.CFrame = CFrame.lookAt(position, position + soto)
	part.Color = iroOf("Ware")
	part.Material = Enum.Material.Neon
	part.Transparency = def.Toumei
	koteiSuru(part)
	local emitter = hibanaOf()
	emitter.Parent = part
	part.Parent = folderOf()
	emitter:Emit(def.Hibana)
	TweenService:Create(part, TweenInfo.new(def.Byo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
	}):Play()
	Debris:AddItem(part, def.Byo + HIBANA_LIFETIME.Max)
end

-- 輪 wa の包丁を地面から抜く。now はサーバーの時刻
local function waWoDasu(kai: Kai, wa: KintonMitame.WaYotei, root: BasePart, now: number)
	local bai = kai.yotei.bai
	local at = kai.hajime + wa.at
	local center = root.Position
	local excluded = Ground.excludedOf()
	local camera = workspace.CurrentCamera
	local cameraCFrame = if camera then camera.CFrame else nil
	local kosu = #KintonMitame.katachiOf(wa.nagasa) + 1
	local nagasa = wa.nagasa
	local takasaBun = nagasa * math.sin(KintonMitame.mizuheiOf())
	local haba = DEF.Katachi.Haba * nagasa
	for _, haichi in KintonMitame.haichiOf(wa) do
		if ikiteiru + kosu > DEF.BuhinJogen then
			count("Jogen")
			continue
		end
		local soto: Vector3 = KintonMitame.sotoOf(haichi.kaku) :: any
		local x = center.X + soto.X * haichi.moto
		local z = center.Z + soto.Z * haichi.moto
		local jimen = jimenOf(x, center.Y, z, excluded)
		local position = Vector3.new(x, jimen + DEF.Uki, z)
		local toCamera = if cameraCFrame then cameraCFrame.Position - position else Vector3.zero
		local right, up, back = KintonMitame.jikuOf(haichi.kaku, haichi.mizuhei, toCamera :: any)
		local sue = CFrame.fromMatrix(position, right :: any, up :: any, back :: any)
		local toumei = temaeNow(position, center)
		local model = genkeiOf(nagasa, false):Clone()
		model.Name = HOCHO_NAME
		model:SetAttribute("Wa", wa.bango)
		model:SetAttribute("Moto", haichi.moto)
		model:SetAttribute("Saki", haichi.saki)
		model:SetAttribute("Nagasa", nagasa)
		local parts, hagane = buhinOf(model, toumei)
		local takasa = takasaBun + DEF.Uki
		local zure = KintonMitame.ageOf(now - at, takasa, bai)
		model:PivotTo(sue + Vector3.new(0, zure, 0))
		model.Parent = folderOf()
		wareru(Vector3.new(x, jimen, z), soto, haba)
		ikiteiru += kosu
		count("Hocho")
		table.insert(hochoList, {
			kai = kai,
			model = model,
			parts = parts,
			hagane = hagane,
			sue = sue,
			takasa = takasa,
			at = at,
			uchiage = nil,
			nokori = nil,
			zure = zure,
			toumei = toumei,
		})
		-- 動かすのが止まっても消す
		Debris:AddItem(model, (DEF.Nokori + DEF.Shizumi + DEF.Tobi.Byo) * bai + DEBRIS_AMARI)
	end
	count("BuhinSaidai", math.max(ikiteiru - kazu.BuhinSaidai, 0))
end

-- 輪の包丁を今の時刻 now へ動かす。終わったら false
local function hochoWoUgokasu(item: Hocho, now: number): boolean
	if item.model.Parent == nil then
		return false
	end
	local bai = item.kai.yotei.bai
	local t = now - item.at
	samasu(item.hagane, t, bai)
	local uchiage = item.uchiage
	if uchiage and now >= uchiage then
		local age, kaiten, toumei, owari = KintonMitame.tobiOf(now - uchiage, bai)
		if owari then
			return false
		end
		item.model:PivotTo(
			CFrame.new(item.sue.Position + Vector3.new(0, age, 0)) * CFrame.Angles(0, kaiten, 0) * item.sue.Rotation
		)
		for _, part in item.parts do
			part.Transparency = toumei
		end
		return true
	end
	local zure, owari = KintonMitame.ageOf(t, item.takasa, bai, item.nokori)
	if owari then
		return false
	end
	if zure ~= item.zure then
		item.zure = zure
		item.model:PivotTo(item.sue + Vector3.new(0, zure, 0))
	end
	-- 奥義の途中でカメラを回しても、すぐ前に来た包丁で画面を塞がない
	local toumei = temaeNow(item.sue.Position, item.sue.Position)
	if toumei ~= item.toumei then
		item.toumei = toumei
		for _, part in item.parts do
			part.LocalTransparencyModifier = toumei
		end
	end
	return true
end

-- 足元の地面に焼ける円を置く（1人の奥義に1つなので、部品の数の上限は見ない）
local function netsuWoDasu(kai: Kai, root: BasePart, t: number): BasePart
	local position = root.Position
	local part = Instance.new("Part")
	part.Name = NETSU_NAME
	part.Shape = Enum.PartType.Cylinder
	part.CFrame = CFrame.new(position.X, jimenOf(position.X, position.Y, position.Z, Ground.excludedOf()), position.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	part.Color = iroOf("Ware")
	part.Material = Enum.Material.Neon
	koteiSuru(part)
	part.Parent = folderOf()
	Debris:AddItem(part, kai.yotei.netsuKie - t + DEBRIS_AMARI)
	kai.netsu = part
	return part
end

-- 足元の地面が焼ける円を、行動の開始から t 秒の大きさと濃さにする
local function netsuWoUgokasu(kai: Kai, root: BasePart, t: number)
	local yotei = kai.yotei
	local def = DEF.Netsu
	if t < yotei.netsuKara or t >= yotei.netsuKie then
		if kai.netsu then
			kai.netsu:Destroy()
			kai.netsu = nil
		end
		return
	end
	local part = kai.netsu or netsuWoDasu(kai, root, t)
	local hiro = math.clamp((t - yotei.netsuKara) / math.max(yotei.netsuMade - yotei.netsuKara, 1e-3), 0, 1)
	local kie = math.clamp((t - yotei.netsuMade) / math.max(yotei.netsuKie - yotei.netsuMade, 1e-3), 0, 1)
	local chokkei = math.max(def.Hankei * 2 * (1 - (1 - hiro) ^ 2), NETSU_SAISHO)
	part.Size = Vector3.new(def.Atsumi, chokkei, chokkei)
	part.Transparency = def.Toumei + (1 - def.Toumei) * kie
end

-- 大きな牛刀を出す。カメラの向こう側に構え、切っ先と柄尻の間に払いの帯を引く
local function okinaWoDasu(kai: Kai, root: BasePart): Okina?
	local yotei = kai.yotei.okina
	if ikiteiru + #KintonMitame.katachiOf(yotei.nagasa, true) > DEF.BuhinJogen then
		count("Jogen")
		return nil
	end
	local camera = workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else root.CFrame.LookVector
	local kamae = math.atan2(look.Z, look.X) + math.rad(DEF.Okina.KamaeKaku)
	local model = genkeiOf(yotei.nagasa, true):Clone()
	model.Name = OKINA_NAME
	model:SetAttribute("Saki", yotei.hankei)
	model:SetAttribute("Nagasa", yotei.nagasa)
	local parts, hagane = buhinOf(model, 0)
	local tsuka = model:FindFirstChild("Tsuka") :: BasePart
	local mi = model:FindFirstChild("Mi") :: BasePart
	-- 写した直後の部品はピボットが原点の所にある。帯の端と星の位置は柄尻を原点にした所から部品の座標へ直す
	local haba = DEF.Katachi.Haba * yotei.nagasa
	local moto = Instance.new("Attachment")
	moto.Name = "Moto"
	moto.CFrame = tsuka.CFrame:ToObjectSpace(CFrame.new(0, -haba / 2, 0))
	moto.Parent = tsuka
	local saki = Instance.new("Attachment")
	saki.Name = "Saki"
	saki.CFrame = tsuka.CFrame:ToObjectSpace(CFrame.new(0, 0, -yotei.nagasa))
	saki.Parent = tsuka
	local def = DEF.Okina
	local trail = Instance.new("Trail")
	trail.Attachment0 = moto
	trail.Attachment1 = saki
	trail.Enabled = false
	trail.FaceCamera = false
	trail.Lifetime = def.Kiseki.Nokori
	trail.MinLength = 0
	trail.LightEmission = def.Kiseki.Hikari
	trail.LightInfluence = 0
	trail.Color = ColorSequence.new(Color3.fromRGB(def.Kiseki.Iro[1], def.Kiseki.Iro[2], def.Kiseki.Iro[3]))
	trail.Transparency = NumberSequence.new(def.Kiseki.Toumei, 1)
	trail.Parent = tsuka
	local hibana = hibanaOf(Vector2.new(70, 70))
	hibana.Parent = mi
	local kirari = Instance.new("ParticleEmitter")
	kirari.Rate = 0
	kirari.Lifetime = NumberRange.new(def.Kirari.Byo * kai.yotei.bai)
	kirari.Speed = NumberRange.new(0)
	kirari.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, def.Kirari.Okisa),
		NumberSequenceKeypoint.new(1, 0),
	})
	kirari.Rotation = NumberRange.new(0, 90)
	kirari.LightEmission = 1
	kirari.LightInfluence = 0
	kirari.Color = ColorSequence.new(iroOf("Ha"))
	kirari.Parent = saki
	model.Parent = folderOf()
	ikiteiru += #parts
	count("Okina")
	count("BuhinSaidai", math.max(ikiteiru - kazu.BuhinSaidai, 0))
	Debris:AddItem(model, yotei.owari - yotei.deru + DEBRIS_AMARI)
	return {
		model = model,
		parts = parts,
		hagane = hagane,
		center = root.Position,
		kamae = kamae,
		trail = trail,
		hibana = hibana,
		kirari = kirari,
	}
end

local function okinaWoKesu(kai: Kai)
	local okina = kai.okina
	if okina then
		kai.okina = nil
		ikiteiru -= #okina.parts
		okina.model:Destroy()
	end
end

-- 大きな牛刀を行動の開始から t 秒の所へ動かす
local function okinaWoUgokasu(kai: Kai, okina: Okina, t: number)
	local yotei = kai.yotei.okina
	local jotai = KintonMitame.okinaOf(yotei, t, okina.kamae)
	if not jotai or okina.model.Parent == nil then
		okinaWoKesu(kai)
		return
	end
	samasu(okina.hagane, t - yotei.deru, kai.yotei.bai)
	local soto: Vector3 = KintonMitame.sotoOf(jotai.kaku) :: any
	local position = okina.center + soto * DEF.Okina.Hankei + Vector3.new(0, jotai.age, 0)
	local right, up, back = KintonMitame.jikuOf(jotai.kaku, jotai.mizuhei)
	okina.model:PivotTo(CFrame.fromMatrix(position, right :: any, up :: any, back :: any))
	okina.model:SetAttribute("Ima", jotai.saki)
	okina.trail.Enabled = jotai.harau
	if jotai.toumei > 0 then
		for _, part in okina.parts do
			part.Transparency = jotai.toumei
		end
	end
	-- 切っ先の星は、払う直前と余韻の終わりに1回ずつ
	local kirariMae = DEF.Okina.Kirari.Mae * kai.yotei.bai
	if kai.kirari == 0 and t >= yotei.harai - kirariMae then
		kai.kirari = 1
		okina.kirari:Emit(1)
	elseif kai.kirari == 1 and t >= yotei.yoin - kirariMae then
		kai.kirari = 2
		okina.kirari:Emit(1)
	end
	if not kai.hibanaDeta and t >= yotei.shime then
		kai.hibanaDeta = true
		okina.hibana:Emit(DEF.Okina.Hibana)
	end
end

-- 締めの判定の前に技が止まった。次の輪と大きな牛刀を出さず、立っている包丁を沈める
local function yameru(kai: Kai, now: number)
	if kai.yameta then
		return
	end
	kai.yameta = true
	for index = kai.tsugi, #kai.yotei.wa do
		count("Yameta", kai.yotei.wa[index].kazu)
	end
	kai.tsugi = #kai.yotei.wa + 1
	okinaWoKesu(kai)
	if kai.netsu then
		kai.netsu:Destroy()
		kai.netsu = nil
	end
	for _, item in hochoList do
		if item.kai == kai and not item.uchiage then
			local t = now - item.at
			if t < DEF.Nokori * kai.yotei.bai then
				item.nokori = t
			end
		end
	end
end

-- キャラクターの ID。見た目を当てた後はキャラクターの Attribute に、その前は Player の Attribute にある
local function characterIdOf(character: Model, player: Player): string
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

local function shiru(character: Model, player: Player, hajime: number)
	if character:GetAttribute("Action") ~= "Ougi" then
		return
	end
	local id = characterIdOf(character, player)
	local definition = Characters.get(id)
	if not definition or definition.ougi ~= KintonMitame.OUGI then
		return
	end
	local duration = character:GetAttribute("ActionDuration")
	local timeline = KogekiYotei.of(id, "Ougi", nil, if type(duration) == "number" then duration else nil)
	local yotei = timeline and KintonMitame.yoteiOf(timeline)
	if not yotei then
		return
	end
	count("Kaisu")
	table.insert(kaiList, {
		character = character,
		hajime = hajime,
		yotei = yotei,
		tsugi = 1,
		yameta = false,
		uchiageta = false,
		netsu = nil,
		okina = nil,
		okinaDeta = false,
		kirari = 0,
		hibanaDeta = false,
	})
end

-- プレイヤーのキャラクターの ActionStartedAt の変化を見る
local function mimawaru(now: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hajime = character and character:GetAttribute("ActionStartedAt")
		if character and character.Parent and type(hajime) == "number" and lastHajime[character] ~= hajime then
			local previous = lastHajime[character]
			lastHajime[character] = hajime
			if previous then
				for _, kai in kaiList do
					if kai.character == character and hajime < kai.hajime + kai.yotei.okina.shime then
						yameru(kai, now)
					end
				end
			end
			shiru(character, player, hajime)
		end
	end
	-- 消えたキャラクター（出現し直した前の体・退出した人・読み込みから外れた体）は忘れる
	for character in lastHajime do
		if character.Parent == nil then
			lastHajime[character] = nil
		end
	end
end

-- 奥義1回を今の時刻 now へ進める。終わったら false
local function kaiWoSusumeru(kai: Kai, now: number): boolean
	local t = now - kai.hajime
	local yotei = kai.yotei
	local character = kai.character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if character.Parent == nil or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		yameru(kai, now)
		return false
	end
	if kai.yameta then
		return false
	end
	netsuWoUgokasu(kai, root, t)
	while kai.tsugi <= #yotei.wa and t >= yotei.wa[kai.tsugi].at do
		local wa = yotei.wa[kai.tsugi]
		kai.tsugi += 1
		if t - wa.at < (DEF.Nokori + DEF.Shizumi) * yotei.bai then
			waWoDasu(kai, wa, root, now)
		else
			count("Owatte", wa.kazu)
		end
	end
	local okinaYotei = yotei.okina
	if not kai.okinaDeta and t >= okinaYotei.deru and t < okinaYotei.owari then
		kai.okinaDeta = true
		kai.okina = okinaWoDasu(kai, root)
	end
	local okina = kai.okina
	if okina then
		okinaWoUgokasu(kai, okina, t)
	end
	-- 回り切った時刻に立っている輪の包丁を打ち上げる
	if not kai.uchiageta and t >= okinaYotei.shime then
		kai.uchiageta = true
		for _, item in hochoList do
			-- 締めの判定の時刻より前に沈み始めた包丁は沈むまま（コマの遅れで結果を変えないよう、締めの判定の時刻で比べる）
			local uchiage = kai.hajime + okinaYotei.shime
			if item.kai == kai and uchiage - item.at < DEF.Nokori * yotei.bai then
				item.uchiage = uchiage
			end
		end
	end
	return t < okinaYotei.owari or kai.netsu ~= nil
end

local function update()
	local now = workspace:GetServerTimeNow()
	mimawaru(now)
	if #kaiList > 0 then
		local nokori: { Kai } = {}
		for _, kai in kaiList do
			if kaiWoSusumeru(kai, now) then
				table.insert(nokori, kai)
			end
		end
		kaiList = nokori
	end
	if #hochoList > 0 then
		local nokori: { Hocho } = {}
		for _, item in hochoList do
			if hochoWoUgokasu(item, now) then
				table.insert(nokori, item)
			else
				ikiteiru -= #item.parts + 1
				item.model:Destroy()
			end
		end
		hochoList = nokori
	end
end

function KintonController.start()
	folderOf()
	RunService.Heartbeat:Connect(update)
end

return KintonController
