--!strict
-- 段で燃え広がる城の炎（#348。本人 2026-12-05「ライティングや表現とかも考えて」）。段階の目標（Dankai.luau）が進むほど、
-- 城のどこが燃えているか・どこから煙が上がるか・空を火矢が飛ぶかを、区画の名前ごとの表で持つ。Roblox の API は使わない。
--
-- - 描くのはクライアントの ShiroHonooController（作りは ShiroHonoo.luau。伊賀2 の天守の炎上と同じ炎・煙・照り返し・
--   炎の形の光る部品）。置いてある城の見た目（部品の表。プレースに置く）は変えない。全部が見た目だけで、当たりは無い
-- - 表は区画の名前で引く（景色の Keshiki.luau と同じ。クライアントは出撃した区画の名前しか知らない）。ステージ ID・段 ID で
--   分ける処理は書かない。段の並びは、行のステージ（stage）の段階の目標の表から読む
-- - 火と煙は、その段で操作キャラが戦う場所から北（城の奥）を見た通常のカメラの画に入る所へ置く（#348 の PM判断 2026-12-06。
--   3 段 = 門の前の兵器のそば、4 段 = 三の丸の曲輪、5 段 = 奥曲輪、7 段 = 二の丸。検査 Iga3Shiro.spec.luau が画の中の位置を計算する）
-- - 行は、その段の番が来たら出る（dan）。owari を書いた行は、その段の番が来たら消える（門が破れた時の土煙・燃え広がる前の
--   細い煙など）。段が全部済んだ後（勝った後）と決着の後は、最後の段のまま燃え続ける（bangoOf）
-- - 行の dan の代わりに hiTsuke（火をつける所の ID。HiTsuke.luau。#702）を書くと、段の番によらず、その所に火がついた時から出る。
--   dan とはどちらか 1 つを書く。ついた火は、その出撃の間ずっと消えない（owari は書かない）
-- - 場所は区画の中心からの位置（東が +x、南が +z）と、床の上の面からの高さ。行の tatemono は燃えている建物（城の部品の表の
--   まとまりの名前）で、検査（ShiroEnjo.spec.luau）が、場所がその建物の箱の中にあるかを城の部品の並びと照らす
--   （クライアントに城の部品の表を読ませない。城を動かしたら検査が落ちるので、行を直す）
-- - 炎と明かりの数は、置いてある城の篝火・石灯籠と合わせて、城の表の上限（炎 49・明かり AKARI_MAX）の内（検査）
-- - 炎の色と照り返しは、区画の景色の炎の基準（Config.luau の Keshiki 節の行の Honoo。#341）。無い区画は今までの炎の色
-- - 低い画質では炎の粒が間引かれるので、大きい炎には炎の形の光る部品（kata。Neon の舌 4 つ。#273）と照り返し（akari）を付ける

local Dankai = require("./Dankai")
local HiTsuke = require("./HiTsuke")
local ShiroHonoo = require("./ShiroHonoo")

-- 煙の種類ごとの作り（ShiroHonoo.kemuri に渡す。欄の意味は ShiroHonoo.Kemuri）。大きさは行の okisa を掛ける
export type KemuriTsukuri = {
	iro: { number }?,
	rate: number?,
	jumyo: { number }?,
	hayasa: { number }?,
	okisa: { number }?,
	toumei: number?,
	kaze: { number }?,
	hirogari: number?,
	tamotsu: number?,
}

-- 火（炎・煙）の行
export type Hi = {
	id: string,
	-- この段の番が来たら出る（段の ID）。hiTsuke とどちらか 1 つを書く
	dan: string?,
	-- この火をつける所（HiTsuke.luau の、表のステージの行の ID）に火がついたら出る（#702）
	hiTsuke: string?,
	-- この段の番が来たら消える（省くと最後まで）
	owari: string?,
	-- 燃えている建物（城の部品の表のまとまりの名前）
	tatemono: string,
	-- 区画の中心からの位置と、床の上の面からの高さ（炎・煙の根もと）
	x: number,
	y: number,
	z: number,
	-- 炎の大きさ（省くと炎なし。煙だけ）
	honoo: number?,
	-- 照り返しの明かり（PointLight）を付けるか（炎のある行だけ）
	akari: boolean?,
	-- 煙の種類（KEMURI の名前）と大きさ（省くと煙なし）
	kemuri: { shurui: string, okisa: number }?,
	-- 炎の形の光る部品（Neon の舌 4 つ）の高さと太さ（省くと無し）
	kata: { takasa: number, futosa: number }?,
	-- 床の上の面からのこの高さより上にある、建物 tatemono の部品（真ん中の高さで見る。光る窓は除く）を、火が出ている間、焦げた色に
	-- する（#695。燃える前の姿で置いた城に使う。省くと色を変えない）
	koge: number?,
}

-- 空を飛ぶ火矢の行（当たりなしの遠景）。(x, y, z) から、水平の向き muki（度。0 が北、90 が東）・仰角 gyokaku（度）へ撃つ
export type Ya = {
	id: string,
	dan: string,
	owari: string?,
	x: number,
	y: number,
	z: number,
	muki: number,
	gyokaku: number,
}

export type Teigi = {
	-- 段の並びを読むステージ（段階の目標の表の ID）
	stage: string,
	hi: { Hi },
	ya: { Ya },
	-- 火矢の作り（ShiroHonoo.ya に渡す）
	yaTsukuri: { rate: number, hayasa: { number }, ochiru: number, jumyo: { number }, okisa: number, hirogari: number },
}

local ShiroEnjo = {}

-- 置いてある城の炎と合わせた、炎の数の上限（#348 の本文「炎・煙の数は今の上限の中（炎 49）」）
ShiroEnjo.HONOO_MAX = 49
-- 炎の形の光る部品（舌 4 つ）を付ける炎の数の上限（クライアントが毎フレーム揺らす部品の数を抑える。伊賀2 は 3）
ShiroEnjo.KATA_MAX = 8

-- 煙の種類。Shiro は白い細い煙（#348 の PM判断 2026-12-05 12:09。昼の空では読めず、今は使う行が無い）、Kuro は燃える
-- 建物の黒い煙（伊賀2 と同じ作り）、Tsuchi は門が破れた時の土煙（低く広がってすぐ消える）、Hashira は壁と門の屋根の上へ
-- 抜ける太い黒い煙の柱（#348 の PM判断 2026-12-06。Kuro より速く上がり、南へ流れにくい。戦う場所から見上げた空に段の
-- 進みを出す）。Hashira は、Studio の画 2026-12-06 で 140〜200 先の柱が薄くて読めなかったので、色を濃く・粒を多く・
-- いちばん濃い時を長く（tamotsu）した。細い柱は行の okisa を小さくする
ShiroEnjo.KEMURI = {
	Shiro = {
		iro = { 236, 236, 230 },
		rate = 1.6,
		jumyo = { 10, 15 },
		hayasa = { 6, 9 },
		okisa = { 5, 24 },
		toumei = 0.5,
	},
	Kuro = {},
	Hashira = {
		iro = { 28, 26, 25 },
		rate = 5,
		jumyo = { 8, 10 },
		hayasa = { 12, 16 },
		okisa = { 14, 46 },
		toumei = 0.1,
		tamotsu = 0.45,
		kaze = { 0, 0.5, 1.4 },
		hirogari = 6,
	},
	Tsuchi = {
		iro = { 176, 150, 118 },
		rate = 3,
		jumyo = { 3, 5 },
		hayasa = { 2, 4 },
		okisa = { 7, 20 },
		toumei = 0.6,
		kaze = { 0, 0.3, 1.2 },
		hirogari = 40,
	},
} :: { [string]: KemuriTsukuri }

local hyo: { [string]: Teigi } = {
	-- 伊賀3「甲賀の城 総攻め」。攻め落とすほど城が燃える。城に家は無いので、燃えるのは門の櫓・隅櫓・城壁・郭の壁・天守
	-- （場所は docs/map/iga-3.md の「燃える城」）。煙は北（城の奥）から南（本陣の側）へ流れる
	Iga3 = {
		stage = "Iga3",
		hi = {
			-- 火と煙は、その段で操作キャラが戦う場所から北（城の奥）を見た通常のカメラの画に入る所へ置く（#348 の PM判断
			-- 2026-12-06。前は破った後ろの線に置いていて、北を向いた画に入らなかった）。攻めている先の線が先に燃える:
			-- 3 段は外の門の線（z 65）と城の中の煙、4・5 段は二の丸門の線（z -155）、7 段は本丸門の線（z -305）、8 段は本丸。6 段（門番）は 5 段のまま。
			-- 画に入るのは、手前の柵（19）・岩壁・壁（27）の上から、画の上の端（仰角 20〜22 度。真ん中と右は HUD の帯で 15 度）
			-- までの狭い帯なので、壁の上の火は 60〜170 先の壁に、煙は壁の屋根の上へ抜ける柱にする（検査が画の中の位置を計算する）。
			-- 煙は、本陣から天守の三重目から上への見通し（二の丸門の線の上で x 66〜92、本丸門の線の上で x 87〜114 のあたり）に
			-- かけない（8 段の天守炎上を本陣から見せる。だから、その下の壁の火 2 つ（x 70・80）には煙を付けない。検査）
			--
			-- 3 段（攻城）: 3 つの兵器のそばから北を見た画の左の空（HUD の無い側。北から左へ 20〜35 度）に、外の門の線の
			-- すぐ内側から細めの黒い煙の柱が 3 本（投石機からは三の丸の西の郭の壁、西の竹林の拠点からは搦手門の西の壁、衝車
			-- からは大手門の西の壁。4 段で消える。Studio の画 2026-12-06 で、約 300 先の白い細い煙は昼の空で読めなかった）。
			-- 火矢台（水門を破る）の火矢が着いた水門の櫓の南の面（床の上。軒の下の白い壁の前）に火と炎の形、西の袖の壁に
			-- 小さな火と黒い煙の柱
			{
				id = "KojoKemuriNishi",
				dan = "Kojo",
				owari = "Sannomaru",
				tatemono = "KabeKuruwaSannomaruNishi",
				x = -310,
				y = 26,
				z = 0,
				kemuri = { shurui = "Hashira", okisa = 0.8 },
			},
			{
				id = "KojoKemuriKaramete",
				dan = "Kojo",
				owari = "Sannomaru",
				tatemono = "KabeKarameteMon",
				x = -332,
				y = 26,
				z = 59,
				kemuri = { shurui = "Hashira", okisa = 0.8 },
			},
			{
				id = "KojoKemuriOte",
				dan = "Kojo",
				owari = "Sannomaru",
				tatemono = "KabeOteMon",
				x = -56,
				y = 26,
				z = 59,
				kemuri = { shurui = "Hashira", okisa = 0.7 },
			},
			{
				id = "KojoSuiMonYagura",
				dan = "Kojo",
				tatemono = "YaguramonSuiMon",
				x = 236,
				y = 28,
				z = 72,
				honoo = 2,
				akari = true,
				kata = { takasa = 7, futosa = 1.4 },
			},
			{
				id = "KojoSuiMonKabe",
				dan = "Kojo",
				tatemono = "KabeSuiMon",
				x = 210,
				y = 27,
				z = 64,
				honoo = 1.6,
				kemuri = { shurui = "Hashira", okisa = 0.8 },
			},
			-- 4 段（三の丸。外の門が破れた）: 3 つの門の脇に土煙（次の段で消える）。搦手門と大手門の櫓の北の端に火（曲輪から
			-- 振り返ると見える。大手門の火は櫓の西寄りで、本陣から天守への見通しは櫓の東を抜けるので、煙で塞がない）。
			-- 曲輪から北を見た先の、二の丸門の線の壁の 3 か所に火が付き、黒い煙の柱が壁の屋根の上へ抜ける
			{
				id = "MonTsuchiKaramete",
				dan = "Sannomaru",
				owari = "Okukuruwa",
				tatemono = "YaguramonKarameteMon",
				x = -212,
				y = 3,
				z = 64,
				kemuri = { shurui = "Tsuchi", okisa = 1 },
			},
			{
				id = "MonTsuchiOte",
				dan = "Sannomaru",
				owari = "Okukuruwa",
				tatemono = "YaguramonOteMon",
				x = -28,
				y = 3,
				z = 64,
				kemuri = { shurui = "Tsuchi", okisa = 1 },
			},
			{
				id = "MonTsuchiSui",
				dan = "Sannomaru",
				owari = "Okukuruwa",
				tatemono = "YaguramonSuiMon",
				x = 288,
				y = 3,
				z = 64,
				kemuri = { shurui = "Tsuchi", okisa = 1 },
			},
			{
				id = "SannomaruKarameteYagura",
				dan = "Sannomaru",
				tatemono = "YaguramonKarameteMon",
				x = -252,
				y = 45,
				z = 57,
				honoo = 1.8,
			},
			{
				id = "SannomaruOteYagura",
				dan = "Sannomaru",
				tatemono = "YaguramonOteMon",
				x = -24,
				y = 45,
				z = 57,
				honoo = 1.8,
			},
			{
				id = "SannomaruNinoKabeNishi",
				dan = "Sannomaru",
				tatemono = "KabeNinomaruMon",
				x = -210,
				y = 27,
				z = -156,
				honoo = 2,
				kemuri = { shurui = "Hashira", okisa = 0.9 },
			},
			{
				id = "SannomaruNinoKabeNaka",
				dan = "Sannomaru",
				tatemono = "KabeNinomaruMon",
				x = -105,
				y = 27,
				z = -156,
				honoo = 2,
				akari = true,
				kemuri = { shurui = "Hashira", okisa = 1.2 },
			},
			{
				id = "SannomaruNinoKabeHigashi",
				dan = "Sannomaru",
				tatemono = "KabeNinomaruMon",
				x = 130,
				y = 27,
				z = -156,
				honoo = 2,
				kemuri = { shurui = "Hashira", okisa = 1 },
			},
			-- 5 段（奥曲輪。二の丸門の線が燃える）: 奥曲輪の 3 拠点のすぐ北の壁に大きな火 3 つ（西と東は照り返しつき、西は
			-- 炎の形の光る部品つき、真ん中は黒い煙の柱）と、二の丸門の櫓。天守の三重目の足もとから太い黒い煙の柱（8 段の天守炎上で炎に替わる）
			{
				id = "OkuNinoKabeNishi",
				dan = "Okukuruwa",
				tatemono = "KabeNinomaruMon",
				x = -150,
				y = 27,
				z = -156,
				honoo = 3,
				akari = true,
				kata = { takasa = 12, futosa = 2.2 },
			},
			{
				id = "OkuNinoKabeNaka",
				dan = "Okukuruwa",
				tatemono = "KabeNinomaruMon",
				x = -50,
				y = 27,
				z = -156,
				honoo = 2.6,
				kemuri = { shurui = "Hashira", okisa = 1 },
			},
			{
				id = "OkuNinoKabeHigashi",
				dan = "Okukuruwa",
				tatemono = "KabeNinomaruMon",
				x = 70,
				y = 27,
				z = -156,
				honoo = 3,
				akari = true,
			},
			{
				id = "OkuNinoMonYagura",
				dan = "Okukuruwa",
				tatemono = "YaguramonNinomaruMon",
				x = -24,
				y = 45,
				z = -150,
				honoo = 2.6,
			},
			{
				id = "TenshuKemuri",
				dan = "Okukuruwa",
				owari = "Honmaru",
				tatemono = "Tenshu",
				x = 114,
				y = 69,
				z = -392,
				kemuri = { shurui = "Hashira", okisa = 2 },
			},
			-- 7 段（二の丸。本丸門の線が燃える）: 二の丸の 3 拠点のすぐ北の壁に大きな火 3 つ（西と真ん中は黒い煙の柱、真ん中は
			-- 炎の形の光る部品と照り返しつき）と、天守へ続く本丸の東の郭の壁。天守の台の上（一重目の足もと）に小さな火（8 段の天守炎上で消える）
			{
				id = "NinoHonKabeNishi",
				dan = "Ninomaru",
				tatemono = "KabeHonmaruMon",
				x = -180,
				y = 27,
				z = -306,
				honoo = 3,
				kemuri = { shurui = "Hashira", okisa = 1 },
			},
			{
				id = "NinoHonKabeNaka",
				dan = "Ninomaru",
				tatemono = "KabeHonmaruMon",
				x = -50,
				y = 27,
				z = -306,
				honoo = 3,
				akari = true,
				kemuri = { shurui = "Hashira", okisa = 1 },
				kata = { takasa = 12, futosa = 2.2 },
			},
			{
				id = "NinoHonKabeHigashi",
				dan = "Ninomaru",
				tatemono = "KabeHonmaruMon",
				x = 80,
				y = 27,
				z = -306,
				honoo = 3,
			},
			{
				id = "NinoHonKuruwaHigashi",
				dan = "Ninomaru",
				tatemono = "KabeKuruwaHonmaruHigashi",
				x = 90,
				y = 27,
				z = -340,
				honoo = 2.4,
			},
			{
				id = "TenshuKobi",
				dan = "Ninomaru",
				owari = "Honmaru",
				tatemono = "Tenshu",
				x = 100,
				y = 41,
				z = -385,
				honoo = 2.6,
				akari = true,
				kata = { takasa = 9, futosa = 1.8 },
			},
			-- 8 段（本丸）: 天守炎上。本陣から見える三重目から上（高さ 68 から）の、南（本陣の側）の面と棟に大きな炎 3 つ
			-- （炎の形の光る部品と照り返しつき。低い画質でも炎に見える）、二重目の西の軒、本丸門の櫓、本丸の郭の壁。
			-- 本陣からは約 860 スタッド先なので、伊賀2 の天守の炎（大きさ 7・舌の高さ 11〜14・太さ 2〜2.4）より大きくする
			-- （棟の舌 4 つの広がりは東西 20 ほどで、一番上の屋根の幅 25 に収まる。遠くからの見え方は画面で合わせる前）
			{
				id = "TenshuMune",
				dan = "Honmaru",
				tatemono = "Tenshu",
				x = 114,
				y = 103,
				z = -408,
				honoo = 9,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 2 },
				kata = { takasa = 28, futosa = 5 },
			},
			{
				id = "TenshuYonju",
				dan = "Honmaru",
				tatemono = "Tenshu",
				x = 103,
				y = 81,
				z = -395,
				honoo = 6,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1.5 },
				kata = { takasa = 22, futosa = 4 },
			},
			{
				id = "TenshuSanju",
				dan = "Honmaru",
				tatemono = "Tenshu",
				x = 128,
				y = 68,
				z = -391,
				honoo = 5,
				akari = true,
				kata = { takasa = 18, futosa = 3.6 },
			},
			{
				id = "TenshuNiju",
				dan = "Honmaru",
				tatemono = "Tenshu",
				x = 97,
				y = 55,
				z = -388,
				honoo = 3.8,
			},
			{
				id = "HonmaruMonYagura",
				dan = "Honmaru",
				tatemono = "YaguramonHonmaruMon",
				x = -24,
				y = 45,
				z = -305,
				honoo = 3,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1 },
				kata = { takasa = 12, futosa = 2.2 },
			},
			{
				id = "HonmaruKuruwaNishi",
				dan = "Honmaru",
				tatemono = "KabeKuruwaHonmaruNishi",
				x = -90,
				y = 27,
				z = -360,
				honoo = 2.4,
				kemuri = { shurui = "Kuro", okisa = 0.8 },
			},
		},
		-- 空の矢の行き交いは無し。前は 3 段から外の門の線の南の東西の端から 2 行撃っていたが、戦う場所から見た 3 段の画で
		-- 読めなかったので消した（#348 の PM判断 2026-12-06 03:20「3 段の画に入らなければ行を消してよい」）。
		-- 作り（yaTsukuri）と描き手は残すので、行を足せばまた飛ぶ
		ya = {},
		yaTsukuri = {
			rate = 0.7,
			hayasa = { 104, 114 },
			ochiru = 45,
			jumyo = { 2.3, 2.5 },
			okisa = 1.6,
			hirogari = 7,
		},
	},
	-- 甲賀3「望まぬ進軍」（#695）。伊賀2 と同じ城で、火計が済むまでは 1 つも燃えていない。4 段（火計）は、篝火を倒した所の建物から
	-- 燃え（hiTsuke）、済むと城じゅうに回って、伊賀2 の夜に燃えていた所（部品の表 Iga2ShinShiro の yakeru・天守・門）と同じ所が
	-- 燃える。場所の高さは、地面（Koga3Chikei の平野 4）の上に立つ建物の高さ。炎の形の光る部品は、低い画質でも火計の火と天守が
	-- 読めるように、その 2 つに付ける。koge は、石の台より上（天守は、伊賀2 で焼けている上の二重）から焦がす高さ
	Koga3 = {
		stage = "Koga3",
		hi = {
			{
				id = "HiNishiMonomi",
				hiTsuke = "HiNishi",
				tatemono = "Monomi2",
				x = -167.5,
				y = 33.6,
				z = 65.3,
				honoo = 2.6,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1 },
				kata = { takasa = 9, futosa = 1.8 },
				koge = 5,
			},
			{
				id = "HiNakaYagura",
				hiTsuke = "HiNaka",
				tatemono = "Nijuyagura1",
				x = 37.5,
				y = 38.5,
				z = 167.5,
				honoo = 3.4,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1.2 },
				kata = { takasa = 11, futosa = 2 },
				koge = 18,
			},
			-- 二重櫓の隣の屋敷 2 つには、二重櫓の火が燃え移る（#690）
			{
				id = "YashikiNaka",
				hiTsuke = "HiNaka",
				tatemono = "Yashiki2",
				x = 66.7,
				y = 26.1,
				z = 198.7,
				honoo = 3.8,
				kemuri = { shurui = "Kuro", okisa = 1 },
				koge = 5,
			},
			{
				id = "YashikiHigashi",
				hiTsuke = "HiNaka",
				tatemono = "Yashiki4",
				x = 101.1,
				y = 26.1,
				z = 139.7,
				honoo = 3.8,
				kemuri = { shurui = "Kuro", okisa = 1 },
				koge = 5,
			},
			{
				id = "HiHigashiNagaya",
				hiTsuke = "HiHigashi",
				tatemono = "Nagaya2",
				x = 290.1,
				y = 25.2,
				z = 68.7,
				honoo = 3.8,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1.2 },
				kata = { takasa = 11, futosa = 2.2 },
				koge = 5,
			},
			-- 火が城じゅうに回る（4 段が済んだ時）
			{
				id = "MonomiMinami",
				dan = "Ninomaru",
				tatemono = "Monomi1",
				x = 34.6,
				y = 33.6,
				z = 414.6,
				honoo = 2.6,
				kemuri = { shurui = "Kuro", okisa = 0.8 },
				koge = 5,
			},
			{
				id = "IchiMonYagura",
				dan = "Ninomaru",
				tatemono = "YaguramonIchiMon",
				x = 26,
				y = 49,
				z = 440,
				honoo = 6,
				akari = true,
			},
			{
				id = "NagayaNaka",
				dan = "Ninomaru",
				tatemono = "Nagaya1",
				x = -34.7,
				y = 25.2,
				z = 34.9,
				honoo = 3.8,
				koge = 5,
			},
			{
				id = "NagayaNino",
				dan = "Ninomaru",
				tatemono = "Nagaya3",
				x = -68.7,
				y = 25.2,
				z = -39.9,
				honoo = 3.8,
				koge = 5,
			},
			{
				id = "YaguraNino",
				dan = "Ninomaru",
				tatemono = "Nijuyagura3",
				x = -13.7,
				y = 38.5,
				z = -137.5,
				honoo = 3.4,
				kemuri = { shurui = "Kuro", okisa = 1 },
				koge = 18,
			},
			{
				id = "MonomiHigashi",
				dan = "Ninomaru",
				tatemono = "Monomi4",
				x = 264.6,
				y = 33.6,
				z = -167.1,
				honoo = 2.6,
				kemuri = { shurui = "Kuro", okisa = 0.8 },
				koge = 5,
			},
			{
				id = "SanMonYagura",
				dan = "Ninomaru",
				tatemono = "YaguramonSanMon",
				x = 100,
				y = 50,
				z = -200,
				honoo = 8,
				akari = true,
			},
			{
				id = "YashikiHonmaru",
				dan = "Ninomaru",
				tatemono = "Yashiki3",
				x = 166.7,
				y = 26.1,
				z = -321.3,
				honoo = 3.8,
				kemuri = { shurui = "Kuro", okisa = 1 },
				koge = 5,
			},
			{
				id = "TenshuMinami",
				dan = "Ninomaru",
				tatemono = "Tenshu",
				x = -214,
				y = 47,
				z = -347,
				honoo = 9,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 1.5 },
				kata = { takasa = 14, futosa = 2.4 },
			},
			{
				id = "TenshuKita",
				dan = "Ninomaru",
				tatemono = "Tenshu",
				x = -199,
				y = 52,
				z = -391,
				honoo = 9,
				akari = true,
				kata = { takasa = 12, futosa = 2.2 },
			},
			{
				id = "TenshuUe",
				dan = "Ninomaru",
				tatemono = "Tenshu",
				x = -223,
				y = 75.5,
				z = -370,
				honoo = 7,
				akari = true,
				kemuri = { shurui = "Kuro", okisa = 2 },
				kata = { takasa = 11, futosa = 2 },
				koge = 54,
			},
		},
		ya = {},
		yaTsukuri = {
			rate = 0.7,
			hayasa = { 104, 114 },
			ochiru = 45,
			jumyo = { 2.3, 2.5 },
			okisa = 1.6,
			hirogari = 7,
		},
	},
}

-- 区画 kukaku の表。無い区画（城の燃えないステージ）と名前でない値は nil
function ShiroEnjo.of(kukaku: unknown): Teigi?
	if type(kukaku) ~= "string" then
		return nil
	end
	return hyo[kukaku]
end

-- 表のある区画の名前（名前の順）
function ShiroEnjo.kukakuList(): { string }
	local result = {}
	for name in hyo do
		table.insert(result, name)
	end
	table.sort(result)
	return result
end

-- 段 danId が、表 teigi のステージの段の並びの何番目か（1 から）。並びに無ければ nil
function ShiroEnjo.danBangoOf(teigi: Teigi, danId: string): number?
	local dankai = Dankai.get(teigi.stage)
	for index, dan in if dankai then dankai.dan else {} do
		if dan.id == danId then
			return index
		end
	end
	return nil
end

-- 今の段（workspace の Attribute の今の段の ID）の番号。読めない値（全部の段が済んだ後・決着の後の空の文字列、並びに無い
-- ID、文字列でない値）は、前の番号 mae のまま（勝った後も最後の段のまま燃え続ける）。新しい戦闘で最初の段が届けば 1 に戻る
function ShiroEnjo.bangoOf(teigi: Teigi, danId: unknown, mae: number): number
	if type(danId) ~= "string" then
		return mae
	end
	return ShiroEnjo.danBangoOf(teigi, danId) or mae
end

-- 行（dan と owari）が、段の番号 bango のときに出ているか。dan の代わりに火をつける所 hiTsuke を書いた行（#702）は、その所に
-- 火がついているか（tsuita。火がついた所の ID の集まり。省くと 1 つもついていない）で見る
function ShiroEnjo.deteiruKa(
	teigi: Teigi,
	dan: string?,
	owari: string?,
	bango: number,
	hiTsuke: string?,
	tsuita: { [string]: boolean }?
): boolean
	if hiTsuke then
		if not tsuita or not tsuita[hiTsuke] then
			return false
		end
	else
		local hajime = if dan then ShiroEnjo.danBangoOf(teigi, dan) else nil
		if not hajime or bango < hajime then
			return false
		end
	end
	local owariBango = if owari then ShiroEnjo.danBangoOf(teigi, owari) else nil
	return not owariBango or bango < owariBango
end

-- 段の番号 bango のときに出ている火（炎・煙）の行。表の順。tsuita は火がついた所（deteiruKa）
function ShiroEnjo.hiOf(teigi: Teigi, bango: number, tsuita: { [string]: boolean }?): { Hi }
	local result: { Hi } = {}
	for _, row in teigi.hi do
		if ShiroEnjo.deteiruKa(teigi, row.dan, row.owari, bango, row.hiTsuke, tsuita) then
			table.insert(result, row)
		end
	end
	return result
end

-- 段の番号 bango のときに飛んでいる火矢の行。表の順
function ShiroEnjo.yaOf(teigi: Teigi, bango: number): { Ya }
	local result: { Ya } = {}
	for _, row in teigi.ya do
		if ShiroEnjo.deteiruKa(teigi, row.dan, row.owari, bango) then
			table.insert(result, row)
		end
	end
	return result
end

export type Kazu = { hi: number, honoo: number, akari: number, kemuri: number, kata: number, ya: number }

-- 段の番号 bango のときの数。hi は火の行、honoo は炎、akari は照り返しの明かり、kemuri は煙、kata は炎の形の光る部品を
-- 付けた炎（舌はその 4 倍）、ya は火矢の出る所。tsuita は火がついた所（deteiruKa）
function ShiroEnjo.kazuOf(teigi: Teigi, bango: number, tsuita: { [string]: boolean }?): Kazu
	local result: Kazu = { hi = 0, honoo = 0, akari = 0, kemuri = 0, kata = 0, ya = #ShiroEnjo.yaOf(teigi, bango) }
	for _, row in ShiroEnjo.hiOf(teigi, bango, tsuita) do
		result.hi += 1
		if row.honoo then
			result.honoo += 1
			if row.akari then
				result.akari += 1
			end
		end
		if row.kemuri then
			result.kemuri += 1
		end
		if row.kata then
			result.kata += 1
		end
	end
	return result
end

-- 煙の粒が見える時間の見積もり（寿命の下限と上限の真ん中の、この割合まで。その先は薄れて空に溶ける）
ShiroEnjo.KEMURI_MIERU = 0.65

-- 行の煙の粒が見える秒数の見積もり。煙の無い行は nil
function ShiroEnjo.kemuriByoOf(row: Hi): number?
	local kemuri = row.kemuri
	local tsukuri = if kemuri then ShiroEnjo.KEMURI[kemuri.shurui] else nil
	if not tsukuri then
		return nil
	end
	local jumyo = tsukuri.jumyo or ShiroHonoo.KEMURI_KITEI.jumyo
	return (jumyo[1] + jumyo[2]) / 2 * ShiroEnjo.KEMURI_MIERU
end

-- 行の煙の粒の、出てから t 秒後の場所（根もとからのずれ。東・上・南）と太さ（粒の大きさ）の見積もり。速さと寿命は下限と
-- 上限の真ん中で、真上へ出た粒（ShiroHonoo.kemuri と同じ式: 速さ × 大きさ、加速は kaze）。煙の無い行は nil
function ShiroEnjo.kemuriIchiOf(row: Hi, t: number): (number?, number, number, number)
	local kemuri = row.kemuri
	local tsukuri = if kemuri then ShiroEnjo.KEMURI[kemuri.shurui] else nil
	if not kemuri or not tsukuri then
		return nil, 0, 0, 0
	end
	local kitei = ShiroHonoo.KEMURI_KITEI
	local jumyo = tsukuri.jumyo or kitei.jumyo
	local hayasa = tsukuri.hayasa or kitei.hayasa
	local okisa = tsukuri.okisa or kitei.okisa
	local kaze = tsukuri.kaze or kitei.kaze
	local v = (hayasa[1] + hayasa[2]) / 2 * kemuri.okisa
	local wari = math.clamp(t / ((jumyo[1] + jumyo[2]) / 2), 0, 1)
	local futosa = (okisa[1] + (okisa[2] - okisa[1]) * wari) * kemuri.okisa
	return kaze[1] * t * t / 2, v * t + kaze[2] * t * t / 2, kaze[3] * t * t / 2, futosa
end

-- 行の煙の頂（見える見積もりの終わり）の高さ（床の上の面から）と、そこまでに南へ流れる距離。煙の無い行は nil
function ShiroEnjo.kemuriItadakiOf(row: Hi): (number?, number)
	local byo = ShiroEnjo.kemuriByoOf(row)
	if not byo then
		return nil, 0
	end
	local _, dy, dz = ShiroEnjo.kemuriIchiOf(row, byo)
	return row.y + dy, dz
end

-- 火矢の行の撃つ向き（単位ベクトルの x・y・z。x は東、y は上、z は南）
function ShiroEnjo.yaMukiOf(row: Ya): (number, number, number)
	local muki, gyokaku = math.rad(row.muki), math.rad(row.gyokaku)
	return math.sin(muki) * math.cos(gyokaku), math.sin(gyokaku), -math.cos(muki) * math.cos(gyokaku)
end

-- 区画 kukaku の、段 danId のときに出ている行の ID と数（窓口の DumpDankai。表の無い区画・並びに無い段は nil）。
-- basho は行ごとの場所（表の順。Studio でカメラを向ける先に使う）: x・y・z は区画の中心からの位置と床の上の面からの高さ
-- （表の値）、dan はその行が出た段の番号（火をつける所で出た行は hiTsuke がその ID。#702）、honoo は炎の大きさ、kemuriUe は煙の頂の高さ・kemuriMinami はそこまでに南へ
-- 流れる距離（見積もり。kemuriItadakiOf）。genten（区画の床の真ん中の上の面のワールド座標）を渡すと、ワールド座標の
-- wx・wy・wz も付ける。tsuita は火がついた所（deteiruKa）
function ShiroEnjo.dumpOf(
	kukaku: unknown,
	danId: unknown,
	genten: { x: number, y: number, z: number }?,
	tsuita: { [string]: boolean }?
): { [string]: any }?
	local teigi = ShiroEnjo.of(kukaku)
	local bango = if teigi then ShiroEnjo.bangoOf(teigi, danId, 0) else 0
	if not teigi or bango == 0 then
		return nil
	end
	local hi, ya, basho = {}, {}, {}
	for _, row in ShiroEnjo.hiOf(teigi, bango, tsuita) do
		table.insert(hi, row.id)
		local itadaki, minami = ShiroEnjo.kemuriItadakiOf(row)
		table.insert(basho, {
			id = row.id,
			dan = if row.dan then ShiroEnjo.danBangoOf(teigi, row.dan) else nil,
			hiTsuke = row.hiTsuke,
			x = row.x,
			y = row.y,
			z = row.z,
			wx = if genten then genten.x + row.x else nil,
			wy = if genten then genten.y + row.y else nil,
			wz = if genten then genten.z + row.z else nil,
			honoo = row.honoo,
			kemuriUe = if itadaki then math.round(itadaki) else nil,
			kemuriMinami = if itadaki then math.round(minami) else nil,
		})
	end
	for _, row in ShiroEnjo.yaOf(teigi, bango) do
		table.insert(ya, row.id)
	end
	local kazu = ShiroEnjo.kazuOf(teigi, bango, tsuita)
	return {
		bango = bango,
		hi = hi,
		ya = ya,
		honoo = kazu.honoo,
		akari = kazu.akari,
		kemuri = kazu.kemuri,
		kata = kazu.kata,
		basho = basho,
	}
end

-- 火の行の出る時の欄の誤り（無ければ nil。#702）。dan と hiTsuke はどちらか 1 つを書き、hiTsuke はステージ stageId の火をつける所
-- の表にある ID。ついた火は消えないので、hiTsuke の行に消える段 owari は書かない
function ShiroEnjo.deruProblem(stageId: string, dan: string?, hiTsuke: string?, owari: string?): string?
	if (dan == nil) == (hiTsuke == nil) then
		return "は dan か hiTsuke のどちらか 1 つを書く"
	end
	if hiTsuke and not HiTsuke.get(stageId, hiTsuke) then
		return `の火をつける所 {hiTsuke} が、{stageId} の表に無い`
	end
	if hiTsuke and owari then
		return "は火をつける所で出るので、消える段 owari を書かない"
	end
	return nil
end

-- 表の誤りを、日本語の文で返す（無ければ空）。段の ID が段の並びにあるか、owari が dan より後か、ID が重ならないか、
-- 煙の種類があるか、炎の無い行に照り返し・炎の形を付けていないか、炎の形を付けた炎の数が上限の内か（火をつける所の行は、全部に
-- 火がついた時で数える）
function ShiroEnjo.check(): { string }
	local problems: { string } = {}
	for _, kukaku in ShiroEnjo.kukakuList() do
		local teigi = hyo[kukaku]
		local dankai = Dankai.get(teigi.stage)
		if not dankai then
			table.insert(
				problems,
				`{kukaku} の燃える城の表のステージ {teigi.stage} に、段階の目標の表が無い`
			)
			continue
		end
		local ids: { [string]: boolean } = {}
		local function danWoMiru(id: string, dan: string?, owari: string?)
			if ids[id] then
				table.insert(problems, `{kukaku} の燃える城の表の ID {id} が重なっている`)
			end
			ids[id] = true
			local hajime = if dan then ShiroEnjo.danBangoOf(teigi, dan) else nil
			if dan and not hajime then
				table.insert(problems, `{kukaku} の {id} の段 {dan} が、{teigi.stage} の段の並びに無い`)
			end
			if owari then
				local owariBango = ShiroEnjo.danBangoOf(teigi, owari)
				if not owariBango then
					table.insert(
						problems,
						`{kukaku} の {id} の消える段 {owari} が、{teigi.stage} の段の並びに無い`
					)
				elseif hajime and owariBango <= hajime then
					table.insert(
						problems,
						`{kukaku} の {id} は、出る段 {tostring(dan)} より後の段で消す（{owari}）`
					)
				end
			end
		end
		for _, row in teigi.hi do
			danWoMiru(row.id, row.dan, row.owari)
			local deruProblem = ShiroEnjo.deruProblem(teigi.stage, row.dan, row.hiTsuke, row.owari)
			if deruProblem then
				table.insert(problems, `{kukaku} の {row.id} {deruProblem}`)
			end
			if not row.honoo and not row.kemuri then
				table.insert(problems, `{kukaku} の {row.id} に炎も煙も無い`)
			end
			if not row.honoo and (row.akari or row.kata) then
				table.insert(
					problems,
					`{kukaku} の {row.id} は炎が無いのに、照り返しか炎の形を付けている`
				)
			end
			if row.kemuri and not ShiroEnjo.KEMURI[row.kemuri.shurui] then
				table.insert(problems, `{kukaku} の {row.id} の煙の種類 {row.kemuri.shurui} が無い`)
			end
		end
		for _, row in teigi.ya do
			danWoMiru(row.id, row.dan, row.owari)
		end
		local zenbu: { [string]: boolean } = {}
		for _, hiTsuke in HiTsuke.listOf(teigi.stage) do
			zenbu[hiTsuke.id] = true
		end
		for bango = 1, #dankai.dan do
			local kazu = ShiroEnjo.kazuOf(teigi, bango, zenbu)
			if kazu.kata > ShiroEnjo.KATA_MAX then
				table.insert(
					problems,
					`{kukaku} の {bango} 段で、炎の形を付けた炎が {kazu.kata}（上限 {ShiroEnjo.KATA_MAX}）`
				)
			end
		end
	end
	return problems
end

return ShiroEnjo
