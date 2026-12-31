--!strict
-- 棘の花（#696。種類 TogeBana）。体の近くから外へ、順に咲く当たりの見た目。人物によらず、型の判定のうち「中が空いていない輪
-- （Ring の Inner が 0）」の 1 つずつを花 1 輪として描く。中の空いた輪は受け持たないので、ほかの種類（HanaUzu など）と 1 つの型に
-- 重ねられる（Kind と Kasane。令の #697）。
--
-- - 予兆の間（判定の YochoMae）: 前に咲いた一番近い花から蔓が地面を這って届き、そこに棘の蕾が立つ。咲く直前に蕾が明るくなる
-- - 当たり: 蕾が開いて、棘が判定の半径まで伸び、ちぎれた花びらが散る。すぐ縮んで消える（咲いた所に当たりは残らない）
-- - 花の無い所には何も描かない（道が見えるように）。色はこの描き手の値で、型の Enshutsu の Iro は読まない（ほかの種類と重ねても
--   同じ色で出る）
-- - 棘は筆の一筆の絵（KataKazari の HITO_YAIBA）の帯。部品は 1 輪に台 1 つと芯 1 つ、蔓に 1 つ

local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- アザミの紫。棘の先・棘の根もと・芯・蔓
local SAKI = Color3.fromRGB(226, 158, 255)
local NEMOTO = Color3.fromRGB(104, 36, 168)
local SHIN = Color3.fromRGB(196, 92, 240)
local TSURU = Color3.fromRGB(74, 30, 104)
-- 棘。外の輪は寝かせて判定の縁まで、内の輪は立てる。仰ぐ角度（度）と、判定の半径に対する長さと幅
local SOTO = { kazu = 6, kaku = 20, nagasa = 1, haba = 0.42 }
local UCHI = { kazu = 3, kaku = 62, nagasa = 0.95, haba = 0.36 }
-- 蕾の時の仰ぐ角度と、開いた時に対する長さ
local TSUBOMI_KAKU = 84
local TSUBOMI_NAGASA = 0.62
-- 蕾の育つ秒の割合（予兆の秒に対する。前の割合で蔓が届き、その後に蕾が立つ）と、明るくなる秒、開く秒
local TSURU_MADE = 0.42
local HIKARU = 0.28
local HIRAKU = 0.09
-- 咲いてから開いたままの秒と、しぼむ秒
local SAITA = 0.16
local SHIBOMU = 0.3
-- 透明度: 蕾・咲いた時
local TSUBOMI_TOUMEI = 0.3
-- 散る花びら（KataKazari の CHIGIRE）の台の数と、1 輪で散る数
local CHIRU_DAI = 6
local CHIRU_KAZU = 12
-- 体の向きが決まるまで、花の置き場を今の体に合わせ続ける秒
local KIMARU = 0.25

type Toge = { beam: Beam, saki: Attachment, yoko: number, kaku: number, nagasa: number, haba: number }
type Hana = {
	-- 体の向きから見た置き場（右が正の度と、前への離れ）と判定の半径
	yaw: number,
	mae: number,
	hankei: number,
	-- 咲く時刻と、予兆の出る時刻（型を出し始めてからの秒）
	at: number,
	deru: number,
	-- 蔓の来る花の番号（無ければ体から）
	oya: number?,
	ichi: Vector3?,
	dai: Part?,
	shin: Part?,
	toge: { Toge },
	tsuru: KataKazari.Obi?,
	toumei: number,
	saita: boolean,
	kieta: boolean,
}

-- 受け持つ判定（中の空いていない輪）の花の並び。咲く順
local function hanaOf(bamen: Bamen): { Hana }
	local list: { Hana } = {}
	for _, hit in bamen.timeline.Hits or {} do
		local shape = hit.Shape
		if shape.Kind ~= "Ring" or (shape.Inner or 0) > 0 then
			continue
		end
		local at = bamen.timeline.Startup + (hit.Delay or 0)
		local yocho = hit.YochoMae or bamen.timeline.Startup
		table.insert(list, {
			yaw = hit.Yaw or 0,
			mae = hit.Mae or 0,
			hankei = shape.Radius or 0,
			at = at,
			deru = math.max(at - yocho, 0),
			oya = nil,
			ichi = nil,
			dai = nil,
			shin = nil,
			toge = {},
			tsuru = nil,
			toumei = 1,
			saita = false,
			kieta = false,
		})
	end
	table.sort(list, function(a: Hana, b: Hana)
		return a.at < b.at
	end)
	local function tenOf(hana: Hana): Vector3
		local kaku = math.rad(hana.yaw)
		return Vector3.new(math.sin(kaku) * hana.mae, 0, -math.cos(kaku) * hana.mae)
	end
	for index, hana in list do
		local chikai = math.huge
		for ban, mae in list do
			local kyori = (tenOf(mae) - tenOf(hana)).Magnitude
			if mae.at < hana.at - 0.01 and kyori < chikai then
				chikai = kyori
				list[index].oya = ban
			end
		end
	end
	return list
end

local function togeWo(dai: Part, yoko: number, wa: { kazu: number, kaku: number, nagasa: number, haba: number }): Toge
	local moto = Instance.new("Attachment")
	moto.Parent = dai
	local saki = Instance.new("Attachment")
	saki.Parent = dai
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Texture = KataKazari.E.HITO_YAIBA
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(NEMOTO, SAKI)
	beam.LightEmission = 0.35
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = dai
	return { beam = beam, saki = saki, yoko = yoko, kaku = wa.kaku, nagasa = wa.nagasa, haba = wa.haba }
end

-- 花の形を書く。hiraki は 0 が蕾・1 が満開、ookisa は大きさの割合、toumei は透明度、akarusa は光の足し込み
local function kaku(hana: Hana, hiraki: number, ookisa: number, toumei: number, akarusa: number)
	local kaeta = math.abs(toumei - hana.toumei) > 0.02
	for _, item in hana.toge do
		local aogi = math.rad(TSUBOMI_KAKU + (item.kaku - TSUBOMI_KAKU) * hiraki)
		local nagasa = hana.hankei * item.nagasa * (TSUBOMI_NAGASA + (1 - TSUBOMI_NAGASA) * hiraki) * ookisa
		item.saki.Position = Vector3.new(
			math.cos(item.yoko) * math.cos(aogi) * nagasa,
			math.sin(aogi) * nagasa,
			math.sin(item.yoko) * math.cos(aogi) * nagasa
		)
		local haba = hana.hankei * item.haba * ookisa
		item.beam.Width0 = haba
		item.beam.Width1 = haba * 0.5
		if kaeta then
			item.beam.Transparency = NumberSequence.new(toumei)
		end
		item.beam.LightEmission = akarusa
	end
	local shin = hana.shin
	if shin then
		shin.Size = Vector3.one * math.max(hana.hankei * (0.3 + 0.14 * hiraki) * ookisa, 0.05)
		if kaeta then
			shin.Transparency = toumei
		end
	end
	if kaeta then
		hana.toumei = toumei
	end
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local list = hanaOf(bamen)
	for index, hana in list do
		table.insert(ba.shigoto, function()
			local dai = ArashiBuhin.oki(ba, Vector3.one * 0.2)
			hana.dai = dai
			local shin = dogu.buhin(Vector3.one * 0.1, SHIN, 1)
			shin.Shape = Enum.PartType.Ball
			table.insert(ba.kesuList, shin)
			hana.shin = shin
			for _, wa in { SOTO, UCHI } do
				for ban = 1, wa.kazu do
					-- 花ごとに向きを少しずつ回し、同じ形が並んで見えないようにする
					local yoko = (ban + index * 0.37) / wa.kazu * math.pi * 2
					table.insert(hana.toge, togeWo(dai, yoko, wa))
				end
			end
		end)
	end
	local chiru = ArashiBuhin.funki(ba, CHIRU_DAI, {
		{
			atai = {
				Color = ColorSequence.new(SAKI, SHIN),
				LightEmission = 0.3,
				Size = NumberSequence.new(1.1, 0.4),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.6, 0.15),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(0.35, 0.7),
				Speed = NumberRange.new(9, 20),
				SpreadAngle = Vector2.new(65, 65),
				Acceleration = Vector3.new(0, -34, 0),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-260, 260),
			},
			e = { image = KataKazari.E.CHIGIRE, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 },
			kazu = CHIRU_KAZU,
		},
	})
	-- 置き場の中心と向き。始めの KIMARU 秒の間は体に合わせ、その後は動かさない（判定も、型を出し始めた時の向きで出る）
	local base = CFrame.identity
	local saigo, soto = 0, 0
	for _, hana in list do
		saigo = math.max(saigo, hana.at)
		soto = math.max(soto, hana.mae + hana.hankei)
	end
	local shimeta = false
	local function ichiOf(hana: Hana): Vector3
		local ichi = (base * CFrame.Angles(0, -math.rad(hana.yaw), 0) * CFrame.new(0, 0, -hana.mae)).Position
		return Vector3.new(ichi.X, ba.jimen(ichi.X, ichi.Z), ichi.Z)
	end
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		if t <= KIMARU or base == CFrame.identity then
			local look = bamen.root.CFrame.LookVector
			local muki = Vector3.new(look.X, 0, look.Z)
			base = CFrame.lookAt(naka, naka + (if muki.Magnitude > 0.01 then muki else -Vector3.zAxis))
		end
		for _, hana in list do
			local dai = hana.dai
			if not dai or t < hana.deru or hana.kieta then
				continue
			end
			-- しぼみきった後も 1 度は描いて、透明にしてから止める（コマが飛んでも地面に残さない）
			hana.kieta = t >= hana.at + SAITA + SHIBOMU
			local ichi = hana.ichi
			if not ichi then
				local koko = ichiOf(hana)
				ichi = koko
				hana.ichi = koko
				dai.CFrame = CFrame.new(koko + Vector3.new(0, 0.1, 0))
				if hana.shin then
					hana.shin.Position = koko + Vector3.new(0, hana.hankei * 0.16, 0)
				end
				-- 蔓は、前に咲く一番近い花（体の近くの花なら体）から
				local oya = if hana.oya then list[hana.oya] else nil
				local kara = if oya then oya.ichi or ichiOf(oya) else base.Position
				if (koko - kara).Magnitude > 1 then
					local haba = hana.hankei * 0.42
					local obi =
						KataKazari.jimenObi(dogu, kara, koko, haba, haba * 0.7, 0.2, KataKazari.E.HITO_OMOI, TSURU, 0)
					hana.tsuru = obi
					table.insert(ba.kesuList, obi.dai)
				end
			end
			-- 予兆の間: 蔓が這い、蕾が立つ
			local yocho = math.max(hana.at - hana.deru, 0.05)
			local u = (t - hana.deru) / yocho
			local usui = math.clamp((t - hana.at - SAITA) / SHIBOMU, 0, 1)
			if hana.tsuru then
				KataKazari.obiWoMiseru(hana.tsuru, math.clamp(u / TSURU_MADE, 0, 1), 0.15 + 0.85 * usui)
			end
			local temae = dogu.temaeOf(ichi, hana.hankei * 0.8) * 0.55
			if t < hana.at then
				local sodachi = math.clamp((u - TSURU_MADE * 0.7) / (1 - TSURU_MADE * 0.7), 0, 1)
				if sodachi <= 0 then
					continue
				end
				local hikari = math.clamp((t - hana.at + HIKARU) / HIKARU, 0, 1)
				-- 咲く直前に、ふくらんで震える
				local furue = 1 + 0.07 * hikari * math.sin(t * 60)
				local toumei = TSUBOMI_TOUMEI * (1 - hikari)
				kaku(hana, 0.1 * hikari, (1 - (1 - sodachi) ^ 2) * furue, math.max(toumei, temae), 0.2 + 0.6 * hikari)
				continue
			end
			if not hana.saita and not hana.kieta then
				hana.saita = true
				chiru.deru(ichi + Vector3.new(0, 0.8, 0), hana.hankei / 3.6)
			end
			local hiraki = 1 - (1 - math.clamp((t - hana.at) / HIRAKU, 0, 1)) ^ 2
			kaku(hana, hiraki, 1 - 0.45 * usui * usui, 1 - (1 - temae) * (1 - usui), 0.8 - 0.5 * usui)
		end
		chiru.susumeru()
		if not shimeta and t >= saigo then
			shimeta = true
			dogu.shime(bamen.def, base.Position, soto)
		end
	end)
end

return { TogeBana = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
