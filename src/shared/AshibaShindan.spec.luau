--!strict
local AshibaShindan = require("./AshibaShindan")
local Saishutsugeki = require("./Saishutsugeki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function hiraMen(y: number): Saishutsugeki.Men
	return { y = y, normalY = 1, headroom = true, exits = 8 }
end

-- 柱の下（頭上が塞がる）
local HASHIRA: Saishutsugeki.Men = { y = 0, normalY = 1, headroom = false, exits = 8 }

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local NISHI: Saishutsugeki.KyotenInput = { id = "Nishi", gun = "Mikatagun", connected = true, x = -220, z = 60, y = 2 }

-- 北を向く退避地点（右は東）
local TAIHI: Saishutsugeki.TaihiChitenInput =
	{ id = "T1", kyoten = "MikataHonjin", x = 0, z = 370, y = 0, facingX = 0, facingZ = -1 }

-- blocked の点（x, z）だけ柱が立ち、ほかは高さ y の平らな地面
local function probeWith(blocked: { { x: number, z: number } }, y: number): AshibaShindan.Probe
	return function(x: number, z: number): { Saishutsugeki.Men }
		for _, point in blocked do
			if near(point.x, x) and near(point.z, z) then
				return { HASHIRA }
			end
		end
		return { hiraMen(y) }
	end
end

local function orders(kekka: AshibaShindan.Kekka): { number }
	local list = {}
	for _, ten in kekka.ten do
		table.insert(list, ten.order)
	end
	return list
end

test(
	"平らな地面なら、どの順の人も立てる。ずらした位置を順に調べ、最後に中心を調べる",
	function()
		local kekka = AshibaShindan.kyoten(NISHI, probeWith({}, 2), 4)
		expect(kekka.status).toBe("Ok")
		expect(kekka.tatenai).toEqual({})
		expect(orders(kekka)).toEqual({ 1, 2, 3, 4, 0 })
		for index, ten in kekka.ten do
			local x = if ten.order == 0 then -220 else -220 + Saishutsugeki.offsetOf(index)
			expect(near(ten.x, x) and near(ten.z, 60) and ten.y == 2 and ten.reason == nil).toBe(true)
		end
		expect(AshibaShindan.textOf("Test", kekka)).toBe(nil)
		expect(AshibaShindan.keyOf("Test", kekka)).toBe(nil)
	end
)

test(
	"ずらした位置に立てなくても、中心に立てれば立てる（再出撃は中心に立つ）",
	function()
		local shift = { x = -220 + Saishutsugeki.offsetOf(1), z = 60 }
		local kekka = AshibaShindan.kyoten(NISHI, probeWith({ shift }, 2), 4)
		expect(kekka.status).toBe("Ok")
		expect(kekka.ten[1].reason).toBe("Headroom")
	end
)

test(
	"ずらした位置にも中心にも立てない順の人がいれば、一部の順の人が立てない",
	function()
		local shift = { x = -220 + Saishutsugeki.offsetOf(1), z = 60 }
		local kekka = AshibaShindan.kyoten(NISHI, probeWith({ shift, { x = -220, z = 60 } }, 2), 4)
		expect(kekka.status).toBe("Ichibu")
		expect(kekka.tatenai).toEqual({ 1 })
		local text = AshibaShindan.textOf("Test", kekka) :: string
		expect(
			string.find(
				text,
				"拠点 Nishi は、1人目が、ずらした位置にも中心にも立てない",
				1,
				true
			) ~= nil
		).toBe(true)
		-- 立てない順のずらした位置と中心だけを、目印の高さで書く
		expect(string.find(text, "1人目 (-229.0, 2.0, 60.0) 足場（頭上）", 1, true) ~= nil).toBe(true)
		expect(string.find(text, "中心 (-220.0, 2.0, 60.0) 足場（頭上）", 1, true) ~= nil).toBe(true)
		expect(string.find(text, "2人目", 1, true)).toBe(nil)
	end
)

test("どの点にも立てなければ、どの順の人も立てない（理由つき）", function()
	local kekka = AshibaShindan.kyoten(NISHI, function(): { Saishutsugeki.Men }
		return {}
	end, 4)
	expect(kekka.status).toBe("Nashi")
	expect(kekka.tatenai).toEqual({ 1, 2, 3, 4 })
	for _, ten in kekka.ten do
		expect(ten.reason).toBe("NoGround")
	end
	local text = AshibaShindan.textOf("Test", kekka) :: string
	expect(
		string.find(
			text,
			"拠点 Nishi は、どの順の人も、ずらした位置にも中心にも立てない",
			1,
			true
		) ~= nil
	).toBe(true)
	expect(string.find(text, "4人目 (-211.0, 2.0, 60.0) 足場（地面なし）", 1, true) ~= nil).toBe(true)
	expect(string.find(text, "再出撃の行き先にならない", 1, true) ~= nil).toBe(true)
end)

test("診断で立てない順の人は、再出撃でもその拠点を足場の理由で外す", function()
	local shift = { x = -220 + Saishutsugeki.offsetOf(1), z = 60 }
	local probe = probeWith({ shift, { x = -220, z = 60 } }, 2)
	local kekka = AshibaShindan.kyoten(NISHI, probe, 4)
	for index = 1, 4 do
		local ikisaki = Saishutsugeki.ikisaki({
			kyoten = { NISHI },
			gun = "Mikatagun",
			x = -220,
			z = 60,
			index = index,
			probe = probe,
		})
		local excluded = #ikisaki.excluded > 0
		expect(excluded).toBe(table.find(kekka.tatenai, index) ~= nil)
	end
end)

test("退避地点は、目印の向きの右へずらした位置と目印の位置を調べる", function()
	local kekka = AshibaShindan.taihi(TAIHI, probeWith({}, 0), 4)
	expect(kekka.kind).toBe("TaihiChiten")
	expect(kekka.status).toBe("Ok")
	for index = 1, 4 do
		local point = Saishutsugeki.taihiPointsOf(TAIHI, index)[1]
		local ten = kekka.ten[index]
		expect(near(ten.x, point.x) and near(ten.z, point.z)).toBe(true)
	end
	-- 北を向く目印の右は東。1人目は西へずれる
	expect(kekka.ten[1].x < 0 and near(kekka.ten[1].z, 370)).toBe(true)
	local nashi = AshibaShindan.taihi(TAIHI, function(): { Saishutsugeki.Men }
		return { { y = 0, normalY = 1, headroom = true, exits = 0 } }
	end, 4)
	local text = AshibaShindan.textOf("Test", nashi) :: string
	expect(
		string.find(
			text,
			"退避地点 T1 は、どの順の人も、ずらした位置にも目印の位置にも立てない",
			1,
			true
		) ~= nil
	).toBe(true)
	expect(string.find(text, "足場（出口なし）", 1, true) ~= nil).toBe(true)
end)

test("並べる人数を減らすと、その人数の順だけ調べる", function()
	local kekka = AshibaShindan.kyoten(NISHI, probeWith({}, 2), 2)
	expect(orders(kekka)).toEqual({ 1, 2, 0 })
	local nashi = AshibaShindan.kyoten(NISHI, function(): { Saishutsugeki.Men }
		return {}
	end, 2)
	expect(nashi.tatenai).toEqual({ 1, 2 })
	expect(nashi.status).toBe("Nashi")
end)

test(
	"位置を読み込めていない場所は調べず、検査未完了にする（地形の不備にしない）",
	function()
		local kekka = AshibaShindan.mikanryo("Kyoten", "Kita", "拠点の目印を読み込めていない")
		expect(kekka.status).toBe("Mikanryo")
		expect(kekka.ten).toEqual({})
		expect(kekka.tatenai).toEqual({})
		expect(AshibaShindan.textOf("Iga1", kekka)).toBe(
			"[Saishutsugeki] 足場の診断（Iga1）: 拠点 Kita は、拠点の目印を読み込めていないので調べていない（検査未完了）"
		)
	end
)

test(
	"同じ結果は同じ鍵、結果か理由が変われば違う鍵（同じ警告を重ねて出さない）",
	function()
		local shift = { x = -220 + Saishutsugeki.offsetOf(1), z = 60 }
		local ichibu = AshibaShindan.kyoten(NISHI, probeWith({ shift, { x = -220, z = 60 } }, 2), 4)
		local again = AshibaShindan.kyoten(NISHI, probeWith({ shift, { x = -220, z = 60 } }, 2), 4)
		local nashi = AshibaShindan.kyoten(NISHI, function(): { Saishutsugeki.Men }
			return {}
		end, 4)
		local key = AshibaShindan.keyOf("Test", ichibu)
		expect(key ~= nil).toBe(true)
		expect(AshibaShindan.keyOf("Test", again)).toBe(key)
		expect(AshibaShindan.keyOf("Test", nashi) ~= key).toBe(true)
		expect(AshibaShindan.keyOf("Iga1", ichibu) ~= key).toBe(true)
	end
)

test(
	"まとめの1行に、場所の数と結果ごとの数と、新しい警告と省いた警告の数を書く",
	function()
		local list = {
			AshibaShindan.kyoten(NISHI, probeWith({}, 2), 4),
			AshibaShindan.kyoten(NISHI, function(): { Saishutsugeki.Men }
				return {}
			end, 4),
			AshibaShindan.taihi(TAIHI, probeWith({}, 0), 4),
			AshibaShindan.mikanryo("Kyoten", "Kita", "拠点の目印を読み込めていない"),
		}
		expect(AshibaShindan.summaryOf("Test", list, 1, 2)).toBe(
			"[Saishutsugeki] 足場の診断（Test）: 拠点 3 か所と退避地点 1 か所を見た"
				.. "（どの順の人も立てない 1、一部の順の人が立てない 0、検査未完了 1）。新しい警告 1、出した警告と同じで省いた 2"
		)
	end
)
