--!strict
-- 今の状態と矛盾する、まだ出していない台詞を順番待ちから捨てる判断（#184 の PM判断 2026-11-13「目標消滅・決着等で現在の
-- 状態と矛盾する未表示の指示は破棄し、古い危機や離脱済み人物の行を無条件に残さない」）。Roblox の API は使わない。
-- 台詞がどの状態に依存するかは、発火の表（SenkyoSerifu.luau の definitions）と倒れた本人の台詞の組（TaihiSerifu.luau）から
-- 引く（新しい表は持たない）。数値は Config.luau の SenkyoSerifu 節。
--
-- 捨てる条件（riyuOf）
-- - Taijo: 行が戦場にいることを前提にする将（izonOf の zaisen）が最終離脱した。前提にする将は、発火の表の zaisen・話者・
--   近づいた部隊を率いる上忍（butaiJonin）と、きっかけの将（jonin。出現・到着・遭遇・秘計・奇襲・押され方・体力）。
--   一時退避の文は話者
-- - Kiki: 拠点の危機の行（きっかけ Sekkin）の危機が解けた（サーバーが見回って Attribute に書く。下）
-- - Taoreta: 敵将の登場の台詞（発火の表の toujo。#560）を送った後に、その将が倒れた（一時退避・予備兵なし・最終離脱の
--   どれでも）。サーバーが倒れた時に、送ってあった登場の台詞の ID を TAORETA_ATTRIBUTE に書く。1 出撃 1 回のまま言い直さない
--
-- 捨てない行
-- - 最終離脱が前提の行。倒れた本人の最終離脱の文（TaihiSerifu の saigo）、きっかけが Saigo・Gekiha の行のその将、
--   発火の表の taijo の将（サーバーは最終離脱を Attribute に書いてから最終離脱の行を送るので、話者だけで捨てると本人の
--   最終離脱の文が消える）
-- - 発火の表の ridatsuDemo の行の話者（#698）。離脱した後も声だけで話す。ほかの前提の将（jonin など）は今までどおり見る
-- - 討ち取りの台詞（倒した瞬間の成果表示。入れる位置も変えない）、開始の会話のシーンの行、発火の表に無い行
-- - 目標の指示。対象の最終離脱は、順番が来たときに MokuhyoKanri.teiji が Mokuhyo.dasuKa で見送る（確認用の回数もそこで
--   数える）ので、ここでは捨てない。決着は、戦闘のフェーズを離れたときに順番待ちごと捨てる（Serifu.leftBattle）
--
-- 流れ
-- - クライアント（SerifuController）は、戦闘のフェーズの間、台詞が届いたときと次の1本を取り出す前に riyuOf で確かめ、
--   矛盾する行を出さずに外す（TaihiSerifu.harau。届いた行が矛盾していれば入れない）。出している1本は切らない。
--   順（TaihiSerifu.ichi）は変えない
-- - 最終離脱した将は Mokuhyo.OWARI_ATTRIBUTE、解けた危機の行は TOKETA_ATTRIBUTE（どちらも workspace の Attribute。
--   サーバーが書き、次の出撃で消す）
-- - 危機が解けたかは、サーバー（SenkyoSerifuService）が出した危機の行を見回って決める（miharuGyo・tsuzuku・miru）。
--   発火と同じ条件（SenkyoSerifu.matches）が SekkinTokeTime 秒続けて成り立たなければ解けたことにする（境目の行き来で
--   捨てない）。一度解けたら、その出撃の間は解けたまま（行は1回だけで、古い危機の行を後から出さない）

local Config = require("./Config")
local Mokuhyo = require("./Mokuhyo")
local SenkyoSerifu = require("./SenkyoSerifu")
local TaihiSerifu = require("./TaihiSerifu")

-- 捨てる理由（Taijo は前提にする将の最終離脱、Kiki は危機が解けた）
export type Riyu = "Taijo" | "Kiki" | "Taoreta"

-- クライアントが見る今の状態
export type Jotai = {
	-- 最終離脱した将のキャラクター ID
	taijo: { [string]: boolean },
	-- 危機が解けた行の台詞 ID
	toketa: { [string]: boolean },
	-- 送った後に将が倒れた登場の台詞の ID（#560）
	taoreta: { [string]: boolean },
}

-- 発火の表の行が依存する状態
export type Izon = {
	-- 戦場にいることを前提にする将（ID の順）
	zaisen: { string },
	-- 拠点の危機の行か
	kiki: boolean,
}

-- サーバーが持つ、出した危機の行の見回りの記録
export type KikiState = {
	-- 危機が成り立たなくなったのを最初に見た時刻（台詞 ID ごと）
	hanareta: { [string]: number },
	-- 危機が解けた行
	toketa: { [string]: boolean },
}

local SerifuMujun = {}

-- 危機が解けた行の台詞 ID を「,」でつないで書く workspace の Attribute の名前
SerifuMujun.TOKETA_ATTRIBUTE = "SerifuToketa"
-- 送った後に将が倒れた登場の台詞の ID を「,」でつないで書く workspace の Attribute の名前（#560）
SerifuMujun.TAORETA_ATTRIBUTE = "SerifuTaoreta"

-- その将の離脱（倒れたこと）が前提のきっかけ
local ZENTEI_KIKKAKE: { [string]: boolean } = { Saigo = true, Gekiha = true }
-- 拠点の危機のきっかけ
local KIKI_KIKKAKE: { [string]: boolean } = { Sekkin = true }

local function izonOfEntry(entry: SenkyoSerifu.Entry): Izon
	local zentei: { [string]: boolean } = {}
	if entry.taijo then
		zentei[entry.taijo] = true
	end
	if ZENTEI_KIKKAKE[entry.kikkake] and entry.jonin then
		zentei[entry.jonin] = true
	end
	local set: { [string]: boolean } = {}
	local function tasu(id: string?)
		if id and not zentei[id] then
			set[id] = true
		end
	end
	tasu(entry.zaisen)
	if not entry.ridatsuDemo then
		tasu(entry.speaker)
	end
	tasu(entry.butaiJonin)
	tasu(entry.jonin)
	local zaisen = {}
	for id in set do
		table.insert(zaisen, id)
	end
	table.sort(zaisen)
	return { zaisen = zaisen, kiki = KIKI_KIKKAKE[entry.kikkake] == true }
end

-- 台詞 ID ごとの依存。同じ ID が複数のステージの表にあれば合わせる
local IZON: { [string]: Izon } = {}
for _, entries in SenkyoSerifu.definitions do
	for _, entry in entries do
		local izon = izonOfEntry(entry)
		local mae = IZON[entry.id]
		if mae then
			for _, id in mae.zaisen do
				if not table.find(izon.zaisen, id) then
					table.insert(izon.zaisen, id)
				end
			end
			table.sort(izon.zaisen)
			izon.kiki = izon.kiki or mae.kiki
		end
		IZON[entry.id] = izon
	end
end

-- 発火の表の台詞 id が依存する状態。表に無い行（倒れた本人の台詞・討ち取り・目標の指示・シーンの行）は nil
function SerifuMujun.izonOf(id: string): Izon?
	return IZON[id]
end

-- Attribute の値から今の状態を読む（owari は Mokuhyo.OWARI_ATTRIBUTE、toketa は TOKETA_ATTRIBUTE、taoreta は
-- TAORETA_ATTRIBUTE の値）
function SerifuMujun.jotaiOf(owari: unknown, toketa: unknown, taoreta: unknown?): Jotai
	return { taijo = Mokuhyo.owariOf(owari), toketa = Mokuhyo.owariOf(toketa), taoreta = Mokuhyo.owariOf(taoreta) }
end

-- 解けた危機の行の集合を、Attribute に書く文字列にする（ID の順。無ければ nil）
function SerifuMujun.toketaText(toketa: { [string]: boolean }): string?
	return Mokuhyo.owariText(toketa)
end

-- まだ出していない台詞 id（話者 speaker）が今の状態 jotai と矛盾するなら、捨てる理由。矛盾しなければ nil
function SerifuMujun.riyuOf(id: string, speaker: string, jotai: Jotai): Riyu?
	if jotai.taoreta[id] then
		return "Taoreta"
	end
	if TaihiSerifu.isSaigo(id) then
		return nil
	end
	if TaihiSerifu.isTaihi(id) then
		return if jotai.taijo[speaker] then "Taijo" else nil
	end
	local izon = IZON[id]
	if not izon then
		return nil
	end
	for _, jonin in izon.zaisen do
		if jotai.taijo[jonin] then
			return "Taijo"
		end
	end
	if izon.kiki and jotai.toketa[id] then
		return "Kiki"
	end
	return nil
end

function SerifuMujun.newKiki(): KikiState
	return { hanareta = {}, toketa = {} }
end

-- サーバーが見回る危機の行。発火の表 entries のうち、出した（played）危機の行で、まだ解けていないもの
function SerifuMujun.miharuGyo(
	entries: { SenkyoSerifu.Entry },
	played: { [string]: boolean },
	state: KikiState
): { SenkyoSerifu.Entry }
	local result = {}
	for _, entry in entries do
		if KIKI_KIKKAKE[entry.kikkake] and played[entry.id] and not state.toketa[entry.id] then
			table.insert(result, entry)
		end
	end
	return result
end

-- 危機の行 entry の危機が、今の変化 henkaList（今も成り立っている接近。発火のときと同じ形）で続いているか
function SerifuMujun.tsuzuku(
	entry: SenkyoSerifu.Entry,
	henkaList: { SenkyoSerifu.Henka },
	params: SenkyoSerifu.Params?
): boolean
	for _, henka in henkaList do
		if SenkyoSerifu.matches(entry, henka, params) then
			return true
		end
	end
	return false
end

-- 危機の行 id を時刻 now に見回った。tsuzuku は危機が続いているか。続いていないのを tokeTime 秒（省くと Config.luau の
-- SenkyoSerifu 節の SekkinTokeTime）続けて見たら解けたことにし、新しく解けたときだけ true を返す
function SerifuMujun.miru(state: KikiState, id: string, tsuzuku: boolean, now: number, tokeTime: number?): boolean
	if state.toketa[id] then
		return false
	end
	if tsuzuku then
		state.hanareta[id] = nil
		return false
	end
	local hajime = state.hanareta[id]
	if not hajime then
		hajime = now
		state.hanareta[id] = now
	end
	if now - hajime < (tokeTime or Config.SenkyoSerifu.SekkinTokeTime) then
		return false
	end
	state.hanareta[id] = nil
	state.toketa[id] = true
	return true
end

return SerifuMujun
