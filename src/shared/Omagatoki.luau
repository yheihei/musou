--!strict
-- 逢魔刻の夕闇の色の重みの計算（アトザの型。#108）。型の始めからの秒から、色の付き具合（0〜1）を返す。判定と当たりには関係しない。
-- 描くのはクライアントの OmagatokiController で、サーバーの JoninKotaiService は個体の Attribute（Kusari.KATA・AT・BAI。分銅の型と同じ）を書く。
-- Roblox の API は使わない。

local Config = require("./Config")

export type Def = Config.OmagatokiMitameDef

local Omagatoki = {}

local function nameraka(w: number): number
	local x = math.clamp(w, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 長さ owari 秒の型の始めから t 秒の色の重み。始めの Nobi 秒で付き、終わりの Modori 秒で戻る
function Omagatoki.omoOf(def: Def, t: number, owari: number): number
	if t <= 0 or t >= owari then
		return 0
	end
	return nameraka(if t >= owari - def.Modori then (owari - t) / def.Modori else t / def.Nobi)
end

-- 今の重み ima を、目標 mokuhyo へ dt 秒ぶん寄せる。yameModori 秒で 0 から 1 まで動く速さを超えない（型がやめられたときと離れたときに、急に変えない）
function Omagatoki.susumu(ima: number, mokuhyo: number, dt: number, yameModori: number): number
	local kagiri = dt / yameModori
	return ima + math.clamp(mokuhyo - ima, -kagiri, kagiri)
end

return Omagatoki
