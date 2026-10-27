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
-- - 伏兵部隊から相手までの間を落石の岩か道の障壁の壁が隔てる相手は、半径の中でもきっかけにしない（#114 の PM判断 2026-10-27 11:46
--   「岩・道の障壁の壁を挟んだ相手は伏兵の奇襲の引き金にしない。発動条件の距離は維持し、障害物で隔てられた相手だけ除外して、
--   ほかに有効な相手がいればその相手で奇襲できる」。両軍共通）。隔てられているかは呼ぶ側が渡す関数 mitooshi（伏兵部隊の位置から
--   相手の位置を見通せるか）で見る。上忍と首領の本人・部隊の中心・プレイヤーのどれも同じに除き、残りの相手から上の順と距離で選ぶ。
--   隔てられた相手しかいなければ奇襲せず、伏兵部隊は潜み続ける（関数が見通せると返すようになった次の判定で奇襲する）。
--   mitooshi を渡さなければ距離だけで見る。半径の中で除いた相手は saegirareOf で見る（窓口の DumpFukuhei）
-- - 上忍の本人をきっかけにするときは、本人に加えて、交戦の相手にする率いる部隊の中心も伏兵部隊から見通せることを見る（#114 の
--   PM判断 2026-10-27 13:51 の1「上忍本人がきっかけでも、率いる部隊を伏兵の交戦相手・士気低下の対象にする前に、伏兵と部隊が既存の
--   岩・壁で隔てられていないか確認する」「交戦相手がいない場合は空振りで使用済みにならない形」）。本人が見通せても率いる部隊が
--   隔てられていれば、その上忍はきっかけにせず（部隊を相手にしない形で姿を現すと、交戦も追撃も成り立たない空振りになるため）、
--   残りの相手から選ぶ。いなければ潜み続ける。部隊を失った上忍と首領は、今までどおり本人だけを見る。除いた上忍は saegirareOf に
--   率いる部隊の ID（butai）を添えて出す
-- - 合流する前の増援の部隊（Unit の zoen がある部隊。将へ走る・岩の手前で待つ・その場で待つ・帰還中のどれも）の中心は、半径の中でも
--   きっかけにしない（#113 の PM判断 2026-10-27 17:48「合流途上の増援部隊を伏兵の奇襲対象から一時的に外し、伏兵は潜伏を維持する」
--   「敵味方共通」。交戦の始まり ButaiService.startKosen が増援との交戦を断るので、増援で奇襲すると姿を現して士気を下げるだけで
--   交戦も追撃も隙も無い空振りになるため）。増援だけを除き、残りの相手（上忍と首領の本人・ほかの部隊の中心・プレイヤー）から
--   今までの順と距離で選ぶ。増援しかいなければ潜み続ける。合流して増援の部隊が外れた後（兵は将の部隊に入る）と、上忍が撃破されて
--   増援の印が外れた後（zoen が無い）は、今までどおりの相手。上忍の本人と首領のきっかけ・率いる部隊の見方・設置を断る判定
--   （secchiAiteOf は増援の部隊も今までどおり数える）は変えない。半径の中で除いた増援は zoenHazushiOf で見る（窓口の DumpFukuhei。
--   見通しは問わず、saegirareOf には出さない）
-- - 奇襲した味方軍の伏兵部隊が攻略の方針に入るときの担当の拠点（tantoOf）は、奇襲した位置に一番近い自分の軍の拠点
--
-- 設置の制限（#113 の PM判断 2026-10-24 14:51「敵の目の前では伏兵を設置できない」）
-- - 設置地点から SecchiKinshiRadius 以内（境界を含む）に生きている相手がいれば、伏兵を置かない（secchiFukaOf）。敵味方共通で、
--   相手は相手の軍の、兵数のある潜んでいない部隊の中心・下忍の個体・倒れていない上忍と首領の本人（単騎・部隊を失った上忍も）と、
--   相手の軍がプレイヤーの軍ならプレイヤー。兵数の無い部隊・潜んでいる伏兵部隊の個体・倒れた上忍と首領は数えない。合流する前の
--   増援の部隊は、奇襲のきっかけからは外すが、ここでは今までどおり数える（#113 の PM判断 2026-10-27 17:48 は奇襲の対象だけ）
-- - 部隊は中心と出ている個体の両方を見る。中心は奇襲の判定と同じ位置で、置いた直後に部隊の中心で奇襲しないため。個体は、部隊の
--   中心が遠くても目の前に出ている兵を取りこぼさないため。上忍と首領の本人の位置は呼ぶ側が渡す（個体が出ていれば個体の位置）
-- - 設置地点から落石の岩か道の障壁の壁に隔てられた相手は、SecchiKinshiRadius の内でも断る相手にしない（#114 の PM判断
--   2026-10-27 13:51 の2「設置時の『敵が40以内』は、近くで見通せる相手がいれば従来どおり禁止し、岩・壁で隔てられた相手だけなら
--   禁止対象から除く。設置点への補正後の位置で判定し、遮蔽が消えれば既存の奇襲判定を使う」）。隔てられているかは呼ぶ側が渡す
--   関数 mitooshi（設置地点から相手の位置を見通せるか。奇襲の判定と同じ関数）で、部隊の中心・個体・上忍と首領の本人・プレイヤーの
--   どれも同じに見る。見通せる相手が1つでも半径の内にいれば今までどおり断る。mitooshi を渡さなければ距離だけで見る。除いた相手は
--   secchiSaegirareOf で見る（窓口の DumpFukuheiSecchi）
-- - 置いた後に相手が来たら、今までどおり奇襲する（設置の後には見ない。隔てられていた相手も、岩が消えるなどで見通せれば奇襲の判定で
--   奇襲する）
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
-- - 将の本人が伏兵部隊から岩か道の障壁の壁に隔てられていれば（呼ぶ側が honninSaegirare で渡す）、交戦を始める距離の内でも接して
--   いないと数える（#114 の PM判断 2026-10-27 15:48「伏兵部隊と単騎将の間が既存の岩または道の障壁の壁で隔てられている間は、データ上も
--   壁越しに将を削らない」「既存15秒の追撃期限は維持」。隔てられている間は JoninService がデータの上で削らないので、壁の向こうの
--   距離の内に将が居続けても待つ秒を数え、TsuigekiTimeout 秒で Jikan にする）。見通せれば今までどおり接している
-- - 将の部隊が伏兵部隊から岩か道の障壁の壁に隔てられていれば（呼ぶ側が saegirare で渡す）、その部隊との交戦を始めない（hajimeru。
--   #114 の PM判断 2026-10-27 13:51 の1「壁越しの交戦・追撃を成立させず」。岩越しは交戦の始まりも断る）。その場で待ち、接しない間が
--   続けば Jikan で攻略に戻る。隔てるものが無くなれば、次の間隔で交戦を始める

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
	-- 合流する前の増援の部隊なら、合流する上忍のキャラクター ID（ButaiService.zoenOf。奇襲のきっかけにしない。#113 の PM判断
	-- 2026-10-27 17:48）。増援でなければ nil
	zoen: string?,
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

-- 伏兵部隊の位置 (ax, az) から相手の位置 (bx, bz) を見通せるか（間を落石の岩か道の障壁の壁が隔てなければ true。
-- Rakuseki.Mitooshi と同じ形。#114 の PM判断 2026-10-27 11:46）
export type Mitooshi = (ax: number, az: number, bx: number, bz: number) -> boolean

-- 奇襲の判定で、半径の中にいるのに伏兵部隊からの間を隔てられて除いた相手（saegirareOf）
export type Saegirare = {
	kikkake: Kikkake,
	-- 部隊の中心なら部隊 ID、上忍か首領の本人ならキャラクター ID。プレイヤーは nil
	id: string?,
	-- 伏兵部隊からの水平の距離
	distance: number,
	-- 上忍の本人は見通せるが、交戦の相手にする率いる部隊の中心が隔てられて除いたときの、その部隊の ID（#114 の PM判断
	-- 2026-10-27 13:51 の1）。本人が隔てられたときと、上忍の本人でない相手は nil
	butai: string?,
}

-- 奇襲の判定で、半径の中に中心があるのに合流する前の増援の部隊なのできっかけから外した部隊（zoenHazushiOf。#113 の PM判断
-- 2026-10-27 17:48）
export type ZoenHazushi = {
	-- 増援の部隊 ID
	id: string,
	-- 伏兵部隊から部隊の中心までの水平の距離
	distance: number,
	-- 合流する上忍のキャラクター ID
	zoen: string,
}

-- 伏兵の設置の判定（secchiAiteOf）に渡す、下忍の個体
export type Kotai = {
	gun: Gun.Gun,
	-- 個体の水平の位置
	position: Point,
	-- 個体の部隊の ID。部隊に属さない個体（窓口で出した敵）は nil
	butai: string?,
}

-- 伏兵の設置を断る相手の種類。Butai は部隊の中心、Kotai は下忍の個体、Jonin は上忍か首領の本人、Player はプレイヤー
export type SecchiKind = "Butai" | "Kotai" | "Jonin" | "Player"

-- 伏兵の設置を断る、設置地点の近くの相手
export type SecchiAite = {
	kind: SecchiKind,
	-- 部隊 ID（Butai と、部隊の個体の Kotai）か、上忍か首領のキャラクター ID（Jonin）。プレイヤーと部隊に属さない個体は nil
	id: string?,
	-- 設置地点からの水平の距離
	distance: number,
}

-- 伏兵の設置の判定に渡す、設置地点と戦場の様子
export type SecchiInput = {
	-- 設置地点（発動者の足元）
	position: Point,
	-- 伏兵を使う軍
	gun: Gun.Gun,
	-- 戦場の部隊（両軍。潜んでいる伏兵部隊と兵数の無い部隊も入れてよい。判定が外す）
	units: { Unit },
	-- 生きている下忍の個体（両軍を入れてよい。判定が軍で絞る）
	kotai: { Kotai },
	-- 上忍と首領の本人（倒れた上忍と首領も入れてよい。判定が外す）
	joninList: { Jonin },
	-- 生きているプレイヤーの位置
	players: { Point },
	-- 設置地点から相手の位置を見通せるか（Mitooshi の形。間を落石の岩か道の障壁の壁が隔てれば false。#114 の PM判断 2026-10-27
	-- 13:51 の2）。省くと距離だけで見る
	mitooshi: Mitooshi?,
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
	-- 将が率いる部隊の中心が、伏兵部隊から落石の岩か道の障壁の壁に隔てられているか（#114 の PM判断 2026-10-27 13:51 の1）。
	-- 省くと隔てられていない
	saegirare: boolean?,
	-- 将の本人が、伏兵部隊から落石の岩か道の障壁の壁に隔てられているか（#114 の PM判断 2026-10-27 15:48。隔てられていれば
	-- 交戦を始める距離の内でも接していない）。省くと隔てられていない
	honninSaegirare: boolean?,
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
	-- 将に接しているか（将の部隊と交戦しているか、将の本人が交戦を始める距離の内で岩か壁に隔てられていない）
	sesshoku: boolean,
	-- Butai で、この間隔に将の部隊との交戦を始めるか（まだ接しておらず、将の部隊が岩か壁に隔てられていない）
	hajimeru: boolean,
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

-- 奇襲のきっかけの候補（半径の中に来た相手）。jun は見る順（1 上忍の本人・2 部隊の中心・3 首領の本人・4 プレイヤー）
type Koho = {
	kikkake: Kikkake,
	jun: number,
	-- 部隊の中心なら部隊 ID、上忍か首領の本人ならキャラクター ID。プレイヤーは nil
	id: string?,
	-- 交戦する相手の部隊の ID（部隊の中心ならその部隊、上忍の本人なら率いる兵数のある部隊）
	target: string?,
	position: Point,
	distance: number,
	-- 上忍の本人の候補が率いる部隊の中心（交戦の相手の位置。伏兵部隊から見通せるかも見る）。ほかの候補と、部隊を失った上忍は nil
	targetPosition: Point?,
}

-- 上忍 jonin が率いる、兵数のある相手の軍 opponent の部隊（中心の距離・交戦中か・攻め先は問わない）。無ければ nil
local function hikiiruOf(jonin: Jonin, units: { Unit }, opponent: Gun.Gun): Unit?
	local led = jonin.butai
	if not led then
		return nil
	end
	for _, unit in units do
		if unit.id == led and isAite(unit, opponent) then
			return unit
		end
	end
	return nil
end

-- 伏兵部隊 fukuhei の奇襲のきっかけの候補を、見る順（jun）・近い順・一覧の順に並べて返す。上忍と首領の本人は、味方軍の伏兵部隊に
-- joninList を渡したときだけ、倒れていない相手の軍の上忍（首領を除く）と首領を JoninKishuRadius 以内で見る（#113 の PM判断
-- 2026-10-21 19:57。上忍は部隊より先、首領は部隊の後。2026-10-24 00:40）。部隊は相手の軍の兵数のある潜んでいない部隊の中心
-- （合流する前の増援の部隊は除く。#113 の PM判断 2026-10-27 17:48）、プレイヤーは相手の軍がプレイヤーの軍のときだけ、どちらも
-- KishuRadius 以内
local function kohoOf(fukuhei: Unit, units: { Unit }, players: { Point }, p: Params, joninList: { Jonin }?): { Koho }
	local opponent = Gun.opponentOf(fukuhei.gun)
	local result: { Koho } = {}
	local function add(kikkake: Kikkake, jun: number, id: string?, target: Unit?, position: Point, radius: number)
		local gap = distance(fukuhei.position, position)
		if gap <= radius then
			table.insert(result, {
				kikkake = kikkake,
				jun = jun,
				id = id,
				target = if target then target.id else nil,
				position = position,
				distance = gap,
				targetPosition = if target and kikkake == "Jonin" then target.position else nil,
			})
		end
	end
	if fukuhei.gun == Fukuhei.PLAYER_GUN and joninList then
		for _, jonin in joninList do
			if jonin.gun == opponent and not jonin.defeated then
				local jun = if jonin.shuryo then 3 else 1
				add("Jonin", jun, jonin.id, hikiiruOf(jonin, units, opponent), jonin.position, p.JoninKishuRadius)
			end
		end
	end
	for _, unit in units do
		-- 将へ走る増援は交戦を始められない（ButaiService.startKosen が断る）ので、きっかけにしない（zoenHazushiOf で見る）
		if isAite(unit, opponent) and not unit.zoen then
			add("Butai", 2, unit.id, unit, unit.position, p.KishuRadius)
		end
	end
	if opponent == Fukuhei.PLAYER_GUN then
		for _, position in players do
			add("Player", 4, nil, nil, position, p.KishuRadius)
		end
	end
	-- 見る順・近い順（table.sort は同じ並びを保たないので、足した順を添えて比べる）
	local order: { [Koho]: number } = {}
	for index, koho in result do
		order[koho] = index
	end
	table.sort(result, function(a: Koho, b: Koho): boolean
		if a.jun ~= b.jun then
			return a.jun < b.jun
		end
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return order[a] < order[b]
	end)
	return result
end

-- 伏兵部隊 fukuhei から位置 position を見通せるか（mitooshi が無ければ見通せる）
local function mitoosu(fukuhei: Unit, position: Point, mitooshi: Mitooshi?): boolean
	return mitooshi == nil or mitooshi(fukuhei.position.x, fukuhei.position.z, position.x, position.z)
end

-- 伏兵部隊 fukuhei から候補 koho を見通せるか。候補の位置（部隊の中心・本人・プレイヤー）と、上忍の本人の候補なら率いる部隊の
-- 中心も見る（#114 の PM判断 2026-10-27 13:51 の1）。2つ目は、本人は見通せるが率いる部隊だけが隔てられたか
local function mieru(fukuhei: Unit, koho: Koho, mitooshi: Mitooshi?): (boolean, boolean)
	if not mitoosu(fukuhei, koho.position, mitooshi) then
		return false, false
	end
	local targetPosition = koho.targetPosition
	if targetPosition and not mitoosu(fukuhei, targetPosition, mitooshi) then
		return false, true
	end
	return true, false
end

-- 伏兵部隊 fukuhei が奇襲するか。奇襲するならきっかけと交戦する相手の部隊を、しなければ nil を返す。
-- units は戦場の部隊、players は生きているプレイヤーの位置、joninList は上忍と首領の本人（倒れた上忍も入れてよい。
-- 省くと上忍と首領の本人では奇襲しない）。見る順は、上忍の本人 → 相手の部隊の中心 → 首領の本人 → プレイヤーで、同じ順の中では
-- 一番近い相手（同じ距離なら一覧の先）。mitooshi を渡すと、伏兵部隊からの間を落石の岩か道の障壁の壁が隔てる相手（mitooshi が
-- false）を除いて選ぶ（#114 の PM判断 2026-10-27 11:46。省くと距離だけで見る）。上忍の本人は、率いる部隊の中心が隔てられていても
-- 除く（#114 の PM判断 2026-10-27 13:51 の1）。合流する前の増援の部隊（Unit の zoen）の中心は、mitooshi にかかわらずきっかけに
-- しない（#113 の PM判断 2026-10-27 17:48）
function Fukuhei.kishuOf(
	fukuhei: Unit,
	units: { Unit },
	players: { Point },
	params: Params?,
	joninList: { Jonin }?,
	mitooshi: Mitooshi?
): Kishu?
	local p = params or Config.Fukuhei
	for _, koho in kohoOf(fukuhei, units, players, p, joninList) do
		if mieru(fukuhei, koho, mitooshi) then
			return {
				kikkake = koho.kikkake,
				target = koho.target,
				jonin = if koho.kikkake == "Jonin" then koho.id else nil,
				distance = koho.distance,
			}
		end
	end
	return nil
end

-- 伏兵部隊 fukuhei の奇襲の判定（kishuOf と同じ引数）で、半径の中にいるのに mitooshi が見通せないとして除いた相手を、kishuOf が
-- 見る順（上忍の本人 → 部隊の中心 → 首領の本人 → プレイヤー、同じ順の中は近い順）に返す（#114 の PM判断 2026-10-27 11:46。窓口の
-- DumpFukuhei で見る）。本人は見通せるが率いる部隊が隔てられて除いた上忍は、butai にその部隊の ID を添える（13:51 の1）。
-- mitooshi を渡さなければ空
function Fukuhei.saegirareOf(
	fukuhei: Unit,
	units: { Unit },
	players: { Point },
	params: Params?,
	joninList: { Jonin }?,
	mitooshi: Mitooshi?
): { Saegirare }
	local result: { Saegirare } = {}
	if not mitooshi then
		return result
	end
	for _, koho in kohoOf(fukuhei, units, players, params or Config.Fukuhei, joninList) do
		local ok, butaiDake = mieru(fukuhei, koho, mitooshi)
		if not ok then
			table.insert(result, {
				kikkake = koho.kikkake,
				id = koho.id,
				distance = koho.distance,
				butai = if butaiDake then koho.target else nil,
			})
		end
	end
	return result
end

-- 伏兵部隊 fukuhei の奇襲の判定（kishuOf）で、相手の軍の兵数のある潜んでいない部隊の中心が KishuRadius 以内にあるのに、合流する前の
-- 増援の部隊なのできっかけから外した部隊を、近い順（距離が同じなら一覧の先）に返す（#113 の PM判断 2026-10-27 17:48。窓口の
-- DumpFukuhei で見る）。岩か壁に隔てられているかは問わない（隔てられた増援も、ここに出して saegirareOf には出さない）
function Fukuhei.zoenHazushiOf(fukuhei: Unit, units: { Unit }, params: Params?): { ZoenHazushi }
	local p = params or Config.Fukuhei
	local opponent = Gun.opponentOf(fukuhei.gun)
	local result: { ZoenHazushi } = {}
	local order: { [ZoenHazushi]: number } = {}
	for _, unit in units do
		local zoen = unit.zoen
		if zoen and isAite(unit, opponent) then
			local gap = distance(fukuhei.position, unit.position)
			if gap <= p.KishuRadius then
				local item: ZoenHazushi = { id = unit.id, distance = gap, zoen = zoen }
				table.insert(result, item)
				order[item] = #result
			end
		end
	end
	-- 近い順（table.sort は同じ距離の並びを保たないので、足した順を添えて比べる）
	table.sort(result, function(a: ZoenHazushi, b: ZoenHazushi): boolean
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return order[a] < order[b]
	end)
	return result
end

-- 軍 input.gun が地点 input.position に伏兵を置くときの、SecchiKinshiRadius 以内（境界を含む）にいる相手を、設置地点から見通せる
-- 相手（kotowaru）と、岩か壁に隔てられた相手（saegirare）に分けて返す。どちらも近い順（距離が同じなら上忍と首領・部隊の中心・個体・
-- プレイヤーの順）
local function secchiKohoOf(input: SecchiInput, params: Params?): ({ SecchiAite }, { SecchiAite })
	local p = params or Config.Fukuhei
	local radius = p.SecchiKinshiRadius
	local opponent = Gun.opponentOf(input.gun)
	local mitooshi = input.mitooshi
	local result: { SecchiAite } = {}
	local hedate: { [SecchiAite]: boolean } = {}
	local function add(kind: SecchiKind, id: string?, position: Point)
		local gap = distance(input.position, position)
		if gap <= radius then
			local aite: SecchiAite = { kind = kind, id = id, distance = gap }
			table.insert(result, aite)
			if mitooshi and not mitooshi(input.position.x, input.position.z, position.x, position.z) then
				hedate[aite] = true
			end
		end
	end
	for _, jonin in input.joninList do
		if jonin.gun == opponent and not jonin.defeated then
			add("Jonin", jonin.id, jonin.position)
		end
	end
	-- 兵数の無い部隊と潜んでいる伏兵部隊は、中心も個体も数えない
	local excluded: { [string]: boolean } = {}
	for _, unit in input.units do
		if unit.gun ~= opponent then
			continue
		end
		if isAite(unit, opponent) then
			add("Butai", unit.id, unit.position)
		else
			excluded[unit.id] = true
		end
	end
	for _, kotai in input.kotai do
		local butai = kotai.butai
		if kotai.gun == opponent and not (butai and excluded[butai]) then
			add("Kotai", butai, kotai.position)
		end
	end
	if opponent == Fukuhei.PLAYER_GUN then
		for _, position in input.players do
			add("Player", nil, position)
		end
	end
	-- 近い順（table.sort は同じ距離の並びを保たないので、足した順を添えて比べる）
	local order: { [SecchiAite]: number } = {}
	for index, aite in result do
		order[aite] = index
	end
	table.sort(result, function(a: SecchiAite, b: SecchiAite): boolean
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return order[a] < order[b]
	end)
	local kotowaru: { SecchiAite } = {}
	local saegirare: { SecchiAite } = {}
	for _, aite in result do
		table.insert(if hedate[aite] then saegirare else kotowaru, aite)
	end
	return kotowaru, saegirare
end

-- 軍 input.gun が地点 input.position に伏兵を置くときの、SecchiKinshiRadius 以内（境界を含む）にいて設置地点から見通せる相手の一覧
-- （近い順。距離が同じなら上忍と首領・部隊の中心・個体・プレイヤーの順）。空なら置ける（#113 の PM判断 2026-10-24 14:51。
-- input.mitooshi が隔てる相手は除く。#114 の PM判断 2026-10-27 13:51 の2。決まりは冒頭）
function Fukuhei.secchiAiteOf(input: SecchiInput, params: Params?): { SecchiAite }
	local kotowaru = secchiKohoOf(input, params)
	return kotowaru
end

-- 軍 input.gun が地点 input.position に伏兵を置くときの、SecchiKinshiRadius 以内にいるが設置地点から岩か道の障壁の壁に隔てられて
-- 断る相手から除いた相手の一覧（secchiAiteOf と同じ順。#114 の PM判断 2026-10-27 13:51 の2。窓口の DumpFukuheiSecchi で見る）。
-- input.mitooshi を渡さなければ空
function Fukuhei.secchiSaegirareOf(input: SecchiInput, params: Params?): { SecchiAite }
	local _, saegirare = secchiKohoOf(input, params)
	return saegirare
end

-- 軍 input.gun が地点 input.position に伏兵を置けないときの、一番近い相手（secchiAiteOf の先頭）。置けるなら nil
function Fukuhei.secchiFukaOf(input: SecchiInput, params: Params?): SecchiAite?
	return Fukuhei.secchiAiteOf(input, params)[1]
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
		return {
			kind = nil,
			owari = "Gekiha",
			butai = nil,
			position = nil,
			sesshoku = false,
			hajimeru = false,
			kyori = nil,
		}
	end
	local kyori = distance(input.position, jonin.position)
	local function owari(riyu: TsuigekiOwari): Tsuigeki
		return {
			kind = nil,
			owari = riyu,
			butai = nil,
			position = nil,
			sesshoku = false,
			hajimeru = false,
			kyori = kyori,
		}
	end
	if kyori > p.TsuigekiRadius then
		return owari("Hanare")
	end
	local led = input.joninButai
	local result: Tsuigeki
	if led then
		local sesshoku = table.find(input.aiteList, led) ~= nil
		result = {
			kind = "Butai",
			owari = nil,
			butai = led,
			position = nil,
			sesshoku = sesshoku,
			-- 岩か壁に隔てられた将の部隊とは交戦を始めない（#114 の PM判断 2026-10-27 13:51 の1。その場で待つ）
			hajimeru = not sesshoku and not input.saegirare,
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
			-- 岩か壁に隔てられた本人は、距離の内でも接していない（#114 の PM判断 2026-10-27 15:48。データの上で削らないので待つ秒に数える）
			sesshoku = kyori <= (startDistance or Config.Kosen.StartDistance) and not input.honninSaegirare,
			hajimeru = false,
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
