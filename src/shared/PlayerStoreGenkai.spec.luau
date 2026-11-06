--!strict
-- 同じ変更を一度だけ当てる履歴（HozonRireki）が守れる範囲と守れない範囲（#150 の PM判断 2026-11-06 07:33）。
-- 本物の src/server/PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 名前の「防ぐ」は今の実装で正しく入るもの、「防げない」は今の実装で二重か欠落になるもの（直したら期待を入れ替える）
--
-- - 入室 A が書けたのに応答がエラーになり、A のやり直しまでに同じ鍵へ別の入室が RirekiKensu 件以上書くと、A は履歴から落ちて二重に入る。
--   RirekiKensu − 1 件までなら 1 回
-- - rireki を知らない前の版のサーバーが間に書くと、履歴だけが消えて二重に入る。前の版の後に新しい版が書けば、その後は 1 回
-- - 書けないままサーバーが閉じると、溜めた変更は失われる

local Config = require("./Config")
local DataStoreWorld = require("../../.lune/lib/datastoreworld")
local HozonRireki = require("./HozonRireki")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Data = Tokugi.Data

local SPEC = { name = "Tokugi", new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local A = { UserId = 1, Name = "A" }
local YONHON = { character = "Jin", makimono = 4 }
local IPPON = { character = "Jin", makimono = 1 }
-- 保存を全部失敗させ、やり直しの間（1 秒と 2 秒）を過ぎるまでの秒
local ZENSHIPPAI = 4
local KAKINAOSHI = Config.PlayerStore.KakinaoshiMachi
local KENSU = Config.PlayerStore.RirekiKensu

local function oboeta(makimono: number): Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

local function maki(data: any): number
	return Tokugi.recordOf(Tokugi.normalize(data) :: Data, "Jin").makimono
end

-- 巻物 5 本の A が入室して読み終えた世界
local function entered()
	local world, store = DataStoreWorld.newWorld(oboeta(5), { spec = SPEC })
	world.added.fire(A)
	world.clock.advance(0.2)
	return world, store
end

-- A が巻物 4 本を受け、書けたのに応答のエラーが 3 回続いて未保存になった世界と、A の入室の ID。A のやり直しは KAKINAOSHI 秒後
local function outouShippai()
	local world, store = entered()
	world.loseReplies = 3
	store.change(A, YONHON)
	world.clock.advance(ZENSHIPPAI)
	expect(maki(world.saved)).toBe(9)
	expect(store.isUnsaved(A)).toBe(true)
	expect(#world.saved.rireki).toBe(1)
	return world, store, world.saved.rireki[1].id :: string
end

-- 同じ鍵への別の入室（ほかのサーバーでの入室の代わり）が count 件、巻物を 1 本ずつ足して書いて抜ける。A のやり直しより前に終わる
local function hokaNoNyushitsu(world: any, store: any, count: number)
	for index = 1, count do
		local other = { UserId = A.UserId, Name = `B{index}` }
		world.added.fire(other)
		world.clock.advance(0.2)
		store.change(other, IPPON)
		world.clock.advance(0.1)
		world.removing.fire(other)
		world.clock.advance(0.1)
	end
	expect(store.isUnsaved(A)).toBe(true)
end

-- rireki を知らない前の版（5e6a686 より前の PlayerStore）のサーバーが書く。読んだ値を normalize して変更を当てて書くので、rireki が消える
local function maeNoHanGaKaku(world: any, change: Tokugi.Change)
	world.saved = Tokugi.apply(Tokugi.normalize(world.saved) or Tokugi.new(), change)
end

test(
	"防ぐ: A のやり直しまでに別の入室が RirekiKensu − 1 件書いても、A の巻物は 1 回だけ（#150）",
	function()
		local world, store, id = outouShippai()
		hokaNoNyushitsu(world, store, KENSU - 1)
		expect(#world.saved.rireki).toBe(KENSU)
		expect(HozonRireki.appliedOf(world.saved, id)).toBe(1)
		world.clock.advance(KAKINAOSHI)
		expect(maki(world.saved)).toBe(5 + 4 + (KENSU - 1))
		expect(store.isUnsaved(A)).toBe(false)
	end
)

test(
	"防げない: A のやり直しまでに別の入室が RirekiKensu 件書くと A は履歴から落ち、やり直しで巻物が二重に入る（#150）",
	function()
		local world, store, id = outouShippai()
		hokaNoNyushitsu(world, store, KENSU)
		expect(#world.saved.rireki).toBe(KENSU)
		expect(HozonRireki.appliedOf(world.saved, id)).toBe(0)
		world.clock.advance(KAKINAOSHI)
		-- 正しくは 5 + 4 + KENSU。A の 4 本がもう一度入る
		expect(maki(world.saved)).toBe(5 + 4 + KENSU + 4)
		-- サーバーは書けたとだけ知り、未保存も警告も出ない
		expect(store.isUnsaved(A)).toBe(false)
		expect(maki(store.get(A))).toBe(5 + 4 + KENSU + 4)
	end
)

test(
	"防げない: A の書き込み成功→応答失敗→別の入室 9 件→A のやり直しで、A の巻物が二重に入る（#150）",
	function()
		local world, store, id = outouShippai()
		hokaNoNyushitsu(world, store, 9)
		expect(HozonRireki.appliedOf(world.saved, id)).toBe(0)
		world.clock.advance(KAKINAOSHI)
		expect(maki(world.saved)).toBe(5 + 4 + 9 + 4)
		expect(world.writes).toBe(3 + 9 + 1)
	end
)

test(
	"防げない: 応答エラーの後に rireki を知らない前の版が書くと、履歴だけが消えてやり直しで巻物が二重に入る（#150）",
	function()
		local world, store = outouShippai()
		maeNoHanGaKaku(world, IPPON)
		-- 前の版は rireki の付いた記録も読めて、ほかの項目は消さない。消えるのは rireki だけ
		expect(world.saved.rireki).toBe(nil)
		expect(maki(world.saved)).toBe(10)
		expect(world.saved.characters.Jin.tokugi).toEqual({ "Goriki1" })
		world.clock.advance(KAKINAOSHI)
		-- 正しくは 10
		expect(maki(world.saved)).toBe(14)
		expect(store.isUnsaved(A)).toBe(false)
	end
)

test(
	"防ぐ: 前の版が書いた後に新しい版が書けば履歴が戻り、その後の応答エラーのやり直しは 1 回だけ（#150）",
	function()
		local world, store = entered()
		maeNoHanGaKaku(world, IPPON)
		expect(maki(world.saved)).toBe(6)
		world.loseReplies = 1
		store.change(A, YONHON)
		world.clock.advance(ZENSHIPPAI)
		expect(maki(world.saved)).toBe(10)
		expect(#world.saved.rireki).toBe(1)
		expect(store.isUnsaved(A)).toBe(false)
	end
)

test(
	"防ぐ: 読み込みが全部失敗したまま書いても、空の記録で上書きしない（#150）",
	function()
		local world, store = DataStoreWorld.newWorld(oboeta(5), { spec = SPEC })
		world.failReads = 3
		world.added.fire(A)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isReady(A)).toBe(true)
		expect(store.isLoaded(A)).toBe(false)
		store.change(A, YONHON)
		world.clock.advance(0.1)
		expect(maki(world.saved)).toBe(9)
		expect(world.saved.characters.Jin.tokugi).toEqual({ "Goriki1" })
	end
)

test(
	"防げない: 書けないままサーバーが閉じると、溜めた巻物は失われる（#150）",
	function()
		local world, store = entered()
		world.failWrites = math.huge
		store.change(A, YONHON)
		world.closeServer()
		world.clock.advance(Config.PlayerStore.TojiruMachi + 1)
		expect(world.closed).toBe(true)
		expect(maki(world.saved)).toBe(5)
		expect(DataStoreWorld.warned(world, "閉じるまでに保存できなかった")).toBe(1)
	end
)
