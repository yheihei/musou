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

test(
	"総兵力がある形は、どの画面でも総兵力・名前・残り時間・兵力差・士気のゲージを読める大きさで重ねずに出す",
	function()
		for _, screen in SCREENS do
			for _, s in
				{
					{ mikatagun = 99999, tekigun = 0 },
					{ mikatagun = 0, tekigun = 99999 },
					{ mikatagun = 1234, tekigun = 987 },
					{ mikatagun = 250000, tekigun = 7 },
				}
			do
				for _, sub in { BattleStatus.SOLO_SHIBO_TEXT, "再出撃 残り 10" } do
					local input = { scale = screen.scale, remaining = "40:00", sub = sub, soheiryoku = s }
					local haichi = BattleStatus.haichiOf(input)
					local label = `{screen.name} {s.mikatagun}/{s.tekigun}`
					checkHaichi(haichi, input, label)
					expect(haichi.soheiryoku).toBe(true)
					for _, name in
						{
							"remaining",
							"sa",
							"mikatagunKazu",
							"tekigunKazu",
							"mikatagunMei",
							"tekigunMei",
							"mikatagunGauge",
							"tekigunGauge",
						}
					do
						if not ((haichi :: any)[name] :: BattleStatus.Koumoku).visible then
							error(`{label}: {name} を出していない`)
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

test("PC の総兵力がある形は3段で、中央の下に再出撃の兵力かソロの文を出す", function()
	local haichi = BattleStatus.haichiOf({
		scale = 1,
		remaining = "12:34",
		sub = BattleStatus.SOLO_SHIBO_TEXT,
		soheiryoku = { mikatagun = 1200, tekigun = 950 },
	})
	expect(haichi.sub.visible).toBe(true)
	expect(haichi.mikatagunMei.text).toBe("味方軍")
	expect(haichi.tekigunMei.text).toBe("敵軍")
	expect(haichi.mikatagunShiki.text).toBe("士気")
	-- 総兵力（1段目）・兵力差（2段目）・中央の下の文（3段目）の順に上から並ぶ
	expect(haichi.remaining.y < haichi.sa.y).toBe(true)
	expect(haichi.sa.y < haichi.sub.y).toBe(true)
	-- 味方軍は左、敵軍は右
	expect(haichi.mikatagunKazu.x < haichi.remaining.x).toBe(true)
	expect(haichi.tekigunKazu.x > haichi.remaining.x).toBe(true)
end)

test(
	"狭い画面の総兵力がある形は、入らない3段目（中央の下の文）から省き、名前の札を短く書く",
	function()
		local haichi = BattleStatus.haichiOf({
			scale = TouchLayout.scaleOf(560, 240),
			remaining = "12:34",
			sub = BattleStatus.SOLO_SHIBO_TEXT,
			soheiryoku = { mikatagun = 99999, tekigun = 950 },
		})
		expect(haichi.sub.visible).toBe(false)
		expect(haichi.sa.visible).toBe(true)
		expect(haichi.mikatagunMei.text).toBe("味方")
		expect(haichi.tekigunMei.text).toBe("敵")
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
