--!strict
-- 伊賀2 の新しい配置（Iga2Shin）の灰箱に重ねる、伊賀の城の見た目（城壁の化粧・櫓門・隅櫓・天守・砦の物見櫓・道・炎）の
-- 部品の並び（#154 の PM判断 2026-11-21。本人「仮で置いてるマップを本格的な城に」「全力で伊賀の城っぽく」「①と⑧は門があって
-- 通れない」）。Roblox に依存しない。サーバーの KukakuService が、灰箱の区画の床と外周の壁を作った後に、この並びから
-- 部品を組んで区画の下の Shiro に置く（プレースには保存しない。PM判断 2026-11-21 11:01「stage-scoped, reproducible runtime
-- dressing after the existing graybox floor/walls are created」）。
--
-- 最初の版（遊べる城の下地）。灰箱の寸法と道筋を変えない
-- - 床は平らなまま（高低差は付けない。門の壁・外周の壁・地面の高さを読む処理が平らな床を前提にしている）
-- - 拠点・つながり・門の位置は配置の構成（Haichi.luau の Iga2Shin の shikenMejirushi）から読み、ここには持たない
-- - 全部品が見た目だけ（組む側が Anchored にし、CanCollide・CanTouch・CanQuery を切る。当たりは、今までどおりサーバーが置く
--   床・外周の壁・門の壁と扉が受け持つ。地面の高さを読む光線にも掛からない）
-- - 門の口（幅は構成の haba）と道（つながりの線）の上には、扉の高さより下に物を置かない。拠点の範囲の中には、角の物見櫓と
--   柵のほかは置かない
-- - 一の砦と八の砦の兵站だけのつながり（構成の heitanTsunagari）が二の門の壁を越える所に、開かない門（木の扉と閂）を付ける。
--   口は開けない（壁はサーバーが置いたまま）

local Config = require("./Config")

local Iga2ShinShiro = {}

Iga2ShinShiro.VERSION = "2026-11-21.2"
Iga2ShinShiro.STAGE = "Iga2Shin"
Iga2ShinShiro.FOLDER = "Shiro"
Iga2ShinShiro.MARK = "Iga2ShinShiro"
Iga2ShinShiro.BUHIN_MAX = 900

-- 門の壁（Config.luau の Mon 節）
Iga2ShinShiro.KABE_TAKASA = Config.Mon.Takasa
Iga2ShinShiro.KABE_ATSUSA = Config.Mon.Atsusa
-- 道の幅と、道の上に物を置かない半幅（スタッド）
Iga2ShinShiro.MICHI_HABA = 16
Iga2ShinShiro.MICHI_AKI = 10
-- 平たい物（地面の色・道）の厚み。この高さまでの物は、門の口・道・拠点の検査で数えない
Iga2ShinShiro.HIRATAI = 0.5

-- 配置の構成から読む形（Haichi.luau の ShikenMejirushi と HeitanTsunagari の写し）
export type Kyoten = { x: number, z: number, sizeX: number, sizeZ: number }
export type Tsunagari = { kyotenA: string, kyotenB: string, keiyuten: { { x: number, z: number } }? }
export type Mon = { id: string, x: number, z: number, haba: number }
export type Kosei = {
	kukakuSizeX: number,
	kukakuSizeZ: number,
	kyoten: { [string]: Kyoten },
	tsunagari: { Tsunagari },
	mon: { Mon },
	heitanTsunagari: { Tsunagari },
	-- 拠点 ID から引く、開始時の軍（Mikatagun・Tekigun）と本陣か
	gun: { [string]: string },
	honjin: { [string]: boolean },
}

-- 部品。位置は区画の中心からの x（東が +）・z（南が +）と、床の上の面からの高さ y（部品の中心）。yaw は上から見た回転（度）
export type Buhin = {
	group: string,
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	color: { number },
	material: string,
	-- 炎と煙を付けるか（城の炎上）
	hi: boolean?,
}

-- 色（RGB）と材質
local ISHI = { 92, 92, 98 } -- 石垣
local SHIKKUI = { 236, 232, 222 } -- 漆喰の壁
local KAWARA = { 52, 54, 60 } -- 瓦
local KI = { 96, 66, 42 } -- 木
local KI_KOI = { 62, 42, 30 } -- 濃い木（開かない門の扉）
local TETSU = { 30, 30, 34 } -- 鉄
local KIN = { 212, 170, 60 } -- 金（鯱）
local TSUCHI = { 150, 126, 96 } -- 三の丸の土
local JARI = { 168, 162, 150 } -- 二の丸の砂利
local ISHIDATAMI = { 128, 128, 134 } -- 本丸の石畳
local MICHI = { 118, 102, 82 } -- 道
local HATA = { Mikatagun = { 60, 110, 200 }, Tekigun = { 190, 50, 45 } }

local function round(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

-- 部品の並びを組む（Roblox に依存しない。同じ構成からは同じ並びを返す）
function Iga2ShinShiro.buhinOf(kosei: Kosei): { Buhin }
	local list: { Buhin } = {}
	local kazu: { [string]: number } = {}
	local function oku(
		group: string,
		name: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		color: { number },
		material: string,
		yaw: number?,
		hi: boolean?
	)
		local key = `{group}/{name}`
		kazu[key] = (kazu[key] or 0) + 1
		table.insert(list, {
			group = group,
			name = if kazu[key] > 1 then `{name}{kazu[key]}` else name,
			x = round(x),
			y = round(y),
			z = round(z),
			sx = round(sx),
			sy = round(sy),
			sz = round(sz),
			yaw = round(yaw or 0),
			color = color,
			material = material,
			hi = hi,
		})
	end

	local hanX = kosei.kukakuSizeX / 2
	local takasa, atsusa = Iga2ShinShiro.KABE_TAKASA, Iga2ShinShiro.KABE_ATSUSA
	-- 門の壁は北（z が小さい方）から順に並べる
	local monList = table.clone(kosei.mon)
	table.sort(monList, function(a, b)
		return a.z < b.z
	end)

	-- 地面の色と道の板の、床からの上の面の高さ。当たりの無い板で、体はその下の床に立つので、板の分だけ足が埋まって見える。伊賀1 の
	-- 広場と道の板（下げた後の上面 0.05・0.08。Config の Kyoten.YukaSage）と同じ高さにする。厚みの残りは床の下へ沈める
	local JIMEN_UE = 0.05
	local MICHI_UE = 0.08

	-- 曲輪の地面の色。門の壁で仕切った帯ごとに、外・三の丸・二の丸・本丸と奥へ進むほど硬い地面にする
	local obi = {
		{ name = "Honmaru", color = ISHIDATAMI, material = "Cobblestone" },
		{ name = "Ninomaru", color = JARI, material = "Pebble" },
		{ name = "Sannomaru", color = TSUCHI, material = "Ground" },
	}
	for index, item in obi do
		local kita, minami = monList[index], monList[index + 1]
		if kita and minami then
			local nagasa = minami.z - kita.z - atsusa
			oku(
				"Jimen",
				item.name,
				0,
				JIMEN_UE - 0.1,
				(kita.z + minami.z) / 2,
				kosei.kukakuSizeX - 2 * atsusa,
				0.2,
				nagasa,
				item.color,
				item.material
			)
		end
	end

	-- 道。つながりの線に沿って、土の色の帯を敷く（門の口もくぐる）
	local michiKazu = 0
	local ids = {}
	for id in kosei.kyoten do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, tsunagari in kosei.tsunagari do
		local a, b = kosei.kyoten[tsunagari.kyotenA], kosei.kyoten[tsunagari.kyotenB]
		if a and b then
			local points = { { x = a.x, z = a.z } }
			for _, point in tsunagari.keiyuten or {} do
				table.insert(points, { x = point.x, z = point.z })
			end
			table.insert(points, { x = b.x, z = b.z })
			for index = 1, #points - 1 do
				local p, q = points[index], points[index + 1]
				local dx, dz = q.x - p.x, q.z - p.z
				local nagasa = math.sqrt(dx * dx + dz * dz)
				if nagasa > 0.5 then
					-- 重なる道どうしの上の面がちらつかないよう、1 本ごとにわずかに高さをずらす
					michiKazu += 1
					oku(
						"Michi",
						`{tsunagari.kyotenA}_{tsunagari.kyotenB}`,
						(p.x + q.x) / 2,
						MICHI_UE - 0.15 + michiKazu * 0.004,
						(p.z + q.z) / 2,
						Iga2ShinShiro.MICHI_HABA,
						0.3,
						nagasa,
						MICHI,
						"Ground",
						math.deg(math.atan2(dx, dz))
					)
				end
			end
		end
	end

	-- 城壁の化粧。門の壁（サーバーが置く厚み 4・高さ 24 の灰色の板）を、石垣・漆喰・瓦で包む。門の口は空ける
	local function kabe(group: string, z: number, x0: number, x1: number)
		local nagasa = x1 - x0
		if nagasa <= 0.5 then
			return
		end
		local cx = (x0 + x1) / 2
		oku(group, "Ishigaki", cx, 4.5, z, nagasa, 9, atsusa + 4, ISHI, "Slate")
		oku(group, "Shikkui", cx, 15.5, z, nagasa, 13, atsusa + 1.2, SHIKKUI, "SmoothPlastic")
		oku(group, "Noki", cx, takasa - 1.4, z, nagasa, 1.2, atsusa + 6, KAWARA, "Slate")
		oku(group, "Mune", cx, takasa - 0.2, z, nagasa, 1.2, atsusa + 1.6, KAWARA, "Slate")
	end

	-- 櫓門。口の両脇の石の柱と、扉の高さより上を渡る櫓
	local function yaguramon(group: string, x: number, z: number, haba: number)
		local han = haba / 2
		for _, muki in { -1, 1 } do
			-- 柱は口の端から 2 だけ外へ離し、奥行きを抑える（門へ斜めに入る道の帯にかからないように）
			oku(group, "Hashira", x + muki * (han + 6), 7, z, 8, 14, 8, ISHI, "Slate")
			oku(group, "HashiraUe", x + muki * (han + 6), 19, z, 7, 10, 6.5, SHIKKUI, "SmoothPlastic")
		end
		oku(group, "Hari", x, takasa + 1, z, haba + 16, 2, 12, KI, "WoodPlanks")
		oku(group, "Yagura", x, takasa + 7, z, haba + 12, 10, 10, SHIKKUI, "SmoothPlastic")
		oku(group, "Noki", x, takasa + 12.6, z, haba + 20, 1.2, 18, KAWARA, "Slate")
		oku(group, "Yane", x, takasa + 14, z, haba + 14, 1.6, 11, KAWARA, "Slate")
		oku(group, "Mune", x, takasa + 15.4, z, haba + 10, 1.2, 4, KAWARA, "Slate")
	end

	for _, mon in monList do
		local han = mon.haba / 2
		kabe(`Kabe{mon.id}`, mon.z, -hanX + atsusa, mon.x - han - 10)
		kabe(`Kabe{mon.id}`, mon.z, mon.x + han + 10, hanX - atsusa)
		yaguramon(`Yaguramon{mon.id}`, mon.x, mon.z, mon.haba)
		-- 隅櫓。門の壁が外周の壁に当たる東西の端
		for _, muki in { -1, 1 } do
			local group = `Sumiyagura{mon.id}{if muki < 0 then "Nishi" else "Higashi"}`
			local x = muki * (hanX - 14)
			oku(group, "Ishigaki", x, 6, mon.z, 22, 12, 22, ISHI, "Slate")
			oku(group, "Ikkai", x, 17, mon.z, 18, 10, 18, SHIKKUI, "SmoothPlastic")
			oku(group, "Noki1", x, 22.6, mon.z, 25, 1.2, 25, KAWARA, "Slate")
			oku(group, "Nikai", x, 27, mon.z, 13, 8, 13, SHIKKUI, "SmoothPlastic")
			oku(group, "Noki2", x, 31.6, mon.z, 20, 1.2, 20, KAWARA, "Slate")
			oku(group, "Mune", x, 33, mon.z, 13, 1.6, 5, KAWARA, "Slate")
		end
	end

	-- 開かない門。兵站だけのつながりが門の壁を越える所（経由点の z が門の壁の z に重なる点）に、木の扉と閂の見た目を付ける
	local akazu: { [string]: boolean } = {}
	for _, tsunagari in kosei.heitanTsunagari do
		for _, point in tsunagari.keiyuten or {} do
			for _, mon in monList do
				local key = `{point.x}:{mon.z}`
				if math.abs(point.z - mon.z) < 0.5 and not akazu[key] then
					akazu[key] = true
					local group = `AkazuNoMon{mon.id}`
					local haba = 36
					yaguramon(group, point.x, mon.z, haba)
					for _, muki in { -1, 1 } do
						-- 扉は石垣（壁の中心から厚みの半分 + 2）より外の面に付ける
						local men = mon.z + muki * (atsusa / 2 + 2.8)
						oku(group, "Tobira", point.x, 10, men, haba, 20, 1.2, KI_KOI, "WoodPlanks")
						for _, y in { 4, 10, 16 } do
							oku(group, "Obi", point.x, y, men + muki * 0.7, haba, 0.8, 0.6, TETSU, "Metal")
						end
						oku(group, "Kannuki", point.x, 8, men + muki * 1.4, haba + 4, 1.6, 1.6, KI, "Wood")
					end
				end
			end
		end
	end

	-- 天守。敵軍の本陣（一番北の本陣）の西の、道と拠点から外れた所に、石垣と 4 重の櫓を積む。上の階は燃えている
	local honjinId: string? = nil
	for _, id in ids do
		if kosei.honjin[id] and kosei.gun[id] == "Tekigun" then
			honjinId = id
		end
	end
	local honjin = if honjinId then kosei.kyoten[honjinId] else nil
	if honjin then
		local x, z = honjin.x - honjin.sizeX / 2 - 130, honjin.z + 35
		oku("Tenshu", "Ishigaki1", x, 4, z, 72, 8, 72, ISHI, "Slate")
		oku("Tenshu", "Ishigaki2", x, 12, z, 64, 8, 64, ISHI, "Slate")
		local y = 16
		local kai = {
			{ haba = 54, takasa = 12 },
			{ haba = 42, takasa = 10 },
			{ haba = 30, takasa = 9 },
			{ haba = 20, takasa = 8 },
		}
		for index, item in kai do
			local ue = index >= 3
			oku(
				"Tenshu",
				`Kai{index}`,
				x,
				y + item.takasa / 2,
				z,
				item.haba,
				item.takasa,
				item.haba,
				SHIKKUI,
				"SmoothPlastic"
			)
			oku(
				"Tenshu",
				`Noki{index}`,
				x,
				y + item.takasa + 0.7,
				z,
				item.haba + 12,
				1.4,
				item.haba + 12,
				KAWARA,
				"Slate",
				0,
				ue
			)
			y += item.takasa + 1.4
		end
		oku("Tenshu", "Yane", x, y + 1, z, 22, 2, 12, KAWARA, "Slate")
		oku("Tenshu", "Mune", x, y + 2.8, z, 22, 1.6, 4, KAWARA, "Slate")
		for _, muki in { -1, 1 } do
			oku("Tenshu", "Shachi", x + muki * 10, y + 4.6, z, 1.6, 2.4, 1.6, KIN, "Metal")
		end
	end

	-- 砦。拠点ごとに、道から一番遠い角へ物見櫓と旗、四隅に短い柵
	local sen: { { ax: number, az: number, bx: number, bz: number } } = {}
	local function tasuSen(tsunagari: Tsunagari)
		local a, b = kosei.kyoten[tsunagari.kyotenA], kosei.kyoten[tsunagari.kyotenB]
		if not a or not b then
			return
		end
		local points = { { x = a.x, z = a.z } }
		for _, point in tsunagari.keiyuten or {} do
			table.insert(points, { x = point.x, z = point.z })
		end
		table.insert(points, { x = b.x, z = b.z })
		for index = 1, #points - 1 do
			table.insert(
				sen,
				{ ax = points[index].x, az = points[index].z, bx = points[index + 1].x, bz = points[index + 1].z }
			)
		end
	end
	for _, tsunagari in kosei.tsunagari do
		tasuSen(tsunagari)
	end
	local function senKyori(x: number, z: number): number
		local best = math.huge
		for _, s in sen do
			local dx, dz = s.bx - s.ax, s.bz - s.az
			local nagasa2 = dx * dx + dz * dz
			local t = if nagasa2 > 0 then math.clamp(((x - s.ax) * dx + (z - s.az) * dz) / nagasa2, 0, 1) else 0
			local px, pz = s.ax + dx * t - x, s.az + dz * t - z
			best = math.min(best, math.sqrt(px * px + pz * pz))
		end
		return best
	end
	for _, id in ids do
		local item = kosei.kyoten[id]
		local group = `Toride{id}`
		local hx, hz = item.sizeX / 2, item.sizeZ / 2
		local bestX, bestZ, bestKyori = 1, 1, -1
		for _, kado in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			local kx, kz = item.x + kado[1] * (hx - 8), item.z + kado[2] * (hz - 8)
			local kyori = senKyori(kx, kz)
			if kyori > bestKyori then
				bestX, bestZ, bestKyori = kado[1], kado[2], kyori
			end
			-- 柵（角から両側へ 14）。道にかかる柵は置かない
			local sx, sz = item.x + kado[1] * (hx - 7), item.z + kado[2] * hz
			if senKyori(sx, sz) >= Iga2ShinShiro.MICHI_AKI + 8 then
				oku(group, "SakuX", sx, 2.5, sz, 14, 5, 0.8, KI, "WoodPlanks")
			end
			sx, sz = item.x + kado[1] * hx, item.z + kado[2] * (hz - 7)
			if senKyori(sx, sz) >= Iga2ShinShiro.MICHI_AKI + 8 then
				oku(group, "SakuZ", sx, 2.5, sz, 0.8, 5, 14, KI, "WoodPlanks")
			end
		end
		local tx, tz = item.x + bestX * (hx - 8), item.z + bestZ * (hz - 8)
		for _, ashi in { { -3, -3 }, { 3, -3 }, { 3, 3 }, { -3, 3 } } do
			oku(group, "Ashi", tx + ashi[1], 7, tz + ashi[2], 1, 14, 1, KI, "Wood")
		end
		oku(group, "Dai", tx, 14.5, tz, 9, 1, 9, KI, "WoodPlanks")
		oku(group, "Tesuri", tx, 16.5, tz, 8, 3, 8, KI, "WoodPlanks")
		-- 城の中（一番北と一番南の門の壁の間）の味方軍の拠点（攻められている側）の物見櫓は燃えている
		local naka = #monList > 0 and item.z > monList[1].z and item.z < monList[#monList].z
		oku(group, "Yane", tx, 20.6, tz, 12, 1.2, 12, KAWARA, "Slate", 0, naka and kosei.gun[id] == "Mikatagun")
		oku(group, "Sao", tx + 5, 15, tz + 5, 0.5, 30, 0.5, KI, "Wood")
		oku(group, "Hata", tx + 5, 26.5, tz + 2.5, 0.3, 5, 5, HATA[kosei.gun[id]] or { 200, 200, 200 }, "Fabric")
	end

	return list
end

-- 部品の水平の箱（軸に平行な外接の四角）
function Iga2ShinShiro.hakoOf(buhin: Buhin): (number, number, number, number)
	local rad = math.rad(buhin.yaw)
	local c, s = math.abs(math.cos(rad)), math.abs(math.sin(rad))
	local hx = (buhin.sx * c + buhin.sz * s) / 2
	local hz = (buhin.sx * s + buhin.sz * c) / 2
	return buhin.x - hx, buhin.x + hx, buhin.z - hz, buhin.z + hz
end

-- 配置の構成（Haichi.luau の定義）から、この道具の読む形を作る
function Iga2ShinShiro.koseiOf(haichi: any): Kosei?
	local mejirushi = haichi and haichi.shikenMejirushi
	if not mejirushi or not mejirushi.mon then
		return nil
	end
	local gun, honjin = {}, {}
	for _, kyoten in haichi.kyoten do
		gun[kyoten.id] = kyoten.gun
		honjin[kyoten.id] = kyoten.honjin == true
	end
	return {
		kukakuSizeX = mejirushi.kukakuSizeX,
		kukakuSizeZ = mejirushi.kukakuSizeZ,
		kyoten = mejirushi.kyoten,
		tsunagari = mejirushi.tsunagari,
		mon = mejirushi.mon,
		heitanTsunagari = haichi.heitanTsunagari or {},
		gun = gun,
		honjin = honjin,
	}
end

return Iga2ShinShiro
