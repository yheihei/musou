--!strict
local Config = require("./Config")
local Mokuhyo = require("./Mokuhyo")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local SerifuMujun = require("./SerifuMujun")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Line = { speaker: string, id: string, at: number }

local function jotai(taijo: { string }?, toketa: { string }?): SerifuMujun.Jotai
	local result: SerifuMujun.Jotai = { taijo = {}, toketa = {} }
	for _, id in taijo or {} do
		result.taijo[id] = true
	end
	for _, id in toketa or {} do
		result.toketa[id] = true
	end
	return result
end

-- 発火の表の話者（倒れた本人の台詞と討ち取りと目標は下の表）
local SPEAKER: { [string]: string } = {
	Iga1B12 = "Aun",
	Iga1B13 = "Karma",
	TaihiAun1 = "Aun",
	Uchitori = "Yaiba",
	MokuhyoAun = "Hayate",
	MokuhyoAtoza = "Hayate",
}
for _, entries in SenkyoSerifu.definitions do
	for _, entry in entries do
		SPEAKER[entry.id] = entry.speaker
	end
end

local function line(id: string, speaker: string?): Line
	return { speaker = speaker or SPEAKER[id] or "Hayate", id = id, at = 0 }
end

-- 今の状態 now() を見て矛盾を判定する、クライアントと同じ形の関数
local function suteruOf(now: () -> SerifuMujun.Jotai): (Line) -> boolean
	return function(item: Line): boolean
		return SerifuMujun.riyuOf(item.id, item.speaker, now()) ~= nil
	end
end

-- 順番待ちへ ids を順に入れる（最初の1本で処理が始まる）。suteru を渡すと、クライアント（SerifuController）と同じに、
-- 矛盾する行は入れず、待っている矛盾した行を外してから入れる。外した数を返す
local function ireruAll(queue: Serifu.BattleQueue<Line>, ids: { string }, suteru: ((Line) -> boolean)?): number
	local removed = 0
	for _, id in ids do
		local item = line(id)
		if suteru and suteru(item) then
			removed += 1
			continue
		end
		if suteru then
			removed += TaihiSerifu.harau(queue, suteru)
		end
		local _, count = TaihiSerifu.ireru(queue, item)
		removed += count
	end
	return removed
end

-- 次の1本を取り出す（クライアントと同じに、先に矛盾した行を外す）。台詞と外した数を返す
local function tsugi(queue: Serifu.BattleQueue<Line>, generation: number, suteru: ((Line) -> boolean)?): (Line?, number)
	local haratta = if suteru then TaihiSerifu.harau(queue, suteru) else 0
	local item, kireta = TaihiSerifu.tsugi(queue, generation, 0)
	return item, haratta + kireta
end

-- 順番待ちを最後まで取り出し、出た ID の順と外した数を返す。目標の指示は MokuhyoKanri.teiji と同じ dasuKa で見送る
local function dasu(
	queue: Serifu.BattleQueue<Line>,
	now: () -> SerifuMujun.Jotai,
	suteru: ((Line) -> boolean)?
): ({ string }, number)
	local deta = {}
	local kazu = 0
	while true do
		local item, kireta = tsugi(queue, queue.generation, suteru)
		kazu += kireta
		if not item then
			break
		end
		local taisho = Mokuhyo.taishoOf(item.id)
		if not taisho or Mokuhyo.dasuKa(taisho, now().taijo) then
			table.insert(deta, item.id)
		end
	end
	return deta, kazu
end

local function idsOf(queue: Serifu.BattleQueue<Line>): { string }
	local ids = {}
	for _, item in queue.items do
		table.insert(ids, item.id)
	end
	return ids
end

-- 伊賀第1ステージの物語の行（Serifu.monogatariIds）の、捨てる条件。taijo は最終離脱で捨てる上忍、kiki は危機が解けたら
-- 捨てるか。nokosu は上忍の最終離脱でも危機でも捨てない行
local IGA1: { [string]: { taijo: { string }, kiki: boolean } } = {
	Iga1B25 = { taijo = { "Aun" }, kiki = false },
	Iga1B26 = { taijo = { "Karma" }, kiki = false },
	Iga1B27 = { taijo = { "Karma" }, kiki = false },
	Iga1B31 = { taijo = { "Aun" }, kiki = false },
	Iga1B32 = { taijo = { "Aun" }, kiki = false },
	Iga1B41 = { taijo = { "Aun" }, kiki = true },
	Iga1B42 = { taijo = { "Aun" }, kiki = true },
}
local IGA1_NOKOSU = { "Iga1B12", "Iga1B13", "Iga1B28", "Iga1B33", "Iga1B34", "Iga1B35" }
-- 伊賀2 の新しい配置の物語の行で、話者の最終離脱で捨てる行（狐白の 2 行。無言の字幕の 3 行は #199 で外した）。ほかの行の
-- 話者（ハヤテと付いてくる 4 人とアトザ）は最終離脱しないので、捨てる条件が無い
local IGA2SHIN: { [string]: string } = {
	Iga2ShinKaishi3 = "KariKohaku",
	-- 初めて近づいたときの狐白の一言（本人の依頼 2026-11-24）。待っている間に狐白が最終離脱したら出さない
	Iga2ShinKohakuSoguu = "KariKohaku",
}

test(
	"物語の行は全部、捨てる条件のある行か捨てない行に分かれる（漏れが無い）",
	function()
		local kazu = 0
		local shin = 0
		local iga3 = 0
		local kyoteki = 0
		local iga4 = 0
		local iga4Hyo = 0
		for id in Serifu.monogatariIds do
			-- 伊賀3 の倒せない強敵の並びの行（#369）は発火の表に無く、送る時にサーバーが話者を確かめる
			-- （SerifuService.okuruNarabi。撃破中・到着待ちの行は送らない）ので、ここでは捨てない
			if string.match(id, "^Iga3Kyoteki") then
				kyoteki += 1
				expect(SerifuMujun.izonOf(id)).toBe(nil)
				for _, taijo in { "KariKohakuJo", "Atoza", "Hayate" } do
					expect(SerifuMujun.riyuOf(id, taijo, jotai({ taijo }))).toBe(nil)
				end
				continue
			end
			-- 伊賀3 の行（#252）は、話者の最終離脱で捨てるかの依存を発火の表から引ける。危機では捨てない
			if string.match(id, "^Iga3") then
				iga3 += 1
				local izon = SerifuMujun.izonOf(id)
				expect(izon ~= nil).toBe(true)
				expect((izon :: SerifuMujun.Izon).kiki).toBe(false)
				continue
			end
			-- 伊賀4 の行（#416）。開始と段の始めの一言（発火の表の 5 行）は話者の最終離脱で捨てるかの依存を表から引ける（危機では
			-- 捨てない）。段の済んだ時の行（Dankai.luau の段の効果の並び）は表に無く、送る時にサーバーが話者を確かめるので捨てない
			if string.match(id, "^Iga4") then
				iga4 += 1
				local izon = SerifuMujun.izonOf(id)
				if izon then
					iga4Hyo += 1
					expect(izon.kiki).toBe(false)
				end
				continue
			end
			if string.match(id, "^Iga2Shin") then
				-- 伊賀2 の新しい配置の行は、話者の最終離脱で捨てる 2 行のほかは、どの上忍の最終離脱でも危機でも捨てない
				shin += 1
				local izon = SerifuMujun.izonOf(id) :: SerifuMujun.Izon
				expect(izon.kiki).toBe(false)
				local jonin = IGA2SHIN[id]
				for _, taijo in
					{ "KariSakuya", "KariKohaku", "KariGanzi", "KariGanziAto", "KariGanziGen1", "KariGoei1", "Aun" }
				do
					local speaker = jonin or "KariRei"
					local riyu = SerifuMujun.riyuOf(id, speaker, jotai({ taijo }))
					expect(riyu).toBe(if taijo == jonin then "Taijo" else nil)
				end
				continue
			end
			kazu += 1
			expect(IGA1[id] ~= nil or table.find(IGA1_NOKOSU, id) ~= nil).toBe(true)
		end
		-- #199（2026-11-27）で絞った 18 行（開始 3・狐白の初遭遇 1・苦戦 4・助けた後 4・五の砦 2・七の砦 1・罠 1・アトザ 2）
		-- セリフの見直し（2026-11-28）で 2 行を足した・戻した。#231 で七の砦のハヤテの 1 行を足した
		expect(shin).toBe(21)
		-- 伊賀3 の 23 行（開始 3・段 7・兵器 6・岩爺が出る 2。#252。甲賀の敵将 5 人が出る時の本人の一言 5。#324。段の行は、
		-- 奥曲輪の始めの 1 行を足した。#340）
		expect(iga3).toBe(23)
		-- 伊賀3 の強敵の並びの 5 行（出た時 2・去る時 3。#369）
		expect(kyoteki).toBe(5)
		-- 伊賀4 の 32 行（#416 の開始 3（PM判断 2026-12-09 17:10 で 6 から）・段の始め 2・段の済んだ時 19 と、#415 の 9 段から
		-- 後の 8 行）と、#491 の物見を残した回の孫市の 1 行（段の済んだ時）
		-- #477 の策の段の始めの見返りの 3 行（段の済んだ時の並び）
		expect(iga4).toBe(36)
		expect(iga4Hyo).toBe(5)
		local hyo = 0
		for _ in IGA1 do
			hyo += 1
		end
		expect(kazu).toBe(hyo + #IGA1_NOKOSU)
	end
)

test(
	"伊賀1の行は、前提にする上忍の最終離脱で捨て、ほかの上忍の最終離脱では捨てない",
	function()
		for id, joken in IGA1 do
			for _, jonin in { "Aun", "Karma" } do
				local riyu = SerifuMujun.riyuOf(id, SPEAKER[id], jotai({ jonin }))
				expect(riyu).toBe(if table.find(joken.taijo, jonin) then "Taijo" else nil)
			end
			expect(SerifuMujun.riyuOf(id, SPEAKER[id], jotai())).toBe(nil)
		end
	end
)

test("危機が解けたら捨てるのは接近の行（B41・B42）だけ", function()
	for id, joken in IGA1 do
		local riyu = SerifuMujun.riyuOf(id, SPEAKER[id], jotai(nil, { id }))
		expect(riyu).toBe(if joken.kiki then "Kiki" else nil)
	end
	-- ほかの行の危機が解けても捨てない
	expect(SerifuMujun.riyuOf("Iga1B41", "Hayate", jotai(nil, { "Iga1B42" }))).toBe(nil)
end)

test(
	"最終離脱が前提の行（B12・B13・B28・B33・B34）と到着を受ける B35 は、アウンとカルマが最終離脱していても捨てない",
	function()
		local ima = jotai({ "Aun", "Karma" }, { "Iga1B41", "Iga1B42" })
		for _, id in IGA1_NOKOSU do
			expect(SerifuMujun.riyuOf(id, SPEAKER[id], ima)).toBe(nil)
		end
		-- 名の無い上忍の最終離脱の文も、話者が最終離脱していて捨てない
		expect(SerifuMujun.riyuOf("SaigoFuma1", "ShikenJonin1", jotai({ "ShikenJonin1" }))).toBe(nil)
	end
)

test(
	"依存は発火の表から引く（zaisen・話者・きっかけの将。最終離脱が前提の将は入れない）",
	function()
		expect(SerifuMujun.izonOf("Iga1B42")).toEqual({ zaisen = { "Aun" }, kiki = true })
		expect(SerifuMujun.izonOf("Iga1B41")).toEqual({ zaisen = { "Aun", "Hayate" }, kiki = true })
		expect(SerifuMujun.izonOf("Iga1B27")).toEqual({ zaisen = { "Hayate", "Karma" }, kiki = false })
		-- B28 はアウンの最終離脱を受ける行。アウンは前提なので入らない
		expect(SerifuMujun.izonOf("Iga1B28")).toEqual({ zaisen = { "Hayate" }, kiki = false })
		-- B33 は taijo がアウン。話者ときっかけの将のアトザだけ
		expect(SerifuMujun.izonOf("Iga1B33")).toEqual({ zaisen = { "Atoza" }, kiki = false })
		-- 発火の表に無い行
		expect(SerifuMujun.izonOf("Iga1B12")).toBe(nil)
		expect(SerifuMujun.izonOf("Uchitori")).toBe(nil)
		expect(SerifuMujun.izonOf("MokuhyoAun")).toBe(nil)
	end
)

test("討ち取り・目標の指示・開始のシーンの行は、どの状態でも捨てない", function()
	local ima = jotai({ "Aun", "Karma", "Yaiba", "Hayate" }, { "Uchitori", "MokuhyoAun", "Iga1Start.S01" })
	expect(SerifuMujun.riyuOf("Uchitori", "Yaiba", ima)).toBe(nil)
	expect(SerifuMujun.riyuOf("MokuhyoAun", "Hayate", ima)).toBe(nil)
	expect(SerifuMujun.riyuOf("MokuhyoAtoza", "Hayate", ima)).toBe(nil)
	expect(SerifuMujun.riyuOf("Iga1Start.S01", "Karma", ima)).toBe(nil)
	expect(SerifuMujun.riyuOf("Iga1Start.S02", "Aun", ima)).toBe(nil)
	expect(SerifuMujun.riyuOf("NaiGyo", "Aun", ima)).toBe(nil)
end)

test(
	"一時退避の文は、話者が最終離脱していたら捨てる（同じ組のほかの上忍の最終離脱では捨てない）",
	function()
		expect(SerifuMujun.riyuOf("TaihiFuma1", "ShikenJonin1", jotai({ "ShikenJonin1" }))).toBe("Taijo")
		expect(SerifuMujun.riyuOf("TaihiFuma1", "ShikenJonin1", jotai({ "ShikenJonin2" }))).toBe(nil)
		expect(SerifuMujun.riyuOf("TaihiAun1", "Aun", jotai())).toBe(nil)
	end
)

test("Attribute の値から今の状態を読み、解けた行を書く文字列は ID の順", function()
	local ima = SerifuMujun.jotaiOf("Aun,Karma", "Iga1B41")
	expect(ima.taijo).toEqual({ Aun = true, Karma = true })
	expect(ima.toketa).toEqual({ Iga1B41 = true })
	expect(SerifuMujun.jotaiOf(nil, nil)).toEqual({ taijo = {}, toketa = {} })
	expect(SerifuMujun.toketaText({ Iga1B42 = true, Iga1B41 = true })).toBe("Iga1B41,Iga1B42")
	expect(SerifuMujun.toketaText({})).toBe(nil)
end)

test("物語の行が 9 本以上たまっても、矛盾しない行は全部、届いた順に出る", function()
	local ima = jotai()
	local now = function()
		return ima
	end
	local suteru = suteruOf(now)
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
	local ids = {
		"Iga1B25",
		"Iga1B26",
		"Iga1B27",
		"Iga1B41",
		"Iga1B42",
		"Iga1B31",
		"Iga1B32",
		"Iga1B35",
		"MokuhyoAtoza",
		"Iga1B13",
	}
	expect(#ids > Config.Serifu.BattleQueueMax).toBe(true)
	expect(ireruAll(queue, ids, suteru)).toBe(0)
	local deta, kazu = dasu(queue, now, suteru)
	expect(deta).toEqual(ids)
	expect(kazu).toBe(0)
end)

test(
	"物語の行が 9 本以上たまった後にアウンが最終離脱したら、アウンが前提の行だけを捨て、残りは順のまま出る",
	function()
		local ima = jotai()
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(queue, {
			"Iga1B25",
			"Iga1B26",
			"Iga1B27",
			"Iga1B41",
			"Iga1B42",
			"Iga1B31",
			"Iga1B32",
			"Iga1B35",
			"MokuhyoAtoza",
		}, suteru)
		-- サーバーは最終離脱を Attribute に書いてから、最終離脱の行を送る
		ima = jotai({ "Aun" })
		local removed = ireruAll(queue, { "Iga1B12", "Iga1B28" }, suteru)
		expect(removed).toBe(5)
		local deta, kazu = dasu(queue, now, suteru)
		expect(deta).toEqual({ "Iga1B26", "Iga1B27", "Iga1B35", "MokuhyoAtoza", "Iga1B12", "Iga1B28" })
		expect(kazu).toBe(0)
	end
)

test(
	"到着と最終離脱の同時成立。最終離脱が先なら、離脱の行 → 深手の到着の分岐 → 目標が全部出る（捨てる行が無い）",
	function()
		local ima = jotai({ "Aun" })
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		local ids = { "Iga1B12", "Iga1B28", "Iga1B33", "Iga1B34", "Iga1B35", "MokuhyoAtoza" }
		expect(ireruAll(queue, ids, suteru)).toBe(0)
		local deta = dasu(queue, now, suteru)
		expect(deta).toEqual(ids)
	end
)

test(
	"到着が先で最終離脱が後。開始の後にまとめて届くと、アウンへ呼びかける在戦の分岐（B31・B32）は捨て、B35 → 目標 → 離脱の行",
	function()
		local ima = jotai({ "Aun" })
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		local removed =
			ireruAll(queue, { "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza", "Iga1B12", "Iga1B28" }, suteru)
		expect(removed).toBe(2)
		local deta = dasu(queue, now, suteru)
		expect(deta).toEqual({ "Iga1B35", "MokuhyoAtoza", "Iga1B12", "Iga1B28" })
	end
)

test(
	"到着が先で、在戦の分岐が待っている間に最終離脱が起きたら、出している行は切らず、待っている B32 は順番が来る前に外す",
	function()
		local ima = jotai()
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(queue, { "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza" }, suteru)
		-- B31 を出し始めた
		local saisho = tsugi(queue, queue.generation, suteru)
		expect((saisho :: Line).id).toBe("Iga1B31")
		ima = jotai({ "Aun" })
		-- 次の行が届く前でも、順番が来たときに外す
		local deta, kazu = dasu(queue, now, suteru)
		expect(deta).toEqual({ "Iga1B35", "MokuhyoAtoza" })
		expect(kazu).toBe(1)
	end
)

test(
	"開始のシーンをスキップしてまとめて届いた行も同じ（シーンの行は捨てず、最終離脱した将への目標は出ない）",
	function()
		local ima = jotai({ "Aun" })
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		local removed = ireruAll(
			queue,
			{ "Iga1Start.S11", "MokuhyoAun", "Iga1B12", "Iga1B28", "Iga1B33", "Iga1B34", "Iga1B35", "MokuhyoAtoza" },
			suteru
		)
		expect(removed).toBe(0)
		local deta = dasu(queue, now, suteru)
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
	"決着の直前に待っていた行は、戦闘のフェーズを離れたら全部捨て、前の処理には何も渡さない（今までどおり）",
	function()
		local ima = jotai()
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(queue, { "Iga1B41", "Iga1B42", "Iga1B31", "Iga1B32", "Iga1B35", "MokuhyoAtoza" }, suteru)
		local generation = queue.generation
		expect(Serifu.leftBattle("Battle", "Ketchaku")).toBe(true)
		expect(Serifu.discard(queue)).toBe(6)
		local item, kazu = tsugi(queue, generation, suteru)
		expect(item).toBe(nil)
		expect(kazu).toBe(0)
		expect(#queue.items).toBe(0)
	end
)

test(
	"待っている行の話者が最終離脱したら、その行（B42）と一時退避の文を捨て、討ち取り → 最終離脱の行 → 受ける行の順に出る（#213 の PM判断 2026-12-01 17:30・2026-12-02 09:55）",
	function()
		local ima = jotai()
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(queue, { "Iga1B27", "Iga1B41", "Iga1B42", "TaihiAun1", "ShikenTsujo" }, suteru)
		ima = jotai({ "Aun" })
		local removed = ireruAll(queue, { "Iga1B12", "Uchitori", "Iga1B28" }, suteru)
		-- B41・B42・一時退避の 3 本
		expect(removed).toBe(3)
		-- 残った物語の行（B27）は最終離脱に追い越されず、一般の台詞は最終離脱の後ろ。討ち取りは、待っている物語の行
		-- （B27）も本人の最終離脱（B12）も追い越して先頭（2026-12-02 09:55。前は B27 の後ろ・B12 の前）
		expect(idsOf(queue)).toEqual({ "Uchitori", "Iga1B27", "Iga1B12", "ShikenTsujo", "Iga1B28" })
		local deta = dasu(queue, now, suteru)
		expect(deta).toEqual({ "Uchitori", "Iga1B27", "Iga1B12", "ShikenTsujo", "Iga1B28" })
	end
)

test(
	"危機が解けた後は、待っている危機の行（B41・B42）を出さず、ほかの行は出る",
	function()
		local ima = jotai()
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(queue, { "Iga1B26", "Iga1B41", "Iga1B42", "Iga1B27" }, suteru)
		ima = jotai(nil, { "Iga1B41", "Iga1B42" })
		local deta, kazu = dasu(queue, now, suteru)
		expect(deta).toEqual({ "Iga1B26", "Iga1B27" })
		expect(kazu).toBe(2)
	end
)

test(
	"目標が消えた後（対象の最終離脱）の指示は出さず、後ろの行はそのまま出る",
	function()
		local ima = jotai()
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(queue, { "Iga1Start.S11", "MokuhyoAun", "Iga1B26" }, suteru)
		ima = jotai({ "Aun" })
		local deta = dasu(queue, now, suteru)
		expect(deta).toEqual({ "Iga1Start.S11", "Iga1B26" })
		-- 対象が戦場にいる間の指示は出る
		local queue2 = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ima = jotai({ "Karma" })
		ireruAll(queue2, { "MokuhyoAun" }, suteru)
		expect((dasu(queue2, now, suteru))).toEqual({ "MokuhyoAun" })
	end
)

test(
	"討ち取りの台詞は、状態を渡しても入る位置が変わらず、捨てない（開始の行の途中でも待たせない）",
	function()
		local ids = { "Iga1Start.S02", "ShikenTsujo", "Iga1Start.S04" }
		local ima = jotai({ "Aun" }, { "Iga1B41" })
		local now = function()
			return ima
		end
		local suteru = suteruOf(now)
		local nashi = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		local ari = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(nashi, ids)
		ireruAll(ari, ids, suteru)
		ireruAll(nashi, { "Uchitori" })
		expect(ireruAll(ari, { "Uchitori" }, suteru)).toBe(0)
		expect(idsOf(ari)).toEqual(idsOf(nashi))
		-- 待ちが無ければ先頭（すぐ出る）
		local kara = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
		ireruAll(kara, { "Uchitori" }, suteru)
		local item, kazu = tsugi(kara, kara.generation, suteru)
		expect((item :: Line).id).toBe("Uchitori")
		expect(kazu).toBe(0)
	end
)

test("矛盾する行が届いたら入れず、処理も始めない", function()
	local ima = jotai({ "Aun" })
	local suteru = suteruOf(function()
		return ima
	end)
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
	expect(ireruAll(queue, { "Iga1B42" }, suteru)).toBe(1)
	expect(#queue.items).toBe(0)
	expect(queue.running).toBe(false)
end)

test("harau は矛盾した行だけを外し、残りの順を変えない", function()
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
	ireruAll(queue, { "Iga1B26", "Iga1B42", "MokuhyoAun", "Iga1B41", "Iga1B27" })
	local ima = jotai({ "Aun" })
	local removed = TaihiSerifu.harau(
		queue,
		suteruOf(function()
			return ima
		end)
	)
	expect(removed).toBe(2)
	expect(idsOf(queue)).toEqual({ "Iga1B26", "MokuhyoAun", "Iga1B27" })
end)

test("矛盾を見なければ、今までどおり何も捨てない", function()
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Line>
	expect(ireruAll(queue, { "Iga1B42", "Iga1B12" })).toBe(0)
	local item = TaihiSerifu.tsugi(queue, queue.generation, 0)
	expect((item :: Line).id).toBe("Iga1B42")
end)

-- 伊賀第1ステージの発火の表の行
local function entryOf(id: string): SenkyoSerifu.Entry
	for _, entry in SenkyoSerifu.definitions.Iga1 do
		if entry.id == id then
			return entry
		end
	end
	error(`発火の表に {id} が無い`)
end

test("サーバーが見回るのは、出した危機の行で、まだ解けていないものだけ", function()
	local entries = SenkyoSerifu.definitions.Iga1
	local state = SerifuMujun.newKiki()
	expect(SerifuMujun.miharuGyo(entries, {}, state)).toEqual({})
	local miharu = SerifuMujun.miharuGyo(entries, { Iga1B41 = true, Iga1B25 = true }, state)
	expect(#miharu).toBe(1)
	expect(miharu[1].id).toBe("Iga1B41")
	state.toketa.Iga1B41 = true
	expect(SerifuMujun.miharuGyo(entries, { Iga1B41 = true, Iga1B25 = true }, state)).toEqual({})
end)

test(
	"危機が続いているかは、発火と同じ条件で見る（門前への接近。別の拠点・自分の軍の拠点でなくなった後は続いていない）",
	function()
		local b41 = entryOf("Iga1B41")
		local monzen: SenkyoSerifu.Henka = { kikkake = "Sekkin", gun = "Mikatagun", kyoten = "Monzen", taijo = {} }
		expect(SerifuMujun.tsuzuku(b41, { monzen })).toBe(true)
		expect(SerifuMujun.tsuzuku(b41, {})).toBe(false)
		expect(SerifuMujun.tsuzuku(b41, { { kikkake = "Sekkin", gun = "Mikatagun", kyoten = "Hoka", taijo = {} } })).toBe(
			false
		)
		-- 門前を敵軍に取られた後の、味方の部隊の接近
		expect(SerifuMujun.tsuzuku(b41, { { kikkake = "Sekkin", gun = "Tekigun", kyoten = "Monzen", taijo = {} } })).toBe(
			false
		)
		-- 別の拠点への接近と一緒でも、門前への接近があれば続いている
		expect(
			SerifuMujun.tsuzuku(b41, { { kikkake = "Sekkin", gun = "Mikatagun", kyoten = "Hoka", taijo = {} }, monzen })
		).toBe(true)
	end
)

test(
	"危機は SekkinTokeTime 秒続けて成り立たなければ解け、境目の行き来では解けない。解けたら戻らない",
	function()
		local toke = Config.SenkyoSerifu.SekkinTokeTime
		expect(toke > Config.SenkyoSerifu.CheckInterval).toBe(true)
		local state = SerifuMujun.newKiki()
		expect(SerifuMujun.miru(state, "Iga1B41", true, 0)).toBe(false)
		-- 離れた → 戻った → 離れた。続けて toke 秒にならない
		expect(SerifuMujun.miru(state, "Iga1B41", false, 1)).toBe(false)
		expect(SerifuMujun.miru(state, "Iga1B41", true, 2)).toBe(false)
		expect(SerifuMujun.miru(state, "Iga1B41", false, 3)).toBe(false)
		expect(SerifuMujun.miru(state, "Iga1B41", false, 3 + toke - 0.5)).toBe(false)
		expect(state.toketa.Iga1B41).toBe(nil)
		-- 続けて toke 秒
		expect(SerifuMujun.miru(state, "Iga1B41", false, 3 + toke)).toBe(true)
		expect(state.toketa.Iga1B41).toBe(true)
		-- 解けた後は、もう一度近づいても戻らず、知らせも1回だけ
		expect(SerifuMujun.miru(state, "Iga1B41", true, 10 + toke)).toBe(false)
		expect(SerifuMujun.miru(state, "Iga1B41", false, 20 + toke)).toBe(false)
		expect(state.toketa.Iga1B41).toBe(true)
		-- 行ごとに別に数える
		expect(state.toketa.Iga1B42).toBe(nil)
		expect(SerifuMujun.miru(state, "Iga1B42", false, 0, 1)).toBe(false)
		expect(SerifuMujun.miru(state, "Iga1B42", false, 1, 1)).toBe(true)
	end
)
