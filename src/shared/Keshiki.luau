--!strict
-- 区画の景色（空・光・霧・色・漂う火の粉）の計算。出撃した区画の景色を、戦闘の経過と勝ちで夜明け前（Hajime）から
-- 朝日（Owari）へ進める。値は Config.luau の Keshiki 節（区画の名前ごと）。判定と当たりには関係しない。
-- 進みの元は行で選ぶ（#341。戦闘の時間か、段階の目標の今の段。susumiMotoOf）。ステージ ID では分けない。
-- 画面に当てるのはクライアントの KeshikiController で、自分の画面だけを変える（サーバーの Lighting は変えない）。
-- Roblox の API は使わない。

local Config = require("./Config")

export type Def = Config.KeshikiDef
export type Sugata = Config.KeshikiSugata

local Keshiki = {}

-- 出撃している区画の名前を書く workspace の Attribute。MinimapService が範囲（Minimap の CENTER・SIZE）と一緒に書き、
-- ロビーへ戻ると消す
Keshiki.KUKAKU_ATTRIBUTE = "ShutsugekiKukaku"

-- 区画の景色の定義。無い区画（試験用ステージなど）と名前でない値は nil
function Keshiki.of(kukaku: unknown): Def?
	if type(kukaku) ~= "string" then
		return nil
	end
	return Config.Keshiki[kukaku]
end

local function nameraka(w: number): number
	local x = math.clamp(w, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 勝ちが決まってから kattaKara 秒（勝っていなければ nil）たったときの進み。moto は勝つ前の進み。KattaByo 秒で 1 まで進む
local function kattaOf(def: Def, moto: number, kattaKara: number?): number
	if kattaKara and kattaKara >= 0 then
		return moto + (1 - moto) * nameraka(kattaKara / def.KattaByo)
	end
	return moto
end

-- 夜明け前（0）から朝日（1）までの進み。nokori は戦闘の残り秒（無ければ nil）、zentai は制限時間の秒、
-- kattaKara は勝ちが決まってからの秒（勝っていなければ nil）。時間では JikanSusumi までしか進まず、
-- 勝つと KattaByo 秒で朝日まで進む
function Keshiki.susumiOf(def: Def, nokori: number?, zentai: number?, kattaKara: number?): number
	local jikan = 0
	if nokori and zentai and zentai > 0 then
		jikan = math.clamp(1 - nokori / zentai, 0, 1) * def.JikanSusumi
	end
	return kattaOf(def, jikan, kattaKara)
end

-- 進みの元（#341）。行の SusumiMoto が "Dan" の区画は段階の目標の今の段で進み、ほか（省いた行）は戦闘の時間で進む
export type Moto = {
	-- 戦闘の残り秒（無ければ nil）と、制限時間の秒
	nokori: number?,
	zentai: number?,
	-- 今の段の進み（danSusumiOf。段で進まない区画では読まない）
	dan: number?,
	-- 勝ちが決まってからの秒（勝っていなければ nil）
	kattaKara: number?,
}

-- 区画 def が段で進むか
function Keshiki.danDeSusumu(def: Def): boolean
	return def.SusumiMoto == "Dan"
end

-- 段で進む区画の、今の段 dan（workspace の Attribute の今の段の ID）の進み。表に無い ID・空の文字列（全部の段が済んだ後・
-- 決着の後）・文字列でない値は、前の値 mae のまま（勝った後に、最後の段の進みから残光へ進める）。段で進まない区画は mae
function Keshiki.danSusumiOf(def: Def, dan: unknown, mae: number): number
	local hyo = def.DanSusumi
	if not Keshiki.danDeSusumu(def) or not hyo or type(dan) ~= "string" then
		return mae
	end
	local value = hyo[dan]
	return if value then math.clamp(value, 0, 1) else mae
end

-- 景色の進み（進みの元を行で選ぶ共通の口。#341）。時間で進む区画は susumiOf と同じ値。段で進む区画は、今の段の進み
-- （m.dan）から、勝つと KattaByo 秒で 1 まで進む
function Keshiki.susumiMotoOf(def: Def, m: Moto): number
	if Keshiki.danDeSusumu(def) then
		return kattaOf(def, math.clamp(m.dan or 0, 0, 1), m.kattaKara)
	end
	return Keshiki.susumiOf(def, m.nokori, m.zentai, m.kattaKara)
end

-- 今の進みを目標へ寄せる速さ（0 から 1 まで動くのに掛かる秒）。行に無ければ 3
function Keshiki.susumiByoOf(def: Def): number
	return def.SusumiByo or 3
end

-- 漂う粒 item の、進み susumi のときの Rate。RateOwari の無い粒は Rate のまま
function Keshiki.tadayoiRateOf(item: Config.KeshikiTadayoi, susumi: number): number
	local owari = item.RateOwari
	if not owari then
		return item.Rate
	end
	return item.Rate + (owari - item.Rate) * math.clamp(susumi, 0, 1)
end

-- 区画 kukaku の炎の見え方の基準（Config.luau の Keshiki 節の行の Honoo）。景色の無い区画・基準の無い行は nil
-- （炎を描く物は、自分の今までの色を使う）
function Keshiki.honooOf(kukaku: unknown): Config.KeshikiHonoo?
	local def = Keshiki.of(kukaku)
	return if def then def.Honoo else nil
end

-- 炎の基準 honoo で、大きさ okisa の炎の照り返し（PointLight）の届く距離。Roblox の上限 60 まで
function Keshiki.terikaeshiOf(honoo: Config.KeshikiHonoo, okisa: number): number
	local t = honoo.Terikaeshi
	return math.clamp(t.Range + t.RangeOkisa * math.max(okisa, 0), 0, 60)
end

local function suji(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function iro(a: { number }, b: { number }, t: number): { number }
	return { suji(a[1], b[1], t), suji(a[2], b[2], t), suji(a[3], b[3], t) }
end

-- 2つの姿を t（0 は a、1 は b）で混ぜる
function Keshiki.mazeru(a: Sugata, b: Sugata, t: number): Sugata
	local w = math.clamp(t, 0, 1)
	return {
		ClockTime = suji(a.ClockTime, b.ClockTime, w),
		GeographicLatitude = suji(a.GeographicLatitude, b.GeographicLatitude, w),
		Brightness = suji(a.Brightness, b.Brightness, w),
		ExposureCompensation = suji(a.ExposureCompensation, b.ExposureCompensation, w),
		Ambient = iro(a.Ambient, b.Ambient, w),
		OutdoorAmbient = iro(a.OutdoorAmbient, b.OutdoorAmbient, w),
		EnvironmentDiffuseScale = suji(a.EnvironmentDiffuseScale, b.EnvironmentDiffuseScale, w),
		EnvironmentSpecularScale = suji(a.EnvironmentSpecularScale, b.EnvironmentSpecularScale, w),
		Kiri = {
			Density = suji(a.Kiri.Density, b.Kiri.Density, w),
			Offset = suji(a.Kiri.Offset, b.Kiri.Offset, w),
			Color = iro(a.Kiri.Color, b.Kiri.Color, w),
			Decay = iro(a.Kiri.Decay, b.Kiri.Decay, w),
			Glare = suji(a.Kiri.Glare, b.Kiri.Glare, w),
			Haze = suji(a.Kiri.Haze, b.Kiri.Haze, w),
		},
		Iro = {
			Brightness = suji(a.Iro.Brightness, b.Iro.Brightness, w),
			Contrast = suji(a.Iro.Contrast, b.Iro.Contrast, w),
			Saturation = suji(a.Iro.Saturation, b.Iro.Saturation, w),
			TintColor = iro(a.Iro.TintColor, b.Iro.TintColor, w),
		},
		Bloom = {
			Intensity = suji(a.Bloom.Intensity, b.Bloom.Intensity, w),
			Size = suji(a.Bloom.Size, b.Bloom.Size, w),
			Threshold = suji(a.Bloom.Threshold, b.Bloom.Threshold, w),
		},
		SunRays = {
			Intensity = suji(a.SunRays.Intensity, b.SunRays.Intensity, w),
			Spread = suji(a.SunRays.Spread, b.SunRays.Spread, w),
		},
		Kumo = {
			Cover = suji(a.Kumo.Cover, b.Kumo.Cover, w),
			Density = suji(a.Kumo.Density, b.Kumo.Density, w),
			Color = iro(a.Kumo.Color, b.Kumo.Color, w),
		},
	}
end

-- 今の値 ima を目標 mokuhyo へ dt 秒ぶん寄せる。byo 秒で 0 から 1 まで動く速さを超えない
function Keshiki.yoseru(ima: number, mokuhyo: number, dt: number, byo: number): number
	if byo <= 0 then
		return mokuhyo
	end
	local kagiri = dt / byo
	return ima + math.clamp(mokuhyo - ima, -kagiri, kagiri)
end

-- 体の位置 (x, z) が、出撃した区画の範囲（中心 (cx, cz)・ワールドの軸にそろえた大きさ (sx, sz)）の中か
function Keshiki.hannaiOf(x: number, z: number, cx: number, cz: number, sx: number, sz: number): boolean
	return math.abs(x - cx) <= sx / 2 and math.abs(z - cz) <= sz / 2
end

return Keshiki
