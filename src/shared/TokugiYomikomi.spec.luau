--!strict
-- 特技の記録の読み込みが遅い・失敗するときの、補正の固定と巻物の保存（#150 の PM判断 2026-11-05 15:45）。
-- 本物の src/server/PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 固定は TokugiService.lock と同じ計算（読めていれば今の記録から、読めていなければ補正なし）。

local luau = require("@lune/luau")

local Config = require("./Config")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Change = Tokugi.Change
type Data = Tokugi.Data

-- 待っている処理を、時計を進めた分だけ動かす
local function newClock()
	local now = 0
	local sleeping: { { at: number, co: thread } } = {}
	local clock = {}
	function clock.spawn(fn: (...any) -> (), ...: any)
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			error(err, 0)
		end
	end
	function clock.wait(seconds: number?)
		-- 秒を省いた task.wait は次のフレーム（0 にすると、同じ時刻で待ち続ける処理から先へ進まない）
		table.insert(sleeping, { at = now + (seconds or 1 / 60), co = coroutine.running() })
		return coroutine.yield()
	end
	function clock.advance(seconds: number)
		local target = now + seconds
		while true do
			local nextIndex: number? = nil
			for index, item in sleeping do
				if item.at <= target and (not nextIndex or item.at < sleeping[nextIndex].at) then
					nextIndex = index
				end
			end
			if not nextIndex then
				break
			end
			local item = table.remove(sleeping, nextIndex) :: { at: number, co: thread }
			now = math.max(now, item.at)
			local ok, err = coroutine.resume(item.co)
			if not ok then
				error(err, 0)
			end
		end
		now = target
	end
	return clock
end

-- 接続した関数は Roblox と同じく別のスレッドで動かす（読み込みで待つのがテストの本体を止めない）
local function newSignal(clock: any)
	local handlers: { (...any) -> () } = {}
	return {
		Connect = function(_, handler: (...any) -> ())
			table.insert(handlers, handler)
			return { Disconnect = function() end }
		end,
		fire = function(...: any)
			for _, handler in handlers do
				clock.spawn(handler, ...)
			end
		end,
	}
end

-- 作り物の DataStore。readDelay 秒後に読めて、failReads 回まで読み、failWrites 回まで書きに失敗する。hang なら読みが返らない
local function newWorld(saved: Data?)
	local clock = newClock()
	local added, removing = newSignal(clock), newSignal(clock)
	local world = {
		clock = clock,
		saved = saved,
		readDelay = 0.2,
		writeDelay = 0.1,
		failReads = 0,
		failWrites = 0,
		hang = false,
		reads = 0,
		writes = 0,
		added = added,
		removing = removing,
	}
	local dataStore = {}
	function dataStore.GetAsync(_, key: string): any
		if key == "Probe" then
			return nil
		end
		world.reads += 1
		if world.hang then
			coroutine.yield()
		end
		clock.wait(world.readDelay)
		if world.failReads > 0 then
			world.failReads -= 1
			error("read failed", 0)
		end
		return world.saved
	end
	function dataStore.UpdateAsync(_, _key: string, update: (old: any) -> any): any
		clock.wait(world.writeDelay)
		if world.failWrites > 0 then
			world.failWrites -= 1
			error("write failed", 0)
		end
		world.writes += 1
		world.saved = update(world.saved)
		return world.saved
	end
	local services: { [string]: any } = {
		DataStoreService = {
			GetDataStore = function()
				return dataStore
			end,
		},
		Players = {
			PlayerAdded = added,
			PlayerRemoving = removing,
			GetPlayers = function()
				return {}
			end,
		},
		RunService = {
			IsStudio = function()
				return false
			end,
		},
	}
	local environment = {
		game = {
			GameId = 1,
			GetService = function(_, name: string)
				return services[name]
			end,
			BindToClose = function() end,
		},
		task = { spawn = clock.spawn, wait = clock.wait },
		warn = function() end,
		Instance = {
			new = function(_className: string)
				local signal = newSignal(clock)
				return {
					Event = signal,
					Fire = function(_, ...: any)
						signal.fire(...)
					end,
				}
			end,
		},
	}
	local source = testkit.readFile("src/server/PlayerStore.luau") :: string
	local PlayerStore = luau.load(source, { debugName = "PlayerStore", environment = environment })()
	local store = PlayerStore.new({
		name = "Tokugi",
		new = Tokugi.new,
		normalize = Tokugi.normalize,
		apply = Tokugi.apply,
	})
	store.start()
	return world, store
end

local PLAYER = { UserId = 1, Name = "A" }

local function oboeta(makimono: number): Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

-- TokugiService.lock と同じ固定
local function kotei(store: any): { any }
	local data = if store.isLoaded(PLAYER) then store.get(PLAYER) else Tokugi.new()
	return Tokugi.modifiersOf(Tokugi.recordOf(data, "Jin"), Tokugi.treeOf("Jin"))
end

local function jin(data: Data): Tokugi.CharacterRecord
	return Tokugi.recordOf(data, "Jin")
end

test("読み込み済みなら待たず、覚えた特技の補正を固定できる（#150）", function()
	local world, store = newWorld(oboeta(5))
	world.added.fire(PLAYER)
	world.clock.advance(0.2)
	expect(store.isReady(PLAYER)).toBe(true)
	expect(store.isLoaded(PLAYER)).toBe(true)
	-- 入室の直後でも、読み終えていれば待たせない
	expect(Tokugi.checkYomikomi(store.isReady(PLAYER), 0.2)).toBe(nil)
	expect(#kotei(store)).toBe(1)
end)

test(
	"読み終える前に固定すると補正が空になり、読み終えても後から足されない。だから読んでいる間はキャラクターを選べない（#150）",
	function()
		local world, store = newWorld(oboeta(5))
		world.readDelay = 2
		world.added.fire(PLAYER)
		world.clock.advance(1)
		expect(store.isReady(PLAYER)).toBe(false)
		-- 再現: この時点で出撃すると、覚えた特技があるのに補正が空
		local ima = kotei(store)
		expect(#ima).toBe(0)
		-- 準備の確かめは本人へ理由を返す
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), 1)).toBe("TokugiNotLoaded")
		world.clock.advance(1)
		expect(store.isReady(PLAYER)).toBe(true)
		-- 固定した補正は戦闘の途中で増えない（前に固定した表のまま）。次の固定から効く
		expect(#ima).toBe(0)
		expect(#kotei(store)).toBe(1)
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), 2)).toBe(nil)
	end
)

test(
	"読み込みが全部失敗しても待ち続けず、保存済みの記録は上書きしない。巻物は今ある記録へ足す（#150）",
	function()
		local world, store = newWorld(oboeta(5))
		world.failReads = 3
		world.added.fire(PLAYER)
		-- 3 回の読み（0.2 秒ずつ）と、間の 1 秒と 2 秒
		world.clock.advance(3.6)
		expect(world.reads).toBe(3)
		expect(store.isReady(PLAYER)).toBe(true)
		expect(store.isLoaded(PLAYER)).toBe(false)
		-- 待たせずに選べて、この戦いは補正なし（画面の「特技なし」は loaded が false の間）
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), 3.6)).toBe(nil)
		expect(#kotei(store)).toBe(0)
		-- 読めないままでは何も書かない
		expect(world.writes).toBe(0)
		expect(jin(world.saved :: Data).makimono).toBe(5)
		-- 決着の巻物は保存済みの記録に足す。覚えた特技も残る
		expect(store.change(PLAYER, { character = "Jin", makimono = 4 })).toBe(true)
		world.clock.advance(0.1)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		expect(jin(world.saved :: Data).tokugi).toEqual({ "Goriki1" })
		-- 書けたので、読めた扱いになって本人の記録も戻り、次の固定から補正が効く
		expect(store.isLoaded(PLAYER)).toBe(true)
		expect(jin(store.get(PLAYER)).makimono).toBe(9)
		expect(#kotei(store)).toBe(1)
	end
)

test(
	"読み込みが返らなくても上限の秒を過ぎたら選べて、記録は消えない（#150）",
	function()
		local world, store = newWorld(oboeta(5))
		world.hang = true
		world.added.fire(PLAYER)
		world.clock.advance(Config.Tokugi.YomikomiMachi - 1)
		expect(store.isReady(PLAYER)).toBe(false)
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), Config.Tokugi.YomikomiMachi - 1)).toBe("TokugiNotLoaded")
		world.clock.advance(1)
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), Config.Tokugi.YomikomiMachi)).toBe(nil)
		expect(#kotei(store)).toBe(0)
		store.change(PLAYER, { character = "Jin", makimono = 2 })
		world.clock.advance(0.1)
		expect(jin(world.saved :: Data).makimono).toBe(7)
		expect(jin(world.saved :: Data).tokugi).toEqual({ "Goriki1" })
	end
)

test(
	"読み終える前に決着して渡した巻物は、読みと保存のどちらが先でも 1 回だけ入る（#150）",
	function()
		-- 保存が先に終わり、後から返った読みは捨てる
		do
			local world, store = newWorld(oboeta(5))
			world.readDelay = 1
			world.added.fire(PLAYER)
			store.change(PLAYER, { character = "Jin", makimono = 3 })
			world.clock.advance(1)
			expect(store.isReady(PLAYER)).toBe(true)
			expect(jin(world.saved :: Data).makimono).toBe(8)
			expect(jin(store.get(PLAYER)).makimono).toBe(8)
			expect(jin(store.get(PLAYER)).tokugi).toEqual({ "Goriki1" })
			expect(world.writes).toBe(1)
		end
		-- 読みが先に返り、溜めた変更を当て直してから保存が終わる
		do
			local world, store = newWorld(oboeta(5))
			world.readDelay = 0.2
			world.writeDelay = 1
			world.added.fire(PLAYER)
			store.change(PLAYER, { character = "Jin", makimono = 3 })
			world.clock.advance(0.5)
			expect(jin(store.get(PLAYER)).makimono).toBe(8)
			world.clock.advance(1)
			expect(jin(world.saved :: Data).makimono).toBe(8)
			expect(jin(store.get(PLAYER)).makimono).toBe(8)
			expect(world.writes).toBe(1)
		end
	end
)

test("巻物の保存が全部失敗しても溜めておき、退室のときに書く（#150）", function()
	local world, store = newWorld(oboeta(5))
	world.added.fire(PLAYER)
	world.clock.advance(0.2)
	world.failWrites = 3
	store.change(PLAYER, { character = "Jin", makimono = 4 })
	world.clock.advance(4)
	expect(jin(world.saved :: Data).makimono).toBe(5)
	-- 画面の記録は失わない
	expect(jin(store.get(PLAYER)).makimono).toBe(9)
	expect(store.describe(PLAYER).pending).toBe(1)
	world.removing.fire(PLAYER)
	world.clock.advance(1)
	expect(jin(world.saved :: Data).makimono).toBe(9)
	expect(world.writes).toBe(1)
end)
