--!strict
-- 分身の見た目（#293。コンガの突進）。型の Bunshin（Config.luau の BunshinDef）のある型を出している間、判定の出ている間（Active）
-- だけ、体の左右に半透明の体の写しを並べる。判定と命中はサーバーだけが決め、ここは見た目の計算だけ。
-- 描くのはクライアントの BunshinController で、サーバーの JoninKotaiService は個体の Attribute（KATA・KARA・MADE）を書く。
-- Roblox の API は使わない。
--
-- - 出る間は、型のタイムライン（攻撃の速さで割ったもの）の判定の始まりから終わりまで（aidaOf）。サーバーの時刻で比べる（deteiruOf）
-- - 写しは体の右・左・右…の順に、隣との間隔 Yoko ずつ離して並べる（yokoOf。2 体なら右と左に 1 体ずつ）
-- - 写しの部品は、元の部品が写しの透明度より薄ければそのまま、濃ければ写しの透明度にする（tomeiOf。見えない部品は見えないまま）

local Config = require("./Config")

export type Def = Config.BunshinDef

local Bunshin = {}

-- 個体の Attribute の名前。出している型 ID・分身の出始めるサーバーの時刻・消えるサーバーの時刻（最後に書き、型をやめたら消す）
Bunshin.KATA = "BunshinKata"
Bunshin.KARA = "BunshinKara"
Bunshin.MADE = "BunshinMade"

-- タイムライン timeline の型で分身の出る間。型を出し始めてからの秒で、判定の始まり（Startup）と終わり（Startup + Active）
function Bunshin.aidaOf(timeline: Config.ActionTimeline): (number, number)
	return timeline.Startup, timeline.Startup + math.max(timeline.Active, 0)
end

-- サーバーの時刻 now に、kara から made までの分身が出ているか。始まりは含み、終わりは含まない
function Bunshin.deteiruOf(kara: number, made: number, now: number): boolean
	return now >= kara and now < made
end

-- 写しごとの、体の右への横のずれ（スタッド。左は負）。右・左・右…の順に、隣との間隔 Yoko ずつ外へ並べる。数が 1 より小さければ空
function Bunshin.yokoOf(def: Def): { number }
	local list: { number } = {}
	for index = 1, math.floor(def.Kazu) do
		local retsu = math.ceil(index / 2)
		local muki = if index % 2 == 1 then 1 else -1
		table.insert(list, muki * retsu * def.Yoko)
	end
	return list
end

-- 写しが並ぶ幅（スタッド。左右の端の写しの中心から中心まで。体の中心は真ん中にあるとは限らない）
function Bunshin.habaOf(def: Def): number
	local hidari, migi = 0, 0
	for _, yoko in Bunshin.yokoOf(def) do
		hidari, migi = math.min(hidari, yoko), math.max(migi, yoko)
	end
	return migi - hidari
end

-- 元の透明度が moto の部品の、写しでの透明度。写しの透明度 Tomei より薄くしない（見えない部品は見えないまま）
function Bunshin.tomeiOf(def: Def, moto: number): number
	return math.clamp(math.max(moto, def.Tomei), 0, 1)
end

return Bunshin
