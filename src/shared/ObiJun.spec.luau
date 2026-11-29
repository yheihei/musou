--!strict
local Config = require("./Config")
local ObiJun = require("./ObiJun")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.KaiwaObi

local function idsOf(jotai: ObiJun.Jotai): string
	local ids: { string } = {}
	for _, ken in jotai.machi do
		table.insert(ids, `{ken.shurui}{ken.id}`)
	end
	return table.concat(ids, ",")
end

test(
	"値は仮の値（待ち 4 件・待てるのは 15 秒・4 秒待ったら台詞の間に 1 件・台詞が待つのは 8 秒まで）",
	function()
		expect(P.ShiraseMax).toBe(1)
		expect(P.ShiraseMachiKazu).toBe(4)
		expect(P.ShiraseMachiMax).toBe(15)
		expect(P.ShiraseWarikomiByo).toBe(4)
		expect(P.SerifuMachiMax).toBe(8)
	end
)

test(
	"帯が空いているときだけ、新しい知らせをすぐ出す（出している台詞も、出ている知らせも切らない）",
	function()
		expect(ObiJun.dasuOf(false, false)).toBe(true)
		expect(ObiJun.dasuOf(true, false)).toBe(false)
		expect(ObiJun.dasuOf(false, true)).toBe(false)
		expect(ObiJun.dasuOf(true, true)).toBe(false)
	end
)

test("待っている知らせは、届いた順に 1 件ずつ取り出す", function()
	local jotai = ObiJun.new()
	local a = ObiJun.ireru(jotai, "Hikei", nil, 10)
	local b = ObiJun.ireru(jotai, "Gundan", nil, 11)
	local c = ObiJun.ireru(jotai, "Shiki", nil, 12)
	local dasu, kigire = ObiJun.toridasu(jotai, 13)
	expect(#dasu).toBe(1)
	expect(dasu[1]).toBe(a)
	expect(#kigire).toBe(0)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(b)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(c)
	expect(#ObiJun.toridasu(jotai, 13)).toBe(0)
end)

test("目標の指示、危機の順に先に出し、ほかは届いた順", function()
	local jotai = ObiJun.new()
	local hikei = ObiJun.ireru(jotai, "Hikei", nil, 10)
	local kiki = ObiJun.ireru(jotai, "Kiki", nil, 11)
	local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 12)
	local kiki2 = ObiJun.ireru(jotai, "Kiki", nil, 12.5)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(mokuhyo)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(kiki)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(kiki2)
	expect(ObiJun.toridasu(jotai, 13)[1]).toBe(hikei)
end)

test("同じまとめの鍵の知らせ（制圧）は、最初の 1 件の番で一緒に取り出す", function()
	local jotai = ObiJun.new()
	local a = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 10)
	local hikei = ObiJun.ireru(jotai, "Hikei", nil, 11)
	local b = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 12)
	local dasu = ObiJun.toridasu(jotai, 13)
	expect(#dasu).toBe(2)
	expect(dasu[1]).toBe(a)
	expect(dasu[2]).toBe(b)
	expect(idsOf(jotai)).toBe(`Hikei{hikei}`)
end)

test(
	"上限を超えたら、士気 → 制圧 → 軍団 → 危機の順に、同じ種類は古いものから捨てる。秘計の知らせは捨てない（#144）",
	function()
		local jotai = ObiJun.new()
		local shiki1 = ObiJun.ireru(jotai, "Shiki", nil, 1)
		local gundan = ObiJun.ireru(jotai, "Gundan", nil, 2)
		local shiki2 = ObiJun.ireru(jotai, "Shiki", nil, 3)
		local _, nashi = ObiJun.ireru(jotai, "Hikei", nil, 4)
		expect(#nashi).toBe(0)
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu)
		-- 5 件目。古い士気から捨てる
		local kiki, suteta = ObiJun.ireru(jotai, "Kiki", nil, 5)
		expect(#suteta).toBe(1)
		expect(suteta[1]).toBe(shiki1)
		local _, suteta2 = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 6)
		expect(suteta2[1]).toBe(shiki2)
		-- 士気が無くなったら制圧（今入れたもののこともある）、軍団の順。秘計は残る
		local seiatsu2, suteta3 = ObiJun.ireru(jotai, "Seiatsu", "Seiatsu", 7)
		expect(suteta3[1] ~= seiatsu2).toBe(true)
		local _, suteta4 = ObiJun.ireru(jotai, "Kiki", nil, 8)
		expect(suteta4[1]).toBe(seiatsu2)
		local _, suteta5 = ObiJun.ireru(jotai, "Kiki", nil, 9)
		expect(suteta5[1]).toBe(gundan)
		-- 秘計と危機だけになったら、秘計は捨てずに古い危機を捨てる
		local _, suteta6 = ObiJun.ireru(jotai, "Kiki", nil, 10)
		expect(suteta6[1]).toBe(kiki)
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu)
		expect(jotai.suteta).toBe(6)
		local hikeiNokoru = false
		for _, ken in jotai.machi do
			hikeiNokoru = hikeiNokoru or ken.shurui == "Hikei"
		end
		expect(hikeiNokoru).toBe(true)
		-- 秘計の知らせだけが上限を超えて届いても、1 つも捨てない（上限を超えて待たせる）
		local hikeiDake = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 3 do
			local _, hikeiSuteta = ObiJun.ireru(hikeiDake, "Hikei", nil, i)
			expect(#hikeiSuteta).toBe(0)
		end
		expect(#hikeiDake.machi).toBe(P.ShiraseMachiKazu + 3)
	end
)

test(
	"目標の指示は上限を超えても捨てない。入ってきた士気は自分が捨てられる",
	function()
		local jotai = ObiJun.new()
		for i = 1, P.ShiraseMachiKazu + 2 do
			local _, suteta = ObiJun.ireru(jotai, "Mokuhyo", nil, i)
			expect(#suteta).toBe(0)
		end
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu + 2)
		local shiki, suteta = ObiJun.ireru(jotai, "Shiki", nil, 20)
		expect(suteta[1]).toBe(shiki)
		expect(#jotai.machi).toBe(P.ShiraseMachiKazu + 2)
	end
)

test(
	"待ちすぎた知らせは出さずに捨てる。目標の指示と秘計の知らせは捨てない（#144）",
	function()
		local jotai = ObiJun.new()
		local shiki = ObiJun.ireru(jotai, "Shiki", nil, 0)
		local mokuhyo = ObiJun.ireru(jotai, "Mokuhyo", nil, 0)
		local gundan = ObiJun.ireru(jotai, "Gundan", nil, 10)
		-- ちょうど上限の秒は、まだ出す
		local dasu, kigire = ObiJun.toridasu(jotai, P.ShiraseMachiMax)
		expect(dasu[1]).toBe(mokuhyo)
		expect(#kigire).toBe(0)
		local dasu2, kigire2 = ObiJun.toridasu(jotai, P.ShiraseMachiMax + 0.1)
		expect(#kigire2).toBe(1)
		expect(kigire2[1]).toBe(shiki)
		expect(dasu2[1]).toBe(gundan)
		expect(jotai.kigire).toBe(1)
		-- 秘計の知らせは、どれだけ待っても出す（発動・失敗・打ち消し・期限切れの文を落とさない）
		local hikeiMachi = ObiJun.new()
		local hikei = ObiJun.ireru(hikeiMachi, "Hikei", nil, 0)
		local dasu3, kigire3 = ObiJun.toridasu(hikeiMachi, 999)
		expect(dasu3[1]).toBe(hikei)
		expect(#kigire3).toBe(0)
		expect(hikeiMachi.kigire).toBe(0)
		local nokoru = ObiJun.new()
		local furui = ObiJun.ireru(nokoru, "Mokuhyo", nil, 0)
		expect(ObiJun.toridasu(nokoru, 999)[1]).toBe(furui)
	end
)

test(
	"台詞が続くときは、ShiraseWarikomiByo 秒より長く待った知らせを次の台詞の前に 1 件出す",
	function()
		local jotai = ObiJun.new()
		expect(ObiJun.warikomuOf(jotai, 100, false)).toBe(false)
		ObiJun.ireru(jotai, "Gundan", nil, 100)
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseWarikomiByo - 0.1, false)).toBe(false)
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseWarikomiByo, false)).toBe(true)
		-- 次の台詞が最終離脱か討ち取りなら、割り込まない
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseWarikomiByo, true)).toBe(false)
		-- 待ちすぎて出さない知らせのためには割り込まない
		expect(ObiJun.warikomuOf(jotai, 100 + P.ShiraseMachiMax + 1, false)).toBe(false)
		-- 秘計の知らせは待ちすぎにならないので、長く待った後も割り込む
		local hikei = ObiJun.new()
		ObiJun.ireru(hikei, "Hikei", nil, 100)
		expect(ObiJun.warikomuOf(hikei, 100 + P.ShiraseMachiMax + 1, false)).toBe(true)
	end
)

test(
	"危機は待たずに次の台詞の前に出す。目標の指示は、次が最終離脱か討ち取りでも出す",
	function()
		local kiki = ObiJun.new()
		ObiJun.ireru(kiki, "Kiki", nil, 100)
		expect(ObiJun.warikomuOf(kiki, 100, false)).toBe(true)
		expect(ObiJun.warikomuOf(kiki, 100, true)).toBe(false)
		local mokuhyo = ObiJun.new()
		ObiJun.ireru(mokuhyo, "Mokuhyo", nil, 100)
		expect(ObiJun.warikomuOf(mokuhyo, 100, false)).toBe(true)
		expect(ObiJun.warikomuOf(mokuhyo, 100, true)).toBe(true)
	end
)

test("戦闘の出撃メンバーの間から外れたら、待っている知らせをぜんぶ捨てる", function()
	local jotai = ObiJun.new()
	local a = ObiJun.ireru(jotai, "Hikei", nil, 1)
	local b = ObiJun.ireru(jotai, "Mokuhyo", nil, 2)
	local suteta = ObiJun.suteru(jotai)
	expect(#suteta).toBe(2)
	expect(suteta[1]).toBe(a)
	expect(suteta[2]).toBe(b)
	expect(#jotai.machi).toBe(0)
	expect(#ObiJun.toridasu(jotai, 3)).toBe(0)
end)

test(
	"残して出す目標の枠は、帯が空いていて待っている知らせが無いときだけ見せ始め、見せたら隠さない",
	function()
		expect(ObiJun.nokoshiOf(false, 0, false, 0)).toBe(true)
		expect(ObiJun.nokoshiOf(false, 1, false, 0)).toBe(false)
		expect(ObiJun.nokoshiOf(false, 0, true, 0)).toBe(false)
		expect(ObiJun.nokoshiOf(false, 0, false, 1)).toBe(false)
		expect(ObiJun.nokoshiOf(true, 1, true, 1)).toBe(true)
	end
)

test("記録は、待っている数・待たせた数・捨てた数・割り込ませた数", function()
	local jotai = ObiJun.new()
	expect(ObiJun.kirokuOf(jotai)).toBe("machi=0 matta=0 suteta=0 kigire=0 warikomi=0")
	ObiJun.ireru(jotai, "Hikei", nil, 1)
	ObiJun.ireru(jotai, "Gundan", nil, 2)
	ObiJun.toridasu(jotai, 3)
	ObiJun.warikonda(jotai)
	expect(ObiJun.kirokuOf(jotai)).toBe("machi=1 matta=2 suteta=0 kigire=0 warikomi=1")
end)
