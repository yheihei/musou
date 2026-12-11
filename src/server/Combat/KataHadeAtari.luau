--!strict
-- 敵将の技を派手にする共通の層（#506）の当たりの印。将の型がプレイヤー・人物の体に当たったと決まった時（JoninKotaiService の
-- applyHit）、Config.luau の KataHade 節に行のある人物の型だけ、workspace.KataHadeAtari に印（Configuration）を置く。
-- 描くのはクライアントの KataHadeKaki.luau（当たった所の火花・体の光・大技の揺れ・当たりの音）。新しい Remote は使わない。
-- 印は見た目だけで、判定・威力には関わらない。
--
-- - 印の Attribute は型 ID（Kata）・当たった体の中心（Ichi）・将の位置（Moto）、子の ObjectValue（Aite）が当たった体
-- - 1 体の将につき、Config の AtariAida 秒の窓の中で AtariMax 個まで（群れにまとめて当てても印を増やさない。Hibana.yurusu）
-- - 印は Debris で 1 秒後に消す

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Hibana = require(ReplicatedStorage.Shared.Hibana)
local KataHade = require(ReplicatedStorage.Shared.KataHade)

local KataHadeAtari = {}

local NOKORI = 1

local kazoe: { [Model]: Hibana.State } = setmetatable({}, { __mode = "k" }) :: any

local function folderOf(): Folder
	local found = workspace:FindFirstChild(KataHade.FOLDER)
	if found and found:IsA("Folder") then
		return found
	end
	local made = Instance.new("Folder")
	made.Name = KataHade.FOLDER
	made.Parent = workspace
	return made
end

-- 将の体 model の型 kataId が、相手 ref（Player か体の Model）に当たった。行の無い人物の型・体の無い相手には置かない
function KataHadeAtari.deru(model: Model, kataId: string, ref: Instance)
	if not KataHade.jinbutsuOf(kataId) then
		return
	end
	local karada: Model? = nil
	if ref:IsA("Player") then
		karada = ref.Character
	elseif ref:IsA("Model") then
		karada = ref
	end
	if not karada or not karada.Parent then
		return
	end
	local state = kazoe[model]
	if not state then
		state = Hibana.new()
		kazoe[model] = state
	end
	local section = Config.KataHade
	if not Hibana.yurusu(state, os.clock(), section.AtariMax, section.AtariAida) then
		return
	end
	local shirushi = Instance.new("Configuration")
	shirushi.Name = "Atari"
	shirushi:SetAttribute(KataHade.KATA, kataId)
	shirushi:SetAttribute(KataHade.ICHI, karada:GetPivot().Position)
	shirushi:SetAttribute(KataHade.MOTO, model:GetPivot().Position)
	local aite = Instance.new("ObjectValue")
	aite.Name = KataHade.AITE
	aite.Value = karada
	aite.Parent = shirushi
	shirushi.Parent = folderOf()
	Debris:AddItem(shirushi, NOKORI)
end

return KataHadeAtari
