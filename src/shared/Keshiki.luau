--!strict
-- 区画の景色（空・光・霧・色・漂う火の粉）の計算。出撃した区画の景色を、戦闘の経過と勝ちで夜明け前（Hajime）から
-- 朝日（Owari）へ進める。値は Config.luau の Keshiki 節（区画の名前ごと）。判定と当たりには関係しない。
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

-- 夜明け前（0）から朝日（1）までの進み。nokori は戦闘の残り秒（無ければ nil）、zentai は制限時間の秒、
-- kattaKara は勝ちが決まってからの秒（勝っていなければ nil）。時間では JikanSusumi までしか進まず、
-- 勝つと KattaByo 秒で朝日まで進む
function Keshiki.susumiOf(def: Def, nokori: number?, zentai: number?, kattaKara: number?): number
	local jikan = 0
	if nokori and zentai and zentai > 0 then
		jikan = math.clamp(1 - nokori / zentai, 0, 1) * def.JikanSusumi
	end
	if kattaKara and kattaKara >= 0 then
		return jikan + (1 - jikan) * nameraka(kattaKara / def.KattaByo)
	end
	return jikan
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
