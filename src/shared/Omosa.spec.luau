--!strict
local Config = require("./Config")
local Kata = require("./Kata")
local Omosa = require("./Omosa")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 伊賀3 の甲賀の敵将 5 人（#294〜#298。於兎・宇迦・おえん・コンガ・イズナ）のキャラクター ID
local KOGA = { "KariOto", "KariUka", "KariOen", "KariKogaBan2", "KariKogaBan4" }

local JOGEN: Config.OmosaSection = { Ms = 2, Buhin = 120, KakuByo = 0.5, OkimonoKumu = 1 }

test(
	"上限は 1 フレーム 2 ms・部品 120（#317 の仮の値）。Attribute は 0.5 秒ごとに書き直す。置物は 1 フレームに 1 つ組む",
	function()
		expect(Config.Omosa).toEqual({ Ms = 2, Buhin = 120, KakuByo = 0.5, OkimonoKumu = 1 })
	end
)

test("足した分の無いフレームは閉じない（記録は変わらない）", function()
	local kiroku = Omosa.atarashii()
	local tojita, kawatta = Omosa.shimeru(kiroku)
	expect(tojita).toBe(false)
	expect(kawatta).toBe(false)
	expect(kiroku.frame).toBe(0)
end)

test("1 フレームに足した部品の数と ms を合わせて、最大と合計を記録する", function()
	local kiroku = Omosa.atarashii()
	-- 1 フレーム目: 描き手が 2 回呼ばれて部品 30 と 50（合わせて 80）、1.2 ms
	Omosa.tasu(kiroku, 0, 30)
	Omosa.tasu(kiroku, 0, 50)
	Omosa.tasu(kiroku, 1.2, 0)
	local tojita, kawatta = Omosa.shimeru(kiroku)
	expect(tojita).toBe(true)
	expect(kawatta).toBe(true)
	expect(kiroku.buhin).toBe(80)
	expect(kiroku.msTsukuru).toBeNear(1.2)
	expect(kiroku.msUgoku).toBe(0)
	-- 2 フレーム目: 作らずに動かすだけで 0.4 ms
	Omosa.tasu(kiroku, 0.4, 0)
	tojita, kawatta = Omosa.shimeru(kiroku)
	expect(tojita).toBe(true)
	expect(kawatta).toBe(true)
	expect(kiroku.msUgoku).toBeNear(0.4)
	-- 3 フレーム目: 部品 10 を 0.5 ms。最大はどれも変わらない
	Omosa.tasu(kiroku, 0.5, 10)
	tojita, kawatta = Omosa.shimeru(kiroku)
	expect(tojita).toBe(true)
	expect(kawatta).toBe(false)
	expect(kiroku.buhin).toBe(80)
	expect(kiroku.buhinGokei).toBe(90)
	expect(kiroku.frame).toBe(3)
	expect(kiroku.msGokei).toBeNear(2.1)
	expect(Omosa.msOf(kiroku)).toBeNear(1.2)
	expect(Omosa.heikinOf(kiroku)).toBeNear(0.7)
	-- 閉じた後は、次に足すまで閉じない
	expect((Omosa.shimeru(kiroku))).toBe(false)
	expect(kiroku.frame).toBe(3)
end)

test(
	"ms の 0 を足しただけのフレームも 1 フレームに数える（型が動いていたフレーム）",
	function()
		local kiroku = Omosa.atarashii()
		Omosa.tasu(kiroku, 0, 0)
		expect((Omosa.shimeru(kiroku))).toBe(true)
		expect(kiroku.frame).toBe(1)
		expect(Omosa.heikinOf(Omosa.atarashii())).toBe(0)
	end
)

test("上限を超えたものを返す（上限と同じ値は超えていない）", function()
	local kiroku = Omosa.atarashii()
	Omosa.tasu(kiroku, 2, 120)
	Omosa.shimeru(kiroku)
	expect(Omosa.koetaOf(kiroku, JOGEN)).toBe("")
	Omosa.tasu(kiroku, 0, 121)
	Omosa.shimeru(kiroku)
	expect(Omosa.koetaOf(kiroku, JOGEN)).toBe("Buhin")
	-- 作らなかったフレームの ms も上限と比べる
	Omosa.tasu(kiroku, 2.5, 0)
	Omosa.shimeru(kiroku)
	expect(Omosa.koetaOf(kiroku, JOGEN)).toBe("Buhin,Ms")
	local ms = Omosa.atarashii()
	Omosa.tasu(ms, 3, 5)
	Omosa.shimeru(ms)
	expect(Omosa.koetaOf(ms, JOGEN)).toBe("Ms")
	-- 省けば Config の上限
	expect(Omosa.koetaOf(ms)).toBe("Ms")
end)

test("消すと 0 へ戻る（同じ表のまま）", function()
	local kiroku = Omosa.atarashii()
	Omosa.tasu(kiroku, 1, 3)
	Omosa.shimeru(kiroku)
	Omosa.tasu(kiroku, 1, 3)
	Omosa.kesu(kiroku)
	expect(kiroku).toEqual(Omosa.atarashii())
end)

test("Attribute の名前は頭 mae の後ろに付け、ASCII だけ", function()
	local kiroku = Omosa.atarashii()
	Omosa.tasu(kiroku, 2.5, 130)
	Omosa.shimeru(kiroku)
	Omosa.tasu(kiroku, 0.3, 0)
	Omosa.shimeru(kiroku)
	expect(Omosa.attributesOf(kiroku, nil, JOGEN) :: any).toEqual({
		Buhin = 130,
		BuhinGokei = 130,
		Ms = 2.5,
		MsTsukuru = 2.5,
		MsUgoku = 0.3,
		MsGokei = 2.8,
		Frame = 2,
		Koeta = "Buhin,Ms",
	})
	local names: { string } = {}
	for name in Omosa.attributesOf(kiroku, "OmosaKumu", JOGEN) do
		expect(string.match(name, "^[%w_]+$") ~= nil).toBe(true)
		expect(string.sub(name, 1, 9)).toBe("OmosaKumu")
		table.insert(names, name)
	end
	expect(#names).toBe(8)
	for _, name in { Omosa.FOLDER, Omosa.KESU } do
		expect(string.match(name, "^[%w_]+$") ~= nil).toBe(true)
	end
end)

test(
	"出す順は、見た目のある型のうちほかの型の続きでない型。続きは先頭からたどる",
	function()
		local enshutsu = { Kind = "X" } :: any
		local kouho: { Omosa.Kouho } = {
			{ id = "C", def = { Enshutsu = enshutsu } :: any },
			{ id = "A", def = { Enshutsu = enshutsu, Tsugi = "B" } :: any },
			{ id = "B", def = { Enshutsu = enshutsu, Tsugi = "C" } :: any },
			{ id = "D", def = { Enshutsu = enshutsu } :: any },
			-- 見た目の無い型は測らない
			{ id = "E", def = {} :: any },
			-- 自分へ戻る続きは 1 回で止める
			{ id = "F", def = { Enshutsu = enshutsu, Tsugi = "F" } :: any },
		}
		expect(Omosa.dasuJunOf(kouho)).toEqual({ "A", "D" })
		expect(Omosa.tsuzukiOf(kouho, "A")).toEqual({ "A", "B", "C" })
		expect(Omosa.tsuzukiOf(kouho, "D")).toEqual({ "D" })
		expect(Omosa.tsuzukiOf(kouho, "F")).toEqual({ "F" })
		expect(Omosa.tsuzukiOf(kouho, "Z")).toEqual({})
	end
)

test(
	"甲賀の敵将 5 人は、出す順の型とその続きで、見た目のある型（通常 3・チャージ・乱舞）を 1 回ずつ全部出す",
	function()
		for _, id in KOGA do
			local list = Kata.listOf(false, nil, id)
			local kouho: { Omosa.Kouho } = {}
			local aru: { string } = {}
			for _, entry in list do
				table.insert(kouho, { id = entry.id, def = entry.def })
				if entry.def.Enshutsu then
					table.insert(aru, entry.id)
				end
			end
			expect(#aru).toBe(5)
			local deru: { string } = {}
			for _, kataId in Omosa.dasuJunOf(kouho) do
				for _, tsuzuki in Omosa.tsuzukiOf(kouho, kataId) do
					expect(table.find(deru, tsuzuki)).toBe(nil)
					table.insert(deru, tsuzuki)
				end
			end
			table.sort(aru)
			table.sort(deru)
			expect(deru).toEqual(aru)
			-- 通常は 1 段目からの続きで出るので、出す順は 通常 1・チャージ・乱舞 の 3 つ
			expect(#Omosa.dasuJunOf(kouho)).toBe(3)
		end
	end
)
