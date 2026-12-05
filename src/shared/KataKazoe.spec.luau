--!strict
local Config = require("./Config")
local Kata = require("./Kata")
local KataKazoe = require("./KataKazoe")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("出し始めた型を人物ごと・型ごとに数え、ID の順に 1 行で返す", function()
	local hyo = KataKazoe.new(100)
	KataKazoe.kazoeru(hyo, "KariYui", "YuiAogi", "YuiAogi")
	KataKazoe.kazoeru(hyo, "KariRei", "ReiNagi", "ReiNagi")
	KataKazoe.kazoeru(hyo, "KariRei", "ReiKaeshi", "ReiKaeshi")
	KataKazoe.kazoeru(hyo, "KariRei", "ReiNagi", "ReiNagi")
	expect(KataKazoe.matomeOf(hyo, 160.04)).toBe(
		"byo=60.0 KariRei=ReiKaeshi:1,ReiNagi:2 KariYui=YuiAogi:1 ugokiNashi=0"
	)
end)

test(
	"骨の動きを書かなかった型（上忍の共通の型）は ! を付けて数え、ugokiNashi に合計を出す",
	function()
		local hyo = KataKazoe.new(0)
		KataKazoe.kazoeru(hyo, "KariRei", "ReiNagi", "ReiNagi")
		KataKazoe.kazoeru(hyo, "KariRei", "Kesagiri", nil)
		KataKazoe.kazoeru(hyo, "KariRei", "Kesagiri", nil)
		KataKazoe.kazoeru(hyo, "Hayate", "Senpu", nil)
		expect(KataKazoe.matomeOf(hyo, 1)).toBe("byo=1.0 Hayate=Senpu:1! KariRei=Kesagiri:2!,ReiNagi:1 ugokiNashi=3")
		expect(KataKazoe.ugokiNashiOf(hyo)).toBe(3)
	end
)

test(
	"人物を渡すと、その人物だけを渡した順に並べ、出していない人物は -。ugokiNashi も渡した人物だけ",
	function()
		local hyo = KataKazoe.new(0)
		KataKazoe.kazoeru(hyo, "KariShion", "ShionKaki", "ShionKaki")
		KataKazoe.kazoeru(hyo, "Hayate", "Senpu", nil)
		expect(KataKazoe.matomeOf(hyo, 2.5, { "KariShion", "KariAnne" })).toBe(
			"byo=2.5 KariShion=ShionKaki:1 KariAnne=- ugokiNashi=0"
		)
		expect(KataKazoe.ugokiNashiOf(hyo, { "Hayate", "Hayate" })).toBe(1)
	end
)

test("書いた骨の動きの名前が型 ID と違う型は、回数の後ろに名前を添える", function()
	local hyo = KataKazoe.new(0)
	KataKazoe.kazoeru(hyo, "KariSakuya", "SakuyaNage", "Nage")
	expect(KataKazoe.matomeOf(hyo, 0)).toBe("byo=0.0 KariSakuya=SakuyaNage:1/Nage ugokiNashi=0")
end)

test(
	"数え直すと記録が消え、数え始めた時刻が替わる。何も出していなければ秒と合計だけ",
	function()
		local hyo = KataKazoe.new(0)
		KataKazoe.kazoeru(hyo, "KariRei", "ReiNagi", "ReiNagi")
		KataKazoe.kazoeru(hyo, "KariRei", "ReiNagi", "ReiNagi")
		expect(KataKazoe.kesu(hyo, 50)).toBe(2)
		expect(KataKazoe.matomeOf(hyo, 53)).toBe("byo=3.0 ugokiNashi=0")
		-- 時計が戻っても負の秒にしない
		expect(KataKazoe.matomeOf(hyo, 40)).toBe("byo=0.0 ugokiNashi=0")
	end
)

test(
	"令・結・餡音・紫苑の型はどれも骨の動きを持ち、上忍の共通の型は持たない（数えた 1 行で見分けられる。#332）",
	function()
		local hyo = KataKazoe.new(0)
		for _, id in { "KariRei", "KariYui", "KariAnne", "KariShion" } do
			local list = Kata.listOf(false, nil, id)
			expect({ id, #list } :: { any }).toEqual({ id, 3 } :: { any })
			for _, entry in list do
				-- 人物の型は、型 ID と同じ名前の骨の動きを書く（個体の UgokiMei）
				expect({ id, entry.id, Ugoki.kataMeiOf(id, entry.id) } :: { any }).toEqual(
					{ id, entry.id, entry.id } :: { any }
				)
				KataKazoe.kazoeru(hyo, id, entry.id, Ugoki.kataMeiOf(id, entry.id))
			end
			-- 上忍の共通の型（袈裟斬り・連斬・旋風・手裏剣打ち）は骨の動きを書かないので、出していれば ! が付く
			for kataId in Config.Kata.Jonin :: { [string]: Config.KataDef } do
				expect({ id, kataId, Ugoki.kataMeiOf(id, kataId) } :: { any }).toEqual({ id, kataId, nil } :: { any })
			end
		end
		expect(KataKazoe.matomeOf(hyo, 0, { "KariRei", "KariYui", "KariAnne", "KariShion" })).toBe(
			"byo=0.0 KariRei=ReiKaeshi:1,ReiMawari:1,ReiNagi:1 KariYui=YuiAogi:1,YuiHanafubuki:1,YuiKaeshi:1"
				.. " KariAnne=AnneHarai:1,AnneKagenui:1,AnneTsuki:1 KariShion=ShionAzami:1,ShionKaeshi:1,ShionKaki:1"
				.. " ugokiNashi=0"
		)
	end
)
