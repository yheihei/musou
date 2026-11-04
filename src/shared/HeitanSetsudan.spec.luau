--!strict
local Config = require("./Config")
local Haichi = require("./Haichi")
local Heitansen = require("./Heitansen")
local HeitanSetsudan = require("./HeitanSetsudan")
local Jonin = require("./Jonin")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local ShihaiArea = require("./ShihaiArea")
local Stats = require("./Stats")
local Tanki = require("./Tanki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 半径を固定する（Config.luau の値を調整してもテストが揺れない）
local RADIUS = 100

local function kyoten(id: string, gun: any, x: number, z: number, koritsu: boolean?): HeitanSetsudan.Kyoten
	return { id = id, gun = gun, x = x, z = z, koritsu = koritsu == true }
end

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

test("自軍の孤立した拠点の半径の中は切断で、半径の外は切断でない", function()
	local list = { kyoten("Nishi", "Mikatagun", 0, 0, true) }
	local found = HeitanSetsudan.kyotenAt(list, "Mikatagun", 100, 0, RADIUS)
	expect(found ~= nil and found.id).toBe("Nishi")
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 100.1, 0, RADIUS)).toBe(nil)
end)

test(
	"支配エリアの外というだけでは切断でない（無所属の道・孤立の無い戦場）",
	function()
		local list = {
			kyoten("Honjin", "Mikatagun", 0, 0),
			kyoten("Nishi", "Mikatagun", 500, 0),
		}
		-- 拠点の半径の外の道
		expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 250, 0, RADIUS)).toBe(nil)
		-- 孤立した拠点を除く支配エリアの判定で nil でも、拠点の無い道は切断でない
		local koritsuList = {
			kyoten("Honjin", "Mikatagun", 0, 0),
			kyoten("Nishi", "Mikatagun", 500, 0, true),
		}
		expect(
			ShihaiArea.kyotenAt(
				{ { id = "Nishi", gun = "Mikatagun", x = 500, z = 0, connected = false } },
				250,
				0,
				Config.ShihaiArea
			)
		).toBe(nil)
		expect(HeitanSetsudan.kyotenAt(koritsuList, "Mikatagun", 250, 0, RADIUS)).toBe(nil)
	end
)

test("つながった自軍の拠点・本陣・兵糧庫の区域は切断でない", function()
	local list = {
		kyoten("Honjin", "Mikatagun", 0, 0),
		kyoten("Hyoroko", "Mikatagun", 500, 0),
	}
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 10, 0, RADIUS)).toBe(nil)
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 510, 0, RADIUS)).toBe(nil)
end)

test("相手の軍の孤立した拠点で自軍は弱らない（両軍対称）", function()
	local list = { kyoten("Higashi", "Tekigun", 0, 0, true) }
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 10, 0, RADIUS)).toBe(nil)
	local found = HeitanSetsudan.kyotenAt(list, "Tekigun", 10, 0, RADIUS)
	expect(found ~= nil and found.id).toBe("Higashi")
end)

test("重なりは最寄りの拠点で決める", function()
	local list = {
		kyoten("Koritsu", "Mikatagun", 0, 0, true),
		kyoten("Tsunagaru", "Mikatagun", 120, 0),
		kyoten("Teki", "Tekigun", -120, 0),
	}
	-- 孤立した拠点が近い
	local found = HeitanSetsudan.kyotenAt(list, "Mikatagun", 50, 0, RADIUS)
	expect(found ~= nil and found.id).toBe("Koritsu")
	-- つながった拠点が近い
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 70, 0, RADIUS)).toBe(nil)
	-- 相手の拠点が近い（敵地へ進出しただけでは弱らない）
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", -70, 0, RADIUS)).toBe(nil)
end)

test("孤立した拠点が2つ重なっても、状態は1つ", function()
	local list = {
		kyoten("A", "Mikatagun", 0, 0, true),
		kyoten("B", "Mikatagun", 100, 0, true),
	}
	local a = HeitanSetsudan.kyotenAt(list, "Mikatagun", 40, 0, RADIUS)
	local b = HeitanSetsudan.kyotenAt(list, "Mikatagun", 60, 0, RADIUS)
	expect(a ~= nil and a.id).toBe("A")
	expect(b ~= nil and b.id).toBe("B")
	expect(#HeitanSetsudan.modifiersOf(a ~= nil)).toBe(4)
end)

test("Heitansen の孤立に合わせて、断線で切断になり、兵糧庫は免除される", function()
	local kyotenList = {
		{ id = "H", gun = "Mikatagun", honjin = true },
		{ id = "N", gun = "Mikatagun", honjin = false },
		{ id = "S", gun = "Mikatagun", honjin = false, neverIsolated = true },
	}
	local tsunagari = {
		{ kyotenA = "H", kyotenB = "N", blocked = { Mikatagun = true } },
		{ kyotenA = "H", kyotenB = "S", blocked = { Mikatagun = true } },
	}
	local result = Heitansen.compute(kyotenList :: any, tsunagari :: any)
	local list = {
		kyoten("H", "Mikatagun", 0, 0, result.Mikatagun.isolated.H == true),
		kyoten("N", "Mikatagun", 500, 0, result.Mikatagun.isolated.N == true),
		kyoten("S", "Mikatagun", 1000, 0, result.Mikatagun.isolated.S == true),
	}
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 0, 0, RADIUS)).toBe(nil)
	local found = HeitanSetsudan.kyotenAt(list, "Mikatagun", 500, 0, RADIUS)
	expect(found ~= nil and found.id).toBe("N")
	expect(HeitanSetsudan.kyotenAt(list, "Mikatagun", 1000, 0, RADIUS)).toBe(nil)
end)

test("体力以外の4項目だけを 0.8 倍にする（累積しない）", function()
	local base = Stats.baseOf("Jin") :: Stats.Values
	local modifiers = HeitanSetsudan.modifiersOf(true)
	expect(#modifiers).toBe(4)
	for _, modifier in modifiers do
		expect(modifier.stat == "MaxHealth").toBe(false)
		expect(modifier.multiply).toBe(0.8)
		expect(modifier.add).toBe(nil)
	end
	local stats = Stats.compute(base, modifiers)
	expect(stats.MaxHealth).toBe(base.MaxHealth)
	expect(near(stats.Attack, base.Attack * 0.8)).toBe(true)
	expect(near(stats.Defense, base.Defense * 0.8)).toBe(true)
	expect(near(stats.WalkSpeed, base.WalkSpeed * 0.8)).toBe(true)
	expect(near(stats.AttackSpeed, base.AttackSpeed * 0.8)).toBe(true)
	expect(#HeitanSetsudan.modifiersOf(false)).toBe(0)
end)

local function joninOf(id: string, gun: any): Jonin.Jonin
	local entry: Jonin.Entry = { id = id, gun = gun, butai = "B", shuryo = false, kyoten = "K" }
	return Jonin.new(entry, { x = 0, z = 0 })
end

test(
	"上忍は切り替えをくり返しても累積せず、体力の最大と今の体力は変わらない",
	function()
		local jonin = joninOf("ShikenJonin1", "Tekigun")
		local before = table.clone(jonin.stats :: any)
		Jonin.setHealth(jonin, 123)
		expect(Jonin.setHeitanSetsudan(jonin, true)).toBe(true)
		expect(Jonin.setHeitanSetsudan(jonin, true)).toBe(false)
		expect(near(jonin.stats.Attack, before.Attack * 0.8)).toBe(true)
		expect(near(jonin.stats.Defense, before.Defense * 0.8)).toBe(true)
		expect(near(jonin.stats.WalkSpeed, before.WalkSpeed * 0.8)).toBe(true)
		expect(near(jonin.stats.AttackSpeed, before.AttackSpeed * 0.8)).toBe(true)
		expect(jonin.stats.MaxHealth).toBe(before.MaxHealth)
		expect(jonin.health).toBe(123)
		for _ = 1, 5 do
			Jonin.setHeitanSetsudan(jonin, false)
			Jonin.setHeitanSetsudan(jonin, true)
		end
		expect(near(jonin.stats.Attack, before.Attack * 0.8)).toBe(true)
		Jonin.setHeitanSetsudan(jonin, false)
		for _, name in Stats.names do
			expect(near((jonin.stats :: any)[name], before[name])).toBe(true)
		end
		expect(jonin.health).toBe(123)
	end
)

test(
	"上忍の支配エリアの 1.2 が消えた後の基準に 0.8 を1度だけ掛け、鬼神化などの補正は残す",
	function()
		local jonin = joninOf("ShikenJonin1", "Tekigun")
		local base = jonin.stats.Attack
		Jonin.setShihaiArea(jonin, true)
		expect(near(jonin.stats.Attack, base * Config.ShihaiArea.Attack)).toBe(true)
		-- 孤立で支配エリアを失い、切断になる
		Jonin.setShihaiArea(jonin, false)
		Jonin.setHeitanSetsudan(jonin, true)
		expect(near(jonin.stats.Attack, base * 0.8)).toBe(true)
		Jonin.setHikeiHosei(jonin, "Kishinka", { { stat = "Attack", multiply = 2 } })
		expect(near(jonin.stats.Attack, base * 0.8 * 2)).toBe(true)
		Jonin.setHikeiHosei(jonin, "Kishinka", nil)
		-- 復旧で支配エリアの中に戻る
		Jonin.setHeitanSetsudan(jonin, false)
		Jonin.setShihaiArea(jonin, true)
		expect(near(jonin.stats.Attack, base * Config.ShihaiArea.Attack)).toBe(true)
	end
)

test("防御 0.8 は防御の値の低下で、被ダメージ 0.8 ではない", function()
	local jonin = joninOf("ShikenJonin1", "Tekigun")
	local normal = Jonin.damageOf(jonin, 100)
	Jonin.setHeitanSetsudan(jonin, true)
	local setsudan = Jonin.damageOf(jonin, 100)
	expect(setsudan > normal).toBe(true)
	expect(near(setsudan, Stats.damage(1, 100, jonin.stats.Defense))).toBe(true)
end)

test("下忍の個体の1撃に攻撃の倍率を1度だけ掛ける（兵数と士気は変えない）", function()
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	local opponent: Kosen.Side = { heisu = 30, shiki = 50 }
	expect(near(Kotaisen.damage(cut, opponent), Kotaisen.damage(side, opponent) * 0.8)).toBe(true)
	-- 受ける側の切断では与える1撃は変わらない（下忍の個体は防御を持たない）
	expect(near(Kotaisen.damage(side, cut), Kotaisen.damage(side, opponent))).toBe(true)
end)

test("下忍の個体の攻撃の間隔は攻撃の速さで割る", function()
	local p = Config.Zensen
	local now = 100
	expect(near(Kotaisen.saishoOf(now, nil, 1, nil, 0.8), now + (p.AttackInterval + p.AttackRandom) / 0.8)).toBe(true)
	expect(near(Kotaisen.saishoOf(now, now, 0, nil, 0.8), now + p.AttackInterval / 0.8)).toBe(true)
	-- 省くと今までどおり
	expect(near(Kotaisen.saishoOf(now, now, 0), now + p.AttackInterval)).toBe(true)
end)

test("交戦の押す力は 1撃 × 攻撃の頻度の倍率で、1度だけ掛かる", function()
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	local opponent: Kosen.Side = { heisu = 30, shiki = 50 }
	expect(HeitanSetsudan.pushOf(true)).toBe(Config.HeitanSetsudan.Attack * Config.HeitanSetsudan.AttackSpeed)
	expect(near(Kosen.push(cut, opponent), Kosen.push(side, opponent) * HeitanSetsudan.pushOf(true))).toBe(true)
	-- 兵数と端数の計算には入らない。損害が減るのは切断の側が与える分だけ
	local normal = Kosen.step(side, opponent, 1)
	local weak = Kosen.step(cut, opponent, 1)
	expect(near(weak.a.push, normal.a.push * HeitanSetsudan.pushOf(true))).toBe(true)
	expect(near(weak.b.push, normal.b.push)).toBe(true)
end)

test("部隊が単騎の上忍を削る力にも押す力を通して1度だけ掛かる", function()
	local jonin: Tanki.JoninSide = { gun = "Mikatagun", health = 100, attack = 10, defense = 10, shiki = 50 } :: any
	local side: Kosen.Side = { heisu = 30, shiki = 50, strength = 1 }
	local cut: Kosen.Side = { heisu = 30, shiki = 50, strength = 1, setsudan = true }
	expect(near(Tanki.hidanRate(jonin, cut), Tanki.hidanRate(jonin, side) * HeitanSetsudan.pushOf(true))).toBe(true)
	expect(near(Tanki.semeDamage(cut, jonin), Tanki.semeDamage(side, jonin) * 0.8)).toBe(true)
end)

test(
	"伊賀1と試験用ステージの配置に孤立は無く、出撃の直後はどの拠点の周りも切断でない",
	function()
		for _, stageId in { "Iga1", "Test" } do
			local haichi = Haichi.get(stageId) :: Haichi.Haichi
			local result = Heitansen.compute(haichi.kyoten :: any, haichi.tsunagari :: any)
			for _, item in haichi.kyoten do
				expect(result[item.gun].isolated[item.id]).toBe(nil)
			end
		end
	end
)
