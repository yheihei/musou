--!strict
-- 伊賀第1ステージの景色（地形・林・建物・小物・火と煙）を、プレースの Workspace.Stages.Iga1.Keshiki と Terrain に置く道具。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（iga1_keshiki.spec.luau）からも読む。
-- 戦の筋（docs/story/iga-1.md）: 夜明け前、北の峠を越えた風魔が伊賀の里の入口へ攻め入る。峠のふもとはすでに落ちて燃えている。
--
-- 使い方
-- - 編集中のプレースに置くとき: Studio の execute_luau（Edit）かコマンドバーで流す。Team Create のプレースでは、置いた物は
--   そのままクラウドの保存に乗る。置き終えるまで数分かかるので、流した後は Workspace.Stages.Iga1.Keshiki の Attribute の
--   Iga1KeshikiJotai が「済」になるまで待つ（途中は「n/全体」）
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで流す（止めれば消える）
--
-- 置くもの（座標は iga1_kari.luau と同じ。X は区画の中心 x 3000 から東、Z はワールドの Z のまま。北は -Z）
-- - 地形（Terrain）: 道の障壁の通れる範囲（MichiShoheki.build。サーバーと同じ目印から作る）と大火計地域の縁から
--   CHIKEI_YOYU より外だけに、高さの図で丘・西の崖・東の川・北の峠の山・南の里の平地と丘を描く。範囲の近くは低く、遠いほど高い
-- - 景色（Keshiki の下）: 林（杉・松・紅葉・竹）、拠点の陣幕・篝火・兵糧・櫓、本陣の紋入りの陣幕と幟と陣太鼓、道の幟・灯籠・矢、
--   伊賀の本陣の前の鳥居、中の丘の祠、南の里の家と五重塔、峠のふもとの燃える櫓と家、北の風魔の陣と篝火と松明の列、霧と煙
-- - スクリプトは入れない（火・煙・霧は ParticleEmitter、明かりは PointLight）。部品は当たり判定・接触・空間クエリを切る
-- - 拠点の陣幕・幟・櫓の旗の布はタグ KyotenIro と Attribute の Kyoten（拠点 ID）を付け、出撃している間はサーバーが今の所属の
--   軍の色に塗る。本陣の陣幕と幟、北の陣の旗は軍の紋（伊賀・風魔の紋の画像。MON。ID は src/shared/Kamon.luau）で、色は変えない。
--   拠点の布は紋の面（名前が Kamon.MEN の Decal）を持たないので、拠点を取っても色だけが替わる（紋の板は印の無い別の部品）
-- - 拠点の範囲の中に、上面が床から ±0.5 の平らな部品を置かない（KyotenService が拠点の範囲の板を敷く高さを読み違えないように）
-- - 1 つの物（木・灯籠・櫓など）を 1 つの Model にまとめ、ModelStreamingMode を Atomic にする（遠くで欠けて見えないように）
--
-- 失敗しても前の状態を失わない進め方
-- 1. 何も変えずに確かめる: プレース ID、編集中か（テストプレイ中は TAMESHI のときだけ）、区画・床・目印、前に置いた物の印、
--    地形がこの道具の描いた分だけか（Terrain の Attribute の Iga1KeshikiChikei。無いのに地形があれば止まる）
-- 2. 新しい物を区画の外（親なし）で組む
-- 3. 前に置いた Keshiki を ServerStorage.Iga1KeshikiHokan へ移し（消さない）、新しい物を置く。地形は描く範囲を空にしてから描く
-- - MODE を "check" にすると 1 と 2 だけをして何も変えない
-- - MODE を "remove" にすると、Keshiki を ServerStorage.Iga1KeshikiHokan へ移し、この道具が描いた範囲の地形を消す
-- - MODE を "chikei" にすると、地形だけを描き直す（景色の物はそのまま）
-- - MODE を "buhin" にすると、景色の物だけを置き直す（地形はそのまま）
-- - 床（Floor）・目印（Mejirushi）・仮版の装飾（KariSenjo）・ほかの区画とロビーには触れない

-- 流す人が変える値
local MODE: "place" | "check" | "remove" | "chikei" | "buhin" = "place"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local Enum = if roblox then roblox.Enum else Enum

local MichiShoheki = if roblox
	then (require :: any)("../../src/shared/MichiShoheki")
	else (require :: any)((game :: any):GetService("ReplicatedStorage").Shared.MichiShoheki)

local Config = if roblox
	then (require :: any)("../../src/shared/Config")
	else (require :: any)((game :: any):GetService("ReplicatedStorage").Shared.Config)

local Kamon = if roblox
	then (require :: any)("../../src/shared/Kamon")
	else (require :: any)((game :: any):GetService("ReplicatedStorage").Shared.Kamon)

local Iga1Keshiki = {}

Iga1Keshiki.PLACE_ID = 115094692564083
Iga1Keshiki.VERSION = "2026-11-07.1"

local KUKAKU = "Iga1"
local FOLDER = "Keshiki"
local MARK = "Iga1Keshiki"
local KAI = "Iga1KeshikiKai"
local KAZU = "Iga1KeshikiKazu"
local JOTAI = "Iga1KeshikiJotai"
local HOKAN = "Iga1KeshikiHokan"
local CHIKEI_MARK = "Iga1KeshikiChikei"
local IRO_TAG = "KyotenIro"
local CENTER_X = 3000

-- 軍の紋（伊賀は手裏剣、風魔は風の巴。fal で作った白い紋を Roblox に上げた画像）。画像の ID は、クランの紋の共通の表
-- （src/shared/Kamon.luau。#351）から引く
local MON = { Iga = Kamon.gazoOf("Iga"), Fuma = Kamon.gazoOf("Fuma") }
Iga1Keshiki.MON = MON
-- Roblox の「わらの帽子」のメッシュ。円錐の笠として、杉の葉・灯籠と櫓と五重塔の屋根に使う
local KASA_MESH = "rbxassetid://1033714"
-- 景色の音（Pro Sound Effects。Sounds.luau の効果音と同じ提供元）。燃える櫓と家・北の陣の火と、東の川の流れ
local OTO = {
	Hi = "rbxassetid://9112907085", -- Wind Whipped Fire 3 (SFX)
	Kawa = "rbxassetid://9118752981", -- Rushing Stream 2 (SFX)
}

-- 地形を描く範囲（区画の中心からのローカル座標。4 の倍数で、CHUNK で割り切れる）と、床より下へ描く深さ
local CHIKEI = { minX = -1024, maxX = 1024, minZ = -1472, maxZ = 1216, soko = -12 }
local CHUNK = 64
-- 通れる範囲・大火計地域の縁から、地形を描かない距離（壁の厚み 4 と、壁を置く高さを探す光線の余裕）
local CHIKEI_YOYU = 14
-- 地形の高さを通れる範囲からの距離で決めるときの、距離の上限（これより遠い所は同じに扱う）
local KYORI_MAX = 230
local KYORI_GRID = 32
-- 東の川。幅の半分と、水面の高さ（床の上）
local KAWA_HABA = 24
local MIZU_Y = 2.4
-- 木の幹を置く、通れる範囲からの最小の距離（枝が壁にかからない）
local MORI_YOYU = 24
-- 林の木の数の上限（スマホの重さを見て決めた仮の値）
local KI_KAZU = { Sugi = 260, Matsu = 100, Momiji = 55, Take = 60 }

-- 色（RGB）
local IRO = {
	Mikatagun = { 60, 130, 230 },
	Tekigun = { 220, 60, 50 },
	Iga = { 36, 40, 60 },
	Fuma = { 92, 44, 110 },
	Shiro = { 232, 228, 218 },
	Shu = { 196, 58, 36 },
	Kuro = { 34, 30, 30 },
	Ki = { 66, 48, 34 },
	KiKoge = { 30, 24, 20 },
	Wara = { 124, 102, 64 },
	Ishi = { 148, 146, 138 },
	Hi = { 255, 150, 70 },
	Akari = { 255, 190, 120 },
	Kabe = { 206, 194, 170 },
	Kawara = { 58, 56, 60 },
	Tawara = { 190, 160, 100 },
	Sugi = { { 58, 86, 56 }, { 52, 78, 54 }, { 64, 92, 58 } },
	Matsu = { { 60, 90, 56 }, { 68, 98, 60 } },
	Momiji = { { 176, 52, 34 }, { 204, 96, 40 }, { 150, 38, 30 }, { 214, 140, 52 } },
	Take = { { 128, 150, 74 }, { 112, 136, 66 } },
	TakeHa = { 98, 132, 62 },
}

type Point = { x: number, z: number }
type Rect = { x: number, z: number, ux: number, uz: number, hu: number, hv: number }
type Kyoten = { id: string, x: number, z: number, size: number, honjin: boolean, iga: boolean }
type Route = { a: string, b: string, points: { Point } }
type Yuka = { halfX: number, minZ: number, maxZ: number }

export type Ctx = {
	hani: any,
	rects: { Rect },
	grid: { [number]: { [number]: { number } } },
	kyoten: { Kyoten },
	kyotenById: { [string]: Kyoten },
	kyotenRect: { [string]: Rect },
	routes: { Route },
	kabe: { any },
	shikakuRef: { [string]: string },
	sebame: { Point },
	ashiba: { Rect },
	daikakei: { Rect },
	yuka: Yuka,
}

-- 置く物 1 つ。x・z はローカル座標、y は足元の高さ、yaw は前の向き（ラジアン。+X から +Z へ回る向き）、s は大きさ
export type Mono = {
	kind: string,
	x: number,
	z: number,
	y: number,
	yaw: number,
	s: number,
	seed: number,
	kyoten: string?,
	iga: boolean?,
	honjin: boolean?,
	len: number?,
}

----------------------------------------------------------------------------------------------------------------------
-- 数の道具

local function nameraka(e0: number, e1: number, x: number): number
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 決まった種から同じ並びを返す乱数（Lune と Studio で同じ配置にする。bit32 だけで 32 ビットに収める）
local function randOf(a: number, b: number, c: number): () -> number
	local s = bit32.bxor(
		(math.floor(a) * 374761393) % 4294967296,
		(math.floor(b) * 668265263) % 4294967296,
		(math.floor(c) * 2246822519) % 4294967296
	)
	if s == 0 then
		s = 0x9E3779B9
	end
	return function(): number
		s = bit32.bxor(s, bit32.lshift(s, 13))
		s = bit32.bxor(s, bit32.rshift(s, 17))
		s = bit32.bxor(s, bit32.lshift(s, 5))
		return s / 4294967296
	end
end

local function rectDist(r: Rect, x: number, z: number): number
	local dx, dz = x - r.x, z - r.z
	local u = math.abs(dx * r.ux + dz * r.uz) - r.hu
	local v = math.abs(-dx * r.uz + dz * r.ux) - r.hv
	if u <= 0 and v <= 0 then
		return 0
	end
	local a, b = math.max(u, 0), math.max(v, 0)
	return math.sqrt(a * a + b * b)
end

function Iga1Keshiki.rectOf(x: number, z: number, yawDeg: number, sizeX: number, sizeZ: number): Rect
	-- 前の向き（北から時計回り）に sizeZ の辺がそろう向きのある四角。u は sizeZ の向き
	local angle = math.rad(yawDeg)
	return { x = x, z = z, ux = math.sin(angle), uz = -math.cos(angle), hu = sizeZ / 2, hv = sizeX / 2 }
end

----------------------------------------------------------------------------------------------------------------------
-- 区画の形（通れる範囲と距離）

-- 目印の入力（MichiShoheki.Nyuryoku。ローカル座標）・大火計地域・床の広さから、配置の計算に使う形を作る
function Iga1Keshiki.ctxOf(nyuryoku: any, daikakei: { Rect }, yuka: Yuka, igaOf: { [string]: boolean }): Ctx
	local hani = MichiShoheki.build(nyuryoku)
	local rects: { Rect } = {}
	local shikakuRef: { [string]: string } = {}
	for _, s in hani.shikaku do
		table.insert(rects, { x = s.x, z = s.z, ux = s.ux, uz = s.uz, hu = s.hu, hv = s.hv })
		shikakuRef[s.id] = s.ref
	end
	for _, r in daikakei do
		table.insert(rects, r)
	end
	local grid: { [number]: { [number]: { number } } } = {}
	for index, r in rects do
		local ex = math.abs(r.ux) * r.hu + math.abs(r.uz) * r.hv + KYORI_MAX
		local ez = math.abs(r.uz) * r.hu + math.abs(r.ux) * r.hv + KYORI_MAX
		for gi = math.floor((r.x - ex) / KYORI_GRID), math.floor((r.x + ex) / KYORI_GRID) do
			local row = grid[gi]
			if not row then
				row = {}
				grid[gi] = row
			end
			for gj = math.floor((r.z - ez) / KYORI_GRID), math.floor((r.z + ez) / KYORI_GRID) do
				local list = row[gj]
				if not list then
					list = {}
					row[gj] = list
				end
				table.insert(list, index)
			end
		end
	end
	local kyoten: { Kyoten } = {}
	local kyotenById: { [string]: Kyoten } = {}
	local kyotenRect: { [string]: Rect } = {}
	for _, item in nyuryoku.kyoten do
		local size = math.max(item.sizeX, item.sizeZ)
		local entry = {
			id = item.id,
			x = item.x,
			z = item.z,
			size = size,
			honjin = size >= 100,
			iga = if igaOf[item.id] ~= nil then igaOf[item.id] else item.z > 0,
		}
		table.insert(kyoten, entry)
		kyotenById[item.id] = entry
	end
	for _, s in hani.shikaku do
		if s.kind == "Kyoten" and kyotenById[s.ref] then
			kyotenRect[s.ref] = { x = s.x, z = s.z, ux = s.ux, uz = s.uz, hu = s.hu, hv = s.hv }
		end
	end
	local routes: { Route } = {}
	for _, item in nyuryoku.tsunagari do
		local a, b = kyotenById[item.kyotenA], kyotenById[item.kyotenB]
		if a and b then
			local points = { { x = a.x, z = a.z } }
			for _, point in item.keiyuten do
				table.insert(points, { x = point.x, z = point.z })
			end
			table.insert(points, { x = b.x, z = b.z })
			table.insert(routes, { a = a.id, b = b.id, points = points })
		end
	end
	local sebame: { Point } = {}
	for _, s in hani.sebame do
		table.insert(sebame, { x = s.x, z = s.z })
	end
	-- 出撃地点と退避地点の足場・通路（人が立つ所。小物を置かない）
	local ashiba: { Rect } = {}
	for _, s in hani.shikaku do
		if s.kind == "Ashiba" or s.kind == "Tsuro" then
			table.insert(ashiba, { x = s.x, z = s.z, ux = s.ux, uz = s.uz, hu = s.hu, hv = s.hv })
		end
	end
	return {
		hani = hani,
		rects = rects,
		grid = grid,
		kyoten = kyoten,
		kyotenById = kyotenById,
		kyotenRect = kyotenRect,
		routes = routes,
		kabe = MichiShoheki.kabeBuhinOf(hani),
		shikakuRef = shikakuRef,
		sebame = sebame,
		ashiba = ashiba,
		daikakei = daikakei,
		yuka = yuka,
	}
end

-- 通れる範囲と大火計地域からの距離（中なら 0、KYORI_MAX で頭打ち）
function Iga1Keshiki.kyori(ctx: Ctx, x: number, z: number): number
	local row = ctx.grid[math.floor(x / KYORI_GRID)]
	local list = row and row[math.floor(z / KYORI_GRID)]
	if not list then
		return KYORI_MAX
	end
	local best = KYORI_MAX
	for _, index in list do
		local d = rectDist(ctx.rects[index], x, z)
		if d < best then
			best = d
			if d <= 0 then
				return 0
			end
		end
	end
	return best
end

local function inYuka(ctx: Ctx, x: number, z: number): boolean
	return math.abs(x) <= ctx.yuka.halfX and z >= ctx.yuka.minZ and z <= ctx.yuka.maxZ
end

----------------------------------------------------------------------------------------------------------------------
-- 地形の高さと材質

-- 東の川の真ん中の x（北の水源から南の里の外へ、ゆるく曲がる）
function Iga1Keshiki.kawaX(z: number): number
	return 452 + 16 * math.sin(z / 170) + 7 * math.sin(z / 61 + 1.3)
end

-- 北の風魔の陣を構える平らな所と、中の丘の祠の所
local JIN = { x = 10, z = -905, r = 95 }

-- 地形の上面の高さと、水面の高さ（川の中だけ）。床の上で 0 以下なら地形は描かない
function Iga1Keshiki.takasa(ctx: Ctx, x: number, z: number): (number, number?)
	local d = Iga1Keshiki.kyori(ctx, x, z)
	local inside = inYuka(ctx, x, z)
	local t = d - CHIKEI_YOYU
	local h = 0
	if t > 0 then
		h = 1.2 + math.min(t, 40) * 0.3 + math.max(t - 40, 0) * 0.42
		h += math.noise(x / 75, z / 75, 1.7) * (2 + math.min(t, 90) * 0.1) * nameraka(0, 25, t)
		-- 中の戦場（門前から峠のふもとまで）は、見通しを残す低い丘にとどめる
		local naka = (1 - nameraka(240, 320, math.abs(x))) * (1 - nameraka(360, 440, z)) * (1 - nameraka(-420, -500, z))
		local ue = 20 + math.noise(x / 50, z / 50, 3.1) * 6
		h -= math.max(h - ue, 0) * naka
	end
	-- 西の崖（北半分）と西の山
	local nishi = nameraka(120, -60, z)
	h += nameraka(-360, -440, x) * (64 + math.noise(z / 110, 0.3, 5.2) * 40) * nishi
	h += nameraka(-540, -800, x) * (170 + math.noise(x / 160, z / 160, 6.4) * 90)
	-- 北の峠の山。峠道の通る x 30 のあたりを低くする
	local tao = 1 - 0.6 * math.exp(-((x - 30) / 110) ^ 2)
	h += nameraka(-840, -1160, z) * (230 + math.noise(x / 170, z / 170, 7.9) * 100) * tao
	-- 東の川の向こうの山
	local kx = Iga1Keshiki.kawaX(z)
	h += nameraka(kx + 40, kx + 260, x) * (150 + math.noise(x / 150, z / 150, 9.3) * 80)
	-- 南の里の向こうの丘
	h += nameraka(960, 1160, z) * (100 + math.noise(x / 140, z / 140, 11.1) * 50)
	-- 南の里（伊賀の本陣の後ろ）の平地
	local sato = nameraka(640, 700, z) * (1 - nameraka(930, 990, z)) * (1 - nameraka(360, 460, math.abs(x)))
	if sato > 0 then
		h += ((2.5 + math.noise(x / 60, z / 60, 13.3) * 2) - h) * sato
	end
	-- 北の風魔の陣の平地
	local jd = math.sqrt((x - JIN.x) ^ 2 + (z - JIN.z) ^ 2)
	local jin = 1 - nameraka(JIN.r * 0.7, JIN.r, jd)
	if jin > 0 then
		h += ((5 + math.noise(x / 40, z / 40, 15.7) * 1.5) - h) * jin
	end
	-- 東の川と土手
	local mizu: number? = nil
	if x > 330 then
		local dr = math.abs(x - kx)
		if dr < KAWA_HABA then
			h = if inside then 0 else -4
			mizu = MIZU_Y
		else
			h = math.min(h, MIZU_Y + 0.6 + (dr - KAWA_HABA) * 0.5)
		end
	end
	-- 通れる範囲の近くは描かず、少し離れても壁より急に高くしない
	if d < CHIKEI_YOYU then
		return 0, nil
	end
	h = math.min(h, 1 + t * 1.15)
	-- 床の外は虚空を見せない（川の中は除く）
	if not inside and mizu == nil then
		h = math.max(h, 1.5)
	end
	return h, mizu
end

-- 地形の上面の材質の名前（Enum.Material の名前）
function Iga1Keshiki.zairyo(x: number, z: number, h: number, katamuki: number, d: number, mizu: number?): string
	if mizu then
		return "Mud"
	end
	if katamuki > 1.05 then
		return if math.noise(x / 40, z / 40, 31.3) > 0 then "Rock" else "Slate"
	end
	if h > 175 then
		return if math.noise(x / 60, z / 60, 33.1) > 0.15 then "Grass" else "Rock"
	end
	if katamuki > 0.7 and math.noise(x / 30, z / 30, 35.7) > 0.1 then
		return "Rock"
	end
	local kx = Iga1Keshiki.kawaX(z)
	if x > 330 and math.abs(x - kx) < KAWA_HABA + 7 then
		return "Sand"
	end
	local n = math.noise(x / 45, z / 45, 37.9)
	-- 南の里の道
	if
		z > 690
		and z < 960
		and (math.abs(x - 20 * math.sin(z / 60)) < 6 or math.abs(z - 805 - 10 * math.sin(x / 80)) < 5)
	then
		return "Ground"
	end
	if z < -760 then
		return if n > 0.05 then "Ground" else "Grass"
	end
	if d < 30 and n > 0.12 then
		return "Ground"
	end
	if n < -0.2 then
		return "LeafyGrass"
	end
	return "Grass"
end

----------------------------------------------------------------------------------------------------------------------
-- 置く物の配置（Roblox に依存しない）

local function jimen(ctx: Ctx, x: number, z: number): number
	local h = Iga1Keshiki.takasa(ctx, x, z)
	if inYuka(ctx, x, z) then
		return math.max(h, 0)
	end
	return h
end

local function katamukiOf(ctx: Ctx, x: number, z: number): number
	local ax = jimen(ctx, x + 4, z) - jimen(ctx, x - 4, z)
	local az = jimen(ctx, x, z + 4) - jimen(ctx, x, z - 4)
	return math.sqrt(ax * ax + az * az) / 8
end

-- 点 (x, z) から壁の部品の体（長さ nagasa・厚み atsusa の四角）までの距離（MichiShohekiService の突き当たりの見方と同じ）
local function buhinKyori(q: any, x: number, z: number): number
	local dx, dz = x - q.x, z - q.z
	local u = math.abs(dx * q.ux + dz * q.uz) - q.nagasa / 2
	local v = math.abs(-dx * q.uz + dz * q.ux) - q.atsusa / 2
	return math.sqrt(math.max(u, 0) ^ 2 + math.max(v, 0) ^ 2)
end

local function nearKyoten(ctx: Ctx, x: number, z: number, margin: number): boolean
	for _, r in ctx.kyotenRect do
		if rectDist(r, x, z) < margin then
			return true
		end
	end
	return false
end

local function nearSebame(ctx: Ctx, x: number, z: number, margin: number): boolean
	for _, p in ctx.sebame do
		if (p.x - x) ^ 2 + (p.z - z) ^ 2 < margin * margin then
			return true
		end
	end
	return false
end

local function nearAshiba(ctx: Ctx, x: number, z: number, margin: number): boolean
	for _, r in ctx.ashiba do
		if rectDist(r, x, z) < margin then
			return true
		end
	end
	return false
end

local function inDaikakei(ctx: Ctx, x: number, z: number, margin: number): boolean
	for _, r in ctx.daikakei do
		if rectDist(r, x, z) < margin then
			return true
		end
	end
	return false
end

-- 通れる範囲の中で、壁の近く（縁から naka〜soto の帯）か
local function kabegiwa(ctx: Ctx, x: number, z: number, naka: number, soto: number): boolean
	return MichiShoheki.contains(ctx.hani, x, z, naka) and not MichiShoheki.contains(ctx.hani, x, z, soto)
end

local function add(
	list: { Mono },
	kind: string,
	x: number,
	z: number,
	y: number,
	yaw: number,
	s: number,
	seed: number
): Mono
	local item: Mono = { kind = kind, x = x, z = z, y = y, yaw = yaw, s = s, seed = seed }
	table.insert(list, item)
	return item
end

-- 拠点から道が出ていく所（四角の縁と、道の向き）
local function deguchiOf(ctx: Ctx, kyoten: Kyoten): { { x: number, z: number, dx: number, dz: number } }
	local result = {}
	local half = kyoten.size / 2 + 2
	for _, route in ctx.routes do
		local nextPoint: Point? = nil
		if route.a == kyoten.id then
			nextPoint = route.points[2]
		elseif route.b == kyoten.id then
			nextPoint = route.points[#route.points - 1]
		end
		if nextPoint then
			local dx, dz = nextPoint.x - kyoten.x, nextPoint.z - kyoten.z
			local length = math.sqrt(dx * dx + dz * dz)
			dx, dz = dx / length, dz / length
			local tX = if math.abs(dx) > 1e-6 then half / math.abs(dx) else math.huge
			local tZ = if math.abs(dz) > 1e-6 then half / math.abs(dz) else math.huge
			local t = math.min(tX, tZ)
			table.insert(result, { x = kyoten.x + dx * t, z = kyoten.z + dz * t, dx = dx, dz = dz })
		end
	end
	return result
end

local function kyotenMono(ctx: Ctx, list: { Mono })
	local michiHaba = Config.MichiShoheki.MichiHaba
	for _, kyoten in ctx.kyoten do
		local deguchi = deguchiOf(ctx, kyoten)
		-- 陣幕（柵の内の面）
		for _, piece in ctx.kabe do
			if piece.kind ~= "Saku" or ctx.shikakuRef[piece.shikaku] ~= kyoten.id or piece.nagasa < 5 then
				continue
			end
			-- 柵は拠点の四角の縁にあるので、内は拠点の中心の側
			local px, pz = -piece.uz, piece.ux
			if px * (kyoten.x - piece.x) + pz * (kyoten.z - piece.z) < 0 then
				px, pz = -px, -pz
			end
			local offset = piece.atsusa / 2 + 0.16
			-- 門の脇の角で縁からはみ出す短い部品には掛けない
			if not MichiShoheki.contains(ctx.hani, piece.x + px * offset, piece.z + pz * offset, -0.05) then
				continue
			end
			-- 道の岩壁に突き当たる端（門の脇）は、岩壁の厚みの分だけ手前で止める（岩壁の端の面の後ろへ回すと、面とほぼ重なってちらつく）
			-- 斜めに寄る岩壁の中に布の端が入るときも、外へ出るまで縮める
			local kiri = { 0, 0 }
			for index, sign in { -1, 1 } do
				local ex = piece.x + sign * piece.ux * piece.nagasa / 2
				local ez = piece.z + sign * piece.uz * piece.nagasa / 2
				for _, other in ctx.kabe do
					if other.kind == "Iwakabe" and buhinKyori(other, ex, ez) < 0.3 then
						kiri[index] = piece.atsusa + 0.3
						break
					end
				end
				local function iwaNoNaka(): boolean
					local t = piece.nagasa / 2 - kiri[index] - 0.3
					local cx = piece.x + px * offset + sign * piece.ux * t
					local cz = piece.z + pz * offset + sign * piece.uz * t
					for _, other in ctx.kabe do
						if other.kind == "Iwakabe" and buhinKyori(other, cx, cz) < 0.6 then
							return true
						end
					end
					return false
				end
				while kiri[index] < 10 and iwaNoNaka() do
					kiri[index] += 0.5
				end
			end
			local length = piece.nagasa - kiri[1] - kiri[2]
			local shift = (kiri[1] - kiri[2]) / 2
			local jx = piece.x + px * offset + piece.ux * shift
			local jz = piece.z + pz * offset + piece.uz * shift
			if length < 5 or not MichiShoheki.contains(ctx.hani, jx, jz, -0.05) then
				continue
			end
			local item = add(list, "Jinmaku", jx, jz, 0, math.atan2(pz, px), 1, piece.bango)
			item.kyoten = kyoten.id
			item.iga = kyoten.iga
			item.honjin = kyoten.honjin
			item.len = length
		end
		-- 出入り口の両脇の篝火
		local half = kyoten.size / 2 + 2
		for index, exit in deguchi do
			local onX = math.abs(kyoten.x + half - exit.x) < 0.01 or math.abs(kyoten.x - half - exit.x) < 0.01
			local ax, az = if onX then 0 else 1, if onX then 1 else 0
			local nx, nz =
				if onX then (if exit.x > kyoten.x then -1 else 1) else 0,
				if onX then 0 else (if exit.z > kyoten.z then -1 else 1)
			local cosine = math.abs(exit.dx * nx + exit.dz * nz)
			local open = (michiHaba / 2) / math.max(cosine, 0.35)
			for side = -1, 1, 2 do
				local x = exit.x + ax * side * (open + 2.5) + nx * 3.5
				local z = exit.z + az * side * (open + 2.5) + nz * 3.5
				if
					rectDist(ctx.kyotenRect[kyoten.id], x, z) <= 0
					and math.abs(x - kyoten.x) < half - 3
					and math.abs(z - kyoten.z) < half - 3
				then
					add(list, "Kagaribi", x, z, jimen(ctx, x, z), 0, 1, index * 2 + side)
				end
			end
		end
		-- 兵糧（出入り口から離れた 2 隅）と櫓（出入り口から一番遠い隅の外）
		local corners = { { 1, -1 }, { -1, 1 }, { 1, 1 }, { -1, -1 } }
		local function farFromExits(x: number, z: number, margin: number): boolean
			for _, exit in deguchi do
				if (exit.x - x) ^ 2 + (exit.z - z) ^ 2 < margin * margin then
					return false
				end
			end
			return true
		end
		for index = 1, 2 do
			local c = corners[index]
			local inset = kyoten.size / 2 - 12
			local x, z = kyoten.x + c[1] * inset, kyoten.z + c[2] * inset
			if farFromExits(x, z, 24) then
				add(list, "Hyoro", x, z, jimen(ctx, x, z), math.atan2(c[2], c[1]), 1, index)
			end
		end
		local yagura = {}
		for _, c in corners do
			local cx = kyoten.x + c[1] * (half + 12)
			local cz = kyoten.z + c[2] * (half + 12)
			local nearest = math.huge
			for _, exit in deguchi do
				nearest = math.min(nearest, math.sqrt((exit.x - cx) ^ 2 + (exit.z - cz) ^ 2))
			end
			local ok = true
			for _, leg in { { -4.5, -4.5 }, { 4.5, -4.5 }, { 4.5, 4.5 }, { -4.5, 4.5 } } do
				if Iga1Keshiki.kyori(ctx, cx + leg[1], cz + leg[2]) < 7 then
					ok = false
				end
			end
			if ok then
				table.insert(yagura, { x = cx, z = cz, score = nearest })
			end
		end
		table.sort(yagura, function(p, q)
			return p.score > q.score
		end)
		for index = 1, math.min(#yagura, if kyoten.honjin then 2 else 1) do
			local spot = yagura[index]
			local item = add(
				list,
				"Yagura",
				spot.x,
				spot.z,
				jimen(ctx, spot.x, spot.z),
				math.atan2(kyoten.z - spot.z, kyoten.x - spot.x),
				1,
				index
			)
			item.kyoten = kyoten.id
			item.iga = kyoten.iga
			item.honjin = kyoten.honjin
		end
		-- 本陣: 紋の幟（内の辺の中ほど）と陣太鼓
		if kyoten.honjin then
			local inset = kyoten.size / 2 - 3
			for index, spot in
				{
					{ -0.5, -1 },
					{ 0.5, -1 },
					{ 1, -0.5 },
					{ 1, 0.5 },
					{ 0.5, 1 },
					{ -0.5, 1 },
					{ -1, 0.5 },
					{ -1, -0.5 },
				}
			do
				local x, z = kyoten.x + spot[1] * inset, kyoten.z + spot[2] * inset
				if farFromExits(x, z, 26) then
					local item =
						add(list, "NoboriMon", x, z, jimen(ctx, x, z), math.atan2(-spot[2], -spot[1]), 1, index)
					item.iga = kyoten.iga
				end
			end
			local back = if kyoten.iga then 1 else -1
			local tx, tz = kyoten.x + 18, kyoten.z + back * (kyoten.size / 2 - 9)
			add(list, "Taiko", tx, tz, jimen(ctx, tx, tz), if kyoten.iga then -math.pi / 2 else math.pi / 2, 1, 1)
		end
	end
end

-- 道（つながりの区間の帯）の壁ぎわの幟・灯籠・矢と、伊賀の本陣の前の鳥居
local function michiMono(ctx: Ctx, list: { Mono })
	for _, route in ctx.routes do
		local key = `{route.a}-{route.b}`
		local sando = key == "IgaHonjin-Monzen"
		local total = 0
		local lengths = {}
		for index = 1, #route.points - 1 do
			local a, b = route.points[index], route.points[index + 1]
			lengths[index] = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
			total += lengths[index]
		end
		local walked = 0
		local count = 0
		for index = 1, #route.points - 1 do
			local a, b = route.points[index], route.points[index + 1]
			local length = lengths[index]
			local ux, uz = (b.x - a.x) / length, (b.z - a.z) / length
			local px, pz = -uz, ux
			local step = if sando then 30 else 52
			local u = step / 2
			while u < length do
				local along = walked + u
				local nearA = along < total / 2
				for side = -1, 1, 2 do
					if not sando and (count + (if side > 0 then 1 else 0)) % 2 == 1 then
						continue
					end
					local x = a.x + ux * u + px * side * 17.5
					local z = a.z + uz * u + pz * side * 17.5
					if
						kabegiwa(ctx, x, z, 1, 4.5)
						and not nearKyoten(ctx, x, z, 10)
						and not nearAshiba(ctx, x, z, 8)
						and not nearSebame(ctx, x, z, 26)
						and not inDaikakei(ctx, x, z, 3)
					then
						local item = add(
							list,
							if sando then "Toro" else "Nobori",
							x,
							z,
							jimen(ctx, x, z),
							math.atan2(-pz * side, -px * side),
							1,
							count * 2 + side
						)
						item.kyoten = if nearA then route.a else route.b
					end
				end
				count += 1
				u += step
			end
			walked += length
		end
		-- 鳥居（伊賀の本陣と門前の間。出撃地点の前）
		if sando then
			local a, b = route.points[1], route.points[#route.points]
			local length = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
			local ux, uz = (b.x - a.x) / length, (b.z - a.z) / length
			local t = 128
			local x, z = a.x + ux * t, a.z + uz * t
			add(list, "Torii", x, z, jimen(ctx, x, z), math.atan2(uz, ux), 1, 1)
		end
	end
end

-- 林・竹林と、外の景色（里・五重塔・祠・燃える櫓と家・風魔の陣・松明の列・篝火・霧・煙）
local TAKE_EN = { x = -440, z = 90, rx = 170, rz = 210 }
local GOJUNOTO = { x = -210, z = 880 }

local function hokoraOf(ctx: Ctx): Point
	local best, bx, bz = -1, 0, 60
	for x = -200, 200, 8 do
		for z = -100, 220, 8 do
			local d = Iga1Keshiki.kyori(ctx, x, z)
			if d > best then
				best, bx, bz = d, x, z
			end
		end
	end
	return { x = bx, z = bz }
end

-- 目標の近くで、通れる範囲から yoyu 以上離れた所を探す
local function hanareta(ctx: Ctx, x: number, z: number, yoyu: number): Point?
	for r = 0, 60, 6 do
		for k = 0, 11 do
			local angle = k * math.pi / 6
			local cx, cz = x + math.cos(angle) * r, z + math.sin(angle) * r
			if Iga1Keshiki.kyori(ctx, cx, cz) >= yoyu then
				return { x = cx, z = cz }
			end
			if r == 0 then
				break
			end
		end
	end
	return nil
end

local function sotoMono(ctx: Ctx, list: { Mono }, reserved: { { x: number, z: number, r: number } })
	local function reserve(x: number, z: number, r: number)
		table.insert(reserved, { x = x, z = z, r = r })
	end
	-- 中の丘の祠と、鳥居・灯籠
	local hokora = hokoraOf(ctx)
	add(list, "Hokora", hokora.x, hokora.z, jimen(ctx, hokora.x, hokora.z), math.pi / 2, 1, 1)
	local hx, hz = hokora.x, hokora.z + 14
	add(list, "ToriiKo", hx, hz, jimen(ctx, hx, hz), math.pi / 2, 0.42, 2)
	for side = -1, 1, 2 do
		local lx, lz = hokora.x + side * 6, hokora.z + 8
		add(list, "Toro", lx, lz, jimen(ctx, lx, lz), -math.pi / 2, 1, 3 + side)
	end
	reserve(hokora.x, hokora.z + 4, 22)
	-- 南の里: 家・五重塔・入口の鳥居
	add(list, "Gojunoto", GOJUNOTO.x, GOJUNOTO.z, jimen(ctx, GOJUNOTO.x, GOJUNOTO.z), 0, 1, 1)
	reserve(GOJUNOTO.x, GOJUNOTO.z, 26)
	add(list, "Torii", 20 * math.sin(722 / 60), 722, jimen(ctx, 0, 722), math.pi / 2, 0.8, 3)
	reserve(0, 722, 20)
	local rand = randOf(5, 11, 3)
	local ie = 0
	for gz = 742, 925, 42 do
		for gx = -350, 350, 48 do
			local x = gx + (rand() - 0.5) * 18
			local z = gz + (rand() - 0.5) * 14
			local roadX = 20 * math.sin(z / 60)
			local roadZ = 805 + 10 * math.sin(x / 80)
			local free = math.abs(x - roadX) > 15 and math.abs(z - roadZ) > 13
			for _, r in reserved do
				if (r.x - x) ^ 2 + (r.z - z) ^ 2 < (r.r + 12) ^ 2 then
					free = false
				end
			end
			if free and rand() < 0.45 and Iga1Keshiki.kyori(ctx, x, z) > 30 then
				ie += 1
				local yaw = if math.abs(x - roadX) < math.abs(z - roadZ) * 1.5
					then (if x < roadX then 0 else math.pi)
					else (if z < roadZ then math.pi / 2 else -math.pi / 2)
				add(list, "Minka", x, z, jimen(ctx, x, z), yaw, 0.9 + rand() * 0.3, ie)
				reserve(x, z, 13)
				if ie % 6 == 1 then
					add(list, "Kemuri", x + 3, z, jimen(ctx, x, z) + 12, 0, 0.35, ie)
				end
			end
		end
	end
	-- 峠のふもと（風魔に落ちた）の燃える櫓と家
	local fumoto = ctx.kyotenById["Fumoto"]
	if fumoto then
		for index, target in { { 0, 92 }, { -95, 60 }, { 105, 45 } } do
			local spot = hanareta(ctx, fumoto.x + target[1], fumoto.z + target[2], 22)
			if spot then
				add(
					list,
					if index == 1 then "YaguraYake" else "MinkaYake",
					spot.x,
					spot.z,
					jimen(ctx, spot.x, spot.z),
					rand() * math.pi * 2,
					1,
					index
				)
				add(list, "Kemuri", spot.x, spot.z, jimen(ctx, spot.x, spot.z) + 10, 0, 1, index)
				reserve(spot.x, spot.z, 16)
			end
		end
	end
	-- 北の風魔の陣: 陣幕の囲い・紋の幟・篝火・陣太鼓
	local jx, jz = JIN.x, JIN.z
	local W, D = 56, 40
	local segments = {}
	for k = -2, 2 do
		table.insert(segments, { x = jx + k * 11.2, z = jz - D / 2, yaw = math.pi / 2 })
	end
	for k = -1, 1 do
		table.insert(segments, { x = jx - W / 2, z = jz + k * 11.2 - 2, yaw = 0 })
		table.insert(segments, { x = jx + W / 2, z = jz + k * 11.2 - 2, yaw = math.pi })
	end
	for index, seg in segments do
		local item = add(list, "JinmakuTatsu", seg.x, seg.z, jimen(ctx, seg.x, seg.z), seg.yaw, 1, index)
		item.iga = false
		item.len = 11
	end
	for index, spot in { { -34, 26 }, { 34, 26 }, { -40, -6 }, { 40, -6 }, { -24, -28 }, { 24, -28 }, { 0, -28 } } do
		local x, z = jx + spot[1], jz + spot[2]
		local item = add(list, "NoboriMon", x, z, jimen(ctx, x, z), -math.pi / 2, 1.25, 10 + index)
		item.iga = false
	end
	for index, spot in { { -16, 22 }, { 16, 22 }, { -30, 6 }, { 30, 6 }, { -12, -8 }, { 12, -8 } } do
		local x, z = jx + spot[1], jz + spot[2]
		add(list, "Kagaribi", x, z, jimen(ctx, x, z), 0, 1.2, 20 + index)
	end
	add(list, "Taiko", jx - 8, jz - 10, jimen(ctx, jx - 8, jz - 10), math.pi / 2, 1.2, 2)
	add(list, "Taiko", jx + 8, jz - 10, jimen(ctx, jx + 8, jz - 10), math.pi / 2, 1.2, 3)
	add(list, "Kemuri", jx + 30, jz - 30, jimen(ctx, jx + 30, jz - 30) + 6, 0, 0.8, 9)
	add(list, "Oto", jx, jz, jimen(ctx, jx, jz), 0, 1, 2)
	for _, z in { 80, -320 } do
		local x = Iga1Keshiki.kawaX(z)
		add(list, "Oto", x, z, MIZU_Y, 0, 1, 1)
	end
	reserve(jx, jz, JIN.r * 0.75)
	-- 峠から下りてくる松明の列（風魔の後詰め）
	local michi = { { 30, -1380 }, { -40, -1300 }, { 52, -1222 }, { -30, -1140 }, { 42, -1062 }, { 6, -995 } }
	local torch = 0
	for index = 1, #michi - 1 do
		local a, b = michi[index], michi[index + 1]
		local length = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		for u = 0, length - 1, 13 do
			local x = a[1] + (b[1] - a[1]) * u / length + math.sin(u * 0.7) * 1.5
			local z = a[2] + (b[2] - a[2]) * u / length
			torch += 1
			add(list, "Taimatsu", x, z, jimen(ctx, x, z), 0, 1, torch)
		end
	end
	-- 北の山腹の篝火（風魔の野営）
	local yaei = randOf(17, 3, 9)
	local fires = 0
	for _ = 1, 80 do
		if fires >= 14 then
			break
		end
		local x = (yaei() - 0.5) * 820
		local z = -985 - yaei() * 300
		if katamukiOf(ctx, x, z) < 0.55 and math.abs(x - 6) > 40 then
			fires += 1
			add(list, "Takibi", x, z, jimen(ctx, x, z), yaei() * math.pi * 2, 1, fires)
		end
	end
	-- 遠くの煙
	for index, spot in { { -280, -1250 }, { 330, -1290 }, { -60, -1420 } } do
		add(list, "Kemuri", spot[1], spot[2], jimen(ctx, spot[1], spot[2]) + 4, 0, 1.4, 30 + index)
	end
	-- 谷の霧
	for index, spot in
		{
			{ 0, 60 },
			{ -450, 60 },
			{ 455, -200 },
			{ 450, 380 },
			{ 0, 830 },
			{ 0, -1010 },
			{ -330, -800 },
			{ 320, -820 },
			{ -190, -250 },
			{ 190, -260 },
		}
	do
		add(list, "Kiri", spot[1], spot[2], jimen(ctx, spot[1], spot[2]) + 3, 0, 1, index)
	end
end

local function moriMono(ctx: Ctx, list: { Mono }, reserved: { { x: number, z: number, r: number } })
	local candidates: { [string]: { { m: Mono, d: number } } } = { Sugi = {}, Matsu = {}, Momiji = {}, Take = {} }
	local cell = 13
	for gx = math.floor(CHIKEI.minX / cell) + 2, math.floor(CHIKEI.maxX / cell) - 2 do
		for gz = math.floor(CHIKEI.minZ / cell) + 2, math.floor(CHIKEI.maxZ / cell) - 2 do
			local rand = randOf(gx, gz, 23)
			local x = gx * cell + rand() * cell
			local z = gz * cell + rand() * cell
			local d = Iga1Keshiki.kyori(ctx, x, z)
			if d < MORI_YOYU then
				continue
			end
			local h, mizu = Iga1Keshiki.takasa(ctx, x, z)
			if mizu or h > 260 then
				continue
			end
			local kx = Iga1Keshiki.kawaX(z)
			if x > 330 and math.abs(x - kx) < KAWA_HABA + 6 then
				continue
			end
			local blocked = false
			for _, r in reserved do
				if (r.x - x) ^ 2 + (r.z - z) ^ 2 < r.r * r.r then
					blocked = true
					break
				end
			end
			if blocked then
				continue
			end
			local cluster = 0.4 + 1.4 * nameraka(-0.2, 0.25, math.noise(x / 90, z / 90, 21.7))
			local inTake = ((x - TAKE_EN.x) / TAKE_EN.rx) ^ 2 + ((z - TAKE_EN.z) / TAKE_EN.rz) ^ 2 < 1
			local naka = math.abs(x) < 300 and z > -440 and z < 400
			local sato = z > 690 and z < 960 and math.abs(x) < 400
			local kind: string? = nil
			local roll = rand()
			if inTake then
				if roll < 0.5 * cluster then
					kind = "Take"
				end
			elseif sato then
				if roll < 0.05 then
					kind = "Matsu"
				elseif roll < 0.08 then
					kind = "Momiji"
				end
			elseif naka then
				if roll < 0.1 * cluster then
					kind = "Matsu"
				elseif roll < 0.16 * cluster then
					kind = "Momiji"
				elseif roll < 0.22 * cluster then
					kind = "Sugi"
				end
			else
				if roll < 0.32 * cluster then
					kind = "Sugi"
				elseif roll < 0.38 * cluster then
					kind = "Matsu"
				elseif roll < 0.4 * cluster and z > -700 then
					kind = "Momiji"
				end
			end
			if kind and katamukiOf(ctx, x, z) > 1.1 then
				kind = nil
			end
			if kind then
				local size = if kind == "Sugi"
					then 30 + rand() * 20
					elseif kind == "Matsu" then 18 + rand() * 9
					elseif kind == "Momiji" then 14 + rand() * 6
					else 26 + rand() * 10
				local m: Mono = {
					kind = kind,
					x = x,
					z = z,
					y = jimen(ctx, x, z),
					yaw = rand() * math.pi * 2,
					s = size,
					seed = math.floor(rand() * 1e6),
				}
				table.insert(candidates[kind], { m = m, d = d })
			end
		end
	end
	-- 通れる範囲に近い（見える）木から上限まで
	for kind, items in candidates do
		table.sort(items, function(p, q)
			if p.d ~= q.d then
				return p.d < q.d
			end
			return p.m.seed < q.m.seed
		end)
		for index = 1, math.min(#items, KI_KAZU[kind]) do
			table.insert(list, items[index].m)
		end
	end
end

-- 戦場の矢。通れる範囲（道と拠点）の中に、1 本ずつ（たまに 2 本）まばらに刺す。前線（門前の北から峠の中腹まで）ほど多く、
-- 伊賀の本陣の側と風魔の本陣の奥は少ない。矢は北（風魔の側）から飛んできた向きに傾ける
local YA_KANKAKU = 11

local function yaMono(ctx: Ctx, list: { Mono })
	local count = 0
	for gx = math.floor(-420 / YA_KANKAKU), math.floor(420 / YA_KANKAKU) do
		for gz = math.floor(-860 / YA_KANKAKU), math.floor(660 / YA_KANKAKU) do
			local rand = randOf(gx, gz, 61)
			local x = (gx + rand()) * YA_KANKAKU
			local z = (gz + rand()) * YA_KANKAKU
			local p = 0.03 + 0.11 * nameraka(420, 220, z) * nameraka(-620, -380, z)
			if
				rand() < p
				and MichiShoheki.contains(ctx.hani, x, z, 2.5)
				and not nearAshiba(ctx, x, z, 8)
				and not nearSebame(ctx, x, z, 12)
			then
				count += 1
				local yaw = -math.pi / 2 + (rand() - 0.5) * 1.6
				add(list, "Ya", x, z, jimen(ctx, x, z), yaw, if rand() < 0.15 then 2 else 1, count)
			end
		end
	end
end

-- 置く物の一覧（同じ形からは毎回同じ一覧）
function Iga1Keshiki.haichiOf(ctx: Ctx): { Mono }
	local list: { Mono } = {}
	local reserved: { { x: number, z: number, r: number } } = {}
	kyotenMono(ctx, list)
	michiMono(ctx, list)
	yaMono(ctx, list)
	sotoMono(ctx, list, reserved)
	for _, item in list do
		if item.kind == "Yagura" or item.kind == "YaguraYake" then
			table.insert(reserved, { x = item.x, z = item.z, r = 10 })
		end
	end
	moriMono(ctx, list, reserved)
	return list
end

----------------------------------------------------------------------------------------------------------------------
-- 組み立て（Instance を作る。火と煙と光と紋は Studio だけ）

type Kumi = {
	center: Vector3,
	kasa: (() -> BasePart)?,
	effects: boolean,
}

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function newModel(name: string, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = name
	pcall(function()
		(model :: any).ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)
	model.Parent = parent
	return model
end

local function newPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: { number },
	material: any,
	shape: any?
): Part
	local part = Instance.new("Part")
	part.Name = name
	if shape then
		part.Shape = shape
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Size = size
	part.CFrame = cframe
	part.Color = rgb(color)
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- 縦の円柱（y0 から y1）
local function tate(
	parent: Instance,
	name: string,
	p: Vector3,
	y1: number,
	d: number,
	color: { number },
	material: any
): Part
	local length = y1 - p.Y
	return newPart(
		parent,
		name,
		Vector3.new(length, d, d),
		CFrame.new(p.X, p.Y + length / 2, p.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material,
		Enum.PartType.Cylinder
	)
end

-- 円錐の笠。底の中心 p、直径 d、高さ h
local function kasa(
	kumi: Kumi,
	parent: Instance,
	name: string,
	p: Vector3,
	d: number,
	h: number,
	color: { number },
	material: any
): BasePart
	local cframe = CFrame.new(p.X, p.Y + h / 2, p.Z)
	if kumi.kasa then
		local part = kumi.kasa()
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Size = Vector3.new(d, h, d)
		part.CFrame = cframe
		part.Color = rgb(color)
		part.Material = material
		part.Parent = parent
		return part
	end
	return newPart(parent, name, Vector3.new(d, h, d), cframe, color, material)
end

local function seq(a: number, b: number): any
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

-- 火（炎と火の粉と明かり）。Studio だけ
local function hi(kumi: Kumi, parent: Instance, p: Vector3, s: number, akari: number)
	local part = newPart(parent, "Hi", Vector3.new(1, 1, 1), CFrame.new(p), IRO.Hi, Enum.Material.SmoothPlastic)
	part.Transparency = 1
	part.CastShadow = false
	if not kumi.effects then
		return
	end
	local honoo = Instance.new("ParticleEmitter")
	honoo.Name = "Honoo"
	honoo.Texture = "rbxasset://textures/particles/fire_main.dds"
	honoo.Rate = 16 * s
	honoo.Lifetime = NumberRange.new(0.5, 1)
	honoo.Speed = NumberRange.new(2.5 * s, 5 * s)
	honoo.SpreadAngle = Vector2.new(10, 10)
	honoo.Acceleration = Vector3.new(0, 3 * s, 1.5)
	honoo.Size = seq(2.2 * s, 0.3 * s)
	honoo.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	honoo.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 140)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 120, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 40, 20)),
	})
	honoo.LightEmission = 1
	honoo.LightInfluence = 0
	honoo.Rotation = NumberRange.new(0, 360)
	honoo.RotSpeed = NumberRange.new(-60, 60)
	honoo.Parent = part
	local hinoko = Instance.new("ParticleEmitter")
	hinoko.Name = "Hinoko"
	hinoko.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	hinoko.Rate = 4 * s
	hinoko.Lifetime = NumberRange.new(1.5, 3)
	hinoko.Speed = NumberRange.new(5, 9)
	hinoko.SpreadAngle = Vector2.new(25, 25)
	hinoko.Acceleration = Vector3.new(0, 1, 3)
	hinoko.Size = seq(0.18 * s, 0)
	hinoko.Color = ColorSequence.new(Color3.fromRGB(255, 160, 70))
	hinoko.LightEmission = 1
	hinoko.LightInfluence = 0
	hinoko.Parent = part
	if akari > 0 then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 150, 70)
		light.Range = akari
		light.Brightness = 2
		light.Shadows = false
		light.Parent = part
	end
end

local function kemuriOf(kumi: Kumi, parent: Instance, p: Vector3, s: number, kuroi: boolean)
	local part = newPart(parent, "Kemuri", Vector3.new(8, 1, 8), CFrame.new(p), IRO.Ishi, Enum.Material.SmoothPlastic)
	part.Transparency = 1
	part.CastShadow = false
	if not kumi.effects then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Kemuri"
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Rate = 2.4
	emitter.Lifetime = NumberRange.new(10, 16)
	emitter.Speed = NumberRange.new(7 * s, 11 * s)
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.Acceleration = Vector3.new(0, 0.6, 3.2)
	emitter.Size = seq(9 * s, 44 * s)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.08, if kuroi then 0.45 else 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(if kuroi then Color3.fromRGB(62, 58, 56) else Color3.fromRGB(150, 150, 156))
	emitter.LightInfluence = 1
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-15, 15)
	emitter.Parent = part
end

-- 場所から鳴り続ける音（近づくと聞こえる）。Studio だけ
local function otoOf(kumi: Kumi, part: BasePart, id: string, volume: number, maxDistance: number)
	if not kumi.effects then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "Oto"
	sound.SoundId = id
	sound.Volume = volume
	sound.Looped = true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 20
	sound.RollOffMaxDistance = maxDistance
	sound.Playing = true
	sound.Parent = part
end

local function kiriOf(kumi: Kumi, parent: Instance, p: Vector3)
	local part =
		newPart(parent, "Kiri", Vector3.new(170, 6, 170), CFrame.new(p), IRO.Shiro, Enum.Material.SmoothPlastic)
	part.Transparency = 1
	part.CastShadow = false
	if not kumi.effects then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Kiri"
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Rate = 0.4
	emitter.Lifetime = NumberRange.new(26, 36)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 10)
	emitter.Acceleration = Vector3.new(0, 0, 0.3)
	emitter.Size = seq(46, 80)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.84),
		NumberSequenceKeypoint.new(0.8, 0.87),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(Color3.fromRGB(186, 196, 222))
	emitter.LightInfluence = 1
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-4, 4)
	emitter.Parent = part
end

-- 紋の板（正方形。Decal を +X の面へ）
local function monOf(kumi: Kumi, parent: Instance, cframe: CFrame, size: number, iga: boolean)
	local plate = newPart(parent, "Mon", Vector3.new(0.05, size, size), cframe, IRO.Shiro, Enum.Material.SmoothPlastic)
	plate.Transparency = 1
	plate.CastShadow = false
	if not kumi.effects then
		return
	end
	local decal = Instance.new("Decal")
	decal.Texture = if iga then MON.Iga else MON.Fuma
	decal.Face = Enum.NormalId.Right
	decal.Color3 = Color3.fromRGB(240, 236, 226)
	decal.Parent = plate
end

local function iroTag(part: BasePart, kyoten: string)
	part:AddTag(IRO_TAG)
	part:SetAttribute("Kyoten", kyoten)
end

local function gunIro(m: Mono): { number }
	return if m.iga then IRO.Mikatagun else IRO.Tekigun
end

local function yokoCF(p: Vector3, yaw: number): CFrame
	-- yaw の向きを前（+X）にした向き
	return CFrame.new(p) * CFrame.Angles(0, -yaw, 0)
end

local BUILD: { [string]: (kumi: Kumi, model: Model, m: Mono, base: Vector3) -> () } = {}

BUILD.Sugi = function(kumi, model, m, base)
	local h = m.s
	local rand = randOf(m.seed, 3, 1)
	local trunkTop = base + Vector3.new(0, h * 0.42, 0)
	tate(model, "Miki", base - Vector3.new(0, 1, 0), trunkTop.Y, math.max(h * 0.06, 1.6), IRO.Ki, Enum.Material.Wood)
	local green = IRO.Sugi[1 + math.floor(rand() * #IRO.Sugi)]
	for index, tier in { { 0.18, 0.46, 0.44 }, { 0.42, 0.38, 0.33 }, { 0.64, 0.36, 0.22 } } do
		local tint = { green[1] + index * 3, green[2] + index * 4, green[3] + index * 2 }
		kasa(
			kumi,
			model,
			`Ha{index}`,
			base + Vector3.new(0, h * tier[1], 0),
			h * tier[3],
			h * tier[2],
			tint,
			Enum.Material.Grass
		)
	end
end

BUILD.Matsu = function(_kumi, model, m, base)
	local h = m.s
	local rand = randOf(m.seed, 5, 2)
	local lean = 0.06 + rand() * 0.14
	local dx, dz = math.cos(m.yaw) * lean, math.sin(m.yaw) * lean
	local top = base + Vector3.new(dx * h * 0.55, h * 0.62, dz * h * 0.55)
	local mid = (base + top) / 2
	local length = (top - base).Magnitude
	newPart(
		model,
		"Miki",
		Vector3.new(length + 1, 1.5, 1.5),
		CFrame.lookAt(mid, top) * CFrame.Angles(0, math.pi / 2, 0),
		{ 78, 58, 42 },
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	)
	local green = IRO.Matsu[1 + math.floor(rand() * #IRO.Matsu)]
	for index, pad in
		{ { 0.62, 0.62, 0, 0 }, { 0.8, 0.46, 0.18, 0.1 }, { 0.95, 0.32, -0.12, -0.08 }, { 0.5, 0.4, -0.25, 0.2 } }
	do
		local p = base + Vector3.new(dx * h * pad[1] + pad[3] * h, h * pad[1], dz * h * pad[1] + pad[4] * h)
		newPart(
			model,
			`Ha{index}`,
			Vector3.new(h * 0.13, h * pad[2], h * pad[2]),
			CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2),
			{ green[1] + index * 2, green[2] + index * 3, green[3] },
			Enum.Material.LeafyGrass,
			Enum.PartType.Cylinder
		)
	end
end

BUILD.Momiji = function(_kumi, model, m, base)
	local h = m.s
	local rand = randOf(m.seed, 7, 3)
	tate(model, "Miki", base - Vector3.new(0, 1, 0), base.Y + h * 0.55, 1.3, { 70, 50, 40 }, Enum.Material.Wood)
	for index, ball in { { 0, 0.72, 0, 0.6 }, { 0.2, 0.62, 0.1, 0.42 }, { -0.18, 0.64, -0.12, 0.44 } } do
		local color = IRO.Momiji[1 + math.floor(rand() * #IRO.Momiji)]
		newPart(
			model,
			`Ha{index}`,
			Vector3.one * h * ball[4],
			CFrame.new(base + Vector3.new(ball[1] * h, ball[2] * h, ball[3] * h)),
			color,
			Enum.Material.LeafyGrass,
			Enum.PartType.Ball
		)
	end
end

BUILD.Take = function(_kumi, model, m, base)
	local rand = randOf(m.seed, 11, 4)
	local count = 5 + math.floor(rand() * 3)
	local tops = {}
	for index = 1, count do
		local angle = rand() * math.pi * 2
		local r = rand() * 3.6
		local foot = base + Vector3.new(math.cos(angle) * r, -1, math.sin(angle) * r)
		local h = m.s * (0.8 + rand() * 0.3)
		local lean = Vector3.new((rand() - 0.5) * 0.12, 1, (rand() - 0.5) * 0.12).Unit
		local top = foot + lean * h
		local mid = (foot + top) / 2
		newPart(
			model,
			`Kan{index}`,
			Vector3.new(h, 0.8 + rand() * 0.3, 0.8 + rand() * 0.3),
			CFrame.lookAt(mid, top) * CFrame.Angles(0, math.pi / 2, 0),
			IRO.Take[1 + math.floor(rand() * #IRO.Take)],
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		table.insert(tops, top)
	end
	for index = 1, 2 do
		local top = tops[index]
		newPart(
			model,
			`Ha{index}`,
			Vector3.one * (6 + rand() * 3),
			CFrame.new(top - Vector3.new(0, 3, 0)),
			IRO.TakeHa,
			Enum.Material.LeafyGrass,
			Enum.PartType.Ball
		)
	end
end

BUILD.Kagaribi = function(kumi, model, m, base)
	local s = m.s
	local basket = base + Vector3.new(0, 4.2 * s, 0)
	for index = 0, 2 do
		local angle = index * math.pi * 2 / 3
		local foot = base + Vector3.new(math.cos(angle) * 1.6 * s, 0, math.sin(angle) * 1.6 * s)
		local mid = (foot + basket) / 2
		newPart(
			model,
			`Ashi{index + 1}`,
			Vector3.new((basket - foot).Magnitude, 0.28, 0.28),
			CFrame.lookAt(mid, basket) * CFrame.Angles(0, math.pi / 2, 0),
			{ 40, 34, 30 },
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		).CastShadow =
			false
	end
	newPart(
		model,
		"Kago",
		Vector3.new(1.4 * s, 2.6 * s, 2.6 * s),
		CFrame.new(basket) * CFrame.Angles(0, 0, math.pi / 2),
		{ 38, 34, 32 },
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	newPart(
		model,
		"Sumi",
		Vector3.new(0.3, 2.1 * s, 2.1 * s),
		CFrame.new(basket + Vector3.new(0, 0.8 * s, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		{ 255, 110, 40 },
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	).CastShadow =
		false
	hi(kumi, model, basket + Vector3.new(0, 1.3 * s, 0), s, 18 * s)
end

BUILD.Toro = function(kumi, model, m, base)
	local cf = yokoCF(base, m.yaw)
	newPart(model, "Dai", Vector3.new(2.8, 1.2, 2.8), cf * CFrame.new(0, 0.6, 0), IRO.Ishi, Enum.Material.Slate)
	tate(model, "Sao", base + Vector3.new(0, 1.2, 0), base.Y + 4.4, 1.3, IRO.Ishi, Enum.Material.Slate)
	newPart(model, "Chudai", Vector3.new(3, 0.7, 3), cf * CFrame.new(0, 4.75, 0), IRO.Ishi, Enum.Material.Slate)
	local hibukuro = newPart(
		model,
		"Hibukuro",
		Vector3.new(1.9, 1.7, 1.9),
		cf * CFrame.new(0, 5.95, 0),
		{ 230, 160, 90 },
		Enum.Material.Neon
	)
	hibukuro.Transparency = 0.35
	hibukuro.CastShadow = false
	kasa(kumi, model, "Kasa", base + Vector3.new(0, 6.8, 0), 4.2, 1.7, IRO.Ishi, Enum.Material.Slate)
	newPart(
		model,
		"Hoju",
		Vector3.one * 0.7,
		cf * CFrame.new(0, 8.7, 0),
		IRO.Ishi,
		Enum.Material.Slate,
		Enum.PartType.Ball
	)
	if kumi.effects then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 180, 110)
		light.Range = 13
		light.Brightness = 1.3
		light.Shadows = false
		light.Parent = hibukuro
	end
end

BUILD.Nobori = function(_kumi, model, m, base)
	local h = 23
	local dir = Vector3.new(math.cos(m.yaw), 0, math.sin(m.yaw))
	tate(model, "Sao", base - Vector3.new(0, 1, 0), base.Y + h, 0.4, { 52, 40, 32 }, Enum.Material.Wood)
	local barMid = base + Vector3.new(0, h - 0.3, 0) + dir * 1.5
	newPart(
		model,
		"Yoko",
		Vector3.new(3, 0.25, 0.25),
		CFrame.lookAt(barMid, barMid + dir) * CFrame.Angles(0, math.pi / 2, 0),
		{ 52, 40, 32 },
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	).CastShadow =
		false
	local clothMid = base + Vector3.new(0, h - 0.5 - 5.5, 0) + dir * 1.55
	local cloth = newPart(
		model,
		"Nuno",
		Vector3.new(2.8, 11, 0.15),
		CFrame.lookAt(clothMid, clothMid + Vector3.new(-dir.Z, 0, dir.X)),
		gunIro(m),
		Enum.Material.Fabric
	)
	if m.kyoten then
		iroTag(cloth, m.kyoten)
	end
end

BUILD.NoboriMon = function(kumi, model, m, base)
	local s = m.s
	local h = 20 * s
	local dir = Vector3.new(math.cos(m.yaw), 0, math.sin(m.yaw))
	local color = if m.iga then IRO.Iga else IRO.Fuma
	tate(model, "Sao", base - Vector3.new(0, 1, 0), base.Y + h, 0.45 * s, { 40, 32, 28 }, Enum.Material.Wood)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local barMid = base + Vector3.new(0, h - 0.3, 0) + side * 1.8 * s
	newPart(
		model,
		"Yoko",
		Vector3.new(3.8 * s, 0.28, 0.28),
		CFrame.lookAt(barMid, barMid + side) * CFrame.Angles(0, math.pi / 2, 0),
		{ 40, 32, 28 },
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	).CastShadow =
		false
	local clothMid = base + Vector3.new(0, h - 0.5 - 6 * s, 0) + side * 1.9 * s
	local clothCF = CFrame.fromMatrix(clothMid, dir, Vector3.yAxis)
	newPart(model, "Nuno", Vector3.new(0.15, 12 * s, 3.6 * s), clothCF, color, Enum.Material.Fabric)
	local monY = 3.2 * s
	monOf(kumi, model, clothCF * CFrame.new(0.2, monY, 0), 3 * s, m.iga == true)
	monOf(kumi, model, clothCF * CFrame.new(-0.2, monY, 0) * CFrame.Angles(0, math.pi, 0), 3 * s, m.iga == true)
end

local function jinmakuOf(
	kumi: Kumi,
	model: Model,
	cf: CFrame,
	length: number,
	color: { number },
	mon: boolean?,
	iga: boolean
)
	-- cf の +X が見せる面（内）、Z が長さの向き。下の端は cf の高さ
	newPart(model, "Maku", Vector3.new(0.2, 7, length), cf * CFrame.new(0, 3.5, 0), color, Enum.Material.Fabric).CastShadow =
		false
	for index, y in { 1.0, 6.0 } do
		newPart(
			model,
			`Suji{index}`,
			Vector3.new(0.5, 0.8, length),
			cf * CFrame.new(0.05, y, 0),
			IRO.Shiro,
			Enum.Material.Fabric
		).CastShadow =
			false
	end
	if mon then
		monOf(kumi, model, cf * CFrame.new(0.36, 3.5, 0), 4, iga)
	end
end

BUILD.Jinmaku = function(kumi, model, m, base)
	local inward = Vector3.new(math.cos(m.yaw), 0, math.sin(m.yaw))
	local cf = CFrame.fromMatrix(base + Vector3.new(0, 3, 0), inward, Vector3.yAxis)
	local length = math.max((m.len or 8) - 0.6, 2)
	local color = if m.honjin then (if m.iga then IRO.Iga else IRO.Fuma) else gunIro(m)
	jinmakuOf(kumi, model, cf, length, color, m.honjin and length >= 6, m.iga == true)
	if not m.honjin and m.kyoten then
		iroTag(model:FindFirstChild("Maku") :: BasePart, m.kyoten)
	end
end

BUILD.Oto = function(kumi, model, m, base)
	local part = newPart(
		model,
		"Oto",
		Vector3.new(1, 1, 1),
		CFrame.new(base + Vector3.new(0, 3, 0)),
		IRO.Ishi,
		Enum.Material.SmoothPlastic
	)
	part.Transparency = 1
	part.CastShadow = false
	otoOf(kumi, part, if m.seed == 1 then OTO.Kawa else OTO.Hi, if m.seed == 1 then 0.4 else 0.3, 200)
end

BUILD.JinmakuTatsu = function(kumi, model, m, base)
	local inward = Vector3.new(math.cos(m.yaw), 0, math.sin(m.yaw))
	local along = Vector3.new(-inward.Z, 0, inward.X)
	local length = m.len or 11
	for index = -1, 1, 2 do
		tate(
			model,
			`Hashira{(index + 3) / 2}`,
			base + along * index * length / 2 - Vector3.new(0, 1, 0),
			base.Y + 9,
			0.4,
			{ 40, 32, 28 },
			Enum.Material.Wood
		)
	end
	local cf = CFrame.fromMatrix(base + Vector3.new(0, 1.5, 0), inward, Vector3.yAxis)
	jinmakuOf(kumi, model, cf, length, IRO.Fuma, true, m.iga == true)
end

local function yaguraOf(kumi: Kumi, model: Model, m: Mono, base: Vector3, yake: boolean)
	local wood = if yake then IRO.KiKoge else { 64, 46, 32 }
	local h = 22
	local cf = yokoCF(base, m.yaw)
	if yake then
		cf *= CFrame.Angles(0.16, 0, 0.1)
	end
	for index, leg in { { -3.6, -3.6 }, { 3.6, -3.6 }, { 3.6, 3.6 }, { -3.6, 3.6 } } do
		newPart(
			model,
			`Ashi{index}`,
			Vector3.new(1.1, h + 2, 1.1),
			cf * CFrame.new(leg[1], h / 2 - 1, leg[2]),
			wood,
			Enum.Material.Wood
		)
	end
	for index, beam in { { 0, -3.6, 0 }, { 3.6, 0, 1 }, { 0, 3.6, 0 }, { -3.6, 0, 1 } } do
		local size = if beam[3] == 1 then Vector3.new(0.6, 0.6, 7.2) else Vector3.new(7.2, 0.6, 0.6)
		newPart(model, `Nuki{index}`, size, cf * CFrame.new(beam[1], h * 0.45, beam[2]), wood, Enum.Material.Wood).CastShadow =
			false
	end
	newPart(model, "Yuka", Vector3.new(9, 0.8, 9), cf * CFrame.new(0, h, 0), wood, Enum.Material.WoodPlanks)
	for index, rail in { { 0, -4.3, 0 }, { 4.3, 0, 1 }, { 0, 4.3, 0 }, { -4.3, 0, 1 } } do
		local size = if rail[3] == 1 then Vector3.new(0.4, 2.2, 9) else Vector3.new(9, 2.2, 0.4)
		newPart(model, `Te{index}`, size, cf * CFrame.new(rail[1], h + 1.5, rail[2]), wood, Enum.Material.WoodPlanks)
	end
	if not yake then
		for index, post in { { -4, -4 }, { 4, -4 }, { 4, 4 }, { -4, 4 } } do
			newPart(
				model,
				`Bashira{index}`,
				Vector3.new(0.5, 4.6, 0.5),
				cf * CFrame.new(post[1], h + 2.7, post[2]),
				wood,
				Enum.Material.Wood
			).CastShadow =
				false
		end
		kasa(kumi, model, "Yane", (cf * CFrame.new(0, h + 4.8, 0)).Position, 13.5, 4.6, IRO.Wara, Enum.Material.Fabric)
		hi(kumi, model, (cf * CFrame.new(0, h + 2.4, 0)).Position, 0.8, 22)
		if m.kyoten then
			local poleBase = (cf * CFrame.new(0, h + 9, 0)).Position
			tate(model, "Sao", poleBase, poleBase.Y + 6, 0.3, { 40, 32, 28 }, Enum.Material.Wood)
			local cloth = newPart(
				model,
				"Hata",
				Vector3.new(0.12, 3, 2.4),
				cf * CFrame.new(0, h + 13.5, 1.3),
				gunIro(m),
				Enum.Material.Fabric
			)
			iroTag(cloth, m.kyoten)
		end
	else
		hi(kumi, model, (cf * CFrame.new(0, h - 2, 0)).Position, 3.6, 0)
		hi(kumi, model, (cf * CFrame.new(1.5, h * 0.5, -1)).Position, 2.6, 0)
		hi(kumi, model, (cf * CFrame.new(-2, 2, 1.5)).Position, 2.8, 48)
		otoOf(kumi, model:FindFirstChild("Yuka") :: BasePart, OTO.Hi, 0.6, 220)
		newPart(
			model,
			"Ochi",
			Vector3.new(0.9, 0.9, 11),
			CFrame.new(base + Vector3.new(4, 0.4, 2)) * CFrame.Angles(0, 0.7, 0.2),
			wood,
			Enum.Material.Wood
		)
	end
end

BUILD.Yagura = function(kumi, model, m, base)
	yaguraOf(kumi, model, m, base, false)
end

BUILD.YaguraYake = function(kumi, model, m, base)
	yaguraOf(kumi, model, m, base, true)
end

local function minkaOf(kumi: Kumi, model: Model, m: Mono, base: Vector3, yake: boolean)
	-- cf の +X が表（道の側）。奥行き d は X、幅 w は Z、棟は Z に沿う
	local s = m.s
	local w, d, h = 16 * s, 11 * s, 7 * s
	local cf = yokoCF(base, m.yaw)
	local kabe = if yake then { 40, 34, 30 } else IRO.Kabe
	newPart(
		model,
		"Ishizue",
		Vector3.new(d + 0.6, 1, w + 0.6),
		cf * CFrame.new(0, 0.3, 0),
		{ 90, 88, 84 },
		Enum.Material.Slate
	)
	newPart(model, "Kabe", Vector3.new(d, h, w), cf * CFrame.new(0, 0.8 + h / 2, 0), kabe, Enum.Material.Plaster)
	for index, post in { { -d / 2, -w / 2 }, { d / 2, -w / 2 }, { d / 2, w / 2 }, { -d / 2, w / 2 } } do
		newPart(
			model,
			`Hashira{index}`,
			Vector3.new(0.8, h, 0.8),
			cf * CFrame.new(post[1], 0.8 + h / 2, post[2]),
			IRO.KiKoge,
			Enum.Material.Wood
		).CastShadow =
			false
	end
	local roofH = 5.5 * s
	local roofY = 0.8 + h + roofH / 2
	local roofColor = if yake then IRO.KiKoge else IRO.Wara
	for index, sign in { 1, -1 } do
		if yake and index == 2 then
			continue
		end
		-- くさびの前（-Z）の斜面を外へ向け、縦の面を棟にそろえる
		newPart(
			model,
			`Yane{index}`,
			Vector3.new(w + 3, roofH, d / 2 + 1.6),
			cf * CFrame.new(sign * (d / 4 + 0.8), roofY, 0) * CFrame.Angles(0, -sign * math.pi / 2, 0),
			roofColor,
			Enum.Material.Grass,
			Enum.PartType.Wedge
		)
	end
	if not yake then
		local mado = newPart(
			model,
			"Mado",
			Vector3.new(0.2, 1.6 * s, 2.6 * s),
			cf * CFrame.new(d / 2 + 0.05, 0.8 + h * 0.55, w * 0.22),
			IRO.Akari,
			Enum.Material.Neon
		)
		mado.CastShadow = false
		newPart(
			model,
			"To",
			Vector3.new(0.3, 5 * s, 3 * s),
			cf * CFrame.new(d / 2 + 0.08, 0.8 + 2.5 * s, -w * 0.18),
			IRO.KiKoge,
			Enum.Material.WoodPlanks
		).CastShadow =
			false
	else
		hi(kumi, model, (cf * CFrame.new(0, h, -2)).Position, 3, 40)
		hi(kumi, model, (cf * CFrame.new(1, h * 0.6, 3)).Position, 2.2, 0)
		otoOf(kumi, model:FindFirstChild("Kabe") :: BasePart, OTO.Hi, 0.45, 180)
	end
end

BUILD.Minka = function(kumi, model, m, base)
	minkaOf(kumi, model, m, base, false)
end

BUILD.MinkaYake = function(kumi, model, m, base)
	minkaOf(kumi, model, m, base, true)
end

BUILD.Gojunoto = function(kumi, model, m, base)
	local cf = yokoCF(base, m.yaw)
	newPart(model, "Kidan", Vector3.new(19, 1.6, 19), cf * CFrame.new(0, 0.5, 0), IRO.Ishi, Enum.Material.Slate)
	local y = 1.3
	for tier = 0, 4 do
		local body = 12 - 1.5 * tier
		local bh = 5.2 - 0.2 * tier
		newPart(
			model,
			`Jiku{tier + 1}`,
			Vector3.new(body, bh, body),
			cf * CFrame.new(0, y + bh / 2, 0),
			{ 128, 52, 38 },
			Enum.Material.Wood
		)
		y += bh
		kasa(
			kumi,
			model,
			`Yane{tier + 1}`,
			(cf * CFrame.new(0, y - 0.6, 0)).Position,
			22 - 2.4 * tier,
			3.4,
			IRO.Kawara,
			Enum.Material.Slate
		)
		y += 2.2
	end
	tate(model, "Sorin", (cf * CFrame.new(0, y - 0.5, 0)).Position, y + 14, 0.6, { 70, 64, 52 }, Enum.Material.Metal)
	for ring = 1, 5 do
		newPart(
			model,
			`Wa{ring}`,
			Vector3.new(0.4, 1.8 - ring * 0.12, 1.8 - ring * 0.12),
			cf * CFrame.new(0, y + 2 + ring * 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			{ 70, 64, 52 },
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		).CastShadow =
			false
	end
	if kumi.effects then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 180, 110)
		light.Range = 16
		light.Brightness = 1
		light.Shadows = false
		light.Parent = model:FindFirstChild("Jiku1")
	end
end

local function toriiOf(model: Model, m: Mono, base: Vector3)
	local s = m.s
	local h = 22 * s
	local half = 12 * s
	local cf = yokoCF(base, m.yaw)
	for index, side in { -1, 1 } do
		local foot = (cf * CFrame.new(0, 0, side * half)).Position
		tate(model, `Hashira{index}`, foot - Vector3.new(0, 1, 0), base.Y + h, 1.8 * s, IRO.Shu, Enum.Material.Wood)
		tate(
			model,
			`Nemaki{index}`,
			foot - Vector3.new(0, 1, 0),
			base.Y + 1.6 * s,
			2.3 * s,
			IRO.Kuro,
			Enum.Material.Wood
		)
	end
	newPart(
		model,
		"Nuki",
		Vector3.new(1.3 * s, 1.3 * s, half * 2 + 5 * s),
		cf * CFrame.new(0, h * 0.74, 0),
		IRO.Shu,
		Enum.Material.Wood
	)
	newPart(
		model,
		"Gakuzuka",
		Vector3.new(1.2 * s, h * 0.2, 1.2 * s),
		cf * CFrame.new(0, h * 0.86, 0),
		IRO.Shu,
		Enum.Material.Wood
	)
	newPart(
		model,
		"Shimaki",
		Vector3.new(2 * s, 1.2 * s, half * 2 + 6 * s),
		cf * CFrame.new(0, h + 0.4 * s, 0),
		IRO.Shu,
		Enum.Material.Wood
	)
	newPart(
		model,
		"Kasagi",
		Vector3.new(2.4 * s, 1.5 * s, half * 2 + 2 * s),
		cf * CFrame.new(0, h + 1.7 * s, 0),
		IRO.Kuro,
		Enum.Material.Wood
	)
	for index, side in { -1, 1 } do
		newPart(
			model,
			`Hana{index}`,
			Vector3.new(2.4 * s, 1.5 * s, 5 * s),
			cf * CFrame.new(0, h + 2.1 * s, side * (half + 3.2 * s)) * CFrame.Angles(side * 0.16, 0, 0),
			IRO.Kuro,
			Enum.Material.Wood
		)
	end
end

BUILD.Torii = function(_kumi, model, m, base)
	toriiOf(model, m, base)
end

BUILD.ToriiKo = function(_kumi, model, m, base)
	toriiOf(model, m, base)
end

BUILD.Hokora = function(kumi, model, m, base)
	local cf = yokoCF(base, m.yaw)
	newPart(model, "Kidan", Vector3.new(7, 1.4, 7), cf * CFrame.new(0, 0.4, 0), IRO.Ishi, Enum.Material.Slate)
	newPart(model, "Yashiro", Vector3.new(3.6, 4, 4), cf * CFrame.new(0, 3.1, 0), { 120, 84, 54 }, Enum.Material.Wood)
	for index, sign in { 1, -1 } do
		newPart(
			model,
			`Yane{index}`,
			Vector3.new(6, 2.2, 3),
			cf * CFrame.new(sign * 1.45, 6.2, 0) * CFrame.Angles(0, if sign > 0 then -math.pi / 2 else math.pi / 2, 0),
			{ 62, 52, 46 },
			Enum.Material.WoodPlanks,
			Enum.PartType.Wedge
		)
	end
	local akari =
		newPart(model, "Akari", Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(1.9, 2.6, 0), IRO.Akari, Enum.Material.Neon)
	akari.CastShadow = false
	if kumi.effects then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 186, 120)
		light.Range = 12
		light.Brightness = 1.2
		light.Parent = akari
	end
end

BUILD.Taiko = function(_kumi, model, m, base)
	local s = m.s
	local cf = yokoCF(base, m.yaw)
	for index, side in { -1, 1 } do
		newPart(
			model,
			`Dai{index}`,
			Vector3.new(0.6, 4.4 * s, 3.2 * s),
			cf * CFrame.new(side * 2.3 * s, 2.2 * s, 0),
			IRO.Ki,
			Enum.Material.Wood
		)
	end
	newPart(
		model,
		"Do",
		Vector3.new(3.6 * s, 4.2 * s, 4.2 * s),
		cf * CFrame.new(0, 4.4 * s, 0),
		{ 140, 60, 40 },
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	)
	for index, side in { -1, 1 } do
		newPart(
			model,
			`Kawa{index}`,
			Vector3.new(0.2, 4.3 * s, 4.3 * s),
			cf * CFrame.new(side * 1.85 * s, 4.4 * s, 0),
			{ 222, 206, 172 },
			Enum.Material.Leather,
			Enum.PartType.Cylinder
		).CastShadow =
			false
	end
end

BUILD.Hyoro = function(_kumi, model, m, base)
	local cf = yokoCF(base, m.yaw)
	for index, spot in { { -0.9, 0.85, 0 }, { 0.9, 0.85, 0 }, { 0, 2.3, 0 }, { -0.9, 0.85, 2.8 } } do
		newPart(
			model,
			`Tawara{index}`,
			Vector3.new(2.6, 1.7, 1.7),
			cf * CFrame.new(spot[3], spot[2], spot[1]) * CFrame.Angles(0, 0, 0),
			IRO.Tawara,
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
	end
	newPart(
		model,
		"Taru",
		Vector3.new(2.6, 2.2, 2.2),
		cf * CFrame.new(3.2, 1.3, -2) * CFrame.Angles(0, 0, math.pi / 2),
		{ 120, 85, 55 },
		Enum.Material.WoodPlanks,
		Enum.PartType.Cylinder
	)
end

BUILD.Ya = function(_kumi, model, m, base)
	local rand = randOf(m.seed, 13, 5)
	for index = 1, m.s do
		local angle = rand() * math.pi * 2
		local r = if index == 1 then 0 else 0.8 + rand() * 1.2
		local foot = base + Vector3.new(math.cos(angle) * r, -0.5, math.sin(angle) * r)
		-- 飛んできた向き（yaw）へ矢羽根を倒す。傾きは 15〜35 度くらい
		local lean = 0.25 + rand() * 0.45
		local azimuth = m.yaw + (rand() - 0.5) * 0.6
		local tilt = Vector3.new(math.cos(azimuth) * lean, 1, math.sin(azimuth) * lean).Unit
		local top = foot + tilt * 3.4
		local mid = (foot + top) / 2
		newPart(
			model,
			`Ya{index}`,
			Vector3.new(3.4, 0.16, 0.16),
			CFrame.lookAt(mid, top) * CFrame.Angles(0, math.pi / 2, 0),
			{ 70, 56, 40 },
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		).CastShadow =
			false
		newPart(
			model,
			`Hane{index}`,
			Vector3.new(0.05, 0.8, 0.4),
			CFrame.lookAt(top - tilt * 0.5, top + tilt),
			if (m.seed + index) % 2 == 0 then { 220, 214, 200 } else { 150, 40, 34 },
			Enum.Material.Fabric
		).CastShadow =
			false
	end
end

BUILD.Taimatsu = function(kumi, model, m, base)
	tate(model, "Sao", base - Vector3.new(0, 0.5, 0), base.Y + 3.5, 0.3, { 50, 38, 30 }, Enum.Material.Wood).CastShadow =
		false
	local flame = newPart(
		model,
		"Honoo",
		Vector3.one * 1.1,
		CFrame.new(base + Vector3.new(0, 4, 0)),
		{ 255, 150, 60 },
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	flame.CastShadow = false
	if kumi.effects and m.seed % 3 == 0 then
		hi(kumi, model, base + Vector3.new(0, 4.4, 0), 0.45, 0)
	end
end

BUILD.Takibi = function(kumi, model, m, base)
	for index = 0, 2 do
		local angle = m.yaw + index * math.pi / 3
		newPart(
			model,
			`Maki{index + 1}`,
			Vector3.new(3.6, 0.7, 0.7),
			CFrame.new(base + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, angle, 0.15),
			{ 60, 42, 30 },
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		).CastShadow =
			false
	end
	hi(kumi, model, base + Vector3.new(0, 1.4, 0), 1.6, if m.seed % 2 == 0 then 26 else 0)
end

BUILD.Kemuri = function(kumi, model, m, base)
	kemuriOf(kumi, model, base, m.s, m.s >= 0.8)
end

BUILD.Kiri = function(kumi, model, _m, base)
	kiriOf(kumi, model, base)
end

-- 置く物の一覧を、種類ごとのフォルダーに組む（親なし）。center は区画の中心（ワールド）
function Iga1Keshiki.build(list: { Mono }, kumi: Kumi): { Folder }
	local folders: { [string]: Folder } = {}
	local order: { string } = {}
	local counts: { [string]: number } = {}
	for _, m in list do
		local group = if m.kind == "Sugi"
				or m.kind == "Matsu"
				or m.kind == "Momiji"
				or m.kind == "Take"
			then `Mori{math.floor((counts.Mori or 0) / 120) + 1}`
			else m.kind
		if group:sub(1, 4) == "Mori" then
			counts.Mori = (counts.Mori or 0) + 1
		end
		local folder = folders[group]
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = group
			folders[group] = folder
			table.insert(order, group)
		end
		counts[m.kind] = (counts[m.kind] or 0) + 1
		local model = newModel(`{m.kind}{counts[m.kind]}`, folder)
		local base = Vector3.new(kumi.center.X + m.x, m.y, kumi.center.Z + m.z)
		local builder = BUILD[m.kind]
		if builder then
			builder(kumi, model, m, base)
		end
		if m.kind == "Gojunoto" or m.kind == "Torii" or m.kind == "YaguraYake" or m.kind == "Yagura" then
			pcall(function()
				(model :: any).LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
			end)
		end
	end
	local result: { Folder } = {}
	for _, name in order do
		table.insert(result, folders[name])
	end
	return result
end

----------------------------------------------------------------------------------------------------------------------
-- 地形を描く（Studio だけ）

local function chikeiIro(terrain: any)
	local colors = {
		Grass = { 100, 126, 66 },
		LeafyGrass = { 78, 102, 54 },
		Ground = { 112, 94, 72 },
		Rock = { 112, 106, 98 },
		Slate = { 92, 90, 86 },
		Mud = { 70, 58, 46 },
		Sand = { 126, 118, 104 },
	}
	for name, color in colors do
		terrain:SetMaterialColor((Enum.Material :: any)[name], rgb(color))
	end
	terrain.WaterColor = Color3.fromRGB(38, 66, 74)
	terrain.WaterTransparency = 0.55
	terrain.WaterReflectance = 0.6
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 6
end

local function chunkRegion(center: Vector3, lx: number, lz: number, y0: number, y1: number): Region3
	return Region3.new(
		Vector3.new(center.X + lx, y0, center.Z + lz),
		Vector3.new(center.X + lx + CHUNK, y1, center.Z + lz + CHUNK)
	):ExpandToGrid(4)
end

-- 1 つの塊（CHUNK 四方）を描く。描いた（地形のある）列の数を返す
local function writeChunk(ctx: Ctx, terrain: any, center: Vector3, lx: number, lz: number): number
	local n = CHUNK // 4
	local hs: { { number } } = {}
	local ms: { { number? } } = {}
	local ds: { { number } } = {}
	for i = 0, n + 1 do
		hs[i] = {}
		ms[i] = {}
		ds[i] = {}
		for j = 0, n + 1 do
			local x, z = lx + (i - 1) * 4 + 2, lz + (j - 1) * 4 + 2
			local h, mizu = Iga1Keshiki.takasa(ctx, x, z)
			hs[i][j] = h
			ms[i][j] = mizu
			if i >= 1 and i <= n and j >= 1 and j <= n then
				ds[i][j] = Iga1Keshiki.kyori(ctx, x, z)
			end
		end
	end
	local top = 4
	local anyOutside = false
	for i = 1, n do
		for j = 1, n do
			top = math.max(top, hs[i][j], ms[i][j] or 0)
			local x, z = lx + (i - 1) * 4 + 2, lz + (j - 1) * 4 + 2
			if not inYuka(ctx, x, z) then
				anyOutside = true
			end
		end
	end
	local y0 = if anyOutside then CHIKEI.soko else 0
	local y1 = math.ceil((top + 1) / 4) * 4
	local layers = (y1 - y0) // 4
	local mats = {}
	local occs = {}
	local filled = 0
	for i = 1, n do
		mats[i] = {}
		occs[i] = {}
		for k = 1, layers do
			mats[i][k] = {}
			occs[i][k] = {}
		end
		for j = 1, n do
			local x, z = lx + (i - 1) * 4 + 2, lz + (j - 1) * 4 + 2
			local inside = inYuka(ctx, x, z)
			local h = hs[i][j]
			local mizu = ms[i][j]
			if inside and h < 1 then
				h = 0
			end
			local kx = (hs[i + 1][j] - hs[i - 1][j]) / 8
			local kz = (hs[i][j + 1] - hs[i][j - 1]) / 8
			local slope = math.sqrt(kx * kx + kz * kz)
			local topMat = (Enum.Material :: any)[Iga1Keshiki.zairyo(x, z, h, slope, ds[i][j], mizu)]
			if h > 0 or mizu or not inside then
				filled += 1
			end
			for k = 1, layers do
				local ya = y0 + (k - 1) * 4
				local yb = ya + 4
				local material = Enum.Material.Air
				local occ = 0
				if inside and yb <= 0 then
					material = Enum.Material.Air
				elseif h >= yb then
					occ = 1
					material = if yb > h - 4
						then topMat
						elseif yb > h - 10 then Enum.Material.Ground
						else Enum.Material.Rock
				elseif h > ya then
					occ = (h - ya) / 4
					material = topMat
				elseif mizu and mizu > ya then
					occ = math.min((mizu - ya) / 4, 1)
					material = Enum.Material.Water
				end
				mats[i][k][j] = material
				occs[i][k][j] = occ
			end
		end
	end
	if filled == 0 then
		return 0
	end
	terrain:WriteVoxels(chunkRegion(center, lx, lz, y0, y1), 4, mats, occs)
	return filled
end

local function chunkList(): { { number } }
	local list = {}
	for lx = CHIKEI.minX, CHIKEI.maxX - CHUNK, CHUNK do
		for lz = CHIKEI.minZ, CHIKEI.maxZ - CHUNK, CHUNK do
			table.insert(list, { lx, lz })
		end
	end
	return list
end

local function clearChikei(terrain: any, center: Vector3, onStep: (number, number) -> ())
	local list = chunkList()
	for index, chunk in list do
		terrain:FillRegion(chunkRegion(center, chunk[1], chunk[2], CHIKEI.soko - 8, 720), 4, Enum.Material.Air)
		if index % 24 == 0 then
			onStep(index, #list)
		end
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Studio で流す

-- 目印から配置の計算の入力を読む（ローカル座標）。足りなければ問題を返す
local function siteOf(): (any?, string?)
	local stages = workspace:FindFirstChild("Stages")
	local kukaku = stages and stages:FindFirstChild(KUKAKU)
	local mejirushi = kukaku and kukaku:FindFirstChild("Mejirushi")
	local floor = kukaku and kukaku:FindFirstChild("Floor")
	if not (kukaku and mejirushi and floor and floor:IsA("BasePart")) then
		return nil, `Workspace.Stages.{KUKAKU} の Mejirushi か Floor が無い`
	end
	local function local3(p: Vector3): (number, number)
		return p.X - CENTER_X, p.Z
	end
	local kyoten = {}
	local igaOf: { [string]: boolean } = {}
	local kyotenFolder = mejirushi:FindFirstChild("Kyoten")
	for _, part in if kyotenFolder then kyotenFolder:GetChildren() else {} do
		if part:IsA("BasePart") then
			local x, z = local3(part.Position)
			local right = part.CFrame.XVector
			table.insert(kyoten, {
				id = part.Name,
				x = x,
				z = z,
				ux = right.X,
				uz = right.Z,
				sizeX = part.Size.X,
				sizeZ = part.Size.Z,
			})
			igaOf[part.Name] = part.Color.B > part.Color.R
		end
	end
	local tsunagari = {}
	local tsunagariFolder = mejirushi:FindFirstChild("Tsunagari")
	for _, route in if tsunagariFolder then tsunagariFolder:GetChildren() else {} do
		local a, b = route:GetAttribute("KyotenA"), route:GetAttribute("KyotenB")
		if type(a) == "string" and type(b) == "string" then
			local points = {}
			for _, child in route:GetChildren() do
				local index = tonumber(child.Name)
				if index and child:IsA("BasePart") then
					local x, z = local3(child.Position)
					table.insert(points, { index = index, x = x, z = z })
				end
			end
			table.sort(points, function(p, q)
				return p.index < q.index
			end)
			local keiyuten = {}
			for _, point in points do
				table.insert(keiyuten, { x = point.x, z = point.z })
			end
			table.insert(tsunagari, { kyotenA = a, kyotenB = b, keiyuten = keiyuten })
		end
	end
	local function chiten(folderName: string): { any }
		local result = {}
		local folder = mejirushi:FindFirstChild(folderName)
		for _, part in if folder then folder:GetChildren() else {} do
			if part:IsA("BasePart") then
				local x, z = local3(part.Position)
				table.insert(result, {
					id = part.Name,
					x = x,
					z = z,
					kyotenA = part:GetAttribute("KyotenA"),
					kyotenB = part:GetAttribute("KyotenB"),
				})
			end
		end
		table.sort(result, function(p, q)
			return p.id < q.id
		end)
		return result
	end
	local daikakei: { Rect } = {}
	local daikakeiFolder = mejirushi:FindFirstChild("DaikakeiChiiki")
	for _, part in if daikakeiFolder then daikakeiFolder:GetChildren() else {} do
		if part:IsA("BasePart") then
			local x, z = local3(part.Position)
			local look = part.CFrame.LookVector
			table.insert(
				daikakei,
				{ x = x, z = z, ux = look.X, uz = look.Z, hu = part.Size.Z / 2, hv = part.Size.X / 2 }
			)
		end
	end
	local rakuseki = {}
	for _, item in chiten("RakusekiChiten") do
		if type(item.kyotenA) == "string" and type(item.kyotenB) == "string" then
			table.insert(rakuseki, item)
		end
	end
	local bounds = mejirushi:FindFirstChild("Bounds")
	local floorPart = floor :: BasePart
	local yuka = {
		halfX = floorPart.Size.X / 2,
		minZ = floorPart.Position.Z - floorPart.Size.Z / 2,
		maxZ = floorPart.Position.Z + floorPart.Size.Z / 2,
	}
	if math.abs(floorPart.Position.X - CENTER_X) > 1 then
		return nil, `床の中心の x が {floorPart.Position.X}（{CENTER_X} のはず）`
	end
	return {
		kukaku = kukaku,
		bounds = bounds,
		floorTop = floorPart.Position.Y + floorPart.Size.Y / 2,
		nyuryoku = {
			kyoten = kyoten,
			tsunagari = tsunagari,
			shutsugeki = chiten("ShutsugekiChiten"),
			taihi = chiten("TaihiChiten"),
			rakuseki = rakuseki,
		},
		daikakei = daikakei,
		yuka = yuka,
		igaOf = igaOf,
	},
		nil
end

local function now(): string
	local t = os.date("*t") :: any
	return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
end

local function hokanOf(): Folder
	local ServerStorage = game:GetService("ServerStorage")
	local folder = ServerStorage:FindFirstChild(HOKAN)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = HOKAN
		folder.Parent = ServerStorage
	end
	return folder :: Folder
end

local function kasaMaker(): (() -> BasePart)?
	local AssetService = game:GetService("AssetService")
	local ok, proto = pcall(function()
		return (AssetService :: any):CreateMeshPartAsync((Content :: any).fromUri(KASA_MESH))
	end)
	if not ok then
		ok, proto = pcall(function()
			return (AssetService :: any):CreateMeshPartAsync(KASA_MESH)
		end)
	end
	if not ok or not proto then
		warn(`[Iga1Keshiki] 笠のメッシュを作れず、四角の部品で代える: {proto}`)
		return nil
	end
	local part = proto :: MeshPart
	part.CastShadow = true
	pcall(function()
		(part :: any).CollisionFidelity = Enum.CollisionFidelity.Box
	end)
	return function(): BasePart
		return part:Clone()
	end
end

function Iga1Keshiki.run(mode: string, tameshi: boolean): string
	local RunService = game:GetService("RunService")
	local lines = { `[Iga1Keshiki] 版 {Iga1Keshiki.VERSION}、MODE {mode}{if tameshi then "（TAMESHI）" else ""}` }
	if game.PlaceId ~= Iga1Keshiki.PLACE_ID then
		table.insert(lines, `止めた: プレース ID が {game.PlaceId}（{Iga1Keshiki.PLACE_ID} のはず）`)
		return table.concat(lines, "\n")
	end
	local running = RunService:IsRunning()
	if running and not tameshi then
		table.insert(
			lines,
			"止めた: テストプレイ中。編集中のプレースで流すか、保存せずに試すなら TAMESHI を true にする"
		)
		return table.concat(lines, "\n")
	end
	if not running and tameshi then
		table.insert(
			lines,
			"止めた: TAMESHI が true のまま編集中のプレースで流している（置くと保存される）"
		)
		return table.concat(lines, "\n")
	end
	local site, problem = siteOf()
	if not site then
		table.insert(lines, `止めた: {problem}`)
		return table.concat(lines, "\n")
	end
	local terrain = workspace.Terrain
	local old = site.kukaku:FindFirstChild(FOLDER)
	if old and old:GetAttribute(MARK) == nil then
		table.insert(
			lines,
			`止めた: {FOLDER} がこの道具の印なしである（手で置いた物を上書きしない）`
		)
		return table.concat(lines, "\n")
	end
	local cells = terrain:CountCells()
	local painted = terrain:GetAttribute(CHIKEI_MARK)
	if cells > 0 and painted == nil then
		table.insert(
			lines,
			`止めた: 地形が {cells} マスあり、この道具の描いた印（Terrain の {CHIKEI_MARK}）が無い`
		)
		return table.concat(lines, "\n")
	end
	local center = Vector3.new(CENTER_X, site.floorTop, 0)
	local ctx = Iga1Keshiki.ctxOf(site.nyuryoku, site.daikakei, site.yuka, site.igaOf)
	local list = Iga1Keshiki.haichiOf(ctx)
	local kinds: { [string]: number } = {}
	for _, m in list do
		kinds[m.kind] = (kinds[m.kind] or 0) + 1
	end
	local summary = {}
	for kind, count in kinds do
		table.insert(summary, `{kind} {count}`)
	end
	table.sort(summary)
	table.insert(
		lines,
		`通れる範囲: 四角 {#ctx.hani.shikaku}、壁の部品 {#ctx.kabe}、拠点 {#ctx.kyoten}、つながり {#ctx.routes}`
	)
	table.insert(lines, `置く物 {#list}: {table.concat(summary, "、")}`)
	if #ctx.hani.mondai > 0 then
		table.insert(lines, `通れる範囲の問題: {table.concat(ctx.hani.mondai, " / ")}`)
	end
	if mode == "check" then
		table.insert(lines, "確かめただけ（何も変えていない）")
		return table.concat(lines, "\n")
	end
	local stamp = now()
	if mode == "remove" then
		if old then
			local backup = Instance.new("Folder")
			backup.Name = stamp
			backup.Parent = hokanOf()
			old.Parent = backup
			table.insert(lines, `{FOLDER} を ServerStorage.{HOKAN}.{stamp} へ移した`)
		end
		if painted ~= nil then
			clearChikei(terrain, center, function() end)
			terrain:SetAttribute(CHIKEI_MARK, nil)
			table.insert(lines, "この道具の描いた範囲の地形を消した")
		end
		return table.concat(lines, "\n")
	end
	-- 置く。重い所は少しずつ進め、Keshiki の Attribute に進み具合を書く
	local chikeiDake = mode == "chikei"
	if chikeiDake and not old then
		table.insert(
			lines,
			`止めた: MODE chikei は、景色（{FOLDER}）を置いた後で地形だけを描き直すときに使う`
		)
		return table.concat(lines, "\n")
	end
	local folder = if chikeiDake then old :: Folder else Instance.new("Folder")
	if not chikeiDake then
		folder.Name = FOLDER
		folder:SetAttribute(MARK, Iga1Keshiki.VERSION)
		folder:SetAttribute(KAI, stamp)
	end
	folder:SetAttribute(JOTAI, "組み立て")
	task.spawn(function()
		local ok, err = pcall(function()
			if not chikeiDake then
				local kumi: Kumi = { center = center, kasa = kasaMaker(), effects = true }
				local groups = Iga1Keshiki.build(list, kumi)
				local parts = 0
				for _, group in groups do
					for _, d in group:GetDescendants() do
						if d:IsA("BasePart") then
							parts += 1
						end
					end
				end
				folder:SetAttribute(KAZU, parts)
				if old then
					local backup = Instance.new("Folder")
					backup.Name = stamp
					backup.Parent = hokanOf()
					old.Parent = backup
				end
				folder.Parent = site.kukaku
				for index, group in groups do
					group.Parent = folder
					folder:SetAttribute(JOTAI, `置く {index}/{#groups}`)
					task.wait()
				end
			end
			if mode == "buhin" then
				folder:SetAttribute(JOTAI, "済")
				return
			end
			if painted ~= nil then
				clearChikei(terrain, center, function(i, total)
					folder:SetAttribute(JOTAI, `地形を消す {i}/{total}`)
					task.wait()
				end)
			end
			chikeiIro(terrain)
			terrain:SetAttribute(CHIKEI_MARK, Iga1Keshiki.VERSION)
			local chunks = chunkList()
			local columns = 0
			for index, chunk in chunks do
				columns += writeChunk(ctx, terrain, center, chunk[1], chunk[2])
				if index % 4 == 0 then
					folder:SetAttribute(JOTAI, `地形 {index}/{#chunks}`)
					task.wait()
				end
			end
			folder:SetAttribute("Iga1KeshikiChikeiRetsu", columns)
			folder:SetAttribute(JOTAI, "済")
		end)
		if not ok then
			folder:SetAttribute(JOTAI, `失敗: {err}`)
			warn(`[Iga1Keshiki] 失敗: {err}`)
		end
	end)
	table.insert(
		lines,
		`置き始めた（Workspace.Stages.{KUKAKU}.{FOLDER} の {JOTAI} が「済」になるまで待つ）`
	)
	if old and not chikeiDake then
		table.insert(lines, `前の {FOLDER} は ServerStorage.{HOKAN}.{stamp} へ移す`)
	end
	return table.concat(lines, "\n")
end

if game == nil then
	-- Lune の検査から読んだとき
	return Iga1Keshiki
end

return Iga1Keshiki.run(MODE, TAMESHI)
