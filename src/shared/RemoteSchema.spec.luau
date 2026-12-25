--!strict
local RemoteSchema = require("./RemoteSchema")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("C→S の Remote にはすべて検証関数がある", function()
	for _, name in RemoteSchema.clientToServer do
		expect(type((RemoteSchema.validate :: any)[name])).toBe("function")
	end
end)

test("ID は英数字と _ の1文字以上、上限の長さまで受け付ける", function()
	expect(RemoteSchema.isId("Iga1")).toBe(true)
	expect(RemoteSchema.isId("KanaOni")).toBe(true)
	expect(RemoteSchema.isId(string.rep("a", RemoteSchema.MAX_ID_LENGTH))).toBe(true)
end)

test("ID の型違い・空・長すぎる文字列・記号入りを拒否する", function()
	expect(RemoteSchema.isId(nil)).toBe(false)
	expect(RemoteSchema.isId(1)).toBe(false)
	expect(RemoteSchema.isId({ "Iga1" })).toBe(false)
	expect(RemoteSchema.isId("")).toBe(false)
	expect(RemoteSchema.isId(string.rep("a", RemoteSchema.MAX_ID_LENGTH + 1))).toBe(false)
	expect(RemoteSchema.isId("Iga 1")).toBe(false)
	expect(RemoteSchema.isId("../Iga1")).toBe(false)
end)

test("SelectStory・SelectStage・SelectCharacter は ID を1つ受け取る", function()
	expect(RemoteSchema.validate.SelectStory("Koga")).toBe(true)
	expect(RemoteSchema.validate.SelectStory()).toBe(false)
	expect(RemoteSchema.validate.SelectStory(42)).toBe(false)
	expect(RemoteSchema.validate.SelectStage("Iga1")).toBe(true)
	expect(RemoteSchema.validate.SelectStage()).toBe(false)
	expect(RemoteSchema.validate.SelectCharacter("Jin")).toBe(true)
	expect(RemoteSchema.validate.SelectCharacter(42)).toBe(false)
end)

test("SetKumiJogen は 1 からの整数だけを受け取る", function()
	expect(RemoteSchema.validate.SetKumiJogen(1)).toBe(true)
	expect(RemoteSchema.validate.SetKumiJogen(4)).toBe(true)
	expect(RemoteSchema.validate.SetKumiJogen(RemoteSchema.MAX_JOGEN)).toBe(true)
	expect(RemoteSchema.validate.SetKumiJogen(RemoteSchema.MAX_JOGEN + 1)).toBe(false)
	expect(RemoteSchema.validate.SetKumiJogen(0)).toBe(false)
	expect(RemoteSchema.validate.SetKumiJogen(1.5)).toBe(false)
	expect(RemoteSchema.validate.SetKumiJogen("2")).toBe(false)
	expect(RemoteSchema.validate.SetKumiJogen(nil)).toBe(false)
	expect(RemoteSchema.validate.SetKumiJogen(0 / 0)).toBe(false)
end)

test("SelectHikei は秘計 ID と真偽値を受け取り、欠けたら拒否する", function()
	expect(RemoteSchema.validate.SelectHikei("Fukuhei", true)).toBe(true)
	expect(RemoteSchema.validate.SelectHikei("Fukuhei", false)).toBe(true)
	expect(RemoteSchema.validate.SelectHikei("Fukuhei")).toBe(false)
	expect(RemoteSchema.validate.SelectHikei("Fukuhei", "true")).toBe(false)
	expect(RemoteSchema.validate.SelectHikei(nil, true)).toBe(false)
end)

test("LearnTokugi はキャラクター ID と特技 ID を受け取り、欠けたら拒否する", function()
	expect(RemoteSchema.validate.LearnTokugi("Jin", "Goriki1")).toBe(true)
	expect(RemoteSchema.validate.LearnTokugi("Jin")).toBe(false)
	expect(RemoteSchema.validate.LearnTokugi(nil, "Goriki1")).toBe(false)
	expect(RemoteSchema.validate.LearnTokugi("Jin", 1)).toBe(false)
	expect(RemoteSchema.validate.LearnTokugi("Jin", "Goriki 1")).toBe(false)
end)

local function expectUnique(list: { any })
	local seen = {}
	for _, value in list do
		expect(seen[value]).toBe(nil)
		seen[value] = true
	end
end

test(
	"撃破の中身と決着の首領は、形の違う値と欄の無い古い形を nil にする（#635）",
	function()
		local shosai = { shurui = "Saishu", jonin = "Aun", by = 101 }
		expect(RemoteSchema.gekihaShosaiOf(shosai)).toBe(shosai)
		expect(RemoteSchema.gekihaShosaiOf({ shurui = "Taihi", jonin = "Aun" }) ~= nil).toBe(true)
		expect(RemoteSchema.gekihaShosaiOf(nil)).toBe(nil)
		expect(RemoteSchema.gekihaShosaiOf({ shurui = "Shiranai", jonin = "Aun" })).toBe(nil)
		expect(RemoteSchema.gekihaShosaiOf({ shurui = "Saishu", jonin = "Aun", by = "101" })).toBe(nil)
		local enshutsu: RemoteSchema.KetchakuEnshutsu = {
			victory = true,
			title = "",
			serifuSeconds = 1,
			yoinSeconds = 1,
			reason = "TekigunShuryoGekiha",
			shuryo = { id = "Atoza", name = "アトザ", by = 101 },
		}
		expect(RemoteSchema.ketchakuShuryoOf(enshutsu)).toBe(enshutsu.shuryo)
		-- ほかの理由・飛ばして送り直したもの・欄の無い古い形では見せない
		enshutsu.reason = "TekigunHonjinSeiatsu"
		expect(RemoteSchema.ketchakuShuryoOf(enshutsu)).toBe(nil)
		enshutsu.reason = "TekigunShuryoGekiha"
		enshutsu.tobashi = true
		expect(RemoteSchema.ketchakuShuryoOf(enshutsu)).toBe(nil)
		expect(RemoteSchema.ketchakuShuryoOf({ victory = true, title = "", serifuSeconds = 1, yoinSeconds = 1 })).toBe(
			nil
		)
	end
)

test("列挙の値は重ならない", function()
	expectUnique(RemoteSchema.phases)
	expectUnique(RemoteSchema.hyojo)
	expectUnique(RemoteSchema.rejectReasons)
	expectUnique(RemoteSchema.resultReasons)
end)
