--!strict
-- 開始の会話の流し方の比較案（#87。#184 の PM判断 3 の比較で、本人の採用の前）。Roblox の API は使わない。
--
-- | 型 | 流し方 |
-- |---|---|
-- | Scene | 開始のイベントシーン（専用のカメラ・操作不可・スキップ可）で流し、戦闘の画面になった瞬間に、出撃しているキャラクターが戦闘中の台詞で一言言う（今の形） |
-- | Sento | イベントシーンを流さずにすぐ戦闘のフェーズへ入り、同じ行を戦闘中の台詞（画面の左下）で台本の順に1本ずつ流す。最後の行の後に、出撃しているキャラクターの一言を続ける |
--
-- - 既定は Config.luau の Kaishi 節の KaiwaKata。窓口の SetKaishiKaiwa が workspace の Attribute（KATA_ATTRIBUTE）に書いた名前で
--   替えて比べる（読むのはサーバーの StageService だけ。出撃したときに決め、その出撃の間は変えない）
-- - Sento で流す行の話者・表情・文は、開始のイベントシーンの台本（EventScenes.luau）の Serifu の手順をそのまま引く。文を写して
--   二重に持たないよう、Remotes.PlaySerifu には「シーン ID.台本の ID」（serifuIdOf。例 Iga1Start.S01）を台詞 ID として送り、
--   サーバーの SerifuService とクライアントの SerifuController が textOf で文を引く（Serifu.luau の表の ID はそのまま引ける）
-- - 出撃しているキャラクターの一言は、戦況の台詞の発火の表（SenkyoSerifu.luau）の Kaishi の行。Scene と同じ行を、同じ条件
--   （そのキャラクターで出撃した人がいるときだけ・1回・表の順）で選ぶ
-- - 1本ずつの間隔は、前の行を出しておく秒数（Serifu.battleTime。待ち 0 本として）。サーバーの SenkyoSerifuService が計画
--   （planOf）の時刻に合わせて1本ずつ送る（okuruOf。前の行を出しきる少し前に送り、クライアントの順番待ちに1本だけ並べる）ので、
--   開始の行を一度に積まず、順番待ちの上限（Config.luau の Serifu 節の BattleQueueMax）で落ちない。戦況のほかの台詞が間に
--   届くと、その台詞の分だけ後ろへずれる（順番は変わらない。最終離脱と討ち取りの台詞は前へ入る）
-- - 台本のカメラ・役者・鷹・待ちの手順と、出撃したプレイヤーが役者として話す行（話者が Player1〜）は、Sento では流さない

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
	-- 出撃しているキャラクターの一言なら、発火の表の行（送るときに、まだ出していないか・出撃しているかを確かめ直す）
	entry: SenkyoSerifu.Entry?,
}

local KaishiKaiwa = {}

-- 型を替える名前を書く workspace の Attribute の名前（窓口の SetKaishiKaiwa が書く）
KaishiKaiwa.KATA_ATTRIBUTE = "KaishiKaiwaKata"
KaishiKaiwa.kataNames = { "Scene", "Sento" }

-- シーン ID と台本の ID の間に置く文字（textOf の照合と合わせる。どちらの ID にも使わない文字）
local KUGIRI = "."

-- Attribute の値 name から型を返す。一覧に無い値（nil を含む）は既定
function KaishiKaiwa.kataOf(name: unknown): string
	return if table.find(KaishiKaiwa.kataNames, name :: any) then name :: string else Config.Kaishi.KaiwaKata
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

-- シーンの台本から、戦闘中の台詞で流せる行（台本の ID・キャラクター ID の話者・表情・文のある Serifu の手順）を台本の順に返す。
-- 出撃の条件のある手順は、sortied のキャラクターで出撃しているときだけ。戦闘の前なので、最終離脱した上忍はいないものとする
local function sceneStepsOf(sceneId: string, sortied: { [string]: boolean }): { EventScenes.Step }
	local scene = EventScenes.get(sceneId)
	if not scene then
		return {}
	end
	local result = {}
	for _, step in EventScenes.stepsOf(scene, { sortied = sortied, taijo = {} }) do
		local speaker = step.speaker
		if
			step.kind == "Serifu"
			and step.id
			and step.hyojo
			and step.text
			and step.text ~= ""
			and speaker
			and not EventScenes.playerIndexOf(speaker)
		then
			table.insert(result, step)
		end
	end
	return result
end

-- 型が Sento で、シーン sceneId に戦闘中の台詞で流せる行があれば、そのシーン ID（イベントシーンの代わりに戦闘の画面で流す）。
-- Scene のときと、シーンが無いか流せる行の無いときは nil（今までどおりに進める）
function KaishiKaiwa.sentoSceneOf(name: unknown, sceneId: string?): string?
	if sceneId == nil or KaishiKaiwa.kataOf(name) ~= "Sento" then
		return nil
	end
	return if #sceneStepsOf(sceneId, {}) > 0 then sceneId else nil
end

-- Sento の計画。シーン sceneId の台本の行を台本の順に並べ、その後に、ステージ stageId の発火の表の Kaishi の行のうち
-- sortied（出撃しているキャラクター ID）で出せる行を表の順に並べる。at は戦闘のフェーズの開始からの秒で、前の行までの
-- Serifu.battleTime（待ち 0 本）の和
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
		entry: SenkyoSerifu.Entry?
	)
		table.insert(result, { id = id, speaker = speaker, hyojo = hyojo, text = text, at = at, entry = entry })
		at += Serifu.battleTime(text)
	end
	for _, step in sceneStepsOf(sceneId, shutsugeki) do
		tasu(
			KaishiKaiwa.serifuIdOf(sceneId, step.id :: string),
			step.speaker :: string,
			step.hyojo :: RemoteSchema.Hyojo,
			step.text :: string
		)
	end
	local kaishi: SenkyoSerifu.Henka = { kikkake = "Kaishi" }
	for _, entry in SenkyoSerifu.pick(SenkyoSerifu.nagareruOf(stageId), kaishi, {}, shutsugeki) do
		local text = Serifu.textOf(entry.id)
		if text then
			tasu(entry.id, entry.speaker, entry.hyojo, text, entry)
		end
	end
	return result
end

-- 計画の時刻 at の行を、サーバーが送る時刻（戦闘のフェーズの開始からの秒）。前の行を出しきる時刻より
-- Config.luau の Kaishi 節の SentoSakiokuri だけ早い。最初の行は戦闘のフェーズを始めたとき
function KaishiKaiwa.okuruOf(at: number): number
	return math.max(at - Config.Kaishi.SentoSakiokuri, 0)
end

-- 計画の最後の行を出しきる時刻（戦闘のフェーズの開始からの秒）。行が無ければ 0
function KaishiKaiwa.nagasaOf(plan: { Line }): number
	local saigo = plan[#plan]
	return if saigo then saigo.at + Serifu.battleTime(saigo.text) else 0
end

return KaishiKaiwa
