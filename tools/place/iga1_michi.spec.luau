--!strict
-- 伊賀1の仮版の目印の位置（iga1_kari.luau が置く位置）で、道の障壁（#129 の PM判断 2026-10-21 20:08。
-- src/shared/MichiShoheki.luau）の通れる範囲を作り、確認条件のうち位置だけで決まるものを確かめる。
-- 11拠点・13のつながりと出撃・退避の地点を行き来でき、拠点の戦う広さを削らず、落石の岩で道を塞げ、
-- 別の道の部隊が壁を挟んで交戦しないこと。Studio の歩きと戦いの確かめの代わりにはしない
local Config = require("../../src/shared/Config")
local Haichi = require("../../src/shared/Haichi")
local Hoshin = require("../../src/shared/Hoshin")
local MichiShoheki = require("../../src/shared/MichiShoheki")
local Zoen = require("../../src/shared/Zoen")
local Iga1Kari = require("./iga1_kari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- プレースの出撃地点（iga1_kari.spec.luau と同じ。伊賀の本陣の北の外、z = 440、x = -18・-6・6・18）
local SHUTSUGEKI = { { x = -18, z = 440 }, { x = -6, z = 440 }, { x = 6, z = 440 }, { x = 18, z = 440 } }

-- 落石の岩の並び（RakusekiService）。真ん中の岩の直径、左右の岩の直径と真ん中からの間隔、地面に沈める割合
local ROCK_SIDE_DIAMETER = 10
local ROCK_SIDE_OFFSET = 11
local ROCK_SINK = 0.25

local function nyuryoku(): MichiShoheki.Nyuryoku
	local haichi = Iga1Kari.HAICHI
	local kyoten = {}
	for _, item in haichi.kyoten do
		table.insert(kyoten, { id = item.id, x = item.x, z = item.z, sizeX = item.size, sizeZ = item.size })
	end
	local tsunagari = {}
	for _, item in haichi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.a, kyotenB = item.b, keiyuten = item.keiyuten })
	end
	local shutsugeki = {}
	for index, chiten in SHUTSUGEKI do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	local taihi = {}
	for _, item in haichi.taihi do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	local rakuseki = {}
	for _, item in haichi.rakuseki do
		table.insert(rakuseki, { id = item.id, kyotenA = item.a, kyotenB = item.b, x = item.x, z = item.z })
	end
	return { kyoten = kyoten, tsunagari = tsunagari, shutsugeki = shutsugeki, taihi = taihi, rakuseki = rakuseki }
end

local function centerOf(id: string): MichiShoheki.Point
	for _, item in Iga1Kari.HAICHI.kyoten do
		if item.id == id then
			return { x = item.x, z = item.z }
		end
	end
	error(`拠点 {id} が無い`)
end

-- つながりの道筋（拠点の中心 → 経由点 → 相手の拠点の中心）
local function michisujiOf(item: any): { MichiShoheki.Point }
	local points = { centerOf(item.a) }
	for _, point in item.keiyuten do
		table.insert(points, point)
	end
	table.insert(points, centerOf(item.b))
	return points
end

local function allClear(hani: MichiShoheki.TsukoHani, from: MichiShoheki.Point, route: { MichiShoheki.Point }): boolean
	local x, z = from.x, from.z
	for _, point in route do
		if not MichiShoheki.segmentClear(hani, x, z, point.x, point.z, 0) then
			return false
		end
		x, z = point.x, point.z
	end
	return true
end

local hani = MichiShoheki.build(nyuryoku())

test(
	"伊賀1の仮版の目印で範囲を作ると、問題も、つながりに無い重なり（近道）も無い",
	function()
		expect(hani.mondai).toEqual({})
		expect(MichiShoheki.chikamichiOf(hani)).toEqual({})
		local kinds: { [string]: number } = {}
		for _, shikaku in hani.shikaku do
			kinds[shikaku.kind] = (kinds[shikaku.kind] or 0) + 1
		end
		-- 拠点 11、道は13本のつながりの区間 24、足場は出撃地点の1つと退避地点の3つ、本陣の外の退避地点をつなぐ通路 3
		expect(kinds).toEqual({ Kyoten = 11, Michi = 24, Ashiba = 4, Tsuro = 3 })
		-- 落石地点 5 か所の両側に狭めの岩
		expect(#hani.sebame).toBe(10)
	end
)

test(
	"13本のつながりの道筋（部隊が経由点をたどる線）は、どれも範囲の中だけを通り、狭めの岩にかからない",
	function()
		expect(#Iga1Kari.HAICHI.tsunagari).toBe(13)
		for _, item in Iga1Kari.HAICHI.tsunagari do
			local points = michisujiOf(item)
			for index = 1, #points - 1 do
				local a, b = points[index], points[index + 1]
				expect(MichiShoheki.segmentClear(hani, a.x, a.z, b.x, b.z, 0)).toBe(true)
			end
		end
	end
)

test("11拠点の中の戦う広さ（通常拠点 80 × 80・本陣 110 × 110）は、どこも通れる", function()
	for _, item in Iga1Kari.HAICHI.kyoten do
		local half = item.size / 2
		for dx = -half, half, 5 do
			for dz = -half, half, 5 do
				expect(MichiShoheki.contains(hani, item.x + dx, item.z + dz)).toBe(true)
			end
		end
	end
end)

test(
	"出撃地点と退避地点に立て、伊賀の本陣と範囲の中だけを通って行き来できる",
	function()
		local honjin = centerOf("IgaHonjin")
		local chitenList = table.clone(SHUTSUGEKI)
		for _, item in Iga1Kari.HAICHI.taihi do
			table.insert(chitenList, { x = item.x, z = item.z })
		end
		for _, chiten in chitenList do
			expect(MichiShoheki.contains(hani, chiten.x, chiten.z, Config.MichiShoheki.AshibaYoyu - 1)).toBe(true)
			local iki = MichiShoheki.route(hani, honjin.x, honjin.z, { chiten }, 0)
			expect(allClear(hani, honjin, iki)).toBe(true)
			local kaeri = MichiShoheki.route(hani, chiten.x, chiten.z, { honjin }, 0)
			expect(allClear(hani, chiten, kaeri)).toBe(true)
		end
	end
)

test(
	"どの拠点からどの拠点へも、範囲の中だけを通る道筋があり、個体も壁を回り込んで着く",
	function()
		local list = Iga1Kari.HAICHI.kyoten
		for _, a in list do
			for _, b in list do
				if a ~= b then
					local route = MichiShoheki.route(hani, a.x, a.z, { { x = b.x, z = b.z } }, 0)
					expect(allClear(hani, { x = a.x, z = a.z }, route)).toBe(true)
					expect(route[#route]).toEqual({ x = b.x, z = b.z })
				end
			end
		end
		-- 個体の歩き（縁から KotaiFuchi 内側）でも、伊賀の本陣から風魔の本陣へ次の点をたどって着く
		local fuchi = Config.MichiShoheki.KotaiFuchi
		local from, to = centerOf("IgaHonjin"), centerOf("FumaHonjin")
		local x, z = from.x, from.z
		local arrived = false
		for _ = 1, 60 do
			local nx, nz = MichiShoheki.nextPoint(hani, x, z, to.x, to.z, fuchi)
			expect(MichiShoheki.segmentClear(hani, x, z, nx, nz, fuchi)).toBe(true)
			x, z = nx, nz
			if math.abs(x - to.x) < 1e-6 and math.abs(z - to.z) < 1e-6 then
				arrived = true
				break
			end
		end
		expect(arrived).toBe(true)
	end
)

test(
	"落石地点では、岩の並ぶ線の上の道を落石の岩の並びより狭め、岩で塞げる",
	function()
		-- 左右の岩の、地面の高さでの外の端（真ん中からの距離）
		local radius = ROCK_SIDE_DIAMETER / 2
		local lift = ROCK_SIDE_DIAMETER * (0.5 - ROCK_SINK)
		local rockHalf = ROCK_SIDE_OFFSET + math.sqrt(radius * radius - lift * lift)
		expect(Config.MichiShoheki.SebameHaba / 2 < rockHalf).toBe(true)
		for _, item in Iga1Kari.HAICHI.rakuseki do
			local a, b = centerOf(item.a), centerOf(item.b)
			local dx, dz = b.x - a.x, b.z - a.z
			local length = math.sqrt(dx * dx + dz * dz)
			local plus, minus = MichiShoheki.habaAlong(hani, item.x, item.z, -dz / length, dx / length)
			expect(plus <= rockHalf).toBe(true)
			expect(minus <= rockHalf).toBe(true)
			-- 岩を落とさなければ、狭めの間を通れる
			expect(plus >= Config.MichiShoheki.SebameHaba / 2 - 0.5).toBe(true)
			expect(minus >= Config.MichiShoheki.SebameHaba / 2 - 0.5).toBe(true)
		end
	end
)

-- 大火計地域の目印（iga1_kari.luau の DAIKAKEI）を、範囲と同じ向きのある四角にする。yaw は前の向き（北から時計回りの度）で、
-- sizeZ の辺がこの向きに沿う（道具が置く部品の LookVector と Size.Z）。kind は重なりの計算に使わない
local function daikakeiShikaku(item: any): MichiShoheki.Shikaku
	local angle = math.rad(item.yaw)
	return {
		id = `Daikakei:{item.id}`,
		kind = "Ashiba",
		x = item.x,
		z = item.z,
		ux = math.sin(angle),
		uz = -math.cos(angle),
		hu = item.sizeZ / 2,
		hv = item.sizeX / 2,
		ref = item.id,
	}
end

-- 点が地域の中か（DaikakeiService と同じく、地域の中の座標で縁の上も中）
local function chiikiNoNaka(chiiki: MichiShoheki.Shikaku, x: number, z: number): boolean
	local dx, dz = x - chiiki.x, z - chiiki.z
	local u, v = dx * chiiki.ux + dz * chiiki.uz, -dx * chiiki.uz + dz * chiiki.ux
	return math.abs(u) <= chiiki.hu and math.abs(v) <= chiiki.hv
end

test(
	"大火計地域 D1・D2・D3 は、どれも通れる範囲（道の四角）と重なる。D2 は門前–川辺の道の門前寄りで、中心が範囲の中にあり、"
		.. "門前の拠点の四角と R2 の狭めの岩にかからず、部隊の道筋が中を通る（#124 の PM判断 2026-10-27）",
	function()
		expect(#Iga1Kari.HAICHI.daikakei).toBe(3)
		local d2: MichiShoheki.Shikaku? = nil
		for _, item in Iga1Kari.HAICHI.daikakei do
			local chiiki = daikakeiShikaku(item)
			local kasanari = 0
			for _, shikaku in hani.shikaku do
				kasanari += MichiShoheki.kasanariOf(chiiki, shikaku)
			end
			if kasanari <= 0 then
				error(`大火計地域 {item.id} が通れる範囲と重ならない`)
			end
			if item.id == "D2" then
				d2 = chiiki
			end
		end
		local chiiki = d2 :: MichiShoheki.Shikaku
		expect(MichiShoheki.contains(hani, chiiki.x, chiiki.z)).toBe(true)
		-- 重なるのは門前–川辺の道だけで、地域のほぼすべて（9 割 9 分より多く）が道の上
		local menseki = 4 * chiiki.hu * chiiki.hv
		local michi = 0
		for _, shikaku in hani.shikaku do
			local kasanari = MichiShoheki.kasanariOf(chiiki, shikaku)
			if kasanari > 1e-6 then
				expect(shikaku.kind).toBe("Michi")
				expect(shikaku.ref).toBe("Kawabe-Monzen")
				michi += kasanari
			end
		end
		expect(michi > 0.99 * menseki).toBe(true)
		for _, sebame in hani.sebame do
			expect(MichiShoheki.kasanariOf(chiiki, sebame)).toBe(0)
		end
		-- 川辺から門前へ向かう部隊は、経由点から門前の中心へ道の真ん中を通り、地域の中を抜ける
		local keiyuten: MichiShoheki.Point? = nil
		for _, item in Iga1Kari.HAICHI.tsunagari do
			if item.a == "Monzen" and item.b == "Kawabe" then
				keiyuten = item.keiyuten[1]
			end
		end
		local from, to = keiyuten :: MichiShoheki.Point, centerOf("Monzen")
		local naka = 0
		for t = 0, 1, 0.01 do
			if chiikiNoNaka(chiiki, from.x + (to.x - from.x) * t, from.z + (to.z - from.z) * t) then
				naka += 1
			end
		end
		expect(naka > 30).toBe(true)
	end
)

test(
	"誰も入れない大火計地域（MichiShoheki.hairenaiOf。名札が今使える地点にしない）は、今の D1〜D3 には無く、前の版の D2 "
		.. "（門前の北 (0, 215) の 110 × 50）だけになる（#124 の暫定 C）",
	function()
		-- MichiShohekiService と同じく、長さの向きは目印の右の向き（前の向き yaw から時計回りに 90 度）で、大きさの X がその向き
		local function chiikiOf(item: any): MichiShoheki.DaikakeiChiiki
			local angle = math.rad(item.yaw)
			return {
				id = item.id,
				x = item.x,
				z = item.z,
				ux = math.cos(angle),
				uz = math.sin(angle),
				hu = item.sizeX / 2,
				hv = item.sizeZ / 2,
			}
		end
		local ima, mae = {}, {}
		for _, item in Iga1Kari.HAICHI.daikakei do
			table.insert(ima, chiikiOf(item))
			table.insert(
				mae,
				if item.id == "D2"
					then chiikiOf({ id = "D2", x = 0, z = 215, sizeX = 110, sizeZ = 50, yaw = 0 })
					else chiikiOf(item)
			)
		end
		expect(#ima).toBe(3)
		expect(MichiShoheki.hairenaiOf(hani, ima)).toEqual({})
		expect(MichiShoheki.hairenaiOf(hani, mae)).toEqual({ "D2" })
	end
)

test(
	"柵と岩壁の部品は、面を Takasa から切り立たせて丸い頂を載せ、頂も板も NPC の歩く所と戻す所にかからない（#129 の 10/22 11:45）",
	function()
		local buhin = MichiShoheki.kabeBuhinOf(hani)
		local settei = Config.MichiShoheki
		local kinds: { [string]: number } = {}
		local higashi = 0
		for _, item in buhin do
			kinds[item.kind] = (kinds[item.kind] or 0) + 1
			expect(item.men >= settei.Takasa).toBe(true)
			expect(item.itadaki).toBe(settei.Atsusa)
			expect(item.ue).toBe(item.men + settei.Atsusa / 2)
			-- 伊賀の本陣の東の柵（区画の x 59、ワールドの x 3059。10/22 の Studio の Saku1〜5）は面 17・上の端 19
			if item.kind == "Saku" and math.abs(item.x - 59) < 1e-6 and item.z > 450 and item.z < 570 then
				expect(item.men).toBe(17)
				expect(item.ue).toBe(19)
				higashi += 1
			end
			-- 板と頂の下のどこも、個体を出す位置・歩く先（縁から KotaiFuchi 内側）と、プレイヤーを戻す所（縁から FukkiFuchi
			-- 内側）にかからない
			local vx, vz = -item.uz, item.ux
			for t = -0.5, 0.5, 0.125 do
				for d = -0.5, 0.5, 0.25 do
					local x = item.x + item.ux * item.nagasa * t + vx * item.atsusa * d
					local z = item.z + item.uz * item.nagasa * t + vz * item.atsusa * d
					expect(MichiShoheki.contains(hani, x, z, settei.KotaiFuchi)).toBe(false)
				end
			end
			-- 部品の長さの中ほどの頂の一番高い所は範囲の外（立てても FukkiMachi 秒で中へ戻す）。門の脇で道の縁に接する短い部品
			-- （長さ 8 未満。伊賀1では門前・竹林・川辺の柵の 1.8〜4.1 の3つ）は、道の縁から SotoYoyu の内に入るので除く
			if item.nagasa >= settei.Atsusa * 2 then
				expect(MichiShoheki.contains(hani, item.x, item.z, -settei.SotoYoyu)).toBe(false)
			end
		end
		expect(kinds.Saku).toBe(156)
		expect((kinds.Iwakabe or 0) > 0).toBe(true)
		expect(higashi).toBe(5)
		-- 落石地点の狭めの岩（上は平ら）は、高さ 5 の台の上から跳んだ体の中心（一番上で 17 前後）より高い
		expect(MichiShoheki.sebameTakasaOf()).toBe(20)
	end
)

test(
	"別のつながりの道の部隊が、壁を挟んで交戦を始める距離（Kosen 節の StartDistance）まで近づかない",
	function()
		local samples: { { tsunagari: number, x: number, z: number } } = {}
		for index, item in Iga1Kari.HAICHI.tsunagari do
			local points = michisujiOf(item)
			for k = 1, #points - 1 do
				local a, b = points[k], points[k + 1]
				local length = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
				local steps = math.ceil(length / 4)
				for step = 0, steps do
					local t = step / steps
					table.insert(samples, { tsunagari = index, x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t })
				end
			end
		end
		local limit = Config.Kosen.StartDistance
		local across = 0
		for i = 1, #samples do
			local p = samples[i]
			for j = i + 1, #samples do
				local q = samples[j]
				if p.tsunagari ~= q.tsunagari then
					local dx, dz = p.x - q.x, p.z - q.z
					if
						dx * dx + dz * dz < limit * limit and not MichiShoheki.segmentClear(hani, p.x, p.z, q.x, q.z, 0)
					then
						across += 1
					end
				end
			end
		end
		expect(across).toBe(0)
	end
)

-- 個体として出ていない上忍のデータの歩き（MichiShoheki.aruku。JoninService が部隊を進める間隔ごとに呼ぶ）を、
-- 1回に kyori ずつ max 回まで繰り返す。各区間がまっすぐ範囲の中だけを通ったか（kisei の落石の岩の線も越えなかったか）・
-- 着いたか・最後の位置・歩いた道のりを返す
local function arukiTsuzukeru(
	from: MichiShoheki.Point,
	to: MichiShoheki.Point,
	kyori: number,
	tomari: number,
	max: number,
	kisei: MichiShoheki.Kisei?
): (boolean, boolean, MichiShoheki.Point, number)
	local x, z = from.x, from.z
	local clear = true
	local michinori = 0
	for _ = 1, max do
		local nx, nz, arrived =
			MichiShoheki.aruku(hani, x, z, to.x, to.z, kyori, tomari, Config.MichiShoheki.KotaiFuchi, kisei)
		if not MichiShoheki.segmentClear(hani, x, z, nx, nz, 0) or MichiShoheki.iwaKoeru(hani, x, z, nx, nz, kisei) then
			clear = false
		end
		michinori += math.sqrt((nx - x) ^ 2 + (nz - z) ^ 2)
		x, z = nx, nz
		if arrived then
			return clear, true, { x = x, z = z }, michinori
		end
	end
	return clear, false, { x = x, z = z }, michinori
end

-- 上忍（Stats 節の Jonin）が部隊を進める間隔（Butai 節の MoveInterval）に歩く距離
local IPPO = Config.Stats.Jonin.WalkSpeed * Config.Butai.MoveInterval

test(
	"個体として出ていない上忍は、峠のふもと（中央）から川上（右上）へ、壁を横切らずに道を通って歩く（#129 の 10/21 22:20 の PM判断）",
	function()
		local kawakami = centerOf("Kawakami")
		-- 峠のふもとの中心と、峠のふもとと川辺の間の道の途中（部隊を失った所）から。まっすぐ行くと壁を横切る
		for _, from in { centerOf("Fumoto"), { x = 75, z = -140 } } do
			expect(MichiShoheki.segmentClear(hani, from.x, from.z, kawakami.x, kawakami.z, 0)).toBe(false)
			local clear, arrived, last, michinori = arukiTsuzukeru(from, kawakami, IPPO, 0, 400)
			expect(clear).toBe(true)
			expect(arrived).toBe(true)
			expect(last).toEqual(kawakami)
			local massugu = math.sqrt((kawakami.x - from.x) ^ 2 + (kawakami.z - from.z) ^ 2)
			expect(michinori > massugu + 50).toBe(true)
		end
		-- 門前（中央の南）から川辺（右上）へも、経由点 (170, 220) の曲がり角を回る
		local monzen, kawabe = centerOf("Monzen"), centerOf("Kawabe")
		expect(MichiShoheki.segmentClear(hani, monzen.x, monzen.z, kawabe.x, kawabe.z, 0)).toBe(false)
		local clear, arrived = arukiTsuzukeru(monzen, kawabe, IPPO, 0, 400)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
	end
)

test(
	"部隊を失った上忍の個体の戻る位置（次の経由点へ 20 先の点）は、道の上で壁の向こうへ向かない",
	function()
		local from, kawakami = { x = 75, z = -140 }, centerOf("Kawakami")
		local x, z =
			MichiShoheki.aruku(hani, from.x, from.z, kawakami.x, kawakami.z, 20, 0, Config.MichiShoheki.KotaiFuchi)
		expect(MichiShoheki.contains(hani, x, z, Config.MichiShoheki.KotaiFuchi - 0.1)).toBe(true)
		expect(MichiShoheki.segmentClear(hani, from.x, from.z, x, z, 0)).toBe(true)
		expect(math.abs(math.sqrt((x - from.x) ^ 2 + (z - from.z) ^ 2) - 20) < 0.01).toBe(true)
	end
)

test(
	"部隊へ戻る上忍は、別の道の上の部隊の位置へ壁越しに飛ばず、道を通って HomeRadius まで近づく",
	function()
		-- 川辺と峠のふもとの間の道の経由点から、川辺と川上の間の道の経由点の部隊へ
		local from, butai = { x = 150, z = -80 }, { x = 330, z = -130 }
		expect(MichiShoheki.segmentClear(hani, from.x, from.z, butai.x, butai.z, 0)).toBe(false)
		local tomari = Config.Jittaikaken.HomeRadius
		local clear, arrived, last = arukiTsuzukeru(from, butai, IPPO, tomari, 400)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		expect(math.sqrt((last.x - butai.x) ^ 2 + (last.z - butai.z) ^ 2) <= tomari + 0.01).toBe(true)
		expect(MichiShoheki.segmentClear(hani, last.x, last.z, butai.x, butai.z, 0)).toBe(true)
	end
)

test(
	"どの拠点からどの拠点へも、個体として出ていない上忍の歩きは壁を横切らずに着く",
	function()
		local list = Iga1Kari.HAICHI.kyoten
		for _, a in list do
			for _, b in list do
				if a ~= b then
					local clear, arrived, last = arukiTsuzukeru({ x = a.x, z = a.z }, { x = b.x, z = b.z }, 30, 0, 200)
					expect(clear).toBe(true)
					expect(arrived).toBe(true)
					expect(last).toEqual({ x = b.x, z = b.z })
				end
			end
		end
	end
)

-- 落石の岩の並び（RakusekiService の fusagiOf）。区間の両端の拠点を結ぶ向きに直角に、左右の岩の外の端まで 16、真ん中の岩の太さ 14
local function fusagiOf(item: any): MichiShoheki.Shikaku
	local a, b = centerOf(item.a), centerOf(item.b)
	local dx, dz = b.x - a.x, b.z - a.z
	local length = math.sqrt(dx * dx + dz * dz)
	return {
		id = `Fusagi:{item.id}`,
		kind = "Fusagi",
		x = item.x,
		z = item.z,
		ux = -dz / length,
		uz = dx / length,
		hu = ROCK_SIDE_OFFSET + ROCK_SIDE_DIAMETER / 2,
		hv = 7,
		ref = item.id,
	}
end

local function rakusekiOf(id: string): any
	for _, item in Iga1Kari.HAICHI.rakuseki do
		if item.id == id then
			return item
		end
	end
	error(`落石地点 {id} が無い`)
end

-- 個体の歩き（JoninKotaiService・GeninKotaiService・EnemyService が次の点へ歩かせる）を、次の点へ ippo ずつ近づく形で
-- max 回まで繰り返す。どの一歩もまっすぐ範囲の中だけを通り狭めの岩にかからなかったか（kisei の落石の岩の並びにも
-- かからなかったか）・着いたか・最後の位置を返す
local function kotaiTsuzukeru(
	from: MichiShoheki.Point,
	to: MichiShoheki.Point,
	ippo: number,
	max: number,
	kisei: MichiShoheki.Kisei?
): (boolean, boolean, MichiShoheki.Point)
	local fuchi = Config.MichiShoheki.KotaiFuchi
	local x, z = from.x, from.z
	for _ = 1, max do
		local nx, nz = MichiShoheki.nextPoint(hani, x, z, to.x, to.z, fuchi, kisei)
		local d = math.sqrt((nx - x) ^ 2 + (nz - z) ^ 2)
		local mx, mz = nx, nz
		if d > ippo then
			mx, mz = x + (nx - x) / d * ippo, z + (nz - z) / d * ippo
		end
		if
			not MichiShoheki.segmentClear(hani, x, z, mx, mz, 0) or MichiShoheki.iwaKakaru(hani, x, z, mx, mz, kisei)
		then
			return false, false, { x = x, z = z }
		end
		x, z = mx, mz
		if x == to.x and z == to.z then
			return true, true, { x = x, z = z }
		end
	end
	return true, false, { x = x, z = z }
end

test(
	"九十九折りの道の R3 と風魔の本陣の間（10/22 の Studio で敵将2 を置いた所）から峠のふもとの部隊へ、上忍の歩きが R3 の曲がり角を回って着く",
	function()
		-- ワールドの (2985, -470)。部隊 Teki2 の位置はワールドの (3033.7, -173)
		local from, butai = { x = -15, z = -470 }, { x = 33.7, z = -173 }
		expect(MichiShoheki.segmentClear(hani, from.x, from.z, butai.x, butai.z, 0)).toBe(false)
		local tomari = Config.Jittaikaken.HomeRadius
		local clear, arrived, last = arukiTsuzukeru(from, butai, IPPO, tomari, 400)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		expect(math.sqrt((last.x - butai.x) ^ 2 + (last.z - butai.z) ^ 2) <= tomari + 0.02).toBe(true)
		-- Studio で止まった所（ワールドの (2976.6, -412.8)）の次の点へは、まっすぐ行ける（前は北東の曲がり角の口へ替わり、
		-- R3 の東の狭めの岩にかかった）
		local fuchi = Config.MichiShoheki.KotaiFuchi
		local nx, nz = MichiShoheki.nextPoint(hani, -23.4, -412.8, butai.x, butai.z, fuchi)
		expect(MichiShoheki.segmentClear(hani, -23.4, -412.8, nx, nz, 0)).toBe(true)
	end
)

test(
	"九十九折りの道と、落石地点 R1〜R5 の曲がり角の近くのどこからでも、上忍の歩きも個体の歩きも、壁と狭めの岩を回って道の両端の拠点へ着く",
	function()
		local fuchi = Config.MichiShoheki.KotaiFuchi
		local function tashikameru(from: MichiShoheki.Point, item: any)
			for _, to in { centerOf(item.a), centerOf(item.b) } do
				local clear, arrived = arukiTsuzukeru(from, to, IPPO, 0, 200)
				local kotaiClear, kotaiArrived = kotaiTsuzukeru(from, to, 4, 400)
				if not (clear and arrived and kotaiClear and kotaiArrived) then
					error(`({from.x}, {from.z}) から {item.a}-{item.b} の ({to.x}, {to.z}) へ着かない`)
				end
			end
		end
		local count = 0
		-- 落石地点の曲がり角の 30 四方
		for _, item in Iga1Kari.HAICHI.rakuseki do
			for dx = -30, 30, 6 do
				for dz = -30, 30, 6 do
					local from = { x = item.x + dx, z = item.z + dz }
					if MichiShoheki.contains(hani, from.x, from.z, fuchi) then
						tashikameru(from, item)
						count += 1
					end
				end
			end
		end
		-- 峠の中腹と風魔の本陣の間の九十九折りの道の上（道筋から左右へ 16 まで）
		local tsuzura: any = nil
		for _, item in Iga1Kari.HAICHI.tsunagari do
			if item.a == "Chufuku" and item.b == "FumaHonjin" then
				tsuzura = item
			end
		end
		local points = michisujiOf(tsuzura)
		for k = 1, #points - 1 do
			local a, b = points[k], points[k + 1]
			local length = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
			local ux, uz = (b.x - a.x) / length, (b.z - a.z) / length
			for s = 0, length, 12 do
				for _, offset in { -16, 0, 16 } do
					local from = { x = a.x + ux * s - uz * offset, z = a.z + uz * s + ux * offset }
					if MichiShoheki.contains(hani, from.x, from.z, fuchi) then
						tashikameru(from, { a = tsuzura.a, b = tsuzura.b })
						count += 1
					end
				end
			end
		end
		expect(count > 200).toBe(true)
	end
)

-- 部隊から離れた上忍の帰還（#129 の PM判断 2026-10-22 09:45「永続落石を『消えるまで待つ』帰還にしない」）。
-- 風魔を止める R3 の岩（試合の終わりまで残る）の、風魔の本陣の側に置いた敵将2（10/22 の Studio と同じ (2985, -470)）が、
-- 峠のふもとの部隊 Teki2 へ戻る場合で確かめる。座標は #117 で北へ延ばした後の、R3 と風魔の本陣の間

-- 方針の判断に渡す伊賀1の仮版の拠点とつながり（HoshinService の kyotenInputs・tsunagariInputs と同じ形。道のりは経由点を
-- たどった長さ）。gunOf で拠点の軍を書き換え、blocked で塞いだつながり（Haichi.pairKey と同じ「A-B」）を渡す
local function hoshinOf(
	gunOf: { [string]: string }?,
	blocked: { [string]: { [string]: boolean } }?
): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local kyotenList: { Hoshin.Kyoten } = {}
	for _, item in Iga1Kari.HAICHI.kyoten do
		local gun = if gunOf and gunOf[item.id] then gunOf[item.id] else item.gun
		table.insert(kyotenList, {
			id = item.id,
			gun = gun :: any,
			x = item.x,
			z = item.z,
			taikyuRate = 1,
			kogeki = false,
			honjin = item.honjin,
		})
	end
	local tsunagariList: { Hoshin.Tsunagari } = {}
	for _, item in Iga1Kari.HAICHI.tsunagari do
		local points = michisujiOf(item)
		local length = 0
		for k = 1, #points - 1 do
			length += math.sqrt((points[k + 1].x - points[k].x) ^ 2 + (points[k + 1].z - points[k].z) ^ 2)
		end
		local key = if item.a < item.b then `{item.a}-{item.b}` else `{item.b}-{item.a}`
		table.insert(tsunagariList, {
			kyotenA = item.a,
			kyotenB = item.b,
			length = length,
			blocked = if blocked then blocked[key] :: any else nil,
			keiyuten = item.keiyuten,
		})
	end
	return kyotenList, tsunagariList
end

-- 軍 gun の上忍が中を通り抜けない拠点（HoshinService が MichiShohekiService.setTooranaiProvider で渡すものと同じ。自分の軍でない拠点）
local function tooranaiOf(kyotenList: { Hoshin.Kyoten }, gun: string): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, item in kyotenList do
		if item.gun ~= gun then
			result[item.id] = true
		end
	end
	return result
end

local R3_TEKI = { ["Chufuku-FumaHonjin"] = { Tekigun = true } }
local TOMARI = Config.Jittaikaken.HomeRadius
local FUCHI = Config.MichiShoheki.KotaiFuchi
-- 敵将2 を置いた所（ワールドの (2985, -700)）と、部隊 Teki2 の位置（ワールドの (3033.7, -173)。峠のふもとの中）
local KEIKEN = { x = -15, z = -700 }
local TEKI2 = { x = 33.7, z = -173 }

local function kyori(a: MichiShoheki.Point, b: MichiShoheki.Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

test(
	"迂回できない例: R3 の岩で風魔の本陣の側に切られた敵将2 は、峠のふもとの部隊へ行けず（迂回路は伊賀の拠点の中を通る）、"
		.. "データの歩きも個体の次の点も岩へ向かわずにとどまる。岩のこちら側から測った合流先の判断で、風魔の本陣を通って"
		.. "崖上か水源へ歩いて着き、その間ずっと部隊へは行けないままで行き先が替わらない",
	function()
		local kyotenList, tsunagariList = hoshinOf(nil, R3_TEKI)
		local r3 = fusagiOf(rakusekiOf("R3"))
		local kisei: MichiShoheki.Kisei = { fusagi = { r3 }, tooranai = tooranaiOf(kyotenList, "Tekigun") }
		-- 岩が無ければ R3 の通り道を抜けて行ける
		expect(MichiShoheki.tsujiru(hani, KEIKEN.x, KEIKEN.z, TEKI2.x, TEKI2.z, FUCHI, nil)).toBe(true)
		-- 置いた所と、10/22 の Studio で岩の並びの手前に止まった所（延ばす前の (2974, -408)。今の R3 では (2974, -638)）から、部隊へは行けない
		for _, from in { KEIKEN, { x = -26, z = -638.5 } } do
			expect(MichiShoheki.tsujiru(hani, from.x, from.z, TEKI2.x, TEKI2.z, FUCHI, kisei)).toBe(false)
			local x, z, arrived = MichiShoheki.aruku(hani, from.x, from.z, TEKI2.x, TEKI2.z, IPPO, TOMARI, FUCHI, kisei)
			expect({ x, z, arrived }).toEqual({ from.x, from.z, false })
			expect({ MichiShoheki.nextPoint(hani, from.x, from.z, TEKI2.x, TEKI2.z, FUCHI, kisei) }).toEqual({
				from.x,
				from.z,
			})
			-- 岩を越えずに向かえる拠点は、岩のこちら側の風魔の本陣だけ
			local hashi = MichiShoheki.hashiOf(hani, from.x, from.z, FUCHI, kisei) :: { [string]: number }
			local ids = {}
			for id in hashi do
				table.insert(ids, id)
			end
			expect(ids).toEqual({ "FumaHonjin" })
		end
		-- 合流先の判断（HoshinService の joninInputOf と同じ形。まだどこにも着いていない）
		local hashi = MichiShoheki.hashiOf(hani, KEIKEN.x, KEIKEN.z, FUCHI, kisei)
		local jonin: Hoshin.Jonin = {
			id = "ShikenJonin2",
			gun = "Tekigun",
			position = KEIKEN,
			kyoten = nil,
			mokutekiKyoten = nil,
			atKyoten = false,
			hashi = hashi,
		}
		local decision = Hoshin.decideJonin(jonin, kyotenList, tsunagariList, {})
		local target = decision.kyoten :: string
		expect(decision.kind).toBe("Kyoten")
		expect(target == "Gakeue" or target == "Suigen").toBe(true)
		expect(decision.next).toBe("FumaHonjin")
		-- hashi を渡さなければ、今までどおり岩の向こうの峠の中腹から測って選ぶ（峠の中腹は本陣へつながらないので待つ）
		local mukashi = table.clone(jonin)
		mukashi.hashi = nil
		mukashi.kyoten = "Chufuku"
		expect(Hoshin.decideJonin(mukashi, kyotenList, tsunagariList, {}).kind).toBe("Stay")
		-- HoshinService が道の次の拠点ずつ歩かせる（拠点の外からは次の拠点の中心へ、拠点の中からはつながりの経由点をたどる）
		local here = { x = KEIKEN.x, z = KEIKEN.z }
		local previous: Hoshin.JoninDecision? = decision
		local kyoten: string? = nil
		local hops = {}
		for _ = 1, 4 do
			local input: Hoshin.Jonin = {
				id = "ShikenJonin2",
				gun = "Tekigun",
				position = here,
				kyoten = kyoten,
				mokutekiKyoten = nil,
				atKyoten = kyoten ~= nil,
				previous = previous,
				hashi = MichiShoheki.hashiOf(hani, here.x, here.z, FUCHI, kisei),
			}
			local d = Hoshin.decideJonin(input, kyotenList, tsunagariList, {})
			-- 状態が変わらない間は、行き先が替わらない（同じ拠点の間を行き来しない）
			expect(d.kyoten).toBe(target)
			previous = d
			local hop = d.next
			if not hop then
				break
			end
			table.insert(hops, hop)
			local points: { MichiShoheki.Point } = {}
			if kyoten then
				for _, item in Iga1Kari.HAICHI.tsunagari do
					if item.a == kyoten and item.b == hop then
						for _, point in item.keiyuten do
							table.insert(points, point)
						end
					elseif item.a == hop and item.b == kyoten then
						for index = #item.keiyuten, 1, -1 do
							table.insert(points, item.keiyuten[index])
						end
					end
				end
			end
			table.insert(points, centerOf(hop))
			for _, point in points do
				local clear, arrived, last = arukiTsuzukeru(here, point, IPPO, 0, 200, kisei)
				expect(clear).toBe(true)
				expect(arrived).toBe(true)
				here = last
				-- 歩いている間も、部隊へは行けないまま（行き先を往復しない）
				expect(MichiShoheki.tsujiru(hani, here.x, here.z, TEKI2.x, TEKI2.z, FUCHI, kisei)).toBe(false)
			end
			kyoten = hop
		end
		expect(hops).toEqual({ "FumaHonjin", target })
		expect(kyori(here, centerOf(target)) < 0.02).toBe(true)
		-- 岩が消えたら（状態が変わったら）、着いた拠点から部隊へ行けて、峠のふもとへ着く
		expect(MichiShoheki.tsujiru(hani, here.x, here.z, TEKI2.x, TEKI2.z, FUCHI, nil)).toBe(true)
		local clear, arrived, last = arukiTsuzukeru(here, TEKI2, IPPO, TOMARI, 400, nil)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		expect(kyori(last, TEKI2) <= TOMARI + 0.02).toBe(true)
	end
)

test(
	"迂回できる例: 川辺が風魔の拠点なら、R3 の岩で切られた敵将2 は風魔の本陣・水源・川上・川辺を回る迂回路で同じ部隊へ戻る。"
		.. "データの歩きも個体の歩きも、途中で入れ替わっても、岩の線を越えずに着く",
	function()
		local kyotenList = hoshinOf({ Kawabe = "Tekigun" }, R3_TEKI)
		local r3 = fusagiOf(rakusekiOf("R3"))
		local kisei: MichiShoheki.Kisei = { fusagi = { r3 }, tooranai = tooranaiOf(kyotenList, "Tekigun") }
		expect(kisei.tooranai).toEqual({ IgaHonjin = true, Monzen = true, Chikurin = true })
		expect(MichiShoheki.tsujiru(hani, KEIKEN.x, KEIKEN.z, TEKI2.x, TEKI2.z, FUCHI, kisei)).toBe(true)
		-- データの歩き（個体として出ていない上忍）
		local clear, arrived, last, michinori = arukiTsuzukeru(KEIKEN, TEKI2, IPPO, TOMARI, 400, kisei)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		expect(kyori(last, TEKI2) <= TOMARI + 0.02).toBe(true)
		-- R3 の通り道を抜ける道（岩が無ければ 500 ほど）より、ずっと長く回った（風魔の本陣・水源・川上・川辺・峠のふもと）
		expect(michinori > 900).toBe(true)
		-- 個体の歩き
		local kotaiClear, kotaiArrived, kotaiLast = kotaiTsuzukeru(KEIKEN, TEKI2, 4, 600, kisei)
		expect(kotaiClear).toBe(true)
		expect(kotaiArrived).toBe(true)
		expect(kotaiLast).toEqual(TEKI2)
		-- 遠く（データ）から近く（個体）へ、近くから遠くへ途中で入れ替わっても、同じ決まりで着く
		local _, _, naka = arukiTsuzukeru(KEIKEN, TEKI2, IPPO, TOMARI, 40, kisei)
		local c1, a1 = kotaiTsuzukeru(naka, TEKI2, 4, 600, kisei)
		expect(c1 and a1).toBe(true)
		local _, _, naka2 = kotaiTsuzukeru(KEIKEN, TEKI2, 4, 120, kisei)
		local c2, a2 = arukiTsuzukeru(naka2, TEKI2, IPPO, TOMARI, 400, kisei)
		expect(c2 and a2).toBe(true)
		-- 迂回の途中でも、部隊へ行ける判断は替わらない
		for _, point in { naka, naka2 } do
			expect(MichiShoheki.tsujiru(hani, point.x, point.z, TEKI2.x, TEKI2.z, FUCHI, kisei)).toBe(true)
		end
	end
)

test(
	"R5 の岩で風魔を塞ぐと、川上から風魔の本陣へ、伊賀の拠点を通り抜けない上忍の歩きは迂回路が無くとどまって岩をすり抜けず、"
		.. "川辺が風魔の拠点なら川辺・峠のふもと・九十九折りの道を回って着く",
	function()
		local kawakami, honjin = centerOf("Kawakami"), centerOf("FumaHonjin")
		local r5 = fusagiOf(rakusekiOf("R5"))
		local kyotenList = hoshinOf()
		local tozasu: MichiShoheki.Kisei = { fusagi = { r5 }, tooranai = tooranaiOf(kyotenList, "Tekigun") }
		expect(MichiShoheki.tsujiru(hani, kawakami.x, kawakami.z, honjin.x, honjin.z, FUCHI, tozasu)).toBe(false)
		local clear, arrived, last = arukiTsuzukeru(kawakami, honjin, IPPO, 0, 50, tozasu)
		expect(clear).toBe(true)
		expect(arrived).toBe(false)
		expect(last).toEqual(kawakami)
		local kawabeTeki = hoshinOf({ Kawabe = "Tekigun" })
		local ukai: MichiShoheki.Kisei = { fusagi = { r5 }, tooranai = tooranaiOf(kawabeTeki, "Tekigun") }
		local clear2, arrived2, last2, michinori = arukiTsuzukeru(kawakami, honjin, IPPO, 0, 400, ukai)
		expect(clear2).toBe(true)
		expect(arrived2).toBe(true)
		expect(kyori(last2, honjin) < 0.02).toBe(true)
		expect(michinori > 1000).toBe(true)
	end
)

test(
	"R3 の岩で風魔を塞ぐと、九十九折りの道と R3 の曲がり角の近くのどこからでも、上忍の歩きと個体の歩きは岩のこちら側の端の"
		.. "拠点へだけ行けて着き、向こう側の端へは岩へ向かわずにとどまる（近くと遠くで同じ。hashi もこちら側の端だけ）",
	function()
		local kyotenList = hoshinOf()
		local r3 = rakusekiOf("R3")
		local kisei: MichiShoheki.Kisei = { fusagi = { fusagiOf(r3) }, tooranai = tooranaiOf(kyotenList, "Tekigun") }
		local chufuku, honjin = centerOf("Chufuku"), centerOf("FumaHonjin")
		local tsuzura: any = nil
		for _, item in Iga1Kari.HAICHI.tsunagari do
			if item.a == "Chufuku" and item.b == "FumaHonjin" then
				tsuzura = item
			end
		end
		local samples: { MichiShoheki.Point } = {}
		for dx = -30, 30, 10 do
			for dz = -30, 30, 10 do
				table.insert(samples, { x = r3.x + dx, z = r3.z + dz })
			end
		end
		local points = michisujiOf(tsuzura)
		for k = 1, #points - 1 do
			local a, b = points[k], points[k + 1]
			local length = kyori(a, b)
			local ux, uz = (b.x - a.x) / length, (b.z - a.z) / length
			for t = 0, length, 20 do
				for _, offset in { -14, 0, 14 } do
					table.insert(samples, { x = a.x + ux * t - uz * offset, z = a.z + uz * t + ux * offset })
				end
			end
		end
		local count = 0
		for _, from in samples do
			-- 範囲の中で、岩の体（縁から KotaiFuchi まで）の外の点
			if not MichiShoheki.contains(hani, from.x, from.z, FUCHI) then
				continue
			end
			local dx, dz = from.x - r3.x, from.z - r3.z
			if math.abs(dz) < 7 + FUCHI and math.abs(dx) < 16 + FUCHI then
				continue
			end
			count += 1
			local ikeru = {
				Chufuku = MichiShoheki.tsujiru(hani, from.x, from.z, chufuku.x, chufuku.z, FUCHI, kisei),
				FumaHonjin = MichiShoheki.tsujiru(hani, from.x, from.z, honjin.x, honjin.z, FUCHI, kisei),
			}
			if ikeru.Chufuku == ikeru.FumaHonjin then
				error(`({from.x}, {from.z}) から行ける端が1つでない`)
			end
			for id, to in { Chufuku = chufuku, FumaHonjin = honjin } do
				local clear, arrived, last = arukiTsuzukeru(from, to, IPPO, 0, 200, kisei)
				local kotaiClear, kotaiArrived, kotaiLast = kotaiTsuzukeru(from, to, 4, 400, kisei)
				if not (clear and kotaiClear) then
					error(`({from.x}, {from.z}) から {id} への歩きが岩か壁を越えた`)
				end
				if ikeru[id] then
					if not (arrived and kotaiArrived) then
						error(`({from.x}, {from.z}) から行ける {id} へ着かない`)
					end
				elseif arrived or kotaiArrived or kyori(last, from) > 0 or kyori(kotaiLast, from) > 0 then
					error(`({from.x}, {from.z}) から行けない {id} へ向かって歩いた`)
				end
			end
			local hashi = MichiShoheki.hashiOf(hani, from.x, from.z, FUCHI, kisei)
			if hashi then
				local kochira = if ikeru.Chufuku then "Chufuku" else "FumaHonjin"
				local muko = if ikeru.Chufuku then "FumaHonjin" else "Chufuku"
				if hashi[kochira] == nil or hashi[muko] ~= nil then
					error(`({from.x}, {from.z}) の hashi が岩のこちら側の端でない`)
				end
			end
		end
		expect(count > 40).toBe(true)
	end
)

-- 増援（#181）の個体の歩き。将（データの位置 G にとどまる）の後ろの道に出した増援の部隊のデータを、道筋（ButaiService と同じ
-- MichiShoheki.route）に沿って Zoen 節の Speed で進め、個体を考える間隔ごとにデータの位置＋自分の位置（offset）へ向かわせる
-- （EnemyService の部隊について歩く動き。HomeRadius の内なら止まる）。個体は Humanoid:MoveTo のように、次の点（nextPoint）の
-- TEMAE 手前で止まり、次の点が TEMAE より近ければ歩き出さない。個体が将から KotaiGouryuKyori の内に来たか・最後の位置・
-- 歩き出さずにいた判断の回数の一番長い続きを返す
local TEMAE = 0.8
local function zoenKotaiTsuzukeru(
	G: MichiShoheki.Point,
	start: MichiShoheki.Point,
	route: { MichiShoheki.Point },
	from: MichiShoheki.Point,
	offset: MichiShoheki.Point,
	max: number
): (boolean, MichiShoheki.Point, number)
	local dt = Config.EnemyAI.AITickInterval
	local ippo = Config.Zoen.Speed * dt
	local dx, dz = start.x, start.z
	local index = 1
	local x, z = from.x, from.z
	local tomatta, nagai = 0, 0
	for _ = 1, max do
		local rest = ippo
		while rest > 0 and index <= #route do
			local p = route[index]
			local d = kyori({ x = dx, z = dz }, p)
			if d <= rest then
				dx, dz, rest, index = p.x, p.z, rest - d, index + 1
			else
				dx, dz, rest = dx + (p.x - dx) / d * rest, dz + (p.z - dz) / d * rest, 0
			end
		end
		if kyori({ x = x, z = z }, G) <= Config.Zoen.KotaiGouryuKyori then
			return true, { x = x, z = z }, nagai
		end
		local gx, gz = MichiShoheki.clamp(hani, dx + offset.x, dz + offset.z, FUCHI)
		if kyori({ x = x, z = z }, { x = gx, z = gz }) > Config.GeninKotai.HomeRadius then
			local nx, nz = MichiShoheki.nextPoint(hani, x, z, gx, gz, FUCHI)
			local d = kyori({ x = x, z = z }, { x = nx, z = nz })
			local susumu = if d <= TEMAE then 0 else math.min(ippo, d - TEMAE)
			if susumu <= 0 then
				tomatta += 1
				nagai = math.max(nagai, tomatta)
			else
				tomatta = 0
				local mx, mz = x + (nx - x) / d * susumu, z + (nz - z) / d * susumu
				if not MichiShoheki.segmentClear(hani, x, z, mx, mz, 0) then
					error(`増援の個体の一歩 ({x}, {z}) → ({mx}, {mz}) が壁を越えた`)
				end
				x, z = mx, mz
			end
		else
			tomatta = 0
		end
	end
	return false, { x = x, z = z }, nagai
end

test(
	"川辺で止まった将へ、後ろの道（川辺と門前の間）に出た増援の個体は、Humanoid が次の点の手前で止まる歩きでも、道の縁の近くで止まり続けずに将の近くへ来る（#181。10/23 の Studio で1体が将から 51 で歩かずに止まった場面）",
	function()
		local kyotenList, tsunagariList = hoshinOf()
		local count = 0
		for _, G in { { x = 262, z = 34 }, { x = 280, z = 40 }, { x = 300, z = 60 } } do
			local walker: Hoshin.Butai = {
				id = "Mikata1",
				gun = "Mikatagun",
				position = G,
				hoshin = "Koryaku",
				tanto = "Monzen",
				kyoten = "Kawabe",
				atKyoten = true,
			}
			local michi = Hoshin.zoenMichi(walker, kyotenList, tsunagariList, Config.Zoen.Kyori) :: Hoshin.ZoenMichi
			local shutsugen = Zoen.shutsugenOf(michi.points) :: Zoen.Shutsugen
			local sx, sz = MichiShoheki.clamp(hani, shutsugen.position.x, shutsugen.position.z, FUCHI)
			local waypoints = table.clone(shutsugen.keiyuten)
			table.insert(waypoints, shutsugen.mokutekichi)
			local route = MichiShoheki.route(hani, sx, sz, waypoints, FUCHI)
			-- 個体を出す位置（GeninKotaiService。データの位置から WideSpread の円の中を範囲の中へ寄せた点）と、部隊の中の自分の位置
			local spread = Config.GeninKotai.Spread
			for ox = -40, 40, 10 do
				for oz = -40, 40, 10 do
					if ox * ox + oz * oz <= Config.GeninKotai.WideSpread ^ 2 then
						local fx, fz = MichiShoheki.clamp(hani, sx + ox, sz + oz, FUCHI)
						for _, offset in
							{
								{ x = 0, z = 0 },
								{ x = spread * 0.7, z = -spread * 0.7 },
								{ x = -spread * 0.7, z = spread * 0.7 },
							}
						do
							count += 1
							local tsuita, last, nagai = zoenKotaiTsuzukeru(
								G,
								{ x = sx, z = sz },
								route,
								{ x = fx, z = fz },
								offset,
								240
							)
							if not tsuita or nagai >= 2 then
								error(
									`将 ({G.x}, {G.z}) の増援の個体が ({fx}, {fz}) から将の近くへ来ない（最後 ({last.x}, {last.z})・将から {kyori(
										last,
										G
									)}・歩き出さない続き {nagai}）`
								)
							end
						end
					end
				end
			end
		end
		expect(count > 300).toBe(true)
	end
)

-- 左・中央・右の攻め筋（#117 の PM判断 2026-11-04 09:02）。部隊の攻略の行き先は道のりで決まるので、実際の目印の道のりで確かめる

local function michinoriOf(ids: { string }): number
	local total = 0
	for index = 1, #ids - 1 do
		local found = false
		for _, item in Iga1Kari.HAICHI.tsunagari do
			if
				(item.a == ids[index] and item.b == ids[index + 1])
				or (item.b == ids[index] and item.a == ids[index + 1])
			then
				local points = michisujiOf(item)
				for k = 1, #points - 1 do
					total += kyori(points[k], points[k + 1])
				end
				found = true
			end
		end
		if not found then
			error(`{ids[index]} と {ids[index + 1]} はつながっていない`)
		end
	end
	return total
end

test(
	"敵軍の通常拠点は、左・中央・右の筋に2つずつあり、3本の筋はそれぞれ別の道で風魔の本陣へ着く",
	function()
		local suji = { Hidari = 0, Chuo = 0, Migi = 0 }
		for _, item in Iga1Kari.HAICHI.kyoten do
			if item.gun == "Tekigun" and not item.honjin then
				local key = if item.x < 0 then "Hidari" elseif item.x > 0 then "Migi" else "Chuo"
				suji[key] += 1
			end
		end
		expect(suji).toEqual({ Hidari = 2, Chuo = 2, Migi = 2 })
		-- 伊賀の本陣から風魔の本陣までの道のりは、3本とも前の 1370〜1385 から約 220 だけ延びる
		local hidari = michinoriOf({ "IgaHonjin", "Monzen", "Chikurin", "Gakeshita", "Gakeue", "FumaHonjin" })
		local chuo = michinoriOf({ "IgaHonjin", "Monzen", "Kawabe", "Fumoto", "Chufuku", "FumaHonjin" })
		local migi = michinoriOf({ "IgaHonjin", "Monzen", "Kawabe", "Kawakami", "Suigen", "FumaHonjin" })
		for _, michinori in { hidari, chuo, migi } do
			expect(michinori > 1580 and michinori < 1630).toBe(true)
		end
	end
)

test(
	"開始時の攻略の行き先は道のりで決まり、竹林の味方の将は左の崖下へ、門前の味方の将は川辺を通って峠のふもとへ、峠のふもとのアウンは川辺へ向かう"
		.. "（カルマだけは配置の優先の攻略目標で左の竹林へ）",
	function()
		local kyotenList, tsunagariList = hoshinOf()
		local function ikisaki(gun: string, kyoten: string, yusen: string?): Hoshin.Decision
			local at = centerOf(kyoten)
			local item: Hoshin.Butai = {
				id = "Koryaku",
				gun = gun :: any,
				hoshin = "Koryaku",
				tanto = kyoten,
				position = { x = at.x, z = at.z },
				kyoten = kyoten,
				atKyoten = true,
				yusen = yusen,
			} :: any
			return Hoshin.decide(item, kyotenList, tsunagariList, {})
		end
		local hidari = ikisaki("Mikatagun", "Chikurin")
		expect(hidari.kyoten).toBe("Gakeshita")
		expect(hidari.next).toBe("Gakeshita")
		local chuo = ikisaki("Mikatagun", "Monzen")
		expect(chuo.kyoten).toBe("Fumoto")
		expect(chuo.next).toBe("Kawabe")
		local aun = ikisaki("Tekigun", "Fumoto")
		expect(aun.kyoten).toBe("Kawabe")
		-- カルマの Teki2 は、配置の優先の攻略目標で左の竹林へ（#117 の PM判断追記 2026-11-10。峠のふもと→竹林の道をそのまま進む）
		local teki2: Haichi.Butai? = nil
		for _, item in (Haichi.get("Iga1") :: Haichi.Haichi).butai do
			if item.id == "Teki2" then
				teki2 = item
			end
		end
		local karma = ikisaki("Tekigun", (teki2 :: Haichi.Butai).kyoten, (teki2 :: Haichi.Butai).yusen)
		expect(karma.kyoten).toBe("Chikurin")
		expect(karma.next).toBe("Chikurin")
		expect(karma.yusenKaijo).toBe(nil)
		-- 崖下を落としたら、左の筋を進む
		kyotenList = hoshinOf({ Gakeshita = "Mikatagun" })
		expect(ikisaki("Mikatagun", "Gakeshita").kyoten).toBe("Gakeue")
	end
)

test(
	"壁の部品の端を見た目のために動かすと、端の面がほかの部品の横の面と重ならず（ちらつかず）、壁に隙間が空かない",
	function()
		-- MichiShohekiService と同じ値（端を出す・引く長さと、つなぎ目に足す長さ）
		local dashi, hiki, tsugime = 0.4, 0.6, 0.1
		local buhin = MichiShoheki.kabeBuhinOf(hani)
		local chosei = MichiShoheki.hashiChoseiOf(buhin, dashi, hiki, tsugime)
		type Karada = { x: number, z: number, ux: number, uz: number, hu: number, hv: number }
		local karada: { Karada } = {}
		local ugoita = 0
		for index, item in buhin do
			local a, b = chosei[index][1], chosei[index][2]
			if a ~= 0 or b ~= 0 then
				ugoita += 1
			end
			local shift = (b - a) / 2
			karada[index] = {
				x = item.x + item.ux * shift,
				z = item.z + item.uz * shift,
				ux = item.ux,
				uz = item.uz,
				hu = (item.nagasa + tsugime + a + b) / 2,
				hv = item.atsusa / 2,
			}
		end
		expect(ugoita > 40).toBe(true)
		local function inside(k: Karada, x: number, z: number, yoyu: number): boolean
			local dx, dz = x - k.x, z - k.z
			return math.abs(dx * k.ux + dz * k.uz) <= k.hu + yoyu and math.abs(-dx * k.uz + dz * k.ux) <= k.hv + yoyu
		end
		for index, k in karada do
			for _, sign in { -1, 1 } do
				local ex, ez = k.x + sign * k.ux * k.hu, k.z + sign * k.uz * k.hu
				-- 端の面の真ん中が、ほぼ直角に交わる部品の横の面（端の面とほぼ平行な面）から 0.2 より近くない
				for otherIndex, o in karada do
					if otherIndex ~= index and math.abs(k.ux * o.ux + k.uz * o.uz) <= 0.3 then
						local dx, dz = ex - o.x, ez - o.z
						local u = math.abs(dx * o.ux + dz * o.uz) - o.hu
						local v = math.abs(-dx * o.uz + dz * o.ux) - o.hv
						if u <= 0 and math.abs(v) < 0.2 then
							error(
								`{buhin[index].kind}{buhin[index].bango} の端が {buhin[otherIndex].kind}{buhin[otherIndex].bango} の面と重なる`
							)
						end
					end
				end
			end
			-- 引いた端の、元の端までの間は、ほかの部品の体の中（隙間が空かない）
			local item = buhin[index]
			for e, sign in { -1, 1 } do
				local d = chosei[index][e]
				if d < 0 then
					local motoX = item.x + sign * item.ux * (item.nagasa / 2)
					local motoZ = item.z + sign * item.uz * (item.nagasa / 2)
					for _, t in { 0.05, 0.5, 1 } do
						for _, w in { -0.9, 0, 0.9 } do
							local px = motoX - sign * item.ux * -d * t - item.uz * w * item.atsusa / 2
							local pz = motoZ - sign * item.uz * -d * t + item.ux * w * item.atsusa / 2
							local covered = false
							for otherIndex, o in karada do
								if otherIndex ~= index and inside(o, px, pz, 0.01) then
									covered = true
									break
								end
							end
							if not covered then
								error(`{item.kind}{item.bango} の引いた端に隙間 ({px}, {pz})`)
							end
						end
					end
				end
			end
		end
	end
)
