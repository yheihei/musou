--!strict
-- とどめの吹き飛び（Hanno.shitome。#633）の体が地面に落ちた所を、クライアントへ知らせる。土けむりを描くのは ChakuchiController。
-- 大勢が同時に落ちても増えすぎないよう、Config.luau の EnemyReaction 節の Shitome.Kemuri の Kankaku 秒ごとに Kazu 体までを
-- 1 行にまとめ、workspace の Attribute に書く（体ごとの Attribute や RemoteEvent は使わない）。落ちる速さが足りない着地は知らせない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Shitome = require(ReplicatedStorage.Shared.Shitome)

local Chakuchi = {}

local list: { vector } = {}
local bango = 0
local saigo = -math.huge
local machi = false

local function okuru()
	machi = false
	saigo = os.clock()
	bango += 1
	workspace:SetAttribute(Shitome.CHAKUCHI_ATTRIBUTE, Shitome.kemuriKaku(bango, list))
	table.clear(list)
end

-- 地面 ichi に、下向きの速さ hayasa で落ちた
function Chakuchi.shiraseru(ichi: Vector3, hayasa: number)
	local params = Config.EnemyReaction.Shitome.Kemuri
	if hayasa < params.Saitei or #list >= params.Kazu then
		return
	end
	table.insert(list, ichi :: any)
	if not machi then
		machi = true
		task.delay(math.max(params.Kankaku - (os.clock() - saigo), 0), okuru)
	end
end

return Chakuchi
