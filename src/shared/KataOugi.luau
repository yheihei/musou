--!strict
-- 将の奥義の共通の決まり（#693。甲賀3 の令・紫苑・餡音のために足した、型の表の省ける欄）。Roblox の API は使わない。
-- 動かすのはサーバーの JoninKotaiService。どの欄も、書かない型と将は今までどおりで、人物 ID・ステージ ID では分けない。
--
-- - 体力で出す（Config.luau の Kata 節の TairyokuWaza。出会いのキャラクター ID ごとの行）: 体力が上限の Wariai を切ったら、次の技として
--   行の Kata を 1 回の出撃に 1 度だけ出す（dasuKa）。出す番かは今の体力から毎回決め、「出す番」の印は持たない。割合を飛ばして
--   一気に倒れた将に、出す途中の様子が残らない
-- - 代償（型の欄 Daisho）: 判定の終わり（乱舞の無敵が解ける時）に、最大体力の Daisho の割合を失う。1 は残す（daishoNoAto）
-- - 順に出る予兆（判定の欄 YochoMae）: 判定ごとに、最初に当たる時刻の YochoMae 秒前から、最後に当たる時刻まで描く（yochoOf）
-- - 1 人に 1 回の当たり（判定の欄 HitoriIchido。#703）: 書いた判定どうしは、1 回の型で同じ相手に 1 回だけ当てる（hajimeteKa）
-- - 続けて置く当たり（型の欄 Oki の Kind が Ashimoto）の決まりは KataOki.luau

local Config = require("./Config")

export type Gyo = Config.TairyokuWazaDef

local KataOugi = {}

-- 体力 health（上限 maxHealth）の将が、行 gyo の型を今出す番か。割合を切っていて（ちょうどは切っていない）、この出撃でまだ
-- 出しておらず（dashita）、倒れていないとき
function KataOugi.dasuKa(gyo: Gyo, dashita: boolean, health: number, maxHealth: number): boolean
	return not dashita and health > 0 and health < maxHealth * gyo.Wariai
end

-- 最大体力 maxHealth の割合 wariai の代償を払った後の体力。1 は残し、もう 1 以下ならそのまま（代償だけで倒れない）
function KataOugi.daishoNoAto(health: number, maxHealth: number, wariai: number): number
	return math.min(health, math.max(health - maxHealth * wariai, 1))
end

-- 当たる時刻 times（型を出し始めてからの秒。Kata.hitTimesOf の 1 つ）の判定の予兆を、描き始める時刻と消す時刻。最初に当たる
-- 時刻の mae 秒前から（型の始めより前にはならない）、最後に当たる時刻まで。当たる時刻が無ければ nil
function KataOugi.yochoOf(times: { number }, mae: number): (number?, number?)
	local hajime, owari = times[1], times[1]
	if not hajime then
		return nil, nil
	end
	for _, at in times do
		hajime = math.min(hajime, at)
		owari = math.max(owari, at)
	end
	return math.max(hajime - mae, 0), owari
end

-- 1 人に 1 回の当たりが相手 aite の形に入った時、当ててよいか。sumi は 1 回の型ごとの、もう決めた相手の表で、初めてなら覚えて
-- true を返す
function KataOugi.hajimeteKa<K>(sumi: { [K]: boolean }, aite: K): boolean
	if sumi[aite] then
		return false
	end
	sumi[aite] = true
	return true
end

return KataOugi
