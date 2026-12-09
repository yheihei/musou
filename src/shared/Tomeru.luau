--!strict
-- 番の間だけ守る将を持ち場に留める（#447。耐える段の条件の欄 tomeru。Dankai.tomeruOf）の、Roblox に依存しない決まり。
-- 体を動かすのは JoninKotaiService、留めて放すのは JoninService.setTomeru、窓口の距離は DankaiService の DumpDankai。
-- 人物・ステージでは分けない。
--
-- - 番の始め（#447 の PM判断 2026-12-09 13:09「dec 始め」）: 留め始めた時に将が持ち場から hankei より遠ければ、歩かせずに
--   持ち場へ移す（Utsusu）。歩いて戻すと 1 発目の狙撃に間に合わない。体が出ていなければデータの位置を移す
-- - 番の中（同じ「dec 番の中」）: 持ち場から hankei より遠くへ出たら（吹き飛び・押し・踏み込み）、型を選ばず相手を追わずに
--   持ち場へ歩いて戻る（Modoru）。戻り始めたら、追いかける範囲（hankei × Kata 節の TomeruOi）の中へ入るまで戻り続ける
--   （縁の上で戦うと戻るの間を行き来しない）。それ以外は持ち場の円の中で迎え撃つ（Tatakau。Kata.tomeruHaniOf）
-- - 踏み込み・横へかわす動き（FumikomiDosa）は、持ち場から hankei の中の点だけを通る（toreruKa）
-- - 留めている間に hankei の外へ出た時と戻った時を、窓口の記録に残す（koeOf。出た時の様子は JoninKotaiService が書く）
local Config = require("./Config")

local Tomeru = {}

export type Point = { x: number, z: number }
export type Params = { TomeruOi: number }

-- 留めている将の今の扱い。Utsusu は持ち場へ移す、Modoru は持ち場へ歩いて戻る、Tatakau は持ち場の円の中で迎え撃つ
export type Kime = "Utsusu" | "Modoru" | "Tatakau"

-- 持ち場 mochiba から位置 ichi までの水平の距離
function Tomeru.kyoriOf(mochiba: Point, ichi: Point): number
	local dx, dz = ichi.x - mochiba.x, ichi.z - mochiba.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 位置 (x, z) が持ち場 mochiba から半径 hankei の中か（踏み込み・横へかわす動きが通ってよい点）
function Tomeru.toreruKa(mochiba: Point, hankei: number, x: number, z: number): boolean
	return Tomeru.kyoriOf(mochiba, { x = x, z = z }) <= hankei
end

-- 持ち場へ歩いて戻り続けるか。前の判断で戻っていなければ（mae が false）、hankei より遠い時に戻り始める。戻っている間は、
-- 追いかける範囲（hankei × TomeruOi）の中へ入るまで戻り続ける
function Tomeru.modoruKa(mae: boolean, kyori: number, hankei: number, params: Params?): boolean
	local p = params or Config.Kata
	local oi = math.clamp(p.TomeruOi, 0, 1)
	if kyori > hankei then
		return true
	end
	return mae and kyori > hankei * oi
end

-- 留めている将の今の扱いと、次の判断へ持ち越す「戻っている」か。utsushiMachi は、留め始めてからまだ移すかを決めていないか
-- （番の始めの 1 回だけ true）。移すのは、その 1 回で持ち場から hankei より遠い時だけ
function Tomeru.kimeru(
	utsushiMachi: boolean,
	modoruMae: boolean,
	kyori: number,
	hankei: number,
	params: Params?
): (Kime, boolean)
	if utsushiMachi and kyori > hankei then
		return "Utsusu", false
	end
	local modoru = Tomeru.modoruKa(modoruMae, kyori, hankei, params)
	return if modoru then "Modoru" else "Tatakau", modoru
end

-- 留めている間に、持ち場から hankei の外へ出たか（Deta）・中へ戻ったか（Modotta）。変わらなければ nil。maeSoto は前の判断で
-- 外にいたか
function Tomeru.koeOf(maeSoto: boolean, kyori: number, hankei: number): ("Deta" | "Modotta")?
	local soto = kyori > hankei
	if soto and not maeSoto then
		return "Deta"
	elseif maeSoto and not soto then
		return "Modotta"
	end
	return nil
end

-- 窓口（DumpDankai の tomeru の kyori）に出す、将の今の位置から持ち場までの距離（小数 1 桁）。体が出ていない（karada が
-- false）・持ち場か位置が分からない時は nil（データの位置は体の位置ではないので出さない）
function Tomeru.dumpKyoriOf(mochiba: Point?, ichi: Point?, karada: boolean): number?
	if not karada or not mochiba or not ichi then
		return nil
	end
	return math.round(Tomeru.kyoriOf(mochiba, ichi) * 10) / 10
end

return Tomeru
