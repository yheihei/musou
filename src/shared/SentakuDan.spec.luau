--!strict
local SentakuDan = require("./SentakuDan")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 戦闘のサーバーのロビー（kikan）か公開ロビーの、出撃前の画面の段の並び
local function narabi(kikan: boolean, ninzu: boolean?): { SentakuDan.Dan }
	return {
		{ name = "Kikan", aru = kikan },
		{ name = "Ninzu", aru = ninzu == true },
		{ name = "Story", aru = true },
		{ name = "Stage", aru = true },
		{ name = "Character", aru = true },
		{ name = "Tokugi", aru = true, optional = true },
		{ name = "Hikei", aru = true },
		{ name = "Shutsugeki", aru = true },
	}
end

test(
	"戦闘のサーバーのロビーでは、戻る（B）でいちばん上の公開ロビーへ戻るへ届く",
	function()
		local dan = narabi(true)
		-- ストーリー（3）から前へ。人数の欄は出ていないので飛ばす
		expect(SentakuDan.tsugi(dan, 3, -1)).toBe(1)
		-- いちばん上からは、もう戻らない
		expect(SentakuDan.tsugi(dan, 1, -1)).toBe(nil)
		-- 公開ロビーへ戻るから先へ
		expect(SentakuDan.tsugi(dan, 1, 1)).toBe(3)
		expect(SentakuDan.ichiran(dan)[1]).toBe("Kikan")
	end
)

test("公開ロビーでは、公開ロビーへ戻るの段は無いものとして扱う", function()
	local dan = narabi(false)
	expect(SentakuDan.tsugi(dan, 3, -1)).toBe(nil)
	expect(SentakuDan.tsugi(dan, 0, 1)).toBe(3)
	local list = SentakuDan.ichiran(dan)
	expect(table.concat(list, ",")).toBe("Story,Stage,Character,Hikei,Shutsugeki")
	-- 人数の欄が出ていれば、そこが最初
	expect(SentakuDan.tsugi(narabi(false, true), 3, -1)).toBe(2)
	expect(SentakuDan.tsugi(narabi(true, true), 2, -1)).toBe(1)
end)

test("選ばなくてよい段は、進むときも戻るときも飛ばす", function()
	local dan = narabi(true)
	-- キャラクター（5）から秘計（7）へ。特技（6）は飛ばす
	expect(SentakuDan.tsugi(dan, 5, 1)).toBe(7)
	expect(SentakuDan.tsugi(dan, 7, -1)).toBe(5)
	-- 特技（6）から戻る
	expect(SentakuDan.tsugi(dan, 6, -1)).toBe(5)
	-- 出撃の先は無い
	expect(SentakuDan.tsugi(dan, 8, 1)).toBe(nil)
end)

test(
	"選べるボタンの無い段が続いても飛ばし、向きが 1 か -1 でなければ動かない",
	function()
		local dan: { SentakuDan.Dan } = {
			{ name = "A", aru = true },
			{ name = "B", aru = false },
			{ name = "C", aru = false },
			{ name = "D", aru = true },
		}
		expect(SentakuDan.tsugi(dan, 1, 1)).toBe(4)
		expect(SentakuDan.tsugi(dan, 4, -1)).toBe(1)
		expect(SentakuDan.tsugi(dan, 1, 0)).toBe(nil)
		expect(SentakuDan.tsugi(dan, 1, 2)).toBe(nil)
		expect(SentakuDan.tsugi({}, 0, 1)).toBe(nil)
	end
)
