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
--
-- 立たせる場所まで決める ikisaki（#117 の PM判断 10/18）
--
-- - 立たせる場所は足場（ashibaOf）を確かめる。真上から最初に当たる面（屋根・柵の上）をそのまま使わず、
--   傾き・頭上の空き・周りへ出られる向きを見て、立てる面のうち目印の高さに一番近い面に立たせる
-- - 安全な拠点でも立てる場所が無ければ外し（理由は足場の理由）、次に近い安全な拠点を見る
-- - 候補がすべて危険なら、本陣の退避地点の目印（プレースの TaihiChiten。ADR 0006）のうち、
--   安全（近くに敵の体・部隊・上忍と首領のデータがいない）で立てる地点を選ぶ。一番近い敵から一番遠い地点にする
-- - 退避地点がすべて危険か立てなければ、理由を残して本陣の退避側（taihiOf。本陣の大きさで決まる）、本陣の中心の順に見る。
--   どこにも立てなければ立つ場所を決めない（呼ぶ側が出撃地点から出す。保護は付ける）
--
-- 倒れた1回の再出撃の手順 fukki（#117 の PM判断 10/18）
--
-- - 兵力は帳簿（Chobo）で予約し、選んだ行き先に立たせられて、戦闘のフェーズのうちに出られたときだけ1使う。
--   立たせられなかったら予約を取り消し、倒れた記録を残す（次の呼び直しで使う）。出現し直しの失敗で兵力を失わない
-- - 予約している間の兵力は、ほかの人の再出撃に使えない（同時に倒れた2人が残り1の兵力で両方出ない）
-- - 予約していない兵力が無くても、ほかの人の予約が残っている間は兵力0（Zero）にせず、予約が解けるのを待つ（YoyakuMachi。
--   #179 の PM判断 10/28）。予約が使われて兵力が0になれば兵力0、取り消されれば残りを使って出る（判定し直しは呼ぶ側）
-- - 読み込みの間に出撃し直して別の試合になったら（same）、決着と同じく行き先へ出さず、兵力を使わない（古い試合の予約で
--   新しい試合に出ない）。行き先を選ぶ・出現し直すがエラーになっても予約を取り消す
-- - 周りを読み込んだ後に、フェーズと行き先を選び直す（読み込みの間の所有・つながり・安全・足場の変化と、決着）
-- - ソロの初回死亡敗北が効いている戦い（ReplicatedStorage.Shared.Shohai の isSoloShibo。#109 の PM判断 10/20）では、
--   戦闘のフェーズで倒れた人を戦闘中に再出撃させず、兵力も使わない（負けは勝敗の判定が決め、決着した後に出撃地点から出す）

local Config = require("./Config")
local Gun = require("./Gun")
local Moji = require("./Moji")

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
	-- 目印の下の面の高さ（目印は地面の高さに合わせて置く）。足場を選ぶときに、この高さに一番近い面に立たせる。省くと 0
	y: number?,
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
	-- 出す拠点の ID（Taihi は本陣か、指定の拠点）。None は nil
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
	SaishutsugekiAshibaSlope: number,
	SaishutsugekiAshibaExitMin: number,
}

local Saishutsugeki = {}

-- 兵力を置く workspace の Attribute。出撃していないときと、ソロの初回死亡敗北が効いている出撃では無い
Saishutsugeki.HEIRYOKU_ATTRIBUTE = "Heiryoku"

-- ソロの初回死亡敗北が効いている出撃の間だけ true を置く workspace の Attribute（#109）。ほかは無い。
-- 画面上部の戦況の表示は、この間は兵力を出さない（代わりの文も出さない。#182 の PM判断 10/21）
Saishutsugeki.SOLO_SHIBO_ATTRIBUTE = "SoloShibo"

-- 次の出撃に使うソロの初回死亡敗北の切り替え（Config.luau の Stage 節の SoloShiboHaiboku。窓口の SetSoloShibo の上書きが
-- あればそれ）を置く workspace の Attribute。サーバーが起動したときと切り替えたときに書く。1人で出撃するときに
-- 「倒れたら敗北」の説明を出すかに使える（Shohai.soloShiboSetsumeiOf。今は読む画面が無い。#242）
Saishutsugeki.SOLO_SHIBO_HAIBOKU_ATTRIBUTE = "SoloShiboHaiboku"

local function paramsOf(params: Params?): Params
	return params or Config.Stage
end

local function distanceOf(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	return math.sqrt(dx * dx + dz * dz)
end

-- (x, z) の近くに敵がいる理由。いなければ nil。kikenList は敵の位置
function Saishutsugeki.kikenAt(x: number, z: number, kikenList: { Kiken }?, params: Params?): KikenReason?
	local p = paramsOf(params)
	local reason: KikenReason? = nil
	for _, kiken in kikenList or {} do
		local distance = distanceOf(x, z, kiken.x, kiken.z)
		if kiken.kind == "Kotai" and distance < p.SaishutsugekiKiken then
			-- 姿を現している敵は、データの部隊より先に理由にする（すぐ襲ってくる）
			return "Kotai"
		elseif kiken.kind == "Butai" and distance < p.SaishutsugekiButaiKiken then
			reason = "Butai"
		end
	end
	return reason
end

-- 拠点が危険な理由。安全なら nil。kikenList は敵の位置
function Saishutsugeki.kikenOf(kyoten: KyotenInput, kikenList: { Kiken }?, params: Params?): KikenReason?
	if kyoten.kosen then
		return "Kosen"
	end
	return Saishutsugeki.kikenAt(kyoten.x, kyoten.z, kikenList, params)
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

-- 足場 --

-- 立たせる場所の候補の面。サーバーが (x, z) の真上から下へ光線を当てて見つけた面ごとに、空きと出られる向きを数えて渡す
export type Men = {
	-- 面の高さ
	y: number,
	-- 面の向きの上向きの成分（法線の Y。平らなら 1）
	normalY: number,
	-- 面の上に体の大きさ（Stage 節の SaishutsugekiAshibaWidth 四方、高さ SaishutsugekiAshibaHeight）の空きがあるか。
	-- 頭上の屋根・梁と、体が埋まる物が無ければ true
	headroom: boolean,
	-- 周りへ歩いて出られる向きの数（8方向のうち、SaishutsugekiAshibaExitDistance 先まで壁が無く、
	-- 段差 SaishutsugekiAshibaStep 以内の地面がある向き）
	exits: number,
}

-- 立てない理由。NoGround は面が無い、Slope は傾きすぎ、Headroom は頭上か体の中に物がある、NoExit は周りへ出られない
export type AshibaReason = "NoGround" | "Slope" | "Headroom" | "NoExit"

-- 足場を選んだ結果。立てるなら y に面の高さ、立てなければ reason
export type Ashiba = {
	y: number?,
	reason: AshibaReason?,
}

-- 面に立てない理由。立てるなら nil
function Saishutsugeki.menReasonOf(men: Men, params: Params?): AshibaReason?
	local p = paramsOf(params)
	if men.normalY < math.cos(math.rad(p.SaishutsugekiAshibaSlope)) then
		return "Slope"
	end
	if not men.headroom then
		return "Headroom"
	end
	if men.exits < p.SaishutsugekiAshibaExitMin then
		return "NoExit"
	end
	return nil
end

-- 面の一覧（上から順）から立つ面を選ぶ。立てる面のうち expectedY（目印の高さ）に一番近い面で、同じ近さなら低い面。
-- 真上から最初に当たる面（屋根や柵の上）でも、立てなければ下の面を探す。
-- 立てる面が無ければ、expectedY に一番近い面の理由を返す（面が1つも無ければ NoGround）
function Saishutsugeki.ashibaOf(menList: { Men }, expectedY: number, params: Params?): Ashiba
	local best: Men? = nil
	local nearest: Men? = nil
	local function closer(a: Men, b: Men?): boolean
		if b == nil then
			return true
		end
		local da, db = math.abs(a.y - expectedY), math.abs(b.y - expectedY)
		if da ~= db then
			return da < db
		end
		return a.y < b.y
	end
	for _, men in menList do
		if closer(men, nearest) then
			nearest = men
		end
		if Saishutsugeki.menReasonOf(men, params) == nil and closer(men, best) then
			best = men
		end
	end
	if best then
		return { y = best.y, reason = nil }
	end
	if nearest then
		return { y = nil, reason = Saishutsugeki.menReasonOf(nearest, params) }
	end
	return { y = nil, reason = "NoGround" }
end

-- 立たせる場所まで決める行き先 --

-- 立つ位置（y は足場の面の高さ）と向く方向（水平、長さ 1）
export type Spot = {
	x: number,
	y: number,
	z: number,
	facingX: number,
	facingZ: number,
}

-- 拠点や退避地点を外した理由（危険か、立てない）
export type JogaiReason = KikenReason | AshibaReason

export type Jogai = { id: string, reason: JogaiReason }

-- 退避地点の目印（プレースの <区画>.Mejirushi.TaihiChiten。ADR 0006）
export type TaihiChitenInput = {
	id: string,
	-- 退避先にする拠点 ID（Attribute の Kyoten。本陣か、段の欄 saishutsugeki で再出撃を絞る拠点。#666）
	kyoten: string,
	x: number,
	z: number,
	-- 目印の下の面の高さ（地面の高さに合わせて置く）
	y: number,
	-- 立つ向き（目印の向き。水平、長さ 1）
	facingX: number,
	facingZ: number,
}

export type IkisakiInput = {
	kyoten: { KyotenInput },
	gun: Gun.Gun,
	-- 倒れた位置
	x: number,
	z: number,
	kiken: { Kiken }?,
	-- 出撃した順（1から）
	index: number,
	-- 相手の本陣の中心（近くに敵がいないとき、退避側をその反対にする）
	teki: { x: number, z: number }?,
	taihiChiten: { TaihiChitenInput }?,
	-- 再出撃をこの拠点だけにする（段の欄 saishutsugeki。#666）。一覧に無い拠点なら、無いのと同じ
	shitei: string?,
	-- (x, z) の面を上から順に返す。省くと足場を調べない（どこでも目印の高さに立てる）
	probe: ((x: number, z: number) -> { Men })?,
	params: Params?,
}

export type Ikisaki = {
	kind: Kind,
	-- 出す拠点の ID（Taihi は本陣か、指定の拠点）。None は nil
	kyoten: string?,
	-- 使った退避地点の ID。本陣の退避側か中心なら nil
	taihi: string?,
	-- 立つ場所。どこにも立てなければ nil（呼ぶ側が出撃地点から出す）
	spot: Spot?,
	-- 拠点のうち危険か立てずに外したものと理由（危険は一覧の順、立てないものはその後）
	excluded: { Jogai },
	-- 退避地点（と、本陣の退避側に立てなかったときの本陣）のうち外したものと理由
	taihiExcluded: { Jogai },
}

export type Point = { x: number, z: number }

-- 拠点 kyoten で出撃した順 index の人を立たせる点の候補。東西へずらした位置、中心の順（ずらさない順なら中心だけ）
function Saishutsugeki.kyotenPointsOf(kyoten: KyotenInput, index: number): { Point }
	local offset = Saishutsugeki.offsetOf(index)
	local points = { { x = kyoten.x + offset, z = kyoten.z } }
	if math.abs(offset) > 1e-6 then
		table.insert(points, { x = kyoten.x, z = kyoten.z })
	end
	return points
end

-- 退避地点 chiten で出撃した順 index の人を立たせる点の候補。目印の向きの右（左）へずらした位置、目印の位置の順
function Saishutsugeki.taihiPointsOf(chiten: TaihiChitenInput, index: number): { Point }
	local offset = Saishutsugeki.offsetOf(index)
	local rightX, rightZ = -chiten.facingZ, chiten.facingX
	local points = { { x = chiten.x + rightX * offset, z = chiten.z + rightZ * offset } }
	if math.abs(offset) > 1e-6 then
		table.insert(points, { x = chiten.x, z = chiten.z })
	end
	return points
end

local function standAt(input: IkisakiInput, point: Point, expectedY: number): Ashiba
	local probe = input.probe
	if not probe then
		return { y = expectedY, reason = nil }
	end
	return Saishutsugeki.ashibaOf(probe(point.x, point.z), expectedY, input.params)
end

-- points を順に試し、最初に立てる場所の位置と高さ。どこにも立てなければ nil と、最初の点の理由
local function firstStand(input: IkisakiInput, points: { Point }, expectedY: number): (Point?, number?, AshibaReason?)
	local firstReason: AshibaReason? = nil
	for _, point in points do
		local ashiba = standAt(input, point, expectedY)
		if ashiba.y then
			return point, ashiba.y, nil
		end
		firstReason = firstReason or ashiba.reason
	end
	return nil, nil, firstReason or "NoGround"
end

-- 向き（長さ 1）。短すぎれば北
local function facingOf(dx: number, dz: number): (number, number)
	local length = math.sqrt(dx * dx + dz * dz)
	if length < 1e-3 then
		return 0, -1
	end
	return dx / length, dz / length
end

-- 拠点の中で立つ場所（出撃した順に東西へずらした位置、立てなければ中心）。倒れた位置の方を向く
local function kyotenSpotOf(input: IkisakiInput, kyoten: KyotenInput): (Spot?, AshibaReason?)
	local point, y, reason = firstStand(input, Saishutsugeki.kyotenPointsOf(kyoten, input.index), kyoten.y or 0)
	if not point or not y then
		return nil, reason
	end
	local facingX, facingZ = facingOf(input.x - point.x, input.z - point.z)
	return { x = point.x, y = y, z = point.z, facingX = facingX, facingZ = facingZ }, nil
end

-- (x, z) から一番近い敵までの距離。敵がいなければ math.huge
local function nearestKikenDistance(x: number, z: number, kikenList: { Kiken }?): number
	local best = math.huge
	for _, kiken in kikenList or {} do
		best = math.min(best, distanceOf(x, z, kiken.x, kiken.z))
	end
	return best
end

-- 倒れた位置から近い順（同じ距離なら一覧の順）に並べた写し
local function byDistance(list: { KyotenInput }, x: number, z: number): { KyotenInput }
	local order: { [KyotenInput]: number } = {}
	for index, kyoten in list do
		order[kyoten] = index
	end
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		local da, db = distanceOf(a.x, a.z, x, z), distanceOf(b.x, b.z, x, z)
		if da ~= db then
			return da < db
		end
		return order[a] < order[b]
	end)
	return sorted
end

-- 本陣 honjin の退避地点のうち、安全で立てる地点（一番近い敵から一番遠いもの）。外した地点は taihiExcluded に足す。
-- kikenMo なら、敵の近い地点も外さない（指定の拠点。#666）
local function taihiChitenOf(
	input: IkisakiInput,
	honjin: KyotenInput,
	taihiExcluded: { Jogai },
	kikenMo: boolean?
): (string?, Spot?)
	local bestId: string? = nil
	local bestSpot: Spot? = nil
	local bestMargin = -math.huge
	for _, chiten in input.taihiChiten or {} do
		if chiten.kyoten ~= honjin.id then
			continue
		end
		local kiken = Saishutsugeki.kikenAt(chiten.x, chiten.z, input.kiken, input.params)
		if kiken and not kikenMo then
			table.insert(taihiExcluded, { id = chiten.id, reason = kiken })
			continue
		end
		-- 出撃した順に、目印の向きの右（左）へずらして並べる。立てなければ目印の位置
		local point, y, reason = firstStand(input, Saishutsugeki.taihiPointsOf(chiten, input.index), chiten.y)
		if not point or not y then
			table.insert(taihiExcluded, { id = chiten.id, reason = reason or "NoGround" })
			continue
		end
		local margin = nearestKikenDistance(point.x, point.z, input.kiken)
		if margin > bestMargin then
			bestMargin = margin
			bestId = chiten.id
			bestSpot = { x = point.x, y = y, z = point.z, facingX = chiten.facingX, facingZ = chiten.facingZ }
		end
	end
	return bestId, bestSpot
end

-- gun の軍のプレイヤーが (x, z) で倒れたときの再出撃の行き先と、立つ場所。
-- 安全な拠点（立てるもの、近い順）、本陣の退避地点、本陣の退避側、本陣の中心、危険な拠点の順に探す。
-- 指定の拠点（shitei。#666）があれば、拠点の軍・兵站線・敵の近さによらず、その拠点の退避地点、退避側、中心の順に探す
function Saishutsugeki.ikisaki(input: IkisakiInput): Ikisaki
	local excluded: { Jogai } = {}
	local taihiExcluded: { Jogai } = {}
	local safe: { KyotenInput } = {}
	local dangerous: { KyotenInput } = {}
	local honjin: KyotenInput? = nil
	for _, kyoten in input.kyoten do
		if kyoten.gun ~= input.gun or not kyoten.connected then
			continue
		end
		if kyoten.honjin and honjin == nil then
			honjin = kyoten
		end
		local reason = Saishutsugeki.kikenOf(kyoten, input.kiken, input.params)
		if reason then
			table.insert(excluded, { id = kyoten.id, reason = reason })
			table.insert(dangerous, kyoten)
		else
			table.insert(safe, kyoten)
		end
	end
	local function result(kind: Kind, kyoten: string?, taihi: string?, spot: Spot?): Ikisaki
		return {
			kind = kind,
			kyoten = kyoten,
			taihi = taihi,
			spot = spot,
			excluded = excluded,
			taihiExcluded = taihiExcluded,
		}
	end
	-- 拠点の退避地点、退避側、中心の順に探す
	local function taihiKara(kyoten: KyotenInput, kikenMo: boolean): Ikisaki
		local taihiId, taihiSpot = taihiChitenOf(input, kyoten, taihiExcluded, kikenMo)
		if taihiSpot then
			return result("Taihi", kyoten.id, taihiId, taihiSpot)
		end
		local side = Saishutsugeki.taihiOf(kyoten, input.kiken, input.index, input.teki, input.params)
		local point, y, reason =
			firstStand(input, { { x = side.x, z = side.z }, { x = kyoten.x, z = kyoten.z } }, kyoten.y or 0)
		if point and y then
			return result(
				"Taihi",
				kyoten.id,
				nil,
				{ x = point.x, y = y, z = point.z, facingX = side.facingX, facingZ = side.facingZ }
			)
		end
		table.insert(taihiExcluded, { id = kyoten.id, reason = reason or "NoGround" })
		return result("Taihi", kyoten.id, nil, nil)
	end
	if input.shitei then
		for _, kyoten in input.kyoten do
			if kyoten.id == input.shitei then
				return taihiKara(kyoten, true)
			end
		end
	end
	if #safe == 0 and #dangerous == 0 then
		return result("None", nil, nil, nil)
	end
	for _, kyoten in byDistance(safe, input.x, input.z) do
		local spot, reason = kyotenSpotOf(input, kyoten)
		if spot then
			return result("Kyoten", kyoten.id, nil, spot)
		end
		table.insert(excluded, { id = kyoten.id, reason = reason or "NoGround" })
	end
	if honjin then
		return taihiKara(honjin, false)
	end
	local sorted = byDistance(dangerous, input.x, input.z)
	for _, kyoten in sorted do
		local spot = kyotenSpotOf(input, kyoten)
		if spot then
			return result("Kiken", kyoten.id, nil, spot)
		end
	end
	return result("Kiken", if #sorted > 0 then sorted[1].id else nil, nil, nil)
end

-- 兵力の帳簿と、倒れた1回の再出撃の手順 --

-- パーティーで共有する兵力の帳簿。yoyaku は再出撃を始めて、まだ立たせていない人の数（その分の兵力はほかの人に使えない）
export type Chobo = {
	heiryoku: number,
	yoyaku: number,
}

function Saishutsugeki.newChobo(heiryoku: number): Chobo
	return { heiryoku = math.max(math.floor(heiryoku), 0), yoyaku = 0 }
end

-- 予約していない兵力
function Saishutsugeki.nokoriOf(chobo: Chobo): number
	return math.max(chobo.heiryoku - chobo.yoyaku, 0)
end

-- 兵力を1予約する。予約していない兵力が無ければ予約せずに false
function Saishutsugeki.yoyaku(chobo: Chobo): boolean
	if Saishutsugeki.nokoriOf(chobo) <= 0 then
		return false
	end
	chobo.yoyaku += 1
	return true
end

-- 予約した兵力を1使う（立たせられたとき）
function Saishutsugeki.kakutei(chobo: Chobo)
	chobo.yoyaku = math.max(chobo.yoyaku - 1, 0)
	chobo.heiryoku = math.max(chobo.heiryoku - 1, 0)
end

-- 予約を1取り消す（立たせられなかったとき、決着して出撃地点から出したとき）
function Saishutsugeki.torikeshi(chobo: Chobo)
	chobo.yoyaku = math.max(chobo.yoyaku - 1, 0)
end

-- 予約が解けた（使った・取り消した）ときに判定し直す人。machi は予約が解けるのを待つ人（YoyakuMachi）と、
-- 待ったときの帳簿。今の帳簿 chobo で戦闘のフェーズのときだけ、同じ帳簿を待っていた人を返して machi から外す。
-- 別の帳簿を待っていた人（出撃し直す前の試合）は返さずに外す。戦闘のフェーズの外では何も外さない（呼ぶ側が、
-- フェーズが替わったときに出撃地点かロビーへ出す）
function Saishutsugeki.machiKaijo<K>(machi: { [K]: Chobo }, chobo: Chobo?, phase: string): { K }
	local kaijo = {}
	if phase ~= "Battle" then
		return kaijo
	end
	for key, matta in table.clone(machi) do
		machi[key] = nil
		if matta == chobo then
			table.insert(kaijo, key)
		end
	end
	return kaijo
end

-- 倒れた記録。phase は倒れたときのフェーズ
export type Fall = {
	phase: string,
}

-- 再出撃の手順の結果。Lobby はロビーへ、Shutsugeki は戦闘のフェーズの外で出撃地点へ、
-- Zero は兵力0で出さなかった、YoyakuMachi は予約していない兵力が無く、ほかの人の予約が解けるのを待つ、
-- SoloShibo はソロの初回死亡敗北で出さなかった、Saishutsugeki は戦闘のフェーズで再出撃を試した
export type FukkiKind = "Lobby" | "Shutsugeki" | "Zero" | "YoyakuMachi" | "SoloShibo" | "Saishutsugeki"

export type FukkiKekka = {
	kind: FukkiKind,
	-- 立たせられたか
	placed: boolean,
	-- 兵力を1使ったか
	consumed: boolean,
	-- 戦闘のフェーズのうちに選んだ行き先へ出たか（読み込みの間に決着したら false）
	battle: boolean,
	-- 最後に選んだ行き先（Saishutsugeki で、戦闘のフェーズのうちに出たときだけ）
	ikisaki: Ikisaki?,
	-- 倒れた記録を残すか（立たせられず、次の呼び直しで使う）
	keepFall: boolean,
	-- 兵力を予約して、使ったか取り消したか（予約を解いた。呼ぶ側が予約を待つ人を判定し直すのに使う）
	reserved: boolean,
}

export type FukkiDeps = {
	-- 今のフェーズ
	phase: () -> string,
	-- 出撃したメンバーで、待機中でないか
	member: boolean,
	-- 倒れた記録（無ければ nil。呼び直しで記録を使い切った後など）
	fall: Fall?,
	-- ソロの初回死亡敗北が効いている戦いか（Shohai.isSoloShibo）。省くと false
	soloShibo: boolean?,
	chobo: Chobo,
	-- 手順を始めたときと同じ試合か（出撃し直して帳簿が替わったら false）。省くと常に同じ
	same: (() -> boolean)?,
	-- 今の戦場で行き先を選ぶ
	choose: () -> Ikisaki,
	-- 行き先（nil は出撃地点）へ出現し直す。resolve を渡したら、周りを読み込んだ後に呼び、返した行き先へ立たせる
	-- （nil は出撃地点）。立たせられたら true
	spawn: (ikisaki: Ikisaki?, resolve: (() -> Ikisaki?)?) -> boolean,
	-- ロビーへ出現し直す
	lobby: () -> (),
}

-- 倒れた1人を1回出現し直させる。兵力を使うのは、戦闘のフェーズで倒れ、戦闘のフェーズのうちに選んだ行き先へ立たせられたときだけ。
-- ソロの初回死亡敗北が効いている戦いでは、戦闘のフェーズで倒れた人を戦闘のフェーズのうちは出現し直させない（SoloShibo）。
-- 戦闘のフェーズの外で倒れた人と、倒れた記録の無い人（倒れていない移動）は、ほかの戦いと同じく兵力を使わずに出す
function Saishutsugeki.fukki(deps: FukkiDeps): FukkiKekka
	local phase = deps.phase()
	if phase == "Lobby" or not deps.member then
		deps.lobby()
		return {
			kind = "Lobby",
			placed = true,
			consumed = false,
			battle = false,
			ikisaki = nil,
			keepFall = false,
			reserved = false,
		}
	end
	if phase ~= "Battle" then
		local placed = deps.spawn(nil, nil)
		return {
			kind = "Shutsugeki",
			placed = placed,
			consumed = false,
			battle = false,
			ikisaki = nil,
			keepFall = not placed,
			reserved = false,
		}
	end
	local fall = deps.fall
	local consume = fall ~= nil and fall.phase == "Battle"
	if consume and deps.soloShibo then
		-- 負けは勝敗の判定が決める。決着したら、戦闘のフェーズの外として出撃地点から出す
		return {
			kind = "SoloShibo",
			placed = false,
			consumed = false,
			battle = true,
			ikisaki = nil,
			keepFall = true,
			reserved = false,
		}
	end
	if consume and not Saishutsugeki.yoyaku(deps.chobo) then
		-- ほかの人の予約が残っていれば、使われるか取り消されるかが決まるまで兵力0にしない
		return {
			kind = if deps.chobo.yoyaku > 0 then "YoyakuMachi" else "Zero",
			placed = false,
			consumed = false,
			battle = true,
			ikisaki = nil,
			keepFall = true,
			reserved = false,
		}
	end
	local function inBattle(): boolean
		return deps.phase() == "Battle" and (deps.same == nil or deps.same())
	end
	local ikisaki: Ikisaki? = nil
	local battle = true
	local ok, placed = pcall(function(): boolean
		ikisaki = deps.choose()
		return deps.spawn(ikisaki, function(): Ikisaki?
			-- 読み込みの間に決着したら（負けが決まったなど）か、出撃し直して別の試合になったら、
			-- 出撃地点から出し、兵力を使わない
			if not inBattle() then
				battle = false
				ikisaki = nil
				return nil
			end
			battle = true
			ikisaki = deps.choose()
			return ikisaki
		end)
	end)
	if not ok then
		if consume then
			Saishutsugeki.torikeshi(deps.chobo)
		end
		error(placed, 0)
	end
	if battle and deps.same and not deps.same() then
		-- 選び直した後に出撃し直した（出現し直しは新しい試合の出撃が取って代わる）
		battle = false
	end
	local consumed = false
	if consume then
		if placed and battle then
			Saishutsugeki.kakutei(deps.chobo)
			consumed = true
		else
			Saishutsugeki.torikeshi(deps.chobo)
		end
	end
	return {
		kind = "Saishutsugeki",
		placed = placed,
		consumed = consumed,
		battle = battle,
		ikisaki = if battle then ikisaki else nil,
		keepFall = not placed,
		reserved = consume,
	}
end

-- 再出撃の保護 --

-- 保護が切れる時刻（workspace:GetServerTimeNow の時刻）を書くキャラクターの Attribute。保護が無ければ無い
Saishutsugeki.HOGO_ATTRIBUTE = "HogoUntil"

-- 保護の表示に添える、外れる条件（サーバーが攻撃・奥義・秘計を受け付けた時点で外す）
Saishutsugeki.HOGO_KAIJO_TEXT = "攻撃・奥義・忍計を使うと解除"

-- 同じ文を今の言語で引く（画面に出す時に呼ぶ）
function Saishutsugeki.hogoKaijoText(): string
	return Moji.get("Hud.Hogo.Kaijo")
end

-- 保護の残りの秒数の表示（0.1 秒単位で切り上げる）。left が 0 以下か数でなければ nil（表示を消す）。
-- tanbun は、文が表示の幅に入らない狭い画面の短い文（TairyokuWaku.hogoHyojiOf。#178）
function Saishutsugeki.hogoTextOf(left: number, tanbun: boolean?): string?
	if left ~= left or left <= 0 or left == math.huge then
		return nil
	end
	local tenths = math.ceil(left * 10 - 1e-6)
	return Moji.get(
		if tanbun then "Hud.Hogo.TimeTan" else "Hud.Hogo.Time",
		{ seconds = string.format("%.1f", tenths / 10) }
	)
end

return Saishutsugeki
