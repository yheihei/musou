--!strict
-- 型の間に体を大きくする見た目の計算（アウンの巨人の一撃。#108）。型の Kyojin（Config.luau の KyojinDef）から、型を出し始めてからの秒の
-- 体の倍率を返す。判定と当たりは変わらない。描くのはクライアントの KyojinController で、サーバーの JoninKotaiService は個体の Attribute
-- （Kusari.KATA・AT・BAI。分銅の型と同じ）を書く。Roblox の API は使わない。

local Config = require("./Config")

export type Def = Config.KyojinDef

local Kyojin = {}

local function nameraka(w: number): number
	local x = math.clamp(w, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 長さ owari 秒の型の始めから t 秒の体の倍率。始めの Nobi 秒で大きくなり、終わりの Modori 秒で元へ戻る
function Kyojin.baiOf(def: Def, t: number, owari: number): number
	if t <= 0 or t >= owari then
		return 1
	end
	local w = if t >= owari - def.Modori then (owari - t) / def.Modori else t / def.Nobi
	return 1 + (def.Bai - 1) * nameraka(w)
end

-- 型が途中でやめられたとき、倍率 from から ato 秒後の倍率。modori 秒で元へ戻る
function Kyojin.yameBaiOf(from: number, ato: number, modori: number): number
	if ato >= modori then
		return 1
	end
	return 1 + (from - 1) * nameraka(1 - ato / modori)
end

return Kyojin
