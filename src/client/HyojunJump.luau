--!strict
-- Roblox 標準のジャンプボタン（PlayerModule の TouchJump が作る PlayerGui.TouchGui.TouchControlFrame.JumpButton）の位置と大きさを、
-- 指定した間だけ替える。タブレットの戦闘の間、右下の詰めた操作ボタンのまとまりに入れる（TouchControlsController。#144 の
-- PM判断 2026-11-01 17:00）。
--
-- - 自前のジャンプボタンにしない。押している間のくり返し、跳べない間（JumpHeight が 0）に隠すこと、入力の扱いを PlayerModule の
--   ままにする（スクリプトの Humanoid.Jump は PlayerModule に毎フレーム書き戻される。docs/design.md の操作の節）
-- - 標準のボタンの位置と大きさを替える公式の設定は無いので、名前で探して書く。PlayerModule は画面の大きさが変わると書き直し、
--   ボタンを作り直すこともあるので、書かれたら替え直す。書かれた値は覚え、やめるときに戻す
-- - ボタンが見つからなければ何もしない（標準の場所に出たまま跳べる）。setOkiba(nil) の間は、前に替えていなければ1度も書かない
--   （スマホと PC の標準のボタンを触らない）
-- - 確かめるときは、ボタンの Position・Size・AbsolutePosition・AbsoluteSize を読む（タッチの端末でなければ TouchGui は無い）

local Players = game:GetService("Players")

local HyojunJump = {}

-- 替える先
local okiba: { position: UDim2, size: UDim2 }? = nil
local button: GuiObject? = nil
local connections: { RBXScriptConnection } = {}
-- 最後にこちらが書いた値（これと違う値は PlayerModule が書いた）と、戻す値（替えていなければ nil）
local kaitaPosition: UDim2? = nil
local kaitaSize: UDim2? = nil
local motoPosition: UDim2? = nil
local motoSize: UDim2? = nil
-- こちらが書いている間か（書いたことの通知で、もう一度数えない）
local kaiteiru = false

local function apply()
	local target = button
	if not target or kaiteiru then
		return
	end
	local want = okiba
	if want then
		if target.Position ~= kaitaPosition then
			motoPosition = target.Position
		end
		if target.Size ~= kaitaSize then
			motoSize = target.Size
		end
		kaitaPosition, kaitaSize = want.position, want.size
		kaiteiru = true
		target.Position = want.position
		target.Size = want.size
		kaiteiru = false
	elseif motoPosition and motoSize then
		kaiteiru = true
		target.Position = motoPosition
		target.Size = motoSize
		kaiteiru = false
		motoPosition, motoSize, kaitaPosition, kaitaSize = nil, nil, nil, nil
	end
end

local function watchButton(found: GuiObject)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	button = found
	motoPosition, motoSize, kaitaPosition, kaitaSize = nil, nil, nil, nil
	table.insert(connections, found:GetPropertyChangedSignal("Position"):Connect(apply))
	table.insert(connections, found:GetPropertyChangedSignal("Size"):Connect(apply))
	apply()
end

local function onDescendant(descendant: Instance)
	if descendant.Name == "JumpButton" and descendant:IsA("GuiObject") then
		watchButton(descendant)
	end
end

local function watchTouchGui(touchGui: Instance)
	touchGui.DescendantAdded:Connect(onDescendant)
	for _, descendant in touchGui:GetDescendants() do
		onDescendant(descendant)
	end
end

-- 標準のジャンプボタンを position と size へ替える。nil でやめて標準の値に戻す。position の Offset は TouchControlFrame の
-- 右下からの値にする（TouchGui がこちらの画面より広くても、ずれるのは画面の端の側で、操作ボタンの側ではない）
function HyojunJump.setOkiba(position: UDim2?, size: UDim2?)
	if position and size then
		okiba = { position = position, size = size }
	else
		okiba = nil
	end
	apply()
end

function HyojunJump.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(function(child)
		if child.Name == "TouchGui" then
			watchTouchGui(child)
		end
	end)
	local touchGui = playerGui:FindFirstChild("TouchGui")
	if touchGui then
		watchTouchGui(touchGui)
	end
end

return HyojunJump
