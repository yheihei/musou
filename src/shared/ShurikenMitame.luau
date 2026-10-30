--!strict
-- 投げた手裏剣の見た目（#49 の PM判断 2026-10-30「手裏剣が飛んだと分かる見た目」）。判定に見た目 Shuriken（Config.luau の
-- 判定の Mitame。手裏剣セットの3段目・5段目・C5・C6 の直線）がある直線（HitShape の Line）に沿って飛ぶ1枚の、大きさと、
-- 投げてからの秒ごとの位置と回転を持つ。
-- 描くのはサーバーの Combat/Vfx（武器の手裏剣のモデルを写す）。Roblox の API は使わない。
--
-- - 判定と同じ原点から同じ向きへ、判定の速さで直線の端まで飛び、端に着いたら消える。直線の当たりは前への距離を速さで割った
--   秒だけ遅れて届く（HitShape.query の delay）ので、手裏剣がその敵の位置を通る時刻に当たる。判定の時刻・長さ・速さは変えない
-- - 当たっても止まらない（直線の判定は貫いて、直線に入った敵すべてに当たる）。壁でも止まらない（プレイヤーの攻撃の判定は
--   壁と落石の岩を見ないので、見た目も判定と同じ長さを飛ぶ。壁で止まるのは上忍と首領の遠くへ届く型だけ。#91）
-- - 刃を水平に寝かせ、縦の軸の周りに回す

local ShurikenMitame = {}

-- 武器の手裏剣のモデル（assets/weapons/Shuriken.model.json。先端から先端まで 2 スタッド、厚み 0.14）に掛ける大きさの倍率。
-- 3 スタッドにして、手裏剣セットの手裏剣を投げる判定の太さ（どれも Width 3）とそろえる（厚みは 0.21 で、横からは細い線になる）
ShurikenMitame.OKISA = 1.5

-- 縦の軸の周りに回す速さ（度/秒）。4枚刃は 90 度ごとに同じ形なので、1コマに 45 度以上回ると止まって見えたり逆に回って
-- 見えたりする。60 fps で1コマ 18 度、30 fps でも 36 度にとどめる
ShurikenMitame.KAITEN = 1080

-- 直線の端まで飛び終える秒（長さ ÷ 速さ）。直線の端にいる敵に当たりが届く秒と同じ。速さが 0 以下なら 0
function ShurikenMitame.jikanOf(length: number, speed: number): number
	if speed <= 0 then
		return 0
	end
	return math.max(length, 0) / speed
end

-- 投げてから t 秒に、原点から前へ進んだ距離（スタッド）。0 から直線の長さまで
function ShurikenMitame.kyoriOf(length: number, speed: number, t: number): number
	return math.clamp(speed * t, 0, math.max(length, 0))
end

-- 投げてから t 秒に、縦の軸の周りに回った角度（ラジアン）
function ShurikenMitame.kaitenOf(t: number): number
	return math.rad(ShurikenMitame.KAITEN) * math.max(t, 0)
end

return ShurikenMitame
