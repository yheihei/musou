--!strict
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local MichiShoheki = require("./MichiShoheki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、計算の引数を固定する
local PARAMS: Kotaisen.Params = {
	SearchRange = 40,
	KeepRange = 50,
	GiveUp = 6,
	MaxPerAite = 1,
	Damage = 3,
	GunStrength = { Mikatagun = 1, Tekigun = 1 },
	AttackInterval = 1.5,
	AttackRandom = 1,
	AggroRange = 15,
}

local KOSEN: Kosen.Params = {
	StartDistance = 30,
	Zensenhaba = 10,
	ReserveWeight = 0.5,
	ShikiEffect = 0.01,
	ShikiHoseiMin = 0.5,
	ShikiHoseiMax = 1.5,
	LossRate = 0.1,
	MaxStep = 0.5,
	GunStrength = { Mikatagun = 0.9, Tekigun = 1 },
	JoninPower = 0.5,
	JoninShikiThreshold = 20,
}

-- 下忍の攻撃が届く距離と歩く速さ（Config.luau の Genin 節と同じ値）
local ATTACK_RANGE = 4.5
local WALK_SPEED = 12

local function side(heisu: number, shiki: number?): Kosen.Side
	return { heisu = heisu, shiki = shiki or 50 }
end

local function kotai(deteiru: number, kirikomi: number): Kotaisen.Kotai
	return { deteiru = deteiru, kirikomi = kirikomi }
end

-- 個体どうしの戦いの小さな模擬。jibun が相手を選び、近づき、届けば攻撃の間隔ごとに斬る。
-- 相手が倒れたら候補から外す（体力は1体 30）。dt 秒ずつ steps 回進め、選んだ相手の順を返す
type Teki = { id: string, x: number, z: number, hp: number }
local function simulate(start: Kotaisen.Point, teki: { Teki }, steps: number, dt: number): { string }
	local jibun = start
	local order: { string } = {}
	local aite: Teki? = nil
	local machi = 0
	local nextAttack = 0
	local now = 0
	for _ = 1, steps do
		now += dt
		machi += dt
		local current = aite
		if not (current and current.hp > 0 and Kotaisen.tsuzukeru(jibun, current, machi, nil, PARAMS)) then
			local kouho: { Kotaisen.Kouho } = {}
			local byId: { [string]: Teki } = {}
			for _, item in teki do
				if item.hp > 0 then
					table.insert(kouho, { id = item.id, x = item.x, z = item.z })
					byId[item.id] = item
				end
			end
			local id = Kotaisen.erabu(jibun, kouho, {}, nil, nil, PARAMS)
			aite = if id then byId[id] else nil
			machi = 0
			if id then
				table.insert(order, id)
			end
		end
		local target = aite
		if target then
			if Kotaisen.todoku(jibun, target, ATTACK_RANGE, nil) then
				machi = 0
				if now >= nextAttack then
					target.hp -= Kotaisen.damage(side(30), side(30), PARAMS, KOSEN)
					nextAttack = now + PARAMS.AttackInterval
				end
			else
				-- 相手の手前（届く距離より少し内側）まで歩く
				local dx, dz = target.x - jibun.x, target.z - jibun.z
				local length = math.sqrt(dx * dx + dz * dz)
				local move = math.min(WALK_SPEED * dt, length - (ATTACK_RANGE - 1))
				jibun = { x = jibun.x + dx / length * move, z = jibun.z + dz / length * move }
			end
		end
	end
	return order
end

test("近くの敵の個体へ歩いて斬り合い、倒したら次の敵の個体へ移る", function()
	local teki: { Teki } = {
		{ id = "Genin1", x = 12, z = 0, hp = 30 },
		{ id = "Genin2", x = 25, z = 8, hp = 30 },
		-- 探す距離（40）より遠い個体は選ばない
		{ id = "Genin3", x = 100, z = 0, hp = 30 },
	}
	local order = simulate({ x = 0, z = 0 }, teki, 200, 0.25)
	expect(#order).toBe(2)
	expect(order[1]).toBe("Genin1")
	expect(order[2]).toBe("Genin2")
	expect(teki[1].hp <= 0).toBe(true)
	expect(teki[2].hp <= 0).toBe(true)
	expect(teki[3].hp).toBe(30)
end)

test("選んだ相手は、ほかの個体がもっと近くに来ても倒れるまで取り替えない", function()
	local jibun = { x = 0, z = 0 }
	expect(Kotaisen.erabu(jibun, { { id = "Genin1", x = 10, z = 0 } }, {}, nil, nil, PARAMS)).toBe("Genin1")
	-- 別の個体が近づいても、今の相手が続ける距離の中にいて GiveUp 秒の前なら続ける（tsuzukeru は今の相手しか見ない）
	expect(Kotaisen.tsuzukeru(jibun, { x = 10, z = 0 }, 2, nil, PARAMS)).toBe(true)
	-- 倒れた（候補から消えた）ら続けない
	expect(Kotaisen.tsuzukeru(jibun, nil, 0, nil, PARAMS)).toBe(false)
end)

test(
	"離れた・GiveUp 秒近づけなかった相手は選び直し、近づけなかった相手は外して選ぶ",
	function()
		local jibun = { x = 0, z = 0 }
		expect(Kotaisen.tsuzukeru(jibun, { x = 51, z = 0 }, 0, nil, PARAMS)).toBe(false)
		expect(Kotaisen.tsuzukeru(jibun, { x = 45, z = 0 }, 0, nil, PARAMS)).toBe(true)
		expect(Kotaisen.tsuzukeru(jibun, { x = 10, z = 0 }, 6.1, nil, PARAMS)).toBe(false)
		local kouho = { { id = "Genin1", x = 10, z = 0 }, { id = "Genin2", x = 20, z = 0 } }
		expect(Kotaisen.erabu(jibun, kouho, {}, nil, nil, PARAMS, "Genin1")).toBe("Genin2")
	end
)

test(
	"1体の相手は MaxPerAite 体までしか狙わず、自分を狙う相手は先に選んで斬り合いの組にする（ほかに狙われていれば選ばない）",
	function()
		local jibun = { x = 0, z = 0 }
		local kouho = { { id = "Genin1", x = 10, z = 0 }, { id = "Genin2", x = 20, z = 0 } }
		expect(Kotaisen.erabu(jibun, kouho, {}, nil, nil, PARAMS)).toBe("Genin1")
		-- Genin1 をほかの個体が狙っていれば、遠い Genin2 を選ぶ
		expect(Kotaisen.erabu(jibun, kouho, { Genin1 = 1 }, nil, nil, PARAMS)).toBe("Genin2")
		-- 全員が狙われていれば相手を持たない（控えて交戦の計算に入る）
		expect(Kotaisen.erabu(jibun, kouho, { Genin1 = 1, Genin2 = 1 }, nil, nil, PARAMS)).toBe(nil)
		-- 自分を狙っている Genin2 は、遠くても先に選ぶ
		expect(Kotaisen.erabu(jibun, kouho, {}, { Genin2 = true }, nil, PARAMS)).toBe("Genin2")
		-- 自分を狙っていても、ほかの個体がもう狙っていれば選ばず、空いている近い Genin1 を選ぶ（2体で1体を囲まない）
		expect(Kotaisen.erabu(jibun, kouho, { Genin2 = 1 }, { Genin2 = true }, nil, PARAMS)).toBe("Genin1")
		expect(Kotaisen.erabu(jibun, kouho, { Genin1 = 1, Genin2 = 1 }, { Genin2 = true }, nil, PARAMS)).toBe(nil)
	end
)

test(
	"道の障壁の壁の向こうの相手は、近くても選ばず、届く距離でも攻撃しない",
	function()
		-- 南の拠点 K1 (0, 0) と北の拠点 K2 (0, -300) を、東の経由点 (100, -150) で曲がる幅 10 の道でつなぐ。
		-- 曲がり角の内側（道の外）を挟んだ2つの区間の上の個体は、壁越しになる
		local hani = MichiShoheki.build({
			kyoten = {
				{ id = "K1", x = 0, z = 0, sizeX = 80, sizeZ = 80 },
				{ id = "K2", x = 0, z = -300, sizeX = 80, sizeZ = 80 },
			},
			tsunagari = { { kyotenA = "K1", kyotenB = "K2", keiyuten = { { x = 100, z = -150 } } } },
			shutsugeki = {},
			taihi = {},
			rakuseki = {},
		}, {
			MichiHaba = 10,
			KyotenYoyu = 2,
			AshibaYoyu = 8,
			AshibaHaba = 24,
			SebameHaba = 28,
			SebameAtsusa = 8,
			Atsusa = 4,
		})
		local function mitooshi(ax: number, az: number, bx: number, bz: number): boolean
			return MichiShoheki.segmentClear(hani, ax, az, bx, bz, 0)
		end
		local function along(from: Kotaisen.Point, to: Kotaisen.Point, distance: number): Kotaisen.Point
			local dx, dz = to.x - from.x, to.z - from.z
			local length = math.sqrt(dx * dx + dz * dz)
			return { x = from.x + dx / length * distance, z = from.z + dz / length * distance }
		end
		-- 曲がり角から手前の区間を 20 戻った位置。壁越しの相手は先の区間の 20 先（距離 33）、見通せる相手は手前の区間の 38 先
		local bend = { x = 100, z = -150 }
		local jibun = along(bend, { x = 0, z = 0 }, 20)
		local kabegoshi = along(bend, { x = 0, z = -300 }, 20)
		local mieru = along(bend, { x = 0, z = 0 }, 58)
		expect(MichiShoheki.contains(hani, jibun.x, jibun.z, 0)).toBe(true)
		expect(MichiShoheki.contains(hani, kabegoshi.x, kabegoshi.z, 0)).toBe(true)
		expect(mitooshi(jibun.x, jibun.z, kabegoshi.x, kabegoshi.z)).toBe(false)
		local kouho = {
			{ id = "Kabegoshi", x = kabegoshi.x, z = kabegoshi.z },
			{ id = "Mieru", x = mieru.x, z = mieru.z },
		}
		-- 壁が無ければ近い方を選ぶ
		expect(Kotaisen.erabu(jibun, kouho, {}, nil, nil, PARAMS)).toBe("Kabegoshi")
		expect(Kotaisen.erabu(jibun, kouho, {}, nil, mitooshi, PARAMS)).toBe("Mieru")
		-- 壁越しにしか相手がいなければ、自分を狙っていても選ばない
		expect(Kotaisen.erabu(jibun, { kouho[1] }, {}, { Kabegoshi = true }, mitooshi, PARAMS)).toBe(nil)
		-- 選んでいた相手が壁の向こうに回ったら続けない
		expect(Kotaisen.tsuzukeru(jibun, kabegoshi, 0, mitooshi, PARAMS)).toBe(false)
		-- 届く距離の中でも、壁越しなら攻撃は当たらない
		expect(Kotaisen.todoku(jibun, kabegoshi, 50, mitooshi)).toBe(false)
		expect(Kotaisen.todoku(jibun, kabegoshi, 50, nil)).toBe(true)
	end
)

test(
	"個体どうしのダメージには、side の軍の強さと、交戦の押す力と同じ支配エリア・士気の差の倍率を掛ける",
	function()
		expect(Kotaisen.damage(side(30), side(30), PARAMS, KOSEN)).toBe(3)
		local mikata: Kosen.Side = { heisu = 30, shiki = 50, strength = 0.9, shihaiArea = 1.2 }
		expect(math.abs(Kotaisen.damage(mikata, side(30), PARAMS, KOSEN) - 3 * 0.9 * 1.2) < 1e-9).toBe(true)
		-- 士気の差 20 で 1.2 倍、兵数は効かない
		expect(math.abs(Kotaisen.damage(side(5, 70), side(30, 50), PARAMS, KOSEN) - 3 * 1.2) < 1e-9).toBe(true)
	end
)

-- 部隊の片側の様子を、交戦の計算（ButaiService の sideOf。Kosen 節の GunStrength）と個体戦の1撃（GeninKotaiService の
-- kosenSideOf。Zensen 節の GunStrength）の形で作る
local function keisanSide(gun: "Mikatagun" | "Tekigun", heisu: number): Kosen.Side
	return { heisu = heisu, shiki = 50, strength = KOSEN.GunStrength[gun], shihaiArea = 1 }
end
local function kotaiSide(gun: "Mikatagun" | "Tekigun", params: Kotaisen.Params): Kosen.Side
	return { heisu = 30, shiki = 50, strength = Kotaisen.strengthOf(gun, params), shihaiArea = 1 }
end

test(
	"個体どうしの1撃の軍の強さは Zensen 節の GunStrength で、交戦の計算の軍の強さ（Kosen 節の GunStrength）とは別に持つ",
	function()
		-- 個体戦は両軍 1 なので、同じ士気・支配エリアなら1撃も倒す回数もそろう（#89 の PM判断 2026-10-22 09:45）
		expect(Kotaisen.strengthOf("Mikatagun", PARAMS)).toBe(1)
		expect(Kotaisen.strengthOf("Tekigun", PARAMS)).toBe(1)
		local mikata = Kotaisen.damage(kotaiSide("Mikatagun", PARAMS), kotaiSide("Tekigun", PARAMS), PARAMS, KOSEN)
		local teki = Kotaisen.damage(kotaiSide("Tekigun", PARAMS), kotaiSide("Mikatagun", PARAMS), PARAMS, KOSEN)
		expect(mikata).toBe(3)
		expect(teki).toBe(3)
		expect(Kotaisen.kaisuOf(mikata, 30)).toBe(10)
		expect(Kotaisen.kaisuOf(teki, 30)).toBe(10)
		-- 交戦の計算の倍率（味方軍 0.9）を1撃に掛けていた前は、味方軍の1撃が 2.7 で倒す回数が 12 回に開いた
		local mae = table.clone(PARAMS)
		mae.GunStrength = { Mikatagun = 0.9, Tekigun = 1 }
		local maeMikata = Kotaisen.damage(kotaiSide("Mikatagun", mae), kotaiSide("Tekigun", mae), mae, KOSEN)
		expect(math.abs(maeMikata - 2.7) < 1e-9).toBe(true)
		expect(Kotaisen.kaisuOf(maeMikata, 30)).toBe(12)
		-- 交戦の計算は Kosen 節の倍率のまま（味方軍 0.9）。同じ兵数・士気でも味方軍が多く減る
		local result = Kotaisen.step(keisanSide("Tekigun", 30), keisanSide("Mikatagun", 30), nil, nil, 4, KOSEN)
		local only = Kosen.step(keisanSide("Tekigun", 30), keisanSide("Mikatagun", 30), 4, KOSEN)
		expect(result.a.loss).toBe(only.a.loss)
		expect(result.b.loss).toBe(only.b.loss)
		expect(result.b.loss > result.a.loss).toBe(true)
	end
)

test(
	"下忍を倒す1撃の回数は、体力を1撃で割って切り上げ、割り切れる値を誤差で1回多く数えない",
	function()
		expect(Kotaisen.kaisuOf(3, 30)).toBe(10)
		expect(Kotaisen.kaisuOf(3 * 1 * 1, 30)).toBe(10)
		expect(Kotaisen.kaisuOf(3 * 0.9, 30)).toBe(12)
		expect(Kotaisen.kaisuOf(3 * 0.91, 30)).toBe(11)
		expect(Kotaisen.kaisuOf(3 * 0.95, 30)).toBe(11)
		expect(Kotaisen.kaisuOf(3 * 1.12, 30)).toBe(9)
		expect(Kotaisen.kaisuOf(40, 30)).toBe(1)
		expect(Kotaisen.kaisuOf(0, 30)).toBe(math.huge)
	end
)

test("個体戦の相手を持つ個体は、交戦の計算の押す力にも損害にも入れない", function()
	local result = Kotaisen.step(side(30), side(30), kotai(15, 10), kotai(8, 5), 4, KOSEN)
	-- 計算の担当（20 と 25）だけで押し合ったときと同じ損害
	local only = Kosen.step(side(20), side(25), 4, KOSEN)
	expect(result.a.tanto).toBe(20)
	expect(result.b.tanto).toBe(25)
	expect(result.a.loss).toBe(only.a.loss)
	expect(result.b.loss).toBe(only.b.loss)
	expect(result.a.heisu).toBe(30 - only.a.loss)
	-- 出ていない兵（15 と 22）で受けきれるので、出ている個体は倒れない
	expect(result.a.kotai).toBe(0)
	expect(result.b.kotai).toBe(0)
end)

test(
	"どちらにも個体戦の相手を持つ個体がいなければ、今までどおり兵数全部で計算する",
	function()
		local result = Kotaisen.step(side(30), side(30), kotai(10, 0), nil, 4, KOSEN)
		local full = Kosen.step(side(30), side(30), 4, KOSEN)
		expect(result.a.loss).toBe(full.a.loss)
		expect(result.b.loss).toBe(full.b.loss)
		expect(result.a.fraction).toBe(full.a.fraction)
	end
)

test(
	"損害は出ていない兵から先に受け、受けきれない分だけ相手を持たない出ている個体が倒れる",
	function()
		-- A は兵数 4 が全員出ていて、2 体が相手を持つ。計算の担当は相手を持たない 2 体だけで、損害はその 2 体が受ける
		local result = Kotaisen.step(side(4), side(30), kotai(4, 2), kotai(0, 0), 10, KOSEN)
		expect(result.a.tanto).toBe(2)
		expect(result.a.loss > 0 and result.a.loss <= 2).toBe(true)
		expect(result.a.kotai).toBe(result.a.loss)
		-- 出ていない兵が残っていれば、そちらから先に受ける
		local partial = Kotaisen.step(side(30), side(30), kotai(2, 0), nil, 4, KOSEN)
		expect(partial.a.kotai).toBe(math.max(partial.a.loss - 28, 0))
	end
)

test(
	"近くと遠くを切り替えながら戦っても、兵数の減りは計算の損害と個体の撃破の和で、二重に減らない",
	function()
		local heisuA, heisuB = 30, 30
		local fractionA, fractionB = 0, 0
		local shukeiLossA, shukeiLossB, gekihaA, gekihaB = 0, 0, 0, 0
		-- 出ている個体の数と相手を持つ数を、出し入れ（0 から上げ下げ）と個体戦の撃破で変えながら 0.5 秒ずつ進める
		local plan = { 0, 4, 8, 8, 6, 10, 10, 3, 0, 0, 5, 9, 9, 9, 2, 0, 7, 7, 7, 7 }
		for index, want in plan do
			-- 出し入れは兵数を変えない（兵数からの借り出しと返却）。相手を持つのは、両方に出ている数の少ない方まで（1対1）
			local deteiruA = math.min(want, heisuA)
			local deteiruB = math.min(math.max(want - 2, 0), heisuB)
			local kirikomi = math.min(deteiruA, deteiruB)
			local result = Kotaisen.step(
				{ heisu = heisuA, fraction = fractionA, shiki = 50 },
				{ heisu = heisuB, fraction = fractionB, shiki = 50 },
				kotai(deteiruA, kirikomi),
				kotai(deteiruB, kirikomi),
				0.5,
				KOSEN
			)
			-- 計算の損害は計算の担当を超えない（相手を持つ個体の数より兵数が減らない）
			expect(result.a.heisu >= kirikomi).toBe(true)
			expect(result.b.heisu >= kirikomi).toBe(true)
			expect(result.a.loss <= result.a.tanto and result.b.loss <= result.b.tanto).toBe(true)
			heisuA, heisuB = result.a.heisu, result.b.heisu
			fractionA, fractionB = result.a.fraction, result.b.fraction
			shukeiLossA += result.a.loss
			shukeiLossB += result.b.loss
			-- ときどき個体戦の撃破で1体ずつ倒れる（倒れたことを知らせる処理で兵数を1減らす。計算の損害には入らない）
			if kirikomi > 0 and index % 2 == 0 then
				heisuA -= 1
				gekihaA += 1
				if index % 4 == 0 then
					heisuB -= 1
					gekihaB += 1
				end
			end
			expect(heisuA).toBe(30 - shukeiLossA - gekihaA)
			expect(heisuB).toBe(30 - shukeiLossB - gekihaB)
			expect(heisuA >= 0 and heisuB >= 0).toBe(true)
		end
		expect(gekihaA > 0 and shukeiLossA > 0).toBe(true)
	end
)

test("計算の担当が 0 の側があれば交戦の計算は止め、決着は兵数全部で決める", function()
	-- A の兵が全員、個体戦の相手を持つ。計算の損害は出ず、端数も残り、決着もしない
	local result = Kotaisen.step(
		{ heisu = 4, fraction = 0.4, shiki = 50 },
		{ heisu = 20, fraction = 0.2, shiki = 50 },
		kotai(4, 4),
		kotai(6, 4),
		5,
		KOSEN
	)
	expect(result.a.tanto).toBe(0)
	expect(result.a.loss).toBe(0)
	expect(result.b.loss).toBe(0)
	expect(result.a.fraction).toBe(0.4)
	expect(result.b.fraction).toBe(0.2)
	expect(result.settled).toBe(false)
	-- 個体戦の撃破で兵数が 0 になった部隊は、次の計算で決着する
	local settled = Kotaisen.step(side(0), side(12), nil, kotai(5, 0), 0.5, KOSEN)
	expect(settled.settled).toBe(true)
	expect(settled.winner).toBe("B")
	expect(settled.b.loss).toBe(0)
	-- 相手を持つ数は出ている数を、出ている数は兵数を超えない
	expect(Kotaisen.tantoOf(5, kotai(9, 9))).toBe(0)
	expect(Kotaisen.tantoOf(10, kotai(3, 7))).toBe(7)
end)

test("受けているダメージの割合は 0〜1 で、満タン・倒れている・上限 0 なら 0", function()
	expect(Kotaisen.hidanOf(30, 30)).toBe(0)
	expect(Kotaisen.hidanOf(12, 30)).toBeNear(0.6)
	expect(Kotaisen.hidanOf(0, 30)).toBe(0)
	expect(Kotaisen.hidanOf(-3, 30)).toBe(0)
	expect(Kotaisen.hidanOf(10, 0)).toBe(0)
	expect(Kotaisen.hidanOf(40, 30)).toBe(0)
end)

test(
	"計算の損害で倒れさせる個体は、プレイヤーを狙っていない個体の体力の多い順で、受けていたダメージの割合の和を返す",
	function()
		local kouho: { Kotaisen.Taoresaseru } = {
			{ id = "Genin1", health = 30, maxHealth = 30, player = false, distance = 5 },
			{ id = "Genin2", health = 6, maxHealth = 30, player = false, distance = 1 },
			{ id = "Genin3", health = 30, maxHealth = 30, player = false, distance = 2 },
			{ id = "Genin4", health = 30, maxHealth = 30, player = true, distance = 0 },
			{ id = "Genin5", health = 15, maxHealth = 30, player = false, distance = 3 },
		}
		-- 満ちた個体から（同じなら相手の部隊に近い順）。傷んだ個体（Genin2・Genin5）は残る
		local ids, hidan = Kotaisen.taoresaseru(kouho, 2)
		expect(ids).toEqual({ "Genin3", "Genin1" })
		expect(hidan).toBe(0)
		-- 満ちた個体が尽きたら、体力の多い個体から倒れさせ、受けていたダメージの割合（0.5 と 0.8）を返す
		ids, hidan = Kotaisen.taoresaseru(kouho, 4)
		expect(ids).toEqual({ "Genin3", "Genin1", "Genin5", "Genin2" })
		expect(hidan).toBeNear(1.3)
		-- プレイヤーを狙っている個体は最後。候補より多くは選ばない
		ids = Kotaisen.taoresaseru(kouho, 9)
		expect(ids).toEqual({ "Genin3", "Genin1", "Genin5", "Genin2", "Genin4" })
		-- 0 人以下なら選ばない。引数の表は並べ替えない
		ids, hidan = Kotaisen.taoresaseru(kouho, 0)
		expect(#ids).toBe(0)
		expect(hidan).toBe(0)
		expect(kouho[1].id).toBe("Genin1")
	end
)

-- 交戦の計算の担当と出ている個体の体力の勘定の小さな模型。GeninKotaiService・EnemyService・ButaiService の、個体の出し入れ
-- （戻す個体の受けていたダメージを端数へ）・交戦の計算（Kotaisen.step）・計算の損害で出ている個体を倒れさせること
-- （taoresaseru と、受けていたダメージを端数へ）・個体戦の攻撃をなぞる。kotai は出ている個体の体力で、先頭の kirikomi 体が
-- 個体戦の相手を持つ
type Mokei = { heisu: number, fraction: number, kotai: { number }, kirikomi: number, keisan: number, kotaisen: number }

local MAX_HEALTH = 30

local function mokei(heisu: number, fraction: number, healths: { number }): Mokei
	return { heisu = heisu, fraction = fraction, kotai = healths, kirikomi = 0, keisan = 0, kotaisen = 0 }
end

-- 部隊の体力の合計（出ている個体の体力 + 出ていない兵の満ちた体力 − 端数の兵数分の体力）
local function tairyokuOf(b: Mokei): number
	local sum = 0
	for _, health in b.kotai do
		sum += health
	end
	return sum + (b.heisu - #b.kotai) * MAX_HEALTH - b.fraction * MAX_HEALTH
end

-- 出ている個体を全部部隊へ戻す（GeninKotaiService の returnKotai。受けていたダメージの割合を端数へ）
local function modosu(b: Mokei)
	for _, health in b.kotai do
		b.fraction += Kotaisen.hidanOf(health, MAX_HEALTH)
	end
	table.clear(b.kotai)
	b.kirikomi = 0
end

-- 満ちた個体を count 体まで出す（兵数を超えない）
local function dasu(b: Mokei, count: number)
	for _ = 1, math.min(count, b.heisu - #b.kotai) do
		table.insert(b.kotai, MAX_HEALTH)
	end
end

-- 計算の損害のうち出ている個体が受ける count 人分を倒れさせ（相手を持たない個体から taoresaseru で選ぶ）、受けていた
-- ダメージの割合を端数へ足す
local function ukeru(b: Mokei, count: number)
	local kouho: { Kotaisen.Taoresaseru } = {}
	for index = b.kirikomi + 1, #b.kotai do
		table.insert(kouho, {
			id = string.format("%03d", index),
			health = b.kotai[index],
			maxHealth = MAX_HEALTH,
			player = false,
			distance = index,
		})
	end
	local ids, hidan = Kotaisen.taoresaseru(kouho, count)
	expect(#ids).toBe(count)
	local indexes = {}
	for _, id in ids do
		table.insert(indexes, tonumber(id) :: number)
	end
	table.sort(indexes, function(x, y)
		return x > y
	end)
	for _, index in indexes do
		table.remove(b.kotai, index)
	end
	b.fraction += hidan
end

-- 交戦の計算を dt 秒（KOSEN の MaxStep 以下）進め、両部隊が計算から受けたダメージ（体力）を返す
local function keisan(a: Mokei, b: Mokei, dt: number): (number, number)
	local result = Kotaisen.step(
		{ heisu = a.heisu, fraction = a.fraction, shiki = 50 },
		{ heisu = b.heisu, fraction = b.fraction, shiki = 50 },
		kotai(#a.kotai, a.kirikomi),
		kotai(#b.kotai, b.kirikomi),
		dt,
		KOSEN
	)
	local dealtA, dealtB = 0, 0
	if result.a.tanto > 0 and result.b.tanto > 0 then
		local tantoA: Kosen.Side = { heisu = result.a.tanto, shiki = 50 }
		local tantoB: Kosen.Side = { heisu = result.b.tanto, shiki = 50 }
		dealtA = Kosen.push(tantoB, tantoA, KOSEN) * KOSEN.LossRate * dt * MAX_HEALTH
		dealtB = Kosen.push(tantoA, tantoB, KOSEN) * KOSEN.LossRate * dt * MAX_HEALTH
		-- この模型では計算の担当を使い切らない（使い切ると端数を捨てるため、勘定の確かめから外れる）
		expect(result.a.heisu > a.kirikomi and result.b.heisu > b.kirikomi).toBe(true)
	end
	for _, item in { { a, result.a }, { b, result.b } } do
		local butai, kekka = item[1], item[2]
		butai.heisu = kekka.heisu
		butai.fraction = kekka.fraction
		butai.keisan += kekka.loss
		ukeru(butai, kekka.kotai)
	end
	return dealtA, dealtB
end

-- 個体戦の1撃。b の index 番目の個体の体力を damage 減らし、倒れたら兵数を1減らす。減った体力を返す
local function kiru(b: Mokei, index: number, damage: number): number
	local health = b.kotai[index]
	local dealt = math.min(damage, health)
	if health - damage <= 0 then
		table.remove(b.kotai, index)
		b.kirikomi -= 1
		b.heisu -= 1
		b.kotaisen += 1
	else
		b.kotai[index] = health - damage
	end
	return dealt
end

test(
	"計算の損害は、出ていない兵が受けても傷んだ出ている個体が受けても、計算が与えた分だけ体力の合計を減らす",
	function()
		-- 同じ体力の合計（兵 20 人で、受けたダメージの合計 270）を、全員出ていない兵（端数 9）と、全員が出て傷んだ個体で持つ
		local itami = { 27, 24, 21, 18, 15, 12, 9, 27, 24, 21, 18, 15, 12, 9, 27, 24, 21, 18, 15, 12 }
		local soto = mokei(20, 0, {})
		local mie = mokei(20, 0, itami)
		local itamiGoukei = 0
		for _, health in itami do
			itamiGoukei += MAX_HEALTH - health
		end
		soto.fraction = itamiGoukei / MAX_HEALTH
		expect(tairyokuOf(soto)).toBeNear(tairyokuOf(mie))
		for _, a in { soto, mie } do
			local b = mokei(30, 0, {})
			local losses = 0
			for _ = 1, 12 do
				local before = tairyokuOf(a)
				local dealt = keisan(a, b, 0.5)
				-- 計算が与えたダメージと、減った体力の合計が等しい（受けていたダメージが消えない・回復しない）
				expect(before - tairyokuOf(a)).toBeNear(dealt, 1e-6)
				losses = a.keisan
				-- 二重に減らない（兵数の減りは計算の損害だけ）
				expect(a.heisu).toBe(20 - a.keisan)
			end
			expect(losses > 0).toBe(true)
		end
		-- 傷んだ個体が倒れた分、受けていたダメージを端数へ引き継いでいる（出ている個体は体力の多い順に倒れる）
		expect(#mie.kotai).toBe(mie.heisu)
		expect(mie.kotai[#mie.kotai] <= 12).toBe(true)
	end
)

test(
	"近くと遠くを切り替えながら斬り合っても、体力の合計は計算と個体戦で与えた分だけ減り、切り替えだけでは回復しない",
	function()
		-- a は全員出ている側（30 体）、b は 15 体だけ出す側。近い間は 15 組が斬り合い、遠い間は全部戻して計算だけ
		local a = mokei(30, 0, {})
		local b = mokei(30, 0, {})
		local dealtTotalA, dealtTotalB = 0, 0
		local near = false
		local turn = 0
		for step = 1, 80 do
			local wantNear = math.floor((step - 1) / 12) % 2 == 0
			if wantNear ~= near then
				local beforeA, beforeB = tairyokuOf(a), tairyokuOf(b)
				local heisuA, heisuB = a.heisu, b.heisu
				if wantNear then
					dasu(a, 30)
					dasu(b, 15)
				else
					modosu(a)
					modosu(b)
				end
				-- 出し入れでは体力の合計も兵数も変わらない
				expect(tairyokuOf(a)).toBeNear(beforeA, 1e-9)
				expect(tairyokuOf(b)).toBeNear(beforeB, 1e-9)
				expect(a.heisu).toBe(heisuA)
				expect(b.heisu).toBe(heisuB)
				near = wantNear
			end
			local beforeA, beforeB = tairyokuOf(a), tairyokuOf(b)
			local duelA, duelB = 0, 0
			if near then
				-- 出ている個体が足りれば補い、出ている数の少ない方まで組にして斬り合う（a と b が交互に先に当てる）
				dasu(a, 30 - #a.kotai)
				dasu(b, 15 - #b.kotai)
				local pairs = math.min(#a.kotai, #b.kotai)
				a.kirikomi, b.kirikomi = pairs, pairs
				turn += 1
				for index = pairs, 1, -1 do
					if (index + turn) % 2 == 0 then
						duelA += kiru(a, index, 6)
					else
						duelB += kiru(b, index, 6)
					end
				end
			end
			if a.heisu - a.kirikomi < 3 or b.heisu - b.kirikomi < 3 then
				-- 計算の担当を使い切る手前で止める（斬り合いの分は数えてから）
				dealtTotalA += duelA
				dealtTotalB += duelB
				break
			end
			local calcA, calcB = keisan(a, b, 0.5)
			dealtTotalA += calcA + duelA
			dealtTotalB += calcB + duelB
			expect(beforeA - tairyokuOf(a)).toBeNear(calcA + duelA, 1e-6)
			expect(beforeB - tairyokuOf(b)).toBeNear(calcB + duelB, 1e-6)
			-- 兵数の減りは、計算の損害と個体戦で倒れた数の和（二重に減らない）
			expect(a.heisu).toBe(30 - a.keisan - a.kotaisen)
			expect(b.heisu).toBe(30 - b.keisan - b.kotaisen)
		end
		expect(a.kotaisen > 0 and b.kotaisen > 0 and a.keisan > 0 and b.keisan > 0).toBe(true)
		expect(30 * MAX_HEALTH - tairyokuOf(a)).toBeNear(dealtTotalA, 1e-6)
		expect(30 * MAX_HEALTH - tairyokuOf(b)).toBeNear(dealtTotalB, 1e-6)
	end
)
