--!strict
-- 攻撃が敵に当たったときの音（決め方は MeichuOto.luau）。サーバーの CombatService が当てた人の Player に書く Attribute を読み、
-- 当てた本人には距離で小さくならない音で、ほかの人には当てた人の体の所から小さく鳴らす。当たりはサーバーが決める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MeichuOto = require(ReplicatedStorage.Shared.MeichuOto)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)

local MeichuOtoController = {}

-- 音の種類ごとの、前に鳴らした別テイクの番号
local maeTake: { [string]: number } = {}
-- ほかの人の軽い音を最後に鳴らした時刻
local hokaAt = -math.huge

local function narasu(shurui: MeichuOto.Shurui, onryo: number, where: BasePart?)
	local take = MeichuOto.takeOf(maeTake[shurui], math.random())
	maeTake[shurui] = take
	local yure = Config.Sound.Meichu.HayasaYure
	local haba = if shurui == "Omoi" then yure.Omoi else yure.Karui
	SoundPlayer.playMeichu(`Meichu{shurui}{take}`, onryo, 1 + haba * (math.random() * 2 - 1), where)
end

local function hoka(player: Player, shurui: MeichuOto.Shurui, bairitsu: number)
	local def = Config.Sound.Meichu
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not root or not root:IsA("BasePart") or not camera then
		return
	end
	if (root.Position - camera.CFrame.Position).Magnitude > Config.Sound.RollOffMaxDistance then
		return
	end
	if shurui ~= "Omoi" then
		local now = os.clock()
		if now - hokaAt < def.HokaKankaku then
			return
		end
		hokaAt = now
	end
	narasu(shurui, (if shurui == "Omoi" then def.HokaOmoi else def.HokaKarui) * bairitsu, root)
end

local function tsunagu(player: Player)
	player:GetAttributeChangedSignal(MeichuOto.ATTRIBUTE):Connect(function()
		local shurui, bairitsu = MeichuOto.yomu(player:GetAttribute(MeichuOto.ATTRIBUTE))
		if not shurui then
			return
		end
		if player ~= Players.LocalPlayer then
			hoka(player, shurui, bairitsu)
			return
		end
		local def = Config.Sound.Meichu
		narasu(shurui, (if shurui == "Omoi" then def.Omoi else def.Karui) * bairitsu)
	end)
end

function MeichuOtoController.start()
	Players.PlayerAdded:Connect(tsunagu)
	for _, player in Players:GetPlayers() do
		tsunagu(player)
	end
end

return MeichuOtoController
