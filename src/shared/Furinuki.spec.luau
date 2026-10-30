--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Furinuki = require("./Furinuki")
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

local function timelineOf(action: string, step: number): ActionState.Timeline
	return ((SHURIKEN :: any)[action] :: { ActionState.Timeline })[step]
end

-- 弧の決め方を、技・判定の形・決め方の組で並べる
type Kumi = { action: string, step: number, shape: HitShape.Shape, def: Config.FurinukiKoDef }

local function kumiList(): { Kumi }
	local list: { Kumi } = {}
	for action, steps in SECTION.Waza.Shuriken do
		for step, defs in steps do
			local hits = hitsOf(timelineOf(action, step))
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
		for _, kumi in kumiList() do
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
							`{kumi.action} {kumi.step} の判定 {kumi.def.Hit} の弧の u={u} が判定の外に出る`,
							0
						)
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
	"刃と酉花は同じ弧で、手裏剣を投げる技・刀セット・知らないキャラクターには出さない",
	function()
		expect(Furinuki.of("Torika", "Attack", 4, nil)).toEqual(Furinuki.of("Jin", "Attack", 4, nil))
		expect(Furinuki.of("Jin", "Attack", 3, nil)).toBe(nil)
		expect(Furinuki.of("Jin", "ChargeKogeki", 4, nil)).toBe(nil)
		expect(Furinuki.of("Jin", "JumpAttack", nil, nil)).toBe(nil)
		expect(Furinuki.of("Sekishusai", "Attack", 1, nil)).toBe(nil)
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
