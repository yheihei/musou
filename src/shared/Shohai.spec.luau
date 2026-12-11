--!strict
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

test("敵軍の本陣（配置）を味方軍が制圧すると勝つ", function()
	local condition = Shohai.honjinSeiatsuOf("Tekigun", "Tekigun")
	expect(condition).toBe("TekigunHonjinSeiatsu")
	expect(Shohai.judge({ condition :: RemoteSchema.ResultReason })).toEqual({
		victory = true,
		reason = "TekigunHonjinSeiatsu",
	})
end)

test("味方軍の本陣（配置）を取られると陥落で負ける", function()
	local condition = Shohai.honjinSeiatsuOf("Mikatagun", "Mikatagun")
	expect(condition).toBe("MikatagunHonjinKanraku")
	expect(Shohai.judge({ condition :: RemoteSchema.ResultReason })).toEqual({
		victory = false,
		reason = "MikatagunHonjinKanraku",
	})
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

test("条件が無ければ勝敗を決めない", function()
	expect(Shohai.judge({})).toBe(nil)
end)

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
