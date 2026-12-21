--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の遠景の部品の並び（#401）。持ち方は伊賀3 の遠景（Iga3Enkei.luau。#350）と同じで、区画の
-- フォルダの下の Model 1 つ（MODEL）にまとめ、Persistent で読み込む。Roblox に依存しない（組む時だけ、呼ぶ側が Roblox の
-- 型を渡す）。並びの計算は甲賀1 と共通の器 YamaEnkei.luau（#592 で分けた）で、ここは伊賀4 の設定だけを持つ。
--
-- 何を置くか: 山並みの身代わりと、地形の下の下地。
-- - 伊賀4 の山は地形（Iga4Chikei.luau。#400）で描くが、地形の読み込みは操作キャラから 1024 まで。連合の本陣から北を見ると、
--   本山の背の峰（頂 400〜480。本陣から 1300〜1570）が読み込まれず、見えている稜線は仰角 7〜15 度で止まる（峰まで
--   読み込まれていれば 16 度前後）。西の尾根から東・東の山から西・本山の上から南も同じで、平野の向こうの山が欠ける。
-- - 身代わり（NAMI の列）は、角を上へ回した塊（Part の箱を yaw・pitch・roll で回す）を重ねて、ぎざぎざの稜線を作る。
--   2026-12-08.1 の楕円の体は、なめらかな緑の丸い丘に見えた（PM判断 2026-12-09 13:09。丸い楕円を単独で置かない）。
--   伊賀3 の #350 のくさびは「平らな板に見えた」ので、どの塊も奥行きを持たせ、隣と向きと大きさを変えて重ねる
-- - 層（SO）は 3 つ。遠い層ほど霧の奥の色（KASUMI。青灰）へ寄せて、明るく・彩度を低くする（空気遠近）
--   - Mae（手前）: 濃い森の緑と岩の色を混ぜる。北は本山の手前の肩、東・西・南は区画の外の稜線
--   - Naka（中）: 北の本山の背の峰（本陣から見上げた時のいちばん奥の地形の稜線）
--   - Mae と Naka は、稜線の真下の地形の中に埋める。Persistent なので、地形が読み込まれていない遠くからも霞んだ稜線が
--     見え、近づいて地形が読み込まれると、塊は地形の中に隠れる（どこも地形の上面より UMERU 以上低い。検査が地形の
--     高さの図から確かめる）。置く場所と高さは、地形の高さの図から組む時に決めるので、地形の版が変わっても地形から出ない
--   - Oku（奥）: 地形の範囲（Iga4Chikei.HANI）の外に立つ、もう一段高い山並み。本陣から見て、地形と手前の層の稜線の上に
--     青灰の峰が重なる。区画から OKU_HANARE 以上離し（区画の中から近くに見えない・低い画質では描かない）、足もとは地形の
--     底より下まで下ろす
--   - 裾（FUMOTO）: 角を上にした塊の下の角が浮いて見えないよう、峰の下を横たえた長い塊で埋める（奥の層と、東・西の手前の層。
--     手前の層の裾は短く分けて少し傾け、峰の間の谷には小さな峰を並べて、稜が平らな帯に見えないようにする）
-- - 下地（SHITAJI）: 区画の外の地形の範囲の下（地形の底より下）に敷く平らな板。地形が読み込まれていない所で、足もとが
--   空に抜けない。地形が読み込まれると、地形の下に隠れる
-- - 雑賀の里の家と海は置かない。区画の外の里は三方の山の裏で、区画の中のどこからも見えない。海は 2000 より先になり、
--   霧（濃さ 0.14）でほぼ空の色になる
--
-- 決まり
-- - どの部品も区画の外（水平の箱が区画にかからない）。Mae・Naka・下地は地形の範囲の中、Oku は外。歩けない・当たりなし・
--   影を落とさない（kumu が、Anchored・CanCollide・CanTouch・CanQuery・CastShadow を切る）
-- - ほかの区画（伊賀3 は中心が南へ 3500）の範囲から 1024 以上離す
-- - 低い画質（Level01）は 450〜500 より先を描かないので、遠景はほぼ写らない（高い画質向け。重さは部品 BUHIN_MAX まで）

local Iga4Chikei = require("./Iga4Chikei")
local YamaEnkei = require("./YamaEnkei")

local Iga4Enkei = {}

Iga4Enkei.VERSION = "2026-12-09.2"
Iga4Enkei.STAGE = "Iga4"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Iga4Enkei.MODEL = YamaEnkei.MODEL
Iga4Enkei.MARK = "Iga4Enkei"
-- 部品の数の上限
Iga4Enkei.BUHIN_MAX = 92
-- 地形の設定（範囲・区画の大きさ・高さの図）
Iga4Enkei.CHIKEI = Iga4Chikei
-- 奥の層を、区画の縁からどれだけ離すか（低い画質の描く距離 Iga4Chikei.MIRU_KYORI.chikai より先）
Iga4Enkei.OKU_HANARE = 460

-- 層。umeru は地形の中に埋めるか。katamuki は奥へ倒す角（模様の KATAMUKI）に掛ける倍率（奥の層は小さくし、見る向きの
-- 面を立てて、頂の三角だけが手前の稜線の上に出る）。mori・iwa は森と岩の色、zairyo はその材質
Iga4Enkei.SO = {
	Mae = {
		umeru = true,
		katamuki = 0.25,
		mori = { 34, 54, 40 },
		iwa = { 84, 82, 74 },
		zairyo = { mori = "Grass", iwa = "Rock" },
	},
	Naka = {
		umeru = true,
		katamuki = 0.25,
		mori = { 58, 78, 74 },
		iwa = { 104, 106, 106 },
		zairyo = { mori = "Grass", iwa = "Rock" },
	},
	Oku = {
		umeru = false,
		katamuki = 0.3,
		mori = { 100, 114, 128 },
		iwa = { 120, 130, 142 },
		zairyo = { mori = "SmoothPlastic", iwa = "SmoothPlastic" },
	},
}
-- 霧の奥の色（Config の景色の Iga4 の Hajime.Kiri.Decay と同じ。検査が照らす）。遠い層ほどこの色に近い
Iga4Enkei.KASUMI = { 112, 128, 140 }

-- 山並みの列（欄の意味は YamaEnkei.Nami）
Iga4Enkei.NAMI = {
	-- 北の本山の手前の肩（連合の本陣から見上げた時、峰の前に重なる暗い稜線）
	{
		so = "Mae",
		gawa = "N",
		kara = -880,
		made = 900,
		kazu = 7,
		haba = 130,
		takasa = 105,
		atsusa = 40,
		sagasu = { 100, 200 },
	},
	-- 北の本山の背の峰（頂 400〜480。いちばん奥の地形の稜線）
	{
		so = "Naka",
		gawa = "N",
		kara = -950,
		made = 950,
		kazu = 12,
		haba = 150,
		takasa = 125,
		atsusa = 45,
		sagasu = { 180, 330 },
	},
	-- 北の奥の山並み（地形の範囲の外。本山の峰の上に青灰の峰が重なる）
	{
		so = "Oku",
		gawa = "N",
		kara = -1800,
		made = 1800,
		kazu = 9,
		haba = 330,
		takasa = 320,
		atsusa = 240,
		kyori = 900,
		itadaki = { 640, 800 },
	},
	-- 東・西の 2 層目の峰（頂 310〜430。尾根から平野ごしに見た時の稜線）と、その奥の山並み
	{
		so = "Mae",
		gawa = "E",
		kara = -520,
		made = 680,
		kazu = 7,
		haba = 120,
		takasa = 100,
		atsusa = 30,
		sagasu = { 340, 470 },
	},
	-- 2 層目の峰の間の下の小さな峰（峰の間の谷に裾の稜が平らな帯で見えないよう、角を上にした小さな塊で崩す。#401 の
	-- PM判断 2026-12-09 17:10）
	{
		so = "Mae",
		gawa = "E",
		kara = -620,
		made = 760,
		kazu = 5,
		haba = 100,
		takasa = 85,
		atsusa = 25,
		sagasu = { 340, 470 },
	},
	{
		so = "Oku",
		gawa = "E",
		kara = -1250,
		made = 1000,
		kazu = 5,
		haba = 330,
		takasa = 300,
		atsusa = 240,
		kyori = 990,
		itadaki = { 560, 700 },
	},
	{
		so = "Mae",
		gawa = "W",
		kara = -520,
		made = 680,
		kazu = 7,
		haba = 120,
		takasa = 100,
		atsusa = 30,
		sagasu = { 340, 470 },
	},
	-- 2 層目の峰の間の下の小さな峰（東と同じ）
	{
		so = "Mae",
		gawa = "W",
		kara = -620,
		made = 760,
		kazu = 5,
		haba = 100,
		takasa = 85,
		atsusa = 25,
		sagasu = { 340, 470 },
	},
	{
		so = "Oku",
		gawa = "W",
		kara = -1250,
		made = 1000,
		kazu = 5,
		haba = 330,
		takasa = 300,
		atsusa = 240,
		kyori = 990,
		itadaki = { 560, 700 },
	},
	-- 南の連合の後ろの丘（頂 110〜220。本山の上から南を振り返った時の稜線）と、その奥の低い山並み
	{
		so = "Mae",
		gawa = "S",
		kara = -720,
		made = 720,
		kazu = 7,
		haba = 160,
		takasa = 80,
		atsusa = 18,
		sagasu = { 250, 330 },
	},
	{
		so = "Oku",
		gawa = "S",
		kara = -860,
		made = 860,
		kazu = 5,
		haba = 300,
		takasa = 220,
		atsusa = 170,
		kyori = 840,
		itadaki = { 300, 380 },
	},
} :: { YamaEnkei.Nami }

-- 裾（欄の意味は YamaEnkei.Fumoto）
Iga4Enkei.FUMOTO = {
	{ gawa = "N", kara = -2000, made = 2000, kazu = 2, kyori = 900, ue = 440, futosa = 200 },
	{ gawa = "E", kara = -1500, made = 1250, kazu = 2, kyori = 990, ue = 420, futosa = 200 },
	{ gawa = "W", kara = -1500, made = 1250, kazu = 2, kyori = 990, ue = 420, futosa = 200 },
	{ gawa = "S", kara = -1020, made = 1020, kazu = 1, kyori = 840, ue = 190, futosa = 150 },
	-- 東・西の 2 層目の峰の下（尾根から平野ごしに見ると、読み込みの外の峰の塊の下の角が浮いて見える）
	{ gawa = "E", kara = -600, made = 760, kazu = 2, futosa = 70, sagasu = { 340, 470 } },
	{ gawa = "W", kara = -600, made = 760, kazu = 2, futosa = 70, sagasu = { 340, 470 } },
} :: { YamaEnkei.Fumoto }

-- 下地（地形の範囲の下に敷く板）の色と材質
Iga4Enkei.SHITAJI_IRO = { 58, 74, 62 }
Iga4Enkei.SHITAJI_ZAIRYO = "Grass"

-- 並びの計算（共通の器 YamaEnkei に、この表を設定として渡す）
local U = YamaEnkei.new(Iga4Enkei :: any)
Iga4Enkei.hanbunOf = U.hanbunOf
Iga4Enkei.ueOf = U.ueOf
Iga4Enkei.tenOf = U.tenOf
Iga4Enkei.karadaOf = U.karadaOf
Iga4Enkei.buhinOf = U.buhinOf
Iga4Enkei.kumu = U.kumu

return Iga4Enkei
