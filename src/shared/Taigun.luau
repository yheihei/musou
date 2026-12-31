--!strict
-- 遠くに見える敵の大軍（#675）の表と計算。見た目だけで、敵の本当の隊ではない。Roblox の API は使わない。描くのは
-- TaigunController（この画面にだけ）、形と色と数の上限は Config.luau の Taigun 節。
--
-- - 列の表は hyo にステージ ID ごとに書く。段が進むたびに列を足し、大軍が寄せて来るように見せる
-- - 行 1 つが列 1 つ。x・z は区画の床の真ん中から（配置の拠点と同じ向き）、高さは描く時に地形へ下ろした線で決める（欄 jimen が
--   あればその高さ）
-- - dan はその列が出る段、owari は消える段（省くと、最後まで）。段の並び（Dankai.luau）に無い dan の列は出さず、検査でも
--   落とさない（段より先に書ける）
-- - 近寄ると本当の隊でないと分かるので、体が列の正面へ Config.Taigun.Chikai より近い間は出さない（mieruKa）
-- - scene を書いた列は、その ID のイベントシーンの間も出す（#692）。シーンの間は段を見ず（決着の後は段の Attribute が空）、
--   距離と向きはカメラから測る。dan を省いて scene だけを書くと、そのシーンの間だけ出る（勝った後だけの列）
-- - scene の列に shot を書くと、カメラがそのショットへ動き始めるまで出さない（#699。先のカットで見せたくない列）
-- - いつ・どこから見て選ぶか（bamenOf・dasuOf）と、旗の色（nunoIroOf）もここで決める。TaigunController は描くだけ

local Config = require("./Config")
local Dankai = require("./Dankai")

local Taigun = {}

export type Retsu = {
	id: string,
	-- 出る段と消える段。dan を省いた列は、戦いの間は出ない
	dan: string?,
	owari: string?,
	-- この ID のイベントシーンの間も出す（#692）。省くと、シーンの間は消える
	scene: string?,
	-- scene のシーンで、カメラがこの名前のショット（EventScenes.luau の Camera の shot）へ動き始めてから出す（#699）。後のカットでも
	-- 出し続ける。省くと、シーンの始めから出す。戦いの間は見ない
	shot: string?,
	x: number,
	z: number,
	-- 列の横の幅（スタッド）
	haba: number,
	-- 1 人ずつ描く兵の数。残りの人は群れの帯で見せる
	ninzu: number,
	-- Config.Taigun.Shurui の名前（帯・旗・松明・土煙の数）
	shurui: string,
	-- 列の正面の向き（度。0 が南 +z、90 が東 +x）。省くと 0
	muki: number?,
	-- 旗の色の組（Config.Taigun.Hata.IroKumi の名前。#692）。省くと Config.Taigun.Hata.Iro
	iro: string?,
	-- 見える遠さ（スタッド。#692）。省くと Config.Taigun.Tooi
	tooi: number?,
	-- 地面の高さ（スタッド。区画の床の上の面から。#692）。列の yoko の負の端（muki が 0 なら西の端、180 なら東の端）から正の端
	-- まで等間隔に並べ、間はまっすぐつなぐ。書いた列は地形へ線を下ろさない。体から 1024 より遠い地形は、端末に読み込まれて
	-- いるとは限らないので、それより遠くから見せる列に書く。省くと、地形へ線を下ろして決める
	jimen: { number }?,
}

-- 列を選ぶ場面（#692）。Sento は戦闘と決着（段で選び、体から見る）、Shiin は列のあるイベントシーン（シーンの ID で選び、
-- カメラから見る）
export type Bamen = "Sento" | "Shiin"

-- 見る所。x・z は区画の床の真ん中から。カメラから見る時は、向き（LookVector の x・z）と、画の左右の端の傾き yokoTan
-- （横の画角の半分の tan）を添える
export type Me = {
	x: number,
	z: number,
	kamera: { mukiX: number, mukiZ: number, yokoTan: number }?,
}

-- 列の中の部品 1 つ。yoko は列の横（正面から見て左右）、mae は正面の側へのずれ、shita・ue は地面からの下の端と上の端、
-- haba・oku は横と奥行き
export type Katachi = {
	kata: "Mure" | "Hei" | "Yari" | "Sao" | "Nuno" | "Taimatsu" | "Tsuchikemuri",
	yoko: number,
	mae: number,
	shita: number,
	ue: number,
	haba: number,
	oku: number,
	-- 揺れのずれと色の選び（0〜1）
	zure: number,
}

local hyo: { [string]: { Retsu } } = {
	-- 甲賀2。谷は x -230・0・230 の 3 本。罠の後は谷の奥、合流と船待ちの前半は 1 列目の陣の向こうの谷の口、船待ちの終わりは
	-- 1 列目の陣と西の尾根の上（東の尾根は夕陽の真下で、上に立たせると日を隠すので置かない）。西と東の谷は、橋向こうの陣から
	-- z 100 が尾根に隠れるので、見える z 168 へ寄せてある
	Koga2 = {
		{
			id = "OkuNishi",
			dan = "Kyushutsu",
			owari = "Funamachi3",
			x = -230,
			z = -330,
			haba = 70,
			ninzu = 8,
			shurui = "Oku",
		},
		{
			id = "OkuNaka",
			dan = "Kyushutsu",
			owari = "Funamachi3",
			x = 0,
			z = -330,
			haba = 70,
			ninzu = 8,
			shurui = "Oku",
		},
		{
			id = "OkuHigashi",
			dan = "Kyushutsu",
			owari = "Funamachi3",
			x = 230,
			z = -330,
			haba = 70,
			ninzu = 8,
			shurui = "Oku",
		},
		{
			id = "KuchiNishi",
			dan = "Goryu",
			owari = "Funamachi3",
			x = -262,
			z = 168,
			haba = 56,
			ninzu = 8,
			shurui = "Jin",
		},
		{ id = "KuchiNaka", dan = "Goryu", x = 0, z = 100, haba = 76, ninzu = 8, shurui = "Jin" },
		{
			id = "KuchiHigashi",
			dan = "Goryu",
			owari = "Funamachi3",
			x = 262,
			z = 168,
			haba = 56,
			ninzu = 8,
			shurui = "Jin",
		},
		{ id = "JinNishi", dan = "Funamachi3", x = -240, z = 232, haba = 70, ninzu = 9, shurui = "Jin" },
		{ id = "JinNaka", dan = "Funamachi3", x = 0, z = 232, haba = 80, ninzu = 10, shurui = "Jin" },
		{ id = "JinHigashi", dan = "Funamachi3", x = 240, z = 232, haba = 70, ninzu = 9, shurui = "Jin" },
		{ id = "OneNishi", dan = "Funamachi3", x = -104, z = 246, haba = 42, ninzu = 8, shurui = "One" },
	},
	-- 甲賀3。南の伊賀の援軍（本物の隊ではない。#695）。本丸の七の砦から見る。城の中からは、灯は塀の上の端より高くないと見えない
	-- （塀の屋根の仰角は 3〜4 度。前の陣の地面の灯は隠れる）ので、南の山の尾根のすぐ下に並べる。段 6a は尾根の下（1470 先）の 2 列、段 6b は
	-- 山の手前の斜面へ下りて来る 2 列と、尾根の下に残る 1 列、前の陣のあたりの 1 列（開いた一の門の中から見える）。jimen は
	-- Koga3Chikei.takasa の高さで、東の端から（地形を変えたら書き直す）
	Koga3 = {
		{
			id = "YamaNishi",
			dan = "Honmaru",
			owari = "Rei",
			x = -420,
			z = 1090,
			haba = 420,
			ninzu = 1,
			shurui = "Yama",
			muki = 180,
			iro = "Iga",
			tooi = 1800,
			jimen = {
				173,
				178,
				183,
				186,
				187,
				186,
				183,
				181,
				180,
				182,
				187,
				197,
				209,
				212,
				210,
				202,
				191,
				181,
				174,
				169,
				166,
				167,
			},
		},
		{
			id = "YamaHigashi",
			dan = "Honmaru",
			owari = "Rei",
			x = 330,
			z = 1090,
			haba = 500,
			ninzu = 1,
			shurui = "Yama",
			muki = 180,
			iro = "Iga",
			tooi = 1800,
			jimen = {
				183,
				183,
				181,
				178,
				176,
				177,
				181,
				181,
				179,
				182,
				189,
				193,
				193,
				190,
				186,
				183,
				181,
				178,
				176,
				175,
				178,
				184,
				190,
				193,
				191,
				187,
			},
		},
		{
			id = "YamaOku",
			dan = "Rei",
			x = -25,
			z = 1090,
			haba = 1210,
			ninzu = 1,
			shurui = "Yama",
			muki = 180,
			iro = "Iga",
			tooi = 1800,
			jimen = {
				183,
				183,
				181,
				178,
				176,
				178,
				181,
				181,
				179,
				182,
				189,
				193,
				193,
				190,
				186,
				183,
				181,
				178,
				175,
				175,
				179,
				185,
				190,
				193,
				191,
				186,
				180,
				177,
				176,
				126,
				68,
				64,
				66,
				72,
				133,
				179,
				173,
				169,
				169,
				172,
				177,
				182,
				186,
				187,
				186,
				183,
				181,
				180,
				182,
				186,
				196,
				208,
				212,
				210,
				202,
				192,
				181,
				174,
				169,
				166,
				167,
			},
		},
		{
			id = "TemaeNishi",
			dan = "Rei",
			x = -480,
			z = 1066,
			haba = 320,
			ninzu = 1,
			shurui = "Yama",
			muki = 180,
			iro = "Iga",
			tooi = 1800,
			jimen = { 113, 112, 112, 113, 114, 123, 142, 164, 176, 171, 163, 155, 149, 146, 146, 147, 151 },
		},
		{
			id = "TemaeHigashi",
			dan = "Rei",
			x = 340,
			z = 1066,
			haba = 480,
			ninzu = 1,
			shurui = "Yama",
			muki = 180,
			iro = "Iga",
			tooi = 1800,
			jimen = {
				154,
				154,
				153,
				152,
				153,
				154,
				145,
				129,
				116,
				115,
				117,
				120,
				121,
				119,
				117,
				114,
				112,
				110,
				116,
				114,
				109,
				112,
				116,
				118,
				118,
			},
		},
		{
			id = "MaeJin",
			dan = "Rei",
			x = 0,
			z = 600,
			haba = 90,
			ninzu = 16,
			shurui = "Jin",
			muki = 180,
			iro = "Iga",
			tooi = 600,
		},
		-- 勝った後のシーン（#699）。風魔は門の無い北の塀の屋根の上（夜の山を背に、手前の陣幕より高い）、伊賀は攻め上がってきた
		-- 抜け道の門の塀の手前。天守の左右（西）の 2 列は、カット 3 の始めの画の外にいる間に置く
		-- （西を向くカット 1 で鬨の声の前に写らないよう、shot で止める）
		{
			id = "KachiKitaNishi",
			scene = "Koga3Kachi",
			x = -168,
			z = -470,
			haba = 94,
			ninzu = 13,
			shurui = "Kakomi",
			muki = 0,
			iro = "Fuma",
			jimen = { 29.6 },
		},
		{
			id = "KachiKitaHigashi",
			scene = "Koga3Kachi",
			x = -73,
			z = -470,
			haba = 94,
			ninzu = 13,
			shurui = "Kakomi",
			muki = 0,
			iro = "Fuma",
			jimen = { 29.6 },
		},
		{
			id = "KachiNishiKita",
			scene = "Koga3Kachi",
			shot = "Kita",
			x = -212,
			z = -437,
			haba = 50,
			ninzu = 13,
			shurui = "Kakomi",
			muki = 90,
			iro = "Fuma",
		},
		{
			id = "KachiNishiMinami",
			scene = "Koga3Kachi",
			shot = "Kita",
			x = -212,
			z = -316,
			haba = 40,
			ninzu = 13,
			shurui = "Kakomi",
			muki = 90,
			iro = "Iga",
		},
		{
			id = "KachiMinamiNishi",
			scene = "Koga3Kachi",
			x = -157,
			z = -216,
			haba = 94,
			ninzu = 13,
			shurui = "Kakomi",
			muki = 180,
			iro = "Iga",
		},
		{
			id = "KachiMinamiHigashi",
			scene = "Koga3Kachi",
			x = -63,
			z = -216,
			haba = 94,
			ninzu = 13,
			shurui = "Kakomi",
			muki = 180,
			iro = "Iga",
		},
	},
}

-- 種類 retsu.shurui で、列の部品の数
function Taigun.buhinOf(retsu: Retsu): number
	local shurui = Config.Taigun.Shurui[retsu.shurui]
	return shurui.Mure
		+ retsu.ninzu
		+ math.floor(retsu.ninzu * shurui.Yari)
		+ shurui.Hata * 2
		+ shurui.Taimatsu
		+ (if shurui.Tsuchikemuri then 1 else 0)
end

-- ステージの列の表。書いていなければ nil
function Taigun.of(stageId: unknown): { Retsu }?
	return if type(stageId) == "string" then hyo[stageId] else nil
end

-- ステージの段の ID から並びの番号を引く表（Dankai.luau の順。1 から）
function Taigun.danBangoOf(stageId: string): { [string]: number }
	local dankai = Dankai.get(stageId)
	local bango = {}
	for index, dan in if dankai then dankai.dan else {} do
		bango[dan.id] = index
	end
	return bango
end

-- 今の段 ima（workspace の Attribute の値）の番号。読めない間と、段が全部済んだ後・決着の後（空）は、前の番号 mae のまま
function Taigun.bangoOf(bango: { [string]: number }, ima: unknown, mae: number): number
	return (if type(ima) == "string" then bango[ima] else nil) or mae
end

-- 並びの始めから、部品の合計が jogen を超えない列だけを残す
local function jogenMade(retsuList: { Retsu }, jogen: number): { Retsu }
	local result, gokei = {}, 0
	for _, retsu in retsuList do
		local kazu = Taigun.buhinOf(retsu)
		if gokei + kazu <= jogen then
			gokei += kazu
			table.insert(result, retsu)
		end
	end
	return result
end

-- 段の番号 ima のときに出す列。後の段の列を先に、部品の合計が jogen を超えない分だけ並べる。bango は Taigun.danBangoOf、
-- mieru はその列を今出してよいか（近すぎないか）
function Taigun.erabu(
	retsuList: { Retsu },
	bango: { [string]: number },
	ima: number,
	jogen: number,
	mieru: (Retsu) -> boolean
): { Retsu }
	local deru = {}
	for index, retsu in retsuList do
		local hajime = if retsu.dan then bango[retsu.dan] else nil
		local owari = if retsu.owari then bango[retsu.owari] else nil
		if hajime and ima >= hajime and not (owari and ima >= owari) and mieru(retsu) then
			table.insert(deru, { retsu = retsu, hajime = hajime, index = index })
		end
	end
	table.sort(deru, function(a, b)
		if a.hajime ~= b.hajime then
			return a.hajime > b.hajime
		end
		return a.index < b.index
	end)
	local narabi = {}
	for _, item in deru do
		table.insert(narabi, item.retsu)
	end
	return jogenMade(narabi, jogen)
end

-- 列の中の、横 yoko・正面の側 mae の所の、区画の床の真ん中からの x と z
function Taigun.ichiOf(retsu: Retsu, yoko: number, mae: number): (number, number)
	local muki = math.rad(retsu.muki or 0)
	local s, c = math.sin(muki), math.cos(muki)
	return retsu.x + yoko * c + mae * s, retsu.z - yoko * s + mae * c
end

-- 見る所 x・z（区画の床の真ん中から。戦いの間は体、シーンの間はカメラ）から、列を出してよいか。列の正面の側へ Chikai 以上
-- 離れ、Tooi（列の tooi があればそちら）以内のとき。
-- 境で点いたり消えたりしないよう、出ていない列（deteiru が false）は Yoyu だけ余分に離れてから出す
function Taigun.mieruKa(retsu: Retsu, x: number, z: number, deteiru: boolean): boolean
	local muki = math.rad(retsu.muki or 0)
	local dx, dz = x - retsu.x, z - retsu.z
	local mae = dx * math.sin(muki) + dz * math.cos(muki)
	local c = Config.Taigun
	local tooi = retsu.tooi or c.Tooi
	return mae >= c.Chikai + (if deteiru then 0 else c.Yoyu) and dx * dx + dz * dz <= tooi * tooi
end

-- 今の場面。流しているシーン scene（無ければ nil）に列があれば Shiin、無ければ戦闘と決着のフェーズの間だけ Sento。
-- どちらでもなければ nil（何も出さない）
function Taigun.bamenOf(retsuList: { Retsu }?, phase: string?, scene: string?): Bamen?
	if scene then
		for _, retsu in retsuList or {} do
			if retsu.scene == scene then
				return "Shiin"
			end
		end
	end
	return if phase == "Battle" or phase == "Ketchaku" then "Sento" else nil
end

-- 列がカメラの画の左右の内に入るか（高さは見ない）。カメラが傾いた分だけ、画の端は横へ広がる
local function utsuruKa(retsu: Retsu, me: Me): boolean
	local kamera = me.kamera
	local nagasa = if kamera then math.sqrt(kamera.mukiX * kamera.mukiX + kamera.mukiZ * kamera.mukiZ) else 0
	-- 真上か真下を向いて左右が決まらない時は、入るとみなす
	if not kamera or nagasa < 1e-3 then
		return true
	end
	local fx, fz, katamuki = kamera.mukiX / nagasa, kamera.mukiZ / nagasa, kamera.yokoTan / nagasa
	local function hashiOf(yoko: number): (number, number)
		local x, z = Taigun.ichiOf(retsu, yoko, 0)
		local dx, dz = x - me.x, z - me.z
		return (dx * fx + dz * fz) * katamuki, dx * fz - dz * fx
	end
	local maeA, yokoA = hashiOf(-retsu.haba / 2)
	local maeB, yokoB = hashiOf(retsu.haba / 2)
	-- 列の端から端までの線を、画の左右の端の内側だけに切る。残る所があれば入る
	local kara, made = 0, 1
	for _, gawa in { 1, -1 } do
		local a, b = maeA - gawa * yokoA, maeB - gawa * yokoB
		if a < 0 and b < 0 then
			return false
		elseif a < 0 then
			kara = math.max(kara, a / (a - b))
		elseif b < 0 then
			made = math.min(made, a / (a - b))
		end
	end
	return kara <= made
end

-- 今の場面 bamen に、me から見て出す列（部品の合計は Config.Taigun.GokeiJogen まで）。Sento は段の番号 ima で、Shiin は
-- シーンの ID scene で選ぶ。Shiin は画に入る列を先に取り、画の外の列は残りの分だけ足す（合計が上限に収まれば、カットが
-- 替わっても組み直さない）。shotMita は、シーンのカメラがそのショットへもう動き始めたか（列の shot。省くと、shot を書いた列は
-- 出さない）。deteiru は、その ID の列が今出ているか
function Taigun.dasuOf(
	retsuList: { Retsu },
	bamen: Bamen,
	joken: {
		bango: { [string]: number },
		ima: number,
		scene: string?,
		shotMita: ((string) -> boolean)?,
		me: Me,
	},
	deteiru: (string) -> boolean
): { Retsu }
	local me, jogen = joken.me, Config.Taigun.GokeiJogen
	local function mieru(retsu: Retsu): boolean
		return Taigun.mieruKa(retsu, me.x, me.z, deteiru(retsu.id))
	end
	if bamen == "Sento" then
		return Taigun.erabu(retsuList, joken.bango, joken.ima, jogen, mieru)
	end
	local shotMita = joken.shotMita
	local function hajimatta(retsu: Retsu): boolean
		return retsu.shot == nil or (shotMita ~= nil and shotMita(retsu.shot))
	end
	local naka: { Retsu }, soto: { Retsu } = {}, {}
	for _, retsu in retsuList do
		if retsu.scene ~= nil and retsu.scene == joken.scene and hajimatta(retsu) and mieru(retsu) then
			table.insert(if utsuruKa(retsu, me) then naka else soto, retsu)
		end
	end
	return jogenMade(table.move(soto, 1, #soto, #naka + 1, naka), jogen)
end

-- 旗の布の色。zure は部品の色の選び（Katachi の zure）
function Taigun.nunoIroOf(retsu: Retsu, zure: number): { number }
	local hata = Config.Taigun.Hata
	local kumi = if retsu.iro then hata.IroKumi[retsu.iro] else hata.Iro
	return kumi[1 + math.floor(zure * #kumi) % #kumi]
end

-- 列の横 yoko の所の、欄 jimen の地面の高さ（区画の床の上の面から）。欄が無ければ nil（地形へ線を下ろす）
function Taigun.jimenOf(retsu: Retsu, yoko: number): number?
	local jimen = retsu.jimen
	if not jimen then
		return nil
	end
	local basho = 1 + math.clamp(yoko / retsu.haba + 0.5, 0, 1) * (#jimen - 1)
	local mae = math.floor(basho)
	local kono = jimen[mae]
	return kono + ((jimen[mae + 1] or kono) - kono) * (basho - mae)
end

-- 列の部品の並び。同じ列はいつも同じ形になる（散らしは列の ID から決める）
function Taigun.katachiOf(retsu: Retsu): { Katachi }
	local c = Config.Taigun
	local shurui = c.Shurui[retsu.shurui]
	local tane = 7
	for index = 1, #retsu.id do
		tane = (tane * 31 + string.byte(retsu.id, index)) % 2147483647
	end
	local function chirashi(): number
		tane = (tane * 16807 + 11) % 2147483647
		return tane / 2147483647
	end
	-- 幅を kazu 等分した index 番目の真ん中から、区切りの幅の割合 yure だけ散らした横の位置
	local function yokoOf(index: number, kazu: number, yure: number): number
		return retsu.haba * ((index - 0.5 + (chirashi() - 0.5) * yure) / kazu - 0.5)
	end
	local list: { Katachi } = {}
	local futosa = shurui.Futosa
	local function tasu(kata: any, yoko: number, mae: number, shita: number, ue: number, haba: number, oku: number)
		table.insert(list, {
			kata = kata,
			yoko = yoko,
			mae = mae,
			shita = shita,
			ue = ue,
			haba = haba,
			oku = oku,
			zure = chirashi(),
		})
	end

	for index = 1, shurui.Mure do
		local ue = c.Mure.Takasa * (0.94 + 0.12 * chirashi())
		tasu("Mure", yokoOf(index, shurui.Mure, 0), -c.Mure.Oku, -1, ue, retsu.haba / shurui.Mure + 0.5, c.Mure.Oku)
	end
	local yari = math.floor(retsu.ninzu * shurui.Yari)
	for index = 1, retsu.ninzu do
		local yoko, mae = yokoOf(index, retsu.ninzu, 0.8), (chirashi() - 0.5) * 6
		local ue = c.Hei.Takasa * (0.92 + 0.16 * chirashi())
		tasu("Hei", yoko, mae, 0, ue, c.Hei.Haba * futosa, c.Hei.Haba * 0.8 * futosa)
		if index <= yari then
			-- 槍は、列の端から端へ散らして持たせる
			local mochi = yokoOf(index, yari, 0.7)
			tasu("Yari", mochi, mae, 1, c.Yari.Takasa * (0.9 + 0.1 * chirashi()), c.Yari.Haba, c.Yari.Haba)
		end
	end
	for index = 1, shurui.Hata do
		local yoko, mae = yokoOf(index, shurui.Hata, 0.6), -7 * chirashi()
		local ue = c.Hata.Takasa * (0.88 + 0.12 * chirashi())
		tasu("Sao", yoko, mae, 0, ue, c.Hata.Sao, c.Hata.Sao)
		tasu("Nuno", yoko, mae, ue - c.Hata.NunoTakasa * futosa, ue, c.Hata.NunoHaba * futosa, 0.15)
	end
	-- 大きくした灯は、下の端の高さを変えずに上へ伸ばす
	local bai = shurui.TaimatsuBai or 1
	for index = 1, shurui.Taimatsu do
		local ue = c.Taimatsu.Takasa + c.Taimatsu.Nagasa * (bai - 1)
		tasu(
			"Taimatsu",
			yokoOf(index, shurui.Taimatsu, 0.7),
			3,
			ue - c.Taimatsu.Nagasa * bai,
			ue,
			c.Taimatsu.Haba * bai,
			c.Taimatsu.Haba * bai
		)
	end
	if shurui.Tsuchikemuri then
		tasu("Tsuchikemuri", 0, -4, 0, 1, retsu.haba, 4)
	end
	return list
end

-- 列 1 つの書き間違い。無ければ nil
local function machigaiOf(retsu: Retsu): string?
	local c = Config.Taigun
	if not c.Shurui[retsu.shurui] then
		return `種類 {retsu.shurui} が Config.Taigun.Shurui に無い`
	elseif retsu.haba <= 0 or retsu.ninzu < 1 or retsu.ninzu % 1 ~= 0 then
		return "幅は 0 より大きく、人数は 1 以上の整数にする"
	elseif Taigun.buhinOf(retsu) > c.RetsuJogen then
		return `部品 {Taigun.buhinOf(retsu)} が上限 {c.RetsuJogen} を超える`
	elseif not retsu.dan and not retsu.scene then
		return "dan か scene のどちらかを書く（どちらも無いと、いつも出ない）"
	elseif retsu.shot and not retsu.scene then
		return "shot は scene と一緒に書く（戦いの間は見ない）"
	elseif retsu.iro and not c.Hata.IroKumi[retsu.iro] then
		return `旗の色の組 {retsu.iro} が Config.Taigun.Hata.IroKumi に無い`
	elseif retsu.tooi and retsu.tooi <= c.Chikai + c.Yoyu then
		return `tooi は {c.Chikai + c.Yoyu} より大きくする（出る所が無い）`
	elseif retsu.jimen and #retsu.jimen == 0 then
		return "jimen は 1 つ以上書く"
	end
	return nil
end

-- 確認用に列を足す workspace の Attribute（読むのは Studio だけ。中身は Retsu の並びの JSON。ID が同じ列は置き換える）
Taigun.TAMESHI_ATTRIBUTE = "TaigunTameshi"

-- 確認用の列の欄の型（JSON なので型も見る。違う型のまま描くと例外になり、表の列まで出なくなる）。SHOURYAKU は省ける欄
local TAMESHI_KATA = { id = "string", x = "number", z = "number", haba = "number", ninzu = "number", shurui = "string" }
local TAMESHI_SHOURYAKU = {
	dan = "string",
	owari = "string",
	scene = "string",
	shot = "string",
	muki = "number",
	iro = "string",
	tooi = "number",
	jimen = "table",
}

-- 確認用の列 item の、型の間違い。無ければ nil
local function kataMachigaiOf(item: any): string?
	if type(item) ~= "table" then
		return "列は { } で書く"
	end
	for ran, kata in TAMESHI_KATA do
		if type(item[ran]) ~= kata then
			return `{ran} は {kata} で書く`
		end
	end
	for ran, kata in TAMESHI_SHOURYAKU do
		if item[ran] ~= nil and type(item[ran]) ~= kata then
			return `{ran} は {kata} で書く`
		end
	end
	for index = 1, if item.jimen then #item.jimen else 0 do
		if type(item.jimen[index]) ~= "number" then
			return "jimen は number の並びで書く"
		end
	end
	return nil
end

-- 表の列 retsuList に、確認用の列 deta（JSON を読んだ物）を足した並び。書き間違えた列は足さず、2 つ目に文で返す
function Taigun.tameshiTasu(retsuList: { Retsu }?, deta: unknown): ({ Retsu }, { string })
	local result: { Retsu }, problems: { string } = {}, {}
	local kaeru: { [string]: boolean } = {}
	for index, item: any in if type(deta) == "table" then deta :: { any } else {} do
		local machigai = kataMachigaiOf(item) or machigaiOf(item)
		if machigai then
			table.insert(problems, `{index} 番目の列: {machigai}`)
		else
			kaeru[item.id] = true
			table.insert(result, item)
		end
	end
	for _, retsu in retsuList or {} do
		if not kaeru[retsu.id] then
			table.insert(result, retsu)
		end
	end
	return result, problems
end

-- 表の書き間違い。無ければ空。段の並びに無い dan は、段が後から足されることがあるので数えない（scene のシーンも
-- 同じ）。シーンの間の合計は、画に入る列から先に取るので数えない
function Taigun.check(): { string }
	local problems = {}
	local c = Config.Taigun
	for stageId, retsuList in hyo do
		local mita: { [string]: boolean } = {}
		local tsukaeru = {}
		for _, retsu in retsuList do
			local na = `{stageId} の大軍の列 {retsu.id}`
			if mita[retsu.id] then
				table.insert(problems, `{na} の ID が重なっている`)
			end
			mita[retsu.id] = true
			local machigai = machigaiOf(retsu)
			if machigai then
				table.insert(problems, `{na}: {machigai}`)
			end
			if c.Shurui[retsu.shurui] then
				table.insert(tsukaeru, retsu)
			end
		end
		local function itsumo(): boolean
			return true
		end
		local bango = Taigun.danBangoOf(stageId)
		for danId, ima in bango do
			local zenbu = #Taigun.erabu(tsukaeru, bango, ima, math.huge, itsumo)
			if #Taigun.erabu(tsukaeru, bango, ima, c.GokeiJogen, itsumo) < zenbu then
				table.insert(
					problems,
					`{stageId} の段 {danId} の大軍の部品の合計が上限 {c.GokeiJogen} を超える`
				)
			end
		end
	end
	return problems
end

return Taigun
