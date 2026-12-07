--!strict
-- 目標の指示（#184 の PM判断 2026-11-11。本人の確定原稿の「アウンを撃破せよ！」「アトザを撃破せよ！」）。
-- 文字の表示・効果音を一組で1回出し、対象のミニマップの位置の丸い強調を、その目標が済むまで出す。表と、出すか・1回だけか・
-- 片付けるかの判断を持つ。Roblox の API は使わない。数値は Config.luau の Mokuhyo 節、文は Serifu.luau の表（ID は下の表の id）。
--
-- | kikkake | 出すとき |
-- |---|---|
-- | Kaishi | 戦闘のフェーズの始まりの会話（開始の会話と出撃しているキャラクターの行）を送り終えた後 |
-- | Tochaku | 途中で着く将 jonin が戦場に着いて、到着の台詞（分岐の行とハヤテの共通の行）を送った後（開始の段階が済むまで行ごと待たせる。下の「到着の台詞の順番待ち」） |
--
-- 流れ
-- - サーバー（MokuhyoService）は、先に済ませる段階（下）がそろった目標を、okuru で「この出撃でまだ送っていない・破棄して
--   いない・対象がこの戦場にいる・対象が最終離脱していない・戦闘のフェーズの間」を確かめて、台詞と同じ Remotes.PlaySerifu で目標の ID を出撃メンバーへ1回だけ送る。先に送った
--   台詞の後ろに並ぶので、台詞を読み終えてから出る。台詞を止めている間（窓口の SetSenkyoSerifu）も、出撃しているキャラクターの
--   行が出せなかったときも送る
-- - クライアント（SerifuController）は、目標を台詞の順番待ちの末尾へ入れる。順番待ちがあふれても目標は押し出さず
--   （TaihiSerifu.seiri・ireru の nokosu）、最終離脱と討ち取りの台詞のように前へ割り込ませもしない
-- - 順番が来たら、dasuKa で「対象が最終離脱していない」を確かめ直して出す（待っている間に対象が最終離脱したら、古い指示を
--   遅れて出さない）。決着で戦闘のフェーズを離れたら、順番待ちごと捨てる（Serifu.leftBattle）
-- - 最終離脱した将は、サーバーが workspace の Attribute（OWARI_ATTRIBUTE）に ID を「,」でつないで書く（次の出撃で消す）。
--   送る前に書くので、目標より先に届く
-- - 丸い強調は、ミニマップの対象の印（将の丸・拠点の四角）に重ね、描き直すたびに今の位置を追う。対象の目標が済むまで
--   出し続ける（本人の依頼 2026-12-01「目標達成されるまで光らせててほしい」。#234。前は出してから 6 秒で消していた）。
--   対象は戦場の光と同じ集合（hikariTaishoOf）で、済んだ対象の輪はその時に消え、次の対象に出る。秒数では消さない
--   （見え方は maruJotaiOf）
-- - 効果音は登録済みの音から選んだ仮の音（OTO）。戦闘のフェーズを離れたら止める
-- - 文は出してから Config.luau の Mokuhyo 節の BunByo 秒で消す（#201 の本人の依頼 2026-11-27。段階の目標の残す枠と同じ秒数）
-- - 今の目標の対象は、済むまで戦場の光とミニマップの丸い強調で示す（#201・#234。hikariTaishoOf。段階の目標のあるステージは
--   今の段のまだ済んでいない対象の全部、無いステージは出した目標の対象のうち最終離脱していない将。ステージ ID では分けない）。
--   対象の将が拠点の範囲にとどまっている間は、その拠点にも拠点の光を出す（hikariShoKyotenOf。光だけで、丸い強調は対象の
--   印にだけ出す）。遠くの柱だけ太く・高くする
--   （hikariToiOf。出撃直後の立ち位置から読めるように）
-- - 再出撃では、サーバーが送った記録と Attribute を空にする（new）
--
-- 先に済ませる段階（#184 の PM判断 2026-11-12。物語の因果を崩さない）
-- - 目標ごとに、先に済んでいなければならない段階を表の saki に書く。段階は Kaishi（開始の会話と出撃しているキャラクターの行を
--   送り終えた）と Tochaku（対象の将の到着の分岐の行とハヤテの共通の行を送った）。アウンの目標は Kaishi、アトザの目標は
--   Kaishi と Tochaku
-- - 順番を持つのはサーバー。開始の会話を戦闘の画面で流す出撃では、サーバーが開始の行を時刻に合わせて1本ずつ送るので、
--   クライアントの順番待ちには届いた行しか並ばない。開始の会話の途中でアウンが最終離脱してアトザが着くと、前は到着の時に
--   目標を送っていたので、まだ届いていない開始の行より先に目標が出た
-- - サーバーは段階が済むたびに印を付け（sumasu）、表を上から評価し直す（hyoka）。saki がそろっていない目標は待たせ（Machi）、
--   そろったら送る。印は「その段階を通り過ぎた」で、台詞を止めていた・合う行が無かった・開始のイベントシーンをスキップした
--   ときも付ける（待ったまま出なくならない）
-- - 待っている間に対象が最終離脱したら破棄し（hyoka と suteru の Taijo）、決着したら残りを破棄する（suteru の Kecchaku）。
--   破棄した目標は、後で段階がそろっても送らない。同じ出撃で1回だけ（okutta）はそのまま
--
-- 到着の台詞の順番待ち（#184 の PM判断 2026-11-12 の続き。到着の分岐の行とハヤテの共通の行を、開始の会話へ割り込ませない）
-- - 将が着いたら、サーバーはその時に選んだ行（アウンが在戦か最終離脱かの分岐を含む）を記録に保存する（tsuita）。到着そのもの
--   （将の出現・士気）は遅らせず、行を送るのだけを待たせる。同じ将の2回目の知らせ（拠点の条件と最終離脱が同時に立つ）は
--   受け付けず、最初に保存した行のまま
-- - 保存した行は、先に済ませる段階（TOCHAKU_SAKI。開始の会話と出撃しているキャラクターの行）が済んだら、着いた順に1度だけ
--   送る（nagasu）。送るときに分岐を選び直さない（待っている間にアウンが最終離脱しても、到着の時の行のまま）。開始の段階が
--   済んだ後に着いた将の行は、すぐ送る
-- - サーバーは行を送った後に Tochaku の段階の印を付ける（sumasu）ので、着いた将への目標は到着の行の後ろに並ぶ。行が1本も
--   無いとき（台詞を止めていた・合う行が無かった）も、同じ道を通って印を付ける
-- - 待っている間に着いた将が最終離脱したか（Taijo）、決着したら（Kecchaku）、保存した行を破棄する（tochakuSuteru）。破棄した
--   行は後で送らず、Tochaku の段階の印も付けない（その将への目標は suteru が同じ理由で破棄している）
--
-- 最終離脱の台詞の順番待ち（#184 の PM判断 2026-11-12 17:48。開始の会話の途中の最終離脱を、開始の行の後へ回す）
-- - 上忍の最終離脱が確定したら、サーバーはその時に選んだ行（倒れた本人の言葉と、それを受ける行。伊賀第1ステージのアウンは
--   B12 とハヤテの B28）を、到着の記録と同じ1本の並び（state.teiji。起きた順）に保存する（hanareta）。最終離脱そのもの
--   （軍団の退場・途中で着く将の到着・士気）は遅らせず、行を送るのだけを待たせる
-- - 送るのは到着の台詞と同じ nagasu で、起きた順のまま。拠点の条件で先に着いたなら「在戦の到着の分岐 → 着いた将への目標 →
--   後の最終離脱」、最終離脱が到着の原因なら「離脱の台詞 → 深手の到着の分岐 → 着いた将への目標」になる（離脱を告げた後に
--   在戦の到着の台詞が出る逆転を作らない）。開始の段階が済んだ後の最終離脱は、同じ道を通ってその場で送る
-- - 決着したら（Kecchaku）待っている最終離脱の行も破棄する。着いた将本人の最終離脱（Taijo）で破棄するのは、その将の到着の
--   行と目標だけで、最終離脱の行は残す
-- - クライアントの順番待ちでは、物語の行と目標の指示は上限を超えても押し出さず、最終離脱の行は待っている物語の行と目標を
--   追い越さない（TaihiSerifu.luau の seiri・ichi）。まとめて送っても、送った順のまま全部出る

-- 後へ回す台詞の順番待ち（#184 の PM判断 2026-11-13 09:42。開始の会話の途中の人物紹介・交戦会話を、開始の行の後へ回す）
-- - 発火の表（SenkyoSerifu.luau）で kaishiGo の印のある行（伊賀第1ステージの B25・B26）が、開始の段階（TOCHAKU_SAKI）が
--   済む前に発火したら、サーバーはその行を到着・最終離脱の記録と同じ1本の並び（state.teiji。起きた順）に保存する
--   （mawashita）。発火そのもの（1回だけの記録）は遅らせず、行を送るのだけを待たせる。開始の段階が済んだ後と、開始の行の
--   無いステージでは、ここを通らずに今までどおりその場で送る（SenkyoSerifu.atoHeMawasu）
-- - 送るのは同じ nagasu で、開始の行を送り終えたとき（Kaishi の段階が済んだとき）に起きた順のまま。開始の目標の指示の後ろに並ぶ
-- - 待っている間に前提が消えた行（行が戦場にいることを前提にする将が最終離脱した。判断は SerifuMujun.riyuOf。B25 は
--   アウン、B26 はカルマ）は、最終離脱の確定で破棄する（atomawashiSuteru）。決着したら（Kecchaku）残りを破棄する
--   （tochakuSuteru）。クライアントも、届いたときと順番が来たときに同じ判断で確かめる（SerifuController）
-- - 門前の危機・瞳術の警告・討ち取りなど、印の無い行は待たせない

local Config = require("./Config")
local Dankai = require("./Dankai")
local LabelSentaku = require("./LabelSentaku")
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
	-- 先に済んでいなければならない段階（自分のきっかけを含む。Tochaku は対象の将 jonin の到着）
	saki: { Kikkake },
}

-- サーバーが持つ、1回の出撃の記録
export type State = {
	-- 送った目標の ID
	okutta: { [string]: boolean },
	-- 済んだ段階（dankaiOf の名前）
	sunda: { [string]: boolean },
	-- 破棄した目標の ID と理由
	haki: { [string]: HakiRiyu },
	-- 着いた将ごとの、到着の台詞の記録
	tochaku: { [string]: TochakuKiroku },
	-- 将が着いた順（キャラクター ID）
	tochakuJun: { string },
	-- 開始の段階を待たせる台詞の記録（到着と最終離脱）を、起きた順に並べたもの。到着の記録は tochaku と同じ表
	teiji: { TochakuKiroku },
}

-- 到着の時に選んだ台詞の1行（Remotes.PlaySerifu で送る話者・表情・台詞 ID）。zaisen と taijo は、その行の分岐の条件
-- （SenkyoSerifu.luau の表の zaisen・taijo。上忍のキャラクター ID）
export type TochakuGyo = {
	id: string,
	speaker: string,
	hyojo: string,
	zaisen: string?,
	taijo: string?,
}

-- 到着の時に確定した分岐（Zaisen はその上忍が戦場にいた、Taijo は最終離脱していた）
export type Bunki = "Zaisen" | "Taijo"

-- 到着の台詞の様子（Machi は先に済ませる段階を待っている、Okutta は送る番を通った、Haki は破棄した）
export type TochakuJotai = "Machi" | "Okutta" | "Haki"

-- 待たせる台詞の種類（Tochaku は将の到着、Ridatsu は上忍の最終離脱、Atomawashi は開始の会話の途中に発火して後へ回した行）
export type TeijiShurui = "Tochaku" | "Ridatsu" | "Atomawashi"

-- 着いた将1人の到着の台詞の記録か、最終離脱した上忍1人の最終離脱の台詞の記録か、後へ回した行の記録
export type TochakuKiroku = {
	shurui: TeijiShurui,
	-- 着いた将か、最終離脱した上忍か、後へ回した行のきっかけの将（無ければ話者）
	jonin: string,
	-- 到着の時に選んだ行（送る順）
	gyo: { TochakuGyo },
	-- 選んだ行から読んだ分岐（上忍のキャラクター ID ごと）
	bunki: { [string]: Bunki },
	-- 到着の時に最終離脱していた将（ID の順）
	taijo: { string },
	jotai: TochakuJotai,
	-- 破棄した理由
	riyu: HakiRiyu?,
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
-- Haki はこの出撃で破棄した
export type Riyu = "Sumi" | "SentoGai" | "Inai" | "Taijo" | "Haki"

-- 破棄した理由（Taijo は対象が最終離脱した、Kecchaku は決着した）
export type HakiRiyu = "Taijo" | "Kecchaku"

-- 目標の今の様子（Mada は自分のきっかけがまだ、Machi はきっかけは済んだがほかの段階を待っている、Sorotta は段階がそろった）
export type Jotai = "Okutta" | "Haki" | "Mada" | "Machi" | "Sorotta"

-- 評価し直した結果の1行。Okuru は送る（記録に残した）、Machi は段階を待たせる（machi は足りない段階）、
-- Haki は破棄した（riyu は Taijo）、Miokuri は今は送らない（riyu は SentoGai か Inai。次の評価でまた見る）
export type Kekka = {
	entry: Entry,
	kekka: "Okuru" | "Machi" | "Haki" | "Miokuri",
	riyu: string?,
	machi: { string }?,
}

-- 破棄した目標と、破棄する前の様子
export type Suteta = {
	entry: Entry,
	mae: Jotai,
}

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
		{ id = "MokuhyoAun", jonin = "Aun", kikkake = "Kaishi", saki = { "Kaishi" } },
		{ id = "MokuhyoAtoza", jonin = "Atoza", kikkake = "Tochaku", saki = { "Kaishi", "Tochaku" } },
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
-- 段階の目標（Dankai.luau。#159）の指示も、同じ知らせの並び・効果音で出す。ミニマップの丸い強調は、今の段のまだ済んで
-- いない対象の全部（将も拠点も。hikariTaishoOf）に出る。送るのは DankaiService で、この表のきっかけと先に済ませる段階は
-- 通らない
for id, taisho in Dankai.taishoOfMokuhyo() do
	taishoOfId[id] = taisho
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

-- 目標の文の符号（Serifu.fugoOf。#392）。目標の ID でなければ nil。サーバーが今の目標の文の Attribute
-- （Dankai.MOKUHYO_ATTRIBUTE）に書く値と同じで、今の目標の文かどうかは、この値どうしで比べる（言語で変わらない）。
-- 画面に出す時は Dankai.hyojiBunOf で今の言語の文に解く（表に行の無い文は日本語のまま出る）
function Mokuhyo.textOf(serifuId: string): string?
	return if taishoOfId[serifuId] then Serifu.fugoOf(serifuId) else nil
end

-- 段階の目標の無いステージの、今の目標（#227 の PM判断 2026-12-01。目標の見せ方を段階の目標と同じ入口に通す）。送った目標
-- （state.okutta）のうち、対象が最終離脱していない（taijo に無い）ものを表の順に見て、文は最後のもの、対象はその全部
-- （ID の順）。無ければ nil。サーバーは段階の目標と同じ Attribute（Dankai.MOKUHYO_ATTRIBUTE・TAISHO_ATTRIBUTE）に書く
function Mokuhyo.imaOf(state: State, entries: { Entry }, taijo: { [string]: boolean }): (string?, { string })
	local bun: string? = nil
	local taisho: { string } = {}
	for _, entry in entries do
		if state.okutta[entry.id] and not taijo[entry.jonin] then
			bun = Mokuhyo.textOf(entry.id) or bun
			if not table.find(taisho, entry.jonin) then
				table.insert(taisho, entry.jonin)
			end
		end
	end
	table.sort(taisho)
	return bun, taisho
end

-- 出撃ごとの記録を新しく作る（再出撃で作り直す）
function Mokuhyo.new(): State
	return { okutta = {}, sunda = {}, haki = {}, tochaku = {}, tochakuJun = {}, teiji = {} }
end

-- 段階の名前。Kaishi はそのまま、Tochaku は着いた将ごと（「Tochaku:Atoza」）
function Mokuhyo.dankaiOf(kikkake: Kikkake, jonin: string?): string
	return if kikkake == "Tochaku" then `Tochaku:{jonin or ""}` else kikkake
end

-- 段階が済んだ印を付ける（Tochaku は着いた将 jonin）。台詞を出せたかは問わない
function Mokuhyo.sumasu(state: State, kikkake: Kikkake, jonin: string?)
	state.sunda[Mokuhyo.dankaiOf(kikkake, jonin)] = true
end

-- 目標 entry の、まだ済んでいない段階の名前（saki の順）。そろっていれば空
function Mokuhyo.tarinai(state: State, entry: Entry): { string }
	local result = {}
	for _, kikkake in entry.saki do
		local dankai = Mokuhyo.dankaiOf(kikkake, entry.jonin)
		if not state.sunda[dankai] then
			table.insert(result, dankai)
		end
	end
	return result
end

-- 目標 entry の今の様子
function Mokuhyo.jotaiOf(state: State, entry: Entry): Jotai
	if state.okutta[entry.id] then
		return "Okutta"
	elseif state.haki[entry.id] then
		return "Haki"
	elseif #Mokuhyo.tarinai(state, entry) == 0 then
		return "Sorotta"
	elseif state.sunda[Mokuhyo.dankaiOf(entry.kikkake, entry.jonin)] then
		return "Machi"
	end
	return "Mada"
end

-- サーバーが目標 entry を今送るか。送るなら記録に残して true。送らないなら false と理由
-- （Sumi はこの出撃でもう送った、SentoGai は戦闘のフェーズの外、Inai は対象がこの戦場にいない、Taijo は対象が最終離脱した）
function Mokuhyo.okuru(state: State, entry: Entry, joken: Joken): (boolean, Riyu?)
	if state.okutta[entry.id] then
		return false, "Sumi"
	elseif state.haki[entry.id] then
		return false, "Haki"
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

-- 表 entries を上から評価し直す（段階が済んだ後に呼ぶ）。送った目標と破棄した目標は飛ばし、自分のきっかけがまだの目標は
-- 何も返さない。段階がそろっていなければ待たせ（対象がまだ着いていなくても、いないとは決めない）、待っている間に対象が
-- 最終離脱していたら破棄する。そろっていれば okuru で決め、送るなら記録に残す。jokenOf は目標ごとの条件
function Mokuhyo.hyoka(state: State, entries: { Entry }, jokenOf: (entry: Entry) -> Joken): { Kekka }
	local result: { Kekka } = {}
	for _, entry in entries do
		local jotai = Mokuhyo.jotaiOf(state, entry)
		if jotai == "Okutta" or jotai == "Haki" or jotai == "Mada" then
			continue
		end
		local joken = jokenOf(entry)
		if joken.taijo[entry.jonin] then
			state.haki[entry.id] = "Taijo"
			table.insert(result, { entry = entry, kekka = "Haki", riyu = "Taijo" } :: Kekka)
		elseif jotai == "Machi" then
			table.insert(result, { entry = entry, kekka = "Machi", machi = Mokuhyo.tarinai(state, entry) } :: Kekka)
		else
			local ok, riyu = Mokuhyo.okuru(state, entry, joken)
			table.insert(
				result,
				(
						if ok
							then { entry = entry, kekka = "Okuru" }
							else { entry = entry, kekka = "Miokuri", riyu = riyu }
					) :: Kekka
			)
		end
	end
	return result
end

-- まだ送っていない目標を破棄する。riyu が Kecchaku（決着）なら残りを全部、Taijo なら最終離脱した将（taijo）を対象にした
-- 目標だけ。破棄した目標と、破棄する前の様子（待っていたなら Machi）を表の順に返す
function Mokuhyo.suteru(state: State, entries: { Entry }, riyu: HakiRiyu, taijo: { [string]: boolean }?): { Suteta }
	local result: { Suteta } = {}
	for _, entry in entries do
		local jotai = Mokuhyo.jotaiOf(state, entry)
		if jotai == "Okutta" or jotai == "Haki" then
			continue
		end
		if riyu == "Kecchaku" or (taijo ~= nil and taijo[entry.jonin] == true) then
			state.haki[entry.id] = riyu
			table.insert(result, { entry = entry, mae = jotai })
		end
	end
	return result
end

-- 到着の台詞を送る前に済んでいなければならない段階（開始の会話と出撃しているキャラクターの行）
Mokuhyo.TOCHAKU_SAKI = { "Kaishi" } :: { Kikkake }

-- 到着の時に選んだ行 gyo から、確定した分岐を読む（行の zaisen と taijo。分岐の無い行だけなら空）
function Mokuhyo.bunkiOf(gyo: { TochakuGyo }): { [string]: Bunki }
	local result: { [string]: Bunki } = {}
	for _, line in gyo do
		if line.zaisen then
			result[line.zaisen] = "Zaisen"
		end
		if line.taijo then
			result[line.taijo] = "Taijo"
		end
	end
	return result
end

-- 到着の台詞がまだ待っている段階の名前（TOCHAKU_SAKI の順）。そろっていれば空
function Mokuhyo.tochakuTarinai(state: State): { string }
	local result = {}
	for _, kikkake in Mokuhyo.TOCHAKU_SAKI do
		local dankai = Mokuhyo.dankaiOf(kikkake)
		if not state.sunda[dankai] then
			table.insert(result, dankai)
		end
	end
	return result
end

-- 将 jonin が着いた。到着の時に選んだ行 gyo（送る順）と、その時に最終離脱していた将 taijo を保存して待たせる。保存したら
-- true。同じ出撃で同じ将の2回目なら何も変えずに false（最初に確定した分岐のまま、1度だけ）。送るのは nagasu
function Mokuhyo.tsuita(state: State, jonin: string, gyo: { TochakuGyo }, taijo: { [string]: boolean }): boolean
	if state.tochaku[jonin] then
		return false
	end
	local taijoIds = {}
	for id, value in taijo do
		if value then
			table.insert(taijoIds, id)
		end
	end
	table.sort(taijoIds)
	local kiroku: TochakuKiroku = {
		shurui = "Tochaku",
		jonin = jonin,
		gyo = table.clone(gyo),
		bunki = Mokuhyo.bunkiOf(gyo),
		taijo = taijoIds,
		jotai = "Machi",
	}
	state.tochaku[jonin] = kiroku
	table.insert(state.tochakuJun, jonin)
	table.insert(state.teiji, kiroku)
	return true
end

-- 上忍 jonin の最終離脱が確定した。その時に選んだ行 gyo（倒れた本人の言葉と、それを受ける行。送る順）を、到着の記録と同じ
-- 並びの末尾（起きた順）に保存して待たせ、その記録を返す。行が無ければ何も保存せず nil。送るのは nagasu
function Mokuhyo.hanareta(state: State, jonin: string, gyo: { TochakuGyo }): TochakuKiroku?
	if #gyo == 0 then
		return nil
	end
	local kiroku: TochakuKiroku = {
		shurui = "Ridatsu",
		jonin = jonin,
		gyo = table.clone(gyo),
		bunki = {},
		taijo = {},
		jotai = "Machi",
	}
	table.insert(state.teiji, kiroku)
	return kiroku
end

-- 開始の段階（TOCHAKU_SAKI。開始の会話と出撃しているキャラクターの行を送り終えた）が済んだか。済むまでは、到着・
-- 最終離脱の台詞と、後へ回す印のある行（SenkyoSerifu.atoHeMawasu）を待たせる
function Mokuhyo.kaishiSunda(state: State): boolean
	return #Mokuhyo.tochakuTarinai(state) == 0
end

-- 開始の会話の途中に発火した、後へ回す行 gyo（発火の時に選んだ送る順。jonin はきっかけの将か話者）を、到着・最終離脱の
-- 記録と同じ並びの末尾（起きた順）に保存して待たせ、その記録を返す。行が無ければ何も保存せず nil。送るのは nagasu
function Mokuhyo.mawashita(state: State, jonin: string, gyo: { TochakuGyo }): TochakuKiroku?
	if #gyo == 0 then
		return nil
	end
	local kiroku: TochakuKiroku = {
		shurui = "Atomawashi",
		jonin = jonin,
		gyo = table.clone(gyo),
		bunki = {},
		taijo = {},
		jotai = "Machi",
	}
	table.insert(state.teiji, kiroku)
	return kiroku
end

-- 待っている後へ回した行のうち、前提が消えた行（mujun が true を返す行。判断は呼ぶ側が SerifuMujun.riyuOf で渡す）を
-- 外す。行が1本も残らなくなった記録は破棄して（理由は Taijo）、破棄した記録を起きた順に返す。行が残る記録は待たせた
-- まま、残った行の順は変えない。到着・最終離脱の記録と、送った記録・破棄した記録は変えない
function Mokuhyo.atomawashiSuteru(state: State, mujun: (gyo: TochakuGyo) -> boolean): { TochakuKiroku }
	local result: { TochakuKiroku } = {}
	for _, kiroku in state.teiji do
		if kiroku.shurui ~= "Atomawashi" or kiroku.jotai ~= "Machi" then
			continue
		end
		for index = #kiroku.gyo, 1, -1 do
			if mujun(kiroku.gyo[index]) then
				table.remove(kiroku.gyo, index)
			end
		end
		if #kiroku.gyo == 0 then
			kiroku.jotai = "Haki"
			kiroku.riyu = "Taijo"
			table.insert(result, kiroku)
		end
	end
	return result
end

-- 記録に残す、待たせる台詞の名前（「Tochaku:Atoza」「Ridatsu:Aun」「Atomawashi:Aun」）
function Mokuhyo.teijiNoNa(kiroku: TochakuKiroku): string
	return `{kiroku.shurui}:{kiroku.jonin}`
end

-- 今送る到着の台詞と最終離脱の台詞の記録を、起きた順に返す（返した記録は Okutta にする。同じ記録は2度返さない）。
-- 先に済ませる段階（TOCHAKU_SAKI）がそろっていなければ空。行を選び直さないので、呼ぶ側は記録の gyo をそのまま送り、
-- 到着の記録（shurui が Tochaku）は送った後に Tochaku の段階の印を付ける（sumasu）
function Mokuhyo.nagasu(state: State): { TochakuKiroku }
	local result: { TochakuKiroku } = {}
	if #Mokuhyo.tochakuTarinai(state) > 0 then
		return result
	end
	for _, kiroku in state.teiji do
		if kiroku.jotai == "Machi" then
			kiroku.jotai = "Okutta"
			table.insert(result, kiroku)
		end
	end
	return result
end

-- 待っている到着の台詞と最終離脱の台詞を破棄する。riyu が Kecchaku（決着）なら待っている記録を全部、Taijo なら最終離脱した
-- 将（taijo）が着いた将である到着の記録だけ（最終離脱の記録は残す）。破棄した記録を起きた順に返す。送った記録と破棄した
-- 記録は変えない
function Mokuhyo.tochakuSuteru(state: State, riyu: HakiRiyu, taijo: { [string]: boolean }?): { TochakuKiroku }
	local result: { TochakuKiroku } = {}
	for _, kiroku in state.teiji do
		if kiroku.jotai ~= "Machi" then
			continue
		end
		if riyu == "Kecchaku" or (kiroku.shurui == "Tochaku" and taijo ~= nil and taijo[kiroku.jonin] == true) then
			kiroku.jotai = "Haki"
			kiroku.riyu = riyu
			table.insert(result, kiroku)
		end
	end
	return result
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

-- 丸い強調の、時刻 jikoku（秒。どの輪も同じ時計を渡す）での見え方。MaruShuki 秒ごとに、輪が印の大きさから広がりながら
-- 薄れるのをくり返す。秒数では終わらない（#234。出す・消すは対象の集合 hikariTaishoOf で決め、ここは見え方だけ）
function Mokuhyo.maruJotaiOf(jikoku: number): MaruJotai
	local p = Config.Mokuhyo
	local u = (jikoku % p.MaruShuki) / p.MaruShuki
	-- 広がりは始めが速く、終わりへ向けて緩める
	local susumi = 1 - (1 - u) * (1 - u)
	return {
		bairitsu = p.MaruBairitsu[1] + (p.MaruBairitsu[2] - p.MaruBairitsu[1]) * susumi,
		koi = 1 - u,
	}
end

-- 戦場の光（#201 の本人の依頼 2026-11-27）とミニマップの丸い強調（#234 の本人の依頼 2026-12-01）で示す、今の目標のまだ
-- 済んでいない対象（拠点か将の ID。ID の順）。光と輪はこの 1 つの集合から出すので、出る時と消える時がそろう。
-- ステージ ID では分けず、段階の目標のあるステージかは今の段の文で決める。
-- - dankaiBun は今の段の目標の文（workspace の Attribute の Dankai.MOKUHYO_ATTRIBUTE）。空でない文字列なら段階の目標のある
--   ステージで、対象は今の段のまだ済んでいない全部（dankaiTaisho。Dankai.TAISHO_ATTRIBUTE を Dankai.taishoOfText で読んだ集合。
--   サーバーが撃破・制圧のたびに済んだ対象を外す）
-- - 空なら、この出撃で出した目標の対象（teiji。出した順。MokuhyoKanri が覚える）のうち、最終離脱していない（owari に無い）将
function Mokuhyo.hikariTaishoOf(
	dankaiBun: unknown,
	dankaiTaisho: { [string]: boolean },
	teiji: { string },
	owari: { [string]: boolean }
): { string }
	local result: { string } = {}
	if type(dankaiBun) == "string" and dankaiBun ~= "" then
		for id, value in dankaiTaisho do
			if value then
				table.insert(result, id)
			end
		end
	else
		for _, id in teiji do
			if not owari[id] and not table.find(result, id) then
				table.insert(result, id)
			end
		end
	end
	table.sort(result)
	return result
end

-- 出した目標の対象（hikariTaishoOf の teiji）を、フェーズ phase（PartyState。届く前は nil）の間も覚えておくか。戦闘と、戦闘の
-- 途中のイベントシーンの間だけ。決着・リザルト・ロビーで忘れる（次の出撃へ持ち越さない。MokuhyoKanri は、戦闘の出撃メンバーの
-- 間から外れたときの kesu でも忘れる）
function Mokuhyo.hikariOboeruOf(phase: string?): boolean
	return phase == "Battle" or phase == "EventScene"
end

-- 将の光を今出すか。health は将の体力（ReplicatedStorage.Jonin の Attribute）。倒れて戦場にいない間（一時退避して
-- 再出撃を待っている間）は出さず、戻ったらまた出す（最終離脱は hikariTaishoOf が対象から外す）
function Mokuhyo.hikariShoDasuOf(health: unknown): boolean
	return type(health) == "number" and health > 0
end

-- 光の濃さの係数（0 は近くて薄くする、1 は遠くてそのまま）。kyori は、カメラと自分の体のうち近いほうから光の軸までの
-- 水平の距離（スタッド）。ChikaKyori 以内は 0、そこから ChikaHaba 離れる間に 1 へ戻す（戦闘の邪魔にしない）。
-- chikaKyori と chikaHaba を渡すと、その距離で薄くする（ロビーの出陣の庭の柱。Config の Boshu 節の Hikari。#368）。
-- 渡さなければ Config の Mokuhyo 節の Hikari の値（戦場の目標の光）
function Mokuhyo.hikariChikasaOf(kyori: number, chikaKyori: number?, chikaHaba: number?): number
	local p = Config.Mokuhyo.Hikari
	if kyori ~= kyori then
		return 1
	end
	return math.clamp((kyori - (chikaKyori or p.ChikaKyori)) / (chikaHaba or p.ChikaHaba), 0, 1)
end

-- 元の透明度 toumei の光の、距離 kyori での透明度。近いほど ChikaToumei へ寄せる（元がそれより薄ければそのまま）。
-- chikaKyori と chikaHaba は hikariChikasaOf と同じ（渡さなければ戦場の目標の光の値）
function Mokuhyo.hikariToumeiOf(toumei: number, kyori: number, chikaKyori: number?, chikaHaba: number?): number
	local chika = math.max(Config.Mokuhyo.Hikari.ChikaToumei, toumei)
	local chikasa = Mokuhyo.hikariChikasaOf(kyori, chikaKyori, chikaHaba)
	-- 両端（近い・遠い）で、元の値と ChikaToumei がそのまま出る形にする
	return toumei * chikasa + chika * (1 - chikasa)
end

-- 遠くの柱だけに掛ける倍率（#201 の PM判断 2026-11-28 13:20）。カメラから光の軸までの水平の距離 kyori が ToiKara までは 1、
-- ToiMade から先は bairitsu、その間はなめらかにつなぐ（近い時の見え方は変えない）
function Mokuhyo.hikariToiOf(kyori: number, bairitsu: number): number
	local p = Config.Mokuhyo.Hikari
	if kyori ~= kyori then
		return 1
	end
	local wariai = math.clamp((kyori - p.ToiKara) / math.max(p.ToiMade - p.ToiKara, 1e-6), 0, 1)
	return 1 + (bairitsu - 1) * wariai
end

-- 柱の太さ（スタッド）。元の太さ futosa を、カメラから光の軸までの水平の距離 kyori に EnkeiFutosa を掛けた太さまで太くする
-- （遠くても画面の上で同じくらいの幅に見える。FutosaMax まで）。近くでは元の太さのまま。遠くはさらに ToiFutosa 倍まで
-- 太くする（hikariToiOf）
function Mokuhyo.hikariFutosaOf(futosa: number, kyori: number): number
	local p = Config.Mokuhyo.Hikari
	if kyori ~= kyori then
		return futosa
	end
	return math.clamp(
		kyori * p.EnkeiFutosa * Mokuhyo.hikariToiOf(kyori, p.ToiFutosa),
		futosa,
		math.max(futosa, p.FutosaMax)
	)
end

-- 柱の高さ（スタッド）。元の高さ takasa を、遠くだけ ToiTakasa 倍まで高くする（hikariToiOf。上へ薄れる幅も一緒に伸びるので、
-- 手前の建物の上に出ている所が濃く見える）。近くでは元の高さのまま
function Mokuhyo.hikariTakasaOf(takasa: number, kyori: number): number
	return takasa * Mokuhyo.hikariToiOf(kyori, Config.Mokuhyo.Hikari.ToiTakasa)
end

-- 将が今とどまっているか（進軍の途中でないか）。butaiJotai は将の部隊の状態（ReplicatedStorage.Butai の Attribute の Jotai。
-- ButaiJotai.jotaiOf の Shingun が進軍。交戦と待機、部隊を失った将（nil）はとどまっている扱い）
function Mokuhyo.hikariShoTodomaruOf(butaiJotai: unknown): boolean
	return butaiJotai ~= "Shingun"
end

-- 対象の将がとどまっている拠点（#201 の PM判断 2026-11-28 13:20。対象が将でも、その将が拠点の範囲にとどまっている間は、
-- その拠点に拠点の柱と地面の円も出す。将が拠点を出たら将の柱だけ。ステージ ID では分けない）。拠点の ID を ID の順で返す
-- （同じ拠点に将が何人いても 1 つ）。
-- - sho は戦場にいる対象の将（位置は ReplicatedStorage.Jonin の Position、gun は Gun。倒れて戦場にいない将は入れない。
--   hikariShoDasuOf。todomaru は hikariShoTodomaruOf）
-- - kyoten は拠点の範囲（ReplicatedStorage.Kyoten の Position・Size・Yaw と、今の軍の Gun。ミニマップと拠点の札が使う値。
--   範囲の向きは LabelSentaku.insideKyoten と同じ）。とどまっている拠点の範囲は、拠点の範囲の縁から ShoKyotenHirosa
--   スタッド外まで（拠点を攻める将の部隊は、守備と交戦を始める間合いで止まり、範囲の中へは入らない。2026-11-28 の Studio で、
--   伊賀2 の咲耶と狐白は味方拠点の縁から 19 スタッド外の道の上で交戦し続けた）
-- - 広げた範囲が重なる所にいる将は、将と違う軍の拠点（攻めている拠点）を先に選ぶ。同じ条件どうしなら中心の近い拠点
--   （同じ近さなら ID の順）。将ごとに 1 つ
-- - 出し始めるのは、将が同じ拠点の広げた範囲の中に、進軍の途中でなく ShoKyotenByo 秒続けていた時（通り抜ける拠点と、出撃の
--   直後に動き出す前の拠点を光らせない。伊賀2 の咲耶と狐白は二の砦から始まり、方針の最初の判断まで最長 2 秒そこにいる）
-- - 出した拠点は、対象の将の誰かが広げた範囲のさらに ShoKyotenYoyu スタッド外へ出るまで出し続ける（中で動き出しても
--   消さない。縁の上を行き来する将で明滅させない）。その将が別の拠点にとどまって出し始めたら、前の拠点は出し続けない
--   （拠点の軍が替わって選ぶ拠点が替わったときに、2 つ光らせたままにしない）
-- state は hikariShoKyotenNew で作り、同じものを渡し続ける（出している拠点と、将ごとのとどまり始めた時刻を覚える）。
-- now は今の時刻（秒。同じ時計）
export type HikariSho = { id: string, x: number, z: number, todomaru: boolean, gun: string? }
export type HikariKyoten = {
	id: string,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	yaw: number,
	gun: string?,
}
export type HikariShoKyoten = {
	dashita: { [string]: boolean },
	hajime: { [string]: { kyoten: string, at: number } },
}

function Mokuhyo.hikariShoKyotenNew(): HikariShoKyoten
	return { dashita = {}, hajime = {} }
end

function Mokuhyo.hikariShoKyotenOf(
	state: HikariShoKyoten,
	sho: { HikariSho },
	kyoten: { HikariKyoten },
	now: number
): { string }
	local p = Config.Mokuhyo.Hikari
	local hiroi = p.ShoKyotenHirosa * 2
	local nokosu = (p.ShoKyotenHirosa + p.ShoKyotenYoyu) * 2
	local dasu: { [string]: boolean } = {}
	local hajime: { [string]: { kyoten: string, at: number } } = {}
	for _, each in sho do
		local erabu: HikariKyoten? = nil
		local erabuSemeru = false
		local chikasa = math.huge
		-- 出している拠点のうち、この将が出し続ける範囲の中にいる拠点
		local tsuzukeru: { string } = {}
		for _, k in kyoten do
			if
				state.dashita[k.id]
				and LabelSentaku.insideKyoten(each.x, each.z, k.x, k.z, k.sizeX + nokosu, k.sizeZ + nokosu, k.yaw)
			then
				table.insert(tsuzukeru, k.id)
			end
			if not LabelSentaku.insideKyoten(each.x, each.z, k.x, k.z, k.sizeX + hiroi, k.sizeZ + hiroi, k.yaw) then
				continue
			end
			local semeru = each.gun ~= nil and k.gun ~= nil and each.gun ~= k.gun
			local dx, dz = each.x - k.x, each.z - k.z
			local kyori = dx * dx + dz * dz
			local saki: boolean
			if not erabu then
				saki = true
			elseif semeru ~= erabuSemeru then
				saki = semeru
			else
				saki = kyori < chikasa or (kyori == chikasa and k.id < erabu.id)
			end
			if saki then
				erabu = k
				erabuSemeru = semeru
				chikasa = kyori
			end
		end
		local kimatta = false
		if erabu and each.todomaru then
			local mae = state.hajime[each.id]
			local at = if mae and mae.kyoten == erabu.id then mae.at else now
			hajime[each.id] = { kyoten = erabu.id, at = at }
			if now - at >= p.ShoKyotenByo then
				kimatta = true
				dasu[erabu.id] = true
			end
		end
		if not kimatta then
			for _, id in tsuzukeru do
				dasu[id] = true
			end
		end
	end
	state.dashita = dasu
	state.hajime = hajime
	local result: { string } = {}
	for id in dasu do
		table.insert(result, id)
	end
	table.sort(result)
	return result
end

-- 拠点の地面の円の、出してから keika 秒・距離 kyori での透明度。MeimetsuShuki 秒で EnToumei の濃い時と薄い時を
-- なめらかに行き来する（ゆっくりした明滅）
function Mokuhyo.hikariEnToumeiOf(keika: number, kyori: number): number
	local p = Config.Mokuhyo.Hikari
	local nami = 0.5 - 0.5 * math.cos(2 * math.pi * (keika % p.MeimetsuShuki) / p.MeimetsuShuki)
	return Mokuhyo.hikariToumeiOf(p.EnToumei[1] + (p.EnToumei[2] - p.EnToumei[1]) * nami, kyori)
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
			local saki = (entry.saki :: any) or {}
			if not table.find(saki, entry.kikkake) then
				table.insert(
					problems,
					`目標 {entry.id} の先に済ませる段階に、自分のきっかけが無い`
				)
			end
			for index, kikkake in saki do
				if not table.find(Mokuhyo.kikkakeList, kikkake) then
					table.insert(
						problems,
						`目標 {entry.id} の先に済ませる段階 {tostring(kikkake)} は無い`
					)
				elseif table.find(saki, kikkake) ~= index then
					table.insert(
						problems,
						`目標 {entry.id} の先に済ませる段階 {kikkake} が重なっている`
					)
				end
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
