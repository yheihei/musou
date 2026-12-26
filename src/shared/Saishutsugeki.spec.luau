--!strict
local Config = require("./Config")
local Saishutsugeki = require("./Saishutsugeki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 試験用ステージに近い戦場。南に味方軍の本陣、北に敵軍の本陣
local function kyotenList(): { Saishutsugeki.KyotenInput }
	return {
		{ id = "MikataHonjin", gun = "Mikatagun", connected = true, x = 0, z = 280 },
		{ id = "Nishi", gun = "Mikatagun", connected = true, x = -220, z = 60 },
		{ id = "Chuo", gun = "Tekigun", connected = true, x = 0, z = 0 },
		{ id = "Higashi", gun = "Mikatagun", connected = false, x = 220, z = -60 },
		{ id = "TekiHonjin", gun = "Tekigun", connected = true, x = 0, z = -280 },
	}
end

test(
	"兵站線につながった自分の軍の拠点のうち、倒れた位置に一番近い拠点を選ぶ",
	function()
		local list = kyotenList()
		expect(Saishutsugeki.chooseKyoten(list, "Mikatagun", -200, 0)).toBe("Nishi")
		expect(Saishutsugeki.chooseKyoten(list, "Mikatagun", 10, 250)).toBe("MikataHonjin")
	end
)

test("孤立した拠点は、近くても選ばない", function()
	expect(Saishutsugeki.chooseKyoten(kyotenList(), "Mikatagun", 220, -60)).toBe("MikataHonjin")
end)

test("候補が無ければ選ばない", function()
	local list = kyotenList()
	for _, kyoten in list do
		if kyoten.gun == "Mikatagun" then
			kyoten.connected = false
		end
	end
	expect(Saishutsugeki.chooseKyoten(list, "Mikatagun", 0, 0)).toBe(nil)
	expect(Saishutsugeki.chooseKyoten({}, "Mikatagun", 0, 0)).toBe(nil)
end)

test("兵力は1ずつ使い、0 になったら使えない", function()
	expect({ Saishutsugeki.consume(2) }).toEqual({ true, 1 })
	expect({ Saishutsugeki.consume(1) }).toEqual({ true, 0 })
	expect({ Saishutsugeki.consume(0) }).toEqual({ false, 0 })
	expect(Config.PartySize.Heiryoku[1] > 0).toBe(true)
end)

-- #117 の再出撃の安全。試験用ステージの範囲の大きさと向き（本陣 110、通常拠点 80、どれも北向き）
local function anzenList(): { Saishutsugeki.KyotenInput }
	return {
		{
			id = "MikataHonjin",
			gun = "Mikatagun",
			connected = true,
			x = 0,
			z = 280,
			honjin = true,
			sizeX = 110,
			sizeZ = 110,
			yaw = 0,
		},
		{ id = "Nishi", gun = "Mikatagun", connected = true, x = -220, z = 60, sizeX = 80, sizeZ = 80, yaw = 0 },
		{ id = "Chuo", gun = "Tekigun", connected = true, x = 0, z = 0, sizeX = 80, sizeZ = 80, yaw = 0 },
		{
			id = "TekiHonjin",
			gun = "Tekigun",
			connected = true,
			x = 0,
			z = -280,
			honjin = true,
			sizeX = 110,
			sizeZ = 110,
		},
	}
end

local function near(actual: number, expected: number): boolean
	return math.abs(actual - expected) < 1e-6
end

test("交戦中の拠点と、近くに敵の体か部隊がいる拠点を危険とする", function()
	local nishi = anzenList()[2]
	expect(Saishutsugeki.kikenOf(nishi, {})).toBe(nil)
	local kosen = table.clone(nishi)
	kosen.kosen = true
	expect(Saishutsugeki.kikenOf(kosen, {})).toBe("Kosen")
	-- 体は 80 の内、部隊は 90 の内で危険
	expect(Saishutsugeki.kikenOf(nishi, { { x = -220 + 79, z = 60, kind = "Kotai" } })).toBe("Kotai")
	expect(Saishutsugeki.kikenOf(nishi, { { x = -220 + 81, z = 60, kind = "Kotai" } })).toBe(nil)
	expect(Saishutsugeki.kikenOf(nishi, { { x = -220, z = 60 - 89, kind = "Butai" } })).toBe("Butai")
	expect(Saishutsugeki.kikenOf(nishi, { { x = -220, z = 60 - 91, kind = "Butai" } })).toBe(nil)
	-- 体と部隊の両方がいれば、体を理由にする
	expect(Saishutsugeki.kikenOf(nishi, {
		{ x = -220, z = 0, kind = "Butai" },
		{ x = -200, z = 60, kind = "Kotai" },
	})).toBe("Kotai")
end)

test("危険な最寄りの拠点を避け、次に近い安全な拠点を選ぶ", function()
	local list = anzenList()
	-- 西の拠点に敵の部隊（Teki1）が攻め込んでいる
	local kiken: { Saishutsugeki.Kiken } =
		{ { x = -215, z = 55, kind = "Butai" }, { x = -210, z = 70, kind = "Kotai" } }
	expect(Saishutsugeki.chooseKyoten(list, "Mikatagun", -200, 40)).toBe("Nishi")
	expect(Saishutsugeki.chooseKyoten(list, "Mikatagun", -200, 40, kiken)).toBe("MikataHonjin")
	local decision = Saishutsugeki.decide(list, "Mikatagun", -200, 40, kiken)
	expect(decision.kind).toBe("Kyoten")
	expect(decision.kyoten).toBe("MikataHonjin")
	expect(decision.excluded).toEqual({ { id = "Nishi", reason = "Kotai" } })
end)

-- #117 の足場と、立たせる場所まで決める行き先（PM判断 10/18）

-- 平らな地面の面（高さ y）。空きがあり、8方向へ出られる
local function hiraMen(y: number): Saishutsugeki.Men
	return { y = y, normalY = 1, headroom = true, exits = 8 }
end

-- どこでも高さ 0 の平らな地面だけがある足場
local function hiraProbe(): { Saishutsugeki.Men }
	return { hiraMen(0) }
end

test("足場は、傾き・頭上の空き・周りへ出られる向きで立てるかを決める", function()
	expect(Saishutsugeki.menReasonOf(hiraMen(0))).toBe(nil)
	local slope = math.cos(math.rad(Config.Stage.SaishutsugekiAshibaSlope))
	expect(Saishutsugeki.menReasonOf({ y = 0, normalY = slope - 0.01, headroom = true, exits = 8 })).toBe("Slope")
	expect(Saishutsugeki.menReasonOf({ y = 0, normalY = slope + 0.01, headroom = true, exits = 8 })).toBe(nil)
	expect(Saishutsugeki.menReasonOf({ y = 0, normalY = 1, headroom = false, exits = 8 })).toBe("Headroom")
	local exitMin = Config.Stage.SaishutsugekiAshibaExitMin
	expect(Saishutsugeki.menReasonOf({ y = 0, normalY = 1, headroom = true, exits = exitMin - 1 })).toBe("NoExit")
	expect(Saishutsugeki.menReasonOf({ y = 0, normalY = 1, headroom = true, exits = exitMin })).toBe(nil)
	-- 斜めの屋根は棟に沿った2方向しか出られないので外れる
	expect(exitMin > 2).toBe(true)
end)

-- 試験用ステージの本陣の退避地点（本陣の南の外。北を向く）
local function taihiChiten(): { Saishutsugeki.TaihiChitenInput }
	return {
		{ id = "T1", kyoten = "MikataHonjin", x = 0, z = 370, y = 0, facingX = 0, facingZ = -1 },
		{ id = "T2", kyoten = "MikataHonjin", x = -90, z = 350, y = 0, facingX = 0, facingZ = -1 },
	}
end

local function ikisakiInput(kiken: { Saishutsugeki.Kiken }, x: number, z: number): Saishutsugeki.IkisakiInput
	return {
		kyoten = anzenList(),
		gun = "Mikatagun",
		x = x,
		z = z,
		kiken = kiken,
		index = 1,
		teki = { x = 0, z = -280 },
		taihiChiten = taihiChiten(),
		probe = hiraProbe,
	}
end

test(
	"安全な拠点では、出撃した順にずらした位置の足場に、倒れた位置の方を向いて立つ",
	function()
		local ikisaki = Saishutsugeki.ikisaki(ikisakiInput({}, -200, 0))
		expect(ikisaki.kind).toBe("Kyoten")
		expect(ikisaki.kyoten).toBe("Nishi")
		expect(ikisaki.taihi).toBe(nil)
		local spot = ikisaki.spot :: Saishutsugeki.Spot
		expect(near(spot.x, -220 + Saishutsugeki.offsetOf(1)) and near(spot.z, 60) and near(spot.y, 0)).toBe(true)
		-- 倒れた (-200, 0) は北東
		expect(spot.facingX > 0 and spot.facingZ < 0).toBe(true)
	end
)

-- 兵力の帳簿と、倒れた1回の再出撃の手順

test(
	"兵力は予約してから立たせられたときに使い、立たせられなければ予約を取り消す",
	function()
		local chobo = Saishutsugeki.newChobo(2)
		expect(Saishutsugeki.yoyaku(chobo)).toBe(true)
		expect(Saishutsugeki.nokoriOf(chobo)).toBe(1)
		expect(chobo.heiryoku).toBe(2)
		Saishutsugeki.kakutei(chobo)
		expect(chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		expect(Saishutsugeki.yoyaku(chobo)).toBe(true)
		-- 予約している間は、ほかの人が使えない
		expect(Saishutsugeki.yoyaku(chobo)).toBe(false)
		Saishutsugeki.torikeshi(chobo)
		expect(chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		expect(Saishutsugeki.newChobo(-3)).toEqual({ heiryoku = 0, yoyaku = 0 })
	end
)

-- 手順を試すための戦場。phase と行き先は外から変える
type Senjo = {
	phase: string,
	kind: Saishutsugeki.Kind,
	chobo: Saishutsugeki.Chobo,
	chosen: number,
	spawned: { Saishutsugeki.Ikisaki? },
}

local function newSenjo(heiryoku: number): Senjo
	return { phase = "Battle", kind = "Kyoten", chobo = Saishutsugeki.newChobo(heiryoku), chosen = 0, spawned = {} }
end

local function depsOf(
	senjo: Senjo,
	fall: Saishutsugeki.Fall?,
	spawn: (Saishutsugeki.Ikisaki?, (() -> Saishutsugeki.Ikisaki?)?) -> boolean
): Saishutsugeki.FukkiDeps
	return {
		phase = function()
			return senjo.phase
		end,
		member = true,
		fall = fall,
		chobo = senjo.chobo,
		choose = function(): Saishutsugeki.Ikisaki
			senjo.chosen += 1
			return {
				kind = senjo.kind,
				kyoten = if senjo.kind == "Taihi" then "MikataHonjin" else "Nishi",
				taihi = nil,
				spot = { x = 0, y = 0, z = 0, facingX = 0, facingZ = -1 },
				excluded = {},
				taihiExcluded = {},
			}
		end,
		spawn = function(ikisaki, resolve)
			local final = ikisaki
			if resolve then
				final = resolve()
			end
			table.insert(senjo.spawned, final)
			return spawn(final, resolve)
		end,
		lobby = function() end,
	}
end

local BATTLE_FALL: Saishutsugeki.Fall = { phase = "Battle" }

test(
	"指定の拠点からは、相手の軍の物でも敵が近くても出す。退避地点が無ければ退避側から",
	function()
		local input = ikisakiInput({ { x = 0, z = 5, kind = "Kotai" } }, 0, 200)
		input.shitei = "Chuo"
		local ikisaki = Saishutsugeki.ikisaki(input)
		expect({ ikisaki.kind, ikisaki.kyoten, ikisaki.taihi }).toEqual({ "Taihi", "Chuo" })
		expect(ikisaki.spot ~= nil and ikisaki.spot.z < 5).toBe(true)
		local chiten = table.clone((input.taihiChiten :: { Saishutsugeki.TaihiChitenInput })[1])
		chiten.id, chiten.kyoten, chiten.x, chiten.z = "C1", "Chuo", 0, 20
		input.taihiChiten = { chiten }
		expect(Saishutsugeki.ikisaki(input).taihi).toBe("C1")
		-- 指定した拠点が無ければ、今までの決まり
		input.shitei = "Nai"
		expect(Saishutsugeki.ikisaki(input).kyoten == "Chuo").toBe(false)
	end
)

test("立たせられたら兵力を1使い、倒れた記録を消す", function()
	local senjo = newSenjo(3)
	local kekka = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
		return true
	end))
	expect(kekka.kind).toBe("Saishutsugeki")
	expect(kekka.placed and kekka.consumed and kekka.battle).toBe(true)
	expect(kekka.keepFall).toBe(false)
	expect(senjo.chobo).toEqual({ heiryoku = 2, yoyaku = 0 })
end)
