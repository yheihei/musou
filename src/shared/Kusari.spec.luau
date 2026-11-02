--!strict
-- カルマの鎖鎌の分銅の動き（#108）。見た目の位置が判定の時刻と範囲にそろっていることを確かめる

local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local Kusari = require("./Kusari")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KARMA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Karma

local function near(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

test(
	"型の分銅の半径は判定の半径と同じ（描いた分銅の届く所と当たる所をそろえる）",
	function()
		for id, def in KARMA do
			local kusari = def.Kusari
			if kusari then
				local shape = def.Hits[1].Shape :: any
				expect({ id, kusari.Hankei }).toEqual({ id, shape.Radius })
			end
		end
	end
)

test("薙ぎは判定の時刻に伸びきって扇の真ん中を通り、後で手に戻る", function()
	local def = KARMA.KarmaNage
	local kusari = def.Kusari :: Kusari.Def
	local timeline = Kata.timelineOf(def, 1)
	local at = timeline.Startup
	expect(Kusari.jotaiOf(kusari, timeline, 0)).toBe(nil)
	local jotai = Kusari.jotaiOf(kusari, timeline, at) :: Kusari.Jotai
	near(jotai.hankei, kusari.Hankei)
	near(jotai.kakudo, 0)
	local hajime = Kusari.jotaiOf(kusari, timeline, at - (kusari.Nobi :: number)) :: Kusari.Jotai
	near(hajime.kakudo, -math.rad(kusari.Kakudo :: number) / 2)
	expect(Kusari.jotaiOf(kusari, timeline, at + (kusari.Nobi :: number) + kusari.Modori + 0.01)).toBe(nil)
	expect(jotai.ude).toBe(0)
end)

test(
	"回しはどの判定の時刻にも半径いっぱいで、予備動作の間は頭の上の小さい輪",
	function()
		for _, id in { "KarmaMawashi", "KarmaMusou" } do
			local def = KARMA[id]
			local kusari = def.Kusari :: Kusari.Def
			local timeline = Kata.timelineOf(def, 1)
			for _, scheduled in ActionState.hits(timeline) do
				local jotai = Kusari.jotaiOf(kusari, timeline, scheduled.at) :: Kusari.Jotai
				near(jotai.hankei, kusari.Hankei)
				expect(jotai.ude).toBe(1)
			end
			local tame = Kusari.jotaiOf(kusari, timeline, timeline.Startup - 0.2) :: Kusari.Jotai
			expect(tame.hankei < 4).toBe(true)
			expect(tame.takasa > 3).toBe(true)
			expect(Kusari.jotaiOf(kusari, timeline, 0)).toBe(nil)
			expect(Kusari.jotaiOf(kusari, timeline, timeline.Startup + timeline.Active + kusari.Modori + 0.01)).toBe(
				nil
			)
		end
	end
)

test("攻撃の速さで割っても判定の時刻にそろう", function()
	local def = KARMA.KarmaNage
	local kusari = def.Kusari :: Kusari.Def
	local timeline = Kata.timelineOf(def, 1.25)
	local jotai = Kusari.jotaiOf(kusari, timeline, timeline.Startup) :: Kusari.Jotai
	near(jotai.hankei, kusari.Hankei)
end)

test(
	"無双の回る速さは判定の間隔で 1 周（円の中のどこでも判定ごとに分銅が通る）",
	function()
		local def = KARMA.KarmaMusou
		local kusari = def.Kusari :: Kusari.Def
		local interval = def.Hits[1].Interval :: number
		expect(math.abs((kusari.Kaiten :: number) * interval - 1) < 0.02).toBe(true)
	end
)
