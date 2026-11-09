--!strict
local Config = require("./Config")
local KaoGraphic = require("./KaoGraphic")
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
	"台本の終了のイベントシーンで語る決着には締め台詞を出さず、短い間だけ置く（#184）",
	function()
		for _, reason in
			{ "TekigunShuryoGekiha", "TekigunHonjinSeiatsu", "MikatagunHonjinKanraku", "MikatagunShuryoGekiha" }
		do
			local victory = reason == "TekigunShuryoGekiha" or reason == "TekigunHonjinSeiatsu"
			local plan = Ketchaku.planOf(iga1, victory, reason :: RemoteSchema.ResultReason)
			expect(plan.serifu).toBe(nil)
			expect(plan.speaker).toBe(nil)
			expect(plan.serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
		end
	end
)

test("敗北は原因ごとの表示で、敵軍の勝利を添える", function()
	local expected = {
		MikatagunHonjinKanraku = "本陣陥落！",
		MikatagunShuryoGekiha = "ハヤテ敗走！",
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
end)

test("味方の首領の撃破は死亡と断定せず、本陣の陥落と分ける", function()
	local gekiha = Ketchaku.planOf(iga1, false, "MikatagunShuryoGekiha").title
	expect(gekiha:find("戦死", 1, true)).toBe(nil)
	expect(gekiha == Ketchaku.planOf(iga1, false, "MikatagunHonjinKanraku").title).toBe(false)
	expect(Ketchaku.planOf(kari, false, "MikatagunShuryoGekiha").title).toBe("首領敗走！")
end)

test("締め台詞の無い首領は台詞を飛ばし、短い間だけ置く", function()
	local plan = Ketchaku.planOf(kari, true, "TekigunShuryoGekiha")
	expect(plan.serifu).toBe(nil)
	expect(plan.speaker).toBe(nil)
	expect(plan.serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
end)

-- 台本のシーンで語らない決着（アトザの締め台詞が残るもの）
local SHIME_NOKORI: { RemoteSchema.ResultReason } = { "SoloShibo", "HeiryokuZero", "TimeUp" }

test("シーンで語らない決着に、アトザの締め台詞と文がある", function()
	for _, reason in SHIME_NOKORI do
		local plan = Ketchaku.planOf(iga1, false, reason)
		expect(plan.serifu ~= nil).toBe(true)
		expect(Serifu.textOf(plan.serifu :: string) ~= nil).toBe(true)
	end
end)

test("秒数は PM の仮値の範囲（締め台詞 2〜4 秒、表示と余韻 4〜6 秒）", function()
	expect(Config.Ketchaku.SerifuSeconds >= 2 and Config.Ketchaku.SerifuSeconds <= 4).toBe(true)
	expect(Config.Ketchaku.YoinSeconds >= 4 and Config.Ketchaku.YoinSeconds <= 6).toBe(true)
	local plan = Ketchaku.planOf(iga1, false, "TimeUp")
	expect(Ketchaku.totalOf(plan)).toBe(Config.Ketchaku.SerifuSeconds + Config.Ketchaku.YoinSeconds)
end)

test("首領の撃破の決着の間は、倒れた首領の体を寿命の後も残す（#126）", function()
	expect(Ketchaku.shitaiWoNokosu("TekigunShuryoGekiha", true)).toBe(true)
	expect(Ketchaku.shitaiWoNokosu("MikatagunShuryoGekiha", true)).toBe(true)
	-- 寿命のままだと、決着からリザルトまでの途中で消える
	local plan = Ketchaku.planOf(iga1, true, "TekigunShuryoGekiha")
	expect(Config.Jittaikaken.CorpseLifetime < Ketchaku.totalOf(plan)).toBe(true)
end)

test("上忍の体と、首領の撃破でない決着の体は、寿命どおりに消す（#126）", function()
	expect(Ketchaku.shitaiWoNokosu("TekigunShuryoGekiha", false)).toBe(false)
	expect(Ketchaku.shitaiWoNokosu("MikatagunShuryoGekiha", false)).toBe(false)
	for _, reason in RemoteSchema.resultReasons do
		if not Ketchaku.shuryoGekiha[reason] then
			expect(Ketchaku.shitaiWoNokosu(reason, true)).toBe(false)
		end
	end
end)

test("決着の演出を抜けたら（理由なし）、残した首領の体も消す（#126）", function()
	expect(Ketchaku.shitaiWoNokosu(nil, true)).toBe(false)
	expect(Ketchaku.shitaiWoNokosu(nil, false)).toBe(false)
end)

test("アトザの締め台詞は、登録した顔の 1 枚につながる（#25）", function()
	for _, reason in SHIME_NOKORI do
		local plan = Ketchaku.planOf(iga1, false, reason)
		expect(plan.speaker).toBe("Atoza")
		expect(KaoGraphic.imageOf(plan.speaker :: string, plan.hyojo :: RemoteSchema.Hyojo)).toBe(
			"rbxassetid://87622696829494"
		)
	end
end)
