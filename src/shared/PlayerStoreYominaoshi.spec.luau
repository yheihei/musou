--!strict
-- 読み込めなかった記録の読み直し（PlayerStore.yominaosu。#190 の PM判断 2026-11-14 14:54）。
-- 本物の src/server/PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 判定そのものは YomiNaoshi.spec.luau。ここは PlayerStore がその判定どおりに読み書きするかを見る

local Config = require("./Config")
local DataStoreWorld = require("../../.lune/lib/datastoreworld")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Data = Tokugi.Data

local SPEC = { name = "Tokugi", new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local PLAYER = { UserId = 1, Name = "A" }
local YONHON = { character = "Jin", makimono = 4 }
-- 読み込みか保存を全部失敗させ、やり直しの間（1 秒と 2 秒）を過ぎるまでの秒
local ZENSHIPPAI = 4

local function oboeta(makimono: number): Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

local function maki(data: any): number
	return Tokugi.recordOf(Tokugi.normalize(data) :: Data, "Jin").makimono
end

-- 入室のときの読み込みに失敗した本人のいる世界（yomeru が true なら読めた本人）
local function entered(saved: any, yomeru: boolean?)
	local world = DataStoreWorld.newWorld(saved, {})
	local PlayerStore = world.loadPlayerStore()
	local store = PlayerStore.new(SPEC)
	store.start()
	if not yomeru then
		world.failReads = 3
	end
	world.added.fire(PLAYER)
	world.clock.advance(ZENSHIPPAI)
	return world, store, PlayerStore
end

test(
	"保存済みの記録が無い正常な読み込み（Shinki）と、読み込めなかった仮の空の記録（Kari）は別の様子",
	function()
		local _, shinki, ShinkiStore = entered(nil, true)
		expect(ShinkiStore.yomikomi(PLAYER)).toBe("Yometa")
		expect(shinki.describe(PLAYER).yomi).toBe("Shinki")
		expect(ShinkiStore.yomiBun(PLAYER)).toBe("Tokugi:Shinki/1/0/0")

		local _, atta, AttaStore = entered(oboeta(5), true)
		expect(atta.describe(PLAYER).yomi).toBe("Atta")
		expect(AttaStore.yomikomi(PLAYER)).toBe("Yometa")

		-- 記録はあるのに読み込めなかった。今の記録は新規と同じ空だが、様子は Kari
		local _, kari, KariStore = entered(oboeta(5))
		expect(maki(kari.get(PLAYER))).toBe(0)
		expect(kari.isLoaded(PLAYER)).toBe(false)
		expect(kari.describe(PLAYER).yomi).toBe("Kari")
		expect(KariStore.yomikomi(PLAYER)).toBe("Shippai")
		expect(KariStore.yomiBun(PLAYER)).toBe("Tokugi:Kari/1/0/0")
	end
)

test(
	"読み直しは読み込めなかった記録だけ。途中の重なりと、読めた後の押し直しでは DataStore を読まない",
	function()
		local world, store, PlayerStore = entered(oboeta(5))
		local reads = world.reads
		PlayerStore.yominaosu(PLAYER)
		PlayerStore.yominaosu(PLAYER)
		PlayerStore.yominaosu(PLAYER)
		expect(PlayerStore.yomikomi(PLAYER)).toBe("Chu")
		expect(store.describe(PLAYER).yomi).toBe("Chu")
		world.clock.advance(0.5)
		expect(world.reads).toBe(reads + 1)
		expect(PlayerStore.yomikomi(PLAYER)).toBe("Yometa")
		expect(maki(store.get(PLAYER))).toBe(5)
		expect(PlayerStore.yomiSedai(PLAYER)).toBe(2)
		expect(PlayerStore.yomiBun(PLAYER)).toBe("Tokugi:Atta/2/0/2")
		-- 読めた後
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.5)
		expect(world.reads).toBe(reads + 1)
		expect(PlayerStore.yomiSedai(PLAYER)).toBe(2)
		expect(store.describe(PLAYER).yomiMiokutta).toBe(3)
	end
)

test("読み直しも失敗したら Kari のまま。次の読み直しは取りに行ける", function()
	local world, store, PlayerStore = entered(oboeta(5))
	world.failReads = 3
	PlayerStore.yominaosu(PLAYER)
	world.clock.advance(ZENSHIPPAI)
	expect(PlayerStore.yomikomi(PLAYER)).toBe("Shippai")
	expect(PlayerStore.yomiBun(PLAYER)).toBe("Tokugi:Kari/2/0/0")
	PlayerStore.yominaosu(PLAYER)
	world.clock.advance(0.5)
	expect(PlayerStore.yomiBun(PLAYER)).toBe("Tokugi:Atta/3/0/0")
	expect(maki(store.get(PLAYER))).toBe(5)
end)

test("読み直しの間に保存が成功したら、後から返った古い読みで上書きしない", function()
	local world, store, PlayerStore = entered(oboeta(5))
	world.readDelay = 3
	PlayerStore.yominaosu(PLAYER)
	world.clock.advance(0.1)
	-- 読みは保存の前の記録（5 本）を持って待っている。その間に巻物 4 本を足して保存できた
	store.change(PLAYER, YONHON)
	world.clock.advance(1)
	expect(maki(world.saved)).toBe(9)
	expect(store.isLoaded(PLAYER)).toBe(true)
	expect(maki(store.get(PLAYER))).toBe(9)
	world.clock.advance(3)
	expect(maki(store.get(PLAYER))).toBe(9)
	expect(store.describe(PLAYER).pending).toBe(0)
	expect(PlayerStore.yomiBun(PLAYER)).toBe("Tokugi:Kaita/2/1/0")
	expect(PlayerStore.yomikomi(PLAYER)).toBe("Yometa")
	expect(maki(world.saved)).toBe(9)
end)

test(
	"書けていない変更は読み直しで消えず、読んだ記録に一度だけ重なって、後の保存でも一度だけ入る",
	function()
		local world, store, PlayerStore = entered(oboeta(5))
		world.failWrites = 99
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		expect(maki(store.get(PLAYER))).toBe(4)
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.5)
		expect(store.describe(PLAYER).pending).toBe(1)
		expect(maki(store.get(PLAYER))).toBe(9)
		expect(maki(world.saved)).toBe(5)
		world.failWrites = 0
		world.clock.advance(Config.PlayerStore.KakinaoshiMachi + 1)
		expect(maki(world.saved)).toBe(9)
		expect(maki(store.get(PLAYER))).toBe(9)
		expect(store.describe(PLAYER).pending).toBe(0)
	end
)

test(
	"書けたのに応答がエラーだった変更は、読み直した記録に入っているので二重に重ねない",
	function()
		local world, store, PlayerStore = entered(oboeta(5))
		world.loseReplies = 3
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		-- DataStore には入った。サーバーは書けたと確かめられず、変更を溜めたまま
		expect(maki(world.saved)).toBe(9)
		expect(store.describe(PLAYER).pending).toBe(1)
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.5)
		expect(maki(store.get(PLAYER))).toBe(9)
		expect(store.describe(PLAYER).pending).toBe(1)
		world.clock.advance(Config.PlayerStore.KakinaoshiMachi + 1)
		expect(maki(world.saved)).toBe(9)
		expect(maki(store.get(PLAYER))).toBe(9)
		expect(store.describe(PLAYER).pending).toBe(0)
	end
)
