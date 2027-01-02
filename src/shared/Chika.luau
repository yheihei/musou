--!strict
-- 地下の通り道（#710。甲賀3 の、野のくぼ地から城の中へ抜ける地下道）の計算。Roblox に依存しない。
--
-- - 場所は配置の構成（Haichi.luau の shikenMejirushi の欄 chika）にだけ書く。位置は区画の中心から（x は東、z は南が +）、高さはワールドの y
-- - 掘るのは地形の道具（KeshikiDogu → Chikei.chunkOf の欄 chika）。箱 hako の中を岩で詰め、道の点 ten をつないだ穴だけを空ける
-- - 区画の床の板は、箱の所を空けて分ける（KukakuDogu。yukaOf）。箱の中は地形だけが足場になる
-- - 道の障壁（MichiShoheki）の範囲は地上の四角なので、地下にいる人は範囲の外に見える。中にいるか（nakaKa）を見て、地上へ戻さない
--   （MichiShohekiService）。敵は範囲の外の相手を狙わないので、地下までは追って来ない
-- - 途中の門（欄 mon）は、地上の門の並び（shikenMejirushi.mon）に入れない。地上の道や壁の計算に、地下の門を混ぜないため

export type Ten = { x: number, y: number, z: number }
export type Hako = { x0: number, x1: number, z0: number, z1: number, soko: number }
-- ten は床の真ん中の線の点、haba は幅、takasa は床から天井の真ん中まで、hako は岩で詰める箱（soko は下の端の y。上の端は地面）
export type Ichi = { id: string, ten: { Ten }, haba: number, takasa: number, hako: Hako }

local Chika = {}

-- 天井の、真ん中から壁ぎわへ下がる高さ
Chika.ARCH = 4
-- 壁ぎわの床の盛り上がりと、その幅
Chika.SUSO_TAKASA = 1.6
Chika.SUSO_HABA = 3
-- 天井の上にこれより薄くしか土が残らない所は、天井を作らない（空が見える掘り割りにする）
Chika.YANE_MIN = 4
-- 穴の縁をなめらかにする幅（地形のマスと同じ）
Chika.FUCHI = 4
-- 中にいるとみなす、壁と床・天井からの余裕
Chika.NAKA_YOYU = 4

-- 点 (x, z) から道の真ん中の線までの水平の距離と、いちばん近い所の床の高さ
function Chika.kyoriOf(ichi: Ichi, x: number, z: number): (number, number)
	local best, yuka = math.huge, ichi.ten[1].y
	for index = 2, #ichi.ten do
		local a, b = ichi.ten[index - 1], ichi.ten[index]
		local dx, dz = b.x - a.x, b.z - a.z
		local nagasa2 = dx * dx + dz * dz
		local t = if nagasa2 > 0 then math.clamp(((x - a.x) * dx + (z - a.z) * dz) / nagasa2, 0, 1) else 0
		local px, pz = a.x + dx * t - x, a.z + dz * t - z
		local d = math.sqrt(px * px + pz * pz)
		if d < best then
			best, yuka = d, a.y + (b.y - a.y) * t
		end
	end
	return best, yuka
end

-- 道のり s（最初の点から。水平）の点と床の高さ、進む向き（水平。長さ 1）
function Chika.tenOf(ichi: Ichi, s: number): (number, number, number, number, number)
	local nokori = s
	for index = 2, #ichi.ten do
		local a, b = ichi.ten[index - 1], ichi.ten[index]
		local dx, dz = b.x - a.x, b.z - a.z
		local nagasa = math.sqrt(dx * dx + dz * dz)
		if nagasa > 0 and (nokori <= nagasa or index == #ichi.ten) then
			local t = math.clamp(nokori / nagasa, 0, 1)
			return a.x + dx * t, a.y + (b.y - a.y) * t, a.z + dz * t, dx / nagasa, dz / nagasa
		end
		nokori -= nagasa
	end
	local owari = ichi.ten[#ichi.ten]
	return owari.x, owari.y, owari.z, 1, 0
end

-- 点 (x, z) が箱の中か
function Chika.hakoKa(ichi: Ichi, x: number, z: number): boolean
	local hako = ichi.hako
	return x >= hako.x0 and x <= hako.x1 and z >= hako.z0 and z <= hako.z1
end

-- 点 (x, z) の穴の、床の高さ・天井の高さ・空いている割合（縁で 0 から 1 へ）。穴が無ければ nil。jimen は地面の高さで、天井の上の土が
-- 薄い所は天井を地面の上まで抜く
function Chika.anaOf(ichi: Ichi, x: number, z: number, jimen: number): (number?, number, number)
	local d, yuka = Chika.kyoriOf(ichi, x, z)
	local han = ichi.haba / 2
	local hiraki = math.clamp((han + Chika.FUCHI / 2 - d) / Chika.FUCHI, 0, 1)
	if hiraki <= 0 then
		return nil, 0, 0
	end
	local soto = math.min(d / han, 1)
	local tenjo = yuka + ichi.takasa - Chika.ARCH * soto * soto
	if yuka + ichi.takasa > jimen - Chika.YANE_MIN then
		tenjo = math.huge
	end
	local suso = math.clamp((d - (han - Chika.SUSO_HABA)) / Chika.SUSO_HABA, 0, 1)
	return yuka + Chika.SUSO_TAKASA * suso * suso, tenjo, hiraki
end

-- 体の点 (x, y, z) が地下の通り道の中か（地面の上に立っている人は含まない）
function Chika.nakaKa(list: { Ichi }, x: number, y: number, z: number): boolean
	local yoyu = Chika.NAKA_YOYU
	for _, ichi in list do
		if Chika.hakoKa(ichi, x, z) then
			local d, yuka = Chika.kyoriOf(ichi, x, z)
			if d <= ichi.haba / 2 + yoyu and y >= yuka - yoyu and y <= yuka + ichi.takasa then
				return true
			end
		end
	end
	return false
end

-- 大きさ sizeX × sizeZ の床を、箱の所を空けて分けた四角（中心と大きさ。区画の中心から）。箱が無ければ 1 枚のまま
function Chika.yukaOf(
	list: { Ichi },
	sizeX: number,
	sizeZ: number
): { { x: number, z: number, sizeX: number, sizeZ: number } }
	type Kukan = { x0: number, x1: number, z0: number, z1: number }
	local nokori: { Kukan } = { { x0 = -sizeX / 2, x1 = sizeX / 2, z0 = -sizeZ / 2, z1 = sizeZ / 2 } }
	for _, ichi in list do
		local hako = ichi.hako
		local tsugi: { Kukan } = {}
		for _, k in nokori do
			if hako.x0 >= k.x1 or hako.x1 <= k.x0 or hako.z0 >= k.z1 or hako.z1 <= k.z0 then
				table.insert(tsugi, k)
				continue
			end
			local z0, z1 = math.max(k.z0, hako.z0), math.min(k.z1, hako.z1)
			for _, kire in
				{
					{ x0 = k.x0, x1 = k.x1, z0 = k.z0, z1 = z0 },
					{ x0 = k.x0, x1 = k.x1, z0 = z1, z1 = k.z1 },
					{ x0 = k.x0, x1 = math.max(k.x0, hako.x0), z0 = z0, z1 = z1 },
					{ x0 = math.min(k.x1, hako.x1), x1 = k.x1, z0 = z0, z1 = z1 },
				}
			do
				if kire.x1 > kire.x0 and kire.z1 > kire.z0 then
					table.insert(tsugi, kire)
				end
			end
		end
		nokori = tsugi
	end
	local result = {}
	for _, k in nokori do
		table.insert(result, { x = (k.x0 + k.x1) / 2, z = (k.z0 + k.z1) / 2, sizeX = k.x1 - k.x0, sizeZ = k.z1 - k.z0 })
	end
	return result
end

-- 書き方の誤りを日本語の文で返す（無ければ空）。箱は地形のマスにそろえ、穴のまわりに岩が残る広さにする
function Chika.problemsOf(ichi: Ichi, sizeX: number, sizeZ: number): { string }
	local problems: { string } = {}
	local hako = ichi.hako
	if #ichi.ten < 2 or ichi.haba <= 0 or ichi.takasa <= 0 then
		table.insert(problems, `地下の道 {ichi.id} の点が 2 つ未満か、幅か高さが 0 以下`)
		return problems
	end
	for _, v in { hako.x0, hako.x1, hako.z0, hako.z1, hako.soko } do
		if v % 4 ~= 0 then
			table.insert(problems, `地下の道 {ichi.id} の箱が、地形のマス（4）の倍数でない`)
			break
		end
	end
	if hako.x0 < -sizeX / 2 or hako.x1 > sizeX / 2 or hako.z0 < -sizeZ / 2 or hako.z1 > sizeZ / 2 then
		table.insert(problems, `地下の道 {ichi.id} の箱が区画からはみ出す`)
	end
	local yoyu = ichi.haba / 2 + 8
	for index, p in ichi.ten do
		if
			p.x - yoyu < hako.x0
			or p.x + yoyu > hako.x1
			or p.z - yoyu < hako.z0
			or p.z + yoyu > hako.z1
			or p.y - 8 < hako.soko
		then
			table.insert(problems, `地下の道 {ichi.id} の {index} 番目の点が、箱の縁に近い`)
		end
	end
	return problems
end

return Chika
