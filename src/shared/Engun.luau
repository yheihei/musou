--!strict
-- 近くの味方への短い加勢（#102 の PM判断 2026-11-21・2026-11-27）。Roblox の API は使わない。
--
-- 味方軍の上忍と首領は、持ち場（率いる部隊の位置）を守りながら、近くで実戦の最中の敵軍の将（上忍・首領）へ短く加勢する。
-- - 候補: 敵軍の将が実戦の最中（jissenKa。狙う相手を持つか、Kioku 秒以内に攻撃を受けた）で、加勢する側から KohoHani 以内
-- - 続ける: いったん加勢に入った相手（枠を持っている）は、RidatsuHani まで離れても続ける。超えたら離れる
--   （持ち場からの上限は、呼ぶ側の追いかける範囲がそのまま効く）
-- - 枠: 敵軍の将 1 人に、味方軍の将は ShoWaku 人まで（全軍で囲まない）。空いたら近くの別の将が入れる
-- - 兵の枠（HeiWaku）は、部隊を率いる敵軍の将へ斬りかかる味方軍の下忍の体の上限（単騎の将の Tanki 節の Kogekisha とは別）
-- 与えるダメージは、将の型の威力に ShoBairitsu を掛けて、将への正規の被ダメージの受け口（JoninService.damage）へ渡す

local Config = require("./Config")

local Engun = {}

export type Params = Config.EngunSection

-- 敵軍の将ごとの、加勢に入っている味方軍の将の ID の一覧（入った順）
export type Waku = { [string]: { string } }

-- 敵軍の将が実戦の最中か。neratteiru は狙う相手を持つか、lastAttackedAt は最後に攻撃を受けた時刻（無ければ nil）
function Engun.jissenKa(neratteiru: boolean, now: number, lastAttackedAt: number?, params: Params?): boolean
	local p = params or Config.Engun
	if neratteiru then
		return true
	end
	return lastAttackedAt ~= nil and now - lastAttackedAt <= p.Kioku
end

-- 加勢する側から距離 kyori の敵軍の将が、加勢の相手になるか。motteiru はその将の枠をすでに持っているか
function Engun.kohoKa(kyori: number, motteiru: boolean, jissen: boolean, params: Params?): boolean
	local p = params or Config.Engun
	if not jissen then
		return false
	end
	return kyori <= (if motteiru then p.RidatsuHani else p.KohoHani)
end

-- 枠 waku の中で、敵軍の将 teki の枠を味方軍の将 mikata が持っているか
function Engun.motteiru(waku: Waku, teki: string, mikata: string): boolean
	local list = waku[teki]
	return list ~= nil and table.find(list, mikata) ~= nil
end

-- 敵軍の将 teki の枠に、味方軍の将 mikata が入れるか（すでに持っているか、空きがある）
function Engun.haireru(waku: Waku, teki: string, mikata: string, params: Params?): boolean
	local p = params or Config.Engun
	local list = waku[teki]
	if not list then
		return p.ShoWaku > 0
	end
	return table.find(list, mikata) ~= nil or #list < p.ShoWaku
end

-- 味方軍の将 mikata の持つ枠を、敵軍の将 teki だけにする（teki が nil ならぜんぶ手放す）。waku を書き換える。
-- 入れなければ（枠がいっぱい）何も持たせず false
function Engun.kimeru(waku: Waku, mikata: string, teki: string?, params: Params?): boolean
	for id, list in waku do
		if id ~= teki then
			local at = table.find(list, mikata)
			if at then
				table.remove(list, at)
			end
			if #list == 0 then
				waku[id] = nil
			end
		end
	end
	if not teki then
		return true
	end
	if not Engun.haireru(waku, teki, mikata, params) then
		return false
	end
	local list = waku[teki]
	if not list then
		list = {}
		waku[teki] = list
	end
	if not table.find(list, mikata) then
		table.insert(list, mikata)
	end
	return true
end

-- 集合 teki（場にいる敵軍の将の ID）に無い将の枠と、集合 mikata（場にいる味方軍の将の ID）に無い将の持つ枠を捨てる。
-- waku を書き換える
function Engun.soji(waku: Waku, teki: { [string]: boolean }, mikata: { [string]: boolean })
	for id, list in waku do
		if not teki[id] then
			waku[id] = nil
			continue
		end
		for i = #list, 1, -1 do
			if not mikata[list[i]] then
				table.remove(list, i)
			end
		end
		if #list == 0 then
			waku[id] = nil
		end
	end
end

-- 将の型の威力 power から、敵軍の将へ渡す威力（防御で軽減する前）
function Engun.iryokuOf(power: number, params: Params?): number
	local p = params or Config.Engun
	return math.max(0, power * p.ShoBairitsu)
end

return Engun
