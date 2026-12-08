--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local GuardCounterJikan = require("./GuardCounterJikan")
local KogekiYotei = require("./KogekiYotei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function near(actual: number, expected: number)
	expect(math.abs(actual - expected) < 1e-9).toBe(true)
end

test("刃の通常攻撃とチャージ攻撃は、手裏剣セットの段と C を引く", function()
	expect(KogekiYotei.timelineOf("Jin", "Attack", 3)).toBe(Config.Bukishu.Shuriken.Attack[3])
	expect(KogekiYotei.timelineOf("Jin", "ChargeKogeki", 6)).toBe(Config.Bukishu.Shuriken.ChargeKogeki[6])
	expect(KogekiYotei.timelineOf("Jin", "JumpAttack", nil)).toBe(nil)
end)

test("ガードカウンターと奥義は、それぞれの節から引く", function()
	-- ガードカウンターは、サーバーと同じ口（GuardCounterJikan.timelineOf）から、キャラクターの武器種の判定の扇のタイムライン（#428）
	for _, id in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
		local character = Characters.get(id) :: Characters.Character
		local bukishu = character.bukishu :: string
		expect(KogekiYotei.timelineOf(id, "GuardCounter", nil)).toBe(GuardCounterJikan.timelineOf(nil, bukishu))
		for _, an in GuardCounterJikan.ANS do
			local nagasa = ActionState.duration(GuardCounterJikan.timelineOf(an))
			expect(KogekiYotei.timelineOf(id, "GuardCounter", nil, nagasa)).toBe(
				GuardCounterJikan.timelineOf(an, bukishu)
			)
		end
	end
	-- 刃（手裏剣セット）だけ広げた扇で、酉花・石舟斎・金鬼は武器種で共通の表そのもの
	expect(KogekiYotei.timelineOf("Jin", "GuardCounter", nil) ~= Config.GuardCounter.Timeline).toBe(true)
	for _, id in { "Torika", "Sekishusai", "KanaOni" } do
		expect(KogekiYotei.timelineOf(id, "GuardCounter", nil)).toBe(Config.GuardCounter.Timeline)
	end
	-- 知らないキャラクターは武器種で共通の扇
	expect(KogekiYotei.timelineOf("Nai", "GuardCounter", nil)).toBe(Config.GuardCounter.Timeline)
	expect(KogekiYotei.timelineOf("Jin", "Ougi", nil)).toBe(Config.Ougi.Timelines.Katon)
end)

test("判定の無い行動と、段の無い攻撃と、知らないキャラクターは nil", function()
	expect(KogekiYotei.timelineOf("Jin", "Guard", nil)).toBe(nil)
	expect(KogekiYotei.timelineOf("Jin", "Attack", nil)).toBe(nil)
	expect(KogekiYotei.timelineOf("Jin", "Attack", 99)).toBe(nil)
	expect(KogekiYotei.timelineOf("Nobody", "Attack", 1)).toBe(nil)
end)

test(
	"行動の長さから攻撃の速さの倍率を戻し、判定の時刻も同じ倍率で伸び縮みさせる",
	function()
		local base = Config.Bukishu.Shuriken.ChargeKogeki[6]
		local duration = ActionState.duration(base)
		local scaled = KogekiYotei.of("Jin", "ChargeKogeki", 6, duration * 2) :: ActionState.Timeline
		near(scaled.Startup, base.Startup * 2)
		near(ActionState.duration(scaled), duration * 2)
		local times = KogekiYotei.timesOf(scaled)
		-- 3回の雨（0.15・0.25・0.35）と締めの球（0.65）が倍になる
		expect(#times).toBe(4)
		near(times[1], 0.3)
		near(times[2], 0.5)
		near(times[3], 0.7)
		near(times[4], 1.3)
	end
)

test("行動の長さが無ければ元のまま", function()
	local base = Config.Bukishu.Shuriken.Attack[1]
	expect(KogekiYotei.of("Jin", "Attack", 1, nil)).toBe(base)
end)

test("同じ時刻の判定はまとめる", function()
	-- 5段目の扇の3枚は同じ時刻、C3 は蹴り上げと3回の追い打ちで4つ
	expect(#KogekiYotei.timesOf(Config.Bukishu.Shuriken.Attack[5])).toBe(1)
	local c3 = KogekiYotei.timesOf(Config.Bukishu.Shuriken.ChargeKogeki[3])
	expect(#c3).toBe(4)
	near(c3[1], 0.14)
	near(c3[4], 0.5)
end)
