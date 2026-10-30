--!strict
-- 命中の火花（#49 の PM判断 2026-10-30 15:45 の4「当たりは既存の確定命中から短い火花等で読み分ける」）。
-- サーバーの CombatService が当てたと決めた当たりにだけ、当たった体の攻撃元の側に出す（空振りには出さない）。
-- ここは出す位置と、まとめて当てたときの数の上限だけを決める。描くのは Combat/Vfx.hibana。Roblox の API は使わない
--
-- - 1人の攻撃につき、Config.luau の Hibana 節の Interval 秒の窓の中で Max 回まで出す。窓は窓の外で最初に出した時刻から数え、
--   Interval 秒を過ぎたら数え直す（八方へ3回撒く C5 などで、当たった数だけ部品を出して複製を増やさない）
-- - 位置は、当たった体の中心から、攻撃元の側（水平）へ deru だけ出した所。攻撃元が真上か同じ位置なら体の中心で、向きは無い

local Hibana = {}

-- 1人の攻撃の数え方。hajime は今の窓を始めた時刻、kazu はその窓で出した数
export type State = {
	hajime: number,
	kazu: number,
}

function Hibana.new(): State
	return { hajime = -math.huge, kazu = 0 }
end

-- 時刻 now に火花を出してよいか。出してよければ数えて true を返す。interval 秒の窓の中で max 回まで
function Hibana.yurusu(state: State, now: number, max: number, interval: number): boolean
	if now - state.hajime >= interval then
		state.hajime = now
		state.kazu = 0
	end
	if state.kazu >= max then
		return false
	end
	state.kazu += 1
	return true
end

-- 当たった体の中心 center と攻撃元 moto から、火花を出す位置と、攻撃元の側の水平の向き（単位ベクトル）を返す。
-- 攻撃元が真上か同じ位置なら、体の中心と nil
function Hibana.ichiOf(center: vector, moto: vector, deru: number): (vector, vector?)
	local flat = vector.create(moto.x - center.x, 0, moto.z - center.z)
	if vector.magnitude(flat) < 1e-6 then
		return center, nil
	end
	local toward = vector.normalize(flat)
	return center + toward * deru, toward
end

return Hibana
