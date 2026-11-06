--!strict
-- カルマの鎖鎌の分銅の動き（#108）。見た目の位置が判定の時刻と範囲にそろっていることを確かめる

local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local Kusari = require("./Kusari")
local Stats = require("./Stats")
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
	near(jotai.nobasu, 1)
	local hajime = Kusari.jotaiOf(kusari, timeline, at - (kusari.Nobi :: number)) :: Kusari.Jotai
	near(hajime.kakudo, math.rad(kusari.Kakudo :: number) / 2)
	expect(Kusari.jotaiOf(kusari, timeline, at + (kusari.Nobi :: number) + kusari.Modori + 0.01)).toBe(nil)
end)

test(
	"薙ぎの前は頭の上の小さい輪で回し、同じ回る向きのまま角度がつながって薙ぎに入る（投げに見えない）",
	function()
		local def = KARMA.KarmaNage
		local kusari = def.Kusari :: Kusari.Def
		local timeline = Kata.timelineOf(def, 1)
		local from = timeline.Startup - (kusari.Nobi :: number)
		local hajime = from - (kusari.Tame :: number)
		expect(hajime > 0).toBe(true)
		expect(Kusari.jotaiOf(kusari, timeline, hajime - 0.01)).toBe(nil)
		local mae = Kusari.jotaiOf(kusari, timeline, hajime + 0.3) :: Kusari.Jotai
		expect(mae.hankei < 5).toBe(true)
		expect(mae.takasa > 3).toBe(true)
		near(mae.ude, 1)
		near(mae.nobasu, 0)
		-- 回し終わりと薙ぎ始めで角度と半径が飛ばない
		local kire = Kusari.jotaiOf(kusari, timeline, from - 1e-6) :: Kusari.Jotai
		local tsugi = Kusari.jotaiOf(kusari, timeline, from) :: Kusari.Jotai
		expect(math.abs(kire.kakudo - tsugi.kakudo) < 1e-3).toBe(true)
		expect(math.abs(kire.hankei - tsugi.hankei) < 1e-3).toBe(true)
		expect(math.abs(kire.takasa - tsugi.takasa) < 1e-3).toBe(true)
		-- 回す間も薙ぐ間も手へ戻る間も、角度は小さくなる向きだけに進む
		local before = (Kusari.jotaiOf(kusari, timeline, hajime) :: Kusari.Jotai).kakudo
		local owari = timeline.Startup + (kusari.Nobi :: number) + kusari.Modori
		local t = hajime + 0.01
		while t < owari do
			local now = (Kusari.jotaiOf(kusari, timeline, t) :: Kusari.Jotai).kakudo
			expect(now < before).toBe(true)
			before = now
			t += 0.01
		end
		-- 胸は回す間に右へ引き、判定の後に左へ振っている
		expect((Kusari.jotaiOf(kusari, timeline, from) :: Kusari.Jotai).hineri > 0).toBe(true)
		expect((Kusari.jotaiOf(kusari, timeline, timeline.Startup + 0.15) :: Kusari.Jotai).hineri < 0).toBe(true)
	end
)

test(
	"瞳術は判定の時刻に閃き、手を使わず（両腕を下ろす）、後は姿を戻して消える",
	function()
		local def = KARMA.KarmaHitomi
		expect(def.Hitomi).toBe(true)
		local timeline = Kata.timelineOf(def, 1)
		local at = timeline.Startup
		local hajime = Kusari.hitomiOf(timeline, 0) :: Kusari.HitomiJotai
		near(hajime.hirameki, 0)
		near(hajime.miru, 0)
		-- 伏せている間は頭を下げ、光は細い
		local fuse = Kusari.hitomiOf(timeline, at * 0.35) :: Kusari.HitomiJotai
		expect(fuse.kubi > 0).toBe(true)
		near(fuse.ude, 1)
		expect(fuse.hikari < 0.5).toBe(true)
		-- 判定の時刻に相手を見据えて閃きが最大
		local kiri = Kusari.hitomiOf(timeline, at) :: Kusari.HitomiJotai
		near(kiri.hirameki, 1)
		near(kiri.miru, 1)
		near(kiri.kubi, 0)
		near(kiri.ude, 1)
		expect(kiri.me > fuse.me).toBe(true)
		-- 閃きは判定の時刻の前には出ていない
		near((Kusari.hitomiOf(timeline, at - 0.1) :: Kusari.HitomiJotai).hirameki, 0)
		expect(Kusari.hitomiOf(timeline, -0.01)).toBe(nil)
		-- 後隙の中で姿を戻し終える
		expect(Kusari.hitomiOf(timeline, ActionState.duration(timeline))).toBe(nil)
	end
)

test("攻撃の速さで割っても瞳術の閃きは判定の時刻にそろう", function()
	local timeline = Kata.timelineOf(KARMA.KarmaHitomi, 1.25)
	near((Kusari.hitomiOf(timeline, timeline.Startup) :: Kusari.HitomiJotai).hirameki, 1)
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
	"回しと無双の回る速さは攻撃の速さで割った判定の間隔で 1 周（円の中のどこでも判定ごとに分銅が通る）",
	function()
		local hayasa = Stats.npcBaseOf(false, "Karma").AttackSpeed
		for _, id in { "KarmaMawashi", "KarmaMusou" } do
			local def = KARMA[id]
			local kusari = def.Kusari :: Kusari.Def
			local interval = def.Hits[1].Interval :: number / hayasa
			expect(math.abs((kusari.Kaiten :: number) * interval - 1) < 0.02).toBe(true)
		end
	end
)

test(
	"炎をまとうのはカルマの無双だけ（通常攻撃・C1・瞳術には出さない。#108 の追加要件 2026-11-06）",
	function()
		local found = {}
		for _, kojin in Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } } do
			for id, def in kojin do
				if def.Kusari and def.Kusari.Honoo then
					found[id] = true
				end
			end
		end
		expect(found).toEqual({ KarmaMusou = true })
	end
)
