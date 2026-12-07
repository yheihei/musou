--!strict
local Config = require("./Config")
local EventScenes = require("./EventScenes")
local KaoGraphic = require("./KaoGraphic")
local Moji = require("./Moji")
local Ketchaku = require("./Ketchaku")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local iga1 = Stages.get("Iga1") :: any
local kari = { clan = "Iga", tekigun = "Fuma", shuryo = { mikatagun = nil, tekigun = "ShikenShuryo" } } :: any

test("勝利は自軍の名前で、添え書きなし", function()
	local plan = Ketchaku.planOf(iga1, true, "TekigunShuryoGekiha")
	expect(Moji.tokuMoshi(plan.title)).toBe("伊賀軍勝利")
	expect(plan.sub).toBe(nil)
end)

test(
	"台本の終了のイベントシーンで語る敗北には締め台詞を出さず、短い間だけ置く（#184）",
	function()
		for _, reason in { "MikatagunHonjinKanraku", "MikatagunShuryoGekiha" } do
			local plan = Ketchaku.planOf(iga1, false, reason :: RemoteSchema.ResultReason)
			expect(plan.serifu).toBe(nil)
			expect(plan.speaker).toBe(nil)
			expect(plan.kaiwa).toBe(nil)
			expect(plan.serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
		end
	end
)

local function idsOf(junjo: { Ketchaku.Dekigoto }): { string }
	local ids = {}
	for _, dekigoto in junjo do
		table.insert(ids, if dekigoto.nani == "Kaiwa" then dekigoto.id :: string else dekigoto.nani)
	end
	return ids
end

test(
	"伊賀1の勝利は、本陣の制圧も首領の撃破も、アトザの一言 → 会話 → 勝敗の表示 → リザルトの順（#184 の PM判断 2026-11-10 の 2）",
	function()
		for _, reason in { "TekigunHonjinSeiatsu", "TekigunShuryoGekiha" } do
			local joken = { sortied = { Jin = true, KanaOni = true }, taijo = {} }
			local plan = Ketchaku.planOf(iga1, true, reason :: RemoteSchema.ResultReason, nil, joken)
			expect(plan.kaiwa).toBe("Iga1Victory")
			-- 締め台詞は出さない（アトザの一言 E01 と重ねない）
			expect(plan.serifu).toBe(nil)
			expect(Moji.tokuMoshi(plan.title)).toBe("伊賀軍勝利")
			local junjo = Ketchaku.junjoOf(plan)
			-- 出撃したキャラクターの差し込み（旧 E04〜E07）は確定原稿（#184 の PM判断 2026-11-11）で外した
			expect(idsOf(junjo)).toEqual({ "E01", "E02", "E09", "E03", "E08", "Obi", "Result" })
			expect(junjo[1].speaker).toBe("Atoza")
			expect(junjo[1].at).toBe(Config.Ketchaku.KaiwaMae)
			for index = 2, #junjo do
				expect(junjo[index].at > junjo[index - 1].at).toBe(true)
			end
			-- 最後の台詞を読み終えてから勝敗の表示を出す
			local scene = EventScenes.get("Iga1Victory") :: EventScenes.EventScene
			local owari = Config.Ketchaku.KaiwaMae + EventScenes.lengthOf(scene, joken)
			expect(plan.serifuSeconds).toBe(owari + Config.Ketchaku.KaiwaAto)
			expect(Ketchaku.totalOf(plan)).toBe(plan.serifuSeconds + Config.Ketchaku.YoinSeconds)
		end
	end
)

test(
	"伊賀1の勝利の会話は、誰が出撃していても同じ5行で同じ長さ（確定原稿に操作キャラクターの差し込みは無い。#184）",
	function()
		local solo =
			Ketchaku.planOf(iga1, true, "TekigunShuryoGekiha", nil, { sortied = { Torika = true }, taijo = {} })
		expect(idsOf(Ketchaku.junjoOf(solo))).toEqual({ "E01", "E02", "E09", "E03", "E08", "Obi", "Result" })
		local nashi = Ketchaku.planOf(iga1, true, "TekigunShuryoGekiha")
		expect(idsOf(Ketchaku.junjoOf(nashi))).toEqual({ "E01", "E02", "E09", "E03", "E08", "Obi", "Result" })
		expect(solo.serifuSeconds).toBe(nashi.serifuSeconds)
	end
)

test(
	"勝利の会話は 4 人が別のキャラクターで出ても上限の秒数に収まり、上限で打ち切る",
	function()
		local zenin = { sortied = { Jin = true, Torika = true, Sekishusai = true, KanaOni = true }, taijo = {} }
		local scene = EventScenes.get("Iga1Victory") :: EventScenes.EventScene
		expect(EventScenes.durationOf(scene, zenin) <= Config.Ketchaku.KaiwaMax).toBe(true)
		local nagai: EventScenes.EventScene = { id = "Nagai", senjo = true, duration = Config.Ketchaku.KaiwaMax + 30 }
		expect(Ketchaku.kaiwaSecondsOf(nagai)).toBe(Config.Ketchaku.KaiwaMax)
		local plan = Ketchaku.planOf(iga1, true, "TekigunShuryoGekiha", nil, zenin)
		expect(
			Ketchaku.totalOf(plan)
				<= Config.Ketchaku.KaiwaMae
					+ Config.Ketchaku.KaiwaMax
					+ Config.Ketchaku.KaiwaAto
					+ Config.Ketchaku.YoinSeconds
		).toBe(true)
	end
)

test(
	"全員がスキップしたら会話をやめ、短い間の後に勝敗の表示を 1 回出して同じ余韻でリザルトへ進む",
	function()
		local plan = Ketchaku.planOf(iga1, true, "TekigunHonjinSeiatsu", nil, { sortied = { Jin = true }, taijo = {} })
		local tobashi = Ketchaku.tobashiOf(plan)
		expect(tobashi.kaiwa).toBe(nil)
		expect(tobashi.title).toBe(plan.title)
		expect(tobashi.serifuSeconds).toBe(Config.Ketchaku.KaiwaAto)
		expect(tobashi.yoinSeconds).toBe(plan.yoinSeconds)
		expect(idsOf(Ketchaku.junjoOf(tobashi))).toEqual({ "Obi", "Result" })
		-- 元の計画は変えない
		expect(plan.kaiwa).toBe("Iga1Victory")
	end
)

test("勝利の会話の無いステージと敗北は、今までどおり会話を流さない", function()
	local test_ = Stages.get("Test") :: any
	local kachi = Ketchaku.planOf(test_, true, "TekigunShuryoGekiha", nil, { sortied = { Jin = true }, taijo = {} })
	expect(kachi.kaiwa).toBe(nil)
	expect(kachi.serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
	expect(Ketchaku.planOf(kari, true, "TekigunShuryoGekiha").kaiwa).toBe(nil)
	for _, reason in Shohai.reasonsOf(false) do
		expect(Ketchaku.planOf(iga1, false, reason).kaiwa).toBe(nil)
	end
	local make = Ketchaku.planOf(iga1, false, "TimeUp")
	expect(idsOf(Ketchaku.junjoOf(make))).toEqual({ "Serifu", "Obi", "Result" })
end)

test("敗北は原因ごとの表示で、敵軍の勝利を添える", function()
	local expected = {
		MikatagunHonjinKanraku = "本陣陥落！",
		MikatagunShuryoGekiha = "ハヤテ敗走！",
		HeiryokuZero = "兵力尽きる！",
		TimeUp = "時間切れ！",
	} :: { [RemoteSchema.ResultReason]: string }
	for reason, title in expected do
		local plan = Ketchaku.planOf(iga1, false, reason)
		expect(Moji.tokuMoshi(plan.title)).toBe(title)
		expect(Moji.tokuMoshi(plan.sub)).toBe("風魔軍勝利")
	end
end)

test("戦死はソロで倒れた本人の名前。分からなければ死亡と断定しない文", function()
	expect(Moji.tokuMoshi(Ketchaku.planOf(iga1, false, "SoloShibo", "Jin").title)).toBe("刃戦死！")
	expect(Moji.tokuMoshi(Ketchaku.planOf(iga1, false, "SoloShibo").title)).toBe("力尽きた！")
end)

test(
	"守る人物が倒れた敗北は、倒れた人の名前を出す。分からなければ名前なしの文（#159）",
	function()
		local shin = Stages.get("Iga2Shin") :: Stages.Stage
		expect(Moji.tokuMoshi(Ketchaku.planOf(shin, false, "GoeiShibo", "KariRei").title)).toBe("令が倒れた！")
		expect(Moji.tokuMoshi(Ketchaku.planOf(shin, false, "GoeiShibo", "KariShion").title)).toBe(
			"紫苑が倒れた！"
		)
		expect(Moji.tokuMoshi(Ketchaku.planOf(shin, false, "GoeiShibo").title)).toBe("仲間が倒れた！")
		local plan = Ketchaku.planOf(shin, false, "GoeiShibo", "KariYui")
		expect(plan.victory).toBe(false)
		expect(plan.reason).toBe("GoeiShibo")
		-- 脱出の締め台詞（勝ちの理由のもの）は付かない
		expect(plan.serifu).toBe(nil)
	end
)

test("味方の首領の撃破は死亡と断定せず、本陣の陥落と分ける", function()
	local gekiha = Ketchaku.planOf(iga1, false, "MikatagunShuryoGekiha").title
	expect(gekiha:find("戦死", 1, true)).toBe(nil)
	expect(gekiha == Ketchaku.planOf(iga1, false, "MikatagunHonjinKanraku").title).toBe(false)
	expect(Moji.tokuMoshi(Ketchaku.planOf(kari, false, "MikatagunShuryoGekiha").title)).toBe("首領敗走！")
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

test(
	"伊賀2 の新しい配置の脱出の勝ちは、令の締めの一言 → アトザの続きの行 → 勝敗の表示 → リザルトの順（#159・#237）",
	function()
		local shin = Stages.get("Iga2Shin") :: Stages.Stage
		local plan = Ketchaku.planOf(shin, true, "Dasshutsu")
		expect(plan.speaker).toBe("KariRei")
		expect(plan.serifu).toBe("Iga2ShinDasshutsu")
		local rei = Serifu.textOf(plan.serifu :: string) :: string
		expect(rei ~= nil).toBe(true)
		-- 本人 2026-12-02「『あんね、勝ち名乗りは後！』…あれをなくす」（#237）
		expect(string.find(rei, "勝ち名乗り", 1, true)).toBe(nil)
		expect(plan.kaiwa).toBe(nil)
		expect(Moji.tokuMoshi(plan.title)).toBe("伊賀軍勝利")
		-- 続きの行はアトザの 3 行。前の行を読む秒数（Serifu.battleTime）が過ぎるたびに 1 行ずつ
		local tsuzuki = plan.tsuzuki :: { Ketchaku.Tsuzuki }
		expect(#tsuzuki).toBe(3)
		local at = Config.Ketchaku.SerifuDelay
		local mae = rei
		for i, gyo in tsuzuki do
			at += Serifu.battleTime(mae)
			expect(gyo.speaker).toBe("Atoza")
			expect(gyo.serifu).toBe(`Iga2ShinDasshutsuAtoza{i}`)
			expect(gyo.at).toBe(at)
			mae = Serifu.textOf(gyo.serifu) :: string
			expect(mae ~= nil).toBe(true)
		end
		-- 勝敗の表示は、最後の行を出してから、締め台詞が 1 本の時と同じ間を置く
		local saigo = tsuzuki[#tsuzuki].at
		expect(plan.serifuSeconds).toBe(saigo - Config.Ketchaku.SerifuDelay + Config.Ketchaku.SerifuSeconds)
		local junjo = Ketchaku.junjoOf(plan)
		expect(junjo[1].nani).toBe("Serifu")
		expect(junjo[1].id).toBe("Iga2ShinDasshutsu")
		expect(junjo[1].speaker).toBe("KariRei")
		for i = 1, 3 do
			expect(junjo[1 + i].nani).toBe("Serifu")
			expect(junjo[1 + i].id).toBe(`Iga2ShinDasshutsuAtoza{i}`)
			expect(junjo[1 + i].speaker).toBe("Atoza")
			expect(junjo[1 + i].at > junjo[i].at).toBe(true)
		end
		expect(junjo[5].nani).toBe("Obi")
		expect(junjo[5].at > junjo[4].at).toBe(true)
		expect(junjo[5].at).toBe(plan.serifuSeconds)
		expect(junjo[6].nani).toBe("Result")
		expect(junjo[6].at).toBe(plan.serifuSeconds + Config.Ketchaku.YoinSeconds)
		-- 負けと、ほかの理由の勝ちには出さない（敵軍の首領がいないので締め台詞なし）
		for _, reason in { "SoloShibo", "HeiryokuZero", "TimeUp", "MikatagunHonjinKanraku" } do
			local make = Ketchaku.planOf(shin, false, reason :: RemoteSchema.ResultReason)
			expect(make.serifu).toBe(nil)
			expect(make.speaker).toBe(nil)
			expect(make.serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
		end
		-- 締めの一言の無いステージの脱出の勝ちは今までどおり締め台詞なし
		local hoka = Ketchaku.planOf(Stages.get("Test") :: Stages.Stage, true, "Dasshutsu")
		expect(hoka.serifu).toBe(nil)
		expect(hoka.serifuSeconds).toBe(Config.Ketchaku.NoSerifuSeconds)
	end
)

test(
	"ステージごとの締め台詞は、文があり、勝利の会話の無いステージに置き、話者はそのステージで黙らせていない",
	function()
		local kazu = 0
		for stageId, hyo in Ketchaku.stageShime do
			local stage = Stages.get(stageId) :: Stages.Stage
			expect(stage ~= nil).toBe(true)
			expect(stage.eventScenes.kachiKaiwa).toBe(nil)
			for reason, shime in hyo do
				expect(table.find(RemoteSchema.resultReasons, reason) ~= nil).toBe(true)
				expect(Serifu.textOf(shime.id) ~= nil).toBe(true)
				expect(table.find(RemoteSchema.hyojo, shime.hyojo) ~= nil).toBe(true)
				expect(Stages.mugonKa(stageId, shime.speaker)).toBe(false)
				-- 続ける行（#237）も、文と表情があり、話者を黙らせていない
				for _, gyo in shime.tsuzuki or {} do
					expect(Serifu.textOf(gyo.id) ~= nil).toBe(true)
					expect(table.find(RemoteSchema.hyojo, gyo.hyojo) ~= nil).toBe(true)
					expect(Stages.mugonKa(stageId, gyo.speaker)).toBe(false)
				end
				kazu += 1
			end
		end
		-- 伊賀2 の新しい配置の脱出と、伊賀3 の岩爺の撃破（#252）
		expect(kazu).toBe(2)
	end
)

test(
	"締め台詞に続ける行が無ければ、今までどおり 1 本の秒数で、続ける行は nil（#237）",
	function()
		local tsuzuki, nobi = Ketchaku.tsuzukiOf({ speaker = "KariRei", id = "Iga2ShinDasshutsu", hyojo = "Yorokobi" })
		expect(tsuzuki).toBe(nil)
		expect(nobi).toBe(0)
		local kara, karaNobi = Ketchaku.tsuzukiOf({
			speaker = "KariRei",
			id = "Iga2ShinDasshutsu",
			hyojo = "Yorokobi",
			tsuzuki = {},
		})
		expect(kara).toBe(nil)
		expect(karaNobi).toBe(0)
		expect(select(2, Ketchaku.tsuzukiOf(nil))).toBe(0)
		-- 敵軍の首領の締め台詞（ステージの締め台詞でない）は、続ける行を持たない
		local make = Ketchaku.planOf(iga1, false, "TimeUp")
		expect(make.serifu).toBe("KetchakuAtozaJikan")
		expect(make.tsuzuki).toBe(nil)
		expect(make.serifuSeconds).toBe(Config.Ketchaku.SerifuSeconds)
	end
)

test(
	"続ける行は、どのステージ・どの話者でも同じ決まりで並ぶ（#237。伊賀2 だけの出し方にしない）",
	function()
		local tsuzuki, nobi = Ketchaku.tsuzukiOf({
			speaker = "Hayate",
			id = "Iga2ShinAtoza1",
			hyojo = "Tsujo",
			tsuzuki = { { speaker = "Atoza", id = "Iga2ShinAtoza3", hyojo = "Ikari" } },
		})
		local gyo = (tsuzuki :: { Ketchaku.Tsuzuki })[1]
		local yomu = Serifu.battleTime(Serifu.textOf("Iga2ShinAtoza1") :: string)
		expect(gyo.speaker).toBe("Atoza")
		expect(gyo.hyojo).toBe("Ikari")
		expect(gyo.serifu).toBe("Iga2ShinAtoza3")
		expect(gyo.at).toBe(Config.Ketchaku.SerifuDelay + yomu)
		expect(nobi).toBe(yomu)
	end
)

test(
	"勝利の帯は伊賀1〜3 とも「伊賀軍勝利」（「！」なし・添え書きなし）。大きい文は添え書きが無ければ帯の真ん中、あれば上寄り（#333）",
	function()
		-- 伊賀1 は勝利の会話のあるステージ、伊賀2・伊賀3 は無いステージ。どちらの計画も同じ文
		local RIYU: { [string]: any } =
			{ Iga1 = "TekigunShuryoGekiha", Iga2Shin = "Dasshutsu", Iga3 = "TekigunShuryoGekiha" }
		for stageId, reason in RIYU do
			local stage = Stages.get(stageId) :: any
			local plan = Ketchaku.planOf(stage, true, reason)
			expect(Moji.tokuMoshi(plan.title)).toBe("伊賀軍勝利")
			expect(plan.sub).toBe(nil)
			expect(string.find(Moji.toku(plan.title), "！", 1, true)).toBe(nil)
		end
		-- 敗北の文の「！」と添え書きは今までどおり
		local make = Ketchaku.planOf(Stages.get("Iga1") :: any, false, "TimeUp")
		expect(Moji.tokuMoshi(make.title)).toBe("時間切れ！")
		expect(Moji.tokuMoshi(make.sub)).toBe("風魔軍勝利")
		expect(Ketchaku.titleYOf(false)).toBe(0.5)
		expect(Ketchaku.titleYOf(true)).toBe(0.4)
	end
)
