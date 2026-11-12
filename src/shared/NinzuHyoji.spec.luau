--!strict
local Config = require("./Config")
local NinzuHyoji = require("./NinzuHyoji")
local Shohai = require("./Shohai")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ERANDA: NinzuHyoji.Member = { waiting = false, character = "Karma" }
local MISENTAKU: NinzuHyoji.Member = { waiting = false, character = nil }
local TAIKI: NinzuHyoji.Member = { waiting = true, character = nil }

local SAIDAI = Config.Party.MaxMembers

test("準備できた人は、キャラクターを選んだ人と待機中の人", function()
	expect(NinzuHyoji.junbiOf(ERANDA)).toBe(true)
	expect(NinzuHyoji.junbiOf(TAIKI)).toBe(true)
	expect(NinzuHyoji.junbiOf(MISENTAKU)).toBe(false)
end)

test("設定人数・現在の人数・準備できた人数を、別の数で返す", function()
	local kazu = NinzuHyoji.kazuOf(3, { ERANDA, MISENTAKU })
	expect(kazu.settei).toBe(3)
	expect(kazu.genzai).toBe(2)
	expect(kazu.junbi).toBe(1)
	local sorotta = NinzuHyoji.kazuOf(2, { ERANDA, TAIKI })
	expect(sorotta.settei).toBe(2)
	expect(sorotta.genzai).toBe(2)
	expect(sorotta.junbi).toBe(2)
end)

test("数の文は、名前と数を並べる", function()
	expect(NinzuHyoji.kazuText(NinzuHyoji.SETTEI, 2)).toBe("設定 2")
	expect(NinzuHyoji.kazuText(NinzuHyoji.GENZAI, 1)).toBe("現在 1")
	expect(NinzuHyoji.kazuText(NinzuHyoji.JUNBI, 0)).toBe("準備 0")
end)

test("設定 1 の組の枠は、本人の枠のほかが全部閉じている", function()
	local waku = NinzuHyoji.wakuOf(1, { MISENTAKU }, SAIDAI)
	expect(#waku).toBe(SAIDAI)
	expect(waku[1]).toBe("Sentaku")
	for index = 2, SAIDAI do
		expect(waku[index]).toBe("Toji")
	end
end)

test("設定人数を増やすと、閉じた枠が空きになる", function()
	local waku = NinzuHyoji.wakuOf(3, { ERANDA }, 4)
	expect(waku[1]).toBe("Junbi")
	expect(waku[2]).toBe("Aki")
	expect(waku[3]).toBe("Aki")
	expect(waku[4]).toBe("Toji")
end)

test("枠は入った順に埋まり、準備できた人とまだの人を分ける", function()
	local waku = NinzuHyoji.wakuOf(4, { ERANDA, MISENTAKU, TAIKI }, 4)
	expect(waku[1]).toBe("Junbi")
	expect(waku[2]).toBe("Sentaku")
	expect(waku[3]).toBe("Junbi")
	expect(waku[4]).toBe("Aki")
end)

test(
	"検査が無効な間は、人数が上限と同じでも満員として見せない（札は今までのまま）",
	function()
		for jogen = 1, SAIDAI do
			for ninzu = 1, jogen do
				expect(NinzuHyoji.maninOf(false, ninzu, jogen)).toBe(false)
			end
		end
	end
)

test("検査が有効な間は、在籍の人数が設定人数と同じ組だけ満員", function()
	expect(NinzuHyoji.maninOf(true, 1, 1)).toBe(true)
	expect(NinzuHyoji.maninOf(true, 1, 2)).toBe(false)
	expect(NinzuHyoji.maninOf(true, 2, 2)).toBe(true)
	expect(NinzuHyoji.maninOf(true, 3, 4)).toBe(false)
	expect(NinzuHyoji.maninOf(true, 4, 4)).toBe(true)
end)

test("設定人数まであと何人かを返し、そろっていれば 0", function()
	expect(NinzuHyoji.fusokuOf(1, 2)).toBe(1)
	expect(NinzuHyoji.fusokuOf(1, 4)).toBe(3)
	expect(NinzuHyoji.fusokuOf(2, 2)).toBe(0)
	expect(NinzuHyoji.machiText(1)).toBe("あと1人を待っています")
end)

test(
	"検査が無効な間と主のパーティーは、ソロの説明を今までどおりそのまま返す",
	function()
		local setsumei = Shohai.SOLO_SHIBO_SETSUMEI
		-- 検査が無効な組（設定 2・現在 1 でも変えない）
		local kumiSolo, kumiMachi = NinzuHyoji.annaiOf(false, 2, 1, setsumei)
		expect(kumiSolo).toBe(setsumei)
		expect(kumiMachi).toBe(nil)
		local kumiNashi, kumiNashiMachi = NinzuHyoji.annaiOf(false, 2, 1, nil)
		expect(kumiNashi).toBe(nil)
		expect(kumiNashiMachi).toBe(nil)
		-- 主のパーティー（jogen が無い）
		local mainSolo, mainMachi = NinzuHyoji.annaiOf(true, nil, 1, setsumei)
		expect(mainSolo).toBe(setsumei)
		expect(mainMachi).toBe(nil)
		local mainNashi, mainNashiMachi = NinzuHyoji.annaiOf(true, nil, 1, nil)
		expect(mainNashi).toBe(nil)
		expect(mainNashiMachi).toBe(nil)
	end
)

test("設定 1 の組は、ソロの説明のまま", function()
	local solo, machi = NinzuHyoji.annaiOf(true, 1, 1, Shohai.SOLO_SHIBO_SETSUMEI)
	expect(solo).toBe(Shohai.SOLO_SHIBO_SETSUMEI)
	expect(machi).toBe(nil)
end)

test("設定 2・現在 1 の組は、ソロの説明を出さず、そろうのを待つ案内を出す", function()
	local solo, machi = NinzuHyoji.annaiOf(true, 2, 1, Shohai.SOLO_SHIBO_SETSUMEI)
	expect(solo).toBe(nil)
	expect(machi).toBe("あと1人を待っています")
	local _, machi4 = NinzuHyoji.annaiOf(true, 4, 1, Shohai.SOLO_SHIBO_SETSUMEI)
	expect(machi4).toBe("あと3人を待っています")
end)

test(
	"そろった組は待つ案内を出さず、1 人で出撃する（ほかが待機中）ならソロの説明を出す",
	function()
		local solo, machi = NinzuHyoji.annaiOf(true, 2, 2, Shohai.SOLO_SHIBO_SETSUMEI)
		expect(solo).toBe(Shohai.SOLO_SHIBO_SETSUMEI)
		expect(machi).toBe(nil)
		local nashi, machiNashi = NinzuHyoji.annaiOf(true, 2, 2, nil)
		expect(nashi).toBe(nil)
		expect(machiNashi).toBe(nil)
	end
)
