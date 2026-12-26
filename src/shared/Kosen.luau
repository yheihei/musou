--!strict
-- 交戦の計算。敵味方の部隊が押し合うあいだの損害を、前線幅に上限を付けた
-- ランチェスター一次則に士気を掛ける形で求める。Roblox の API は使わない。
--
-- 1. 前線で刃を交える兵数は前線幅で頭打ちにし、前線の後ろに控える兵も重みを掛けて押す力に数える
--    押す力 = (前線の兵数 + 控えの兵数 × 控えの重み) × 軍の強さ × 支配エリアの倍率 × 兵站切断の倍率 × 士気の補正
--    兵站切断の倍率（#101 の PM判断 2026-11-04 20:49）は切断の区域の部隊の 1撃 × 攻撃の頻度（HeitanSetsudan.pushOf）
-- 2. 士気の補正は相手との士気の差に比例させ、下限と上限で抑える
--    士気の補正 = 1 + (自分の士気 - 相手の士気) × 士気の効き方
-- 3. 1秒あたりの損害は、相手の押す力 × 損害の割合。一次則なので自分の兵数には比例しない
-- 4. 兵数は整数で持ち、1人に満たない損害は端数として次の計算へ持ち越す
--
-- 前線幅・控えの重み・士気の効き方などは引数で受け取る。値は Config.luau の Kosen 節にある。
--
-- 戦場でどの部隊どうしが交戦するかは match が決める。交戦していない部隊は、近づいた一番近い敵の部隊と交戦を始める。
-- 相手が交戦中でも、手前で待たずにその交戦に加わる（#89 の PM判断 2026-10-22 18:41「複数軍団同時に戦ってほしい」。
-- 前は同時の相手を1部隊にして、交戦中の敵の部隊に近づいた部隊を手前で待たせていた）。
-- 離れている組（apart。撤退で交戦から離れた部隊と、離れた相手。#102）は、交戦を始めない。
--
-- 1つの部隊が同時にいくつもの部隊と交戦するとき（senjoStep）は、部隊の押す力を部隊ごとに1回だけ求め（前線幅・控えの重み・
-- 軍の強さ・支配エリアは部隊全体の兵数で）、相手の部隊の兵数の比で分けて向ける（相手ごとの士気の補正はその相手との差）。
-- 相手の数だけ押す力を写して増やさない。部隊の損害は、向けられた押す力の和から1回だけ求め、部隊の兵数と端数に反映する。
-- 相手が1部隊なら step と同じ値になる。
--
-- 同じ間隔に単騎の上忍も削る部隊（単騎の戦いでその部隊を選んだ上忍と、伏兵の追撃で加勢する将。Side の tankiSu）は、押す力を
-- 相手の部隊と将で分ける（wariaiOf。#102 の PM判断 2026-10-28 11:45「同じ部隊の同じ時間分の攻撃能力を複製しない」）。相手の部隊
-- 1つと将1人を同じ1つに数え、数で等しく分ける（将の体力と部隊の兵数を混ぜた重みにしない）。相手の部隊の分は、今までどおり
-- 相手の部隊の兵数の比で分ける。将の分は Tanki.hidanRate の wariai（TankiSenjo.step と JoninService が数える）。前は、部隊どうしの
-- 交戦の押す力と、単騎の上忍を削る力を別々に満額で求めていた（部隊は交戦の相手を押しながら、選んできた将も満額で削った）。
-- 将を削る力は、個体戦の担当（Side の kirikomi）だけを除いた兵から求める（Tanki.hidanRate。
-- #102 の PM判断 2026-10-28 13:45）。
--
-- 両軍の上忍がいる部隊どうしの交戦では、上忍同士も戦う（joninStep）。上忍ごとに攻撃を向ける相手の上忍を1人選び（joninNerai。
-- 最初の相手の上忍を先に、引けなければ交戦の相手すべてから）、片方向の攻撃を1回ずつ数える（joninSenjoStep）。同じ上忍を
-- 何人が選んでもよく、選ばれた上忍の攻撃は自分が選んだ1人へだけ向く（相手の数だけ写さない）。
-- 1秒あたりの与ダメージは、JoninPower を技の倍率にした Stats.damage に士気の補正を掛けたもの。
-- 味方軍の上忍は、率いる部隊の士気が相手より JoninShikiThreshold 以上高いときだけ敵の上忍を削れる。
-- 敵軍の上忍に士気の条件は無い。

local Config = require("./Config")
local Gun = require("./Gun")
local HeitanSetsudan = require("./HeitanSetsudan")
local Stats = require("./Stats")

export type Params = Config.KosenSection

-- 交戦する部隊の片側
export type Side = {
	-- 兵数（整数）
	heisu: number,
	-- 前の計算から持ち越した損害の端数（0 以上 1 未満）。無ければ 0
	fraction: number?,
	-- 計算の担当の外に個体戦の相手を持つ兵がいるか（Kotaisen）。いれば担当を使い切っても端数を残す（#89）
	kirikomi: boolean?,
	shiki: number,
	-- 軍ごとの強さの倍率。無ければ 1
	strength: number?,
	-- 支配エリアの倍率。無ければ 1
	shihaiArea: number?,
	-- 部隊のいる地点が自軍の兵站切断の区域か（#101）。押す力（HeitanSetsudan.pushOf）と個体の1撃（kogekiOf）に掛かる。無ければ切断でない
	setsudan: boolean?,
	-- 同じ間隔にこの部隊が削る単騎の上忍の数（#102 の PM判断 2026-10-28 11:45。上の wariaiOf）。senjoPush だけが見る。無ければ 0
	tankiSu: number?,
	-- 兵数のうち、個体戦の担当の兵の数（出ている下忍の個体のうち、個体戦の相手を持つか、加勢するか（#645）、単騎の上忍の個体へ斬りかかるもの。
	-- Kotaisen.Kotai の kirikomi。#102 の PM判断 2026-10-28 13:45）。単騎の上忍を削る力（Tanki.hidanRate）だけが見て、押す力から
	-- 除く。部隊どうしの交戦は Kotaisen が兵数から除いてから渡すので見ない。無ければ 0
	kirikomi: number?,
	-- この部隊が受ける損害に掛ける倍率（遠くの交戦。Enkei.luau。#563）。無ければ 1
	songaiBai: number?,
}

export type SideResult = {
	-- 計算後の兵数（整数、0 以上）
	heisu: number,
	-- 次の計算へ持ち越す損害の端数
	fraction: number,
	-- この計算で減った兵数
	loss: number,
	-- 計算後の押す力
	push: number,
}

export type Winner = "A" | "B" | "Draw"

export type Result = {
	a: SideResult,
	b: SideResult,
	-- どちらかの兵数が 0 になったか
	settled: boolean,
	-- 決着したときの勝者。両方同時に 0 になったら Draw
	winner: Winner?,
}

-- 交戦の相手を決めるときの部隊。位置は水平の (x, z)
export type Unit = {
	id: string,
	gun: Gun.Gun,
	position: { x: number, z: number },
}

export type Pair = { a: string, b: string }

export type Match = {
	-- 新しく交戦を始める組（部隊 ID）。片方が交戦中なら、もう片方がその交戦に加わる組
	pairs: { Pair },
}

-- 同時に交戦する部隊の片側の計算の結果（senjoStep）
export type SenjoResult = {
	-- 計算後の兵数（整数、0 以上）
	heisu: number,
	-- 次の計算へ持ち越す損害の端数
	fraction: number,
	-- この計算で減った兵数
	loss: number,
}

-- 上忍同士の戦いの片側
export type JoninSide = {
	gun: Gun.Gun,
	-- 今の体力
	health: number,
	attack: number,
	defense: number,
	-- 率いる部隊の士気
	shiki: number,
	-- この上忍が受ける損害に掛ける倍率（遠くの交戦。Enkei.luau。#563）。無ければ 1
	songaiBai: number?,
}

export type JoninResult = {
	-- 計算後の体力（0 以上）
	a: number,
	b: number,
	-- どちらかの体力が 0 になったときの勝者。両方同時に 0 になったら Draw
	winner: Winner?,
}

-- 上忍同士の戦いで攻撃を向ける相手を選ぶときの上忍（joninNerai）
export type JoninKoho = {
	-- 上忍のキャラクター ID
	id: string,
	-- 率いる部隊の交戦の相手の部隊 ID（組を始めた順）
	aite: { string },
}

local Kosen = {}

-- 士気の差による押す力の倍率
function Kosen.shikiHosei(shiki: number, opponentShiki: number, params: Params?): number
	local p = params or Config.Kosen
	return math.clamp(1 + (shiki - opponentShiki) * p.ShikiEffect, p.ShikiHoseiMin, p.ShikiHoseiMax)
end

-- 兵数 heisu の部隊が一度に押す人数（前線の兵と、控えの兵に ReserveWeight を掛けた数の和）
function Kosen.osuNinzu(heisu: number, params: Params?): number
	local p = params or Config.Kosen
	local zensen = math.min(math.max(heisu, 0), p.Zensenhaba)
	return zensen + math.max(heisu - zensen, 0) * p.ReserveWeight
end

-- side が opponent を押す力
function Kosen.push(side: Side, opponent: Side, params: Params?): number
	local p = params or Config.Kosen
	return Kosen.osuNinzu(side.heisu, p)
		* (side.strength or 1)
		* (side.shihaiArea or 1)
		* HeitanSetsudan.pushOf(side.setsudan == true)
		* Kosen.shikiHosei(side.shiki, opponent.shiki, p)
end

local function sideResult(side: Side, heisu: number, fraction: number, push: number): SideResult
	return {
		heisu = heisu,
		fraction = fraction,
		loss = math.max(math.floor(side.heisu), 0) - heisu,
		push = push,
	}
end

-- a と b が dt 秒押し合った後の状態を返す。引数の表は書き換えない。
-- 損害の合計 value から兵数を whole 減らした後の side に残す端数。兵数が 0 なら、個体戦の相手を持つ兵が残る部隊だけ
-- 1 未満の端数を残す（消えると次に計算へ戻る兵の分の端数が無くなる。#89）
local function nokoriFraction(side: Side, value: number, whole: number): number
	if side.heisu > 0 then
		return value - whole
	end
	return if side.kirikomi then value % 1 else 0
end

-- dt が長いときは MaxStep 秒ずつ刻み、減った兵数を次の刻みの押す力に反映する
function Kosen.step(a: Side, b: Side, dt: number, params: Params?): Result
	local p = params or Config.Kosen
	-- 刻みごとに兵数を書き換えるので写しを使う
	local sideA = table.clone(a)
	local sideB = table.clone(b)
	sideA.heisu = math.max(math.floor(a.heisu), 0)
	sideB.heisu = math.max(math.floor(b.heisu), 0)
	local fractionA = a.fraction or 0
	local fractionB = b.fraction or 0

	local elapsed = math.max(dt, 0)
	local steps = math.max(math.ceil(elapsed / p.MaxStep), 1)
	local h = elapsed / steps
	for _ = 1, steps do
		if sideA.heisu == 0 or sideB.heisu == 0 then
			break
		end
		-- 損害は両側同時に求める
		local lossA = fractionA + Kosen.push(sideB, sideA, p) * p.LossRate * h * (sideA.songaiBai or 1)
		local lossB = fractionB + Kosen.push(sideA, sideB, p) * p.LossRate * h * (sideB.songaiBai or 1)
		local wholeA = math.min(math.floor(lossA), sideA.heisu)
		local wholeB = math.min(math.floor(lossB), sideB.heisu)
		sideA.heisu -= wholeA
		sideB.heisu -= wholeB
		fractionA = nokoriFraction(sideA, lossA, wholeA)
		fractionB = nokoriFraction(sideB, lossB, wholeB)
	end

	local winner: Winner? = nil
	if sideA.heisu == 0 and sideB.heisu == 0 then
		winner = "Draw"
	elseif sideB.heisu == 0 then
		winner = "A"
	elseif sideA.heisu == 0 then
		winner = "B"
	end

	return {
		a = sideResult(a, sideA.heisu, fractionA, Kosen.push(sideA, sideB, p)),
		b = sideResult(b, sideB.heisu, fractionB, Kosen.push(sideB, sideA, p)),
		settled = winner ~= nil,
		winner = winner,
	}
end

-- 部隊が同じ間隔に、交戦の相手の部隊 butaiSu 個と単騎の上忍 tankiSu 人を削るときの押す力の分け方（#102 の PM判断
-- 2026-10-28 11:45）。相手の部隊1つと将1人を同じ1つに数え、数で等しく分ける（将の体力と部隊の兵数を混ぜた重みにしない）。
-- 1つ目の値は相手の部隊すべてへ向ける割合（senjoPush が相手の部隊の兵数の比で分ける前）、2つ目は将1人へ向ける割合。相手が
-- 部隊だけなら 1 と、将が1人だけなら将の分が 1 で、今までと同じ。相手がいなければ 0 と 1
function Kosen.wariaiOf(butaiSu: number, tankiSu: number): (number, number)
	local butai = math.max(math.floor(butaiSu), 0)
	local total = math.max(butai + math.max(math.floor(tankiSu), 0), 1)
	return butai / total, 1 / total
end

-- 同時に交戦する部隊の組 kumi（sides の部隊 ID の組）のうち、両方の兵数が 1 以上の組で、部隊ごとに相手の部隊へ向ける
-- 押す力を返す（push[自分][相手]）。部隊の押す力は push（相手との士気の差の補正込み）を部隊全体の兵数で1回だけ求め、
-- 相手の部隊の兵数の比（相手の兵数 ÷ 両方の兵数が 1 以上の組の相手の兵数の和）を掛けて分ける。相手が1部隊なら比は 1 で
-- push と同じ。同じ間隔に単騎の上忍も削る部隊（Side の tankiSu）は、さらに相手の部隊へ向ける割合（wariaiOf の1つ目。相手の
-- 部隊の数は両方の兵数が 1 以上の組の数）を掛ける（#102）。同じ組を2回渡しても1回に数える。どの組も兵数が足りなければ空の
-- 表を返す。引数の表は書き換えない
function Kosen.senjoPush(sides: { [string]: Side }, kumi: { Pair }, params: Params?): { [string]: { [string]: number } }
	local p = params or Config.Kosen
	local function heisuOf(id: string): number
		local side = sides[id]
		return if side then math.max(math.floor(side.heisu), 0) else 0
	end
	-- 部隊ごとの、両方の兵数が 1 以上の組の相手（渡した順。同じ相手は1回）
	local aiteOf: { [string]: { string } } = {}
	local seen: { [string]: { [string]: boolean } } = {}
	local function add(id: string, aite: string)
		local set = seen[id]
		if not set then
			set = {}
			seen[id] = set
			aiteOf[id] = {}
		end
		if not set[aite] then
			set[aite] = true
			table.insert(aiteOf[id], aite)
		end
	end
	for _, item in kumi do
		if item.a ~= item.b and heisuOf(item.a) > 0 and heisuOf(item.b) > 0 then
			add(item.a, item.b)
			add(item.b, item.a)
		end
	end
	local result: { [string]: { [string]: number } } = {}
	for id, list in aiteOf do
		local side = sides[id]
		local total = 0
		for _, aite in list do
			total += heisuOf(aite)
		end
		-- 単騎の上忍も削る部隊は、将へ向ける分を除いた残りを相手の部隊で分ける（将が 0 人なら 1）
		local wariai = Kosen.wariaiOf(#list, side.tankiSu or 0)
		local push: { [string]: number } = {}
		for _, aite in list do
			push[aite] = Kosen.push(side, sides[aite], p) * (heisuOf(aite) / total) * wariai
		end
		result[id] = push
	end
	return result
end

-- 同時に交戦する部隊 sides（部隊 ID から引く）が、組 kumi で dt 秒押し合った後の部隊ごとの状態を返す。引数の表は書き換えない。
-- 部隊の押す力は senjoPush で分け（相手の数だけ増やさない。単騎の上忍も削る部隊は将の分を除く）、部隊の損害は向けられた
-- 押す力の和 × 損害の割合で、部隊ごとに1回だけ兵数と端数へ反映する。dt が長いときは MaxStep 秒ずつ刻み、減った兵数を次の刻みの押す力と分け方に反映する。
-- 兵数が 0 になった部隊の組はその刻みから計算に入れず、ほかの組は続ける。どの組にも入らない部隊は兵数も端数も変えない。
-- 組が1つ（1対1）なら step と同じ値になる
function Kosen.senjoStep(
	sides: { [string]: Side },
	kumi: { Pair },
	dt: number,
	params: Params?
): { [string]: SenjoResult }
	local p = params or Config.Kosen
	-- 刻みごとに兵数を書き換えるので写しを使う
	local work: { [string]: Side } = {}
	local fraction: { [string]: number } = {}
	for id, side in sides do
		local copy = table.clone(side)
		copy.heisu = math.max(math.floor(side.heisu), 0)
		work[id] = copy
		fraction[id] = side.fraction or 0
	end

	local elapsed = math.max(dt, 0)
	local steps = math.max(math.ceil(elapsed / p.MaxStep), 1)
	local h = elapsed / steps
	for _ = 1, steps do
		local push = Kosen.senjoPush(work, kumi, p)
		if next(push) == nil then
			break
		end
		-- 損害は全部の部隊で同時に求める
		local loss: { [string]: number } = {}
		for id in push do
			loss[id] = fraction[id]
		end
		for _, out in push do
			for aite, amount in out do
				loss[aite] += amount * p.LossRate * h * (work[aite].songaiBai or 1)
			end
		end
		for id, value in loss do
			local side = work[id]
			local whole = math.min(math.floor(value), side.heisu)
			side.heisu -= whole
			fraction[id] = nokoriFraction(side, value, whole)
		end
	end

	local result: { [string]: SenjoResult } = {}
	for id, side in sides do
		local heisu = work[id].heisu
		result[id] = {
			heisu = heisu,
			fraction = fraction[id],
			loss = math.max(math.floor(side.heisu), 0) - heisu,
		}
	end
	return result
end

-- 上忍 side が opponent に与える 1 秒あたりのダメージ。味方軍の上忍は、率いる部隊の士気が相手より
-- JoninShikiThreshold 以上高くなければ 0。敵軍の上忍に士気の条件は無い。
-- 味方軍だけの士気の条件は残す（#217 の PM判断 2026-11-30（本人 2026-11-30「おすすめですすめていいよ」）。理由は
-- 「プレイヤーが主役」。画面の外の将どうしの戦いを、プレイヤーが士気を上げないと味方が押せない形にしておく）
function Kosen.joninDamage(side: JoninSide, opponent: JoninSide, params: Params?): number
	local p = params or Config.Kosen
	if side.gun == "Mikatagun" and side.shiki - opponent.shiki < p.JoninShikiThreshold then
		return 0
	end
	return Stats.damage(p.JoninPower, side.attack, opponent.defense) * Kosen.shikiHosei(side.shiki, opponent.shiki, p)
end

-- 両軍の上忍がいる部隊どうしの交戦で、上忍 a と b が dt 秒戦った後の体力を返す。引数の表は書き換えない
function Kosen.joninStep(a: JoninSide, b: JoninSide, dt: number, params: Params?): JoninResult
	local p = params or Config.Kosen
	local elapsed = math.max(dt, 0)
	local healthA = math.max(a.health - Kosen.joninDamage(b, a, p) * elapsed, 0)
	local healthB = math.max(b.health - Kosen.joninDamage(a, b, p) * elapsed, 0)
	local winner: Winner? = nil
	if healthA == 0 and healthB == 0 then
		winner = "Draw"
	elseif healthB == 0 then
		winner = "A"
	elseif healthA == 0 then
		winner = "B"
	end
	return { a = healthA, b = healthB, winner = winner }
end

-- 交戦中の部隊を率いる上忍 list のそれぞれが、この間隔に攻撃を向ける相手の上忍を返す（a は攻撃する list の上忍、b は攻撃される
-- 相手の部隊を率いる上忍。片方向で、list の順）。joninOf は部隊 ID から、その部隊を率いて戦える上忍（倒れていない・部隊から
-- 離れていない）のキャラクター ID を引く（いなければ nil）。上忍ごとに相手は1人だけで、最初の相手（aite[1]）の部隊の上忍を先に、
-- 引けなければ相手の一覧の順（組を始めた順）で次の相手の部隊の上忍を選ぶ。同じ上忍を何人が選んでもよい。引数の表は書き換えない。
-- #89 の PM判断 2026-10-23「各将の攻撃は1更新に1回は攻撃する側の制限であり、攻撃される側を1人に限定しない」。前（28d9f26）は
-- 1人の上忍が1回に入る組を1つにしていたので、2人の将が1人の将の部隊を攻めると、加勢した将が余って戦わなかった
function Kosen.joninNerai(list: { JoninKoho }, joninOf: (butaiId: string) -> string?): { Pair }
	local result: { Pair } = {}
	for _, koho in list do
		for _, butaiId in koho.aite do
			local other = joninOf(butaiId)
			if other ~= nil and other ~= koho.id then
				table.insert(result, { a = koho.id, b = other })
				break
			end
		end
	end
	return result
end

-- 上忍同士の片方向の攻撃 nerai（joninNerai）のうち、データの上で数える組を返す（#650。本人 2026-12-26「計算だけ止める」）。
-- mieruKa(id) は、将 id の体が出ているか。攻撃される将 b の体が出ている組は数えない（見えている将の体力は、型が当たった時だけ
-- 減る）。向きごとに、攻撃される側だけで決める（攻撃する将の体が出ているかは見ない）。型が届くのは体の出ている将だけなので、
-- 同じ相手への攻撃を型とデータで二重に数えることも無い（#566）。引数の表は書き換えない
function Kosen.joninDataNerai(nerai: { Pair }, mieruKa: (id: string) -> boolean): { Pair }
	local result: { Pair } = {}
	for _, pair in nerai do
		if not mieruKa(pair.b) then
			table.insert(result, pair)
		end
	end
	return result
end

-- 片方向の攻撃 nerai に、部隊の交戦が無くても斬り合う 2 人の組 kumi（伏兵の頭 → 囲まれた将。#665 の窮地の行の欄 kashiraDake）を
-- 足した並び。頭と将それぞれの、まだ攻撃を向ける相手のいない側だけに、互いへの攻撃を 1 つ足す（部隊の交戦で相手を選んだ側は、その
-- 相手のまま）。何人もの頭が同じ将を囲んでいれば、頭は全員が将を攻め、将は ID の小さい頭を 1 人だけ攻める。tatakaeru が false の
-- 上忍（倒れた・部隊から離れた）の組は足さない。引数の表は書き換えない
function Kosen.kumiTasu(nerai: { Pair }, kumi: { [string]: string }, tatakaeru: (id: string) -> boolean): { Pair }
	if next(kumi) == nil then
		return nerai
	end
	local result = table.clone(nerai)
	local semeru: { [string]: boolean } = {}
	for _, pair in nerai do
		semeru[pair.a] = true
	end
	local kashira: { string } = {}
	for id in kumi do
		table.insert(kashira, id)
	end
	table.sort(kashira)
	for _, id in kashira do
		local sho = kumi[id]
		if not tatakaeru(id) or not tatakaeru(sho) then
			continue
		end
		for _, pair in { { a = id, b = sho }, { a = sho, b = id } } do
			if not semeru[pair.a] then
				semeru[pair.a] = true
				table.insert(result, pair)
			end
		end
	end
	return result
end

-- 上忍同士の戦いで、片方向の攻撃 nerai（a が b を攻撃する。joninNerai）を dt 秒続けた後の、攻撃された上忍の体力を返す
-- （キャラクター ID から体力。攻撃されなかった上忍は入らない）。与ダメージは sides の今の体力・攻撃・防御・士気で一度に求め
-- （攻撃の順で結果が変わらない）、攻撃1つにつき1回だけ数え、同じ上忍への攻撃は足し合わせる。sides に無い上忍の攻撃と、
-- sides に無い上忍への攻撃は数えない。互いを選び合う1対1なら joninStep と同じ値。引数の表は書き換えない
function Kosen.joninSenjoStep(
	sides: { [string]: JoninSide },
	nerai: { Pair },
	dt: number,
	params: Params?
): { [string]: number }
	local p = params or Config.Kosen
	local elapsed = math.max(dt, 0)
	local damage: { [string]: number } = {}
	for _, pair in nerai do
		local attacker, target = sides[pair.a], sides[pair.b]
		if attacker and target then
			damage[pair.b] = (damage[pair.b] or 0)
				+ Kosen.joninDamage(attacker, target, p) * elapsed * (target.songaiBai or 1)
		end
	end
	local result: { [string]: number } = {}
	for id, amount in damage do
		result[id] = math.max(sides[id].health - amount, 0)
	end
	return result
end

-- 交戦を始められる敵味方の組の候補
type Candidate = { a: Unit, b: Unit, distance: number }

local function distanceOf(a: Unit, b: Unit): number
	local dx, dz = b.position.x - a.position.x, b.position.z - a.position.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 交戦の相手を決める。交戦していない部隊（engaged に無い部隊）は、距離 distance 以内の一番近い敵の部隊と交戦を始める。
-- その敵が交戦中か、同じ呼び出しで組を決めた部隊なら、手前で待たずにその交戦に加わる（#89 の PM判断 2026-10-22 18:41）。
-- 互いに一番近い交戦していない部隊どうしは1つの組にする。1回の呼び出しで交戦していない部隊が足す組は1つ（一番近い相手）で、
-- 交戦中の部隊どうしは組を足さない（同じ組を2回作らない）。距離が同じ組は部隊 ID の順に決める。
-- apart は部隊 ID から引く、離れている相手の部隊 ID（どちらの側に書いても効く）。離れている組は交戦させない
function Kosen.match(
	units: { Unit },
	engaged: { [string]: boolean },
	distance: number,
	apart: { [string]: { [string]: boolean } }?
): Match
	local function isApart(x: string, y: string): boolean
		if not apart then
			return false
		end
		local fromX, fromY = apart[x], apart[y]
		return (fromX ~= nil and fromX[y] == true) or (fromY ~= nil and fromY[x] == true)
	end
	local candidates: { Candidate } = {}
	for i = 1, #units do
		for j = i + 1, #units do
			local a, b = units[i], units[j]
			if a.gun ~= b.gun and not (engaged[a.id] and engaged[b.id]) and not isApart(a.id, b.id) then
				local gap = distanceOf(a, b)
				if gap <= distance then
					-- 組の中の順も部隊 ID の順にそろえる
					if b.id < a.id then
						a, b = b, a
					end
					table.insert(candidates, { a = a, b = b, distance = gap })
				end
			end
		end
	end
	table.sort(candidates, function(x, y)
		if x.distance ~= y.distance then
			return x.distance < y.distance
		elseif x.a.id ~= y.a.id then
			return x.a.id < y.a.id
		end
		return x.b.id < y.b.id
	end)

	-- 組を決めた（交戦中の）部隊。近い組から見て、交戦していない側が1つでもあれば組にする
	local busy: { [string]: boolean } = table.clone(engaged)
	local pairs: { Pair } = {}
	for _, candidate in candidates do
		if not busy[candidate.a.id] or not busy[candidate.b.id] then
			busy[candidate.a.id] = true
			busy[candidate.b.id] = true
			table.insert(pairs, { a = candidate.a.id, b = candidate.b.id })
		end
	end
	return { pairs = pairs }
end

return Kosen
