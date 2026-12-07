--!strict
local Notice = require("./Notice")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function contains(text: string, word: string): boolean
	return string.find(text, word, 1, true) ~= nil
end

test(
	"非公式の表記は、非公式であること・公式と無関係であること・パラレル設定であることを書く",
	function()
		expect(#Notice.unofficial.lines).toBe(3)
		local all = Notice.unofficialTitle() .. Notice.unofficialBody()
		expect(Notice.unofficialTitle()).toBe("非公式ファンゲーム")
		expect(Notice.unofficial.lines[1]).toBe(
			"このゲームは CryptoNinja のファンが作った非公式のゲームです。"
		)
		expect(contains(all, "非公式")).toBe(true)
		expect(contains(all, "CryptoNinja 公式とは関係ありません")).toBe(true)
		expect(contains(all, "パラレル設定")).toBe(true)
	end
)

test("待機中の表示には見出しと本文がある", function()
	expect(Notice.waitingTitle()).toBe("待機中")
	expect(Notice.waitingBody()).toBe(
		"パーティーが出撃中です。ステージが終わるとロビーで合流できます。"
	)
end)
