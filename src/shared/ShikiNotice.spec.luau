--!strict
local Shiki = require("./Shiki")
local ShikiNotice = require("./ShikiNotice")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function kobu(mae: number, ato: number, yosu: Shiki.KobuYosu): Shiki.Kobu
	return { gun = "Tekigun", mae = mae, ato = ato, yosu = yosu }
end

test("敵軍の士気が上がったら「敵の士気が上昇！」", function()
	local notice = ShikiNotice.ofKobu(kobu(50, 75, "Josho"))
	expect(notice).toEqual({ kind = "Josho", gun = "Tekigun" })
	expect(ShikiNotice.titleOf(notice, "Mikatagun")).toBe("敵の士気が上昇！")
	-- 上限に届いても、上がっていれば上昇
	expect(ShikiNotice.titleOf(ShikiNotice.ofKobu(kobu(80, 100, "Josho")), "Mikatagun")).toBe(
		"敵の士気が上昇！"
	)
end)

test("値が増えていなければ上昇と書かない", function()
	local saikocho = ShikiNotice.ofKobu(kobu(100, 100, "Saikocho"))
	expect(ShikiNotice.titleOf(saikocho, "Mikatagun")).toBe("敵の士気は最高潮！")
	local kawarazu = ShikiNotice.ofKobu(kobu(0, 0, "Kawarazu"))
	expect(ShikiNotice.titleOf(kawarazu, "Mikatagun")).toBe("敵の士気は低いまま")
	for _, notice in { saikocho, kawarazu } do
		expect(string.find(ShikiNotice.titleOf(notice, "Mikatagun"), "上昇", 1, true)).toBe(nil)
	end
end)

test("自分の軍の士気なら「味方」と書く", function()
	local notice: ShikiNotice.Notice = { kind = "Josho", gun = "Mikatagun" }
	expect(ShikiNotice.titleOf(notice, "Mikatagun")).toBe("味方の士気が上昇！")
end)

test("知らせの形を確かめる", function()
	for _, kind in ShikiNotice.kinds do
		expect(ShikiNotice.isNotice({ kind = kind, gun = "Tekigun" })).toBe(true)
	end
	expect(ShikiNotice.isNotice(nil)).toBe(false)
	expect(ShikiNotice.isNotice("Josho")).toBe(false)
	expect(ShikiNotice.isNotice({ kind = "Agaru", gun = "Tekigun" })).toBe(false)
	expect(ShikiNotice.isNotice({ kind = "Josho", gun = "Fuma" })).toBe(false)
	expect(ShikiNotice.isNotice({ kind = "Josho" })).toBe(false)
end)

test("今の言語が en なら、士気の知らせは英語で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(ShikiNotice.titleOf({ kind = "Josho", gun = "Tekigun" }, "Mikatagun")).toBe("Enemy morale rose!")
		expect(ShikiNotice.titleOf({ kind = "Saikocho", gun = "Mikatagun" }, "Mikatagun")).toBe(
			"Allied morale at its peak!"
		)
		expect(ShikiNotice.titleOf({ kind = "Kawarazu", gun = "Tekigun" }, "Mikatagun")).toBe("Enemy morale stays low")
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)
