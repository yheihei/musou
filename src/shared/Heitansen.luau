--!strict
-- 兵站線のつながり判定。本陣から同じ軍の拠点をつながりに沿ってたどり、
-- たどり着いた拠点を兵站線につながった拠点、たどり着けない拠点を孤立した拠点とする。
-- Roblox の API は使わない。
--
-- - 相手の軍の拠点と、その軍が通れないつながり（落石で塞いだ区間）の先へは進まない
-- - 孤立しない拠点（兵糧庫）は、たどり着けなくても孤立に数えず、つながった拠点に数える。
--   ただし、そこから先の拠点へは兵站線を延ばさず、本陣からたどり着いた拠点（honjinConnected）にも数えない
-- - どちらの軍にも属さない拠点は、どちらの軍の結果にも入れない
-- - 表に無い拠点を指すつながりは無視する（目印との突き合わせは読み込み時に行う）
-- - 兵站線に入っているつながり（gunOf）は、両端がその軍の本陣からたどり着いた拠点で、その軍が通れるもの。
--   本陣から切れた孤立しない拠点（兵糧庫）どうしが隣り合っても、その間のつながりは兵站線に入れない
--   （#134 の PM判断 2026-10-28 朝。本陣につながる兵站線と見せない）
-- - 兵站線の末端は、本陣でない拠点のうち、その拠点の軍の兵站線に入っているつながり（gunOf）でほかの拠点と
--   結ばれているのが1本だけの拠点（その先へ兵站線が延びていない拠点）。孤立した拠点と、2本以上で結ばれている拠点
--   （その先へ延びているか、環の上にある）は末端でない。本陣から切れた兵糧庫は、入っているつながりが無いので末端でない

local Gun = require("./Gun")

export type Kyoten = {
	id: string,
	-- 所属の軍。どちらにも属さない拠点は nil
	gun: Gun.Gun?,
	honjin: boolean,
	-- 兵站線が切れても孤立しないか（兵糧庫）
	neverIsolated: boolean?,
}

export type Tsunagari = {
	-- 両端の拠点 ID
	kyotenA: string,
	kyotenB: string,
	-- 通れない軍。落石で塞いだ区間は、相手の軍にだけ通れなくする（兵站線を切るのは相手の軍だけ。岩が止める移動は両軍で、
	-- 方針の道のりは Rakuseki.tsukoFukaOf。#114 の PM判断 2026-10-24）
	blocked: { [Gun.Gun]: boolean }?,
}

export type GunResult = {
	-- 兵站線につながった拠点（本陣からたどり着いた拠点と、たどり着けない孤立しない拠点）
	connected: { [string]: boolean },
	-- 本陣からたどり着いた拠点（connected から、たどり着けずに孤立しない拠点として入れた拠点を除いたもの）
	honjinConnected: { [string]: boolean },
	-- 孤立した拠点
	isolated: { [string]: boolean },
}

export type Result = { [Gun.Gun]: GunResult }

local Heitansen = {}

-- 軍ごとに、兵站線につながった拠点と孤立した拠点を求める
function Heitansen.compute(kyotenList: { Kyoten }, tsunagariList: { Tsunagari }): Result
	local byId: { [string]: Kyoten } = {}
	for _, kyoten in kyotenList do
		byId[kyoten.id] = kyoten
	end

	-- 拠点 ID から、つながった先の拠点 ID とそのつながりの一覧を引く
	local neighbors: { [string]: { { id: string, tsunagari: Tsunagari } } } = {}
	for _, tsunagari in tsunagariList do
		if byId[tsunagari.kyotenA] and byId[tsunagari.kyotenB] then
			for _, pair in { { tsunagari.kyotenA, tsunagari.kyotenB }, { tsunagari.kyotenB, tsunagari.kyotenA } } do
				local from, to = pair[1], pair[2]
				neighbors[from] = neighbors[from] or {}
				table.insert(neighbors[from], { id = to, tsunagari = tsunagari })
			end
		end
	end

	local result = {} :: Result
	for _, gun in Gun.list do
		local connected: { [string]: boolean } = {}
		local queue: { string } = {}
		for _, kyoten in kyotenList do
			if kyoten.gun == gun and kyoten.honjin and not connected[kyoten.id] then
				connected[kyoten.id] = true
				table.insert(queue, kyoten.id)
			end
		end

		-- 本陣から幅優先でたどる。たどった拠点は connected に入れるので、環があっても止まる
		local head = 1
		while head <= #queue do
			local from = queue[head]
			head += 1
			for _, neighbor in neighbors[from] or {} do
				local blocked = neighbor.tsunagari.blocked
				local passable = not (blocked and blocked[gun])
				if passable and not connected[neighbor.id] and byId[neighbor.id].gun == gun then
					connected[neighbor.id] = true
					table.insert(queue, neighbor.id)
				end
			end
		end

		local honjinConnected = table.clone(connected)
		local isolated: { [string]: boolean } = {}
		for _, kyoten in kyotenList do
			if kyoten.gun == gun and not connected[kyoten.id] then
				if kyoten.neverIsolated then
					connected[kyoten.id] = true
				else
					isolated[kyoten.id] = true
				end
			end
		end
		result[gun] = { connected = connected, honjinConnected = honjinConnected, isolated = isolated }
	end
	return result
end

-- 拠点が兵站線につながっているか。所属が gun でない拠点は false
function Heitansen.isConnected(result: Result, gun: Gun.Gun, kyotenId: string): boolean
	return result[gun].connected[kyotenId] == true
end

-- つながりが入っている兵站線の軍。両端がその軍の本陣からたどり着いた拠点（honjinConnected）で、その軍が通れる
-- つながりなら、その軍。どちらの兵站線にも入っていなければ nil。本陣から切れた孤立しない拠点（兵糧庫）は、孤立せず
-- つながった拠点（connected）に入るが、兵糧庫どうしが隣り合うだけのつながりは兵站線に入れない
function Heitansen.gunOf(result: Result, tsunagari: Tsunagari): Gun.Gun?
	for _, gun in Gun.list do
		local blocked = tsunagari.blocked
		local passable = not (blocked and blocked[gun])
		local reached = result[gun].honjinConnected
		if passable and reached[tsunagari.kyotenA] and reached[tsunagari.kyotenB] then
			return gun
		end
	end
	return nil
end

-- 拠点がその拠点の軍の兵站線の末端か。本陣でない拠点のうち、その軍の兵站線に入っているつながり（gunOf）で
-- ほかの拠点と結ばれているのが1本だけなら末端。どちらの軍にも属さない拠点と本陣は末端でない
function Heitansen.isMattan(result: Result, tsunagariList: { Tsunagari }, kyoten: Kyoten): boolean
	local gun = kyoten.gun
	if gun == nil or kyoten.honjin then
		return false
	end
	local count = 0
	for _, tsunagari in tsunagariList do
		local touches = tsunagari.kyotenA == kyoten.id or tsunagari.kyotenB == kyoten.id
		if touches and Heitansen.gunOf(result, tsunagari) == gun then
			count += 1
		end
	end
	return count == 1
end

return Heitansen
