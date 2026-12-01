--!strict
local Config = require("./Config")
local KurikaeshiSerifu = require("./KurikaeshiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local ID = "Iga2ShinOiteSoguu"

test(
	"繰り返す台詞は、同じ相手の 1 回の出撃につき 1 回で、前に出してから 45 秒はどの相手にも出さない（#232）",
	function()
		expect(Config.SenkyoSerifu.KurikaeshiMachi).toBe(45)
		local state = KurikaeshiSerifu.new()
		-- 最初の出会いは出せる
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite1", 100)).toBe(true)
		KurikaeshiSerifu.dashita(state, ID, "KariOite1", 100)
		-- 同じ相手には、待ちが明けても、近づき直しても出さない（出撃 1 回につき 1 回）
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite1", 101)).toBe(false)
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite1", 500)).toBe(false)
		-- 別の相手にも、前に出してから 45 秒は出さない。明けたら出せる（待ちの間に 1 回を使い切らない）
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite2", 101)).toBe(false)
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite2", 144.9)).toBe(false)
		expect(KurikaeshiSerifu.nokoriOf(state, ID, 130)).toBe(15)
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite2", 145)).toBe(true)
		expect(KurikaeshiSerifu.nokoriOf(state, ID, 145)).toBe(0)
		KurikaeshiSerifu.dashita(state, ID, "KariOite2", 145)
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite3", 189)).toBe(false)
		expect(KurikaeshiSerifu.deseru(state, ID, "KariOite3", 190)).toBe(true)
		expect(KurikaeshiSerifu.yosuOf(state, ID, 150)).toEqual({
			kaisu = 2,
			nokori = 40,
			zumi = { "KariOite1", "KariOite2" },
		})
	end
)

test(
	"相手が倒れたら、出し直した相手にはまた 1 回出せる。待ちの 45 秒は倒れても縮まない（#232）",
	function()
		local state = KurikaeshiSerifu.new()
		KurikaeshiSerifu.dashita(state, ID, "KariSakuya", 10)
		-- 倒れてすぐ出し直しても、前に出してから 45 秒は出さない
		KurikaeshiSerifu.taoreta(state, "KariSakuya")
		expect(KurikaeshiSerifu.deseru(state, ID, "KariSakuya", 20)).toBe(false)
		expect(KurikaeshiSerifu.deseru(state, ID, "KariSakuya", 55)).toBe(true)
		KurikaeshiSerifu.dashita(state, ID, "KariSakuya", 55)
		expect(KurikaeshiSerifu.deseru(state, ID, "KariSakuya", 200)).toBe(false)
		-- ほかの相手が倒れても、この相手の 1 回は戻らない
		KurikaeshiSerifu.taoreta(state, "KariKohaku")
		expect(KurikaeshiSerifu.deseru(state, ID, "KariSakuya", 200)).toBe(false)
		KurikaeshiSerifu.taoreta(state, "KariSakuya")
		expect(KurikaeshiSerifu.deseru(state, ID, "KariSakuya", 200)).toBe(true)
	end
)

test("台詞ごとに別々に数える。待ちの秒は渡した値が先（#232）", function()
	local state = KurikaeshiSerifu.new()
	KurikaeshiSerifu.dashita(state, "A", "KariOite1", 0)
	expect(KurikaeshiSerifu.deseru(state, "B", "KariOite1", 1)).toBe(true)
	expect(KurikaeshiSerifu.deseru(state, "A", "KariOite2", 5, 10)).toBe(false)
	expect(KurikaeshiSerifu.deseru(state, "A", "KariOite2", 10, 10)).toBe(true)
	expect(KurikaeshiSerifu.yosuOf(state, "B", 1)).toEqual({ kaisu = 0, nokori = 0, zumi = {} })
	-- 新しい出撃の記録は空
	expect(KurikaeshiSerifu.deseru(KurikaeshiSerifu.new(), "A", "KariOite1", 1)).toBe(true)
end)
