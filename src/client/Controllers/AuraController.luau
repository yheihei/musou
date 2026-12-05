--!strict
-- 全身のオーラの共通の描き手（#331。前は兵站切断だけの HeitanSetsudanController）。サーバーが体に付けたタグ（種類ごとの Tag。
-- Config.luau の Aura 節の Shurui。決まりは ReplicatedStorage.Shared.Aura）を読み、自分の画面にだけ全身のオーラを出す。
-- 判定と能力値はサーバーだけが決め、ここは見た目だけ。文字は出さない。人物 ID・ステージ ID では分けない。
--
-- 種類
-- - 兵站切断（#101 の PM判断 2026-11-05 18:29。本人の「文字の説明はやめて、からだ全体を覆うダウン系のオーラで落ちてるなってのが
--   視覚的にわかるようにしたい」）。タグは ReplicatedStorage.Shared.HeitanSetsudan の TAG（プレイヤー・上忍・首領と、切断の
--   部隊の下忍の全員）。くすんだ青灰が頭から足元へ流れ落ちる。見た目は前と同じ（値は Aura 節の HeitanSetsudan へ写した）
-- - 倒せない強敵（#331 の本人の依頼 2026-12-05「めっちゃオーラ出して素早くして、いかにも強敵みたいにして」）。白の芯に
--   浅葱の縁が、足元から頭の上へ立ちのぼる。強敵が戦場にいる間ずっと出る（無敵とは結ばない）
-- - 種類を足すには、Aura 節の Shurui に行を足し、サーバーが体にその Tag を付ける
--
-- 軽いものを全員に、重いものを主役に重ねる（密集で全員を重い粒で覆わない）
-- - 流れる帯（Beam）は全員。カメラへ向く1枚を頭頂（立ちのぼる種類は頭の上）から足元へ張り、柔らかい模様を流す。動きは
--   エンジンが流し、Lua は毎フレーム触らない。帯はカメラへ寄せて体の手前にも薄く重ねる（中心の面のままだと体に隠れて頭の上の
--   煙にしか見えなかった。2026-11-05 の画面）
-- - 全身の縁取りと薄い色（Highlight）は枠の数まで（Config.luau の HeitanSetsudan 節の HikariMax。Roblox の同時数の上限 31 の
--   うち、将の予兆・鬼神化・構え・当たりの光の分を残す）。枠は種類をまたいで 1 つの予算で、先に取る種類（Aura 節の Saki。
--   強敵）、自分、ほかのプレイヤー、将、カメラに近い下忍の順に渡す（Aura.juniOf・HeitanSetsudan.hikariSentaku）。
--   重い端末（スマホ・タブレット。Ui.isOmoiTanmatsu）の枠は HikariMaxSumaho。確認用に、今の枠の数を
--   Workspace.HeitanSetsudanHikari の Attribute の Jogen に書く
-- - 粒は主役（プレイヤーと将）だけ。低い画質の設定と重い端末では少ないほうの数（Aura.hikuiKa・tsubuRateOf。確認用に
--   Workspace.HeitanSetsudanHikari の Attribute の Hikui）
-- - 強いオーラの部品（#331 の PM判断 2026-12-05 13:20。種類の表の省ける欄。書いた種類の主役だけ）: 重ねる帯（ObiKasane。
--   同じ上端と足元の間に、太さ・模様・速さをずらした帯と白い芯の Beam）、足元の輪（Wa。穴のある円柱の面
--   CylinderHandleAdornment を寝かせて体に付ける）、体のまわりの明かり（Akari。PointLight。影は落とさない）。どれも粒で
--   ないので、低い画質でも残る。動きはエンジンが流し、Lua は毎フレーム作り直さない。欄の無い種類（兵站切断）には作らない。
--   確認用に、今出している数を Workspace.HeitanSetsudanHikari の Attribute の KasaneKazu・WaKazu・AkariKazu に書く
--
-- 落ちる種類は、頭より上に煙を立てない（PM判断 2026-11-05 21:22「頭上の煙だけ除去、全身オーラは維持」）。形は Aura.keiOf
-- - 帯の上端は頭頂で、上へ余白を足さない。高さは武器を含めない体で測る（骨の体は char1 の大きさ、R15 の体は頭の部品の上の面。
--   Model の大きさは持ち上げた武器まで入る）。帯は頭頂で消え、顔の間は薄い
-- - 粒はあごの下の1点から出す。出た瞬間は見えない（同じ点に集まる粒が溜まりに見えない）。体に付いて動く（置いていくと、走って
--   カメラへ向かう間と落ちる間に、残った粒が頭の上に見える）
-- 立ちのぼる種類は、帯の上端を頭頂より上へ伸ばし（Aura 節の UeNobi）、粒は足元から舞い上がる
--
-- 読ませるものを隠さない
-- - 体に別の光（将の予兆・構え・鬼神化・当たり。どれも体の Model の直下の Highlight）が付いている間は、どの種類も縁取りを
--   止めてそちらを見せる。足元の輪も一緒に止める（足元の予兆の範囲を読ませる。Aura.waDasuKa）。帯と粒と明かりは残す
-- - 全画面の効果は出さない
-- - 倒れた体（体力 0）と、戦闘の画面の外（BattleStatus.isVisible。イベントシーンの再生中も）では隠す。カメラのすぐ手前の下忍
--   （TemaeTomei で薄くする距離）と遠い下忍にも出さない
-- - タグが外れたら（区域の外・復旧・戦闘の外・倒れた個体）すぐ消す。1 つの体に 2 種類が付いたら、Yusen の大きいほうだけを出す
-- - タグは読み込みから外れて戻っても付いたまま。体が読み込まれていなければ待ち、読み込みから外れた部品の分は作り直す
-- - 帯と粒と輪と明かりの部品は体の HumanoidRootPart の下に、光は自分のフォルダに置く（サーバーへは複製しない）
-- - 体の部品（char1 か頭）が読み込まれるまでは作らない
--
-- 現れの演出（Aura 節の Araware。#331）: サーバーが将の登場の煙（#336）と同じ時に置く見えない目印の部品（Aura.ARAWARE_TAG）を
-- 見て、その場に短い柱と輪と粒と音を出す。柱と輪は光る部品なので、低い画質でも残る。確認用に、出した回数を
-- Workspace.HeitanSetsudanHikari の Attribute の ArawareKaisu に書く

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Aura = require(ReplicatedStorage.Shared.Aura)
local BattleStatus = require(ReplicatedStorage.Shared.BattleStatus)
local Config = require(ReplicatedStorage.Shared.Config)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local Karada = require(ReplicatedStorage.Shared.Karada)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local PartyClient = require(script.Parent.Parent.PartyClient)
local Ui = require(script.Parent.Parent.Ui)
local EventSceneController = require(script.Parent.EventSceneController)

local AuraController = {}

local player = Players.LocalPlayer

-- 体の見回りの間隔（秒）。タグの付け外しの次のフレームにも見回る
local MIMAWARI_BYO = 0.2

-- 帯の模様
local OBI_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"

local function tomeiOf(oresen: { { number } }): NumberSequence
	local keypoints = {}
	for _, ten in oresen do
		table.insert(keypoints, NumberSequenceKeypoint.new(ten[1], ten[2]))
	end
	return NumberSequence.new(keypoints)
end

local function iroOf(iro: { number }): Color3
	return Color3.fromRGB(iro[1], iro[2], iro[3])
end

-- 種類の定義を Roblox の型に直した値（種類ごとに 1 回だけ組む）
type Mitame = {
	teigi: Aura.Teigi,
	hikariIro: Color3,
	fuchiIro: Color3,
	obiIro: ColorSequence,
	obiTomeiShuyaku: NumberSequence,
	obiTomeiGenin: NumberSequence,
	tsubuIro: ColorSequence,
	tsubuTomei: NumberSequence,
	tsubuSize: NumberSequence,
	tsubuLife: NumberRange,
	tsubuSpeed: NumberRange,
	tsubuSpread: Vector2,
	tsubuKasoku: Vector3,
	-- 主役に重ねる帯（種類の ObiKasane の順）の色と透明度、足元の輪と明かりの色（欄が無ければ空・nil）
	kasane: { { def: Config.AuraKasane, iro: ColorSequence, tomei: NumberSequence } },
	waIro: Color3?,
	akariIro: Color3?,
}

local mitameHyo: { [string]: Mitame } = {}

local function mitameOf(shurui: string): Mitame?
	local ima = mitameHyo[shurui]
	if ima then
		return ima
	end
	local teigi = Aura.teigiOf(shurui)
	if not teigi then
		return nil
	end
	local kasane = {}
	for _, def in teigi.obiKasane do
		table.insert(kasane, { def = def, iro = ColorSequence.new(iroOf(def.Iro)), tomei = tomeiOf(def.Tomei) })
	end
	local mitame: Mitame = {
		teigi = teigi,
		hikariIro = iroOf(teigi.hikariIro),
		fuchiIro = iroOf(teigi.fuchiIro),
		obiIro = ColorSequence.new(iroOf(teigi.obiIro)),
		obiTomeiShuyaku = tomeiOf(teigi.obiTomeiShuyaku),
		obiTomeiGenin = tomeiOf(teigi.obiTomeiGenin),
		tsubuIro = ColorSequence.new(iroOf(teigi.tsubuIro), iroOf(teigi.tsubuIroSaki)),
		tsubuTomei = tomeiOf(teigi.tsubuTomei),
		tsubuSize = NumberSequence.new(teigi.tsubuSize, teigi.tsubuSizeSaki),
		tsubuLife = NumberRange.new(teigi.tsubuLifeMin, teigi.tsubuLifeMax),
		tsubuSpeed = NumberRange.new(teigi.tsubuSpeedMin, teigi.tsubuSpeedMax),
		tsubuSpread = Vector2.new(teigi.tsubuSpread, teigi.tsubuSpread),
		tsubuKasoku = Vector3.new(0, Aura.tsubuKasokuOf(teigi), 0),
		kasane = kasane,
		waIro = if teigi.wa then iroOf(teigi.wa.Iro) else nil,
		akariIro = if teigi.akari then iroOf(teigi.akari.Iro) else nil,
	}
	mitameHyo[shurui] = mitame
	return mitame
end

-- 体1つ分の部品
type Hyoji = {
	-- 出している種類
	shurui: string,
	mitame: Mitame,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	-- 光の枠の順（Aura.juniOf）と、下忍の体か
	juni: number,
	genin: boolean,
	-- 上端と足元の Attachment。帯は上端の Attachment の下に置く
	ue: Attachment,
	shita: Attachment,
	obi: Beam,
	-- 粒の出る点の Attachment と粒（主役だけ）
	kuchi: Attachment?,
	tsubu: ParticleEmitter?,
	-- 重ねる帯（上端の Attachment の下。主役だけ。無ければ空）と、足元の輪・体のまわりの明かり（主役だけ。種類に欄があれば）
	kasane: { Beam },
	wa: CylinderHandleAdornment?,
	akari: PointLight?,
	-- 渡している光。枠から外れていれば無い
	hikari: Highlight?,
}

-- タグの付いた体から引く、作った部品（読み込みを待っている体は false）
local hyoji: { [Instance]: Hyoji | false } = {}
-- 光を持っている体
local hikariMochi: { [Hyoji]: boolean } = {}
-- 足元の輪を持っている体
local waMochi: { [Hyoji]: boolean } = {}
-- 使っていない光
local hikariAki: { Highlight } = {}
local hikariFolder: Folder
local machi = 0
-- 次のフレームに見回るか
local isogi = false
-- 種類の ID の並び（名前の順）
local shuruiList = Aura.shuruiList()
local arawareKaisu = 0

local function hikariWoWatasu(item: Hyoji)
	local hikari = table.remove(hikariAki)
	if not hikari then
		local created = Instance.new("Highlight")
		created.DepthMode = Enum.HighlightDepthMode.Occluded
		created.Enabled = false
		created.Parent = hikariFolder
		hikari = created
	end
	local given = hikari :: Highlight
	local mitame = item.mitame
	given.Name = mitame.teigi.tag
	given.FillColor = mitame.hikariIro
	given.FillTransparency = mitame.teigi.hikariTomei
	given.OutlineColor = mitame.fuchiIro
	given.OutlineTransparency = mitame.teigi.fuchiTomei
	given.Adornee = item.model
	item.hikari = given
	hikariMochi[item] = true
end

local function hikariWoKaesu(item: Hyoji)
	local hikari = item.hikari
	if hikari then
		hikari.Enabled = false
		hikari.Adornee = nil
		table.insert(hikariAki, hikari)
	end
	item.hikari = nil
	hikariMochi[item] = nil
end

local function kesu(item: Hyoji)
	hikariWoKaesu(item)
	waMochi[item] = nil
	-- 重ねる帯は上端の Attachment と一緒に消える
	item.ue:Destroy()
	item.shita:Destroy()
	local kuchi = item.kuchi
	if kuchi then
		kuchi:Destroy()
	end
	local wa = item.wa
	if wa then
		wa:Destroy()
	end
	local akari = item.akari
	if akari then
		akari:Destroy()
	end
end

local function juniOf(model: Model): number
	if model == player.Character then
		return HeitanSetsudan.JUNI.Jibun
	end
	if Players:GetPlayerFromCharacter(model) then
		return HeitanSetsudan.JUNI.Nakama
	end
	local parent = model.Parent
	if parent and parent.Name == "Enemies" then
		return HeitanSetsudan.JUNI.Genin
	end
	return HeitanSetsudan.JUNI.Sho
end

-- 足の裏から頭頂までの高さ（武器を含めない）。ashi は足の裏の HumanoidRootPart の中心からの深さ。体の部品がまだ無ければ nil
local function atamaOf(model: Model, root: BasePart, ashi: number): number?
	local hone = model:FindFirstChild(Karada.PART)
	if hone and hone:IsA("BasePart") then
		return hone.Size.Y
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return ashi + root.CFrame:PointToObjectSpace(head.Position).Y + head.Size.Y / 2
	end
	return nil
end

-- 粒を少ないほうの数にするか（重い端末か、画質の設定が低い。Aura.hikuiKa）
local function hikuiKa(): boolean
	local ok, gashitsu = pcall(function(): number
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return Aura.hikuiKa(Ui.isOmoiTanmatsu(), if ok then gashitsu else 0)
end

-- 上端 ue から足元 shita へ、カメラへ向く帯を 1 枚張る（止めたまま返す）。hayasa は Beam.TextureSpeed（正で上端から足元へ流れ、
-- 負で立ちのぼる）
local function obiWoHaru(
	namae: string,
	ue: Attachment,
	shita: Attachment,
	habaUe: number,
	habaShita: number,
	moyo: number,
	hayasa: number,
	iro: ColorSequence,
	tomei: NumberSequence,
	mae: number,
	hikari: number,
	bunkatsu: number,
	akarusa: number
): Beam
	local obi = Instance.new("Beam")
	obi.Name = namae
	obi.Attachment0 = ue
	obi.Attachment1 = shita
	obi.FaceCamera = true
	obi.Segments = bunkatsu
	obi.Width0 = habaUe
	obi.Width1 = habaShita
	obi.Texture = OBI_TEXTURE
	obi.TextureMode = Enum.TextureMode.Wrap
	obi.TextureLength = moyo
	obi.TextureSpeed = hayasa
	obi.Color = iro
	obi.Transparency = tomei
	obi.ZOffset = mae
	obi.LightEmission = hikari
	obi.Brightness = akarusa
	obi.LightInfluence = 0
	obi.Enabled = false
	obi.Parent = ue
	return obi
end

local function tsukuru(
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	ashi: number,
	atama: number,
	mitame: Mitame
): Hyoji
	local teigi = mitame.teigi
	local kei = Aura.keiOf(teigi, atama, ashi)
	local moto = juniOf(model)
	local isGenin = moto == HeitanSetsudan.JUNI.Genin
	-- 部品の名前は種類のタグから（兵站切断は前と同じ HeitanSetsudanUe など）
	local namae = teigi.tag

	local ue = Instance.new("Attachment")
	ue.Name = namae .. "Ue"
	ue.Position = Vector3.new(0, kei.ueY, 0)
	ue.Parent = root
	local shita = Instance.new("Attachment")
	shita.Name = namae .. "Shita"
	shita.Position = Vector3.new(0, kei.shitaY, 0)
	shita.Parent = root

	local obi = obiWoHaru(
		namae .. "Obi",
		ue,
		shita,
		kei.habaUe,
		kei.habaShita,
		teigi.obiMoyo,
		Aura.obiHayasaOf(teigi),
		mitame.obiIro,
		if isGenin then mitame.obiTomeiGenin else mitame.obiTomeiShuyaku,
		if isGenin then teigi.obiMaeGenin else teigi.obiMaeShuyaku,
		teigi.obiHikari,
		teigi.obiBunkatsu,
		teigi.obiAkarusa
	)

	local kuchi: Attachment? = nil
	local tsubu: ParticleEmitter? = nil
	local kasane: { Beam } = {}
	local wa: CylinderHandleAdornment? = nil
	local akari: PointLight? = nil
	if not isGenin then
		-- 重ねる帯（種類の ObiKasane。後の帯ほど少しカメラへ寄せて、芯を手前に描く）
		for index, item in mitame.kasane do
			table.insert(
				kasane,
				obiWoHaru(
					`{namae}Obi{index + 1}`,
					ue,
					shita,
					kei.takasa * item.def.HabaUe,
					kei.takasa * item.def.HabaShita,
					item.def.Moyo,
					Aura.nagareOf(teigi, item.def.Hayasa),
					item.iro,
					item.tomei,
					teigi.obiMaeShuyaku + index * 0.05,
					item.def.Hikari,
					teigi.obiBunkatsu,
					teigi.obiAkarusa
				)
			)
		end
		-- 足元の輪（種類の Wa）。円柱の面は Z が軸なので寝かせる（予兆の輪 Vfx.waNoIta・影の輪 UgokiController と同じ作り）
		local waKei = Aura.waKeiOf(teigi, kei)
		if waKei and teigi.wa and mitame.waIro then
			local men = Instance.new("CylinderHandleAdornment")
			men.Name = namae .. "Wa"
			men.Height = 0.1
			men.Radius = waKei.soto
			men.InnerRadius = waKei.uchi
			men.CFrame = CFrame.new(0, waKei.y, 0) * CFrame.Angles(math.rad(90), 0, 0)
			men.Color3 = mitame.waIro
			men.Transparency = teigi.wa.Tomei
			men.AlwaysOnTop = false
			men.ZIndex = 0
			men.Visible = false
			men.Adornee = root
			men.Parent = root
			wa = men
		end
		-- 体のまわりの明かり（種類の Akari）。体の中心から照らす
		if teigi.akari and mitame.akariIro then
			local light = Instance.new("PointLight")
			light.Name = namae .. "Akari"
			light.Color = mitame.akariIro
			light.Brightness = teigi.akari.Akarusa
			light.Range = teigi.akari.Todoku
			light.Shadows = false
			light.Enabled = false
			light.Parent = root
			akari = light
		end
		local deguchi = Instance.new("Attachment")
		deguchi.Name = namae .. "Kuchi"
		deguchi.Position = Vector3.new(0, kei.tsubuY, 0)
		deguchi.Parent = root
		kuchi = deguchi
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = namae .. "Tsubu"
		emitter.Texture = teigi.tsubuTexture
		emitter.Rate = Aura.tsubuRateOf(teigi, hikuiKa())
		emitter.Lifetime = mitame.tsubuLife
		emitter.Speed = mitame.tsubuSpeed
		emitter.SpreadAngle = mitame.tsubuSpread
		-- 落ちる種類はあごの下から下へ、立ちのぼる種類は足元から上へ
		emitter.EmissionDirection = if teigi.ue then Enum.NormalId.Top else Enum.NormalId.Bottom
		emitter.Acceleration = mitame.tsubuKasoku
		emitter.Size = mitame.tsubuSize
		emitter.Transparency = mitame.tsubuTomei
		emitter.Color = mitame.tsubuIro
		emitter.LightEmission = teigi.tsubuHikari
		emitter.ZOffset = teigi.obiMaeShuyaku
		emitter.LightInfluence = 0
		emitter.LockedToPart = true
		emitter.Enabled = false
		emitter.Parent = deguchi
		tsubu = emitter
	end

	return {
		shurui = teigi.shurui,
		mitame = mitame,
		model = model,
		root = root,
		humanoid = humanoid,
		juni = Aura.juniOf(teigi, moto),
		genin = isGenin,
		ue = ue,
		shita = shita,
		obi = obi,
		kuchi = kuchi,
		tsubu = tsubu,
		kasane = kasane,
		wa = wa,
		akari = akari,
		hikari = nil,
	}
end

-- 体の部品がそろっていれば、種類 shurui の部品を作る（無ければ false のまま次の見回りで確かめる）
local function dekireba(instance: Instance, shurui: string): Hyoji | false
	local mitame = mitameOf(shurui)
	if not mitame or not instance:IsA("Model") then
		return false
	end
	local model = instance :: Model
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return false
	end
	local ashi = root.Size.Y / 2 + humanoid.HipHeight
	local atama = atamaOf(model, root, ashi)
	if not atama then
		return false
	end
	local item = tsukuru(model, root, humanoid, ashi, atama, mitame)
	if item.wa then
		waMochi[item] = true
	end
	return item
end

local function hazusu(instance: Instance)
	local item = hyoji[instance]
	if item then
		kesu(item)
	end
	hyoji[instance] = nil
end

-- 体 instance に出す種類（付いているタグから 1 つ。Aura.erabu）。どの種類のタグも無ければ nil
local function shuruiOf(instance: Instance): string?
	local tsuiteiru = {}
	for _, shurui in shuruiList do
		local tag = Aura.tagOf(shurui)
		if tag and CollectionService:HasTag(instance, tag) then
			table.insert(tsuiteiru, shurui)
		end
	end
	return Aura.erabu(tsuiteiru)
end

-- 戦闘の画面か（戦闘のフェーズの出撃メンバーで、イベントシーンの再生中でない）
local function isVisible(): boolean
	local partyState = PartyClient.get()
	local me = PartyClient.me()
	return BattleStatus.isVisible(
		if partyState then partyState.phase else nil,
		me == nil or me.waiting,
		EventSceneController.isPlaying()
	)
end

-- 帯と粒と明かりの出し入れ（イベントシーンが粒を止めて戻すので、変わったかは部品の値で見る）。足元の輪は、帯を出している間で
-- 体に別の光が無い時だけ見せるので、毎フレーム step が決める
local function kirikae(item: Hyoji, dasu: boolean, hikui: boolean)
	if item.obi.Enabled ~= dasu then
		item.obi.Enabled = dasu
	end
	for _, obi in item.kasane do
		if obi.Enabled ~= dasu then
			obi.Enabled = dasu
		end
	end
	local akari = item.akari
	if akari and akari.Enabled ~= dasu then
		akari.Enabled = dasu
	end
	local tsubu = item.tsubu
	if tsubu then
		if tsubu.Enabled ~= dasu then
			tsubu.Enabled = dasu
		end
		local rate = Aura.tsubuRateOf(item.mitame.teigi, hikui)
		if tsubu.Rate ~= rate then
			tsubu.Rate = rate
		end
	end
end

local function mimawari()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local kamera = camera.CFrame.Position
	local visible = isVisible()
	local hikui = hikuiKa()
	local params = Config.HeitanSetsudan
	local koho: { HeitanSetsudan.HikariKoho } = {}
	local kasaneKazu, waKazu, akariKazu = 0, 0, 0
	for instance, item in hyoji do
		-- 出す種類を決め直す（タグが外れて、どの種類も無くなった体と、もう消えた体は消す。タグの外れた知らせの順に依らない）
		local shurui = if instance:IsDescendantOf(game) then shuruiOf(instance) else nil
		if not shurui then
			hazusu(instance)
			continue
		end
		local current = item
		-- 読み込みから外れた部品と、種類が替わった体は作り直す（タグは付いたまま）
		if current and (not current.root.Parent or current.shurui ~= shurui) then
			kesu(current)
			current = false
			hyoji[instance] = false
		end
		if not current then
			current = dekireba(instance, shurui)
			hyoji[instance] = current
		end
		if current then
			local kyori = (current.root.Position - kamera).Magnitude
			local dasu = visible and current.humanoid.Health > 0
			if current.genin then
				dasu = dasu and kyori >= Config.TemaeTomei.En and kyori <= params.ObiKyori
			end
			kirikae(current, dasu, hikui)
			if dasu then
				table.insert(koho, { key = current, juni = current.juni, kyori = kyori, ima = current.hikari ~= nil })
				kasaneKazu += #current.kasane
				waKazu += if current.wa then 1 else 0
				akariKazu += if current.akari then 1 else 0
			end
		end
	end
	-- 重い端末（スマホ・タブレット。#204 の下忍の個体の上限と同じ条件。#222 の PM判断 2026-12-02）は枠を減らす
	local jogen = if Ui.isOmoiTanmatsu() then params.HikariMaxSumaho else params.HikariMax
	hikariFolder:SetAttribute("Jogen", jogen)
	hikariFolder:SetAttribute("Hikui", hikui)
	-- 強いオーラの部品を出している数（確認用。重ねる帯・足元の輪・明かり。輪は別の光の間だけ隠れる）
	hikariFolder:SetAttribute("KasaneKazu", kasaneKazu)
	hikariFolder:SetAttribute("WaKazu", waKazu)
	hikariFolder:SetAttribute("AkariKazu", akariKazu)
	local chosen = HeitanSetsudan.hikariSentaku(koho, jogen)
	for _, item in hyoji do
		if item then
			if chosen[item] then
				if not item.hikari then
					hikariWoWatasu(item)
				end
			elseif item.hikari then
				hikariWoKaesu(item)
			end
		end
	end
end

local function step(dt: number)
	machi += dt
	if isogi or machi >= MIMAWARI_BYO then
		isogi = false
		machi = 0
		mimawari()
	end
	-- 体に別の光が付いている間はそちらを見せる（毎フレーム見るのは光を持っている体だけ）
	for item in hikariMochi do
		local hikari = item.hikari
		if hikari then
			local enabled = Aura.fuchiDasuKa(true, item.model:FindFirstChildOfClass("Highlight") ~= nil)
			if hikari.Enabled ~= enabled then
				hikari.Enabled = enabled
			end
		end
	end
	-- 足元の輪も、体に別の光が付いている間は止める（足元の予兆の範囲を読ませる）。帯を出していない体には出さない
	for item in waMochi do
		local wa = item.wa
		if wa then
			local visible = Aura.waDasuKa(item.obi.Enabled, item.model:FindFirstChildOfClass("Highlight") ~= nil)
			if wa.Visible ~= visible then
				wa.Visible = visible
			end
		end
	end
end

-- 光る部品を 1 つ置き、byo 秒で goal へ変えて消す（現れの演出の柱と輪）
local function hikaruBuhin(cframe: CFrame, size: Vector3, iro: Color3, tomei: number, byo: number, goal: Vector3)
	local part = Instance.new("Part")
	part.Name = "Araware"
	part.Shape = Enum.PartType.Cylinder
	part.Size = size
	part.CFrame = cframe
	part.Color = iro
	part.Material = Enum.Material.Neon
	part.Transparency = tomei
	part.CastShadow = false
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = hikariFolder
	Debris:AddItem(part, byo + 0.1)
	TweenService:Create(part, TweenInfo.new(byo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = goal,
		Transparency = 1,
	}):Play()
end

-- 現れの演出（Aura 節の Araware）。サーバーが置いた目印の部品 instance の位置（足元）に、柱と輪と粒と音を出す
local function araware(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local shurui = instance:GetAttribute(Aura.ARAWARE_ATTRIBUTE)
	local def = Aura.arawareOf(if type(shurui) == "string" then shurui else nil)
	if not def or not isVisible() then
		return
	end
	local ashimoto = instance.Position
	local shin, soto = iroOf(def.ShinIro), iroOf(def.SotoIro)
	-- 柱は円柱の軸（X）を上へ向ける。立って、細く伸びて消える
	local tate = CFrame.new(ashimoto + Vector3.new(0, def.Takasa / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local function hashira(haba: number, iro: Color3, tomei: number)
		hikaruBuhin(
			tate,
			Vector3.new(def.Takasa, haba, haba),
			iro,
			tomei,
			def.Byo,
			Vector3.new(def.Takasa * 1.15, haba * 0.12, haba * 0.12)
		)
	end
	hashira(def.Haba, soto, def.SotoTomei)
	hashira(def.Haba * 0.45, shin, def.ShinTomei)
	-- 足元の輪は薄い円柱を寝かせたまま広げる
	local wa = CFrame.new(ashimoto + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	hikaruBuhin(
		wa,
		Vector3.new(0.3, def.Haba, def.Haba),
		soto,
		def.SotoTomei,
		def.Byo,
		Vector3.new(0.3, def.WaHankei * 2, def.WaHankei * 2)
	)
	-- 舞い上がる粒（低い画質の設定と重い端末では少ないほうの数。エンジンも低い画質で間引く）
	local moto = Instance.new("Part")
	moto.Name = "ArawareTsubu"
	moto.Size = Vector3.new(def.Haba, 0.2, def.Haba)
	moto.CFrame = CFrame.new(ashimoto + Vector3.new(0, 0.3, 0))
	moto.Transparency = 1
	moto.Anchored = true
	moto.CanCollide = false
	moto.CanQuery = false
	moto.CanTouch = false
	moto.Parent = hikariFolder
	Debris:AddItem(moto, def.Byo + 1.5)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = def.TsubuTexture
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(def.Byo * 0.7, def.Byo * 1.3)
	emitter.Speed = NumberRange.new(def.Takasa * 0.5, def.Takasa)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Size = NumberSequence.new(0.9, 0.1)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.6, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(shin, soto)
	emitter.LightEmission = 0.9
	emitter.LightInfluence = 0
	emitter.Parent = moto
	local kazu = Aura.arawareTsubuOf(def, hikuiKa())
	task.defer(function()
		if emitter.Parent then
			emitter:Emit(kazu)
		end
	end)
	SoundPlayer.playAt(def.Oto, ashimoto, def.OtoOkisa)
	arawareKaisu += 1
	hikariFolder:SetAttribute("ArawareKaisu", arawareKaisu)
	hikariFolder:SetAttribute("SaigoAraware", shurui)
end

function AuraController.start()
	local folder = Instance.new("Folder")
	-- 名前は前のまま（確認用の Attribute の Jogen を読む道具がある）
	folder.Name = "HeitanSetsudanHikari"
	folder.Parent = workspace
	hikariFolder = folder
	for _, shurui in shuruiList do
		local tag = Aura.tagOf(shurui) :: string
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance: Instance)
			if hyoji[instance] == nil then
				hyoji[instance] = false
			end
			isogi = true
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance: Instance)
			-- ほかの種類のタグが残っている体は、次の見回りで出す種類を決め直す。体ごと消えたか、どの種類も無くなったら消す
			if instance:IsDescendantOf(game) and shuruiOf(instance) ~= nil then
				isogi = true
			else
				hazusu(instance)
			end
		end)
		for _, instance in CollectionService:GetTagged(tag) do
			if hyoji[instance] == nil then
				hyoji[instance] = false
			end
			isogi = true
		end
	end
	CollectionService:GetInstanceAddedSignal(Aura.ARAWARE_TAG):Connect(function(instance: Instance)
		-- 1 つの失敗でほかの表示を止めない
		local ok, problem = pcall(araware, instance)
		if not ok then
			warn(`AuraController: 現れの演出を出せなかった: {problem}`)
		end
	end)
	RunService.Heartbeat:Connect(step)
end

return AuraController
