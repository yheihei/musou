--!strict
-- 将の大技（無双。型の MusouHatsudo）の予兆の記録（#202 の計測用）。岩爺 3 人の乱舞の予兆が重なるかを、出した時刻から読む。
-- 記録するだけで、型の抽選・待ち・予兆・当たりは変えない。JoninKotaiService が型を出した時に書き、窓口の DumpYochoRireki で読む。
-- 残す件数は Config.luau の Kata 節の YochoRirekiMax。Roblox の API は使わない。
--
-- - 1 件は、将の ID・軍・型 ID・予兆の開始時刻・予兆の長さ（予備動作の秒）・判定の出ている秒・出した位置
-- - 件数の上限を超えたら、古いものから捨てる
-- - 重なり（kasanariOf）は、ほかの将の大技と時間が重なっている数。予兆どうし（yocho）と、予兆の開始から判定の終わりまで
--   どうし（atari）を分けて数える。同じ将の大技どうしと、相手の軍の将の大技（味方として駆けつけた将など）は数えない

local Config = require("./Config")
local Gun = require("./Gun")

export type Kiroku = {
	-- 将の ID（上忍か首領のキャラクター ID）と軍と型 ID
	jonin: string,
	gun: Gun.Gun,
	kata: string,
	-- 予兆の開始時刻（秒。呼ぶ側の時計。サーバー時刻）
	at: number,
	-- 予兆の長さ（予備動作の秒）と、判定の出ている秒
	nagasa: number,
	active: number,
	-- 出した位置（水平）
	x: number,
	z: number,
}

export type Rireki = {
	list: { Kiroku },
	max: number,
}

export type Kasanari = {
	-- 予兆（at から nagasa 秒）が重なっている、同じ軍のほかの将の大技の数
	yocho: number,
	-- 予兆の開始から判定の終わり（at から nagasa + active 秒）までが重なっている、同じ軍のほかの将の大技の数
	atari: number,
	-- 同じ軍の 1 つ前の大技（誰のものでも）の予兆の開始からの秒。その軍の最初の 1 件は nil
	kankaku: number?,
}

local YochoRireki = {}

-- 空の記録。max は残す件数（省くと Config の値）
function YochoRireki.new(max: number?): Rireki
	return { list = {}, max = math.max(math.floor(max or Config.Kata.YochoRirekiMax or 0), 0) }
end

-- 1 件足す。上限を超えたら古いものから捨てる
function YochoRireki.kaku(rireki: Rireki, kiroku: Kiroku)
	if rireki.max <= 0 then
		return
	end
	table.insert(rireki.list, kiroku)
	while #rireki.list > rireki.max do
		table.remove(rireki.list, 1)
	end
end

-- 全部消す
function YochoRireki.kesu(rireki: Rireki)
	table.clear(rireki.list)
end

-- 直近の kensu 件（古い順。省くと全部）。表は写し
function YochoRireki.chokkin(rireki: Rireki, kensu: number?): { Kiroku }
	local count = #rireki.list
	local take = if kensu then math.clamp(math.floor(kensu), 0, count) else count
	return table.move(rireki.list, count - take + 1, count, 1, {})
end

local function kasanaru(aAt: number, aNagasa: number, bAt: number, bNagasa: number): boolean
	return aAt < bAt + bNagasa and bAt < aAt + aNagasa
end

-- 一覧 list（古い順）の 1 件ごとの重なり（同じ順）
function YochoRireki.kasanariOf(list: { Kiroku }): { Kasanari }
	local result: { Kasanari } = {}
	for index, kiroku in list do
		local yocho, atari = 0, 0
		for other, aite in list do
			if other ~= index and aite.gun == kiroku.gun and aite.jonin ~= kiroku.jonin then
				if kasanaru(kiroku.at, kiroku.nagasa, aite.at, aite.nagasa) then
					yocho += 1
				end
				if kasanaru(kiroku.at, kiroku.nagasa + kiroku.active, aite.at, aite.nagasa + aite.active) then
					atari += 1
				end
			end
		end
		local mae: Kiroku? = nil
		for other = index - 1, 1, -1 do
			if list[other].gun == kiroku.gun then
				mae = list[other]
				break
			end
		end
		result[index] = { yocho = yocho, atari = atari, kankaku = if mae then kiroku.at - mae.at else nil }
	end
	return result
end

return YochoRireki
