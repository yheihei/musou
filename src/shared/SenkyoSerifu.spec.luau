--!strict
local Characters = require("./Characters")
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
	KurikaeshiMachi = 45,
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
		-- 付いてくる人物の行（hito。#199 の苦戦の一言）は henka.hito と比べる。体力の決まりは上忍の行と同じ
		local hito = entry({ kikkake = "TairyokuHanbun", hito = "KariRei" })
		local function h(key: string, id: string, before: number, after: number): { [string]: any }
			return { kikkake = "TairyokuHanbun", [key] = id, before = before, after = after, max = 1000 }
		end
		expect(matches(hito, h("hito", "KariRei", 520, 480))).toBe(true)
		expect(matches(hito, h("hito", "KariRei", 500, 499))).toBe(true)
		expect(matches(hito, h("hito", "KariRei", 480, 400))).toBe(false)
		expect(matches(hito, h("hito", "KariRei", 600, 0))).toBe(false)
		expect(matches(hito, h("hito", "KariRei", 600, 550))).toBe(false)
		expect(matches(hito, h("hito", "KariYui", 520, 480))).toBe(false)
		-- 互いの変化には合わない（人物の行は上忍の変化に、上忍の行は人物の変化に。同じ ID でも）
		expect(matches(hito, h("jonin", "KariRei", 520, 480))).toBe(false)
		expect(matches(e, h("hito", "Hayate", 520, 480))).toBe(false)
		-- 両方を置いた行（check が誤りにする）は、どちらの変化にも合わない
		local ryoho = entry({ kikkake = "TairyokuHanbun", jonin = "KariRei", hito = "KariRei" })
		expect(matches(ryoho, h("hito", "KariRei", 520, 480))).toBe(false)
		expect(matches(ryoho, h("jonin", "KariRei", 520, 480))).toBe(false)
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
		-- 試験用ステージに段階の目標と付いてくる人物は無い（Dankai の行は伊賀2 の新しい配置の表にある。Sesshoku の行は
		-- #199 でどの表からも無くなり、仕組みだけ残る）
		-- 攻城兵器（Heiki。#252）は伊賀3 の表にだけある（試験用ステージに兵器は無い）
		if
			kikkake ~= "Tochaku"
			and kikkake ~= "Soguu"
			and kikkake ~= "Dankai"
			and kikkake ~= "Sesshoku"
			and kikkake ~= "Heiki"
		then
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
		-- 黙らせる人物を置いたステージは今は無い（#229 の PM判断 2026-12-01 で伊賀2 の新しい配置の咲耶・狐白を外した）ので、
		-- 仕組みを確かめる間だけ置く。置かなければ、咲耶を話者にした行は誤りにならない
		local stage = Stages.get("Iga2Shin") :: Stages.Stage
		expect(stage.mugon).toBe(nil)
		local okanai = SenkyoSerifu.check()
		stage.mugon = { "KariSakuya", "KariKohaku" }
		local problems = SenkyoSerifu.check()
		stage.mugon = nil
		SenkyoSerifu.definitions.Iga2Shin = original
		expect(#okanai).toBe(2)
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

test(
	"体力の行の誤り（jonin と hito を両方置いた・どちらも無い・付いてくる人物でない hito）を見つける（#199）",
	function()
		local original = SenkyoSerifu.definitions.Iga2Shin
		local broken = table.clone(original)
		table.insert(
			broken,
			entry({
				id = "ShikenTsujo",
				kikkake = "TairyokuHanbun",
				speaker = "KariRei",
				jonin = "KariKohaku",
				hito = "KariRei",
			})
		)
		table.insert(broken, entry({ id = "ShikenTanshuku", kikkake = "TairyokuHanbun", speaker = "KariRei" }))
		table.insert(
			broken,
			entry({ id = "ShikenNagai", kikkake = "TairyokuHanbun", speaker = "KariRei", hito = "KariSakuya" })
		)
		SenkyoSerifu.definitions.Iga2Shin = broken
		local problems = SenkyoSerifu.check()
		SenkyoSerifu.definitions.Iga2Shin = original
		local joined = table.concat(problems, "\n")
		local function has(fragment: string): boolean
			return string.find(joined, fragment, 1, true) ~= nil
		end
		expect(has("ShikenTsujo） に体力を見る人の条件（jonin か hito のどちらか 1 つ）が無い")).toBe(
			true
		)
		expect(
			has("ShikenTanshuku） に体力を見る人の条件（jonin か hito のどちらか 1 つ）が無い")
		).toBe(true)
		expect(has("ShikenNagai） の hito KariSakuya はこのステージの付いてくる人物に無い")).toBe(
			true
		)
		expect(#problems).toBe(3)
		-- 片方だけを置いた行（上忍の行は jonin、付いてくる人物の行は hito）は誤りにしない
		broken = table.clone(original)
		table.insert(
			broken,
			entry({ id = "ShikenTsujo", kikkake = "TairyokuHanbun", speaker = "KariRei", jonin = "KariKohaku" })
		)
		table.insert(
			broken,
			entry({ id = "ShikenTanshuku", kikkake = "TairyokuHanbun", speaker = "KariRei", hito = "KariRei" })
		)
		SenkyoSerifu.definitions.Iga2Shin = broken
		problems = SenkyoSerifu.check()
		SenkyoSerifu.definitions.Iga2Shin = original
		expect(problems).toEqual({})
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

-- 伊賀2 の新しい配置の行を選んで出す（SenkyoSerifuService と同じ pick → dasu。出した行を played に覚える）
local function shinDasu(henka: Henka, played: { [string]: boolean }): { string }
	local picked = SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga2Shin"), henka, played, {})
	local ids = {}
	for _, e in SenkyoSerifu.dasu(picked, played) do
		table.insert(ids, e.id)
	end
	return ids
end

-- 伊賀2 の新しい配置の付いてくる人物 hito の体力が、上限 1000 で before から after へ変わった（省くと、半分をまたいで下がる）
local function shinKusen(hito: string, tsuiju: { [string]: boolean }?, before: number?, after: number?): Henka
	return {
		kikkake = "TairyokuHanbun",
		hito = hito,
		before = before or 520,
		after = after or 480,
		max = 1000,
		tsuiju = tsuiju,
	}
end

-- 囲まれている 4 人（#199）の、苦戦の一言 kusen と、助けた後の一言 ato と、助けた出来事 tasuke（Dankai.luau の tsuiju の
-- 付くきっかけ。令は襲来の段、結は五の砦の撃破の段、紫苑は九の砦の制圧、餡音は十の砦の制圧）
local SHIN_KAKOMARE: { { hito: string, kusen: string, ato: string, tasuke: Dekigoto } } = {
	{ hito = "KariRei", kusen = "Iga2ShinKusenRei", ato = "Iga2ShinShurai2", tasuke = { dan = "Shurai" } },
	{ hito = "KariYui", kusen = "Iga2ShinKusenYui", ato = "Iga2ShinGobanGekiha", tasuke = { dan = "GobanGekiha" } },
	{
		hito = "KariShion",
		kusen = "Iga2ShinKusenShion",
		ato = "Iga2ShinKyushutsuShion",
		tasuke = { kyoten = "Toride9", gun = "Mikatagun" },
	},
	{
		hito = "KariAnne",
		kusen = "Iga2ShinKusenAnne",
		ato = "Iga2ShinKyushutsuAnne",
		tasuke = { kyoten = "Toride10", gun = "Mikatagun" },
	},
}

test(
	"伊賀2 の新しい配置の苦戦の一言は、助ける前に体力が半分を切った人物ごとに 1 回だけ出て、助けた後は出ない。最初の狐白の一言も 1 回だけ（#199）",
	function()
		-- 上忍の体力の変化（henka.jonin に ID）
		local function joninNo(id: string, tsuiju: { [string]: boolean }): Henka
			local henka = shinKusen(id, tsuiju)
			henka.jonin, henka.hito = id, nil
			return henka
		end
		-- 誰が先に半分を切っても、それぞれ 1 回ずつ。出るのは本人の行だけ（ほかの人物の変化では出ない）
		for _, jun in { { 1, 2, 3, 4 }, { 4, 3, 2, 1 } } do
			local played: { [string]: boolean } = {}
			local mada = shinTsuiju()
			for _, ban in jun do
				local each = SHIN_KAKOMARE[ban]
				-- 半分をまたがない変化と、0 への変化（倒れた）では出ない
				expect(shinDasu(shinKusen(each.hito, mada, 900, 600), played)).toEqual({})
				expect(shinDasu(shinKusen(each.hito, mada, 480, 400), played)).toEqual({})
				expect(shinDasu(shinKusen(each.hito, mada, 600, 0), played)).toEqual({})
				-- 上忍の変化（henka.jonin に同じ ID）では出ない
				expect(shinDasu(joninNo(each.hito, mada), played)).toEqual({})
				expect(shinDasu(shinKusen(each.hito, mada), played)).toEqual({ each.kusen })
				-- 持ち直してからもう一度切っても、2 回目は出ない
				expect(shinDasu(shinKusen(each.hito, mada), played)).toEqual({})
			end
		end
		for _, each in SHIN_KAKOMARE do
			-- 助けた後（付いた後）は出ない。半分を切る前に助ければ 1 度も出ない
			local tsuita = shinTsuiju({ each.tasuke })
			expect(tsuita[each.hito]).toBe(true)
			expect(shinIds(shinKusen(each.hito, tsuita))).toEqual({})
			-- 付いたかが分からなければ出ない
			expect(shinIds(shinKusen(each.hito))).toEqual({})
			expect(shinIds(shinKusen(each.hito, {}))).toEqual({})
			-- ほかの 3 人が先に助けられていても、まだの本人の一言は出る
			local hoka: { Dekigoto } = {}
			for _, other in SHIN_KAKOMARE do
				if other.hito ~= each.hito then
					table.insert(hoka, other.tasuke)
				end
			end
			expect(shinTsuiju(hoka)[each.hito]).toBe(false)
			expect(shinIds(shinKusen(each.hito, shinTsuiju(hoka)))).toEqual({ each.kusen })
		end
		-- アトザ（囲まれていない）と、敵の将の体力では出ない
		local mada = shinTsuiju()
		expect(shinIds(shinKusen("Atoza", mada))).toEqual({})
		for _, jonin in { "KariSakuya", "KariKohaku", "KariGanzi" } do
			expect(shinIds(joninNo(jonin, mada))).toEqual({})
		end
		-- 最初の狐白の一言は、近づいたときに 1 回だけ。後半の別の個体と、咲耶・岩爺では出ない（本人の依頼 2026-11-24）
		local played: { [string]: boolean } = {}
		expect(shinDasu({ kikkake = "Soguu", jonin = "KariKohaku", kyori = 30, tsuiju = mada }, played)).toEqual({
			"Iga2ShinKohakuSoguu",
		})
		expect(shinDasu({ kikkake = "Soguu", jonin = "KariKohaku", kyori = 10, tsuiju = mada }, played)).toEqual({})
		for _, jonin in { "KariKohakuAto", "KariSakuya", "KariGanzi" } do
			expect(shinIds({ kikkake = "Soguu", jonin = jonin, kyori = 10, tsuiju = mada })).toEqual({})
		end
		-- 初めての出会いの礼（Sesshoku）は #199 で外した。助ける前の人物に近づいても何も出ない
		for _, each in SHIN_KAKOMARE do
			expect(shinIds({ kikkake = "Sesshoku", hito = each.hito, kyori = 5, tsuiju = mada })).toEqual({})
		end
		-- 苦戦の文は、助けた後の一言と同じ文にしない
		for _, each in SHIN_KAKOMARE do
			expect(Serifu.textOf(each.kusen) ~= nil).toBe(true)
			for _, other in SHIN_KAKOMARE do
				expect(Serifu.textOf(each.kusen) ~= Serifu.textOf(other.ato)).toBe(true)
			end
		end
	end
)

test(
	"伊賀2 の新しい配置は、開始・襲来・五の砦・五の砦の撃破・七の砦・九の砦・十の砦・罠・罠の撃破の順に、表の全部の行を出す（#199）",
	function()
		-- 開始: ハヤテ → 狐白の一言 → ハヤテ（#199。前は 7 行と 2 秒の間）
		local washa = {}
		for _, e in SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga2Shin"), { kikkake = "Kaishi" }, {}, {}) do
			table.insert(washa, e.speaker)
		end
		expect(washa).toEqual({ "Hayate", "KariKohaku", "Hayate" })
		expect(Serifu.textOf("Iga2ShinKaishi3")).toBe("滅びの術の巻物...出しなさい...")
		-- 出来事を起きた順に通す。段と制圧は、付いてくる人物の状態を進めてから行を選ぶ（TsuijuService と同じ。shinTsuiju）
		local played: { [string]: boolean } = {}
		local dekigoto: { Dekigoto } = {}
		local deta: { string } = {}
		local function okiru(henka: Henka, kitai: { string })
			if henka.kikkake == "Dankai" then
				table.insert(dekigoto, { dan = henka.dan })
			elseif henka.kikkake == "Seiatsu" then
				table.insert(dekigoto, { kyoten = henka.kyoten, gun = henka.gun })
			end
			henka.tsuiju = shinTsuiju(dekigoto)
			local ids = shinDasu(henka, played)
			expect(ids).toEqual(kitai)
			table.move(ids, 1, #ids, #deta + 1, deta)
		end
		local function dan(id: string): Henka
			return { kikkake = "Dankai", dan = id }
		end
		local function seiatsu(gun: string, kyoten: string): Henka
			return { kikkake = "Seiatsu", gun = gun, kyoten = kyoten }
		end
		okiru({ kikkake = "Kaishi" }, { "Iga2ShinKaishi2", "Iga2ShinKaishi3", "Iga2ShinKaishi7" })
		okiru({ kikkake = "Soguu", jonin = "KariKohaku", kyori = 30 }, { "Iga2ShinKohakuSoguu" })
		-- 襲来: 味方拠点で囲まれた令の苦戦 → 咲耶と狐白を倒して令を助けた
		okiru(shinKusen("KariRei"), { "Iga2ShinKusenRei" })
		okiru(dan("Shurai"), { "Iga2ShinShurai2", "Iga2ShinShurai4" })
		-- 三の砦・四の砦の制圧と、四の砦を落とした段には行が無い（前は餡音と紫苑がいた。今は人がいない）
		okiru(seiatsu("Mikatagun", "Toride3"), {})
		okiru(seiatsu("Mikatagun", "Toride4"), {})
		okiru(dan("Yonban"), {})
		-- 五の砦: 令が父の様子に気づく 2 行 → 囲まれた結の苦戦 → 3 人を倒して結を助けた
		okiru(dan("Goban"), { "Iga2ShinGoban2", "Iga2ShinGoban4" })
		okiru(shinKusen("KariYui"), { "Iga2ShinKusenYui" })
		okiru(dan("GobanGekiha"), { "Iga2ShinGobanGekiha" })
		-- 七の砦: 3 人が同時に出たことをハヤテが言い（#231）、結が咲耶の様子に気づく。3 人を倒した段には行が無い
		okiru(dan("Nanaban"), { "Iga2ShinNanaban1", "Iga2ShinNanaban2" })
		okiru(dan("NanabanGekiha"), {})
		-- 九の砦の紫苑、十の砦の餡音: 苦戦 → 砦を落として助けた。両方を落とした段（救出）には行が無い
		okiru(shinKusen("KariShion"), { "Iga2ShinKusenShion" })
		okiru(seiatsu("Mikatagun", "Toride9"), { "Iga2ShinKyushutsuShion" })
		okiru(shinKusen("KariAnne"), { "Iga2ShinKusenAnne" })
		okiru(seiatsu("Mikatagun", "Toride10"), { "Iga2ShinKyushutsuAnne" })
		okiru(dan("Kyushutsu"), { "Iga2ShinKyushutsu" })
		-- 終盤の延長（2026-11-27）: 岩爺が 3 人出た時の令の一言と、すぐ駆けつけるアトザの 2 行（#202。前はアトザの 2 行が
		-- 罠の将を倒した後）。3 人を倒した段には行が無い
		okiru(dan("Wana"), { "Iga2ShinWana2", "Iga2ShinAtoza1", "Iga2ShinAtoza3" })
		okiru(dan("WanaGekiha"), {})
		-- 最後の段はすぐ決着に入るので、表には置かない（締めは Ketchaku.luau の stageShime）
		okiru(dan("Dasshutsu"), {})
		-- この順で出た行が、表の全部の行（表の並びのまま 21 本。早く助けた人の苦戦の一言の分だけ、1 回の遊びでは減る）。
		-- 繰り返し出す行（追手の将に近づいた時のハヤテの一言。#232）は物語の順に入らないので除く
		local zenbu = {}
		for _, e in SenkyoSerifu.entriesOf("Iga2Shin") do
			if not e.kurikaeshi then
				table.insert(zenbu, e.id)
			end
		end
		expect(deta).toEqual(zenbu)
		expect(#deta).toBe(21)
		-- 通した段は、段階の目標の段の全部（Dankai.luau の並びのまま）
		local tooshita, danJun = {}, {}
		for _, each in dekigoto do
			if each.dan then
				table.insert(tooshita, each.dan)
			end
		end
		for _, each in (Dankai.get("Iga2Shin") :: Dankai.Teigi).dan do
			table.insert(danJun, each.id)
		end
		expect(tooshita).toEqual(danJun)
	end
)

test(
	"伊賀2 の新しい配置の助けた後の一言は、令は襲来の段、結は五の砦の撃破の段、紫苑は九の砦の制圧、餡音は十の砦の制圧で、その行だけが出る（#199）",
	function()
		local mikata9: Dekigoto = { kyoten = "Toride9", gun = "Mikatagun" }
		local mikata10: Dekigoto = { kyoten = "Toride10", gun = "Mikatagun" }
		local teki9: Dekigoto = { kyoten = "Toride9", gun = "Tekigun" }
		local teki10: Dekigoto = { kyoten = "Toride10", gun = "Tekigun" }
		-- 出来事 dekigoto の後の、付いた人物（ID の順）
		local function tsuita(dekigoto: { Dekigoto }?): { string }
			local ids = {}
			for id, value in shinTsuiju(dekigoto) do
				if value then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			return ids
		end
		-- 出撃の始まりは 4 人ともまだ。1 人ずつ、自分のきっかけで付く。アトザ（2026-11-27）は岩爺 3 人が出る段（罠の段。#202）まで付かない
		expect(shinTsuiju()).toEqual({
			KariRei = false,
			KariYui = false,
			KariAnne = false,
			KariShion = false,
			Atoza = false,
		})
		expect(tsuita({ { dan = "Shurai" } })).toEqual({ "KariRei" })
		expect(tsuita({ { dan = "GobanGekiha" } })).toEqual({ "KariYui" })
		expect(tsuita({ mikata9 })).toEqual({ "KariShion" })
		expect(tsuita({ mikata10 })).toEqual({ "KariAnne" })
		expect(tsuita({ { dan = "Wana" } })).toEqual({ "Atoza" })
		for _, each in SHIN_KAKOMARE do
			expect(tsuita({ each.tasuke })).toEqual({ each.hito })
		end
		-- 人のいない段と砦（四の砦の段、三の砦・四の砦の制圧、九の砦と十の砦を両方落とした段）と、敵軍の制圧では付かない
		expect(tsuita({
			{ dan = "Yonban" },
			{ dan = "Goban" },
			{ dan = "Nanaban" },
			{ dan = "NanabanGekiha" },
			{ dan = "Kyushutsu" },
			{ dan = "WanaGekiha" },
			{ kyoten = "Toride3", gun = "Mikatagun" },
			{ kyoten = "Toride4", gun = "Mikatagun" },
			teki9,
			teki10,
		})).toEqual({})
		-- 落とす → 取り返される。付いた人は付いたまま（開始時の持ち主は敵軍）
		expect(shinKyotenGun().Toride9).toBe("Tekigun")
		expect(shinKyotenGun().Toride10).toBe("Tekigun")
		expect(tsuita({ mikata9, teki9, mikata10, teki10 })).toEqual({ "KariAnne", "KariShion" })
		-- 助けた出来事で出るのは、助けられた本人の 1 行。襲来の段だけ、令の一言の後に、次に四の砦を落とす理由をハヤテが
		-- 言う 1 行が続く（セリフの見直し 2026-11-28）
		for _, each in SHIN_KAKOMARE do
			local henka: Henka = if each.tasuke.dan
				then { kikkake = "Dankai", dan = each.tasuke.dan }
				else { kikkake = "Seiatsu", gun = each.tasuke.gun, kyoten = each.tasuke.kyoten }
			henka.tsuiju = shinTsuiju({ each.tasuke })
			expect(shinIds(henka)).toEqual(
				if each.tasuke.dan == "Shurai" then { each.ato, "Iga2ShinShurai4" } else { each.ato }
			)
		end
		local toride9: Henka = { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride9" }
		local toride10: Henka = { kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride10" }
		expect(shinIds(toride9)).toEqual({ "Iga2ShinKyushutsuShion" })
		expect(shinIds(toride10)).toEqual({ "Iga2ShinKyushutsuAnne" })
		-- 九の砦と十の砦はどちらが先でも同じ行（もう一方を落としたかは見ない）。取り返されて落とし直しても 2 度は出ない
		expect(shinIds(toride10, { Iga2ShinKyushutsuShion = true })).toEqual({ "Iga2ShinKyushutsuAnne" })
		expect(shinIds(toride9, { Iga2ShinKyushutsuAnne = true })).toEqual({ "Iga2ShinKyushutsuShion" })
		expect(shinIds(toride9, { Iga2ShinKyushutsuShion = true })).toEqual({})
		expect(shinIds(toride10, { Iga2ShinKyushutsuAnne = true })).toEqual({})
		-- 敵軍に取り返された・人のいない砦（三の砦・四の砦。前は餡音と紫苑がいた）を落とした・では出ない
		expect(shinIds({ kikkake = "Seiatsu", gun = "Tekigun", kyoten = "Toride9" })).toEqual({})
		expect(shinIds({ kikkake = "Seiatsu", gun = "Tekigun", kyoten = "Toride10" })).toEqual({})
		expect(shinIds({ kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride3" })).toEqual({})
		expect(shinIds({ kikkake = "Seiatsu", gun = "Mikatagun", kyoten = "Toride4" })).toEqual({})
		-- 付いたかと砦の今の持ち主は見ない（分からなくても、ほかの人が先に付いていても、砦が味方軍のものでも同じ行）
		expect(shinIds({ kikkake = "Dankai", dan = "Shurai" })).toEqual({ "Iga2ShinShurai2", "Iga2ShinShurai4" })
		expect(shinIds({ kikkake = "Dankai", dan = "GobanGekiha", tsuiju = {} })).toEqual({ "Iga2ShinGobanGekiha" })
		expect(shinIds({
			kikkake = "Dankai",
			dan = "Shurai",
			kyotenGun = shinKyotenGun({ "Toride9", "Toride10" }),
			tsuiju = shinTsuiju({ mikata9, mikata10, { dan = "GobanGekiha" }, { dan = "Shurai" } }),
		})).toEqual({ "Iga2ShinShurai2", "Iga2ShinShurai4" })
		-- 行は、助けられた本人が話者で、付くきっかけ（Dankai.luau の tsuiju の dan・seiatsu）と同じ段か拠点に置いてある
		local byId: { [string]: Entry } = {}
		for _, e in SenkyoSerifu.entriesOf("Iga2Shin") do
			byId[e.id] = e
		end
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		local hitoTeigi: { [string]: Dankai.Tsuiju } = {}
		for _, hito in teigi.tsuiju or {} do
			hitoTeigi[hito.id] = hito
		end
		for _, each in SHIN_KAKOMARE do
			local e, hito = byId[each.ato], hitoTeigi[each.hito]
			expect(e.speaker).toBe(each.hito)
			expect(e.kari).toBe(nil)
			expect(e.tsuiju).toBe(nil)
			expect(e.kyotenGun).toBe(nil)
			expect(hito.kakomare).toBe(true)
			expect(hito.dan).toBe(each.tasuke.dan)
			expect(hito.seiatsu).toBe(each.tasuke.kyoten)
			if hito.dan then
				expect(e.kikkake).toBe("Dankai")
				expect(e.dan).toBe(hito.dan)
			else
				expect(e.kikkake).toBe("Seiatsu")
				expect(e.gun).toBe("Mikatagun")
				expect(e.kyoten).toBe(hito.seiatsu)
			end
		end
		-- 令の一言は、結のいる五の砦を言う（本人が案として見た文。清書で替わることがある）
		expect(hitoTeigi.KariYui.kyoten).toBe("Toride5")
		expect(Serifu.textOf("Iga2ShinShurai2")).toBe(
			"結が巻物を持って五の砦へ逃げたの。お願い、あの子を！"
		)
		-- 救出の段の拠点（Dankai.luau）の制圧で付く人物が、制圧の一言の 2 人
		local kyushutsu = Dankai.danOf("Iga2Shin", "Kyushutsu") :: Dankai.Dan
		local kyotenList = kyushutsu.joken.kyotenList :: { string }
		local hitobito = {}
		for _, hito in teigi.tsuiju or {} do
			if hito.seiatsu and table.find(kyotenList, hito.seiatsu) then
				table.insert(hitobito, hito.id)
			end
		end
		table.sort(hitobito)
		expect(hitobito).toEqual({ "KariAnne", "KariShion" })
		local seiatsuWasha = {}
		for _, e in SenkyoSerifu.entriesOf("Iga2Shin") do
			if e.kikkake == "Seiatsu" then
				expect(table.find(kyotenList, e.kyoten :: string) ~= nil).toBe(true)
				table.insert(seiatsuWasha, e.speaker)
			end
		end
		table.sort(seiatsuWasha)
		expect(seiatsuWasha).toEqual(hitobito)
	end
)

test(
	"伊賀2 の新しい配置の行は、どれも物語の行で、話者はハヤテと付いてくる 4 人とアトザ。敵の 3 人（咲耶・狐白・岩爺）の行は台本が書いた狐白の一言だけ。段と拠点は段階の目標と配置にある（#159・#199）",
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
		-- 繰り返し出す行（追手の将に近づいた時のハヤテの一言。#232）は物語の行でないので、下の別のテストで確かめる
		local entries = {}
		for _, e in SenkyoSerifu.entriesOf("Iga2Shin") do
			if not e.kurikaeshi then
				table.insert(entries, e)
			end
		end
		expect(#SenkyoSerifu.entriesOf("Iga2Shin")).toBe(#entries + 1)
		-- #199 の本人の依頼（2026-11-27「セリフを最低限に絞る」）で 36 行から 18 行（開始 3、狐白の一言 1、苦戦 4、助けた後 4、
		-- 五の砦 2、七の砦 1、罠 1、アトザ 2。脱出の締めは Ketchaku.luau）
		-- セリフの見直し（2026-11-28）で 2 行を足した・戻した（四の砦を落とす理由、4 人がそろった区切り）
		-- #231（本人の依頼 2026-12-01）で、七の砦で 3 人が同時に出た時のハヤテの 1 行を足した
		expect(#entries).toBe(21)
		-- 開発の仮の文（本人の原稿待ち。台本との照合から外す）は、セリフの見直しで足した 1 行と、#231 のハヤテの 1 行
		local KARI_GYO: { [string]: boolean } = { Iga2ShinShurai4 = true, Iga2ShinNanaban1 = true }
		local TEKI_SANNIN: { [string]: boolean } = { KariSakuya = true, KariKohaku = true, KariGanzi = true }
		local washa: { [string]: number } = {}
		local mugonGyo = {}
		local kusen: { string } = {}
		for _, e in entries do
			-- 仮の行ではなく、待ちが重なっても押し出さず早送りもしない
			expect(e.kari).toBe(if KARI_GYO[e.id] then true else nil)
			expect(Serifu.isMonogatari(e.id)).toBe(true)
			-- 話者はハヤテか付いてくる人物（4 人とアトザ）。敵の 3 人（咲耶・狐白・岩爺）の行は、台本が書いた一言（開始の狐白と、
			-- 初めて近づいたときの狐白。本人の改稿と依頼 2026-11-24）だけ。倒れた時の台詞は TaihiSerifu の人物の組（#229）で、
			-- この表には置かない。3 人はもう黙らせていない（Stages.luau の mugon を外した）ので、人物で見分ける
			expect(Stages.mugonKa("Iga2Shin", e.speaker)).toBe(false)
			if TEKI_SANNIN[Characters.honninOf(e.speaker)] then
				expect(Serifu.mugonGaIeru(e.id)).toBe(true)
				table.insert(mugonGyo, `{e.id}:{e.speaker}`)
			else
				expect(e.speaker == "Hayate" or tsuiju[e.speaker] ~= nil).toBe(true)
			end
			-- 無言の字幕（「...」）と間の行は #199 で外した
			expect(Serifu.isMugonJimaku(e.id)).toBe(false)
			expect(Serifu.maOf(e.id)).toBe(nil)
			washa[e.speaker] = (washa[e.speaker] or 0) + 1
			if e.kikkake == "Dankai" then
				expect(Dankai.danOf("Iga2Shin", e.dan :: string) ~= nil).toBe(true)
				-- 最後の段の行は置かない
				expect(e.dan == teigi.dan[#teigi.dan].id).toBe(false)
			elseif e.kikkake == "Seiatsu" then
				expect(kyoten[e.kyoten :: string]).toBe(true)
			elseif e.kikkake == "TairyokuHanbun" then
				-- 苦戦の一言は、囲まれている本人が、助けられる前に言う（助けた後は出さない）。上忍の体力の行は無い
				expect(e.jonin).toBe(nil)
				expect(tsuiju[e.hito :: string].kakomare).toBe(true)
				expect(e.speaker).toBe(e.hito)
				expect(e.tsuiju).toEqual({ [e.hito :: string] = false })
				table.insert(kusen, e.hito :: string)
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
			-- 一番長いのは、開始のハヤテの 33 字（Iga2ShinKaishi2）
			expect(Serifu.length(Serifu.textOf(e.id) :: string) <= 33).toBe(true)
		end
		expect(mugonGyo).toEqual({
			"Iga2ShinKaishi3:KariKohaku",
			"Iga2ShinKohakuSoguu:KariKohaku",
		})
		-- 苦戦の一言は、囲まれている 4 人（Dankai.luau の tsuiju の kakomare）に 1 本ずつ。表の並びは助ける順
		expect(kusen).toEqual({ "KariRei", "KariYui", "KariShion", "KariAnne" })
		local kakomare = 0
		for _, hito in teigi.tsuiju or {} do
			if hito.kakomare then
				kakomare += 1
			end
		end
		expect(kakomare).toBe(#kusen)
		-- 付いてくる人物は、どの人も 2 行以上喋る（4 人は苦戦と助けた後、アトザは門を開けた時の 2 行）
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
		-- 行の写しは配置図（docs/map/iga-2.md）の表にあり、同じ行の文が同じ（間の行は ID だけ）。ID の後ろの印（★ は、
		-- #199 で本人が案として見た文）は見ない
		local doc = testkit.readFile("docs/map/iga-2.md") :: string
		local docGyo: { [string]: string } = {}
		for gyo in string.gmatch(doc, "[^\n]+") do
			local id = string.match(gyo, "^| `(%w+)` ")
			if id then
				docGyo[id] = gyo
			end
		end
		for _, e in entries do
			-- 仮の行（本人の原稿待ち）は、台本との照合から外す
			if e.kari then
				continue
			end
			local gyo = docGyo[e.id]
			expect(gyo ~= nil).toBe(true)
			if not Serifu.maOf(e.id) then
				expect(string.find(gyo, `| {Serifu.textOf(e.id) :: string} |`, 1, true) ~= nil).toBe(true)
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

test(
	"遭遇の行は、将（jonin）の代わりに強さの組（tsuyosa）でも合わせられる。組の行は、その組で出ている将の誰にでも合う（#232）",
	function()
		local kumi = entry({ kikkake = "Soguu", tsuyosa = "Oite" })
		expect(matches(kumi, { kikkake = "Soguu", jonin = "KariOite1", tsuyosa = "Oite", kyori = 40 })).toBe(true)
		expect(matches(kumi, { kikkake = "Soguu", jonin = "KariSakuya", tsuyosa = "Oite", kyori = 0 })).toBe(true)
		-- 遠い・距離が無い・組が違う・組の無い将（最初の出会いの咲耶）では合わない
		expect(matches(kumi, { kikkake = "Soguu", jonin = "KariOite1", tsuyosa = "Oite", kyori = 40.1 })).toBe(false)
		expect(matches(kumi, { kikkake = "Soguu", jonin = "KariOite1", tsuyosa = "Oite" })).toBe(false)
		expect(matches(kumi, { kikkake = "Soguu", jonin = "KariOite1", tsuyosa = "Hoka", kyori = 10 })).toBe(false)
		expect(matches(kumi, { kikkake = "Soguu", jonin = "KariSakuya", kyori = 10 })).toBe(false)
		-- 将の行は今までどおり将で合い、組だけの変化には合わない
		local sho = entry({ kikkake = "Soguu", jonin = "KariKohaku" })
		expect(matches(sho, { kikkake = "Soguu", jonin = "KariKohaku", tsuyosa = "Oite", kyori = 10 })).toBe(true)
		expect(matches(sho, { kikkake = "Soguu", tsuyosa = "Oite", kyori = 10 })).toBe(false)
	end
)

test(
	"伊賀2 の追手の将に近づくと、ハヤテが「追手にかまうな。逃げるぞ！」。繰り返し出す行で、出しても played に書かず、物語の行でない（#232）",
	function()
		local gyo: { Entry } = {}
		for _, e in SenkyoSerifu.entriesOf("Iga2Shin") do
			if e.kurikaeshi then
				table.insert(gyo, e)
			end
		end
		expect(#gyo).toBe(1)
		local e = gyo[1]
		expect(e.id).toBe("Iga2ShinOiteSoguu")
		expect(e.kikkake).toBe("Soguu")
		expect(e.tsuyosa).toBe("Oite")
		expect(e.jonin).toBe(nil)
		expect(e.speaker).toBe("Hayate")
		expect(e.hyojo).toBe("Ikari")
		expect(Serifu.textOf(e.id)).toBe("追手にかまうな。逃げるぞ！")
		expect(Serifu.isMonogatari(e.id)).toBe(false)
		expect(Stages.mugonKa("Iga2Shin", e.speaker)).toBe(false)
		-- 追手の組は、このステージの配置の部隊と、無限の追手の出し直しにある（Config の表の組）
		expect(Config.Stats.TsuyosaKumi.Oite ~= nil).toBe(true)
		expect(((Dankai.get("Iga2Shin") :: Dankai.Teigi).oiteMugen :: Dankai.OiteMugen).tsuyosa).toBe("Oite")
		-- 追手の組の将（一の砦の追手・無限の追手の名の無い将・出し直した回の咲耶）に近づくたびに選ばれる。played は変わらない
		local mada = shinTsuiju()
		local played: { [string]: boolean } = {}
		for _, jonin in { "KariOite1", "KariMugen2", "KariSakuya", "KariOite1" } do
			local henka: Henka = { kikkake = "Soguu", jonin = jonin, tsuyosa = "Oite", kyori = 30, tsuiju = mada }
			expect(shinDasu(henka, played)).toEqual({ "Iga2ShinOiteSoguu" })
		end
		expect(played).toEqual({})
		expect(SenkyoSerifu.hasPending(SenkyoSerifu.entriesOf("Iga2Shin"), "Soguu", played)).toBe(true)
		-- 追手として出し直した狐白に初めて近づいたら、狐白の初遭遇の一言（1 回だけ）が先で、ハヤテの行が後（表の順）
		local kohaku: Henka = { kikkake = "Soguu", jonin = "KariKohaku", tsuyosa = "Oite", kyori = 30, tsuiju = mada }
		expect(shinDasu(kohaku, played)).toEqual({ "Iga2ShinKohakuSoguu", "Iga2ShinOiteSoguu" })
		expect(shinDasu(kohaku, played)).toEqual({ "Iga2ShinOiteSoguu" })
		expect(played).toEqual({ Iga2ShinKohakuSoguu = true })
		-- 組の無い将（最初の出会いの咲耶・七の砦の咲耶と狐白・岩爺）と、遠い追手では出ない
		for _, jonin in { "KariSakuya", "KariSakuyaAto", "KariKohakuAto", "KariGanzi" } do
			expect(shinIds({ kikkake = "Soguu", jonin = jonin, kyori = 10, tsuiju = mada })).toEqual({})
		end
		expect(shinIds({ kikkake = "Soguu", jonin = "KariOite1", tsuyosa = "Oite", kyori = 41, tsuiju = mada })).toEqual({})
		-- #212 の狐白の一言（出撃の時。Dankai.luau の oiteMugen の serifu）は、発火の表に置かない別の行のまま
		for _, each in SenkyoSerifu.entriesOf("Iga2Shin") do
			expect(each.id == "Iga2ShinOiteMugen").toBe(false)
		end
		expect(Serifu.textOf("Iga2ShinOiteMugen")).toBe("逃げても無駄。兵はまだまだある。")
	end
)

test(
	"強さの組と繰り返しの行の誤り（相手が 2 つ・無い、遭遇でない行、ステージに無い組、物語の行）を見つける（#232）",
	function()
		local original = SenkyoSerifu.definitions.Iga2Shin
		local broken = table.clone(original)
		table.insert(broken, entry({ id = "ShikenTsujo", kikkake = "Soguu" }))
		table.insert(broken, entry({ id = "ShikenTanshuku", kikkake = "Soguu", jonin = "KariGanzi", tsuyosa = "Oite" }))
		table.insert(broken, entry({ id = "ShikenNagai", kikkake = "Kaishi", kurikaeshi = true }))
		table.insert(broken, entry({ id = "ShikenKumiInai", kikkake = "Soguu", tsuyosa = "Inai" }))
		table.insert(broken, entry({ id = "Iga2ShinKaishi7x", kikkake = "Soguu", tsuyosa = "Oite", kurikaeshi = true }))
		Serifu.definitions.Iga2ShinKaishi7x = "仮"
		Serifu.definitions.ShikenKumiInai = "仮"
		(Serifu.monogatariIds :: any).Iga2ShinKaishi7x = true
		SenkyoSerifu.definitions.Iga2Shin = broken
		local problems = SenkyoSerifu.check()
		SenkyoSerifu.definitions.Iga2Shin = original
		Serifu.definitions.Iga2ShinKaishi7x = nil
		Serifu.definitions.ShikenKumiInai = nil
		(Serifu.monogatariIds :: any).Iga2ShinKaishi7x = nil
		local joined = table.concat(problems, "\n")
		local function has(fragment: string): boolean
			return string.find(joined, fragment, 1, true) ~= nil
		end
		expect(has("ShikenTsujo） に近づく相手の条件（jonin か tsuyosa のどちらか 1 つ）が無い")).toBe(
			true
		)
		expect(
			has("ShikenTanshuku） に近づく相手の条件（jonin か tsuyosa のどちらか 1 つ）が無い")
		).toBe(true)
		expect(has("ShikenNagai） の tsuyosa と kurikaeshi は、遭遇（Soguu）の行にしか書けない")).toBe(
			true
		)
		expect(has("ShikenKumiInai） の強さの組 Inai で出る部隊が、このステージに無い")).toBe(
			true
		)
		expect(has("Iga2ShinKaishi7x） は繰り返し出す行なのに、物語の行")).toBe(true)
		expect(#problems).toBe(5)
		expect(SenkyoSerifu.check()).toEqual({})
	end
)

test(
	"伊賀3 の攻城兵器の行は、兵器と出来事ごとに戦線の将が言い、出し直して 2 回出ても 1 出撃 1 回（#252）",
	function()
		local entries = SenkyoSerifu.entriesOf("Iga3")
		local function ids(henka: SenkyoSerifu.Henka, played: { [string]: boolean }): { string }
			local result = {}
			for _, gyo in SenkyoSerifu.dasu(SenkyoSerifu.pick(entries, henka, played, {}), played) do
				table.insert(result, `{gyo.speaker}:{gyo.id}`)
			end
			return result
		end
		local played: { [string]: boolean } = {}
		expect(ids({ kikkake = "Heiki", heiki = "Shosha", dekigoto = "Deta" }, played)).toEqual({
			"Atoza:Iga3DetaShosha",
		})
		-- 壊されて出し直した 2 回目の Deta では言わない
		expect(ids({ kikkake = "Heiki", heiki = "Shosha", dekigoto = "Deta" }, played)).toEqual({})
		expect(ids({ kikkake = "Heiki", heiki = "Tosekiki", dekigoto = "Deta" }, played)).toEqual({
			"KariYui:Iga3DetaTosekiki",
		})
		expect(ids({ kikkake = "Heiki", heiki = "Hiyadai", dekigoto = "Hataraita" }, played)).toEqual({
			"Aun:Iga3HataraitaHiyadai",
		})
		-- 壊された時はどの兵器でもハヤテが 1 回
		expect(ids({ kikkake = "Heiki", heiki = "Hiyadai", dekigoto = "Kowasareta" }, played)).toEqual({
			"Hayate:Iga3Kowasareta",
		})
		expect(ids({ kikkake = "Heiki", heiki = "Shosha", dekigoto = "Kowasareta" }, played)).toEqual({})
		-- 段の行と開始の行も、出来事ごとに組で引ける
		expect(ids({ kikkake = "Kaishi" }, {})).toEqual({
			"Hayate:Iga3Kaishi1",
			"Atoza:Iga3Kaishi2",
			"KariRei:Iga3Kaishi3",
		})
		-- 三の丸の段が済むと奥曲輪の始めの行、奥曲輪の段が済むと援軍の門の行（#340）
		expect(ids({ kikkake = "Dankai", dan = "Sannomaru" }, {})).toEqual({ "Hayate:Iga3Okukuruwa" })
		expect(ids({ kikkake = "Dankai", dan = "Okukuruwa" }, {})).toEqual({ "KariYui:Iga3Ninomaru2" })
		-- 二の丸門は 6 段の衝車が働いて開く（#245）
		expect(ids({ kikkake = "Heiki", heiki = "Seiro", dekigoto = "Hataraita" }, {})).toEqual({
			"KariRei:Iga3Ninomaru1",
		})
		expect(ids({ kikkake = "Shutsugen", jonin = "KariGanziJo" }, {})).toEqual({
			"KariRei:Iga3GanziDeru1",
			"Hayate:Iga3GanziDeru2",
		})
	end
)
