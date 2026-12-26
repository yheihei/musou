--!strict
-- 部隊の下忍の個体の並び方（#356。部隊の省ける欄。ButaiService.setNarabi で付け、個体を出す GeninKotaiService が読む）。
-- Roblox の API は使わない。位置は水平の (x, z)。数値は欄を付ける側が Config.luau から渡す。
--
-- 決まり（どの部隊でも同じ。欄を付けた理由・ステージ・人物では分けない）
-- - 欄の無い部隊は、今までどおり部隊の位置の周り（GeninKotai 節の Spread の円）に出て、その中の自分の位置へ戻る
-- - 輪（shurui が Wa）: 中心にする相手（上忍か首領）の周りの、半径 hankei の円の上に、kazu 個の席を等しい角度で並べる。
--   その部隊の個体は、空いている席から先に出し、戦う相手がいない間は自分の席へ戻る（席より多い個体は今までどおり）
-- - 1 つの輪を何隊かで分ける（省ける欄 tobi と hajime。#665）: 輪の全部の席 kazu × tobi のうち、hajime 番目から tobi 席おきの
--   kazu 席だけを使う（tobi に隊の数、hajime に 0 から隊の数 - 1 を書けば、席が重ならない）。省くと輪の全部の席
-- - 席の向きは、1 番が北（z の -）で、時計回り（東 = x の + が次）。中心が動けば席も一緒に動く
-- - 中心にする相手がいない・倒れている間は、席を使わない（今までどおりの出方）

export type Point = { x: number, z: number }

-- 部隊の並び方の欄。jonin は中心にする相手のキャラクター ID、hankei は輪の半径（スタッド）、kazu は席の数
export type Narabi = {
	shurui: "Wa",
	jonin: string,
	hankei: number,
	kazu: number,
	tobi: number?,
	hajime: number?,
}

local KotaiNarabi = {}

-- 席の数（0 以上の整数にしたもの）
function KotaiNarabi.kazuOf(narabi: Narabi): number
	return math.max(math.floor(narabi.kazu), 0)
end

-- 席 seki（1 から kazu）の場所。中心 chushin から半径 hankei、1 番が北で時計回り。席が無ければ（番号が外・席の数 0）nil
function KotaiNarabi.tenOf(narabi: Narabi, chushin: Point, seki: number): Point?
	local kazu = KotaiNarabi.kazuOf(narabi)
	if seki < 1 or seki > kazu or seki % 1 ~= 0 then
		return nil
	end
	local tobi = math.max(math.floor(narabi.tobi or 1), 1)
	local kaku = ((seki - 1) * tobi + (narabi.hajime or 0)) / (kazu * tobi) * math.pi * 2
	local hankei = math.max(narabi.hankei, 0)
	return { x = chushin.x + math.sin(kaku) * hankei, z = chushin.z - math.cos(kaku) * hankei }
end

-- 席 seki の場所の、部隊の位置 moto からのずれ（個体の戻る位置は「部隊の位置 + 自分の位置のずれ」で持つ）。席が無ければ nil
function KotaiNarabi.zureOf(narabi: Narabi, chushin: Point, moto: Point, seki: number): Point?
	local ten = KotaiNarabi.tenOf(narabi, chushin, seki)
	if not ten then
		return nil
	end
	return { x = ten.x - moto.x, z = ten.z - moto.z }
end

-- 空いている席の番号（小さい順）。umatta は席の番号 → 埋まっているか
function KotaiNarabi.akiOf(narabi: Narabi, umatta: { [number]: boolean }): { number }
	local aki: { number } = {}
	for seki = 1, KotaiNarabi.kazuOf(narabi) do
		if not umatta[seki] then
			table.insert(aki, seki)
		end
	end
	return aki
end

-- この部隊の隣り合う席の中心の間（スタッド。弦の長さ）。席が 1 つ以下なら無限
function KotaiNarabi.aidaOf(narabi: Narabi): number
	local kazu = KotaiNarabi.kazuOf(narabi)
	if kazu < 2 then
		return math.huge
	end
	return 2 * math.max(narabi.hankei, 0) * math.sin(math.pi / kazu)
end

return KotaiNarabi
