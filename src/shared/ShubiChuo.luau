--!strict
-- 拠点の守備の補充を拠点の中央から出す（#482。本人 2026-12-10「入口で敵拠点兵を倒したあと、拠点の外の背後から敵拠点兵が
-- 補充される。敵拠点の中央から湧くように全ステージ一律」）。Roblox の API は使わない。値は Config.luau の ShubiChuo 節、
-- 煙の秒と重ね方は Tojo 節（将の登場の煙 #336 と同じ）、出す処理と窓口は GeninKotaiService。
--
-- 対象（taishoKa）
-- - 分類 Shubi（HeitanHoju.bunruiOf。敵軍の、上忍が率いない拠点の守備の部隊）の個体だけ。ステージ・拠点では分けない
-- - 部隊が自分の拠点の範囲の中にいて、拠点の軍が部隊の軍と同じ間だけ。迎え撃ちで範囲の外へ出た間と、取られた後は今までどおり
--   （部隊の周りの、出撃メンバーの視界の外。#81・#76）
-- - 敵将の部隊（兵站の側。#181）・増援・味方軍・将を失った部隊は今までどおり
--
-- 位置
-- - 拠点の中央（目印の中心）から近い順の格子の点（kohoOf）を確かめ、最初の歩ける点（saishoOf）を拠点ごとに覚える。
--   歩ける点 = 真上から当てた地面の高さと拠点の目印の下の面（地面）の差が TakasaSa 以下で、その上に体の箱が空いている
--   （arukeruKa。建物の屋根・櫓の上・壁の中を選ばない）。SagasuHankei の中に無ければ、その拠点は今までの決まりのまま
-- - 個体はその点から Hankei の中の歩ける位置に出す。視界の中でもよい
--
-- 煙（susumiOf）
-- - 誰にも見られない位置（GeninKotai.canPop）は、今までどおり煙なしですぐ出す
-- - 見える位置は、先に煙を出して位置を予約し（Kemuri）、Tojo 節の Okure 秒たつまで待ち（Matsu）、その後の判断で予約した位置に
--   体を出す（Dasu。Tojo 節の Kasane なら同じ煙をもう 1 回重ねる）。Kigen 秒を過ぎた予約は捨てて煙から出し直す

local Config = require("./Config")
local HeitanHoju = require("./HeitanHoju")

export type Params = Config.ShubiChuoSection

export type Point = { x: number, z: number }

-- 煙の予約の進み。Kemuri は煙を出して予約する、Matsu は煙の後で待つ、Dasu は予約した位置に体を出す
export type Susumi = "Kemuri" | "Matsu" | "Dasu"

export type TaishoInput = {
	-- Config の ShubiChuo 節の Enabled
	enabled: boolean,
	bunrui: HeitanHoju.Bunrui,
	-- 拠点の今の軍が部隊の軍と同じか
	onajiGun: boolean,
	-- 部隊が自分の拠点の範囲の中にいるか
	naka: boolean,
}

local ShubiChuo = {}

local function paramsOf(params: Params?): Params
	return params or Config.ShubiChuo
end

-- 部隊の個体を拠点の中央から出すか（冒頭の対象）
function ShubiChuo.taishoKa(input: TaishoInput): boolean
	return input.enabled and input.bunrui == "Shubi" and input.onajiGun and input.naka
end

-- 中央 center から近い順の候補の点。SagasuKizami 間隔の格子の、SagasuHankei の円の中の点。最初は中央そのもの。
-- 同じ距離の点は格子の番号（x の側、次に z の側）の小さい順
function ShubiChuo.kohoOf(center: Point, params: Params?): { Point }
	local p = paramsOf(params)
	local kizami = math.max(p.SagasuKizami, 1)
	local n = math.max(math.floor(p.SagasuHankei / kizami), 0)
	local cells: { { i: number, j: number, d2: number } } = {}
	for i = -n, n do
		for j = -n, n do
			local d2 = i * i + j * j
			if d2 <= n * n then
				table.insert(cells, { i = i, j = j, d2 = d2 })
			end
		end
	end
	table.sort(cells, function(a, b)
		if a.d2 ~= b.d2 then
			return a.d2 < b.d2
		elseif a.i ~= b.i then
			return a.i < b.i
		end
		return a.j < b.j
	end)
	local result: { Point } = {}
	for _, cell in cells do
		table.insert(result, { x = center.x + cell.i * kizami, z = center.z + cell.j * kizami })
	end
	return result
end

-- 地面の高さ chimen（真上から当てた高さ。無ければ nil）が、拠点の目印の下の面 kijun から TakasaSa の内か
function ShubiChuo.takasaKa(chimen: number?, kijun: number, params: Params?): boolean
	return chimen ~= nil and math.abs(chimen - kijun) <= paramsOf(params).TakasaSa
end

-- 歩ける点か。地面の高さが takasaKa の内で、その上の体の箱が空いている（aiteru）
function ShubiChuo.arukeruKa(chimen: number?, kijun: number, aiteru: boolean, params: Params?): boolean
	return ShubiChuo.takasaKa(chimen, kijun, params) and aiteru
end

-- 候補 koho のうち、arukeru が true を返す最初の点。無ければ nil
function ShubiChuo.saishoOf(koho: { Point }, arukeru: (Point) -> boolean): Point?
	for _, point in koho do
		if arukeru(point) then
			return point
		end
	end
	return nil
end

-- 煙の予約の進み（冒頭）。yoyakuAt は煙を出して予約した時刻（無ければ nil）、now は今の時刻、okure は Tojo 節の Okure
function ShubiChuo.susumiOf(yoyakuAt: number?, now: number, okure: number, params: Params?): Susumi
	if yoyakuAt == nil or now - yoyakuAt > paramsOf(params).Kigen then
		return "Kemuri"
	elseif now - yoyakuAt < okure then
		return "Matsu"
	end
	return "Dasu"
end

-- 位置 point が、同じ判断で煙を出して予約した位置 yoyaku のどれからも KaradaHaba より離れているか（まだ体を出していない
-- 予約どうしは、出ている体の重なりの確かめ（#196）に入らないので、ここで避ける）
function ShubiChuo.hanareteKa(point: Point, yoyaku: { Point }, params: Params?): boolean
	local haba = paramsOf(params).KaradaHaba
	for _, other in yoyaku do
		local dx, dz = other.x - point.x, other.z - point.z
		if dx * dx + dz * dz < haba * haba then
			return false
		end
	end
	return true
end

-- 2 点の水平の距離
function ShubiChuo.kyoriOf(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

return ShubiChuo
