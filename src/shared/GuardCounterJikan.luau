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
-- - 判定の扇は武器種ごとに上書きできる（#428。Config の GuardCounter 節の Hantei）。形を引く口は hanteiOf の1つで、技のタイムライン
--   （timelineOf の bukishu）も同じ形を使う。サーバーの判定・敵のガードの機会・クライアントの返しの弧・前へ出す効果は、どれもここから
--   引く（Config の Timeline の判定の形を直に読まない）。上書きの無い武器種は、共通の表そのものを返す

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
-- 武器種ごとに上書きした判定の列と、それを入れたタイムライン（案と武器種ごと）。Config の表は書き換えない
local bukishuHits: { [string]: { Config.HitDef } } = {}
local bukishuTimelines: { [string]: ActionState.Timeline } = {}

-- 武器種で共通の判定の列
local function kyotsuHits(): { Config.HitDef }
	return Config.GuardCounter.Timeline.Hits :: { Config.HitDef }
end

-- 武器種 bukishu の判定の列。上書きの無い武器種（と省いたとき）は nil（共通の列を使う）。上書きは判定ごとの形の写しに重ねる
local function hitsOf(bukishu: string?): { Config.HitDef }?
	local kae = if bukishu then Config.GuardCounter.Hantei[bukishu] else nil
	if not bukishu or not kae then
		return nil
	end
	local cached = bukishuHits[bukishu]
	if cached then
		return cached
	end
	local hits: { Config.HitDef } = {}
	for index, moto in kyotsuHits() do
		local hit = table.clone(moto)
		local shape = table.clone(moto.Shape)
		shape.Radius = kae.Radius or shape.Radius
		shape.Angle = kae.Angle or shape.Angle
		hit.Shape = shape
		hits[index] = hit
	end
	bukishuHits[bukishu] = hits
	return hits
end

-- 案 an（省くと既定）の、武器種で共通の技のタイムライン。短縮案は既定の技の時間だけを替えたもの
local function kyotsuTimeline(an: An?): ActionState.Timeline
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

-- 武器種 bukishu の反撃の判定の形（最初の判定。#428）。Config の Hantei に書いた欄だけを共通の形に重ねたもので、省くか、表に無い
-- 武器種は共通の形そのもの（同じ表）。判定と見た目は、どちらもここから形を引く
function GuardCounterJikan.hanteiOf(bukishu: string?): Config.ShapeDef
	return (hitsOf(bukishu) or kyotsuHits())[1].Shape
end

-- 案 an（省くと既定）・武器種 bukishu の技のタイムライン。時間は案で決まり、判定の形は武器種で決まる（hanteiOf と同じ形）。
-- 武器種を省くか、上書きの無い武器種は、共通のタイムラインそのもの（同じ表）
function GuardCounterJikan.timelineOf(an: An?, bukishu: string?): ActionState.Timeline
	local kyotsu = kyotsuTimeline(an)
	local hits = hitsOf(bukishu)
	if not bukishu or not hits then
		return kyotsu
	end
	local kagi = `{if an == "Tanshuku" then an else "Ichibyo"}:{bukishu}`
	local cached = bukishuTimelines[kagi]
	if cached then
		return cached
	end
	local timeline = table.clone(kyotsu)
	timeline.Hits = hits
	bukishuTimelines[kagi] = timeline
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
