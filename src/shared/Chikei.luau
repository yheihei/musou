--!strict
-- 区画の外の地形（Terrain）を、高さの図から描く共通の部品（#370）。ステージに依らない。伊賀1（tools/place/iga1_keshiki.luau）と
-- 伊賀3（tools/place/iga3_keshiki.luau。高さの図は Iga3Chikei.luau）の道具が、Shared の写しから読んで使う。ゲームは使わない。
--
-- ステージごとの違いは Def で渡す: 区画の中心と描く範囲、高さの図（takasa）、材質（zairyo）、床の上か（yuka）、印の名前（mark）。
-- 描き方（64 の塊ごとに WriteVoxels、消す、塗った印、確かめ）はどのステージも同じ。
--
-- 決まり
-- - Terrain は 1 つだけで、区画をまたいで共有する。道具は自分の範囲（Def の hani）だけを描き、消す
-- - 塗った印: Terrain の Attribute の、印の名前（mark）に版の文字、印の名前 + HANI に範囲（ワールドの "x0,x1,z0,z1"）を書く。
--   範囲の Attribute が無い前の印（伊賀1 は 2026-11-07 に版の文字だけで描いた）は MAE_NO_HANI の表で読む
-- - 材質の色（SetMaterialColor）は Terrain 全体に効くので、どの区画も IRO の同じ表を使う
-- - 区画どうしとロビーは 1024 以上離す（ADR 0006）。地形の範囲も区画の一部として測る（aida）
--
-- - 地下の通り道（Def の欄 chika。#710）: 箱の中を床より下まで岩で詰め、穴（Chika.anaOf）だけを空ける。高さの図は地面のまま
--
-- Roblox に依存する所（WriteVoxels・FillRegion・SetMaterialColor）は、呼ぶ側が Roblox の型を api で渡す
-- （Iga2ShinShiroKumitate.kumu と同じ。Lune の検査から読めるように）

local Chika = require("./Chika")

local Chikei = {}

-- 1 回に描く塊の一辺（範囲はこの倍数）と、1 マスの一辺
Chikei.CHUNK = 64
Chikei.MASU = 4
-- 消すときの上の端（どの区画の高さの図もこれより低い。検査が確かめる）
Chikei.UE = 720
-- 範囲を書く Attribute の名前の後ろ（印の名前 + これ）
Chikei.HANI = "Hani"
-- 塗った印の名前の後ろ（Terrain の Attribute のうち、名前がこれで終わり、値が文字のものを印として読む）
Chikei.SHIRUSHI = "Chikei"
-- 範囲の Attribute が無い前の印の範囲（ワールドの x・z）。伊賀1 の道具の CHIKEI（中心 x 3000 から x -1024〜1024・
-- z -1472〜1216）と同じ（検査が照らす）
Chikei.MAE_NO_HANI = {
	Iga1KeshikiChikei = { x0 = 1976, x1 = 4024, z0 = -1472, z1 = 1216 },
} :: { [string]: { x0: number, x1: number, z0: number, z1: number } }

-- 材質の色（RGB）と水。Terrain 全体に効くので、どの区画も同じ
Chikei.IRO = {
	Grass = { 100, 126, 66 },
	LeafyGrass = { 78, 102, 54 },
	Ground = { 112, 94, 72 },
	Rock = { 112, 106, 98 },
	Slate = { 92, 90, 86 },
	Mud = { 70, 58, 46 },
	Sand = { 126, 118, 104 },
	-- 城の本丸の石畳（区画の中の地形。ShiroChikei.luau。城の地面の板の色 Iga2ShinShiro の ISHIDATAMI と同じ）
	Cobblestone = { 128, 128, 134 },
} :: { [string]: { number } }
Chikei.MIZU = { Color = { 38, 66, 74 }, Transparency = 0.55, Reflectance = 0.6, WaveSize = 0.12, WaveSpeed = 6 }

-- 描く範囲（区画の中心からのローカル座標。CHUNK の倍数）と、床より下へ描く深さ
export type Hani = { minX: number, maxX: number, minZ: number, maxZ: number, soko: number }

-- ステージごとの違い。x・z は区画の中心からのローカル座標、高さはワールドの y（床の上の面が 0）
export type Def = {
	-- Terrain の Attribute の名前（塗った印。版の文字を書く）
	mark: string,
	-- 区画の中心（ワールド）
	center: { x: number, z: number },
	hani: Hani,
	-- 地形の上面の高さと、水面の高さ（水の中だけ）。床の上で 0 以下なら描かない
	takasa: (x: number, z: number) -> (number, number?),
	-- 地形の上面の材質の名前（Enum.Material の名前）。katamuki は 4 マス離れた高さの差からの傾き
	zairyo: (x: number, z: number, h: number, katamuki: number, mizu: number?) -> string,
	-- 床の上か（床の上では、床より下に描かず、高さ 1 未満は描かない）
	yuka: (x: number, z: number) -> boolean,
	-- 地下の通り道（省くと無し）。chikaZure は、面の高さのずれ（床を下げ、天井を上げる分。高さの図で引く値と同じ。省くと 0）
	chika: { Chika.Ichi }?,
	chikaZure: number?,
}

-- 1 つの塊の中身（Roblox に依存しない）。mats・occs は WriteVoxels と同じ [x][y][z] の並び
export type Kai = {
	y0: number,
	y1: number,
	mats: { { { string } } },
	occs: { { { number } } },
	-- 地形のある列の数と、空でないマスの数
	filled: number,
	cells: number,
}

-- 水平の箱（ワールドの x・z）。name は区画か印の名前
export type Hako = { name: string, x0: number, x1: number, z0: number, z1: number }

-- Roblox の型（呼ぶ側が渡す）
export type Api = { Vector3: any, Region3: any, Color3: any, Enum: any }

----------------------------------------------------------------------------------------------------------------------
-- 塊（Roblox に依存しない）

-- 範囲を CHUNK ごとに分けた塊の左上（ローカル）の並び
function Chikei.chunkListOf(hani: Hani): { { number } }
	local list = {}
	for lx = hani.minX, hani.maxX - Chikei.CHUNK, Chikei.CHUNK do
		for lz = hani.minZ, hani.maxZ - Chikei.CHUNK, Chikei.CHUNK do
			table.insert(list, { lx, lz })
		end
	end
	return list
end

-- 点 (x, z) を箱に含む地下の通り道
local function chikaAt(def: Def, x: number, z: number): Chika.Ichi?
	for _, ichi in def.chika or {} do
		if Chika.hakoKa(ichi, x, z) then
			return ichi
		end
	end
	return nil
end

-- 1 つの塊（左上がローカルの lx・lz）の中身。地形のある列が無ければ nil
function Chikei.chunkOf(def: Def, lx: number, lz: number): Kai?
	local n = Chikei.CHUNK // 4
	local hs: { { number } } = {}
	local ms: { { number? } } = {}
	for i = 0, n + 1 do
		hs[i] = {}
		ms[i] = {}
		for j = 0, n + 1 do
			local x, z = lx + (i - 1) * 4 + 2, lz + (j - 1) * 4 + 2
			local h, mizu = def.takasa(x, z)
			hs[i][j] = h
			ms[i][j] = mizu
		end
	end
	local top = 4
	local anyOutside = false
	for i = 1, n do
		for j = 1, n do
			top = math.max(top, hs[i][j], ms[i][j] or 0)
			local x, z = lx + (i - 1) * 4 + 2, lz + (j - 1) * 4 + 2
			if not def.yuka(x, z) then
				anyOutside = true
			end
		end
	end
	local y0 = if anyOutside then def.hani.soko else 0
	for _, ichi in def.chika or {} do
		local hako = ichi.hako
		if hako.x0 < lx + Chikei.CHUNK and hako.x1 > lx and hako.z0 < lz + Chikei.CHUNK and hako.z1 > lz then
			y0 = math.min(y0, hako.soko)
		end
	end
	local y1 = math.ceil((top + 1) / 4) * 4
	local layers = (y1 - y0) // 4
	local mats: { { { string } } } = {}
	local occs: { { { number } } } = {}
	local filled = 0
	local cells = 0
	for i = 1, n do
		mats[i] = {}
		occs[i] = {}
		for k = 1, layers do
			mats[i][k] = {}
			occs[i][k] = {}
		end
		for j = 1, n do
			local x, z = lx + (i - 1) * 4 + 2, lz + (j - 1) * 4 + 2
			local inside = def.yuka(x, z)
			local h = hs[i][j]
			local mizu = ms[i][j]
			if inside and h < 1 then
				h = 0
			end
			local kx = (hs[i + 1][j] - hs[i - 1][j]) / 8
			local kz = (hs[i][j + 1] - hs[i][j - 1]) / 8
			local slope = math.sqrt(kx * kx + kz * kz)
			local topMat = def.zairyo(x, z, h, slope, mizu)
			if h > 0 or mizu or not inside then
				filled += 1
			end
			-- 地下の通り道の箱の中は、箱の底から詰めて、穴の所だけを空ける
			local ichi = chikaAt(def, x, z)
			local zure = def.chikaZure or 0
			local anaYuka: number?, anaTenjo, anaHiraki = nil, 0, 0
			if ichi then
				anaYuka, anaTenjo, anaHiraki = Chika.anaOf(ichi, x, z, h + zure)
			end
			local soko = if ichi then ichi.hako.soko elseif inside then 0 else def.hani.soko
			for k = 1, layers do
				local ya = y0 + (k - 1) * 4
				local yb = ya + 4
				local material = "Air"
				local occ = 0
				if yb <= soko then
					material = "Air"
				elseif h >= yb then
					occ = 1
					material = if yb > h - 4 then topMat elseif yb > h - 10 then "Ground" else "Rock"
				elseif h > ya then
					occ = (h - ya) / 4
					material = topMat
				elseif mizu and mizu > ya then
					occ = math.min((mizu - ya) / 4, 1)
					material = "Water"
				end
				if anaYuka and occ > 0 then
					-- 穴と重なる分を引く（縁の列は、空いている割合だけ）
					local yuka, tenjo = anaYuka - zure, anaTenjo + zure
					local kasanari = math.max(math.min(ya + occ * 4, tenjo) - math.max(ya, yuka), 0) / 4
					occ -= kasanari * anaHiraki
					if occ < 0.02 then
						material, occ = "Air", 0
					elseif yuka > ya - 4 and yuka <= yb then
						-- 床は踏み固めた土
						material = if math.noise(x / 17, z / 17, 91.3) > 0.1 then "Mud" else "Ground"
					elseif material ~= topMat then
						material = if math.noise(x / 13, z / 13, 92.7) > 0 then "Rock" else "Slate"
					end
				end
				if occ > 0 then
					cells += 1
				end
				mats[i][k][j] = material
				occs[i][k][j] = occ
			end
		end
	end
	if filled == 0 then
		return nil
	end
	return { y0 = y0, y1 = y1, mats = mats, occs = occs, filled = filled, cells = cells }
end

-- 範囲全体の数（塊・地形のある塊・地形のある列・空でないマス）と、いちばん高い上面。描かずに数える
function Chikei.kazoeru(def: Def): { chunks: number, kaku: number, retsu: number, cells: number, ue: number }
	local result = { chunks = 0, kaku = 0, retsu = 0, cells = 0, ue = 0 }
	for _, chunk in Chikei.chunkListOf(def.hani) do
		result.chunks += 1
		local kai = Chikei.chunkOf(def, chunk[1], chunk[2])
		if kai then
			result.kaku += 1
			result.retsu += kai.filled
			result.cells += kai.cells
			result.ue = math.max(result.ue, kai.y1)
		end
	end
	return result
end

----------------------------------------------------------------------------------------------------------------------
-- 範囲と印（Roblox に依存しない）

-- 描く範囲を包む箱（ワールド）
function Chikei.haniOf(def: Def): Hako
	return {
		name = def.mark,
		x0 = def.center.x + def.hani.minX,
		x1 = def.center.x + def.hani.maxX,
		z0 = def.center.z + def.hani.minZ,
		z1 = def.center.z + def.hani.maxZ,
	}
end

-- 範囲の Attribute の値（"x0,x1,z0,z1"）
function Chikei.haniMojiOf(hako: Hako): string
	return string.format("%d,%d,%d,%d", hako.x0, hako.x1, hako.z0, hako.z1)
end

local function owaru(text: string, suffix: string): boolean
	return #text > #suffix and string.sub(text, -#suffix) == suffix
end

-- Terrain の Attribute（GetAttributes の表）から、塗った印ごとの範囲を読む。範囲の分からない印の名前も返す
function Chikei.haniListOf(attributes: { [string]: any }): ({ Hako }, { string })
	local list: { Hako } = {}
	local fumei: { string } = {}
	for name, value in attributes do
		if type(value) ~= "string" or not owaru(name, Chikei.SHIRUSHI) then
			continue
		end
		local moji = attributes[name .. Chikei.HANI]
		local hako: Hako? = nil
		if type(moji) == "string" then
			local a, b, c, d = string.match(moji, "^(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+)$")
			if a and b and c and d then
				hako = {
					name = name,
					x0 = tonumber(a) :: number,
					x1 = tonumber(b) :: number,
					z0 = tonumber(c) :: number,
					z1 = tonumber(d) :: number,
				}
			end
		else
			local mae = Chikei.MAE_NO_HANI[name]
			if mae then
				hako = { name = name, x0 = mae.x0, x1 = mae.x1, z0 = mae.z0, z1 = mae.z1 }
			end
		end
		if hako then
			table.insert(list, hako)
		else
			table.insert(fumei, name)
		end
	end
	table.sort(list, function(p, q)
		return p.name < q.name
	end)
	table.sort(fumei)
	return list, fumei
end

-- 2 つの箱の縁どうしの間（東西か南北の離れている方。重なっていれば負）
function Chikei.aida(a: Hako, b: Hako): number
	local dx = math.max(a.x0 - b.x1, b.x0 - a.x1)
	local dz = math.max(a.z0 - b.z1, b.z0 - a.z1)
	return math.max(dx, dz)
end

-- 箱 hako にいちばん近い箱（list の中で、名前が nozoku に無いもの）の名前と間。比べる物が無ければ nil と math.huge
function Chikei.tonariOf(hako: Hako, list: { Hako }, nozoku: { [string]: boolean }?): (string?, number)
	local chikai: string? = nil
	local aida = math.huge
	for _, item in list do
		if nozoku and nozoku[item.name] then
			continue
		end
		local d = Chikei.aida(hako, item)
		if d < aida then
			chikai, aida = item.name, d
		end
	end
	return chikai, aida
end

----------------------------------------------------------------------------------------------------------------------
-- 日の向きと影（Roblox に依存しない見込み）

-- 日の向き（ワールドの単位の向き。+X が東、+Z が南、+Y が上）の見込み。日の出 6 時・日の入り 18 時（春分の日の通り道）を
-- 緯度 latitude だけ南へ傾けた形。Roblox の Lighting:GetSunDirection と同じかは、Studio で読んで照らす（道具の check が
-- 読み方を返す）
function Chikei.hiNoMuki(clockTime: number, latitude: number): (number, number, number)
	local h = math.rad((clockTime - 12) * 15)
	local phi = math.rad(latitude)
	return -math.sin(h), math.cos(h) * math.cos(phi), math.cos(h) * math.sin(phi)
end

-- 点 (x, y, z)（ローカル）から日の向き (sx, sy, sz) へ、地形が光を遮るか。遮れば、遮る所までの水平の距離を返す
function Chikei.hikage(
	takasa: (x: number, z: number) -> (number, number?),
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	kyoriMax: number,
	step: number
): number?
	local suihei = math.sqrt(sx * sx + sz * sz)
	if suihei < 1e-6 then
		return nil
	end
	local ux, uz, tan = sx / suihei, sz / suihei, sy / suihei
	local s = step
	while s <= kyoriMax do
		local h = takasa(x + ux * s, z + uz * s)
		if h > y + s * tan then
			return s
		end
		s += step
	end
	return nil
end

-- 目 (x, y, z)（ローカル）から、向き yaw（北から東回りの度。北は -Z）の左右 haba 度の中で、地形がいちばん高く見える所の
-- 仰角（度）と水平の距離・その向き（yaw からの度）。床の上と描く範囲の外と、目から kyoriMax より遠い所は数えない。地形が
-- 無ければ nil
function Chikei.miage(
	def: Def,
	x: number,
	y: number,
	z: number,
	yaw: number,
	haba: number,
	kyoriMax: number,
	step: number
): (number?, number, number)
	local best: number? = nil
	local bestKyori, bestHoi = 0, 0
	for hoi = -haba, haba, 2 do
		local rad = math.rad(yaw + hoi)
		local fx, fz = math.sin(rad), -math.cos(rad)
		local s = step
		while s <= kyoriMax do
			local px, pz = x + fx * s, z + fz * s
			local hani = def.hani
			local naka = px >= hani.minX and px <= hani.maxX and pz >= hani.minZ and pz <= hani.maxZ
			if naka and not def.yuka(px, pz) then
				local h = def.takasa(px, pz)
				if h > 0 then
					local kaku = math.deg(math.atan2(h - y, s))
					if best == nil or kaku > best then
						best, bestKyori, bestHoi = kaku, s, hoi
					end
				end
			end
			s += step
		end
	end
	return best, bestKyori, bestHoi
end

----------------------------------------------------------------------------------------------------------------------
-- Studio で描く（Roblox の型を api で渡す）

local function regionOf(api: Api, def: Def, lx: number, lz: number, y0: number, y1: number): any
	local c = def.center
	return api.Region3
		.new(api.Vector3.new(c.x + lx, y0, c.z + lz), api.Vector3.new(c.x + lx + Chikei.CHUNK, y1, c.z + lz + Chikei.CHUNK))
		:ExpandToGrid(4)
end

-- 1 つの塊を描く。描いた（地形のある）列の数と、空でないマスの数を返す
function Chikei.kaku(api: Api, terrain: any, def: Def, lx: number, lz: number): (number, number)
	local kai = Chikei.chunkOf(def, lx, lz)
	if not kai then
		return 0, 0
	end
	local cache: { [string]: any } = {}
	local mats = {}
	for i, plane in kai.mats do
		local mi = {}
		mats[i] = mi
		for k, row in plane do
			local mk = {}
			mi[k] = mk
			for j, name in row do
				local material = cache[name]
				if material == nil then
					material = (api.Enum.Material :: any)[name]
					cache[name] = material
				end
				mk[j] = material
			end
		end
	end
	terrain:WriteVoxels(regionOf(api, def, lx, lz, kai.y0, kai.y1), 4, mats, kai.occs)
	return kai.filled, kai.cells
end

-- 描く範囲の地形を空にする（ほかの区画の地形には触れない）。onStep は 24 塊ごとに (今, 全体) で呼ぶ
function Chikei.kesu(api: Api, terrain: any, def: Def, onStep: (number, number) -> ())
	local list = Chikei.chunkListOf(def.hani)
	local soko = def.hani.soko
	for _, ichi in def.chika or {} do
		soko = math.min(soko, ichi.hako.soko)
	end
	for index, chunk in list do
		terrain:FillRegion(regionOf(api, def, chunk[1], chunk[2], soko - 8, Chikei.UE), 4, api.Enum.Material.Air)
		if index % 24 == 0 then
			onStep(index, #list)
		end
	end
end

-- 材質の色と水を塗る（Terrain 全体に効く。どの区画も同じ表）
function Chikei.nuru(api: Api, terrain: any)
	for name, color in Chikei.IRO do
		terrain:SetMaterialColor((api.Enum.Material :: any)[name], api.Color3.fromRGB(color[1], color[2], color[3]))
	end
	local mizu = Chikei.MIZU
	terrain.WaterColor = api.Color3.fromRGB(mizu.Color[1], mizu.Color[2], mizu.Color[3])
	terrain.WaterTransparency = mizu.Transparency
	terrain.WaterReflectance = mizu.Reflectance
	terrain.WaterWaveSize = mizu.WaveSize
	terrain.WaterWaveSpeed = mizu.WaveSpeed
end

-- 塗った印（版）と範囲を書く
function Chikei.shirusu(terrain: any, def: Def, version: string)
	terrain:SetAttribute(def.mark, version)
	terrain:SetAttribute(def.mark .. Chikei.HANI, Chikei.haniMojiOf(Chikei.haniOf(def)))
end

-- 塗った印と範囲を外す
function Chikei.kesuShirushi(terrain: any, def: Def)
	terrain:SetAttribute(def.mark, nil)
	terrain:SetAttribute(def.mark .. Chikei.HANI, nil)
end

return Chikei
