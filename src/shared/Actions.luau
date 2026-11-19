--!strict
-- クライアント → サーバーの Remotes.Action で送る行動の種類と引数の検証。
-- クライアントは入力を送るだけで、行動を出せるかはサーバーが決める。
--
-- | 行動 | 引数 |
-- |---|---|
-- | Attack・ChargeKogeki | 省いてよい。送ったときの移動の入力の水平の方向（vector）。段の始めの向きに使う（#99）。不正な値は読まない |
-- | Attack（2つ目の引数） | 省いてよい。押しっぱなしの送り直し（押し始めの後の2回目から）なら true（isSaisou。#56。捨てるかは isSaisouMushi。#137）。ほかの値は読まない |
-- | AttackHanasu | なし。押していた通常攻撃の入力を全部離したときに1回。押しっぱなしの送り直しだけで入った先行入力の通常攻撃を捨てる（#88） |
-- | Ougi | なし |
-- | Guard | 押したら true、離したら false |
-- | KinkyuKaihi | 水平の方向（vector、長さ0は不可、上下の成分は読まない） |
-- | Hikei | 秘計の枚の番号（正の整数。持ち込みの範囲かは秘計の処理で判定する） |

export type Action = "Attack" | "AttackHanasu" | "ChargeKogeki" | "Guard" | "KinkyuKaihi" | "Ougi" | "Hikei"

local Actions = {
	Attack = "Attack" :: Action,
	AttackHanasu = "AttackHanasu" :: Action,
	ChargeKogeki = "ChargeKogeki" :: Action,
	Guard = "Guard" :: Action,
	KinkyuKaihi = "KinkyuKaihi" :: Action,
	Ougi = "Ougi" :: Action,
	Hikei = "Hikei" :: Action,
}

-- 方向の水平の長さがこれ未満なら、長さ0とみなす
local MIN_DIRECTION = 1e-3

local function isFinite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

function Actions.isValid(value: unknown): boolean
	return value == Actions.Attack
		or value == Actions.AttackHanasu
		or value == Actions.ChargeKogeki
		or value == Actions.Guard
		or value == Actions.KinkyuKaihi
		or value == Actions.Ougi
		or value == Actions.Hikei
end

-- 緊急回避の方向として受け付けるか。有限の値で、水平の長さが0でない vector
function Actions.isDirection(value: unknown): boolean
	if type(value) ~= "vector" then
		return false
	end
	local direction = value :: vector
	if not (isFinite(direction.x) and isFinite(direction.y) and isFinite(direction.z)) then
		return false
	end
	return math.sqrt(direction.x * direction.x + direction.z * direction.z) >= MIN_DIRECTION
end

-- 秘計の枚の番号として受け付けるか。正の整数
function Actions.isSlot(value: unknown): boolean
	return type(value) == "number" and isFinite(value) and value >= 1 and value == math.floor(value)
end

-- 攻撃とチャージ攻撃に添えた方向。方向として受け付ける値なら上下の成分を捨てて長さ1にし、省いたか不正なら nil（今の向きのまま）
function Actions.kogekiDirection(value: unknown): vector?
	if not Actions.isDirection(value) then
		return nil
	end
	local direction = value :: vector
	return vector.normalize(vector.create(direction.x, 0, direction.z))
end

-- 押しっぱなしの通常攻撃の送り直しか。通常攻撃の2つ目の引数 mark が true のときだけ送り直しとみなし、印の無い送り
-- （押し始め・押し直し・印を送らないクライアント）とほかの行動は新しい入力として扱う（#56 の PM判断 2026-10-27 15:48）
function Actions.isSaisou(action: unknown, mark: unknown): boolean
	return action == Actions.Attack and mark == true
end

-- 押しっぱなしの通常攻撃の送り直しを捨て、先行入力を上書きしないか。buffered は今の先行入力、saisou は届いた入力が
-- 送り直しか（isSaisou）。
-- 先行入力が自分で入れた緊急回避のとき（#56 の PM判断 2026-10-27 15:48）と、先行入力が自分で入れたチャージ攻撃のとき
-- （#137 の PM判断 2026-10-30）の送り直しだけ true。押し直した通常攻撃（印の無い送り）と、ほかの先行入力（ガード・奥義・
-- 通常攻撃）は今までどおり1つの枠で後の入力が勝つ。新しい長い入力の列は作らない
function Actions.isSaisouMushi(buffered: string?, saisou: boolean): boolean
	if not saisou then
		return false
	end
	return buffered == Actions.KinkyuKaihi or buffered == Actions.ChargeKogeki
end

-- 行動と引数の組を受け付けるか。引数の無い行動は、余分な引数が来ても受け付ける（読まないだけ）。
-- 攻撃とチャージ攻撃の方向は省けて、不正でも行動は受け付ける（方向を読まないだけ。kogekiDirection）
function Actions.validate(action: unknown, argument: unknown): boolean
	if
		action == Actions.Attack
		or action == Actions.AttackHanasu
		or action == Actions.ChargeKogeki
		or action == Actions.Ougi
	then
		return true
	elseif action == Actions.Guard then
		return type(argument) == "boolean"
	elseif action == Actions.KinkyuKaihi then
		return Actions.isDirection(argument)
	elseif action == Actions.Hikei then
		return Actions.isSlot(argument)
	end
	return false
end

-- 方向の上下の成分を捨てて長さ1にする。isDirection で確かめた値に使う
function Actions.horizontal(direction: vector): vector
	return vector.normalize(vector.create(direction.x, 0, direction.z))
end

return Actions
