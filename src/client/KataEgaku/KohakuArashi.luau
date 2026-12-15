--!strict
-- 狐白の乱舞（KohakuRanbu。回りながら斬る。#552）に重ねる見た目。刀の軌跡と斬撃の弧は前のまま、円の至る所で空間を切り裂く長い
-- 三日月の刃の光が、向きを変えながら一瞬ずつ走る。締めは円いっぱいの十文字

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 当たり 1 回ぶんの数と、当たりちょうどに走る割合、締めに一斉に走る数、使い回す札の数
local KAZU = { 13 }
local CHOUDO = 0.5
local SHIME = 14
local FUDA = 30
-- 1 本が走って消える秒と、大きさ
local BYO = 0.28
local OKISA = { 8, 15 }
-- 十文字の秒
local JUJI_BYO = 0.6

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local ochi = Arashi.ochiOf(ba.jikoku, KAZU, CHOUDO, SHIME)
	table.sort(ochi, function(a, b)
		return a.at < b.at
	end)
	local ten = ArashiBuhin.ten(ba, #ochi, 2.5, ba.hankei - 3, 0)
	local fuda = ArashiBuhin.fudaList(ba, ArashiDogu.ZAN, FUDA, function(index: number): number
		return index
	end)
	-- 十文字（真っ直ぐな一閃の絵を 2 枚、直角に）
	local juji = ArashiBuhin.fudaList(ba, ArashiDogu.ZAN, 2, function(): number
		return 3
	end)
	local hi = ArashiBuhin.funki(ba, 10, {
		{
			kazu = 5,
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = ColorSequence.new(Color3.new(1, 1, 1), dogu.iroOf(bamen.def.Iro2)),
				LightEmission = 1,
				Size = NumberSequence.new(0.8, 0),
				Lifetime = NumberRange.new(0.2, 0.4),
				Speed = NumberRange.new(8, 18),
				SpreadAngle = Vector2.new(180, 180),
			},
		},
	})
	local hajimeta = 0
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		while ochi[hajimeta + 1] and t >= ochi[hajimeta + 1].at - 0.03 do
			hajimeta += 1
			if t < ochi[hajimeta].at + 0.2 then
				hi.deru(naka + ten[hajimeta] + Vector3.new(0, 2.5, 0))
			end
		end
		hi.susumeru()
		for index, item in fuda do
			-- この札が受け持つ、いちばん新しい一閃
			local ban = hajimeta - (hajimeta - index) % FUDA
			local one = if ban >= 1 then ochi[ban] else nil
			local u = if one then (t - one.at + 0.03) / BYO else 1
			if not one or u >= 1 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local a = baratsuki(ban, 1)
			local okisa = (OKISA[1] + (OKISA[2] - OKISA[1]) * a) * (0.55 + 0.45 * math.min(u / 0.3, 1))
			local ichi = naka + ten[ban] + Vector3.new(0, 2 + 2.6 * baratsuki(ban, 2), 0)
			ArashiDogu.fudaWoOku(dogu, item, ichi, okisa, math.clamp((u - 0.35) / 0.65, 0, 1), baratsuki(ban, 3) * 360)
		end
		local u = (t - ba.saigo) / JUJI_BYO
		for index, item in juji do
			local v = u - (index - 1) * 0.12
			if v <= 0 or v >= 1 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local okisa = ba.hankei * 2.1 * (0.5 + 0.5 * math.min(v / 0.2, 1))
			ArashiDogu.fudaWoOku(
				dogu,
				item,
				naka + Vector3.new(0, 4.5, 0),
				okisa,
				math.clamp((v - 0.4) / 0.6, 0, 1),
				(index - 1) * 90 + 8,
				true
			)
		end
	end)
end

return { KohakuArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
