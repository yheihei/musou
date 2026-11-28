--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local KotaiPool = require("./KotaiPool")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 体の代わりに番号を作る。作った番号の数を数える
local function counter(): (() -> number, () -> number)
	local made = 0
	return function()
		made += 1
		return made
	end, function()
		return made
	end
end

-- 先読みの数まで、1回に budget 体ずつ作る。作り終えるまでの回数を返す
local function prewarm(pool: KotaiPool.Pool<number>, target: number, budget: number, make: () -> number): number
	local rounds = 0
	while KotaiPool.fill(pool, target, budget, make) > 0 do
		rounds += 1
	end
	return rounds
end

test("先読みは1回に budget 体ずつ作ってプールに置き、先読みの数で止まる", function()
	local pool = KotaiPool.new(60)
	local make, made = counter()
	expect(KotaiPool.fill(pool, 40, 2, make)).toBe(2)
	expect(#pool.idle).toBe(2)
	expect(prewarm(pool, 40, 2, make)).toBe(19)
	expect(made()).toBe(40)
	expect(KotaiPool.stats(pool)).toEqual({
		created = 40,
		taken = 0,
		returned = 0,
		destroyed = 0,
		idle = 40,
		inUse = 0,
	})
	expect(KotaiPool.fill(pool, 40, 2, make)).toBe(0)
end)

test("先読みで作った数を超えずに、出入りを繰り返せる", function()
	local pool = KotaiPool.new(60)
	local make, made = counter()
	prewarm(pool, 40, 2, make)
	-- 東の部隊の 30 体と、本陣の部隊の 10 体を交互に出し入れする
	for _ = 1, 5 do
		for _, count in { 30, 10 } do
			local out = {}
			for _ = 1, count do
				local item, reused = KotaiPool.take(pool, make)
				expect(reused).toBe(true)
				table.insert(out, item)
			end
			for _, item in out do
				expect(KotaiPool.put(pool, item)).toBe(true)
			end
		end
	end
	expect(made()).toBe(40)
	expect(KotaiPool.stats(pool)).toEqual({
		created = 40,
		taken = 200,
		returned = 200,
		destroyed = 0,
		idle = 40,
		inUse = 0,
	})
end)

test(
	"乱数で出入りを 200 回混ぜても、出ている数が先読みの数以下なら作り足さない",
	function()
		-- 種を固定した乱数（線形合同法）
		local value = 83
		local function nextNumber(max: number): number
			value = (value * 1103515245 + 12345) % 2147483648
			return math.floor(value / 2147483648 * max)
		end
		local pool = KotaiPool.new(60)
		local make, made = counter()
		prewarm(pool, 40, 2, make)
		local out: { number } = {}
		for _ = 1, 200 do
			-- 出ている数が 40 を超えない範囲で取り出し、出ている体のうち何体かを返す
			for _ = 1, nextNumber(41 - #out) do
				table.insert(out, (KotaiPool.take(pool, make)))
			end
			for _ = 1, nextNumber(#out + 1) do
				expect(KotaiPool.put(pool, table.remove(out, 1 + nextNumber(#out)) :: number)).toBe(true)
			end
			local stats = KotaiPool.stats(pool)
			expect(stats.created).toBe(40)
			expect(stats.inUse).toBe(#out)
			expect(stats.idle + stats.inUse).toBe(40)
			-- 先読みし直しても、出ている体を数えるので作り足さない
			expect(KotaiPool.fill(pool, 40, 2, make)).toBe(0)
		end
		expect(made()).toBe(40)
		expect(pool.destroyed).toBe(0)
	end
)

test(
	"既定の先読み（Config の KotaiPool 節）は、1フレームに両軍で合わせて PrewarmPerFrame 体まで作って1人の上限の数をそろえ、その数を出し入れしても作り足さず、倒れた体を見せている間に作り足した分もプールに置ける",
	function()
		local pool = Config.KotaiPool
		local p = Config.GeninKotai
		-- 1人のときに軍ごとに出せる一番多い数（敵軍は上限まで、味方軍は上限 × 割合の切り捨て）
		local most = { Tekigun = p.MaxKotai, Mikatagun = math.floor(p.MaxKotai * p.MikataRate + 1e-9) }
		local make, made = counter()
		local pools: { [Gun.Gun]: KotaiPool.Pool<number> } = {}
		for _, gun in Gun.list do
			pools[gun] = KotaiPool.new(pool.MaxIdle[gun])
		end
		-- EnemyService の先読みと同じく、1フレームの数を両軍のひな形で分け合う
		local frames = 0
		while true do
			local thisFrame = 0
			for _, gun in Gun.list do
				thisFrame += KotaiPool.fill(pools[gun], pool.Prewarm[gun], pool.PrewarmPerFrame - thisFrame, make)
			end
			if thisFrame == 0 then
				break
			end
			expect(thisFrame <= pool.PrewarmPerFrame).toBe(true)
			frames += 1
		end
		expect(made()).toBe(most.Tekigun + most.Mikatagun)
		expect(frames).toBe(math.ceil((most.Tekigun + most.Mikatagun) / pool.PrewarmPerFrame))
		for _, gun in Gun.list do
			local bodies = pools[gun]
			expect(KotaiPool.alive(bodies)).toBe(most[gun])
			-- 1人の上限の数を出し入れしても作り足さない
			for _ = 1, 3 do
				local out = {}
				for _ = 1, most[gun] do
					local item, reused = KotaiPool.take(bodies, make)
					expect(reused).toBe(true)
					table.insert(out, item)
				end
				for _, item in out do
					expect(KotaiPool.put(bodies, item)).toBe(true)
				end
			end
			expect(KotaiPool.alive(bodies)).toBe(most[gun])
			-- 上限の数が出ている間に、倒れた体を見せている分を置ける数まで作り足しても、返すときは全部プールに置ける
			local out = {}
			for _ = 1, pool.MaxIdle[gun] do
				table.insert(out, (KotaiPool.take(bodies, make)))
			end
			expect(KotaiPool.alive(bodies)).toBe(pool.MaxIdle[gun])
			for _, item in out do
				expect(KotaiPool.put(bodies, item)).toBe(true)
			end
			expect(bodies.destroyed).toBe(0)
		end
	end
)

test(
	"プールが空なら作って渡し、作った数に数える（取り出した数には数えない）",
	function()
		local pool = KotaiPool.new(10)
		local make, made = counter()
		local first, reused = KotaiPool.take(pool, make)
		expect(first).toBe(1)
		expect(reused).toBe(false)
		expect(pool.created).toBe(1)
		expect(pool.taken).toBe(0)
		expect(KotaiPool.put(pool, first)).toBe(true)
		local again, reusedAgain = KotaiPool.take(pool, make)
		expect(again).toBe(1)
		expect(reusedAgain).toBe(true)
		expect(made()).toBe(1)
		expect(pool.taken).toBe(1)
		expect(pool.returned).toBe(1)
	end
)

test("上限を超えて返した体は置かずに、壊した数に数える", function()
	local pool = KotaiPool.new(3)
	local make = counter()
	local out = {}
	for _ = 1, 5 do
		table.insert(out, (KotaiPool.take(pool, make)))
	end
	local kept = 0
	for _, item in out do
		if KotaiPool.put(pool, item) then
			kept += 1
		end
	end
	expect(kept).toBe(3)
	expect(KotaiPool.stats(pool)).toEqual({
		created = 5,
		taken = 0,
		returned = 3,
		destroyed = 2,
		idle = 3,
		inUse = 0,
	})
end)

test("先読みは、出ている体も数えて足りない分だけ作る", function()
	local pool = KotaiPool.new(60)
	local make, made = counter()
	-- 先読みが終わる前に 6 体を出した（プールが空なので作って渡した）
	for _ = 1, 6 do
		KotaiPool.take(pool, make)
	end
	expect(KotaiPool.shortage(pool, 10)).toBe(4)
	prewarm(pool, 10, 3, make)
	expect(made()).toBe(10)
	expect(#pool.idle).toBe(4)
	expect(KotaiPool.stats(pool).inUse).toBe(6)
end)

test("先読みは、プールの上限を超えては作らない", function()
	local pool = KotaiPool.new(5)
	local make, made = counter()
	prewarm(pool, 10, 4, make)
	expect(made()).toBe(5)
	expect(#pool.idle).toBe(5)
	expect(KotaiPool.shortage(pool, 10)).toBe(5)
end)

test(
	"片付けはプールの体をすべて外して壊した数に数え、次の先読みで作り直す",
	function()
		local pool = KotaiPool.new(60)
		local make, made = counter()
		prewarm(pool, 10, 2, make)
		local drained = KotaiPool.drain(pool)
		expect(#drained).toBe(10)
		expect(#pool.idle).toBe(0)
		expect(pool.destroyed).toBe(10)
		expect(KotaiPool.shortage(pool, 10)).toBe(10)
		prewarm(pool, 10, 2, make)
		expect(made()).toBe(20)
		expect(KotaiPool.alive(pool)).toBe(10)
	end
)

test(
	"上限の付け替えは、広げればそのまま置け、狭めれば多く置いてある体だけを外して壊した数に数える（#203）",
	function()
		local pool = KotaiPool.new(5)
		local make, made = counter()
		-- 広げると、先読みが新しい上限まで作れる（外す体は無い）
		expect(#KotaiPool.setLimit(pool, 12)).toBe(0)
		prewarm(pool, 10, 4, make)
		expect(made()).toBe(10)
		expect(pool.limit).toBe(12)
		-- 狭めると、多い分だけを外す。作ってまだ壊していない数は残った数
		local hazushita = KotaiPool.setLimit(pool, 6)
		expect(#hazushita).toBe(4)
		expect(#pool.idle).toBe(6)
		expect(pool.destroyed).toBe(4)
		expect(KotaiPool.alive(pool)).toBe(6)
		-- 同じ上限なら何も外さない。端数は切り捨て、負の数は 0
		expect(#KotaiPool.setLimit(pool, 6.9)).toBe(0)
		expect(pool.limit).toBe(6)
		expect(#KotaiPool.setLimit(pool, -1)).toBe(6)
		expect(pool.limit).toBe(0)
	end
)

test("出ている間に壊れた体は壊した数に数え、先読みで作り足す", function()
	local pool = KotaiPool.new(60)
	local make, made = counter()
	prewarm(pool, 4, 4, make)
	KotaiPool.take(pool, make)
	KotaiPool.discard(pool)
	expect(KotaiPool.stats(pool)).toEqual({
		created = 4,
		taken = 1,
		returned = 0,
		destroyed = 1,
		idle = 3,
		inUse = 0,
	})
	expect(KotaiPool.fill(pool, 4, 4, make)).toBe(1)
	expect(made()).toBe(5)
end)

test("上限と先読みの数と budget は整数に切り捨て、負の数は 0 にする", function()
	local pool = KotaiPool.new(-3)
	local make = counter()
	expect(pool.limit).toBe(0)
	expect(KotaiPool.fill(pool, 5, 2, make)).toBe(0)
	local other = KotaiPool.new(4.9)
	expect(other.limit).toBe(4)
	expect(KotaiPool.fill(other, 3.7, 2.5, make)).toBe(2)
	expect(KotaiPool.shortage(other, 3.7)).toBe(1)
	expect(KotaiPool.shortage(other, -1)).toBe(0)
end)

test(
	"遅れて届く飛び道具は、判定を出したときと届いたときで体を出した回の印が違えば当てない（技と型）",
	function()
		-- 体を使い回すので、飛び道具の判定を出してから届くまでに、同じ体が部隊へ戻って別の場所に出し直されることがある。
		-- 遅らせて当てる実サービス（プレイヤーの技と、上忍・首領の型）が、判定を出したときの印（EnemyService.useOf）を覚え、
		-- 届いたときに照合していることを確かめる。印は体を出すたびに増やす
		for _, path in { "src/server/Services/CombatService.luau", "src/server/Services/JoninKotaiService.luau" } do
			local source = testkit.readFile(path) :: string
			expect(source ~= nil).toBe(true)
			local count = 0
			local from = 1
			while true do
				local start = string.find(source, "task.delay(target.delay,", from, true)
				if not start then
					break
				end
				count += 1
				local before = string.sub(source, math.max(start - 120, 1), start)
				expect(string.find(before, "local use = EnemyService.useOf(target.ref)", 1, true) ~= nil).toBe(true)
				local after = string.sub(source, start, start + 120)
				expect(string.find(after, "if EnemyService.useOf(target.ref) == use then", 1, true) ~= nil).toBe(true)
				from = start + 1
			end
			-- 遅らせる当たりは飛び道具（target.delay）の1か所だけ
			expect(count).toBe(1)
		end
		local enemyService = testkit.readFile("src/server/Services/EnemyService.luau") :: string
		expect(string.find(enemyService, "rig.uses += 1", 1, true) ~= nil).toBe(true)
		expect(string.find(enemyService, "return if rig and enemies[ref] then rig.uses else nil", 1, true) ~= nil).toBe(
			true
		)
	end
)
