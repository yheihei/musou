--!strict
-- 伊賀3「甲賀の城 総攻め」（Iga3）の区画の外の地形と林の形（#370。本人 2026-12-06「伊賀3、背景の山がしょぼい。伊賀1みたいに
-- いい感じの背景にしようか」）。Roblox に依存しない。描き方と林の組み立ては伊賀1 と同じ共通の部品（Chikei.luau・Hayashi.luau）
-- で、ここはステージの違い（範囲・高さの図・材質・木の種類の決め方・印の名前）だけを持つ。プレースへ描くのは
-- 道具 tools/place/iga3_keshiki.luau。
--
-- 高さの図（x は東、z は南が +。区画の中心からのローカル座標。床の上の面が 0）
-- - 床（800 × 1000）の上には描かない。壁のすぐ外は低い丘（2〜7）
-- - 北（城の後ろ）: 甲賀の山並み。近い峰（縁から 170 前後、高さ 105〜195）・中の峰（440 前後、210〜300）・遠い峰（780 から奥、
--   280〜380）の 3 層。層の間は谷で下がり、稜線が重なって見える
-- - 南（本陣の後ろ）: 伊賀の山。近い丘（160 前後、65〜125）・中の峰（430 前後、160〜240）・遠い峰（800 から奥、230〜310）
-- - 東西: 里。壁のすぐ外に田畑（帯 3 枚）、その先に段々畑（遠景の表 Iga3Enkei.TANADA の段の高さと奥行き。いちばん上の段に
--   城下の家 Iga3Enkei.IE が載る）、その奥に里山。東は高く、西は低い（夕暮れの影）
-- - 夕暮れの影: 日は南から西へ回り、段が進むほど低い（Config の Keshiki の Iga3。HI に段ごとの日を写す）。どの段でも、地形の
--   影が外周の壁（高さ KABE）の影より先へ戦場を覆わない高さ（kageNoUe）に抑える。西は本丸の段（日の高さ約 3 度）で
--   24 + 0.053 × 西の縁からの距離まで、南は 24 + 0.7 × 南の縁からの距離まで。日の向きは見込み（Chikei.hiNoMuki）
-- - StreamingEnabled（読み込みは操作キャラから 1024 まで）なので、山は壁の近くから立ち上げる（遠い層は城の奥へ進むと
--   読み込まれる）

local Chikei = require("./Chikei")
local Hayashi = require("./Hayashi")
local Iga3Enkei = require("./Iga3Enkei")
local Iga3Komono = require("./Iga3Komono")
local ShiroChikei = require("./ShiroChikei")

local Iga3Chikei = {}

-- 2026-12-15.1: 区画の中も地形で描く（本人 2026-12-15「伊賀1の作業と同じく、伊賀2,3 を 伊賀4ぐらいのクオリティのマップに」。
-- 高さと材質は ShiroChikei.luau。下の NAKA・defOf・nakaMoriDefOf）。区画の外は、縁のすぐ外（FUCHI）を中と同じ高さの平らに
-- したほかは 2026-12-06.1 と同じ
Iga3Chikei.VERSION = "2026-12-16.1"
Iga3Chikei.STAGE = "Iga3"
-- Terrain の Attribute（塗った印。範囲は印 + Chikei.HANI）
Iga3Chikei.MARK = "Iga3KeshikiChikei"
-- 区画の中心（ワールド。配置の構成 Haichi.luau の Iga3 と同じ。検査が照らす）と大きさ
Iga3Chikei.CENTER = { x = 0, z = -8000 }
Iga3Chikei.KUKAKU = Iga3Enkei.KUKAKU
-- 描く範囲（ローカル。Chikei.CHUNK の倍数）。伊賀1（2048 × 2688）と同じくらいの広さ。南の端は伊賀2 の範囲（北の縁
-- z -5500）から 1092、北の端は伊賀4 の範囲（南の縁 z -10900）から 1428 離れる
Iga3Chikei.HANI = { minX = -960, maxX = 960, minZ = -1472, maxZ = 1408, soko = -12 }
-- 林の木の数の上限（伊賀1 の合計 475 以下）と、区画の縁から木を置かない距離
Iga3Chikei.KI_KAZU = { Sugi = 260, Matsu = 130 }
Iga3Chikei.MORI_YOYU = 20
-- 木を置く高さの上限
Iga3Chikei.KI_TAKASA_MAX = 300
-- 壁のすぐ外の道と田畑の帯（区画の縁からの距離）。田畑の帯は東西だけ
Iga3Chikei.MICHI = 6
Iga3Chikei.TA = { kara = 6, made = 66 }
-- 段ごとの日（ClockTime。Config の Keshiki の Iga3 の Hajime・Owari と DanSusumi から。検査が照らす）と緯度。
-- 6 段の門番（Monban）は奥曲輪と同じ日なので書かない
Iga3Chikei.HI = {
	{ dan = "Kaisen", clock = 12.8 },
	{ dan = "Kishu", clock = 13.305 },
	{ dan = "Kojo", clock = 14.012 },
	{ dan = "Sannomaru", clock = 14.921 },
	{ dan = "Okukuruwa", clock = 15.729 },
	{ dan = "Ninomaru", clock = 16.537 },
	{ dan = "Honmaru", clock = 17.648 },
}
Iga3Chikei.IDO = 55
-- 外周の壁の高さ（Config.Mon.Takasa。検査が照らす）、影を見る地面の高さ、影の上限から下げる余裕
Iga3Chikei.KABE = 24
Iga3Chikei.ASHI = 0.5
Iga3Chikei.KAGE_YOYU = 2

local nameraka = Hayashi.nameraka

-- 段ごとの日の水平の向き (ux, uz)・高さの傾き tan・外周の壁の影の長さ（水平）
local HI_MUKI: { { ux: number, uz: number, tan: number, kabe: number } } = {}
for _, hi in Iga3Chikei.HI do
	local sx, sy, sz = Chikei.hiNoMuki(hi.clock, Iga3Chikei.IDO)
	local suihei = math.sqrt(sx * sx + sz * sz)
	local tan = sy / suihei
	table.insert(HI_MUKI, {
		ux = sx / suihei,
		uz = sz / suihei,
		tan = tan,
		kabe = (Iga3Chikei.KABE - Iga3Chikei.ASHI) / tan,
	})
end

-- 釣り鐘の形の峰（真ん中 c、裾までの半分の幅 w）
local function mine(d: number, c: number, w: number): number
	local t = (d - c) / w
	if math.abs(t) >= 1 then
		return 0
	end
	local u = 1 - t * t
	return u * u
end

local function hanOf(): (number, number)
	return Iga3Chikei.KUKAKU.sizeX / 2, Iga3Chikei.KUKAKU.sizeZ / 2
end

-- 床の上か
function Iga3Chikei.yuka(x: number, z: number): boolean
	local hanX, hanZ = hanOf()
	return math.abs(x) <= hanX and math.abs(z) <= hanZ
end

-- 区画（床）の縁からの距離（中なら 0）
function Iga3Chikei.kyori(x: number, z: number): number
	local hanX, hanZ = hanOf()
	local dx = math.max(math.abs(x) - hanX, 0)
	local dz = math.max(math.abs(z) - hanZ, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- 区画の外の点 (x, z) の地形が、どの段の日でも、外周の壁の影より先へ戦場（床）に影を落とさない高さ。点から日と逆の向きへ
-- 戻る線が床を通る所（入る s0・出る s1）のうち、壁の影の外の最初の点（s0 + 壁の影の長さ）の高さの光の線。その点が床を
-- 出た後なら、出た所から傾き 1 で上げる（上限が急に外れて崖にならない）
function Iga3Chikei.kageNoUe(x: number, z: number): number
	local hanX, hanZ = hanOf()
	local ue = math.huge
	for _, hi in HI_MUKI do
		local s0, s1 = 0, math.huge
		local toru = true
		for _, jiku in { { x, hi.ux, hanX }, { z, hi.uz, hanZ } } do
			local p, c, han = jiku[1], jiku[2], jiku[3]
			if math.abs(c) < 1e-9 then
				if math.abs(p) > han then
					toru = false
				end
			else
				local a, b = (p - han) / c, (p + han) / c
				s0, s1 = math.max(s0, math.min(a, b)), math.min(s1, math.max(a, b))
			end
		end
		if toru and s0 <= s1 then
			local s = s0 + hi.kabe
			local sen = if s <= s1 then Iga3Chikei.ASHI + s * hi.tan else Iga3Chikei.ASHI + s1 * hi.tan + (s - s1)
			ue = math.min(ue, sen)
		end
	end
	return ue - Iga3Chikei.KAGE_YOYU
end

-- 木の上の端の高さ（足元からの、高さの目安 s の倍。杉は 0.86、松は傾きを入れて 1.11 まで。検査が組んだ木で確かめる）
Iga3Chikei.KI_UE = 1.2

-- 木 m（足元 m.y、高さの目安 m.s）の上の端が、影の上限（kageNoUe）より高いか。高い木は影を落とさない部品で組む
function Iga3Chikei.kiNoKage(m: { x: number, z: number, y: number, s: number }): boolean
	return m.y + Iga3Chikei.KI_UE * m.s > Iga3Chikei.kageNoUe(m.x, m.z)
end

-- 点のある所の種類。"Yuka"（床）・"Michi"（壁のすぐ外の道）・"Ta"（田畑。dan は帯の番号 1〜3）・"Tanada"（段々畑。dan は段。
-- 段の立ち上がりも含む）・"Yama"（山と丘）。muki は東西の里なら "W"・"E"
function Iga3Chikei.tokoroOf(x: number, z: number): (string, number, string?)
	local hanX, hanZ = hanOf()
	if math.abs(x) <= hanX and math.abs(z) <= hanZ then
		return "Yuka", 0, nil
	end
	local d = Iga3Chikei.kyori(x, z)
	if d < Iga3Chikei.MICHI then
		return "Michi", 0, nil
	end
	if math.abs(z) <= hanZ then
		local muki = if x < 0 then "W" else "E"
		local dx = math.abs(x) - hanX
		if dx >= Iga3Chikei.TA.kara and dx < Iga3Chikei.TA.made then
			local dan = math.clamp(math.floor((z + hanZ) / (2 * hanZ / 3)) + 1, 1, 3)
			return "Ta", dan, muki
		end
		for _, tanada in Iga3Enkei.TANADA do
			if tanada.muki == muki and math.abs(z - tanada.ichi) <= tanada.haba / 2 then
				local k = (dx - tanada.oku) / tanada.okuyuki
				if k >= 0 and k < tanada.dan then
					return "Tanada", math.floor(k) + 1, muki
				end
			end
		end
	end
	return "Yama", 0, nil
end

-- その z の段々畑（東西の向き muki）と、両の端で周りの高さへなじませる重み（端で 0、端から 10 の内側で 1）
local function tanadaOf(muki: string, z: number): (Iga3Enkei.Tanada?, number)
	for _, tanada in Iga3Enkei.TANADA do
		local naka = tanada.haba / 2 - math.abs(z - tanada.ichi)
		if tanada.muki == muki and naka >= 0 then
			return tanada, nameraka(0, 10, naka)
		end
	end
	return nil, 0
end

-- 北（甲賀の山並み）。dN は北の縁からの距離
local function kitaOf(x: number, dN: number): number
	local c1 = 140 + 30 * math.noise(x / 260, 1.1, 0.4)
	local a1 = 150 + 70 * math.noise(x / 190, 2.2, 0.4)
	local c2 = 440 + 45 * math.noise(x / 300, 3.3, 0.4)
	local a2 = 255 + 70 * math.noise(x / 230, 4.4, 0.4)
	local c3 = 800 + 50 * math.noise(x / 340, 5.5, 0.4)
	local a3 = 330 + 80 * math.noise(x / 270, 6.6, 0.4)
	return math.max(a1 * mine(dN, c1, 170), a2 * mine(dN, c2, 210), a3 * mine(dN, c3, 240), 0.16 * dN)
end

-- 南（伊賀の山）。dS は南の縁からの距離
local function minamiOf(x: number, dS: number): number
	local c1 = 160 + 25 * math.noise(x / 240, 7.7, 0.4)
	local a1 = 85 + 40 * math.noise(x / 180, 8.8, 0.4)
	local c2 = 430 + 40 * math.noise(x / 280, 9.9, 0.4)
	local a2 = 200 + 65 * math.noise(x / 220, 10.1, 0.4)
	local c3 = 720 + 40 * math.noise(x / 300, 16.7, 0.4)
	local a3 = 360 + 70 * math.noise(x / 260, 11.2, 0.4)
	return math.max(a1 * mine(dS, c1, 160), a2 * mine(dS, c2, 220), a3 * mine(dS, c3, 230), 0.14 * dS)
end

-- 東西の里山。dx は東西の縁からの距離、along は z
local function satoyamaOf(muki: string, along: number, dx: number): number
	if muki == "W" then
		-- 西は夕暮れの影の上限（kageNoUe）の内で起伏が残る低さ
		local a1 = 32 + 18 * math.noise(along / 170, 12.3, 0.4)
		local a2 = 52 + 18 * math.noise(along / 210, 13.4, 0.4)
		return math.max(a1 * mine(dx, 280, 160), a2 * nameraka(330, 520, dx), 0.06 * dx)
	end
	local a1 = 110 + 45 * math.noise(along / 170, 14.5, 0.4)
	local a2 = 165 + 50 * math.noise(along / 210, 15.6, 0.4)
	return math.max(a1 * mine(dx, 280, 170), a2 * nameraka(320, 520, dx), 0.14 * dx)
end

-- 地形の上面の高さ（水は無い）。床の上は 0（描かない）
function Iga3Chikei.takasa(x: number, z: number): (number, number?)
	local hanX, hanZ = hanOf()
	local tokoro, dan = Iga3Chikei.tokoroOf(x, z)
	if tokoro == "Yuka" then
		return 0, nil
	end
	if tokoro == "Michi" then
		return 1.5, nil
	end
	if tokoro == "Ta" then
		return 1.8, nil
	end
	local dx = math.abs(x) - hanX
	local d = Iga3Chikei.kyori(x, z)
	-- 壁のすぐ外の低い丘
	local h = 1.5 + 5 * nameraka(0, 50, d) + math.noise(x / 45, z / 45, 2.3) * 2.5 * nameraka(0, 30, d)
	-- 山は壁から 5〜60 離れる間で立ち上げる（壁のすぐ外は低い丘）
	local dN, dS = -z - hanZ, z - hanZ
	if dN > 0 then
		h = math.max(h, kitaOf(x, dN) * nameraka(5, 60, dN))
	end
	if dS > 0 then
		h = math.max(h, minamiOf(x, dS) * nameraka(5, 60, dS))
	end
	if dx > 0 then
		local m = if x < 0 then "W" else "E"
		h = math.max(h, satoyamaOf(m, z, dx))
	end
	-- 山肌の起伏
	h += math.noise(x / 70, z / 70, 9.1) * (1.5 + 0.03 * h)
	-- 段々畑（段の上は平ら）。奥は、いちばん上の段より下げない（家の後ろが崖にならない）。両の端は周りへなじませる
	local heitan = tokoro == "Tanada"
	if dx > 0 and math.abs(z) <= hanZ then
		local tanada, e = tanadaOf(if x < 0 then "W" else "E", z)
		if tanada and e > 0 then
			local ue = tanada.dan * tanada.takasa
			local oku = tanada.oku + tanada.dan * tanada.okuyuki
			if tokoro == "Tanada" then
				h += (dan * tanada.takasa - h) * e
			elseif dx >= oku then
				h = math.max(h, h + (ue + (dx - oku) * 0.35 - h) * e)
				heitan = heitan or dx < oku + 40
			end
		end
	end
	-- 夕暮れの影が戦場を覆わない高さまで。段々畑の段の上は平らなまま切り、ほかは上限の 6 割から上を縮めて起伏を残す
	local ue = Iga3Chikei.kageNoUe(x, z)
	if heitan or h <= ue * 0.6 then
		h = math.min(h, ue)
	else
		local a = ue * 0.6
		h = ue - (ue - a) * math.exp(-(h - a) / (ue - a))
	end
	return math.max(h, 1.5), nil
end

-- 地形の上面の材質（Chikei.IRO の表の名前。色は伊賀1 と同じ）
local TA_ZAIRYO = { "Grass", "LeafyGrass", "Ground" }
function Iga3Chikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	local tokoro, dan, muki = Iga3Chikei.tokoroOf(x, z)
	if tokoro == "Michi" then
		return "Ground"
	elseif tokoro == "Ta" then
		return TA_ZAIRYO[(dan + (if muki == "W" then 0 else 1)) % #TA_ZAIRYO + 1]
	elseif tokoro == "Tanada" then
		if katamuki > 0.9 then
			return "Ground"
		end
		return TA_ZAIRYO[(dan - 1) % #TA_ZAIRYO + 1]
	end
	if katamuki > 1.05 then
		return if math.noise(x / 40, z / 40, 31.3) > 0 then "Rock" else "Slate"
	end
	if h > 280 then
		return if math.noise(x / 60, z / 60, 33.1) > 0.15 then "Grass" else "Rock"
	end
	if katamuki > 0.7 and math.noise(x / 30, z / 30, 35.7) > 0.1 then
		return "Rock"
	end
	if math.noise(x / 45, z / 45, 37.9) < -0.2 then
		return "LeafyGrass"
	end
	return "Grass"
end

-- 足元の高さと傾き（4 離れた高さの差。地形を描くときと同じ）
function Iga3Chikei.katamuki(x: number, z: number): number
	local ax = Iga3Chikei.takasa(x + 4, z) - Iga3Chikei.takasa(x - 4, z)
	local az = Iga3Chikei.takasa(x, z + 4) - Iga3Chikei.takasa(x, z - 4)
	return math.sqrt(ax * ax + az * az) / 8
end

-- 段ごとの日で、戦場（床の上、step ごとの格子の点。足元の高さ ASHI）のうち、外周の壁の影に入る数・地形の影に入る数・
-- 地形の影だけに入る（壁の影の外の）数。日の向きは見込み（Chikei.hiNoMuki）
function Iga3Chikei.kageKazoeru(step: number): {
	{
		dan: string,
		clock: number,
		kaku: number,
		ten: number,
		kabe: number,
		chikei: number,
		dake: number,
	}
}
	local hanX, hanZ = hanOf()
	local result = {}
	for index, hi in Iga3Chikei.HI do
		local muki = HI_MUKI[index]
		local sx, sy, sz = Chikei.hiNoMuki(hi.clock, Iga3Chikei.IDO)
		local item = {
			dan = hi.dan,
			clock = hi.clock,
			kaku = math.deg(math.atan(muki.tan)),
			ten = 0,
			kabe = 0,
			chikei = 0,
			dake = 0,
		}
		for x = -hanX + step / 2, hanX, step do
			for z = -hanZ + step / 2, hanZ, step do
				item.ten += 1
				-- 日の向きへ床を出るまでの水平の距離
				local tx = if muki.ux < 0
					then (x + hanX) / -muki.ux
					elseif muki.ux > 0 then (hanX - x) / muki.ux
					else math.huge
				local tz = if muki.uz < 0
					then (z + hanZ) / -muki.uz
					elseif muki.uz > 0 then (hanZ - z) / muki.uz
					else math.huge
				local kabe = math.min(tx, tz) < muki.kabe
				local chikei = Chikei.hikage(Iga3Chikei.takasa, x, Iga3Chikei.ASHI, z, sx, sy, sz, 2600, 8) ~= nil
				if kabe then
					item.kabe += 1
				end
				if chikei then
					item.chikei += 1
					if not kabe then
						item.dake += 1
					end
				end
			end
		end
		table.insert(result, item)
	end
	return result
end

-- 見え方を数える所（区画の中心からの x・z は通常のカメラの位置。操作キャラの後ろ 12。目の高さ MIRU_TAKASA、向き yaw は北から
-- 東回りの度）。伊賀2 は区画の北の端（ワールドの z -5500 の少し内）から北
Iga3Chikei.MIRU_TAKASA = 10.24
Iga3Chikei.MIRU = {
	{ name = "HonjinKita", x = 0, z = 457, yaw = 0 },
	{ name = "ZensenKita", x = 0, z = 282, yaw = 0 },
	{ name = "OteKita", x = 0, z = 17, yaw = 0 },
	{ name = "HonmaruMinami", x = 0, z = -384, yaw = 180 },
	{ name = "NishiKuruwaNishi", x = -208, z = -30, yaw = -90 },
	{ name = "HigashiKuruwaHigashi", x = 203, z = -30, yaw = 90 },
	{ name = "Iga2Kita", x = 0, z = 2490, yaw = 0 },
}

-- 区画の中の地形の決め方（ShiroChikei.Settei）。野は、外の門の線（z 65）と堀（z 78〜104）より南。ここだけ道の障壁の岩壁を
-- 見えなくして（Stages.luau の Iga3 の michiShohekiKakusuHani。同じ帯）、低い土手と林で縁を見せる
-- 東の沢（本人 2026-12-16「東の沢の拠点の近くの水色の川っぽいのを、伊賀4クオリティでもう少しリアルにして」。Codex と相談した
-- 値）: 小物の表の流れの点（Iga3Komono.SAWA.NAGARE）に沿って、土手を割る谷を掘る。水面の幅は小物の表の HABA と同じ
-- 点ごとの幅（直線 12、曲がり 15〜17、滝つぼの近く 18）、底は -2（岸から 4 で底）、岸から 12 で元の土手へ戻す。滝つぼは滝の
-- 西の面の前に半径 8・深さ 3。通れる範囲から 2 以内は底 -0.8 の浅瀬（道を渡る 2 か所と東の沢の拠点の縁。当たりは見えない
-- 床のままで歩ける）。通れる範囲の外の岸は水際から 4 で 1.5 盛り、13 で戻す（水面を岸より低く見せる）
Iga3Chikei.NAKA = {
	no = { { minZ = 120, maxZ = 500 } },
	noHashi = 24,
	tane = 1,
	sawa = {
		ten = Iga3Komono.SAWA.NAGARE,
		kishi = Iga3Komono.SAWA.HABA / 2,
		soko = 3,
		fukasa = 2,
		hirogari = 12,
		yure = 1.5,
		asase = { kara = 2, made = 10, fukasa = 0.8 },
		tsubo = Iga3Komono.SAWA.TSUBO,
		mori = { takasa = 1.5, kara = 0.5, made = 4, modori = 13, hanare = 6 },
	},
}
-- 区画の縁のすぐ外を、中と同じ高さの平らにする幅（地形のマスは 4 なので、外の道と丘の立ち上がりが縁の内へにじまない）
Iga3Chikei.FUCHI = 5
-- 区画の中の林の木の数の上限（外の林 390 と合わせて、道具の上限 475 以下）
Iga3Chikei.NAKA_KI_KAZU = { Take = 34, Matsu = 24, Momiji = 10, Sugi = 12 }
-- 本陣から天守への見通しの線（1 番の出撃地点の近くから天守。Iga3Shiro.luau の「天守の見え方」）と、木を置かない幅
Iga3Chikei.MITOSHI = { ax = 0, az = 445, bx = 114, bz = -410, haba = 34 }

-- 区画の中の地形を決める元。kosei は Iga3Shiro.koseiOf、buhin は Iga3Shiro.buhinOf（道具が渡す。ここは城の表を読まない）
function Iga3Chikei.ctxOf(kosei: any, buhin: { any }): ShiroChikei.Ctx
	return ShiroChikei.ctxOf(kosei, buhin, Iga3Chikei.NAKA)
end

-- 共通の部品（Chikei）へ渡す形。ctx（ctxOf）を渡すと、区画の中も描く（歩く面は高さ 0 の平ら。床の Part は道具が見えなく
-- する）。渡さなければ、区画の外だけ（2026-12-06.1 と同じ）
function Iga3Chikei.defOf(ctx: ShiroChikei.Ctx?): any
	if not ctx then
		return {
			mark = Iga3Chikei.MARK,
			center = Iga3Chikei.CENTER,
			hani = Iga3Chikei.HANI,
			takasa = Iga3Chikei.takasa,
			zairyo = Iga3Chikei.zairyo,
			yuka = Iga3Chikei.yuka,
		}
	end
	local zure = ShiroChikei.MEN_ZURE
	return {
		mark = Iga3Chikei.MARK,
		center = Iga3Chikei.CENTER,
		hani = Iga3Chikei.HANI,
		takasa = function(x: number, z: number): (number, number?)
			if Iga3Chikei.yuka(x, z) then
				return ShiroChikei.takasa(ctx, x, z) - zure, nil
			end
			if Iga3Chikei.kyori(x, z) < Iga3Chikei.FUCHI then
				return -zure, nil
			end
			return Iga3Chikei.takasa(x, z)
		end,
		zairyo = function(x: number, z: number, h: number, katamuki: number, mizu: number?): string
			if Iga3Chikei.yuka(x, z) then
				return ShiroChikei.zairyo(ctx, x, z, h + zure, katamuki)
			end
			return Iga3Chikei.zairyo(x, z, h, katamuki, mizu)
		end,
		-- 区画の中も床の下から詰める
		yuka = function(_x: number, _z: number): boolean
			return false
		end,
	}
end

-- 区画の中だけを描き直すときの塊（左上のローカル座標の並び）。区画と、縁のすぐ外の平らな帯にかかる塊
function Iga3Chikei.nakaChunkListOf(): { { number } }
	local hanX, hanZ = hanOf()
	local list = {}
	for _, chunk in Chikei.chunkListOf(Iga3Chikei.HANI) do
		local x0, z0 = chunk[1], chunk[2]
		if
			x0 < hanX + Iga3Chikei.FUCHI + 4
			and x0 + Chikei.CHUNK > -hanX - Iga3Chikei.FUCHI - 4
			and z0 < hanZ + Iga3Chikei.FUCHI + 4
			and z0 + Chikei.CHUNK > -hanZ - Iga3Chikei.FUCHI - 4
		then
			table.insert(list, chunk)
		end
	end
	return list
end

-- 木の種類の決め方。北と南の山は杉が主で松が混じる、東西の里山と壁の近くの丘は松が主。升ごとの塊の濃さ（cluster）で林と
-- 草地を分け、遠いほど薄くする（見えない所に置かない）
local function erabu(x: number, z: number, d: number, roll: number): string?
	local tokoro = Iga3Chikei.tokoroOf(x, z)
	if tokoro ~= "Yama" then
		return nil
	end
	local hanX, hanZ = hanOf()
	local cluster = 0.3 + 1.5 * nameraka(-0.15, 0.3, math.noise(x / 110, z / 110, 41.3))
	local usui = 1 - 0.75 * nameraka(250, 650, d)
	local yoko = math.abs(z) <= hanZ + 60 and math.abs(x) > hanX
	if yoko then
		if roll < 0.16 * cluster * usui then
			return "Matsu"
		elseif roll < 0.22 * cluster * usui then
			return "Sugi"
		end
		return nil
	end
	-- 南（本陣の後ろ）は、北（城の後ろ。よく見る向き）より薄く
	local kita = if z < -hanZ then 1 else 0.45
	if roll < 0.3 * cluster * usui * kita then
		return "Sugi"
	elseif roll < 0.38 * cluster * usui * kita then
		return "Matsu"
	end
	return nil
end

-- 共通の部品（Hayashi.moriOf）へ渡す形
function Iga3Chikei.moriDefOf(): any
	return {
		hani = Iga3Chikei.HANI,
		kazu = Iga3Chikei.KI_KAZU,
		kyori = Iga3Chikei.kyori,
		yoyu = Iga3Chikei.MORI_YOYU,
		takasa = Iga3Chikei.takasa,
		takasaMax = Iga3Chikei.KI_TAKASA_MAX,
		jimen = function(x: number, z: number): number
			return (Iga3Chikei.takasa(x, z))
		end,
		katamuki = Iga3Chikei.katamuki,
		katamukiMax = 1.25,
		erabu = erabu,
		-- 上限まで取る順は、区画に近い順に乱数で 600 までの幅を足したもの（壁のすぐ外に寄せず、手前の斜面に散らす）
		jun = function(m: any, d: number): number
			return d + 600 * m.seed / 1e6
		end,
	}
end

-- 区画の中の林（野の帯だけ）。西の竹林の側は竹、東の沢の側は紅葉と松、真ん中は松をまばらに、区画の縁の近くは杉。
-- 本陣から天守への見通しの線の上には置かない
local function nakaErabu(x: number, z: number, _d: number, roll: number): string?
	local hanX = hanOf()
	local cluster = 0.35 + 1.3 * nameraka(-0.2, 0.3, math.noise(x / 60, z / 60, 61.9))
	if math.abs(x) > hanX - 70 then
		if roll < 0.3 * cluster then
			return "Sugi"
		end
		return if roll < 0.42 * cluster then "Matsu" else nil
	end
	if x < -110 then
		if roll < 0.5 * cluster then
			return "Take"
		end
		return if roll < 0.6 * cluster then "Matsu" else nil
	elseif x > 110 then
		if roll < 0.2 * cluster then
			return "Momiji"
		elseif roll < 0.42 * cluster then
			return "Matsu"
		end
		return if roll < 0.52 * cluster then "Take" else nil
	end
	return if roll < 0.2 * cluster then "Matsu" else nil
end

local function mitoshiNaka(x: number, z: number): boolean
	local m = Iga3Chikei.MITOSHI
	local dx, dz = m.bx - m.ax, m.bz - m.az
	local t = math.clamp(((x - m.ax) * dx + (z - m.az) * dz) / (dx * dx + dz * dz), 0, 1)
	local px, pz = m.ax + dx * t - x, m.az + dz * t - z
	return px * px + pz * pz < m.haba * m.haba
end

-- 区画の中の林を、共通の部品（Hayashi.moriOf）へ渡す形
function Iga3Chikei.nakaMoriDefOf(ctx: ShiroChikei.Ctx): any
	return ShiroChikei.moriDefOf(ctx, Iga3Chikei.NAKA_KI_KAZU, nakaErabu, mitoshiNaka)
end

return Iga3Chikei
