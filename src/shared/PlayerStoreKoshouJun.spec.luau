--!strict
-- 記録の故障の 4 つの順（失敗→回復・読み込みと書き込みの重なり・書けたのに応答が失敗・期限の後の回復）で、読み込みの世代・
-- 溜めた変更・値がそろうかの照合（#190 の PM判断 2026-11-14 19:54。docs/kiroku-koshou-shiken.md の段階 (a)）。
-- 本物の src/server/PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 帰還の試行そのもの（IdoService）は Lune では動かせないので、期限の判断は KobetsuKikan に PlayerStore の返事を渡して見る
-- （期限で終わった試行が送られないことは、ここでは確かめられない）

local Config = require("./Config")
local DataStoreWorld = require("../../.lune/lib/datastoreworld")
local KobetsuKikan = require("./KobetsuKikan")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Data = Tokugi.Data

local SPEC = { name = "Tokugi", new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local PLAYER = { UserId = 1, Name = "A" }
local YONHON = { character = "Jin", makimono = 4 }
local NIHON = { character = "Jin", makimono = 2 }
-- 読み込みか保存を全部失敗させ、やり直しの間（1 秒と 2 秒）を過ぎるまでの秒
local ZENSHIPPAI = 4
local KAKINAOSHI = Config.PlayerStore.KakinaoshiMachi + 1

local function oboeta(makimono: number): Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

local function maki(data: any): number
	return Tokugi.recordOf(Tokugi.normalize(data) :: Data, "Jin").makimono
end

-- 保存済みの巻物 5 本を、入室のときに読み込めなかった本人のいる世界（yomeru が true なら読めた本人）
local function entered(yomeru: boolean?, options: DataStoreWorld.Options?)
	local world = DataStoreWorld.newWorld(oboeta(5), options or {})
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

-- 世代（記録の様子の 1 行。名前:様子/世代/捨てた結果/見送った読み直し）・溜めた変更の数・今の記録の巻物・保存先の巻物を照らす
local function shogo(
	world: any,
	store: any,
	PlayerStore: any,
	yosu: string,
	pending: number,
	ima: number,
	hozon: number
)
	expect(PlayerStore.yomiBun(PLAYER)).toBe(yosu)
	expect(store.describe(PLAYER).pending).toBe(pending)
	expect(maki(store.get(PLAYER))).toBe(ima)
	expect(maki(world.saved)).toBe(hozon)
end

-- 帰還の前の検査が見る、本人の記録の様子（IdoService の kirokuOf と同じ組み立て）
local function kirokuOf(PlayerStore: any): KobetsuKikan.Kiroku
	return KobetsuKikan.kiroku(
		PlayerStore.yomikomi(PLAYER),
		PlayerStore.kakikomiChu(PLAYER),
		PlayerStore.mihozon(PLAYER)
	)
end

test(
	"失敗→回復: 読み込みも保存も失敗している間の変更は溜まり、読み込みが先に戻っても保存が先に戻っても、世代・溜めた変更・値がそろう",
	function()
		-- 読み込みが先に戻る
		local world, store, PlayerStore = entered()
		shogo(world, store, PlayerStore, "Tokugi:Kari/1/0/0", 0, 0, 5)
		world.failWrites = 99
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		shogo(world, store, PlayerStore, "Tokugi:Kari/1/0/0", 1, 4, 5)
		expect(kirokuOf(PlayerStore)).toBe("YomikomiShippai")
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.5)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 1, 9, 5)
		expect(kirokuOf(PlayerStore)).toBe("Mihozon")
		world.failWrites = 0
		world.clock.advance(KAKINAOSHI)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 0, 9, 9)
		expect(kirokuOf(PlayerStore)).toBe("Sumi")
		expect(world.writes).toBe(1)

		-- 保存が先に戻る（読み込めないまま書けた。書いて返った記録を保存済みの記録にし、後の読み直しは取りに行かない）
		local world2, store2, PlayerStore2 = entered()
		world2.failWrites = 99
		store2.change(PLAYER, YONHON)
		world2.clock.advance(ZENSHIPPAI)
		world2.failWrites = 0
		world2.clock.advance(KAKINAOSHI)
		shogo(world2, store2, PlayerStore2, "Tokugi:Kaita/1/0/0", 0, 9, 9)
		local reads = world2.reads
		PlayerStore2.yominaosu(PLAYER)
		world2.clock.advance(0.5)
		shogo(world2, store2, PlayerStore2, "Tokugi:Kaita/1/0/1", 0, 9, 9)
		expect(world2.reads).toBe(reads)
		expect(kirokuOf(PlayerStore2)).toBe("Sumi")
	end
)

test(
	"同時読書き: 読み直しが保存の途中に返っても、変更は消えず一度だけ入り、保存の後も世代・溜めた変更・値がそろう",
	function()
		local world, store, PlayerStore = entered()
		world.writeDelay = 3
		PlayerStore.yominaosu(PLAYER)
		store.change(PLAYER, YONHON)
		-- 読みは 0.2 秒で返る。保存は UpdateAsync の中で待っている
		world.clock.advance(1)
		expect(store.describe(PLAYER).saving).toBe(true)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 1, 9, 5)
		expect(kirokuOf(PlayerStore)).toBe("Kakikomi")
		world.clock.advance(3)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 0, 9, 9)
		expect(kirokuOf(PlayerStore)).toBe("Sumi")
		expect(world.writes).toBe(1)
	end
)

test(
	"同時読書き: 保存の前の記録を持った読み直しが、応答を失ってやり直した保存の後に返っても、古い結果を捨てて一度だけ入る",
	function()
		local world, store, PlayerStore = entered()
		world.readDelay = 3
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.05)
		-- 読みは保存の前の記録（5 本）を持って待っている。保存は 1 回目に書けて応答を失い、やり直しで書けたと確かめる
		world.loseReplies = 1
		store.change(PLAYER, YONHON)
		world.clock.advance(2)
		expect(world.writes).toBe(2)
		shogo(world, store, PlayerStore, "Tokugi:Chu/2/0/0", 0, 9, 9)
		world.clock.advance(3)
		shogo(world, store, PlayerStore, "Tokugi:Kaita/2/1/0", 0, 9, 9)
		expect(kirokuOf(PlayerStore)).toBe("Sumi")
	end
)

test(
	"同時読書き: 書けたのに応答を全部失った保存の途中に、保存の前の記録を持った読み直しが返っても、二重に入らない",
	function()
		local world, store, PlayerStore = entered()
		world.readDelay = 2.5
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.05)
		world.loseReplies = 3
		store.change(PLAYER, YONHON)
		-- 読みが返る（2.55 秒）のは、保存の 2 回目と 3 回目の間。DataStore にはもう入っている
		world.clock.advance(2.7)
		expect(store.describe(PLAYER).saving).toBe(true)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 1, 9, 9)
		world.clock.advance(ZENSHIPPAI)
		expect(store.isUnsaved(PLAYER)).toBe(true)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 1, 9, 9)
		expect(kirokuOf(PlayerStore)).toBe("Mihozon")
		world.clock.advance(KAKINAOSHI)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 0, 9, 9)
		expect(store.isUnsaved(PLAYER)).toBe(false)
		expect(kirokuOf(PlayerStore)).toBe("Sumi")
	end
)

test(
	"書込済みなのに応答失敗: 入っている変更と、その後に受けてまだ書けていない変更を、読み直しで取り違えない",
	function()
		local world, store, PlayerStore = entered()
		world.loseReplies = 3
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		-- 1 つ目は DataStore に入った（サーバーは確かめられず溜めたまま）。2 つ目は書く前に失敗する
		shogo(world, store, PlayerStore, "Tokugi:Kari/1/0/0", 1, 4, 9)
		world.failWrites = 99
		store.change(PLAYER, NIHON)
		world.clock.advance(ZENSHIPPAI)
		shogo(world, store, PlayerStore, "Tokugi:Kari/1/0/0", 2, 6, 9)
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.5)
		-- 読んだ記録（9 本）に 1 つ目は入っているので重ねず、2 つ目だけを重ねる。溜めた変更は 2 つのまま
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 2, 11, 9)
		world.failWrites = 0
		world.clock.advance(KAKINAOSHI)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 0, 11, 11)
		expect(kirokuOf(PlayerStore)).toBe("Sumi")
	end
)

test(
	"書込済みなのに応答失敗: 読めている本人でも、やり直しで同じ変更は一度だけ入り、世代は増えない",
	function()
		local world, store, PlayerStore = entered(true)
		shogo(world, store, PlayerStore, "Tokugi:Atta/1/0/0", 0, 5, 5)
		world.loseReplies = 3
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		shogo(world, store, PlayerStore, "Tokugi:Atta/1/0/0", 1, 9, 9)
		expect(kirokuOf(PlayerStore)).toBe("Mihozon")
		world.clock.advance(KAKINAOSHI)
		shogo(world, store, PlayerStore, "Tokugi:Atta/1/0/0", 0, 9, 9)
		expect(kirokuOf(PlayerStore)).toBe("Sumi")
	end
)

test(
	"期限後回復: 読み直しが期限まで返らなければ送らない判断になり、後から読めても、世代は増えず、溜めた変更は一度だけ入る",
	function()
		local world, store, PlayerStore = entered()
		world.failWrites = 99
		store.change(PLAYER, YONHON)
		world.clock.advance(ZENSHIPPAI)
		-- 押した（読み直しを始めた）。読みは返らない
		world.hang = true
		PlayerStore.yominaosu(PLAYER)
		expect(KobetsuKikan.matsu(kirokuOf(PlayerStore), 0)).toBe("Matsu")
		world.clock.advance(Config.Ido.HozonMachi)
		expect(kirokuOf(PlayerStore)).toBe("YomikomiChu")
		expect(KobetsuKikan.matsu(kirokuOf(PlayerStore), Config.Ido.HozonMachi)).toBe("YomikomiJikangire")
		shogo(world, store, PlayerStore, "Tokugi:Chu/2/0/0", 1, 4, 5)
		-- 期限の後に読みが返る
		local reads = world.reads
		world.hang = false
		world.clock.advance(0.5)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/0", 1, 9, 5)
		expect(world.reads).toBe(reads)
		-- 次に押したときの検査は、保存に失敗した変更が残っているので、まだ送らない。読めているので取り直さない
		expect(KobetsuKikan.matsu(kirokuOf(PlayerStore), 0)).toBe("Matsu")
		PlayerStore.yominaosu(PLAYER)
		world.clock.advance(0.5)
		expect(world.reads).toBe(reads)
		world.failWrites = 0
		world.clock.advance(KAKINAOSHI)
		shogo(world, store, PlayerStore, "Tokugi:Atta/2/0/1", 0, 9, 9)
		expect(KobetsuKikan.matsu(kirokuOf(PlayerStore), 0)).toBe("Okuru")
	end
)

test(
	"期限後回復: 入室のときの読み込みが期限まで返らなくても、返った後の世代は 1 のままで、待つ間の変更は一度だけ入る",
	function()
		local world = DataStoreWorld.newWorld(oboeta(5), {})
		local PlayerStore = world.loadPlayerStore()
		local store = PlayerStore.new(SPEC)
		store.start()
		world.hang = true
		world.added.fire(PLAYER)
		world.clock.advance(1)
		store.change(PLAYER, YONHON)
		world.clock.advance(Config.Ido.HozonMachi)
		-- 読み込めないまま保存できた（今ある記録へ足した）。読み込みは途中のまま
		expect(maki(world.saved)).toBe(9)
		expect(kirokuOf(PlayerStore)).toBe("YomikomiChu")
		expect(KobetsuKikan.matsu(kirokuOf(PlayerStore), Config.Ido.HozonMachi)).toBe("YomikomiJikangire")
		-- 押し直しても、途中の読み込みに重ねない
		PlayerStore.yominaosu(PLAYER)
		world.hang = false
		world.clock.advance(0.5)
		-- 返った読みは保存の前の記録（5 本）なので捨てる
		shogo(world, store, PlayerStore, "Tokugi:Kaita/1/1/1", 0, 9, 9)
		expect(world.reads).toBe(1)
		expect(KobetsuKikan.matsu(kirokuOf(PlayerStore), 0)).toBe("Okuru")
	end
)

test(
	"保存先の名前と鍵: Studio は名前の後ろに Studio、本番は名前のまま。鍵は Player_<UserId> と、Studio の確認の読み Probe だけ",
	function()
		local function ugokasu(options: DataStoreWorld.Options)
			local world, store = entered(true, options)
			store.change(PLAYER, YONHON)
			world.clock.advance(1)
			-- 削除は中で待つので、別のスレッドで呼んで時計を進める
			local keshita = false
			world.clock.spawn(function()
				keshita = store.reset(PLAYER)
			end)
			world.clock.advance(1)
			expect(keshita).toBe(true)
			return world, store
		end
		local studio, studioStore = ugokasu({ studio = true })
		expect(studioStore.describe(PLAYER).name).toBe("TokugiStudio")
		for _, name in studio.namae do
			expect(name).toBe("TokugiStudio")
		end
		expect(#studio.namae > 0).toBe(true)
		-- 読み込み 1・保存 1・削除 1 と、確認の読み 1
		expect(studio.kagi).toEqual({ Player_1 = 3, Probe = 1 })

		local honban, honbanStore = ugokasu({})
		expect(honbanStore.describe(PLAYER).name).toBe("Tokugi")
		for _, name in honban.namae do
			expect(name).toBe("Tokugi")
		end
		expect(honban.kagi).toEqual({ Player_1 = 3 })
	end
)
