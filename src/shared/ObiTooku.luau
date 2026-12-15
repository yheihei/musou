--!strict
-- 受け手から遠い知らせを足元の帯でどう扱うか（#561。本人 2026-12-15「進行が早すぎて中央の情報表示や会話がたまりがち」に
-- 「1,2,5 は賛成」）。Roblox の API は使わない。
--
-- - 遠いかは、出来事の位置と受け手（その画面のプレイヤー）の水平の距離で決める。実体化圏の消える距離
--   （Config.luau の Jittaikaken 節の DisappearRadius）より遠ければ遠い。出来事の位置か受け手の位置が分からなければ近い扱い
--   （今までどおり出す）
-- - 遠い「再出撃」と「士気の上下」は帯に出さない（Dasanai）
-- - 遠い「一時退避」「予備兵なし」は、同じ種類・同じ軍のものを 1 件にまとめる（Matomeru。まとめの鍵は kagiOf、ObiJun.matomeOf
--   に渡す。1 枚の札の文は GundanNotice.tookuMatomeOf）
-- - ほか（敵将の撃破・強敵・窮地・撤退・拠点の制圧・目標・策・兵器と灯の危機）は遠くでも今までどおり出す（Dasu）
-- - ステージ・人物では分けない

local Config = require("./Config")
local Jittaikaken = require("./Jittaikaken")

export type Point = { x: number, z: number }
export type Shori = "Dasu" | "Dasanai" | "Matomeru"

local ObiTooku = {}

-- 出来事の位置 ichi が、受け手の位置 ukete から遠いか。どちらかが分からなければ false。kyori は省くと実体化圏の消える距離
function ObiTooku.tookuKa(ichi: Point?, ukete: Point?, kyori: number?): boolean
	if ichi == nil or ukete == nil then
		return false
	end
	local d = Jittaikaken.nearestDistance(ichi, { ukete })
	return d ~= nil and d > (kyori or Config.Jittaikaken.DisappearRadius)
end

-- 上忍の軍団の知らせ（GundanNotice の種類 kind）を、遠いか tooku でどう扱うか
function ObiTooku.gundanOf(kind: string, tooku: boolean): Shori
	if not tooku then
		return "Dasu"
	end
	if kind == "Saishutsugeki" then
		return "Dasanai"
	elseif kind == "Taihi" or kind == "Fuka" then
		return "Matomeru"
	end
	return "Dasu"
end

-- 士気の知らせ（ShikiNotice）を、遠いか tooku でどう扱うか
function ObiTooku.shikiOf(tooku: boolean): Shori
	return if tooku then "Dasanai" else "Dasu"
end

-- まとめる知らせのまとめの鍵（種類 kind と軍 gun ごと。味方の退避と敵の退避は分ける）
function ObiTooku.kagiOf(kind: string, gun: string): string
	return `Toi:{kind}:{gun}`
end

-- 届いた値が位置（{ x, z } の数）か
function ObiTooku.isPoint(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local t = value :: { [string]: unknown }
	return type(t.x) == "number" and type(t.z) == "number" and t.x == t.x and t.z == t.z
end

return ObiTooku
