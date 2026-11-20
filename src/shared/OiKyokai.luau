--!strict
-- 将が追う境界（#159 の PM判断 2026-11-20 15:45）。配置の部隊の oiKyokai（Haichi.luau）が、2 つの拠点の中心を結ぶ軸を決める。
-- moto の拠点の中心から saki の拠点の中心へ向かう軸の上で、プレイヤーの位置を射影した距離が Deru を超えたら、その部隊の将は
-- そのプレイヤーを狙う相手の候補から外す。外した相手は、距離が Modoru を下回るまで外したまま（境界の上での行き来のばたつき止め）。
-- 円ではなく saki の側だけを切るので、moto の拠点のほかの側は今までどおり。値は Config.luau の Kata 節の OiKyokai、
-- 使うのは JoninKotaiService の fight（狙う相手の候補を作る所）
local OiKyokai = {}

export type Point = { x: number, z: number }

-- moto から saki へ向かう軸の上で、位置 at を射影した距離（moto が 0、saki の向きが正、逆の向きは負）。
-- moto と saki が同じ点なら軸が決まらないので 0
function OiKyokai.jikuKyori(moto: Point, saki: Point, at: Point): number
	local jx, jz = saki.x - moto.x, saki.z - moto.z
	local nagasa = math.sqrt(jx * jx + jz * jz)
	if nagasa <= 0 then
		return 0
	end
	return ((at.x - moto.x) * jx + (at.z - moto.z) * jz) / nagasa
end

-- 軸の距離 s の相手が今 境界の外か。mae は前の判断で外だったか。中にいた相手は deru を超えたら外、外にいた相手は
-- modoru を下回るまで外のまま（modoru ちょうどはまだ外）
function OiKyokai.soto(mae: boolean, s: number, deru: number, modoru: number): boolean
	if mae then
		return s >= modoru
	end
	return s > deru
end

-- 境界の外の相手を、狙う相手の候補から外すか。外の相手でも、この将を kioku 秒以内に攻撃していれば外さない（境界の外から
-- 一方的に攻撃されない。#159 の Studio 2026-11-20。部隊ごと境界のそばに出ている将が、外からの攻撃に何もしなかった）。
-- semeta は最後に攻撃してきたのがその相手か、keika は最後に攻撃されてからの秒。攻撃が止んで kioku 秒を過ぎれば、また外す
function OiKyokai.hazusu(soto: boolean, semeta: boolean, keika: number, kioku: number): boolean
	if not soto then
		return false
	end
	return not (semeta and keika <= kioku)
end

return OiKyokai
