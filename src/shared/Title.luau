--!strict
-- タイトル画面を出せるかの判断と、タイトル画面に出す題・クレジット。
-- Roblox の API は使わない。

local Kanki = require("./Kanki")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")

local Title = {}

-- ゲームページと同じ日英共通の題（#443）。
function Title.midashi(): string
	return Moji.get("Title.Name")
end

-- 窓口の ShowTitle が書き換える Player の Attribute（数）。書き換わるたびに、本人の画面にタイトル画面をもう一度出す（確認用）
Title.REQUEST_ATTRIBUTE = "TitleRequest"

-- タイトル画面を出せるか。出撃メンバーとしてステージに出ている間（ロビー以外のフェーズで、待機中でないメンバー）は出さない。
-- phase は PartyState のフェーズ（届く前は nil）。active は本人が出撃するメンバー（パーティーにいて、待機中でない人）か
function Title.canShow(phase: RemoteSchema.Phase?, active: boolean): boolean
	return phase == nil or phase == "Lobby" or not active
end

-- はじめるの下に出すクレジット。モデルの制作表記は音の有無によらず出す。
function Title.creditsOf(otoLogic: boolean): { string }
	local lines = { Moji.get("Title.Models") }
	if otoLogic then
		table.insert(lines, Kanki.credit())
	end
	return lines
end

return Title
