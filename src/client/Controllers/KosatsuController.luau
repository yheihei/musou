--!strict
-- ロビーの高札の絵を、自分の画面でだけ言語に合わせて替える（#394。決まりと絵の表は ReplicatedStorage.Shared.KosatsuE）。
-- プレース・サーバー・ほかの人の画面は変えない。
--
-- - 高札はプレースの Workspace.Lobby の直下の Model のうち、置く道具が書いた目印（Attribute の KosatsuE.SHIRUSHI）を持つもの。
--   板 Ita の SurfaceGui「E」の ImageLabel が絵。高札の名前・枚数・1 枚に載る絵の数は決めず、ある分を全部読む（#422）。
--   プレースの絵は日本語の札
-- - 日本語の人にはプレースの絵のまま、それ以外の人には表の絵（英語の札）を ImageLabel の Image に書く。言語は GengoKanri（#391）
-- - プレースの絵（moto）は、ImageLabel を最初に見た時の Image を、その ImageLabel の Attribute（MOTO。自分の画面だけの値）に
--   覚える。日本語へ戻す時はその絵へ戻す（弱参照の表はエンジンに捨てられることがあるので使わない）
-- - StreamingEnabled なので、高札はステージへ出ると外れ、ロビーへ戻ると入り直す（入り直した ImageLabel はプレースの絵）。
--   一度だけ替える形にせず、MIRU 秒ごとに札を探して当て直す。言語が変わった時はすぐ当てる
-- - 確認用に、替えた枚数を LocalPlayer の Attribute KosatsuE に書く（変わったときだけ。英語の札 6 枚なら 6、日本語なら 0）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KosatsuE = require(ReplicatedStorage.Shared.KosatsuE)
local GengoKanri = require(script.Parent.Parent.GengoKanri)

local KosatsuController = {}

-- 札を探して当て直す間隔（秒）
local MIRU = 1

-- ImageLabel を最初に見た時の絵（プレースの絵）を覚える Attribute
local MOTO = "KosatsuMoto"

-- 高札の Model（ロビーの直下で、目印の Attribute を持つもの）の絵の ImageLabel を全部
local function eOf(): { ImageLabel }
	local list: { ImageLabel } = {}
	local lobby = workspace:FindFirstChild(KosatsuE.LOBBY)
	for _, model in if lobby then lobby:GetChildren() else {} do
		if model:GetAttribute(KosatsuE.SHIRUSHI) ~= nil then
			local ita = model:FindFirstChild(KosatsuE.ITA)
			local gui = if ita then ita:FindFirstChild(KosatsuE.GUI) else nil
			for _, label in if gui then gui:GetChildren() else {} do
				if label:IsA("ImageLabel") then
					table.insert(list, label)
				end
			end
		end
	end
	return list
end

local function ateru()
	local gengo = GengoKanri.ima()
	local kaeta = 0
	for _, label in eOf() do
		local oboe = label:GetAttribute(MOTO)
		local hajime = if type(oboe) == "string" then oboe else label.Image
		if oboe ~= hajime then
			label:SetAttribute(MOTO, hajime)
		end
		local saki = KosatsuE.sakiOf(gengo, label.Name, hajime)
		if label.Image ~= saki then
			label.Image = saki
		end
		if saki ~= hajime then
			kaeta += 1
		end
	end
	local player = Players.LocalPlayer
	if player:GetAttribute("KosatsuE") ~= kaeta then
		player:SetAttribute("KosatsuE", kaeta)
	end
end

function KosatsuController.start()
	GengoKanri.onKawatta(ateru)
	task.spawn(function()
		while true do
			ateru()
			task.wait(MIRU)
		end
	end)
end

return KosatsuController
