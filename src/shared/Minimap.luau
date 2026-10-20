--!strict
-- ミニマップの描き方の計算と、サーバーが複製する Attribute の名前。描くのはクライアントの MinimapController、
-- 範囲と出撃メンバーの位置の複製はサーバーの MinimapService。Roblox の API は使わない。
--
-- - 北（ワールドの z の -）を上にする。地図の座標は左上が (0, 0) のピクセルで、右が x の +、下が y の +
-- - 範囲は出撃したステージの区画の範囲の目印。長い辺を地図の一辺に合わせ、縦横の縮尺はそろえる
-- - 範囲の外の位置は地図の縁に寄せて出す（clampToMap）
-- - 範囲と拠点の目印は向きを持てる。範囲は、目印を囲むワールドの軸にそろえた四角にする（boundsOf）
-- - 向きは北から時計回りの度（東が 90）
-- - 詳細を出す、見ている味方部隊（#119）は、自分のキャラクターの位置から測って、カメラの水平の向きから Config.luau の
--   Minimap 節の ChumokuAngle 度以内の味方部隊のうち、向きの差が一番小さい部隊（chumokuKohoOf）。キャラクターから
--   ChumokuMinDistance スタッド以内の部隊は向きの候補にしない（そばの守備が、向いた先の遠くの部隊より先に選ばれないように。
--   カメラの位置から測ると、カメラが向くキャラクターのそばの部隊はいつもほぼ正面になる。#119 の PM判断 10/20 朝の案A）。
--   切り替えは、別の部隊が ChumokuDelay 秒続けて角度の中で一番になってから（nextChumoku）。角度の中に味方部隊がいない間は、
--   今の部隊のまま（遠くの部隊を一度見たら、向き直って戦っている間も詳細を出し続ける）。まだ選んでいないか、今の部隊が
--   いなくなったら、すぐ角度の中の部隊、いなければ自分に一番近い味方部隊（nearestOf。そばの部隊も入る）へ移る
-- - そばの上忍（部隊を失った上忍か、上忍に率いられた部隊）だけは、キャラクターから ChumokuNearMin より離れていて、
--   カメラの向きから ChumokuNearAngle 度以内（画面の中央）に ChumokuNearDelay 秒続けて捉えたときに選べる
--   （#119 の PM判断 10/20 18:29 の「意図して画面中央に捉え続けた場合だけ選べる例外」。ChumokuNearAngle を 0 にすると
--   今までどおり、そばの上忍も向きの候補にしない）。守備などの上忍のいない部隊は、そばなら今までどおり候補にしない
-- - 部隊を失って生き残った味方の上忍も、見ている対象の候補に入れる（#119 の PM判断 10/20 18:29。そばの守備と取り違えない）。
--   候補の ID は部隊 ID と重ならないよう、上忍の ID に JONIN_CHUMOKU_PREFIX を付ける（joninChumokuIdOf・joninOfChumoku）
-- - 詳細の見出しの所在（shozaiOf）は、拠点の範囲の中ならその拠点の名前、外なら範囲の縁から ShozaiNearDistance スタッド以内の
--   一番近い拠点の「{名前}の近く」、それより遠ければ近い2つの拠点の「{A}と{B}の間」

local Config = require("./Config")

export type Params = Config.MinimapSection

-- 見ている味方部隊の候補。位置は水平の (x, z)。jonin は上忍か（部隊を失った上忍か、倒れていない上忍に率いられた部隊）
export type ChumokuKoho = {
	id: string,
	x: number,
	z: number,
	jonin: boolean?,
}

-- 所在を決めるための拠点。位置は中心の水平の (x, z)、sizeX・sizeZ は目印の幅と奥行き（拠点の Configuration の Size）、
-- yaw は目印の向き（北から時計回りの度。拠点の Configuration の Yaw）
export type ShozaiKyoten = {
	name: string,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	yaw: number,
}

-- 見ている味方部隊の選び方の状態。current は詳細を出している部隊、pending は切り替える候補で、since は候補になった時刻
export type Chumoku = {
	current: string?,
	pending: string?,
	since: number,
}

local Minimap = {}

-- 出撃したステージの区画の範囲の中心と大きさ。workspace の Attribute で、Vector2 の X と Y にワールドの X と Z
Minimap.CENTER_ATTRIBUTE = "MinimapCenter"
Minimap.SIZE_ATTRIBUTE = "MinimapSize"
-- 出撃メンバーの位置（Vector2 の X と Y にワールドの X と Z）と向き（北から時計回りの度）。Player の Attribute
Minimap.POSITION_ATTRIBUTE = "MinimapPosition"
Minimap.FACING_ATTRIBUTE = "MinimapFacing"
-- 窓口の SetChumoku が決める、見ている味方部隊の部隊 ID（確認用）。Player の Attribute で、あればカメラの向きより先に使う
Minimap.CHUMOKU_ATTRIBUTE = "MinimapChumoku"

-- 見ている対象の候補に入れる、部隊を失った味方の上忍の ID の頭（部隊 ID と重ならないように付ける）
Minimap.JONIN_CHUMOKU_PREFIX = "Jonin:"

-- 範囲の大きさ sizeX・sizeZ（スタッド）を一辺 mapSize（ピクセル）の地図に収める縮尺（1 スタッドあたりのピクセル）
function Minimap.scaleOf(sizeX: number, sizeZ: number, mapSize: number): number
	local longest = math.max(sizeX, sizeZ)
	if longest <= 0 then
		return 0
	end
	return mapSize / longest
end

-- ワールドの (x, z) を地図のピクセルの位置にする。centerX・centerZ は範囲の中心、scale は縮尺、mapSize は地図の一辺
function Minimap.toMap(
	x: number,
	z: number,
	centerX: number,
	centerZ: number,
	scale: number,
	mapSize: number
): (number, number)
	return mapSize / 2 + (x - centerX) * scale, mapSize / 2 + (z - centerZ) * scale
end

-- 地図のピクセルの位置を地図の中に収める。範囲の外にいる仲間を地図の縁に出すときに使う。
-- margin を渡すと、縁から margin だけ内側に収める（丸が地図の外で切れないように、丸の半径を渡す）
function Minimap.clampToMap(px: number, py: number, mapSize: number, margin: number?): (number, number)
	local inset = math.clamp(margin or 0, 0, mapSize / 2)
	return math.clamp(px, inset, mapSize - inset), math.clamp(py, inset, mapSize - inset)
end

-- 向きのある目印のパーツを囲む、ワールドの軸にそろえた四角の大きさ（X と Z）。
-- rightX・rightZ、upX・upZ、backX・backZ はパーツの CFrame の XVector・YVector・ZVector の X と Z、
-- sizeX・sizeY・sizeZ はパーツの Size
function Minimap.boundsOf(
	rightX: number,
	rightZ: number,
	upX: number,
	upZ: number,
	backX: number,
	backZ: number,
	sizeX: number,
	sizeY: number,
	sizeZ: number
): (number, number)
	local extentX = math.abs(rightX) * sizeX + math.abs(upX) * sizeY + math.abs(backX) * sizeZ
	local extentZ = math.abs(rightZ) * sizeX + math.abs(upZ) * sizeY + math.abs(backZ) * sizeZ
	return extentX, extentZ
end

-- 水平の向き (lookX, lookZ) を、北から時計回りの度（0 以上 360 未満）にする。向きが無ければ 0
function Minimap.facingOf(lookX: number, lookZ: number): number
	if lookX == 0 and lookZ == 0 then
		return 0
	end
	local degrees = math.deg(math.atan2(lookX, -lookZ))
	return degrees % 360
end

-- カメラの水平の向き (lookX, lookZ) と、起点 (originX, originZ) から点 (x, z) への向きの差（度）。
-- 点が起点と重なれば 0
local function angleTo(originX: number, originZ: number, lookX: number, lookZ: number, x: number, z: number): number
	local dx, dz = x - originX, z - originZ
	local distance = math.sqrt(dx * dx + dz * dz)
	local lookLength = math.sqrt(lookX * lookX + lookZ * lookZ)
	if distance < 1e-6 or lookLength < 1e-6 then
		return 0
	end
	local cos = (dx * lookX + dz * lookZ) / (distance * lookLength)
	return math.deg(math.acos(math.clamp(cos, -1, 1)))
end

-- 見ている味方部隊の候補。起点 (originX, originZ)（自分のキャラクターの位置。いなければカメラの位置）から、カメラの水平の向き
-- (lookX, lookZ) の ChumokuAngle 度以内の部隊のうち、向きの差が一番小さい部隊（同じなら部隊 ID の順）。起点から
-- ChumokuMinDistance スタッド以内の部隊は候補にしない。ただし、そばの上忍（jonin）は ChumokuNearMin より離れていて
-- ChumokuNearAngle 度以内なら候補にする。2つ目の値は、選んだ候補がそばの上忍か（切り替えの猶予を ChumokuNearDelay にする）。
-- 無いか、カメラが真下を向いて水平の向きが無ければ nil
function Minimap.chumokuKohoOf(
	kohoList: { ChumokuKoho },
	originX: number,
	originZ: number,
	lookX: number,
	lookZ: number,
	params: Params?
): (string?, boolean)
	local p = params or Config.Minimap
	if math.sqrt(lookX * lookX + lookZ * lookZ) < 1e-3 then
		return nil, false
	end
	local minDistance = p.ChumokuMinDistance
	local best: ChumokuKoho? = nil
	local bestAngle = math.huge
	local bestNear = false
	for _, koho in kohoList do
		local dx, dz = koho.x - originX, koho.z - originZ
		local distance2 = dx * dx + dz * dz
		local limit = p.ChumokuAngle
		local near = distance2 <= minDistance * minDistance
		if near then
			-- そばの上忍だけは、足元（ChumokuNearMin 以内）でなく画面の中央に捉えたときに候補にする
			if koho.jonin ~= true or p.ChumokuNearAngle <= 0 or distance2 <= p.ChumokuNearMin * p.ChumokuNearMin then
				continue
			end
			limit = p.ChumokuNearAngle
		end
		local angle = angleTo(originX, originZ, lookX, lookZ, koho.x, koho.z)
		if angle <= limit then
			local current = best
			if current == nil or angle < bestAngle or (angle == bestAngle and koho.id < current.id) then
				best = koho
				bestAngle = angle
				bestNear = near
			end
		end
	end
	return if best then best.id else nil, bestNear
end

-- (x, z) に一番近い部隊（同じなら部隊 ID の順）。部隊が無ければ nil
function Minimap.nearestOf(kohoList: { ChumokuKoho }, x: number, z: number): string?
	local nearest: ChumokuKoho? = nil
	local nearestDistance = math.huge
	for _, koho in kohoList do
		local dx, dz = koho.x - x, koho.z - z
		local distance = dx * dx + dz * dz
		local current = nearest
		if current == nil or distance < nearestDistance or (distance == nearestDistance and koho.id < current.id) then
			nearest = koho
			nearestDistance = distance
		end
	end
	return if nearest then nearest.id else nil
end

-- 見ている味方部隊を決め直す。koho はカメラの向きの角度の中の候補（chumokuKohoOf。無ければ nil）、nearest は自分に一番近い
-- 味方部隊（nearestOf）、alive は今いる味方部隊の ID、now は今の時刻（秒）、kohoNear は候補がそばの上忍か（chumokuKohoOf の
-- 2つ目の値）。まだ選んでいないか、今の部隊がいなくなったら、すぐ候補へ（候補が無ければ一番近い部隊へ）移る。
-- 候補が無い間は今の部隊のまま。候補が今の部隊と違えば、同じ候補が ChumokuDelay 秒（そばの上忍は ChumokuNearDelay 秒）
-- 続いてから切り替える。引数の表は書き換えない
function Minimap.nextChumoku(
	state: Chumoku,
	koho: string?,
	nearest: string?,
	alive: { [string]: boolean },
	now: number,
	params: Params?,
	kohoNear: boolean?
): Chumoku
	local p = params or Config.Minimap
	local current = state.current
	if current == nil or not alive[current] then
		return { current = koho or nearest, pending = nil, since = now }
	end
	if koho == nil or koho == current then
		return { current = current, pending = nil, since = now }
	end
	if state.pending ~= koho then
		return { current = current, pending = koho, since = now }
	end
	if now - state.since >= (if kohoNear then p.ChumokuNearDelay else p.ChumokuDelay) then
		return { current = koho, pending = nil, since = now }
	end
	return { current = current, pending = koho, since = state.since }
end

-- 部隊を失った上忍 id を、見ている対象の候補の ID にする
function Minimap.joninChumokuIdOf(id: string): string
	return Minimap.JONIN_CHUMOKU_PREFIX .. id
end

-- 見ている対象の候補の ID が上忍なら、その上忍の ID。部隊の ID か nil なら nil
function Minimap.joninOfChumoku(chumoku: string?): string?
	local prefix = Minimap.JONIN_CHUMOKU_PREFIX
	if chumoku == nil or string.sub(chumoku, 1, #prefix) ~= prefix or #chumoku == #prefix then
		return nil
	end
	return string.sub(chumoku, #prefix + 1)
end

-- (x, z) から拠点の範囲の縁までの水平の距離（スタッド）。範囲の中なら 0
local function distanceToKyoten(kyoten: ShozaiKyoten, x: number, z: number): number
	local angle = math.rad(kyoten.yaw)
	local dx, dz = x - kyoten.x, z - kyoten.z
	-- 目印の幅の向き（北を向いた目印では東）と奥行きの向き（同じく南）の成分
	local across = dx * math.cos(angle) + dz * math.sin(angle)
	local along = -dx * math.sin(angle) + dz * math.cos(angle)
	local outX = math.max(math.abs(across) - kyoten.sizeX / 2, 0)
	local outZ = math.max(math.abs(along) - kyoten.sizeZ / 2, 0)
	return math.sqrt(outX * outX + outZ * outZ)
end

-- (x, z) の所在の文。拠点の範囲の中ならその拠点の名前（範囲が重なれば中心に近い拠点）、外なら、範囲の縁から
-- ShozaiNearDistance スタッド以内の一番近い拠点の「{名前}の近く」、それより遠ければ近い2つの拠点の「{A}と{B}の間」
-- （拠点が1つだけなら「{名前}の近く」）。近さは範囲の縁から測り、同じなら名前の順。拠点が無ければ nil
function Minimap.shozaiOf(x: number, z: number, kyotenList: { ShozaiKyoten }, params: Params?): string?
	local p = params or Config.Minimap
	type Kouho = { name: string, distance: number, center: number }
	local list: { Kouho } = {}
	for _, kyoten in kyotenList do
		local dx, dz = x - kyoten.x, z - kyoten.z
		table.insert(list, {
			name = kyoten.name,
			distance = distanceToKyoten(kyoten, x, z),
			center = dx * dx + dz * dz,
		})
	end
	if #list == 0 then
		return nil
	end
	table.sort(list, function(a: Kouho, b: Kouho): boolean
		if a.distance ~= b.distance then
			return a.distance < b.distance
		elseif a.center ~= b.center then
			return a.center < b.center
		end
		return a.name < b.name
	end)
	local nearest = list[1]
	if nearest.distance <= 0 then
		return nearest.name
	elseif nearest.distance <= p.ShozaiNearDistance or #list == 1 then
		return `{nearest.name}の近く`
	end
	return `{nearest.name}と{list[2].name}の間`
end

return Minimap
