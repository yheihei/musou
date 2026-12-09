--!strict
-- 画面に出す表記の文言（出撃中にサーバーへ入った人への待機中の表示）。

local Moji = require("./Moji")

local Notice = {}

-- 出撃中にサーバーへ入った人への表示
function Notice.waitingTitle(): string
	return Moji.get("Notice.Waiting.Title")
end

function Notice.waitingBody(): string
	return Moji.get("Notice.Waiting.Body")
end

return Notice
