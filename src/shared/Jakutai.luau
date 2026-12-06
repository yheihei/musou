--!strict
-- 将の弱体（#372 の本人の依頼 2026-12-06「おえんの罠にかかったキャラは糸で弱体化し、おえんを倒すまで弱体化が続くようにしてよ」）。
-- Roblox の API は使わない。定義は Config.luau の Jakutai 節の Teigi（名前・倍率・体の見た目・解ける時）、どの罠で掛かるかは
-- 窮地の見た目の種類の欄（Kyuchi 節の Mitame の Jakutai。Kyuchi.jakutaiOf）、動かすのは KyuchiService。
--
-- - 掛かる: 窮地の罠が将を囲んだ時（Kyuchi の出来事 Kakomu。伏兵を出せた時だけ）。予兆では掛からない（kyuchiKara）
-- - 続く: 救えた後も、将が一時退避して再起した後も残る。状態は将のキャラクター ID で持ち、動かす側が見回りのたびに、補正の
--   無い将（再起して作り直された上忍など）へ掛け直す（tarinaiOf。何度呼んでも同じ）
-- - 解ける（Tokeru = Nushi）: 罠の主（行の欄 nushi）が 1 度倒れた時に、その主の弱体が掛かった将の全員から外れる（tokeru）。
--   囲みが解ける時と同じ判定（KyuchiService.nushiTaoretaOf = GundanService.taoretaKotoAru）なので、主が再出撃しても掛け直さない。
--   主が倒れた後に囲んだ将には掛けない（kakeru）
-- - 能力値: 将のキー付きの補正（Jonin.setHosei。キーは keyOf）。同じキーは置き換えるので重ならず、兵站切断の補正とは掛け算で
--   重なる（Stats.compute）。体力の最大と今の体力は変えない（定義に MaxHealth を書かない。Jakutai.spec.luau）
-- - 見た目: 将の状態の Attribute の Jakutai（mitameOf。弱体の名前）を、クライアントの JakutaiController が読んで、種類
--   （定義の Mitame）→ 描き手の表で体に描く
-- 罠・ステージ・人物 ID では分けない

local Config = require("./Config")
local Kyuchi = require("./Kyuchi")
local Stats = require("./Stats")

export type Params = Config.JakutaiSection

-- 将 1 人に掛かっている弱体 1 つ（弱体の名前 id と、解ける時の罠の主 nushi）
export type Kakari = { sho: string, id: string, nushi: string? }

export type State = {
	-- 今掛かっている弱体（掛かった順）
	list: { Kakari },
	-- この出撃で掛かったことのある将 → 弱体の名前の並び（確認用。解けても残す）
	kiroku: { [string]: { string } },
}

local Jakutai = {}

Jakutai.KEY_MAE = "Jakutai:"

function Jakutai.new(): State
	return { list = {}, kiroku = {} }
end

function Jakutai.teigiOf(id: string, params: Params?): Config.JakutaiTeigi?
	local p = params or Config.Jakutai
	return p.Teigi[id]
end

-- 弱体 id の、将の補正のキー（Jonin.setHosei。秘計 ID と重ならない）
function Jakutai.keyOf(id: string): string
	return Jakutai.KEY_MAE .. id
end

-- 弱体 id の補正（能力値の名前の順。定義が無ければ空）
function Jakutai.hoseiOf(id: string, params: Params?): { Stats.Modifier }
	local teigi = Jakutai.teigiOf(id, params)
	local list: { Stats.Modifier } = {}
	if not teigi then
		return list
	end
	for _, name in Stats.names do
		local bai = teigi.Hosei[name]
		if bai then
			table.insert(list, { stat = name, multiply = bai })
		end
	end
	return list
end

local function sagasu(state: State, sho: string, id: string): number?
	for index, kakari in state.list do
		if kakari.sho == sho and kakari.id == id then
			return index
		end
	end
	return nil
end

-- 将 sho に弱体 id を掛ける（解ける時の罠の主 nushi。nushiTaoreta は主の部隊 ID → 1 度倒れたか）。定義が無い・主で解ける
-- 弱体なのに主が無いか倒れている・もう掛かっている時は掛けない。掛けたら true
function Jakutai.kakeru(
	state: State,
	sho: string,
	id: string,
	nushi: string?,
	nushiTaoreta: { [string]: boolean }?,
	params: Params?
): boolean
	local teigi = Jakutai.teigiOf(id, params)
	if not teigi or sagasu(state, sho, id) then
		return false
	end
	if teigi.Tokeru == "Nushi" and (nushi == nil or (nushiTaoreta ~= nil and nushiTaoreta[nushi] == true)) then
		return false
	end
	table.insert(state.list, { sho = sho, id = id, nushi = nushi })
	local kiroku = state.kiroku[sho] or {}
	if not table.find(kiroku, id) then
		table.insert(kiroku, id)
	end
	state.kiroku[sho] = kiroku
	return true
end

-- 窮地の見回りの出来事 dekigoto のうち、罠が将を囲んだ（Kakomu）行の弱体（Kyuchi.jakutaiOf）を掛ける。掛けた弱体を順に返す。
-- 動かす側は、伏兵を出せた囲みの出来事だけを渡す（出せなかった囲みは、次の見回りで消える）
function Jakutai.kyuchiKara(
	state: State,
	dekigoto: { Kyuchi.Dekigoto },
	kyuchi: Kyuchi.State,
	nushiTaoreta: { [string]: boolean }?,
	kyuchiParams: Kyuchi.Params?,
	params: Params?
): { Kakari }
	local kaketa: { Kakari } = {}
	for _, d in dekigoto do
		local sho = d.sho
		local wana = Kyuchi.find(kyuchi, d.wana)
		if d.shurui ~= "Kakomu" or not sho or not wana then
			continue
		end
		local id = Kyuchi.jakutaiOf(wana.teigi, kyuchiParams)
		if id and Jakutai.kakeru(state, sho, id, wana.teigi.nushi, nushiTaoreta, params) then
			table.insert(kaketa, state.list[#state.list])
		end
	end
	return kaketa
end

-- 罠の主が 1 度倒れた（nushiTaoreta。主の部隊 ID → true）弱体を、掛かっている将の全員から外す。外した弱体を順に返す
function Jakutai.tokeru(state: State, nushiTaoreta: { [string]: boolean }, params: Params?): { Kakari }
	local toketa: { Kakari } = {}
	local nokori: { Kakari } = {}
	for _, kakari in state.list do
		local teigi = Jakutai.teigiOf(kakari.id, params)
		local nushi = kakari.nushi
		if teigi and teigi.Tokeru == "Nushi" and nushi and nushiTaoreta[nushi] then
			table.insert(toketa, kakari)
		else
			table.insert(nokori, kakari)
		end
	end
	state.list = nokori
	return toketa
end

-- 将 sho に今掛かっている弱体の名前（掛かった順）
function Jakutai.listOf(state: State, sho: string): { string }
	local ids: { string } = {}
	for _, kakari in state.list do
		if kakari.sho == sho then
			table.insert(ids, kakari.id)
		end
	end
	return ids
end

-- 今弱体が掛かっている将（掛かった順。同じ将は 1 回）
function Jakutai.shoListOf(state: State): { string }
	local list: { string } = {}
	for _, kakari in state.list do
		if not table.find(list, kakari.sho) then
			table.insert(list, kakari.sho)
		end
	end
	return list
end

-- 将 sho の体に出す弱体（最初に掛かった弱体の名前。クライアントが定義の Mitame で描き手を選ぶ）。無ければ nil
function Jakutai.mitameOf(state: State, sho: string): string?
	return Jakutai.listOf(state, sho)[1]
end

-- 将 sho に掛かっているのに、将の補正に無い弱体の名前（aru はキーの補正が将にあるか）。再起・作り直しの後に掛け直す分
function Jakutai.tarinaiOf(state: State, sho: string, aru: (key: string) -> boolean): { string }
	local tarinai: { string } = {}
	for _, id in Jakutai.listOf(state, sho) do
		if not aru(Jakutai.keyOf(id)) then
			table.insert(tarinai, id)
		end
	end
	return tarinai
end

return Jakutai
