--!strict
local Buki = require("./Buki")
local Config = require("./Config")
local KataEnshutsu = require("./KataEnshutsu")
local MagoichiEnshutsu = require("./MagoichiEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local GOSA = 1e-9

local MAGOICHI = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).KariMagoichi
-- 見た目を足した型（狙撃 MagoichiSogeki は判定を持たないので、射線の帯の見た目。#476）
local KATA = { "MagoichiJudai", "MagoichiNicho", "MagoichiRensha", "MagoichiKomeuchi", "MagoichiRanbu" }

local function enshutsuOf(kataId: string): Config.KataEnshutsuDef
	return MAGOICHI[kataId].Enshutsu :: Config.KataEnshutsuDef
end

local function kazuOf(kataId: string): number
	local hit = MAGOICHI[kataId].Hits[1]
	return hit.Repeat or 1
end

test(
	"孫市の 5 つの型に見た目があり、種類は型と同じ名前で描き手の形があり、値は決まりの範囲（#469）",
	function()
		for _, kataId in KATA do
			local e = enshutsuOf(kataId)
			expect({ kataId, e.Kind } :: { any }).toEqual({ kataId, kataId } :: { any })
			expect(MagoichiEnshutsu.KATACHI[e.Kind] ~= nil).toBe(true)
			for _, iro in { e.Iro, e.Iro2 } do
				expect(#iro).toBe(3)
				for _, value in iro do
					expect(value >= 0 and value <= 255).toBe(true)
				end
			end
			expect(e.Kazu >= 1).toBe(true)
			expect(e.Nobi > 0 and e.Nokori > 0).toBe(true)
			-- 画面の色は替えない
			expect(e.Gamen).toBe(0)
			-- 火は次の当たりまでに消える
			local kankaku = MAGOICHI[kataId].Hits[1].Interval
			if kankaku then
				expect({ kataId, KataEnshutsu.nagasaOf(e) < kankaku } :: { any }).toEqual({ kataId, true } :: { any })
			end
		end
		-- 狙撃は見た目を足さない（判定が無く、描き手は呼ばれない）
		expect(MAGOICHI.MagoichiSogeki.Enshutsu).toBe(nil)
		expect(KataEnshutsu.hankeiOf(MAGOICHI.MagoichiSogeki)).toBe(nil)
		-- 銃床打ちは撃たない。込め撃ちと乱舞は溜めの間にきらめきを灯し、乱舞だけが締めに弾の雨を降らす
		expect(MagoichiEnshutsu.KATACHI.MagoichiJudai.juko).toBe(false)
		expect(MagoichiEnshutsu.KATACHI.MagoichiKomeuchi.tame).toBe(true)
		expect(MagoichiEnshutsu.KATACHI.MagoichiRanbu.tame).toBe(true)
		expect(MagoichiEnshutsu.KATACHI.MagoichiNicho.tame).toBe(false)
		expect(MagoichiEnshutsu.KATACHI.MagoichiRanbu.ame).toBe(true)
		expect(MagoichiEnshutsu.KATACHI.MagoichiRensha.ame).toBe(false)
	end
)

test(
	"銃口は両手とも手の骨の局所の Y の上（拳銃の握りの銃口の向きが指の向き = 骨の +Y。握りを替えたらここで気づく）",
	function()
		for _, mount in { Buki.boneMigi.Kenju, Buki.boneHidari.Kenju } do
			expect(math.abs(mount.mae.x) < GOSA and math.abs(mount.mae.y - 1) < GOSA and math.abs(mount.mae.z) < GOSA).toBe(
				true
			)
		end
		expect(MagoichiEnshutsu.jukoYOf("Migi")).toBe(Buki.boneMigi.Kenju.ichi + MagoichiEnshutsu.SAKI)
		expect(MagoichiEnshutsu.jukoYOf("Hidari")).toBe(Buki.boneHidari.Kenju.ichi + MagoichiEnshutsu.SAKI)
	end
)

test(
	"撃つ手は、二丁撃ちが右・左、乱れ撃ちが右左を替えて締めは両手、込め撃ちと乱舞は両手。銃床打ちは撃たない",
	function()
		expect(MagoichiEnshutsu.teOf("MagoichiNicho", 1, 2)).toEqual({ "Migi" })
		expect(MagoichiEnshutsu.teOf("MagoichiNicho", 2, 2)).toEqual({ "Hidari" })
		expect(MagoichiEnshutsu.teOf("MagoichiRensha", 1, 4)).toEqual({ "Migi" })
		expect(MagoichiEnshutsu.teOf("MagoichiRensha", 2, 4)).toEqual({ "Hidari" })
		expect(MagoichiEnshutsu.teOf("MagoichiRensha", 4, 4)).toEqual({ "Migi", "Hidari" })
		expect(MagoichiEnshutsu.teOf("MagoichiKomeuchi", 1, 1)).toEqual({ "Migi", "Hidari" })
		expect(MagoichiEnshutsu.teOf("MagoichiRanbu", 3, 6)).toEqual({ "Migi", "Hidari" })
		expect(MagoichiEnshutsu.teOf("MagoichiJudai", 1, 1)).toEqual({})
		expect(MagoichiEnshutsu.tamaOf("MagoichiJudai", MAGOICHI.MagoichiJudai, 1, 1)).toEqual({})
	end
)

test(
	"弾の筋はどれも判定の形の中（直線は長さ、扇は半径と開き、輪は半径）。乱舞の締めは弾の雨で、筋を撃たない",
	function()
		for _, kataId in { "MagoichiNicho", "MagoichiRensha", "MagoichiKomeuchi", "MagoichiRanbu" } do
			local kata = MAGOICHI[kataId]
			local shape = kata.Hits[1].Shape :: any
			local kazu = kazuOf(kataId)
			local utta = 0
			for ban = 1, kazu do
				local list = MagoichiEnshutsu.tamaOf(kataId, kata, ban, kazu)
				expect(#list).toBe(
					if kataId == "MagoichiRanbu" and ban == kazu then 0 else #MagoichiEnshutsu.teOf(kataId, ban, kazu)
				)
				for _, tama in list do
					utta += 1
					local label = `{kataId} {ban}`
					expect({ label, tama.nagasa > 0 } :: { any }).toEqual({ label, true } :: { any })
					if shape.Kind == "Line" then
						expect({ label, tama.kakudo, tama.nagasa <= shape.Length + GOSA } :: { any }).toEqual(
							{ label, 0, true } :: { any }
						)
					elseif shape.Kind == "Sector" then
						expect({
							label,
							tama.nagasa <= shape.Radius + GOSA,
							math.abs(tama.kakudo) <= math.rad(shape.Angle) / 2 + GOSA,
						} :: { any }).toEqual({ label, true, true } :: { any })
					else
						expect({ label, shape.Kind, tama.nagasa <= shape.Radius + GOSA } :: { any }).toEqual(
							{ label, "Ring", true } :: { any }
						)
					end
				end
			end
			expect({ kataId, utta > 0 } :: { any }).toEqual({ kataId, true } :: { any })
		end
		-- 直線の型は、判定の速さで飛ぶ
		expect(MagoichiEnshutsu.hayasaOf(MAGOICHI.MagoichiNicho)).toBe(140)
		expect(MagoichiEnshutsu.hayasaOf(MAGOICHI.MagoichiKomeuchi)).toBe(160)
		expect(MagoichiEnshutsu.hayasaOf(MAGOICHI.MagoichiRanbu)).toBe(nil)
	end
)

test("乱舞の締めの弾の雨は Kazu 個で、判定の輪の内に落ちる", function()
	local kata = MAGOICHI.MagoichiRanbu
	local e = enshutsuOf("MagoichiRanbu")
	local radius = (kata.Hits[1].Shape :: any).Radius
	local ame = MagoichiEnshutsu.ameOf(e, kata)
	expect(#ame).toBe(math.floor(e.Kazu))
	for _, ten in ame do
		expect(math.sqrt(ten.mae * ten.mae + ten.yoko * ten.yoko) <= radius + GOSA).toBe(true)
	end
end)

test("銃床打ちの弧と火花は、判定の箱（前 Range・幅 Width）の中", function()
	local kata = MAGOICHI.MagoichiJudai
	local shape = kata.Hits[1].Shape :: any
	local judai = MagoichiEnshutsu.judaiOf(kata) :: MagoichiEnshutsu.Judai
	expect(judai ~= nil).toBe(true)
	-- 弧の両端（前 cos・横 sin）と真ん中
	local hanbun = judai.hiraki / 2
	expect(judai.hankei * math.sin(hanbun) <= shape.Width / 2 + GOSA).toBe(true)
	expect(judai.hankei <= shape.Range + GOSA).toBe(true)
	expect(judai.hankei * math.cos(hanbun) > 0).toBe(true)
	expect(judai.hibana > 0 and judai.hibana <= shape.Range + GOSA).toBe(true)
	-- 箱でない型には出さない
	expect(MagoichiEnshutsu.judaiOf(MAGOICHI.MagoichiNicho)).toBe(nil)
end)
