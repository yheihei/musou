--!strict
-- ミニマップの描き方の計算と、サーバーが複製する Attribute の名前。描くのはクライアントの MinimapController、
-- 範囲と出撃メンバーの位置の複製はサーバーの MinimapService。Roblox の API は使わない。
--
-- - 北（ワールドの z の -）を上にする。地図の座標は左上が (0, 0) のピクセルで、右が x の +、下が y の +
-- - 範囲は出撃したステージの区画の範囲の目印。長い辺を地図の一辺に合わせ、縦横の縮尺はそろえる
-- - 範囲の外の位置は地図の縁に寄せて出す（clampToMap）
-- - 範囲と拠点の目印は向きを持てる。範囲は、目印を囲むワールドの軸にそろえた四角にする（boundsOf）
-- - 向きは北から時計回りの度（東が 90）
-- - 見ている対象の選び方の部品（#119）。今はミニマップの下の詳細の2段の注目（ReplicatedStorage.Shared.ChumokuNidan）が、
--   両軍の武将（倒れていない上忍と首領）を候補にして使う（#119 の PM判断 2026-10-23 21:14 から。前は味方部隊と、部隊を失った
--   味方の上忍を候補にしていた）。候補を渡す側が、自分から ChumokuMaxDistance 以内の武将だけに絞る
--   - 向きの候補（chumokuKohoOf）は、自分のキャラクターの位置から測って、カメラの水平の向きから Config.luau の Minimap 節の
--     ChumokuAngle 度以内の候補のうち、向きの差が一番小さいもの。キャラクターから ChumokuMinDistance スタッド以内の候補は
--     向きの候補にしない（そばの対象が、向いた先の遠くの対象より先に選ばれないように。カメラの位置から測ると、カメラが向く
--     キャラクターのそばの対象はいつもほぼ正面になる。#119 の PM判断 10/20 朝の案A）
--   - そばの上忍（jonin の印の候補。ChumokuNidan の候補はどれも武将なので全部）だけは、キャラクターから ChumokuNearMin より
--     離れていて、カメラの向きから ChumokuNearAngle 度以内（画面の中央）に ChumokuNearDelay 秒続けて捉えたときに選べる
--     （#119 の PM判断 10/20 18:29 の「意図して画面中央に捉え続けた場合だけ選べる例外」。ChumokuNearAngle を 0 にすると、
--     そばの上忍も向きの候補にしない）。jonin の印の無い候補は、そばなら候補にしない
--   - 切り替え（nextChumoku）は、別の候補が ChumokuDelay 秒続けて角度の中で一番になってから。角度の中に候補がいない間は
--     今の対象のまま。まだ選んでいなければ、待たずに角度の中の候補へ、いなければ渡された移り先（nearest）へ移る。
--     今の対象がいなくなったら（alive に無い）、待たずに移り先（ChumokuNidan は反対側の段の武将か、自分に一番近い武将を渡す）へ
--     移り、角度の中の別の候補へは ChumokuDelay 秒の猶予の後に移る（#119 の PM判断 2026-10-29 09:45）
-- - 候補の ID は、部隊 ID と重ならないよう、上忍と首領の ID に JONIN_CHUMOKU_PREFIX を付ける（joninChumokuIdOf。
--   ChumokuNidan は将ごとにこの ID を使うので、率いる部隊が替わっても同じ将のまま）

local Config = require("./Config")

export type Params = Config.MinimapSection

-- 見ている対象の候補。位置は水平の (x, z)。jonin は上忍か（そばでも画面の中央に捉え続ければ選べる。ChumokuNidan の
-- 候補は武将なのでいつも true）
export type ChumokuKoho = {
	id: string,
	x: number,
	z: number,
	jonin: boolean?,
}

-- 見ている対象の選び方の状態。current は今の対象、pending は切り替える候補で、since は候補になった時刻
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
-- 窓口の SetChumoku が決める、詳細の2段の注目にする武将の候補 ID（ChumokuNidan の ID。確認用）。Player の Attribute で、
-- あればカメラの向きより先に使う
Minimap.CHUMOKU_ATTRIBUTE = "MinimapChumoku"

-- 窓口の SetNiseNakama が書く、仮の仲間の位置（確認用。1 人のテストプレイで仲間の印の見え方を確かめる）。Player の Attribute で、
-- 「x,z」を「;」でつないだ文字列（ワールドの X と Z）。その人の画面の地図にだけ、仲間の印として足す
Minimap.NISE_NAKAMA_ATTRIBUTE = "MinimapNiseNakama"
-- 仮の仲間の数の上限（パーティーの仲間は 3 人まで。集合の比較に少し余裕を持たせる）
Minimap.NISE_NAKAMA_MAX = 8

-- 見ている対象の候補にする上忍と首領の ID の頭（部隊 ID と重ならないように付ける）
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

-- 向きの候補。起点 (originX, originZ)（自分のキャラクターの位置。いなければカメラの位置）から、カメラの水平の向き
-- (lookX, lookZ) の ChumokuAngle 度以内の候補のうち、向きの差が一番小さいもの（同じなら ID の順）。起点から
-- ChumokuMinDistance スタッド以内の候補は向きの候補にしない。ただし、そばの上忍（jonin）は ChumokuNearMin より離れていて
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

-- (x, z) に一番近い候補（同じなら ID の順）。候補が無ければ nil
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

-- 見ている対象を決め直す。koho はカメラの向きの角度の中の候補（chumokuKohoOf。無ければ nil）、nearest は今の対象がいないときの
-- 移り先（ChumokuNidan は反対側の段の武将か、自分に一番近い武将。nearestOf）、alive は今の対象を保てる ID、now は今の時刻（秒）、
-- kohoNear は候補がそばの上忍か（chumokuKohoOf の2つ目の値）。まだ選んでいなければ、すぐ候補へ（候補が無ければ移り先へ）移る
-- （何も出していないので待たない）。今の対象がいなくなったら、すぐ移り先へ（移り先が無ければ候補へ）移り、角度の中の別の候補へは
-- 下のいつもの切り替えで移る（#119 の PM判断 2026-10-29 09:45。前は候補へ待たずに移った）。候補が無い間は今の対象のまま。
-- 候補が今の対象と違えば、同じ候補が ChumokuDelay 秒（そばの上忍は ChumokuNearDelay 秒）続いてから切り替える（候補になった
-- 時刻から数えるので、今の対象がいなくなる前から向いていた候補は、向き始めてからの秒数で切り替える）。引数の表は書き換えない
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
	if current == nil then
		return { current = koho or nearest, pending = nil, since = now }
	end
	if not alive[current] then
		current = nearest or koho
		if current == nil then
			return { current = nil, pending = nil, since = now }
		end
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

-- 上忍か首領 id を、見ている対象の候補の ID にする
-- 仮の仲間の位置を Attribute の文字列にする（小数 1 桁）
function Minimap.niseNakamaTextOf(points: { { x: number, z: number } }): string
	local list: { string } = {}
	for index, point in points do
		if index > Minimap.NISE_NAKAMA_MAX then
			break
		end
		table.insert(list, string.format("%.1f,%.1f", point.x, point.z))
	end
	return table.concat(list, ";")
end

-- Attribute の文字列から仮の仲間の位置を読む。文字列でないか読めない組は飛ばす
function Minimap.niseNakamaOf(text: unknown): { { x: number, z: number } }
	local points: { { x: number, z: number } } = {}
	if type(text) ~= "string" then
		return points
	end
	for kumi in string.gmatch(text, "[^;]+") do
		local xs, zs = string.match(kumi, "^%s*(-?[%d%.]+)%s*,%s*(-?[%d%.]+)%s*$")
		local x, z = tonumber(xs), tonumber(zs)
		if x and z and #points < Minimap.NISE_NAKAMA_MAX then
			table.insert(points, { x = x, z = z })
		end
	end
	return points
end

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

return Minimap
