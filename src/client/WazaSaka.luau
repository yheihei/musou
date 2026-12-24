--!strict
-- 技で動く生き物と相棒（WazaIkimono・WazaAibou）の描き手が一緒に使う、坂の高さの読み方と、着いた所のしぶき

local ArashiDogu = require(script.Parent.ArashiDogu)
local WazaEgakuDogu = require(script.Parent.WazaEgakuDogu)

local WazaSaka = {}

-- 坂の高さを読む間隔（スタッド）
local SAKA_KIZAMI = 6
-- しぶきの数・大きさ・速さ
local SHIBUKI = 7
local SHIBUKI_OKISA = 0.9
local SHIBUKI_HAYASA = 13

-- 着く所 ichi（足もとと同じ高さで見た所）の、足もとに対する地面の高さ。坂で、絵が土に埋まったり浮いたりしないように足す
export type Saka = (ichi: Vector3, chikaku: number?) -> number
-- 前への離れ → その所の地面の高さ（Saka と同じ、足もとからの差）
export type Sakamichi = (zenpo: number) -> number
function WazaSaka.sakaOf(base: CFrame, takasa: number): Saka
	local ashimoto = base.Position.Y - takasa
	local jimen = ArashiDogu.jimenOf(ashimoto)
	return function(ichi: Vector3, chikaku: number?): number
		return jimen(ichi.X, ichi.Z, if chikaku then ashimoto + chikaku else nil) - ashimoto
	end
end

-- base から前へ hankei までの、道のりに沿った地面の高さ。始めに 1 回だけ、手前の高さをたどりながら読み、間は直線でつなぐ
function WazaSaka.sakamichiOf(base: CFrame, saka: Saka, hankei: number): Sakamichi
	local kazu = math.max(math.ceil(hankei / SAKA_KIZAMI), 1)
	local takasa: { number } = {}
	for index = 0, kazu do
		takasa[index + 1] = saka(base.Position + base.LookVector * (hankei * index / kazu), takasa[index] or 0)
	end
	return function(zenpo: number): number
		local x = math.clamp(zenpo / hankei, 0, 1) * kazu
		local ban = math.min(math.floor(x), kazu - 1)
		return takasa[ban + 1] + (takasa[ban + 2] - takasa[ban + 1]) * (x - ban)
	end
end

-- 着いた所 ichi から、色 iro ごとに散る粒
function WazaSaka.shibuki(ichi: Vector3, iro: { Color3 })
	local dogu = WazaEgakuDogu.dogu
	for _, color in iro do
		dogu.chirasu(ichi, dogu.KIRAMEKI, color, SHIBUKI, SHIBUKI_OKISA, SHIBUKI_HAYASA)
	end
end

return WazaSaka
