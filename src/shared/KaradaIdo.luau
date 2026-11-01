--!strict
-- 骨の体（#139）の自分のキャラクターの、歩きの加速と止まり方を R15 の体にそろえる計算（クライアントの KaradaIdoController が使う）。
-- 骨の体は、モーションの移動の量を取り込み縮尺に合わせるために、体のモデルごと ScaleTo で縮めている（縮尺 1 の体にすると、
-- ダウンのモーションで腰が約 75 スタッド沈んだ）。Humanoid は歩きの加速と減速もモデルの縮尺に合わせて弱めるので、骨の体
-- （刃は縮尺 1/34）は加速と減速が毎秒約 24.5 スタッドで、全速（24）まで約 1 秒かかり、離してから約 11 スタッド、緊急回避の後は
-- 約 46 スタッド滑っていた（2026-10-30 の Studio。R15 の体は 1〜2 フレームで全速になり、離すと 2 フレームで止まる）。
-- そこで、物理を進める前に、水平の速さを Humanoid の目標の速さ（MoveDirection × WalkSpeed）へ、毎秒 Config.luau の
-- Appearance 節の BoneIdoKasoku スタッドまで寄せる。上下の速さは変えない。
-- 骨の体の下忍の個体（#142。物理の持ち主はサーバー）も同じく弱まるので、EnemyService が同じ寄せ方をする。下忍は Humanoid:MoveTo で
-- 歩き、MoveTo は MoveDirection を変えないので、目標の速さは歩く先から決める（mokuhyoOf）。
-- Roblox の API は使わない（Humanoid の状態は名前の文字列で受け取る）。

local KaradaIdo = {}

-- 寄せる Humanoid の状態（HumanoidStateType の名前）。地上と、跳んだ・落ちている間（R15 の体は空中でも向きを変えられる）。
-- 倒れた・座った・登る・泳ぐ・PlatformStanding などは Humanoid のまま
local TAISHO: { [string]: boolean } = {
	Running = true,
	RunningNoPhysics = true,
	Landed = true,
	Jumping = true,
	Freefall = true,
}

-- 寄せるか。stateName は Humanoid の今の状態の名前、health は体力、kosoku は HumanoidRootPart にサーバーの拘束
-- （Push。攻撃の前進・緊急回避・ジャンプ攻撃の落下）があるか。拘束の間はサーバーの動かし方のまま
function KaradaIdo.yoseruka(stateName: string, health: number, kosoku: boolean): boolean
	return health > 0 and not kosoku and TAISHO[stateName] == true
end

-- 水平の速さ (vx, vz) を目標の速さ (tx, tz) へ、差の長さ maxDelta まで寄せた速さ
function KaradaIdo.yose(vx: number, vz: number, tx: number, tz: number, maxDelta: number): (number, number)
	if maxDelta <= 0 then
		return vx, vz
	end
	local dx, dz = tx - vx, tz - vz
	local length = math.sqrt(dx * dx + dz * dz)
	if length <= maxDelta then
		return tx, tz
	end
	local k = maxDelta / length
	return vx + dx * k, vz + dz * k
end

-- (x, z) から歩く先 (gx, gz) へ歩く体の、目標の水平の速さ（骨の体の下忍の個体。EnemyService）。歩く先まで tochaku（スタッド）より
-- 遠ければ、歩く先の向きへ speed、tochaku 以内なら止まる（0）。R15 の体の Humanoid:MoveTo が歩く先の手前で止まるのにそろえる
function KaradaIdo.mokuhyoOf(
	x: number,
	z: number,
	gx: number,
	gz: number,
	speed: number,
	tochaku: number
): (number, number)
	local dx, dz = gx - x, gz - z
	local length = math.sqrt(dx * dx + dz * dz)
	if length <= tochaku or length < 1e-6 or speed <= 0 then
		return 0, 0
	end
	return dx / length * speed, dz / length * speed
end

return KaradaIdo
