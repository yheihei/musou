--!strict
-- 本物の src/server/PlayerStore.luau と ProgressService.luau を、作り物の DataStore と時計で動かす世界（Lune のテスト用）。
-- 本物の DataStore には触らない。読み書きの遅れと失敗、書いた後の応答エラーを起こせる。

local luau = require("@lune/luau")
local serde = require("@lune/serde")

local Config = require("../../src/shared/Config")
local HozonRireki = require("../../src/shared/HozonRireki")
local YomiNaoshi = require("../../src/shared/YomiNaoshi")
local Progress = require("../../src/shared/Progress")
local Stages = require("../../src/shared/Stages")
local testkit = require("./testkit")

local DataStoreWorld = {}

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

-- probeHang の間は始めの確認の読みが返らず、probeFail なら失敗する。openFail の間は GetDataStore そのものが失敗する。
-- studio なら Studio の中。unpublished なら公開前のプレース（GameId が 0）。spec は newWorld が PlayerStore に渡す形。
-- progress は ProgressService に渡す Progress（省くと本物の定義表のもの）
export type Options = {
	probeFail: boolean?,
	probeHang: boolean?,
	openFail: boolean?,
	studio: boolean?,
	unpublished: boolean?,
	spec: any?,
	progress: any?,
}

-- 世界の値で起こせること（テストの途中で書き換える）
-- - readDelay 秒後に読めて、failReads 回まで読みに失敗する。hang の間は読みが返らない（返るのは読み始めたときの記録）
-- - writeDelay 秒後に書き、failWrites 回まで書く前に失敗する。loseReplies 回まで、書き終えた後にエラーを返す（書けている）。
--   conflicts 回まで、ほかのサーバーが先に書いた扱いで書く関数を呼び直す
-- - writes は書けた数、attempts は UpdateAsync を呼んだ数
-- - namae は GetDataStore に渡った名前（呼んだ順）、kagi は読み書きに渡った鍵ごとの回数（Probe も数える）。
--   作り物の DataStore は名前と鍵で中身を分けない（saved は 1 つ）。どの名前とどの鍵に触れたかを照らすためだけに残す
function DataStoreWorld.newWorld(saved: any, options: Options?)
	local clock = newClock()
	local added, removing = newSignal(clock), newSignal(clock)
	local world = {
		clock = clock,
		saved = saved,
		readDelay = 0.2,
		writeDelay = 0.1,
		failReads = 0,
		failWrites = 0,
		loseReplies = 0,
		conflicts = 0,
		hang = false,
		probeHang = options ~= nil and options.probeHang == true,
		probeFail = options ~= nil and options.probeFail == true,
		openFail = options ~= nil and options.openFail == true,
		reads = 0,
		writes = 0,
		attempts = 0,
		probes = 0,
		namae = {} :: { string },
		kagi = {} :: { [string]: number },
		warnings = {} :: { string },
		closed = false,
		added = added,
		removing = removing,
		-- ProgressService が窓口へ登録した関数
		commands = {} :: { [string]: (...any) -> ...any },
	}
	local dataStore = {}
	local function kagiKazoeru(key: string)
		world.kagi[key] = (world.kagi[key] or 0) + 1
	end
	function dataStore.GetAsync(_, key: string): any
		kagiKazoeru(key)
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
	function dataStore.UpdateAsync(_, key: string, update: (old: any) -> any): any
		kagiKazoeru(key)
		world.attempts += 1
		clock.wait(world.writeDelay)
		if world.failWrites > 0 then
			world.failWrites -= 1
			error("write failed", 0)
		end
		while world.conflicts > 0 do
			world.conflicts -= 1
			update(world.saved)
		end
		world.writes += 1
		world.saved = update(world.saved)
		if world.loseReplies > 0 then
			world.loseReplies -= 1
			error("reply lost", 0)
		end
		return world.saved
	end
	function dataStore.RemoveAsync(_, key: string): any
		kagiKazoeru(key)
		clock.wait(world.writeDelay)
		world.saved = nil
		return nil
	end
	local onClose: { () -> () } = {}
	local guid = 0
	local services: { [string]: any } = {
		DataStoreService = {
			GetDataStore = function(_, name: string)
				table.insert(world.namae, name)
				if world.openFail then
					error("GetDataStore failed", 0)
				end
				return dataStore
			end,
		},
		HttpService = {
			GenerateGUID = function(): string
				guid += 1
				return `guid-{guid}`
			end,
			JSONEncode = function(_, value: any): string
				return serde.encode("json", value)
			end,
		},
		Players = {
			PlayerAdded = added,
			PlayerRemoving = removing,
			GetPlayers = function()
				return {}
			end,
		},
		ReplicatedStorage = {
			Shared = {
				Config = Config,
				HozonRireki = HozonRireki,
				YomiNaoshi = YomiNaoshi,
				Progress = (options and options.progress) or Progress,
				Stages = Stages,
			},
		},
		RunService = {
			IsStudio = function()
				return options ~= nil and options.studio == true
			end,
		},
	}
	local debugCommand = {
		register = function(name: string, _args: string, _description: string, handler: (...any) -> ...any)
			world.commands[name] = handler
		end,
		findPlayer = function(player: any): any
			return player
		end,
	}
	local environment: { [string]: any } = {
		game = {
			GameId = if options ~= nil and options.unpublished == true then 0 else 1,
			GetService = function(_, name: string)
				return services[name]
			end,
			BindToClose = function(_, close: () -> ())
				table.insert(onClose, close)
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
	local function load(path: string, debugName: string): any
		local source = testkit.readFile(path) :: string
		return luau.load(source, { debugName = debugName, environment = environment })()
	end
	-- 本物の PlayerStore
	function world.loadPlayerStore(): any
		return load("src/server/PlayerStore.luau", "PlayerStore")
	end
	-- 本物の ProgressService（中で本物の PlayerStore を使う）
	function world.loadProgressService(): any
		environment.script = {
			Parent = { Parent = { DebugCommand = debugCommand, PlayerStore = world.loadPlayerStore() } },
		}
		return load("src/server/Services/ProgressService.luau", "ProgressService")
	end
	-- サーバーを閉じる（BindToClose の関数が全部終わると closed が true）
	function world.closeServer()
		local remaining = #onClose
		for _, close in onClose do
			clock.spawn(function()
				close()
				remaining -= 1
				world.closed = remaining == 0
			end)
		end
	end
	local store: any = nil
	if options and options.spec then
		store = world.loadPlayerStore().new(options.spec)
		store.start()
	end
	return world, store
end

-- 警告のうち text を含むものの数
function DataStoreWorld.warned(world: any, text: string): number
	local count = 0
	for _, warning in world.warnings do
		if string.find(warning, text, 1, true) then
			count += 1
		end
	end
	return count
end

return DataStoreWorld
