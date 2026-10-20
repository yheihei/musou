--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")
local ResultMessage = require("./ResultMessage")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Config.BattleStatusSection = { TimeWarning = 300, TimeDanger = 60, ManMin = 100000 }

test("戦況を出すのは戦闘のフェーズの出撃メンバーだけ", function()
	expect(BattleStatus.isVisible("Battle", false, false)).toBe(true)
	for _, phase in { "Lobby", "EventScene", "Result" } :: { RemoteSchema.Phase } do
		expect(BattleStatus.isVisible(phase, false, false)).toBe(false)
	end
	expect(BattleStatus.isVisible(nil, false, false)).toBe(false)
end)

test("待機中の人とパーティーにいない人には、どのフェーズでも出さない", function()
	for _, phase in RemoteSchema.phases do
		expect(BattleStatus.isVisible(phase, true, false)).toBe(false)
	end
end)

test("イベントシーンの再生中は出さない", function()
	expect(BattleStatus.isVisible("Battle", false, true)).toBe(false)
end)

test("残り時間は分:秒で書き、分の桁はそろえない", function()
	expect(BattleStatus.formatRemaining(2400)).toBe("40:00")
	expect(BattleStatus.formatRemaining(754)).toBe("12:34")
	expect(BattleStatus.formatRemaining(599)).toBe("9:59")
	expect(BattleStatus.formatRemaining(65)).toBe("1:05")
	expect(BattleStatus.formatRemaining(5)).toBe("0:05")
	expect(BattleStatus.formatRemaining(3725)).toBe("62:05")
end)

test("残り時間の書き方は、秒が整数ならリザルトの経過時間と同じ", function()
	for _, seconds in { 0, 5, 59, 60, 65, 599, 600, 754, 2400, 3725 } do
		expect(BattleStatus.formatRemaining(seconds)).toBe(ResultMessage.formatElapsed(seconds))
	end
end)

test("残り時間の秒の端数は切り上げ、0:00 は時間切れのときだけ", function()
	expect(BattleStatus.formatRemaining(2399.2)).toBe("40:00")
	expect(BattleStatus.formatRemaining(599.5)).toBe("10:00")
	expect(BattleStatus.formatRemaining(59.01)).toBe("1:00")
	expect(BattleStatus.formatRemaining(0.1)).toBe("0:01")
	expect(BattleStatus.formatRemaining(0)).toBe("0:00")
end)

test("過ぎた残り時間と数でない残り時間は 0:00、残り時間が無ければ --:--", function()
	expect(BattleStatus.formatRemaining(-3)).toBe("0:00")
	expect(BattleStatus.formatRemaining(-0.5)).toBe("0:00")
	expect(BattleStatus.formatRemaining(0 / 0)).toBe("0:00")
	expect(BattleStatus.formatRemaining(nil)).toBe("--:--")
	expect(BattleStatus.NO_REMAINING).toBe("--:--")
end)

test("残り時間は TimeWarning 秒以下で注意、TimeDanger 秒以下で危険", function()
	expect(BattleStatus.remainingEmphasis(2400, PARAMS)).toBe("None")
	expect(BattleStatus.remainingEmphasis(301, PARAMS)).toBe("None")
	expect(BattleStatus.remainingEmphasis(300, PARAMS)).toBe("Warning")
	expect(BattleStatus.remainingEmphasis(61, PARAMS)).toBe("Warning")
	expect(BattleStatus.remainingEmphasis(60, PARAMS)).toBe("Danger")
	expect(BattleStatus.remainingEmphasis(0, PARAMS)).toBe("Danger")
	expect(BattleStatus.remainingEmphasis(-1, PARAMS)).toBe("Danger")
end)

test(
	"残り時間の強調は画面に出す秒（切り上げ）で決め、文と色の変わり目をそろえる",
	function()
		-- 300.5 秒は 5:01 と出すので、まだ強調しない
		expect(BattleStatus.formatRemaining(300.5)).toBe("5:01")
		expect(BattleStatus.remainingEmphasis(300.5, PARAMS)).toBe("None")
		expect(BattleStatus.formatRemaining(299.5)).toBe("5:00")
		expect(BattleStatus.remainingEmphasis(299.5, PARAMS)).toBe("Warning")
		expect(BattleStatus.remainingEmphasis(60.5, PARAMS)).toBe("Warning")
		expect(BattleStatus.remainingEmphasis(59.5, PARAMS)).toBe("Danger")
	end
)

test("残り時間が無ければ強調しない", function()
	expect(BattleStatus.remainingEmphasis(nil, PARAMS)).toBe("None")
	expect(BattleStatus.remainingEmphasis(nil)).toBe("None")
end)

test("Config のしきい値は、注意が危険より長く、制限時間より短い", function()
	local p = Config.BattleStatus
	expect(p.TimeDanger > 0).toBe(true)
	expect(p.TimeWarning > p.TimeDanger).toBe(true)
	expect(p.TimeWarning < Config.Stage.TimeLimit).toBe(true)
	expect(BattleStatus.remainingEmphasis(Config.Stage.TimeLimit)).toBe("None")
	expect(BattleStatus.remainingEmphasis(p.TimeWarning)).toBe("Warning")
	expect(BattleStatus.remainingEmphasis(p.TimeDanger)).toBe("Danger")
end)

test("兵力は「兵力 7」と書く", function()
	expect(BattleStatus.heiryokuText(7)).toBe("兵力 7")
	expect(BattleStatus.heiryokuText(Config.Stage.Heiryoku)).toBe(`兵力 {Config.Stage.Heiryoku}`)
	expect(BattleStatus.heiryokuText(0)).toBe("兵力 0")
end)

test("兵力が無ければ数の代わりに - を出す", function()
	expect(BattleStatus.heiryokuText(nil)).toBe("兵力 -")
end)

test("兵力の端数は切り捨て、負の値と数でない値は 0 と書く", function()
	expect(BattleStatus.heiryokuText(2.7)).toBe("兵力 2")
	expect(BattleStatus.heiryokuText(-1)).toBe("兵力 0")
	expect(BattleStatus.heiryokuText(0 / 0)).toBe("兵力 0")
end)

test("ソロの初回死亡敗北の出撃では兵力を出さず、代わりの文を出す", function()
	expect(BattleStatus.showsHeiryoku(true)).toBe(false)
	expect(BattleStatus.showsHeiryoku(false)).toBe(true)
	expect(BattleStatus.SOLO_SHIBO_TEXT).toBe("倒れたら敗北")
end)

test("ソロの初回死亡敗北の文は兵力と混ぜず、中央の列に収まる短さにする", function()
	expect(string.find(BattleStatus.SOLO_SHIBO_TEXT, "兵力", 1, true)).toBe(nil)
	-- 中央の列は幅 120 ピクセルで、本文の 18 ピクセルの字なら 6 字まで
	local length = utf8.len(BattleStatus.SOLO_SHIBO_TEXT) :: number
	expect(length <= 6).toBe(true)
end)

test("兵力0は危険として強調し、1 以上と兵力が無いときは強調しない", function()
	expect(BattleStatus.heiryokuEmphasis(0)).toBe("Danger")
	expect(BattleStatus.heiryokuEmphasis(-1)).toBe("Danger")
	expect(BattleStatus.heiryokuEmphasis(0.5)).toBe("Danger")
	expect(BattleStatus.heiryokuEmphasis(1)).toBe("None")
	expect(BattleStatus.heiryokuEmphasis(Config.Stage.Heiryoku)).toBe("None")
	expect(BattleStatus.heiryokuEmphasis(nil)).toBe("None")
end)

test("士気のゲージは Min で空、Max で満タン、その間は割合で伸びる", function()
	local shiki = Config.Shiki
	expect(BattleStatus.shikiRatio(shiki.Min)).toBe(0)
	expect(BattleStatus.shikiRatio(shiki.Max)).toBe(1)
	expect(BattleStatus.shikiRatio(shiki.Initial)).toBeNear((shiki.Initial - shiki.Min) / (shiki.Max - shiki.Min))
	expect(BattleStatus.shikiRatio(70, { Min = 20, Max = 120 })).toBeNear(0.5)
	expect(BattleStatus.shikiRatio(45, { Min = 20, Max = 120 })).toBeNear(0.25)
end)

test("士気のゲージは範囲の外の値を 0 から 1 に収め、値が無ければ空", function()
	local range = { Min = 0, Max = 100 }
	expect(BattleStatus.shikiRatio(-10, range)).toBe(0)
	expect(BattleStatus.shikiRatio(150, range)).toBe(1)
	expect(BattleStatus.shikiRatio(0 / 0, range)).toBe(0)
	expect(BattleStatus.shikiRatio(nil, range)).toBe(0)
	expect(BattleStatus.shikiRatio(nil)).toBe(0)
end)

local Gundan = require("./Gundan")
local TouchLayout = require("./TouchLayout")

test("総兵力は帳簿の印と両軍の数がそろったときだけ読み、無ければ出さない", function()
	local s = BattleStatus.soheiryokuOf(true, 1200, 950)
	expect(s and s.mikatagun).toBe(1200)
	expect(s and s.tekigun).toBe(950)
	expect(BattleStatus.soheiryokuOf(nil, 1200, 950)).toBe(nil)
	expect(BattleStatus.soheiryokuOf(false, 1200, 950)).toBe(nil)
	expect(BattleStatus.soheiryokuOf(true, nil, 950)).toBe(nil)
	expect(BattleStatus.soheiryokuOf(true, 1200, "950")).toBe(nil)
end)

test("総兵力は端数を切り捨て、負の値と数でない値は 0 にする", function()
	local s = BattleStatus.soheiryokuOf(true, 10.9, -3)
	expect(s and s.mikatagun).toBe(10)
	expect(s and s.tekigun).toBe(0)
	local nan = BattleStatus.soheiryokuOf(true, 0 / 0, 5)
	expect(nan and nan.mikatagun).toBe(0)
end)

test("兵力差は味方軍 − 敵軍で、同じなら 0", function()
	expect(BattleStatus.saOf({ mikatagun = 1200, tekigun = 950 })).toBe(250)
	expect(BattleStatus.saOf({ mikatagun = 300, tekigun = 420 })).toBe(-120)
	expect(BattleStatus.saOf({ mikatagun = 77, tekigun = 77 })).toBe(0)
	expect(BattleStatus.saMukiOf(250)).toBe("Mikatagun")
	expect(BattleStatus.saMukiOf(-120)).toBe("Tekigun")
	expect(BattleStatus.saMukiOf(0)).toBe("None")
end)

test("兵力差の文は +N・-N・0 で、符号の書き方は Gundan.saText と同じ", function()
	expect(BattleStatus.saText(250)).toBe("兵力差 +250")
	expect(BattleStatus.saText(-120)).toBe("兵力差 -120")
	expect(BattleStatus.saText(0)).toBe("兵力差 0")
	for _, sa in { 0, 1, -1, 7, -7, 250, -250, 99999, -99999, 2.7, -2.7 } do
		expect(BattleStatus.saText(sa)).toBe(`兵力差 {Gundan.saText(sa)}`)
	end
	expect(BattleStatus.saText(0 / 0)).toBe("兵力差 0")
end)

test("兵力差の文に勝率や勝ち負けの言葉を入れない", function()
	for _, sa in { 300, -300, 0 } do
		local text = BattleStatus.saText(sa)
		for _, word in { "勝", "負", "%", "優勢", "劣勢" } do
			expect(string.find(text, word, 1, true)).toBe(nil)
		end
	end
end)

test("総兵力の数は ManMin 以上なら万の位で丸める", function()
	expect(BattleStatus.kazuText(0, PARAMS)).toBe("0")
	expect(BattleStatus.kazuText(99999, PARAMS)).toBe("99999")
	expect(BattleStatus.kazuText(100000, PARAMS)).toBe("10万")
	expect(BattleStatus.kazuText(123456, PARAMS)).toBe("12万")
	expect(BattleStatus.saText(-250000, PARAMS)).toBe("兵力差 -25万")
end)

test("総兵力を出している間は、再出撃の兵力を「兵力」と書かない", function()
	expect(BattleStatus.heiryokuLabelText(3, true)).toBe("再出撃 残り 3")
	expect(BattleStatus.heiryokuLabelText(nil, true)).toBe("再出撃 残り -")
	expect(string.find(BattleStatus.heiryokuLabelText(3, true), "兵力", 1, true)).toBe(nil)
	-- 帳簿の無い戦いでは今までどおり
	expect(BattleStatus.heiryokuLabelText(3, false)).toBe("兵力 3")
	expect(BattleStatus.heiryokuLabelText(nil, false)).toBe("兵力 -")
end)

-- 枠の中の並べ方の検査で使う、ほかの項目の名前
local KOUMOKU = {
	"remaining",
	"sa",
	"sub",
	"mikatagunMei",
	"tekigunMei",
	"mikatagunKazu",
	"tekigunKazu",
	"mikatagunGauge",
	"tekigunGauge",
	"mikatagunShiki",
	"tekigunShiki",
}

-- 確かめる画面。PC（縮めない）と、タッチの配置の小さいスマホの横画面
local SCREENS = {
	{ name = "PC", scale = 1 },
	{ name = "667x317", scale = TouchLayout.scaleOf(667, 317) },
	{ name = "560x285", scale = TouchLayout.scaleOf(560, 285) },
	{ name = "560x240", scale = TouchLayout.scaleOf(560, 240) },
}

-- 項目に出す文（文を選ぶ項目は選んだ文、ほかは入力から）
local function textOf(haichi: BattleStatus.Haichi, name: string, input: BattleStatus.HaichiInput): string?
	local item = (haichi :: any)[name] :: BattleStatus.Koumoku
	if item.text then
		return item.text
	end
	local s = input.soheiryoku
	if name == "remaining" then
		return input.remaining
	elseif name == "sub" then
		return input.sub
	elseif name == "sa" and s then
		return BattleStatus.saText(BattleStatus.saOf(s))
	elseif name == "mikatagunKazu" and s then
		return BattleStatus.kazuText(s.mikatagun)
	elseif name == "tekigunKazu" and s then
		return BattleStatus.kazuText(s.tekigun)
	end
	return nil
end

-- 出す項目が、枠の中に収まり、互いに重ならず、文字が読める下限を下回らず、文が幅に入るか
local function checkHaichi(haichi: BattleStatus.Haichi, input: BattleStatus.HaichiInput, label: string)
	local shown: { { name: string, item: BattleStatus.Koumoku } } = {}
	for _, name in KOUMOKU do
		local item = (haichi :: any)[name] :: BattleStatus.Koumoku
		if item.visible then
			table.insert(shown, { name = name, item = item })
			local inside = item.x >= 0
				and item.y >= 0
				and item.x + item.width <= BattleStatus.PANEL_WIDTH + 1e-6
				and item.y + item.height <= BattleStatus.PANEL_HEIGHT + 1e-6
			if not inside then
				error(`{label}: {name} が枠の外に出る`)
			end
			if item.textSize > 0 then
				if item.textSize * input.scale < Config.SmallScreen.MinTextSize - 1e-6 then
					error(`{label}: {name} の文字が {item.textSize * input.scale} ピクセル`)
				end
				local text = textOf(haichi, name, input)
				if text and BattleStatus.textWidth(text, item.textSize) > item.width + 1e-6 then
					error(`{label}: {name} の文「{text}」が幅 {item.width} に入らない`)
				end
				if item.height < item.textSize then
					error(`{label}: {name} の高さが文字より低い`)
				end
			end
		end
	end
	for i = 1, #shown do
		for j = i + 1, #shown do
			local a, b = shown[i].item, shown[j].item
			if TouchLayout.overlaps(a, b) then
				error(`{label}: {shown[i].name} と {shown[j].name} が重なる`)
			end
		end
	end
end

-- 総兵力がある形の検査で使う総兵力と中央の文（ソロの文、多人の再出撃の兵力。兵力は Stage 節の Heiryoku 10 の
-- 人数の倍率 2.5 倍の 25 まで）
local SOHEIRYOKU_CASES: { BattleStatus.Soheiryoku } = {
	{ mikatagun = 99999, tekigun = 0 },
	{ mikatagun = 0, tekigun = 99999 },
	{ mikatagun = 1234, tekigun = 987 },
	{ mikatagun = 250000, tekigun = 7 },
}
local SUB_CASES = { BattleStatus.SOLO_SHIBO_TEXT, "再出撃 残り 25", "再出撃 残り -" }

local function visibleOf(haichi: BattleStatus.Haichi, name: string): boolean
	return ((haichi :: any)[name] :: BattleStatus.Koumoku).visible
end

test(
	"総兵力がある形は、どの画面でも残り時間・中央の文・総兵力・名前・士気を読める大きさで重ねずに出す",
	function()
		for _, screen in SCREENS do
			for _, s in SOHEIRYOKU_CASES do
				for _, sub in SUB_CASES do
					local input = { scale = screen.scale, remaining = "40:00", sub = sub, soheiryoku = s }
					local haichi = BattleStatus.haichiOf(input)
					local label = `{screen.name} {s.mikatagun}/{s.tekigun} {sub}`
					checkHaichi(haichi, input, label)
					expect(haichi.soheiryoku).toBe(true)
					for _, name in
						{
							"remaining",
							"sub",
							"mikatagunKazu",
							"tekigunKazu",
							"mikatagunMei",
							"tekigunMei",
							"mikatagunGauge",
							"tekigunGauge",
							"mikatagunShiki",
							"tekigunShiki",
						}
					do
						if not visibleOf(haichi, name) then
							error(`{label}: {name} を出していない`)
						end
					end
				end
			end
		end
	end
)

test(
	"省くのは優先の低い項目から（①残り時間と中央の文 ②総兵力 ③士気 ④兵力差）",
	function()
		local scales = { 0.25, 0.3, 0.34, 0.36 }
		for _, screen in SCREENS do
			table.insert(scales, screen.scale)
		end
		for _, scale in scales do
			for _, s in SOHEIRYOKU_CASES do
				for _, sub in SUB_CASES do
					local haichi =
						BattleStatus.haichiOf({ scale = scale, remaining = "9:59", sub = sub, soheiryoku = s })
					local label = `倍率 {scale} {s.mikatagun}/{s.tekigun} {sub}`
					if not (visibleOf(haichi, "remaining") and visibleOf(haichi, "sub")) then
						error(`{label}: 残り時間か中央の文を省いた`)
					end
					local ranks = {
						{ "mikatagunKazu", "tekigunKazu" },
						{ "mikatagunGauge", "tekigunGauge" },
						{ "sa" },
					}
					for rank = 2, #ranks do
						for _, name in ranks[rank] do
							for _, higher in ranks[rank - 1] do
								if visibleOf(haichi, name) and not visibleOf(haichi, higher) then
									error(`{label}: {higher} を省いて {name} を出した`)
								end
							end
						end
					end
				end
			end
		end
	end
)

test(
	"総兵力がある形の士気のゲージは「士気」の名前と一緒にだけ出し、総兵力と取り違えさせない",
	function()
		for _, scale in { 1, 0.4953, 0.4453, 0.375, 0.34, 0.3 } do
			for _, s in SOHEIRYOKU_CASES do
				for _, sub in SUB_CASES do
					local haichi =
						BattleStatus.haichiOf({ scale = scale, remaining = "9:59", sub = sub, soheiryoku = s })
					for _, side in { { "mikatagunGauge", "mikatagunShiki" }, { "tekigunGauge", "tekigunShiki" } } do
						local gauge = (haichi :: any)[side[1]] :: BattleStatus.Koumoku
						local shiki = (haichi :: any)[side[2]] :: BattleStatus.Koumoku
						expect(gauge.visible).toBe(shiki.visible)
						if shiki.visible then
							expect(shiki.text).toBe("士気")
							-- 名前の札とゲージは同じ段（2段目）に並べ、総兵力の段（1段目）に入れない
							expect(shiki.y).toBe(haichi.sub.y)
							expect(gauge.y > haichi.mikatagunKazu.y).toBe(true)
						end
					end
				end
			end
		end
	end
)

test("総兵力の名前の札は、色だけに頼らず味方と敵を文字で書く", function()
	for _, screen in SCREENS do
		local haichi = BattleStatus.haichiOf({
			scale = screen.scale,
			remaining = "9:59",
			sub = BattleStatus.SOLO_SHIBO_TEXT,
			soheiryoku = { mikatagun = 99999, tekigun = 99999 },
		})
		expect(string.find(haichi.mikatagunMei.text or "", "味方", 1, true) ~= nil).toBe(true)
		expect(string.find(haichi.tekigunMei.text or "", "敵", 1, true) ~= nil).toBe(true)
	end
end)

test(
	"PC の総兵力がある形は3段で、2段目の中央にソロの文か再出撃の兵力、3段目に兵力差を出す",
	function()
		for _, sub in SUB_CASES do
			local haichi = BattleStatus.haichiOf({
				scale = 1,
				remaining = "12:34",
				sub = sub,
				soheiryoku = { mikatagun = 1200, tekigun = 950 },
			})
			expect(haichi.sub.visible).toBe(true)
			expect(haichi.sa.visible).toBe(true)
			expect(haichi.mikatagunMei.text).toBe("味方軍")
			expect(haichi.tekigunMei.text).toBe("敵軍")
			expect(haichi.mikatagunShiki.text).toBe("士気")
			-- 総兵力と残り時間（1段目）・中央の文と士気（2段目）・兵力差（3段目）の順に上から並ぶ
			expect(haichi.remaining.y < haichi.sub.y).toBe(true)
			expect(haichi.sub.y < haichi.sa.y).toBe(true)
			expect(haichi.mikatagunGauge.y > haichi.remaining.y).toBe(true)
			expect(haichi.mikatagunGauge.y < haichi.sa.y).toBe(true)
			-- 勝敗に直結する中央の文を、補助の兵力差より大きく出す
			expect(haichi.sub.textSize > haichi.sa.textSize).toBe(true)
			-- 味方軍は左、敵軍は右
			expect(haichi.mikatagunKazu.x < haichi.remaining.x).toBe(true)
			expect(haichi.tekigunKazu.x > haichi.remaining.x).toBe(true)
		end
	end
)

test(
	"狭い画面の総兵力がある形は、兵力差の段から省き、ソロの文と再出撃の兵力を独立した段に 12px 以上で残す",
	function()
		for _, screen in SCREENS do
			if screen.scale < 1 then
				for _, sub in SUB_CASES do
					local input = {
						scale = screen.scale,
						remaining = "12:34",
						sub = sub,
						soheiryoku = { mikatagun = 99999, tekigun = 950 },
					}
					local haichi = BattleStatus.haichiOf(input)
					local label = `{screen.name} {sub}`
					checkHaichi(haichi, input, label)
					expect(haichi.sa.visible).toBe(false)
					expect(haichi.sub.visible).toBe(true)
					expect(haichi.sub.textSize * screen.scale >= Config.SmallScreen.MinTextSize - 1e-6).toBe(true)
					-- 中央の文は残り時間の下の段に、残り時間と同じ列で置く（総兵力の段に混ぜない）
					expect(haichi.sub.y >= haichi.remaining.y + haichi.remaining.height).toBe(true)
				end
			end
		end
		local small = BattleStatus.haichiOf({
			scale = TouchLayout.scaleOf(560, 240),
			remaining = "12:34",
			sub = BattleStatus.SOLO_SHIBO_TEXT,
			soheiryoku = { mikatagun = 99999, tekigun = 950 },
		})
		expect(small.mikatagunMei.text).toBe("味方")
		expect(small.tekigunMei.text).toBe("敵")
	end
)

test(
	"2段が入らないほど縮めても、残り時間と中央の文は1段に並べて残し、ほかは出さない",
	function()
		-- 帳簿あり（試験値の札も求める）と帳簿なし
		local forms: { { soheiryoku: BattleStatus.Soheiryoku? } } =
			{ { soheiryoku = { mikatagun = 1200, tekigun = 950 } }, { soheiryoku = nil } }
		for _, scale in { 0.25, 0.3, 0.34 } do
			for _, form in forms do
				for _, sub in { BattleStatus.SOLO_SHIBO_TEXT, "再出撃 残り 25", "兵力 25" } do
					local input =
						{ scale = scale, remaining = "9:59", sub = sub, soheiryoku = form.soheiryoku, shikenchi = true }
					local haichi = BattleStatus.haichiOf(input)
					local label = `倍率 {scale} {if form.soheiryoku then "帳簿あり" else "帳簿なし"} {sub}`
					checkHaichi(haichi, input, label)
					expect(haichi.soheiryoku).toBe(form.soheiryoku ~= nil)
					expect(haichi.remaining.visible).toBe(true)
					expect(haichi.sub.visible).toBe(true)
					expect(haichi.sub.y).toBe(haichi.remaining.y)
					for _, name in KOUMOKU do
						if name ~= "remaining" and name ~= "sub" and visibleOf(haichi, name) then
							error(`{label}: 1段の画面で {name} を出した`)
						end
					end
					-- 総兵力を出さないので、試験値の札も出さない
					expect(haichi.shikenchi.visible).toBe(false)
				end
			end
		end
	end
)

test(
	"総兵力が無い形は、どの画面でも残り時間・中央の下の文・士気のゲージを出し、総兵力と兵力差を出さない",
	function()
		for _, screen in SCREENS do
			for _, sub in { BattleStatus.SOLO_SHIBO_TEXT, "兵力 10", "兵力 -" } do
				local input = { scale = screen.scale, remaining = "40:00", sub = sub, soheiryoku = nil }
				local haichi = BattleStatus.haichiOf(input)
				local label = `{screen.name} {sub}`
				checkHaichi(haichi, input, label)
				expect(haichi.soheiryoku).toBe(false)
				for _, name in
					{ "remaining", "sub", "mikatagunGauge", "tekigunGauge", "mikatagunShiki", "tekigunShiki" }
				do
					if not ((haichi :: any)[name] :: BattleStatus.Koumoku).visible then
						error(`{label}: {name} を出していない`)
					end
				end
				for _, name in { "sa", "mikatagunKazu", "tekigunKazu", "mikatagunMei", "tekigunMei" } do
					if ((haichi :: any)[name] :: BattleStatus.Koumoku).visible then
						error(`{label}: 帳簿が無いのに {name} を出している`)
					end
				end
			end
		end
	end
)

test(
	"総兵力が無い形の士気の名前は、PC では「味方軍の士気」、狭い画面では入る書き方にする",
	function()
		local pc = BattleStatus.haichiOf({ scale = 1, remaining = "9:59", sub = "兵力 10" })
		expect(pc.mikatagunShiki.text).toBe("味方軍の士気")
		expect(pc.tekigunShiki.text).toBe("敵軍の士気")
		local small = BattleStatus.haichiOf({
			scale = TouchLayout.scaleOf(560, 240),
			remaining = "9:59",
			sub = BattleStatus.SOLO_SHIBO_TEXT,
		})
		expect(small.mikatagunShiki.text).toBe("士気")
		expect(small.tekigunShiki.text).toBe("士気")
	end
)

test("残り時間が長くなっても、枠の外に出さない", function()
	for _, screen in SCREENS do
		local input = {
			scale = screen.scale,
			remaining = "120:00",
			sub = "兵力 10",
			soheiryoku = { mikatagun = 50, tekigun = 60 },
		}
		checkHaichi(BattleStatus.haichiOf(input), input, `{screen.name} 120:00`)
	end
end)

test("戦況の枠の大きさは TouchLayout の配置の計算と同じ", function()
	-- TouchLayout の BATTLE_STATUS_WIDTH・BATTLE_STATUS_HEIGHT（PC の部品の範囲）と合わせる
	local screens = TouchLayout.pcScreensOf(1280, 720, 0)
	expect(screens.BattleStatus.width).toBe(BattleStatus.PANEL_WIDTH)
	expect(screens.BattleStatus.height).toBe(BattleStatus.PANEL_HEIGHT)
end)

test(
	"総兵力の名前の札は数のすぐ外側に置き、「味方軍 1200」「950 敵軍」とひとまとまりに読ませる",
	function()
		for _, screen in SCREENS do
			local h = BattleStatus.haichiOf({
				scale = screen.scale,
				remaining = "12:34",
				sub = "再出撃 残り 3",
				soheiryoku = { mikatagun = 1200, tekigun = 950 },
			})
			-- 味方軍は名前の札の右に数、敵軍は数の右に名前の札。間は 6
			expect(h.mikatagunMei.x + h.mikatagunMei.width + 6).toBeNear(h.mikatagunKazu.x)
			expect(h.tekigunKazu.x + h.tekigunKazu.width + 6).toBeNear(h.tekigunMei.x)
			-- 数は残り時間の列の近くにある
			expect(h.remaining.x - (h.mikatagunKazu.x + h.mikatagunKazu.width)).toBeNear(10)
		end
	end
)

test(
	"総兵力の試験値は、帳簿が有効な戦闘では出さず、帳簿の無い戦いでだけ印を付けて出す",
	function()
		-- 帳簿の値だけ
		local s, shikenchi = BattleStatus.hyojiSoheiryokuOf(true, 480, 570, nil, nil)
		expect(s and s.mikatagun).toBe(480)
		expect(shikenchi).toBe(false)
		-- 帳簿が有効な戦闘では、試験値が残っていても帳簿の値を出す
		s, shikenchi = BattleStatus.hyojiSoheiryokuOf(true, 480, 570, 1200, 950)
		expect(s and s.tekigun).toBe(570)
		expect(shikenchi).toBe(false)
		-- 帳簿が有効でも数がそろっていなければ、試験値で埋めない
		s, shikenchi = BattleStatus.hyojiSoheiryokuOf(true, nil, 570, 1200, 950)
		expect(s).toBe(nil)
		expect(shikenchi).toBe(false)
		-- 帳簿の無い戦いの試験値
		s, shikenchi = BattleStatus.hyojiSoheiryokuOf(nil, nil, nil, 1200, 950)
		expect(s and s.mikatagun).toBe(1200)
		expect(s and s.tekigun).toBe(950)
		expect(shikenchi).toBe(true)
		-- 試験値も片方だけなら出さない
		s, shikenchi = BattleStatus.hyojiSoheiryokuOf(nil, nil, nil, 1200, nil)
		expect(s).toBe(nil)
		expect(shikenchi).toBe(false)
		s, shikenchi = BattleStatus.hyojiSoheiryokuOf(nil, nil, nil, nil, nil)
		expect(s).toBe(nil)
		expect(shikenchi).toBe(false)
	end
)

test("試験値の Attribute は帳簿の Attribute と別の名前にする", function()
	for _, gun in { "Mikatagun", "Tekigun" } do
		local name = (BattleStatus.SHIKENCHI_ATTRIBUTES :: any)[gun]
		expect(type(name)).toBe("string")
		expect(name ~= (BattleStatus.SOHEIRYOKU_ATTRIBUTES :: any)[gun]).toBe(true)
		expect(name ~= BattleStatus.GUNDAN_SHIKEN_ATTRIBUTE).toBe(true)
	end
end)

test(
	"試験値の札は、試験値の総兵力を出している間だけ、枠の右の外側に読める大きさで出し、枠の中の並べ方を変えない",
	function()
		for _, screen in SCREENS do
			for _, sub in SUB_CASES do
				local base = {
					scale = screen.scale,
					remaining = "9:59",
					sub = sub,
					soheiryoku = { mikatagun = 99999, tekigun = 950 },
				}
				local jitsu = BattleStatus.haichiOf(base)
				local shiken = BattleStatus.haichiOf({
					scale = base.scale,
					remaining = base.remaining,
					sub = base.sub,
					soheiryoku = base.soheiryoku,
					shikenchi = true,
				})
				local label = `{screen.name} {sub}`
				expect(jitsu.shikenchi.visible).toBe(false)
				local fuda = shiken.shikenchi
				expect(fuda.visible).toBe(true)
				expect(fuda.text).toBe(BattleStatus.SHIKENCHI_TEXT)
				expect(fuda.x >= BattleStatus.PANEL_WIDTH).toBe(true)
				expect(fuda.y).toBe(0)
				if fuda.textSize * screen.scale < Config.SmallScreen.MinTextSize - 1e-6 then
					error(`{label}: 試験値の札の文字が {fuda.textSize * screen.scale} ピクセル`)
				end
				if BattleStatus.textWidth(BattleStatus.SHIKENCHI_TEXT, fuda.textSize) > fuda.width then
					error(`{label}: 試験値の札の文が幅に入らない`)
				end
				for _, name in KOUMOKU do
					local a = (jitsu :: any)[name] :: BattleStatus.Koumoku
					local b = (shiken :: any)[name] :: BattleStatus.Koumoku
					if
						a.visible ~= b.visible
						or a.x ~= b.x
						or a.y ~= b.y
						or a.width ~= b.width
						or a.textSize ~= b.textSize
					then
						error(`{label}: 試験値で {name} の並べ方が変わった`)
					end
				end
				-- 帳簿の無い形（総兵力を出さない）では札も出さない
				local nashi =
					BattleStatus.haichiOf({ scale = screen.scale, remaining = "9:59", sub = sub, shikenchi = true })
				expect(nashi.shikenchi.visible).toBe(false)
			end
		end
	end
)

-- 枠の中の札の範囲を、画面の上の範囲（戦況の枠の左上が battle）に直す
local function onScreen(battle: TouchLayout.Rect, item: BattleStatus.Koumoku): TouchLayout.Rect
	return { x = battle.x + item.x, y = battle.y + item.y, width = item.width, height = item.height }
end

test(
	"試験値の札は、PC とタッチの配置のほかの戦闘の画面の部品（固定札・詳細・ボタン・サムスティック）と重ならない",
	function()
		local input = function(scale: number): BattleStatus.HaichiInput
			return {
				scale = scale,
				remaining = "9:59",
				sub = "再出撃 残り 25",
				soheiryoku = { mikatagun = 99999, tekigun = 99999 },
				shikenchi = true,
			}
		end
		-- PC（縮めない）。間は固定札と同じ KoteiGap
		for _, size in { { 1280, 720 }, { 1920, 1080 }, { 996, 672 }, { 1280, 542 } } do
			local width, height = size[1], size[2]
			local screens = TouchLayout.pcScreensOf(width, height, 3)
			local fuda = onScreen(screens.BattleStatus, BattleStatus.haichiOf(input(1)).shikenchi)
			local others: { [string]: TouchLayout.Rect } = {}
			for name, r in screens do
				if name ~= "BattleStatus" then
					others[name] = r
				end
			end
			others.KoteiFuda = TouchLayout.pcKoteiFudaOf(width, height, 3)
			others.ButaiShosai = TouchLayout.pcButaiShosaiOf(width, height, 3)
			expect(fuda.x + fuda.width <= width - Config.SmallScreen.Margin).toBe(true)
			for name, r in others do
				if TouchLayout.overlaps(fuda, r, Config.LabelSentaku.KoteiGap) then
					error(`PC {width}x{height}: 試験値の札が {name} と重なる`)
				end
			end
		end
		-- タッチの配置（設計の大きさ）。間はボタンと同じ Gap
		for _, size in { { 667, 317 }, { 560, 285 }, { 560, 240 }, { 667, 375 } } do
			local layout = TouchLayout.compute(size[1], size[2])
			local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
			local fuda = onScreen(screens.BattleStatus, BattleStatus.haichiOf(input(layout.scale)).shikenchi)
			local others: { [string]: TouchLayout.Rect } = {
				Attack = layout.attack,
				ChargeKogeki = layout.chargeKogeki,
				Guard = layout.guard,
				Ougi = layout.ougi,
				Serifu = layout.serifu,
				Jump = layout.jump,
				Thumbstick = TouchLayout.thumbstickOf(layout.width, layout.height),
			}
			for name, r in screens do
				if name ~= "BattleStatus" then
					others[name] = r
				end
			end
			for slot, r in layout.hikei do
				others[`Hikei{slot}`] = r
			end
			if layout.koteiFuda then
				others.KoteiFuda = layout.koteiFuda
			end
			if layout.butaiShosai then
				others.ButaiShosai = layout.butaiShosai
			end
			local label = `{size[1]}x{size[2]}`
			expect(fuda.x + fuda.width <= layout.width - Config.TouchControls.Margin).toBe(true)
			for name, r in others do
				if TouchLayout.overlaps(fuda, r, Config.TouchControls.Gap) then
					error(`{label}: 試験値の札が {name} と重なる`)
				end
			end
		end
	end
)
