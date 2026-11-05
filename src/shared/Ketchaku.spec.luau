--!strict
local Config = require("./Config")
local Ketchaku = require("./Ketchaku")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local iga1 = Stages.get("Iga1") :: any
local kari = { clan = "Iga", tekigun = "Fuma", shuryo = { mikatagun = nil, tekigun = "ShikenShuryo" } } :: any

test("勝利は自軍の名前で、添え書きなし", function()
	local plan = Ketchaku.planOf(iga1, true, "TekigunShuryoGekiha")
	expect(plan.title).toBe("伊賀軍勝利！")
	expect(plan.sub).toBe(nil)
end)

test(
	"首領の撃破と本陣の制圧で別の締め台詞にする（生きている首領を死んだことにしない）",
	function()
		local gekiha = Ketchaku.planOf(iga1, true, "TekigunShuryoGekiha")
		local seiatsu = Ketchaku.planOf(iga1, true, "TekigunHonjinSeiatsu")
		expect(gekiha.speaker).toBe("Atoza")
		expect(seiatsu.speaker).toBe("Atoza")
		expect(gekiha.serifu).toBe("KetchakuAtozaGekiha")
		expect(seiatsu.serifu).toBe("KetchakuAtozaHaiso")
	end
)

test("敗北は原因ごとの表示で、敵軍の勝利を添える", function()
	local expected = {
		MikatagunHonjinKanraku = "本陣陥落！",
		MikatagunShuryoGekiha = "ハヤテ戦死！",
		HeiryokuZero = "兵力尽きる！",
		TimeUp = "時間切れ！",
	} :: { [RemoteSchema.ResultReason]: string }
	for reason, title in expected do
		local plan = Ketchaku.planOf(iga1, false, reason)
		expect(plan.title).toBe(title)
		expect(plan.sub).toBe("風魔軍勝利")
	end
end)

test("戦死はソロで倒れた本人の名前。分からなければ死亡と断定しない文", function()
	expect(Ketchaku.planOf(iga1, false, "SoloShibo", "Jin").title).toBe("刃戦死！")
	expect(Ketchaku.planOf(iga1, false, "SoloShibo").title).toBe("力尽きた！")
	expect(Ketchaku.planOf(kari, false, "MikatagunShuryoGekiha").title).toBe("首領戦死！")
end)

test("締め台詞の無い首領は台詞を飛ばし、短い間だけ置く", function()
	local plan = Ketchaku.planOf(kari, true, "TekigunShuryoGekiha")
	expect(plan.serifu).toBe(nil)
	expect(plan.speaker).toBe(nil)
	expect(plan.serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
end)

test("全部の理由に、アトザの締め台詞と文がある", function()
	for _, reason in RemoteSchema.resultReasons do
		local plan = Ketchaku.planOf(iga1, reason == "TekigunShuryoGekiha" or reason == "TekigunHonjinSeiatsu", reason)
		expect(plan.serifu ~= nil).toBe(true)
		expect(Serifu.textOf(plan.serifu :: string) ~= nil).toBe(true)
	end
end)

test("秒数は PM の仮値の範囲（締め台詞 2〜4 秒、表示と余韻 4〜6 秒）", function()
	expect(Config.Ketchaku.SerifuSeconds >= 2 and Config.Ketchaku.SerifuSeconds <= 4).toBe(true)
	expect(Config.Ketchaku.YoinSeconds >= 4 and Config.Ketchaku.YoinSeconds <= 6).toBe(true)
	local plan = Ketchaku.planOf(iga1, true, "TekigunHonjinSeiatsu")
	expect(Ketchaku.totalOf(plan)).toBe(Config.Ketchaku.SerifuSeconds + Config.Ketchaku.YoinSeconds)
end)
