--!strict
-- 地上で通常の当たり（のけぞりの攻撃）を受けた NPC の個体の押し戻し（#99 の PM判断 2026-10-23「被弾の押し戻しを、
-- 敵味方共通の戦闘の手触りとして採用する」）。動かすのは Combat/Hanno で、ここは押し戻すかどうか・向き・壁での打ち切り・
-- 経過時間ごとの進み方だけを決める。距離と秒数は Config.luau の EnemyReaction 節（下忍は FlinchPush、上忍と首領は
-- JoninFlinchPush、秒数は FlinchPushTime）。位置は vector で受け取り、Roblox の API は使わない。
--
-- - 押し戻すのは、地上（反応の最中でないか、のけぞりの最中）でのけぞりの攻撃を受けて、倒れていないときだけ。
--   吹き飛び・打ち上げ・空中の浮かせ直しは今の軌道（Trajectory）のまま。倒れている・起き上がる間は押さない
-- - のけぞらない状態（秘計の鬼神化の上忍・首領）は押し戻さずに踏ん張る（当たったが耐えた見た目を出す）
-- - 押し戻すのは移動だけで、攻撃の中断（のけぞり）は別に決める（下忍は EnemyReaction 節の Flinch 秒のけぞり、
--   上忍と首領は Hirumi.luau の窓でのけぞるか踏ん張るかを決める。踏ん張るなら押し戻さない。#99 の PM判断 2026-10-30）
-- - 向きは攻撃元から受ける側への水平の向き。重なっていて決まらなければ、受ける側の背中の向き
-- - 壁（受ける側の衝突のグループで止まる面）の手前で、体の半径と隙間を残して打ち切る。打ち切るのは距離だけで、
--   ダメージは足さない
-- - 進み方は、初めに速く終わりに遅い（ease out）。押し戻しの間に次の当たりを受けたら、そこから押し直す

local Config = require("./Config")

-- 当たりを受けたときの決め方。Oshi は押し戻す、Funbari は押し戻さずに踏ん張る（耐えた見た目を出す）
export type Kimekata = "Oshi" | "Funbari"

-- 受ける側の反応の状態（Combat/Hanno の Kind）。反応の最中でなければ nil
export type HannoKind = "Flinch" | "Air" | "Down" | "GetUp"

local Oshimodoshi = {}

-- 壁の手前に、体の半径のほかに残す隙間（スタッド）
Oshimodoshi.GAP = 0.1

local ZERO = vector.create(0, 0, 0)

-- 向きの水平成分の単位ベクトル。長さが無ければ 0
local function flatUnit(direction: vector): vector
	local flat = vector.create(direction.x, 0, direction.z)
	if vector.magnitude(flat) < 1e-6 then
		return ZERO
	end
	return vector.normalize(flat)
end

-- 攻撃の反応 reaction を、反応の状態 kind の受ける側が受けたときの決め方。押し戻しも踏ん張りもしなければ nil。
-- alive は倒れていないか、noFlinch はのけぞらない状態（鬼神化）か
function Oshimodoshi.kimeru(reaction: Config.Reaction, kind: HannoKind?, alive: boolean, noFlinch: boolean): Kimekata?
	if reaction ~= "Flinch" or not alive then
		return nil
	end
	if kind ~= nil and kind ~= "Flinch" then
		-- 飛んでいる（浮かせ直しは軌道）・倒れている・起き上がる間は押さない
		return nil
	end
	return if noFlinch then "Funbari" else "Oshi"
end

-- 押し戻す水平の向き（単位ベクトル）。attacker は攻撃元、target は受ける側の位置、back は受ける側の背中の向き。
-- どちらでも決まらなければ 0
function Oshimodoshi.direction(attacker: vector, target: vector, back: vector): vector
	local away = flatUnit(target - attacker)
	if away ~= ZERO then
		return away
	end
	return flatUnit(back)
end

-- 押し戻してよい距離。distance は押し戻す距離、hitDistance は受ける側の中心から押し戻す向きの壁までの距離（無ければ nil）、
-- radius は受ける側の水平の半径。壁の手前に半径と GAP を残して打ち切る（0 より短くも、distance より長くもしない）
function Oshimodoshi.clamp(distance: number, hitDistance: number?, radius: number): number
	if distance <= 0 then
		return 0
	end
	if not hitDistance then
		return distance
	end
	return math.clamp(hitDistance - radius - Oshimodoshi.GAP, 0, distance)
end

-- 押し戻しを始めてから elapsed 秒で、distance のうち何スタッドまで動かしたか。duration 秒で distance に届く（ease out）
function Oshimodoshi.progress(distance: number, duration: number, elapsed: number): number
	if duration <= 0 then
		return distance
	end
	local t = math.clamp(elapsed / duration, 0, 1)
	return distance * (1 - (1 - t) * (1 - t))
end

return Oshimodoshi
