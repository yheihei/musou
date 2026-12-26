--!strict
-- 型の間、戦場を闇にする見た目の重みの計算（#299。岩爺の幻術 漆黒が本丸を闇にする）。型の始めからの秒から、闇の濃さ（0〜1）を返す。
-- 判定と当たりには関係しない。どの人物のどの型で闇にするかはステージの定義（Stages.luau の kataYami）、値は Config.luau の
-- Kata 節の YamiMitame、描くのはクライアントの YamiController（サーバーは型の Attribute を今までどおり書くだけ）。
-- Roblox の API は使わない。

local Config = require("./Config")

export type Def = Config.YamiMitameDef
-- 画面の色の効果だけの値（型の間の闇と、イベントシーンの闇。#660）
export type GamenDef = { Akarusa: number, Kontorasuto: number, Azayaka: number, HerasuBai: number }

local Yami = {}

local function nameraka(w: number): number
	local x = math.clamp(w, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 型の始めから t 秒の闇の濃さ。始めの Nobi 秒（溜めの間）で付き、締めの当たり（shime 秒）まで保ち、その後 Modori 秒で晴れる
function Yami.omoOf(def: Def, t: number, shime: number): number
	if t <= 0 or t >= shime + def.Modori then
		return 0
	end
	if t > shime then
		return nameraka(1 - (t - shime) / def.Modori)
	end
	return nameraka(t / def.Nobi)
end

-- 今の濃さ ima を、目標 mokuhyo へ dt 秒ぶん寄せる。YameModori 秒で 0 から 1 まで動く速さを超えない（型がやめられたときと
-- 離れたときに、急に変えない）
function Yami.susumu(def: Def, ima: number, mokuhyo: number, dt: number): number
	local kagiri = dt / def.YameModori
	return ima + math.clamp(mokuhyo - ima, -kagiri, kagiri)
end

-- 濃さ omo のときの、画面の色の効果の値（色の混ぜ具合・Brightness・Contrast・Saturation）。herasu は動きを減らす設定の端末か
-- （闇を HerasuBai 倍に弱める）
function Yami.gamenOf(def: GamenDef, omo: number, herasu: boolean): (number, number, number, number)
	local w = math.clamp(omo, 0, 1) * (if herasu then def.HerasuBai else 1)
	return w, def.Akarusa * w, def.Kontorasuto * w, def.Azayaka * w
end

-- 濃さ omo のときの、天守の塗りの透明度（0 で見えない 1、いちばん濃い時に Nuri）と、明かりの明るさ
function Yami.tenshuOf(def: Def, omo: number): (number, number)
	local w = math.clamp(omo, 0, 1)
	return 1 - (1 - def.Tenshu.Nuri) * w, def.Tenshu.Hikari * w
end

-- 濃さ omo のときの、天守の光の柱と、将へ注ぐ光の帯の透明度（#305。0 で見えない 1、いちばん濃い時にそれぞれの Tomei）
function Yami.hashiraOf(def: Def, omo: number): (number, number)
	local w = math.clamp(omo, 0, 1)
	return 1 - (1 - def.Tenshu.Hashira.Tomei) * w, 1 - (1 - def.Tenshu.Obi.Tomei) * w
end

return Yami
