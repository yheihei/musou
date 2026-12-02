--!strict
local Butai = require("./Butai")
local Config = require("./Config")
local GeninKotai = require("./GeninKotai")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local Heitansen = require("./Heitansen")
local Hikei = require("./Hikei")
local HojuTempo = require("./HojuTempo")
local Hoshin = require("./Hoshin")
local Kosen = require("./Kosen")
local Kyoten = require("./Kyoten")
local KosenKumi = require("./KosenKumi")
local Kotaisen = require("./Kotaisen")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Stages = require("./Stages")
local Tanki = require("./Tanki")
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

-- 落石地点 id に、兵站線を切る軍が gun の岩（発動者は gun の相手の軍。移動を止める軍は Rakuseki.koukaOf のとおり両軍）
local function iwa(list: { Chiten }, id: string, gun: Gun.Gun): Rakuseki.Iwa
	local kouka = Rakuseki.koukaOf(Gun.opponentOf(gun))
	return { chiten = id, kukan = kukanOf(list, id), gun = kouka.heitansen, tomeru = kouka.tomeru }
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
	"ほかに通れない区間（同じ軍の移動を止めて残している岩）も数えて、両端が切れるかを見る",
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
			Rakuseki.hazusuOf("Iga1"),
			tsunagariOf("Iga1")
		)
		expect(nokosuOf(kekka)).toEqual({ false, false })
		expect(riyuOf(kekka)).toEqual({ "Settei", "Settei" })
	end
)

test(
	"比べる設定を入れると、どの区画でも、残さない地点に書いていない迂回できる岩を残す（#223。表に名前を書かない新しい区画でも）",
	function()
		local chiten = testChiten()
		local tsunagari = tsunagariOf("Test")
		-- 試験用ステージの R1 は東への一本道なので残さない（残さない地点には書いていない。岩ごとの確かめで外れる）
		expect(Rakuseki.hazusuOf("Test")).toEqual({})
		local kekka = Rakuseki.kimeru(
			{ iwa(chiten, "R1", "Tekigun"), iwa(chiten, "R2", "Mikatagun") },
			true,
			Rakuseki.hazusuOf("Test"),
			tsunagari
		)
		expect(nokosuOf(kekka)).toEqual({ false, true })
		expect(riyuOf(kekka)).toEqual({ "Ipponmichi", "-" })
		-- 表に名前の無い区画は、残さない地点が空で、迂回できる岩を残す（前は、残してよい地点を書いた区画の岩だけを残した）
		expect(Config.Rakuseki.Eizoku.Hazusu.MadaNaiKukaku).toBe(nil)
		expect(Rakuseki.hazusuOf("MadaNaiKukaku")).toEqual({})
		local atarashii = Rakuseki.kimeru(
			{ iwa(chiten, "R2", "Mikatagun"), iwa(chiten, "R1", "Tekigun") },
			true,
			Rakuseki.hazusuOf("MadaNaiKukaku"),
			tsunagari
		)
		expect(nokosuOf(atarashii)).toEqual({ true, false })
		expect(riyuOf(atarashii)).toEqual({ "-", "Ipponmichi" })
		-- 残さない地点に書いた地点の岩は、迂回できても残さない。書いていない地点は残す
		expect(Rakuseki.taishoKa({ "R2" }, "R2")).toBe(false)
		expect(Rakuseki.taishoKa({ "R2" }, "R1")).toBe(true)
		expect(Rakuseki.taishoKa({}, "R2")).toBe(true)
		local hazushita = Rakuseki.kimeru({ iwa(chiten, "R2", "Mikatagun") }, true, { "R2" }, tsunagari)
		expect(nokosuOf(hazushita)).toEqual({ false })
		expect(riyuOf(hazushita)).toEqual({ "Taishogai" })
		local iga1 = iga1Chiten()
		local hoka = Rakuseki.kimeru(
			{ iwa(iga1, "R3", "Tekigun"), iwa(iga1, "R4", "Tekigun") },
			true,
			{ "R3" },
			tsunagariOf("Iga1")
		)
		expect(riyuOf(hoka)).toEqual({ "Taishogai", "-" })
		-- 返す表は写し（書き換えても Config は変わらない）
		local utsushi = Rakuseki.hazusuOf("Iga1")
		table.insert(utsushi, "R1")
		expect(Rakuseki.hazusuOf("Iga1")).toEqual({})
	end
)

test("残している岩と合わせて道を断つ岩は、落とした順の後のほうを残さない", function()
	local chiten = iga1Chiten()
	local hazusu = Rakuseki.hazusuOf("Iga1")
	local tsunagari = tsunagariOf("Iga1")
	-- 風魔の本陣へ着く3本を順に塞ぐと、3本目で本陣がほかの風魔の拠点から切れる
	local kekka = Rakuseki.kimeru({
		iwa(chiten, "R3", "Tekigun"),
		iwa(chiten, "R4", "Tekigun"),
		iwa(chiten, "R5", "Tekigun"),
	}, true, hazusu, tsunagari)
	expect(nokosuOf(kekka)).toEqual({ true, true, false })
	expect(riyuOf(kekka)).toEqual({ "-", "-", "Bundan" })
	-- 落とした順で決まり、先に残した岩は変わらない
	local junban = Rakuseki.kimeru({
		iwa(chiten, "R5", "Tekigun"),
		iwa(chiten, "R3", "Tekigun"),
		iwa(chiten, "R4", "Tekigun"),
	}, true, hazusu, tsunagari)
	expect(riyuOf(junban)).toEqual({ "-", "-", "Bundan" })
	-- 敵軍が門前から竹林と川辺へ出る道を両方塞いでも、伊賀の本陣と門前を閉じ込めない
	local monzen = Rakuseki.kimeru({
		iwa(chiten, "R1", "Mikatagun"),
		iwa(chiten, "R2", "Mikatagun"),
	}, true, hazusu, tsunagari)
	expect(riyuOf(monzen)).toEqual({ "-", "Bundan" })
end)

test(
	"兵站線を切る軍が違う岩も合わせて数える（両軍が別の地点に落とす。岩はどちらの軍の移動も止めるので、両軍の岩で自分の軍の"
		.. "本陣と前線の間を切らない。#114 の PM判断 2026-10-24）",
	function()
		local chiten = iga1Chiten()
		local tsunagari = tsunagariOf("Iga1")
		local kekka = Rakuseki.kimeru({
			iwa(chiten, "R3", "Tekigun"),
			iwa(chiten, "R4", "Tekigun"),
			iwa(chiten, "R5", "Mikatagun"),
			iwa(chiten, "R1", "Mikatagun"),
			iwa(chiten, "R2", "Tekigun"),
		}, true, Rakuseki.hazusuOf("Iga1"), tsunagari)
		-- 前は兵站線を切る軍ごとに数えて5つとも残し、風魔の本陣へ着く3本（R3〜R5）と、門前から出る2本（R1・R2）が両軍の移動で
		-- 閉じていた
		expect(nokosuOf(kekka)).toEqual({ true, true, false, true, false })
		expect(riyuOf(kekka)).toEqual({ "-", "-", "Bundan", "-", "Bundan" })
		expect(Rakuseki.ukaiDekiru(tsunagari, kukanOf(chiten, "R5"), { kukanOf(chiten, "R3"), kukanOf(chiten, "R4") })).toBe(
			false
		)
		-- 移動を止める軍が重ならない岩どうしは合わせない（今の岩は両軍を止めるので、決まりの形だけを確かめる）
		local katagawa = Rakuseki.kimeru({
			{ chiten = "R3", kukan = kukanOf(chiten, "R3"), gun = "Tekigun", tomeru = { "Tekigun" } },
			{ chiten = "R4", kukan = kukanOf(chiten, "R4"), gun = "Tekigun", tomeru = { "Tekigun" } },
			{ chiten = "R5", kukan = kukanOf(chiten, "R5"), gun = "Mikatagun", tomeru = { "Mikatagun" } },
		}, true, Rakuseki.hazusuOf("Iga1"), tsunagari)
		expect(nokosuOf(katagawa)).toEqual({ true, true, true })
	end
)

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
	"残さない地点（Hazusu）は、出撃できるステージの区画の、落石地点にある地点だけ。伊賀1の R1〜R5 と試験用ステージの R2 は"
		.. "前と同じに残す（#223）",
	function()
		local kukakuOf: { [string]: { string } } = {}
		for id, stage in Stages.definitions do
			if Haichi.get(id) then
				kukakuOf[stage.kukaku] = kukakuOf[stage.kukaku] or {}
				table.insert(kukakuOf[stage.kukaku], id)
			end
		end
		-- 書き間違いと、消した区画・地点の残りを見つける（書いた地点が無ければ、外したつもりの岩が残る）
		for kukaku, ids in Config.Rakuseki.Eizoku.Hazusu do
			if not kukakuOf[kukaku] then
				error(`区画 {kukaku} に出撃できるステージが無い`)
			end
			local chiten = chitenOf(kukaku)
			if not chiten then
				error(`区画 {kukaku} の落石地点を読めない（検査に足す）`)
			end
			local mita: { [string]: boolean } = {}
			for _, id in ids do
				kukanOf(chiten, id)
				if mita[id] then
					error(`区画 {kukaku} の {id} を 2 回書いている`)
				end
				mita[id] = true
			end
		end
		-- 伊賀1の区画を使うどのステージでも、R1〜R5 は 1 つずつなら残す（前の表 Chiten の Iga1 と同じ）
		local iga1 = iga1Chiten()
		expect(#kukakuOf.Iga1 >= 1).toBe(true)
		for _, stageId in kukakuOf.Iga1 do
			for _, id in { "R1", "R2", "R3", "R4", "R5" } do
				local kekka =
					Rakuseki.kimeru({ iwa(iga1, id, "Tekigun") }, true, Rakuseki.hazusuOf("Iga1"), tsunagariOf(stageId))
				if not kekka[1].nokosu then
					error(`{stageId} の {id} を残さない（{tostring(kekka[1].riyu)}）`)
				end
			end
		end
		-- 試験用ステージは R2 だけを残す（前の表 Chiten の Test と同じ。R1 は一本道）
		local shiken = testChiten()
		local nokosu = {}
		for _, item in shiken do
			local kekka = Rakuseki.kimeru(
				{ iwa(shiken, item.id, "Tekigun") },
				true,
				Rakuseki.hazusuOf("Test"),
				tsunagariOf("Test")
			)
			if kekka[1].nokosu then
				table.insert(nokosu, item.id)
			end
		end
		expect(nokosu).toEqual({ "R2" })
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

-- 試験用ステージの落石地点 id（R1 か R2）の岩の並びと、塞ぐ区間（RakusekiService と同じ向き）
local function shikenChiten(id: string): (Rakuseki.Narabi, Rakuseki.Kukan)
	local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
	for _, chiten in mejirushi.rakusekiChiten do
		if chiten.id == id then
			local a, b = mejirushi.kyoten[chiten.kyotenA], mejirushi.kyoten[chiten.kyotenB]
			return narabiOf(chiten.x, chiten.z, { x = a.x, z = a.z }, { x = b.x, z = b.z }),
				{ kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB }
		end
	end
	error(`試験用ステージに落石地点 {id} が無い`)
end

-- 試験用ステージの拠点とつながり（方針の判断に渡す形）。落石地点 chitenId に軍 userGun が岩を落としている。
-- つながりの通れない軍は HoshinService と同じく、兵站線で通れない軍（岩の区間は userGun の相手の軍）に、岩のある区間の両軍を
-- 足したもの（Rakuseki.tsukoFukaOf。#114 の PM判断 2026-10-24）。兵站線で通れない軍も heitansen に渡す（孤立・撤退の判断。
-- #114 の PM判断 2026-10-24 15:45）
local function hoshinShiken(
	chitenId: string,
	userGun: Gun.Gun
): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari }, { Butai.Tsunagari })
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local _, kukan = shikenChiten(chitenId)
	local kouka = Rakuseki.koukaOf(userGun)
	local iwaList: { Rakuseki.Iwa } =
		{ { chiten = chitenId, kukan = kukan, gun = kouka.heitansen, tomeru = kouka.tomeru } }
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
		local fusagu = Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey(kukan.kyotenA, kukan.kyotenB)
		local heitansen: { [Gun.Gun]: boolean } = if fusagu then { [kouka.heitansen] = true } else {}
		table.insert(tsunagariList, {
			kyotenA = item.kyotenA,
			kyotenB = item.kyotenB,
			blocked = Rakuseki.tsukoFukaOf({ kyotenA = item.kyotenA, kyotenB = item.kyotenB }, heitansen, iwaList),
			heitansen = heitansen,
			keiyuten = keiyuten,
		})
		table.insert(michi, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = keiyuten })
	end
	return kyotenList, tsunagariList, michi
end

-- HoshinService の判断（部隊の軍を止める岩を落とした区間と並びを渡す）と ButaiService の動き（進む一歩が岩を横切るか並びの中へ
-- 入るなら止める）をまねて、試験用ステージの落石地点 chitenId の岩のそばの部隊のデータを steps 回（0.5 秒ごと）動かす（#99 の
-- PM判断 2026-10-23 15:45）。岩は軍 userGun が落とし、岩が移動を止める軍（Rakuseki.koukaOf の tomeru。#114 の PM判断 2026-10-24
-- から両軍）の部隊を止める。sokuji は岩を落としたときにすぐ判断し直すか（HoshinService の rethinkIwa。false は、判断した直後に
-- 岩を落とされ、次の判断までは ButaiService が止めるだけ）。mikata に書いた拠点は味方軍の拠点にする。0.5 秒ごとの位置と、
-- 岩の手前で止めた回数と、判断の一覧を返す
local function simulate(
	chitenId: string,
	data: Butai.Butai,
	hoshin: Haichi.Hoshin,
	tanto: string,
	userGun: Gun.Gun,
	sokuji: boolean,
	steps: number,
	mikata: { string }?
): ({ Hoshin.Point }, number, { Hoshin.Decision })
	local narabi, kukan = shikenChiten(chitenId)
	local kyotenList, tsunagariList, michi = hoshinShiken(chitenId, userGun)
	local byId: { [string]: Hoshin.Kyoten } = {}
	for _, item in kyotenList do
		byId[item.id] = item
	end
	for _, id in mikata or {} do
		byId[id].gun = "Mikatagun"
	end
	-- 岩が部隊の軍の移動を止めるなら、岩を渡して進む一歩を止める（HoshinService・ButaiService と同じ）
	local tomeru = Rakuseki.tomeruKa(Rakuseki.koukaOf(userGun).tomeru, data.gun)
	local fusagi: { Rakuseki.Fusagi }? = if tomeru
		then {
			{
				chiten = chitenId,
				kyotenA = kukan.kyotenA,
				kyotenB = kukan.kyotenB,
				narabi = narabi,
				heitansen = Rakuseki.koukaOf(userGun).heitansen,
			},
		}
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

-- 試験用ステージの落石地点 chitenId の真ん中の線から区間の向きに v（kyotenA の側が -）の所で、拠点 kyoten から mokutekiKyoten へ
-- まっすぐ向かっている部隊のデータ
local function dataAt(chitenId: string, gun: Gun.Gun, v: number, kyoten: string, mokutekiKyoten: string): Butai.Butai
	local narabi = shikenChiten(chitenId)
	local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
	local goal = mejirushi.kyoten[mokutekiKyoten]
	local bx, bz = pointOf(narabi, 0, v)
	return {
		id = "Shiken",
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

-- 部隊のデータの道筋 track（最初の位置 start から）が、岩の並び narabi を一度も横切らず、並びの中へも入らないか
local function koenai(narabi: Rakuseki.Narabi, start: Hoshin.Point, track: { Hoshin.Point }): boolean
	local px, pz = start.x, start.z
	for _, point in track do
		if
			Rakuseki.yokogiru({ narabi }, px, pz, point.x, point.z, 0)
			or Rakuseki.narabiNoNaka(narabi, point.x, point.z, 0)
		then
			return false
		end
		px, pz = point.x, point.z
	end
	return true
end

test(
	"R1 の岩を越えた所で岩を落とされた敵軍の部隊のデータは、岩の向こうの最後にいた拠点（東）へ引き返さずに今いる側の中央へ向かい、"
		.. "岩を横切らない。下忍の個体が戻る位置もデータの側で並びの外（#99 の PM判断 2026-10-23 15:45。前は東へ並びを通り抜けた）",
	function()
		local narabi = testR1()
		local spread = Config.GeninKotai.Spread
		-- 東から中央へ向かい、岩を 12 越えた所（すぐ判断し直す・判断の間に落とされる、の両方）
		for _, sokuji in { true, false } do
			local data = dataAt("R1", "Tekigun", -12, "Higashi", "Chuo")
			local track, tomari, decisions = simulate("R1", data, "Boei", "Higashi", "Mikatagun", sokuji, 30)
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
		local before = dataAt("R1", "Tekigun", -12, "Higashi", "Chuo")
		local kyotenList, tsunagariList = hoshinShiken("R1", "Mikatagun")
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
			local data = dataAt("R1", "Tekigun", 15, "Higashi", "Chuo")
			local track, tomari, decisions = simulate("R1", data, "Boei", "Higashi", "Mikatagun", sokuji, 30)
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
	"R1 の岩の向こうにしか行き先が無い部隊は、岩を越えずに今いる側で待ち（経路なし）、判断し直し続ける。自軍が落とした岩なら"
		.. "孤立にせず、今いる側の東（敵軍の拠点）を攻略で目指す。どちらも岩を越えない（#99 の PM判断 2026-10-23 15:45、#114 の"
		.. "PM判断 2026-10-24・2026-10-24 15:45）",
	function()
		local narabi = testR1()
		-- 味方軍が中央を落とした後、中央から東へ向かい岩を越えた所で、R1 に岩を落とされた（敵軍の上忍が落とす）。今いる側の東は
		-- 敵軍の拠点で、東の先は中央への道だけ（兵站線が切れて孤立し、つなぎ直す拠点も無い）
		local data = dataAt("R1", "Mikatagun", 12, "Chuo", "Higashi")
		local track, tomari, decisions = simulate("R1", data, "Koryaku", "Nishi", "Tekigun", true, 24, { "Chuo" })
		expect(tomari).toBe(0)
		for _, decision in decisions do
			expect(decision.kind).toBe("Stay")
			expect(decision.riyu).toBe("KeiroNashi")
		end
		for _, point in track do
			expect(Rakuseki.gawaOf(narabi, point.x, point.z)).toBe(1)
		end
		-- プレイヤーが R1 に落とした岩（味方軍の兵站線は切れない）。中央へは戻れないが孤立ではないので、今いる側の東を攻める
		-- （前は孤立とみなし、つなぎ直す拠点も無いので待った）
		local jibun = dataAt("R1", "Mikatagun", 12, "Chuo", "Higashi")
		local jibunTrack, jibunTomari, jibunDecisions =
			simulate("R1", jibun, "Koryaku", "Nishi", "Mikatagun", true, 24, { "Chuo" })
		expect(jibunTomari).toBe(0)
		for _, decision in jibunDecisions do
			expect(decision.kind).toBe("Kyoten")
			expect(decision.kyoten).toBe("Higashi")
			expect(decision.riyu).toBe("Koryaku")
		end
		for _, point in jibunTrack do
			expect(Rakuseki.gawaOf(narabi, point.x, point.z)).toBe(1)
		end
	end
)

test(
	"落石を使った味方軍の部隊のデータも、R1 の岩を通り抜けずに岩の手前で止まり、今いる側から離れない（#114 の PM判断 2026-10-24。"
		.. "前は使った軍の部隊は岩を通り抜けて中央を攻めに行った）",
	function()
		local narabi = testR1()
		-- 敵軍の兵站線を切る R1 の岩の東から、味方軍の部隊が中央を攻めに向かう（東は味方軍が取った）。判断の間に落とされた
		local start = dataAt("R1", "Mikatagun", 15, "Higashi", "Chuo")
		local data = dataAt("R1", "Mikatagun", 15, "Higashi", "Chuo")
		local track, tomari, decisions = simulate("R1", data, "Koryaku", "Nishi", "Mikatagun", false, 24, { "Higashi" })
		-- 次の判断までは岩の手前で止まり、判断し直すと、岩の向こうの中央へは向かわない（東の先は中央への道だけ）
		expect(tomari > 0 and tomari < 4).toBe(true)
		for _, decision in decisions do
			expect(decision.kyoten == "Chuo").toBe(false)
		end
		expect(koenai(narabi, start.position, track)).toBe(true)
		for _, point in track do
			expect(Rakuseki.gawaOf(narabi, point.x, point.z)).toBe(1)
		end
	end
)

test(
	"R2（味方本陣と西の間）に落とした岩の手前の味方軍の部隊のデータは、中央が味方の拠点なら本陣と中央を回って西へ着き、"
		.. "中央が敵の拠点なら岩を越えずに本陣へ戻る（#114 の PM判断 2026-10-24「迂回路があれば道を迂回」「経路が無ければ到達不能の"
		.. "処理を使い、岩を横断する直線移動で代えない」）",
	function()
		local narabi = shikenChiten("R2")
		for _, sokuji in { true, false } do
			-- 本陣から西へまっすぐ向かい、岩の本陣の側 15 の所（まっすぐ西へ向かう線は岩を横切る）
			local start = dataAt("R2", "Mikatagun", -15, "MikataHonjin", "Nishi")
			expect(
				Rakuseki.yokogiru(
					{ narabi },
					start.position.x,
					start.position.z,
					(start.mokutekichi :: Butai.Point).x,
					(start.mokutekichi :: Butai.Point).z,
					0
				)
			).toBe(true)
			-- 迂回路がある（中央が味方の拠点）
			local data = dataAt("R2", "Mikatagun", -15, "MikataHonjin", "Nishi")
			local track, tomari, decisions = simulate("R2", data, "Boei", "Nishi", "Mikatagun", sokuji, 240, { "Chuo" })
			expect(koenai(narabi, start.position, track)).toBe(true)
			expect(decisions[#decisions].kyoten).toBe("Nishi")
			local tsuka: { [string]: boolean } = {}
			for _, decision in decisions do
				if decision.next then
					tsuka[decision.next] = true
				end
			end
			expect(tsuka.MikataHonjin).toBe(true)
			expect(tsuka.Chuo).toBe(true)
			expect(data.kyoten).toBe("Nishi")
			if sokuji then
				expect(tomari).toBe(0)
			else
				expect(tomari > 0 and tomari < 4).toBe(true)
			end
			-- 迂回路が無い（中央は敵軍の拠点で、その先へは進まない）
			local nai = dataAt("R2", "Mikatagun", -15, "MikataHonjin", "Nishi")
			local naiTrack, _, naiDecisions = simulate("R2", nai, "Boei", "Nishi", "Mikatagun", sokuji, 80)
			expect(koenai(narabi, start.position, naiTrack)).toBe(true)
			for _, decision in naiDecisions do
				expect(decision.kyoten).toBe("MikataHonjin")
			end
			expect(nai.kyoten).toBe("MikataHonjin")
		end
	end
)

-- 試験用ステージの落石地点 chitenId に軍 userGun が落とした岩の、方針の判断に渡す形（HoshinService が iwaListOf で渡すもの。
-- 兵站線を切る軍 heitansen を添える）
local function fusagiOf(chitenId: string, userGun: Gun.Gun): { Rakuseki.Fusagi }
	local narabi, kukan = shikenChiten(chitenId)
	return {
		{
			chiten = chitenId,
			kyotenA = kukan.kyotenA,
			kyotenB = kukan.kyotenB,
			narabi = narabi,
			heitansen = Rakuseki.koukaOf(userGun).heitansen,
		},
	}
end

-- つながりの一覧から兵站線で通れない軍（heitansen）を外した写し（#114 の PM判断 2026-10-24 15:45 の前の見方。孤立・撤退も
-- 両軍の岩で測る）
local function maeNoMikata(tsunagariList: { Hoshin.Tsunagari }): { Hoshin.Tsunagari }
	local result: { Hoshin.Tsunagari } = {}
	for _, item in tsunagariList do
		local copy = table.clone(item)
		copy.heitansen = nil
		table.insert(result, copy)
	end
	return result
end

test(
	"味方軍が R2 に落とした岩（自軍の落石）では、西の攻略の部隊は孤立とみなさず（再接続・戦力不足にならず）、通れる道の中央を"
		.. "攻略で目指す。敵軍が R2 に落とした岩では、兵站線が切れて孤立し、再接続か戦力不足になる（#114 の PM判断 2026-10-24 15:45"
		.. "「自軍の落石だけが理由なら兵站切断の士気低下・補充停止・孤立撤退を起こさず、移動は通れる道へ迂回」）",
	function()
		local function decideAt(userGun: Gun.Gun, heisu: number, mae: boolean?): Hoshin.Decision
			local kyotenList, tsunagariList = hoshinShiken("R2", userGun)
			for _, item in kyotenList do
				if item.id == "Chuo" then
					item.shubiHeisu = 20
				end
			end
			local nishi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
			return Hoshin.decide({
				id = "Mikata1",
				gun = "Mikatagun",
				position = { x = nishi.kyoten.Nishi.x, z = nishi.kyoten.Nishi.z },
				hoshin = "Koryaku",
				tanto = "Nishi",
				kyoten = "Nishi",
				atKyoten = true,
				heisu = heisu,
				iwa = fusagiOf("R2", userGun),
			}, kyotenList, if mae then maeNoMikata(tsunagariList) else tsunagariList, {})
		end
		-- 本陣へのつながり（兵站線で測る）。自軍の岩では西は本陣へつながったまま、敵軍の岩では切れる
		local jibunKyoten, jibunTsunagari = hoshinShiken("R2", "Mikatagun")
		expect((Hoshin.honjinConnected(jibunKyoten, jibunTsunagari, "Mikatagun") :: { [string]: boolean }).Nishi).toBe(
			true
		)
		local tekiKyoten, tekiTsunagari = hoshinShiken("R2", "Tekigun")
		expect((Hoshin.honjinConnected(tekiKyoten, tekiTsunagari, "Mikatagun") :: { [string]: boolean }).Nishi).toBe(
			nil
		)
		for _, heisu in { 30, 5 } do
			-- 自軍の岩: 兵数によらず、攻略で中央を目指す（守備 20 を比べない）。本陣へは岩を越えて戻らない
			local jibun = decideAt("Mikatagun", heisu)
			expect(jibun.kind).toBe("Kyoten")
			expect(jibun.kyoten).toBe("Chuo")
			expect(jibun.riyu).toBe("Koryaku")
			expect(jibun.tettai).toBe(nil)
		end
		-- 敵軍の岩: 孤立。兵数が足りれば中央をつなぎ直しに攻め（再接続）、足りなければ西で待つ（戦力不足）
		local saisetsuzoku = decideAt("Tekigun", 30)
		expect(saisetsuzoku.kyoten).toBe("Chuo")
		expect(saisetsuzoku.riyu).toBe("Saisetsuzoku")
		expect(decideAt("Tekigun", 5).riyu).toBe("Senryoku")
		-- 前の見方（孤立も両軍の岩で測る）では、自軍の岩でも孤立して再接続・戦力不足になっていた
		expect(decideAt("Mikatagun", 30, true).riyu).toBe("Saisetsuzoku")
		expect(decideAt("Mikatagun", 5, true).riyu).toBe("Senryoku")
	end
)

test(
	"中央から味方軍の東を攻める敵軍の攻略の部隊は、敵軍が自分で R1 に落とした岩では後方（中央）を失わず撤退しないで、通れる道の"
		.. "西を攻略で目指す。味方軍が R1 に落とした岩では、兵站線が切れて後方を失い、中央へ撤退する（#114 の PM判断 2026-10-24 15:45）",
	function()
		local function decideWith(userGun: Gun.Gun, mae: boolean?): Hoshin.Decision
			local kyotenList, tsunagariList = hoshinShiken("R1", userGun)
			if mae then
				tsunagariList = maeNoMikata(tsunagariList)
			end
			for _, item in kyotenList do
				if item.id == "Higashi" then
					item.gun = "Mikatagun"
				end
			end
			-- 中央から東へ向かい、岩の中央の側 12 の所
			local data = dataAt("R1", "Tekigun", -12, "Chuo", "Higashi")
			return Hoshin.decide({
				id = "Teki1",
				gun = "Tekigun",
				position = { x = data.position.x, z = data.position.z },
				hoshin = "Koryaku",
				tanto = "Chuo",
				kyoten = "Chuo",
				mokutekiKyoten = "Higashi",
				atKyoten = false,
				heisu = 30,
				iwa = fusagiOf("R1", userGun),
			}, kyotenList, tsunagariList, {})
		end
		local jibun = decideWith("Tekigun")
		expect(jibun.kind).toBe("Kyoten")
		expect(jibun.riyu).toBe("Koryaku")
		expect(jibun.kyoten).toBe("Nishi")
		expect(jibun.tettai).toBe(nil)
		local aite = decideWith("Mikatagun")
		expect(aite.riyu).toBe("Tettai")
		expect(aite.kyoten).toBe("Chuo")
		expect(aite.tettai).toBe(true)
		expect(aite.semesaki).toBe("Higashi")
		-- 前の見方（後方も両軍の岩で測る）では、自分で落とした岩でも後方を失って撤退していた
		expect(decideWith("Tekigun", true).riyu).toBe("Tettai")
	end
)

test(
	"西の将の増援の道筋は、味方軍が R2 に落とした岩でも敵軍が落とした岩でも本陣へたどれず出さない（岩の向こうに出さない）が、"
		.. "自軍の岩だけなら孤立でなく道が塞がれているだけ（zoenIwaDake）と分ける（#114 の PM判断 2026-10-24 15:45「通路がない時も"
		.. "補充を岩の向こうへ出して解決しない」）",
	function()
		local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
		for _, userGun in { "Mikatagun", "Tekigun" } :: { Gun.Gun } do
			local kyotenList, tsunagariList = hoshinShiken("R2", userGun)
			local sho: Hoshin.Butai = {
				id = "ShikenJonin3",
				gun = "Mikatagun",
				position = { x = mejirushi.kyoten.Nishi.x, z = mejirushi.kyoten.Nishi.z },
				hoshin = "Koryaku",
				tanto = "Nishi",
				kyoten = "Nishi",
				atKyoten = true,
				iwa = fusagiOf("R2", userGun),
			}
			expect(Hoshin.zoenMichi(sho, kyotenList, tsunagariList, 54)).toBe(nil)
			expect(Hoshin.zoenIwaDake(sho, kyotenList, tsunagariList)).toBe(userGun == "Mikatagun")
			-- 中央が味方軍の拠点なら、どちらの岩でも中央を回って本陣へ戻る道筋がある（迂回）
			for _, item in kyotenList do
				if item.id == "Chuo" then
					item.gun = "Mikatagun"
				end
			end
			local ukai = Hoshin.zoenMichi(sho, kyotenList, tsunagariList, 54) :: Hoshin.ZoenMichi
			expect(ukai.kyoten).toBe("MikataHonjin")
			local narabi = shikenChiten("R2")
			expect(Rakuseki.yokogiruMichi({ narabi }, sho.position.x, sho.position.z, ukai.points, 0, true)).toBe(false)
		end
	end
)

test(
	"落石の岩の効果は、兵站線を切るのは相手の軍だけで、移動を止めるのは両軍（#114 の PM判断 2026-10-24。物理・移動の遮断と兵站の"
		.. "効果の対象を分ける）",
	function()
		local mikata = Rakuseki.koukaOf("Mikatagun")
		expect(mikata.heitansen).toBe("Tekigun")
		expect(mikata.tomeru).toEqual({ "Mikatagun", "Tekigun" })
		local teki = Rakuseki.koukaOf("Tekigun")
		expect(teki.heitansen).toBe("Mikatagun")
		expect(teki.tomeru).toEqual({ "Mikatagun", "Tekigun" })
		-- 岩はどちらの軍もプレイヤーも止める
		for _, gun in Gun.list do
			expect(Rakuseki.tomeruKa(mikata.tomeru, gun)).toBe(true)
			expect(Rakuseki.tomeruKa(teki.tomeru, gun)).toBe(true)
		end
		expect(Rakuseki.tomeruKa(mikata.tomeru, nil)).toBe(true)
		expect(Rakuseki.tomeruKa({ "Tekigun" }, "Mikatagun")).toBe(false)
		-- 表は写しで、書き換えてもほかの岩に移らない
		table.clear(mikata.tomeru)
		expect(Rakuseki.koukaOf("Mikatagun").tomeru).toEqual({ "Mikatagun", "Tekigun" })
	end
)

test(
	"味方軍が R2 に落とした岩は、兵站線では敵軍だけが区間を通れず味方軍の西は孤立しないが、方針の道のりでは両軍とも区間を通れない"
		.. "（#114 の PM判断 2026-10-24。味方の兵站と士気は変えない）",
	function()
		local haichi = Haichi.get("Test") :: Haichi.Haichi
		local _, kukan = shikenChiten("R2")
		local kouka = Rakuseki.koukaOf("Mikatagun")
		local iwaList: { Rakuseki.Iwa } =
			{ { chiten = "R2", kukan = kukan, gun = kouka.heitansen, tomeru = kouka.tomeru } }
		local kyotenList: { Heitansen.Kyoten } = {}
		for _, item in haichi.kyoten do
			table.insert(kyotenList, { id = item.id, gun = item.gun, honjin = item.honjin })
		end
		-- 兵站線（HeitansenService.block が、兵站線を切る軍だけを区間に書く）
		local heitansen: { Heitansen.Tsunagari } = {}
		for _, item in haichi.tsunagari do
			local fusagu = Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey(kukan.kyotenA, kukan.kyotenB)
			table.insert(heitansen, {
				kyotenA = item.kyotenA,
				kyotenB = item.kyotenB,
				blocked = if fusagu then { [kouka.heitansen] = true } else nil,
			})
		end
		local result = Heitansen.compute(kyotenList, heitansen)
		expect(result.Mikatagun.connected.Nishi).toBe(true)
		expect(result.Mikatagun.isolated.Nishi).toBe(nil)
		-- 方針の道のりでは、岩のある区間は両軍とも通れない。向きは問わず、ほかの区間は兵站線のまま
		expect(Rakuseki.tsukoFukaOf(kukan, { Tekigun = true }, iwaList)).toEqual({ Mikatagun = true, Tekigun = true })
		expect(Rakuseki.tsukoFukaOf({ kyotenA = "Nishi", kyotenB = "MikataHonjin" }, nil, iwaList)).toEqual({
			Mikatagun = true,
			Tekigun = true,
		})
		expect(Rakuseki.tsukoFukaOf({ kyotenA = "Chuo", kyotenB = "Higashi" }, nil, iwaList)).toEqual({})
		-- 窓口の BlockTsunagari（岩の無い、兵站線だけの遮断）は兵站線のまま
		expect(Rakuseki.tsukoFukaOf({ kyotenA = "Chuo", kyotenB = "Higashi" }, { Tekigun = true }, iwaList)).toEqual({
			Tekigun = true,
		})
		-- 渡した兵站線の表は書き換えない
		local blocked = { Tekigun = true }
		Rakuseki.tsukoFukaOf(kukan, blocked, iwaList)
		expect(blocked).toEqual({ Tekigun = true })
		-- 敵軍の上忍が R2 に落とせば、味方軍の西が孤立する（相手の軍の兵站線を切る、今までの効果）
		for _, item in heitansen do
			if item.blocked then
				item.blocked = { [Rakuseki.koukaOf("Tekigun").heitansen] = true }
			end
		end
		expect(Heitansen.compute(kyotenList, heitansen).Mikatagun.isolated.Nishi).toBe(true)
	end
)

-- 自軍の岩だけで本陣から隔てられた拠点の現地補充（#114 の PM判断 2026-10-24 17:45「自軍の岩の先でも、拠点に元から備わる守備兵の
-- 現地補充は継続してよい。岩を越えて移動する増援とは分ける」）

-- 試験用ステージの兵站線の拠点とつながり（HeitansenService の形）。軍 userGun が落石地点 chitenId に岩を落としていれば、塞ぐ区間に
-- 兵站線を切る軍（userGun の相手の軍。Rakuseki.koukaOf）だけを書く（RakusekiService が HeitansenService.block に渡す）。
-- userGun を省くと岩が無い
local function heitansenShiken(chitenId: string, userGun: Gun.Gun?): ({ Heitansen.Kyoten }, { Heitansen.Tsunagari })
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local _, kukan = shikenChiten(chitenId)
	local kyotenList: { Heitansen.Kyoten } = {}
	for _, item in haichi.kyoten do
		table.insert(kyotenList, { id = item.id, gun = item.gun, honjin = item.honjin })
	end
	local tsunagariList: { Heitansen.Tsunagari } = {}
	for _, item in haichi.tsunagari do
		local fusagu = Haichi.pairKey(item.kyotenA, item.kyotenB) == Haichi.pairKey(kukan.kyotenA, kukan.kyotenB)
		table.insert(tsunagariList, {
			kyotenA = item.kyotenA,
			kyotenB = item.kyotenB,
			blocked = if fusagu and userGun then { [Rakuseki.koukaOf(userGun).heitansen] = true } else nil,
		})
	end
	return kyotenList, tsunagariList
end

test(
	"自軍が R2 に落とした岩だけで本陣から隔てられた西は孤立せず、拠点兵が目標を下回れば岩の無いときと同じ秒で、同じ不足分を"
		.. "同じ守備の軍団の予備兵から足す（帳簿の上で移すだけで総兵力は増えず、目標に戻れば続けて足さない）。予備兵が尽きれば"
		.. "岩の無いときと同じく足せない。敵軍が R2 に落とした岩では孤立するが、補充は岩の無いときと同じ（#114 の PM判断"
		.. " 2026-10-24 17:45「自軍岩のみでは孤立せず、現地補充と岩越し通行禁止が両立」。本人 2026-11-29「孤立のデメリットは"
		.. "弱体化のみ」「味方拠点も同じにして」）",
	function()
		local dt = Config.Kyoten.TickInterval
		local machiMax = Config.Kyoten.HojuMachi
		-- KyotenService が西に作る守備の部隊 Shubi<拠点 ID>（防衛の部隊の無い西の守備の軍団と同じ名前）
		local shubi = `{Gundan.SHUBI_PREFIX}Nishi`
		-- KyotenService.tick と同じく TickInterval ごとに、所属の拠点兵が shozoku の西の補充の待ちを進め、補充するまでの秒を返す。
		-- 孤立は待ちの入力に無い。5 秒たっても補充しなければ nil
		local function machiOf(shozoku: number): number?
			local machi, t = 0, 0
			while t < 5 do
				t += dt
				local due, nextMachi = HojuTempo.stepTick(machi, 0, dt, shozoku, false, "A", machiMax, false)
				machi = nextMachi
				if due then
					return t
				end
			end
			return nil
		end
		local function bamen(userGun: Gun.Gun?): { [string]: any }
			local state = Gundan.forStage("Test") :: Gundan.State
			local moto = Gundan.hojuMotoOf(state, "Nishi", "Mikatagun") :: Gundan.Gundan
			-- 開始時（岩は無い）は、西に所属の拠点兵がいないので、拠点の中心に守備の部隊を作る
			local kaishi = machiOf(0)
			local tsukutta = Gundan.addButai(state, moto.id, shubi, Kyoten.hojuHeisu(0, false))
			-- 岩を落とした後に、守備が 3 欠けた
			local kyotenList, tsunagariList = heitansenShiken("R2", userGun)
			local koritsu = Heitansen.compute(kyotenList, tsunagariList).Mikatagun.isolated.Nishi == true
			Gundan.sonmo(state, shubi, 3)
			local sohei = Gundan.soheiryokuOf(state, "Mikatagun")
			local zan = Gundan.zanheiryokuOf(moto)
			local yobihei = moto.yobihei
			local shozoku = moto.heisu[shubi]
			local want = Kyoten.hojuHeisu(shozoku, false)
			local byo = machiOf(shozoku)
			local result: { [string]: any } = {
				kaishi = kaishi,
				tsukutta = tsukutta,
				koritsu = koritsu,
				-- 窓口の DumpKyoten の hojuFuno（KyotenService.hojuFunoOf と同じ。孤立は理由にならない）
				funo = Kyoten.hojuFunoOf(moto.yobihei),
				want = want,
				byo = byo,
				tashita = if byo then Gundan.hoju(state, shubi, want) else 0,
			}
			result.shubi = moto.heisu[shubi]
			result.yobiheiHeri = yobihei - moto.yobihei
			result.soheiSa = Gundan.soheiryokuOf(state, "Mikatagun") - sohei
			result.zanSa = Gundan.zanheiryokuOf(moto) - zan
			-- 目標に戻ったら、下回るまで続けて足さない
			result.tsuzuke = machiOf(moto.heisu[shubi])
			-- 予備兵が残り 2 で守備が 5 欠けたら、ある分だけ足し、尽きたら足せない（無制限に足さない）
			Gundan.sonmoYobihei(state, moto.id, moto.yobihei - 2)
			Gundan.sonmo(state, shubi, 5)
			local want2 = Kyoten.hojuHeisu(moto.heisu[shubi], false)
			result.tsukiByo = machiOf(moto.heisu[shubi])
			result.tsuki = if result.tsukiByo then Gundan.hoju(state, shubi, want2) else 0
			result.tsukiAto = moto.heisu[shubi]
			result.tsukiFuno = Kyoten.hojuFunoOf(moto.yobihei)
			return result
		end

		local nashi = bamen(nil)
		expect(nashi.koritsu).toBe(false)
		expect(nashi.funo).toBe(nil)
		expect(nashi.kaishi <= machiMax + dt + 1e-9).toBe(true)
		expect(nashi.tsukutta).toBe(Config.Kyoten.ShubiMokuhyo)
		expect(nashi.want).toBe(3)
		expect(nashi.byo).toBeNear(nashi.kaishi)
		expect(nashi.tashita).toBe(3)
		expect(nashi.shubi).toBe(Config.Kyoten.ShubiMokuhyo)
		expect(nashi.yobiheiHeri).toBe(3)
		-- 予備兵から現在兵へ移すだけで、軍団の残兵力も軍の総兵力も増えない
		expect(nashi.zanSa).toBe(0)
		expect(nashi.soheiSa).toBe(0)
		expect(nashi.tsuzuke).toBe(nil)
		expect(nashi.tsuki).toBe(2)
		expect(nashi.tsukiAto).toBe(Config.Kyoten.ShubiMokuhyo - 3)
		expect(nashi.tsukiFuno).toBe("Yobihei")

		-- 自軍の岩だけなら、秒も兵数も予備兵の減りも岩の無いときと同じ
		expect(bamen("Mikatagun")).toEqual(nashi)

		-- 敵軍の岩は兵站線を切るので孤立するが、補充は岩の無いときと同じ（孤立で変わるのは弱体だけ）
		local tekigun = bamen("Tekigun")
		expect(tekigun.koritsu).toBe(true)
		tekigun.koritsu = false
		expect(tekigun).toEqual(nashi)
	end
)

-- 区画の拠点の範囲（中心と大きさ。拠点の目印は向きを持たない）と落石地点（位置と塞ぐ区間）。試験用ステージは構成の目印、
-- 伊賀1は仮版の道具の KYOTEN と RAKUSEKI の表から読む
type ChizuKyoten = { x: number, z: number, sizeX: number, sizeZ: number }
type ChizuChiten = { id: string, kyotenA: string, kyotenB: string, x: number, z: number }

local function chizuOf(kukaku: string): ({ [string]: ChizuKyoten }, { ChizuChiten })
	local kyoten: { [string]: ChizuKyoten } = {}
	local chiten: { ChizuChiten } = {}
	if kukaku == "Test" then
		local mejirushi = (Haichi.get("Test") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi
		for id, item in mejirushi.kyoten do
			kyoten[id] = { x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ }
		end
		for _, item in mejirushi.rakusekiChiten do
			table.insert(
				chiten,
				{ id = item.id, kyotenA = item.kyotenA, kyotenB = item.kyotenB, x = item.x, z = item.z }
			)
		end
		return kyoten, chiten
	end
	local source = testkit.readFile(IGA1_KARI) :: string
	local function hyoOf(head: string): string
		local start = string.find(source, head, 1, true) :: number
		local stop = string.find(source, "\n}", start, true) :: number
		return string.sub(source, start, stop)
	end
	for id, x, z, size in
		string.gmatch(
			hyoOf("local KYOTEN: { Kyoten } = {"),
			'{ id = "([%w_]+)", gun = "[%w_]+", honjin = %a+, x = (%-?%d+), z = (%-?%d+), size = (%d+) }'
		)
	do
		local s = tonumber(size) :: number
		kyoten[id] = { x = tonumber(x) :: number, z = tonumber(z) :: number, sizeX = s, sizeZ = s }
	end
	for id, a, b, x, z in
		string.gmatch(
			hyoOf("local RAKUSEKI = {"),
			'{ id = "([%w_]+)", a = "([%w_]+)", b = "([%w_]+)", x = (%-?%d+), z = (%-?%d+) }'
		)
	do
		table.insert(
			chiten,
			{ id = id, kyotenA = a, kyotenB = b, x = tonumber(x) :: number, z = tonumber(z) :: number }
		)
	end
	return kyoten, chiten
end

test(
	"補充で守備の部隊を作る拠点の中心と、その周り（WideSpread まで）に下忍の個体を出す・戻す位置は、どの落石地点の岩も横切らず、"
		.. "岩の外へ寄せられもしない。区間の両端の拠点は範囲ごと岩のそれぞれの側にあり（守備は岩の向こうの本陣の側に出ない）、"
		.. "拠点の範囲の中から岩までは交戦を始める距離より遠い（範囲の中の守備と岩越しの部隊は交戦の組にならない。試験用ステージと"
		.. "伊賀1。#114 の PM判断 2026-10-24 17:45「自軍岩のみでは孤立せず、現地補充と岩越し通行禁止が両立」）",
	function()
		local genin = Config.GeninKotai
		local distance = Config.Kosen.StartDistance
		local mondai: { string } = {}
		for _, kukaku in { "Test", "Iga1" } do
			local kyotenOf, chitenList = chizuOf(kukaku)
			-- 読んだ表が配置の構成と食い違っていない（道具の表の形が変わったら、ここで気づく）
			local haichi = Haichi.get(kukaku) :: Haichi.Haichi
			for _, item in haichi.kyoten do
				if not kyotenOf[item.id] then
					table.insert(mondai, `{kukaku} の拠点 {item.id} の範囲を読めない`)
				end
			end
			local ids = {}
			for _, chiten in chitenList do
				table.insert(ids, chiten.id)
			end
			if #ids ~= (if kukaku == "Test" then 2 else 5) then
				table.insert(mondai, `{kukaku} の落石地点を読めない（{table.concat(ids, "・")}）`)
			end
			for _, chiten in chitenList do
				local a, b = kyotenOf[chiten.kyotenA], kyotenOf[chiten.kyotenB]
				local narabi = narabiOf(chiten.x, chiten.z, { x = a.x, z = a.z }, { x = b.x, z = b.z })
				for id, kyoten in kyotenOf do
					local where = `{kukaku} の {chiten.id} と {id}`
					-- 範囲の中（守備の部隊がとどまる所）は、岩の並びの四角から交戦を始める距離より遠い（範囲の中の部隊と岩越しの部隊を
					-- 結ぶ線分は岩を通るので、その長さも交戦を始める距離より長い）
					for i = 0, 10 do
						for j = 0, 10 do
							local x = kyoten.x + kyoten.sizeX * (i / 10 - 0.5)
							local z = kyoten.z + kyoten.sizeZ * (j / 10 - 0.5)
							if Rakuseki.narabiNoNaka(narabi, x, z, distance) then
								table.insert(
									mondai,
									`{where}: 範囲の ({x}, {z}) が岩の並びから {distance} の内`
								)
							end
						end
					end
					-- 中心（補充で守備の部隊を作る所）の周りに出す位置は、岩を横切らず（GeninKotaiService の yokogiru）、岩の外へ
					-- 寄せられず（sotoOf）、戻る位置の中心も寄せない（modoriOf）
					local _, _, modori = Rakuseki.modoriOf({ narabi }, kyoten.x, kyoten.z, YOYU, genin.Spread)
					if modori then
						table.insert(mondai, `{where}: 中心の戻る位置を岩の外へ寄せる`)
					end
					for _, reach in { genin.Spread, genin.WideSpread } do
						for step = 0, 345, 15 do
							local angle = math.rad(step)
							local px, pz = kyoten.x + math.cos(angle) * reach, kyoten.z + math.sin(angle) * reach
							if Rakuseki.yokogiru({ narabi }, kyoten.x, kyoten.z, px, pz, YOYU) then
								table.insert(mondai, `{where}: 中心から {reach} の {step} 度が岩の向こう`)
							end
							local _, _, yoseta = Rakuseki.sotoOf({ narabi }, px, pz, YOYU, kyoten.x, kyoten.z)
							if yoseta then
								table.insert(
									mondai,
									`{where}: 中心から {reach} の {step} 度を岩の外へ寄せる`
								)
							end
						end
					end
				end
				-- 区間の両端の拠点は、範囲ごと岩のそれぞれの側（kyotenA の側は -1、kyotenB の側は 1）
				for _, item in { { id = chiten.kyotenA, gawa = -1 }, { id = chiten.kyotenB, gawa = 1 } } do
					local kyoten = kyotenOf[item.id]
					for _, corner in { { 0, 0 }, { -0.5, -0.5 }, { -0.5, 0.5 }, { 0.5, -0.5 }, { 0.5, 0.5 } } do
						local x, z = kyoten.x + kyoten.sizeX * corner[1], kyoten.z + kyoten.sizeZ * corner[2]
						if Rakuseki.gawaOf(narabi, x, z) ~= item.gawa then
							table.insert(
								mondai,
								`{kukaku} の {chiten.id}: {item.id} の ({x}, {z}) が岩の反対の側`
							)
						end
					end
				end
			end
		end
		expect(mondai).toEqual({})
	end
)

test(
	"交戦を始められる距離の敵味方の部隊のうち、間を岩の並びが隔てる組だけを離れているとみなす（#114 の PM判断 2026-10-24。"
		.. "岩の両側の手前で止まった部隊が、岩越しに交戦を始めない）",
	function()
		local narabi = shikenChiten("R2")
		local distance = Config.Kosen.StartDistance
		local function unit(id: string, gun: Gun.Gun, u: number, v: number)
			local x, z = pointOf(narabi, u, v)
			return { id = id, gun = gun, position = { x = x, z = z } }
		end
		-- 岩の両側の手前（並びの縁から 1）で止まった敵味方の部隊、同じ側の敵味方、岩の端の外の敵味方、遠い敵
		local units = {
			unit("Mikata", "Mikatagun", 0, -(HV + 1)),
			unit("Teki", "Tekigun", 2, HV + 1),
			unit("TekiOnaji", "Tekigun", 4, -(HV + 6)),
			unit("MikataHashi", "Mikatagun", HU + 6, -10),
			unit("TekiHashi", "Tekigun", HU + 6, 10),
			unit("TekiTooi", "Tekigun", 0, HV + 40),
		}
		local apart = Rakuseki.hedateOf(units, { narabi }, distance)
		local function hanare(a: string, b: string): boolean
			return (apart[a] ~= nil and apart[a][b] == true) or (apart[b] ~= nil and apart[b][a] == true)
		end
		expect(hanare("Mikata", "Teki")).toBe(true)
		expect(hanare("Mikata", "TekiOnaji")).toBe(false)
		expect(hanare("MikataHashi", "TekiHashi")).toBe(false)
		-- 交戦の距離の外の組と、同じ軍の組は入れない
		expect(hanare("Mikata", "TekiTooi")).toBe(false)
		expect(hanare("Mikata", "MikataHashi")).toBe(false)
		-- Kosen.match に渡すと、岩越しの組は交戦を始めず、同じ側の敵と組む
		local match = Kosen.match(units, {}, distance, apart)
		for _, pair in match.pairs do
			local ids = { pair.a, pair.b }
			table.sort(ids)
			expect(table.concat(ids, "-") == "Mikata-Teki").toBe(false)
		end
		-- 岩が無ければ空
		expect(next(Rakuseki.hedateOf(units, {}, distance))).toBe(nil)
	end
)

test(
	"交戦中の組の間に R2 の岩が来たら、その組だけを解いて、岩越しの組は損害を与え合わず、同じ側の組は交戦を続ける。解いた組は"
		.. "交戦の距離の内でも始め直さない（#114 の PM判断 2026-10-24 15:45「岩を挟んだまま相互ダメージを継続しないよう交戦を解消し、"
		.. "通常の再探索へ戻す」）",
	function()
		local narabi = shikenChiten("R2")
		local function at(u: number, v: number): { x: number, z: number }
			local x, z = pointOf(narabi, u, v)
			return { x = x, z = z }
		end
		-- 岩の本陣の側の味方の部隊 Mikata と、向こう側で交戦していた敵の部隊 Teki、同じ側で Mikata と交戦する TekiOnaji、
		-- 岩から離れた所の組 MikataTooi・TekiTooi
		local positions: { [string]: { x: number, z: number } } = {
			Mikata = at(0, -(HV + 4)),
			Teki = at(2, HV + 4),
			TekiOnaji = at(6, -(HV + 9)),
			MikataTooi = at(0, -(HV + 60)),
			TekiTooi = at(4, -(HV + 70)),
		}
		local state = KosenKumi.new()
		KosenKumi.begin(state, "Mikata", 30, "Teki", 30, 0)
		KosenKumi.begin(state, "Mikata", 30, "TekiOnaji", 30, 0)
		KosenKumi.begin(state, "MikataTooi", 20, "TekiTooi", 20, 0)
		-- 岩が無ければ解かない
		expect(#Rakuseki.hedateKumiOf(state.kumi, positions, {})).toBe(0)
		-- 岩を落とすと、岩越しの組だけ
		local hedate = Rakuseki.hedateKumiOf(state.kumi, positions, { narabi })
		expect(hedate).toEqual({ { a = "Mikata", b = "Teki", saegiri = "Iwa" } })
		for _, item in hedate do
			expect(KosenKumi.unlink(state, item.a, item.b)).toBe(true)
		end
		expect(KosenKumi.aiteListOf(state, "Mikata")).toEqual({ "TekiOnaji" })
		expect(KosenKumi.isKosen(state, "Teki")).toBe(false)
		expect(KosenKumi.isKosen(state, "TekiTooi")).toBe(true)
		-- 次の間隔の交戦の計算に Teki は入らず、Mikata は TekiOnaji からだけ損害を受ける
		local heisu: { [string]: number } = { Mikata = 30, Teki = 30, TekiOnaji = 30, MikataTooi = 20, TekiTooi = 20 }
		local sides: { [string]: Kosen.Side } = {}
		local kotai: { [string]: Kotaisen.Kotai } = {}
		local kumi: { Kosen.Pair } = {}
		for _, item in state.kumi do
			for _, id in { item.a, item.b } do
				sides[id] = { heisu = heisu[id], fraction = (state.sento[id] :: KosenKumi.Sento).fraction, shiki = 50 }
				kotai[id] = { deteiru = 0, kirikomi = 0 }
			end
			table.insert(kumi, { a = item.a, b = item.b })
		end
		local result = Kotaisen.senjoStep(sides, kotai, kumi, 5)
		expect(result.Teki).toBe(nil)
		local onlyOnaji = Kotaisen.senjoStep(
			{ Mikata = sides.Mikata, TekiOnaji = sides.TekiOnaji },
			{ Mikata = kotai.Mikata, TekiOnaji = kotai.TekiOnaji },
			{ { a = "Mikata", b = "TekiOnaji" } },
			5
		)
		expect(result.Mikata.loss).toBe(onlyOnaji.Mikata.loss)
		-- 解いた組は、交戦の距離の内でも岩越しには始め直さない（ButaiService の matchAll と同じく hedateOf を apart にする）
		local units: { Kosen.Unit } = {}
		local engaged: { [string]: boolean } = {}
		for _, id in { "Mikata", "Teki", "TekiOnaji" } do
			table.insert(units, {
				id = id,
				gun = if string.sub(id, 1, 4) == "Teki" then "Tekigun" else "Mikatagun",
				position = positions[id],
			})
			engaged[id] = KosenKumi.isKosen(state, id) or nil
		end
		local function dx(a: string, b: string): number
			local pa, pb = positions[a], positions[b]
			return math.sqrt((pa.x - pb.x) ^ 2 + (pa.z - pb.z) ^ 2)
		end
		expect(dx("Mikata", "Teki") <= Config.Kosen.StartDistance).toBe(true)
		local match = Kosen.match(
			units,
			engaged,
			Config.Kosen.StartDistance,
			Rakuseki.hedateOf(units, { narabi }, Config.Kosen.StartDistance)
		)
		for _, pair in match.pairs do
			local ids = { pair.a, pair.b }
			table.sort(ids)
			expect(table.concat(ids, "-") == "Mikata-Teki").toBe(false)
		end
		-- 単騎の上忍の戦う相手も、岩越しの相手（近くても）は選ばず、同じ側の相手を選ぶ（Tanki.aiteOf）。岩越しの相手しか
		-- いなければ戦わない
		local sho = at(1, -(HV + 3))
		local candidates: { Tanki.Aite } = {
			{ kind = "Butai", id = "Teki", position = positions.Teki },
			{ kind = "Jonin", id = "TekiSho", position = at(-1, HV + 3) },
			{ kind = "Butai", id = "TekiOnaji2", position = at(0, -(HV + 28)) },
		}
		expect((Tanki.aiteOf(sho, candidates, Config.Kosen.StartDistance) :: Tanki.Aite).id).toBe("TekiSho")
		expect((Tanki.aiteOf(sho, candidates, Config.Kosen.StartDistance, { narabi }) :: Tanki.Aite).id).toBe(
			"TekiOnaji2"
		)
		expect(Tanki.aiteOf(sho, { candidates[1], candidates[2] }, Config.Kosen.StartDistance, { narabi })).toBe(nil)
	end
)

-- 試験用ステージに道の障壁を置いたときの通れる範囲（MichiShohekiService が出撃したときに区画の目印から作る入力と同じ。目印の位置は
-- 構成の shikenMejirushi）と、壁を見通す関数（MichiShohekiService.mitooshi と同じく、範囲の中の2点の間を segmentClear で見る）
local function shikenKabe(): (MichiShoheki.TsukoHani, Rakuseki.Mitooshi)
	local haichi = Haichi.get("Test") :: Haichi.Haichi
	local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
	local kyoten: { MichiShoheki.NyuryokuKyoten } = {}
	for _, item in haichi.kyoten do
		local ichi = mejirushi.kyoten[item.id]
		table.insert(kyoten, { id = item.id, x = ichi.x, z = ichi.z, sizeX = ichi.sizeX, sizeZ = ichi.sizeZ })
	end
	local tsunagari: { MichiShoheki.NyuryokuTsunagari } = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten })
	end
	local shutsugeki: { MichiShoheki.NyuryokuChiten } = {}
	for index, item in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = item.x, z = item.z })
	end
	local taihi: { MichiShoheki.NyuryokuChiten } = {}
	for _, item in mejirushi.taihiChiten or {} do
		table.insert(taihi, { id = item.id, x = item.x, z = item.z })
	end
	local rakuseki: { MichiShoheki.NyuryokuRakuseki } = {}
	for _, item in mejirushi.rakusekiChiten do
		table.insert(rakuseki, { id = item.id, kyotenA = item.kyotenA, kyotenB = item.kyotenB, x = item.x, z = item.z })
	end
	local hani = MichiShoheki.build({
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
	})
	expect(#hani.mondai).toBe(0)
	return hani,
		function(ax: number, az: number, bx: number, bz: number): boolean
			return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
		end
end

test(
	"道の障壁を置いている間は、壁（中央の拠点の北の門の脇の柵）を挟んだ敵味方の部隊を、交戦の距離の内でも離れているとみなし、"
		.. "同じ道の敵と組む。障壁を外せば今までどおり一番近い敵と交戦し、角をかすめるだけ（外を通る長さが 0.01 以下）の線は"
		.. "隔てない（両軍。#114 の PM判断 2026-10-28 朝「軍団同士も壁越しに新規交戦・ダメージが成立しない方向で整合」「通行可能な"
		.. "接線まで塞がない」。ButaiService の matchAll と同じく hedateOf を Kosen.match の apart にし、startKosen と同じく"
		.. " saegiriOf で見る）",
	function()
		local hani, kabe = shikenKabe()
		local distance = Config.Kosen.StartDistance
		-- 中央の拠点（80 × 80。柵は縁から 2 の z = 42）の北の門（味方本陣へ上る幅 40 の道。x -20〜20）の東の脇の柵の角 (20, 42)。
		-- 道の上の Michi (12, 48) と、拠点の中の北東の Naka (32, 36) は 23.3 で、間を柵が隔てる。Onaji は同じ道の上で
		-- Michi から 27.2
		local michi, naka, onaji = { x = 12, z = 48 }, { x = 32, z = 36 }, { x = -4, z = 70 }
		for _, point in { michi, naka, onaji } do
			expect(MichiShoheki.contains(hani, point.x, point.z, 0)).toBe(true)
		end
		expect(Rakuseki.saegiriOf({}, kabe, michi.x, michi.z, naka.x, naka.z)).toBe("Kabe")
		expect(Rakuseki.saegiriOf({}, kabe, michi.x, michi.z, onaji.x, onaji.z)).toBe(nil)
		local function hanare(apart: { [string]: { [string]: boolean } }, a: string, b: string): boolean
			return (apart[a] ~= nil and apart[a][b] == true) or (apart[b] ~= nil and apart[b][a] == true)
		end
		for _, gun in Gun.list do
			local aite = Gun.opponentOf(gun)
			local units: { Kosen.Unit } = {
				{ id = "Michi", gun = gun, position = michi },
				{ id = "Naka", gun = aite, position = naka },
				{ id = "Onaji", gun = aite, position = onaji },
			}
			-- 障壁を置いている間: 壁越しの組だけを離れているとみなし、近い Naka でなく同じ道の Onaji と組む
			local apart = Rakuseki.hedateOf(units, {}, distance, kabe)
			expect(hanare(apart, "Michi", "Naka")).toBe(true)
			expect(hanare(apart, "Michi", "Onaji")).toBe(false)
			expect(Kosen.match(units, {}, distance, apart).pairs).toEqual({ { a = "Michi", b = "Onaji" } })
			-- 伏兵の奇襲・追撃の startKosen と同じ見方で、壁越しの組は始めない（岩の並びと合わせても同じ）
			expect(Rakuseki.saegiriOf({ testR1() }, kabe, naka.x, naka.z, michi.x, michi.z)).toBe("Kabe")
			-- 障壁を外せば（見通す関数が無い）、距離だけで決め、一番近い Naka と交戦し、Onaji も加わる（#89）
			expect(next(Rakuseki.hedateOf(units, {}, distance, nil))).toBe(nil)
			expect(Kosen.match(units, {}, distance, Rakuseki.hedateOf(units, {}, distance, nil)).pairs).toEqual({
				{ a = "Michi", b = "Naka" },
				{ a = "Michi", b = "Onaji" },
			})
			-- 角をかすめるだけの線: (20 + d, 42 + d) を通る向き (1, -1) の線は、柵の外（x > 20 かつ z > 42）を 2√2 d だけ通る。
			-- d 0.003（0.0085）は隔てず、d 0.004（0.0113）は隔てる
			for _, item in { { d = 0.003, hanareru = false }, { d = 0.004, hanareru = true } } do
				local d = item.d
				local kado: { Kosen.Unit } = {
					{ id = "Michi", gun = gun, position = { x = 12 + d, z = 50 + d } },
					{ id = "Naka", gun = aite, position = { x = 28 + d, z = 34 + d } },
				}
				expect(hanare(Rakuseki.hedateOf(kado, {}, distance, kabe), "Michi", "Naka")).toBe(item.hanareru)
				expect(#Kosen.match(kado, {}, distance, Rakuseki.hedateOf(kado, {}, distance, kabe)).pairs).toBe(
					if item.hanareru then 0 else 1
				)
			end
		end
		-- 西の脇の柵の角 (-20, 42) も同じ
		local nishi: { Kosen.Unit } = {
			{ id = "Michi", gun = "Tekigun", position = { x = -12, z = 48 } },
			{ id = "Naka", gun = "Mikatagun", position = { x = -32, z = 36 } },
		}
		expect(hanare(Rakuseki.hedateOf(nishi, {}, distance, kabe), "Michi", "Naka")).toBe(true)
		-- 岩も壁も無ければ空
		expect(next(Rakuseki.hedateOf(nishi, {}, distance))).toBe(nil)
	end
)

test(
	"道の障壁を置いたら、交戦中の組のうち間を壁が隔てる組だけを Kabe で解き、壁越しの組は損害を与え合わず、同じ道の組と R2 の岩を"
		.. "挟む組（Iwa。岩と狭めの岩の両方が隔てる組も Iwa）は分けて数える。障壁を外した後は解かない（両軍。#114 の PM判断 2026-10-28 朝"
		.. "「遮蔽ありでは壁越しダメージなし、開通後は通常交戦可」。ButaiService の hanasu と同じく hedateKumiOf の組を KosenKumi.unlink で外す）",
	function()
		local hani, kabe = shikenKabe()
		local narabi = shikenChiten("R2")
		local function at(u: number, v: number): { x: number, z: number }
			local x, z = pointOf(narabi, u, v)
			return { x = x, z = z }
		end
		for _, gun in Gun.list do
			local aite = Gun.opponentOf(gun)
			-- 中央の北の門の脇の柵を挟む Michi・Naka と、同じ道の Onaji。R2 の真ん中の岩を挟む IwaA・IwaB（間の道は狭めの岩の間を
			-- 通るので壁は隔てない）と、並びの端の近く（u 15）で岩と狭めの岩の両方を挟む RyohoA・RyohoB
			local positions: { [string]: { x: number, z: number } } = {
				Michi = { x = 12, z = 48 },
				Naka = { x = 32, z = 36 },
				Onaji = { x = -4, z = 70 },
				IwaA = at(0, -(HV + 4)),
				IwaB = at(2, HV + 4),
				RyohoA = at(15, -(HV + 4)),
				RyohoB = at(15, HV + 4),
			}
			for _, point in positions do
				expect(MichiShoheki.contains(hani, point.x, point.z, 0)).toBe(true)
			end
			expect(kabe(positions.IwaA.x, positions.IwaA.z, positions.IwaB.x, positions.IwaB.z)).toBe(true)
			expect(kabe(positions.RyohoA.x, positions.RyohoA.z, positions.RyohoB.x, positions.RyohoB.z)).toBe(false)
			local state = KosenKumi.new()
			KosenKumi.begin(state, "Michi", 30, "Naka", 30, 0)
			KosenKumi.begin(state, "Michi", 30, "Onaji", 30, 0)
			KosenKumi.begin(state, "IwaA", 20, "IwaB", 20, 0)
			KosenKumi.begin(state, "RyohoA", 20, "RyohoB", 20, 0)
			-- 障壁を置いていない（岩も無い）間は解かない
			expect(#Rakuseki.hedateKumiOf(state.kumi, positions, {}, nil)).toBe(0)
			-- 障壁だけを置くと、壁だけが隔てる組と、狭めの岩を挟む組を Kabe で
			expect(Rakuseki.hedateKumiOf(state.kumi, positions, {}, kabe)).toEqual({
				{ a = "Michi", b = "Naka", saegiri = "Kabe" },
				{ a = "RyohoA", b = "RyohoB", saegiri = "Kabe" },
			})
			-- R2 に岩もあれば、岩を挟む組は Iwa（両方なら Iwa）
			local hedate = Rakuseki.hedateKumiOf(state.kumi, positions, { narabi }, kabe)
			expect(hedate).toEqual({
				{ a = "Michi", b = "Naka", saegiri = "Kabe" },
				{ a = "IwaA", b = "IwaB", saegiri = "Iwa" },
				{ a = "RyohoA", b = "RyohoB", saegiri = "Iwa" },
			})
			for _, item in hedate do
				expect(KosenKumi.unlink(state, item.a, item.b)).toBe(true)
			end
			expect(KosenKumi.aiteListOf(state, "Michi")).toEqual({ "Onaji" })
			expect(KosenKumi.isKosen(state, "Naka")).toBe(false)
			expect(KosenKumi.isKosen(state, "IwaA")).toBe(false)
			-- 次の間隔の交戦の計算に Naka は入らず、Michi は Onaji からだけ損害を受ける
			local heisu: { [string]: number } = { Michi = 30, Naka = 30, Onaji = 30 }
			local sides: { [string]: Kosen.Side } = {}
			local kotai: { [string]: Kotaisen.Kotai } = {}
			local kumi: { Kosen.Pair } = {}
			for _, item in state.kumi do
				for _, id in { item.a, item.b } do
					sides[id] =
						{ heisu = heisu[id], fraction = (state.sento[id] :: KosenKumi.Sento).fraction, shiki = 50 }
					kotai[id] = { deteiru = 0, kirikomi = 0 }
				end
				table.insert(kumi, { a = item.a, b = item.b })
			end
			expect(kumi).toEqual({ { a = "Michi", b = "Onaji" } })
			local result = Kotaisen.senjoStep(sides, kotai, kumi, 5)
			expect(result.Naka).toBe(nil)
			expect(result.Michi ~= nil and result.Onaji ~= nil).toBe(true)
			-- 解いた組は、障壁を置いている間は交戦の距離の内でも始め直さず、障壁を外せば始める（matchAll の hedateOf）
			local units: { Kosen.Unit } = {
				{ id = "Michi", gun = gun, position = positions.Michi },
				{ id = "Naka", gun = aite, position = positions.Naka },
			}
			local engaged = { Michi = true }
			local distance = Config.Kosen.StartDistance
			expect(#Kosen.match(units, engaged, distance, Rakuseki.hedateOf(units, {}, distance, kabe)).pairs).toBe(0)
			expect(Kosen.match(units, engaged, distance, Rakuseki.hedateOf(units, {}, distance, nil)).pairs).toEqual({
				{ a = "Michi", b = "Naka" },
			})
			-- 障壁を外した後は、交戦中の壁越しの組も解かない
			local ato = KosenKumi.new()
			KosenKumi.begin(ato, "Michi", 30, "Naka", 30, 0)
			expect(#Rakuseki.hedateKumiOf(ato.kumi, positions, {}, nil)).toBe(0)
		end
	end
)

test(
	"見えている所の見通しは、岩の並びを横切る2点を見通せないとし、岩のこちら側と並びの端の外は今までどおり、岩が無ければ元の見通しのまま（#114）",
	function()
		local narabi = testR1()
		local function at(u: number, v: number): (number, number)
			return pointOf(narabi, u, v)
		end
		local mitooshi = Rakuseki.mitooshiOf({ narabi }, nil) :: Rakuseki.Mitooshi
		local ax, az = at(0, HV + 5)
		-- 岩の向こう（真ん中の線を越える）は見通せない
		local bx, bz = at(2, -(HV + 5))
		expect(mitooshi(ax, az, bx, bz)).toBe(false)
		expect(mitooshi(bx, bz, ax, az)).toBe(false)
		-- 岩のこちら側どうしは見通せる
		local cx, cz = at(10, HV + 1)
		expect(mitooshi(ax, az, cx, cz)).toBe(true)
		-- 並びの端の外を回る線は横切らない
		local dx, dz = at(narabi.hu + 3, HV + 5)
		local ex, ez = at(narabi.hu + 3, -(HV + 5))
		expect(mitooshi(dx, dz, ex, ez)).toBe(true)
		-- 岩が無ければ（並びが空なら）、元の見通しのまま（無ければ nil）
		expect(Rakuseki.mitooshiOf({}, nil)).toBe(nil)
		local kabe: Rakuseki.Mitooshi = function(_ax: number, _az: number, _bx: number, _bz: number): boolean
			return false
		end
		expect(Rakuseki.mitooshiOf({}, kabe)).toBe(kabe)
		-- 道の障壁の壁もあれば、両方を見る（壁で見通せなければ、岩のこちら側でも見通せない）
		local both = Rakuseki.mitooshiOf({ narabi }, kabe) :: Rakuseki.Mitooshi
		expect(both(ax, az, cx, cz)).toBe(false)
		local aru: Rakuseki.Mitooshi = function(_ax: number, _az: number, _bx: number, _bz: number): boolean
			return true
		end
		local iwaDake = Rakuseki.mitooshiOf({ narabi }, aru) :: Rakuseki.Mitooshi
		expect(iwaDake(ax, az, cx, cz)).toBe(true)
		expect(iwaDake(ax, az, bx, bz)).toBe(false)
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
