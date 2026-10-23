--!strict
-- ミニマップの下の、見ている対象の詳細の2段（#119 の PM判断 2026-10-23 20:01。本人の追加の UI の要望）に出す対象の選び方。
-- 上段に味方軍、下段に敵軍の軍団か拠点を1件ずつ選び、今ポイントしている場所の両軍の戦力を並べて比べさせる。
-- 表示はクライアントの MinimapController、値は Config.luau の Minimap 節（注目の角度と猶予）と Kosen 節（周辺の距離）にある。
-- Roblox の API は使わない。
--
-- - 候補は、両軍の部隊（敵軍の潜んでいる伏兵部隊は地図にも出さないので入れない）、部隊を失って生き残った上忍（首領は除く）、
--   拠点。ID は部隊 ID、上忍は Minimap.joninChumokuIdOf、拠点は kyotenIdOf（KYOTEN_PREFIX を付けて部隊 ID と重ならないように
--   する）。軍団は、部隊か部隊を失った上忍で表す（兵力の数は軍団の残兵力。ButaiJotai）
-- - 注目（直接ポイントした対象）は、今までの見ている味方部隊と同じ選び方（Minimap.chumokuKohoOf・nextChumoku）を両軍の候補と
--   拠点に広げて決める。自分のキャラクターから測ったカメラの向きの ChumokuAngle 度以内で向きの差が一番小さい候補へ、
--   ChumokuDelay 秒（そばの上忍は ChumokuNearDelay 秒）の猶予を置いて移り、角度の中に候補がいない間は今の注目のまま。
--   注目がいなくなったら、反対側の段に出していた対象（同じ地点の相手）へ、それもいなければ自分に一番近い味方軍の軍団
--   （部隊か部隊を失った上忍。今までの初めの選び方と同じ）へすぐ移る。窓口の SetChumoku で決めた対象（pinned）がいれば、
--   カメラの向きより先にそれを注目にする
-- - 注目の軍の段には注目を出す。反対側の段は、注目と同じ地点の交戦相手（aiteListOf）を先にし、いなければ注目から周辺の距離
--   （Kosen 節の StartDistance。敵味方の部隊が交戦を始める距離）以内の反対側の候補を選ぶ。どちらも注目に近いものを選び、
--   同じ近さなら今その段に出している対象を残す（それも同じなら ID の順）。どちらもいなければ、その段は出さない
--   （遠くの関係の無い対象で2段を埋めない）
-- - 交戦相手は、部隊どうしの交戦の相手（Kosen。どちらの部隊から見ても）と、相手の軍の拠点の範囲の中にいる部隊と上忍
--   （拠点を攻めている。潜んでいる伏兵部隊は数えない。KyotenService の攻める軍と同じ）。部隊どうしの交戦を、拠点を攻めて
--   いることより先にする
-- - 近さは、部隊と上忍どうしは位置の間、拠点が入るときは拠点の範囲の縁から測る（範囲の中なら 0。向きは LabelSentaku.insideKyoten
--   と同じ）
-- - 反対側の段は、注目が替わったときと、今の対象がいなくなるか選べる候補（交戦相手がいればその中、いなければ周辺の候補）から
--   外れたとき（所属が替わったときも）はすぐ替え、古い対象の数を残さない。ほかは、別の対象が ChumokuDelay 秒続けて一番に
--   なってから替える（動く部隊の近さが入れ替わるたびに替えない）
-- - 段は軍で決まる。上段が空でも下段を上へ繰り上げない（MinimapController が段ごとに出し分ける）

local Config = require("./Config")
local Gun = require("./Gun")
local Minimap = require("./Minimap")

export type Params = Config.MinimapSection

-- 候補の種類。部隊・部隊を失った上忍・拠点
export type Kind = "Butai" | "Jonin" | "Kyoten"

-- 候補1つ。位置は水平の (x, z)（拠点は範囲の中心）
export type Koho = {
	id: string,
	kind: Kind,
	gun: Gun.Gun,
	x: number,
	z: number,
	-- 倒れていない上忍に率いられた部隊か、部隊を失った上忍（Minimap.chumokuKohoOf のそばの上忍の例外）
	jonin: boolean?,
	-- 部隊の交戦の相手の部隊 ID（部隊の Attribute の Kosen）。部隊だけ
	kosen: string?,
	-- 潜んでいる伏兵部隊か（拠点を攻める軍に数えない）
	senpuku: boolean?,
	-- 拠点の範囲の大きさと向き（拠点の Attribute の Size・Yaw）。拠点だけ
	sizeX: number?,
	sizeZ: number?,
	yaw: number?,
}

-- 軍ごとの段に出す候補 ID（上段は Mikatagun、下段は Tekigun）。出さない段は入れない
export type Dan = { [Gun.Gun]: string }

-- 選び方の状態。chumoku は注目（直接ポイントした対象）、aite は反対側の段の選び方（Minimap.nextChumoku と同じ形）、
-- dan は今出している段
export type State = {
	chumoku: Minimap.Chumoku,
	aite: Minimap.Chumoku,
	dan: Dan,
}

-- 選び直す材料
export type Input = {
	kohoList: { Koho },
	-- 向きと近さを測る起点（自分のキャラクターの位置。いなければカメラの位置）と、カメラの水平の向き
	originX: number,
	originZ: number,
	lookX: number,
	lookZ: number,
	-- 窓口の SetChumoku で決めた対象の候補 ID。無ければ nil
	pinned: string?,
	-- 今の時刻（秒）
	now: number,
}

local ChumokuNidan = {}

-- 拠点の候補 ID の頭（部隊 ID と重ならないように付ける）
ChumokuNidan.KYOTEN_PREFIX = "Kyoten:"

-- 段の並び（上段・下段の順）
ChumokuNidan.DAN_JUN = { "Mikatagun", "Tekigun" } :: { Gun.Gun }

-- まだ何も選んでいない状態
function ChumokuNidan.newState(): State
	return {
		chumoku = { current = nil, pending = nil, since = 0 },
		aite = { current = nil, pending = nil, since = 0 },
		dan = {},
	}
end

-- 拠点 id を、候補の ID にする
function ChumokuNidan.kyotenIdOf(id: string): string
	return ChumokuNidan.KYOTEN_PREFIX .. id
end

-- 候補の ID が拠点なら、その拠点の ID。ほかの ID か nil なら nil
function ChumokuNidan.kyotenOfChumoku(chumoku: string?): string?
	local prefix = ChumokuNidan.KYOTEN_PREFIX
	if chumoku == nil or string.sub(chumoku, 1, #prefix) ~= prefix or #chumoku == #prefix then
		return nil
	end
	return string.sub(chumoku, #prefix + 1)
end

-- (x, z) から拠点 kyoten の範囲の縁までの距離（範囲の中なら 0）。範囲の向きは LabelSentaku.insideKyoten と同じ
-- （北から時計回りの度。前は北が z の -、右は前を時計回りに 90 度回した向き）
local function kyoriToHani(x: number, z: number, kyoten: Koho): number
	local angle = math.rad(kyoten.yaw or 0)
	local lookX, lookZ = math.sin(angle), -math.cos(angle)
	local dx, dz = x - kyoten.x, z - kyoten.z
	local localX = dx * -lookZ + dz * lookX
	local localZ = -(dx * lookX + dz * lookZ)
	local outX = math.max(math.abs(localX) - (kyoten.sizeX or 0) / 2, 0)
	local outZ = math.max(math.abs(localZ) - (kyoten.sizeZ or 0) / 2, 0)
	return math.sqrt(outX * outX + outZ * outZ)
end

-- 2つの候補の近さ。拠点が入るときは拠点の範囲の縁から測る（両方が拠点なら a の中心から b の範囲まで）
function ChumokuNidan.kyoriOf(a: Koho, b: Koho): number
	if b.kind == "Kyoten" then
		return kyoriToHani(a.x, a.z, b)
	elseif a.kind == "Kyoten" then
		return kyoriToHani(b.x, b.z, a)
	end
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

-- koho が相手の軍の拠点 kyoten を攻めているか（範囲の中にいる部隊か上忍。潜んでいる伏兵部隊は数えない）
local function semeteiru(koho: Koho, kyoten: Koho): boolean
	return koho.kind ~= "Kyoten"
		and kyoten.kind == "Kyoten"
		and koho.gun ~= kyoten.gun
		and koho.senpuku ~= true
		and kyoriToHani(koho.x, koho.z, kyoten) <= 0
end

-- 注目 chumoku と同じ地点の交戦相手（反対側の軍の候補）。部隊どうしの交戦の相手（Kosen。どちらから見ても）がいればそれだけ、
-- いなければ、注目が攻めている拠点か、注目の拠点を攻めている部隊と上忍。いなければ空
function ChumokuNidan.aiteListOf(kohoList: { Koho }, chumoku: Koho): { Koho }
	local kosen: { Koho } = {}
	local semeru: { Koho } = {}
	for _, koho in kohoList do
		if koho.gun == chumoku.gun then
			continue
		end
		if
			chumoku.kind == "Butai"
			and koho.kind == "Butai"
			and (chumoku.kosen == koho.id or koho.kosen == chumoku.id)
		then
			table.insert(kosen, koho)
		elseif semeteiru(chumoku, koho) or semeteiru(koho, chumoku) then
			table.insert(semeru, koho)
		end
	end
	return if #kosen > 0 then kosen else semeru
end

-- 注目 chumoku から周辺の距離 shuhen 以内の、反対側の軍の候補
function ChumokuNidan.shuhenListOf(kohoList: { Koho }, chumoku: Koho, shuhen: number): { Koho }
	local list: { Koho } = {}
	for _, koho in kohoList do
		if koho.gun ~= chumoku.gun and ChumokuNidan.kyoriOf(chumoku, koho) <= shuhen then
			table.insert(list, koho)
		end
	end
	return list
end

-- list のうち注目 chumoku に一番近い候補の ID。同じ近さなら keep（今その段に出している対象）、それも同じなら ID の順。
-- 空なら nil
function ChumokuNidan.chikaiOf(list: { Koho }, chumoku: Koho, keep: string?): string?
	local best: Koho? = nil
	local bestKyori = math.huge
	for _, koho in list do
		local kyori = ChumokuNidan.kyoriOf(chumoku, koho)
		local current = best
		local better = current == nil
			or kyori < bestKyori - 1e-6
			or (
				math.abs(kyori - bestKyori) <= 1e-6
				and current.id ~= keep
				and (koho.id == keep or koho.id < current.id)
			)
		if better then
			best = koho
			bestKyori = kyori
		end
	end
	return if best then best.id else nil
end

-- 選び直す。state は前の状態（書き換えない）、input は今の候補とカメラ。params を省くと Config.luau の Minimap 節、
-- shuhen を省くと Kosen 節の StartDistance を周辺の距離にする
function ChumokuNidan.next(state: State, input: Input, params: Params?, shuhen: number?): State
	local p = params or Config.Minimap
	local distance = shuhen or Config.Kosen.StartDistance
	local now = input.now
	local byId: { [string]: Koho } = {}
	local alive: { [string]: boolean } = {}
	local mukiList: { Minimap.ChumokuKoho } = {}
	local mikataGundan: { Minimap.ChumokuKoho } = {}
	for _, koho in input.kohoList do
		byId[koho.id] = koho
		alive[koho.id] = true
		local muki: Minimap.ChumokuKoho = { id = koho.id, x = koho.x, z = koho.z, jonin = koho.jonin }
		table.insert(mukiList, muki)
		if koho.gun == "Mikatagun" and koho.kind ~= "Kyoten" then
			table.insert(mikataGundan, muki)
		end
	end

	-- 注目。窓口で決めた対象がいればそれ、いなければカメラの向きの先へ猶予を置いて移る
	local before = state.chumoku.current
	local chumoku: Minimap.Chumoku
	local pinned = input.pinned
	if pinned and alive[pinned] then
		chumoku = { current = pinned, pending = nil, since = now }
	else
		local koho, kohoNear =
			Minimap.chumokuKohoOf(mukiList, input.originX, input.originZ, input.lookX, input.lookZ, p)
		-- 注目がいなくなったときに移る先。反対側の段に出していた対象（同じ地点の相手）、いなければ自分に一番近い味方軍の軍団
		local partner: string? = nil
		for gun, id in state.dan do
			if id == before then
				partner = state.dan[Gun.opponentOf(gun)]
			end
		end
		local fallback = if partner and alive[partner]
			then partner
			else Minimap.nearestOf(mikataGundan, input.originX, input.originZ)
		chumoku = Minimap.nextChumoku(state.chumoku, koho, fallback, alive, now, p, kohoNear)
	end
	local focus = if chumoku.current then byId[chumoku.current] else nil
	if not focus then
		return { chumoku = chumoku, aite = { current = nil, pending = nil, since = now }, dan = {} }
	end

	-- 反対側の段。交戦相手を先にし、いなければ周辺の候補から、注目に近いもの
	local hantai = Gun.opponentOf(focus.gun)
	local list = ChumokuNidan.aiteListOf(input.kohoList, focus)
	if #list == 0 then
		list = ChumokuNidan.shuhenListOf(input.kohoList, focus, distance)
	end
	local best = ChumokuNidan.chikaiOf(list, focus, state.dan[hantai])
	local eraberu: { [string]: boolean } = {}
	for _, koho in list do
		eraberu[koho.id] = true
	end
	local current = state.aite.current
	local aite: Minimap.Chumoku
	if focus.id ~= before or current == nil or not eraberu[current] then
		-- 注目が替わったか、今の対象がいなくなったか選べなくなった（所属が替わったときも）。待たずに替える
		aite = { current = best, pending = nil, since = now }
	else
		aite = Minimap.nextChumoku(state.aite, best, nil, eraberu, now, p)
	end

	local dan: Dan = {}
	dan[focus.gun] = focus.id
	if aite.current then
		dan[hantai] = aite.current
	end
	return { chumoku = chumoku, aite = aite, dan = dan }
end

-- 確認用の文（「Chumoku=Teki1;Mikatagun=Mikata1;Tekigun=Teki1」。出さない段と注目の無いときは「-」）
function ChumokuNidan.describe(state: State): string
	local parts = { `Chumoku={state.chumoku.current or "-"}` }
	for _, gun in ChumokuNidan.DAN_JUN do
		table.insert(parts, `{gun}={state.dan[gun] or "-"}`)
	end
	return table.concat(parts, ";")
end

return ChumokuNidan
