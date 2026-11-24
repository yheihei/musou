--!strict
-- 戦闘の間、カメラの注視点を体の真上へ寄せる（#159 の本人の決定 2026-11-24「D 注視点を上へ」。同じ台詞・同じ構図の 6 案の
-- 比較 docs/shots/159/2026-11-24-camera-hikaku-pc.jpg から。どのステージも共通で、ステージごとの分岐は無い）。
-- 高さは Config.luau の CameraView 節の ChushiUe、いつ寄せるかは ReplicatedStorage.Shared.CameraView の chushiUeOf。
--
-- - 自分の体の Humanoid.CameraOffset の Y に入れるだけ。Roblox 標準のカメラはそのままで、注視点だけが上がる（体が画面の
--   下へ下がり、その分だけ奥が見える）。壁の手前へ寄せる標準の決まりも今までどおり効く
-- - 上へ寄せるだけなので、体の向きを変えても画面は揺れない（CameraOffset の前後・左右は体の向きが基準で、振り向くと
--   画面が振れる。前へ寄せる案は入れていない）
-- - 寄せるのは戦闘のフェーズで戦場にいる間だけ。ロビー・イベントシーン・決着（勝敗の演出と勝利の会話）・リザルトと、
--   待機中は 0 に戻す（それらのカメラは今までどおり）。体が替わったら（出現し直し）入れ直す

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraView = require(ReplicatedStorage.Shared.CameraView)
local PartyClient = require(script.Parent.Parent.PartyClient)

local ChushiController = {}

local function awaseru()
	local character = Players.LocalPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid then
		return
	end
	local state = PartyClient.get()
	local me = PartyClient.me()
	local ue = CameraView.chushiUeOf(if state then state.phase else nil, me == nil or me.waiting)
	local offset = Vector3.new(0, ue, 0)
	if humanoid.CameraOffset ~= offset then
		humanoid.CameraOffset = offset
	end
end

function ChushiController.start()
	PartyClient.changed:Connect(awaseru)
	Players.LocalPlayer.CharacterAdded:Connect(function(character: Model)
		-- Humanoid が付くのを待ってから入れる
		character:WaitForChild("Humanoid", 5)
		awaseru()
	end)
	awaseru()
end

return ChushiController
