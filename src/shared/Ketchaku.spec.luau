--!strict
local Config = require("./Config")
local DaiEnshutsu = require("./DaiEnshutsu")
local Moji = require("./Moji")
local Ketchaku = require("./Ketchaku")
local RemoteSchema = require("./RemoteSchema")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local iga1 = Stages.get("Iga1") :: any
local kari = { clan = "Iga", tekigun = "Fuma", shuryo = { mikatagun = nil, tekigun = "ShikenShuryo" } } :: any

local function idsOf(junjo: { Ketchaku.Dekigoto }): { string }
	local ids = {}
	for _, dekigoto in junjo do
		table.insert(ids, if dekigoto.nani == "Kaiwa" then dekigoto.id :: string else dekigoto.nani)
	end
	return ids
end

test("勝利の会話の無いステージと敗北は、今までどおり会話を流さない", function()
	local test_ = Stages.get("Test") :: any
	local kachi = Ketchaku.planOf(test_, true, "TekigunShuryoGekiha", nil, { sortied = { Jin = true }, taijo = {} })
	expect(kachi.kaiwa).toBe(nil)
	expect(Ketchaku.planOf(kari, true, "TekigunShuryoGekiha").kaiwa).toBe(nil)
	for _, reason in Shohai.reasonsOf(false) do
		expect(Ketchaku.planOf(iga1, false, reason).kaiwa).toBe(nil)
	end
	local make = Ketchaku.planOf(iga1, false, "TimeUp")
	expect(idsOf(Ketchaku.junjoOf(make))).toEqual({ "Serifu", "Obi", "Result" })
end)

test("戦死はソロで倒れた本人の名前。分からなければ死亡と断定しない文", function()
	expect(Moji.tokuMoshi(Ketchaku.planOf(iga1, false, "SoloShibo", "Jin").title)).toBe("刃戦死！")
	expect(Moji.tokuMoshi(Ketchaku.planOf(iga1, false, "SoloShibo").title)).toBe("力尽きた！")
end)

test(
	"締め台詞の無い首領は台詞を飛ばし、短い間だけ置く。倒した勝ちは最後の一撃の演出が消えるまで置く",
	function()
		local plan = Ketchaku.planOf(kari, true, "TekigunShuryoGekiha")
		expect(plan.serifu).toBe(nil)
		expect(plan.speaker).toBe(nil)
		expect(plan.serifuSeconds >= DaiEnshutsu.jikanOf("Uchitori")).toBe(true)
		expect(Ketchaku.planOf(kari, true, "TekigunHonjinSeiatsu").serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
	end
)

test(
	"首領を倒した勝ちだけ最初の台詞を遅らせ、遅らせた分だけ勝敗の表示も遅らせる（#635）",
	function()
		-- 最後の行を送ってから勝敗の表示までの間は、締め台詞が 1 本の時と同じ
		local ma = Config.Ketchaku.SerifuSeconds - Config.Ketchaku.SerifuDelay
		local taoshita = Ketchaku.planOf(Stages.get("Iga3") :: any, true, "TekigunShuryoGekiha")
		local narabi = Ketchaku.narabiOf(taoshita)
		expect(narabi[1].at).toBe(Config.UchitoriEnshutsu.ShuryoSerifuDelay)
		expect(taoshita.serifuSeconds - (narabi[#narabi].at :: number)).toBeNear(ma, 1e-6)
		local dasshutsu = Ketchaku.planOf(Stages.get("Iga2Shin") :: any, true, "Dasshutsu")
		narabi = Ketchaku.narabiOf(dasshutsu)
		expect(narabi[1].at).toBe(Config.Ketchaku.SerifuDelay)
		expect(dasshutsu.serifuSeconds - (narabi[#narabi].at :: number)).toBeNear(ma, 1e-6)
	end
)

test("締めの台詞も全員で飛ばせ、飛ばしても勝敗の表示と余韻は残す（#635）", function()
	local plan = Ketchaku.planOf(iga1, false, "TimeUp")
	expect(Ketchaku.tobaseruKa(plan)).toBe(true)
	local tobashi = Ketchaku.tobashiOf(plan)
	expect(idsOf(Ketchaku.junjoOf(tobashi))).toEqual({ "Obi", "Result" })
	expect(tobashi.title).toBe(plan.title)
	expect(tobashi.yoinSeconds).toBe(plan.yoinSeconds)
	expect(Ketchaku.tobaseruKa(tobashi)).toBe(false)
	expect(Ketchaku.tobaseruKa(Ketchaku.planOf(kari, true, "TekigunShuryoGekiha"))).toBe(false)
end)

-- 台本のシーンで語らない決着（アトザの締め台詞が残るもの）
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

test(
	"勝利の会話の間だけ戦闘 HUD を隠し、会話を終えたら戻す（#126 の PM判断 2026-11-10 10:58）",
	function()
		expect(Config.Ketchaku.KaiwaHud).toBe("Taihi")
		expect(Ketchaku.hudTaihiOf(nil, true)).toBe(true)
		expect(Ketchaku.hudTaihiOf(nil, false)).toBe(false)
		expect(Ketchaku.hudTaihiOf("Taihi", true)).toBe(true)
		-- 隠さない前の形へ替えて比べられる
		expect(Ketchaku.hudTaihiOf("Mae", true)).toBe(false)
		expect(Ketchaku.hudTaihiOf("Mae", false)).toBe(false)
		-- 一覧に無い値は既定
		expect(Ketchaku.kaiwaHudOf("Shiranai")).toBe(Config.Ketchaku.KaiwaHud)
		expect(Ketchaku.kaiwaHudOf(1)).toBe(Config.Ketchaku.KaiwaHud)
		expect(table.find(Ketchaku.kaiwaHudNames, Config.Ketchaku.KaiwaHud) ~= nil).toBe(true)
	end
)

test(
	"勝利の会話の間の BGM は、戦闘の曲を小さく・イベントシーンの曲・無音から選び、会話の外では流さない",
	function()
		expect(table.find(Ketchaku.kaiwaBgmNames, Config.Ketchaku.KaiwaBgm) ~= nil).toBe(true)
		expect(Ketchaku.kaiwaBgmSceneOf("Sento", true)).toBe("Battle")
		expect(Ketchaku.kaiwaBgmSceneOf("Scene", true)).toBe("EventScene")
		expect(Ketchaku.kaiwaBgmSceneOf("Muon", true)).toBe(nil)
		for _, name in Ketchaku.kaiwaBgmNames do
			expect(Ketchaku.kaiwaBgmSceneOf(name, false)).toBe(nil)
		end
		-- 一覧に無い値は既定
		expect(Ketchaku.kaiwaBgmOf(nil)).toBe(Config.Ketchaku.KaiwaBgm)
		expect(Ketchaku.kaiwaBgmOf("Shiranai")).toBe(Config.Ketchaku.KaiwaBgm)
		-- 戦闘の曲は会話窓を読めるよう小さくする。イベントシーンの曲はそのまま
		expect(Ketchaku.kaiwaBgmRateOf("Battle")).toBe(Config.Ketchaku.KaiwaBgmRate)
		expect(Config.Ketchaku.KaiwaBgmRate > 0 and Config.Ketchaku.KaiwaBgmRate < 1).toBe(true)
		expect(Ketchaku.kaiwaBgmRateOf("EventScene")).toBe(1)
	end
)
