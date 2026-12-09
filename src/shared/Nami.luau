--!strict
-- 同心円の衝撃波（Config.luau の判定の Nami。アトザの逢魔刻。#108 の PM判断 2026-11-05 18:40）。判定の時刻に足元から出た波が、型の Active 秒で外周まで
-- 一定の速さで広がり（型の速さ #426 を掛ける前の Active。Kata.namiByoOf。#451。地を走る輪は飛ぶ物と同じに、型の速さで速くしない）、相手に届いた瞬間に当たる。回すのはサーバーの JoninKotaiService で、ここは波の先の半径と、届いた相手と、描く輪を決める。
-- 時刻は引数で受け取り、Roblox の API は使わない。
--
-- - 届いたかは、波の先が相手の体の縁に触れたか（HitShape の対象の半径の分だけ早い）。外周の外まで逃げた相手には届かない
-- - 1 回の波で 1 人に 1 度しか決めない。届いた時に当たらなかった相手（高さの外。呼ぶ側が確かめる壁の向こう・無敵・ガードも）へ、波は戻らない
-- - 外にいた相手が内へ駆け込んで波の先とすれ違ったら、届いたことにする（一度に大きく動いても、すり抜けない）
-- - 途中から一覧に現れた相手（再出撃など）は、波がもう通った内側にいれば当てない
-- - 見通しは、届いた相手にだけ呼ぶ側が確かめる（Kata.ateruKohoOf）

local HitShape = require("./HitShape")

-- 1 回の波の状態。K は相手を見分ける値
export type Jotai<K> = {
	-- 波の先の半径（今まで進んだ分）
	hankei: number,
	-- 描いた輪の数
	wa: number,
	-- 波の先より外にいるのを見た相手
	soto: { [K]: boolean },
	-- もう決めた相手（当たった相手も、当たらなかった相手も）
	sumi: { [K]: boolean },
}

-- 描く輪 1 つの内側と外側の半径
export type Wa = {
	inner: number,
	outer: number,
}

local Nami = {}

function Nami.new<K>(): Jotai<K>
	return { hankei = 0, wa = 0, soto = {}, sumi = {} }
end

-- 外周の半径 radius の波が byo 秒で広がるときの、波が出てから t 秒の波の先の半径
function Nami.hankeiOf(radius: number, byo: number, t: number): number
	if byo <= 0 then
		return radius
	end
	return math.clamp(radius * t / byo, 0, radius)
end

-- 波の先が半径 hankei まで進んだ今、新しく届いた相手を返す（原点からの見通しは見ない）。height は波の高さで、上下に外れた相手は飛び越えたものとする。
-- 同じ波で同じ相手を 2 度返さない
function Nami.todoku<K>(
	jotai: Jotai<K>,
	origin: HitShape.Origin,
	height: number,
	hankei: number,
	targets: { HitShape.Target<K> }
): { HitShape.Target<K> }
	local shape: HitShape.Shape = { kind = "Ring", inner = 0, outer = hankei, height = height }
	local mae = jotai.hankei
	local todoita: { HitShape.Target<K> } = {}
	for _, target in targets do
		local ref = target.ref
		if not jotai.sumi[ref] then
			local radius = target.radius or 0
			local inside, distance = HitShape.test(shape, origin, target.position, radius)
			if distance - radius > hankei then
				jotai.soto[ref] = true
			else
				jotai.sumi[ref] = true
				-- 初めて見た相手は、今の波の先が体に掛かっているときだけ届いたことにする（体の全部が前の波の先より内なら、もう通った）
				if inside and (jotai.soto[ref] or distance + radius >= mae) then
					table.insert(todoita, target)
				end
			end
		end
	end
	jotai.hankei = math.max(mae, hankei)
	return todoita
end

-- 波の先が半径 hankei まで進んだ今、新しく描く輪を返す。幅 haba ごとの輪を、波の先がその輪の真ん中に来た時に 1 回ずつ（見た目と当たりのずれを輪の幅の半分までにする）
function Nami.waOf<K>(jotai: Jotai<K>, haba: number, radius: number, hankei: number): { Wa }
	local list: { Wa } = {}
	local zenbu = math.ceil(radius / haba)
	while jotai.wa < zenbu do
		local inner = jotai.wa * haba
		local outer = math.min(inner + haba, radius)
		if hankei < (inner + outer) / 2 then
			break
		end
		table.insert(list, { inner = inner, outer = outer })
		jotai.wa += 1
	end
	return list
end

return Nami
