--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")
local Shohai = require("./Shohai")
local StagePhase = require("./StagePhase")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local VICTORIES = { "TekigunShuryoGekiha", "TekigunHonjinSeiatsu", "Dasshutsu" } :: { RemoteSchema.ResultReason }
local DEFEATS =
	{ "MikatagunHonjinKanraku", "MikatagunShuryoGekiha", "SoloShibo", "GoeiShibo", "HeiryokuZero" } :: { RemoteSchema.ResultReason }

-- ソロの戦いで、戦闘のフェーズに出撃したメンバーの今の体が倒れたとき
local SOLO_TAORE: Shohai.Taore = { soloShibo = true, phase = "Battle", member = true, current = true }

local function taoreWith(changes: { [string]: any }): Shohai.Taore
	local taore: { [string]: any } = table.clone(SOLO_TAORE) :: any
	for key, value in changes do
		taore[key] = value
	end
	return taore :: any
end

test("敵軍の首領の撃破で勝つ", function()
	local condition = Shohai.shuryoGekihaOf("Tekigun")
	expect(condition).toBe("TekigunShuryoGekiha")
	expect(Shohai.judge({ condition })).toEqual({ victory = true, reason = "TekigunShuryoGekiha" })
end)

test("敵軍の本陣の制圧で勝つ", function()
	local condition = Shohai.honjinSeiatsuOf("Tekigun")
	expect(condition).toBe("TekigunHonjinSeiatsu")
	expect(Shohai.judge({ condition })).toEqual({ victory = true, reason = "TekigunHonjinSeiatsu" })
end)

test("味方軍の本陣の陥落で負ける", function()
	local condition = Shohai.honjinSeiatsuOf("Mikatagun")
	expect(condition).toBe("MikatagunHonjinKanraku")
	expect(Shohai.judge({ condition })).toEqual({ victory = false, reason = "MikatagunHonjinKanraku" })
end)

test("味方軍の首領の撃破で負ける", function()
	local condition = Shohai.shuryoGekihaOf("Mikatagun")
	expect(condition).toBe("MikatagunShuryoGekiha")
	expect(Shohai.judge({ condition })).toEqual({ victory = false, reason = "MikatagunShuryoGekiha" })
end)

test("兵力0の状態でプレイヤーが倒れると負ける", function()
	expect(Shohai.judge({ "HeiryokuZero" })).toEqual({ victory = false, reason = "HeiryokuZero" })
end)

test("時間切れで負ける", function()
	expect(Shohai.judge({ "TimeUp" })).toEqual({ victory = false, reason = "TimeUp" })
end)

test(
	"ソロの初回死亡敗北は、切り替えが入っていて1人で出撃した戦いだけに効く",
	function()
		expect(Shohai.isSoloShibo(true, 1)).toBe(true)
		-- 2人以上のパーティーは今までどおり兵力と再出撃（1人が倒れても全員の負けにはしない）
		for _, count in { 0, 2, 3, 4 } do
			expect(Shohai.isSoloShibo(true, count)).toBe(false)
		end
		expect(Shohai.isSoloShibo(false, 1)).toBe(false)
	end
)

test(
	"出撃前の画面のソロの初回死亡敗北の説明は、このまま出撃したら効くときだけ出し、出撃の帯の1行に収まる短さにする",
	function()
		expect(Shohai.soloShiboSetsumeiOf(true, 1)).toBe(Shohai.SOLO_SHIBO_SETSUMEI)
		for _, count in { 0, 2, 3, 4 } do
			expect(Shohai.soloShiboSetsumeiOf(true, count)).toBe(nil)
		end
		expect(Shohai.soloShiboSetsumeiOf(false, 1)).toBe(nil)
		-- 出すかの判断は、出撃したときの isSoloShibo と同じ
		for _, enabled in { true, false } do
			for count = 0, 4 do
				expect(Shohai.soloShiboSetsumeiOf(enabled, count) ~= nil).toBe(Shohai.isSoloShibo(enabled, count))
			end
		end
		-- 人数と「倒れたら敗北」を書き、再出撃の残り回数（兵力）と混ぜない
		local text = Shohai.SOLO_SHIBO_SETSUMEI
		expect(string.find(text, "1人", 1, true) ~= nil).toBe(true)
		expect(string.find(text, "倒れたら敗北", 1, true) ~= nil).toBe(true)
		expect(string.find(text, "兵力", 1, true)).toBe(nil)
		-- 出撃の帯のメンバーの欄は、小さい画面の出撃前の画面（幅 PanelMinWidth）で一番狭く、幅は出撃ボタンの分（168）を引いた
		-- 192 ピクセル。14 ピクセルの字（Ui.TextSize.Small）で1行に収める
		local width = Config.SmallScreen.PanelMinWidth - 168
		expect(BattleStatus.textWidth(text, 14) <= width).toBe(true)
	end
)

test("ソロの戦いで、戦闘のフェーズにプレイヤーが倒れたら、その場で負ける", function()
	local condition = Shohai.taoreOf(SOLO_TAORE)
	expect(condition).toBe("SoloShibo")
	expect(Shohai.judge({ condition :: RemoteSchema.ResultReason })).toEqual({ victory = false, reason = "SoloShibo" })
	expect(Shohai.isVictory("SoloShibo")).toBe(false)
end)

test("戦闘のフェーズの外で倒れても負けにしない", function()
	for _, phase in StagePhase.phases do
		local expected = if phase == "Battle" then "SoloShibo" else nil
		expect(Shohai.taoreOf(taoreWith({ phase = phase }))).toBe(expected)
	end
end)

test(
	"効いていない戦い（2人以上・切り替えを切った）、待機中の人、入れ替わった古い体が倒れても負けにしない",
	function()
		expect(Shohai.taoreOf(taoreWith({ soloShibo = false }))).toBe(nil)
		expect(Shohai.taoreOf(taoreWith({ member = false }))).toBe(nil)
		expect(Shohai.taoreOf(taoreWith({ current = false }))).toBe(nil)
	end
)

test("勝ちと負けが同時に起きたら、起きた順によらず負けを優先する", function()
	for _, victory in VICTORIES do
		for _, defeat in DEFEATS do
			expect(Shohai.judge({ victory, defeat })).toEqual({ victory = false, reason = defeat })
			expect(Shohai.judge({ defeat, victory })).toEqual({ victory = false, reason = defeat })
		end
	end
	-- 勝ちが2つそろっても、負けが1つあれば負け
	local conditions =
		{ "TekigunShuryoGekiha", "TekigunHonjinSeiatsu", "HeiryokuZero" } :: { RemoteSchema.ResultReason }
	expect(Shohai.judge(conditions)).toEqual({ victory = false, reason = "HeiryokuZero" })
end)

test("ソロで倒れたのと敵軍の首領の撃破が同時なら、起きた順によらず負ける", function()
	expect(Shohai.judge({ "TekigunShuryoGekiha", "SoloShibo" })).toEqual({ victory = false, reason = "SoloShibo" })
	expect(Shohai.judge({ "SoloShibo", "TekigunShuryoGekiha" })).toEqual({ victory = false, reason = "SoloShibo" })
	local both = { "TekigunHonjinSeiatsu", "TekigunShuryoGekiha", "SoloShibo" } :: { RemoteSchema.ResultReason }
	expect(Shohai.judge(both)).toEqual({ victory = false, reason = "SoloShibo" })
end)

test("勝ちどうしが同時なら、首領の撃破を理由にする", function()
	expect(Shohai.judge({ "TekigunHonjinSeiatsu", "TekigunShuryoGekiha" })).toEqual({
		victory = true,
		reason = "TekigunShuryoGekiha",
	})
end)

test(
	"負けどうしが同時なら、首領の撃破・本陣の陥落・ソロで倒れた・兵力0・時間切れの順で理由を選ぶ",
	function()
		local all = {
			"TimeUp",
			"HeiryokuZero",
			"SoloShibo",
			"MikatagunHonjinKanraku",
			"MikatagunShuryoGekiha",
		} :: { RemoteSchema.ResultReason }
		expect(Shohai.judge(all)).toEqual({ victory = false, reason = "MikatagunShuryoGekiha" })
		expect(Shohai.judge({ "TimeUp", "HeiryokuZero", "SoloShibo", "MikatagunHonjinKanraku" })).toEqual({
			victory = false,
			reason = "MikatagunHonjinKanraku",
		})
		expect(Shohai.judge({ "TimeUp", "HeiryokuZero", "SoloShibo" })).toEqual({
			victory = false,
			reason = "SoloShibo",
		})
		expect(Shohai.judge({ "TimeUp", "HeiryokuZero" })).toEqual({ victory = false, reason = "HeiryokuZero" })
		expect(Shohai.judge({ "TimeUp", "SoloShibo" })).toEqual({ victory = false, reason = "SoloShibo" })
	end
)

test("同じ条件が重なっても1つとして扱う", function()
	expect(Shohai.judge({ "TekigunShuryoGekiha", "TekigunShuryoGekiha" })).toEqual({
		victory = true,
		reason = "TekigunShuryoGekiha",
	})
end)

test("条件が無ければ勝敗を決めない", function()
	expect(Shohai.judge({})).toBe(nil)
end)

test("理由を選ぶ順は、勝敗の理由をすべて1回ずつ含む", function()
	local order = table.clone(Shohai.reasonOrder)
	local reasons = table.clone(RemoteSchema.resultReasons)
	table.sort(order)
	table.sort(reasons)
	expect(order).toEqual(reasons)
end)

test(
	"勝ちは敵軍の首領の撃破と敵軍の本陣の制圧と、段階の目標の脱出（#159）だけ",
	function()
		for _, reason in RemoteSchema.resultReasons do
			expect(Shohai.isVictory(reason)).toBe(table.find(VICTORIES, reason) ~= nil)
		end
	end
)

test(
	"窓口の Finish に渡せる理由は、勝利なら勝ちの理由だけ、敗北なら負けの理由だけ",
	function()
		expect(Shohai.reasonsOf(true)).toEqual(VICTORIES)
		expect(Shohai.reasonsOf(false)).toEqual({
			"MikatagunHonjinKanraku",
			"MikatagunShuryoGekiha",
			"SoloShibo",
			"GoeiShibo",
			"HeiryokuZero",
			"TimeUp",
		})
		expect(table.find(Shohai.reasonsOf(true), "TimeUp")).toBe(nil)
		expect(table.find(Shohai.reasonsOf(false), "TekigunShuryoGekiha")).toBe(nil)
	end
)

test(
	"守る人物が倒れたら負け。同じ再開の脱出の勝ちより優先し、段階の目標のあるステージの勝ちの絞り込みでも残る（#159）",
	function()
		expect(Shohai.isVictory("GoeiShibo")).toBe(false)
		expect(Shohai.judge({ "GoeiShibo" })).toEqual({ victory = false, reason = "GoeiShibo" })
		expect(Shohai.judge({ "Dasshutsu", "GoeiShibo" })).toEqual({ victory = false, reason = "GoeiShibo" })
		expect(Shohai.judge({ "GoeiShibo", "Dasshutsu" })).toEqual({ victory = false, reason = "GoeiShibo" })
		-- 同じ人が倒れた知らせが重なっても、理由は 1 つ
		expect(Shohai.judge({ "GoeiShibo", "GoeiShibo" })).toEqual({ victory = false, reason = "GoeiShibo" })
		-- ソロでプレイヤーも同時に倒れたら、プレイヤーの理由が先
		expect(Shohai.judge({ "GoeiShibo", "SoloShibo" })).toEqual({ victory = false, reason = "SoloShibo" })
		expect(Shohai.kachiNozoku({ "TekigunHonjinSeiatsu", "GoeiShibo", "Dasshutsu" }, "Dasshutsu")).toEqual({
			"GoeiShibo",
			"Dasshutsu",
		})
		expect(table.find(Shohai.reasonOrder, "GoeiShibo") ~= nil).toBe(true)
	end
)
