--!strict
-- 障害物の当たり（木の幹・竹束・陣幕・木の柵。本人 2026-12-15「伊賀4、木、策、陣幕などにプレイヤーと敵キャラの当たり判定を
-- 出して、通り抜けられないようにできる？」）の、Roblox に依存しない計算。置くのは ShogaiService、値は Config.luau の Shogai 節。
--
-- - 障害物は上から見た形で持つ。幹は円（Maru）、竹束・陣幕・柵は向きのある長方形（Kaku）
-- - 個体（下忍・上忍・首領・付いてくる人物）は経路を探さずまっすぐ歩くので、次に歩く点（yokeru）で障害物を回り込ませる。
--   行き先までの線分が、体の半径だけ太らせた障害物に、先 mae までにかかったら、円は横へ、長方形は角へ寄り道する。
--   行き先が障害物の中なら、外の一番近い点へ出す（席が障害物にかかっても、押し付けて止まらない）
-- - 探す相手を絞るため、障害物は水平の升目（sakuin）に入れておく

local Shogai = {}

export type Maru = { kind: "Maru", name: string, x: number, z: number, r: number }
-- 中心 (x, z)、長さの向きの単位ベクトル (ux, uz)、長さの向きの半分 hu と厚みの向きの半分 hv
export type Kaku = { kind: "Kaku", name: string, x: number, z: number, ux: number, uz: number, hu: number, hv: number }
export type Mono = Maru | Kaku

export type Sakuin = { masu: number, grid: { [number]: { [number]: { Mono } } }, kazu: number }

-- 幹の形（木のメッシュ 1 つぶん）。高さ H に対する半径 r と、中心から部品の X・Z の軸へのずれ x・z
export type Miki = { r: number, x: number, z: number }

-- 寄り道の角に着いたとみなす距離（これより近い角は選ばず、次の角へ回る）
local TSUITA = 1.5
-- 縁に触れるだけの線をかかったとみなさない幅、外へ出した点を縁から離す幅
local KIWA = 0.01

local function bounds(mono: Mono): (number, number, number, number)
	if mono.kind == "Maru" then
		return mono.x - mono.r, mono.z - mono.r, mono.x + mono.r, mono.z + mono.r
	end
	local ex = math.abs(mono.ux) * mono.hu + math.abs(mono.uz) * mono.hv
	local ez = math.abs(mono.uz) * mono.hu + math.abs(mono.ux) * mono.hv
	return mono.x - ex, mono.z - ez, mono.x + ex, mono.z + ez
end

-- 障害物の並びを、一辺 masu の升目に入れる
function Shogai.sakuin(list: { Mono }, masu: number): Sakuin
	local grid: { [number]: { [number]: { Mono } } } = {}
	for _, mono in list do
		local x0, z0, x1, z1 = bounds(mono)
		for ix = math.floor(x0 / masu), math.floor(x1 / masu) do
			local col = grid[ix]
			if not col then
				col = {}
				grid[ix] = col
			end
			for iz = math.floor(z0 / masu), math.floor(z1 / masu) do
				local cell = col[iz]
				if not cell then
					cell = {}
					col[iz] = cell
				end
				table.insert(cell, mono)
			end
		end
	end
	return { masu = masu, grid = grid, kazu = #list }
end

-- 四角 (x0, z0)〜(x1, z1) にかかる升目の障害物（重なりなし）
function Shogai.chikaku(sakuin: Sakuin, x0: number, z0: number, x1: number, z1: number): { Mono }
	local masu = sakuin.masu
	local seen: { [Mono]: boolean } = {}
	local list: { Mono } = {}
	for ix = math.floor(math.min(x0, x1) / masu), math.floor(math.max(x0, x1) / masu) do
		local col = sakuin.grid[ix]
		if col then
			for iz = math.floor(math.min(z0, z1) / masu), math.floor(math.max(z0, z1) / masu) do
				local cell = col[iz]
				if cell then
					for _, mono in cell do
						if not seen[mono] then
							seen[mono] = true
							table.insert(list, mono)
						end
					end
				end
			end
		end
	end
	return list
end

-- 点 (x, z) を障害物の局所（長さの向き u・厚みの向き v）へ
local function kyokusho(kaku: Kaku, x: number, z: number): (number, number)
	local dx, dz = x - kaku.x, z - kaku.z
	return dx * kaku.ux + dz * kaku.uz, -dx * kaku.uz + dz * kaku.ux
end

-- 点が、hutoru だけ太らせた障害物の中か
function Shogai.naka(mono: Mono, x: number, z: number, hutoru: number): boolean
	if mono.kind == "Maru" then
		local dx, dz = x - mono.x, z - mono.z
		local r = mono.r + hutoru
		return dx * dx + dz * dz < r * r
	end
	local u, v = kyokusho(mono, x, z)
	return math.abs(u) < mono.hu + hutoru and math.abs(v) < mono.hv + hutoru
end

-- (fx, fz) から向き (dx, dz)・長さ len の線分が、hutoru だけ太らせた障害物に入る所（0〜len）。かからなければ nil。
-- 始まりが中にあるときは、外へ向かうなら nil、内へ向かうなら 0
local function kakaru(mono: Mono, fx: number, fz: number, dx: number, dz: number, len: number, hutoru: number): number?
	if mono.kind == "Maru" then
		local ox, oz = fx - mono.x, fz - mono.z
		local r = mono.r + hutoru
		local c = ox * ox + oz * oz - r * r
		local b = ox * dx + oz * dz
		if c < 0 then
			return if b < 0 then 0 else nil
		end
		local disc = b * b - c
		if b >= 0 or disc < 0 then
			return nil
		end
		local t = -b - math.sqrt(disc)
		return if t < len - KIWA then t else nil
	end
	local u0, v0 = kyokusho(mono, fx, fz)
	local du, dv = dx * mono.ux + dz * mono.uz, -dx * mono.uz + dz * mono.ux
	local hu, hv = mono.hu + hutoru, mono.hv + hutoru
	if math.abs(u0) < hu and math.abs(v0) < hv then
		-- 中から: 一番近い辺の外向きへ動くなら抜けられる
		local nu, nv = hu - math.abs(u0), hv - math.abs(v0)
		local soto = if nu < nv then du * math.sign(u0) else dv * math.sign(v0)
		return if soto < 0 then 0 else nil
	end
	local tmin, tmax = 0, len
	for _, jiku in { { u0, du, hu }, { v0, dv, hv } } do
		local p, d, h = jiku[1], jiku[2], jiku[3]
		if math.abs(d) < 1e-9 then
			if math.abs(p) >= h then
				return nil
			end
		else
			local t1, t2 = (-h - p) / d, (h - p) / d
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			tmin, tmax = math.max(tmin, t1), math.min(tmax, t2)
			if tmin > tmax then
				return nil
			end
		end
	end
	return if tmin < len - KIWA then tmin else nil
end

-- 太らせた障害物の外の一番近い点（中でなければそのまま）
local function sotoe(mono: Mono, x: number, z: number, hutoru: number): (number, number)
	if not Shogai.naka(mono, x, z, hutoru) then
		return x, z
	end
	if mono.kind == "Maru" then
		local dx, dz = x - mono.x, z - mono.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < 1e-6 then
			dx, dz, d = 1, 0, 1
		end
		local r = mono.r + hutoru
		return mono.x + dx / d * r, mono.z + dz / d * r
	end
	local u, v = kyokusho(mono, x, z)
	local hu, hv = mono.hu + hutoru, mono.hv + hutoru
	if hu - math.abs(u) < hv - math.abs(v) then
		u = if u < 0 then -hu else hu
	else
		v = if v < 0 then -hv else hv
	end
	return mono.x + u * mono.ux - v * mono.uz, mono.z + u * mono.uz + v * mono.ux
end

-- 点 (x, z) を、近くの障害物（hutoru だけ太らせた）の外へ出す
function Shogai.soto(sakuin: Sakuin, x: number, z: number, hutoru: number): (number, number)
	for _, mono in Shogai.chikaku(sakuin, x - hutoru, z - hutoru, x + hutoru, z + hutoru) do
		x, z = sotoe(mono, x, z, hutoru)
	end
	return x, z
end

-- 体の半径 hankei の個体が (fx, fz) から (tx, tz) へ向かうときに次に歩く点。行き先までの線分が、先 mae までに障害物に
-- かかれば寄り道の点（障害物から hankei + yoyu 離す）を、かからなければ行き先（障害物の中なら外へ出した点）を返す
function Shogai.yokeru(
	sakuin: Sakuin,
	fx: number,
	fz: number,
	tx: number,
	tz: number,
	hankei: number,
	yoyu: number,
	mae: number
): (number, number)
	if sakuin.kazu == 0 then
		return tx, tz
	end
	tx, tz = Shogai.soto(sakuin, tx, tz, hankei + KIWA)
	local vx, vz = tx - fx, tz - fz
	local len = math.sqrt(vx * vx + vz * vz)
	if len < 1e-6 then
		return tx, tz
	end
	local dx, dz = vx / len, vz / len
	local miru = math.min(len, mae)
	local ex, ez = fx + dx * miru, fz + dz * miru
	local best: Mono? = nil
	local bestT = math.huge
	for _, mono in Shogai.chikaku(sakuin, fx - hankei, fz - hankei, ex + hankei, ez + hankei) do
		local t = kakaru(mono, fx, fz, dx, dz, miru, hankei)
		if t and t < bestT then
			best, bestT = mono, t
		end
	end
	if not best then
		return tx, tz
	end
	local hanare = hankei + yoyu
	if best.kind == "Maru" then
		-- 幹の中心が進む線の左なら右へ、右なら左へ（真上は右）
		local cross = dx * (best.z - fz) - dz * (best.x - fx)
		local side = if cross > 0 then -1 else 1
		local r = best.r + hanare
		return best.x - dz * side * r, best.z + dx * side * r
	end
	-- 長方形: 太らせた角のうち、着いていない角を、見えている角から先に、寄り道の長さが短い順に選ぶ
	local hu, hv = best.hu + hanare, best.hv + hanare
	local pick: { number }? = nil
	local pickCost, pickMieru = math.huge, false
	for _, s in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		local u, v = s[1] * hu, s[2] * hv
		local cx, cz = best.x + u * best.ux - v * best.uz, best.z + u * best.uz + v * best.ux
		local ax, az = cx - fx, cz - fz
		local a = math.sqrt(ax * ax + az * az)
		if a >= TSUITA then
			local mieru = kakaru(best, fx, fz, ax / a, az / a, a, hankei) == nil
			local cost = a + math.sqrt((tx - cx) ^ 2 + (tz - cz) ^ 2)
			if (mieru and not pickMieru) or (mieru == pickMieru and cost < pickCost) then
				pick, pickCost, pickMieru = { cx, cz }, cost, mieru
			end
		end
	end
	if not pick then
		return tx, tz
	end
	return pick[1], pick[2]
end

-- 木のメッシュの部品（中心 (px, pz)、X の軸 (xx, xz)、Z の軸 (zx, zz)、高さ takasa）の幹の円。半径は saisho より細くしない
function Shogai.mikiOf(
	name: string,
	miki: Miki,
	px: number,
	pz: number,
	xx: number,
	xz: number,
	zx: number,
	zz: number,
	takasa: number,
	saisho: number
): Maru
	local ox, oz = miki.x * takasa, miki.z * takasa
	return {
		kind = "Maru",
		name = name,
		x = px + xx * ox + zx * oz,
		z = pz + xz * ox + zz * oz,
		r = math.max(miki.r * takasa, saisho),
	}
end

-- 部品の水平の形（中心 (px, pz)、長さの向き (ux, uz)。長さ nagasa・厚み atsusa）から長方形。厚みは atsusaMin より薄くしない。
-- 向きの長さが 0 なら nil
function Shogai.kakuOf(
	name: string,
	px: number,
	pz: number,
	ux: number,
	uz: number,
	nagasa: number,
	atsusa: number,
	atsusaMin: number
): Kaku?
	local l = math.sqrt(ux * ux + uz * uz)
	if l < 1e-6 then
		return nil
	end
	return {
		kind = "Kaku",
		name = name,
		x = px,
		z = pz,
		ux = ux / l,
		uz = uz / l,
		hu = nagasa / 2,
		hv = math.max(atsusa, atsusaMin) / 2,
	}
end

return Shogai
