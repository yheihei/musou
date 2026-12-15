--!strict
-- 岩爺の乱舞（GanziShikkoku。幻術 漆黒。#552）に重ねる見た目。体の闇と広がる輪は前のまま、地面から無数の闇の手が伸び上がって円を
-- 埋め、足もとで紫の炎が揺れる。締めで全部の手が一斉に握り潰し、沈んで消える

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 当たり 1 回ぶんの手の数、当たりちょうどに伸びる割合、締めの大きな手の数
local KAZU = { 14, 9 }
local CHOUDO = 0.55
local SHIME = 5
-- 手の大きさ（並・締め）、伸び上がる秒、握る秒、握った後に残る秒、沈む秒
local OKISA = { 3.6, 6.4 }
local OKISA_SHIME = 10
local NOBIRU = 0.13
local NIGIRU = 0.06
local NOKORU = 0.45
local SHIZUMU = 0.3
-- 拳のコマ
local KOBUSHI = 4

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local ochi = Arashi.ochiOf(ba.jikoku, KAZU, CHOUDO, SHIME)
	local ten = ArashiBuhin.ten(ba, #ochi, 3, ba.hankei - 1.5, 0)
	local fuda = ArashiBuhin.fudaList(ba, ArashiDogu.TE, #ochi, function(index: number): number
		return index % 3 + 1
	end)
	local honoo = ArashiBuhin.funki(ba, 16, {
		{
			e = ArashiDogu.HONOO_MURASAKI,
			kazu = 2,
			atai = {
				Size = NumberSequence.new(2.6, 1),
				Transparency = NumberSequence.new(0.1, 1),
				Lifetime = NumberRange.new(0.35, 0.7),
				Speed = NumberRange.new(2, 8),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
		{
			kazu = 2,
			atai = {
				Texture = dogu.KEMURI,
				Color = ColorSequence.new(dogu.iroOf(bamen.def.Iro2)),
				Size = NumberSequence.new(2, 5),
				Transparency = NumberSequence.new(0.35, 1),
				Lifetime = NumberRange.new(0.4, 0.8),
				Speed = NumberRange.new(2, 6),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local deta: { [number]: boolean } = {}
	local nigitta: { [number]: boolean } = {}
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		for index, one in ochi do
			local item = fuda[index]
			if not item then
				continue
			end
			-- 少し前から伸び始め、当たりの時刻に伸び切る
			local u = (t - one.at + NOBIRU) / NOBIRU
			local ato = t - ba.saigo - NIGIRU - NOKORU
			if u <= 0 or ato >= SHIZUMU then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local tokudai = one.ban == #ba.jikoku
			local okisa = if tokudai then OKISA_SHIME else OKISA[1] + (OKISA[2] - OKISA[1]) * baratsuki(index, 1)
			if not deta[index] then
				deta[index] = true
				if u < 3 then
					honoo.deru(naka + ten[index])
				end
			end
			if not nigitta[index] and t >= ba.saigo + NIGIRU then
				nigitta[index] = true
				ArashiDogu.komaWoKaeru(item.label, ArashiDogu.TE, KOBUSHI)
			end
			-- 行き過ぎて少し戻る
			local v = math.min(u, 1)
			local nobi = 1 - (1 - v) ^ 3 + 0.12 * math.sin(math.min(u, 2) * math.pi / 2) * (if u < 2 then 1 else 0)
			local shizumi = math.clamp(ato / SHIZUMU, 0, 1)
			local y = okisa * (-0.5 + 0.88 * nobi - 0.9 * shizumi * shizumi)
			ArashiDogu.fudaWoOku(
				dogu,
				item,
				naka + ten[index] + Vector3.new(0, y, 0),
				okisa,
				shizumi,
				math.sin(t * 3.2 + index * 1.7) * 9
			)
		end
		honoo.susumeru()
	end)
end

return { GanziArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
