--!strict
-- 戦闘中に橋が落ちる（#666。段の効果 HashiOchi）時の、誰をどこへ移すかの計算。移すのと川の壁の作り直しは
-- ServerScriptService.Services.HashiService。値は Config.luau の HashiOchi 節。
--
-- - 川は、橋の所で分けた四角を 1 枚につないだ物（Kawa.tsunagu）で見る。橋の上は Kawa、味方の本陣の側の岸は Kochira、
--   反対の岸は Mukou（Kawa.doko。基準は味方の本陣の中心）
-- - 橋の上か手前の岸にいる味方軍は、橋向こうの陣へ移す。手前の岸を守る隊はそのまま（橋の上に出ていれば岸へ戻す）
-- - 橋の上か手前の岸にいる敵軍は、橋向こうの陣の奥（川の反対の側）へ移す

local Butai = require("./Butai")
local Gun = require("./Gun")
local Kawa = require("./Kawa")

local HashiOchi = {}

-- 橋の封鎖（#674）で陣へ移した人への知らせ。サーバーが、本人の Player にこの名前の Attribute で回数を書く
HashiOchi.SHIRASE_ATTRIBUTE = "HashiTomeShirase"
-- 橋が爆ぜる所を見せ場にする印（workspace。true。時刻の HashiOchiAt より先に書く）と、カメラを奪う人の印（本人の Player。奪う
-- 見せ場の、爆ぜる時刻。クライアントは自分の印が今の時刻と同じ時だけ奪う。#674）
HashiOchi.MISEBA_ATTRIBUTE = "HashiOchiMiseba"
HashiOchi.UBAU_ATTRIBUTE = "HashiOchiUbau"
-- 橋の口の向こう岸の縁の真ん中（橋の面の高さ）に置いた、向こう岸を向く CFrame（workspace。カメラと絵の置き場所の元）
HashiOchi.BASHO_ATTRIBUTE = "HashiOchiBasho"
-- 窓口の MisebaHashi で、見せ場だけをもう 1 度出す時の、爆ぜる時刻（workspace）
HashiOchi.MOU_ATTRIBUTE = "HashiOchiMou"

-- 移す先。Jin は橋向こうの陣、Oku は陣の奥、Kishi は守っている手前の拠点
export type Saki = "Jin" | "Oku" | "Kishi"

-- 移すかを見る 1 人（か 1 隊）。mamoru は手前の岸を守る隊か
export type Dare = { gun: Gun.Gun, doko: Kawa.Doko, mamoru: boolean? }

-- 拠点を結ぶ道 1 本（ten は kyotenA の中心から経由点を通って kyotenB の中心までの点）
export type Michi = { kyotenA: string, kyotenB: string, ten: { Butai.Point } }

-- 橋が落ちる時の移す先。その場に残すなら nil
function HashiOchi.sakiOf(dare: Dare): Saki?
	if dare.doko == "Mukou" then
		return nil
	end
	if dare.gun ~= "Mikatagun" then
		return "Oku"
	end
	if dare.mamoru then
		return if dare.doko == "Kawa" then "Kishi" else nil
	end
	return "Jin"
end

-- 川 kawa を渡る道だけの一覧と、その最初の道の、基準の点 kijun から見て川の向こうの端の拠点（橋向こうの陣）
function HashiOchi.wataruOf(
	kawa: { Kawa.Shikaku },
	kijun: Butai.Point,
	michiList: { Michi }
): ({ { kyotenA: string, kyotenB: string } }, string?)
	local list: { { kyotenA: string, kyotenB: string } } = {}
	local mukou: string? = nil
	for _, michi in michiList do
		local wataru = false
		for index = 2, #michi.ten do
			wataru = wataru or Kawa.kakaru(kawa, michi.ten[index - 1], michi.ten[index])
		end
		if not wataru then
			continue
		end
		table.insert(list, { kyotenA = michi.kyotenA, kyotenB = michi.kyotenB })
		if not mukou then
			local a, b = michi.ten[1], michi.ten[#michi.ten]
			if Kawa.doko(kawa, kijun, b.x, b.z) == "Mukou" then
				mukou = michi.kyotenB
			elseif Kawa.doko(kawa, kijun, a.x, a.z) == "Mukou" then
				mukou = michi.kyotenA
			end
		end
	end
	return list, mukou
end

-- 陣 jin（中心）の奥。川のいちばん近い所から陣の中心への向きへ、中心から kyori だけ先の点。川が無ければ中心
function HashiOchi.okuOf(jin: Butai.Point, kawa: { Kawa.Shikaku }, kyori: number): Butai.Point
	local best: Butai.Point? = nil
	local bestKyori = math.huge
	for _, shikaku in kawa do
		local ten = {
			x = math.clamp(jin.x, shikaku.x - shikaku.sizeX / 2, shikaku.x + shikaku.sizeX / 2),
			z = math.clamp(jin.z, shikaku.z - shikaku.sizeZ / 2, shikaku.z + shikaku.sizeZ / 2),
		}
		local aida = Butai.distance(jin, ten)
		if aida > 0 and aida < bestKyori then
			best, bestKyori = ten, aida
		end
	end
	if not best then
		return { x = jin.x, z = jin.z }
	end
	return {
		x = jin.x + (jin.x - best.x) / bestKyori * kyori,
		z = jin.z + (jin.z - best.z) / bestKyori * kyori,
	}
end

-- 点 naka の周りの、半径 hankei の輪に kazu 人を並べる時の index 番目の点（1 人なら真ん中）
function HashiOchi.waOf(naka: Butai.Point, index: number, kazu: number, hankei: number): Butai.Point
	if kazu <= 1 then
		return { x = naka.x, z = naka.z }
	end
	local kaku = (index - 1) / kazu * 2 * math.pi
	return { x = naka.x + math.cos(kaku) * hankei, z = naka.z + math.sin(kaku) * hankei }
end

-- 橋を塞ぐ所。(x, z) は橋の口の、向こう岸の縁の真ん中、haba は口の幅、(ux, uz) は縁に沿った向き、(nx, nz) は向こう岸への向き
export type Tome = { x: number, z: number, haba: number, ux: number, uz: number, nx: number, nz: number }

-- 橋の所で分けた川 kawa の、最初の空き（橋の口）の、基準の点 kijun から見て向こう岸の縁。空きが無ければ nil
function HashiOchi.tomeOf(kawa: { Kawa.Shikaku }, kijun: Butai.Point): Tome?
	for _, zentai in Kawa.tsunagu(kawa) do
		local yoko = zentai.sizeX >= zentai.sizeZ
		local kukan: { { number } } = {}
		for _, shikaku in kawa do
			if Kawa.naka({ zentai }, shikaku.x, shikaku.z) then
				local naka = if yoko then shikaku.x else shikaku.z
				local hankei = (if yoko then shikaku.sizeX else shikaku.sizeZ) / 2
				table.insert(kukan, { naka - hankei, naka + hankei })
			end
		end
		table.sort(kukan, function(a, b)
			return a[1] < b[1]
		end)
		for index = 2, #kukan do
			local hajime, owari = kukan[index - 1][2], kukan[index][1]
			if owari <= hajime then
				continue
			end
			local naka, haba = (hajime + owari) / 2, owari - hajime
			if yoko then
				local muki = if kijun.z > zentai.z then -1 else 1
				local fuchi = zentai.z + muki * zentai.sizeZ / 2
				return { x = naka, z = fuchi, haba = haba, ux = 1, uz = 0, nx = 0, nz = muki }
			end
			local muki = if kijun.x > zentai.x then -1 else 1
			return {
				x = zentai.x + muki * zentai.sizeX / 2,
				z = naka,
				haba = haba,
				ux = 0,
				uz = 1,
				nx = muki,
				nz = 0,
			}
		end
	end
	return nil
end

-- 点 (x, z) が、塞いだ縁から向こう岸へどれだけ入っているか（スタッド。負なら橋か手前の側）
function HashiOchi.okuyukiOf(tome: Tome, x: number, z: number): number
	return (x - tome.x) * tome.nx + (z - tome.z) * tome.nz
end

-- 点の並びをたどる長さ
function HashiOchi.nagasaOf(ten: { Butai.Point }): number
	local nagasa = 0
	for index = 2, #ten do
		nagasa += Butai.distance(ten[index - 1], ten[index])
	end
	return nagasa
end

return HashiOchi
