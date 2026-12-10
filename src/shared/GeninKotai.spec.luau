--!strict
local Config = require("./Config")
local GeninKotai = require("./GeninKotai")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local Jittaikaken = require("./Jittaikaken")
local KotaiHaibun = require("./KotaiHaibun")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、半径・距離・上限・割合を固定する。
-- 上限は旧既定の 40 のまま（既定の上限での配分は、名前に「既定」を含むテストで Config.luau の値を使って確かめる）。
-- 共用枠は 0（共用枠の前の f422f7d と同じ配分。窓口の SetKyoyoWaku off）。共用枠のテストは KYOYO で、既定の共用枠のテストは
-- 名前に「既定」を含むテストで DEFAULT_KYOYO_PARAMS を使う
local NO_KYOYO: GeninKotai.Kyoyo = { waku = 0, wariai = 0 }
local PARAMS: GeninKotai.Params = {
	jittaikaken = {
		AppearRadius = 120,
		DisappearRadius = 160,
		Interval = 0.25,
		HomeRadius = 6,
		CorpseLifetime = 3,
	},
	haibun = { GroupDistance = 80 },
	kyoyo = NO_KYOYO,
}
-- 共用枠の仮の値（Config.luau の KyoyoWaku 4・KyoyoWariai 0.2 と同じ数を固定したもの）
local KYOYO: GeninKotai.Kyoyo = { waku = 4, wariai = 0.2 }
-- 共用枠を Config.luau の値にする（kyoyo を省く）
local DEFAULT_KYOYO_PARAMS: GeninKotai.Params = { jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun }
local CAP = 40
local RATE = 0.25
local STEP = 2
local MAX_PER_TICK = 8

local ONE = { { id = "A", x = 0, z = 0 } }

local function teki(id: string, x: number, z: number, heisu: number, present: number?): GeninKotai.ButaiState
	return { id = id, gun = "Tekigun", x = x, z = z, heisu = heisu, present = present or 0 }
end

local function mikata(id: string, x: number, z: number, heisu: number, present: number?): GeninKotai.ButaiState
	return { id = id, gun = "Mikatagun", x = x, z = z, heisu = heisu, present = present or 0 }
end

local function sum(values: { [any]: number }): number
	local total = 0
	for _, value in values do
		total += value
	end
	return total
end

-- 両軍の部隊ごとの目標。味方軍は計画の目標、敵軍は味方軍の押さえている数 held（省くと 0）で決めた目標
local function targetsOf(plan: GeninKotai.WakuPlan, held: { number }?): { [string]: number }
	local targets = table.clone(plan.mikataTargets)
	for id, target in GeninKotai.tekiTargets(plan, held or {}).targets do
		targets[id] = target
	end
	return targets
end

local function planOf(butai: { GeninKotai.ButaiState }, members: { KotaiHaibun.Member }?, cap: number?, rate: number?)
	return GeninKotai.planWaku(butai, members or ONE, cap or CAP, rate or RATE, PARAMS)
end

-- 種を固定した乱数（線形合同法）。0 以上 max 未満の数を返す
local function random(seed: number): (max: number) -> number
	local value = seed
	return function(max: number): number
		value = (value * 1103515245 + 12345) % 2147483648
		return value / 2147483648 * max
	end
end

-- 出す対象・半径・まとまりの数え方（#76・#85 と同じ）

test("近づいた部隊の下忍を、上限まで個体として出す", function()
	local plan = planOf({ teki("b1", 50, 0, 60) })
	expect(targetsOf(plan).b1).toBe(40)
	expect(plan.distances.b1).toBeNear(50)
end)

test("個体の数は部隊の兵数を超えない", function()
	expect(targetsOf(planOf({ teki("b1", 50, 0, 12) })).b1).toBe(12)
	expect(targetsOf(planOf({ mikata("m1", 50, 0, 3) })).m1).toBe(3)
end)

test("出現の半径の外の部隊は出さない", function()
	local plan = planOf({ teki("b1", 121, 0, 30), mikata("m1", 0, 121, 30) })
	expect(targetsOf(plan).b1).toBe(0)
	expect(plan.mikataTargets.m1).toBe(0)
	expect(plan.groupOf.b1).toBe(nil)
	expect(plan.groupOf.m1).toBe(nil)
end)

test(
	"出ている部隊は、消滅の半径より離れるまで残し、離れたら 0 に戻す（両軍）",
	function()
		local inside = planOf({ teki("b1", 150, 0, 30, 8), mikata("m1", 0, 150, 30, 6) })
		expect(inside.mikataTargets.m1).toBe(10)
		expect(targetsOf(inside, { 10 }).b1).toBe(30)
		local outside = planOf({ teki("b1", 161, 0, 30, 8), mikata("m1", 0, 161, 30, 6) })
		expect(outside.mikataTargets.m1).toBe(0)
		expect(targetsOf(outside).b1).toBe(0)
	end
)

test("半径の間を行き来しても、出入りを繰り返さない", function()
	local present = 0
	local changes = 0
	-- 外から近づいて 100 で出し、半径の間（110〜150）を往復してから 170 で離れる
	for _, x in { 170, 130, 100, 110, 150, 110, 150, 170 } do
		local next = targetsOf(planOf({ teki("b1", x, 0, 30, present) })).b1
		if (next > 0) ~= (present > 0) then
			changes += 1
		end
		present = next
	end
	expect(changes).toBe(2)
	expect(present).toBe(0)
end)

test("1人の近くの2部隊には、枠を兵数の比で分ける", function()
	local targets = targetsOf(planOf({ teki("b1", 30, 0, 30), teki("b2", -30, 0, 10) }, ONE, 20))
	expect(targets.b1).toBe(15)
	expect(targets.b2).toBe(5)
	-- 味方軍の目標も、まとまりの中の味方軍の部隊へ兵数の比で分ける（端数は残りの大きい順、同じなら先の部隊）
	local plan = planOf({ mikata("m1", 0, 30, 30), mikata("m2", 0, -30, 10), teki("t1", 30, 0, 60) })
	expect(plan.mikataTargets.m1).toBe(8)
	expect(plan.mikataTargets.m2).toBe(2)
end)

test("離れた2人には、上限を人数の比で分ける", function()
	local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
	local targets = targetsOf(planOf({ teki("b1", 30, 0, 50), teki("b2", 530, 0, 50) }, members))
	expect(targets.b1).toBe(20)
	expect(targets.b2).toBe(20)
end)

test("近くに部隊のいない人の分は、ほかの人の近くの部隊へ回す", function()
	local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
	expect(targetsOf(planOf({ teki("b1", 30, 0, 50) }, members)).b1).toBe(40)
end)

test("兵数 0 の部隊と、メンバーがいないときは出さない", function()
	expect(targetsOf(planOf({ teki("b1", 10, 0, 0) })).b1).toBe(0)
	local nobody = planOf({ teki("b1", 10, 0, 30, 5), mikata("m1", 0, 10, 30, 5) }, {})
	expect(targetsOf(nobody).b1).toBe(0)
	expect(nobody.mikataTargets.m1).toBe(0)
	expect(nobody.distances.b1).toBe(nil)
	expect(#nobody.groups).toBe(0)
end)

-- 枠の分け方

test(
	"1人なら取り分 40・味方軍の上限 10。味方軍が押さえていなければ敵軍は 40、10 体を押さえると 30",
	function()
		local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
		local group = plan.groups[1]
		expect(group.members).toEqual({ "A" })
		expect(group.share).toBe(40)
		expect(group.mikataCap).toBe(10)
		expect(group.mikataHeisu).toBe(40)
		expect(group.tekiHeisu).toBe(60)
		expect(group.demand).toBe(70)
		expect(group.quota).toBe(40)
		expect(group.mikataTarget).toBe(10)
		expect(plan.mikataTargets.m1).toBe(10)
		expect(plan.groupOf).toEqual({ m1 = 1, t1 = 1 })
		expect(GeninKotai.tekiTargets(plan, { 0 }).targets.t1).toBe(40)
		expect(GeninKotai.tekiTargets(plan, { 4 }).targets.t1).toBe(36)
		local full = GeninKotai.tekiTargets(plan, { 10 })
		expect(full.targets.t1).toBe(30)
		expect(full.held).toEqual({ 10 })
		expect(full.quotas).toEqual({ 30 })
	end
)

test(
	"押さえている数は 0 からまとまりの枠 Q までに収める（味方軍の目標より多い分も数える）",
	function()
		local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
		-- 味方軍の目標は 10 だが、視界の中で戻せない個体が多ければ、その分も敵軍の枠から引く
		local over = GeninKotai.tekiTargets(plan, { 25 })
		expect(over.held).toEqual({ 25 })
		expect(over.quotas).toEqual({ 15 })
		expect(over.targets.t1).toBe(15)
		local beyond = GeninKotai.tekiTargets(plan, { 99 })
		expect(beyond.held).toEqual({ 40 })
		expect(beyond.targets.t1).toBe(0)
		local under = GeninKotai.tekiTargets(plan, { -3 })
		expect(under.held).toEqual({ 0 })
		expect(under.targets.t1).toBe(40)
	end
)

test("敵軍の兵数が足りなければ、敵軍の目標は兵数まで", function()
	local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 12) })
	expect(plan.groups[1].quota).toBe(22)
	expect(plan.mikataTargets.m1).toBe(10)
	expect(targetsOf(plan, { 0 }).t1).toBe(12)
	expect(targetsOf(plan, { 10 }).t1).toBe(12)
end)

test("味方軍の部隊の兵数が味方軍の上限より少なければ、残りを敵軍へ回す", function()
	local plan = planOf({ mikata("m1", 0, 50, 4), teki("t1", 0, -50, 60) })
	expect(plan.mikataTargets.m1).toBe(4)
	expect(targetsOf(plan, { 4 }).t1).toBe(36)
	expect(targetsOf(plan, { 0 }).t1).toBe(40)
end)

test(
	"離れた2人で片方にだけ味方軍がいると、味方軍は 5 まで、もう片方の敵軍は押さえている数によらず 20",
	function()
		local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
		local plan = planOf({ mikata("m1", 30, 0, 40), teki("t1", -30, 0, 50), teki("t2", 530, 0, 50) }, members)
		expect(plan.groups[1].share).toBe(20)
		expect(plan.groups[2].share).toBe(20)
		expect(plan.groups[1].mikataCap).toBe(5)
		expect(plan.groups[1].quota).toBe(20)
		expect(plan.groups[2].quota).toBe(20)
		expect(plan.mikataTargets.m1).toBe(5)
		for _, held in { 0, 3, 5 } do
			local targets = targetsOf(plan, { held, 0 })
			expect(targets.t1).toBe(20 - held)
			expect(targets.t2).toBe(20)
		end
	end
)

test("片方のまとまりに味方軍だけ、もう片方に敵軍だけなら、味方軍 5・敵軍 35", function()
	local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
	local plan = planOf({ mikata("m1", 30, 0, 40), teki("t2", 530, 0, 50) }, members)
	expect(plan.groups[1].demand).toBe(5)
	expect(plan.groups[1].quota).toBe(5)
	expect(plan.groups[2].quota).toBe(35)
	expect(plan.mikataTargets.m1).toBe(5)
	expect(targetsOf(plan, { 5, 0 }).t2).toBe(35)
	expect(targetsOf(plan, { 0, 0 }).t2).toBe(35)
end)

test("3人で取り分が 14・13・13 なら、味方軍の上限は切り捨てで 3・3・3", function()
	local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 300, z = 0 }, { id = "C", x = 600, z = 0 } }
	local butai = {}
	for index, member in members do
		table.insert(butai, mikata(`m{index}`, member.x, 30, 40))
		table.insert(butai, teki(`t{index}`, member.x, -30, 50))
	end
	local plan = planOf(butai, members)
	local shares, caps, quotas = {}, {}, {}
	for _, group in plan.groups do
		table.insert(shares, group.share)
		table.insert(caps, group.mikataCap)
		table.insert(quotas, group.quota)
	end
	expect(shares).toEqual({ 14, 13, 13 })
	expect(caps).toEqual({ 3, 3, 3 })
	expect(quotas).toEqual({ 14, 13, 13 })
	local targets = targetsOf(plan, { 3, 3, 3 })
	expect({ targets.m1, targets.m2, targets.m3 }).toEqual({ 3, 3, 3 })
	expect({ targets.t1, targets.t2, targets.t3 }).toEqual({ 11, 10, 10 })
	expect(sum(targets)).toBe(40)
end)

test("離れた4人なら、取り分 10 ずつで味方軍の上限は 2 ずつ", function()
	local members = {
		{ id = "A", x = 0, z = 0 },
		{ id = "B", x = 300, z = 0 },
		{ id = "C", x = 0, z = 300 },
		{ id = "D", x = 300, z = 300 },
	}
	local butai = {}
	for index, member in members do
		table.insert(butai, mikata(`m{index}`, member.x + 20, member.z, 40))
	end
	local plan = planOf(butai, members)
	for index, group in plan.groups do
		expect(group.share).toBe(10)
		expect(group.mikataCap).toBe(2)
		expect(plan.mikataTargets[`m{index}`]).toBe(2)
	end
end)

test(
	"割合が 0 なら味方軍は出さない。割合が 1 なら味方軍は枠の全部までで、敵軍は押さえている数を引いた残り",
	function()
		local butai = { mikata("m1", 0, 50, 60), teki("t1", 0, -50, 60) }
		local none = planOf(butai, ONE, CAP, 0)
		expect(none.mikataTargets.m1).toBe(0)
		expect(targetsOf(none, { 0 }).t1).toBe(40)
		local all = planOf(butai, ONE, CAP, 1)
		expect(all.mikataTargets.m1).toBe(40)
		-- 味方軍が 40 体を押さえたら、両軍の目標の合計は 40
		expect(targetsOf(all, { 40 }).t1).toBe(0)
		-- まだ出ていなければ、敵軍は枠を全部使う（出ている数の合計は fill で枠を超えない）
		expect(targetsOf(all, { 0 }).t1).toBe(40)
	end
)

test(
	"まだ出ていない味方軍の分も、ほかのまとまりへ回す余りからは除く（そのまとまりの枠に残す）",
	function()
		-- A の近くの敵軍は兵数 8 しかなく、余りは B へ回る。A に味方軍が来ると、出ていなくても味方軍の上限 5 を A に残す
		local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
		local without = planOf({ teki("tA", 30, 0, 8), teki("tB", 530, 0, 60) }, members)
		expect(without.groups[1].quota).toBe(8)
		expect(without.groups[2].quota).toBe(32)
		local with = planOf({ mikata("mA", 0, 30, 40), teki("tA", 30, 0, 8), teki("tB", 530, 0, 60) }, members)
		expect(with.groups[1].quota).toBe(13)
		expect(with.groups[2].quota).toBe(27)
		-- 同じまとまりの敵軍は、味方軍が押さえるまで減らさない
		local targets = targetsOf(with, { 0, 0 })
		expect(targets.tA).toBe(8)
		expect(targets.tB).toBe(27)
	end
)

-- 押さえている数・返却の求め・補充の停止・出す順

test(
	"押さえている数は、味方軍の部隊ごとの max(出ている数, min(目標, 出ている数 + 返却の求め)) の合計",
	function()
		local plan = planOf({
			mikata("m1", 0, 30, 30),
			mikata("m2", 0, -30, 10),
			mikata("far", 500, 0, 40),
			teki("t1", 30, 0, 60),
		})
		-- 目標は m1 8・m2 2。遠い味方軍の部隊はまとまりに入らない
		expect(GeninKotai.heldOf(plan, {}, {})).toEqual({ 0 })
		expect(GeninKotai.heldOf(plan, { m1 = 3 }, { m1 = 2 })).toEqual({ 5 })
		expect(GeninKotai.heldOf(plan, { m1 = 6, m2 = 1 }, { m1 = 4, m2 = 4 })).toEqual({ 10 })
		-- 目標より多く出ている部隊（視界の中で戻せない個体）は、出ている数をそのまま数える
		expect(GeninKotai.heldOf(plan, { m1 = 12 }, {})).toEqual({ 12 })
		expect(GeninKotai.heldOf(plan, { m1 = 3, m2 = 6 }, { m1 = 2 })).toEqual({ 11 })
		-- まとまりに入らない部隊と、敵軍の部隊の数は数えない
		expect(GeninKotai.heldOf(plan, { far = 10, t1 = 30 }, { far = 10, t1 = 5 })).toEqual({ 0 })
	end
)

-- 1部隊の求めを決める材料。省いた値は、今出せて、増やす番で、まとまりの味方軍の予算 10
local function requestOf(prev: number?, target: number, present: number, overrides: { [string]: any }?): number?
	local input: GeninKotai.RequestInput = {
		prev = prev,
		target = target,
		present = present,
		spawnable = true,
		budget = 10,
		grow = true,
		step = STEP,
	}
	for key, value in overrides or {} do
		(input :: any)[key] = value
	end
	return GeninKotai.updateRequest(input)
end

test(
	"返却の求めは、今出せて増やす番なら step 増やし、番でなければ保ち、要らなくなったら外す",
	function()
		-- 目標が 0 になったら（部隊が離れたら）取り消し、足りていれば外す（目標より多く出ていても）
		expect(requestOf(4, 0, 0)).toBe(nil)
		expect(requestOf(4, 10, 10)).toBe(nil)
		expect(requestOf(4, 10, 12)).toBe(nil)
		-- 増やす番なら step 増やす
		expect(requestOf(nil, 10, 0)).toBe(2)
		expect(requestOf(2, 10, 0)).toBe(4)
		-- 番でなければ（前の返却が済んでいない・ほかの部隊が増やす）保つ。求めていなければ求めない
		expect(requestOf(4, 10, 0, { grow = false })).toBe(4)
		expect(requestOf(nil, 10, 0, { grow = false })).toBe(nil)
		expect(requestOf(4, 10, 0, { step = 0 })).toBe(4)
		-- 足りない数より多くは求めない
		expect(requestOf(8, 10, 0)).toBe(10)
		expect(requestOf(4, 10, 7)).toBe(3)
		expect(requestOf(nil, 10, 9)).toBe(1)
	end
)

test(
	"今出せない味方軍の部隊の求めは取り下げ、求めはまとまりの味方軍の予算を超えない",
	function()
		-- 周りに視界の外に出せる位置が無ければ、求めていた分も取り下げる（予約として数えない）
		expect(requestOf(4, 10, 0, { spawnable = false })).toBe(nil)
		expect(requestOf(nil, 10, 0, { spawnable = false })).toBe(nil)
		-- まとまりの味方軍の予算が 0（ほかの部隊の多い分が視界の中に残る）なら、位置があっても取り下げる
		expect(requestOf(4, 10, 0, { budget = 0 })).toBe(nil)
		-- 求めは足りない数とまとまりの味方軍の予算の小さい方まで
		expect(requestOf(4, 10, 0, { budget = 3 })).toBe(3)
		expect(requestOf(nil, 10, 0, { budget = 1 })).toBe(1)
		expect(requestOf(2, 10, 0, { budget = 1, grow = false })).toBe(1)
	end
)

test(
	"求めを増やすのは、まとまりの前の返却が済んでいるときの、足りない数の多い1部隊だけ",
	function()
		local plan = planOf({ mikata("m1", 0, 30, 30), mikata("m2", 0, -30, 10), teki("t1", 30, 0, 60) })
		-- 目標は m1 8・m2 2。敵軍の枠は 40、t1 は 40 体出ている
		local empty: GeninKotai.Requests = { counts = {}, members = {} }
		local function always(): boolean
			return true
		end
		local first, notes = GeninKotai.updateRequests(plan, { t1 = 40 }, empty, always, STEP)
		-- 足りない数の多い m1 だけが求める（1回の判断で返すのは step だけ）
		expect(first.counts).toEqual({ m1 = 2 })
		expect(first.members.m1).toEqual({ "A" })
		expect(notes.m1.budget).toBe(10)
		expect(notes.m2.after).toBe(nil)
		-- t1 がまだ返していなければ（40 体のまま）、前の返却が済んでいないので増やさない
		local waiting = GeninKotai.updateRequests(plan, { t1 = 40 }, first, always, STEP)
		expect(waiting.counts).toEqual({ m1 = 2 })
		-- 返し終えたら（38 体）、また 1 部隊だけ増やす
		local grown = GeninKotai.updateRequests(plan, { t1 = 38 }, first, always, STEP)
		expect(grown.counts).toEqual({ m1 = 4 })
		-- 出せなくなった部隊の求めは取り下げ、ほかの部隊が増やす番になる
		local _, withdrawn = GeninKotai.updateRequests(plan, { t1 = 38 }, first, function(id: string): boolean
			return id ~= "m1"
		end, STEP)
		expect(withdrawn.m1.before).toBe(2)
		expect(withdrawn.m1.after).toBe(nil)
		expect(withdrawn.m1.spawnable).toBe(false)
		expect(withdrawn.m2.after).toBe(2)
	end
)

test(
	"ほかの味方軍の部隊の多い分が残り、まとまりの味方軍の予算が 0 なら、求めも補充の停止も無い",
	function()
		local plan = planOf({ mikata("m1", 0, 30, 30), mikata("m2", 0, -30, 10), teki("t1", 30, 0, 60) })
		-- m2 の目標は 2 だが、視界の中で戻せない個体が 10 体残っている（まとまりの味方軍の予算 10 − 10 = 0）
		local requests, notes = GeninKotai.updateRequests(plan, { m2 = 10, t1 = 30 }, {
			counts = { m1 = 4 },
			members = { m1 = { "A" } },
		}, function(): boolean
			return true
		end, STEP)
		expect(requests.counts).toEqual({})
		expect(notes.m1.before).toBe(4)
		expect(notes.m1.budget).toBe(0)
		expect(GeninKotai.hojuStopped(plan, requests.counts)).toEqual({ false })
		-- 多い分は押さえている数に数え、同じまとまりの敵軍の枠から引く
		local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, { m2 = 10 }, requests.counts))
		expect(tekiPlan.held).toEqual({ 10 })
		expect(tekiPlan.targets.t1).toBe(30)
	end
)

test(
	"目標が 0 になった部隊と、メンバーの重ならないまとまりへ移った部隊は、前の求めを残さない",
	function()
		local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
		local plan =
			planOf({ mikata("m1", 530, 0, 40), mikata("far", 250, 400, 40), teki("t2", 500, -30, 60) }, members)
		local function always(): boolean
			return true
		end
		-- m1 は A のまとまりで 4 体を求めていたが、B のまとまりへ移った。far は離れて目標 0 になった
		local requests, notes = GeninKotai.updateRequests(plan, { t2 = 20 }, {
			counts = { m1 = 4, far = 2 },
			members = { m1 = { "A" }, far = { "A" } },
		}, always, STEP)
		expect(notes.m1.before).toBe(nil)
		expect(notes.m1.movedFrom).toEqual({ "A" })
		expect(notes.m1.movedCount).toBe(4)
		expect(requests.counts.m1).toBe(2)
		expect(requests.members.m1).toEqual({ "B" })
		expect(notes.far.before).toBe(2)
		expect(notes.far.target).toBe(0)
		expect(notes.far.after).toBe(nil)
		expect(requests.counts.far).toBe(nil)
	end
)

test("メンバーが1人でも重なれば、同じまとまりが続いているとみなす", function()
	expect(GeninKotai.sharesMember({ "A", "B" }, { "B" })).toBe(true)
	expect(GeninKotai.sharesMember({ "A" }, { "A", "C" })).toBe(true)
	expect(GeninKotai.sharesMember({ "A" }, { "B" })).toBe(false)
	expect(GeninKotai.sharesMember({}, { "A" })).toBe(false)
end)

test("返却を求めている味方軍の部隊がいるまとまりだけ、敵軍の補充を止める", function()
	local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
	local plan = planOf({ mikata("m1", 30, 0, 40), mikata("m2", 530, 0, 40) }, members)
	expect(GeninKotai.hojuStopped(plan, {})).toEqual({ false, false })
	expect(GeninKotai.hojuStopped(plan, { m1 = 2 })).toEqual({ true, false })
	expect(GeninKotai.hojuStopped(plan, { m1 = 0, m2 = 1 })).toEqual({ false, true })
	-- まとまりに入らない部隊の求めは見ない
	expect(GeninKotai.hojuStopped(plan, { other = 3 })).toEqual({ false, false })
end)

-- 戻す個体の候補。item は「部隊 ID@距離」の文字列
local function candidateOf(butai: string, distance: number, label: string?): GeninKotai.ReturnCandidate<string>
	return { item = label or `{butai}@{distance}`, butai = butai, distance = distance }
end

local function itemsOf(picked: { GeninKotai.ReturnCandidate<string> }): { string }
	local result = {}
	for _, candidate in picked do
		table.insert(result, candidate.item)
	end
	return result
end

test(
	"戻す個体は、まとまりの全部隊の個体から遠い順に、戻せる個体だけを数まで選ぶ",
	function()
		local candidates = {
			candidateOf("t1", 30),
			candidateOf("t1", 35),
			candidateOf("t1", 50),
			candidateOf("t2", 40),
			candidateOf("t2", 45),
			candidateOf("t2", 20),
		}
		-- t1 の個体はすべて視界の中でも、t2 の視界の外の個体から遠い順に戻す
		local function outOfView(candidate: GeninKotai.ReturnCandidate<string>): boolean
			return candidate.butai ~= "t1"
		end
		expect(itemsOf(GeninKotai.pickReturns(candidates, 2, outOfView))).toEqual({ "t2@45", "t2@40" })
		-- 戻せる個体が足りなければ、戻せた分だけ
		expect(itemsOf(GeninKotai.pickReturns(candidates, 5, outOfView))).toEqual({ "t2@45", "t2@40", "t2@20" })
		-- すべて戻せるときも、数を超えない
		local function always(): boolean
			return true
		end
		expect(itemsOf(GeninKotai.pickReturns(candidates, 3, always))).toEqual({ "t1@50", "t2@45", "t2@40" })
		expect(#GeninKotai.pickReturns(candidates, 0, always)).toBe(0)
		expect(#GeninKotai.pickReturns({}, 3, always)).toBe(0)
		-- 数だけ選んだら、それより近い個体の判定はしない
		local calls = 0
		GeninKotai.pickReturns(candidates, 1, function(): boolean
			calls += 1
			return true
		end)
		expect(calls).toBe(1)
		-- 同じ距離なら部隊 ID の順、同じ部隊なら渡した順
		local ties = { candidateOf("b", 10), candidateOf("a", 10, "a-1"), candidateOf("a", 10, "a-2") }
		expect(itemsOf(GeninKotai.pickReturns(ties, 3, always))).toEqual({ "a-1", "a-2", "b@10" })
	end
)

test(
	"どんな候補でも、選ぶのは戻せる個体だけで、数を超えず、遠い順で、足りなければ戻せる個体をすべて選ぶ",
	function()
		local nextNumber = random(93)
		for _ = 1, 300 do
			local candidates = {}
			local returnable: { [string]: boolean } = {}
			for index = 1, math.floor(nextNumber(12)) do
				local label = `c{index}`
				table.insert(
					candidates,
					candidateOf(`b{math.floor(nextNumber(3))}`, math.floor(nextNumber(100)), label)
				)
				returnable[label] = nextNumber(2) < 1
			end
			local count = math.floor(nextNumber(10))
			local picked = GeninKotai.pickReturns(candidates, count, function(candidate): boolean
				return returnable[candidate.item]
			end)
			local available = 0
			for _, candidate in candidates do
				if returnable[candidate.item] then
					available += 1
				end
			end
			expect(#picked).toBe(math.min(count, available))
			for index, candidate in picked do
				expect(returnable[candidate.item]).toBe(true)
				if index > 1 then
					expect(picked[index - 1].distance >= candidate.distance).toBe(true)
				end
			end
		end
	end
)

-- fill に渡す spawn。出したい数を記録し、blocked の部隊は出せない（視界の中）として 0 を返す
local function recorder(blocked: { [string]: boolean }?): ({ { id: string, want: number } }, (string, number) -> number)
	local calls = {}
	return calls,
		function(id: string, want: number): number
			table.insert(calls, { id = id, want = want })
			return if blocked and blocked[id] then 0 else want
		end
end

test("出すときは味方軍の足りない部隊が先で、全体の予算を超えない", function()
	local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
	local teki0 = GeninKotai.tekiTargets(plan, { 0 })
	local calls, spawn = recorder()
	local spawned = GeninKotai.fill(plan, teki0, {}, {}, MAX_PER_TICK, spawn)
	expect(calls).toEqual({ { id = "m1", want = 8 } })
	expect(spawned).toEqual({ m1 = 8 })
	-- 予算が残れば敵軍にも出す
	local calls2, spawn2 = recorder()
	GeninKotai.fill(plan, teki0, { m1 = 8 }, {}, MAX_PER_TICK, spawn2)
	expect(calls2).toEqual({ { id = "m1", want = 2 }, { id = "t1", want = 6 } })
end)

test("まとまりの枠の残りより多くは出さず、空いた枠は味方軍に先に回す", function()
	local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
	local teki0 = GeninKotai.tekiTargets(plan, { 0 })
	local calls, spawn = recorder()
	GeninKotai.fill(plan, teki0, { t1 = 38 }, {}, MAX_PER_TICK, spawn)
	expect(calls).toEqual({ { id = "m1", want = 2 } })
end)

test("返却を求めている間は、そのまとまりの敵軍を補充しない", function()
	local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
	local requested = { m1 = 2 }
	local teki2 = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, {}, requested))
	expect(teki2.targets.t1).toBe(38)
	-- 味方軍が視界の中で出せなくても、敵軍には回さない
	local calls, spawn = recorder({ m1 = true })
	GeninKotai.fill(plan, teki2, { t1 = 30 }, requested, MAX_PER_TICK, spawn)
	expect(calls).toEqual({ { id = "m1", want = 8 } })
	-- 求めていなければ、味方軍が出せなかった分を敵軍に回す
	local teki0 = GeninKotai.tekiTargets(plan, { 0 })
	local calls2, spawn2 = recorder({ m1 = true })
	GeninKotai.fill(plan, teki0, { t1 = 30 }, {}, MAX_PER_TICK, spawn2)
	expect(calls2).toEqual({ { id = "m1", want = 8 }, { id = "t1", want = 8 } })
end)

test(
	"tomeNokori なら、返却を求めている間も、味方軍の目標の分を残した枠の空きまでは敵軍へ出す（#203）",
	function()
		-- 枠 40・味方軍の目標 10。敵軍が出るのは 40 − 10 = 30 体まで
		local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
		local requested = { m1 = 2 }
		local teki2 = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, {}, requested))
		-- 敵軍が 30 体いれば、味方軍が出せなくても敵軍には回さない（空いた枠は味方軍に先に回す）
		local calls, spawn = recorder({ m1 = true })
		GeninKotai.fill(plan, teki2, { t1 = 30 }, requested, MAX_PER_TICK, spawn, true)
		expect(calls).toEqual({ { id = "m1", want = 8 } })
		-- 敵軍が 26 体なら 4 体まで、20 体なら 1回の判断の残りまで
		local calls2, spawn2 = recorder({ m1 = true })
		local _, note = GeninKotai.fill(plan, teki2, { t1 = 26 }, requested, MAX_PER_TICK, spawn2, true)
		expect(calls2).toEqual({ { id = "m1", want = 8 }, { id = "t1", want = 4 } })
		expect(note.spawned).toBe(4)
		local calls3, spawn3 = recorder({ m1 = true })
		GeninKotai.fill(plan, teki2, { t1 = 20 }, requested, MAX_PER_TICK, spawn3, true)
		expect(calls3).toEqual({ { id = "m1", want = 8 }, { id = "t1", want = 8 } })
		-- 味方軍が出せるときは味方軍が先で、残りの予算だけが敵軍へ回る
		local calls4, spawn4 = recorder()
		GeninKotai.fill(plan, teki2, { m1 = 6, t1 = 20 }, { m1 = 4 }, MAX_PER_TICK, spawn4, true)
		expect(calls4).toEqual({ { id = "m1", want = 4 }, { id = "t1", want = 4 } })
		-- 目標より多い味方軍の個体（押さえている数が目標より多い）は、その分も残す
		local teki12 = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, { m1 = 12 }, {}))
		local calls5, spawn5 = recorder()
		GeninKotai.fill(plan, teki12, { m1 = 12, t1 = 20 }, {}, MAX_PER_TICK, spawn5, true)
		expect(calls5).toEqual({ { id = "t1", want = 8 } })
		-- 求めが無ければ tomeNokori でも今までと同じ
		local teki0 = GeninKotai.tekiTargets(plan, { 0 })
		local calls6, spawn6 = recorder({ m1 = true })
		GeninKotai.fill(plan, teki0, { t1 = 30 }, {}, MAX_PER_TICK, spawn6, true)
		expect(calls6).toEqual({ { id = "m1", want = 8 }, { id = "t1", want = 8 } })
	end
)

test(
	"tomeNokori なら、味方軍の個体が毎回 1 体足りなくても、敵軍は枠 − 味方軍の目標まで埋まる（#203）",
	function()
		-- 上限 200・味方軍の割合 0.25・共用枠 4（伊賀2 の値）。味方軍は 46 体、敵軍は 154 体まで
		local function mawasu(tomeNokori: boolean): (number, number)
			local butai = {
				mikata("m1", 0, 20, 120),
				teki("t1", 0, -30, 120),
				teki("t2", 20, -30, 120),
			}
			local requests: GeninKotai.Requests = { counts = {}, members = {} }
			for kai = 1, 60 do
				local present: { [string]: number } = {}
				local total = 0
				for _, entry in butai do
					present[entry.id] = entry.present
					total += entry.present
				end
				local plan = GeninKotai.planWaku(
					butai,
					ONE,
					200,
					0.25,
					{ jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = KYOYO }
				)
				requests = GeninKotai.updateRequests(plan, present, requests, function(): boolean
					return true
				end, STEP)
				local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, requests.counts))
				GeninKotai.fill(plan, tekiPlan, present, requests.counts, math.min(8, 200 - total), function(id, want)
					for _, entry in butai do
						if entry.id == id then
							entry.present += want
						end
					end
					return want
				end, tomeNokori)
				-- 交戦で味方軍の個体が 1 体倒れる（最初の 4 秒は倒れない）
				if kai > 8 and butai[1].present > 0 then
					butai[1].present -= 1
					butai[1].heisu -= 1
				end
			end
			return butai[1].present, butai[2].present + butai[3].present
		end
		local mikataMae, tekiMae = mawasu(false)
		local mikataAto, tekiAto = mawasu(true)
		-- 今までの決まりでは、味方軍が埋まるまでと、倒れ始めてからは敵軍が増えない
		expect(mikataMae).toBe(45)
		expect(tekiMae < 60).toBe(true)
		-- tomeNokori では敵軍が 154 体まで埋まり、味方軍の数は変わらない
		expect(mikataAto).toBe(45)
		expect(tekiAto).toBe(154)
	end
)

test(
	"目標より多い味方軍の個体が残る間は、同じまとまりのほかの味方軍の部隊へ出さない",
	function()
		local plan = planOf({ mikata("m1", 0, 30, 30), mikata("m2", 0, -30, 10), teki("t1", 30, 0, 60) })
		local teki0 = GeninKotai.tekiTargets(plan, { 10 })
		-- m2 の目標は 2 だが、視界の中で戻せない個体が 10 体残っている
		local calls, spawn = recorder()
		GeninKotai.fill(plan, teki0, { m2 = 10 }, {}, MAX_PER_TICK, spawn)
		expect(calls).toEqual({ { id = "t1", want = 8 } })
		local calls2, spawn2 = recorder()
		GeninKotai.fill(plan, teki0, { m2 = 5, t1 = 30 }, {}, MAX_PER_TICK, spawn2)
		expect(calls2).toEqual({ { id = "m1", want = 5 } })
	end
)

test("予算は、spawn が出せた数だけを減らす", function()
	local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 300, z = 0 }, { id = "C", x = 600, z = 0 } }
	local plan = planOf({ teki("t1", 0, 30, 50), teki("t2", 300, 30, 50), teki("t3", 600, 30, 50) }, members)
	local teki0 = GeninKotai.tekiTargets(plan, {})
	-- t1 のまとまりは埋まっている。t2 は出せる位置が無いので、予算 3 はそのまま t3 に回る
	local calls, spawn = recorder({ t2 = true })
	local spawned = GeninKotai.fill(plan, teki0, { t1 = 14, t3 = 3 }, {}, 3, spawn)
	expect(calls).toEqual({ { id = "t2", want = 3 }, { id = "t3", want = 3 } })
	expect(spawned).toEqual({ t2 = 0, t3 = 3 })
	expect(GeninKotai.fill(plan, teki0, {}, {}, 0, spawn)).toEqual({})
end)

test(
	"出し方の内訳は、出しに行った数・出した数・出す位置が無く出せなかった数・全体の予算で出しに行かなかった数（#76）",
	function()
		local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 300, z = 0 }, { id = "C", x = 600, z = 0 } }
		local plan = planOf({ teki("t1", 0, 30, 50), teki("t2", 300, 30, 50), teki("t3", 600, 30, 50) }, members)
		local teki0 = GeninKotai.tekiTargets(plan, {})
		-- 上と同じ場面。t2 の 3 は出せず、t3 に 3 を出す。予算 3 で抑えた t2 の残り 10 は、t2 が出せる位置の無い部隊なので
		-- 見送りに数え、t3 の残り 7 だけが予算で出しに行かなかった数
		local _, spawn = recorder({ t2 = true })
		local _, note = GeninKotai.fill(plan, teki0, { t1 = 14, t3 = 3 }, {}, 3, spawn)
		expect(note).toEqual({ want = 6, spawned = 3, miokuri = 13, yosan = 7 })
		-- 予算が尽きた後も spawn は呼ばない
		local calls0, spawn0 = recorder()
		local spawned0, note0 = GeninKotai.fill(plan, teki0, {}, {}, 0, spawn0)
		expect(calls0).toEqual({})
		expect(spawned0).toEqual({})
		expect(note0).toEqual({ want = 0, spawned = 0, miokuri = 0, yosan = 40 })
	end
)

test(
	"全体の予算で出しに行かなかった数は、同じまとまりの部隊どうしで、まとまりの予算を二度数えない（#76）",
	function()
		-- 1人のまとまりの枠 40 を、兵数の比で t1 に 20・t2 に 20。どちらも 0 体で、予算 8 は t1 に使う
		local plan = planOf({ teki("t1", 0, 30, 30), teki("t2", 0, -30, 30) })
		local teki0 = GeninKotai.tekiTargets(plan, {})
		expect(teki0.targets).toEqual({ t1 = 20, t2 = 20 })
		local _, spawn = recorder()
		local spawned, note = GeninKotai.fill(plan, teki0, {}, {}, 8, spawn)
		expect(spawned).toEqual({ t1 = 8 })
		-- t1 の残り 12 と t2 の 20 で、まとまりの予算 40 − 8 = 32 を超えない
		expect(note).toEqual({ want = 8, spawned = 8, miokuri = 0, yosan = 32 })
		-- まとまりの枠の残りが 10 しか無ければ、出しに行かなかった数も 10 − 出した数まで
		local spawned2, note2 = GeninKotai.fill(plan, teki0, { t1 = 15, t2 = 15 }, {}, 4, spawn)
		expect(spawned2).toEqual({ t1 = 4 })
		expect(note2).toEqual({ want = 4, spawned = 4, miokuri = 0, yosan = 6 })
	end
)

test(
	"上限を 48・60・80 に替えても、味方軍の枠は取り分の MikataRate（1人で 12・15・20、離れた2人で 6・7・10 ずつ）で、まとまりの配分は同じ決まり（#76）",
	function()
		local butai = { mikata("m1", 0, 40, 30), teki("t1", 0, -40, 90) }
		for cap, solo in { [40] = 10, [48] = 12, [60] = 15, [80] = 20 } do
			local plan = planOf(butai, nil, cap)
			local group = plan.groups[1]
			expect(group.share).toBe(cap)
			expect(group.mikataCap).toBe(solo)
			expect(group.quota).toBe(cap)
			expect(group.mikataTarget).toBe(solo)
			-- 味方軍が押さえていなければ、敵軍がまとまりの枠を全部使い、押さえた分だけ敵軍の枠が減る
			expect(GeninKotai.tekiTargets(plan, { 0 }).targets.t1).toBe(cap)
			expect(GeninKotai.tekiTargets(plan, { solo }).targets.t1).toBe(cap - solo)
		end
		local pair = { { id = "A", x = 0, z = 0 }, { id = "B", x = 400, z = 0 } }
		local pairButai =
			{ mikata("m1", 0, 40, 30), teki("t1", 0, -40, 90), mikata("m2", 400, 40, 30), teki("t2", 400, -40, 90) }
		for cap, each in { [40] = 5, [48] = 6, [60] = 7, [80] = 10 } do
			local plan = planOf(pairButai, pair, cap)
			expect(#plan.groups).toBe(2)
			for _, group in plan.groups do
				expect(group.share).toBe(cap / 2)
				expect(group.mikataCap).toBe(each)
			end
		end
	end
)

test(
	"既定の上限 160・割合 0.25 では、離れた1人の取り分 160・味方軍の上限 40、2人は 80・20 ずつ、3人は 54・53・53 で 13 ずつ、4人は 40・10 ずつで、両軍の目標の合計は上限ちょうど（#76 の PM判断 2026-10-24 09:38。上限は 2026-11-27 の本人の指示で 80 から 160）。既定の共用枠は 4・4・2・2 で、増援・伏兵のいない間の味方軍の目標は 36・16・11・8（#181 の PM判断 2026-10-24 09:52 の見直し条件）",
	function()
		local p = Config.GeninKotai
		expect(p.MaxKotai).toBe(160)
		expect(p.MikataRate).toBe(0.25)
		-- 人数ごとの、まとまりの順の取り分と味方軍の上限。パーティーの上限の人数まで。
		-- 3人は 160 を割り切れず、端数の 1 は先のまとまりへ足す（KotaiHaibun.split）。味方軍の上限は 54・53 のどちらも
		-- 切り捨てて 13。共用枠は min(4, floor(味方軍の上限 × 0.2)) で、40 と 20 は 4、13 と 10 は 2
		local expected = {
			{ shares = { 160 }, mikataCap = 40, kyoyo = 4 },
			{ shares = { 80, 80 }, mikataCap = 20, kyoyo = 4 },
			{ shares = { 54, 53, 53 }, mikataCap = 13, kyoyo = 2 },
			{ shares = { 40, 40, 40, 40 }, mikataCap = 10, kyoyo = 2 },
		}
		expect(#expected).toBe(Config.Party.MaxMembers)
		for count, case in expected do
			local mikataCap = case.mikataCap
			local members: { KotaiHaibun.Member } = {}
			local butai: { GeninKotai.ButaiState } = {}
			for index = 1, count do
				local x = (index - 1) * 400
				table.insert(members, { id = `P{index}`, x = x, z = 0 })
				-- 1人ずつ、近くに味方軍の部隊（兵数 80）と敵軍の部隊（兵数 180）がいる（どちらも1人の枠より多い）
				table.insert(butai, mikata(`m{index}`, x, 40, 80))
				table.insert(butai, teki(`t{index}`, x, -40, 180))
			end
			local plan = GeninKotai.planWaku(butai, members, p.MaxKotai, p.MikataRate, PARAMS)
			expect(#plan.groups).toBe(count)
			local held = {}
			for index, group in plan.groups do
				expect(group.share).toBe(case.shares[index])
				expect(group.mikataCap).toBe(mikataCap)
				expect(group.quota).toBe(case.shares[index])
				expect(group.mikataTarget).toBe(mikataCap)
				held[index] = group.mikataTarget
			end
			-- 味方軍が目標まで押さえると、敵軍はまとまりの残りで、両軍の目標の合計は上限ちょうど
			local tekiPlan = GeninKotai.tekiTargets(plan, held)
			for index = 1, count do
				expect(plan.mikataTargets[`m{index}`]).toBe(mikataCap)
				expect(tekiPlan.targets[`t{index}`]).toBe(case.shares[index] - mikataCap)
			end
			expect(sum(plan.mikataTargets) + sum(tekiPlan.targets)).toBe(p.MaxKotai)
			-- 既定の共用枠（Config.luau の KyoyoWaku・KyoyoWariai）では、増援・伏兵のいない間の味方軍は味方軍の上限 − 共用枠までで、
			-- 使われていない共用枠は敵軍へ回るので、両軍の目標の合計は上限ちょうどのまま
			local kitei = GeninKotai.planWaku(butai, members, p.MaxKotai, p.MikataRate, DEFAULT_KYOYO_PARAMS)
			local keiHeld = {}
			for index, group in kitei.groups do
				expect(group.mikataCap).toBe(mikataCap)
				expect(group.kyoyo).toBe(case.kyoyo)
				expect(group.mikataTarget).toBe(mikataCap - case.kyoyo)
				keiHeld[index] = group.mikataTarget
			end
			local keiTeki = GeninKotai.tekiTargets(kitei, keiHeld)
			for index = 1, count do
				expect(kitei.mikataTargets[`m{index}`]).toBe(mikataCap - case.kyoyo)
				expect(keiTeki.targets[`t{index}`]).toBe(case.shares[index] - mikataCap + case.kyoyo)
			end
			expect(sum(kitei.mikataTargets) + sum(keiTeki.targets)).toBe(p.MaxKotai)
		end
	end
)

-- 乱数で混ぜた場面

-- 出撃メンバー 1〜4 人と、両軍の部隊（出ている数と返却の求めを含む）を作る
local function randomScene(nextNumber: (number) -> number): (
	{ KotaiHaibun.Member },
	{ GeninKotai.ButaiState },
	{ [string]: number },
	{ [string]: number }
)
	local members = {}
	for index = 1, 1 + math.floor(nextNumber(4)) do
		table.insert(members, { id = `P{index}`, x = nextNumber(600), z = nextNumber(600) })
	end
	local butai: { GeninKotai.ButaiState } = {}
	local present: { [string]: number } = {}
	local requested: { [string]: number } = {}
	for index = 1, math.floor(nextNumber(9)) do
		local gun: Gun.Gun = if nextNumber(2) < 1 then "Mikatagun" else "Tekigun"
		local id = `{if gun == "Mikatagun" then "m" else "t"}{index}`
		local count = math.floor(nextNumber(12))
		table.insert(butai, {
			id = id,
			gun = gun,
			x = nextNumber(600),
			z = nextNumber(600),
			heisu = math.floor(nextNumber(45)),
			present = count,
		})
		present[id] = count
		if gun == "Mikatagun" and nextNumber(2) < 1 then
			requested[id] = math.floor(nextNumber(12))
		end
	end
	return members, butai, present, requested
end

test(
	"どんな場面でも、両軍の目標の合計は上限以下、まとまりごとに枠以下、味方軍は上限以下、部隊は兵数以下",
	function()
		local nextNumber = random(82)
		for _ = 1, 400 do
			local members, butai, present, requested = randomScene(nextNumber)
			local cap = math.floor(nextNumber(60))
			local rate = if nextNumber(2) < 1 then RATE else nextNumber(1)
			local plan = GeninKotai.planWaku(butai, members, cap, rate, PARAMS)
			local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, requested))
			local aOf = {}
			local shareSum, quotaSum, heldSum = 0, 0, 0
			for index, group in plan.groups do
				shareSum += group.share
				quotaSum += group.quota
				heldSum += tekiPlan.held[index]
				aOf[index] = group.mikataTarget
				expect(group.mikataCap).toBe(math.floor(group.share * rate + 1e-9))
				expect(group.quota <= group.demand).toBe(true)
				expect(group.demand).toBe(group.tekiHeisu + math.min(group.mikataHeisu, group.mikataCap))
				-- 味方軍の目標の合計は a で、a は味方軍の上限と枠を超えない
				local mikataSum = 0
				for _, id in group.mikataButai do
					mikataSum += plan.mikataTargets[id]
				end
				expect(mikataSum).toBe(group.mikataTarget)
				expect(group.mikataTarget <= group.mikataCap and group.mikataTarget <= group.quota).toBe(true)
				-- 押さえている数と敵軍の目標の合計は枠を超えない
				local tekiSum = 0
				for _, id in group.tekiButai do
					tekiSum += tekiPlan.targets[id]
				end
				expect(tekiPlan.held[index] >= 0 and tekiPlan.held[index] <= group.quota).toBe(true)
				expect(tekiPlan.held[index] + tekiSum <= group.quota).toBe(true)
				expect(tekiPlan.quotas[index]).toBe(group.quota - tekiPlan.held[index])
			end
			expect(shareSum).toBe(if #members > 0 then cap else 0)
			expect(quotaSum <= cap).toBe(true)
			expect(heldSum + sum(tekiPlan.targets) <= cap).toBe(true)
			-- 味方軍の目標の合計は、全体の上限 × 割合の切り捨てを超えない
			expect(sum(plan.mikataTargets) <= math.floor(cap * rate + 1e-9)).toBe(true)
			-- 味方軍が目標まで押さえたときの両軍の目標の合計は上限を超えない
			local full = GeninKotai.tekiTargets(plan, aOf)
			expect(sum(plan.mikataTargets) + sum(full.targets) <= cap).toBe(true)
			for _, entry in butai do
				local target = if entry.gun == "Mikatagun"
					then plan.mikataTargets[entry.id]
					else tekiPlan.targets[entry.id]
				expect(target >= 0 and target <= entry.heisu and target == math.floor(target)).toBe(true)
				if plan.groupOf[entry.id] == nil then
					expect(target).toBe(0)
				end
			end
		end
	end
)

test(
	"どんな場面でも、出すときは枠・味方軍の目標・全体の予算を超えず、補充を止めたまとまりの敵軍に出さない",
	function()
		local nextNumber = random(85)
		for _ = 1, 400 do
			local members, butai, present, requested = randomScene(nextNumber)
			local plan = GeninKotai.planWaku(butai, members, CAP, RATE, PARAMS)
			local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, requested))
			local stopped = GeninKotai.hojuStopped(plan, requested)
			local budget = math.floor(nextNumber(12))
			local after = table.clone(present)
			local spawned = GeninKotai.fill(plan, tekiPlan, present, requested, budget, function(id, want)
				-- 出せる位置が足りないこともある
				local count = math.floor(nextNumber(want + 1))
				after[id] = (after[id] or 0) + count
				return count
			end)
			expect(sum(spawned) <= budget).toBe(true)
			for index, group in plan.groups do
				local before, now, mikataBefore, mikataNow = 0, 0, 0, 0
				for _, id in group.mikataButai do
					before += present[id] or 0
					now += after[id] or 0
					mikataBefore += present[id] or 0
					mikataNow += after[id] or 0
					expect((after[id] or 0) <= math.max(plan.mikataTargets[id], present[id] or 0)).toBe(true)
				end
				for _, id in group.tekiButai do
					before += present[id] or 0
					now += after[id] or 0
					expect((after[id] or 0) <= math.max(tekiPlan.targets[id], present[id] or 0)).toBe(true)
					if stopped[index] then
						expect(spawned[id] or 0).toBe(0)
					end
				end
				expect(now <= math.max(group.quota, before)).toBe(true)
				expect(mikataNow <= math.max(group.mikataTarget, mikataBefore)).toBe(true)
			end
		end
	end
)

test(
	"味方軍の部隊がいなければ、敵軍の目標は #85 の配分を兵数の比で分けたものと同じ",
	function()
		local nextNumber = random(76)
		local jittaikaken = PARAMS.jittaikaken :: Config.JittaikakenSection
		for _ = 1, 200 do
			local members, butai = randomScene(nextNumber)
			local tekigun = {}
			local eligible = {}
			for _, entry in butai do
				if entry.gun == "Tekigun" then
					table.insert(tekigun, entry)
					local distance = Jittaikaken.nearestDistance({ x = entry.x, z = entry.z }, members)
					if entry.heisu > 0 and Jittaikaken.shouldAppear(entry.present > 0, distance, jittaikaken) then
						table.insert(eligible, { id = entry.id, x = entry.x, z = entry.z, heisu = entry.heisu })
					end
				end
			end
			local cap = math.floor(nextNumber(60))
			local plan = GeninKotai.planWaku(tekigun, members, cap, RATE, PARAMS)
			local targets = GeninKotai.tekiTargets(plan, {}).targets
			local expected: { [string]: number } = {}
			for _, entry in tekigun do
				expected[entry.id] = 0
			end
			local heisuOf = {}
			for _, entry in eligible do
				heisuOf[entry.id] = entry.heisu
			end
			for _, group in KotaiHaibun.allocate(members, cap, eligible, { GroupDistance = 80, Reach = 160 }) do
				local weights = {}
				for _, id in group.butai do
					table.insert(weights, heisuOf[id])
				end
				for position, share in KotaiHaibun.split(weights, weights, group.quota) do
					expected[group.butai[position]] = share
				end
			end
			expect(targets).toEqual(expected)
		end
	end
)

test(
	"あるまとまりの味方軍が押さえている数は、ほかのまとまりの敵軍の目標を変えない",
	function()
		local nextNumber = random(90)
		for _ = 1, 200 do
			local members, butai = randomScene(nextNumber)
			local plan = GeninKotai.planWaku(butai, members, CAP, RATE, PARAMS)
			local base = GeninKotai.tekiTargets(plan, {}).targets
			for index, group in plan.groups do
				local held = {}
				held[index] = group.mikataTarget
				local targets = GeninKotai.tekiTargets(plan, held).targets
				for id, target in targets do
					if plan.groupOf[id] ~= index then
						expect(target).toBe(base[id])
					end
				end
			end
		end
	end
)

-- 判断を進める小さな模擬。GeninKotaiService の tick と同じ順に、計画・返却の求め・戻す・出すを進め、
-- 出し入れしてよいか・味方軍の枠のために戻してよいかは、サービスと同じ GeninKotai の関数（canPop・returnCounts・
-- pickGroupReturns）で決める。
-- - seen の部隊は、個体と周りが出撃メンバーの視界の中で、メンバーから PopDistance 以内（戻すことも出すこともできない）
-- - farSeen の部隊は、視界の中だが、メンバー全員から PopDistance より遠い（出し入れの決まりでは出し入れできるが、
--   味方軍の枠を空けるためには戻さない）
-- - zoen の部隊は、将へ走る増援の部隊（#181）。視界の中でも煙玉で出せる（GeninKotai.kemuriOf）。maeNoKimari なら、目標と出す順を
--   先にせず、戻すときも後に見ず、返却を求める「今出せるか」に煙玉を数えない（#181 の PM判断 2026-10-23 17:45 の前の決まり。
--   出すときの煙玉は前から使っている）
-- - kishu の部隊は、奇襲の戦いの間の伏兵部隊（#181・#113）。目標と出す順を先にし、味方軍なら共用枠を使える。煙玉では出さない
-- - kyoyo は共用枠の決まり（省くと 0。共用枠の前と同じ）

type SimButai = { id: string, gun: Gun.Gun, x: number, z: number, heisu: number, present: number }

-- 模擬の上限・味方軍の割合・返却の求めの増やし方・1回の判断で出す上限
type SimSettei = { cap: number, rate: number, step: number, maxPerTick: number }

type Sim = {
	members: { KotaiHaibun.Member },
	butai: { SimButai },
	seen: { [string]: boolean },
	farSeen: { [string]: boolean },
	requests: GeninKotai.Requests,
	-- 省くと、固定の CAP・RATE・STEP・MAX_PER_TICK
	settei: SimSettei?,
	zoen: { [string]: boolean },
	maeNoKimari: boolean?,
	kishu: { [string]: boolean },
	kyoyo: GeninKotai.Kyoyo?,
}

-- 1回の判断で、まとまりの敵軍の個体を戻したときの様子（模擬の確かめ用）
type SimReturn = {
	normal: number,
	reclaim: number,
	-- 戻した数と、そのうち reclaim で戻した数
	picked: number,
	reclaimed: number,
	-- 戻した個体のうち、視界の中（seen か farSeen）の個体の数と、視界の中で近い（seen）個体の数
	onScreen: number,
	near: number,
}

local function newSim(members: { KotaiHaibun.Member }, butai: { SimButai }): Sim
	return {
		members = members,
		butai = butai,
		seen = {},
		farSeen = {},
		requests = { counts = {}, members = {} },
		zoen = {},
		kishu = {},
	}
end

-- 部隊の個体と周りが、出撃メンバーの視界にかかるか
local function simSeen(sim: Sim, id: string): boolean
	return sim.seen[id] == true or sim.farSeen[id] == true
end

-- 部隊の個体と周りが、メンバー全員から PopDistance より遠いか（視界の外の部隊は、遠さによらず出し入れできる）
local function simFar(sim: Sim, id: string): boolean
	return not sim.seen[id]
end

-- 出し入れしてよいか（サービスの popSafe と同じ決まり）
local function simCanPop(sim: Sim, id: string): boolean
	return GeninKotai.canPop(simSeen(sim, id), simFar(sim, id))
end

-- 部隊が将へ走る増援の部隊で、目標と出す順と戻す順を先・後にする決まりを使うか
local function simZoen(sim: Sim, id: string): boolean?
	return if sim.zoen[id] and not sim.maeNoKimari then true else nil
end

-- 個体を出せる位置があるか（出し入れしてよいか、増援の部隊なら視界の中の煙玉）
local function simCanSpawn(sim: Sim, id: string): boolean
	return simCanPop(sim, id) or GeninKotai.kemuriOf(false, sim.zoen[id] == true) ~= nil
end

local function simButai(sim: Sim, id: string): SimButai
	for _, entry in sim.butai do
		if entry.id == id then
			return entry
		end
	end
	error(`部隊 {id} がいない`)
end

local function simTotal(sim: Sim): number
	local total = 0
	for _, entry in sim.butai do
		total += entry.present
	end
	return total
end

-- 1回の判断。判断の後の計画と、まとまりごとの補充の停止と、まとまりごとの敵軍の個体を戻した様子を返す
local function simStep(sim: Sim): (GeninKotai.WakuPlan, { boolean }, { SimReturn })
	local states: { GeninKotai.ButaiState } = {}
	local present: { [string]: number } = {}
	for _, entry in sim.butai do
		table.insert(states, {
			id = entry.id,
			gun = entry.gun,
			x = entry.x,
			z = entry.z,
			heisu = entry.heisu,
			present = entry.present,
			zoen = simZoen(sim, entry.id),
			kishu = if sim.kishu[entry.id] then true else nil,
		})
		present[entry.id] = entry.present
	end
	local settei = sim.settei or { cap = CAP, rate = RATE, step = STEP, maxPerTick = MAX_PER_TICK }
	local params = if sim.kyoyo
		then { jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = sim.kyoyo }
		else PARAMS
	local plan = GeninKotai.planWaku(states, sim.members, settei.cap, settei.rate, params)
	-- 出せる位置は、出し入れしてよい部隊にだけある（視界の中で近い部隊には無い）。増援の部隊は視界の中の煙玉も数える
	-- （前の決まりでは数えない）
	sim.requests = GeninKotai.updateRequests(plan, present, sim.requests, function(id: string): boolean
		return if sim.maeNoKimari then simCanPop(sim, id) else simCanSpawn(sim, id)
	end, settei.step)
	local requests = sim.requests.counts
	local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, requests))
	-- 目標より多い個体を戻す（サービスの returnExcess と同じ）。味方軍の部隊と、まとまりに入らない敵軍の部隊は、部隊ごとに
	-- 出し入れの決まり（canPop）で戻す。まとまりに入る敵軍は、まとまりの全部隊の個体を遠い順に並べ、味方軍によらない分は
	-- canPop で、味方軍の枠を空ける分は視界の外の個体だけを戻す（returnCounts・pickGroupReturns）。
	-- 模擬の個体は、部隊の位置にいるとみなす
	for _, entry in sim.butai do
		if entry.gun == "Mikatagun" or plan.groupOf[entry.id] == nil then
			local target = if entry.gun == "Mikatagun" then plan.mikataTargets[entry.id] else tekiPlan.targets[entry.id]
			if entry.present > target and simCanPop(sim, entry.id) then
				entry.present = target
			end
		end
	end
	local returns: { SimReturn } = {}
	for index, group in plan.groups do
		local groupPresent = 0
		local candidates: { GeninKotai.ReturnCandidate<SimButai> } = {}
		for _, id in group.tekiButai do
			local entry = simButai(sim, id)
			groupPresent += entry.present
			for _ = 1, entry.present do
				table.insert(
					candidates,
					{ item = entry, butai = id, distance = plan.distances[id], zoen = simZoen(sim, id) }
				)
			end
		end
		local normal, reclaim = GeninKotai.returnCounts(plan, tekiPlan, index, groupPresent, 0)
		local picked, reclaimed = GeninKotai.pickGroupReturns(candidates, normal, reclaim, function(candidate): boolean
			return simSeen(sim, candidate.butai)
		end, function(candidate): boolean
			return simFar(sim, candidate.butai)
		end)
		local report: SimReturn =
			{ normal = normal, reclaim = reclaim, picked = #picked, reclaimed = reclaimed, onScreen = 0, near = 0 }
		for _, candidate in picked do
			candidate.item.present -= 1
			if simSeen(sim, candidate.butai) then
				report.onScreen += 1
			end
			if sim.seen[candidate.butai] then
				report.near += 1
			end
		end
		returns[index] = report
	end
	local after: { [string]: number } = {}
	for _, entry in sim.butai do
		after[entry.id] = entry.present
	end
	local budget = math.min(settei.maxPerTick, settei.cap - simTotal(sim))
	GeninKotai.fill(plan, tekiPlan, after, requests, budget, function(id, want)
		if not simCanSpawn(sim, id) then
			return 0
		end
		simButai(sim, id).present += want
		return want
	end)
	expect(simTotal(sim) <= settei.cap).toBe(true)
	return plan, GeninKotai.hojuStopped(plan, requests), returns
end

local function simKill(sim: Sim, id: string, count: number)
	local entry = simButai(sim, id)
	entry.present -= count
	entry.heisu -= count
end

-- 部隊ごとの出ている数
local function presentOf(sim: Sim): { [string]: number }
	local result = {}
	for _, entry in sim.butai do
		result[entry.id] = entry.present
	end
	return result
end

test("模擬: 味方軍が視界の中で出せない間は、敵軍を減らさず 40 体まで出す", function()
	local sim = newSim(ONE, {
		{ id = "M", gun = "Mikatagun", x = 0, z = 60, heisu = 40, present = 0 },
		{ id = "T", gun = "Tekigun", x = 0, z = -60, heisu = 60, present = 0 },
	})
	sim.seen.M = true
	for _ = 1, 6 do
		local _, stopped = simStep(sim)
		expect(stopped).toEqual({ false })
	end
	expect(presentOf(sim)).toEqual({ M = 0, T = 40 })
	expect(sim.requests.counts.M).toBe(nil)
end)

test(
	"模擬: 視界の外に出せるようになると、敵軍から step ずつ枠を返させて味方軍を出す",
	function()
		local sim = newSim(ONE, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 110, heisu = 40, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 60, present = 40 },
		})
		local history = {}
		for _ = 1, 6 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		-- 求めは 2 のまま。出た味方軍の分だけ押さえている数が増えるので、1回の判断で返すのは 2 体ずつ
		expect(history).toEqual({
			{ M = 2, T = 38 },
			{ M = 4, T = 36 },
			{ M = 6, T = 34 },
			{ M = 8, T = 32 },
			{ M = 10, T = 30 },
			{ M = 10, T = 30 },
		})
		expect(sim.requests.counts.M).toBe(nil)
	end
)

test(
	"模擬: 既定の値（上限 160・割合 0.25・返却 2）で共用枠を切ると（SetKyoyoWaku off）、1人の近くの敵軍が上限まで出ていると、味方軍は 2 体ずつ返させて 40 体まで出て敵軍は 120 体になり、撃破で空いた枠は味方軍に先に回る（#76 の PM判断 2026-10-24 09:38。上限は 2026-11-27 の本人の指示で 80 から 160）",
	function()
		local p = Config.GeninKotai
		local sim = newSim(ONE, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 110, heisu = 80, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 240, present = 160 },
		})
		sim.settei = { cap = p.MaxKotai, rate = p.MikataRate, step = p.MikataReclaimStep, maxPerTick = p.MaxPerTick }
		local history = {}
		for _ = 1, 21 do
			simStep(sim)
			table.insert(history, presentOf(sim))
			-- 両軍の合計は上限を、味方軍は 1人の味方軍の枠を超えない
			expect(sim.butai[1].present + sim.butai[2].present <= p.MaxKotai).toBe(true)
			expect(sim.butai[1].present <= math.floor(p.MaxKotai * p.MikataRate + 1e-9)).toBe(true)
		end
		-- 味方軍の目標 40 は step の倍数なので、20 回の判断で 2 体ずつ返させて届く（{ M = 2, T = 158 } から
		-- { M = 40, T = 120 } まで。21 回目は変わらない）
		local kitai = {}
		for kai = 1, 21 do
			local m = math.min(kai * 2, 40)
			table.insert(kitai, { M = m, T = 160 - m })
		end
		expect(kitai[1]).toEqual({ M = 2, T = 158 })
		expect(kitai[20]).toEqual({ M = 40, T = 120 })
		expect(kitai[21]).toEqual({ M = 40, T = 120 })
		expect(history).toEqual(kitai)
		expect(sim.requests.counts.M).toBe(nil)
		-- 両軍の個体が倒れたら兵数も減る。空いた枠は味方軍に先に回り（その判断では敵軍を補充しない）、次の判断で敵軍が戻る
		simKill(sim, "T", 5)
		simKill(sim, "M", 3)
		local _, stopped = simStep(sim)
		expect(stopped).toEqual({ true })
		expect(presentOf(sim)).toEqual({ M = 40, T = 115 })
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 40, T = 120 })
		expect(simButai(sim, "M").heisu).toBe(77)
		expect(simButai(sim, "T").heisu).toBe(235)
	end
)

test(
	"模擬: 上限を 60（10/24 までの既定。窓口の SetMaxKotai 60）にして共用枠を切ると、1人の近くの敵軍が上限まで出ていても、味方軍は 2 体ずつ返させて 15 体まで出て敵軍は 45 体になり、撃破で空いた枠は味方軍に先に回る",
	function()
		local sim = newSim(ONE, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 110, heisu = 40, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 90, present = 60 },
		})
		sim.settei = { cap = 60, rate = RATE, step = STEP, maxPerTick = MAX_PER_TICK }
		local history = {}
		for _ = 1, 9 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		-- 味方軍の目標 15 は step の倍数でないので、最後の判断は 1 体だけ返す
		expect(history).toEqual({
			{ M = 2, T = 58 },
			{ M = 4, T = 56 },
			{ M = 6, T = 54 },
			{ M = 8, T = 52 },
			{ M = 10, T = 50 },
			{ M = 12, T = 48 },
			{ M = 14, T = 46 },
			{ M = 15, T = 45 },
			{ M = 15, T = 45 },
		})
		expect(sim.requests.counts.M).toBe(nil)
		-- 両軍の個体が倒れたら兵数も減る。空いた枠は味方軍に先に回り（その判断では敵軍を補充しない）、次の判断で敵軍が戻る
		simKill(sim, "T", 5)
		simKill(sim, "M", 3)
		local _, stopped = simStep(sim)
		expect(stopped).toEqual({ true })
		expect(presentOf(sim)).toEqual({ M = 15, T = 40 })
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 15, T = 45 })
		expect(simButai(sim, "M").heisu).toBe(37)
		expect(simButai(sim, "T").heisu).toBe(85)
	end
)

test(
	"模擬: 片方の敵軍の部隊だけが視界の中なら、もう片方の視界の外の個体から返し、味方軍は待たずに出る",
	function()
		-- T1 は視界の中で戦っていて、T2 は遠くで控える（視界によらず出し入れできる）
		local sim = newSim(ONE, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 400, heisu = 40, present = 0 },
			{ id = "T1", gun = "Tekigun", x = 0, z = -30, heisu = 30, present = 0 },
			{ id = "T2", gun = "Tekigun", x = 110, z = 0, heisu = 30, present = 0 },
		})
		for _ = 1, 5 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ M = 0, T1 = 20, T2 = 20 })
		sim.seen.T1 = true
		simButai(sim, "M").z = 110
		local history = {}
		for _ = 1, 6 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		-- T1 の目標は 15 まで下がるが、視界の中の T1 は消さず、T2 から目標より多く返す
		expect(history).toEqual({
			{ M = 2, T1 = 20, T2 = 18 },
			{ M = 4, T1 = 20, T2 = 16 },
			{ M = 6, T1 = 20, T2 = 14 },
			{ M = 8, T1 = 20, T2 = 12 },
			{ M = 10, T1 = 20, T2 = 10 },
			{ M = 10, T1 = 20, T2 = 10 },
		})
		expect(sim.requests.counts.M).toBe(nil)
	end
)

-- 視界の中で戦っている T1 と T2 が 20 体ずつ出たところへ、味方軍の部隊 M が近づく。
-- まとまりの敵軍の個体はすべて視界の中で戻せないので、味方軍は出られずに待つ。求めは 2 のまま増えない
local function waitingSim(): Sim
	local sim = newSim(ONE, {
		{ id = "M", gun = "Mikatagun", x = 0, z = 400, heisu = 40, present = 0 },
		{ id = "T1", gun = "Tekigun", x = 0, z = -30, heisu = 30, present = 0 },
		{ id = "T2", gun = "Tekigun", x = 30, z = -30, heisu = 30, present = 0 },
	})
	for _ = 1, 5 do
		simStep(sim)
	end
	expect(presentOf(sim)).toEqual({ M = 0, T1 = 20, T2 = 20 })
	sim.seen.T1 = true
	sim.seen.T2 = true
	simButai(sim, "M").z = 110
	local stopped
	for _ = 1, 6 do
		_, stopped = simStep(sim)
		expect(sim.requests.counts.M).toBe(2)
	end
	expect(presentOf(sim)).toEqual({ M = 0, T1 = 20, T2 = 20 })
	expect(stopped).toEqual({ true })
	return sim
end

test(
	"模擬: 敵軍を戻せない間は味方軍が待って補充を止め、撃破で空いた枠は味方軍に先に回り、視界の外で残りが返る",
	function()
		local sim = waitingSim()
		-- 待っている間は、判断を重ねても視界の中の敵軍を消さず、求めも増やさない
		for _ = 1, 4 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ M = 0, T1 = 20, T2 = 20 })
		expect(sim.requests.counts.M).toBe(2)

		-- T1 を3体倒すと、空いた枠は味方軍に回り、敵軍は補充しない。倒して前の返却が済んだので、求めは1段だけ増える
		simKill(sim, "T1", 3)
		local _, stopped = simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 3, T1 = 17, T2 = 20 })
		expect(sim.requests.counts.M).toBe(4)
		expect(stopped).toEqual({ true })
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 3, T1 = 17, T2 = 20 })
		expect(sim.requests.counts.M).toBe(4)

		-- 視界の外を向くと、遠い T2 の個体から返し、味方軍が目標まで出る。部隊ごとの目標とずれても補充はしない
		sim.seen.T1 = false
		sim.seen.T2 = false
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 7, T1 = 17, T2 = 16 })
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 10, T1 = 17, T2 = 13 })
		_, stopped = simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 10, T1 = 17, T2 = 13 })
		expect(sim.requests.counts.M).toBe(nil)
		expect(stopped).toEqual({ false })
	end
)

test(
	"模擬: 待っている間に味方軍の部隊が離れたら、求めを消し、視界の外になった敵軍を補充する",
	function()
		local sim = waitingSim()
		simKill(sim, "T1", 3)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 3, T1 = 17, T2 = 20 })
		simButai(sim, "M").z = 400
		local _, stopped = simStep(sim)
		expect(sim.requests.counts.M).toBe(nil)
		expect(stopped).toEqual({ false })
		expect(presentOf(sim)).toEqual({ M = 0, T1 = 17, T2 = 20 })
		-- 視界の中の間は出せず、視界の外になったら枠まで補充する
		sim.seen.T1 = false
		sim.seen.T2 = false
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 0, T1 = 19, T2 = 21 })
	end
)

test(
	"模擬: 味方軍の部隊の兵数が減って、目標が出ている数まで下がったら求めを外す",
	function()
		local sim = waitingSim()
		simKill(sim, "T1", 3)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 3, T1 = 17, T2 = 20 })
		-- 交戦などで兵数が出ている数まで減ると、目標も出ている数に下がり、足りない数が 0 になる
		simButai(sim, "M").heisu = 3
		local _, stopped = simStep(sim)
		expect(sim.requests.counts.M).toBe(nil)
		expect(stopped).toEqual({ false })
		expect(presentOf(sim)).toEqual({ M = 3, T1 = 17, T2 = 20 })
	end
)

test(
	"模擬: 求めた後に味方軍の周りが視界の中になると求めを取り下げ、倒された敵軍を補充する（減り続けない）",
	function()
		local sim = newSim(ONE, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 110, heisu = 40, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 200, present = 40 },
		})
		simStep(sim)
		expect(presentOf(sim)).toEqual({ M = 2, T = 38 })
		expect(sim.requests.counts.M).toBe(2)
		-- M の周りが視界の中になり、出せなくなる。その後も T を 2 体ずつ倒し続ける
		sim.seen.M = true
		for _ = 1, 6 do
			simKill(sim, "T", 2)
			local _, stopped = simStep(sim)
			expect(sim.requests.counts.M).toBe(nil)
			expect(stopped).toEqual({ false })
			expect(presentOf(sim)).toEqual({ M = 2, T = 38 })
		end
		-- また出せるようになったら、step から積み直す
		sim.seen.M = false
		simStep(sim)
		expect(sim.requests.counts.M).toBe(2)
		expect(presentOf(sim)).toEqual({ M = 4, T = 36 })
	end
)

test(
	"模擬: 同じまとまりのほかの味方軍の多い分が視界の中に残る間は、求めを出さず、敵軍の補充も止めない",
	function()
		-- m2 の目標は 2 だが、10 体が視界の中で戻せない。m1 は出せる位置があっても、まとまりの味方軍の枠に空きが無い
		local sim = newSim(ONE, {
			{ id = "m1", gun = "Mikatagun", x = 0, z = 110, heisu = 30, present = 0 },
			{ id = "m2", gun = "Mikatagun", x = 0, z = 30, heisu = 10, present = 10 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 200, present = 30 },
		})
		sim.seen.m2 = true
		for round = 1, 6 do
			if round > 2 then
				simKill(sim, "T", 2)
			end
			local _, stopped = simStep(sim)
			expect(sim.requests.counts.m1).toBe(nil)
			expect(stopped).toEqual({ false })
			-- 多い分は押さえている数に数え、T は枠 30 まで補充する
			expect(presentOf(sim)).toEqual({ m1 = 0, m2 = 10, T = 30 })
		end
	end
)

test(
	"模擬: 視界の中に多い味方軍が残っても、同じまとまりの敵軍が返し、ほかのまとまりの敵軍は枠まで出る",
	function()
		local sim = newSim({ { id = "A", x = 0, z = 0 } }, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 30, heisu = 40, present = 0 },
			{ id = "TA", gun = "Tekigun", x = 0, z = -110, heisu = 60, present = 0 },
			{ id = "TB", gun = "Tekigun", x = 500, z = -110, heisu = 60, present = 0 },
		})
		for _ = 1, 8 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ M = 10, TA = 30, TB = 0 })
		-- 離れた B が入ると A の取り分は 20、味方軍の目標は 5 に下がるが、M の 10 体は視界の中で戻せない
		table.insert(sim.members, { id = "B", x = 500, z = 0 })
		sim.seen.M = true
		local plan
		for _ = 1, 3 do
			plan = simStep(sim)
		end
		expect(plan.mikataTargets.M).toBe(5)
		-- A の視界の外の TA が多い分も返し（敵軍の枠 20 − 10）、B の TB は枠 20 まで出る
		expect(presentOf(sim)).toEqual({ M = 10, TA = 10, TB = 20 })
	end
)

test(
	"模擬: 敵軍を返せない間に待った後、返せるようになっても1回の判断で返すのは step ずつ",
	function()
		local sim = newSim(ONE, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 110, heisu = 40, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -30, heisu = 60, present = 40 },
		})
		sim.seen.T = true
		for _ = 1, 6 do
			simStep(sim)
		end
		expect(sim.requests.counts.M).toBe(2)
		expect(presentOf(sim)).toEqual({ M = 0, T = 40 })
		sim.seen.T = false
		local returned = {}
		for _ = 1, 6 do
			local before = simButai(sim, "T").present
			simStep(sim)
			table.insert(returned, before - simButai(sim, "T").present)
		end
		expect(returned).toEqual({ 2, 2, 2, 2, 2, 0 })
		expect(presentOf(sim)).toEqual({ M = 10, T = 30 })
	end
)

test(
	"模擬: 離れた2人で片方にだけ味方軍が来ても、もう片方の敵軍は 20 体のまま",
	function()
		local sim = newSim({ { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 400, heisu = 40, present = 0 },
			{ id = "TA", gun = "Tekigun", x = 0, z = -110, heisu = 60, present = 0 },
			{ id = "TB", gun = "Tekigun", x = 500, z = -110, heisu = 60, present = 0 },
		})
		for _ = 1, 5 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ M = 0, TA = 20, TB = 20 })
		simButai(sim, "M").z = 110
		for _ = 1, 5 do
			simStep(sim)
			expect(simButai(sim, "TB").present).toBe(20)
		end
		expect(presentOf(sim)).toEqual({ M = 5, TA = 15, TB = 20 })
	end
)

test(
	"模擬: 待っている味方軍の部隊が別のまとまりへ移っても、移った先の敵軍は step ずつ返す",
	function()
		local sim = newSim({ { id = "A", x = 0, z = 0 }, { id = "B", x = 300, z = 0 } }, {
			{ id = "M", gun = "Mikatagun", x = -300, z = 0, heisu = 40, present = 0 },
			{ id = "TA", gun = "Tekigun", x = 0, z = -110, heisu = 60, present = 0 },
			{ id = "TB", gun = "Tekigun", x = 300, z = -110, heisu = 60, present = 0 },
		})
		for _ = 1, 5 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ M = 0, TA = 20, TB = 20 })
		-- A の近くで、TA が視界の中で戻せないので待つ
		sim.seen.TA = true
		local m = simButai(sim, "M")
		m.x = -110
		for _ = 1, 3 do
			simStep(sim)
		end
		expect(sim.requests.counts.M).toBe(2)
		expect(sim.requests.members.M).toEqual({ "A" })
		expect(presentOf(sim)).toEqual({ M = 0, TA = 20, TB = 20 })
		-- B の近くへ移ると、B の敵軍が 2 体ずつ返す
		m.x = 410
		local history = {}
		for _ = 1, 4 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		expect(sim.requests.members.M).toBe(nil)
		expect(history).toEqual({
			{ M = 2, TA = 20, TB = 18 },
			{ M = 4, TA = 20, TB = 16 },
			{ M = 5, TA = 20, TB = 15 },
			{ M = 5, TA = 20, TB = 15 },
		})
	end
)

test(
	"模擬: メンバーが合流しただけなら、待っている味方軍の求めと補充の停止は続く",
	function()
		local sim = newSim({ { id = "A", x = 0, z = 0 } }, {
			{ id = "M", gun = "Mikatagun", x = -300, z = 0, heisu = 40, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 60, present = 0 },
		})
		for _ = 1, 5 do
			simStep(sim)
		end
		sim.seen.T = true
		simButai(sim, "M").x = -110
		for _ = 1, 5 do
			simStep(sim)
		end
		expect(sim.requests.counts.M).toBe(2)
		-- B が A の近くへ来て同じまとまりになる（メンバーは A から A・B に変わる）
		table.insert(sim.members, { id = "B", x = 30, z = 0 })
		local plan, stopped = simStep(sim)
		expect(plan.groups[1].members).toEqual({ "A", "B" })
		expect(sim.requests.counts.M).toBe(2)
		expect(sim.requests.members.M).toEqual({ "A", "B" })
		expect(stopped).toEqual({ true })
		expect(presentOf(sim)).toEqual({ M = 0, T = 40 })
	end
)

test(
	"模擬: どんな場面でも、出ている総数は 40 以下で、視界の中の近い部隊の個体は判断で増えも減りもせず、求めも持たず、"
		.. "味方軍の枠を空けるためには視界の中の個体を戻さない",
	function()
		local nextNumber = random(91)
		for _ = 1, 60 do
			local members = {}
			for index = 1, 1 + math.floor(nextNumber(3)) do
				table.insert(members, { id = `P{index}`, x = nextNumber(400), z = nextNumber(400) })
			end
			local butai: { SimButai } = {}
			for index = 1, 2 + math.floor(nextNumber(5)) do
				local gun: Gun.Gun = if nextNumber(3) < 1 then "Mikatagun" else "Tekigun"
				table.insert(butai, {
					id = `b{index}`,
					gun = gun,
					x = nextNumber(400),
					z = nextNumber(400),
					heisu = 10 + math.floor(nextNumber(50)),
					present = 0,
				})
			end
			local sim = newSim(members, butai)
			for _ = 1, 30 do
				-- 視界と位置をときどき変え、ときどき倒す
				for _, entry in sim.butai do
					if nextNumber(5) < 1 then
						sim.seen[entry.id] = not sim.seen[entry.id]
					end
					if nextNumber(5) < 1 then
						sim.farSeen[entry.id] = not sim.farSeen[entry.id]
					end
					if nextNumber(10) < 1 then
						entry.x, entry.z = nextNumber(400), nextNumber(400)
					end
					if entry.present > 0 and nextNumber(6) < 1 then
						simKill(sim, entry.id, 1)
					end
				end
				local before = presentOf(sim)
				-- simStep は、判断の後の総数が 40 以下かも確かめる
				local _, _, returns = simStep(sim)
				for _, report in returns do
					-- 視界の中で近い個体は戻さない。視界の中の遠い個体を戻すのは、味方軍によらない分（normal）だけ
					expect(report.near).toBe(0)
					expect(report.reclaimed <= report.reclaim).toBe(true)
					expect(report.picked - report.reclaimed <= report.normal).toBe(true)
					expect(report.onScreen <= report.picked - report.reclaimed).toBe(true)
				end
				for _, entry in sim.butai do
					if sim.seen[entry.id] then
						expect(entry.present).toBe(before[entry.id])
						-- 今出せない（周りが視界の中の）味方軍の部隊は、求めを持たない
						expect(sim.requests.counts[entry.id]).toBe(nil)
					end
				end
			end
		end
	end
)

-- 枠の返却で、遠くても視界の中の敵軍の個体を消さない（#82 の承認済みの仕様。canPop・canReclaim・returnCounts・pickGroupReturns）

test(
	"出し入れの決まりは、視界の外か遠ければよく、味方軍の枠のための返却は視界の外だけ",
	function()
		expect(GeninKotai.canPop(false, false)).toBe(true)
		expect(GeninKotai.canPop(false, true)).toBe(true)
		expect(GeninKotai.canPop(true, true)).toBe(true)
		expect(GeninKotai.canPop(true, false)).toBe(false)
		expect(GeninKotai.canReclaim(false)).toBe(true)
		-- 遠くても視界の中なら、味方軍の枠のためには戻さない
		expect(GeninKotai.canReclaim(true)).toBe(false)
	end
)

-- 1人の近くに味方軍の部隊 M と敵軍の部隊 T がいるまとまり。M の出ている数と返却の求め、T の出ている数で計画を作る
local function reclaimPlan(mikataPresent: number, request: number?): (GeninKotai.WakuPlan, GeninKotai.TekiPlan)
	local plan = planOf({ mikata("M", 0, 60, 40, mikataPresent), teki("T", 0, -110, 60) })
	local held = GeninKotai.heldOf(plan, { M = mikataPresent }, { M = request })
	return plan, GeninKotai.tekiTargets(plan, held)
end

test(
	"戻す数は、味方軍によらない分（normal）と、味方軍の枠を空ける分（reclaim）に分け、倒れかけは normal から先に引く",
	function()
		-- 味方軍が押さえていなければ、枠 40 を超えた分だけが normal
		local plan, tekiPlan = reclaimPlan(0, nil)
		expect(tekiPlan.targets.T).toBe(40)
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 40, 0) }).toEqual({ 0, 0 })
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 45, 0) }).toEqual({ 5, 0 })
		-- 返却の求め 2 で敵軍の目標が 38 になった分は reclaim
		plan, tekiPlan = reclaimPlan(0, 2)
		expect(tekiPlan.targets.T).toBe(38)
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 40, 0) }).toEqual({ 0, 2 })
		-- 両方が重なれば、枠を超えた分が normal、残りが reclaim
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 45, 0) }).toEqual({ 5, 2 })
		-- 倒れかけ 3 体は normal から先に引く
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 45, 3) }).toEqual({ 2, 2 })
		-- normal を超える倒れかけは reclaim を減らす
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 41, 2) }).toEqual({ 0, 1 })
		-- 目標以下なら戻さない。まとまりが無ければ 0
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 30, 0) }).toEqual({ 0, 0 })
		expect({ GeninKotai.returnCounts(plan, tekiPlan, 2, 40, 0) }).toEqual({ 0, 0 })
	end
)

-- 視界と遠さを添えた候補。seen は視界の中、far はメンバー全員から PopDistance より遠い
type Looked = { label: string, seen: boolean, far: boolean }

local function lookedOf(
	label: string,
	distance: number,
	seen: boolean,
	far: boolean
): GeninKotai.ReturnCandidate<Looked>
	return { item = { label = label, seen = seen, far = far }, butai = "T", distance = distance }
end

local function labelsOf(picked: { GeninKotai.ReturnCandidate<Looked> }): { string }
	local labels = {}
	for _, candidate in picked do
		table.insert(labels, candidate.item.label)
	end
	return labels
end

test(
	"味方軍の枠を空ける分は、遠くても視界の中の個体を選ばず、視界の外の個体から遠い順に選ぶ。味方軍によらない分は遠ければ視界の中でも選ぶ",
	function()
		local candidates = {
			lookedOf("遠い視界の中", 110, true, true),
			lookedOf("視界の外60", 60, false, false),
			lookedOf("近い視界の中", 20, true, false),
			lookedOf("視界の外10", 10, false, false),
		}
		local seenCalls, farCalls = 0, 0
		local function isSeen(candidate: GeninKotai.ReturnCandidate<Looked>): boolean
			seenCalls += 1
			return candidate.item.seen
		end
		local function isFar(candidate: GeninKotai.ReturnCandidate<Looked>): boolean
			farCalls += 1
			return candidate.item.far
		end
		-- 味方軍の枠を空ける分だけ。一番遠い個体は視界の中なので選ばない（直す前は、遠いので選んでいた）
		local picked, reclaimed = GeninKotai.pickGroupReturns(candidates, 0, 2, isSeen, isFar)
		expect(labelsOf(picked)).toEqual({ "視界の外60", "視界の外10" })
		expect(reclaimed).toBe(2)
		-- 視界の外の個体が足りなければ、選べる分だけ（残りは味方軍が待つ）
		picked, reclaimed = GeninKotai.pickGroupReturns(candidates, 0, 3, isSeen, isFar)
		expect(labelsOf(picked)).toEqual({ "視界の外60", "視界の外10" })
		expect(reclaimed).toBe(2)
		-- 味方軍によらない分だけなら、出し入れの決まりで、遠い視界の中の個体から選ぶ
		picked, reclaimed = GeninKotai.pickGroupReturns(candidates, 2, 0, isSeen, isFar)
		expect(labelsOf(picked)).toEqual({ "遠い視界の中", "視界の外60" })
		expect(reclaimed).toBe(0)
		-- 両方なら、味方軍の枠を空ける分を先に視界の外から選び、味方軍によらない分に遠い視界の中の個体を回す
		picked, reclaimed = GeninKotai.pickGroupReturns(candidates, 1, 1, isSeen, isFar)
		expect(labelsOf(picked)).toEqual({ "遠い視界の中", "視界の外60" })
		expect(reclaimed).toBe(1)
		picked, reclaimed = GeninKotai.pickGroupReturns(candidates, 1, 3, isSeen, isFar)
		expect(labelsOf(picked)).toEqual({ "遠い視界の中", "視界の外60", "視界の外10" })
		expect(reclaimed).toBe(2)
		-- 近い視界の中の個体は、どちらでも選ばない
		picked = GeninKotai.pickGroupReturns(candidates, 4, 0, isSeen, isFar)
		expect(labelsOf(picked)).toEqual({ "遠い視界の中", "視界の外60", "視界の外10" })
		-- 視界は候補ごとに1回だけ確かめ、遠さは視界の中の候補にだけ確かめる
		seenCalls, farCalls = 0, 0
		GeninKotai.pickGroupReturns(candidates, 4, 4, isSeen, isFar)
		expect(seenCalls).toBe(4)
		expect(farCalls).toBe(2)
		expect(#GeninKotai.pickGroupReturns(candidates, 0, 0, isSeen, isFar)).toBe(0)
	end
)

test(
	"模擬: 味方軍が来ても、遠く（PopDistance より先）で視界の中の敵軍の個体は枠のために消さず、視界の外になってから2体ずつ返す",
	function()
		-- T はメンバーから 110 先で、視界の中（遠いので、出し入れの決まりでは出せる）
		local sim = newSim(ONE, {
			{ id = "M", gun = "Mikatagun", x = 0, z = 400, heisu = 40, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 60, present = 0 },
		})
		sim.farSeen.T = true
		for _ = 1, 5 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ M = 0, T = 40 })
		-- 味方軍の部隊が近づき、視界の外に出せるので、枠の返却を求める
		simButai(sim, "M").z = 60
		for _ = 1, 6 do
			local _, stopped, returns = simStep(sim)
			-- 求めは 2 のまま。敵軍の補充を止めて待ち、遠い視界の中の T は消さない
			expect(sim.requests.counts.M).toBe(2)
			expect(stopped).toEqual({ true })
			expect(returns[1].reclaim).toBe(2)
			expect(returns[1].normal).toBe(0)
			expect(returns[1].picked).toBe(0)
		end
		expect(presentOf(sim)).toEqual({ M = 0, T = 40 })
		-- T が視界の外になれば、2体ずつ返して味方軍を出す
		sim.farSeen.T = false
		local history = {}
		for _ = 1, 6 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		expect(history).toEqual({
			{ M = 2, T = 38 },
			{ M = 4, T = 36 },
			{ M = 6, T = 34 },
			{ M = 8, T = 32 },
			{ M = 10, T = 30 },
			{ M = 10, T = 30 },
		})
		expect(sim.requests.counts.M).toBe(nil)
	end
)

test(
	"模擬: 味方軍によらない返却（まとまりの枠が減った分）は、今までどおり遠ければ視界の中でも戻し、近い視界の中は戻さない",
	function()
		local function run(farSeen: boolean): { [string]: number }
			local sim = newSim({ { id = "A", x = 0, z = 0 } }, {
				{ id = "TA", gun = "Tekigun", x = 0, z = -110, heisu = 60, present = 0 },
				{ id = "TB", gun = "Tekigun", x = 500, z = -110, heisu = 60, present = 0 },
			})
			for _ = 1, 5 do
				simStep(sim)
			end
			expect(presentOf(sim)).toEqual({ TA = 40, TB = 0 })
			-- 離れた2人目が来て取り分が 20 ずつになる。TA の 20 体は味方軍によらない返却
			table.insert(sim.members, { id = "B", x = 500, z = 0 })
			if farSeen then
				sim.farSeen.TA = true
			else
				sim.seen.TA = true
			end
			local _, _, returns = simStep(sim)
			expect(returns[1].normal + returns[2].normal).toBe(20)
			expect(returns[1].reclaim + returns[2].reclaim).toBe(0)
			return presentOf(sim)
		end
		-- 遠い視界の中の TA は、出し入れの決まりで1回の判断で 20 体戻る
		expect(run(true).TA).toBe(20)
		-- 近い視界の中なら戻さない
		expect(run(false).TA).toBe(40)
	end
)

test(
	"サービスの returnExcess と popSafe は、この決まりの関数（returnCounts・pickGroupReturns・canPop）で決めている",
	function()
		-- 実サービス（GeninKotaiService.luau）が、ここで確かめた関数を通して個体を戻していることを確かめる。
		-- 味方軍の枠のための返却に、遠ければ視界の中でも戻す popSafe を直接使っていた不具合を防ぐ
		local source = testkit.readFile("src/server/Services/GeninKotaiService.luau") :: string
		expect(source ~= nil).toBe(true)
		local function bodyOf(name: string): string
			local start = string.find(source, `local function {name}(`, 1, true)
			expect(start ~= nil).toBe(true)
			local finish = string.find(source, "\nlocal function ", (start :: number) + 1, true) or #source
			return string.sub(source, start :: number, finish)
		end
		local returnExcess = bodyOf("returnExcess")
		expect(string.find(returnExcess, "GeninKotai.returnCounts(", 1, true) ~= nil).toBe(true)
		expect(string.find(returnExcess, "GeninKotai.pickGroupReturns(", 1, true) ~= nil).toBe(true)
		expect(string.find(returnExcess, "GeninKotai.pickReturns(", 1, true)).toBe(nil)
		expect(string.find(returnExcess, "popSafe(candidate", 1, true)).toBe(nil)
		expect(string.find(bodyOf("popSafe"), "GeninKotai.canPop(", 1, true) ~= nil).toBe(true)
	end
)

test("Config の上限は 10〜200 体で、出し入れの距離は実体化圏の中", function()
	local p = Config.GeninKotai
	-- 前は数十体（100 まで）の範囲で見ていた。2026-11-27 の本人の指示で 160 にしたので、200 までに広げた
	expect(p.MaxKotai >= 10 and p.MaxKotai <= 200).toBe(true)
	expect(p.MaxPerTick >= 1).toBe(true)
	-- 出現の半径の縁で出すときは、視界の中でも出してよい距離（遠くて目立たない）
	expect(p.PopDistance < Config.Jittaikaken.AppearRadius).toBe(true)
end)

test(
	"Config の味方軍の割合は 0 以上 1 未満で敵軍の分が残り、返却の求めは1体以上ずつ増やす",
	function()
		local p = Config.GeninKotai
		expect(p.MikataRate >= 0 and p.MikataRate < 1).toBe(true)
		expect(math.floor(p.MaxKotai * p.MikataRate) >= 1).toBe(true)
		expect(p.MikataReclaimStep >= 1 and p.MikataReclaimStep == math.floor(p.MikataReclaimStep)).toBe(true)
	end
)

test(
	"出す位置の距離は、輪の内側と外側の半径の間に収まり、面積で一様に選ぶ",
	function()
		-- 円の中（内側 0）は sqrt(u) × 外側
		expect(GeninKotai.ringReach(0, 0, 10)).toBe(0)
		expect(GeninKotai.ringReach(1, 0, 10)).toBe(10)
		expect(GeninKotai.ringReach(0.25, 0, 10)).toBeNear(5)
		-- 輪（10〜40）は、u = 0 で内側、u = 1 で外側、面積の半分で sqrt((10² + 40²) / 2)
		expect(GeninKotai.ringReach(0, 10, 40)).toBe(10)
		expect(GeninKotai.ringReach(1, 10, 40)).toBe(40)
		expect(GeninKotai.ringReach(0.5, 10, 40)).toBeNear(math.sqrt((100 + 1600) / 2))
		-- 範囲の外の乱数と、外側が内側より小さいときは輪に収める
		expect(GeninKotai.ringReach(-1, 10, 40)).toBe(10)
		expect(GeninKotai.ringReach(2, 10, 40)).toBe(40)
		expect(GeninKotai.ringReach(0.5, 10, 5)).toBe(10)
		local nextRandom = random(11)
		for _ = 1, 200 do
			local reach = GeninKotai.ringReach(nextRandom(1000) / 1000, 10, 40)
			expect(reach >= 10 and reach <= 40).toBe(true)
		end
	end
)

local function kyoten(
	id: string,
	memberInside: boolean,
	heisu: number,
	present: number,
	tekigun: boolean?
): GeninKotai.KaramachiKyoten
	return {
		id = id,
		tekigun = if tekigun == nil then true else tekigun,
		memberInside = memberInside,
		heisu = heisu,
		present = present,
	}
end

test(
	"敵軍の拠点の中にメンバーがいて、兵数が残るのに個体が0なら空待ちを数え始め、待つ秒数の後に視界の中を許す",
	function()
		local since, allowed = GeninKotai.updateKaramachi({ kyoten("Honjin", true, 2, 0) }, {}, 10, 1.5)
		expect(since).toEqual({ Honjin = 10 })
		expect(allowed).toEqual({})
		-- 続いている間は始まった時刻を保つ
		since, allowed = GeninKotai.updateKaramachi({ kyoten("Honjin", true, 4, 0) }, since, 11, 1.5)
		expect(since).toEqual({ Honjin = 10 })
		expect(allowed).toEqual({})
		since, allowed = GeninKotai.updateKaramachi({ kyoten("Honjin", true, 4, 0) }, since, 11.5, 1.5)
		expect(since).toEqual({ Honjin = 10 })
		expect(allowed).toEqual({ Honjin = true })
	end
)

test(
	"個体が1体でも出るか、兵数が0か、メンバーが範囲の外なら空待ちは終わり、数え直す",
	function()
		local start = { Honjin = 10 }
		-- 個体が出た（攻撃できる敵がいる）
		local since, allowed = GeninKotai.updateKaramachi({ kyoten("Honjin", true, 2, 1) }, start, 12, 1.5)
		expect(since).toEqual({})
		expect(allowed).toEqual({})
		-- 兵数が 0（守備のいない拠点の減少で耐久が減る）
		since, allowed = GeninKotai.updateKaramachi({ kyoten("Honjin", true, 0, 0) }, start, 12, 1.5)
		expect(since).toEqual({})
		expect(allowed).toEqual({})
		-- メンバーが範囲の外（拠点の中の進行が止まっていない）
		since, allowed = GeninKotai.updateKaramachi({ kyoten("Honjin", false, 2, 0) }, start, 12, 1.5)
		expect(since).toEqual({})
		expect(allowed).toEqual({})
		-- 終わった後にまた空待ちになったら、その時刻から数える
		since, allowed = GeninKotai.updateKaramachi({ kyoten("Honjin", true, 2, 0) }, since, 20, 1.5)
		expect(since).toEqual({ Honjin = 20 })
		expect(allowed).toEqual({})
	end
)

test("味方軍の拠点は空待ちに数えず、拠点ごとに別々に数える", function()
	local since, allowed = GeninKotai.updateKaramachi({
		kyoten("Monzen", true, 30, 0, false),
		kyoten("Fumoto", true, 2, 0),
		kyoten("Gakeshita", false, 30, 0),
	}, { Fumoto = 3 }, 5, 1.5)
	expect(since).toEqual({ Fumoto = 3 })
	expect(allowed).toEqual({ Fumoto = true })
end)

test(
	"空待ちの対策の値は、輪が部隊の周りより広く、視界の中に出すまでの待ちと判断の間隔の和が 3 秒より短く、目の前に出さない距離が輪に収まる",
	function()
		local p = Config.GeninKotai
		expect(p.WideSpread > p.Spread).toBe(true)
		expect(p.WideSpread < p.PopDistance).toBe(true)
		-- PM判断（#76）の仮の目標「攻撃できる敵も制圧の進みもない状態を 3 秒より長く続けない」
		expect(p.KaramachiWait >= 0 and p.KaramachiWait + p.Interval < 3).toBe(true)
		expect(p.KaramachiMinDistance > 0 and p.KaramachiMinDistance < p.WideSpread).toBe(true)
	end
)

-- 将へ走る増援の部隊（#181 の PM判断 2026-10-23 17:45「空いた枠を近傍の増援へ優先配分する。目の前の交戦兵を消して枠を作らない」）

local function zoenOf(state: GeninKotai.ButaiState): GeninKotai.ButaiState
	state.zoen = true
	return state
end

test(
	"増援の部隊は、視界の外が無くても視界の中に煙玉で出せる。空待ちの拠点の部隊は Karamachi",
	function()
		expect(GeninKotai.kemuriOf(false, true)).toBe("Zoen")
		expect(GeninKotai.kemuriOf(true, false)).toBe("Karamachi")
		expect(GeninKotai.kemuriOf(true, true)).toBe("Karamachi")
		expect(GeninKotai.kemuriOf(false, false)).toBe(nil)
	end
)

test(
	"味方軍の目標の合計は、まとまりの中の増援の部隊へ先に兵数まで分け、残りを将の部隊へ分ける（前は兵数の比で 9・1）",
	function()
		local plan = planOf({ mikata("m1", 0, 50, 30, 10), zoenOf(mikata("z1", 0, -50, 5)) })
		expect(plan.groups[1].mikataTarget).toBe(10)
		expect(plan.mikataTargets).toEqual({ m1 = 5, z1 = 5 })
		expect(plan.zoen).toEqual({ z1 = true })
		-- 増援の印が無ければ前と同じ
		local mae = planOf({ mikata("m1", 0, 50, 30, 10), mikata("z1", 0, -50, 5) })
		expect(mae.mikataTargets).toEqual({ m1 = 9, z1 = 1 })
	end
)

test(
	"敵軍の枠も増援の部隊へ先に分け、増援の部隊が枠より多ければ増援の部隊どうしで兵数の比。合計と戻す数は変わらない",
	function()
		local plan = planOf({ teki("t1", 0, -50, 60), zoenOf(teki("tz", 0, 50, 5)) })
		expect(GeninKotai.tekiTargets(plan, { 0 }).targets).toEqual({ t1 = 35, tz = 5 })
		local mae = planOf({ teki("t1", 0, -50, 60), teki("tz", 0, 50, 5) })
		expect(GeninKotai.tekiTargets(mae, { 0 }).targets).toEqual({ t1 = 37, tz = 3 })
		-- 目標の合計は同じなので、まとまりで戻す数（normal・reclaim）も同じ
		for _, held in { 0, 2 } do
			local tekiPlan = GeninKotai.tekiTargets(plan, { held })
			local tekiMae = GeninKotai.tekiTargets(mae, { held })
			expect({ GeninKotai.returnCounts(plan, tekiPlan, 1, 45, 0) }).toEqual({
				GeninKotai.returnCounts(mae, tekiMae, 1, 45, 0),
			})
		end
		-- 敵軍の枠 6 を増援の部隊 5・3 で分ける（兵数の比で 4・2）。将の部隊は 0
		local many = planOf({ teki("t1", 0, -50, 60), zoenOf(teki("tz1", 0, 50, 5)), zoenOf(teki("tz2", 50, 0, 3)) })
		expect(GeninKotai.tekiTargets(many, { 34 }).targets).toEqual({ t1 = 0, tz1 = 4, tz2 = 2 })
	end
)

test(
	"出す順は、軍ごとに増援の部隊が先（味方軍が先なのは今までどおり）。空いた1枠は、足りない数の多い将の部隊より近くの増援へ先に回る",
	function()
		local butai = {
			mikata("m1", 0, 50, 30),
			zoenOf(mikata("mz", 0, 80, 5)),
			teki("t1", 0, -50, 60),
			zoenOf(teki("tz", 0, -80, 5)),
		}
		local plan = planOf(butai)
		local teki0 = GeninKotai.tekiTargets(plan, { 0 })
		expect(plan.mikataTargets).toEqual({ m1 = 5, mz = 5 })
		expect(teki0.targets).toEqual({ t1 = 35, tz = 5 })
		local calls, spawn = recorder()
		GeninKotai.fill(plan, teki0, {}, {}, MAX_PER_TICK, spawn)
		expect(calls).toEqual({ { id = "mz", want = 5 }, { id = "m1", want = 3 } })
		local calls2, spawn2 = recorder()
		GeninKotai.fill(plan, teki0, { mz = 5, m1 = 5 }, {}, MAX_PER_TICK, spawn2)
		expect(calls2).toEqual({ { id = "tz", want = 5 }, { id = "t1", want = 3 } })
		-- 全体が埋まっていて、敵軍の将の部隊が1体倒れて空いた1枠は増援へ
		local teki10 = GeninKotai.tekiTargets(plan, { 10 })
		local calls3, spawn3 = recorder()
		GeninKotai.fill(plan, teki10, { mz = 5, m1 = 5, t1 = 29 }, {}, MAX_PER_TICK, spawn3)
		expect(calls3).toEqual({ { id = "tz", want = 1 } })
		-- 将の部隊が 5 体倒れて空いた 5 枠も、全部増援へ
		local calls4, spawn4 = recorder()
		GeninKotai.fill(plan, teki10, { mz = 5, m1 = 5, t1 = 25 }, {}, MAX_PER_TICK, spawn4)
		expect(calls4).toEqual({ { id = "tz", want = 5 } })
		-- 前の決まり（増援の印なし）では、増援の目標は兵数の比で 2 で、足りない数の多い将の部隊へ先に回っていた
		local mae =
			planOf({ mikata("m1", 0, 50, 30), mikata("mz", 0, 80, 5), teki("t1", 0, -50, 60), teki("tz", 0, -80, 5) })
		local maeTeki = GeninKotai.tekiTargets(mae, { 10 })
		expect(maeTeki.targets).toEqual({ t1 = 28, tz = 2 })
		local calls5, spawn5 = recorder()
		GeninKotai.fill(mae, maeTeki, { mz = 1, m1 = 9, t1 = 25 }, {}, MAX_PER_TICK, spawn5)
		expect(calls5).toEqual({ { id = "t1", want = 3 }, { id = "tz", want = 2 } })
	end
)

local function zoenLookedOf(
	label: string,
	distance: number,
	seen: boolean,
	far: boolean
): GeninKotai.ReturnCandidate<Looked>
	return { item = { label = label, seen = seen, far = far }, butai = "Z", distance = distance, zoen = true }
end

test(
	"戻す個体は、将の後ろから走る増援の個体をほかの個体の後に見る（遠い順だけだと先に戻った）。ほかに戻せる個体が無ければ増援の個体も戻す",
	function()
		local function always(_: GeninKotai.ReturnCandidate<Looked>): boolean
			return true
		end
		local candidates = {
			zoenLookedOf("増援90", 90, false, false),
			lookedOf("視界の外60", 60, false, false),
			lookedOf("視界の外40", 40, false, false),
		}
		expect(labelsOf(GeninKotai.pickReturns(candidates, 2, always))).toEqual({ "視界の外60", "視界の外40" })
		expect(labelsOf(GeninKotai.pickReturns(candidates, 3, always))).toEqual({
			"視界の外60",
			"視界の外40",
			"増援90",
		})
		-- ほかの個体が視界の中で近く、戻せなければ増援の個体を戻す
		local inView = {
			zoenLookedOf("増援90", 90, false, false),
			lookedOf("近い視界の中", 20, true, false),
		}
		local picked = GeninKotai.pickReturns(inView, 1, function(candidate): boolean
			return GeninKotai.canPop(candidate.item.seen, candidate.item.far)
		end)
		expect(labelsOf(picked)).toEqual({ "増援90" })
		-- まとまりの返却（reclaim と normal）でも同じ。reclaim で選んだ候補の集合を添える
		local function isSeen(candidate: GeninKotai.ReturnCandidate<Looked>): boolean
			return candidate.item.seen
		end
		local function isFar(candidate: GeninKotai.ReturnCandidate<Looked>): boolean
			return candidate.item.far
		end
		local groupPicked, reclaimed, reclaimedSet = GeninKotai.pickGroupReturns(candidates, 1, 1, isSeen, isFar)
		expect(labelsOf(groupPicked)).toEqual({ "視界の外60", "視界の外40" })
		expect(reclaimed).toBe(1)
		expect(reclaimedSet[candidates[2]]).toBe(true)
		expect(reclaimedSet[candidates[3]]).toBe(nil)
		-- 増援の印が無ければ、前と同じく遠い順で増援の個体が先に戻る
		local mae = { lookedOf("増援90", 90, false, false), lookedOf("視界の外60", 60, false, false) }
		expect(labelsOf(GeninKotai.pickReturns(mae, 1, always))).toEqual({ "増援90" })
	end
)

test(
	"増援の個体が足りない理由の手がかりは、目標・全体・まとまり・味方軍の枠の順に見る",
	function()
		expect(GeninKotai.akiRiyuOf({ target = 0, present = 0, zentai = 5, matomari = 5, mikata = 5 })).toBe("Mokuhyo0")
		expect(GeninKotai.akiRiyuOf({ target = 5, present = 5, zentai = 0, matomari = 0, mikata = 0 })).toBe("Taru")
		expect(GeninKotai.akiRiyuOf({ target = 5, present = 0, zentai = 0, matomari = 0, mikata = 0 })).toBe("Zentai")
		expect(GeninKotai.akiRiyuOf({ target = 5, present = 0, zentai = 3, matomari = 0, mikata = 0 })).toBe("Matomari")
		expect(GeninKotai.akiRiyuOf({ target = 5, present = 0, zentai = 3, matomari = 2, mikata = 0 })).toBe("Mikata")
		expect(GeninKotai.akiRiyuOf({ target = 5, present = 0, zentai = 3, matomari = 2, mikata = 1 })).toBe("Dasenai")
		-- 敵軍の部隊には味方軍の枠を見ない
		expect(GeninKotai.akiRiyuOf({ target = 5, present = 0, zentai = 3, matomari = 2 })).toBe("Dasenai")
	end
)

-- 視界の中で戦う敵軍の部隊 T（40 体で上限が埋まっている）のまとまりへ、敵軍の増援の部隊 Z が来る
local function zoenKosenSim(maeNoKimari: boolean): Sim
	local sim = newSim(ONE, {
		{ id = "T", gun = "Tekigun", x = 0, z = -30, heisu = 60, present = 40 },
		{ id = "Z", gun = "Tekigun", x = 0, z = 90, heisu = 5, present = 0 },
	})
	sim.seen.T = true
	sim.zoen.Z = true
	sim.maeNoKimari = maeNoKimari
	return sim
end

test(
	"模擬: 全体が見えている兵で埋まった交戦中は、増援の個体は出ない（目の前の交戦兵を消さない）。撃破で空いた枠は増援へ先に回り、5 体まで見える（前の決まりは 3 体まで）",
	function()
		local sim = zoenKosenSim(false)
		for _ = 1, 3 do
			local _, _, returns = simStep(sim)
			expect(returns[1].picked).toBe(0)
		end
		-- 満枠で見える兵だけの場面は、この修正だけでは解決しない
		expect(presentOf(sim)).toEqual({ T = 40, Z = 0 })
		local history = {}
		for _ = 1, 6 do
			simKill(sim, "T", 1)
			local _, _, returns = simStep(sim)
			expect(returns[1].near).toBe(0)
			table.insert(history, presentOf(sim))
		end
		expect(history).toEqual({
			{ T = 39, Z = 1 },
			{ T = 38, Z = 2 },
			{ T = 37, Z = 3 },
			{ T = 36, Z = 4 },
			{ T = 35, Z = 5 },
			-- 増援が目標まで出たら、空いた枠は将の部隊のもの（視界の中で近い T は、ここでは出す位置が無い）
			{ T = 34, Z = 5 },
		})
		local mae = zoenKosenSim(true)
		for _ = 1, 6 do
			simKill(mae, "T", 1)
			simStep(mae)
		end
		expect(simButai(mae, "Z").present).toBe(3)
	end
)

test(
	"模擬: 味方軍の枠 10 が将の部隊で埋まった移動中は、視界の外の将の部隊の個体だけ戻して増援に回す。将の部隊が見えていれば戻さず、増援は出ない",
	function()
		local function idouSim(seen: boolean, maeNoKimari: boolean): Sim
			local sim = newSim(ONE, {
				{ id = "M", gun = "Mikatagun", x = 0, z = 30, heisu = 30, present = 10 },
				{ id = "Z", gun = "Mikatagun", x = 0, z = 80, heisu = 5, present = 0 },
			})
			sim.seen.M = seen
			sim.zoen.Z = true
			sim.maeNoKimari = maeNoKimari
			for _ = 1, 3 do
				simStep(sim)
			end
			return sim
		end
		expect(presentOf(idouSim(false, false))).toEqual({ M = 5, Z = 5 })
		-- 前の決まりでは、増援の目標が兵数の比で 1
		expect(presentOf(idouSim(false, true))).toEqual({ M = 9, Z = 1 })
		-- 将の部隊が視界の中で近ければ、目の前の兵を消して枠を作らない（満枠の問題は残る）
		local seen = idouSim(true, false)
		expect(presentOf(seen)).toEqual({ M = 10, Z = 0 })
		expect(seen.requests.counts.Z).toBe(nil)
	end
)

-- 視界の外で控える敵軍の部隊 T が上限 40 を埋めたまとまりへ、周りがすべて視界の中の味方軍の増援の部隊 Z が来る
local function mikataZoenSim(maeNoKimari: boolean, tekiSeen: boolean): Sim
	local sim = newSim(ONE, {
		{ id = "T", gun = "Tekigun", x = 0, z = -60, heisu = 60, present = 40 },
		{ id = "Z", gun = "Mikatagun", x = 0, z = 60, heisu = 5, present = 0 },
	})
	sim.seen.Z = true
	sim.seen.T = tekiSeen
	sim.zoen.Z = true
	sim.maeNoKimari = maeNoKimari
	return sim
end

test(
	"模擬: 味方軍の増援の部隊は周りが視界の中でも煙玉で出せるので、敵軍に枠の返却を求め、視界の外の敵軍から返させて出る（前の決まりは求めずに出なかった）",
	function()
		local sim = mikataZoenSim(false, false)
		local history = {}
		for _ = 1, 4 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		expect(history).toEqual({
			{ T = 38, Z = 2 },
			{ T = 36, Z = 4 },
			{ T = 35, Z = 5 },
			{ T = 35, Z = 5 },
		})
		expect(sim.requests.counts.Z).toBe(nil)
		local mae = mikataZoenSim(true, false)
		for _ = 1, 4 do
			local _, stopped = simStep(mae)
			expect(stopped).toEqual({ false })
		end
		expect(presentOf(mae)).toEqual({ T = 40, Z = 0 })
		expect(mae.requests.counts.Z).toBe(nil)
	end
)

test(
	"模擬: 敵軍が視界の中で戦っていれば、味方軍の増援の部隊は求めても敵軍を消さずに待ち、撃破で空いた枠を先にもらう",
	function()
		local sim = mikataZoenSim(false, true)
		for _ = 1, 3 do
			local _, stopped, returns = simStep(sim)
			expect(stopped).toEqual({ true })
			expect(returns[1].picked).toBe(0)
		end
		expect(presentOf(sim)).toEqual({ T = 40, Z = 0 })
		expect(sim.requests.counts.Z).toBe(2)
		simKill(sim, "T", 1)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ T = 39, Z = 1 })
	end
)

test(
	"模擬: 味方軍の枠を空ける返却で、将の後ろから走る敵軍の増援の個体を先に戻さず、将の部隊の視界の外の個体から返す（前の決まりは増援から戻した）",
	function()
		local function reclaimSim(maeNoKimari: boolean): Sim
			local sim = newSim(ONE, {
				{ id = "M", gun = "Mikatagun", x = 0, z = 110, heisu = 40, present = 0 },
				{ id = "T", gun = "Tekigun", x = 0, z = -40, heisu = 60, present = 35 },
				{ id = "Z", gun = "Tekigun", x = 0, z = -100, heisu = 5, present = 5 },
			})
			sim.zoen.Z = true
			sim.maeNoKimari = maeNoKimari
			return sim
		end
		local sim = reclaimSim(false)
		local history = {}
		for _ = 1, 6 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		expect(history).toEqual({
			{ M = 2, T = 33, Z = 5 },
			{ M = 4, T = 31, Z = 5 },
			{ M = 6, T = 29, Z = 5 },
			{ M = 8, T = 27, Z = 5 },
			{ M = 10, T = 25, Z = 5 },
			{ M = 10, T = 25, Z = 5 },
		})
		local mae = reclaimSim(true)
		simStep(mae)
		expect(presentOf(mae)).toEqual({ M = 2, T = 35, Z = 3 })
	end
)

-- 共用枠（#181 の PM判断 2026-10-24 09:52 の見直し条件「20枠でも便全体が不可視のまま合流、または発動した伏兵が枠待ちで攻撃できない
-- 場合は、上限をさらに増やさず、同じ20枠内の少数の共用枠（増援・伏兵）の配分を次の修正対象にする」。開発者の Studio（試験用ステージ・
-- 上限 80）で、味方の部隊 Tsuika1 の見えている個体が味方軍の枠 20 を押さえ、発動した伏兵 Fukuhei1（兵 20）の個体が 24 秒出なかった）

local function kishuOf(state: GeninKotai.ButaiState): GeninKotai.ButaiState
	state.kishu = true
	return state
end

-- 上限 80・割合 0.25・共用枠 KYOYO の計画（1人なら味方軍の上限 20・共用枠 4）
local function kyoyoPlanOf(butai: { GeninKotai.ButaiState }, members: { KotaiHaibun.Member }?, kyoyo: GeninKotai.Kyoyo?)
	return GeninKotai.planWaku(
		butai,
		members or ONE,
		80,
		RATE,
		{ jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = kyoyo or KYOYO }
	)
end

-- 旧既定（2026-11-27 まで）の上限 80・割合 0.25・返却 2・1回の判断で 8 体の模擬。kyoyo を省くと共用枠なし（共用枠の前と同じ）
local function kyoyoSim(butai: { SimButai }, kyoyo: GeninKotai.Kyoyo?): Sim
	local sim = newSim(ONE, butai)
	sim.settei = { cap = 80, rate = RATE, step = STEP, maxPerTick = MAX_PER_TICK }
	sim.kyoyo = kyoyo
	return sim
end

test(
	"共用枠の数は min(上限, floor(味方軍の上限 × 割合))。既定（4・0.2）では味方軍の上限 20 で 4、15 で 3、10 で 2、6 と 5 で 1",
	function()
		expect(Config.GeninKotai.KyoyoWaku).toBe(4)
		expect(Config.GeninKotai.KyoyoWariai).toBe(0.2)
		for mikataCap, kazu in { [25] = 4, [20] = 4, [15] = 3, [10] = 2, [6] = 1, [5] = 1, [4] = 0, [0] = 0 } do
			expect(GeninKotai.kyoyoOf(mikataCap, KYOYO)).toBe(kazu)
			-- 省くと Config.luau の値
			expect(GeninKotai.kyoyoOf(mikataCap)).toBe(kazu)
		end
		-- 窓口で替えた数と割合でも同じ決まりで、味方軍の上限を超えない。0 なら共用枠は無い
		expect(GeninKotai.kyoyoOf(20, { waku = 6, wariai = 0.3 })).toBe(6)
		expect(GeninKotai.kyoyoOf(20, { waku = 6, wariai = 0.2 })).toBe(4)
		expect(GeninKotai.kyoyoOf(20, { waku = 30, wariai = 1 })).toBe(20)
		expect(GeninKotai.kyoyoOf(20, NO_KYOYO)).toBe(0)
	end
)

test(
	"離れた2〜4人のまとまり（味方軍の上限 10・6・5）の共用枠は 2・1・1 で、増援・伏兵のいない間のほかの部隊の目標は 8・5・4。どのまとまりにも奇襲中の伏兵（兵 20）が来ると、伏兵の先取りは共用枠の 2・1・1 までで、ほかの部隊の目標は 0 にならない（#181・#113 の PM判断 2026-10-24 11:52）",
	function()
		for count, case in
			{
				[2] = { mikataCap = 10, kyoyo = 2, m = 5, f = 5 },
				[3] = { mikataCap = 6, kyoyo = 1, m = 3, f = 3 },
				[4] = { mikataCap = 5, kyoyo = 1, m = 2, f = 3 },
			}
		do
			local members: { KotaiHaibun.Member } = {}
			local butai: { GeninKotai.ButaiState } = {}
			for index = 1, count do
				local x = (index - 1) * 400
				table.insert(members, { id = `P{index}`, x = x, z = 0 })
				table.insert(butai, mikata(`m{index}`, x, 40, 30))
				table.insert(butai, teki(`t{index}`, x, -40, 90))
			end
			local plan = kyoyoPlanOf(butai, members)
			expect(#plan.groups).toBe(count)
			for _, group in plan.groups do
				expect(group.mikataCap).toBe(case.mikataCap)
				expect(group.kyoyo).toBe(case.kyoyo)
				expect(group.mikataTarget).toBe(case.mikataCap - case.kyoyo)
				expect(group.sakidori).toBe(0)
			end
			-- 1人ずつ、そばに奇襲中の伏兵（兵 20）。先取りは共用枠の数で、残りの c − k を、ほかの部隊（兵 30）と伏兵の残りの兵
			-- （20 − 先取り）の比で分ける（例: 2人なら 8 を 30 と 18 で 5・3、伏兵は 2 + 3 = 5）
			for index = 1, count do
				table.insert(butai, kishuOf(mikata(`f{index}`, (index - 1) * 400, 20, 20)))
			end
			local hatsudo = kyoyoPlanOf(butai, members)
			for index = 1, count do
				local group = hatsudo.groups[hatsudo.groupOf[`f{index}`]]
				expect(group.mikataTarget).toBe(case.mikataCap)
				expect(group.sakidori).toBe(case.kyoyo)
				expect(hatsudo.sakidoriOf[`f{index}`]).toBe(case.kyoyo)
				expect(hatsudo.mikataTargets[`m{index}`]).toBe(case.m)
				expect(hatsudo.mikataTargets[`f{index}`]).toBe(case.f)
			end
		end
		-- 離れた2人の片方に、兵の残り 3 の奇襲中の伏兵が来ると、伏兵の先取りは共用枠の 2、残りの 8 をほかの部隊（兵 30）と伏兵の
		-- 残りの 1 の比で分けて 8・0（味方軍の上限 10 は超えない）
		local pair = { { id = "A", x = 0, z = 0 }, { id = "B", x = 400, z = 0 } }
		local plan = kyoyoPlanOf({
			mikata("m1", 0, 40, 30),
			kishuOf(mikata("f1", 0, 20, 3)),
			teki("t1", 0, -40, 90),
			teki("t2", 400, -40, 90),
		}, pair)
		expect(plan.mikataTargets).toEqual({ m1 = 8, f1 = 2 })
		expect(plan.sakidoriOf).toEqual({ f1 = 2 })
		expect(plan.groups[plan.groupOf.f1].yusenButai).toEqual({ "f1" })
		expect(plan.groups[plan.groupOf.f1].yusenHeisu).toBe(3)
	end
)

test(
	"1人で、ほかの味方の部隊（兵 25）の目標は共用枠を除いた 16。奇襲中の伏兵（兵 20）が来ると、伏兵は先取りの 4 と残りの 16 を兵数の比（25 と 16）で分けた 6 で 10、ほかの部隊も 10（前の 78daabd は伏兵 20・ほかの部隊 0。共用枠を切ると兵数の比で 11・9）",
	function()
		local before = kyoyoPlanOf({ mikata("Tsuika1", 0, 30, 25, 20), teki("Teki1", 0, -30, 30, 30) })
		local group = before.groups[1]
		expect(group.mikataCap).toBe(20)
		expect(group.kyoyo).toBe(4)
		expect(group.mikataTarget).toBe(16)
		expect(before.mikataTargets.Tsuika1).toBe(16)
		-- 目標より多く出ている 4 体は使われていない共用枠を埋めているので、はみ出しとして需要に数える（#181 の PM判断 2026-10-24 15:45）
		expect(group.hamidashi).toBe(4)
		expect(group.mikataWaku).toBe(20)
		expect(group.demand).toBe(30 + 16 + 4)
		-- 16 体までしか出ていなければ、需要の味方軍の分は 16 までで数える（使われていない共用枠は敵軍へ回る）
		local juroku = kyoyoPlanOf({ mikata("Tsuika1", 0, 30, 25, 16), teki("Teki1", 0, -30, 30, 30) }).groups[1]
		expect(juroku.hamidashi).toBe(0)
		expect(juroku.demand).toBe(30 + 16)
		local butai = {
			mikata("Tsuika1", 0, 30, 25, 20),
			kishuOf(mikata("Fukuhei1", 0, -20, 20)),
			teki("Teki1", 0, -30, 30, 30),
		}
		local plan = kyoyoPlanOf(butai)
		expect(plan.groups[1].mikataTarget).toBe(20)
		-- 需要の味方軍の分は、先取りの 4 と残りの兵（25 + 16）のうち 16 まで
		expect(plan.groups[1].demand).toBe(30 + 20)
		expect(plan.groups[1].sakidori).toBe(4)
		expect(plan.sakidoriOf).toEqual({ Fukuhei1 = 4 })
		expect(plan.mikataTargets).toEqual({ Tsuika1 = 10, Fukuhei1 = 10 })
		expect(plan.kishu).toEqual({ Fukuhei1 = true })
		expect(plan.yusen).toEqual({ Fukuhei1 = true })
		expect(plan.zoen).toEqual({})
		-- 目標より多く見えている Tsuika1 の 20 体は押さえている数に数え、敵軍の枠はその残り（見えている個体は消さない）
		local held = GeninKotai.heldOf(plan, { Tsuika1 = 20, Teki1 = 30 }, {})
		expect(held).toEqual({ 20 })
		expect(GeninKotai.tekiTargets(plan, held).targets).toEqual({ Teki1 = 30 })
		-- 伏兵の兵が 4 以下なら、先取りだけで兵数まで（兵 3 なら 3、ほかの部隊は 16 のまま）
		local sukunai = kyoyoPlanOf({
			mikata("Tsuika1", 0, 30, 25, 20),
			kishuOf(mikata("Fukuhei1", 0, -20, 3)),
			teki("Teki1", 0, -30, 30, 30),
		})
		expect(sukunai.mikataTargets).toEqual({ Tsuika1 = 16, Fukuhei1 = 3 })
		expect(sukunai.sakidoriOf).toEqual({ Fukuhei1 = 3 })
		-- 共用枠 0（窓口の SetKyoyoWaku 0）では、先取りに上限が無く、ほかの部隊は 20 まで出し、伏兵を先にすることだけが残る
		local zero = { waku = 0, wariai = KYOYO.wariai }
		expect(
			kyoyoPlanOf({ mikata("Tsuika1", 0, 30, 25, 20), teki("Teki1", 0, -30, 30, 30) }, nil, zero).mikataTargets
		).toEqual({
			Tsuika1 = 20,
		})
		expect(kyoyoPlanOf(butai, nil, zero).mikataTargets).toEqual({ Tsuika1 = 0, Fukuhei1 = 20 })
		-- 共用枠を切ると（伏兵の印も無い）、共用枠の前と同じく兵数の比で分ける
		local mae = GeninKotai.planWaku({
			mikata("Tsuika1", 0, 30, 25, 20),
			mikata("Fukuhei1", 0, -20, 20),
			teki("Teki1", 0, -30, 30, 30),
		}, ONE, 80, RATE, PARAMS)
		expect(mae.groups[1].kyoyo).toBe(0)
		expect(mae.mikataTargets).toEqual({ Tsuika1 = 11, Fukuhei1 = 9 })
	end
)

test(
	"敵軍の奇襲中の伏兵も、目標と出す順は増援と同じく先（共用枠は味方軍だけ）",
	function()
		local plan = kyoyoPlanOf({ teki("t1", 0, -50, 120), kishuOf(teki("tf", 0, 50, 5)) })
		expect(plan.groups[1].kyoyo).toBe(4)
		local teki0 = GeninKotai.tekiTargets(plan, { 0 })
		-- 敵軍の伏兵は先取りの上限なしで兵数まで（共用枠 4 より多い 5）
		expect(teki0.targets).toEqual({ t1 = 75, tf = 5 })
		expect(plan.sakidoriOf).toEqual({})
		local calls, spawn = recorder()
		GeninKotai.fill(plan, teki0, {}, {}, MAX_PER_TICK, spawn)
		expect(calls).toEqual({ { id = "tf", want = 5 }, { id = "t1", want = 3 } })
	end
)

-- 試験用ステージの伏兵の場面。敵将1の部隊 Teki1（兵 30、全部が視界の中で交戦）と、味方の部隊 Tsuika1（省くと兵 25）
local function fukuheiSim(kyoyo: GeninKotai.Kyoyo?, tsuikaPresent: number, tsuikaHeisu: number?): Sim
	local sim = kyoyoSim({
		{ id = "Tsuika1", gun = "Mikatagun", x = 0, z = 30, heisu = tsuikaHeisu or 25, present = tsuikaPresent },
		{ id = "Teki1", gun = "Tekigun", x = 0, z = -30, heisu = 30, present = 30 },
	}, kyoyo)
	sim.seen.Teki1 = true
	return sim
end

-- 伏兵 Fukuhei1（兵 20）が奇襲する（潜んでいる間は部隊の一覧に入らない）。周りに視界の外の位置がある。
-- kishu なら奇襲の戦いの間の印を付ける（窓口の SetKyoyoWaku off では付けない）
local function fukuheiHatsudo(sim: Sim, kishu: boolean)
	table.insert(sim.butai, { id = "Fukuhei1", gun = "Mikatagun", x = 0, z = -20, heisu = 20, present = 0 })
	sim.kishu.Fukuhei1 = if kishu then true else nil
end

test(
	"模擬: Studio の場面（Tsuika1 の見えている 20 体が味方軍の枠を押さえている）では、伏兵が奇襲すると Tsuika1 の目標は 10 に減るが見えている個体は消さず、倒れた分だけ伏兵が出て、Tsuika1 が視界の外へ出たら Tsuika1 は目標まで戻り、伏兵は目標の 11 まで出る（味方軍は 20 体のまま。前の 78daabd は Tsuika1 0・伏兵 20）",
	function()
		local sim = fukuheiSim(KYOYO, 20)
		sim.seen.Tsuika1 = true
		local plan = simStep(sim)
		-- 伏兵の前でも目標は 16（共用枠の前に 20 まで出ていた個体は、見えている間は残る）
		expect(plan.mikataTargets.Tsuika1).toBe(16)
		expect(presentOf(sim)).toEqual({ Tsuika1 = 20, Teki1 = 30 })
		fukuheiHatsudo(sim, true)
		for _ = 1, 3 do
			local after = simStep(sim)
			expect(after.mikataTargets).toEqual({ Tsuika1 = 10, Fukuhei1 = 10 })
		end
		-- 見えている兵で味方軍の枠が埋まっている間は、伏兵も出ない（目の前の兵を消さない）
		expect(presentOf(sim)).toEqual({ Tsuika1 = 20, Teki1 = 30, Fukuhei1 = 0 })
		-- Tsuika1 の個体が倒れた分だけ、伏兵が先に出る。目標は兵数の比なので、Tsuika1 の兵が減ると伏兵の目標が少し増える
		simKill(sim, "Tsuika1", 1)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ Tsuika1 = 19, Teki1 = 30, Fukuhei1 = 1 })
		simKill(sim, "Tsuika1", 2)
		local hetta = simStep(sim)
		expect(hetta.mikataTargets).toEqual({ Tsuika1 = 9, Fukuhei1 = 11 })
		expect(presentOf(sim)).toEqual({ Tsuika1 = 17, Teki1 = 30, Fukuhei1 = 3 })
		-- Tsuika1 が視界の外へ出たら、目標より多い個体を部隊へ戻し、伏兵が目標まで出る
		sim.seen.Tsuika1 = false
		local history = {}
		for _ = 1, 2 do
			simStep(sim)
			table.insert(history, presentOf(sim))
		end
		expect(history).toEqual({
			{ Tsuika1 = 9, Teki1 = 30, Fukuhei1 = 11 },
			{ Tsuika1 = 9, Teki1 = 30, Fukuhei1 = 11 },
		})
		-- 共用枠の前（伏兵の印なし）では、伏兵の目標は兵数の比で 9 までで、Tsuika1 が視界の外へ出ても 9 体
		local mae = fukuheiSim(nil, 20)
		mae.seen.Tsuika1 = true
		simStep(mae)
		fukuheiHatsudo(mae, false)
		simStep(mae)
		expect(simButai(mae, "Fukuhei1").present).toBe(0)
		mae.seen.Tsuika1 = false
		for _ = 1, 3 do
			simStep(mae)
		end
		expect(simButai(mae, "Fukuhei1").present).toBe(9)
	end
)

test(
	"模擬: ほかの味方の部隊が始めから 16 体までしか出ていなければ、伏兵が奇襲した直後の判断で共用枠の 4 体が出る（共用枠の前は 20 体が先に出ていて 0 体）",
	function()
		local sim = fukuheiSim(KYOYO, 0)
		for _ = 1, 3 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ Tsuika1 = 16, Teki1 = 30 })
		-- Tsuika1 は視界の中で交戦している（戻せない）
		sim.seen.Tsuika1 = true
		fukuheiHatsudo(sim, true)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ Tsuika1 = 16, Teki1 = 30, Fukuhei1 = 4 })
		-- 味方軍の枠 20 は超えない。Tsuika1 が倒れた分は伏兵へ
		simStep(sim)
		expect(simButai(sim, "Fukuhei1").present).toBe(4)
		simKill(sim, "Tsuika1", 1)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ Tsuika1 = 15, Teki1 = 30, Fukuhei1 = 5 })
		-- 共用枠を切ると、Tsuika1 が 20 体まで出ていて、伏兵は出ない
		local mae = fukuheiSim(NO_KYOYO, 0)
		for _ = 1, 3 do
			simStep(mae)
		end
		expect(presentOf(mae)).toEqual({ Tsuika1 = 20, Teki1 = 30 })
		mae.seen.Tsuika1 = true
		fukuheiHatsudo(mae, false)
		simStep(mae)
		expect(simButai(mae, "Fukuhei1").present).toBe(0)
	end
)

test(
	"模擬: #113 の場面（味方の部隊 Tsuika1（兵 30）が 16 体見えている所へ、伏兵 Fukuhei1（兵 20）が奇襲）では、伏兵の目標は先取りの 4 と通常の配分の 6 で 10、Tsuika1 の目標は 10（0 にならない）。直後の判断で伏兵が 4 体出て、Tsuika1 の見えている 16 体は消さず、味方軍は 20 体・全体は 80 体を超えない（#181・#113 の PM判断 2026-10-24 11:52）",
	function()
		local sim = fukuheiSim(KYOYO, 0, 30)
		for _ = 1, 3 do
			simStep(sim)
		end
		expect(presentOf(sim)).toEqual({ Tsuika1 = 16, Teki1 = 30 })
		sim.seen.Tsuika1 = true
		fukuheiHatsudo(sim, true)
		local plan = simStep(sim)
		local group = plan.groups[1]
		expect(group.mikataCap).toBe(20)
		expect(group.kyoyo).toBe(4)
		expect(group.sakidori).toBe(4)
		expect(plan.sakidoriOf).toEqual({ Fukuhei1 = 4 })
		-- 残りの 16 を Tsuika1 の 30 と伏兵の残りの 16 の比で 10・6（端数の大きい伏兵へ1つ）
		expect(plan.mikataTargets).toEqual({ Tsuika1 = 10, Fukuhei1 = 10 })
		expect(presentOf(sim)).toEqual({ Tsuika1 = 16, Teki1 = 30, Fukuhei1 = 4 })
		-- Tsuika1 の個体が倒れた分だけ伏兵が出る。Tsuika1 が視界の外へ出たら、Tsuika1 は目標の 10 まで戻り、伏兵が 10 まで出る
		simKill(sim, "Tsuika1", 1)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ Tsuika1 = 15, Teki1 = 30, Fukuhei1 = 5 })
		sim.seen.Tsuika1 = false
		local history = {}
		for _ = 1, 2 do
			local after = simStep(sim)
			expect(after.mikataTargets).toEqual({ Tsuika1 = 10, Fukuhei1 = 10 })
			table.insert(history, presentOf(sim))
		end
		expect(history).toEqual({
			{ Tsuika1 = 10, Teki1 = 30, Fukuhei1 = 10 },
			{ Tsuika1 = 10, Teki1 = 30, Fukuhei1 = 10 },
		})
		-- 奇襲の戦いが終わって伏兵の印が外れると、両方とも共用枠を除いた 16 の中で兵数の比（29 と 20 で 9・7）。見えていない分は戻る
		sim.kishu.Fukuhei1 = nil
		local owari = simStep(sim)
		expect(owari.groups[1].sakidori).toBe(0)
		expect(owari.mikataTargets).toEqual({ Tsuika1 = 9, Fukuhei1 = 7 })
		expect(presentOf(sim)).toEqual({ Tsuika1 = 9, Teki1 = 30, Fukuhei1 = 7 })
		-- 共用枠を切ると（伏兵の印も無い）、Tsuika1 が 20 体まで出ていて、伏兵は出ない（共用枠の前の再現）
		local mae = fukuheiSim(NO_KYOYO, 0, 30)
		for _ = 1, 3 do
			simStep(mae)
		end
		expect(presentOf(mae)).toEqual({ Tsuika1 = 20, Teki1 = 30 })
		mae.seen.Tsuika1 = true
		fukuheiHatsudo(mae, false)
		local maePlan = simStep(mae)
		expect(maePlan.sakidoriOf).toEqual({})
		expect(maePlan.mikataTargets).toEqual({ Tsuika1 = 12, Fukuhei1 = 8 })
		expect(simButai(mae, "Fukuhei1").present).toBe(0)
	end
)

test(
	"模擬: 増援でも同じで、ほかの部隊が 16 体までなら増援（5 兵）が来た直後に 4 体（目標は先取りの 4 と通常の配分の 1 で 5）、ほかの部隊の個体が倒れたら 5 体目が出る",
	function()
		local sim = fukuheiSim(KYOYO, 0)
		for _ = 1, 3 do
			simStep(sim)
		end
		sim.seen.Tsuika1 = true
		table.insert(sim.butai, { id = "Zoen1", gun = "Mikatagun", x = 0, z = 80, heisu = 5, present = 0 })
		sim.zoen.Zoen1 = true
		local plan = simStep(sim)
		expect(plan.sakidoriOf).toEqual({ Zoen1 = 4 })
		expect(plan.mikataTargets).toEqual({ Tsuika1 = 15, Zoen1 = 5 })
		expect(presentOf(sim)).toEqual({ Tsuika1 = 16, Teki1 = 30, Zoen1 = 4 })
		simKill(sim, "Tsuika1", 1)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ Tsuika1 = 15, Teki1 = 30, Zoen1 = 5 })
		-- 共用枠を切ると、Tsuika1 が 20 体で埋めていて増援は出ない
		local mae = fukuheiSim(NO_KYOYO, 0)
		for _ = 1, 3 do
			simStep(mae)
		end
		mae.seen.Tsuika1 = true
		table.insert(mae.butai, { id = "Zoen1", gun = "Mikatagun", x = 0, z = 80, heisu = 5, present = 0 })
		mae.zoen.Zoen1 = true
		simStep(mae)
		expect(simButai(mae, "Zoen1").present).toBe(0)
	end
)

test(
	"先取りは増援と奇襲中の伏兵の合わせて共用枠の 4 まで（その部隊どうしは兵数の比）。増援 2便（兵 5 ずつ）なら 2・2、増援（兵 5）と伏兵（兵 20）なら 1・3 で、残りの 16 はほかの部隊と先取りの後の兵の比で分ける",
	function()
		local nibin = kyoyoPlanOf({
			mikata("Tsuika1", 0, 30, 25, 16),
			zoenOf(mikata("Zoen1", 0, 80, 5)),
			zoenOf(mikata("Zoen2", 0, 90, 5)),
			teki("Teki1", 0, -30, 30, 30),
		})
		expect(nibin.groups[1].sakidori).toBe(4)
		expect(nibin.sakidoriOf).toEqual({ Zoen1 = 2, Zoen2 = 2 })
		-- 16 を 25・3・3 の比で 12.9・1.5・1.5 → 13・2・1（端数の大きい順、同じなら名前の順）
		expect(nibin.mikataTargets).toEqual({ Tsuika1 = 13, Zoen1 = 4, Zoen2 = 3 })
		local mazeru = kyoyoPlanOf({
			mikata("Tsuika1", 0, 30, 25, 16),
			zoenOf(mikata("Zoen1", 0, 80, 5)),
			kishuOf(mikata("Fukuhei1", 0, -20, 20)),
			teki("Teki1", 0, -30, 30, 30),
		})
		expect(mazeru.groups[1].sakidori).toBe(4)
		expect(mazeru.sakidoriOf).toEqual({ Fukuhei1 = 3, Zoen1 = 1 })
		-- 16 を 25・17・4 の比で 8.7・5.9・1.4 → 9・6・1
		expect(mazeru.mikataTargets).toEqual({ Tsuika1 = 9, Fukuhei1 = 9, Zoen1 = 2 })
		expect(sum(mazeru.mikataTargets)).toBe(20)
	end
)

test(
	"模擬: 既定の値（上限 160・割合 0.25・返却 2・共用枠 4。上限は 2026-11-27 の本人の指示で 80 から 160）では、増援・伏兵のいない間、1人の近くの味方軍は 2 体ずつ返させて 36 体まで出て、使われていない共用枠の分も敵軍が使い 124 体（両軍の合計は 160 のまま）。伏兵が来たら視界の外の敵軍から 2 体ずつ返させて 4 体出る",
	function()
		local p = Config.GeninKotai
		local sim = kyoyoSim({
			{ id = "M", gun = "Mikatagun", x = 0, z = 110, heisu = 80, present = 0 },
			{ id = "T", gun = "Tekigun", x = 0, z = -110, heisu = 240, present = 160 },
		}, { waku = p.KyoyoWaku, wariai = p.KyoyoWariai })
		sim.settei = { cap = p.MaxKotai, rate = p.MikataRate, step = p.MikataReclaimStep, maxPerTick = p.MaxPerTick }
		local history = {}
		for _ = 1, 19 do
			simStep(sim)
			table.insert(history, presentOf(sim))
			expect(simTotal(sim)).toBe(p.MaxKotai)
		end
		-- 味方軍の上限 40 から共用枠 4 を除いた 36 まで、18 回の判断で 2 体ずつ（{ M = 2, T = 158 } から
		-- { M = 36, T = 124 } まで。19 回目は変わらない）
		local kitai = {}
		for kai = 1, 19 do
			local m = math.min(kai * 2, 36)
			table.insert(kitai, { M = m, T = 160 - m })
		end
		expect(kitai[1]).toEqual({ M = 2, T = 158 })
		expect(kitai[18]).toEqual({ M = 36, T = 124 })
		expect(kitai[19]).toEqual({ M = 36, T = 124 })
		expect(history).toEqual(kitai)
		-- M は視界の中で戦っていて戻せない。伏兵 F（兵 20）が奇襲すると、視界の外の敵軍から 2 体ずつ返させて共用枠の 4 体まで出る
		sim.seen.M = true
		table.insert(sim.butai, { id = "F", gun = "Mikatagun", x = 0, z = 90, heisu = 20, present = 0 })
		sim.kishu.F = true
		local after = {}
		for _ = 1, 3 do
			simStep(sim)
			table.insert(after, presentOf(sim))
			expect(simTotal(sim)).toBe(p.MaxKotai)
		end
		expect(after).toEqual({
			{ M = 36, T = 122, F = 2 },
			{ M = 36, T = 120, F = 4 },
			{ M = 36, T = 120, F = 4 },
		})
	end
)

test(
	"模擬: 既定の値で、伊賀1の開始時の両軍の部隊（#117 の PM判断 2026-11-04 09:02 の後で味方軍は配置 120、敵軍は配置 519）がみな1人の"
		.. "近くにいても、出ている個体は両軍の合計で上限 160 を超えず、味方軍は共用枠を除く 36 体まで（敵軍の兵が増えても上限と"
		.. "味方軍の枠は変わらない）",
	function()
		local p = Config.GeninKotai
		local butai: { SimButai } = {}
		local heisu = { Mikatagun = 0, Tekigun = 0 }
		for index, item in (Haichi.get("Iga1") :: Haichi.Haichi).butai do
			local value = Haichi.heisuOf("Iga1", item.id) :: number
			heisu[item.gun] += value
			-- 味方軍は北、敵軍は南に並べる（どれも出す半径の内）
			table.insert(butai, {
				id = item.id,
				gun = item.gun,
				x = index * 10 - 40,
				z = if item.gun == "Mikatagun" then 60 else -60,
				heisu = value,
				present = 0,
			})
		end
		expect(heisu).toEqual({ Mikatagun = 120, Tekigun = 519 })
		local sim = kyoyoSim(butai, { waku = p.KyoyoWaku, wariai = p.KyoyoWariai })
		sim.settei = { cap = p.MaxKotai, rate = p.MikataRate, step = p.MikataReclaimStep, maxPerTick = p.MaxPerTick }
		local function mikataOf(): number
			local total = 0
			for _, entry in sim.butai do
				if entry.gun == "Mikatagun" then
					total += entry.present
				end
			end
			return total
		end
		for _ = 1, 30 do
			simStep(sim)
			expect(simTotal(sim) <= p.MaxKotai).toBe(true)
			expect(mikataOf() <= 36).toBe(true)
		end
		-- 上限は 2026-11-27 の本人の指示で 80 から 160。味方軍は上限 40（160 × 0.25）から共用枠 4 を除く 36
		expect(p.MaxKotai).toBe(160)
		expect(simTotal(sim)).toBe(160)
		expect(mikataOf()).toBe(36)
	end
)

test(
	"どんな場面でも、共用枠を使うとほかの味方軍の部隊の目標の合計は味方軍の上限 − 共用枠まで、増援・伏兵の部隊へ先に分けるのは合わせて共用枠まで（共用枠 0 なら兵数まで）で、残りは全部の部隊へ先取りの後の兵数の比、両軍の目標の合計は上限以下。共用枠を切ると共用枠の前の需要と目標の式のまま",
	function()
		local nextNumber = random(181)
		for _ = 1, 400 do
			local members, butai, present, requested = randomScene(nextNumber)
			for _, entry in butai do
				local mark = nextNumber(4)
				if mark < 1 then
					entry.kishu = true
				elseif mark < 2 then
					entry.zoen = true
				end
			end
			local cap = math.floor(nextNumber(100))
			local plan = GeninKotai.planWaku(
				butai,
				members,
				cap,
				RATE,
				{ jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = KYOYO }
			)
			for _, group in plan.groups do
				expect(group.kyoyo).toBe(GeninKotai.kyoyoOf(group.mikataCap, KYOYO))
				local hoka, yusen, yusenHeisu, sakidori = 0, 0, 0, 0
				for _, id in group.mikataButai do
					local target = plan.mikataTargets[id]
					expect(target <= plan.heisuOf[id]).toBe(true)
					if plan.yusen[id] then
						yusen += target
						yusenHeisu += plan.heisuOf[id]
						sakidori += plan.sakidoriOf[id]
						expect(plan.sakidoriOf[id] <= target).toBe(true)
					else
						hoka += target
						expect(plan.sakidoriOf[id]).toBe(nil)
					end
				end
				expect(yusenHeisu).toBe(group.yusenHeisu)
				expect(hoka <= group.mikataCap - group.kyoyo).toBe(true)
				expect(hoka + yusen).toBe(group.mikataTarget)
				expect(group.mikataTarget <= group.mikataCap and group.mikataTarget <= group.quota).toBe(true)
				-- 先取りは合わせて min(Y, k)（共用枠 0 なら Y）まで（足りなければ目標の合計の全部）
				local limit = if group.kyoyo > 0 then math.min(group.yusenHeisu, group.kyoyo) else group.yusenHeisu
				expect(sakidori).toBe(group.sakidori)
				expect(sakidori).toBe(math.min(limit, group.mikataTarget))
				-- 残りは、全部の部隊へ先取りの後の兵数の比（KotaiHaibun.split と同じ）
				local nokori = {}
				for _, id in group.mikataButai do
					table.insert(nokori, plan.heisuOf[id] - (plan.sakidoriOf[id] or 0))
				end
				local shares = KotaiHaibun.split(nokori, nokori, group.mikataTarget - sakidori)
				for position, id in group.mikataButai do
					expect(plan.mikataTargets[id]).toBe((plan.sakidoriOf[id] or 0) + shares[position])
				end
			end
			local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, requested))
			expect(sum(tekiPlan.held) + sum(tekiPlan.targets) <= cap).toBe(true)
			expect(sum(plan.mikataTargets) <= math.floor(cap * RATE + 1e-9)).toBe(true)
			-- 共用枠を切ると（伏兵の印も無い）、需要と味方軍の目標は共用枠の前の式
			for _, entry in butai do
				entry.kishu = nil
			end
			local mae = GeninKotai.planWaku(butai, members, cap, RATE, PARAMS)
			for _, group in mae.groups do
				expect(group.kyoyo).toBe(0)
				expect(group.demand).toBe(group.tekiHeisu + math.min(group.mikataHeisu, group.mikataCap))
				expect(group.mikataTarget).toBe(math.min(group.mikataHeisu, group.mikataCap, group.quota))
			end
		end
	end
)

-- #181 の追加の実測（2026-10-24 の伊賀1。issuecomment-6380954410 の Zoen7・8）の最小の再現。味方の将の部隊 Shou3（兵 30。目標は
-- 共用枠を除いた 16）の見えている shouPresent 体が将のそばで戦い、敵将の部隊 Teki1（兵 30）の 30 体も視界の中で戦っている
local function zoen19Sim(shouPresent: number, kyoyo: GeninKotai.Kyoyo?): Sim
	local sim = kyoyoSim({
		{ id = "Shou3", gun = "Mikatagun", x = 0, z = 30, heisu = 30, present = shouPresent },
		{ id = "Teki1", gun = "Tekigun", x = 0, z = -30, heisu = 30, present = 30 },
	}, kyoyo or KYOYO)
	sim.seen.Shou3 = true
	sim.seen.Teki1 = true
	return sim
end

-- 将の後ろの道から兵 heisu の増援の部隊 id が走って来る（周りは視界の中なので、出すなら煙玉）
local function zoenKuru(sim: Sim, id: string, heisu: number)
	table.insert(sim.butai, { id = id, gun = "Mikatagun", x = 0, z = 80, heisu = heisu, present = 0 })
	sim.zoen[id] = true
	sim.seen[id] = true
end

test(
	"模擬: #181 の 19/20（将の部隊の見えている 19 体のうち 3 体が目標 16 より多い）では、兵 1 の増援が来た直後の判断で 1 体見える。前は、使われていない共用枠を埋めた 3 体を味方軍の予算とまとまりの枠の両方から引いて、味方軍の枠に空きがあるのに出なかった（二重計上）。見えている兵は消さず、味方軍は 20 体・全体は 80 体を超えない",
	function()
		local sim = zoen19Sim(19)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 30 })
		zoenKuru(sim, "Zoen7", 1)
		local plan = simStep(sim)
		local group = plan.groups[1]
		-- 目標は今までどおり（将の部隊は 16、増援は先取りの 1。通常の配分は増援へ回さない）。味方軍の目標の合計 a は 17 で、
		-- 共用枠 4 のうち先取りの 1 を除いた 3 を、将の部隊の目標より多い 3 体が埋めている（はみ出し）
		expect(plan.mikataTargets).toEqual({ Shou3 = 16, Zoen7 = 1 })
		expect(plan.sakidoriOf).toEqual({ Zoen7 = 1 })
		expect(group.mikataTarget).toBe(17)
		expect(group.hamidashi).toBe(3)
		expect(group.mikataWaku).toBe(20)
		-- 前は需要 30 + 17・枠 47 で、まとまりの空き 47 − 49 と味方軍の空き 17 − 19 がどちらも −2（窓口の riyu は Matomari）
		expect(group.demand).toBe(30 + 17 + 3)
		expect(group.quota).toBe(50)
		expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 30, Zoen7 = 1 })
		expect(GeninKotai.mikataWakuOf(plan, 1, presentOf(sim))).toBe(20)
		-- 増援が合流すると（帳簿の兵は合流のときに一度だけ将の部隊へ移る）、見えている個体も将の部隊の個体になり、味方軍は 20 体のまま。
		-- 敵軍の個体は減らない
		table.remove(sim.butai, 3)
		sim.zoen.Zoen7 = nil
		simButai(sim, "Shou3").heisu += 1
		simButai(sim, "Shou3").present += 1
		local gouryu = simStep(sim)
		expect(gouryu.mikataTargets).toEqual({ Shou3 = 16 })
		expect(gouryu.groups[1].hamidashi).toBe(4)
		expect(presentOf(sim)).toEqual({ Shou3 = 20, Teki1 = 30 })
		-- 20/20 で来た次の便（兵 1）は今までどおり出ない（見えている兵を消さない）。返却も求めず、敵軍の補充も止めない
		zoenKuru(sim, "Zoen8", 1)
		for _ = 1, 3 do
			local mantan, stopped = simStep(sim)
			expect(GeninKotai.mikataWakuOf(mantan, 1, presentOf(sim))).toBe(20)
			expect(stopped).toEqual({ false })
		end
		expect(presentOf(sim)).toEqual({ Shou3 = 20, Teki1 = 30, Zoen8 = 0 })
		expect(sim.requests.counts.Zoen8).toBe(nil)
		-- 将の部隊の兵が倒れて 19/20 になったら、次の判断で 1 体見える
		simKill(sim, "Shou3", 1)
		simStep(sim)
		expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 30, Zoen8 = 1 })
	end
)

test(
	"模擬: 見えている味方がちょうど 20 体なら、兵 1 の増援は今までどおり出ない（満員の決まりのまま）",
	function()
		local sim = zoen19Sim(20)
		simStep(sim)
		zoenKuru(sim, "Zoen7", 1)
		for _ = 1, 3 do
			local plan = simStep(sim)
			expect(plan.groups[1].hamidashi).toBe(3)
			expect(plan.groups[1].mikataWaku).toBe(20)
		end
		expect(presentOf(sim)).toEqual({ Shou3 = 20, Teki1 = 30, Zoen7 = 0 })
		expect(sim.requests.counts.Zoen7).toBe(nil)
	end
)

test(
	"模擬: 19/20 で兵 2 の増援・兵 2 の奇襲中の伏兵が来ても、出るのは空いた 1 体だけ（味方軍の 20 体を超えない）。将の部隊の兵が倒れたら 2 体目が出る",
	function()
		for _, kishu in { false, true } do
			local sim = zoen19Sim(19)
			simStep(sim)
			-- 伏兵は草むら（視界の外）から、増援は将の後ろの道（視界の中、煙玉）から出る
			local id = if kishu then "Fukuhei1" else "Zoen7"
			if kishu then
				table.insert(sim.butai, { id = id, gun = "Mikatagun", x = 0, z = -20, heisu = 2, present = 0 })
				sim.kishu[id] = true
			else
				zoenKuru(sim, id, 2)
			end
			local plan = simStep(sim)
			expect(plan.mikataTargets).toEqual({ Shou3 = 16, [id] = 2 })
			expect(plan.groups[1].hamidashi).toBe(2)
			expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 30, [id] = 1 })
			simStep(sim)
			expect(simButai(sim, id).present).toBe(1)
			simKill(sim, "Shou3", 1)
			simStep(sim)
			expect(presentOf(sim)).toEqual({ Shou3 = 18, Teki1 = 30, [id] = 2 })
		end
	end
)

test(
	"模擬: 共用枠を切ると（SetKyoyoWaku off）、19/20 の兵 1 の増援は前から 1 体見える（使われていない共用枠が無いので二重計上が起きない）",
	function()
		local sim = zoen19Sim(19, NO_KYOYO)
		simStep(sim)
		zoenKuru(sim, "Zoen7", 1)
		local plan = simStep(sim)
		expect(plan.groups[1].hamidashi).toBe(0)
		expect(plan.groups[1].mikataTarget).toBe(20)
		expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 30, Zoen7 = 1 })
	end
)

test(
	"模擬: はみ出しは増援のいない間も需要に数えるので、視界の外の敵軍の個体は、増援が来る前・走る間・合流の後で戻されたり出し直されたりしない（前は将の部隊の見えている 3〜4 体の分だけ敵軍が返し、便のたびに上下した）",
	function()
		local sim = zoen19Sim(19)
		sim.seen.Teki1 = false
		local history = {}
		simStep(sim)
		table.insert(history, presentOf(sim))
		zoenKuru(sim, "Zoen7", 1)
		simStep(sim)
		table.insert(history, presentOf(sim))
		table.remove(sim.butai, 3)
		sim.zoen.Zoen7 = nil
		simButai(sim, "Shou3").heisu += 1
		simButai(sim, "Shou3").present += 1
		simStep(sim)
		table.insert(history, presentOf(sim))
		expect(history).toEqual({
			{ Shou3 = 19, Teki1 = 30 },
			{ Shou3 = 19, Teki1 = 30, Zoen7 = 1 },
			{ Shou3 = 20, Teki1 = 30 },
		})
	end
)

test(
	"どんな場面でも、はみ出しは使われていない共用枠（k − 先取り）と Q − a を超えず、味方軍の予算の上限 a + はみ出しは味方軍の上限を超えない。共用枠 0 ならはみ出しは 0",
	function()
		local nextNumber = random(1815)
		for _ = 1, 400 do
			local members, butai, present = randomScene(nextNumber)
			for _, entry in butai do
				local mark = nextNumber(4)
				if mark < 1 then
					entry.kishu = true
				elseif mark < 2 then
					entry.zoen = true
				end
			end
			local cap = math.floor(nextNumber(100))
			for _, kyoyo in { KYOYO, NO_KYOYO } do
				local plan = GeninKotai.planWaku(
					butai,
					members,
					cap,
					RATE,
					{ jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = kyoyo }
				)
				for index, group in plan.groups do
					local waku, hamidashi = GeninKotai.mikataWakuOf(plan, index, present)
					expect(hamidashi >= 0).toBe(true)
					expect(hamidashi <= math.max(group.kyoyo - group.sakidori, 0)).toBe(true)
					expect(waku).toBe(group.mikataTarget + hamidashi)
					expect(waku <= group.mikataCap).toBe(true)
					expect(waku <= group.quota).toBe(true)
					-- 計画のときのはみ出しは、同じ出ている数で数え直しても同じ
					expect(group.hamidashi).toBe(hamidashi)
					expect(group.mikataWaku).toBe(waku)
					if group.kyoyo == 0 then
						expect(hamidashi).toBe(0)
					end
				end
			end
		end
	end
)

-- #181 の PM判断 2026-10-24 17:45（d34569a のはみ出しを需要にも数える方式で進める。上限 80・味方軍 20・見えている兵を消さない条件は
-- 変えない）の確認条件「19/20では空いた1体が見え、20/20では超過せず、合流の兵力移管が一度だけ」を、全体の上限が効く場面と
-- 複数のまとまりで確かめる模擬。members の出撃メンバーで、上限 80・割合 0.25・共用枠 KYOYO・1回の判断で 8 体
local function kakuninSim(members: { KotaiHaibun.Member }, butai: { SimButai }): Sim
	local sim = newSim(members, butai)
	sim.settei = { cap = 80, rate = RATE, step = STEP, maxPerTick = MAX_PER_TICK }
	sim.kyoyo = KYOYO
	return sim
end

-- 位置 (x, z) から兵 heisu の増援の部隊 id が走って来る（視界の中なので、出すなら煙玉）
local function zoenKuruAt(sim: Sim, id: string, heisu: number, x: number, z: number)
	table.insert(sim.butai, { id = id, gun = "Mikatagun", x = x, z = z, heisu = heisu, present = 0 })
	sim.zoen[id] = true
	sim.seen[id] = true
end

-- 増援の部隊 id が将の部隊 shou に合流する。帳簿の兵は Gundan.gouryu で一度だけ将の部隊へ移り（兵数を足すのは1回）、見えている個体は
-- GeninKotaiService.transfer で将の部隊の個体になる（消さず、二重にも数えない）。増援の部隊は戦場から外れる
local function gouryuSim(sim: Sim, id: string, shou: string)
	local zoen = simButai(sim, id)
	table.remove(sim.butai, table.find(sim.butai, zoen) :: number)
	sim.zoen[id] = nil
	sim.seen[id] = nil
	local target = simButai(sim, shou)
	target.heisu += zoen.heisu
	target.present += zoen.present
end

-- 計画 plan のまとまり index に数えた味方軍の部隊の、今の出ている数の合計（合流で外れた部隊は数えない）
local function mikataKotaiOf(sim: Sim, plan: GeninKotai.WakuPlan, index: number): number
	local total = 0
	for _, entry in sim.butai do
		if entry.gun == "Mikatagun" and plan.groupOf[entry.id] == index then
			total += entry.present
		end
	end
	return total
end

test(
	"模擬: #181 の 19/20 で、敵軍の兵が多く全体の上限 80 まで出ていても、兵 1 の増援は視界の外の敵軍の個体 1 体が枠を返した判断で見え、"
		.. "見えている味方軍は 20 体・全体は 80 体を超えない。敵軍の個体がすべて視界の中なら、見えている敵兵を消さずに待ち、敵兵が 1 体"
		.. "倒れたら見える。合流しても見えている味方軍は 20 体・全体は 80 体のまま（#181 の PM判断 2026-10-24 17:45）",
	function()
		for _, tekiSeen in { false, true } do
			local sim = kakuninSim(ONE, {
				{ id = "Shou3", gun = "Mikatagun", x = 0, z = 30, heisu = 30, present = 19 },
				{ id = "Teki1", gun = "Tekigun", x = 0, z = -30, heisu = 100, present = 61 },
			})
			sim.seen.Shou3 = true
			sim.seen.Teki1 = tekiSeen
			local plan = simStep(sim)
			-- 需要 100 + 16 + 3 が上限を超えるので枠は 80。将の部隊の目標より多い 3 体は、はみ出しとして味方軍の予算の上限に入る
			expect(plan.groups[1].quota).toBe(80)
			expect(plan.groups[1].hamidashi).toBe(3)
			expect(plan.groups[1].mikataWaku).toBe(19)
			expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 61 })
			zoenKuru(sim, "Zoen7", 1)
			local kita, stopped = simStep(sim)
			expect(kita.groups[1].mikataWaku).toBe(20)
			-- まとまりの枠が埋まっているので、増援が敵軍に枠の返却を求め、そのまとまりの敵軍の補充を止める
			expect(stopped).toEqual({ true })
			expect(sim.requests.counts.Zoen7).toBe(1)
			if tekiSeen then
				-- 視界の中の敵兵は味方軍の枠のためには消さない（全体 80 のまま、増援は見えずに待つ）
				for _ = 1, 3 do
					simStep(sim)
					expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 61, Zoen7 = 0 })
				end
				simKill(sim, "Teki1", 1)
				simStep(sim)
			end
			expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 60, Zoen7 = 1 })
			expect(simTotal(sim)).toBe(80)
			-- 見えたら返却の求めを外し、敵軍の補充も止めないが、味方軍の 20 体の分の枠は敵軍に戻さない
			local mieta, stoppedAfter = simStep(sim)
			expect(stoppedAfter).toEqual({ false })
			expect(sim.requests.counts.Zoen7).toBe(nil)
			expect(GeninKotai.mikataWakuOf(mieta, 1, presentOf(sim))).toBe(20)
			expect(presentOf(sim)).toEqual({ Shou3 = 19, Teki1 = 60, Zoen7 = 1 })
			-- 合流で見えている 1 体は将の部隊の個体になり、はみ出しが 3 から 4 になる（同じ個体を味方軍の予算に二重に数えない）
			gouryuSim(sim, "Zoen7", "Shou3")
			local gouryu = simStep(sim)
			expect(gouryu.mikataTargets).toEqual({ Shou3 = 16 })
			expect(gouryu.groups[1].hamidashi).toBe(4)
			expect(GeninKotai.mikataWakuOf(gouryu, 1, presentOf(sim))).toBe(20)
			expect(presentOf(sim)).toEqual({ Shou3 = 20, Teki1 = 60 })
			expect(simTotal(sim)).toBe(80)
		end
	end
)

test(
	"模擬: 離れた2人（まとまりが2つ。取り分 40・味方軍の上限 10・共用枠 2 ずつ）で、9/10 のまとまりへ来た兵 1 の増援は 1 体見え、"
		.. "10/10 のまとまりへ来た兵 1 の増援は見えない。はみ出しはまとまりごとに数え、まとまりの味方軍の上限 10 と全体の上限 80 を"
		.. "超えず、もう片方のまとまりの枠と敵軍を変えない。合流の前後で見えている味方軍の数は変わらず、10/10 の側も兵が倒れれば見える",
	function()
		local sim = kakuninSim({ { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }, {
			{ id = "ShouA", gun = "Mikatagun", x = 0, z = 30, heisu = 30, present = 9 },
			{ id = "TekiA", gun = "Tekigun", x = 0, z = -30, heisu = 30, present = 30 },
			{ id = "ShouB", gun = "Mikatagun", x = 500, z = 30, heisu = 30, present = 10 },
			{ id = "TekiB", gun = "Tekigun", x = 500, z = -30, heisu = 30, present = 30 },
		})
		for _, id in { "ShouA", "TekiA", "ShouB", "TekiB" } do
			sim.seen[id] = true
		end
		local plan = simStep(sim)
		local a, b = plan.groupOf.ShouA, plan.groupOf.ShouB
		expect({ a, b }).toEqual({ 1, 2 })
		for _, group in plan.groups do
			expect(group.share).toBe(40)
			expect(group.mikataCap).toBe(10)
			expect(group.kyoyo).toBe(2)
		end
		-- ほかの部隊の目標は 10 − 2 = 8。A は 9 体（はみ出し 1）、B は 10 体（はみ出し 2）
		expect(plan.mikataTargets).toEqual({ ShouA = 8, ShouB = 8 })
		expect({ plan.groups[a].hamidashi, plan.groups[b].hamidashi }).toEqual({ 1, 2 })
		expect({ plan.groups[a].quota, plan.groups[b].quota }).toEqual({ 39, 40 })
		expect(presentOf(sim)).toEqual({ ShouA = 9, TekiA = 30, ShouB = 10, TekiB = 30 })
		-- 両方のまとまりに兵 1 の便が同時に来る
		zoenKuruAt(sim, "ZoenA", 1, 0, 80)
		zoenKuruAt(sim, "ZoenB", 1, 500, 80)
		local kita = simStep(sim)
		expect(kita.mikataTargets).toEqual({ ShouA = 8, ZoenA = 1, ShouB = 8, ZoenB = 1 })
		expect({ kita.groups[a].hamidashi, kita.groups[b].hamidashi }).toEqual({ 1, 1 })
		expect({ kita.groups[a].mikataWaku, kita.groups[b].mikataWaku }).toEqual({ 10, 10 })
		expect({ kita.groups[a].quota, kita.groups[b].quota }).toEqual({ 40, 40 })
		expect(presentOf(sim)).toEqual({ ShouA = 9, ZoenA = 1, TekiA = 30, ShouB = 10, ZoenB = 0, TekiB = 30 })
		expect(sim.requests.counts.ZoenB).toBe(nil)
		expect({ mikataKotaiOf(sim, kita, a), mikataKotaiOf(sim, kita, b) }).toEqual({ 10, 10 })
		expect(simTotal(sim)).toBe(80)
		-- A の増援が合流しても、A の見えている味方軍は 10 体のまま（はみ出しは 2）。B の枠と敵軍は変わらない
		gouryuSim(sim, "ZoenA", "ShouA")
		local gouryu = simStep(sim)
		expect(gouryu.groups[a].hamidashi).toBe(2)
		expect(mikataKotaiOf(sim, gouryu, a)).toBe(10)
		expect(gouryu.groups[b].quota).toBe(40)
		expect(presentOf(sim)).toEqual({ ShouA = 10, TekiA = 30, ShouB = 10, ZoenB = 0, TekiB = 30 })
		-- B の将の部隊の兵が 1 体倒れて 9/10 になったら、B の増援が 1 体見える
		simKill(sim, "ShouB", 1)
		local taoreta = simStep(sim)
		expect(presentOf(sim)).toEqual({ ShouA = 10, TekiA = 30, ShouB = 9, ZoenB = 1, TekiB = 30 })
		expect({ mikataKotaiOf(sim, taoreta, a), mikataKotaiOf(sim, taoreta, b) }).toEqual({ 10, 10 })
		expect(simTotal(sim)).toBe(80)
	end
)

test(
	"模擬: 人数の重み（近くの2人と離れた1人。取り分 53・27、味方軍の上限 13・6、共用枠 2・1）でも、はみ出しはまとまりの使われていない"
		.. "共用枠の分だけで、12/13 の側の兵 1 の増援は視界の外の敵兵 1 体が返した枠で見え、共用枠 1 の側の 6/6 では見えない（先取りが"
		.. "共用枠と同じで、はみ出しは 0）。取り分の小さいまとまりの枠 27 は、ほかのまとまりのはみ出しで減らない",
	function()
		local sim = kakuninSim(
			{ { id = "A", x = 0, z = 0 }, { id = "A2", x = 20, z = 0 }, { id = "B", x = 500, z = 0 } },
			{
				{ id = "ShouA", gun = "Mikatagun", x = 0, z = 30, heisu = 30, present = 12 },
				{ id = "TekiA", gun = "Tekigun", x = 0, z = -30, heisu = 60, present = 41 },
				{ id = "ShouB", gun = "Mikatagun", x = 500, z = 30, heisu = 30, present = 6 },
				{ id = "TekiB", gun = "Tekigun", x = 500, z = -30, heisu = 30, present = 21 },
			}
		)
		sim.seen.ShouA = true
		sim.seen.ShouB = true
		sim.seen.TekiB = true
		local plan = simStep(sim)
		local a, b = plan.groupOf.ShouA, plan.groupOf.ShouB
		expect({ plan.groups[a].share, plan.groups[b].share }).toEqual({ 53, 27 })
		expect({ plan.groups[a].mikataCap, plan.groups[b].mikataCap }).toEqual({ 13, 6 })
		expect({ plan.groups[a].kyoyo, plan.groups[b].kyoyo }).toEqual({ 2, 1 })
		expect(plan.mikataTargets).toEqual({ ShouA = 11, ShouB = 5 })
		expect({ plan.groups[a].hamidashi, plan.groups[b].hamidashi }).toEqual({ 1, 1 })
		expect({ plan.groups[a].quota, plan.groups[b].quota }).toEqual({ 53, 27 })
		expect(presentOf(sim)).toEqual({ ShouA = 12, TekiA = 41, ShouB = 6, TekiB = 21 })
		expect(simTotal(sim)).toBe(80)
		zoenKuruAt(sim, "ZoenA", 1, 0, 80)
		zoenKuruAt(sim, "ZoenB", 1, 500, 80)
		local kita = simStep(sim)
		expect(kita.mikataTargets).toEqual({ ShouA = 11, ZoenA = 1, ShouB = 5, ZoenB = 1 })
		expect({ kita.groups[a].hamidashi, kita.groups[b].hamidashi }).toEqual({ 1, 0 })
		expect({ kita.groups[a].mikataWaku, kita.groups[b].mikataWaku }).toEqual({ 13, 6 })
		expect({ kita.groups[a].quota, kita.groups[b].quota }).toEqual({ 53, 27 })
		-- A は視界の外の敵兵 1 体が枠を返して増援が見える。B は味方軍の上限 6 まで見えているので出ない（返却も求めない）
		expect(presentOf(sim)).toEqual({ ShouA = 12, ZoenA = 1, TekiA = 40, ShouB = 6, ZoenB = 0, TekiB = 21 })
		expect(sim.requests.counts.ZoenB).toBe(nil)
		expect({ mikataKotaiOf(sim, kita, a), mikataKotaiOf(sim, kita, b) }).toEqual({ 13, 6 })
		expect(simTotal(sim)).toBe(80)
		-- B の将の部隊の兵が倒れて 5/6 になったら、B の増援が 1 体見える（視界の中の敵兵は消さず、空いた枠を使う）
		simKill(sim, "ShouB", 1)
		local taoreta = simStep(sim)
		expect(taoreta.groups[b].quota).toBe(27)
		expect(presentOf(sim)).toEqual({ ShouA = 12, ZoenA = 1, TekiA = 40, ShouB = 5, ZoenB = 1, TekiB = 21 })
		expect({ mikataKotaiOf(sim, taoreta, a), mikataKotaiOf(sim, taoreta, b) }).toEqual({ 13, 6 })
		expect(simTotal(sim)).toBe(80)
	end
)

test(
	"模擬: どんな場面でも（出撃メンバー 1〜4 人・共用枠あり・増援の便が来て合流し、伏兵が奇襲し、兵が倒れ、視界が変わる）、まとまりの"
		.. "見えている味方軍は味方軍の上限を、見えている全体は上限 80 を超えず、はみ出しは使われていない共用枠を、a + はみ出しは味方軍の"
		.. "上限と枠を超えない。まとまりの枠の合計は 80 以下で、どのまとまりの枠も、需要と人数の比の取り分の小さい方を下回らない"
		.. "（はみ出しは自分のまとまりの取り分と余りの中で数え、ほかのまとまりの取り分を奪わない。#181 の PM判断 2026-10-24 17:45）",
	function()
		local nextNumber = random(1817)
		local hamidashiSteps, nigumiSteps = 0, 0
		for _ = 1, 100 do
			local members = {}
			for index = 1, 1 + math.floor(nextNumber(4)) do
				table.insert(members, { id = `P{index}`, x = nextNumber(600), z = nextNumber(600) })
			end
			-- 部隊は、だれかの近く（150 以内の四角）に置く。位置は流す間に変えない（まとまりと出す対象の決まりを固定する）
			local butai: { SimButai } = {}
			local shouList: { string } = {}
			for index = 1, 2 + math.floor(nextNumber(6)) do
				local gun: Gun.Gun = if nextNumber(2) < 1 then "Mikatagun" else "Tekigun"
				local id = `{if gun == "Mikatagun" then "Shou" else "Teki"}{index}`
				local near = members[1 + math.floor(nextNumber(#members))]
				table.insert(butai, {
					id = id,
					gun = gun,
					x = near.x + nextNumber(300) - 150,
					z = near.z + nextNumber(300) - 150,
					heisu = 5 + math.floor(nextNumber(50)),
					present = 0,
				})
				if gun == "Mikatagun" then
					table.insert(shouList, id)
				end
			end
			local sim = kakuninSim(members, butai)
			-- 視界の中で近い（戻せない）部隊を多めにする（目標より多い個体が残る場面を作る）
			for _, entry in butai do
				local view = nextNumber(3)
				sim.seen[entry.id] = if view < 2 then true else nil
				sim.farSeen[entry.id] = if view >= 2 and nextNumber(2) < 1 then true else nil
			end
			local gouryuSaki: { [string]: string } = {}
			local bin = 0
			for _ = 1, 60 do
				local kind = nextNumber(10)
				if kind < 2 and #shouList > 0 then
					-- 便: 将の部隊と同じ位置へ兵 1〜5（1 が多い）の増援が来る
					local shou = shouList[1 + math.floor(nextNumber(#shouList))]
					local at = simButai(sim, shou)
					bin += 1
					local id = `Zoen{bin}`
					zoenKuruAt(sim, id, if nextNumber(2) < 1 then 1 else 1 + math.floor(nextNumber(5)), at.x, at.z)
					gouryuSaki[id] = shou
				elseif kind < 4 then
					-- 合流（将の部隊へ兵数と見えている個体を一度だけ移す）
					local ids = {}
					for id in gouryuSaki do
						table.insert(ids, id)
					end
					table.sort(ids)
					if #ids > 0 then
						local id = ids[1 + math.floor(nextNumber(#ids))]
						gouryuSim(sim, id, gouryuSaki[id])
						gouryuSaki[id] = nil
					end
				elseif kind < 6 then
					-- 見えている個体が 1 体倒れる
					local alive = {}
					for _, entry in sim.butai do
						if entry.present > 0 then
							table.insert(alive, entry.id)
						end
					end
					if #alive > 0 then
						simKill(sim, alive[1 + math.floor(nextNumber(#alive))], 1)
					end
				elseif kind < 7 and #shouList > 0 then
					-- 奇襲の戦いの間の伏兵の印を付け外しする
					local shou = shouList[1 + math.floor(nextNumber(#shouList))]
					sim.kishu[shou] = if sim.kishu[shou] then nil else true
				else
					-- 視界が変わる（視界の中で近い・視界の中で遠い・視界の外）
					local entry = sim.butai[1 + math.floor(nextNumber(#sim.butai))]
					local view = nextNumber(3)
					sim.seen[entry.id] = if view < 1 then true else nil
					sim.farSeen[entry.id] = if view >= 1 and view < 2 then true else nil
				end
				local plan = simStep(sim)
				local present = presentOf(sim)
				local quotaSum = 0
				local mitaHamidashi = false
				for index, group in plan.groups do
					quotaSum += group.quota
					local waku, hamidashi = GeninKotai.mikataWakuOf(plan, index, present)
					expect(mikataKotaiOf(sim, plan, index) <= group.mikataCap).toBe(true)
					expect(hamidashi <= math.max(group.kyoyo - group.sakidori, 0)).toBe(true)
					expect(waku <= group.mikataCap and waku <= group.quota).toBe(true)
					expect(group.quota >= math.min(group.demand, group.share)).toBe(true)
					if hamidashi > 0 then
						mitaHamidashi = true
					end
				end
				expect(quotaSum <= 80).toBe(true)
				expect(simTotal(sim) <= 80).toBe(true)
				if mitaHamidashi then
					hamidashiSteps += 1
					if #plan.groups >= 2 then
						nigumiSteps += 1
					end
				end
			end
		end
		-- はみ出しのある判断を、まとまりが2つ以上の場面でも通している
		expect(hamidashiSteps > 0).toBe(true)
		expect(nigumiSteps > 0).toBe(true)
	end
)

test(
	"個体の上限は、書いたステージだけ別の値で、ほかのステージとロビーは MaxKotai（#203）",
	function()
		local p = Config.GeninKotai
		expect(GeninKotai.maxKotaiOf(nil)).toBe(p.MaxKotai)
		expect(GeninKotai.maxKotaiOf("Iga1")).toBe(p.MaxKotai)
		expect(GeninKotai.maxKotaiOf("Iga1Haiboku")).toBe(p.MaxKotai)
		-- 伊賀2 の新しい配置は、#205（2026-11-29）で伊賀1 と同じ上限に戻した。今は書いたステージが無い
		expect(p.MaxKotaiStage).toEqual({})
		expect(GeninKotai.maxKotaiOf("Iga2Shin")).toBe(p.MaxKotai)
		-- 書いたステージは、その値
		local aru = table.clone(p)
		aru.MaxKotaiStage = { X = 200 }
		expect(GeninKotai.maxKotaiOf("X", aru)).toBe(200)
		expect(GeninKotai.maxKotaiOf("Iga1", aru)).toBe(p.MaxKotai)
		expect(GeninKotai.maxKotaiOf(nil, aru)).toBe(p.MaxKotai)
		-- 表の無い設定は MaxKotai
		local nashi = table.clone(p)
		nashi.MaxKotaiStage = nil
		expect(GeninKotai.maxKotaiOf("Iga2Shin", nashi)).toBe(p.MaxKotai)
	end
)

test(
	"1回の判断で出す上限と補充の停止の間の残りは、書いたステージだけ別で、ほかのステージとロビーは今までどおり（#203）",
	function()
		local p = Config.GeninKotai
		expect(GeninKotai.maxPerTickOf(nil)).toBe(p.MaxPerTick)
		expect(GeninKotai.maxPerTickOf("Iga1")).toBe(p.MaxPerTick)
		-- 伊賀2 の新しい配置は、#205（2026-11-29）で伊賀1 と同じに戻した。今は書いたステージが無い
		expect(p.MaxPerTickStage).toEqual({})
		expect(p.HojuTomeNokoriStage).toEqual({})
		expect(GeninKotai.maxPerTickOf("Iga2Shin")).toBe(p.MaxPerTick)
		expect(GeninKotai.tomeNokoriOf(nil)).toBe(false)
		expect(GeninKotai.tomeNokoriOf("Iga1")).toBe(false)
		expect(GeninKotai.tomeNokoriOf("Iga1Haiboku")).toBe(false)
		expect(GeninKotai.tomeNokoriOf("Iga2Shin")).toBe(false)
		-- 書いたステージは、その値
		local aru = table.clone(p)
		aru.MaxPerTickStage = { X = 16 }
		aru.HojuTomeNokoriStage = { X = true }
		expect(GeninKotai.maxPerTickOf("X", aru)).toBe(16)
		expect(GeninKotai.maxPerTickOf("Iga1", aru)).toBe(p.MaxPerTick)
		expect(GeninKotai.tomeNokoriOf("X", aru)).toBe(true)
		expect(GeninKotai.tomeNokoriOf("Iga1", aru)).toBe(false)
		expect(GeninKotai.tomeNokoriOf(nil, aru)).toBe(false)
		-- 表の無い設定は今までどおり
		local nashi = table.clone(p)
		nashi.MaxPerTickStage = nil
		nashi.HojuTomeNokoriStage = nil
		expect(GeninKotai.maxPerTickOf("Iga2Shin", nashi)).toBe(p.MaxPerTick)
		expect(GeninKotai.tomeNokoriOf("Iga2Shin", nashi)).toBe(false)
	end
)

test(
	"プールの先読みと置ける数は、ステージの上限の倍率で増やし、既定の上限のステージは Config のまま（#203）",
	function()
		local pool = Config.KotaiPool
		for _, gun in Gun.list do
			for _, stageId in { "Iga1", "Iga1Haiboku" } do
				local prewarm, limit = GeninKotai.poolOf(stageId, gun)
				expect(prewarm).toBe(pool.Prewarm[gun])
				expect(limit).toBe(pool.MaxIdle[gun])
			end
			local prewarm, limit = GeninKotai.poolOf(nil, gun)
			expect(prewarm).toBe(pool.Prewarm[gun])
			expect(limit).toBe(pool.MaxIdle[gun])
		end
		-- 伊賀2 の新しい配置は、#205（2026-11-29）で既定の上限に戻したので Config のまま
		expect({ GeninKotai.poolOf("Iga2Shin", "Tekigun") }).toEqual({ pool.Prewarm.Tekigun, pool.MaxIdle.Tekigun })
		expect({ GeninKotai.poolOf("Iga2Shin", "Mikatagun") }).toEqual({
			pool.Prewarm.Mikatagun,
			pool.MaxIdle.Mikatagun,
		})
		-- 上限 200 のステージは、敵軍を上限まで、味方軍を上限 × MikataRate まで先に作る
		local nihyaku = table.clone(Config.GeninKotai)
		nihyaku.MaxKotaiStage = { X = 200 }
		local cap = GeninKotai.maxKotaiOf("X", nihyaku)
		local tekiPrewarm, tekiLimit = GeninKotai.poolOf("X", "Tekigun", nihyaku)
		local mikataPrewarm, mikataLimit = GeninKotai.poolOf("X", "Mikatagun", nihyaku)
		expect(tekiPrewarm).toBe(cap)
		expect(mikataPrewarm).toBe(math.floor(cap * Config.GeninKotai.MikataRate))
		expect({ tekiPrewarm, tekiLimit, mikataPrewarm, mikataLimit }).toEqual({ 200, 300, 50, 75 })
		-- 端数は切り上げる（上限 170 なら 160 → 170、40 → 43）
		local hasu = table.clone(Config.GeninKotai)
		hasu.MaxKotaiStage = { X = 170 }
		expect(GeninKotai.poolOf("X", "Tekigun", hasu)).toBe(170)
		expect(GeninKotai.poolOf("X", "Mikatagun", hasu)).toBe(43)
	end
)

test(
	"タッチの端末がいる戦場は個体の上限が 7 掛け（160 → 112）で、味方軍の割合は同じ。PC だけの戦場と倍率 1 は変わらない（#204）",
	function()
		local p = Config.GeninKotai
		expect(p.TouchBairitsu).toBe(0.7)
		for _, stageId in { "Iga1", "Iga2Shin", "Iga1Haiboku", "Test" } do
			expect(GeninKotai.capOf(stageId, false)).toBe(160)
			expect(GeninKotai.capOf(stageId, true)).toBe(112)
		end
		expect(GeninKotai.capOf(nil, true)).toBe(112)
		-- 味方軍の枠は上限 × MikataRate のまま（1 人なら 40 → 28）
		expect(math.floor(GeninKotai.capOf("Iga1", false) * p.MikataRate)).toBe(40)
		expect(math.floor(GeninKotai.capOf("Iga1", true) * p.MikataRate)).toBe(28)
		-- ステージの上限を書いたステージにも同じ比で掛かる（200 → 140）
		local nihyaku = table.clone(p)
		nihyaku.MaxKotaiStage = { X = 200 }
		expect(GeninKotai.capOf("X", false, nihyaku)).toBe(200)
		expect(GeninKotai.capOf("X", true, nihyaku)).toBe(140)
		expect(GeninKotai.capOf("Iga1", true, nihyaku)).toBe(112)
		-- 倍率 1 は端末を問わず同じ（前の動き）
		local ichi = table.clone(p)
		ichi.TouchBairitsu = 1
		expect(GeninKotai.capOf("Iga1", true, ichi)).toBe(160)
		expect(GeninKotai.capOf("X", true, ichi)).toBe(160)
		-- 端数は切り捨て、1 より下げない
		local hasu = table.clone(p)
		hasu.MaxKotai = 55
		expect(GeninKotai.capOf(nil, true, hasu)).toBe(38)
		hasu.TouchBairitsu = 0
		expect(GeninKotai.capOf(nil, true, hasu)).toBe(1)
	end
)

test(
	"混ざった組は 1 人でもタッチの端末がいれば 7 掛けで、タッチの人が抜けたら元の上限（#204）",
	function()
		local Tanmatsu = require("./Tanmatsu")
		local function capOf(kinds: { Tanmatsu.Kind }): number
			return GeninKotai.capOf("Iga2Shin", Tanmatsu.touchAri(kinds))
		end
		expect(capOf({ "Pc" })).toBe(160)
		expect(capOf({ "Pc", "Pc", "Pc", "Pc" })).toBe(160)
		expect(capOf({ "Touch" })).toBe(112)
		expect(capOf({ "Pc", "Touch", "Pc" })).toBe(112)
		expect(capOf({ "Pc", "Pc" })).toBe(160)
		-- 出撃メンバーがいない（ロビー）は元の上限
		expect(capOf({})).toBe(160)
	end
)

test(
	"上限が下がるときは今いる個体を消さず、減るのに合わせて下げる。上がるときと最初はすぐ（#204）",
	function()
		-- 最初はそのまま
		expect(GeninKotai.yuruyakaCap(nil, 112, 0)).toBe(112)
		expect(GeninKotai.yuruyakaCap(nil, 160, 150)).toBe(160)
		-- 160 体出ている所へタッチの人が入った: 今いる 160 を上限にして新しく出さず、撃破で減るのに合わせて 112 まで下げる
		expect(GeninKotai.yuruyakaCap(160, 112, 160)).toBe(160)
		expect(GeninKotai.yuruyakaCap(160, 112, 150)).toBe(150)
		expect(GeninKotai.yuruyakaCap(150, 112, 131)).toBe(131)
		expect(GeninKotai.yuruyakaCap(131, 112, 140)).toBe(131)
		expect(GeninKotai.yuruyakaCap(131, 112, 90)).toBe(112)
		expect(GeninKotai.yuruyakaCap(112, 112, 90)).toBe(112)
		-- 今出ている数が新しい上限より少なければ、すぐ新しい上限
		expect(GeninKotai.yuruyakaCap(160, 112, 40)).toBe(112)
		-- タッチの人が抜けたら、すぐ元の上限
		expect(GeninKotai.yuruyakaCap(112, 160, 112)).toBe(160)
		expect(GeninKotai.yuruyakaCap(131, 160, 131)).toBe(160)
	end
)

test(
	"タッチの端末がいる戦場は、プールの先読みと置ける数も 7 掛けの上限に合わせる（#204）",
	function()
		local pool = Config.KotaiPool
		expect({ GeninKotai.poolOf("Iga1", "Tekigun", nil, nil, false) }).toEqual({
			pool.Prewarm.Tekigun,
			pool.MaxIdle.Tekigun,
		})
		expect({ GeninKotai.poolOf("Iga1", "Tekigun") }).toEqual({ pool.Prewarm.Tekigun, pool.MaxIdle.Tekigun })
		expect({ GeninKotai.poolOf("Iga1", "Tekigun", nil, nil, true) }).toEqual({ 112, 168 })
		expect({ GeninKotai.poolOf("Iga1", "Mikatagun", nil, nil, true) }).toEqual({ 28, 42 })
		expect({ GeninKotai.poolOf("Iga2Shin", "Tekigun", nil, nil, true) }).toEqual({ 112, 168 })
		expect({ GeninKotai.poolOf(nil, "Mikatagun", nil, nil, true) }).toEqual({ 28, 42 })
	end
)

-- 先に出す数（部隊の省ける欄。#356）

local function sakiTeki(
	id: string,
	x: number,
	z: number,
	heisu: number,
	saki: number?,
	present: number?
): GeninKotai.ButaiState
	return { id = id, gun = "Tekigun", x = x, z = z, heisu = heisu, present = present or 0, saki = saki }
end

test(
	"先に出す数のある敵軍の部隊は、まとまりの敵軍の枠から先にその数を取り、残りを通常の配分で分ける（#356）",
	function()
		-- 枠 40 を兵 60 の 2 部隊で分ける。欄が無ければ 20 ずつ
		local nashi = planOf({ teki("t1", 0, -50, 60), teki("t2", 0, 50, 60) })
		expect(targetsOf(nashi)).toEqual({ t1 = 20, t2 = 20 })
		-- t2 に 14 を先に分け、残りの 26 を兵数の比（60 と、先に分けた分を除いた 46）で分ける
		local ari = planOf({ teki("t1", 0, -50, 60), sakiTeki("t2", 0, 50, 60, 14) })
		expect(ari.sakiOf).toEqual({ t2 = 14 })
		expect(targetsOf(ari)).toEqual({ t1 = 15, t2 = 25 })
		-- まとまりの枠・需要・敵軍の目標の合計は変わらない
		expect(ari.groups[1].quota).toBe(nashi.groups[1].quota)
		expect(ari.groups[1].demand).toBe(nashi.groups[1].demand)
		expect(sum(targetsOf(ari))).toBe(sum(targetsOf(nashi)))
		-- 兵数の少ない部隊でも、先に出す数までは取れる（欄が無ければ兵数の比で 4）。残りの 26 は、兵数の比（180 と、先に分けた
		-- 分を除いた 6）で 25.16 と 0.84 → 端数の大きいほうへ 1 つ足して 25 と 1
		local sho = planOf({ teki("t1", 0, -50, 180), teki("t2", 0, 50, 20) })
		expect(targetsOf(sho)).toEqual({ t1 = 36, t2 = 4 })
		local shoAri = planOf({ teki("t1", 0, -50, 180), sakiTeki("t2", 0, 50, 20, 14) })
		expect(targetsOf(shoAri)).toEqual({ t1 = 25, t2 = 15 })
	end
)

test(
	"先に出す数は、兵数と敵軍の枠を超えない。0 以下と端数は切り捨てる（#356）",
	function()
		-- 兵 5 の部隊に 14 を書いても 5 まで
		local plan = planOf({ teki("t1", 0, -50, 60), sakiTeki("t2", 0, 50, 5, 14) })
		expect(targetsOf(plan)).toEqual({ t1 = 35, t2 = 5 })
		-- 味方軍が枠を押さえて敵軍の枠が 6 しか無ければ、6 まで（ほかの敵軍の部隊は 0）
		local semai = planOf({ teki("t1", 0, -50, 60), sakiTeki("t2", 0, 50, 60, 14) })
		expect(targetsOf(semai, { 34 })).toEqual({ t1 = 0, t2 = 6 })
		-- 0・負の数は欄なし、端数は切り捨て
		expect(planOf({ sakiTeki("t2", 0, 50, 60, 0) }).sakiOf).toEqual({})
		expect(planOf({ sakiTeki("t2", 0, 50, 60, -3) }).sakiOf).toEqual({})
		expect(planOf({ sakiTeki("t2", 0, 50, 60, 0.9) }).sakiOf).toEqual({})
		expect(planOf({ sakiTeki("t2", 0, 50, 60, 14.9) }).sakiOf).toEqual({ t2 = 14 })
	end
)

test(
	"先に出す数のある部隊が 2 つなら、その部隊どうしは先に出す数の比で分け、増援・伏兵の先取りはその前（#356）",
	function()
		-- 敵軍の枠 10 に、先に出す数 14 と 7 → 7 と 3（残りの大きい順に 1 つ足して 7・3）
		local plan = planOf({ sakiTeki("t1", 0, -50, 60, 14), sakiTeki("t2", 0, 50, 60, 7) })
		expect(targetsOf(plan, { 30 })).toEqual({ t1 = 7, t2 = 3 })
		-- 増援の部隊（兵 8）が先に兵数まで取り、その次に先に出す数、残りが通常の配分
		local zoen: GeninKotai.ButaiState =
			{ id = "z1", gun = "Tekigun", x = 20, z = 0, heisu = 8, present = 0, zoen = true }
		local narabu = planOf({ teki("t1", 0, -50, 60), sakiTeki("t2", 0, 50, 60, 14), zoen })
		local targets = targetsOf(narabu)
		expect(targets.z1).toBe(8)
		expect(targets.t2 >= 14).toBe(true)
		expect(sum(targets)).toBe(40)
		-- 増援・伏兵の部隊に欄を重ねても、先取り（兵数まで）のまま（二重に数えない）
		local kasane: GeninKotai.ButaiState =
			{ id = "z1", gun = "Tekigun", x = 20, z = 0, heisu = 8, present = 0, zoen = true, saki = 3 }
		expect(targetsOf(planOf({ teki("t1", 0, -50, 60), kasane }))).toEqual(
			targetsOf(planOf({ teki("t1", 0, -50, 60), zoen }))
		)
	end
)

test(
	"味方軍の部隊の先に出す数は、味方軍の目標の合計の中で先に分ける（合計・共用枠・はみ出しは変わらない。#356）",
	function()
		local function narabe(saki: number?): { GeninKotai.ButaiState }
			local m2: GeninKotai.ButaiState =
				{ id = "m2", gun = "Mikatagun", x = 0, z = 60, heisu = 40, present = 0, saki = saki }
			return { mikata("m1", 0, 50, 40), m2, teki("t1", 0, -50, 60) }
		end
		-- 味方軍の上限 10。欄が無ければ 5 ずつ
		local nashi = planOf(narabe(nil))
		expect(nashi.mikataTargets).toEqual({ m1 = 5, m2 = 5 })
		local ari = planOf(narabe(6))
		expect(ari.mikataTargets).toEqual({ m1 = 2, m2 = 8 })
		expect(ari.groups[1].mikataTarget).toBe(nashi.groups[1].mikataTarget)
		expect(ari.groups[1].sakidori).toBe(0)
		expect(ari.groups[1].hamidashi).toBe(nashi.groups[1].hamidashi)
		expect(ari.sakidoriOf).toEqual({})
		-- 共用枠のあるまとまりでも、味方軍の目標の合計・共用枠・需要・枠は同じ
		local params = { jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = KYOYO }
		local kyoyoNashi = GeninKotai.planWaku(narabe(nil), ONE, 80, RATE, params)
		local kyoyoAri = GeninKotai.planWaku(narabe(6), ONE, 80, RATE, params)
		for _, key in { "mikataTarget", "kyoyo", "demand", "quota", "sakidori", "hamidashi", "mikataWaku" } do
			expect((kyoyoAri.groups[1] :: any)[key]).toBe((kyoyoNashi.groups[1] :: any)[key])
		end
		expect(sum(kyoyoAri.mikataTargets)).toBe(sum(kyoyoNashi.mikataTargets))
		expect(kyoyoAri.mikataTargets.m2 >= 6).toBe(true)
	end
)

test(
	"欄の無い部隊だけなら、計画・敵軍の目標・出す順は、欄を足す前と同じ。離れたまとまりの部隊の欄は、ほかのまとまりに効かない（#356）",
	function()
		local next = random(356)
		for _ = 1, 40 do
			local butai: { GeninKotai.ButaiState } = {}
			local utsushi: { GeninKotai.ButaiState } = {}
			local present: { [string]: number } = {}
			for index = 1, 6 do
				local gun: Gun.Gun = if next(1) < 0.4 then "Mikatagun" else "Tekigun"
				local heisu = math.floor(next(120))
				local entry: GeninKotai.ButaiState = {
					id = `b{index}`,
					gun = gun,
					x = next(160) - 80,
					z = next(160) - 80,
					heisu = heisu,
					present = math.floor(next(math.min(heisu, 12) + 1)),
					zoen = if next(1) < 0.15 then true else nil,
					kishu = if next(1) < 0.15 then true else nil,
				}
				table.insert(butai, entry)
				-- 同じ並びに、欄を nil・0 で書いた写し
				local copy = table.clone(entry)
				copy.saki = if index % 2 == 0 then 0 else nil
				table.insert(utsushi, copy)
				present[entry.id] = entry.present
			end
			local params = { jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = KYOYO }
			local a = GeninKotai.planWaku(butai, ONE, 80, RATE, params)
			local b = GeninKotai.planWaku(utsushi, ONE, 80, RATE, params)
			expect(b.sakiOf).toEqual({})
			expect(b).toEqual(a)
			local held = GeninKotai.heldOf(a, present, {})
			local tekiA, tekiB = GeninKotai.tekiTargets(a, held), GeninKotai.tekiTargets(b, held)
			expect(tekiB).toEqual(tekiA)
			local callsA, spawnA = recorder()
			local callsB, spawnB = recorder()
			local spawnedA, noteA = GeninKotai.fill(a, tekiA, present, {}, MAX_PER_TICK, spawnA)
			local spawnedB, noteB = GeninKotai.fill(b, tekiB, present, {}, MAX_PER_TICK, spawnB)
			expect(callsB).toEqual(callsA)
			expect(spawnedB).toEqual(spawnedA)
			expect(noteB).toEqual(noteA)
		end
		-- 離れた 2 人のまとまり。B のそばの部隊に欄を書いても、A のまとまりの目標は同じ
		local futari = { { id = "A", x = 0, z = 0 }, { id = "B", x = 500, z = 0 } }
		local function narabe(saki: number?): { GeninKotai.ButaiState }
			return {
				teki("a1", 0, -50, 60),
				teki("a2", 0, 50, 30),
				teki("b1", 500, -50, 60),
				sakiTeki("b2", 500, 50, 60, saki),
			}
		end
		local nashi = targetsOf(planOf(narabe(nil), futari))
		local ari = targetsOf(planOf(narabe(14), futari))
		expect(ari.a1).toBe(nashi.a1)
		expect(ari.a2).toBe(nashi.a2)
		expect(ari.b1 + ari.b2).toBe(nashi.b1 + nashi.b2)
		expect(ari.b2 > nashi.b2).toBe(true)
	end
)

test(
	"出す順は、軍ごとに増援・伏兵の次が、先に出す数まで出ていない部隊。先に出す数まで出たら、ほかの部隊と同じ順（#356）",
	function()
		local plan = planOf({ teki("t1", 0, -50, 60), sakiTeki("t2", 0, 50, 20, 14) })
		local teki0 = GeninKotai.tekiTargets(plan, { 0 })
		-- 目標は t1 24・t2 16（14 を先に分け、残りの 26 を 60 と 6 の比で 24 と 2）。足りない数は t1 のほうが多いが、t2 が先
		expect(teki0.targets).toEqual({ t1 = 24, t2 = 16 })
		local calls, spawn = recorder()
		GeninKotai.fill(plan, teki0, {}, {}, MAX_PER_TICK, spawn)
		expect(calls).toEqual({ { id = "t2", want = 8 } })
		-- 先に出す数（14）まで出ていない間は、足りない数が少なくても t2 が先（出しに行く数は目標まで）
		local calls2, spawn2 = recorder()
		GeninKotai.fill(plan, teki0, { t2 = 12, t1 = 4 }, {}, MAX_PER_TICK, spawn2)
		expect(calls2).toEqual({ { id = "t2", want = 4 }, { id = "t1", want = 4 } })
		-- 先に出す数まで出た後は、足りない数の多い順
		local calls3, spawn3 = recorder()
		GeninKotai.fill(plan, teki0, { t2 = 14, t1 = 20 }, {}, MAX_PER_TICK, spawn3)
		expect(calls3).toEqual({ { id = "t1", want = 4 }, { id = "t2", want = 2 } })
		-- 味方軍が先なのは変わらない
		local mazaru = planOf({ mikata("m1", 0, 60, 40), teki("t1", 0, -50, 60), sakiTeki("t2", 0, 50, 20, 14) })
		local calls4, spawn4 = recorder()
		GeninKotai.fill(mazaru, GeninKotai.tekiTargets(mazaru, { 0 }), { m1 = 6 }, {}, MAX_PER_TICK, spawn4)
		expect(calls4).toEqual({ { id = "m1", want = 4 }, { id = "t2", want = 4 } })
	end
)

test(
	"味方軍が返却を求めていて敵軍の補充を止めている間も、先に出す数に足りない分だけは、味方軍の目標の分を残した空きまで出す（#356）",
	function()
		-- 枠 40・味方軍の目標 10。敵軍が出るのは 40 − 10 = 30 体まで
		local plan = planOf({ mikata("m1", 0, 60, 40), teki("t1", 0, -50, 60), sakiTeki("t2", 0, 50, 60, 14) })
		local requested = { m1 = 2 }
		local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, {}, requested))
		expect(GeninKotai.hojuStopped(plan, requested)).toEqual({ true })
		-- 欄の無い t1 には回さず、t2 に、先に出す数までの足りない分だけ回す（味方軍が先）
		local calls, spawn = recorder({ m1 = true })
		GeninKotai.fill(plan, tekiPlan, { t2 = 10 }, requested, MAX_PER_TICK, spawn)
		expect(calls).toEqual({ { id = "m1", want = 8 }, { id = "t2", want = 4 } })
		-- 先に出す数まで出ていれば、今までどおり敵軍には回さない
		local calls2, spawn2 = recorder({ m1 = true })
		GeninKotai.fill(plan, tekiPlan, { t2 = 14 }, requested, MAX_PER_TICK, spawn2)
		expect(calls2).toEqual({ { id = "m1", want = 8 } })
		-- 敵軍がもう 30 体（枠 − 味方軍の目標）いれば、先に出す数に足りなくても出さない（味方軍の分を取らない）
		local calls3, spawn3 = recorder({ m1 = true })
		GeninKotai.fill(plan, tekiPlan, { t1 = 26, t2 = 4 }, requested, MAX_PER_TICK, spawn3)
		expect(calls3).toEqual({ { id = "m1", want = 8 } })
		-- 空きが 3 なら 3 まで
		local calls4, spawn4 = recorder({ m1 = true })
		GeninKotai.fill(plan, tekiPlan, { t1 = 23, t2 = 4 }, requested, MAX_PER_TICK, spawn4)
		expect(calls4).toEqual({ { id = "m1", want = 8 }, { id = "t2", want = 3 } })
		-- 欄が無ければ、止めている間は敵軍に 1 体も回らない（今までどおり）
		local nashi = planOf({ mikata("m1", 0, 60, 40), teki("t1", 0, -50, 60), teki("t2", 0, 50, 60) })
		local calls5, spawn5 = recorder({ m1 = true })
		GeninKotai.fill(
			nashi,
			GeninKotai.tekiTargets(nashi, GeninKotai.heldOf(nashi, {}, requested)),
			{ t2 = 10 },
			requested,
			MAX_PER_TICK,
			spawn5
		)
		expect(calls5).toEqual({ { id = "m1", want = 8 } })
	end
)

test(
	"味方軍の個体が倒れ続ける間も、先に出す数のある敵軍の部隊はその数まで出て、味方軍の数は変わらない（#356）",
	function()
		-- 上の「tomeNokori」の検査と同じ場面（上限 200・味方軍 46 体まで）。t2 に先に出す数 14 を書く
		local function mawasu(saki: number?): (number, number, number)
			local butai = {
				mikata("m1", 0, 20, 120),
				teki("t1", 0, -30, 120),
				sakiTeki("t2", 20, -30, 120, saki),
			}
			local requests: GeninKotai.Requests = { counts = {}, members = {} }
			for _ = 1, 60 do
				local present: { [string]: number } = {}
				local total = 0
				for _, entry in butai do
					present[entry.id] = entry.present
					total += entry.present
				end
				local plan = GeninKotai.planWaku(
					butai,
					ONE,
					200,
					0.25,
					{ jittaikaken = PARAMS.jittaikaken, haibun = PARAMS.haibun, kyoyo = KYOYO }
				)
				requests = GeninKotai.updateRequests(plan, present, requests, function(): boolean
					return true
				end, STEP)
				local tekiPlan = GeninKotai.tekiTargets(plan, GeninKotai.heldOf(plan, present, requests.counts))
				GeninKotai.fill(plan, tekiPlan, present, requests.counts, math.min(8, 200 - total), function(id, want)
					for _, entry in butai do
						if entry.id == id then
							entry.present += want
						end
					end
					return want
				end)
				-- 交戦で味方軍の個体が毎回 1 体倒れる（最初から）
				if butai[1].present > 0 then
					butai[1].present -= 1
					butai[1].heisu -= 1
				end
			end
			return butai[1].present, butai[2].present, butai[3].present
		end
		local mikataMae, t1Mae, t2Mae = mawasu(nil)
		local mikataAto, t1Ato, t2Ato = mawasu(14)
		-- 欄が無ければ、味方軍が求め続ける間、敵軍は 1 体も出ない
		expect(t1Mae).toBe(0)
		expect(t2Mae).toBe(0)
		-- 欄があれば、その部隊だけ先に出す数まで出る。欄の無い部隊と味方軍の数は同じ
		expect(t2Ato).toBe(14)
		expect(t1Ato).toBe(0)
		expect(mikataAto).toBe(mikataMae)
	end
)

test(
	"敵軍の個体を出す速さの上限の残り（tekiNokori）は、まとまりの敵軍へ出す数だけを抑え、味方軍は抑えない（#481）",
	function()
		local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
		local teki0 = GeninKotai.tekiTargets(plan, { 0 })
		-- 残り 0 でも味方軍には出す。見送った数は、敵軍の足りない数を全体の予算 8 で抑えた数
		local calls, spawn = recorder()
		local spawned, _, miokuri = GeninKotai.fill(plan, teki0, {}, {}, MAX_PER_TICK, spawn, nil, { 0 })
		expect(calls).toEqual({ { id = "m1", want = 8 } })
		expect(spawned).toEqual({ m1 = 8 })
		expect(miokuri).toEqual({ 8 })
		-- 残り 3 なら、敵軍へは 3 体まで（全体の予算 8 のうち味方軍の 2 の残り 6 より少ない）。上限で抑えた分は、全体の予算で
		-- 出しに行かなかった数（yosan）に数えない
		local calls2, spawn2 = recorder()
		local _, note2, miokuri2 = GeninKotai.fill(plan, teki0, { m1 = 8 }, {}, MAX_PER_TICK, spawn2, nil, { 3 })
		expect(calls2).toEqual({ { id = "m1", want = 2 }, { id = "t1", want = 3 } })
		expect(note2).toEqual({ want = 5, spawned = 5, miokuri = 0, yosan = 0 })
		expect(miokuri2).toEqual({ 5 })
	end
)

test(
	"上限の残りが足りていれば（nil・残りが多い）、出し方と内訳は上限の無いときと同じ（#481）",
	function()
		local plan = planOf({ mikata("m1", 0, 50, 40), teki("t1", 0, -50, 60) })
		local teki0 = GeninKotai.tekiTargets(plan, { 0 })
		local calls, spawn = recorder()
		local spawned, note, miokuri = GeninKotai.fill(plan, teki0, { m1 = 8 }, {}, MAX_PER_TICK, spawn)
		local calls2, spawn2 = recorder()
		local spawned2, note2, miokuri2 = GeninKotai.fill(
			plan,
			teki0,
			{ m1 = 8 },
			{},
			MAX_PER_TICK,
			spawn2,
			nil,
			{ math.huge }
		)
		local calls3, spawn3 = recorder()
		local spawned3, note3 = GeninKotai.fill(plan, teki0, { m1 = 8 }, {}, MAX_PER_TICK, spawn3, nil, { 100 })
		expect(calls2).toEqual(calls)
		expect(calls3).toEqual(calls)
		expect(spawned2).toEqual(spawned)
		expect(spawned3).toEqual(spawned)
		expect(note2).toEqual(note)
		expect(note3).toEqual(note)
		expect(miokuri).toEqual({})
		expect(miokuri2).toEqual({ 0 })
	end
)

test(
	"上限の残りはまとまりごと。離れた2人の片方が上限に届いても、もう片方のまとまりの敵軍には出す（#481）",
	function()
		local members = { { id = "A", x = 0, z = 0 }, { id = "B", x = 300, z = 0 } }
		local plan = planOf({ teki("t1", 0, 30, 50), teki("t2", 300, 30, 50) }, members)
		local teki0 = GeninKotai.tekiTargets(plan, {})
		local indexA = plan.groupOf.t1
		local indexB = plan.groupOf.t2
		local nokori = {}
		nokori[indexA] = 0
		nokori[indexB] = 2
		local calls, spawn = recorder()
		local spawned = GeninKotai.fill(plan, teki0, {}, {}, MAX_PER_TICK, spawn, nil, nokori)
		expect(calls).toEqual({ { id = "t2", want = 2 } })
		expect(spawned).toEqual({ t2 = 2 })
	end
)
