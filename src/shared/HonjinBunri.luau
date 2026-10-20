--!strict
-- 本陣の守備と首領を離す比較の置き方（#134 の PM判断 2026-10-21 の B 案）。敵軍の本陣の範囲の中で、守備の部隊を入口側へ、
-- 首領を奥側へ、本陣の中心を通る入口の向きの線の上に、中心から半分ずつ反対向きに離した位置を決める。
-- 置くのと足場の確かめは HonjinBunriService、値は Config.luau の HonjinBunri 節にある。Roblox の API は使わない。
--
-- - 入口の向きは、本陣へ着くつながりの道の向き（道ごとに、本陣の側の最後の経由点か、経由点が無ければ相手の拠点の中心への向き）を
--   長さ 1 にして足した向き。道が無いか、足して打ち消し合ったら、相手の軍の本陣への向き。それも無ければ南（z の +）
-- - 位置は範囲の目印から見た座標（目印の向きに沿った x と z）で決める。範囲の縁から Fuchi の内側に収まるよう、
--   中心からの距離を両方とも同じだけ縮める（中心から見た向きと、左右の釣り合いを保つ）
-- - 置く位置に立てる足場が無ければ、Step ずつ縮めた距離で選び直す（kohoList）。0 まで縮めると今の配置（中心）と同じ
--
-- B を土台にした比べる設定（#134 の PM判断 2026-10-21 の次段階。1つずつ切り替える。値は HonjinBunri 節の Tsuiseki と Geigeki）
-- - 守備の追跡と戻り（canOu・tsuisekiNext）。守備の下忍の個体は、担当の位置（守備の部隊の位置。とどまっている間は入口側の点）から
--   追う範囲 Hani の内のプレイヤーだけを追い始め、追っているプレイヤーは Hani + Haba の内まで追い続ける。それより遠くへ出たら
--   担当の位置へ戻り始め、戻る間は Hani の内に入ったプレイヤーだけを追い直す（Haba の幅で追う・戻るを行き来させない）
-- - 首領の迎え撃ち（geigekiOf）。本陣の範囲の中に守備の下忍がいなくなり、出撃メンバーが範囲の中にいるときに始め、
--   範囲の中に出撃メンバーがいる間は続ける

-- 水平の位置か向き。x は東、z は南が +
export type Point = { x: number, z: number }

-- 守備の部隊と首領を置く位置（範囲の目印から見た座標）と、実際に離した距離
export type Okiba = {
	shubi: Point,
	shuryo: Point,
	-- 守備の部隊と首領の間の距離（中心からの距離の 2 倍）
	kyori: number,
}

-- 守備の下忍の個体の追跡の様子。プレイヤーを追っている（Tsuiseki）か、担当の位置へ戻っている（Modori）か。
-- どちらでもない（担当の位置にとどまっている）なら nil
export type TsuisekiJotai = "Tsuiseki" | "Modori"

-- 追跡の様子が変わった出来事。追い始めた（Oihajime）、戻り始めた（Modorihajime）、担当の位置に戻り終えた（Modotta）、
-- 戻り終える前に追い直した（Oufuku。追う・戻るの往復）
export type TsuisekiHenka = "Oihajime" | "Modorihajime" | "Modotta" | "Oufuku"

local HonjinBunri = {}

-- 長さを 1 にした向き。長さが 0 に近ければ nil
function HonjinBunri.unit(x: number, z: number): Point?
	local length = math.sqrt(x * x + z * z)
	if length < 1e-6 then
		return nil
	end
	return { x = x / length, z = z / length }
end

-- 入口の向き（長さ 1）。center は本陣の中心、tochaku は本陣へ着くつながりの道ごとの点（本陣の側の最後の経由点か相手の拠点の中心）、
-- aiteHonjin は相手の軍の本陣の中心
function HonjinBunri.iriguchiMuki(center: Point, tochaku: { Point }, aiteHonjin: Point?): Point
	local sumX, sumZ = 0, 0
	for _, point in tochaku do
		local muki = HonjinBunri.unit(point.x - center.x, point.z - center.z)
		if muki then
			sumX += muki.x
			sumZ += muki.z
		end
	end
	local muki = HonjinBunri.unit(sumX, sumZ)
	if muki then
		return muki
	end
	local aite = if aiteHonjin then HonjinBunri.unit(aiteHonjin.x - center.x, aiteHonjin.z - center.z) else nil
	return aite or { x = 0, z = 1 }
end

-- 大きさ sizeX・sizeZ の範囲の中心から向き muki（範囲の目印から見た向き、長さ 1）へ、縁から fuchi の内にとどまって
-- 進める距離の上限。fuchi が範囲の半分以上なら 0
function HonjinBunri.maxHanbun(sizeX: number, sizeZ: number, muki: Point, fuchi: number): number
	local halfX = math.max(sizeX / 2 - fuchi, 0)
	local halfZ = math.max(sizeZ / 2 - fuchi, 0)
	local limit = math.huge
	if math.abs(muki.x) > 1e-9 then
		limit = math.min(limit, halfX / math.abs(muki.x))
	end
	if math.abs(muki.z) > 1e-9 then
		limit = math.min(limit, halfZ / math.abs(muki.z))
	end
	return if limit == math.huge then 0 else limit
end

-- 中心から向き muki へ hanbun 進めた点に守備の部隊、反対へ hanbun 進めた点に首領を置く
function HonjinBunri.okibaOf(muki: Point, hanbun: number): Okiba
	local distance = math.max(hanbun, 0)
	return {
		shubi = { x = muki.x * distance, z = muki.z * distance },
		shuryo = { x = -muki.x * distance, z = -muki.z * distance },
		kyori = distance * 2,
	}
end

-- 守備の部隊と首領を kyori 離して置くときの、中心からの距離（範囲の縁から fuchi の内に収まるよう縮める）。
-- 縮めたら 2 つ目に true
function HonjinBunri.hanbunOf(
	sizeX: number,
	sizeZ: number,
	muki: Point,
	kyori: number,
	fuchi: number
): (number, boolean)
	local want = math.max(kyori, 0) / 2
	local limit = HonjinBunri.maxHanbun(sizeX, sizeZ, muki, fuchi)
	if want > limit + 1e-9 then
		return limit, true
	end
	return want, false
end

-- 足場を確かめて選び直すときの、中心からの距離の候補（hanbun から step ずつ縮める大きい順。最後は 0）
function HonjinBunri.kohoList(hanbun: number, step: number): { number }
	local result: { number } = {}
	if step > 0 then
		local distance = hanbun
		while distance > 1e-9 do
			table.insert(result, distance)
			distance -= step
		end
	elseif hanbun > 1e-9 then
		table.insert(result, hanbun)
	end
	table.insert(result, 0)
	return result
end

-- 守備の下忍の個体がプレイヤーを追えるか。aiteKyori はプレイヤーから担当の位置までの水平の距離、oitsuzuke は前の判断で
-- そのプレイヤーを追っていたか。追い始めるのは追う範囲 hani の内、追い続けるのは hani + haba の内
function HonjinBunri.canOu(aiteKyori: number, oitsuzuke: boolean, hani: number, haba: number): boolean
	local limit = hani + (if oitsuzuke then math.max(haba, 0) else 0)
	return aiteKyori <= limit
end

-- 守備の下忍の個体の、次の追跡の様子と出来事（無ければ nil）。ou はこの判断でプレイヤーを追うか、tsuita は担当の位置の
-- 自分の位置（部隊の中の自分の位置）に着いているか
function HonjinBunri.tsuisekiNext(jotai: TsuisekiJotai?, ou: boolean, tsuita: boolean): (TsuisekiJotai?, TsuisekiHenka?)
	if ou then
		if jotai == "Tsuiseki" then
			return "Tsuiseki", nil
		end
		return "Tsuiseki", if jotai == "Modori" then "Oufuku" else "Oihajime"
	end
	if jotai == "Tsuiseki" then
		return "Modori", "Modorihajime"
	end
	if jotai == "Modori" then
		if tsuita then
			return nil, "Modotta"
		end
		return "Modori", nil
	end
	return nil, nil
end

-- 首領が迎え撃つか。chu は前の判断で迎え撃っていたか、shubiNaka は本陣の範囲の中の守備の下忍の数（範囲の中の敵軍の部隊の
-- 兵数の和に、範囲の中に出ている敵軍の下忍の個体のうち範囲の外の部隊の個体を足した数）、memberNaka は範囲の中の倒れていない
-- 出撃メンバーの数。守備の下忍がいなくなって出撃メンバーが範囲の中にいるときに始め、範囲の中に出撃メンバーがいる間は続ける
-- （補充で守備が戻っても戻らない）
function HonjinBunri.geigekiOf(chu: boolean, shubiNaka: number, memberNaka: number): boolean
	if memberNaka <= 0 then
		return false
	end
	return chu or shubiNaka <= 0
end

return HonjinBunri
