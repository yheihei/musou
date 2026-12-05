--!strict
-- 門（#159 の PM判断 2026-11-20。伊賀2 の新しい配置）の計算。区画を東西に端から端まで仕切る壁と、口を塞ぐ扉の位置と大きさ、
-- 人が門のどちらの側にいるか、門の外に残った人を移す先を求める。位置は Haichi.luau の mon、数値は Config.luau の Mon 節、
-- 壁と扉を置いて開け閉めするのは MonService。
--
-- - 座標は区画の中心からのスタッド（X は東、Z は南が +）。Haichi.luau の mon・kyoten と同じ
-- - 門のある壁は、z の位置で区画を東西に端から端まで（kukakuSizeX）仕切り、x を中心に幅 haba の口を開ける
-- - 同じ z に門を並べると、1 枚の壁に口が並ぶ（#159 の伊賀3。搦手門・大手門・水門）。門ごとの壁は、隣の門との間を 2 つの口の
--   真ん中で分けて持つ（hashiOf）。合わせると区画を端から端まで仕切る 1 枚で、口ごとに扉が付く。門が 1 つの線は今までどおり
-- - 門の側は、壁を挟んで kyotenA の拠点がある側（A）と kyotenB の拠点がある側（B）。向き（mukiOf）は、門の線から見た
--   kyotenA の側の Z の向き（+1 は南、-1 は北）
-- - 門の線から B の側へ、扉の厚みの半分と余裕（GawaYoyu）より先にいなければ A の側とみなす（扉に埋まった人も A の側）
-- - 移す先は、口の中心から B の側へ UtsusuKyori。出撃の順番ごとに東西へ UtsusuKankaku ずつずらし（中心、東、西、東…）、
--   口の端から UtsusuFuchi より内側に収める

local Config = require("./Config")

local Mon = {}

-- 壁と扉を置くフォルダー（Workspace の下。MonService が置く）の名前と、門 id の扉の部品の名前。クライアントの描き手
-- （OkimonoEgakuController。衝車が打つたびに扉を揺らす。#312）も同じ名前で扉を探す
Mon.FOLDER = "Mon"

function Mon.tobiraNameOf(id: string): string
	return `{id}Tobira`
end

-- 門の位置（Haichi.MonIchi と同じ形のうち、計算に使う分）
export type Ichi = { id: string, x: number, z: number, haba: number, kyotenA: string, kyotenB: string }
-- 水平の四角（中心と、東西・南北の大きさ）
export type Shikaku = { x: number, z: number, sizeX: number, sizeZ: number }
export type Gawa = "A" | "B"

-- 門の線から見た kyotenA の側の Z の向き（+1 は南、-1 は北）。kyotenA の拠点の位置で決め、門の線の上か無ければ
-- kyotenB の拠点の反対の側、それも決まらなければ南
function Mon.mukiOf(mon: Ichi, kyoten: { [string]: { x: number, z: number } }): number
	local a = kyoten[mon.kyotenA]
	if a and a.z ~= mon.z then
		return if a.z > mon.z then 1 else -1
	end
	local b = kyoten[mon.kyotenB]
	if b and b.z ~= mon.z then
		return if b.z > mon.z then -1 else 1
	end
	return 1
end

-- 門 mon の壁が受け持つ東西の範囲（西の端と東の端の x）。ふつうは区画の端から端まで。narabi（同じ配置の門の並び）に
-- 同じ z の門があれば、その門との間は、2 つの口の向かい合う端の真ん中まで（同じ線の門の壁が重ならず、すき間も空かない）
function Mon.hashiOf(mon: Ichi, kukakuSizeX: number, narabi: { Ichi }?): (number, number)
	local nishi, higashi = -kukakuSizeX / 2, kukakuSizeX / 2
	for _, tonari in narabi or {} do
		if tonari.id ~= mon.id and tonari.z == mon.z then
			if tonari.x < mon.x then
				nishi = math.max(nishi, (tonari.x + tonari.haba / 2 + mon.x - mon.haba / 2) / 2)
			else
				higashi = math.min(higashi, (mon.x + mon.haba / 2 + tonari.x - tonari.haba / 2) / 2)
			end
		end
	end
	return nishi, higashi
end

-- 門 a と門 b が同じ線（同じ z）に並ぶか
function Mon.onajiSen(a: Ichi, b: Ichi): boolean
	return a.id ~= b.id and a.z == b.z
end

-- 門 mon の壁が、区画の西の端・東の端まで届くか（hashiOf の端が区画の端か）。同じ線に並ぶ門のうち、いちばん西の門だけが
-- 西の端に、いちばん東の門だけが東の端に届く。門が 1 つの線は両方 true
function Mon.hashiKa(mon: Ichi, kukakuSizeX: number, narabi: { Ichi }?): (boolean, boolean)
	local nishi, higashi = Mon.hashiOf(mon, kukakuSizeX, narabi)
	return nishi <= -kukakuSizeX / 2, higashi >= kukakuSizeX / 2
end

-- 門の線（同じ z に並ぶ門のまとまり。壁 1 枚）。mon は西（x が小さい方）から順
export type Sen = { z: number, mon: { Ichi } }

-- 門の並び narabi を、線（同じ z）ごとにまとめる。線は北（z が小さい方）から順。城の見た目（Iga2ShinShiro.luau・
-- Iga3Shiro.luau）が、壁の線の数で決まる物（外周の壁の切れ目・曲輪の地面の帯）を、門の数でなく線の数で数えるのに使う
function Mon.senOf(narabi: { Ichi }): { Sen }
	local sorted = table.clone(narabi)
	table.sort(sorted, function(a, b)
		if a.z ~= b.z then
			return a.z < b.z
		end
		if a.x ~= b.x then
			return a.x < b.x
		end
		return a.id < b.id
	end)
	local result: { Sen } = {}
	for _, mon in sorted do
		local saigo = result[#result]
		if saigo and saigo.z == mon.z then
			table.insert(saigo.mon, mon)
		else
			table.insert(result, { z = mon.z, mon = { mon } })
		end
	end
	return result
end

-- 口の左右（西・東）の壁。壁が受け持つ範囲の端（hashiOf。ふつうは区画の端）から口の端まで。口が端に届いて幅が残らない
-- 側は返さない。narabi は同じ配置の門の並び（省くと、同じ線のほかの門を見ない）
function Mon.kabeOf(mon: Ichi, kukakuSizeX: number, narabi: { Ichi }?): { Shikaku }
	local atsusa = Config.Mon.Atsusa
	local nishiHashi, higashiHashi = Mon.hashiOf(mon, kukakuSizeX, narabi)
	local nishi, higashi = mon.x - mon.haba / 2, mon.x + mon.haba / 2
	local result = {}
	if nishi > nishiHashi then
		table.insert(result, { x = (nishiHashi + nishi) / 2, z = mon.z, sizeX = nishi - nishiHashi, sizeZ = atsusa })
	end
	if higashi < higashiHashi then
		table.insert(
			result,
			{ x = (higashi + higashiHashi) / 2, z = mon.z, sizeX = higashiHashi - higashi, sizeZ = atsusa }
		)
	end
	return result
end

-- 口を塞ぐ扉
function Mon.tobiraOf(mon: Ichi): Shikaku
	return { x = mon.x, z = mon.z, sizeX = mon.haba, sizeZ = Config.Mon.Atsusa }
end

-- 木戸の飾り 1 つ。x・z は区画の中心からの位置、y は地面からの中心の高さ。shurui は Obi（赤い帯）・Tetsu（鉄の帯）・
-- Awase（合わせ目）
export type Kazari = {
	shurui: string,
	x: number,
	y: number,
	z: number,
	sizeX: number,
	sizeY: number,
	sizeZ: number,
}

-- ステージ stageId の閉じた扉を木戸の見た目にするか（Config.luau の Mon 節の Kido の Stage。#154）
function Mon.kidoKa(stageId: string?): boolean
	return stageId ~= nil and Config.Mon.Kido.Stage[stageId] == true
end

-- 門 mon の扉に重ねる木戸の飾り（#154）。扉の幅の中で、扉の両面から Deppari だけ出る。帯は幅いっぱい、合わせ目は中央の縦の線
function Mon.kidoKazariOf(mon: Ichi): { Kazari }
	local settei = Config.Mon
	local kido = settei.Kido
	local atsusa = settei.Atsusa + kido.Deppari * 2
	local result: { Kazari } = {
		{
			shurui = "Obi",
			x = mon.x,
			y = kido.ObiTakasa,
			z = mon.z,
			sizeX = mon.haba,
			sizeY = kido.ObiHaba,
			sizeZ = atsusa,
		},
	}
	for _, takasa in kido.TetsuTakasa do
		table.insert(result, {
			shurui = "Tetsu",
			x = mon.x,
			y = takasa,
			z = mon.z,
			sizeX = mon.haba,
			sizeY = kido.TetsuHaba,
			sizeZ = atsusa,
		})
	end
	table.insert(result, {
		shurui = "Awase",
		x = mon.x,
		y = settei.Takasa / 2,
		z = mon.z,
		sizeX = kido.AwaseHaba,
		sizeY = settei.Takasa,
		sizeZ = atsusa,
	})
	return result
end

-- 位置 z の人が門のどちらの側にいるか（muki は mukiOf の値）
function Mon.gawaOf(mon: Ichi, muki: number, z: number): Gawa
	local settei = Config.Mon
	return if (z - mon.z) * muki > -(settei.Atsusa / 2 + settei.GawaYoyu) then "A" else "B"
end

-- 門の外（A の側）に残った人を移す先。bango は出撃の順番（1 から）
function Mon.utsusuSakiOf(mon: Ichi, muki: number, bango: number): (number, number)
	local settei = Config.Mon
	local dan = math.floor(math.max(bango, 1) / 2)
	local zure = dan * settei.UtsusuKankaku * (if bango % 2 == 0 then 1 else -1)
	local haba = math.max(mon.haba / 2 - settei.UtsusuFuchi, 0)
	return mon.x + math.clamp(zure, -haba, haba), mon.z - muki * settei.UtsusuKyori
end

return Mon
