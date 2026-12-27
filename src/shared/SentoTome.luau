--!strict
-- 見せ場の間、戦場を止める時間の数え方（#680。本人 2026-12-27「橋が壊れる演出中、味方と敵って止まってる？ 止まってるといいな」）。
-- 時刻は呼ぶ側が渡す（秒。os.clock）。Roblox の API は使わない。予約と合図は、サーバーの SentoTomari。
--
-- - 止めている間は重ねて始めない。始めるたびに番号 ban を進め、前の間の予約が、後の間を終わらせないようにする
-- - 秒は上限 jogen で切る
-- - 終える予約が失敗しても戦場が止まったままにならないよう、期限を yobun 秒過ぎたら、終えていなくても止まっていないと答える

export type Jotai = {
	-- 始めるたびに進める番号
	ban: number,
	-- 止め始めた時刻。止めていなければ nil
	at: number?,
	-- 止める期限
	made: number,
}

local SentoTome = {}

function SentoTome.new(): Jotai
	return { ban = 0, at = nil, made = 0 }
end

-- 時刻 now に、戦場を止めているか。終えていなくても、期限を yobun 秒過ぎたら false
function SentoTome.chuKa(jotai: Jotai, now: number, yobun: number): boolean
	return jotai.at ~= nil and now < jotai.made + yobun
end

-- 時刻 now から byo 秒（jogen まで）止める。始めたら番号を返す。もう止めているか、秒が 0 以下なら始めずに nil
function SentoTome.hajimeru(jotai: Jotai, now: number, byo: number, jogen: number, yobun: number): number?
	if not (byo > 0) or SentoTome.chuKa(jotai, now, yobun) then
		return nil
	end
	jotai.ban += 1
	jotai.at = now
	jotai.made = now + math.min(byo, jogen)
	return jotai.ban
end

-- 止めるのを終え、止めていた秒を返す。ban を渡すと、その番号の間だけを終える（省くと、今の間を終える）。止めていないか、
-- 番号が違えば nil
function SentoTome.owaru(jotai: Jotai, now: number, ban: number?): number?
	local at = jotai.at
	if not at or (ban ~= nil and ban ~= jotai.ban) then
		return nil
	end
	jotai.at = nil
	return math.max(now - at, 0)
end

return SentoTome
