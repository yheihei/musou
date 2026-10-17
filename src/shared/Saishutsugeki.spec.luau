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

test("相手の軍の拠点は、近くても選ばない", function()
	expect(Saishutsugeki.chooseKyoten(kyotenList(), "Mikatagun", 0, -270)).toBe("Nishi")
	expect(Saishutsugeki.chooseKyoten(kyotenList(), "Tekigun", 0, 270)).toBe("Chuo")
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

test("同じ距離なら一覧の先の拠点を選ぶ", function()
	local list: { Saishutsugeki.KyotenInput } = {
		{ id = "A", gun = "Mikatagun", connected = true, x = -10, z = 0 },
		{ id = "B", gun = "Mikatagun", connected = true, x = 10, z = 0 },
	}
	expect(Saishutsugeki.chooseKyoten(list, "Mikatagun", 0, 0)).toBe("A")
end)

test("拠点の中では、出撃した順に間隔をあけて並べ、上限人数で一回りする", function()
	expect(Saishutsugeki.offsetOf(1, 6, 4)).toBe(-9)
	expect(Saishutsugeki.offsetOf(2, 6, 4)).toBe(-3)
	expect(Saishutsugeki.offsetOf(3, 6, 4)).toBe(3)
	expect(Saishutsugeki.offsetOf(4, 6, 4)).toBe(9)
	expect(Saishutsugeki.offsetOf(5, 6, 4)).toBe(-9)
	expect(Saishutsugeki.offsetOf(1, 6, 1)).toBe(0)
	expect(Saishutsugeki.offsetOf(1)).toBe(-1.5 * Config.Stage.SaishutsugekiSpacing)
end)

test("兵力は1ずつ使い、0 になったら使えない", function()
	expect({ Saishutsugeki.consume(2) }).toEqual({ true, 1 })
	expect({ Saishutsugeki.consume(1) }).toEqual({ true, 0 })
	expect({ Saishutsugeki.consume(0) }).toEqual({ false, 0 })
	expect(Config.Stage.Heiryoku > 0).toBe(true)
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

test("危険の距離は、敵軍の体が狙う距離と、それに部隊の広がりを足した値", function()
	expect(Config.Stage.SaishutsugekiKiken).toBe(Config.EnemyAI.AggroRange)
	expect(Config.Stage.SaishutsugekiButaiKiken).toBe(Config.EnemyAI.AggroRange + Config.GeninKotai.Spread)
	expect(Config.Stage.SaishutsugekiHogo > 0 and Config.Stage.SaishutsugekiHogo <= 3).toBe(true)
end)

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

test("交戦中の拠点も、近くに敵がいなくても選ばない", function()
	local list = anzenList()
	list[2].kosen = true
	local decision = Saishutsugeki.decide(list, "Mikatagun", -220, 60, {})
	expect(decision.kind).toBe("Kyoten")
	expect(decision.kyoten).toBe("MikataHonjin")
	expect(decision.excluded).toEqual({ { id = "Nishi", reason = "Kosen" } })
end)

test("候補がすべて危険なら、味方軍の本陣の退避側から出す（負けにしない）", function()
	local list = anzenList()
	local kiken: { Saishutsugeki.Kiken } = {
		{ x = -220, z = 60, kind = "Butai" },
		{ x = 0, z = 230, kind = "Kotai" },
	}
	local decision = Saishutsugeki.decide(list, "Mikatagun", -220, 60, kiken)
	expect(decision.kind).toBe("Taihi")
	expect(decision.kyoten).toBe("MikataHonjin")
	expect(decision.excluded).toEqual({
		{ id = "MikataHonjin", reason = "Kotai" },
		{ id = "Nishi", reason = "Butai" },
	})
end)

test(
	"退避できる味方軍の本陣が無ければ、危険な候補のうち一番近い拠点から出す",
	function()
		local list = anzenList()
		list[1].gun = "Tekigun"
		local decision = Saishutsugeki.decide(list, "Mikatagun", 0, 0, { { x = -220, z = 60, kind = "Kotai" } })
		expect(decision.kind).toBe("Kiken")
		expect(decision.kyoten).toBe("Nishi")
	end
)

test("つながった味方軍の拠点が無ければ、行き先は無い", function()
	local list = anzenList()
	list[1].gun = "Tekigun"
	list[2].connected = false
	local decision = Saishutsugeki.decide(list, "Mikatagun", 0, 0, {})
	expect(decision.kind).toBe("None")
	expect(decision.kyoten).toBe(nil)
end)

test("退避側は、近くの敵の重心から一番遠い本陣の縁の手前で、敵の側を向く", function()
	local honjin = anzenList()[1]
	local margin = Config.Stage.SaishutsugekiTaihiMargin
	-- 敵が本陣の北にいれば、南の縁（中心から 55 - 4）。1人目は縁に沿って東西にずらす
	local spot = Saishutsugeki.taihiOf(honjin, { { x = 0, z = 200, kind = "Butai" } }, 1)
	expect(near(spot.z, 280 + 55 - margin)).toBe(true)
	expect(near(spot.x, -Saishutsugeki.offsetOf(1))).toBe(true)
	expect(near(spot.facingX, 0) and near(spot.facingZ, -1)).toBe(true)
	-- 敵が本陣の東にいれば、西の縁
	local west = Saishutsugeki.taihiOf(honjin, { { x = 100, z = 280, kind = "Kotai" } }, 1)
	expect(near(west.x, -(55 - margin))).toBe(true)
	expect(near(west.facingX, 1) and near(west.facingZ, 0)).toBe(true)
	-- 斜め（北東）の敵からは、南西の角へ。範囲の外へは出ない
	local corner = Saishutsugeki.taihiOf(honjin, { { x = 50, z = 230, kind = "Kotai" } }, 4)
	expect(corner.x >= -(55 - margin) - 1e-6 and corner.x <= 55 - margin + 1e-6).toBe(true)
	expect(corner.z >= 280 - (55 - margin) - 1e-6 and corner.z <= 280 + 55 - margin + 1e-6).toBe(true)
	expect(corner.x < 0 and corner.z > 280).toBe(true)
end)

test(
	"近くに敵がいなければ相手の本陣の反対側、それも無ければ範囲の後ろへ退避する",
	function()
		local honjin = anzenList()[1]
		local margin = Config.Stage.SaishutsugekiTaihiMargin
		-- 遠い敵（TaihiSearch の外）は数えない
		local far = Saishutsugeki.taihiOf(honjin, { { x = 0, z = -400, kind = "Butai" } }, 2, { x = 0, z = -280 })
		expect(near(far.z, 280 + 55 - margin)).toBe(true)
		local back = Saishutsugeki.taihiOf(honjin, {}, 2)
		expect(near(back.z, 280 + 55 - margin)).toBe(true)
		-- 向きが東（90 度）の本陣の後ろは西
		local turned = table.clone(honjin)
		turned.yaw = 90
		local west = Saishutsugeki.taihiOf(turned, {}, 2)
		expect(near(west.x, -(55 - margin)) and near(west.facingX, 1)).toBe(true)
	end
)

test("退避側で並べる位置は、範囲に収める", function()
	local honjin = anzenList()[1]
	honjin.sizeX = 8
	honjin.sizeZ = 8
	for index = 1, 4 do
		local spot = Saishutsugeki.taihiOf(honjin, { { x = 0, z = 200, kind = "Butai" } }, index)
		expect(math.abs(spot.x) <= 4 - Config.Stage.SaishutsugekiTaihiMargin + 1e-6).toBe(true)
		expect(math.abs(spot.z - 280) <= 4 - Config.Stage.SaishutsugekiTaihiMargin + 1e-6).toBe(true)
	end
end)
