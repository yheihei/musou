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
		local def = SECTION.Shime
		expect(def.Issen > 0).toBe(true)
		local origin: HitShape.Origin = { position = v(0, 3, 0), look = v(0, 0, -1) }
		for _, item in allShime() do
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

test(
	"C4 の煙玉の玉と芯と筋は、判定の半径の中に収まり、消える秒は今までより長くしない",
	function()
		local def = SECTION.Kemuri
		local c4 = timelineOf("ChargeKogeki", 4)
		local radius = ((c4.Hits or {})[1].Shape.Radius) :: number
		for _, r in { radius, 6, 15 } do
			local okisa = HibanaHade.kemuriOf(r)
			expect(okisa.soto + okisa.sotoOkisa / 2 <= r).toBe(true)
			expect(okisa.uchi + okisa.uchiOkisa / 2 <= r).toBe(true)
			expect(r * def.Hajime + def.HajimeOkisa / 2 <= r).toBe(true)
			expect(okisa.shin / 2 <= r).toBe(true)
			expect(okisa.suji <= r).toBe(true)
		end
		-- 今までの煙玉は 0.45 秒で消えた（Combat/Vfx の KEMURI_LIFETIME）。敵を長く隠さない
		expect(def.Nokori <= 0.45).toBe(true)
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
