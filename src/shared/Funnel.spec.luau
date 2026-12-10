--!strict
local Funnel = require("./Funnel")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"オンボーディングは 7 段で、入室 → タイトル → 出撃の準備 → 出撃 → 最初の撃破 → 最初の敵将の撃破 → 最初のクリア",
	function()
		local dan = {}
		for _, each in Funnel.ONBOARDING do
			table.insert(dan, each.dan)
			-- 段の名前は Creator Hub に出す短い英語（空にしない）
			expect(#each.name > 0 and #each.name <= 32).toBe(true)
		end
		expect(dan).toEqual({ "Nyushitsu", "Title", "Junbi", "Shutsugeki", "Gekiha", "ShoGekiha", "Clear" })
		expect({ Funnel.onboardingOf("Nyushitsu") }).toEqual({ 1, "Joined" })
		expect({ Funnel.onboardingOf("Clear") }).toEqual({ 7, "First Stage Clear" })
		expect({ Funnel.onboardingOf("Nai") }).toEqual({ nil, nil })
	end
)

test("同じ人に同じ段を二度送らず、送った段より前の段も送らない（1 人 1 回）", function()
	local saigo = 0
	local okutta: { number } = {}
	-- 同じ段を何度受けても、送るのは最初の 1 回だけ。段を飛ばしても後ろの段は送る
	for _, dan in { "Nyushitsu", "Nyushitsu", "Title", "Junbi", "Title", "Shutsugeki", "Gekiha", "Gekiha", "Clear" } do
		local okuru, ato = Funnel.susumu(saigo, dan)
		if okuru then
			table.insert(okutta, ato)
		else
			expect(ato).toBe(saigo)
		end
		saigo = ato
	end
	expect(okutta).toEqual({ 1, 2, 3, 4, 5, 7 })
	-- クリアの後に敵将を倒しても送らない（Roblox は後ろの段で前の段を済んだことにする）
	expect({ Funnel.susumu(saigo, "ShoGekiha") }).toEqual({ false, 7 })
	expect({ Funnel.susumu(7, "Clear") }).toEqual({ false, 7 })
	-- 表に無い段は送らない
	expect({ Funnel.susumu(0, "Nai") }).toEqual({ false, 0 })
	-- どの段の並びでも、送る段の番号は増え続け、1 つの段は高々 1 回
	local dans = {}
	for _, each in Funnel.ONBOARDING do
		table.insert(dans, each.dan)
	end
	for seed = 1, 50 do
		local kazu: { [number]: number } = {}
		local s = 0
		local x = seed
		for _ = 1, 30 do
			x = (x * 1103515245 + 12345) % 2147483648
			local dan = dans[x % #dans + 1]
			local okuru, ato = Funnel.susumu(s, dan)
			if okuru then
				expect(ato > s).toBe(true)
				kazu[ato] = (kazu[ato] or 0) + 1
			end
			s = ato
		end
		for _, n in kazu do
			expect(n).toBe(1)
		end
	end
end)

test("クリア済みのステージがある人はオンボーディングを済ませた人", function()
	expect(Funnel.kanryoOf({})).toBe(false)
	expect(Funnel.kanryoOf({ "Iga1" })).toBe(true)
end)

test("クライアントから受ける段はタイトルと出撃の準備だけ", function()
	expect(Funnel.isClientDan("Title")).toBe(true)
	expect(Funnel.isClientDan("Junbi")).toBe(true)
	for _, value in { "Nyushitsu", "Shutsugeki", "Gekiha", "ShoGekiha", "Clear", "", 2, nil, true } :: { any } do
		expect(Funnel.isClientDan(value)).toBe(false)
	end
end)

test(
	"ステージの進みはステージごとのファネルで、出撃 → 決着まで残った → クリアの 3 段",
	function()
		local dan = {}
		for _, each in Funnel.STAGE do
			table.insert(dan, each.dan)
		end
		expect(dan).toEqual({ "Shutsugeki", "Kecchaku", "Clear" })
		-- 名前はステージ ID から作る（ステージで分けない）。どのステージも違う名前
		local names: { [string]: string } = {}
		for id in Stages.definitions do
			local name = Funnel.stageFunnelOf(id)
			expect(name).toBe(`Stage {id}`)
			expect(names[name]).toBe(nil)
			names[name] = id
		end
		-- 勝てば決着とクリア、負ければ決着だけ（離脱は何も送らず、1 段目で止まる）
		expect(Funnel.stageDanOf(true)).toEqual({ "Kecchaku", "Clear" })
		expect(Funnel.stageDanOf(false)).toEqual({ "Kecchaku" })
		-- 1 つの出撃で同じ段は一度だけ
		local okutta: { [number]: boolean } = {}
		expect(Funnel.stageOkuruka(okutta, "Shutsugeki")).toBe(true)
		okutta[1] = true
		expect(Funnel.stageOkuruka(okutta, "Shutsugeki")).toBe(false)
		expect(Funnel.stageOkuruka(okutta, "Kecchaku")).toBe(true)
		expect(Funnel.stageOkuruka(okutta, "Nai")).toBe(false)
	end
)
