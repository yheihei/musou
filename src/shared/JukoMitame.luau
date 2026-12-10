--!strict
-- 銃の見た目の計算（#476）。狙っている間の銃口のきらめき・撃った瞬間の火・弾の筋の、時間に沿った大きさと濃さと位置。
-- 部品を作って動かすのはクライアントの Juko.luau（射線の帯の ShasenController と、孫市の型の描き手 KataEgaku/Magoichi が
-- 共通に使う）。値は Config.luau の Tobidogu 節の Juko。Roblox の API は使わない。
--
-- - きらめき: 撃つ時刻までの残りの秒 nokori から決める（狙い直しで帯を引き直しても瞬きが途切れない）。Kankaku 秒ごとに
--   瞬き、残り 1 秒からは倍の速さで瞬く（撃つのが近いと分かる）
-- - 火: 出てから Byo 秒。始めの 3 割で伸びきり、Byo の間に透けて消える
-- - 弾の筋: 出どころから kyori 先まで、hayasa で走る長さ nagasa の線。先が届いた後は、後ろの端が追いついて消える

local Config = require("./Config")

export type Params = Config.TobidoguJuko

local JukoMitame = {}

-- きらめきの瞬きを倍の速さにする、撃つ時刻までの残りの秒
JukoMitame.ISOGU = 1
-- きらめきのいちばん小さい時の大きさの割合
local KIRAMEKI_CHIISAI = 0.55
-- 火が伸びきるまでの、Byo に対する割合と、出た瞬間の長さの割合
local HI_NOBI = 0.3
local HI_HAJIME = 0.5

local function paramsOf(params: Params?): Params
	return params or Config.Tobidogu.Juko
end

-- 同じ斉射の出どころを 1 つにまとめる鍵（1 隊の斉射は同じ出どころから Hon 本の帯。火ときらめきは 1 つだけ出す）
function JukoMitame.motoKeyOf(x: number, z: number, utsuAt: number): string
	return string.format("%.1f,%.1f,%.2f", x, z, utsuAt)
end

-- 撃つ時刻まで nokori 秒の、きらめきの大きさの割合（KIRAMEKI_CHIISAI〜1）と透明度（Toumei〜1）。撃つ時刻を過ぎたら nil
function JukoMitame.kiramekiOf(nokori: number, params: Params?): (number?, number?)
	local def = paramsOf(params).Kirameki
	if nokori <= 0 then
		return nil, nil
	end
	local kankaku = math.max(if nokori <= JukoMitame.ISOGU then def.Kankaku / 2 else def.Kankaku, 0.01)
	local nami = 0.5 + 0.5 * math.cos((nokori / kankaku) * math.pi * 2)
	local ookisa = KIRAMEKI_CHIISAI + (1 - KIRAMEKI_CHIISAI) * nami
	local toumei = def.Toumei + (1 - def.Toumei) * (1 - nami) * 0.7
	return ookisa, toumei
end

-- 火が出てから t 秒の、長さの割合（HI_HAJIME〜1）と透明度（Toumei〜1）。byo を渡すとその秒で（省くと Hi の Byo）。
-- 出る前と消えた後は nil
function JukoMitame.hiOf(t: number, byo: number?, params: Params?): (number?, number?)
	local def = paramsOf(params).Hi
	local nagasa = byo or def.Byo
	if t < 0 or t >= nagasa or nagasa <= 0 then
		return nil, nil
	end
	local nobi = math.clamp(t / (nagasa * HI_NOBI), 0, 1)
	local wariai = HI_HAJIME + (1 - HI_HAJIME) * nobi
	return wariai, def.Toumei + (1 - def.Toumei) * (t / nagasa)
end

-- 弾の筋が出てから t 秒の、出どころからの先の端と後ろの端の距離（0〜kyori）。hayasa・nagasa を省くと Tama の値。
-- 後ろの端が kyori に着いたら（走り終えた）nil
function JukoMitame.tamaOf(
	kyori: number,
	t: number,
	hayasa: number?,
	nagasa: number?,
	params: Params?
): (number?, number?)
	local def = paramsOf(params).Tama
	local v = hayasa or def.Hayasa
	local l = nagasa or def.Nagasa
	if t < 0 or kyori <= 0 or v <= 0 then
		return nil, nil
	end
	local susumi = t * v
	local ushiro = math.clamp(susumi - l, 0, kyori)
	if ushiro >= kyori then
		return nil, nil
	end
	return math.min(susumi, kyori), ushiro
end

-- 弾の筋が走り終えるまでの秒
function JukoMitame.tamaByoOf(kyori: number, hayasa: number?, nagasa: number?, params: Params?): number
	local def = paramsOf(params).Tama
	local v = hayasa or def.Hayasa
	local l = nagasa or def.Nagasa
	if v <= 0 then
		return 0
	end
	return (math.max(kyori, 0) + l) / v
end

return JukoMitame
