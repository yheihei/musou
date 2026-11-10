--!strict
-- ガードカウンターの演出の案（#56 の PM判断 2026-11-10）の検査
local Config = require("./Config")
local GuardCounterEnshutsu = require("./GuardCounterEnshutsu")
local GuardCounterJikan = require("./GuardCounterJikan")
local HitShape = require("./HitShape")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local C4 = Config.GuardCounter.C4
local HANTEI = Config.GuardCounter.Timeline.Hits[1].Shape
local BUKISHU = { "Shuriken", "Doku", "Katana", "Zanbato" }

test("演出の案は Genko と C4 で、既定は C4。案の名前でない値は既定になる", function()
	expect(GuardCounterEnshutsu.KIHON).toBe("C4")
	expect(GuardCounterEnshutsu.ENSHUTSUS).toEqual({ "Genko", "C4" })
	expect(GuardCounterEnshutsu.of(nil)).toBe("C4")
	expect(GuardCounterEnshutsu.of("Genko")).toBe("Genko")
	expect(GuardCounterEnshutsu.of("C4")).toBe("C4")
	expect(GuardCounterEnshutsu.of("Ichibyo")).toBe("C4")
	expect(GuardCounterEnshutsu.of(1)).toBe("C4")
	expect(GuardCounterEnshutsu.isEnshutsu("Genko")).toBe(true)
	expect(GuardCounterEnshutsu.isEnshutsu("genko")).toBe(false)
	-- 時間の案とは別の Attribute
	expect(GuardCounterEnshutsu.ATTRIBUTE ~= GuardCounterJikan.AN_ATTRIBUTE).toBe(true)
end)

test("扇に内接する円は、弧と両の辺に接し、原点の後ろへ出ない", function()
	for _, kakudo in { 60, 90, 140, 180, 360 } do
		local oku, en = GuardCounterEnshutsu.naisetsuOf(8, kakudo)
		local s = math.sin(math.rad(math.min(kakudo, 180) / 2))
		expect(oku + en).toBeNear(8)
		expect(en).toBeNear(oku * s)
		expect(oku > 0 and en > 0 and en <= oku).toBe(true)
	end
	local oku, en = GuardCounterEnshutsu.naisetsuOf(8, 140)
	expect(oku).toBeNear(4.124, 1e-3)
	expect(en).toBeNear(3.876, 1e-3)
	expect({ GuardCounterEnshutsu.naisetsuOf(0, 140) }).toEqual({ 0, 0 })
	expect({ GuardCounterEnshutsu.naisetsuOf(8, 0) }).toEqual({ 0, 0 })
end)

test(
	"C4 参考案の効果の円は、反撃の判定の扇（前方 140 度・半径 8）の中に収まり、自分の体に重ならず、後ろと横の敵に掛からない",
	function()
		expect(HANTEI.Kind).toBe("Sector")
		local hankei, kakudo = HANTEI.Radius :: number, HANTEI.Angle :: number
		local oku, en = GuardCounterEnshutsu.kokaEnOf(hankei, kakudo)
		expect(C4.Wariai > 0 and C4.Wariai <= 1).toBe(true)
		local shape = HitShape.fromDef(HANTEI, Config.Hitbox.Height)
		local origin: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
		-- 円の縁の点はどれも判定の扇の中（前は -z）
		for kaku = 0, 345, 15 do
			local x = math.sin(math.rad(kaku)) * en * 0.999
			local z = -oku + math.cos(math.rad(kaku)) * en * 0.999
			local naka = HitShape.query(shape, origin, { { ref = kaku, position = vector.create(x, 0, z) } })
			expect(#naka).toBe(1)
		end
		-- 体の中心（原点）は円の外で、円はすべて前の側
		expect(oku - en > 0.5).toBe(true)
		-- 刃と酉花は C4 と同じ煙玉、金鬼は地面の衝撃の輪、石舟斎は弧だけ。現行は何も出さない
		expect(GuardCounterEnshutsu.kokaOf("Shuriken", "C4")).toBe("Kemuri")
		expect(GuardCounterEnshutsu.kokaOf("Doku", "C4")).toBe("Kemuri")
		expect(GuardCounterEnshutsu.kokaOf("Katana", "C4")).toBe(nil)
		expect(GuardCounterEnshutsu.kokaOf("Zanbato", "C4")).toBe("Shogeki")
		for _, bukishu in BUKISHU do
			expect(GuardCounterEnshutsu.kokaOf(bukishu, "Genko")).toBe(nil)
			-- サーバーが球で描ける見た目だけ
			local koka = GuardCounterEnshutsu.kokaOf(bukishu, "C4")
			expect(koka == nil or koka == "Kemuri" or koka == "Shogeki").toBe(true)
		end
		-- 効果の煙は C4 の煙玉（半径 11）より小さい
		expect(en < 11 / 2).toBe(true)
	end
)

test(
	"C4 参考案の返しの弧は武器種ごとに決めてあり、現行は Furinuki 節の決め方のまま",
	function()
		local seen: { [string]: boolean } = {}
		for _, bukishu in BUKISHU do
			expect(GuardCounterEnshutsu.koDefsOf(bukishu, "Genko")).toBe(nil)
			expect(GuardCounterEnshutsu.koDefsOf(bukishu, nil)).toBe(nil)
			local defs = GuardCounterEnshutsu.koDefsOf(bukishu, "C4") :: { Config.FurinukiKoDef }
			expect(#defs).toBe(1)
			local def = defs[1]
			expect(def.Hit).toBe(1)
			expect(def.Kaeshi).toBe(true)
			-- 突きの弧を全員へ貼らない（払う・斬る・叩く動きに合わせた払い）
			expect(def.Ugoki).toBe("Harai")
			local hade = def.Hade
			local kagi = `{def.Men}:{def.Kara}:{def.Made}:{def.Katamuki or 0}:{def.Futosa or 1}:{if hade
				then hade.Mawashi or 0
				else 0}`
			expect(seen[kagi]).toBe(nil)
			seen[kagi] = true
		end
		expect(GuardCounterEnshutsu.koDefsOf(nil, "C4")).toBe(nil)
		expect(GuardCounterEnshutsu.koDefsOf("Nai", "C4")).toBe(nil)
	end
)

test(
	"返しの音は判定の時刻の少し前に1回、命中の締めの音は最初に当てた1体でだけ鳴らし、どれも登録済みの音（現行は鳴らさない）",
	function()
		for _, an in GuardCounterJikan.ANS do
			local timeline = GuardCounterJikan.timelineOf(an)
			local machi = GuardCounterEnshutsu.furiOtoMachiOf("C4", timeline.Startup) :: number
			expect(machi).toBeNear(timeline.Startup - C4.OtoMae)
			-- 溜めの後（振り出しの後）で、無敵の中
			expect(machi > GuardCounterJikan.kugiriOf(an).Furi).toBe(true)
			expect(GuardCounterJikan.isMuteki(timeline, machi)).toBe(true)
			expect(GuardCounterEnshutsu.furiOtoMachiOf("C4", timeline.Startup, 0.16)).toBeNear(timeline.Startup - 0.16)
			expect(GuardCounterEnshutsu.furiOtoMachiOf("Genko", timeline.Startup)).toBe(nil)
		end
		expect(GuardCounterEnshutsu.furiOtoMachiOf("C4", 0.05)).toBe(0)
		for _, bukishu in BUKISHU do
			-- 返しの音は武器種のチャージ攻撃（C4）の音
			expect(Sounds.get(Sounds.bukishuOtoOf(bukishu, "ChargeKogeki")) ~= nil).toBe(true)
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "C4", 0)).toBe(nil)
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "C4", 2)).toBe(nil)
			expect(GuardCounterEnshutsu.meichuOtoOf(bukishu, "Genko", 1)).toBe(nil)
			local name = GuardCounterEnshutsu.meichuOtoOf(bukishu, "C4", 1)
			if name then
				expect(Sounds.get(name) ~= nil).toBe(true)
				-- 武器種の命中の音と同じ素材を重ねない
				expect(name ~= Sounds.bukishuOtoOf(bukishu, "Hit")).toBe(true)
			end
		end
		expect(GuardCounterEnshutsu.meichuOtoOf("Zanbato", "C4", 1)).toBe(nil)
		expect(C4.MeichuOnryo > 0 and C4.MeichuOnryo <= 1).toBe(true)
	end
)
