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

test(
	"倒れた体では、ストックがあっても、待機からも奥義の最中に先行入力した次の奥義も出せない（Dead）",
	function()
		expect(OugiHatsudo.rejectReason(3, true, nil, false, true)).toBe("Dead")
		expect(OugiHatsudo.rejectReason(2, true, "Ougi", false, true)).toBe("Dead")
		expect(OugiHatsudo.rejectReason(2, true, "Ougi", true, true)).toBe("Dead")
		-- ストックが無くても、倒れた体であることを理由にする
		expect(OugiHatsudo.rejectReason(0, true, "Ougi", false, true)).toBe("Dead")
	end
)

test(
	"倒れていなければ（false か省く）、今までどおり奥義の最中の先行入力から次の奥義を出せる",
	function()
		expect(OugiHatsudo.rejectReason(2, true, "Ougi", false, false)).toBe(nil)
		expect(OugiHatsudo.rejectReason(2, true, "Ougi", false)).toBe(nil)
		expect(OugiHatsudo.rejectReason(0, true, "Ougi", false, false)).toBe("NoStock")
	end
)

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

test(
	"奥義の最中に先行入力した次の奥義は、倒れた後にその奥義が終わっても始まらず、先行入力も捨てる（倒れていなければ始まる）",
	function()
		local katon = Config.Ougi.Timelines.Katon
		local duration = ActionState.duration(katon)
		for _, dead in { false, true } do
			-- 受付は CombatService と同じく OugiHatsudo で決める（ストック 2 本、中身あり、空中でない）
			local function ougiTimelineOf(action: string): ActionState.Timeline?
				if action == "Ougi" and OugiHatsudo.rejectReason(2, true, "Ougi", false, dead) ~= nil then
					return nil
				end
				return timelineOf(action)
			end
			local ougi = ActionState.step(ActionState.new(), 10, "Ougi", timelineOf)
			-- 終わりの 0.25 秒前に入れた次の奥義は、先行入力として持つ
			local buffered = ActionState.step(ougi, 10 + duration - 0.25, "Ougi", timelineOf)
			expect(buffered.buffered).toBe("Ougi")
			-- この後に倒れたかどうかで、奥義が終わったときに次の奥義を始めるかが分かれる
			local after, started = ActionState.step(buffered, 10 + duration + 0.01, nil, ougiTimelineOf)
			if dead then
				expect(started).toBe(nil)
				expect(after.action).toBe(nil)
				expect(after.buffered).toBe(nil)
			else
				expect(started).toBe("Ougi")
				expect(after.action).toBe("Ougi")
			end
		end
	end
)

test("気絶の最中は奥義を出せない（#108）", function()
	expect(OugiHatsudo.rejectReason(4, true, "Kizetsu", false)).toBe("Kizetsu")
	expect(OugiHatsudo.rejectReason(4, true, "Kizetsu", true)).toBe("Kizetsu")
	expect(OugiHatsudo.isWarikomi("Kizetsu")).toBe(false)
end)
