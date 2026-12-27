--!strict
-- 攻撃を当てたときのカメラの揺れ（#141 の PM判断 2026-11-01 16:07「金鬼は重さ」。締めと奥義の最後を全部の武器種へ広げたのは #633）。
-- Roblox の API は使わない。サーバーの CombatService が当てたと決めた当たり（Tegotae）で、当てた本人のカメラだけを揺らす
-- （描くのは KameraYureController）。値は Config.luau の KameraYure 節。
--
-- - 表に無い武器種は揺らさない。通常の当たりで揺れるのは斬馬刀だけ（重さの違いに残す）
-- - まとめて当てても揺れを重ねない。Aida 秒の間は、今より強い当たりだけが揺らし直す
-- - ずれは水平と縦だけで、カメラの向きは変えない（標準のカメラは毎フレーム位置を書き直すので、ずれは積もらない）
-- - 弱い当たり（Yowai）は縦だけの短い揺れにして、強い当たりと揺れの形を変える

local Config = require("./Config")

local KameraYure = {}

-- 1人の揺れの覚え。at は最後に揺らした時刻、tsuyosa はその強さ
export type State = {
	at: number,
	tsuyosa: number,
}

-- 揺れの形。Nagasa は揺れの秒、Yoko は横の幅の倍率
export type Katachi = {
	Nagasa: number,
	Yoko: number,
}

function KameraYure.new(): State
	return { at = -math.huge, tsuyosa = 0 }
end

-- 武器種 bukishu の、重さ omosa（Tegotae.Omosa）の判定 1 つで kazu 体に当てた揺れの強さ（スタッド）。揺らさないときは 0
function KameraYure.tsuyosaOf(bukishu: string, omosa: string, kazu: number): number
	local params = Config.KameraYure
	local def = params.Bukishu[bukishu]
	if not def then
		return 0
	end
	if omosa == "Karui" then
		return def.Tsujo
	end
	local kihon = if omosa == "Ougi" then def.Ougi elseif omosa == "Tame" then def.Tame else def.Shime
	local bai = if kazu >= params.Ninzu.Kazu then params.Ninzu.Bai else 1
	return math.min(kihon * bai, math.max(params.Jogen, kihon))
end

-- 強さ tsuyosa の当たりの揺れの形
function KameraYure.katachiOf(tsuyosa: number): Katachi
	local params = Config.KameraYure
	return if tsuyosa < params.Yowai.Made then params.Yowai else params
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

-- 揺らし始めてから t 秒の、カメラの右と上へのずれ（スタッド）。始めは下へ沈み、揺れの秒で 0 になる。katachi を省くと強い揺れの形
function KameraYure.zureOf(tsuyosa: number, t: number, katachi: Katachi?): (number, number)
	local params = Config.KameraYure
	local kata: Katachi = katachi or params
	if t < 0 or t >= kata.Nagasa then
		return 0, 0
	end
	local nokori = 1 - t / kata.Nagasa
	local haba = tsuyosa * nokori * nokori
	local kaku = t * params.Shindo * 2 * math.pi
	return haba * kata.Yoko * math.sin(kaku), -haba * math.cos(kaku)
end

return KameraYure
