--!strict
-- サーバーが置く置物（攻城兵器 #303。櫓と罠の置物は #304）の見た目の形の表。見た目の種類（置物の表の欄 mitame。Heiki.luau）
-- と状態から、部品の並びと動かし方を返す。Roblox の API は使わない。秒と振れ幅は Config.luau の OkimonoMitame 節。
-- 描くのはクライアントの描き手（OkimonoEgakuController）で、サーバーは今の状態（Attribute）だけを書く。
--
-- 決まり
-- - 部品は城の部品の表（Iga2ShinShiro.luau の Buhin）と同じ形。位置は模型の足もとの真ん中から（x は右、y は地面からの高さ、
--   z は後ろが +。模型の正面は −z）。向きは yaw・pitch・roll（度。Ry(yaw) · Rx(pitch) · Rz(roll)）。描き手は、置物の場所と
--   向き（サーバーの Attribute の Ichi・Muki）の CFrame に、この局所の CFrame を掛ける
-- - 部品のまとまり（Buhin.group）は、動かす節（Fushi）の名前。Karada は動かさない部品
-- - 節は、守っている間（Katachi.ugoku が true の状態）だけ kamae の小さな動きを続け、ほかの状態では ato の値で止まる。
--   一度きりの動き（Ichido）の間は、秒の割合（0〜1）で引く値の並び ichido をたどる（fushiAtai）
-- - 一度きりの動きは、状態が mae から ato へ変わった瞬間を描き手が見た時だけ出す（ichidoKa）。初めから ato の置物
--   （途中参加・描き手が後から起きた時）は、働き終えた静かな姿だけ
-- - 飛ぶ物（Tobu。石・火矢・矢）は、狙う先（サーバーの Attribute の Nerai1・Nerai2…）へ弧を描いて飛ぶ（tobuIchiOf）。
--   狙う先は、表の欄 nerai の働き（Mon = 門を開ける働きの門、Yagura = 櫓を崩す働きの櫓）の場所（neraiOf。門や櫓の
--   Instance は探さない）
-- - 部品の数は、飛ぶ物を含めて 1 種 BUHIN_MAX まで（検査 OkimonoMitame.spec.luau が固定する）
-- - 兵器 ID・ステージ ID の分岐は書かない。足すときは、種類の行（TEIGI）と形（KUMU）だけ

local Config = require("./Config")
local Iga2ShinShiro = require("./Iga2ShinShiro")

local D = Iga2ShinShiro.dogu

export type Buhin = Iga2ShinShiro.Buhin

-- 節（動かす部品のまとまり）。shurui は動かし方: MawasuX・MawasuY は軸の位置 (x, y, z) を通る局所の X・Y 軸まわりに回す
-- （値は度）、SuberuZ・SuberuY は局所の Z・Y へ滑らせる（値はスタッド）
export type Fushi = {
	shurui: "MawasuX" | "MawasuY" | "SuberuZ" | "SuberuY",
	x: number,
	y: number,
	z: number,
	-- 守っている間の小さな動き。値 = naka + haba × Config の KamaeHaba（倍率）× sin(2π × 秒 ÷ (Config の KamaeShuki × shuki))
	naka: number,
	haba: number,
	shuki: number,
	-- 働いた後・壊れた後の止まった値
	ato: number,
	-- 一度きりの動きの値の並び（{ 秒の割合 0〜1, 値 }。間は線でつなぐ）。省くと、一度きりの動きの間も ato
	ichido: { { number } }?,
}

export type Katachi = {
	buhin: { Buhin },
	fushi: { [string]: Fushi },
	-- この状態の間、節を kamae の小さな動きで動かし続けるか
	ugoku: boolean,
	-- 動かす部品（Karada のほかのまとまりの部品）の数
	ugokuKazu: number,
}

-- 飛ぶ物。kara は出る所（模型の局所）、karaHaba は出る所を左右に並べる幅、sakiTakasa は狙う先の地面からの高さ、chirashi は
-- 狙う先での散らばり（スタッド）。秒と弧の高さは Config（TobuHajime・TobuKankaku・TobuByo・TobuTakasa）
export type Tobu = {
	kazu: number,
	kara: { number },
	karaHaba: number,
	sakiTakasa: number,
	chirashi: number,
	shape: string,
	size: { number },
	color: { number },
	material: string,
	-- 火を付けるか（火矢）と、着いた所に土煙を出すか
	hi: boolean,
	chakudan: boolean,
}

-- 土煙。toki は一度きりの動きの秒の割合（0〜1）、(x, y, z) は模型の局所、kazu は粒の数、okisa は粒の大きさ
export type Kemuri = { toki: number, x: number, y: number, z: number, kazu: number, okisa: number }

export type Ichido = { mae: string, ato: string, tobu: Tobu?, kemuri: { Kemuri } }

export type Teigi = {
	shurui: string,
	-- 見た目のある状態（サーバーの Attribute の Jotai の値）→ 姿
	sugata: { [string]: string },
	-- 狙う先を出す働き（省くと狙う先なし。向きは 0）
	nerai: ("Mon" | "Yagura")?,
	ichido: Ichido?,
}

local OkimonoMitame = {}

-- 描き手が見張るフォルダ（workspace の下）の名前。置物の Model の Attribute の Mitame が種類
OkimonoMitame.FOLDERS = { "Heiki" }
-- 描き手が部品を組むフォルダ（workspace の下。クライアントだけ）と、確認用の Attribute（足した部品の数・動かす部品の数・
-- 一度きりの動きを出した回数）
OkimonoMitame.EGAKU_FOLDER = "OkimonoEgaku"
OkimonoMitame.BUHIN_ATTRIBUTE = "Buhin"
OkimonoMitame.UGOKU_ATTRIBUTE = "Ugoku"
OkimonoMitame.ICHIDO_ATTRIBUTE = "Ichido"
-- 1 種の部品の数の上限（飛ぶ物を含む）と、残骸に残す部品の数の上限
OkimonoMitame.BUHIN_MAX = 80
OkimonoMitame.ZANGAI_MAX = 30
-- 残骸の上の端の高さの上限（低い残骸）
OkimonoMitame.ZANGAI_TAKASA = 5

local KARADA = "Karada"
OkimonoMitame.KARADA = KARADA
-- 姿（種類の行の欄 sugata の値）。KAMAE は節を小さく動かし続ける姿、ATO は働いた後の止まった姿、ZANGAI は KAMAE の姿の
-- 部品を崩した残骸（zangaiOf）。ほかの値は、形を組む関数がそのまま受け取る
local KAMAE, ATO, ZANGAI = "Kamae", "Ato", "Zangai"

local KI = { 120, 90, 60 }
local KI_KOI = { 78, 56, 38 }
local TETSU = { 58, 60, 66 }
local NAWA = { 176, 150, 100 }
local ISHI = { 124, 124, 130 }
local KAWA = { 104, 66, 46 }
local AO = { 60, 84, 140 }
local HADA = { 222, 184, 150 }
local HI = { 255, 150, 60 }

type Kumi = Iga2ShinShiro.Kumi
type Opt = {
	yaw: number?,
	pitch: number?,
	roll: number?,
	shape: string?,
	transparency: number?,
	akari: Iga2ShinShiro.Akari?,
	honoo: Iga2ShinShiro.Honoo?,
	tooku: boolean?,
}

local function kumiOf(): Kumi
	return D.kumiOf({
		kukakuSizeX = 0,
		kukakuSizeZ = 0,
		kyoten = {},
		tsunagari = {},
		mon = {},
		heitanTsunagari = {},
		gun = {},
		honjin = {},
	}, 1)
end

-- 箱。(x, z) を中心に、下の端 y0 から高さ sy
local function hako(
	k: Kumi,
	group: string,
	name: string,
	x: number,
	y0: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: { number },
	material: string,
	opt: Opt?
)
	D.oku(k, group, name, x, y0 + sy / 2, z, sx, sy, sz, color, material, opt)
end

-- 円柱（中心 (x, y, z)、長さ nagasa、直径 d）。jiku は軸の向き: X は左右、Y は縦、Z は前後
local function maru(
	k: Kumi,
	group: string,
	name: string,
	x: number,
	y: number,
	z: number,
	nagasa: number,
	d: number,
	jiku: "X" | "Y" | "Z",
	color: { number },
	material: string
)
	D.oku(k, group, name, x, y, z, nagasa, d, d, color, material, {
		shape = "Cylinder",
		yaw = if jiku == "Z" then 90 else nil,
		roll = if jiku == "Y" then 90 else nil,
	})
end

-- 球（中心 (x, y, z)、直径 d）
local function tama(
	k: Kumi,
	group: string,
	name: string,
	x: number,
	y: number,
	z: number,
	d: number,
	color: { number },
	material: string,
	opt: Opt?
)
	D.oku(k, group, name, x, y, z, d, d, d, color, material, { shape = "Ball", honoo = if opt then opt.honoo else nil })
end

-- 2 点を結ぶ角材（太さ futosa）。部品のローカルの X を 2 点の向きに合わせる: Ry(yaw) · Rz(roll) でローカルの X は
-- (cos roll · cos yaw, sin roll, −cos roll · sin yaw) を向く
local function bo(
	k: Kumi,
	group: string,
	name: string,
	x1: number,
	y1: number,
	z1: number,
	x2: number,
	y2: number,
	z2: number,
	futosa: number,
	color: { number },
	material: string
)
	local dx, dy, dz = x2 - x1, y2 - y1, z2 - z1
	local nagasa = math.sqrt(dx * dx + dy * dy + dz * dz)
	D.oku(k, group, name, (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2, nagasa, futosa, futosa, color, material, {
		yaw = math.deg(math.atan2(-dz, dx)),
		roll = math.deg(math.asin(dy / nagasa)),
	})
end

-- 味方の旗（竿と布。布は節 Hata で揺らす）。(x, z) に、下の端 y0 から高さ takasa の竿
local function hata(k: Kumi, x: number, y0: number, z: number, takasa: number)
	hako(k, KARADA, "Sao", x, y0, z, 0.3, takasa, 0.3, KI_KOI, "Wood")
	hako(k, "Hata", "Nuno", x, y0 + takasa - 2.4, z + 1.3, 0.12, 2.2, 2.6, AO, "Fabric")
end

local function hataFushi(x: number, y: number, z: number): Fushi
	return { shurui = "MawasuY", x = x, y = y, z = z, naka = 0, haba = 12, shuki = 0.7, ato = 0 }
end

--------------------------------------------------------------------------------------------------------------------
-- 形（種類ごと。sugata は姿。KAMAE は守っている間の姿、ATO は働いた後の姿）
--------------------------------------------------------------------------------------------------------------------

-- 衝車。屋根つきの車に、丸太（節 Maruta。前後に滑る）を綱で吊る
local function shosha(k: Kumi, _sugata: string): { [string]: Fushi }
	for _, muki in { -1, 1 } do
		hako(k, KARADA, "Dai", muki * 3.2, 1.6, 0, 0.8, 0.8, 13, KI, "Wood")
		hako(k, KARADA, "Hari", muki * 3.2, 8.4, 0, 0.7, 0.7, 11, KI, "Wood")
		-- 屋根（外の端を下げる）
		D.oku(k, KARADA, "Yane", muki * 2, 9.9, 0, 4.8, 0.4, 12.4, KAWA, "Fabric", { roll = -muki * 30 })
		for _, mae in { -1, 1 } do
			maru(k, KARADA, "Sharin", muki * 4.1, 1.6, mae * 4, 0.8, 3.2, "X", KI_KOI, "Wood")
			hako(k, KARADA, "Hashira", muki * 3.2, 2.4, mae * 4.5, 0.7, 6, 0.7, KI, "Wood")
		end
	end
	for _, z in { -5, 0, 5 } do
		hako(k, KARADA, "Yoko", 0, 1.6, z, 7.2, 0.7, 0.8, KI, "Wood")
	end
	hako(k, KARADA, "Mune", 0, 10.8, 0, 0.6, 0.6, 12.6, KI_KOI, "Wood")
	for _, z in { -3, 3 } do
		hako(k, KARADA, "Tsuri", 0, 5.4, z, 0.2, 5.4, 0.2, NAWA, "Fabric")
	end
	hata(k, 3.2, 9.1, 5.2, 5.4)
	maru(k, "Maruta", "Maruta", 0, 4.6, -1, 14, 1.8, "Z", KI_KOI, "Wood")
	maru(k, "Maruta", "Atama", 0, 4.6, -8.6, 1.6, 2.3, "Z", TETSU, "Metal")
	for _, z in { -4.5, 3 } do
		maru(k, "Maruta", "Taga", 0, 4.6, z, 0.5, 2, "Z", TETSU, "Metal")
	end
	return {
		-- 引いて（+）打つ（−）を 3 回
		Maruta = {
			shurui = "SuberuZ",
			x = 0,
			y = 0,
			z = 0,
			naka = 0,
			haba = 0.4,
			shuki = 1,
			ato = 0,
			ichido = {
				{ 0, 0 },
				{ 0.2, 3.6 },
				{ 0.27, -5 },
				{ 0.45, 3.6 },
				{ 0.52, -5 },
				{ 0.7, 3.6 },
				{ 0.77, -5 },
				{ 1, 0 },
			},
		},
		Hata = hataFushi(3.2, 0, 5.2),
	}
end

-- 投石機。台と 2 組の合掌の上の軸に、腕（節 Ude。軸まわりに回る）。腕の前の端に錘、後ろの端に綱と石。働いた後は石が無く、
-- 腕が立つ
local UDE_JIKU = 9
local function tosekiki(k: Kumi, sugata: string): { [string]: Fushi }
	for _, muki in { -1, 1 } do
		hako(k, KARADA, "Dai", muki * 3, 0.4, 0, 0.9, 0.9, 14, KI, "Wood")
		bo(k, KARADA, "Gassho", muki * 3, 1.3, -4, muki * 3, UDE_JIKU, 0, 0.7, KI, "Wood")
		bo(k, KARADA, "Gassho", muki * 3, 1.3, 4, muki * 3, UDE_JIKU, 0, 0.7, KI, "Wood")
		for _, mae in { -1, 1 } do
			maru(k, KARADA, "Sharin", muki * 3.9, 1, mae * 5.4, 0.7, 2, "X", KI_KOI, "Wood")
		end
	end
	for _, z in { -6, 0, 6 } do
		hako(k, KARADA, "Yoko", 0, 0.4, z, 7, 0.8, 0.9, KI, "Wood")
	end
	maru(k, KARADA, "Jiku", 0, UDE_JIKU, 0, 7.4, 0.7, "X", TETSU, "Metal")
	maru(k, KARADA, "Makiage", 0, 1.9, 6.4, 5, 1.4, "X", KI_KOI, "Wood")
	-- 次の石
	tama(k, KARADA, "IshiYama", 4.9, 0.9, 4.6, 1.8, ISHI, "Slate")
	tama(k, KARADA, "IshiYama", 5.4, 0.8, 6.3, 1.6, ISHI, "Slate")
	tama(k, KARADA, "IshiYama", 4.4, 0.8, 6.6, 1.6, ISHI, "Slate")
	hata(k, -3, 0.4, 6.6, 9)
	-- 腕は、値 0 で水平（短い端が前）。構えは長い端を後ろへ下げた 40 度、働いた後は長い端を上へ立てた −90 度
	hako(k, "Ude", "Ude", 0, UDE_JIKU - 0.4, 3.25, 0.8, 0.8, 13.5, KI_KOI, "Wood")
	hako(k, "Ude", "Omori", 0, UDE_JIKU - 3.4, -3.4, 3, 3, 3, TETSU, "Metal")
	hako(k, "Ude", "Tsuna", 0, UDE_JIKU - 0.1, 11, 0.2, 0.2, 2.4, NAWA, "Fabric")
	if sugata ~= ATO then
		tama(k, "Ude", "Ishi", 0, UDE_JIKU - 0.5, 11.6, 2.2, ISHI, "Slate")
	end
	return {
		Ude = {
			shurui = "MawasuX",
			x = 0,
			y = UDE_JIKU,
			z = 0,
			naka = 40,
			haba = 1.5,
			shuki = 1,
			ato = -90,
			ichido = {
				{ 0, 40 },
				{ 0.1, -70 },
				{ 0.17, -118 },
				{ 0.32, -76 },
				{ 0.5, -100 },
				{ 0.72, -86 },
				{ 1, -90 },
			},
		},
		Hata = hataFushi(-3, 0, 6.6),
	}
end

-- 火矢台。台の上の斜めの棚に矢を並べ、脇に火種の篝（炎の玉は節 Hi で揺れる）と油壺。働いた後は棚の矢が無い
local YA_KAZU = 10
local function hiyadai(k: Kumi, sugata: string): { [string]: Fushi }
	hako(k, KARADA, "Dai", 0, 1.2, 0, 8, 0.6, 6, KI, "WoodPlanks")
	for _, muki in { -1, 1 } do
		for _, mae in { -1, 1 } do
			hako(k, KARADA, "Ashi", muki * 3.4, 0, mae * 2.4, 0.7, 1.2, 0.7, KI_KOI, "Wood")
		end
		hako(k, KARADA, "Sasae", muki * 3, 1.8, -2, 0.5, 3.4, 0.5, KI_KOI, "Wood")
		-- 前の楯
		D.oku(k, KARADA, "Tate", muki * 2.3, 1.5, -4.3, 3.8, 3, 0.4, KI_KOI, "WoodPlanks", { pitch = -10 })
	end
	-- 棚（前を上げる）と矢と穂先の火
	local pitch = 35
	local c, s = math.cos(math.rad(pitch)), math.sin(math.rad(pitch))
	D.oku(k, KARADA, "Tana", 0, 4, -0.5, 7.4, 0.4, 5, KI, "WoodPlanks", { pitch = pitch })
	if sugata ~= ATO then
		for i = 1, YA_KAZU do
			local x = -3.15 + 0.7 * (i - 1)
			D.oku(k, KARADA, "Ya", x, 4.55, -0.75, 0.22, 0.22, 4.6, NAWA, "Wood", { pitch = pitch })
			D.oku(k, KARADA, "Hosaki", x, 4.55 + 2.3 * s, -0.75 - 2.3 * c, 0.4, 0.4, 0.7, HI, "Neon", { pitch = pitch })
		end
	end
	-- 火種の篝（3 本の脚・籠・炎）
	for i = 0, 2 do
		local kaku = math.rad(i * 120 + 30)
		bo(
			k,
			KARADA,
			"KagariAshi",
			5.3 + 1.1 * math.cos(kaku),
			0,
			1.6 + 1.1 * math.sin(kaku),
			5.3,
			2.8,
			1.6,
			0.3,
			TETSU,
			"Metal"
		)
	end
	maru(k, KARADA, "Kago", 5.3, 3, 1.6, 0.9, 1.7, "Y", TETSU, "Metal")
	tama(k, "Hi", "Hi", 5.3, 3.7, 1.6, 1.1, HI, "Neon", { honoo = { okisa = 1, kemuri = false } })
	maru(k, KARADA, "Tsubo", -5.2, 0.9, 1.6, 1.8, 1.5, "Y", KI_KOI, "Slate")
	tama(k, KARADA, "TsuboKuchi", -5.2, 1.9, 1.6, 1, KI_KOI, "Slate")
	hata(k, -3.6, 1.8, 2.6, 7)
	return {
		Hi = { shurui = "SuberuY", x = 0, y = 0, z = 0, naka = 0, haba = 0.08, shuki = 0.2, ato = 0 },
		Hata = hataFushi(-3.6, 0, 2.6),
	}
end

-- 井楼。4 本の柱を貫と筋交いで組んだ高い塔。上の台に欄干と屋根、兵 2 人（節 Hei1・Hei2。上下に動く）。後ろに梯子
local SEIRO_TAKASA = 20
local function seiroHaba(y: number): number
	return 3.5 - 0.9 * y / SEIRO_TAKASA
end
local function seiro(k: Kumi, _sugata: string): { [string]: Fushi }
	local ue = seiroHaba(SEIRO_TAKASA)
	for _, muki in { -1, 1 } do
		for _, mae in { -1, 1 } do
			bo(k, KARADA, "Hashira", muki * 3.5, 0, mae * 3.5, muki * ue, SEIRO_TAKASA, mae * ue, 0.7, KI, "Wood")
			maru(k, KARADA, "Sharin", muki * 4.1, 1, mae * 3.5, 0.6, 2, "X", KI_KOI, "Wood")
			hako(k, KARADA, "YaneHashira", muki * 3.4, SEIRO_TAKASA + 0.5, mae * 3.4, 0.4, 3.6, 0.4, KI_KOI, "Wood")
		end
	end
	-- 貫（3 段 × 4 面）と筋交い（下の 2 段 × 4 面）
	for dan = 1, 3 do
		local y = dan * 5
		local h = seiroHaba(y)
		for _, muki in { -1, 1 } do
			hako(k, KARADA, "Nuki", 0, y - 0.25, muki * h, h * 2 + 0.6, 0.5, 0.5, KI_KOI, "Wood")
			hako(k, KARADA, "Nuki", muki * h, y - 0.25, 0, 0.5, 0.5, h * 2 + 0.6, KI_KOI, "Wood")
		end
		if dan <= 2 then
			local shita = seiroHaba(y - 5)
			for _, muki in { -1, 1 } do
				bo(k, KARADA, "Sujikai", -shita, y - 4.6, muki * shita, h, y - 0.4, muki * h, 0.35, KI, "Wood")
				bo(k, KARADA, "Sujikai", muki * shita, y - 4.6, -shita, muki * h, y - 0.4, h, 0.35, KI, "Wood")
			end
		end
	end
	hako(k, KARADA, "Yuka", 0, SEIRO_TAKASA, 0, 7.6, 0.5, 7.6, KI, "WoodPlanks")
	for _, muki in { -1, 1 } do
		hako(k, KARADA, "Rankan", 0, SEIRO_TAKASA + 0.5, muki * 3.65, 7.6, 1.7, 0.3, KI_KOI, "WoodPlanks")
		hako(k, KARADA, "Rankan", muki * 3.65, SEIRO_TAKASA + 0.5, 0, 0.3, 1.7, 7, KI_KOI, "WoodPlanks")
	end
	-- 屋根（くさびは +Z の側が高い端。棟を真ん中に寄せる）
	D.oku(k, KARADA, "Yane", 0, SEIRO_TAKASA + 5.1, -2.2, 8.8, 2, 4.4, KAWA, "Fabric", { shape = "Wedge" })
	D.oku(k, KARADA, "Yane", 0, SEIRO_TAKASA + 5.1, 2.2, 8.8, 2, 4.4, KAWA, "Fabric", { shape = "Wedge", yaw = 180 })
	-- 梯子（後ろ）
	for _, muki in { -1, 1 } do
		bo(k, KARADA, "Hashigo", muki * 0.9, 0, 5.6, muki * 0.9, SEIRO_TAKASA, 3.2, 0.3, KI_KOI, "Wood")
	end
	for dan = 1, 6 do
		local y = dan * 3
		hako(k, KARADA, "Dan", 0, y, 5.6 - 2.4 * y / SEIRO_TAKASA, 2, 0.25, 0.25, KI_KOI, "Wood")
	end
	hata(k, 3.4, SEIRO_TAKASA + 4.1, 3.4, 6)
	-- 兵（胴・頭・弓）
	local fushi: { [string]: Fushi } = { Hata = hataFushi(3.4, 0, 3.4) }
	for i, x in { -1.7, 1.7 } do
		local group = `Hei{i}`
		hako(k, group, "Do", x, SEIRO_TAKASA + 0.5, -2.4, 1.1, 1.9, 0.7, AO, "Fabric")
		tama(k, group, "Atama", x, SEIRO_TAKASA + 2.9, -2.4, 1, HADA, "SmoothPlastic")
		hako(k, group, "Yumi", x + 0.75, SEIRO_TAKASA + 0.9, -2.9, 0.15, 2.4, 0.15, KI_KOI, "Wood")
		-- 射るたびに沈んで立つ
		fushi[group] = {
			shurui = "SuberuY",
			x = 0,
			y = 0,
			z = 0,
			naka = 0,
			haba = 0.12,
			shuki = if i == 1 then 1 else 1.3,
			ato = 0,
			ichido = {
				{ 0, 0 },
				{ 0.1, -0.4 },
				{ 0.2, 0 },
				{ 0.35, -0.4 },
				{ 0.5, 0 },
				{ 0.65, -0.4 },
				{ 0.8, 0 },
				{ 1, 0 },
			},
		}
	end
	return fushi
end

--------------------------------------------------------------------------------------------------------------------
-- 残骸
--------------------------------------------------------------------------------------------------------------------

-- 決め打ちの乱数（0 以上 1 未満。Iga2ShinShiro と同じ線形合同法）
local function ransu(tane: number): () -> number
	local s = tane % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	return function(): number
		s = (s * 48271) % 2147483647
		return (s - 1) / 2147483646
	end
end

local function kuraku(color: { number }): { number }
	return { math.floor(color[1] * 0.5), math.floor(color[2] * 0.5), math.floor(color[3] * 0.5) }
end

-- 立っている姿の部品の並び moto から、崩れた残骸の並びを作る（全部 Karada。節は無い）。部品を寝かせて足もとへ低く積み、
-- 色を暗くする。光る部品・炎は残さない。ZANGAI_MAX を超える分は、並びから均等に間引く
function OkimonoMitame.zangaiOf(moto: { Buhin }): { Buhin }
	local nokosu: { Buhin } = {}
	for _, buhin in moto do
		if buhin.material ~= "Neon" and not buhin.honoo and not buhin.akari then
			table.insert(nokosu, buhin)
		end
	end
	local rand = ransu(#moto + 7)
	local kazu = math.min(#nokosu, OkimonoMitame.ZANGAI_MAX)
	local result: { Buhin } = {}
	for i = 1, kazu do
		local buhin = nokosu[math.floor((i - 1) * #nokosu / kazu) + 1]
		-- 長い向きを水平に寝かせる（縦に長い部品は roll 90）。寝かせた時の厚みの半分が、中心の高さ
		local nagai = math.max(buhin.sx, buhin.sy, buhin.sz)
		local tate = buhin.sy == nagai and buhin.sy > buhin.sx
		local atsusa = if tate then buhin.sx else buhin.sy
		local kaku = rand() * math.pi * 2
		-- 高い所にあった部品ほど、外へ落ちる
		local soto = 0.6 + buhin.y * 0.12
		table.insert(result, {
			group = KARADA,
			name = `Zangai{i}`,
			x = math.floor((buhin.x * 0.9 + math.cos(kaku) * soto) * 100 + 0.5) / 100,
			y = math.floor((atsusa / 2 + rand() * 1.1) * 100 + 0.5) / 100,
			z = math.floor((buhin.z * 0.9 + math.sin(kaku) * soto) * 100 + 0.5) / 100,
			sx = buhin.sx,
			sy = buhin.sy,
			sz = buhin.sz,
			yaw = math.floor(buhin.yaw + rand() * 80 - 40),
			roll = (if tate then 90 else 0) + math.floor(rand() * 16 - 8),
			color = kuraku(buhin.color),
			material = buhin.material,
			shape = buhin.shape,
		})
	end
	return result
end

--------------------------------------------------------------------------------------------------------------------
-- 種類の表
--------------------------------------------------------------------------------------------------------------------

local YA: Tobu = {
	kazu = 8,
	kara = { 0, SEIRO_TAKASA + 2.2, -3.8 },
	karaHaba = 5,
	sakiTakasa = 10,
	chirashi = 10,
	shape = "Block",
	size = { 0.25, 0.25, 4 },
	color = NAWA,
	material = "Wood",
	hi = false,
	chakudan = false,
}

-- 形を組む関数（種類 → 関数）。姿を受け取って部品を足し、節の表を返す
local KUMU: { [string]: (k: Kumi, sugata: string) -> { [string]: Fushi } } = {
	Shosha = shosha,
	Tosekiki = tosekiki,
	Hiyadai = hiyadai,
	Seiro = seiro,
}

local HEIKI_SUGATA = { Mamoru = KAMAE, Hataraita = ATO, Kowasareta = ZANGAI }

local TEIGI: { [string]: Teigi } = {
	-- 衝車: 丸太が門を打つ（打つたびに前へ土煙）
	Shosha = {
		shurui = "Shosha",
		sugata = HEIKI_SUGATA,
		nerai = "Mon",
		ichido = {
			mae = "Mamoru",
			ato = "Hataraita",
			kemuri = {
				{ toki = 0.27, x = 0, y = 3, z = -10.5, kazu = 10, okisa = 3 },
				{ toki = 0.52, x = 0, y = 3, z = -10.5, kazu = 10, okisa = 3 },
				{ toki = 0.77, x = 0, y = 3, z = -10.5, kazu = 14, okisa = 4 },
			},
		},
	},
	-- 投石機: 石が弧を描いて櫓へ飛ぶ（櫓 1 つに 1 つ）
	Tosekiki = {
		shurui = "Tosekiki",
		sugata = HEIKI_SUGATA,
		nerai = "Yagura",
		ichido = {
			mae = "Mamoru",
			ato = "Hataraita",
			tobu = {
				kazu = 2,
				kara = { 0, UDE_JIKU + 9, 3 },
				karaHaba = 0,
				sakiTakasa = 22,
				chirashi = 0,
				shape = "Ball",
				size = { 2.4, 2.4, 2.4 },
				color = ISHI,
				material = "Slate",
				hi = false,
				chakudan = true,
			},
			kemuri = {},
		},
	},
	-- 火矢台: 火矢の束が門のほうへ飛ぶ
	Hiyadai = {
		shurui = "Hiyadai",
		sugata = HEIKI_SUGATA,
		nerai = "Mon",
		ichido = {
			mae = "Mamoru",
			ato = "Hataraita",
			tobu = {
				kazu = YA_KAZU,
				kara = { 0, 5.8, -2.7 },
				karaHaba = 6.3,
				sakiTakasa = 12,
				chirashi = 16,
				shape = "Block",
				size = { 0.25, 0.25, 4.6 },
				color = HI,
				material = "Neon",
				hi = true,
				chakudan = false,
			},
			kemuri = {},
		},
	},
	-- 井楼: 上の兵が門のほうへ矢を射る
	Seiro = {
		shurui = "Seiro",
		sugata = HEIKI_SUGATA,
		nerai = "Mon",
		ichido = { mae = "Mamoru", ato = "Hataraita", tobu = YA, kemuri = {} },
	},
}

OkimonoMitame.definitions = TEIGI

function OkimonoMitame.get(shurui: unknown): Teigi?
	return if type(shurui) == "string" then TEIGI[shurui] else nil
end

-- 種類 shurui の、状態 jotai の形。表に無い種類・見た目の無い状態は nil。同じ引数には同じ表を返す（書き換えない）
local katachiCache: { [string]: Katachi } = {}
function OkimonoMitame.katachiOf(shurui: unknown, jotai: unknown): Katachi?
	local teigi = OkimonoMitame.get(shurui)
	local sugata = if teigi and type(jotai) == "string" then teigi.sugata[jotai] else nil
	if not teigi or not sugata then
		return nil
	end
	local key = `{teigi.shurui}/{sugata}`
	local cached = katachiCache[key]
	if cached then
		return cached
	end
	local kumu = KUMU[teigi.shurui]
	local k = kumiOf()
	local katachi: Katachi
	if sugata == ZANGAI then
		kumu(k, KAMAE)
		katachi = { buhin = OkimonoMitame.zangaiOf(k.list), fushi = {}, ugoku = false, ugokuKazu = 0 }
	else
		local fushi = kumu(k, sugata)
		local ugokuKazu = 0
		for _, buhin in k.list do
			if fushi[buhin.group] then
				ugokuKazu += 1
			end
		end
		katachi = { buhin = k.list, fushi = fushi, ugoku = sugata == KAMAE, ugokuKazu = ugokuKazu }
	end
	katachiCache[key] = katachi
	return katachi
end

-- 種類 shurui の秒と振れ幅（Config の OkimonoMitame 節。無い種類は全部 0）
local NASHI: Config.OkimonoMitameUgoki = {
	KamaeHaba = 0,
	KamaeShuki = 1,
	IchidoByo = 0,
	TobuHajime = 0,
	TobuKankaku = 0,
	TobuByo = 0,
	TobuTakasa = 0,
	Okure = 0,
}
function OkimonoMitame.ugokiOf(shurui: string, params: Config.OkimonoMitameSection?): Config.OkimonoMitameUgoki
	return (params or Config.OkimonoMitame)[shurui] or NASHI
end

-- 描き手が見た状態の変わり目（mae → ato。初めて見た時の mae は nil）で、一度きりの動きを出すか
function OkimonoMitame.ichidoKa(teigi: Teigi, mae: unknown, ato: unknown): boolean
	local ichido = teigi.ichido
	return ichido ~= nil and mae == ichido.mae and ato == ichido.ato
end

-- 節の今の値。ugoku は守っている間の小さな動きを続けるか（Katachi.ugoku）、t は秒（描き手の時計）、wariai は一度きりの
-- 動きの秒の割合（0〜1。出していなければ nil）
function OkimonoMitame.fushiAtai(
	fushi: Fushi,
	ugoki: Config.OkimonoMitameUgoki,
	ugoku: boolean,
	t: number,
	wariai: number?
): number
	if wariai then
		local narabi = fushi.ichido
		if not narabi or #narabi == 0 then
			return fushi.ato
		end
		local mae = narabi[1]
		if wariai <= mae[1] then
			return mae[2]
		end
		for i = 2, #narabi do
			local tsugi = narabi[i]
			if wariai <= tsugi[1] then
				local haba = tsugi[1] - mae[1]
				local p = if haba > 0 then (wariai - mae[1]) / haba else 1
				return mae[2] + (tsugi[2] - mae[2]) * p
			end
			mae = tsugi
		end
		return mae[2]
	end
	if not ugoku then
		return fushi.ato
	end
	local shuki = ugoki.KamaeShuki * fushi.shuki
	if shuki <= 0 then
		return fushi.naka
	end
	return fushi.naka + fushi.haba * ugoki.KamaeHaba * math.sin(2 * math.pi * t / shuki)
end

-- 飛ぶ物の bango 番目（1 から）が出る秒（一度きりの動きの始めから）と、着く秒
function OkimonoMitame.tobuByoOf(ugoki: Config.OkimonoMitameUgoki, bango: number): (number, number)
	local hajime = ugoki.TobuHajime + (bango - 1) * ugoki.TobuKankaku
	return hajime, hajime + ugoki.TobuByo
end

-- 一度きりの動きの全部の長さ（秒。節の動きと、最後の飛ぶ物が着くまでの長いほう）
function OkimonoMitame.ichidoByoOf(teigi: Teigi, ugoki: Config.OkimonoMitameUgoki): number
	local ichido = teigi.ichido
	local tobu = if ichido then ichido.tobu else nil
	if not tobu then
		return ugoki.IchidoByo
	end
	local _, tsuku = OkimonoMitame.tobuByoOf(ugoki, tobu.kazu)
	return math.max(ugoki.IchidoByo, tsuku)
end

-- 飛ぶ物の bango 番目の、出る所（模型の局所）と、狙う先からのずれ（水平。x, z）。出る所は左右に均等に並べ、ずれは
-- 決め打ちの乱数で chirashi の四角の中に散らす
function OkimonoMitame.tobuKaraOf(tobu: Tobu, bango: number): (number, number, number, number, number)
	local yoko = if tobu.kazu > 1 then ((bango - 1) / (tobu.kazu - 1) - 0.5) * tobu.karaHaba else 0
	local rand = ransu(bango * 7919)
	local zx, zz = (rand() - 0.5) * tobu.chirashi, (rand() - 0.5) * tobu.chirashi
	return tobu.kara[1] + yoko, tobu.kara[2], tobu.kara[3], zx, zz
end

-- 飛ぶ物の位置。p は飛んでいる割合（0〜1）、(kx, ky, kz) は出る所、(sx, sy, sz) は着く所、takasa は弧の高さ（2 点を結ぶ
-- 線から上へ。真ん中でいちばん高い）
function OkimonoMitame.tobuIchiOf(
	p: number,
	takasa: number,
	kx: number,
	ky: number,
	kz: number,
	sx: number,
	sy: number,
	sz: number
): (number, number, number)
	local q = math.clamp(p, 0, 1)
	return kx + (sx - kx) * q, ky + (sy - ky) * q + 4 * takasa * q * (1 - q), kz + (sz - kz) * q
end

-- 模型の正面（局所の −z）を、水平の向き (dx, dz) へ向ける yaw（度。CFrame.Angles(0, yaw, 0)）。向きが無ければ 0
function OkimonoMitame.mukiOf(dx: number, dz: number): number
	if dx == 0 and dz == 0 then
		return 0
	end
	return math.deg(math.atan2(-dx, -dz))
end

-- 働きの並び hataraki（兵器の表の欄。Heiki.Hataraki と同じ形のうち使う分）から、種類 shurui の狙う先（表の欄 nerai の働きの
-- 門・櫓の場所。monOf・yaguraOf は ID から場所を引く。置物と同じ座標系）を並べて返す。狙う先の無い種類・引けない ID は並べない
export type Hataraki = { shurui: string, mon: string?, yagura: { string }? }
export type Ten = { x: number, z: number }
function OkimonoMitame.neraiOf(
	shurui: unknown,
	hataraki: { Hataraki },
	monOf: (id: string) -> Ten?,
	yaguraOf: (id: string) -> Ten?
): { Ten }
	local teigi = OkimonoMitame.get(shurui)
	local result: { Ten } = {}
	if not teigi or not teigi.nerai then
		return result
	end
	for _, item in hataraki do
		if teigi.nerai == "Mon" and item.shurui == "MonAkeru" and item.mon then
			local ten = monOf(item.mon)
			if ten then
				table.insert(result, { x = ten.x, z = ten.z })
			end
		elseif teigi.nerai == "Yagura" and item.shurui == "YaguraKuzusu" then
			for _, id in item.yagura or {} do
				local ten = yaguraOf(id)
				if ten then
					table.insert(result, { x = ten.x, z = ten.z })
				end
			end
		end
	end
	return result
end

-- 置物の場所 (x, z) から、狙う先の並びの真ん中へ向く yaw（度）。狙う先が無ければ 0
function OkimonoMitame.neraiMukiOf(x: number, z: number, nerai: { Ten }): number
	if #nerai == 0 then
		return 0
	end
	local sx, sz = 0, 0
	for _, ten in nerai do
		sx += ten.x
		sz += ten.z
	end
	return OkimonoMitame.mukiOf(sx / #nerai - x, sz / #nerai - z)
end

return OkimonoMitame
