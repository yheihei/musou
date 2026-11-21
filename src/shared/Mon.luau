--!strict
-- 門（#159 の PM判断 2026-11-20。伊賀2 の新しい配置）の計算。区画を東西に端から端まで仕切る壁と、口を塞ぐ扉の位置と大きさ、
-- 人が門のどちらの側にいるか、門の外に残った人を移す先を求める。位置は Haichi.luau の mon、数値は Config.luau の Mon 節、
-- 壁と扉を置いて開け閉めするのは MonService。
--
-- - 座標は区画の中心からのスタッド（X は東、Z は南が +）。Haichi.luau の mon・kyoten と同じ
-- - 門のある壁は、z の位置で区画を東西に端から端まで（kukakuSizeX）仕切り、x を中心に幅 haba の口を開ける
-- - 門の側は、壁を挟んで kyotenA の拠点がある側（A）と kyotenB の拠点がある側（B）。向き（mukiOf）は、門の線から見た
--   kyotenA の側の Z の向き（+1 は南、-1 は北）
-- - 門の線から B の側へ、扉の厚みの半分と余裕（GawaYoyu）より先にいなければ A の側とみなす（扉に埋まった人も A の側）
-- - 移す先は、口の中心から B の側へ UtsusuKyori。出撃の順番ごとに東西へ UtsusuKankaku ずつずらし（中心、東、西、東…）、
--   口の端から UtsusuFuchi より内側に収める

local Config = require("./Config")

local Mon = {}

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

-- 口の左右（西・東）の壁。区画の端から口の端まで。口が区画の端に届いて幅が残らない側は返さない
function Mon.kabeOf(mon: Ichi, kukakuSizeX: number): { Shikaku }
	local atsusa = Config.Mon.Atsusa
	local hashi = kukakuSizeX / 2
	local nishi, higashi = mon.x - mon.haba / 2, mon.x + mon.haba / 2
	local result = {}
	if nishi > -hashi then
		table.insert(result, { x = (-hashi + nishi) / 2, z = mon.z, sizeX = nishi + hashi, sizeZ = atsusa })
	end
	if higashi < hashi then
		table.insert(result, { x = (higashi + hashi) / 2, z = mon.z, sizeX = hashi - higashi, sizeZ = atsusa })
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
