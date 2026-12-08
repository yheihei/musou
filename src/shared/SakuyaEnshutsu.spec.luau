--!strict
local Config = require("./Config")
local Kata = require("./Kata")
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

-- ここから下は、型の表（Config.luau の Kata 節の Kojin.KariSakuya）に書いた見た目の検査

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	local e = KOJIN.KariSakuya[kataId].Enshutsu
	if not e then
		error(`{kataId} に見た目（Enshutsu）が無い`)
	end
	return e
end

test(
	"咲耶の通常 3 段には、どれも見た目があり、種類は型と同じ名前（Sakuya で始まり、ほかの型と重ならない）。色は乱舞と同じ桃で、画面の色もカメラの揺れも足さない。描き手は 3 つの種類を全部描く（#430）",
	function()
		local ranbu = KOJIN.KariSakuya.SakuyaRanbu.Enshutsu :: Config.KataEnshutsuDef
		-- 種類ごとの、その種類を持つ型の定義の数（別の出会いが同じ表を引いていても 1 回だけ数える）
		local kazu: { [string]: number } = {}
		local mita: { [any]: boolean } = {}
		for _, bu in { Config.Kata.Kojin, Config.Kata.MikataKojin or {} } :: { any } do
			for _, hyo in bu :: { [string]: { [string]: Config.KataDef } } do
				for _, def in hyo do
					if def.Enshutsu and not mita[def] then
						mita[def] = true
						kazu[def.Enshutsu.Kind] = (kazu[def.Enshutsu.Kind] or 0) + 1
					end
				end
			end
		end
		for _, kataId in TSUJO do
			local e = enshutsuOf(kataId)
			expect(e.Kind).toBe(kataId)
			expect(string.sub(e.Kind, 1, 6)).toBe("Sakuya")
			expect({ kataId, kazu[e.Kind] } :: { any }).toEqual({ kataId, 1 } :: { any })
			expect(e.Iro).toEqual(ranbu.Iro)
			expect(e.Iro2).toEqual(ranbu.Iro2)
			expect(e.Kazu >= 1 and e.Kazu <= 8).toBe(true)
			expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
			expect({ e.Gamen, e.GamenByo, e.Yure }).toEqual({ 0, 0, 0 })
			-- 種類ごとの形がある（描き手は、形の表の種類を全部描く）
			expect({ kataId, SakuyaEnshutsu.KATACHI[e.Kind] ~= nil } :: { any }).toEqual({ kataId, true } :: { any })
		end
		-- 形の表にあるのは 3 段の種類だけで、花びらの輪は続きの無い締めの段（3 段目）だけ
		local katachiKazu = 0
		for kind, katachi in SakuyaEnshutsu.KATACHI do
			katachiKazu += 1
			local def = KOJIN.KariSakuya[kind]
			expect({ kind, def ~= nil and def.Enshutsu ~= nil } :: { any }).toEqual({ kind, true } :: { any })
			expect({ kind, katachi.wa } :: { any }).toEqual({ kind, def.Tsugi == nil } :: { any })
		end
		expect(katachiKazu).toBe(#TSUJO)
		local egakite = testkit.readFile("src/client/KataEgaku/Sakuya.luau")
		expect(egakite ~= nil).toBe(true)
		expect(string.find(egakite :: string, "for kind, katachi in SakuyaEnshutsu.KATACHI do", 1, true) ~= nil).toBe(
			true
		)
		-- 乱舞の見た目は今のまま（KataEnshutsuController が描く Shuriken）
		expect(ranbu).toEqual({
			Kind = "Shuriken",
			Iro = { 255, 214, 232 },
			Iro2 = { 255, 120, 170 },
			Kazu = 8,
			Nobi = 0.22,
			Nokori = 0.14,
			Gamen = 0,
			GamenByo = 0,
			Yure = 0.25,
		})
	end
)

test(
	"見た目を足しても、判定の直線・威力・秒と、飛ぶ手裏剣（Mitame の Shuriken）の向きと速さは前のまま。伊賀2 の 2 度目・伊賀3・伊賀4 の咲耶も同じ表を引く（#430）",
	function()
		local function hantei(kataId: string): { any }
			local def = KOJIN.KariSakuya[kataId]
			local hit = def.Hits[1]
			local shape = hit.Shape
			return {
				#def.Hits,
				shape.Kind,
				shape.Length,
				shape.Width,
				shape.Speed,
				hit.Yaw or 0,
				hit.Repeat or 1,
				hit.Power,
				hit.Mitame,
				def.YobiDosa,
				def.Active,
				def.Recovery,
				def.Tsugi or "",
			}
		end
		expect(hantei("SakuyaUchi")).toEqual({
			1,
			"Line",
			26,
			3,
			90,
			0,
			1,
			0.8,
			"Shuriken",
			0.4,
			0.1,
			0.25,
			"SakuyaKaeshi",
		})
		expect(hantei("SakuyaKaeshi")).toEqual({
			1,
			"Line",
			26,
			3,
			90,
			0,
			1,
			0.8,
			"Shuriken",
			0.3,
			0.1,
			0.25,
			"SakuyaTobi",
		})
		expect(hantei("SakuyaTobi")).toEqual({ 1, "Line", 30, 3, 90, 0, 1, 1.5, "Shuriken", 0.5, 0.1, 0.8, "" })
		for _, kataId in TSUJO do
			local def = KOJIN.KariSakuya[kataId]
			local shape = def.Hits[1].Shape
			-- 見た目の大きさの基準は、判定の直線の長さ
			expect(KataEnshutsu.hankeiOf(def)).toBe(shape.Length)
			-- 飛ぶ手裏剣の予定は 1 枚で、投げる時刻は判定の時刻、長さと速さは判定のまま
			local timeline = Kata.timelineOf(def)
			local nage = ShurikenMitame.nageOf(timeline)
			expect(#nage).toBe(1)
			expect({ nage[1].at, nage[1].yaw, nage[1].length, nage[1].speed, nage[1].mitame } :: { any }).toEqual({
				timeline.Startup,
				0,
				shape.Length,
				shape.Speed,
				"Shuriken",
			} :: { any })
			-- 型 ID から引いても同じ定義（見た目ごと）
			local entry = Kata.get(kataId) :: Kata.Entry
			expect(entry.def).toBe(def)
			expect(entry.def.Enshutsu).toBe(enshutsuOf(kataId))
		end
		-- 別の出会いは、表を写さず同じ表を引く（見た目も一緒に運ばれる）
		for _, id in { "KariSakuyaAto", "KariSakuyaJo", "KariSakuyaRen" } do
			expect(KOJIN[id]).toBe(KOJIN.KariSakuya)
			local aru = 0
			for _, entry in Kata.listOf(false, nil, id) do
				if entry.def.Enshutsu and string.sub(entry.def.Enshutsu.Kind, 1, 6) == "Sakuya" then
					aru += 1
				end
			end
			expect({ id, aru } :: { any }).toEqual({ id, #TSUJO } :: { any })
		end
	end
)

test(
	"型の表の見た目の値で、3 段のどれも判定の直線の中に収まる。帯と花びらの輪は、次の段を投げる前に消える（重ならない。#430）",
	function()
		for _, kataId in TSUJO do
			local def = KOJIN.KariSakuya[kataId]
			local e = enshutsuOf(kataId)
			local length = def.Hits[1].Shape.Length :: number
			for _, todoita in { -1, length, length * 0.5, 4, 1, 0.2, 0, length + 10 } do
				naka(`{kataId} {todoita}`, def, e, if todoita < 0 then nil else todoita)
			end
			-- 手元の閃きは、型を終えるまでに消える
			local timeline = Kata.timelineOf(def)
			expect(KataEnshutsu.nagasaOf(e) < timeline.Active + timeline.Recovery).toBe(true)
			-- 飛ぶ間の見た目（投げてから消えるまで）は、続きの型を投げる時刻より前に消える
			local tsugi = if def.Tsugi then KOJIN.KariSakuya[def.Tsugi] else nil
			if tsugi then
				local kyori = SakuyaEnshutsu.todokuOf(def, nil)
				local hayasa = SakuyaEnshutsu.hayasaOf(def, nil)
				local tsugiNageru = timeline.Active + timeline.Recovery + Kata.timelineOf(tsugi).Startup
				local wa = SakuyaEnshutsu.KATACHI[e.Kind].wa
				expect(SakuyaEnshutsu.owariOf(e, kyori, hayasa, wa) < tsugiNageru).toBe(true)
			end
		end
	end
)
