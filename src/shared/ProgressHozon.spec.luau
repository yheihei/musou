--!strict
-- 進行の保存が遅い・失敗するとき（#150 の PM判断 2026-11-05 20:08）。
-- 本物の src/server/Services/ProgressService.luau と PlayerStore.luau を、作り物の DataStore と時計で動かす（本物の DataStore には触らない）。
-- 再現: 本番で Probe が失敗すると store が nil のままメモリへ落ちて読めた扱いになり、読み終える前のクリアは記録が無く落ちていた

local Config = require("./Config")
local DataStoreWorld = require("../../.lune/lib/datastoreworld")
local Progress = require("./Progress")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 保存を全部失敗させ、やり直しの間（1 秒と 2 秒）を過ぎるまでの秒
local ZENSHIPPAI = 4
local KAKINAOSHI = Config.PlayerStore.KakinaoshiMachi

-- テスト用の定義表（本物の定義表のステージが増えても変わらないように）。Iga1 の次が Iga2、Koga1 は別のストーリー、Shiken は試験用
local IGA1, IGA2, KOGA1 = "Iga1", "Iga2", "Koga1"
local CATALOG: any = {
	Iga1 = { id = "Iga1", order = 1, next = "Iga2" },
	Iga2 = { id = "Iga2", order = 2 },
	Koga1 = { id = "Koga1", order = 1 },
	Shiken = { id = "Shiken", order = 0, shiken = true },
}
-- ProgressService が使う Progress。本物の関数にテスト用の定義表を渡す
local PROGRESS = setmetatable({
	new = function(): Progress.Data
		return Progress.new(CATALOG)
	end,
	normalize = function(raw: unknown): Progress.Data?
		return Progress.normalize(raw, CATALOG)
	end,
	recordClear = function(data: Progress.Data, stageId: string): (Progress.Data, { string })
		return Progress.recordClear(data, stageId, CATALOG)
	end,
}, { __index = Progress })

local function newPlayer()
	local player: any = { UserId = 1, Name = "A", Parent = true, attributes = {} }
	function player.SetAttribute(self: any, name: string, value: any)
		self.attributes[name] = value
	end
	return player
end

local function newWorld(saved: any, options: DataStoreWorld.Options?)
	local merged = table.clone(options or {} :: DataStoreWorld.Options)
	merged.progress = PROGRESS
	local world = DataStoreWorld.newWorld(saved, merged)
	local service = world.loadProgressService()
	service.start()
	return world, service
end

-- 保存済みの進行（クリア済みは cleared、開放は普通の計算）
local function savedOf(cleared: { string }): Progress.Data
	local data = PROGRESS.new()
	for _, id in cleared do
		data = PROGRESS.recordClear(data, id)
	end
	return data
end

local function mihozon(player: any): any
	return player.attributes[Progress.MIHOZON_ATTRIBUTE]
end

local function has(list: { string }, id: string): boolean
	return table.find(list, id) ~= nil
end

test("通常: Probe を待たず読み、クリアを記録して保存する（#150）", function()
	local world, service = newWorld(savedOf({ KOGA1 }))
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	expect(world.probes).toBe(0)
	expect(service.isReady(player)).toBe(true)
	expect(service.isLoaded(player)).toBe(true)
	expect(has(service.getCleared(player), KOGA1)).toBe(true)
	local newly = service.recordClear({ player }, IGA1)[player]
	expect(newly).toEqual({ IGA2 })
	world.clock.advance(0.1)
	expect(has(world.saved.cleared, IGA1)).toBe(true)
	expect(has(world.saved.cleared, KOGA1)).toBe(true)
	expect(has(world.saved.unlocked, IGA2)).toBe(true)
	expect(mihozon(player)).toBe(nil)
end)

test(
	"保存の形は M1 のまま（version・unlocked・cleared だけ。履歴を足さない）（#150）",
	function()
		local world, service = newWorld(savedOf({}))
		local player = newPlayer()
		world.added.fire(player)
		world.clock.advance(0.2)
		service.recordClear({ player }, IGA1)
		world.clock.advance(0.1)
		local keys = {}
		for key in world.saved do
			table.insert(keys, key)
		end
		table.sort(keys)
		expect(keys).toEqual({ "cleared", "unlocked", "version" })
		expect(world.saved.version).toBe(Progress.VERSION)
	end
)

test(
	"本番で Probe が失敗する設定でも読まないので、メモリへ落ちず本物の進行を読む（#150）",
	function()
		local world, service = newWorld(savedOf({ KOGA1 }), { probeFail = true })
		local player = newPlayer()
		world.added.fire(player)
		world.clock.advance(0.2)
		expect(service.isLoaded(player)).toBe(true)
		-- 再現: 前はメモリから空の進行を読めた扱いにし、クリアはメモリにだけ入った
		expect(has(service.getCleared(player), KOGA1)).toBe(true)
		service.recordClear({ player }, IGA1)
		world.clock.advance(0.1)
		expect(has(world.saved.cleared, IGA1)).toBe(true)
		expect(has(world.saved.cleared, KOGA1)).toBe(true)
		expect(world.probes).toBe(0)
	end
)

test("本番で Probe が返らなくても待たず、読み込みを止めない（#150）", function()
	local world, service = newWorld(savedOf({ KOGA1 }), { probeHang = true })
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	expect(service.isReady(player)).toBe(true)
	expect(has(service.getCleared(player), KOGA1)).toBe(true)
end)

test(
	"本番で GetDataStore が失敗したら、読めた扱いにせず未保存を出し、戻ったら既存の進行と合わせて書く（#150）",
	function()
		local world, service = newWorld(savedOf({ KOGA1 }), { openFail = true })
		local player = newPlayer()
		world.added.fire(player)
		world.clock.advance(ZENSHIPPAI)
		expect(service.isReady(player)).toBe(true)
		-- 再現: 前はメモリから読めた扱い（true）で、クリアが揮発の記録にだけ入った
		expect(service.isLoaded(player)).toBe(false)
		expect(service.getCleared(player)).toEqual({})
		expect(service.recordClear({ player }, IGA1)[player]).toEqual({ IGA2 })
		world.clock.advance(ZENSHIPPAI)
		expect(service.isLoaded(player)).toBe(false)
		expect(mihozon(player)).toBe(true)
		expect(world.writes).toBe(0)
		expect(has(world.saved.cleared, KOGA1)).toBe(true)
		expect(has(world.saved.cleared, IGA1)).toBe(false)
		-- 次の変更が来なくても、書き直しで戻る
		world.openFail = false
		world.clock.advance(KAKINAOSHI)
		expect(mihozon(player)).toBe(nil)
		expect(service.isLoaded(player)).toBe(true)
		expect(has(world.saved.cleared, KOGA1)).toBe(true)
		expect(has(world.saved.cleared, IGA1)).toBe(true)
		expect(has(service.getCleared(player), KOGA1)).toBe(true)
		expect(has(service.getCleared(player), IGA1)).toBe(true)
	end
)

test(
	"読み終える前のクリアを落とさず、遅れて読んだ進行と合わせて 1 回だけ書く（#150）",
	function()
		local world, service = newWorld(savedOf({ KOGA1 }))
		local player = newPlayer()
		world.hang = true
		world.added.fire(player)
		world.clock.advance(1)
		expect(service.isReady(player)).toBe(false)
		-- 再現: 前は読み終えるまで記録が無く、ここで nil になってクリアが落ちた
		expect(service.recordClear({ player }, IGA1)[player]).toEqual({ IGA2 })
		expect(has(service.getCleared(player), IGA1)).toBe(true)
		world.clock.advance(0.1)
		expect(world.writes).toBe(1)
		expect(has(world.saved.cleared, IGA1)).toBe(true)
		expect(has(world.saved.cleared, KOGA1)).toBe(true)
		world.hang = false
		world.clock.advance(1)
		expect(service.isReady(player)).toBe(true)
		expect(has(service.getCleared(player), IGA1)).toBe(true)
		expect(has(service.getCleared(player), KOGA1)).toBe(true)
		expect(world.writes).toBe(1)
	end
)

test("読み終える前のクリアは、読みが先に返っても合わせて持つ（#150）", function()
	local world, service = newWorld(savedOf({ KOGA1 }))
	local player = newPlayer()
	world.readDelay = 0.2
	world.writeDelay = 1
	world.added.fire(player)
	service.recordClear({ player }, IGA1)
	world.clock.advance(0.5)
	expect(service.isReady(player)).toBe(true)
	expect(has(service.getCleared(player), IGA1)).toBe(true)
	expect(has(service.getCleared(player), KOGA1)).toBe(true)
	world.clock.advance(1)
	expect(world.writes).toBe(1)
	expect(has(world.saved.cleared, IGA1)).toBe(true)
	expect(has(world.saved.cleared, KOGA1)).toBe(true)
end)

test(
	"読み終える前は changed で知らせず、読み終えたら知らせる（選択を新規の進行で外さない）（#150）",
	function()
		local world, service = newWorld(savedOf({ KOGA1 }))
		local player = newPlayer()
		local fired = 0
		service.changed:Connect(function()
			fired += 1
		end)
		world.hang = true
		world.added.fire(player)
		world.clock.advance(1)
		service.recordClear({ player }, IGA1)
		world.clock.advance(0.1)
		expect(fired).toBe(0)
		world.hang = false
		world.clock.advance(1)
		expect(fired).toBe(1)
		service.recordClear({ player }, IGA2)
		expect(fired).toBe(2)
	end
)

test(
	"読み込みが全部失敗しても既存のクリアを消さず、書けば読めた扱いになる（#150）",
	function()
		local world, service = newWorld(savedOf({ KOGA1 }))
		local player = newPlayer()
		world.failReads = 3
		world.added.fire(player)
		world.clock.advance(ZENSHIPPAI)
		expect(service.isReady(player)).toBe(true)
		expect(service.isLoaded(player)).toBe(false)
		expect(world.writes).toBe(0)
		service.recordClear({ player }, IGA1)
		world.clock.advance(0.1)
		expect(has(world.saved.cleared, KOGA1)).toBe(true)
		expect(has(world.saved.cleared, IGA1)).toBe(true)
		expect(service.isLoaded(player)).toBe(true)
		expect(has(service.getCleared(player), KOGA1)).toBe(true)
	end
)

test("保存の全失敗で未保存を出し、在室中の書き直しで書けたら消す（#150）", function()
	local world, service = newWorld(savedOf({}))
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	world.failWrites = 3 + 3
	service.recordClear({ player }, IGA1)
	-- 書いている間は未保存と言わない
	expect(mihozon(player)).toBe(nil)
	world.clock.advance(ZENSHIPPAI)
	expect(mihozon(player)).toBe(true)
	-- 今の進行は失わない
	expect(has(service.getUnlocked(player), IGA2)).toBe(true)
	expect(has(world.saved.cleared, IGA1)).toBe(false)
	-- 1 回目の書き直しも失敗するので、消さない
	world.clock.advance(KAKINAOSHI)
	expect(mihozon(player)).toBe(true)
	world.clock.advance(KAKINAOSHI + ZENSHIPPAI)
	expect(mihozon(player)).toBe(nil)
	expect(has(world.saved.cleared, IGA1)).toBe(true)
end)

test(
	"書き終えた後の応答エラーでも和集合なので重ならず、未保存は書けるまで消さない（#150）",
	function()
		local world, service = newWorld(savedOf({ KOGA1 }))
		local player = newPlayer()
		world.added.fire(player)
		world.clock.advance(0.2)
		world.loseReplies = 3
		service.recordClear({ player }, IGA1)
		world.clock.advance(ZENSHIPPAI)
		expect(mihozon(player)).toBe(true)
		expect(world.saved.cleared).toEqual({ IGA1, KOGA1 })
		world.clock.advance(KAKINAOSHI)
		expect(mihozon(player)).toBe(nil)
		expect(world.saved.cleared).toEqual({ IGA1, KOGA1 })
		expect(world.saved.rireki).toBe(nil)
	end
)

test(
	"再接続: 前の入室の書き直しが、新しい入室のクリアと合わせて残る（#150）",
	function()
		local world, service = newWorld(savedOf({ KOGA1 }))
		local player = newPlayer()
		world.added.fire(player)
		world.clock.advance(0.2)
		world.failWrites = 3
		service.recordClear({ player }, IGA1)
		world.clock.advance(ZENSHIPPAI)
		world.failWrites = 3
		world.removing.fire(player)
		world.clock.advance(ZENSHIPPAI)
		local again = newPlayer()
		world.added.fire(again)
		world.clock.advance(0.2)
		expect(has(service.getCleared(again), KOGA1)).toBe(true)
		expect(has(service.getCleared(again), IGA1)).toBe(false)
		service.recordClear({ again }, IGA2)
		world.clock.advance(KAKINAOSHI)
		expect(world.saved.cleared).toEqual({ IGA1, IGA2, KOGA1 })
		-- 新しい入室が次に書くと、前の入室の分も取り込む
		service.recordClear({ again }, KOGA1)
		world.clock.advance(0.1)
		expect(has(service.getCleared(again), IGA1)).toBe(true)
	end
)

test("退室: 溜めたクリアを書き、書けなければ書けるまで書き直す（#150）", function()
	local world, service = newWorld(savedOf({ KOGA1 }))
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	-- クリアのときの保存と退室のときの保存が続けて全部失敗する
	world.failWrites = 3 + 3
	service.recordClear({ player }, IGA1)
	world.removing.fire(player)
	world.clock.advance(ZENSHIPPAI * 2)
	expect(has(world.saved.cleared, IGA1)).toBe(false)
	expect(service.isReady(player)).toBe(true)
	world.clock.advance(KAKINAOSHI)
	expect(world.saved.cleared).toEqual({ IGA1, KOGA1 })
	expect(service.isReady(player)).toBe(false)
end)

test(
	"閉じる: 溜めたクリアを書き、上限まで書けなければ未保存を知らせて終わる（#150）",
	function()
		do
			local world, service = newWorld(savedOf({ KOGA1 }))
			local player = newPlayer()
			world.added.fire(player)
			world.clock.advance(0.2)
			world.failWrites = 3
			service.recordClear({ player }, IGA1)
			world.closeServer()
			world.clock.advance(ZENSHIPPAI + 1)
			expect(world.closed).toBe(true)
			expect(world.saved.cleared).toEqual({ IGA1, KOGA1 })
		end
		do
			local world, service = newWorld(savedOf({ KOGA1 }))
			local player = newPlayer()
			world.added.fire(player)
			world.clock.advance(0.2)
			world.failWrites = math.huge
			service.recordClear({ player }, IGA1)
			world.closeServer()
			world.clock.advance(Config.PlayerStore.TojiruMachi + 1)
			expect(world.closed).toBe(true)
			expect(world.saved.cleared).toEqual({ KOGA1 })
			expect(DataStoreWorld.warned(world, "閉じるまでに保存できなかった")).toBe(1)
		end
	end
)

test("定義表に無いステージと試験用ステージは記録も保存もしない（#150）", function()
	local world, service = newWorld(savedOf({}))
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	expect(service.recordClear({ player }, "Nai")[player]).toEqual({})
	expect(service.recordClear({ player }, "Shiken")[player]).toEqual({})
	world.clock.advance(1)
	expect(world.writes).toBe(0)
end)

test("Studio で Probe が失敗したら今までどおりメモリに保存する（#150）", function()
	local world, service = newWorld(savedOf({ KOGA1 }), { studio = true, probeFail = true })
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	expect(world.probes).toBe(1)
	expect(service.isLoaded(player)).toBe(true)
	expect(service.getCleared(player)).toEqual({})
	service.recordClear({ player }, IGA1)
	world.clock.advance(0.1)
	expect(world.writes).toBe(0)
	expect(mihozon(player)).toBe(nil)
	expect(world.saved.cleared).toEqual({ KOGA1 })
	-- サーバーがある間は入り直しても読める
	world.removing.fire(player)
	world.clock.advance(0.1)
	local again = newPlayer()
	world.added.fire(again)
	world.clock.advance(0.1)
	expect(service.getCleared(again)).toEqual({ IGA1 })
end)

test("公開前のプレースは今までどおりメモリに保存する（#150）", function()
	local world, service = newWorld(savedOf({ KOGA1 }), { studio = true, unpublished = true })
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	expect(world.probes).toBe(0)
	expect(service.isLoaded(player)).toBe(true)
	service.recordClear({ player }, IGA1)
	world.clock.advance(0.1)
	expect(world.writes).toBe(0)
	expect(has(service.getCleared(player), IGA1)).toBe(true)
end)

test(
	"窓口: DumpProgress は保存の様子を出し、SetHozonKoshou は使用保留で障害を作らない（#150、#190）",
	function()
		local HORYU =
			"使用保留: 保存の障害 %s は作らない（既存の保存先の本人の記録に効くため。隔離の計画は docs/kiroku-koshou-shiken.md）"
		local NASHI = "保存の障害は無い（SetHozonKoshou は使用保留。止めるものは無い）"
		do
			-- 保存の失敗は作り物の DataStore で起こす（窓口では起こせない）
			local world, service = newWorld(savedOf({}), { studio = true })
			local player = newPlayer()
			world.added.fire(player)
			world.clock.advance(0.2)
			world.failWrites = 3
			service.recordClear({ player }, IGA1)
			world.clock.advance(ZENSHIPPAI)
			local dumped = world.commands.DumpProgress(player)
			expect(string.find(dumped, '"unsaved":true', 1, true) ~= nil).toBe(true)
			expect(string.find(dumped, '"dirty":true', 1, true) ~= nil).toBe(true)
			expect(string.find(dumped, '"store":"DataStore"', 1, true) ~= nil).toBe(true)
			world.clock.advance(KAKINAOSHI)
			expect(mihozon(player)).toBe(nil)
			expect(string.find(world.commands.DumpProgress(player), '"unsaved":false', 1, true) ~= nil).toBe(true)
		end
		-- Studio でも本番でも、Mae・Ato は理由を返すだけで、その後の保存は 1 度で書ける
		for _, options in { { studio = true }, {} } :: { DataStoreWorld.Options } do
			local world, service = newWorld(savedOf({}), options)
			local player = newPlayer()
			world.added.fire(player)
			world.clock.advance(0.2)
			expect(world.commands.SetHozonKoshou("Mae")).toBe(string.format(HORYU, "Mae"))
			expect(world.commands.SetHozonKoshou("Ato")).toBe(string.format(HORYU, "Ato"))
			-- 窓口だけでは保存先を呼ばない（書き込みの試行も成功も 0 のまま。#190 の PM判断 2026-11-15 07:45）
			expect(world.attempts).toBe(0)
			expect(world.writes).toBe(0)
			service.recordClear({ player }, IGA1)
			world.clock.advance(0.1)
			expect(world.attempts).toBe(1)
			expect(world.writes).toBe(1)
			expect(has(world.saved.cleared, IGA1)).toBe(true)
			expect(mihozon(player)).toBe(nil)
			expect(world.commands.SetHozonKoshou("off")).toBe(NASHI)
			expect(function()
				world.commands.SetHozonKoshou("Hoka")
			end).toThrow("off か Mae か Ato で指定する")
			-- off と誤った値の後も、書き込みはクリアの 1 回から増えない
			expect(world.attempts).toBe(1)
			expect(world.writes).toBe(1)
		end
	end
)

test("未保存の様子が出撃前の画面につながっている（#150）", function()
	local section = testkit.readFile("src/client/Selection/ZenmenStage.luau") :: string
	expect(string.find(section, "Progress.MIHOZON_ATTRIBUTE", 1, true) ~= nil).toBe(true)
	expect(string.find(section, "Progress.HOZON_SHIPPAI_TEXT", 1, true) ~= nil).toBe(true)
end)

test(
	"読み込みに失敗したままのクリアは、前から開放していたステージも新しく開放と出すので、未確認として返す（#150）",
	function()
		local world, service = newWorld(savedOf({ IGA1 }))
		local player = newPlayer()
		world.failReads = 3
		world.added.fire(player)
		world.clock.advance(ZENSHIPPAI)
		expect(service.isLoaded(player)).toBe(false)
		local newly, mikakunin = service.recordClear({ player }, IGA1)
		-- 再現: 保存済みの進行では Iga2 は開放済みだが、新規の進行と比べるので新しく開放に入る
		expect(newly[player]).toEqual({ IGA2 })
		expect(has(world.saved.unlocked, IGA2)).toBe(true)
		expect(mikakunin[player]).toBe(true)
		-- 書けたら読めた扱いになり、その後のクリアは未確認にしない
		world.clock.advance(0.1)
		expect(service.isLoaded(player)).toBe(true)
		local _, after = service.recordClear({ player }, KOGA1)
		expect(after[player]).toBe(nil)
	end
)

test(
	"読み終える前のクリアも未確認として返し、読めた後のクリアは未確認にしない（#150）",
	function()
		do
			local world, service = newWorld(savedOf({ IGA1 }))
			local player = newPlayer()
			world.hang = true
			world.added.fire(player)
			world.clock.advance(1)
			expect(service.isReady(player)).toBe(false)
			local newly, mikakunin = service.recordClear({ player }, IGA1)
			expect(newly[player]).toEqual({ IGA2 })
			expect(mikakunin[player]).toBe(true)
		end
		do
			local world, service = newWorld(savedOf({ KOGA1 }))
			local player = newPlayer()
			world.added.fire(player)
			world.clock.advance(0.2)
			local newly, mikakunin = service.recordClear({ player }, IGA1)
			expect(newly[player]).toEqual({ IGA2 })
			expect(mikakunin[player]).toBe(nil)
			-- 試験用ステージは記録しないので未確認も付けない
			local _, shiken = service.recordClear({ player }, "Shiken")
			expect(shiken[player]).toBe(nil)
		end
	end
)

test("窓口: SetShinkoMikakunin は未確認の様子だけを作り、保存は変えない（#150）", function()
	local world, service = newWorld(savedOf({}))
	local player = newPlayer()
	world.added.fire(player)
	world.clock.advance(0.2)
	expect(world.commands.SetShinkoMikakunin(player, "on")).toBe(
		"A のクリアを、進行を読めていない間のクリアとして返す（保存はそのまま）"
	)
	expect(world.commands.RecordClear(player, IGA1)).toBe(
		"A の Iga1 のクリアを記録した（開放: Iga2。保存済みの進行を読めていないので、新しく開放したかは未確認）"
	)
	world.clock.advance(0.1)
	expect(service.isLoaded(player)).toBe(true)
	expect(has(world.saved.cleared, IGA1)).toBe(true)
	expect(world.commands.SetShinkoMikakunin(player, "off")).toBe("A のクリアの未確認の様子を止めた")
	expect(world.commands.RecordClear(player, IGA1)).toBe(
		"A の Iga1 のクリアを記録した（新しく開放: なし）"
	)
	expect(select(2, service.recordClear({ player }, KOGA1))[player]).toBe(nil)
end)

test("未確認の様子がリザルトの見出しにつながっている（#150）", function()
	local stage = testkit.readFile("src/server/Services/StageService.luau") :: string
	expect(string.find(stage, "unlockedMikakunin = unlockedMikakunin[member]", 1, true) ~= nil).toBe(true)
	local result = testkit.readFile("src/client/Controllers/ResultController.luau") :: string
	expect(string.find(result, "member.unlockedMikakunin == true", 1, true) ~= nil).toBe(true)
	expect(string.find(result, "ResultMessage.unlockedTitleOf(", 1, true) ~= nil).toBe(true)
end)

-- 本物の定義表（Stages.luau）のまま動かす世界（伊賀2 の次が伊賀3。#319）
local function newHonmono(saved: any, options: DataStoreWorld.Options?)
	local world = DataStoreWorld.newWorld(saved, options)
	local service = world.loadProgressService()
	service.start()
	return world, service
end

test(
	"本編の伊賀3: 伊賀2 までクリア済みの保存データで入ると伊賀3 が開いていて、伊賀3 の勝利は保存に残る。保存の形は変えない（#319）",
	function()
		-- 伊賀3 が本編に入る前のサーバーが書いた保存データ（伊賀3 の開放は書かれていない）
		local world, service = newHonmono({
			version = 1,
			unlocked = { "Iga1", "Iga2Shin" },
			cleared = { "Iga1", "Iga2Shin" },
		})
		local player = newPlayer()
		world.added.fire(player)
		world.clock.advance(0.2)
		expect(service.isLoaded(player)).toBe(true)
		expect(service.getUnlocked(player)).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
		expect(service.isUnlocked(player, "Iga3")).toBe(true)
		-- 読んだだけでは書かない（保存データは次のクリアの時に書き足される）
		expect(world.writes).toBe(0)
		expect(world.saved.unlocked).toEqual({ "Iga1", "Iga2Shin" })
		-- 伊賀3 の勝利。次の伊賀4 が開き（#458）、クリアが保存に残る
		local newly, mikakunin = service.recordClear({ player }, "Iga3")
		expect(newly[player]).toEqual({ "Iga4" })
		expect(mikakunin[player]).toBe(nil)
		world.clock.advance(0.1)
		expect(world.saved.cleared).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
		expect(world.saved.unlocked).toEqual({ "Iga1", "Iga2Shin", "Iga3", "Iga4" })
		local keys = {}
		for key in world.saved do
			table.insert(keys, key)
		end
		table.sort(keys)
		expect(keys).toEqual({ "cleared", "unlocked", "version" })
		expect(world.saved.version).toBe(Progress.VERSION)
		-- 伊賀1 だけクリアした人が伊賀2 を勝つと、伊賀3 が新しく開く
		local world2, service2 = newHonmono({ version = 1, unlocked = { "Iga1", "Iga2Shin" }, cleared = { "Iga1" } })
		local player2 = newPlayer()
		world2.added.fire(player2)
		world2.clock.advance(0.2)
		expect(service2.isUnlocked(player2, "Iga3")).toBe(false)
		expect(service2.recordClear({ player2 }, "Iga2Shin")[player2]).toEqual({ "Iga3" })
		expect(world2.commands.RecordClear(player2, "Iga3")).toBe(
			"A の Iga3 のクリアを記録した（新しく開放: Iga4）"
		)
		-- 2 つの保存は 1 つずつ書く
		world2.clock.advance(1)
		expect(world2.saved.cleared).toEqual({ "Iga1", "Iga2Shin", "Iga3" })
	end
)

test(
	"窓口: SetShinkoKari は開放済みのステージだけを見せかけにし、本物の進行と保存は変えない。本番では何もしない（#319）",
	function()
		local world, service = newWorld(savedOf({ IGA1 }), { studio = true })
		local player = newPlayer()
		world.added.fire(player)
		world.clock.advance(0.2)
		local shirase = 0
		service.changed:Connect(function()
			shirase += 1
		end)
		expect(service.getUnlocked(player)).toEqual({ IGA1, IGA2, KOGA1 })
		-- クリアなし（新規の人）の開放にする。伊賀2 は閉じる
		expect(world.commands.SetShinkoKari(player, "none")).toBe("kari=on cleared=none unlocked=Iga1,Koga1")
		world.clock.advance(0)
		expect(shirase).toBe(1)
		expect(service.getUnlocked(player)).toEqual({ IGA1, KOGA1 })
		expect(service.isUnlocked(player, IGA2)).toBe(false)
		-- 本物の進行・クリア済みの一覧・保存はそのまま
		expect(service.getCleared(player)).toEqual({ IGA1 })
		expect(world.writes).toBe(0)
		expect(world.saved.unlocked).toEqual({ IGA1, IGA2, KOGA1 })
		local dumped = world.commands.DumpProgress(player)
		expect(string.find(dumped, '"kari":{', 1, true) ~= nil).toBe(true)
		-- クリア済みを渡すと、その次まで開く（保存データを読む時と同じ計算）
		expect(world.commands.SetShinkoKari(player, "Iga1")).toBe("kari=on cleared=Iga1 unlocked=Iga1,Iga2,Koga1")
		expect(world.commands.SetShinkoKari(player, "none")).toBe("kari=on cleared=none unlocked=Iga1,Koga1")
		-- 見せかけの間のクリアは、本物にも見せかけにも記録する。新しく開放したステージは見せかけと比べる
		expect(world.commands.RecordClear(player, IGA1)).toBe(
			"A の Iga1 のクリアを記録した（新しく開放: Iga2）"
		)
		expect(service.getUnlocked(player)).toEqual({ IGA1, IGA2, KOGA1 })
		world.clock.advance(0.2)
		expect(world.saved.cleared).toEqual({ IGA1 })
		-- 止めると本物の進行に戻る
		expect(world.commands.SetShinkoKari(player, "none")).toBe("kari=on cleared=none unlocked=Iga1,Koga1")
		expect(world.commands.SetShinkoKari(player, "off")).toBe("kari=off unlocked=Iga1,Iga2,Koga1")
		expect(service.getUnlocked(player)).toEqual({ IGA1, IGA2, KOGA1 })
		expect(string.find(world.commands.DumpProgress(player), '"kari"', 1, true)).toBe(nil)
		-- 定義表に無い ID と試験用ステージは断り、見せかけを作らない
		for _, id in { "NoSuchStage", "Test", "Iga1,Test", "" } do
			local ok, message = pcall(world.commands.SetShinkoKari, player, id)
			expect(ok).toBe(false)
			expect(string.find(tostring(message), "SetShinkoKari", 1, true) ~= nil).toBe(true)
		end
		expect(string.find(world.commands.DumpProgress(player), '"kari"', 1, true)).toBe(nil)
		-- 本番では何もしない
		local honban, honbanService = newWorld(savedOf({ IGA1 }))
		local honbanPlayer = newPlayer()
		honban.added.fire(honbanPlayer)
		honban.clock.advance(0.2)
		expect(honban.commands.SetShinkoKari(honbanPlayer, "none")).toBe("honban=nanimoshinai")
		expect(honbanService.getUnlocked(honbanPlayer)).toEqual({ IGA1, IGA2, KOGA1 })
		expect(string.find(honban.commands.DumpProgress(honbanPlayer), '"kari"', 1, true)).toBe(nil)
	end
)
