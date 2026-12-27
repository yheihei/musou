--!strict
-- 段ごとの行（段 ID → 値）の引き方（#673）。段の ID で書いた省ける表（無限の追手の danGoto、強敵の ou）を、今の段から引く。
-- Roblox の API は使わない。どの段が今かは呼ぶ側が渡す

local DanGoto = {}

-- 今の段 ima ちょうどの行。表が無い・今の段が無い（全部済んだ）・行が無い段は nil（呼ぶ側はふだんの値へ戻す）
function DanGoto.choudo<T>(hyo: { [string]: T }?, ima: string?): T?
	return if hyo and ima then hyo[ima] else nil
end

-- 今の段 ima の行。無ければ、段の並び narabi を前へさかのぼって最初に見つかる行（行の無い段は、前の段のまま続ける）と、その行の
-- 段 ID。ima が nil（全部済んだ）なら最後の段からさかのぼる。並びに無い段と、前にも行が無い段は nil
function DanGoto.saigo<T>(hyo: { [string]: T }?, narabi: { string }, ima: string?): (T?, string?)
	local hajime = if ima then table.find(narabi, ima) else #narabi
	if not hyo or not hajime then
		return nil, nil
	end
	for bango = hajime, 1, -1 do
		local gyo = hyo[narabi[bango]]
		if gyo ~= nil then
			return gyo, narabi[bango]
		end
	end
	return nil, nil
end

return DanGoto
