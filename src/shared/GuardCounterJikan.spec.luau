--!strict
-- ガードカウンターの時間割（#56 の PM判断 2026-11-09）の検査
local ActionState = require("./ActionState")
local Config = require("./Config")
local Damage = require("./Damage")
local GuardCounter = require("./GuardCounter")
local GuardCounterJikan = require("./GuardCounterJikan")
local KogekiYotei = require("./KogekiYotei")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SECTION = Config.GuardCounter
local ICHIBYO = GuardCounterJikan.timelineOf("Ichibyo")
local TANSHUKU = GuardCounterJikan.timelineOf("Tanshuku")

local FRONT = vector.create(0, 0, -5)

local function defender(action: string?, startedAt: number, timeline: Config.ActionTimeline?): Damage.Defender
	return {
		action = action,
		startedAt = startedAt,
		timeline = timeline,
		defense = 10,
		forceField = false,
		invulnerableUntil = 0,
		flinchImmuneUntil = 0,
		position = vector.create(0, 0, 0),
		facing = vector.create(0, 0, -1),
	}
end

local function attack(origin: vector): Damage.Attack
	return { origin = origin, power = 10, reaction = "Flinch" }
end

test(
	"既定は約1秒の案で、準備 0〜0.75・振り出し 0.75〜1.0・判定 1.0〜1.08・復帰 1.08〜1.35",
	function()
		expect(GuardCounterJikan.KIHON).toBe("Ichibyo")
		expect(ICHIBYO).toBe(SECTION.Timeline)
		local kugiri = GuardCounterJikan.kugiriOf("Ichibyo")
		expect(kugiri.Tame).toBe(0)
		expect(kugiri.Furi).toBeNear(0.75)
		expect(kugiri.Hantei).toBeNear(1)
		expect(kugiri.Fukki).toBeNear(1.08)
		expect(kugiri.Owari).toBeNear(1.35)
		expect(ICHIBYO.CancelFrom <= kugiri.Owari).toBe(true)
	end
)

test(
	"短縮案は判定 0.65〜0.75・復帰込みで約1秒で、判定と吹き飛ばしは既定と同じ",
	function()
		local kugiri = GuardCounterJikan.kugiriOf("Tanshuku")
		expect(kugiri.Hantei).toBeNear(0.65)
		expect(kugiri.Fukki).toBeNear(0.75)
		expect(kugiri.Owari).toBeNear(1)
		expect(kugiri.Furi < kugiri.Hantei).toBe(true)
		expect(TANSHUKU.Hits).toBe(ICHIBYO.Hits)
		expect(TANSHUKU.Next).toBe("Guard")
		expect(TANSHUKU.Advance).toBe(0)
		expect(GuardCounterJikan.timelineOf("Tanshuku")).toBe(TANSHUKU)
	end
)

test("案の名前と行動の長さから案を読み、知らない値は既定にする", function()
	expect(GuardCounterJikan.anOf("Tanshuku")).toBe("Tanshuku")
	expect(GuardCounterJikan.anOf("Ichibyo")).toBe("Ichibyo")
	expect(GuardCounterJikan.anOf(nil)).toBe("Ichibyo")
	expect(GuardCounterJikan.anOf("Nai")).toBe("Ichibyo")
	expect(GuardCounterJikan.anOf(1)).toBe("Ichibyo")
	expect(GuardCounterJikan.isAn("Tanshuku")).toBe(true)
	expect(GuardCounterJikan.isAn("Nai")).toBe(false)
	expect(GuardCounterJikan.anOfDuration(ActionState.duration(TANSHUKU))).toBe("Tanshuku")
	expect(GuardCounterJikan.anOfDuration(ActionState.duration(ICHIBYO))).toBe("Ichibyo")
	expect(GuardCounterJikan.anOfDuration(nil)).toBe("Ichibyo")
	expect(GuardCounterJikan.anOfDuration(0.35)).toBe("Ichibyo")
end)

test(
	"クライアントは行動の長さから同じ案のタイムラインを読み、判定の時刻がサーバーとそろう",
	function()
		for _, timeline in { ICHIBYO, TANSHUKU } do
			local duration = ActionState.duration(timeline)
			local yotei = KogekiYotei.of("Jin", GuardCounter.ACTION, nil, duration) :: ActionState.Timeline
			expect(KogekiYotei.timesOf(yotei)).toEqual({ timeline.Startup })
			expect(ActionState.duration(yotei)).toBeNear(duration)
		end
	end
)

test("段階は区切りごとに替わり、始まる前と終わった後は無い", function()
	local kugiri = GuardCounterJikan.kugiriOf("Ichibyo")
	expect(GuardCounterJikan.danOf(kugiri, -0.01)).toBe(nil)
	expect(GuardCounterJikan.danOf(kugiri, 0)).toBe("Tame")
	expect(GuardCounterJikan.danOf(kugiri, 0.749)).toBe("Tame")
	expect(GuardCounterJikan.danOf(kugiri, 0.75)).toBe("Furi")
	expect(GuardCounterJikan.danOf(kugiri, 0.999)).toBe("Furi")
	expect(GuardCounterJikan.danOf(kugiri, 1)).toBe("Hantei")
	expect(GuardCounterJikan.danOf(kugiri, 1.079)).toBe("Hantei")
	expect(GuardCounterJikan.danOf(kugiri, 1.08)).toBe("Fukki")
	expect(GuardCounterJikan.danOf(kugiri, 1.349)).toBe("Fukki")
	expect(GuardCounterJikan.danOf(kugiri, kugiri.Owari)).toBe(nil)
	expect(GuardCounterJikan.tokiOf(kugiri, "Tame", 0.5)).toBeNear(0.375)
	expect(GuardCounterJikan.tokiOf(kugiri, "Furi", 1)).toBeNear(1)
	expect(GuardCounterJikan.tokiOf(kugiri, "Owari", 0)).toBeNear(1.35)
end)

test(
	"無敵は成功の確定から命中の 0.2 秒後までで、最後の復帰の 0.15 秒は無敵の外",
	function()
		expect(GuardCounterJikan.mutekiOf(ICHIBYO)).toBeNear(1.2)
		expect(GuardCounterJikan.mutekiOf(TANSHUKU)).toBeNear(0.85)
		expect(ActionState.duration(ICHIBYO) - GuardCounterJikan.mutekiOf(ICHIBYO)).toBeNear(0.15)
		expect(GuardCounterJikan.isMuteki(ICHIBYO, 0)).toBe(true)
		expect(GuardCounterJikan.isMuteki(ICHIBYO, 1.199)).toBe(true)
		expect(GuardCounterJikan.isMuteki(ICHIBYO, 1.2)).toBe(false)
		expect(GuardCounterJikan.isMuteki(ICHIBYO, -0.001)).toBe(false)
	end
)

test(
	"被ダメージの窓口は、行動の案の無敵で受け、案を省くと既定の案の無敵になる",
	function()
		local start = 100
		for _, timeline in { ICHIBYO, TANSHUKU } do
			local hogo = GuardCounterJikan.mutekiOf(timeline)
			local during =
				Damage.resolve(defender("GuardCounter", start, timeline), attack(FRONT), start + hogo - 0.001)
			expect(during.result).toBe("Invulnerable")
			expect(during.amount).toBe(0)
			local after = Damage.resolve(defender("GuardCounter", start, timeline), attack(FRONT), start + hogo + 0.001)
			expect(after.result).toBe("Hit")
			expect(after.amount > 0).toBe(true)
		end
		local kihon = Damage.resolve(defender("GuardCounter", start), attack(FRONT), start + 1.19)
		expect(kihon.result).toBe("Invulnerable")
		-- 背面・側面も無敵の間は受けない
		local back =
			Damage.resolve(defender("GuardCounter", start, ICHIBYO), attack(vector.create(0, 0, 5)), start + 0.5)
		expect(back.result).toBe("Invulnerable")
		local side =
			Damage.resolve(defender("GuardCounter", start, ICHIBYO), attack(vector.create(5, 0, 0)), start + 0.5)
		expect(side.result).toBe("Invulnerable")
	end
)

test("次の反撃は技の終わりの 0.5 秒後からで、受付の間隔は開始から数える", function()
	expect(GuardCounterJikan.saihatsudoOf(ICHIBYO)).toBeNear(1.85)
	expect(GuardCounterJikan.saihatsudoOf(TANSHUKU)).toBeNear(1.5)
	local p = GuardCounterJikan.paramsOf("Ichibyo")
	expect(p.Kankaku).toBeNear(1.85)
	expect(p.Senko).toBe(SECTION.Senko)
	expect(p.Ato).toBe(SECTION.Ato)
	expect(p.Renda).toBe(SECTION.Renda)
	expect(GuardCounterJikan.paramsOf("Tanshuku").Kankaku).toBeNear(1.5)
	expect(GuardCounterJikan.paramsOf().Kankaku).toBeNear(1.85)
end)

test(
	"連打と待機の被弾では次の反撃の時刻も窓も延びず、次は新しいガードの成功と新しい押下が要る",
	function()
		local p = GuardCounterJikan.paramsOf("Ichibyo")
		local state = GuardCounter.guard(GuardCounter.new(), 10, p)
		local fired, result = GuardCounter.press(state, 10.05, true, p)
		expect(result).toBe("Hatsudo")
		local hatsudoAt = fired.hatsudoAt
		-- 反撃の最中とガードへ戻った後の連打
		local current = fired
		for index = 1, 30 do
			local at = 10.05 + index * 0.06
			local next, pressed = GuardCounter.press(current, at, true, p)
			expect(pressed == "Renda" or pressed == "Kankaku").toBe(true)
			expect(next.hatsudoAt).toBe(hatsudoAt)
			expect(next.machiAt).toBe(nil)
			current = next
		end
		-- 間隔の中のガードの成功は覚えない
		local guarded, gresult = GuardCounter.guard(current, 10.05 + 1.84, p)
		expect(gresult).toBe("Kankaku")
		expect(guarded.guardAt).toBe(nil)
		expect(GuardCounter.hasGuard(guarded, 10.05 + 1.86, p)).toBe(false)
		-- 連打をやめて Renda 秒を空けた後の押下は先行の試行で、ガードの成功が無ければ出ない
		local machi, mresult = GuardCounter.press(guarded, 12.25, true, p)
		expect(mresult).toBe("Machi")
		-- 間隔が明けた後の新しいガードの成功で出る
		local _, last = GuardCounter.guard(machi, 12.3, p)
		expect(last).toBe("Hatsudo")
	end
)

test(
	"奥義などの割り込みで、反撃の無敵と未発生の判定は終わり、再発動の待ちは縮まない",
	function()
		local p = GuardCounterJikan.paramsOf("Ichibyo")
		local start = 50
		local guardKara = GuardCounter.guard(GuardCounter.new(), start - 0.05, p)
		local state, result = GuardCounter.press(guardKara, start, true, p)
		expect(result).toBe("Hatsudo")
		local counter = ActionState.interrupt(GuardCounter.ACTION, start, ICHIBYO)
		-- 開始の 0.4 秒後に奥義へ割り込む。奥義は割り込める行動で、受付を待たずに始まる
		local ougi = Config.Ougi.Timelines.Katon
		expect(ougi.Interrupt).toBe(true)
		local interrupted, startedAction = ActionState.step(counter, start + 0.4, "Ougi", function(action)
			return if action == "Ougi" then ougi else nil
		end)
		expect(startedAction).toBe("Ougi")
		-- 判定の時刻には行動と開始の時刻が変わっているので、判定を出さない（CombatService の perform の条件）
		expect(interrupted.action ~= GuardCounter.ACTION).toBe(true)
		expect(interrupted.startedAt ~= start).toBe(true)
		-- 反撃の無敵は行動と一緒に無くなる（奥義の無敵は奥義の決まり。待機に戻したときは通常どおり受ける）
		local nokotte = Damage.resolve(defender("GuardCounter", start, ICHIBYO), attack(FRONT), start + 0.5)
		expect(nokotte.result).toBe("Invulnerable")
		local idle = ActionState.new()
		local afterHit = Damage.resolve(defender(idle.action, idle.startedAt), attack(FRONT), start + 0.5)
		expect(afterHit.result).toBe("Hit")
		-- 再発動の待ちは開始から数えたまま。早く終えても縮まない
		local _, cooling = GuardCounter.press(state, start + 1.5, true, p)
		expect(cooling).toBe("Kankaku")
	end
)

test(
	"判定の扇は武器種ごとに上書きでき、刃（手裏剣セット）だけ半径 12・開きは 140 度のまま。ほかの武器種は共通の表そのもの（#428）",
	function()
		local kyotsu = (SECTION.Timeline.Hits :: { Config.HitDef })[1].Shape
		expect(kyotsu).toEqual({ Kind = "Sector", Radius = 8, Angle = 140 })
		-- 省いたときと、上書きの無い武器種（酉花・石舟斎・金鬼）と、知らない武器種は、共通の形とタイムラインそのもの（同じ表）
		expect(GuardCounterJikan.hanteiOf(nil)).toBe(kyotsu)
		for _, bukishu in { "Doku", "Katana", "Zanbato", "Nai" } do
			expect(SECTION.Hantei[bukishu]).toBe(nil)
			expect(GuardCounterJikan.hanteiOf(bukishu)).toBe(kyotsu)
			for _, an in GuardCounterJikan.ANS do
				expect(GuardCounterJikan.timelineOf(an, bukishu)).toBe(GuardCounterJikan.timelineOf(an))
			end
		end
		expect(GuardCounterJikan.timelineOf(nil)).toBe(SECTION.Timeline)
		expect(GuardCounterJikan.timelineOf("Ichibyo")).toBe(SECTION.Timeline)
		-- 刃（手裏剣セット）は半径だけ 12。開きはガードの正面の角度のまま
		local shuriken = GuardCounterJikan.hanteiOf("Shuriken")
		expect(shuriken).toEqual({ Kind = "Sector", Radius = 12, Angle = kyotsu.Angle })
		expect(shuriken.Angle).toBe(Config.Guard.Angle)
		expect(SECTION.Hantei.Shuriken).toEqual({ Radius = 12 })
		for _, an in GuardCounterJikan.ANS do
			local moto = GuardCounterJikan.timelineOf(an)
			local timeline = GuardCounterJikan.timelineOf(an, "Shuriken")
			expect(timeline ~= moto).toBe(true)
			-- 同じ案と武器種は同じ表（行動の間、判定と見た目が同じ表を引く）
			expect(GuardCounterJikan.timelineOf(an, "Shuriken")).toBe(timeline)
			-- 判定の形のほかは共通のまま（時間・威力・反応・見た目）
			for key, value in moto :: { [string]: any } do
				if key ~= "Hits" then
					expect((timeline :: any)[key]).toBe(value)
				end
			end
			local motoHits = moto.Hits :: { Config.HitDef }
			local hits = timeline.Hits :: { Config.HitDef }
			expect(#hits).toBe(#motoHits)
			expect(hits[1].Shape).toBe(shuriken)
			for key, value in motoHits[1] :: { [string]: any } do
				if key ~= "Shape" then
					expect((hits[1] :: any)[key]).toBe(value)
				end
			end
			-- 行動の長さは同じなので、長さから読む案は武器種で変わらない
			expect(GuardCounterJikan.anOfDuration(ActionState.duration(timeline))).toBe(an)
			expect(GuardCounterJikan.mutekiOf(timeline)).toBe(GuardCounterJikan.mutekiOf(moto))
			expect(KogekiYotei.timesOf(timeline)).toEqual(KogekiYotei.timesOf(moto))
		end
		-- 上書きを引いた後も、Config の共通の形は書き換わっていない（短縮案の共通の判定も同じ表のまま）
		expect((SECTION.Timeline.Hits :: { Config.HitDef })[1].Shape).toBe(kyotsu)
		expect(kyotsu).toEqual({ Kind = "Sector", Radius = 8, Angle = 140 })
		expect(GuardCounterJikan.timelineOf("Tanshuku").Hits).toBe(SECTION.Timeline.Hits)
	end
)

test(
	"武器種の扇の上書きは、ある武器種にだけ書き、共通の扇を含む広さ（返しの弧は共通の扇で決めるので、狭めない）",
	function()
		local kyotsu = (SECTION.Timeline.Hits :: { Config.HitDef })[1].Shape
		for bukishu in SECTION.Hantei do
			expect(Config.Bukishu[bukishu] ~= nil).toBe(true)
			local shape = GuardCounterJikan.hanteiOf(bukishu)
			expect(shape.Kind).toBe(kyotsu.Kind)
			expect((shape.Radius :: number) >= (kyotsu.Radius :: number)).toBe(true)
			expect((shape.Angle :: number) >= (kyotsu.Angle :: number)).toBe(true)
			expect((shape.Angle :: number) <= 180).toBe(true)
		end
	end
)

test("戦闘の行動を受け付けない間に入った反撃だけを打ち切る", function()
	expect(GuardCounterJikan.uchikiru(GuardCounter.ACTION, false)).toBe(true)
	expect(GuardCounterJikan.uchikiru(GuardCounter.ACTION, true)).toBe(false)
	expect(GuardCounterJikan.uchikiru("Attack", false)).toBe(false)
	expect(GuardCounterJikan.uchikiru("Ougi", false)).toBe(false)
	expect(GuardCounterJikan.uchikiru(nil, false)).toBe(false)
end)
