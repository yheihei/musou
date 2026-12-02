--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heitansen = require("./Heitansen")
local HeitanSetsudan = require("./HeitanSetsudan")
local Jonin = require("./Jonin")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local ShihaiArea = require("./ShihaiArea")
local Stages = require("./Stages")
local Stats = require("./Stats")
local Tanki = require("./Tanki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- 拠点は 40 × 40 の範囲で、x に並べる。道はまっすぐ
local SIZE = 40

type Teigi = { id: string, gun: any, honjin: boolean?, x: number, z: number?, neverIsolated: boolean? }

local function zuOf(teigi: { Teigi }, tsunagari: { any }): HeitanSetsudan.Zu
	local kyoten = {}
	local jotai = {}
	for _, item in teigi do
		table.insert(kyoten, { id = item.id, gun = item.gun, x = item.x, z = item.z or 0, sizeX = SIZE, sizeZ = SIZE })
		table.insert(
			jotai,
			{ id = item.id, gun = item.gun, honjin = item.honjin == true, neverIsolated = item.neverIsolated }
		)
	end
	local michi = {}
	local tsuna = {}
	for _, item in tsunagari do
		-- { "A", "B" } か、通れない軍や経由点や障害のある { a = "A", b = "B", blocked = ..., keiyuten = ..., shogai = ... }
		local a, b = item.a or item[1], item.b or item[2]
		table.insert(
			michi,
			{ kyotenA = a, kyotenB = b, keiyuten = item.keiyuten or {}, blocked = item.blocked, shogai = item.shogai }
		)
		table.insert(tsuna, { kyotenA = a, kyotenB = b, blocked = item.blocked })
	end
	return HeitanSetsudan.zuOf(kyoten, michi, Heitansen.compute(jotai, tsuna))
end

-- 味方の本陣 H(0) - 味方 M(200) - 敵 E1(400) - 敵 E2(600) - 敵の本陣 T(800)
local function retsu(): { Teigi }
	return {
		{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "M", gun = "Mikatagun", x = 200 },
		{ id = "E1", gun = "Tekigun", x = 400 },
		{ id = "E2", gun = "Tekigun", x = 600 },
		{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
	}
end
local RETSU_MICHI = { { "H", "M" }, { "M", "E1" }, { "E1", "E2" }, { "E2", "T" } }

local function hantei(zu: HeitanSetsudan.Zu, gun: any, x: number, z: number?): HeitanSetsudan.Hantei
	return HeitanSetsudan.hanteiAt(zu, gun, x, z or 0)
end

test(
	"補給→交差拠点までは切断でなく、越えた先の道と奥の拠点は切断（固定の距離によらない）",
	function()
		local zu = zuOf(retsu(), RETSU_MICHI)
		local m = "Mikatagun"
		-- 補給の拠点と道
		expect(hantei(zu, m, 0).kubun).toBe("Hokyu")
		expect(hantei(zu, m, 100).kubun).toBe("Hokyu")
		expect(hantei(zu, m, 200).kubun).toBe("Hokyu")
		-- 交差拠点へ向かう道のどこでも通常（旧案の半径の外の道も）
		for x = 221, 379, 7 do
			local item = hantei(zu, m, x)
			expect(item.kubun).toBe("Zensen")
			expect(item.setsudan).toBe(false)
			expect(item.michi).toBe("M-E1")
		end
		-- 交差拠点の範囲の中は通常。縁までが範囲
		expect(hantei(zu, m, 400).kubun).toBe("Zensen")
		expect(hantei(zu, m, 400).kyoten).toBe("E1")
		expect(hantei(zu, m, 420).setsudan).toBe(false)
		-- 越えた直後から切断。道の途中で途切れない
		for x = 421, 579, 7 do
			local item = hantei(zu, m, x)
			expect(item.kubun).toBe("Oku")
			expect(item.setsudan).toBe(true)
		end
		-- 奥の拠点と、その先
		expect(hantei(zu, m, 600).kubun).toBe("Oku")
		expect(hantei(zu, m, 700).setsudan).toBe(true)
		expect(hantei(zu, m, 800).setsudan).toBe(true)
	end
)

test("敵も陣営を反転して対称に決まる", function()
	local zu = zuOf(retsu(), RETSU_MICHI)
	local t = "Tekigun"
	-- 敵の本陣から E1 までは補給
	expect(hantei(zu, t, 800).kubun).toBe("Hokyu")
	expect(hantei(zu, t, 500).kubun).toBe("Hokyu")
	expect(hantei(zu, t, 400).kubun).toBe("Hokyu")
	-- M が交差拠点で、そこまでの道も通常
	expect(hantei(zu, t, 300).kubun).toBe("Zensen")
	expect(hantei(zu, t, 200).kubun).toBe("Zensen")
	expect(hantei(zu, t, 200).setsudan).toBe(false)
	-- M を越えると切断
	expect(hantei(zu, t, 179).setsudan).toBe(true)
	expect(hantei(zu, t, 0).kubun).toBe("Oku")
	-- 2つの軍の間の道は、どちらから見ても通常
	expect(hantei(zu, "Mikatagun", 300).setsudan).toBe(false)
	expect(hantei(zu, t, 300).setsudan).toBe(false)
end)

test("占領で前線が動き、奪還で戻る", function()
	local kyoten = retsu()
	kyoten[3].gun = "Mikatagun"
	local zu = zuOf(kyoten, RETSU_MICHI)
	expect(HeitanSetsudan.kubunOf(zu, "Mikatagun", "E1")).toBe("Hokyu")
	expect(HeitanSetsudan.kubunOf(zu, "Mikatagun", "E2")).toBe("Zensen")
	expect(hantei(zu, "Mikatagun", 500).setsudan).toBe(false)
	expect(hantei(zu, "Mikatagun", 600).setsudan).toBe(false)
	expect(hantei(zu, "Mikatagun", 700).setsudan).toBe(true)
	-- 敵の側も動く。E1 が交差拠点で、M の道は切断
	expect(HeitanSetsudan.kubunOf(zu, "Tekigun", "E1")).toBe("Zensen")
	expect(hantei(zu, "Tekigun", 300).setsudan).toBe(true)
	-- 奪還
	kyoten[3].gun = "Tekigun"
	local back = zuOf(kyoten, RETSU_MICHI)
	expect(HeitanSetsudan.kubunOf(back, "Mikatagun", "E1")).toBe("Zensen")
	expect(hantei(back, "Mikatagun", 500).setsudan).toBe(true)
end)

test("交差拠点の範囲は実際の大きさと向きで決まる", function()
	local kyoten = {
		{ id = "H", gun = "Mikatagun" :: any, x = 0, z = 0, sizeX = 40, sizeZ = 40 },
		{ id = "E", gun = "Tekigun" :: any, x = 200, z = 0, sizeX = 100, sizeZ = 20, yaw = 90 },
		{ id = "T", gun = "Tekigun" :: any, x = 400, z = 0, sizeX = 40, sizeZ = 40 },
	}
	local jotai = {
		{ id = "H", gun = "Mikatagun", honjin = true },
		{ id = "E", gun = "Tekigun", honjin = false },
		{ id = "T", gun = "Tekigun", honjin = true },
	}
	local tsuna = { { kyotenA = "H", kyotenB = "E" }, { kyotenA = "E", kyotenB = "T" } }
	local michi = {
		{ kyotenA = "H", kyotenB = "E", keiyuten = {} },
		{ kyotenA = "E", kyotenB = "T", keiyuten = {} },
	}
	local zu = HeitanSetsudan.zuOf(kyoten, michi, Heitansen.compute(jotai :: any, tsuna))
	-- 向き 90 度で、幅 100 は南北へ、奥行き 20 は東西へ
	expect(HeitanSetsudan.hanteiAt(zu, "Mikatagun", 200, 49).kyoten).toBe("E")
	expect(HeitanSetsudan.hanteiAt(zu, "Mikatagun", 209, 0).kyoten).toBe("E")
	expect(HeitanSetsudan.hanteiAt(zu, "Mikatagun", 209, 0).setsudan).toBe(false)
	expect(HeitanSetsudan.hanteiAt(zu, "Mikatagun", 211, 0).kyoten).toBe(nil)
	expect(HeitanSetsudan.hanteiAt(zu, "Mikatagun", 211, 0).setsudan).toBe(true)
end)

test("分岐では交差拠点を1つに絞らず、枝ごとに通常と切断が決まる", function()
	-- M から E1（北）と E2（南）へ分かれ、それぞれの奥に D1・D2
	local kyoten: { Teigi } = {
		{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "M", gun = "Mikatagun", x = 200 },
		{ id = "E1", gun = "Tekigun", x = 400, z = -200 },
		{ id = "E2", gun = "Tekigun", x = 400, z = 200 },
		{ id = "D1", gun = "Tekigun", x = 600, z = -200 },
		{ id = "D2", gun = "Tekigun", x = 600, z = 200 },
		{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
	}
	local zu = zuOf(kyoten, {
		{ "H", "M" },
		{ "M", "E1" },
		{ "M", "E2" },
		{ "E1", "D1" },
		{ "E2", "D2" },
		{ "D1", "T" },
		{ "D2", "T" },
	})
	local list = HeitanSetsudan.kubunListOf(zu, "Mikatagun")
	expect(list.Zensen).toEqual({ "E1", "E2" })
	expect(list.Oku).toEqual({ "D1", "D2", "T" })
	expect(hantei(zu, "Mikatagun", 300, -100).setsudan).toBe(false)
	expect(hantei(zu, "Mikatagun", 300, 100).setsudan).toBe(false)
	expect(hantei(zu, "Mikatagun", 500, -200).setsudan).toBe(true)
	expect(hantei(zu, "Mikatagun", 500, 200).setsudan).toBe(true)
end)

test(
	"交差拠点どうしの道は切断で、その両端の拠点は通常（未定義の配置の最小案）",
	function()
		-- M から E1 と E2 の両方へつながり、E1 と E2 もつながる
		local kyoten: { Teigi } = {
			{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
			{ id = "M", gun = "Mikatagun", x = 200 },
			{ id = "E1", gun = "Tekigun", x = 400, z = -200 },
			{ id = "E2", gun = "Tekigun", x = 400, z = 200 },
			{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
		}
		local zu = zuOf(kyoten, { { "H", "M" }, { "M", "E1" }, { "M", "E2" }, { "E1", "E2" }, { "E2", "T" } })
		expect(hantei(zu, "Mikatagun", 400, -200).setsudan).toBe(false)
		expect(hantei(zu, "Mikatagun", 400, 200).setsudan).toBe(false)
		local naka = hantei(zu, "Mikatagun", 400, 0)
		expect(naka.michi).toBe("E1-E2")
		expect(naka.setsudan).toBe(true)
	end
)

test("自軍の孤立した拠点とそこへ着く道は切断で、0.8 は1度だけ", function()
	-- 敵の E1 を越えて M2 を取った形。M2 は孤立
	local kyoten: { Teigi } = {
		{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "M", gun = "Mikatagun", x = 200 },
		{ id = "E1", gun = "Tekigun", x = 400 },
		{ id = "M2", gun = "Mikatagun", x = 600 },
		{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
	}
	local zu = zuOf(kyoten, {
		{ "H", "M" },
		{ "M", "E1" },
		{ "E1", "M2" },
		{ "M2", "T" },
	})
	local koritsu = hantei(zu, "Mikatagun", 600)
	expect(koritsu.kubun).toBe("Koritsu")
	expect(koritsu.setsudan).toBe(true)
	expect(hantei(zu, "Mikatagun", 500).kubun).toBe("Koritsu")
	expect(hantei(zu, "Mikatagun", 500).setsudan).toBe(true)
	expect(hantei(zu, "Mikatagun", 700).kubun).toBe("Koritsu")
	-- E1 は交差拠点のまま通常
	expect(hantei(zu, "Mikatagun", 400).setsudan).toBe(false)
	-- 状態は1つなので補正は4つで、それぞれ1度だけ
	expect(#HeitanSetsudan.modifiersOf(koritsu.setsudan)).toBe(4)
	-- 孤立した E1 の敵も、同じ道で切断。敵の M2 は T と隣り合う交差拠点
	expect(hantei(zu, "Tekigun", 400).kubun).toBe("Koritsu")
	expect(hantei(zu, "Tekigun", 500).setsudan).toBe(true)
	expect(hantei(zu, "Tekigun", 600).kubun).toBe("Zensen")
	-- 孤立した拠点の一覧は両軍の分
	local ids = {}
	for _, item in HeitanSetsudan.koritsuOf(zu) do
		table.insert(ids, item.id)
	end
	expect(ids).toEqual({ "E1", "M2" })
end)

test(
	"本陣から切れた兵糧庫は支配エリアの中だけ通常で、先へ補給を延ばさない",
	function()
		local kyoten: { Teigi } = {
			{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
			{ id = "M", gun = "Mikatagun", x = 200 },
			{ id = "E1", gun = "Tekigun", x = 400 },
			{ id = "S", gun = "Mikatagun", x = 600, neverIsolated = true },
			{ id = "E2", gun = "Tekigun", x = 800 },
			{ id = "T", gun = "Tekigun", honjin = true, x = 1000 },
		}
		local zu = zuOf(kyoten, { { "H", "M" }, { "M", "E1" }, { "E1", "S" }, { "S", "E2" }, { "E2", "T" } })
		local item = hantei(zu, "Mikatagun", 600)
		expect(item.kubun).toBe("Hyoroko")
		expect(item.setsudan).toBe(false)
		expect(hantei(zu, "Mikatagun", 500).setsudan).toBe(false)
		expect(hantei(zu, "Mikatagun", 470).setsudan).toBe(true)
		expect(hantei(zu, "Mikatagun", 710).setsudan).toBe(true)
		-- 兵糧庫の隣の E2 は交差拠点にならない
		expect(HeitanSetsudan.kubunOf(zu, "Mikatagun", "E2")).toBe("Oku")
		expect(hantei(zu, "Mikatagun", 800).setsudan).toBe(true)
		-- 孤立していないので孤立の一覧に入らない（一覧の E1 は、兵糧庫で本陣から切れた敵の拠点）
		local ids = {}
		for _, koritsu in HeitanSetsudan.koritsuOf(zu) do
			table.insert(ids, koritsu.id)
		end
		expect(ids).toEqual({ "E1" })
	end
)

test(
	"通れない道は補給を通さず、障害の位置が無ければ中点に仮置きして未確定と書く",
	function()
		local kyoten = retsu()
		local zu = zuOf(kyoten, {
			{ a = "H", b = "M", blocked = { Mikatagun = true } },
			{ "M", "E1" },
			{ "E1", "E2" },
			{ "E2", "T" },
		})
		-- 落石で M が孤立
		expect(hantei(zu, "Mikatagun", 200).kubun).toBe("Koritsu")
		local gawa = hantei(zu, "Mikatagun", 90)
		expect(gawa.setsudan).toBe(false)
		expect(gawa.michi).toBe("H-M")
		expect(string.find(gawa.riyu, "未確定", 1, true) ~= nil).toBe(true)
		local saki = hantei(zu, "Mikatagun", 110)
		expect(saki.setsudan).toBe(true)
		expect(saki.michi).toBe("H-M")
		expect(string.find(saki.riyu, "未確定", 1, true) ~= nil).toBe(true)
		-- 塞いだ軍には効かない。敵の側からは M が交差拠点で、そこへ着く道は通常のまま
		expect(hantei(zu, "Tekigun", 300).setsudan).toBe(false)
	end
)

test("環のつながりは、片方を塞いでも迂回で補給のまま", function()
	-- H-A-B-H の環
	local kyoten: { Teigi } = {
		{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "A", gun = "Mikatagun", x = 200, z = -100 },
		{ id = "B", gun = "Mikatagun", x = 200, z = 100 },
		{ id = "T", gun = "Tekigun", honjin = true, x = 600 },
	}
	local zu = zuOf(kyoten, {
		{ a = "H", b = "A", blocked = { Mikatagun = true } },
		{ "H", "B" },
		{ "A", "B" },
		{ "B", "T" },
	})
	expect(HeitanSetsudan.kubunOf(zu, "Mikatagun", "A")).toBe("Hokyu")
	-- 塞がれていても両端が補給なので、道の全部が通常
	expect(hantei(zu, "Mikatagun", 150, -75).setsudan).toBe(false)
	expect(hantei(zu, "Mikatagun", 50, -25).setsudan).toBe(false)
end)

test(
	"どちらにも属さない拠点は、どちらの軍から見ても自軍でない拠点として分類する",
	function()
		local kyoten = retsu()
		kyoten[3].gun = nil
		local zu = zuOf(kyoten, RETSU_MICHI)
		expect(HeitanSetsudan.kubunOf(zu, "Mikatagun", "E1")).toBe("Zensen")
		expect(HeitanSetsudan.kubunOf(zu, "Tekigun", "E1")).toBe("Zensen")
		expect(hantei(zu, "Mikatagun", 400).setsudan).toBe(false)
		expect(hantei(zu, "Mikatagun", 500).setsudan).toBe(true)
		expect(hantei(zu, "Tekigun", 300).setsudan).toBe(true)
	end
)

test(
	"拠点の範囲の外で道が無ければ切断でない。表に無い拠点を指す道は使わない",
	function()
		local kyoten: { Teigi } = {
			{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
			{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
		}
		local zu = zuOf(kyoten, { { "H", "Nai" } })
		local item = hantei(zu, "Mikatagun", 400)
		expect(item.kubun).toBe("Nashi")
		expect(item.setsudan).toBe(false)
		-- 相手の本陣の範囲は相手の拠点（つながりが無いので前線の先）
		expect(hantei(zu, "Mikatagun", 800).setsudan).toBe(true)
	end
)

-- 両軍で同じ形を確かめる（PM判断 2026-11-05 20:08）。jigun は本陣が x = 0 の軍、aite はもう一方
local function kaesu(list: { any }): { any }
	local result = {}
	for index = #list, 1, -1 do
		table.insert(result, list[index])
	end
	return result
end

-- 道の一覧の順で判定が変わらないこと（格子の点すべて、両軍）
local function junniYoranai(teigi: { Teigi }, tsunagari: { any })
	local mae = zuOf(teigi, tsunagari)
	local ato = zuOf(teigi, kaesu(tsunagari))
	for _, gun: any in { "Mikatagun", "Tekigun" } do
		for x = -40, 1040, 13 do
			for z = -260, 260, 13 do
				local a, b = hantei(mae, gun, x, z), hantei(ato, gun, x, z)
				expect(a.setsudan).toBe(b.setsudan)
				expect(a.kubun).toBe(b.kubun)
				expect(a.michi).toBe(b.michi)
				expect(a.kyoten).toBe(b.kyoten)
			end
		end
	end
end

for _, pair in { { "Mikatagun", "Tekigun" }, { "Tekigun", "Mikatagun" } } do
	local jigun: any, aite: any = pair[1], pair[2]
	local function eda(): { Teigi }
		return {
			{ id = "H", gun = jigun, honjin = true, x = 0 },
			{ id = "M", gun = jigun, x = 200 },
			{ id = "E1", gun = aite, x = 400, z = -200 },
			{ id = "E2", gun = aite, x = 400, z = 200 },
			{ id = "D1", gun = aite, x = 600, z = -200 },
			{ id = "D2", gun = aite, x = 600, z = 200 },
			{ id = "T", gun = aite, honjin = true, x = 800 },
		}
	end
	local EDA_MICHI =
		{ { "H", "M" }, { "M", "E1" }, { "M", "E2" }, { "E1", "D1" }, { "E2", "D2" }, { "D1", "T" }, { "D2", "T" } }

	test(`{jigun}。各枝の前線の前・拠点の中・縁・出口の直後`, function()
		local zu = zuOf(eda(), EDA_MICHI)
		for _, z in { -200, 200 } do
			local mae = hantei(zu, jigun, 300, z / 2)
			expect(mae.kubun).toBe("Zensen")
			expect(mae.setsudan).toBe(false)
			local naka = hantei(zu, jigun, 400, z)
			expect(naka.kubun).toBe("Zensen")
			expect(naka.setsudan).toBe(false)
			-- 縁までが範囲
			expect(hantei(zu, jigun, 420, z).kyoten ~= nil).toBe(true)
			expect(hantei(zu, jigun, 420, z).setsudan).toBe(false)
			-- 出た直後から切断
			local deguchi = hantei(zu, jigun, 421, z)
			expect(deguchi.kubun).toBe("Oku")
			expect(deguchi.setsudan).toBe(true)
			expect(hantei(zu, jigun, 600, z).kubun).toBe("Oku")
		end
		-- 相手から見ると M が交差拠点。H の側へ越えると切断
		expect(hantei(zu, aite, 300, 100).setsudan).toBe(false)
		expect(hantei(zu, aite, 200).kubun).toBe("Zensen")
		expect(hantei(zu, aite, 179).setsudan).toBe(true)
		expect(hantei(zu, aite, 0).kubun).toBe("Oku")
	end)

	test(`{jigun}。占領で枝の前線が動き、奪還で全部戻る`, function()
		local kyoten = eda()
		local mae = zuOf(kyoten, EDA_MICHI)
		kyoten[3].gun = jigun
		local ato = zuOf(kyoten, EDA_MICHI)
		expect(HeitanSetsudan.kubunOf(ato, jigun, "E1")).toBe("Hokyu")
		expect(HeitanSetsudan.kubunOf(ato, jigun, "D1")).toBe("Zensen")
		expect(hantei(ato, jigun, 500, -200).setsudan).toBe(false)
		expect(hantei(ato, jigun, 621, -200).setsudan).toBe(true)
		-- ほかの枝はそのまま
		expect(hantei(ato, jigun, 500, 200).setsudan).toBe(true)
		-- 相手は取られた拠点を越えると切断
		expect(HeitanSetsudan.kubunOf(ato, aite, "E1")).toBe("Zensen")
		expect(hantei(ato, aite, 300, -100).setsudan).toBe(true)
		kyoten[3].gun = aite
		local modori = zuOf(kyoten, EDA_MICHI)
		for x = -40, 840, 17 do
			for _, z in { -200, 0, 200 } do
				expect(hantei(modori, jigun, x, z).setsudan).toBe(hantei(mae, jigun, x, z).setsudan)
				expect(hantei(modori, aite, x, z).kubun).toBe(hantei(mae, aite, x, z).kubun)
			end
		end
	end)

	test(
		`{jigun}。交差拠点どうしの道は切断で、別の補給済みの道が通る場所は通常`,
		function()
			local kyoten: { Teigi } = {
				{ id = "H", gun = jigun, honjin = true, x = 0 },
				{ id = "M", gun = jigun, x = 200 },
				{ id = "E1", gun = aite, x = 400, z = -200 },
				{ id = "E2", gun = aite, x = 400, z = 200 },
				{ id = "E3", gun = aite, x = 600 },
				{ id = "T", gun = aite, honjin = true, x = 1000 },
			}
			local tsunagari = {
				{ "H", "M" },
				{ "M", "E1" },
				{ "M", "E2" },
				{ "M", "E3" },
				{ "E1", "E2" },
				{ "E1", "T" },
				{ "E2", "T" },
				{ "E3", "T" },
			}
			local zu = zuOf(kyoten, tsunagari)
			-- 交差拠点どうしの道
			local hanare = hantei(zu, jigun, 400, 100)
			expect(hanare.michi).toBe("E1-E2")
			expect(hanare.setsudan).toBe(true)
			expect(hanare.kubun).toBe("Oku")
			-- M-E3 の道（補給の拠点から交差拠点へ）と重なる点と、通れる幅の中は通常。幅の外は切断
			local haba = Config.MichiShoheki.MichiHaba / 2
			for _, item in { { x = 400, z = 0 }, { x = 400, z = haba }, { x = 400, z = -haba } } do
				local kasanari = hantei(zu, jigun, item.x, item.z)
				expect(kasanari.michi).toBe("M-E3")
				expect(kasanari.setsudan).toBe(false)
			end
			expect(hantei(zu, jigun, 400, haba + 1).setsudan).toBe(true)
			-- 拠点の出口の直後は、手前の道の端（拠点の中心）に近くても切断のまま
			expect(hantei(zu, jigun, 621).setsudan).toBe(true)
			junniYoranai(kyoten, tsunagari)
		end
	)

	test(`{jigun}。無所属は非自軍で、補給を通さず、同じ前線の決まりになる`, function()
		local kyoten: { Teigi } = {
			{ id = "H", gun = jigun, honjin = true, x = 0 },
			{ id = "N", gun = nil, x = 200 },
			{ id = "M2", gun = jigun, x = 400 },
			{ id = "E", gun = aite, x = 600 },
			{ id = "T", gun = aite, honjin = true, x = 800 },
		}
		local tsunagari = { { "H", "N" }, { "N", "M2" }, { "M2", "E" }, { "E", "T" } }
		local zu = zuOf(kyoten, tsunagari)
		expect(HeitanSetsudan.kubunOf(zu, jigun, "N")).toBe("Zensen")
		expect(hantei(zu, jigun, 100).setsudan).toBe(false)
		expect(hantei(zu, jigun, 200).setsudan).toBe(false)
		-- 無所属を越えると、自軍の拠点でも補給でない
		expect(HeitanSetsudan.kubunOf(zu, jigun, "M2")).toBe("Koritsu")
		expect(hantei(zu, jigun, 300).setsudan).toBe(true)
		-- 相手からは M2 が交差拠点で、無所属はその先
		expect(HeitanSetsudan.kubunOf(zu, aite, "M2")).toBe("Zensen")
		expect(HeitanSetsudan.kubunOf(zu, aite, "N")).toBe("Oku")
		expect(hantei(zu, aite, 200).setsudan).toBe(true)
		junniYoranai(kyoten, tsunagari)
	end)

	test(
		`{jigun}。切れた兵糧庫の保護は支配エリアの円と同じで、半径を変えず、外は切断`,
		function()
			local function teigi(): { Teigi }
				return {
					{ id = "H", gun = jigun, honjin = true, x = 0 },
					{ id = "M", gun = jigun, x = 200 },
					{ id = "E1", gun = aite, x = 400 },
					{ id = "S", gun = jigun, x = 600, neverIsolated = true },
					{ id = "E2", gun = aite, x = 800 },
					{ id = "T", gun = aite, honjin = true, x = 1000 },
				}
			end
			local tsunagari = { { "H", "M" }, { "M", "E1" }, { "E1", "S" }, { "S", "E2" }, { "E2", "T" } }
			local zu = zuOf(teigi(), tsunagari)
			local radius = Config.ShihaiArea.Radius
			-- 範囲の中は拠点の表、円の中の道は保護、円の縁まで
			expect(hantei(zu, jigun, 600).kyoten).toBe("S")
			expect(hantei(zu, jigun, 600 - radius).setsudan).toBe(false)
			expect(hantei(zu, jigun, 600 - radius).kubun).toBe("Hyoroko")
			-- 円の外の奥の道は切断
			expect(hantei(zu, jigun, 600 - radius - 1).setsudan).toBe(true)
			expect(hantei(zu, jigun, 600 - radius - 1).kubun).toBe("Oku")
			-- E2 の円が近い側は相手の支配エリアで、保護しない
			expect(hantei(zu, jigun, 690).setsudan).toBe(false)
			expect(hantei(zu, jigun, 710).setsudan).toBe(true)
			-- 判定と表示（ミニマップの円と 1.2 の持ち主）が一致する
			local sources = ShihaiArea.sourcesOf({
				{ id = "H", gun = jigun, x = 0, z = 0, connected = true },
				{ id = "M", gun = jigun, x = 200, z = 0, connected = true },
				{ id = "S", gun = jigun, x = 600, z = 0, connected = true },
				{ id = "E2", gun = aite, x = 800, z = 0, connected = true },
				{ id = "T", gun = aite, x = 1000, z = 0, connected = true },
			})
			for x = 421, 779, 3 do
				local ichi = hantei(zu, jigun, x)
				expect(ichi.setsudan).toBe(ShihaiArea.gunAt(sources, x, 0) ~= jigun)
			end
			-- 円の中の相手の視点は変わらない（相手の孤立した E1 に着く道）
			expect(hantei(zu, aite, 500).setsudan).toBe(true)
			-- 0.8 は1度だけ
			for _, modifier in HeitanSetsudan.modifiersOf(hantei(zu, jigun, 470).setsudan) do
				expect(modifier.multiply).toBe(0.8)
			end
			expect(#HeitanSetsudan.modifiersOf(hantei(zu, jigun, 500).setsudan)).toBe(0)
			-- 兵糧庫を取られると保護も消える
			local kyoten = teigi()
			kyoten[4].gun = aite
			kyoten[4].neverIsolated = nil
			local torareta = zuOf(kyoten, tsunagari)
			expect(hantei(torareta, jigun, 500).setsudan).toBe(true)
			-- 本陣へつながると保護でなく補給
			local kyoten2 = teigi()
			kyoten2[3].gun = jigun
			local tsunagatta = zuOf(kyoten2, tsunagari)
			expect(HeitanSetsudan.kubunOf(tsunagatta, jigun, "S")).toBe("Hokyu")
			junniYoranai(teigi(), tsunagari)
		end
	)

	test(`{jigun}。塞がれた道の境目は障害の位置で、追加と解除で動く`, function()
		local function teigi(): { Teigi }
			return {
				{ id = "H", gun = jigun, honjin = true, x = 0 },
				{ id = "M", gun = jigun, x = 200 },
				{ id = "E", gun = aite, x = 400 },
				{ id = "T", gun = aite, honjin = true, x = 600 },
			}
		end
		local function zuWith(points: { any }?, blocked: boolean): HeitanSetsudan.Zu
			return zuOf(teigi(), {
				{
					a = "H",
					b = "M",
					blocked = if blocked then { [jigun] = true } else nil,
					shogai = if points then { [jigun] = points } else nil,
				},
				{ "M", "E" },
				{ "E", "T" },
			})
		end
		local ato = zuWith({ { x = 60, z = 0 } }, true)
		expect(hantei(ato, jigun, 59).kubun).toBe("Hokyu")
		expect(hantei(ato, jigun, 61).kubun).toBe("Oku")
		expect(hantei(ato, jigun, 100).setsudan).toBe(true)
		expect(string.find(hantei(ato, jigun, 59).riyu, "未確定", 1, true)).toBe(nil)
		expect(HeitanSetsudan.kubunOf(ato, jigun, "M")).toBe("Koritsu")
		-- 障害を2つ置くと補給の側から見て最初の障害まで。手前を外すと奥まで補給の側
		local futatsu = zuWith({ { x = 140, z = 0 }, { x = 60, z = 0 } }, true)
		expect(hantei(futatsu, jigun, 61).setsudan).toBe(true)
		local oku = zuWith({ { x = 140, z = 0 } }, true)
		expect(hantei(oku, jigun, 61).setsudan).toBe(false)
		expect(hantei(oku, jigun, 139).setsudan).toBe(false)
		expect(hantei(oku, jigun, 141).setsudan).toBe(true)
		-- 解除で全部戻る
		local kaijo = zuWith(nil, false)
		expect(HeitanSetsudan.kubunOf(kaijo, jigun, "M")).toBe("Hokyu")
		expect(hantei(kaijo, jigun, 100).kubun).toBe("Hokyu")
		-- 道の向きが逆（補給が kyotenB）でも、補給の側から見て最初の障害
		local gyaku = zuOf(teigi(), {
			{
				a = "M",
				b = "H",
				blocked = { [jigun] = true },
				shogai = { [jigun] = { { x = 60, z = 0 }, { x = 140, z = 0 } } },
			},
			{ "M", "E" },
			{ "E", "T" },
		})
		expect(hantei(gyaku, jigun, 59).setsudan).toBe(false)
		expect(hantei(gyaku, jigun, 61).setsudan).toBe(true)
		-- 塞いだ軍（相手）の見方は障害で変わらない
		expect(hantei(ato, aite, 300).setsudan).toBe(hantei(kaijo, aite, 300).setsudan)
		expect(hantei(ato, aite, 100).kubun).toBe(hantei(kaijo, aite, 100).kubun)
	end)
end

test("オーラの帯は頭頂まで、粒は顔より下から出て、頭より上へ上がらない", function()
	local p = Config.HeitanSetsudan
	for _, ashi in { 2.5, 3 } do
		for _, atama in { 3.85, 4, 5, 5.5, 7, 9, 12 } do
			local kei = HeitanSetsudan.auraKeiOf(atama, ashi)
			-- 帯の上端は頭頂を越えない。下端は足の裏
			expect(kei.ueY <= atama - ashi).toBe(true)
			expect(kei.shitaY).toBe(-ashi)
			-- 粒の上の端は頭頂より下で、足の裏より上から出る
			local saijo = HeitanSetsudan.tsubuSaijoOf(kei)
			expect(saijo < kei.ueY).toBe(true)
			expect(kei.tsubuY > kei.shitaY).toBe(true)
			expect(near(saijo, kei.tsubuY + p.TsubuSize / 2)).toBe(true)
		end
	end
	-- 下向きからの傾きが 90 度に届くと上がるので、値はその手前
	expect(p.TsubuSpread < 90).toBe(true)
	local kei = HeitanSetsudan.auraKeiOf(5, 3)
	local yokomuki = table.clone(p)
	yokomuki.TsubuSpread = 120
	expect(HeitanSetsudan.tsubuSaijoOf(kei, yokomuki) > HeitanSetsudan.tsubuSaijoOf(kei)).toBe(true)
	-- 全高 5 の体で、顔（目の高さ 3.54〜4.07）は頭頂から KaoWariai の範囲に入り、粒はその下から出る
	expect(5 * (1 - p.KaoWariai) <= 3.54).toBe(true)
	expect(kei.tsubuY + 3 <= 3.54).toBe(true)
end)

test("オーラの帯の透明度は頭頂で消え、顔の間は薄い", function()
	local p = Config.HeitanSetsudan
	for _, oresen in { p.ObiTomeiShuyaku, p.ObiTomeiGenin } do
		expect(oresen[1][1]).toBe(0)
		expect(oresen[1][2]).toBe(1)
		expect(oresen[#oresen][1]).toBe(1)
		local kao = 0
		for index, ten in oresen do
			if index > 1 then
				expect(ten[1] > oresen[index - 1][1]).toBe(true)
			end
			if ten[1] <= p.KaoWariai then
				expect(ten[2] >= 0.85).toBe(true)
				kao = ten[1]
			end
		end
		-- 顔の下の端に折れ目があり、そこまで濃くならない
		expect(kao).toBe(p.KaoWariai)
	end
end)

test("経由点のある道は、道筋に沿って点を返し、向きはどちらでもよい", function()
	local kyoten: { Teigi } = {
		{ id = "A", gun = "Mikatagun", honjin = true, x = 0 },
		{ id = "B", gun = "Tekigun", honjin = true, x = 200, z = 200 },
	}
	local zu = zuOf(kyoten, { { a = "A", b = "B", keiyuten = { { x = 200, z = 0 } } } })
	local naka = HeitanSetsudan.michiTen(zu, "A", "B", 0.5) :: HeitanSetsudan.Point
	expect(near(naka.x, 200)).toBe(true)
	expect(near(naka.z, 0)).toBe(true)
	local ura = HeitanSetsudan.michiTen(zu, "B", "A", 0.25) :: HeitanSetsudan.Point
	expect(near(ura.x, 200)).toBe(true)
	expect(near(ura.z, 100)).toBe(true)
	expect(HeitanSetsudan.michiTen(zu, "A", "C", 0.5)).toBe(nil)
	-- 経由点の角の近くでも、最寄りの拠点でなく道で決まる
	expect(hantei(zu, "Mikatagun", 195, 5).michi).toBe("A-B")
end)

test(
	"全身の縁取りの枠は、自分・ほかのプレイヤー・将を先に、下忍はカメラに近い順に渡す",
	function()
		local JUNI = HeitanSetsudan.JUNI
		local koho: { HeitanSetsudan.HikariKoho } = {
			{ key = "genin1", juni = JUNI.Genin, kyori = 15, ima = false },
			{ key = "genin2", juni = JUNI.Genin, kyori = 30, ima = false },
			{ key = "sho", juni = JUNI.Sho, kyori = 100, ima = false },
			{ key = "nakama", juni = JUNI.Nakama, kyori = 80, ima = false },
			{ key = "jibun", juni = JUNI.Jibun, kyori = 12, ima = false },
		}
		local chosen = HeitanSetsudan.hikariSentaku(koho, 4)
		expect(chosen.jibun).toBe(true)
		expect(chosen.nakama).toBe(true)
		expect(chosen.sho).toBe(true)
		expect(chosen.genin1).toBe(true)
		expect(chosen.genin2).toBe(nil)
		-- 候補の表の順は変えない
		expect(koho[1].key).toBe("genin1")
		-- 枠が候補より多くても候補の分だけ
		local kazu = 0
		for _ in HeitanSetsudan.hikariSentaku(koho, 31) do
			kazu += 1
		end
		expect(kazu).toBe(5)
	end
)

test(
	"枠は Roblox の同時数の上限 31 より十分少なく、持っている下忍は距離の小さな差で替えない",
	function()
		local p = Config.HeitanSetsudan
		expect(p.HikariMax <= 16).toBe(true)
		expect(p.HikariMaxSumaho <= p.HikariMax).toBe(true)
		local JUNI = HeitanSetsudan.JUNI
		local chosen = HeitanSetsudan.hikariSentaku({
			{ key = "ima", juni = JUNI.Genin, kyori = 30, ima = true },
			{ key = "kita", juni = JUNI.Genin, kyori = 25, ima = false },
		}, 1)
		expect(chosen.ima).toBe(true)
		expect(chosen.kita).toBe(nil)
		-- 差が HikariIji を超えたら替わる
		local kawaru = HeitanSetsudan.hikariSentaku({
			{ key = "ima", juni = JUNI.Genin, kyori = 30 + p.HikariIji, ima = true },
			{ key = "kita", juni = JUNI.Genin, kyori = 25, ima = false },
		}, 1)
		expect(kawaru.kita).toBe(true)
	end
)

test("体力以外の4項目だけを 0.8 倍にする（累積しない）", function()
	local base = Stats.baseOf("Jin") :: Stats.Values
	local modifiers = HeitanSetsudan.modifiersOf(true)
	expect(#modifiers).toBe(4)
	for _, modifier in modifiers do
		expect(modifier.stat == "MaxHealth").toBe(false)
		expect(modifier.multiply).toBe(0.8)
		expect(modifier.add).toBe(nil)
	end
	local stats = Stats.compute(base, modifiers)
	expect(stats.MaxHealth).toBe(base.MaxHealth)
	expect(near(stats.Attack, base.Attack * 0.8)).toBe(true)
	expect(near(stats.Defense, base.Defense * 0.8)).toBe(true)
	expect(near(stats.WalkSpeed, base.WalkSpeed * 0.8)).toBe(true)
	expect(near(stats.AttackSpeed, base.AttackSpeed * 0.8)).toBe(true)
	expect(#HeitanSetsudan.modifiersOf(false)).toBe(0)
end)

local function joninOf(id: string, gun: any): Jonin.Jonin
	local entry: Jonin.Entry = { id = id, gun = gun, butai = "B", shuryo = false, kyoten = "K" }
	return Jonin.new(entry, { x = 0, z = 0 })
end

test(
	"上忍は切り替えをくり返しても累積せず、体力の最大と今の体力は変わらない",
	function()
		local jonin = joninOf("ShikenJonin1", "Tekigun")
		local before = table.clone(jonin.stats :: any)
		Jonin.setHealth(jonin, 123)
		expect(Jonin.setHeitanSetsudan(jonin, true)).toBe(true)
		expect(Jonin.setHeitanSetsudan(jonin, true)).toBe(false)
		expect(near(jonin.stats.Attack, before.Attack * 0.8)).toBe(true)
		expect(near(jonin.stats.Defense, before.Defense * 0.8)).toBe(true)
		expect(near(jonin.stats.WalkSpeed, before.WalkSpeed * 0.8)).toBe(true)
		expect(near(jonin.stats.AttackSpeed, before.AttackSpeed * 0.8)).toBe(true)
		expect(jonin.stats.MaxHealth).toBe(before.MaxHealth)
		expect(jonin.health).toBe(123)
		for _ = 1, 5 do
			Jonin.setHeitanSetsudan(jonin, false)
			Jonin.setHeitanSetsudan(jonin, true)
		end
		expect(near(jonin.stats.Attack, before.Attack * 0.8)).toBe(true)
		Jonin.setHeitanSetsudan(jonin, false)
		for _, name in Stats.names do
			expect(near((jonin.stats :: any)[name], before[name])).toBe(true)
		end
		expect(jonin.health).toBe(123)
	end
)

test(
	"上忍の支配エリアの 1.2 が消えた後の基準に 0.8 を1度だけ掛け、鬼神化などの補正は残す",
	function()
		local jonin = joninOf("ShikenJonin1", "Tekigun")
		local base = jonin.stats.Attack
		Jonin.setShihaiArea(jonin, true)
		expect(near(jonin.stats.Attack, base * Config.ShihaiArea.Attack)).toBe(true)
		-- 孤立で支配エリアを失い、切断になる
		Jonin.setShihaiArea(jonin, false)
		Jonin.setHeitanSetsudan(jonin, true)
		expect(near(jonin.stats.Attack, base * 0.8)).toBe(true)
		Jonin.setHikeiHosei(jonin, "Kishinka", { { stat = "Attack", multiply = 2 } })
		expect(near(jonin.stats.Attack, base * 0.8 * 2)).toBe(true)
		Jonin.setHikeiHosei(jonin, "Kishinka", nil)
		-- 復旧で支配エリアの中に戻る
		Jonin.setHeitanSetsudan(jonin, false)
		Jonin.setShihaiArea(jonin, true)
		expect(near(jonin.stats.Attack, base * Config.ShihaiArea.Attack)).toBe(true)
	end
)

test("防御 0.8 は防御の値の低下で、被ダメージ 0.8 ではない", function()
	local jonin = joninOf("ShikenJonin1", "Tekigun")
	local normal = Jonin.damageOf(jonin, 100)
	Jonin.setHeitanSetsudan(jonin, true)
	local setsudan = Jonin.damageOf(jonin, 100)
	expect(setsudan > normal).toBe(true)
	expect(near(setsudan, Stats.damage(1, 100, jonin.stats.Defense))).toBe(true)
end)

test("下忍の個体の1撃に攻撃の倍率を1度だけ掛ける（兵数と士気は変えない）", function()
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	local opponent: Kosen.Side = { heisu = 30, shiki = 50 }
	expect(near(Kotaisen.damage(cut, opponent), Kotaisen.damage(side, opponent) * 0.8)).toBe(true)
	-- 受ける側の切断では与える1撃は変わらない（下忍の個体は防御を持たない）
	expect(near(Kotaisen.damage(side, cut), Kotaisen.damage(side, opponent))).toBe(true)
end)

test("下忍の個体の攻撃の間隔は攻撃の速さで割る", function()
	local p = Config.Zensen
	local now = 100
	expect(near(Kotaisen.saishoOf(now, nil, 1, nil, 0.8), now + (p.AttackInterval + p.AttackRandom) / 0.8)).toBe(true)
	expect(near(Kotaisen.saishoOf(now, now, 0, nil, 0.8), now + p.AttackInterval / 0.8)).toBe(true)
	-- 省くと今までどおり
	expect(near(Kotaisen.saishoOf(now, now, 0), now + p.AttackInterval)).toBe(true)
end)

test("交戦の押す力は 1撃 × 攻撃の頻度の倍率で、1度だけ掛かる", function()
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	local opponent: Kosen.Side = { heisu = 30, shiki = 50 }
	expect(HeitanSetsudan.pushOf(true)).toBe(Config.HeitanSetsudan.Attack * Config.HeitanSetsudan.AttackSpeed)
	expect(near(Kosen.push(cut, opponent), Kosen.push(side, opponent) * HeitanSetsudan.pushOf(true))).toBe(true)
	-- 兵数と端数の計算には入らない。損害が減るのは切断の側が与える分だけ
	local normal = Kosen.step(side, opponent, 1)
	local weak = Kosen.step(cut, opponent, 1)
	expect(near(weak.a.push, normal.a.push * HeitanSetsudan.pushOf(true))).toBe(true)
	expect(near(weak.b.push, normal.b.push)).toBe(true)
end)

test("部隊が単騎の上忍を削る力にも押す力を通して1度だけ掛かる", function()
	local jonin: Tanki.JoninSide = { gun = "Mikatagun", health = 100, attack = 10, defense = 10, shiki = 50 } :: any
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	expect(near(Tanki.hidanRate(jonin, cut), Tanki.hidanRate(jonin, side) * HeitanSetsudan.pushOf(true))).toBe(true)
	expect(near(Tanki.semeDamage(cut, jonin), Tanki.semeDamage(side, jonin) * 0.8)).toBe(true)
end)

test("伊賀1と試験用ステージの配置は、出撃の直後に孤立した拠点が無い", function()
	for _, stageId in { "Iga1", "Test" } do
		local haichi = Haichi.get(stageId) :: Haichi.Haichi
		local result = Heitansen.compute(haichi.kyoten :: any, haichi.tsunagari :: any)
		for _, item in haichi.kyoten do
			expect(result[item.gun].isolated[item.id]).toBe(nil)
		end
	end
end)

-- 柵の内の帯（PM判断 2026-11-06 13:45）。拠点の範囲の外で柵（縁から KyotenYoyu 外）の内側、どの道の通れる幅にも入らない所は、その拠点の区分
test(
	"柵の内の帯は道の通れる幅の外だけ拠点の区分で、道の口・柵の外・障壁なしは今までどおり（両軍）",
	function()
		local saku = Config.MichiShoheki.KyotenYoyu
		local haba = Config.MichiShoheki.MichiHaba / 2
		expect(saku > 0).toBe(true)
		-- 帯の点が道の通れる幅の外になるよう、道の半分の幅は拠点の半分の大きさ（20）以下
		expect(haba <= SIZE / 2).toBe(true)
		local zu = zuOf(retsu(), RETSU_MICHI)
		local m, t = "Mikatagun", "Tekigun"
		local soto = SIZE / 2 + saku / 2
		local kado = haba + saku / 2
		-- 交差拠点 E1（x = 400）の越えた側の縁の帯で、道の通れる幅の外。柵があれば交差拠点のまま通常、障壁なしは今までどおり越えた道
		for _, z in { kado, -kado } do
			local obi = HeitanSetsudan.hanteiAt(zu, m, 400 + soto, z, saku)
			expect(obi.kyoten).toBe("E1")
			expect(obi.kubun).toBe("Zensen")
			expect(obi.setsudan).toBe(false)
			expect(obi.michi).toBe(nil)
			local nashi = hantei(zu, m, 400 + soto, z)
			expect(nashi.michi).toBe("E1-E2")
			expect(nashi.setsudan).toBe(true)
			-- 上と下の縁の帯（道の通れる幅の外）と角も同じ
			expect(HeitanSetsudan.hanteiAt(zu, m, 400, z / kado * soto, saku).kyoten).toBe("E1")
			expect(HeitanSetsudan.hanteiAt(zu, m, 400 + soto, z / kado * soto, saku).kyoten).toBe("E1")
		end
		-- 道の口（越えた道の通れる幅の中）は今までどおり越えた道で切断、到達側の道の口は通常
		local kuchi = HeitanSetsudan.hanteiAt(zu, m, 400 + soto, 0, saku)
		expect(kuchi.michi).toBe("E1-E2")
		expect(kuchi.setsudan).toBe(true)
		local toutatsu = HeitanSetsudan.hanteiAt(zu, m, 400 - soto, 0, saku)
		expect(toutatsu.michi).toBe("M-E1")
		expect(toutatsu.setsudan).toBe(false)
		-- 通れる幅のちょうど縁は道のまま、その外から帯
		expect(HeitanSetsudan.hanteiAt(zu, m, 400 + soto, haba, saku).michi).toBe("E1-E2")
		expect(HeitanSetsudan.hanteiAt(zu, m, 400 + soto, haba + 0.01, saku).kyoten).toBe("E1")
		-- 柵の外は今までどおり
		local sakuSoto = HeitanSetsudan.hanteiAt(zu, m, 400 + SIZE / 2 + saku + 0.01, kado, saku)
		expect(sakuSoto.michi).toBe("E1-E2")
		expect(sakuSoto.setsudan).toBe(true)
		-- 未到達の拠点（前線の先の E2）の帯は、その区分のまま切断
		local oku = HeitanSetsudan.hanteiAt(zu, m, 600 - soto, kado, saku)
		expect(oku.kyoten).toBe("E2")
		expect(oku.kubun).toBe("Oku")
		expect(oku.setsudan).toBe(true)
		-- 敵から見ると E1 は補給、M は交差拠点で、帯も同じ。前線の先の H の帯は切断
		expect(HeitanSetsudan.hanteiAt(zu, t, 400 + soto, kado, saku).kubun).toBe("Hokyu")
		local tekiOku = HeitanSetsudan.hanteiAt(zu, t, 200 - soto, kado, saku)
		expect(tekiOku.kyoten).toBe("M")
		expect(tekiOku.setsudan).toBe(false)
		expect(tekiOku.kubun).toBe("Zensen")
		local tekiH = HeitanSetsudan.hanteiAt(zu, t, soto, kado, saku)
		expect(tekiH.kyoten).toBe("H")
		expect(tekiH.setsudan).toBe(true)
		-- 拠点の範囲の中は今までどおり
		expect(HeitanSetsudan.hanteiAt(zu, m, 400, 0, saku).riyu).toBe(hantei(zu, m, 400).riyu)
	end
)

test(
	"柵の内の帯は道の一覧の順・拠点の一覧の順によらず、重なれば中心が近い拠点、同じ距離は ID の順",
	function()
		local saku = Config.MichiShoheki.KyotenYoyu
		local function kurabe(maeTeigi: { Teigi }, maeMichi: { any }, atoTeigi: { Teigi }, atoMichi: { any })
			local mae, ato = zuOf(maeTeigi, maeMichi), zuOf(atoTeigi, atoMichi)
			for _, gun: any in { "Mikatagun", "Tekigun" } do
				for x = -30, 830, 0.5 do
					for _, z in { -21.5, -20.5, 0, 20.5, 21.5 } do
						local a = HeitanSetsudan.hanteiAt(mae, gun, x, z, saku)
						local b = HeitanSetsudan.hanteiAt(ato, gun, x, z, saku)
						expect(a.setsudan).toBe(b.setsudan)
						expect(a.kubun).toBe(b.kubun)
						expect(a.michi).toBe(b.michi)
						expect(a.kyoten).toBe(b.kyoten)
					end
				end
			end
		end
		kurabe(retsu(), RETSU_MICHI, kaesu(retsu()), kaesu(RETSU_MICHI))
		-- 帯の重なる 2 つの拠点（中心の間 43、帯は x 21〜22 で重なる）
		local function futatsu(): { Teigi }
			return {
				{ id = "A", gun = "Mikatagun", honjin = true, x = 0 },
				{ id = "B", gun = "Tekigun", honjin = true, x = SIZE + saku + 1 },
			}
		end
		local michi = { { "A", "B" } }
		local zu = zuOf(futatsu(), michi)
		local gyaku = zuOf(kaesu(futatsu()), michi)
		local z = Config.MichiShoheki.MichiHaba / 2 + 1
		local naka = (SIZE + saku + 1) / 2
		for _, item in { { x = naka, id = "A" }, { x = naka - 0.3, id = "A" }, { x = naka + 0.3, id = "B" } } do
			expect(HeitanSetsudan.hanteiAt(zu, "Mikatagun", item.x, z, saku).kyoten).toBe(item.id)
			expect(HeitanSetsudan.hanteiAt(gyaku, "Mikatagun", item.x, z, saku).kyoten).toBe(item.id)
		end
		kurabe(futatsu(), michi, kaesu(futatsu()), michi)
	end
)

test(
	"免除の軍は、孤立した拠点も切断の地点も、孤立していない時と同じに扱う（#202）",
	function()
		-- 敵の E1 を越えて M2 を取った形。M2（味方軍）と E1（敵軍）は孤立
		local zu = zuOf({
			{ id = "H", gun = "Mikatagun", honjin = true, x = 0 },
			{ id = "M", gun = "Mikatagun", x = 200 },
			{ id = "E1", gun = "Tekigun", x = 400 },
			{ id = "M2", gun = "Mikatagun", x = 600 },
			{ id = "T", gun = "Tekigun", honjin = true, x = 800 },
		}, { { "H", "M" }, { "M", "E1" }, { "E1", "M2" }, { "M2", "T" } })
		local teki = hantei(zu, "Tekigun", 400)
		local mikata = hantei(zu, "Mikatagun", 600)
		local menjo: HeitanSetsudan.Menjo = { Tekigun = true }
		-- 免除が無ければ今までどおり（表を渡さない・空の表・相手の軍だけの免除）
		for _, nashi in { false, {}, { Mikatagun = true } } :: { any } do
			local hyo = if nashi then nashi else nil
			expect(HeitanSetsudan.menjoKa(hyo, "Tekigun")).toBe(false)
			expect(HeitanSetsudan.setsudanKa(teki, "Tekigun", hyo)).toBe(true)
			expect(HeitanSetsudan.renketsuKa(false, "Tekigun", hyo)).toBe(false)
			expect(HeitanSetsudan.koritsuKa(true, "Tekigun", hyo)).toBe(true)
		end
		-- 免除の軍: 切断を掛けず、孤立した拠点も支配エリアを持ち、孤立として扱わない。地点の区分は変えない
		expect(teki.kubun).toBe("Koritsu")
		expect(HeitanSetsudan.menjoKa(menjo, "Tekigun")).toBe(true)
		expect(HeitanSetsudan.setsudanKa(teki, "Tekigun", menjo)).toBe(false)
		expect(HeitanSetsudan.renketsuKa(false, "Tekigun", menjo)).toBe(true)
		expect(HeitanSetsudan.koritsuKa(true, "Tekigun", menjo)).toBe(false)
		-- 相手の軍と、軍の無い拠点には効かない
		expect(HeitanSetsudan.setsudanKa(mikata, "Mikatagun", menjo)).toBe(true)
		expect(HeitanSetsudan.renketsuKa(false, "Mikatagun", menjo)).toBe(false)
		expect(HeitanSetsudan.koritsuKa(true, "Mikatagun", menjo)).toBe(true)
		expect(HeitanSetsudan.menjoKa(menjo, nil)).toBe(false)
		expect(HeitanSetsudan.renketsuKa(false, nil, menjo)).toBe(false)
		-- 元からつながっている拠点・切断でない地点・戦闘の外（判定なし）は、免除でも変わらない
		expect(HeitanSetsudan.renketsuKa(true, "Tekigun", menjo)).toBe(true)
		expect(HeitanSetsudan.koritsuKa(false, "Tekigun", menjo)).toBe(false)
		expect(HeitanSetsudan.setsudanKa(hantei(zu, "Mikatagun", 200), "Mikatagun", nil)).toBe(false)
		expect(HeitanSetsudan.setsudanKa(nil, "Tekigun", nil)).toBe(false)
	end
)

test(
	"伊賀2 の新しい配置は、九の砦と十の砦を落とすと敵軍の十一の砦が孤立し、免除の間は孤立として扱わない（#202）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local function keisan(otoshita: { [string]: boolean }): Heitansen.Result
			local kyoten: { Heitansen.Kyoten } = {}
			for _, item in haichi.kyoten do
				local gun = if otoshita[item.id] then "Mikatagun" else item.gun
				table.insert(kyoten, { id = item.id, gun = gun :: any, honjin = item.honjin })
			end
			return Heitansen.compute(kyoten, Haichi.heitanMichiOf(haichi))
		end
		-- 開始時はつながっている（五の門は兵站線を触らない）
		expect(keisan({}).Tekigun.isolated.Toride11).toBe(nil)
		-- 段 Kyushutsu の済み（九の砦と十の砦の制圧）で、七の砦（敵軍の本陣）からの線が切れる。十の砦だけでも切れる
		expect(keisan({ Toride10 = true }).Tekigun.isolated.Toride11).toBe(true)
		local result = keisan({ Toride9 = true, Toride10 = true })
		local koritsu = result.Tekigun.isolated.Toride11 == true
		local connected = Heitansen.isConnected(result, "Tekigun", "Toride11")
		expect(koritsu).toBe(true)
		expect(connected).toBe(false)
		-- 岩爺 3 人との戦いの間（段 Wana の効果 SetsudanMenjo）
		local menjo: HeitanSetsudan.Menjo = { Tekigun = true }
		expect(HeitanSetsudan.koritsuKa(koritsu, "Tekigun", menjo)).toBe(false)
		expect(HeitanSetsudan.renketsuKa(connected, "Tekigun", menjo)).toBe(true)
		-- 3 人を倒して免除を戻すと、元の扱い
		expect(HeitanSetsudan.koritsuKa(koritsu, "Tekigun", {})).toBe(true)
		expect(HeitanSetsudan.renketsuKa(connected, "Tekigun", {})).toBe(false)
	end
)

test(
	"常時の免除は、孤立として扱わないステージの両軍に掛かり、「また掛ける」にしても外れない（#212）",
	function()
		-- 旗の無いステージは空（今までどおり）
		expect(HeitanSetsudan.jojiMenjoOf(false)).toEqual({})
		expect(HeitanSetsudan.jojiMenjoOf(nil)).toEqual({})
		local joji = HeitanSetsudan.jojiMenjoOf(true)
		expect(joji).toEqual({ Mikatagun = true, Tekigun = true })
		-- 旗（Stages.luau の koritsuNashi）を持つステージをたどる。持つステージは、両軍に常時の免除が掛かり、配置のどの拠点も
		-- 開始時から、兵站線の上で孤立していても孤立として扱わず、本陣へつながった扱い。持たないステージは空（今までどおり）
		local motsu = 0
		for id, stage in Stages.definitions do
			local menjo = HeitanSetsudan.jojiMenjoOf(stage.koritsuNashi)
			if stage.koritsuNashi ~= true then
				expect(menjo).toEqual({})
				continue
			end
			motsu += 1
			expect(menjo).toEqual(joji)
			local haichi = Haichi.get(id) :: Haichi.Haichi
			local kyoten: { Heitansen.Kyoten } = {}
			for _, item in haichi.kyoten do
				table.insert(kyoten, { id = item.id, gun = item.gun, honjin = item.honjin })
			end
			expect(#kyoten > 0).toBe(true)
			local result = Heitansen.compute(kyoten, Haichi.heitanMichiOf(haichi))
			for _, item in haichi.kyoten do
				local koritsu = result[item.gun].isolated[item.id] == true
				local connected = Heitansen.isConnected(result, item.gun, item.id)
				expect(HeitanSetsudan.koritsuKa(koritsu, item.gun, menjo)).toBe(false)
				expect(HeitanSetsudan.renketsuKa(connected, item.gun, menjo)).toBe(true)
			end
		end
		-- 伊賀2 の新しい配置は旗を持つ（#212）
		expect(motsu >= 1).toBe(true)
		expect(Stages.definitions.Iga2Shin.koritsuNashi).toBe(true)
		-- 掛け外しの後の値。常時の免除が無ければ on のまま、あれば false にしても true のまま（罠の段 WanaGekiha の on = false）
		for _, gun in { "Mikatagun", "Tekigun" } :: { any } do
			for _, nashi in { false, {} } :: { any } do
				local hyo = if nashi then nashi else nil
				expect(HeitanSetsudan.menjoAtai(true, gun, hyo)).toBe(true)
				expect(HeitanSetsudan.menjoAtai(false, gun, hyo)).toBe(false)
			end
			expect(HeitanSetsudan.menjoAtai(true, gun, joji)).toBe(true)
			expect(HeitanSetsudan.menjoAtai(false, gun, joji)).toBe(true)
		end
		-- 片方の軍だけの常時の免除は、その軍だけ外れない
		expect(HeitanSetsudan.menjoAtai(false, "Tekigun", { Mikatagun = true })).toBe(false)
		expect(HeitanSetsudan.menjoAtai(false, "Mikatagun", { Mikatagun = true })).toBe(true)
	end
)

test(
	"伊賀2 の新しい配置は、開始時から兵站線の切れた味方拠点・脱出地点も、途中で切れる敵の砦も、どれも孤立として扱わない（#212）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local stage = Stages.definitions.Iga2Shin
		local joji = HeitanSetsudan.jojiMenjoOf(stage.koritsuNashi)
		-- 段の効果の掛け外しをたどった免除の表（HeitansenService.setMenjo と同じ決まり）
		local menjo: HeitanSetsudan.Menjo = table.clone(joji)
		local function kakeru(gun: any, on: boolean)
			menjo[gun] = if HeitanSetsudan.menjoAtai(on, gun, joji) then true else nil
		end
		local function keisan(otoshita: { [string]: boolean }): Heitansen.Result
			local kyoten: { Heitansen.Kyoten } = {}
			for _, item in haichi.kyoten do
				local gun = if otoshita[item.id] then "Mikatagun" else item.gun
				table.insert(kyoten, { id = item.id, gun = gun :: any, honjin = item.honjin })
			end
			return Heitansen.compute(kyoten, Haichi.heitanMichiOf(haichi))
		end
		-- 拠点ごとに、孤立として扱うか（札）・支配エリアを持つか・「孤立した」と知らせるか。兵站線の上で孤立した拠点の数も返す
		local function miru(result: Heitansen.Result, otoshita: { [string]: boolean }): number
			local kazu = 0
			for _, item in haichi.kyoten do
				local gun: any = if otoshita[item.id] then "Mikatagun" else item.gun
				local koritsu = result[gun].isolated[item.id] == true
				local connected = Heitansen.isConnected(result, gun, item.id)
				if koritsu then
					kazu += 1
				end
				expect(HeitanSetsudan.koritsuKa(koritsu, gun, menjo)).toBe(false)
				expect(HeitanSetsudan.renketsuKa(connected, gun, menjo)).toBe(true)
				expect(HeitanSetsudan.koritsuKa(koritsu, gun, joji)).toBe(false)
			end
			return kazu
		end
		-- 開始時: 兵站線の上では味方拠点と脱出地点が孤立している（配置の koritsuKa の宣言のまま）
		local kaishi = keisan({})
		expect(kaishi.Mikatagun.isolated.MikataKyoten).toBe(true)
		expect(kaishi.Mikatagun.isolated.DasshutsuChi).toBe(true)
		expect(miru(kaishi, {})).toBe(2)
		-- 九の砦と十の砦を落とす: 兵站線の上では敵軍の十一の砦が孤立する
		local otoshita = { Toride9 = true, Toride10 = true }
		local ato = keisan(otoshita)
		expect(ato.Tekigun.isolated.Toride11).toBe(true)
		expect(miru(ato, otoshita) >= 1).toBe(true)
		-- 罠の段（Wana）で敵軍の免除を掛け、済んだ段（WanaGekiha）で戻しても、孤立なしは切れない
		kakeru("Tekigun", true)
		miru(ato, otoshita)
		kakeru("Tekigun", false)
		expect(menjo).toEqual({ Mikatagun = true, Tekigun = true })
		miru(ato, otoshita)
		-- 切断の地点の倍率も掛からない（両軍）
		local setsudan: HeitanSetsudan.Hantei = { setsudan = true, kubun = "Koritsu", riyu = "" }
		for _, gun in { "Mikatagun", "Tekigun" } :: { any } do
			expect(HeitanSetsudan.setsudanKa(setsudan, gun, menjo)).toBe(false)
			expect(HeitanSetsudan.setsudanKa(setsudan, gun, {})).toBe(true)
		end
	end
)
