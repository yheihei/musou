--!strict
-- 秘計の伏兵の奇襲の判定。潜んでいる伏兵部隊に、相手の部隊・上忍か首領の本人・プレイヤーが近づいたら奇襲する。
-- 距離は Config.luau の Fukuhei 節にある。Roblox の API は使わない。
--
-- - 味方軍の伏兵部隊は、倒れていない相手の軍の上忍（首領を除く）の本人が JoninKishuRadius 以内に来たら、近くに相手の部隊の
--   中心が来ていても、先にその上忍をきっかけにする（きっかけ Jonin。#113 の PM判断 2026-10-21 19:57。上忍を部隊より先に見るのは
--   2026-10-24 00:40 の PM判断「近くの無関係な守備の部隊に吸われない」）。一番近い本人をきっかけにし、その上忍が兵数のある部隊を
--   率いていれば、その部隊を交戦の相手にする（部隊の中心の距離・兵数・交戦中か・攻め先は条件にしない）。部隊を失った上忍なら、
--   交戦する部隊は無い。本人の位置は呼ぶ側が渡す（個体が出ていれば個体の位置）。敵軍の伏兵部隊には広げない
-- - 上忍が来ていなければ、奇襲の相手は、伏兵部隊から KishuRadius 以内に中心がある相手の軍の部隊のうち、一番近いもの
--   （きっかけ Butai）。潜んでいる部隊（相手の伏兵部隊）と、兵数の無い部隊は数えない。距離が同じなら一覧の先の部隊
-- - 上忍も相手の部隊も来ていなければ、味方軍の伏兵部隊は、相手の軍の首領の本人が JoninKishuRadius 以内に来たら奇襲する
--   （きっかけ Jonin。首領は部隊を率いないので、交戦する部隊は無い。近くに本陣の守備がいればそちらが先）
-- - 相手の部隊も上忍も首領も来ていなくても、伏兵部隊の相手の軍がプレイヤーの軍（味方軍）で、KishuRadius 以内に
--   生きているプレイヤーがいれば奇襲する（きっかけ Player。交戦する部隊は無い）
-- - 奇襲した味方軍の伏兵部隊が攻略の方針に入るときの担当の拠点（tantoOf）は、奇襲した位置に一番近い自分の軍の拠点
--
-- 追撃（#113 の PM判断 2026-10-24 00:40「伏兵は発動のきっかけとなった敵将を初期優先標的にし…敵将が単騎・兵0でも本人へ接近して攻撃する」）
-- - 奇襲した味方軍の伏兵部隊は、きっかけの敵将（tsuigekiSakiOf。きっかけ Jonin の上忍か、きっかけ Butai の部隊を率いる上忍。
--   首領と倒れた上忍は追わない）を追う。将を部隊 ID でなくキャラクター ID で持つので、随伴の兵が全滅しても、増援が合流して
--   率いる部隊の ID が変わっても見失わない
-- - 追う間の判断は tsuigekiOf。将が兵数のある部隊を率いていればその部隊と交戦し（Butai。ほかの部隊と交戦中の部隊でも加わる）、
--   率いていなければ（単騎・兵 0）将の本人の位置へ向かう（Honnin）。将が倒れたか戦場にいない（Gekiha）、本人が伏兵部隊から
--   TsuigekiRadius より離れた（Hanare）、進む一歩が落石の岩を横切るので岩の手前で止められた（Iwa）、将に接しない間が
--   TsuigekiTimeout 秒続いた（Jikan）ら、追うのをやめて攻略の方針に戻る。接するのは、将の部隊と交戦しているか、将の本人が
--   交戦を始める距離（Kosen 節の StartDistance）の内にいるとき。ほかの部隊と交戦している間も、その場で戦っているので待つ秒に数えない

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
	-- 首領か
	shuryo: boolean?,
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

-- 追撃の判断に渡す、伏兵部隊と追う将の今の様子（tsuigekiOf）
export type TsuigekiInput = {
	-- 伏兵部隊の水平の位置
	position: Point,
	-- 伏兵部隊の交戦の相手の部隊 ID（交戦していなければ空）
	aiteList: { string },
	-- 最後の間隔で、進む一歩が自分の軍を止める落石の岩を横切るので、岩の手前で止められたか
	iwaTomari: boolean,
	-- 追う将の本人。戦場にいなければ nil
	jonin: Jonin?,
	-- 将が率いる兵数のある部隊の ID。率いていなければ nil
	joninButai: string?,
	-- 最後に将に接してから（接していなければ追い始めてから）の秒
	hanareByo: number,
}

-- 追い方。Butai は将が率いる部隊と交戦する、Honnin は将の本人の位置へ向かう
export type TsuigekiKind = "Butai" | "Honnin"

-- 追うのをやめた理由。Gekiha は将が倒れたか戦場にいない、Hanare は将の本人が TsuigekiRadius より離れた、Iwa は岩の手前で
-- 止められた、Jikan は接しない間が TsuigekiTimeout 秒続いた
export type TsuigekiOwari = "Gekiha" | "Hanare" | "Iwa" | "Jikan"

-- 追撃の判断の結果。owari があれば追うのをやめる
export type Tsuigeki = {
	kind: TsuigekiKind?,
	owari: TsuigekiOwari?,
	-- Butai で交戦する将の部隊の ID
	butai: string?,
	-- Honnin で向かう将の本人の位置
	position: Point?,
	-- 将に接しているか（将の部隊と交戦しているか、将の本人が交戦を始める距離の内）
	sesshoku: boolean,
	-- 伏兵部隊から将の本人までの水平の距離。将が戦場にいなければ nil
	kyori: number?,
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

-- 味方軍の伏兵部隊 fukuhei の JoninKishuRadius 以内に来た、倒れていない相手の軍の上忍（shuryo なら首領）の本人のうち一番近い
-- ものをきっかけにした奇襲。率いる部隊に兵数があれば交戦の相手にする（中心が遠くても、ほかの部隊と交戦中でも）。来ていなければ nil
local function joninKishuOf(
	fukuhei: Unit,
	units: { Unit },
	joninList: { Jonin },
	opponent: Gun.Gun,
	p: Params,
	shuryo: boolean
): Kishu?
	local nearest: Jonin? = nil
	local nearestDistance = math.huge
	for _, jonin in joninList do
		if jonin.gun == opponent and not jonin.defeated and (jonin.shuryo == true) == shuryo then
			local gap = distance(fukuhei.position, jonin.position)
			if gap <= p.JoninKishuRadius and gap < nearestDistance then
				nearest = jonin
				nearestDistance = gap
			end
		end
	end
	if not nearest then
		return nil
	end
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

-- 伏兵部隊 fukuhei が奇襲するか。奇襲するならきっかけと交戦する相手の部隊を、しなければ nil を返す。
-- units は戦場の部隊、players は生きているプレイヤーの位置、joninList は上忍と首領の本人（倒れた上忍も入れてよい。
-- 省くと上忍と首領の本人では奇襲しない）。見る順は、上忍の本人 → 相手の部隊の中心 → 首領の本人 → プレイヤー
function Fukuhei.kishuOf(
	fukuhei: Unit,
	units: { Unit },
	players: { Point },
	params: Params?,
	joninList: { Jonin }?
): Kishu?
	local p = params or Config.Fukuhei
	local opponent = Gun.opponentOf(fukuhei.gun)
	local joninMiru = fukuhei.gun == Fukuhei.PLAYER_GUN and joninList ~= nil
	-- 近くに無関係な守備の部隊がいても、来た上忍を先にきっかけにする（#113 の PM判断 2026-10-24 00:40）
	if joninMiru then
		local kishu = joninKishuOf(fukuhei, units, joninList :: { Jonin }, opponent, p, false)
		if kishu then
			return kishu
		end
	end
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
	if joninMiru then
		local kishu = joninKishuOf(fukuhei, units, joninList :: { Jonin }, opponent, p, true)
		if kishu then
			return kishu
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

-- 奇襲した伏兵部隊 fukuhei が追う将のキャラクター ID（#113 の PM判断 2026-10-24 00:40）。味方軍の伏兵部隊だけ。きっかけ Jonin の上忍か、
-- きっかけ Butai の部隊を率いる上忍（joninList の butai で引く）。首領・倒れた上忍・相手の軍でない上忍と、プレイヤーと
-- 上忍のいない部隊がきっかけなら nil
function Fukuhei.tsuigekiSakiOf(fukuhei: Unit, kishu: Kishu, joninList: { Jonin }): string?
	if fukuhei.gun ~= Fukuhei.PLAYER_GUN then
		return nil
	end
	local opponent = Gun.opponentOf(fukuhei.gun)
	for _, jonin in joninList do
		if jonin.gun ~= opponent or jonin.defeated or jonin.shuryo then
			continue
		end
		local kikkake = kishu.jonin ~= nil and jonin.id == kishu.jonin
		local hikiiru = kishu.kikkake == "Butai" and kishu.target ~= nil and jonin.butai == kishu.target
		if kikkake or hikiiru then
			return jonin.id
		end
	end
	return nil
end

-- 将を追う伏兵部隊の、この間隔の追い方（#113 の PM判断 2026-10-24 00:40。決まりは冒頭）。params は Fukuhei 節、startDistance は
-- 将の本人に接する距離（省くと Kosen 節の StartDistance。単騎の上忍が部隊と戦う距離と同じ）
function Fukuhei.tsuigekiOf(input: TsuigekiInput, params: Params?, startDistance: number?): Tsuigeki
	local p = params or Config.Fukuhei
	local jonin = input.jonin
	if not jonin or jonin.defeated then
		return { kind = nil, owari = "Gekiha", butai = nil, position = nil, sesshoku = false, kyori = nil }
	end
	local kyori = distance(input.position, jonin.position)
	local function owari(riyu: TsuigekiOwari): Tsuigeki
		return { kind = nil, owari = riyu, butai = nil, position = nil, sesshoku = false, kyori = kyori }
	end
	if kyori > p.TsuigekiRadius then
		return owari("Hanare")
	end
	local led = input.joninButai
	local result: Tsuigeki
	if led then
		result = {
			kind = "Butai",
			owari = nil,
			butai = led,
			position = nil,
			sesshoku = table.find(input.aiteList, led) ~= nil,
			kyori = kyori,
		}
	else
		if input.iwaTomari then
			return owari("Iwa")
		end
		result = {
			kind = "Honnin",
			owari = nil,
			butai = nil,
			position = { x = jonin.position.x, z = jonin.position.z },
			sesshoku = kyori <= (startDistance or Config.Kosen.StartDistance),
			kyori = kyori,
		}
	end
	-- ほかの部隊と交戦している間は、その場で戦っているので待つ秒に数えない（呼ぶ側が接した時刻を進める）
	if not result.sesshoku and #input.aiteList == 0 and input.hanareByo >= p.TsuigekiTimeout then
		return owari("Jikan")
	end
	return result
end

return Fukuhei
