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
	"1体の相手は MaxPerAite 体までしか狙わず、自分を狙う相手は先に選んで斬り合いの組にする",
	function()
		local jibun = { x = 0, z = 0 }
		local kouho = { { id = "Genin1", x = 10, z = 0 }, { id = "Genin2", x = 20, z = 0 } }
		expect(Kotaisen.erabu(jibun, kouho, {}, nil, nil, PARAMS)).toBe("Genin1")
		-- Genin1 をほかの個体が狙っていれば、遠い Genin2 を選ぶ
		expect(Kotaisen.erabu(jibun, kouho, { Genin1 = 1 }, nil, nil, PARAMS)).toBe("Genin2")
		-- 全員が狙われていれば相手を持たない（控えて交戦の計算に入る）
		expect(Kotaisen.erabu(jibun, kouho, { Genin1 = 1, Genin2 = 1 }, nil, nil, PARAMS)).toBe(nil)
		-- 自分を狙っている Genin2 は、遠くても先に選ぶ（取り返さなくてよいので2つ目は false）
		local id, osen = Kotaisen.erabu(jibun, kouho, {}, { Genin2 = true }, nil, PARAMS)
		expect(id).toBe("Genin2")
		expect(osen).toBe(false)
	end
)

test(
	"相手を持たない個体は、自分を狙う相手がほかの個体に狙われていても応戦し、取り返すことを2つ目の戻り値で知らせる",
	function()
		local jibun = { x = 0, z = 0 }
		local kouho = { { id = "Genin1", x = 10, z = 0 }, { id = "Genin2", x = 20, z = 0 } }
		-- 前は、自分を狙う Genin2 がほかの個体に狙われていると選ばず、空いている Genin1 へ向かい（全員が狙われていれば相手を
		-- 持たずに部隊へ戻り）、Genin2 は戻る個体を追いかけた。今は Genin2 に応戦し、2つ目の戻り値 true で、Genin2 を狙う
		-- ほかの個体（片側だけで狙っている）を1体外させる
		local id, osen = Kotaisen.erabu(jibun, kouho, { Genin2 = 1 }, { Genin2 = true }, nil, PARAMS)
		expect(id).toBe("Genin2")
		expect(osen).toBe(true)
		id, osen = Kotaisen.erabu(jibun, kouho, { Genin1 = 1, Genin2 = 1 }, { Genin2 = true }, nil, PARAMS)
		expect(id).toBe("Genin2")
		expect(osen).toBe(true)
		-- 自分を狙う相手が2体いれば、取り返さずに済む相手を先に（遠くても）選ぶ
		id, osen = Kotaisen.erabu(jibun, kouho, { Genin1 = 1 }, { Genin1 = true, Genin2 = true }, nil, PARAMS)
		expect(id).toBe("Genin2")
		expect(osen).toBe(false)
		-- 自分を狙っていない候補は、今までどおり狙われている数が MaxPerAite 未満のものだけ
		id, osen = Kotaisen.erabu(jibun, kouho, { Genin1 = 1, Genin2 = 1 }, nil, nil, PARAMS)
		expect(id).toBe(nil)
		expect(osen).toBe(false)
		-- 届かない（SearchRange より遠い）・GiveUp で外した相手には応戦しない
		local toku = { { id = "Toku", x = 41, z = 0 } }
		expect(Kotaisen.erabu(jibun, toku, { Toku = 1 }, { Toku = true }, nil, PARAMS)).toBe(nil)
		expect(Kotaisen.erabu(jibun, kouho, { Genin2 = 1 }, { Genin2 = true }, nil, PARAMS, "Genin2")).toBe("Genin1")
	end
)

test(
	"応戦で相手を外すのは、取り返す相手から一番遠い個体（同じなら ID の順）",
	function()
		local aite = { x = 0, z = 0 }
		expect(Kotaisen.hazusu(aite, {})).toBe(nil)
		expect(Kotaisen.hazusu(aite, { { id = "Genin5", x = 3, z = 0 } })).toBe("Genin5")
		local nerau = {
			{ id = "Genin5", x = 3, z = 0 },
			{ id = "Genin7", x = 0, z = 12 },
			{ id = "Genin6", x = -12, z = 0 },
		}
		expect(Kotaisen.hazusu(aite, nerau)).toBe("Genin6")
		expect(Kotaisen.hazusu(aite, { nerau[1] })).toBe("Genin5")
	end
)

-- EnemyService.assignKirikomi の相手の決め方を、本物の erabu・tsuzukeru・hazusu でなぞる。heiList は両軍の個体（gun で軍、aite で
-- 今の相手の ID）。今の相手を続けられる個体を先に数え、ほかは順に選び直す。応戦で外れた個体は後ろに足して同じ判断の中で選び直す。
-- 1回の判断のあとの相手（ID ごと）と、応戦の回数を返す
type Hei = { id: string, gun: string, x: number, z: number, aite: string? }
local function assign(heiList: { Hei }): ({ [string]: string? }, number)
	local byId: { [string]: Hei } = {}
	for _, item in heiList do
		byId[item.id] = item
	end
	local nerawareta: { [string]: number } = {}
	local mukauOf: { [string]: { [string]: boolean } } = {}
	local nerauOf: { [string]: { string } } = {}
	local function nerau(attacker: Hei, aite: Hei)
		nerawareta[aite.id] = (nerawareta[aite.id] or 0) + 1
		mukauOf[aite.id] = mukauOf[aite.id] or {}
		mukauOf[aite.id][attacker.id] = true
		nerauOf[aite.id] = nerauOf[aite.id] or {}
		table.insert(nerauOf[aite.id], attacker.id)
	end
	local queue: { Hei } = {}
	for _, item in heiList do
		local aite = if item.aite then byId[item.aite] else nil
		if aite and Kotaisen.tsuzukeru(item, aite, 0, nil, PARAMS) then
			nerau(item, aite)
		else
			item.aite = nil
			table.insert(queue, item)
		end
	end
	local osenCount = 0
	local index = 0
	while index < #queue do
		index += 1
		local item = queue[index]
		local kouho: { Kotaisen.Kouho } = {}
		for _, other in heiList do
			if other.gun ~= item.gun then
				table.insert(kouho, { id = other.id, x = other.x, z = other.z })
			end
		end
		local id, osen = Kotaisen.erabu(item, kouho, nerawareta, mukauOf[item.id], nil, PARAMS)
		local aite = if id then byId[id] else nil
		if aite and osen then
			local hoka: { Kotaisen.Kouho } = {}
			for _, name in nerauOf[aite.id] or {} do
				local other = byId[name]
				table.insert(hoka, { id = other.id, x = other.x, z = other.z })
			end
			local hazureta = byId[Kotaisen.hazusu(aite, hoka) :: string]
			nerawareta[aite.id] -= 1
			mukauOf[aite.id][hazureta.id] = nil
			table.remove(nerauOf[aite.id], table.find(nerauOf[aite.id], hazureta.id) :: number)
			hazureta.aite = nil
			table.insert(queue, hazureta)
			osenCount += 1
		end
		if aite then
			item.aite = aite.id
			nerau(item, aite)
		end
	end
	local result: { [string]: string? } = {}
	for _, item in heiList do
		result[item.id] = item.aite
	end
	return result, osenCount
end

test(
	"控えを追いかけるだけの列は、控えの応戦から1回の判断で斬り合いの組に変わり、1体の相手を狙う数は 1 のまま",
	function()
		-- 10/22 の模擬で見えた列。満ちた敵 T24 → 味方 M33 → 敵 T1 → 味方 M44 → 敵 T25 → 味方 M32 → 敵の控え T7（相手なし。
		-- 部隊へ戻って歩く）。前の決まりでは T7 は M32 に狙われても M32 が T25 に狙われているので応戦できず、列のまま
		local heiList: { Hei } = {
			{ id = "T24", gun = "Teki", x = 0, z = 0, aite = "M33" },
			{ id = "M33", gun = "Mikata", x = 3, z = 0, aite = "T1" },
			{ id = "T1", gun = "Teki", x = 6, z = 0, aite = "M44" },
			{ id = "M44", gun = "Mikata", x = 9, z = 0, aite = "T25" },
			{ id = "T25", gun = "Teki", x = 12, z = 0, aite = "M32" },
			{ id = "M32", gun = "Mikata", x = 15, z = 0, aite = "T7" },
			{ id = "T7", gun = "Teki", x = 18, z = 6 },
			-- 斬り合いの組は崩さない
			{ id = "T40", gun = "Teki", x = 0, z = 20, aite = "M41" },
			{ id = "M41", gun = "Mikata", x = 3, z = 20, aite = "T40" },
		}
		local result, osen = assign(heiList)
		-- 味方の個体は相手を続け、敵の個体が自分を狙う味方へ応戦する。外れた T24 は自分を狙う相手がいないので控えになる
		expect(result.T7).toBe("M32")
		expect(result.M32).toBe("T7")
		expect(result.T25).toBe("M44")
		expect(result.M44).toBe("T25")
		expect(result.T1).toBe("M33")
		expect(result.M33).toBe("T1")
		expect(result.T24).toBe(nil)
		expect(result.T40).toBe("M41")
		expect(result.M41).toBe("T40")
		expect(osen).toBe(3)
		-- どの個体も、狙われている数は 1 まで
		local count: { [string]: number } = {}
		for _, aite in result do
			count[aite] = (count[aite] or 0) + 1
			expect(count[aite] <= PARAMS.MaxPerAite).toBe(true)
		end
		-- 次の判断では誰も替えない（組はそのまま続き、T24 は空いた相手がいないので控えのまま）
		local again, osen2 = assign(heiList)
		expect(osen2).toBe(0)
		for id, aite in result do
			expect(again[id]).toBe(aite)
		end
	end
)

test(
	"控えの応戦は、乱れた並びでも1回の判断の中で終わり、狙われた控えは次の判断までに応戦し、斬り合いの組は減らない",
	function()
		local seed = 89
		local function rand(): number
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end
		-- 互いに狙い合う組の数と、1体の相手を狙う数が 1 を超えないこと
		local function check(result: { [string]: string? }): number
			local count: { [string]: number } = {}
			local sogo = 0
			for id, aite in result do
				count[aite] = (count[aite] or 0) + 1
				expect(count[aite] <= PARAMS.MaxPerAite).toBe(true)
				if result[aite] == id then
					sogo += 1
				end
			end
			return sogo
		end
		for _ = 1, 200 do
			-- 全員が SearchRange（40）以内に入る広さに、敵と味方を置く
			local heiList: { Hei } = {}
			local teki, mikata = 2 + math.floor(rand() * 20), 2 + math.floor(rand() * 12)
			for i = 1, teki do
				table.insert(heiList, { id = `T{i}`, gun = "Teki", x = rand() * 20, z = rand() * 20 })
			end
			for i = 1, mikata do
				table.insert(heiList, { id = `M{i}`, gun = "Mikata", x = rand() * 20, z = 5 + rand() * 20 })
			end
			-- 1回目の判断のあと、一部の個体の相手を外し、一部を空いている相手の軍の個体へ替えて、片側だけで狙う並びを作る
			assign(heiList)
			local taken: { [string]: boolean } = {}
			for _, item in heiList do
				if item.aite then
					taken[item.aite] = true
				end
			end
			for _, item in heiList do
				if rand() < 0.3 then
					if item.aite then
						taken[item.aite] = nil
					end
					item.aite = nil
					for _, other in heiList do
						if other.gun ~= item.gun and not taken[other.id] and rand() < 0.5 then
							item.aite = other.id
							taken[other.id] = true
							break
						end
					end
				end
			end
			local first = assign(heiList)
			local sogo1 = check(first)
			-- 狙われているのに相手を持たない控え（判断の中で後から狙われた個体）
			local oikakerare: { string } = {}
			for _, aite in first do
				if first[aite] == nil then
					table.insert(oikakerare, aite)
				end
			end
			local second = assign(heiList)
			local sogo2 = check(second)
			-- 次の判断では、その控えは応戦するか、追われなくなっている
			for _, id in oikakerare do
				local nerawarete = false
				for _, aite in second do
					if aite == id then
						nerawarete = true
					end
				end
				expect(second[id] ~= nil or not nerawarete).toBe(true)
			end
			-- 斬り合いの組は崩さないので、判断を重ねても減らない
			expect(sogo2 >= sogo1).toBe(true)
			expect(check(assign(heiList)) >= sogo2).toBe(true)
		end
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
	"下忍の斬りは、立っている・のけぞりの体に反応を足し、飛んでいる・倒れている・起き上がる体にはダメージだけ（#99 の PM判断 2026-10-28）",
	function()
		expect(Kotaisen.hannoSuru(nil)).toBe(true)
		expect(Kotaisen.hannoSuru("Flinch")).toBe(true)
		-- 単騎の上忍も下忍どうしの個体戦も、空中で浮かせ直さず、倒れている間と起き上がる間に反応を重ねない
		expect(Kotaisen.hannoSuru("Air")).toBe(false)
		expect(Kotaisen.hannoSuru("Down")).toBe(false)
		expect(Kotaisen.hannoSuru("GetUp")).toBe(false)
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

test(
	"相手を選び直した個体の最初の攻撃は、届いてから間隔の中のばらけた時刻で、前の斬りから AttackInterval 秒は空ける",
	function()
		-- まだ斬っていなければ、届いた時刻から AttackInterval + AttackRandom（2.5）秒までの u の割合の時刻
		expect(Kotaisen.saishoOf(10, nil, 0, PARAMS)).toBe(10)
		expect(Kotaisen.saishoOf(10, nil, 0.4, PARAMS)).toBeNear(11)
		expect(Kotaisen.saishoOf(10, nil, 1, PARAMS)).toBeNear(12.5)
		expect(Kotaisen.saishoOf(10, nil, 2, PARAMS)).toBeNear(12.5)
		-- 0.5 秒前に斬りを始めていれば、そこから 1.5 秒より早めない（前は u が 0 なら 10 で、前の斬りから 0.5 秒で斬れた）
		expect(Kotaisen.saishoOf(10, 9.5, 0, PARAMS)).toBeNear(11)
		expect(Kotaisen.saishoOf(10, 9.5, 0.2, PARAMS)).toBeNear(11)
		expect(Kotaisen.saishoOf(10, 9.5, 0.8, PARAMS)).toBeNear(12)
		-- 前の斬りから AttackInterval 秒より後なら、まだ斬っていないときと同じ（ばらけ方は変えない）
		expect(Kotaisen.saishoOf(10, 8.5, 0, PARAMS)).toBe(10)
		expect(Kotaisen.saishoOf(10, 5, 0.4, PARAMS)).toBeNear(11)
	end
)

-- EnemyService.kirikomu の攻撃の時刻の決め方を、考える間隔 0.25 秒ごとになぞる。個体は始めから相手に届く距離にいて、
-- kill 回目の斬りで相手を倒し（斬る瞬間は KiruMa 0.3 秒後）、倒れた後の判断で届くところの次の相手を選び直す（次に攻撃する時刻を
-- nil に戻す）。斬りを始めた時刻の並びを返す。u は最初の攻撃のばらけ方、r は間隔に足す乱数の割合（どちらも 0〜1 に固定する）
local function kiruJikoku(u: number, r: number, kill: number): { number }
	local KIRU_MA = 0.3
	local now = 0
	local nextAt: number? = nil
	local last: number? = nil
	local taoreru: number? = nil
	local hajime: { number } = {}
	while #hajime < kill + 2 do
		now += 0.25
		local t = taoreru
		if t and now >= t then
			-- 相手が倒れたので、届くところの次の相手を選び直す
			nextAt = nil
			taoreru = nil
		end
		local mae = last
		if mae and now < mae + KIRU_MA then
			-- 斬りの最中は次の攻撃をしない
			continue
		end
		local at = nextAt
		if not at then
			nextAt = Kotaisen.saishoOf(now, last, u, PARAMS)
		elseif now >= at then
			nextAt = now + PARAMS.AttackInterval + r * PARAMS.AttackRandom
			last = now
			table.insert(hajime, now)
			if #hajime == kill then
				taoreru = now + KIRU_MA
			end
		end
	end
	return hajime
end

test(
	"相手を倒して次の相手を選び直しても、斬りの間隔は AttackInterval 秒より縮まない",
	function()
		for _, u in { 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 1 } do
			for _, r in { 0, 0.5, 1 } do
				local hajime = kiruJikoku(u, r, 4)
				for index = 2, #hajime do
					expect(hajime[index] - hajime[index - 1] >= PARAMS.AttackInterval - 1e-9).toBe(true)
				end
			end
		end
		-- 倒した斬りの 0.5 秒後の判断で選び直し、u が 0 なら前の斬りからちょうど 1.5 秒で次の相手を斬る（前は 0.75 秒で斬れた）
		local hajime = kiruJikoku(0, 0, 4)
		expect(hajime[5] - hajime[4]).toBeNear(1.5)
		-- u が大きければ、前と同じく届いてからばらけた時刻（倒した斬りの 0.5 秒後に選び直し、そこから 2.5 × 0.8 = 2 秒）
		hajime = kiruJikoku(0.8, 0, 4)
		expect(hajime[5] - hajime[4]).toBeNear(2.5)
	end
)

test(
	"前の斬りから間隔がたっていれば次の斬りを始められる（まだ斬っていなければいつでも）",
	function()
		expect(Kotaisen.kireru(10, nil, 1.5)).toBe(true)
		expect(Kotaisen.kireru(10, 9.5, 1.5)).toBe(false)
		expect(Kotaisen.kireru(10, 8.75, 1.5)).toBe(false)
		expect(Kotaisen.kireru(10, 8.5, 1.5)).toBe(true)
		expect(Kotaisen.kireru(10, 5, 1.5)).toBe(true)
	end
)

-- 下忍のプレイヤーへの攻撃の間隔（Config.luau の Genin 節の AttackCooldown と同じ値）
local COOLDOWN = 1.5

type Mode = "Player" | "Kotaisen"
type Kiri = { at: number, mode: Mode }

-- EnemyService の斬りの時刻の決め方を、考える間隔 0.25 秒ごとに owari 秒までなぞる（交戦中の敵軍の個体が、プレイヤーを狙う間と
-- 個体戦の間を切り替える。#89 の PM判断 2026-10-28 17:45）。modeOf(それまでに斬った回数) がその判断のモードを返す。
-- プレイヤーを狙う間は、攻撃トークンを持って攻撃が届く距離にいて、前に斬りを始めてから COOLDOWN 秒たてば斬る（Kotaisen.kireru。
-- トークンを返して休む Rest は数えない、斬れる回数が一番多い場合）。個体戦の間は相手に届く距離にいて、個体戦へ移った判断で
-- 相手を選び直し（次に攻撃する時刻を nil に戻す）、Kotaisen.saishoOf と間隔の乱数で斬る。前に斬りを始めた時刻は2つのモードで
-- 1つ。斬りの最中（KiruMa 0.3 秒）は次の斬りをしない。u は最初の攻撃のばらけ方、r は間隔に足す乱数の割合（どちらも固定する）。
-- 斬りを始めた時刻とモードの並びを返す
local function kirikaeJikoku(u: number, r: number, modeOf: (count: number) -> Mode, owari: number): { Kiri }
	local KIRU_MA = 0.3
	local now = 0
	local mode: Mode? = nil
	local nextAt: number? = nil
	local mae: number? = nil
	local list: { Kiri } = {}
	while now < owari do
		now += 0.25
		local ima = modeOf(#list)
		if ima ~= mode then
			-- プレイヤーを狙う間は個体戦の相手を持たず、個体戦へ移ったら相手を選び直す
			mode = ima
			nextAt = nil
		end
		local last = mae
		if last and now < last + KIRU_MA then
			continue
		end
		if ima == "Player" then
			if Kotaisen.kireru(now, mae, COOLDOWN) then
				mae = now
				table.insert(list, { at = now, mode = ima })
			end
		else
			local at = nextAt
			if not at then
				nextAt = Kotaisen.saishoOf(now, mae, u, PARAMS)
			elseif now >= at then
				nextAt = now + PARAMS.AttackInterval + r * PARAMS.AttackRandom
				mae = now
				table.insert(list, { at = now, mode = ima })
			end
		end
	end
	return list
end

-- 斬りの並びで、モードが change 回目に替わった斬りと、その前の斬りの間の秒数（替わらなければ nil）
local function kirikaeMa(list: { Kiri }, change: number): number?
	local count = 0
	for index = 2, #list do
		if list[index].mode ~= list[index - 1].mode then
			count += 1
			if count == change then
				return list[index].at - list[index - 1].at
			end
		end
	end
	return nil
end

local function kankakuOk(list: { Kiri }): boolean
	for index = 2, #list do
		if list[index].at - list[index - 1].at < PARAMS.AttackInterval - 1e-9 then
			return false
		end
	end
	return true
end

test(
	"個体戦の相手を斬った直後にプレイヤーを狙っても、プレイヤーへの最初の斬りは前の斬りから AttackCooldown 秒は空ける",
	function()
		for _, u in { 0, 0.2, 0.4, 0.6, 1 } do
			for _, r in { 0, 0.5, 1 } do
				for _, k in { 1, 2, 3 } do
					-- k 回目の個体戦の斬りの次の判断で、プレイヤーが近づいて狙う
					local list = kirikaeJikoku(u, r, function(count: number): Mode
						return if count < k then "Kotaisen" else "Player"
					end, 20)
					expect(kankakuOk(list)).toBe(true)
					-- 間隔ちょうどで斬る（待ち続けない）。前は斬りの最中が明けた次の判断で、前の斬りから 0.5 秒で斬れた
					expect(kirikaeMa(list, 1)).toBeNear(COOLDOWN)
					-- プレイヤーへの斬りどうしは今までどおり COOLDOWN ごと
					expect(list[#list].at - list[#list - 1].at).toBeNear(COOLDOWN)
				end
			end
		end
	end
)

test(
	"プレイヤーを斬った直後にプレイヤーが離れて個体戦へ戻っても、最初の斬りは前の斬りから AttackInterval 秒は空ける",
	function()
		for _, u in { 0, 0.2, 0.4, 0.6, 1 } do
			for _, r in { 0, 0.5, 1 } do
				for _, k in { 1, 2, 3 } do
					-- k 回目のプレイヤーへの斬りの次の判断で、プレイヤーが離れて個体戦の相手を選び直す
					local list = kirikaeJikoku(u, r, function(count: number): Mode
						return if count < k then "Player" else "Kotaisen"
					end, 20)
					expect(kankakuOk(list)).toBe(true)
					expect(kirikaeMa(list, 1) ~= nil).toBe(true)
				end
			end
		end
		local function kirikaeOf(u: number): number
			local list = kirikaeJikoku(u, 0, function(count: number): Mode
				return if count < 2 then "Player" else "Kotaisen"
			end, 20)
			return kirikaeMa(list, 1) :: number
		end
		-- u が 0 なら前の斬りからちょうど 1.5 秒（前は斬りの最中が明けた判断で選び直し、次の判断の 0.75 秒で斬れた）
		expect(kirikaeOf(0)).toBeNear(1.5)
		-- u が大きければ、前と同じく届いてからばらけた時刻（斬りの 0.5 秒後の判断で決め、そこから 2.5 × 0.8 = 2 秒。乱数の待ちは
		-- 縮めない）
		expect(kirikaeOf(0.8)).toBeNear(2.5)
	end
)

test(
	"斬るたびにプレイヤーと個体戦を切り替えても、間隔は縮まず、斬りも止まらない",
	function()
		for _, u in { 0, 0.2, 0.4, 0.6, 1 } do
			for _, r in { 0, 0.5, 1 } do
				local list = kirikaeJikoku(u, r, function(count: number): Mode
					return if count % 2 == 0 then "Player" else "Kotaisen"
				end, 30)
				expect(kankakuOk(list)).toBe(true)
				-- 個体戦へ戻った最初の斬りも、届いてから間隔の中のばらけた時刻（AttackInterval + AttackRandom 秒）と判断の刻みの内
				for index = 2, #list do
					expect(list[index].at - list[index - 1].at <= PARAMS.AttackInterval + PARAMS.AttackRandom + 0.75).toBe(
						true
					)
				end
				expect(#list >= 9).toBe(true)
			end
		end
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

test(
	"計算の担当を使い切っても、個体戦の相手を持つ兵が残る部隊は損害の端数を 1 未満で残す（#89）",
	function()
		local a = { heisu = 4, fraction = 0.9, shiki = 50 }
		local b = { heisu = 60, shiki = 50 }
		local result = Kotaisen.step(a, b, kotai(3, 3), nil, 5, KOSEN)
		expect(result.a.tanto).toBe(1)
		expect(result.a.loss).toBe(1)
		expect(result.a.fraction > 0 and result.a.fraction < 1).toBe(true)
		local many = Kotaisen.senjoStep({ A = a, B = b }, { A = kotai(3, 3) }, { { a = "A", b = "B" } }, 5, KOSEN)
		expect(many.A.loss).toBe(1)
		expect(many.A.fraction > 0 and many.A.fraction < 1).toBe(true)
		-- 部隊の全員が倒れるなら端数は残さない（相手を持つ兵がいない）
		expect(Kotaisen.step(side(1), b, nil, nil, 5, KOSEN).a.fraction).toBe(0)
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

-- 同時に交戦する部隊（senjoStep。#89 の PM判断 2026-10-22 18:41「複数軍団同時に戦ってほしい」）

test("組が1つ（1対1）なら、senjoStep は step と同じ値になる", function()
	type Case = { a: Kosen.Side, b: Kosen.Side, ka: Kotaisen.Kotai?, kb: Kotaisen.Kotai? }
	local cases: { Case } = {
		{ a = side(30), b = side(30), ka = kotai(15, 10), kb = kotai(8, 5) },
		{ a = side(30), b = side(30), ka = kotai(10, 0), kb = nil },
		{ a = side(4), b = side(30), ka = kotai(4, 2), kb = kotai(0, 0) },
		{ a = side(30), b = side(30), ka = kotai(2, 0), kb = nil },
		{
			a = { heisu = 4, fraction = 0.4, shiki = 50 },
			b = { heisu = 20, fraction = 0.2, shiki = 50 },
			ka = kotai(4, 4),
			kb = kotai(6, 4),
		},
		{ a = side(0), b = side(12), ka = nil, kb = kotai(5, 0) },
		{ a = keisanSide("Tekigun", 30), b = keisanSide("Mikatagun", 30), ka = nil, kb = nil },
		{ a = side(9, 70), b = { heisu = 15, fraction = 1.3, shiki = 40 }, ka = kotai(9, 3), kb = kotai(15, 3) },
	}
	for _, case in cases do
		for _, dt in { 0, 0.5, 4, 10 } do
			local one = Kotaisen.step(case.a, case.b, case.ka, case.kb, dt, KOSEN)
			local kotaiMap: { [string]: Kotaisen.Kotai } = {}
			kotaiMap.A = case.ka :: Kotaisen.Kotai
			kotaiMap.B = case.kb :: Kotaisen.Kotai
			local many = Kotaisen.senjoStep({ A = case.a, B = case.b }, kotaiMap, { { a = "A", b = "B" } }, dt, KOSEN)
			for _, pair in { { many.A, one.a }, { many.B, one.b } } do
				expect(pair[1].heisu).toBe(pair[2].heisu)
				expect(pair[1].loss).toBe(pair[2].loss)
				expect(pair[1].fraction).toBe(pair[2].fraction)
				expect(pair[1].kotai).toBe(pair[2].kotai)
				expect(pair[1].tanto).toBe(pair[2].tanto)
			end
		end
	end
end)

test(
	"2対1でも、個体戦の相手を持つ個体は部隊ごとに1回だけ計算から除き、計算の担当どうしの押す力を相手の兵数の比で分ける",
	function()
		-- 敵 T（30、出ている 20・相手を持つ 12）を、守備 S（20、出ている 5・相手を持つ 5）と援軍 X（30、出ている 10・相手を持つ 7）が
		-- 同時に攻める。T の個体 12 体は S と X のどちらの個体と斬り合っていても、T の計算の担当から1回だけ除く
		local sides = { T = side(30), S = side(20), X = side(30) }
		local kotaiMap = { T = kotai(20, 12), S = kotai(5, 5), X = kotai(10, 7) }
		local kumi = { { a = "S", b = "T" }, { a = "T", b = "X" } }
		local result = Kotaisen.senjoStep(sides, kotaiMap, kumi, 4, KOSEN)
		expect(result.T.tanto).toBe(18)
		expect(result.S.tanto).toBe(15)
		expect(result.X.tanto).toBe(23)
		-- 計算の担当だけで同時に押し合ったときと同じ損害
		local only = Kosen.senjoStep({ T = side(18), S = side(15), X = side(23) }, kumi, 4, KOSEN)
		for _, id in { "T", "S", "X" } do
			expect(result[id].loss).toBe(only[id].loss)
			expect(result[id].heisu).toBe(sides[id].heisu - only[id].loss)
			-- 計算の損害は計算の担当を超えない
			expect(result[id].loss <= result[id].tanto).toBe(true)
		end
		-- T は2つの部隊から受け、1対1（S とだけ）より多く減る
		local single = Kotaisen.senjoStep(
			{ T = side(30), S = side(20) },
			{ T = kotai(20, 12), S = kotai(5, 5) },
			{ { a = "S", b = "T" } },
			4,
			KOSEN
		)
		expect(result.T.loss > single.T.loss).toBe(true)
		-- 出ていない兵（T は 10、S は 15、X は 20）で受けきれる分は、出ている個体を倒れさせない
		expect(result.T.kotai).toBe(math.max(result.T.loss - 10, 0))
		expect(result.S.kotai).toBe(math.max(result.S.loss - 15, 0))
	end
)

test(
	"計算の担当が 0 の部隊の組は計算に入れず、同じ相手とのほかの組は続ける。どの組にも入らない部隊は変えない",
	function()
		-- S は全員が個体戦の相手を持つ（計算の担当 0）。S と T の組は計算に入らず、X と T の組だけで押し合う
		local sides = {
			T = side(30),
			S = { heisu = 4, fraction = 0.4, shiki = 50 },
			X = side(30),
		}
		local kotaiMap = { T = kotai(6, 4), S = kotai(4, 4), X = kotai(0, 0) }
		local result = Kotaisen.senjoStep(sides, kotaiMap, { { a = "S", b = "T" }, { a = "T", b = "X" } }, 4, KOSEN)
		expect(result.S.tanto).toBe(0)
		expect(result.S.loss).toBe(0)
		expect(result.S.fraction).toBe(0.4)
		local only = Kosen.senjoStep({ T = side(26), X = side(30) }, { { a = "T", b = "X" } }, 4, KOSEN)
		expect(result.T.loss).toBe(only.T.loss)
		expect(result.X.loss).toBe(only.X.loss)
		-- 組の無い部隊は、兵数も端数もそのまま
		local alone = Kotaisen.senjoStep({ Y = { heisu = 12, fraction = 0.3, shiki = 50 } }, {}, {}, 4, KOSEN)
		expect(alone.Y.heisu).toBe(12)
		expect(alone.Y.fraction).toBe(0.3)
		expect(alone.Y.loss).toBe(0)
	end
)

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
