--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の遠景の部品の並び（#401）。持ち方は伊賀3 の遠景（Iga3Enkei.luau。#350）と同じで、区画の
-- フォルダの下の Model 1 つ（MODEL）にまとめ、Persistent で読み込む。Roblox に依存しない（組む時だけ、呼ぶ側が Roblox の
-- 型を渡す）。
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

local Iga2ShinShiro = require("./Iga2ShinShiro")
local Iga4Chikei = require("./Iga4Chikei")

local Iga4Enkei = {}

Iga4Enkei.VERSION = "2026-12-09.2"
Iga4Enkei.STAGE = "Iga4"
-- 区画のフォルダの下に置く Model の名前と、印の Attribute
Iga4Enkei.MODEL = "Enkei"
Iga4Enkei.MARK = "Iga4Enkei"
-- 部品の数の上限
Iga4Enkei.BUHIN_MAX = 92
-- 区画の大きさ（配置の構成 Haichi.luau の Iga4 の区画と同じ値。検査が照らす）
Iga4Enkei.KUKAKU = { sizeX = 1000, sizeZ = 1200 }
-- 埋める層の塊を、地形の上面からどれだけ下に埋めるか（地形は 4 のマスで描かれ、遠くでは粗い形になるので余裕を取る）
Iga4Enkei.UMERU = 16
-- 塊の足もとの地形を読む間隔
Iga4Enkei.KIZAMI = 8
-- 奥の層を、区画の縁からどれだけ離すか（低い画質の描く距離 Iga4Chikei.MIRU_KYORI.chikai より先）
Iga4Enkei.OKU_HANARE = 460

-- 層。umeru は地形の中に埋めるか。katamuki は奥へ倒す角（模様の KATAMUKI）に掛ける倍率（奥の層は小さくし、見る向きの
-- 面を立てて、頂の三角だけが手前の稜線の上に出る）。mori・iwa は森と岩の色、zairyo はその材質
export type So = "Mae" | "Naka" | "Oku"
Iga4Enkei.SO_JUN = { "Mae", "Naka", "Oku" } :: { So }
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

-- 山並みの列。gawa は区画のどの側か（N・S・E・W）、kara〜made は縁に沿った位置の範囲（N・S は x、E・W は z。区画の
-- 中心から）で、kazu 個を並べる。haba・takasa・atsusa は塊の半分の大きさ（見る向きの横・縦・奥行き。模様の OOKISA を
-- 掛ける）。埋める層は sagasu（縁からの距離の範囲）で稜線を探して置き、奥の層は縁から kyori 先に、頂を itadaki の
-- 範囲の高さに置く
export type Nami = {
	so: So,
	gawa: string,
	kara: number,
	made: number,
	kazu: number,
	haba: number,
	takasa: number,
	atsusa: number,
	sagasu: { number }?,
	kyori: number?,
	itadaki: { number }?,
}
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
} :: { Nami }

-- 塊ごとに変える模様（並びの通し番号で順に引く。乱数は使わない）。KAITEN は見る向きの面の中で回す角（度。角が上に
-- 来て、左右の斜面が KAITEN と 90 - KAITEN の傾きになる）、KATAMUKI は奥へ倒す角（度。面の向きが変わって陰が付く）、
-- YURE は向きのずれ（度）、OOKISA は大きさの倍率、ZURE は縁に沿った位置のずれ（列の間隔に掛ける）、TAKASA は奥の層の
-- 頂の高さ（itadaki の範囲の中の割合）、OKU_ZURE は奥の層の縁からの距離のずれ
Iga4Enkei.MOYO = {
	KAITEN = { 38, 57, 44, 63, 33, 51, 41, 60, 35, 54, 47 },
	KATAMUKI = { 30, -26, 36, -22, 28, -34, 24, -30 },
	YURE = { 0, 9, -7, 13, -11, 5, -4 },
	OOKISA = { 1, 0.84, 1.12, 0.9, 1.16, 0.8, 1.06, 0.94 },
	ZURE = { 0, 0.28, -0.22, 0.12, -0.3, 0.2, -0.1 },
	TAKASA = { 0.55, 1, 0.3, 0.8, 0.45, 0.95, 0.15, 0.7, 0.4, 0.85 },
	OKU_ZURE = { 0, 70, -40, 110, 30, -20, 90 },
	-- 埋める裾の 1 本ごとに、見る向きの面の中で傾ける角（度。大きさだけを使い、向きは組む時に地形から決める）
	SUSO_KATAMUKI = { 5, 4, 6, 5 },
}
-- 埋める層の頂を探す時に、縁に沿って動かす幅（列の間隔に掛ける。両側へ）
Iga4Enkei.SAGASU_YOKO = 0.2
-- 3 つに 1 つを岩の色にする
Iga4Enkei.IWA_KANKAKU = 3

-- 裾（角を上にした塊は下の角も尖るので、低い所から見ると峰の間の下に空や下の角が抜ける。その下を、縁に沿って横たえた
-- 長い塊で埋める）。縁に沿った kara〜made を kazu 本で覆い、断面は正方形を 45 度回した菱形（半分の幅 futosa の辺）。
-- 奥の層の裾は、縁から kyori 先に、上の稜を高さ ue に置く。手前の層の裾（sagasu がある行）は、縁からの距離 sagasu の
-- 範囲で稜線（縁に沿った地形の高さの平均がいちばん高い所）を探し、手前の層の塊と同じく地形の中に埋める。手前の層の裾は
-- 1 本の長い稜だと上が平らな帯に見える（#401 の PM判断 2026-12-09 17:10）ので、短く分けて隣と SUSO_KASANE だけ重ね、
-- 長さ（模様の OOKISA）と小さな傾き（SUSO_KATAMUKI の大きさ。向きは地形の高い側の端を上げる）を 1 本ごとに変えて、
-- 地形に沿って段を付ける。峰の間の谷は、手前の層の小さな峰の列（NAMI）が角で崩す。部品の大きさの上限 2048 に収める
export type Fumoto = {
	gawa: string,
	kara: number,
	made: number,
	kazu: number,
	futosa: number,
	kyori: number?,
	ue: number?,
	sagasu: { number }?,
}
Iga4Enkei.FUMOTO = {
	{ gawa = "N", kara = -2000, made = 2000, kazu = 2, kyori = 900, ue = 440, futosa = 200 },
	{ gawa = "E", kara = -1500, made = 1250, kazu = 2, kyori = 990, ue = 420, futosa = 200 },
	{ gawa = "W", kara = -1500, made = 1250, kazu = 2, kyori = 990, ue = 420, futosa = 200 },
	{ gawa = "S", kara = -1020, made = 1020, kazu = 1, kyori = 840, ue = 190, futosa = 150 },
	-- 東・西の 2 層目の峰の下（尾根から平野ごしに見ると、読み込みの外の峰の塊の下の角が浮いて見える）
	{ gawa = "E", kara = -600, made = 760, kazu = 2, futosa = 70, sagasu = { 340, 470 } },
	{ gawa = "W", kara = -600, made = 760, kazu = 2, futosa = 70, sagasu = { 340, 470 } },
} :: { Fumoto }
-- 埋める裾の 1 本の長さに足す、隣と重ねる長さ（縁に沿った間隔に掛ける。OOKISA のいちばん小さい倍率でも隙間が空かない）
Iga4Enkei.SUSO_KASANE = 0.35
-- 側ごとの、見る向きの面の向き（yaw。塊のローカルの X が縁に沿う）
Iga4Enkei.MUKI = { N = 0, S = 180, E = 90, W = -90 }

-- 下地（地形の範囲の下に敷く板）。地形の底（Iga4Chikei.HANI.soko）から上の面までの間と、厚み
Iga4Enkei.SHITAJI = { shita = 1, atsusa = 4 }
Iga4Enkei.SHITAJI_IRO = { 58, 74, 62 }
Iga4Enkei.SHITAJI_ZAIRYO = "Grass"

export type Buhin = Iga2ShinShiro.Buhin

local function round(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

local function hiku(list: { number }, n: number): number
	return list[(n - 1) % #list + 1]
end

-- 身代わりの塊（区画の中心からの x・z、中心の高さ y、大きさ sx・sy・sz、向き yaw・pitch・roll（度）、層と色の種類）
export type Karada = {
	so: So,
	gawa: string,
	iro: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	pitch: number,
	roll: number,
	-- 裾の塊か
	fumoto: boolean?,
}

-- 向きの行列（3 × 3。列がローカルの X・Y・Z の向き）。CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll) と同じ
local function kaitenOf(k: Karada): { number }
	local a, b, c = math.rad(k.yaw), math.rad(k.pitch), math.rad(k.roll)
	local ca, sa = math.cos(a), math.sin(a)
	local cb, sb = math.cos(b), math.sin(b)
	local cc, sc = math.cos(c), math.sin(c)
	return {
		ca * cc + sa * sb * sc,
		-ca * sc + sa * sb * cc,
		sa * cb,
		cb * sc,
		cb * cc,
		-sb,
		-sa * cc + ca * sb * sc,
		sa * sc + ca * sb * cc,
		ca * cb,
	}
end

-- 塊を包む軸に平行な箱の、半分の大きさ（x・y・z）
function Iga4Enkei.hanbunOf(k: Karada): (number, number, number)
	local r = kaitenOf(k)
	local ex, ey, ez = k.sx / 2, k.sy / 2, k.sz / 2
	return math.abs(r[1]) * ex + math.abs(r[2]) * ey + math.abs(r[3]) * ez,
		math.abs(r[4]) * ex + math.abs(r[5]) * ey + math.abs(r[6]) * ez,
		math.abs(r[7]) * ex + math.abs(r[8]) * ey + math.abs(r[9]) * ez
end

-- 塊 k の、水平の点 (x, z) での上の面の高さ（真上から下ろした線が塊に入る所）。塊の外は nil
function Iga4Enkei.ueOf(k: Karada, x: number, z: number): number?
	local r = kaitenOf(k)
	local dx, dz = x - k.x, z - k.z
	-- ローカルの座標での線の始まり（高さは塊の中心）と向き（真上）
	local o = { r[1] * dx + r[7] * dz, r[2] * dx + r[8] * dz, r[3] * dx + r[9] * dz }
	local d = { r[4], r[5], r[6] }
	local e = { k.sx / 2, k.sy / 2, k.sz / 2 }
	local tmin, tmax = -math.huge, math.huge
	for i = 1, 3 do
		if math.abs(d[i]) < 1e-9 then
			if math.abs(o[i]) > e[i] then
				return nil
			end
		else
			local t1, t2 = (-e[i] - o[i]) / d[i], (e[i] - o[i]) / d[i]
			tmin = math.max(tmin, math.min(t1, t2))
			tmax = math.min(tmax, math.max(t1, t2))
		end
	end
	if tmin > tmax then
		return nil
	end
	return k.y + tmax
end

-- 塊の上の面を読む水平の点。足もとの箱を KIZAMI の間隔の格子で読み、上の面の折れ目（角と辺）は KIZAMI の半分の間隔で
-- 読む（尖った頂と稜が、格子の間で地形から出ない）
function Iga4Enkei.tenOf(k: Karada): { { number } }
	local hx, _, hz = Iga4Enkei.hanbunOf(k)
	local kizami = Iga4Enkei.KIZAMI
	local list: { { number } } = {}
	local x = k.x - hx
	while x <= k.x + hx do
		local z = k.z - hz
		while z <= k.z + hz do
			table.insert(list, { x, z })
			z += kizami
		end
		x += kizami
	end
	-- 辺（12 本。ローカルの軸 i に沿い、ほかの 2 軸は ±）
	local r = kaitenOf(k)
	local e = { k.sx / 2, k.sy / 2, k.sz / 2 }
	for i = 1, 3 do
		local j, l = i % 3 + 1, (i + 1) % 3 + 1
		local kazu = math.ceil(e[i] * 2 / (kizami / 2))
		for _, sj in { -1, 1 } do
			for _, sl in { -1, 1 } do
				for step = 0, kazu do
					local p = { 0, 0, 0 }
					p[i] = -e[i] + e[i] * 2 * step / kazu
					p[j] = sj * e[j]
					p[l] = sl * e[l]
					table.insert(list, {
						k.x + r[1] * p[1] + r[2] * p[2] + r[3] * p[3],
						k.z + r[7] * p[1] + r[8] * p[2] + r[9] * p[3],
					})
				end
			end
		end
	end
	return list
end

-- 山並みの身代わりの塊の並び（列の順）。takasa は地形の高さの図（Iga4Chikei.takasa と同じ形の関数。検査が別の図を渡せる）。
-- 埋める層は、縁に沿った位置で稜線（いちばん高い所）を探して塊の真ん中を置き、塊の足もとの地形を KIZAMI の間隔で読んで、
-- どこも地形の上面より UMERU 低くなる高さまで沈める。奥の層は、縁から kyori 先に頂の高さを決めて置く
function Iga4Enkei.karadaOf(takasa: ((x: number, z: number) -> (number, number?))?): { Karada }
	local h = takasa or Iga4Chikei.takasa
	local hani = Iga4Chikei.HANI
	local hanX, hanZ = Iga4Enkei.KUKAKU.sizeX / 2, Iga4Enkei.KUKAKU.sizeZ / 2
	local kizami = Iga4Enkei.KIZAMI
	local M = Iga4Enkei.MOYO
	local list: { Karada } = {}
	-- 足もとの地形から、埋める塊の中心の高さを決める（中心の高さ 0 の時の上の面と、地形の上面の差のいちばん小さい所）
	local function umeruY(k: Karada): number
		k.y = 0
		local y = math.huge
		for _, ten in Iga4Enkei.tenOf(k) do
			local ue = Iga4Enkei.ueOf(k, ten[1], ten[2])
			if ue then
				y = math.min(y, h(ten[1], ten[2]) - Iga4Enkei.UMERU - ue)
			end
		end
		return round(y)
	end
	local n = 0
	for _, nami in Iga4Enkei.NAMI do
		local aida = if nami.kazu > 1 then (nami.made - nami.kara) / (nami.kazu - 1) else 0
		local tate = nami.gawa == "N" or nami.gawa == "S"
		for i = 1, nami.kazu do
			n += 1
			local f = hiku(M.OOKISA, n)
			local k: Karada = {
				so = nami.so,
				gawa = nami.gawa,
				iro = if n % Iga4Enkei.IWA_KANKAKU == 0 then "iwa" else "mori",
				x = 0,
				y = 0,
				z = 0,
				sx = round(nami.haba * 2 * f),
				sy = round(nami.takasa * 2 * f),
				sz = round(nami.atsusa * 2 * f),
				yaw = Iga4Enkei.MUKI[nami.gawa] + hiku(M.YURE, n),
				pitch = round(hiku(M.KATAMUKI, n) * Iga4Enkei.SO[nami.so].katamuki),
				roll = hiku(M.KAITEN, n),
			}
			local ichi = nami.kara + (i - 1 + hiku(M.ZURE, n)) * aida
			local hx, hy, hz = Iga4Enkei.hanbunOf(k)
			-- 縁からの距離 d の点（縁に沿った位置は ichi + yoko）
			local function tenOf(d: number, yoko: number?): (number, number)
				local e = ichi + (yoko or 0)
				if nami.gawa == "N" then
					return e, -hanZ - d
				elseif nami.gawa == "S" then
					return e, hanZ + d
				elseif nami.gawa == "W" then
					return -hanX - d, e
				end
				return hanX + d, e
			end
			if Iga4Enkei.SO[nami.so].umeru then
				-- 稜線の上の頂を探す（塊が区画にかからない所から。縁に沿っても、列の間隔の SAGASU_YOKO の割合まで動かす）。
				-- 塊の頂を地形の頂に合わせると、斜面が鞍部へ下りて、塊が深く沈まない
				local sagasu = nami.sagasu :: { number }
				local d0 = math.max(sagasu[1], (if tate then hz else hx) + 4)
				local haba = math.floor(aida * Iga4Enkei.SAGASU_YOKO / 8) * 8
				local cx, cz = tenOf(d0)
				local itadaki = -math.huge
				for yoko = -haba, haba, 8 do
					local d = d0
					while d <= sagasu[2] do
						local x, z = tenOf(d, yoko)
						local t = h(x, z)
						if t > itadaki then
							itadaki, cx, cz = t, x, z
						end
						d += 8
					end
				end
				-- 塊を地形の範囲の中に収める
				cx = math.clamp(cx, hani.minX + hx + kizami, hani.maxX - hx - kizami)
				cz = math.clamp(cz, hani.minZ + hz + kizami, hani.maxZ - hz - kizami)
				k.x, k.z = round(cx), round(cz)
				k.y = umeruY(k)
			else
				local itadaki = nami.itadaki :: { number }
				local cx, cz = tenOf((nami.kyori :: number) + hiku(M.OKU_ZURE, n))
				k.x, k.z = round(cx), round(cz)
				k.y = round(itadaki[1] + (itadaki[2] - itadaki[1]) * hiku(M.TAKASA, n) - hy)
			end
			table.insert(list, k)
		end
	end
	-- 裾
	local suso = 0
	for _, fumoto in Iga4Enkei.FUMOTO do
		local nagasa = (fumoto.made - fumoto.kara) / fumoto.kazu
		local tate = fumoto.gawa == "N" or fumoto.gawa == "S"
		local fugo = if fumoto.gawa == "N" or fumoto.gawa == "W" then -1 else 1
		-- 縁から d、縁に沿った位置 ichi の点
		local function tenOf(d: number, ichi: number): (number, number)
			if tate then
				return ichi, fugo * (hanZ + d)
			end
			return fugo * (hanX + d), ichi
		end
		local umeruKa = fumoto.sagasu ~= nil
		for i = 1, fumoto.kazu do
			local ichi = fumoto.kara + (i - 0.5) * nagasa
			local d = fumoto.kyori or 0
			if fumoto.sagasu then
				-- 縁に沿った地形の高さの平均がいちばん高い距離
				local best = -math.huge
				local dd = fumoto.sagasu[1]
				while dd <= fumoto.sagasu[2] do
					local wa, kazu = 0, 0
					local yoko = fumoto.kara + (i - 1) * nagasa
					while yoko <= fumoto.kara + i * nagasa do
						local x, z = tenOf(dd, yoko)
						wa += h(x, z)
						kazu += 1
						yoko += 32
					end
					if wa / kazu > best then
						best, d = wa / kazu, dd
					end
					dd += 8
				end
			end
			local x, z = tenOf(d, ichi)
			-- 埋める裾は、長さと傾きを 1 本ごとに変える
			local sx, roll = nagasa, 0
			if umeruKa then
				suso += 1
				sx = nagasa * (1 + Iga4Enkei.SUSO_KASANE) * hiku(M.OOKISA, suso)
				roll = hiku(M.SUSO_KATAMUKI, suso)
			end
			local k: Karada = {
				so = if umeruKa then "Mae" else "Oku",
				gawa = fumoto.gawa,
				iro = "mori",
				x = round(x),
				y = 0,
				z = round(z),
				sx = round(sx),
				sy = fumoto.futosa * 2,
				sz = fumoto.futosa * 2,
				yaw = Iga4Enkei.MUKI[fumoto.gawa],
				pitch = 45,
				roll = roll,
				fumoto = true,
			}
			if umeruKa then
				-- 傾けた塊を地形の範囲の中に収める。傾ける向きは、沈みが浅いほう（地形の高い側の端を上げる）
				local hx, _, hz = Iga4Enkei.hanbunOf(k)
				k.x = round(math.clamp(k.x, hani.minX + hx + kizami, hani.maxX - hx - kizami))
				k.z = round(math.clamp(k.z, hani.minZ + hz + kizami, hani.maxZ - hz - kizami))
				local ue = umeruY(k)
				k.roll = -roll
				local gyaku = umeruY(k)
				if gyaku > ue then
					k.y = gyaku
				else
					k.roll, k.y = roll, ue
				end
			else
				k.y = round((fumoto.ue :: number) - fumoto.futosa * math.sqrt(2))
			end
			table.insert(list, k)
		end
	end
	return list
end

-- 部品の並びを組む（Roblox に依存しない。位置は区画の中心からの x・z と、床の上の面からの高さ y）。takasa は地形の高さの図
-- （省くと Iga4Chikei.takasa。地形を段の倍率を変えて描く時は、道具がその図を渡す）
function Iga4Enkei.buhinOf(takasa: ((x: number, z: number) -> (number, number?))?): { Buhin }
	local list: { Buhin } = {}
	local kazu: { [string]: number } = {}
	local function oku(name: string, buhin: Buhin)
		local n = (kazu[name] or 0) + 1
		kazu[name] = n
		buhin.name = if n > 1 then `{name}{n}` else name
		table.insert(list, buhin)
	end

	-- 山並みの身代わり（名前は Yama + 層 + 側）
	for _, k in Iga4Enkei.karadaOf(takasa) do
		local so = Iga4Enkei.SO[k.so]
		oku(if k.fumoto then `Fumoto{k.gawa}` else `Yama{k.so}{k.gawa}`, {
			group = Iga4Enkei.MODEL,
			name = "",
			x = k.x,
			y = k.y,
			z = k.z,
			sx = k.sx,
			sy = k.sy,
			sz = k.sz,
			yaw = k.yaw,
			pitch = k.pitch,
			roll = k.roll,
			color = so[k.iro],
			material = so.zairyo[k.iro],
		})
	end

	-- 下地。区画のまわりの地形の範囲を、北・南（東西に 2 枚ずつ。部品の大きさの上限 2048 に収める）と東・西の帯で覆う
	local hani = Iga4Chikei.HANI
	local hanX, hanZ = Iga4Enkei.KUKAKU.sizeX / 2, Iga4Enkei.KUKAKU.sizeZ / 2
	local s = Iga4Enkei.SHITAJI
	local y = hani.soko - s.shita - s.atsusa / 2
	local function ita(name: string, x0: number, x1: number, z0: number, z1: number)
		oku(name, {
			group = Iga4Enkei.MODEL,
			name = "",
			x = round((x0 + x1) / 2),
			y = round(y),
			z = round((z0 + z1) / 2),
			sx = round(x1 - x0),
			sy = s.atsusa,
			sz = round(z1 - z0),
			yaw = 0,
			color = Iga4Enkei.SHITAJI_IRO,
			material = Iga4Enkei.SHITAJI_ZAIRYO,
		})
	end
	ita("ShitajiN", hani.minX, 0, hani.minZ, -hanZ)
	ita("ShitajiN", 0, hani.maxX, hani.minZ, -hanZ)
	ita("ShitajiS", hani.minX, 0, hanZ, hani.maxZ)
	ita("ShitajiS", 0, hani.maxX, hanZ, hani.maxZ)
	ita("ShitajiW", hani.minX, -hanX, -hanZ, hanZ)
	ita("ShitajiE", hanX, hani.maxX, -hanZ, hanZ)
	return list
end

-- Roblox の型（呼ぶ側が渡す）
export type Api = { Instance: any, Vector3: any, CFrame: any, Color3: any, Enum: any }

-- 遠景を親なしの Model で組む（口は Iga3Enkei.kumu と同じ）。chushin は区画の中心（ワールド）、streaming は読み込み方
-- （"Persistent"・"LevelOfDetail"・"Atomic"。山並みの身代わりは読み込みの外から見せる物なので、Persistent で置く）。
-- 部品の数も返す。どの部品も見た目だけで、影を落とさない。向きは Iga2ShinShiroKumitate と同じ
-- CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)。takasa は地形の高さの図（省くと Iga4Chikei.takasa）
function Iga4Enkei.kumu(
	api: Api,
	chushin: { x: number, z: number },
	streaming: string,
	takasa: ((x: number, z: number) -> (number, number?))?
): (any, number)
	local Enum = api.Enum
	local model = api.Instance.new("Model")
	model.Name = Iga4Enkei.MODEL
	model:SetAttribute(Iga4Enkei.MARK, Iga4Enkei.VERSION)
	model:SetAttribute("Streaming", streaming)
	model.ModelStreamingMode = if streaming == "Persistent"
		then Enum.ModelStreamingMode.Persistent
		else Enum.ModelStreamingMode.Atomic
	if streaming == "LevelOfDetail" then
		model.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
	end
	local kazu = 0
	for _, buhin in Iga4Enkei.buhinOf(takasa) do
		local part = api.Instance.new("Part")
		part.Name = buhin.name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Size = api.Vector3.new(buhin.sx, buhin.sy, buhin.sz)
		part.CFrame = api.CFrame.new(chushin.x + buhin.x, buhin.y, chushin.z + buhin.z)
			* api.CFrame.Angles(0, math.rad(buhin.yaw), 0)
			* api.CFrame.Angles(math.rad(buhin.pitch or 0), 0, math.rad(buhin.roll or 0))
		part.Color = api.Color3.fromRGB(buhin.color[1], buhin.color[2], buhin.color[3])
		part.Material = (Enum.Material :: any)[buhin.material]
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		kazu += 1
	end
	model:SetAttribute("Kazu", kazu)
	return model, kazu
end

return Iga4Enkei
