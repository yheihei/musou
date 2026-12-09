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

test("真上から最初に当たる屋根や柵の上ではなく、下の立てる面を選ぶ", function()
	-- 屋根（高さ 10、傾き 30 度、棟に沿った2方向だけ出られる）の下に地面
	local yane: Saishutsugeki.Men = { y = 10, normalY = math.cos(math.rad(30)), headroom = true, exits = 2 }
	expect(Saishutsugeki.ashibaOf({ yane, hiraMen(0) }, 0)).toEqual({ y = 0 })
	-- 柵の上（高さ 6、周りへ下りられない）
	local saku: Saishutsugeki.Men = { y = 6, normalY = 1, headroom = true, exits = 0 }
	expect(Saishutsugeki.ashibaOf({ saku, hiraMen(0) }, 0)).toEqual({ y = 0 })
	-- 目印の高さが屋根に近くても、屋根に立てなければ地面
	expect(Saishutsugeki.ashibaOf({ yane, hiraMen(0) }, 9)).toEqual({ y = 0 })
end)

test(
	"立てる面が複数あれば、目印の高さに一番近い面（同じなら低い面）を選ぶ",
	function()
		-- 平らな屋上（高さ 12）と地面
		expect(Saishutsugeki.ashibaOf({ hiraMen(12), hiraMen(0) }, 0)).toEqual({ y = 0 })
		expect(Saishutsugeki.ashibaOf({ hiraMen(12), hiraMen(0) }, 11)).toEqual({ y = 12 })
		expect(Saishutsugeki.ashibaOf({ hiraMen(4), hiraMen(0) }, 2)).toEqual({ y = 0 })
	end
)

test("立てる面が無ければ、目印の高さに一番近い面の理由を返す", function()
	expect(Saishutsugeki.ashibaOf({}, 0)).toEqual({ reason = "NoGround" })
	-- 柱が立っていて、地面の上に空きが無い（柱の上は下りられない）
	local hashira: Saishutsugeki.Men = { y = 6, normalY = 1, headroom = true, exits = 0 }
	local shita: Saishutsugeki.Men = { y = 0, normalY = 1, headroom = false, exits = 8 }
	expect(Saishutsugeki.ashibaOf({ hashira, shita }, 0)).toEqual({ reason = "Headroom" })
	expect(Saishutsugeki.ashibaOf({ hashira, shita }, 6)).toEqual({ reason = "NoExit" })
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

test(
	"一番近い安全な拠点に立てなければ、足場の理由で外し、次に近い安全な拠点に立つ",
	function()
		local input = ikisakiInput({}, -200, 0)
		-- 西の拠点はどこも柵に囲まれて出られない
		input.probe = function(x: number, _z: number): { Saishutsugeki.Men }
			if x < -150 then
				return { { y = 0, normalY = 1, headroom = true, exits = 0 } }
			end
			return { hiraMen(0) }
		end
		local ikisaki = Saishutsugeki.ikisaki(input)
		expect(ikisaki.kind).toBe("Kyoten")
		expect(ikisaki.kyoten).toBe("MikataHonjin")
		expect(ikisaki.excluded).toEqual({ { id = "Nishi", reason = "NoExit" } })
	end
)

test("ずらした位置に立てなければ、拠点の中心に立つ", function()
	local input = ikisakiInput({}, -200, 0)
	local shift = -220 + Saishutsugeki.offsetOf(1)
	input.probe = function(x: number, _z: number): { Saishutsugeki.Men }
		if math.abs(x - shift) < 1e-6 then
			return {}
		end
		return { hiraMen(2) }
	end
	local ikisaki = Saishutsugeki.ikisaki(input)
	expect(ikisaki.kyoten).toBe("Nishi")
	local spot = ikisaki.spot :: Saishutsugeki.Spot
	expect(near(spot.x, -220) and near(spot.y, 2)).toBe(true)
end)

test(
	"候補がすべて危険なら、安全で立てる退避地点のうち、一番近い敵から一番遠い地点に立つ",
	function()
		local kiken: { Saishutsugeki.Kiken } = {
			{ x = -220, z = 60, kind = "Butai" },
			{ x = 0, z = 230, kind = "Kotai" },
			{ x = 60, z = 260, kind = "Kotai" },
		}
		local ikisaki = Saishutsugeki.ikisaki(ikisakiInput(kiken, -220, 60))
		expect(ikisaki.kind).toBe("Taihi")
		expect(ikisaki.kyoten).toBe("MikataHonjin")
		-- T1（0, 370）は (0, 230) から 140、T2（-90, 350）は (0, 230) から 150。T2 の方が遠い
		expect(ikisaki.taihi).toBe("T2")
		local spot = ikisaki.spot :: Saishutsugeki.Spot
		-- 北を向く目印の右は東。1人目は西へずれる
		expect(near(spot.x, -90 + Saishutsugeki.offsetOf(1)) and near(spot.z, 350)).toBe(true)
		expect(near(spot.facingX, 0) and near(spot.facingZ, -1)).toBe(true)
		expect(ikisaki.taihiExcluded).toEqual({})
	end
)

test("危険な退避地点と立てない退避地点は理由を残して外す", function()
	local kiken: { Saishutsugeki.Kiken } = {
		{ x = -220, z = 60, kind = "Butai" },
		{ x = 0, z = 300, kind = "Kotai" },
	}
	local input = ikisakiInput(kiken, -220, 60)
	-- T2 の辺りは屋根の上しか無い
	input.probe = function(x: number, _z: number): { Saishutsugeki.Men }
		if x < -60 then
			return { { y = 10, normalY = 0.5, headroom = true, exits = 2 } }
		end
		return { hiraMen(0) }
	end
	local ikisaki = Saishutsugeki.ikisaki(input)
	expect(ikisaki.kind).toBe("Taihi")
	-- T1 は (0, 300) から 70 で敵の体の距離 80 の内
	expect(ikisaki.taihiExcluded).toEqual({
		{ id = "T1", reason = "Kotai" },
		{ id = "T2", reason = "Slope" },
	})
	-- 退避地点に立てないので、本陣の退避側（近くの敵の重心の反対の縁）に立つ。敵の体は本陣の南（z 300）にいるので北の縁
	expect(ikisaki.taihi).toBe(nil)
	local spot = ikisaki.spot :: Saishutsugeki.Spot
	expect(near(spot.z, 280 - (55 - Config.Stage.SaishutsugekiTaihiMargin))).toBe(true)
	expect(near(spot.facingX, 0) and near(spot.facingZ, 1)).toBe(true)
end)

test("未実体化の部隊と上忍・首領のデータが近い退避地点も危険として外す", function()
	local kiken: { Saishutsugeki.Kiken } = {
		{ x = -220, z = 60, kind = "Butai" },
		{ x = 0, z = 230, kind = "Kotai" },
		{ x = -90, z = 300, kind = "Butai" },
		{ x = 10, z = 420, kind = "Butai" },
	}
	local ikisaki = Saishutsugeki.ikisaki(ikisakiInput(kiken, -220, 60))
	expect(ikisaki.taihiExcluded).toEqual({
		{ id = "T1", reason = "Butai" },
		{ id = "T2", reason = "Butai" },
	})
	expect(ikisaki.kind).toBe("Taihi")
	expect(ikisaki.taihi).toBe(nil)
end)

test(
	"退避側にも本陣の中心にも立てなければ、立つ場所を決めずに本陣を理由とともに残す",
	function()
		local kiken: { Saishutsugeki.Kiken } = {
			{ x = -220, z = 60, kind = "Butai" },
			{ x = 0, z = 300, kind = "Kotai" },
		}
		local input = ikisakiInput(kiken, -220, 60)
		input.taihiChiten = {}
		input.probe = function(): { Saishutsugeki.Men }
			return {}
		end
		local ikisaki = Saishutsugeki.ikisaki(input)
		expect(ikisaki.kind).toBe("Taihi")
		expect(ikisaki.kyoten).toBe("MikataHonjin")
		expect(ikisaki.spot).toBe(nil)
		expect(ikisaki.taihiExcluded).toEqual({ { id = "MikataHonjin", reason = "NoGround" } })
	end
)

test("ほかの本陣の退避地点は使わない", function()
	local kiken: { Saishutsugeki.Kiken } = {
		{ x = -220, z = 60, kind = "Butai" },
		{ x = 0, z = 230, kind = "Kotai" },
	}
	local input = ikisakiInput(kiken, -220, 60)
	input.taihiChiten = { { id = "X", kyoten = "TekiHonjin", x = 0, z = 380, y = 0, facingX = 0, facingZ = -1 } }
	local ikisaki = Saishutsugeki.ikisaki(input)
	expect(ikisaki.kind).toBe("Taihi")
	expect(ikisaki.taihi).toBe(nil)
	expect(ikisaki.taihiExcluded).toEqual({})
end)

test(
	"本陣が無ければ危険な拠点のうち立てる一番近い拠点、つながった拠点が無ければ行き先なし",
	function()
		local input = ikisakiInput({ { x = -220, z = 60, kind = "Kotai" } }, 0, 0)
		input.kyoten[1].gun = "Tekigun"
		local kiken = Saishutsugeki.ikisaki(input)
		expect(kiken.kind).toBe("Kiken")
		expect(kiken.kyoten).toBe("Nishi")
		expect(kiken.spot ~= nil).toBe(true)
		input.kyoten[2].connected = false
		local none = Saishutsugeki.ikisaki(input)
		expect(none.kind).toBe("None")
		expect(none.spot).toBe(nil)
	end
)

test("足場を調べないときは、目印の高さに立つ", function()
	local input = ikisakiInput({}, -200, 0)
	input.probe = nil
	input.kyoten[2].y = 7
	local spot = Saishutsugeki.ikisaki(input).spot :: Saishutsugeki.Spot
	expect(near(spot.y, 7)).toBe(true)
end)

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

test("地面が無いか配置に失敗したら兵力を使わず、倒れた記録を残す", function()
	local senjo = newSenjo(3)
	local kekka = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
		return false
	end))
	expect(kekka.placed).toBe(false)
	expect(kekka.consumed).toBe(false)
	expect(kekka.keepFall).toBe(true)
	expect(senjo.chobo).toEqual({ heiryoku = 3, yoyaku = 0 })
end)

test("失敗の後の呼び直しで立たせられたら、兵力は合わせて1回だけ使う", function()
	local senjo = newSenjo(3)
	local fall: Saishutsugeki.Fall? = BATTLE_FALL
	local results = { false, false, true }
	local tries = 0
	for _ = 1, 3 do
		local kekka = Saishutsugeki.fukki(depsOf(senjo, fall, function()
			tries += 1
			return results[tries]
		end))
		if not kekka.keepFall then
			fall = nil
		end
	end
	expect(tries).toBe(3)
	expect(fall).toBe(nil)
	expect(senjo.chobo).toEqual({ heiryoku = 2, yoyaku = 0 })
	-- 記録を使い切った後の呼び直し（立たせた体が奈落に落ちたなど）は、兵力を使わない
	local again = Saishutsugeki.fukki(depsOf(senjo, nil, function()
		return true
	end))
	expect(again.consumed).toBe(false)
	expect(senjo.chobo.heiryoku).toBe(2)
end)

test("読み込みの間に拠点の所有や安全が変われば、選び直した行き先に出る", function()
	local senjo = newSenjo(3)
	local kekka = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function(final)
		return final ~= nil
	end))
	expect(kekka.ikisaki and kekka.ikisaki.kind).toBe("Kyoten")
	-- 1回目に選んだ後、読み込みの間に西が奪われて、候補がすべて危険になった
	local changed = newSenjo(3)
	local deps = depsOf(changed, BATTLE_FALL, function(final)
		return final ~= nil
	end)
	local choose = deps.choose
	deps.choose = function()
		local first = choose()
		changed.kind = "Taihi"
		return first
	end
	local moved = Saishutsugeki.fukki(deps)
	expect(changed.chosen).toBe(2)
	expect(moved.ikisaki and moved.ikisaki.kind).toBe("Taihi")
	expect(changed.spawned[1] and changed.spawned[1].kind).toBe("Taihi")
	expect(changed.chobo).toEqual({ heiryoku = 2, yoyaku = 0 })
end)

test("読み込みの間に決着したら、出撃地点から出して兵力を使わない", function()
	local senjo = newSenjo(3)
	local kekka = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
		return true
	end))
	expect(kekka.consumed).toBe(true)
	local ended = newSenjo(3)
	local deps = depsOf(ended, BATTLE_FALL, function()
		return true
	end)
	local spawn = deps.spawn
	deps.spawn = function(ikisaki, resolve)
		-- 周りを読み込む間に本陣が落ちて負けた
		ended.phase = "EndScene"
		return spawn(ikisaki, resolve)
	end
	local result = Saishutsugeki.fukki(deps)
	expect(result.placed).toBe(true)
	expect(result.battle).toBe(false)
	expect(result.consumed).toBe(false)
	expect(result.ikisaki).toBe(nil)
	expect(ended.spawned).toEqual({})
	expect(ended.chobo).toEqual({ heiryoku = 3, yoyaku = 0 })
end)

test("兵力0なら出現し直させず、倒れた記録を残す（負けの判定を先に）", function()
	local senjo = newSenjo(0)
	local called = false
	local kekka = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
		called = true
		return true
	end))
	expect(kekka.kind).toBe("Zero")
	expect(called).toBe(false)
	expect(kekka.keepFall).toBe(true)
end)

test(
	"ソロの初回死亡敗北の戦いでは、戦闘のフェーズで倒れた人を出現し直させず、兵力を使わない（負けの判定に任せる）",
	function()
		local senjo = newSenjo(3)
		local called = false
		local deps = depsOf(senjo, BATTLE_FALL, function()
			called = true
			return true
		end)
		deps.soloShibo = true
		local kekka = Saishutsugeki.fukki(deps)
		expect(kekka.kind).toBe("SoloShibo")
		expect(kekka.placed).toBe(false)
		expect(kekka.consumed).toBe(false)
		expect(kekka.keepFall).toBe(true)
		expect(called).toBe(false)
		expect(senjo.chosen).toBe(0)
		expect(senjo.chobo).toEqual({ heiryoku = 3, yoyaku = 0 })
		-- 兵力0でも、兵力0の負け（Zero）ではなくソロの負けに任せる
		local zero = newSenjo(0)
		local zeroDeps = depsOf(zero, BATTLE_FALL, function()
			return true
		end)
		zeroDeps.soloShibo = true
		expect(Saishutsugeki.fukki(zeroDeps).kind).toBe("SoloShibo")
	end
)

test(
	"ソロの初回死亡敗北の戦いでも、決着した後は出撃地点へ出し、戦闘の外で倒れた人と倒れていない移動は兵力を使わずに出す",
	function()
		-- 負けが決まってリザルトになった後の呼び出し
		local ended = newSenjo(3)
		ended.phase = "Result"
		local endedDeps = depsOf(ended, BATTLE_FALL, function()
			return true
		end)
		endedDeps.soloShibo = true
		local shutsugeki = Saishutsugeki.fukki(endedDeps)
		expect(shutsugeki.kind).toBe("Shutsugeki")
		expect(shutsugeki.placed).toBe(true)
		expect(shutsugeki.keepFall).toBe(false)
		-- 開始のイベントシーンで倒れ、戦闘のフェーズに入ってから出現し直す
		local scene = newSenjo(3)
		local sceneDeps = depsOf(scene, { phase = "StartScene" }, function()
			return true
		end)
		sceneDeps.soloShibo = true
		local fromScene = Saishutsugeki.fukki(sceneDeps)
		expect(fromScene.kind).toBe("Saishutsugeki")
		expect(fromScene.consumed).toBe(false)
		-- 倒れた記録の無い呼び出し（体が消えたなど、倒れていない移動）
		local moved = newSenjo(3)
		local movedDeps = depsOf(moved, nil, function()
			return true
		end)
		movedDeps.soloShibo = true
		local relocated = Saishutsugeki.fukki(movedDeps)
		expect(relocated.kind).toBe("Saishutsugeki")
		expect(relocated.consumed).toBe(false)
		expect(moved.chobo).toEqual({ heiryoku = 3, yoyaku = 0 })
	end
)

test(
	"残り1の兵力で同時に倒れた2人は、1人目の予約の間は2人目を兵力0にせず待たせ、1人目が使ったら兵力0になる",
	function()
		local senjo = newSenjo(1)
		local second: Saishutsugeki.FukkiKekka? = nil
		local secondSpawned = false
		local first = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			-- 1人目が周りを読み込んでいる間に、2人目が倒れて再出撃を始める
			second = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
				secondSpawned = true
				return true
			end))
			-- 表示の兵力は1のまま（予約はまだ使っていない）
			expect(senjo.chobo).toEqual({ heiryoku = 1, yoyaku = 1 })
			return true
		end))
		expect(first.consumed).toBe(true)
		expect(first.reserved).toBe(true)
		local waited = second :: Saishutsugeki.FukkiKekka
		expect(waited.kind).toBe("YoyakuMachi")
		expect(waited.placed or waited.consumed or waited.reserved).toBe(false)
		expect(waited.keepFall).toBe(true)
		expect(secondSpawned).toBe(false)
		expect(senjo.chosen).toBe(2)
		expect(senjo.chobo).toEqual({ heiryoku = 0, yoyaku = 0 })
		-- 予約が解けたので判定し直すと、兵力0（表示の兵力も0で、負けの理由と食い違わない）
		local again = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			secondSpawned = true
			return true
		end))
		expect(again.kind).toBe("Zero")
		expect(secondSpawned).toBe(false)
		expect(senjo.chobo.heiryoku).toBe(0)
	end
)

test(
	"1人目が出現し直せなければ（退出を含む）、予約は戻り、待っていた2人目が使い、合わせて1回だけ使う",
	function()
		local senjo = newSenjo(1)
		local second: Saishutsugeki.FukkiKekka? = nil
		local first = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			second = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
				return true
			end))
			-- 読み込みの間に1人目が抜けたか、立てる地面が無かった
			return false
		end))
		expect(first.consumed).toBe(false)
		expect(first.reserved).toBe(true)
		expect(second and second.kind).toBe("YoyakuMachi")
		expect(senjo.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		-- 判定し直すと、2人目が残りの1を使って出る
		local again = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			return true
		end))
		expect(again.consumed).toBe(true)
		expect(senjo.chobo).toEqual({ heiryoku = 0, yoyaku = 0 })
		-- 1人目の呼び直しは、予約の残りが無いので兵力0（無料の再出撃と二重の割り当てをしない）
		local firstAgain = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			return true
		end))
		expect(firstAgain.kind).toBe("Zero")
		expect(senjo.chobo).toEqual({ heiryoku = 0, yoyaku = 0 })
	end
)

test(
	"予約の間に決着したら、1人目は兵力を使わず、待っていた2人目も兵力を使わずに出撃地点へ出る",
	function()
		local senjo = newSenjo(1)
		local second: Saishutsugeki.FukkiKekka? = nil
		local deps = depsOf(senjo, BATTLE_FALL, function()
			return true
		end)
		local spawn = deps.spawn
		deps.spawn = function(ikisaki, resolve)
			second = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
				return true
			end))
			-- 周りを読み込む間に本陣が落ちて負けた
			senjo.phase = "EndScene"
			return spawn(ikisaki, resolve)
		end
		local first = Saishutsugeki.fukki(deps)
		expect(second and second.kind).toBe("YoyakuMachi")
		expect(first.battle).toBe(false)
		expect(first.consumed).toBe(false)
		expect(senjo.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		local after = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			return true
		end))
		expect(after.kind).toBe("Shutsugeki")
		expect(after.consumed).toBe(false)
		expect(senjo.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
	end
)

test(
	"予約の間に出撃し直して別の試合になったら、前の試合の予約で新しい試合の行き先へ出ず、どちらの兵力も使わない",
	function()
		local old = newSenjo(1)
		local current = old
		local deps = depsOf(old, BATTLE_FALL, function()
			return true
		end)
		deps.same = function()
			return current == old
		end
		local spawn = deps.spawn
		deps.spawn = function(ikisaki, resolve)
			-- 読み込みの間に、ロビーへ戻って同じステージへ出撃し直し、新しい試合の戦闘のフェーズになった
			current = newSenjo(1)
			return spawn(ikisaki, resolve)
		end
		local kekka = Saishutsugeki.fukki(deps)
		expect(kekka.battle).toBe(false)
		expect(kekka.consumed).toBe(false)
		expect(kekka.ikisaki).toBe(nil)
		expect(old.spawned).toEqual({})
		expect(old.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		expect(current.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		-- 出現し直した後に別の試合になったときも使わない
		local late = newSenjo(1)
		local lateCurrent = late
		local lateDeps = depsOf(late, BATTLE_FALL, function()
			lateCurrent = newSenjo(1)
			return true
		end)
		lateDeps.same = function()
			return lateCurrent == late
		end
		local lateKekka = Saishutsugeki.fukki(lateDeps)
		expect(lateKekka.battle).toBe(false)
		expect(lateKekka.consumed).toBe(false)
		expect(late.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
	end
)

test(
	"行き先を選ぶか出現し直すがエラーになったら、予約を取り消してエラーを返す",
	function()
		local senjo = newSenjo(1)
		local deps = depsOf(senjo, BATTLE_FALL, function()
			error("読み込みに失敗")
		end)
		local ok = pcall(Saishutsugeki.fukki, deps)
		expect(ok).toBe(false)
		expect(senjo.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		local chooseDeps = depsOf(senjo, BATTLE_FALL, function()
			return true
		end)
		chooseDeps.choose = function(): Saishutsugeki.Ikisaki
			error("行き先を選べない")
		end
		expect((pcall(Saishutsugeki.fukki, chooseDeps))).toBe(false)
		expect(senjo.chobo).toEqual({ heiryoku = 1, yoyaku = 0 })
		-- 取り消した後は、ほかの人が使える
		local nextKekka = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			return true
		end))
		expect(nextKekka.consumed).toBe(true)
	end
)

test(
	"予約が解けたら、同じ帳簿を待っていた人だけを戦闘のフェーズのうちに判定し直し、前の試合の待ちは外す",
	function()
		local chobo = Saishutsugeki.newChobo(1)
		local previous = Saishutsugeki.newChobo(3)
		local machi: { [string]: Saishutsugeki.Chobo } = { A = chobo, B = chobo, C = previous }
		-- 決着した後は外さない（フェーズが替わったときに呼ぶ側が出す）
		expect(Saishutsugeki.machiKaijo(machi, chobo, "EndScene")).toEqual({})
		expect(machi.A).toBe(chobo)
		local kaijo = Saishutsugeki.machiKaijo(machi, chobo, "Battle")
		table.sort(kaijo)
		expect(kaijo).toEqual({ "A", "B" })
		expect(next(machi)).toBe(nil)
		-- 出撃し直して帳簿が替わった後は、前の帳簿を待っていた人を判定し直さない
		local stale: { [string]: Saishutsugeki.Chobo } = { A = previous }
		expect(Saishutsugeki.machiKaijo(stale, chobo, "Battle")).toEqual({})
		expect(next(stale)).toBe(nil)
		-- 帳簿の無い戦い（ソロの初回死亡敗北・ロビー）でも、前の帳簿の待ちは返さない
		local noChobo: { [string]: Saishutsugeki.Chobo } = { A = chobo }
		expect(Saishutsugeki.machiKaijo(noChobo, nil, "Battle")).toEqual({})
	end
)

test(
	"戦闘のフェーズの外では兵力を使わずに出撃地点へ、ロビーとメンバーでない人はロビーへ",
	function()
		local senjo = newSenjo(3)
		senjo.phase = "Result"
		local shutsugeki = Saishutsugeki.fukki(depsOf(senjo, BATTLE_FALL, function()
			return true
		end))
		expect(shutsugeki.kind).toBe("Shutsugeki")
		expect(shutsugeki.consumed).toBe(false)
		expect(senjo.chosen).toBe(0)
		senjo.phase = "Battle"
		local deps = depsOf(senjo, BATTLE_FALL, function()
			return true
		end)
		local lobby = false
		deps.member = false
		deps.lobby = function()
			lobby = true
		end
		expect(Saishutsugeki.fukki(deps).kind).toBe("Lobby")
		expect(lobby).toBe(true)
		expect(senjo.chobo.heiryoku).toBe(3)
	end
)

test("保護の残りは 0.1 秒単位で切り上げて出し、切れたら消す", function()
	expect(Saishutsugeki.hogoTextOf(3)).toBe("再出撃保護中 3.0秒")
	expect(Saishutsugeki.hogoTextOf(3, false)).toBe("再出撃保護中 3.0秒")
	expect(Saishutsugeki.hogoTextOf(2.71, true)).toBe("保護中 2.8秒")
	expect(Saishutsugeki.hogoTextOf(0, true)).toBe(nil)
	expect(Saishutsugeki.hogoTextOf(2.71)).toBe("再出撃保護中 2.8秒")
	expect(Saishutsugeki.hogoTextOf(0.01)).toBe("再出撃保護中 0.1秒")
	expect(Saishutsugeki.hogoTextOf(0)).toBe(nil)
	expect(Saishutsugeki.hogoTextOf(-1)).toBe(nil)
	expect(Saishutsugeki.hogoTextOf(0 / 0)).toBe(nil)
	expect(Saishutsugeki.HOGO_KAIJO_TEXT).toBe("攻撃・奥義・秘計を使うと解除")
end)

test(
	"英語の時、保護の外れる条件の札は英語で、体力の枠の上の欄に収まる長さ（#459）",
	function()
		local Moji = require("./Moji")
		Moji.setGengo("en")
		local en = Saishutsugeki.hogoKaijoText()
		Moji.setGengo(Moji.KITEI)
		-- 日本語の文字（3 バイトの UTF-8）が残らない
		expect(string.find(en, "[\227-\233]")).toBe(nil)
		expect(en).toBe("Ends on attack, Ougi, or stratagem")
		-- 欄は 268px・14px で折り返さない。Studio の iphone_14 で約 225px（前の 51 字の訳は約 335px で超えた）。字数で見張る
		expect(#en <= 36).toBe(true)
		expect(Saishutsugeki.hogoKaijoText()).toBe(Saishutsugeki.HOGO_KAIJO_TEXT)
	end
)
