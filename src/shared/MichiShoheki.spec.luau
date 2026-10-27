--!strict
local Config = require("./Config")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 検査で使う幅（Config.luau の既定と同じ値。既定を直しても検査の形は変わらないよう、ここに持つ）
local SETTEI: MichiShoheki.Settei = {
	MichiHaba = 40,
	KyotenYoyu = 2,
	AshibaYoyu = 8,
	AshibaHaba = 24,
	SebameHaba = 28,
	SebameAtsusa = 8,
	Atsusa = 4,
}

-- 北の拠点 K2 (0, -300) と南の拠点 K1 (0, 0)（どちらも 80 × 80）を、東の経由点 (100, -150) で曲がる道でつなぐ。
-- 出撃地点は K1 の南の外、退避地点は K1 の東の外。落石地点は経由点に置く
local function haichi(rakuseki: boolean?): MichiShoheki.Nyuryoku
	return {
		kyoten = {
			{ id = "K1", x = 0, z = 0, sizeX = 80, sizeZ = 80 },
			{ id = "K2", x = 0, z = -300, sizeX = 80, sizeZ = 80 },
		},
		tsunagari = {
			{ kyotenA = "K1", kyotenB = "K2", keiyuten = { { x = 100, z = -150 } } },
		},
		shutsugeki = { { id = "1", x = -6, z = 70 }, { id = "2", x = 6, z = 70 } },
		taihi = { { id = "T1", x = 100, z = 20 } },
		rakuseki = if rakuseki then { { id = "R1", kyotenA = "K1", kyotenB = "K2", x = 100, z = -150 } } else {},
	}
end

local function find(hani: MichiShoheki.TsukoHani, id: string): MichiShoheki.Shikaku?
	for _, shikaku in hani.shikaku do
		if shikaku.id == id then
			return shikaku
		end
	end
	return nil
end

-- 道筋の各区間がまっすぐ通れるか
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

test(
	"拠点は範囲の縁から KyotenYoyu 広げた四角で、拠点の中の戦う広さ（80 × 80）は全部通れる",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		local k1 = find(hani, "Kyoten:K1") :: MichiShoheki.Shikaku
		expect(k1.hu).toBe(42)
		expect(k1.hv).toBe(42)
		for x = -40, 40, 8 do
			for z = -40, 40, 8 do
				expect(MichiShoheki.contains(hani, x, z)).toBe(true)
			end
		end
		-- 拠点の南の縁の外（道も足場も無い所）は通れない
		expect(MichiShoheki.contains(hani, 30, 43)).toBe(false)
		expect(MichiShoheki.contains(hani, 30, 41)).toBe(true)
	end
)

test("道は拠点の中心から経由点を通る幅 MichiHaba の帯で、幅の外は通れない", function()
	local hani = MichiShoheki.build(haichi(), SETTEI)
	-- K1 の中心 → 経由点 (100, -150) の区間の中ほど (50, -75)。区間に直角な向き
	local length = math.sqrt(100 * 100 + 150 * 150)
	local nx, nz = 150 / length, 100 / length
	expect(MichiShoheki.contains(hani, 50, -75)).toBe(true)
	expect(MichiShoheki.contains(hani, 50 + nx * 19, -75 + nz * 19)).toBe(true)
	expect(MichiShoheki.contains(hani, 50 + nx * 21, -75 + nz * 21)).toBe(false)
	expect(MichiShoheki.contains(hani, 50 - nx * 21, -75 - nz * 21)).toBe(false)
	-- 道の外を横切る近道（K1 の中心から K2 の中心へまっすぐ）は通れない
	expect(MichiShoheki.segmentClear(hani, 0, 0, 0, -300)).toBe(false)
	expect(MichiShoheki.segmentClear(hani, 0, 0, 100, -150)).toBe(true)
	expect(#hani.mondai).toBe(0)
	expect(#MichiShoheki.chikamichiOf(hani)).toBe(0)
end)

test(
	"曲がり角の外側は、両側の帯の縁が1点で会う（角の外をぎざぎざにしない）",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- 経由点 (100, -150) で、(100, -150) の向きから (-100, -150) の向きへ曲がる。外側は東
		local l = math.sqrt(100 * 100 + 150 * 150)
		local d1x, d1z = 100 / l, -150 / l
		local d2x, d2z = -100 / l, -150 / l
		-- 外側（右手）の直角な向き
		local r1x, r1z = -d1z, d1x
		local r2x, r2z = -d2z, d2x
		-- 両側の帯の外側の縁の交わる点（留めの点）
		local cosTheta = d1x * d2x + d1z * d2z
		local theta = math.acos(cosTheta)
		local e = 20 * math.tan(theta / 2)
		local mx, mz = 100 + r1x * 20 + d1x * e, -150 + r1z * 20 + d1z * e
		expect(mx).toBeNear(100 + r2x * 20 - d2x * e, 1e-6)
		expect(mz).toBeNear(-150 + r2z * 20 - d2z * e, 1e-6)
		-- 留めの点の少し内側は通れ、少し外側は通れない
		local bx, bz = (r1x + r2x), (r1z + r2z)
		local bl = math.sqrt(bx * bx + bz * bz)
		bx, bz = bx / bl, bz / bl
		expect(MichiShoheki.contains(hani, mx - bx * 0.5, mz - bz * 0.5)).toBe(true)
		expect(MichiShoheki.contains(hani, mx + bx * 0.5, mz + bz * 0.5)).toBe(false)
		-- 留めの点で2つの壁の区間が会う
		local meets = 0
		for _, kabe in hani.kabe do
			if math.abs(kabe.bx - mx) < 0.01 and math.abs(kabe.bz - mz) < 0.01 then
				meets += 1
			end
			if math.abs(kabe.ax - mx) < 0.01 and math.abs(kabe.az - mz) < 0.01 then
				meets += 1
			end
		end
		expect(meets).toBe(2)
	end
)

test("拠点の門は道の帯の幅だけ開き、門の脇の縁には柵がある", function()
	local hani = MichiShoheki.build(haichi(), SETTEI)
	-- K1 の中心から (100, -150) の向きの道は、北の縁（z = -42）を x ≈ 28 で横切る
	expect(MichiShoheki.contains(hani, 28, -44)).toBe(true)
	expect(MichiShoheki.contains(hani, -30, -44)).toBe(false)
	local saku, iwakabe = 0, 0
	for _, kabe in hani.kabe do
		if kabe.kind == "Saku" then
			saku += 1
			expect(string.sub(kabe.shikaku, 1, 7)).toBe("Kyoten:")
		else
			iwakabe += 1
		end
	end
	expect(saku > 0).toBe(true)
	expect(iwakabe > 0).toBe(true)
end)

test("壁は範囲の縁にだけ置き、壁の内側は通れて外側は通れない", function()
	local hani = MichiShoheki.build(haichi(), SETTEI)
	expect(#hani.kabe > 0).toBe(true)
	for _, kabe in hani.kabe do
		local mx, mz = (kabe.ax + kabe.bx) / 2, (kabe.az + kabe.bz) / 2
		expect(MichiShoheki.contains(hani, mx - kabe.nx * 0.2, mz - kabe.nz * 0.2)).toBe(true)
		expect(MichiShoheki.contains(hani, mx + kabe.nx * 0.2, mz + kabe.nz * 0.2)).toBe(false)
		-- 外を向く向きは区間に直角で長さ 1
		local dx, dz = kabe.bx - kabe.ax, kabe.bz - kabe.az
		expect(dx * kabe.nx + dz * kabe.nz).toBeNear(0, 1e-6)
		expect(kabe.nx * kabe.nx + kabe.nz * kabe.nz).toBeNear(1, 1e-9)
	end
end)

test(
	"出っ張った角の壁は厚みだけ延ばして角の外をふさぎ、門の脇の引っ込んだ角は延ばさない",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- K1 の南西の角 (-42, 42) は出っ張った角（直角）
		local corner = 0
		for _, kabe in hani.kabe do
			if math.abs(kabe.bx + 42) < 0.01 and math.abs(kabe.bz - 42) < 0.01 then
				expect(kabe.nobashiB).toBeNear(SETTEI.Atsusa, 1e-6)
				corner += 1
			end
			if math.abs(kabe.ax + 42) < 0.01 and math.abs(kabe.az - 42) < 0.01 then
				expect(kabe.nobashiA).toBeNear(SETTEI.Atsusa, 1e-6)
				corner += 1
			end
		end
		expect(corner).toBe(2)
		-- 門の脇（拠点の柵が道の帯の縁で終わる所）は引っ込んだ角なので延ばさない
		local gate = 0
		for _, kabe in hani.kabe do
			if kabe.kind == "Saku" and math.abs(kabe.az + 42) < 0.01 and math.abs(kabe.bz + 42) < 0.01 then
				-- 北の縁の柵で、門に接する側の端
				for _, other in hani.kabe do
					if
						other.kind == "Iwakabe"
						and math.abs(other.ax - kabe.bx) < 0.01
						and math.abs(other.az - kabe.bz) < 0.01
					then
						expect(kabe.nobashiB).toBe(0)
						expect(other.nobashiA).toBe(0)
						gate += 1
					end
				end
			end
		end
		expect(gate >= 1).toBe(true)
	end
)

-- 部品の高さを決める値（Config.luau の既定と同じ値）
local BUHIN_SETTEI: MichiShoheki.BuhinSettei = { Takasa = 17, Atsusa = 4, KabeNagasa = 24 }

test(
	"壁の部品は、面を Takasa から切り立たせた上に厚みと同じ太さの丸い頂を載せ、上に平らな足場を残さず、範囲へ出ない",
	function()
		local hani = MichiShoheki.build(haichi(true), SETTEI)
		local buhin = MichiShoheki.kabeBuhinOf(hani, BUHIN_SETTEI)
		local nagasa: { [string]: number } = {}
		local kinds: { [string]: number } = {}
		local menList: { [number]: boolean } = {}
		for index, item in buhin do
			expect(item.bango).toBe(index)
			kinds[item.kind] = (kinds[item.kind] or 0) + 1
			-- 柵は Takasa、岩壁は Takasa に 0・0.75・1.5・2.25 を足した面
			if item.kind == "Saku" then
				expect(item.men).toBe(17)
			else
				local dan = (item.men - 17) / 0.75
				expect(dan).toBeNear(math.round(dan), 1e-9)
				expect(dan >= 0 and dan <= 3).toBe(true)
				menList[item.men] = true
			end
			-- 頂の直径は壁の厚みと同じ（板の上の平らな面を覆い、厚みの外へ出ない）。上の端は面に半径を足した高さ
			expect(item.atsusa).toBe(4)
			expect(item.itadaki).toBe(item.atsusa)
			expect(item.ue).toBe(item.men + 2)
			expect(item.nagasa <= BUHIN_SETTEI.KabeNagasa + 1e-9).toBe(true)
			expect(item.ux * item.ux + item.uz * item.uz).toBeNear(1, 1e-9)
			nagasa[item.shikaku] = (nagasa[item.shikaku] or 0) + item.nagasa
			-- 部品の厚みと長さの中（頂の下）のどこも、NPC の個体を出す位置・歩く先（縁から KotaiFuchi 内側）にかからない
			local vx, vz = -item.uz, item.ux
			for t = -0.5, 0.5, 0.125 do
				for d = -0.5, 0.5, 0.25 do
					local x = item.x + item.ux * item.nagasa * t + vx * item.atsusa * d
					local z = item.z + item.uz * item.nagasa * t + vz * item.atsusa * d
					expect(MichiShoheki.contains(hani, x, z, 2)).toBe(false)
				end
			end
			-- 部品の長さの中ほどの、厚みの真ん中（頂の一番高い所）は範囲の外（縁から SotoYoyu 1.5 より外）
			expect(MichiShoheki.contains(hani, item.x, item.z, -1.5)).toBe(false)
		end
		expect((kinds.Saku or 0) > 0).toBe(true)
		expect((kinds.Iwakabe or 0) > 0).toBe(true)
		-- 岩壁の面は部品ごとに変わる（4 段のうち 2 段以上が出る）
		local dansu = 0
		for _ in menList do
			dansu += 1
		end
		expect(dansu >= 2).toBe(true)
		-- 部品は壁の区間を、出っ張った角で延ばした分まで隙間なく覆う
		local kukan: { [string]: number } = {}
		for _, kabe in hani.kabe do
			local length = math.sqrt((kabe.bx - kabe.ax) ^ 2 + (kabe.bz - kabe.az) ^ 2)
			if length >= 0.05 then
				kukan[kabe.shikaku] = (kukan[kabe.shikaku] or 0) + length + kabe.nobashiA + kabe.nobashiB
			end
		end
		for id, total in kukan do
			expect(nagasa[id]).toBeNear(total, 1e-6)
		end
		-- 落石地点の狭めの岩は上が平らで、岩壁の一番高い面より高い
		expect(MichiShoheki.sebameTakasaOf(BUHIN_SETTEI)).toBe(20)
	end
)

test(
	"出撃地点はまとめて1つの足場、拠点と道に重ならない足場は通路でつなぎ、拠点から歩いて行ける",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		local shutsugeki = find(hani, "Ashiba:Shutsugeki") :: MichiShoheki.Shikaku
		expect(shutsugeki.hu).toBe(6 + SETTEI.AshibaYoyu)
		expect(shutsugeki.hv).toBe(SETTEI.AshibaYoyu)
		expect(find(hani, "Tsuro:Shutsugeki") ~= nil).toBe(true)
		expect(find(hani, "Ashiba:Taihi:T1") ~= nil).toBe(true)
		expect(find(hani, "Tsuro:Taihi:T1") ~= nil).toBe(true)
		for _, chiten in { { x = -6, z = 70 }, { x = 6, z = 70 }, { x = 100, z = 20 } } do
			expect(MichiShoheki.contains(hani, chiten.x, chiten.z, SETTEI.AshibaYoyu - 1)).toBe(true)
			local route = MichiShoheki.route(hani, 0, 0, { chiten }, 0)
			expect(allClear(hani, { x = 0, z = 0 }, route)).toBe(true)
			expect(route[#route]).toEqual(chiten)
		end
	end
)

test(
	"落石地点では、岩の並ぶ線の上の道の幅を SebameHaba まで狭め、狭めの岩は通れない",
	function()
		local hani = MichiShoheki.build(haichi(true), SETTEI)
		expect(#hani.sebame).toBe(2)
		-- 岩の並ぶ線は、K1 と K2 の中心を結ぶ向き（北）に直角な東西
		local east, west = MichiShoheki.habaAlong(hani, 100, -150, 1, 0)
		expect(east).toBeNear(SETTEI.SebameHaba / 2, 0.3)
		expect(west).toBeNear(SETTEI.SebameHaba / 2, 0.3)
		expect(MichiShoheki.contains(hani, 100 + 13, -150)).toBe(true)
		expect(MichiShoheki.contains(hani, 100 + 15, -150)).toBe(false)
		expect(MichiShoheki.contains(hani, 100 - 15, -150)).toBe(false)
		-- 狭めの間は通れ、狭めの岩を横切る線は通れない
		expect(MichiShoheki.segmentClear(hani, 100, -140, 100, -160)).toBe(true)
		expect(MichiShoheki.segmentClear(hani, 100 + 17, -140, 100 + 17, -160)).toBe(false)
		-- 部隊の道筋（拠点の中心と経由点を結ぶ線）は狭めにかからない
		expect(MichiShoheki.segmentClear(hani, 0, 0, 100, -150)).toBe(true)
		expect(MichiShoheki.segmentClear(hani, 100, -150, 0, -300)).toBe(true)
		-- 狭めの岩の中の点は、岩の外の通れる所へ寄せる
		local x, z = MichiShoheki.clamp(hani, 100 + 18, -150, 1)
		expect(MichiShoheki.contains(hani, x, z, 0.99)).toBe(true)
	end
)

test("狭めの岩にさえぎられる個体は、岩の間の通り道の中ほどを通る", function()
	local hani = MichiShoheki.build(haichi(true), SETTEI)
	expect(hani.sebameKuchi).toEqual({ { x = 100, z = -150 } })
	-- 経由点の南の東の縁寄りから、経由点の北の東の縁寄りへ。まっすぐでは東の狭めの岩（x 114 から東）の 1 横を通る
	local fromX, fromZ = 113, -140
	local toX, toZ = 113, -160
	expect(MichiShoheki.contains(hani, fromX, fromZ, 2)).toBe(true)
	expect(MichiShoheki.contains(hani, toX, toZ, 2)).toBe(true)
	expect(MichiShoheki.segmentClear(hani, fromX, fromZ, toX, toZ, 2)).toBe(false)
	local x, z = MichiShoheki.nextPoint(hani, fromX, fromZ, toX, toZ, 2)
	expect(MichiShoheki.segmentClear(hani, fromX, fromZ, x, z, 2)).toBe(true)
	local x2, z2 = MichiShoheki.nextPoint(hani, x, z, toX, toZ, 2)
	expect({ x2, z2 }).toEqual({ toX, toZ })
end)

test(
	"clamp は範囲の外の点を、縁から fuchi 内側の一番近い点へ寄せ、中の点はそのまま返す",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		expect({ MichiShoheki.clamp(hani, 10, 10, 2) }).toEqual({ 10, 10 })
		-- K1 の西の縁の外 (-60, 0) は、西の縁から 2 内側の (-40, 0) へ
		local x, z = MichiShoheki.clamp(hani, -60, 0, 2)
		expect(x).toBeNear(-40, 1e-6)
		expect(z).toBeNear(0, 1e-6)
		-- 遠くの点も、範囲の中へ寄せる
		local fx, fz = MichiShoheki.clamp(hani, 400, -150, 2)
		expect(MichiShoheki.contains(hani, fx, fz, 1.99)).toBe(true)
	end
)

test(
	"nextPoint は、まっすぐ行けなければ壁を回り込む口へ向かい、たどれば行き先に着く",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		local fromX, fromZ = -30, -30
		local toX, toZ = 30, -260
		expect(MichiShoheki.segmentClear(hani, fromX, fromZ, toX, toZ, 2)).toBe(false)
		local x, z = fromX, fromZ
		local arrived = false
		for _ = 1, 10 do
			local nx, nz = MichiShoheki.nextPoint(hani, x, z, toX, toZ, 2)
			expect(MichiShoheki.segmentClear(hani, x, z, nx, nz, 2)).toBe(true)
			x, z = nx, nz
			if math.abs(x - toX) < 1e-6 and math.abs(z - toZ) < 1e-6 then
				arrived = true
				break
			end
		end
		expect(arrived).toBe(true)
		-- まっすぐ行ける行き先はそのまま
		expect({ MichiShoheki.nextPoint(hani, 0, 0, 20, 20, 2) }).toEqual({ 20, 20 })
		-- 範囲の外にいれば、まず範囲の中へ戻る
		local bx, bz = MichiShoheki.nextPoint(hani, -60, 0, 0, 0, 2)
		expect(bx).toBeNear(-40, 1e-6)
		expect(bz).toBeNear(0, 1e-6)
	end
)

test(
	"route は部隊の道筋を範囲の中だけを通る道筋に直し、範囲の外の点は中へ寄せる",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- K1 の中心から K2 の中心へまっすぐの道筋は、曲がり角を回る道筋になる
		local route = MichiShoheki.route(hani, 0, 0, { { x = 0, z = -300 } }, 0)
		expect(#route >= 2).toBe(true)
		expect(allClear(hani, { x = 0, z = 0 }, route)).toBe(true)
		expect(route[#route]).toEqual({ x = 0, z = -300 })
		-- 経由点をたどる道筋はそのまま
		local same = MichiShoheki.route(hani, 0, 0, { { x = 100, z = -150 }, { x = 0, z = -300 } }, 0)
		expect(same).toEqual({ { x = 100, z = -150 }, { x = 0, z = -300 } })
		-- 範囲の外から始まる道筋は、まず範囲の中へ戻る
		local back = MichiShoheki.route(hani, -60, 0, { { x = 0, z = 0 } }, 0)
		expect(back[1].x).toBeNear(-42, 1e-6)
		expect(back[#back]).toEqual({ x = 0, z = 0 })
	end
)

test(
	"つながりの拠点の目印が無ければ道を作らず問題に書き、作っていない重なり（近道）を見つける",
	function()
		local nyuryoku = haichi()
		table.insert(nyuryoku.tsunagari, { kyotenA = "K1", kyotenB = "Nai", keiyuten = {} })
		local hani = MichiShoheki.build(nyuryoku, SETTEI)
		expect(hani.mondai).toEqual({ "つながり K1-Nai の拠点の目印が無いので、道を作らない" })
		-- 拠点の外で交わる2本の道は近道
		local x: MichiShoheki.Nyuryoku = {
			kyoten = {
				{ id = "A", x = -200, z = 0, sizeX = 80, sizeZ = 80 },
				{ id = "B", x = 200, z = 0, sizeX = 80, sizeZ = 80 },
				{ id = "C", x = 0, z = -200, sizeX = 80, sizeZ = 80 },
				{ id = "D", x = 0, z = 200, sizeX = 80, sizeZ = 80 },
			},
			tsunagari = {
				{ kyotenA = "A", kyotenB = "B", keiyuten = {} },
				{ kyotenA = "C", kyotenB = "D", keiyuten = {} },
			},
			shutsugeki = {},
			taihi = {},
			rakuseki = {},
		}
		local crossing = MichiShoheki.build(x, SETTEI)
		expect(#MichiShoheki.chikamichiOf(crossing) > 0).toBe(true)
	end
)

test(
	"Config.luau の MichiShoheki 節の値で作れ、壁はジャンプで越えられず、道に交戦の前線が入る",
	function()
		local hani = MichiShoheki.build(haichi(true))
		expect(#hani.mondai).toBe(0)
		local k1 = find(hani, "Kyoten:K1") :: MichiShoheki.Shikaku
		expect(k1.hu).toBe(40 + Config.MichiShoheki.KyotenYoyu)
		-- ほかのプレイヤーの頭（およそ 5）の上からのジャンプでも越えない。切り立った面は、Studio で高さ 5 の台の上から 26 回に
		-- 1 回しか越えなかった落石の岩（#114）の面より低くしない
		expect(Config.MichiShoheki.Takasa > Config.Jump.Height + 5).toBe(true)
		expect(Config.MichiShoheki.Takasa >= Config.Rakuseki.Iwa.Takasa).toBe(true)
		-- settei を省くと Config.luau の値で部品を作り、柵の上の端は面に厚みの半分を足した高さ
		for _, item in MichiShoheki.kabeBuhinOf(hani) do
			expect(item.men >= Config.MichiShoheki.Takasa).toBe(true)
			expect(item.itadaki).toBe(Config.MichiShoheki.Atsusa)
			if item.kind == "Saku" then
				expect(item.ue).toBe(Config.MichiShoheki.Takasa + Config.MichiShoheki.Atsusa / 2)
			end
		end
		-- 部隊の下忍の広がりの円が道の幅に入る
		expect(Config.MichiShoheki.MichiHaba >= Config.GeninKotai.Spread * 2).toBe(true)
		-- 狭める幅は道の幅より狭く、足場は通路より狭くない
		expect(Config.MichiShoheki.SebameHaba < Config.MichiShoheki.MichiHaba).toBe(true)
		expect(Config.MichiShoheki.SotoYoyu < Config.MichiShoheki.FukkiFuchi).toBe(true)
	end
)

-- 個体として出ていない上忍のデータの歩き（aruku）を、1回に kyori ずつ max 回まで繰り返す。各区間がまっすぐ範囲の中だけを
-- 通ったか（範囲の外にいた間の1回は除く）・着いたか・最後の位置・歩いた回数を返す
local function arukiTsuzukeru(
	hani: MichiShoheki.TsukoHani,
	from: MichiShoheki.Point,
	to: MichiShoheki.Point,
	kyori: number,
	tomari: number,
	max: number,
	kisei: MichiShoheki.Kisei?
): (boolean, boolean, MichiShoheki.Point, number)
	local x, z = from.x, from.z
	local clear = true
	for count = 1, max do
		local inside = MichiShoheki.contains(hani, x, z, 0)
		local nx, nz, arrived =
			MichiShoheki.aruku(hani, x, z, to.x, to.z, kyori, tomari, Config.MichiShoheki.KotaiFuchi, kisei)
		if inside and not MichiShoheki.segmentClear(hani, x, z, nx, nz, 0) then
			clear = false
		end
		x, z = nx, nz
		if arrived then
			return clear, true, { x = x, z = z }, count
		end
	end
	return clear, false, { x = x, z = z }, max
end

test(
	"aruku は、障壁が無ければ行き先へまっすぐ歩き、行き先から tomari で着く（今までの上忍の歩きと同じ）",
	function()
		local x, z, arrived, rest = MichiShoheki.aruku(nil, 0, 0, 0, -100, 30, 6)
		expect({ x, z, arrived, rest }).toEqual({ 0, -30, false, 0 })
		x, z, arrived, rest = MichiShoheki.aruku(nil, 0, 0, 0, -100, 200, 6)
		expect({ x, z, arrived, rest }).toEqual({ 0, -94, true, 106 })
		-- もう tomari の中なら動かずに着く
		x, z, arrived = MichiShoheki.aruku(nil, 0, 0, 0, -5, 10, 6)
		expect({ x, z, arrived }).toEqual({ 0, 0, true })
	end
)

test(
	"aruku は、まっすぐ行くと範囲の外を横切る行き先へ、個体と同じ次の点をたどり、範囲の中だけを通って着く",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- K1 の中心から K2 の中心へまっすぐ行くと、経由点 (100, -150) で曲がる道の外を横切る
		expect(MichiShoheki.segmentClear(hani, 0, 0, 0, -300, 0)).toBe(false)
		-- 上忍の歩く速さ 14 × 部隊を進める間隔 0.5 秒ずつ歩く
		local clear, arrived, last, count = arukiTsuzukeru(hani, { x = 0, z = 0 }, { x = 0, z = -300 }, 7, 0, 200)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		expect(last).toEqual({ x = 0, z = -300 })
		-- まっすぐの 300 より長い、道に沿った道のりを歩いた
		expect(count * 7 > 340).toBe(true)
	end
)

test(
	"aruku は、範囲の外にいればまず範囲の中へ戻り、壁越しに近いだけでは着いたとしない",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- K1 の北西の外（拠点の四角と道の外。K1 の角まで約 25）から歩き始めると、一番近い範囲の中（K1 の北西の角）へ戻る
		expect(MichiShoheki.contains(hani, -60, -60, 0)).toBe(false)
		local x, z = MichiShoheki.aruku(hani, -60, -60, 0, -300, 7, 0, Config.MichiShoheki.KotaiFuchi)
		expect(x > -60 and z > -60).toBe(true)
		x, z = MichiShoheki.aruku(hani, -60, -60, 0, -300, 30, 0, Config.MichiShoheki.KotaiFuchi)
		expect(MichiShoheki.contains(hani, x, z, 0)).toBe(true)
		-- 南北の平行な2本の道（x = 0 と x = 100。間は壁）を、北の端の東西の道でつなぐ。西の道の上から東の道の上の点へは、
		-- tomari（80）より近くても壁越しには着かず、北の道を回って、まっすぐ見通せる所で着く
		local heiko: MichiShoheki.Nyuryoku = {
			kyoten = {
				{ id = "NW", x = 0, z = 0, sizeX = 80, sizeZ = 80 },
				{ id = "NE", x = 100, z = 0, sizeX = 80, sizeZ = 80 },
				{ id = "SW", x = 0, z = -400, sizeX = 80, sizeZ = 80 },
				{ id = "SE", x = 100, z = -400, sizeX = 80, sizeZ = 80 },
			},
			tsunagari = {
				{ kyotenA = "NW", kyotenB = "SW", keiyuten = {} },
				{ kyotenA = "NE", kyotenB = "SE", keiyuten = {} },
				{ kyotenA = "NW", kyotenB = "NE", keiyuten = {} },
			},
			shutsugeki = {},
			taihi = {},
			rakuseki = {},
		}
		local heikoHani = MichiShoheki.build(heiko, SETTEI)
		local from, to = { x = 10, z = -200 }, { x = 90, z = -200 }
		expect(MichiShoheki.segmentClear(heikoHani, from.x, from.z, to.x, to.z, 0)).toBe(false)
		local clear, arrived, last, count = arukiTsuzukeru(heikoHani, from, to, 7, 80, 200)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		expect(MichiShoheki.segmentClear(heikoHani, last.x, last.z, to.x, to.z, 0)).toBe(true)
		-- 北の東西の道まで上がって回った
		expect(count * 7 > 2 * 150).toBe(true)
	end
)

test(
	"迂回路の無い落石の岩の並び（越えられない四角）があると、aruku と nextPoint は岩へ向かって歩かずにその場にとどまり、"
		.. "岩を越えない。渡さなければ通る（#129 の PM判断 2026-10-22 09:45）",
	function()
		local hani = MichiShoheki.build(haichi(true), SETTEI)
		local fuchi = Config.MichiShoheki.KotaiFuchi
		-- 落石地点 R1（経由点 (100, -150)）の岩の並び。K1 → K2 の向きに直角（東西）に、左右の岩の外の端まで 16、太さ 14
		local kisei: MichiShoheki.Kisei = {
			fusagi = {
				{ id = "Fusagi:R1", kind = "Fusagi", x = 100, z = -150, ux = 1, uz = 0, hu = 16, hv = 7, ref = "R1" },
			},
		}
		-- K1 の中心と、岩の並びの南（K1 の側）のすぐ手前から。道は1本だけなので迂回路が無い
		for _, from in { { x = 0, z = 0 }, { x = 100, z = -135 } } do
			expect(MichiShoheki.tsujiru(hani, from.x, from.z, 0, -300, fuchi, kisei)).toBe(false)
			expect({ MichiShoheki.nextPoint(hani, from.x, from.z, 0, -300, fuchi, kisei) }).toEqual({ from.x, from.z })
			local clear, arrived, last = arukiTsuzukeru(hani, from, { x = 0, z = -300 }, 7, 0, 50, kisei)
			expect(clear).toBe(true)
			expect(arrived).toBe(false)
			expect(last).toEqual(from)
			-- 同じ側の K1 へは行ける
			expect(MichiShoheki.tsujiru(hani, from.x, from.z, 0, 0, fuchi, kisei)).toBe(true)
		end
		-- 岩の並びの北（K2 の側）からは K2 へ行ける
		expect(MichiShoheki.tsujiru(hani, 100, -165, 0, -300, fuchi, kisei)).toBe(true)
		local clear, arrived, last = arukiTsuzukeru(hani, { x = 100, z = -165 }, { x = 0, z = -300 }, 7, 0, 200, kisei)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		-- 前の歩きが行き先の 0.01 より手前で終わっても着いたとする（今までと同じ）
		expect(math.sqrt(last.x ^ 2 + (last.z + 300) ^ 2) < 0.01).toBe(true)
		-- 岩の並びを渡さなければ、今までどおり通る
		expect(MichiShoheki.tsujiru(hani, 0, 0, 0, -300, fuchi, nil)).toBe(true)
		local _, through = arukiTsuzukeru(hani, { x = 0, z = 0 }, { x = 0, z = -300 }, 7, 0, 200)
		expect(through).toBe(true)
	end
)

-- K1 (0, 0) と K2 (0, -300) を、東の経由点 (100, -150) で曲がる道（落石地点 R1 は曲がり角）と、西の拠点 K3 (-200, -150) を
-- 通る2本の道でつなぐ（K1 → K2 の迂回路は K3 の中を通る）
local function ukaiHaichi(): MichiShoheki.Nyuryoku
	return {
		kyoten = {
			{ id = "K1", x = 0, z = 0, sizeX = 80, sizeZ = 80 },
			{ id = "K2", x = 0, z = -300, sizeX = 80, sizeZ = 80 },
			{ id = "K3", x = -200, z = -150, sizeX = 80, sizeZ = 80 },
		},
		tsunagari = {
			{ kyotenA = "K1", kyotenB = "K2", keiyuten = { { x = 100, z = -150 } } },
			{ kyotenA = "K1", kyotenB = "K3", keiyuten = {} },
			{ kyotenA = "K3", kyotenB = "K2", keiyuten = {} },
		},
		shutsugeki = {},
		taihi = {},
		rakuseki = { { id = "R1", kyotenA = "K1", kyotenB = "K2", x = 100, z = -150 } },
	}
end

test(
	"落石の岩の並びがあっても迂回路があれば、aruku と nextPoint は岩を除いた迂回路で同じ行き先へ着く。通り抜けない拠点"
		.. "（相手の拠点）の中しか通らない迂回路は使わない（#129 の PM判断 2026-10-22 09:45）",
	function()
		local hani = MichiShoheki.build(ukaiHaichi(), SETTEI)
		expect(hani.mondai).toEqual({})
		local fuchi = Config.MichiShoheki.KotaiFuchi
		local fusagi: { MichiShoheki.Shikaku } = {
			{ id = "Fusagi:R1", kind = "Fusagi", x = 100, z = -150, ux = 1, uz = 0, hu = 16, hv = 7, ref = "R1" },
		}
		-- 岩の並びの南（K1 の側）の手前から K2 の中の点へ。K3 を通り抜けてよければ、西へ回って着く
		local from, to = { x = 100, z = -130 }, { x = 0, z = -290 }
		local ukai: MichiShoheki.Kisei = { fusagi = fusagi }
		expect(MichiShoheki.tsujiru(hani, from.x, from.z, to.x, to.z, fuchi, ukai)).toBe(true)
		local clear, arrived, last, count = arukiTsuzukeru(hani, from, to, 7, 0, 300, ukai)
		expect(clear).toBe(true)
		expect(arrived).toBe(true)
		expect(last).toEqual(to)
		-- 岩の並びの線を越えず、まっすぐの道（約 190）よりずっと長く歩いた
		expect(count * 7 > 450).toBe(true)
		-- 個体の歩き（次の点へ 4 ずつ近づく）も、岩の並びにかからずに着く
		local x, z = from.x, from.z
		local kotaiArrived = false
		for _ = 1, 400 do
			local nx, nz = MichiShoheki.nextPoint(hani, x, z, to.x, to.z, fuchi, ukai)
			local d = math.sqrt((nx - x) ^ 2 + (nz - z) ^ 2)
			if d > 4 then
				nx, nz = x + (nx - x) / d * 4, z + (nz - z) / d * 4
			end
			expect(MichiShoheki.segmentClear(hani, x, z, nx, nz, 0)).toBe(true)
			expect(MichiShoheki.iwaKakaru(hani, x, z, nx, nz, ukai)).toBe(false)
			x, z = nx, nz
			if x == to.x and z == to.z then
				kotaiArrived = true
				break
			end
		end
		expect(kotaiArrived).toBe(true)
		-- K3 を通り抜けない決まりなら迂回路は無く、その場にとどまる。K3 の中へは入れる
		local tooranai: MichiShoheki.Kisei = { fusagi = fusagi, tooranai = { K3 = true } }
		expect(MichiShoheki.tsujiru(hani, from.x, from.z, to.x, to.z, fuchi, tooranai)).toBe(false)
		expect({ MichiShoheki.nextPoint(hani, from.x, from.z, to.x, to.z, fuchi, tooranai) }).toEqual({ from.x, from.z })
		expect(MichiShoheki.tsujiru(hani, from.x, from.z, -200, -150, fuchi, tooranai)).toBe(true)
		-- K3 の中にいれば、通り抜けない拠点からも出られる
		expect(MichiShoheki.tsujiru(hani, -200, -150, to.x, to.z, fuchi, tooranai)).toBe(true)
	end
)

test(
	"hashiOf は、岩の並びを越えずほかの拠点を通らずに向かえる拠点と道のりを返し、岩が無いか拠点の中なら nil を返す",
	function()
		local hani = MichiShoheki.build(ukaiHaichi(), SETTEI)
		local fuchi = Config.MichiShoheki.KotaiFuchi
		local kisei: MichiShoheki.Kisei = {
			fusagi = {
				{ id = "Fusagi:R1", kind = "Fusagi", x = 100, z = -150, ux = 1, uz = 0, hu = 16, hv = 7, ref = "R1" },
			},
		}
		-- 岩の並びの南の手前からは K1 だけ（K2 は岩の向こう、K3 は K1 の先）、北の手前からは K2 だけ
		local minami = MichiShoheki.hashiOf(hani, 100, -130, fuchi, kisei) :: { [string]: number }
		expect(minami.K2).toBe(nil)
		expect(minami.K3).toBe(nil)
		expect(minami.K1 ~= nil and minami.K1 > 150 and minami.K1 < 250).toBe(true)
		local kita = MichiShoheki.hashiOf(hani, 100, -170, fuchi, kisei) :: { [string]: number }
		expect(kita.K1).toBe(nil)
		expect(kita.K2 ~= nil).toBe(true)
		-- 岩が無ければ、拠点の中なら nil
		expect(MichiShoheki.hashiOf(hani, 100, -130, fuchi, nil)).toBe(nil)
		expect(MichiShoheki.hashiOf(hani, 0, 0, fuchi, kisei)).toBe(nil)
	end
)

test(
	"曲がり角の落石地点で、狭めの岩の陰や隣の道の帯の端からも、上忍の歩きと個体の次の点は岩を回って両方の拠点へ着く（#129 の 10/22）",
	function()
		local hani = MichiShoheki.build(haichi(true), SETTEI)
		local fuchi = Config.MichiShoheki.KotaiFuchi
		-- 西の狭めの岩（x 72〜86、z -154〜-146）のすぐ北と南、経由点の北西と南西の帯の重なり。前は、まっすぐ行くと岩に
		-- かかる口（岩の向こうの帯の端）へ向かい、上忍の歩きが止まった
		for _, from in { { x = 80, z = -156 }, { x = 70, z = -164 }, { x = 76, z = -144 }, { x = 70, z = -136 } } do
			expect(MichiShoheki.contains(hani, from.x, from.z, fuchi)).toBe(true)
			for _, to in { { x = 0, z = 0 }, { x = 0, z = -300 } } do
				local clear, arrived, last = arukiTsuzukeru(hani, from, to, 7, 0, 200)
				expect(clear).toBe(true)
				expect(arrived).toBe(true)
				expect(last).toEqual(to)
				-- 個体の次の点へは、狭めの岩にかからずにまっすぐ行ける
				local nx, nz = MichiShoheki.nextPoint(hani, from.x, from.z, to.x, to.z, fuchi)
				expect(MichiShoheki.segmentClear(hani, from.x, from.z, nx, nz, 0)).toBe(true)
			end
		end
	end
)

test(
	"nextPoint と aruku は、縁から fuchi のわずかに内に立っていても先へ進み、行き先のごく近くで止まったままにならない",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- K1 の西の縁（x -42 の柵）から 1.995。寄せる先（縁から 2 内側の (-40, 0)）が今の位置とほとんど変わらない
		expect(MichiShoheki.contains(hani, -40.005, 0, 2)).toBe(false)
		expect({ MichiShoheki.nextPoint(hani, -40.005, 0, 30, 0, 2) }).toEqual({ 30, 0 })
		local x, z = MichiShoheki.aruku(hani, -40.005, 0, 30, 0, 7, 0, 2)
		expect(x).toBeNear(-33.005, 1e-6)
		expect(z).toBeNear(0, 1e-6)
		-- 前の歩きが行き先の 0.005 手前で終わっていても、次の歩きで着く
		local _, _, arrived = MichiShoheki.aruku(hani, 0.005, 0, 0, 0, 7, 0, 2)
		expect(arrived).toBe(true)
	end
)

-- Humanoid:MoveTo の歩き（#181）。考える間隔（0.25 秒）ごとに次の点（nextPoint）へ向かわせ、その間に ippo まで進むが、
-- 次の点の temae 手前で止まる（Studio で測ると、止まった状態から歩かせると 0.7〜0.8 手前で止まる。EnemyService の ARRIVAL_GAP）。
-- 次の点が temae より近ければ歩き出さない。行き先から tomari の内でまっすぐ見通せれば着いたとする。
-- 着いたか・最後の位置・歩き出さずにいた判断の回数の一番長い続き を返す
local function humanoidTsuzukeru(
	hani: MichiShoheki.TsukoHani,
	from: MichiShoheki.Point,
	to: MichiShoheki.Point,
	ippo: number,
	temae: number,
	tomari: number,
	max: number
): (boolean, MichiShoheki.Point, number)
	local fuchi = Config.MichiShoheki.KotaiFuchi
	local x, z = from.x, from.z
	local tomatta, nagai = 0, 0
	for _ = 1, max do
		if
			math.sqrt((x - to.x) ^ 2 + (z - to.z) ^ 2) <= tomari
			and MichiShoheki.segmentClear(hani, x, z, to.x, to.z, 0)
		then
			return true, { x = x, z = z }, nagai
		end
		local nx, nz = MichiShoheki.nextPoint(hani, x, z, to.x, to.z, fuchi)
		local d = math.sqrt((nx - x) ^ 2 + (nz - z) ^ 2)
		local susumu = if d <= temae then 0 else math.min(ippo, d - temae)
		if susumu <= 0 then
			tomatta += 1
			nagai = math.max(nagai, tomatta)
		else
			tomatta = 0
			local mx, mz = x + (nx - x) / d * susumu, z + (nz - z) / d * susumu
			if not MichiShoheki.segmentClear(hani, x, z, mx, mz, 0) then
				return false, { x = x, z = z }, nagai
			end
			x, z = mx, mz
		end
	end
	return false, { x = x, z = z }, nagai
end

test(
	"nextPoint は、縁から fuchi の内に立つ個体を中へ寄せるとき、寄せる先が近ければ同じ向きに 2 先の点へ延ばし、Humanoid が次の点の手前で止まる歩きでも縁の近くで止まり続けない（#181）",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- K1 の西の縁（x -42 の柵）から 1.7。寄せる先（縁から 2 内側の (-40, 0)）は 0.3 先で、Humanoid は歩き出さない
		expect(MichiShoheki.contains(hani, -40.3, 0, 2)).toBe(false)
		expect(MichiShoheki.contains(hani, -40.3, 0, 0)).toBe(true)
		local x, z = MichiShoheki.nextPoint(hani, -40.3, 0, 30, 0, 2)
		expect(x).toBeNear(-38.3, 1e-6)
		expect(z).toBeNear(0, 1e-6)
		expect(MichiShoheki.contains(hani, x, z, 2)).toBe(true)
		-- 行き先が壁に沿った向き（北）でも、まず中へ 2 寄せる
		x, z = MichiShoheki.nextPoint(hani, -40.3, 0, -38, -36, 2)
		expect(x).toBeNear(-38.3, 1e-6)
		expect(z).toBeNear(0, 1e-6)
		-- 縁から 0.1〜1.9 の帯のどこからでも、壁に沿った行き先・拠点の中・道の先の K2 へ、手前 0.8 で止まる歩き
		-- （速さ 16 と、今の増援の速さ（Zoen 節の Speed。#181 の PM判断 2026-10-23 15:45 で 24）× 考える間隔 0.25 秒）で着き、
		-- 2 回続けて歩き出さないことが無い
		for _, ippo in { 16 * 0.25, Config.Zoen.Speed * Config.EnemyAI.AITickInterval } do
			for _, haba in { 0.1, 0.5, 1, 1.5, 1.7, 1.9, 1.99 } do
				for _, zz in { -30, -10, 10, 30 } do
					for _, to in { { x = -38, z = -36 }, { x = -38, z = 36 }, { x = 30, z = 0 }, { x = 0, z = -300 } } do
						local arrived, _, nagai = humanoidTsuzukeru(
							hani,
							{ x = -42 + haba, z = zz },
							to,
							ippo,
							0.8,
							Config.GeninKotai.HomeRadius,
							300
						)
						if not arrived or nagai >= 2 then
							error(
								`一歩 {ippo} で、縁から {haba} の (-{42 - haba}, {zz}) から ({to.x}, {to.z}) へ着かない（歩き出さない続き {nagai}）`
							)
						end
					end
				end
			end
		end
	end
)

test(
	"kasanaru は、四角が通れる範囲と重なるかを返し、縁で接するだけなら重ならない（#124 の暫定 C）",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		-- K1 から経由点 (100, -150) への道の中ほど
		expect(MichiShoheki.kasanaru(hani, 50, -75, 1, 0, 20, 20)).toBe(true)
		-- 道の無い西の離れた所
		expect(MichiShoheki.kasanaru(hani, -150, -150, 1, 0, 25, 25)).toBe(false)
		-- K1 の範囲（縁から KyotenYoyu 広げた x -42〜42）の西の縁に、外から接するだけ
		expect(MichiShoheki.kasanaru(hani, -67, 0, 1, 0, 25, 20)).toBe(false)
		-- 同じ所から 1 だけ K1 へ食い込む
		expect(MichiShoheki.kasanaru(hani, -66, 0, 1, 0, 25, 20)).toBe(true)
	end
)

test(
	"kasanaru は四角の向きを見る（同じ大きさでも、向きで範囲に届くかが変わる）",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		local r = math.sqrt(0.5)
		-- K1 の北西の角 (-42, -42) の外の (-70, -70) から、長さ 90・幅 10 の細い四角。角へ向けると範囲に届く
		expect(MichiShoheki.kasanaru(hani, -70, -70, r, r, 45, 5)).toBe(true)
		-- 角に直角な向きでは届かない
		expect(MichiShoheki.kasanaru(hani, -70, -70, r, -r, 45, 5)).toBe(false)
	end
)

test(
	"hairenaiOf は、通れる範囲と重ならない（誰も入れない）大火計地域の ID を渡した順に返し、encodeHairenai と decodeHairenai で "
		.. "障壁のフォルダーの Attribute の文字列と行き来する（#124 の暫定 C）",
	function()
		local hani = MichiShoheki.build(haichi(), SETTEI)
		local r = math.sqrt(0.5)
		local chiiki: { MichiShoheki.DaikakeiChiiki } = {
			-- 道の無い西の離れた所（入れない）
			{ id = "D3", x = -150, z = -150, ux = 1, uz = 0, hu = 25, hv = 25 },
			-- K1 から経由点 (100, -150) への道の中ほど（入れる）
			{ id = "D1", x = 50, z = -75, ux = 1, uz = 0, hu = 20, hv = 20 },
			-- K1 の西の縁に外から接するだけ（入れない）
			{ id = "D2", x = -67, z = 0, ux = 1, uz = 0, hu = 25, hv = 20 },
			-- 角へ向けた細い四角（入れる）と、角に直角な向きの同じ四角（入れない）
			{ id = "D4", x = -70, z = -70, ux = r, uz = r, hu = 45, hv = 5 },
			{ id = "D5", x = -70, z = -70, ux = r, uz = -r, hu = 45, hv = 5 },
		}
		local ids = MichiShoheki.hairenaiOf(hani, chiiki)
		expect(ids).toEqual({ "D3", "D2", "D5" })
		for _, c in chiiki do
			expect(table.find(ids, c.id) == nil).toBe(MichiShoheki.kasanaru(hani, c.x, c.z, c.ux, c.uz, c.hu, c.hv))
		end
		expect(MichiShoheki.encodeHairenai(ids)).toBe("D3,D2,D5")
		expect(MichiShoheki.decodeHairenai("D3,D2,D5")).toEqual({ D3 = true, D2 = true, D5 = true })
		-- 入れない地域が無い・障壁のフォルダーか Attribute が無いときは、どの地域も入れる
		expect(MichiShoheki.encodeHairenai({})).toBe("")
		expect(MichiShoheki.decodeHairenai("")).toEqual({})
		expect(MichiShoheki.decodeHairenai(nil)).toEqual({})
		expect(MichiShoheki.decodeHairenai(1)).toEqual({})
	end
)

-- 道の障壁なしの落石の岩（#114 の PM判断 2026-10-27 11:46 の4「道の障壁なしでも実体化していない将が岩を抜ける件は、画面内外で
-- 岩の移動遮断を揃える」）。試験用ステージの R2 の岩の並び（中心 (-3150, 220)、左の岩 (-3157.8, 227.8) から右の岩
-- (-3142.2, 212.2) の向きに並び、左右の岩の外の端まで 16、真ん中の岩の太さの半分 7。RakusekiService の narabiOf と同じ形）
local R2_R = math.sqrt(0.5)
local R2_NARABI: Rakuseki.Narabi = { x = -3150, z = 220, ux = R2_R, uz = -R2_R, hu = 16, hv = 7 }
local R2_KISEI: MichiShoheki.Kisei = {
	fusagi = {
		{ id = "Fusagi:R2", kind = "Fusagi", x = -3150, z = 220, ux = R2_R, uz = -R2_R, hu = 16, hv = 7, ref = "R2" },
	},
}
-- 2026-10-27 の Studio（直す前の版）で、上忍のデータが1回の間隔で岩の向こうの部隊の位置へ写った位置。部隊は岩の西、上忍は
-- 岩の本陣の側（個体なし）
local R2_BUTAI = { x = -3168, z = 202 }
local R2_JONIN = { x = -3132, z = 238 }
-- 上忍の歩く速さ 14 × 部隊を進める間隔 0.5 秒
local ARUKU_IPPO = 7

-- 障壁なしで上忍のデータの歩き（aruku）を max 回繰り返す。どの1回も岩の線を越えなかったか・着いたか・最後の位置を返す
local function nashiTsuzukeru(
	from: MichiShoheki.Point,
	to: MichiShoheki.Point,
	tomari: number,
	max: number,
	kisei: MichiShoheki.Kisei?
): (boolean, boolean, MichiShoheki.Point)
	local x, z = from.x, from.z
	local koenai = true
	for _ = 1, max do
		local nx, nz, arrived = MichiShoheki.aruku(nil, x, z, to.x, to.z, ARUKU_IPPO, tomari, nil, kisei)
		if MichiShoheki.iwaKoeru(nil, x, z, nx, nz, R2_KISEI) then
			koenai = false
		end
		x, z = nx, nz
		if arrived then
			return koenai, true, { x = x, z = z }
		end
	end
	return koenai, false, { x = x, z = z }
end

test(
	"障壁なしでも、上忍のデータは岩の向こうの部隊の位置を写さず（iwaKakaru）、部隊へ行けず（tsujiru。部隊へ戻る道を切られた"
		.. "上忍になる）、歩いても岩の手前で止まる。岩が消えれば今までどおり行ける（#114 の PM判断 2026-10-27 11:46 の4。"
		.. "前は1回の間隔で部隊の位置へ写った）",
	function()
		local homeRadius = Config.Jittaikaken.HomeRadius
		local j, b = R2_JONIN, R2_BUTAI
		-- 上忍は岩の本陣の側、部隊は西の側
		expect(Rakuseki.gawaOf(R2_NARABI, j.x, j.z)).toBe(-Rakuseki.gawaOf(R2_NARABI, b.x, b.z))
		-- 位置を写してよいか（JoninService の massugu は、障壁なしなら mitooshi が true なので iwaKakaru だけで決まる）
		expect(MichiShoheki.iwaKakaru(nil, j.x, j.z, b.x, b.z, R2_KISEI)).toBe(true)
		expect(MichiShoheki.tsujiru(nil, j.x, j.z, b.x, b.z, nil, R2_KISEI)).toBe(false)
		-- 歩いても岩の線を越えず、着かず、岩の体の手前 1 で止まる（その後は動かない）
		local koenai, arrived, last = nashiTsuzukeru(j, b, homeRadius, 30, R2_KISEI)
		expect(koenai).toBe(true)
		expect(arrived).toBe(false)
		expect(Rakuseki.gawaOf(R2_NARABI, last.x, last.z)).toBe(Rakuseki.gawaOf(R2_NARABI, j.x, j.z))
		expect(Rakuseki.narabiNoNaka(R2_NARABI, last.x, last.z, 0)).toBe(false)
		local kyori = math.abs((last.x - R2_NARABI.x) * R2_NARABI.uz - (last.z - R2_NARABI.z) * R2_NARABI.ux)
		expect(math.abs(kyori - (R2_NARABI.hv + 1)) < 1e-6).toBe(true)
		local x, z, again = MichiShoheki.aruku(nil, last.x, last.z, b.x, b.z, ARUKU_IPPO, homeRadius, nil, R2_KISEI)
		expect({ x, z, again }).toEqual({ last.x, last.z, false })
		-- 同じ側の点へはまっすぐ行ける
		local same = { x = -3110, z = 260 }
		expect(MichiShoheki.tsujiru(nil, j.x, j.z, same.x, same.z, nil, R2_KISEI)).toBe(true)
		local _, sameArrived = nashiTsuzukeru(j, same, homeRadius, 30, R2_KISEI)
		expect(sameArrived).toBe(true)
		-- 岩が消えたら（岩の並びが無い）、今までどおり部隊の位置へ行ける（JoninService の tokeru で部隊へ戻る）
		local kietaList: { { kisei: MichiShoheki.Kisei? } } = { { kisei = nil }, { kisei = { fusagi = {} } } }
		for _, item in kietaList do
			local kieta = item.kisei
			expect(MichiShoheki.iwaKakaru(nil, j.x, j.z, b.x, b.z, kieta)).toBe(false)
			expect(MichiShoheki.tsujiru(nil, j.x, j.z, b.x, b.z, nil, kieta)).toBe(true)
			local _, through = nashiTsuzukeru(j, b, homeRadius, 30, kieta)
			expect(through).toBe(true)
			expect({ MichiShoheki.aruku(nil, j.x, j.z, b.x, b.z, 200, homeRadius, nil, kieta) }).toEqual({
				MichiShoheki.aruku(nil, j.x, j.z, b.x, b.z, 200, homeRadius),
			})
		end
	end
)

test(
	"障壁なしでは、岩越しに近いだけでは着いたとせず、岩の体の中にいるデータは今いる側へは出られるが、岩の線を越えて向こうへは"
		.. "出ない（#114）",
	function()
		local n = R2_NARABI
		-- 区間の向き（岩の並びに直角）の距離 v の点
		local function at(v: number, u: number?): MichiShoheki.Point
			local along = u or 0
			return { x = n.x + n.ux * along + n.uz * v, z = n.z + n.uz * along - n.ux * v }
		end
		-- 岩の両側の、岩の体のすぐ外（間は 16）。tomari 20 の中でも着かず、動かない
		local a, b = at(8), at(-8)
		expect({ MichiShoheki.aruku(nil, a.x, a.z, b.x, b.z, ARUKU_IPPO, 20, nil, R2_KISEI) }).toEqual({
			a.x,
			a.z,
			false,
			0,
		})
		-- 岩が無ければ着く
		local _, _, tsuita = MichiShoheki.aruku(nil, a.x, a.z, b.x, b.z, ARUKU_IPPO, 20)
		expect(tsuita).toBe(true)
		-- 岩の並びの端の外を通る線分は岩にかからない（岩の並びの端の先は回り込める）
		local soto1, soto2 = at(10, 20), at(-10, 20)
		expect(MichiShoheki.iwaKakaru(nil, soto1.x, soto1.z, soto2.x, soto2.z, R2_KISEI)).toBe(false)
		-- 岩の体の中（岩を落とされた所）から、岩の向こうへは出ず、今いる側へは出る
		local naka = at(3)
		local muko, kochira = at(-30), at(30)
		expect(MichiShoheki.tsujiru(nil, naka.x, naka.z, muko.x, muko.z, nil, R2_KISEI)).toBe(false)
		local koenai, arrived, last = nashiTsuzukeru(naka, muko, 0, 20, R2_KISEI)
		expect(koenai).toBe(true)
		expect(arrived).toBe(false)
		expect(last).toEqual(naka)
		expect(MichiShoheki.tsujiru(nil, naka.x, naka.z, kochira.x, kochira.z, nil, R2_KISEI)).toBe(true)
		local koenai2, arrived2 = nashiTsuzukeru(naka, kochira, 0, 20, R2_KISEI)
		expect(koenai2).toBe(true)
		expect(arrived2).toBe(true)
	end
)

test(
	"岩が将と部隊を分けたとき、将を今いる側へ押し出した位置（Rakuseki.oshidasu）からも、障壁なしのデータの歩きは岩を越えて部隊の"
		.. "側へ行かない（#114 の PM判断 2026-10-27 11:46 の2「将を今いる側へ安全に押し出す現状を維持」）",
	function()
		local n = R2_NARABI
		-- 岩を落とした所の本陣の側寄りにいた将と、西の側の部隊
		local sho = { x = n.x - n.uz * 3, z = n.z + n.ux * 3 }
		local gawa = Rakuseki.gawaOf(n, sho.x, sho.z)
		expect(gawa).toBe(-Rakuseki.gawaOf(n, R2_BUTAI.x, R2_BUTAI.z))
		local px, pz, moved = Rakuseki.oshidasu(n, sho.x, sho.z, 2)
		expect(moved).toBe(true)
		expect(Rakuseki.gawaOf(n, px, pz)).toBe(gawa)
		expect(MichiShoheki.tsujiru(nil, px, pz, R2_BUTAI.x, R2_BUTAI.z, nil, R2_KISEI)).toBe(false)
		expect(MichiShoheki.iwaKakaru(nil, px, pz, R2_BUTAI.x, R2_BUTAI.z, R2_KISEI)).toBe(true)
		local koenai, arrived, last =
			nashiTsuzukeru({ x = px, z = pz }, R2_BUTAI, Config.Jittaikaken.HomeRadius, 30, R2_KISEI)
		expect(koenai).toBe(true)
		expect(arrived).toBe(false)
		expect(Rakuseki.gawaOf(n, last.x, last.z)).toBe(gawa)
		-- 押し出した位置（岩の体の縁から 2）から部隊へ向かっても、岩の体の手前 1 まで寄るだけ
		local kyori = math.abs((last.x - n.x) * n.uz - (last.z - n.z) * n.ux)
		expect(math.abs(kyori - (n.hv + 1)) < 1e-6).toBe(true)
	end
)

-- R2 の岩の並びの中の座標（並ぶ向き u・区間の向き v）の点
local function r2At(u: number, v: number): MichiShoheki.Point
	local n = R2_NARABI
	return { x = n.x + u * n.ux - v * n.uz, z = n.z + u * n.uz + v * n.ux }
end

test(
	"障壁なしで、岩の並びの角をかすめるだけ（体の中を通る長さが 0.01 以下）の線分は、行けるか（tsujiru）と同じく歩きも止めず、"
		.. "上忍のデータは角の手前で止まり続けずに着く。かすめる長さが 0.01 を越えれば、今までどおり行けず、体の手前で止まる（#114。"
		.. "前は行けるとされたまま角の手前 1 で止まり、部隊へ戻る途中のまま、部隊が動くまで動かなかった）",
	function()
		local homeRadius = Config.Jittaikaken.HomeRadius
		-- 角 (u, v) = (16, -7) の d だけ内側を斜め 45 度に通る線分（体の中を通る長さは d√2。岩の線は角から遠い所で越えない）
		local function kasumeru(d: number): (MichiShoheki.Point, MichiShoheki.Point)
			return r2At(-14 - d, -37), r2At(46 - d, 23)
		end
		local a, b = kasumeru(0.005)
		expect(Rakuseki.narabiNoNaka(R2_NARABI, a.x, a.z, 0)).toBe(false)
		expect(Rakuseki.narabiNoNaka(R2_NARABI, b.x, b.z, 0)).toBe(false)
		expect(MichiShoheki.iwaKakaru(nil, a.x, a.z, b.x, b.z, R2_KISEI)).toBe(false)
		expect(MichiShoheki.tsujiru(nil, a.x, a.z, b.x, b.z, nil, R2_KISEI)).toBe(true)
		for _, item in { { a, b }, { b, a } } do
			local koenai, arrived = nashiTsuzukeru(item[1], item[2], homeRadius, 30, R2_KISEI)
			expect(koenai).toBe(true)
			expect(arrived).toBe(true)
		end
		-- かすめる長さが 0.01 を越えれば岩にかかる。行けず、体に入らずに止まる
		local c, d = kasumeru(0.02)
		expect(MichiShoheki.iwaKakaru(nil, c.x, c.z, d.x, d.z, R2_KISEI)).toBe(true)
		expect(MichiShoheki.tsujiru(nil, c.x, c.z, d.x, d.z, nil, R2_KISEI)).toBe(false)
		local koenai, arrived, last = nashiTsuzukeru(c, d, homeRadius, 30, R2_KISEI)
		expect(koenai).toBe(true)
		expect(arrived).toBe(false)
		expect(Rakuseki.narabiNoNaka(R2_NARABI, last.x, last.z, 0)).toBe(false)
		-- 一歩の終わりが体の中なら、かすめる長さが短くても体の手前で止まる（体に入らない）
		local e = r2At(15.999, -6.999)
		local x, z, tsuita = MichiShoheki.aruku(nil, a.x, a.z, e.x, e.z, 200, 0, nil, R2_KISEI)
		expect(tsuita).toBe(false)
		expect(Rakuseki.narabiNoNaka(R2_NARABI, x, z, 0)).toBe(false)
	end
)

test(
	"障壁なしで、岩の並びの4つの角の近くを通る線分は、行けるか（tsujiru）と、上忍のデータが歩いて着くかが食い違わず、どの一歩も"
		.. "岩の線を越えない（#114）",
	function()
		local homeRadius = Config.Jittaikaken.HomeRadius
		-- 決まった種の乱数（Park–Miller）
		local seed = 20261027
		local function rand(): number
			seed = (seed * 16807) % 2147483647
			return seed / 2147483647
		end
		local corners = { { 16, 7 }, { 16, -7 }, { -16, 7 }, { -16, -7 } }
		local kuichigai, koeta, kazu = 0, 0, 0
		for _ = 1, 4000 do
			local corner = corners[math.floor(rand() * 4) + 1]
			local center = r2At(corner[1], corner[2])
			local angle = rand() * 2 * math.pi
			local dx, dz = math.cos(angle), math.sin(angle)
			-- 角から線へ直角に -0.03〜0.03 ずらす
			local offset = (rand() - 0.5) * 0.06
			local bx, bz = center.x - dz * offset, center.z + dx * offset
			local a = { x = bx - dx * 40, z = bz - dz * 40 }
			local b = { x = bx + dx * 40, z = bz + dz * 40 }
			if Rakuseki.narabiNoNaka(R2_NARABI, a.x, a.z, 0) or Rakuseki.narabiNoNaka(R2_NARABI, b.x, b.z, 0) then
				continue
			end
			kazu += 1
			local ikeru = MichiShoheki.tsujiru(nil, a.x, a.z, b.x, b.z, nil, R2_KISEI)
			local koenai, arrived = nashiTsuzukeru(a, b, homeRadius, 30, R2_KISEI)
			if ikeru ~= arrived then
				kuichigai += 1
			end
			if not koenai then
				koeta += 1
			end
		end
		expect(kazu > 3000).toBe(true)
		expect(kuichigai).toBe(0)
		expect(koeta).toBe(0)
	end
)

test(
	"障壁ありでも、岩の並びの角をかすめるだけ（体の中を通る長さが 0.01 以下）の線分は、行けるか（tsujiru）と次の点（nextPoint）と"
		.. "同じく歩きも止めず、上忍のデータは角の手前で止まり続けずに着く。どの一歩も岩の体に入らず、岩の線を越えない（#114。前は"
		.. "行けるとされ、次の点も行き先なのに、歩きだけが角の手前 1 で止まり、部隊へ戻る途中のまま動かなかった）",
	function()
		local hani = MichiShoheki.build(haichi(true), SETTEI)
		local fuchi = Config.MichiShoheki.KotaiFuchi
		local homeRadius = Config.Jittaikaken.HomeRadius
		-- 落石地点 R1 の岩の並び（x 84〜116、z -157〜-143）
		local kisei: MichiShoheki.Kisei = {
			fusagi = {
				{ id = "Fusagi:R1", kind = "Fusagi", x = 100, z = -150, ux = 1, uz = 0, hu = 16, hv = 7, ref = "R1" },
			},
		}
		local narabi: Rakuseki.Narabi = { x = 100, z = -150, ux = 1, uz = 0, hu = 16, hv = 7 }
		-- 北西の角 (84, -143) の d 南で西の縁から入り、北の縁から出る線分（傾き 0.1。体の中を通る長さは約 d / 0.1）
		local function kasumeru(d: number): (MichiShoheki.Point, MichiShoheki.Point)
			return { x = 75, z = -143 - d - 0.9 }, { x = 106, z = -143 - d + 2.2 }
		end
		-- 上忍のデータの歩きを繰り返す。どの一歩も岩の体に入らず岩の線を越えなかったか・着いたかを返す
		local function arukasu(from: MichiShoheki.Point, to: MichiShoheki.Point, tomari: number): (boolean, boolean)
			local x, z = from.x, from.z
			local mamotta = true
			for _ = 1, 40 do
				local nx, nz, arrived = MichiShoheki.aruku(hani, x, z, to.x, to.z, ARUKU_IPPO, tomari, fuchi, kisei)
				if
					MichiShoheki.iwaKoeru(hani, x, z, nx, nz, kisei)
					or (not Rakuseki.narabiNoNaka(narabi, x, z, 0) and Rakuseki.narabiNoNaka(narabi, nx, nz, 0))
				then
					mamotta = false
				end
				x, z = nx, nz
				if arrived then
					return mamotta, true
				end
			end
			return mamotta, false
		end
		local a, b = kasumeru(0.0005)
		for _, p in { a, b } do
			expect(MichiShoheki.contains(hani, p.x, p.z, fuchi)).toBe(true)
			expect(Rakuseki.narabiNoNaka(narabi, p.x, p.z, 0)).toBe(false)
		end
		expect(MichiShoheki.iwaKakaru(hani, a.x, a.z, b.x, b.z, kisei)).toBe(false)
		for _, item in { { a, b }, { b, a } } do
			local from, to = item[1], item[2]
			expect(MichiShoheki.tsujiru(hani, from.x, from.z, to.x, to.z, fuchi, kisei)).toBe(true)
			expect({ MichiShoheki.nextPoint(hani, from.x, from.z, to.x, to.z, fuchi, kisei) }).toEqual({ to.x, to.z })
			for _, tomari in { 0, homeRadius } do
				local mamotta, arrived = arukasu(from, to, tomari)
				expect(mamotta).toBe(true)
				expect(arrived).toBe(true)
			end
		end
		-- かすめる長さが 0.01 を越えれば今までどおり岩にかかり、歩いても岩の体に入らず、岩の線を越えない
		local c, e = kasumeru(0.002)
		expect(MichiShoheki.iwaKakaru(hani, c.x, c.z, e.x, e.z, kisei)).toBe(true)
		expect((arukasu(c, e, 0))).toBe(true)
		-- 4つの角の近くを通る線分でも、行けるかと着くかが食い違わず、どの一歩も岩の体に入らず岩の線を越えない
		local seed = 20261028
		local function rand(): number
			seed = (seed * 16807) % 2147483647
			return seed / 2147483647
		end
		local corners = { { 16, 7 }, { 16, -7 }, { -16, 7 }, { -16, -7 } }
		local kuichigai, yabutta, kazu = 0, 0, 0
		for _ = 1, 6000 do
			local corner = corners[math.floor(rand() * 4) + 1]
			local angle = rand() * 2 * math.pi
			local dx, dz = math.cos(angle), math.sin(angle)
			-- 角から線へ直角に -0.03〜0.03 ずらす
			local offset = (rand() - 0.5) * 0.06
			local px, pz = 100 + corner[1] - dz * offset, -150 + corner[2] + dx * offset
			local l1, l2 = 3 + rand() * 30, 3 + rand() * 30
			local from = { x = px - dx * l1, z = pz - dz * l1 }
			local to = { x = px + dx * l2, z = pz + dz * l2 }
			if
				not MichiShoheki.contains(hani, from.x, from.z, fuchi)
				or not MichiShoheki.contains(hani, to.x, to.z, fuchi)
				or Rakuseki.narabiNoNaka(narabi, from.x, from.z, 0)
				or Rakuseki.narabiNoNaka(narabi, to.x, to.z, 0)
			then
				continue
			end
			kazu += 1
			local ikeru = MichiShoheki.tsujiru(hani, from.x, from.z, to.x, to.z, fuchi, kisei)
			local mamotta, arrived = arukasu(from, to, if kazu % 2 == 0 then 0 else homeRadius)
			if ikeru ~= arrived then
				kuichigai += 1
			end
			if not mamotta then
				yabutta += 1
			end
		end
		expect(kazu > 800).toBe(true)
		expect(kuichigai).toBe(0)
		expect(yabutta).toBe(0)
	end
)
