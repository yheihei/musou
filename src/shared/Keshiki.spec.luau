--!strict
-- 区画の景色の計算（夜明け前から朝日への進み・2つの姿の混ぜ方・範囲の中か）。

local Config = require("./Config")
local Keshiki = require("./Keshiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Keshiki.Iga1

test("景色は区画の名前で引き、名前でない値と景色の無い区画は nil", function()
	expect(Keshiki.of("Iga1")).toBe(DEF)
	expect(Keshiki.of("Test")).toBe(nil)
	expect(Keshiki.of(nil)).toBe(nil)
	expect(Keshiki.of(1)).toBe(nil)
end)

test("時間では JikanSusumi まで進み、勝つと KattaByo 秒で朝日になる", function()
	local zentai = Config.Stage.TimeLimit
	expect(Keshiki.susumiOf(DEF, zentai, zentai, nil)).toBe(0)
	expect(Keshiki.susumiOf(DEF, nil, zentai, nil)).toBe(0)
	expect(Keshiki.susumiOf(DEF, 0, zentai, nil)).toBeNear(DEF.JikanSusumi, 1e-9)
	expect(Keshiki.susumiOf(DEF, zentai / 2, zentai, nil)).toBeNear(DEF.JikanSusumi / 2, 1e-9)
	local hajime = Keshiki.susumiOf(DEF, zentai / 2, zentai, 0)
	expect(hajime).toBeNear(DEF.JikanSusumi / 2, 1e-9)
	local naka = Keshiki.susumiOf(DEF, zentai / 2, zentai, DEF.KattaByo / 2)
	expect(naka > hajime and naka < 1).toBe(true)
	expect(Keshiki.susumiOf(DEF, zentai / 2, zentai, DEF.KattaByo)).toBeNear(1, 1e-9)
	expect(Keshiki.susumiOf(DEF, zentai / 2, zentai, DEF.KattaByo * 3)).toBeNear(1, 1e-9)
end)

test("混ぜると 0 は始めの姿、1 は終わりの姿、間はその間", function()
	local a = Keshiki.mazeru(DEF.Hajime, DEF.Owari, 0)
	local b = Keshiki.mazeru(DEF.Hajime, DEF.Owari, 1)
	local naka = Keshiki.mazeru(DEF.Hajime, DEF.Owari, 0.5)
	expect(a.ClockTime).toBe(DEF.Hajime.ClockTime)
	expect(b.ClockTime).toBe(DEF.Owari.ClockTime)
	expect(naka.ClockTime).toBeNear((DEF.Hajime.ClockTime + DEF.Owari.ClockTime) / 2, 1e-9)
	expect(b.Kiri.Color[2]).toBe(DEF.Owari.Kiri.Color[2])
	expect(a.Iro.TintColor[3]).toBe(DEF.Hajime.Iro.TintColor[3])
	expect(Keshiki.mazeru(DEF.Hajime, DEF.Owari, 2).Brightness).toBe(DEF.Owari.Brightness)
end)

test("目標へは byo 秒で 0 から 1 まで動く速さを超えずに寄る", function()
	expect(Keshiki.yoseru(0, 1, 0.1, 1)).toBeNear(0.1, 1e-9)
	expect(Keshiki.yoseru(1, 0, 0.1, 1)).toBeNear(0.9, 1e-9)
	expect(Keshiki.yoseru(0.95, 1, 0.1, 1)).toBe(1)
	expect(Keshiki.yoseru(0.3, 0.7, 0.1, 0)).toBe(0.7)
end)

test("範囲の中は中心から大きさの半分まで", function()
	expect(Keshiki.hannaiOf(3000, -110, 3000, -110, 1100, 1620)).toBe(true)
	expect(Keshiki.hannaiOf(3549, 699, 3000, -110, 1100, 1620)).toBe(true)
	expect(Keshiki.hannaiOf(3551, 0, 3000, -110, 1100, 1620)).toBe(false)
	expect(Keshiki.hannaiOf(0, 0, 3000, -110, 1100, 1620)).toBe(false)
end)

test("伊賀1は日の出の前に始まり、朝日は日の出の後。色は 0〜255", function()
	expect(DEF.Hajime.ClockTime < 6).toBe(true)
	expect(DEF.Owari.ClockTime > 6).toBe(true)
	expect(DEF.JikanSusumi >= 0 and DEF.JikanSusumi <= 1).toBe(true)
	for _, sugata in { DEF.Hajime, DEF.Owari } do
		for _, rgb in
			{
				sugata.Ambient,
				sugata.OutdoorAmbient,
				sugata.Kiri.Color,
				sugata.Kiri.Decay,
				sugata.Iro.TintColor,
				sugata.Kumo.Color,
			}
		do
			expect(#rgb).toBe(3)
			for _, value in rgb do
				expect(value >= 0 and value <= 255).toBe(true)
			end
		end
	end
	for _, item in DEF.Tadayoi do
		expect(item.Rate >= 0).toBe(true)
		expect(item.Jumyo[1] <= item.Jumyo[2]).toBe(true)
		expect(item.Hayasa[1] <= item.Hayasa[2]).toBe(true)
	end
end)

test(
	"伊賀2 の新しい配置は夜のまま時間では進まず、勝つと夜明け前へ進む。ほかの区画には景色を足していない（#154）",
	function()
		local def = Config.Keshiki.Iga2Shin
		expect(Keshiki.of("Iga2Shin")).toBe(def)
		-- 前の灰箱と試験用ステージは今までどおり景色なし
		expect(Keshiki.of("Iga2")).toBe(nil)
		expect(Keshiki.of("Test")).toBe(nil)
		local kukaku = {}
		for name in Config.Keshiki do
			table.insert(kukaku, name)
		end
		table.sort(kukaku)
		expect(kukaku).toEqual({ "Iga1", "Iga2Shin" })
		-- 夜（日の出の前）で、時間では進まない
		expect(def.Hajime.ClockTime < 4 or def.Hajime.ClockTime > 20).toBe(true)
		expect(def.JikanSusumi).toBe(0)
		expect(Keshiki.susumiOf(def, 0, 2400, nil)).toBe(0)
		expect(Keshiki.susumiOf(def, 100, 2400, def.KattaByo)).toBe(1)
		-- 暗くても道と人が読めるよう、外の環境光は伊賀1 の夜明け前の 7 割より落とさない
		local iga1 = Config.Keshiki.Iga1.Hajime.OutdoorAmbient
		for index = 1, 3 do
			expect(def.Hajime.OutdoorAmbient[index] >= iga1[index] * 0.7).toBe(true)
		end
		-- 月明かりの当たる漆喰や石垣がにじまず、炎と窓の灯りだけがにじむしきい値（画面で合わせた。0.95 では白い壁が飛ぶ）
		expect(def.Hajime.Bloom.Threshold >= 1 and def.Hajime.Bloom.Threshold <= 1.2).toBe(true)
	end
)
