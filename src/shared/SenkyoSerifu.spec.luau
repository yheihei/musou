--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local Tsuiju = require("./Tsuiju")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Entry = SenkyoSerifu.Entry
type Henka = SenkyoSerifu.Henka

local PARAMS: Config.SenkyoSerifuSection = {
	CheckInterval = 1,
	SekkinRange = 80,
	HanbunRate = 0.5,
	OshiMargin = 5,
	SoguuKyori = 40,
	SesshokuKyori = 35,
}

local function entry(fields: { [string]: any }): Entry
	local result: { [string]: any } = { id = "X", speaker = "Hayate", hyojo = "Tsujo" }
	for key, value in fields do
		result[key] = value
	end
	return result :: any
end

local function matches(e: Entry, d: { [string]: any }): boolean
	return SenkyoSerifu.matches(e, d :: any, PARAMS)
end

test("発火の表に誤りが無い（文・話者・表情・条件・ステージの NPC）", function()
	expect(SenkyoSerifu.check()).toEqual({})
end)

test("発火の表の誤りを見つける", function()
	local original = SenkyoSerifu.definitions.Test
	local broken = table.clone(original)
	table.insert(broken, entry({ id = "NoText", kikkake = "Kaishi" }))
	table.insert(broken, entry({ id = "ShikenKaishi", kikkake = "Kaishi" }))
	table.insert(broken, entry({ id = "ShikenOshi", kikkake = "Oshi" }))
	table.insert(broken, entry({ id = "ShikenTanshuku", kikkake = "Sekkin", gun = "Mikatagun" }))
	table.insert(broken, entry({ id = "ShikenNagai", kikkake = "Hikei", jonin = "Atoza", hikei = "Nanika" }))
	table.insert(broken, entry({ id = "ShikenTsujo", kikkake = "Gekiha", speaker = "Atoza" }))
	SenkyoSerifu.definitions.Test = broken
	local problems = SenkyoSerifu.check()
	SenkyoSerifu.definitions.Test = original
	local joined = table.concat(problems, "\n")
	expect(string.find(joined, "NoText） の文が Serifu.luau に無い", 1, true) ~= nil).toBe(true)
	expect(string.find(joined, "ShikenKaishi） の台詞 ID は Test と重なる", 1, true) ~= nil).toBe(true)
	expect(string.find(joined, "ShikenOshi） に jonin が無い", 1, true) ~= nil).toBe(true)
	expect(
		string.find(joined, "ShikenTanshuku） に拠点の条件（honjin か shubi か kyoten）が無い", 1, true)
			~= nil
	).toBe(true)
	expect(string.find(joined, "ShikenNagai） の jonin Atoza はこのステージの NPC に無い", 1, true) ~= nil).toBe(
		true
	)
	expect(string.find(joined, "ShikenNagai） の秘計 Nanika は無い", 1, true) ~= nil).toBe(true)
	expect(string.find(joined, "ShikenTsujo） の話者 Atoza はこのステージに出ない", 1, true) ~= nil).toBe(
		true
	)
	expect(
		string.find(joined, "ShikenTsujo） に倒れる上忍の条件（jonin か gun）が無い", 1, true) ~= nil
	).toBe(true)
	expect(SenkyoSerifu.check()).toEqual({})
end)

test("伊賀1・敗北確認は、自分の表を持たずに伊賀第1ステージの表を引く", function()
	expect(SenkyoSerifu.definitions.Iga1Haiboku).toBe(nil)
	local entries = SenkyoSerifu.entriesOf("Iga1Haiboku")
	expect(#entries > 0).toBe(true)
	expect(entries).toBe(SenkyoSerifu.entriesOf("Iga1"))
	expect(SenkyoSerifu.entriesOf("Nowhere")).toEqual({})
	expect(SenkyoSerifu.entriesOf(nil)).toEqual({})
end)

test(
	"ほかのステージの表を引くステージの誤り（表が無い、自分の表もある、話者や NPC がそのステージに出ない）を見つける",
	function()
		local stages: { [string]: any } = Stages.definitions :: any
		local koga = table.clone(stages.Iga1Haiboku)
		koga.id = "KogaHaiboku"
		koga.clan = "Koga"
		koga.shuryo = {}
		koga.npcs = {}
		local nowhere = table.clone(stages.Iga1Haiboku)
		nowhere.id = "NowhereHaiboku"
		nowhere.senkyoSerifu = "Nowhere"
		stages.KogaHaiboku = koga
		stages.NowhereHaiboku = nowhere
		SenkyoSerifu.definitions.Iga1Haiboku = {}
		-- 将の条件を置かない行は、表を引くステージでも流れるので、そのステージに話者や上忍が出ないと誤り
		local iga1 = SenkyoSerifu.definitions.Iga1
		table.insert(
			iga1,
			{ id = "Iga1Kari", kikkake = "Gekiha", gun = "Tekigun", by = "Jin", speaker = "Hayate", hyojo = "Tsujo" }
		)
		table.insert(
			iga1,
			{ id = "Iga1Kari2", kikkake = "TairyokuHanbun", jonin = "Hayate", speaker = "Hayate", hyojo = "Kumon" }
		)
		local problems = SenkyoSerifu.check()
		table.remove(iga1)
		table.remove(iga1)
		stages.KogaHaiboku = nil
		stages.NowhereHaiboku = nil
		SenkyoSerifu.definitions.Iga1Haiboku = nil :: any
		local joined = table.concat(problems, "\n")
		local function has(fragment: string): boolean
			return string.find(joined, fragment, 1, true) ~= nil
		end
		expect(has("ステージ NowhereHaiboku の senkyoSerifu が指す Nowhere の表が無い")).toBe(true)
		expect(has("ステージ Iga1Haiboku の表は、senkyoSerifu で Iga1 の表を引くので使われない")).toBe(
			true
		)
		expect(has("KogaHaiboku（Iga1 の表）")).toBe(true)
		expect(has("（Iga1Kari） の話者 Hayate はこのステージに出ない")).toBe(true)
		expect(has("（Iga1Kari2） の jonin Hayate はこのステージの NPC に無い")).toBe(true)
		expect(has("（Iga1Kari） の by Jin はこのストーリーの操作キャラクターでない")).toBe(true)
		expect(SenkyoSerifu.check()).toEqual({})
	end
)

test(
	"伊賀第1ステージの文と話者と表情は、台本の下書き（docs/story/iga-1.md）の同じ ID の行と同じ",
	function()
		local doc = testkit.readFile("docs/story/iga-1.md") :: string
		expect(doc ~= nil).toBe(true)
		-- 台本の表の行（| ID | 発火する出来事 | 話者 | 表情 | 台詞 |）を ID で引く
		local rows: { [string]: { string } } = {}
		for line in string.gmatch(doc, "[^\n]+") do
			local cells = {}
			for cell in string.gmatch(line, "|([^|]*)") do
				table.insert(cells, (string.gsub(cell, "^%s*(.-)%s*$", "%1")))
			end
			if #cells >= 5 and string.match(cells[1], "^B[%w]+$") then
				rows[cells[1]] = cells
			elseif #cells >= 5 and string.match(cells[1], "^S%d%d$") then
				-- 開始のシーンの表の行（| ID | 話者 | 表情 | 台詞 | 条件 |）を、上の列の並びに直す（発火の表に S 行を置いたとき用）
				rows[cells[1]] = { cells[1], cells[5], cells[2], cells[3], cells[4] }
			end
		end
		local names = {
			Hayate = "ハヤテ",
			Jin = "刃",
			Torika = "酉花",
			Sekishusai = "石舟斎",
			KanaOni = "金鬼",
			Atoza = "アトザ",
			Aun = "アウン",
			Karma = "カルマ",
		}
		local hyojo = { Tsujo = "通常", Ikari = "怒り", Odoroki = "驚き", Yorokobi = "喜び", Kumon = "苦悶" }
		local entries = SenkyoSerifu.entriesOf("Iga1")
		expect(#entries > 0).toBe(true)
		for _, e in entries do
			local scriptId = string.sub(e.id, #"Iga1" + 1)
			-- 仮の行（本人未承認の案）は台本にまだ無い。承認されて台本に入ったら kari を外す
			if e.kari then
				expect(rows[scriptId]).toBe(nil)
				expect(string.find(doc, Serifu.textOf(e.id) :: string, 1, true)).toBe(nil)
				continue
			end
			local row = rows[scriptId]
			expect(row ~= nil).toBe(true)
			expect(row[3]).toBe(names[e.speaker])
			expect(row[4]).toBe(hyojo[e.hyojo])
			expect(row[5]).toBe(Serifu.textOf(e.id))
		end
	end
)

test(
	"伊賀1の戦闘の始まり（開始のシーンを見終えた後もスキップした後も）に、出撃しているキャラクターの言葉は出ない（#184 の PM判断 2026-11-12 17:51）",
	function()
		local kaishi: SenkyoSerifu.Henka = { kikkake = "Kaishi" }
		local zenin = { Jin = true, Torika = true, Sekishusai = true, KanaOni = true }
		for _, stageId in { "Iga1", "Iga1Gundan", "Iga1Haiboku" } do
			local entries = SenkyoSerifu.nagareruOf(stageId)
			for _, gyo in SenkyoSerifu.entriesOf(stageId) do
				expect(gyo.kikkake ~= "Kaishi").toBe(true)
				-- 話者は NPC だけ（操作キャラクターの差し込みは無い）
				expect(zenin[gyo.speaker]).toBe(nil)
			end
			expect(SenkyoSerifu.pick(entries, kaishi, {}, zenin)).toEqual({})
			for id in zenin do
				expect(SenkyoSerifu.pick(entries, kaishi, {}, { [id] = true })).toEqual({})
			end
			expect(SenkyoSerifu.pick(entries, kaishi, {}, {})).toEqual({})
		end
		-- 前の版の S07〜S10 の文は表から消した
		for _, id in { "Iga1S07", "Iga1S08", "Iga1S09", "Iga1S10" } do
			expect(Serifu.textOf(id)).toBe(nil)
		end
	end
)

test(
	"伊賀1の敵将の台詞は、その将の出ない伊賀1・敗北確認では流れず、誤りにしない（#108）",
	function()
		local byId: { [string]: SenkyoSerifu.Entry } = {}
		for _, e in SenkyoSerifu.entriesOf("Iga1Haiboku") do
			byId[e.id] = e
		end
		for _, id in { "Iga1B25", "Iga1B26" } do
			local e = byId[id]
			expect(e ~= nil and e.shoGaDeruToki == true and e.jonin == e.speaker).toBe(true)
		end
		-- 敗北確認にはアウン・カルマ・アトザが出ないので、本人の台本の行はどれも流れない（#184）
		expect(SenkyoSerifu.nagareruOf("Iga1Haiboku")).toEqual({})
		expect(#SenkyoSerifu.nagareruOf("Iga1")).toBe(#SenkyoSerifu.entriesOf("Iga1"))
		expect(#SenkyoSerifu.nagareruOf("Iga1Gundan")).toBe(#SenkyoSerifu.entriesOf("Iga1"))
	end
)

test(
	"HP0 の Gekiha に、倒れた本人の台詞は合わない（#125）。伊賀1は一時退避で台本の行を流さない（#184）",
	function()
		local picked = SenkyoSerifu.pick(
			SenkyoSerifu.entriesOf("Iga1"),
			{ kikkake = "Gekiha", jonin = "Aun", gun = "Tekigun", shuryo = false },
			{},
			{}
		)
		expect(picked).toEqual({})
		for _, stageId in { "Iga1", "Test" } do
			for _, e in SenkyoSerifu.entriesOf(stageId) do
				expect(e.id ~= "Iga1B12" and e.id ~= "Iga1B13").toBe(true)
				expect(not (e.kikkake == "Gekiha" and e.jonin ~= nil and e.jonin == e.speaker)).toBe(true)
			end
		end
	end
)

test(
	"省く撃破の Gekiha は、合った台詞を出したことにして何も送らない（#125 の PM判断 11/05 22:59）",
	function()
		local entries = SenkyoSerifu.entriesOf("Test")
		local henka: SenkyoSerifu.Henka =
			{ kikkake = "Gekiha", jonin = "ShikenJonin1", gun = "Tekigun", shuryo = false, by = "Jin" }
		local played = {}
		local picked = SenkyoSerifu.pick(entries, henka, played, { Jin = true })
		local ids = {}
		for _, picked1 in picked do
			table.insert(ids, picked1.id)
		end
		expect(ids).toEqual({ "ShikenGekihaTeki", "ShikenGekihaJin" })
		expect(SenkyoSerifu.dasu(picked, played, true)).toEqual({})
		expect(played).toEqual({ ShikenGekihaTeki = true, ShikenGekihaJin = true })
		-- 後の撃破でも出さない
		henka.jonin = "ShikenJonin2"
		expect(SenkyoSerifu.pick(entries, henka, played, { Jin = true })).toEqual({})
		-- 省かなければ、合った台詞をそのまま送る
		local played2 = {}
		local picked2 = SenkyoSerifu.pick(entries, henka, played2, { Jin = true })
		expect(#SenkyoSerifu.dasu(picked2, played2, false)).toBe(2)
		expect(played2).toEqual({ ShikenGekihaTeki = true, ShikenGekihaJin = true })
	end
)

test("戦闘のフェーズの開始には Kaishi だけが合う", function()
	expect(matches(entry({ kikkake = "Kaishi" }), { kikkake = "Kaishi" })).toBe(true)
	expect(matches(entry({ kikkake = "Kaishi" }), { kikkake = "Seiatsu", gun = "Tekigun" })).toBe(false)
end)

test("制圧と孤立は軍で絞る", function()
	local teki = entry({ kikkake = "Seiatsu", gun = "Tekigun" })
	expect(matches(teki, { kikkake = "Seiatsu", gun = "Tekigun" })).toBe(true)
	expect(matches(teki, { kikkake = "Seiatsu", gun = "Mikatagun" })).toBe(false)
	local koritsu = entry({ kikkake = "Koritsu", gun = "Mikatagun" })
	expect(matches(koritsu, { kikkake = "Koritsu", gun = "Mikatagun" })).toBe(true)
	expect(matches(koritsu, { kikkake = "Koritsu", gun = "Tekigun" })).toBe(false)
end)

test("接近は拠点の軍と、本陣か担当の上忍と、近づいた部隊の上忍で絞る", function()
	local honjin = entry({ kikkake = "Sekkin", gun = "Mikatagun", honjin = true })
	expect(matches(honjin, { kikkake = "Sekkin", gun = "Mikatagun", honjin = true, shubi = {} })).toBe(true)
	expect(matches(honjin, { kikkake = "Sekkin", gun = "Mikatagun", honjin = false, shubi = {} })).toBe(false)
	expect(matches(honjin, { kikkake = "Sekkin", gun = "Tekigun", honjin = true, shubi = {} })).toBe(false)
	local nishi = entry({ kikkake = "Sekkin", gun = "Mikatagun", shubi = "Rei", butaiJonin = "Aun" })
	local base = { kikkake = "Sekkin", gun = "Mikatagun", honjin = false, shubi = { "Rei" }, butaiJonin = "Aun" }
	expect(matches(nishi, base)).toBe(true)
	expect(matches(nishi, { kikkake = "Sekkin", gun = "Mikatagun", honjin = false, shubi = { "Rei" } })).toBe(false)
	expect(matches(nishi, { kikkake = "Sekkin", gun = "Mikatagun", honjin = false, shubi = { "Anne" } })).toBe(false)
	-- 近づいた部隊の上忍を置かなければ、どの部隊でも合う
	local any = entry({ kikkake = "Sekkin", gun = "Mikatagun", shubi = "Rei" })
	expect(matches(any, { kikkake = "Sekkin", gun = "Mikatagun", honjin = false, shubi = { "Rei" } })).toBe(true)
end)

test("耐久が半分を切ったのは、半分以上から半分より下へ変わったときだけ", function()
	local e = entry({ kikkake = "TaikyuHanbun", gun = "Mikatagun", shubi = "Rei" })
	local function d(before: number, after: number, gun: string?): { [string]: any }
		return {
			kikkake = "TaikyuHanbun",
			gun = gun or "Mikatagun",
			honjin = false,
			shubi = { "Rei" },
			before = before,
			after = after,
			max = 30,
		}
	end
	expect(matches(e, d(16, 14))).toBe(true)
	expect(matches(e, d(15, 14))).toBe(true)
	expect(matches(e, d(15, 15))).toBe(false)
	expect(matches(e, d(14, 13))).toBe(false)
	expect(matches(e, d(13, 20))).toBe(false)
	expect(matches(e, d(16, 14, "Tekigun"))).toBe(false)
end)

test("押されているのは、交戦の損害が相手より OshiMargin 以上多いとき", function()
	local e = entry({ kikkake = "Oshi", jonin = "Anne" })
	expect(matches(e, { kikkake = "Oshi", jonin = "Anne", songai = 8, aiteSongai = 3 })).toBe(true)
	expect(matches(e, { kikkake = "Oshi", jonin = "Anne", songai = 7, aiteSongai = 3 })).toBe(false)
	expect(matches(e, { kikkake = "Oshi", jonin = "Shion", songai = 8, aiteSongai = 3 })).toBe(false)
	expect(matches(e, { kikkake = "Oshi", jonin = "Anne" })).toBe(false)
end)

test("秘計と奇襲と姿を現したのは、上忍と秘計で絞る", function()
	local rakuseki = entry({ kikkake = "Hikei", jonin = "Roton", hikei = "Rakuseki" })
	expect(matches(rakuseki, { kikkake = "Hikei", jonin = "Roton", hikei = "Rakuseki" })).toBe(true)
	expect(matches(rakuseki, { kikkake = "Hikei", jonin = "Roton", hikei = "Daikakei" })).toBe(false)
	expect(matches(rakuseki, { kikkake = "Hikei", jonin = "Dan", hikei = "Rakuseki" })).toBe(false)
	expect(matches(entry({ kikkake = "Kishu", jonin = "Dan" }), { kikkake = "Kishu", jonin = "Dan" })).toBe(true)
	expect(matches(entry({ kikkake = "Kishu", jonin = "Dan" }), { kikkake = "Kishu", jonin = "Roton" })).toBe(false)
	local shutsugen = entry({ kikkake = "Shutsugen", jonin = "Atoza" })
	expect(matches(shutsugen, { kikkake = "Shutsugen", jonin = "Atoza" })).toBe(true)
	expect(matches(shutsugen, { kikkake = "Shutsugen", jonin = "Aun" })).toBe(false)
end)

test(
	"撃破は上忍で絞るか、軍の上忍（首領を除く）で絞り、by で倒した人のキャラクターを絞る",
	function()
		local aun = entry({ kikkake = "Gekiha", jonin = "Aun" })
		expect(matches(aun, { kikkake = "Gekiha", jonin = "Aun", gun = "Tekigun", shuryo = false })).toBe(true)
		expect(matches(aun, { kikkake = "Gekiha", jonin = "Dan", gun = "Tekigun", shuryo = false })).toBe(false)
		local teki = entry({ kikkake = "Gekiha", gun = "Tekigun" })
		expect(matches(teki, { kikkake = "Gekiha", jonin = "Dan", gun = "Tekigun", shuryo = false })).toBe(true)
		expect(matches(teki, { kikkake = "Gekiha", jonin = "Atoza", gun = "Tekigun", shuryo = true })).toBe(false)
		expect(matches(teki, { kikkake = "Gekiha", jonin = "Rei", gun = "Mikatagun", shuryo = false })).toBe(false)
		local jin = entry({ kikkake = "Gekiha", gun = "Tekigun", by = "Jin" })
		expect(matches(jin, { kikkake = "Gekiha", jonin = "Dan", gun = "Tekigun", shuryo = false, by = "Jin" })).toBe(
			true
		)
		expect(matches(jin, { kikkake = "Gekiha", jonin = "Dan", gun = "Tekigun", shuryo = false, by = "Torika" })).toBe(
			false
		)
		expect(matches(jin, { kikkake = "Gekiha", jonin = "Dan", gun = "Tekigun", shuryo = false })).toBe(false)
	end
)

test(
	"体力が半分を切ったのは、半分以上から半分より下へ変わったときで、倒れたときは除く",
	function()
		local e = entry({ kikkake = "TairyokuHanbun", jonin = "Hayate" })
		local function d(before: number, after: number): { [string]: any }
			return { kikkake = "TairyokuHanbun", jonin = "Hayate", before = before, after = after, max = 1000 }
		end
		expect(matches(e, d(520, 480))).toBe(true)
		expect(matches(e, d(500, 499))).toBe(true)
		expect(matches(e, d(480, 400))).toBe(false)
		expect(matches(e, d(600, 0))).toBe(false)
		expect(matches(e, d(600, 550))).toBe(false)
	end
)

test(
	"残り時間は境を上から越えたときだけ、兵力はちょうどその値まで減ったときだけ",
	function()
		local nokori = entry({ kikkake = "Nokori", seconds = 600 })
		expect(matches(nokori, { kikkake = "Nokori", before = 600.5, after = 599.5 })).toBe(true)
		expect(matches(nokori, { kikkake = "Nokori", before = 599, after = 598 })).toBe(false)
		expect(matches(nokori, { kikkake = "Nokori", before = 700, after = 650 })).toBe(false)
		expect(matches(nokori, { kikkake = "Nokori", after = 500 })).toBe(false)
		local heiryoku = entry({ kikkake = "Heiryoku", value = 1 })
		expect(matches(heiryoku, { kikkake = "Heiryoku", before = 2, after = 1 })).toBe(true)
		expect(matches(heiryoku, { kikkake = "Heiryoku", before = 5, after = 1 })).toBe(true)
		expect(matches(heiryoku, { kikkake = "Heiryoku", before = 1, after = 1 })).toBe(false)
		expect(matches(heiryoku, { kikkake = "Heiryoku", before = 0, after = 1 })).toBe(false)
		expect(matches(heiryoku, { kikkake = "Heiryoku", before = 2, after = 0 })).toBe(false)
	end
)

test(
	"出した台詞は2回目を出さず、操作キャラクターの差し込みはそのキャラクターで出撃したときだけ",
	function()
		local npc = entry({ id = "A", kikkake = "Kaishi", speaker = "Hayate" })
		local jin = entry({ id = "B", kikkake = "Kaishi", speaker = "Jin" })
		expect(SenkyoSerifu.canPlay(npc, {}, {})).toBe(true)
		expect(SenkyoSerifu.canPlay(npc, { A = true }, {})).toBe(false)
		expect(SenkyoSerifu.canPlay(jin, {}, {})).toBe(false)
		expect(SenkyoSerifu.canPlay(jin, {}, { Torika = true })).toBe(false)
		expect(SenkyoSerifu.canPlay(jin, {}, { Jin = true })).toBe(true)
		expect(SenkyoSerifu.canPlay(jin, { B = true }, { Jin = true })).toBe(false)
	end
)

test("変化に合う台詞を表の順にすべて選ぶ", function()
	local entries = {
		entry({ id = "First", kikkake = "Gekiha", gun = "Tekigun", speaker = "Hayate" }),
		entry({ id = "Other", kikkake = "Kaishi", speaker = "Hayate" }),
		entry({ id = "JinLine", kikkake = "Gekiha", gun = "Tekigun", by = "Jin", speaker = "Jin" }),
		entry({ id = "TorikaLine", kikkake = "Gekiha", gun = "Tekigun", by = "Torika", speaker = "Torika" }),
	}
	local d: Henka = { kikkake = "Gekiha", jonin = "Dan", gun = "Tekigun", shuryo = false, by = "Jin" }
	local picked = SenkyoSerifu.pick(entries, d, {}, { Jin = true, Torika = true }, PARAMS)
	expect(#picked).toBe(2)
	expect(picked[1].id).toBe("First")
	expect(picked[2].id).toBe("JinLine")
	-- 出した台詞は外れる
	local again = SenkyoSerifu.pick(entries, d, { First = true }, { Jin = true }, PARAMS)
	expect(#again).toBe(1)
	expect(again[1].id).toBe("JinLine")
end)

test("まだ出していないきっかけの台詞があるかを数える", function()
	local entries = {
		entry({ id = "A", kikkake = "Nokori", seconds = 600 }),
		entry({ id = "B", kikkake = "Nokori", seconds = 300 }),
	}
	expect(SenkyoSerifu.hasPending(entries, "Nokori", {})).toBe(true)
	expect(SenkyoSerifu.hasPending(entries, "Nokori", { A = true })).toBe(true)
	expect(SenkyoSerifu.hasPending(entries, "Nokori", { A = true, B = true })).toBe(false)
	expect(SenkyoSerifu.hasPending(entries, "Sekkin", {})).toBe(false)
end)

test("ステージの表を引き、表の無いステージは空", function()
	expect(#SenkyoSerifu.entriesOf("Test") > 0).toBe(true)
	expect(#SenkyoSerifu.entriesOf("Nowhere")).toBe(0)
	expect(#SenkyoSerifu.entriesOf(nil)).toBe(0)
end)

test("試験用ステージの表は、途中到着と遭遇を除くどのきっかけも1本以上ある", function()
	local found: { [string]: boolean } = {}
	for _, e in SenkyoSerifu.entriesOf("Test") do
		found[e.kikkake] = true
	end
	for _, kikkake in SenkyoSerifu.kikkakeList do
		-- 試験用ステージの首領は途中で着かない（Stages.luau の tochaku）。遭遇の行は、伊賀1の仮の行を確定原稿で外したので今は無い（#184）
		-- 試験用ステージに段階の目標と付いてくる人物は無い（Dankai・Sesshoku の行は伊賀2 の新しい配置の表にある）
		if kikkake ~= "Tochaku" and kikkake ~= "Soguu" and kikkake ~= "Dankai" and kikkake ~= "Sesshoku" then
			expect(found[kikkake] == true).toBe(true)
		end
	end
end)

local function hanaseruIds(henka: SenkyoSerifu.Henka, sortied: { [string]: boolean }?): { string }
	local ids = {}
	for _, e in SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga1"), henka, {}, sortied or {}) do
		table.insert(ids, e.id)
	end
	return ids
end

test("アトザの到着は、アウンの生死で分かれてハヤテが受ける（#184）", function()
	local base = { kikkake = "Tochaku", jonin = "Atoza" }
	expect(hanaseruIds(table.clone(base) :: any)).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35" })
	local taijo = table.clone(base) :: any
	taijo.taijo = { Aun = true }
	expect(hanaseruIds(taijo)).toEqual({ "Iga1B33", "Iga1B34", "Iga1B35" })
	-- カルマの最終離脱は分岐を変えない
	local karma = table.clone(base) :: any
	karma.taijo = { Karma = true }
	expect(hanaseruIds(karma)).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35" })
end)

test("門前の台詞は、門前への接近でアウンが戦場にいるときだけ（#184）", function()
	local base = { kikkake = "Sekkin", gun = "Mikatagun", honjin = false, shubi = {}, kyoten = "Monzen" }
	expect(hanaseruIds(table.clone(base) :: any)).toEqual({ "Iga1B41", "Iga1B42" })
	local taijo = table.clone(base) :: any
	taijo.taijo = { Aun = true }
	expect(hanaseruIds(taijo)).toEqual({})
	local hoka = table.clone(base) :: any
	hoka.kyoten = "Kawabe"
	expect(hanaseruIds(hoka)).toEqual({})
	expect(hanaseruIds({ kikkake = "Sekkin", gun = "Tekigun", honjin = false, shubi = {}, kyoten = "Monzen" })).toEqual({})
end)

test("アウンの最終離脱をハヤテが受け、交戦の台詞は将ごと（#184）", function()
	expect(hanaseruIds({ kikkake = "Saigo", jonin = "Aun" })).toEqual({ "Iga1B28" })
	expect(hanaseruIds({ kikkake = "Saigo", jonin = "Karma" })).toEqual({})
	expect(hanaseruIds({ kikkake = "Shutsugen", jonin = "Aun" })).toEqual({ "Iga1B25" })
	expect(hanaseruIds({ kikkake = "Shutsugen", jonin = "Karma" })).toEqual({ "Iga1B26", "Iga1B27" })
	expect(hanaseruIds({ kikkake = "Shutsugen", jonin = "Atoza" })).toEqual({})
end)

test(
	"接触は、付いてくる人物にいちばん近い出撃メンバーが SesshokuKyori 以内のときだけ合う（本人の依頼 2026-11-24）",
	function()
		local sesshoku = entry({ kikkake = "Sesshoku", hito = "KariAnne", tsuiju = { KariAnne = false } })
		local mada = { KariRei = false, KariYui = false, KariAnne = false, KariShion = false }
		expect(matches(sesshoku, { kikkake = "Sesshoku", hito = "KariAnne", kyori = 35, tsuiju = mada })).toBe(true)
		expect(matches(sesshoku, { kikkake = "Sesshoku", hito = "KariAnne", kyori = 35.1, tsuiju = mada })).toBe(false)
		expect(matches(sesshoku, { kikkake = "Sesshoku", hito = "KariShion", kyori = 5, tsuiju = mada })).toBe(false)
		expect(matches(sesshoku, { kikkake = "Sesshoku", hito = "KariAnne", tsuiju = mada })).toBe(false)
		expect(matches(sesshoku, { kikkake = "Soguu", jonin = "KariAnne", kyori = 5, tsuiju = mada })).toBe(false)
		-- 助けた後（付いた後）は出さない
		local tsuita = { KariRei = false, KariYui = false, KariAnne = true, KariShion = false }
		expect(matches(sesshoku, { kikkake = "Sesshoku", hito = "KariAnne", kyori = 5, tsuiju = tsuita })).toBe(false)
		-- 接触の距離は、遭遇より近く、砦の範囲の半分（45）より内側
		expect(Config.SenkyoSerifu.SesshokuKyori < Config.SenkyoSerifu.SoguuKyori).toBe(true)
		expect(Config.SenkyoSerifu.SesshokuKyori < 45).toBe(true)
	end
)

test(
	"伊賀2 の新しい配置の初めての出会いの一言は、三の砦と四の砦のどちらが先でも、それぞれ 1 回ずつ出て、ほかの行と重ならない（本人の依頼 2026-11-24）",
	function()
		local entries = SenkyoSerifu.entriesOf("Iga2Shin")
		local function ids(henka: SenkyoSerifu.Henka, played: { [string]: boolean }): { string }
			local picked = SenkyoSerifu.pick(entries, henka, played, {})
			local result = {}
			for _, e in SenkyoSerifu.dasu(picked, played) do
				table.insert(result, e.id)
			end
			return result
		end
		for _, jun in { { "KariAnne", "KariShion" }, { "KariShion", "KariAnne" } } do
			local played: { [string]: boolean } = {}
			local tsuiju = { KariRei = false, KariYui = false, KariAnne = false, KariShion = false }
			-- 味方拠点で、結の礼と狐白の一言（どちらも 1 回だけ）
			expect(ids({ kikkake = "Sesshoku", hito = "KariYui", kyori = 30, tsuiju = tsuiju }, played)).toEqual({
				"Iga2ShinSesshokuYui",
			})
			expect(ids({ kikkake = "Soguu", jonin = "KariKohaku", kyori = 30, tsuiju = tsuiju }, played)).toEqual({
				"Iga2ShinKohakuSoguu",
			})
			expect(ids({ kikkake = "Sesshoku", hito = "KariYui", kyori = 10, tsuiju = tsuiju }, played)).toEqual({})
			expect(ids({ kikkake = "Soguu", jonin = "KariKohaku", kyori = 10, tsuiju = tsuiju }, played)).toEqual({})
			-- 後半の別の個体と、咲耶・岩爺では出ない
			for _, jonin in { "KariKohakuAto", "KariSakuya", "KariGanzi" } do
				expect(ids({ kikkake = "Soguu", jonin = jonin, kyori = 10, tsuiju = tsuiju }, {})).toEqual({})
			end
			tsuiju.KariRei, tsuiju.KariYui = true, true
			-- 砦ごとに、近づいたときの礼 → 制圧の 2 行。順が逆でも同じ行
			for _, hito in jun do
				local sesshoku = ids({ kikkake = "Sesshoku", hito = hito, kyori = 20, tsuiju = tsuiju }, played)
				expect(sesshoku).toEqual({
					if hito == "KariAnne" then "Iga2ShinSesshokuAnne" else "Iga2ShinSesshokuShion",
				})
				tsuiju[hito] = true
				local kyoten = if hito == "KariAnne" then "Toride3" else "Toride4"
				local seiatsu =
					ids({ kikkake = "Seiatsu", gun = "Mikatagun", kyoten = kyoten, tsuiju = tsuiju }, played)
				expect(#seiatsu).toBe(2)
				-- 助けた後に近づいても礼は出ない
				expect(ids({ kikkake = "Sesshoku", hito = hito, kyori = 5, tsuiju = tsuiju }, {})).toEqual({})
			end
		end
		-- 礼の文は、助けた後の礼（Shurai1・Anne1・Shion1）と同じ文にしない
		local ato = { "Iga2ShinShurai1", "Iga2ShinAnne1", "Iga2ShinShion1" }
		for _, id in { "Iga2ShinSesshokuYui", "Iga2ShinSesshokuAnne", "Iga2ShinSesshokuShion" } do
			for _, other in ato do
				expect(Serifu.textOf(id) ~= Serifu.textOf(other)).toBe(true)
			end
		end
	end
)

test("遭遇は、いちばん近い出撃メンバーが SoguuKyori 以内のときだけ合う（#184）", function()
	local soguu = entry({ kikkake = "Soguu", jonin = "Atoza" })
	expect(matches(soguu, { kikkake = "Soguu", jonin = "Atoza", kyori = 40 })).toBe(true)
	expect(matches(soguu, { kikkake = "Soguu", jonin = "Atoza", kyori = 0 })).toBe(true)
	expect(matches(soguu, { kikkake = "Soguu", jonin = "Atoza", kyori = 40.1 })).toBe(false)
	expect(matches(soguu, { kikkake = "Soguu", jonin = "Aun", kyori = 10 })).toBe(false)
	-- 距離の無い変化（出撃メンバーがいない）と、到着・個体の出現では合わない
	expect(matches(soguu, { kikkake = "Soguu", jonin = "Atoza" })).toBe(false)
	expect(matches(soguu, { kikkake = "Tochaku", jonin = "Atoza" })).toBe(false)
	expect(matches(soguu, { kikkake = "Shutsugen", jonin = "Atoza" })).toBe(false)
end)

test("将の個体からいちばん近い出撃メンバーまでの水平の距離", function()
	expect(SenkyoSerifu.saitanKyori({ x = 0, z = 0 }, {})).toBe(nil)
	expect(SenkyoSerifu.saitanKyori({ x = 0, z = 0 }, { { x = 30, z = 40 } })).toBe(50)
	expect(
		SenkyoSerifu.saitanKyori({ x = 10, z = -10 }, { { x = 110, z = -10 }, { x = 10, z = 20 }, { x = 70, z = 70 } })
	).toBe(30)
end)

test(
	"遭遇の台詞は、着いただけ・個体が出ただけでは出ず、近づいた1回だけ出て、次の出撃でまた出せる（#184）",
	function()
		-- 伊賀1のアトザとの遭遇の仮の行は確定原稿（#184 の PM判断 2026-11-11）で外したので、仕組みは合成の表で確かめる
		local entries = table.clone(SenkyoSerifu.nagareruOf("Iga1"))
		table.insert(entries, entry({ id = "ShikenSoguu", kikkake = "Soguu", jonin = "Atoza", speaker = "Atoza" }))
		local played: { [string]: boolean } = {}
		local function dasu(henka: { [string]: any }): { string }
			local ids = {}
			for _, e in SenkyoSerifu.dasu(SenkyoSerifu.pick(entries, henka :: any, played, {}), played) do
				table.insert(ids, e.id)
			end
			return ids
		end
		-- 到着と個体の出現（遠くの出撃メンバーの前に出ただけ）では、遭遇を済ませない
		expect(dasu({ kikkake = "Tochaku", jonin = "Atoza" })).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35" })
		expect(dasu({ kikkake = "Shutsugen", jonin = "Atoza" })).toEqual({})
		expect(dasu({ kikkake = "Soguu", jonin = "Atoza", kyori = 120 })).toEqual({})
		expect(played.ShikenSoguu).toBe(nil)
		expect(SenkyoSerifu.hasPending(entries, "Soguu", played)).toBe(true)
		-- 初めて近づいた（複数人が同時に近づいても、見回りの1回はいちばん近い人の距離の1件）
		local kyori = SenkyoSerifu.saitanKyori({ x = 0, z = 0 }, { { x = 0, z = 35 }, { x = 20, z = 0 } })
		expect(dasu({ kikkake = "Soguu", jonin = "Atoza", kyori = kyori })).toEqual({ "ShikenSoguu" })
		-- 再接近・個体の出直しの後の接近では出ない（見回りももう見ない）
		expect(dasu({ kikkake = "Soguu", jonin = "Atoza", kyori = 5 })).toEqual({})
		expect(dasu({ kikkake = "Shutsugen", jonin = "Atoza" })).toEqual({})
		expect(dasu({ kikkake = "Soguu", jonin = "Atoza", kyori = 5 })).toEqual({})
		expect(SenkyoSerifu.hasPending(entries, "Soguu", played)).toBe(false)
		-- アウンの生死によらない
		played = {}
		expect(dasu({ kikkake = "Soguu", jonin = "Atoza", kyori = 5, taijo = { Aun = true } })).toEqual({
			"ShikenSoguu",
		})
		-- 新しい出撃（出した記録を空にする）ではまた1回出せる
		played = {}
		expect(dasu({ kikkake = "Soguu", jonin = "Atoza", kyori = 39 })).toEqual({ "ShikenSoguu" })
		-- 伊賀1の表に遭遇の行は無い（仮の行を通常の表示から外した）。見回りは遭遇を見ない
		expect(SenkyoSerifu.hasPending(SenkyoSerifu.nagareruOf("Iga1"), "Soguu", {})).toBe(false)
		expect(SenkyoSerifu.hasPending(SenkyoSerifu.nagareruOf("Iga1Haiboku"), "Soguu", {})).toBe(false)
		expect(Serifu.textOf("Iga1KariSoguuAtoza")).toBe(nil)
	end
)

test(
	"制圧は、kyoten を置いた行だけ拠点でも絞る（省いた行はどの拠点でも合う）",
	function()
		local toride = entry({ kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride3" })
		expect(matches(toride, { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride3" })).toBe(true)
		expect(matches(toride, { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride4" })).toBe(false)
		expect(matches(toride, { kikkake = "Seiatsu", gun = "Mikatagun" })).toBe(false)
		expect(matches(toride, { kikkake = "Seiatsu", gun = "Tekigun", kyoten = "Toride3" })).toBe(false)
		local dokodemo = entry({ kikkake = "Seiatsu", gun = "Mikatagun" })
		expect(matches(dokodemo, { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride3" })).toBe(true)
		-- 孤立は拠点で絞らない
		local koritsu = entry({ kikkake = "Koritsu", gun = "Mikatagun", kyoten = "Toride3" })
		expect(matches(koritsu, { kikkake = "Koritsu", gun = "Mikatagun" })).toBe(true)
	end
)

test("段が済んだのは、段の ID で絞る", function()
	local shurai = entry({ kikkake = "Dankai", dan = "Shurai" })
	expect(matches(shurai, { kikkake = "Dankai", dan = "Shurai" })).toBe(true)
	expect(matches(shurai, { kikkake = "Dankai", dan = "Kyushutsu" })).toBe(false)
	expect(matches(shurai, { kikkake = "Dankai" })).toBe(false)
	expect(matches(shurai, { kikkake = "Kaishi" })).toBe(false)
	expect(matches(entry({ kikkake = "Dankai" }), { kikkake = "Dankai" })).toBe(false)
end)

test(
	"拠点の持ち主の条件（kyotenGun）は、どのきっかけでも、置いた拠点の全部をその軍が今持っているときだけ合う（#159）",
	function()
		local ryoho = entry({ kikkake = "Dankai", dan = "Shurai", kyotenGun = { A = "Tekigun", B = "Tekigun" } })
		local katahou = entry({ kikkake = "Dankai", dan = "Shurai", kyotenGun = { A = "Tekigun", B = "Mikatagun" } })
		local nashi = entry({ kikkake = "Dankai", dan = "Shurai" })
		local teki = { A = "Tekigun", B = "Tekigun", C = "Mikatagun" }
		local bOchita = { A = "Tekigun", B = "Mikatagun", C = "Mikatagun" }
		expect(SenkyoSerifu.kyotenGunMatches(ryoho, teki :: any)).toBe(true)
		expect(SenkyoSerifu.kyotenGunMatches(ryoho, bOchita :: any)).toBe(false)
		expect(SenkyoSerifu.kyotenGunMatches(katahou, bOchita :: any)).toBe(true)
		expect(SenkyoSerifu.kyotenGunMatches(katahou, teki :: any)).toBe(false)
		-- 条件の無い行は、今の持ち主によらない（持ち主の表が無くても合う）
		expect(SenkyoSerifu.kyotenGunMatches(nashi, teki :: any)).toBe(true)
		expect(SenkyoSerifu.kyotenGunMatches(nashi, nil)).toBe(true)
		-- 今の持ち主が分からない（表が無い・表にその拠点が無い）行は合わない（古い行き先を言うより黙る）
		expect(SenkyoSerifu.kyotenGunMatches(ryoho, nil)).toBe(false)
		expect(SenkyoSerifu.kyotenGunMatches(ryoho, { A = "Tekigun" })).toBe(false)
		expect(SenkyoSerifu.kyotenGunMatches(ryoho, {})).toBe(false)
		-- matches は、きっかけの条件と両方が合うときだけ
		expect(matches(ryoho, { kikkake = "Dankai", dan = "Shurai", kyotenGun = teki })).toBe(true)
		expect(matches(ryoho, { kikkake = "Dankai", dan = "Shurai", kyotenGun = bOchita })).toBe(false)
		expect(matches(ryoho, { kikkake = "Dankai", dan = "Shurai" })).toBe(false)
		expect(matches(ryoho, { kikkake = "Dankai", dan = "Kyushutsu", kyotenGun = teki })).toBe(false)
		expect(matches(nashi, { kikkake = "Dankai", dan = "Shurai" })).toBe(true)
		-- ほかのきっかけの行にも付けられる（制圧した拠点とは別の拠点の持ち主で絞る）
		local seiatsu = entry({ kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "B", kyotenGun = { A = "Tekigun" } })
		local henka = { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "B" }
		expect(matches(seiatsu, { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "B", kyotenGun = bOchita })).toBe(
			true
		)
		expect(
			matches(seiatsu, { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "B", kyotenGun = { A = "Mikatagun" } })
		).toBe(false)
		expect(matches(seiatsu, henka)).toBe(false)
		local kaishi = entry({ kikkake = "Kaishi", kyotenGun = { A = "Mikatagun" } })
		expect(matches(kaishi, { kikkake = "Kaishi", kyotenGun = { A = "Mikatagun" } })).toBe(true)
		expect(matches(kaishi, { kikkake = "Kaishi", kyotenGun = { A = "Tekigun" } })).toBe(false)
	end
)

test(
	"拠点の持ち主の条件の誤り（配置に無い拠点・無い軍・空の条件）を見つける（#159）",
	function()
		local original = SenkyoSerifu.definitions.Iga2Shin
		local broken = table.clone(original)
		table.insert(
			broken,
			entry({
				id = "ShikenTsujo",
				kikkake = "Kaishi",
				speaker = "KariRei",
				kyotenGun = { Toride3 = "Tekigun", Toride99 = "Tekigun" },
			})
		)
		table.insert(
			broken,
			entry({ id = "ShikenTanshuku", kikkake = "Kaishi", speaker = "KariRei", kyotenGun = { Toride4 = "Nanika" } })
		)
		table.insert(broken, entry({ id = "ShikenNagai", kikkake = "Kaishi", speaker = "KariRei", kyotenGun = {} }))
		SenkyoSerifu.definitions.Iga2Shin = broken
		local problems = SenkyoSerifu.check()
		SenkyoSerifu.definitions.Iga2Shin = original
		local joined = table.concat(problems, "\n")
		local function has(fragment: string): boolean
			return string.find(joined, fragment, 1, true) ~= nil
		end
		expect(has("ShikenTsujo） の kyotenGun の拠点 Toride99 はこのステージの配置に無い")).toBe(
			true
		)
		expect(has("ShikenTanshuku） の kyotenGun の拠点 Toride4 の軍 Nanika は無い")).toBe(true)
		expect(has("ShikenNagai） の kyotenGun に拠点が無い")).toBe(true)
		expect(#problems).toBe(3)
		expect(SenkyoSerifu.check()).toEqual({})
	end
)

test(
	"付いてくる人物の条件（tsuiju）は、どのきっかけでも、置いた人物の全部がその状態のときだけ合う（#159）",
	function()
		local futari = entry({ kikkake = "Dankai", dan = "Shurai", tsuiju = { A = false, B = false } })
		local hitori = entry({ kikkake = "Dankai", dan = "Shurai", tsuiju = { A = false, B = true } })
		local nashi = entry({ kikkake = "Dankai", dan = "Shurai" })
		local mada = { A = false, B = false, C = true }
		local bTsuita = { A = false, B = true, C = true }
		expect(SenkyoSerifu.tsuijuMatches(futari, mada)).toBe(true)
		expect(SenkyoSerifu.tsuijuMatches(futari, bTsuita)).toBe(false)
		expect(SenkyoSerifu.tsuijuMatches(hitori, bTsuita)).toBe(true)
		expect(SenkyoSerifu.tsuijuMatches(hitori, mada)).toBe(false)
		-- 条件の無い行は、状態によらない（状態の表が無くても合う）
		expect(SenkyoSerifu.tsuijuMatches(nashi, mada)).toBe(true)
		expect(SenkyoSerifu.tsuijuMatches(nashi, nil)).toBe(true)
		-- 状態が分からない（表が無い・表にその人物が無い）行は合わない。「まだ付いていない」（false）の条件も、分からない
		-- 人物には合わない
		expect(SenkyoSerifu.tsuijuMatches(futari, nil)).toBe(false)
		expect(SenkyoSerifu.tsuijuMatches(futari, { A = false })).toBe(false)
		expect(SenkyoSerifu.tsuijuMatches(futari, {})).toBe(false)
		-- matches は、きっかけの条件と両方が合うときだけ
		expect(matches(futari, { kikkake = "Dankai", dan = "Shurai", tsuiju = mada })).toBe(true)
		expect(matches(futari, { kikkake = "Dankai", dan = "Shurai", tsuiju = bTsuita })).toBe(false)
		expect(matches(futari, { kikkake = "Dankai", dan = "Shurai" })).toBe(false)
		expect(matches(futari, { kikkake = "Dankai", dan = "Kyushutsu", tsuiju = mada })).toBe(false)
		expect(matches(nashi, { kikkake = "Dankai", dan = "Shurai" })).toBe(true)
		-- 拠点の持ち主の条件（kyotenGun）とは別に見る。両方を置いた行は、両方が合うときだけ
		local ryoho = entry({ kikkake = "Kaishi", tsuiju = { A = true }, kyotenGun = { K = "Tekigun" } })
		expect(matches(ryoho, { kikkake = "Kaishi", tsuiju = { A = true }, kyotenGun = { K = "Tekigun" } })).toBe(true)
		expect(matches(ryoho, { kikkake = "Kaishi", tsuiju = { A = false }, kyotenGun = { K = "Tekigun" } })).toBe(
			false
		)
		expect(matches(ryoho, { kikkake = "Kaishi", tsuiju = { A = true }, kyotenGun = { K = "Mikatagun" } })).toBe(
			false
		)
	end
)

test(
	"付いてくる人物の条件の誤り（付いてくる人物でない・true と false でない状態・空の条件）を見つける（#159）",
	function()
		local original = SenkyoSerifu.definitions.Iga2Shin
		local broken = table.clone(original)
		table.insert(
			broken,
			entry({
				id = "ShikenTsujo",
				kikkake = "Kaishi",
				speaker = "KariRei",
				tsuiju = { KariAnne = false, KariSakuya = false },
			})
		)
		table.insert(
			broken,
			entry({ id = "ShikenTanshuku", kikkake = "Kaishi", speaker = "KariRei", tsuiju = { KariShion = "Mada" } })
		)
		table.insert(broken, entry({ id = "ShikenNagai", kikkake = "Kaishi", speaker = "KariRei", tsuiju = {} }))
		SenkyoSerifu.definitions.Iga2Shin = broken
		local problems = SenkyoSerifu.check()
		SenkyoSerifu.definitions.Iga2Shin = original
		local joined = table.concat(problems, "\n")
		local function has(fragment: string): boolean
			return string.find(joined, fragment, 1, true) ~= nil
		end
		expect(
			has("ShikenTsujo） の tsuiju の人物 KariSakuya はこのステージの付いてくる人物に無い")
		).toBe(true)
		expect(has("ShikenTanshuku） の tsuiju の人物 KariShion の状態 Mada は true か false でない")).toBe(
			true
		)
		expect(has("ShikenNagai） の tsuiju に人物が無い")).toBe(true)
		expect(#problems).toBe(3)
		expect(SenkyoSerifu.check()).toEqual({})
	end
)

test(
	"段の行の誤り（dan が無い・このステージに無い段）と、黙らせる人物を話者にした行を見つける（#159）",
	function()
		local original = SenkyoSerifu.definitions.Iga2Shin
		local broken = table.clone(original)
		table.insert(broken, entry({ id = "ShikenTsujo", kikkake = "Dankai", speaker = "KariRei" }))
		table.insert(broken, entry({ id = "ShikenTanshuku", kikkake = "Dankai", dan = "Nanika", speaker = "KariRei" }))
		table.insert(broken, entry({ id = "ShikenNagai", kikkake = "Kaishi", speaker = "KariSakuya" }))
		SenkyoSerifu.definitions.Iga2Shin = broken
		local problems = SenkyoSerifu.check()
		SenkyoSerifu.definitions.Iga2Shin = original
		local joined = table.concat(problems, "\n")
		local function has(fragment: string): boolean
			return string.find(joined, fragment, 1, true) ~= nil
		end
		expect(has("ShikenTsujo） に dan が無い")).toBe(true)
		expect(has("ShikenTanshuku） の段 Nanika はこのステージの段階の目標に無い")).toBe(true)
		expect(has("ShikenNagai） の話者 KariSakuya は、このステージで黙らせている")).toBe(true)
		expect(#problems).toBe(3)
		-- 黙らせていないステージ（見本。置いている間だけ）では、同じ話者でも誤りにしない。付いてくる人物のいないステージでは
		-- 令は話者にできない
		local mihon = table.clone(Stages.get("Test") :: Stages.Stage)
		mihon.id = "Mihon"
		mihon.npcs = { "KariSakuya" }
		(Stages.definitions :: any).Mihon = mihon;
		(SenkyoSerifu.definitions :: any).Mihon = {
			entry({ id = "ShikenNagai", kikkake = "Kaishi", speaker = "KariSakuya" }),
			entry({ id = "ShikenTsujo", kikkake = "Kaishi", speaker = "KariRei" }),
		}
		problems = SenkyoSerifu.check();
		(SenkyoSerifu.definitions :: any).Mihon = nil
		(Stages.definitions :: any).Mihon = nil
		expect(#problems).toBe(1)
		expect(
			string.find(problems[1], "ShikenTsujo） の話者 KariRei はこのステージに出ない", 1, true)
				~= nil
		).toBe(true)
		expect(SenkyoSerifu.check()).toEqual({})
	end
)

-- 伊賀2 の新しい配置の拠点の持ち主。開始時（Haichi.luau）から、ochita の拠点を味方軍が落とした後
local function shinKyotenGun(ochita: { string }?): { [string]: any }
	local result: { [string]: any } = {}
	for _, kyoten in (Haichi.get("Iga2Shin") :: Haichi.Haichi).kyoten do
		result[kyoten.id] = kyoten.gun
	end
	for _, id in ochita or {} do
		result[id] = "Mikatagun"
	end
	return result
end

-- 伊賀2 の新しい配置の付いてくる人物の状態。出撃の始まり（全員まだ）から、出来事 dekigoto を起きた順に通した後。
-- 出来事は、済んだ段（dan）か、拠点 kyoten の軍 gun による制圧。TsuijuService と同じく、きっかけ（Tsuiju.danDeTsuku・
-- seiatsuDeTsuku）に合ったら付いた状態にし、戻さない
type Dekigoto = { dan: string?, kyoten: string?, gun: string? }
local function shinTsuiju(dekigoto: { Dekigoto }?): { [string]: boolean }
	local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
	local result: { [string]: boolean } = {}
	for _, hito in teigi.tsuiju or {} do
		result[hito.id] = false
	end
	for _, each in dekigoto or {} do
		for _, hito in teigi.tsuiju or {} do
			local dan, kyoten = each.dan, each.kyoten
			local danDe = dan ~= nil and Tsuiju.danDeTsuku(hito, dan)
			local seiatsuDe = kyoten ~= nil and Tsuiju.seiatsuDeTsuku(hito, kyoten, each.gun or "")
			if danDe or seiatsuDe then
				result[hito.id] = true
			end
		end
	end
	return result
end

local function shinIds(henka: SenkyoSerifu.Henka, played: { [string]: boolean }?): { string }
	local ids = {}
	for _, e in SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga2Shin"), henka, played or {}, {}) do
		table.insert(ids, e.id)
	end
	return ids
end

test(
	"伊賀2 の新しい配置は、開始・襲来・三の砦・四の砦・救出・五の砦・七の砦・最後の門の順に、本人の台本の行を出す（#159）",
	function()
		-- 開始: ハヤテ 2 行 → 狐白の一言 → 咲耶「...」→ 2 秒の間 → 結 → 令 → ハヤテ（本人の台本 2026-11-23、改稿 2026-11-24）
		expect(shinIds({ kikkake = "Kaishi" })).toEqual({
			"Iga2ShinKaishi1",
			"Iga2ShinKaishi2",
			"Iga2ShinKaishi3",
			"Iga2ShinKaishi4",
			"Iga2ShinKaishiMa",
			"Iga2ShinKaishi5",
			"Iga2ShinKaishi6",
			"Iga2ShinKaishi7",
		})
		local washa = {}
		for _, e in SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga2Shin"), { kikkake = "Kaishi" }, {}, {}) do
			table.insert(washa, e.speaker)
		end
		expect(washa).toEqual({
			"Hayate",
			"Hayate",
			"KariKohaku",
			"KariSakuya",
			"Hayate",
			"KariYui",
			"KariRei",
			"Hayate",
		})
		expect(Serifu.maOf("Iga2ShinKaishiMa")).toBe(2)
		expect(Serifu.textOf("Iga2ShinKaishi3")).toBe("滅びの術の巻物...出しなさい...")
		expect(Serifu.textOf("Iga2ShinKaishi4")).toBe("...")
		expect(shinIds({
			kikkake = "Dankai",
			dan = "Shurai",
			kyotenGun = shinKyotenGun(),
			tsuiju = shinTsuiju({ { dan = "Shurai" } }),
		})).toEqual({
			"Iga2ShinShurai1",
			"Iga2ShinShurai2",
			"Iga2ShinShurai3",
		})
		local toride3: Henka = { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride3" }
		local toride4: Henka = { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride4" }
		expect(shinIds(toride3)).toEqual({ "Iga2ShinAnne1", "Iga2ShinAnne2" })
		expect(shinIds(toride4)).toEqual({ "Iga2ShinShion1", "Iga2ShinShion2" })
		-- どちらが先でも同じ行（もう一方を落としたかは見ない）。取り返されて落とし直しても 2 度は出ない
		expect(shinIds(toride4, { Iga2ShinAnne1 = true, Iga2ShinAnne2 = true })).toEqual({
			"Iga2ShinShion1",
			"Iga2ShinShion2",
		})
		expect(shinIds(toride3, { Iga2ShinAnne1 = true, Iga2ShinAnne2 = true })).toEqual({})
		-- 敵軍に取り返された・ほかの砦を落とした・では出ない
		expect(shinIds({ kikkake = "Seiatsu", gun = "Tekigun", kyoten = "Toride3" })).toEqual({})
		expect(shinIds({ kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride2" })).toEqual({})
		expect(shinIds({ kikkake = "Dankai", dan = "Kyushutsu" })).toEqual({ "Iga2ShinKyushutsu" })
		-- 五の砦: 紫苑 → 令 → 岩爺の無言の字幕 → 令（本人の依頼 2026-11-27。前はハヤテ）
		expect(shinIds({ kikkake = "Dankai", dan = "Goban" })).toEqual({
			"Iga2ShinGoban1",
			"Iga2ShinGoban2",
			"Iga2ShinGoban3",
			"Iga2ShinGoban4",
		})
		expect(Serifu.textOf("Iga2ShinGoban3")).toBe("...")
		expect(shinIds({ kikkake = "Dankai", dan = "GobanGekiha" })).toEqual({})
		expect(shinIds({ kikkake = "Dankai", dan = "Nanaban" })).toEqual({
			"Iga2ShinNanaban",
			"Iga2ShinNanaban2",
			"Iga2ShinNanaban3",
		})
		expect(shinIds({ kikkake = "Dankai", dan = "NanabanGekiha" })).toEqual({ "Iga2ShinMon4" })
		-- 終盤の延長（2026-11-27。仮の行）: 罠が閉じた時の味方の一言と岩爺の無言の字幕、アトザが門を開けた時の 2 行
		expect(shinIds({ kikkake = "Dankai", dan = "Wana" })).toEqual({
			"Iga2ShinWana1",
			"Iga2ShinWana2",
			"Iga2ShinWana3",
		})
		expect(Serifu.textOf("Iga2ShinWana3")).toBe("...")
		expect(shinIds({ kikkake = "Dankai", dan = "WanaGekiha" })).toEqual({
			"Iga2ShinAtoza1",
			"Iga2ShinAtoza2",
			"Iga2ShinAtoza3",
		})
		-- 最後の段はすぐ決着に入るので、表には置かない（締めは Ketchaku.luau の stageShime）
		expect(shinIds({ kikkake = "Dankai", dan = "Dasshutsu" })).toEqual({})
	end
)

test(
	"伊賀2 の新しい配置の襲来の段の結の一言は、そのときまだ付いていない人の砦だけを言う（#159）",
	function()
		local mikata3: Dekigoto = { kyoten = "Toride3", gun = "Mikatagun" }
		local mikata4: Dekigoto = { kyoten = "Toride4", gun = "Mikatagun" }
		local teki3: Dekigoto = { kyoten = "Toride3", gun = "Tekigun" }
		local teki4: Dekigoto = { kyoten = "Toride4", gun = "Tekigun" }
		-- 襲来の段が済むまでの出来事 mae の後に、段が済んだ変化で出る行。ochita は、そのとき味方軍が持っている砦
		local function shurai(mae: { Dekigoto }, ochita: { string }?): { string }
			local dekigoto = table.clone(mae)
			table.insert(dekigoto, { dan = "Shurai" })
			return shinIds({
				kikkake = "Dankai",
				dan = "Shurai",
				kyotenGun = shinKyotenGun(ochita),
				tsuiju = shinTsuiju(dekigoto),
			})
		end
		-- 出撃の始まりは 4 人ともまだ。襲来の段が済むと令と結が付き、餡音と紫苑はまだ
		-- アトザ（2026-11-27）は罠の将を 1 人倒した段まで付かない
		expect(shinTsuiju()).toEqual({
			KariRei = false,
			KariYui = false,
			KariAnne = false,
			KariShion = false,
			Atoza = false,
		})
		expect(shinTsuiju({ { dan = "Shurai" } })).toEqual({
			KariRei = true,
			KariYui = true,
			KariAnne = false,
			KariShion = false,
			Atoza = false,
		})
		expect(shinTsuiju({ { dan = "WanaGekiha" } }).Atoza).toBe(true)
		expect(shurai({})).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2", "Iga2ShinShurai3" })
		-- 先に四の砦を落とした（紫苑は付いた）: 餡音の三の砦だけ。先に三の砦を落とした: 紫苑の四の砦だけ
		expect(shurai({ mikata4 }, { "Toride4" })).toEqual({
			"Iga2ShinShurai1",
			"Iga2ShinShurai2",
			"Iga2ShinShurai3Anne",
		})
		expect(shurai({ mikata3 }, { "Toride3" })).toEqual({
			"Iga2ShinShurai1",
			"Iga2ShinShurai2",
			"Iga2ShinShurai3Shion",
		})
		-- 両方とも先に落とした: 結の行は出さず、令の 2 行だけ
		expect(shurai({ mikata3, mikata4 }, { "Toride3", "Toride4" })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2" })
		-- 落とす → 取り返される → 襲来の段が済む（PM判断 2026-11-20 11:45）。付いた人は付いたままなので、今の持ち主が
		-- 敵軍に戻っていても、その人の砦は言わない
		expect(shinTsuiju({ mikata3, teki3 }).KariAnne).toBe(true)
		expect(shinKyotenGun().Toride3).toBe("Tekigun")
		expect(shinKyotenGun().Toride4).toBe("Tekigun")
		expect(shurai({ mikata3, teki3 })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2", "Iga2ShinShurai3Shion" })
		expect(shurai({ mikata4, teki4 })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2", "Iga2ShinShurai3Anne" })
		expect(shurai({ mikata3, mikata4, teki3, teki4 })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2" })
		expect(shurai({ mikata3, teki3, mikata4 }, { "Toride4" })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2" })
		-- 敵軍の制圧では付かない。ほかの拠点の制圧でも付かない
		expect(shurai({ teki3, teki4 })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2", "Iga2ShinShurai3" })
		expect(
			shurai({ { kyoten = "Toride1", gun = "Mikatagun" }, { kyoten = "Toride2", gun = "Mikatagun" }, mikata4 })
		).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2", "Iga2ShinShurai3Anne" })
		-- 砦の今の持ち主は見ない（持ち主の表が無くても、味方軍になっていても同じ）
		expect(shinIds({ kikkake = "Dankai", dan = "Shurai", tsuiju = shinTsuiju({ { dan = "Shurai" } }) })).toEqual({
			"Iga2ShinShurai1",
			"Iga2ShinShurai2",
			"Iga2ShinShurai3",
		})
		expect(shurai({}, { "Toride3", "Toride4" })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2", "Iga2ShinShurai3" })
		-- 付いたかが分からなければ、行き先は言わない
		expect(shinIds({ kikkake = "Dankai", dan = "Shurai" })).toEqual({ "Iga2ShinShurai1", "Iga2ShinShurai2" })
		expect(shinIds({ kikkake = "Dankai", dan = "Shurai", kyotenGun = shinKyotenGun() })).toEqual({
			"Iga2ShinShurai1",
			"Iga2ShinShurai2",
		})
		expect(shinIds({ kikkake = "Dankai", dan = "Shurai", tsuiju = {} })).toEqual({
			"Iga2ShinShurai1",
			"Iga2ShinShurai2",
		})
		-- 3 本とも結の同じ表情の行で、文は砦の名前のところだけが違う
		local byId: { [string]: Entry } = {}
		for _, e in SenkyoSerifu.entriesOf("Iga2Shin") do
			byId[e.id] = e
		end
		for _, id in { "Iga2ShinShurai3", "Iga2ShinShurai3Anne", "Iga2ShinShurai3Shion" } do
			expect(byId[id].speaker).toBe("KariYui")
			expect(byId[id].hyojo).toBe("Ikari")
			expect(byId[id].kari).toBe(nil)
			expect(byId[id].dan).toBe("Shurai")
			expect(string.find(Serifu.textOf(id) :: string, "母様！", 1, true)).toBe(1)
		end
		-- 本人の改稿 2026-11-24（前は頭に「考えるのは後です、」があった）
		expect(Serifu.textOf("Iga2ShinShurai3")).toBe(
			"母様！ 餡音ちゃんが三の砦、紫苑が四の砦で囲まれてる！"
		)
		expect(Serifu.textOf("Iga2ShinShurai3Anne")).toBe(
			"母様！ 餡音ちゃんがまだ三の砦で囲まれてる！"
		)
		expect(Serifu.textOf("Iga2ShinShurai3Shion")).toBe("母様！ 紫苑がまだ四の砦で囲まれてる！")
		expect(Serifu.textOf("Iga2ShinShurai2")).toBe("結、巻物を持って！ 逃げるわよ！")
		expect(Serifu.textOf("Iga2ShinNanaban")).toBe("また あんたたち！？ 巻物はわたさない！")
		expect(Serifu.textOf("Iga2ShinMon4")).toBe("門が開いた！ 一番乗りはいただき〜！")
		-- 救出の段の拠点（Dankai.luau）の制圧で付く人物と、同じ 2 人を見ている。砦の今の持ち主（kyotenGun）は使わない
		local kyushutsu = Dankai.danOf("Iga2Shin", "Kyushutsu") :: Dankai.Dan
		local kyotenList = kyushutsu.joken.kyotenList :: { string }
		local hitobito = {}
		for _, hito in (Dankai.get("Iga2Shin") :: Dankai.Teigi).tsuiju or {} do
			if hito.seiatsu and table.find(kyotenList, hito.seiatsu) then
				table.insert(hitobito, hito.id)
			end
		end
		table.sort(hitobito)
		expect(hitobito).toEqual({ "KariAnne", "KariShion" })
		for _, id in { "Iga2ShinShurai3", "Iga2ShinShurai3Anne", "Iga2ShinShurai3Shion" } do
			local ids = {}
			for hitoId in byId[id].tsuiju :: { [string]: boolean } do
				table.insert(ids, hitoId)
			end
			table.sort(ids)
			expect(ids).toEqual(hitobito)
			expect(byId[id].kyotenGun).toBe(nil)
		end
		-- 文で名前を言う人が、まだ付いていない（false）人
		expect(byId.Iga2ShinShurai3.tsuiju).toEqual({ KariAnne = false, KariShion = false })
		expect(byId.Iga2ShinShurai3Anne.tsuiju).toEqual({ KariAnne = false, KariShion = true })
		expect(byId.Iga2ShinShurai3Shion.tsuiju).toEqual({ KariAnne = true, KariShion = false })
	end
)

test(
	"伊賀2 の新しい配置の行は、どれも本人の台本の行で、話者はハヤテと付いてくる 4 人。黙らせる 3 人は無言の字幕だけ。段と拠点は段階の目標と配置にある（#159）",
	function()
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local tsuiju: { [string]: Dankai.Tsuiju } = {}
		for _, hito in teigi.tsuiju or {} do
			tsuiju[hito.id] = hito
		end
		local kyoten: { [string]: boolean } = {}
		for _, each in haichi.kyoten do
			kyoten[each.id] = true
		end
		local entries = SenkyoSerifu.entriesOf("Iga2Shin")
		-- 台本の 22 行（脱出の締めは Ketchaku.luau）と、開始の 2 秒の間と、初めての出会いの 4 行（本人の依頼 2026-11-24）
		-- 終盤の延長（2026-11-27）の仮の 4 行（本人の原稿待ち。kari）を足して 31
		-- 本人の依頼 2026-11-27 で、五の砦と七の砦に 3 行、終盤の延長に 6 行（本人が承認した文）を足して 36
		expect(#entries).toBe(36)
		local KARI_GYO: { [string]: boolean } = {}
		local washa: { [string]: number } = {}
		local mugonGyo = {}
		local sesshoku: { string } = {}
		for _, e in entries do
			-- 本人の清書の行（2026-11-23）。仮の行ではなく、待ちが重なっても押し出さず早送りもしない
			-- （終盤の延長の 4 行だけは仮の行）
			expect(e.kari).toBe(if KARI_GYO[e.id] then true else nil)
			expect(Serifu.isMonogatari(e.id)).toBe(true)
			-- 話者はハヤテか付いてくる 4 人。黙らせる人物（咲耶・狐白・岩爺）は、台本の無言の字幕「...」か、台本が書いた
			-- 一言（開始の狐白と、初めて近づいたときの狐白。本人の改稿と依頼 2026-11-24）だけ
			if Stages.mugonKa("Iga2Shin", e.speaker) then
				expect(Serifu.mugonGaIeru(e.id)).toBe(true)
				if e.id == "Iga2ShinKaishi3" or e.id == "Iga2ShinKohakuSoguu" then
					expect(Serifu.isMugonJimaku(e.id)).toBe(false)
				else
					expect(Serifu.textOf(e.id)).toBe("...")
					expect(Serifu.isMugonJimaku(e.id)).toBe(true)
				end
				table.insert(mugonGyo, `{e.id}:{e.speaker}`)
			else
				expect(e.speaker == "Hayate" or tsuiju[e.speaker] ~= nil).toBe(true)
				expect(Serifu.isMugonJimaku(e.id)).toBe(false)
			end
			washa[e.speaker] = (washa[e.speaker] or 0) + 1
			if e.kikkake == "Dankai" then
				expect(Dankai.danOf("Iga2Shin", e.dan :: string) ~= nil).toBe(true)
				-- 最後の段の行は置かない
				expect(e.dan == teigi.dan[#teigi.dan].id).toBe(false)
			elseif e.kikkake == "Seiatsu" then
				expect(kyoten[e.kyoten :: string]).toBe(true)
			elseif e.kikkake == "Sesshoku" then
				-- 初めての接触の礼は、助ける前の本人が言う（助けた後は出さない）
				expect(tsuiju[e.hito :: string] ~= nil).toBe(true)
				expect(e.speaker).toBe(e.hito)
				expect(e.tsuiju).toEqual({ [e.hito :: string] = false })
				table.insert(sesshoku, e.hito :: string)
			elseif e.kikkake == "Soguu" then
				-- 初めての遭遇の一言は、最初の狐白だけ（後半の別の個体では出さない）
				expect(e.id).toBe("Iga2ShinKohakuSoguu")
				expect(e.jonin).toBe("KariKohaku")
				expect(e.speaker).toBe("KariKohaku")
				expect(Serifu.textOf(e.id)).toBe("邪魔。どいて。")
			else
				expect(e.kikkake).toBe("Kaishi")
			end
			for kyotenId in e.kyotenGun or {} do
				expect(kyoten[kyotenId]).toBe(true)
			end
			for hitoId in e.tsuiju or {} do
				expect(tsuiju[hitoId] ~= nil).toBe(true)
			end
			-- 本人の台本の文のまま（一番長いのは、襲来の段の結の行き先の 37 字）
			expect(Serifu.length(Serifu.textOf(e.id) :: string) <= 37).toBe(true)
		end
		expect(mugonGyo).toEqual({
			"Iga2ShinKaishi3:KariKohaku",
			"Iga2ShinKaishi4:KariSakuya",
			"Iga2ShinKohakuSoguu:KariKohaku",
			"Iga2ShinGoban3:KariGanzi",
			"Iga2ShinWana3:KariGanziGen1",
		})
		-- 初めての接触の礼は、令と結の組（結が言う）・餡音・紫苑の 3 本
		expect(sesshoku).toEqual({ "KariYui", "KariAnne", "KariShion" })
		-- 間の行は 1 本だけで、文は空
		local ma = {}
		for _, e in entries do
			if Serifu.maOf(e.id) then
				table.insert(ma, e.id)
				expect(Serifu.textOf(e.id)).toBe("")
			end
		end
		expect(ma).toEqual({ "Iga2ShinKaishiMa" })
		-- 4 人とも喋る
		for id in tsuiju do
			expect((washa[id] or 0) >= 2).toBe(true)
		end
		-- 砦を落として加わる人の最初の一言は、その砦で付いてくる本人
		for _, hito in teigi.tsuiju or {} do
			local seiatsu = hito.seiatsu
			if seiatsu then
				local ids = SenkyoSerifu.pick(
					entries,
					{ kikkake = "Seiatsu", gun = "Mikatagun", kyoten = seiatsu },
					{},
					{}
				)
				expect(ids[1].speaker).toBe(hito.id)
			end
		end
		-- 行の写しは配置図（docs/map/iga-2.md）にあり、文が同じ（間の行は ID だけ）
		local doc = testkit.readFile("docs/map/iga-2.md") :: string
		for _, e in entries do
			-- 仮の行（本人の原稿待ち。終盤の延長の 4 行）は、台本との照合から外す
			if e.kari then
				continue
			end
			expect(string.find(doc, `| \`{e.id}\` |`, 1, true) ~= nil).toBe(true)
			if not Serifu.maOf(e.id) then
				expect(string.find(doc, `| {Serifu.textOf(e.id) :: string} |`, 1, true) ~= nil).toBe(true)
			end
		end
	end
)

test("戦況の台詞の数値の範囲", function()
	local p = Config.SenkyoSerifu
	expect(p.SoguuKyori > 0 and p.SoguuKyori < Config.Jittaikaken.AppearRadius).toBe(true)
	expect(p.CheckInterval > 0).toBe(true)
	expect(p.SekkinRange > 0).toBe(true)
	expect(p.HanbunRate > 0 and p.HanbunRate < 1).toBe(true)
	expect(p.OshiMargin >= 1).toBe(true)
end)
