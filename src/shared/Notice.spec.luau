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

test(
	"ロビーと戦闘中の左上の札は見出しの 1 行だけで、本文の 3 行はタイトル画面と出撃前の画面の下の帯に出す（#422 の PM判断 2026-12-08）",
	function()
		local function yomu(path: string): string
			local source = testkit.readFile(path)
			if source == nil then
				error(`{path} が無い`, 0)
			end
			return source :: string
		end
		-- 左上の札（NoticeController）は見出しだけを引き、本文の行を読まない
		local fuda = yomu("src/client/Controllers/NoticeController.luau")
		expect(contains(fuda, "MojiBun = Notice.unofficialTitle")).toBe(true)
		expect(contains(fuda, "Notice.unofficial.lines")).toBe(false)
		expect(contains(fuda, "Notice.unofficialBody")).toBe(false)
		-- タイトル画面（#148）は見出しと本文の 3 行のまま
		local title = yomu("src/client/Controllers/TitleController.luau")
		expect(contains(title, "MojiBun = Notice.unofficialTitle")).toBe(true)
		expect(contains(title, "for index in Notice.unofficial.lines do")).toBe(true)
		-- 出撃前の画面の下の帯も見出しと本文のまま
		local obi = yomu("src/client/Selection/ZenmenObi.luau")
		expect(contains(obi, "MojiBun = Notice.unofficialTitle")).toBe(true)
		expect(contains(obi, "MojiBun = Notice.unofficialBody")).toBe(true)
	end
)

test("待機中の表示には見出しと本文がある", function()
	expect(Notice.waitingTitle()).toBe("待機中")
	expect(Notice.waitingBody()).toBe(
		"パーティーが出撃中です。ステージが終わるとロビーで合流できます。"
	)
end)
