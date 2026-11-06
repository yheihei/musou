--!strict
-- 決着の演出の計画（#126 の PM判断 2026-11-05 21:24 と 21:27）。勝敗が 1 回決まったら、全員の戦闘を止める → 敵軍の首領の締め台詞 →
-- ジングルと勝敗の表示 → 短い余韻 → 今までどおりのリザルトへ進む。ここは勝敗の理由とステージから、話者・台詞・表示の文・秒数を決める。
-- Roblox の API は使わない。流すのは StageService（時間）と KetchakuService（止める・送る）と KetchakuController（表示と音）。
--
-- - 首領の撃破の勝利は首領の最期の台詞、本陣の制圧の勝利は敗走を認める台詞（生きている首領を死んだことにしない）
-- - 勝利の表示は「<自軍>軍勝利！」。敗北は実際の原因を大きく出し、その下に「<敵軍>軍勝利」を添える
-- - 「<名前>戦死！」は当人の死亡が敗北を成立させたとき（ソロで倒れた本人、討たれた味方の首領）だけ。
--   多人の一時退避は Shohai が敗北にしないので、ここへは来ない
-- - 締め台詞の無い首領（試験用の仮の首領）は台詞を飛ばし、短い間だけ置く。音が鳴らなくても時間はサーバーが進める
-- - 秒数は Config.luau の Ketchaku 節
-- - 首領の撃破の決着では、倒れた首領の体を帯の終わりまで残す（shitaiWoNokosu。消すのは JoninKotaiService）

local Characters = require("./Characters")
local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")

export type Plan = {
	victory: boolean,
	reason: RemoteSchema.ResultReason,
	-- 締め台詞の話者（キャラクター ID）と表情と台詞 ID。無ければ出さない
	speaker: string?,
	hyojo: RemoteSchema.Hyojo?,
	serifu: string?,
	title: string,
	sub: string?,
	-- 決着から勝敗の表示までの秒数
	serifuSeconds: number,
	-- 勝敗の表示からリザルトまでの秒数
	yoinSeconds: number,
}

export type Stage = {
	clan: Characters.ClanId,
	tekigun: Characters.ClanId,
	shuryo: {
		mikatagun: string?,
		tekigun: string?,
	},
}

type Shime = { id: string, hyojo: RemoteSchema.Hyojo }

local Ketchaku = {}

-- 敵軍の首領ごとの、勝敗の理由ごとの締め台詞。文は Serifu.luau
Ketchaku.shime = {
	Atoza = {
		TekigunShuryoGekiha = { id = "KetchakuAtozaGekiha", hyojo = "Kumon" },
		TekigunHonjinSeiatsu = { id = "KetchakuAtozaHaiso", hyojo = "Kumon" },
		MikatagunHonjinKanraku = { id = "KetchakuAtozaKanraku", hyojo = "Yorokobi" },
		MikatagunShuryoGekiha = { id = "KetchakuAtozaUchitori", hyojo = "Yorokobi" },
		SoloShibo = { id = "KetchakuAtozaShori", hyojo = "Yorokobi" },
		HeiryokuZero = { id = "KetchakuAtozaShori", hyojo = "Yorokobi" },
		TimeUp = { id = "KetchakuAtozaJikan", hyojo = "Yorokobi" },
	},
} :: { [string]: { [RemoteSchema.ResultReason]: Shime } }

local function gunName(clan: Characters.ClanId): string
	return `{Characters.clanNames[clan]}軍`
end

local function senshi(characterId: string?, fallback: string): string
	local character = if characterId then Characters.get(characterId) else nil
	return if character then `{character.displayName}戦死！` else fallback
end

-- 敗北の原因の表示。soloCharacterId はソロで倒れた本人のキャラクター ID
local function haibokuTitle(stage: Stage, reason: RemoteSchema.ResultReason, soloCharacterId: string?): string
	if reason == "SoloShibo" then
		return senshi(soloCharacterId, "力尽きた！")
	elseif reason == "MikatagunShuryoGekiha" then
		return senshi(stage.shuryo.mikatagun, "首領戦死！")
	elseif reason == "MikatagunHonjinKanraku" then
		return "本陣陥落！"
	elseif reason == "HeiryokuZero" then
		return "兵力尽きる！"
	elseif reason == "TimeUp" then
		return "時間切れ！"
	end
	return "敗北"
end

function Ketchaku.planOf(
	stage: Stage,
	victory: boolean,
	reason: RemoteSchema.ResultReason,
	soloCharacterId: string?
): Plan
	local params = Config.Ketchaku
	local boss = stage.shuryo.tekigun
	local table_ = if boss then Ketchaku.shime[boss] else nil
	local shime = if table_ then table_[reason] else nil
	return {
		victory = victory,
		reason = reason,
		speaker = if shime then boss else nil,
		hyojo = if shime then shime.hyojo else nil,
		serifu = if shime then shime.id else nil,
		title = if victory then `{gunName(stage.clan)}勝利！` else haibokuTitle(stage, reason, soloCharacterId),
		sub = if victory then nil else `{gunName(stage.tekigun)}勝利`,
		serifuSeconds = if shime then params.SerifuSeconds else params.NoSerifuSeconds,
		yoinSeconds = params.YoinSeconds,
	}
end

-- 決着からリザルトまでの秒数
function Ketchaku.totalOf(plan: Plan): number
	return plan.serifuSeconds + plan.yoinSeconds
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
