--!strict
-- 再出撃の計算。倒れたプレイヤーは、兵站線につながった自分の軍の安全な拠点のうち、倒れた位置に一番近い拠点から再出撃する。
-- 再出撃のたびにパーティーで共有する兵力を1使う。兵力の初期値・並べる間隔・危険の距離・保護の秒数は Config.luau の Stage 節にある。
-- Roblox の API は使わない。
--
-- - 再出撃する拠点の候補は、自分の軍の拠点のうち兵站線につながったものだけ（孤立した拠点と相手の軍の拠点は選ばない）
-- - 候補のうち、危険な拠点は選ばない（#117 の PM判断で #103 の決まりに足した）。危険は次のどれか
--   - 交戦中（相手の軍の部隊が範囲の中にいるか、範囲の中の自分の軍の部隊が交戦している。Kosen）
--   - 中心から SaishutsugekiKiken の中に敵の体（下忍の個体・窓口で出した敵・上忍と首領の個体）がいる（Kotai）
--   - 中心から SaishutsugekiButaiKiken の中に敵の部隊か上忍・首領のデータがいる（Butai。個体が出ていなくても数える）
-- - 距離は拠点の中心までの水平の距離。同じ距離なら一覧の先の拠点
-- - 候補がすべて危険なら、自分の軍の本陣（兵站線につながったもの）の退避側から出す（Taihi）。
--   出た人は SaishutsugekiHogo 秒まで被ダメージと被弾の反応を受けない（保護はサービス側で付ける）
-- - 退避側は、本陣の範囲のうち近くの敵の重心から一番遠い縁の手前（SaishutsugekiTaihiMargin 内側）。
--   近くに敵がいなければ相手の本陣の反対側、それも無ければ範囲の後ろ（向きの +Z）
-- - 自分の軍の本陣も無いときは、危険な候補のうち一番近い拠点から出す（Kiken。本陣を失えば負けが先に決まる）
-- - 拠点の中では、出撃した順に東西へ間隔をあけて並べる（パーティーの上限人数で一回りする）。退避側では縁に沿って並べる
-- - 兵力が0のときは再出撃しない

local Config = require("./Config")
local Gun = require("./Gun")

-- 再出撃する拠点の候補
export type KyotenInput = {
	id: string,
	gun: Gun.Gun,
	-- 兵站線につながっているか
	connected: boolean,
	-- 中心の水平の位置
	x: number,
	z: number,
	-- 本陣か。省くと false
	honjin: boolean?,
	-- 交戦中か（相手の軍の部隊が範囲の中にいるか、範囲の中の自分の軍の部隊が交戦している）。省くと false
	kosen: boolean?,
	-- 範囲の大きさ（スタッド）と向き（北から時計回りの度）。退避側を求めるのに使う。省くと大きさ 0・向き 0
	sizeX: number?,
	sizeZ: number?,
	yaw: number?,
}

-- 敵の位置。Kotai は姿を現している敵の体、Butai は敵の部隊と上忍・首領のデータ（危険の距離が違う）
export type Kiken = {
	x: number,
	z: number,
	kind: "Kotai" | "Butai",
}

-- 拠点を危険とした理由
export type KikenReason = "Kosen" | "Kotai" | "Butai"

-- 再出撃の行き先の決め方。Kyoten は安全な拠点、Taihi は本陣の退避側（保護付き）、
-- Kiken は危険な拠点（退避できる本陣も無い）、None は候補が無い
export type Kind = "Kyoten" | "Taihi" | "Kiken" | "None"

export type Decision = {
	kind: Kind,
	-- 出す拠点の ID（Taihi は本陣）。None は nil
	kyoten: string?,
	-- 候補のうち危険として外した拠点と理由（一覧の順）
	excluded: { { id: string, reason: KikenReason } },
}

-- 退避側の立ち位置と、向く方向（水平、長さ 1）
export type TaihiSpot = {
	x: number,
	z: number,
	facingX: number,
	facingZ: number,
}

-- 危険の距離と退避側の決め方（Config.luau の Stage 節）
export type Params = {
	SaishutsugekiKiken: number,
	SaishutsugekiButaiKiken: number,
	SaishutsugekiTaihiMargin: number,
	SaishutsugekiTaihiSearch: number,
}

local Saishutsugeki = {}

-- 兵力を置く workspace の Attribute。出撃していないときは無い
Saishutsugeki.HEIRYOKU_ATTRIBUTE = "Heiryoku"

local function paramsOf(params: Params?): Params
	return params or Config.Stage
end

local function distanceOf(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	return math.sqrt(dx * dx + dz * dz)
end

-- 拠点が危険な理由。安全なら nil。kikenList は敵の位置
function Saishutsugeki.kikenOf(kyoten: KyotenInput, kikenList: { Kiken }?, params: Params?): KikenReason?
	if kyoten.kosen then
		return "Kosen"
	end
	local p = paramsOf(params)
	local reason: KikenReason? = nil
	for _, kiken in kikenList or {} do
		local distance = distanceOf(kyoten.x, kyoten.z, kiken.x, kiken.z)
		if kiken.kind == "Kotai" and distance < p.SaishutsugekiKiken then
			-- 姿を現している敵は、データの部隊より先に理由にする（すぐ襲ってくる）
			return "Kotai"
		elseif kiken.kind == "Butai" and distance < p.SaishutsugekiButaiKiken then
			reason = "Butai"
		end
	end
	return reason
end

-- 候補（gun の軍の、兵站線につながった拠点）のうち、(x, z) に一番近い拠点の ID。
-- safeOnly なら危険な拠点を除く。候補が無ければ nil
local function nearestOf(
	kyotenList: { KyotenInput },
	gun: Gun.Gun,
	x: number,
	z: number,
	kikenList: { Kiken }?,
	safeOnly: boolean,
	params: Params?
): string?
	local best: string? = nil
	local bestDistance = math.huge
	for _, kyoten in kyotenList do
		if kyoten.gun ~= gun or not kyoten.connected then
			continue
		end
		if safeOnly and Saishutsugeki.kikenOf(kyoten, kikenList, params) then
			continue
		end
		local distance = distanceOf(kyoten.x, kyoten.z, x, z)
		if distance < bestDistance then
			best = kyoten.id
			bestDistance = distance
		end
	end
	return best
end

-- gun の軍のプレイヤーが (x, z) で倒れたときに再出撃する拠点の ID。安全な候補が無ければ nil。
-- kikenList を省くと、交戦中の印（kosen）だけで危険を見る
function Saishutsugeki.chooseKyoten(
	kyotenList: { KyotenInput },
	gun: Gun.Gun,
	x: number,
	z: number,
	kikenList: { Kiken }?,
	params: Params?
): string?
	return nearestOf(kyotenList, gun, x, z, kikenList, true, params)
end

-- gun の軍のプレイヤーが (x, z) で倒れたときの再出撃の行き先。
-- 安全な拠点、本陣の退避側、危険な拠点の順に探す（安全な候補が無いことだけでは負けにしない）
function Saishutsugeki.decide(
	kyotenList: { KyotenInput },
	gun: Gun.Gun,
	x: number,
	z: number,
	kikenList: { Kiken }?,
	params: Params?
): Decision
	local excluded = {}
	local hasCandidate = false
	local honjin: string? = nil
	for _, kyoten in kyotenList do
		if kyoten.gun ~= gun or not kyoten.connected then
			continue
		end
		hasCandidate = true
		if kyoten.honjin and honjin == nil then
			honjin = kyoten.id
		end
		local reason = Saishutsugeki.kikenOf(kyoten, kikenList, params)
		if reason then
			table.insert(excluded, { id = kyoten.id, reason = reason })
		end
	end
	if not hasCandidate then
		return { kind = "None", kyoten = nil, excluded = excluded }
	end
	local safe = nearestOf(kyotenList, gun, x, z, kikenList, true, params)
	if safe then
		return { kind = "Kyoten", kyoten = safe, excluded = excluded }
	end
	if honjin then
		return { kind = "Taihi", kyoten = honjin, excluded = excluded }
	end
	return { kind = "Kiken", kyoten = nearestOf(kyotenList, gun, x, z, kikenList, false, params), excluded = excluded }
end

-- 向き（北から時計回りの度）の範囲の右（+X）と後ろ（+Z）の、ワールドの水平の向き
local function axesOf(yaw: number): (number, number, number, number)
	local radians = math.rad(yaw)
	local c, s = math.cos(radians), math.sin(radians)
	return c, s, -s, c
end

-- 本陣 honjin の退避側の立ち位置と向き。index は出撃した順（縁に沿って並べる）、
-- teki は相手の本陣の中心（近くに敵がいないときに反対側へ出る。省ける）
function Saishutsugeki.taihiOf(
	honjin: KyotenInput,
	kikenList: { Kiken }?,
	index: number,
	teki: { x: number, z: number }?,
	params: Params?
): TaihiSpot
	local p = paramsOf(params)
	-- 近くの敵の重心
	local sumX, sumZ, count = 0, 0, 0
	for _, kiken in kikenList or {} do
		if distanceOf(honjin.x, honjin.z, kiken.x, kiken.z) <= p.SaishutsugekiTaihiSearch then
			sumX += kiken.x
			sumZ += kiken.z
			count += 1
		end
	end
	local rightX, rightZ, backX, backZ = axesOf(honjin.yaw or 0)
	local dx, dz = backX, backZ
	local function pointAway(fromX: number, fromZ: number): boolean
		local ax, az = honjin.x - fromX, honjin.z - fromZ
		local length = math.sqrt(ax * ax + az * az)
		if length < 1e-3 then
			return false
		end
		dx, dz = ax / length, az / length
		return true
	end
	if not (count > 0 and pointAway(sumX / count, sumZ / count)) and teki then
		pointAway(teki.x, teki.z)
	end

	-- 範囲の中で、その向きへ一番遠い縁の手前
	local halfX = math.max((honjin.sizeX or 0) / 2 - p.SaishutsugekiTaihiMargin, 0)
	local halfZ = math.max((honjin.sizeZ or 0) / 2 - p.SaishutsugekiTaihiMargin, 0)
	local localX = dx * rightX + dz * rightZ
	local localZ = dx * backX + dz * backZ
	local reach = math.huge
	if math.abs(localX) > 1e-6 then
		reach = math.min(reach, halfX / math.abs(localX))
	end
	if math.abs(localZ) > 1e-6 then
		reach = math.min(reach, halfZ / math.abs(localZ))
	end
	if reach == math.huge then
		reach = 0
	end
	-- 縁に沿って（向きと直角に）出撃した順に並べ、範囲の中に収める
	local offset = Saishutsugeki.offsetOf(index)
	local spotX = dx * reach - dz * offset
	local spotZ = dz * reach + dx * offset
	local alongX = math.clamp(spotX * rightX + spotZ * rightZ, -halfX, halfX)
	local alongZ = math.clamp(spotX * backX + spotZ * backZ, -halfZ, halfZ)
	return {
		x = honjin.x + alongX * rightX + alongZ * backX,
		z = honjin.z + alongX * rightZ + alongZ * backZ,
		-- 敵の側（退避の向きの反対）を向く
		facingX = -dx,
		facingZ = -dz,
	}
end

-- 出撃した順（1から）のメンバーを拠点の中心から東西へずらす量（スタッド）。東が +
function Saishutsugeki.offsetOf(index: number, spacing: number?, count: number?): number
	local slots = math.max(count or Config.Party.MaxMembers, 1)
	local slot = (math.max(math.floor(index), 1) - 1) % slots
	return (slot - (slots - 1) / 2) * (spacing or Config.Stage.SaishutsugekiSpacing)
end

-- 兵力を1使う。使えたら true と残りの兵力、0 以下なら false とそのままの兵力を返す
function Saishutsugeki.consume(heiryoku: number): (boolean, number)
	if heiryoku <= 0 then
		return false, heiryoku
	end
	return true, heiryoku - 1
end

return Saishutsugeki
