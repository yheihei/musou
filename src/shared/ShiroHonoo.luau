--!strict
-- 城の炎の作り（炎と火の粉・煙・照り返しの明かり・炎の形の光る部品・空を飛ぶ火矢）。伊賀2 の天守の炎上（#253・#273）の
-- 作りを 1 か所に持ち、置いてある城の組み立て（Iga2ShinShiroKumitate.luau）と、段で燃え広がる城の炎の描き手（クライアントの
-- ShiroHonooController。表は ShiroEnjo.luau。#348）が同じ関数を呼ぶ。
--
-- - Roblox の型と Instance は引数の表（Api）で受け取る（サーバーとクライアントはグローバルを、道具の Lune の検査は
--   @lune/roblox を渡す）。このモジュールは何も読み込まない（城の部品の表をクライアントに読ませない。ShiroHyo.luau）
-- - 色と量を省くと、今までの伊賀2 の炎と同じ（炎は 255,214,140 → 255,120,40 → 170,40,20、煙は黒）。区画の空に合わせた
--   色（Config.luau の Keshiki 節の行の Honoo。#341）や、白い煙・土煙は、呼ぶ側が引数で渡す
-- - 炎の粒は低い画質（スマホ実機を含む）で間引かれてまばらになるので、粒に頼らない炎の見せ方として、Neon の細長い舌を
--   4 つ立てる（#273。並びは shitaOf。大きさと透明度を揺らすのは ShiroHonooController）

local ShiroHonoo = {}

-- Roblox の型と Instance
export type Api = {
	Instance: any,
	Vector3: any,
	Vector2: any,
	CFrame: any,
	Color3: any,
	Enum: any,
	NumberRange: any,
	NumberSequence: any,
	NumberSequenceKeypoint: any,
	ColorSequence: any,
	ColorSequenceKeypoint: any,
}

-- 炎の色（粒の生まれた時・中ほど・消える時と、火の粉。Config.luau の KeshikiHonoo と同じ欄の名前）
export type Iro = { Shin: { number }, Naka: { number }, Saki: { number }, Hinoko: { number } }

-- 煙の作り（省いた欄は黒い煙の値）。okisa・toumei は粒の始めと終わり・いちばん濃い時、jumyo・hayasa は下限と上限、
-- kaze は粒に掛ける加速（スタッド/秒²）、hirogari は出る向きの広がり（度）、tamotsu は粒がいちばん濃いままでいる寿命の割合
-- （省くと、いちばん濃い時からすぐ薄れ始める。今までの煙）
export type Kemuri = {
	iro: { number }?,
	rate: number?,
	jumyo: { number }?,
	hayasa: { number }?,
	okisa: { number }?,
	toumei: number?,
	kaze: { number }?,
	hirogari: number?,
	tamotsu: number?,
}

-- 煙の作りの省いた欄の値（黒い煙。伊賀2 の天守の炎上と同じ値。#348 で、煙の届く高さを見積もる ShiroEnjo.luau も読む）
ShiroHonoo.KEMURI_KITEI = {
	iro = { 62, 58, 56 },
	rate = 2.4,
	jumyo = { 10, 16 },
	hayasa = { 7, 11 },
	okisa = { 9, 44 },
	toumei = 0.45,
	kaze = { 0, 0.6, 3.2 },
	hirogari = 8,
}

-- 空を飛ぶ火矢の作り（当たりなし。遠景）。rate は 1 秒に飛ぶ本数、hayasa は速さの下限と上限、ochiru は下向きの加速、
-- jumyo は消えるまでの秒の下限と上限、okisa は粒の大きさ、hirogari は向きの広がり（度）
export type Ya = {
	rate: number,
	hayasa: { number },
	ochiru: number,
	jumyo: { number },
	okisa: number,
	hirogari: number,
}

-- 炎の明かりの色（伊賀1 の火と同じ）と、炎の大きさから決める届く距離・明るさ（色の基準を渡さないときの値）
ShiroHonoo.AKARI_IRO = { 255, 150, 70 }
ShiroHonoo.AKARI_RANGE = 14
ShiroHonoo.AKARI_RANGE_OKISA = 12
ShiroHonoo.AKARI_BRIGHTNESS = 2
-- PointLight の Range の上限（Roblox の上限）
ShiroHonoo.RANGE_MAX = 60

-- 焦げ（#695。燃える城の行の欄 koge）。燃えた木の色（伊賀2 の焼けた部品と同じ）と、そこへ寄せる割合、焦げきるまでの秒
ShiroHonoo.KOGE_IRO = { 38, 30, 26 }
ShiroHonoo.KOGE_KOSA = 0.6
ShiroHonoo.KOGE_BYO = 5

-- 炎の形の光る部品（#273 の PM判断 2026-12-04 17:10）。Neon の細長い舌を 4 つ。並びは { 横のずれ, 奥のずれ, 高さの割合, 傾き }
-- （ずれは太さの倍数、傾きは度）。部品の名前の頭は KATA_NAME（ShiroHonooController が名前で見つけて揺らす）
ShiroHonoo.KATA_NAME = "HonooKata"
ShiroHonoo.KATA = { { 0, 0, 1, 0 }, { 1.5, 0.8, 0.7, 14 }, { -1.4, -0.6, 0.75, -12 }, { 0.3, -1.1, 0.55, 6 } }
ShiroHonoo.KATA_IRO = { { 255, 110, 30 }, { 255, 70, 25 }, { 255, 150, 40 }, { 255, 200, 80 } }
ShiroHonoo.KATA_YAW = 45
ShiroHonoo.KATA_TOUMEI = 0.35

-- 舌 1 つ。dx・dz は炎の中心からの水平のずれ、futosa は水平の辺、takasa は高さ（下の端は炎の根もと）、roll は傾き（度）
export type Shita = { dx: number, dz: number, futosa: number, takasa: number, roll: number, color: { number } }

-- 高さ takasa・太さ futosa の炎の、舌 4 つの並び。iro は舌の色の並び（省くと KATA_IRO。足りない舌は KATA_IRO の色）
function ShiroHonoo.shitaOf(takasa: number, futosa: number, iro: { { number } }?): { Shita }
	local result: { Shita } = {}
	for index, item in ShiroHonoo.KATA do
		table.insert(result, {
			dx = item[1] * futosa,
			dz = item[2] * futosa,
			futosa = futosa,
			takasa = takasa * item[3],
			roll = item[4],
			color = (iro and iro[index]) or ShiroHonoo.KATA_IRO[index],
		})
	end
	return result
end

local function rgb(api: Api, color: { number }): any
	return api.Color3.fromRGB(color[1], color[2], color[3])
end

local function seq(api: Api, a: number, b: number): any
	return api.NumberSequence.new({ api.NumberSequenceKeypoint.new(0, a), api.NumberSequenceKeypoint.new(1, b) })
end

-- 明かり（PointLight。Shadows は false）を part に付ける
function ShiroHonoo.akari(api: Api, part: any, range: number, brightness: number, color: { number })
	local light = api.Instance.new("PointLight")
	light.Color = rgb(api, color)
	light.Range = math.min(range, ShiroHonoo.RANGE_MAX)
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
end

-- 炎と火の粉（伊賀1 の hi と同じ作り。s は大きさ）を part に付ける。iro を省くと今までの色
function ShiroHonoo.honoo(api: Api, part: any, s: number, iro: Iro?)
	local honoo = api.Instance.new("ParticleEmitter")
	honoo.Name = "Honoo"
	honoo.Texture = "rbxasset://textures/particles/fire_main.dds"
	honoo.Rate = math.min(16 * s, 72)
	honoo.Lifetime = api.NumberRange.new(0.5, 1)
	honoo.Speed = api.NumberRange.new(2.5 * s, 5 * s)
	honoo.SpreadAngle = api.Vector2.new(10, 10)
	honoo.Acceleration = api.Vector3.new(0, 3 * s, 1.5)
	honoo.Size = seq(api, 2.2 * s, 0.3 * s)
	honoo.Transparency = api.NumberSequence.new({
		api.NumberSequenceKeypoint.new(0, 0.25),
		api.NumberSequenceKeypoint.new(0.7, 0.5),
		api.NumberSequenceKeypoint.new(1, 1),
	})
	honoo.Color = api.ColorSequence.new({
		api.ColorSequenceKeypoint.new(0, rgb(api, if iro then iro.Shin else { 255, 214, 140 })),
		api.ColorSequenceKeypoint.new(0.5, rgb(api, if iro then iro.Naka else { 255, 120, 40 })),
		api.ColorSequenceKeypoint.new(1, rgb(api, if iro then iro.Saki else { 170, 40, 20 })),
	})
	honoo.LightEmission = 1
	honoo.LightInfluence = 0
	honoo.Rotation = api.NumberRange.new(0, 360)
	honoo.RotSpeed = api.NumberRange.new(-60, 60)
	honoo.Parent = part
	local hinoko = api.Instance.new("ParticleEmitter")
	hinoko.Name = "Hinoko"
	hinoko.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	hinoko.Rate = math.min(4 * s, 20)
	hinoko.Lifetime = api.NumberRange.new(1.5, 3)
	hinoko.Speed = api.NumberRange.new(5, 9)
	hinoko.SpreadAngle = api.Vector2.new(25, 25)
	hinoko.Acceleration = api.Vector3.new(0, 1, 3)
	hinoko.Size = seq(api, 0.18 * math.max(s, 1), 0)
	hinoko.Color = api.ColorSequence.new(rgb(api, if iro then iro.Hinoko else { 255, 160, 70 }))
	hinoko.LightEmission = 1
	hinoko.LightInfluence = 0
	hinoko.Parent = part
end

-- 煙（伊賀1 の kemuriOf と同じ作り。s は大きさ）を part に付ける。opt を省くと今までの黒い煙
function ShiroHonoo.kemuri(api: Api, part: any, s: number, opt: Kemuri?)
	local o: Kemuri = opt or {}
	local kitei = ShiroHonoo.KEMURI_KITEI
	local jumyo = o.jumyo or kitei.jumyo
	local hayasa = o.hayasa or kitei.hayasa
	local okisa = o.okisa or kitei.okisa
	local kaze = o.kaze or kitei.kaze
	local hirogari = o.hirogari or kitei.hirogari
	local kemuri = api.Instance.new("ParticleEmitter")
	kemuri.Name = "Kemuri"
	kemuri.Texture = "rbxasset://textures/particles/smoke_main.dds"
	kemuri.Rate = o.rate or kitei.rate
	kemuri.Lifetime = api.NumberRange.new(jumyo[1], jumyo[2])
	kemuri.Speed = api.NumberRange.new(hayasa[1] * s, hayasa[2] * s)
	kemuri.SpreadAngle = api.Vector2.new(hirogari, hirogari)
	kemuri.Acceleration = api.Vector3.new(kaze[1], kaze[2], kaze[3])
	kemuri.Size = seq(api, okisa[1] * s, okisa[2] * s)
	local toumei = o.toumei or kitei.toumei
	local keypoints = { api.NumberSequenceKeypoint.new(0, 1), api.NumberSequenceKeypoint.new(0.08, toumei) }
	if o.tamotsu and o.tamotsu > 0.08 and o.tamotsu < 1 then
		table.insert(keypoints, api.NumberSequenceKeypoint.new(o.tamotsu, toumei))
	end
	table.insert(keypoints, api.NumberSequenceKeypoint.new(1, 1))
	kemuri.Transparency = api.NumberSequence.new(keypoints)
	kemuri.Color = api.ColorSequence.new(rgb(api, o.iro or kitei.iro))
	kemuri.LightInfluence = 1
	kemuri.Rotation = api.NumberRange.new(0, 360)
	kemuri.RotSpeed = api.NumberRange.new(-15, 15)
	kemuri.Parent = part
end

-- 空を飛ぶ火矢（#348。当たりなしの遠景）を part に付ける。part の正面（LookVector）へ撃ち出し、下向きの加速で弧を描いて
-- 落ちる途中で消える。粒は進む向きに沿って細長く伸ばす。iro を省くと今までの炎の色
function ShiroHonoo.ya(api: Api, part: any, ya: Ya, iro: Iro?)
	local emitter = api.Instance.new("ParticleEmitter")
	emitter.Name = "Hiya"
	emitter.Texture = "rbxasset://textures/particles/fire_main.dds"
	emitter.Rate = ya.rate
	emitter.EmissionDirection = api.Enum.NormalId.Front
	emitter.Lifetime = api.NumberRange.new(ya.jumyo[1], ya.jumyo[2])
	emitter.Speed = api.NumberRange.new(ya.hayasa[1], ya.hayasa[2])
	emitter.SpreadAngle = api.Vector2.new(ya.hirogari, ya.hirogari)
	emitter.Acceleration = api.Vector3.new(0, -ya.ochiru, 0)
	emitter.Orientation = api.Enum.ParticleOrientation.VelocityParallel
	emitter.Squash = api.NumberSequence.new(1.5)
	emitter.Size = seq(api, ya.okisa, ya.okisa * 0.6)
	emitter.Transparency = api.NumberSequence.new({
		api.NumberSequenceKeypoint.new(0, 0),
		api.NumberSequenceKeypoint.new(0.85, 0.1),
		api.NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = api.ColorSequence.new({
		api.ColorSequenceKeypoint.new(0, rgb(api, if iro then iro.Shin else { 255, 214, 140 })),
		api.ColorSequenceKeypoint.new(1, rgb(api, if iro then iro.Naka else { 255, 120, 40 })),
	})
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Parent = part
end

return ShiroHonoo
