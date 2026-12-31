--!strict
-- 決着の演出の計画（#126 の PM判断 2026-11-05 21:24 と 21:27）。勝敗が 1 回決まったら、全員の戦闘を止める → 敵軍の首領の締め台詞 →
-- ジングルと勝敗の表示 → 短い余韻 → 今までどおりのリザルトへ進む。ここは勝敗の理由とステージから、話者・台詞・表示の文・秒数を決める。
-- Roblox の API は使わない。流すのは StageService（時間）と KetchakuService（止める・送る）と KetchakuController（表示と音）。
--
-- - 勝利の表示は「<自軍>軍勝利」（「！」は付けない。#333 の本人の依頼 2026-12-05。文を組むのは shoriTitle の 1 か所）。
--   敗北は実際の原因を大きく出し、その下に「<敵軍>軍勝利」を添える
-- - 帯の中の大きい文は、添え書きが無ければ帯の縦の真ん中、あれば添え書きの分だけ上（titleYOf。#333。ステージでは分けない）
-- - 「<名前>戦死！」はソロで倒れた本人だけ。味方の首領の撃破は戦闘離脱で死亡ではないので「<名前>敗走！」（#184 の PM判断 2026-11-10）。
--   多人の一時退避は Shohai が敗北にしないので、ここへは来ない
-- - 締め台詞の無い首領（試験用の仮の首領）は台詞を飛ばし、短い間だけ置く。音が鳴らなくても時間はサーバーが進める
-- - 秒数は Config.luau の Ketchaku 節
-- - 首領の撃破の決着では、倒れた首領の体を帯の終わりまで残す（shitaiWoNokosu。消すのは JoninKotaiService）
-- - 勝利の会話のあるステージ（Stages.luau の kachiKaiwa。伊賀1）の勝利は、勝敗の表示の前に、戦闘画面と通常のカメラのまま
--   会話窓で終了の会話を流す（#184 の PM判断 2026-11-10 の 2）。順は「会話（冒頭が敵軍の首領のやられ・退却の一言）→ 勝敗の表示 → リザルト」。
--   会話の間もフェーズは Ketchaku のままなので、戦闘の判定と AI は止まり、被弾も撃破も起きず、歩きと跳びも止まっている。
--   別のシーンへ切り替えないので終了のイベントシーン（EndScene）は流さない。時間はサーバーが進め、会話は KaiwaMax 秒で打ち切る。
--   見ている全員がスキップを押したら会話を飛ばし、すぐ勝敗の表示へ進む（tobashiOf）
-- - 会話の無い締めの台詞（続ける行も）も、どのステージ・どの理由でも、同じ集計で全員が飛ばせる（tobaseruKa。#635 の PM判断
--   2026-12-25）。飛ばしても、勝敗の表示と余韻は同じだけ見せる
-- - 敵の首領の撃破の勝ちは、最後の一撃の演出（クライアントの UchitoriEnshutsu。#635）を先に見せるので、最初の台詞を
--   ShuryoSerifuDelay 秒の後にし、延ばした分だけ勝敗の表示も遅らせる（台詞が切れない）。台詞が無ければ、演出が消えきるまで置く。
--   脱出・本陣の制圧・時間切れ・敗北では今までどおり

local Characters = require("./Characters")
local Config = require("./Config")
local DaiEnshutsu = require("./DaiEnshutsu")
local EventScenes = require("./EventScenes")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")
local SerifuNarabi = require("./SerifuNarabi")

export type Plan = {
	victory: boolean,
	reason: RemoteSchema.ResultReason,
	-- 締め台詞の話者（キャラクター ID）と表情と台詞 ID。無ければ出さない
	speaker: string?,
	hyojo: RemoteSchema.Hyojo?,
	serifu: string?,
	-- 決着から締め台詞を送るまでの秒数（締め台詞があるときだけ）
	serifuDelay: number?,
	-- 締め台詞の後に続けて出す行（ステージの締め台詞の tsuzuki）。at は決着からその行を送るまでの秒数。無ければ nil
	tsuzuki: { Tsuzuki }?,
	title: string,
	sub: string?,
	-- 勝敗の表示の前に戦闘画面のまま流す会話（EventScenes.luau のシーン ID）と、流す手順を決める条件。無ければ流さない
	kaiwa: string?,
	kaiwaJoken: EventScenes.Joken?,
	-- 決着から会話の最初の手順までの秒数と、会話を流す秒数（kaiwa があるときだけ）
	kaiwaMae: number?,
	kaiwaSeconds: number?,
	-- 決着から勝敗の表示までの秒数
	serifuSeconds: number,
	-- 勝敗の表示からリザルトまでの秒数
	yoinSeconds: number,
}

-- 締め台詞の後に続けて出す 1 行。at は決着からその行を送るまでの秒数
export type Tsuzuki = { at: number, speaker: string, hyojo: RemoteSchema.Hyojo, serifu: string }

export type Stage = {
	-- ステージ ID（ステージごとの締め台詞 stageShime を引く。省くと引かない）
	id: string?,
	clan: Characters.ClanId,
	tekigun: Characters.ClanId,
	tekigunFuseru: boolean?,
	shuryo: {
		mikatagun: string?,
		tekigun: string?,
	},
	eventScenes: { kachiKaiwa: string? }?,
}

-- 決着からの出来事の順（窓口の DumpKetchaku と spec で読む）。at は決着からの秒数
export type Dekigoto = {
	at: number,
	-- Serifu は締め台詞、Kaiwa は会話の台詞、Obi は勝敗の表示、Result はリザルト
	nani: "Serifu" | "Kaiwa" | "Obi" | "Result",
	-- 台詞 ID（Serifu.luau）か台本の ID（EventScenes.luau の手順の id）か表示の文
	id: string?,
	speaker: string?,
}

type Shime = { id: string, hyojo: RemoteSchema.Hyojo }

local Ketchaku = {}

-- 敵軍の首領ごとの、勝敗の理由ごとの締め台詞。文は Serifu.luau。伊賀第1ステージの敵本陣の陥落・首領の撃破は本人の台本（#184）の
-- 勝利の会話（kachiKaiwa）で、味方本陣の陥落・ハヤテの撃破は終了のイベントシーンで語るので、ここには置かない
-- （置くと、アトザの退却の一言 E01 と重なる）
Ketchaku.shime = {
	Atoza = {
		SoloShibo = { id = "KetchakuAtozaShori", hyojo = "Yorokobi" },
		HeiryokuZero = { id = "KetchakuAtozaShori", hyojo = "Yorokobi" },
		TimeUp = { id = "KetchakuAtozaJikan", hyojo = "Yorokobi" },
	},
} :: { [string]: { [RemoteSchema.ResultReason]: Shime } }

-- ステージごとの、勝敗の理由ごとの締め台詞（話者は敵軍の首領に限らない）。敵軍の首領の締め台詞（shime）より先に引く。
-- 段階の目標の最後の段（Dankai.luau）で勝つステージは、最後の段が済むとすぐ決着に入り、戦闘中の台詞は決着で捨てられるので、
-- 脱出の成功の一言はここに置く（伊賀2 の新しい配置の灰箱。#159 の PM判断 2026-11-20。本人未承認の仮の文）。
-- 勝利の会話（kachiKaiwa）のあるステージには置かない（会話が先に決まる）
--
-- tsuzuki は、締め台詞の後に続けて出す行（話者は行ごと。どのステージ・どの理由にも書ける。#237 の PM判断 2026-12-02）。
-- 前の行を読む秒数（戦闘中の台詞と同じ Serifu.battleTime）が過ぎるたびにサーバーが 1 行ずつ送り、勝敗の表示は最後の行を
-- 出してから、締め台詞が 1 本の時と同じ間（Config.luau の Ketchaku 節の SerifuSeconds）を置いて出す。時間はサーバーが進めるので、
-- 行を出せなかった時（話者がまだ戦場に着いていない）も、勝敗の表示とリザルトは同じ時刻に進む
export type ShimeGyo = { speaker: string, id: string, hyojo: RemoteSchema.Hyojo }
export type StageShime = { speaker: string, id: string, hyojo: RemoteSchema.Hyojo, tsuzuki: { ShimeGyo }? }

Ketchaku.stageShime = {
	Iga2Shin = {
		-- 令の一言の後に、アトザが次（甲賀の城攻め）へ繋げる（#237。本人 2026-12-02「アトザに喋らせて、風魔は撤退の指示を
		-- したはずだがコハクが暴走している。あれはコハクじゃない。甲賀の岩爺もおかしかったみたいなセリフを」
		-- 「次のステージは甲賀の城を攻める感じにする」。文は開発の仮の文）
		Dasshutsu = {
			speaker = "KariRei",
			id = "Iga2ShinDasshutsu",
			hyojo = "Yorokobi",
			tsuzuki = {
				{ speaker = "Atoza", id = "Iga2ShinDasshutsuAtoza1", hyojo = "Ikari" },
				{ speaker = "Atoza", id = "Iga2ShinDasshutsuAtoza2", hyojo = "Ikari" },
				{ speaker = "Atoza", id = "Iga2ShinDasshutsuAtoza3", hyojo = "Ikari" },
			},
		},
	},
	-- 伊賀3 は岩爺（敵軍の首領）を倒して勝つ。倒れた岩爺が正気に戻り、令・岩爺・アトザが続ける（#252。開発の仮の文）
	Iga3 = {
		TekigunShuryoGekiha = {
			speaker = "KariGanziJo",
			id = "Iga3GanziTaoreru",
			hyojo = "Kumon",
			tsuzuki = {
				{ speaker = "KariRei", id = "Iga3Shori1", hyojo = "Yorokobi" },
				{ speaker = "KariGanziJo", id = "Iga3Shori2", hyojo = "Kumon" },
				{ speaker = "Atoza", id = "Iga3Shori3", hyojo = "Ikari" },
			},
		},
	},
	-- 甲賀1 は敵軍の首領がいない（狐白は部隊の将）ので、負けの一言はコンガが言う（#590。親の表に無い開発の文）。負けの理由の
	-- どれでも同じ 1 行、時間切れは別の 1 行。勝った時は勝った後のシーン（EventScenes.luau の Koga1Kachi）で語る
	Koga1 = {
		MikatagunShuryoGekiha = { speaker = "KariKongaKo", id = "Koga1Make", hyojo = "Kumon" },
		MikatagunHonjinKanraku = { speaker = "KariKongaKo", id = "Koga1Make", hyojo = "Kumon" },
		HeiryokuZero = { speaker = "KariKongaKo", id = "Koga1Make", hyojo = "Kumon" },
		SoloShibo = { speaker = "KariKongaKo", id = "Koga1Make", hyojo = "Kumon" },
		TimeUp = { speaker = "KariKongaKo", id = "Koga1Jikan", hyojo = "Kumon" },
	},
	-- 甲賀2（#660）。甲賀1 と同じ持ち方（負けの理由はどれも同じ 1 行、時間切れは別の 1 行、勝ちは勝った後のシーン）
	Koga2 = {
		MikatagunShuryoGekiha = { speaker = "KariKongaKo", id = "Koga2Make", hyojo = "Kumon" },
		MikatagunHonjinKanraku = { speaker = "KariKongaKo", id = "Koga2Make", hyojo = "Kumon" },
		HeiryokuZero = { speaker = "KariKongaKo", id = "Koga2Make", hyojo = "Kumon" },
		SoloShibo = { speaker = "KariKongaKo", id = "Koga2Make", hyojo = "Kumon" },
		GoeiShibo = { speaker = "KariGanziKo", id = "Koga2Goei", hyojo = "Kumon" },
		TimeUp = { speaker = "KariKongaKo", id = "Koga2Jikan", hyojo = "Kumon" },
	},
	-- 甲賀3（#698）。負けの理由は、時間切れもどれも同じ 1 行。勝ちは勝った後のシーンで語る
	Koga3 = {
		MikatagunShuryoGekiha = { speaker = "KariKongaKo", id = "Koga3Make", hyojo = "Kumon" },
		MikatagunHonjinKanraku = { speaker = "KariKongaKo", id = "Koga3Make", hyojo = "Kumon" },
		HeiryokuZero = { speaker = "KariKongaKo", id = "Koga3Make", hyojo = "Kumon" },
		SoloShibo = { speaker = "KariKongaKo", id = "Koga3Make", hyojo = "Kumon" },
		TimeUp = { speaker = "KariKongaKo", id = "Koga3Make", hyojo = "Kumon" },
	},
} :: { [string]: { [RemoteSchema.ResultReason]: StageShime } }

-- 表示の文は符号（Moji.fugo）で組む。サーバーが Remote の今の欄（title・sub）で送り、クライアントが今の言語で解く（#392）
local function gunName(clan: Characters.ClanId): string
	return Moji.namaeFugo(`Clan.{clan}.Name`, Characters.clanNames[clan])
end

-- key は名前を差し込む文のキー、fallback は人物が分からない時の文のキー
local function namaeTsuki(characterId: string?, key: string, fallback: string): string
	local character = if characterId then Characters.get(characterId) else nil
	return if character and characterId
		then Moji.fugo(key, { name = Characters.nameFugoOf(characterId) })
		else Moji.fugo(fallback)
end

-- 勝利の帯の大きい文「<自軍>軍勝利」（#333。勝利の会話のあるステージも無いステージも、ここで組む）
local function shoriTitle(stage: Stage): string
	return Moji.fugo("Ketchaku.Title.Victory", { clan = gunName(stage.clan) })
end

-- 帯の中の大きい文の縦の位置（帯の高さに対する割合。#333）。添え書き（敗北の「<敵軍>軍勝利」）が無ければ帯の真ん中、
-- あれば添え書きの分だけ上（今までの並び）。添え書きの位置（0.86）は KetchakuController
function Ketchaku.titleYOf(subAri: boolean): number
	return if subAri then 0.4 else 0.5
end

-- 敗北の原因の表示。soloCharacterId は倒れた人物のキャラクター ID（ソロで倒れた本人か、体力が 0 になった守る人物。#159）
local function haibokuTitle(stage: Stage, reason: RemoteSchema.ResultReason, soloCharacterId: string?): string
	if reason == "SoloShibo" then
		return namaeTsuki(soloCharacterId, "Ketchaku.Title.Senshi", "Ketchaku.Title.SoloFallback")
	elseif reason == "GoeiShibo" then
		return namaeTsuki(soloCharacterId, "Ketchaku.Title.Taoreta", "Ketchaku.Title.NakamaFallback")
	elseif reason == "MikatagunShuryoGekiha" then
		return namaeTsuki(stage.shuryo.mikatagun, "Ketchaku.Title.Haiso", "Ketchaku.Title.ShuryoFallback")
	elseif reason == "MikatagunHonjinKanraku" then
		return Moji.fugo("Ketchaku.Title.HonjinKanraku")
	elseif reason == "HeiryokuZero" then
		return Moji.fugo("Ketchaku.Title.HeiryokuZero")
	elseif reason == "TimeUp" then
		return Moji.fugo("Ketchaku.Title.TimeUp")
	end
	return Moji.fugo("Ketchaku.Title.Defeat")
end

-- 勝利の決着で、勝敗の表示の前に流す会話のシーン。無いステージと敗北は nil
local function kaiwaOf(stage: Stage, victory: boolean): EventScenes.EventScene?
	local scenes = stage.eventScenes
	if not victory or not scenes then
		return nil
	end
	return EventScenes.get(scenes.kachiKaiwa)
end

-- 会話を流す秒数。台本の長さ（差し込みは joken で数える）で、KaiwaMax 秒で打ち切る
function Ketchaku.kaiwaSecondsOf(scene: EventScenes.EventScene, joken: EventScenes.Joken?): number
	return math.min(EventScenes.durationOf(scene, joken), Config.Ketchaku.KaiwaMax)
end

-- 敵の首領を倒した勝ちか（最後の一撃の演出を先に見せる決着。#635）
function Ketchaku.saigoNoIchigekiKa(victory: boolean, reason: RemoteSchema.ResultReason): boolean
	return victory and reason == "TekigunShuryoGekiha"
end

-- ステージの締め台詞 shime の後に続ける行を、送る時刻（決着からの秒）とともに並べる。前の行を読む秒数（Serifu.battleTime。
-- 待ちの無い 1 本の秒数）が過ぎるたびに次の行を送る。delay は決着から締め台詞を送るまでの秒数。2 つ目の値は、続ける行の分だけ
-- 勝敗の表示を遅らせる秒数（最後の行のほかの全部の行を読む秒数の合計）。続ける行が無ければ nil と 0
function Ketchaku.tsuzukiOf(shime: StageShime?, delay: number): ({ Tsuzuki }?, number)
	local gyo = if shime then shime.tsuzuki else nil
	if not shime or not gyo or #gyo == 0 then
		return nil, 0
	end
	local result: { Tsuzuki } = {}
	local nobi = 0
	local mae = shime.id
	for _, each in gyo do
		nobi += Serifu.battleTime(Serifu.textOf(mae) or "")
		table.insert(result, {
			at = delay + nobi,
			speaker = each.speaker,
			hyojo = each.hyojo,
			serifu = each.id,
		})
		mae = each.id
	end
	return result, nobi
end

-- joken は会話の差し込みを決める条件（出撃しているキャラクター）。会話の無い決着では使わない
function Ketchaku.planOf(
	stage: Stage,
	victory: boolean,
	reason: RemoteSchema.ResultReason,
	soloCharacterId: string?,
	joken: EventScenes.Joken?
): Plan
	local params = Config.Ketchaku
	local boss = stage.shuryo.tekigun
	local table_ = if boss then Ketchaku.shime[boss] else nil
	local shime = if table_ then table_[reason] else nil
	local stageTable = if stage.id then Ketchaku.stageShime[stage.id] else nil
	local stageShime = if stageTable then stageTable[reason] else nil
	local speaker = if stageShime then stageShime.speaker elseif shime then boss else nil
	local serifu = stageShime or shime
	-- 敵の首領を倒した勝ちは、最初の台詞をこの秒まで遅らせる
	local saigo = Ketchaku.saigoNoIchigekiKa(victory, reason)
	local okure = if saigo then Config.UchitoriEnshutsu.ShuryoSerifuDelay else 0
	local kaiwa = kaiwaOf(stage, victory)
	if kaiwa then
		local seconds = Ketchaku.kaiwaSecondsOf(kaiwa, joken)
		local mae = math.max(params.KaiwaMae, okure)
		return {
			victory = victory,
			reason = reason,
			title = shoriTitle(stage),
			kaiwa = kaiwa.id,
			kaiwaJoken = joken,
			kaiwaMae = mae,
			kaiwaSeconds = seconds,
			serifuSeconds = mae + seconds + params.KaiwaAto,
			yoinSeconds = params.YoinSeconds,
		}
	end
	local delay = math.max(params.SerifuDelay, okure)
	local tsuzuki, nobi = Ketchaku.tsuzukiOf(stageShime, delay)
	local serifuSeconds = params.NoSerifuSeconds
	if serifu then
		serifuSeconds = nobi + (delay - params.SerifuDelay) + params.SerifuSeconds
	elseif saigo then
		serifuSeconds = math.max(serifuSeconds, DaiEnshutsu.jikanOf("Uchitori"))
	end
	return {
		victory = victory,
		reason = reason,
		speaker = speaker,
		hyojo = if serifu then serifu.hyojo else nil,
		serifu = if serifu then serifu.id else nil,
		serifuDelay = if serifu then delay else nil,
		tsuzuki = tsuzuki,
		title = if victory then shoriTitle(stage) else haibokuTitle(stage, reason, soloCharacterId),
		-- 敵軍の名を伏せるステージ（Stages の tekigunFuseru。#587）は、クランの名を差し込まない文にする
		sub = if victory
			then nil
			elseif stage.tekigunFuseru then Moji.fugo("Ketchaku.Sub.DefeatFuse")
			else Moji.fugo("Ketchaku.Sub.Defeat", { clan = gunName(stage.tekigun) }),
		serifuSeconds = serifuSeconds,
		yoinSeconds = params.YoinSeconds,
	}
end

-- 決着からリザルトまでの秒数
function Ketchaku.totalOf(plan: Plan): number
	return plan.serifuSeconds + plan.yoinSeconds
end

-- 勝敗の表示までの台詞を、見ている全員のスキップで飛ばせるか（勝利の会話か、締めの台詞のある決着。#635）
function Ketchaku.tobaseruKa(plan: Plan): boolean
	return plan.kaiwa ~= nil or plan.serifu ~= nil
end

-- 会話か締めの台詞を見ている全員がスキップを押した後の計画。台詞をやめて KaiwaAto 秒の後に勝敗の表示を出し、余韻は同じだけ置く。
-- 秒数は押しきった時点から数える
function Ketchaku.tobashiOf(plan: Plan): Plan
	local next = table.clone(plan)
	next.speaker = nil
	next.hyojo = nil
	next.serifu = nil
	next.serifuDelay = nil
	next.tsuzuki = nil
	next.kaiwa = nil
	next.kaiwaJoken = nil
	next.kaiwaMae = nil
	next.kaiwaSeconds = nil
	next.serifuSeconds = Config.Ketchaku.KaiwaAto
	return next
end

-- 会話の台詞を、出す時刻（決着からの秒）とともに順に並べる。打ち切りの秒数（kaiwaSeconds）より後に始まる台詞は入れない
function Ketchaku.kaiwaSerifuOf(plan: Plan): { EventScenes.Scheduled }
	local scene = EventScenes.get(plan.kaiwa)
	local result: { EventScenes.Scheduled } = {}
	if not scene then
		return result
	end
	local mae = plan.kaiwaMae or 0
	local seconds = plan.kaiwaSeconds or 0
	for _, item in EventScenes.schedule(scene, plan.kaiwaJoken) do
		if item.step.kind == "Serifu" and item.at < seconds then
			table.insert(result, { step = item.step, at = mae + item.at })
		end
	end
	return result
end

-- 締め台詞（serifuDelay 秒の後）と続ける行（tsuzuki。行ごとの at）を、決着からの台詞の並び（#369。SerifuNarabi の形）にする。
-- KetchakuService が共通の送り手（SerifuService.okuruNarabi）に、撃破中の話者も話させる形（taoretemo）で渡す。無ければ空
function Ketchaku.narabiOf(plan: Plan): SerifuNarabi.Narabi
	local narabi: SerifuNarabi.Narabi = {}
	local speaker, hyojo, serifu = plan.speaker, plan.hyojo, plan.serifu
	if speaker and hyojo and serifu then
		local at = plan.serifuDelay or Config.Ketchaku.SerifuDelay
		table.insert(narabi, { speaker = speaker, hyojo = hyojo, id = serifu, at = at })
	end
	for _, gyo in plan.tsuzuki or {} do
		table.insert(narabi, { speaker = gyo.speaker, hyojo = gyo.hyojo, id = gyo.serifu, at = gyo.at })
	end
	return narabi
end

-- 決着からリザルトまでの出来事の順。締め台詞と続ける行は KetchakuService が narabiOf の時刻に出す
function Ketchaku.junjoOf(plan: Plan): { Dekigoto }
	local result: { Dekigoto } = {}
	for _, gyo in Ketchaku.narabiOf(plan) do
		table.insert(result, { at = gyo.at or 0, nani = "Serifu", id = gyo.id, speaker = gyo.speaker })
	end
	for _, item in Ketchaku.kaiwaSerifuOf(plan) do
		table.insert(result, { at = item.at, nani = "Kaiwa", id = item.step.id, speaker = item.step.speaker })
	end
	table.insert(result, { at = plan.serifuSeconds, nani = "Obi", id = plan.title })
	table.insert(result, { at = Ketchaku.totalOf(plan), nani = "Result" })
	return result
end

-- 勝利の会話の間の戦闘 HUD と BGM の案（#126 の PM判断 2026-11-10 10:58）。既定は Config.luau の Ketchaku 節の KaiwaHud・KaiwaBgm で、
-- 窓口の SetKetchakuKaiwa が workspace の Attribute に書いた名前で替えて比べる（クライアントは HUDController と BgmController が読む）
Ketchaku.KAIWA_HUD_ATTRIBUTE = "KetchakuKaiwaHud"
Ketchaku.KAIWA_BGM_ATTRIBUTE = "KetchakuKaiwaBgm"
-- Taihi は会話の間だけ戦闘 HUD（体力枠・奥義・秘計・撃破数）を隠す。Mae は隠さない
Ketchaku.kaiwaHudNames = { "Taihi", "Mae" }
-- Sento は戦闘の曲を小さく続ける。Scene はイベントシーンの曲。Muon は無音
Ketchaku.kaiwaBgmNames = { "Sento", "Scene", "Muon" }

-- Attribute の値 name から、会話の間の戦闘 HUD の案を返す。一覧に無い値（nil を含む）は既定
function Ketchaku.kaiwaHudOf(name: unknown): string
	return if table.find(Ketchaku.kaiwaHudNames, name :: any) then name :: string else Config.Ketchaku.KaiwaHud
end

-- Attribute の値 name から、会話の間の BGM の案を返す。一覧に無い値（nil を含む）は既定
function Ketchaku.kaiwaBgmOf(name: unknown): string
	return if table.find(Ketchaku.kaiwaBgmNames, name :: any) then name :: string else Config.Ketchaku.KaiwaBgm
end

-- 戦闘 HUD を隠すか。kaiwaChu は決着の演出の中の会話を流しているか。会話を終えたら（流しきった・スキップ・演出を抜けた）必ず戻す
function Ketchaku.hudTaihiOf(name: unknown, kaiwaChu: boolean): boolean
	return kaiwaChu and Ketchaku.kaiwaHudOf(name) == "Taihi"
end

-- 会話の間に流す BGM の場面（Bgm.luau の Scene）と、その場面の音量に掛ける割合。流さなければ nil（決着の演出の無音のまま）
function Ketchaku.kaiwaBgmSceneOf(name: unknown, kaiwaChu: boolean): ("Battle" | "EventScene")?
	if not kaiwaChu then
		return nil
	end
	local an = Ketchaku.kaiwaBgmOf(name)
	if an == "Sento" then
		return "Battle"
	elseif an == "Scene" then
		return "EventScene"
	end
	return nil
end

-- 会話の間に流す場面 scene の音量に掛ける割合。戦闘の曲は会話窓を読めるよう小さくし、イベントシーンの曲はもともと会話用の音量なのでそのまま
function Ketchaku.kaiwaBgmRateOf(scene: string): number
	return if scene == "Battle" then Config.Ketchaku.KaiwaBgmRate else 1
end

-- 首領の撃破の決着（どちらの軍の首領でも）
Ketchaku.shuryoGekiha = {
	TekigunShuryoGekiha = true,
	MikatagunShuryoGekiha = true,
} :: { [RemoteSchema.ResultReason]: boolean }

-- 倒れた上忍か首領の体を、倒れてからの寿命（Config.luau の Jittaikaken 節の CorpseLifetime）を過ぎても残すか
-- （#126 の PM判断 2026-11-05 22:59）。寿命は決着からリザルトまで（totalOf）より短く、そのままだと帯の途中で消える。
-- reason は今の決着の演出の勝敗の理由で、決着の演出の間でなければ nil。shuryo は倒れたのが首領か。
-- - 首領の撃破の決着の演出の間だけ、倒れた首領の体を残す。演出を抜けたら（終了のイベントシーン・リザルト・全員が抜けてロビー）消す
-- - 上忍の体と、首領の撃破でない決着（本陣の制圧・陥落、ソロで倒れた、兵力0、時間切れ）は寿命どおりに消す。
--   生きている首領は倒れていないので、ここへは来ない（本陣の制圧で首領を死体にしない）
-- - 残すのは見た目だけ。当たり・ダメージ・AI・報酬は決着の演出が止めたまま
function Ketchaku.shitaiWoNokosu(reason: RemoteSchema.ResultReason?, shuryo: boolean): boolean
	return shuryo and reason ~= nil and Ketchaku.shuryoGekiha[reason] == true
end

return Ketchaku
