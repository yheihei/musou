--!strict
-- 台詞の並び（#369）。続けて出す台詞の行を、起点からの秒とともに表に書く形と、送る時の判断。Roblox の API は使わない。
-- 送るのは SerifuService.okuruNarabi の 1 か所（ここの junOf・handanOf を呼ぶだけ）。表に書くのは段の表の強敵（Dankai.luau の
-- kyoteki の deru・saru・taoseru）で、決着の締めに続ける行（Ketchaku.luau の tsuzuki）も同じ道で送る
--
-- - 行は話者 speaker・表情 hyojo・台詞 id（Serifu.luau の表）と、起点からの秒 at（省くと 0）。1 本でも 1 行の並びで書く
-- - 送る時に話者が話せなければ、その行だけ飛ばす（tobasuRiyuOf）。ほかの行の秒は変えない（詰めない）
--   - 話せないのは、話者が戦場の将で、撃破中（一時退避・最終離脱。体力 0）か、まだ着いていない（到着待ち）時。話者の様子だけで
--     決め、人物 ID・ステージ ID では分けない
--   - 決着の締め（倒れた首領が正気に戻って話す）は taoretemo で撃破中でも話させる（到着待ちは飛ばす）
-- - 戦場にいない話者（声だけの行）の軍は、行の欄 gun で書ける（話者の名の色。#698）。戦場の将・付いてくる人物・プレイヤーの
--   キャラクターなら、今の軍が先（欄は使わない）。省くと、戦場にいない話者の名は軍の色にならない
-- - 起点のフェーズ・出撃のままでなくなったら（決着・ロビー）、残りの行は送らない
-- - 秒 0 の行は呼び出しの中で送る（強敵が幻として消える前に、本人の行を送れる）

local Gun = require("./Gun")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")

local SerifuNarabi = {}

export type Gyo = { speaker: string, hyojo: RemoteSchema.Hyojo, id: string, at: number?, gun: Gun.Gun? }
export type Narabi = { Gyo }

-- 話者の様子。戦場の将でない話者（プレイヤーが使うキャラクター・戦場にいない人物）は nil
export type Yosu = { gekiha: boolean, tochakuMachi: boolean }

-- 飛ばす理由。Gekiha は撃破中（一時退避・最終離脱）、TochakuMachi はまだ戦場に着いていない
export type Riyu = "Gekiha" | "TochakuMachi"

-- 行を送る時の判断。Okuru は送る、Tobasu はこの行だけ飛ばす、Yameru は残りを送らない（起点のフェーズ・出撃でなくなった）
export type Handan = "Okuru" | "Tobasu" | "Yameru"

-- 行 gyo の、起点からの秒（省くと 0）
function SerifuNarabi.atOf(gyo: Gyo): number
	return gyo.at or 0
end

-- 並び narabi を送る順に並べた写し（秒の小さい順。同じ秒は表の順のまま）
function SerifuNarabi.junOf(narabi: Narabi): Narabi
	local result: Narabi = {}
	for _, gyo in narabi do
		local i = #result + 1
		while i > 1 and SerifuNarabi.atOf(result[i - 1]) > SerifuNarabi.atOf(gyo) do
			i -= 1
		end
		table.insert(result, i, gyo)
	end
	return result
end

-- 話者の様子 yosu から、この行を飛ばす理由。話せるなら nil。taoretemo は撃破中でも話させる（決着の締め）
function SerifuNarabi.tobasuRiyuOf(yosu: Yosu?, taoretemo: boolean?): Riyu?
	if yosu == nil then
		return nil
	end
	if yosu.tochakuMachi then
		return "TochakuMachi"
	end
	if yosu.gekiha and not taoretemo then
		return "Gekiha"
	end
	return nil
end

-- 行を送る時の判断。tsuzuku は起点のフェーズ・出撃のままか、yosu は話者の今の様子。Tobasu の時は理由も返す
function SerifuNarabi.handanOf(yosu: Yosu?, tsuzuku: boolean, taoretemo: boolean?): (Handan, Riyu?)
	if not tsuzuku then
		return "Yameru", nil
	end
	local riyu = SerifuNarabi.tobasuRiyuOf(yosu, taoretemo)
	return if riyu then "Tobasu" else "Okuru", riyu
end

-- 並び narabi を送った結果の見込み（送る側と同じ junOf・handanOf を通す）。yosuOf は話者と秒から、その秒の話者の様子を引く。
-- tsuzukuOf は秒から、その秒に起点のフェーズ・出撃のままか（省くとずっとそのまま）。一度 Yameru になったら残りも Yameru
export type Okuri = { id: string, speaker: string, at: number, handan: Handan, riyu: Riyu? }
function SerifuNarabi.okuriOf(
	narabi: Narabi,
	yosuOf: (speaker: string, at: number) -> Yosu?,
	tsuzukuOf: ((at: number) -> boolean)?,
	taoretemo: boolean?
): { Okuri }
	local result: { Okuri } = {}
	local yameta = false
	for _, gyo in SerifuNarabi.junOf(narabi) do
		local at = SerifuNarabi.atOf(gyo)
		local tsuzuku = not yameta and (tsuzukuOf == nil or tsuzukuOf(at))
		local handan, riyu = SerifuNarabi.handanOf(yosuOf(gyo.speaker, at), tsuzuku, taoretemo)
		yameta = handan == "Yameru"
		table.insert(result, { id = gyo.id, speaker = gyo.speaker, at = at, handan = handan, riyu = riyu })
	end
	return result
end

-- 並び narabi の検査。na は問題の文の頭（「KariKohakuJo の saru」など）。問題の文の並びを返す（無ければ空）
-- - 行が無い（書くなら 1 行以上）
-- - 台詞 ID が Serifu.luau の表に無い・話者のキャラクター ID の形が正しくない・表情が無い
-- - 秒が数でないか負
-- - 秒が前の行より小さい（増えていく順に書く）
function SerifuNarabi.kensa(narabi: Narabi, na: string): { string }
	local mondai = {}
	if #narabi == 0 then
		table.insert(mondai, `{na} の台詞の並びに行が無い`)
	end
	local mae = 0
	for i, gyo in narabi do
		if Serifu.definitions[gyo.id] == nil then
			table.insert(mondai, `{na} の {i} 行目の台詞 {tostring(gyo.id)} は Serifu.luau の表に無い`)
		end
		if not RemoteSchema.isId(gyo.speaker) then
			table.insert(mondai, `{na} の {i} 行目の話者 {tostring(gyo.speaker)} が正しくない`)
		end
		if not table.find(RemoteSchema.hyojo, gyo.hyojo) then
			table.insert(mondai, `{na} の {i} 行目の表情 {tostring(gyo.hyojo)} は無い`)
		end
		local at = gyo.at
		if at ~= nil and (type(at) ~= "number" or at ~= at or at < 0) then
			table.insert(mondai, `{na} の {i} 行目の秒 {tostring(at)} は 0 以上の数でない`)
			continue
		end
		local byo = SerifuNarabi.atOf(gyo)
		if byo < mae then
			table.insert(mondai, `{na} の {i} 行目の秒 {byo} が前の行の {mae} より小さい`)
		end
		mae = math.max(mae, byo)
	end
	return mondai
end

return SerifuNarabi
