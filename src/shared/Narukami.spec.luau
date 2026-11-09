--!strict
local Config = require("./Config")
local Narukami = require("./Narukami")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Point = Narukami.Point

-- 動きの値。Config.luau の Narukami 節の値を見直してもテストの意味が変わらないよう、ここに写す
local PARAMS = table.clone(Config.Narukami)
PARAMS.Mawari = { Height = 10, Radius = 7, Shuki = 5, Yure = 0.5, YureShuki = 3 }
PARAMS.Kyuko = {
	Jikan = 0.4,
	MinJikan = 0.2,
	Okure = 0.25,
	Kyori = 12,
	Takasa = 0.5,
	Mae = 0.7,
	Modori = 0.9,
	Nukeru = 8,
	Agari = 2,
}
PARAMS.Tomaru = {
	Yuko = true,
	Machi = 6,
	UgokiSokudo = 1,
	Oriru = 1.2,
	Ude = 0.6,
	Ue = 0.75,
	Yoko = 0.35,
	Pitch = 55,
	Takasa = 3,
}
PARAMS.MinIdo = 0.002
PARAMS.MaxPitch = 65
PARAMS.Bank = 0.35
PARAMS.MaxBank = 35

local function point(x: number, y: number, z: number): Point
	return { x = x, y = y, z = z }
end

local function expectNear(actual: Point, expected: Point, tolerance: number?)
	local t = tolerance or 1e-9
	expect(actual.x).toBeNear(expected.x, t)
	expect(actual.y).toBeNear(expected.y, t)
	expect(actual.z).toBeNear(expected.z, t)
end

-- now の入力。ほかは止まっていない・腕がある
local function nyuryoku(now: number, extra: { [string]: any }?): Narukami.Nyuryoku
	local input: any = {
		now = now,
		hanteiAt = nil,
		shizuka = false,
		ude = true,
		ichi = point(7, 10, 0),
		saki = point(0, 0.5, -12),
	}
	for key, value in extra or {} do
		input[key] = value
	end
	return input
end

test("輪は根元の部品の上を、半径と高さのまま一定の周期で回る", function()
	for _, t in { 0, 0.7, 1.25, 3, 4.9 } do
		local p = Narukami.mawariOf(100, 3, -50, t, PARAMS)
		expect(math.sqrt((p.x - 100) ^ 2 + (p.z + 50) ^ 2)).toBeNear(7, 1e-9)
		expect(math.abs(p.y - 13) <= 0.5 + 1e-9).toBe(true)
	end
	-- 周期 5 秒と揺れの周期 3 秒の公倍数でそろう
	expectNear(Narukami.mawariOf(0, 0, 0, 15, PARAMS), Narukami.mawariOf(0, 0, 0, 0, PARAMS), 1e-9)
end)

test("急降下の先は、正面の水平の向きの Kyori 先で、向きの長さによらない", function()
	expectNear(Narukami.kyukoSakiOf(10, 2, 20, 3, 4, PARAMS), point(10 + 7.2, 2.5, 20 + 9.6))
	expectNear(Narukami.kyukoSakiOf(10, 2, 20, 0.3, 0.4, PARAMS), point(10 + 7.2, 2.5, 20 + 9.6))
	-- 向きが無ければ -Z
	expectNear(Narukami.kyukoSakiOf(0, 0, 0, 0, 0, PARAMS), point(0, 0.5, -12))
end)

test(
	"止まって戦っていないのは、最後に動いてからも最後の型からも Machi 秒たったとき",
	function()
		expect(Narukami.shizukaOf(10, 4, nil, PARAMS)).toBe(true)
		expect(Narukami.shizukaOf(10, 5, nil, PARAMS)).toBe(false)
		expect(Narukami.shizukaOf(10, 0, 4, PARAMS)).toBe(true)
		expect(Narukami.shizukaOf(10, 0, 5, PARAMS)).toBe(false)
		-- 型の判定がまだ先なら型の最中
		expect(Narukami.shizukaOf(10, 0, 10.5, PARAMS)).toBe(false)
	end
)

test("型を出すと、判定の時刻に先へ着くように急降下を始める", function()
	local jotai = Narukami.newJotai(0, point(7, 10, 0))
	-- 判定まで Jikan より遠い間は輪のまま
	expect(Narukami.tsugi(jotai, nyuryoku(1, { hanteiAt = 1.5 }), PARAMS)).toBe(jotai)
	local kyuko = Narukami.tsugi(jotai, nyuryoku(1.1, { hanteiAt = 1.5 }), PARAMS)
	expect(kyuko.kind).toBe("Kyuko")
	expect(kyuko.hajime).toBe(1.1)
	expect(kyuko.owari).toBe(1.5)
	expect(kyuko.yonda).toBe(1.5)
	expectNear(kyuko.saki :: Point, point(0, 0.5, -12))
	-- 同じ型では飛び直さない
	local kaeru = Narukami.tsugi(kyuko, nyuryoku(1.5, { hanteiAt = 1.5 }), PARAMS)
	expect(kaeru.kind).toBe("Kaeru")
	local mawaru = Narukami.tsugi(kaeru, nyuryoku(2.4, { hanteiAt = 1.5 }), PARAMS)
	expect(mawaru.kind).toBe("Mawaru")
	expect(Narukami.tsugi(mawaru, nyuryoku(2.5, { hanteiAt = 1.5 }), PARAMS)).toBe(mawaru)
end)

test(
	"型を知るのが遅れたら短い急降下にし、判定を過ぎて間に合わない型には飛ばない",
	function()
		local jotai = Narukami.newJotai(0, point(7, 10, 0))
		local late = Narukami.tsugi(jotai, nyuryoku(1.45, { hanteiAt = 1.5 }), PARAMS)
		expect(late.kind).toBe("Kyuko")
		expect(late.owari).toBeNear(1.65, 1e-9)
		local past = Narukami.tsugi(jotai, nyuryoku(1.6, { hanteiAt = 1.5 }), PARAMS)
		expect(past.kind).toBe("Kyuko")
		-- Okure を過ぎたら読むだけ
		local skip = Narukami.tsugi(jotai, nyuryoku(1.75, { hanteiAt = 1.5 }), PARAMS)
		expect(skip.kind).toBe("Mawaru")
		expect(skip.yonda).toBe(1.5)
		expect(Narukami.tsugi(skip, nyuryoku(1.8, { hanteiAt = 1.5 }), PARAMS)).toBe(skip)
	end
)

test("出る前の型には飛ばない", function()
	local jotai = Narukami.newJotai(1, point(7, 10, 0), 1.2)
	expect(Narukami.tsugi(jotai, nyuryoku(1.1, { hanteiAt = 1.2 }), PARAMS)).toBe(jotai)
end)

test("次の型は戻っている途中でも、今の位置から急降下する", function()
	local kaeru: Narukami.Jotai =
		{ kind = "Kaeru", hajime = 2, owari = 2.9, kara = point(0, 1, -12), muki = point(0, 0, -1), yonda = 1.5 }
	local here = point(3, 4, 5)
	local kyuko = Narukami.tsugi(kaeru, nyuryoku(2.5, { hanteiAt = 2.8, ichi = here }), PARAMS)
	expect(kyuko.kind).toBe("Kyuko")
	expect(kyuko.kara).toBe(here)
end)

test(
	"止まって戦っていない間は腕へ降りて止まり、動くか腕が無くなると飛び立つ",
	function()
		local jotai = Narukami.newJotai(0, point(7, 10, 0))
		-- 腕が無ければ輪のまま
		expect(Narukami.tsugi(jotai, nyuryoku(1, { shizuka = true, ude = false }), PARAMS)).toBe(jotai)
		local oriru = Narukami.tsugi(jotai, nyuryoku(1, { shizuka = true }), PARAMS)
		expect(oriru.kind).toBe("Oriru")
		expect(oriru.owari).toBeNear(2.2, 1e-9)
		-- 降りる途中で動いたら戻る
		expect(Narukami.tsugi(oriru, nyuryoku(1.5), PARAMS).kind).toBe("Kaeru")
		local tomaru = Narukami.tsugi(oriru, nyuryoku(2.2, { shizuka = true }), PARAMS)
		expect(tomaru.kind).toBe("Tomaru")
		expect(Narukami.tsugi(tomaru, nyuryoku(5, { shizuka = true }), PARAMS)).toBe(tomaru)
		local kaeru = Narukami.tsugi(tomaru, nyuryoku(5), PARAMS)
		expect(kaeru.kind).toBe("Kaeru")
		expect(kaeru.owari).toBeNear(5.9, 1e-9)
		expect(Narukami.tsugi(tomaru, nyuryoku(5, { shizuka = true, ude = false }), PARAMS).kind).toBe("Kaeru")
		-- 止まったまま型を出したら、判定に間に合う時刻に腕から急降下する
		local kyuko = Narukami.tsugi(tomaru, nyuryoku(5, { shizuka = true, hanteiAt = 5.3 }), PARAMS)
		expect(kyuko.kind).toBe("Kyuko")
	end
)

test("位置は状態の変わり目でつながる", function()
	local mawari = point(7, 10, 0)
	local ude = point(-1, 3, 0)
	local start = point(0, 12, 5)
	local kyuko = Narukami.tsugi(Narukami.newJotai(0, start), nyuryoku(1, { hanteiAt = 1.4, ichi = start }), PARAMS)
	local saki = kyuko.saki :: Point
	expectNear(Narukami.ichiOf(kyuko, 1, mawari, ude, PARAMS), start)
	expectNear(Narukami.ichiOf(kyuko, 1.4, mawari, ude, PARAMS), saki)
	local kaeru = Narukami.tsugi(kyuko, nyuryoku(1.4, { hanteiAt = 1.4 }), PARAMS)
	expectNear(Narukami.ichiOf(kaeru, 1.4, mawari, ude, PARAMS), saki)
	expectNear(Narukami.ichiOf(kaeru, 2.3, mawari, ude, PARAMS), mawari)
	local mawaru = Narukami.tsugi(kaeru, nyuryoku(2.3, { hanteiAt = 1.4 }), PARAMS)
	expectNear(Narukami.ichiOf(mawaru, 2.3, mawari, ude, PARAMS), mawari)
	local oriru = Narukami.tsugi(mawaru, nyuryoku(3, { hanteiAt = 1.4, shizuka = true, ichi = mawari }), PARAMS)
	expectNear(Narukami.ichiOf(oriru, 3, mawari, ude, PARAMS), mawari)
	expectNear(Narukami.ichiOf(oriru, 4.2, mawari, ude, PARAMS), ude)
	local tomaru = Narukami.tsugi(oriru, nyuryoku(4.2, { hanteiAt = 1.4, shizuka = true }), PARAMS)
	expectNear(Narukami.ichiOf(tomaru, 4.2, mawari, ude, PARAMS), ude)
	-- 腕が消えたら輪の上の位置
	expectNear(Narukami.ichiOf(tomaru, 4.2, mawari, nil, PARAMS), mawari)
	local fly = Narukami.tsugi(tomaru, nyuryoku(5, { hanteiAt = 1.4, ichi = ude }), PARAMS)
	expectNear(Narukami.ichiOf(fly, 5, mawari, ude, PARAMS), ude)
	expectNear(Narukami.ichiOf(fly, 5.9, mawari, ude, PARAMS), mawari)
end)

test(
	"急降下は上から落ち、だんだん速くなり、抜けるときは向きの先へ進みながら上がる",
	function()
		local kara = point(0, 13, 0)
		local saki = point(0, 0.5, -12)
		local kyuko: Narukami.Jotai = { kind = "Kyuko", hajime = 0, owari = 0.4, kara = kara, saki = saki }
		local mawari = point(7, 10, 0)
		local at1 = Narukami.ichiOf(kyuko, 0.1, mawari, nil, PARAMS)
		local at2 = Narukami.ichiOf(kyuko, 0.2, mawari, nil, PARAMS)
		local at3 = Narukami.ichiOf(kyuko, 0.3, mawari, nil, PARAMS)
		expect(at1.y > at2.y and at2.y > at3.y and at3.y > saki.y).toBe(true)
		expect(at1.z > at2.z and at2.z > at3.z and at3.z > saki.z).toBe(true)
		expect(at3.y - saki.y > at1.y - at2.y).toBe(true)
		local kaeru = Narukami.tsugi(kyuko, nyuryoku(0.4), PARAMS)
		expectNear(kaeru.muki :: Point, point(0, 0, -1))
		local after = Narukami.ichiOf(kaeru, 0.5, mawari, nil, PARAMS)
		expect(after.z < saki.z).toBe(true)
		expect(after.y > saki.y).toBe(true)
	end
)

test("翼の角度は羽ばたく状態で振れ、急降下と止まる間は振れない", function()
	local p = Config.Narukami
	local function range(kind: Narukami.Kind): (number, number)
		local low, high = math.huge, -math.huge
		for t = 0, 2, 0.01 do
			local ue = Narukami.haneOf(kind, t, p).ue
			low, high = math.min(low, ue), math.max(high, ue)
		end
		return low, high
	end
	for _, kind in { "Mawaru", "Kaeru", "Oriru" } :: { Narukami.Kind } do
		local low, high = range(kind)
		expect(high - low > 20).toBe(true)
	end
	for _, kind in { "Kyuko", "Tomaru" } :: { Narukami.Kind } do
		local low, high = range(kind)
		expect(high - low < 1e-6).toBe(true)
	end
	-- 急降下は翼を後ろへ流し、止まる間は後ろへたたんで縦に捻る
	expect(Narukami.haneOf("Kyuko", 0, p).ushiro > Narukami.haneOf("Mawaru", 0, p).ushiro).toBe(true)
	expect(Narukami.haneOf("Tomaru", 0, p).ushiro >= 70).toBe(true)
	expect(Narukami.haneOf("Tomaru", 0, p).hineri >= 60).toBe(true)
	-- 肘は肩より遅れて振れる
	local h = Narukami.haneOf("Mawaru", p.Habataki.Mawaru.Shuki / 4, p)
	expect(h.ue).toBeNear(p.Habataki.Mawaru.Ue + p.Habataki.Mawaru.Haba, 1e-9)
	expect(h.hiji < p.Habataki.Mawaru.Hiji + p.Habataki.Mawaru.HijiHaba).toBe(true)
end)

test(
	"飛び立つ向きは太陽の方角を保ち、地平の太陽でも上を向く単位の向き（#184）",
	function()
		local h = Narukami.tobitatsuHoukouOf(point(0.8, 0.05, -0.6), PARAMS)
		expect(h.x * h.x + h.y * h.y + h.z * h.z).toBeNear(1, 1e-9)
		expect(h.x / h.z).toBeNear(0.8 / -0.6, 1e-9)
		expect(h.y / math.sqrt(h.x * h.x + h.z * h.z)).toBeNear(PARAMS.Scene.Noboru, 1e-9)
		-- 真上の太陽は水平の向きが無いので北へ
		local ue = Narukami.tobitatsuHoukouOf(point(0, 1, 0), PARAMS)
		expect(ue.z < 0 and ue.y > 0).toBe(true)
		expect(ue.x).toBe(0)
	end
)

test("飛び立つ位置は腕から始まり、向きの方へ離れて上へ跳ねる（#184）", function()
	local start = point(10, 5, -20)
	local h = Narukami.tobitatsuHoukouOf(point(1, 0, 0), PARAMS)
	expectNear(Narukami.tobitatsuOf(start, h, 0, PARAMS), start)
	local mae = -math.huge
	for _, t in { 0.1, 0.5, 1, 2 } do
		local at = Narukami.tobitatsuOf(start, h, t, PARAMS)
		expect(at.x > mae).toBe(true)
		mae = at.x
		expect(at.y > start.y).toBe(true)
	end
	-- 消えるまでに画面の奥まで飛ぶ
	local owari = Narukami.tobitatsuOf(start, h, PARAMS.Scene.Byo, PARAMS)
	expect(owari.x - start.x > 60).toBe(true)
end)

test("寄せる計算は目標へ近づき、フレームの長さによらない", function()
	expect(Narukami.yoseOf(0, 10, 0, 5)).toBe(0)
	expect(Narukami.yoseOf(10, 10, 1, 5)).toBe(10)
	local once = Narukami.yoseOf(0, 10, 0.2, 5)
	local twice = Narukami.yoseOf(Narukami.yoseOf(0, 10, 0.1, 5), 10, 0.1, 5)
	expect(once).toBeNear(twice, 1e-9)
	expect(once > 0 and once < 10).toBe(true)
end)

test("前の向きは動いた向きで、上下の傾きに上限があり、動かなければ nil", function()
	local f = Narukami.mukiOf(1, 0, 0, PARAMS) :: Point
	expectNear(f, point(1, 0, 0))
	local steep = Narukami.mukiOf(0.1, -10, 0, PARAMS) :: Point
	expect(steep.y).toBeNear(-math.sin(math.rad(65)), 1e-9)
	expect(steep.x).toBeNear(math.cos(math.rad(65)), 1e-9)
	expect(math.sqrt(steep.x ^ 2 + steep.y ^ 2 + steep.z ^ 2)).toBeNear(1, 1e-9)
	expect(Narukami.mukiOf(0, 0, 0, PARAMS)).toBe(nil)
	expect(Narukami.mukiOf(0.001, 0, 0, PARAMS)).toBe(nil)
	expect(Narukami.mukiOf(0, -1, 0, PARAMS)).toBe(nil)
end)

test("体の傾きは曲がる向きで決まり、上限がある", function()
	-- 前（-Z）から左（-X）へ曲がると正。左の翼を下げる
	local left = Narukami.bankOf(0, -1, -math.sin(0.1), -math.cos(0.1), 0.1, PARAMS)
	expect(left).toBeNear(math.deg(1) * 0.35, 1e-9)
	expect(Narukami.bankOf(0, -1, math.sin(0.1), -math.cos(0.1), 0.1, PARAMS)).toBeNear(-math.deg(1) * 0.35, 1e-9)
	expect(Narukami.bankOf(0, -1, -1, 0, 0.01, PARAMS)).toBe(35)
	-- 角度の 180 度の継ぎ目をまたいでも小さく曲がる
	local wrap = Narukami.bankOf(math.sin(0.05), 1, -math.sin(0.05), 1, 1, PARAMS)
	expect(math.abs(wrap) < 5).toBe(true)
	expect(Narukami.bankOf(0, -1, -1, 0, 0, PARAMS)).toBe(0)
end)

test("鷹は胴・頭・くちばし・尾の部品を持つ", function()
	local names: { [string]: boolean } = {}
	for _, def in Config.Narukami.Buhin do
		names[def.Name] = true
		expect(def.Kata == "Block" or def.Kata == "Wedge").toBe(true)
		expect(#def.Size).toBe(3)
		expect(#def.Ichi).toBe(3)
		expect(#def.Iro).toBe(3)
		for _, value in def.Size do
			expect(value > 0).toBe(true)
		end
	end
	for _, name in { "Do", "Atama", "Kuchibashi", "O" } do
		expect(names[name]).toBe(true)
	end
end)

test("翼は棒に見えない。幅が広く、羽ばたく間も遠目に大きい", function()
	local n = Config.Narukami
	local hane = n.Hane
	local span = hane.Uchi.Span + hane.Soto.Span + hane.Hashi.Span
	-- 三角の端は面積が半分
	local area = hane.Uchi.Span * hane.Uchi.Chord
		+ hane.Uchi.Span * hane.Obi.Chord
		+ hane.Soto.Span * hane.Soto.Chord
		+ hane.Hashi.Span * hane.Hashi.Chord / 2
	-- 片方の翼の平均の幅が、翼の長さの 4 分の 1 以上
	expect(area / span / span >= 0.25).toBe(true)
	-- 板は厚みより十分に広い。厚みが無いと、翼を真横から見たときに線になる
	for _, ita in { hane.Uchi, hane.Soto, hane.Hashi } do
		expect(ita.Chord >= ita.Atsusa * 5).toBe(true)
	end
	for _, ita in { hane.Uchi, hane.Soto, hane.Hashi } do
		expect(ita.Atsusa >= 0.08).toBe(true)
	end
	-- 飛ぶ間は前の縁を上げ、真正面や真後ろから見ても板の面が見える
	for _, kind in { "Mawaru", "Kyuko", "Kaeru" } do
		expect(n.Habataki[kind].Hineri > 0).toBe(true)
	end
	-- 両翼の幅が、背丈 5 スタッドの体より広い（遠目に読める）
	local wingspan = 2 * (hane.Kata[1] + span) * n.Scale
	expect(wingspan > 5).toBe(true)
end)
