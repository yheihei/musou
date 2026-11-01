--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")
local HibanaHade = require("./HibanaHade")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SHURIKEN = Config.Bukishu.Shuriken
local SECTION = Config.HibanaHade

local function timelineOf(action: string, step: number): ActionState.Timeline
	return ((SHURIKEN :: any)[action] :: { ActionState.Timeline })[step]
end

-- 締めの判定（行動・段・判定）を並べる
type Shime = { action: string, step: number, at: number, hit: Config.HitDef }

local function shimeList(timeline: ActionState.Timeline, action: string, step: number): { Shime }
	local list: { Shime } = {}
	local shimeAt = HibanaHade.shimeOf("Shuriken", action, step, timeline)
	for _, scheduled in ActionState.hits(timeline) do
		if HibanaHade.isShime(scheduled.at, shimeAt) then
			table.insert(list, { action = action, step = step, at = scheduled.at, hit = scheduled.hit })
		end
	end
	return list
end

local function allShime(): { Shime }
	local list: { Shime } = {}
	for _, action in { "Attack", "ChargeKogeki" } do
		for step = 1, 6 do
			for _, item in shimeList(timelineOf(action, step), action, step) do
				table.insert(list, item)
			end
		end
	end
	return list
end

test("KisekiHade が false のときだけ今までの見た目にし、nil と true は派手な版", function()
	expect(HibanaHade.ATTRIBUTE).toBe("KisekiHade")
	expect(HibanaHade.hadeOf(nil)).toBe(true)
	expect(HibanaHade.hadeOf(true)).toBe(true)
	expect(HibanaHade.hadeOf(false)).toBe(false)
	-- 文字列の "false" は Attribute の値として読まない（窓口は真偽で書く）
	expect(HibanaHade.hadeOf("false")).toBe(true)
end)

test(
	"締めを持つ技は、どの武器種も6段目と C1〜C6 とガードカウンターの返しだけ",
	function()
		for bukishu in SECTION.ShimeWaza do
			local got = {}
			for _, action in { "Attack", "ChargeKogeki" } do
				for step = 1, 6 do
					if HibanaHade.shimeWazaOf(bukishu, action, step) then
						table.insert(got, `{action} {step}`)
					end
				end
			end
			expect(got).toEqual({
				"Attack 6",
				"ChargeKogeki 1",
				"ChargeKogeki 2",
				"ChargeKogeki 3",
				"ChargeKogeki 4",
				"ChargeKogeki 5",
				"ChargeKogeki 6",
			})
		end
		expect(HibanaHade.shimeWazaOf("Shuriken", "JumpAttack", nil)).toBe(false)
		expect(HibanaHade.shimeWazaOf("Shuriken", "Attack", nil)).toBe(false)
		expect(HibanaHade.shimeWazaOf("Katana", "Attack", 6)).toBe(true)
		expect(HibanaHade.shimeWazaOf("Katana", "JumpAttack", nil)).toBe(false)
		expect(HibanaHade.shimeOf("Shuriken", "Attack", 5, timelineOf("Attack", 5))).toBe(nil)
		-- ガードカウンターは段を持たず、返しの判定（0.05 秒）が締めの火花（#56 の PM判断 2026-10-31 09:24）
		expect(HibanaHade.shimeWazaOf("Shuriken", GuardCounter.ACTION, nil)).toBe(true)
		expect(HibanaHade.shimeWazaOf("Katana", GuardCounter.ACTION, nil)).toBe(true)
		expect(HibanaHade.shimeOf("Shuriken", GuardCounter.ACTION, nil, Config.GuardCounter.Timeline)).toBeNear(0.05)
	end
)

test(
	"締めは技の一番遅い時刻の判定で、C3 は追い打ちの3回目、C5 は3回目の8方向、C6 は締めの球",
	function()
		local kazu: { [string]: number } = {}
		local jikoku: { [string]: number } = {}
		for _, item in allShime() do
			local key = `{item.action} {item.step}`
			kazu[key] = (kazu[key] or 0) + 1
			jikoku[key] = item.at
		end
		expect(kazu).toEqual({
			["Attack 6"] = 1,
			["ChargeKogeki 1"] = 1,
			["ChargeKogeki 2"] = 1,
			["ChargeKogeki 3"] = 1,
			["ChargeKogeki 4"] = 1,
			["ChargeKogeki 5"] = 8,
			["ChargeKogeki 6"] = 1,
		})
		expect(jikoku["Attack 6"]).toBeNear(0.12)
		expect(jikoku["ChargeKogeki 3"]).toBeNear(0.5)
		expect(jikoku["ChargeKogeki 5"]).toBeNear(0.42)
		expect(jikoku["ChargeKogeki 6"]).toBeNear(0.65)
		for _, item in allShime() do
			if item.action == "ChargeKogeki" and item.step == 6 then
				expect(item.hit.Mitame).toBe("Shogeki")
			elseif item.action == "ChargeKogeki" and item.step == 4 then
				expect(item.hit.Mitame).toBe("Kemuri")
			end
		end
	end
)

test("攻撃の速さで伸び縮みさせたタイムラインでも、締めの判定は同じ", function()
	for _, speed in { 0.8, 1.3 } do
		local c5 = shimeList(ActionState.scale(timelineOf("ChargeKogeki", 5), speed), "ChargeKogeki", 5)
		expect(#c5).toBe(8)
		local c6 = shimeList(ActionState.scale(timelineOf("ChargeKogeki", 6), speed), "ChargeKogeki", 6)
		expect(#c6).toBe(1)
		expect(c6[1].hit.Mitame).toBe("Shogeki")
		local c3 = shimeList(ActionState.scale(timelineOf("ChargeKogeki", 3), speed), "ChargeKogeki", 3)
		expect(#c3).toBe(1)
		expect(c3[1].at).toBeNear(0.5 / speed)
	end
end)

test("C6 の締めの衝撃の輪は、判定の半径の中に収まる", function()
	local def = SECTION.Shogeki
	local c6 = timelineOf("ChargeKogeki", 6)
	local hits = c6.Hits or {}
	local radius = hits[#hits].Shape.Radius :: number
	for _, r in { radius, 6, 9, 20 } do
		local wa, nami = HibanaHade.shogekiOf(r)
		expect(wa + def.Haba / 2 <= r + 1e-9).toBe(true)
		expect(nami + def.NamiHaba / 2 <= r * def.NamiSoto + 1e-9).toBe(true)
		expect(r * def.Hajime < wa).toBe(true)
	end
	local wa = HibanaHade.shogekiOf(radius)
	expect(wa).toBeNear(radius - def.Haba / 2)
end)

-- C4 の判定の球の半径
local function c4Radius(): number
	local c4 = timelineOf("ChargeKogeki", 4)
	return ((c4.Hits or {})[1].Shape.Radius) :: number
end

test(
	"C4 の煙玉の玉と芯と波紋は、判定の半径の中に収まり、消える秒は今までより長くしない",
	function()
		for _, def in { SECTION.Kemuri, SECTION.KemuriKyu } do
			for _, r in { c4Radius(), 6, 15 } do
				local okisa = HibanaHade.kemuriOf(r, def)
				expect(okisa.soto + okisa.sotoOkisa / 2 <= r).toBe(true)
				expect(okisa.uchi + okisa.uchiOkisa / 2 <= r).toBe(true)
				expect(okisa.hajime + okisa.hajimeOkisa / 2 <= r).toBe(true)
				expect(okisa.shin / 2 <= r).toBe(true)
			end
			-- 今までの煙玉は 0.45 秒で消えた（Combat/Vfx の KEMURI_LIFETIME）。敵を長く隠さない
			expect(def.Nokori <= 0.45).toBe(true)
			expect(def.UchiNokori <= def.Nokori).toBe(true)
		end
		-- 省くと重なりを抑えた版
		expect(HibanaHade.kemuriOf(c4Radius())).toEqual(HibanaHade.kemuriOf(c4Radius(), SECTION.Kemuri))
		-- 芯から広げる波紋も判定の半径の中
		expect(SECTION.Hamon.Kemuri.Owari <= c4Radius()).toBe(true)
	end
)

test("KemuriChosei が false のときだけ C4 の煙玉と締めの火花を抑える前の版にする", function()
	expect(HibanaHade.CHOSEI_ATTRIBUTE).toBe("KemuriChosei")
	expect(HibanaHade.choseiOf(nil)).toBe(true)
	expect(HibanaHade.choseiOf(true)).toBe(true)
	expect(HibanaHade.choseiOf(false)).toBe(false)
	expect(HibanaHade.choseiOf("false")).toBe(true)
	expect(HibanaHade.kemuriDefOf(true)).toBe(SECTION.Kemuri)
	expect(HibanaHade.kemuriDefOf(false)).toBe(SECTION.KemuriKyu)
end)

test("抑える前の版は ac4ff88 の C4 の煙玉の値のままで、締めの火花を替えない", function()
	local kyu = SECTION.KemuriKyu
	expect(kyu).toEqual({
		Tama = 12,
		Hajime = 0.12,
		HajimeOkisa = 3,
		Kyori = 0.66,
		Okisa = 0.6,
		Toumei = 0.15,
		Iro = { 215, 215, 222 },
		Uchi = 5,
		UchiKyori = 0.3,
		UchiOkisa = 0.44,
		UchiToumei = 0.1,
		UchiIro = { 112, 110, 124 },
		UchiNokori = 0.45,
		Nokori = 0.45,
		Nuke = 0,
		Shin = 0.7,
		ShinHajime = 2,
		ShinTakasa = 2,
		ShinNokori = 0.14,
		ShinIro = { 255, 228, 175 },
	})
	-- 抜けが 0 なら玉をずらさない（中心から半径の Hajime 倍の所に出す）
	local okisa = HibanaHade.kemuriOf(c4Radius(), kyu)
	expect(okisa.hajime).toBeNear(c4Radius() * kyu.Hajime)
	expect(okisa.uchi).toBeNear(c4Radius() * kyu.UchiKyori)
	expect(HibanaHade.hibanaOf(true, "Kemuri", false, false)).toBe(SECTION.Shime)
end)

test(
	"重なりを抑えた版は、出し始めから消えるまで、どの玉の縁も刃の体の周り（Nuke）へ入らない",
	function()
		local def = SECTION.Kemuri
		expect(def.Nuke > 0).toBe(true)
		for _, r in { c4Radius(), 6, 15 } do
			local okisa = HibanaHade.kemuriOf(r, def)
			-- TweenService は距離と直径を同じ割合（イージングの値）で動かす
			for step = 0, 20 do
				local alpha = step / 20
				for _, owari in { { okisa.soto, okisa.sotoOkisa }, { okisa.uchi, okisa.uchiOkisa } } do
					local kyori = okisa.hajime + (owari[1] - okisa.hajime) * alpha
					local okisaNow = okisa.hajimeOkisa + (owari[2] - okisa.hajimeOkisa) * alpha
					expect(kyori - okisaNow / 2 >= def.Nuke - 1e-9).toBe(true)
				end
			end
		end
		-- 抑える前の版は、出し始めの玉と広がりきった内の玉が刃の体の周りに重なっていた
		local kyu = HibanaHade.kemuriOf(c4Radius(), SECTION.KemuriKyu)
		expect(kyu.hajime - kyu.hajimeOkisa / 2 < def.Nuke).toBe(true)
		expect(kyu.uchi - kyu.uchiOkisa / 2 < def.Nuke).toBe(true)
	end
)

test(
	"重なりを抑えた版は、玉と芯を薄く短くし、外の玉の縁・炸裂の芯の出始めは抑える前の版のまま",
	function()
		local ima, kyu = SECTION.Kemuri, SECTION.KemuriKyu
		-- 薄く、短く
		expect(ima.Toumei > kyu.Toumei).toBe(true)
		expect(ima.UchiToumei > kyu.UchiToumei).toBe(true)
		expect(ima.UchiNokori < kyu.UchiNokori).toBe(true)
		expect(ima.ShinNokori < kyu.ShinNokori).toBe(true)
		local r = c4Radius()
		local okisaIma, okisaKyu = HibanaHade.kemuriOf(r, ima), HibanaHade.kemuriOf(r, kyu)
		expect(okisaIma.uchiOkisa < okisaKyu.uchiOkisa).toBe(true)
		-- 外の玉の縁が届く所（判定の半径を見せる輪郭）と、玉の数・消える秒は同じ
		expect(okisaIma.soto + okisaIma.sotoOkisa / 2).toBeNear(okisaKyu.soto + okisaKyu.sotoOkisa / 2)
		expect(ima.Tama).toBe(kyu.Tama)
		expect(ima.Uchi).toBe(kyu.Uchi)
		expect(ima.Nokori).toBe(kyu.Nokori)
		-- 炸裂の芯の出始めと膨らみきる大きさは同じ
		expect(ima.ShinHajime).toBe(kyu.ShinHajime)
		expect(ima.ShinTakasa).toBe(kyu.ShinTakasa)
		expect(ima.Shin).toBe(kyu.Shin)
		expect(ima.ShinIro).toEqual(kyu.ShinIro)
	end
)

test(
	"C4 の締めの火花だけ芯を小さく短くして暈を出さず、色は締めのまま。ほかの技の締めは最初の1体だけ締めの光",
	function()
		local shime = SECTION.Shime
		local c4 = HibanaHade.hibanaOf(true, "Kemuri", true, false)
		expect(c4.Shin < shime.Shin).toBe(true)
		expect(c4.ShinNokori < shime.ShinNokori).toBe(true)
		expect(c4.Kasa).toBe(0)
		for _, key in { "ShinIro", "KasaToumei", "KasaNokori", "KasaIro" } do
			expect((c4 :: any)[key]).toEqual((shime :: any)[key])
		end
		expect(c4.ShinNokori <= 0.15).toBe(true)
		-- 同じ表を使い回し、Config の締めの火花は書き換えない
		expect(HibanaHade.hibanaOf(true, "Kemuri", true, false)).toBe(c4)
		expect(HibanaHade.hibanaOf(true, "Kemuri", true, true)).toBe(c4)
		expect(shime.Shin).toBe(2.4)
		expect(shime.Kasa).toBe(4)
		-- ほかの技（斬る・蹴る技、C6 の締めの衝撃、投げた手裏剣、見た目の無い判定）は、最初の1体が締めの光、ほかの体は少し大きい光
		for _, mitame in { "Kiseki", "Shogeki", "Shuriken" } :: { string? } do
			expect(HibanaHade.hibanaOf(true, mitame, true, true)).toBe(shime)
			expect(HibanaHade.hibanaOf(true, mitame, true, false)).toBe(SECTION.ShimeKo)
		end
		expect(HibanaHade.hibanaOf(true, nil, true, true)).toBe(shime)
		expect(HibanaHade.hibanaOf(true, nil, true, false)).toBe(SECTION.ShimeKo)
		expect(HibanaHade.hibanaOf(false, "Kemuri", true, false)).toBe(SECTION.Tsujo)
		expect(HibanaHade.hibanaOf(false, nil, false, true)).toBe(SECTION.Tsujo)
	end
)

test(
	"締めの最初の1体の光は通常より大きく暈を持ち、ほかの締めの体はその間の大きさで暈なし。どれもすぐ消える",
	function()
		local tsujo, shime, ko = SECTION.Tsujo, SECTION.Shime, SECTION.ShimeKo
		expect(shime.Shin > ko.Shin and ko.Shin > tsujo.Shin).toBe(true)
		expect(shime.Kasa > 0).toBe(true)
		expect(ko.Kasa).toBe(0)
		expect(tsujo.Kasa).toBe(0)
		for _, def in { tsujo, shime, ko } do
			expect(math.max(def.ShinNokori, def.KasaNokori) <= 0.15).toBe(true)
		end
		-- 命中の筋と一閃（棒の線）の値は持たない（#49 の PM判断 2026-11-01 09:40）
		for _, def in { tsujo, shime, ko } :: { any } do
			expect(def.Suji).toBe(nil)
			expect(def.Issen).toBe(nil)
		end
		expect((SECTION.Kemuri :: any).Suji).toBe(nil)
		expect((SECTION.Shogeki :: any).Issen).toBe(nil)
	end
)

test("残光は投げた所より後ろへ延ばさず、上限まで", function()
	local def = SECTION.Zanko
	expect(HibanaHade.zankoOf(0, def.Nagasa)).toBe(0)
	expect(HibanaHade.zankoOf(2, def.Nagasa)).toBe(2)
	expect(HibanaHade.zankoOf(30, def.Nagasa)).toBe(def.Nagasa)
	expect(HibanaHade.zankoOf(-1, def.Nagasa)).toBe(0)
	expect(def.ShimeNagasa >= def.Nagasa).toBe(true)
end)

test(
	"強い当たりは締めの判定の最初の1体だけで、C4 の煙玉の当たりには出さない。波紋の種類も合わせる",
	function()
		expect(HibanaHade.akusentoOf(true, nil, false)).toBe(true)
		expect(HibanaHade.akusentoOf(true, "Kiseki", false)).toBe(true)
		expect(HibanaHade.akusentoOf(true, "Kiseki", true)).toBe(false)
		expect(HibanaHade.akusentoOf(false, nil, false)).toBe(false)
		expect(HibanaHade.akusentoOf(true, "Kemuri", false)).toBe(false)
		expect(HibanaHade.hamonKeyOf(false, false)).toBe("Tsujo")
		expect(HibanaHade.hamonKeyOf(true, true)).toBe("Akusento")
		expect(HibanaHade.hamonKeyOf(true, false)).toBe("Shime")
		for _, key in { "Tsujo", "Shime", "Akusento", "Kemuri", "Funbari" } do
			expect((SECTION.Hamon :: any)[key] ~= nil).toBe(true)
		end
	end
)

test("波紋は始めが速く減速しながら広がり、細くなって透明で消える", function()
	for _, key in { "Tsujo", "Shime", "Akusento", "Kemuri", "Funbari" } do
		local def = (SECTION.Hamon :: any)[key] :: Config.HamonDef
		local hankei0, futosa0, toumei0, naka0 = HibanaHade.hamonOf(def, 0)
		expect(hankei0).toBeNear(def.Hajime)
		expect(futosa0).toBeNear(def.Futosa)
		expect(toumei0).toBeNear(0)
		-- 輪の中は出始めだけ淡く光り、NakaNokori の割合で抜ける（C4 の大きな輪の中は刃を隠さないよう薄く）
		expect(naka0).toBeNear(def.Naka)
		expect((select(4, HibanaHade.hamonOf(def, def.NakaNokori)))).toBeNear(1)
		expect(def.Naka >= 0.4 and def.Naka < 1).toBe(true)
		local mae, maeNobi = hankei0, math.huge
		for i = 1, 20 do
			local hankei, futosa, toumei = HibanaHade.hamonOf(def, i / 20)
			expect(hankei >= mae).toBe(true)
			-- 広がる量は減っていく（減速）
			expect(hankei - mae <= maeNobi + 1e-9).toBe(true)
			expect(futosa <= def.Futosa).toBe(true)
			expect(toumei >= 0 and toumei <= 1).toBe(true)
			maeNobi = hankei - mae
			mae = hankei
		end
		local hankei1, futosa1, toumei1 = HibanaHade.hamonOf(def, 1)
		expect(hankei1).toBeNear(def.Owari)
		expect(futosa1).toBeNear(0)
		expect(toumei1).toBeNear(1)
		-- 範囲の外は端に収める
		expect((HibanaHade.hamonOf(def, 2))).toBeNear(def.Owari)
		expect(def.Hajime < def.Owari).toBe(true)
		expect(def.Nokori <= 0.25).toBe(true)
	end
	-- 締めの最初の1体は通常より大きく太く長く、ほかの締めの体はその間
	local h = SECTION.Hamon
	expect(h.Akusento.Owari > h.Shime.Owari and h.Shime.Owari > h.Tsujo.Owari).toBe(true)
	expect(h.Akusento.Futosa > h.Shime.Futosa and h.Shime.Futosa > h.Tsujo.Futosa).toBe(true)
	expect(h.Akusento.Nokori >= h.Tsujo.Nokori).toBe(true)
	expect(h.Kemuri.Naka >= 0.75).toBe(true)
end)

test("波紋の値は種類のキーで引け、無い種類は nil", function()
	for _, key in { "Tsujo", "Shime", "Akusento", "Kemuri", "Funbari" } do
		expect(HibanaHade.hamonDefOf(key)).toBe((SECTION.Hamon :: any)[key])
	end
	expect(HibanaHade.hamonDefOf("Suji")).toBe(nil)
end)

test(
	"プレイヤーより手前の波紋は、プレイヤーの所に出したときの画面の大きさまで縮める",
	function()
		-- プレイヤーまで 12 のカメラで、手前 4 の所の半径 4.2 の輪は、プレイヤーの所の輪と画面で同じ大きさ（半径 / 距離が同じ）
		local chika = HibanaHade.hamonChikaOf(4.2, 4, 12)
		expect(chika).toBeNear(1.4)
		expect(chika / 4).toBeNear(4.2 / 12)
		-- プレイヤーと同じ距離・奥（C4 の刃の周りの輪、奥の敵の輪）はそのまま
		expect(HibanaHade.hamonChikaOf(8, 12, 12)).toBeNear(8)
		expect(HibanaHade.hamonChikaOf(2, 30, 12)).toBeNear(2)
		-- プレイヤーまでの距離が分からないときはそのまま、カメラの位置（距離 0）は 0
		expect(HibanaHade.hamonChikaOf(2, 3, 0)).toBeNear(2)
		expect(HibanaHade.hamonChikaOf(2, 0, 12)).toBeNear(0)
		-- 手前ほど小さくし、画面の大きさ（半径 / 距離）はプレイヤーの所を超えない
		local mae = math.huge
		for kyori = 11, 1, -1 do
			local hankei = HibanaHade.hamonChikaOf(4.2, kyori, 12)
			expect(hankei < mae).toBe(true)
			expect(hankei / kyori <= 4.2 / 12 + 1e-9).toBe(true)
			mae = hankei
		end
	end
)

test(
	"踏ん張りは交差した板（黄色い×）を出さず、琥珀の芯と受け止めの波紋にする（#49 の PM判断 2026-11-01 10:17）",
	function()
		local fs = require("@lune/fs")
		local vfx = fs.readFile("src/server/Combat/Vfx.luau")
		local s, e = string.find(vfx, "function Vfx.funbari(", 1, true)
		expect(s ~= nil).toBe(true)
		local body = string.sub(vfx, e :: number, (string.find(vfx, "\nend\n", e, true)))
		expect(string.find(body, "{ 45, -45 }", 1, true)).toBe(nil)
		expect(string.find(body, 'SetAttribute("Hamon", "Funbari")', 1, true) ~= nil).toBe(true)
		-- クライアントが Funbari の Model の波紋を描く
		local controller = fs.readFile("src/client/Controllers/HibanaController.luau")
		expect(string.find(controller, "Funbari = true", 1, true) ~= nil).toBe(true)
		-- 受け止めの輪は締めの金より小さく、通常の輪より太い（芯の近くで短く強く受け止める）
		local h = SECTION.Hamon
		expect(h.Funbari.Owari < h.Akusento.Owari).toBe(true)
		expect(h.Funbari.Futosa > h.Tsujo.Futosa).toBe(true)
	end
)
