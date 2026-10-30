--!strict
-- 斬る・蹴る技の手足の軌跡（#49 の PM判断 2026-10-30 15:45 の4「斬撃/蹴りは動きの方向を短い軌跡で」）と、振り抜きの弧と手元の光
-- （#49 の PM判断 2026-10-30 の本人の近接演出要望）。プレイヤー全員（自分とほかの人）のキャラクターで、判定に見た目 Kiseki
-- （Config.luau）が付いた技の間だけ、技の手足（Kiseki.luau）の先に短く細い Trail を引き、手足の先に短く小さい光を出し、判定の時刻に
-- 判定の原点から判定の届く所まで広がる薄い弧を出す（形と予定は Furinuki.luau）。どれも自分の画面だけで（サーバーとほかの
-- クライアントへは複製しない）、判定と命中は変えない。空振りでも出す。
--
-- - サーバーが行動の始めに書くキャラクターの Attribute（Action・ActionStep・ActionDuration・ActionStartedAt）から、サーバーと
--   同じタイムライン（KogekiYotei）で出す間を求め（Kiseki.of）、サーバーの時間軸（GetServerTimeNow − ActionStartedAt）で
--   出し入れする。行動を知るのが遅れたら残りの間だけ出し、出す間を過ぎてから知った技は出さない。行動が変わったらすぐ止める
-- - 帯の両端は根元の部品（HumanoidRootPart）に付けた2つの Attachment で、出している間は Heartbeat ごとに、手足の関節の今の
--   位置（R15 の体は前腕・すねの部品の関節の Attachment の WorldPosition、骨の体は関節の骨の TransformedWorldCFrame）から
--   Kiseki.hashiOf の所へ動かす。骨を Trail の端に直接使える（Bone は Attachment の仲間）かを Studio で確かめていないので、
--   R15 の体と同じ形にした。背面の Studio でも値を確かめられるよう、描画のたびでなく Heartbeat で回す
-- - 関節が見つからない手足（作りの違う体）には引かない。体が替わったら（再出現）、新しい体で作り直す
-- - その体がその技で手足を動かすモーションを流さないとき（Kiseki.ugokuOf。今は R15 の体の手裏剣セットで、酉花など）は、軌跡も
--   弧も手元の光も出さない。手足が止まったままで軌跡では技が見えないので、サーバーが仮の板を出す（#49 の PM判断 2026-10-30
--   17:45 の1。二重に出さない）。
--   引かなかった技は、workspace の Folder の Kiseki（自分の画面にだけある）の Attribute に、回数（Kari）と最後の技（KariWaza）を書く
-- - 手元の光は、手足の先（軌跡の帯の先の端）に置く小さな光る玉で、Furinuki.auraOf の濃さで大きさと透明度を変える。
--   弧は、判定1回ごとに、判定の向き（体の正面を判定の Yaw だけ右へ回した向き）の CFrame で Furinuki.tenOf の点に Attachment を
--   並べ、隣どうしをカメラへ向けた Beam でつなぐ（節）。節ごとに Furinuki.setsuJotaiOf の透明度で出し入れし、払いは端から順に、
--   突きは内から外へ広げる。弧は出している間も体の位置と向きについて行く（判定は体の位置と向きから出る）。
--   出し始める時刻を過ぎてから知った弧は残りだけを出し、消え終わる時刻を過ぎてから知った弧は出さない。行動が変わったら、変わった
--   時刻（新しい ActionStartedAt）より後の判定の弧はすぐ消す（サーバーもその判定を出さない）。前の判定の弧は消え終わるまで残す
-- - 確かめるために、Trail（名前は TRAIL_PREFIX と手足。根元の部品の子）の Attribute に、出した回数（Kaisu）、知るのが遅れて
--   出せなかった回数（Miokuri）、最後の技（Waza。行動と段）、予定の間（Yotei。行動の開始からの秒の「始め-終わり」）、その技を
--   知った時と、最後に出し始めた時と止めた時の行動の開始からの秒（Shitta・Hajime・Owari）を書く。手元の光と弧は workspace の
--   Folder の Kiseki に置き、手元の光（Aura と手足の名前の Part）の Attribute に出した回数（Kaisu）・技（Waza）・出し始めた時と
--   消した時の行動の開始からの秒（Hajime・Owari）を、弧（Furinuki の Folder。消え終わったら消す）の Attribute に技（Waza）・判定の
--   番号（Hit）・判定の時刻（At）・出し始める予定（Yotei）・出した時の行動の開始からの秒（Dashita）・形（Men・Ugoki・Hankei・
--   Kara・Made・Setsu）を書く。Folder の Attribute には、出した弧の数（Ko）・知るのが遅れて出さなかった数（KoMiokuri）・行動が
--   変わって消した数（KoTorikeshi）と、最後の弧の技（KoWaza）・出した時と消え終わった時の行動の開始からの秒（KoDashita・KoOwari）を
--   書く。サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Furinuki = require(ReplicatedStorage.Shared.Furinuki)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)

local KisekiController = {}

-- Trail の名前の頭（後ろに手足の名前）と、帯の両端の Attachment の名前の後ろ
local TRAIL_PREFIX = "Kiseki"
local UCHI_SUFFIX = "Uchi"
local SOTO_SUFFIX = "Soto"
-- 確かめる値を書き、手元の光と弧を置く Folder の名前（workspace の子。自分の画面にだけある）
local FOLDER_NAME = "Kiseki"
-- 手元の光の Part の名前の頭（後ろに手足の名前）、弧の Folder の名前、弧の点の Attachment を付ける台の Part の名前
local AURA_PREFIX = "Aura"
local KO_NAME = "Furinuki"
local KO_DAI = "Dai"
-- 軌跡の色・透明度（出た所から消える所へ）・帯の幅の倍率（同じ）・残る秒数・長さの上限と、新しい節を足す最短の動き
-- （スタッド）・光り方。白く細く短くして、敵や予兆を覆わない
local TRAIL_COLOR = ColorSequence.new(Color3.fromRGB(240, 244, 255))
local TRAIL_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.3),
	NumberSequenceKeypoint.new(1, 1),
})
local TRAIL_WIDTH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(1, 0.25),
})
local TRAIL_LIFETIME = 0.15
local TRAIL_MAX_LENGTH = 6
local TRAIL_MIN_LENGTH = 0.05
local TRAIL_LIGHT_EMISSION = 0.5
-- 手元の光の大きさの、出始めの割合（満ちると Okisa）
local AURA_CHIISA = 0.6

local FURINUKI = Config.Furinuki
local function iroOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end
local KO_COLOR = ColorSequence.new(iroOf(FURINUKI.Iro))
local AURA_COLOR = iroOf(FURINUKI.Aura.Iro)

-- 手足1つの軌跡。uchi と soto は関節（R15 の体は Attachment、骨の体は Bone）、uchiHashi と sotoHashi は帯の両端
type Te = {
	trail: Trail,
	uchiHashi: Attachment,
	sotoHashi: Attachment,
	uchi: Instance,
	soto: Instance,
	kansetsu: Kiseki.Kansetsu,
	kaisu: number,
	miokuri: number,
	-- 手元の光（初めて出すときに作る）と、出しているか・出した回数
	aura: Part?,
	auraDeteiru: boolean,
	auraKaisu: number,
}

-- キャラクター1体。te は手足ごとの軌跡（関節が見つからない手足は false）。yotei は今の行動の手足と出す間（無ければ出さない）、
-- dashita は今の行動で軌跡を出したか。furinuki は今の行動の弧と手元の光（無ければ出さない）、koZumi は出した（か、遅れて
-- 出さなかった）弧の番号、auraTeashi は手元の光を出す手足、waza は今の行動の技（確かめる値に書く）
type Rig = {
	player: Player,
	character: Model,
	root: BasePart,
	te: { [string]: Te | false },
	yotei: Kiseki.Yotei?,
	startedAt: number,
	dashita: boolean,
	furinuki: Furinuki.Yotei?,
	koZumi: { [number]: boolean },
	auraTeashi: { Kiseki.Teashi },
	waza: string,
	connection: RBXScriptConnection,
}

-- 出している弧1つ。startedAt はその弧の行動の ActionStartedAt、n は節の数、ten は節の端の点（n + 1 個）、obi は節の Beam
type Yumi = {
	character: Model,
	root: BasePart,
	startedAt: number,
	ko: Furinuki.Ko,
	n: number,
	folder: Folder,
	ten: { Attachment },
	obi: { Beam },
}

local rigs: { [Model]: Rig } = {}
local yumis: { Yumi } = {}
local container: Folder? = nil
-- 手足を動かすモーションが無くて引かなかった技の数
local kariKaisu = 0
-- 出した弧・知るのが遅れて出さなかった弧・行動が変わって消した弧の数
local koKaisu, koMiokuri, koTorikeshi = 0, 0, 0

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

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- 体の関節 joint（R15 の関節の名前）。骨の体は骨、R15 の体は部品 partName の中の Attachment。無ければ nil
local function kansetsuOf(character: Model, boneBody: boolean, partName: string, joint: string): Instance?
	if boneBody then
		local name = Kiseki.boneOf(joint)
		if not name then
			return nil
		end
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("Bone") and descendant.Name == name then
				return descendant
			end
		end
		return nil
	end
	local part = character:FindFirstChild(partName)
	local attachment = part and part:FindFirstChild(Kiseki.r15AttachmentOf(joint))
	return if attachment and attachment:IsA("Attachment") then attachment else nil
end

-- 関節の今の位置。骨は描画するモーションの姿の位置
local function positionOf(joint: Instance): Vector3
	if joint:IsA("Bone") then
		return joint.TransformedWorldCFrame.Position
	end
	return (joint :: Attachment).WorldPosition
end

-- 手足 teashi の軌跡。初めてなら関節を探して作る。関節が見つからなければ nil
local function teOf(rig: Rig, teashi: Kiseki.Teashi): Te?
	local known = rig.te[teashi]
	if known ~= nil then
		return if known then known else nil
	end
	local kansetsu = Kiseki.KANSETSU[teashi]
	local boneBody = Appearance.isBoneBody(rig.character)
	local uchi = kansetsuOf(rig.character, boneBody, kansetsu.part, kansetsu.uchi)
	local soto = kansetsuOf(rig.character, boneBody, kansetsu.part, kansetsu.soto)
	if not uchi or not soto then
		rig.te[teashi] = false
		return nil
	end
	local name = `{TRAIL_PREFIX}{teashi}`
	local uchiHashi = Instance.new("Attachment")
	uchiHashi.Name = name .. UCHI_SUFFIX
	uchiHashi.Parent = rig.root
	local sotoHashi = Instance.new("Attachment")
	sotoHashi.Name = name .. SOTO_SUFFIX
	sotoHashi.Parent = rig.root
	local trail = Instance.new("Trail")
	trail.Name = name
	trail.Attachment0 = uchiHashi
	trail.Attachment1 = sotoHashi
	trail.Color = TRAIL_COLOR
	trail.Transparency = TRAIL_TRANSPARENCY
	trail.WidthScale = TRAIL_WIDTH
	trail.Lifetime = TRAIL_LIFETIME
	trail.MaxLength = TRAIL_MAX_LENGTH
	trail.MinLength = TRAIL_MIN_LENGTH
	trail.LightEmission = TRAIL_LIGHT_EMISSION
	trail.LightInfluence = 0
	trail.FaceCamera = false
	trail.Enabled = false
	trail:SetAttribute("Kaisu", 0)
	trail:SetAttribute("Miokuri", 0)
	trail:SetAttribute("Karada", if boneBody then "Bone" else "R15")
	trail.Parent = rig.root
	local te: Te = {
		trail = trail,
		uchiHashi = uchiHashi,
		sotoHashi = sotoHashi,
		uchi = uchi,
		soto = soto,
		kansetsu = kansetsu,
		kaisu = 0,
		miokuri = 0,
		aura = nil,
		auraDeteiru = false,
		auraKaisu = 0,
	}
	rig.te[teashi] = te
	return te
end

-- 帯の両端を、手足の関節の今の位置へ動かす
local function ugokasu(te: Te)
	local uchi, soto = Kiseki.hashiOf(positionOf(te.uchi), positionOf(te.soto), te.kansetsu)
	te.uchiHashi.WorldPosition = uchi
	te.sotoHashi.WorldPosition = soto
end

-- 出している軌跡を止める（出た分は Lifetime で消える）。keika は止めた時の行動の開始からの秒
local function tomeru(rig: Rig, keika: number)
	for _, te in rig.te do
		if te and te.trail.Enabled then
			te.trail.Enabled = false
			te.trail:SetAttribute("Owari", keika)
		end
	end
end

-- 確かめる値を書き、手元の光と弧を置く Folder（無ければ作る）
local function folderOf(): Folder
	local folder = container
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created:SetAttribute("Kari", kariKaisu)
	created:SetAttribute("Ko", koKaisu)
	created:SetAttribute("KoMiokuri", koMiokuri)
	created:SetAttribute("KoTorikeshi", koTorikeshi)
	created.Parent = workspace
	container = created
	return created
end

-- 見た目だけの部品の決まり（固定し、当たり判定・接触・空間クエリ（カメラの寄りを含む）・影から外す）
local function mitameBuhin(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- 手足 te の手元の光（初めてなら作る）
local function auraOf(te: Te, teashi: string): Part
	local known = te.aura
	if known and known.Parent then
		return known
	end
	local part = Instance.new("Part")
	part.Name = `{AURA_PREFIX}{teashi}`
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = AURA_COLOR
	part.Transparency = 1
	part.Size = Vector3.one * FURINUKI.Aura.Okisa
	mitameBuhin(part)
	part:SetAttribute("Kaisu", te.auraKaisu)
	part.Parent = folderOf()
	te.aura = part
	return part
end

-- 出している手元の光を消す。keika は消した時の行動の開始からの秒
local function auraWoKesu(rig: Rig, keika: number)
	for _, te in rig.te do
		if te and te.auraDeteiru then
			te.auraDeteiru = false
			local aura = te.aura
			if aura then
				aura.Transparency = 1
				aura:SetAttribute("Owari", keika)
			end
		end
	end
end

-- 判定の向きの CFrame。体の位置と、体の正面の水平の向きを判定の Yaw 度だけ右へ回した向き（HitShape.rotate と同じ向き）
local function kijunOf(root: BasePart, yaw: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local forward = if flat.Magnitude > 1e-6 then flat.Unit else Vector3.new(0, 0, -1)
	local position = root.Position
	return CFrame.lookAt(position, position + forward) * CFrame.Angles(0, -math.rad(yaw), 0)
end

-- 弧 yumi の点を体について動かし、節を出し入れする。消え終わったか体が無くなったら false
local function yumiWoUgokasu(yumi: Yumi, now: number): boolean
	local keika = now - yumi.startedAt
	local ko = yumi.ko
	if keika >= Furinuki.owariOf(ko) or yumi.root.Parent == nil then
		return false
	end
	local kijun = kijunOf(yumi.root, ko.yaw)
	-- 突きは全部の節が同じ半径の倍率なので、1つ目の節の倍率で点を置く（払いは 1）
	local _, scale = Furinuki.setsuJotaiOf(ko, 1, yumi.n, keika)
	for index, ten in yumi.ten do
		ten.WorldPosition = kijun:PointToWorldSpace(Furinuki.tenOf(ko.katachi, (index - 1) / yumi.n, scale))
	end
	for index, obi in yumi.obi do
		local toumei = Furinuki.setsuJotaiOf(ko, index, yumi.n, keika)
		if toumei then
			obi.Transparency = NumberSequence.new(toumei)
			obi.Enabled = true
		else
			obi.Enabled = false
		end
	end
	return true
end

-- キャラクター rig の今の行動の弧 ko（bango 番目）を出す。keika は出した時の行動の開始からの秒
local function yumiWoDasu(rig: Rig, ko: Furinuki.Ko, bango: number, keika: number)
	local katachi = ko.katachi
	local n = Furinuki.setsuOf(katachi)
	local folder = Instance.new("Folder")
	folder.Name = KO_NAME
	folder:SetAttribute("Waza", `{rig.character.Name} {rig.waza}`)
	folder:SetAttribute("Hit", ko.hit)
	folder:SetAttribute("At", ko.at)
	folder:SetAttribute("Yotei", ko.hajime)
	folder:SetAttribute("Dashita", keika)
	folder:SetAttribute("Men", katachi.men)
	folder:SetAttribute("Ugoki", katachi.ugoki)
	folder:SetAttribute("Hankei", katachi.hankei)
	folder:SetAttribute("Kara", katachi.kara)
	folder:SetAttribute("Made", katachi.made)
	folder:SetAttribute("Setsu", n)
	-- 点の Attachment を付ける台。世界の原点に置き、Attachment の位置をそのまま世界の位置にする
	local dai = Instance.new("Part")
	dai.Name = KO_DAI
	dai.Size = Vector3.one * 0.05
	dai.CFrame = CFrame.identity
	dai.Transparency = 1
	mitameBuhin(dai)
	dai.Parent = folder
	local ten: { Attachment } = {}
	for _ = 1, n + 1 do
		local attachment = Instance.new("Attachment")
		attachment.Parent = dai
		table.insert(ten, attachment)
	end
	local obi: { Beam } = {}
	for i = 1, n do
		local beam = Instance.new("Beam")
		beam.Attachment0 = ten[i]
		beam.Attachment1 = ten[i + 1]
		beam.Width0 = Furinuki.habaOf(katachi, (i - 1) / n)
		beam.Width1 = Furinuki.habaOf(katachi, i / n)
		beam.Color = KO_COLOR
		beam.LightEmission = FURINUKI.Hikari
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Enabled = false
		beam.Parent = folder
		table.insert(obi, beam)
	end
	local yumi: Yumi = {
		character = rig.character,
		root = rig.root,
		startedAt = rig.startedAt,
		ko = ko,
		n = n,
		folder = folder,
		ten = ten,
		obi = obi,
	}
	-- 点を置いてから見せる（原点から線を引かない）
	yumiWoUgokasu(yumi, rig.startedAt + keika)
	local kiseki = folderOf()
	folder.Parent = kiseki
	table.insert(yumis, yumi)
	koKaisu += 1
	kiseki:SetAttribute("KoWaza", `{rig.character.Name} {rig.waza} {bango}`)
	kiseki:SetAttribute("KoDashita", keika)
	kiseki:SetAttribute("Ko", koKaisu)
end

-- 行動が変わったとき、キャラクター character の弧のうち、変わった時刻 kawatta（サーバーの時刻）より後の判定の弧を消す
local function yumiWoTorikesu(character: Model, kawatta: number)
	local index = 1
	while index <= #yumis do
		local yumi = yumis[index]
		if yumi.character == character and yumi.startedAt + yumi.ko.at > kawatta then
			yumi.folder:Destroy()
			table.remove(yumis, index)
			koTorikeshi += 1
			folderOf():SetAttribute("KoTorikeshi", koTorikeshi)
		else
			index += 1
		end
	end
end

-- 行動が変わったら、前の行動の軌跡・手元の光と、変わった後の判定の弧を止め、今の行動で軌跡を引く手足と出す間、弧と手元の光の
-- 予定を読み直す
local function yominaosu(rig: Rig)
	local character = rig.character
	local now = workspace:GetServerTimeNow()
	tomeru(rig, now - rig.startedAt)
	auraWoKesu(rig, now - rig.startedAt)
	yumiWoTorikesu(character, numberAttribute(character, "ActionStartedAt") or now)
	rig.yotei = nil
	rig.furinuki = nil
	local action = character:GetAttribute("Action")
	local startedAt = numberAttribute(character, "ActionStartedAt")
	if type(action) ~= "string" or not startedAt then
		return
	end
	local step = numberAttribute(character, "ActionStep")
	local characterId = characterIdOf(character, rig.player)
	local yotei = Kiseki.of(characterId, action, step, numberAttribute(character, "ActionDuration"))
	if not yotei then
		return
	end
	local waza = if step then `{action}{step}` else action
	-- 手足を動かすモーションの無い体は、サーバーが仮の板を出すので、軌跡も弧も手元の光も出さない
	if not Kiseki.ugokuOf(MotionPlayer.tests(), characterId, action, step, Appearance.motionBodyOf(character)) then
		kariKaisu += 1
		local folder = folderOf()
		folder:SetAttribute("KariWaza", `{character.Name} {waza}`)
		folder:SetAttribute("Kari", kariKaisu)
		return
	end
	rig.yotei = yotei
	rig.startedAt = startedAt
	rig.dashita = false
	rig.furinuki = Furinuki.of(characterId, action, step, numberAttribute(character, "ActionDuration"))
	rig.koZumi = {}
	rig.auraTeashi = yotei.teashi
	rig.waza = waza
	local mado = string.format("%.3f-%.3f", yotei.mado.from, yotei.mado.to)
	local shitta = workspace:GetServerTimeNow() - startedAt
	for _, teashi in yotei.teashi do
		local te = teOf(rig, teashi)
		if te then
			te.trail:SetAttribute("Waza", waza)
			te.trail:SetAttribute("Yotei", mado)
			te.trail:SetAttribute("Shitta", shitta)
		end
	end
end

-- 出す間を過ぎてから知った（一度も出せなかった）技を数える
local function miokuru(rig: Rig, yotei: Kiseki.Yotei)
	for _, teashi in yotei.teashi do
		local te = rig.te[teashi]
		if te then
			te.miokuri += 1
			te.trail:SetAttribute("Miokuri", te.miokuri)
		end
	end
end

local function hazusu(character: Model)
	local rig = rigs[character]
	if rig then
		rig.connection:Disconnect()
		rigs[character] = nil
		for _, te in rig.te do
			local aura = te and te.aura
			if aura then
				aura:Destroy()
			end
		end
	end
end

local function watch(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") or character.Parent == nil then
		return
	end
	hazusu(character)
	local rig: Rig = {
		player = player,
		character = character,
		root = root,
		te = {},
		yotei = nil,
		startedAt = 0,
		dashita = false,
		furinuki = nil,
		koZumi = {},
		auraTeashi = {},
		waza = "",
		-- 待機に戻ったとき（Action が nil になったとき）も ActionStartedAt は変わる
		connection = character:GetAttributeChangedSignal("ActionStartedAt"):Connect(function()
			local current = rigs[character]
			if current then
				yominaosu(current)
			end
		end),
	}
	rigs[character] = rig
	yominaosu(rig)
end

-- 出す間の軌跡を出し入れし、出している軌跡の両端を手足へ動かす。keika は行動の開始からの秒
local function kisekiWoSusumeru(rig: Rig, yotei: Kiseki.Yotei, keika: number)
	if keika > yotei.mado.to then
		tomeru(rig, keika)
		if not rig.dashita then
			miokuru(rig, yotei)
		end
		rig.yotei = nil
		return
	end
	if keika < yotei.mado.from then
		return
	end
	for _, teashi in yotei.teashi do
		local te = rig.te[teashi]
		if not te then
			continue
		end
		ugokasu(te)
		rig.dashita = true
		local trail = te.trail
		if not trail.Enabled then
			-- 前に出した所から線を引かないよう、消してから出す
			trail:Clear()
			trail.Enabled = true
			te.kaisu += 1
			trail:SetAttribute("Kaisu", te.kaisu)
			trail:SetAttribute("Hajime", keika)
			trail:SetAttribute("Owari", nil)
		end
	end
end

-- 手元の光を手足の先へ動かして濃さを変え、出し始める時刻になった弧を出す。光が消えて弧を全部出したら、この行動の分は終わり
local function furinukiWoSusumeru(rig: Rig, furinuki: Furinuki.Yotei, keika: number)
	local koi = Furinuki.auraOf(furinuki.aura, keika)
	for _, teashi in rig.auraTeashi do
		local te = rig.te[teashi]
		if not te then
			continue
		end
		if koi > 0 then
			ugokasu(te)
			local aura = auraOf(te, teashi)
			aura.CFrame = CFrame.new(te.sotoHashi.WorldPosition)
			aura.Size = Vector3.one * (FURINUKI.Aura.Okisa * (AURA_CHIISA + (1 - AURA_CHIISA) * koi))
			aura.Transparency = 1 - (1 - FURINUKI.Aura.Toumei) * koi
			if not te.auraDeteiru then
				te.auraDeteiru = true
				te.auraKaisu += 1
				aura:SetAttribute("Kaisu", te.auraKaisu)
				aura:SetAttribute("Waza", rig.waza)
				aura:SetAttribute("Hajime", keika)
				aura:SetAttribute("Owari", nil)
			end
		elseif te.auraDeteiru then
			te.auraDeteiru = false
			local aura = te.aura
			if aura then
				aura.Transparency = 1
				aura:SetAttribute("Owari", keika)
			end
		end
	end
	local machi = false
	for bango, ko in furinuki.ko do
		if rig.koZumi[bango] then
			continue
		end
		if keika >= Furinuki.owariOf(ko) then
			-- 消え終わる時刻を過ぎてから知った弧は出さない
			rig.koZumi[bango] = true
			koMiokuri += 1
			folderOf():SetAttribute("KoMiokuri", koMiokuri)
		elseif keika >= ko.hajime then
			rig.koZumi[bango] = true
			yumiWoDasu(rig, ko, bango, keika)
		else
			machi = true
		end
	end
	if not machi and keika > furinuki.aura.to then
		auraWoKesu(rig, keika)
		rig.furinuki = nil
	end
end

local function mawaru()
	local now = workspace:GetServerTimeNow()
	for character, rig in rigs do
		if character.Parent == nil then
			hazusu(character)
			continue
		end
		local keika = now - rig.startedAt
		local yotei = rig.yotei
		if yotei then
			kisekiWoSusumeru(rig, yotei, keika)
		end
		local furinuki = rig.furinuki
		if furinuki then
			furinukiWoSusumeru(rig, furinuki, keika)
		end
	end
	local index = 1
	while index <= #yumis do
		local yumi = yumis[index]
		if yumiWoUgokasu(yumi, now) then
			index += 1
		else
			folderOf():SetAttribute("KoOwari", now - yumi.startedAt)
			yumi.folder:Destroy()
			table.remove(yumis, index)
		end
	end
end

function KisekiController.start()
	folderOf()
	local function track(player: Player)
		player.CharacterAdded:Connect(function(character)
			watch(player, character)
		end)
		player.CharacterRemoving:Connect(hazusu)
		if player.Character then
			task.spawn(watch, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	RunService.Heartbeat:Connect(mawaru)
end

return KisekiController
