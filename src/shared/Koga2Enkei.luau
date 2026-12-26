--!strict
-- 甲賀2「岩爺の追撃」（Koga2）の遠景の部品の並び（#659）。並びの計算は共通の器 YamaEnkei.luau で、ここは甲賀2 の設定だけを持つ。
-- 区画のフォルダの下の Model 1 つにまとめ、Persistent で読み込む。Roblox に依存しない。
--
-- 夕日の中の低い山並みなので、層は霧の色（KASUMI。くすんだ金）へ寄せる。空を広く残すために、どの層も低い
-- - 北: 平野の先の低い丘（Naka）と、その奥の山並み（Oku）。東西: 2 層目の丘（Mae）と、その奥（Oku）
-- - 南は、甲賀の山（Mae）だけ。その奥には、甲賀1 の遠景の北の奥の山並み（どの遠景も Persistent）が見える
-- - どの部品も区画の外で、歩けない・当たりなし・影を落とさない（YamaEnkei.kumu）

local Koga2Chikei = require("./Koga2Chikei")
local YamaEnkei = require("./YamaEnkei")

local Koga2Enkei = {}

Koga2Enkei.VERSION = "2026-12-26.1"
Koga2Enkei.STAGE = "Koga2"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Koga2Enkei.MODEL = YamaEnkei.MODEL
Koga2Enkei.MARK = "Koga2Enkei"
-- 部品の数の上限（甲賀1 と同じ）
Koga2Enkei.BUHIN_MAX = 70
-- 地形の設定（範囲・区画の大きさ・高さの図）
Koga2Enkei.CHIKEI = Koga2Chikei

-- 層（欄の意味は YamaEnkei.SoDef）
Koga2Enkei.SO = {
	Mae = {
		umeru = true,
		katamuki = 0.3,
		mori = { 62, 58, 44 },
		iwa = { 96, 84, 66 },
		zairyo = { mori = "Grass", iwa = "Rock" },
	},
	Naka = {
		umeru = true,
		katamuki = 0.3,
		mori = { 104, 90, 66 },
		iwa = { 132, 112, 84 },
		zairyo = { mori = "Grass", iwa = "Rock" },
	},
	Oku = {
		umeru = false,
		katamuki = 0.34,
		mori = { 150, 122, 88 },
		iwa = { 164, 134, 98 },
		zairyo = { mori = "SmoothPlastic", iwa = "SmoothPlastic" },
	},
}
-- 霧の奥の色（Config の景色の Koga2 の Hajime.Kiri.Decay に近い、くすんだ金）。遠い層ほどこの色に近い
Koga2Enkei.KASUMI = { 196, 150, 96 }

-- 山並みの列（欄の意味は YamaEnkei.Nami）
Koga2Enkei.NAMI = {
	-- 北の平野の先の低い丘
	{
		so = "Naka",
		gawa = "N",
		kara = -900,
		made = 900,
		kazu = 10,
		haba = 190,
		takasa = 62,
		atsusa = 46,
		sagasu = { 260, 460 },
	},
	-- 北の奥の山並み（地形の範囲の外）
	{
		so = "Oku",
		gawa = "N",
		kara = -1500,
		made = 1500,
		kazu = 8,
		haba = 340,
		takasa = 130,
		atsusa = 220,
		kyori = 900,
		itadaki = { 170, 260 },
	},
	-- 東西の 2 層目の丘と、その奥の山並み
	{
		so = "Mae",
		gawa = "E",
		kara = -560,
		made = 620,
		kazu = 8,
		haba = 135,
		takasa = 70,
		atsusa = 30,
		sagasu = { 340, 490 },
	},
	{
		so = "Oku",
		gawa = "E",
		kara = -1150,
		made = 560,
		kazu = 5,
		haba = 340,
		takasa = 170,
		atsusa = 220,
		kyori = 960,
		itadaki = { 230, 330 },
	},
	{
		so = "Mae",
		gawa = "W",
		kara = -560,
		made = 620,
		kazu = 8,
		haba = 135,
		takasa = 70,
		atsusa = 30,
		sagasu = { 340, 490 },
	},
	{
		so = "Oku",
		gawa = "W",
		kara = -1150,
		made = 560,
		kazu = 5,
		haba = 340,
		takasa = 170,
		atsusa = 220,
		kyori = 960,
		itadaki = { 230, 330 },
	},
	-- 南の甲賀の山
	{
		so = "Mae",
		gawa = "S",
		kara = -640,
		made = 640,
		kazu = 6,
		haba = 150,
		takasa = 80,
		atsusa = 16,
		sagasu = { 90, 200 },
	},
} :: { YamaEnkei.Nami }

-- 裾（欄の意味は YamaEnkei.Fumoto）
Koga2Enkei.FUMOTO = {
	{ gawa = "N", kara = -1650, made = 1650, kazu = 2, kyori = 900, ue = 130, futosa = 190 },
	{ gawa = "E", kara = -1300, made = 760, kazu = 2, kyori = 960, ue = 170, futosa = 190 },
	{ gawa = "W", kara = -1300, made = 760, kazu = 2, kyori = 960, ue = 170, futosa = 190 },
} :: { YamaEnkei.Fumoto }

-- 下地（地形の範囲の下に敷く板）の色と材質
Koga2Enkei.SHITAJI_IRO = { 96, 88, 60 }
Koga2Enkei.SHITAJI_ZAIRYO = "Grass"

-- 並びの計算（共通の器 YamaEnkei に、この表を設定として渡す）
local U = YamaEnkei.new(Koga2Enkei :: any)
Koga2Enkei.hanbunOf = U.hanbunOf
Koga2Enkei.ueOf = U.ueOf
Koga2Enkei.tenOf = U.tenOf
Koga2Enkei.karadaOf = U.karadaOf
Koga2Enkei.buhinOf = U.buhinOf
Koga2Enkei.kumu = U.kumu

return Koga2Enkei
