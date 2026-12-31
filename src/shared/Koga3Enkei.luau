--!strict
-- 甲賀3「望まぬ進軍」（Koga3）の遠景の部品の並び（#695）。並びの計算は共通の器 YamaEnkei.luau で、ここは甲賀3 の設定だけを持つ。
-- 区画のフォルダの下の Model 1 つにまとめ、Persistent で読み込む。Roblox に依存しない。
--
-- 薄暮から夜へ暮れる山並みなので、層は夜の霧の色（KASUMI。暗い藍）へ寄せる
-- - 南: 松明の列（Config の Taigun の Koga3）が並ぶ尾根。本丸の七の砦から 1530 前後あり、地形の読み込みの距離（1024）の外なので、
--   地形が端末に無い時に灯だけが浮かないよう、稜線の身代わりの塊を列の真下に置く（Mae。塊の上の端は、地形より 16 以上低い）
-- - 北: 城の裏の山の奥の山並み（Oku）。東西: 2 層目の山（Mae）と、その奥（Oku）
-- - どの部品も区画の外で、歩けない・当たりなし・影を落とさない（YamaEnkei.kumu）

local Koga3Chikei = require("./Koga3Chikei")
local YamaEnkei = require("./YamaEnkei")

local Koga3Enkei = {}

Koga3Enkei.VERSION = "2026-12-31.1"
Koga3Enkei.STAGE = "Koga3"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Koga3Enkei.MODEL = YamaEnkei.MODEL
Koga3Enkei.MARK = "Koga3Enkei"
-- 部品の数の上限（甲賀1 と同じ）
Koga3Enkei.BUHIN_MAX = 70
-- 地形の設定（範囲・区画の大きさ・高さの図）
Koga3Enkei.CHIKEI = Koga3Chikei

-- 層（欄の意味は YamaEnkei.SoDef）
Koga3Enkei.SO = {
	Mae = {
		umeru = true,
		katamuki = 0.3,
		mori = { 38, 42, 40 },
		iwa = { 58, 58, 62 },
		zairyo = { mori = "Grass", iwa = "Rock" },
	},
	Oku = {
		umeru = false,
		katamuki = 0.34,
		mori = { 58, 62, 82 },
		iwa = { 68, 70, 90 },
		zairyo = { mori = "SmoothPlastic", iwa = "SmoothPlastic" },
	},
}
-- 霧の奥の色（Config の景色の Koga3 の Owari.Kiri に近い、暗い藍）。遠い層ほどこの色に近い
Koga3Enkei.KASUMI = { 78, 84, 122 }

-- 山並みの列（欄の意味は YamaEnkei.Nami）
Koga3Enkei.NAMI = {
	-- 南の、松明の列が並ぶ尾根
	{
		so = "Mae",
		gawa = "S",
		kara = -720,
		made = 700,
		kazu = 6,
		haba = 120,
		takasa = 110,
		atsusa = 22,
		sagasu = { 116, 204 },
	},
	-- 南の奥の峰
	{
		so = "Mae",
		gawa = "S",
		kara = -760,
		made = 760,
		kazu = 7,
		haba = 170,
		takasa = 104,
		atsusa = 36,
		sagasu = { 330, 460 },
	},
	-- 東西の 2 層目の山と、その奥の山並み
	{
		so = "Mae",
		gawa = "E",
		kara = -900,
		made = 1300,
		kazu = 9,
		haba = 160,
		takasa = 74,
		atsusa = 30,
		sagasu = { 120, 480 },
	},
	{
		so = "Oku",
		gawa = "E",
		kara = -1300,
		made = 1300,
		kazu = 5,
		haba = 370,
		takasa = 170,
		atsusa = 220,
		kyori = 900,
		itadaki = { 210, 300 },
	},
	{
		so = "Mae",
		gawa = "W",
		kara = -900,
		made = 1300,
		kazu = 9,
		haba = 160,
		takasa = 74,
		atsusa = 30,
		sagasu = { 120, 480 },
	},
	{
		so = "Oku",
		gawa = "W",
		kara = -1300,
		made = 1300,
		kazu = 5,
		haba = 370,
		takasa = 170,
		atsusa = 220,
		kyori = 900,
		itadaki = { 210, 300 },
	},
	-- 北の奥の山並み（地形の範囲の外）
	{
		so = "Oku",
		gawa = "N",
		kara = -900,
		made = 900,
		kazu = 5,
		haba = 330,
		takasa = 170,
		atsusa = 200,
		kyori = 520,
		itadaki = { 260, 350 },
	},
} :: { YamaEnkei.Nami }

-- 裾（欄の意味は YamaEnkei.Fumoto）
Koga3Enkei.FUMOTO = {
	-- 松明の列のすぐ後ろの稜線。短い塊を続けて、灯の下に山の無い所を作らない
	{ gawa = "S", kara = -760, made = 760, kazu = 11, sagasu = { 116, 190 }, futosa = 34 },
	{ gawa = "N", kara = -1100, made = 1100, kazu = 1, kyori = 520, ue = 190, futosa = 180 },
	{ gawa = "E", kara = -1500, made = 1500, kazu = 2, kyori = 900, ue = 150, futosa = 190 },
	{ gawa = "W", kara = -1500, made = 1500, kazu = 2, kyori = 900, ue = 150, futosa = 190 },
} :: { YamaEnkei.Fumoto }

-- 下地（地形の範囲の下に敷く板）の色と材質
Koga3Enkei.SHITAJI_IRO = { 52, 60, 46 }
Koga3Enkei.SHITAJI_ZAIRYO = "Grass"

-- 並びの計算（共通の器 YamaEnkei に、この表を設定として渡す）
local U = YamaEnkei.new(Koga3Enkei :: any)
Koga3Enkei.hanbunOf = U.hanbunOf
Koga3Enkei.ueOf = U.ueOf
Koga3Enkei.tenOf = U.tenOf
Koga3Enkei.karadaOf = U.karadaOf
Koga3Enkei.buhinOf = U.buhinOf
Koga3Enkei.kumu = U.kumu

return Koga3Enkei
