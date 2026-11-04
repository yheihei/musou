--!strict
-- 無双の最終段の吹き飛びの計算（#108 の PM判断 2026-11-04 21:04、本人「無双乱舞食らった時、その場でダウンというよりはぶっ飛んで欲しい。
-- 下忍がプレイヤーのC4食らった時ぐらいぶっ飛んで」）。値は Config.luau の MusouFuttobi 節。Roblox の API は使わない。
--
-- - 判定の Futtobi の当たり（無双の最終段と、敵キャラの 3 段目とチャージの締め。22:45 の PM判断で広げた）だけが対象で、C4 やプレイヤーの通常攻撃、全部の攻撃の JoninScale は変えない
-- - 初速は吹き飛びの軌道（Trajectory.initialVelocity の Knockback）に、受ける側の倍率を掛けたもの。Knockback の差は残す
-- - NPC は今までの軌道（Combat/Hanno）で飛ぶ。プレイヤーの体はクライアントが物理の持ち主なので、クライアントが拘束の速さを
--   毎フレーム sokudoAt のとおりに書き（PushController）、壁と岩は物理で止まる（kabeSokudo は押し付けないために面へ向かう速さを消す）
-- - プレイヤーのダウンは飛び始めから数える。平地の滞空はダウンの秒の中に収まるので、起き上がりの時刻は今までと同じ。
--   長く飛んだら（段差の下へ落ちるなど）着地まで明けず、着地から ChakuchiDown 秒は寝ている（downOwariOf）

local Config = require("./Config")
local Trajectory = require("./Trajectory")

export type Params = Config.MusouFuttobiSection

-- 受ける側の種類。倍率を引くのに使う
export type Taisho = "Genin" | "Jonin" | "Shuryo" | "Player"

-- 平らな地面での飛びの見積もり。suihei は水平の距離、takasa は最高点の高さ（飛び始めから）、taiku は滞空の秒
export type Mitsumori = {
	suihei: number,
	takasa: number,
	taiku: number,
}

local MusouFuttobi = {}

-- クライアントが飛びの結果を書く、LocalPlayer の Attribute（確認用。PushController）
MusouFuttobi.LOG_ATTRIBUTE = "MusouFuttobiLog"
-- 飛んでいる間の Humanoid の扱い（Config.luau の MusouFuttobi 節の Jotai）
MusouFuttobi.JOTAI = { "Mama", "PlatformStand", "Physics" }
-- 受ける側の倍率の名前
MusouFuttobi.TAISHO = { "Genin", "Jonin", "Shuryo", "Player" } :: { Taisho }

-- 着地の前に、ダウンが明けないよう先へ延ばす秒
local NOBASU_YOYU = 0.1
-- 長さがこれより短い向きは、水平の向きが決まらないとみなす
local MUKI_MIN = 1e-3

-- 受ける側 taisho の倍率
function MusouFuttobi.bairitsuOf(taisho: Taisho, params: Params?): number
	return (params or Config.MusouFuttobi)[taisho]
end

-- 受ける側 taisho が、水平の向き muki（攻撃元から受ける側へ）に、技の Knockback が force の無双の最終段で飛ぶ初速。飛ばないなら nil
function MusouFuttobi.shosokuOf(muki: vector, force: number, taisho: Taisho, params: Params?): vector?
	return Trajectory.initialVelocity("Knockback", muki, force, false, MusouFuttobi.bairitsuOf(taisho, params))
end

-- 初速 velocity で、飛び始めと同じ高さの平らな地面に着地するまでの見積もり。gravity を省くと EnemyReaction 節の Gravity
function MusouFuttobi.mitsumoriOf(velocity: vector, gravity: number?): Mitsumori
	local g = gravity or Config.EnemyReaction.Gravity
	local vy = velocity.y
	local taiku = if g > 0 and vy > 0 then 2 * vy / g else 0
	local flat = vector.create(velocity.x, 0, velocity.z)
	return {
		suihei = vector.magnitude(flat) * taiku,
		takasa = if g > 0 and vy > 0 then vy * vy / (2 * g) else 0,
		taiku = taiku,
	}
end

-- 技の Knockback が force の吹き飛びを、倍率 scale で受けたときの見積もり（比べる用）
function MusouFuttobi.mitsumoriOfForce(force: number, scale: number?): Mitsumori
	local velocity = Trajectory.initialVelocity("Knockback", vector.create(1, 0, 0), force, false, scale or 1)
	return MusouFuttobi.mitsumoriOf(velocity or vector.create(0, 0, 0))
end

-- 基準（プレイヤーの C4 を受けた下忍）の見積もり。C4 の最後の判定の Knockback を、倍率 1 で受ける
function MusouFuttobi.kijun(): Mitsumori
	local hits = Config.Bukishu.Shuriken.ChargeKogeki[4].Hits :: { Config.HitDef }
	return MusouFuttobi.mitsumoriOfForce(hits[#hits].Knockback, 1)
end

-- 初速 velocity で飛び始めてから t 秒後に拘束へ書く速さ。水平はそのまま、上下は重力で減る
function MusouFuttobi.sokudoAt(velocity: vector, gravity: number, t: number): vector
	return vector.create(velocity.x, velocity.y - gravity * math.max(t, 0), velocity.z)
end

-- 向き normal（水平の成分だけ使う）の壁に当たったときの速さ。面へ向かう水平の速さを消す。上下はそのまま
function MusouFuttobi.kabeSokudo(velocity: vector, normal: vector): vector
	local flat = vector.create(normal.x, 0, normal.z)
	if vector.magnitude(flat) < MUKI_MIN then
		return velocity
	end
	local n = vector.normalize(flat)
	local into = velocity.x * n.x + velocity.z * n.z
	if into >= 0 then
		return velocity
	end
	return vector.create(velocity.x - n.x * into, velocity.y, velocity.z - n.z * into)
end

-- サーバーが見て着地したか。airborne は今空中か、sora はこれまでに空中を見たか、elapsed は飛び始めからの秒、taiku は平地の滞空の秒。
-- 複製が遅れて飛び始めは地上に見えるので、空中を見る前は平地の滞空に Okure 秒足すまで着地としない
function MusouFuttobi.chakuchiShitaka(
	airborne: boolean,
	sora: boolean,
	elapsed: number,
	taiku: number,
	params: Params?
): boolean
	if airborne then
		return false
	end
	return sora or elapsed >= taiku + (params or Config.MusouFuttobi).Okure
end

-- プレイヤーのダウンが明ける時刻。hajime はダウンを始めた時刻、nagasa は Action 節のダウンの秒、now は今の時刻、
-- chakuchiAt は着地した時刻（まだなら nil）。今までのダウンの終わりより早くせず、始めから HoldMax 秒より遅くしない
function MusouFuttobi.downOwariOf(
	hajime: number,
	nagasa: number,
	now: number,
	chakuchiAt: number?,
	params: Params?
): number
	local p = params or Config.MusouFuttobi
	local made = if chakuchiAt then chakuchiAt + p.ChakuchiDown else now + NOBASU_YOYU
	return math.clamp(made, hajime + nagasa, hajime + math.max(nagasa, p.HoldMax))
end

return MusouFuttobi
