--!strict
-- カルマの鎖鎌の分銅の動き（#108 の PM判断 2026-11-02 23:00）。型の Kusari（Config.luau の KusariDef）と攻撃の速さで割った
-- タイムラインから、型を出し始めてからの秒 t の分銅の位置を返す。判定と命中はサーバーだけが決め、ここは見た目の計算だけ。
-- 描くのはクライアントの KusariController で、サーバーの JoninKotaiService は個体の Attribute（KATA・AT・BAI）を書く。
-- Roblox の API は使わない。
--
-- - Harai は予備動作の間の Tame 秒だけ頭の上の小さい輪で回して見せ、同じ回る向きのまま判定の時刻を真ん中に前の扇を右から左へ薙ぐ。
--   伸びきってから判定の時刻を迎え、振り切ったら回りながら手へ戻る。胸は回す間は右へ引き、薙ぐ間に左へ振る（#108 の PM判断 2026-11-03 10:00）
-- - Mawashi は予備動作の終わりの Tame 秒だけ頭の上の小さい輪で回して見せ、判定の始まりまでに Hankei へ広げ、判定の終わりまで
--   腰の高さの大きい輪で回す。腕（ude）は頭の上へ上げる
-- - Hankei は判定の Radius と同じ（Config.spec.luau が確かめる）
-- - 瞳術（Hitomi）は手を使わない。両腕を下ろして頭を伏せ、目の光を細く灯す。頭を上げて相手を見据えながら胸を起こして光を広げ、判定の
--   時刻に目が閃く（#108 の PM判断 2026-11-03 10:00）

local ActionState = require("./ActionState")
local Config = require("./Config")

export type Def = Config.KusariDef

-- 分銅の様子。hankei は体の中心からの水平の距離、kakudo は体の正面から右回りの角度（ラジアン）、takasa は体の中心からの高さ、
-- ude は右腕を上げる重み（0〜1）、nobasu は上げた腕を分銅の方へ伸ばす重み（0 は頭の上、1 は分銅へ水平に）、
-- hineri は胸を水平に回す角度（体の正面から右回り。ラジアン）、mae は胸を前へ傾ける角度（ラジアン）
export type Jotai = {
	hankei: number,
	kakudo: number,
	takasa: number,
	ude: number,
	nobasu: number,
	hineri: number,
	mae: number,
}

-- 瞳術の様子。kubi は頭を伏せる角度（ラジアン）、miru は頭を相手へ向ける重み（0〜1）、mune は胸を起こす角度（ラジアン）、
-- ude は両腕を下ろす重み（0〜1）、me は目の光の大きさの倍率、hikari は光の強さ（0〜1）、hirameki は判定の時刻の閃き（0〜1）
export type HitomiJotai = {
	kubi: number,
	miru: number,
	mune: number,
	ude: number,
	me: number,
	hikari: number,
	hirameki: number,
}

local Kusari = {}

-- 個体の Attribute の名前。出している型 ID・型を出し始めたサーバーの時刻（最後に書き、型を終えたら消す）・攻撃の速さ
Kusari.KATA = "KusariKata"
Kusari.AT = "KusariAt"
Kusari.BAI = "KusariBai"

-- 頭の上で小さく回す輪の半径と、体の中心からの高さ（スタッド）。判定が出ているときの分銅の高さ
local TAME_HANKEI = 2.5
local TAME_TAKASA = 3.5
local HANTEI_TAKASA = 0.5
-- 輪を広げる秒。腕を上げ下げする秒
local HIROGE_BYO = 0.15
local UDE_BYO = 0.2
-- 薙ぎの前に回す輪の、回し終わりの半径（速く回すほど鎖が伸びて見える）。胸を右へ引く角度・左へ振り切る角度・反らす角度・前へ
-- 倒す角度（ラジアン）。振り切った後に回り続ける角度（ラジアン）
local HARAI_TAME_HANKEI = 4
local HARAI_HIKI = math.rad(30)
local HARAI_FURI = math.rad(40)
local HARAI_SORI = math.rad(8)
local HARAI_MAE = math.rad(14)
local HARAI_AMARI = math.rad(150)
-- 瞳術。予備動作のうち頭を伏せている割合・伏せる角度・胸を起こす角度・腕を下ろす秒。目の光の大きさ（伏せている間と見据えた後）と
-- 伏せている間の強さ。閃きの立ち上がりと消える秒。判定の後に姿を戻し始めるまでの秒と、戻す秒
local HITOMI_FUSE = 0.4
local HITOMI_KUBI = math.rad(22)
local HITOMI_MUNE = math.rad(10)
local HITOMI_UDE_BYO = 0.25
local HITOMI_ME_HOSOI = 0.6
local HITOMI_ME_HIRAKI = 1.3
local HITOMI_HIKARI_HOSOI = 0.35
local HITOMI_HIRAMEKI_MAE = 0.06
local HITOMI_HIRAMEKI_ATO = 0.25
local HITOMI_TAMOTSU = 0.2
local HITOMI_MODORI = 0.5

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

local function lerp(from: number, to: number, p: number): number
	return from + (to - from) * p
end

-- 始めと終わりをなめらかにする
local function nameraka(p: number): number
	return p * p * (3 - 2 * p)
end

-- Harai の様子。at は判定の時刻
local function haraiOf(def: Def, at: number, t: number): Jotai?
	local nobi = def.Nobi or 0.1
	local harai = math.rad(def.Kakudo or 0) / 2
	local tame = def.Tame or 0
	local from, to = at - nobi, at + nobi
	local hajime = from - tame
	if t < hajime or t >= to + def.Modori then
		return nil
	end
	if t < from then
		-- 薙ぎの始めの角度へそのままつながるよう、小さくなっていく角度で回す
		local p = (t - hajime) / tame
		return {
			hankei = lerp(TAME_HANKEI, HARAI_TAME_HANKEI, p),
			kakudo = harai + 2 * math.pi * (def.Kaiten or 0) * (from - t),
			takasa = TAME_TAKASA,
			ude = clamp01((t - hajime) / UDE_BYO),
			nobasu = 0,
			hineri = HARAI_HIKI * nameraka(p),
			mae = -HARAI_SORI * nameraka(p),
		}
	end
	if t < to then
		local p = (t - from) / (to - from)
		-- 真ん中（判定の時刻）までに伸びきる
		local nobi2 = clamp01(p * 2)
		return {
			hankei = lerp(if tame > 0 then HARAI_TAME_HANKEI else 0, def.Hankei, nobi2),
			kakudo = harai - 2 * harai * p,
			takasa = if tame > 0 then lerp(TAME_TAKASA, HANTEI_TAKASA, nobi2) else HANTEI_TAKASA,
			ude = if tame > 0 then 1 else 0,
			nobasu = nobi2,
			hineri = lerp(HARAI_HIKI, -HARAI_FURI, p),
			mae = lerp(-HARAI_SORI, HARAI_MAE, p),
		}
	end
	local p = (t - to) / def.Modori
	return {
		hankei = def.Hankei * (1 - p),
		kakudo = -harai - HARAI_AMARI * (1 - (1 - p) ^ 2),
		takasa = HANTEI_TAKASA,
		ude = if tame > 0 then 1 - p else 0,
		nobasu = 1,
		hineri = -HARAI_FURI * (1 - p),
		mae = HARAI_MAE * (1 - p),
	}
end

-- Mawashi の様子。hajime は判定の出始め、owari は判定の終わり
local function mawashiOf(def: Def, hajime: number, owari: number, t: number): Jotai?
	local tame = def.Tame or 0
	local from = hajime - tame
	if t < from or t >= owari + def.Modori then
		return nil
	end
	local kakudo = 2 * math.pi * (def.Kaiten or 1) * (t - from)
	local ude = math.min(clamp01((t - from) / UDE_BYO), clamp01((owari + def.Modori - t) / UDE_BYO))
	if t >= owari then
		local p = (t - owari) / def.Modori
		return {
			hankei = def.Hankei + (TAME_HANKEI - def.Hankei) * p,
			kakudo = kakudo,
			takasa = HANTEI_TAKASA + (TAME_TAKASA - HANTEI_TAKASA) * p,
			ude = ude,
			nobasu = 0,
			hineri = 0,
			mae = 0,
		}
	end
	-- 判定の出始めの HIROGE_BYO 秒前から広げる
	local p = clamp01((t - (hajime - HIROGE_BYO)) / HIROGE_BYO)
	return {
		hankei = TAME_HANKEI + (def.Hankei - TAME_HANKEI) * p,
		kakudo = kakudo,
		takasa = TAME_TAKASA + (HANTEI_TAKASA - TAME_TAKASA) * p,
		ude = ude,
		nobasu = 0,
		hineri = 0,
		mae = 0,
	}
end

-- 型を出し始めてからの秒 t の分銅の様子。手に持っているときは nil。timeline は攻撃の速さで割った型のタイムライン
function Kusari.jotaiOf(def: Def, timeline: ActionState.Timeline, t: number): Jotai?
	if def.Kind == "Harai" then
		local hit = (timeline.Hits or {})[1]
		local delay = if hit then hit.Delay or 0 else 0
		return haraiOf(def, timeline.Startup + delay, t)
	end
	return mawashiOf(def, timeline.Startup, timeline.Startup + timeline.Active, t)
end

-- 瞳術の型を出し始めてからの秒 t の様子。姿を戻し終えたら nil。timeline は攻撃の速さで割った型のタイムライン
function Kusari.hitomiOf(timeline: ActionState.Timeline, t: number): HitomiJotai?
	local at = timeline.Startup
	local fuse = at * HITOMI_FUSE
	if t < 0 or t >= at + HITOMI_TAMOTSU + HITOMI_MODORI then
		return nil
	end
	if t < fuse then
		return {
			kubi = HITOMI_KUBI * nameraka(t / fuse),
			miru = 0,
			mune = 0,
			ude = clamp01(t / HITOMI_UDE_BYO),
			me = HITOMI_ME_HOSOI,
			hikari = HITOMI_HIKARI_HOSOI,
			hirameki = 0,
		}
	end
	if t < at then
		local p = nameraka((t - fuse) / (at - fuse))
		return {
			kubi = HITOMI_KUBI * (1 - p),
			miru = p,
			mune = HITOMI_MUNE * p,
			ude = clamp01(t / HITOMI_UDE_BYO),
			me = lerp(HITOMI_ME_HOSOI, HITOMI_ME_HIRAKI, p),
			hikari = lerp(HITOMI_HIKARI_HOSOI, 1, p),
			hirameki = clamp01((t - (at - HITOMI_HIRAMEKI_MAE)) / HITOMI_HIRAMEKI_MAE),
		}
	end
	local modori = nameraka(1 - clamp01((t - (at + HITOMI_TAMOTSU)) / HITOMI_MODORI))
	return {
		kubi = 0,
		miru = modori,
		mune = HITOMI_MUNE * modori,
		ude = modori,
		me = HITOMI_ME_HIRAKI * modori,
		hikari = modori,
		hirameki = 1 - clamp01((t - at) / HITOMI_HIRAMEKI_ATO),
	}
end

return Kusari
