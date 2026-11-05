--!strict
-- 保存の成否が分からないときと、在室中の書き直し（#150 の PM判断 2026-11-05 20:08）。
-- 本物の src/server/PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 再現: 書き終えた後の応答エラーで UpdateAsync をやり直すと、加算の変更が2回入っていた

local Config = require("./Config")
local DataStoreWorld = require("../../.lune/lib/datastoreworld")
local Jukurendo = require("./Jukurendo")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Data = Tokugi.Data

local TOKUGI_SPEC = { name = "Tokugi", new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local JUKURENDO_SPEC = {
	name = "Jukurendo",
	new = Jukurendo.new,
	normalize = Jukurendo.normalize,
	apply = function(data: Jukurendo.Data, change: Jukurendo.Change): Jukurendo.Data
		return Jukurendo.apply(data, change)
	end,
}

local function newWorld(saved: any, options: DataStoreWorld.Options?)
	local merged = table.clone(options or {} :: DataStoreWorld.Options)
	merged.spec = merged.spec or TOKUGI_SPEC
	return DataStoreWorld.newWorld(saved, merged)
end

local warned = DataStoreWorld.warned

local PLAYER = { UserId = 1, Name = "A" }
local YONHON = { character = "Jin", makimono = 4 }
-- 保存を全部失敗させ、やり直しの間（1 秒と 2 秒）を過ぎるまでの秒
local ZENSHIPPAI = 4
local KAKINAOSHI = Config.PlayerStore.KakinaoshiMachi

local function oboeta(makimono: number): Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

local function maki(data: any): number
	return Tokugi.recordOf(Tokugi.normalize(data) :: Data, "Jin").makimono
end

-- 読み終えた本人のいる世界
local function entered(saved: any, options: DataStoreWorld.Options?)
	local world, store = newWorld(saved, options)
	world.added.fire(PLAYER)
	world.clock.advance(0.2)
	return world, store
end

test("書き終えた後の応答エラーでやり直しても、巻物は 1 回だけ入る（#150）", function()
	local world, store = entered(oboeta(5))
	world.loseReplies = 1
	store.change(PLAYER, YONHON)
	world.clock.advance(ZENSHIPPAI)
	expect(world.attempts).toBe(2)
	expect(world.writes).toBe(2)
	expect(maki(world.saved)).toBe(9)
	expect(maki(store.get(PLAYER))).toBe(9)
	expect(Tokugi.recordOf(world.saved, "Jin").tokugi).toEqual({ "Goriki1" })
	expect(store.isUnsaved(PLAYER)).toBe(false)
	expect(store.describe(PLAYER).pending).toBe(0)
end)

test("熟練度も、書き終えた後の応答エラーで 1 回だけ足す（#150）", function()
	local world, store = entered(
		{ version = Jukurendo.VERSION, jukurendo = { Buyu = 10 }, hikei = { "Rakuseki" }, m1Checked = true },
		{ spec = JUKURENDO_SPEC }
	)
	world.loseReplies = 2
	store.change(PLAYER, { jukurendo = { Buyu = 5 } })
	world.clock.advance(ZENSHIPPAI)
	expect(world.writes).toBe(3)
	expect(world.saved.jukurendo.Buyu).toBe(15)
	expect(store.get(PLAYER).jukurendo.Buyu).toBe(15)
	expect(table.find(world.saved.hikei, "Rakuseki") ~= nil).toBe(true)
	expect(world.saved.m1Checked).toBe(true)
end)

test(
	"応答エラーが全部のやり直しで続いても未保存にして、回復しても 1 回だけ（#150）",
	function()
		local world, store = entered(oboeta(5))
		world.loseReplies = 3
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		expect(world.writes).toBe(3)
		-- 本当は書けているが、サーバーには分からないので成功を装わない
		expect(maki(world.saved)).toBe(9)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(store.describe(PLAYER).pending).toBe(1)
		expect(maki(store.get(PLAYER))).toBe(9)
		world.clock.advance(KAKINAOSHI)
		expect(maki(world.saved)).toBe(9)
		expect(maki(store.get(PLAYER))).toBe(9)
		expect(store.isUnsaved(PLAYER)).toBe(false)
		expect(store.describe(PLAYER).pending).toBe(0)
	end
)

test("応答エラーの後に受けた次の変更だけが足される（#150）", function()
	local world, store = entered(oboeta(5))
	world.loseReplies = 3
	store.change(PLAYER, YONHON)
	world.clock.advance(ZENSHIPPAI)
	store.change(PLAYER, { character = "Jin", makimono = 1 })
	world.clock.advance(0.1)
	expect(maki(world.saved)).toBe(10)
	expect(maki(store.get(PLAYER))).toBe(10)
	expect(store.isUnsaved(PLAYER)).toBe(false)
	-- 書けた後の変更も、番号が続いて 1 回だけ
	store.change(PLAYER, { character = "Jin", makimono = 2 })
	world.clock.advance(0.1)
	expect(maki(world.saved)).toBe(12)
end)

test("書いている間に受けた変更も、応答エラーの後に 1 回ずつ入る（#150）", function()
	local world, store = entered(oboeta(5))
	world.loseReplies = 1
	store.change(PLAYER, YONHON)
	store.change(PLAYER, { character = "Jin", makimono = 1 })
	world.clock.advance(ZENSHIPPAI)
	expect(maki(world.saved)).toBe(10)
	expect(maki(store.get(PLAYER))).toBe(10)
	expect(store.describe(PLAYER).pending).toBe(0)
end)

test("ほかのサーバーと競って書く関数が呼び直されても 1 回だけ（#150）", function()
	local world, store = entered(oboeta(5))
	world.conflicts = 2
	store.change(PLAYER, YONHON)
	world.clock.advance(0.1)
	expect(maki(world.saved)).toBe(9)
	expect(world.writes).toBe(1)
end)

test(
	"再接続: 前の入室の書き直しと新しい入室の変更が、それぞれ 1 回だけ入る（#150）",
	function()
		local world, store = entered(oboeta(5))
		world.loseReplies = 3
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		world.removing.fire(PLAYER)
		local again = { UserId = 1, Name = "A" }
		world.added.fire(again)
		world.clock.advance(0.2)
		-- 書けていた分を読む
		expect(maki(store.get(again))).toBe(9)
		expect(store.isLoaded(again)).toBe(true)
		store.change(again, { character = "Jin", makimono = 1 })
		world.clock.advance(KAKINAOSHI)
		expect(maki(world.saved)).toBe(10)
		expect(store.describe(PLAYER).pending).toBe(0)
		expect(#world.saved.rireki).toBe(2)
		expect(maki(store.get(again))).toBe(10)
	end
)

test(
	"読みが応答エラーの後の記録を返しても、今の記録に二重に見せない（#150）",
	function()
		local world, store = newWorld(oboeta(5))
		world.failReads = 1
		world.loseReplies = 3
		world.added.fire(PLAYER)
		store.change(PLAYER, YONHON)
		-- 1 回目の読みが失敗し、2 回目の読みは書けた後の記録を読む
		world.clock.advance(1.5)
		expect(store.isReady(PLAYER)).toBe(true)
		expect(maki(world.saved)).toBe(9)
		expect(maki(store.get(PLAYER))).toBe(9)
		-- 読んだ後に受けた変更は足して見せる
		store.change(PLAYER, { character = "Jin", makimono = 1 })
		expect(maki(store.get(PLAYER))).toBe(10)
		world.clock.advance(ZENSHIPPAI + KAKINAOSHI)
		expect(maki(world.saved)).toBe(10)
		expect(maki(store.get(PLAYER))).toBe(10)
	end
)

test(
	"在室中: 次の変更が来なくても控えめな間隔で書き直し、書けるまで未保存のまま（#150）",
	function()
		local world, store = entered(oboeta(5))
		local fired = 0
		store.changed:Connect(function()
			fired += 1
		end)
		world.failWrites = 3 + 3
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		expect(world.attempts).toBe(3)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(store.describe(PLAYER).kakinaoshi).toBe(true)
		-- 間隔の前には試さない（連打しない）
		world.clock.advance(KAKINAOSHI - ZENSHIPPAI - 1)
		expect(world.attempts).toBe(3)
		-- 1 回目の書き直しも全部失敗する。未保存のまま
		world.clock.advance(ZENSHIPPAI + 4)
		expect(world.attempts).toBe(6)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(maki(world.saved)).toBe(5)
		-- 次の書き直しで書けて、未保存が消える
		fired = 0
		world.clock.advance(KAKINAOSHI)
		expect(world.attempts).toBe(7)
		expect(maki(world.saved)).toBe(9)
		expect(store.isUnsaved(PLAYER)).toBe(false)
		expect(store.describe(PLAYER).kakinaoshi).toBe(false)
		expect(fired).toBe(1)
		-- 書けたらもう試さない
		world.clock.advance(KAKINAOSHI * 3)
		expect(world.attempts).toBe(7)
	end
)

test("在室中: 障害が続く間の試す回数は、間隔ごとに 3 回まで（#150）", function()
	local world, store = entered(oboeta(5))
	world.failWrites = math.huge
	store.change(PLAYER, YONHON)
	world.clock.advance(ZENSHIPPAI)
	local before = world.attempts
	world.clock.advance(KAKINAOSHI * 10)
	-- 1 回の書き直しは 3 回試して 3 秒かかるので、間隔は 33 秒。300 秒で 10 回未満
	expect(world.attempts - before <= 3 * 10).toBe(true)
	expect(world.attempts - before >= 3 * 9).toBe(true)
	expect(store.isUnsaved(PLAYER)).toBe(true)
	expect(store.describe(PLAYER).pending).toBe(1)
end)

test("未保存の表示は、溜めた変更が全部書けるまで消さない（#150）", function()
	local world, store = entered(oboeta(5))
	world.failWrites = 3
	store.change(PLAYER, YONHON)
	world.clock.advance(ZENSHIPPAI)
	expect(store.isUnsaved(PLAYER)).toBe(true)
	-- 書いている間に次の変更が来る。最初の分が書けても、次の分が残っている
	store.change(PLAYER, { character = "Jin", makimono = 1 })
	world.clock.advance(0.05)
	store.change(PLAYER, { character = "Jin", makimono = 2 })
	world.failWrites = 0
	world.clock.advance(0.05)
	expect(store.describe(PLAYER).pending).toBe(1)
	expect(store.isUnsaved(PLAYER)).toBe(true)
	world.clock.advance(0.1)
	expect(store.describe(PLAYER).pending).toBe(0)
	expect(store.isUnsaved(PLAYER)).toBe(false)
	expect(maki(world.saved)).toBe(12)
end)

test(
	"在室中の書き直しと退室が重なっても、書き直しは 1 つで 1 回だけ入る（#150）",
	function()
		local world, store = entered(oboeta(5))
		world.failWrites = 3
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		world.failWrites = 3
		world.removing.fire(PLAYER)
		world.clock.advance(ZENSHIPPAI)
		expect(world.attempts).toBe(6)
		expect(store.describe(PLAYER).pending).toBe(1)
		world.clock.advance(KAKINAOSHI)
		expect(world.attempts).toBe(7)
		expect(maki(world.saved)).toBe(9)
		expect(store.describe(PLAYER).pending).toBe(0)
		-- 書けたら記録を片付ける
		expect(store.describe(PLAYER).ready).toBe(false)
		world.clock.advance(KAKINAOSHI * 2)
		expect(world.attempts).toBe(7)
	end
)

test("退室: 応答エラーでも 1 回だけ入り、記録を片付ける（#150）", function()
	local world, store = entered(oboeta(5))
	world.loseReplies = 3
	store.change(PLAYER, YONHON)
	world.removing.fire(PLAYER)
	world.clock.advance(ZENSHIPPAI * 2)
	expect(maki(world.saved)).toBe(9)
	expect(store.describe(PLAYER).pending).toBe(0)
	expect(store.describe(PLAYER).ready).toBe(false)
end)

test("閉じる: 応答エラーでも 1 回だけ入り、待ちを終える（#150）", function()
	local world, store = entered(oboeta(5))
	world.loseReplies = 2
	store.change(PLAYER, YONHON)
	world.closeServer()
	world.clock.advance(ZENSHIPPAI)
	expect(world.closed).toBe(true)
	expect(maki(world.saved)).toBe(9)
	expect(warned(world, "閉じるまでに")).toBe(0)
end)

test(
	"閉じる: 応答エラーが上限まで続くと、書けていても未保存を知らせて終わる（#150）",
	function()
		local world, store = entered(oboeta(5))
		world.loseReplies = math.huge
		store.change(PLAYER, YONHON)
		world.closeServer()
		world.clock.advance(Config.PlayerStore.TojiruMachi + 1)
		expect(world.closed).toBe(true)
		expect(maki(world.saved)).toBe(9)
		expect(warned(world, "閉じるまでに")).toBe(1)
	end
)

test("閉じ始めたら在室中の書き直しは止め、閉じる処理だけが書く（#150）", function()
	local world, store = entered(oboeta(5))
	world.failWrites = 3
	store.change(PLAYER, YONHON)
	world.clock.advance(ZENSHIPPAI)
	world.closeServer()
	world.clock.advance(1)
	expect(world.closed).toBe(true)
	expect(maki(world.saved)).toBe(9)
	local attempts = world.attempts
	world.clock.advance(KAKINAOSHI * 2)
	expect(world.attempts).toBe(attempts)
end)

test(
	"今までの記録: 読むだけでは書かず、書くときに履歴が増えるだけで記録は消えない（#150）",
	function()
		local world, store = entered(oboeta(5))
		expect(world.writes).toBe(0)
		expect(world.saved.rireki).toBe(nil)
		expect(maki(store.get(PLAYER))).toBe(5)
		store.change(PLAYER, YONHON)
		world.clock.advance(0.1)
		expect(world.saved.version).toBe(Tokugi.VERSION)
		expect(world.saved.characters.Jin.tokugi).toEqual({ "Goriki1" })
		expect(#world.saved.rireki).toBe(1)
		expect(world.saved.rireki[1].n).toBe(1)
		-- 本人の記録には履歴を出さない
		expect((store.get(PLAYER) :: any).rireki).toBe(nil)
		-- 新しい記録を、履歴を知らない読み方で読んでも同じ記録
		expect(Tokugi.normalize(world.saved)).toEqual(store.get(PLAYER))
	end
)

test("履歴は上限より長くならない（#150）", function()
	local world, store = newWorld(oboeta(5))
	for index = 1, Config.PlayerStore.RirekiKensu + 3 do
		local player = { UserId = 1, Name = `A{index}` }
		world.added.fire(player)
		world.clock.advance(0.2)
		store.change(player, { character = "Jin", makimono = 1 })
		world.clock.advance(0.1)
		world.removing.fire(player)
		world.clock.advance(0.1)
	end
	expect(maki(world.saved)).toBe(5 + Config.PlayerStore.RirekiKensu + 3)
	expect(#world.saved.rireki).toBe(Config.PlayerStore.RirekiKensu)
end)

test("消す操作の後の変更は、履歴が消えても 1 回だけ入る（#150）", function()
	local world, store = entered(oboeta(5))
	store.change(PLAYER, YONHON)
	world.clock.advance(0.1)
	local reset: boolean? = nil
	world.clock.spawn(function()
		reset = store.reset(PLAYER)
	end)
	world.clock.advance(0.1)
	expect(reset).toBe(true)
	expect(world.saved).toBe(nil)
	store.change(PLAYER, { character = "Jin", makimono = 1 })
	world.loseReplies = 1
	world.clock.advance(ZENSHIPPAI)
	expect(maki(world.saved)).toBe(1)
	expect(maki(store.get(PLAYER))).toBe(1)
end)

test("Studio でメモリに保存するときは履歴を持たない（#150）", function()
	local world, store = entered(oboeta(5), { studio = true, probeFail = true })
	expect(store.describe(PLAYER).store).toBe("Memory")
	store.change(PLAYER, YONHON)
	world.clock.advance(0.1)
	expect((store.get(PLAYER) :: any).rireki).toBe(nil)
	expect(maki(store.get(PLAYER))).toBe(4)
	expect(world.attempts).toBe(0)
end)

test(
	"窓口の障害: Studio の Mae は書く前に失敗し、Ato は書いた後に失敗して 1 回だけ入る（#150）",
	function()
		-- 窓口が使う setKoshou を、本物の PlayerStore で呼ぶ
		local world = DataStoreWorld.newWorld(oboeta(5), { studio = true })
		local PlayerStore = world.loadPlayerStore()
		local store = PlayerStore.new(TOKUGI_SPEC)
		store.start()
		world.added.fire(PLAYER)
		world.clock.advance(0.2)
		expect(PlayerStore.setKoshou("Mae")).toBe(true)
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		expect(world.attempts).toBe(0)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(maki(world.saved)).toBe(5)
		expect(PlayerStore.setKoshou("Ato")).toBe(true)
		world.clock.advance(KAKINAOSHI + ZENSHIPPAI)
		expect(world.attempts).toBe(3)
		expect(maki(world.saved)).toBe(9)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(PlayerStore.setKoshou(nil)).toBe(true)
		world.clock.advance(KAKINAOSHI)
		expect(store.isUnsaved(PLAYER)).toBe(false)
		expect(maki(world.saved)).toBe(9)
	end
)

test("窓口の障害は本番では効かない（#150）", function()
	local world = DataStoreWorld.newWorld(oboeta(5))
	local PlayerStore = world.loadPlayerStore()
	local store = PlayerStore.new(TOKUGI_SPEC)
	store.start()
	world.added.fire(PLAYER)
	world.clock.advance(0.2)
	expect(PlayerStore.setKoshou("Mae")).toBe(false)
	store.change(PLAYER, YONHON)
	world.clock.advance(0.1)
	expect(maki(world.saved)).toBe(9)
	expect(store.isUnsaved(PLAYER)).toBe(false)
end)
