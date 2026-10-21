--!strict
-- 秘計の落石の岩を試合の終わりまで残すか（#114 の PM判断 2026-10-21 20:03 の比べる設定）の判断。
-- 値は Config.luau の Rakuseki 節にある。岩を落とす・消す・区間を塞ぐのはサーバーの RakusekiService。
-- Roblox の API は使わない。
--
-- - 試合の終わりは、決着・出撃し直し・ロビーへの戻り（秘計の効果をすべて解除するとき）。残した岩もそこで消える
-- - 残すのは、比べる設定が入っていて、区画の残してよい地点（Rakuseki 節の Eizoku.Chiten）に書いた地点の岩だけ。
--   残さない岩は、今までどおり Hikei 節の Duration.Rakuseki の秒で消える
-- - 書いた地点でも、塞ぐ区間（つながり）の両端が、その区間を通らずにほかのつながりでつながらなければ残さない（一本道）。
--   同じ軍を塞いで残している岩の区間も通れないものとして数え、合わせて両端が切れるなら残さない（分断）。
--   残すかは岩を落とした順に決めるので、先に残した岩は後から落とした岩で変わらない
-- - 迂回できるかは、ステージのつながりの形だけで決める（拠点の所属・時間で消える岩・兵糧庫は見ない）。
--   相手の拠点を取り返さないと通れない道も迂回路に数える。占領を込みにした部隊の迂回と帰還は、テストプレイで確かめる

local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")

-- 塞ぐ区間（つながりの両端の拠点 ID。向きは問わない）
export type Kukan = { kyotenA: string, kyotenB: string }

-- 岩を残さない理由
-- - Settei 比べる設定が切
-- - Taishogai 区画の残してよい地点（Rakuseki 節の Eizoku.Chiten）に無い
-- - Ipponmichi 一本道。塞ぐと区間の両端がほかのつながりでつながらない
-- - Bundan 分断。同じ軍を塞いで残している岩と合わせると、区間の両端がつながらない
export type Riyu = "Settei" | "Taishogai" | "Ipponmichi" | "Bundan"

-- 落とした岩。落とした順に並べて渡す
export type Iwa = {
	-- 落石地点 ID
	chiten: string,
	kukan: Kukan,
	-- 通れなくした軍（発動者の相手の軍）
	gun: Gun.Gun,
}

-- 岩ごとに決めたこと。残さないときは理由を添える
export type Kekka = { nokosu: boolean, riyu: Riyu? }

local Rakuseki = {}

-- 区画の残してよい地点の ID（Rakuseki 節の Eizoku.Chiten。表は写し）。書いていない区画は空
function Rakuseki.taishoOf(kukaku: string): { string }
	return table.clone(Config.Rakuseki.Eizoku.Chiten[kukaku] or {})
end

-- 区間を塞いでも、両端の拠点がほかのつながりでつながるか（迂回路があるか）。
-- tsunagari はステージのつながりの全部、fusagi はほかに通れないものとして数える区間（同じ軍を塞いで残している岩の区間）。
-- 同じ両端のつながりは向きによらず同じ区間とみなす。両端の拠点がつながりに無ければ false
function Rakuseki.ukaiDekiru(tsunagari: { Kukan }, kukan: Kukan, fusagi: { Kukan }?): boolean
	local closed: { [string]: boolean } = { [Haichi.pairKey(kukan.kyotenA, kukan.kyotenB)] = true }
	for _, item in fusagi or {} do
		closed[Haichi.pairKey(item.kyotenA, item.kyotenB)] = true
	end
	local neighbors: { [string]: { string } } = {}
	for _, item in tsunagari do
		if not closed[Haichi.pairKey(item.kyotenA, item.kyotenB)] then
			neighbors[item.kyotenA] = neighbors[item.kyotenA] or {}
			table.insert(neighbors[item.kyotenA], item.kyotenB)
			neighbors[item.kyotenB] = neighbors[item.kyotenB] or {}
			table.insert(neighbors[item.kyotenB], item.kyotenA)
		end
	end
	local visited: { [string]: boolean } = { [kukan.kyotenA] = true }
	local queue = { kukan.kyotenA }
	local head = 1
	while head <= #queue do
		local current = queue[head]
		head += 1
		if current == kukan.kyotenB then
			return true
		end
		for _, nextId in neighbors[current] or {} do
			if not visited[nextId] then
				visited[nextId] = true
				table.insert(queue, nextId)
			end
		end
	end
	return false
end

-- 落とした順の岩ごとに、試合の終わりまで残すかを決める。enabled は比べる設定が入っているか、taisho は区画の残してよい地点、
-- tsunagari はステージのつながりの全部。返す表は岩と同じ順
function Rakuseki.kimeru(iwa: { Iwa }, enabled: boolean, taisho: { string }, tsunagari: { Kukan }): { Kekka }
	local result: { Kekka } = {}
	-- 軍ごとの、その軍を塞いで残すと決めた岩の区間
	local nokoshita: { [Gun.Gun]: { Kukan } } = {}
	for index, item in iwa do
		local kekka: Kekka
		if not enabled then
			kekka = { nokosu = false, riyu = "Settei" }
		elseif not table.find(taisho, item.chiten) then
			kekka = { nokosu = false, riyu = "Taishogai" }
		elseif not Rakuseki.ukaiDekiru(tsunagari, item.kukan) then
			kekka = { nokosu = false, riyu = "Ipponmichi" }
		elseif not Rakuseki.ukaiDekiru(tsunagari, item.kukan, nokoshita[item.gun]) then
			kekka = { nokosu = false, riyu = "Bundan" }
		else
			kekka = { nokosu = true, riyu = nil }
			local list = nokoshita[item.gun] or {}
			table.insert(list, item.kukan)
			nokoshita[item.gun] = list
		end
		result[index] = kekka
	end
	return result
end

-- 残すかを決め直した岩の効果の、新しい期限。expiresAt は今の期限、startedAt は岩を落とした時刻、duration は効果時間
-- （Hikei 節の Duration.Rakuseki）。残す岩は期限なし（math.huge）。残さない岩は、今まで残していれば落とした時から
-- duration 秒に戻し（もう過ぎていれば次の確かめで消える）、残していなければ今の期限のまま（窓口で縮めた残りを保つ）
function Rakuseki.kigenOf(expiresAt: number, startedAt: number, nokosu: boolean, duration: number): number
	if nokosu then
		return math.huge
	elseif expiresAt == math.huge then
		return startedAt + duration
	end
	return expiresAt
end

return Rakuseki
