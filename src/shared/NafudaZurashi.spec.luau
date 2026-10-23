--!strict
local NafudaZurashi = require("./NafudaZurashi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Fuda = NafudaZurashi.Fuda

-- 決め方の値。Config.luau の NafudaZurashi 節と同じ値を写し、仮の値を見直してもテストの意図が変わらないようにする
local PARAMS: NafudaZurashi.Params = {
	Step = 24,
	MaxDan = 2,
	Margin = 2,
	ReturnMargin = 4,
	StickyDistance = 10,
}

-- 名札の文字の高さ（Appearance.luau の文字 18 の TextBounds）
local HEIGHT = 18

local function fuda(id: string, x: number, y: number, distance: number, extra: { [string]: any }?): Fuda
	local result: Fuda = { id = id, x = x, y = y, width = 48, height = HEIGHT, distance = distance }
	if extra then
		for key, value in extra do
			(result :: any)[key] = value
		end
	end
	return result
end

-- 割り当てで文字を出す名前どうしが、画面の上で重ならないか
local function noOverlap(list: { Fuda }, wariate: NafudaZurashi.Wariate): boolean
	for i, a in list do
		for j = i + 1, #list do
			local b = list[j]
			local danA, danB = wariate[a.id], wariate[b.id]
			if danA ~= nil and danB ~= nil then
				local dx = math.abs(a.x - b.x)
				local dy = math.abs(NafudaZurashi.yOf(a, danA, PARAMS) - NafudaZurashi.yOf(b, danB, PARAMS))
				if dx < (a.width + b.width) / 2 and dy < (a.height + b.height) / 2 then
					return false
				end
			end
		end
	end
	return true
end

test("重ならない名前はずらさず、どれも出す", function()
	local list = { fuda("A", 100, 200, 10), fuda("B", 300, 200, 20), fuda("C", 100, 260, 30) }
	expect(NafudaZurashi.assign(list, {}, PARAMS)).toEqual({ A = 0, B = 0, C = 0 })
end)

test(
	"同じ所に立った2人は、遠い方の名前だけを1段上へずらし、重ならずに読める",
	function()
		-- 伊賀1・敗北確認で敵将1と敵将2が同じ位置に立ったときの形
		local list = { fuda("Jonin/ShikenJonin1", 400, 300, 12), fuda("Jonin/ShikenJonin2", 403, 301, 14) }
		local wariate = NafudaZurashi.assign(list, {}, PARAMS)
		expect(wariate).toEqual({ ["Jonin/ShikenJonin1"] = 0, ["Jonin/ShikenJonin2"] = 1 })
		expect(noOverlap(list, wariate)).toBe(true)
		-- ずらすのは1段（Step）だけで、個体の真上から遠くへ逃がさない。上限の段でも名前2つ半の高さまで
		expect(list[2].y - NafudaZurashi.yOf(list[2], 1, PARAMS)).toBe(PARAMS.Step)
		expect(PARAMS.Step * PARAMS.MaxDan <= HEIGHT * 3).toBe(true)
	end
)

test(
	"横に並んで名前の端だけが重なる2人も、片方を上へずらして読めるようにする",
	function()
		local list = { fuda("A", 400, 300, 12), fuda("B", 440, 296, 30) }
		local wariate = NafudaZurashi.assign(list, {}, PARAMS)
		expect(wariate).toEqual({ A = 0, B = 1 })
		expect(noOverlap(list, wariate)).toBe(true)
	end
)

test(
	"前のフレームの段を保ち、近さの順が入れ替わっても2人の上下は入れ替わらない",
	function()
		local previous = NafudaZurashi.assign({ fuda("A", 400, 300, 12), fuda("B", 402, 300, 14) }, {}, PARAMS)
		expect(previous).toEqual({ A = 0, B = 1 })
		for frame = 1, 10 do
			-- 近さが毎フレーム入れ替わる
			local distanceA = if frame % 2 == 0 then 12 else 30
			local list = { fuda("A", 400 + frame % 3, 300, distanceA), fuda("B", 402, 300 - frame % 2, 20) }
			local wariate = NafudaZurashi.assign(list, previous, PARAMS)
			expect(wariate).toEqual({ A = 0, B = 1 })
			previous = wariate
		end
	end
)

test("重なりが解けたら元の位置へ戻し、境目の近くでは上下に行き来させない", function()
	local previous = { A = 0, B = 1 }
	-- 横の枠の間が Margin よりは広いが Margin + ReturnMargin より狭い間は、ずらしたまま残す
	local gap = 48 + PARAMS.Margin + 1
	expect(NafudaZurashi.assign({ fuda("A", 400, 300, 12), fuda("B", 400 + gap, 300, 14) }, previous, PARAMS)).toEqual({
		A = 0,
		B = 1,
	})
	-- 十分に離れたら戻す
	local far = 48 + PARAMS.Margin + PARAMS.ReturnMargin
	local wariate = NafudaZurashi.assign({ fuda("A", 400, 300, 12), fuda("B", 400 + far, 300, 14) }, previous, PARAMS)
	expect(wariate).toEqual({ A = 0, B = 0 })
	-- 戻した後は、Margin より狭くなるまで元の位置のまま
	expect(NafudaZurashi.assign({ fuda("A", 400, 300, 12), fuda("B", 400 + gap, 300, 14) }, wariate, PARAMS)).toEqual({
		A = 0,
		B = 0,
	})
	-- 片方が画面から外れた（名札が出ていない）ときも戻す
	expect(NafudaZurashi.assign({ fuda("B", 400, 300, 14) }, previous, PARAMS)).toEqual({ B = 0 })
end)

test(
	"3段に重なった名前の真ん中が抜けたら、上の名前を1段下げ、上下の並びは変えない",
	function()
		local previous = { A = 0, B = 1, C = 2 }
		-- C の方が近くなっても、B より先に低い段へは下りない
		local wariate = NafudaZurashi.assign({ fuda("A", 400, 300, 30), fuda("C", 401, 300, 5) }, previous, PARAMS)
		expect(wariate).toEqual({ A = 0, C = 1 })
		wariate = NafudaZurashi.assign({ fuda("B", 400, 300, 30), fuda("C", 401, 300, 5) }, previous, PARAMS)
		expect(wariate).toEqual({ B = 0, C = 1 })
	end
)

test(
	"密集して収まらないときは、見ている対象と近い相手の名前を残し、ほかの名前の文字を抑える",
	function()
		local list = {
			fuda("Far1", 400, 300, 60),
			fuda("Near1", 401, 300, 10),
			fuda("Chumoku", 402, 300, 80, { chumoku = true }),
			fuda("Near2", 403, 300, 20),
			fuda("Far2", 404, 300, 70),
		}
		local wariate = NafudaZurashi.assign(list, {}, PARAMS)
		expect(wariate).toEqual({ Chumoku = 0, Near1 = 1, Near2 = 2 })
		expect(noOverlap(list, wariate)).toBe(true)
		expect(NafudaZurashi.describe(list, wariate)).toBe("Chumoku:0,Far1:-,Far2:-,Near1:1,Near2:2")
		-- 抑えた名前も、散らばって重なりが解けたら出す
		local spread = {
			fuda("Far1", 100, 300, 60),
			fuda("Near1", 401, 300, 10),
			fuda("Chumoku", 402, 300, 80, { chumoku = true }),
			fuda("Near2", 403, 300, 20),
			fuda("Far2", 700, 300, 70),
		}
		expect(NafudaZurashi.assign(spread, wariate, PARAMS)).toEqual({
			Chumoku = 0,
			Near1 = 1,
			Near2 = 2,
			Far1 = 0,
			Far2 = 0,
		})
	end
)

test("見ている対象は、前に抑えていても、近い名前を押しのけて出す", function()
	local previous = { Near1 = 0, Near2 = 1, Near3 = 2 }
	local list = {
		fuda("Near1", 400, 300, 10),
		fuda("Near2", 401, 300, 12),
		fuda("Near3", 402, 300, 14),
		fuda("Chumoku", 403, 300, 50, { chumoku = true }),
	}
	local wariate = NafudaZurashi.assign(list, previous, PARAMS)
	expect(wariate.Chumoku ~= nil).toBe(true)
	expect(wariate.Near1 ~= nil and wariate.Near2 ~= nil).toBe(true)
	expect(wariate.Near3).toBe(nil)
	expect(noOverlap(list, wariate)).toBe(true)
	-- 次のフレームからは同じ割り当てのまま
	expect(NafudaZurashi.assign(list, wariate, PARAMS)).toEqual(wariate)
end)

test(
	"詳細の上段と下段に出している味方と敵の上忍は、どちらも近い名前より先に残し、2人の間は近い順にする（#119 の PM判断 2026-10-23 20:01）",
	function()
		local list = {
			fuda("Near1", 400, 300, 10),
			fuda("Near2", 401, 300, 12),
			fuda("Mikata", 402, 300, 60, { chumoku = true }),
			fuda("Teki", 403, 300, 50, { chumoku = true }),
		}
		local ordered = NafudaZurashi.orderOf(list, {}, PARAMS)
		expect({ ordered[1].id, ordered[2].id, ordered[3].id, ordered[4].id }).toEqual({
			"Teki",
			"Mikata",
			"Near1",
			"Near2",
		})
		local wariate = NafudaZurashi.assign(list, {}, PARAMS)
		expect(wariate).toEqual({ Teki = 0, Mikata = 1, Near1 = 2 })
		expect(noOverlap(list, wariate)).toBe(true)
	end
)

test("新しく来た名前は、出していた名前を押し上げず、空いている段に入る", function()
	local previous = { A = 0, B = 1 }
	local list = { fuda("A", 400, 300, 20), fuda("B", 401, 300, 30), fuda("C", 402, 300, 5) }
	expect(NafudaZurashi.assign(list, previous, PARAMS)).toEqual({ A = 0, B = 1, C = 2 })
end)

test(
	"収まらないときに抑える名前は、少し近い名前が来ただけでは替えず、ずっと近ければ替える",
	function()
		local previous = { A = 0, B = 1, C = 2 }
		local function list(distanceD: number): { Fuda }
			return {
				fuda("A", 400, 300, 10),
				fuda("B", 401, 300, 12),
				fuda("C", 402, 300, 40),
				fuda("D", 403, 300, distanceD),
			}
		end
		expect(NafudaZurashi.assign(list(35), previous, PARAMS)).toEqual({ A = 0, B = 1, C = 2 })
		expect(NafudaZurashi.assign(list(20), previous, PARAMS)).toEqual({ A = 0, B = 1, D = 2 })
	end
)

test("自分の名札は最後に置き、ほかの人や上忍の名前を押しのけない", function()
	local list = {
		fuda("Player/1", 400, 300, 0, { jibun = true }),
		fuda("Jonin/ShikenJonin1", 401, 300, 8),
	}
	expect(NafudaZurashi.assign(list, {}, PARAMS)).toEqual({ ["Jonin/ShikenJonin1"] = 0, ["Player/1"] = 1 })
end)

test(
	"決める順は、見ている対象・近い順（前に出していた名前は少し近いとみなす）・自分の名札・ID の順",
	function()
		local list = {
			fuda("Self", 0, 0, 0, { jibun = true }),
			fuda("B", 0, 0, 15),
			fuda("A", 0, 0, 15),
			fuda("Shown", 0, 0, 22),
			fuda("Chumoku", 0, 0, 99, { chumoku = true }),
		}
		local ids = {}
		for _, item in NafudaZurashi.orderOf(list, { Shown = 0 }, PARAMS) do
			table.insert(ids, item.id)
		end
		expect(ids).toEqual({ "Chumoku", "Shown", "A", "B", "Self" })
	end
)
