--!strict
-- 石舟斎の奥義「大典太乱舞」の見た目（#141 #106 の PM判断 2026-11-02 17:53「見た目だけ半球にして命中範囲と食い違わせない」）。
-- #582（2026-12-20。案は Codex と相談して決めた）で、水色の半透明の面・足もとの板・均一な線の骨組みを外し、「見えない半球の中を
-- 超高速の居合が切り刻み、斬った瞬間だけ空間に銀白の裂け目（斬光）が現れる」絵にした。形と予定は
-- ReplicatedStorage.Shared.MutoDoriMitame、値は Config.luau の MutoDoriMitame 節と、このファイルの頭の定数（色・太さ・札・粒）。
-- 判定と命中はサーバーだけが決め、ここは見た目だけで、自分の画面だけに描く（サーバーとほかのクライアントへは複製しない）。
-- 新しい Remote は使わず、プレイヤーのキャラクターの行動の Attribute（Action・ActionDuration・ActionStartedAt）を読み、
-- サーバーの時間軸（GetServerTimeNow）で出す。
--
-- - 自分とほかのプレイヤーのキャラクターを Heartbeat の接続1つで見回り、ActionStartedAt が変わったら、奥義の技が見た目 Hankyu の
--   判定を持つときだけ（KogekiYotei.of・MutoDoriMitame.hankeiOf）、部品を作る
-- - 半球の中心は足もと（Ground.ashimotoOf。サーバーの判定の原点と同じ決め方）で、判定の時刻ごとに体の足もとへ置き直す。
--   半径は判定の半径そのもので、発生の間に Hajime の割合から広げ、最初の判定の時には判定の半径になる
-- - 半球の面は描かない。輪郭は、地際の絵の輪（筋の絵の帯。判定のたびに少し明るむ）と、カメラから見て奥側の面に載るごく薄い弧だけ。
--   最後の一撃の後、輪郭は弧ごとに縮んで切れ、消える
-- - 斬撃の弧は判定の時刻に走り出す。1 本の弧は 1 枚の筆の絵（入り → 腹 → 払い。KataKazari.E.HITO_YAIBA）で、下に墨藍の濃い筆を
--   敷く（#649。前は絵の無い白い帯 2 本で、白い板に見えた）。最後の一撃は少しずつ遅れて走り、最後の 1 本が一番太い。
--   判定の時刻の後に知った弧は走り出してからの秒の所から出し、消えた後に知った弧は出さない。行動が変わったか体が無くなったら、
--   次の判定の弧を出さず（サーバーも判定を出さない）、輪郭を消す
-- - 弧の先には斬光の札（ArashiDogu.ZAN_SEISAI）が一瞬出る。連斬の判定ごとの 1 本目（主役の弧）だけ真ん中に大きな札、最後の一撃は
--   角度の違う斬撃が一斉に走り、その交わる所に十文字の札が一瞬光る。弧の後ろには銀の切り屑と薄い白い風の筋の粒
-- - 自分の体と周りの敵を塗りつぶさない。カメラの側（WazaEgakuDogu.kameraGawaOf）と、操作キャラのそば・手前（ArashiDogu.herasu）の
--   弧・札・粒を薄くし、カメラに近い弧は細くする（MutoDoriMitame.chikaiHabaOf）。光の足し込みは弱くし、重なっても白く飛ばさない
-- - 部品は1回の奥義の始めに全部作り、弧は KoMax 本の部品を、札は種類ごとの数を使い回す（超えた弧は出さない）。Part は見えない台の
--   1つだけで、固定し、当たり判定・接触・空間クエリ（カメラの寄りを含む）・影から外す。線はどれも台に付けた Attachment の間の
--   Beam（Attachment の向きを線の向きにして曲げ、円弧に沿わせる）。終わったら ArashiDogu.katazukeru で数フレームに分けて消す。
--   Heartbeat が止まっても残らないよう Debris にも渡す
-- - 連斬の間は刀を半球状に振り回す（本人の 2026-11-03）。物理を進める前（PreSimulation。Animator が Transform を書いた後）に腰を回し、両腕と
--   右手の骨を書いて刃を MutoDoriMitame.kenOf の向きへ向け、手から半球の面まで光の刃を伸ばして、通った跡（Trail）を引く。Transform は複製
--   されないので全員の画面でここが書く。骨の無い体は光の刃だけ。足と胴の形は奥義のクリップのまま
-- - 確かめるために、部品は workspace の Folder の MutoDori（自分の画面にだけある）の子の Folder（Kai。キャラクターごと）に置き、
--   Kai の Attribute に、出した人（Hito）・行動を始めた時刻（Hajime）・半球の半径（Hankei）・部品の数（Buhin）を書く。Folder の
--   MutoDori の Attribute には、出した奥義の数（Kaisu）・出した判定の数（Uchi）・走らせた弧の数（Ko）・部品が足りずに出さなかった弧の数
--   （KoOsaeta）・同時に走った弧の一番多い数（KoSaidai）・消えた後に知って出さなかった判定の数（Miokuri）・行動が変わって出さなかった
--   判定の数（Yameta）と、最後の半球の半径（Hankei）・中心（Chushin）・最後の判定の時刻（UchiAt）・出すのが判定の時刻より遅れた秒の
--   最後と一番大きい値（Zure・ZureSaidai）を書く。サーバーへは複製しないので、Studio の execute_luau の Client で読む

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KataEnshutsuController = require(script.Parent.KataEnshutsuController)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local HoneKaki = require(script.Parent.Parent.HoneKaki)
local KataKazari = require(script.Parent.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)
local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local MutoDoriMitame = require(ReplicatedStorage.Shared.MutoDoriMitame)

type Fuda = ArashiDogu.Fuda

local MutoDoriController = {}

local DEF = Config.MutoDoriMitame
-- 札・粒・片付けの道具（型の描き手と同じ）
local DOGU = KataEnshutsuController.DOGU
local narabi = WazaEgakuDogu.narabi
local iroNarabi = WazaEgakuDogu.iroNarabi

local FOLDER_NAME = "MutoDori"
local KAI_NAME = "Kai"
-- 曲げた Beam を描く細かさ（Beam の Segments）。弧の半分と輪郭の線1本ごと
-- 光の刃の通った跡を引き始める所（刃の根元 0 から切っ先 1 への割合）
local ATO_NE = 0.3
local KO_SEGMENTS = 20
local RINKAKU_SEGMENTS = 10

-- 斬撃の弧。銀の筆（shin）と、下に敷く墨藍の筆（kasa）の 2 枚に、同じ一筆の絵を貼る。太さは弧の Haba に SHIN_HABA・KASA_HABA を
-- 掛ける（絵の余白のぶん太い）。先の細りとかすれは絵が持つ。HIKARI は光の足し込み（重なっても白く飛ばないよう弱く）
local SHIN_HABA = 1.35
local KASA_HABA = 1.75
local SHIN_IRO = Color3.fromRGB(238, 243, 250)
local KASA_IRO = Color3.fromRGB(44, 50, 74)
local SHIN_TOUMEI = 0.06
local KASA_TOUMEI = 0.4
local SHIN_HIKARI = 0.2
local KASA_HIKARI = 0
local KO_E = KataKazari.E.HITO_YAIBA
-- 最後の一撃の弧を、1 本ごとに遅らせる秒と、最後の 1 本の太さの倍率
local SHIME_OKURE = 0.025
local SHIME_SAIGO = 1.5
-- カメラの側の弧・札・粒を減らす割合（自分の奥義、ほかのプレイヤーの奥義）。自分の奥義はカメラのすぐ前で画面を塞ぐ
local KAMERA_GAWA = { 0.35, 0.6 }
-- 濃さをこれより変わった時だけ書き直す
local KOSA_SA = 0.04

-- 輪郭。地際の輪（幅・色・いちばん濃い時の透明度・光の足し込み）と、奥側の弧（幅・透明度・奥へ倒す度）。絵は筋の帯
local WA_HABA = 1.4
local WA_IRO = Color3.fromRGB(200, 212, 228)
local WA_TOUMEI = 0.55
local WA_HIKARI = 0.25
local OKU_HABA = 0.6
local OKU_TOUMEI = 0.86
local OKU_KATAMUKI = 30
local RINKAKU_E = KataKazari.E.KASURE
-- 最後の一撃の後に輪郭が切れる時、弧を縮める割合（消える時に長さが 1 - KIRE になる）
local KIRE = 0.6

-- 斬光の札。KOMA_KAKUDO は絵のコマごとの筋の向き（画面の真上から時計回りの度）で、札を弧の進む向きへ回す。十文字は回して出す
local ZAN = ArashiDogu.ZAN_SEISAI
local KOMA_KAKUDO = { 45, -20, 45, 0 }
-- 絵のコマごとの、三日月の膨らむ向き（筋の向きから時計回りの度。0 は見ない）。膨らみを弧の外へ向ける
local KOMA_FUKURAMI = { -90, 90, 0, 0 }
local FUDA_IRO = Color3.fromRGB(226, 234, 245)
-- 弧の先の札（数・大きさの幅・秒・いちばん濃い時の透明度・弧の走る秒 Hashiri に対する出す時刻の割合）
local SAKI_FUDA = 12
local SAKI_OKISA = { 3.5, 6 }
local SAKI_BYO = 0.16
local SAKI_FUDA_TOUMEI = 0.2
local SAKI_DERU = 0.7
-- 主役の弧（連斬の判定ごとの 1 本目）の真ん中の大きな札
local SHU_FUDA = 3
local SHU_OKISA = { 9, 12 }
local SHU_BYO = 0.17
local SHU_TOUMEI = 0.4
local SHU_DERU = 0.4
-- 最後の一撃の交わりの十文字の札（数・大きさの幅・秒・透明度・出す時刻の割合・足もとからの高さの下限・まとめる距離）
local KOSA_FUDA = 5
local KOSA_OKISA = { 8, 13 }
local KOSA_BYO = 0.24
local KOSA_TOUMEI = 0.1
local KOSA_DERU = 0.6
local KOSA_SAITEI = 2
local KOSA_KANKAKU = 4
-- 札の傾きのばらつき（筋は弧の向きから ± 度、十文字は ± 度）と、十文字が出ている間に回る度
local KAITEN_SUJI = 10
local KAITEN_JUJI = 30
local KAITEN_JUJI_HAYASA = 25
-- 札が出てから濃くなりきるまでの割合と、出た時の大きさの割合
local FUDA_KOIKU = 0.15
local FUDA_HAJIME = 0.75

-- 粒（銀の切り屑と白い風の筋）。IKE は出す Attachment の数（1 フレームに出せる所の数）、KUZU・KAZE は走る弧 1 本が 1 フレームに
-- 出す数、TSUBU_MADE は走り出してから出す秒。風の筋の絵は右が進む向きなので KAZE_KAITEN 度回す
local IKE = 8
local KUZU = 1.4
local KAZE = 0.5
local TSUBU_MADE = 0.12
local KAZE_KAITEN = -90
-- 輪郭が消えた後、粒が消えきるのを待つ秒（片付けで Attachment を消すと粒も消える）
local TSUBU_NOKORI = 0.4

-- 武器の握りの骨の名前（Appearance.luau）。左腕を開く向きの高さの成分（下げる向きが正でない）
local BUKI_GRIP = "BukiGrip"
local HIDARI_SAGE = -0.3
-- 弧の尾と先がこの割合より近ければ描かない（走り出しと消える間際）
local KO_SAISHO = 0.01
-- Debris に渡す秒に足す余り（Heartbeat で消すのが先）
local DEBRIS_AMARI = 1

-- 輪郭の線1本。oku は奥側の弧（カメラに合わせて毎フレーム置き直す）。en は地際の輪の元の形
type RinkakuSen = {
	en: MutoDoriMitame.En?,
	hajime: Attachment,
	owari: Attachment,
	beam: Beam,
}

-- 弧1本の部品。ten は尾と先の2つの点、shin と kasa は銀の筆と下に敷く墨藍の筆の Beam
type KoBuhin = {
	ten: { Attachment },
	shin: Beam,
	kasa: Beam,
	-- 太さの倍率（最後の一撃の最後の 1 本は太い）
	bai: number,
	-- 走っている弧と、走り出す判定の時刻（行動の開始からの秒）。走っていなければ nil
	katachi: MutoDoriMitame.Ko?,
	at: number,
	-- 最後に書いた濃さ（1 が濃い）
	kosa: number,
}

-- 斬光の札1枚。ichi・muki は足もと（台）からの位置と、筋の向き（十文字は nil）。at は出す時刻（行動の開始からの秒）
type Hikari = {
	fuda: Fuda,
	at: number,
	byo: number,
	ichi: Vector3,
	muki: Vector3?,
	koma: number,
	-- 弧の外への向き（三日月の膨らみを向ける。足もとからの向き）
	soto: Vector3?,
	-- 弧の向きからずらす度（十文字は回す度）
	kaiten: number,
	okisa: number,
	toumei: number,
}

-- 刀を振り回す部品。ne は光の刃の根元、saki は先（Attachment は台に付ける）、hikari は根元から先の Beam の芯と外の光、ato は通った跡
type KenBuhin = {
	ne: Attachment,
	-- 通った跡の根元（刃の根元から切っ先への ATO_NE の所）
	atoNe: Attachment,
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
	wa: { RinkakuSen },
	oku: { RinkakuSen },
	ko: { KoBuhin },
	saki: { Hikari },
	shu: { Hikari },
	kosa: { Hikari },
	ike: WazaEgakuDogu.Ike,
	-- 自分の奥義なら 1、ほかのプレイヤーの奥義なら 2（KAMERA_GAWA の添え字）
	tasha: number,
	yotei: { MutoDoriMitame.Uchi },
	tsugi: number,
	hankei: number,
	startup: number,
	-- 輪郭を消し始める時刻（行動の開始からの秒）。最後の判定の時刻か、行動が変わった時刻
	kieAt: number,
	-- 最後に出した判定の時刻（行動の開始からの秒）
	uchiAt: number?,
	-- 輪郭の大きさ・縮める割合・透明度・明るさの、最後に書いた値
	okisa: number,
	nokosu: number,
	waToumei: number,
	akarusa: number,
	-- 刀を振り回す区間と部品と、体の骨
	kenKukan: MutoDoriMitame.KenKukan?,
	ken: KenBuhin,
	hone: { [string]: Bone },
	-- 将の体（骨の表の動きを UgokiController が PreSimulation で書く体）の奥義か。腕と腰の骨を、その後（task.defer）に書く
	ato: boolean,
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

-- 足もとからの vector を Vector3 に
local function v3(v: vector): Vector3
	return (v :: any) :: Vector3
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

-- 筋の絵 image を1枚、長さいっぱいに貼る
local function eWoHaru(beam: Beam, image: string)
	beam.Texture = image
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
end

-- 輪郭の線 sen を、円 en の大きさの倍率 okisa の所へ置く
local function senWoOku(sen: RinkakuSen, en: MutoDoriMitame.En, okisa: number)
	local men = MutoDoriMitame.menOf(en)
	oku(sen.hajime, MutoDoriMitame.tenOf(en, 0) * okisa, MutoDoriMitame.sessenOf(en, 0), men)
	oku(sen.owari, MutoDoriMitame.tenOf(en, 1) * okisa, MutoDoriMitame.sessenOf(en, 1), men)
	local kyoku = MutoDoriMitame.kyokuOf(en, 0, 1) * okisa
	sen.beam.CurveSize0 = kyoku
	sen.beam.CurveSize1 = kyoku
end

-- 地際の輪を、大きさの倍率 okisa と、弧の長さを残す割合 nokosu で置く
local function waWoOku(kai: Kai, okisa: number, nokosu: number)
	for _, sen in kai.wa do
		local en = sen.en
		if en then
			senWoOku(sen, MutoDoriMitame.kiruOf(en, nokosu), okisa)
		end
	end
end

-- 奥側の弧を、今のカメラに合わせて置く
local function okuWoOku(kai: Kai)
	local camera = workspace.CurrentCamera
	local center = kai.dai.Position
	local mukou = if camera then center - camera.CFrame.Position else kai.root.CFrame.LookVector
	mukou = Vector3.new(mukou.X, 0, mukou.Z)
	if mukou.Magnitude < 1e-3 then
		mukou = Vector3.new(0, 0, -1)
	end
	mukou = mukou.Unit
	local ens = MutoDoriMitame.okuKoOf(kai.hankei - OKU_HABA / 2, vector.create(mukou.X, 0, mukou.Z), OKU_KATAMUKI)
	for index, sen in kai.oku do
		local en = ens[index]
		if en then
			senWoOku(sen, MutoDoriMitame.kiruOf(en, kai.nokosu), kai.okisa)
		end
	end
end

-- 半球の中心を足もと center へ置き直す
local function chushinWoOku(kai: Kai, center: Vector3)
	kai.dai.CFrame = CFrame.new(center)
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
	-- 剣気は切っ先の手前から Nagasa まで（半球の面より外へは出さない）
	local te = teWorld - center
	local men = MutoDoriMitame.kenSakiOf(te :: any, muki :: any, kai.hankei) :: any
	ken.ne.Position = te + muki * DEF.Ken.Tsuba
	ken.saki.Position = te + muki * math.min(DEF.Ken.Nagasa, (men - te).Magnitude)
	ken.atoNe.Position = ken.ne.Position:Lerp(ken.saki.Position, ATO_NE)
	ken.shin.Enabled = true
	ken.kasa.Enabled = true
	ken.ato.Enabled = true
	ken.shin.Width0 = DEF.Ken.Haba * jotai.omomi
	ken.kasa.Width0 = DEF.Ken.KasaHaba * jotai.omomi
	ken.shin.Width1 = ken.shin.Width0
	ken.kasa.Width1 = ken.kasa.Width0
	-- 確かめる用に、光の刃の先の足もとからの距離の一番大きい値を書く
	local kyori = ken.saki.Position.Magnitude
	local folder = folderOf()
	if kyori > ((folder:GetAttribute("KenSaidai") :: number?) or 0) then
		folder:SetAttribute("KenSaidai", kyori)
	end
end

-- 輪郭の線を1本作る（まだ透明）。jimen なら地面に寝かせ、でなければカメラへ向ける
local function rinkakuSen(dai: BasePart, en: MutoDoriMitame.En?, haba: number, jimen: boolean): RinkakuSen
	local hajime = Instance.new("Attachment")
	hajime.Parent = dai
	local owari = Instance.new("Attachment")
	owari.Parent = dai
	local beam = beamOf(hajime, owari, dai, WA_IRO, 1, RINKAKU_SEGMENTS)
	beam.FaceCamera = not jimen
	beam.LightEmission = WA_HIKARI
	beam.Width0 = haba
	beam.Width1 = haba
	eWoHaru(beam, RINKAKU_E)
	return { en = en, hajime = hajime, owari = owari, beam = beam }
end

-- 斬光の札を kazuFuda 枚作る（まだ見せない）
local function hikariList(dai: BasePart, kazuFuda: number, koma: number): { Hikari }
	local list: { Hikari } = {}
	for _ = 1, kazuFuda do
		table.insert(list, {
			fuda = ArashiDogu.fuda(dai, ZAN, koma, FUDA_IRO),
			at = -1,
			byo = 0,
			ichi = Vector3.zero,
			muki = nil,
			soto = nil,
			koma = koma,
			kaiten = 0,
			okisa = 0,
			toumei = 1,
		})
	end
	return list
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

	local wa: { RinkakuSen } = {}
	for _, en in MutoDoriMitame.rinkakuOf(hankei, WA_HABA) do
		table.insert(wa, rinkakuSen(dai, en, WA_HABA, true))
	end
	local okuSen: { RinkakuSen } = {}
	for _ = 1, 2 do
		table.insert(okuSen, rinkakuSen(dai, nil, OKU_HABA, false))
	end

	local ko: { KoBuhin } = {}
	for _ = 1, DEF.KoMax do
		local ten: { Attachment } = {}
		for _ = 1, 2 do
			local attachment = Instance.new("Attachment")
			attachment.Parent = dai
			table.insert(ten, attachment)
		end
		-- 弧は半円まで。1 本の曲線で足りる（つなぐと、つなぎ目で帯がねじれて切れ込みが見えた）
		local shin = beamOf(ten[1], ten[2], dai, SHIN_IRO, 1, KO_SEGMENTS)
		shin.LightEmission = SHIN_HIKARI
		shin.Enabled = false
		eWoHaru(shin, KO_E)
		local kasa = beamOf(ten[1], ten[2], dai, KASA_IRO, 1, KO_SEGMENTS)
		kasa.LightEmission = KASA_HIKARI
		kasa.ZOffset = -0.1
		kasa.Enabled = false
		eWoHaru(kasa, KO_E)
		table.insert(ko, { ten = ten, shin = shin, kasa = kasa, bai = 1, katachi = nil, at = 0, kosa = -1 })
	end

	local ike = WazaEgakuDogu.ike(dai, IKE, {
		kuzu = {
			atai = {
				Texture = DOGU.KIRAMEKI,
				Color = iroNarabi({ { 0, { 245, 248, 255 } }, { 1, { 150, 165, 185 } } }),
				Size = narabi({ { 0, 0.24 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.25, 0.5),
				Speed = NumberRange.new(10, 24),
				Drag = 4,
				Acceleration = Vector3.new(0, -25, 0),
				SpreadAngle = Vector2.new(50, 50),
				EmissionDirection = Enum.NormalId.Front,
				-- 飛ぶ向きへ伸びた細い屑に見せる（Squash は負で速さの向きへ伸びる）
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = NumberSequence.new(-1.6),
				LightEmission = 0.5,
			},
		},
		kaze = {
			atai = {
				Color = ColorSequence.new(Color3.fromRGB(235, 240, 248)),
				Size = narabi({ { 0, 0.8 }, { 0.4, 1.8 }, { 1, 2.4 } }),
				Transparency = narabi({ { 0, 0.95 }, { 0.15, 0.72 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.18, 0.3),
				Speed = NumberRange.new(30, 45),
				Drag = 7,
				SpreadAngle = Vector2.new(4, 4),
				EmissionDirection = Enum.NormalId.Front,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Rotation = NumberRange.new(KAZE_KAITEN),
			},
			e = ArashiDogu.KEMURI_SUJI,
		},
	})

	local shinIro, kasaIro = iroOf(DEF.ShinIro), iroOf(DEF.KasaIro)
	local ne, saki = Instance.new("Attachment"), Instance.new("Attachment")
	ne.Parent = dai
	saki.Parent = dai
	-- 切っ先から伸びる剣気。弧と同じ筆の絵で、先へ細る（#649。前は半球の面まで伸びる絵の無い光の棒だった）
	local kenShin = beamOf(ne, saki, dai, shinIro, DEF.ShinToumei, 1)
	kenShin.LightEmission = SHIN_HIKARI
	eWoHaru(kenShin, KO_E)
	local kenKasa = beamOf(ne, saki, dai, kasaIro, DEF.Ken.KasaToumei, 1)
	kenKasa.LightEmission = KASA_HIKARI
	kenKasa.ZOffset = -0.1
	eWoHaru(kenKasa, KO_E)
	-- 通った跡は剣気の先の側に引く（手から半球の面までの全部に引くと、半透明の板が地面と下忍を塗った。#582）。筋の絵で払いに見せる
	local atoNe = Instance.new("Attachment")
	atoNe.Parent = dai
	local ato = Instance.new("Trail")
	ato.Attachment0 = atoNe
	ato.Attachment1 = saki
	ato.Lifetime = DEF.Ken.Ato2
	ato.Color = ColorSequence.new(shinIro)
	ato.Transparency = NumberSequence.new(DEF.Ken.AtoToumei, 1)
	ato.Texture = KataKazari.E.KASURE
	ato.TextureMode = Enum.TextureMode.Stretch
	ato.LightEmission = 0.2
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
		wa = wa,
		oku = okuSen,
		ko = ko,
		saki = hikariList(dai, SAKI_FUDA, 1),
		shu = hikariList(dai, SHU_FUDA, 2),
		kosa = hikariList(dai, KOSA_FUDA, 4),
		ike = ike,
		tasha = if character == Players.LocalPlayer.Character then 1 else 2,
		yotei = yotei,
		tsugi = 1,
		hankei = hankei,
		startup = yotei[1].at,
		kieAt = last.at,
		uchiAt = nil,
		okisa = -1,
		nokosu = 1,
		waToumei = 1,
		akarusa = 1,
		kenKukan = MutoDoriMitame.kenKukanOf(yotei),
		ken = { ne = ne, atoNe = atoNe, saki = saki, shin = kenShin, kasa = kenKasa, ato = ato },
		hone = hone,
		ato = false,
	}
	kenWoKesu(kai)
	chushinWoOku(kai, Ground.ashimotoOf(root.Position))
	folder:SetAttribute("Hito", character.Name)
	folder:SetAttribute("Hajime", startedAt)
	folder:SetAttribute("Hankei", hankei)
	folder:SetAttribute("Buhin", #folder:GetDescendants())
	return kai
end

-- 札の並び list のうち、いちばん早く消える（消えた）札に、足もとからの位置 ichi・筋の向き muki の、絵の koma 番目のコマの
-- 斬光を、時刻 at から byo 秒出す
local function hikaraseru(
	list: { Hikari },
	ichi: vector,
	muki: vector?,
	soto: vector?,
	koma: number,
	okisa: { number },
	byo: number,
	toumei: number,
	at: number
)
	local erabu = list[1]
	for _, item in list do
		if item.at + item.byo < erabu.at + erabu.byo then
			erabu = item
		end
	end
	if not erabu then
		return
	end
	erabu.at = at
	erabu.byo = byo
	erabu.ichi = v3(ichi)
	erabu.muki = if muki then v3(muki) else nil
	erabu.soto = if soto then v3(soto) else nil
	erabu.okisa = okisa[1] + (okisa[2] - okisa[1]) * math.random()
	erabu.toumei = toumei
	erabu.kaiten = (math.random() - 0.5) * 2 * (if muki then KAITEN_SUJI else KAITEN_JUJI)
	if erabu.koma ~= koma then
		erabu.koma = koma
		ArashiDogu.komaWoKaeru(erabu.fuda.label, ZAN, koma)
	end
end

-- 判定 uchi の弧の斬光の札を出す。連斬は弧の先と主役の弧の真ん中、打ち上げは斬り上げる弧の先、最後の一撃は弧の交わる所
local function hikariWoDasu(kai: Kai, uchi: MutoDoriMitame.Uchi, kos: { MutoDoriMitame.Ko })
	local hashiri = DEF.Hashiri
	if uchi.kind == "Shime" then
		for _, ten in MutoDoriMitame.kosaOf(kos, KOSA_SAITEI, KOSA_KANKAKU, KOSA_FUDA) do
			hikaraseru(kai.kosa, ten, nil, nil, 4, KOSA_OKISA, KOSA_BYO, KOSA_TOUMEI, uchi.at + hashiri * KOSA_DERU)
		end
		return
	end
	for index, katachi in kos do
		if uchi.kind == "Uchiage" and index <= DEF.Uchiage.WaKazu then
			continue
		end
		hikaraseru(
			kai.saki,
			MutoDoriMitame.tenOf(katachi, 1),
			MutoDoriMitame.sessenOf(katachi, 1),
			MutoDoriMitame.tenOf(katachi, 1) - katachi.chushin,
			if index % 2 == 1 then 1 else 3,
			SAKI_OKISA,
			SAKI_BYO,
			SAKI_FUDA_TOUMEI,
			uchi.at + hashiri * SAKI_DERU
		)
		if uchi.kind == "Ren" and index == 1 then
			hikaraseru(
				kai.shu,
				MutoDoriMitame.tenOf(katachi, 0.5),
				MutoDoriMitame.sessenOf(katachi, 0.5),
				MutoDoriMitame.tenOf(katachi, 0.5) - katachi.chushin,
				2,
				SHU_OKISA,
				SHU_BYO,
				SHU_TOUMEI,
				uchi.at + hashiri * SHU_DERU
			)
		end
	end
end

-- 判定 uchi の弧を走らせる。部品が足りない弧は出さない
local function hashiraseru(kai: Kai, uchi: MutoDoriMitame.Uchi)
	local kos = MutoDoriMitame.koOf(uchi)
	local aki = 1
	for index, katachi in kos do
		while aki <= #kai.ko and kai.ko[aki].katachi ~= nil do
			aki += 1
		end
		local buhin = kai.ko[aki]
		if not buhin then
			count("KoOsaeta")
		else
			local shime = uchi.kind == "Shime"
			buhin.katachi = katachi
			buhin.at = uchi.at + (if shime then (index - 1) * SHIME_OKURE else 0)
			buhin.bai = if shime and index == #kos then SHIME_SAIGO else 1
			count("Ko")
		end
	end
	hikariWoDasu(kai, uchi, kos)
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

-- 位置 ichi（世界）の弧・札・粒の濃さの倍率（カメラの側と、操作キャラのそば・手前を薄く）
local function kosaOf(kai: Kai, ichi: Vector3, haba: number): number
	return WazaEgakuDogu.kameraGawaOf(kai.dai.Position, ichi, KAMERA_GAWA[kai.tasha])
		* ArashiDogu.herasu(DOGU, ichi, haba)
end

-- 弧の濃さ kosa を Beam の透明度へ書く（入りと払いの薄さは絵が持つ）
local function koKosaWoKaku(buhin: KoBuhin, kosa: number)
	if math.abs(kosa - buhin.kosa) < KOSA_SA then
		return
	end
	buhin.kosa = kosa
	buhin.shin.Transparency = NumberSequence.new(1 - (1 - SHIN_TOUMEI) * kosa)
	buhin.kasa.Transparency = NumberSequence.new(1 - (1 - KASA_TOUMEI) * kosa)
end

-- 弧の部品を隠す
local function koWoKakusu(buhin: KoBuhin)
	buhin.shin.Enabled = false
	buhin.kasa.Enabled = false
end

-- 弧の部品 buhin を、行動の開始からの秒 keika の所へ置く。走り出してすぐの弧の後ろに切り屑と風の筋を出す
local function koWoUgokasu(kai: Kai, buhin: KoBuhin, keika: number, camera: Vector3?)
	local katachi = buhin.katachi
	if not katachi then
		return
	end
	local s = keika - buhin.at
	if s < 0 then
		-- まだ走り出さない（最後の一撃の、遅れて走る弧）
		return
	end
	local ato, saki, futosa = MutoDoriMitame.koJotaiOf(katachi, s)
	if ato == nil or saki == nil or futosa == nil then
		buhin.katachi = nil
		koWoKakusu(buhin)
		return
	end
	local dasu = saki - ato >= KO_SAISHO
	buhin.shin.Enabled = dasu
	buhin.kasa.Enabled = dasu
	if not dasu then
		return
	end
	-- 尾と先の点を置く。カメラに近い所は細くする（真ん中が近い弧は、両端とも細くする）
	local men = MutoDoriMitame.menOf(katachi)
	local center = kai.dai.Position
	local nakaU = (ato + saki) / 2
	local naka = center + v3(MutoDoriMitame.tenOf(katachi, nakaU))
	local nakaChikai = if camera then MutoDoriMitame.chikaiHabaOf((naka - camera).Magnitude) else 1
	local kyoku = MutoDoriMitame.kyokuOf(katachi, ato, saki)
	local haba = { 0, 0 }
	for index, u in { ato, saki } do
		local ten = MutoDoriMitame.tenOf(katachi, u)
		oku(buhin.ten[index], ten, MutoDoriMitame.sessenOf(katachi, u), men)
		local chikai = if camera then MutoDoriMitame.chikaiHabaOf((center + v3(ten) - camera).Magnitude) else 1
		haba[index] = katachi.haba * buhin.bai * futosa * math.min(chikai, nakaChikai)
	end
	for beam, bai in { [buhin.shin] = SHIN_HABA, [buhin.kasa] = KASA_HABA } do
		beam.CurveSize0 = kyoku
		beam.CurveSize1 = kyoku
		beam.Width0 = haba[1] * bai
		beam.Width1 = haba[2] * bai
	end
	local kosa = kosaOf(kai, naka, katachi.kasaHaba)
	koKosaWoKaku(buhin, kosa)
	-- 切り屑と風の筋。通った所のどこかから、屑は外へ、風は進む向きへ
	if s <= TSUBU_MADE then
		local u = ato + (saki - ato) * math.random()
		local ten = MutoDoriMitame.tenOf(katachi, u)
		local ichi = center + v3(ten)
		local sessen = v3(MutoDoriMitame.sessenOf(katachi, u))
		local soto = v3(ten - katachi.chushin)
		soto = if soto.Magnitude > 1e-3 then soto.Unit else Vector3.yAxis
		WazaEgakuDogu.utsu(kai.ike, "kuzu", ichi, (soto * 0.6 - sessen * 0.4).Unit, KUZU * kosa)
		WazaEgakuDogu.utsu(kai.ike, "kaze", ichi, sessen, KAZE * kosa)
	end
end

-- 斬光の札の並び list を、行動の開始からの秒 keika の所へ置く。出ている札があれば true
local function hikariWoOku(kai: Kai, list: { Hikari }, keika: number): boolean
	local deteiru = false
	local center = kai.dai.Position
	for _, item in list do
		local u = if item.byo > 0 then (keika - item.at) / item.byo else -1
		if u < 0 or u >= 1 then
			ArashiDogu.fudaWoKakusu(item.fuda)
			if u < 0 and item.at >= 0 then
				deteiru = true
			end
			continue
		end
		deteiru = true
		local ichi = center + item.ichi
		local okisa = item.okisa * (FUDA_HAJIME + (1 - FUDA_HAJIME) * (1 - (1 - u) ^ 2))
		local koi = if u < FUDA_KOIKU then u / FUDA_KOIKU else 1 - ((u - FUDA_KOIKU) / (1 - FUDA_KOIKU)) ^ 1.3
		local kosa = kosaOf(kai, ichi, okisa / 2) * koi
		local muki = item.muki
		local katamuki = item.kaiten + u * KAITEN_JUJI_HAYASA
		if muki then
			local suji = ArashiDogu.gamenKakudoOf(muki)
			katamuki = suji - KOMA_KAKUDO[item.koma] + item.kaiten
			-- 三日月の膨らみが弧の内を向くなら裏返す
			local fukurami = KOMA_FUKURAMI[item.koma]
			if fukurami ~= 0 and item.soto then
				local sa = (ArashiDogu.gamenKakudoOf(item.soto) - (suji + fukurami) + 180) % 360 - 180
				if math.abs(sa) > 90 then
					katamuki += 180
				end
			end
		end
		ArashiDogu.fudaWoOku(DOGU, item.fuda, ichi, okisa, 1 - (1 - item.toumei) * kosa, katamuki)
	end
	return deteiru
end

-- 輪郭の透明度と明るさを書く（同じ値は書き直さない）
local function rinkakuWoMiseru(kai: Kai, koi: number, akarusa: number)
	local toumei = 1 - (1 - WA_TOUMEI) * koi
	if math.abs(toumei - kai.waToumei) >= 0.01 then
		kai.waToumei = toumei
		local waNarabi = NumberSequence.new(toumei)
		local okuNarabi = NumberSequence.new(1 - (1 - OKU_TOUMEI) * koi)
		for _, sen in kai.wa do
			sen.beam.Transparency = waNarabi
		end
		for _, sen in kai.oku do
			sen.beam.Transparency = okuNarabi
		end
	end
	if math.abs(akarusa - kai.akarusa) >= 0.05 then
		kai.akarusa = akarusa
		for _, list in { kai.wa, kai.oku } do
			for _, sen in list do
				sen.beam.Brightness = akarusa
			end
		end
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
	-- 判定の時刻が来た弧を走らせる。判定の時刻ごとに半球を体の足もとへ置き直す（サーバーの判定の原点と同じ）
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
	-- 輪郭。発生の間に広げ、最後の一撃の後は弧ごとに縮んで切れながら消える
	local koi = MutoDoriMitame.domeKoiOf(keika, kai.kieAt)
	local okisa = MutoDoriMitame.domeOkisaOf(keika, kai.startup)
	local nokosu = 1 - KIRE * math.sqrt(1 - koi)
	if math.abs(okisa - kai.okisa) > 1e-3 or math.abs(nokosu - kai.nokosu) > 1e-3 then
		kai.okisa = okisa
		kai.nokosu = nokosu
		waWoOku(kai, okisa, nokosu)
	end
	if koi > 0 then
		okuWoOku(kai)
	end
	rinkakuWoMiseru(kai, koi, MutoDoriMitame.domeAkarusaOf(if kai.uchiAt then keika - kai.uchiAt else nil))
	local camera = workspace.CurrentCamera
	local cameraAt = if camera then camera.CFrame.Position else nil
	local hashitteiru = false
	for _, buhin in kai.ko do
		koWoUgokasu(kai, buhin, keika, cameraAt)
		if buhin.katachi then
			hashitteiru = true
		end
	end
	local hikaru = hikariWoOku(kai, kai.saki, keika)
	hikaru = hikariWoOku(kai, kai.shu, keika) or hikaru
	hikaru = hikariWoOku(kai, kai.kosa, keika) or hikaru
	WazaEgakuDogu.susumeru(kai.ike)
	-- 粒が消えきるまで（Attachment を消すと粒も消える）
	local tsubu = keika < kai.kieAt + DEF.Rinkaku.Kie + TSUBU_NOKORI
	return hashitteiru or hikaru or tsubu or koi > 0 or kai.tsugi <= #kai.yotei
end

-- 描き終えた奥義の部品を、数フレームに分けて消す（一度に消すとそのフレームだけ重い）
local function katazukeru(kai: Kai)
	if kai.folder.Parent == nil then
		return
	end
	kenWoKesu(kai)
	for _, buhin in kai.ko do
		koWoKakusu(buhin)
	end
	local list: { Instance } = kai.dai:GetChildren()
	table.insert(list, kai.folder)
	ArashiDogu.katazukeru(DOGU, list)
end

-- 奥義 kai を、行動の開始から keika 秒でやめる。次の判定の弧を出さず、輪郭を消す
local function yameru(kai: Kai, keika: number)
	if kai.tsugi <= #kai.yotei then
		count("Yameta", #kai.yotei - kai.tsugi + 1)
		kai.tsugi = #kai.yotei + 1
	end
	kai.kieAt = math.min(kai.kieAt, keika)
end

-- キャラクターの行動が変わった（サーバーの時刻 hajime に始めた行動へ）。別の行動を始めた奥義の、次の判定の弧を出さず、輪郭を消す
local function kawaru(character: Model, hajime: number)
	for _, kai in kais do
		if kai.character == character and kai.startedAt ~= hajime then
			yameru(kai, hajime - kai.startedAt)
		end
	end
end

-- 作った奥義 kai を時刻 now から描き始める。消え終わる時刻を過ぎてから知った奥義は出さない（false）
local function dasu(kai: Kai, now: number): boolean
	if not susumeru(kai, now) then
		kai.folder:Destroy()
		return false
	end
	local zentai = folderOf()
	kai.folder.Parent = zentai
	Debris:AddItem(
		kai.folder,
		kai.kieAt + DEF.Rinkaku.Kie + math.max(DEF.Shime.Nokori, TSUBU_NOKORI) + DEBRIS_AMARI - (now - kai.startedAt)
	)
	table.insert(kais, kai)
	zentai:SetAttribute("Hankei", kai.hankei)
	count("Kaisu")
	return true
end

-- キャラクターの今の行動（サーバーの時刻 hajime に始めた）を時刻 now に知った。見た目 Hankyu の奥義なら部品を作って出す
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
	dasu(tsukuru(character, root, humanoid, hajime, hankei, timeline), now)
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
				katazukeru(kai)
			end
		end
		kais = nokori
	end
end

-- 将の型の乱舞（型の描き手 KataEgaku/Sekishusai.luau が呼ぶ）。将の体 character が、サーバーの時刻 hajime に始めた型 timeline を、
-- プレイヤーの奥義と同じ見た目で描く。見た目 Hankyu の判定が無い型・倒れた体・消え終わった後に知った時は nil
function MutoDoriController.hajimeru(character: Model, hajime: number, timeline: ActionState.Timeline): Kai?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hankei = MutoDoriMitame.hankeiOf(timeline)
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 or not hankei then
		return nil
	end
	local kai = tsukuru(character, root, humanoid, hajime, hankei, timeline)
	kai.ato = true
	return if dasu(kai, workspace:GetServerTimeNow()) then kai else nil
end

-- 将の型が終わった・止まった。まだ出していない判定の弧を出さず、輪郭を消し始める（締めの後なら、そのまま最後まで描く）
function MutoDoriController.tomeru(kai: Kai)
	yameru(kai, workspace:GetServerTimeNow() - kai.startedAt)
end

-- 確かめる用に、1 フレームに掛かった秒の最大（ms）を Folder の Attribute の SaidaiMs に書く（重さ。Config.Omosa の Ms と比べる）
local saidaiMs = 0
local function hakaru(ms: number)
	if ms > saidaiMs then
		saidaiMs = ms
		folderOf():SetAttribute("SaidaiMs", math.floor(ms * 100) / 100)
	end
end

function MutoDoriController.start()
	folderOf()
	RunService.Heartbeat:Connect(function()
		local hajime = os.clock()
		update()
		if #kais > 0 then
			hakaru((os.clock() - hajime) * 1000)
		end
	end)
	RunService.PreSimulation:Connect(function()
		if #kais > 0 then
			local hajime = os.clock()
			local now = workspace:GetServerTimeNow()
			for _, kai in kais do
				if kai.ato then
					-- 後で書く分の重さは、書く所で測る
					task.defer(function()
						local atoHajime = os.clock()
						kenWoFuru(kai, now)
						hakaru((os.clock() - atoHajime) * 1000)
					end)
				else
					kenWoFuru(kai, now)
				end
			end
			hakaru((os.clock() - hajime) * 1000)
		end
	end)
end

return MutoDoriController
