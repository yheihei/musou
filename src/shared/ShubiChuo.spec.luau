--!strict
local ShubiChuo = require("./ShubiChuo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: ShubiChuo.Params = {
	Enabled = true,
	SagasuHankei = 48,
	SagasuKizami = 4,
	TakasaSa = 6,
	KaradaHaba = 3,
	KaradaTakasa = 5,
	Hankei = 8,
	Kigen = 2,
	Chirasu = true,
	SumiWariai = 0.5,
	SumiSagasu = 12,
	KatamariMin = 2,
	KatamariMax = 3,
	KatamariHankei = 4,
	MatsuNokori = 4,
	MemberHanare = 20,
}

test("四隅は、範囲の向きに合わせて回る", function()
	local sumi = ShubiChuo.sumiOf({ x = 10, z = 20 }, 80, 40, 90, PARAMS)
	expect(#sumi).toBe(4)
	-- 東を向いた範囲では、範囲の左上（-20, -10）が北東寄りの (10 + 10, 20 - 20) に来る
	expect(math.round(sumi[1].x)).toBe(20)
	expect(math.round(sumi[1].z)).toBe(0)
end)

test("出す数を 2〜3 体のかたまりに分ける", function()
	expect(table.concat(ShubiChuo.wakeru(8, PARAMS), ",")).toBe("3,3,2")
	expect(table.concat(ShubiChuo.wakeru(4, PARAMS), ",")).toBe("2,2")
	expect(table.concat(ShubiChuo.wakeru(1, PARAMS), ",")).toBe("1")
	expect(#ShubiChuo.wakeru(0, PARAMS)).toBe(0)
end)

test("1 体だけ足りない間は待ち、場に少なければ待たない", function()
	expect(ShubiChuo.matsuKa(1, 9, PARAMS)).toBe(true)
	expect(ShubiChuo.matsuKa(2, 8, PARAMS)).toBe(false)
	expect(ShubiChuo.matsuKa(1, 4, PARAMS)).toBe(false)
end)

test("メンバーの近くの場所は使わず、どこも近ければ一番遠い 1 つにする", function()
	local basho = { { x = 0, z = 0 }, { x = 30, z = 0 }, { x = -30, z = 0 } }
	expect(table.concat(ShubiChuo.tsukaeruOf(basho, { { x = 5, z = 0 } }, PARAMS), ",")).toBe("2,3")
	local kakomi = { { x = 0, z = 0 }, { x = 30, z = 0 }, { x = -18, z = 0 } }
	expect(table.concat(ShubiChuo.tsukaeruOf(basho, kakomi, PARAMS), ",")).toBe("3")
	expect(#ShubiChuo.tsukaeruOf(basho, {}, PARAMS)).toBe(3)
end)

test("袋から引くので、続けて同じ場所にならず、一回りで全部の場所が出る", function()
	local fukuro: ShubiChuo.Fukuro = { nokori = {}, mae = nil }
	local mae: number? = nil
	local kazu = { 0, 0, 0, 0, 0 }
	for kai = 1, 50 do
		local ban = ShubiChuo.hiku(fukuro, { 1, 2, 3, 4, 5 }, 5, (kai * 7 % 10) / 10) :: number
		expect(ban ~= mae).toBe(true)
		kazu[ban] += 1
		mae = ban
	end
	for ban = 1, 5 do
		expect(kazu[ban] >= 9).toBe(true)
	end
end)

test("使える場所が 1 つだけならそこを引き、無ければ nil", function()
	local fukuro: ShubiChuo.Fukuro = { nokori = {}, mae = 3 }
	expect(ShubiChuo.hiku(fukuro, { 3 }, 5, 0.5)).toBe(3)
	expect(ShubiChuo.hiku(fukuro, {}, 5, 0.5)).toBe(nil)
end)
