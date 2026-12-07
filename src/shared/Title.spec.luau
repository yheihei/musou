--!strict
local Kanki = require("./Kanki")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")
local Title = require("./Title")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("タイトルは日本語と英語の両方がある", function()
	expect(Title.midashi()).toBe("クリプト忍者バトルロイヤル")
	-- 日本語の画面は、英語の題を副題に出す
	expect(Title.fukudai()).toBe("CryptoNinja: 1000 Slash")
	-- 英語の画面は、題が英語の題なので副題を出さない
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(Title.midashi()).toBe("CryptoNinja: 1000 Slash")
		expect(Title.fukudai()).toBe(nil)
	end)
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)

test("PartyState が届く前とロビーのフェーズでは、タイトル画面を出せる", function()
	expect(Title.canShow(nil, true)).toBe(true)
	expect(Title.canShow(nil, false)).toBe(true)
	expect(Title.canShow("Lobby", true)).toBe(true)
	expect(Title.canShow("Lobby", false)).toBe(true)
end)

test(
	"ロビー以外のフェーズでは、出撃メンバーには出さず、待機中の人とパーティーにいない人には出せる",
	function()
		for _, phase in RemoteSchema.phases do
			if phase ~= "Lobby" then
				expect(Title.canShow(phase, true)).toBe(false)
				expect(Title.canShow(phase, false)).toBe(true)
			end
		end
	end
)

test("歓声を使う間だけ、タイトル画面に OtoLogic のクレジットを出す", function()
	expect(Title.creditsOf(false)).toEqual({})
	expect(Title.creditsOf(true)).toEqual({ "効果音：OtoLogic（CC BY 4.0）／一部編集" })
	-- 歓声の素材を登録したので出す（Config の Kanki 節の Id を nil に戻すと出さない）
	expect(Title.creditsOf(Kanki.isToroku())).toEqual({ "効果音：OtoLogic（CC BY 4.0）／一部編集" })
end)
