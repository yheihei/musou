--!strict
local Config = require("./Config")
local IchiyaEnshutsu = require("./IchiyaEnshutsu")
local KataEnshutsu = require("./KataEnshutsu")
local MojiKaku = require("./MojiKaku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

local ICHIYA = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariIchiya
-- 字の画の見た目を足した型（#486）
local KATA = { "IchiyaHarai", "IchiyaHane", "IchiyaHitofude" }

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	return ICHIYA[kataId].Enshutsu :: Config.KataEnshutsuDef
end

test("イチヤの型の判定・威力・秒・予兆は、字の画を足す前のまま（#486）", function()
	local function hantei(def: Config.KataDef): { any }
		local hit = def.Hits[1]
		local shape = hit.Shape :: any
		return {
			#def.Hits,
			shape.Kind,
			shape.Range or shape.Radius or shape.Length,
			shape.Width or shape.Angle,
			shape.Speed,
			hit.Power,
			hit.Reaction,
			def.YobiDosa,
			def.Active,
			def.Recovery,
			def.Tsugi,
		}
	end
	expect(hantei(ICHIYA.IchiyaHarai)).toEqual({ 1, "Box", 8, 6, nil, 1, "Flinch", 0.4, 0.1, 0.25, "IchiyaHane" })
	expect(hantei(ICHIYA.IchiyaHane)).toEqual({
		1,
		"Sector",
		10,
		100,
		nil,
		1.1,
		"Flinch",
		0.35,
		0.1,
		0.3,
		"IchiyaHitofude",
	})
	expect(hantei(ICHIYA.IchiyaHitofude)).toEqual({ 1, "Line", 18, 4, 120, 1.2, "Knockback", 0.6, 0.1, 0.9, nil })
end)

test(
	"通常 3 段の見た目は、種類が型と同じ名前で、字は表にあり、色は 0〜255 の 3 つ",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			expect(e.Kind).toBe(kataId)
			expect(IchiyaEnshutsu.KATACHI[e.Kind] ~= nil).toBe(true)
			local ji = IchiyaEnshutsu.jiOf(e, 1)
			expect(ji).toBe("力")
			expect(MojiKaku.kakuOf(ji) ~= nil).toBe(true)
			local nami = e.IroNami :: { { number } }
			expect(#nami).toBe(7)
			for _, iro in { e.Iro, e.Iro2, table.unpack(nami) } do
				expect(#iro).toBe(3)
				for _, value in iro do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
			-- 画は振った瞬間に宙に残り、0.3〜0.5 秒で薄れる
			local nagasa = KataEnshutsu.nagasaOf(e)
			expect(nagasa >= 0.3 and nagasa <= 0.5).toBe(true)
		end
		-- 1 段目は横の 1 画、2 段目は縦の撥ねの 2 画、3 段目は字の全部（4 画）
		local function kazu(kataId: string): number
			local katachi = IchiyaEnshutsu.KATACHI[kataId]
			return #(IchiyaEnshutsu.kakuOf(katachi, "力") :: { MojiKaku.Kaku })
		end
		expect(kazu("IchiyaHarai")).toBe(1)
		expect(kazu("IchiyaHane")).toBe(2)
		expect(kazu("IchiyaHitofude")).toBe(4)
		-- 3 段目は予備動作で書いて当たりで走る
		expect(IchiyaEnshutsu.KATACHI.IchiyaHitofude.kakuMae).toBe(true)
		expect(IchiyaEnshutsu.KATACHI.IchiyaHitofude.hashiru).toBe(true)
	end
)

test(
	"字の画は判定の形の中に出る（箱は幅と前の長さ、扇は半径と開き、直線は幅と長さ）。高さは下忍の頭の上あたり",
	function()
		for _, kataId in KATA do
			local def = ICHIYA[kataId]
			local e = enshutsuOf(kataId)
			local katachi = IchiyaEnshutsu.KATACHI[e.Kind]
			local ji = IchiyaEnshutsu.jiOf(e, 1) :: string
			local yoko, shita, ue = IchiyaEnshutsu.hirogariOf(katachi, ji)
			expect(shita >= 2.8 and ue <= 6.4).toBe(true)
			local shape = def.Hits[1].Shape :: any
			local han = IchiyaEnshutsu.FUTOSA / 2
			-- 字の面の前の距離（走る字は始めと止まる所）
			local maeList = { katachi.mae, IchiyaEnshutsu.hashiruOf(katachi, def, 10) }
			for _, mae in maeList do
				if shape.Kind == "Box" then
					expect(mae - han >= 0 and mae + han <= shape.Range).toBe(true)
					expect(yoko <= shape.Width / 2).toBe(true)
				elseif shape.Kind == "Sector" then
					local hashi = math.sqrt((mae + han) ^ 2 + yoko ^ 2)
					expect(hashi <= shape.Radius).toBe(true)
					expect(math.deg(math.atan2(yoko, mae - han)) <= shape.Angle / 2).toBe(true)
				elseif shape.Kind == "Line" then
					expect(mae - han >= 0 and mae + han <= shape.Length).toBe(true)
					expect(yoko <= shape.Width / 2).toBe(true)
				else
					error(`形 {shape.Kind}`)
				end
			end
		end
	end
)

test(
	"3 段目の字は、当たりから判定の直線の速さで前へ走り、端の手前で止まる（直線の当たりが届く秒と同じ）",
	function()
		local def = ICHIYA.IchiyaHitofude
		local katachi = IchiyaEnshutsu.KATACHI.IchiyaHitofude
		local shape = def.Hits[1].Shape :: any
		chikai(IchiyaEnshutsu.hashiruOf(katachi, def, 0), katachi.mae)
		chikai(IchiyaEnshutsu.hashiruOf(katachi, def, 0.05), katachi.mae + shape.Speed * 0.05)
		local byo = IchiyaEnshutsu.hashiruByoOf(katachi, def)
		chikai(byo, (shape.Length - 0.5 - katachi.mae) / shape.Speed)
		chikai(IchiyaEnshutsu.hashiruOf(katachi, def, byo + 1), shape.Length - 0.5)
		-- 走る秒は見た目の Nobi と同じくらい（Nobi の後に薄れる）
		expect(math.abs(byo - enshutsuOf("IchiyaHitofude").Nobi) < 0.01).toBe(true)
		-- 走らない型は動かない
		local harai = IchiyaEnshutsu.KATACHI.IchiyaHarai
		chikai(IchiyaEnshutsu.hashiruOf(harai, ICHIYA.IchiyaHarai, 1), harai.mae)
		chikai(IchiyaEnshutsu.hashiruByoOf(harai, ICHIYA.IchiyaHarai), 0)
	end
)

test(
	"書く画は、書く画の枠の真ん中が字の真ん中に来るように寄せ、前から読む向き（横を裏返す）に置く",
	function()
		local katachi = IchiyaEnshutsu.KATACHI.IchiyaHarai
		local list = IchiyaEnshutsu.kakuOf(katachi, "力") :: { MojiKaku.Kaku }
		chikai(list[1].x, 0)
		chikai(list[1].y, 0)
		-- 同じ形と字には同じ並びを返す
		expect(IchiyaEnshutsu.kakuOf(katachi, "力")).toBe(list)
		local zenbu = IchiyaEnshutsu.KATACHI.IchiyaHitofude
		local hane = (MojiKaku.kakuOf("力") :: { MojiKaku.Kaku })[2]
		local cx = MojiKaku.nakaOf(MojiKaku.kakuOf("力") :: { MojiKaku.Kaku })
		local x = IchiyaEnshutsu.okiOf(zenbu, (IchiyaEnshutsu.kakuOf(zenbu, "力") :: { MojiKaku.Kaku })[2], 1)
		-- 縦の撥ねは字の右（読む人から見て）。面の局所の X では左（-）
		chikai(x, -(hane.x - cx) * zenbu.okisa)
		expect(x < 0).toBe(true)
		expect(IchiyaEnshutsu.kakuOf(katachi, "無")).toBe(nil)
		expect(IchiyaEnshutsu.jiOf(enshutsuOf("IchiyaHarai"), 3)).toBe("力")
	end
)

test(
	"チャージ（#487）は前の宙へ「伝」を素早く書き、書いた字が判定の直線に沿って飛ぶ。直線・威力・予兆の秒は前のまま",
	function()
		local def = ICHIYA.IchiyaOmoji
		local hit = def.Hits[1]
		local shape = hit.Shape :: any
		expect({ shape.Kind, shape.Length, shape.Width, shape.Speed } :: { any }).toEqual(
			{ "Line", 28, 7, 140 } :: { any }
		)
		expect({ hit.Power, hit.Reaction, hit.Knockback, hit.Futtobi } :: { any }).toEqual(
			{ 1.5, "Knockback", 55, true } :: { any }
		)
		expect({ def.YobiDosa, def.Active, def.Recovery, def.Machi, def.Taeru, def.Charge } :: { any }).toEqual(
			{ 1.2, 0.1, 1.1, 10, true, true } :: { any }
		)
		-- 飛ぶ字は判定の欄（Mitame の Moji と Ji）。見た目は同じ欄を読む（Enshutsu に字を持たない）
		expect(hit.Mitame).toBe("Moji")
		expect(hit.Ji).toBe("伝")
		local e = enshutsuOf("IchiyaOmoji")
		expect(e.Kind).toBe("IchiyaOmoji")
		expect(e.Ji).toBe(nil)
		expect(IchiyaEnshutsu.jiOf(e, 1, def)).toBe("伝")
		local katachi = IchiyaEnshutsu.KATACHI.IchiyaOmoji
		expect(katachi.tobu).toBe(true)
		expect(katachi.kakuMae).toBe(true)
		-- 書く大きさと所は飛ぶ字と同じ
		local moji = Config.Kata.Moji
		expect(katachi.okisa).toBe(moji.Okisa)
		expect(katachi.mae).toBe(moji.Mae)
		-- 字は素早く書き、予備動作の 6 割までに書き終える（残りは筆を掲げて溜める）
		expect(moji.KakuHajime >= 0).toBe(true)
		expect(moji.KakuHajime + moji.KakuByo <= def.YobiDosa * 0.6).toBe(true)
		-- 字の横の広がりは直線の幅の中、字の面は直線の長さの中
		local yoko = 0
		for _, kaku in IchiyaEnshutsu.kakuOf(katachi, "伝") :: { MojiKaku.Kaku } do
			local ax, _, bx = MojiKaku.hashiOf(kaku, moji.Okisa, true)
			yoko = math.max(yoko, math.abs(ax) + moji.Futosa / 2, math.abs(bx) + moji.Futosa / 2)
		end
		expect(yoko <= shape.Width / 2).toBe(true)
		expect(moji.Mae > 0 and moji.Mae < shape.Length).toBe(true)
		-- 色は 0〜255 の 3 つ
		for _, iro in moji.IroNami do
			expect(#iro).toBe(3)
		end
	end
)

test(
	"乱舞（#470）は当たりごとに周りの宙へ七色の「い」「ろ」「は」を書き散らし、どの字も判定の輪の中。締めは前に大きな字。当たりは前のまま",
	function()
		local def = ICHIYA.IchiyaRanbu
		local hit = def.Hits[1]
		local shape = hit.Shape :: any
		expect({ shape.Kind, shape.Inner, shape.Radius, shape.Height } :: { any }).toEqual(
			{ "Ring", 0, 18, 8 } :: { any }
		)
		expect({ hit.Repeat, hit.Interval, hit.Power, def.YobiDosa, def.Active, def.Recovery } :: { any }).toEqual(
			{ 6, 0.3, 0.7, 2, 1.8, 2 } :: { any }
		)
		local e = enshutsuOf("IchiyaRanbu")
		expect(e.Kind).toBe("IchiyaRanbu")
		expect(#(e.IroNami :: { { number } })).toBe(7)
		-- 書いた字は次の当たりまでに書き終える
		expect(e.Nobi < hit.Interval :: number).toBe(true)
		local katachi = IchiyaEnshutsu.KATACHI.IchiyaRanbu
		expect(katachi.chirasu).toBe(true)
		local hankei = KataEnshutsu.hankeiOf(def) :: number
		expect(hankei).toBe(18)
		local jiList: { string } = {}
		local kakudo: { number } = {}
		for ban = 1, 6 do
			local ji = IchiyaEnshutsu.jiOf(e, ban, def) :: string
			jiList[ban] = ji
			local oki = IchiyaEnshutsu.chirasuOf(katachi, hankei, ban, 6)
			kakudo[ban] = oki.kakudo
			-- 字の横の広がり（太さ込み）を足しても半径の中
			local list = IchiyaEnshutsu.kakuOf(katachi, ji) :: { MojiKaku.Kaku }
			local yoko = 0
			for _, kaku in list do
				local ax, _, bx = MojiKaku.hashiOf(kaku, oki.okisa, true)
				yoko = math.max(yoko, math.abs(ax), math.abs(bx))
			end
			yoko += IchiyaEnshutsu.FUTOSA / 2
			expect(math.sqrt(oki.kyori ^ 2 + yoko ^ 2) <= hankei).toBe(true)
			expect(oki.kyori > 0).toBe(true)
		end
		expect(jiList).toEqual({ "い", "ろ", "は", "い", "ろ", "は" })
		-- 向きは当たりごとに替わり、締めは前で大きい
		expect(kakudo[1] ~= kakudo[2] and kakudo[2] ~= kakudo[3]).toBe(true)
		local shime = IchiyaEnshutsu.chirasuOf(katachi, hankei, 6, 6)
		chikai(shime.kakudo, 0)
		expect(shime.okisa > katachi.okisa).toBe(true)
	end
)
