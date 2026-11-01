--!strict
-- 攻撃を当てたときのカメラの揺れ（#141 の PM判断 2026-11-01 16:07「金鬼は重さ」）。Roblox の API は使わない。
-- サーバーの CombatService が当てたと決めた当たりで、当てた本人のカメラだけを揺らす（描くのは KameraYureController）。
-- 値は Config.luau の KameraYure 節。
--
-- - 表に無い武器種は揺らさない（刃の手触りを変えない）
-- - まとめて当てても揺れを重ねない。Aida 秒の間は、今より強い当たりだけが揺らし直す
-- - ずれは水平と縦だけで、カメラの向きは変えない（標準のカメラは毎フレーム位置を書き直すので、ずれは積もらない）

local Config = require("./Config")

local KameraYure = {}

-- 1人の揺れの覚え。at は最後に揺らした時刻、tsuyosa はその強さ
export type State = {
	at: number,
	tsuyosa: number,
}

function KameraYure.new(): State
	return { at = -math.huge, tsuyosa = 0 }
end

-- 武器種 bukishu の当たりの強さ（スタッド）。shime は締めの当たりか。揺らさないときは 0
function KameraYure.tsuyosaOf(bukishu: string, shime: boolean): number
	local def = Config.KameraYure.Bukishu[bukishu]
	if not def then
		return 0
	end
	return if shime then def.Shime else def.Tsujo
end

-- 時刻 now に強さ tsuyosa の当たりで揺らすか。揺らすなら覚えて true を返す
function KameraYure.yurusu(state: State, now: number, tsuyosa: number): boolean
	if tsuyosa <= 0 then
		return false
	end
	if now - state.at < Config.KameraYure.Aida and tsuyosa <= state.tsuyosa then
		return false
	end
	state.at = now
	state.tsuyosa = tsuyosa
	return true
end

-- 揺らし始めてから t 秒の、カメラの右と上へのずれ（スタッド）。始めは下へ沈み、Nagasa 秒で 0 になる
function KameraYure.zureOf(tsuyosa: number, t: number): (number, number)
	local params = Config.KameraYure
	if t < 0 or t >= params.Nagasa then
		return 0, 0
	end
	local nokori = 1 - t / params.Nagasa
	local haba = tsuyosa * nokori * nokori
	local kaku = t * params.Shindo * 2 * math.pi
	return haba * params.Yoko * math.sin(kaku), -haba * math.cos(kaku)
end

return KameraYure
