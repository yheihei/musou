--!strict
-- カルマの無双（KarmaMusou。炎の鎖を回す。#552）の見た目。鎖と分銅の炎は KusariController のまま、その上に、鎖が引きずる大火炎の
-- 渦を重ねる。地面すれすれを水平に回る三重の炎と、鎖の向きに遅れて付いて回る炎の腕。締めで円の縁に火柱が並び立つ

local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 炎の腕の本数・1 本の札の数・外ほど遅れる角度・回る速さ（ラジアン/秒）・大きさ（内・外）
local UDE = 3
local UDE_FUDA = 7
local UDE_OKURE = math.rad(75)
local UDE_HAYASA = math.rad(560)
local UDE_OKISA = { 2.6, 5.2 }
-- 締めの火柱の数
local HASHIRA = 14

local function sou(hankei: number, hayasa: number, rate: number, okisa: number): ArashiBuhin.Sou
	return {
		hankei = hankei,
		takasa = 2.4,
		shita = 0.4,
		hayasa = hayasa,
		rate = rate,
		tame = 0.12,
		e = ArashiDogu.HONOO_AKA,
		atai = {
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, okisa * 0.5),
				NumberSequenceKeypoint.new(0.3, okisa),
				NumberSequenceKeypoint.new(1, okisa * 0.6),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(0.2, 0.05),
				NumberSequenceKeypoint.new(0.6, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Lifetime = NumberRange.new(0.35, 0.6),
			Speed = NumberRange.new(1, 5),
			Rotation = NumberRange.new(-15, 15),
		},
	}
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local uzu = ArashiBuhin.uzu(
		ba,
		{ sou(0.35, math.rad(420), 40, 2.8), sou(0.68, math.rad(330), 70, 3.4), sou(0.95, math.rad(260), 90, 4) },
		ba.jikoku[1] - 0.3,
		ba.saigo + 0.1
	)
	local fuda = ArashiBuhin.fudaList(ba, ArashiDogu.HONOO_AKA, UDE * UDE_FUDA, function(index: number): number
		return ({ 1, 3, 4 })[index % 3 + 1]
	end)
	local funki = ArashiBuhin.funki(ba, HASHIRA, {
		{
			e = ArashiDogu.HONOO_AKA,
			kazu = 9,
			atai = {
				Size = NumberSequence.new(5, 2.2),
				Transparency = NumberSequence.new(0.05, 1),
				Lifetime = NumberRange.new(0.35, 0.65),
				Speed = NumberRange.new(10, 34),
				SpreadAngle = Vector2.new(8, 8),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local hashira = ArashiBuhin.ten(ba, 0, 0, 1, 0)
	for index = 1, HASHIRA do
		local kakudo = index * math.pi * 2 / HASHIRA
		local x, z = math.cos(kakudo) * (ba.hankei - 2.5), math.sin(kakudo) * (ba.hankei - 2.5)
		table.insert(ba.shigoto, function()
			hashira[index] = Vector3.new(x, ba.jimen(ba.moto.X + x, ba.moto.Z + z) - ba.moto.Y, z)
		end)
	end
	local shimeta = false
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		uzu(t, naka)
		local mieru = t >= ba.jikoku[1] - 0.3 and t < ba.saigo + 0.15
		for index, item in fuda do
			if not mieru then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local ude, ban = (index - 1) % UDE, (index - 1) // UDE + 1
			local u = ban / UDE_FUDA
			local kakudo = ude * math.pi * 2 / UDE + t * UDE_HAYASA - UDE_OKURE * u
			local r = (ba.hankei - 2) * u
			local ichi = naka
				+ Vector3.new(math.cos(kakudo) * r, 2.2 + 0.5 * math.sin(t * 11 + index), math.sin(kakudo) * r)
			local okisa = UDE_OKISA[1] + (UDE_OKISA[2] - UDE_OKISA[1]) * u
			ArashiDogu.fudaWoOku(dogu, item, ichi, okisa, 0.05, 0)
		end
		if not shimeta and t >= ba.saigo then
			shimeta = true
			if t < ba.saigo + 0.3 then
				for _, ten in hashira do
					funki.deru(naka + ten)
				end
			end
		end
		funki.susumeru()
	end)
end

-- 締めの衝撃の輪（鎖が円の縁で爆ぜる）
local function atari(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	if ban < kazu then
		return
	end
	local naka = Vector3.new(bamen.root.Position.X, bamen.ashimoto + 0.25, bamen.root.Position.Z)
	dogu.hirogaruWa(bamen.def, CFrame.new(naka), bamen.hankei, dogu.iroOf(bamen.def.Iro), 1, 0.1)
	dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
end

return { KarmaArashi = { hajime = hajime, atari = atari } } :: { [string]: KataEgakuDogu.Egakite }
