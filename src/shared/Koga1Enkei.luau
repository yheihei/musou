--!strict
-- 甲賀1「消えた咲耶」（Koga1）の遠景の部品の並び（#592）。並びの計算は伊賀4 と共通の器 YamaEnkei.luau で、ここは甲賀1 の
-- 設定だけを持つ。区画のフォルダの下の Model 1 つにまとめ、Persistent で読み込む。Roblox に依存しない。
--
-- 朝霧の杉山なので、層は霧の色（KASUMI。淡い緑がかった白）へ寄せる。手前から濃い杉の緑・霞んだ緑・白い霧に溶ける峰
-- - 北: 砦の背の峰（Naka）と、その奥の山並み（Oku）。東西: 2 層目の峰（Mae）と、その奥（Oku）
-- - 南は、谷の外の低い山（Mae）だけ。奥の山並みは置かない。南の先（ワールド z -13360〜-12760）には伊賀4 の遠景の北の奥の
--   山並みがあり（どの遠景も Persistent で、いつも読み込まれている）、谷の入口から南を振り返ると、その峰が奥の層として見える
-- - どの部品も区画の外で、歩けない・当たりなし・影を落とさない（YamaEnkei.kumu）

local Koga1Chikei = require("./Koga1Chikei")
local YamaEnkei = require("./YamaEnkei")

local Koga1Enkei = {}

Koga1Enkei.VERSION = "2026-12-22.1"
Koga1Enkei.STAGE = "Koga1"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Koga1Enkei.MODEL = YamaEnkei.MODEL
Koga1Enkei.MARK = "Koga1Enkei"
-- 部品の数の上限（伊賀4 は 92）
Koga1Enkei.BUHIN_MAX = 70
-- 地形の設定（範囲・区画の大きさ・高さの図）
Koga1Enkei.CHIKEI = Koga1Chikei

-- 層（欄の意味は YamaEnkei.SoDef）
Koga1Enkei.SO = {
	Mae = {
		umeru = true,
		katamuki = 0.25,
		mori = { 40, 62, 48 },
		iwa = { 88, 92, 84 },
		zairyo = { mori = "Grass", iwa = "Rock" },
	},
	Naka = {
		umeru = true,
		katamuki = 0.25,
		mori = { 84, 106, 94 },
		iwa = { 122, 130, 124 },
		zairyo = { mori = "Grass", iwa = "Rock" },
	},
	Oku = {
		umeru = false,
		katamuki = 0.3,
		mori = { 148, 164, 156 },
		iwa = { 162, 176, 170 },
		zairyo = { mori = "SmoothPlastic", iwa = "SmoothPlastic" },
	},
}
-- 霧の奥の色（Config の景色の Koga1 の Hajime.Kiri.Decay と同じ）。遠い層ほどこの色に近い
Koga1Enkei.KASUMI = { 176, 192, 184 }

-- 山並みの列（欄の意味は YamaEnkei.Nami）
Koga1Enkei.NAMI = {
	-- 北の砦の背の峰
	{
		so = "Naka",
		gawa = "N",
		kara = -900,
		made = 900,
		kazu = 11,
		haba = 150,
		takasa = 115,
		atsusa = 42,
		sagasu = { 130, 300 },
	},
	-- 北の奥の山並み（地形の範囲の外）
	{
		so = "Oku",
		gawa = "N",
		kara = -1500,
		made = 1500,
		kazu = 8,
		haba = 310,
		takasa = 300,
		atsusa = 220,
		kyori = 880,
		itadaki = { 520, 680 },
	},
	-- 東西の 2 層目の峰と、その奥の山並み
	{
		so = "Mae",
		gawa = "E",
		kara = -560,
		made = 620,
		kazu = 8,
		haba = 125,
		takasa = 100,
		atsusa = 30,
		sagasu = { 330, 470 },
	},
	{
		so = "Oku",
		gawa = "E",
		kara = -1150,
		made = 560,
		kazu = 5,
		haba = 320,
		takasa = 280,
		atsusa = 220,
		kyori = 960,
		itadaki = { 470, 610 },
	},
	{
		so = "Mae",
		gawa = "W",
		kara = -560,
		made = 620,
		kazu = 8,
		haba = 125,
		takasa = 100,
		atsusa = 30,
		sagasu = { 330, 470 },
	},
	{
		so = "Oku",
		gawa = "W",
		kara = -1150,
		made = 560,
		kazu = 5,
		haba = 320,
		takasa = 280,
		atsusa = 220,
		kyori = 960,
		itadaki = { 470, 610 },
	},
	-- 南の谷の外の低い山
	{
		so = "Mae",
		gawa = "S",
		kara = -640,
		made = 640,
		kazu = 6,
		haba = 140,
		takasa = 60,
		atsusa = 16,
		sagasu = { 90, 190 },
	},
} :: { YamaEnkei.Nami }

-- 裾（欄の意味は YamaEnkei.Fumoto）
Koga1Enkei.FUMOTO = {
	{ gawa = "N", kara = -1650, made = 1650, kazu = 2, kyori = 880, ue = 360, futosa = 190 },
	{ gawa = "E", kara = -1300, made = 760, kazu = 2, kyori = 960, ue = 340, futosa = 190 },
	{ gawa = "W", kara = -1300, made = 760, kazu = 2, kyori = 960, ue = 340, futosa = 190 },
	{ gawa = "E", kara = -600, made = 680, kazu = 2, futosa = 70, sagasu = { 330, 470 } },
	{ gawa = "W", kara = -600, made = 680, kazu = 2, futosa = 70, sagasu = { 330, 470 } },
} :: { YamaEnkei.Fumoto }

-- 下地（地形の範囲の下に敷く板）の色と材質
Koga1Enkei.SHITAJI_IRO = { 72, 92, 78 }
Koga1Enkei.SHITAJI_ZAIRYO = "Grass"

-- 並びの計算（共通の器 YamaEnkei に、この表を設定として渡す）
local U = YamaEnkei.new(Koga1Enkei :: any)
Koga1Enkei.hanbunOf = U.hanbunOf
Koga1Enkei.ueOf = U.ueOf
Koga1Enkei.tenOf = U.tenOf
Koga1Enkei.karadaOf = U.karadaOf
Koga1Enkei.buhinOf = U.buhinOf
Koga1Enkei.kumu = U.kumu

return Koga1Enkei
