--!strict
-- 自分の体の動きの時計（#633）。当たりの止め（AtariTome.luau）で、自分の画面の自分の体の動きを何秒遅らせるかを 1 か所で持つ。
-- 遅れは今の行動（キャラクターの Attribute の ActionStartedAt）ごとで、次の行動が始まったら 0 に戻る。
-- 止めを入れるのは TegotaeController、読むのは骨の表の動き（UgokiController）と公開したクリップ（MotionController → MotionPlayer）。
-- 判定・行動の時刻・技の絵（筆の軌跡）は遅らせない。骨の表の動きの止めは本人の画面だけ、公開したクリップの止めは、トラックの位置と
-- 速さを書き換えるので、ほかの人の画面にも届きうる（害は無いので分けない）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AtariTome = require(ReplicatedStorage.Shared.AtariTome)
local Tegotae = require(ReplicatedStorage.Shared.Tegotae)

local MitameDokei = {}

-- 止めている行動を始めた時刻と、その止め
local koudou: number? = nil
local state = AtariTome.new()

-- 時刻 hajime に始めた行動の動きを、今から byo 秒止める
function MitameDokei.tomeru(hajime: number, byo: number)
	local mae = koudou
	if mae == nil or not Tegotae.onajiKa(mae, hajime) then
		koudou = hajime
		state = AtariTome.new()
	end
	AtariTome.tomeru(state, os.clock(), byo)
end

-- 時刻 hajime に始めた行動の動きが、saki 秒後（省くと今）に元の動きから遅れている秒。止めていない行動は 0
function MitameDokei.zureOf(hajime: number, saki: number?): number
	local ima = koudou
	if ima == nil or not Tegotae.onajiKa(ima, hajime) then
		return 0
	end
	return AtariTome.zureOf(state, os.clock() + (saki or 0))
end

return MitameDokei
