--!strict
-- 強さの組ごとの、型の抽選の重みの倍率（#331 の本人の依頼 2026-12-05「素早くして」。倍率は Config.luau の Stats 節の
-- KataOmomi）。Roblox の API は使わない。
--
-- 過去のステージに出た人物の型は確定なので（AGENTS.md「キャラの型とモーション」）、型の表そのものは写さず・書き換えず、
-- 抽選（Kata.choose）へ渡す並びの重みだけを、その場で掛ける。組は人物でなく部隊に書く（Haichi.luau の部隊の tsuyosa）ので、
-- 同じ人物でも、出方で選び方を変えられる（伊賀2 の狐白は 1 倍のまま、伊賀3 の強敵の狐白だけ変わり身を多く選ぶ）。
-- 人物 ID・ステージ ID では分けない。
--
-- 項目
-- - Kawashi: 横へ抜ける動きを持つ型（型の Kawashi。狐白の変わり身）の重みに掛ける
-- 続きだけで出す型（Weight 0）は 0 のまま。予兆・判定・間合い・待ちは変えない

local Config = require("./Config")
local Kata = require("./Kata")

local KataOmomi = {}

-- 強さの組 tsuyosa の倍率の表。組が無い（nil）・表に無い組は nil（1 倍）
function KataOmomi.hyoOf(tsuyosa: string?, hyo: { [string]: { [string]: number } }?): { [string]: number }?
	return if tsuyosa then (hyo or Config.Stats.KataOmomi)[tsuyosa] else nil
end

-- 型 def の重みに掛ける倍率（組の表 kumi から）
function KataOmomi.baiOf(def: Kata.Def, kumi: { [string]: number }?): number
	if kumi and def.Kawashi ~= nil then
		return kumi.Kawashi or 1
	end
	return 1
end

-- 抽選へ渡す型の並び entries に、強さの組 tsuyosa の重みの倍率を掛けた並びを返す。倍率の掛かる型だけ、重みを掛けた写しに
-- 替える（元の型の表は書き換えない）。組が無い・表に無い組・掛かる型が無いなら、渡した並びをそのまま返す
function KataOmomi.kakeru(
	entries: { Kata.Entry },
	tsuyosa: string?,
	hyo: { [string]: { [string]: number } }?
): { Kata.Entry }
	local kumi = KataOmomi.hyoOf(tsuyosa, hyo)
	if not kumi then
		return entries
	end
	local result: { Kata.Entry }? = nil
	for index, entry in entries do
		local bai = KataOmomi.baiOf(entry.def, kumi)
		if bai ~= 1 and entry.def.Weight > 0 then
			if not result then
				result = table.clone(entries)
			end
			local def = table.clone(entry.def)
			def.Weight = entry.def.Weight * bai
			result[index] = { id = entry.id, def = def, shuryo = entry.shuryo }
		end
	end
	return result or entries
end

return KataOmomi
