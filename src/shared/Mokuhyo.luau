--!strict
-- 目標の指示（#184 の PM判断 2026-11-11。本人の確定原稿の「アウンを撃破せよ！」「アトザを撃破せよ！」）。
-- 文字の表示・効果音・対象の将のミニマップの位置の丸い強調を一組で1回出す。表と、出すか・1回だけか・片付けるかの判断を
-- 持つ。Roblox の API は使わない。数値は Config.luau の Mokuhyo 節、文は Serifu.luau の表（ID は下の表の id）。
--
-- | kikkake | 出すとき |
-- |---|---|
-- | Kaishi | 戦闘のフェーズの始まりの会話（開始の会話と出撃しているキャラクターの行）を送り終えた後 |
-- | Tochaku | 途中で着く将 jonin が戦場に着いて、到着の台詞（分岐の行とハヤテの共通の行）を送った後 |
--
-- 流れ
-- - サーバー（MokuhyoService）は、okuru で「この出撃でまだ送っていない・対象がこの戦場にいる・対象が最終離脱していない・
--   戦闘のフェーズの間」を確かめて、台詞と同じ Remotes.PlaySerifu で目標の ID を出撃メンバーへ1回だけ送る。先に送った
--   台詞の後ろに並ぶので、台詞を読み終えてから出る。台詞を止めている間（窓口の SetSenkyoSerifu）も、出撃しているキャラクターの
--   行が出せなかったときも送る
-- - クライアント（SerifuController）は、目標を台詞の順番待ちの末尾へ入れる。順番待ちがあふれても目標は押し出さず
--   （TaihiSerifu.seiri・ireru の nokosu）、最終離脱と討ち取りの台詞のように前へ割り込ませもしない
-- - 順番が来たら、dasuKa で「対象が最終離脱していない」を確かめ直して出す（待っている間に対象が最終離脱したら、古い指示を
--   遅れて出さない）。決着で戦闘のフェーズを離れたら、順番待ちごと捨てる（Serifu.leftBattle）
-- - 最終離脱した将は、サーバーが workspace の Attribute（OWARI_ATTRIBUTE）に ID を「,」でつないで書く（次の出撃で消す）。
--   送る前に書くので、目標より先に届く
-- - 丸い強調は、ミニマップの対象の将の丸に重ね、描き直すたびに将の今の位置を追う（別の将や拠点は示さない）。出してから
--   MaruTime 秒で消し、対象が倒れた・最終離脱した・戦闘のフェーズを離れたら、その時に消す（maruJotaiOf・maruTsuzuku）
-- - 効果音は登録済みの音から選んだ仮の音（OTO）。戦闘のフェーズを離れたら止める
-- - 再出撃では、サーバーが送った記録と Attribute を空にする（new）

local Config = require("./Config")
local Serifu = require("./Serifu")
local Stages = require("./Stages")

export type Kikkake = "Kaishi" | "Tochaku"

-- 目標の表の1行
export type Entry = {
	-- 目標の ID（Serifu.luau の表の ID。Remotes.PlaySerifu の台詞 ID として送る）
	id: string,
	-- 対象の将（上忍か首領）のキャラクター ID
	jonin: string,
	kikkake: Kikkake,
}

-- サーバーが持つ、1回の出撃の記録
export type State = {
	-- 送った目標の ID
	okutta: { [string]: boolean },
}

-- サーバーが目標を送るときの条件
export type Joken = {
	-- 戦闘のフェーズの間か
	battle: boolean,
	-- 対象の将がこの戦場にいるか（途中で着く将は、着いた後）
	iru: boolean,
	-- 最終離脱した将のキャラクター ID
	taijo: { [string]: boolean },
}

-- 送らなかった理由（窓口の Dump に出す）
export type Riyu = "Sumi" | "SentoGai" | "Inai" | "Taijo"

-- 丸い強調の、時刻ごとの見え方
export type MaruJotai = {
	-- 輪の大きさ（将の丸に対する倍率）
	bairitsu: number,
	-- 輪の濃さ（1 は見える、0 は見えない）
	koi: number,
}

local Mokuhyo = {}

-- 最終離脱した将の ID を書く workspace の Attribute の名前（サーバーが書き、クライアントが読む）
Mokuhyo.OWARI_ATTRIBUTE = "MokuhyoOwari"
-- 目標の指示に添える効果音（Sounds.luau の登録表の名前。銅鑼。秘計の発動の知らせと同じ素材で、専用の音を選ぶまでの仮）
Mokuhyo.OTO = "HikeiHatsudo"
-- Remotes.PlaySerifu で目標を送るときの表情（使わない。形を合わせるだけ）
Mokuhyo.HYOJO = "Tsujo"

local OWARI_KUGIRI = ","

local definitions: { [string]: { Entry } } = {
	-- 伊賀第1ステージ（#184。本人の確定原稿。docs/story/iga-1.md の M 行）
	Iga1 = {
		{ id = "MokuhyoAun", jonin = "Aun", kikkake = "Kaishi" },
		{ id = "MokuhyoAtoza", jonin = "Atoza", kikkake = "Tochaku" },
	},
}

Mokuhyo.definitions = definitions

Mokuhyo.kikkakeList = { "Kaishi", "Tochaku" } :: { Kikkake }

local taishoOfId: { [string]: string } = {}
for _, entries in definitions do
	for _, entry in entries do
		taishoOfId[entry.id] = entry.jonin
	end
end

-- ステージ stageId の目標の表。戦況の台詞と同じく、ステージの定義に senkyoSerifu があればそのステージの表を引く。
-- 表が無ければ空
function Mokuhyo.entriesOf(stageId: string?): { Entry }
	local stage = Stages.get(stageId)
	local key = if stage and stage.senkyoSerifu then stage.senkyoSerifu else stageId
	return (if key then definitions[key] else nil) or {}
end

-- 表 entries のうち、きっかけ kikkake で出す行（表の順）。Tochaku は着いた将 jonin を対象にした行だけ
function Mokuhyo.pick(entries: { Entry }, kikkake: Kikkake, jonin: string?): { Entry }
	local result = {}
	for _, entry in entries do
		if entry.kikkake == kikkake and (kikkake ~= "Tochaku" or entry.jonin == jonin) then
			table.insert(result, entry)
		end
	end
	return result
end

-- 台詞 ID が目標の ID なら、対象の将のキャラクター ID。目標でなければ nil
function Mokuhyo.taishoOf(serifuId: unknown): string?
	return if type(serifuId) == "string" then taishoOfId[serifuId] else nil
end

-- 台詞 ID が目標の ID か
function Mokuhyo.isMokuhyo(serifuId: unknown): boolean
	return Mokuhyo.taishoOf(serifuId) ~= nil
end

-- 目標の文。目標の ID でなければ nil
function Mokuhyo.textOf(serifuId: string): string?
	return if taishoOfId[serifuId] then Serifu.textOf(serifuId) else nil
end

-- 出撃ごとの記録を新しく作る（再出撃で作り直す）
function Mokuhyo.new(): State
	return { okutta = {} }
end

-- サーバーが目標 entry を今送るか。送るなら記録に残して true。送らないなら false と理由
-- （Sumi はこの出撃でもう送った、SentoGai は戦闘のフェーズの外、Inai は対象がこの戦場にいない、Taijo は対象が最終離脱した）
function Mokuhyo.okuru(state: State, entry: Entry, joken: Joken): (boolean, Riyu?)
	if state.okutta[entry.id] then
		return false, "Sumi"
	elseif not joken.battle then
		return false, "SentoGai"
	elseif not joken.iru then
		return false, "Inai"
	elseif joken.taijo[entry.jonin] then
		return false, "Taijo"
	end
	state.okutta[entry.id] = true
	return true, nil
end

-- 最終離脱した将の集合 taijo を、Attribute に書く文字列にする（ID の順。誰もいなければ nil）
function Mokuhyo.owariText(taijo: { [string]: boolean }): string?
	local ids = {}
	for id, value in taijo do
		if value then
			table.insert(ids, id)
		end
	end
	if #ids == 0 then
		return nil
	end
	table.sort(ids)
	return table.concat(ids, OWARI_KUGIRI)
end

-- Attribute の値 value から、最終離脱した将の集合を読む。文字列でなければ空
function Mokuhyo.owariOf(value: unknown): { [string]: boolean }
	local result: { [string]: boolean } = {}
	if type(value) == "string" then
		for id in string.gmatch(value, "[^,]+") do
			result[id] = true
		end
	end
	return result
end

-- クライアントが、順番の来た目標（対象 taisho）を今出すか。最終離脱した対象（owari）の指示は、遅れて出さない。
-- 1回だけにするのはサーバー（okuru）で、クライアントは届いた目標を数え直さない（窓口の PlayMokuhyo で出し直せる）
function Mokuhyo.dasuKa(taisho: string, owari: { [string]: boolean }): boolean
	return not owari[taisho]
end

-- 丸い強調を、出してから keika 秒の今も続けるか。対象が最終離脱した（owari）・ミニマップに対象の丸が無い（倒れている。
-- mieru が false）・MaruTime 秒を過ぎたら続けない
function Mokuhyo.maruTsuzuku(keika: number, taisho: string, owari: { [string]: boolean }, mieru: boolean): boolean
	return mieru and not owari[taisho] and keika >= 0 and keika < Config.Mokuhyo.MaruTime
end

-- 丸い強調の、出してから keika 秒の見え方。MaruShuki 秒ごとに、輪が将の丸の大きさから広がりながら薄れるのをくり返す。
-- MaruTime 秒を過ぎたら nil
function Mokuhyo.maruJotaiOf(keika: number): MaruJotai?
	local p = Config.Mokuhyo
	if keika < 0 or keika >= p.MaruTime then
		return nil
	end
	local u = (keika % p.MaruShuki) / p.MaruShuki
	-- 広がりは始めが速く、終わりへ向けて緩める
	local susumi = 1 - (1 - u) * (1 - u)
	return {
		bairitsu = p.MaruBairitsu[1] + (p.MaruBairitsu[2] - p.MaruBairitsu[1]) * susumi,
		koi = 1 - u,
	}
end

-- 表の誤りを並べる（文が無い・ID が重なる・対象の将がそのステージにいない・きっかけが無い）。誤りが無ければ空
function Mokuhyo.check(): { string }
	local problems = {}
	local seen: { [string]: boolean } = {}
	for stageId, entries in definitions do
		local stage = Stages.get(stageId)
		if not stage then
			table.insert(problems, `目標の表 {stageId} のステージが無い`)
		end
		local iru: { [string]: boolean } = {}
		if stage then
			iru[stage.shuryo.tekigun] = true
			iru[stage.shuryo.mikatagun] = true
			for _, id in stage.npcs do
				iru[id] = true
			end
		end
		for _, entry in entries do
			if seen[entry.id] then
				table.insert(problems, `目標 {entry.id} が重なっている`)
			end
			seen[entry.id] = true
			local text = Serifu.textOf(entry.id)
			if not text or text == "" then
				table.insert(problems, `目標 {entry.id} の文が Serifu.luau に無い`)
			end
			if not table.find(Mokuhyo.kikkakeList, entry.kikkake) then
				table.insert(problems, `目標 {entry.id} のきっかけ {tostring(entry.kikkake)} は無い`)
			end
			if stage and not iru[entry.jonin] then
				table.insert(problems, `目標 {entry.id} の対象 {entry.jonin} は {stageId} にいない`)
			end
			if entry.kikkake == "Tochaku" and stage and (not stage.tochaku or stage.tochaku.jonin ~= entry.jonin) then
				table.insert(
					problems,
					`目標 {entry.id} の対象 {entry.jonin} は {stageId} の途中で着く将でない`
				)
			end
		end
	end
	return problems
end

return Mokuhyo
