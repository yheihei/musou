--!strict
-- 凪紗の乱舞（NagisaRanbu。影分身・巻物乱舞。#552）に重ねる見た目。分身と体の周りの帯は前のまま、巨大な巻物が円の縁から向かいの縁へ
-- 一気に広がり、当たりごとに向きを変えて交差する。締めは巻物が中心から八方へ走って地面へ叩き付けられる。
-- 上へ巻き上がるイチヤの文字とは、横へ広がる 1 枚の紙面で分ける

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 当たり 1 回ぶんに広がる巻物の数、当たりちょうどの割合、締めに八方へ走る数、使い回す巻物の数
local KAZU = { 3 }
local CHOUDO = 0.4
local SHIME = 8
local OBI = 10
-- 紙の幅（スタッド）、絵 1 枚ぶんの長さ、高さ（下・上）
local HABA = 2.6
local E_NAGASA = 10.4
local TAKASA = { 1.6, 6 }
-- 広がりきる秒、張って残る秒、巻き取られて消える秒
local HIROGARU = 0.16
local NOKORU = 0.22
local KIERU = 0.22

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local ochi = Arashi.ochiOf(ba.jikoku, KAZU, CHOUDO, SHIME)
	table.sort(ochi, function(a, b)
		return a.at < b.at
	end)
	type Obi = { beam: Beam, a: Attachment, b: Attachment, toumei: number }
	local list: { Obi } = {}
	for index = 1, OBI do
		table.insert(ba.shigoto, function()
			local a = Instance.new("Attachment")
			a.Parent = ba.dai
			local b = Instance.new("Attachment")
			b.Parent = ba.dai
			local beam = Instance.new("Beam")
			beam.Attachment0 = a
			beam.Attachment1 = b
			-- 紙の面をいつも画面へ向ける（字の面が見える）
			beam.FaceCamera = true
			beam.Texture = ArashiDogu.KAMI
			beam.TextureMode = Enum.TextureMode.Static
			beam.TextureLength = E_NAGASA
			beam.TextureSpeed = 0
			beam.LightEmission = 0
			beam.LightInfluence = 0.25
			beam.Segments = 14
			beam.Width0, beam.Width1 = HABA, HABA
			beam.Enabled = false
			beam.Parent = ba.dai
			table.insert(ba.kesuList, beam)
			table.insert(ba.kesuList, a)
			table.insert(ba.kesuList, b)
			list[index] = { beam = beam, a = a, b = b, toumei = -1 }
		end)
	end
	local kami = ArashiBuhin.funki(ba, 12, {
		{
			kazu = 6,
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = ColorSequence.new(dogu.iroOf(bamen.def.Iro), dogu.iroOf(bamen.def.Iro2)),
				LightEmission = 0.8,
				Size = NumberSequence.new(1, 0),
				Lifetime = NumberRange.new(0.25, 0.5),
				Speed = NumberRange.new(6, 16),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
		{
			kazu = 3,
			atai = {
				Texture = dogu.KEMURI,
				Color = ColorSequence.new(Color3.fromRGB(214, 226, 236)),
				Size = NumberSequence.new(1.4, 3.6),
				Transparency = NumberSequence.new(0.45, 1),
				Lifetime = NumberRange.new(0.3, 0.6),
				Speed = NumberRange.new(3, 9),
				SpreadAngle = Vector2.new(75, 75),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local tataita = false
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local hajimeta = 0
		for index, one in ochi do
			-- 当たりの時刻に広がりきるよう、少し前から走り出す
			if t >= one.at - HIROGARU then
				hajimeta = index
			end
		end
		for index, obi in list do
			local ban = hajimeta - (hajimeta - index) % OBI
			local one = if ban >= 1 then ochi[ban] else nil
			local u = if one then t - one.at + HIROGARU else math.huge
			if not one or u >= HIROGARU + NOKORU + KIERU then
				if obi.beam.Enabled then
					obi.beam.Enabled = false
				end
				continue
			end
			local shime = one.ban == #ba.jikoku
			local r = ba.hankei - 0.8
			local nobi = 1 - (1 - math.clamp(u / HIROGARU, 0, 1)) ^ 2
			local maki = math.clamp((u - HIROGARU - NOKORU) / KIERU, 0, 1)
			local a: Vector3, b: Vector3
			if shime then
				-- 中心から八方へ。高い所から地面へ叩き付ける
				local kakudo = ban * math.pi * 2 / SHIME
				local saki = Vector3.new(math.cos(kakudo) * r, 0, math.sin(kakudo) * r)
				local ochiru = 7 * (1 - nobi)
				a = naka + Vector3.new(0, 1.3 + ochiru, 0) + saki * 0.08
				b = naka + Vector3.new(0, 1.2 + ochiru * 1.4, 0) + saki
			else
				-- 縁から向かいの縁へ。向きは当たりごとに大きく変わり、中心の少し横を通る
				local kakudo = ban * 2.399963
				local yoko = (baratsuki(ban, 1) - 0.5) * r * 1.1
				local mae = Vector3.new(math.cos(kakudo), 0, math.sin(kakudo))
				local migi = Vector3.new(-mae.Z, 0, mae.X)
				local han = math.sqrt(math.max(r * r - yoko * yoko, 1))
				a = naka
					+ migi * yoko
					- mae * han
					+ Vector3.new(0, TAKASA[1] + (TAKASA[2] - TAKASA[1]) * baratsuki(ban, 2), 0)
				b = naka
					+ migi * yoko
					+ mae * han
					+ Vector3.new(0, TAKASA[1] + (TAKASA[2] - TAKASA[1]) * baratsuki(ban, 3), 0)
			end
			local saki = a:Lerp(b, math.max(nobi, 0.02))
			local moto = a:Lerp(b, maki * 0.98)
			obi.a.WorldPosition = moto
			obi.b.WorldPosition = saki
			-- 波打つ紙のたわみ
			local naname = saki - moto
			if naname.Magnitude > 0.2 then
				local tawami = math.sin(t * 13 + ban * 2) * (if shime then 0.12 else 0.35)
				obi.a.WorldAxis = (naname.Unit + Vector3.new(0, tawami, 0)).Unit
				obi.b.WorldAxis = (naname.Unit + Vector3.new(0, tawami, 0)).Unit
				obi.beam.CurveSize0 = naname.Magnitude * 0.33
				obi.beam.CurveSize1 = naname.Magnitude * 0.33
			end
			if not obi.beam.Enabled then
				obi.beam.Enabled = true
			end
			-- 操作キャラの手前を横切る紙は透かす
			local toumei = math.max(maki, 0.75 * dogu.temaeOf((moto + saki) / 2, 2.5))
			if math.abs(toumei - obi.toumei) > 0.04 then
				obi.toumei = toumei
				obi.beam.Transparency = NumberSequence.new(toumei)
			end
		end
		if not tataita and t >= ba.saigo then
			tataita = true
			if t < ba.saigo + 0.3 then
				for index = 1, SHIME * 2 do
					local kakudo = index * math.pi / SHIME
					local r = ba.hankei * (if index % 2 == 0 then 0.85 else 0.45)
					kami.deru(naka + Vector3.new(math.cos(kakudo) * r, 0.3, math.sin(kakudo) * r))
				end
			end
		end
		kami.susumeru()
	end)
end

return { NagisaArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
