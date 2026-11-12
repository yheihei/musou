--!strict
local Config = require("./Config")
local KaishiKaiwa = require("./KaishiKaiwa")
local Mokuhyo = require("./Mokuhyo")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Sounds = require("./Sounds")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function entryOf(stageId: string, id: string): Mokuhyo.Entry
	for _, entry in Mokuhyo.entriesOf(stageId) do
		if entry.id == id then
			return entry
		end
	end
	error(`{stageId} に目標 {id} が無い`)
end

local function idsOf(entries: { Mokuhyo.Entry }): { string }
	local ids = {}
	for _, entry in entries do
		table.insert(ids, entry.id)
	end
	return ids
end

-- 戦闘の間で、対象がいて、誰も最終離脱していない
local function jokenOf(fields: { [string]: any }?): Mokuhyo.Joken
	local joken: { [string]: any } = { battle = true, iru = true, taijo = {} }
	for key, value in fields or {} do
		joken[key] = value
	end
	return joken :: any
end

test("目標の表に誤りが無い（文・対象の将・きっかけ）", function()
	expect(Mokuhyo.check()).toEqual({})
end)

test("目標の表の誤りを見つける", function()
	local original = Mokuhyo.definitions.Iga1
	local broken = table.clone(original)
	table.insert(broken, { id = "MokuhyoNai", jonin = "Aun", kikkake = "Kaishi" } :: Mokuhyo.Entry)
	table.insert(broken, { id = "MokuhyoAun", jonin = "Dareka", kikkake = "Kaishi" } :: Mokuhyo.Entry)
	table.insert(broken, { id = "Iga1B25", jonin = "Aun", kikkake = "Tochaku" } :: Mokuhyo.Entry)
	Mokuhyo.definitions.Iga1 = broken
	local joined = table.concat(Mokuhyo.check(), "\n")
	Mokuhyo.definitions.Iga1 = original
	expect(string.find(joined, "目標 MokuhyoNai の文が Serifu.luau に無い", 1, true) ~= nil).toBe(true)
	expect(string.find(joined, "目標 MokuhyoAun が重なっている", 1, true) ~= nil).toBe(true)
	expect(string.find(joined, "目標 MokuhyoAun の対象 Dareka は Iga1 にいない", 1, true) ~= nil).toBe(true)
	expect(string.find(joined, "目標 Iga1B25 の対象 Aun は Iga1 の途中で着く将でない", 1, true) ~= nil).toBe(
		true
	)
	expect(Mokuhyo.check()).toEqual({})
end)

test(
	"伊賀1の目標の文と対象は、台本（docs/story/iga-1.md）の同じ ID の行と同じ（#184 の PM判断 2026-11-11）",
	function()
		local doc = testkit.readFile("docs/story/iga-1.md") :: string
		-- 台本の表の行（| ID | 対象 | 出すとき | 文 |）を ID で引く
		local rows: { [string]: { string } } = {}
		for line in string.gmatch(doc, "[^\n]+") do
			local cells = {}
			for cell in string.gmatch(line, "|([^|]*)") do
				table.insert(cells, (string.gsub(cell, "^%s*(.-)%s*$", "%1")))
			end
			if #cells >= 4 and string.match(cells[1], "^Mokuhyo%w+$") then
				rows[cells[1]] = cells
			end
		end
		local names = { Aun = "アウン", Atoza = "アトザ" }
		local entries = Mokuhyo.entriesOf("Iga1")
		expect(idsOf(entries)).toEqual({ "MokuhyoAun", "MokuhyoAtoza" })
		for _, entry in entries do
			local row = rows[entry.id]
			expect(row ~= nil).toBe(true)
			expect(row[2]).toBe(names[entry.jonin])
			expect(row[4]).toBe(Serifu.textOf(entry.id))
			expect(Mokuhyo.textOf(entry.id)).toBe(Serifu.textOf(entry.id))
		end
		expect(Serifu.textOf("MokuhyoAun")).toBe("アウンを撃破せよ！")
		expect(Serifu.textOf("MokuhyoAtoza")).toBe("アトザを撃破せよ！")
		-- 台詞の文として引けるが、目標でない ID は目標の文として引けない
		expect(Mokuhyo.textOf("Iga1B25")).toBe(nil)
	end
)

test(
	"同じ台詞の表を引く試験用のステージは同じ目標の表を引き、表の無いステージは空",
	function()
		expect(idsOf(Mokuhyo.entriesOf("Iga1Gundan"))).toEqual({ "MokuhyoAun", "MokuhyoAtoza" })
		expect(idsOf(Mokuhyo.entriesOf("Iga1Haiboku"))).toEqual({ "MokuhyoAun", "MokuhyoAtoza" })
		expect(Mokuhyo.entriesOf("Test")).toEqual({})
		expect(Mokuhyo.entriesOf("Shiranai")).toEqual({})
		expect(Mokuhyo.entriesOf(nil)).toEqual({})
		-- 伊賀1・敗北確認にアウンとアトザはいない（サーバーが対象のいない目標を送らない。okuru の iru）
		local haiboku = Stages.get("Iga1Haiboku") :: Stages.Stage
		expect(table.find(haiboku.npcs, "Aun")).toBe(nil)
		expect(haiboku.shuryo.tekigun ~= "Atoza").toBe(true)
	end
)

test(
	"開始はアウン、アトザの到着はアトザの目標だけを選ぶ（別の将の到着では選ばない）",
	function()
		local entries = Mokuhyo.entriesOf("Iga1")
		expect(idsOf(Mokuhyo.pick(entries, "Kaishi"))).toEqual({ "MokuhyoAun" })
		expect(idsOf(Mokuhyo.pick(entries, "Tochaku", "Atoza"))).toEqual({ "MokuhyoAtoza" })
		expect(idsOf(Mokuhyo.pick(entries, "Tochaku", "Aun"))).toEqual({})
		expect(idsOf(Mokuhyo.pick(entries, "Tochaku"))).toEqual({})
		expect(idsOf(Mokuhyo.pick({}, "Kaishi"))).toEqual({})
	end
)

test("目標の ID から対象の将を引き、台詞の ID は目標でない", function()
	expect(Mokuhyo.taishoOf("MokuhyoAun")).toBe("Aun")
	expect(Mokuhyo.taishoOf("MokuhyoAtoza")).toBe("Atoza")
	expect(Mokuhyo.isMokuhyo("MokuhyoAun")).toBe(true)
	for _, id in { "Iga1B35", "Iga1S10", "Iga1Start.S11", "Uchitori", "Shiranai" } do
		expect(Mokuhyo.taishoOf(id)).toBe(nil)
		expect(Mokuhyo.isMokuhyo(id)).toBe(false)
	end
	expect(Mokuhyo.taishoOf(nil)).toBe(nil)
	expect(Mokuhyo.taishoOf(1)).toBe(nil)
	-- 目標の ID は、発火の表の台詞 ID・シーンの行の ID と重ならない
	for _, entry in SenkyoSerifu.entriesOf("Iga1") do
		expect(Mokuhyo.isMokuhyo(entry.id)).toBe(false)
	end
	for _, line in KaishiKaiwa.planOf("Iga1Start", "Iga1", { "Jin", "Torika", "Sekishusai", "KanaOni" }) do
		expect(Mokuhyo.isMokuhyo(line.id)).toBe(false)
	end
end)

test("同じ出撃で同じ目標は1回だけ送り、再出撃（新しい記録）でまた送る", function()
	local aun = entryOf("Iga1", "MokuhyoAun")
	local atoza = entryOf("Iga1", "MokuhyoAtoza")
	local state = Mokuhyo.new()
	expect({ Mokuhyo.okuru(state, aun, jokenOf()) }).toEqual({ true })
	-- 開始のシーンを見終えた知らせとスキップの知らせが重なっても、2回目は送らない
	expect({ Mokuhyo.okuru(state, aun, jokenOf()) }).toEqual({ false, "Sumi" } :: { any })
	-- 別の目標は別に数える（アトザの到着の2つの条件が重なっても1回）
	expect({ Mokuhyo.okuru(state, atoza, jokenOf()) }).toEqual({ true })
	expect({ Mokuhyo.okuru(state, atoza, jokenOf({ taijo = { Aun = true } })) }).toEqual({ false, "Sumi" } :: { any })
	-- 再出撃
	local tsugi = Mokuhyo.new()
	expect({ Mokuhyo.okuru(tsugi, aun, jokenOf()) }).toEqual({ true })
	expect({ Mokuhyo.okuru(tsugi, atoza, jokenOf()) }).toEqual({ true })
end)

test(
	"対象が最終離脱済み・決着済み（戦闘の外）・戦場にいないときは送らず、送ったことにもしない",
	function()
		local aun = entryOf("Iga1", "MokuhyoAun")
		local atoza = entryOf("Iga1", "MokuhyoAtoza")
		local state = Mokuhyo.new()
		expect({ Mokuhyo.okuru(state, aun, jokenOf({ taijo = { Aun = true } })) }).toEqual(
			{ false, "Taijo" } :: { any }
		)
		expect({ Mokuhyo.okuru(state, aun, jokenOf({ battle = false })) }).toEqual({ false, "SentoGai" } :: { any })
		expect({ Mokuhyo.okuru(state, aun, jokenOf({ iru = false })) }).toEqual({ false, "Inai" } :: { any })
		expect(state.okutta).toEqual({})
		-- 別の将の最終離脱は関係ない（カルマが離脱してもアウンの目標は送る。アウンが離脱してもアトザの目標は送る）
		expect({ Mokuhyo.okuru(state, aun, jokenOf({ taijo = { Karma = true } })) }).toEqual({ true })
		expect({ Mokuhyo.okuru(state, atoza, jokenOf({ taijo = { Aun = true, Karma = true } })) }).toEqual({ true })
	end
)

test(
	"最終離脱した将の Attribute は、ID の順につないで書き、同じ集合に読み戻せる",
	function()
		expect(Mokuhyo.owariText({})).toBe(nil)
		expect(Mokuhyo.owariText({ Aun = false })).toBe(nil)
		expect(Mokuhyo.owariText({ Karma = true, Aun = true })).toBe("Aun,Karma")
		expect(Mokuhyo.owariOf("Aun,Karma")).toEqual({ Aun = true, Karma = true })
		expect(Mokuhyo.owariOf(Mokuhyo.owariText({ Aun = true }))).toEqual({ Aun = true })
		expect(Mokuhyo.owariOf(nil)).toEqual({})
		expect(Mokuhyo.owariOf(3)).toEqual({})
		expect(Mokuhyo.owariOf("")).toEqual({})
	end
)

test("順番が来たときに対象が最終離脱していたら、古い指示を遅れて出さない", function()
	expect(Mokuhyo.dasuKa("Aun", {})).toBe(true)
	expect(Mokuhyo.dasuKa("Aun", { Karma = true })).toBe(true)
	expect(Mokuhyo.dasuKa("Aun", { Aun = true })).toBe(false)
	-- アウンの最終離脱で着いたアトザの目標は出す
	expect(Mokuhyo.dasuKa("Atoza", { Aun = true })).toBe(true)
end)

type Item = { id: string, speaker: string, at: number }

local function itemOf(id: string, speaker: string?): Item
	return { id = id, speaker = speaker or "Hayate", at = 0 }
end

local function queueIds(queue: Serifu.BattleQueue<Item>): { string }
	local ids = {}
	for _, item in queue.items do
		table.insert(ids, item.id)
	end
	return ids
end

test(
	"目標は台詞の順番待ちの末尾に並び、アトザ到着の分岐の行とハヤテの共通の行の後に出る",
	function()
		for _, bunki in { { "Iga1B31", "Iga1B32" }, { "Iga1B33", "Iga1B34" } } do
			local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
			local generation = TaihiSerifu.ireru(queue, itemOf(bunki[1], "Atoza")) :: number
			TaihiSerifu.ireru(queue, itemOf(bunki[2], "Atoza"))
			TaihiSerifu.ireru(queue, itemOf("Iga1B35"))
			TaihiSerifu.ireru(queue, itemOf("MokuhyoAtoza", "Atoza"))
			local deta = {}
			while true do
				local item = TaihiSerifu.tsugi(queue, generation, 0)
				if not item then
					break
				end
				table.insert(deta, item.id)
			end
			expect(deta).toEqual({ bunki[1], bunki[2], "Iga1B35", "MokuhyoAtoza" })
		end
		-- 最終離脱と討ち取りの台詞のように前へ割り込まない（待っている一般の台詞の後ろ）
		local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
		TaihiSerifu.ireru(queue, itemOf("Iga1B41"))
		TaihiSerifu.ireru(queue, itemOf("Iga1B42", "Aun"))
		TaihiSerifu.ireru(queue, itemOf("MokuhyoAun", "Aun"))
		expect(queueIds(queue)).toEqual({ "Iga1B41", "Iga1B42", "MokuhyoAun" })
		-- 後から届いた最終離脱は、一般の台詞の前へ入る。目標は末尾のまま
		TaihiSerifu.ireru(queue, itemOf("Iga1B12", "Aun"))
		expect(queueIds(queue)).toEqual({ "Iga1B12", "Iga1B41", "Iga1B42", "MokuhyoAun" })
	end
)

test(
	"順番待ちがあふれても目標は押し出さず、いっぱいのときに届いた目標も入れる（通常の台詞待ちの押し出しで落とさない）",
	function()
		local max = Config.Serifu.BattleQueueMax
		-- 目標が待っている所へ、上限を超えて一般の台詞が届き続ける
		local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
		TaihiSerifu.ireru(queue, itemOf("MokuhyoAun", "Aun"))
		for index = 1, max * 3 do
			TaihiSerifu.ireru(queue, itemOf("ShikenTsujo", `Dareka{index}`))
		end
		expect(#queue.items).toBe(max)
		expect(queue.items[1].id).toBe("MokuhyoAun")
		-- 一般の台詞でいっぱいの所へ目標が届くと、一番古い一般の台詞を外して末尾に入る
		local ippai: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
		for index = 1, max do
			TaihiSerifu.ireru(ippai, itemOf("ShikenTsujo", `Dareka{index}`))
		end
		TaihiSerifu.ireru(ippai, itemOf("MokuhyoAtoza", "Atoza"))
		expect(#ippai.items).toBe(max)
		expect(ippai.items[max].id).toBe("MokuhyoAtoza")
		-- 押し出せない台詞（最終離脱・討ち取り）だけでいっぱいでも、目標は上限を超えて末尾に入る
		local mamori: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
		for _ = 1, max do
			TaihiSerifu.ireru(mamori, itemOf("Uchitori", "Jin"))
		end
		TaihiSerifu.ireru(mamori, itemOf("MokuhyoAtoza", "Atoza"))
		expect(#mamori.items).toBe(max + 1)
		expect(mamori.items[max + 1].id).toBe("MokuhyoAtoza")
		-- 一般の台詞は、同じ所へ届いても入らない（今までどおり）
		local _, removed = TaihiSerifu.ireru(mamori, itemOf("ShikenTsujo"))
		expect(removed).toBe(1)
		expect(#mamori.items).toBe(max + 1)
	end
)

test(
	"決着で戦闘のフェーズを離れたら、待っている目標も捨てる（決着後に古い指示を出さない）",
	function()
		local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
		local generation = TaihiSerifu.ireru(queue, itemOf("Iga1B35")) :: number
		TaihiSerifu.ireru(queue, itemOf("MokuhyoAtoza", "Atoza"))
		expect((TaihiSerifu.tsugi(queue, generation, 0) :: Item).id).toBe("Iga1B35")
		expect(Serifu.leftBattle("Battle", "Ketchaku")).toBe(true)
		expect(Serifu.discard(queue)).toBe(1)
		expect(TaihiSerifu.tsugi(queue, generation, 0)).toBe(nil)
	end
)

test(
	"丸い強調は MaruTime 秒の間だけで、対象が最終離脱した・丸が出ていないときは続けない",
	function()
		local p = Config.Mokuhyo
		expect(Mokuhyo.maruTsuzuku(0, "Aun", {}, true)).toBe(true)
		expect(Mokuhyo.maruTsuzuku(p.MaruTime - 0.01, "Aun", {}, true)).toBe(true)
		expect(Mokuhyo.maruTsuzuku(p.MaruTime, "Aun", {}, true)).toBe(false)
		expect(Mokuhyo.maruTsuzuku(-0.1, "Aun", {}, true)).toBe(false)
		expect(Mokuhyo.maruTsuzuku(1, "Aun", { Aun = true }, true)).toBe(false)
		expect(Mokuhyo.maruTsuzuku(1, "Aun", { Karma = true }, true)).toBe(true)
		expect(Mokuhyo.maruTsuzuku(1, "Aun", {}, false)).toBe(false)
	end
)

test("丸い強調の輪は、将の丸の大きさから広がりながら薄れるのをくり返す", function()
	local p = Config.Mokuhyo
	local hajime = Mokuhyo.maruJotaiOf(0) :: Mokuhyo.MaruJotai
	expect(hajime.bairitsu).toBeNear(p.MaruBairitsu[1], 1e-9)
	expect(hajime.koi).toBeNear(1, 1e-9)
	-- 1回の広がりの間、大きくなり続け、薄くなり続ける
	local mae = hajime
	for step = 1, 9 do
		local ima = Mokuhyo.maruJotaiOf(p.MaruShuki * step / 10) :: Mokuhyo.MaruJotai
		expect(ima.bairitsu > mae.bairitsu).toBe(true)
		expect(ima.koi < mae.koi).toBe(true)
		expect(ima.bairitsu <= p.MaruBairitsu[2]).toBe(true)
		expect(ima.koi >= 0 and ima.koi <= 1).toBe(true)
		mae = ima
	end
	-- 次の周期の頭で元の大きさに戻る
	local tsugi = Mokuhyo.maruJotaiOf(p.MaruShuki) :: Mokuhyo.MaruJotai
	expect(tsugi.bairitsu).toBeNear(p.MaruBairitsu[1], 1e-9)
	expect(tsugi.koi).toBeNear(1, 1e-9)
	-- MaruTime 秒を過ぎたら出さない
	expect(Mokuhyo.maruJotaiOf(p.MaruTime)).toBe(nil)
	expect(Mokuhyo.maruJotaiOf(p.MaruTime + 5)).toBe(nil)
	expect(Mokuhyo.maruJotaiOf(-1)).toBe(nil)
end)

test("目標の指示の値と効果音", function()
	local p = Config.Mokuhyo
	expect(p.MaruTime > 0 and p.MaruTime <= 10).toBe(true)
	-- 出している間に、輪が2回以上広がる
	expect(p.MaruShuki > 0 and p.MaruTime / p.MaruShuki >= 2).toBe(true)
	expect(#p.MaruBairitsu).toBe(2)
	expect(p.MaruBairitsu[1] >= 1 and p.MaruBairitsu[2] > p.MaruBairitsu[1]).toBe(true)
	expect(p.MaruFutosa >= 1).toBe(true)
	-- 効果音は登録表にあり、音量も置いてある
	expect(Sounds.get(Mokuhyo.OTO) ~= nil).toBe(true)
	expect(Config.Sound.Volume[Mokuhyo.OTO] ~= nil).toBe(true)
	expect(Mokuhyo.HYOJO).toBe("Tsujo")
end)
