--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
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
			-- 目標の文は符号で持ち（#392）、画面に出す時に今の言語の文に解く（日本語では台詞の表の文）
			expect(Mokuhyo.textOf(entry.id)).toBe(Serifu.fugoOf(entry.id))
			expect(Dankai.hyojiBunOf(Mokuhyo.textOf(entry.id) :: string)).toBe(Serifu.textOf(entry.id))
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

-- 評価し直した結果を「ID:結果:理由か足りない段階」の並びにする
local function kekkaOf(list: { Mokuhyo.Kekka }): { string }
	local result = {}
	for _, line in list do
		local ato = line.riyu or (if line.machi then table.concat(line.machi, "+") else "")
		table.insert(result, `{line.entry.id}:{line.kekka}:{ato}`)
	end
	return result
end

local function sutetaOf(list: { Mokuhyo.Suteta }): { string }
	local result = {}
	for _, line in list do
		table.insert(result, `{line.entry.id}:{line.mae}`)
	end
	return result
end

-- 目標によらず同じ条件で評価し直す
local function hyoka(state: Mokuhyo.State, fields: { [string]: any }?): { string }
	return kekkaOf(Mokuhyo.hyoka(state, Mokuhyo.entriesOf("Iga1"), function(_entry: Mokuhyo.Entry)
		return jokenOf(fields)
	end))
end

test(
	"先に済ませる段階は、アウンが開始、アトザが開始とアトザの到着（#184 の PM判断 2026-11-12）",
	function()
		expect(entryOf("Iga1", "MokuhyoAun").saki).toEqual({ "Kaishi" } :: { any })
		expect(entryOf("Iga1", "MokuhyoAtoza").saki).toEqual({ "Kaishi", "Tochaku" } :: { any })
		expect(Mokuhyo.dankaiOf("Kaishi")).toBe("Kaishi")
		expect(Mokuhyo.dankaiOf("Kaishi", "Aun")).toBe("Kaishi")
		expect(Mokuhyo.dankaiOf("Tochaku", "Atoza")).toBe("Tochaku:Atoza")
		local state = Mokuhyo.new()
		expect(Mokuhyo.tarinai(state, entryOf("Iga1", "MokuhyoAun"))).toEqual({ "Kaishi" })
		expect(Mokuhyo.tarinai(state, entryOf("Iga1", "MokuhyoAtoza"))).toEqual({ "Kaishi", "Tochaku:Atoza" })
		-- 表の誤り（自分のきっかけが無い・無い段階・重なり）
		local original = Mokuhyo.definitions.Iga1
		Mokuhyo.definitions.Iga1 = {
			{ id = "MokuhyoAun", jonin = "Aun", kikkake = "Kaishi", saki = { "Nai" :: any } },
			{ id = "MokuhyoAtoza", jonin = "Atoza", kikkake = "Tochaku", saki = { "Kaishi", "Tochaku", "Kaishi" } },
		}
		local joined = table.concat(Mokuhyo.check(), "\n")
		Mokuhyo.definitions.Iga1 = original
		expect(
			string.find(
				joined,
				"目標 MokuhyoAun の先に済ませる段階に、自分のきっかけが無い",
				1,
				true
			) ~= nil
		).toBe(true)
		expect(string.find(joined, "目標 MokuhyoAun の先に済ませる段階 Nai は無い", 1, true) ~= nil).toBe(
			true
		)
		expect(
			string.find(joined, "目標 MokuhyoAtoza の先に済ませる段階 Kaishi が重なっている", 1, true)
				~= nil
		).toBe(true)
		expect(Mokuhyo.check()).toEqual({})
	end
)

test(
	"通常の順（開始 → アトザの到着）では、開始の段階でアウン、到着の段階でアトザの目標を送る",
	function()
		local aun = entryOf("Iga1", "MokuhyoAun")
		local atoza = entryOf("Iga1", "MokuhyoAtoza")
		local state = Mokuhyo.new()
		expect(Mokuhyo.jotaiOf(state, aun)).toBe("Mada")
		expect(Mokuhyo.jotaiOf(state, atoza)).toBe("Mada")
		-- 段階が済む前に評価しても、何も送らない
		expect(hyoka(state)).toEqual({})
		Mokuhyo.sumasu(state, "Kaishi")
		-- アトザはまだ着いていない（きっかけがまだ）ので、いないとも待ちとも決めない
		expect(hyoka(state, { iru = true })).toEqual({ "MokuhyoAun:Okuru:" })
		expect(Mokuhyo.jotaiOf(state, aun)).toBe("Okutta")
		expect(Mokuhyo.jotaiOf(state, atoza)).toBe("Mada")
		expect(Mokuhyo.tarinai(state, atoza)).toEqual({ "Tochaku:Atoza" })
		Mokuhyo.sumasu(state, "Tochaku", "Atoza")
		expect(Mokuhyo.jotaiOf(state, atoza)).toBe("Sorotta")
		expect(hyoka(state, { taijo = { Aun = true } })).toEqual({ "MokuhyoAtoza:Okuru:" })
		expect(state.okutta).toEqual({ MokuhyoAun = true, MokuhyoAtoza = true })
		-- 同じ段階の知らせが重なっても、同じ出撃では送り直さない
		Mokuhyo.sumasu(state, "Kaishi")
		Mokuhyo.sumasu(state, "Tochaku", "Atoza")
		expect(hyoka(state)).toEqual({})
		-- 再出撃（新しい記録）では、段階も空に戻る
		local tsugi = Mokuhyo.new()
		expect(tsugi).toEqual({ okutta = {}, sunda = {}, haki = {}, tochaku = {}, tochakuJun = {}, teiji = {} })
		expect(hyoka(tsugi)).toEqual({})
	end
)

test(
	"開始の会話の途中でアウンが最終離脱してアトザが着いたら、アトザの目標は開始の段階が済むまで待たせる",
	function()
		local aun = entryOf("Iga1", "MokuhyoAun")
		local atoza = entryOf("Iga1", "MokuhyoAtoza")
		local state = Mokuhyo.new()
		-- アウンの最終離脱（開始の段階より前）。アウンの目標は破棄する
		expect(sutetaOf(Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo", { Aun = true }))).toEqual({
			"MokuhyoAun:Mada",
		})
		expect(state.haki).toEqual({ MokuhyoAun = "Taijo" } :: { [string]: any })
		-- アトザの到着の段階が先に済む。開始の段階が足りないので送らない
		Mokuhyo.sumasu(state, "Tochaku", "Atoza")
		expect(hyoka(state, { taijo = { Aun = true } })).toEqual({ "MokuhyoAtoza:Machi:Kaishi" })
		expect(Mokuhyo.jotaiOf(state, atoza)).toBe("Machi")
		expect(state.okutta).toEqual({})
		-- 開始の行を送り終えたら、待っていたアトザの目標だけを送る
		Mokuhyo.sumasu(state, "Kaishi")
		expect(hyoka(state, { taijo = { Aun = true } })).toEqual({ "MokuhyoAtoza:Okuru:" })
		expect(Mokuhyo.jotaiOf(state, aun)).toBe("Haki")
		expect(state.okutta).toEqual({ MokuhyoAtoza = true })
		expect(hyoka(state, { taijo = { Aun = true } })).toEqual({})
	end
)

test(
	"最終離脱の知らせが破棄より先に評価へ届いても、開始の段階でアウンを破棄してからアトザを表の順に送る",
	function()
		local state = Mokuhyo.new()
		Mokuhyo.sumasu(state, "Tochaku", "Atoza")
		Mokuhyo.sumasu(state, "Kaishi")
		expect(hyoka(state, { taijo = { Aun = true } })).toEqual({ "MokuhyoAun:Haki:Taijo", "MokuhyoAtoza:Okuru:" })
		expect(state.haki).toEqual({ MokuhyoAun = "Taijo" } :: { [string]: any })
		-- 破棄した目標は、最終離脱の集合が空で届いても送らない
		expect(hyoka(state)).toEqual({})
		expect({ Mokuhyo.okuru(state, entryOf("Iga1", "MokuhyoAun"), jokenOf()) }).toEqual({ false, "Haki" } :: { any })
	end
)

test("待っている間に決着したら破棄し、後で段階がそろっても送らない", function()
	local atoza = entryOf("Iga1", "MokuhyoAtoza")
	local state = Mokuhyo.new()
	Mokuhyo.sumasu(state, "Tochaku", "Atoza")
	expect(hyoka(state)).toEqual({ "MokuhyoAtoza:Machi:Kaishi" })
	-- 決着。待っていたアトザの目標と、きっかけがまだのアウンの目標を破棄する（破棄する前の様子を返す）
	expect(sutetaOf(Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Kecchaku"))).toEqual({
		"MokuhyoAun:Mada",
		"MokuhyoAtoza:Machi",
	})
	expect(state.haki).toEqual({ MokuhyoAun = "Kecchaku", MokuhyoAtoza = "Kecchaku" } :: { [string]: any })
	expect(Mokuhyo.jotaiOf(state, atoza)).toBe("Haki")
	Mokuhyo.sumasu(state, "Kaishi")
	expect(hyoka(state)).toEqual({})
	expect(state.okutta).toEqual({})
	-- 破棄は1回だけ数える。送った目標は決着でも破棄にしない
	expect(Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Kecchaku")).toEqual({})
	local okutta = Mokuhyo.new()
	Mokuhyo.sumasu(okutta, "Kaishi")
	expect(hyoka(okutta)).toEqual({ "MokuhyoAun:Okuru:" })
	expect(sutetaOf(Mokuhyo.suteru(okutta, Mokuhyo.entriesOf("Iga1"), "Kecchaku"))).toEqual({ "MokuhyoAtoza:Mada" })
	expect(Mokuhyo.jotaiOf(okutta, entryOf("Iga1", "MokuhyoAun"))).toBe("Okutta")
end)

test(
	"待っている間に対象が最終離脱したら破棄し、別の将の最終離脱では破棄しない",
	function()
		local state = Mokuhyo.new()
		Mokuhyo.sumasu(state, "Tochaku", "Atoza")
		expect(hyoka(state)).toEqual({ "MokuhyoAtoza:Machi:Kaishi" })
		-- カルマの最終離脱では何も破棄しない
		expect(Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo", { Karma = true })).toEqual({})
		expect(Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo")).toEqual({})
		-- アトザの最終離脱で、待っていたアトザの目標を破棄する
		expect(sutetaOf(Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo", { Atoza = true, Karma = true }))).toEqual({
			"MokuhyoAtoza:Machi",
		})
		Mokuhyo.sumasu(state, "Kaishi")
		expect(hyoka(state, { taijo = { Atoza = true, Karma = true } })).toEqual({ "MokuhyoAun:Okuru:" })
		expect(state.okutta).toEqual({ MokuhyoAun = true })
		-- 破棄の知らせが無くても、待っている目標は評価のときの最終離脱で破棄する
		local betsu = Mokuhyo.new()
		Mokuhyo.sumasu(betsu, "Tochaku", "Atoza")
		expect(hyoka(betsu, { taijo = { Atoza = true } })).toEqual({ "MokuhyoAtoza:Haki:Taijo" })
		Mokuhyo.sumasu(betsu, "Kaishi")
		expect(hyoka(betsu)).toEqual({ "MokuhyoAun:Okuru:" })
	end
)

test(
	"開始のイベントシーンをスキップしても台詞を出せなくても、段階は済んだことになり目標は詰まらない",
	function()
		-- 印は台詞を出せたかを問わない。開始の段階の印だけでアウンの目標を送る
		local state = Mokuhyo.new()
		Mokuhyo.sumasu(state, "Kaishi")
		expect(hyoka(state)).toEqual({ "MokuhyoAun:Okuru:" })
		Mokuhyo.sumasu(state, "Tochaku", "Atoza")
		expect(hyoka(state)).toEqual({ "MokuhyoAtoza:Okuru:" })
		-- 別の将の到着では、アトザの到着の段階は済まない
		local betsu = Mokuhyo.new()
		Mokuhyo.sumasu(betsu, "Kaishi")
		Mokuhyo.sumasu(betsu, "Tochaku", "Aun")
		Mokuhyo.sumasu(betsu, "Tochaku")
		expect(hyoka(betsu)).toEqual({ "MokuhyoAun:Okuru:" })
		expect(Mokuhyo.jotaiOf(betsu, entryOf("Iga1", "MokuhyoAtoza"))).toBe("Mada")
	end
)

test(
	"段階がそろっても、戦闘の外と対象のいない戦場では見送り、破棄にも送ったことにもしない",
	function()
		local state = Mokuhyo.new()
		Mokuhyo.sumasu(state, "Kaishi")
		expect(hyoka(state, { battle = false })).toEqual({ "MokuhyoAun:Miokuri:SentoGai" })
		expect(hyoka(state, { iru = false })).toEqual({ "MokuhyoAun:Miokuri:Inai" })
		expect(state.okutta).toEqual({})
		expect(state.haki).toEqual({})
		expect(Mokuhyo.jotaiOf(state, entryOf("Iga1", "MokuhyoAun"))).toBe("Sorotta")
		expect(hyoka(state)).toEqual({ "MokuhyoAun:Okuru:" })
	end
)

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
		-- 最終離脱と討ち取りの台詞のように前へ割り込まない（待っている台詞の後ろ）
		local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
		TaihiSerifu.ireru(queue, itemOf("ShikenTsujo"))
		TaihiSerifu.ireru(queue, itemOf("TaihiKarma1", "Karma"))
		TaihiSerifu.ireru(queue, itemOf("MokuhyoAun", "Aun"))
		expect(queueIds(queue)).toEqual({ "ShikenTsujo", "TaihiKarma1", "MokuhyoAun" })
		-- 後から届いた最終離脱は、待っている目標を追い越さない（#184 の PM判断 2026-11-12 17:48。前は一般の台詞の前へ入り、
		-- 目標と台本の行を追い越した）。目標は届いた順のまま
		TaihiSerifu.ireru(queue, itemOf("Iga1B12", "Aun"))
		expect(queueIds(queue)).toEqual({ "ShikenTsujo", "TaihiKarma1", "MokuhyoAun", "Iga1B12" })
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

-- ミニマップの丸い強調（対象の印に重ねる金の輪）は、戦場の光と同じ集合（hikariTaishoOf）から出し、対象の目標が済むまで
-- 出し続ける（本人の依頼 2026-12-01、#234。前は出してから 6 秒で消していた）。秒数を見る判断は無い

test(
	"丸い強調は、段階の目標のあるステージでは済んでいない対象の全部に出し、済んだ対象から消えて、次の段の対象に出る",
	function()
		-- 2 人の将の両方に出す
		local bun = "味方拠点の咲耶と狐白を撃破せよ！"
		expect(Mokuhyo.hikariTaishoOf(bun, Dankai.taishoOfText("KariSakuya,KariKohaku"), {}, {})).toEqual({
			"KariKohaku",
			"KariSakuya",
		})
		-- 片方を倒したら、その将の輪はその時に消え、残る片方だけ（指示を出し直さなくても、時間が経っても同じ）
		expect(Mokuhyo.hikariTaishoOf(bun, Dankai.taishoOfText("KariKohaku"), {}, {})).toEqual({ "KariKohaku" })
		-- 段が進んだら（文と対象が替わる）、前の段の対象の輪は消え、次の段の対象に出る（拠点でも同じ）
		local tsugi = "九の砦と十の砦を落とし、紫苑と餡音を救え！"
		expect(Mokuhyo.hikariTaishoOf(tsugi, Dankai.taishoOfText("Toride9,Toride10"), {}, {})).toEqual({
			"Toride10",
			"Toride9",
		})
		expect(Mokuhyo.hikariTaishoOf(tsugi, Dankai.taishoOfText("Toride10"), {}, {})).toEqual({ "Toride10" })
		-- 全部済んだ後（文が空）は、どこにも出さない
		expect(Mokuhyo.hikariTaishoOf("", Dankai.taishoOfText("Toride10"), {}, {})).toEqual({})
	end
)

test(
	"丸い強調は、段階の目標の無いステージでは出した目標の将に最終離脱まで出し、次の目標の将にも出る",
	function()
		-- 目標を出す前は出さない。「アウンを撃破せよ！」を出したらアウンに出し続ける
		expect(Mokuhyo.hikariTaishoOf(nil, {}, {}, {})).toEqual({})
		expect(Mokuhyo.hikariTaishoOf(nil, {}, { "Aun" }, {})).toEqual({ "Aun" })
		-- アウンが残っている間に「アトザを撃破せよ！」が出たら、済んでいない 2 人の両方に出す
		expect(Mokuhyo.hikariTaishoOf(nil, {}, { "Aun", "Atoza" }, {})).toEqual({ "Atoza", "Aun" })
		-- アウンが最終離脱したら、アウンの輪だけがその時に消える
		local owari = Mokuhyo.owariOf(Mokuhyo.owariText({ Aun = true }))
		expect(Mokuhyo.hikariTaishoOf(nil, {}, { "Aun", "Atoza" }, owari)).toEqual({ "Atoza" })
		-- 2 人とも最終離脱したら、どこにも出さない
		owari = Mokuhyo.owariOf(Mokuhyo.owariText({ Aun = true, Atoza = true }))
		expect(Mokuhyo.hikariTaishoOf(nil, {}, { "Aun", "Atoza" }, owari)).toEqual({})
	end
)

test(
	"丸い強調の輪は、印の大きさから広がりながら薄れるのを、秒数で終わらずにくり返す",
	function()
		local p = Config.Mokuhyo
		local hajime = Mokuhyo.maruJotaiOf(0)
		expect(hajime.bairitsu).toBeNear(p.MaruBairitsu[1], 1e-9)
		expect(hajime.koi).toBeNear(1, 1e-9)
		-- 1回の広がりの間、大きくなり続け、薄くなり続ける
		local mae = hajime
		for step = 1, 9 do
			local ima = Mokuhyo.maruJotaiOf(p.MaruShuki * step / 10)
			expect(ima.bairitsu > mae.bairitsu).toBe(true)
			expect(ima.koi < mae.koi).toBe(true)
			expect(ima.bairitsu <= p.MaruBairitsu[2]).toBe(true)
			expect(ima.koi >= 0 and ima.koi <= 1).toBe(true)
			mae = ima
		end
		-- 次の周期の頭で元の大きさに戻る
		local tsugi = Mokuhyo.maruJotaiOf(p.MaruShuki)
		expect(tsugi.bairitsu).toBeNear(p.MaruBairitsu[1], 1e-9)
		expect(tsugi.koi).toBeNear(1, 1e-9)
		-- 期限は無い（#234。前に消していた 6 秒の後も、10 秒・1 分・1 時間の後も、同じ周期で広がり続ける）
		for _, byo in { 6, 10, 60, 3600 } do
			for step = 0, 9 do
				local ima = Mokuhyo.maruJotaiOf(byo + p.MaruShuki * step / 10)
				local moto = Mokuhyo.maruJotaiOf((byo + p.MaruShuki * step / 10) % p.MaruShuki)
				expect(ima.bairitsu).toBeNear(moto.bairitsu, 1e-6)
				expect(ima.koi).toBeNear(moto.koi, 1e-6)
				expect(ima.bairitsu >= p.MaruBairitsu[1] and ima.bairitsu <= p.MaruBairitsu[2]).toBe(true)
				expect(ima.koi > 0 and ima.koi <= 1).toBe(true)
			end
		end
		-- 時計の値が負でも同じ周期の中の見え方を返す
		local mae0 = Mokuhyo.maruJotaiOf(-p.MaruShuki / 4)
		local ato0 = Mokuhyo.maruJotaiOf(p.MaruShuki * 3 / 4)
		expect(mae0.bairitsu).toBeNear(ato0.bairitsu, 1e-9)
		expect(mae0.koi).toBeNear(ato0.koi, 1e-9)
	end
)

test("目標の指示の値と効果音", function()
	local p = Config.Mokuhyo
	-- 出しておく秒数は持たない（対象の目標が済むまで出し続ける。#234）
	expect((p :: any).MaruTime).toBe(nil)
	expect(p.MaruShuki > 0).toBe(true)
	expect(#p.MaruBairitsu).toBe(2)
	expect(p.MaruBairitsu[1] >= 1 and p.MaruBairitsu[2] > p.MaruBairitsu[1]).toBe(true)
	expect(p.MaruFutosa >= 1).toBe(true)
	-- 効果音は登録表にあり、音量も置いてある
	expect(Sounds.get(Mokuhyo.OTO) ~= nil).toBe(true)
	expect(Config.Sound.Volume[Mokuhyo.OTO] ~= nil).toBe(true)
	expect(Mokuhyo.HYOJO).toBe("Tsujo")
end)

-- 戦場の光（#201 の本人の依頼 2026-11-27）

test(
	"戦場の光の対象は、段階の目標のあるステージでは今の段のまだ済んでいない全部で、済んだ対象は入らない",
	function()
		local bun = "三の砦と四の砦を制圧せよ！"
		expect(Mokuhyo.hikariTaishoOf(bun, Dankai.taishoOfText("Toride4,Toride3"), {}, {})).toEqual({
			"Toride3",
			"Toride4",
		})
		-- 三の砦を落とすと、サーバーが対象から外す（残りの四の砦だけ光る）
		expect(Mokuhyo.hikariTaishoOf(bun, Dankai.taishoOfText("Toride4"), {}, {})).toEqual({ "Toride4" })
		-- 将と脱出地点も同じ扱い（ID の種別は見ない）
		expect(Mokuhyo.hikariTaishoOf("狐白を撃破せよ！", Dankai.taishoOfText("Kohaku"), {}, {})).toEqual({
			"Kohaku",
		})
		expect(Mokuhyo.hikariTaishoOf("脱出せよ！", Dankai.taishoOfText("DasshutsuChi"), {}, {})).toEqual({
			"DasshutsuChi",
		})
		-- 段の対象が空（段の入れ替わりの間）なら何も光らせない。出した目標の対象と最終離脱は見ない
		expect(Mokuhyo.hikariTaishoOf(bun, {}, { "Aun" }, {})).toEqual({})
		expect(Mokuhyo.hikariTaishoOf(bun, Dankai.taishoOfText("Toride4"), { "Aun" }, { Toride4 = true })).toEqual({
			"Toride4",
		})
	end
)

test(
	"戦場の光の対象は、段階の目標の無いステージでは出した目標の対象のうち最終離脱していない将",
	function()
		-- 目標を出す前は何も光らせない
		expect(Mokuhyo.hikariTaishoOf("", {}, {}, {})).toEqual({})
		expect(Mokuhyo.hikariTaishoOf(nil, {}, {}, {})).toEqual({})
		-- 「アウンを撃破せよ！」を出したらアウン、続けて「アトザを撃破せよ！」を出したら 2 人（ID の順）
		expect(Mokuhyo.hikariTaishoOf("", {}, { "Aun" }, {})).toEqual({ "Aun" })
		expect(Mokuhyo.hikariTaishoOf(nil, {}, { "Aun", "Atoza" }, {})).toEqual({ "Atoza", "Aun" })
		-- 同じ目標を出し直しても重ねない
		expect(Mokuhyo.hikariTaishoOf("", {}, { "Aun", "Aun" }, {})).toEqual({ "Aun" })
		-- 最終離脱した将は、その時から光らせない
		local owari = Mokuhyo.owariOf(Mokuhyo.owariText({ Aun = true }))
		expect(Mokuhyo.hikariTaishoOf("", {}, { "Aun", "Atoza" }, owari)).toEqual({ "Atoza" })
		expect(Mokuhyo.hikariTaishoOf("", {}, { "Aun" }, owari)).toEqual({})
		-- 段の対象の Attribute が残っていても、今の段の文が空（全部済んだ後・段の無いステージ）なら使わない
		expect(Mokuhyo.hikariTaishoOf("", Dankai.taishoOfText("Toride4"), {}, {})).toEqual({})
		-- 伊賀1 の表の目標は、どれも対象の将を出す
		for _, entry in Mokuhyo.entriesOf("Iga1") do
			expect(Mokuhyo.hikariTaishoOf("", {}, { Mokuhyo.taishoOf(entry.id) :: string }, {})).toEqual({ entry.jonin })
		end
	end
)

test(
	"出した目標の対象は、戦闘と途中のイベントシーンの間だけ覚え、決着・リザルト・ロビーで忘れる",
	function()
		expect(Mokuhyo.hikariOboeruOf("Battle")).toBe(true)
		expect(Mokuhyo.hikariOboeruOf("EventScene")).toBe(true)
		expect(Mokuhyo.hikariOboeruOf("Ketchaku")).toBe(false)
		expect(Mokuhyo.hikariOboeruOf("Result")).toBe(false)
		expect(Mokuhyo.hikariOboeruOf("Lobby")).toBe(false)
		expect(Mokuhyo.hikariOboeruOf(nil)).toBe(false)
	end
)

test("将の光は、倒れて戦場にいない間は出さない", function()
	expect(Mokuhyo.hikariShoDasuOf(1200)).toBe(true)
	expect(Mokuhyo.hikariShoDasuOf(1)).toBe(true)
	expect(Mokuhyo.hikariShoDasuOf(0)).toBe(false)
	expect(Mokuhyo.hikariShoDasuOf(-5)).toBe(false)
	expect(Mokuhyo.hikariShoDasuOf(nil)).toBe(false)
	expect(Mokuhyo.hikariShoDasuOf("1200")).toBe(false)
end)

test(
	"戦場の光は、カメラか自分の体が近いと薄くなり、離れると元の濃さへ戻る",
	function()
		local p = Config.Mokuhyo.Hikari
		-- 近い間は一番薄い
		expect(Mokuhyo.hikariChikasaOf(0)).toBe(0)
		expect(Mokuhyo.hikariChikasaOf(p.ChikaKyori)).toBe(0)
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, 0)).toBe(p.ChikaToumei)
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, p.ChikaKyori)).toBe(p.ChikaToumei)
		-- 離れる間に、なめらかに元の濃さへ
		local naka = Mokuhyo.hikariToumeiOf(p.Toumei, p.ChikaKyori + p.ChikaHaba / 2)
		expect(naka < p.ChikaToumei and naka > p.Toumei).toBe(true)
		expect(Mokuhyo.hikariChikasaOf(p.ChikaKyori + p.ChikaHaba)).toBe(1)
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, p.ChikaKyori + p.ChikaHaba)).toBe(p.Toumei)
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, 5000)).toBe(p.Toumei)
		-- カメラも体も無い（距離が無限）・数でない距離は、遠い扱い
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, math.huge)).toBe(p.Toumei)
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, 0 / 0)).toBe(p.Toumei)
		-- 近いからといって、元より濃くはしない
		expect(Mokuhyo.hikariToumeiOf(0.95, 0) >= 0.95).toBe(true)
		expect(Mokuhyo.hikariToumeiOf(1, 0)).toBe(1)
	end
)

test(
	"薄くする距離を渡すとその距離で薄くし、渡さなければ戦場の目標の光の値のまま（#368）",
	function()
		local p = Config.Mokuhyo.Hikari
		for _, kyori in { 0, p.ChikaKyori, p.ChikaKyori + p.ChikaHaba / 3, p.ChikaKyori + p.ChikaHaba, 5000 } do
			expect(Mokuhyo.hikariChikasaOf(kyori, nil, nil)).toBe(Mokuhyo.hikariChikasaOf(kyori))
			expect(Mokuhyo.hikariToumeiOf(p.Toumei, kyori, p.ChikaKyori, p.ChikaHaba)).toBe(
				Mokuhyo.hikariToumeiOf(p.Toumei, kyori)
			)
		end
		-- 8 以内は見えない、8 から 4 離れる間に元の濃さへ
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, 8, 8, 4)).toBe(p.ChikaToumei)
		expect(Mokuhyo.hikariChikasaOf(10, 8, 4)).toBeNear(0.5, 1e-9)
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, 12, 8, 4)).toBe(p.Toumei)
		expect(Mokuhyo.hikariToumeiOf(p.Toumei, 0 / 0, 8, 4)).toBe(p.Toumei)
	end
)

test("拠点の地面の円は、決まった周期でゆっくり明滅し、近いと薄くなる", function()
	local p = Config.Mokuhyo.Hikari
	local toi = p.ChikaKyori + p.ChikaHaba + 100
	local function chikai(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end
	-- 周期の始めが濃く、半分で薄く、1 周で戻る
	expect(chikai(Mokuhyo.hikariEnToumeiOf(0, toi), p.EnToumei[1])).toBe(true)
	expect(chikai(Mokuhyo.hikariEnToumeiOf(p.MeimetsuShuki / 2, toi), p.EnToumei[2])).toBe(true)
	expect(chikai(Mokuhyo.hikariEnToumeiOf(p.MeimetsuShuki, toi), p.EnToumei[1])).toBe(true)
	expect(chikai(Mokuhyo.hikariEnToumeiOf(p.MeimetsuShuki * 7.5, toi), p.EnToumei[2])).toBe(true)
	-- 間は、濃い時と薄い時の間に収まる（1 コマで飛ばない）
	for i = 0, 40 do
		local t = Mokuhyo.hikariEnToumeiOf(p.MeimetsuShuki * i / 40, toi)
		expect(t >= p.EnToumei[1] - 1e-6 and t <= p.EnToumei[2] + 1e-6).toBe(true)
		local tsugi = Mokuhyo.hikariEnToumeiOf(p.MeimetsuShuki * (i + 1) / 40, toi)
		expect(math.abs(tsugi - t) < 0.05).toBe(true)
	end
	-- 近いと、明滅していても一番薄いまま
	expect(chikai(Mokuhyo.hikariEnToumeiOf(0, 0), p.ChikaToumei)).toBe(true)
	expect(chikai(Mokuhyo.hikariEnToumeiOf(p.MeimetsuShuki / 2, 0), p.ChikaToumei)).toBe(true)
end)

test("目標の文の秒数と、戦場の光の値", function()
	local m = Config.Mokuhyo
	-- 文は読める長さだけ出して消す（出しっぱなしにしない）
	expect(m.BunByo >= 3 and m.BunByo <= 10).toBe(true)
	local p = m.Hikari
	-- 将は動くので、位置を 0.1〜0.2 秒おきに調べ直す
	expect(p.Kankaku >= 0.1 and p.Kankaku <= 0.2).toBe(true)
	-- 拠点の柱は遠くから見える高さで、将の柱より高く太い（拠点と将を見分ける）
	expect(p.Takasa >= 100 and p.ShoTakasa >= 100).toBe(true)
	expect(p.Takasa > p.ShoTakasa and p.Futosa > p.ShoFutosa and p.ShoFutosa > 0).toBe(true)
	-- 将の柱は頭の上から始める（全高 5 の体の中心から、頭と名札を越える高さ）
	expect(p.ShoUe >= 5 and p.ShoKoshi > 0).toBe(true)
	-- 透明度は 0〜1 で、近い時は元より薄い
	expect(p.Toumei >= 0 and p.Toumei < p.ChikaToumei and p.ChikaToumei <= 1).toBe(true)
	expect(#p.EnToumei).toBe(2)
	expect(p.EnToumei[1] >= 0 and p.EnToumei[1] < p.EnToumei[2] and p.EnToumei[2] <= p.ChikaToumei).toBe(true)
	expect(p.Hakko >= 0 and p.Hakko <= 1).toBe(true)
	-- 明滅はゆっくり（1 秒より長い周期）
	expect(p.MeimetsuShuki >= 1).toBe(true)
	-- 円は通常拠点の内寸（80 × 80）に収まり、地面から少し浮かせる
	expect(p.EnHankei > 0 and p.EnHankei <= 40 and p.EnAtsumi > 0 and p.EnUki > 0).toBe(true)
	-- 近い時の距離（本人の依頼の目安 40 スタッド）と、戻す幅
	expect(p.ChikaKyori >= 20 and p.ChikaHaba > 0).toBe(true)
end)

-- 到着の台詞の順番待ち（#184 の PM判断 2026-11-12 の続き）

-- サーバーと同じ選び方で、将 jonin の到着の時の行を選ぶ（taijo は到着の時に最終離脱している将）
local function tochakuGyo(
	jonin: string,
	taijo: { [string]: boolean },
	played: { [string]: boolean }?
): { Mokuhyo.TochakuGyo }
	local dashita = played or {}
	local henka: SenkyoSerifu.Henka = { kikkake = "Tochaku", jonin = jonin, taijo = taijo }
	local picked = SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga1"), henka, dashita, {})
	local gyo: { Mokuhyo.TochakuGyo } = {}
	for _, entry in SenkyoSerifu.dasu(picked, dashita) do
		table.insert(gyo, {
			id = entry.id,
			speaker = entry.speaker,
			hyojo = entry.hyojo,
			zaisen = entry.zaisen,
			taijo = entry.taijo,
		})
	end
	return gyo
end

local function gyoIds(kiroku: { Mokuhyo.TochakuKiroku }): { string }
	local ids = {}
	for _, record in kiroku do
		for _, line in record.gyo do
			table.insert(ids, line.id)
		end
	end
	return ids
end

-- サーバー（MokuhyoService）と同じ順で進め、送ったもの（目標と到着の行の ID）を順に返す。taijo は今の最終離脱
local function susumeru(state: Mokuhyo.State, taijo: { [string]: boolean }): { string }
	local okutta = {}
	local function hyokaSuru()
		local kekka = Mokuhyo.hyoka(state, Mokuhyo.entriesOf("Iga1"), function()
			return { battle = true, iru = true, taijo = taijo }
		end)
		for _, line in kekka do
			if line.kekka == "Okuru" then
				table.insert(okutta, line.entry.id)
			end
		end
	end
	hyokaSuru()
	for _, record in Mokuhyo.nagasu(state) do
		for _, line in record.gyo do
			table.insert(okutta, line.id)
		end
		if record.shurui == "Tochaku" then
			Mokuhyo.sumasu(state, "Tochaku", record.jonin)
			hyokaSuru()
		end
	end
	return okutta
end

test("新しい記録には、到着の台詞の記録が無い", function()
	local state = Mokuhyo.new()
	expect(state.tochaku).toEqual({})
	expect(state.tochakuJun).toEqual({})
	expect(state.teiji).toEqual({})
	expect(Mokuhyo.tochakuTarinai(state)).toEqual({ "Kaishi" })
	expect(Mokuhyo.nagasu(state)).toEqual({})
	expect(Mokuhyo.tochakuSuteru(state, "Kecchaku")).toEqual({})
	expect(Mokuhyo.TOCHAKU_SAKI).toEqual({ "Kaishi" } :: { any })
end)

test(
	"開始の段階が済んだ後に着いたら、到着の行をすぐ送り、その後でアトザの目標を送る",
	function()
		local state = Mokuhyo.new()
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, {})).toEqual({ "MokuhyoAun" })
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", {}), {})).toBe(true)
		expect(state.tochaku.Atoza.jotai).toBe("Machi")
		expect(state.tochaku.Atoza.bunki).toEqual({ Aun = "Zaisen" } :: { [string]: any })
		expect(state.tochaku.Atoza.taijo).toEqual({})
		-- 行を送るまでは、Tochaku の段階は済んでいない
		expect(state.sunda["Tochaku:Atoza"]).toBe(nil)
		expect(susumeru(state, {})).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza" })
		expect(state.tochaku.Atoza.jotai).toBe("Okutta")
		expect(state.sunda["Tochaku:Atoza"]).toBe(true)
		-- 送った記録は2度返さない
		expect(Mokuhyo.nagasu(state)).toEqual({})
		expect(susumeru(state, {})).toEqual({})
	end
)

test(
	"開始の会話の途中で着いたら、到着の行と目標を開始の段階の後へまとめ、アウンの目標 → 到着の行 → アトザの目標の順に送る",
	function()
		local state = Mokuhyo.new()
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", {}), {})).toBe(true)
		-- 開始の段階がまだなので、行も目標も送らず、Tochaku の段階の印も付けない
		expect(susumeru(state, {})).toEqual({})
		expect(state.tochaku.Atoza.jotai).toBe("Machi")
		expect(state.sunda).toEqual({})
		expect(Mokuhyo.jotaiOf(state, entryOf("Iga1", "MokuhyoAtoza"))).toBe("Mada")
		Mokuhyo.sumasu(state, "Kaishi")
		expect(Mokuhyo.tochakuTarinai(state)).toEqual({})
		expect(susumeru(state, {})).toEqual({ "MokuhyoAun", "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza" })
		expect(susumeru(state, {})).toEqual({})
	end
)

test(
	"開始の会話の途中でアウンが最終離脱して着いたら、最終離脱の分岐を保存し、後で送るときに選び直さない",
	function()
		local state = Mokuhyo.new()
		local taijo = { Aun = true }
		-- アウンの最終離脱で、アウンの目標は破棄されている
		Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo", taijo)
		Mokuhyo.tochakuSuteru(state, "Taijo", taijo)
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", taijo), taijo)).toBe(true)
		expect(state.tochaku.Atoza.bunki).toEqual({ Aun = "Taijo" } :: { [string]: any })
		expect(state.tochaku.Atoza.taijo).toEqual({ "Aun" })
		expect(susumeru(state, taijo)).toEqual({})
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, taijo)).toEqual({ "Iga1B33", "Iga1B34", "Iga1B35", "MokuhyoAtoza" })
		expect(state.haki).toEqual({ MokuhyoAun = "Taijo" } :: { [string]: any })
	end
)

test(
	"在戦の分岐で着いた後、待っている間にアウンが最終離脱しても、到着の時の行のまま送る",
	function()
		local state = Mokuhyo.new()
		local taijo: { [string]: boolean } = {}
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", taijo), taijo)).toBe(true)
		-- 待っている間のアウンの最終離脱。着いた将（アトザ）ではないので、到着の行は破棄しない
		taijo.Aun = true
		Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo", taijo)
		expect(Mokuhyo.tochakuSuteru(state, "Taijo", taijo)).toEqual({})
		-- 保存した最終離脱の集合は、後からの変化に引きずられない
		expect(state.tochaku.Atoza.taijo).toEqual({})
		expect(state.tochaku.Atoza.bunki).toEqual({ Aun = "Zaisen" } :: { [string]: any })
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, taijo)).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza" })
	end
)

test(
	"同じ将の到着の知らせが重なっても（拠点の条件と最終離脱の同時成立）、最初の分岐のまま1度だけ送る",
	function()
		local state = Mokuhyo.new()
		local played: { [string]: boolean } = {}
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", {}, played), {})).toBe(true)
		-- 2回目は、最終離脱の分岐で届いても受け付けない
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", { Aun = true }, played), { Aun = true })).toBe(false)
		expect(state.tochakuJun).toEqual({ "Atoza" })
		expect(state.tochaku.Atoza.bunki).toEqual({ Aun = "Zaisen" } :: { [string]: any })
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, {})).toEqual({ "MokuhyoAun", "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza" })
		-- 送った後の重なりも受け付けない
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", {}), {})).toBe(false)
		expect(susumeru(state, {})).toEqual({})
	end
)

test(
	"待っている間に決着したら到着の行と目標を破棄し、後で開始の段階が済んでも送らない",
	function()
		local state = Mokuhyo.new()
		Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", {}), {})
		Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Kecchaku")
		expect(gyoIds(Mokuhyo.tochakuSuteru(state, "Kecchaku"))).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35" })
		expect(state.tochaku.Atoza.jotai).toBe("Haki")
		expect(state.tochaku.Atoza.riyu).toBe("Kecchaku")
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, {})).toEqual({})
		expect(state.sunda["Tochaku:Atoza"]).toBe(nil)
		-- 破棄は1度だけ数える
		expect(Mokuhyo.tochakuSuteru(state, "Kecchaku")).toEqual({})
		-- 送った後の決着では、送った記録を破棄にしない
		local okutta = Mokuhyo.new()
		Mokuhyo.sumasu(okutta, "Kaishi")
		Mokuhyo.tsuita(okutta, "Atoza", tochakuGyo("Atoza", {}), {})
		susumeru(okutta, {})
		expect(Mokuhyo.tochakuSuteru(okutta, "Kecchaku")).toEqual({})
		expect(okutta.tochaku.Atoza.jotai).toBe("Okutta")
		-- 再出撃（新しい記録）には、古い行も破棄も残らない
		expect(Mokuhyo.new().tochaku).toEqual({})
	end
)

test(
	"待っている間に着いた将が最終離脱したら、到着の行と討伐の指示を破棄する",
	function()
		local state = Mokuhyo.new()
		Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", {}), {})
		local taijo = { Atoza = true }
		Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo", taijo)
		expect(gyoIds(Mokuhyo.tochakuSuteru(state, "Taijo", taijo))).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35" })
		expect(state.tochaku.Atoza.riyu).toBe("Taijo")
		Mokuhyo.sumasu(state, "Kaishi")
		-- アウンの目標だけが出る
		expect(susumeru(state, taijo)).toEqual({ "MokuhyoAun" })
		expect(state.haki).toEqual({ MokuhyoAtoza = "Taijo" } :: { [string]: any })
		expect(state.sunda["Tochaku:Atoza"]).toBe(nil)
	end
)

test(
	"到着の行が1本も無くても（台詞を止めていた）、開始の段階の後に Tochaku の段階を通ってアトザの目標を送る",
	function()
		local state = Mokuhyo.new()
		expect(Mokuhyo.tsuita(state, "Atoza", {}, {})).toBe(true)
		expect(state.tochaku.Atoza.bunki).toEqual({})
		expect(susumeru(state, {})).toEqual({})
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, {})).toEqual({ "MokuhyoAun", "MokuhyoAtoza" })
		expect(state.tochaku.Atoza.jotai).toBe("Okutta")
	end
)

test("到着の行の文は、本人の確定原稿のまま", function()
	expect(Serifu.textOf("Iga1B31")).toBe("噂ひとつで兵を動かしおって…。無事でいろよ、アウン")
	expect(Serifu.textOf("Iga1B32")).toBe("引け、アウン！ 絵巻より、お前と兵の命だ！")
	expect(Serifu.textOf("Iga1B33")).toBe("アウンは深手か…。生きているなら、それでいい")
	expect(Serifu.textOf("Iga1B34")).toBe("伊賀の忍よ、弟の傷の分は返してもらうぞ")
	expect(Serifu.textOf("Iga1B35")).toBe(
		"風魔の首領アトザが今さら…。この戦、アトザの命ではなかったのか"
	)
	expect(Mokuhyo.bunkiOf(tochakuGyo("Atoza", {}))).toEqual({ Aun = "Zaisen" } :: { [string]: any })
	expect(Mokuhyo.bunkiOf(tochakuGyo("Atoza", { Aun = true }))).toEqual({ Aun = "Taijo" } :: { [string]: any })
end)

-- ここから下は、開始の会話の途中の最終離脱（#184 の PM判断 2026-11-12 17:48）。最終離脱の台詞（倒れた本人の言葉と、それを
-- 受ける行）を到着の台詞と同じ並びで待たせ、開始の段階の後に起きた順で送る

-- 上忍 jonin の最終離脱が確定した時にサーバーが選ぶ行（SenkyoSerifuService.yosuChanged と同じ。TaihiSerifu の本人の言葉と、
-- 発火の表の Saigo の行）
local function ridatsuGyo(jonin: string, played: { [string]: boolean }?): { Mokuhyo.TochakuGyo }
	local gyo: { Mokuhyo.TochakuGyo } = {}
	local line = TaihiSerifu.erabu(TaihiSerifu.new(), jonin, "Ikiteru", "Tettai", function()
		return 1
	end)
	if line then
		table.insert(gyo, { id = line.id, speaker = jonin, hyojo = line.hyojo })
	end
	local dashita = played or {}
	local henka: SenkyoSerifu.Henka = { kikkake = "Saigo", jonin = jonin }
	local picked = SenkyoSerifu.pick(SenkyoSerifu.nagareruOf("Iga1"), henka, dashita, {})
	for _, entry in SenkyoSerifu.dasu(picked, dashita) do
		table.insert(gyo, { id = entry.id, speaker = entry.speaker, hyojo = entry.hyojo })
	end
	return gyo
end

-- サーバー（SenkyoSerifuService.yosuChanged → MokuhyoService）と同じ順で、上忍 jonin の最終離脱を進める。taijo を書き換える
local function ridatsuSuru(
	state: Mokuhyo.State,
	jonin: string,
	taijo: { [string]: boolean },
	played: { [string]: boolean }?
)
	taijo[jonin] = true
	Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Taijo", taijo)
	Mokuhyo.tochakuSuteru(state, "Taijo", taijo)
	Mokuhyo.hanareta(state, jonin, ridatsuGyo(jonin, played))
end

-- クライアント（SerifuController）と同じ進み方で、S11 を出している間にまとめて届いた ids（送った順）を出した順に返す。
-- saki は先に順番待ちで待っていた台詞。目標は、対象が最終離脱していれば（owari）出さない
local function gamen(ids: { string }, owari: { [string]: boolean }, saki: { string }?): { string }
	local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
	local generation = TaihiSerifu.ireru(queue, itemOf("Iga1Start.S11")) :: number
	local deta = { (TaihiSerifu.tsugi(queue, generation, 0) :: Item).id }
	for _, id in saki or {} do
		TaihiSerifu.ireru(queue, itemOf(id))
	end
	for _, id in ids do
		local _, removed = TaihiSerifu.ireru(queue, itemOf(id, id))
		expect(removed).toBe(0)
	end
	while true do
		local item = TaihiSerifu.tsugi(queue, generation, 0)
		if not item then
			break
		end
		local taisho = Mokuhyo.taishoOf(item.id)
		if taisho == nil or Mokuhyo.dasuKa(taisho, owari) then
			table.insert(deta, item.id)
		end
	end
	return deta
end

test("アウンの最終離脱で選ぶ行は、本人の B12 とハヤテの B28", function()
	expect(gyoIds({ { gyo = ridatsuGyo("Aun") } :: any })).toEqual({ "Iga1B12", "Iga1B28" })
	expect(gyoIds({ { gyo = ridatsuGyo("Karma") } :: any })).toEqual({ "Iga1B13" })
	-- 行の無い上忍（首領のアトザ）は、記録を作らない
	local state = Mokuhyo.new()
	expect(Mokuhyo.hanareta(state, "Atoza", ridatsuGyo("Atoza"))).toBe(nil)
	expect(state.teiji).toEqual({})
end)

test(
	"開始の段階が済んだ後の最終離脱は、その場で送る（今までどおり本人の言葉 → 受ける行）",
	function()
		local state = Mokuhyo.new()
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, {})).toEqual({ "MokuhyoAun" })
		local taijo: { [string]: boolean } = {}
		ridatsuSuru(state, "Aun", taijo)
		expect(state.teiji[1].shurui).toBe("Ridatsu")
		expect(Mokuhyo.teijiNoNa(state.teiji[1])).toBe("Ridatsu:Aun")
		expect(susumeru(state, taijo)).toEqual({ "Iga1B12", "Iga1B28" })
		-- 送った記録は2度返さない
		expect(susumeru(state, taijo)).toEqual({})
	end
)

test(
	"開始の会話の途中で、拠点の陥落でアトザが着いてからアウンが最終離脱したら、在戦の到着の行 → アトザの目標 → 最終離脱の行の順に、開始の後で出す",
	function()
		local state = Mokuhyo.new()
		local taijo: { [string]: boolean } = {}
		local played: { [string]: boolean } = {}
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", taijo, played), taijo)).toBe(true)
		ridatsuSuru(state, "Aun", taijo, played)
		-- 開始の段階がまだなので、どれも送らない（提示だけを待たせる）
		expect(susumeru(state, taijo)).toEqual({})
		expect(state.teiji[1].jotai).toBe("Machi")
		expect(state.teiji[2].jotai).toBe("Machi")
		-- アウンの目標は、最終離脱で破棄されている。到着の行は着いた時の在戦の分岐のまま
		expect(state.haki).toEqual({ MokuhyoAun = "Taijo" } :: { [string]: any })
		Mokuhyo.sumasu(state, "Kaishi")
		local okutta = susumeru(state, taijo)
		expect(okutta).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza", "Iga1B12", "Iga1B28" })
		-- 画面も送った順（最終離脱の B12 が、待っている到着の行と目標を追い越さない）
		local deta = gamen(okutta, taijo)
		expect(deta).toEqual({
			"Iga1Start.S11",
			"Iga1B31",
			"Iga1B32",
			"Iga1B35",
			"MokuhyoAtoza",
			"Iga1B12",
			"Iga1B28",
		})
		expect(susumeru(state, taijo)).toEqual({})
	end
)

test(
	"開始の会話の途中で、アウンの最終離脱が原因でアトザが着いたら、最終離脱の行 → 深手の到着の行 → アトザの目標の順に、開始の後で出す",
	function()
		local state = Mokuhyo.new()
		local taijo: { [string]: boolean } = {}
		local played: { [string]: boolean } = {}
		ridatsuSuru(state, "Aun", taijo, played)
		-- 到着は離脱の後（TochakuService が次の順番へ送る）。着いた時の分岐は最終離脱
		expect(Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", taijo, played), taijo)).toBe(true)
		expect(susumeru(state, taijo)).toEqual({})
		Mokuhyo.sumasu(state, "Kaishi")
		local okutta = susumeru(state, taijo)
		expect(okutta).toEqual({ "Iga1B12", "Iga1B28", "Iga1B33", "Iga1B34", "Iga1B35", "MokuhyoAtoza" })
		local deta = gamen(okutta, taijo)
		expect(deta).toEqual({
			"Iga1Start.S11",
			"Iga1B12",
			"Iga1B28",
			"Iga1B33",
			"Iga1B34",
			"Iga1B35",
			"MokuhyoAtoza",
		})
	end
)

test(
	"拠点の陥落とアウンの最終離脱が同時に成立しても、到着は1度だけで、先に起きたほうの順と分岐のまま出す",
	function()
		-- 陥落が先（アトザは在戦の分岐で着き、続くアウンの最終離脱での2回目の到着は受け付けない）
		local saki = Mokuhyo.new()
		local taijo: { [string]: boolean } = {}
		local played: { [string]: boolean } = {}
		expect(Mokuhyo.tsuita(saki, "Atoza", tochakuGyo("Atoza", taijo, played), taijo)).toBe(true)
		ridatsuSuru(saki, "Aun", taijo, played)
		expect(Mokuhyo.tsuita(saki, "Atoza", tochakuGyo("Atoza", taijo, played), taijo)).toBe(false)
		Mokuhyo.sumasu(saki, "Kaishi")
		expect(susumeru(saki, taijo)).toEqual({
			"Iga1B31",
			"Iga1B32",
			"Iga1B35",
			"MokuhyoAtoza",
			"Iga1B12",
			"Iga1B28",
		})
		-- 最終離脱が先（同じ順番のうちに陥落が届いても、分岐は深手で、到着の行は離脱の行の後）
		local ato = Mokuhyo.new()
		local taijo2: { [string]: boolean } = {}
		local played2: { [string]: boolean } = {}
		ridatsuSuru(ato, "Aun", taijo2, played2)
		expect(Mokuhyo.tsuita(ato, "Atoza", tochakuGyo("Atoza", taijo2, played2), taijo2)).toBe(true)
		expect(Mokuhyo.tsuita(ato, "Atoza", tochakuGyo("Atoza", taijo2, played2), taijo2)).toBe(false)
		Mokuhyo.sumasu(ato, "Kaishi")
		local okutta = susumeru(ato, taijo2)
		expect(okutta).toEqual({ "Iga1B12", "Iga1B28", "Iga1B33", "Iga1B34", "Iga1B35", "MokuhyoAtoza" })
		-- どの行も1度だけ
		local kazu: { [string]: number } = {}
		for _, id in okutta do
			kazu[id] = (kazu[id] or 0) + 1
			expect(kazu[id]).toBe(1)
		end
	end
)

test(
	"待っている間に着いたアトザ本人が最終離脱したら、到着の行とアトザの目標だけを破棄し、先に待っていたアウンの最終離脱の行は残す",
	function()
		local state = Mokuhyo.new()
		local taijo: { [string]: boolean } = {}
		local played: { [string]: boolean } = {}
		ridatsuSuru(state, "Aun", taijo, played)
		Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", taijo, played), taijo)
		ridatsuSuru(state, "Atoza", taijo, played)
		expect(state.tochaku.Atoza.jotai).toBe("Haki")
		expect(state.tochaku.Atoza.riyu).toBe("Taijo")
		expect(state.teiji[1].jotai).toBe("Machi")
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, taijo)).toEqual({ "Iga1B12", "Iga1B28" })
		expect(state.haki).toEqual({ MokuhyoAun = "Taijo", MokuhyoAtoza = "Taijo" } :: { [string]: any })
		expect(state.sunda["Tochaku:Atoza"]).toBe(nil)
	end
)

test(
	"待っている間に決着したら、到着の行も最終離脱の行も目標も破棄し、後で開始の段階が済んでも送らない。再出撃には残らない",
	function()
		local state = Mokuhyo.new()
		local taijo: { [string]: boolean } = {}
		local played: { [string]: boolean } = {}
		Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", taijo, played), taijo)
		ridatsuSuru(state, "Aun", taijo, played)
		Mokuhyo.suteru(state, Mokuhyo.entriesOf("Iga1"), "Kecchaku")
		local suteta = Mokuhyo.tochakuSuteru(state, "Kecchaku")
		expect(gyoIds(suteta)).toEqual({ "Iga1B31", "Iga1B32", "Iga1B35", "Iga1B12", "Iga1B28" })
		for _, record in state.teiji do
			expect(record.jotai).toBe("Haki")
			expect(record.riyu).toBe("Kecchaku")
		end
		Mokuhyo.sumasu(state, "Kaishi")
		expect(susumeru(state, taijo)).toEqual({})
		expect(Mokuhyo.nagasu(state)).toEqual({})
		expect(Mokuhyo.new().teiji).toEqual({})
	end
)

test(
	"開始の後にまとめて送る行が順番待ちの上限 8 を超えても、台本の行と目標は 1 本も落ちず、送った順に出る",
	function()
		-- 開始の会話の途中で、アウンとカルマの出現（B25〜B27）と門前の接近（B41・B42）がその場で届いて待っている所へ、
		-- 開始の後の分（アウンの目標 → カルマの最終離脱 → アトザの到着と目標）がまとめて届く
		local state = Mokuhyo.new()
		local taijo: { [string]: boolean } = {}
		local played: { [string]: boolean } = {}
		ridatsuSuru(state, "Karma", taijo, played)
		Mokuhyo.tsuita(state, "Atoza", tochakuGyo("Atoza", taijo, played), taijo)
		Mokuhyo.sumasu(state, "Kaishi")
		local okutta = susumeru(state, taijo)
		expect(okutta).toEqual({ "MokuhyoAun", "Iga1B13", "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza" })
		local saki = { "Iga1B25", "Iga1B26", "Iga1B27", "Iga1B41", "Iga1B42" }
		expect(#saki + #okutta > Config.Serifu.BattleQueueMax).toBe(true)
		local deta = gamen(okutta, taijo, saki)
		local kitai = { "Iga1Start.S11" }
		for _, id in saki do
			table.insert(kitai, id)
		end
		for _, id in okutta do
			table.insert(kitai, id)
		end
		expect(deta).toEqual(kitai)
		-- 上限を超えている間に届いた一般の台詞は入れない（台本の行を押し出さない）
		local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
		for _, id in kitai do
			TaihiSerifu.ireru(queue, itemOf(id))
		end
		expect(#queue.items).toBe(#kitai)
		local _, removed = TaihiSerifu.ireru(queue, itemOf("ShikenTsujo"))
		expect(removed).toBe(1)
		expect(queueIds(queue)).toEqual(kitai)
	end
)

test(
	"光の柱は、遠いほど太くして画面の上の幅を保ち、近くでは元の太さのまま（上限まで）（#201）",
	function()
		local p = Config.Mokuhyo.Hikari
		-- 近くは元の太さ
		expect(Mokuhyo.hikariFutosaOf(p.Futosa, 0)).toBe(p.Futosa)
		expect(Mokuhyo.hikariFutosaOf(p.ShoFutosa, 10)).toBe(p.ShoFutosa)
		-- 離れると距離に比例（拠点も将も同じ太さになる）。ToiKara までは、遠くの倍率を掛けない
		expect(Mokuhyo.hikariFutosaOf(p.ShoFutosa, p.ToiKara)).toBeNear(p.ToiKara * p.EnkeiFutosa, 1e-9)
		expect(Mokuhyo.hikariFutosaOf(p.Futosa, 400)).toBe(Mokuhyo.hikariFutosaOf(p.ShoFutosa, 400))
		-- 細くはならず、上限を超えない。距離が数でなくても元の太さ
		for _, kyori in { 0, 50, 200, 1000, 5000 } do
			local futosa = Mokuhyo.hikariFutosaOf(p.ShoFutosa, kyori)
			expect(futosa >= p.ShoFutosa and futosa <= p.FutosaMax).toBe(true)
		end
		expect(Mokuhyo.hikariFutosaOf(p.Futosa, 0 / 0)).toBe(p.Futosa)
		expect(p.EnkeiFutosa > 0 and p.FutosaMax > p.Futosa).toBe(true)
	end
)

test(
	"遠くの柱だけを太く・高くし、近い時（午前の画の 110・170 スタッド）の太さと高さは変えない（#201）",
	function()
		local p = Config.Mokuhyo.Hikari
		-- 午前の画ではっきり見えた 170 スタッドより先から掛ける
		expect(p.ToiKara > 170 and p.ToiMade > p.ToiKara).toBe(true)
		expect(p.ToiFutosa > 1 and p.ToiTakasa > 1).toBe(true)
		-- ToiKara までは 1 倍、ToiMade から先は決めた倍率、その間は増えていく
		for _, kyori in { 0, 40, 110, 170, p.ToiKara } do
			expect(Mokuhyo.hikariToiOf(kyori, p.ToiTakasa)).toBe(1)
			expect(Mokuhyo.hikariTakasaOf(p.Takasa, kyori)).toBe(p.Takasa)
			expect(Mokuhyo.hikariTakasaOf(p.ShoTakasa, kyori)).toBe(p.ShoTakasa)
		end
		-- 午前の版（距離 × EnkeiFutosa。元の太さより細くしない）と同じ太さ
		expect(Mokuhyo.hikariFutosaOf(p.Futosa, 110)).toBe(p.Futosa)
		expect(Mokuhyo.hikariFutosaOf(p.ShoFutosa, 110)).toBeNear(math.max(110 * p.EnkeiFutosa, p.ShoFutosa), 1e-9)
		expect(Mokuhyo.hikariFutosaOf(p.Futosa, 170)).toBeNear(math.max(170 * p.EnkeiFutosa, p.Futosa), 1e-9)
		local naka = (p.ToiKara + p.ToiMade) / 2
		expect(Mokuhyo.hikariToiOf(naka, p.ToiTakasa)).toBeNear(1 + (p.ToiTakasa - 1) / 2, 1e-9)
		for _, kyori in { p.ToiMade, p.ToiMade + 500, 5000 } do
			expect(Mokuhyo.hikariToiOf(kyori, p.ToiTakasa)).toBeNear(p.ToiTakasa, 1e-9)
			expect(Mokuhyo.hikariTakasaOf(p.Takasa, kyori)).toBeNear(p.Takasa * p.ToiTakasa, 1e-9)
		end
		-- 伊賀2 の出撃直後の立ち位置（対象まで約 440 スタッド）。太さは午前の版（距離 × EnkeiFutosa）より太い（上限まで）
		local toi = Mokuhyo.hikariToiOf(440, p.ToiFutosa)
		expect(toi > 1).toBe(true)
		expect(Mokuhyo.hikariFutosaOf(p.ShoFutosa, 440)).toBeNear(
			math.clamp(440 * p.EnkeiFutosa * toi, p.ShoFutosa, p.FutosaMax),
			1e-9
		)
		expect(Mokuhyo.hikariFutosaOf(p.ShoFutosa, 440) > 440 * p.EnkeiFutosa).toBe(true)
		-- 距離が離れるほど細く・低くはならない。距離が数でなければ元のまま
		local maeFutosa, maeTakasa = 0, 0
		for kyori = 0, 1200, 20 do
			local futosa = Mokuhyo.hikariFutosaOf(p.ShoFutosa, kyori)
			local takasa = Mokuhyo.hikariTakasaOf(p.ShoTakasa, kyori)
			expect(futosa >= maeFutosa and takasa >= maeTakasa).toBe(true)
			maeFutosa, maeTakasa = futosa, takasa
		end
		expect(Mokuhyo.hikariToiOf(0 / 0, p.ToiTakasa)).toBe(1)
		expect(Mokuhyo.hikariTakasaOf(p.Takasa, 0 / 0)).toBe(p.Takasa)
	end
)

-- 対象の将がとどまっている拠点を、将が動かないまま ShoKyotenByo 秒たった後の時刻で調べる
local function shoKyotenAto(sho: { Mokuhyo.HikariSho }, kyoten: { Mokuhyo.HikariKyoten }): { string }
	local state = Mokuhyo.hikariShoKyotenNew()
	Mokuhyo.hikariShoKyotenOf(state, sho, kyoten, 100)
	return Mokuhyo.hikariShoKyotenOf(state, sho, kyoten, 100 + Config.Mokuhyo.Hikari.ShoKyotenByo)
end

test(
	"対象の将が拠点の範囲（交戦の間合いまで広げた中）にとどまっている間は、その拠点にも光を出す。同じ拠点に 2 人いても 1 つ（#201）",
	function()
		local hirosa = Config.Mokuhyo.Hikari.ShoKyotenHirosa
		-- 拠点を攻める部隊は、守備と交戦を始める間合いで止まる（上の限りは、下の場面の拠点の間が空く広さ）
		expect(hirosa >= Config.Kosen.StartDistance and hirosa < 90).toBe(true)
		local kyoten: { Mokuhyo.HikariKyoten } = {
			{ id = "Mikata", x = 0, z = -400, sizeX = 80, sizeZ = 80, yaw = 0 },
			{ id = "Toride4", x = 300, z = -400, sizeX = 80, sizeZ = 120, yaw = 90 },
		}
		local function sho(id: string, x: number, z: number): Mokuhyo.HikariSho
			return { id = id, x = x, z = z, todomaru = true }
		end
		-- 2 人とも拠点の中
		local futari = { sho("Sakuya", 10, -390), sho("Kohaku", -20, -410) }
		expect(shoKyotenAto(futari, kyoten)).toEqual({ "Mikata" })
		-- 1 人が拠点の外でも、残りの 1 人がいれば出す。2 人とも外なら出さない（将の柱だけ）
		expect(shoKyotenAto({ sho("Sakuya", 10, -390), sho("Kohaku", 150, -400) }, kyoten)).toEqual({ "Mikata" })
		expect(shoKyotenAto({ sho("Sakuya", 150, -400), sho("Kohaku", 0, 0) }, kyoten)).toEqual({})
		-- 別々の拠点にいれば両方（ID の順）
		expect(shoKyotenAto({ sho("Sakuya", 300, -400), sho("Kohaku", 0, -400) }, kyoten)).toEqual({
			"Mikata",
			"Toride4",
		})
		-- 範囲の縁から ShoKyotenHirosa 外まで（縁の上は中）。その外は出さない
		expect(shoKyotenAto({ sho("A", 0, -360 + hirosa / 2) }, kyoten)).toEqual({ "Mikata" })
		expect(shoKyotenAto({ sho("A", 40 + hirosa, -360 + hirosa) }, kyoten)).toEqual({ "Mikata" })
		expect(shoKyotenAto({ sho("A", 0, -360 + hirosa + 0.5) }, kyoten)).toEqual({})
		expect(shoKyotenAto({ sho("A", -40 - hirosa - 0.5, -400) }, kyoten)).toEqual({})
		-- 範囲の向き（Yaw 90 は、Size の Z が東西になる）
		expect(shoKyotenAto({ sho("A", 360 + hirosa, -400) }, kyoten)).toEqual({ "Toride4" })
		expect(shoKyotenAto({ sho("A", 300, -360 + hirosa) }, kyoten)).toEqual({ "Toride4" })
		expect(shoKyotenAto({ sho("A", 300, -360 + hirosa + 0.5) }, kyoten)).toEqual({})
		-- 対象の将がいない・拠点が無い
		expect(shoKyotenAto({}, kyoten)).toEqual({})
		expect(shoKyotenAto(futari, {})).toEqual({})
		-- 範囲が重なる所は、軍が読めなければ中心の近い拠点 1 つ。真ん中は ID の順（並びの順によらない）
		local kasanari: { Mokuhyo.HikariKyoten } = {
			{ id = "B", x = 60, z = 0, sizeX = 80, sizeZ = 80, yaw = 0 },
			{ id = "A", x = 0, z = 0, sizeX = 80, sizeZ = 80, yaw = 0 },
		}
		expect(shoKyotenAto({ sho("S", 25, 0) }, kasanari)).toEqual({ "A" })
		expect(shoKyotenAto({ sho("S", 35, 0) }, kasanari)).toEqual({ "B" })
		expect(shoKyotenAto({ sho("S", 30, 0) }, kasanari)).toEqual({ "A" })
	end
)

test(
	"伊賀2 の開幕の実測（2026-11-28 の Studio）: 味方拠点の縁の外で交戦し続ける咲耶と狐白で、味方拠点が光り、二の砦は光らない（#201）",
	function()
		local p = Config.Mokuhyo.Hikari
		local function kyotenOf(mikataGun: string?): { Mokuhyo.HikariKyoten }
			return {
				{ id = "Toride2", x = 0, z = -4270, sizeX = 90, sizeZ = 90, yaw = 0, gun = "Tekigun" },
				{ id = "MikataKyoten", x = 0, z = -4400, sizeX = 100, sizeZ = 100, yaw = 0, gun = mikataGun },
			}
		end
		local kyoten = kyotenOf("Mikatagun")
		local function futari(sakuyaZ: number, kohakuZ: number, todomaru: boolean): { Mokuhyo.HikariSho }
			return {
				{ id = "KariSakuya", x = 0, z = sakuyaZ, todomaru = todomaru, gun = "Tekigun" },
				{ id = "KariKohaku", x = 0, z = kohakuZ, todomaru = todomaru, gun = "Tekigun" },
			}
		end
		local state = Mokuhyo.hikariShoKyotenNew()
		-- 動き出す前（二の砦の中で待つ。最長で方針の判断の間隔）と、進軍の間（2 秒に z -4288、6 秒に止まる）は出さない
		for now = 0, Config.Hoshin.Interval - 0.25, 0.25 do
			expect(Mokuhyo.hikariShoKyotenOf(state, futari(-4270, -4270, true), kyoten, now)).toEqual({})
		end
		for now = 2, 5.75, 0.25 do
			local z = -4288 - (now - 2) / 4 * 43
			expect(Mokuhyo.hikariShoKyotenOf(state, futari(z, z, false), kyoten, now)).toEqual({})
		end
		-- 6 秒から、味方拠点の縁（z -4350）の 19 スタッド外・二の砦の縁（z -4315）の 16 スタッド外で、交戦のまま動かない。
		-- 二の砦の中心（61）のほうが味方拠点の中心（69）より近いが、攻めている味方拠点を選ぶ
		local tomaru = futari(-4331.4, -4331.0, true)
		for now = 6, 6 + p.ShoKyotenByo - 0.25, 0.25 do
			expect(Mokuhyo.hikariShoKyotenOf(state, tomaru, kyoten, now)).toEqual({})
		end
		for now = 6 + p.ShoKyotenByo, 20, 0.25 do
			expect(Mokuhyo.hikariShoKyotenOf(state, tomaru, kyoten, now)).toEqual({ "MikataKyoten" })
		end
		-- 1 人が倒れても、残りの 1 人がいる間は出す。2 人とも倒れたら消す
		expect(Mokuhyo.hikariShoKyotenOf(state, { tomaru[2] }, kyoten, 21)).toEqual({ "MikataKyoten" })
		expect(Mokuhyo.hikariShoKyotenOf(state, {}, kyoten, 22)).toEqual({})
		-- 自軍の拠点の中にいる将は、自軍の拠点（二の砦の守りについた敵軍の将）
		expect(shoKyotenAto(futari(-4270, -4250, true), kyoten)).toEqual({ "Toride2" })
		-- 同じ場所に立つ味方軍の将は、攻めている二の砦。軍が読めなければ中心の近い二の砦
		local mikata: { Mokuhyo.HikariSho } = { { id = "Rei", x = 0, z = -4331.4, todomaru = true, gun = "Mikatagun" } }
		expect(shoKyotenAto(mikata, kyoten)).toEqual({ "Toride2" })
		expect(shoKyotenAto({ { id = "Rei", x = 0, z = -4331.4, todomaru = true } }, kyoten)).toEqual({ "Toride2" })
		expect(shoKyotenAto(tomaru, kyotenOf(nil))).toEqual({ "Toride2" })
		-- 味方拠点が落ちて敵軍の拠点になったら、中心の近い二の砦を選び直す。とどまる秒がたつまでは味方拠点を出し続け、
		-- たったら二の砦だけにする（2 つ光らせたままにしない）
		local ochita = Mokuhyo.hikariShoKyotenNew()
		Mokuhyo.hikariShoKyotenOf(ochita, tomaru, kyoten, 0)
		expect(Mokuhyo.hikariShoKyotenOf(ochita, tomaru, kyoten, p.ShoKyotenByo)).toEqual({ "MikataKyoten" })
		local teki = kyotenOf("Tekigun")
		expect(Mokuhyo.hikariShoKyotenOf(ochita, tomaru, teki, 10)).toEqual({ "MikataKyoten" })
		expect(Mokuhyo.hikariShoKyotenOf(ochita, tomaru, teki, 10 + p.ShoKyotenByo - 0.1)).toEqual({ "MikataKyoten" })
		expect(Mokuhyo.hikariShoKyotenOf(ochita, tomaru, teki, 10 + p.ShoKyotenByo)).toEqual({ "Toride2" })
	end
)

test(
	"拠点の光は、将が進軍の途中でなく決まった秒数とどまってから出し、通り抜ける拠点と動き出す前の拠点は光らせない（#201）",
	function()
		local p = Config.Mokuhyo.Hikari
		-- 出撃の直後、方針の最初の判断（Hoshin 節の Interval 秒おき）までは始まりの拠点で待っている
		expect(p.ShoKyotenByo > Config.Hoshin.Interval).toBe(true)
		expect(p.ShoKyotenYoyu > 0).toBe(true)
		expect(Mokuhyo.hikariShoTodomaruOf("Shingun")).toBe(false)
		for _, jotai in { "Kosen", "Taiki" } do
			expect(Mokuhyo.hikariShoTodomaruOf(jotai)).toBe(true)
		end
		-- 部隊を失った将
		expect(Mokuhyo.hikariShoTodomaruOf(nil)).toBe(true)
		-- 二の砦 (0, 230) から味方拠点 (0, 100) へ、部隊の速さで進んで攻める将
		local kyoten: { Mokuhyo.HikariKyoten } = {
			{ id = "Toride2", x = 0, z = 230, sizeX = 80, sizeZ = 80, yaw = 0 },
			{ id = "MikataKyoten", x = 0, z = 100, sizeX = 80, sizeZ = 80, yaw = 0 },
		}
		local state = Mokuhyo.hikariShoKyotenNew()
		local function miru(now: number, x: number, z: number, todomaru: boolean): { string }
			local sho: { Mokuhyo.HikariSho } = { { id = "KariSakuya", x = x, z = z, todomaru = todomaru } }
			return Mokuhyo.hikariShoKyotenOf(state, sho, kyoten, now)
		end
		-- 動き出す前は二の砦にいるが、光らせない
		for now = 0, Config.Hoshin.Interval, 0.25 do
			expect(miru(now, 0, 230, true)).toEqual({})
		end
		-- 進軍の間（二の砦の中 → 道 → 味方拠点の中）は、どこも光らせない
		local now = Config.Hoshin.Interval
		local z = 230
		while z > 130 do
			now += 0.25
			z -= Config.Butai.Speed * 0.25
			expect(miru(now, 0, z, false)).toEqual({})
		end
		-- 味方拠点の守備と交戦して止まった。ShoKyotenByo 秒たつまでは出さず、たったら出す
		local tomatta = now
		expect(miru(tomatta, 0, z, true)).toEqual({})
		expect(miru(tomatta + p.ShoKyotenByo - 0.1, 0, z, true)).toEqual({})
		expect(miru(tomatta + p.ShoKyotenByo, 0, z, true)).toEqual({ "MikataKyoten" })
		-- 出した後は、中で動き出しても消さない。広げた範囲のさらに ShoKyotenYoyu の外へ出たら消す
		local fuchi = 40 + p.ShoKyotenHirosa
		expect(miru(tomatta + 10, 0, 120, false)).toEqual({ "MikataKyoten" })
		expect(miru(tomatta + 11, fuchi + p.ShoKyotenYoyu, 100, false)).toEqual({ "MikataKyoten" })
		expect(miru(tomatta + 12, fuchi + p.ShoKyotenYoyu + 0.5, 100, false)).toEqual({})
		-- 広げた範囲のすぐ外で止まっても、出し直さない。中へ戻ってとどまったら、また秒を数えて出す
		expect(miru(tomatta + 20, fuchi + p.ShoKyotenYoyu / 2, 100, true)).toEqual({})
		expect(miru(tomatta + 20 + p.ShoKyotenByo, fuchi + p.ShoKyotenYoyu / 2, 100, true)).toEqual({})
		expect(miru(tomatta + 30, 0, 120, true)).toEqual({})
		expect(miru(tomatta + 30 + p.ShoKyotenByo, 0, 120, true)).toEqual({ "MikataKyoten" })
		-- 将が戦場からいなくなったら（倒れた・対象から外れた）消す
		expect(Mokuhyo.hikariShoKyotenOf(state, {}, kyoten, tomatta + 40)).toEqual({})
		-- とどまっている途中で別の拠点へ移ったら、秒を数え直す
		local betsu = Mokuhyo.hikariShoKyotenNew()
		local function sho(zz: number): { Mokuhyo.HikariSho }
			return { { id = "S", x = 0, z = zz, todomaru = true } }
		end
		expect(Mokuhyo.hikariShoKyotenOf(betsu, sho(230), kyoten, 0)).toEqual({})
		expect(Mokuhyo.hikariShoKyotenOf(betsu, sho(100), kyoten, p.ShoKyotenByo - 0.5)).toEqual({})
		expect(Mokuhyo.hikariShoKyotenOf(betsu, sho(100), kyoten, p.ShoKyotenByo)).toEqual({})
		expect(Mokuhyo.hikariShoKyotenOf(betsu, sho(100), kyoten, p.ShoKyotenByo * 2 - 0.5)).toEqual({ "MikataKyoten" })
	end
)

test(
	"段階の目標の無いステージの今の目標は、送った目標のうち最終離脱していない最後の文と、その全部の対象（#227）",
	function()
		local entries = Mokuhyo.entriesOf("Iga1")
		local state = Mokuhyo.new()
		local bun, taisho = Mokuhyo.imaOf(state, entries, {})
		expect(bun).toBe(nil)
		expect(taisho).toEqual({})
		state.okutta.MokuhyoAun = true
		bun, taisho = Mokuhyo.imaOf(state, entries, {})
		expect(bun).toBe(Mokuhyo.textOf("MokuhyoAun"))
		expect(taisho).toEqual({ "Aun" })
		state.okutta.MokuhyoAtoza = true
		bun, taisho = Mokuhyo.imaOf(state, entries, {})
		expect(bun).toBe(Mokuhyo.textOf("MokuhyoAtoza"))
		expect(taisho).toEqual({ "Atoza", "Aun" })
		-- アトザが最終離脱したら、残りのアウンの文へ戻る
		bun, taisho = Mokuhyo.imaOf(state, entries, { Atoza = true })
		expect(bun).toBe(Mokuhyo.textOf("MokuhyoAun"))
		expect(taisho).toEqual({ "Aun" })
		bun, taisho = Mokuhyo.imaOf(state, entries, { Atoza = true, Aun = true })
		expect(bun).toBe(nil)
		expect(taisho).toEqual({})
	end
)
