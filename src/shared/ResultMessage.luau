--!strict
-- ステージの結果（Remotes.StageResult）を、リザルト画面に出す文に直す。Roblox の API は使わない。
-- 勝敗の見出し、勝敗の理由（RemoteSchema.ResultReason）の文、経過時間、開放したステージの名前、得た巻物、
-- 上がった熟練度、新しく覚えた秘計の名前、勝敗ごとのリーダーのボタン、リーダー以外への待ちの文を作り、届いた値の形を確かめる。
--
-- - 経過時間は「分:秒」で書く。分は桁をそろえず、60 分を超えても分で数える（0:05、12:34、75:00）
-- - 秒の端数は切り捨てる。負の値と数でない値は 0 秒にする
-- - 勝敗の見出しと経過時間の行は、言語ごとの表から今の言語で引く（Moji.get。#391 の試し。ほかの文はまだ日本語の直書き）。
--   #392 でほかの文も表へ移した（MojiHyoResult）。
--   今の言語を決めるのはクライアントだけなので、サーバーが呼ぶと日本語になる（JukurendoService のログ）

local Characters = require("./Characters")
local Hikei = require("./Hikei")
local Jukurendo = require("./Jukurendo")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")
local Stages = require("./Stages")

local ResultMessage = {}

-- 勝敗の理由の文（理由 → 文字の表のキー。読むたびに今の言語で引く）
local reasons: { [RemoteSchema.ResultReason]: string } = Moji.hyoOf({
	TekigunShuryoGekiha = "Result.Reason.TekigunShuryoGekiha",
	TekigunHonjinSeiatsu = "Result.Reason.TekigunHonjinSeiatsu",
	Dasshutsu = "Result.Reason.Dasshutsu",
	MikatagunHonjinKanraku = "Result.Reason.MikatagunHonjinKanraku",
	MikatagunShuryoGekiha = "Result.Reason.MikatagunShuryoGekiha",
	SoloShibo = "Result.Reason.SoloShibo",
	GoeiShibo = "Result.Reason.GoeiShibo",
	HeiryokuZero = "Result.Reason.HeiryokuZero",
	TimeUp = "Result.Reason.TimeUp",
})

ResultMessage.reasons = reasons

-- 勝敗の見出し
function ResultMessage.headline(victory: boolean): string
	return Moji.get(if victory then "Result.Headline.Victory" else "Result.Headline.Defeat")
end

-- 勝敗の理由の文。表に無い理由はそのまま返す
function ResultMessage.reasonOf(reason: string): string
	return reasons[reason :: RemoteSchema.ResultReason] or reason
end

-- 結果の画面に出す理由の文。勝った時は、ステージに自分の文（Stages の shoriRiyu）があればそれを出す
function ResultMessage.riyuOf(reason: string, victory: boolean, stageId: string?): string
	local stage = if victory and stageId then Stages.get(stageId) else nil
	local key = if stage then stage.shoriRiyu else nil
	return if key then Moji.get(key) else ResultMessage.reasonOf(reason)
end

-- 経過時間（秒）を「分:秒」で書く
function ResultMessage.formatElapsed(seconds: number): string
	-- 数でない値（NaN）は比べると偽になるので、負の値と同じく 0 秒にする
	local total = if seconds > 0 then math.floor(seconds) else 0
	return string.format("%d:%02d", total // 60, total % 60)
end

-- 経過時間の行（「経過時間　12:34」）
function ResultMessage.elapsedOf(seconds: number): string
	return Moji.get("Result.Elapsed", { time = ResultMessage.formatElapsed(seconds) })
end

-- 開放したステージの名前（「第1ステージ　風魔襲来」）。表に無い ID はそのまま返す
function ResultMessage.stageName(stageId: string): string
	local stage = Stages.get(stageId)
	return if stage
		then Moji.get("Result.StageName", { order = stage.order, stage = Stages.nameOf(stageId) })
		else stageId
end

-- 得た巻物の文（「刃の巻物　+5 本」）。表に無いキャラクターは ID のまま書く
function ResultMessage.makimonoOf(characterId: string, count: number): string
	return Moji.get("Result.Makimono", { character = Characters.nameOf(characterId), count = count })
end

-- 得た巻物と熟練度の欄の見出し。保存できていない記録なら「（未保存）」を添える（成功を装わない。#150 の PM判断 2026-11-05 17:45）
function ResultMessage.titleOf(title: string, unsaved: boolean): string
	return if unsaved then Moji.get("Result.Section.Unsaved", { title = title }) else title
end

-- 開放したステージの欄の見出し。保存済みの進行を読めていない間のクリア（mikakunin）は、前から開放していたかが分からないので
-- 「新しく」と言わず「（未確認）」を添える。保存できていなければ「（未保存）」を添える（#150 の PM判断 2026-11-06 07:33）
function ResultMessage.unlockedTitleOf(mikakunin: boolean, unsaved: boolean): string
	if mikakunin then
		return Moji.get(
			if unsaved then "Result.Section.UnlockedMikakuninUnsaved" else "Result.Section.UnlockedMikakunin"
		)
	end
	return ResultMessage.titleOf(Moji.get("Result.Section.NewlyUnlocked"), unsaved)
end

-- 上がった熟練度の文（「武勇の熟練度　+12（撃破数 120）」）。表に無い系統は ID のまま書き、数を省く
function ResultMessage.jukurendoOf(keito: string, gain: number, count: number): string
	local name = Jukurendo.nameOf(keito)
	local countName = Jukurendo.countNameOf(keito)
	if countName then
		return Moji.get("Result.Jukurendo", { keito = name, gain = gain, countName = countName, count = count })
	end
	return Moji.get("Result.JukurendoKazuNashi", { keito = name, gain = gain })
end

-- 新しく覚えた秘計の名前。定義に無い秘計は ID のまま書く
function ResultMessage.hikeiName(hikeiId: string): string
	return Hikei.nameOf(hikeiId)
end

-- リーダーに出すボタン（次の行動）。左から並べる順
export type Button = "Retry" | "ReturnToLobby"

-- ボタンは勝敗どちらも「ロビーへ戻る」だけ。勝利の「もう一度挑む」は本人の指示で外した（2026-12-17）。
-- サーバーの Retry は選んだステージを残してロビーへ戻るだけ（#62）で、行き先がロビーへ戻ると同じだった
function ResultMessage.buttonsOf(_victory: boolean): { Button }
	return { "ReturnToLobby" }
end

-- リーダー以外に出す待ちの文。リーダーの名前が分からなければ名前を省く
function ResultMessage.waitingFor(leaderName: string?): string
	if leaderName then
		return Moji.get("Result.WaitingFor", { leader = leaderName })
	end
	return Moji.get("Result.WaitingForNoName")
end

local function isStringList(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	for _, item in value :: { [unknown]: unknown } do
		if type(item) ~= "string" then
			return false
		end
	end
	return true
end

-- 文字列のキーから数を引く表か
local function isNumberMap(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	for key, item in value :: { [unknown]: unknown } do
		if type(key) ~= "string" or type(item) ~= "number" then
			return false
		end
	end
	return true
end

local function isMemberResult(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local member = value :: { [string]: unknown }
	return type(member.userId) == "number"
		and type(member.name) == "string"
		and type(member.gekihasu) == "number"
		and type(member.seiatsusu) == "number"
		and type(member.kyuensu) == "number"
		and isStringList(member.newlyUnlocked)
		and (member.unlockedMikakunin == nil or type(member.unlockedMikakunin) == "boolean")
		and type(member.character) == "string"
		and type(member.makimono) == "number"
		and isNumberMap(member.jukurendo)
		and isStringList(member.newlyLearned)
		and (member.taishosu == nil or type(member.taishosu) == "number")
		and (member.hidan == nil or type(member.hidan) == "number")
		and (member.hyoka == nil or type(member.hyoka) == "string")
end

-- 届いた値をステージの結果として受け付けるか。理由は表に無い文字列も受け付ける（そのまま出す）
function ResultMessage.isResult(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local result = value :: { [string]: unknown }
	if type(result.victory) ~= "boolean" or type(result.reason) ~= "string" or type(result.elapsed) ~= "number" then
		return false
	end
	if type(result.members) ~= "table" then
		return false
	end
	for _, member in result.members :: { [unknown]: unknown } do
		if not isMemberResult(member) then
			return false
		end
	end
	return true
end

return ResultMessage
