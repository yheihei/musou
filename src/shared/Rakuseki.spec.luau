--!strict
local Butai = require("./Butai")
local Config = require("./Config")
local GeninKotai = require("./GeninKotai")
local Haichi = require("./Haichi")
local Hikei = require("./Hikei")
local Hoshin = require("./Hoshin")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 伊賀1の仮版の落石地点を置く道具（プレースの目印の元）
local IGA1_KARI = "tools/place/iga1_kari.luau"

type Chiten = { id: string, kukan: Rakuseki.Kukan }

local function tsunagariOf(stageId: string): { Rakuseki.Kukan }
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	local list = {}
	for _, tsunagari in haichi.tsunagari do
		table.insert(list, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB })
	end
	return list
end

-- 伊賀1の仮版の落石地点を、道具の RAKUSEKI の表から読む（地点 ID と塞ぐ区間の両端）
local function iga1Chiten(): { Chiten }
	local source = testkit.readFile(IGA1_KARI) :: string
	local start = string.find(source, "local RAKUSEKI = {", 1, true) :: number
	local stop = string.find(source, "\n}", start, true) :: number
	local list = {}
	for id, a, b in string.gmatch(string.sub(source, start, stop), '{ id = "([%w_]+)", a = "([%w_]+)", b = "([%w_]+)"') do
		table.insert(list, { id = id, kukan = { kyotenA = a, kyotenB = b } })
	end
	return list
end

-- 試験用ステージの落石地点（目印の位置をコードに持つ）
local function testChiten(): { Chiten }
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local list = {}
	for _, chiten in (haichi.shikenMejirushi :: Haichi.ShikenMejirushi).rakusekiChiten do
		table.insert(list, { id = chiten.id, kukan = { kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB } })
	end
	return list
end

-- 区画の落石地点（試験用ステージは構成、伊賀1は道具から）
local function chitenOf(kukaku: string): { Chiten }?
	if kukaku == "Test" then
		return testChiten()
	elseif kukaku == "Iga1" then
		return iga1Chiten()
	end
	return nil
end

local function kukanOf(list: { Chiten }, id: string): Rakuseki.Kukan
	for _, chiten in list do
		if chiten.id == id then
			return chiten.kukan
		end
	end
	error(`落石地点 {id} が無い`)
end

local function iwa(list: { Chiten }, id: string, gun: "Mikatagun" | "Tekigun"): Rakuseki.Iwa
	return { chiten = id, kukan = kukanOf(list, id), gun = gun }
end

local function nokosuOf(kekka: { Rakuseki.Kekka }): { boolean }
	local result = {}
	for index, item in kekka do
		result[index] = item.nokosu
	end
	return result
end

local function riyuOf(kekka: { Rakuseki.Kekka }): { string }
	local result = {}
	for index, item in kekka do
		result[index] = item.riyu or "-"
	end
	return result
end

test(
	"試験用ステージの R1（中央と東の間）は一本道で、R2（本陣と西の間）は中央を通って迂回できる",
	function()
		local tsunagari = tsunagariOf("Test")
		local chiten = testChiten()
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R1"))).toBe(false)
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R2"))).toBe(true)
		-- 区間の向きは問わない
		expect(Rakuseki.ukaiDekiru(tsunagari, { kyotenA = "Higashi", kyotenB = "Chuo" })).toBe(false)
		expect(Rakuseki.ukaiDekiru(tsunagari, { kyotenA = "Nishi", kyotenB = "MikataHonjin" })).toBe(true)
	end
)

test("伊賀1の R1〜R5 はどの区間にも別の道があり、本陣と門前の間は一本道", function()
	local tsunagari = tsunagariOf("Iga1")
	local chiten = iga1Chiten()
	local ids = {}
	for _, item in chiten do
		table.insert(ids, item.id)
		expect(Rakuseki.ukaiDekiru(tsunagari, item.kukan)).toBe(true)
	end
	expect(ids).toEqual({ "R1", "R2", "R3", "R4", "R5" })
	expect(Rakuseki.ukaiDekiru(tsunagari, { kyotenA = "IgaHonjin", kyotenB = "Monzen" })).toBe(false)
end)

test(
	"ほかに通れない区間（同じ軍を塞いで残している岩）も数えて、両端が切れるかを見る",
	function()
		local tsunagari = tsunagariOf("Iga1")
		local chiten = iga1Chiten()
		-- 風魔の本陣へ着く道を R3・R4 で塞いでも、R5 の区間の両端は R5 の区間でしかつながらない
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R4"), { kukanOf(chiten, "R3") })).toBe(true)
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R5"), { kukanOf(chiten, "R3"), kukanOf(chiten, "R4") })).toBe(
			false
		)
		-- 門前から竹林と川辺へ出る道を両方塞ぐと、伊賀の本陣と門前がほかから切れる
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R2"), { kukanOf(chiten, "R1") })).toBe(false)
		-- 試験用ステージの本陣の2本の道を両方塞ぐと、本陣が切れる
		expect(
			Rakuseki.ukaiDekiru(
				tsunagariOf("Test"),
				{ kyotenA = "MikataHonjin", kyotenB = "Nishi" },
				{ { kyotenA = "Chuo", kyotenB = "MikataHonjin" } }
			)
		).toBe(false)
	end
)

test("つながりに無い拠点の区間は迂回できない", function()
	expect(Rakuseki.ukaiDekiru(tsunagariOf("Test"), { kyotenA = "Nishi", kyotenB = "Nai" })).toBe(false)
	expect(Rakuseki.ukaiDekiru({}, { kyotenA = "A", kyotenB = "B" })).toBe(false)
end)

test(
	"比べる設定が切なら、どの岩も残さない（今までどおり効果時間で消える）",
	function()
		local chiten = iga1Chiten()
		local kekka = Rakuseki.kimeru(
			{ iwa(chiten, "R3", "Tekigun"), iwa(chiten, "R1", "Mikatagun") },
			false,
			Rakuseki.taishoOf("Iga1"),
			tsunagariOf("Iga1")
		)
		expect(nokosuOf(kekka)).toEqual({ false, false })
		expect(riyuOf(kekka)).toEqual({ "Settei", "Settei" })
	end
)

test("比べる設定を入れると、残してよい地点の迂回できる岩だけを残す", function()
	local chiten = testChiten()
	local tsunagari = tsunagariOf("Test")
	-- 試験用ステージの R1 は残してよい地点に無い
	local kekka = Rakuseki.kimeru(
		{ iwa(chiten, "R1", "Tekigun"), iwa(chiten, "R2", "Mikatagun") },
		true,
		Rakuseki.taishoOf("Test"),
		tsunagari
	)
	expect(nokosuOf(kekka)).toEqual({ false, true })
	expect(riyuOf(kekka)).toEqual({ "Taishogai", "-" })
	-- 残してよい地点に書いても、一本道なら残さない
	local ippon = Rakuseki.kimeru({ iwa(chiten, "R1", "Tekigun") }, true, { "R1", "R2" }, tsunagari)
	expect(riyuOf(ippon)).toEqual({ "Ipponmichi" })
	-- 区画に書いていない地点は残さない
	expect(Rakuseki.taishoOf("Nai")).toEqual({})
	local nai = Rakuseki.kimeru({ iwa(chiten, "R2", "Mikatagun") }, true, Rakuseki.taishoOf("Nai"), tsunagari)
	expect(riyuOf(nai)).toEqual({ "Taishogai" })
end)

test(
	"同じ軍を塞いで残している岩と合わせて道を断つ岩は、落とした順の後のほうを残さない",
	function()
		local chiten = iga1Chiten()
		local taisho = Rakuseki.taishoOf("Iga1")
		local tsunagari = tsunagariOf("Iga1")
		-- 風魔の本陣へ着く3本を順に塞ぐと、3本目で本陣がほかの風魔の拠点から切れる
		local kekka = Rakuseki.kimeru({
			iwa(chiten, "R3", "Tekigun"),
			iwa(chiten, "R4", "Tekigun"),
			iwa(chiten, "R5", "Tekigun"),
		}, true, taisho, tsunagari)
		expect(nokosuOf(kekka)).toEqual({ true, true, false })
		expect(riyuOf(kekka)).toEqual({ "-", "-", "Bundan" })
		-- 落とした順で決まり、先に残した岩は変わらない
		local junban = Rakuseki.kimeru({
			iwa(chiten, "R5", "Tekigun"),
			iwa(chiten, "R3", "Tekigun"),
			iwa(chiten, "R4", "Tekigun"),
		}, true, taisho, tsunagari)
		expect(riyuOf(junban)).toEqual({ "-", "-", "Bundan" })
		-- 敵軍が門前から竹林と川辺へ出る道を両方塞いでも、伊賀の本陣と門前を閉じ込めない
		local monzen = Rakuseki.kimeru({
			iwa(chiten, "R1", "Mikatagun"),
			iwa(chiten, "R2", "Mikatagun"),
		}, true, taisho, tsunagari)
		expect(riyuOf(monzen)).toEqual({ "-", "Bundan" })
	end
)

test("塞ぐ軍が違う岩は合わせずに数える（両軍が別の地点に落とす）", function()
	local chiten = iga1Chiten()
	local kekka = Rakuseki.kimeru({
		iwa(chiten, "R3", "Tekigun"),
		iwa(chiten, "R4", "Tekigun"),
		iwa(chiten, "R5", "Mikatagun"),
		iwa(chiten, "R1", "Mikatagun"),
		iwa(chiten, "R2", "Tekigun"),
	}, true, Rakuseki.taishoOf("Iga1"), tsunagariOf("Iga1"))
	expect(nokosuOf(kekka)).toEqual({ true, true, true, true, true })
end)

test(
	"決め直した期限は、残す岩は期限なし、残さなくなった岩は落とした時から効果時間、残さないままの岩は今の期限",
	function()
		local duration = Config.Hikei.Duration.Rakuseki
		expect(Rakuseki.kigenOf(110, 100, true, duration)).toBe(math.huge)
		expect(Rakuseki.kigenOf(math.huge, 100, true, duration)).toBe(math.huge)
		expect(Rakuseki.kigenOf(math.huge, 100, false, duration)).toBe(100 + duration)
		-- 窓口で縮めた残りは保つ
		expect(Rakuseki.kigenOf(103, 100, false, duration)).toBe(103)
	end
)

test("既定は残し、残さない岩の効果時間は今までどおり 90 秒", function()
	expect(Config.Rakuseki.Eizoku.Enabled).toBe(true)
	expect(Hikei.durationOf("Rakuseki")).toBe(90)
end)

test(
	"残してよい地点は、出撃できるステージの区画にあり、どのステージのつながりでも迂回できる地点だけ",
	function()
		local kukakuOf: { [string]: { string } } = {}
		for id, stage in Stages.definitions do
			if Haichi.get(id) then
				kukakuOf[stage.kukaku] = kukakuOf[stage.kukaku] or {}
				table.insert(kukakuOf[stage.kukaku], id)
			end
		end
		for kukaku, ids in Config.Rakuseki.Eizoku.Chiten do
			local stageIds = kukakuOf[kukaku]
			if not stageIds then
				error(`区画 {kukaku} に出撃できるステージが無い`)
			end
			local chiten = chitenOf(kukaku)
			if not chiten then
				error(`区画 {kukaku} の落石地点を読めない（検査に足す）`)
			end
			for _, id in ids do
				local kukan = kukanOf(chiten, id)
				for _, stageId in stageIds do
					if not Rakuseki.ukaiDekiru(tsunagariOf(stageId), kukan) then
						error(
							`{stageId} の {id}（{kukan.kyotenA}-{kukan.kyotenB}）は一本道なので残してよい地点に書かない`
						)
					end
				end
			end
		end
		-- 一本道の試験用ステージの R1 は書かない
		expect(table.find(Rakuseki.taishoOf("Test"), "R1")).toBe(nil)
		expect(Rakuseki.taishoOf("Iga1")).toEqual({ "R1", "R2", "R3", "R4", "R5" })
	end
)

-- 岩の並びの外へ寄せる（#114 の岩を置くときの移し方と、#99 の個体を出す位置）

-- RakusekiService の岩の形（真ん中の岩の直径 14、左右の岩の直径 10、真ん中から左右の岩の中心まで 11）と、寄せる余裕 2
local HU = 11 + 10 / 2
local HV = 14 / 2
local YOYU = 2
local MARU: { Rakuseki.Maru } = { { u = 0, r = 7 }, { u = -11, r = 5 }, { u = 11, r = 5 } }

-- 区間の両端の拠点の中心 a から b へ向かう区間の、落石地点 (x, z) の岩の並び（RakusekiService と同じ向き）
local function narabiOf(x: number, z: number, a: { x: number, z: number }, b: { x: number, z: number }): Rakuseki.Narabi
	local dx, dz = b.x - a.x, b.z - a.z
	local length = math.sqrt(dx * dx + dz * dz)
	local ux, uz = dx / length, dz / length
	return { x = x, z = z, ux = -uz, uz = ux, hu = HU, hv = HV }
end

-- 試験用ステージの R1（中央と東の間）の岩の並び
local function testR1(): Rakuseki.Narabi
	local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
	local chuo, higashi = mejirushi.kyoten.Chuo, mejirushi.kyoten.Higashi
	return narabiOf(110, -30, { x = chuo.x, z = chuo.z }, { x = higashi.x, z = higashi.z })
end

-- 並びの中心から、岩の並ぶ向きに u、区間の向きに v の点
local function pointOf(narabi: Rakuseki.Narabi, u: number, v: number): (number, number)
	return narabi.x + narabi.ux * u + narabi.uz * v, narabi.z + narabi.uz * u - narabi.ux * v
end

-- 点の、並びの中の座標（岩の並ぶ向き u、区間の向き v）
local function localOf(narabi: Rakuseki.Narabi, x: number, z: number): (number, number)
	local dx, dz = x - narabi.x, z - narabi.z
	return dx * narabi.ux + dz * narabi.uz, dx * narabi.uz - dz * narabi.ux
end

test(
	"岩の並びの側は区間の向き（kyotenA から kyotenB）で決まり、真ん中の線の上は 0",
	function()
		local narabi = testR1()
		-- 中央（kyotenA）の側は -1、東（kyotenB）の側は 1
		expect(Rakuseki.gawaOf(narabi, 0, 0)).toBe(-1)
		expect(Rakuseki.gawaOf(narabi, 220, -60)).toBe(1)
		local x, z = pointOf(narabi, 5, 0)
		expect(Rakuseki.gawaOf(narabi, x, z)).toBe(0)
	end
)

test("岩の並びの中は、縁から外へ余裕までで、縁の上は外", function()
	local narabi = testR1()
	local cases: { { u: number, v: number, naka: boolean } } = {
		{ u = 0, v = 0, naka = true },
		{ u = 15.9, v = 6.9, naka = true },
		-- 余裕 2 の内
		{ u = 17.5, v = 0, naka = true },
		{ u = 0, v = -8.5, naka = true },
		-- 縁の上と外
		{ u = 18, v = 0, naka = false },
		{ u = 0, v = 9, naka = false },
		{ u = 30, v = 1, naka = false },
	}
	for _, item in cases do
		local x, z = pointOf(narabi, item.u, item.v)
		expect(Rakuseki.narabiNoNaka(narabi, x, z, YOYU)).toBe(item.naka)
	end
	-- 余裕 0 なら岩の並びの四角そのもの
	local x, z = pointOf(narabi, 17, 0)
	expect(Rakuseki.narabiNoNaka(narabi, x, z, 0)).toBe(false)
end)

test(
	"並びの中の点は、岩の並ぶ向きの位置を変えずに、区間の向きに今いる側の並びの外（縁から余裕）へ移し、外の点は動かさない",
	function()
		local narabi = testR1()
		for _, item in { { u = 3, v = 2, side = 1 }, { u = -14, v = -6, side = -1 }, { u = 17, v = 8.5, side = 1 } } do
			local x, z = pointOf(narabi, item.u, item.v)
			local nx, nz, moved = Rakuseki.oshidasu(narabi, x, z, YOYU)
			expect(moved).toBe(true)
			local u, v = localOf(narabi, nx, nz)
			expect(u).toBeNear(item.u)
			expect(v).toBeNear(item.side * (HV + YOYU))
			-- 移した点はもう中でなく、もう一度移さない
			expect(Rakuseki.narabiNoNaka(narabi, nx, nz, YOYU)).toBe(false)
			local _, _, again = Rakuseki.oshidasu(narabi, nx, nz, YOYU)
			expect(again).toBe(false)
		end
		local x, z = pointOf(narabi, 20, 3)
		local nx, nz, moved = Rakuseki.oshidasu(narabi, x, z, YOYU)
		expect(moved).toBe(false)
		expect(nx).toBe(x)
		expect(nz).toBe(z)
	end
)

test(
	"移す側を渡すとその側へ、真ん中の線の上で渡さなければ区間の向きの側へ移す",
	function()
		local narabi = testR1()
		local x, z = pointOf(narabi, 4, 3)
		local ax, az = Rakuseki.oshidasu(narabi, x, z, YOYU, -1)
		local _, v = localOf(narabi, ax, az)
		expect(v).toBeNear(-(HV + YOYU))
		-- 0 は渡さないのと同じ（今いる側）
		local bx, bz = Rakuseki.oshidasu(narabi, x, z, YOYU, 0)
		local _, same = localOf(narabi, bx, bz)
		expect(same).toBeNear(HV + YOYU)
		local lx, lz = pointOf(narabi, -2, 0)
		local cx, cz = Rakuseki.oshidasu(narabi, lx, lz, YOYU)
		local _, onLine = localOf(narabi, cx, cz)
		expect(onLine).toBeNear(HV + YOYU)
	end
)

test(
	"部隊の位置の周りの円（Spread・WideSpread）に出す位置を部隊の側へ寄せると、岩の柱に埋まる位置は無くなり、岩の向こうへも移さない",
	function()
		local narabi = testR1()
		local genin = Config.GeninKotai
		-- 岩の東の側で、真ん中の線から 6（岩の並びの中）と 15（外）に立つ部隊
		for _, butaiV in { 6, 15 } do
			local bx, bz = pointOf(narabi, 2, butaiV)
			for _, radius in { genin.Spread, genin.WideSpread } do
				local umatta, yoseta = 0, 0
				for step = 0, 359, 3 do
					for _, rate in { 0.2, 0.5, 0.8, 1 } do
						local angle = math.rad(step)
						local x, z = bx + math.cos(angle) * radius * rate, bz + math.sin(angle) * radius * rate
						if Rakuseki.iwaNiUmaru(narabi, MARU, x, z) then
							umatta += 1
						end
						local nx, nz, moved = Rakuseki.sotoOf({ narabi }, x, z, YOYU, bx, bz)
						expect(Rakuseki.iwaNiUmaru(narabi, MARU, nx, nz)).toBe(false)
						expect(Rakuseki.narabiNoNaka(narabi, nx, nz, YOYU)).toBe(false)
						if moved then
							yoseta += 1
							-- 部隊のいる東の側へ寄せる
							expect(Rakuseki.gawaOf(narabi, nx, nz)).toBe(1)
						end
					end
				end
				-- 寄せる前は、柱に埋まる位置がある（地面の高さの計算は岩を数えないので、そこに出していた）
				expect(umatta > 0).toBe(true)
				expect(yoseta >= umatta).toBe(true)
			end
		end
	end
)

test(
	"側を決める点を渡さなければ今いる側へ寄せ、その点が真ん中の線の上でも今いる側へ寄せる（上忍と首領の個体を出す位置）",
	function()
		local narabi = testR1()
		local x, z = pointOf(narabi, -9, -3)
		local nx, nz, moved = Rakuseki.sotoOf({ narabi }, x, z, YOYU)
		expect(moved).toBe(true)
		local _, v = localOf(narabi, nx, nz)
		expect(v).toBeNear(-(HV + YOYU))
		local rx, rz = pointOf(narabi, 30, 0)
		local ox, oz = Rakuseki.sotoOf({ narabi }, x, z, YOYU, rx, rz)
		local _, onLine = localOf(narabi, ox, oz)
		expect(onLine).toBeNear(-(HV + YOYU))
		-- 岩が無ければそのまま
		local sx, sz, none = Rakuseki.sotoOf({}, x, z, YOYU)
		expect(none).toBe(false)
		expect(sx).toBe(x)
		expect(sz).toBe(z)
	end
)

test("寄せた先がほかの岩の並びの中なら、そこからまた寄せる", function()
	local a = narabiOf(0, 0, { x = 0, z = -100 }, { x = 0, z = 100 })
	-- 区間の向きに 5 ずらして重なる並び。a の外へ寄せた先（a の線から 9）は b の中
	local b = narabiOf(0, 5, { x = 0, z = -100 }, { x = 0, z = 100 })
	local x, z = pointOf(a, 0, 2)
	local nx, nz, moved = Rakuseki.sotoOf({ a, b }, x, z, YOYU)
	expect(moved).toBe(true)
	expect(Rakuseki.narabiNoNaka(a, nx, nz, YOYU)).toBe(false)
	expect(Rakuseki.narabiNoNaka(b, nx, nz, YOYU)).toBe(false)
	local _, v = localOf(b, nx, nz)
	expect(v).toBeNear(HV + YOYU)
	-- 部隊の側を渡しても同じ（並びごとに、その点の側へ寄せる）
	local rx, rz = pointOf(a, 0, 40)
	local ox, oz = Rakuseki.sotoOf({ a, b }, x, z, YOYU, rx, rz)
	expect(ox).toBeNear(nx)
	expect(oz).toBeNear(nz)
end)

test(
	"体の中心が岩の柱に埋まっているかは、3つの岩の円で見る（並びの四角の角は埋まらない）",
	function()
		local narabi = testR1()
		for _, item in
			{ { u = 0, v = 6.5, umaru = true }, { u = 11, v = 4.5, umaru = true }, { u = -14.5, v = 0, umaru = true } }
		do
			local x, z = pointOf(narabi, item.u, item.v)
			expect(Rakuseki.iwaNiUmaru(narabi, MARU, x, z)).toBe(item.umaru)
		end
		for _, item in { { u = 15, v = 6 }, { u = 5.5, v = 6.5 }, { u = 0, v = 7.5 } } do
			local x, z = pointOf(narabi, item.u, item.v)
			expect(Rakuseki.iwaNiUmaru(narabi, MARU, x, z)).toBe(false)
		end
	end
)

-- #99 の残件（プレイヤーを戻す・移す位置、寄せた先の重なり、部隊から見て岩の向こう）

test(
	"道の障壁の外から戻すプレイヤーの点は、落石地点の狭めた道で岩の柱に埋まることがあり、戻す前にいた側の岩の外へ寄せると並びの外で範囲の中になる",
	function()
		-- 南の拠点 K1 (0, 0) から北の拠点 K2 (0, -300) へ、経由点 (100, -150) で曲がる道。落石地点は経由点（MichiShoheki の検査と同じ形）
		local hani = MichiShoheki.build({
			kyoten = {
				{ id = "K1", x = 0, z = 0, sizeX = 80, sizeZ = 80 },
				{ id = "K2", x = 0, z = -300, sizeX = 80, sizeZ = 80 },
			},
			tsunagari = { { kyotenA = "K1", kyotenB = "K2", keiyuten = { { x = 100, z = -150 } } } },
			shutsugeki = {},
			taihi = {},
			rakuseki = { { id = "R1", kyotenA = "K1", kyotenB = "K2", x = 100, z = -150 } },
		})
		local narabi = narabiOf(100, -150, { x = 0, z = 0 }, { x = 0, z = -300 })
		local settei = Config.MichiShoheki
		local umatta, yoseta = 0, 0
		for px = 60, 140, 2 do
			for pz = -176, -124, 2 do
				-- MichiShohekiService の戻し方（範囲の外にいたら、範囲の中の縁から FukkiFuchi 内側の一番近い点）
				if not MichiShoheki.contains(hani, px, pz, -settei.SotoYoyu) then
					local x, z = MichiShoheki.clamp(hani, px, pz, settei.FukkiFuchi)
					if Rakuseki.iwaNiUmaru(narabi, MARU, x, z) then
						umatta += 1
					end
					local nx, nz, moved = Rakuseki.sotoOf({ narabi }, x, z, YOYU, px, pz)
					expect(Rakuseki.narabiNoNaka(narabi, nx, nz, YOYU)).toBe(false)
					expect(MichiShoheki.contains(hani, nx, nz, 0)).toBe(true)
					local gawa = Rakuseki.gawaOf(narabi, px, pz)
					if moved then
						yoseta += 1
						-- 戻す前にいた側（その点が真ん中の線の上なら、戻す点の側か区間の向きの側）
						if gawa ~= 0 then
							expect(Rakuseki.gawaOf(narabi, nx, nz)).toBe(gawa)
						end
					end
				end
			end
		end
		-- 寄せる前は、戻す点が岩の柱の中になる場所がある（地面の高さの計算は岩を数えないので、そこに立たせていた）
		expect(umatta > 0).toBe(true)
		expect(yoseta >= umatta).toBe(true)
		-- 例: 道の西の壁の外の、岩の並ぶ線の上 (64, -150) から戻す点は、左の岩の柱の中
		local x, z = MichiShoheki.clamp(hani, 64, -150, settei.FukkiFuchi)
		expect(Rakuseki.iwaNiUmaru(narabi, MARU, x, z)).toBe(true)
	end
)

test(
	"部隊の位置から見て岩の向こうかは、線分が岩の並びを横切るかで決め、並びの外へ寄せた点・並びの端の外を通る線・縁に沿う線は横切らない",
	function()
		local narabi = testR1()
		local cases: { { a: { number }, b: { number }, kosu: boolean } } = {
			-- 両端が並びの外。区間の向きの側（v が正）に立つ部隊から
			{ a = { 2, 15 }, b = { 0, -15 }, kosu = true },
			{ a = { 2, 15 }, b = { 10, -30 }, kosu = true },
			{ a = { 2, 15 }, b = { -5, 30 }, kosu = false },
			-- 並びの外（縁の上）へ寄せた点へは横切らない
			{ a = { 2, 15 }, b = { 8, 9 }, kosu = false },
			-- 並びの端の外を通る・縁に沿う・縁の線の上を通る
			{ a = { 25, 15 }, b = { 25, -15 }, kosu = false },
			{ a = { -20, 9 }, b = { 20, 9 }, kosu = false },
			{ a = { 18, 15 }, b = { 18, -15 }, kosu = false },
			-- 終わりが並びの中で、真ん中の線の向こう
			{ a = { 2, 15 }, b = { 0, -4 }, kosu = true },
			-- 部隊の位置が並びの中（窓口で部隊を岩の中へ移したとき）。真ん中の線を並びの幅の中で越えるか
			{ a = { 0, 4 }, b = { 3, -20 }, kosu = true },
			{ a = { 0, 4 }, b = { 3, 20 }, kosu = false },
			{ a = { 0, 4 }, b = { 3, 9 }, kosu = false },
			-- 真ん中の線の上から出る向きと、並びの端の外で真ん中の線を越える向き
			{ a = { 5, 0 }, b = { 3, -20 }, kosu = false },
			{ a = { 10, 4 }, b = { 40, -2 }, kosu = false },
		}
		for _, item in cases do
			local ax, az = pointOf(narabi, item.a[1], item.a[2])
			local bx, bz = pointOf(narabi, item.b[1], item.b[2])
			expect(Rakuseki.yokogiru({ narabi }, ax, az, bx, bz, YOYU)).toBe(item.kosu)
		end
		-- 岩が無ければ横切らない。並びが2つなら、どちらかを横切れば横切る
		local ax, az = pointOf(narabi, 2, 15)
		local bx, bz = pointOf(narabi, 0, -15)
		expect(Rakuseki.yokogiru({}, ax, az, bx, bz, YOYU)).toBe(false)
		local far = narabiOf(500, 500, { x = 0, z = 0 }, { x = 220, z = -60 })
		expect(Rakuseki.yokogiru({ far }, ax, az, bx, bz, YOYU)).toBe(false)
		expect(Rakuseki.yokogiru({ far, narabi }, ax, az, bx, bz, YOYU)).toBe(true)
	end
)

test(
	"部隊の周りの輪（Spread〜WideSpread）の位置を部隊の側へ寄せても岩の向こうの位置は残るが、岩の並びを横切る位置を選ばなければ、岩の向こうには出さない",
	function()
		local narabi = testR1()
		local genin = Config.GeninKotai
		-- 岩の東の手前（真ん中の線から 15）、岩の中（10/23 の Studio で窓口で移した Teki2 の (-2886, -31) は v 約 4）、
		-- 並びの端寄りの手前に立つ部隊
		for _, butai in { { u = 2, v = 15 }, { u = 0, v = 4 }, { u = -12, v = 11 } } do
			local bx, bz = pointOf(narabi, butai.u, butai.v)
			local mukou, eranda = 0, 0
			for step = 0, 359, 3 do
				for _, rate in { 0.1, 0.3, 0.5, 0.7, 0.9, 1 } do
					local angle = math.rad(step)
					local reach = GeninKotai.ringReach(rate, genin.Spread, genin.WideSpread)
					local x, z, moved = Rakuseki.sotoOf(
						{ narabi },
						bx + math.cos(angle) * reach,
						bz + math.sin(angle) * reach,
						YOYU,
						bx,
						bz
					)
					-- 岩の向こう（真ん中の線の向こうで、並びの幅の中）
					local u, v = localOf(narabi, x, z)
					local ushiro = v < 0 and math.abs(u) < HU + YOYU
					if ushiro then
						mukou += 1
					end
					local kosu = Rakuseki.yokogiru({ narabi }, bx, bz, x, z, YOYU)
					if not kosu then
						eranda += 1
						expect(ushiro).toBe(false)
					end
					-- 部隊の側へ寄せた点は選べる
					if moved then
						expect(kosu).toBe(false)
					end
				end
			end
			-- 寄せる前は、輪が岩の向こうへはみ出して、そこに出していた
			expect(mukou > 0).toBe(true)
			expect(eranda > 0).toBe(true)
		end
	end
)

test(
	"体が重なるかは、体の中心の水平の距離と半径の和で決め、縁が触れるだけは重ならない",
	function()
		local karada: { Rakuseki.Karada } = { { x = 0, z = 0, r = 2 }, { x = 10, z = 0, r = 1 } }
		expect(Rakuseki.kasanaru(karada, 3.9, 0, 2)).toBe(true)
		expect(Rakuseki.kasanaru(karada, 4, 0, 2)).toBe(false)
		expect(Rakuseki.kasanaru(karada, 0, -4.5, 2)).toBe(false)
		expect(Rakuseki.kasanaru(karada, 10, 2.5, 2)).toBe(true)
		expect(Rakuseki.kasanaru({}, 0, 0, 2)).toBe(false)
	end
)

test(
	"部隊の位置が岩の並びの中のとき、寄せた先は並びの縁の外の線に集まって重なるが、寄せた先がほかの体に重なる候補を選ばなければ、寄せた体は重ならずに部隊の側に出る",
	function()
		local narabi = testR1()
		local genin = Config.GeninKotai
		-- 下忍の体の半径の例
		local radius = 2
		-- 10/23 の Studio で窓口で岩の中へ移した Teki2 の (-2886, -31)（R1 の並びの中、真ん中の線から東へ約 4）
		local bx, bz = pointOf(narabi, 0, 4)
		-- GeninKotaiService.materialize のように、部隊の周り（Spread の円）の候補から 1 体ずつ出す。check なら、寄せた先が
		-- それまでに出した体に重なる候補を選ばない。決まった並びの乱数（線形合同法）で候補を作る
		local function spawn(check: boolean): ({ Rakuseki.Karada }, { boolean }, number)
			local seed = 12345
			local function rand(): number
				seed = (seed * 1103515245 + 12345) % 2147483648
				return seed / 2147483648
			end
			local bodies: { Rakuseki.Karada } = {}
			local yoseta: { boolean } = {}
			local kasanatta = 0
			for _ = 1, 400 do
				if #bodies >= 24 then
					break
				end
				local angle = rand() * math.pi * 2
				local reach = GeninKotai.ringReach(rand(), 0, genin.Spread)
				local x, z, moved = Rakuseki.sotoOf(
					{ narabi },
					bx + math.cos(angle) * reach,
					bz + math.sin(angle) * reach,
					YOYU,
					bx,
					bz
				)
				local kasanaru = moved and Rakuseki.kasanaru(bodies, x, z, radius)
				if kasanaru then
					kasanatta += 1
				end
				if not (check and kasanaru) then
					table.insert(bodies, { x = x, z = z, r = radius })
					table.insert(yoseta, moved)
				end
			end
			return bodies, yoseta, kasanatta
		end

		-- 選ばなければ、寄せた体が前に出した体に重なる
		local _, _, before = spawn(false)
		expect(before > 0).toBe(true)

		local bodies, yoseta, _ = spawn(true)
		local yoseKazu = 0
		for index, body in bodies do
			if yoseta[index] then
				yoseKazu += 1
				-- 部隊のいる東の側の、並びの外
				expect(Rakuseki.gawaOf(narabi, body.x, body.z)).toBe(1)
				expect(Rakuseki.narabiNoNaka(narabi, body.x, body.z, YOYU)).toBe(false)
				-- 先に出した体のどれにも重ならない
				for other = 1, index - 1 do
					local dx, dz = bodies[other].x - body.x, bodies[other].z - body.z
					expect(math.sqrt(dx * dx + dz * dz) >= radius * 2 - 1e-6).toBe(true)
				end
			end
		end
		expect(yoseKazu > 1).toBe(true)
	end
)

test(
	"部隊の周りの自分の位置（Spread の円）が岩の並びにかかるなら、戻る位置の中心を部隊の側へ寄せ、寄せた中心の周りの円は並びに"
		.. "かからない。かからなければ部隊の位置のまま",
	function()
		local narabi = testR1()
		local spread = Config.GeninKotai.Spread
		local kakatta, yoseta = 0, 0
		for bu = -36, 36, 3 do
			for bv = -30, 30, 1.5 do
				local bx, bz = pointOf(narabi, bu, bv)
				local mx, mz, moved = Rakuseki.modoriOf({ narabi }, bx, bz, YOYU, spread)
				local mu, mv = localOf(narabi, mx, mz)
				local kakaru = false
				for step = 0, 345, 15 do
					for _, rate in { 0, 0.5, 1 } do
						local angle = math.rad(step)
						local ox, oz = math.cos(angle) * spread * rate, math.sin(angle) * spread * rate
						if Rakuseki.narabiNoNaka(narabi, bx + ox, bz + oz, YOYU) then
							kakaru = true
						end
						-- 寄せた中心の周りの自分の位置は、どれも並びの外
						expect(Rakuseki.narabiNoNaka(narabi, mx + ox, mz + oz, YOYU)).toBe(false)
					end
				end
				if kakaru then
					-- 寄せる前は、自分の位置が岩の並びの中（岩の面の向こう）になる個体がいる
					kakatta += 1
					expect(moved).toBe(true)
				end
				if moved then
					-- 岩の並ぶ向きの位置は変えず、区間の向きに部隊の側（真ん中の線の上なら区間の向きの側）の、縁から余裕と円の半径の外
					yoseta += 1
					local side = if bv < 0 then -1 else 1
					expect(mu).toBeNear(bu)
					expect(mv).toBeNear(side * (HV + YOYU + spread))
				else
					expect(mx).toBe(bx)
					expect(mz).toBe(bz)
				end
			end
		end
		expect(kakatta > 0).toBe(true)
		expect(yoseta >= kakatta).toBe(true)
		-- 10/23 の Studio で窓口で岩の中へ移した Teki2 のワールドの (-2886, -31)（区画の座標で (114, -31)。R1 の並びの中、
		-- 真ん中の線から東へ約 4）は、東の側の真ん中の線から 19 へ寄せる
		local tx, tz = 114, -31
		local _, tv = localOf(narabi, tx, tz)
		expect(Rakuseki.narabiNoNaka(narabi, tx, tz, YOYU)).toBe(true)
		expect(tv > 0 and tv < HV).toBe(true)
		local mx, mz = Rakuseki.modoriOf({ narabi }, tx, tz, YOYU, spread)
		local _, mv = localOf(narabi, mx, mz)
		expect(mv).toBeNear(HV + YOYU + spread)
		-- その軍を止める岩が無ければ、部隊の位置のまま
		local nx, nz, none = Rakuseki.modoriOf({}, tx, tz, YOYU, spread)
		expect(none).toBe(false)
		expect(nx).toBe(tx)
		expect(nz).toBe(tz)
	end
)

-- 試験用ステージの拠点とつながり（方針の判断に渡す形）。中央と東の間（R1）は、軍 blockedGun に塞がれている
local function hoshinShiken(
	blockedGun: "Mikatagun" | "Tekigun"
): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari }, { Butai.Tsunagari })
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local kyotenList: { Hoshin.Kyoten } = {}
	for _, item in haichi.kyoten do
		local at = mejirushi.kyoten[item.id]
		table.insert(kyotenList, {
			id = item.id,
			gun = item.gun,
			x = at.x,
			z = at.z,
			taikyuRate = 1,
			kogeki = false,
			honjin = item.honjin,
		})
	end
	local tsunagariList: { Hoshin.Tsunagari } = {}
	local michi: { Butai.Tsunagari } = {}
	for _, item in mejirushi.tsunagari do
		local keiyuten = {}
		for _, point in item.keiyuten do
			table.insert(keiyuten, { x = point.x, z = point.z })
		end
		local fusagu = Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey("Chuo", "Higashi")
		table.insert(tsunagariList, {
			kyotenA = item.kyotenA,
			kyotenB = item.kyotenB,
			blocked = if fusagu then { [blockedGun] = true } else nil,
			keiyuten = keiyuten,
		})
		table.insert(michi, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = keiyuten })
	end
	return kyotenList, tsunagariList, michi
end

-- HoshinService の判断（岩に止められる軍の部隊に岩を落とした区間と並びを渡す）と ButaiService の動き（進む一歩が岩を横切るか
-- 並びの中へ入るなら止める）をまねて、試験用ステージの R1 の岩のそばの部隊のデータを steps 回（0.5 秒ごと）動かす（#99 の
-- PM判断 2026-10-23 15:45）。R1 は軍 blockedGun を止める。sokuji は岩を落としたときにすぐ判断し直すか（HoshinService の
-- rethinkIwa。false は、判断した直後に岩を落とされ、次の判断までは ButaiService が止めるだけ）。mikata に書いた拠点は味方軍の
-- 拠点にする。0.5 秒ごとの位置と、岩の手前で止めた回数と、判断の一覧を返す
local function simulateR1(
	data: Butai.Butai,
	hoshin: Haichi.Hoshin,
	tanto: string,
	blockedGun: "Mikatagun" | "Tekigun",
	sokuji: boolean,
	steps: number,
	mikata: { string }?
): ({ Hoshin.Point }, number, { Hoshin.Decision })
	local narabi = testR1()
	local kyotenList, tsunagariList, michi = hoshinShiken(blockedGun)
	local byId: { [string]: Hoshin.Kyoten } = {}
	for _, item in kyotenList do
		byId[item.id] = item
	end
	for _, id in mikata or {} do
		byId[id].gun = "Mikatagun"
	end
	-- 岩に止められない軍の部隊には、岩を渡さず止めもしない（HoshinService・ButaiService と同じ）
	local tomeru = data.gun == blockedGun
	local fusagi: { Rakuseki.Fusagi }? = if tomeru
		then { { chiten = "R1", kyotenA = "Chuo", kyotenB = "Higashi", narabi = narabi } }
		else nil
	local speed, dt = Config.Butai.Speed, Config.Butai.MoveInterval
	local per = math.round(Config.Hoshin.Interval / dt)
	local function naka(id: string): boolean
		local item = byId[id]
		return math.abs(data.position.x - item.x) <= 40 and math.abs(data.position.z - item.z) <= 40
	end
	-- ButaiService.moveToKyoten と同じ（道の途中からは、通り過ぎた経由点へ戻らない）
	local function moveTo(id: string)
		local center = byId[id]
		local from = data.kyoten
		local keiyuten = if from then Butai.keiyutenBetween(michi, from, id) else nil
		if keiyuten and #keiyuten > 0 and from then
			local start = byId[from]
			keiyuten = Butai.keiyutenAhead(
				{ x = start.x, z = start.z },
				keiyuten,
				{ x = center.x, z = center.z },
				data.position
			)
		end
		Butai.setMokutekichi(data, { x = center.x, z = center.z }, keiyuten or {}, id)
	end
	local track: { Hoshin.Point } = {}
	local decisions: { Hoshin.Decision } = {}
	local tomari, tomatta = 0, false
	local function decide()
		local decision = Hoshin.decide({
			id = data.id,
			gun = data.gun,
			position = { x = data.position.x, z = data.position.z },
			hoshin = hoshin,
			tanto = tanto,
			kyoten = data.kyoten,
			mokutekiKyoten = data.mokutekiKyoten,
			atKyoten = data.kyoten ~= nil and naka(data.kyoten),
			iwa = fusagi,
		}, kyotenList, tsunagariList, {})
		table.insert(decisions, decision)
		-- HoshinService の apply と同じ（岩の手前で止められた部隊は、同じ拠点へ向かう判断でも道筋を決め直す）
		if decision.kind == "Kyoten" then
			local target = decision.kyoten :: string
			local hop = decision.next
			if hop then
				if data.mokutekiKyoten ~= hop or tomatta then
					moveTo(hop)
				end
			elseif not naka(target) then
				if data.mokutekiKyoten ~= target or tomatta then
					moveTo(target)
				end
			elseif data.mokutekichi then
				Butai.setMokutekichi(data, nil)
			end
		elseif data.mokutekichi then
			Butai.setMokutekichi(data, nil)
		end
	end
	for step = 0, steps - 1 do
		if (sokuji and step == 0) or (step > 0 and step % per == 0) then
			decide()
		end
		local path = Butai.stepPath(data, speed, dt)
		if
			tomeru
			and #path > 0
			and Rakuseki.yokogiruMichi({ narabi }, data.position.x, data.position.z, path, 0, true)
		then
			tomari += 1
			tomatta = true
		else
			tomatta = false
			Butai.step(data, speed, dt)
		end
		table.insert(track, { x = data.position.x, z = data.position.z })
	end
	return track, tomari, decisions
end

-- R1 の真ん中の線から区間の向きに v（中央の側が -）の所で、拠点 kyoten から mokutekiKyoten へ向かっている部隊のデータ
local function r1Data(gun: "Mikatagun" | "Tekigun", v: number, kyoten: string, mokutekiKyoten: string): Butai.Butai
	local narabi = testR1()
	local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
	local goal = mejirushi.kyoten[mokutekiKyoten]
	local bx, bz = pointOf(narabi, 0, v)
	return {
		id = "Teki2",
		gun = gun,
		position = { x = bx, z = bz },
		heisu = 30,
		shiki = 50,
		shikiHosei = 0,
		mokutekichi = { x = goal.x, z = goal.z },
		keiyuten = {},
		kyoten = kyoten,
		mokutekiKyoten = mokutekiKyoten,
	}
end

test(
	"R1 の岩を越えた所で岩を落とされた敵軍の部隊のデータは、岩の向こうの最後にいた拠点（東）へ引き返さずに今いる側の中央へ向かい、"
		.. "岩を横切らない。下忍の個体が戻る位置もデータの側で並びの外（#99 の PM判断 2026-10-23 15:45。前は東へ並びを通り抜けた）",
	function()
		local narabi = testR1()
		local spread = Config.GeninKotai.Spread
		-- 東から中央へ向かい、岩を 12 越えた所（すぐ判断し直す・判断の間に落とされる、の両方）
		for _, sokuji in { true, false } do
			local data = r1Data("Tekigun", -12, "Higashi", "Chuo")
			local track, tomari, decisions = simulateR1(data, "Boei", "Higashi", "Tekigun", sokuji, 30)
			expect(tomari).toBe(0)
			for _, decision in decisions do
				expect(decision.kyoten).toBe("Chuo")
			end
			expect(decisions[1].next).toBe("Chuo")
			for _, point in track do
				expect(Rakuseki.gawaOf(narabi, point.x, point.z)).toBe(-1)
				-- 下忍の個体が戻る位置（中心 + 自分の位置のずれ）は、どれも並びの外で、データの位置の側
				local mx, mz = Rakuseki.modoriOf({ narabi }, point.x, point.z, YOYU, spread)
				expect(Rakuseki.gawaOf(narabi, mx, mz)).toBe(-1)
				for angle = 0, 345, 15 do
					local ox, oz = math.cos(math.rad(angle)) * spread, math.sin(math.rad(angle)) * spread
					expect(Rakuseki.narabiNoNaka(narabi, mx + ox, mz + oz, YOYU)).toBe(false)
				end
			end
			-- 中央に着いてとどまる（同じ側の到達先）
			expect(data.kyoten).toBe("Chuo")
			expect(data.mokutekiKyoten).toBe(nil)
		end
		-- 岩を渡さなければ（前の判断）、岩の向こうの東へ引き返す
		local before = r1Data("Tekigun", -12, "Higashi", "Chuo")
		local kyotenList, tsunagariList = hoshinShiken("Tekigun")
		local old = Hoshin.decide({
			id = before.id,
			gun = before.gun,
			position = before.position,
			hoshin = "Boei",
			tanto = "Higashi",
			kyoten = before.kyoten,
			mokutekiKyoten = before.mokutekiKyoten,
			atKyoten = false,
		}, kyotenList, tsunagariList, {})
		expect(old.kyoten).toBe("Higashi")
	end
)

test(
	"R1 の岩の手前で岩を落とされた敵軍の部隊のデータは、岩の手前で止まり（判断の間に落とされたとき）、今いる側の東へ戻る。"
		.. "岩を横切らず、岩の体の中へも入らない（#99 の PM判断 2026-10-23 15:45）",
	function()
		local narabi = testR1()
		-- 東から中央へ向かい、岩の手前 15 の所
		for _, sokuji in { true, false } do
			local data = r1Data("Tekigun", 15, "Higashi", "Chuo")
			local track, tomari, decisions = simulateR1(data, "Boei", "Higashi", "Tekigun", sokuji, 30)
			for _, decision in decisions do
				expect(decision.kyoten).toBe("Higashi")
			end
			if sokuji then
				-- すぐ判断し直せば、岩へ向かわない
				expect(tomari).toBe(0)
			else
				-- 判断の間は岩の手前で止まり、次の判断で東へ向かい直す（止まり続けない）
				expect(tomari > 0 and tomari < 4).toBe(true)
			end
			for _, point in track do
				expect(Rakuseki.gawaOf(narabi, point.x, point.z)).toBe(1)
				expect(Rakuseki.narabiNoNaka(narabi, point.x, point.z, 0)).toBe(false)
			end
			expect(data.kyoten).toBe("Higashi")
			expect(data.mokutekiKyoten).toBe(nil)
		end
	end
)

test(
	"R1 の岩の向こうにしか行き先が無い部隊は、岩を越えずに今いる側で待ち（経路なし）、判断し直し続ける（#99 の PM判断 2026-10-23 15:45）",
	function()
		local narabi = testR1()
		-- 味方軍が中央を落とした後、中央から東へ向かい岩を越えた所で、味方軍を止める岩を落とされた。今いる側の東は敵軍の拠点で、
		-- 東の先は中央への道だけ（孤立して、つなぎ直す拠点も無い）
		local data = r1Data("Mikatagun", 12, "Chuo", "Higashi")
		local track, tomari, decisions = simulateR1(data, "Koryaku", "Nishi", "Mikatagun", true, 24, { "Chuo" })
		expect(tomari).toBe(0)
		for _, decision in decisions do
			expect(decision.kind).toBe("Stay")
			expect(decision.riyu).toBe("KeiroNashi")
		end
		for _, point in track do
			expect(Rakuseki.gawaOf(narabi, point.x, point.z)).toBe(1)
		end
	end
)

test(
	"岩に止められない軍の部隊のデータは、今までどおり岩を通り抜けて進む（#99 の PM判断 2026-10-23 15:45。使った軍の側は変えない）",
	function()
		local narabi = testR1()
		-- 敵軍を止める R1 の岩の東から、味方軍の部隊が中央を攻めに向かう（東は味方軍が取った）
		local data = r1Data("Mikatagun", 15, "Higashi", "Chuo")
		local track, tomari, decisions = simulateR1(data, "Koryaku", "Nishi", "Tekigun", true, 24, { "Higashi" })
		expect(tomari).toBe(0)
		expect(decisions[1].kyoten).toBe("Chuo")
		local koeta = false
		for _, point in track do
			if Rakuseki.gawaOf(narabi, point.x, point.z) == -1 then
				koeta = true
			end
		end
		expect(koeta).toBe(true)
	end
)

test(
	"道筋が岩の並びを横切るかは区間ごとに見て、hairu では並びの外から中へ入る区間も数える（並びの中から今いる側へ動くのは数えない）",
	function()
		local narabi = testR1()
		local function at(u: number, v: number): { x: number, z: number }
			local x, z = pointOf(narabi, u, v)
			return { x = x, z = z }
		end
		local from = at(0, 20)
		-- 中央の側へ越える道筋は横切る（2つ目の区間で越えても）
		expect(Rakuseki.yokogiruMichi({ narabi }, from.x, from.z, { at(0, 12), at(0, -12) }, 0)).toBe(true)
		-- 今いる側だけを通る道筋は横切らない。並びの端の外を回れば横切らない
		expect(Rakuseki.yokogiruMichi({ narabi }, from.x, from.z, { at(0, 10), at(10, 30) }, 0)).toBe(false)
		expect(Rakuseki.yokogiruMichi({ narabi }, from.x, from.z, { at(25, 20), at(25, -20) }, 0)).toBe(false)
		-- 並びの中へ入るだけ（真ん中の線の手前まで）は、横切らないが入る
		expect(Rakuseki.yokogiruMichi({ narabi }, from.x, from.z, { at(0, 3) }, 0)).toBe(false)
		expect(Rakuseki.yokogiruMichi({ narabi }, from.x, from.z, { at(0, 3) }, 0, true)).toBe(true)
		-- 並びの中から今いる側へ出るのは入らない。真ん中の線を越えて出るのは横切る
		local inside = at(0, 3)
		expect(Rakuseki.yokogiruMichi({ narabi }, inside.x, inside.z, { at(0, 15) }, 0, true)).toBe(false)
		expect(Rakuseki.yokogiruMichi({ narabi }, inside.x, inside.z, { at(0, -15) }, 0, true)).toBe(true)
		-- 道筋が空か、岩が無ければ横切らない
		expect(Rakuseki.yokogiruMichi({ narabi }, from.x, from.z, {}, 0, true)).toBe(false)
		expect(Rakuseki.yokogiruMichi({}, from.x, from.z, { at(0, -20) }, 0, true)).toBe(false)
	end
)
