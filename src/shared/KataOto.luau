--!strict
-- 敵将の型の振りと当たりの音の選び方（#138 の PM判断 2026-11-04 07:34「カルマも攻撃に音を」）。Roblox の API は使わない。
-- 音の名前は Config.luau の Kata 節の型の Oto、鳴らすのは JoninKotaiService。Oto の無い型は今までどおり Swing だけ。
--
-- - 振りの音は判定の時刻ごとに鳴らす。Saigo があれば、最後の判定の時刻だけそれにする（無双の最後の吹き飛び）
-- - 判定の無い型（置く当たりだけの型。#696）は、Oto を書いた時だけ、予備動作の終わりに 1 回鳴らす。Oto も無ければ鳴らさない
-- - 当たりの音はプレイヤーに当たったときだけ（下忍への当たりは命中の音が別にある）。間隔は Config.luau の KataOto 節

local Config = require("./Config")

local KataOto = {}

-- 既定の振りの音（Oto の無い型。登録表の音量で鳴らす）
local SWING = { Sound = "Swing" }

export type Oto = {
	Sound: string,
	Volume: number?,
}

-- 型 def の振りの音。saigo は最後の判定の時刻か
function KataOto.furiOf(def: Config.KataDef, saigo: boolean): Oto
	local oto = def.Oto
	if not oto then
		return SWING
	end
	return if saigo and oto.Saigo then oto.Saigo else oto.Furi
end

-- 型 def の振りの音を鳴らす時刻（型を出し始めてからの秒）の並び。hantei は判定の時刻の並び、yobi は予備動作の終わり
function KataOto.furiTimesOf(def: Config.KataDef, hantei: { number }, yobi: number): { number }
	return if #hantei == 0 and def.Oto then { yobi } else hantei
end

-- 型 def の当たりの音。無ければ nil
function KataOto.atariOf(def: Config.KataDef?): Oto?
	local oto = if def then def.Oto else nil
	return if oto then oto.Atari else nil
end

return KataOto
