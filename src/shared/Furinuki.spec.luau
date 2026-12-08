--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local Furinuki = require("./Furinuki")
local GuardCounter = require("./GuardCounter")
local GuardCounterEnshutsu = require("./GuardCounterEnshutsu")
local HitShape = require("./HitShape")
local Kiseki = require("./Kiseki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SHURIKEN = Config.Bukishu.Shuriken
local SECTION = Config.Furinuki
local GENTEN: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

local function hitsOf(timeline: ActionState.Timeline): { Config.HitDef }
	return timeline.Hits or {}
end

-- 武器種（省くと手裏剣セット）の技のタイムライン。ガードカウンター（段 GuardCounter.STEP）は武器種で共通の Config.GuardCounter
local function timelineOf(action: string, step: number, bukishu: string?): ActionState.Timeline
	if action == GuardCounter.ACTION then
		return Config.GuardCounter.Timeline
	end
	local set = if bukishu then (Config.Bukishu :: any)[bukishu] else SHURIKEN
	return ((set :: any)[action] :: { ActionState.Timeline })[step]
end

-- 弧の決め方を、技・判定の形・決め方の組で並べる
type Kumi = { action: string, step: number, shape: HitShape.Shape, def: Config.FurinukiKoDef }

local function kumiList(bukishu: string?): { Kumi }
	local list: { Kumi } = {}
	for action, steps in SECTION.Waza[bukishu or "Shuriken"] do
		for step, defs in steps do
			local hits = hitsOf(timelineOf(action, step, bukishu))
			for _, def in defs do
				table.insert(list, {
					action = action,
					step = step,
					shape = HitShape.fromDef(hits[def.Hit].Shape, Config.Hitbox.Height),
					def = def,
				})
			end
		end
	end
	return list
end

-- 判定の形の縁の上の点を中と見るための誤差（スタッド。HitShape.test の対象の半径に渡す）
local GOSA = 1e-3

-- 帯の中心の線の点 p（弧の中の位置 u の所）から、線に直交する 32 の向きへ太さの半分ずらした点がどれも判定の中か。
-- Furinuki.hairu と別に、前後の点の差から直交する向きを求めて確かめる
local function obiGaHairu(shape: HitShape.Shape, katachi: Furinuki.Katachi, u: number, scale: number): boolean
	local du = 1e-4
	local p = Furinuki.tenOf(katachi, u, scale)
	local mae = Furinuki.tenOf(katachi, u - du, scale)
	local ato = Furinuki.tenOf(katachi, u + du, scale)
	local sessen = vector.normalize(ato - mae)
	-- 接線に直交する2つの向き（面の法線と、面の中の向き）
	local center = vector.create(0, katachi.takasa, 0)
	local sotomuki = p - center
	sotomuki = vector.normalize(sotomuki - sessen * vector.dot(sotomuki, sessen))
	local hosen = vector.cross(sessen, sotomuki)
	local haba = Furinuki.habaOf(katachi, u)
	for index = 0, 31 do
		local angle = index / 32 * math.pi * 2
		local q = p + (sotomuki * math.cos(angle) + hosen * math.sin(angle)) * (haba / 2)
		if not HitShape.test(shape, GENTEN, q, GOSA) then
			return false
		end
	end
	return true
end

test(
	"弧の決め方は、見た目 Kiseki の付いた技（軌跡を引く技）の Kiseki の判定のどれにもあり、ほかの判定には無い",
	function()
		for bukishu, set in Config.Bukishu do
			for _, action in { "Attack", "ChargeKogeki" } do
				for step, timeline in (set :: any)[action] :: { ActionState.Timeline } do
					local defs = Furinuki.defsOf(bukishu, action, step)
					expect(defs ~= nil).toBe(Kiseki.teashiOf(bukishu, action, step) ~= nil)
					local hits = hitsOf(timeline)
					for index, hit in hits do
						local count = 0
						for _, def in defs or {} do
							if def.Hit == index then
								count += 1
							end
						end
						expect(count > 0).toBe(defs ~= nil and hit.Mitame == "Kiseki")
					end
					for _, def in defs or {} do
						expect(hits[def.Hit] ~= nil).toBe(true)
						expect(hits[def.Hit].Mitame).toBe("Kiseki")
					end
				end
			end
		end
		-- 表の武器種は Config にある
		for bukishu in SECTION.Waza do
			expect(Config.Bukishu[bukishu] ~= nil).toBe(true)
		end
	end
)

test(
	"弧は帯の太さまで含めて判定の形の中に収まり、判定の届く距離の近くまで届く",
	function()
		for bukishu in SECTION.Waza do
			for _, kumi in kumiList(bukishu) do
				local katachi = Furinuki.koOf(kumi.shape, kumi.def) :: Furinuki.Katachi
				expect(katachi ~= nil).toBe(true)
				local todoku = Furinuki.todokuOf(kumi.shape) :: number
				-- 帯の外の縁は届く距離の HankeiWariai 倍（短い手足より広い届く所を見せ、判定より外には出さない）
				expect(katachi.hankei + katachi.haba / 2).toBeNear(todoku * SECTION.HankeiWariai)
				expect(katachi.hankei + katachi.haba / 2 <= todoku).toBe(true)
				local n = Furinuki.setsuOf(katachi)
				local scales = if katachi.ugoki == "Tsuki" then { SECTION.TsukiKara, 1 } else { 1 }
				for _, scale in scales do
					for index = 0, n do
						local u = index / n
						if not obiGaHairu(kumi.shape, katachi, u, scale) then
							error(
								`{bukishu} {kumi.action} {kumi.step} の判定 {kumi.def.Hit} の弧の u={u} が判定の外に出る`,
								0
							)
						end
					end
				end
			end
		end
	end
)

test(
	"弧は判定の向きと動きに合わせて技ごとに形が違い、全部を同じ大きな円にはしない",
	function()
		local function katachiOf(action: string, step: number, hit: number): Furinuki.Katachi
			for _, kumi in kumiList() do
				if kumi.action == action and kumi.step == step and kumi.def.Hit == hit then
					return Furinuki.koOf(kumi.shape, kumi.def) :: Furinuki.Katachi
				end
			end
			error(`{action} {step} の弧が無い`, 0)
		end
		-- 1段目は右から左、2段目は左から右へ払い、どちらも幅 8 の箱の中で左右に開く
		local ichi = katachiOf("Attack", 1, 1)
		expect(ichi.men).toBe("Yoko")
		expect(ichi.kara > 0 and ichi.made < 0).toBe(true)
		expect(ichi.kara - ichi.made >= 50).toBe(true)
		local ni = katachiOf("Attack", 2, 1)
		expect(ni.kara < 0 and ni.made > 0).toBe(true)
		-- 4段目は 180 度の扇のほぼ全部を払う
		local yon = katachiOf("Attack", 4, 1)
		expect(yon.kara - yon.made >= 170).toBe(true)
		expect(yon.kara - yon.made <= 180).toBe(true)
		-- C2 は 120 度の扇の中で傾けて払う
		local c2 = katachiOf("ChargeKogeki", 2, 1)
		expect(c2.katamuki > 0).toBe(true)
		expect(c2.made - c2.kara >= 100).toBe(true)
		-- 6段目と C3 の追い打ちは縦、C1 と C3 の最初の蹴りは突き
		expect(katachiOf("Attack", 6, 1).men).toBe("Tate")
		expect(katachiOf("ChargeKogeki", 3, 2).men).toBe("Tate")
		expect(katachiOf("ChargeKogeki", 1, 1).ugoki).toBe("Tsuki")
		expect(katachiOf("ChargeKogeki", 3, 1).ugoki).toBe("Tsuki")
		-- どの弧も周り全部（300 度以上）には広げない
		local kinds: { [string]: boolean } = {}
		local count = 0
		for _, kumi in kumiList() do
			local katachi = Furinuki.koOf(kumi.shape, kumi.def) :: Furinuki.Katachi
			expect(math.abs(katachi.made - katachi.kara) < 300).toBe(true)
			local kind = `{katachi.men} {katachi.ugoki}`
			if not kinds[kind] then
				kinds[kind] = true
				count += 1
			end
		end
		expect(count >= 3).toBe(true)
	end
)

test(
	"判定の外に出る角度は真ん中の側へ縮め、真ん中でも収まらない弧と直線の判定には出さない",
	function()
		local def: Config.FurinukiKoDef = { Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 90, Made = -90 }
		-- 幅 2 の細い箱では、左右にほとんど開かない
		local hosoi = HitShape.fromDef({ Kind = "Box", Range = 7, Width = 2 }, 8)
		local katachi = Furinuki.koOf(hosoi, def) :: Furinuki.Katachi
		expect(katachi.kara > 0 and katachi.kara < 10).toBe(true)
		expect(katachi.made < 0 and katachi.made > -10).toBe(true)
		expect(katachi.kara).toBeNear(-katachi.made)
		-- 片側だけ広い決め方は、真ん中（右へ 30 度）から両側へ広げる
		local katayori = Furinuki.koOf(
			HitShape.fromDef({ Kind = "Sector", Radius = 8, Angle = 180 }, 8),
			{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = -30, Made = 90 }
		) :: Furinuki.Katachi
		expect(katayori.kara).toBeNear(-30)
		expect(katayori.made > 80 and katayori.made <= 90).toBe(true)
		-- 判定の高さ（8）より高い所の弧と、直線の判定には出さない
		local box = HitShape.fromDef({ Kind = "Box", Range = 7, Width = 8 }, 8)
		expect(Furinuki.koOf(box, { Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 30, Made = -30, Takasa = 6 })).toBe(
			nil
		)
		local line = HitShape.fromDef({ Kind = "Line", Length = 30, Width = 3, Speed = 120 }, 8)
		expect(Furinuki.koOf(line, def)).toBe(nil)
	end
)

test(
	"弧は判定の時刻の Saki 秒前に出し始め、繰り返す判定には回数だけ出し、攻撃の速さで同じ倍率に伸びる",
	function()
		local ichi = Furinuki.of("Jin", "Attack", 1, nil) :: Furinuki.Yotei
		expect(#ichi.ko).toBe(1)
		expect(ichi.ko[1].at).toBeNear(0.05)
		expect(ichi.ko[1].hajime).toBeNear(0.05 - SECTION.Saki)
		expect(ichi.ko[1].hirogari).toBeNear(SECTION.Hirogari)
		expect(ichi.ko[1].nokori).toBeNear(SECTION.Nokori)
		expect(ichi.ko[1].yaw).toBe(0)
		-- C3 は蹴り出し1回と追い打ち3回の4つ
		local c3 = Furinuki.of("Jin", "ChargeKogeki", 3, nil) :: Furinuki.Yotei
		expect(#c3.ko).toBe(4)
		local ats, bango = {}, {}
		for _, ko in c3.ko do
			table.insert(ats, ko.at)
			table.insert(bango, ko.hit)
		end
		expect(bango).toEqual({ 1, 2, 2, 2 })
		for index, at in { 0.14, 0.26, 0.38, 0.5 } do
			expect(ats[index]).toBeNear(at)
		end
		-- 手元の光は一番早い判定の Mae 秒前から、最後の判定の Ato 秒後まで
		expect(c3.aura.from).toBeNear(0.14 - SECTION.Aura.Mae)
		expect(c3.aura.mitsu).toBeNear(0.14)
		expect(c3.aura.kieru).toBeNear(0.5)
		expect(c3.aura.to).toBeNear(0.5 + SECTION.Aura.Ato)
		-- 1段目は判定が 0.05 秒なので、光は行動の開始から
		expect(ichi.aura.from).toBe(0)
		-- 攻撃の速さで行動が 2 倍に伸びると、どの秒も 2 倍
		local base = timelineOf("ChargeKogeki", 1)
		local nobi = Furinuki.of("Jin", "ChargeKogeki", 1, ActionState.duration(base) * 2) :: Furinuki.Yotei
		expect(nobi.ko[1].at).toBeNear(0.36)
		expect(nobi.ko[1].hajime).toBeNear((0.18 - SECTION.Saki) * 2)
		expect(nobi.ko[1].hirogari).toBeNear(SECTION.Hirogari * 2)
		expect(nobi.aura.from).toBeNear((0.18 - SECTION.Aura.Mae) * 2)
		-- 光は行動の終わりを越えない
		for action, steps in SECTION.Waza.Shuriken do
			for step in steps do
				local yotei = Furinuki.of("Jin", action, step, nil) :: Furinuki.Yotei
				expect(yotei.aura.to <= ActionState.duration(timelineOf(action, step))).toBe(true)
				expect(#yotei.ko > 0).toBe(true)
			end
		end
	end
)

test(
	"酉花は刃と別の弧で、手裏剣を投げる技・知らないキャラクターには出さない",
	function()
		local doku = Furinuki.defsOf("Doku", "Attack", 1) :: { Config.FurinukiKoDef }
		local shuriken = Furinuki.defsOf("Shuriken", "Attack", 1) :: { Config.FurinukiKoDef }
		expect(doku[1].Ugoki ~= shuriken[1].Ugoki).toBe(true)
		expect(Furinuki.of("Torika", "Attack", 3, nil)).toBe(nil)
		expect(Furinuki.of("Jin", "Attack", 3, nil)).toBe(nil)
		expect(Furinuki.of("Jin", "ChargeKogeki", 4, nil)).toBe(nil)
		expect(Furinuki.of("Nobody", "Attack", 1, nil)).toBe(nil)
	end
)

test(
	"払いは端から順に節を出して満ちてから薄れ、突きは全部の節を内から外へ広げ、どちらも Nokori 秒の後に消える",
	function()
		local ichi = (Furinuki.of("Jin", "Attack", 1, nil) :: Furinuki.Yotei).ko[1]
		local n = Furinuki.setsuOf(ichi.katachi)
		-- 出し始める前は見えない
		expect((Furinuki.setsuJotaiOf(ichi, 1, n, ichi.hajime - 0.001))).toBe(nil)
		-- 出し始めは1つ目の節だけが満ちた濃さ
		expect((Furinuki.setsuJotaiOf(ichi, 1, n, ichi.hajime))).toBeNear(SECTION.Toumei)
		expect((Furinuki.setsuJotaiOf(ichi, n, n, ichi.hajime))).toBe(nil)
		-- 広げ終わる頃には最後の節も出て、先の節ほど薄れている
		local keika = ichi.hajime + ichi.hirogari
		local saki = Furinuki.setsuJotaiOf(ichi, 1, n, keika) :: number
		local ato = Furinuki.setsuJotaiOf(ichi, n, n, keika) :: number
		expect(saki > ato).toBe(true)
		expect(saki < 1).toBe(true)
		-- 消え終わったら見えない
		for i = 1, n do
			expect((Furinuki.setsuJotaiOf(ichi, i, n, Furinuki.owariOf(ichi)))).toBe(nil)
		end
		-- 突きは始めに全部の節が TsukiKara 倍の半径で出て、Hirogari 秒で 1 倍まで広がる
		local c1 = (Furinuki.of("Jin", "ChargeKogeki", 1, nil) :: Furinuki.Yotei).ko[1]
		local m = Furinuki.setsuOf(c1.katachi)
		for i = 1, m do
			local toumei, scale = Furinuki.setsuJotaiOf(c1, i, m, c1.hajime)
			expect(toumei).toBeNear(SECTION.Toumei)
			expect(scale).toBeNear(SECTION.TsukiKara)
		end
		local _, hiroi = Furinuki.setsuJotaiOf(c1, 1, m, c1.hajime + c1.hirogari)
		expect(hiroi).toBeNear(1)
		expect((Furinuki.setsuJotaiOf(c1, 1, m, Furinuki.owariOf(c1)))).toBe(nil)
	end
)

test(
	"手元の光は出始めから判定の時刻へ濃くなり、最後の判定の後に薄れて消える",
	function()
		local mado: Furinuki.AuraMado = { from = 0.1, mitsu = 0.2, kieru = 0.5, to = 0.6 }
		expect(Furinuki.auraOf(mado, 0.05)).toBe(0)
		expect(Furinuki.auraOf(mado, 0.15)).toBeNear(0.5)
		expect(Furinuki.auraOf(mado, 0.2)).toBe(1)
		expect(Furinuki.auraOf(mado, 0.4)).toBe(1)
		expect(Furinuki.auraOf(mado, 0.55)).toBeNear(0.5)
		expect(Furinuki.auraOf(mado, 0.61)).toBe(0)
		-- 出始めと満ちる時刻が同じ（行動の開始に判定がある）ときは、出始めから満ちている
		expect(Furinuki.auraOf({ from = 0, mitsu = 0, kieru = 0.05, to = 0.13 }, 0)).toBe(1)
	end
)

test("帯の太さは真ん中が Haba で、両端は HabaSaisho 倍の三日月", function()
	local katachi = (Furinuki.of("Jin", "Attack", 2, nil) :: Furinuki.Yotei).ko[1].katachi
	expect(Furinuki.habaOf(katachi, 0.5)).toBeNear(SECTION.Haba)
	expect(Furinuki.habaOf(katachi, 0)).toBeNear(SECTION.Haba * SECTION.HabaSaisho)
	expect(Furinuki.habaOf(katachi, 1)).toBeNear(SECTION.Haba * SECTION.HabaSaisho)
	expect(Furinuki.habaOf(katachi, 0.25) < Furinuki.habaOf(katachi, 0.5)).toBe(true)
	-- 節は SetsuKakudo 度ごと
	expect(Furinuki.setsuOf(katachi)).toBe(math.ceil((katachi.made - katachi.kara) / SECTION.SetsuKakudo))
end)

-- 派手な見た目（#49 の PM判断 2026-10-30 23:32）

local HADE = SECTION.Hade

-- 刃の弧を出す技（行動と段）
local WAZA: { { action: string, step: number } } = {
	{ action = "Attack", step = 1 },
	{ action = "Attack", step = 2 },
	{ action = "Attack", step = 4 },
	{ action = "Attack", step = 6 },
	{ action = "ChargeKogeki", step = 1 },
	{ action = "ChargeKogeki", step = 2 },
	{ action = "ChargeKogeki", step = 3 },
}

local function hadeYoteiOf(action: string, step: number): Furinuki.Yotei
	return Furinuki.of("Jin", action, step, nil, true) :: Furinuki.Yotei
end

-- 技の判定 hit の判定の形
local function shapeOf(action: string, step: number, hit: number): HitShape.Shape
	return HitShape.fromDef(hitsOf(timelineOf(action, step))[hit].Shape, Config.Hitbox.Height)
end

-- 派手な見た目の弧の帯（外の光 Kasa か芯 Shin）を、Beam と同じ3次のベジェ曲線（制御点は始めの点から線の向きへ、終わりの
-- 点から線の逆の向きへ曲がりの長さ）で節ごとに 8 つに分け、各点から曲線の向きに直交する 32 の向きへ太さ（両端の太さの間を
-- 線形に）の半分ずらした点がどれも判定の中か。外へ出る所があれば、その説明を返す
local function hadeObiNoSoto(
	shape: HitShape.Shape,
	katachi: Furinuki.Katachi,
	sou: Furinuki.Sou,
	scale: number
): string?
	local n = Furinuki.setsuOf(katachi)
	local obi = Furinuki.obiOf(katachi, sou, n, scale)
	local function habaAt(u: number): number
		return if sou == "Shin" then Furinuki.shinHabaOf(katachi, u) else Furinuki.habaOf(katachi, u)
	end
	for i = 1, n do
		local p0, p3 = obi.ten[i], obi.ten[i + 1]
		local p1 = p0 + obi.sessen[i] * obi.kyoku[i]
		local p2 = p3 - obi.sessen[i + 1] * obi.kyoku[i]
		local w0, w1 = habaAt((i - 1) / n), habaAt(i / n)
		for k = 0, 8 do
			local t = k / 8
			local mt = 1 - t
			local p = p0 * (mt * mt * mt) + p1 * (3 * mt * mt * t) + p2 * (3 * mt * t * t) + p3 * (t * t * t)
			local d = (p1 - p0) * (3 * mt * mt) + (p2 - p1) * (6 * mt * t) + (p3 - p2) * (3 * t * t)
			local sessen = vector.normalize(d)
			local yoko = if math.abs(sessen.y) < 0.9 then vector.create(0, 1, 0) else vector.create(1, 0, 0)
			local e1 = vector.normalize(vector.cross(sessen, yoko))
			local e2 = vector.cross(sessen, e1)
			local haba = w0 + (w1 - w0) * t
			for j = 0, 31 do
				local angle = j / 32 * math.pi * 2
				local q = p + (e1 * math.cos(angle) + e2 * math.sin(angle)) * (haba / 2)
				if not HitShape.test(shape, GENTEN, q, GOSA) then
					return `{sou} の節 {i} の t={t}（scale {scale}）`
				end
			end
		end
	end
	return nil
end

test("KisekiHade が false のときだけ今までの見た目で、nil と true は派手な見た目", function()
	expect(Furinuki.HADE_ATTRIBUTE).toBe("KisekiHade")
	expect(Furinuki.hadeOf(nil)).toBe(true)
	expect(Furinuki.hadeOf(true)).toBe(true)
	expect(Furinuki.hadeOf(false)).toBe(false)
	for _, waza in WAZA do
		-- 今までの見た目は、派手な見た目を足す前と同じ予定（派手な見た目の値を持たない）
		local mae = Furinuki.of("Jin", waza.action, waza.step, nil, false) :: Furinuki.Yotei
		expect(mae).toEqual(Furinuki.of("Jin", waza.action, waza.step, nil))
		expect(mae.hade).toBe(nil)
		for _, ko in mae.ko do
			expect(ko.hade).toBe(nil)
			expect(ko.shime).toBe(nil)
			expect(ko.katachi.hade).toBe(nil)
			expect(ko.katachi.mawashi).toBe(nil)
			expect(ko.katachi.taoshi).toBe(nil)
		end
		local hade = hadeYoteiOf(waza.action, waza.step)
		expect(hade.hade).toBe(true)
		expect(#hade.ko).toBe(#mae.ko)
		for index, ko in hade.ko do
			expect(ko.hade).toBe(true)
			expect(ko.katachi.hade).toBe(true)
			-- 判定の時刻は同じ
			expect(ko.at).toBeNear(mae.ko[index].at)
		end
	end
	-- 6段目の今までの見た目は縦の面のまま
	local roku = (Furinuki.of("Jin", "Attack", 6, nil, false) :: Furinuki.Yotei).ko[1].katachi
	expect(roku.men).toBe("Tate")
	expect(roku.kara).toBeNear(120)
end)

test(
	"派手な見た目の弧は、外の光と芯の2層とも、曲げた節の帯の太さまで含めて判定の形の中に収まり、外の縁は今までと同じ所",
	function()
		for _, waza in WAZA do
			for _, ko in hadeYoteiOf(waza.action, waza.step).ko do
				local katachi = ko.katachi
				local shape = shapeOf(waza.action, waza.step, ko.hit)
				local todoku = Furinuki.todokuOf(shape) :: number
				expect(katachi.hankei + katachi.haba / 2).toBeNear(todoku * SECTION.HankeiWariai)
				expect(katachi.haba).toBeNear(Furinuki.yakuOf(ko.shime, ko.kaeshi).Haba)
				local kara = katachi.tsukiKara :: number
				local scales = if katachi.ugoki == "Tsuki" then { kara, (kara + 1) / 2, 1 } else { 1 }
				for _, scale in scales do
					for _, sou in { "Kasa", "Shin" } :: { Furinuki.Sou } do
						local soto = hadeObiNoSoto(shape, katachi, sou, scale)
						if soto then
							error(
								`{waza.action} {waza.step} の判定 {ko.hit} の弧の {soto} が判定の外に出る`,
								0
							)
						end
					end
				end
			end
		end
	end
)

test(
	"派手な見た目の弧の曲げた節は円弧に沿い、隣の節と同じ点で同じ向きにつながる",
	function()
		for _, waza in WAZA do
			for _, ko in hadeYoteiOf(waza.action, waza.step).ko do
				local katachi = ko.katachi
				local n = Furinuki.setsuOf(katachi)
				-- 節は SetsuKakudo 度ごと
				expect(n).toBe(math.max(math.ceil(math.abs(katachi.made - katachi.kara) / HADE.SetsuKakudo), 2))
				local obi = Furinuki.obiOf(katachi, "Kasa", n, 1)
				expect(#obi.ten).toBe(n + 1)
				expect(#obi.sessen).toBe(n + 1)
				expect(#obi.kyoku).toBe(n)
				local center = vector.create(0, katachi.takasa, 0)
				local hosen = Furinuki.hosenOf(katachi)
				for i = 1, n do
					-- 節の真ん中（ベジェ曲線の t = 0.5）は、弧の半径から 0.01 スタッドの中
					local p0, p3 = obi.ten[i], obi.ten[i + 1]
					local p1 = p0 + obi.sessen[i] * obi.kyoku[i]
					local p2 = p3 - obi.sessen[i + 1] * obi.kyoku[i]
					local mannaka = (p0 + p1 * 3 + p2 * 3 + p3) / 8
					expect(math.abs(vector.magnitude(mannaka - center) - katachi.hankei) < 0.01).toBe(true)
				end
				for index, sessen in obi.sessen do
					-- 線の向きは単位の長さで面の中（Attachment の向きの X と Y の軸を面の法線とで作れる。vector は 32 ビットの小数）
					expect(vector.magnitude(sessen)).toBeNear(1)
					expect(math.abs(vector.dot(sessen, hosen)) < 1e-4).toBe(true)
					-- 線の向きは点から次の点の側へ
					if index <= n then
						expect(vector.dot(sessen, obi.ten[index + 1] - obi.ten[index]) > 0).toBe(true)
					end
				end
				-- 芯の線も面の中
				for _, sessen in Furinuki.obiOf(katachi, "Shin", n, 1).sessen do
					expect(math.abs(vector.dot(sessen, hosen)) < 1e-4).toBe(true)
				end
			end
		end
	end
)

test(
	"締めの一閃は 6段目・C1・C2・C3 の最後の追い打ちだけで、連撃より太く白く明るく長く残り、色が違う",
	function()
		local shimeOf: { [string]: { boolean } } = {}
		for _, waza in WAZA do
			local list: { boolean } = {}
			for _, ko in hadeYoteiOf(waza.action, waza.step).ko do
				table.insert(list, ko.shime == true)
			end
			shimeOf[`{waza.action}{waza.step}`] = list
		end
		expect(shimeOf).toEqual({
			Attack1 = { false },
			Attack2 = { false },
			Attack4 = { false },
			Attack6 = { true },
			ChargeKogeki1 = { true },
			ChargeKogeki2 = { true },
			ChargeKogeki3 = { false, false, false, true },
		})
		local ren, shime = HADE.Yaku.Ren, HADE.Yaku.Shime
		expect(shime.Haba > ren.Haba).toBe(true)
		expect(shime.Shin > ren.Shin).toBe(true)
		expect(shime.Akarusa > ren.Akarusa).toBe(true)
		expect(shime.Nokori > ren.Nokori).toBe(true)
		expect(shime.Toumei < ren.Toumei).toBe(true)
		expect(shime.ShinToumei <= ren.ShinToumei).toBe(true)
		expect(shime.Kiseki.Nokori > ren.Kiseki.Nokori).toBe(true)
		expect(shime.Kiseki.Akarusa > ren.Kiseki.Akarusa).toBe(true)
		expect(shime.AuraFukurami > ren.AuraFukurami).toBe(true)
		expect(shime.Iro[1] ~= ren.Iro[1] or shime.Iro[2] ~= ren.Iro[2] or shime.Iro[3] ~= ren.Iro[3]).toBe(true)
		-- 芯は外の光より細い（どちらの役目も）
		expect(ren.Shin < ren.Haba and shime.Shin < shime.Haba).toBe(true)
		-- 締めの弧は締めの秒で出る
		local c3 = hadeYoteiOf("ChargeKogeki", 3).ko
		expect(c3[4].nokori).toBeNear(shime.Nokori)
		expect(c3[4].hajime).toBeNear(0.5 - shime.Saki)
		expect(c3[3].nokori).toBeNear(ren.Nokori)
		expect(c3[3].katachi.haba).toBeNear(ren.Haba)
		expect(c3[4].katachi.haba).toBeNear(shime.Haba)
	end
)

test(
	"派手な見た目の弧は判定の時刻の前は抑えて判定の時刻に満ち、払いは振り抜く先が一番明るく太く、通った後ろへ薄く細く消える",
	function()
		local ichi = hadeYoteiOf("Attack", 1).ko[1]
		local n = Furinuki.setsuOf(ichi.katachi)
		expect(ichi.hajime).toBeNear(0.05 - HADE.Yaku.Ren.Saki)
		-- 出し始める前と、まだ届いていない点は無い
		expect((Furinuki.hadeTenOf(ichi, 0, n, ichi.hajime - 0.001))).toBe(nil)
		expect((Furinuki.hadeTenOf(ichi, n, n, ichi.hajime))).toBe(nil)
		-- 出し始めは抑えた濃さと太さ
		local koi, futosa = Furinuki.hadeTenOf(ichi, 0, n, ichi.hajime)
		expect(koi).toBeNear(HADE.MaeKoi)
		expect(futosa).toBeNear(HADE.MaeHaba)
		-- 判定の時刻に、届いたばかりの点が満ちる
		local sakiKoi, sakiFutosa = Furinuki.tsutsumiOf(ichi, ichi.at)
		expect(sakiKoi).toBeNear(1)
		expect(sakiFutosa).toBeNear(1)
		-- 払い終わった時、先の点ほど濃く太い（振り抜く先が一番明るく、後ろへ尾を引く）
		local owatta = ichi.hajime + ichi.hirogari
		local maeKoi, maeFutosa = -1, -1
		for v = 0, n do
			local a, w = Furinuki.hadeTenOf(ichi, v, n, owatta)
			expect(a ~= nil).toBe(true)
			expect((a :: number) > maeKoi).toBe(true)
			expect(w > maeFutosa).toBe(true)
			maeKoi, maeFutosa = a :: number, w
		end
		expect(maeKoi).toBeNear(1)
		local ato = Furinuki.hadeTenOf(ichi, 0, n, owatta) :: number
		expect(ato < 0.5).toBe(true)
		-- どの時刻も濃さは 0〜1、太さの倍率は 1 以下で、消え終わる時刻には全部の点が消える
		local keika = ichi.hajime
		while keika < Furinuki.owariOf(ichi) do
			for v = 0, n do
				local a, w = Furinuki.hadeTenOf(ichi, v, n, keika)
				if a then
					expect(a >= 0 and a <= 1).toBe(true)
					expect(w > 0 and w <= 1).toBe(true)
				end
			end
			keika += 0.005
		end
		for v = 0, n do
			expect((Furinuki.hadeTenOf(ichi, v, n, Furinuki.owariOf(ichi)))).toBe(0)
		end
		-- 今までの見た目より早く消える（連撃）
		local mae = (Furinuki.of("Jin", "Attack", 1, nil) :: Furinuki.Yotei).ko[1]
		expect(Furinuki.owariOf(ichi) < Furinuki.owariOf(mae)).toBe(true)
		-- 芯の明るさは出し始めの 1 から判定の時刻に役目の Akarusa まで上がり、PikaNokori 秒で 1 に戻る
		expect(Furinuki.akarusaOf(ichi, ichi.hajime)).toBeNear(1)
		expect(Furinuki.akarusaOf(ichi, ichi.at)).toBeNear(HADE.Yaku.Ren.Akarusa)
		expect(Furinuki.akarusaOf(ichi, ichi.at + HADE.PikaNokori)).toBeNear(1)
		local roku = hadeYoteiOf("Attack", 6).ko[1]
		expect(Furinuki.akarusaOf(roku, roku.at)).toBeNear(HADE.Yaku.Shime.Akarusa)
		-- 突きは全部の点が同じ様子で、Hade の TsukiKara 倍の半径から広がる
		local c1 = hadeYoteiOf("ChargeKogeki", 1).ko[1]
		local m = Furinuki.setsuOf(c1.katachi)
		expect(Furinuki.scaleOf(c1, c1.hajime)).toBeNear(HADE.TsukiKara)
		expect(Furinuki.scaleOf(c1, c1.hajime + c1.hirogari)).toBeNear(1)
		local hajimeKoi = Furinuki.hadeTenOf(c1, 0, m, c1.hajime)
		expect(hajimeKoi).toBeNear(HADE.MaeKoi)
		expect(Furinuki.hadeTenOf(c1, m, m, c1.hajime + 0.03)).toBeNear(
			(Furinuki.hadeTenOf(c1, 0, m, c1.hajime + 0.03)) :: number
		)
	end
)

test(
	"派手な見た目の弧は、後ろのやや上のカメラから面が真横に見えず、6段目と C3 の追い打ちは頭の上へ高く伸ばさない",
	function()
		-- 体の真後ろの上から 15 度見下ろすカメラの向き
		local shisen = vector.create(0, -math.sin(math.rad(15)), -math.cos(math.rad(15)))
		for _, waza in WAZA do
			for _, ko in hadeYoteiOf(waza.action, waza.step).ko do
				local hosen = Furinuki.hosenOf(ko.katachi)
				expect(vector.magnitude(hosen)).toBeNear(1)
				if math.abs(vector.dot(hosen, shisen)) < 0.2 then
					error(
						`{waza.action} {waza.step} の判定 {ko.hit} の弧の面が後ろのカメラから真横に見える`,
						0
					)
				end
			end
		end
		-- 今までの見た目の縦の面は真横に見える（直す前の Studio の撮影の柱）
		local mae = (Furinuki.of("Jin", "Attack", 6, nil) :: Furinuki.Yotei).ko[1].katachi
		expect(math.abs(vector.dot(Furinuki.hosenOf(mae), shisen)) < 0.05).toBe(true)
		-- 6段目と C3 の追い打ちの外の光の帯は、判定の原点から 7 スタッドより上へ出ない（今までの 6段目は 8.8 まで）
		for _, waza in { { action = "Attack", step = 6 }, { action = "ChargeKogeki", step = 3 } } do
			for _, ko in hadeYoteiOf(waza.action, waza.step).ko do
				local katachi = ko.katachi
				local n = 24
				for v = 0, n do
					local u = v / n
					local top = Furinuki.tenOf(katachi, u, 1).y + Furinuki.habaOf(katachi, u) / 2
					expect(top <= 7).toBe(true)
				end
			end
		end
		-- 6段目は頭の前の上から前の下へ払う
		local roku = hadeYoteiOf("Attack", 6).ko[1].katachi
		expect(roku.kara > 45 and roku.made < 0).toBe(true)
		expect(Furinuki.tenOf(roku, 1, 1).z < 0).toBe(true)
		-- C3 の追い打ちは前の縁が上がる突き
		local oiuchi = hadeYoteiOf("ChargeKogeki", 3).ko[2].katachi
		expect(oiuchi.ugoki).toBe("Tsuki")
		expect(Furinuki.tenOf(oiuchi, 0.5, 1).y > 2).toBe(true)
		expect(Furinuki.tenOf(oiuchi, 0.5, 1).z < 0).toBe(true)
	end
)

test(
	"派手な見た目の帯の太さは、払いは振り抜く先の側に山があり、両端は鋭く、芯は外の光より細い",
	function()
		local katachi = hadeYoteiOf("Attack", 2).ko[1].katachi
		expect(Furinuki.habaOf(katachi, HADE.Yama)).toBeNear(katachi.haba)
		expect(Furinuki.habaOf(katachi, 0)).toBeNear(katachi.haba * HADE.HabaSaisho)
		expect(Furinuki.habaOf(katachi, 1)).toBeNear(katachi.haba * HADE.HabaSaisho)
		expect(Furinuki.habaOf(katachi, 0.8) > Furinuki.habaOf(katachi, 0.2)).toBe(true)
		for v = 0, 10 do
			local u = v / 10
			expect(Furinuki.shinHabaOf(katachi, u) < Furinuki.habaOf(katachi, u)).toBe(true)
		end
		-- 突きは真ん中に山
		local c1 = hadeYoteiOf("ChargeKogeki", 1).ko[1].katachi
		expect(Furinuki.habaOf(c1, 0.5)).toBeNear(c1.haba)
		expect(Furinuki.habaOf(c1, 0.3)).toBeNear(Furinuki.habaOf(c1, 0.7))
	end
)

test(
	"派手な見た目の手元の光は、判定の時刻の前後に膨らみ、締めの判定では締めの光",
	function()
		local c3 = hadeYoteiOf("ChargeKogeki", 3)
		local ma = c3.yamaMa :: number
		expect(ma).toBeNear(HADE.Aura.YamaMa)
		expect(c3.aura.from).toBeNear(0.14 - HADE.Aura.Mae)
		expect(c3.aura.to).toBeNear(0.5 + HADE.Aura.Ato)
		local koi, yama, shime = Furinuki.hadeAuraOf(c3, 0.14)
		expect(koi).toBeNear(1)
		expect(yama).toBeNear(1)
		expect(shime).toBe(false)
		local _, yama2, shime2 = Furinuki.hadeAuraOf(c3, 0.5)
		expect(yama2).toBeNear(1)
		expect(shime2).toBe(true)
		-- 判定と判定の真ん中（0.06 秒離れる）では膨らまない
		local _, yama3 = Furinuki.hadeAuraOf(c3, 0.2)
		expect(yama3).toBe(0)
		local _, yama4 = Furinuki.hadeAuraOf(c3, 0.14 + ma / 2)
		expect(yama4).toBeNear(0.5)
	end
)

test("派手な見た目の弧の Beam は、どの技でも同時に 40 本まで", function()
	for _, waza in WAZA do
		local yotei = hadeYoteiOf(waza.action, waza.step)
		local duration = ActionState.duration(timelineOf(waza.action, waza.step))
		local keika = 0
		while keika <= duration do
			local kazu = 0
			for _, ko in yotei.ko do
				if keika >= ko.hajime and keika < Furinuki.owariOf(ko) then
					-- 外の光と芯の2層
					kazu += Furinuki.setsuOf(ko.katachi) * 2
				end
			end
			expect(kazu <= 40).toBe(true)
			keika += 0.01
		end
	end
end)

test(
	"ガードカウンターは派手な見た目で返しの弧1つ（金の太い2層、判定の扇の中）と受けの集中光を出し、今までの見た目は1層の弧だけ",
	function()
		local kaeshi = HADE.Yaku.Kaeshi
		local yotei = Furinuki.of("Jin", GuardCounter.ACTION, nil, nil, true) :: Furinuki.Yotei
		expect(#yotei.ko).toBe(1)
		local ko = yotei.ko[1]
		expect(ko.kaeshi).toBe(true)
		expect(ko.shime).toBe(false)
		local hantei = Config.GuardCounter.Timeline.Startup
		expect(ko.at).toBeNear(hantei)
		expect(ko.hajime).toBeNear(hantei - kaeshi.Saki)
		expect(ko.hirogari).toBeNear(kaeshi.Hirogari)
		expect(ko.nokori).toBeNear(kaeshi.Nokori)
		local katachi = ko.katachi
		expect(katachi.haba).toBeNear(kaeshi.Haba)
		expect(katachi.shin).toBeNear(kaeshi.Shin)
		-- 外の縁は届く距離（扇の半径 8）の HankeiWariai 倍で、2層とも曲げた節の帯の太さまで扇（140 度）の中
		local shape = HitShape.fromDef(Config.GuardCounter.Timeline.Hits[1].Shape, Config.Hitbox.Height)
		expect(katachi.hankei + katachi.haba / 2).toBeNear(8 * SECTION.HankeiWariai)
		-- 右の拳の突きに合わせた、前へ内から外へ広げる衝撃（突き）。広げ始めから広げ終わりまで判定の中
		expect(katachi.ugoki).toBe("Tsuki")
		local kara = katachi.tsukiKara :: number
		for _, scale in { kara, (kara + 1) / 2, 1 } do
			for _, sou in { "Kasa", "Shin" } :: { Furinuki.Sou } do
				local soto = hadeObiNoSoto(shape, katachi, sou, scale)
				if soto then
					error(`返しの弧の {soto} が判定の外に出る`, 0)
				end
			end
		end
		-- 返しは締めより太く明るく、締めより早く消え、連撃より速く広げる
		local shime, ren = HADE.Yaku.Shime, HADE.Yaku.Ren
		expect(kaeshi.Haba > shime.Haba).toBe(true)
		expect(kaeshi.Akarusa > shime.Akarusa).toBe(true)
		expect(kaeshi.Nokori < shime.Nokori).toBe(true)
		expect(kaeshi.Hirogari < ren.Hirogari).toBe(true)
		expect(Furinuki.akarusaOf(ko, ko.at)).toBeNear(kaeshi.Akarusa)
		-- 受けの集中光は行動の開始から返しの判定の時刻へ集め、Uke.Nokori 秒で消える
		local uke = yotei.uke :: Furinuki.UkeMado
		expect(uke ~= nil).toBe(true)
		expect(uke.from).toBeNear(0)
		expect(uke.at).toBeNear(hantei)
		expect(uke.to).toBeNear(hantei + HADE.Uke.Nokori)
		local kasa0, kasaKoi0, shin0, shinKoi0 = Furinuki.ukeOf(uke, 0)
		local kasa1, kasaKoi1, shin1, shinKoi1 = Furinuki.ukeOf(uke, hantei - 0.001)
		expect(kasa0).toBeNear(HADE.Uke.Kasa)
		expect(shin0).toBeNear(HADE.Uke.ShinHajime)
		expect(kasa1 < kasa0 and shin1 > shin0).toBe(true)
		expect(kasaKoi1 > kasaKoi0 and shinKoi1 > shinKoi0).toBe(true)
		local kasa2, kasaKoi2, shin2, shinKoi2 = Furinuki.ukeOf(uke, hantei + HADE.Uke.Nokori / 2)
		expect(kasa2).toBe(0)
		expect(kasaKoi2).toBe(0)
		expect(shin2 > HADE.Uke.ShinMitsu and shinKoi2 < 1).toBe(true)
		local _, _, _, shinKoi3 = Furinuki.ukeOf(uke, uke.to)
		expect(shinKoi3).toBe(0)
		-- 手元の光の膨らみは返しの役目
		local _, _, auraShime, auraKaeshi = Furinuki.hadeAuraOf(yotei, hantei)
		expect(auraShime).toBe(false)
		expect(auraKaeshi).toBe(true)
		-- 今までの見た目は1層の弧だけで、受けの集中光も役目も無い
		local mae = Furinuki.of("Jin", GuardCounter.ACTION, nil, nil, false) :: Furinuki.Yotei
		expect(#mae.ko).toBe(1)
		expect(mae.ko[1].kaeshi).toBe(nil)
		expect(mae.uke).toBe(nil)
		-- 石舟斎も同じ返しの弧と受けの集中光を出し、ほかの技には受けの集中光を出さない
		local sekishusai = Furinuki.of("Sekishusai", GuardCounter.ACTION, nil, nil, true) :: Furinuki.Yotei
		expect(sekishusai.ko[1].kaeshi).toBe(true)
		expect(sekishusai.uke ~= nil).toBe(true)
		expect(hadeYoteiOf("Attack", 1).uke).toBe(nil)
		expect((Furinuki.of("Sekishusai", "Attack", 1, nil, true) :: Furinuki.Yotei).uke).toBe(nil)
	end
)

test(
	"ガードカウンターの返しの弧は、武器種の扇を広げても変わらず、武器種で共通の扇から決める（#428）",
	function()
		local kyotsu = Config.GuardCounter.Timeline
		local hits = hitsOf(kyotsu)
		for _, characterId in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
			local character = Characters.get(characterId) :: Characters.Character
			for _, enshutsu in { "Genko", "C4", "Hirameki" } :: { GuardCounterEnshutsu.Enshutsu } do
				for _, hade in { true, false } do
					local yotei =
						Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, hade, enshutsu) :: Furinuki.Yotei
					-- 共通のタイムラインから同じ決め方で組んだ予定と同じ
					local defs =
						Furinuki.defsOf(character.bukishu, GuardCounter.ACTION, nil, enshutsu) :: { Config.FurinukiKoDef }
					local kae = GuardCounterEnshutsu.furinukiKaeOf(character.bukishu, enshutsu)
					expect(yotei).toEqual(Furinuki.yoteiOf(kyotsu, kyotsu, defs, hade, kae))
					-- 弧は1つ出ていて（広げた扇の高さに収まらずに消えていない）、外の縁は共通の扇の届く距離の HankeiWariai 倍
					expect(#yotei.ko).toBe(1)
					local katachi = yotei.ko[1].katachi
					expect(katachi.hankei + katachi.haba / 2).toBeNear(
						(hits[1].Shape.Radius :: number) * SECTION.HankeiWariai
					)
				end
			end
		end
	end
)

test(
	"ガードカウンターの C4 参考案の返しの弧は、キャラクターごとの払いで、2層とも判定の扇の中に収まる（#56）",
	function()
		local shape = HitShape.fromDef(Config.GuardCounter.Timeline.Hits[1].Shape, Config.Hitbox.Height)
		local hantei = Config.GuardCounter.Timeline.Startup
		local men: { [string]: Furinuki.Men } = { Jin = "Tate", Torika = "Tate", Sekishusai = "Yoko", KanaOni = "Yoko" }
		for characterId, omote in men do
			local yotei = Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, true, "C4") :: Furinuki.Yotei
			expect(#yotei.ko).toBe(1)
			local ko = yotei.ko[1]
			expect(ko.kaeshi).toBe(true)
			expect(ko.at).toBeNear(hantei)
			local katachi = ko.katachi
			expect(katachi.men).toBe(omote)
			expect(katachi.ugoki).toBe("Harai")
			-- 潰れずに弧として読める開き
			expect(math.abs(katachi.kara - katachi.made) >= 40).toBe(true)
			for _, sou in { "Kasa", "Shin" } :: { Furinuki.Sou } do
				local soto = hadeObiNoSoto(shape, katachi, sou, 1)
				if soto then
					error(`{characterId} の C4 参考案の返しの弧の {soto} が判定の外に出る`, 0)
				end
			end
			-- 水平の払いは前の扇（±70 度）の中だけで、後ろへ回らない
			if omote == "Yoko" then
				expect(math.abs(katachi.kara) <= 70 and math.abs(katachi.made) <= 70).toBe(true)
				-- 右から左へ払う（回転斬りが前を通る向き）
				expect(katachi.kara > katachi.made).toBe(true)
			end
			-- 受けの集中光は現行と同じ
			expect((yotei.uke :: Furinuki.UkeMado).at).toBeNear(hantei)
			-- 今までの見た目でも弧を1つ出す
			local mae = Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, false, "C4") :: Furinuki.Yotei
			expect(#mae.ko).toBe(1)
			-- 現行（省いても同じ）は突きの弧のまま
			for _, genko in
				{
					Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, true, "Genko"),
					Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, true),
				}
			do
				expect((genko :: Furinuki.Yotei).ko[1].katachi.ugoki).toBe("Tsuki")
			end
		end
		-- 金鬼は太い帯
		local kanaoni = (Furinuki.of("KanaOni", GuardCounter.ACTION, nil, nil, true, "C4") :: Furinuki.Yotei).ko[1]
		local sekishusai = (Furinuki.of("Sekishusai", GuardCounter.ACTION, nil, nil, true, "C4") :: Furinuki.Yotei).ko[1]
		expect(kanaoni.katachi.haba > sekishusai.katachi.haba).toBe(true)
		-- ほかの技の弧は演出の案で変わらない
		local a = Furinuki.of("Jin", "Attack", 1, nil, true, "C4") :: Furinuki.Yotei
		local b = Furinuki.of("Jin", "Attack", 1, nil, true) :: Furinuki.Yotei
		expect(a.ko[1].katachi).toEqual(b.ko[1].katachi)
	end
)

test(
	"刀セットと斬馬刀セットの弧は12の技のどれにも出て、派手な見た目でも2層とも判定の中に収まり、判定の届く距離の近くまで届く（#141）",
	function()
		for bukishu, characterId in { Katana = "Sekishusai", Zanbato = "KanaOni" } do
			for _, action in { "Attack", "ChargeKogeki" } do
				for step = 1, 6 do
					local timeline = timelineOf(action, step, bukishu)
					local yotei = Furinuki.of(characterId, action, step, nil, true) :: Furinuki.Yotei
					expect(yotei ~= nil).toBe(true)
					expect(#yotei.ko > 0).toBe(true)
					for _, ko in yotei.ko do
						local katachi = ko.katachi
						local shape = HitShape.fromDef(hitsOf(timeline)[ko.hit].Shape, Config.Hitbox.Height)
						expect(katachi.hankei + katachi.haba / 2).toBeNear(
							(Furinuki.todokuOf(shape) :: number) * SECTION.HankeiWariai
						)
						local kara = katachi.tsukiKara :: number
						local scales = if katachi.ugoki == "Tsuki" then { kara, (kara + 1) / 2, 1 } else { 1 }
						for _, scale in scales do
							for _, sou in { "Kasa", "Shin" } :: { Furinuki.Sou } do
								local soto = hadeObiNoSoto(shape, katachi, sou, scale)
								if soto then
									error(
										`{bukishu} {action} {step} の判定 {ko.hit} の弧の {soto} が判定の外に出る`,
										0
									)
								end
							end
						end
					end
				end
			end
		end
		-- 回転斬りは周り全部を払い、唐竹割りと大上段は縦
		local go = (Furinuki.of("Sekishusai", "Attack", 5, nil, true) :: Furinuki.Yotei).ko[1].katachi
		expect(math.abs(go.made - go.kara) >= 300).toBe(true)
		expect((Furinuki.of("Sekishusai", "Attack", 6, nil, true) :: Furinuki.Yotei).ko[1].katachi.men).toBe("Tate")
		expect((Furinuki.of("Sekishusai", "ChargeKogeki", 6, nil, true) :: Furinuki.Yotei).ko[1].katachi.men).toBe(
			"Tate"
		)
	end
)

test(
	"金鬼の弧は判定の半径まで広がり、払いは扇のほぼ全部を通り、太さは刃より太く、石舟斎より遠い（#141）",
	function()
		for _, action in { "Attack", "ChargeKogeki" } do
			for step = 1, 6 do
				local timeline = timelineOf(action, step, "Zanbato")
				local kanaOni = Furinuki.of("KanaOni", action, step, nil, true) :: Furinuki.Yotei
				local sekishusai = Furinuki.of("Sekishusai", action, step, nil, true) :: Furinuki.Yotei
				for _, ko in kanaOni.ko do
					local katachi = ko.katachi
					local hit = hitsOf(timeline)[ko.hit]
					local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
					local todoku = Furinuki.todokuOf(shape) :: number
					-- 帯の外の縁は判定の半径の HankeiWariai 倍で、12 スタッドより先
					expect(katachi.hankei + katachi.haba / 2).toBeNear(todoku * SECTION.HankeiWariai)
					expect(katachi.hankei + katachi.haba / 2 >= 11.9).toBe(true)
					expect(katachi.haba).toBeNear(Furinuki.yakuOf(ko.shime, ko.kaeshi).Haba * 1.5)
					expect(katachi.shin :: number).toBeNear(Furinuki.yakuOf(ko.shime, ko.kaeshi).Shin * 1.5)
					-- 外の縁は同じ技の石舟斎の弧より先か同じ（C6 はどちらも奥行き 14）
					local seki = sekishusai.ko[1].katachi
					expect(katachi.hankei + katachi.haba / 2 >= seki.hankei + seki.haba / 2 - 1e-9).toBe(true)
					-- 水平の払いは、扇の角度の 8 割以上を通る
					if katachi.men == "Yoko" and hit.Shape.Kind == "Sector" then
						local kaku = math.abs(katachi.made - katachi.kara)
						expect(kaku >= (hit.Shape.Angle :: number) * 0.8).toBe(true)
					end
				end
			end
		end
		-- 太さを指定しない弧は今までの太さ（刃と石舟斎）
		local jin = (Furinuki.of("Jin", "Attack", 1, nil, true) :: Furinuki.Yotei).ko[1]
		expect(jin.katachi.haba).toBeNear(HADE.Yaku.Ren.Haba)
	end
)

test(
	"ガードカウンターの閃きの案は、武器種ごとの太さの弧を判定の扇の中に出し、受けの集中光と手元の光を出さない（#56）",
	function()
		local shape = HitShape.fromDef(Config.GuardCounter.Timeline.Hits[1].Shape, Config.Hitbox.Height)
		local hantei = Config.GuardCounter.Timeline.Startup
		local yakus = Config.GuardCounter.Hirameki.Yaku
		local bukishus = { Jin = "Shuriken", Torika = "Doku", Sekishusai = "Katana", KanaOni = "Zanbato" }
		for characterId, bukishu in bukishus do
			local yotei = Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, true, "Hirameki") :: Furinuki.Yotei
			local c4 = Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, true, "C4") :: Furinuki.Yotei
			expect(#yotei.ko).toBe(1)
			local ko = yotei.ko[1]
			local yaku = yakus[bukishu]
			expect(ko.kaeshi).toBe(true)
			expect(ko.at).toBeNear(hantei)
			-- 役目の値は武器種ごとの値（色・太さ・秒）
			expect(ko.yaku).toBe(yaku)
			expect(Furinuki.koYakuOf(ko)).toBe(yaku)
			expect(ko.hajime).toBeNear(hantei - yaku.Saki)
			expect(ko.hirogari).toBeNear(yaku.Hirogari)
			expect(ko.nokori).toBeNear(yaku.Nokori)
			expect(Furinuki.akarusaOf(ko, ko.at)).toBeNear(yaku.Akarusa)
			-- 弧の形（面と払う向き）は C4 参考案と同じで、太さだけ違う
			local katachi, moto = ko.katachi, c4.ko[1].katachi
			expect(katachi.men).toBe(moto.men)
			expect(katachi.ugoki).toBe("Harai")
			expect(katachi.haba < moto.haba).toBe(true)
			expect(math.abs(katachi.kara - katachi.made) >= 40).toBe(true)
			for _, sou in { "Kasa", "Shin" } :: { Furinuki.Sou } do
				local soto = hadeObiNoSoto(shape, katachi, sou, 1)
				if soto then
					error(`{characterId} の閃きの案の返しの弧の {soto} が判定の外に出る`, 0)
				end
			end
			if katachi.men == "Yoko" then
				expect(math.abs(katachi.kara) <= 70 and math.abs(katachi.made) <= 70).toBe(true)
			end
			-- 受けの集中光（玉2つ）と手元の光（玉）は出さない。C4 参考案と現行は今までどおり出す
			expect(yotei.uke).toBe(nil)
			expect(yotei.auraNashi).toBe(true)
			expect(c4.uke ~= nil).toBe(true)
			expect(c4.auraNashi).toBe(nil)
			expect(c4.ko[1].yaku).toBe(nil)
			expect(Furinuki.koYakuOf(c4.ko[1])).toBe(Config.Furinuki.Hade.Yaku.Kaeshi)
			local genko = Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, true, "Genko") :: Furinuki.Yotei
			expect(genko.uke ~= nil).toBe(true)
			expect(genko.auraNashi).toBe(nil)
			-- 今までの見た目（KisekiHade が false）でも、弧を1つ出して手元の光は出さない
			local mae = Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, false, "Hirameki") :: Furinuki.Yotei
			expect(#mae.ko).toBe(1)
			expect(mae.ko[1].yaku).toBe(nil)
			expect(mae.uke).toBe(nil)
			expect(mae.auraNashi).toBe(true)
		end
		-- 金鬼は一番太く、石舟斎は一番細い
		local function habaOf(characterId: string): number
			local yotei = Furinuki.of(characterId, GuardCounter.ACTION, nil, nil, true, "Hirameki") :: Furinuki.Yotei
			return yotei.ko[1].katachi.haba
		end
		expect(habaOf("KanaOni") > habaOf("Jin") and habaOf("Jin") > habaOf("Sekishusai")).toBe(true)
		-- ほかの技（通常攻撃）は、演出の案で何も変わらない（手元の光も出す）
		local a = Furinuki.of("Jin", "Attack", 1, nil, true, "Hirameki") :: Furinuki.Yotei
		local b = Furinuki.of("Jin", "Attack", 1, nil, true) :: Furinuki.Yotei
		expect(a).toEqual(b)
		expect(a.auraNashi).toBe(nil)
	end
)
