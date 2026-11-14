--!strict
-- ゲームパッドで選んでいるボタンの枠（Ui の選択の枠。ボタンの外へ出る）を、スクロールする欄の窓に収める計算（#190 の
-- PM判断 2026-11-14 14:54「740x360 では青い選択枠が帯へ重ならないようにする」）。Roblox の API は使わない。
-- 選択の枠は欄の切り抜きを受けないので、窓の外へ出た分がすぐ上の帯（Selection.Panel.Josetsu）に重なる。
-- 座標は画面のピクセル（下が正）。使うのは SelectionController で、帯を出している間だけ

local SentakuWaku = {}

export type Input = {
	-- 選んでいるボタンの上端と下端
	top: number,
	bottom: number,
	-- 欄の窓の上端と下端
	madoTop: number,
	madoBottom: number,
	-- 枠がボタンの外へ出る幅
	soto: number,
}

-- 端数の座標で、収まっている枠を出ていると数えないための幅
local YURUSU = 0.5

-- 枠が窓の外へ出ている幅（上と下の大きい方。収まっていれば 0）
function SentakuWaku.hamidashi(input: Input): number
	local ue = input.madoTop - (input.top - input.soto)
	local shita = (input.bottom + input.soto) - input.madoBottom
	return math.max(ue, shita, 0)
end

-- 枠を見えなくするか（手で送って窓の外へ出た間）
function SentakuWaku.kakusu(input: Input): boolean
	return SentakuWaku.hamidashi(input) > YURUSU
end

-- 枠を窓に収めるために、欄の送り（CanvasPosition.Y）へ足す量。負は上へ戻す。上へ出ていれば上端に合わせ、下へ出ていれば
-- 下端に合わせる（窓より高いボタンは、上端を外へ出さない）。収まっていれば 0
function SentakuWaku.yose(input: Input): number
	local ue = (input.top - input.soto) - input.madoTop
	local shita = (input.bottom + input.soto) - input.madoBottom
	if ue < -YURUSU then
		return ue
	elseif shita > YURUSU then
		return math.min(shita, math.max(ue, 0))
	end
	return 0
end

-- 寄せた後の欄の送り。ima は今の送り、saidai は送れる上限（中身の高さ − 窓の高さ。負なら 0）
function SentakuWaku.okuri(ima: number, yose: number, saidai: number): number
	return math.clamp(ima + yose, 0, math.max(saidai, 0))
end

return SentakuWaku
