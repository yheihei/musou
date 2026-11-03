--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local HitShape = require("./HitShape")
local MutoDoriMitame = require("./MutoDoriMitame")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local TIMELINE = Config.Ougi.Timelines.MutoDori
-- 足もとを原点にした判定の原点
local ASHIMOTO: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

local function kizamiOf(en: MutoDoriMitame.En, count: number): { vector }
	local list: { vector } = {}
	for index = 0, count do
		table.insert(list, MutoDoriMitame.tenOf(en, index / count))
	end
	return list
end

test("ドームの半径は判定の一番大きい半球の半径そのもの", function()
	local biggest = 0
	for _, hit in TIMELINE.Hits :: { Config.HitDef } do
		expect(hit.Shape.Kind).toBe("Hemisphere")
		expect(hit.Mitame).toBe(MutoDoriMitame.MITAME)
		biggest = math.max(biggest, hit.Shape.Radius :: number)
	end
	expect(MutoDoriMitame.hankeiOf(TIMELINE)).toBe(biggest)
end)

test(
	"倍率の合計と全体の秒は前の円柱の版と同じで、下忍は前より遅れずに倒れる",
	function()
		local total = 0
		local hits = ActionState.hits(TIMELINE)
		for _, scheduled in hits do
			total += scheduled.hit.Power
		end
		-- 上忍と首領への総ダメージと、発動中の無敵の長さを変えない（前の版は 2 + 1.2 × 5 + 4 = 12、1.75 秒）
		expect(total).toBeNear(12)
		expect(ActionState.duration(TIMELINE)).toBeNear(1.75)
		-- 石舟斎の攻撃で体力の下忍を倒す判定の時刻（打ち上げの内と外）。前の版は半径 12 の内が 0.55 秒、半径 18 の内が 0.69 秒
		local attack = Config.Stats.Characters.Sekishusai.Attack
		local function taoreruAt(kyori: number): number?
			local damage = 0
			for _, scheduled in hits do
				local shape = HitShape.fromDef(scheduled.hit.Shape, Config.Hitbox.Height)
				if HitShape.test(shape, ASHIMOTO, vector.create(kyori, 3, 0)) then
					damage += Stats.damage(scheduled.hit.Power, attack, 0)
					if damage >= Config.Genin.MaxHealth then
						return scheduled.at
					end
				end
			end
			return nil
		end
		expect((taoreruAt(10) :: number) <= 0.55).toBe(true)
		expect((taoreruAt(17) :: number) <= 0.69).toBe(true)
		expect((taoreruAt(23) :: number) <= 0.69).toBe(true)
	end
)

test("見た目 Hankyu の判定の無い技にはドームを出さない", function()
	expect(MutoDoriMitame.hankeiOf(Config.Ougi.Timelines.Katon)).toBe(nil)
	expect(#MutoDoriMitame.yoteiOf(Config.Ougi.Timelines.Katon)).toBe(0)
end)

test(
	"弧の予定は判定の時刻そのものと同じ数で、打ち上げ・連斬・最後の一撃に分かれる",
	function()
		local hits = ActionState.hits(TIMELINE)
		local yotei = MutoDoriMitame.yoteiOf(TIMELINE)
		expect(#yotei).toBe(#hits)
		local kinds: { [string]: number } = {}
		for index, uchi in yotei do
			expect(uchi.at).toBe(hits[index].at)
			expect(uchi.bangou).toBe(index)
			kinds[uchi.kind] = (kinds[uchi.kind] or 0) + 1
		end
		expect(yotei[1].kind).toBe("Uchiage")
		expect(yotei[#yotei].kind).toBe("Shime")
		expect(kinds.Uchiage).toBe(1)
		expect(kinds.Shime).toBe(1)
		expect(kinds.Ren).toBe((TIMELINE.Hits :: { Config.HitDef })[2].Repeat :: number)
	end
)

test("ドームの輪郭の線は半球の面の上に載り、足もとより上にある", function()
	local hankei = MutoDoriMitame.hankeiOf(TIMELINE) :: number
	local lines = MutoDoriMitame.domeOf(hankei)
	local def = Config.MutoDoriMitame.Dome
	expect(#lines).toBe(def.Hone + #def.Takasa * def.Wakazu)
	local top = 0
	for _, en in lines do
		for _, point in kizamiOf(en, 8) do
			expect(math.abs(vector.magnitude(point) - hankei) < 1e-3).toBe(true)
			expect(point.y > 0).toBe(true)
			top = math.max(top, point.y)
		end
	end
	-- 縦の線は頂まで届く（ドームの高さが判定の半径に見える）
	expect(math.abs(top - hankei) < 1e-3).toBe(true)
end)

test("ドームの線の中心は、判定の縁（当たる所と当たらない所の境）にある", function()
	local hankei = MutoDoriMitame.hankeiOf(TIMELINE) :: number
	local shape: HitShape.Shape = { kind = "Hemisphere", radius = hankei + 1e-3 }
	local soto: HitShape.Shape = { kind = "Hemisphere", radius = hankei - 0.01 }
	for _, en in MutoDoriMitame.domeOf(hankei) do
		for _, point in kizamiOf(en, 8) do
			expect((HitShape.test(shape, ASHIMOTO, point))).toBe(true)
			expect((HitShape.test(soto, ASHIMOTO, point))).toBe(false)
		end
	end
end)

test(
	"どの判定の弧も、外の光の太さの半分まで含めて、その判定の半径の中に収まる",
	function()
		for _, uchi in MutoDoriMitame.yoteiOf(TIMELINE) do
			for _, ko in MutoDoriMitame.koOf(uchi) do
				for _, point in kizamiOf(ko, 16) do
					expect(point.y >= 0).toBe(true)
					expect(vector.magnitude(point) + ko.kasaHaba / 2 <= uchi.hankei + 1e-3).toBe(true)
				end
			end
		end
	end
)

test("打ち上げの弧の地面の輪は、打ち上げの半径の縁まで届く", function()
	local yotei = MutoDoriMitame.yoteiOf(TIMELINE)
	local uchi = yotei[1]
	local def = Config.MutoDoriMitame.Uchiage
	local wa = MutoDoriMitame.koOf(uchi)[1]
	expect(math.abs(vector.magnitude(MutoDoriMitame.tenOf(wa, 0)) + def.KasaHaba / 2 - uchi.hankei) < 1e-3).toBe(true)
end)

test("連斬の弧は周りに偏らず、向きと太さが判定ごとに変わる", function()
	local yotei = MutoDoriMitame.yoteiOf(TIMELINE)
	-- 上から見た弧の真ん中の向きを、8つの方位に数える
	local hoi: { [number]: boolean } = {}
	local count = 0
	local takasa = 0
	for _, uchi in yotei do
		if uchi.kind == "Ren" then
			local kos = MutoDoriMitame.koOf(uchi)
			expect(#kos).toBe(Config.MutoDoriMitame.Ren.Kazu)
			for _, ko in kos do
				local mid = MutoDoriMitame.tenOf(ko, 0.5)
				local start = MutoDoriMitame.tenOf(ko, 0)
				local toward = math.atan2(start.z, start.x)
				hoi[math.floor((toward + math.pi) / (math.pi / 4)) % 8] = true
				takasa = math.max(takasa, mid.y)
				count += 1
			end
		end
	end
	local filled = 0
	for _ in hoi do
		filled += 1
	end
	expect(count > 0).toBe(true)
	expect(filled).toBe(8)
	-- ドームの上の方まで弧が走る
	expect(takasa > (MutoDoriMitame.hankeiOf(TIMELINE) :: number) / 2).toBe(true)
end)

test("連斬の弧は進む向きが交互に変わる（切り返し）", function()
	local uchi = MutoDoriMitame.yoteiOf(TIMELINE)[2]
	local kos = MutoDoriMitame.koOf(uchi)
	local fugo1 = kos[1].made - kos[1].kara
	local fugo2 = kos[2].made - kos[2].kara
	expect(fugo1 * fugo2 < 0).toBe(true)
end)

test("同時に走る弧は、先に作る部品の数を超えない", function()
	local items: { { from: number, to: number, count: number } } = {}
	for _, uchi in MutoDoriMitame.yoteiOf(TIMELINE) do
		local kos = MutoDoriMitame.koOf(uchi)
		table.insert(items, { from = uchi.at, to = uchi.at + kos[1].nokori, count = #kos })
	end
	for _, item in items do
		local hashiru = 0
		for _, other in items do
			if other.from <= item.from and item.from < other.to then
				hashiru += other.count
			end
		end
		expect(hashiru <= Config.MutoDoriMitame.KoMax).toBe(true)
	end
end)

test("弧の点は円の上を進み、向きは進む先、曲がりは円弧に沿う長さ", function()
	local uchi = MutoDoriMitame.yoteiOf(TIMELINE)[2]
	for _, ko in MutoDoriMitame.koOf(uchi) do
		local du = 1e-3
		for _, u in { 0.1, 0.5, 0.9 } do
			local sa = MutoDoriMitame.tenOf(ko, u + du) - MutoDoriMitame.tenOf(ko, u - du)
			local sessen = MutoDoriMitame.sessenOf(ko, u)
			expect(vector.magnitude(sessen)).toBeNear(1)
			expect(vector.dot(vector.normalize(sa), sessen)).toBeNear(1)
			expect(vector.dot(sessen, MutoDoriMitame.menOf(ko))).toBeNear(0)
		end
		-- 半分の弧をベジェで描いた真ん中の点が、円の上から半径の 0.1% より離れない
		local p0, p3 = MutoDoriMitame.tenOf(ko, 0), MutoDoriMitame.tenOf(ko, 0.5)
		local kyoku = MutoDoriMitame.kyokuOf(ko, 0, 0.5)
		local p1 = p0 + MutoDoriMitame.sessenOf(ko, 0) * kyoku
		local p2 = p3 - MutoDoriMitame.sessenOf(ko, 0.5) * kyoku
		local mid = (p0 + p1 * 3 + p2 * 3 + p3) * (1 / 8)
		local kara = vector.magnitude(mid - ko.chushin)
		expect(math.abs(kara - ko.hankei) <= ko.hankei * 0.001).toBe(true)
	end
end)

test("弧は判定の時刻に走り出し、先が尾より先に進み、消える時刻で終わる", function()
	local uchi = MutoDoriMitame.yoteiOf(TIMELINE)[2]
	local ko = MutoDoriMitame.koOf(uchi)[1]
	expect((MutoDoriMitame.koJotaiOf(ko, -0.01))).toBe(nil)
	expect((MutoDoriMitame.koJotaiOf(ko, ko.nokori))).toBe(nil)
	local maeSaki, maeAto = 0, 0
	for index = 0, 9 do
		local keika = ko.nokori * index / 10
		local ato, saki, futosa = MutoDoriMitame.koJotaiOf(ko, keika)
		expect((saki :: number) >= (ato :: number)).toBe(true)
		expect((saki :: number) >= maeSaki).toBe(true)
		expect((ato :: number) >= maeAto).toBe(true)
		expect((futosa :: number) > 0).toBe(true)
		expect((futosa :: number) <= 1).toBe(true)
		maeSaki, maeAto = saki :: number, ato :: number
	end
	-- 先は Hashiri 秒で端に着く
	local _, saki = MutoDoriMitame.koJotaiOf(ko, Config.MutoDoriMitame.Hashiri)
	expect(saki :: number).toBeNear(1)
end)

test("ドームは発生の間に広がり、最初の判定の時には判定の半径になる", function()
	local startup = TIMELINE.Startup
	expect(MutoDoriMitame.domeOkisaOf(0, startup)).toBeNear(Config.MutoDoriMitame.Dome.Hajime)
	expect(MutoDoriMitame.domeOkisaOf(startup / 2, startup) < 1).toBe(true)
	expect(MutoDoriMitame.domeOkisaOf(ActionState.hits(TIMELINE)[1].at, startup)).toBeNear(1)
end)

test(
	"ドームは最後の判定までは濃さ 1 で、その後に消える。明るさは判定で上がって戻る",
	function()
		local def = Config.MutoDoriMitame.Dome
		expect(MutoDoriMitame.domeKoiOf(1, 1.4)).toBe(1)
		expect(MutoDoriMitame.domeKoiOf(1.4, 1.4)).toBe(1)
		expect(MutoDoriMitame.domeKoiOf(1.4 + def.Kie / 2, 1.4)).toBeNear(0.5)
		expect(MutoDoriMitame.domeKoiOf(1.4 + def.Kie, 1.4)).toBe(0)
		expect(MutoDoriMitame.domeAkarusaOf(nil)).toBe(1)
		expect(MutoDoriMitame.domeAkarusaOf(0)).toBe(def.Akarusa)
		expect(MutoDoriMitame.domeAkarusaOf(def.AkarusaByo)).toBe(1)
	end
)

test("カメラに近い弧は細くなり、遠い弧は太さのまま", function()
	local def = Config.MutoDoriMitame
	expect(MutoDoriMitame.chikaiHabaOf(0)).toBe(def.ChikaiHaba)
	expect(MutoDoriMitame.chikaiHabaOf(def.Chikai / 2)).toBeNear(0.5)
	expect(MutoDoriMitame.chikaiHabaOf(def.Chikai)).toBe(1)
	expect(MutoDoriMitame.chikaiHabaOf(def.Chikai * 3)).toBe(1)
end)

test("連斬の振りの音は、連斬の判定の間隔ごとに、判定の時刻に鳴る", function()
	local ren: { number } = {}
	for _, uchi in MutoDoriMitame.yoteiOf(TIMELINE) do
		if uchi.kind == "Ren" then
			table.insert(ren, uchi.at)
		end
	end
	local oto = MutoDoriMitame.otoOf(TIMELINE)
	expect(#oto).toBe(math.ceil(#ren / Config.MutoDoriMitame.OtoKankaku))
	for index, at in oto do
		expect(at).toBe(ren[(index - 1) * Config.MutoDoriMitame.OtoKankaku + 1])
	end
end)

test(
	"刀は連斬の間に半球をなぞる。低い所も高い所も四方も通り、体は回り切って元の向きへ戻る（本人の 2026-11-03）",
	function()
		local yotei = MutoDoriMitame.yoteiOf(TIMELINE)
		local kukan = MutoDoriMitame.kenKukanOf(yotei) :: MutoDoriMitame.KenKukan
		local def = Config.MutoDoriMitame.Ken
		expect(kukan.hajime).toBe(yotei[1].at - def.Mae)
		expect(MutoDoriMitame.kenOf(kukan, kukan.hajime - 0.01)).toBe(nil)
		expect(MutoDoriMitame.kenOf(kukan, kukan.owari)).toBe(nil)
		-- 最後の一撃の前に腕を返す（締めは両手の払いのクリップ）
		expect(kukan.owari < yotei[#yotei].at).toBe(true)
		-- 上下と四方の8区画をどれも通る
		local toori: { [string]: boolean } = {}
		local maeKaradaKaku = -1
		local t = kukan.hajime
		while t < kukan.owari do
			local jotai = MutoDoriMitame.kenOf(kukan, t) :: MutoDoriMitame.KenJotai
			expect(jotai.karada >= maeKaradaKaku).toBe(true)
			maeKaradaKaku = jotai.karada
			expect(jotai.gyokaku >= 0 and jotai.gyokaku <= math.pi / 2).toBe(true)
			local hoko = math.floor((jotai.kakudo % (2 * math.pi)) / (math.pi / 2))
			local takasa = if jotai.gyokaku > math.rad(45) then "Taka" else "Hiku"
			toori[takasa .. hoko] = true
			t += 0.005
		end
		for _, takasa in { "Taka", "Hiku" } do
			for hoko = 0, 3 do
				expect({ takasa, hoko, toori[takasa .. hoko] }).toEqual({ takasa, hoko, true })
			end
		end
		-- 終わりで体はちょうど Kaiten 回で、腕の重みは 0 へ戻る
		local owari = MutoDoriMitame.kenOf(kukan, kukan.owari - 1e-6) :: MutoDoriMitame.KenJotai
		expect(math.abs(owari.karada - 2 * math.pi * def.Kaiten) < 1e-3).toBe(true)
		expect(owari.omomi < 1e-3).toBe(true)
		expect((MutoDoriMitame.kenOf(kukan, (kukan.hajime + kukan.owari) / 2) :: MutoDoriMitame.KenJotai).omomi).toBe(1)
	end
)

test("光の刃の先は判定の半球の面に届いて外へ出ない", function()
	local hankei = 24
	local te = vector.create(1, 3, -1)
	for _, gyokaku in { 5, 45, 80 } do
		local muki = MutoDoriMitame.kenMukiOf({ karada = 0, kakudo = 1, gyokaku = math.rad(gyokaku), omomi = 1 })
		local saki = MutoDoriMitame.kenSakiOf(te, muki, hankei)
		expect(math.abs(vector.magnitude(saki) - hankei) < 1e-3).toBe(true)
		expect(saki.y > 0).toBe(true)
	end
	-- 手が面の外なら伸ばさない
	local soto = vector.create(30, 0, 0)
	expect(MutoDoriMitame.kenSakiOf(soto, vector.create(1, 0, 0), hankei)).toEqual(soto)
end)
