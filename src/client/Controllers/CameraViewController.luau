--!strict
-- カメラの位置・向き・縦の画角・画面の横と縦の比を、戦闘のフェーズの間だけ Config.luau の CameraView 節の Interval ごとに
-- Remotes.ReportCameraView でサーバーへ送る。サーバーはこれで下忍を出撃メンバーの視界の外に出す（CameraViewService）。
-- 待機中の人と、イベントシーンの再生中・見せ場の間（MisebaMa）は送らない（サーバーはキャラクターの向きで代える）。
-- 画角は、当たりの手応えなどで一瞬寄せた分（Gakaku.luau）を除いた元の値を送る（下忍を出す所が、演出で変わらないように）。疾走で
-- 広げて保つ間（#639）は、広がった今の値を送る（元の値のままだと、画面の端に映る所で下忍が急に出る・消える）。
-- 画面が明けて戦場が見えるようになった知らせ（#358。gamenAketa）も、同じ Remote の 6 つ目の値で送る（カメラの値は添えない）。

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraView = require(ReplicatedStorage.Shared.CameraView)
local Config = require(ReplicatedStorage.Shared.Config)
local Gakaku = require(script.Parent.Parent.Gakaku)
local PartyClient = require(script.Parent.Parent.PartyClient)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local EventSceneController = require(script.Parent.EventSceneController)

local CameraViewController = {}

local function shouldSend(): boolean
	local state = PartyClient.get()
	local me = PartyClient.me()
	return state ~= nil
		and state.phase == "Battle"
		and me ~= nil
		and not me.waiting
		and not EventSceneController.isPlaying()
		and not MisebaMa.isChu()
end

-- 画面を隠していた物が外れて、戦場が見えるようになったことをサーバーへ知らせる（#358。戦場へ出るときの暗転が明け始めた
-- ときに init.client がつなぐ）。待たない・失敗させない（呼ぶ側の明ける処理を止めない）。Remote がまだ無ければ送らない
-- （サーバーは上限の秒で先へ進む）
function CameraViewController.gamenAketa()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = if remotes then remotes:FindFirstChild("ReportCameraView") else nil
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(nil, nil, nil, nil, nil, CameraView.GAMEN_AKETA)
	end
end

function CameraViewController.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ReportCameraView") :: RemoteEvent
	task.spawn(function()
		while true do
			task.wait(Config.CameraView.Interval)
			local camera = workspace.CurrentCamera
			if camera and shouldSend() then
				local size = camera.ViewportSize
				local aspect = if size.Y > 0 then size.X / size.Y else Config.CameraView.FallbackAspect
				local frame = camera.CFrame
				local fovY = math.max(Gakaku.motoOf(camera), camera.FieldOfView)
				remote:FireServer(frame.Position, frame.LookVector, fovY, aspect)
			end
		end
	end)
end

return CameraViewController
