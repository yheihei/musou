--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local KoteiFuda = require("./KoteiFuda")
local Kyoten = require("./Kyoten")
local LabelSentaku = require("./LabelSentaku")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Candidate = LabelSentaku.Candidate

-- 選び方の値。Config.luau の LabelSentaku 節と同じ値を写し、仮の値を見直してもテストの意図が変わらないようにする
local PARAMS: LabelSentaku.Params = {
	MaxCount = 3,
	NearDistance = 200,
	NearMargin = 20,
	FocusAngle = 10,
	FocusKeepAngle = 15,
	FocusDelay = 0.3,
	HoldTime = 0.5,
	StickyDistance = 30,
	ScreenMargin = 24,
	OverlapMargin = 8,
	UpdateInterval = 0.1,
	KoteiFuda = true,
	KoteiHoldTime = 0.5,
	KoteiStickyDistance = 10,
	KoteiGap = 6,
}

-- 画面の大きさ（PC の窓）と、名札の大きさ（拠点の名札、秘計の地点の1行の名札）
local WIDTH, HEIGHT = 1280, 720
local LABEL_WIDTH, LABEL_HEIGHT = 160, 44
local SHORT_WIDTH, SHORT_HEIGHT = 128, 26

-- 名札の候補。省いた値は、画面の真ん中の上寄りにある、近くの、注目の角度の外の名札
local function candidate(kind: LabelSentaku.Kind, id: string, fields: { [string]: any }?): Candidate
	local result: { [string]: any } = {
		key = LabelSentaku.keyOf(kind, id),
		kind = kind,
		distance = 100,
		inside = false,
		usable = false,
		angle = 90,
		front = true,
		x = 640,
		y = 300,
		width = if kind == "Kyoten" then LABEL_WIDTH else SHORT_WIDTH,
		height = if kind == "Kyoten" then LABEL_HEIGHT else SHORT_HEIGHT,
	}
	for name, value in fields or {} do
		result[name] = value
	end
	return result :: any
end

local function kyoten(id: string, fields: { [string]: any }?): Candidate
	return candidate("Kyoten", id, fields)
end

local function choose(candidates: { Candidate }, state: LabelSentaku.State, now: number): LabelSentaku.Result
	return LabelSentaku.choose(candidates, WIDTH, HEIGHT, state, now, PARAMS)
end

-- 出す名札の名前（置いた順）
local function keysOf(result: LabelSentaku.Result): { string }
	local keys = {}
	for _, item in result.selected do
		table.insert(keys, item.key)
	end
	return keys
end

-- 出す名札の名前から引く、出す理由
local function reasonsOf(result: LabelSentaku.Result): { [string]: string }
	local reasons = {}
	for _, item in result.selected do
		reasons[item.key] = item.reason
	end
	return reasons
end

test("近くの拠点と秘計の地点は、近い順に合計3件まで出す", function()
	local result = choose({
		kyoten("A", { distance = 150, x = 150 }),
		kyoten("B", { distance = 50, x = 400 }),
		candidate("Rakuseki", "R1", { distance = 80, x = 650 }),
		kyoten("C", { distance = 190, x = 900 }),
		candidate("Daikakei", "D1", { distance = 120, x = 1150 }),
	}, LabelSentaku.newState(), 0)
	expect(keysOf(result)).toEqual({ "Kyoten/B", "Rakuseki/R1", "Daikakei/D1" })
	expect(reasonsOf(result)["Kyoten/B"]).toBe("Near")
end)

test(
	"近くとみなすのはプレイヤーから 200 スタッドまでで、遠い拠点は注目していなければ出さない",
	function()
		local result = choose({
			kyoten("A", { distance = 200, x = 300 }),
			kyoten("B", { distance = 201, x = 640 }),
			kyoten("C", { distance = 600, x = 1000 }),
			candidate("Rakuseki", "R1", { distance = 250, x = 1100, y = 500 }),
		}, LabelSentaku.newState(), 0)
		expect(keysOf(result)).toEqual({ "Kyoten/A" })
	end
)

test(
	"注目の拠点は、カメラの向きの左右 10 度以内でプレイヤーに一番近い拠点で、遠い拠点はそれ1つだけを向きを止めてから出す",
	function()
		local state = LabelSentaku.newState()
		local view = {
			-- 峠のふもとと、その奥の風魔の本陣はほぼ同じ向きに並ぶ
			kyoten("Fumoto", { distance = 640, angle = 3, x = 600 }),
			kyoten("FumaHonjin", { distance = 980, angle = 1, x = 640, y = 290 }),
			kyoten("Kawakami", { distance = 820, angle = 20, x = 900 }),
		}
		local first = choose(view, state, 0)
		expect(keysOf(first)).toEqual({})
		expect(first.focus).toBe(nil)
		local settled = choose(view, state, 0.4)
		expect(keysOf(settled)).toEqual({ "Kyoten/Fumoto" })
		expect(settled.focus).toBe("Kyoten/Fumoto")
		expect(reasonsOf(settled)["Kyoten/Fumoto"]).toBe("Focus")
	end
)

test("中にいる拠点と秘計の地点は注目にしない", function()
	local state = LabelSentaku.newState()
	local view = {
		kyoten("Naka", { distance = 20, inside = true, angle = 1, x = 640, y = 150 }),
		candidate("Rakuseki", "R1", { distance = 230, angle = 0, x = 640, y = 400 }),
		kyoten("Oku", { distance = 500, angle = 4, x = 700, y = 600 }),
	}
	choose(view, state, 0)
	local result = choose(view, state, 0.4)
	expect(result.focus).toBe("Kyoten/Oku")
	expect(keysOf(result)).toEqual({ "Kyoten/Naka", "Kyoten/Oku" })
	expect(reasonsOf(result)["Kyoten/Naka"]).toBe("Inside")
end)

test("カメラを振っている間は注目を移さず、向きを止めて 0.3 秒たったら移す", function()
	local state = LabelSentaku.newState()
	local function view(a: number, b: number, c: number): { Candidate }
		return {
			kyoten("A", { distance = 500, angle = a, x = 300 }),
			kyoten("B", { distance = 500, angle = b, x = 640 }),
			kyoten("C", { distance = 500, angle = c, x = 980 }),
		}
	end
	-- 0.1 秒ごとに A・B・C の順に向きを振る
	expect(keysOf(choose(view(2, 30, 60), state, 0))).toEqual({})
	expect(keysOf(choose(view(30, 2, 30), state, 0.1))).toEqual({})
	expect(keysOf(choose(view(60, 30, 2), state, 0.2))).toEqual({})
	expect(keysOf(choose(view(60, 30, 2), state, 0.4))).toEqual({})
	local settled = choose(view(60, 30, 2), state, 0.6)
	expect(keysOf(settled)).toEqual({ "Kyoten/C" })
end)

test(
	"注目の拠点は左右 15 度まで注目のままで、新しく注目にするのは 10 度以内だけ",
	function()
		local state = LabelSentaku.newState()
		choose({ kyoten("A", { distance = 500, angle = 5 }) }, state, 0)
		expect(choose({ kyoten("A", { distance = 500, angle = 5 }) }, state, 1).focus).toBe("Kyoten/A")
		local kept = choose({ kyoten("A", { distance = 500, angle = 13 }) }, state, 1.1)
		expect(kept.focus).toBe("Kyoten/A")
		expect(reasonsOf(kept)["Kyoten/A"]).toBe("Focus")
		-- 15 度を超えると注目から外れ、名札は猶予の間だけ残る
		local lost = choose({ kyoten("A", { distance = 500, angle = 16 }) }, state, 1.2)
		expect(lost.focus).toBe(nil)
		expect(reasonsOf(lost)["Kyoten/A"]).toBe("Hold")
		-- 12 度へ戻しても注目にしない
		expect(choose({ kyoten("A", { distance = 500, angle = 12 }) }, state, 1.3).focus).toBe(nil)
		expect(choose({ kyoten("A", { distance = 500, angle = 12 }) }, state, 2).focus).toBe(nil)
	end
)

test(
	"注目は、今の注目より StickyDistance 以上近い拠点が向きに入ったときだけ移す",
	function()
		local state = LabelSentaku.newState()
		local function view(near: number): { Candidate }
			return {
				kyoten("Mae", { distance = 600, angle = 2, x = 400 }),
				kyoten("Yoko", { distance = near, angle = 8, x = 900 }),
			}
		end
		choose(view(700), state, 0)
		expect(choose(view(700), state, 0.4).focus).toBe("Kyoten/Mae")
		-- 20 スタッドだけ近い拠点では移さない
		choose(view(580), state, 0.5)
		expect(choose(view(580), state, 1).focus).toBe("Kyoten/Mae")
		-- 十分に近い拠点が入ったら、続けて一番になってから移す
		expect(choose(view(400), state, 1.1).focus).toBe("Kyoten/Mae")
		expect(choose(view(400), state, 1.5).focus).toBe("Kyoten/Yoko")
	end
)

test(
	"注目の拠点は、今使える秘計の地点（持ち込んでまだ使っておらず、対象になる距離の内）より先に置く",
	function()
		-- 大火計地域の名札。y が 330 なら、奥の注目の拠点の名札と重なる
		local function view(usable: boolean, y: number): { Candidate }
			return {
				candidate(
					"Daikakei",
					"D1",
					{ distance = 40, usable = usable, x = 640, y = y, width = LABEL_WIDTH, height = LABEL_HEIGHT }
				),
				kyoten("Fumoto", { distance = 500, angle = 1, x = 640, y = 300 }),
			}
		end
		-- 注目が決まるまで（向きを止めて 0.3 秒）は今使える秘計の地点を出し、注目が決まったら重なる地点の名札を消す
		local state = LabelSentaku.newState()
		local before = choose(view(true, 330), state, 0)
		expect(keysOf(before)).toEqual({ "Daikakei/D1" })
		expect(reasonsOf(before)["Daikakei/D1"]).toBe("Usable")
		local overlapped = choose(view(true, 330), state, 0.4)
		expect(keysOf(overlapped)).toEqual({ "Kyoten/Fumoto" })
		expect(reasonsOf(overlapped)["Kyoten/Fumoto"]).toBe("Focus")
		expect(overlapped.focus).toBe("Kyoten/Fumoto")
		-- 重ならなければ両方を、注目の拠点を先にして出す
		local apart = LabelSentaku.newState()
		choose(view(true, 500), apart, 0)
		local both = choose(view(true, 500), apart, 0.4)
		expect(keysOf(both)).toEqual({ "Kyoten/Fumoto", "Daikakei/D1" })
		expect(reasonsOf(both)).toEqual({ ["Kyoten/Fumoto"] = "Focus", ["Daikakei/D1"] = "Usable" })
		-- 拠点に usable を付けても、今使える秘計の地点にはしない
		local kyotenOnly = choose({ kyoten("A", { distance = 50, usable = true }) }, LabelSentaku.newState(), 0)
		expect(reasonsOf(kyotenOnly)["Kyoten/A"]).toBe("Near")
	end
)

test(
	"件数の上限では、中にいる拠点と注目の拠点を、今使える秘計の地点と近くのものより先に残す",
	function()
		local state = LabelSentaku.newState()
		local view = {
			kyoten("Naka", { distance = 30, inside = true, x = 300, y = 200 }),
			kyoten("Chumoku", { distance = 600, angle = 2, x = 640, y = 200 }),
			candidate("Rakuseki", "R1", { distance = 50, usable = true, x = 980, y = 200 }),
			candidate("Daikakei", "D1", { distance = 20, usable = true, x = 300, y = 500 }),
			kyoten("Chikaku", { distance = 60, x = 980, y = 500 }),
		}
		-- 注目が決まる前は、中にいる拠点と今使える秘計の地点2つで上限になる
		expect(keysOf(choose(view, state, 0))).toEqual({ "Kyoten/Naka", "Daikakei/D1", "Rakuseki/R1" })
		local settled = choose(view, state, 0.4)
		expect(keysOf(settled)).toEqual({ "Kyoten/Naka", "Kyoten/Chumoku", "Daikakei/D1" })
		expect(reasonsOf(settled)).toEqual({
			["Kyoten/Naka"] = "Inside",
			["Kyoten/Chumoku"] = "Focus",
			["Daikakei/D1"] = "Usable",
		})
	end
)

test("カメラの後ろと画面の外の名札は出さない", function()
	local result = choose({
		kyoten("Ushiro", { distance = 50, front = false }),
		kyoten("Hidari", { distance = 60, x = -10 }),
		kyoten("Shita", { distance = 70, y = HEIGHT + 10 }),
		kyoten("Naka", { distance = 20, inside = true, front = false }),
		candidate("Daikakei", "D1", { distance = 0, x = WIDTH + 30 }),
		kyoten("Mae", { distance = 90 }),
	}, LabelSentaku.newState(), 0)
	expect(keysOf(result)).toEqual({ "Kyoten/Mae" })
end)

test(
	"新しく出す名札は画面の縁から 24 ピクセル内側だけで、出している名札は画面の縁まで残す",
	function()
		local state = LabelSentaku.newState()
		expect(keysOf(choose({ kyoten("A", { x = 20 }) }, state, 0))).toEqual({})
		expect(keysOf(choose({ kyoten("A", { x = 30 }) }, state, 0.1))).toEqual({ "Kyoten/A" })
		expect(keysOf(choose({ kyoten("A", { x = 2 }) }, state, 0.2))).toEqual({ "Kyoten/A" })
		expect(keysOf(choose({ kyoten("A", { x = -1 }) }, state, 0.3))).toEqual({})
		expect(keysOf(choose({ kyoten("A", { x = 10 }) }, state, 0.4))).toEqual({})
	end
)

test(
	"中にいる拠点、注目の拠点、近くのものの順に置き、重なる名札は優先の低い方を出さない",
	function()
		local state = LabelSentaku.newState()
		local function view(): { Candidate }
			return {
				-- 中にいる拠点（攻略中）。名札は近くの秘計の地点より遠いが先に置く
				kyoten("Naka", { distance = 45, inside = true, x = 640, y = 200 }),
				candidate("Rakuseki", "R1", { distance = 10, x = 660, y = 210 }),
				-- 注目の拠点（遠い）と、その名札に重なる近くの拠点
				kyoten("Chumoku", { distance = 600, angle = 2, x = 640, y = 400 }),
				kyoten("Chikaku", { distance = 150, x = 700, y = 410 }),
				-- 離れたところにある近くの拠点
				kyoten("Hanare", { distance = 190, x = 1100, y = 400 }),
			}
		end
		local first = choose(view(), state, 0)
		expect(keysOf(first)).toEqual({ "Kyoten/Naka", "Kyoten/Chikaku", "Kyoten/Hanare" })
		local settled = choose(view(), state, 0.4)
		expect(keysOf(settled)).toEqual({ "Kyoten/Naka", "Kyoten/Chumoku", "Kyoten/Hanare" })
		expect(reasonsOf(settled)).toEqual({
			["Kyoten/Naka"] = "Inside",
			["Kyoten/Chumoku"] = "Focus",
			["Kyoten/Hanare"] = "Near",
		})
	end
)

test(
	"新しく出す名札は置いた名札から 8 ピクセル離れていなければ出さず、出している名札は重なるまで残す",
	function()
		local state = LabelSentaku.newState()
		-- B の左の縁と A の右の縁の間を gap ピクセルにする
		local function view(gap: number): { Candidate }
			return {
				kyoten("A", { distance = 50, x = 640 }),
				kyoten("B", { distance = 60, x = 640 + LABEL_WIDTH + gap }),
			}
		end
		expect(keysOf(choose(view(4), state, 0))).toEqual({ "Kyoten/A" })
		expect(keysOf(choose(view(10), state, 0.1))).toEqual({ "Kyoten/A", "Kyoten/B" })
		expect(keysOf(choose(view(4), state, 0.2))).toEqual({ "Kyoten/A", "Kyoten/B" })
		-- 辺が接するだけなら重ならない
		expect(keysOf(choose(view(0), state, 0.3))).toEqual({ "Kyoten/A", "Kyoten/B" })
		expect(keysOf(choose(view(-2), state, 0.4))).toEqual({ "Kyoten/A" })
		expect(keysOf(choose(view(4), state, 0.5))).toEqual({ "Kyoten/A" })
	end
)

test(
	"近い順は出している名札を 30 スタッド近いとみなし、少しの差では入れ替えない",
	function()
		local state = LabelSentaku.newState()
		-- A と B の名札は重なる
		local function view(a: number, b: number): { Candidate }
			return {
				kyoten("A", { distance = a, x = 640 }),
				kyoten("B", { distance = b, x = 660 }),
			}
		end
		expect(keysOf(choose(view(100, 110), state, 0))).toEqual({ "Kyoten/A" })
		expect(keysOf(choose(view(125, 110), state, 0.1))).toEqual({ "Kyoten/A" })
		expect(keysOf(choose(view(145, 110), state, 0.2))).toEqual({ "Kyoten/B" })
	end
)

test(
	"出す理由が無くなった名札は 0.5 秒だけ残し、出している名札は 220 スタッドまで近くとみなす",
	function()
		local state = LabelSentaku.newState()
		local function view(distance: number): { Candidate }
			return { kyoten("A", { distance = distance }) }
		end
		expect(keysOf(choose(view(150), state, 0))).toEqual({ "Kyoten/A" })
		expect(reasonsOf(choose(view(215), state, 0.1))["Kyoten/A"]).toBe("Near")
		expect(reasonsOf(choose(view(230), state, 0.2))["Kyoten/A"]).toBe("Hold")
		expect(reasonsOf(choose(view(230), state, 0.6))["Kyoten/A"]).toBe("Hold")
		expect(keysOf(choose(view(230), state, 0.75))).toEqual({})
		-- 消えた後に新しく出すのは 200 スタッド以内から
		expect(keysOf(choose(view(210), state, 0.8))).toEqual({})
		expect(keysOf(choose(view(200), state, 0.9))).toEqual({ "Kyoten/A" })
	end
)

test("猶予で残す名札も、件数の上限を超えない", function()
	local state = LabelSentaku.newState()
	local function view(c: number): { Candidate }
		return {
			kyoten("A", { distance = 50, x = 200 }),
			kyoten("B", { distance = 60, x = 500 }),
			kyoten("C", { distance = c, x = 800 }),
			kyoten("D", { distance = 190, x = 1100 }),
		}
	end
	expect(keysOf(choose(view(100), state, 0))).toEqual({ "Kyoten/A", "Kyoten/B", "Kyoten/C" })
	expect(keysOf(choose(view(300), state, 0.1))).toEqual({ "Kyoten/A", "Kyoten/B", "Kyoten/D" })
end)

test(
	"カメラと体の小さな揺れでは、出す名札も注目も変わらない（点滅しない）",
	function()
		local state = LabelSentaku.newState()
		-- wave は -1〜1 の揺れ。境目をまたぐ大きさで揺らす
		local function view(wave: number): { Candidate }
			return {
				-- 近さの境目（200 スタッド）をまたぐ拠点
				kyoten("Sakaime", { distance = 198 + 5 * wave, x = 640 + 3 * wave, y = 500 }),
				-- 画面の左の縁の近く（新しく出せるのは 24 ピクセルから）にいる秘計の地点
				candidate("Rakuseki", "R1", { distance = 80, x = 26 + 5 * wave, y = 300 + 2 * wave }),
				-- 注目の角度の境目（10 度）をまたぐ遠くの拠点
				kyoten("Chumoku", { distance = 600, angle = 9 + 3 * wave, x = 900 + 4 * wave, y = 250 }),
			}
		end
		choose(view(0), state, 0)
		local settled = choose(view(0), state, 0.4)
		local expected = keysOf(settled)
		expect(#expected).toBe(3)
		expect(settled.focus).toBe("Kyoten/Chumoku")
		for tick = 1, 60 do
			local result = choose(view(math.sin(tick * 1.7)), state, 0.4 + tick * PARAMS.UpdateInterval)
			expect(keysOf(result)).toEqual(expected)
			expect(result.focus).toBe("Kyoten/Chumoku")
		end
	end
)

test(
	"選び方の状態はクライアントごとで、片方の注目と距離がもう片方の名札を変えない",
	function()
		local one = LabelSentaku.newState()
		local two = LabelSentaku.newState()
		-- 1人目は遠くの峠のふもとを向き、2人目は崖下の近くで崖下を向く
		local oneView = {
			kyoten("Fumoto", { distance = 600, angle = 2, x = 640 }),
			kyoten("Gakeshita", { distance = 700, angle = 40, x = 200 }),
		}
		local twoView = {
			kyoten("Fumoto", { distance = 400, angle = 70, x = 1200 }),
			kyoten("Gakeshita", { distance = 120, angle = 5, x = 640 }),
		}
		choose(oneView, one, 0)
		choose(twoView, two, 0)
		local oneResult = choose(oneView, one, 0.4)
		local twoResult = choose(twoView, two, 0.4)
		expect(keysOf(oneResult)).toEqual({ "Kyoten/Fumoto" })
		expect(oneResult.focus).toBe("Kyoten/Fumoto")
		expect(keysOf(twoResult)).toEqual({ "Kyoten/Gakeshita" })
		expect(twoResult.focus).toBe("Kyoten/Gakeshita")
		-- 2人目が向きを変えて名札が消えても、1人目の名札はそのまま
		choose({ kyoten("Gakeshita", { distance = 120, angle = 90, front = false }) }, two, 0.5)
		expect(keysOf(choose(oneView, one, 0.5))).toEqual({ "Kyoten/Fumoto" })
	end
)

test("Config の値を渡さなければ Config.luau の LabelSentaku 節で選ぶ", function()
	local result = LabelSentaku.choose({
		kyoten("A", { distance = Config.LabelSentaku.NearDistance, x = 300 }),
		kyoten("B", { distance = Config.LabelSentaku.NearDistance + 1, x = 900 }),
	}, WIDTH, HEIGHT, LabelSentaku.newState(), 0)
	expect(keysOf(result)).toEqual({ "Kyoten/A" })
end)

test("Config.luau の LabelSentaku 節の値の関係", function()
	local p = Config.LabelSentaku
	expect(p.MaxCount >= 1 and p.MaxCount == math.floor(p.MaxCount)).toBe(true)
	expect(p.NearDistance > 0 and p.NearMargin >= 0).toBe(true)
	-- 注目のまま残す角度は、新しく注目にする角度以上
	expect(p.FocusAngle > 0 and p.FocusKeepAngle >= p.FocusAngle).toBe(true)
	expect(p.StickyDistance >= 0 and p.ScreenMargin >= 0 and p.OverlapMargin >= 0).toBe(true)
	-- 選び直す間隔より猶予が長くないと、猶予が効かない
	expect(p.UpdateInterval > 0 and p.UpdateInterval < p.HoldTime and p.UpdateInterval <= p.FocusDelay).toBe(true)
	-- 固定札の猶予も、選び直す間隔より長い
	expect(type(p.KoteiFuda)).toBe("boolean")
	expect(p.UpdateInterval < p.KoteiHoldTime).toBe(true)
	expect(p.KoteiStickyDistance >= 0 and p.KoteiGap >= 0).toBe(true)
end)

-- 固定札の候補
local function koho(id: string, distance: number, inside: boolean): LabelSentaku.KoteiKoho
	return { id = id, distance = distance, inside = inside }
end

local function chooseKotei(list: { LabelSentaku.KoteiKoho }, state: LabelSentaku.KoteiState, now: number): string?
	return LabelSentaku.chooseKotei(list, state, now, PARAMS)
end

test(
	"固定札には中にいる拠点を1つだけ出し、範囲の外の拠点は近くても出さない",
	function()
		local state = LabelSentaku.newKoteiState()
		expect(chooseKotei({ koho("Monzen", 5, false), koho("Fumoto", 30, true) }, state, 0)).toBe("Fumoto")
		expect(chooseKotei({ koho("Monzen", 5, false) }, LabelSentaku.newKoteiState(), 0)).toBe(nil)
		expect(chooseKotei({}, LabelSentaku.newKoteiState(), 0)).toBe(nil)
	end
)

test(
	"範囲が重なる拠点では中心に近い方を出し、差が 10 スタッドまでなら出している拠点を保ち、同じ距離なら拠点 ID の順",
	function()
		-- 初めて選ぶときは、中心に近い方。同じ距離なら拠点 ID の順
		expect(chooseKotei({ koho("B", 30, true), koho("A", 20, true) }, LabelSentaku.newKoteiState(), 0)).toBe("A")
		expect(chooseKotei({ koho("B", 25, true), koho("A", 25, true) }, LabelSentaku.newKoteiState(), 0)).toBe("A")
		-- 出している B は 10 スタッドだけ近いとみなすので、A が 10 スタッドより近くなってから移す
		local state = LabelSentaku.newKoteiState()
		expect(chooseKotei({ koho("A", 30, true), koho("B", 20, true) }, state, 0)).toBe("B")
		expect(chooseKotei({ koho("A", 20, true), koho("B", 25, true) }, state, 0.1)).toBe("B")
		expect(chooseKotei({ koho("A", 15, true), koho("B", 25, true) }, state, 0.2)).toBe("B")
		expect(chooseKotei({ koho("A", 14, true), koho("B", 25, true) }, state, 0.3)).toBe("A")
		-- 同じ位置で選び直しても揺れない
		for tick = 1, 20 do
			expect(chooseKotei({ koho("B", 18, true), koho("A", 14, true) }, state, 0.3 + tick * 0.1)).toBe("A")
		end
		-- 上乗せが 0 でも、同じ距離なら出している拠点を保つ
		local noSticky = table.clone(PARAMS)
		noSticky.KoteiStickyDistance = 0
		local flat = LabelSentaku.newKoteiState()
		expect(LabelSentaku.chooseKotei({ koho("B", 10, true) }, flat, 0, noSticky)).toBe("B")
		expect(LabelSentaku.chooseKotei({ koho("A", 10, true), koho("B", 10, true) }, flat, 0.1, noSticky)).toBe("B")
	end
)

test(
	"範囲を出ても 0.5 秒は固定札を残し、その間に戻れば消さずに続け、過ぎたら消す",
	function()
		local state = LabelSentaku.newKoteiState()
		expect(chooseKotei({ koho("Fumoto", 30, true) }, state, 0)).toBe("Fumoto")
		expect(chooseKotei({ koho("Fumoto", 45, false) }, state, 0.1)).toBe("Fumoto")
		expect(chooseKotei({ koho("Fumoto", 45, false) }, state, 0.5)).toBe("Fumoto")
		-- 猶予の間に戻ったら、出したまま猶予を数え直す
		expect(chooseKotei({ koho("Fumoto", 39, true) }, state, 0.55)).toBe("Fumoto")
		expect(chooseKotei({ koho("Fumoto", 45, false) }, state, 0.6)).toBe("Fumoto")
		expect(chooseKotei({ koho("Fumoto", 45, false) }, state, 1.05)).toBe("Fumoto")
		expect(chooseKotei({ koho("Fumoto", 45, false) }, state, 1.15)).toBe(nil)
		expect(state.current).toBe(nil)
		-- 消えた後は、範囲に入るまで出さない
		expect(chooseKotei({ koho("Fumoto", 45, false) }, state, 1.25)).toBe(nil)
		expect(chooseKotei({ koho("Fumoto", 39, true) }, state, 1.35)).toBe("Fumoto")
	end
)

test("範囲の縁で出入りを繰り返しても、固定札は点滅しない", function()
	local state = LabelSentaku.newKoteiState()
	for tick = 0, 60 do
		-- 0.1 秒ごとに、縁の内と外を行き来する
		local inside = tick % 2 == 0
		expect(chooseKotei({ koho("Fumoto", 40, inside) }, state, tick * PARAMS.UpdateInterval)).toBe("Fumoto")
	end
end)

test(
	"ほかの拠点の範囲に入ったらすぐ移し、拠点が無くなったら（拠点の板を消したときなど）猶予なしで消す",
	function()
		local state = LabelSentaku.newKoteiState()
		expect(chooseKotei({ koho("A", 30, true), koho("B", 90, false) }, state, 0)).toBe("A")
		expect(chooseKotei({ koho("A", 50, false), koho("B", 35, true) }, state, 0.1)).toBe("B")
		-- 拠点の一覧から消えたら、猶予を待たない
		expect(chooseKotei({}, state, 0.2)).toBe(nil)
		expect(state.current).toBe(nil)
		expect(chooseKotei({ koho("A", 30, false), koho("B", 30, false) }, state, 0.3)).toBe(nil)
	end
)

test(
	"固定札の状態はクライアントごとで、倒れた後は状態を作り直して前の拠点を残さない",
	function()
		local one = LabelSentaku.newKoteiState()
		local two = LabelSentaku.newKoteiState()
		-- 1人目は峠のふもと、2人目は竹林の中にいる
		expect(chooseKotei({ koho("Fumoto", 20, true), koho("Chikurin", 400, false) }, one, 0)).toBe("Fumoto")
		expect(chooseKotei({ koho("Fumoto", 400, false), koho("Chikurin", 25, true) }, two, 0)).toBe("Chikurin")
		-- 2人目が竹林を出ても、1人目の固定札はそのまま
		chooseKotei({ koho("Fumoto", 400, false), koho("Chikurin", 300, false) }, two, 5)
		expect(chooseKotei({ koho("Fumoto", 20, true), koho("Chikurin", 400, false) }, one, 5)).toBe("Fumoto")
		-- 倒れたら（クライアントが状態を作り直す）、再出撃した先が範囲の外なら猶予を待たずに出さない
		one = LabelSentaku.newKoteiState()
		expect(chooseKotei({ koho("Fumoto", 300, false), koho("Chikurin", 400, false) }, one, 5.1)).toBe(nil)
	end
)

test(
	"固定札を出すかは、窓口で書いた Attribute が true か false ならそれに、無ければ Config.luau の KoteiFuda に従う",
	function()
		expect(LabelSentaku.koteiEnabled(nil)).toBe(Config.LabelSentaku.KoteiFuda)
		expect(LabelSentaku.koteiEnabled(true)).toBe(true)
		expect(LabelSentaku.koteiEnabled(false)).toBe(false)
		-- 真偽値でない値は無いものとみなす
		expect(LabelSentaku.koteiEnabled("false")).toBe(Config.LabelSentaku.KoteiFuda)
		local off = table.clone(PARAMS)
		off.KoteiFuda = false
		expect(LabelSentaku.koteiEnabled(nil, off)).toBe(false)
		expect(LabelSentaku.koteiEnabled(true, off)).toBe(true)
	end
)

test(
	"窓口の compact は、固定札を出し（Config.luau の KoteiFuda が false でも）、どの画面でも省スペース版の形にする",
	function()
		local off = table.clone(PARAMS)
		off.KoteiFuda = false
		expect(LabelSentaku.koteiEnabled(LabelSentaku.KOTEI_COMPACT_VALUE, off)).toBe(true)
		expect(LabelSentaku.koteiCompactForced(LabelSentaku.KOTEI_COMPACT_VALUE)).toBe(true)
		-- ほかの値では、形は画面で決まる（TouchLayout が選ぶ）
		for _, value in { nil, true, false, "true", "default" } do
			expect(LabelSentaku.koteiCompactForced(value)).toBe(false)
		end
	end
)

test(
	"固定札を出している間は、その拠点の名札を出さず、名札は固定札と合わせて合計3件まで",
	function()
		local function view(): { Candidate }
			return {
				kyoten("Naka", { distance = 20, inside = true, x = 640, y = 150 }),
				kyoten("A", { distance = 50, x = 200 }),
				kyoten("B", { distance = 60, x = 500, y = 500 }),
				candidate("Rakuseki", "R1", { distance = 70, x = 900 }),
			}
		end
		-- 固定札が無ければ、中にいる拠点を先に3件
		local without = LabelSentaku.chooseWithKotei(view(), WIDTH, HEIGHT, LabelSentaku.newState(), 0, nil, PARAMS)
		expect(keysOf(without)).toEqual({ "Kyoten/Naka", "Kyoten/A", "Kyoten/B" })
		-- 固定札に中にいる拠点を出すと、その名札を外し、残りは2件まで
		local state = LabelSentaku.newState()
		local with = LabelSentaku.chooseWithKotei(view(), WIDTH, HEIGHT, state, 0, "Kyoten/Naka", PARAMS)
		expect(keysOf(with)).toEqual({ "Kyoten/A", "Kyoten/B" })
		-- 出していたワールドの名札も、固定札に移したら猶予を待たずに消す
		local shown = LabelSentaku.newState()
		LabelSentaku.chooseWithKotei(view(), WIDTH, HEIGHT, shown, 0, nil, PARAMS)
		local moved = LabelSentaku.chooseWithKotei(view(), WIDTH, HEIGHT, shown, 0.1, "Kyoten/Naka", PARAMS)
		expect(keysOf(moved)).toEqual({ "Kyoten/A", "Kyoten/B" })
		-- 固定札を出さなくなったら、元の決まり（上限3件）に戻る。中にいなくなった拠点は近くのものとして出せる
		-- （出している A と B は近い順で先になる）
		local back = LabelSentaku.chooseWithKotei({
			kyoten("Naka", { distance = 60, x = 640, y = 150 }),
			kyoten("A", { distance = 50, x = 200 }),
			kyoten("B", { distance = 70, x = 500, y = 500 }),
		}, WIDTH, HEIGHT, state, 1, nil, PARAMS)
		expect(keysOf(back)).toEqual({ "Kyoten/A", "Kyoten/B", "Kyoten/Naka" })
		expect(reasonsOf(back)["Kyoten/Naka"]).toBe("Near")
		-- Config の値を渡さなければ Config.luau の LabelSentaku 節の上限から1件減らす
		local default = LabelSentaku.chooseWithKotei(view(), WIDTH, HEIGHT, LabelSentaku.newState(), 0, "Kyoten/Naka")
		expect(#default.selected).toBe(Config.LabelSentaku.MaxCount - 1)
	end
)

-- スマホの小さい画面（#119 の PM判断 2026-10-24 23:36）。クライアント（LabelSentakuController）と同じ順に、候補から出さない
-- 名札を除いて（sumahoKohoOf）から、固定札と合わせて選ぶ（chooseWithKotei）。kotei は固定札に出している拠点の名札の名前
local function chooseSumaho(
	candidates: { Candidate },
	state: LabelSentaku.State,
	now: number,
	kotei: string?,
	sumaho: boolean
): LabelSentaku.Result
	return LabelSentaku.chooseWithKotei(
		LabelSentaku.sumahoKohoOf(candidates, kotei ~= nil, sumaho),
		WIDTH,
		HEIGHT,
		state,
		now,
		kotei,
		PARAMS
	)
end

-- 拠点の外から見た戦場。カメラの向きの奥の遠い拠点（注目になる）、近くの拠点、今使える大火計地域、近くの落石地点。
-- inside なら、中にいる拠点 Naka を足す（固定札の候補にもなる）
local function senjo(inside: boolean): { Candidate }
	local view = {
		kyoten("Fumoto", { distance = 640, angle = 3, x = 600 }),
		kyoten("Monzen", { distance = 120, x = 200, y = 500 }),
		candidate(
			"Daikakei",
			"D2",
			{ distance = 60, usable = true, x = 1000, y = 200, width = LABEL_WIDTH, height = LABEL_HEIGHT }
		),
		candidate("Rakuseki", "R1", { distance = 150, x = 900, y = 550 }),
	}
	if inside then
		table.insert(view, kyoten("Naka", { distance = 10, inside = true, x = 640, y = 150 }))
	end
	return view
end

local function senjoKoho(inside: boolean): { LabelSentaku.KoteiKoho }
	local list = { koho("Fumoto", 640, false), koho("Monzen", 120, false) }
	table.insert(list, koho("Naka", if inside then 10 else 50, inside))
	return list
end

test(
	"スマホの小さい画面では、中にいない拠点と秘計の地点の名札と兵糧庫の札を出さず、中にいる拠点は固定札を出せないときだけ名札で出す",
	function()
		local shuruiList: { LabelSentaku.WorldFuda } = { "Kyoten", "Rakuseki", "Daikakei", "Hyoroko" }
		for _, shurui in shuruiList do
			for _, inside in { false, true } do
				for _, kotei in { false, true } do
					-- タブレットと PC（スマホの小さい画面でない）は、どの名札も今までどおり出してよい
					expect(LabelSentaku.sumahoDasu(shurui, inside, kotei, false)).toBe(true)
					expect(LabelSentaku.sumahoDasu(shurui, inside, kotei, true)).toBe(
						shurui == "Kyoten" and inside and not kotei
					)
				end
			end
		end
		-- スマホの小さい画面でなければ、候補の表をそのまま返す（選び方は今までと同じ）
		local view = senjo(true)
		expect(rawequal(LabelSentaku.sumahoKohoOf(view, false, false), view)).toBe(true)
		expect(rawequal(LabelSentaku.sumahoKohoOf(view, true, false), view)).toBe(true)
		-- スマホの小さい画面では、固定札を出せない間の中にいる拠点だけを残す
		local function keys(list: { Candidate }): { string }
			local result = {}
			for _, item in list do
				table.insert(result, item.key)
			end
			return result
		end
		expect(keys(LabelSentaku.sumahoKohoOf(view, false, true))).toEqual({ "Kyoten/Naka" })
		expect(keys(LabelSentaku.sumahoKohoOf(view, true, true))).toEqual({})
		expect(keys(LabelSentaku.sumahoKohoOf(senjo(false), false, true))).toEqual({})
	end
)

test(
	"スマホの小さい画面では、拠点の外で遠くの注目の拠点も近くの名札も出さず、入ると固定札1枚だけ、出ると消える。PC は今までどおり",
	function()
		local pc, pcKotei = LabelSentaku.newState(), LabelSentaku.newKoteiState()
		local sp, spKotei = LabelSentaku.newState(), LabelSentaku.newKoteiState()
		-- 1つの間隔で、固定札（chooseKotei）と名札を選ぶ。固定札を出せる画面とする
		local function step(now: number, inside: boolean): (LabelSentaku.Result, string?, LabelSentaku.Result, string?)
			local pcId = chooseKotei(senjoKoho(inside), pcKotei, now)
			local spId = chooseKotei(senjoKoho(inside), spKotei, now)
			local pcResult =
				chooseSumaho(senjo(inside), pc, now, if pcId then LabelSentaku.keyOf("Kyoten", pcId) else nil, false)
			local spResult =
				chooseSumaho(senjo(inside), sp, now, if spId then LabelSentaku.keyOf("Kyoten", spId) else nil, true)
			return pcResult, pcId, spResult, spId
		end

		-- 拠点の外。PC は向きを止めた後の遠い注目の拠点と、今使える大火計地域と近くの拠点を出す（今までどおり）。
		-- スマホは名札を1つも出さず、注目の拠点も選ばない
		step(0, false)
		local pcSoto, pcSotoKotei, spSoto, spSotoKotei = step(0.4, false)
		expect(keysOf(pcSoto)).toEqual({ "Kyoten/Fumoto", "Daikakei/D2", "Kyoten/Monzen" })
		expect(pcSoto.focus).toBe("Kyoten/Fumoto")
		expect(pcSotoKotei).toBe(nil)
		expect(keysOf(spSoto)).toEqual({})
		expect(spSoto.focus).toBe(nil)
		expect(spSotoKotei).toBe(nil)

		-- 拠点に入る。どちらも固定札に中の拠点を出す。PC は固定札と合わせて3件まで名札を出し、スマホは固定札だけ
		local pcNaka, pcNakaKotei, spNaka, spNakaKotei = step(0.5, true)
		expect(pcNakaKotei).toBe("Naka")
		expect(keysOf(pcNaka)).toEqual({ "Kyoten/Fumoto", "Daikakei/D2" })
		expect(spNakaKotei).toBe("Naka")
		expect(keysOf(spNaka)).toEqual({})
		local _, _, spStay = step(2, true)
		expect(keysOf(spStay)).toEqual({})

		-- 拠点を出る。固定札は範囲を出てから KoteiHoldTime 秒（0.5）だけ残して消え、スマホはその後も名札を出さない
		local _, _, spDeta, spDetaKotei = step(3, false)
		expect(spDetaKotei).toBe("Naka")
		expect(keysOf(spDeta)).toEqual({})
		expect(PARAMS.KoteiHoldTime < 1).toBe(true)
		local _, pcKieta, spKieta, spKietaKotei = step(4, false)
		expect(pcKieta).toBe(nil)
		expect(spKietaKotei).toBe(nil)
		expect(keysOf(spKieta)).toEqual({})

		-- 固定札を出せない間（置き場所の無い画面・固定札を止めている間）は、中にいる拠点の名札1枚だけを出す
		local fallback = chooseSumaho(senjo(true), LabelSentaku.newState(), 0, nil, true)
		expect(keysOf(fallback)).toEqual({ "Kyoten/Naka" })
		expect(reasonsOf(fallback)["Kyoten/Naka"]).toBe("Inside")
		expect(fallback.focus).toBe(nil)
	end
)

test(
	"戦闘中にスマホの小さい画面へ切り替えると、出していた名札は猶予を待たずに次の選び直しで消え、戻すと今までの決まりで出し直す",
	function()
		local state = LabelSentaku.newState()
		chooseSumaho(senjo(false), state, 0, nil, false)
		local before = chooseSumaho(senjo(false), state, 0.4, nil, false)
		expect(keysOf(before)).toEqual({ "Kyoten/Fumoto", "Daikakei/D2", "Kyoten/Monzen" })
		-- 窓口の SetSumaho の on。出す理由が無くなった名札を残す猶予（HoldTime）の中でも出さない
		local on = chooseSumaho(senjo(false), state, 0.5, nil, true)
		expect(keysOf(on)).toEqual({})
		expect(on.focus).toBe(nil)
		expect(state.shown).toEqual({})
		-- off に戻す。近くの名札はすぐ、遠い注目の拠点は向きを止めて FocusDelay 秒（0.3）たってから出る（初めて出すときと同じ）
		local off = chooseSumaho(senjo(false), state, 1, nil, false)
		expect(keysOf(off)).toEqual({ "Daikakei/D2", "Kyoten/Monzen", "Rakuseki/R1" })
		expect(off.focus).toBe(nil)
		expect(PARAMS.FocusDelay < 0.4).toBe(true)
		local settled = chooseSumaho(senjo(false), state, 1.4, nil, false)
		expect(keysOf(settled)).toEqual({ "Kyoten/Fumoto", "Daikakei/D2", "Kyoten/Monzen" })
	end
)

test(
	"拠点の名札は名前・所属の軍・耐久・孤立を出し、拠点 ID は確認用のときだけ添える",
	function()
		local fumoto: LabelSentaku.KyotenInfo = {
			id = "Fumoto",
			name = "峠のふもと",
			gun = "Tekigun",
			taikyu = 29.2,
			maxTaikyu = 30,
			koritsu = false,
		}
		local title, detail = LabelSentaku.kyotenText(fumoto, false)
		expect(title).toBe("峠のふもと")
		expect(detail).toBe("敵軍 耐久 30/30")
		expect(string.find(title .. detail, "Fumoto", 1, true)).toBe(nil)
		expect((LabelSentaku.kyotenText(fumoto, true))).toBe("峠のふもと Fumoto")
		local _, isolated = LabelSentaku.kyotenText({
			id = "Chikurin",
			name = "竹林",
			gun = "Mikatagun",
			taikyu = 12,
			maxTaikyu = 30,
			koritsu = true,
		}, false)
		expect(isolated).toBe("味方軍 耐久 12/30 孤立")
		-- 名前を省いた拠点は拠点 ID を出す（今のステージの拠点には全部名前がある。Haichi.spec）
		local noName: LabelSentaku.KyotenInfo =
			{ id = "Chuo", gun = "Tekigun", taikyu = 0, maxTaikyu = 30, koritsu = false }
		expect((LabelSentaku.kyotenText(noName, false))).toBe("Chuo")
		expect((LabelSentaku.kyotenText(noName, true))).toBe("Chuo")
	end
)

test("固定札の2行目の部分は、つなげると名札の2行目と同じ文になる", function()
	for _, info: LabelSentaku.KyotenInfo in
		{
			{
				id = "Fumoto",
				name = "峠のふもと",
				gun = "Tekigun",
				taikyu = 29.2,
				maxTaikyu = 30,
				koritsu = false,
			},
			{ id = "Chikurin", name = "竹林", gun = "Mikatagun", taikyu = 12, maxTaikyu = 30, koritsu = true },
			{
				id = "FumaHonjin",
				name = "風魔の本陣",
				gun = "Tekigun",
				taikyu = 0.4,
				maxTaikyu = 120,
				koritsu = false,
			},
		}
	do
		local parts = LabelSentaku.kyotenDetailParts(info)
		local joined = `{parts.gun} {parts.taikyuMidashi} {parts.taikyu}/{parts.maxTaikyu}`
		if parts.koritsu then
			joined ..= ` {parts.koritsuMoji}`
		end
		local _, detail = LabelSentaku.kyotenText(info, false)
		expect(joined).toBe(detail)
	end
	expect(LabelSentaku.kyotenDetailParts({
		id = "Fumoto",
		gun = "Tekigun",
		taikyu = 29.2,
		maxTaikyu = 30,
		koritsu = false,
	}).taikyu).toBe("30")
end)

test("固定札の耐久のゲージは2行目の数と同じ値で割合を数え、0〜1 に収める", function()
	expect(LabelSentaku.taikyuWariaiOf(30, 30)).toBe(1)
	-- 2行目は 29.2 を 30 と出すので、ゲージも満ちる
	expect(LabelSentaku.taikyuWariaiOf(29.2, 30)).toBe(1)
	expect(LabelSentaku.taikyuWariaiOf(60, 120)).toBe(0.5)
	expect(LabelSentaku.taikyuWariaiOf(0, 80)).toBe(0)
	expect(LabelSentaku.taikyuWariaiOf(-3, 80)).toBe(0)
	expect(LabelSentaku.taikyuWariaiOf(90, 80)).toBe(1)
	expect(LabelSentaku.taikyuWariaiOf(10, 0)).toBe(0)
end)

test("秘計の地点の名札は役割を出し、地点 ID は確認用のときだけ添える", function()
	expect({ LabelSentaku.chitenText("Rakuseki", "R3", false, false) }).toEqual({ "落石地点" })
	expect({ LabelSentaku.chitenText("Rakuseki", "R3", true, false) }).toEqual({
		"落石地点",
		"道を塞ぎ、敵の兵站を切る",
	})
	expect({ LabelSentaku.chitenText("Daikakei", "D1", true, false) }).toEqual({
		"大火計地域",
		"大火計で中の敵を焼ける",
	})
	expect((LabelSentaku.chitenText("Rakuseki", "R3", false, true))).toBe("落石地点 R3")
	expect((LabelSentaku.chitenText("Daikakei", "D1", false, true))).toBe("大火計地域 D1")
	for _, kind in LabelSentaku.chitenKinds do
		for _, id in { "R1", "R3", "R4", "D1" } do
			for _, explain in { false, true } do
				local title, detail = LabelSentaku.chitenText(kind, id, explain, false)
				expect(string.find(title .. (detail or ""), id, 1, true)).toBe(nil)
			end
		end
	end
end)

test(
	"秘計の地点の説明は、今その秘計を使える地点（持ち込んでまだ使っておらず、秘計の対象になる距離の内）だけに出す",
	function()
		local range = Config.Hikei.TargetRange.Rakuseki
		expect(LabelSentaku.holds("Rakuseki", { "Kishinka", "Rakuseki" }, {})).toBe(true)
		expect(LabelSentaku.holds("Rakuseki", { "Kishinka", "Rakuseki" }, { "Rakuseki" })).toBe(false)
		expect(LabelSentaku.holds("Daikakei", { "Rakuseki" }, {})).toBe(false)
		expect(LabelSentaku.holds("Kyoten", { "Rakuseki" }, {})).toBe(false)
		-- 今使えるのは、持ち込んでまだ使っておらず、対象になる距離の内にいるときだけ
		expect(LabelSentaku.usable("Rakuseki", range, true)).toBe(true)
		expect(LabelSentaku.usable("Rakuseki", range + 1, true)).toBe(false)
		expect(LabelSentaku.usable("Rakuseki", 0, false)).toBe(false)
		expect(LabelSentaku.usable("Daikakei", 0, true)).toBe(true)
		expect(LabelSentaku.usable("Kyoten", 0, true)).toBe(false)
		-- 名札の2行目は、LabelSentakuController と同じく usable で決める。持ち込んでいるだけ（遠い）・近いだけ（持ち込んでいない・
		-- 使った後）の地点は、役割の1行だけ（#182 の PM判断 10/21 06:57。説明は役割の名前と同じことなので出さない）
		local function detailOf(
			kind: LabelSentaku.Kind,
			distance: number,
			mochikomi: { string },
			used: { string }
		): string?
			local usable = LabelSentaku.usable(kind, distance, LabelSentaku.holds(kind, mochikomi, used))
			return select(2, LabelSentaku.chitenText(kind, "R3", usable, false))
		end
		expect(detailOf("Rakuseki", range, { "Rakuseki" }, {})).toBe("道を塞ぎ、敵の兵站を切る")
		expect(detailOf("Rakuseki", range + 100, { "Rakuseki" }, {})).toBe(nil)
		expect(detailOf("Rakuseki", range, {}, {})).toBe(nil)
		expect(detailOf("Rakuseki", 0, { "Rakuseki" }, { "Rakuseki" })).toBe(nil)
		expect(detailOf("Daikakei", 0, { "Daikakei" }, {})).toBe("大火計で中の敵を焼ける")
		expect(detailOf("Daikakei", 0, { "Rakuseki" }, {})).toBe(nil)
	end
)

test(
	"道の障壁の通れる範囲と重ならない（誰も入れない）大火計地域は、持ち込んで近くにいても今使える地点にせず、説明を出さない（#124 の暫定 C）",
	function()
		local range = Config.Hikei.TargetRange.Daikakei
		expect(LabelSentaku.usable("Daikakei", 0, true, false)).toBe(false)
		expect(LabelSentaku.usable("Daikakei", range, true, false)).toBe(false)
		expect(
			select(2, LabelSentaku.chitenText("Daikakei", "D2", LabelSentaku.usable("Daikakei", 0, true, false), false))
		).toBe(nil)
		-- 入れる地域（省いたとき・true）は今までと同じ
		expect(LabelSentaku.usable("Daikakei", 0, true, true)).toBe(true)
		expect(LabelSentaku.usable("Daikakei", range, true)).toBe(true)
		expect(LabelSentaku.usable("Daikakei", range + 1, true, true)).toBe(false)
		expect(LabelSentaku.usable("Daikakei", 0, false, true)).toBe(false)
		-- 今使える地点として優先しない（近くの名札としては出せる）
		local function reasonOf(hairu: boolean): { [string]: string }
			local usable = LabelSentaku.usable("Daikakei", 10, true, hairu)
			local view = { candidate("Daikakei", "D2", { distance = 10, usable = usable, x = 640, y = 300 }) }
			return reasonsOf(choose(view, LabelSentaku.newState(), 0))
		end
		expect(reasonOf(false)).toEqual({ ["Daikakei/D2"] = "Near" })
		expect(reasonOf(true)).toEqual({ ["Daikakei/D2"] = "Usable" })
	end
)

test(
	"秘計に使える地点か（tsukaeru）は、大火計地域は誰も入れない地域だけを、落石地点は岩が落ちている地点だけを見る",
	function()
		local nashi: { [string]: boolean } = {}
		-- 岩が落ちている落石地点（残す岩も同じ）は使えず、岩の無い落石地点は使える
		expect(LabelSentaku.tsukaeru("Rakuseki", "R1", nashi, { R1 = true })).toBe(false)
		expect(LabelSentaku.tsukaeru("Rakuseki", "R2", nashi, { R1 = true })).toBe(true)
		expect(LabelSentaku.tsukaeru("Rakuseki", "R1", nashi, nashi)).toBe(true)
		-- 誰も入れない大火計地域は使えず、ほかの地域は使える（#124 の暫定 C）
		expect(LabelSentaku.tsukaeru("Daikakei", "D2", { D2 = true }, nashi)).toBe(false)
		expect(LabelSentaku.tsukaeru("Daikakei", "D1", { D2 = true }, nashi)).toBe(true)
		-- 岩は大火計地域を、誰も入れない地域は落石地点を変えない（同じ ID でも）
		expect(LabelSentaku.tsukaeru("Daikakei", "X1", nashi, { X1 = true })).toBe(true)
		expect(LabelSentaku.tsukaeru("Rakuseki", "X1", { X1 = true }, nashi)).toBe(true)
		expect(LabelSentaku.tsukaeru("Kyoten", "R1", { R1 = true }, { R1 = true })).toBe(true)
	end
)

test(
	"岩が落ちている落石地点は、落石を持ち込んで近くにいても今使える地点にせず説明を出さず、岩が消えたら戻る。ほかの地点は変えない（#114）",
	function()
		local range = Config.Hikei.TargetRange.Rakuseki
		local nashi: { [string]: boolean } = {}
		local function usableOf(id: string, distance: number, held: boolean, iwa: { [string]: boolean }): boolean
			return LabelSentaku.usable("Rakuseki", distance, held, LabelSentaku.tsukaeru("Rakuseki", id, nashi, iwa))
		end
		expect(usableOf("R1", 0, true, { R1 = true })).toBe(false)
		expect(usableOf("R1", range, true, { R1 = true })).toBe(false)
		expect(select(2, LabelSentaku.chitenText("Rakuseki", "R1", usableOf("R1", 0, true, { R1 = true }), false))).toBe(
			nil
		)
		-- 岩が消えたら、今までどおり持ち込んでいて対象になる距離の内なら使える
		expect(usableOf("R1", range, true, nashi)).toBe(true)
		expect(select(2, LabelSentaku.chitenText("Rakuseki", "R1", usableOf("R1", 0, true, nashi), false)) ~= nil).toBe(
			true
		)
		expect(usableOf("R1", range + 1, true, nashi)).toBe(false)
		-- 落石を持たない人（持ち込んでいない・使った後）は、岩があっても無くても使えない（今までと同じ）
		expect(usableOf("R1", 0, false, { R1 = true })).toBe(false)
		expect(usableOf("R1", 0, false, nashi)).toBe(false)
		-- ほかの落石地点と大火計地域は、R1 の岩で変わらない
		expect(usableOf("R2", 0, true, { R1 = true })).toBe(true)
		expect(LabelSentaku.usable("Daikakei", 0, true, LabelSentaku.tsukaeru("Daikakei", "D1", nashi, { R1 = true }))).toBe(
			true
		)
		-- 今使える地点として優先しない（近くの名札としては出せる）。岩が落ちる前・落ちている間・消えた後を同じ状態で続けて選ぶ
		local state = LabelSentaku.newState()
		local function reasonsAt(now: number, iwa: { [string]: boolean }): { [string]: string }
			local view = {
				candidate("Rakuseki", "R1", { distance = 10, usable = usableOf("R1", 10, true, iwa), x = 400 }),
				candidate("Rakuseki", "R2", { distance = 40, usable = usableOf("R2", 40, true, iwa), x = 880 }),
			}
			return reasonsOf(choose(view, state, now))
		end
		expect(reasonsAt(0, nashi)).toEqual({ ["Rakuseki/R1"] = "Usable", ["Rakuseki/R2"] = "Usable" })
		expect(reasonsAt(1, { R1 = true })).toEqual({ ["Rakuseki/R1"] = "Near", ["Rakuseki/R2"] = "Usable" })
		expect(reasonsAt(2, nashi)).toEqual({ ["Rakuseki/R1"] = "Usable", ["Rakuseki/R2"] = "Usable" })
	end
)

test("カメラの向きと名札への向きの角度は水平だけで測る", function()
	expect(LabelSentaku.yawAngle(0, 0, 0, -1, 0, -100)).toBeNear(0)
	expect(LabelSentaku.yawAngle(0, 0, 0, -1, 100, 0)).toBeNear(90)
	expect(LabelSentaku.yawAngle(0, 0, 0, -1, 0, 100)).toBeNear(180)
	-- カメラが少し下を向いていても、水平の向きの長さに関係なく測る
	expect(LabelSentaku.yawAngle(10, 10, 0.3, -0.3, 110, -90)).toBeNear(0)
	-- 向きが決まらなければ注目にしない
	expect(LabelSentaku.yawAngle(0, 0, 0, 0, 0, -100)).toBe(180)
	expect(LabelSentaku.yawAngle(5, 5, 0, -1, 5, 5)).toBe(180)
end)

test("中にいる拠点は、拠点の範囲の向きに合わせて水平だけで判定する", function()
	-- 北向き（yaw 0）の 80 × 40 の範囲。X は東西、Z は南北の大きさ
	expect(LabelSentaku.insideKyoten(39, 0, 0, 0, 80, 40, 0)).toBe(true)
	expect(LabelSentaku.insideKyoten(0, 21, 0, 0, 80, 40, 0)).toBe(false)
	expect(LabelSentaku.insideKyoten(40, 20, 0, 0, 80, 40, 0)).toBe(true)
	-- 東向き（yaw 90）なら、X の大きさが南北、Z の大きさが東西に向く
	expect(LabelSentaku.insideKyoten(0, 39, 0, 0, 80, 40, 90)).toBe(true)
	expect(LabelSentaku.insideKyoten(21, 0, 0, 0, 80, 40, 90)).toBe(false)
	-- 中心から離れた拠点
	expect(LabelSentaku.insideKyoten(-280, -330, -300, -330, 80, 80, 0)).toBe(true)
	expect(LabelSentaku.insideKyoten(-200, -330, -300, -330, 80, 80, 0)).toBe(false)
end)

test("選んだ名札は「名前:理由」をカンマでつないで確認用に書く", function()
	expect(LabelSentaku.describe({
		selected = {
			{ key = "Kyoten/Fumoto", reason = "Focus" },
			{ key = "Rakuseki/R3", reason = "Near" },
		},
		focus = "Kyoten/Fumoto",
	})).toBe("Kyoten/Fumoto:Focus,Rakuseki/R3:Near")
	expect(LabelSentaku.describe({ selected = {}, focus = nil })).toBe("")
end)

test(
	"注目の拠点は、中にいる拠点、カメラの向きの先の拠点の順（スマホの小さい画面は中にいる拠点だけ）",
	function()
		local focus = LabelSentaku.keyOf("Kyoten", "Fumoto")
		expect(LabelSentaku.chumokuKyotenOf("Monzen", focus)).toEqual({ "Monzen", "Fumoto" })
		expect(LabelSentaku.chumokuKyotenOf("Monzen", nil)).toEqual({ "Monzen" })
		expect(LabelSentaku.chumokuKyotenOf(nil, focus)).toEqual({ "Fumoto" })
		expect(LabelSentaku.chumokuKyotenOf("Fumoto", focus)).toEqual({ "Fumoto" })
		expect(LabelSentaku.chumokuKyotenOf(nil, nil)).toEqual({})
		expect(LabelSentaku.chumokuKyotenOf(nil, "")).toEqual({})
		expect(LabelSentaku.chumokuKyotenOf(nil, LabelSentaku.keyOf("Rakuseki", "R1"))).toEqual({})
	end
)

-- 名札と固定札の枠の意匠（#182 の HUD 監査の 17、PM判断 10/21 11:50）。枠を作るクライアントの部品の書き方を読んで確かめる
local CONTROLLER = "src/client/Controllers/LabelSentakuController.luau"

local function readSource(path: string): string
	local source = testkit.readFile(path)
	if not source then
		error(`{path} を読めない`)
	end
	return source
end

-- LabelSentakuController.luau の「local 名前 = 数」の値
local function constantOf(source: string, name: string): number
	local value = tonumber(string.match(source, `\nlocal {name} = (%d+)\n`))
	if not value then
		error(`LabelSentakuController.luau に数の {name} が無い`)
	end
	return value
end

test(
	"名札と固定札の枠は HUD の共通の意匠（墨の地・薄い金属の縁）で作り、古い意匠（地の (20,20,20)・透明度 0.35・角の丸み 6・軍の色の 2 ピクセルの縁）を使わず、軍の色は左端の帯に塗る",
	function()
		local source = readSource(CONTROLLER)
		local isho = readSource("src/client/HudIsho.luau")
		-- 名札（BillboardGui の Panel）と固定札（KoteiFuda の Panel）の2つの枠を、一時の知らせと同じ枠で作る
		local _, count = string.gsub(source, "local panel = HudIsho%.shirase%(", "")
		expect(count).toBe(2)
		for _, line in
			{
				'local panel = HudIsho.shirase({ Name = "Panel", Size = UDim2.fromScale(1, 1) }, { stripe, title, detail })',
				"}, { stripe, scaler, title, fuda.Koritsu, fuda.Hyoroko, detail, gauge, suuji })",
				'Name = "Stripe",',
				"local stripe = newStripe(STRIPE_WIDTH)",
				"local stripe = newStripe(KOTEI_STRIPE_WIDTH)",
				-- 拠点の軍の色と、秘計の地点の旗の布と枠の色は、名札の文を書くときに帯へ塗る
				"label.stripe.BackgroundColor3 = color",
				"kotei.stripe.BackgroundColor3 = text.color",
				"local color = Colors.Gun[gun :: Gun.Gun]",
				"setContent(label, title, detail, width, height, item.color)",
			}
		do
			if not string.find(source, line, 1, true) then
				error(`LabelSentakuController.luau に「{line}」が無い`)
			end
		end
		-- 角の丸みと縁は自分で作らず（HudIsho.shirase の UICorner と HudIsho.fuchi の UIStroke）、古い地と透明度も残さない。
		-- 固定札の1行目の状態の札（孤立・兵糧庫。#182 の 10/22 の見本）は枠でなく小さい文字の札なので、自分で角の丸みと縁を
		-- 付ける。札の作り方（newJotaiFuda）を除いて探す
		local fudaStart = string.find(source, "local function newJotaiFuda", 1, true)
		local fudaEnd = if fudaStart then string.find(source, "\nend\n", fudaStart, true) else nil
		if not fudaStart or not fudaEnd then
			error("LabelSentakuController.luau に状態の札の作り方（newJotaiFuda）が無い")
		end
		local fudaSource = string.sub(source, fudaStart, fudaEnd)
		for _, line in { 'Ui.create("UICorner"', 'Ui.create("UIStroke"', "Thickness = KoteiFuda.FUCHI," } do
			if not string.find(fudaSource, line, 1, true) then
				error(`状態の札の作り方に「{line}」が無い`)
			end
		end
		local rest = string.sub(source, 1, fudaStart - 1) .. string.sub(source, fudaEnd)
		for _, old in
			{
				"Color3.fromRGB(20, 20, 20)",
				"0.35",
				"UICorner",
				'"UIStroke"',
				"STROKE_THICKNESS",
				"CORNER_RADIUS",
				"stroke.Color",
			}
		do
			if string.find(rest, old, 1, true) then
				error(`LabelSentakuController.luau に古い意匠の「{old}」が残る`)
			end
		end
		-- 一時の知らせの枠は、墨の地・透明度・角の丸み・薄い金属の縁を HudIsho.Shirase の値で作る（台詞と秘計の知らせと共有）
		for _, line in
			{
				"BackgroundColor3 = HudIsho.Color.Sumi,",
				"BackgroundTransparency = HudIsho.Shirase.Transparency,",
				'Ui.create("UICorner", { CornerRadius = UDim.new(0, HudIsho.Shirase.Corner) }),',
				"HudIsho.fuchi(HudIsho.Shirase.Fuchi),",
			}
		do
			if not string.find(isho, line, 1, true) then
				error(`HudIsho.luau の一時の知らせの枠に「{line}」が無い`)
			end
		end
		expect(string.match(isho, "HudIsho%.Shirase = {.-Corner = (%d+)")).toBe("4")
		expect(string.match(isho, "HudIsho%.Shirase = {.-Fuchi = (%d+)")).toBe("1")
	end
)

test(
	"名札と固定札の左端の帯は内側の左の余白を超えず、一番長い文も読める下限の大きさで行に収まって帯に重ならない",
	function()
		local source = readSource(CONTROLLER)
		local ui = readSource("src/client/Ui.luau")
		local small = tonumber(string.match(ui, "Ui%.TextSize = {.-Small = (%d+)")) :: number
		local body = tonumber(string.match(ui, "Ui%.TextSize = {.-Body = (%d+)")) :: number
		expect(small ~= nil and body ~= nil).toBe(true)
		local minText = Config.SmallScreen.MinTextSize
		local padding = constantOf(source, "PADDING")
		local stripe = constantOf(source, "STRIPE_WIDTH")
		local koteiStripe = constantOf(source, "KOTEI_STRIPE_WIDTH")

		-- 文の行は内側の余白から始まるので、帯の幅が余白以下なら行と帯は重ならない。固定札は形を変えても同じ帯にする
		-- （固定札の中の並べ方は KoteiFuda.luau。文の行と状態の札は内側の余白の内に置く。KoteiFuda.spec.luau）
		expect(stripe <= padding).toBe(true)
		expect(koteiStripe <= KoteiFuda.TSUJO.paddingX).toBe(true)
		expect(koteiStripe <= KoteiFuda.COMPACT.paddingX).toBe(true)
		expect(stripe >= 2 and koteiStripe >= 2).toBe(true)

		-- 拠点の名札の2行（全部のステージの拠点。所属は制圧で替わるので両軍、耐久は今の所属の桁の多い上限（両軍とも
		-- 通常拠点 80・本陣は敵軍 300 と味方軍 120。#134 の PM判断 10/22 15:36、#86 の PM判断 11/04 20:47）、孤立あり・なし、拠点 ID を添える確認用も）
		local titles: { string } = {}
		local details: { string } = {}
		for _, haichi in Haichi.definitions do
			for _, entry in haichi.kyoten do
				for _, gun in Gun.list do
					local maxTaikyu = Kyoten.new(entry.id, entry.honjin, gun, nil, haichi.stageId).taikyu
					for _, koritsu in { false, true } do
						for _, showId in { false, true } do
							local title, detail = LabelSentaku.kyotenText({
								id = entry.id,
								name = entry.name,
								gun = gun,
								taikyu = maxTaikyu,
								maxTaikyu = maxTaikyu,
								koritsu = koritsu,
							}, showId)
							table.insert(titles, title)
							table.insert(details, detail)
						end
					end
				end
			end
		end
		-- 一番長い2行目は、味方軍の本陣の「味方軍 耐久 120/120 孤立」（10/22 15:36 の前は 30/30 と 50/50 だった）
		expect(table.find(details, "味方軍 耐久 120/120 孤立") ~= nil).toBe(true)
		expect(table.find(details, "敵軍 耐久 300/300 孤立") ~= nil).toBe(true)
		expect(table.find(details, "味方軍 耐久 30/30 孤立")).toBe(nil)
		-- 秘計の地点の名札の2行（役割と、今使える地点の説明）
		local chitenTitles: { string } = {}
		local chitenDetails: { string } = {}
		for _, kind in LabelSentaku.chitenKinds do
			for _, id in { "R1", "R3", "R4", "D1" } do
				for _, showId in { false, true } do
					local title, detail = LabelSentaku.chitenText(kind, id, true, showId)
					table.insert(chitenTitles, title)
					table.insert(chitenDetails, detail :: string)
				end
			end
		end

		-- 文字の大きさを読める下限まで縮めて行の幅に収まれば（TextScaled）、文は行の中だけに出て帯に重ならない。
		-- 見積もりは BattleStatus.textWidth（全角を文字の大きさで数えるので、実際の幅より広く見積もる）
		local function fits(where: string, texts: { string }, width: number, rowPadding: number)
			local rowWidth = width - rowPadding * 2
			for _, text in texts do
				local estimate = BattleStatus.textWidth(text, minText)
				if estimate > rowWidth then
					error(
						`{where}の「{text}」が {minText} ピクセルで {estimate} と、行の幅 {rowWidth} を超える`
					)
				end
			end
		end
		local wide = constantOf(source, "WIDE_WIDTH")
		fits("拠点の名札", titles, wide, padding)
		fits("拠点の名札", details, wide, padding)
		fits("秘計の地点の名札", chitenTitles, constantOf(source, "SHORT_WIDTH"), padding)
		fits("秘計の地点の名札", chitenDetails, wide, padding)
		-- 固定札の名前・状態の札・2行目の収まりは、並べ方（KoteiFuda.luau）の検査（KoteiFuda.spec.luau）で確かめる
		expect(small >= minText and body >= small).toBe(true)
		expect(small).toBe(KoteiFuda.MOJI)
	end
)

test(
	"固定札は KoteiFuda の並べ方で、文の幅を TextService で測って置き、ゲージと数の欄は並べ方が出すときだけ見せる",
	function()
		local source = readSource(CONTROLLER)
		local ui = readSource("src/client/Ui.luau")
		local body = tonumber(string.match(ui, "Ui%.TextSize = {.-Body = (%d+)")) :: number
		-- 通常の形の1行目は文字の上限（Ui.TextSize.Body）が入る高さで、大きさは TouchLayout と同じ 200x50 のまま
		expect(KoteiFuda.TSUJO.titleMax).toBe(body)
		expect(KoteiFuda.TSUJO.titleHeight >= body).toBe(true)
		expect(KoteiFuda.TSUJO.width).toBe(200)
		expect(KoteiFuda.TSUJO.height).toBe(50)
		for _, line in
			{
				"return TextService:GetTextSize(text, size, Ui.Font.Bold, MEASURE_BOUNDS).X + MEASURE_YOYUU",
				"applyKumi(KoteiFuda.kumiOf(text.input, kotei.compact, measure))",
				"kotei.gauge.Visible = gauge ~= nil",
				"kotei.suuji.Visible = suuji ~= nil",
				"label.Visible = shown[kind] == true",
				"Size = UDim2.fromOffset(KoteiFuda.TSUJO.width, KoteiFuda.TSUJO.height),",
				'input = KoteiFuda.inputOf(title, parts, config:GetAttribute("NeverIsolated") == true),',
				-- 省スペース版は2行目の文に数も入れる（KoteiFuda.compactDetailOf と同じ並び）
				"local detail = if kotei.compact then KoteiFuda.compactBunOf(midashi, suuji) else midashi",
			}
		do
			if not string.find(source, line, 1, true) then
				error(`LabelSentakuController.luau に「{line}」が無い`)
			end
		end
		-- 固定札の文は大きさを並べ方で決めるので、TextScaled の行（textRow）で作らない。孤立は2行目に書かない
		if string.find(source, "local title, titleSize = textRow(", 1, true) then
			error("LabelSentakuController.luau の固定札が TextScaled の行で作られている")
		end
		if string.find(source, "HudIsho.Color.KoritsuMoji, parts.koritsuMoji", 1, true) then
			error("LabelSentakuController.luau の固定札の2行目に孤立が残る")
		end
	end
)

test(
	"スマホの小さい画面の出し分けは、クライアントが選び直しの間隔ごとに Ui.isSumaho を読み、兵糧庫の札はサーバーが置く名前で探す",
	function()
		local source = readSource(CONTROLLER)
		local hyoroko = readSource("src/server/Services/HyorokoService.luau")
		local hikei = readSource("src/server/Services/HikeiService.luau")
		-- 名札の候補は、固定札と合わせて選ぶ前にスマホの小さい画面の決まりで除く。判断は間隔ごとに読み直すので、
		-- 戦闘中に窓口の SetSumaho で切り替えても追う
		for _, line in
			{
				"LabelSentaku.sumahoKohoOf(candidates, shownKotei ~= nil, sumaho),",
				'local dasu = LabelSentaku.sumahoDasu("Hyoroko", false, false, sumaho)',
			}
		do
			if not string.find(source, line, 1, true) then
				error(`LabelSentakuController.luau に「{line}」が無い`)
			end
		end
		-- 兵糧庫の札は、倒れた間と戦闘の画面の外で名札を片付けて戻る前にも合わせる
		local updateStart = string.find(source, "local function update()", 1, true) :: number
		local readAt = string.find(source, "local sumaho = Ui.isSumaho()", updateStart, true)
		local syncAt = string.find(source, "syncHyorokoFuda(sumaho)", updateStart, true)
		local hideAt = string.find(source, "if not camera or not root or not isVisible() then", updateStart, true)
		expect(readAt ~= nil and syncAt ~= nil and hideAt ~= nil).toBe(true)
		expect((readAt :: number) < (syncAt :: number) and (syncAt :: number) < (hideAt :: number)).toBe(true)
		-- 札を探す名前は、HyorokoService が workspace.Hikei.Hyoroko の下に拠点 ID の Model で置く米俵の子の Label
		local function stringOf(name: string): string
			local value = string.match(source, `\nlocal {name} = "([^"]+)"\n`)
			if not value then
				error(`LabelSentakuController.luau に文字列の {name} が無い`)
			end
			return value
		end
		expect(stringOf("HIKEI_FOLDER")).toBe("Hikei")
		expect(stringOf("HYOROKO_FUDA")).toBe("Label")
		expect(string.match(hyoroko, '\nlocal HIKEI_ID = "([^"]+)"\n')).toBe(stringOf("HYOROKO_FOLDER"))
		for _, line in
			{
				"local folder = HikeiService.folderOf(HIKEI_ID)",
				"model.Name = kyotenId",
				`billboard.Name = "{stringOf("HYOROKO_FUDA")}"`,
				"billboard.Parent = model",
				"model.Parent = folder",
			}
		do
			if not string.find(hyoroko, line, 1, true) then
				error(`HyorokoService.luau に「{line}」が無い`)
			end
		end
		for _, line in
			{
				`local root = workspace:FindFirstChild("{stringOf("HIKEI_FOLDER")}")`,
				`created.Name = "{stringOf("HIKEI_FOLDER")}"`,
			}
		do
			if not string.find(hikei, line, 1, true) then
				error(`HikeiService.luau に「{line}」が無い`)
			end
		end
		-- クライアントが自分の画面で切った札を上書きしないよう、サーバーは作った後に札の Enabled を書かない
		if string.find(hyoroko, "%.Enabled%s*=") then
			error("HyorokoService.luau が兵糧庫の札の Enabled を書いている")
		end
	end
)

test(
	"今の言語が en なら、名札の文は英語で出る。拠点の名前が符号でも今の言語で解く（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local title, detail = LabelSentaku.kyotenText({
				id = "Chikurin",
				name = Moji.namaeFugo("Shiken.Nai.Chikurin", "竹林"),
				gun = "Mikatagun",
				taikyu = 12,
				maxTaikyu = 30,
				koritsu = true,
			}, false)
			expect(title).toBe("竹林")
			expect(detail).toBe("Allied Durability 12/30 Isolated")
			local role, setsumei = LabelSentaku.chitenText("Rakuseki", "R1", true, false)
			expect(role).toBe("Rockfall Point")
			expect(setsumei).toBe("Cuts enemy supply")
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
