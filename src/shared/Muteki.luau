--!strict
-- 将の無敵を、理由ごとの期限で持つ（#310 の PM判断 2026-12-05 09:15）。Roblox の API は使わない。
--
-- 前は将 1 人に期限が 1 つで、無双（大技）の終わりが、倒せない強敵（#249）の無敵まで外していた。理由ごとに期限を分け、
-- どれか 1 つでも残っていれば無敵にする。外す側は自分の理由だけを外す（無双の終わりは無双の理由だけ）。
-- 持つのは JoninService（setMuteki・isMuteki）。人物 ID・ステージ ID では分けない。
--
-- 理由
-- - Musou: 無双（MusouHatsudo の型）の判定の終わりまで（#108。JoninKotaiService。型をやめた時に外す）
-- - Kyoteki: 倒せない強敵の、倒せない間（#249・#309。KyotekiService。秒は Kyoteki.mutekiByoOf。倒せるようになった時・
--   去る時・撃破で終えた時に外す）
-- - Ridatsu: 戦場を離れる・船に乗る将（#668。JoninService.setRidatsu。出撃が終わるまで切れない）

-- 理由 → 無敵が切れる時刻（呼ぶ側の時計。JoninService は os.clock）。切れない理由は math.huge
export type Jotai = { [string]: number }

local Muteki = {}

Muteki.riyuList = { "Musou", "Kyoteki", "Ridatsu" }

-- 理由 riyu の無敵を made（時刻）まで掛ける。nil で、その理由だけを外す。ほかの理由の期限は変えない
function Muteki.kakeru(jotai: Jotai, riyu: string, made: number?)
	jotai[riyu] = made
end

-- 時刻 now に無敵か（どれか 1 つの理由の期限が残っている）
function Muteki.ka(jotai: Jotai?, now: number): boolean
	if not jotai then
		return false
	end
	for _, made in jotai do
		if now < made then
			return true
		end
	end
	return false
end

-- 時刻 now に残っている理由の並び（名前の順。確認用の窓口）
function Muteki.riyuOf(jotai: Jotai?, now: number): { string }
	local list = {}
	for riyu, made in jotai or {} do
		if now < made then
			table.insert(list, riyu)
		end
	end
	table.sort(list)
	return list
end

-- 時刻 now に残っている理由が riyu だけか（#681）。強敵の無敵だけの間は「当たったが減らない」、乱舞の途中や戦場を離れる間（ほかの
-- 理由も残っている）は「当たらない」と分けるのに使う
function Muteki.dakeKa(jotai: Jotai?, riyu: string, now: number): boolean
	local list = Muteki.riyuOf(jotai, now)
	return #list == 1 and list[1] == riyu
end

return Muteki
