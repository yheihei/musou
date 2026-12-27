--!strict
-- 橋が爆ぜる見せ場（#674）の、カメラの置き場所と始まり。奪う・戻すは MisebaCamera、いつかは HashiOchiController が決める。
-- 絵コンテと値は Config.luau の HashiOchi 節の Miseba。
--
-- - 置き場所の元は、サーバーが workspace の Attribute（HashiOchi.BASHO_ATTRIBUTE）に書く CFrame（橋の口の向こう岸の縁の真ん中で、向こう岸を
--   向く）。無ければカメラを奪わない
-- - 奪うのは、サーバーが本人の Player に、同じ爆ぜる時刻の印（HashiOchi.UBAU_ATTRIBUTE）を書いた時だけ。爆ぜる時刻を過ぎていたら奪わない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HashiOchi = require(ReplicatedStorage.Shared.HashiOchi)
local MisebaCamera = require(script.Parent.MisebaCamera)

local HashiMiseba = {}

-- 置き場所の元。無ければ nil
function HashiMiseba.bashoOf(): CFrame?
	local basho = workspace:GetAttribute(HashiOchi.BASHO_ATTRIBUTE)
	return if typeof(basho) == "CFrame" then basho else nil
end

-- 橋の真ん中 naka（世界の座標）を見るカメラを始める。at は爆ぜる時刻。始められなければ理由（半角の文字。確認用）
function HashiMiseba.kamera(at: number, naka: Vector3): string?
	local def = Config.HashiOchi.Miseba
	local nokori = at - workspace:GetServerTimeNow()
	local basho = HashiMiseba.bashoOf()
	if not basho then
		return "BashoNashi"
	elseif nokori <= 0 then
		return "Sugita"
	elseif Players.LocalPlayer:GetAttribute(HashiOchi.UBAU_ATTRIBUTE) ~= at then
		return "ShirushiNashi"
	end
	local dame = MisebaCamera.dameOf()
	if dame then
		return dame
	end
	local byo = math.min(nokori, def.Mae) + def.Ato
	local c = def.Camera
	local ichi = basho:PointToWorldSpace(Vector3.new(c.Yoko, c.Takasa, -c.Oku))
	local mato = Vector3.new(naka.X, basho.Position.Y + c.Mato, naka.Z)
	local yori = (mato - ichi).Unit * c.Yori
	local ok = MisebaCamera.hajimeru({
		byo = byo,
		muki = basho.LookVector,
		cframe = function(keika: number): CFrame
			local wariai = 1 - (1 - math.clamp(keika / byo, 0, 1)) ^ 2
			return CFrame.lookAt(ichi + yori * wariai, mato)
		end,
	})
	return if ok then nil else "Hajimaranai"
end

return HashiMiseba
