--!strict
-- 特技の記録の読み込みが遅い・失敗するときの、補正の固定と巻物の保存（#150 の PM判断 2026-11-05 15:45）。
-- 本物の src/server/PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 熟練度（Jukurendo）も同じ部品なので、同じ作り物で確かめる。
-- 固定は TokugiService.lock と同じ関数（Tokugi.koteiOf）。選択の断りの配線だけは、下の「つながっている」で文字を確かめ、
-- 実際に断ることは Issue の Studio の表で確かめる。

local Config = require("./Config")
local DataStoreWorld = require("../../.lune/lib/datastoreworld")
local Jukurendo = require("./Jukurendo")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Change = Tokugi.Change
type Data = Tokugi.Data

-- 作り物の DataStore の世界（本物の PlayerStore を動かす。.lune/lib/datastoreworld.luau）。spec を省くと特技の記録
local function newWorld(saved: any, options: DataStoreWorld.Options?)
	local merged = table.clone(options or {} :: DataStoreWorld.Options)
	merged.spec = merged.spec
		or { name = "Tokugi", new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
	return DataStoreWorld.newWorld(saved, merged)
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
