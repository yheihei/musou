--!strict
-- カルマの鎖鎌の分銅の動き（#108 の PM判断 2026-11-02 23:00）。型の Kusari（Config.luau の KusariDef）と攻撃の速さで割った
-- タイムラインから、型を出し始めてからの秒 t の分銅の位置を返す。判定と命中はサーバーだけが決め、ここは見た目の計算だけ。
-- 描くのはクライアントの KusariController で、サーバーの JoninKotaiService は個体の Attribute（KATA・AT・BAI）を書く。
-- Roblox の API は使わない。
--
-- - Harai は判定の時刻を真ん中に、前の扇を左から右へ薙ぐ。伸びきってから判定の時刻を迎え、振り切ったら手へ戻る
-- - Mawashi は予備動作の終わりの Tame 秒だけ頭の上の小さい輪で回して見せ、判定の始まりまでに Hankei へ広げ、判定の終わりまで
--   腰の高さの大きい輪で回す。腕（ude）は頭の上へ上げる
-- - Hankei は判定の Radius と同じ（Config.spec.luau が確かめる）

local ActionState = require("./ActionState")
local Config = require("./Config")

export type Def = Config.KusariDef

-- 分銅の様子。hankei は体の中心からの水平の距離、kakudo は体の正面から右回りの角度（ラジアン）、takasa は体の中心からの高さ、
-- ude は右腕を上げる重み（0〜1）
export type Jotai = {
	hankei: number,
	kakudo: number,
	takasa: number,
	ude: number,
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

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

-- Harai の様子。at は判定の時刻
local function haraiOf(def: Def, at: number, t: number): Jotai?
	local nobi = def.Nobi or 0.1
	local harai = math.rad(def.Kakudo or 0) / 2
	local from, to = at - nobi, at + nobi
	if t < from or t >= to + def.Modori then
		return nil
	end
	if t < to then
		local p = (t - from) / (to - from)
		-- 真ん中（判定の時刻）までに伸びきる
		return {
			hankei = def.Hankei * clamp01(p * 2),
			kakudo = -harai + 2 * harai * p,
			takasa = HANTEI_TAKASA,
			ude = 0,
		}
	end
	return {
		hankei = def.Hankei * (1 - (t - to) / def.Modori),
		kakudo = harai,
		takasa = HANTEI_TAKASA,
		ude = 0,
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
		}
	end
	-- 判定の出始めの HIROGE_BYO 秒前から広げる
	local p = clamp01((t - (hajime - HIROGE_BYO)) / HIROGE_BYO)
	return {
		hankei = TAME_HANKEI + (def.Hankei - TAME_HANKEI) * p,
		kakudo = kakudo,
		takasa = TAME_TAKASA + (HANTEI_TAKASA - TAME_TAKASA) * p,
		ude = ude,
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

return Kusari
