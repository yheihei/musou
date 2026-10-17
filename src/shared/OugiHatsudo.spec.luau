--!strict
local OugiHatsudo = require("./OugiHatsudo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("ストックが1本以上あり中身があれば、待機と攻撃の最中に出せる", function()
	expect(OugiHatsudo.rejectReason(1, true, nil, false)).toBe(nil)
	expect(OugiHatsudo.rejectReason(4, true, "Attack", false)).toBe(nil)
	expect(OugiHatsudo.rejectReason(1, true, "ChargeKogeki", false)).toBe(nil)
end)

test("ストックが0本なら、どの状態でも出せない", function()
	expect(OugiHatsudo.rejectReason(0, true, nil, false)).toBe("NoStock")
	expect(OugiHatsudo.rejectReason(0, true, "Flinch", false)).toBe("NoStock")
	expect(OugiHatsudo.rejectReason(0, true, "GuardHit", false)).toBe("NoStock")
end)

test("中身の無い奥義は出せない", function()
	expect(OugiHatsudo.rejectReason(1, false, nil, false)).toBe("NoOugi")
end)

test("地上ののけぞりとガードで受けた硬直の最中は、割り込んで出せる", function()
	expect(OugiHatsudo.rejectReason(1, true, "Flinch", false)).toBe(nil)
	expect(OugiHatsudo.rejectReason(1, true, "GuardHit", false)).toBe(nil)
	expect(OugiHatsudo.isWarikomi("Flinch")).toBe(true)
	expect(OugiHatsudo.isWarikomi("GuardHit")).toBe(true)
end)

test("ダウンと起き上がりの最中は出せない", function()
	expect(OugiHatsudo.rejectReason(1, true, "Down", false)).toBe("Down")
	expect(OugiHatsudo.rejectReason(4, true, "GetUp", false)).toBe("GetUp")
	expect(OugiHatsudo.isWarikomi("Down")).toBe(false)
	expect(OugiHatsudo.isWarikomi("GetUp")).toBe(false)
end)

test("空中でのけぞっている間は出せない。空中の待機からは出せる", function()
	expect(OugiHatsudo.rejectReason(1, true, "Flinch", true)).toBe("AirFlinch")
	expect(OugiHatsudo.rejectReason(1, true, nil, true)).toBe(nil)
end)

test("割り込みに数えるのは被弾の反応だけ", function()
	expect(OugiHatsudo.isWarikomi(nil)).toBe(false)
	expect(OugiHatsudo.isWarikomi("Attack")).toBe(false)
	expect(OugiHatsudo.isWarikomi("Ougi")).toBe(false)
end)

-- 状態遷移（ActionState）の上で、被弾の反応から奥義へ割り込む流れ
local ActionState = require("./ActionState")
local Config = require("./Config")

local function timelineOf(action: string): ActionState.Timeline?
	if action == "Ougi" then
		return Config.Ougi.Timelines.Katon
	end
	return (Config.Action :: any)[action]
end

test("のけぞりの最中の奥義は、受付を待たずにすぐ始まる", function()
	local flinch = ActionState.interrupt("Flinch", 10, Config.Action.Flinch)
	local next, started = ActionState.step(flinch, 10.1, "Ougi", timelineOf)
	expect(started).toBe("Ougi")
	expect(next.action).toBe("Ougi")
	expect(next.startedAt).toBe(10.1)
end)

test(
	"ガードで受けた硬直の最中の奥義もすぐ始まり、奥義の後にガードの続きへつながない",
	function()
		local guardHit = ActionState.interrupt("GuardHit", 10, Config.Action.GuardHit)
		local ougi, started = ActionState.step(guardHit, 10.05, "Ougi", timelineOf)
		expect(started).toBe("Ougi")
		local duration = ActionState.duration(Config.Ougi.Timelines.Katon)
		local after, chained = ActionState.step(ougi, 10.05 + duration + 0.01, nil, timelineOf)
		expect(chained).toBe(nil)
		expect(after.action).toBe(nil)
	end
)

test("奥義の最中にもう一度奥義を入れても、始め直さない（二重に出さない）", function()
	local flinch = ActionState.interrupt("Flinch", 10, Config.Action.Flinch)
	local ougi = ActionState.step(flinch, 10.1, "Ougi", timelineOf)
	local again, started = ActionState.step(ougi, 10.2, "Ougi", timelineOf)
	expect(started).toBe(nil)
	expect(again.action).toBe("Ougi")
	expect(again.startedAt).toBe(10.1)
end)
