--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")
local HibanaHade = require("./HibanaHade")
local HitShape = require("./HitShape")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create
local SHURIKEN = Config.Bukishu.Shuriken
local SECTION = Config.HibanaHade
local GENTEN: HitShape.Origin = { position = v(0, 0, 0), look = v(0, 0, -1) }
-- 判定の形の縁の上の点を中と見るための誤差（スタッド）
local GOSA = 1e-3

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

-- 判定の形の届く距離（箱は奥行き、扇と球は半径、直線は長さ、輪は外の半径）
local function reachOf(shape: HitShape.Shape): number
	if shape.kind == "Box" then
		return shape.range
	elseif shape.kind == "Sector" or shape.kind == "Sphere" then
		return shape.radius
	elseif shape.kind == "Ring" then
		return shape.outer
	end
	return shape.length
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
	"締めを持つ技は手裏剣セットの6段目と C1〜C6 とガードカウンターの返しだけ",
	function()
		local got = {}
		for _, action in { "Attack", "ChargeKogeki" } do
			for step = 1, 6 do
				if HibanaHade.shimeWazaOf("Shuriken", action, step) then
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
		expect(HibanaHade.shimeWazaOf("Shuriken", "JumpAttack", nil)).toBe(false)
		expect(HibanaHade.shimeWazaOf("Shuriken", "Attack", nil)).toBe(false)
		expect(HibanaHade.shimeWazaOf("Katana", "Attack", 6)).toBe(false)
		expect(HibanaHade.shimeOf("Shuriken", "Attack", 5, timelineOf("Attack", 5))).toBe(nil)
		-- ガードカウンターは段を持たず、手裏剣セットだけ返しの判定（0.05 秒）が締めの火花（#56 の PM判断 2026-10-31 09:24）
		expect(HibanaHade.shimeWazaOf("Shuriken", GuardCounter.ACTION, nil)).toBe(true)
		expect(HibanaHade.shimeWazaOf("Katana", GuardCounter.ACTION, nil)).toBe(false)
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

test(
	"攻撃の向きは、箱と直線は判定の向き、扇と球は攻撃元から当たった体への向き",
	function()
		local look = v(0, 0, -1)
		local moto = v(0, 3, 0)
		local center = v(4, 2, -4)
		local box = HibanaHade.mukiOf("Box", look, moto, center)
		expect(box.x).toBeNear(0)
		expect(box.z).toBeNear(-1)
		local sphere = HibanaHade.mukiOf("Sphere", look, moto, center)
		expect(sphere.x).toBeNear(math.sqrt(0.5))
		expect(sphere.y).toBe(0)
		expect(sphere.z).toBeNear(-math.sqrt(0.5))
		-- 攻撃元と重なっていれば判定の向き、それも無ければ -Z
		local kasanari = HibanaHade.mukiOf("Sector", v(1, 0, 0), moto, v(0, -2, 0))
		expect(kasanari.x).toBeNear(1)
		local nashi = HibanaHade.mukiOf("Sphere", v(0, 1, 0), moto, moto)
		expect(nashi.z).toBeNear(-1)
	end
)

test("筋は攻撃の向きから左右に均等に開き、長さの割合は 0〜1", function()
	for _, def in { SECTION.Tsujo, SECTION.Shime } do
		local first = HibanaHade.sujiOf(1, def.Suji, def.SujiHiraki)
		local last = HibanaHade.sujiOf(def.Suji, def.Suji, def.SujiHiraki)
		expect(first).toBeNear(-def.SujiHiraki)
		expect(last).toBeNear(def.SujiHiraki)
		for index = 1, def.Suji do
			local yaw, pitch, wariai = HibanaHade.sujiOf(index, def.Suji, def.SujiHiraki)
			expect(math.abs(yaw) <= def.SujiHiraki + 1e-9).toBe(true)
			expect(math.abs(pitch) < 90).toBe(true)
			expect(wariai >= 0 and wariai <= 1).toBe(true)
		end
	end
end)

test("一閃の向きは攻撃の向きに直交し、傾きの分だけ上がる", function()
	local muki = v(0, 0, -1)
	local flat = HibanaHade.senOf(muki, 0)
	expect(flat.x).toBeNear(1)
	expect(flat.y).toBeNear(0)
	local up = HibanaHade.senOf(muki, 25)
	expect(vector.dot(up, muki)).toBeNear(0)
	expect(vector.magnitude(up)).toBeNear(1)
	expect(up.y).toBeNear(math.sin(math.rad(25)))
end)

test(
	"一閃は判定の形の中だけに引き、体が形の外なら体の上に最短の長さだけ引く",
	function()
		local box = HitShape.fromDef({ Kind = "Box", Range = 7, Width = 8 }, Config.Hitbox.Height)
		local right = v(1, 0, 0)
		-- 箱の真ん中では、両側とも長さの半分（箱の幅の半分 4 より短い）
		local ushiro, mae = HibanaHade.issenOf(box, GENTEN, v(0, 0, -3.5), right, 6, 2)
		expect(ushiro).toBeNear(3)
		expect(mae).toBeNear(3)
		-- 箱の右の縁の近くでは、右へは縁まで
		ushiro, mae = HibanaHade.issenOf(box, GENTEN, v(3.5, 0, -3.5), right, 6, 2)
		expect(ushiro).toBeNear(3)
		expect(mae).toBeNear(0.5)
		-- 体の中心が形の外（体の半径で当たった）なら、体の上に最短の長さ
		ushiro, mae = HibanaHade.issenOf(box, GENTEN, v(0, 0, 0.5), right, 6, 2)
		expect(ushiro).toBeNear(1)
		expect(mae).toBeNear(1)
		-- 最短の長さも長さの上限まで
		ushiro, mae = HibanaHade.issenOf(box, GENTEN, v(0, 0, 0.5), right, 1, 2)
		expect(ushiro + mae).toBeNear(1)
	end
)

test(
	"締めの一閃は、どの締めの判定でも判定の形の中に収まり、長さの上限は判定の届く距離より短い",
	function()
		expect(SECTION.Shime.Issen > 0).toBe(true)
		local origin: HitShape.Origin = { position = v(0, 3, 0), look = v(0, 0, -1) }
		-- C4 の締めの火花は、重なりを抑えた版と抑える前の版の両方で確かめる
		local items: { { item: Shime, def: Config.HibanaHadeDef } } = {}
		for _, item in allShime() do
			for _, chosei in { true, false } do
				table.insert(items, { item = item, def = HibanaHade.hibanaOf(true, item.hit.Mitame, chosei) })
			end
		end
		for _, entry in items do
			local item, def = entry.item, entry.def
			expect(def.Issen > 0).toBe(true)
			local shape = HitShape.fromDef(item.hit.Shape, Config.Hitbox.Height)
			local hitOrigin = HitShape.rotate(origin, item.hit.Yaw or 0)
			expect(def.Issen <= reachOf(shape)).toBe(true)
			-- 判定の中の体の位置を格子で並べ、両方の傾きで確かめる
			for x = -12, 12, 1.5 do
				for z = -34, 12, 1.5 do
					local center = v(x, 3, z)
					if HitShape.test(shape, hitOrigin, center, 0) then
						local muki = HibanaHade.mukiOf(shape.kind, hitOrigin.look, hitOrigin.position, center)
						for _, katamuki in { def.IssenKatamuki, -def.IssenKatamuki } do
							local sen = HibanaHade.senOf(muki, katamuki)
							local ushiro, mae =
								HibanaHade.issenOf(shape, hitOrigin, center, sen, def.Issen, def.IssenSaisho)
							expect(ushiro + mae <= def.Issen + 1e-9).toBe(true)
							local saishoDake = math.abs(ushiro - def.IssenSaisho / 2) < 1e-9
								and math.abs(mae - def.IssenSaisho / 2) < 1e-9
							local hairu = HitShape.test(shape, hitOrigin, center - sen * ushiro, GOSA)
								and HitShape.test(shape, hitOrigin, center + sen * mae, GOSA)
							if not (hairu or saishoDake) then
								error(`{item.action} {item.step} の一閃が判定の外へ出た（{x}, {z}）`)
							end
						end
					end
				end
			end
		end
	end
)

test("C6 の締めの衝撃の輪と一閃は、判定の半径の中に収まる", function()
	local def = SECTION.Shogeki
	local c6 = timelineOf("ChargeKogeki", 6)
	local hits = c6.Hits or {}
	local radius = hits[#hits].Shape.Radius :: number
	for _, r in { radius, 6, 9, 20 } do
		local wa, nami, issen = HibanaHade.shogekiOf(r)
		expect(wa + def.Haba / 2 <= r + 1e-9).toBe(true)
		expect(nami + def.NamiHaba / 2 <= r * def.NamiSoto + 1e-9).toBe(true)
		expect(issen <= r).toBe(true)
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
	"C4 の煙玉の玉と芯と筋は、判定の半径の中に収まり、消える秒は今までより長くしない",
	function()
		for _, def in { SECTION.Kemuri, SECTION.KemuriKyu } do
			for _, r in { c4Radius(), 6, 15 } do
				local okisa = HibanaHade.kemuriOf(r, def)
				expect(okisa.soto + okisa.sotoOkisa / 2 <= r).toBe(true)
				expect(okisa.uchi + okisa.uchiOkisa / 2 <= r).toBe(true)
				expect(okisa.hajime + okisa.hajimeOkisa / 2 <= r).toBe(true)
				expect(okisa.shin / 2 <= r).toBe(true)
				expect(okisa.suji <= r).toBe(true)
			end
			-- 今までの煙玉は 0.45 秒で消えた（Combat/Vfx の KEMURI_LIFETIME）。敵を長く隠さない
			expect(def.Nokori <= 0.45).toBe(true)
			expect(def.UchiNokori <= def.Nokori).toBe(true)
		end
		-- 省くと重なりを抑えた版
		expect(HibanaHade.kemuriOf(c4Radius())).toEqual(HibanaHade.kemuriOf(c4Radius(), SECTION.Kemuri))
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
		Suji = 8,
		SujiNagasa = 0.55,
		SujiHaba = 0.16,
		SujiNokori = 0.1,
		SujiIro = { 255, 196, 100 },
	})
	-- 抜けが 0 なら玉をずらさない（中心から半径の Hajime 倍の所に出す）
	local okisa = HibanaHade.kemuriOf(c4Radius(), kyu)
	expect(okisa.hajime).toBeNear(c4Radius() * kyu.Hajime)
	expect(okisa.uchi).toBeNear(c4Radius() * kyu.UchiKyori)
	expect(HibanaHade.hibanaOf(true, "Kemuri", false)).toBe(SECTION.Shime)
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
	"重なりを抑えた版は、玉と芯を薄く短くし、外の玉の縁・炸裂の芯の出始め・金の筋は抑える前の版のまま",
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
		-- 炸裂の芯の出始めと膨らみきる大きさ、金の筋は同じ
		expect(ima.ShinHajime).toBe(kyu.ShinHajime)
		expect(ima.ShinTakasa).toBe(kyu.ShinTakasa)
		expect(ima.Shin).toBe(kyu.Shin)
		expect(ima.ShinIro).toEqual(kyu.ShinIro)
		expect(ima.Suji).toBe(kyu.Suji)
		expect(ima.SujiNagasa).toBe(kyu.SujiNagasa)
		expect(ima.SujiHaba).toBe(kyu.SujiHaba)
		expect(ima.SujiNokori).toBe(kyu.SujiNokori)
		expect(ima.SujiIro).toEqual(kyu.SujiIro)
	end
)

test(
	"C4 の締めの火花だけ芯を小さく短くして暈を出さず、筋と一閃は締めのまま。ほかの技の火花は替えない",
	function()
		local shime = SECTION.Shime
		local c4 = HibanaHade.hibanaOf(true, "Kemuri", true)
		expect(c4.Shin < shime.Shin).toBe(true)
		expect(c4.ShinNokori < shime.ShinNokori).toBe(true)
		expect(c4.Kasa).toBe(0)
		for _, key in
			{
				"ShinIro",
				"KasaToumei",
				"KasaNokori",
				"KasaIro",
				"Suji",
				"SujiMijikai",
				"SujiNagai",
				"SujiHaba",
				"SujiHiraki",
				"SujiNokori",
				"SujiIro",
				"Issen",
				"IssenSaisho",
				"IssenHaba",
				"IssenKasa",
				"IssenKatamuki",
				"IssenNokori",
				"IssenIro",
			}
		do
			expect((c4 :: any)[key]).toEqual((shime :: any)[key])
		end
		expect(math.max(c4.ShinNokori, c4.SujiNokori, c4.IssenNokori) <= 0.15).toBe(true)
		-- 同じ表を使い回し、Config の締めの火花は書き換えない
		expect(HibanaHade.hibanaOf(true, "Kemuri", true)).toBe(c4)
		expect(shime.Shin).toBe(2.4)
		expect(shime.Kasa).toBe(4)
		-- ほかの技（斬る・蹴る技、C6 の締めの衝撃、投げた手裏剣、見た目の無い判定）と連撃は今までの火花
		for _, mitame in { "Kiseki", "Shogeki", "Shuriken" } do
			expect(HibanaHade.hibanaOf(true, mitame, true)).toBe(shime)
		end
		expect(HibanaHade.hibanaOf(true, nil, true)).toBe(shime)
		expect(HibanaHade.hibanaOf(false, "Kemuri", true)).toBe(SECTION.Tsujo)
		expect(HibanaHade.hibanaOf(false, nil, false)).toBe(SECTION.Tsujo)
	end
)

test(
	"締めの火花は通常の火花より大きく長く、一閃と暈を持ち、どちらもすぐ消える",
	function()
		local tsujo, shime = SECTION.Tsujo, SECTION.Shime
		expect(shime.Shin > tsujo.Shin).toBe(true)
		expect(shime.Suji > tsujo.Suji).toBe(true)
		expect(shime.SujiNagai > tsujo.SujiNagai).toBe(true)
		expect(shime.Kasa > 0).toBe(true)
		expect(tsujo.Kasa).toBe(0)
		expect(tsujo.Issen).toBe(0)
		-- 締めの筋は金（青を落とす）で、通常の淡い黄と色を分ける
		expect(shime.SujiIro[3] < tsujo.SujiIro[3]).toBe(true)
		for _, def in { tsujo, shime } do
			expect(math.max(def.ShinNokori, def.KasaNokori, def.SujiNokori, def.IssenNokori) <= 0.15).toBe(true)
			expect(def.SujiMijikai <= def.SujiNagai).toBe(true)
		end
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
	"命中の線の版は Suji・Hikari・Tobichiri で、ほかの値は既定の Hikari（#49 の PM判断 2026-11-01 08:58）",
	function()
		expect(HibanaHade.kataOf("Suji")).toBe("Suji")
		expect(HibanaHade.kataOf("Hikari")).toBe("Hikari")
		expect(HibanaHade.kataOf("Tobichiri")).toBe("Tobichiri")
		expect(HibanaHade.kataOf(nil)).toBe("Hikari")
		expect(HibanaHade.kataOf("suji")).toBe("Hikari")
		expect(HibanaHade.kataOf(true)).toBe("Hikari")
		expect(HibanaHade.KATA_KITEI).toBe("Hikari")
	end
)

test(
	"Suji は今までの火花のまま、Hikari と Tobichiri は筋と一閃を出さず、締めは判定の最初の1体だけ強く光らせる",
	function()
		local tsujo, shime = SECTION.Tsujo, SECTION.Shime
		-- Suji: 同じ表
		expect(HibanaHade.kataHibanaOf(shime, "Suji", true, false)).toBe(shime)
		expect(HibanaHade.kataHibanaOf(tsujo, "Suji", false, false)).toBe(tsujo)
		for _, kata in { "Hikari", "Tobichiri" } :: { HibanaHade.Kata } do
			-- 通常の段: 芯はそのままで、筋と一閃なし
			local t = HibanaHade.kataHibanaOf(tsujo, kata, false, false)
			expect(t.Shin).toBe(tsujo.Shin)
			expect(t.ShinNokori).toBe(tsujo.ShinNokori)
			expect(t.Suji).toBe(0)
			expect(t.Issen).toBe(0)
			-- 締めの強い当たり: 芯と暈は締めのまま、筋と一閃なし
			local a = HibanaHade.kataHibanaOf(shime, kata, true, true)
			expect(a.Shin).toBe(shime.Shin)
			expect(a.Kasa).toBe(shime.Kasa)
			expect(a.Suji).toBe(0)
			expect(a.Issen).toBe(0)
			expect(math.max(a.ShinNokori, a.KasaNokori, a.SujiNokori, a.IssenNokori)).toBe(
				math.max(shime.ShinNokori, shime.KasaNokori)
			)
			-- 締めのほかの体: 小さい芯だけ（暈なし）。通常の段の芯より大きく、強い当たりより小さい
			local k = HibanaHade.kataHibanaOf(shime, kata, true, false)
			expect(k.Shin).toBe(SECTION.Hikari.ShimeShin)
			expect(k.Kasa).toBe(0)
			expect(k.Suji).toBe(0)
			expect(k.Issen).toBe(0)
			expect(k.Shin > tsujo.Shin and k.Shin < shime.Shin).toBe(true)
			-- 同じ元の表と種類は同じ表を使い回す
			expect(HibanaHade.kataHibanaOf(shime, kata, true, false)).toBe(k)
		end
		-- C4 の締めの火花（芯 1.6・暈なし）は、ほかの体でも小さいほうのまま
		local c4 = HibanaHade.hibanaOf(true, "Kemuri", true)
		local c4k = HibanaHade.kataHibanaOf(c4, "Hikari", true, false)
		expect(c4k.Shin).toBe(math.min(c4.Shin, SECTION.Hikari.ShimeShin))
		expect(c4k.ShinNokori <= c4.ShinNokori).toBe(true)
	end
)

test(
	"強い当たりは締めの判定の最初の1体だけで、C4 の煙玉の当たりには出さない",
	function()
		expect(HibanaHade.akusentoOf(true, nil, false)).toBe(true)
		expect(HibanaHade.akusentoOf(true, "Kiseki", false)).toBe(true)
		expect(HibanaHade.akusentoOf(true, "Kiseki", true)).toBe(false)
		expect(HibanaHade.akusentoOf(false, nil, false)).toBe(false)
		expect(HibanaHade.akusentoOf(true, "Kemuri", false)).toBe(false)
		expect(HibanaHade.tobichiriKeyOf(false, false)).toBe("Tsujo")
		expect(HibanaHade.tobichiriKeyOf(true, true)).toBe("Akusento")
		expect(HibanaHade.tobichiriKeyOf(true, false)).toBe("Shime")
		for _, key in { "Tsujo", "Shime", "Akusento", "Kemuri" } do
			expect((SECTION.Tobichiri :: any)[key] ~= nil).toBe(true)
		end
	end
)

test(
	"飛び散る火花は外へ減速しながら進み、後ろの端が追いついて長さ 0・幅 0・透明で消える",
	function()
		for _, def in
			{ SECTION.Tobichiri.Tsujo, SECTION.Tobichiri.Shime, SECTION.Tobichiri.Akusento, SECTION.Tobichiri.Kemuri }
		do
			local saki0, ato0, futosa0, toumei0 = HibanaHade.tobichiriOf(def, 0)
			expect(saki0).toBe(0)
			expect(ato0).toBe(0)
			expect(futosa0).toBe(def.Futosa)
			expect(toumei0).toBe(0)
			local maeSaki, maeAto = 0, 0
			for i = 1, 20 do
				local saki, ato, futosa, toumei = HibanaHade.tobichiriOf(def, i / 20)
				expect(saki >= maeSaki).toBe(true)
				expect(ato >= maeAto).toBe(true)
				expect(ato <= saki + 1e-9).toBe(true)
				expect(futosa <= def.Futosa).toBe(true)
				expect(toumei >= 0 and toumei <= 1).toBe(true)
				maeSaki, maeAto = saki, ato
			end
			-- 始めは先だけが進む（線が伸びる）
			local saki, ato = HibanaHade.tobichiriOf(def, def.Okure / 2)
			expect(saki > 0 and ato == 0).toBe(true)
			local saki1, ato1, futosa1, toumei1 = HibanaHade.tobichiriOf(def, 1)
			expect(saki1).toBeNear(1)
			expect(ato1).toBeNear(1)
			expect(futosa1).toBeNear(0)
			expect(toumei1).toBeNear(1)
			-- 範囲の外は端に収める
			expect((HibanaHade.tobichiriOf(def, 2))).toBeNear(1)
			expect(def.KyoriMijikai <= def.KyoriNagai).toBe(true)
			expect(def.Nokori <= 0.2).toBe(true)
		end
		-- 当たりの火花は攻撃元の側へ跳ね返す（攻撃の向きのままだと当たった体の中へ飛んで隠れる）
		for _, key in { "Tsujo", "Shime", "Akusento" } do
			expect((SECTION.Tobichiri :: any)[key].Kijun).toBe(180)
		end
		-- 締めの強い当たりは通常の段より多く長い。C4 の芯から散る火花は判定の半径 11 の半分より内で止まる
		expect(SECTION.Tobichiri.Akusento.Kazu > SECTION.Tobichiri.Tsujo.Kazu).toBe(true)
		expect(SECTION.Tobichiri.Akusento.KyoriNagai > SECTION.Tobichiri.Tsujo.KyoriNagai).toBe(true)
		expect(SECTION.Tobichiri.Kemuri.KyoriNagai < 11 / 2).toBe(true)
	end
)

test(
	"飛び散る火花の向きは、攻撃の向きを右回りに左右・上へ回した単位ベクトル",
	function()
		local mae = v(0, 0, -1)
		local same = HibanaHade.tobichiriMukiOf(mae, 0, 0)
		expect(same.x).toBeNear(0)
		expect(same.z).toBeNear(-1)
		-- -Z を向いて右回りに 90 度は +X
		local migi = HibanaHade.tobichiriMukiOf(mae, 90, 0)
		expect(migi.x).toBeNear(1)
		expect(migi.z).toBeNear(0)
		local ue = HibanaHade.tobichiriMukiOf(v(3, 2, 0), 0, 90)
		expect(ue.y).toBeNear(1)
		local naname = HibanaHade.tobichiriMukiOf(v(1, 0, 1), 30, 20)
		expect(vector.magnitude(naname)).toBeNear(1)
		expect(naname.y).toBeNear(math.sin(math.rad(20)))
		-- 水平の向きが無ければ -Z から回す
		local nashi = HibanaHade.tobichiriMukiOf(v(0, 1, 0), 0, 0)
		expect(nashi.z).toBeNear(-1)
	end
)
