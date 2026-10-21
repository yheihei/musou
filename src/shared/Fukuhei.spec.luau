--!strict
local Fukuhei = require("./Fukuhei")
local Hoshin = require("./Hoshin")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、距離を固定する
local PARAMS: Fukuhei.Params = {
	Heisu = 20,
	KishuRadius = 40,
	JoninKishuRadius = 40,
	KishuShiki = 15,
}

local function unit(id: string, gun: any, x: number, z: number, heisu: number?, fukuhei: boolean?): Fukuhei.Unit
	return { id = id, gun = gun, position = { x = x, z = z }, heisu = heisu or 30, fukuhei = fukuhei }
end

local function jonin(id: string, gun: any, x: number, z: number, butai: string?, defeated: boolean?): Fukuhei.Jonin
	return { id = id, gun = gun, position = { x = x, z = z }, butai = butai, defeated = defeated }
end

local MIKATA_FUKUHEI = unit("Fukuhei1", "Mikatagun", 0, 0, 20, true)

test("半径の中に来た相手の部隊のうち、一番近い部隊を奇襲する", function()
	local units = {
		unit("Far", "Tekigun", 35, 0),
		unit("Near", "Tekigun", 0, 20),
		unit("Outside", "Tekigun", 41, 0),
	}
	local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS) :: Fukuhei.Kishu
	expect(kishu.kikkake).toBe("Butai")
	expect(kishu.target).toBe("Near")
	expect(kishu.distance).toBe(20)
end)

test(
	"味方の部隊、潜んでいる相手の伏兵部隊、兵数の無い部隊、半径の外の部隊では奇襲しない",
	function()
		local units = {
			unit("Ally", "Mikatagun", 5, 0),
			unit("HiddenTeki", "Tekigun", 5, 0, 20, true),
			unit("Empty", "Tekigun", 5, 0, 0),
			unit("Outside", "Tekigun", 50, 0),
		}
		expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS)).toBe(nil)
	end
)

test("味方軍の伏兵部隊は、プレイヤーが近づいても奇襲しない", function()
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, { { x = 1, z = 1 } }, PARAMS)).toBe(nil)
end)

test(
	"敵軍の伏兵部隊は、近づいたプレイヤーを奇襲する（交戦する部隊は無い）",
	function()
		local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
		local kishu = Fukuhei.kishuOf(teki, {}, { { x = 100, z = 0 }, { x = 30, z = 0 } }, PARAMS) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Player")
		expect(kishu.target).toBe(nil)
		expect(kishu.distance).toBe(30)
		expect(Fukuhei.kishuOf(teki, {}, { { x = 100, z = 0 } }, PARAMS)).toBe(nil)
	end
)

test("敵軍の伏兵部隊は、プレイヤーより相手の部隊を交戦の相手にする", function()
	local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
	local kishu = Fukuhei.kishuOf(teki, { unit("Mikata1", "Mikatagun", 30, 0) }, { { x = 1, z = 0 } }, PARAMS) :: Fukuhei.Kishu
	expect(kishu.kikkake).toBe("Butai")
	expect(kishu.target).toBe("Mikata1")
end)

-- 上忍と首領の本人の接近（#113 の PM判断 2026-10-21 19:57）

test(
	"部隊の中心が半径の外でも、敵軍の上忍の本人が来たら奇襲し、その上忍の部隊を交戦の相手にする",
	function()
		local units = { unit("Teki1", "Tekigun", 90, 0) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 0, 35, "Teki1") }) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Jonin")
		expect(kishu.jonin).toBe("Jonin1")
		expect(kishu.target).toBe("Teki1")
		expect(kishu.distance).toBe(35)
	end
)

test(
	"部隊を率いた上忍の部隊の中心も半径の中なら、部隊の接近として奇襲する",
	function()
		local units = { unit("Teki1", "Tekigun", 30, 0) }
		local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 10, 0, "Teki1") }) :: Fukuhei.Kishu
		expect(kishu.kikkake).toBe("Butai")
		expect(kishu.target).toBe("Teki1")
	end
)

test("部隊を失った上忍と首領の本人でも奇襲する（交戦する部隊は無い）", function()
	local units = { unit("Empty", "Tekigun", 120, 0, 0) }
	local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin1", "Tekigun", 20, 0, nil) }) :: Fukuhei.Kishu
	expect(kishu.kikkake).toBe("Jonin")
	expect(kishu.target).toBe(nil)
	-- 率いる部隊の兵数が 0 か、部隊がもういなければ、交戦する部隊は無い
	local zero = Fukuhei.kishuOf(MIKATA_FUKUHEI, units, {}, PARAMS, { jonin("Jonin2", "Tekigun", 20, 0, "Empty") }) :: Fukuhei.Kishu
	expect(zero.target).toBe(nil)
	local gone = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, { jonin("Jonin3", "Tekigun", 20, 0, "Kieta") }) :: Fukuhei.Kishu
	expect(gone.target).toBe(nil)
	local shuryo = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, { jonin("Shuryo1", "Tekigun", 0, -38, nil) }) :: Fukuhei.Kishu
	expect(shuryo.kikkake).toBe("Jonin")
	expect(shuryo.jonin).toBe("Shuryo1")
end)

test("上忍の本人は JoninKishuRadius ちょうどまでで奇襲し、外では奇襲しない", function()
	local inside = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, { jonin("Jonin1", "Tekigun", 24, 32, nil) })
	expect(inside ~= nil).toBe(true)
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, { jonin("Jonin1", "Tekigun", 40.01, 0, nil) })).toBe(nil)
	-- 範囲だけを変えられる（部隊の中心の KishuRadius とは別）
	local wide: Fukuhei.Params = { Heisu = 20, KishuRadius = 40, JoninKishuRadius = 60, KishuShiki = 15 }
	local far = Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, wide, { jonin("Jonin1", "Tekigun", 55, 0, nil) })
	expect(far ~= nil).toBe(true)
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Teki1", "Tekigun", 55, 0) }, {}, wide)).toBe(nil)
end)

test("味方軍の上忍と、倒れた敵軍の上忍では奇襲しない", function()
	local jonins = {
		jonin("Mikata1", "Mikatagun", 5, 0, nil),
		jonin("Taoreta", "Tekigun", 5, 0, nil, true),
	}
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS, jonins)).toBe(nil)
	-- 上忍と首領の本人を渡さなければ、今までどおり部隊とプレイヤーだけで判定する
	expect(Fukuhei.kishuOf(MIKATA_FUKUHEI, {}, {}, PARAMS)).toBe(nil)
end)

test("一番近い本人をきっかけにする", function()
	local kishu = Fukuhei.kishuOf(MIKATA_FUKUHEI, { unit("Teki2", "Tekigun", 0, -100) }, {}, PARAMS, {
		jonin("Jonin1", "Tekigun", 30, 0, nil),
		jonin("Jonin2", "Tekigun", 0, -25, "Teki2"),
	}) :: Fukuhei.Kishu
	expect(kishu.jonin).toBe("Jonin2")
	expect(kishu.target).toBe("Teki2")
end)

test("敵軍の伏兵部隊は、味方軍の上忍の本人では奇襲しない（広げない）", function()
	local teki = unit("Fukuhei2", "Tekigun", 0, 0, 20, true)
	expect(Fukuhei.kishuOf(teki, {}, {}, PARAMS, { jonin("Mikata1", "Mikatagun", 5, 0, nil) })).toBe(nil)
end)

-- 攻略の方針に入る担当の拠点

local function tantoKyoten(id: string, gun: any, x: number, z: number): Fukuhei.Kyoten
	return { id = id, gun = gun, x = x, z = z }
end

test("担当の拠点は、相手の拠点のほうが近くても一番近い自分の軍の拠点", function()
	local kyotenList = {
		tantoKyoten("TekiNear", "Tekigun", 10, 0),
		tantoKyoten("MikataFar", "Mikatagun", 200, 0),
		tantoKyoten("MikataNear", "Mikatagun", 0, 100),
	}
	expect(Fukuhei.tantoOf({ x = 0, z = 0 }, "Mikatagun", kyotenList)).toBe("MikataNear")
end)

test(
	"自分の軍の拠点が無ければ一番近い拠点、拠点が無ければ nil。同じ距離なら一覧の先",
	function()
		local kyotenList = { tantoKyoten("Teki1", "Tekigun", 0, 50), tantoKyoten("Teki2", "Tekigun", 50, 0) }
		expect(Fukuhei.tantoOf({ x = 0, z = 0 }, "Mikatagun", kyotenList)).toBe("Teki1")
		expect(Fukuhei.tantoOf({ x = 0, z = 0 }, "Mikatagun", {})).toBe(nil)
	end
)

-- 攻略の方針に入った伏兵部隊の判断（HoshinService が、最後に着いた拠点の無い伏兵部隊に担当の拠点を渡して Hoshin.decide を呼ぶ）

local HOSHIN_PARAMS: Hoshin.Params = {
	Interval = 2,
	GeigekiDistance = 100,
	KyuenRate = 0.8,
	SaisetsuzokuRate = 1,
	AnzenDistance = 90,
	RidatsuTime = 6,
	TettaiGun = { Tekigun = true },
}

-- 南北に一列の拠点。味方軍の本陣（北）→ A → B（敵軍）→ 敵軍の本陣（南）。つながりの道のりは 200 ずつ
local function line(bShubi: number?): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local kyotenList: { Hoshin.Kyoten } = {
		{ id = "MikataHonjin", gun = "Mikatagun", x = 0, z = 400, taikyuRate = 1, kogeki = false, honjin = true },
		{ id = "A", gun = "Mikatagun", x = 0, z = 200, taikyuRate = 1, kogeki = false },
		{ id = "B", gun = "Tekigun", x = 0, z = 0, taikyuRate = 1, kogeki = false, shubiHeisu = bShubi },
		{ id = "TekiHonjin", gun = "Tekigun", x = 0, z = -200, taikyuRate = 1, kogeki = false, honjin = true },
	}
	local tsunagariList: { Hoshin.Tsunagari } = {
		{ kyotenA = "MikataHonjin", kyotenB = "A", length = 200 },
		{ kyotenA = "A", kyotenB = "B", length = 200 },
		{ kyotenA = "B", kyotenB = "TekiHonjin", length = 200 },
	}
	return kyotenList, tsunagariList
end

-- 奇襲した位置 z（x = 0）の伏兵部隊。kyoten は HoshinService が渡す最後にいた拠点（無ければ担当の拠点 A）
local function fukuheiButai(z: number, kyoten: string?, atKyoten: boolean?): Hoshin.Butai
	return {
		id = "Fukuhei1",
		gun = "Mikatagun",
		position = { x = 0, z = z },
		hoshin = "Koryaku",
		tanto = "A",
		kyoten = kyoten,
		mokutekiKyoten = nil,
		atKyoten = atKyoten == true,
		heisu = 20,
		prevKyoten = nil,
		previous = nil,
	}
end

test(
	"拠点の外で奇襲した伏兵部隊は、相手の拠点のほうが近ければその拠点へまっすぐ向かう",
	function()
		local kyotenList, tsunagariList = line(nil)
		local decision = Hoshin.decide(fukuheiButai(60, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(decision.kind).toBe("Kyoten")
		expect(decision.kyoten).toBe("B")
		expect(decision.next).toBe("B")
		expect(decision.riyu).toBe("Koryaku")
	end
)

test(
	"道の途中で戦い終えた伏兵部隊は、自分の軍の拠点のほうが近くても、その拠点の中心へ戻らずに道に沿って相手の拠点へ向かう",
	function()
		-- #113 の PM判断 2026-10-21 21:35。今いる道（A と B の間）の両端から測る。前は A へ戻ってから B へ向かっていた
		local kyotenList, tsunagariList = line(nil)
		local decision = Hoshin.decide(fukuheiButai(140, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(decision.kyoten).toBe("B")
		expect(decision.next).toBe("B")
		expect(decision.riyu).toBe("Koryaku")
	end
)

test(
	"担当の拠点から来たものとして測るので、守備の多い相手の拠点の近くでも孤立とみなさずに攻める",
	function()
		local kyotenList, tsunagariList = line(100)
		local decision = Hoshin.decide(fukuheiButai(30, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(decision.kyoten).toBe("B")
		expect(decision.riyu).toBe("Koryaku")
		-- 最後にいた拠点を渡さないと、一番近い相手の拠点からしか測れず、孤立して戦力不足でその場にとどまる
		local stranded = Hoshin.decide(fukuheiButai(30, nil), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(stranded.kind).toBe("Stay")
		expect(stranded.riyu).toBe("Senryoku")
	end
)

-- 担当の拠点 A と本陣の間の C を敵軍が取り、A が孤立した一列。味方軍の本陣 → C（敵軍）→ A → B（敵軍）→ 敵軍の本陣
local function koritsuLine(cShubi: number): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
	local kyotenList: { Hoshin.Kyoten } = {
		{ id = "MikataHonjin", gun = "Mikatagun", x = 0, z = 600, taikyuRate = 1, kogeki = false, honjin = true },
		{ id = "C", gun = "Tekigun", x = 0, z = 400, taikyuRate = 1, kogeki = false, shubiHeisu = cShubi },
		{ id = "A", gun = "Mikatagun", x = 0, z = 200, taikyuRate = 1, kogeki = false },
		{ id = "B", gun = "Tekigun", x = 0, z = 0, taikyuRate = 1, kogeki = false },
		{ id = "TekiHonjin", gun = "Tekigun", x = 0, z = -200, taikyuRate = 1, kogeki = false, honjin = true },
	}
	local tsunagariList: { Hoshin.Tsunagari } = {
		{ kyotenA = "MikataHonjin", kyotenB = "C", length = 200 },
		{ kyotenA = "C", kyotenB = "A", length = 200 },
		{ kyotenA = "A", kyotenB = "B", length = 200 },
		{ kyotenA = "B", kyotenB = "TekiHonjin", length = 200 },
	}
	return kyotenList, tsunagariList
end

test(
	"担当の拠点が孤立していれば、配置の攻略の部隊と同じく再接続か帰還を選ぶ",
	function()
		local kyotenList, tsunagariList = koritsuLine(10)
		local saisetsuzoku = Hoshin.decide(fukuheiButai(60, "A"), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(saisetsuzoku.kyoten).toBe("C")
		expect(saisetsuzoku.next).toBe("A")
		expect(saisetsuzoku.riyu).toBe("Saisetsuzoku")
		local strong, strongTsunagari = koritsuLine(100)
		local kikan = Hoshin.decide(fukuheiButai(60, "A"), strong, strongTsunagari, {}, HOSHIN_PARAMS)
		expect(kikan.kyoten).toBe("A")
		expect(kikan.riyu).toBe("Kikan")
	end
)

test(
	"拠点の中に置いた伏兵部隊はその拠点から道をたどり、目指す拠点を制圧したら次の相手の拠点を選び直す",
	function()
		local kyotenList, tsunagariList = line(nil)
		local fromA = Hoshin.decide(fukuheiButai(200, "A", true), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(fromA.kyoten).toBe("B")
		expect(fromA.next).toBe("B")
		local attacking = Hoshin.decide(fukuheiButai(0, "B", true), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(attacking.kyoten).toBe("B")
		expect(attacking.next).toBe(nil)
		kyotenList[3].gun = "Mikatagun"
		local after = Hoshin.decide(fukuheiButai(0, "B", true), kyotenList, tsunagariList, {}, HOSHIN_PARAMS)
		expect(after.kyoten).toBe("TekiHonjin")
		expect(after.next).toBe("TekiHonjin")
		expect(after.riyu).toBe("Koryaku")
	end
)
