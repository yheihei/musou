--!strict
local Butai = require("./Butai")
local Mon = require("./Mon")
local Oikake = require("./Oikake")
local OiteMugen = require("./OiteMugen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 架空の U 字の道。西の口（Kuchi）から東へ入り、西の腕（x 200）を北へ上って山（Yama）で折れ、東の腕（x 400）を南へ下る。腕の間は尾根
local TEN: { [string]: Oikake.Ten } = {
	Kuchi = { x = -200, z = 400 },
	Nishi = { x = 0, z = 400 },
	Yama = { x = 200, z = 100 },
	Higashi = { x = 400, z = 400 },
	-- 道の外の拠点（始めの口の北）
	Kita = { x = -200, z = 180 },
}
local TSUNAGARI: { Butai.Tsunagari } = {
	{ kyotenA = "Kuchi", kyotenB = "Nishi", keiyuten = {} },
	-- 逆の向きに書いたつながりも、逃げる順にそろう
	{ kyotenA = "Yama", kyotenB = "Nishi", keiyuten = { { x = 200, z = 400 } } },
	{ kyotenA = "Yama", kyotenB = "Higashi", keiyuten = { { x = 300, z = 60 }, { x = 400, z = 100 } } },
}
local PARAMS: Oikake.Params = { OiHanare = 75, OiModori = 60, KadoHanare = 48, MonMae = 16, MichiHanare = 75 }

local function michiOf(narabi: { string }): Oikake.Michi?
	return Oikake.michiOf(narabi, function(id: string): Oikake.Ten?
		return TEN[id]
	end, TSUNAGARI, { "Kita", "Kuchi", "Nishi", "Yama", "Higashi" })
end
local MICHI = michiOf({ "Kuchi", "Nishi", "Yama", "Higashi" }) :: Oikake.Michi

-- 判断の要る所だけ（直行する拠点か、向かう先と近いか）
local function handan(
	jibun: Oikake.Ten,
	naka: string?,
	aite: Oikake.Ten,
	maeChikai: boolean?,
	mon: { Mon.Kabe }?
): (string?, Oikake.Ten?, boolean)
	local kekka = Oikake.handan(MICHI, jibun, naka, { aite }, maeChikai == true, mon or {}, PARAMS) :: Oikake.Handan
	return kekka.kyoten, kekka.saki, kekka.chikai
end

test("逃げる道は、つながっていない並びと、配置に無い拠点では作れない", function()
	expect(MICHI.kyoten[3].s).toBe(700)
	expect(michiOf({ "Kuchi", "Yama" })).toBe(nil)
	expect(michiOf({ "Kuchi", "Nai" })).toBe(nil)
	expect(michiOf({ "Kuchi" })).toBe(nil)
end)

test(
	"離れた相手へは、尾根をまっすぐ越えず、道のりで相手のいる側の次の拠点へ直行する",
	function()
		-- 相手は東の腕、自分は西の腕の途中（まっすぐなら真東）
		expect((handan({ x = 200, z = 250 }, nil, { x = 400, z = 250 }))).toBe("Yama")
		-- 範囲に入ったら、中心まで行かずにその次へ
		expect((handan({ x = 200, z = 130 }, "Yama", { x = 400, z = 250 }))).toBe("Higashi")
		-- 相手が後ろにいれば、後ろの次の拠点へ戻る
		expect((handan({ x = 400, z = 250 }, nil, { x = 200, z = 250 }))).toBe("Yama")
		expect((handan({ x = 200, z = 130 }, "Yama", { x = 0, z = 400 }))).toBe("Nishi")
	end
)

test(
	"近い相手はまっすぐ追い、詰める距離と離れる距離の間では前の判断を続ける",
	function()
		local jibun = { x = 200, z = 250 }
		expect({ handan(jibun, nil, { x = 200, z = 195 }) } :: { any }).toEqual(
			{ nil, { x = 200, z = 195 }, true } :: { any }
		)
		local naka = { x = 200, z = 180 }
		expect((handan(jibun, nil, naka, false))).toBe("Yama")
		expect({ handan(jibun, nil, naka, true) } :: { any }).toEqual({ nil, naka, true } :: { any })
		expect((handan(jibun, nil, { x = 200, z = 170 }, true))).toBe("Yama")
	end
)

test(
	"閉じた関の先の拠点へは直行せず、曲がり角をたどって相手へ向かい、関の口の手前で待つ",
	function()
		local mon: { Mon.Kabe } = { { x = 200, z = 250, kabeHani = { hajime = 140, owari = 260 } } }
		expect({ handan({ x = 0, z = 400 }, "Nishi", { x = 200, z = 300 }, false, mon) } :: { any }).toEqual(
			{ nil, { x = 200, z = 400 }, false } :: { any }
		)
		-- 角の近くまで来たら、その先の相手へ
		expect({ handan({ x = 170, z = 400 }, nil, { x = 200, z = 300 }, false, mon) } :: { any }).toEqual(
			{ nil, { x = 200, z = 300 }, false } :: { any }
		)
		expect({ handan({ x = 200, z = 390 }, nil, { x = 200, z = 150 }, false, mon) } :: { any }).toEqual(
			{ nil, { x = 200, z = 266 }, false } :: { any }
		)
	end
)

test(
	"道の外の相手へは、いちばん近い拠点を経て向かい、最後の拠点の先の相手へは、そのまま向かう",
	function()
		-- 自分だけ道の外なら、近い腕でなく始めの拠点から入る
		expect((handan({ x = 40, z = 200 }, nil, { x = 400, z = 250 }))).toBe("Kuchi")
		-- 相手が道の外なら、相手にいちばん近い拠点へ。始めの拠点の範囲を出た所でも、そこへ戻らない
		local soto = { x = -150, z = 120 }
		expect((handan({ x = 200, z = 250 }, nil, soto))).toBe("Kita")
		expect((handan({ x = -200, z = 400 }, "Kuchi", soto))).toBe("Kita")
		expect((handan({ x = -190, z = 335 }, nil, soto))).toBe("Kita")
		-- 同じ拠点のそばに来たら、範囲の中でも外でも、まっすぐ
		expect({ handan({ x = -200, z = 215 }, "Kita", soto) } :: { any }).toEqual({ nil, soto, false } :: { any })
		expect({ handan({ x = -200, z = 260 }, nil, soto) } :: { any }).toEqual({ nil, soto, false } :: { any })
		expect({ handan({ x = 400, z = 400 }, "Higashi", { x = 400, z = 500 }) } :: { any }).toEqual(
			{ nil, { x = 400, z = 500 }, true } :: { any }
		)
	end
)

test("相手が何人もいれば、まっすぐの近さでなく、道のりの近い人を追う", function()
	local ushiro, mae = { x = 200, z = 250 }, { x = 300, z = 60 }
	local kekka = Oikake.handan(MICHI, { x = 400, z = 250 }, nil, { ushiro, mae }, false, {}, PARAMS) :: Oikake.Handan
	expect(kekka.aite).toEqual(mae)
	expect(Oikake.handan(MICHI, ushiro, nil, {}, false, {}, PARAMS)).toBe(nil)
end)

test(
	"追手を出す拠点は、近い拠点を飛ばし、並びの全部が近ければふだんの拠点、それも近ければ待つ",
	function()
		local teigi = { kyoten = "Moto", hajime = "D", mumei = {}, namae = {}, kyotenList = { "A", "B" } }
		local function jibun(id: string): boolean
			return id ~= "Teki"
		end
		local function erabu(chikai: { string }): (string?, boolean)
			return OiteMugen.kyotenOf(teigi, OiteMugen.new(), jibun, function(id: string): boolean
				return table.find(chikai, id) ~= nil
			end)
		end
		expect({ erabu({}) } :: { any }).toEqual({ "A", false } :: { any })
		expect({ erabu({ "A" }) } :: { any }).toEqual({ "B", false } :: { any })
		expect({ erabu({ "A", "B" }) } :: { any }).toEqual({ "Moto", false } :: { any })
		expect({ erabu({ "A", "B", "Moto" }) } :: { any }).toEqual({ nil, true } :: { any })
		-- 出せる拠点が無いだけなら、待つのでなく見送る
		teigi.kyotenList = { "Teki" }
		expect({ erabu({ "Teki" }) } :: { any }).toEqual({ nil, false } :: { any })
	end
)
