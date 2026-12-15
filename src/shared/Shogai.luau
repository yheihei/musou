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

-- 太らせた障害物の外へ出した点（中でなければそのまま）。円は中心から外へ。長方形は一番近い縁へ出すが、来る所 (fx, fz) から
-- 見て、点が本当の厚み（太らせない hv）の内か向こうにあるときは、厚みの向きでは向こうの縁へ出す（壁の向こうの相手へ寄る点を
-- 手前へ戻すと、間合いの外で止まり続けるため）
local function sotoe(mono: Mono, x: number, z: number, hutoru: number, fx: number, fz: number): (number, number)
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
	local _, vf = kyokusho(mono, fx, fz)
	local hu, hv = mono.hu + hutoru, mono.hv + hutoru
	local sf = if vf < 0 then -1 else 1
	local vSaki = if v * sf < mono.hv then -sf * hv elseif v < 0 then -hv else hv
	local uSaki = if u < 0 then -hu else hu
	if math.abs(uSaki - u) < math.abs(vSaki - v) then
		u = uSaki
	else
		v = vSaki
	end
	return mono.x + u * mono.ux - v * mono.uz, mono.z + u * mono.uz + v * mono.ux
end

-- 点 (x, z) を、近くの障害物（hutoru だけ太らせた）の外へ出す。(fx, fz) は来る所（省くと点そのもの）
function Shogai.soto(sakuin: Sakuin, x: number, z: number, hutoru: number, fx: number?, fz: number?): (number, number)
	local kx, kz = fx or x, fz or z
	for _, mono in Shogai.chikaku(sakuin, x - hutoru, z - hutoru, x + hutoru, z + hutoru) do
		x, z = sotoe(mono, x, z, hutoru, kx, kz)
	end
	return x, z
end

-- 点 (x, z) が、mono 以外の近くの障害物（hutoru だけ太らせた）の中か
local function hokaNoNaka(sakuin: Sakuin, mono: Mono, x: number, z: number, hutoru: number): boolean
	for _, other in Shogai.chikaku(sakuin, x - hutoru, z - hutoru, x + hutoru, z + hutoru) do
		if other ~= mono and Shogai.naka(other, x, z, hutoru) then
			return true
		end
	end
	return false
end

-- 体の半径 hankei の個体が (fx, fz) から (tx, tz) へ向かうときに次に歩く点。行き先までの線分が、先 mae までに障害物に
-- かかれば寄り道の点（障害物から hankei + yoyu 離す）を、かからなければ行き先（障害物の中なら外へ出した点）を返す。
-- 長方形は、来る側の角から行き先までが短い方の端を回る（その角がほかの障害物の中なら、もう一方の端）。端の行き先の側の角が
-- 見えていればそこへ、見えていなければ来る側の角へ寄る（今の位置だけで決まり、角の手前で行き来しない）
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
	tx, tz = Shogai.soto(sakuin, tx, tz, hankei + KIWA, fx, fz)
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
	local x0, x1 = math.min(fx, ex) - hankei, math.max(fx, ex) + hankei
	local z0, z1 = math.min(fz, ez) - hankei, math.max(fz, ez) + hankei
	for _, mono in Shogai.chikaku(sakuin, x0, z0, x1, z1) do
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
		-- 幹の中心が進む線の左なら右へ、右なら左へ（真上は右）。寄り道の円（半径 r + hankei + yoyu）の外からは、その円への
		-- 接線の点へ、円の内からは進む向きの真横の点へ
		local cx, cz = best.x - fx, best.z - fz
		local cross = dx * cz - dz * cx
		local side = if cross > 0 then -1 else 1
		local r = best.r + hanare
		local d = math.sqrt(cx * cx + cz * cz)
		if d > r + KIWA then
			local a = math.asin(r / d) * side
			local ca, sa = math.cos(a), math.sin(a)
			local l = math.sqrt(d * d - r * r)
			local ux, uz = cx / d, cz / d
			return fx + (ux * ca - uz * sa) * l, fz + (ux * sa + uz * ca) * l
		end
		return best.x - dz * side * r, best.z + dx * side * r
	end
	local mono = best
	local function kadoOf(su: number, sv: number): (number, number)
		local u, v = su * (mono.hu + hanare), sv * (mono.hv + hanare)
		return mono.x + u * mono.ux - v * mono.uz, mono.z + u * mono.uz + v * mono.ux
	end
	local _, vf = kyokusho(mono, fx, fz)
	local _, vg = kyokusho(mono, tx, tz)
	local sf = if vf < 0 then -1 else 1
	local sg = if vg < 0 then -1 else 1
	local hashi: number? = nil
	local hashiCost = math.huge
	for _, su in { 1, -1 } do
		local cx, cz = kadoOf(su, sf)
		if not hokaNoNaka(sakuin, mono, cx, cz, hankei) then
			local cost = math.sqrt((cx - fx) ^ 2 + (cz - fz) ^ 2) + math.sqrt((tx - cx) ^ 2 + (tz - cz) ^ 2)
			if cost < hashiCost then
				hashi, hashiCost = su, cost
			end
		end
	end
	if not hashi then
		return tx, tz
	end
	if sg ~= sf then
		local gx, gz = kadoOf(hashi, sg)
		local ax, az = gx - fx, gz - fz
		local a = math.sqrt(ax * ax + az * az)
		if a > 1e-6 and kakaru(mono, fx, fz, ax / a, az / a, a, hankei) == nil then
			return gx, gz
		end
	end
	return kadoOf(hashi, sf)
end

-- 点の並び（水平の (x, z)）を、長さの向き (ux, uz) の長方形で囲む。厚み・長さは atsusaMin より薄くしない。点が無いか
-- 向きの長さが 0 なら nil（建物の地面に立つ部品の角をまとめて 1 つの当たりにする）
function Shogai.kakou(name: string, ten: { { number } }, ux: number, uz: number, atsusaMin: number): Kaku?
	local l = math.sqrt(ux * ux + uz * uz)
	if #ten == 0 or l < 1e-6 then
		return nil
	end
	ux, uz = ux / l, uz / l
	local u0, u1, v0, v1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in ten do
		local u, v = p[1] * ux + p[2] * uz, -p[1] * uz + p[2] * ux
		u0, u1, v0, v1 = math.min(u0, u), math.max(u1, u), math.min(v0, v), math.max(v1, v)
	end
	local um, vm = (u0 + u1) / 2, (v0 + v1) / 2
	return {
		kind = "Kaku",
		name = name,
		x = um * ux - vm * uz,
		z = um * uz + vm * ux,
		ux = ux,
		uz = uz,
		hu = math.max(u1 - u0, atsusaMin) / 2,
		hv = math.max(v1 - v0, atsusaMin) / 2,
	}
end

-- 同じ線の上に並ぶ長方形（向きが平行で、厚みの向きの中心のずれが厚みより小さい）のうち、長さの向きのすき間が sukima より
-- 狭いものを 1 つにまとめる（回り込みで、体の通れない継ぎ目の角を選ばないため）。円はそのまま
function Shogai.tsunagu(list: { Mono }, sukima: number): { Mono }
	local kaku: { Kaku } = {}
	local result: { Mono } = {}
	for _, mono in list do
		if mono.kind == "Kaku" then
			table.insert(kaku, table.clone(mono))
		else
			table.insert(result, mono)
		end
	end
	local matometa = true
	while matometa do
		matometa = false
		for i = 1, #kaku do
			local a = kaku[i]
			for j = i + 1, #kaku do
				local b = kaku[j]
				local heiko = math.abs(a.ux * b.uz - a.uz * b.ux) < 0.01
				local bu, bv = kyokusho(a, b.x, b.z)
				local bhu = math.abs(b.ux * a.ux + b.uz * a.uz) * b.hu
				if heiko and math.abs(bv) < math.max(a.hv, b.hv) and math.abs(bu) - a.hu - bhu < sukima then
					local lo, hi = math.min(-a.hu, bu - bhu), math.max(a.hu, bu + bhu)
					local mid = (lo + hi) / 2
					a.x, a.z = a.x + mid * a.ux, a.z + mid * a.uz
					a.hu, a.hv = (hi - lo) / 2, math.max(a.hv, b.hv)
					table.remove(kaku, j)
					matometa = true
					break
				end
			end
			if matometa then
				break
			end
		end
	end
	for _, item in kaku do
		table.insert(result, item)
	end
	return result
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
