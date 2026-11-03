--!strict
-- 骨の体の顔を少し上げる計算（本人の 2026-11-03「もうちょい顔上げて」。#143）。Roblox に依存しない部分だけを置く。
-- Ninja パックの待機は顔の向きが水平から約 30 度下で（カルマ 28 度、刃 31 度）、頭の大きい骨の体は普段のカメラから
-- 髪しか見えない。描くのは KaradaKaoController、値は Config.luau の Appearance 節の BoneKaoAge。

local Config = require("./Config")

local KaradaKao = {}

-- キャラクター characterId の顔を上げる角度（ラジアン）。上げないキャラクターは 0
function KaradaKao.kakudoOf(characterId: string): number
	local kakudo = Config.Appearance.BoneKaoAge.Kakudo[characterId]
	return if kakudo then math.rad(kakudo) else 0
end

-- 頭の骨の +Y の高さ成分 ueY（Animator が書いた後）から、今の体が立っている度合い（0〜1）。ダウン・吹き飛び・倒れた体は
-- 頭が横を向くので 0 になり、上げない
function KaradaKao.tachiOf(ueY: number): number
	local c = Config.Appearance.BoneKaoAge
	return math.clamp((ueY - c.Neru) / (c.Tatsu - c.Neru), 0, 1)
end

-- 上げる度合い omomi を目標 mokuhyo へ dt 秒の分だけ寄せる（一気に変えない）
function KaradaKao.yoseOf(omomi: number, mokuhyo: number, dt: number): number
	local haba = dt / Config.Appearance.BoneKaoAge.Byo
	return omomi + math.clamp(mokuhyo - omomi, -haba, haba)
end

return KaradaKao
