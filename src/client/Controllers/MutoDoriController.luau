--!strict
-- 石舟斎の奥義の見た目（#141 #106 の PM判断 2026-11-02 17:53「見た目だけ半球にして命中範囲と食い違わせない」）。
-- 足もとの半球の判定と同じ半径のドームの輪郭を出し、判定の時刻ごとに、その内側を斬撃の弧が走る。形と予定は
-- ReplicatedStorage.Shared.MutoDoriMitame、値は Config.luau の MutoDoriMitame 節。判定と命中はサーバーだけが決め、ここは見た目だけで、
-- 自分の画面だけに描く（サーバーとほかのクライアントへは複製しない）。新しい Remote は使わず、プレイヤーのキャラクターの行動の
-- Attribute（Action・ActionDuration・ActionStartedAt）を読み、サーバーの時間軸（GetServerTimeNow）で出す。
--
-- - 自分とほかのプレイヤーのキャラクターを Heartbeat の接続1つで見回り、ActionStartedAt が変わったら、奥義の技が見た目 Hankyu の
--   判定を持つときだけ（KogekiYotei.of・MutoDoriMitame.hankeiOf）、ドームと弧の部品を作る
-- - ドームの中心は足もと（Ground.ashimotoOf。サーバーの判定の原点と同じ決め方）で、判定の時刻ごとに体の足もとへ置き直す。
--   半径は判定の半径そのもので、発生の間に Hajime の割合から広げ、最初の判定の時には判定の半径になる
-- - 弧は判定の時刻に走り出す。判定の時刻の後に知った弧は走り出してからの秒の所から出し、消えた後に知った弧は出さない。
--   行動が変わったか体が無くなったら、次の判定の弧を出さず（サーバーも判定を出さない）、ドームを消す
-- - 部品は1回の奥義の始めに全部作り、弧は KoMax 本の部品を使い回す（走る弧が多くても増えない。超えた弧は出さない）。
--   Part は台（見えない）・ドームの面・足もとの板の3つで、固定し、当たり判定・接触・空間クエリ（カメラの寄りを含む）・影から外す。
--   線はどれも台に付けた Attachment の間の Beam（カメラへ向け、内からも見える。Attachment の向きを線の向きにして曲げ、円弧に沿わせる）。
--   Heartbeat が止まっても残らないよう Debris にも渡す
-- - カメラに近い弧は細くする（MutoDoriMitame.chikaiHabaOf。手前の弧が画面を塞がない）
-- - 連斬の間は刀を半球状に振り回す（本人の 2026-11-03）。物理を進める前（PreSimulation。Animator が Transform を書いた後）に腰を回し、両腕と
--   右手の骨を書いて刃を MutoDoriMitame.kenOf の向きへ向け、手から半球の面まで光の刃を伸ばして、通った跡（Trail）を引く。Transform は複製
--   されないので全員の画面でここが書く。骨の無い体は光の刃だけ。足と胴の形は奥義のクリップのまま
-- - 確かめるために、部品は workspace の Folder の MutoDori（自分の画面にだけある）の子の Folder（Kai。キャラクターごと）に置き、
--   Kai の Attribute に、出した人（Hito）・行動を始めた時刻（Hajime）・ドームの半径（Hankei）・部品の数（Buhin）を書く。Folder の
--   MutoDori の Attribute には、出した奥義の数（Kaisu）・出した判定の数（Uchi）・走らせた弧の数（Ko）・部品が足りずに出さなかった弧の数
--   （KoOsaeta）・同時に走った弧の一番多い数（KoSaidai）・消えた後に知って出さなかった判定の数（Miokuri）・行動が変わって出さなかった
--   判定の数（Yameta）と、最後のドームの半径（Hankei）・中心（Chushin）・最後の判定の時刻（UchiAt）・出すのが判定の時刻より遅れた秒の
--   最後と一番大きい値（Zure・ZureSaidai）を書く。サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HoneKaki = require(script.Parent.Parent.HoneKaki)
local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local MutoDoriMitame = require(ReplicatedStorage.Shared.MutoDoriMitame)

local MutoDoriController = {}

local DEF = Config.MutoDoriMitame

local FOLDER_NAME = "MutoDori"
local KAI_NAME = "Kai"
-- 曲げた Beam を描く細かさ（Beam の Segments）。弧の半分とドームの線1本ごと
local KO_SEGMENTS = 10
local DOME_SEGMENTS = 12
-- 弧の頭の太さの倍率（尾は 0、真ん中が 1。振り抜く先を尖らせる）
local SAKI_HABA = 0.3
-- 武器の握りの骨の名前（Appearance.luau）。左腕を開く向きの高さの成分（下げる向きが正でない）
local BUKI_GRIP = "BukiGrip"
local HIDARI_SAGE = -0.3
-- 弧の尾と先がこの割合より近ければ描かない（走り出しと消える間際）
local KO_SAISHO = 0.01
-- Debris に渡す秒に足す余り（Heartbeat で消すのが先）
local DEBRIS_AMARI = 1

-- ドームの線1本
type DomeSen = {
	en: MutoDoriMitame.En,
	hajime: Attachment,
	owari: Attachment,
	beam: Beam,
	kyoku: number,
}

-- 弧1本の部品。ten は尾・真ん中・先の3つの点、shin と kasa は芯と外の光の Beam（尾から真ん中、真ん中から先の2本ずつ）
type KoBuhin = {
	ten: { Attachment },
	shin: { Beam },
	kasa: { Beam },
	-- 走っている弧と、走り出す判定の時刻（行動の開始からの秒）。走っていなければ nil
	katachi: MutoDoriMitame.Ko?,
	at: number,
}

-- 刀を振り回す部品。ne は光の刃の根元、saki は先（Attachment は台に付ける）、hikari は根元から先の Beam の芯と外の光、ato は通った跡
type KenBuhin = {
	ne: Attachment,
	saki: Attachment,
	shin: Beam,
	kasa: Beam,
	ato: Trail,
}

-- 1回の奥義
type Kai = {
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	startedAt: number,
	folder: Folder,
	dai: BasePart,
	kara: BasePart,
	yuka: BasePart,
	dome: { DomeSen },
	ko: { KoBuhin },
	yotei: { MutoDoriMitame.Uchi },
	tsugi: number,
	hankei: number,
	startup: number,
	-- ドームを消し始める時刻（行動の開始からの秒）。最後の判定の時刻か、行動が変わった時刻
	kieAt: number,
	-- 最後に出した判定の時刻（行動の開始からの秒）
	uchiAt: number?,
	-- ドームの大きさをもう書かなくてよいか
	hirogatta: boolean,
	-- 刀を振り回す区間と部品と、体の骨
	kenKukan: MutoDoriMitame.KenKukan?,
	ken: KenBuhin,
	hone: { [string]: Bone },
}

local container: Folder? = nil
-- キャラクターごとの、最後に読んだ ActionStartedAt
local lastHajime: { [Model]: number } = {}
local kais: { Kai } = {}
local kazu: { [string]: number } = { Kaisu = 0, Uchi = 0, Ko = 0, KoOsaeta = 0, KoSaidai = 0, Miokuri = 0, Yameta = 0 }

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

local function iroOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

-- 見た目だけの部品の決まり（固定し、当たり判定・接触・空間クエリ・影から外す）
local function mitameBuhin(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- 点 attachment を、足もとからの位置 ten に、線の向き sessen と面の向き men で置く
local function oku(attachment: Attachment, ten: vector, sessen: vector, men: vector)
	attachment.CFrame = CFrame.fromMatrix(ten :: any, sessen :: any, men :: any)
end

local function beamOf(
	from: Attachment,
	to: Attachment,
	parent: Instance,
	color: Color3,
	toumei: number,
	segments: number
): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(toumei)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Segments = segments
	beam.Parent = parent
	return beam
end

-- ドームの線を、大きさの倍率 okisa で置く
local function domeWoOku(kai: Kai, okisa: number)
	for _, sen in kai.dome do
		local en = sen.en
		local men = MutoDoriMitame.menOf(en)
		oku(sen.hajime, MutoDoriMitame.tenOf(en, 0) * okisa, MutoDoriMitame.sessenOf(en, 0), men)
		oku(sen.owari, MutoDoriMitame.tenOf(en, 1) * okisa, MutoDoriMitame.sessenOf(en, 1), men)
		sen.beam.CurveSize0 = sen.kyoku * okisa
		sen.beam.CurveSize1 = sen.kyoku * okisa
	end
	local size = kai.hankei * 2 * okisa
	kai.kara.Size = Vector3.one * size
	kai.yuka.Size = Vector3.new(DEF.Yuka.Atsumi, size, size)
end

-- ドームの中心を足もと center へ置き直す
local function chushinWoOku(kai: Kai, center: Vector3)
	kai.dai.CFrame = CFrame.new(center)
	kai.kara.CFrame = CFrame.new(center)
	kai.yuka.CFrame = CFrame.new(center + Vector3.new(0, DEF.Yuka.Age, 0)) * CFrame.Angles(0, 0, math.rad(90))
	folderOf():SetAttribute("Chushin", center)
end

-- 光の刃を消す
local function kenWoKesu(kai: Kai)
	local ken = kai.ken
	ken.shin.Enabled = false
	ken.kasa.Enabled = false
	ken.ato.Enabled = false
end

-- 腰を水平に angle だけ回して、Spine の world の CFrame を返す。腰の移動は回さない
local function koshiWoMawasu(hone: { [string]: Bone }, angle: number): CFrame?
	local hips, spine2, spine1, spine = hone.Hips, hone.Spine02, hone.Spine01, hone.Spine
	if not hips or not spine2 or not spine1 or not spine then
		return nil
	end
	local world = hips.TransformedWorldCFrame
	local base = world * hips.Transform:Inverse()
	local mawashita = CFrame.new(world.Position) * CFrame.fromAxisAngle(Vector3.yAxis, -angle) * world.Rotation
	hips.Transform = base:Inverse() * mawashita
	local oya = mawashita
	for _, item in { spine2, spine1, spine } do
		oya = oya * item.CFrame * item.Transform
	end
	return oya
end

-- 片腕の肩から肘の先までを world の向き muki へ向け、肘の先の骨の world の CFrame を返す。omomi で今の姿と混ぜる
local function udeWoMukeru(kata: Bone, ude: Bone, hiji: Bone, spineWorld: CFrame, muki: Vector3, omomi: number): CFrame
	kata.Transform = kata.Transform:Lerp(CFrame.identity, omomi)
	local udeBase = spineWorld * kata.CFrame * kata.Transform * ude.CFrame
	ude.Transform = ude.Transform:Lerp(HoneKaki.mukeru(udeBase, muki), omomi)
	local hijiBase = udeBase * ude.Transform * hiji.CFrame
	hiji.Transform = hiji.Transform:Lerp(HoneKaki.mukeru(hijiBase, muki), omomi)
	return hijiBase * hiji.Transform
end

-- 体を回して右腕と刃を刀の向きへ向け、右手の world の位置を返す。骨の無い体は nil
local function karadaWoKaku(kai: Kai, jotai: MutoDoriMitame.KenJotai, muki: Vector3): Vector3?
	local hone = kai.hone
	local spineWorld = koshiWoMawasu(hone, jotai.karada)
	local kata, ude, hiji, te = hone.RightShoulder, hone.RightArm, hone.RightForeArm, hone.RightHand
	if not spineWorld or not kata or not ude or not hiji or not te then
		return nil
	end
	local rootCFrame = kai.root.CFrame
	local hijiWorld = udeWoMukeru(kata, ude, hiji, spineWorld, muki, jotai.omomi)
	local teBase = hijiWorld * te.CFrame
	-- 握りの骨の前（-Z）が刃先（Buki.luau）。手の骨を回して刃を腕の延長へ向ける
	local grip = te:FindFirstChild(BUKI_GRIP)
	if grip and grip:IsA("Bone") then
		local ima = (teBase * te.Transform * grip.CFrame).LookVector
		local kaiten = HoneKaki.mukeruKaiten(ima, muki)
		local kaketa = teBase.Rotation:Inverse() * kaiten * teBase.Rotation * te.Transform
		te.Transform = te.Transform:Lerp(kaketa, jotai.omomi)
	end
	-- 左腕は刀と反対へ開いて釣り合いを取る
	local hKata, hUde, hHiji = hone.LeftShoulder, hone.LeftArm, hone.LeftForeArm
	if hKata and hUde and hHiji then
		local hanTai =
			rootCFrame:VectorToWorldSpace(Vector3.new(-math.sin(jotai.kakudo), HIDARI_SAGE, math.cos(jotai.kakudo)))
		udeWoMukeru(hKata, hUde, hHiji, spineWorld, hanTai, jotai.omomi)
	end
	return (teBase * te.Transform).Position
end

-- 物理を進める前に、振り回す区間の奥義の体と光の刃を書く
local function kenWoFuru(kai: Kai, now: number)
	local keika = now - kai.startedAt
	local jotai = if kai.kenKukan and keika < kai.kieAt then MutoDoriMitame.kenOf(kai.kenKukan, keika) else nil
	local ken = kai.ken
	if not jotai or not kai.root.Parent then
		if ken.ato.Enabled then
			kenWoKesu(kai)
		end
		return
	end
	local rootCFrame = kai.root.CFrame
	local muki = rootCFrame:VectorToWorldSpace(MutoDoriMitame.kenMukiOf(jotai) :: any)
	local teWorld = karadaWoKaku(kai, jotai, muki) or (rootCFrame.Position + Vector3.yAxis)
	local center = kai.dai.Position
	-- 光の刃は手の少し先から半球の面まで
	local te = teWorld - center
	local saki = MutoDoriMitame.kenSakiOf(te :: any, muki :: any, kai.hankei)
	ken.ne.Position = te + muki * DEF.Ken.Tsuba
	ken.saki.Position = saki :: any
	ken.shin.Enabled = true
	ken.kasa.Enabled = true
	ken.ato.Enabled = true
	ken.shin.Width0 = DEF.Ken.Haba * jotai.omomi
	ken.kasa.Width0 = DEF.Ken.KasaHaba * jotai.omomi
	ken.shin.Width1 = 0
	ken.kasa.Width1 = 0
	local kyori = (ken.saki.Position - Vector3.zero).Magnitude
	local folder = folderOf()
	folder:SetAttribute("KenSaidai", math.max((folder:GetAttribute("KenSaidai") :: number?) or 0, kyori))
	folder:SetAttribute("KenKaku", ((folder:GetAttribute("KenKaku") :: number?) or 0) + 1)
end

-- 1回の奥義の部品を作る
local function tsukuru(
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	startedAt: number,
	hankei: number,
	timeline: ActionState.Timeline
): Kai
	local yotei = MutoDoriMitame.yoteiOf(timeline)
	local folder = Instance.new("Folder")
	folder.Name = KAI_NAME
	local dai = Instance.new("Part")
	dai.Name = "Dai"
	dai.Size = Vector3.one * 0.05
	dai.Transparency = 1
	mitameBuhin(dai)
	dai.Parent = folder
	local kara = Instance.new("Part")
	kara.Name = "Kara"
	kara.Shape = Enum.PartType.Ball
	kara.Material = Enum.Material.Neon
	kara.Color = iroOf(DEF.Kara.Iro)
	kara.Transparency = DEF.Kara.Toumei
	mitameBuhin(kara)
	kara.Parent = folder
	local yuka = Instance.new("Part")
	yuka.Name = "Yuka"
	yuka.Shape = Enum.PartType.Cylinder
	yuka.Material = Enum.Material.Neon
	yuka.Color = iroOf(DEF.Yuka.Iro)
	yuka.Transparency = DEF.Yuka.Toumei
	mitameBuhin(yuka)
	yuka.Parent = folder

	local domeIro = iroOf(DEF.Dome.Iro)
	local dome: { DomeSen } = {}
	for _, en in MutoDoriMitame.domeOf(hankei) do
		local hajime = Instance.new("Attachment")
		hajime.Parent = dai
		local owari = Instance.new("Attachment")
		owari.Parent = dai
		local beam = beamOf(hajime, owari, dai, domeIro, DEF.Dome.Toumei, DOME_SEGMENTS)
		beam.Width0 = DEF.Dome.Haba
		beam.Width1 = DEF.Dome.Haba
		table.insert(dome, {
			en = en,
			hajime = hajime,
			owari = owari,
			beam = beam,
			kyoku = MutoDoriMitame.kyokuOf(en, 0, 1),
		})
	end

	local shinIro, kasaIro = iroOf(DEF.ShinIro), iroOf(DEF.KasaIro)
	local ko: { KoBuhin } = {}
	for _ = 1, DEF.KoMax do
		local ten: { Attachment } = {}
		for _ = 1, 3 do
			local attachment = Instance.new("Attachment")
			attachment.Parent = dai
			table.insert(ten, attachment)
		end
		local shin: { Beam } = {}
		local kasa: { Beam } = {}
		for index = 1, 2 do
			local shinBeam = beamOf(ten[index], ten[index + 1], dai, shinIro, DEF.ShinToumei, KO_SEGMENTS)
			shinBeam.Enabled = false
			table.insert(shin, shinBeam)
			local kasaBeam = beamOf(ten[index], ten[index + 1], dai, kasaIro, DEF.KasaToumei, KO_SEGMENTS)
			kasaBeam.Enabled = false
			table.insert(kasa, kasaBeam)
		end
		table.insert(ko, { ten = ten, shin = shin, kasa = kasa, katachi = nil, at = 0 })
	end

	local ne, saki = Instance.new("Attachment"), Instance.new("Attachment")
	ne.Parent = dai
	saki.Parent = dai
	local kenShin = beamOf(ne, saki, dai, shinIro, DEF.ShinToumei, 1)
	local kenKasa = beamOf(ne, saki, dai, kasaIro, DEF.Ken.KasaToumei, 1)
	local ato = Instance.new("Trail")
	ato.Attachment0 = ne
	ato.Attachment1 = saki
	ato.Lifetime = DEF.Ken.Ato2
	ato.Color = ColorSequence.new(kasaIro)
	ato.Transparency = NumberSequence.new(DEF.Ken.AtoToumei, 1)
	ato.LightEmission = 1
	ato.LightInfluence = 0
	ato.Enabled = false
	ato.Parent = dai
	local hone: { [string]: Bone } = {}
	for _, item in character:GetDescendants() do
		-- 武器の握りの骨は両手にあるので、手の子を別に引く
		if item:IsA("Bone") and item.Name ~= BUKI_GRIP then
			hone[item.Name] = item
		end
	end

	local last = yotei[#yotei]
	local kai: Kai = {
		character = character,
		root = root,
		humanoid = humanoid,
		startedAt = startedAt,
		folder = folder,
		dai = dai,
		kara = kara,
		yuka = yuka,
		dome = dome,
		ko = ko,
		yotei = yotei,
		tsugi = 1,
		hankei = hankei,
		startup = yotei[1].at,
		kieAt = last.at,
		uchiAt = nil,
		hirogatta = false,
		kenKukan = MutoDoriMitame.kenKukanOf(yotei),
		ken = { ne = ne, saki = saki, shin = kenShin, kasa = kenKasa, ato = ato },
		hone = hone,
	}
	kenWoKesu(kai)
	chushinWoOku(kai, Ground.ashimotoOf(root.Position))
	domeWoOku(kai, DEF.Dome.Hajime)
	folder:SetAttribute("Hito", character.Name)
	folder:SetAttribute("Hajime", startedAt)
	folder:SetAttribute("Hankei", hankei)
	folder:SetAttribute("Buhin", #folder:GetDescendants())
	return kai
end

-- 判定 uchi の弧を走らせる。部品が足りない弧は出さない
local function hashiraseru(kai: Kai, uchi: MutoDoriMitame.Uchi)
	local aki = 1
	for _, katachi in MutoDoriMitame.koOf(uchi) do
		while aki <= #kai.ko and kai.ko[aki].katachi ~= nil do
			aki += 1
		end
		local buhin = kai.ko[aki]
		if not buhin then
			count("KoOsaeta")
		else
			buhin.katachi = katachi
			buhin.at = uchi.at
			count("Ko")
		end
	end
	local hashitteiru = 0
	for _, buhin in kai.ko do
		if buhin.katachi then
			hashitteiru += 1
		end
	end
	if hashitteiru > kazu.KoSaidai then
		kazu.KoSaidai = hashitteiru
		folderOf():SetAttribute("KoSaidai", hashitteiru)
	end
end

-- 弧の部品 buhin を、行動の開始からの秒 keika の所へ置く
local function koWoUgokasu(kai: Kai, buhin: KoBuhin, keika: number, camera: Vector3?)
	local katachi = buhin.katachi
	if not katachi then
		return
	end
	local ato, saki, futosa = MutoDoriMitame.koJotaiOf(katachi, keika - buhin.at)
	if ato == nil or saki == nil or futosa == nil then
		buhin.katachi = nil
		for index = 1, 2 do
			buhin.shin[index].Enabled = false
			buhin.kasa[index].Enabled = false
		end
		return
	end
	local dasu = saki - ato >= KO_SAISHO
	for index = 1, 2 do
		buhin.shin[index].Enabled = dasu
		buhin.kasa[index].Enabled = dasu
	end
	if not dasu then
		return
	end
	-- 尾と真ん中と先の点を置き、尾の太さは 0、真ん中は太く、先は尖らせる
	local men = MutoDoriMitame.menOf(katachi)
	local us = { ato, (ato + saki) / 2, saki }
	local kijun = { 0, 1, SAKI_HABA }
	local center = kai.dai.Position
	for index, u in us do
		local ten = MutoDoriMitame.tenOf(katachi, u)
		oku(buhin.ten[index], ten, MutoDoriMitame.sessenOf(katachi, u), men)
		if camera then
			local world = center + (ten :: any)
			kijun[index] *= MutoDoriMitame.chikaiHabaOf((world - camera).Magnitude)
		end
	end
	local kyoku = MutoDoriMitame.kyokuOf(katachi, ato, us[2])
	local function habaWoOku(beam: Beam, index: number, haba: number)
		beam.CurveSize0 = kyoku
		beam.CurveSize1 = kyoku
		beam.Width0 = haba * futosa * kijun[index]
		beam.Width1 = haba * futosa * kijun[index + 1]
	end
	for index = 1, 2 do
		habaWoOku(buhin.shin[index], index, katachi.haba)
		habaWoOku(buhin.kasa[index], index, katachi.kasaHaba)
	end
end

-- 1回の奥義を時刻 now の所へ進める。描き終えたら false
local function susumeru(kai: Kai, now: number): boolean
	local keika = now - kai.startedAt
	local ikiteiru = kai.character.Parent ~= nil and kai.root.Parent ~= nil and kai.humanoid.Health > 0
	if not ikiteiru and kai.tsugi <= #kai.yotei then
		count("Yameta", #kai.yotei - kai.tsugi + 1)
		kai.tsugi = #kai.yotei + 1
		kai.kieAt = math.min(kai.kieAt, keika)
	end
	-- 判定の時刻が来た弧を走らせる。判定の時刻ごとにドームを体の足もとへ置き直す（サーバーの判定の原点と同じ）
	while kai.tsugi <= #kai.yotei and kai.yotei[kai.tsugi].at <= keika do
		local uchi = kai.yotei[kai.tsugi]
		kai.tsugi += 1
		local okure = keika - uchi.at
		local kos = MutoDoriMitame.koOf(uchi)
		if kos[1] and okure >= kos[1].nokori then
			count("Miokuri")
		else
			chushinWoOku(kai, Ground.ashimotoOf(kai.root.Position))
			hashiraseru(kai, uchi)
			kai.uchiAt = uchi.at
			count("Uchi")
			local folder = folderOf()
			folder:SetAttribute("UchiAt", uchi.at)
			folder:SetAttribute("Zure", okure)
			folder:SetAttribute("ZureSaidai", math.max((folder:GetAttribute("ZureSaidai") :: number?) or 0, okure))
		end
	end
	if not kai.hirogatta then
		local okisa = MutoDoriMitame.domeOkisaOf(keika, kai.startup)
		domeWoOku(kai, okisa)
		kai.hirogatta = okisa >= 1
	end
	local koi = MutoDoriMitame.domeKoiOf(keika, kai.kieAt)
	local akarusa = MutoDoriMitame.domeAkarusaOf(if kai.uchiAt then keika - kai.uchiAt else nil)
	for _, sen in kai.dome do
		sen.beam.Brightness = akarusa
		sen.beam.Width0 = DEF.Dome.Haba * koi
		sen.beam.Width1 = DEF.Dome.Haba * koi
	end
	kai.kara.Transparency = 1 - (1 - DEF.Kara.Toumei) * koi * akarusa
	kai.yuka.Transparency = 1 - (1 - DEF.Yuka.Toumei) * koi
	local camera = workspace.CurrentCamera
	local cameraAt = if camera then camera.CFrame.Position else nil
	local hashitteiru = false
	for _, buhin in kai.ko do
		koWoUgokasu(kai, buhin, keika, cameraAt)
		if buhin.katachi then
			hashitteiru = true
		end
	end
	return hashitteiru or koi > 0 or kai.tsugi <= #kai.yotei
end

-- キャラクターの行動が変わった（サーバーの時刻 hajime に始めた行動へ）。別の行動を始めた奥義の、次の判定の弧を出さず、ドームを消す
local function kawaru(character: Model, hajime: number)
	for _, kai in kais do
		if kai.character == character and kai.startedAt ~= hajime then
			local keika = hajime - kai.startedAt
			if kai.tsugi <= #kai.yotei then
				count("Yameta", #kai.yotei - kai.tsugi + 1)
				kai.tsugi = #kai.yotei + 1
			end
			kai.kieAt = math.min(kai.kieAt, keika)
		end
	end
end

-- キャラクターの今の行動（サーバーの時刻 hajime に始めた）を時刻 now に知った。見た目 Hankyu の奥義ならドームを出す
local function shiru(character: Model, player: Player, hajime: number, now: number)
	if character:GetAttribute("Action") ~= "Ougi" then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	local timeline =
		KogekiYotei.of(characterIdOf(character, player), "Ougi", nil, numberAttribute(character, "ActionDuration"))
	local hankei = if timeline then MutoDoriMitame.hankeiOf(timeline) else nil
	if not timeline or not hankei then
		return
	end
	local kai = tsukuru(character, root, humanoid, hajime, hankei, timeline)
	-- 消え終わる時刻を過ぎてから知った奥義は出さない
	if not susumeru(kai, now) then
		kai.folder:Destroy()
		return
	end
	local zentai = folderOf()
	kai.folder.Parent = zentai
	Debris:AddItem(kai.folder, kai.kieAt + DEF.Dome.Kie + DEF.Shime.Nokori + DEBRIS_AMARI - (now - hajime))
	table.insert(kais, kai)
	zentai:SetAttribute("Hankei", hankei)
	count("Kaisu")
end

local function update()
	local now = workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			local hajime = numberAttribute(character, "ActionStartedAt")
			if hajime and lastHajime[character] ~= hajime then
				lastHajime[character] = hajime
				kawaru(character, hajime)
				shiru(character, player, hajime, now)
			end
		end
	end
	for character in lastHajime do
		if character.Parent == nil then
			lastHajime[character] = nil
		end
	end
	if #kais > 0 then
		local nokori: { Kai } = {}
		for _, kai in kais do
			if kai.folder.Parent ~= nil and susumeru(kai, now) then
				table.insert(nokori, kai)
			else
				kai.folder:Destroy()
			end
		end
		kais = nokori
	end
end

function MutoDoriController.start()
	folderOf()
	RunService.Heartbeat:Connect(update)
	RunService.PreSimulation:Connect(function()
		if #kais > 0 then
			local now = workspace:GetServerTimeNow()
			for _, kai in kais do
				kenWoFuru(kai, now)
			end
		end
	end)
end

return MutoDoriController
