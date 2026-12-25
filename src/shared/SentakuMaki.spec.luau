--!strict
local SentakuMaki = require("./SentakuMaki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local NINZU, HEN, SENJO, CHARA, NINKEI =
	SentakuMaki.NINZU, SentakuMaki.HEN, SentakuMaki.SENJO, SentakuMaki.CHARA, SentakuMaki.NINKEI

local function yosu(leader: boolean, stage: boolean, chara: boolean, ninzu: boolean?): SentakuMaki.Yosu
	return { leader = leader, ninzu = ninzu == true, stage = stage, chara = chara }
end

test(
	"最初の画面は、前回の選択が残っていても、人数・シナリオ・キャラの順で決まる",
	function()
		expect(SentakuMaki.saishoOf(yosu(true, true, true, true))).toBe(NINZU)
		expect(SentakuMaki.saishoOf(yosu(true, true, true))).toBe(HEN)
		expect(SentakuMaki.saishoOf(yosu(false, true, true))).toBe(CHARA)
	end
)

test("今の選択のまま進めるのは、選ぶものが決まっている時だけ", function()
	expect(SentakuMaki.tsugiOf(NINZU, yosu(true, false, false, true))).toBe(HEN)
	expect(SentakuMaki.tsugiOf(HEN, yosu(true, false, false))).toBe(SENJO)
	expect(SentakuMaki.tsugiOf(SENJO, yosu(true, false, false))).toBe(nil)
	expect(SentakuMaki.tsugiOf(SENJO, yosu(true, true, false))).toBe(CHARA)
	expect(SentakuMaki.tsugiOf(CHARA, yosu(true, true, true))).toBe(nil)
	expect(SentakuMaki.tsugiOf(NINKEI, yosu(true, true, true))).toBe(CHARA)
end)

test("戻る先は 1 つ前の画面で、最初の画面では閉じる", function()
	expect(SentakuMaki.maeOf(NINKEI, yosu(true, true, true))).toBe(CHARA)
	expect(SentakuMaki.maeOf(SENJO, yosu(true, true, true))).toBe(HEN)
	expect(SentakuMaki.maeOf(HEN, yosu(true, true, true, true))).toBe(NINZU)
	expect(SentakuMaki.maeOf(HEN, yosu(true, true, true))).toBe(nil)
	expect(SentakuMaki.maeOf(CHARA, yosu(false, true, true))).toBe(nil)
end)

test("届いた選択で居られなくなった画面からは、選び直す画面へ戻す", function()
	expect(SentakuMaki.awaseru(NINKEI, yosu(true, true, false))).toBe(CHARA)
	expect(SentakuMaki.awaseru(CHARA, yosu(true, false, false))).toBe(SENJO)
	expect(SentakuMaki.awaseru(NINZU, yosu(true, false, false, true))).toBe(NINZU)
	-- リーダーでなくなったら、ステージの画面から外す
	expect(SentakuMaki.awaseru(SENJO, yosu(false, true, false))).toBe(CHARA)
	-- 仲間は、ステージが決まる前もキャラの画面に居る
	expect(SentakuMaki.awaseru(CHARA, yosu(false, false, false))).toBe(CHARA)
end)

test("大きい画面は Pc、縮めると字か押せる部品が下限を割る画面は Tab", function()
	expect(SentakuMaki.haichiOf(1366, 710, false).kata).toBe("Pc")
	expect(SentakuMaki.haichiOf(1920, 1022, false).kata).toBe("Pc")
	expect(SentakuMaki.haichiOf(740, 360, true).kata).toBe("Tab")
	expect(SentakuMaki.haichiOf(1180, 762, true).kata).toBe("Tab")
end)

test("ステージの札は、何枚でも見出しの下に収まり、重ならない", function()
	for _, ookisa in { { 1366, 710 }, { 1700, 760 }, { 740, 360 }, { 1024, 720 } } do
		local s = SentakuMaki.sunpoOf(SentakuMaki.haichiOf(ookisa[1], ookisa[2], false), 0)
		for kazu = 1, 6 do
			local list = SentakuMaki.stageNarabi(s, kazu)
			expect(#list).toBe(kazu)
			for index, r in list do
				expect(r.x >= s.x - 0.01 and r.x + r.width <= s.w - s.x + 0.01).toBe(true)
				expect(r.y >= s.atama and r.y + r.height <= s.h).toBe(true)
				for ato = index + 1, kazu do
					local q = list[ato]
					local hanareru = q.x >= r.x + r.width or r.x >= q.x + q.width or q.y >= r.y + r.height
					expect(hanareru).toBe(true)
				end
			end
		end
	end
end)

test("キャラと忍計の札は、下の帯に掛からない", function()
	for _, ookisa in { { 1366, 710 }, { 1700, 760 }, { 740, 360 }, { 1024, 720 } } do
		for _, amari in { 0, 74 } do
			local s = SentakuMaki.sunpoOf(SentakuMaki.haichiOf(ookisa[1], ookisa[2], false), amari)
			local obi = SentakuMaki.obiNarabi(s).ninkei
			expect(obi.y + obi.height <= s.h).toBe(true)
			for _, r in SentakuMaki.charaNarabi(s, 4, 0.54).fuda do
				expect(r.height > 0 and r.y + r.height <= obi.y).toBe(true)
			end
			for _, retsu in SentakuMaki.ninkeiNarabi(s, 3, 3, 3).fuda do
				expect(retsu[3].height > 0 and retsu[3].y + retsu[3].height <= obi.y).toBe(true)
			end
		end
	end
end)
