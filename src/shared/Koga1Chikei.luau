--!strict
-- 甲賀1「消えた咲耶」（Koga1）の地形と林の形（#592）。Roblox に依存しない。高さの図の計算は伊賀4 と共通の器 YamaChikei.luau で、
-- ここはステージの違い（範囲・拠点の台・門・道・沢・山の形・材質・木の種類）だけを持つ。プレースへ描くのは道具
-- tools/place/koga1_keshiki.luau。決まりと高さの表は docs/map/koga-1.md の「地形」。
--
-- 甲賀の山あいの砦。南の谷の入口（高さ 4）から登り、谷口の陣（28）で道が東西に分かれ、東の陣（52）と西の陣（70）が北の
-- 奥の砦（84）を挟む。朝霧の杉山で、田畑は無い
-- - 東の沢の筋: 見通しのよい緩い登り。源の湧き水から沢が谷の入口へ流れ、道は沢を平らな土の橋で越える
-- - 西の林の筋: 杉の林を抜けて登り、高台の西の陣から砦前の陣を見下ろす（間に山と木を置かない。NAGAME）
-- - 東西の陣の手前（z -50 のあたり）: 道の途中の平らな草の道。大火計地域（#653。HIRABA と KUSA）
-- - 真ん中: 低い尾根 2 つ。間の鞍（谷口の陣から見て北）には木を置かず、出撃の向きから砦の門が見える

local Hayashi = require("./Hayashi")
local YamaChikei = require("./YamaChikei")

local Koga1Chikei = {}

Koga1Chikei.VERSION = "2026-12-26.2"
Koga1Chikei.STAGE = "Koga1"
-- Terrain の Attribute（塗った印。範囲は印 + Chikei.HANI）
Koga1Chikei.MARK = "Koga1KeshikiChikei"
-- 区画の中心（ワールド）と大きさ（配置の構成 Haichi.luau の Koga1 と同じ。道具の check が照らす）
Koga1Chikei.CENTER = { x = 0, z = -14500 }
Koga1Chikei.KUKAKU = { sizeX = 1000, sizeZ = 1200 }
-- 描く範囲（ローカル。Chikei.CHUNK の倍数。1020 塊。伊賀4 は 1088）。南の端（ワールド z -13668）は、伊賀4 の地形の北の端
-- （z -12588）から 1080 離れる（区画どうしの下限は 1024）ので、南は 832 で止める
Koga1Chikei.HANI = { minX = -1088, maxX = 1088, minZ = -1088, maxZ = 832, soko = -12 }
-- いちばん低い歩く面の高さ（谷の入口。床の上の面から）
Koga1Chikei.HEIYA = 4
-- 歩く面の段の高さへ掛ける倍率（1 で段、0 で歩く面は全部 HEIYA の高さ）
Koga1Chikei.DAN_BAIRITSU = 1
-- 拠点の台を範囲の外へ延ばす幅、道の半分の幅（軍団がぶつかる道なので、平らな幅は 40）、門の線の帯の半分の奥行き、道の傾きの
-- 上限（高さ / 水平）
Koga1Chikei.DAI_YOYU = 8
Koga1Chikei.MICHI_HABA = 20
Koga1Chikei.MON_OKU = 8
Koga1Chikei.KATAMUKI_MAX = 0.3
-- 道の幅が広いので、坂は道の幅ぜんぶが台を出た所から始める（台を斜めに出る道で、台の縁に段ができない）
Koga1Chikei.MICHI_ZENHABA = true
-- 描いた面が、この図の高さにちょうど来るように引く値（YamaChikei.Settei の MEN_ZURE。建物が沈まない）
Koga1Chikei.MEN_ZURE = 2
-- 歩く面の高さをならす重みの届く距離（区画の角から、いちばん近い歩く面まで 450 前後。届かない所は HEIYA へ落ちて段になる）
Koga1Chikei.NARASU = 560
-- 山肌が立ち上がり始める・立ち上がり切る、歩く面からの距離と、山肌の傾き。道のすぐ脇が山だと、描いた地形の面が体を埋めて
-- 見え、カメラも山に入る（伊賀4 の #494・#496）ので、どこも 20 離して寝かせる
Koga1Chikei.YAMA_KARA = 20
Koga1Chikei.YAMA_MADE = 72
Koga1Chikei.YAMA_KATAMUKI = 1
Koga1Chikei.YAMA_HANARE = {}
-- 見えない壁の下と上の端（y）。地形のいちばん高い歩ける所（区画の縁）より上まで
Koga1Chikei.MIENAI_KABE = { shita = -10, ue = 460 }
-- 門の壁の厚み・高さ・沈み（Config.Mon と同じ）
Koga1Chikei.KABE = { atsusa = 4, takasa = 24, shizumi = 3 }

-- 拠点の台（位置と範囲は配置の構成の写し）。takasa は台の高さ
Koga1Chikei.KYOTEN = {
	{ id = "TaniIriguchi", x = 0, z = 480, sizeX = 110, sizeZ = 110, takasa = 4 },
	{ id = "TaniguchiJin", x = 0, z = 220, sizeX = 90, sizeZ = 90, takasa = 28 },
	-- 東の筋（緩い登り）。沢と陣の間に平らな草の道（46）を挟むので、沢を 5 高く、陣を 3 低くしてある（#653。西も同じ）
	{ id = "HigashiSawa", x = 260, z = 60, sizeX = 80, sizeZ = 80, takasa = 41 },
	{ id = "HigashiJin", x = 300, z = -160, sizeX = 90, sizeZ = 90, takasa = 52 },
	-- 西の筋（登りきった先が高台）
	{ id = "NishiHayashi", x = -260, z = 60, sizeX = 80, sizeZ = 80, takasa = 59 },
	{ id = "NishiJin", x = -300, z = -160, sizeX = 90, sizeZ = 90, takasa = 70 },
	-- 東西の陣と砦前の陣の間の柵（#652。前の経由点の高さのまま）
	{ id = "HigashiSaku", x = 150, z = -220, sizeX = 80, sizeZ = 80, takasa = 58 },
	{ id = "NishiSaku", x = -150, z = -220, sizeX = 80, sizeZ = 80, takasa = 66 },
	-- 砦
	{ id = "ToridMae", x = 0, z = -220, sizeX = 100, sizeZ = 100, takasa = 60 },
	{ id = "OkuToride", x = 0, z = -450, sizeX = 120, sizeZ = 120, takasa = 84 },
} :: { YamaChikei.Dai }

-- 門（位置と幅は配置の構成の写し）。takasa は口の地面の高さ。obi は歩く帯の東西の範囲で、その外は砦の両の肩の山が門の壁を
-- 埋める
Koga1Chikei.MON = {
	{ id = "ToridMon", x = 0, z = -335, haba = 40, takasa = 73, obi = { -120, 120 } },
} :: { YamaChikei.MonDan }
Koga1Chikei.OBI_NOBASU = 8
Koga1Chikei.OBI_HANASU = 24
Koga1Chikei.OBI_HASHI = 40

-- つながり（拠点の並びと経由点は配置の構成の写し）。keiyu の takasa は経由点の高さ、tochu は道の途中の高さ（s は a の中心
-- からの道のり）
Koga1Chikei.TSUNAGARI = {
	-- 出撃地点（z 400）は谷の入口の高さのまま。坂は z 385 から
	{ a = "TaniIriguchi", b = "TaniguchiJin", tochu = { { s = 95, takasa = 4 } } },
	-- 経由点は沢の土の橋
	{ a = "TaniguchiJin", b = "HigashiSawa", keiyu = { { x = 150, z = 150, takasa = 33 } } },
	{ a = "TaniguchiJin", b = "NishiHayashi", keiyu = { { x = -150, z = 150, takasa = 43 } } },
	-- 草の道（KUSA。z -22〜-82）の間は平らで、その前後だけ登る（tochu の s 80 が z -13、155 が z -84。道が斜めなので、範囲の縁より先まで平ら）
	{
		a = "HigashiSawa",
		b = "HigashiJin",
		keiyu = { { x = 310, z = -50, takasa = 46 } },
		tochu = { { s = 80, takasa = 46 }, { s = 155, takasa = 46 } },
	},
	{
		a = "NishiHayashi",
		b = "NishiJin",
		keiyu = { { x = -310, z = -50, takasa = 64 } },
		tochu = { { s = 80, takasa = 64 }, { s = 155, takasa = 64 } },
	},
	{ a = "HigashiJin", b = "HigashiSaku" },
	{ a = "NishiJin", b = "NishiSaku" },
	{ a = "HigashiSaku", b = "ToridMae" },
	{ a = "NishiSaku", b = "ToridMae" },
	{ a = "ToridMae", b = "OkuToride", mon = "ToridMon" },
} :: { YamaChikei.Tsunagari }

-- そのほかの平らな所。谷の入口の南の退避地点 3 つ（配置の構成の taihiChiten）が立つ所と、東西の草の道（大火計地域。配置の構成の
-- daikakeiChiiki の範囲の写し。地面の枠と火の板が平らなので、範囲ごと平らにする。#653）
Koga1Chikei.HIRABA = {
	{ name = "Taihi", x0 = -112, x1 = 112, z0 = 540, z1 = 590, takasa = 4 },
	{ name = "KusaHigashi", x0 = 272, x1 = 332, z0 = -82, z1 = -22, takasa = 46 },
	{ name = "KusaNishi", x0 = -332, x1 = -272, z0 = -82, z1 = -22, takasa = 64 },
}
-- 草の道の草（背の高い草が生えるのは材質 Grass だけ）。範囲の縁から fuchi 内側までを草で埋め、縁は地面の枠が見えるように
-- 刈った下草（LeafyGrass）にする。michi は、草の中に残る踏み跡の半分の幅
Koga1Chikei.KUSA = { fuchi = 3, soto = 4, michi = 3 }

-- 高さを留める線。西の陣から砦前の陣を見下ろす谷（山肌が無く、間の地面が上がらない）
Koga1Chikei.FUCHI = {
	{ { x = -225, z = -120, takasa = 60 }, { x = -100, z = -150, takasa = 54 } },
} :: { { YamaChikei.TomeTen } }
Koga1Chikei.FUCHI_HANASU = 22

-- 沢（東の沢の北西の湧き水から、道の土の橋をくぐって谷の入口の東を南の縁へ）。欄の意味は YamaChikei.Sawa。takasa は岸の高さ
Koga1Chikei.SAWA = {
	ten = {
		{ x = 218, z = -64, takasa = 47 },
		{ x = 196, z = -30, takasa = 42 },
		{ x = 184, z = 20, takasa = 37 },
		{ x = 168, z = 84, takasa = 34.5 },
		{ x = 150, z = 150, takasa = 33 },
		{ x = 146, z = 214, takasa = 26 },
		{ x = 158, z = 290, takasa = 16 },
		{ x = 150, z = 362, takasa = 8 },
		{ x = 138, z = 440, takasa = 4.5 },
		{ x = 146, z = 520, takasa = 4 },
		{ x = 152, z = 598, takasa = 4 },
	},
	soko = 3,
	kishi = 9,
	fukasa = 2.4,
	mizu = 0.9,
	haba = 13,
	atsumi = 0.4,
	hani = { x0 = 90, x1 = 280, z0 = -130, z1 = math.huge },
}

-- 竹束と土塁（鉄砲の陰）は置かない（甲賀1 に鉄砲隊はいない）
Koga1Chikei.DORUI = { takasa = 4.5, kata = 1.5, suso = 6.5 }
Koga1Chikei.TAKEZABA = { takasa = 7, futosa = 2.4 }
Koga1Chikei.OKIMONO = {} :: { YamaChikei.Okimono }
Koga1Chikei.OKIMONO_YOYU = 4

-- 林の木の数の上限（合計 350。伊賀4 と同じで、伊賀1 の 475 より少ない）。甲賀は杉の山
Koga1Chikei.KI_KAZU = { Sugi = 268, Matsu = 14, Momiji = 24, Take = 44 }
Koga1Chikei.MORI_YOYU = 10
-- 区画の中の木の候補のうち、区画の外の木より先に取る割合（種類ごと）
Koga1Chikei.KI_NAKA = { Sugi = 0.3, Matsu = 1, Momiji = 1, Take = 1 } :: { [string]: number }
Koga1Chikei.KI_TAKASA_MAX = 300
-- 木を置かない眺め（x0〜x1・z0〜z1）。真ん中の鞍（谷口の陣から砦の門）と、西の陣から砦前の陣
Koga1Chikei.NAGAME = {
	{ x0 = -34, x1 = 34, z0 = -175, z1 = 180 },
	{ x0 = -250, x1 = -40, z0 = -215, z1 = -112 },
}

-- 岩肌になる傾き（これより急な所は岩）と、岩が混じり始める傾き
Koga1Chikei.IWA = { zenbu = 1.8, majiru = 1.2, sukoshi = 0.75 }

-- 見え方を数える所（区画の中心からの x・z、目の高さは地面 + MIRU_TAKASA、向き yaw は北から東回りの度）
Koga1Chikei.MIRU_TAKASA = 10.24
Koga1Chikei.MIRU = {
	{ name = "Shutsugeki", x = 0, z = 400, yaw = 0 },
	{ name = "Taniguchi", x = 0, z = 220, yaw = 0 },
	{ name = "NishiJinKara", x = -262, z = -170, yaw = 100 },
	{ name = "HigashiSawa", x = 260, z = 60, yaw = -20 },
	{ name = "ToridMaeKita", x = 0, z = -220, yaw = 0 },
	{ name = "OkuKaraMinami", x = 0, z = -420, yaw = 180 },
}
-- 左右の幅（度）と、低い画質の描く距離・読み込みの距離（伊賀4 と同じ）
Koga1Chikei.MIRU_HABA = 45
Koga1Chikei.MIRU_KYORI = { chikai = 450, yomikomi = 1000 }

----------------------------------------------------------------------------------------------------------------------
-- 計算（共通の器 YamaChikei に、この表を設定として渡す。山の形・材質・木の種類の関数は下で入れる）

local U = YamaChikei.new(Koga1Chikei :: any)
local nameraka, mine, maru = Hayashi.nameraka, YamaChikei.mine, YamaChikei.maru

Koga1Chikei.naka = U.naka
Koga1Chikei.kyori = U.kyori
Koga1Chikei.tokoroOf = U.tokoroOf
Koga1Chikei.narasu = U.narasu
Koga1Chikei.michiKyori = U.michiKyori
Koga1Chikei.kyotenNoNaka = U.kyotenNoNaka
Koga1Chikei.sawaKyori = U.sawaKyori
Koga1Chikei.takasaOf = U.takasaOf
Koga1Chikei.takasa = U.takasa
Koga1Chikei.katamukiOf = U.katamukiOf
Koga1Chikei.kabeOf = U.kabeOf
Koga1Chikei.sotoKabeOf = U.sotoKabeOf
Koga1Chikei.mihari = U.mihari
Koga1Chikei.sawaMizuOf = U.sawaMizuOf
Koga1Chikei.defOf = U.defOf
Koga1Chikei.versionOf = U.versionOf
Koga1Chikei.moriDefOf = U.moriDefOf

----------------------------------------------------------------------------------------------------------------------
-- 山肌

-- 眺めの帯の中か（木を置かない）
local function nagameKa(x: number, z: number): boolean
	for _, w in Koga1Chikei.NAGAME do
		if x > w.x0 and x < w.x1 and z > w.z0 and z < w.z1 then
			return true
		end
	end
	return false
end

function Koga1Chikei.yamaHaba(x: number, z: number): number
	-- 山の縁を大きなうねりでずらす（拠点と道の箱に沿った、まっすぐな崖の線に見えない）
	local xw = x + 58 * math.noise(x / 130, z / 88, 11.3)
	local zw = z + 46 * math.noise(x / 88, z / 130, 13.7)
	local ax = math.abs(xw)
	-- 峰と鞍（大きな波。頂が平らな台にならない）
	local mineKura = 0.78 + 0.5 * math.noise(x / 100, z / 100, 6.2)
	local a = 0
	-- 南の谷の両脇の山（谷の入口から谷口の陣まで。出撃の向きの左右に迫る）
	a = math.max(a, 135 * mineKura * nameraka(88, 300, ax) * nameraka(205, 330, zw))
	-- 東西の縁の背の山（両翼の道の外。区画の外の山並みへ続く）
	a = math.max(a, 195 * mineKura * nameraka(330, 500, ax))
	-- 砦の両の肩（両翼の陣と砦前の陣の道の北。門の壁の両端を埋め、砦を抱える）と、砦の背
	a = math.max(a, 215 * mineKura * nameraka(70, 330, ax) * nameraka(-222, -345, zw))
	a = math.max(a, (180 + 40 * math.noise(x / 80, 9.5, 0.4)) * nameraka(-490, -600, zw))
	-- 真ん中の尾根 2 つ（東西の道を分ける。間は鞍で、谷口の陣から砦の門が見える）
	a = math.max(a, 74 * mineKura * maru(xw, zw, -112, 8, 128))
	a = math.max(a, 62 * mineKura * maru(xw, zw, 104, -22, 112))
	-- 西の林の丘（道の南西と、林と西の陣の間の道の東）、東の沢の北の小さな丘
	a = math.max(a, 60 * mineKura * maru(xw, zw, -238, 190, 112))
	a = math.max(a, 30 * mineKura * maru(xw, zw, 182, -122, 70))
	-- 沢のまわりは開ける
	return a * nameraka(16, 64, U.sawaKyori(x, z))
end

----------------------------------------------------------------------------------------------------------------------
-- 区画の外の山並み

-- 北（砦の背の峰。読み込みの距離があるので 1 層）。d は縁からの距離
local function kitaOf(x: number, d: number): number
	local c = 215 + 30 * math.noise(x / 250, 1.7, 0.6)
	local a = 390 + 70 * math.noise(x / 170, 2.9, 0.6)
	return math.max(a * mine(d, c, 300), 0.16 * d)
end

-- 東西の 2 層
local function yokoOf(muki: string, along: number, d: number): number
	local tane = if muki == "W" then 22.3 else 24.5
	local c1 = 150 + 25 * math.noise(along / 220, tane, 0.6)
	local a1 = 215 + 60 * math.noise(along / 150, tane + 1.1, 0.6)
	local c2 = 400 + 35 * math.noise(along / 260, tane + 2.2, 0.6)
	local a2 = 345 + 65 * math.noise(along / 190, tane + 3.3, 0.6)
	return math.max(a1 * mine(d, c1, 205), a2 * mine(d, c2, 240), 0.15 * d)
end

-- 南（谷の外の低い山。描く範囲が 232 しか無いので 1 層。沢の出口の x 150 のあたりは低い）
local function minamiOf(x: number, d: number): number
	local c = 140 + 18 * math.noise(x / 230, 17.7, 0.6)
	local a = (120 + 45 * math.noise(x / 160, 18.8, 0.6)) * (1 - 0.55 * mine(x, 150, 130))
	return math.max(a * mine(d, c, 135), 0.1 * d)
end

-- 区画の外の山並みの高さ。縁からの距離を大きなうねりでずらし、峰ごとに高さを変える（稜線がまっすぐに並ばない）
function Koga1Chikei.sotoOf(x: number, z: number): number
	local hanX, hanZ = Koga1Chikei.KUKAKU.sizeX / 2, Koga1Chikei.KUKAKU.sizeZ / 2
	local uneri = 85 * math.noise(x / 200, z / 200, 81.3)
	local mine2 = 0.86 + 0.34 * math.noise(x / 140, z / 140, 84.1)
	local h = 0
	local dN, dS, dx = -z - hanZ, z - hanZ, math.abs(x) - hanX
	if dN > 0 then
		h = math.max(h, kitaOf(x, math.max(dN + uneri * 0.5, 0)) * mine2)
	end
	if dS > 0 then
		h = math.max(h, minamiOf(x, math.max(dS + uneri * 0.4, 0)) * mine2)
	end
	if dx > 0 then
		h = math.max(h, yokoOf(if x < 0 then "W" else "E", z, math.max(dx + uneri * 0.7, 0)) * mine2)
	end
	return h
end

----------------------------------------------------------------------------------------------------------------------
-- 材質（Chikei.IRO の表の名前。色はどの区画も同じ）

-- 草の道の範囲の縁から内への距離（外は負）。どの範囲からも遠ければ -math.huge
local function kusaOku(x: number, z: number): number
	local oku = -math.huge
	for _, hira in Koga1Chikei.HIRABA do
		if hira.name == "KusaHigashi" or hira.name == "KusaNishi" then
			oku = math.max(oku, math.min(x - hira.x0, hira.x1 - x, z - hira.z0, hira.z1 - z))
		end
	end
	return oku
end

function Koga1Chikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	if not U.naka(x, z) then
		return U.sotoZairyo(x, z, h, katamuki)
	end
	local sawa = Koga1Chikei.SAWA
	local ds = U.sawaKyori(x, z)
	local dm = U.michiKyori(x, z)
	-- 沢の底は砂、岸は石と泥。土の橋の上は道
	if ds < sawa.kishi + 3 and dm > Koga1Chikei.MICHI_HABA + 1 then
		if ds < sawa.soko + 1.5 then
			return "Sand"
		end
		return if math.noise(x / 9, z / 9, 61.7) > -0.1 then "Rock" else "Mud"
	end
	-- 草の道（大火計地域）。背の高い草の中に、切れ切れの踏み跡が 1 本
	local kusa = Koga1Chikei.KUSA
	local oku = kusaOku(x, z)
	if oku >= kusa.fuchi then
		return if dm < kusa.michi and math.noise(x / 10, z / 10, 71.9) > -0.1 then "Ground" else "Grass"
	end
	if oku > -kusa.soto and dm >= 8 then
		return "LeafyGrass"
	end
	-- 道（踏み固めた土。縁はむら）と拠点の中
	if dm < 8 + 3 * math.noise(x / 14, z / 14, 65.1) then
		return "Ground"
	end
	if U.kyotenNoNaka(x, z) then
		return if math.noise(x / 11, z / 11, 67.9) > 0.3 then "Mud" else "Ground"
	end
	-- 砦の門の前と中の踏み荒らした土
	if math.abs(x) < 70 and z < -270 and z > -395 and math.noise(x / 13, z / 13, 69.3) > -0.25 then
		return "Ground"
	end
	local iwa = U.iwaOf(x, z, katamuki)
	if iwa then
		return iwa
	end
	-- 杉の林の地面は濃い下草に、湿った土が混じる。開けた所（東の沢・真ん中の鞍・眺めの帯）は明るい草
	local mura = math.noise(x / 24, z / 24, 63.3)
	if ds < 60 or nagameKa(x, z) then
		return if mura < -0.25 then "LeafyGrass" else "Grass"
	end
	if mura > 0.42 then
		return "Mud"
	end
	return if mura > -0.3 then "LeafyGrass" else "Grass"
end

----------------------------------------------------------------------------------------------------------------------
-- 林

-- 木の種類の決め方。区画の中は杉が主で、西の林と谷の両脇を濃く、砦の肩はその次。沢の岸は竹と紅葉でまばら。眺めの帯には
-- 置かない。区画の外の山は杉に松が少し混じり、遠いほど薄くする
function Koga1Chikei.erabu(x: number, z: number, d: number, roll: number): string?
	if U.naka(x, z) then
		if nagameKa(x, z) then
			return nil
		end
		local ds = U.sawaKyori(x, z)
		if ds < 46 then
			return if roll < 0.34 then "Take" elseif roll < 0.46 then "Momiji" else nil
		end
		-- 東の筋は見通しよく
		if x > 110 and x < 400 and z > -260 and z < 190 then
			return if roll < 0.1 then "Sugi" elseif roll < 0.14 then "Momiji" elseif roll < 0.17 then "Matsu" else nil
		end
		-- 西の林
		if x < -80 and x > -390 and z > -75 and z < 225 then
			return if roll < 0.94 then "Sugi" elseif roll < 0.98 then "Momiji" else nil
		end
		local a = Koga1Chikei.yamaHaba(x, z)
		if z > 215 then
			-- 谷の両脇は、谷に面した所を濃く
			local koi = if math.abs(x) < 270 then 0.36 else 0.08
			return if roll < koi then "Sugi" elseif roll < koi + 0.03 then "Take" else nil
		end
		if a >= 12 then
			-- 砦の肩の奥（門の壁の北）は、壁と山に隠れて見えないので薄く
			local koi = if z < -330 then 0.07 else 0.18
			return if roll < koi then "Sugi" elseif roll < koi + 0.03 then "Matsu" else nil
		end
		return if roll < 0.1 then "Sugi" else nil
	end
	local hanZ = Koga1Chikei.KUKAKU.sizeZ / 2
	local cluster = 0.3 + 1.5 * nameraka(-0.15, 0.3, math.noise(x / 110, z / 110, 91.3))
	local usui = 1 - 0.8 * nameraka(200, 600, d)
	local muki = if z > hanZ then 0.5 elseif z < -hanZ then 0.8 else 1
	return if roll < 0.34 * cluster * usui * muki then "Sugi" else nil
end

return Koga1Chikei
