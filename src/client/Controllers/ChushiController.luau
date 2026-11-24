--!strict
-- カメラの注視点を、ステージごとに体の真上へ寄せる（#159 の本人の決定 2026-11-24「D（注視点を上へ）」。同じ台詞・同じ構図の
-- 6 案の比較 docs/shots/159/2026-11-24-camera-hikaku-pc.jpg から。値と読み方は ReplicatedStorage.Shared.GamenChosei）。
--
-- - サーバーが出撃のときに workspace の Attribute（GamenChosei.CHUSHI_ATTRIBUTE）へ高さを書く。ここは自分の体の
--   Humanoid.CameraOffset の Y に入れるだけ。Roblox 標準のカメラはそのままで、注視点だけが上がる（体が画面の下へ下がり、
--   その分だけ奥が見える）。壁の手前へ寄せる標準の決まりも今までどおり効く
-- - 上へ寄せるだけなので、体の向きを変えても画面は揺れない（CameraOffset の前後・左右は体の向きが基準で、振り向くと
--   画面が振れる。前へ寄せる案は入れていない）
-- - Attribute が無いステージ（伊賀1 など）とロビーでは 0 に戻す。体が替わったら（出現し直し）入れ直す

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GamenChosei = require(ReplicatedStorage.Shared.GamenChosei)

local ChushiController = {}

local function awaseru()
	local character = Players.LocalPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid then
		return
	end
	local ue = GamenChosei.chushiUeYomu(workspace:GetAttribute(GamenChosei.CHUSHI_ATTRIBUTE))
	local offset = Vector3.new(0, ue, 0)
	if humanoid.CameraOffset ~= offset then
		humanoid.CameraOffset = offset
	end
end

function ChushiController.start()
	workspace:GetAttributeChangedSignal(GamenChosei.CHUSHI_ATTRIBUTE):Connect(awaseru)
	Players.LocalPlayer.CharacterAdded:Connect(function(character: Model)
		-- Humanoid が付くのを待ってから入れる
		character:WaitForChild("Humanoid", 5)
		awaseru()
	end)
	awaseru()
end

return ChushiController
