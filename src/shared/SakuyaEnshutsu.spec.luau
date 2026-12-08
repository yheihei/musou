--!strict
local Config = require("./Config")
local KataEnshutsu = require("./KataEnshutsu")
local SakuyaEnshutsu = require("./SakuyaEnshutsu")
local ShurikenMitame = require("./ShurikenMitame")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local EPS = 1e-9

local function chikai(a: number, b: number)
	expect(math.abs(a - b) < 1e-6).toBe(true)
end

local KOJIN = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
-- 咲耶の通常の 3 段（型の表は 1 つ）
local TSUJO = { "SakuyaUchi", "SakuyaKaeshi", "SakuyaTobi" }

-- 見た目の値の例（型の表の値とは別に、決まりそのものを確かめる）
local function rei(nobi: number, nokori: number): Config.KataEnshutsuDef
	return {
		Kind = "Rei",
		Iro = { 255, 214, 232 },
		Iro2 = { 255, 120, 170 },
		Kazu = 5,
		Nobi = nobi,
		Nokori = nokori,
		Gamen = 0,
		GamenByo = 0,
		Yure = 0,
	}
end
local REI = { rei(0.1, 0.16), rei(0.14, 0.22), rei(0.3, 0.05) }

-- 型 kata の見た目 e が、どれも判定の直線（幅の半分 haba、手裏剣の届く長さ）の中に収まることを確かめる。
-- todoita は壁で打ち切られた長さ（nil は打ち切りなし）
local function naka(label: string, kata: Config.KataDef, e: Config.KataEnshutsuDef, todoita: number?)
	local shape = kata.Hits[1].Shape
	local haba = SakuyaEnshutsu.habaOf(kata)
	local kyori = SakuyaEnshutsu.todokuOf(kata, todoita)
	local hayasa = SakuyaEnshutsu.hayasaOf(kata, nil)
	local function ok(value: boolean, nani: string)
		expect({ label, nani, value } :: { any }).toEqual({ label, nani, true } :: { any })
	end
	-- 基準は判定の形そのもの
	chikai(haba, (shape.Width :: number) / 2)
	ok(kyori <= (shape.Length :: number) + EPS and kyori >= 0, "届く長さ")
	chikai(hayasa, shape.Speed :: number)
	-- 印の閃き（予備動作の間）と、投げた時の閃き
	for step = 0, 20 do
		local nagasa, kakudo = SakuyaEnshutsu.inKatachiOf(haba, step / 20)
		ok(nagasa > 0 and nagasa <= haba + EPS, "印の閃きの長さ")
		ok(kakudo >= 0 and kakudo < math.pi * 2, "印の閃きの回り")
	end
	local senkoSaidai = 0
	for step = 0, 50 do
		local hanbun, kosa = SakuyaEnshutsu.senkoOf(e, haba, KataEnshutsu.nagasaOf(e) * step / 50)
		ok(hanbun ~= nil and kosa ~= nil, "閃きが出ている")
		ok((hanbun :: number) <= haba + EPS, "閃きの長さ")
		ok((kosa :: number) >= 0 and (kosa :: number) <= 1, "閃きの濃さ")
		senkoSaidai = math.max(senkoSaidai, hanbun :: number)
	end
	ok(senkoSaidai > haba * 0.5, "閃きが読める大きさ")
	-- 残光の帯: 太さは判定の幅の中、先と後ろの端は手元から届く所までの間
	local futosa = SakuyaEnshutsu.obiFutosaOf(haba)
	ok(futosa > 0 and futosa / 2 <= haba + EPS, "帯の太さ")
	local tobu = SakuyaEnshutsu.tobuByoOf(kyori, hayasa)
	chikai(tobu, ShurikenMitame.jikanOf(kyori, hayasa))
	local owari = SakuyaEnshutsu.owariOf(e, kyori, hayasa, false)
	chikai(owari, tobu + e.Nokori)
	local nagai = 0
	for step = 0, 100 do
		local keika = owari * step / 100
		local saki, ato = SakuyaEnshutsu.obiOf(e, kyori, hayasa, keika)
		-- 帯の先は、飛ぶ手裏剣の今の所
		chikai(saki, ShurikenMitame.kyoriOf(kyori, hayasa, keika))
		ok(ato >= 0 and ato <= saki + EPS and saki <= kyori + EPS, "帯の両端")
		nagai = math.max(nagai, saki - ato)
	end
	-- 飛ぶ線が読める長さ（Nokori 秒ぶん。道が短ければ道いっぱい）まで伸び、消える時は長さ 0
	local nobiru = math.min(kyori, hayasa * e.Nokori)
	ok(nagai <= nobiru + EPS and nagai >= nobiru * 0.9, "帯の長さ")
	local sakiOwari, atoOwari = SakuyaEnshutsu.obiOf(e, kyori, hayasa, owari)
	chikai(sakiOwari, kyori)
	chikai(atoOwari, kyori)
	-- 花びらの輪: 中心 ± 半径が手元から届く所までの間、半径は判定の幅の半分まで。花びらの外の角は輪の半径を越えない
	local hankei = SakuyaEnshutsu.hanaHankeiOf(haba, kyori)
	local chushin = SakuyaEnshutsu.hanaChushinOf(haba, kyori)
	ok(hankei >= 0 and hankei <= haba + EPS, "輪の半径")
	ok(chushin - hankei >= -EPS and chushin + hankei <= kyori + EPS, "輪の位置")
	chikai(SakuyaEnshutsu.owariOf(e, kyori, hayasa, true), tobu + KataEnshutsu.nagasaOf(e))
	if hankei > 0 then
		local soto = 0
		for step = 0, 50 do
			local hana = SakuyaEnshutsu.hanaOf(e, hankei, KataEnshutsu.nagasaOf(e) * step / 50)
			ok(hana ~= nil, "花びらが出ている")
			local h = hana :: SakuyaEnshutsu.Hana
			ok(h.oku >= 0 and h.nagasa > 0 and h.haba > 0 and h.haba <= h.nagasa, "花びらの形")
			ok(h.kosa >= 0 and h.kosa <= 1, "花びらの濃さ")
			ok(SakuyaEnshutsu.hanaSotoOf(h) <= hankei + EPS, "花びらの外の角")
			soto = math.max(soto, SakuyaEnshutsu.hanaSotoOf(h))
		end
		chikai(soto, hankei)
		expect(SakuyaEnshutsu.hanaOf(e, hankei, -0.01)).toBe(nil)
		expect(SakuyaEnshutsu.hanaOf(e, hankei, KataEnshutsu.nagasaOf(e) + 0.01)).toBe(nil)
	else
		expect(SakuyaEnshutsu.hanaOf(e, hankei, 0)).toBe(nil)
	end
	-- 桜の粒は、残る間に判定の幅の半分より遠くへ散らない
	local tsubu = SakuyaEnshutsu.tsubuHayasaOf(haba)
	ok(tsubu > 0 and tsubu * SakuyaEnshutsu.TSUBU_JUMYO <= haba + EPS, "粒の散る距離")
end

test(
	"咲耶の通常 3 段の見た目（印の閃き・残光の帯・花びらの輪・桜の粒）は、判定の直線の幅と、手裏剣の届く長さの中に収まる。壁で打ち切られた長さでも同じ（#430）",
	function()
		for _, kataId in TSUJO do
			local kata = KOJIN.KariSakuya[kataId]
			local length = kata.Hits[1].Shape.Length :: number
			for index, e in REI do
				for _, todoita in { -1, length, length * 0.5, 4, 1, 0.2, 0, length + 10 } do
					naka(`{kataId} 例{index} {todoita}`, kata, e, if todoita < 0 then nil else todoita)
				end
			end
		end
	end
)

test(
	"手裏剣の届く長さは型の直線の長さを超えず、速さは判定の速さ（個体の Attribute が届いていればその値）",
	function()
		local kata = KOJIN.KariSakuya.SakuyaUchi
		local shape = kata.Hits[1].Shape
		local length, speed = shape.Length :: number, shape.Speed :: number
		expect(SakuyaEnshutsu.todokuOf(kata, nil)).toBe(length)
		expect(SakuyaEnshutsu.todokuOf(kata, length + 5)).toBe(length)
		expect(SakuyaEnshutsu.todokuOf(kata, 7)).toBe(7)
		expect(SakuyaEnshutsu.todokuOf(kata, -3)).toBe(0)
		expect(SakuyaEnshutsu.hayasaOf(kata, nil)).toBe(speed)
		expect(SakuyaEnshutsu.hayasaOf(kata, 0)).toBe(speed)
		expect(SakuyaEnshutsu.hayasaOf(kata, speed + 30)).toBe(speed + 30)
		-- 直線でない形（幅も速さも無い）は、幅の半分が正で、飛ばない
		local maru = {
			Maai = 1,
			Weight = 1,
			YobiDosa = 1,
			Active = 1,
			Recovery = 1,
			Hits = { { Shape = { Kind = "Sphere", Radius = 9 }, Power = 1, Reaction = "Flinch", Knockback = 0 } },
		} :: any
		expect(SakuyaEnshutsu.habaOf(maru) > 0).toBe(true)
		expect(SakuyaEnshutsu.hayasaOf(maru, nil)).toBe(0)
		expect(SakuyaEnshutsu.tobuByoOf(9, 0)).toBe(0)
	end
)

test(
	"印の閃きは、予備動作の割合で灯る（型の秒が速くなっても同じ姿）。灯る前と投げた後は出ない",
	function()
		for _, kataId in TSUJO do
			local yobi = KOJIN.KariSakuya[kataId].YobiDosa
			expect(SakuyaEnshutsu.inOf(yobi, 0)).toBe(nil)
			expect(SakuyaEnshutsu.inOf(yobi, yobi)).toBe(nil)
			expect(SakuyaEnshutsu.inOf(yobi, yobi + 0.1)).toBe(nil)
			local mae = -1
			local deta = 0
			for step = 0, 99 do
				local wariai = step / 100
				local a = SakuyaEnshutsu.inOf(yobi, yobi * wariai)
				-- 速くした型（秒を 1.2 で割る）でも、同じ割合の所で同じ灯り具合
				local hayai = SakuyaEnshutsu.inOf(yobi / 1.2, yobi / 1.2 * wariai)
				expect(a == nil).toBe(hayai == nil)
				if a and hayai then
					chikai(a, hayai)
					expect(a >= mae and a >= 0 and a <= 1).toBe(true)
					mae = a
					deta += 1
				end
			end
			-- 予備動作の後ろ半分より長く灯り、始めは灯らない（打つ前の構えを覆わない）。投げる時に灯りきる
			expect(deta > 50 and deta < 90).toBe(true)
			expect(mae > 0.9).toBe(true)
		end
		expect(SakuyaEnshutsu.inOf(0, 0)).toBe(nil)
		-- 灯るほど大きくなる
		local chiisai = SakuyaEnshutsu.inKatachiOf(1.5, 0)
		local okii = SakuyaEnshutsu.inKatachiOf(1.5, 1)
		expect(chiisai > 0 and okii > chiisai).toBe(true)
	end
)
