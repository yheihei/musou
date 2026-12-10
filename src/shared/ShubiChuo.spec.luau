--!strict
local Config = require("./Config")
local HeitanHoju = require("./HeitanHoju")
local ShubiChuo = require("./ShubiChuo")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、判断のテストでは決まった値を使う
local PARAMS: ShubiChuo.Params = {
	Enabled = true,
	SagasuHankei = 8,
	SagasuKizami = 4,
	TakasaSa = 6,
	KaradaHaba = 3,
	KaradaTakasa = 5,
	Hankei = 8,
	Kigen = 2,
}

local function taisho(bunrui: HeitanHoju.Bunrui, onajiGun: boolean, naka: boolean, enabled: boolean?): boolean
	return ShubiChuo.taishoKa({
		enabled = if enabled == nil then true else enabled,
		bunrui = bunrui,
		onajiGun = onajiGun,
		naka = naka,
	})
end

test(
	"中央から出すのは、分類 Shubi の部隊が自分の拠点の範囲の中にいて、拠点が同じ軍の間だけ",
	function()
		expect(taisho("Shubi", true, true)).toBe(true)
		-- 迎え撃ちで範囲の外・取られた後・切っている間は今までどおり
		expect(taisho("Shubi", true, false)).toBe(false)
		expect(taisho("Shubi", false, true)).toBe(false)
		expect(taisho("Shubi", true, true, false)).toBe(false)
		-- 敵将の部隊・増援・通常・将を失った部隊・味方軍は今までどおり
		for _, bunrui in { "Sho", "Zoen", "Tsujo", "Hoka", "Mikata" } :: { HeitanHoju.Bunrui } do
			expect(taisho(bunrui, true, true)).toBe(false)
		end
	end
)

test("候補は中央から始まり、近い順に並び、探す半径の円の中だけ", function()
	local center = { x = 100, z = -200 }
	local koho = ShubiChuo.kohoOf(center, PARAMS)
	expect(koho[1].x).toBe(100)
	expect(koho[1].z).toBe(-200)
	-- 半径 8・間隔 4 の格子（番号 -2〜2）で、番号の二乗の和が 4 以下の点は 13 個
	expect(#koho).toBe(13)
	local mae = -1
	for _, point in koho do
		local i, j = (point.x - center.x) / 4, (point.z - center.z) / 4
		local d2 = i * i + j * j
		expect(d2 <= 4).toBe(true)
		expect(d2 >= mae).toBe(true)
		mae = d2
	end
	-- 2 番目は距離 1 の格子のうち番号の小さい点
	expect(koho[2].x).toBe(96)
	expect(koho[2].z).toBe(-200)
end)

test("Config の探す半径でも中央から始まる", function()
	local koho = ShubiChuo.kohoOf({ x = 0, z = -11700 })
	expect(koho[1].x).toBe(0)
	expect(koho[1].z).toBe(-11700)
	expect(#koho > 1).toBe(true)
end)

test(
	"歩ける点は、地面が目印の下の面から TakasaSa の内で、体の箱が空いている点",
	function()
		expect(ShubiChuo.arukeruKa(10, 10, true, PARAMS)).toBe(true)
		expect(ShubiChuo.arukeruKa(14, 10, true, PARAMS)).toBe(true)
		-- 屋根や櫓の上（高すぎる）・地面が無い・体の箱が埋まっている（壁の中）は選ばない
		expect(ShubiChuo.arukeruKa(30, 10, true, PARAMS)).toBe(false)
		expect(ShubiChuo.arukeruKa(nil, 10, true, PARAMS)).toBe(false)
		expect(ShubiChuo.arukeruKa(10, 10, false, PARAMS)).toBe(false)
		expect(ShubiChuo.takasaKa(3, 10, PARAMS)).toBe(false)
	end
)

test("中央が建物で埋まっていれば、中央に一番近い歩ける点を選ぶ", function()
	local center = { x = 0, z = 0 }
	local koho = ShubiChuo.kohoOf(center, PARAMS)
	-- 中央と、距離 1 の格子の x の負の側だけ建物（歩けない）
	local ten = ShubiChuo.saishoOf(koho, function(point)
		return not (point.x == 0 and point.z == 0) and not (point.x == -4 and point.z == 0)
	end)
	expect(ten).toEqual({ x = 0, z = -4 })
	-- どこも歩けなければ nil（呼ぶ側は今までの決まりで出す）
	expect(ShubiChuo.saishoOf(koho, function()
		return false
	end)).toBe(nil)
	-- 中央が歩ければ中央
	expect(ShubiChuo.saishoOf(koho, function()
		return true
	end)).toEqual(center)
end)

test(
	"見える位置は、煙を出して予約し、Okure 秒の後に体を出す。古い予約は煙から出し直す",
	function()
		local okure = 0.2
		expect(ShubiChuo.susumiOf(nil, 10, okure, PARAMS)).toBe("Kemuri")
		expect(ShubiChuo.susumiOf(10, 10, okure, PARAMS)).toBe("Matsu")
		expect(ShubiChuo.susumiOf(10, 10.1, okure, PARAMS)).toBe("Matsu")
		expect(ShubiChuo.susumiOf(10, 10.25, okure, PARAMS)).toBe("Dasu")
		expect(ShubiChuo.susumiOf(10, 11.5, okure, PARAMS)).toBe("Dasu")
		expect(ShubiChuo.susumiOf(10, 12.5, okure, PARAMS)).toBe("Kemuri")
	end
)

test("Config の値は、煙を待つ上限が将の登場の煙の遅れより長い", function()
	expect(Config.ShubiChuo.Kigen > Config.Tojo.Okure).toBe(true)
	expect(Config.ShubiChuo.SagasuKizami > 0).toBe(true)
	expect(Config.ShubiChuo.SagasuHankei >= Config.ShubiChuo.SagasuKizami).toBe(true)
	expect(Config.ShubiChuo.Hankei > 0).toBe(true)
end)

test("距離は水平の距離", function()
	expect(ShubiChuo.kyoriOf({ x = 0, z = 0 }, { x = 3, z = 4 })).toBe(5)
end)

test("同じ判断で予約した位置どうしは、体の幅より離す", function()
	local yoyaku = { { x = 0, z = 0 }, { x = 10, z = 0 } }
	expect(ShubiChuo.hanareteKa({ x = 5, z = 0 }, yoyaku, PARAMS)).toBe(true)
	expect(ShubiChuo.hanareteKa({ x = 1, z = 1 }, yoyaku, PARAMS)).toBe(false)
	expect(ShubiChuo.hanareteKa({ x = 10, z = 2 }, yoyaku, PARAMS)).toBe(false)
	expect(ShubiChuo.hanareteKa({ x = 1, z = 1 }, {}, PARAMS)).toBe(true)
end)
