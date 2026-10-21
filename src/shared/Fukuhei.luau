--!strict
-- 秘計の伏兵の奇襲の判定。潜んでいる伏兵部隊に、相手の部隊・上忍か首領の本人・プレイヤーが近づいたら奇襲する。
-- 距離は Config.luau の Fukuhei 節にある。Roblox の API は使わない。
--
-- - 奇襲の相手は、伏兵部隊から KishuRadius 以内に中心がある相手の軍の部隊のうち、一番近いもの（きっかけ Butai）。
--   潜んでいる部隊（相手の伏兵部隊）と、兵数の無い部隊は数えない。距離が同じなら一覧の先の部隊
-- - 相手の部隊が来ていなくても、味方軍の伏兵部隊は、倒れていない相手の軍の上忍か首領の本人が JoninKishuRadius 以内に
--   来たら奇襲する（きっかけ Jonin。#113 の PM判断 2026-10-21 19:57）。一番近い本人をきっかけにし、その上忍が兵数の
--   ある部隊を率いていれば、その部隊を交戦の相手にする（部隊の中心の距離・兵数・交戦中か・攻め先は条件にしない）。
--   首領と、部隊を失った上忍なら、交戦する部隊は無い。本人の位置は呼ぶ側が渡す（個体が出ていれば個体の位置）。
--   敵軍の伏兵部隊には広げない
-- - 相手の部隊も上忍も首領も来ていなくても、伏兵部隊の相手の軍がプレイヤーの軍（味方軍）で、KishuRadius 以内に
--   生きているプレイヤーがいれば奇襲する（きっかけ Player。交戦する部隊は無い）
-- - 奇襲した味方軍の伏兵部隊が攻略の方針に入るときの担当の拠点（tantoOf）は、奇襲した位置に一番近い自分の軍の拠点

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.FukuheiSection

-- 水平の位置。x は東、z は南が +（ワールドの座標）
export type Point = { x: number, z: number }

export type Unit = {
	id: string,
	gun: Gun.Gun,
	position: Point,
	heisu: number,
	-- 潜んでいる伏兵部隊か
	fukuhei: boolean?,
}

-- 上忍か首領の本人
export type Jonin = {
	-- キャラクター ID
	id: string,
	gun: Gun.Gun,
	-- 本人の水平の位置（個体が出ていれば個体の位置）
	position: Point,
	-- 率いる部隊の ID。首領と、部隊を失った上忍は nil
	butai: string?,
	-- 倒れているか
	defeated: boolean?,
}

-- 奇襲のきっかけ。Butai は相手の部隊の中心、Jonin は相手の上忍か首領の本人、Player はプレイヤー
export type Kikkake = "Butai" | "Jonin" | "Player"

-- 奇襲の判定の結果
export type Kishu = {
	kikkake: Kikkake,
	-- 交戦する相手の部隊の ID。無ければ nil
	target: string?,
	-- きっかけになった上忍か首領のキャラクター ID（Jonin のときだけ）
	jonin: string?,
	-- 伏兵部隊からきっかけまでの水平の距離（Butai は部隊の中心、Jonin は本人、Player はプレイヤーまで）
	distance: number,
}

-- 担当の拠点を選ぶ拠点。gun はどちらにも属さなければ nil
export type Kyoten = {
	id: string,
	gun: Gun.Gun?,
	x: number,
	z: number,
}

local Fukuhei = {}

-- プレイヤーの軍
Fukuhei.PLAYER_GUN = "Mikatagun" :: Gun.Gun

local function distance(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 奇襲の相手になる部隊か（相手の軍の、兵数のある、潜んでいない部隊）
local function isAite(unit: Unit, opponent: Gun.Gun): boolean
	return unit.gun == opponent and unit.heisu > 0 and not unit.fukuhei
end

-- 伏兵部隊 fukuhei が奇襲するか。奇襲するならきっかけと交戦する相手の部隊を、しなければ nil を返す。
-- units は戦場の部隊、players は生きているプレイヤーの位置、joninList は上忍と首領の本人（倒れた上忍も入れてよい。
-- 省くと上忍と首領の本人では奇襲しない）
function Fukuhei.kishuOf(
	fukuhei: Unit,
	units: { Unit },
	players: { Point },
	params: Params?,
	joninList: { Jonin }?
): Kishu?
	local p = params or Config.Fukuhei
	local opponent = Gun.opponentOf(fukuhei.gun)
	local best: string? = nil
	local bestDistance = math.huge
	for _, unit in units do
		if isAite(unit, opponent) then
			local gap = distance(fukuhei.position, unit.position)
			if gap <= p.KishuRadius and gap < bestDistance then
				best = unit.id
				bestDistance = gap
			end
		end
	end
	if best then
		return { kikkake = "Butai", target = best, jonin = nil, distance = bestDistance }
	end
	if fukuhei.gun == Fukuhei.PLAYER_GUN and joninList then
		local nearest: Jonin? = nil
		local nearestDistance = math.huge
		for _, jonin in joninList do
			if jonin.gun == opponent and not jonin.defeated then
				local gap = distance(fukuhei.position, jonin.position)
				if gap <= p.JoninKishuRadius and gap < nearestDistance then
					nearest = jonin
					nearestDistance = gap
				end
			end
		end
		if nearest then
			-- 率いる部隊に兵数があれば交戦の相手にする（中心が遠くても、ほかの部隊と交戦中でも）
			local target: string? = nil
			local led = nearest.butai
			if led then
				for _, unit in units do
					if unit.id == led and isAite(unit, opponent) then
						target = unit.id
						break
					end
				end
			end
			return { kikkake = "Jonin", target = target, jonin = nearest.id, distance = nearestDistance }
		end
	end
	if opponent == Fukuhei.PLAYER_GUN then
		for _, position in players do
			local gap = distance(fukuhei.position, position)
			if gap <= p.KishuRadius then
				return { kikkake = "Player", target = nil, jonin = nil, distance = gap }
			end
		end
	end
	return nil
end

-- 奇襲した伏兵部隊が攻略の方針に入るときの担当の拠点。位置 position に一番近い軍 gun の拠点（中心の距離）。
-- 担当の拠点は、目指す相手の拠点が無いときに戻る拠点で、最後に着いた拠点が無い間はここから来たものとして道のりを測る
-- （HoshinService）。gun の拠点が無ければ一番近い拠点、拠点が無ければ nil。距離が同じなら一覧の先の拠点
function Fukuhei.tantoOf(position: Point, gun: Gun.Gun, kyotenList: { Kyoten }): string?
	local own: string? = nil
	local ownDistance = math.huge
	local any: string? = nil
	local anyDistance = math.huge
	for _, kyoten in kyotenList do
		local gap = distance(position, { x = kyoten.x, z = kyoten.z })
		if kyoten.gun == gun and gap < ownDistance then
			own = kyoten.id
			ownDistance = gap
		end
		if gap < anyDistance then
			any = kyoten.id
			anyDistance = gap
		end
	end
	return own or any
end

return Fukuhei
