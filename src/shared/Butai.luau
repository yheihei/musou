--!strict
-- 戦場の部隊のデータ（ADR 0003）。部隊は位置・兵数・士気を持つデータで、視界の外では位置だけを動かす。
-- 開始時の部隊の構成は Haichi.luau、兵数と速さは Config.luau の Butai 節にある。
-- 士気は軍全体の士気に部隊ごとの補正と近くの出来事の補正を足して求める（Shiki.luau）。
-- 位置は水平の (x, z) で持ち、高さは持たない（出現させるときに地面の高さに合わせる）。
-- Roblox の API は使わない。

local Gun = require("./Gun")
local Shiki = require("./Shiki")

-- 水平の位置。x は東、z は南が +（ワールドの座標）
export type Point = { x: number, z: number }

export type Butai = {
	id: string,
	gun: Gun.Gun,
	position: Point,
	-- 兵数（0 以上の整数）
	heisu: number,
	-- 今の士気。交戦の計算に使う
	shiki: number,
	-- 部隊ごとの士気の補正。軍全体の士気に足す（率いる上忍を失うと下がる）
	shikiHosei: number,
	-- 大喝で動揺している間、士気から引く量（setDoyo が軍の倍率を掛けた後の量）。動揺していなければ nil
	doyo: number?,
	-- 率いる上忍のキャラクター ID。率いる上忍のいない部隊は nil
	jonin: string?,
	-- 目指す位置。着いたか、目指す位置が無ければ nil
	mokutekichi: Point?,
	-- 目的地までにたどる経由点（先頭から順に）。たどり着いた点は外す
	keiyuten: { Point },
	-- 最後にいた拠点（開始時の拠点か、着いた拠点）。拠点の外へ出た後も残す
	kyoten: string?,
	-- 目的地が拠点なら、その拠点 ID。着いたら kyoten に移す
	mokutekiKyoten: string?,
	-- 潜んでいる伏兵部隊か。奇襲するまでは交戦の相手を決める対象にも、拠点の守備と攻める軍にも数えない
	fukuhei: boolean?,
}

export type Tsunagari = {
	kyotenA: string,
	kyotenB: string,
	-- kyotenA から kyotenB へたどる順の経由点（両端の拠点は含まない）
	keiyuten: { Point },
}

local Butai = {}

-- 2点の水平の距離
function Butai.distance(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 経由点と目的地をたどる順に並べる。目的地が無ければ空
function Butai.routeOf(butai: Butai): { Point }
	local mokutekichi = butai.mokutekichi
	if not mokutekichi then
		return {}
	end
	local route = table.clone(butai.keiyuten)
	table.insert(route, mokutekichi)
	return route
end

-- position から route の点を順にたどり、distance スタッド進んだ位置と、まだたどり着いていない点を返す。
-- 点にたどり着いたら次の点へ向かい、余った距離はそのまま次の点へ持ち越す。最後の点に着いたら止まる。
-- 引数の表は書き換えない
function Butai.advance(position: Point, route: { Point }, distance: number): (Point, { Point })
	local current = { x = position.x, z = position.z }
	local remaining = math.max(distance, 0)
	local index = 1
	while index <= #route do
		local target = route[index]
		local gap = Butai.distance(current, target)
		if gap > remaining then
			local ratio = remaining / gap
			current = {
				x = current.x + (target.x - current.x) * ratio,
				z = current.z + (target.z - current.z) * ratio,
			}
			break
		end
		remaining -= gap
		current = { x = target.x, z = target.z }
		index += 1
	end
	local rest = {}
	for i = index, #route do
		table.insert(rest, route[i])
	end
	return current, rest
end

-- 部隊を dt 秒ぶん、速さ speed（スタッド/秒）で動かすときに通る点（step と同じ進み方で、たどり着く経由点と止まる位置。
-- 今の位置は含まない）。目的地が無ければ空。部隊は書き換えない（進める前に、その一歩が落石の岩を横切らないかを見る。#99）
function Butai.stepPath(butai: Butai, speed: number, dt: number): { Point }
	local route = Butai.routeOf(butai)
	if #route == 0 then
		return {}
	end
	local position, rest = Butai.advance(butai.position, route, speed * dt)
	local path: { Point } = {}
	for index = 1, #route - #rest do
		table.insert(path, { x = route[index].x, z = route[index].z })
	end
	local last = path[#path]
	if not last or last.x ~= position.x or last.z ~= position.z then
		table.insert(path, position)
	end
	return path
end

-- 部隊を dt 秒ぶん、速さ speed（スタッド/秒）で目的地へ向けて動かす。目的地に着いたら目的地を外して止まる。
-- 動かしたら true。目的地が無ければ何もしない
function Butai.step(butai: Butai, speed: number, dt: number): boolean
	local route = Butai.routeOf(butai)
	if #route == 0 then
		return false
	end
	local position, rest = Butai.advance(butai.position, route, speed * dt)
	butai.position = position
	if #rest == 0 then
		butai.mokutekichi = nil
		butai.keiyuten = {}
		if butai.mokutekiKyoten then
			butai.kyoten = butai.mokutekiKyoten
			butai.mokutekiKyoten = nil
		end
	else
		butai.mokutekichi = rest[#rest]
		table.remove(rest, #rest)
		butai.keiyuten = rest
	end
	return true
end

-- 目的地を差し替える。keiyuten は目的地までにたどる経由点、kyoten は目的地が拠点ならその拠点 ID。
-- mokutekichi を nil にすると、その場で止まる
function Butai.setMokutekichi(butai: Butai, mokutekichi: Point?, keiyuten: { Point }?, kyoten: string?)
	butai.mokutekichi = if mokutekichi then { x = mokutekichi.x, z = mokutekichi.z } else nil
	butai.keiyuten = if mokutekichi and keiyuten then table.clone(keiyuten) else {}
	butai.mokutekiKyoten = if mokutekichi then kyoten else nil
end

-- 士気を amount だけずっと下げる（奇襲されたときなど）。下げた分は部隊ごとの補正にも残し、
-- 軍全体の士気から士気を求め直しても下がったままにする。今の士気は 0 未満にはしない。
-- 実際に下げる量は、amount に部隊の軍の倍率を掛けたもの（Shiki.sageRyo。#233、本人の依頼 2026-12-01「敵の士気が落ちすぎ」。
-- 敵軍の部隊は半分）。部隊の士気をずっと下げる入口はここ1つで、下げた量を返す
function Butai.lowerShiki(butai: Butai, amount: number, params: Shiki.Params?): number
	local ryo = Shiki.sageRyo(butai.gun, amount, params)
	butai.shiki = math.max(butai.shiki - ryo, 0)
	butai.shikiHosei -= ryo
	return ryo
end

-- 率いる上忍を失った部隊を残し、士気だけを shikiLoss 下げる（lowerShiki と同じ入口。軍の倍率が掛かり、0 未満にはしない）。
-- 下げた分は部隊ごとの補正にも残し、軍全体の士気から士気を求め直しても下がったままにする
function Butai.loseJonin(butai: Butai, shikiLoss: number, params: Shiki.Params?)
	butai.jonin = nil
	Butai.lowerShiki(butai, shikiLoss, params)
end

-- 大喝で動揺させる（動揺の間だけ士気を amount 下げる）か、動揺を解く（nil を渡す）。doyo に持つのは、amount に部隊の軍の
-- 倍率を掛けた実際に引く量（Shiki.sageRyo。#233。窓口の DumpShiki の doyo と、実際の下がり方が食い違わない）
function Butai.setDoyo(butai: Butai, amount: number?, params: Shiki.Params?)
	butai.doyo = if amount then Shiki.sageRyo(butai.gun, amount, params) else nil
end

-- 兵数を delta だけ増減する。0 未満にはしない。増減した後の兵数を返す
function Butai.changeHeisu(butai: Butai, delta: number): number
	butai.heisu = math.max(math.floor(butai.heisu + delta), 0)
	return butai.heisu
end

-- 兵数の下限 kagen のある部隊が、before から after へ減るときの、減らした後の兵数。kagen より下へは減らさない（もう kagen
-- 以下の部隊は before のまま。増やしはしない）。下限が無い（nil・0 以下）ときと、減らない変化は after のまま
-- （囲まれている人物の部隊。#159 の PM判断 2026-11-27 17:10 の do 2）
function Butai.kagenDeTomeru(before: number, after: number, kagen: number?): number
	if not kagen or kagen <= 0 or after >= before then
		return after
	end
	return math.max(after, math.min(kagen, before))
end

-- 交戦中の部隊が、目指す相手の拠点の中心へ進み続けるか（#644。本人 2026-12-25「入り口で停止して戦ってる時があるけど、拠点の中に
-- 入って戦ってほしい」）。aite は交戦の相手の部隊すべての位置と、その拠点の範囲の中か。どれも中にいて、一番近い相手が tomaru より
-- 遠い間だけ進む。範囲の外の相手が混じっていれば（道で横から当たられたなど）、その場にとどまって戦う
function Butai.semekomuKa(position: Point, aite: { { position: Point, naka: boolean } }, tomaru: number): boolean
	local chikai = math.huge
	for _, item in aite do
		if not item.naka then
			return false
		end
		chikai = math.min(chikai, Butai.distance(position, item.position))
	end
	return #aite > 0 and chikai > tomaru
end

-- 拠点 from から拠点 to へ、つながりの道をたどるときの経由点（from → to の順）。
-- 2つの拠点が1本のつながりで結ばれていなければ nil
function Butai.keiyutenBetween(tsunagariList: { Tsunagari }, from: string, to: string): { Point }?
	for _, tsunagari in tsunagariList do
		if tsunagari.kyotenA == from and tsunagari.kyotenB == to then
			return table.clone(tsunagari.keiyuten)
		elseif tsunagari.kyotenA == to and tsunagari.kyotenB == from then
			local reversed = {}
			for index = #tsunagari.keiyuten, 1, -1 do
				table.insert(reversed, tsunagari.keiyuten[index])
			end
			return reversed
		end
	end
	return nil
end

-- 折れ線 points（点が 2 つ以上）へ位置 position を写した所。一番近い区間の番号（points[n] から points[n + 1]）と、その区間の始めの
-- 点からの距離、折れ線からの離れを返す。同じ近さなら前の区間
function Butai.utsusu(points: { Point }, position: Point): (number, number, number)
	local best, bestSaki, bestGap = 1, 0, math.huge
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local length2 = dx * dx + dz * dz
		local t = if length2 > 0
			then math.clamp(((position.x - a.x) * dx + (position.z - a.z) * dz) / length2, 0, 1)
			else 0
		local gap = Butai.distance(position, { x = a.x + dx * t, z = a.z + dz * t })
		if gap < bestGap then
			best, bestSaki, bestGap = index, math.sqrt(length2) * t, gap
		end
	end
	return best, bestSaki, bestGap
end

-- 拠点の中心 start から経由点 keiyuten をたどって goal へ向かう道のうち、position より先の経由点（start → keiyuten → goal を
-- 結んだ線で position に一番近い区間の、終わりの点から後の経由点。同じ近さなら前の区間）。道の途中にいる部隊を道の先の拠点へ
-- 向かわせ直すときに、通り過ぎた経由点へ戻らない（#99。戻ると、後ろに落とされた落石の岩を横切る）。start の近くにいれば
-- keiyuten の写しのまま
function Butai.keiyutenAhead(start: Point, keiyuten: { Point }, goal: Point, position: Point): { Point }
	local points: { Point } = { start }
	for _, point in keiyuten do
		table.insert(points, point)
	end
	table.insert(points, goal)
	local best = Butai.utsusu(points, position)
	local result: { Point } = {}
	for index = best, #keiyuten do
		table.insert(result, { x = keiyuten[index].x, z = keiyuten[index].z })
	end
	return result
end

-- 拠点へ続く道 1 本。start は相手側の拠点の中心、keiyuten は start から目指す拠点への順の経由点
export type Michi = { start: Point, keiyuten: { Point } }

-- 拠点の中心 goal へ続く道 michiList のうち、position に一番近い道の、position より先の経由点（goal は含まない。#682）。一番近い道
-- からも hanare より離れていれば nil（道の上にいない）。最後に着いた拠点から決める keiyutenBetween と違い、今いる所だけで決めるので、
-- 拠点の中心まで歩かずに行き先を替えた隊や、来た道を戻る隊も、道の途中からたどれる（U 字の道で、尾根をまっすぐ越えない）
function Butai.michizoiOf(michiList: { Michi }, goal: Point, position: Point, hanare: number): { Point }?
	local best: { Point }? = nil
	local bestKukan, bestGap = 1, math.huge
	for _, michi in michiList do
		local points: { Point } = { michi.start }
		for _, point in michi.keiyuten do
			table.insert(points, point)
		end
		table.insert(points, goal)
		local kukan, _, gap = Butai.utsusu(points, position)
		if gap < bestGap then
			best, bestKukan, bestGap = points, kukan, gap
		end
	end
	if not best or bestGap > hanare then
		return nil
	end
	local result: { Point } = {}
	for index = bestKukan + 1, #best - 1 do
		table.insert(result, { x = best[index].x, z = best[index].z })
	end
	return result
end

return Butai
