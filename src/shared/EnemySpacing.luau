--!strict
-- 敵（下忍の個体と窓口で出した敵）がプレイヤーを囲むときの立ち位置。敵は体ではプレイヤーにも敵にもぶつからないので
-- （CollisionGroups）、重ならないように立ち位置を計算で決める。Roblox の API は使わない。
--
-- - 敵はプレイヤーの中心から手前の距離（standOff）で止まる。プレイヤーの中まで入らない
-- - 止まる位置は、プレイヤーから見て今の敵の側。プレイヤーが近づいてきたら、敵は下がって間をあける
-- - 近くの敵と体（半径の和）が重なっていたら、重なった分だけ離れる向きへずらす
-- - ずらした位置がプレイヤーの中心から手前の距離より近ければ、手前の距離まで外へ押し戻す
--   （周りの敵に押されて、プレイヤーの中へ入り込まないように）
-- - まったく同じ位置に重なった敵どうしは、敵ごとに違う向き（spin）へずらす（同じ向きだと離れないため）
-- - プレイヤーの近くでは、向かう位置へ少しずつ進む（stepToward）。途中の位置も手前の距離より内側へは入れず、
--   囲みの輪の上を回り込む（2点を結ぶ弦をまっすぐ歩くと、プレイヤーの中を通るため）
-- - 位置は水平の (x, z) で扱う
-- - 狙う相手のいない体（戻る位置へ歩く・立っている）と、上忍・首領・付いてくる人物の体も、同じ計算で重なりをよける
--   （zure・modoriSaki。#196）。体の一覧は、サーバーの Kasanari.luau が軍と種類をまたいで集める
-- - 狙う相手のいない下忍は、将の体の周りの穴（Config の Kasanari 節の ShoAna）を戻る位置にせず、横を回る（anaSoto・anaYoke）

export type Point = { x: number, z: number }

-- 近くの敵。半径は体の横幅の半分
export type Neighbor = { x: number, z: number, radius: number }

export type Goal = {
	-- 向かう位置
	point: Point,
	-- 今の敵からプレイヤーの中心までの水平の距離
	distance: number,
	-- 近くの敵と重なっていて、ずらしたか
	shifted: boolean,
}

local EnemySpacing = {}

-- 止まる位置からこの距離（スタッド）より離れていなければ、歩かずにその場で止まる（行ったり来たりしないように）
EnemySpacing.TOLERANCE = 0.75

-- 敵の今の位置 enemy（半径 radius）から、プレイヤーの中心 target を囲むときに向かう位置。
-- standOff はプレイヤーの中心から止まる位置までの距離、neighbors はほかの敵。
-- spin は同じ位置に重なった敵からずらす向き（ラジアン）。敵ごとに違う値を渡す。省くとプレイヤーの周りの横の向き
function EnemySpacing.goal(
	enemy: Point,
	radius: number,
	target: Point,
	standOff: number,
	neighbors: { Neighbor },
	spin: number?
): Goal
	local dx, dz = enemy.x - target.x, enemy.z - target.z
	local distance = math.sqrt(dx * dx + dz * dz)
	-- プレイヤーと同じ位置にいるときは、決まった向き（東）へ下がる
	local awayX, awayZ = 1, 0
	if distance > 1e-6 then
		awayX, awayZ = dx / distance, dz / distance
	end
	local x, z = target.x + awayX * standOff, target.z + awayZ * standOff

	-- 同じ位置に重なっているときは、敵ごとの向き（無ければプレイヤーの周りの横の向き）へずらす
	local shiftX, shiftZ = EnemySpacing.zure(enemy, radius, neighbors, spin, -awayZ, awayX)
	local shifted = shiftX ~= 0 or shiftZ ~= 0
	local gx, gz = x + shiftX, z + shiftZ
	local rx, rz = gx - target.x, gz - target.z
	local reach = math.sqrt(rx * rx + rz * rz)
	if reach < standOff then
		if reach > 1e-6 then
			gx, gz = target.x + rx / reach * standOff, target.z + rz / reach * standOff
		else
			gx, gz = x, z
		end
	end
	return { point = { x = gx, z = gz }, distance = distance, shifted = shifted }
end

-- 体（今の位置 here、半径 radius）が近くの体 neighbors と重なっている分だけ、離れる向きへずらす量（x, z）。重なっていなければ
-- (0, 0)。まったく同じ位置に重なった相手からは、体ごとの向き spin（ラジアン）へ、無ければ (sameX, sameZ)（省くと東）へずらす
function EnemySpacing.zure(
	here: Point,
	radius: number,
	neighbors: { Neighbor },
	spin: number?,
	sameX: number?,
	sameZ: number?
): (number, number)
	local shiftX, shiftZ = 0, 0
	for _, other in neighbors do
		local ox, oz = here.x - other.x, here.z - other.z
		local gap = math.sqrt(ox * ox + oz * oz)
		local overlap = radius + other.radius - gap
		if overlap > 0 then
			local nx, nz = sameX or 1, sameZ or 0
			if spin then
				nx, nz = math.cos(spin), math.sin(spin)
			end
			if gap > 1e-6 then
				nx, nz = ox / gap, oz / gap
			end
			shiftX += nx * overlap
			shiftZ += nz * overlap
		end
	end
	return shiftX, shiftZ
end

-- 番号 bango（1 から）の体が、まったく同じ位置に重なった相手からずれる向き（ラジアン）。黄金角で回すので、番号が違えば
-- 向きが重ならない（同じ点から同じ道を同じ速さで進む 2 人が、いつまでも重なったままにならないように。#196）
function EnemySpacing.spinOf(bango: number): number
	return (bango * 2.399963229728653) % (2 * math.pi)
end

-- 名前 id の体の spinOf（上忍・首領・付いてくる人物は番号を持たないので、ID の文字から決まった番号を作る）
function EnemySpacing.spinOfId(id: string): number
	local h = 0
	for i = 1, #id do
		h = (h * 31 + string.byte(id, i)) % 9973
	end
	return EnemySpacing.spinOf(h + 1)
end

-- 体（半径 radius）を point に出すときの、ほかの体に重ならない位置（#196）。kasanaru は、その位置に置くとほかの体に重なるかを
-- 返す関数。point が空いていれば point。重なるなら、体ごとの向き spin から 6 方向（60 度ずつ）の、体 2 つぶんと yoyu だけ
-- 離れた点のうち、空いている最初の点。どこも重なるなら point（出すのをやめない）
function EnemySpacing.akiOf(
	point: Point,
	radius: number,
	yoyu: number,
	spin: number,
	kasanaru: (x: number, z: number) -> boolean
): Point
	if not kasanaru(point.x, point.z) then
		return { x = point.x, z = point.z }
	end
	local kyori = radius * 2 + yoyu
	for k = 0, 5 do
		local kaku = spin + k * math.pi / 3
		local x, z = point.x + math.cos(kaku) * kyori, point.z + math.sin(kaku) * kyori
		if not kasanaru(x, z) then
			return { x = x, z = z }
		end
	end
	return { x = point.x, z = point.z }
end

-- 狙う相手のいない体（戻る位置 home へ歩く・立っている）の歩く先と、歩くか（#196）。体は互いにぶつからないので、近くの体と
-- 重なった分だけ横へずらして、同じ戻る位置へ向かう体どうしが重なったまま歩かないようにする。
-- - 重なりが minZure より小さければずらさない（立っている体が小刻みに動かないように）
-- - 戻る位置から homeRadius より離れていて、重なっていなければ、michi（道を回り込む次の点。省くと home）へ歩く（今までと同じ）
-- - 離れていて重なっていれば、michi の向きへ mae スタッド進んだ点（michi が近ければ michi）を、重なった分だけずらした点へ歩く
--   （遠い戻る位置そのものをずらすと、長い道では向きがほとんど変わらず、重なったまま歩き続けるため）
-- - 戻る位置の近くにいて重なっていれば、今の位置からずらした点へ 1 歩よける。重なっていなければ歩かない
-- - ずらす量は maxZure まで（大勢に囲まれても、戻る位置から遠くへ弾き出さない）
function EnemySpacing.modoriSaki(
	here: Point,
	radius: number,
	home: Point,
	homeRadius: number,
	neighbors: { Neighbor },
	spin: number?,
	minZure: number,
	maxZure: number,
	michi: Point?,
	mae: number?
): (Point, boolean)
	local sx, sz = EnemySpacing.zure(here, radius, neighbors, spin)
	local nagasa = math.sqrt(sx * sx + sz * sz)
	if nagasa < minZure then
		sx, sz, nagasa = 0, 0, 0
	elseif nagasa > maxZure then
		sx, sz = sx / nagasa * maxZure, sz / nagasa * maxZure
	end
	local dx, dz = home.x - here.x, home.z - here.z
	if dx * dx + dz * dz > homeRadius * homeRadius then
		local saki = michi or home
		if nagasa <= 0 then
			return { x = saki.x, z = saki.z }, true
		end
		local mx, mz = saki.x - here.x, saki.z - here.z
		local kyori = math.sqrt(mx * mx + mz * mz)
		local susumu = math.min(kyori, mae or homeRadius)
		if kyori > 1e-6 then
			mx, mz = mx / kyori * susumu, mz / kyori * susumu
		else
			mx, mz = 0, 0
		end
		return { x = here.x + mx + sx, z = here.z + mz + sz }, true
	end
	if nagasa > 0 then
		return { x = here.x + sx, z = here.z + sz }, true
	end
	return { x = here.x, z = here.z }, false
end

-- 穴の縁の内と外を分ける幅（スタッド）。縁の上の点を、穴の中と数えない
local ANA_FUCHI = 0.05

-- 点 point が穴 ana（中心 x・z と半径 radius の円。将の体の周り。#196）の中なら、中心から離れる向きの穴の縁へ出した点。
-- 中心と同じ点は、体ごとの向き spin（ラジアン。省くと東）へ出す。どの穴の中でもなければ point のまま。穴が重なっていて、
-- 出した先が別の穴の中になるときは、もう 1 回だけ出し直す
function EnemySpacing.anaSoto(point: Point, ana: { Neighbor }, spin: number?): Point
	local x, z = point.x, point.z
	for _ = 1, 2 do
		local ugoita = false
		for _, a in ana do
			local dx, dz = x - a.x, z - a.z
			if math.abs(dx) < a.radius and math.abs(dz) < a.radius then
				local d = math.sqrt(dx * dx + dz * dz)
				if d < a.radius - ANA_FUCHI then
					local nx, nz = 1, 0
					if spin then
						nx, nz = math.cos(spin), math.sin(spin)
					end
					if d > 1e-6 then
						nx, nz = dx / d, dz / d
					end
					x, z = a.x + nx * a.radius, a.z + nz * a.radius
					ugoita = true
				end
			end
		end
		if not ugoita then
			break
		end
	end
	return { x = x, z = z }
end

-- 狙う相手のいない体（今の位置 here）の歩く先 saki と歩くか aruku（modoriSaki の結果）を、穴 ana をよけるように直す（#196。
-- 重なった分だけずらす modoriSaki だけでは、同じ列を歩く将の体を、戻る位置へ歩く下忍が通り抜けた）。
-- - 穴の中にいて歩いているなら、いちばん深く入っている穴の、歩く向きの横の縁（穴の中心から、歩く線のある側へ半径だけ
--   離れた点。中心が線の真上なら spin で決めた側）へ出る
-- - 穴の中にいて立っているなら、中心から離れる向きの縁へ出る
-- - 穴の外にいて、歩く線が miru スタッド先までに穴を横切るなら、いちばん手前の穴の横の縁へ回る
-- - どれでもなければ saki と aruku のまま（穴が無ければ、いつもそのまま）
function EnemySpacing.anaYoke(
	here: Point,
	saki: Point,
	aruku: boolean,
	ana: { Neighbor },
	spin: number?,
	miru: number
): (Point, boolean)
	if #ana == 0 then
		return saki, aruku
	end
	local dx, dz = saki.x - here.x, saki.z - here.z
	local nagasa = math.sqrt(dx * dx + dz * dz)
	local susumu = aruku and nagasa > 1e-6
	local ux, uz = 0, 0
	if susumu then
		ux, uz = dx / nagasa, dz / nagasa
	end
	local erabi: Neighbor? = nil
	local erabiNaka = false
	local erabiAtai = math.huge
	for _, a in ana do
		local ax, az = a.x - here.x, a.z - here.z
		local fuchi = a.radius - ANA_FUCHI
		local d2 = ax * ax + az * az
		if d2 < fuchi * fuchi then
			-- 穴の中。中心にいちばん近い穴を選ぶ
			if not erabiNaka or d2 < erabiAtai then
				erabi, erabiNaka, erabiAtai = a, true, d2
			end
		elseif not erabiNaka and susumu then
			-- 穴の外。歩く線の上で中心にいちばん近い点（miru 先まで）が穴の中なら横切る。手前の穴を選ぶ
			local t = ax * ux + az * uz
			if t > 0 then
				local tc = math.min(t, nagasa, miru)
				local cx, cz = ax - ux * tc, az - uz * tc
				if cx * cx + cz * cz < fuchi * fuchi and t < erabiAtai then
					erabi, erabiAtai = a, t
				end
			end
		end
	end
	if not erabi then
		return saki, aruku
	end
	if not susumu then
		local ax, az = here.x - erabi.x, here.z - erabi.z
		local d = math.sqrt(ax * ax + az * az)
		local nx, nz = 1, 0
		if spin then
			nx, nz = math.cos(spin), math.sin(spin)
		end
		if d > 1e-6 then
			nx, nz = ax / d, az / d
		end
		return { x = erabi.x + nx * erabi.radius, z = erabi.z + nz * erabi.radius }, true
	end
	-- 歩く向きの左の向きは (-uz, ux)。中心が線の左にあれば右へ、右にあれば左へ回る
	local hidari = (erabi.x - here.x) * -uz + (erabi.z - here.z) * ux
	local muki = if spin and math.sin(spin) < 0 then -1 else 1
	if hidari > 1e-3 then
		muki = -1
	elseif hidari < -1e-3 then
		muki = 1
	end
	return { x = erabi.x - uz * muki * erabi.radius, z = erabi.z + ux * muki * erabi.radius }, true
end

-- 今の位置 enemy から向かう位置 goal へ、maxStep だけ進んだ途中の位置（goal が近ければ goal）。
-- 途中の位置がプレイヤーの中心 target から standOff より近ければ、standOff まで外へ押し出す
function EnemySpacing.stepToward(enemy: Point, goal: Point, target: Point, standOff: number, maxStep: number): Point
	local dx, dz = goal.x - enemy.x, goal.z - enemy.z
	local length = math.sqrt(dx * dx + dz * dz)
	local x, z = goal.x, goal.z
	if length > maxStep then
		x, z = enemy.x + dx / length * maxStep, enemy.z + dz / length * maxStep
	end
	local rx, rz = x - target.x, z - target.z
	local reach = math.sqrt(rx * rx + rz * rz)
	if reach < standOff and reach > 1e-6 then
		x, z = target.x + rx / reach * standOff, target.z + rz / reach * standOff
	end
	return { x = x, z = z }
end

-- 向かう位置へ歩くか。止まる位置の近くにいて、ほかの敵とも重なっていなければ歩かない
function EnemySpacing.shouldMove(goal: Goal, standOff: number, tolerance: number?): boolean
	return goal.shifted or math.abs(goal.distance - standOff) > (tolerance or EnemySpacing.TOLERANCE)
end

return EnemySpacing
