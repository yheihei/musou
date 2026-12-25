--!strict
-- 乱舞で判定の円を埋め尽くす見た目（#549）の、人物によらない道具。描き手（KataEgaku の Seori・Benten・Kuon・Ichiya）が使う。
-- 点と時刻の計算は ReplicatedStorage.Shared.Arashi。
--
-- - kumu: 部品を予備動作の間に数個ずつ作る（1 フレームに作る部品の上限 Config.Omosa と、当たりの間の引っかかりを避ける）
-- - jimenOf: 点ごとの地面の高さ（山の斜面で浮いたり埋まったりしない）。足もとから離れすぎた所（屋根・崖）は足もとの高さ
-- - tsubu: 粒の元。絵を格子に分けた flipbook は、StartRandom と Framerate 0 で「ばらばらの止まった 1 コマ」にする（字・音符）
-- - fuda: 大きな字・音符の札（BillboardGui）。粒は画質の設定が低いと間引かれるので、大きい物は札で必ず出す

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ground = require(ReplicatedStorage.Shared.Ground)
local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu

local ArashiDogu = {}

-- 粒の絵の格子。音符 4 種と、いろは歌の初めの 16 字（白地に濃い縁。色は粒・札の側で掛ける）
-- px は絵 1 コマの幅（省くと KOMA_PX）。高精細の絵（#579 の刃の爆煙と炎）は 1 コマ 512 px
export type E = { image: string, koma: number, layout: Enum.ParticleFlipbookLayout, px: number? }
ArashiDogu.ONPU =
	{ image = "rbxassetid://113810131233576", koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 } :: E
ArashiDogu.IROHA =
	{ image = "rbxassetid://84708172106072", koma = 4, layout = Enum.ParticleFlipbookLayout.Grid4x4 } :: E
-- 絵 1 コマの幅（px）
local KOMA_PX = 256
-- 青い炎 4 種（#549 の久遠。2 番目は右上へ尾を引く流れ星の形）。組み込みの炎の粒は橙の絵で、青を掛けると濁る
ArashiDogu.HONOO =
	{ image = "rbxassetid://70433817547734", koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 } :: E

-- 1 フレームに作る部品の数の上限
local HITOKOMA = 12
-- 円で広がる乱舞を持つほかの敵将の絵（#552）。橙・赤黒・紫の炎は青い炎と同じ形。手は闇の手（4 番目が拳）、兎は右向きと左向き、
-- 花びら（4 番目が桜の花）、斬は左下から右上への刃の光（3 番目が真っ直ぐ）、火花は着弾の閃光（4 番目が輪）
local function yotsu(id: string): E
	return { image = `rbxassetid://{id}`, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 }
end
ArashiDogu.HONOO_AKA = yotsu("109850057794542")
ArashiDogu.HONOO_KUROAKA = yotsu("100144021799640")
ArashiDogu.HONOO_MURASAKI = yotsu("88668096873262")
ArashiDogu.TE = yotsu("123379190346447")
ArashiDogu.USAGI = yotsu("79805085197813")
ArashiDogu.USAGI_HIDARI = yotsu("83839285929902")
ArashiDogu.HANABIRA = yotsu("79507511913078")
ArashiDogu.ZAN = yotsu("117234852647840")
ArashiDogu.HIBANA = yotsu("100374829909965")
-- 円でない乱舞の狐の絵（#553。宇迦は橙、イズナは青白）。1 正面の頭・2 吠える横顔・3 狐火・4 右へ跳ぶ細長い狐
ArashiDogu.KITSUNE_AKA = yotsu("99075664740137")
ArashiDogu.KITSUNE_AO = yotsu("91898779676105")
-- 刃の C4 の爆煙と火遁の炎（#579。1 コマ 512 px の高精細の 2×2）。爆煙のかたまり、横へ引き伸ばされた煙の筋（右が進む向き）、
-- 噴き上がる炎、爆発の芯の火球。爆煙と筋は白〜灰（色は粒の側で掛ける）、炎と火球は白い芯から橙・赤へ色を付けた絵
local function yotsuSeisai(id: string): E
	return { image = `rbxassetid://{id}`, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2, px = 512 }
end
ArashiDogu.BAKUEN = yotsuSeisai("107427095220588")
ArashiDogu.KEMURI_SUJI = yotsuSeisai("93242978778241")
-- 忍者が現れる・消える時の筆の煙（#632。白〜灰。1 横に広い・2 縦に立ちのぼる・3 丸くはじけた・4 右上へ巻く）
ArashiDogu.KEMURI_FUDE = yotsuSeisai("138382463604359")
ArashiDogu.KATON = yotsuSeisai("120045323162167")
ArashiDogu.BAKUHATSU = yotsuSeisai("119655489985336")
-- 凪紗の影縫いの、地面から噴き上がる影の穂（#649。色を付けた絵。1 真っ直ぐ・2 右へしなる・3 左へしなる・4 低い冠）
ArashiDogu.KAGE = yotsuSeisai("94167428903526")
-- 酉花の毒の C4（#581）と毒手裏剣（#580）の絵（1 コマ 512 px の白黒。色は粒・札の側で掛ける）。毒液の飛沫、右へ飛ぶ粘液の筋
-- （右が進む向き）、弾ける毒の泡
ArashiDogu.DOKU_SHIBUKI = yotsuSeisai("75742302779367")
ArashiDogu.DOKU_EKI = yotsuSeisai("91630463097790")
ArashiDogu.DOKU_AWA = yotsuSeisai("131873587427499")
-- 石舟斎の大典太乱舞の斬光（#582。1 コマ 512 px の 2×2。白〜灰で、色は札の側で掛ける）。1 鋭い三日月・2 深く曲がった弧・
-- 3 ほぼ真っ直ぐな一閃・4 十文字。1 と 3 は左下から右上へ、2 は上から下へ右へ膨らむ
ArashiDogu.ZAN_SEISAI = yotsuSeisai("111195616291610")
-- 金鬼の金遁（#583。1 コマ 512 px の 2×2、白黒。色は掛ける側で）。真上から見た光る地割れ 4 種と、土くれ・砂ぼこり 4 種
ArashiDogu.KINTON_WARE = yotsuSeisai("134273274012065")
ArashiDogu.TSUCHI = yotsuSeisai("137767309941926")
-- 巻物の帯（Beam の絵。Beam は絵の縦を長さの向きに張るので、帯を縦に置いた絵。上下がつながる）
ArashiDogu.KAMI = KataKazari.E.KAMI

-- 片付けで 1 フレームに消す物の数と、片付け終えるまでの秒の上限
local KATAZUKE_HITOKOMA = 8
local KATAZUKE_BYO = 1
-- 地面を探す、足もとからの上と下。これより離れた面は使わない
local JIMEN_UE = 5
local JIMEN_SHITA = 6

-- 作る仕事の並び shigoto を、byo 秒の間に少しずつ進める関数を返す（t は型を出し始めてからの秒）
function ArashiDogu.kumu(shigoto: { () -> () }, byo: number): (t: number) -> ()
	local sunda = 0
	return function(t: number)
		local made = if byo > 0 then math.ceil(#shigoto * math.clamp(t / byo, 0, 1)) else #shigoto
		made = math.min(made, sunda + HITOKOMA)
		while sunda < made do
			sunda += 1
			shigoto[sunda]()
		end
	end
end

-- 並び list の物を、数フレームに分けて消す。乱舞の終わりに札や粒の元を一度に消すと、そのフレームだけ 2〜3 ms かかった
function ArashiDogu.katazukeru(dogu: Dogu, list: { Instance })
	local tsugi = 1
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KATAZUKE_BYO,
		koshin = function()
			for _ = 1, KATAZUKE_HITOKOMA do
				local instance = list[tsugi]
				if not instance then
					return
				end
				tsugi += 1
				instance:Destroy()
			end
		end,
		kesu = function()
			for index = tsugi, #list do
				list[index]:Destroy()
			end
		end,
	})
end

-- 足もとの高さ ashimoto の近くの、点 (x, z) の地面の高さを返す関数。坂を遠くまでたどる時は、手前の点の高さを moto に渡す
-- （足もとから JIMEN_UE より高い地面は、moto なしでは見つからない）
function ArashiDogu.jimenOf(ashimoto: number): (x: number, z: number, moto: number?) -> number
	local nozoku = Ground.excludedOf()
	return function(x: number, z: number, moto: number?): number
		local chikaku = moto or ashimoto
		local hit = Ground.raycast(
			Vector3.new(x, chikaku + JIMEN_UE, z),
			Vector3.new(0, -(JIMEN_UE + JIMEN_SHITA), 0),
			nozoku,
			true
		)
		return if hit then hit.Position.Y else chikaku
	end
end

-- 粒の元を作って oya に入れる。atai はそのまま入れる値。e があれば格子の絵の、ばらばらの 1 コマ
function ArashiDogu.tsubu(oya: Instance, atai: { [string]: any }, e: E?): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.LightInfluence = 0
	if e then
		emitter.Texture = e.image
		emitter.FlipbookLayout = e.layout
		emitter.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		emitter.FlipbookFramerate = NumberRange.new(0)
		emitter.FlipbookStartRandom = true
		-- 濃い縁が透けて消えないよう、光の足し込みをしない
		emitter.LightEmission = 0
	end
	for name, value in atai do
		(emitter :: any)[name] = value
	end
	emitter.Parent = oya
	return emitter
end

-- okisa・katamuki・toumei・mieru は最後に書いた値（同じ値を毎フレーム書き直さない）
export type Fuda = {
	basho: Attachment,
	gui: BillboardGui,
	label: ImageLabel,
	okisa: number,
	katamuki: number,
	toumei: number,
	mieru: boolean,
}

-- 札の絵を、絵 e の ban 番目のコマに替える
function ArashiDogu.komaWoKaeru(label: ImageLabel, e: E, ban: number)
	local koma = (ban - 1) % (e.koma * e.koma)
	label.ImageRectOffset = Vector2.new(koma % e.koma, koma // e.koma) * (e.px or KOMA_PX)
end

-- 絵 e の ban 番目のコマの札を、台 dai に作る（まだ見せない）
function ArashiDogu.fuda(dai: BasePart, e: E, ban: number, iro: Color3): Fuda
	local basho = Instance.new("Attachment")
	basho.Parent = dai
	local gui = Instance.new("BillboardGui")
	gui.Adornee = basho
	gui.LightInfluence = 0
	gui.Enabled = false
	gui.ResetOnSpawn = false
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = e.image
	label.ImageColor3 = iro
	label.ImageRectSize = Vector2.one * (e.px or KOMA_PX)
	ArashiDogu.komaWoKaeru(label, e, ban)
	label.Parent = gui
	gui.Parent = dai
	return { basho = basho, gui = gui, label = label, okisa = 0, katamuki = 0, toumei = 0, mieru = false }
end

-- 札を隠す
function ArashiDogu.fudaWoKakusu(fuda: Fuda)
	if fuda.mieru then
		fuda.mieru = false
		fuda.gui.Enabled = false
	end
end

-- 世界の向き muki の、今の画面での角度（真上から時計回り。度）
function ArashiDogu.gamenKakudoOf(muki: Vector3): number
	local camera = workspace.CurrentCamera
	if not camera then
		return 0
	end
	local cf = camera.CFrame
	return math.deg(math.atan2(muki:Dot(cf.RightVector), muki:Dot(cf.UpVector)))
end

-- 札を置く。okisa はスタッド。カメラのすぐ前の札は隠す（画面を塞がない）。toumei が 1 なら隠す。操作キャラの手前に重なる札は透かす
-- itsumo が true なら、カメラに近くても隠さない（一瞬だけ画面いっぱいに見せる締めの札）
function ArashiDogu.fudaWoOku(
	dogu: Dogu,
	fuda: Fuda,
	ichi: Vector3,
	okisa: number,
	toumei: number,
	katamuki: number,
	itsumo: boolean?
)
	local camera = workspace.CurrentCamera
	local kyori = if camera then (camera.CFrame.Position - ichi).Magnitude else 100
	-- 近いほど薄くし、札の大きさの 0.8 倍 + 4 より近ければ消す
	if not itsumo then
		toumei = math.max(toumei, 1 - math.clamp((kyori - okisa * 0.8 - 4) / 4, 0, 1))
	end
	if toumei >= 0.99 then
		ArashiDogu.fudaWoKakusu(fuda)
		return
	end
	if not fuda.mieru then
		fuda.mieru = true
		fuda.gui.Enabled = true
	end
	fuda.basho.WorldPosition = ichi
	if math.abs(okisa - fuda.okisa) > 0.03 then
		fuda.okisa = okisa
		fuda.gui.Size = UDim2.fromScale(okisa, okisa)
	end
	if math.abs(katamuki - fuda.katamuki) > 1 then
		fuda.katamuki = katamuki
		fuda.label.Rotation = katamuki
	end
	local atarashii = if itsumo then toumei else math.max(toumei, 0.8 * dogu.temaeOf(ichi, okisa / 2 + 1))
	if math.abs(atarashii - fuda.toumei) > 0.03 then
		fuda.toumei = atarashii
		fuda.label.ImageTransparency = atarashii
	end
end

-- 粒の数を、操作キャラの手前に重なる所と、体のすぐそば（SOBA スタッドまで）では減らす割合（1 が減らさない）
local SOBA = 5
function ArashiDogu.herasu(dogu: Dogu, ichi: Vector3, haba: number): number
	local character = Players.LocalPlayer.Character
	local soba = 0
	if character then
		soba = 1 - math.clamp((character:GetPivot().Position - ichi).Magnitude / SOBA - 0.5, 0, 1)
	end
	return 1 - 0.75 * math.max(dogu.temaeOf(ichi, haba), soba)
end

-- 操作キャラの技（C4 と奥義）の粒の絵。選んでいる人物の分だけ、読んだ後も手放さずに持つ（KataKazari.motsu）。手放した絵は低い
-- 解像度から読み直すので、出撃して初めての奥義だけ、粒が約 0.4 秒ぼけていた（#634）。ネムとシャオランの絵は WazaIkimono が持つ
local SOSA: { [string]: { E } } = {
	Jin = {
		ArashiDogu.BAKUEN,
		ArashiDogu.KEMURI_SUJI,
		ArashiDogu.KATON,
		ArashiDogu.BAKUHATSU,
		ArashiDogu.HONOO_AKA,
		ArashiDogu.KEMURI_FUDE,
	},
	Torika = { ArashiDogu.DOKU_SHIBUKI, ArashiDogu.DOKU_EKI, ArashiDogu.DOKU_AWA, ArashiDogu.BAKUEN },
	Sekishusai = { ArashiDogu.ZAN_SEISAI },
	KanaOni = { ArashiDogu.KINTON_WARE, ArashiDogu.TSUCHI },
	Oto = { ArashiDogu.USAGI, ArashiDogu.USAGI_HIDARI },
	Uka = { ArashiDogu.KITSUNE_AKA, ArashiDogu.HONOO_AKA, ArashiDogu.KEMURI_FUDE },
}
local sosaDai: Part? = nil

-- 選んでいる人物の粒の絵に持ち替える
local function sosaWoMotsu()
	local images: { string } = {}
	for _, e in SOSA[Players.LocalPlayer:GetAttribute("CharacterId") or ""] or {} do
		table.insert(images, e.image)
	end
	local mae = sosaDai
	sosaDai = if #images > 0 then KataKazari.motsu("ArashiE", images) else nil
	if mae then
		mae:Destroy()
	end
end

-- 絵とメッシュを先に読む（初めての乱舞の途中まで、粒が出ない・釘が灰色のままになるのを防ぐ）
function ArashiDogu.yomu()
	local list: { Instance } = {}
	for _, e in
		{
			ArashiDogu.ONPU,
			ArashiDogu.IROHA,
			ArashiDogu.HONOO,
			ArashiDogu.HONOO_AKA,
			ArashiDogu.HONOO_KUROAKA,
			ArashiDogu.HONOO_MURASAKI,
			ArashiDogu.TE,
			ArashiDogu.USAGI,
			ArashiDogu.USAGI_HIDARI,
			ArashiDogu.HANABIRA,
			ArashiDogu.ZAN,
			ArashiDogu.HIBANA,
			ArashiDogu.KITSUNE_AKA,
			ArashiDogu.KITSUNE_AO,
			ArashiDogu.BAKUEN,
			ArashiDogu.KEMURI_SUJI,
			ArashiDogu.KEMURI_FUDE,
			ArashiDogu.KATON,
			ArashiDogu.BAKUHATSU,
			ArashiDogu.KAGE,
			ArashiDogu.DOKU_SHIBUKI,
			ArashiDogu.DOKU_EKI,
			ArashiDogu.DOKU_AWA,
			ArashiDogu.ZAN_SEISAI,
			ArashiDogu.KINTON_WARE,
			ArashiDogu.TSUCHI,
		}
	do
		local label = Instance.new("ImageLabel")
		label.Image = e.image
		table.insert(list, label)
		table.insert(list, ArashiDogu.tsubu(label, {}, e))
	end
	local kami = Instance.new("ImageLabel")
	kami.Image = ArashiDogu.KAMI
	table.insert(list, kami)
	local oki = ReplicatedStorage:WaitForChild(KataMesh.FOLDER, 30)
	for name, def in KataMesh.HYO do
		-- まだ上げていないメッシュは、サーバーが作らないので待たない
		if KataMesh.kariKa(def) then
			continue
		end
		local label = Instance.new("ImageLabel")
		label.Image = def.texture
		table.insert(list, label)
		local moto = if oki then oki:WaitForChild(name, 30) else nil
		if moto then
			table.insert(list, moto)
		end
	end
	ContentProvider:PreloadAsync(list)
	for _, instance in list do
		if instance:IsA("ImageLabel") then
			instance:Destroy()
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("CharacterId"):Connect(sosaWoMotsu)
	sosaWoMotsu()
end

return ArashiDogu
