--!strict
-- 最初の数分の段（タイトルを抜けた・出撃の準備の画面が出た）を、サーバーのファネルの記録（FunnelService。#441）へ知らせる。
-- 送るか・何番の段かはサーバーが決める（同じ段を二度記録しない）。ここは出来事のたびに Remotes.Onboarding で送る

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FunnelShirase = {}

-- 段 dan（Funnel.CLIENT_DAN）を知らせる。待たない
function FunnelShirase.shiraseru(dan: string)
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Onboarding", 30)
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer(dan)
		end
	end)
end

return FunnelShirase
