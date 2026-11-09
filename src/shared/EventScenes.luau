--!strict
-- イベントシーンの定義表。ID と台本（カメラ、役者の出し入れと移動、台詞、待ち）を持つ。
-- ステージの前後にどのシーンを流すかは Stages.luau の eventScenes にある。
-- 長さが過ぎるか、シーンを見ている出撃メンバー全員がスキップを押すと、サーバーが次のフェーズへ進める。
-- 試験用のシーン（shiken）はストーリーのステージに登録せず、窓口の StartEventScene で流す。
-- Roblox の API は使わない。
--
-- 台本は手順を順に並べる。手順の始まる時刻は schedule が決め、全クライアントが同じ時刻に同じ手順を始める。
--
-- | 手順 | 中身 | 次の手順を待たせる秒数 |
-- |---|---|---|
-- | Camera | 目印のショット（shot）へカメラを動かす。time 秒かけて動かし、省くと切り替える | 0 |
-- | Appear | 役者（yakusha）を目印の立ち位置に出す | 0 |
-- | Exit | 役者を下げる | 0 |
-- | Move | 役者を、立ち位置から見て右へ x・前へ z スタッドの位置へ time 秒で歩かせる | 0 |
-- | Serifu | 会話窓に話者（speaker）・表情（hyojo）・文（text）を出す | 文を送るまで（Serifu.lineTime） |
-- | Wait | 待つ | time |
-- | Narukami | 鷹ナルカミを役者（yakusha）の腕に止める（dousa = Tomaru）か、太陽の方へ飛び立たせる（Tobitatsu）。#184 | 0 |
--
-- - 役者の名前は、NPC はキャラクター ID、出撃したプレイヤーは出撃した順に Player1〜Player4（ADR 0006 の目印の名前）
-- - 位置とカメラの向きは、区画の目印（<区画>.Mejirushi.EventScene.<シーン ID> の Camera と Yakusha）から引く
-- - 台本に出る役者のうち出撃した人数より後ろのプレイヤーは出さず、その台詞は会話窓に出さない
-- - 手順に shutsugeki・zaisen・taijo を置くと、出撃しているキャラクターと最終離脱した上忍（Joken）で流すかが決まる（#184）。
--   流さない手順は時刻にも数えない。サーバーが Joken を決めて PlayEventScene に添え、全クライアントが同じ順で進める
-- - shotBasho・yakushaBasho は、目印がまだ無いショットと役者を、指定の拠点のそばに出す（目印があれば目印が先。#184）

local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")

export type StepKind = "Camera" | "Appear" | "Exit" | "Move" | "Serifu" | "Wait" | "Narukami"

export type Step = {
	kind: StepKind,
	-- Camera のショットの名前（目印の Camera の下のパーツの名前）
	shot: string?,
	-- Appear・Exit・Move の役者の名前
	yakusha: string?,
	-- Move で歩く先。役者の立ち位置から見て右へ x、前へ z スタッド
	x: number?,
	z: number?,
	-- Camera と Move にかける秒数、Wait で待つ秒数
	time: number?,
	-- Serifu の話者（役者の名前）・表情・文
	speaker: string?,
	hyojo: RemoteSchema.Hyojo?,
	text: string?,
	-- Narukami の動作
	dousa: ("Tomaru" | "Tobitatsu")?,
	-- 台本の ID（docs/story のシーンの表の行。EventScenes.spec が照合する）
	id: string?,
	-- このキャラクターで出撃している人がいるときだけ流す
	shutsugeki: string?,
	-- この上忍が最終離脱していないときだけ流す
	zaisen: string?,
	-- この上忍が最終離脱した後だけ流す
	taijo: string?,
}

-- 手順を流すかを決める条件。サーバーが決めて PlayEventScene に添える
export type Joken = {
	-- 出撃しているキャラクター ID
	sortied: { [string]: boolean },
	-- 最終離脱した上忍のキャラクター ID
	taijo: { [string]: boolean },
}

export type EventScene = {
	id: string,
	-- 長さ（秒）。省くと台本の長さ（lengthOf）
	duration: number?,
	-- 試験用のシーンか
	shiken: boolean?,
	-- 台本。無ければ何も映さず、長さだけ流す
	steps: { Step }?,
	-- 目印の無いショットを映す拠点（ショットの名前から拠点 ID を引く）
	shotBasho: { [string]: string }?,
	-- 目印の無い役者を出す拠点（役者の名前から拠点 ID を引く）
	yakushaBasho: { [string]: string }?,
}

-- 始める時刻（シーンの開始からの秒）を付けた手順
export type Scheduled = {
	step: Step,
	at: number,
}

local EventScenes = {}

-- 出撃したプレイヤーの役者の名前の頭
local PLAYER_PREFIX = "Player"
-- 台本の無いシーンの長さ（秒）
local DEFAULT_DURATION = 5

EventScenes.stepKinds = { "Camera", "Appear", "Exit", "Move", "Serifu", "Wait", "Narukami" } :: { StepKind }

local definitions: { [string]: EventScene } = {
	-- 伊賀第1ステージの開始（#184。本人の台本 docs/story/iga-1.md の S 行）。目印と蔵が置かれるまでカメラと役者は拠点のそばに出す
	Iga1Start = {
		id = "Iga1Start",
		shotBasho = { Honjin = "FumaHonjin", Fumoto = "Fumoto", IgaHonjin = "IgaHonjin" },
		yakushaBasho = { Aun = "FumaHonjin", Karma = "FumaHonjin", Hayate = "IgaHonjin" },
		steps = {
			{ kind = "Camera", shot = "Honjin" },
			{ kind = "Appear", yakusha = "Aun" },
			{ kind = "Appear", yakusha = "Karma" },
			{
				kind = "Serifu",
				id = "S01",
				speaker = "Karma",
				hyojo = "Tsujo",
				text = "アウン様、アトザ様のお許しはまだです。絵巻の件も噂にすぎません",
			},
			{
				kind = "Serifu",
				id = "S02",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "兄者に言えば止められる。滅びの術の絵巻だぞ、伊賀が奪ったに決まってる！",
			},
			{
				kind = "Serifu",
				id = "S03",
				speaker = "Karma",
				hyojo = "Tsujo",
				text = "…承知しました。この戦の罪は、私が数えておきましょう",
			},
			{
				kind = "Serifu",
				id = "S04",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "全軍、下りろ！ 蔵という蔵を開けて、絵巻を探せ！",
			},
			{ kind = "Camera", shot = "Fumoto", time = 1.2 },
			{ kind = "Wait", time = 2 },
			{ kind = "Camera", shot = "IgaHonjin" },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Narukami", yakusha = "Hayate", dousa = "Tomaru" },
			{
				kind = "Serifu",
				id = "S05",
				speaker = "Hayate",
				hyojo = "Odoroki",
				text = "風魔が蔵ばかり開けている…？",
			},
			{
				kind = "Serifu",
				id = "S06",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "聞け、伊賀の者ども！ 風魔の絵巻を返しやがれ！",
			},
			{
				kind = "Serifu",
				id = "S07",
				shutsugeki = "Jin",
				speaker = "Jin",
				hyojo = "Tsujo",
				text = "絵巻が動いたか。…嫌な風だ",
			},
			{
				kind = "Serifu",
				id = "S08",
				shutsugeki = "Torika",
				speaker = "Torika",
				hyojo = "Tsujo",
				text = "言いがかりで里の花を踏むなら、毒でお返しします",
			},
			{
				kind = "Serifu",
				id = "S09",
				shutsugeki = "Sekishusai",
				speaker = "Sekishusai",
				hyojo = "Tsujo",
				text = "覚えのない喧嘩か。得物を取り上げてから、話を聞こう",
			},
			{
				kind = "Serifu",
				id = "S10",
				shutsugeki = "KanaOni",
				speaker = "KanaOni",
				hyojo = "Ikari",
				text = "ぉぉぉ…！ こんな朝早くに起こすなんて、お肌に悪いじゃない",
			},
			{
				kind = "Serifu",
				id = "S11",
				speaker = "Hayate",
				hyojo = "Ikari",
				text = "言いがかりだ。だが、口で止まる兵ではない。伊賀の忍よ、出撃せよ！",
			},
		},
	},
	-- 伊賀第1ステージの勝利（敵本陣の陥落かアトザの撃破。#184。台本の E 行）
	Iga1Victory = {
		id = "Iga1Victory",
		shotBasho = { Honjin = "FumaHonjin" },
		yakushaBasho = { Atoza = "FumaHonjin", Hayate = "FumaHonjin" },
		steps = {
			{ kind = "Camera", shot = "Honjin" },
			{ kind = "Appear", yakusha = "Atoza" },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Narukami", yakusha = "Hayate", dousa = "Tomaru" },
			{
				kind = "Serifu",
				id = "E01",
				speaker = "Atoza",
				hyojo = "Kumon",
				text = "ここまでか…。全軍、峠の向こうまで引け！",
			},
			{
				kind = "Serifu",
				id = "E02",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "追うな。…風魔の首領、伊賀は絵巻を奪っていない",
			},
			{
				kind = "Serifu",
				id = "E03",
				speaker = "Atoza",
				hyojo = "Tsujo",
				text = "だろうな。弟の不始末の借りは、いずれ返す",
			},
			{
				kind = "Serifu",
				id = "E04",
				shutsugeki = "Jin",
				speaker = "Jin",
				hyojo = "Tsujo",
				text = "奪われた一巻か。…分けるだけでは足りなかったか",
			},
			{
				kind = "Serifu",
				id = "E05",
				shutsugeki = "Torika",
				speaker = "Torika",
				hyojo = "Tsujo",
				text = "里の花は守れました。…絵巻の行方は、気がかりですね",
			},
			{
				kind = "Serifu",
				id = "E06",
				shutsugeki = "Sekishusai",
				speaker = "Sekishusai",
				hyojo = "Tsujo",
				text = "勝って兜の緒を締めよ、だ",
			},
			{
				kind = "Serifu",
				id = "E07",
				shutsugeki = "KanaOni",
				speaker = "KanaOni",
				hyojo = "Yorokobi",
				text = "あの棍棒、いい鉄ですね…♡ ちゃんと打ち直してあげたい",
			},
			{
				kind = "Serifu",
				id = "E08",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "奪った者は別にいる。ナルカミ、飛べ",
			},
			{ kind = "Narukami", yakusha = "Hayate", dousa = "Tobitatsu" },
			{ kind = "Wait", time = 2.5 },
		},
	},
	-- 伊賀第1ステージの敗北（味方本陣の陥落かハヤテの撃破。#184。台本の L 行）。アウンの生死で次の言葉が分かれる
	Iga1Defeat = {
		id = "Iga1Defeat",
		shotBasho = { IgaHonjin = "IgaHonjin" },
		yakushaBasho = { Hayate = "IgaHonjin", Aun = "IgaHonjin", Atoza = "IgaHonjin" },
		steps = {
			{ kind = "Camera", shot = "IgaHonjin" },
			{ kind = "Appear", yakusha = "Hayate" },
			{
				kind = "Serifu",
				id = "L01",
				speaker = "Hayate",
				hyojo = "Kumon",
				text = "無念…。皆、里まで退け…",
			},
			{ kind = "Appear", yakusha = "Aun", zaisen = "Aun" },
			{
				kind = "Serifu",
				id = "L02",
				zaisen = "Aun",
				speaker = "Aun",
				hyojo = "Ikari",
				text = "どの蔵にもねえ…？ そんなはずがあるか！",
			},
			{ kind = "Appear", yakusha = "Atoza", taijo = "Aun" },
			{
				kind = "Serifu",
				id = "L03",
				taijo = "Aun",
				speaker = "Atoza",
				hyojo = "Tsujo",
				text = "勝っても絵巻は戻らん。…帰るぞ",
			},
			{ kind = "Wait", time = 1.5 },
		},
	},
	-- 試験用のシーン。試験用ステージ（Test）の区画で、カメラの切り替えと移動、役者の出し入れと移動、
	-- NPC と出撃したプレイヤーの台詞を確かめる。目印の位置は Haichi.luau の試験用ステージにある
	Shiken = {
		id = "Shiken",
		shiken = true,
		steps = {
			{ kind = "Camera", shot = "Zenkei" },
			{ kind = "Appear", yakusha = "Hayate" },
			{ kind = "Appear", yakusha = "Player1" },
			{ kind = "Appear", yakusha = "ShikenJonin1" },
			{ kind = "Wait", time = 1.5 },
			{ kind = "Camera", shot = "Hayate", time = 1.5 },
			{
				kind = "Serifu",
				speaker = "Hayate",
				hyojo = "Tsujo",
				text = "試験の寸劇を始める。カメラと役者の動きを確かめる。",
			},
			{ kind = "Camera", shot = "Teki", time = 1 },
			{ kind = "Move", yakusha = "ShikenJonin1", x = 0, z = 12, time = 2.5 },
			{ kind = "Wait", time = 2.5 },
			{
				kind = "Serifu",
				speaker = "ShikenJonin1",
				hyojo = "Ikari",
				text = "風魔の試験の上忍、参る！",
			},
			{ kind = "Camera", shot = "Player", time = 1 },
			{
				kind = "Serifu",
				speaker = "Player1",
				hyojo = "Tsujo",
				text = "出撃した一人目も役者になる。",
			},
			{ kind = "Exit", yakusha = "ShikenJonin1" },
			{ kind = "Camera", shot = "Zenkei", time = 1.5 },
			{ kind = "Wait", time = 2 },
		},
	},
}

EventScenes.definitions = definitions

-- シーンの定義。ID が nil か定義が無ければ nil
function EventScenes.get(id: string?): EventScene?
	if id == nil then
		return nil
	end
	return definitions[id]
end

-- 出撃した順番（1から）のプレイヤーの役者の名前
function EventScenes.playerYakusha(index: number): string
	return `{PLAYER_PREFIX}{index}`
end

-- プレイヤーの役者の名前なら出撃した順番、NPC の名前なら nil
function EventScenes.playerIndexOf(name: string): number?
	local digits = string.match(name, `^{PLAYER_PREFIX}([1-9]%d*)$`)
	return if digits then tonumber(digits) else nil
end

-- 手順が始まってから、その手順の動きや台詞が終わるまでの秒数
local function spanOf(step: Step): number
	if step.kind == "Serifu" then
		return Serifu.lineTime(step.text or "")
	elseif step.kind == "Wait" or step.kind == "Camera" or step.kind == "Move" then
		return math.max(step.time or 0, 0)
	end
	return 0
end

-- 手順が次の手順を待たせる秒数
local function holdOf(step: Step): number
	if step.kind == "Serifu" or step.kind == "Wait" then
		return spanOf(step)
	end
	return 0
end

-- 条件 joken で流す手順か（joken を省くと、出撃の条件と taijo の手順は流さず、zaisen の手順は流す）
local function nagasu(step: Step, joken: Joken?): boolean
	local sortied = if joken then joken.sortied else {}
	local taijo = if joken then joken.taijo else {}
	if step.shutsugeki and not sortied[step.shutsugeki] then
		return false
	end
	if step.zaisen and taijo[step.zaisen] then
		return false
	end
	if step.taijo and not taijo[step.taijo] then
		return false
	end
	return true
end

-- 条件 joken で流す手順
function EventScenes.stepsOf(scene: EventScene, joken: Joken?): { Step }
	local result = {}
	for _, step in scene.steps or {} do
		if nagasu(step, joken) then
			table.insert(result, step)
		end
	end
	return result
end

-- 台本の手順を、始める時刻（シーンの開始からの秒）とともに順に並べる
function EventScenes.schedule(scene: EventScene, joken: Joken?): { Scheduled }
	local result: { Scheduled } = {}
	local at = 0
	for _, step in EventScenes.stepsOf(scene, joken) do
		table.insert(result, { step = step, at = at })
		at += holdOf(step)
	end
	return result
end

-- 台本が終わるまでの秒数。どの手順の動きと台詞も終わる時刻
function EventScenes.lengthOf(scene: EventScene, joken: Joken?): number
	local length = 0
	for _, item in EventScenes.schedule(scene, joken) do
		length = math.max(length, item.at + spanOf(item.step))
	end
	return length
end

-- サーバーがシーンを流す長さ（秒）。duration があればそれ、無ければ台本の長さ（台本も無ければ既定の秒数）
function EventScenes.durationOf(scene: EventScene, joken: Joken?): number
	if scene.duration then
		return scene.duration
	end
	if scene.steps then
		return EventScenes.lengthOf(scene, joken)
	end
	return DEFAULT_DURATION
end

-- 台本で姿を出す役者の名前（初めて出る順）。台詞だけの話者は入れない
function EventScenes.yakushaOf(scene: EventScene, joken: Joken?): { string }
	local result = {}
	for _, step in EventScenes.stepsOf(scene, joken) do
		local name = step.yakusha
		if name and not table.find(result, name) then
			table.insert(result, name)
		end
	end
	return result
end

-- 台本が使うカメラのショットの名前（初めて使う順）
function EventScenes.shotsOf(scene: EventScene): { string }
	local result = {}
	for _, step in scene.steps or {} do
		if step.kind == "Camera" and step.shot and not table.find(result, step.shot) then
			table.insert(result, step.shot)
		end
	end
	return result
end

-- 台本の誤りを並べる。誤りが無ければ空
function EventScenes.check(scene: EventScene): { string }
	local problems = {}
	local appeared: { [string]: boolean } = {}
	for index, step in scene.steps or {} do
		local where = `{scene.id} の {index} 番目の {step.kind}`
		if not table.find(EventScenes.stepKinds, step.kind) then
			table.insert(problems, `{where} は手順の種類に無い`)
		elseif step.kind == "Camera" then
			if not step.shot then
				table.insert(problems, `{where} にショットが無い`)
			end
		elseif step.kind == "Appear" or step.kind == "Exit" or step.kind == "Move" then
			local name = step.yakusha
			if not name then
				table.insert(problems, `{where} に役者が無い`)
			elseif step.kind == "Appear" then
				appeared[name] = true
			elseif not appeared[name] then
				table.insert(problems, `{where} の役者 {name} は出ていない`)
			elseif step.kind == "Exit" then
				appeared[name] = nil
			end
			if step.kind == "Move" and (step.x == nil or step.z == nil or (step.time or 0) <= 0) then
				table.insert(problems, `{where} に歩く先か秒数が無い`)
			end
		elseif step.kind == "Serifu" then
			if not step.speaker or not step.text or #step.text == 0 then
				table.insert(problems, `{where} に話者か文が無い`)
			end
			if not table.find(RemoteSchema.hyojo, step.hyojo :: any) then
				table.insert(problems, `{where} の表情 {tostring(step.hyojo)} は無い`)
			end
		elseif step.kind == "Wait" then
			if (step.time or 0) <= 0 then
				table.insert(problems, `{where} に秒数が無い`)
			end
		end
	end
	return problems
end

return EventScenes
