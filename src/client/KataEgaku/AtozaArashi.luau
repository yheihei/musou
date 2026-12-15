--!strict
-- アトザの逢魔刻（AtozaOmagatoki。中心から外周へ走る衝撃の輪 1 回。#552）の見た目。夕闇（OmagatokiMitame）と波の輪はそのまま、
-- 波の先頭と一緒に赤黒い炎の壁が外へ走り、通った跡の地面に鬼火の海が残る。波より先には攻撃らしい絵を出さない（避ける時を読ませる）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 炎の壁の札の数と大きさ（内・外）、跡の鬼火の点の数と、残る秒
local KABE = 40
local KABE_OKISA = { 5, 12 }
local ATO = 100

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local utsu = ba.jikoku[1]
	local byo = math.max(bamen.namiByo, 0.1)
	local tame = ArashiBuhin.uzu(ba, {
		{
			hankei = 0.22,
			takasa = 3,
			shita = 0.3,
			hayasa = math.rad(120),
			rate = 26,
			tame = 1,
			e = ArashiDogu.HONOO_KUROAKA,
			atai = {
				Size = NumberSequence.new(0.8, 2.4),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.3, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(0.6, 1),
				Speed = NumberRange.new(3, 7),
			},
		},
	}, utsu, utsu)
	local kabe = ArashiBuhin.fudaList(ba, ArashiDogu.HONOO_KUROAKA, KABE, function(index: number): number
		return ({ 4, 1, 3 })[index % 3 + 1]
	end)
	local funki = ArashiBuhin.funki(ba, 30, {
		{
			e = ArashiDogu.HONOO_KUROAKA,
			kazu = 3,
			atai = {
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 3.4),
					NumberSequenceKeypoint.new(0.3, 2.4),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.05),
					NumberSequenceKeypoint.new(0.6, 0.25),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(0.6, 1.3),
				Speed = NumberRange.new(0.5, 4),
				SpreadAngle = Vector2.new(50, 50),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	-- 跡の点は、波の届く順（内から外）に並べる
	local ato: { { x: number, z: number, r: number, y: number } } = {}
	for index = 1, ATO do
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
	local tsugi = 1
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		tame(t, naka)
		local u = (t - utsu) / byo
		local r = ba.hankei * math.clamp(u, 0, 1)
		for index, item in kabe do
			if u < 0 or u > 1.25 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local kakudo = index * math.pi * 2 / KABE
			local okisa = (KABE_OKISA[1] + (KABE_OKISA[2] - KABE_OKISA[1]) * math.min(u, 1))
				* (0.8 + 0.4 * baratsuki(index, 1))
			-- 壁は波の先頭の少し内側。揺らぎながら走る
			local kyori = math.max(r - 1 - 1.5 * baratsuki(index, 2), 0.5)
			local ichi = naka
				+ Vector3.new(
					math.cos(kakudo) * kyori,
					okisa * 0.36 + 0.4 * math.sin(t * 17 + index * 2),
					math.sin(kakudo) * kyori
				)
			ArashiDogu.fudaWoOku(dogu, item, ichi, okisa, math.clamp((u - 0.92) / 0.33, 0, 1), 0)
		end
		while ato[tsugi] and u > 0 and ato[tsugi].r < r - 1.5 do
			local item = ato[tsugi]
			tsugi += 1
			funki.deru(naka + Vector3.new(item.x, item.y, item.z))
		end
		funki.susumeru()
	end)
end

local function atari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
end

return { AtozaArashi = { hajime = hajime, atari = atari } } :: { [string]: KataEgakuDogu.Egakite }
