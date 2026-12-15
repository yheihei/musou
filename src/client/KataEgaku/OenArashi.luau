--!strict
-- おえんの乱舞（OenIto。糸脈・千筋。#552）に重ねる見た目。地面の糸の網は前のまま、円の縁から縁へ光る糸が宙を何重にも渡って張り詰め、
-- 1 回目の当たり（引き寄せ）で金にひらめいて中心へ引き絞られ、2 回目で切れて跳ね、糸くずが舞う。見せるのは糸の張力

local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 宙の糸の数、太さ（張る間・引き絞った時）、高さ（下・上）、切れて消える秒
local ITO = 40
local HABA = { 0.1, 0.26 }
local TAKASA = { 0.8, 8 }
local KIRERU = 0.4

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local def = bamen.def
	local shiro, kin = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local hiku = ba.jikoku[1]
	type Ito = {
		beam: Beam,
		a: Attachment,
		b: Attachment,
		kakudoA: number,
		kakudoB: number,
		ya: number,
		yb: number,
		haru: number,
	}
	local list: { Ito } = {}
	for index = 1, ITO do
		table.insert(ba.shigoto, function()
			local a = Instance.new("Attachment")
			a.Parent = ba.dai
			local b = Instance.new("Attachment")
			b.Parent = ba.dai
			local beam = Instance.new("Beam")
			beam.Attachment0 = a
			beam.Attachment1 = b
			beam.FaceCamera = true
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Segments = 8
			beam.Color = ColorSequence.new(shiro)
			beam.Width0, beam.Width1 = HABA[1], HABA[1]
			beam.Transparency = NumberSequence.new(0.15)
			beam.Enabled = false
			beam.Parent = ba.dai
			table.insert(ba.kesuList, beam)
			table.insert(ba.kesuList, a)
			table.insert(ba.kesuList, b)
			local kakudo = index * 2.399963
			table.insert(list, {
				beam = beam,
				a = a,
				b = b,
				kakudoA = kakudo,
				-- 向かいの縁へ。真ん中ばかり通らないようずらす
				kakudoB = kakudo + math.pi + (baratsuki(index, 1) - 0.5) * 1.9,
				ya = TAKASA[1] + (TAKASA[2] - TAKASA[1]) * baratsuki(index, 2),
				yb = TAKASA[1] + (TAKASA[2] - TAKASA[1]) * baratsuki(index, 3),
				-- 張られる時刻（溜めの 3 割から 9 割にかけて 1 本ずつ）
				haru = hiku * (0.3 + 0.6 * index / ITO),
			})
		end)
	end
	local kuzu = ArashiBuhin.funki(ba, 12, {
		{
			kazu = 8,
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = ColorSequence.new(shiro, kin),
				LightEmission = 1,
				-- 細長い糸くず
				Squash = NumberSequence.new(1.6),
				Size = NumberSequence.new(0.7, 0.2),
				Lifetime = NumberRange.new(0.4, 0.9),
				Speed = NumberRange.new(6, 20),
				SpreadAngle = Vector2.new(60, 60),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-300, 300),
				Acceleration = Vector3.new(0, -16, 0),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local kuzuTen = ArashiBuhin.ten(ba, 22, 1, ba.hankei - 2, 10)
	local kireta = false
	local kinta = false
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local r = ba.hankei - 0.6
		-- 引き絞り: 1 回目の当たりで、宙の糸の真ん中が中心へ寄る（縁は円いっぱいのまま）
		local shibori = math.clamp((t - hiku) / 0.1, 0, 1)
		local kire = math.clamp((t - ba.saigo) / KIRERU, 0, 1)
		if not kinta and t >= hiku then
			kinta = true
			for _, ito in list do
				ito.beam.Color = ColorSequence.new(kin, shiro)
				ito.beam.Width0, ito.beam.Width1 = HABA[2], HABA[2]
			end
		end
		for index, ito in list do
			if t < ito.haru or kire >= 1 then
				ito.beam.Enabled = false
				continue
			end
			ito.beam.Enabled = true
			local a = naka + Vector3.new(math.cos(ito.kakudoA) * r, ito.ya, math.sin(ito.kakudoA) * r)
			local b = naka + Vector3.new(math.cos(ito.kakudoB) * r, ito.yb, math.sin(ito.kakudoB) * r)
			-- 張る: 縁から向かいへ走る
			local nobi = math.clamp((t - ito.haru) / 0.12, 0, 1)
			if kire > 0 then
				-- 切れた糸は、片方の縁へ跳ねて縮む
				a = a:Lerp(b, 1 - (1 - kire) ^ 2) + Vector3.new(0, 3 * math.sin(kire * math.pi), 0)
			end
			ito.a.WorldPosition = a
			ito.b.WorldPosition = a:Lerp(b, nobi)
			-- 糸のたわみ（取り付け点の X の向きへ曲がる）。張った直後と、引き絞った時に震える
			local naname = b - a
			if naname.Magnitude > 0.1 then
				local furue = math.sin(t * 70 + index) * (0.5 * (1 - nobi) + 0.35 * shibori * (1 - kire))
				local uchi = (naka + Vector3.new(0, 3.2, 0) - (a + b) / 2) * 0.9 * shibori * (1 - kire)
				local mae = naname.Unit * naname.Magnitude / 3 + uchi + Vector3.new(0, furue, 0)
				local ato = naname.Unit * naname.Magnitude / 3 - uchi - Vector3.new(0, furue, 0)
				ito.a.WorldAxis = mae.Unit
				ito.b.WorldAxis = ato.Unit
				ito.beam.CurveSize0 = mae.Magnitude * nobi
				ito.beam.CurveSize1 = ato.Magnitude * nobi
			end
			if kire > 0 then
				ito.beam.Transparency = NumberSequence.new(0.15 + 0.85 * kire)
			end
		end
		if not kireta and t >= ba.saigo then
			kireta = true
			if t < ba.saigo + 0.3 then
				for index, ten in kuzuTen do
					kuzu.deru(naka + ten + Vector3.new(0, 1 + 4 * baratsuki(index, 1), 0))
				end
			end
		end
		kuzu.susumeru()
	end)
end

return { OenArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
