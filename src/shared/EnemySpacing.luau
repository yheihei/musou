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
-- - 同じ相手を狙う将が 2 人以上いるときは、相手の周りの角度だけをずらして、止まる位置を分ける（semeNarabi。#196）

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
-- spin は同じ位置に重なった敵からずらす向き（ラジアン）。敵ごとに違う値を渡す。省くとプレイヤーの周りの横の向き。
-- kaku を渡すと、止まる位置を今の敵の側ではなく、プレイヤーから見たその向き（ラジアン。kakuOf）に取る（#196 の semeNarabi）
function EnemySpacing.goal(
	enemy: Point,
	radius: number,
	target: Point,
	standOff: number,
	neighbors: { Neighbor },
	spin: number?,
	kaku: number?
): Goal
	local dx, dz = enemy.x - target.x, enemy.z - target.z
	local distance = math.sqrt(dx * dx + dz * dz)
	-- プレイヤーと同じ位置にいるときは、決まった向き（東）へ下がる
	local awayX, awayZ = 1, 0
	if kaku then
		awayX, awayZ = math.cos(kaku), math.sin(kaku)
	elseif distance > 1e-6 then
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

-- 同じ相手を狙う将 1 人（#196）。kaku は相手の中心から見た今の向き（ラジアン。kakuOf）、mae は前の判断でずらした側
-- （SemeNarabi の gawa。初めてか、ずらしていなければ省く）
export type Semete = { id: string, kaku: number, mae: number? }

-- 将 1 人の止まる向き。kaku は相手の中心から見た向き（ラジアン）、gawa はずらした側（1 は角度の増える側、-1 は減る側、
-- 0 はずらしていない = kaku は渡した向きのまま）
export type SemeNarabi = { kaku: number, gawa: number }

-- あける角度ちょうどの 2 人を、近いと数えない幅（ラジアン。小数の誤差で、止まった将の向きが行ったり来たりしないように）
local SEME_FUCHI = 1e-6

-- 中心 center から見た点 point の向き（ラジアン。東が 0、+z の側が正）。同じ点は 0（Kata.approachPoint が東へ離れるのと同じ）
function EnemySpacing.kakuOf(center: Point, point: Point): number
	local dx, dz = point.x - center.x, point.z - center.z
	if dx * dx + dz * dz < 1e-12 then
		return 0
	end
	return math.atan2(dz, dx)
end

-- 相手の中心から standOff の輪の上で、止まる位置どうしを aida（スタッド）あける角度（ラジアン）。ninzu 人が輪に収まらなければ、
-- 等分の角度まで縮める。aida か standOff が 0 以下なら 0（ずらさない）
function EnemySpacing.semeHabaOf(aida: number, standOff: number, ninzu: number): number
	if aida <= 0 or standOff <= 0 then
		return 0
	end
	local haba = 2 * math.asin(math.min(1, aida / (2 * standOff)))
	if ninzu > 0 then
		haba = math.min(haba, 2 * math.pi / ninzu)
	end
	return haba
end

-- 同じ相手を狙う将どうしの、止まる位置どうしをあける間（スタッド）と、将どうしにも重なった分のずらし（goal の neighbors）を
-- 一緒に掛けるか（#196 の PM判断 2026-11-29 20:11「両方掛ける。角度の間は体の間以上にそろえる」）。aida は Config の Kasanari 節の
-- SemeAida、karadaAida は体の間（いちばん大きい体の半径 × 2 + 縁の余分な間。重なった分のずらしが効き始める距離）、standOff は
-- 相手の中心から止まる位置までの距離、ninzu は同じ相手を狙う将の数。
-- - 体の間（aida のほうが広ければ aida）で並べても、相手の周りの輪に 1 人ぶんの空きが残るなら、その間で並べて両方掛ける。
--   止まる位置どうしが体の間以上あくので、止まった 2 人は重なった分で押し合わない
-- - 空きが残らない人数（輪がちょうど埋まるか、収まらない）では、aida のまま角度だけをずらす（前と同じ動き）。止まる位置
--   どうしが体の間より狭いと押し合って行ったり来たりし、輪がちょうど埋まると押す側が決まらない
-- - aida か standOff が 0 以下なら 0 と false（ずらさない）
function EnemySpacing.semeAidaOf(aida: number, karadaAida: number, standOff: number, ninzu: number): (number, boolean)
	if aida <= 0 or standOff <= 0 then
		return 0, false
	end
	local hiroi = math.max(aida, karadaAida)
	local haba = 2 * math.asin(math.min(1, hiroi / (2 * standOff)))
	if (ninzu + 1) * haba <= 2 * math.pi + SEME_FUCHI then
		return hiroi, true
	end
	return aida, false
end

-- 角度の差 a − b を −π 以上 π 未満に収める
local function kakuSa(a: number, b: number): number
	return (a - b + math.pi) % (2 * math.pi) - math.pi
end

-- 向き kaku を、先に置いた向き oita のどれからも haba 以上離れるまで、側 gawa（1 か -1）へ押した向きと、押した角度の合計。
-- 押す向きは変えないので、置いた数の回数で終わる（輪に収まらないときは、押し切れないまま返す）
local function semeOsu(kaku: number, oita: { number }, haba: number, gawa: number): (number, number)
	local k, ugoki = kaku, 0
	for _ = 1, #oita do
		local ugoita = false
		for _, q in oita do
			local d = kakuSa(k, q)
			if math.abs(d) < haba - SEME_FUCHI then
				local susumu = haba - gawa * d
				k += gawa * susumu
				ugoki += susumu
				ugoita = true
			end
		end
		if not ugoita then
			break
		end
	end
	return k, ugoki
end

-- 同じ相手を狙う将 list の、相手の周りの止まる向き（#196 の PM判断 2026-11-29 17:15。同じ相手を狙って止まった将どうしが
-- 同じ位置に重なり、予兆の出どころが読めなかった）。ID → 向き。変えるのは相手の周りの角度だけ（相手からの距離は呼ぶ側の
-- 今までの値のまま）。
-- - ID の順に置く。いちばん前の将は今の向きのまま。後の将は、先に置いた将の向きから haba（ラジアン。semeHabaOf）以上
--   離れていれば今の向きのまま（gawa = 0）。近ければ、先に置いた将のどれからも haba 離れる向きまで、片方の側へ押す
-- - 押す側は、押す角度の小さい側（同じなら角度の増える側）。その側へ歩けば次の判断でもその側が近いので、入れ替わらない
-- - 前の判断で押した側 mae があれば、逆の側のほうが haba × nebari より近くなるまで、同じ側のまま（同じ将は同じ側）
-- - 1 人だけか、haba が 0 以下なら、全員が今の向きのまま
function EnemySpacing.semeNarabi(list: { Semete }, haba: number, nebari: number?): { [string]: SemeNarabi }
	local kekka: { [string]: SemeNarabi } = {}
	if #list < 2 or haba <= 0 then
		for _, semete in list do
			kekka[semete.id] = { kaku = semete.kaku, gawa = 0 }
		end
		return kekka
	end
	local jun = table.clone(list)
	table.sort(jun, function(a: Semete, b: Semete): boolean
		return a.id < b.id
	end)
	local shikii = haba * (nebari or 0)
	local oita: { number } = {}
	for _, semete in jun do
		local kaku, gawa = semete.kaku, 0
		local fueru, fueruUgoki = semeOsu(kaku, oita, haba, 1)
		if fueruUgoki > 0 then
			local heru, heruUgoki = semeOsu(kaku, oita, haba, -1)
			gawa = 1
			if semete.mae == 1 then
				if fueruUgoki - heruUgoki > shikii then
					gawa = -1
				end
			elseif semete.mae == -1 then
				if heruUgoki - fueruUgoki <= shikii then
					gawa = -1
				end
			elseif heruUgoki < fueruUgoki - SEME_FUCHI then
				gawa = -1
			end
			kaku = if gawa == 1 then fueru else heru
		end
		table.insert(oita, kaku)
		kekka[semete.id] = { kaku = kaku, gawa = gawa }
	end
	return kekka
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
