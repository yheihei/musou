--!strict
local Config = require("./Config")
local GundanNotice = require("./GundanNotice")
local KaoGraphic = require("./KaoGraphic")
local TouchLayout = require("./TouchLayout")
local UchitoriMiseba = require("./UchitoriMiseba")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local JIBUN = 101

local function noticeOf(jonin: string, name: string, by: number?): GundanNotice.Notice
	return { kind = "Uchitori", name = name, gun = "Tekigun", yobihei = 0, jonin = jonin, id = `Gundan{jonin}`, by = by }
end

test("自分が倒した最終撃破だけをカットインにする", function()
	expect(UchitoriMiseba.dasuKa(noticeOf("Aun", "アウン", JIBUN), JIBUN)).toBe(true)
	-- ほかの人・人でない撃破・後から残った兵が尽きた撃破（by が無い）と、一時退避は札のまま
	expect(UchitoriMiseba.dasuKa(noticeOf("Aun", "アウン", 202), JIBUN)).toBe(false)
	expect(UchitoriMiseba.dasuKa(noticeOf("Aun", "アウン"), JIBUN)).toBe(false)
	local taihi = noticeOf("Aun", "アウン", JIBUN)
	taihi.kind = "Taihi"
	expect(UchitoriMiseba.dasuKa(taihi, JIBUN)).toBe(false)
end)

test("名を隠している将と、顔の絵の無い上忍は顔を出さない", function()
	expect(UchitoriMiseba.kaoOf("Aun")).toBe(KaoGraphic.imageOf("Aun", "Kumon"))
	expect(KaoGraphic.imageOf("KariGoko", "Kumon") ~= nil).toBe(true)
	expect(UchitoriMiseba.kaoOf("KariGoko")).toBe(nil)
	expect(UchitoriMiseba.kaoOf("Inai")).toBe(nil)
	expect(UchitoriMiseba.kaoOf(nil)).toBe(nil)
end)

test("続けての撃破は 1 枚にまとめ、名を並べて顔を最後の 1 人にする", function()
	local byo = Config.UchitoriEnshutsu.MatomeByo
	local mae = UchitoriMiseba.matomeru(nil, noticeOf("Aun", "アウン", JIBUN), 10)
	local matome, fueta = UchitoriMiseba.matomeru(mae, noticeOf("Atoza", "アトザ", JIBUN), 10 + byo)
	expect(fueta).toBe(true)
	expect(matome.jonin).toBe("Atoza")
	expect(UchitoriMiseba.naOf(matome)).toBe("アウン・アトザ")
	-- 同じ将の 2 回目（軍団 ID の無い決着の首領も）は増やさない
	local shuryo = noticeOf("Atoza", "アトザ")
	shuryo.id = nil
	expect(UchitoriMiseba.haitteruKa(matome, shuryo)).toBe(true)
	expect(UchitoriMiseba.haitteruKa(matome, noticeOf("Karma", "カルマ"))).toBe(false)
	local onaji, mata = UchitoriMiseba.matomeru(matome, shuryo, 10 + byo)
	expect(mata).toBe(false)
	expect(UchitoriMiseba.naOf(onaji)).toBe("アウン・アトザ")
	-- 間が空いたら新しい 1 枚
	local atarashii = UchitoriMiseba.matomeru(matome, noticeOf("Karma", "カルマ", JIBUN), 10 + byo * 2 + 0.1)
	expect(UchitoriMiseba.naOf(atarashii)).toBe("カルマ")
end)

test("名だけで人数が分からない時は、人数を添える", function()
	local onaji: UchitoriMiseba.Matome? = nil
	for index = 1, 2 do
		onaji = UchitoriMiseba.matomeru(onaji, noticeOf(`Jonin{index}`, "上忍", JIBUN), 0)
	end
	expect(UchitoriMiseba.naOf(onaji :: UchitoriMiseba.Matome)).toBe("上忍 ×2")
	local ooi: UchitoriMiseba.Matome? = nil
	for index = 1, 4 do
		ooi = UchitoriMiseba.matomeru(ooi, noticeOf(`Jonin{index}`, `上忍{index}`, JIBUN), 0)
	end
	expect(UchitoriMiseba.naOf(ooi :: UchitoriMiseba.Matome)).toBe("上忍1・上忍2・上忍3 ×4")
end)

test(
	"ほかの部品に重ねず、画面の真ん中より上に置く。名が読めない大きさでは置かない",
	function()
		local ue: TouchLayout.Rect = { x = 300, y = 0, width = 500, height = 70 }
		local migi: TouchLayout.Rect = { x = 1000, y = 90, width = 200, height = 200 }
		local futsu = assert(UchitoriMiseba.okibaOf(1280, 720, { ue, migi }, 8, 16, 1, 1), "置けない")
		for _, o in { ue, migi } do
			expect(TouchLayout.overlaps(UchitoriMiseba.obiOf(futsu), o)).toBe(false)
			expect(TouchLayout.overlaps(UchitoriMiseba.kaoHaniOf(futsu), o)).toBe(false)
		end
		local obi = UchitoriMiseba.obiOf(futsu)
		expect(obi.y + obi.height <= 720 * Config.Sumiobi.Soko + 1e-6).toBe(true)
		-- 首領の版は高く、長さは画面をはみ出さない
		local shuryo = assert(UchitoriMiseba.okibaOf(1280, 720, {}, 8, 16, 1, 1.3), "置けない")
		expect(UchitoriMiseba.obiOf(shuryo).height > obi.height).toBe(true)
		expect(UchitoriMiseba.obiOf(shuryo).width <= 1280 - 16).toBe(true)
		-- 上の半分が塞がっている画面
		local fusagari: TouchLayout.Rect = { x = 0, y = 0, width = 1280, height = 380 }
		expect(UchitoriMiseba.okibaOf(1280, 720, { fusagari }, 8, 16, 1, 1)).toBe(nil)
	end
)

test("どの出し方でも、消え始める前に名が出きる", function()
	for _, kiki in { false, true } do
		for _, keigen in { false, true } do
			local kata = UchitoriMiseba.kataOf(kiki, keigen)
			local hold, zentai = UchitoriMiseba.jikanOf(kiki)
			expect(UchitoriMiseba.jotaiOf(hold - 0.3, hold, kata).na).toBe(1)
			expect(UchitoriMiseba.jotaiOf(hold, hold, kata).koi).toBe(1)
			expect(UchitoriMiseba.jotaiOf(zentai, hold, kata).mieru).toBe(false)
			-- 一閃の後にまとめたら、一閃の前へ戻して流し直す（演出の軽減は動かさない）
			local tsuzuki = UchitoriMiseba.tsuzukiOf(hold, kata)
			expect(tsuzuki < hold).toBe(true)
			expect(UchitoriMiseba.jotaiOf(tsuzuki, hold, kata, true).wareta).toBe(false)
		end
	end
end)
