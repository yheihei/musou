--!strict
-- ステージごとの画面の調整を、クライアントへ知らせる（#159 の本人の決定 2026-11-24「D（注視点を上へ）＋B（枠を低く）」。
-- 値と読み方は ReplicatedStorage.Shared.GamenChosei、数値は Config.luau の GamenChosei 節）。
--
-- - クライアントは今のステージの ID を持たないので、出撃（StageService.started）のときに、そのステージの注視点の高さと
--   会話の枠の倍率を workspace の Attribute へ書く。表に無いステージ（伊賀1 など）は Attribute を消す（今までどおりの画面）
-- - ロビーへ戻ったら消す
-- - 描くのはクライアント（注視点は ChushiController、枠は KaiwaMado）。サーバーの判定には関わらない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GamenChosei = require(ReplicatedStorage.Shared.GamenChosei)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local StageService = require(script.Parent.StageService)

local GamenChoseiService = {}

local function kaku(stageId: string?)
	local chushi = GamenChosei.chushiUeOf(stageId)
	local bai = GamenChosei.wakuBaiOf(stageId)
	workspace:SetAttribute(GamenChosei.CHUSHI_ATTRIBUTE, if chushi > 0 then chushi else nil)
	workspace:SetAttribute(GamenChosei.WAKU_ATTRIBUTE, if bai < 1 then bai else nil)
end

function GamenChoseiService.start()
	kaku(nil)
	StageService.started:Connect(function(info: StageService.StartInfo)
		kaku(info.stageId)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			kaku(nil)
		end
	end)
end

return GamenChoseiService
