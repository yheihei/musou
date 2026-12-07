--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")
local ResultMessage = require("./ResultMessage")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS: Config.BattleStatusSection = { TimeWarning = 300, TimeDanger = 60, ManMin = 100000, Ichidan = false }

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

test(
	"撃破数の枠は、ロビーと待機の間とパーティーの状態が届く前は出さない（#159）",
	function()
		expect(BattleStatus.gekihasuDasuOf("Lobby", false)).toBe(false)
		expect(BattleStatus.gekihasuDasuOf(nil, false)).toBe(false)
		for _, phase in RemoteSchema.phases do
			expect(BattleStatus.gekihasuDasuOf(phase, true)).toBe(false)
		end
	end
)

test(
	"撃破数の枠は、イベントシーン・戦闘・決着・リザルトの出撃メンバーには出す（#159）",
	function()
		for _, phase in { "EventScene", "Battle", "Ketchaku", "Result" } :: { RemoteSchema.Phase } do
			expect(BattleStatus.gekihasuDasuOf(phase, false)).toBe(true)
		end
	end
)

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
	expect(BattleStatus.heiryokuText(Config.PartySize.Heiryoku[1])).toBe(`兵力 {Config.PartySize.Heiryoku[1]}`)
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

test(
	"ソロの初回死亡敗北の出撃では兵力を出さず、代わりの文も上部に出さない（#182 の PM判断 10/21）",
	function()
		expect(BattleStatus.showsHeiryoku(true)).toBe(false)
		expect(BattleStatus.showsHeiryoku(false)).toBe(true)
		-- 死亡の条件の文は出撃前の画面（Shohai.soloShiboSetsumeiOf）に置き、上部の文の表から外した
		expect((BattleStatus :: any).SOLO_SHIBO_TEXT).toBe(nil)
	end
)

test("兵力0は危険として強調し、1 以上と兵力が無いときは強調しない", function()
	expect(BattleStatus.heiryokuEmphasis(0)).toBe("Danger")
	expect(BattleStatus.heiryokuEmphasis(-1)).toBe("Danger")
	expect(BattleStatus.heiryokuEmphasis(0.5)).toBe("Danger")
	expect(BattleStatus.heiryokuEmphasis(1)).toBe("None")
	expect(BattleStatus.heiryokuEmphasis(Config.PartySize.Heiryoku[1])).toBe("None")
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

local HudKankaku = require("./HudKankaku")

-- 帯の上下の余白の下限（総兵力がある形の2段の数字を大きくした分だけ、WakuTate より小さい）
local TATE_MIN = 2

-- 枠の中の並べ方の検査で使う、ほかの項目の名前
local KOUMOKU = {
	"remaining",
	"sub",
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

-- 総兵力がある形の検査で使う総兵力と中央の文（nil はソロの初回死亡敗北が効いている出撃で、中央の文を出さない。
-- 再出撃の兵力は PartySize 節の Heiryoku の人数ごとの回数。検査は前の上限の 25 まで見る）
local SOHEIRYOKU_CASES: { BattleStatus.Soheiryoku } = {
	{ mikatagun = 99999, tekigun = 0 },
	{ mikatagun = 0, tekigun = 99999 },
	{ mikatagun = 1234, tekigun = 987 },
	{ mikatagun = 250000, tekigun = 7 },
}
local SUB_CASES: { string | false } = { false, "再出撃 残り 25", "再出撃 残り -" }

-- SUB_CASES の1つを HaichiInput の sub にする（false はソロで nil）
local function subOf(value: string | false): string?
	return if value then value else nil
end

local function labelOf(value: string | false): string
	return if value then value else "ソロ"
end

local function visibleOf(haichi: BattleStatus.Haichi, name: string): boolean
	return ((haichi :: any)[name] :: BattleStatus.Koumoku).visible
end

local function itemOf(haichi: BattleStatus.Haichi, name: string): BattleStatus.Koumoku
	return (haichi :: any)[name] :: BattleStatus.Koumoku
end

test(
	"総兵力がある形は、どの画面でも残り時間・総兵力・名前・士気を読める大きさで重ねずに出し、2人以上の出撃では再出撃の兵力も出す",
	function()
		for _, screen in SCREENS do
			for _, s in SOHEIRYOKU_CASES do
				for _, value in SUB_CASES do
					local input = { scale = screen.scale, remaining = "40:00", sub = subOf(value), soheiryoku = s }
					local haichi = BattleStatus.haichiOf(input)
					local label = `{screen.name} {s.mikatagun}/{s.tekigun} {labelOf(value)}`
					checkHaichi(haichi, input, label)
					expect(haichi.soheiryoku).toBe(true)
					for _, name in
						{
							"remaining",
							"mikatagunKazu",
							"tekigunKazu",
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
					expect(haichi.sub.visible).toBe(value ~= false)
				end
			end
		end
	end
)

test(
	"上部に兵力差と死亡の条件の文を出さない（#182 の PM判断 10/21。帳簿の有無・人数・画面によらない）",
	function()
		local forms: { { soheiryoku: BattleStatus.Soheiryoku? } } =
			{ { soheiryoku = { mikatagun = 474, tekigun = 539 } }, { soheiryoku = nil } }
		local scales = { 0.25, 0.34 }
		for _, screen in SCREENS do
			table.insert(scales, screen.scale)
		end
		for _, scale in scales do
			for _, form in forms do
				for _, value in { false, "再出撃 残り 3", "兵力 3" } :: { string | false } do
					local input =
						{ scale = scale, remaining = "39:07", sub = subOf(value), soheiryoku = form.soheiryoku }
					local haichi = BattleStatus.haichiOf(input)
					-- 兵力差の項目そのものを並べ方から外した
					expect((haichi :: any).sa).toBe(nil)
					for _, name in KOUMOKU do
						if visibleOf(haichi, name) then
							local text = textOf(haichi, name, input) or ""
							for _, word in { "兵力差", "倒れたら", "敗北" } do
								if string.find(text, word, 1, true) then
									error(`倍率 {scale} {labelOf(value)}: {name} に「{word}」を出した`)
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
	"上部の戦況の表示は、兵力差と死亡の条件の文の部品を作らず、兵力差の数は確認用の Attribute に残す",
	function()
		-- 削除した常設文を表示の側で作り直さない（#182 の PM判断 10/21）
		local source = testkit.readFile("src/client/Controllers/BattleStatusController.luau") :: string
		expect(source ~= nil).toBe(true)
		for _, word in { "saText", "SOLO_SHIBO_TEXT", 'centerText("Sa"', 'centerText("SoloShibo"' } do
			if string.find(source, word, 1, true) then
				error(`BattleStatusController.luau に「{word}」がある`)
			end
		end
		expect(string.find(source, 'SetAttribute("Sa", BattleStatus.saOf(current))', 1, true) ~= nil).toBe(true)
	end
)

test(
	"PC の総兵力がある形は2段で、1段目に総兵力と残り時間、2段目に士気、2人以上の出撃では2段目の中央に再出撃の兵力を出す",
	function()
		for _, value in SUB_CASES do
			local haichi = BattleStatus.haichiOf({
				scale = 1,
				remaining = "12:34",
				sub = subOf(value),
				soheiryoku = { mikatagun = 1200, tekigun = 950 },
			})
			expect(haichi.mikatagunShiki.text).toBe("士気")
			-- 1段目に総兵力と残り時間、2段目に士気のゲージと名前（と中央の文）
			expect(haichi.mikatagunKazu.y).toBe(haichi.remaining.y)
			local row2 = haichi.remaining.y + haichi.remaining.height
			expect(haichi.mikatagunShiki.y >= row2).toBe(true)
			expect(haichi.mikatagunGauge.y >= row2).toBe(true)
			if value then
				expect(haichi.sub.visible).toBe(true)
				expect(haichi.sub.y).toBe(haichi.mikatagunShiki.y)
				-- 勝敗に直結する中央の文を、士気の名前より大きく出す
				expect(haichi.sub.textSize > haichi.mikatagunShiki.textSize).toBe(true)
			else
				expect(haichi.sub.visible).toBe(false)
			end
			-- 左右の実数の比べを主にするため、総兵力の数を残り時間より大きく出す
			expect(haichi.mikatagunKazu.textSize > haichi.remaining.textSize).toBe(true)
			-- 味方軍は左、敵軍は右
			expect(haichi.mikatagunKazu.x < haichi.remaining.x).toBe(true)
			expect(haichi.tekigunKazu.x > haichi.remaining.x).toBe(true)
		end
	end
)

test(
	"PC の総兵力が無い形は2段で、1段目に士気の太いゲージと残り時間、2段目に士気の名前、2人以上の出撃では中央に兵力を出す",
	function()
		for _, value in { false, "兵力 10" } :: { string | false } do
			local haichi = BattleStatus.haichiOf({ scale = 1, remaining = "39:56", sub = subOf(value) })
			expect(haichi.mikatagunGauge.y > haichi.remaining.y).toBe(true)
			expect(
				haichi.mikatagunGauge.y + haichi.mikatagunGauge.height <= haichi.remaining.y + haichi.remaining.height
			).toBe(true)
			expect(haichi.mikatagunShiki.y >= haichi.remaining.y + haichi.remaining.height).toBe(true)
			expect(haichi.mikatagunShiki.text).toBe("士気")
			expect(haichi.tekigunShiki.text).toBe("士気")
			expect(haichi.sub.visible).toBe(value ~= false)
			if value then
				expect(haichi.sub.y).toBe(haichi.mikatagunShiki.y)
			end
		end
	end
)

test("2段目の位置は、中央の文の有無（ソロか2人以上か）で変えない", function()
	for _, screen in SCREENS do
		for _, s in { { mikatagun = 1200, tekigun = 950 }, nil } :: { BattleStatus.Soheiryoku? } do
			local solo = BattleStatus.haichiOf({ scale = screen.scale, remaining = "12:34", soheiryoku = s })
			local tanin = BattleStatus.haichiOf({
				scale = screen.scale,
				remaining = "12:34",
				sub = if s then "再出撃 残り 25" else "兵力 25",
				soheiryoku = s,
			})
			expect(solo.remaining.y).toBe(tanin.remaining.y)
			expect(solo.mikatagunShiki.y).toBe(tanin.mikatagunShiki.y)
			expect(solo.mikatagunGauge.y).toBe(tanin.mikatagunGauge.y)
		end
	end
end)

test(
	"PC の枠の内側の余白と項目の間は、HUD の間隔の決まり（HudKankaku）にそろえる",
	function()
		local width, height = BattleStatus.PANEL_WIDTH, BattleStatus.PANEL_HEIGHT
		for _, s in
			{ { mikatagun = 1200, tekigun = 950 }, { mikatagun = 99999, tekigun = 99999 }, nil } :: { BattleStatus.Soheiryoku? }
		do
			for _, value in SUB_CASES do
				local input = { scale = 1, remaining = "39:56", sub = subOf(value), soheiryoku = s }
				local haichi = BattleStatus.haichiOf(input)
				local label = `{if s then s.mikatagun else "帳簿なし"} {labelOf(value)}`
				local top, bottom = math.huge, -math.huge
				for _, name in KOUMOKU do
					local item = itemOf(haichi, name)
					if item.visible then
						-- 左右は WakuYoko、上下は WakuTate 以上あける
						if
							item.x < HudKankaku.WakuYoko - 1e-6
							or item.x + item.width > width - HudKankaku.WakuYoko + 1e-6
						then
							error(`{label}: {name} が枠の左右の余白に入る`)
						end
						top = math.min(top, item.y)
						bottom = math.max(bottom, item.y + item.height)
					end
				end
				-- 帯の高さを増やさずに数字を大きくした分だけ上下の余白は小さい（本人の指定 2026-11-07。帯を下へ広げない）
				if top < TATE_MIN or bottom > height - TATE_MIN then
					error(`{label}: 上下の余白が {top} と {height - bottom}`)
				end
				-- 上下の余白は同じ（帯の真ん中に積む。端数の 1 ピクセルまで）
				expect(math.abs(top - (height - bottom)) <= 1).toBe(true)
				-- 段と段の間は Dan
				expect(haichi.mikatagunShiki.y - (haichi.remaining.y + haichi.remaining.height)).toBe(HudKankaku.Dan)
				-- 中央の列と両脇の間は Retsu
				if s then
					expect(haichi.remaining.x - (haichi.mikatagunKazu.x + haichi.mikatagunKazu.width)).toBeNear(
						HudKankaku.Retsu
					)
					expect(haichi.mikatagunGauge.x - (haichi.mikatagunShiki.x + haichi.mikatagunShiki.width)).toBeNear(
						HudKankaku.Kumi
					)
				else
					expect(haichi.remaining.x - (haichi.mikatagunGauge.x + haichi.mikatagunGauge.width)).toBeNear(
						HudKankaku.Retsu
					)
				end
			end
		end
	end
)

test("両脇の欄の中央の側の端と外側の端は、1段目と2段目でそろえる（PC）", function()
	for _, value in SUB_CASES do
		local sub = subOf(value)
		local ari = BattleStatus.haichiOf({
			scale = 1,
			remaining = "39:56",
			sub = sub,
			soheiryoku = { mikatagun = 474, tekigun = 539 },
		})
		-- 総兵力の数の右端と、士気のゲージの右端（中央の側）
		expect(ari.mikatagunKazu.x + ari.mikatagunKazu.width).toBeNear(ari.mikatagunGauge.x + ari.mikatagunGauge.width)
		expect(ari.tekigunKazu.x).toBeNear(ari.tekigunGauge.x)
		local nashi = BattleStatus.haichiOf({
			scale = 1,
			remaining = "39:56",
			sub = if sub then "兵力 10" else nil,
		})
		-- 士気の太いゲージと士気の名前は、外側の端と中央の側の端をそろえる
		expect(nashi.mikatagunShiki.x).toBeNear(nashi.mikatagunGauge.x)
		expect(nashi.mikatagunShiki.x + nashi.mikatagunShiki.width).toBeNear(
			nashi.mikatagunGauge.x + nashi.mikatagunGauge.width
		)
	end
end)

test("省くのは優先の低い項目から（①残り時間と中央の文 ②総兵力 ③士気）", function()
	local scales = { 0.25, 0.3, 0.34, 0.36 }
	for _, screen in SCREENS do
		table.insert(scales, screen.scale)
	end
	for _, scale in scales do
		for _, s in SOHEIRYOKU_CASES do
			for _, value in SUB_CASES do
				local haichi =
					BattleStatus.haichiOf({ scale = scale, remaining = "9:59", sub = subOf(value), soheiryoku = s })
				local label = `倍率 {scale} {s.mikatagun}/{s.tekigun} {labelOf(value)}`
				if not visibleOf(haichi, "remaining") then
					error(`{label}: 残り時間を省いた`)
				end
				if value and not visibleOf(haichi, "sub") then
					error(`{label}: 中央の文を省いた`)
				end
				local ranks = {
					{ "mikatagunKazu", "tekigunKazu" },
					{ "mikatagunGauge", "tekigunGauge" },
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
end)

test(
	"総兵力がある形の士気のゲージは「士気」の名前と一緒にだけ出し、総兵力と取り違えさせない",
	function()
		for _, scale in { 1, 0.4953, 0.4453, 0.375, 0.34, 0.3 } do
			for _, s in SOHEIRYOKU_CASES do
				for _, value in SUB_CASES do
					local haichi =
						BattleStatus.haichiOf({ scale = scale, remaining = "9:59", sub = subOf(value), soheiryoku = s })
					for _, side in { { "mikatagunGauge", "mikatagunShiki" }, { "tekigunGauge", "tekigunShiki" } } do
						local gauge = itemOf(haichi, side[1])
						local shiki = itemOf(haichi, side[2])
						expect(gauge.visible).toBe(shiki.visible)
						if shiki.visible then
							expect(shiki.text).toBe("士気")
							-- 名前の札とゲージは同じ段（2段目）に並べ、総兵力の段（1段目）に入れない
							expect(shiki.y >= haichi.mikatagunKazu.y + haichi.mikatagunKazu.height).toBe(true)
							expect(gauge.y > haichi.mikatagunKazu.y).toBe(true)
						end
					end
				end
			end
		end
	end
)

test("上部に「味方軍」「敵軍」の文字を出さない（本人の指定 2026-11-07。#182）", function()
	for _, screen in SCREENS do
		for _, input in { { soheiryoku = { mikatagun = 1200, tekigun = 950 } }, {} } :: { any } do
			for _, value in SUB_CASES do
				local haichi = BattleStatus.haichiOf({
					scale = screen.scale,
					remaining = "9:59",
					sub = subOf(value),
					soheiryoku = input.soheiryoku,
				})
				for _, name in KOUMOKU do
					local text = (itemOf(haichi, name) :: any).text
					if text and (string.find(text, "味方", 1, true) or string.find(text, "敵", 1, true)) then
						error(`{name} に「{text}」が出ている`)
					end
				end
			end
		end
	end
end)

test(
	"狭い画面の総兵力がある形は、残り時間・総兵力・士気を 12px 以上で残し、2人以上の出撃の再出撃の兵力を独立した段に残す",
	function()
		for _, screen in SCREENS do
			if screen.scale < 1 then
				for _, value in SUB_CASES do
					local input = {
						scale = screen.scale,
						remaining = "12:34",
						sub = subOf(value),
						soheiryoku = { mikatagun = 99999, tekigun = 950 },
					}
					local haichi = BattleStatus.haichiOf(input)
					local label = `{screen.name} {labelOf(value)}`
					checkHaichi(haichi, input, label)
					expect(haichi.sub.visible).toBe(value ~= false)
					if value then
						expect(haichi.sub.textSize * screen.scale >= Config.SmallScreen.MinTextSize - 1e-6).toBe(true)
						-- 中央の文は残り時間の下の段に、残り時間と同じ列で置く（総兵力の段に混ぜない）
						expect(haichi.sub.y >= haichi.remaining.y + haichi.remaining.height).toBe(true)
					end
				end
			end
		end
	end
)

test(
	"2段が入らないほど縮めても、残り時間と中央の文（ソロは残り時間だけ）は1段に並べて残し、ほかは出さない",
	function()
		-- 帳簿あり（試験値の札も求める）と帳簿なし
		local forms: { { soheiryoku: BattleStatus.Soheiryoku? } } =
			{ { soheiryoku = { mikatagun = 1200, tekigun = 950 } }, { soheiryoku = nil } }
		for _, scale in { 0.25, 0.3, 0.34 } do
			for _, form in forms do
				for _, value in { false, "再出撃 残り 25", "兵力 25" } :: { string | false } do
					local input = {
						scale = scale,
						remaining = "9:59",
						sub = subOf(value),
						soheiryoku = form.soheiryoku,
						shikenchi = true,
					}
					local haichi = BattleStatus.haichiOf(input)
					local label =
						`倍率 {scale} {if form.soheiryoku then "帳簿あり" else "帳簿なし"} {labelOf(value)}`
					checkHaichi(haichi, input, label)
					expect(haichi.soheiryoku).toBe(form.soheiryoku ~= nil)
					expect(haichi.remaining.visible).toBe(true)
					expect(haichi.sub.visible).toBe(value ~= false)
					if value then
						expect(haichi.sub.y).toBe(haichi.remaining.y)
					end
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
	"総兵力が無い形は、どの画面でも残り時間・士気のゲージと名前を出し、2人以上の出撃では兵力も出す。総兵力を出さない",
	function()
		for _, screen in SCREENS do
			for _, value in { false, "兵力 10", "兵力 -" } :: { string | false } do
				local input = { scale = screen.scale, remaining = "40:00", sub = subOf(value), soheiryoku = nil }
				local haichi = BattleStatus.haichiOf(input)
				local label = `{screen.name} {labelOf(value)}`
				checkHaichi(haichi, input, label)
				expect(haichi.soheiryoku).toBe(false)
				for _, name in { "remaining", "mikatagunGauge", "tekigunGauge", "mikatagunShiki", "tekigunShiki" } do
					if not visibleOf(haichi, name) then
						error(`{label}: {name} を出していない`)
					end
				end
				expect(haichi.sub.visible).toBe(value ~= false)
				for _, name in { "mikatagunKazu", "tekigunKazu" } do
					if visibleOf(haichi, name) then
						error(`{label}: 帳簿が無いのに {name} を出している`)
					end
				end
			end
		end
	end
)

test(
	"総兵力が無い形の士気の名前は「士気」（狭い画面でも軍の名前を足さない）",
	function()
		local pc = BattleStatus.haichiOf({ scale = 1, remaining = "9:59", sub = "兵力 10" })
		expect(pc.mikatagunShiki.text).toBe("士気")
		expect(pc.tekigunShiki.text).toBe("士気")
		-- 一番小さいスマホの2人以上の出撃は、中央の兵力の分だけ両脇が狭いが、名前は「士気」のまま
		local small = BattleStatus.haichiOf({
			scale = TouchLayout.scaleOf(560, 240),
			remaining = "9:59",
			sub = "兵力 25",
		})
		expect(small.mikatagunShiki.text).toBe("士気")
		expect(small.tekigunShiki.text).toBe("士気")
		-- どの画面でも、名前は「士気」（軍の名前を足さない）
		for _, screen in SCREENS do
			for _, value in { false, "兵力 25" } :: { string | false } do
				local haichi = BattleStatus.haichiOf({ scale = screen.scale, remaining = "9:59", sub = subOf(value) })
				expect(haichi.mikatagunShiki.text).toBe("士気")
				expect(haichi.tekigunShiki.text).toBe("士気")
			end
		end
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
	"総兵力の数は残り時間の列の近くに置く（「味方軍」「敵軍」の文字を挟まない）",
	function()
		for _, screen in SCREENS do
			for _, value in SUB_CASES do
				local h = BattleStatus.haichiOf({
					scale = screen.scale,
					remaining = "12:34",
					sub = if value then "再出撃 残り 3" else nil,
					soheiryoku = { mikatagun = 1200, tekigun = 950 },
				})
				-- 数は残り時間の列の近く（間は HudKankaku.Retsu）にある
				expect(h.remaining.x - (h.mikatagunKazu.x + h.mikatagunKazu.width)).toBeNear(HudKankaku.Retsu)
			end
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
			for _, value in SUB_CASES do
				local base = {
					scale = screen.scale,
					remaining = "9:59",
					sub = subOf(value),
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
				local label = `{screen.name} {labelOf(value)}`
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
					local a = itemOf(jitsu, name)
					local b = itemOf(shiken, name)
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
				local nashi = BattleStatus.haichiOf({
					scale = screen.scale,
					remaining = "9:59",
					sub = subOf(value),
					shikenchi = true,
				})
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
		local input = function(scale: number, shita: boolean?): BattleStatus.HaichiInput
			return {
				scale = scale,
				remaining = "9:59",
				sub = "再出撃 残り 25",
				soheiryoku = { mikatagun = 99999, tekigun = 99999 },
				shikenchi = true,
				shikenchiShita = shita,
			}
		end
		-- PC（縮めない）。間は固定札と同じ KoteiGap
		for _, size in { { 1280, 720 }, { 1920, 1080 }, { 996, 672 }, { 1280, 542 } } do
			local width, height = size[1], size[2]
			local screens = TouchLayout.pcScreensOf(width, height, 3)
			local fuda = onScreen(screens.BattleStatus, BattleStatus.haichiOf(input(1, true)).shikenchi)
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

-- 1段案（#182 の監査の 5 の比べる設定）の検査で使う倍率。PC と、タッチの配置で縮める狭い画面（スマホの横画面の 0.714・0.5 と
-- SCREENS）と、今の形では2段が入らないほど縮めた画面
local ICHIDAN_SCALES = { 1, 0.714, 0.5, 0.375, 0.34, 0.3, 0.25 }
for _, screen in SCREENS do
	table.insert(ICHIDAN_SCALES, screen.scale)
end

-- 1段案の士気の名前の書き方の組（BattleStatus.luau の SHIKI_NAME）と、ゲージを出す一番短い長さ（GAUGE_MIN）
local ICHIDAN_SHIKI = { { "士気", "士気" } }
local ICHIDAN_GAUGE_MIN = 24

-- 2つの並べ方が、項目・札・帯・形の印のどれも同じか。違えば違う項目の名前
local function haichiDiff(a: BattleStatus.Haichi, b: BattleStatus.Haichi): string?
	local names = table.clone(KOUMOKU)
	table.insert(names, "shikenchi")
	for _, name in names do
		local x, y = itemOf(a, name), itemOf(b, name)
		for _, key in { "x", "y", "width", "height", "textSize", "visible", "text" } do
			if (x :: any)[key] ~= (y :: any)[key] then
				return `{name} の {key}`
			end
		end
	end
	if a.soheiryoku ~= b.soheiryoku or a.ichidanAn ~= b.ichidanAn then
		return "形の印"
	end
	if a.obi.y ~= b.obi.y or a.obi.height ~= b.obi.height then
		return "帯"
	end
	return nil
end

test(
	"1段案は、帳簿の無い戦いのソロだけ、士気の名前と太いゲージと残り時間を1段に並べ、帯を枠より低くして上端にそろえる",
	function()
		for _, scale in ICHIDAN_SCALES do
			local input = { scale = scale, remaining = "39:56", ichidanAn = true }
			local haichi = BattleStatus.haichiOf(input)
			local label = `1段案 倍率 {scale}`
			-- 枠の中に収まり、重ならず、文字が読める下限を下回らず、文が幅に入る
			checkHaichi(haichi, input, label)
			expect(haichi.ichidanAn).toBe(true)
			expect(haichi.soheiryoku).toBe(false)
			-- 帯は枠の上端から、今の形（枠の高さ）より低く
			local obi = haichi.obi
			expect(obi.y).toBe(0)
			if obi.height >= BattleStatus.PANEL_HEIGHT then
				error(`{label}: 帯の高さが {obi.height} で低くならない`)
			end
			for _, name in { "remaining", "mikatagunGauge", "tekigunGauge", "mikatagunShiki", "tekigunShiki" } do
				if not visibleOf(haichi, name) then
					error(`{label}: {name} を出していない`)
				end
			end
			for _, name in { "sub", "mikatagunKazu", "tekigunKazu" } do
				if visibleOf(haichi, name) then
					error(`{label}: 帳簿の無いソロの1段案で {name} を出した`)
				end
			end
			local middle = haichi.remaining.y + haichi.remaining.height / 2
			local top, bottom = math.huge, -math.huge
			for _, name in KOUMOKU do
				local item = itemOf(haichi, name)
				if item.visible then
					-- 帯の中に収め、上下の真ん中を残り時間の段にそろえる（1段）
					if item.y < obi.y - 1e-6 or item.y + item.height > obi.y + obi.height + 1e-6 then
						error(`{label}: {name} が帯（高さ {obi.height}）の外に出る`)
					end
					expect(item.y + item.height / 2).toBeNear(middle)
					-- 左右は WakuYoko あける
					if
						item.x < HudKankaku.WakuYoko - 1e-6
						or item.x + item.width > BattleStatus.PANEL_WIDTH - HudKankaku.WakuYoko + 1e-6
					then
						error(`{label}: {name} が枠の左右の余白に入る`)
					end
					top = math.min(top, item.y)
					bottom = math.max(bottom, item.y + item.height)
				end
			end
			-- 帯の上下は WakuTate あける
			expect(top - obi.y).toBe(HudKankaku.WakuTate)
			expect(obi.y + obi.height - bottom).toBe(HudKankaku.WakuTate)
			-- 外側から名前の札・ゲージ・残り時間の順に、Kumi と Retsu をあけて並べる（右の欄は折り返し）
			expect(haichi.mikatagunShiki.x).toBe(HudKankaku.WakuYoko)
			expect(haichi.mikatagunShiki.x + haichi.mikatagunShiki.width + HudKankaku.Kumi).toBeNear(
				haichi.mikatagunGauge.x
			)
			expect(haichi.remaining.x - (haichi.mikatagunGauge.x + haichi.mikatagunGauge.width)).toBeNear(
				HudKankaku.Retsu
			)
			expect(haichi.tekigunGauge.x - (haichi.remaining.x + haichi.remaining.width)).toBeNear(HudKankaku.Retsu)
			expect(haichi.tekigunShiki.x + haichi.tekigunShiki.width).toBeNear(
				BattleStatus.PANEL_WIDTH - HudKankaku.WakuYoko
			)
			-- 士気のゲージは太いまま（今の形の1段目と同じ高さ）
			local current = BattleStatus.haichiOf({ scale = scale, remaining = "39:56" })
			if current.mikatagunGauge.visible then
				expect(haichi.mikatagunGauge.height).toBe(current.mikatagunGauge.height)
			end
			expect(haichi.mikatagunGauge.width >= ICHIDAN_GAUGE_MIN).toBe(true)
		end
	end
)

test(
	"1段案の士気の名前は、ゲージと並べて入る一番長い書き方（「味方軍の士気」→「味方の士気」→「士気」）にする",
	function()
		local pc = BattleStatus.haichiOf({ scale = 1, remaining = "9:59", ichidanAn = true })
		expect(pc.mikatagunShiki.text).toBe("士気")
		expect(pc.tekigunShiki.text).toBe("士気")
		local seen: { [string]: boolean } = {}
		for _, scale in ICHIDAN_SCALES do
			local haichi = BattleStatus.haichiOf({ scale = scale, remaining = "9:59", ichidanAn = true })
			local label = `1段案 倍率 {scale}`
			local mei = haichi.mikatagunShiki
			-- 名前の札とゲージに使える幅（左の余白から残り時間の列の手前まで）
			local room = haichi.remaining.x
				- HudKankaku.Retsu
				- HudKankaku.WakuYoko
				- HudKankaku.Kumi
				- ICHIDAN_GAUGE_MIN
			local chosen: number? = nil
			for index, kumi in ICHIDAN_SHIKI do
				local width = math.max(
					BattleStatus.textWidth(kumi[1], mei.textSize),
					BattleStatus.textWidth(kumi[2], mei.textSize)
				)
				if width <= room + 1e-6 then
					chosen = index
					break
				end
			end
			if chosen == nil then
				error(`{label}: どの書き方も入らない`)
			end
			local kumi = ICHIDAN_SHIKI[chosen :: number]
			expect(mei.text).toBe(kumi[1])
			expect(haichi.tekigunShiki.text).toBe(kumi[2])
			seen[kumi[1]] = true
		end
		-- 狭い画面ほど短い書き方になる（どの書き方も使う画面がある）
		for _, kumi in ICHIDAN_SHIKI do
			if not seen[kumi[1]] then
				error(`「{kumi[1]}」を選ぶ画面が無い`)
			end
		end
	end
)

test(
	"1段案は、帳簿の有る戦い（試験値を含む）と中央の文がある出撃では、設定が入っていても今の並べ方のまま",
	function()
		local scales = table.clone(ICHIDAN_SCALES)
		table.insert(scales, 0.2)
		local forms: { BattleStatus.Soheiryoku | false } = { false }
		for _, s in SOHEIRYOKU_CASES do
			table.insert(forms, s)
		end
		for _, scale in scales do
			for _, form in forms do
				for _, value in { false, "兵力 10", "兵力 -", "再出撃 残り 25" } :: { string | false } do
					local soheiryoku = if form then form else nil
					-- 帳簿の無いソロだけが1段案の対象
					if soheiryoku ~= nil or value then
						for _, shikenchi in { false, true } do
							local input = {
								scale = scale,
								remaining = "9:59",
								sub = subOf(value),
								soheiryoku = soheiryoku,
								shikenchi = shikenchi,
							}
							local before = BattleStatus.haichiOf(input)
							local on = table.clone(input) :: any
							on.ichidanAn = true
							local after = BattleStatus.haichiOf(on)
							local label =
								`倍率 {scale} {if soheiryoku then "帳簿あり" else "帳簿なし"} {labelOf(value)}`
							local diff = haichiDiff(before, after)
							if diff then
								error(`{label}: 1段案の設定で {diff} が変わった`)
							end
							expect(after.ichidanAn).toBe(false)
							expect(after.obi.height).toBe(BattleStatus.PANEL_HEIGHT)
						end
					end
				end
			end
		end
		expect(BattleStatus.usesIchidanAn(true, nil, nil)).toBe(true)
		expect(BattleStatus.usesIchidanAn(true, { mikatagun = 1, tekigun = 1 }, nil)).toBe(false)
		expect(BattleStatus.usesIchidanAn(true, nil, "兵力 3")).toBe(false)
		expect(BattleStatus.usesIchidanAn(false, nil, nil)).toBe(false)
		expect(BattleStatus.usesIchidanAn(nil, nil, nil)).toBe(false)
	end
)

test(
	"1段案の既定は切で、切っている間はどの形でも今の並べ方（帯は枠の高さ）のまま",
	function()
		expect(Config.BattleStatus.Ichidan).toBe(false)
		local scales = table.clone(ICHIDAN_SCALES)
		table.insert(scales, 0.2)
		for _, scale in scales do
			for _, s in { { mikatagun = 1200, tekigun = 950 }, nil } :: { BattleStatus.Soheiryoku? } do
				for _, value in { false, "兵力 10" } :: { string | false } do
					local input = { scale = scale, remaining = "39:56", sub = subOf(value), soheiryoku = s }
					local nashi = BattleStatus.haichiOf(input)
					local off = table.clone(input) :: any
					off.ichidanAn = false
					local label = `倍率 {scale} {if s then "帳簿あり" else "帳簿なし"} {labelOf(value)}`
					local diff = haichiDiff(nashi, BattleStatus.haichiOf(off))
					if diff then
						error(`{label}: 1段案を切った並べ方で {diff} が変わった`)
					end
					expect(nashi.ichidanAn).toBe(false)
					expect(nashi.obi.y).toBe(0)
					expect(nashi.obi.height).toBe(BattleStatus.PANEL_HEIGHT)
				end
			end
		end
		-- 帳簿の無いソロの今の形は2段（1段目に太いゲージと残り時間、2段目に士気の名前）のまま
		local solo = BattleStatus.haichiOf({ scale = 1, remaining = "39:56", ichidanAn = false })
		expect(solo.mikatagunShiki.y >= solo.remaining.y + solo.remaining.height).toBe(true)
		expect(solo.mikatagunShiki.text).toBe("士気")
	end
)

test(
	"上部の戦況の表示は、1段案の切り替えの Attribute を読み、帯を並べ方の範囲に描いて、Panel の Attribute の Ichidan に書く",
	function()
		local source = testkit.readFile("src/client/Controllers/BattleStatusController.luau") :: string
		for _, word in
			{
				"workspace:GetAttribute(BattleStatus.ICHIDAN_ATTRIBUTE) == true",
				"GetAttributeChangedSignal(BattleStatus.ICHIDAN_ATTRIBUTE):Connect(relayout)",
				'SetAttribute("Ichidan", haichi.ichidanAn)',
				"gui.obiLeft.Size = UDim2.new(0.5, 0, 0, obi.height)",
				"gui.obiRight.Size = UDim2.new(0.5, 0, 0, obi.height)",
				"gui.senShita.Position = UDim2.fromOffset(0, obi.y + obi.height - 1)",
				-- 枠の大きさは変えない
				"Size = UDim2.fromOffset(BattleStatus.PANEL_WIDTH, BattleStatus.PANEL_HEIGHT)",
			}
		do
			if not string.find(source, word, 1, true) then
				error(`BattleStatusController.luau に「{word}」が無い`)
			end
		end
		-- サーバーは起動したときと窓口で切り替えを書く
		local stage = testkit.readFile("src/server/Services/StageService.luau") :: string
		for _, word in
			{
				'"SetJokyoIchidan"',
				"workspace:SetAttribute(BattleStatus.ICHIDAN_ATTRIBUTE, ichidanEnabled())",
				"return Config.BattleStatus.Ichidan",
				"\tpublishIchidan()\n\tregisterDebugCommands()",
			}
		do
			if not string.find(stage, word, 1, true) then
				error(`StageService.luau に「{word}」が無い`)
			end
		end
	end
)

test(
	"今の言語が en なら、兵力・再出撃の残り・万の位の数・士気の名前は英語で出る（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			expect(BattleStatus.heiryokuText(7)).toBe("Respawns 7")
			expect(BattleStatus.heiryokuText(nil)).toBe("Respawns -")
			expect(BattleStatus.heiryokuLabelText(3, true)).toBe("Respawns Left 3")
			expect(BattleStatus.heiryokuLabelText(nil, true)).toBe("Respawns Left -")
			expect(BattleStatus.kazuText(123456, PARAMS)).toBe("120k")
			expect(BattleStatus.kazuText(9999, PARAMS)).toBe("9999")
			local haichi = BattleStatus.haichiOf({ scale = 1, remaining = "12:34", sub = nil, soheiryoku = nil })
			expect(haichi.mikatagunShiki.text).toBe("Morale")
			expect(haichi.tekigunShiki.text).toBe("Morale")
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
