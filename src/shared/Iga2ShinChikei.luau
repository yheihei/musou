--!strict
-- 伊賀2「伊賀の城 炎上」（Iga2Shin）の地形と林の形（本人 2026-12-15「伊賀1の作業と同じく、伊賀2,3 を 伊賀4ぐらいの
-- クオリティのマップに。見た目の話」）。Roblox に依存しない。描き方と林の組み立ては伊賀1・伊賀3 と同じ共通の部品
-- （Chikei.luau・Hayashi.luau）、区画の中の地面は伊賀3 と同じ ShiroChikei.luau で、ここはステージの違い（範囲・高さの図・
-- 材質・木の種類の決め方・印の名前）だけを持つ。プレースへ描くのは道具 tools/place/iga2shin_keshiki.luau。
--
-- 高さの図（x は東、z は南が +。区画の中心からのローカル座標。床の上の面が 0）
-- - 区画（800 × 2000）の中: 歩く面は高さ 0 の平ら。城の外の野（一の門より南と、本丸の北の脱出路）は、通れる範囲の外に
--   土手と林。城の中は石畳・砂・土（ShiroChikei.luau）
-- - 東西: 夜の山。壁のすぐ外は低い丘、近い尾根（縁から 150 前後、高さ 105〜195）と奥の尾根（390 前後、180〜300）。
--   北の端へ向けて低くする（地形の範囲が北の壁のすぐ外で終わるので、尾根を崖で切らない）
-- - 南（ハヤテの陣の後ろ）: 近い丘（170 前後、80〜140）と奥の峰（440 前後、170〜270）
-- - 北: 壁の外 24 まで（伊賀3 の地形の南の端から 1024 以上離す。ADR 0006）。低い丘だけで、空が抜ける
-- - 東は伊賀1 の地形（x 1976 から）と 1024 以上離すため、縁から 496 まで

local Hayashi = require("./Hayashi")
local ShiroChikei = require("./ShiroChikei")

local Iga2ShinChikei = {}

Iga2ShinChikei.VERSION = "2026-12-15.1"
Iga2ShinChikei.STAGE = "Iga2Shin"
-- Terrain の Attribute（塗った印。範囲は印 + Chikei.HANI）
Iga2ShinChikei.MARK = "Iga2ShinKeshikiChikei"
-- 区画の中心（ワールド。配置の構成 Haichi.luau の Iga2Shin と同じ。道具が照らす）と大きさ
Iga2ShinChikei.CENTER = { x = 0, z = -4500 }
Iga2ShinChikei.KUKAKU = { sizeX = 800, sizeZ = 2000 }
-- 描く範囲（ローカル。Chikei.CHUNK の倍数）。北の端（ワールド z -5524）は伊賀3 の地形の南の端（z -6592）から 1068、
-- 東の端（x 896）は伊賀1 の地形の西の端（x 1976）から 1080
Iga2ShinChikei.HANI = { minX = -960, maxX = 896, minZ = -1024, maxZ = 1792, soko = -12 }
-- 区画の外の林の木の数の上限と、区画の縁から木を置かない距離、木を置く高さの上限
Iga2ShinChikei.KI_KAZU = { Sugi = 280, Matsu = 100 }
Iga2ShinChikei.MORI_YOYU = 20
Iga2ShinChikei.KI_TAKASA_MAX = 260
-- 区画の中の地形の決め方（ShiroChikei.Settei）。野は、一の門（z 440）より南と、本丸の曲輪の北の端（z -468）より北の脱出路。
-- ここだけ道の障壁の岩壁を見えなくする（Stages.luau の Iga2Shin の michiShohekiKakusuHani。同じ帯）
Iga2ShinChikei.NAKA = { no = { { minZ = 446, maxZ = 1000 }, { minZ = -1000, maxZ = -474 } }, noHashi = 24, tane = 2 }
-- 区画の縁のすぐ外を、中と同じ高さの平らにする幅（地形のマスは 4 なので、外の丘の立ち上がりが縁の内へにじまない）
Iga2ShinChikei.FUCHI = 5
-- 区画の中の林の木の数の上限
Iga2ShinChikei.NAKA_KI_KAZU = { Sugi = 34, Matsu = 30, Take = 22 }
-- 道の見通し（ハヤテの陣から一の門と燃える城）の線の上に木を置かない幅（x の絶対値）
Iga2ShinChikei.MITOSHI_HABA = 44

local nameraka = Hayashi.nameraka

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
	return Iga2ShinChikei.KUKAKU.sizeX / 2, Iga2ShinChikei.KUKAKU.sizeZ / 2
end

-- 床の上か
function Iga2ShinChikei.yuka(x: number, z: number): boolean
	local hanX, hanZ = hanOf()
	return math.abs(x) <= hanX and math.abs(z) <= hanZ
end

-- 区画（床）の縁からの距離（中なら 0）
function Iga2ShinChikei.kyori(x: number, z: number): number
	local hanX, hanZ = hanOf()
	local dx = math.max(math.abs(x) - hanX, 0)
	local dz = math.max(math.abs(z) - hanZ, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- 東西の尾根。dx は東西の縁からの距離、along は z
local function yokoOf(higashi: boolean, along: number, dx: number): number
	local k = if higashi then 20.3 else 0
	local c1 = 150 + 30 * math.noise(along / 260, 1.1 + k, 0.7)
	local a1 = 150 + 45 * math.noise(along / 190, 2.2 + k, 0.7)
	local c2 = (if higashi then 365 else 400) + 35 * math.noise(along / 300, 3.3 + k, 0.7)
	local a2 = 240 + 60 * math.noise(along / 230, 4.4 + k, 0.7)
	return math.max(a1 * mine(dx, c1, 150), a2 * mine(dx, c2, 190), 0.16 * dx)
end

-- 南の山。dS は南の縁からの距離
local function minamiOf(x: number, dS: number): number
	local c1 = 170 + 25 * math.noise(x / 240, 7.7, 0.7)
	local a1 = 110 + 30 * math.noise(x / 180, 8.8, 0.7)
	local c2 = 440 + 40 * math.noise(x / 280, 9.9, 0.7)
	local a2 = 220 + 50 * math.noise(x / 220, 10.1, 0.7)
	return math.max(a1 * mine(dS, c1, 170), a2 * mine(dS, c2, 220), 0.14 * dS)
end

-- 区画の外の地形の上面の高さ（水は無い）。床の上は 0
function Iga2ShinChikei.takasa(x: number, z: number): (number, number?)
	local hanX, hanZ = hanOf()
	if Iga2ShinChikei.yuka(x, z) then
		return 0, nil
	end
	local d = Iga2ShinChikei.kyori(x, z)
	-- 壁のすぐ外の低い丘
	local h = 1.5 + 5 * nameraka(0, 50, d) + math.noise(x / 45, z / 45, 2.9) * 2.5 * nameraka(0, 30, d)
	local dx, dS = math.abs(x) - hanX, z - hanZ
	if dx > 0 then
		-- 尾根は壁から 5〜60 離れる間で立ち上げ、北の端へ向けて低くする
		local kita = nameraka(Iga2ShinChikei.HANI.minZ, -hanZ + 300, z)
		h = math.max(h, yokoOf(x > 0, z, dx) * nameraka(5, 60, dx) * kita)
	end
	if dS > 0 then
		h = math.max(h, minamiOf(x, dS) * nameraka(5, 60, dS))
	end
	-- 山肌の起伏
	h += math.noise(x / 70, z / 70, 9.7) * (1.5 + 0.03 * h)
	return math.max(h, 1.5), nil
end

-- 区画の外の地形の上面の材質（Chikei.IRO の表の名前）
function Iga2ShinChikei.zairyo(x: number, z: number, h: number, katamuki: number, _mizu: number?): string
	if Iga2ShinChikei.kyori(x, z) < 6 then
		return "Ground"
	end
	if katamuki > 1.05 then
		return if math.noise(x / 40, z / 40, 31.9) > 0 then "Rock" else "Slate"
	end
	if h > 230 then
		return if math.noise(x / 60, z / 60, 33.7) > 0.15 then "Grass" else "Rock"
	end
	if katamuki > 0.7 and math.noise(x / 30, z / 30, 35.1) > 0.1 then
		return "Rock"
	end
	if math.noise(x / 45, z / 45, 37.3) < -0.1 then
		return "LeafyGrass"
	end
	return "Grass"
end

-- 足元の高さと傾き（4 離れた高さの差。地形を描くときと同じ）
function Iga2ShinChikei.katamuki(x: number, z: number): number
	local ax = Iga2ShinChikei.takasa(x + 4, z) - Iga2ShinChikei.takasa(x - 4, z)
	local az = Iga2ShinChikei.takasa(x, z + 4) - Iga2ShinChikei.takasa(x, z - 4)
	return math.sqrt(ax * ax + az * az) / 8
end

-- 区画の中の地形を決める元。kosei は Iga2ShinShiro.koseiOf、buhin は Iga2ShinShiro.buhinOf（道具が渡す）
function Iga2ShinChikei.ctxOf(kosei: any, buhin: { any }): ShiroChikei.Ctx
	return ShiroChikei.ctxOf(kosei, buhin, Iga2ShinChikei.NAKA)
end

-- 共通の部品（Chikei）へ渡す形。区画の中も描く（歩く面は高さ 0 の平ら。床の Part は道具が見えなくする）
function Iga2ShinChikei.defOf(ctx: ShiroChikei.Ctx): any
	local zure = ShiroChikei.MEN_ZURE
	return {
		mark = Iga2ShinChikei.MARK,
		center = Iga2ShinChikei.CENTER,
		hani = Iga2ShinChikei.HANI,
		takasa = function(x: number, z: number): (number, number?)
			if Iga2ShinChikei.yuka(x, z) then
				return ShiroChikei.takasa(ctx, x, z) - zure, nil
			end
			if Iga2ShinChikei.kyori(x, z) < Iga2ShinChikei.FUCHI then
				return -zure, nil
			end
			return Iga2ShinChikei.takasa(x, z)
		end,
		zairyo = function(x: number, z: number, h: number, katamuki: number, mizu: number?): string
			if Iga2ShinChikei.yuka(x, z) then
				return ShiroChikei.zairyo(ctx, x, z, h + zure, katamuki)
			end
			return Iga2ShinChikei.zairyo(x, z, h, katamuki, mizu)
		end,
		-- 区画の中も床の下から詰める
		yuka = function(_x: number, _z: number): boolean
			return false
		end,
	}
end

-- 区画の外の木の種類の決め方。杉が主で松が混じる。升ごとの塊の濃さで林と草地を分け、遠いほど薄くする。南（陣の後ろ）は薄く
local function erabu(x: number, z: number, d: number, roll: number): string?
	local _hanX, hanZ = hanOf()
	local cluster = 0.3 + 1.5 * nameraka(-0.15, 0.3, math.noise(x / 110, z / 110, 41.9))
	local usui = 1 - 0.8 * nameraka(200, 520, d)
	local minami = if z > hanZ then 0.4 else 1
	if roll < 0.3 * cluster * usui * minami then
		return "Sugi"
	elseif roll < 0.4 * cluster * usui * minami then
		return "Matsu"
	end
	return nil
end

-- 共通の部品（Hayashi.moriOf）へ渡す形
function Iga2ShinChikei.moriDefOf(): any
	return {
		hani = Iga2ShinChikei.HANI,
		kazu = Iga2ShinChikei.KI_KAZU,
		kyori = Iga2ShinChikei.kyori,
		yoyu = Iga2ShinChikei.MORI_YOYU,
		takasa = Iga2ShinChikei.takasa,
		takasaMax = Iga2ShinChikei.KI_TAKASA_MAX,
		jimen = function(x: number, z: number): number
			return (Iga2ShinChikei.takasa(x, z))
		end,
		katamuki = Iga2ShinChikei.katamuki,
		katamukiMax = 1.25,
		erabu = erabu,
		-- 上限まで取る順は、区画に近い順に乱数で 500 までの幅を足したもの（壁のすぐ外に寄せず、手前の斜面に散らす）
		jun = function(m: any, d: number): number
			return d + 500 * m.seed / 1e6
		end,
	}
end

-- 区画の中の林（野の帯だけ）。南の野は西に竹・東に松、北の脱出路は杉が主で松が混じる。区画の縁の近くは杉
local function nakaErabu(x: number, z: number, _d: number, roll: number): string?
	local hanX = hanOf()
	local cluster = 0.35 + 1.3 * nameraka(-0.2, 0.3, math.noise(x / 60, z / 60, 63.1))
	if z < 0 then
		if roll < 0.34 * cluster then
			return "Sugi"
		end
		return if roll < 0.46 * cluster then "Matsu" else nil
	end
	if math.abs(x) > hanX - 70 then
		return if roll < 0.3 * cluster then "Sugi" else nil
	end
	if x < -90 then
		if roll < 0.4 * cluster then
			return "Take"
		end
		return if roll < 0.5 * cluster then "Matsu" else nil
	end
	return if roll < 0.3 * cluster then "Matsu" else nil
end

-- ハヤテの陣から北への見通しの線（道の真上）
local function mitoshiNaka(x: number, z: number): boolean
	return z > 0 and math.abs(x) < Iga2ShinChikei.MITOSHI_HABA
end

-- 区画の中の林を、共通の部品（Hayashi.moriOf）へ渡す形
function Iga2ShinChikei.nakaMoriDefOf(ctx: ShiroChikei.Ctx): any
	return ShiroChikei.moriDefOf(ctx, Iga2ShinChikei.NAKA_KI_KAZU, nakaErabu, mitoshiNaka)
end

return Iga2ShinChikei
