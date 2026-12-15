--!strict
-- 於兎の乱舞（OtoUsagi。口寄せ・百兎走。#552）に重ねる見た目。立体の兎 14 匹と最後の大兎は前のまま、その間と後ろを兎の群れで埋めて
-- 百匹規模にし、波の通った跡に桃色の土煙を上げる。兎は波の先頭より前へは出ない（輪の波を避ける時を読ませる）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 1 回に走り出す数（右向き・左向きそれぞれ）と回数、走り出す間隔、波に対する速さの割合
local MURE = 11
local KAISU = 5
local KANKAKU = 0.07
local MOMO = Color3.fromRGB(255, 190, 214)
local KEMURI = 40

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local utsu = ba.jikoku[1]
	local byo = math.max(bamen.namiByo, 0.1)
	local hayasa = (ba.hankei - 1.5) / byo
	local dai: { Part } = {}
	local mure: { ParticleEmitter } = {}
	for index, e in { ArashiDogu.USAGI, ArashiDogu.USAGI_HIDARI } do
		table.insert(ba.shigoto, function()
			local oki = ArashiBuhin.oki(ba, Vector3.new(1, 1, 1))
			dai[index] = oki
			mure[index] = ArashiDogu.tsubu(oki, {
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1.2),
					NumberSequenceKeypoint.new(0.15, 2.2),
					NumberSequenceKeypoint.new(1, 2.6),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.85, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(byo * 0.97),
				-- 遅い兎ほど内側に残り、群れの厚みになる
				Speed = NumberRange.new(hayasa * 0.5, hayasa * 0.97),
				EmissionDirection = Enum.NormalId.Front,
				-- 画面の右半分と左半分へ分けて走る。上へ少し跳ねて落ちる
				SpreadAngle = Vector2.new(16, 88),
				Acceleration = Vector3.new(0, -14, 0),
				Rotation = NumberRange.new(-14, 14),
			}, e)
		end)
	end
	-- 溜めの間、開いた巻物から兎がぽろぽろこぼれる（予告と、初めて使う絵の読み込みを兼ねる）
	local kobore: { ParticleEmitter } = {}
	for index, e in { ArashiDogu.USAGI, ArashiDogu.USAGI_HIDARI } do
		table.insert(ba.shigoto, function()
			local oki = ArashiBuhin.oki(ba, Vector3.one)
			oki.Position = ba.moto + Vector3.new(0, 6, 0)
			kobore[index] = ArashiDogu.tsubu(oki, {
				Size = NumberSequence.new(1.2, 2.4),
				Lifetime = NumberRange.new(0.7, 0.9),
				Speed = NumberRange.new(5, 9),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(50, 50),
				Acceleration = Vector3.new(0, -22, 0),
				Rotation = NumberRange.new(-14, 14),
				Rate = 9,
			}, e)
		end)
	end
	local kemuri = ArashiBuhin.funki(ba, 16, {
		{
			kazu = 4,
			atai = {
				Texture = dogu.KEMURI,
				Color = ColorSequence.new(MOMO),
				Size = NumberSequence.new(1.6, 4.4),
				Transparency = NumberSequence.new(0.3, 1),
				Lifetime = NumberRange.new(0.4, 0.8),
				Speed = NumberRange.new(2, 7),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local ato: { { x: number, z: number, r: number, y: number } } = {}
	for index = 1, KEMURI do
		local x, z = Arashi.tenOf(index, ba.hankei - 1.5, 2)
		ato[index] = { x = x, z = z, r = math.sqrt(x * x + z * z), y = 0 }
	end
	table.sort(ato, function(a, b)
		return a.r < b.r
	end)
	for _, item in ato do
		table.insert(ba.shigoto, function()
			item.y = ba.jimen(ba.moto.X + item.x, ba.moto.Z + item.z) - ba.moto.Y
		end)
	end
	local deta = 0
	local tsugi = 1
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local camera = workspace.CurrentCamera
		local migi = if camera then camera.CFrame.RightVector else Vector3.xAxis
		migi = Vector3.new(migi.X, 0, migi.Z)
		migi = if migi.Magnitude > 0.01 then migi.Unit else Vector3.xAxis
		for _, tsubu in kobore do
			tsubu.Enabled = t < utsu
		end
		for index, oki in dai do
			local muki = if index == 1 then migi else -migi
			local ichi = naka + Vector3.new(0, 1.9, 0)
			oki.CFrame = CFrame.lookAt(ichi, ichi + muki + Vector3.new(0, 0.12, 0))
		end
		while deta < KAISU and t >= utsu + deta * KANKAKU do
			deta += 1
			if t < utsu + 0.5 then
				for _, tsubu in mure do
					tsubu:Emit(MURE)
				end
			end
		end
		local r = ba.hankei * math.clamp((t - utsu) / byo, 0, 1)
		while ato[tsugi] and t > utsu and ato[tsugi].r < r - 1 do
			local item = ato[tsugi]
			tsugi += 1
			kemuri.deru(naka + Vector3.new(item.x, item.y, item.z))
		end
		kemuri.susumeru()
	end)
end

return { OtoArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
