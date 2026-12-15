--!strict
-- 咲耶の乱舞（SakuyaRanbu。全方位の手裏剣。#552）に重ねる見た目。飛ぶ手裏剣は前のまま、その後ろで桜吹雪が円いっぱいに渦を巻いて
-- 舞い上がり、投げるたびに花びらが手裏剣を追って外へ散る。締めは桜の花が大きく開いて抜ける

local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

local MOMO = Color3.fromRGB(255, 205, 224)
local KOI = Color3.fromRGB(255, 165, 200)
-- 締めで開く桜の花の数と大きさ、開いて抜ける秒
local HANA = 12
local HANA_OKISA = { 2, 5.5 }
local HANA_BYO = 0.7

local function sou(
	hankei: number,
	takasa: number,
	hayasa: number,
	rate: number,
	okisa: number,
	iro: Color3
): ArashiBuhin.Sou
	return {
		hankei = hankei,
		takasa = takasa,
		shita = 0.5,
		hayasa = hayasa,
		rate = rate,
		tame = 0.15,
		e = ArashiDogu.HANABIRA,
		atai = {
			Color = ColorSequence.new(iro),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, okisa * 0.4),
				NumberSequenceKeypoint.new(0.2, okisa),
				NumberSequenceKeypoint.new(1, okisa * 0.8),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(0.75, 0.05),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Lifetime = NumberRange.new(0.6, 1.1),
			Speed = NumberRange.new(2, 7),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-220, 220),
		},
	}
end

-- 投げるたびに散る花びらの元（個体の見た目 → 粒の元）
local chiruOf: { [KataEgakuDogu.Jotai]: { ParticleEmitter } } = setmetatable({}, { __mode = "k" }) :: any

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local uzu = ArashiBuhin.uzu(ba, {
		sou(0.42, 8, math.rad(260), 34, 0.9, MOMO),
		sou(0.74, 7, math.rad(190), 60, 1.1, KOI),
		sou(0.97, 6, math.rad(130), 80, 1.25, MOMO),
	}, ba.jikoku[1] - 0.3, ba.saigo + 0.15)
	local chiru: { ParticleEmitter } = {}
	chiruOf[bamen.jotai] = chiru
	local mune: Part? = nil
	table.insert(ba.shigoto, function()
		local dai = ArashiBuhin.oki(ba, Vector3.one)
		mune = dai
		for index, iro in { MOMO, KOI } do
			chiru[index] = ArashiDogu.tsubu(dai, {
				Color = ColorSequence.new(iro),
				Size = NumberSequence.new(0.7, 1.3),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.7, 0.1),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(0.45, 0.8),
				Speed = NumberRange.new(14, 25),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(20, 180),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-300, 300),
			}, ArashiDogu.HANABIRA)
		end
	end)
	local hana = ArashiBuhin.fudaList(ba, ArashiDogu.HANABIRA, HANA, function(): number
		return 4
	end, function(index: number): Color3
		return if index % 2 == 0 then MOMO else KOI
	end)
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		uzu(t, naka)
		if mune then
			mune.Position = naka + Vector3.new(0, 4, 0)
		end
		local u = (t - ba.saigo) / HANA_BYO
		for index, item in hana do
			if u <= 0 or u >= 1 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local susumi = 1 - (1 - u) ^ 2.4
			local kakudo = index * math.pi * 2 / HANA + susumi * 1.1
			local r = 2 + (ba.hankei - 4) * susumi * (0.65 + 0.35 * baratsuki(index, 1))
			local ichi = naka + Vector3.new(math.cos(kakudo) * r, 3 + 4 * u * baratsuki(index, 2), math.sin(kakudo) * r)
			local okisa = HANA_OKISA[1] + (HANA_OKISA[2] - HANA_OKISA[1]) * susumi
			ArashiDogu.fudaWoOku(dogu, item, ichi, okisa, math.clamp((u - 0.6) / 0.4, 0, 1), t * 160 + index * 40)
		end
	end)
end

local function atari(_dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	for _, tsubu in chiruOf[bamen.jotai] or {} do
		tsubu:Emit(if ban < kazu then 16 else 34)
	end
end

return { SakuyaArashi = { hajime = hajime, atari = atari } } :: { [string]: KataEgakuDogu.Egakite }
