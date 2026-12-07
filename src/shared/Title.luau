--!strict
-- ゲームのタイトルと、タイトル画面を出せるかの判断と、タイトル画面に出すクレジット。タイトルの文字はここにだけ書き、
-- タイトル画面（クライアントの TitleController）はここから引く。
-- 非公式ファンゲームかつパラレル設定である旨の表記の文言は Notice.luau にある（タイトル画面もそこから引く）。
-- Roblox の API は使わない。

local Kanki = require("./Kanki")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")

local Title = {}

-- ゲームのタイトル（文は文字の表の Title.Name と Title.Subtitle。日本語の題は仮で、#148 で開発者が決める）。
-- 日本語の画面は、日本語の題の下に英語の題「CryptoNinja: 1000 Slash」（本人 2026-11-26）を副題として小さく出す。
-- 副題は、題と同じ文になる言語では出さない（英語の画面。言語で分けず、文が同じかで決める）
function Title.midashi(): string
	return Moji.get("Title.Name")
end

function Title.fukudai(): string?
	local fukudai = Moji.get("Title.Subtitle")
	return if fukudai ~= Title.midashi() then fukudai else nil
end

-- 窓口の ShowTitle が書き換える Player の Attribute（数）。書き換わるたびに、本人の画面にタイトル画面をもう一度出す（確認用）
Title.REQUEST_ATTRIBUTE = "TitleRequest"

-- タイトル画面を出せるか。出撃メンバーとしてステージに出ている間（ロビー以外のフェーズで、待機中でないメンバー）は出さない。
-- phase は PartyState のフェーズ（届く前は nil）。active は本人が出撃するメンバー（パーティーにいて、待機中でない人）か
function Title.canShow(phase: RemoteSchema.Phase?, active: boolean): boolean
	return phase == nil or phase == "Lobby" or not active
end

-- タイトル画面のはじめるの下に出すクレジットの行。kanki は OtoLogic の素材（祝賀・良報の歓声 Kanki.luau・無双乱舞の発動音 MusouOto.luau）を
-- 使っているか（素材を登録したか、窓口の SetKankiShiken・SetMusouOtoShiken で試しているか）。使っていなければ出さない
function Title.creditsOf(kanki: boolean): { string }
	return if kanki then { Kanki.credit() } else {}
end

return Title
