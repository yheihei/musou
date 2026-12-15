--!strict
-- 孫市の乱舞（MagoichiRanbu。二丁拳銃の乱射。#552）に重ねる見た目。銃口の火・弾の筋・締めの弾の雨は前のまま、二丁が背中合わせに
-- 回りながら水平の弾幕を扇に薙ぎ、地面の至る所で着弾の火花が弾ける。締めは円いっぱいの一斉着弾。弁天（上下にも弾ける音符）・
-- 久遠（降り続ける炎）とは、水平の速い筋と一瞬の火花で分ける

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 弾幕の、1 丁の毎秒の数・回る速さ（ラジアン/秒）・弾の速さ・扇の開き（度）
local RATE = 150
local MAWARU = math.rad(520)
local HAYASA = 95
local HIRAKI = 34
-- 着弾の、当たり 1 回ぶんの数・当たりちょうどの割合・締めに一斉に着く数
local CHAKUDAN = { 22, 20 }
local CHOUDO = 0.4
local SHIME = 36
-- 締めの大きな火花の札の数・大きさ・秒
local FUDA = 14
local FUDA_OKISA = { 5, 9 }
local FUDA_BYO = 0.3

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local def = bamen.def
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local juko: { { dai: Part, tsubu: ParticleEmitter } } = {}
	for index = 1, 2 do
		table.insert(ba.shigoto, function()
			local dai = ArashiBuhin.oki(ba, Vector3.one * 0.4)
			juko[index] = {
				dai = dai,
				tsubu = ArashiDogu.tsubu(dai, {
					Texture = dogu.KIRAMEKI,
					Color = ColorSequence.new(iro2, iro),
					LightEmission = 1,
					-- 飛ぶ向きへ細長く伸ばした弾の筋（VelocityParallel では負の値が縦に伸びる）
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = NumberSequence.new(-2.6),
					Size = NumberSequence.new(1.6, 1.1),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(0.8, 0.1),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Lifetime = NumberRange.new((ba.hankei - 1) / HAYASA),
					Speed = NumberRange.new(HAYASA),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(5, HIRAKI),
					Rate = RATE,
				}),
			}
		end)
	end
	local ochi = Arashi.ochiOf(ba.jikoku, CHAKUDAN, CHOUDO, SHIME)
	table.sort(ochi, function(a, b)
		return a.at < b.at
	end)
	local ten = ArashiBuhin.ten(ba, #ochi, 2.5, ba.hankei - 1.2, 0)
	local funki = ArashiBuhin.funki(ba, 24, {
		{
			e = ArashiDogu.HIBANA,
			kazu = 1,
			atai = {
				Size = NumberSequence.new(2.4, 5.2),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.5, 0.1),
					NumberSequenceKeypoint.new(1, 1),
				}),
				LightEmission = 0.5,
				Lifetime = NumberRange.new(0.16, 0.28),
				Speed = NumberRange.new(0),
				Rotation = NumberRange.new(-20, 20),
			},
		},
		{
			kazu = 2,
			atai = {
				Texture = dogu.KEMURI,
				Color = ColorSequence.new(Color3.fromRGB(190, 176, 156)),
				Size = NumberSequence.new(0.8, 2.6),
				Transparency = NumberSequence.new(0.4, 1),
				Lifetime = NumberRange.new(0.25, 0.5),
				Speed = NumberRange.new(4, 10),
				SpreadAngle = Vector2.new(35, 35),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local fuda = ArashiBuhin.fudaList(ba, ArashiDogu.HIBANA, FUDA, function(index: number): number
		return ({ 1, 4, 2 })[index % 3 + 1]
	end)
	local tsugi = 1
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local utsu = t >= ba.jikoku[1] - 0.05 and t < ba.saigo
		for index, item in juko do
			-- 二丁は背中合わせに回る
			local kakudo = t * MAWARU + (index - 1) * math.pi
			local ichi = naka + Vector3.new(math.cos(kakudo), 3.4, math.sin(kakudo))
			item.dai.CFrame = CFrame.lookAt(ichi, ichi + Vector3.new(math.cos(kakudo), -0.06, math.sin(kakudo)))
			item.tsubu.Enabled = utsu
		end
		while ochi[tsugi] and t >= ochi[tsugi].at do
			if t < ochi[tsugi].at + 0.25 then
				funki.deru(naka + ten[tsugi] + Vector3.new(0, 0.5, 0))
			end
			tsugi += 1
		end
		funki.susumeru()
		for index, item in fuda do
			local u = (t - ba.saigo - 0.05 * (index % 3)) / FUDA_BYO
			if u <= 0 or u >= 1 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local kakudo = index * 2.399963
			local r = ba.hankei * (0.35 + 0.5 * baratsuki(index, 1))
			local okisa = (FUDA_OKISA[1] + (FUDA_OKISA[2] - FUDA_OKISA[1]) * baratsuki(index, 2))
				* (0.6 + 0.4 * math.min(u / 0.25, 1))
			ArashiDogu.fudaWoOku(
				dogu,
				item,
				naka + Vector3.new(math.cos(kakudo) * r, okisa * 0.4, math.sin(kakudo) * r),
				okisa,
				math.clamp((u - 0.45) / 0.55, 0, 1),
				0
			)
		end
	end)
end

return { MagoichiArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
