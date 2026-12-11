--!strict
local BentenEnshutsu = require("./BentenEnshutsu")
local Config = require("./Config")
local Kata = require("./Kata")
local ShurikenMitame = require("./ShurikenMitame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local BENTEN = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariBenten
-- 通常 3 段（#488）
local TSUJO = { "BentenBachi", "BentenKaeshi", "BentenTsurune" }

test(
	"弁天の通常 3 段は、三味線の音の波（Otonami）が前への直線を飛ぶ当たり（#488）",
	function()
		for _, kataId in TSUJO do
			local def = BENTEN[kataId]
			expect(#def.Hits).toBe(1)
			local hit = def.Hits[1]
			expect({ kataId, hit.Shape.Kind, hit.Mitame } :: { any }).toEqual({ kataId, "Line", "Otonami" } :: { any })
			-- 間合いは中距離（前の近接 8〜9 より長く、単独で出せる型で待ちを持たない 12 まで）。直線は間合いより長い
			expect({ kataId, def.Maai } :: { any }).toEqual({ kataId, 12 } :: { any })
			expect((hit.Shape.Length :: number) > def.Maai).toBe(true)
			-- 狐火と同じく壁に遮られる
			expect(def.Saegirareru).toBe(true)
			-- 飛ぶ秒（長さ ÷ 速さ）は、弾いてから型が終わるまで（判定の間 + 後隙）より短い
			local tobu = ShurikenMitame.jikanOf(hit.Shape.Length :: number, hit.Shape.Speed :: number)
			expect(tobu < def.Active + def.Recovery).toBe(true)
			-- 飛ぶ物は 1 発で、幅が届く
			local nage = ShurikenMitame.nageOf(Kata.timelineOf(def, 1))
			expect(#nage).toBe(1)
			expect(nage[1].mitame).toBe("Otonami")
			expect(nage[1].haba).toBe(hit.Shape.Width)
		end
		-- 1・2 段目は細い波（長さ 16・幅 3.5・速さ 80）、3 段目は太い波で吹き飛ばす
		for _, kataId in { "BentenBachi", "BentenKaeshi" } do
			expect(BENTEN[kataId].Hits[1].Shape).toEqual({ Kind = "Line", Length = 16, Width = 3.5, Speed = 80 })
			expect(BENTEN[kataId].Hits[1].Futtobi).toBe(nil)
		end
		local tsurune = BENTEN.BentenTsurune.Hits[1]
		expect((tsurune.Shape.Width :: number) > (BENTEN.BentenBachi.Hits[1].Shape.Width :: number)).toBe(true)
		expect(tsurune.Futtobi).toBe(true)
		expect(tsurune.Reaction).toBe("Knockback")
		-- 3 段がつながる（続きの間合いは 1 段目より短くしない）
		expect(BENTEN.BentenBachi.Tsugi).toBe("BentenKaeshi")
		expect(BENTEN.BentenKaeshi.Tsugi).toBe("BentenTsurune")
		expect(BENTEN.BentenKaeshi.Maai >= BENTEN.BentenBachi.Maai).toBe(true)
		expect(BENTEN.BentenTsurune.Maai >= BENTEN.BentenBachi.Maai).toBe(true)
	end
)

test(
	"弾く手元の見た目は通常 3 段にあり、種類は型と同じ名前で描き手の形があり、手元の輪は帯の内（#488）",
	function()
		for _, kataId in TSUJO do
			local def = BENTEN[kataId]
			local e = def.Enshutsu :: Config.KataEnshutsuDef
			expect({ kataId, e.Kind } :: { any }).toEqual({ kataId, kataId } :: { any })
			expect(BentenEnshutsu.KATACHI[e.Kind] ~= nil).toBe(true)
			expect(e.Gamen).toBe(0)
			local wa = BentenEnshutsu.teWaOf(e.Kind, def)
			expect(wa > 0).toBe(true)
			expect(wa <= (def.Hits[1].Shape.Width :: number) / 2).toBe(true)
		end
		-- 通常 1・2 段目は揺らさず、3 段目だけ少し揺らす
		expect((BENTEN.BentenBachi.Enshutsu :: Config.KataEnshutsuDef).Yure).toBe(0)
		expect((BENTEN.BentenKaeshi.Enshutsu :: Config.KataEnshutsuDef).Yure).toBe(0)
		expect((BENTEN.BentenTsurune.Enshutsu :: Config.KataEnshutsuDef).Yure > 0).toBe(true)
		-- 直線でない型・知らない種類は 0
		expect(BentenEnshutsu.teWaOf("Shiranai", BENTEN.BentenBachi)).toBe(0)
		expect(BentenEnshutsu.habaOf(BENTEN.BentenNorito)).toBe(nil)
	end
)

test("撥の手の光は、振りかぶるにつれて濃くなり、弾く時刻で消える（#488）", function()
	expect(BentenEnshutsu.tomoshiOf(-0.1, 0.4)).toBe(0)
	expect(BentenEnshutsu.tomoshiOf(0, 0.4)).toBe(0)
	local mae = BentenEnshutsu.tomoshiOf(0.1, 0.4)
	local ato = BentenEnshutsu.tomoshiOf(0.3, 0.4)
	expect(mae > 0 and ato > mae and ato <= 1).toBe(true)
	expect(BentenEnshutsu.tomoshiOf(0.4, 0.4)).toBe(0)
	expect(BentenEnshutsu.tomoshiOf(0.1, 0)).toBe(0)
end)
