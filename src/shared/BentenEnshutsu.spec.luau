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

test(
	"弁天のチャージ（弦波）は、前への帯（長さ 26・幅 8）に沿って大きな音の波が飛び、当たると吹き飛ばす（#489）",
	function()
		local def = BENTEN.BentenGenha
		expect(#def.Hits).toBe(1)
		local hit = def.Hits[1]
		expect(hit.Shape).toEqual({ Kind = "Line", Length = 26, Width = 8, Speed = 65 })
		expect(hit.Mitame).toBe("Otonami")
		expect(hit.Futtobi).toBe(true)
		expect(hit.Reaction).toBe("Knockback")
		-- 予兆 1.2 秒・耐える・後隙 1.1・10 秒に 1 回は今のまま
		expect(def.Charge).toBe(true)
		expect(def.YobiDosa).toBe(1.2)
		expect(def.Taeru).toBe(true)
		expect(def.Recovery).toBe(1.1)
		expect(def.Machi).toBe(10)
		expect(def.Saegirareru).toBe(true)
		-- 大きな音の波は通常の細い波より大きい（大きさは直線の幅）
		local nage = ShurikenMitame.nageOf(Kata.timelineOf(def, 1))
		expect(#nage).toBe(1)
		expect(nage[1].haba).toBe(8)
		local okii = ShurikenMitame.okisaOf("Otonami", nage[1].haba)
		local hosoi = ShurikenMitame.okisaOf("Otonami", BENTEN.BentenBachi.Hits[1].Shape.Width)
		expect(okii > hosoi).toBe(true)
		-- 飛ぶ秒は型の終わりより短い
		expect(ShurikenMitame.jikanOf(26, 65) < def.Active + def.Recovery).toBe(true)
		-- かき鳴らす手元の見た目
		local e = def.Enshutsu :: Config.KataEnshutsuDef
		expect(e.Kind).toBe("BentenGenha")
		local katachi = BentenEnshutsu.KATACHI.BentenGenha
		expect(katachi.kakinarasu).toBe(true)
		local wa = BentenEnshutsu.teWaOf(e.Kind, def)
		expect(wa > 0 and wa <= 4).toBe(true)
		expect(e.Yure > 0).toBe(true)
	end
)

test(
	"チャージのかき鳴らす回数は、溜めの間だけ KAKINARASU 秒ごとに増え、弾いた後は増えない（#489）",
	function()
		local ma = BentenEnshutsu.KAKINARASU
		expect(BentenEnshutsu.kakinarashiOf(0, 1.2)).toBe(0)
		expect(BentenEnshutsu.kakinarashiOf(ma * 0.5, 1.2)).toBe(0)
		expect(BentenEnshutsu.kakinarashiOf(ma * 1.5, 1.2)).toBe(1)
		local saigo = BentenEnshutsu.kakinarashiOf(1.2 - 1e-3, 1.2)
		expect(BentenEnshutsu.kakinarashiOf(1.2, 1.2)).toBe(saigo)
		expect(BentenEnshutsu.kakinarashiOf(3, 1.2)).toBe(saigo)
		expect(saigo).toBe(math.floor((1.2 - 1e-3) / ma))
		expect(BentenEnshutsu.kakinarashiOf(1, 0)).toBe(0)
		-- 通常 3 段はかき鳴らさない
		for _, kataId in TSUJO do
			expect(BentenEnshutsu.KATACHI[kataId].kakinarasu).toBe(false)
		end
	end
)

test(
	"弁天の乱舞は、当たり・秒・予兆を変えずに激しく弾く見た目を足す（#490）",
	function()
		local def = BENTEN.BentenRanbu
		-- 当たり・秒・予兆は今のまま（予兆の円 半径 20 が 2 秒、0.3 秒おきに 6 回、締めで吹き飛ばす）
		expect(def.YobiDosa).toBe(2)
		expect(def.Active).toBe(1.8)
		expect(def.Recovery).toBe(2)
		expect(def.MusouHatsudo).toBe(true)
		local hit = def.Hits[1]
		expect(hit.Shape).toEqual({ Kind = "Ring", Inner = 0, Radius = 20, Height = 8 })
		expect(hit.Repeat).toBe(6)
		expect(hit.Interval).toBe(0.3)
		expect(hit.Mitame).toBe(nil)
		local e = def.Enshutsu :: Config.KataEnshutsuDef
		expect(e.Kind).toBe("BentenRanbu")
		expect(BentenEnshutsu.KATACHI.BentenRanbu.ranbu).toBe(true)
		-- 揺れはほかの人物の乱舞と同じ強さの内
		expect(e.Yure >= 0.25 and e.Yure <= 0.35).toBe(true)
		-- 輪は 2 組を交互に使い回すので、1 つの輪が消えるまでの秒は当たりの間隔の 2 倍より短い（次に同じ組を使う前に消える）
		expect(e.Nobi < hit.Interval).toBe(true)
		expect(e.Nobi + e.Nokori < (hit.Interval :: number) * 2).toBe(true)
		-- 乱舞の型だけが乱舞の描き方
		for _, kataId in { "BentenBachi", "BentenKaeshi", "BentenTsurune", "BentenGenha" } do
			expect(BentenEnshutsu.KATACHI[kataId].ranbu).toBe(false)
		end
	end
)

test(
	"乱舞の輪は当たりごとに金と朱が交互で、渦は判定の内を回りながら舞い上がり、柱は判定の内（#490）",
	function()
		expect(BentenEnshutsu.waIroOf(1)).toBe(1)
		expect(BentenEnshutsu.waIroOf(2)).toBe(2)
		expect(BentenEnshutsu.waIroOf(5)).toBe(1)
		expect(BentenEnshutsu.waIroOf(6)).toBe(2)
		local hankei = 20
		for step = 0, 40 do
			local t = step * 0.05
			for index = 1, 4 do
				local u = BentenEnshutsu.uzuOf(t, index, 4, hankei)
				local r = math.sqrt(u.mae ^ 2 + u.yoko ^ 2)
				expect(r > 0 and r < hankei).toBe(true)
				expect(u.takasa >= BentenEnshutsu.UZU_SHITA and u.takasa <= BentenEnshutsu.UZU_UE).toBe(true)
			end
		end
		-- 少し後には上へ昇り、回っている
		local mae = BentenEnshutsu.uzuOf(0.1, 1, 4, hankei)
		local ato = BentenEnshutsu.uzuOf(0.3, 1, 4, hankei)
		expect(ato.takasa > mae.takasa).toBe(true)
		expect(math.abs(ato.mae - mae.mae) + math.abs(ato.yoko - mae.yoko) > 0.1).toBe(true)
		-- 同じ時刻の渦はばらける
		local hoka = BentenEnshutsu.uzuOf(0.1, 3, 4, hankei)
		expect(math.abs(hoka.mae - mae.mae) + math.abs(hoka.yoko - mae.yoko) > 0.1).toBe(true)
		local takasa, hashira = BentenEnshutsu.hashiraOf(hankei)
		expect(takasa > 0).toBe(true)
		expect(hashira > 0 and hashira < hankei).toBe(true)
		local _, chiisai = BentenEnshutsu.hashiraOf(4)
		expect(chiisai < 4).toBe(true)
	end
)

test("弁天の型の見た目の部品は、重さの上限（Config.Omosa.Buhin）まで（#490）", function()
	for _, kataId in { "BentenBachi", "BentenKaeshi", "BentenTsurune", "BentenGenha", "BentenRanbu" } do
		local def = BENTEN[kataId]
		local e = def.Enshutsu :: Config.KataEnshutsuDef
		local kazu = def.Hits[1].Repeat or 1
		local buhin = BentenEnshutsu.buhinKazuOf(e.Kind, kazu)
		expect({ kataId, buhin > 0 and buhin <= Config.Omosa.Buhin } :: { any }).toEqual({ kataId, true } :: { any })
	end
	-- 乱舞の輪は使い回すので、当たりの数で増えない
	expect(BentenEnshutsu.buhinKazuOf("BentenRanbu", 6)).toBe(BentenEnshutsu.buhinKazuOf("BentenRanbu", 12))
	expect(BentenEnshutsu.buhinKazuOf("Shiranai", 1)).toBe(0)
end)
