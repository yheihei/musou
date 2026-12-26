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

-- 点の並びをたどる長さ
function HashiOchi.nagasaOf(ten: { Butai.Point }): number
	local nagasa = 0
	for index = 2, #ten do
		nagasa += Butai.distance(ten[index - 1], ten[index])
	end
	return nagasa
end

return HashiOchi
