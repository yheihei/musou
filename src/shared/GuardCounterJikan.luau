--!strict
-- ガードカウンターの時間割（#56 の PM判断 2026-11-09）。成功を確定した時刻（行動の開始）を 0 に、段階の区切り・無敵の終わり・
-- 次の反撃を出せる時刻を決める。時刻は引数で受け取り、Roblox の API は使わない。値は Config.luau の GuardCounter 節。
--
-- - 案は2つ。Ichibyo は約1秒かけて発動する既定、Tanshuku は動作全体で約1秒の比較用。サーバーが行動を始めるときに選び
--   （workspace の Attribute の GuardCounterAn。窓口の SetGuardCounterAn）、クライアントは行動の長さ（ActionDuration）から案を読む
--   （anOfDuration）ので、途中で案を替えても、その行動は始めたときの案のまま判定・無敵・モーションがそろう
-- - 無敵は行動の開始から、判定の時刻の HogoAto 秒後まで。行動と同じ時計（ActionStartedAt）で測るので、割り込まれたか
--   倒れたか出現し直して行動が変わった時点で無くなる（Damage.isInvulnerable）
-- - 次の反撃を出せるのは、技の全体の秒 + Saihatsudo 秒が過ぎてから。行動の開始から数えるので、早く終えても縮まない
-- - まだ出していない判定は、行動が変わったら CombatService が出さない（行動の開始の時刻で見分ける）。戦闘の行動を受け付けない間に
--   入った反撃は、行動ごと打ち切る（uchikiru。無敵と未発生の判定を残さない）

local ActionState = require("./ActionState")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")

local GuardCounterJikan = {}

export type An = "Ichibyo" | "Tanshuku"
-- 段階。Tame は受けと溜め、Furi は振り出し、Hantei は判定が出ている間、Fukki は復帰、Owari は行動の終わり（時刻だけ）
export type Dan = "Tame" | "Furi" | "Hantei" | "Fukki" | "Owari"
-- 段階ごとの始まる時刻（行動の開始からの秒）
export type Kugiri = {
	Tame: number,
	Furi: number,
	Hantei: number,
	Fukki: number,
	Owari: number,
}

-- 案を選ぶ workspace の Attribute の名前
GuardCounterJikan.AN_ATTRIBUTE = "GuardCounterAn"
-- 既定の案
GuardCounterJikan.KIHON = "Ichibyo" :: An
-- 案の並び
GuardCounterJikan.ANS = { "Ichibyo", "Tanshuku" } :: { An }

-- 行動の長さを同じとみなす差（秒）
local NAGASA_EPSILON = 1e-3

local tanshukuTimeline: ActionState.Timeline? = nil

-- 案 an（省くと既定）の技のタイムライン。短縮案は既定の技の時間だけを替えたもの
function GuardCounterJikan.timelineOf(an: An?): ActionState.Timeline
	if an ~= "Tanshuku" then
		return Config.GuardCounter.Timeline
	end
	local cached = tanshukuTimeline
	if cached then
		return cached
	end
	local section = Config.GuardCounter.Tanshuku
	local timeline = table.clone(Config.GuardCounter.Timeline)
	timeline.Startup = section.Startup
	timeline.Active = section.Active
	timeline.Recovery = section.Recovery
	timeline.CancelFrom = section.CancelFrom
	tanshukuTimeline = timeline
	return timeline
end

-- 案の名前か
function GuardCounterJikan.isAn(value: unknown): boolean
	return type(value) == "string" and table.find(GuardCounterJikan.ANS, value :: An) ~= nil
end

-- 値 value（Attribute の中身）の案。案の名前でなければ既定
function GuardCounterJikan.anOf(value: unknown): An
	return if GuardCounterJikan.isAn(value) then value :: An else GuardCounterJikan.KIHON
end

-- 行動の長さ duration（ActionDuration）の案。どの案の長さでもなければ既定
function GuardCounterJikan.anOfDuration(duration: number?): An
	if duration ~= nil then
		for _, an in GuardCounterJikan.ANS do
			if math.abs(ActionState.duration(GuardCounterJikan.timelineOf(an)) - duration) <= NAGASA_EPSILON then
				return an
			end
		end
	end
	return GuardCounterJikan.KIHON
end

-- 案 an（省くと既定）の段階の区切り
function GuardCounterJikan.kugiriOf(an: An?): Kugiri
	local timeline = GuardCounterJikan.timelineOf(an)
	local furi = if an == "Tanshuku" then Config.GuardCounter.Tanshuku.Furidashi else Config.GuardCounter.Furidashi
	return {
		Tame = 0,
		Furi = furi,
		Hantei = timeline.Startup,
		Fukki = timeline.Startup + timeline.Active,
		Owari = ActionState.duration(timeline),
	}
end

-- 区切り kugiri の段階 dan の割合 wari（0 が始まり、1 が次の段階の始まり）の時刻。Owari は行動の終わりの時刻
function GuardCounterJikan.tokiOf(kugiri: Kugiri, dan: Dan, wari: number): number
	local kara = kugiri[dan]
	local made: number
	if dan == "Tame" then
		made = kugiri.Furi
	elseif dan == "Furi" then
		made = kugiri.Hantei
	elseif dan == "Hantei" then
		made = kugiri.Fukki
	else
		made = kugiri.Owari
	end
	return kara + (made - kara) * wari
end

-- 行動を始めてから keika 秒の段階。始まる前と終わった後は nil
function GuardCounterJikan.danOf(kugiri: Kugiri, keika: number): Dan?
	if keika < 0 or keika >= kugiri.Owari then
		return nil
	elseif keika < kugiri.Furi then
		return "Tame"
	elseif keika < kugiri.Hantei then
		return "Furi"
	elseif keika < kugiri.Fukki then
		return "Hantei"
	end
	return "Fukki"
end

-- タイムライン timeline の無敵の長さ（行動の開始からの秒）。判定の時刻の HogoAto 秒後まで
function GuardCounterJikan.mutekiOf(timeline: ActionState.Timeline): number
	return timeline.Startup + Config.GuardCounter.HogoAto
end

-- 行動を始めてから keika 秒が無敵の間か（始まりは含み、終わりは含まない）
function GuardCounterJikan.isMuteki(timeline: ActionState.Timeline, keika: number): boolean
	return keika >= 0 and keika < GuardCounterJikan.mutekiOf(timeline)
end

-- 次の反撃を出せる時刻（行動の開始からの秒）。技の全体の秒の Saihatsudo 秒後
function GuardCounterJikan.saihatsudoOf(timeline: ActionState.Timeline): number
	return ActionState.duration(timeline) + Config.GuardCounter.Saihatsudo
end

-- 案 an（省くと既定）の受付の判断に渡す値。Kankaku は反撃を始めてから次の反撃を出せるまでの秒
function GuardCounterJikan.paramsOf(an: An?): GuardCounter.Params
	local section = Config.GuardCounter
	return {
		Senko = section.Senko,
		Ato = section.Ato,
		Renda = section.Renda,
		Kankaku = GuardCounterJikan.saihatsudoOf(GuardCounterJikan.timelineOf(an)),
	}
end

-- 今の行動 action を打ち切るか。ukeru は戦闘の行動を受け付けている間か（イベントシーン・決着・リザルト・ロビーと待機中の人は false）。
-- 打ち切るのは反撃だけで、ほかの行動は今までどおり最後まで進める
function GuardCounterJikan.uchikiru(action: string?, ukeru: boolean): boolean
	return action == GuardCounter.ACTION and not ukeru
end

return GuardCounterJikan
