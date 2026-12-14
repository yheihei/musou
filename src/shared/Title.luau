--!strict
-- タイトル画面を出せるかの判断と、タイトル画面に出す題。
-- Roblox の API は使わない。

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

return Title
