--!strict
-- 開始の会話の流し方（#87）。Roblox の API は使わない。伊賀第1ステージの通常出撃は Sento（#87 の PM判断 2026-11-10。本人
-- 「伊賀ステージ開始時、カルマとアウンの会話は戦闘開始時にやってほしい。特別なシーンいらない。はやても戦場でやってほしい。」）
--
-- | 型 | 流し方 |
-- |---|---|
-- | Scene | 開始のイベントシーン（専用のカメラ・操作不可・スキップ可）で流し、戦闘の画面になった瞬間に、出撃しているキャラクターが戦闘中の台詞で一言言う |
-- | Sento | イベントシーンを流さずにすぐ戦闘のフェーズへ入り、同じ行を戦闘中の台詞（画面の上部の会話の枠）で台本の順に1本ずつ流す。最後の行の後に、出撃しているキャラクターの一言（発火の表に Kaishi の行があるステージだけ。伊賀第1ステージには無い）を続ける |
--
-- - 既定は Config.luau の Kaishi 節。ステージごとの既定（StageKata。伊賀第1ステージ Iga1 は Sento）があればその型、無ければ
--   全体の既定（KaiwaKata。Scene）。同じ台本を使う試験用のステージ（Iga1Gundan）は全体の既定のまま（kiteiOf）
-- - 窓口の SetKaishiKaiwa が workspace の Attribute（KATA_ATTRIBUTE）に書いた名前は、どのステージの既定よりも先に使う
--   （試験用の入口。KITEI を指定すると Attribute を消して既定へ戻す）。読むのはサーバーの StageService だけで、出撃したときに
--   決め、その出撃の間は変えない
-- - Sento で流す行の話者・表情・文は、開始のイベントシーンの台本（EventScenes.luau）の Serifu の手順をそのまま引く。文を写して
--   二重に持たないよう、Remotes.PlaySerifu には「シーン ID.台本の ID」（serifuIdOf。例 Iga1Start.S01）を台詞 ID として送り、
--   サーバーの SerifuService とクライアントの SerifuController が textOf で文を引く（Serifu.luau の表の ID はそのまま引ける）
-- - 出撃しているキャラクターの一言は、戦況の台詞の発火の表（SenkyoSerifu.luau）の Kaishi の行。Scene と同じ行を、同じ条件
--   （そのキャラクターで出撃した人がいるときだけ・1回・表の順）で選ぶ
-- - 1本ずつの間隔は、前の行を出しておく秒数（Serifu.battleTime。待ち 0 本として）。サーバーの SenkyoSerifuService が計画
--   （planOf）の時刻に合わせて1本ずつ送る（okuruOf。前の行を出しきる少し前に送り、クライアントの順番待ちに1本だけ並べる）ので、
--   開始の行を一度に積まず、順番待ちの上限（Config.luau の Serifu 節の BattleQueueMax）で落ちない。戦況のほかの台詞が間に
--   届くと、その台詞の分だけ後ろへずれる（順番は変わらない。最終離脱と討ち取りの台詞は前へ入る）
-- - 台本のカメラ・役者・鷹の手順と、出撃したプレイヤーが役者として話す行（話者が Player1〜）は、Sento では流さない
-- - 台本の待ち（Wait）は、sento の印のあるものだけ Sento でも空ける（伊賀第1ステージの S04 の後の 2 秒。#184 の PM判断
--   2026-11-12 17:51。秒数は Config.luau の Kaishi 節）。前の行を出しきってから待ちの秒数だけ枠を空け、次の行はその時刻に送る
--   （先送りしない。先に並べると待ちが消える）。最初の行の前と最後の行の後の待ちは数えない。待ちは次の行を送る前の
--   サーバーの待ちなので、戦闘のフェーズを抜けるか出撃し直すと残らない（SenkyoSerifuService が出撃の番号で見分ける）。
--   開始のイベントシーン（Scene）をスキップしたときも、シーンごと終わるので残らない
-- - 計画の時刻（Line.at・okuruOf・nagasaOf の「戦闘のフェーズの開始からの秒」）の起点は、サーバーが開始の行を送り始めた時。
--   SenkyoSerifuService は、戦闘のフェーズを始めた後、出撃の幕開け（#358。出撃メンバーの誰かの画面が戦場を映し始めたか、
--   上限の秒。StageService.makuakeMatsu）を待ってから送り始めるので、実際の時刻は待った秒だけ後ろへずれる（行の間隔と順は
--   変わらない）。Scene の開始のイベントシーンも、StageService が同じ合図を待ってから流す

local Config = require("./Config")
local EventScenes = require("./EventScenes")
local RemoteSchema = require("./RemoteSchema")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")

-- 戦闘中の台詞で流す1行
export type Line = {
	-- Remotes.PlaySerifu で送る台詞 ID（シーンの行は serifuIdOf、出撃しているキャラクターの一言は Serifu.luau の表の ID）
	id: string,
	-- 話者のキャラクター ID と表情
	speaker: string,
	hyojo: RemoteSchema.Hyojo,
	text: string,
	-- 画面に出る時刻（戦闘のフェーズの開始からの秒。ほかの台詞が間に入らないとき）
	at: number,
	-- 前の行を出しきってから、この行を出すまで空ける秒数（台本の sento の印のある Wait。無ければ 0）
	machi: number,
	-- 出撃しているキャラクターの一言なら、発火の表の行（送るときに、まだ出していないか・出撃しているかを確かめ直す）
	entry: SenkyoSerifu.Entry?,
}

local KaishiKaiwa = {}

-- 型を替える名前を書く workspace の Attribute の名前（窓口の SetKaishiKaiwa が書く）
KaishiKaiwa.KATA_ATTRIBUTE = "KaishiKaiwaKata"
KaishiKaiwa.kataNames = { "Scene", "Sento" }
-- 窓口で、上書きをやめて既定へ戻す指定の名前（型の名前ではない）
KaishiKaiwa.KITEI = "Kitei"

-- シーン ID と台本の ID の間に置く文字（textOf の照合と合わせる。どちらの ID にも使わない文字。この形の ID は物語の行で、
-- 待ちが重なっても早送りしない。Serifu.isMonogatari）
local KUGIRI = Serifu.SCENE_KUGIRI

-- ステージ stageId の既定の型。ステージごとの既定があればその型、無いステージ（nil を含む）は全体の既定
function KaishiKaiwa.kiteiOf(stageId: string?): string
	local kata = if stageId then Config.Kaishi.StageKata[stageId] else nil
	return if kata and table.find(KaishiKaiwa.kataNames, kata) then kata else Config.Kaishi.KaiwaKata
end

-- Attribute の値 name が窓口の上書きなら、その型。一覧に無い値（nil を含む）は上書きなしで nil
function KaishiKaiwa.uwagakiOf(name: unknown): string?
	return if table.find(KaishiKaiwa.kataNames, name :: any) then name :: string else nil
end

-- Attribute の値 name とステージ stageId から型を返す。窓口の上書きがあればその型、無ければそのステージの既定
function KaishiKaiwa.kataOf(name: unknown, stageId: string?): string
	return KaishiKaiwa.uwagakiOf(name) or KaishiKaiwa.kiteiOf(stageId)
end

-- 既定の一覧を読む文（窓口が返す）。ステージごとの既定をステージ ID の順に並べ、最後に全体の既定。例「Iga1 は Sento、ほかは Scene」
function KaishiKaiwa.kiteiNoSetsumei(): string
	local ids = {}
	for id in Config.Kaishi.StageKata do
		table.insert(ids, id)
	end
	table.sort(ids)
	local parts = {}
	for _, id in ids do
		table.insert(parts, `{id} は {KaishiKaiwa.kiteiOf(id)}`)
	end
	table.insert(parts, `ほかは {Config.Kaishi.KaiwaKata}`)
	return table.concat(parts, "、")
end

-- シーンの台本の行を戦闘中の台詞で送るときの台詞 ID
function KaishiKaiwa.serifuIdOf(sceneId: string, stepId: string): string
	return `{sceneId}{KUGIRI}{stepId}`
end

-- 台詞 ID の文。Serifu.luau の表の ID はその文、serifuIdOf の ID はシーンの台本のその行の文。どちらにも無ければ nil
function KaishiKaiwa.textOf(id: string): string?
	local text = Serifu.textOf(id)
	if text then
		return text
	end
	local sceneId, stepId = string.match(id, "^([^.]+)%.([^.]+)$")
	local scene = EventScenes.get(sceneId)
	for _, step in (if scene then scene.steps else nil) or {} do
		if step.kind == "Serifu" and step.id == stepId then
			return step.text
		end
	end
	return nil
end

-- 戦闘中の台詞で流すシーンの台本の1行と、前の行を出しきってからこの行までに空ける秒数
type SceneGyo = { step: EventScenes.Step, machi: number }

-- シーンの台本から、戦闘中の台詞で流せる行（台本の ID・キャラクター ID の話者・表情・文のある Serifu の手順）を台本の順に返す。
-- 出撃の条件のある手順は、sortied のキャラクターで出撃しているときだけ。戦闘の前なので、最終離脱した上忍はいないものとする。
-- 行の間の sento の印のある Wait は、次の行の machi に足す（最初の行の前と最後の行の後は数えない）
local function sceneStepsOf(sceneId: string, sortied: { [string]: boolean }): { SceneGyo }
	local scene = EventScenes.get(sceneId)
	if not scene then
		return {}
	end
	local result: { SceneGyo } = {}
	local machi = 0
	for _, step in EventScenes.stepsOf(scene, { sortied = sortied, taijo = {} }) do
		local speaker = step.speaker
		if step.kind == "Wait" and step.sento and #result > 0 then
			machi += math.max(step.time or 0, 0)
		elseif
			step.kind == "Serifu"
			and step.id
			and step.hyojo
			and step.text
			and step.text ~= ""
			and speaker
			and not EventScenes.playerIndexOf(speaker)
		then
			table.insert(result, { step = step, machi = machi })
			machi = 0
		end
	end
	return result
end

-- ステージ stageId の型（kataOf）が Sento で、シーン sceneId に戦闘中の台詞で流せる行があれば、そのシーン ID（イベントシーンの
-- 代わりに戦闘の画面で流す）。Scene のときと、シーンが無いか流せる行の無いときは nil（イベントシーンのあるステージはシーンを流す）
function KaishiKaiwa.sentoSceneOf(name: unknown, sceneId: string?, stageId: string?): string?
	if sceneId == nil or KaishiKaiwa.kataOf(name, stageId) ~= "Sento" then
		return nil
	end
	return if #sceneStepsOf(sceneId, {}) > 0 then sceneId else nil
end

-- Sento の計画。シーン sceneId の台本の行を台本の順に並べ、その後に、ステージ stageId の発火の表の Kaishi の行のうち
-- sortied（出撃しているキャラクター ID）で出せる行を表の順に並べる。at は戦闘のフェーズの開始からの秒で、前の行までの
-- Serifu.battleTime（待ち 0 本）と、その行までの台本の待ち（machi）の和
function KaishiKaiwa.planOf(sceneId: string, stageId: string?, sortied: { string }): { Line }
	local shutsugeki: { [string]: boolean } = {}
	for _, id in sortied do
		shutsugeki[id] = true
	end
	local result: { Line } = {}
	local at = 0
	local function tasu(
		id: string,
		speaker: string,
		hyojo: RemoteSchema.Hyojo,
		text: string,
		machi: number,
		entry: SenkyoSerifu.Entry?
	)
		at += machi
		table.insert(
			result,
			{ id = id, speaker = speaker, hyojo = hyojo, text = text, at = at, machi = machi, entry = entry }
		)
		at += Serifu.battleTime(text)
	end
	for _, gyo in sceneStepsOf(sceneId, shutsugeki) do
		local step = gyo.step
		tasu(
			KaishiKaiwa.serifuIdOf(sceneId, step.id :: string),
			step.speaker :: string,
			step.hyojo :: RemoteSchema.Hyojo,
			step.text :: string,
			gyo.machi
		)
	end
	local kaishi: SenkyoSerifu.Henka = { kikkake = "Kaishi" }
	for _, entry in SenkyoSerifu.pick(SenkyoSerifu.nagareruOf(stageId), kaishi, {}, shutsugeki) do
		local text = Serifu.textOf(entry.id)
		if text then
			tasu(entry.id, entry.speaker, entry.hyojo, text, 0, entry)
		end
	end
	return result
end

-- 計画の時刻 at の行を、サーバーが送る時刻（戦闘のフェーズの開始からの秒）。前の行を出しきる時刻より
-- Config.luau の Kaishi 節の SentoSakiokuri だけ早い。最初の行は戦闘のフェーズを始めたとき。machi（その行の前の台本の
-- 待ち。Line の machi）があれば先送りせず、出る時刻に送る（先に並べると、前の行を出しきってすぐ出て待ちが消える）
function KaishiKaiwa.okuruOf(at: number, machi: number?): number
	if (machi or 0) > 0 then
		return at
	end
	return math.max(at - Config.Kaishi.SentoSakiokuri, 0)
end

-- 計画の最後の行を出しきる時刻（戦闘のフェーズの開始からの秒）。行が無ければ 0
function KaishiKaiwa.nagasaOf(plan: { Line }): number
	local saigo = plan[#plan]
	return if saigo then saigo.at + Serifu.battleTime(saigo.text) else 0
end

return KaishiKaiwa
