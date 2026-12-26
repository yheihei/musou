--!strict
-- 景色（Keshiki.luau。空・光・霧・色・漂う粒）を、本人の画面にだけ当てる。出撃した区画の範囲の中にいる間はその区画の行、
-- 範囲の外（ロビーで待つメンバー・ロビーへ戻った後・誰も出撃していない間）はロビーの行（#338）。サーバーの Lighting は変えない。
--
-- - 区画は workspace の Attribute（Keshiki.KUKAKU_ATTRIBUTE。MinimapService が範囲の Minimap.CENTER・SIZE と一緒に書く）。
--   体がいる所の行は Keshiki.irubekiOf、行の切り替えは Keshiki.kirikaeOf が決める（ロビーも区画も同じ当て方で、ロビー専用の
--   処理は無い）。体が無い間（倒れて出直す間）は今のまま
-- - 当てる前の Lighting のプロパティと、Atmosphere・BloomEffect・SunRaysEffect・Terrain の Clouds の値を覚える。景色の行の
--   無い所（試験用ステージ）へ出たら、Kirikae 秒で戻してから元の値を書き戻す。無かった物と色の補正（Lighting.Keshiki）・
--   漂う粒（カメラの子の見えない箱）は、この画面で作って消す
-- - 別の行へ乗り換えるとき（ロビー ⇔ 戦場）は、乗り換える直前の画面の姿から、新しい行へ Kirikae 秒で寄せる（元の景色を
--   経由しない）。進みの状態（時間・段・勝ち）は始めに戻す（前の戦闘の朝日・残光を、ロビーと次の出撃へ持ち越さない）
-- - 夜明け前から朝日への進みは、戦闘の残り時間（StagePhase.DEADLINE_ATTRIBUTE）と勝ち（KetchakuEnshutsu の victory）から
--   決める。残り時間が消えた後（決着の後）は最後の値のまま。進みの元は区画の行で選ぶ（#341。Keshiki.susumiMotoOf）:
--   段で進む区画は、段階の目標の今の段（workspace の Attribute の Dankai.IMA_ATTRIBUTE）の進み。段が全部済んだ後・決着の
--   後（Attribute が空）は最後の段の進みのまま。新しい戦闘（残り時間の期限が替わる）で始めに戻す。ステージ ID では分けない
-- - 体がいる所の行が当たりきるまで（別の行を当てている・重みが 1 に届いていない間）、戦場へ出るときの暗転に待ってもらう
--   （AntenClient.matsu。#352。切り替わる途中の空と光を見せない。Keshiki.matsuKa）。景色の無い所へ出るときと、書くのを
--   止めている間は待たせない
-- - 行の欄 HokaEnkeiKakusu が true の間は、ほかの区画の遠景（<区画>.Enkei）をこの画面で隠す（#659）
-- - 画面が描かれていない間も値が進むよう Heartbeat で動かす。確かめるときは Lighting.Keshiki の Enabled と Attribute の
--   KeshikiKukaku（当てている行の名前）・KeshikiOmomi（入れ替えの重み）・KeshikiSusumi（進み）を読む
-- - 見た目の値を Studio で試すときは、Lighting の Attribute の KeshikiTomeru を true にすると、ここは書くのを止める
--   （その間に Lighting の値を手で変えて見比べ、決めた値を Config.luau の Keshiki 節へ写す）。行の途中の姿・勝った後の姿を
--   戦いを進めずに出すときは、Lighting の Attribute の KeshikiSusumiKotei（Keshiki.SUSUMI_KOTEI_ATTRIBUTE）に進み（0〜1）を
--   書く（#401。その進みの姿を出し続ける。天気は今の状態のまま掛かる。消すと今の進みへ戻る）
-- - 天気（#404。workspace の Attribute の Tenki.ATTRIBUTE。曇り・雨）は、出撃した区画の範囲の中にいる間だけ、行の姿に
--   変え方を掛けて当てる（Keshiki.tenkiSugataOf。前の天気の姿から今の天気の姿へ、切り替わった時刻からの経過で寄せるので、
--   全員の画面で同じ時に暗くなる）。景色の行の無い区画（試験用ステージ）でも、範囲の中なら元の景色に天気だけを掛け、
--   晴れに戻りきるか範囲を出たら元の値を書き戻す。晴れの間は今までと同じ値だけを書く。確かめるときは Lighting の
--   Attribute の KeshikiTenki（当てている天気。当てていなければ無い）と KeshikiTenkiOmomi（寄せた重み）を読む。
--   体が範囲の中か（hannai）は、雨の粒と音を出す TenkiController も読む

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Keshiki = require(ReplicatedStorage.Shared.Keshiki)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Tenki = require(ReplicatedStorage.Shared.Tenki)
local YamaEnkei = require(ReplicatedStorage.Shared.YamaEnkei)
local AntenClient = require(script.Parent.Parent.AntenClient)

local KeshikiController = {}

local NAME = "Keshiki"
-- これより小さい違いは書き直さない
local EPS = 1e-3

type Sugata = Keshiki.Sugata

type Moto = {
	sugata: Sugata,
	atmosphere: Atmosphere,
	bloom: BloomEffect,
	sunRays: SunRaysEffect,
	clouds: Clouds,
	-- この画面で作った物（区画を出たら消す）
	tsukutta: { Instance },
}

-- 今当てている行の名前（区画の名前かロビー。何も当てていなければ nil）と、その定義
local ima: string? = nil
local def: Keshiki.Def? = nil
local moto: Moto? = nil
local omomi = 0
-- 最後に画面へ当てた姿と、別の行から乗り換えている間の出発点（乗り換える直前の画面の姿。乗り換えが済んだら nil）
local dashita: Sugata? = nil
local kara: Sugata? = nil
-- 行を当て始めた最初の回か（進みを寄せずにそのまま置く）
local hajimete = false
local susumi = 0
-- 画面に出している進み（確認用の決め打ち Keshiki.SUSUMI_KOTEI_ATTRIBUTE が無ければ susumi と同じ）
local miseru = 0
local kattaAt: number? = nil
local deadline: number? = nil
local nokoriSaigo: number? = nil
-- 段で進む区画の、今の段の進み（Keshiki.danSusumiOf。段が読めない間は前の値のまま）
local danSusumi = 0
local iroEffect: ColorCorrectionEffect? = nil
local tadayoi: { [string]: { box: Part, emitter: ParticleEmitter } } = {}
-- 暗転に出している「待って」を外す関数（出していなければ nil）
local machiHazusu: (() -> ())? = nil
-- 体が出撃した区画の範囲の中か（体が無い間は前のまま）
local naka = false
-- 天気の状態（#404。workspace の Attribute）と、前の天気の姿から今の天気の姿へ寄せる重み（Tenki.soraOf）
local tenki: Tenki.Jotai = Tenki.newJotai()
local tenkiSora = 1
-- 最後に読んだ Attribute の値（変わった時だけ読み直す）
local tenkiText: unknown = nil
-- 景色の行の無い区画で、元の景色に天気だけを掛けているか
local tenkiDake = false

-- 景色へ切り替えている間だけ、暗転に待ってもらう
local function matsu(suru: boolean)
	local hazusu = machiHazusu
	if suru and not hazusu then
		machiHazusu = AntenClient.matsu(NAME)
	elseif not suru and hazusu then
		machiHazusu = nil
		hazusu()
	end
end

local function rgbOf(color: Color3): { number }
	return { color.R * 255, color.G * 255, color.B * 255 }
end

local function colorOf(rgb: { number }): Color3
	return Color3.fromRGB(math.clamp(rgb[1], 0, 255), math.clamp(rgb[2], 0, 255), math.clamp(rgb[3], 0, 255))
end

local function kakuNumber(instance: Instance, property: string, value: number)
	local target = instance :: any
	if math.abs(target[property] - value) > EPS then
		target[property] = value
	end
end

local function kakuColor(instance: Instance, property: string, rgb: { number })
	local target = instance :: any
	local value = colorOf(rgb)
	local now: Color3 = target[property]
	if
		math.abs(now.R - value.R) > EPS / 4
		or math.abs(now.G - value.G) > EPS / 4
		or math.abs(now.B - value.B) > EPS / 4
	then
		target[property] = value
	end
end

local function findOrCreate(parent: Instance, className: string, tsukutta: { Instance }): Instance
	local found = parent:FindFirstChildOfClass(className)
	if found then
		return found
	end
	local created = Instance.new(className)
	created.Name = NAME
	created.Parent = parent
	table.insert(tsukutta, created)
	return created
end

-- 当てる前の景色を覚える。無い物は作り、作った物の元の値は「無いのと同じ」見え方にする（霧なし・雲なし・光の効果なし）
local function oboeru(): Moto
	local tsukutta: { Instance } = {}
	local hadAtmosphere = Lighting:FindFirstChildOfClass("Atmosphere") ~= nil
	local hadBloom = Lighting:FindFirstChildOfClass("BloomEffect") ~= nil
	local hadSunRays = Lighting:FindFirstChildOfClass("SunRaysEffect") ~= nil
	local hadClouds = workspace.Terrain:FindFirstChildOfClass("Clouds") ~= nil
	local atmosphere = findOrCreate(Lighting, "Atmosphere", tsukutta) :: Atmosphere
	local bloom = findOrCreate(Lighting, "BloomEffect", tsukutta) :: BloomEffect
	local sunRays = findOrCreate(Lighting, "SunRaysEffect", tsukutta) :: SunRaysEffect
	local clouds = findOrCreate(workspace.Terrain, "Clouds", tsukutta) :: Clouds
	local sugata: Sugata = {
		ClockTime = Lighting.ClockTime,
		GeographicLatitude = Lighting.GeographicLatitude,
		Brightness = Lighting.Brightness,
		ExposureCompensation = Lighting.ExposureCompensation,
		Ambient = rgbOf(Lighting.Ambient),
		OutdoorAmbient = rgbOf(Lighting.OutdoorAmbient),
		EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
		EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
		Kiri = {
			Density = if hadAtmosphere then atmosphere.Density else 0,
			Offset = atmosphere.Offset,
			Color = rgbOf(atmosphere.Color),
			Decay = rgbOf(atmosphere.Decay),
			Glare = if hadAtmosphere then atmosphere.Glare else 0,
			Haze = if hadAtmosphere then atmosphere.Haze else 0,
		},
		Iro = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = { 255, 255, 255 } },
		Bloom = {
			Intensity = if hadBloom then bloom.Intensity else 0,
			Size = bloom.Size,
			Threshold = bloom.Threshold,
		},
		SunRays = {
			Intensity = if hadSunRays then sunRays.Intensity else 0,
			Spread = sunRays.Spread,
		},
		Kumo = {
			Cover = if hadClouds then clouds.Cover else 0,
			Density = clouds.Density,
			Color = rgbOf(clouds.Color),
		},
	}
	return {
		sugata = sugata,
		atmosphere = atmosphere,
		bloom = bloom,
		sunRays = sunRays,
		clouds = clouds,
		tsukutta = tsukutta,
	}
end

local function ateru(m: Moto, s: Sugata)
	kakuNumber(Lighting, "ClockTime", s.ClockTime)
	kakuNumber(Lighting, "GeographicLatitude", s.GeographicLatitude)
	kakuNumber(Lighting, "Brightness", s.Brightness)
	kakuNumber(Lighting, "ExposureCompensation", s.ExposureCompensation)
	kakuColor(Lighting, "Ambient", s.Ambient)
	kakuColor(Lighting, "OutdoorAmbient", s.OutdoorAmbient)
	kakuNumber(Lighting, "EnvironmentDiffuseScale", s.EnvironmentDiffuseScale)
	kakuNumber(Lighting, "EnvironmentSpecularScale", s.EnvironmentSpecularScale)
	kakuNumber(m.atmosphere, "Density", s.Kiri.Density)
	kakuNumber(m.atmosphere, "Offset", s.Kiri.Offset)
	kakuColor(m.atmosphere, "Color", s.Kiri.Color)
	kakuColor(m.atmosphere, "Decay", s.Kiri.Decay)
	kakuNumber(m.atmosphere, "Glare", s.Kiri.Glare)
	kakuNumber(m.atmosphere, "Haze", s.Kiri.Haze)
	kakuNumber(m.bloom, "Intensity", s.Bloom.Intensity)
	kakuNumber(m.bloom, "Size", s.Bloom.Size)
	kakuNumber(m.bloom, "Threshold", s.Bloom.Threshold)
	kakuNumber(m.sunRays, "Intensity", s.SunRays.Intensity)
	kakuNumber(m.sunRays, "Spread", s.SunRays.Spread)
	kakuNumber(m.clouds, "Cover", s.Kumo.Cover)
	kakuNumber(m.clouds, "Density", s.Kumo.Density)
	kakuColor(m.clouds, "Color", s.Kumo.Color)
	local effect = iroEffect
	if not effect then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = NAME
		created.Parent = Lighting
		iroEffect = created
		effect = created
	end
	if effect then
		effect.Enabled = true
		kakuNumber(effect, "Brightness", s.Iro.Brightness)
		kakuNumber(effect, "Contrast", s.Iro.Contrast)
		kakuNumber(effect, "Saturation", s.Iro.Saturation)
		kakuColor(effect, "TintColor", s.Iro.TintColor)
	end
end

local function numberSequence(a: number, b: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a),
		NumberSequenceKeypoint.new(1, b),
	})
end

local function tadayoiOf(item: Config.KeshikiTadayoi): { box: Part, emitter: ParticleEmitter }
	local found = tadayoi[item.Name]
	if found and found.box.Parent then
		return found
	end
	local box = Instance.new("Part")
	box.Name = `{NAME}{item.Name}`
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	box.CanQuery = false
	box.CastShadow = false
	box.Transparency = 1
	box.Size = Vector3.new(item.Haba, item.Takasa, item.Haba)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = item.Texture
	emitter.Rate = 0
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Lifetime = NumberRange.new(item.Jumyo[1], item.Jumyo[2])
	emitter.Speed = NumberRange.new(item.Hayasa[1], item.Hayasa[2])
	emitter.Acceleration = Vector3.new(item.Kaze[1], item.Kaze[2], item.Kaze[3])
	emitter.Size = numberSequence(item.Okisa[1], item.Okisa[2])
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, item.Toumei[1]),
		NumberSequenceKeypoint.new(1, item.Toumei[2]),
	})
	emitter.Color = ColorSequence.new(colorOf(item.Iro))
	emitter.LightEmission = item.Hikari
	emitter.LightInfluence = 1 - item.Hikari
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-item.Kaiten, item.Kaiten)
	emitter.LockedToPart = false
	emitter.Parent = box
	box.Parent = workspace.CurrentCamera
	local entry = { box = box, emitter = emitter }
	tadayoi[item.Name] = entry
	return entry
end

local function yoseruTadayoi()
	local current = def
	local camera = workspace.CurrentCamera
	if not current or not camera then
		return
	end
	local position = camera.CFrame.Position
	for _, item in current.Tadayoi do
		local entry = tadayoi[item.Name]
		if entry and entry.box.Parent then
			entry.box.CFrame = CFrame.new(position + Vector3.new(0, item.Ue, 0))
		end
	end
end

local function kesuTadayoi()
	for _, entry in tadayoi do
		entry.box:Destroy()
	end
	table.clear(tadayoi)
end

-- 景色の無い所へ出きったので、元の値を書き戻し、作った物を消す
local function modosu(m: Moto)
	ateru(m, m.sugata)
	for _, instance in m.tsukutta do
		instance:Destroy()
	end
	if iroEffect then
		iroEffect:Destroy()
		iroEffect = nil
	end
	kesuTadayoi()
	Lighting:SetAttribute("KeshikiKukaku", nil)
	Lighting:SetAttribute("KeshikiOmomi", nil)
	Lighting:SetAttribute("KeshikiSusumi", nil)
	Lighting:SetAttribute("KeshikiTenki", nil)
	Lighting:SetAttribute("KeshikiTenkiOmomi", nil)
end

-- 元の景色（景色の行の無い所の姿）。出撃した区画の範囲の中なら、天気を掛けた姿（#404。晴れの間は元の景色のまま）
local function motoSugataOf(m: Moto): Sugata
	if not Keshiki.tenkiAteruKa(nil, naka) then
		return m.sugata
	end
	return Keshiki.tenkiSugataOf(m.sugata, nil, tenki.mae, tenki.tenki, tenkiSora)
end

-- 当てている天気を、確認用の Attribute に書く（当てていなければ消す）
local function kakuTenki(ateteiru: boolean)
	Lighting:SetAttribute("KeshikiTenki", if ateteiru then tenki.tenki else nil)
	Lighting:SetAttribute("KeshikiTenkiOmomi", if ateteiru then math.round(tenkiSora * 1000) / 1000 else nil)
end

-- 体がいる所に当てる景色の行の名前（Keshiki.irubekiOf。出撃した区画の範囲の中ならその区画、外ならロビー）。体が無い間
-- （倒れて出直す間）は今の行のまま。まだ何も当てていなければ、範囲の外として決める
local function iruOf(): string?
	local kukaku = workspace:GetAttribute(Keshiki.KUKAKU_ATTRIBUTE)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local center = workspace:GetAttribute(Minimap.CENTER_ATTRIBUTE)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE)
	local hani = typeof(center) == "Vector2" and typeof(size) == "Vector2"
	if not (root and root:IsA("BasePart")) then
		-- 体が無い間は前のまま。出撃した区画の範囲が消えたら（ロビーへ戻った）、範囲の外
		naka = naka and hani
		return ima or Keshiki.irubekiOf(kukaku, false)
	end
	local hannai = false
	if hani then
		local position = root.Position
		hannai = Keshiki.hannaiOf(position.X, position.Z, center.X, center.Y, size.X, size.Y)
	end
	naka = hannai
	return Keshiki.irubekiOf(kukaku, hannai)
end

local function nokoriOf(): number?
	local value = workspace:GetAttribute(StagePhase.DEADLINE_ATTRIBUTE)
	if type(value) == "number" then
		if value ~= deadline then
			-- 新しい戦闘（出撃・やり直し）。勝ちの記録を消し、進みは寄せずに始めの値へ置き直す（区画の中にいたままの
			-- やり直しで、日が逆向きにゆっくり戻らない）
			deadline = value
			kattaAt = nil
			danSusumi = 0
			hajimete = true
		end
		nokoriSaigo = math.max(value - workspace:GetServerTimeNow(), 0)
	end
	return nokoriSaigo
end

-- 今の景色の進みの目標。kattaKara は勝ちが決まってからの秒（勝っていなければ nil）
local function susumiMokuhyoOf(current: Keshiki.Def, kattaKara: number?): number
	-- 先に残り時間を読む（新しい戦闘なら、ここで勝ちの記録と段の進みを始めに戻す）
	local nokori = nokoriOf()
	danSusumi = Keshiki.danSusumiOf(current, workspace:GetAttribute(Dankai.IMA_ATTRIBUTE), danSusumi)
	return Keshiki.susumiMotoOf(current, {
		nokori = nokori,
		zentai = Config.Stage.TimeLimit,
		dan = danSusumi,
		kattaKara = kattaKara,
	})
end

-- 今の行 kukaku の間、ほかの区画の遠景を隠す（行の欄 HokaEnkeiKakusu。欄の無い行へ替わったら全部見せる）。隠すのはこの画面だけ
local function enkeiKakusu(kukaku: string?, kakusu: boolean)
	local stages = workspace:FindFirstChild("Stages")
	for _, stage in if stages then stages:GetChildren() else {} do
		local enkei = stage:FindFirstChild(YamaEnkei.MODEL)
		for _, part in if enkei then enkei:GetDescendants() else {} do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = if kakusu and stage.Name ~= kukaku then 1 else 0
			end
		end
	end
end

local function step(dt: number)
	-- 体がいる所（範囲の中か）は、書くのを止めている間も読む（雨の粒と音の TenkiController が hannai を読む）
	local iru = iruOf()
	if Lighting:GetAttribute("KeshikiTomeru") == true then
		matsu(false)
		return
	end
	local text = workspace:GetAttribute(Tenki.ATTRIBUTE)
	if text ~= tenkiText then
		tenkiText = text
		tenki = Tenki.yomu(text)
	end
	tenkiSora = Tenki.soraOf(tenki, workspace:GetServerTimeNow())
	local tsugi, mokuhyoOmomi, norikae = Keshiki.kirikaeOf(ima, iru, omomi)
	if tsugi ~= ima then
		if tenkiDake then
			-- 行の無い区画で天気だけを掛けていた所から、行へ入る（範囲を出てロビーの行へ）: 今の画面の姿を出発点にする。
			-- 元の景色（moto）は覚えたまま使う（天気を掛けた姿を元の景色として覚え直さない）
			tenkiDake = false
			kara = dashita
		end
		if norikae then
			-- 別の行へ乗り換える（ロビー ⇔ 戦場）: 今の画面の姿を出発点にして、新しい行へ重み 0 から寄せる
			kara = dashita
			omomi = 0
		elseif not tsugi then
			-- 景色の無い所へ出きった: 元の値を書き戻し、作った物を消す
			if moto then
				modosu(moto)
				moto = nil
			end
			kara = nil
			dashita = nil
		end
		ima = tsugi
		def = Keshiki.of(tsugi)
		enkeiKakusu(tsugi, def ~= nil and def.HokaEnkeiKakusu == true)
		-- 進みの状態を始めに戻す（前の戦闘の時間・段・勝ちの進みを、ロビーと次の出撃へ持ち越さない）
		susumi = 0
		miseru = 0
		kattaAt = nil
		deadline = nil
		nokoriSaigo = nil
		danSusumi = 0
		hajimete = true
		kesuTadayoi()
	end
	local current = def
	if not current then
		matsu(false)
		-- 景色の行の無い区画（試験用ステージ）でも、出撃した区画の範囲の中なら、元の景色に天気だけを掛ける（#404）。
		-- 晴れの間（天気が姿を変えない間）は何も書かない（今までどおり）
		if Keshiki.tenkiAteruKa(nil, naka) and Keshiki.tenkiKikuKa(nil, tenki.mae, tenki.tenki, tenkiSora) then
			local m = moto
			if not m then
				m = oboeru()
				moto = m
			end
			if m then
				local dasu = motoSugataOf(m)
				ateru(m, dasu)
				dashita = dasu
				tenkiDake = true
				kakuTenki(true)
			end
		elseif tenkiDake then
			-- 晴れに戻りきった・範囲を出た: 元の値を書き戻し、作った物を消す
			tenkiDake = false
			if moto then
				modosu(moto)
				moto = nil
			end
			dashita = nil
		end
		return
	end
	omomi = Keshiki.yoseru(omomi, mokuhyoOmomi, dt, current.Kirikae)
	matsu(Keshiki.matsuKa(ima, iru, omomi))
	if omomi >= 1 then
		-- 乗り換えが済んだ（次に景色の無い所へ出るときは、元の景色へ戻す）
		kara = nil
	end
	local m = moto
	if not m then
		m = oboeru()
		moto = m
	end
	if not m then
		return
	end
	if hajimete then
		-- 行を当て始めるときは、進みを目標へ寄せずにそのまま置く（途中から入った戦場を、始めの姿から動かさない）
		hajimete = false
		susumi = susumiMokuhyoOf(current, nil)
	end
	local kattaKara = if kattaAt then os.clock() - kattaAt else nil
	local mokuhyoSusumi = susumiMokuhyoOf(current, kattaKara)
	susumi = if kattaKara
		then mokuhyoSusumi
		else Keshiki.yoseru(susumi, mokuhyoSusumi, dt, Keshiki.susumiByoOf(current))
	miseru = Keshiki.susumiKoteiOf(Lighting:GetAttribute(Keshiki.SUSUMI_KOTEI_ATTRIBUTE), susumi)
	local sugata = Keshiki.mazeru(current.Hajime, current.Owari, miseru)
	-- 天気（#404）は、出撃した区画の行にだけ掛ける（ロビーの行には掛けない）。晴れの間は sugata のまま
	local tenkiAteru = Keshiki.tenkiAteruKa(ima, naka)
	if tenkiAteru then
		sugata = Keshiki.tenkiSugataOf(sugata, current, tenki.mae, tenki.tenki, tenkiSora)
	end
	local dasu = Keshiki.mazeru(kara or motoSugataOf(m), sugata, omomi)
	ateru(m, dasu)
	dashita = dasu
	kakuTenki(tenkiAteru and Keshiki.tenkiKikuKa(current, tenki.mae, tenki.tenki, tenkiSora))
	for _, item in current.Tadayoi do
		local entry = tadayoiOf(item)
		entry.emitter.Rate = Keshiki.tadayoiRateOf(item, miseru) * omomi
	end
	yoseruTadayoi()
	Lighting:SetAttribute("KeshikiKukaku", ima)
	Lighting:SetAttribute("KeshikiOmomi", math.round(omomi * 1000) / 1000)
	Lighting:SetAttribute("KeshikiSusumi", math.round(miseru * 1000) / 1000)
end

-- 今当てている景色の行の定義（無ければ nil）と、その進み・入れ替えの重み（行の欄で足元の予兆を太く明るくする
-- YochoMitameController が読む。#318）
function KeshikiController.jotai(): (Keshiki.Def?, number, number)
	return def, miseru, omomi
end

-- 体が出撃した区画の範囲の中か（#404。天気は範囲の中だけ。雨の粒と音を出す TenkiController が読む）
function KeshikiController.hannai(): boolean
	return naka
end

function KeshikiController.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local ketchaku = remotes:WaitForChild("KetchakuEnshutsu") :: RemoteEvent
	ketchaku.OnClientEvent:Connect(function(payload: any)
		if type(payload) == "table" and payload.victory == true and payload.tobashi ~= true and def then
			kattaAt = os.clock()
		end
	end)
	RunService.Heartbeat:Connect(step)
	RunService.RenderStepped:Connect(yoseruTadayoi)
end

return KeshikiController
