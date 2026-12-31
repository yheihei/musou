--!strict
-- 遠くに見える敵の大軍（#675）の描き手。見た目だけで、サーバーは触らない。列の表と計算は src/shared/Taigun.luau、値は
-- Config.luau の Taigun 節。
--
-- - 出撃したステージ（workspace の Attribute の Bgm.STAGE_ATTRIBUTE）に表があり、体が出撃した区画の中にいて、戦闘か決着の
--   フェーズの間、今の段（Dankai.IMA_ATTRIBUTE）で出ている列を、workspace の Folder（Taigun。この画面で作る）に置く。イベント
--   シーンに入ったら全部消す
-- - 流しているシーンに出す列（列の欄 scene。#692）がある時は、シーンの間、その列だけを出す。カメラから見て選び、カットの
--   切り替えに遅れないよう、毎コマ選び直して、浮かび上がらせずにすぐ出してすぐ消す。シーンが終わるか飛ばされたら、次の
--   コマで全部消す。地形を待っている列だけは、シーンの間も KANKAKU ごとに確かめ直す（毎コマ線を下ろさない）
-- - どの列をいつ・どこから見て・どの色で出すかは Taigun.luau（bamenOf・dasuOf・nunoIroOf）が決め、ここは描くだけ
-- - 決着の後（段の Attribute が空）は、前の段のまま
-- - 体が列の正面の近く（Config.Taigun.Chikai）まで来た間と、裏へ回った間は、その列を消す（Taigun.mieruKa）
-- - 地面の高さは、部品ごとに地形へ下へ線を下ろして決める（木や建物に乗せない）。地形がまだ届いていない列は置かず、次に
--   確かめる時にまた試す。列の欄 jimen があれば、線を下ろさずその高さに置く（地形が届くとは限らない遠くの列。#692）
-- - 1 つのフレームに組むのは 1 列まで。列は透明から浮かび上がり、消える時も薄れてから消す
-- - 動かすのは旗の布だけ（Config.Taigun.Koma 回/秒。workspace:BulkMoveTo で 1 回に書く）
-- - ステージ ID・段 ID では分けない
-- - 確認用に、Folder の Attribute に今の段の番号 Bango、出ている列の ID の並び Retsu、部品の数 Buhin、地形を待っている列の数
--   Machi、場面 Bamen（戦いは Sento、シーンは Shiin）を書く
-- - Studio では、テストプレイの間に workspace の Attribute の Taigun.TAMESHI_ATTRIBUTE へ列の並びの JSON を書くと、表の列に
--   足して出す（#692。ID が同じ列は置き換える。書き替えると組み直し、消すと表の列だけに戻る）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bgm = require(ReplicatedStorage.Shared.Bgm)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Keshiki = require(ReplicatedStorage.Shared.Keshiki)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local Taigun = require(ReplicatedStorage.Shared.Taigun)
local PartyClient = require(script.Parent.Parent.PartyClient)
local EventSceneController = require(script.Parent.EventSceneController)

local TaigunController = {}

local FOLDER = "Taigun"
-- 段・体の場所を確かめ直す間隔（秒）
local KANKAKU = 0.5
-- 地面を探す線の、区画の床からの始まりの高さと長さ
local SEN_UE = 400
local SEN_NAGASA = 800
-- 帯がこれより広ければ、両端の地面の高さに合わせて傾ける（スタッド）
local KATAMUKU_HABA = 6

type Nuno = { part: BasePart, moto: CFrame, haba: number, zure: number }
type Oita = {
	folder: Folder,
	parts: { BasePart },
	emitter: ParticleEmitter?,
	nuno: { Nuno },
	-- 見え方（0 で透明、1 で出きった）と、消しているところか
	koisa: number,
	kesu: boolean,
}
type Ima = {
	stage: string,
	retsuList: { Taigun.Retsu },
	danBango: { [string]: number },
	-- 今の段の番号（読めない間は前のまま）
	bango: number,
	bamen: Taigun.Bamen,
	folder: Folder,
	oita: { [string]: Oita },
	-- 地形を待っている列を、シーンの間に次に確かめ直す時刻（os.clock）
	matsu: { [string]: number },
}

local ima: Ima? = nil
-- 流しているイベントシーンの ID（EventSceneController）
local scene: string? = nil
-- 確認用に足す列（Studio だけ）の、読んだ文と中身
local tameshiText: unknown = nil
local tameshi: unknown = nil
local machi = 0
local koma = 0
-- 描くのに失敗したら、警告を 1 回出して止める（見た目だけの物で、毎回の失敗を繰り返さない）
local yameta = false

local function iroOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

local function zenbuKesu()
	local current = ima
	if current then
		ima = nil
		current.folder:Destroy()
	end
end

-- ステージ stage の列の表。Studio では確認用の列を足す
local function retsuListOf(stage: unknown): { Taigun.Retsu }?
	local list = Taigun.of(stage)
	if not RunService:IsStudio() then
		return list
	end
	local text = workspace:GetAttribute(Taigun.TAMESHI_ATTRIBUTE)
	local kawatta = text ~= tameshiText
	if kawatta then
		tameshiText = text
		zenbuKesu()
		local ok, deta = pcall(HttpService.JSONDecode, HttpService, text)
		tameshi = if ok then deta else nil
		if text ~= nil and not ok then
			warn(`TaigunController: {Taigun.TAMESHI_ATTRIBUTE} を JSON として読めなかった`)
		end
	end
	if type(tameshi) ~= "table" then
		return list
	end
	local zenbu, problems = Taigun.tameshiTasu(list, tameshi)
	if kawatta then
		for _, problem in problems do
			warn(`TaigunController: {Taigun.TAMESHI_ATTRIBUTE} の{problem}`)
		end
	end
	return zenbu
end

local function hajimeru(stage: string, retsuList: { Taigun.Retsu }, bamen: Taigun.Bamen): Ima
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = workspace
	local current: Ima = {
		stage = stage,
		retsuList = retsuList,
		danBango = Taigun.danBangoOf(stage),
		bango = 0,
		bamen = bamen,
		folder = folder,
		oita = {},
		matsu = {},
	}
	ima = current
	return current
end

-- 区画 kukaku の床の真ん中の上の面。床がまだ届いていなければ nil
local function gentenOf(kukaku: string): Vector3?
	local stages = workspace:FindFirstChild("Stages")
	local model = if stages then stages:FindFirstChild(kukaku) else nil
	local yuka = if model then model:FindFirstChild("Floor") else nil
	if not yuka or not yuka:IsA("BasePart") then
		return nil
	end
	return yuka.Position + Vector3.new(0, yuka.Size.Y / 2, 0)
end

-- 自分の体の場所。無い間（倒れて出直す間）は nil
local function karadaOf(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function hannaiKa(karada: Vector3): boolean
	local center = workspace:GetAttribute(Minimap.CENTER_ATTRIBUTE)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE)
	if typeof(center) ~= "Vector2" or typeof(size) ~= "Vector2" then
		return false
	end
	return Keshiki.hannaiOf(karada.X, karada.Z, center.X, center.Y, size.X, size.Y)
end

-- カメラの場所と向き（区画の床の真ん中 genten から）
local function kameraOf(genten: Vector3): Taigun.Me?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local basho, muki, gamen = camera.CFrame.Position - genten, camera.CFrame.LookVector, camera.ViewportSize
	return {
		x = basho.X,
		z = basho.Z,
		kamera = {
			mukiX = muki.X,
			mukiZ = muki.Z,
			yokoTan = math.tan(math.rad(camera.FieldOfView / 2)) * gamen.X / math.max(gamen.Y, 1),
		},
	}
end

local function kemuriOf(part: BasePart): ParticleEmitter
	local c = Config.Taigun.Tsuchikemuri
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(iroOf(c.Iro))
	emitter.Rate = c.Rate
	emitter.Lifetime = NumberRange.new(c.Jumyo[1], c.Jumyo[2])
	emitter.Speed = NumberRange.new(c.Hayasa[1], c.Hayasa[2])
	emitter.Size = NumberSequence.new(c.Okisa[1], c.Okisa[2])
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, c.Toumei),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-8, 8)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.LightInfluence = 1
	emitter.Parent = part
	return emitter
end

-- 列を組む。始めの見え方は koisa。地面が 1 か所でも読めなければ、何も作らず nil
local function kumu(retsu: Taigun.Retsu, genten: Vector3, koisa: number): Oita?
	local c = Config.Taigun
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local function jimenOf(yoko: number, mae: number): Vector3?
		local x, z = Taigun.ichiOf(retsu, yoko, mae)
		local takasa = Taigun.jimenOf(retsu, yoko)
		if takasa then
			return genten + Vector3.new(x, takasa, z)
		end
		local hit = workspace:Raycast(genten + Vector3.new(x, SEN_UE, z), Vector3.new(0, -SEN_NAGASA, 0), params)
		return if hit then hit.Position else nil
	end
	local muki = CFrame.Angles(0, math.rad(retsu.muki or 0), 0)
	local katachiList = Taigun.katachiOf(retsu)
	local okuBasho: { CFrame } = {}
	for index, katachi in katachiList do
		if katachi.haba > KATAMUKU_HABA then
			local hidari = jimenOf(katachi.yoko - katachi.haba / 2, katachi.mae)
			local migi = jimenOf(katachi.yoko + katachi.haba / 2, katachi.mae)
			if not hidari or not migi then
				return nil
			end
			local katamuki = math.atan2(migi.Y - hidari.Y, katachi.haba)
			okuBasho[index] = CFrame.new((hidari + migi) / 2) * muki * CFrame.Angles(0, 0, katamuki)
		else
			local jimen = jimenOf(katachi.yoko, katachi.mae)
			if not jimen then
				return nil
			end
			okuBasho[index] = CFrame.new(jimen) * muki
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = retsu.id
	local oita: Oita = { folder = folder, parts = {}, emitter = nil, nuno = {}, koisa = koisa, kesu = false }
	for index, katachi in katachiList do
		local kata = katachi.kata
		local part = Instance.new("Part")
		part.Name = kata
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		-- 土煙の台はいつも見えない
		part.Transparency = if kata == "Tsuchikemuri" then 1 else 1 - koisa
		part.Size = Vector3.new(katachi.haba, katachi.ue - katachi.shita, katachi.oku)
		local basho = okuBasho[index] * CFrame.new(0, (katachi.ue + katachi.shita) / 2, 0)
		if kata == "Hei" or kata == "Taimatsu" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		if kata == "Mure" then
			part.Color = iroOf(c.Mure.Iro)
		elseif kata == "Hei" then
			part.Color = iroOf(c.Hei.Iro)
		elseif kata == "Yari" or kata == "Sao" then
			part.Color = iroOf(c.Yari.Iro)
		elseif kata == "Nuno" then
			part.Color = iroOf(Taigun.nunoIroOf(retsu, katachi.zure))
			-- 竿の横に垂らす。揺れは竿を軸に回す
			table.insert(oita.nuno, { part = part, moto = basho, haba = katachi.haba, zure = katachi.zure })
			basho *= CFrame.new(katachi.haba / 2, 0, 0)
		elseif kata == "Taimatsu" then
			part.Material = Enum.Material.Neon
			part.Color = iroOf(c.Taimatsu.Iro)
		elseif kata == "Tsuchikemuri" then
			oita.emitter = kemuriOf(part)
		end
		part.CFrame = basho
		part.Parent = folder
		if kata ~= "Tsuchikemuri" then
			table.insert(oita.parts, part)
		end
	end
	return oita
end

-- 列 oita を、浮かび上がる途中でもすぐ出しきる
local function dashikiru(oita: Oita)
	if oita.koisa < 1 then
		oita.koisa = 1
		for _, part in oita.parts do
			part.Transparency = 0
		end
	end
end

-- 今の場面（戦いならステージ・段・体の場所、シーンならシーンの ID とカメラ）に合わせて、列を 1 つまで組み、いらない列を消し
-- 始める。まだ組む列が残っているか、シーンの間なら true（次のコマも確かめる）
local function koshin(): boolean
	local state = PartyClient.get()
	local phase = if state then state.phase else nil
	local stage = workspace:GetAttribute(Bgm.STAGE_ATTRIBUTE)
	local retsuList = retsuListOf(stage)
	local kukaku = workspace:GetAttribute(Keshiki.KUKAKU_ATTRIBUTE)
	local bamen = Taigun.bamenOf(retsuList, phase, scene)
	if not retsuList or type(stage) ~= "string" or type(kukaku) ~= "string" or not bamen then
		zenbuKesu()
		return false
	end
	local shiin = bamen == "Shiin"
	local karada = if shiin then nil else karadaOf()
	if karada and not hannaiKa(karada) then
		zenbuKesu()
		return false
	end
	local genten = gentenOf(kukaku)
	local me: Taigun.Me? = if not genten
		then nil
		elseif shiin then kameraOf(genten)
		elseif karada then { x = karada.X - genten.X, z = karada.Z - genten.Z }
		else nil
	-- 体が無い間は、出ている列をそのままにする
	if not me or not genten then
		return shiin
	end
	-- シーンの列は、戦いへ持ち越さない（戦いから入る時は、シーンにも出す列を組み直さずに続ける）
	if ima and (ima.stage ~= stage or (ima.bamen == "Shiin" and not shiin)) then
		zenbuKesu()
	end
	local current = ima or hajimeru(stage, retsuList, bamen)
	current.bamen = bamen
	current.bango = Taigun.bangoOf(current.danBango, workspace:GetAttribute(Dankai.IMA_ATTRIBUTE), current.bango)

	local erabareta = Taigun.dasuOf(current.retsuList, bamen, {
		bango = current.danBango,
		ima = current.bango,
		scene = scene,
		shotMita = EventSceneController.shotMita,
		me = me,
	}, function(id)
		local oita = current.oita[id]
		return oita ~= nil and not oita.kesu
	end)
	local iru: { [string]: boolean } = {}
	for _, retsu in erabareta do
		iru[retsu.id] = true
	end
	-- 消している列の部品も数に入れる（入れ替わりの間も、全部で上限を超えない）
	local buhin = 0
	for id, oita in current.oita do
		oita.kesu = not iru[id]
		if shiin then
			-- カットが替わった後に、薄れていく列や浮かび上がる列を見せない
			if oita.kesu then
				current.oita[id] = nil
				oita.folder:Destroy()
				continue
			end
			dashikiru(oita)
		end
		buhin += #oita.folder:GetChildren()
	end
	local kunda, nokori, machiKazu = false, false, 0
	local jikoku = os.clock()
	for _, retsu in erabareta do
		if current.oita[retsu.id] then
			continue
		end
		if kunda then
			nokori = true
			break
		end
		if buhin + Taigun.buhinOf(retsu) > Config.Taigun.GokeiJogen then
			break
		end
		if shiin and jikoku < (current.matsu[retsu.id] or 0) then
			machiKazu += 1
			continue
		end
		local oita = kumu(retsu, genten, if shiin then 1 else 0)
		if oita then
			oita.folder.Parent = current.folder
			current.oita[retsu.id] = oita
			buhin += Taigun.buhinOf(retsu)
			kunda = true
		else
			current.matsu[retsu.id] = jikoku + KANKAKU
			machiKazu += 1
		end
	end
	local narabi = {}
	for id in current.oita do
		table.insert(narabi, id)
	end
	table.sort(narabi)
	current.folder:SetAttribute("Bango", current.bango)
	current.folder:SetAttribute("Retsu", table.concat(narabi, ","))
	current.folder:SetAttribute("Buhin", buhin)
	current.folder:SetAttribute("Machi", machiKazu)
	current.folder:SetAttribute("Bamen", bamen)
	return nokori or shiin
end

-- 列の浮かび上がりと消えるところ、旗の布の揺れを、dt 秒ぶん進める
local function ugokasu(current: Ima, dt: number)
	local c = Config.Taigun
	local kaku = os.clock() * math.pi * 2 / c.Hata.YureByo
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	for id, oita in current.oita do
		local mae = oita.koisa
		oita.koisa = math.clamp(mae + (if oita.kesu then -dt else dt) / c.FadeByo, 0, 1)
		if oita.kesu and oita.koisa <= 0 then
			current.oita[id] = nil
			oita.folder:Destroy()
			continue
		end
		if oita.koisa ~= mae then
			for _, part in oita.parts do
				part.Transparency = 1 - oita.koisa
			end
		end
		if oita.emitter then
			oita.emitter.Enabled = not oita.kesu
		end
		for _, nuno in oita.nuno do
			local furi = math.rad(c.Hata.Yure) * math.sin(kaku + nuno.zure * math.pi * 2)
			table.insert(parts, nuno.part)
			table.insert(cframes, nuno.moto * CFrame.Angles(0, furi, 0) * CFrame.new(nuno.haba / 2, 0, 0))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function TaigunController.start()
	EventSceneController.started:Connect(function(sceneId: string)
		scene = sceneId
		-- このシーンに出す列があれば、確かめる間隔を待たずに出す
		if Taigun.bamenOf(retsuListOf(workspace:GetAttribute(Bgm.STAGE_ATTRIBUTE)), nil, sceneId) then
			machi = 0
		end
	end)
	EventSceneController.stopped:Connect(function()
		scene = nil
	end)
	RunService.Heartbeat:Connect(function(dt: number)
		if yameta then
			return
		end
		machi -= dt
		koma += dt
		local ok, message = pcall(function()
			if machi <= 0 then
				machi = if koshin() then 0 else KANKAKU
			end
			local current = ima
			if current and koma >= 1 / Config.Taigun.Koma then
				ugokasu(current, koma)
				koma = 0
			elseif not current then
				koma = 0
			end
		end)
		if not ok then
			yameta = true
			zenbuKesu()
			warn(`TaigunController: 遠くの大軍を描けなかった（{message}）`)
		end
	end)
end

return TaigunController
