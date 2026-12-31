--!strict
-- 区画の景色（空・光・霧・色・漂う火の粉）の計算。出撃した区画の景色を、戦闘の経過と勝ちで夜明け前（Hajime）から
-- 朝日（Owari）へ進める。値は Config.luau の Keshiki 節（区画の名前ごと）。判定と当たりには関係しない。
-- 進みの元は行で選ぶ（#341。戦闘の時間か、段階の目標の今の段。susumiMotoOf）。ステージ ID では分けない。
-- 出撃した区画の範囲の外（ロビー）にいる間は、ロビーの行（LOBBY）を同じ当て方で当てる（#338。irubekiOf・kirikaeOf）。
-- 画面に当てるのはクライアントの KeshikiController で、自分の画面だけを変える（サーバーの Lighting は変えない）。
-- 天気（#404。Tenki.luau。曇り・雨）は、出撃した区画の範囲の中にいる間だけ、行の姿（行の無い区画は元の景色）に変え方
-- （Config.TenkiKae）を掛ける（tenkiSugataOf）。変え方は行の省ける欄 Tenki、無ければ Tenki 節の Kae の共通の値。晴れの間は
-- 姿を変えない（入力のまま返す）。
-- Roblox の API は使わない。

local Config = require("./Config")

export type Def = Config.KeshikiDef
export type Sugata = Config.KeshikiSugata

local Keshiki = {}

-- 出撃している区画の名前を書く workspace の Attribute。MinimapService が範囲（Minimap の CENTER・SIZE）と一緒に書き、
-- ロビーへ戻ると消す
Keshiki.KUKAKU_ATTRIBUTE = "ShutsugekiKukaku"

-- 出撃した区画の範囲の外にいる間の景色の行の名前（ロビー。#338。Config.luau の Keshiki 節の Lobby）。workspace の
-- Attribute（KUKAKU_ATTRIBUTE）には書かない（出撃した区画の名前だけを書く。暗転と蔵の透かしが読む）
Keshiki.LOBBY = "Lobby"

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

-- 画面に出す進みを決め打ちする、Lighting の Attribute（#401。見た目の値を合わせる時の確認用。クライアントの画面で書く）。
-- 数を書くと、当てている行の姿をその進み（0〜1）で出し続ける（段・時間・勝ちを読まない。天気は今の状態のまま掛かる）。
-- 消すと今の進みへ戻る
Keshiki.SUSUMI_KOTEI_ATTRIBUTE = "KeshikiSusumiKotei"

-- 画面に出す進み。kotei は SUSUMI_KOTEI_ATTRIBUTE の値で、数なら 0〜1 に収めたその値、数でなければ今の進み susumi のまま
function Keshiki.susumiKoteiOf(kotei: unknown, susumi: number): number
	if type(kotei) == "number" and kotei == kotei then
		return math.clamp(kotei, 0, 1)
	end
	return susumi
end

-- 今の進みを目標へ寄せる速さ（0 から 1 まで動くのに掛かる秒）。行に無ければ 3
function Keshiki.susumiByoOf(def: Def): number
	return def.SusumiByo or 3
end

-- 漂う粒 item の、進み susumi のときの Rate。RateOwari の無い粒は Rate のまま。RateKara があれば、進みがそこに届いてから変わり始める
function Keshiki.tadayoiRateOf(item: Config.KeshikiTadayoi, susumi: number): number
	local owari = item.RateOwari
	if not owari then
		return item.Rate
	end
	local kara = item.RateKara
	if kara then
		susumi = (susumi - kara) / math.max(1 - kara, 0.01)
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

-- 天気 tenki（Tenki.luau の天気の名前）が、区画 def（行の無い区画は nil）の姿に掛ける変え方（#404）。行の欄 Tenki に
-- あればその値、無ければ Tenki 節の Kae の共通の値。晴れ・変え方の無い天気・名前でない値は nil（変えない）
function Keshiki.tenkiKaeOf(def: Def?, tenki: unknown): Config.TenkiKae?
	if type(tenki) ~= "string" then
		return nil
	end
	local gyo = if def and def.Tenki then def.Tenki[tenki] else nil
	return gyo or Config.Tenki.Kae[tenki]
end

-- 姿 s に、天気の変え方 kae を掛けた姿（#404）。日の向き（ClockTime・GeographicLatitude）と、霧の Offset・Bloom の Size と
-- Threshold・SunRays の Spread・色の補正の Brightness は変えない
function Keshiki.tenkiKakeru(s: Sugata, kae: Config.TenkiKae): Sugata
	local function bai(rgb: { number }, b: number): { number }
		return { rgb[1] * b, rgb[2] * b, rgb[3] * b }
	end
	return {
		ClockTime = s.ClockTime,
		GeographicLatitude = s.GeographicLatitude,
		Brightness = s.Brightness * kae.Akarusa,
		ExposureCompensation = s.ExposureCompensation + kae.Roshutsu,
		Ambient = bai(s.Ambient, kae.Ambient),
		OutdoorAmbient = bai(s.OutdoorAmbient, kae.Ambient),
		EnvironmentDiffuseScale = s.EnvironmentDiffuseScale * kae.Kankyo,
		EnvironmentSpecularScale = s.EnvironmentSpecularScale * kae.Kankyo,
		Kiri = {
			Density = math.clamp(s.Kiri.Density + kae.KiriDensity, 0, 1),
			Offset = s.Kiri.Offset,
			Color = iro(s.Kiri.Color, kae.KiriIro, math.clamp(kae.KiriMaze, 0, 1)),
			Decay = iro(s.Kiri.Decay, kae.KiriIro, math.clamp(kae.KiriMaze, 0, 1)),
			Glare = s.Kiri.Glare * kae.KiriGlare,
			Haze = math.max(s.Kiri.Haze + kae.KiriHaze, 0),
		},
		Iro = {
			Brightness = s.Iro.Brightness,
			Contrast = s.Iro.Contrast + kae.Contrast,
			Saturation = s.Iro.Saturation + kae.Saido,
			TintColor = iro(s.Iro.TintColor, kae.Tint, math.clamp(kae.TintMaze, 0, 1)),
		},
		Bloom = {
			Intensity = s.Bloom.Intensity * kae.Bloom,
			Size = s.Bloom.Size,
			Threshold = s.Bloom.Threshold,
		},
		SunRays = {
			Intensity = s.SunRays.Intensity * kae.SunRays,
			Spread = s.SunRays.Spread,
		},
		Kumo = {
			Cover = math.max(s.Kumo.Cover, kae.KumoCover),
			Density = math.max(s.Kumo.Density, kae.KumoDensity),
			Color = iro(s.Kumo.Color, kae.KumoIro, math.clamp(kae.KumoMaze, 0, 1)),
		},
	}
end

-- 天気が姿を変えるか（#404）。mae は前の天気、ima は今の天気、w は前の天気の姿から今の天気の姿へ寄せる重み（Tenki.soraOf）。
-- 今の天気に変え方があるか、前の天気の変え方からまだ寄せきっていない間。晴れのまま・晴れへ寄せきった後は false
function Keshiki.tenkiKikuKa(def: Def?, mae: unknown, ima: unknown, w: number): boolean
	return Keshiki.tenkiKaeOf(def, ima) ~= nil or (Keshiki.tenkiKaeOf(def, mae) ~= nil and w < 1)
end

-- 姿 s（行の進みを混ぜた後の姿。行の無い区画は元の景色）に天気を掛けた姿（#404）。前の天気 mae の姿から今の天気 ima の
-- 姿へ、重み w（Tenki.soraOf。0 は前の天気、1 は今の天気）で混ぜる。天気が姿を変えない間（tenkiKikuKa が false。晴れのまま）は
-- s をそのまま返す（今までと同じ値を画面に書く）
function Keshiki.tenkiSugataOf(s: Sugata, def: Def?, mae: unknown, ima: unknown, w: number): Sugata
	if not Keshiki.tenkiKikuKa(def, mae, ima, w) then
		return s
	end
	local kaeMae, kaeIma = Keshiki.tenkiKaeOf(def, mae), Keshiki.tenkiKaeOf(def, ima)
	local a = if kaeMae then Keshiki.tenkiKakeru(s, kaeMae) else s
	local b = if kaeIma then Keshiki.tenkiKakeru(s, kaeIma) else s
	if w <= 0 then
		return a
	elseif w >= 1 then
		return b
	end
	return Keshiki.mazeru(a, b, w)
end

-- 天気を当てる所か（#404）。row は今当てている景色の行の名前（無ければ nil）、naka は体が出撃した区画の範囲の中か。
-- 天気は出撃したステージの状態なので、区画の行を当てている間と、行の無い区画の範囲の中にいる間だけ当てる。ロビーの行
-- （範囲の外で待つ人・戻った後）には当てない
function Keshiki.tenkiAteruKa(row: string?, naka: boolean): boolean
	if row then
		return row ~= Keshiki.LOBBY
	end
	return naka
end

-- 今の値 ima を目標 mokuhyo へ dt 秒ぶん寄せる。byo 秒で 0 から 1 まで動く速さを超えない
function Keshiki.yoseru(ima: number, mokuhyo: number, dt: number, byo: number): number
	if byo <= 0 then
		return mokuhyo
	end
	local kagiri = dt / byo
	return ima + math.clamp(mokuhyo - ima, -kagiri, kagiri)
end

-- 体がいる所に当てる景色の行の名前（#338）。kukaku は出撃している区画の名前（workspace の Attribute。無ければ nil）、
-- hannai は体がその区画の範囲の中か。範囲の中ならその区画の行（景色の無い区画は nil。試験用ステージには何も当てない）、
-- 範囲の外（ロビーで待つ人・ロビーへ戻った後・誰も出撃していない間）ならロビーの行
function Keshiki.irubekiOf(kukaku: unknown, hannai: boolean): string?
	if hannai then
		return if type(kukaku) == "string" and Config.Keshiki[kukaku] then kukaku else nil
	end
	return if Config.Keshiki[Keshiki.LOBBY] then Keshiki.LOBBY else nil
end

-- 景色の行の切り替え（#338）。ima は今当てている行の名前（無ければ nil）、iru は体がいる所の行の名前（irubekiOf）、
-- omomi は今の重み。当てる行の名前・重みの目標・乗り換えか、を返す
-- | 場面 | 当てる行 | 重みの目標 | 乗り換え |
-- |---|---|---|---|
-- | 同じ行のまま | ima | 1（行が無ければ 0） | いいえ |
-- | 何も当てていない所から行へ | iru | 1 | いいえ（元の景色から重み 0 → 1） |
-- | 行から、景色の無い所へ | 重みが 0 になるまで ima、なったら nil | 0 | いいえ（元の景色へ戻す） |
-- | 行から別の行へ（ロビー ⇔ 戦場） | iru | 1 | はい |
-- 乗り換えのとき、呼ぶ側は、今の画面の姿を出発点にして重みを 0 に戻し、進みの状態（時間・段・勝ち）を始めに戻す
-- （前の戦闘の勝ちの進みを、ロビーと次の出撃へ持ち越さない）
function Keshiki.kirikaeOf(ima: string?, iru: string?, omomi: number): (string?, number, boolean)
	if ima == iru then
		return ima, if ima then 1 else 0, false
	elseif ima == nil then
		return iru, 1, false
	elseif iru == nil then
		if omomi <= 0 then
			return nil, 0, false
		end
		return ima, 0, false
	end
	return iru, 1, true
end

-- 戦場へ出るときの暗転に待ってもらうか（#352）。体がいる所の行 iru がまだ当たりきっていない間（別の行 ima を当てている・
-- 重み omomi が 1 に届いていない）。景色の無い所へ出るときは待たせない
function Keshiki.matsuKa(ima: string?, iru: string?, omomi: number): boolean
	return iru ~= nil and (ima ~= iru or omomi < 1 - 1e-3)
end

-- 体の位置 (x, z) が、出撃した区画の範囲（中心 (cx, cz)・ワールドの軸にそろえた大きさ (sx, sz)）の中か
function Keshiki.hannaiOf(x: number, z: number, cx: number, cz: number, sx: number, sz: number): boolean
	return math.abs(x - cx) <= sx / 2 and math.abs(z - cz) <= sz / 2
end

return Keshiki
