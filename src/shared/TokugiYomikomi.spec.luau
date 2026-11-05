--!strict
-- 特技の記録の読み込みが遅い・失敗するときの、補正の固定と巻物の保存（#150 の PM判断 2026-11-05 15:45）。
-- 本物の src/server/PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 熟練度（Jukurendo）も同じ部品なので、同じ作り物で確かめる。
-- 固定は TokugiService.lock と同じ関数（Tokugi.koteiOf）。選択の断りの配線だけは、下の「つながっている」で文字を確かめ、
-- 実際に断ることは Issue の Studio の表で確かめる。

local luau = require("@lune/luau")

local Config = require("./Config")
local Jukurendo = require("./Jukurendo")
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
	function clock.now(): number
		return now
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

-- 作り物の DataStore。readDelay 秒後に読めて、failReads 回まで読み、failWrites 回まで書きに失敗する。hang の間は読みが返らない
-- （返るのは読み始めたときの記録）。probeHang の間は始めの確認の読みが返らず、probeFail なら失敗する。
-- openFail の間は GetDataStore そのものが失敗する。studio なら Studio の中。spec を省くと特技の記録
type Options = {
	probeFail: boolean?,
	probeHang: boolean?,
	openFail: boolean?,
	studio: boolean?,
	spec: any?,
}

local function newWorld(saved: any, options: Options?)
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
		probeHang = options ~= nil and options.probeHang == true,
		probeFail = options ~= nil and options.probeFail == true,
		openFail = options ~= nil and options.openFail == true,
		reads = 0,
		writes = 0,
		probes = 0,
		warnings = {} :: { string },
		closed = false,
		added = added,
		removing = removing,
	}
	local dataStore = {}
	function dataStore.GetAsync(_, key: string): any
		if key == "Probe" then
			world.probes += 1
			while world.probeHang do
				clock.wait()
			end
			if world.probeFail then
				error("probe failed", 0)
			end
			return nil
		end
		world.reads += 1
		local snapshot = world.saved
		while world.hang do
			clock.wait()
		end
		clock.wait(world.readDelay)
		if world.failReads > 0 then
			world.failReads -= 1
			error("read failed", 0)
		end
		return snapshot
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
	function dataStore.RemoveAsync(_, _key: string): any
		clock.wait(world.writeDelay)
		world.saved = nil
		return nil
	end
	local onClose: () -> () = function() end
	local services: { [string]: any } = {
		DataStoreService = {
			GetDataStore = function()
				if world.openFail then
					error("GetDataStore failed", 0)
				end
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
		ReplicatedStorage = { Shared = { Config = Config } },
		RunService = {
			IsStudio = function()
				return options ~= nil and options.studio == true
			end,
		},
	}
	local environment = {
		game = {
			GameId = 1,
			GetService = function(_, name: string)
				return services[name]
			end,
			BindToClose = function(_, close: () -> ())
				onClose = close
			end,
		},
		task = { spawn = clock.spawn, wait = clock.wait },
		os = { clock = clock.now },
		require = function(module: any)
			return module
		end,
		warn = function(text: string)
			table.insert(world.warnings, text)
		end,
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
	local store = PlayerStore.new((options and options.spec) or {
		name = "Tokugi",
		new = Tokugi.new,
		normalize = Tokugi.normalize,
		apply = Tokugi.apply,
	})
	store.start()
	-- サーバーを閉じる（BindToClose の関数が終わると closed が true）
	function world.closeServer()
		clock.spawn(function()
			onClose()
			world.closed = true
		end)
	end
	return world, store
end

-- 警告のうち text を含むものの数
local function warned(world: any, text: string): number
	local count = 0
	for _, warning in world.warnings do
		if string.find(warning, text, 1, true) then
			count += 1
		end
	end
	return count
end

local PLAYER = { UserId = 1, Name = "A" }

local function oboeta(makimono: number): Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

-- TokugiService.lock と同じ固定
local function kotei(store: any): { any }
	return Tokugi.koteiOf(store.isLoaded(PLAYER), store.get(PLAYER), "Jin")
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
	expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe(nil)
	expect(#kotei(store)).toBe(1)
end)

test(
	"読み終える前に固定すると補正が空になる。読んでいる間はキャラクターを選べず、読み終えた後の固定から効く（#150）",
	function()
		local world, store = newWorld(oboeta(5))
		world.readDelay = 2
		world.added.fire(PLAYER)
		world.clock.advance(1)
		expect(store.isReady(PLAYER)).toBe(false)
		-- 再現: この時点で出撃すると、覚えた特技があるのに補正が空
		expect(#kotei(store)).toBe(0)
		-- 準備の確かめは本人へ理由を返す
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe("TokugiNotLoaded")
		world.clock.advance(1)
		expect(store.isReady(PLAYER)).toBe(true)
		expect(#kotei(store)).toBe(1)
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe(nil)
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
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe(nil)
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
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe("TokugiNotLoaded")
		world.clock.advance(1)
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe(nil)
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

test(
	"本番で確認の読みが失敗しても、メモリへ落とさず本物の記録を読んで書く（#150）",
	function()
		local world, store = newWorld(oboeta(5), { probeFail = true })
		world.added.fire(PLAYER)
		world.clock.advance(0.2)
		expect(store.describe(PLAYER).store).toBe("DataStore")
		expect(store.isLoaded(PLAYER)).toBe(true)
		expect(#kotei(store)).toBe(1)
		store.change(PLAYER, { character = "Jin", makimono = 2 })
		world.clock.advance(0.1)
		expect(jin(world.saved :: Data).makimono).toBe(7)
	end
)

test(
	"本番で確認も読み込みも失敗したら、読めた扱いにせず、巻物は本物の記録へ足す（#150）",
	function()
		local world, store = newWorld(oboeta(5), { probeFail = true })
		world.failReads = 3
		world.added.fire(PLAYER)
		world.clock.advance(3.6)
		expect(store.isReady(PLAYER)).toBe(true)
		expect(store.isLoaded(PLAYER)).toBe(false)
		expect(#kotei(store)).toBe(0)
		store.change(PLAYER, { character = "Jin", makimono = 2 })
		world.clock.advance(0.1)
		expect(jin(world.saved :: Data).makimono).toBe(7)
	end
)

test(
	"Studio で API を許していなければ今までどおりメモリに保存し、本物の記録に触らない（#150）",
	function()
		local world, store = newWorld(oboeta(5), { probeFail = true, studio = true })
		world.added.fire(PLAYER)
		world.clock.advance(0.2)
		expect(store.describe(PLAYER).store).toBe("Memory")
		expect(store.isLoaded(PLAYER)).toBe(true)
		store.change(PLAYER, { character = "Jin", makimono = 2 })
		world.clock.advance(0.1)
		expect(world.writes).toBe(0)
		expect(jin(world.saved :: Data).makimono).toBe(5)
	end
)

-- 1 戦の長さの目安（秒）。確認の読みが「10 秒＋1 戦」返らない場面に使う
local ISSEN = 300
local JOGEN = Config.Tokugi.YomikomiMachi + ISSEN
-- 保存を全部失敗させ、やり直しの間（1 秒と 2 秒）を過ぎるまでの秒
local ZENSHIPPAI = 4

test("通常は確認の読みを待たず、すぐ読み終えて、未保存にならない（#150）", function()
	local world, store = newWorld(oboeta(5))
	world.added.fire(PLAYER)
	world.clock.advance(0.2)
	expect(store.isLoaded(PLAYER)).toBe(true)
	expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe(nil)
	expect(world.probes).toBe(0)
	expect(store.change(PLAYER, { character = "Jin", makimono = 1 })).toBe(true)
	world.clock.advance(0.1)
	expect(jin(world.saved :: Data).makimono).toBe(6)
	expect(store.describe(PLAYER).unsaved).toBe(false)
end)

test(
	"本番で確認の読みが 10 秒＋1 戦返らなくても、記録を作って読み、決着の巻物を 1 回だけ足す（#150）",
	function()
		local world, store = newWorld(oboeta(5), { probeHang = true })
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		-- 再現: 前は確認が終わるまで記録が無く、ここで false になって巻物が落ちた
		expect(store.change(PLAYER, { character = "Jin", makimono = 4 })).toBe(true)
		world.clock.advance(0.1)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		expect(jin(world.saved :: Data).tokugi).toEqual({ "Goriki1" })
		expect(world.writes).toBe(1)
		expect(store.isLoaded(PLAYER)).toBe(true)
		expect(#kotei(store)).toBe(1)
		expect(world.probes).toBe(0)
	end
)

test(
	"本番で確認も本人の読みも返らないまま決着しても 1 回だけ足し、遅れて返った古い読みで戻さない（#150）",
	function()
		local world, store = newWorld(oboeta(5), { probeHang = true })
		world.hang = true
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		expect(store.isReady(PLAYER)).toBe(false)
		expect(Tokugi.checkYomikomi(store.isReady(PLAYER), world.clock.now())).toBe(nil)
		expect(#kotei(store)).toBe(0)
		expect(store.change(PLAYER, { character = "Jin", makimono = 4 })).toBe(true)
		world.clock.advance(0.1)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		-- 読み始めたときの古い記録（5 本）が返る
		world.hang = false
		world.clock.advance(1)
		expect(store.isReady(PLAYER)).toBe(true)
		expect(jin(store.get(PLAYER)).makimono).toBe(9)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		expect(world.writes).toBe(1)
	end
)

test(
	"読みが返らないまま保存も全部失敗し、後から読みが返っても、退室のときに 1 回だけ書く（#150）",
	function()
		local world, store = newWorld(oboeta(5), { probeHang = true })
		world.hang = true
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		world.failWrites = 3
		expect(store.change(PLAYER, { character = "Jin", makimono = 4 })).toBe(true)
		world.clock.advance(ZENSHIPPAI)
		expect(world.writes).toBe(0)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(store.isLoaded(PLAYER)).toBe(false)
		-- 読みが返ったら、溜めた変更を読んだ記録に当て直す（まだ書けていない）
		world.hang = false
		world.clock.advance(1)
		expect(store.isLoaded(PLAYER)).toBe(true)
		expect(jin(store.get(PLAYER)).makimono).toBe(9)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		world.removing.fire(PLAYER)
		world.clock.advance(1)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		expect(world.writes).toBe(1)
	end
)

test(
	"Studio で確認の読みが返らない間の変更は溜め、返ったら記録に当て直して 1 回だけ書く（#150）",
	function()
		local world, store = newWorld(oboeta(5), { studio = true, probeHang = true })
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		expect(store.describe(PLAYER).store).toBe("Opening")
		expect(store.isReady(PLAYER)).toBe(false)
		expect(store.change(PLAYER, { character = "Jin", makimono = 4 })).toBe(true)
		world.clock.advance(1)
		expect(world.writes).toBe(0)
		expect(jin(world.saved :: Data).makimono).toBe(5)
		expect(store.reset(PLAYER)).toBe(false)
		world.probeHang = false
		world.clock.advance(1)
		expect(store.describe(PLAYER).store).toBe("DataStore")
		expect(store.isReady(PLAYER)).toBe(true)
		expect(store.isLoaded(PLAYER)).toBe(true)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		expect(jin(store.get(PLAYER)).makimono).toBe(9)
		expect(jin(store.get(PLAYER)).tokugi).toEqual({ "Goriki1" })
		expect(world.writes).toBe(1)
	end
)

test("Studio で確認の読みが返る前に退室しても、返ってから 1 回だけ書く（#150）", function()
	local world, store = newWorld(oboeta(5), { studio = true, probeHang = true })
	world.added.fire(PLAYER)
	world.clock.advance(JOGEN)
	store.change(PLAYER, { character = "Jin", makimono = 4 })
	world.removing.fire(PLAYER)
	world.clock.advance(ISSEN)
	expect(world.writes).toBe(0)
	world.probeHang = false
	world.clock.advance(1)
	expect(jin(world.saved :: Data).makimono).toBe(9)
	expect(world.writes).toBe(1)
	expect(store.describe(PLAYER).pending).toBe(0)
end)

test(
	"退室→確認の読みが返る→保存の全失敗の順でも未保存を知らせ、書けるまでやり直して 1 回だけ書く（#150）",
	function()
		local world, store = newWorld(oboeta(5), { studio = true, probeHang = true })
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		store.change(PLAYER, { character = "Jin", makimono = 4 })
		world.removing.fire(PLAYER)
		world.clock.advance(ISSEN)
		-- 待っていた保存が 2 つ（変更のときと退室のとき）続けて走り、どちらも全部失敗する
		world.failWrites = 6
		world.probeHang = false
		world.clock.advance(ZENSHIPPAI * 2)
		expect(world.writes).toBe(0)
		expect(jin(world.saved :: Data).makimono).toBe(5)
		expect(warned(world, "未保存")).toBe(2)
		-- 退室した後も、サーバーがある間は書き直す
		expect(store.describe(PLAYER).pending).toBe(1)
		world.clock.advance(Config.PlayerStore.KakinaoshiMachi + 1)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		expect(world.writes).toBe(1)
		expect(store.describe(PLAYER).pending).toBe(0)
	end
)

test(
	"Studio で確認の読みが失敗したら、溜めた変更はメモリにだけ 1 回入り、本物の記録に触らない（#150）",
	function()
		local world, store = newWorld(oboeta(5), { studio = true, probeHang = true })
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		store.change(PLAYER, { character = "Jin", makimono = 4 })
		world.removing.fire(PLAYER)
		world.clock.advance(1)
		world.probeFail = true
		world.probeHang = false
		world.clock.advance(1)
		expect(world.writes).toBe(0)
		expect(jin(world.saved :: Data).makimono).toBe(5)
		-- 同じ人が入り直すと、メモリの記録を読む
		local again = { UserId = 1, Name = "A" }
		world.added.fire(again)
		world.clock.advance(1)
		expect(store.describe(again).store).toBe("Memory")
		expect(store.isLoaded(again)).toBe(true)
		expect(jin(store.get(again)).makimono).toBe(4)
	end
)

test(
	"閉じるときに確認の読みが返らないと、溜めた変更だけ待って未保存を知らせる（#150）",
	function()
		-- 溜めた変更が無ければ待たない
		do
			local world, store = newWorld(oboeta(5), { studio = true, probeHang = true })
			world.added.fire(PLAYER)
			world.clock.advance(1)
			expect(store.describe(PLAYER).pending).toBe(0)
			world.closeServer()
			expect(world.closed).toBe(true)
			expect(warned(world, "未保存")).toBe(0)
		end
		do
			local world, store = newWorld(oboeta(5), { studio = true, probeHang = true })
			world.added.fire(PLAYER)
			world.clock.advance(1)
			store.change(PLAYER, { character = "Jin", makimono = 4 })
			world.closeServer()
			world.clock.advance(Config.PlayerStore.TojiruMachi - 1)
			expect(world.closed).toBe(false)
			world.clock.advance(2)
			expect(world.closed).toBe(true)
			expect(warned(world, "未保存")).toBe(1)
			expect(jin(world.saved :: Data).makimono).toBe(5)
		end
	end
)

test(
	"本番で保存が全部失敗している間は未保存を出し、戻ったら 1 回だけ書いて消す（#150）",
	function()
		local world, store = newWorld(oboeta(5))
		local fired = 0
		store.changed:Connect(function()
			fired += 1
		end)
		world.added.fire(PLAYER)
		world.clock.advance(0.2)
		world.failWrites = 3
		fired = 0
		store.change(PLAYER, { character = "Jin", makimono = 4 })
		expect(fired).toBe(1)
		-- 書いている間は未保存と言わない
		expect(store.isUnsaved(PLAYER)).toBe(false)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(store.describe(PLAYER).unsaved).toBe(true)
		-- 本人の画面へ知らせる
		expect(fired).toBe(2)
		expect(warned(world, "未保存")).toBe(1)
		store.change(PLAYER, { character = "Jin", makimono = 1 })
		world.clock.advance(0.1)
		expect(jin(world.saved :: Data).makimono).toBe(10)
		expect(world.writes).toBe(1)
		expect(store.isUnsaved(PLAYER)).toBe(false)
		expect(store.describe(PLAYER).pending).toBe(0)
		expect(fired).toBe(4)
	end
)

test(
	"本番で退室のときも保存が失敗したら、サーバーがある間やり直して 1 回だけ書く（#150）",
	function()
		local world, store = newWorld(oboeta(5))
		world.added.fire(PLAYER)
		world.clock.advance(0.2)
		world.failWrites = 3
		store.change(PLAYER, { character = "Jin", makimono = 4 })
		world.clock.advance(ZENSHIPPAI)
		world.failWrites = 3
		world.removing.fire(PLAYER)
		world.clock.advance(ZENSHIPPAI)
		expect(world.writes).toBe(0)
		expect(store.describe(PLAYER).pending).toBe(1)
		world.clock.advance(Config.PlayerStore.KakinaoshiMachi + 1)
		expect(jin(world.saved :: Data).makimono).toBe(9)
		expect(world.writes).toBe(1)
		expect(store.describe(PLAYER).pending).toBe(0)
	end
)

test(
	"本番で閉じるときに保存が戻れば書き、上限まで書けなければ未保存を知らせて終わる（#150）",
	function()
		-- 閉じる間に戻る
		do
			local world, store = newWorld(oboeta(5))
			world.added.fire(PLAYER)
			world.clock.advance(0.2)
			world.failWrites = 6
			store.change(PLAYER, { character = "Jin", makimono = 4 })
			world.closeServer()
			world.clock.advance(Config.PlayerStore.TojiruMachi)
			expect(world.closed).toBe(true)
			expect(jin(world.saved :: Data).makimono).toBe(9)
			expect(world.writes).toBe(1)
			expect(warned(world, "閉じる")).toBe(0)
		end
		-- 戻らない。成功を装わず、未保存の変更の数を残す
		do
			local world, store = newWorld(oboeta(5))
			world.added.fire(PLAYER)
			world.clock.advance(0.2)
			world.failWrites = math.huge
			store.change(PLAYER, { character = "Jin", makimono = 4 })
			world.clock.advance(ZENSHIPPAI)
			world.removing.fire(PLAYER)
			world.clock.advance(ZENSHIPPAI)
			world.closeServer()
			world.clock.advance(Config.PlayerStore.TojiruMachi + 1)
			expect(world.closed).toBe(true)
			expect(world.writes).toBe(0)
			expect(jin(world.saved :: Data).makimono).toBe(5)
			expect(warned(world, "閉じるまでに保存できなかった")).toBe(1)
		end
	end
)

test(
	"本番で GetDataStore そのものが失敗しても、メモリへ落とさず読めていない扱いにし、何も書かない（#150）",
	function()
		local world, store = newWorld(oboeta(5), { openFail = true })
		world.added.fire(PLAYER)
		world.clock.advance(ZENSHIPPAI)
		-- 再現: 前は kind が Memory になり、読めた扱い（loaded が true）で揮発の記録を作った
		expect(store.describe(PLAYER).store).toBe("Unavailable")
		expect(store.isReady(PLAYER)).toBe(true)
		expect(store.isLoaded(PLAYER)).toBe(false)
		expect(#kotei(store)).toBe(0)
		expect(store.change(PLAYER, { character = "Jin", makimono = 4 })).toBe(true)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isLoaded(PLAYER)).toBe(false)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(store.describe(PLAYER).pending).toBe(1)
		expect(world.writes).toBe(0)
		expect(jin(world.saved :: Data).makimono).toBe(5)
		-- 消す操作も成功を装わない（やり直しで待つので、別のスレッドで呼ぶ）
		local reset: boolean? = nil
		world.clock.spawn(function()
			reset = store.reset(PLAYER)
		end)
		world.clock.advance(ZENSHIPPAI)
		expect(reset).toBe(false)
		expect(jin(world.saved :: Data).makimono).toBe(5)
	end
)

test(
	"本番で GetDataStore が戻れば開き直し、読みも保存も本物の記録へ 1 回だけ行う（#150）",
	function()
		-- 読みのやり直しの間に戻る
		do
			local world, store = newWorld(oboeta(5), { openFail = true })
			world.added.fire(PLAYER)
			world.clock.advance(0.5)
			world.openFail = false
			world.clock.advance(1)
			expect(store.describe(PLAYER).store).toBe("DataStore")
			expect(store.isLoaded(PLAYER)).toBe(true)
			expect(#kotei(store)).toBe(1)
		end
		-- 全部失敗した後の変更で戻る。溜めた変更を今ある記録へ足す
		do
			local world, store = newWorld(oboeta(5), { openFail = true })
			world.added.fire(PLAYER)
			world.clock.advance(ZENSHIPPAI)
			store.change(PLAYER, { character = "Jin", makimono = 4 })
			world.clock.advance(ZENSHIPPAI)
			world.openFail = false
			store.change(PLAYER, { character = "Jin", makimono = 1 })
			world.clock.advance(0.1)
			expect(store.describe(PLAYER).store).toBe("DataStore")
			expect(jin(world.saved :: Data).makimono).toBe(10)
			expect(jin(world.saved :: Data).tokugi).toEqual({ "Goriki1" })
			expect(world.writes).toBe(1)
			expect(store.isLoaded(PLAYER)).toBe(true)
			expect(store.isUnsaved(PLAYER)).toBe(false)
			expect(#kotei(store)).toBe(1)
		end
	end
)

test(
	"本番で GetDataStore が戻らないまま閉じたら未保存を知らせ、入り直しても揮発の記録を読まない（#150）",
	function()
		local world, store = newWorld(oboeta(5), { openFail = true })
		world.added.fire(PLAYER)
		world.clock.advance(ZENSHIPPAI)
		store.change(PLAYER, { character = "Jin", makimono = 4 })
		world.clock.advance(ZENSHIPPAI)
		world.removing.fire(PLAYER)
		world.clock.advance(ZENSHIPPAI)
		local again = { UserId = 1, Name = "A" }
		world.added.fire(again)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isLoaded(again)).toBe(false)
		expect(jin(store.get(again)).makimono).toBe(0)
		world.closeServer()
		world.clock.advance(Config.PlayerStore.TojiruMachi + 1)
		expect(world.closed).toBe(true)
		expect(jin(world.saved :: Data).makimono).toBe(5)
		expect(warned(world, "閉じるまでに保存できなかった")).toBe(1)
	end
)

test(
	"Studio で GetDataStore そのものが失敗したら、今までどおりメモリに保存する（#150）",
	function()
		local world, store = newWorld(oboeta(5), { studio = true, openFail = true })
		world.added.fire(PLAYER)
		world.clock.advance(0.2)
		expect(store.describe(PLAYER).store).toBe("Memory")
		expect(store.isLoaded(PLAYER)).toBe(true)
		store.change(PLAYER, { character = "Jin", makimono = 2 })
		world.clock.advance(0.1)
		expect(store.describe(PLAYER).pending).toBe(0)
		expect(store.isUnsaved(PLAYER)).toBe(false)
		expect(jin(world.saved :: Data).makimono).toBe(5)
	end
)

-- 熟練度（JukurendoService が同じ PlayerStore に渡す形）
local JUKURENDO_SPEC = {
	name = "Jukurendo",
	new = Jukurendo.new,
	normalize = Jukurendo.normalize,
	apply = function(data: Jukurendo.Data, change: Jukurendo.Change): Jukurendo.Data
		return Jukurendo.apply(data, change)
	end,
}

local function jukurenSaved(buyu: number): Jukurendo.Data
	return { version = Jukurendo.VERSION, jukurendo = { Buyu = buyu }, hikei = { "Rakuseki" }, m1Checked = true }
end

test(
	"熟練度: 通常の読みと保存は今までどおり、覚えた秘計と確かめた印を残す（#150）",
	function()
		local world, store = newWorld(jukurenSaved(10), { spec = JUKURENDO_SPEC })
		world.added.fire(PLAYER)
		world.clock.advance(0.2)
		expect(store.isLoaded(PLAYER)).toBe(true)
		expect(table.find(Jukurendo.learned(store.get(PLAYER)), "Rakuseki") ~= nil).toBe(true)
		store.change(PLAYER, { jukurendo = { Buyu = 5 } })
		world.clock.advance(0.1)
		expect(world.saved.jukurendo.Buyu).toBe(15)
		expect(world.saved.m1Checked).toBe(true)
		expect(table.find(world.saved.hikei, "Rakuseki") ~= nil).toBe(true)
		expect(world.writes).toBe(1)
	end
)

test(
	"熟練度: 本番で確認の読みが返らなくても、決着の熟練度を 1 回だけ足す（#150）",
	function()
		local world, store = newWorld(jukurenSaved(10), { spec = JUKURENDO_SPEC, probeHang = true })
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		expect(store.change(PLAYER, { jukurendo = { Buyu = 5 } })).toBe(true)
		world.clock.advance(0.1)
		expect(world.saved.jukurendo.Buyu).toBe(15)
		expect(world.writes).toBe(1)
	end
)

test(
	"熟練度: Studio で確認の読みが返る前に受けた熟練度は、退室→返る→全失敗の順でも 1 回だけ足す（#150）",
	function()
		local world, store = newWorld(jukurenSaved(10), { spec = JUKURENDO_SPEC, studio = true, probeHang = true })
		world.added.fire(PLAYER)
		world.clock.advance(JOGEN)
		expect(store.change(PLAYER, { jukurendo = { Buyu = 5 } })).toBe(true)
		world.removing.fire(PLAYER)
		world.clock.advance(1)
		world.failWrites = 6
		world.probeHang = false
		world.clock.advance(ZENSHIPPAI * 2)
		expect(world.writes).toBe(0)
		expect(world.saved.jukurendo.Buyu).toBe(10)
		world.clock.advance(Config.PlayerStore.KakinaoshiMachi + 1)
		expect(world.saved.jukurendo.Buyu).toBe(15)
		expect(world.saved.m1Checked).toBe(true)
		expect(world.writes).toBe(1)
	end
)

test(
	"熟練度: 本番で GetDataStore が失敗しても読めた扱いにせず、戻ったら今ある記録へ足す（#150）",
	function()
		local world, store = newWorld(jukurenSaved(10), { spec = JUKURENDO_SPEC, openFail = true })
		world.added.fire(PLAYER)
		world.clock.advance(ZENSHIPPAI)
		-- M1 の確かめ（checkM1）は読めるまで走らない
		expect(store.isLoaded(PLAYER)).toBe(false)
		expect(store.change(PLAYER, { jukurendo = { Buyu = 5 } })).toBe(true)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isLoaded(PLAYER)).toBe(false)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(world.saved.jukurendo.Buyu).toBe(10)
		world.openFail = false
		store.change(PLAYER, { jukurendo = { Buyu = 1 } })
		world.clock.advance(0.1)
		expect(world.saved.jukurendo.Buyu).toBe(16)
		expect(table.find(world.saved.hikei, "Rakuseki") ~= nil).toBe(true)
		expect(world.saved.m1Checked).toBe(true)
		expect(store.isLoaded(PLAYER)).toBe(true)
	end
)

test("選択の断りと補正の固定が TokugiService につながっている（#150）", function()
	local tokugi = testkit.readFile("src/server/Services/TokugiService.luau") :: string
	local selection = testkit.readFile("src/server/Services/SelectionService.luau") :: string
	expect(string.find(tokugi, "SelectionService.setCharacterGuard(characterGuard)", 1, true) ~= nil).toBe(true)
	expect(string.find(tokugi, "Tokugi.koteiOf(loaded, store.get(player), characterId)", 1, true) ~= nil).toBe(true)
	expect(string.find(selection, "reject = characterGuard(player)", 1, true) ~= nil).toBe(true)
end)

test("未保存の様子と「特技なし」の置き場が画面につながっている（#150）", function()
	local tokugi = testkit.readFile("src/server/Services/TokugiService.luau") :: string
	local jukurendo = testkit.readFile("src/server/Services/JukurendoService.luau") :: string
	local result = testkit.readFile("src/client/Controllers/ResultController.luau") :: string
	local window = testkit.readFile("src/client/Selection/TokugiWindow.luau") :: string
	local bar = testkit.readFile("src/client/Selection/ShutsugekiBar.luau") :: string
	expect(string.find(tokugi, "store.isUnsaved(player)", 1, true) ~= nil).toBe(true)
	expect(string.find(jukurendo, "unsaved = store.isUnsaved(player)", 1, true) ~= nil).toBe(true)
	-- 読めていない間の熟練度で「新しく覚えた」と言わない
	expect(string.find(jukurendo, "if not store.isLoaded(player) then\n\t\treturn true, {}", 1, true) ~= nil).toBe(true)
	expect(string.find(result, "ResultMessage.titleOf(MAKIMONO_TITLE", 1, true) ~= nil).toBe(true)
	expect(string.find(result, "ResultMessage.titleOf(JUKURENDO_TITLE", 1, true) ~= nil).toBe(true)
	expect(string.find(window, "Tokugi.HOZON_SHIPPAI_TEXT", 1, true) ~= nil).toBe(true)
	expect(string.find(bar, "Enum.TextTruncate.AtEnd", 1, true) ~= nil).toBe(true)
	expect(string.find(bar, 'Name = "TokugiNashi"', 1, true) ~= nil).toBe(true)
end)
