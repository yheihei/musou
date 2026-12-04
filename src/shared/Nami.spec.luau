--!strict
-- 同心円の衝撃波とアトザの逢魔刻（#108 の PM判断 2026-11-05 18:40）。
-- nagasu は JoninKotaiService の namiWoHashiraseru と同じ順（波の先を進める→届いた相手→見通し→当てる）で、毎フレームの代わりに決まった刻みで波を進める。

local ActionState = require("./ActionState")
local Config = require("./Config")
local Damage = require("./Damage")
local HitShape = require("./HitShape")
local Kata = require("./Kata")
local Nami = require("./Nami")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KOJIN = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
local DEF = KOJIN.Atoza.AtozaOmagatoki
local HIT = DEF.Hits[1]
local HAYASA = Config.Stats.Shuryo.AttackSpeed
local TIMELINE = Kata.timelineOf(DEF, HAYASA)
local RADIUS = HIT.Shape.Radius :: number
local HEIGHT = HIT.Shape.Height :: number
local BYO = TIMELINE.Active
local ORIGIN: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

-- 東へ x スタッドの相手
local function at(x: number, y: number?): vector
	return vector.create(x, y or 0, 0)
end

type Atari = { ref: string, byo: number, hankei: number }

-- 波を step 秒刻みで外周まで進める。positionsOf(t) は波が出てから t 秒の相手の一覧（無い相手は省く）
local function nagasu(
	positionsOf: (t: number) -> { HitShape.Target<string> },
	mitooshi: Kata.Mitooshi?,
	step: number?
): { Atari }
	local dt = step or 1 / 60
	local jotai = Nami.new()
	local atari: { Atari } = {}
	local t = 0
	while true do
		local hankei = Nami.hankeiOf(RADIUS, BYO, t)
		local todoita = Nami.todoku(jotai, ORIGIN, HEIGHT, hankei, positionsOf(t))
		for _, target in Kata.ateruKohoOf(DEF, 0, 0, todoita, mitooshi) do
			table.insert(atari, { ref = target.ref, byo = t, hankei = hankei })
		end
		if hankei >= RADIUS then
			return atari
		end
		t += dt
	end
end

local function target(ref: string, position: vector, radius: number?): HitShape.Target<string>
	return { ref = ref, position = position, radius = radius or 1.5 }
end

local function refsOf(atari: { Atari }): { [string]: number }
	local kazu: { [string]: number } = {}
	for _, one in atari do
		kazu[one.ref] = (kazu[one.ref] or 0) + 1
	end
	return kazu
end

test(
	"逢魔刻は足元の円 36 の衝撃波 1 つで、被害の係数は前の 3 段の合計 1.2 の 2 倍",
	function()
		expect(#DEF.Hits).toBe(1)
		expect(HIT.Repeat).toBe(nil)
		expect(HIT.Delay).toBe(nil)
		expect(HIT.Shape.Kind).toBe("Ring")
		expect(HIT.Shape.Inner).toBe(0)
		expect(RADIUS).toBe(36)
		expect(HIT.Power).toBeNear(1.2 * 2, 1e-9)
		expect(HIT.Reaction).toBe("Knockback")
		expect(HIT.Knockback).toBe(55)
		expect(HIT.Futtobi).toBe(true)
		expect(HIT.Tsuranuku).toBe(nil)
		expect(HIT.Nami ~= nil).toBe(true)
		expect(#ActionState.hits(TIMELINE)).toBe(1)
		-- 見通し・耐える・無双の音と夕闇は前のまま
		expect(DEF.Saegirareru == true and DEF.Taeru == true and DEF.MusouHatsudo == true).toBe(true)
		expect(DEF.Omagatoki == true and DEF.Settchi == true).toBe(true)
	end
)

test(
	"実時間の予兆 1.8 秒と後隙 2 秒は前のまま。波は 0.6 秒で外周に着き、判定の終わりと同じ",
	function()
		expect(HAYASA).toBe(1.44)
		expect(TIMELINE.Startup).toBeNear(1.8, 1e-9)
		expect(TIMELINE.Recovery).toBeNear(2, 1e-9)
		expect(BYO).toBeNear(0.6, 1e-9)
		expect(RADIUS / BYO).toBeNear(60, 1e-9)
		-- 兵站切断で攻撃の速さが落ちても、波は判定の間に外周へ着く
		local osoi = Kata.timelineOf(DEF, HAYASA * 0.8)
		expect(osoi.Active > BYO).toBe(true)
		expect(Nami.hankeiOf(RADIUS, osoi.Active, osoi.Active)).toBe(RADIUS)
	end
)

test("波の先は一定の速さで進み、出る前は 0、外周で止まる", function()
	expect(Nami.hankeiOf(36, 0.6, -1)).toBe(0)
	expect(Nami.hankeiOf(36, 0.6, 0)).toBe(0)
	expect(Nami.hankeiOf(36, 0.6, 0.3)).toBeNear(18, 1e-9)
	expect(Nami.hankeiOf(36, 0.6, 0.6)).toBe(36)
	expect(Nami.hankeiOf(36, 0.6, 5)).toBe(36)
	expect(Nami.hankeiOf(36, 0, 0)).toBe(36)
end)

test(
	"中心・途中・外周の相手に、波が届いた瞬間に 1 回ずつ当たり、外周の外には当たらない",
	function()
		local atari = nagasu(function()
			return {
				target("Chushin", at(0)),
				target("Tochu", at(18)),
				target("Gaishu", at(36)),
				-- 体の縁が外周に触れる所まで
				target("Fuchi", at(37.5)),
				target("Soto", at(37.6)),
			}
		end)
		expect(refsOf(atari)).toEqual({ Chushin = 1, Tochu = 1, Gaishu = 1, Fuchi = 1 })
		for _, one in atari do
			-- 体の縁に触れる秒。刻みの分だけ遅れる
			local kyori = if one.ref == "Chushin"
				then 0
				elseif one.ref == "Tochu" then 18
				elseif one.ref == "Gaishu" then 36
				else 37.5
			local yotei = math.max(kyori - 1.5, 0) / 60
			expect(one.byo >= yotei - 1e-9).toBe(true)
			expect(one.byo <= yotei + 1 / 60 + 1e-9).toBe(true)
		end
	end
)

test("刻みが粗くても細かくても、1 人に 1 回だけ", function()
	for _, step in { 1 / 240, 1 / 60, 1 / 30, 0.1, 0.25, 1 } do
		local atari = nagasu(function()
			return { target("A", at(5)), target("B", at(20)), target("C", at(35)) }
		end, nil, step)
		expect(refsOf(atari)).toEqual({ A = 1, B = 1, C = 1 })
	end
end)

test(
	"波へ向かって走ってすれ違っても 1 回だけ。止まらず走り抜けても、もう当たらない",
	function()
		for _, step in { 1 / 60, 0.1, 0.25 } do
			local atari = nagasu(function(t: number)
				-- 30 から内へ 100 スタッド/秒（1 刻みで大きく動いても、すり抜けない）
				return { target("Kakekomi", at(math.max(30 - 100 * t, 0))) }
			end, nil, step)
			expect(refsOf(atari)).toEqual({ Kakekomi = 1 })
		end
	end
)

test("波から外へ走って追いつかれたら 1 回。外周の外へ出切れば当たらない", function()
	local atari = nagasu(function(t: number)
		return { target("Oitsukareru", at(10 + 22 * t)), target("Nigekiru", at(36 + 22 * t)) }
	end)
	expect(refsOf(atari)).toEqual({ Oitsukareru = 1 })
end)

test(
	"外から内へ移って波の先とすれ違えば 1 回当たり、一覧に初めて現れた時に波がもう通った内側なら当たらない",
	function()
		local atari = nagasu(function(t: number)
			-- 波の先より外から、1 度に中心の近くへ移る
			if t < 0.1 then
				return { target("Sure", at(30)) }
			end
			return { target("Sure", at(2)) }
		end)
		expect(refsOf(atari)).toEqual({ Sure = 1 })
		-- 一覧に初めて現れた時に波がもう通った所にいれば（再出撃など）当たらない。波の先に掛かれば当たる
		local atoKara = nagasu(function(t: number)
			if t < 0.3 then
				return {}
			end
			return { target("Tootta", at(2)), target("Kakaru", at(18)), target("Mada", at(30)) }
		end)
		expect(refsOf(atoKara)).toEqual({ Kakaru = 1, Mada = 1 })
	end
)

test("波を飛び越えた相手には当たらず、降りても当たらない", function()
	local atari = nagasu(function(t: number)
		return {
			target("Tobu", at(18, if t < 0.5 then 8 else 0)),
			-- 判定の高さの中（体の半径の分だけ広い）
			target("Hikui", at(18, 6)),
		}
	end)
	expect(refsOf(atari)).toEqual({ Hikui = 1 })
end)

test(
	"波が届いた時に見通せない相手には当たらず、出てきても当たらない。見通せる相手はそのまま",
	function()
		-- x 2 の線の向こう（東）は見えない。出てくる相手は波が通った後に西へ移る
		local function mitooshi(ax: number, _az: number, bx: number, _bz: number): boolean
			return (ax > 2) == (bx > 2)
		end
		for _, step in { 1 / 60, 0.1 } do
			local atari = nagasu(function(t: number)
				return {
					target("Mukou", at(20)),
					target("Onaji", at(-20)),
					target("Deru", at(if t < 0.45 then 10 else -10)),
				}
			end, mitooshi, step)
			expect(refsOf(atari)).toEqual({ Onaji = 1 })
		end
		-- 壁が無ければ全員に当たる
		local nashi = nagasu(function()
			return { target("Mukou", at(20)), target("Onaji", at(-20)) }
		end)
		expect(refsOf(nashi)).toEqual({ Mukou = 1, Onaji = 1 })
	end
)

test(
	"予兆を見てから歩いて外周の外へ出れば当たらない。立ったままなら当たる",
	function()
		-- 一番遅い金鬼の歩く速さ 22、攻撃の残り 0.5 秒、反応 0.3 秒。間合いの一番近い 5 スタッドから真っすぐ外へ
		local aruki, nokori, hanno = 22, 0.5, 0.3
		local karada = 1.5
		local hajime = 5 + aruki * (TIMELINE.Startup - nokori - hanno)
		local atari = nagasu(function(t: number)
			return {
				target("Nigeru", at(hajime + aruki * t), karada),
				target("Tatsu", at(hajime), karada),
			}
		end)
		expect(refsOf(atari)).toEqual({ Tatsu = 1 })
		-- 外周の外へ、波が着くまでに余裕がある
		expect(hajime + aruki * BYO - karada > RADIUS).toBe(true)
		-- 間合いの一番遠い 20 からは、波が出る前に外周の外へ出られる
		expect(20 + aruki * (TIMELINE.Startup - nokori - hanno) - karada > RADIUS).toBe(true)
	end
)

test("後隙 2 秒の間に、外周からでも近づいて殴れる", function()
	local aruki = 22
	expect((RADIUS - Config.Kata.Maai) / aruki < TIMELINE.Recovery).toBe(true)
end)

local function kogeki(origin: vector?): Damage.Attack
	return {
		origin = origin or vector.create(0, 0, 0),
		power = HIT.Power * 10,
		reaction = HIT.Reaction,
		tsuranuku = HIT.Tsuranuku,
		futtobi = if HIT.Futtobi then HIT.Knockback else nil,
	}
end

local function uke(overrides: { [string]: any }?): Damage.Defender
	local result: { [string]: any } = {
		startedAt = 0,
		defense = 10,
		forceField = false,
		invulnerableUntil = 0,
		flinchImmuneUntil = 0,
		position = vector.create(0, 0, 18),
		-- 波の中心の方を向く
		facing = vector.create(0, 0, -1),
	}
	for key, value in overrides or {} do
		result[key] = value
	end
	return result :: any
end

test(
	"届いた波は 1 回で倒して中心から離れる向きへ飛ばす。鬼神化も飛ぶ。ガードと無敵では飛ばない",
	function()
		local tsujo = Damage.resolve(uke(), kogeki(), 10)
		expect(tsujo.result).toBe("Hit")
		expect(tsujo.action).toBe("Down")
		expect(tsujo.futtobi).toBe(vector.create(0, 0, 1))
		-- 前の 3 段（0.4 ずつ）の被害の合計の 2 倍
		local mae = 0
		for _ = 1, 3 do
			mae += Damage.resolve(uke(), { origin = vector.create(0, 0, 0), power = 0.4 * 10, reaction = "Flinch" }, 10).amount
		end
		expect(tsujo.amount).toBeNear(mae * 2, 1e-9)
		-- 鬼神化
		local kishin = Damage.resolve(uke({ noFlinch = true }), kogeki(), 10)
		expect(kishin.action).toBe("Down")
		expect(kishin.futtobi).toBe(vector.create(0, 0, 1))
		expect(kishin.funbari).toBe(false)
		-- 気絶の間でも起きて飛ぶ
		expect(Damage.resolve(uke({ action = "Kizetsu", startedAt = 9 }), kogeki(), 10).futtobi ~= nil).toBe(true)
		-- 正面のガードは防ぎ、押し戻しだけ。背面は防げない
		local guard = Damage.resolve(uke({ action = "Guard", guardHeld = true }), kogeki(), 10)
		expect(guard.result).toBe("Guard")
		expect(guard.amount).toBe(0)
		expect(guard.futtobi).toBe(nil)
		local senaka =
			Damage.resolve(uke({ action = "Guard", guardHeld = true, facing = vector.create(0, 0, 1) }), kogeki(), 10)
		expect(senaka.action).toBe("Down")
		expect(senaka.futtobi).toBe(vector.create(0, 0, 1))
		-- 無敵
		local muteki = Damage.resolve(uke({ invulnerableUntil = 20 }), kogeki(), 10)
		expect(muteki.result).toBe("Invulnerable")
		expect(muteki.futtobi).toBe(nil)
		expect(muteki.amount).toBe(0)
	end
)

test(
	"外周で飛ばされても、起き上がりの無敵が明けるのは型の後隙の後（復帰を狙われない）",
	function()
		-- 外周で受けた相手が一番短い。飛んでいる分はさらに延びる
		local outcome = Damage.resolve(uke(), kogeki(), 0)
		local katanoOwari = TIMELINE.Recovery
		expect(outcome.invulnerableUntil >= katanoOwari).toBe(true)
	end
)

test(
	"輪は幅ごとに 1 回ずつ、波の先がその真ん中に来た時に描き、外周までのずれは幅の半分まで",
	function()
		local nami = HIT.Nami :: Config.NamiDef
		local jotai = Nami.new()
		local kazu = math.ceil(RADIUS / nami.Haba)
		local kaita = 0
		local t = 0
		while kaita < kazu do
			local hankei = Nami.hankeiOf(RADIUS, BYO, t)
			for _, wa in Nami.waOf(jotai, nami.Haba, RADIUS, hankei) do
				kaita += 1
				expect(wa.inner).toBeNear((kaita - 1) * nami.Haba, 1e-9)
				expect(wa.outer).toBeNear(math.min(kaita * nami.Haba, RADIUS), 1e-9)
				-- 判定の波の先と、描いた輪の真ん中のずれ
				expect(math.abs(hankei - (wa.inner + wa.outer) / 2) <= nami.Haba / 2 + 1e-9).toBe(true)
			end
			if hankei >= RADIUS then
				break
			end
			t += 1 / 60
		end
		expect(kaita).toBe(kazu)
		-- 外周に着いた後はもう描かない
		expect(#Nami.waOf(jotai, nami.Haba, RADIUS, RADIUS)).toBe(0)
		-- 1 度に大きく進んでも全部描く
		local ikkini = Nami.new()
		expect(#Nami.waOf(ikkini, nami.Haba, RADIUS, RADIUS)).toBe(kazu)
		-- 割り切れない外周は、最後の輪を外周で切る
		local amari = Nami.waOf(Nami.new(), 10, 25, 25)
		expect(#amari).toBe(3)
		expect(amari[3].outer).toBe(25)
	end
)

test(
	"衝撃波は逢魔刻と於兎の兎とコンガの地響きだけ。アウンの一撃は 1 発・半径 20・威力 3 のまま",
	function()
		local aun = KOJIN.Aun.AunKyojin
		expect(#aun.Hits).toBe(1)
		expect(aun.Hits[1].Shape.Kind).toBe("Sphere")
		expect(aun.Hits[1].Shape.Radius).toBe(20)
		expect(aun.Hits[1].Power).toBe(3)
		expect(aun.Hits[1].Knockback).toBe(55)
		expect(aun.Hits[1].Futtobi).toBe(true)
		expect(aun.Hits[1].Nami).toBe(nil)
		for _, kata in KOJIN do
			for id, def in kata do
				for _, hit in def.Hits do
					-- 於兎の兎の群れ（#251）とコンガの地響き（#297）も外へ走る輪
					expect(hit.Nami ~= nil).toBe(id == "AtozaOmagatoki" or id == "OtoUsagi" or id == "KongaJihibiki")
				end
			end
		end
	end
)
