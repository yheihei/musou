--!strict
-- 戦闘の間、自分の体だけに細い縁の光を付ける（#637 の PM判断 2026-12-25。元は本人「より爽快により派手に」）。黒い装束どうしで、
-- 群れの中の自分と味方の将が見分けにくい（通常のカメラの録画の明るさで、刃 13・味方の将 19・地面 56〜99）のを、塗りを足さずに
-- 縁だけで分ける。自分の画面だけの見た目で、判定・当たりは変えない。値は Config.luau の JibunFuchi 節。ステージと人物では分けない。
--
-- - 1 つの Highlight を使い回し、体の外（workspace の JibunFuchi）に置いて Adornee で自分の体を指す。体の Model の直下に置くと、
--   AuraController が兵站切断などの縁と輪を止める
-- - 体に別の光（鬼神化・当たり・将の型の光。どれも体の直下の Highlight）がある間と、AuraController の縁が自分に付いている間は
--   消す（1 つの体に 2 つ掛かると、片方しか出ない）
-- - 出すのは戦闘のフェーズで戦場にいる間だけ（ChushiController と同じ）。倒れている間・イベントシーンでは消す

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local EventSceneController = require(script.Parent.EventSceneController)
local PartyClient = require(script.Parent.Parent.PartyClient)

local JibunFuchiController = {}

local player = Players.LocalPlayer
-- AuraController が縁と輪を置くフォルダの名前
local AURA_FOLDER = "HeitanSetsudanHikari"
local fuchi: Highlight? = nil

local function fuchiOf(): Highlight
	local found = fuchi
	if found and found.Parent then
		return found
	end
	local params = Config.JibunFuchi
	local created = Instance.new("Highlight")
	created.Name = "JibunFuchi"
	created.FillTransparency = 1
	created.OutlineColor = Color3.fromRGB(params.Iro[1], params.Iro[2], params.Iro[3])
	created.OutlineTransparency = params.Toumei
	created.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	created.Enabled = false
	created.Parent = workspace
	fuchi = created
	return created
end

-- 自分の体に、ほかの光が付いているか
local function hokaNoHikari(character: Model): boolean
	if character:FindFirstChildOfClass("Highlight") then
		return true
	end
	local aura = workspace:FindFirstChild(AURA_FOLDER)
	if aura then
		for _, child in aura:GetChildren() do
			if child:IsA("Highlight") and child.Enabled and child.Adornee == character then
				return true
			end
		end
	end
	return false
end

local function awaseru()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local state = PartyClient.get()
	local me = PartyClient.me()
	local dasu = character ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
		and state ~= nil
		and state.phase == "Battle"
		and me ~= nil
		and not me.waiting
		and not EventSceneController.isPlaying()
		and not hokaNoHikari(character)
	if not dasu and not fuchi then
		return
	end
	local highlight = fuchiOf()
	if dasu and highlight.Adornee ~= character then
		highlight.Adornee = character
	end
	if highlight.Enabled ~= dasu then
		highlight.Enabled = dasu
	end
end

function JibunFuchiController.start()
	if not Config.JibunFuchi.Yuko then
		return
	end
	-- 当たりの一瞬の光は、見回りを待たずに譲る
	local function mimamoru(character: Model)
		local function kawatta(child: Instance)
			if child:IsA("Highlight") then
				task.defer(awaseru)
			end
		end
		character.ChildAdded:Connect(kawatta)
		character.ChildRemoved:Connect(kawatta)
		awaseru()
	end
	player.CharacterAdded:Connect(mimamoru)
	if player.Character then
		mimamoru(player.Character)
	end
	task.spawn(function()
		while true do
			task.wait(Config.JibunFuchi.Kankaku)
			awaseru()
		end
	end)
end

return JibunFuchiController
