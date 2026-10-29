--!strict
-- ミニマップの下の、見ている対象の詳細の2段（#119 の PM判断 2026-10-23 20:01・21:14。本人の UI の要望）に出す対象の選び方。
-- 上段に味方軍、下段に敵軍の武将（倒れていない上忍と首領）を1人ずつ選び、今ポイントしている場所の両軍の武将の軍団の戦力を
-- 並べて比べさせる。表示はクライアントの MinimapController、値は Config.luau の Minimap 節（注目の角度・猶予・距離）と Kosen 節
-- （周辺の距離）にある。Roblox の API は使わない。
--
-- - 候補は両軍の武将だけ（21:14 の PM判断で、20:01 の「軍団または拠点」から拠点を外した）。部隊を率いる上忍・部隊を率いない
--   上忍（単騎）・首領で、ID は武将ごとの Minimap.joninChumokuIdOf（率いる部隊 ID でなく、将の ID）。位置は、部隊を率いる上忍は
--   率いる部隊の位置、ほかは上忍の位置。拠点と、武将のいない部隊（拠点の守備・伏兵部隊・上忍の撃破の後に残った部隊）は、
--   武将の代わりに出さない（拠点の耐久は、中にいる拠点の固定札と名札が別の場所に出す）
-- - 注目（直接ポイントした武将）は、今までの見ている味方部隊と同じ選び方（Minimap.chumokuKohoOf・nextChumoku）を両軍の武将に
--   広げて決める。自分のキャラクターから測ったカメラの向きの ChumokuAngle 度以内で向きの差が一番小さい武将へ、
--   ChumokuDelay 秒（そばの武将は ChumokuNearDelay 秒）の猶予を置いて移り、角度の中に武将がいない間（武将のいない拠点だけを
--   見ているときも）は今の注目のまま。注目がいなくなったら、反対側の段に出していた武将（同じ地点の相手）へ、それもいなければ
--   自分に一番近い武将（両軍のどちらでも）へすぐ移る（#119 の PM判断 2026-10-24 11:52。前は味方軍の武将を先にしていたので、
--   足元で戦っている敵将より、戦いと関係の無い近くの味方将が選ばれ、敵将の兵力が見えなくなった）。そのときカメラの向きの先に
--   別の武将がいても先にせず、その武将へは向き始めてから ChumokuDelay 秒の猶予の後に移る（Minimap.nextChumoku。#119 の
--   PM判断 2026-10-29 09:45。前は猶予を置かずにカメラの向きの先の武将へ移り、反対側の段の武将が出なかった）。まだ選んで
--   いないときは、何も出していないので、カメラの向きの先の武将、いなければ自分に一番近い武将をすぐ選ぶ。窓口の SetChumoku で
--   決めた武将（pinned）がいれば、カメラの向きより先にそれを注目にする（決めた指定は、次の出撃の始まりにサーバーが消す）
-- - 注目は自分の近くの武将に限る（#119 の PM判断 2026-10-24 朝の見直し条件「離れた無関係な将の情報が残って『今戦っている相手』と
--   誤認させる」。10/24 の Studio で、試験用ステージの中央で敵将1と 2・味方将3と 9 の距離で乱戦している間、カメラの向きの先の
--   数百スタッド先の本陣の敵首領が出撃の直後から注目のままで、右上はその1段だけだった。伊賀1では敵将1が倒れた直後に、カメラの
--   向きの先の約 558 先の味方首領 ハヤテへ移った）。新しく注目にする武将（カメラの向きの先の武将と、注目がいなくなったときの
--   移り先）は、起点から Minimap 節の ChumokuMaxDistance 以内の武将だけにし、今の注目は ChumokuKeepDistance より遠ざかったら
--   いなくなったのと同じに外して、すぐ移り先（どれも ChumokuMaxDistance 以内）へ移る。どちらにもいなければ2段とも出さない。
--   2つの距離は上忍と首領を個体で出す実体化圏の出す・消す半径と同じで、画面に体の出ない武将を「見ている」としない。
--   窓口の SetChumoku で決めた武将は距離を問わない（確認用。決めるのをやめた後は、遠ければ外れる）。反対側の段は注目からの
--   関係（交戦相手・同じ拠点・周辺）で選ぶので、自分からの距離では絞らない
-- - 注目の軍の段には注目を出す。反対側の段は、注目と同じ地点の交戦相手の武将（aiteListOf）を先にし、いなければ注目から周辺の
--   距離（Kosen 節の StartDistance。敵味方の部隊が交戦を始める距離）以内の反対側の武将を選ぶ。どちらも注目に近いものを選び、
--   同じ近さなら今その段に出している武将を残す（それも同じなら ID の順）。どちらもいなければ、その段は出さない
--   （遠くの関係の無い武将で2段を埋めない）
-- - 同じ地点の交戦相手は、率いる部隊どうしが交戦している（部隊の Attribute の Kosen。どちらの部隊から見ても）武将と、同じ拠点の
--   範囲の中にいる（片方が相手の軍の拠点を攻め、もう片方が守る）武将。部隊どうしの交戦を、同じ拠点の中にいることより先にする。
--   拠点は候補でなく、範囲だけを使う（範囲の向きは LabelSentaku.insideKyoten と同じ）
-- - 反対側の段は、注目が替わったときと、今の武将がいなくなるか選べる武将（交戦相手がいればその中、いなければ周辺の武将）から
--   外れたときはすぐ替え、古い武将の数を残さない。ほかは、別の武将が ChumokuDelay 秒続けて一番になってから替える（動く部隊の
--   近さが入れ替わるたびに替えない）
-- - 段は軍で決まる。上段が空でも下段を上へ繰り上げない（MinimapController が段ごとに出し分ける）。注目にできる武将が
--   1人もいなければ2段とも出さない
-- - 同じ将・軍団への注目を引き継ぐ（21:14 の PM判断。10/23 の Studio で、部隊なしの将を注目にした直後に、その将が増援の合流で
--   新しい部隊（Teki2Saihen1）を持つと、注目がカメラの向きの別の対象へ移った）。候補 ID を将の ID にしているので、単騎の将が
--   増援の合流で新しい部隊を持っても、部隊を失って単騎になっても、同じ将が注目の範囲（注目は倒れるまでで、自分から
--   ChumokuKeepDistance 以内にいる間。反対側の段は交戦相手か周辺の武将でいる間）にいる間は同じ段に出し続け、部隊 ID が
--   替わっただけで別の将へ移さない。将が倒れたか範囲の外へ出たときと、カメラの向きで別の武将を選んだときは、上の切り替えの
--   決まりのまま

local Config = require("./Config")
local Gun = require("./Gun")
local LabelSentaku = require("./LabelSentaku")
local Minimap = require("./Minimap")

export type Params = Config.MinimapSection

-- 候補の武将1人。位置は水平の (x, z)
export type Koho = {
	-- 候補 ID（武将の Minimap.joninChumokuIdOf。率いる部隊が替わっても同じ）
	id: string,
	-- 武将のキャラクター ID（上忍と首領の ID）
	joninId: string,
	gun: Gun.Gun,
	x: number,
	z: number,
	-- 率いる部隊 ID と、その部隊の交戦の相手の部隊 ID（部隊の Attribute の Kosen）。部隊を率いない上忍と首領は nil
	butai: string?,
	kosen: string?,
}

-- 拠点の範囲（同じ地点の交戦相手を決めるのに使う。候補にはしない）。中心は水平の (x, z)、大きさと向きは拠点の Attribute の
-- Size・Yaw
export type Kyoten = {
	id: string,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	yaw: number,
}

-- 軍ごとの段に出す候補 ID（上段は Mikatagun、下段は Tekigun）。出さない段は入れない
export type Dan = { [Gun.Gun]: string }

-- 選び方の状態。chumoku は注目（直接ポイントした武将）、aite は反対側の段の選び方（Minimap.nextChumoku と同じ形）、
-- dan は今出している段
export type State = {
	chumoku: Minimap.Chumoku,
	aite: Minimap.Chumoku,
	dan: Dan,
}

-- 選び直す材料
export type Input = {
	kohoList: { Koho },
	-- 拠点の範囲。省くと同じ拠点の中の武将を交戦相手に数えない
	kyotenList: { Kyoten }?,
	-- 向きと近さ（注目にする距離も）を測る起点（自分のキャラクターの位置。いなければカメラの位置）と、カメラの水平の向き
	originX: number,
	originZ: number,
	lookX: number,
	lookZ: number,
	-- 窓口の SetChumoku で決めた武将の候補 ID（起点からの距離を問わない）。無ければ nil
	pinned: string?,
	-- 今の時刻（秒）
	now: number,
}

local ChumokuNidan = {}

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

-- 2人の武将の近さ（位置の間）
function ChumokuNidan.kyoriOf(a: Koho, b: Koho): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 武将 koho が拠点 kyoten の範囲の中にいるか（縁の上は中に含める）
local function inside(koho: Koho, kyoten: Kyoten): boolean
	return LabelSentaku.insideKyoten(koho.x, koho.z, kyoten.x, kyoten.z, kyoten.sizeX, kyoten.sizeZ, kyoten.yaw)
end

-- 2人の武将が同じ拠点の範囲の中にいるか
local function onajiKyoten(a: Koho, b: Koho, kyotenList: { Kyoten }): boolean
	for _, kyoten in kyotenList do
		if inside(a, kyoten) and inside(b, kyoten) then
			return true
		end
	end
	return false
end

-- 注目 chumoku と同じ地点の交戦相手（反対側の軍の武将）。率いる部隊どうしが交戦している（Kosen。どちらの部隊から見ても）武将が
-- いればそれだけ、いなければ注目と同じ拠点の範囲の中にいる武将。いなければ空
function ChumokuNidan.aiteListOf(kohoList: { Koho }, chumoku: Koho, kyotenList: { Kyoten }?): { Koho }
	local kosen: { Koho } = {}
	local onaji: { Koho } = {}
	for _, koho in kohoList do
		if koho.gun == chumoku.gun then
			continue
		end
		local mine, theirs = chumoku.butai, koho.butai
		if mine and theirs and (chumoku.kosen == theirs or koho.kosen == mine) then
			table.insert(kosen, koho)
		elseif kyotenList and onajiKyoten(chumoku, koho, kyotenList) then
			table.insert(onaji, koho)
		end
	end
	return if #kosen > 0 then kosen else onaji
end

-- 注目 chumoku から周辺の距離 shuhen 以内の、反対側の軍の武将
function ChumokuNidan.shuhenListOf(kohoList: { Koho }, chumoku: Koho, shuhen: number): { Koho }
	local list: { Koho } = {}
	for _, koho in kohoList do
		if koho.gun ~= chumoku.gun and ChumokuNidan.kyoriOf(chumoku, koho) <= shuhen then
			table.insert(list, koho)
		end
	end
	return list
end

-- list のうち注目 chumoku に一番近い武将の ID。同じ近さなら keep（今その段に出している武将）、それも同じなら ID の順。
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

-- 選び直す。state は前の状態（書き換えない）、input は今の武将と拠点の範囲とカメラ。params を省くと Config.luau の Minimap 節、
-- shuhen を省くと Kosen 節の StartDistance を周辺の距離にする
function ChumokuNidan.next(state: State, input: Input, params: Params?, shuhen: number?): State
	local p = params or Config.Minimap
	local distance = shuhen or Config.Kosen.StartDistance
	local now = input.now
	local erabu = p.ChumokuMaxDistance
	local tamotsu = math.max(p.ChumokuKeepDistance, erabu)
	local byId: { [string]: Koho } = {}
	-- 今の注目を保てる武将（起点から ChumokuKeepDistance 以内）と、新しく注目にできる武将（ChumokuMaxDistance 以内）
	local nokoru: { [string]: boolean } = {}
	local chikai: { [string]: boolean } = {}
	local mukiList: { Minimap.ChumokuKoho } = {}
	for _, koho in input.kohoList do
		byId[koho.id] = koho
		local dx, dz = koho.x - input.originX, koho.z - input.originZ
		local kyori2 = dx * dx + dz * dz
		if kyori2 > tamotsu * tamotsu then
			continue
		end
		nokoru[koho.id] = true
		if kyori2 > erabu * erabu then
			continue
		end
		chikai[koho.id] = true
		-- どの候補も武将なので、そばでも画面の中央に捉え続ければ選べる（Minimap.chumokuKohoOf のそばの上忍の例外）
		table.insert(mukiList, { id = koho.id, x = koho.x, z = koho.z, jonin = true })
	end

	-- 注目。窓口で決めた武将がいればそれ（距離を問わない）、いなければカメラの向きの先へ猶予を置いて移る
	local before = state.chumoku.current
	local chumoku: Minimap.Chumoku
	local pinned = input.pinned
	if pinned and byId[pinned] then
		chumoku = { current = pinned, pending = nil, since = now }
	else
		local koho, kohoNear =
			Minimap.chumokuKohoOf(mukiList, input.originX, input.originZ, input.lookX, input.lookZ, p)
		-- 注目がいなくなったときに、すぐ移る先（カメラの向きの先の別の武将へは、nextChumoku がいつもの猶予の後に移す）。
		-- 反対側の段に出していた武将（同じ地点の相手）、いなければ自分に一番近い武将（両軍のどちらでも。同じ近さなら ID の順。
		-- #119 の PM判断 2026-10-24 11:52・2026-10-29 09:45）。どれも ChumokuMaxDistance 以内。まだ選んでいないときは
		-- 反対側の段が無いので、カメラの向きの先の武将がいなければ一番近い武将
		local partner: string? = nil
		for gun, id in state.dan do
			if id == before then
				partner = state.dan[Gun.opponentOf(gun)]
			end
		end
		local fallback = if partner and chikai[partner]
			then partner
			else Minimap.nearestOf(mukiList, input.originX, input.originZ)
		-- ChumokuKeepDistance より遠ざかった注目は、いなくなったのと同じに外す
		chumoku = Minimap.nextChumoku(state.chumoku, koho, fallback, nokoru, now, p, kohoNear)
	end
	local focus = if chumoku.current then byId[chumoku.current] else nil
	if not focus then
		return { chumoku = chumoku, aite = { current = nil, pending = nil, since = now }, dan = {} }
	end

	-- 反対側の段。交戦相手を先にし、いなければ周辺の武将から、注目に近いもの
	local hantai = Gun.opponentOf(focus.gun)
	local list = ChumokuNidan.aiteListOf(input.kohoList, focus, input.kyotenList)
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
		-- 注目が替わったか、今の武将がいなくなったか選べなくなった。待たずに替える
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

-- 確認用の文（「Chumoku=Jonin:ShikenJonin1;Mikatagun=Jonin:ShikenJonin3;Tekigun=Jonin:ShikenJonin1」。出さない段と注目の
-- 無いときは「-」）
function ChumokuNidan.describe(state: State): string
	local parts = { `Chumoku={state.chumoku.current or "-"}` }
	for _, gun in ChumokuNidan.DAN_JUN do
		table.insert(parts, `{gun}={state.dan[gun] or "-"}`)
	end
	return table.concat(parts, ";")
end

return ChumokuNidan
