--!strict
local Config = require("./Config")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local MichiShoheki = require("./MichiShoheki")
local Rakuseki = require("./Rakuseki")
local Stats = require("./Stats")
local Tanki = require("./Tanki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Tanki.Params = { Power = 0.5, Kogekisha = 4, SemeBairitsu = 4 }

-- 敵軍の上忍の基本の能力値（Config.luau の Stats 節の Jonin）の単騎の上忍。士気は軍全体の開始時の値
local function jonin(health: number?, shiki: number?): Tanki.JoninSide
	local stats = Config.Stats.Jonin
	return {
		gun = "Tekigun",
		health = health or stats.MaxHealth,
		attack = stats.Attack,
		defense = stats.Defense,
		shiki = shiki or Config.Shiki.Initial,
	}
end

local function butai(heisu: number, shiki: number?): Kosen.Side
	return { heisu = heisu, shiki = shiki or Config.Shiki.Initial, strength = 1, shihaiArea = 1 }
end

test(
	"単騎の上忍は、今の攻撃のまま部隊の兵を減らす（下忍の体力で兵数に直し、士気の差を掛ける）",
	function()
		local side = jonin()
		local expected = Stats.damage(PARAMS.Power, side.attack, 0) / Config.Genin.MaxHealth
		expect(Tanki.gekihaRate(side, butai(30), PARAMS)).toBeNear(expected)
		-- 攻撃が高い上忍ほど速く減らす
		local strong = jonin()
		strong.attack *= 2
		expect(Tanki.gekihaRate(strong, butai(30), PARAMS)).toBeNear(expected * 2)
		-- 士気が相手より高ければ速く、低ければ遅く減らす
		expect(Tanki.gekihaRate(jonin(nil, 70), butai(30), PARAMS) > expected).toBe(true)
		expect(Tanki.gekihaRate(jonin(nil, 30), butai(30), PARAMS) < expected).toBe(true)
	end
)

test(
	"Config の Power では、遠く（データの戦い）の単騎の上忍が同じ士気の兵 30 を倒しきり、近くの斬り合いの速さにそろう（#102）",
	function()
		-- #102 の PM判断 2026-10-23 17:45。10/23 の Studio で、近くの斬り合いの将は兵 30 を 42〜55 秒（毎秒 0.54〜0.71 人）で
		-- 倒して残った。遠くもそれに近い速さで倒し、将が先に倒れない（見に行くかどうかで勝敗が逆にならない）
		local function tatakau(side: Tanki.JoninSide, params: Tanki.Params?): (number, Tanki.Result)
			local opponent = butai(30)
			local t = 0
			local result = Tanki.step(side, opponent, 0, params)
			while t < 300 do
				result = Tanki.step(side, opponent, 0.5, params)
				side = table.clone(side)
				side.health = result.health
				opponent = table.clone(opponent)
				opponent.heisu = result.heisu
				opponent.fraction = result.fraction
				t += 0.5
				if result.heisu == 0 or result.health == 0 then
					break
				end
			end
			return t, result
		end
		local rate = Tanki.gekihaRate(jonin(), butai(30))
		expect(rate >= 0.5 and rate <= 0.71).toBe(true)
		local t, result = tatakau(jonin())
		expect(result.heisu).toBe(0)
		expect(result.health > 0).toBe(true)
		expect(t >= 42 and t <= 60).toBe(true)
		-- 前の 0.5 では、将が兵を残して先に倒れた（Studio の遠くの 78 秒・兵 11〜13）
		local _, before = tatakau(jonin(), PARAMS)
		expect(before.health).toBe(0)
		expect(before.heisu > 0).toBe(true)
	end
)

test(
	"部隊は、部隊どうしの交戦と同じ速さで単騎の上忍の体力を削り、上忍の防御で軽減する",
	function()
		local side = jonin()
		local opponent = butai(30)
		-- 同じ兵数の部隊どうしの交戦で1秒に与える損害（兵数）を、下忍の体力で上忍の体力に直す
		local push = Kosen.push(opponent, butai(0))
		local reduction = Config.Stats.DefenseHalf / (Config.Stats.DefenseHalf + side.defense)
		local expected = push * Config.Kosen.LossRate * Config.Genin.MaxHealth * reduction
		expect(Tanki.hidanRate(side, opponent)).toBeNear(expected)
		-- 防御が高いほど、兵の少ない部隊ほど、削れ方は小さい
		local hard = jonin()
		hard.defense *= 3
		expect(Tanki.hidanRate(hard, opponent) < expected).toBe(true)
		expect(Tanki.hidanRate(side, butai(5)) < expected).toBe(true)
		-- 兵 0 の部隊は削らない（与ダメージの下限を付けない）
		expect(Tanki.hidanRate(side, butai(0))).toBe(0)
	end
)

test(
	"単騎の交戦は兵数を整数で減らし、端数を持ち越す。体力は 0 で止まり、引数の表は書き換えない",
	function()
		local side = jonin()
		local opponent = butai(30)
		local first = Tanki.step(side, opponent, 0.5, PARAMS)
		-- 0.5 秒では1人に満たない（敵軍の上忍で 1 秒に約 0.23 人）
		expect(first.loss).toBe(0)
		expect(first.heisu).toBe(30)
		expect(first.fraction > 0).toBe(true)
		expect(first.health < side.health).toBe(true)
		expect(first.damage).toBeNear(side.health - first.health)
		-- 端数を渡し続けると、合わせて1人を超えたところで減る
		local heisu, fraction, health = 30, 0, side.health
		local lost = 0
		for _ = 1, 20 do
			local current = jonin(health)
			local result = Tanki.step(current, { heisu = heisu, fraction = fraction, shiki = 50 }, 0.5, PARAMS)
			lost += result.loss
			heisu, fraction, health = result.heisu, result.fraction, result.health
		end
		expect(lost).toBe(30 - heisu)
		expect(lost >= 2 and lost <= 3).toBe(true)
		expect(side.health).toBe(Config.Stats.Jonin.MaxHealth)
		expect(opponent.heisu).toBe(30)
		-- 長い時間をまとめて渡しても、上忍は兵 30 の部隊に倒されるまでに兵を削り、体力は 0 で止まる
		local long = Tanki.step(jonin(), butai(30), 600, PARAMS)
		expect(long.health).toBe(0)
		expect(long.loss > 10 and long.loss < 30).toBe(true)
		-- 経過 0 は何も変えない
		local zero = Tanki.step(side, opponent, 0, PARAMS)
		expect(zero.health).toBe(side.health)
		expect(zero.loss).toBe(0)
	end
)

test("兵の尽きた部隊と、体力の尽きた上忍は、それ以上戦わない", function()
	local done = Tanki.step(jonin(), butai(0), 5, PARAMS)
	expect(done.loss).toBe(0)
	expect(done.health).toBe(Config.Stats.Jonin.MaxHealth)
	local fallen = Tanki.step(jonin(0), butai(30), 5, PARAMS)
	expect(fallen.loss).toBe(0)
	expect(fallen.heisu).toBe(30)
	expect(fallen.health).toBe(0)
	-- 少ない兵の部隊は上忍に削りきられ、そこで止まる
	local few = Tanki.step(jonin(), butai(1), 60, PARAMS)
	expect(few.heisu).toBe(0)
	expect(few.loss).toBe(1)
	expect(few.fraction).toBe(0)
	expect(few.health > 0).toBe(true)
end)

test(
	"上忍が選んでいない部隊の加勢は、相手に選ばれた部隊と同じ速さで体力を削り、部隊の兵は減らさない（#113 の PM判断 2026-10-24 00:40）",
	function()
		local side = jonin()
		local fukuhei = butai(20)
		-- 上忍が選んだ相手として戦うときの、部隊が上忍に与えるダメージと同じ速さ
		local damage = Tanki.kaseiDamage(side, fukuhei, 0.5)
		expect(damage).toBeNear(Tanki.hidanRate(side, fukuhei) * 0.5)
		expect(damage > 0).toBe(true)
		local step = Tanki.step(side, fukuhei, 0.5, PARAMS)
		expect(damage).toBeNear(step.damage)
		-- 兵の多い部隊ほど速く削る
		expect(Tanki.kaseiDamage(side, butai(40), 0.5) > damage).toBe(true)
		-- 体力より多くは減らさず、兵の無い部隊と経過時間 0 では削らない
		expect(Tanki.kaseiDamage(jonin(1), butai(40), 60)).toBe(1)
		expect(Tanki.kaseiDamage(side, butai(0), 0.5)).toBe(0)
		expect(Tanki.kaseiDamage(side, fukuhei, 0)).toBe(0)
		expect(Tanki.kaseiDamage(jonin(0), fukuhei, 0.5)).toBe(0)
	end
)

test(
	"部隊の押す力のうち上忍へ向ける割合 wariai を渡すと、部隊が上忍を削る速さだけがその割合になり、上忍が部隊を削る速さは変わらない（#102 の PM判断 2026-10-28 11:45）",
	function()
		local side = jonin()
		local opponent = butai(30)
		local full = Tanki.hidanRate(side, opponent)
		-- 省くか 1 なら今までと同じ値
		expect(Tanki.hidanRate(side, opponent, 1)).toBe(full)
		expect(Tanki.hidanRate(side, opponent, 0.5)).toBeNear(full / 2)
		-- 1回の戦い（前は割合を見ず、2人の将をどちらも満額で削った）
		local alone = Tanki.step(side, opponent, 0.5, PARAMS)
		expect(Tanki.step(side, opponent, 0.5, PARAMS, 1)).toEqual(alone)
		local half = Tanki.step(side, opponent, 0.5, PARAMS, 0.5)
		expect(half.damage).toBeNear(alone.damage / 2)
		expect(half.heisu).toBe(alone.heisu)
		expect(half.fraction).toBe(alone.fraction)
		expect(half.loss).toBe(alone.loss)
		-- 長い時間をまとめても、削る速さは割合のとおり（兵数の減りは同じなので、刻みごとの押す力の比も同じ）
		local longAlone = Tanki.step(side, opponent, 20, PARAMS)
		local longThird = Tanki.step(side, opponent, 20, PARAMS, 1 / 3)
		expect(longThird.loss).toBe(longAlone.loss)
		expect(longThird.damage).toBeNear(longAlone.damage / 3)
		-- 加勢も同じ
		expect(Tanki.kaseiDamage(side, opponent, 0.5, 0.5)).toBeNear(Tanki.kaseiDamage(side, opponent, 0.5) / 2)
		expect(Tanki.kaseiDamage(jonin(1), opponent, 60, 0.5)).toBe(1)
	end
)

-- 兵 heisu のうち kirikomi 人が個体戦の担当の部隊
local function kirikomiButai(heisu: number, kirikomi: number?): Kosen.Side
	local side = butai(heisu)
	side.kirikomi = kirikomi
	return side
end

test(
	"部隊の兵のうち個体戦の担当（kirikomi）は、部隊が上忍を削る押す力に入れない。個体戦なしは今までと同じ値、一部は計算の担当の分だけ、全兵なら 0（#102 の PM判断 2026-10-28 13:45）",
	function()
		local side = jonin()
		local full = Tanki.hidanRate(side, butai(30))
		-- 個体戦なし: 今までと同じ値
		expect(Tanki.hidanRate(side, kirikomiButai(30, nil))).toBe(full)
		expect(Tanki.hidanRate(side, kirikomiButai(30, 0))).toBe(full)
		-- 一部（10 人）: 計算の担当の 20 人の部隊と同じ（前は 30 人の満額で削った）
		local ichibu = Tanki.hidanRate(side, kirikomiButai(30, 10))
		expect(ichibu).toBeNear(Tanki.hidanRate(side, butai(20)), 1e-9)
		expect(ichibu < full).toBe(true)
		-- 全兵（兵数より多く渡しても同じ）: 削らない
		expect(Tanki.hidanRate(side, kirikomiButai(30, 30))).toBe(0)
		expect(Tanki.hidanRate(side, kirikomiButai(30, 45))).toBe(0)
		-- 割合 wariai と重ねると、計算の担当の押す力をさらに分ける
		expect(Tanki.hidanRate(side, kirikomiButai(30, 10), 0.5)).toBeNear(Tanki.hidanRate(side, butai(20)) / 2, 1e-9)
		-- 数は 0 から兵数までの整数にそろえる
		expect(Tanki.kirikomiOf(kirikomiButai(30, nil))).toBe(0)
		expect(Tanki.kirikomiOf(kirikomiButai(30, -2))).toBe(0)
		expect(Tanki.kirikomiOf(kirikomiButai(30, 10.7))).toBe(10)
		expect(Tanki.kirikomiOf(kirikomiButai(30, 45))).toBe(30)
		expect(Tanki.kirikomiOf(kirikomiButai(0, 5))).toBe(0)
		-- 上忍が部隊に与える損害は、個体戦の有無で同じ
		expect(Tanki.gekihaRate(side, kirikomiButai(30, 30), PARAMS)).toBe(Tanki.gekihaRate(side, butai(30), PARAMS))
	end
)

test(
	"個体戦の担当のいる部隊との1回の戦いでは、部隊が上忍を削る分だけが変わり、上忍が部隊に与える損害と上限（全兵数）は変わらない。刻みで兵が減っても担当の数はそのまま",
	function()
		local side = jonin()
		local alone = Tanki.step(side, butai(30), 0.5, PARAMS)
		local ichibu = Tanki.step(side, kirikomiButai(30, 10), 0.5, PARAMS)
		expect(ichibu.loss).toBe(alone.loss)
		expect(ichibu.heisu).toBe(alone.heisu)
		expect(ichibu.fraction).toBe(alone.fraction)
		expect(ichibu.damage).toBeNear(Tanki.hidanRate(side, butai(20)) * 0.5, 1e-9)
		local zenhei = Tanki.step(side, kirikomiButai(30, 30), 0.5, PARAMS)
		expect(zenhei.damage).toBe(0)
		expect(zenhei.health).toBe(side.health)
		expect(zenhei.fraction).toBe(alone.fraction)
		-- 長い時間をまとめると、刻みごとに減った兵数から同じ担当の数を引いて押す（0.5 秒ずつ同じ担当の数で続けた和と同じ）
		local long = Tanki.step(side, kirikomiButai(30, 10), 20, PARAMS)
		local health, heisu, fraction = side.health, 30, 0
		for _ = 1, 40 do
			local current = jonin(health)
			local opponent = kirikomiButai(heisu, 10)
			opponent.fraction = fraction
			local result = Tanki.step(current, opponent, 0.5, PARAMS)
			health, heisu, fraction = result.health, result.heisu, result.fraction
		end
		expect(long.heisu < 30).toBe(true)
		expect(long.heisu).toBe(heisu)
		expect(long.health).toBeNear(health, 1e-9)
		expect(long.loss).toBe(Tanki.step(side, butai(30), 20, PARAMS).loss)
		-- 兵が担当の数まで減ると削らなくなるが、上忍は残りの兵も今までどおり削り切る（上限は全兵数）
		local few = Tanki.step(side, kirikomiButai(3, 2), 600, PARAMS)
		expect(few.heisu).toBe(0)
		expect(few.loss).toBe(3)
		expect(few.damage < Tanki.step(side, butai(3), 600, PARAMS).damage).toBe(true)
		expect(few.damage > 0).toBe(true)
	end
)

test(
	"伏兵の追撃の加勢（kaseiDamage）も、個体戦の担当を押す力に入れない（全兵が個体戦なら 0）",
	function()
		local side = jonin()
		expect(Tanki.kaseiDamage(side, kirikomiButai(20, 0), 0.5)).toBe(Tanki.kaseiDamage(side, butai(20), 0.5))
		expect(Tanki.kaseiDamage(side, kirikomiButai(20, 5), 0.5)).toBeNear(
			Tanki.hidanRate(side, butai(15)) * 0.5,
			1e-9
		)
		expect(Tanki.kaseiDamage(side, kirikomiButai(20, 5), 0.5, 0.5)).toBeNear(
			Tanki.hidanRate(side, butai(15)) * 0.25,
			1e-9
		)
		expect(Tanki.kaseiDamage(side, kirikomiButai(20, 20), 0.5)).toBe(0)
	end
)

test(
	"戦う相手は交戦の距離の中で一番近いもの（同じ距離なら部隊を先に、次に ID の順）。遠い相手とは戦わない",
	function()
		local candidates: { Tanki.Aite } = {
			{ kind = "Jonin", id = "J1", position = { x = 10, z = 0 } },
			{ kind = "Butai", id = "B2", position = { x = 0, z = 10 } },
			{ kind = "Butai", id = "B1", position = { x = -10, z = 0 } },
			{ kind = "Butai", id = "B0", position = { x = 40, z = 0 } },
		}
		local aite = Tanki.aiteOf({ x = 0, z = 0 }, candidates, 30) :: Tanki.Aite
		expect(aite.id).toBe("B1")
		expect(aite.kind).toBe("Butai")
		local closer = table.clone(candidates)
		table.insert(closer, { kind = "Jonin", id = "J0", position = { x = 0, z = -5 } })
		expect((Tanki.aiteOf({ x = 0, z = 0 }, closer, 30) :: Tanki.Aite).id).toBe("J0")
		expect(Tanki.aiteOf({ x = 100, z = 100 }, candidates, 30)).toBe(nil)
		expect(Tanki.aiteOf({ x = 0, z = 0 }, {}, 30)).toBe(nil)
		-- 交戦の距離ちょうどは戦う
		expect((Tanki.aiteOf({ x = 10, z = 0 }, candidates, 30) :: Tanki.Aite).id).toBe("J1")
		expect((Tanki.aiteOf({ x = 70, z = 0 }, candidates, 30) :: Tanki.Aite).id).toBe("B0")
	end
)

test(
	"単騎の上忍は、個体として出ていても、個体が実際に戦っていない間はデータの上で戦う（型で狙う相手を持つか、下忍の個体に斬りかかられている間だけ個体に任せる）",
	function()
		-- 個体が出ていない
		expect(Tanki.fightsInData(true, false, false)).toBe(true)
		-- 個体が出ているが、型で狙う相手がいない（敵軍の個体の近くにプレイヤーがいない、味方軍の個体の近くに敵軍の下忍の体がいない）
		expect(Tanki.fightsInData(true, true, false)).toBe(true)
		-- 個体が型で狙う相手を持つか、相手の軍の下忍の個体に斬りかかられている間は、データの上では戦わない（二重に戦わない）
		expect(Tanki.fightsInData(true, true, true)).toBe(false)
		-- 単騎でない上忍は、データの上で単騎の戦いをしない
		expect(Tanki.fightsInData(false, false, false)).toBe(false)
		expect(Tanki.fightsInData(false, true, false)).toBe(false)
	end
)

test(
	"データの上で戦う個体は、相手から決めた距離の手前まで近づき、もう中にいればその場で戦う",
	function()
		local goal = Tanki.chikazukuIchi({ x = 30, z = 0 }, { x = 0, z = 0 }, 10) :: { x: number, z: number }
		expect(goal.x).toBeNear(10)
		expect(goal.z).toBeNear(0)
		-- 斜めでも、相手から個体の側へ同じ距離
		local slant = Tanki.chikazukuIchi({ x = 100 + 18, z = 50 + 24 }, { x = 100, z = 50 }, 10) :: { x: number, z: number }
		expect(slant.x).toBeNear(100 + 6)
		expect(slant.z).toBeNear(50 + 8)
		-- 距離の中か、ちょうどならその場
		expect(Tanki.chikazukuIchi({ x = 5, z = 0 }, { x = 0, z = 0 }, 10)).toBe(nil)
		expect(Tanki.chikazukuIchi({ x = 10, z = 0 }, { x = 0, z = 0 }, 10)).toBe(nil)
		expect(Tanki.chikazukuIchi({ x = 0, z = 0 }, { x = 0, z = 0 }, 10)).toBe(nil)
	end
)

-- 斬りかかる個体の候補（semeOf）
local function kotai(id: string, x: number, z: number, ima: string?, machi: number?, gun: string?): Tanki.SemeKotai
	return { id = id, gun = (gun or "Mikatagun") :: any, x = x, z = z, ima = ima, machi = machi or 0 }
end

local ZENSEN = Config.Zensen

test(
	"相手の軍の下忍の個体は、SearchRange 以内の単騎の上忍の個体へ、近い個体から Kogekisha 体まで斬りかかる",
	function()
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		local list = {
			kotai("G1", 5, 0),
			kotai("G2", 6, 0),
			kotai("G3", 0, 7),
			kotai("G4", 8, 0),
			kotai("G5", 9, 0),
			kotai("G6", ZENSEN.SearchRange + 1, 0),
		}
		local result = Tanki.semeOf(list, mato, nil, PARAMS, ZENSEN)
		expect(result.G1).toBe("Jonin2")
		expect(result.G2).toBe("Jonin2")
		expect(result.G3).toBe("Jonin2")
		expect(result.G4).toBe("Jonin2")
		-- 4 体で埋まったので、5 体目は斬りかからない（部隊について歩く）
		expect(result.G5).toBe(nil)
		-- 遠い個体は選ばない
		expect(result.G6).toBe(nil)
		-- 自分の軍の上忍には斬りかからない
		local own = Tanki.semeOf({ kotai("G1", 5, 0, nil, nil, "Tekigun") }, mato, nil, PARAMS, ZENSEN)
		expect(own.G1).toBe(nil)
		-- 上忍がいなければ誰も斬りかからない
		expect(next(Tanki.semeOf(list, {}, nil, PARAMS, ZENSEN))).toBe(nil)
	end
)

test(
	"的に枠（waku）があれば、その上忍へ斬りかかるのは枠の数まで（Kogekisha は超えない。#102 の近くの味方の加勢）",
	function()
		local list = { kotai("G1", 5, 0), kotai("G2", 6, 0), kotai("G3", 0, 7), kotai("G4", 8, 0), kotai("G5", 9, 0) }
		-- 枠 2 の将には近い 2 体だけ。残りは斬りかからない
		local futari =
			Tanki.semeOf(list, { { id = "Sho", gun = "Tekigun", x = 0, z = 0, waku = 2 } }, nil, PARAMS, ZENSEN)
		expect(futari.G1).toBe("Sho")
		expect(futari.G2).toBe("Sho")
		expect(futari.G3).toBe(nil)
		expect(futari.G4).toBe(nil)
		-- 続ける個体も枠の数まで（近い個体から）
		local tsuzuki = Tanki.semeOf(
			{ kotai("G1", 5, 0, "Sho", 1), kotai("G2", 6, 0, "Sho", 1), kotai("G3", 0, 7, "Sho", 1) },
			{ { id = "Sho", gun = "Tekigun", x = 0, z = 0, waku = 2 } },
			nil,
			PARAMS,
			ZENSEN
		)
		expect(tsuzuki.G1).toBe("Sho")
		expect(tsuzuki.G2).toBe("Sho")
		expect(tsuzuki.G3).toBe(nil)
		-- 枠のある将と無い将が並ぶと、枠からあふれた個体は枠の無い将（Kogekisha 4）へ回る
		local narabi = Tanki.semeOf(list, {
			{ id = "Sho", gun = "Tekigun", x = 0, z = 0, waku = 2 },
			{ id = "Tanki", gun = "Tekigun", x = 12, z = 0 },
		}, nil, PARAMS, ZENSEN)
		local sho, tanki = 0, 0
		for _, id in narabi do
			if id == "Sho" then
				sho += 1
			elseif id == "Tanki" then
				tanki += 1
			end
		end
		expect(sho).toBe(2)
		expect(tanki).toBe(3)
		-- 枠が Kogekisha より大きくても、Kogekisha まで
		local oi = Tanki.semeOf(list, { { id = "Sho", gun = "Tekigun", x = 0, z = 0, waku = 9 } }, nil, PARAMS, ZENSEN)
		local kazu = 0
		for _ in oi do
			kazu += 1
		end
		expect(kazu).toBe(PARAMS.Kogekisha)
		-- 枠 0 の将には誰も斬りかからない
		expect(
			next(Tanki.semeOf(list, { { id = "Sho", gun = "Tekigun", x = 0, z = 0, waku = 0 } }, nil, PARAMS, ZENSEN))
		).toBe(nil)
	end
)

test(
	"斬りかかっている個体は、続けられる間は同じ上忍を続け、後から近づいた個体に枠を奪われない",
	function()
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		local params: Tanki.Params = { Power = 0.5, Kogekisha = 1, SemeBairitsu = 4 }
		-- 遠くから斬りかかっている G2 は、近くに来た G1 より先に続ける
		local result = Tanki.semeOf({ kotai("G1", 3, 0), kotai("G2", 20, 0, "Jonin2", 1) }, mato, nil, params, ZENSEN)
		expect(result.G2).toBe("Jonin2")
		expect(result.G1).toBe(nil)
		-- KeepRange より離れた・GiveUp 秒を過ぎた個体は続けず、その上忍を外して選ぶ（ほかの上忍がいなければ斬りかからない）
		local far = Tanki.semeOf({ kotai("G2", ZENSEN.KeepRange + 1, 0, "Jonin2", 1) }, mato, nil, params, ZENSEN)
		expect(far.G2).toBe(nil)
		local slow = Tanki.semeOf({ kotai("G2", 10, 0, "Jonin2", ZENSEN.GiveUp + 0.1) }, mato, nil, params, ZENSEN)
		expect(slow.G2).toBe(nil)
		-- GiveUp で外した上忍の代わりに、ほかの上忍を選べる
		local two: { Tanki.SemeMato } = {
			{ id = "Jonin2", gun = "Tekigun", x = 0, z = 0 },
			{ id = "Jonin3", gun = "Tekigun", x = 20, z = 0 },
		}
		local other = Tanki.semeOf({ kotai("G2", 10, 0, "Jonin2", ZENSEN.GiveUp + 0.1) }, two, nil, params, ZENSEN)
		expect(other.G2).toBe("Jonin3")
		-- 上忍が消えたら（倒れた・個体が消えた）、続けない
		local gone = Tanki.semeOf({ kotai("G2", 10, 0, "Jonin9", 1) }, mato, nil, params, ZENSEN)
		expect(gone.G2).toBe("Jonin2")
	end
)

test("壁の向こうの上忍には斬りかからず、見通せなくなったら続けない", function()
	local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
	-- x が 0 と 10 の間を通る線を、x = 5 の壁が遮る
	local kabe: Kotaisen.Mitooshi = function(ax: number, _az: number, bx: number, _bz: number): boolean
		return not (math.min(ax, bx) < 5 and math.max(ax, bx) > 5)
	end
	local result = Tanki.semeOf(
		{ kotai("G1", 10, 0), kotai("G2", -3, 0), kotai("G3", 8, 0, "Jonin2", 1) },
		mato,
		kabe,
		PARAMS,
		ZENSEN
	)
	expect(result.G1).toBe(nil)
	expect(result.G2).toBe("Jonin2")
	expect(result.G3).toBe(nil)
end)

-- 将を追う伏兵部隊（#113）の個体。saki は追う将
local function oikake(id: string, x: number, z: number, saki: string, ima: string?, machi: number?): Tanki.SemeKotai
	local item = kotai(id, x, z, ima, machi)
	item.tsuigeki = saki
	return item
end

test(
	"将を追う伏兵の個体は、ほかの部隊の個体が先に埋めて斬り続けている枠へも入り、近い順に入れ替わる（#113）",
	function()
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		-- ほかの部隊の個体 G1〜G4 が先に枠 4 を埋めて斬り続けている
		local hoka = {
			kotai("G1", 3, 0, "Jonin2", 1),
			kotai("G2", 0, 3, "Jonin2", 1),
			kotai("G3", -6, 0, "Jonin2", 1),
			kotai("G4", 0, -7, "Jonin2", 1),
		}
		-- 追う伏兵が無ければ、後から来た個体は枠に入れない（今までの決まり）
		local mae = table.clone(hoka)
		table.insert(mae, kotai("F1", 10, 0))
		table.insert(mae, kotai("F2", 12, 0))
		local before = Tanki.semeOf(mae, mato, nil, PARAMS, ZENSEN)
		expect(before.F1).toBe(nil)
		expect(before.F2).toBe(nil)
		-- 伏兵部隊が Jonin2 を追っていれば、その個体が先に入り、遠いほかの部隊の個体から外れる
		local ato = table.clone(hoka)
		table.insert(ato, oikake("F1", 10, 0, "Jonin2"))
		table.insert(ato, oikake("F2", 12, 0, "Jonin2"))
		local after = Tanki.semeOf(ato, mato, nil, PARAMS, ZENSEN)
		expect(after.F1).toBe("Jonin2")
		expect(after.F2).toBe("Jonin2")
		expect(after.G1).toBe("Jonin2")
		expect(after.G2).toBe("Jonin2")
		expect(after.G3).toBe(nil)
		expect(after.G4).toBe(nil)
		-- 追う個体どうしでは、その将を続ける個体を先に、次に近い個体から
		local params: Tanki.Params = { Power = 0.5, Kogekisha = 2, SemeBairitsu = 4 }
		local tsuzuke = Tanki.semeOf({
			oikake("F1", 5, 0, "Jonin2"),
			oikake("F2", 30, 0, "Jonin2", "Jonin2", 1),
			oikake("F3", 8, 0, "Jonin2"),
		}, mato, nil, params, ZENSEN)
		expect(tsuzuke.F2).toBe("Jonin2")
		expect(tsuzuke.F1).toBe("Jonin2")
		expect(tsuzuke.F3).toBe(nil)
	end
)

test(
	"将を追う伏兵の個体は、近くのほかの単騎の上忍より追う将を選び、ほかの上忍を斬っていても追う将へ替える（#113）",
	function()
		local mato: { Tanki.SemeMato } = {
			{ id = "Jonin2", gun = "Tekigun", x = 0, z = 0 },
			{ id = "Jonin3", gun = "Tekigun", x = 30, z = 0 },
		}
		local result = Tanki.semeOf({
			oikake("F1", 25, 0, "Jonin2"),
			oikake("F2", 28, 0, "Jonin2", "Jonin3", 1),
			kotai("G1", 25, 1),
		}, mato, nil, PARAMS, ZENSEN)
		expect(result.F1).toBe("Jonin2")
		expect(result.F2).toBe("Jonin2")
		expect(result.G1).toBe("Jonin3")
		-- 追う将の枠に入れなかった個体は、ほかの個体と同じ決まりで選ぶ
		local params: Tanki.Params = { Power = 0.5, Kogekisha = 1, SemeBairitsu = 4 }
		local full =
			Tanki.semeOf({ oikake("F1", 10, 0, "Jonin2"), oikake("F2", 26, 0, "Jonin2") }, mato, nil, params, ZENSEN)
		expect(full.F1).toBe("Jonin2")
		expect(full.F2).toBe("Jonin3")
		-- 追う将が斬りかかられる上忍にいない（単騎でない・個体が出ていない）なら、ほかの個体と同じ決まり
		expect(Tanki.semeOf({ oikake("F1", 5, 0, "Jonin9") }, mato, nil, PARAMS, ZENSEN).F1).toBe("Jonin2")
		-- 自分の軍の将は、追っていても斬りかからない
		local own: { Tanki.SemeMato } = { { id = "Jonin5", gun = "Mikatagun", x = 0, z = 0 } }
		expect(Tanki.semeOf({ oikake("F1", 5, 0, "Jonin5") }, own, nil, PARAMS, ZENSEN).F1).toBe(nil)
	end
)

test(
	"将を追う伏兵の個体も、選べる距離・見通し・GiveUp はほかの個体と同じ（#113）",
	function()
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		local far = Tanki.semeOf({ oikake("F1", ZENSEN.SearchRange + 1, 0, "Jonin2") }, mato, nil, PARAMS, ZENSEN)
		expect(far.F1).toBe(nil)
		local slow =
			Tanki.semeOf({ oikake("F1", 10, 0, "Jonin2", "Jonin2", ZENSEN.GiveUp + 0.1) }, mato, nil, PARAMS, ZENSEN)
		expect(slow.F1).toBe(nil)
		-- x = 5 の壁が、x が 0 と 10 の間を遮る
		local kabe: Kotaisen.Mitooshi = function(ax: number, _az: number, bx: number, _bz: number): boolean
			return not (math.min(ax, bx) < 5 and math.max(ax, bx) > 5)
		end
		local wall =
			Tanki.semeOf({ oikake("F1", 10, 0, "Jonin2"), oikake("F2", -3, 0, "Jonin2") }, mato, kabe, PARAMS, ZENSEN)
		expect(wall.F1).toBe(nil)
		expect(wall.F2).toBe("Jonin2")
	end
)

test(
	"追う将の枠に入った伏兵の個体だけが、個体戦の相手を新しく持たずに斬りかかりを続ける（#113）",
	function()
		-- 追う将 Jonin2 を斬ると決めた伏兵の個体は、将が今も単騎の上忍の一覧にいる間は個体戦を持たない
		expect(Tanki.semeKotei("Jonin2", "Jonin2", true)).toBe(true)
		-- 将が倒れた・退避した・単騎でなくなった（一覧にいない）なら、今までどおり個体戦を先にする
		expect(Tanki.semeKotei("Jonin2", "Jonin2", false)).toBe(false)
		-- 追う将の枠に入らなかった伏兵の個体（ほかの将を斬る・斬りかかっていない）は、今までどおり
		expect(Tanki.semeKotei("Jonin2", "Jonin3", true)).toBe(false)
		expect(Tanki.semeKotei("Jonin2", nil, true)).toBe(false)
		-- ほかの部隊の個体（将を追っていない）は、単騎の上忍を斬っていても今までどおり
		expect(Tanki.semeKotei(nil, "Jonin2", true)).toBe(false)
		-- 枠に入った個体は、次の判断でも続けられる間はその将の枠を保つ（後から近づいた伏兵の個体に奪われない）
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		local params: Tanki.Params = { Power = 0.5, Kogekisha = 1, SemeBairitsu = 4 }
		local kept = Tanki.semeOf(
			{ oikake("F1", 25, 0, "Jonin2", "Jonin2", 1), oikake("F2", 3, 0, "Jonin2") },
			mato,
			nil,
			params,
			ZENSEN
		)
		expect(kept.F1).toBe("Jonin2")
		expect(kept.F2).toBe(nil)
	end
)

-- 将を追う伏兵部隊の個体のうち、個体戦の相手を持つ個体（#113）
local function kosenKotai(id: string, x: number, z: number, saki: string?, ima: string?): Tanki.SemeKotai
	local item = kotai(id, x, z, ima)
	item.tsuigeki = saki
	item.kosen = true
	return item
end

test(
	"将を追う伏兵の個体が全員個体戦の相手を持っていても、追う将の枠が空いていれば近い順に枠の数まで斬りかかりへ回る（#113）",
	function()
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		local result = Tanki.semeOf({
			kosenKotai("F1", 5, 0, "Jonin2"),
			kosenKotai("F2", 0, 6, "Jonin2"),
			kosenKotai("F3", -7, 0, "Jonin2"),
			kosenKotai("F4", 0, -8, "Jonin2"),
			kosenKotai("F5", 9, 0, "Jonin2"),
			kosenKotai("F6", 10, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(result.F1).toBe("Jonin2")
		expect(result.F2).toBe("Jonin2")
		expect(result.F3).toBe("Jonin2")
		expect(result.F4).toBe("Jonin2")
		-- 枠の 4 体を超える個体は、今の個体戦を続ける
		expect(result.F5).toBe(nil)
		expect(result.F6).toBe(nil)
		-- 選べる距離と見通しは、個体戦の相手を持たない個体と同じ
		local far = Tanki.semeOf({ kosenKotai("F1", ZENSEN.SearchRange + 1, 0, "Jonin2") }, mato, nil, PARAMS, ZENSEN)
		expect(far.F1).toBe(nil)
		local kabe: Kotaisen.Mitooshi = function(ax: number, _az: number, bx: number, _bz: number): boolean
			return not (math.min(ax, bx) < 5 and math.max(ax, bx) > 5)
		end
		local wall = Tanki.semeOf(
			{ kosenKotai("F1", 10, 0, "Jonin2"), kosenKotai("F2", -3, 0, "Jonin2") },
			mato,
			kabe,
			PARAMS,
			ZENSEN
		)
		expect(wall.F1).toBe(nil)
		expect(wall.F2).toBe("Jonin2")
	end
)

test(
	"個体戦の相手を持つ伏兵の個体は、追う将の枠が埋まっている間は回らず、空いた分だけ回る（#113）",
	function()
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		-- 枠 4 を将を続ける伏兵の個体が埋めていれば、近くの個体戦の個体も回らない
		local full = Tanki.semeOf({
			oikake("F1", 25, 0, "Jonin2", "Jonin2", 1),
			oikake("F2", 26, 0, "Jonin2", "Jonin2", 1),
			oikake("F3", 27, 0, "Jonin2", "Jonin2", 1),
			oikake("F4", 28, 0, "Jonin2", "Jonin2", 1),
			kosenKotai("F5", 3, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(full.F1).toBe("Jonin2")
		expect(full.F4).toBe("Jonin2")
		expect(full.F5).toBe(nil)
		-- 空きが 1 なら、個体戦の相手を持たない追う個体を先に入れ（遠くても）、個体戦の個体はそのまま
		local free = Tanki.semeOf({
			oikake("F1", 25, 0, "Jonin2", "Jonin2", 1),
			oikake("F2", 26, 0, "Jonin2", "Jonin2", 1),
			oikake("F3", 27, 0, "Jonin2", "Jonin2", 1),
			oikake("F6", 30, 0, "Jonin2"),
			kosenKotai("F5", 3, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(free.F6).toBe("Jonin2")
		expect(free.F5).toBe(nil)
		-- 個体戦の相手を持たない追う個体がいなければ、個体戦の個体が空きへ回る
		local aki = Tanki.semeOf({
			oikake("F1", 25, 0, "Jonin2", "Jonin2", 1),
			oikake("F2", 26, 0, "Jonin2", "Jonin2", 1),
			oikake("F3", 27, 0, "Jonin2", "Jonin2", 1),
			kosenKotai("F5", 3, 0, "Jonin2"),
			kosenKotai("F7", 4, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(aki.F5).toBe("Jonin2")
		expect(aki.F7).toBe(nil)
		-- ほかの部隊の個体が斬り続けて枠を埋めている間も、個体戦の個体は回らない（空いた分だけ）
		local hoka = Tanki.semeOf({
			kotai("G1", 3, 0, "Jonin2", 1),
			kotai("G2", 0, 3, "Jonin2", 1),
			kotai("G3", -6, 0, "Jonin2", 1),
			kotai("G4", 0, -7, "Jonin2", 1),
			kosenKotai("F5", 2, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(hoka.G4).toBe("Jonin2")
		expect(hoka.F5).toBe(nil)
		local hokaAki = Tanki.semeOf({
			kotai("G1", 3, 0, "Jonin2", 1),
			kotai("G2", 0, 3, "Jonin2", 1),
			kotai("G3", -6, 0, "Jonin2", 1),
			kosenKotai("F5", 2, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(hokaAki.G3).toBe("Jonin2")
		expect(hokaAki.F5).toBe("Jonin2")
		-- 個体戦の個体は、ほかの部隊の新しく選ぶ個体より先に空きへ入る
		local saki = Tanki.semeOf({
			kotai("G1", 3, 0, "Jonin2", 1),
			kotai("G2", 0, 3, "Jonin2", 1),
			kotai("G3", -6, 0, "Jonin2", 1),
			kotai("G5", 1, 0),
			kosenKotai("F5", 20, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(saki.F5).toBe("Jonin2")
		expect(saki.G5).toBe(nil)
	end
)

test(
	"将を追っていない部隊の個体と、ほかの将の枠へは、個体戦の相手を持つ個体は回らない（#113）",
	function()
		local mato: { Tanki.SemeMato } = {
			{ id = "Jonin2", gun = "Tekigun", x = 0, z = 0 },
			{ id = "Jonin3", gun = "Tekigun", x = 20, z = 0 },
		}
		-- 将を追っていない部隊の個体戦の個体は、枠が空いていても回らない
		expect(Tanki.semeOf({ kosenKotai("G1", 3, 0, nil) }, mato, nil, PARAMS, ZENSEN).G1).toBe(nil)
		-- 前に斬っていた将（ima）があっても、個体戦の相手を持つ個体はそれを続けない
		expect(Tanki.semeOf({ kosenKotai("G1", 18, 0, nil, "Jonin3") }, mato, nil, PARAMS, ZENSEN).G1).toBe(nil)
		local imaHoka = Tanki.semeOf({ kosenKotai("F1", 18, 0, "Jonin2", "Jonin3") }, mato, nil, PARAMS, ZENSEN)
		expect(imaHoka.F1).toBe("Jonin2")
		-- 追う将が斬りかかられる上忍にいなければ、近くのほかの将へも回らない
		expect(Tanki.semeOf({ kosenKotai("F1", 18, 0, "Jonin9") }, mato, nil, PARAMS, ZENSEN).F1).toBe(nil)
		-- 追う将の枠が埋まっていれば、空いているほかの将の枠へも回らない
		local params: Tanki.Params = { Power = 0.5, Kogekisha = 1, SemeBairitsu = 4 }
		local full = Tanki.semeOf(
			{ oikake("F1", 5, 0, "Jonin2", "Jonin2", 1), kosenKotai("F2", 18, 0, "Jonin2") },
			mato,
			nil,
			params,
			ZENSEN
		)
		expect(full.F1).toBe("Jonin2")
		expect(full.F2).toBe(nil)
		-- 自分の軍の将には回らない
		local own: { Tanki.SemeMato } = { { id = "Jonin5", gun = "Mikatagun", x = 0, z = 0 } }
		expect(Tanki.semeOf({ kosenKotai("F1", 5, 0, "Jonin5") }, own, nil, PARAMS, ZENSEN).F1).toBe(nil)
	end
)

test(
	"個体戦から回った個体は、次の判断で枠を続け、毎回の判断で入れ替わり続けない（#113）",
	function()
		local mato: { Tanki.SemeMato } = { { id = "Jonin2", gun = "Tekigun", x = 0, z = 0 } }
		-- 1回目: 全員が個体戦の相手を持っている。近い 4 体が回る
		local ichi = Tanki.semeOf({
			kosenKotai("F1", 10, 0, "Jonin2"),
			kosenKotai("F2", 11, 0, "Jonin2"),
			kosenKotai("F3", 12, 0, "Jonin2"),
			kosenKotai("F4", 13, 0, "Jonin2"),
			kosenKotai("F5", 14, 0, "Jonin2"),
			kosenKotai("F6", 15, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(ichi.F1).toBe("Jonin2")
		expect(ichi.F4).toBe("Jonin2")
		expect(ichi.F5).toBe(nil)
		-- 2回目: 回った 4 体は個体戦の組を外して将へ寄っている（ima が将）。後から将のそばに来た個体戦の個体と、個体戦の相手を
		-- 持たない追う個体がいても、続ける 4 体が枠を保つ
		local ni = Tanki.semeOf({
			oikake("F1", 8, 0, "Jonin2", "Jonin2", 0.25),
			oikake("F2", 9, 0, "Jonin2", "Jonin2", 0.25),
			oikake("F3", 10, 0, "Jonin2", "Jonin2", 0.25),
			oikake("F4", 11, 0, "Jonin2", "Jonin2", 0.25),
			kosenKotai("F5", 2, 0, "Jonin2"),
			kosenKotai("F6", 3, 0, "Jonin2"),
			oikake("F7", 1, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(ni.F1).toBe("Jonin2")
		expect(ni.F2).toBe("Jonin2")
		expect(ni.F3).toBe("Jonin2")
		expect(ni.F4).toBe("Jonin2")
		expect(ni.F5).toBe(nil)
		expect(ni.F6).toBe(nil)
		expect(ni.F7).toBe(nil)
		-- 3回目: F1 が倒れて空いた 1 つへ、個体戦の相手を持たない F7 が先に入る
		local san = Tanki.semeOf({
			oikake("F2", 5, 0, "Jonin2", "Jonin2", 0.5),
			oikake("F3", 6, 0, "Jonin2", "Jonin2", 0.5),
			oikake("F4", 7, 0, "Jonin2", "Jonin2", 0.5),
			kosenKotai("F5", 2, 0, "Jonin2"),
			kosenKotai("F6", 3, 0, "Jonin2"),
			oikake("F7", 1, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(san.F7).toBe("Jonin2")
		expect(san.F5).toBe(nil)
		expect(san.F6).toBe(nil)
		-- 4回目: F7 も続けて埋まったままなら、個体戦の個体は回らない
		local yon = Tanki.semeOf({
			oikake("F2", 3, 0, "Jonin2", "Jonin2", 0.75),
			oikake("F3", 3, 1, "Jonin2", "Jonin2", 0.75),
			oikake("F4", 3, 2, "Jonin2", "Jonin2", 0.75),
			oikake("F7", 2, 2, "Jonin2", "Jonin2", 0.25),
			kosenKotai("F5", 2, 0, "Jonin2"),
			kosenKotai("F6", 3, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(yon.F7).toBe("Jonin2")
		expect(yon.F5).toBe(nil)
		expect(yon.F6).toBe(nil)
		-- 5回目: F2 も倒れて空いた 1 つへは、近い個体戦の個体 F5 が回る
		local go = Tanki.semeOf({
			oikake("F3", 3, 1, "Jonin2", "Jonin2", 1),
			oikake("F4", 3, 2, "Jonin2", "Jonin2", 1),
			oikake("F7", 2, 2, "Jonin2", "Jonin2", 0.5),
			kosenKotai("F5", 2, 0, "Jonin2"),
			kosenKotai("F6", 3, 0, "Jonin2"),
		}, mato, nil, PARAMS, ZENSEN)
		expect(go.F5).toBe("Jonin2")
		expect(go.F6).toBe(nil)
	end
)

-- 落石の岩の並び（#114）。z = 0 を中心に x の向きに並ぶ（x が -20〜20、z が -7〜7）。z > 7 と z < -7 が岩の両側
local IWA: Rakuseki.Narabi = { x = 0, z = 0, ux = 1, uz = 0, hu = 20, hv = 7 }

test(
	"下忍の個体は、自分の軍を止める落石の岩の向こうの単騎の将へは斬りかからず、岩が消えたら選べる（#114）",
	function()
		local mato: { Tanki.SemeMato } = {
			{ id = "Jonin2", gun = "Tekigun", x = 0, z = -12 },
			{ id = "Jonin3", gun = "Tekigun", x = 20, z = 30 },
		}
		local mikata = { Mikatagun = { IWA }, Tekigun = { IWA } }
		-- 岩が無ければ、近い Jonin2 へ斬りかかる
		expect(Tanki.semeOf({ kotai("G1", 0, 12) }, mato, nil, PARAMS, ZENSEN).G1).toBe("Jonin2")
		-- 岩の向こうの Jonin2 は選ばず、岩のこちら側の Jonin3 を選ぶ（こちら側の将は今までどおり）
		expect(Tanki.semeOf({ kotai("G1", 0, 12) }, mato, nil, PARAMS, ZENSEN, mikata).G1).toBe("Jonin3")
		-- 岩のこちら側に将がいなければ斬りかからない
		expect(Tanki.semeOf({ kotai("G1", 0, 12) }, { mato[1] }, nil, PARAMS, ZENSEN, mikata).G1).toBe(nil)
		-- 岩が消えたら（並びが空なら）選べる
		local kieta = { Mikatagun = {}, Tekigun = {} }
		expect(Tanki.semeOf({ kotai("G1", 0, 12) }, { mato[1] }, nil, PARAMS, ZENSEN, kieta).G1).toBe("Jonin2")
		-- 並びの端の外を回る線（x が 20 より外）は横切らない
		local soto: { Tanki.SemeMato } = { { id = "Jonin4", gun = "Tekigun", x = 25, z = -12 } }
		expect(Tanki.semeOf({ kotai("G1", 25, 12) }, soto, nil, PARAMS, ZENSEN, mikata).G1).toBe("Jonin4")
		-- 見るのは個体の軍を止める岩（相手の軍だけを止める岩なら、今までどおり選ぶ）
		local tekiDake = { Mikatagun = {}, Tekigun = { IWA } }
		expect(Tanki.semeOf({ kotai("G1", 0, 12) }, { mato[1] }, nil, PARAMS, ZENSEN, tekiDake).G1).toBe("Jonin2")
		-- 道の障壁の壁もあれば、両方を見る
		local kabe: Kotaisen.Mitooshi = function(ax: number, _az: number, bx: number, _bz: number): boolean
			return not (math.min(ax, bx) < 5 and math.max(ax, bx) > 5)
		end
		expect(Tanki.semeOf({ kotai("G1", 0, 12) }, mato, kabe, PARAMS, ZENSEN, mikata).G1).toBe(nil)
	end
)

test(
	"斬りかかっている将との間に岩が来たら続けず、岩のこちら側の将を選び直す。追う伏兵の個体も岩の向こうの追う将へは入らない（#114 #113）",
	function()
		local mato: { Tanki.SemeMato } = {
			{ id = "Jonin2", gun = "Tekigun", x = 0, z = -12 },
			{ id = "Jonin3", gun = "Tekigun", x = 20, z = 30 },
		}
		local mikata = { Mikatagun = { IWA }, Tekigun = {} }
		-- 岩が無い間は、続けられる将を続ける
		expect(Tanki.semeOf({ kotai("G1", 0, 12, "Jonin2", 1) }, mato, nil, PARAMS, ZENSEN).G1).toBe("Jonin2")
		-- 岩が来たら続けず、次に選べるこちら側の将へ替える（無ければ斬りかからない）
		expect(Tanki.semeOf({ kotai("G1", 0, 12, "Jonin2", 1) }, mato, nil, PARAMS, ZENSEN, mikata).G1).toBe("Jonin3")
		expect(Tanki.semeOf({ kotai("G1", 0, 12, "Jonin2", 1) }, { mato[1] }, nil, PARAMS, ZENSEN, mikata).G1).toBe(nil)
		-- 岩の向こうの将を追う伏兵の個体は、追う将の枠へ入らない（個体戦の相手を持つ個体も回らない）。こちら側の追う個体は入る
		local tsuigeki = Tanki.semeOf({
			oikake("F1", 0, 12, "Jonin2"),
			kosenKotai("F2", 2, 12, "Jonin2"),
			oikake("F3", 0, -20, "Jonin2"),
			kosenKotai("F4", 2, -20, "Jonin2"),
		}, { mato[1] }, nil, PARAMS, ZENSEN, mikata)
		expect(tsuigeki.F1).toBe(nil)
		expect(tsuigeki.F2).toBe(nil)
		expect(tsuigeki.F3).toBe("Jonin2")
		expect(tsuigeki.F4).toBe("Jonin2")
		-- 追う将の枠を続けている伏兵の個体も、間に岩が来たら続けない
		local tsuzuke = Tanki.semeOf(
			{ oikake("F1", 0, 12, "Jonin2", "Jonin2", 1) },
			{ mato[1] },
			nil,
			PARAMS,
			ZENSEN,
			mikata
		)
		expect(tsuzuke.F1).toBe(nil)
	end
)

test(
	"下忍の個体が単騎の上忍へ当てる1撃は、個体どうしの1撃に SemeBairitsu を掛けたもの（上忍の防御で軽減する前）",
	function()
		local side: Kosen.Side = { heisu = 30, shiki = 50, strength = Kotaisen.strengthOf("Mikatagun"), shihaiArea = 1 }
		local target = jonin(nil, 50)
		local kotaisen = Kotaisen.damage(side, { heisu = 0, shiki = 50 }, ZENSEN)
		expect(Tanki.semeDamage(side, target, PARAMS, ZENSEN)).toBeNear(kotaisen * PARAMS.SemeBairitsu)
		expect(Tanki.semeDamage(side, target, PARAMS, ZENSEN)).toBeNear(ZENSEN.Damage * PARAMS.SemeBairitsu)
		-- 倍率 1 なら個体どうしの1撃と同じ
		local ichi: Tanki.Params = { Power = 0.5, Kogekisha = 4, SemeBairitsu = 1 }
		expect(Tanki.semeDamage(side, target, ichi, ZENSEN)).toBeNear(kotaisen)
		-- 士気が上忍の軍より高ければ強く、支配エリアの倍率も掛ける
		local high: Kosen.Side = { heisu = 30, shiki = 70, strength = 1, shihaiArea = 1.2 }
		expect(Tanki.semeDamage(high, target, ichi, ZENSEN) > ZENSEN.Damage * 1.2).toBe(true)
	end
)

-- 道の障壁の壁（#114 の PM判断 2026-10-27 15:48「伏兵部隊と単騎将の間が既存の岩または道の障壁の壁で隔てられている間は、データ上も
-- 壁越しに将を削らない」）。南北の平行な2本の道（西 x = 0、東 x = 50。帯は x -20〜20 と 30〜70 で、間の x 20〜30 は壁）。北と南の
-- 拠点は 40 × 40。壁を見通す関数は MichiShohekiService.mitooshi と同じく MichiShoheki.segmentClear で見る
local function heikoKabe(): Tanki.Mitooshi
	local hani = MichiShoheki.build({
		kyoten = {
			{ id = "NW", x = 0, z = 0, sizeX = 40, sizeZ = 40 },
			{ id = "SW", x = 0, z = -300, sizeX = 40, sizeZ = 40 },
			{ id = "NE", x = 50, z = 0, sizeX = 40, sizeZ = 40 },
			{ id = "SE", x = 50, z = -300, sizeX = 40, sizeZ = 40 },
		},
		tsunagari = {
			{ kyotenA = "NW", kyotenB = "SW", keiyuten = {} },
			{ kyotenA = "NE", kyotenB = "SE", keiyuten = {} },
		},
		shutsugeki = {},
		taihi = {},
		rakuseki = {},
	}, {
		MichiHaba = 40,
		KyotenYoyu = 2,
		AshibaYoyu = 8,
		AshibaHaba = 24,
		SebameHaba = 28,
		SebameAtsusa = 8,
		Atsusa = 4,
	})
	expect(MichiShoheki.contains(hani, 15, -150)).toBe(true)
	expect(MichiShoheki.contains(hani, 35, -150)).toBe(true)
	expect(MichiShoheki.contains(hani, 25, -150)).toBe(false)
	return function(ax: number, az: number, bx: number, bz: number): boolean
		return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
	end
end

test(
	"2点の間を隔てるものは、岩の並びを横切れば Iwa、壁を見通せなければ Kabe、両方なら Iwa、どちらも無ければ nil（#114）",
	function()
		local kabe = heikoKabe()
		-- 西の道の上に、東西に並ぶ岩（x -20〜20、z -167〜-153）
		local iwa: Rakuseki.Narabi = { x = 0, z = -160, ux = 1, uz = 0, hu = 20, hv = 7 }
		-- 同じ道の岩の向こう
		expect(Tanki.saegiriOf({ iwa }, kabe, 10, -145, 10, -175)).toBe("Iwa")
		-- 壁を挟んだ隣の道
		expect(Tanki.saegiriOf({ iwa }, kabe, 10, -130, 40, -130)).toBe("Kabe")
		-- 岩を横切ってから壁を挟んだ隣の道へ
		expect(Tanki.saegiriOf({ iwa }, kabe, 10, -150, 32, -168)).toBe("Iwa")
		-- 同じ道の岩の手前どうし
		expect(Tanki.saegiriOf({ iwa }, kabe, 10, -130, -10, -145)).toBe(nil)
		-- 岩が消えた後（並びが空）と、道の障壁を外した後（関数が無い）
		expect(Tanki.saegiriOf({}, kabe, 10, -145, 10, -175)).toBe(nil)
		expect(Tanki.saegiriOf({ iwa }, nil, 10, -130, 40, -130)).toBe(nil)
		expect(Tanki.saegiriOf(nil, nil, 10, -150, 32, -168)).toBe(nil)
	end
)

test(
	"単騎の上忍は、道の障壁の壁を挟んだ相手（部隊・単騎の上忍）を交戦の距離の内でも選ばず、同じ道の相手を選ぶ。選ばなかった相手は2つ目の値に"
		.. " Kabe で出て、障壁を外せば今までどおり選ぶ（両軍。#114 の PM判断 2026-10-27 15:48）",
	function()
		local kabe = heikoKabe()
		-- 敵軍の単騎の上忍（西の道 (15, -150)）と、追ってくる味方軍の伏兵部隊（東の道。壁越しに 20）と、同じ道の味方軍の部隊（約 29.2）
		local sho = { x = 15, z = -150 }
		local candidates: { Tanki.Aite } = {
			{ kind = "Butai", id = "Fukuhei1", position = { x = 35, z = -150 } },
			{ kind = "Butai", id = "Mikata1", position = { x = 0, z = -125 } },
		}
		-- 壁を見なければ、一番近い壁越しの伏兵部隊を選ぶ（前の決まり）
		local mae, maeSaegirare = Tanki.aiteOf(sho, candidates, Config.Kosen.StartDistance)
		expect((mae :: Tanki.Aite).id).toBe("Fukuhei1")
		expect(#maeSaegirare).toBe(0)
		local aite, saegirare = Tanki.aiteOf(sho, candidates, Config.Kosen.StartDistance, {}, kabe)
		expect((aite :: Tanki.Aite).id).toBe("Mikata1")
		expect(saegirare).toEqual({ { kind = "Butai", id = "Fukuhei1", saegirare = "Kabe" } })
		-- 壁越しの相手しかいなければ戦わない
		local nashi, nashiSaegirare = Tanki.aiteOf(sho, { candidates[1] }, Config.Kosen.StartDistance, {}, kabe)
		expect(nashi).toBe(nil)
		expect(#nashiSaegirare).toBe(1)
		-- 交戦の距離の外の相手は、壁越しでも選ばなかった相手に数えない
		local toi: { Tanki.Aite } = { { kind = "Butai", id = "Toi", position = { x = 50, z = -150 } } }
		local _, toiSaegirare = Tanki.aiteOf(sho, toi, Config.Kosen.StartDistance, {}, kabe)
		expect(#toiSaegirare).toBe(0)
		-- 道の障壁を外せば（関数が無ければ）、今までどおり壁のあった所の向こうの伏兵部隊と戦う
		expect((Tanki.aiteOf(sho, { candidates[1] }, Config.Kosen.StartDistance, {}, nil) :: Tanki.Aite).id).toBe(
			"Fukuhei1"
		)
		-- 味方軍の単騎の上忍（東の道）も同じ。壁越しの敵軍の部隊を選ばず、同じ道の単騎の敵軍の上忍を選ぶ
		local mikataSho = { x = 35, z = -150 }
		local teki: { Tanki.Aite } = {
			{ kind = "Butai", id = "Teki1", position = { x = 15, z = -150 } },
			{ kind = "Jonin", id = "TekiSho", position = { x = 40, z = -125 } },
		}
		local tekiAite, tekiSaegirare = Tanki.aiteOf(mikataSho, teki, Config.Kosen.StartDistance, {}, kabe)
		expect((tekiAite :: Tanki.Aite).id).toBe("TekiSho")
		expect(tekiSaegirare).toEqual({ { kind = "Butai", id = "Teki1", saegirare = "Kabe" } })
		-- 壁越しの単騎の上忍も選ばない
		local joninGoshi: { Tanki.Aite } = { { kind = "Jonin", id = "TekiSho2", position = { x = 15, z = -140 } } }
		local goshi, goshiSaegirare = Tanki.aiteOf(mikataSho, joninGoshi, Config.Kosen.StartDistance, {}, kabe)
		expect(goshi).toBe(nil)
		expect(goshiSaegirare).toEqual({ { kind = "Jonin", id = "TekiSho2", saegirare = "Kabe" } })
		-- 岩越しの相手は Iwa で出る（今までの岩の決まり）
		local _, iwaSaegirare = Tanki.aiteOf({ x = 0, z = 12 }, {
			{ kind = "Butai", id = "Iwagoshi", position = { x = 0, z = -16 } },
		}, Config.Kosen.StartDistance, { IWA }, nil)
		expect(iwaSaegirare).toEqual({ { kind = "Butai", id = "Iwagoshi", saegirare = "Iwa" } })
	end
)

test(
	"将を追う伏兵部隊は、交戦の距離の内でも岩か壁に隔てられた将を攻めず、見通せる同じ距離では今までどおり攻め、隔てが無くなった次の判定で"
		.. "攻める（#114 の PM判断 2026-10-27 15:48）",
	function()
		local distance = Config.Kosen.StartDistance
		-- 攻めるなら、削る体力は今までの加勢と同じ（将が伏兵部隊を相手に選んでいなければ Tanki.kaseiDamage）
		local function kezuru(semeru: boolean): number
			return if semeru then Tanki.kaseiDamage(jonin(), butai(20), 0.5) else 0
		end
		-- 岩（z -7〜7）の北の伏兵部隊から、岩の南の将（28）は攻めない
		local fukuhei = { x = 0, z = 12 }
		local semeru, saegiri = Tanki.tsuigekiSemeOf(fukuhei, { x = 0, z = -16 }, distance, { IWA }, nil)
		expect(semeru).toBe(false)
		expect(saegiri).toBe("Iwa")
		expect(kezuru(semeru)).toBe(0)
		-- 同じ距離 28 で岩のこちら側の将と、岩の端の外を見通せる将は攻める
		local konata = Tanki.tsuigekiSemeOf(fukuhei, { x = 0, z = 40 }, distance, { IWA }, nil)
		expect(konata).toBe(true)
		expect(kezuru(konata) > 0).toBe(true)
		expect(kezuru(konata)).toBeNear(Tanki.kaseiDamage(jonin(), butai(20), 0.5))
		local yoko, yokoSaegiri = Tanki.tsuigekiSemeOf({ x = 24, z = 12 }, { x = 24, z = -16 }, distance, { IWA }, nil)
		expect(yoko).toBe(true)
		expect(yokoSaegiri).toBe(nil)
		-- 岩が消えたら（並びが空なら）、次の判定で岩のあった所の向こうの将を攻める
		local kieta = Tanki.tsuigekiSemeOf(fukuhei, { x = 0, z = -16 }, distance, {}, nil)
		expect(kieta).toBe(true)
		expect(kezuru(kieta) > 0).toBe(true)
		-- 壁を挟んだ隣の道の将（28）は攻めず、同じ道の同じ距離の将は攻め、道の障壁を外せば攻める
		local kabe = heikoKabe()
		local nishi = { x = 10, z = -150 }
		local kabeSemeru, kabeSaegiri = Tanki.tsuigekiSemeOf(nishi, { x = 38, z = -150 }, distance, {}, kabe)
		expect(kabeSemeru).toBe(false)
		expect(kabeSaegiri).toBe("Kabe")
		expect(kezuru(kabeSemeru)).toBe(0)
		expect(Tanki.tsuigekiSemeOf(nishi, { x = 10, z = -122 }, distance, {}, kabe)).toBe(true)
		expect(Tanki.tsuigekiSemeOf(nishi, { x = 38, z = -150 }, distance, {}, nil)).toBe(true)
		-- 交戦の距離の外（31）は、隔てられていても隔てたものを返さない（今までどおり攻めず、記録もしない）
		local toi, toiSaegiri = Tanki.tsuigekiSemeOf(nishi, { x = 41, z = -150 }, distance, {}, kabe)
		expect(toi).toBe(false)
		expect(toiSaegiri).toBe(nil)
		-- 交戦の距離ちょうどは今までどおり攻める
		expect(Tanki.tsuigekiSemeOf(nishi, { x = 10, z = -150 + distance }, distance, {}, kabe)).toBe(true)
		-- 伏兵部隊と将を入れ替えても（どちらの軍の側から見ても）同じ
		local gyaku, gyakuSaegiri = Tanki.tsuigekiSemeOf({ x = 38, z = -150 }, nishi, distance, {}, kabe)
		expect(gyaku).toBe(false)
		expect(gyakuSaegiri).toBe("Kabe")
		local gyakuIwa, gyakuIwaSaegiri = Tanki.tsuigekiSemeOf({ x = 0, z = -16 }, fukuhei, distance, { IWA }, nil)
		expect(gyakuIwa).toBe(false)
		expect(gyakuIwaSaegiri).toBe("Iwa")
	end
)

test(
	"壁越しの伏兵部隊と単騎の将は、どちらの道（単騎の戦いの相手選びと追撃の加勢）でも互いに削らず、同じ判定の位置で見通せるようになれば両方とも"
		.. "今までどおり戦う（#114 の PM判断 2026-10-27 15:48）",
	function()
		local kabe = heikoKabe()
		local distance = Config.Kosen.StartDistance
		local fukuheiIchi = { x = 38, z = -150 }
		local candidates: { Tanki.Aite } = { { kind = "Butai", id = "Fukuhei1", position = fukuheiIchi } }
		-- 将が壁の向こう（西の道）にいる間は、将は伏兵部隊を相手に選ばず、伏兵部隊も将を攻めない
		local sho = { x = 10, z = -150 }
		expect((Tanki.aiteOf(sho, candidates, distance, {}, kabe))).toBe(nil)
		expect((Tanki.tsuigekiSemeOf(fukuheiIchi, sho, distance, {}, kabe))).toBe(false)
		-- 将が同じ道（東の道）へ回ってくれば、将は伏兵部隊と戦い、伏兵部隊も攻める（将が相手に選んでいれば単騎の戦いの中）
		local mawatta = { x = 38, z = -122 }
		expect((Tanki.aiteOf(mawatta, candidates, distance, {}, kabe) :: Tanki.Aite).id).toBe("Fukuhei1")
		expect((Tanki.tsuigekiSemeOf(fukuheiIchi, mawatta, distance, {}, kabe))).toBe(true)
	end
)
