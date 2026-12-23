--!strict
-- カメラから自分の体を遮る蔵の部品を、本人の画面でだけ透かす計算（#184 の PM判断 2026-11-11 の案 B。切れば元に戻る比較）。
-- 値は Config.luau の KuraSukashi 節。描くのはクライアントの KuraSukashiController。通行・敵味方の動き・プレースは変えない。
-- Roblox の API は使わない。
--
-- - 蔵の部品は CanQuery を切ってあり、workspace:Raycast に当たらない。部品の箱（中心・向き・半分の大きさ）と、
--   カメラから体の点への線分が交わるかを数で確かめる。体が蔵の中にいるときも、線分の端が箱の中にあるので同じ計算で拾う
-- - WedgePart（屋根・妻・庇）も箱として扱う（斜めに欠けた側を通る線も遮ると数える）
-- - 1 棟の部品をまとめた箱（ワールドの軸に沿う）で先に絞り、当たった棟だけ部品ごとに確かめる
-- - 箱を体の側へ膨らませない（体のすぐ後ろの蔵を透かさないため）。体の幅は、体の点を横にも置いて見る（tenOf）
-- - 近くの敵が蔵の中にいるときは、その敵の点も体の点に足して同じ計算で透かす（#239。敵味方は蔵を通り抜けるので、壁の中の敵が
--   見えないまま残っていた）。蔵の外の敵の点は足さない（蔵の向こうの敵では透かさない）
-- - 遮らなくなっても ModoshiMachi 秒は透かしたまま待ち、その後 Hayasa で戻す（出入りと角でちらつかせない）

local KuraSukashi = {}

export type Vec = { x: number, y: number, z: number }

-- 向きのある箱。x・y・z は箱の軸（長さ 1）、h は軸ごとの半分の大きさ
export type Hako = { c: Vec, x: Vec, y: Vec, z: Vec, h: Vec }

-- 1 棟。soto は部品をまとめた箱、buhin は部品の箱を返す（当たった棟だけ呼ぶ。戸は動くので、確かめるときの形を返す）
-- issho は、部品のどれか 1 つが遮れば全部を遮ると数える（陣幕。布だけ透けて帯と紋が宙に残らないように）
export type Mune = { soto: Hako, buhin: () -> { Hako }, issho: boolean? }

-- 体の点の置き方。Yoko はカメラから見た右（スタッド）、Takasa は体の中心からの高さ
export type Ten = { Yoko: number, Takasa: number }

export type Hyo = {
	Tomeido: number,
	Hayasa: number,
	ModoshiMachi: number,
}

local JIKU_X: Vec = { x = 1, y = 0, z = 0 }
local JIKU_Y: Vec = { x = 0, y = 1, z = 0 }
local JIKU_Z: Vec = { x = 0, y = 0, z = 1 }
-- 線分が軸にほぼ平行と見る長さ
local HEIKO = 1e-9

local function dot(a: Vec, b: Vec): number
	return a.x * b.x + a.y * b.y + a.z * b.z
end

-- 点 p を箱の軸で測った位置
local function uchi(hako: Hako, p: Vec): (number, number, number)
	local rel = { x = p.x - hako.c.x, y = p.y - hako.c.y, z = p.z - hako.c.z }
	return dot(rel, hako.x), dot(rel, hako.y), dot(rel, hako.z)
end

-- 点が箱の中か（面の上も中に数える）
function KuraSukashi.tenNaka(hako: Hako, p: Vec): boolean
	local x, y, z = uchi(hako, p)
	return math.abs(x) <= hako.h.x and math.abs(y) <= hako.h.y and math.abs(z) <= hako.h.z
end

-- 1 つの軸で、線分の残っている範囲 [t0, t1] を箱の厚みで切る。残らなければ nil
local function kiru(a: number, b: number, h: number, t0: number, t1: number): (number?, number)
	local d = b - a
	if math.abs(d) < HEIKO then
		if math.abs(a) > h then
			return nil, 0
		end
		return t0, t1
	end
	local hairu = (-h - a) / d
	local deru = (h - a) / d
	if hairu > deru then
		hairu, deru = deru, hairu
	end
	t0 = math.max(t0, hairu)
	t1 = math.min(t1, deru)
	if t0 > t1 then
		return nil, 0
	end
	return t0, t1
end

-- 線分 a→b が箱と交わるか。端が箱の中にあるとき（片方でも両方でも）も交わると数える
function KuraSukashi.senbunKosa(hako: Hako, a: Vec, b: Vec): boolean
	local ax, ay, az = uchi(hako, a)
	local bx, by, bz = uchi(hako, b)
	local t0: number?, t1 = 0, 1
	t0, t1 = kiru(ax, bx, hako.h.x, t0 :: number, t1)
	if t0 == nil then
		return false
	end
	t0, t1 = kiru(ay, by, hako.h.y, t0, t1)
	if t0 == nil then
		return false
	end
	t0, t1 = kiru(az, bz, hako.h.z, t0, t1)
	return t0 ~= nil
end

-- 箱をまとめて、ワールドの軸に沿う 1 つの箱にする。yoyu（スタッド）だけ外へ広げる。箱が無ければ nil
function KuraSukashi.matomeru(hako: { Hako }, yoyu: number): Hako?
	if #hako == 0 then
		return nil
	end
	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
	for _, item in hako do
		local hx = math.abs(item.x.x) * item.h.x + math.abs(item.y.x) * item.h.y + math.abs(item.z.x) * item.h.z
		local hy = math.abs(item.x.y) * item.h.x + math.abs(item.y.y) * item.h.y + math.abs(item.z.y) * item.h.z
		local hz = math.abs(item.x.z) * item.h.x + math.abs(item.y.z) * item.h.y + math.abs(item.z.z) * item.h.z
		minX, maxX = math.min(minX, item.c.x - hx), math.max(maxX, item.c.x + hx)
		minY, maxY = math.min(minY, item.c.y - hy), math.max(maxY, item.c.y + hy)
		minZ, maxZ = math.min(minZ, item.c.z - hz), math.max(maxZ, item.c.z + hz)
	end
	return {
		c = { x = (minX + maxX) / 2, y = (minY + maxY) / 2, z = (minZ + maxZ) / 2 },
		x = JIKU_X,
		y = JIKU_Y,
		z = JIKU_Z,
		h = { x = (maxX - minX) / 2 + yoyu, y = (maxY - minY) / 2 + yoyu, z = (maxZ - minZ) / 2 + yoyu },
	}
end

-- 陣幕の部品 soe（帯・紋・串）が付いている布の番号。中心が、yoyu だけ広げた布の箱の中にある最初の布。無ければ nil
function KuraSukashi.nunoOf(nuno: { Hako }, soe: Hako, yoyu: number): number?
	for index, item in nuno do
		local x, y, z = uchi(item, soe.c)
		if math.abs(x) <= item.h.x + yoyu and math.abs(y) <= item.h.y + yoyu and math.abs(z) <= item.h.z + yoyu then
			return index
		end
	end
	return nil
end

-- 体の点。karada は体の中心、migi はカメラから見た右（長さ 1）
function KuraSukashi.tenOf(karada: Vec, migi: Vec, okikata: { Ten }): { Vec }
	local ten: { Vec } = {}
	for _, item in okikata do
		table.insert(ten, {
			x = karada.x + migi.x * item.Yoko,
			y = karada.y + item.Takasa,
			z = karada.z + migi.z * item.Yoko,
		})
	end
	return ten
end

-- 体の点 ten に、まとめた箱の中にいる敵の点を足す（teki は近い順。kazu 体まで）。中に敵がいなければ ten をそのまま返す
function KuraSukashi.tekiWoTasu(mune: Mune, ten: { Vec }, teki: { Vec }, kazu: number): { Vec }
	local tashita = ten
	local nokori = kazu
	for _, p in teki do
		if nokori <= 0 then
			break
		end
		if KuraSukashi.tenNaka(mune.soto, p) then
			if tashita == ten then
				tashita = table.clone(ten)
			end
			table.insert(tashita, p)
			nokori -= 1
		end
	end
	return tashita
end

-- 1 棟の部品のうち、カメラ me から体の点 ten のどれかへの線分を遮る部品（部品の並びと同じ並びの真偽）。
-- まとめた箱に線分が 1 本も当たらなければ nil（部品の箱を作らない）
function KuraSukashi.saegiru(mune: Mune, me: Vec, ten: { Vec }): { boolean }?
	local ataru: { Vec } = {}
	for _, p in ten do
		if KuraSukashi.senbunKosa(mune.soto, me, p) then
			table.insert(ataru, p)
		end
	end
	if #ataru == 0 then
		return nil
	end
	local kekka: { boolean } = {}
	local buhin = mune.buhin()
	for index, hako in buhin do
		kekka[index] = false
		for _, p in ataru do
			if KuraSukashi.senbunKosa(hako, me, p) then
				if mune.issho then
					return table.create(#buhin, true)
				end
				kekka[index] = true
				break
			end
		end
	end
	return kekka
end

-- 体の中心 karada が、その棟の部品のどれかの中にあるか（確認用の状態に出す）
function KuraSukashi.naka(mune: Mune, karada: Vec): boolean
	if not KuraSukashi.tenNaka(mune.soto, karada) then
		return false
	end
	for _, hako in mune.buhin() do
		if KuraSukashi.tenNaka(hako, karada) then
			return true
		end
	end
	return false
end

-- 部品の今の薄さ ima と、戻すまでの残りの待ち machi を dt 秒ぶん進める。saegiru は直近の判定で遮っていたか。
-- 遮っている間は待ちを ModoshiMachi に戻し、遮らなくなってから待ちが切れるまでは Tomeido を保つ。Hayasa は 1 秒に変わる薄さ
function KuraSukashi.susumu(ima: number, machi: number, saegiru: boolean, dt: number, hyo: Hyo): (number, number)
	if saegiru then
		machi = hyo.ModoshiMachi
	else
		machi = math.max(machi - dt, 0)
	end
	local mokuhyo = if saegiru or machi > 0 then hyo.Tomeido else 0
	local haba = hyo.Hayasa * dt
	if ima < mokuhyo then
		return math.min(ima + haba, mokuhyo), machi
	end
	return math.max(ima - haba, mokuhyo), machi
end

return KuraSukashi
