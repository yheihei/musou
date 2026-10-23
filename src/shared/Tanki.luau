--!strict
-- 単騎の交戦（#181 の PM判断 2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」）。率いる兵の無い上忍（突撃と突破。
-- Gundan.luau の状態から GundanService が決め、JoninService が戦わせる）が、近くの相手の部隊と戦うときの損害と、戦う相手の選び方。
-- Roblox の API は使わない。値は Config.luau の Tanki 節と、Kosen・Genin・Stats 節にある。
--
-- - 上忍が部隊に与える損害（1秒あたりの兵数）は、Tanki 節の Power を技の倍率にした与ダメージ（Stats.damage。下忍は防御を
--   持たないので防御 0）を下忍の体力（Genin 節の MaxHealth）で割り、士気の差の補正（Kosen.shikiHosei）を掛けたもの
-- - 部隊が上忍に与えるダメージ（1秒あたりの体力）は、部隊の押す力（Kosen.push。前線幅・控えの重み・軍の強さ・支配エリア・
--   士気の差）が部隊どうしの交戦で与える損害（Kosen 節の LossRate。兵数）を、下忍の体力で上忍の体力に直し、上忍の防御で
--   軽減したもの（Stats.damage と同じ軽減。与ダメージの下限は付けない）。兵を持たない上忍が兵より速く倒れも長く残りもしないよう、
--   部隊どうしの交戦と同じ速さで削る
-- - 兵数は整数で持ち、1人に満たない損害は端数として次の計算へ持ち越す（Kosen.step と同じ）。体力は 0 で止める。
--   長い経過時間は Kosen 節の MaxStep 秒ずつ刻み、減った兵数を次の刻みの押す力に反映する
-- - 戦う相手は、交戦の距離（Kosen 節の StartDistance）以内で一番近い相手（同じ距離なら部隊を先に、次に ID の順）
-- - 単騎の上忍同士は、今の上忍同士の戦い（Kosen.joninStep）で戦う（呼ぶ側）
-- - 個体として出ている単騎の上忍も、データの上で戦う。個体が型で狙う相手（敵軍はプレイヤー、味方軍は敵軍の下忍の体）を持つ間
--   だけは個体の戦いに任せ、データの上では戦わない（fightsInData。同じ上忍を個体とデータで二重に戦わせない。両軍同じ）。
--   データの上で戦う間、個体は相手の位置から決めた距離まで近づいて止まる（chikazukuIchi。動かすのは JoninKotaiService）

local Config = require("./Config")
local Kosen = require("./Kosen")
local Stats = require("./Stats")

export type Params = Config.TankiSection

-- 単騎の上忍の側。士気は率いる部隊が無いので、呼ぶ側が軍全体の士気を渡す
export type JoninSide = Kosen.JoninSide

export type Result = {
	-- 計算後の上忍の体力（0 以上）
	health: number,
	-- 計算後の部隊の兵数（整数、0 以上）と、次の計算へ持ち越す損害の端数
	heisu: number,
	fraction: number,
	-- この計算で部隊から減った兵数と、上忍が失った体力
	loss: number,
	damage: number,
}

-- 戦う相手の候補。kind は相手の部隊（Butai）か単騎の上忍（Jonin）
export type Aite = {
	kind: "Butai" | "Jonin",
	id: string,
	position: { x: number, z: number },
}

local Tanki = {}

-- 上忍 jonin が部隊 butai に与える 1 秒あたりの損害（兵数）
function Tanki.gekihaRate(jonin: JoninSide, butai: Kosen.Side, params: Params?): number
	local p = params or Config.Tanki
	return Stats.damage(p.Power, jonin.attack, 0) / Config.Genin.MaxHealth * Kosen.shikiHosei(jonin.shiki, butai.shiki)
end

-- 部隊 butai が上忍 jonin に与える 1 秒あたりのダメージ（体力）
function Tanki.hidanRate(jonin: JoninSide, butai: Kosen.Side): number
	local stats = Config.Stats
	local push = Kosen.push(butai, { heisu = 0, shiki = jonin.shiki })
	local reduction = stats.DefenseHalf / (stats.DefenseHalf + math.max(jonin.defense, 0))
	return push * Config.Kosen.LossRate * Config.Genin.MaxHealth * reduction
end

-- 上忍 jonin と部隊 butai が dt 秒戦った後の状態を返す。引数の表は書き換えない。
-- dt が長いときは Kosen 節の MaxStep 秒ずつ刻み、減った兵数を次の刻みの押す力に反映する
function Tanki.step(jonin: JoninSide, butai: Kosen.Side, dt: number, params: Params?): Result
	local p = params or Config.Tanki
	local start = math.max(math.floor(butai.heisu), 0)
	local heisu = start
	local fraction = butai.fraction or 0
	local health = math.max(jonin.health, 0)
	local elapsed = math.max(dt, 0)
	local steps = math.max(math.ceil(elapsed / Config.Kosen.MaxStep), 1)
	local h = elapsed / steps
	local side: Kosen.Side = table.clone(butai)
	local self: JoninSide = table.clone(jonin)
	for _ = 1, steps do
		if heisu == 0 or health == 0 or h <= 0 then
			break
		end
		side.heisu = heisu
		self.health = health
		-- 損害は両側同時に求める
		local loss = fraction + Tanki.gekihaRate(self, side, p) * h
		local damage = Tanki.hidanRate(self, side) * h
		local whole = math.min(math.floor(loss), heisu)
		heisu -= whole
		fraction = if heisu == 0 then 0 else loss - whole
		health = math.max(health - damage, 0)
	end
	return {
		health = health,
		heisu = heisu,
		fraction = fraction,
		loss = start - heisu,
		damage = math.max(jonin.health, 0) - health,
	}
end

-- 位置 position の単騎の上忍が戦う相手。候補 candidates（呼ぶ側が相手の軍だけに絞る）のうち、距離 distance 以内で一番近いもの。
-- 同じ距離なら部隊を先に、次に ID の順。いなければ nil
function Tanki.aiteOf(position: { x: number, z: number }, candidates: { Aite }, distance: number): Aite?
	local best: Aite? = nil
	local bestGap = math.huge
	for _, candidate in candidates do
		local dx, dz = candidate.position.x - position.x, candidate.position.z - position.z
		local gap = math.sqrt(dx * dx + dz * dz)
		if gap > distance then
			continue
		end
		local current = best
		local better = current == nil
			or gap < bestGap
			or (
				gap == bestGap
				and (
					(candidate.kind == "Butai" and current.kind == "Jonin")
					or (candidate.kind == current.kind and candidate.id < current.id)
				)
			)
		if better then
			best = candidate
			bestGap = gap
		end
	end
	return best
end

-- 単騎で戦う上忍（tanki。JoninService.isTanki）を、データの上で戦わせるか（#181 の PM判断 2026-10-22 18:42・#102）。
-- 個体として出ていても（kotai）データの上で戦う。個体が型で狙う相手を持つ間（nerai。敵軍はプレイヤー、味方軍は敵軍の
-- 下忍の体）だけは個体の戦いに任せる（下忍の個体戦の相手を持つ個体を交戦の計算に入れないのと同じ。二重に戦わない）
function Tanki.fightsInData(tanki: boolean, kotai: boolean, nerai: boolean): boolean
	return tanki and not (kotai and nerai)
end

-- データの上で戦う単騎の上忍の個体が、今の位置 here から相手の位置 aite へ近づいて止まる位置。相手から distance だけ手前
-- （個体の側）の点。もう distance の中にいれば nil（その場で戦う）
function Tanki.chikazukuIchi(
	here: { x: number, z: number },
	aite: { x: number, z: number },
	distance: number
): { x: number, z: number }?
	local dx, dz = here.x - aite.x, here.z - aite.z
	local gap = math.sqrt(dx * dx + dz * dz)
	if gap <= distance then
		return nil
	end
	local rate = distance / gap
	return { x = aite.x + dx * rate, z = aite.z + dz * rate }
end

return Tanki
