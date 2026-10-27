--!strict
-- 伏兵の奇襲の後の、きっかけの敵将の隙（#113 の PM判断 2026-10-24 本人プレイFB「発動の引き金になった敵武将は、発動時点から
-- 30秒間、攻撃せず、その場の近くで極めてゆっくり後ずさる」）。対象の将の決め方・隙の始まりと終わり・後ずさる一歩と、隙の間の
-- 将の攻撃をデータの上の戦いから外す計算を持つ。秒・速さ・距離は Config.luau の Fukuhei 節の Atozusari*。Roblox の API は使わない。
--
-- - 対象（taishoOf）は、味方軍の伏兵部隊の奇襲のきっかけになった敵軍の武将の本人。きっかけ Jonin なら、その上忍か首領（首領も
--   本人がきっかけなら対象。追撃 Fukuhei.tsuigekiSakiOf は首領を追わないが、隙は追撃と別に扱う）。きっかけ Butai なら、その部隊を
--   率いる上忍（追撃のきっかけの敵将と同じ）のうち、奇襲したときに伏兵部隊の位置から本人（個体が出ていれば個体の位置、出ていなければ
--   データの位置）までの水平の距離が TsuigekiRadius 以内（ちょうども含む）の将だけ（#113 の PM判断 2026-10-27「部隊経由の隙は
--   奇襲地点の近くにいる将だけ」。別の所でプレイヤーと戦っている将を遠くから止めない）。さらに、奇襲したときに伏兵部隊の位置から
--   本人の位置を見通せる（間を落石の岩か道の障壁の壁が隔てない）将だけ（#114 の PM判断 2026-10-27 13:51 の2「部隊が引き金のときの
--   将の30秒の隙も、距離80以内に加え、伏兵と将が岩・壁で隔てられていないことを開始時に判定する」。見方は呼ぶ側が奇襲の判定と同じ
--   関数 mitooshi で渡す。始めた後は見ない）。上忍のいない部隊・プレイヤー・倒れた将・敵軍の伏兵部隊の奇襲は対象にしない。
--   周りの兵とほかの将は止めない。きっかけ Jonin の本人は、奇襲の判定が見通せる候補だけを選ぶので見直さない
-- - 隙（hajimeru）は奇襲の時刻から AtozusariTime 秒。伏兵部隊が先に減っても、追撃をやめても短くしない。隙の間にまた奇襲の
--   きっかけになったら、その時刻から AtozusariTime 秒まで延ばし、向きをその伏兵部隊から離れる向きに替える（後ずさった距離は
--   続けて数え、範囲を広げない）。将が倒れるか戦場にいなくなったら、呼ぶ側が隙を終える
-- - 後ずさり（ippo）は、伏兵部隊の位置から将の本人へ向かう水平の向き（伏兵部隊から離れる向き）へ、AtozusariSpeed で
--   AtozusariRange まで。一歩ごとに、呼ぶ側が渡す通れるかの関数（道の障壁の壁・通れる範囲の外・落石の岩の並び・首領の本陣の
--   範囲の外）で確かめ、通れなければその場で止まる（回り込まない・飛ばない）。障害物が無くなればまた進む。将が伏兵部隊の位置に
--   いて向きが無ければ後ずさらない。個体として歩く将は、次の一歩を進めるかを susumeru で確かめ、後ずさった距離は実際に動いた
--   分を kazoeru で数える（経った時間で数えると、のけぞりの間や体が阻まれた間も数えて範囲より手前で止まるため）
-- - 隙の間の将は攻撃しない。データの上の上忍同士の戦いでは、隙の将が攻撃を向ける組を外し（neraiOf。ほかの将からの攻撃は受ける）、
--   単騎の戦いでは隙の将から相手へのダメージだけを 0 にする（joninStep・tankiStep。相手の部隊と上忍からは今までどおり受ける）

local Config = require("./Config")
local Fukuhei = require("./Fukuhei")
local Gun = require("./Gun")
local Kosen = require("./Kosen")
local Tanki = require("./Tanki")

export type Params = Config.FukuheiSection

-- 水平の位置。x は東、z は南が +（ワールドの座標）
export type Point = { x: number, z: number }

-- 隙の様子。時刻は呼ぶ側の時計（os.clock）
export type Jotai = {
	-- きっかけになった伏兵部隊の ID と、奇襲したときの伏兵部隊の位置（将はこちらを向いて後ずさる）
	fukuhei: string,
	fukuheiIchi: Point,
	-- 隙を始めた時刻と、終える時刻
	kaishiAt: number,
	owariAt: number,
	-- 後ずさる向き（伏兵部隊の位置から将の本人へ向かう水平の単位ベクトル）。向きが無ければ nil（後ずさらない）
	muki: Point?,
	-- 後ずさった距離（AtozusariRange まで）
	aruita: number,
	-- 最後の一歩を、通れない所で止められたか
	tomatta: boolean,
	-- 隙の間に受けたダメージ（体力の減り。呼ぶ側が足す）
	hidan: number,
}

-- (ax, az) から (bx, bz) へ通れるか
export type Tooreru = (ax: number, az: number, bx: number, bz: number) -> boolean

local Atozusari = {}

-- 一歩に数える秒の上限（個体が飛ばされている間などで間隔が空いても、一度に大きく進めない）
local MAX_DT = 1
-- 向きを決められない、伏兵部隊と将の本人の近さ（スタッド）
local EPS = 1e-3

-- 味方軍の伏兵部隊 fukuhei の奇襲 kishu で、隙にする敵軍の武将のキャラクター ID（決まりは冒頭）。joninList は上忍と首領の本人
-- （倒れた将も入れてよい。判定が外す）。mitooshi は伏兵部隊の位置から将の本人の位置を見通せるか（Fukuhei.kishuOf に渡すのと同じ
-- 関数。省くと見通せる）で、きっかけ Butai の率いる上忍だけに使う。対象がいなければ nil
function Atozusari.taishoOf(
	fukuhei: Fukuhei.Unit,
	kishu: Fukuhei.Kishu,
	joninList: { Fukuhei.Jonin },
	params: Params?,
	mitooshi: Fukuhei.Mitooshi?
): string?
	if fukuhei.gun ~= Fukuhei.PLAYER_GUN then
		return nil
	end
	local p = params or Config.Fukuhei
	local opponent = Gun.opponentOf(fukuhei.gun)
	for _, jonin in joninList do
		if jonin.gun ~= opponent or jonin.defeated then
			continue
		end
		local honnin = kishu.kikkake == "Jonin" and kishu.jonin ~= nil and jonin.id == kishu.jonin
		local dx, dz = jonin.position.x - fukuhei.position.x, jonin.position.z - fukuhei.position.z
		local hikiiru = kishu.kikkake == "Butai"
			and kishu.target ~= nil
			and not jonin.shuryo
			and jonin.butai == kishu.target
			and dx * dx + dz * dz <= p.TsuigekiRadius * p.TsuigekiRadius
			-- 岩か壁に隔てられた将は止めない（#114 の PM判断 2026-10-27 13:51 の2）
			and (
				mitooshi == nil
				or mitooshi(fukuhei.position.x, fukuhei.position.z, jonin.position.x, jonin.position.z)
			)
		if honnin or hikiiru then
			return jonin.id
		end
	end
	return nil
end

-- 伏兵部隊 fukuheiId（位置 fukuheiIchi）の奇襲で、本人が位置 honnin にいる将の隙を時刻 now から始める。隙の間の将なら mae に
-- 今の隙を渡すと、終える時刻を延ばして向きを替え、後ずさった距離・受けたダメージ・始めた時刻は続ける（決まりは冒頭）
function Atozusari.hajimeru(
	fukuheiId: string,
	fukuheiIchi: Point,
	honnin: Point,
	now: number,
	mae: Jotai?,
	params: Params?
): Jotai
	local p = params or Config.Fukuhei
	local dx, dz = honnin.x - fukuheiIchi.x, honnin.z - fukuheiIchi.z
	local length = math.sqrt(dx * dx + dz * dz)
	local muki: Point? = if length > EPS then { x = dx / length, z = dz / length } else nil
	local owariAt = now + p.AtozusariTime
	return {
		fukuhei = fukuheiId,
		fukuheiIchi = { x = fukuheiIchi.x, z = fukuheiIchi.z },
		kaishiAt = if mae then mae.kaishiAt else now,
		owariAt = if mae then math.max(mae.owariAt, owariAt) else owariAt,
		muki = muki,
		aruita = if mae then mae.aruita else 0,
		tomatta = false,
		hidan = if mae then mae.hidan else 0,
	}
end

-- 時刻 now に隙の間か
function Atozusari.chuOf(jotai: Jotai?, now: number): boolean
	return jotai ~= nil and now < jotai.owariAt
end

-- 隙の残りの秒（0 以上）
function Atozusari.nokoriOf(jotai: Jotai, now: number): number
	return math.max(jotai.owariAt - now, 0)
end

-- まだ後ずされる距離（0 以上）
function Atozusari.nokoriKyoriOf(jotai: Jotai, params: Params?): number
	local p = params or Config.Fukuhei
	return math.max(p.AtozusariRange - jotai.aruita, 0)
end

-- 今の位置 here から dt 秒ぶん後ずさる一歩の先の位置と、その距離。範囲を後ずさり終えたか、向きが無ければ nil。
-- 一歩を通れなければ止められたことを書き、nil を返す（決まりは冒頭）
local function ippoSaki(jotai: Jotai, here: Point, dt: number, tooreru: Tooreru?, p: Params): (Point?, number)
	local muki = jotai.muki
	local kyori = math.min(p.AtozusariSpeed * math.clamp(dt, 0, MAX_DT), Atozusari.nokoriKyoriOf(jotai, p))
	if not muki or kyori <= 0 then
		jotai.tomatta = false
		return nil, 0
	end
	local x, z = here.x + muki.x * kyori, here.z + muki.z * kyori
	if tooreru and not tooreru(here.x, here.z, x, z) then
		jotai.tomatta = true
		return nil, 0
	end
	jotai.tomatta = false
	return { x = x, z = z }, kyori
end

-- 今の位置 here から dt 秒ぶん後ずさった位置（決まりは冒頭）。進めた距離を後ずさった距離に足し、通れずに止められたかを書く。
-- 範囲を後ずさり終えたか、向きが無ければ here のまま（止められたことにはしない）。tooreru を省くとどこでも通れる
function Atozusari.ippo(jotai: Jotai, here: Point, dt: number, tooreru: Tooreru?, params: Params?): Point
	local saki, kyori = ippoSaki(jotai, here, dt, tooreru, params or Config.Fukuhei)
	if not saki then
		return { x = here.x, z = here.z }
	end
	jotai.aruita += kyori
	return saki
end

-- 個体として歩く将が、今の位置 here から dt 秒ぶんの次の一歩を進めるか（Atozusari.ippo と同じ判定で、止められたかを書く）。
-- 後ずさった距離は足さない（個体は Humanoid で歩くので、実際に動いた分を kazoeru で数える）
function Atozusari.susumeru(jotai: Jotai, here: Point, dt: number, tooreru: Tooreru?, params: Params?): boolean
	local saki = ippoSaki(jotai, here, dt, tooreru, params or Config.Fukuhei)
	return saki ~= nil
end

-- 個体として歩く将が、前に見た位置 mae から今の位置 here へ実際に動いた分のうち、後ずさる向きの成分（前へ戻った分は引かない）を
-- 後ずさった距離に足す（AtozusariRange まで）。のけぞり・吹き飛びで歩けなかった間は、呼ぶ側が mae を捨てて数えない
function Atozusari.kazoeru(jotai: Jotai, mae: Point, here: Point, params: Params?)
	local muki = jotai.muki
	if not muki then
		return
	end
	local p = params or Config.Fukuhei
	local susunda = (here.x - mae.x) * muki.x + (here.z - mae.z) * muki.z
	if susunda > 0 then
		jotai.aruita = math.min(jotai.aruita + susunda, p.AtozusariRange)
	end
end

-- 個体を歩かせる先。今の位置 here から後ずさる向きへ、まだ後ずされる距離だけ先の点。後ずされなければ nil
function Atozusari.mokuhyoOf(jotai: Jotai, here: Point, params: Params?): Point?
	local muki = jotai.muki
	local nokori = Atozusari.nokoriKyoriOf(jotai, params)
	if not muki or nokori <= 0 then
		return nil
	end
	return { x = here.x + muki.x * nokori, z = here.z + muki.z * nokori }
end

-- 上忍同士の戦いで攻撃を向ける組 nerai（Kosen.joninNerai。a が b を攻撃する）から、攻撃する上忍 a が隙の間（tomaru が true）の
-- 組を外した一覧（順は変えない）。隙の上忍が攻撃される組は残す
function Atozusari.neraiOf(nerai: { Kosen.Pair }, tomaru: (id: string) -> boolean): { Kosen.Pair }
	local result: { Kosen.Pair } = {}
	for _, pair in nerai do
		if not tomaru(pair.a) then
			table.insert(result, pair)
		end
	end
	return result
end

-- 単騎の上忍 a と b が dt 秒戦った後の体力（Kosen.joninStep）。隙の間の側（aTomaru・bTomaru）は相手を削らない。
-- どちらも隙でなければ Kosen.joninStep と同じ値
function Atozusari.joninStep(
	a: Kosen.JoninSide,
	b: Kosen.JoninSide,
	dt: number,
	aTomaru: boolean,
	bTomaru: boolean,
	params: Kosen.Params?
): Kosen.JoninResult
	local result = Kosen.joninStep(a, b, dt, params)
	local healthA = if bTomaru then math.max(a.health, 0) else result.a
	local healthB = if aTomaru then math.max(b.health, 0) else result.b
	local winner: Kosen.Winner? = nil
	if healthA == 0 and healthB == 0 then
		winner = "Draw"
	elseif healthB == 0 then
		winner = "A"
	elseif healthA == 0 then
		winner = "B"
	end
	return { a = healthA, b = healthB, winner = winner }
end

-- 単騎の上忍 jonin と部隊 butai が dt 秒戦った後（Tanki.step）。上忍が隙の間（tomaru）なら、部隊の兵は減らさず端数も変えず、
-- 部隊が上忍を削る分（Tanki.kaseiDamage。隙でないときの Tanki.step の上忍の減りと同じ速さ）だけを数える
function Atozusari.tankiStep(
	jonin: Kosen.JoninSide,
	butai: Kosen.Side,
	dt: number,
	tomaru: boolean,
	params: Tanki.Params?
): Tanki.Result
	if not tomaru then
		return Tanki.step(jonin, butai, dt, params)
	end
	local before = math.max(jonin.health, 0)
	local damage = Tanki.kaseiDamage(jonin, butai, dt)
	return {
		health = before - damage,
		heisu = math.max(math.floor(butai.heisu), 0),
		fraction = butai.fraction or 0,
		loss = 0,
		damage = damage,
	}
end

return Atozusari
