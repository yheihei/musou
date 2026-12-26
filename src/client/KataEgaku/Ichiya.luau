--!strict
-- イチヤ（KariIchiya。雑賀の伝令、大筆）の型の見た目の描き手（#486。わいへい 2026-12-10「通常こうげきはその絵筆で空中に文字を
-- 書くような感じ」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは
-- KataEnshutsuController）。置き場所と走り方の計算は ReplicatedStorage.Shared の IchiyaEnshutsu、字の形と画を出す順は
-- 忍びいろはの光る字と同じ共通の表 MojiKaku。部品は型の道具（dogu.buhin）で作る（型の重さの記録 #317 に入る）。
--
-- 通常とチャージの芯は大筆の墨（#649。前の通常は太さの変わらない光る角棒で、筆に見えなかった）。
-- - 1 段目（筆払い）・2 段目（撥ね筆）: 当たりの瞬間、体の前の宙に字の画（横の 1 画・縦の撥ねの 2 画）を Nobi 秒で書き、
--   入りの側からかすれて消える。1 画は筆の絵の帯 2 枚（下に濃い墨、上に七色）で、入りが太く、抜きが細い。書き終えに墨の切れ端が飛ぶ。
--   2 段目は字の中の場所（読む人から見て右）へ寄せて、将の顔と操作キャラの頭を避ける
-- - 3 段目（一筆書き）: 予備動作の間に、体の前の宙へ字の全部の画を順に書き（体の向きについて回る）、当たりで判定の直線に
--   沿って前へ走り、端の手前でかすれて消える。型をやめたら書きかけの字は消す
-- - どの画も、操作キャラの体に重なる所と、カメラのすぐ前では透かす
-- - チャージ（大筆の一文字。#487）: 予備動作の始めに、飛ぶ字と同じ所（ShurikenMitame.mojiMotoOf）へ判定の Ji の字を明朝体の札
--   （MojiSho。#555。読む人から見た左から右へ現れる）で素早く書き
--   （Kata 節の Moji の KakuHajime・KakuByo。体の向きについて回る）、当たりで消す（飛ぶ字は NageShurikenController が同じ所から
--   飛ばす）。当たりで、字のあった所の奥に墨の飛沫が 1 つ噴き上がり、墨の切れ端が散る。カメラの小さな揺れ
-- - 乱舞の文字の嵐（#549。わいへい 2026-12-15「無数の文字の嵐が起きるかんじ」）: 筆で書いたいろは歌の字が、体の周りの三重の竜巻に
--   なって判定の円いっぱいに巻き上がる（粒の絵と大きな札）。締めで大きく広がって空へ抜ける
-- - 乱舞（いろは歌。#470）: 当たりごとに周りの宙へ字（い・ろ・は）を 1 つ Nobi 秒で書き散らし、Nokori 秒で薄れる（外を向いて
--   立てる）。締めは前に大きな字と、地面に広がる輪とカメラの揺れ
-- - 画の色は IroNami の七色を画ごとに順に回す（書くたびに始めの色をずらす）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local IchiyaEnshutsu = require(ReplicatedStorage.Shared.IchiyaEnshutsu)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local MojiKaku = require(ReplicatedStorage.Shared.MojiKaku)
local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local MojiSho = require(script.Parent.Parent.MojiSho)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Katachi = IchiyaEnshutsu.Katachi

-- 筆の 1 画（通常 3 段。幅は IchiyaEnshutsu の KATACHI の haba）
-- 入りと抜きの幅の倍率、色を暗くする割合（白く飛ばさない）、光の足し込み、いちばん濃い時の透明度
local FUDE_HABA = { 1, 0.72 }
local FUDE_KURAI = 0.06
local FUDE_HIKARI = 0.12
local FUDE_TOUMEI = 0.03
-- 下に敷く墨: 幅に足す長さ（幅に対する割合）、両端へはみ出す長さ（スタッド）、透明度
local SHITA_HABA = 0.38
local SHITA_NOBASU = 0.12
local SHITA_TOUMEI = 0.08
-- 画の両端を伸ばす長さ（幅に対する割合）。角棒より太いぶん入りを出し、絵の抜きはかすれて短く見えるぶん先へ出す
local FUDE_NOBASU = { 0.2, 0.68 }
-- 前の画の終わりから続く画（力の 横 → 縦 → 撥ね）: 続いていると見る隙間（字の大きさに対する割合）、角の幅の倍率、角で伸ばす長さ
-- （幅に対する割合。始め・終わり）、使う絵の範囲（始めはここから・終わりはここまで）。前の画は抜きのかすれの手前で切り、その切り口を、
-- 続く画の丸い入りで覆う
local TSUZUKU_SUKIMA = 0.05
local TSUZUKU_HABA = 0.96
local TSUZUKU_NOBASU = { 0.3, 0.25 }
local TSUZUKU_E = { 0.04, 0.8 }
-- 描く順（ZOffset。下の墨・上の色と、続いていない画ごとに手前へ出す幅）
local SHITA_OKU = 0.2
local UE_OKU = 0.3
local KASANE_OKU = 0.2
-- 帯の節の数（透明度の折れ線は節の所でだけ読まれる。hitoWoMiseru の点の数に合わせる）
local FUDE_FUSHI = 8
-- 書いた割合に掛ける余り（hitoWoMiseru は筆の走った所の手前で薄めるので、書き終えた画の端まで出す）
local SAKI_AMARI = 1.06
-- 書き終えてから、かすれて消え始めるまでの割合（消えるまでの秒に対して）
local NOKORU = 0.3
-- 操作キャラの体に重なる画: いちばん透かした時の透明度、重なりを見る幅、体の真ん中から頭の上までの高さ
local TEMAE_TOUMEI = 0.75
local TEMAE_HABA = 1.5
local TEMAE_ATAMA = 2.2
-- カメラにこの距離より近い画は出さない。そこから先の、この長さで濃くなる
local CHIKAI = { 6, 4 }
-- 墨の切れ端（絵 4 種の 2×2 の格子）: 大きさ、飛ぶ距離、散る角度（度）、減速、消えるまでの秒。通常・チャージ
local CHIGIRE_E: ArashiDogu.E = { image = KataKazari.E.CHIGIRE, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 }
local CHIGIRE_OKISA = { 1.1, 1 }
local CHIGIRE_TODOKU = { 1.4, 5 }
local CHIGIRE_CHIRU = { 34, 66 }
local CHIGIRE_GENSOKU = 4
local CHIGIRE_BYO = 0.45
-- 切れ端を飛ばす所（最後の画の、入りから抜きへの割合）
local CHIGIRE_ICHI = 0.6
-- チャージの墨の飛沫（絵の札 1 枚）: 札の 1 辺（判定の幅の倍率。絵の濃い所の幅は札の 0.7）、絵を回す角度（度。長い飛沫を上へ
-- 向ける）、絵の真ん中から見た飛沫の根もと（絵の 1 辺の割合。右・上が正）、字のあった所から奥へずらす長さ（体の前へ字を書く距離に
-- 足す。将の体のすぐ後ろに出て、体を隠さない）、縁に敷く紫の墨の大きさと色（夜の地面でも形が読める。灰色だと真ん中に星の形が透ける）
local SHIBUKI_OKISA = 1.1
local SHIBUKI_KAITEN = -38
local SHIBUKI_NE = Vector2.new(-0.11, -0.12)
local SHIBUKI_OKU = 0.8
local SHIBUKI_FUCHI = 1.07
local SHIBUKI_FUCHI_IRO = Color3.fromRGB(92, 52, 138)
-- 飛沫の動き（出てから消えるまでの割合）: 出る時の大きさ、伸びきる、薄れ始める
local SHIBUKI_HAJIME = 0.55
local SHIBUKI_NOBIRU = 0.16
local SHIBUKI_USURERU = 0.45
-- 予備動作の間、飛沫の札を見えない濃さで、出す時と同じ大きさで出しておく（BillboardGui の絵は、初めて出してから約 0.4 秒写らない）
local ATATAME = 0.98
-- 乱舞の墨の粒の大きさと散る速さ、きらめきの大きさと速さと数
local SUMI_OKISA = 0.7
local SUMI_HAYASA = 4
local KIRAMEKI_OKISA = 0.5
local KIRAMEKI_HAYASA = 6
local KIRAMEKI_KAZU = 4
-- 乱舞の締めの地面の輪の太さと濃さ
local WA_FUTOSA = 0.3
local WA_TOUMEI = 0.4
-- 書きかけの画の太さの下限（長さ 0 の部品を作らない）
local SAISHO = 0.05

-- 書くたびにずらす、始めの色の番号
local iroBan = 0

-- 筆の 1 画。a・b は字の面の中の、帯の始めと終わり
type Fude = { shita: KataKazari.Obi, ue: KataKazari.Obi, a: Vector3, b: Vector3, iro: Color3 }
-- 墨の飛沫の札
type Shibuki = { dai: Part, gui: BillboardGui, shita: ImageLabel, ue: ImageLabel, okisa: number }

-- 3 段目の予備動作で書いた字と、チャージの予備動作で書いた字の札・温めた飛沫（型の見た目 → 物。当たりで渡したら消す。型が捨てられたら
-- 一緒に捨てる）
local kaitaFude: { [KataEgakuDogu.Jotai]: { Fude } } = setmetatable({}, { __mode = "k" }) :: any
local kaitaMoji: { [KataEgakuDogu.Jotai]: { fuda: Part, shibuki: Shibuki } } = setmetatable({}, { __mode = "k" }) :: any

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 字の面の置き方。足もとの真ん中から前へ mae、高さ takasa に、前を向いて立てる
local function menOf(root: BasePart, ashimoto: number, muki: Vector3, mae: number, takasa: number): CFrame
	local naka = Vector3.new(root.Position.X, ashimoto + takasa, root.Position.Z) + muki * mae
	return CFrame.lookAt(naka, naka + muki)
end

-- 飛ぶ字の書く所（#487）。体の真ん中から前へ Mae・上へ Ue に、前を向いて立てる（飛ぶ字が飛び始める所と同じ）
local function mojiMenOf(root: BasePart, muki: Vector3): CFrame
	local naka = ShurikenMitame.mojiMotoOf(root.Position :: any, muki :: any) :: any
	return CFrame.lookAt(naka, naka + muki)
end

-- 字の画の部品を作る（まだ見せない）。画ごとの色は IroNami を順に回す。無ければ Iro2
-- 飛ぶ字に替わる型（tobu）は飛ぶ字と同じ色の並び（1 色目から）
local function kakuWoTsukuru(dogu: Dogu, def: KataEgakuDogu.Def, kazu: number, tobu: boolean?): { Part }
	iroBan += 1
	local nami = if tobu then Config.Kata.Moji.IroNami else def.IroNami
	local hajime = if tobu then 1 else iroBan
	local parts: { Part } = {}
	for index = 1, kazu do
		local rgb = if nami and #nami > 0 then nami[(hajime + index - 2) % #nami + 1] else def.Iro2
		parts[index] = dogu.buhin(Vector3.new(SAISHO, SAISHO, SAISHO), dogu.iroOf(rgb), 1)
	end
	return parts
end

-- 画の太さと透明度（飛ぶ字に替わる型は飛ぶ字と同じ Kata 節の Moji）
local function futosaOf(katachi: Katachi): number
	return if katachi.tobu then Config.Kata.Moji.Futosa else IchiyaEnshutsu.FUTOSA
end
local function tomeiOf(katachi: Katachi): number
	return if katachi.tobu then Config.Kata.Moji.Tomei else IchiyaEnshutsu.TOMEI
end

-- 画の部品を、字の面 men の上に、書けた割合と透明度で置く
local function oku(
	parts: { Part },
	list: { MojiKaku.Kaku },
	katachi: Katachi,
	men: CFrame,
	t: number,
	kakuByo: number,
	toumei: number
)
	for index, part in parts do
		local kaku = list[index]
		local miseru = MojiKaku.miseruOf(index, #parts, t, kakuByo)
		if not kaku or miseru <= 0 then
			part.Transparency = 1
			continue
		end
		local x, y, nagasa, katamuki = IchiyaEnshutsu.okiOf(katachi, kaku, miseru)
		local futosa = futosaOf(katachi)
		part.Size = Vector3.new(futosa, math.max(nagasa, SAISHO), futosa)
		part.CFrame = men * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, katamuki)
		part.Transparency = toumei
	end
end

-- 書いた所に墨の粒ときらめき
local function chirasu(dogu: Dogu, def: KataEgakuDogu.Def, ichi: Vector3)
	dogu.chirasu(ichi, dogu.KEMURI, dogu.iroOf(def.Iro), math.max(math.floor(def.Kazu), 1), SUMI_OKISA, SUMI_HAYASA)
	dogu.chirasu(ichi, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), KIRAMEKI_KAZU, KIRAMEKI_OKISA, KIRAMEKI_HAYASA)
end

-- 操作キャラの体に重なる度合い（0〜1）。dogu.temaeOf は水平の位置だけで見るので、頭の上を通る画まで透かさないように、位置 ichi を通る
-- 視線が操作キャラの所で頭より上（han は画の幅の半分）を通るなら 0 にする
local function kasanariOf(dogu: Dogu, ichi: Vector3, han: number): number
	local wariai = dogu.temaeOf(ichi, TEMAE_HABA)
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	if wariai <= 0 or not camera or not character then
		return wariai
	end
	local me, karada = camera.CFrame.Position, character:GetPivot().Position
	local suihei = Vector3.new(1, 0, 1)
	local kyori = math.max(((ichi - me) * suihei).Magnitude, 0.1)
	local takasa = me.Y + (ichi.Y - me.Y) * ((karada - me) * suihei).Magnitude / kyori
	return wariai * math.clamp(karada.Y + TEMAE_ATAMA + han - takasa, 0, 1)
end

-- 字の画の並び list を、筆の帯で作る（まだ見せない）。画ごとの色は IroNami を順に回す。前の画の終わりから続く画は、角にかすれを
-- 出さずにつなぐ
local function fudeWoTsukuru(dogu: Dogu, def: KataEgakuDogu.Def, katachi: Katachi, list: { MojiKaku.Kaku }): { Fude }
	iroBan += 1
	local nami = def.IroNami
	local haba = katachi.haba or IchiyaEnshutsu.FUTOSA
	local sumi = dogu.iroOf(def.Iro)
	local fudeList: { Fude } = {}
	local tsuzuki = false
	local kasane = -1
	for index, kaku in list do
		local ax, ay, bx, by = MojiKaku.hashiOf(kaku, katachi.okisa, true)
		local moto, saki = Vector3.new(ax, ay, 0), Vector3.new(bx, by, 0)
		local tsunagaru = false
		local tsugi = list[index + 1]
		if tsugi then
			local cx, cy = MojiKaku.hashiOf(tsugi, katachi.okisa, true)
			tsunagaru = (Vector3.new(cx, cy, 0) - saki).Magnitude < TSUZUKU_SUKIMA * katachi.okisa
		end
		if not tsuzuki then
			kasane += 1
		end
		local muki = (saki - moto).Unit
		local a = moto - muki * haba * (if tsuzuki then TSUZUKU_NOBASU[1] else FUDE_NOBASU[1])
		local b = saki + muki * haba * (if tsunagaru then TSUZUKU_NOBASU[2] else FUDE_NOBASU[2])
		local e0 = if tsuzuki then TSUZUKU_E[1] else 0
		local e1 = if tsunagaru then TSUZUKU_E[2] else 1
		local haba0 = haba * (if tsuzuki then TSUZUKU_HABA else FUDE_HABA[1])
		local haba1 = haba * (if tsunagaru then TSUZUKU_HABA else FUDE_HABA[2])
		local function obi(iro: Color3, hikari: number, tasu: number, nobasu: number, temae: number): KataKazari.Obi
			local made = KataKazari.obi(
				dogu,
				Vector3.zero,
				-Vector3.zAxis,
				haba0 + tasu,
				haba1 + tasu,
				KataKazari.E.HITO_OMOI,
				iro,
				hikari
			)
			local beam = made.beam
			local hajime, owari = beam.Attachment0, beam.Attachment1
			if hajime and owari then
				hajime.Position = if tsuzuki then a else a - muki * nobasu
				owari.Position = if tsunagaru then b else b + muki * nobasu
			end
			beam.Segments = FUDE_FUSHI
			beam.TextureLength = e1 - e0
			beam:SetTextureOffset(e0)
			beam.ZOffset = temae + KASANE_OKU * kasane
			return made
		end
		local rgb = if nami and #nami > 0 then nami[(iroBan + index - 2) % #nami + 1] else def.Iro2
		local iro = dogu.iroOf(rgb):Lerp(sumi, FUDE_KURAI)
		fudeList[index] = {
			shita = obi(sumi, 0, haba * SHITA_HABA, SHITA_NOBASU, SHITA_OKU),
			ue = obi(iro, FUDE_HIKARI, 0, 0, UE_OKU + 0.01 * index),
			a = a,
			b = b,
			iro = iro,
		}
		tsuzuki = tsunagaru
	end
	return fudeList
end

local function fudeWoKesu(fudeList: { Fude })
	for _, fude in fudeList do
		fude.shita.dai:Destroy()
		fude.ue.dai:Destroy()
	end
end

-- 筆の画を、字の面 men の上に見せる。書き始めてから t 秒（全部を kakuByo 秒で順に書く）、ato は入りの側からかすれて消えた割合
local function fudeWoOku(
	dogu: Dogu,
	fudeList: { Fude },
	katachi: Katachi,
	men: CFrame,
	t: number,
	kakuByo: number,
	ato: number
)
	local camera = workspace.CurrentCamera
	local han = (katachi.haba or IchiyaEnshutsu.FUTOSA) / 2
	for index, fude in fudeList do
		local miseru = MojiKaku.miseruOf(index, #fudeList, t, kakuByo)
		-- 透かす割合（入り・真ん中・抜き）
		local usui: { number } = {}
		for ban = 1, 3 do
			local ichi = men * fude.a:Lerp(fude.b, (ban - 1) / 2)
			local kyori = if camera then (camera.CFrame.Position - ichi).Magnitude else math.huge
			usui[ban] = math.max(
				kasanariOf(dogu, ichi, han) * TEMAE_TOUMEI,
				1 - math.clamp((kyori - CHIKAI[1]) / CHIKAI[2], 0, 1)
			)
		end
		local function miseru1(obi: KataKazari.Obi, koi: number)
			local toumei: { number } = {}
			for ban, u in usui do
				toumei[ban] = koi + (1 - koi) * u
			end
			obi.dai.CFrame = men
			KataKazari.hitoWoMiseru(obi, 0, 1, miseru * SAKI_AMARI, ato, toumei)
		end
		miseru1(fude.shita, SHITA_TOUMEI)
		miseru1(fude.ue, FUDE_TOUMEI)
	end
end

-- 書き終えてから t 秒の、入りの側からかすれて消えた割合（nokori 秒で消えきる）
local function kasureOf(t: number, nokori: number): number
	return math.clamp((t / math.max(nokori, 0.01) - NOKORU) / (1 - NOKORU), 0, 1)
end

-- 墨の切れ端を kazu 枚、ichi から向き muki へ飛ばす。色は iro から墨へ沈む。shu は 1 が通常、2 がチャージ
local function chigireWoTobasu(
	dogu: Dogu,
	def: KataEgakuDogu.Def,
	ichi: Vector3,
	muki: Vector3,
	iro: Color3,
	shu: number
)
	local okisa = CHIGIRE_OKISA[shu]
	-- 減速（1 秒に速さが半分になる回数）で止まるまでに、飛ぶ距離に届く速さ
	local hayasa = CHIGIRE_TODOKU[shu] * CHIGIRE_GENSOKU * math.log(2)
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), iro, 1)
	dai.CFrame = CFrame.lookAt(ichi, ichi + muki)
	local tsubu = ArashiDogu.tsubu(dai, {
		Color = ColorSequence.new(iro, dogu.iroOf(def.Iro)),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.one * CHIGIRE_CHIRU[shu],
		Speed = NumberRange.new(hayasa * 0.6, hayasa),
		Drag = CHIGIRE_GENSOKU,
		Acceleration = Vector3.new(0, -8, 0),
		Lifetime = NumberRange.new(CHIGIRE_BYO * 0.65, CHIGIRE_BYO),
		Size = NumberSequence.new(okisa, okisa * 0.5),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Rate = 0,
	}, CHIGIRE_E)
	tsubu:Emit(math.max(math.floor(def.Kazu), 1))
	dogu.tasu({
		hajime = os.clock(),
		nagasa = CHIGIRE_BYO,
		koshin = function() end,
		kesu = function()
			dai:Destroy()
		end,
	})
end

-- 書き終えた字の最後の画から、筆の抜ける向きへ墨の切れ端を飛ばす
local function fudeWoHarau(dogu: Dogu, def: KataEgakuDogu.Def, fudeList: { Fude }, men: CFrame)
	local fude = fudeList[#fudeList]
	if fude then
		local muki = men:VectorToWorldSpace((fude.b - fude.a).Unit)
		chigireWoTobasu(dogu, def, men * fude.a:Lerp(fude.b, CHIGIRE_ICHI), muki, fude.iro, 1)
	end
end

-- 1・2 段目: 当たりの瞬間に体の前の宙に画を Nobi 秒で書き、Nokori 秒でかすれて消える
local function kaku(dogu: Dogu, bamen: Bamen, katachi: Katachi, ban: number)
	local def = bamen.def
	local list = IchiyaEnshutsu.kakuOf(katachi, IchiyaEnshutsu.jiOf(def, ban))
	if not list then
		return
	end
	local root = bamen.root
	-- yoko は読む人から見た右（字の面の左）
	local men = menOf(root, bamen.ashimoto, mukiOf(root), katachi.mae, katachi.takasa)
		* CFrame.new(-(katachi.yoko or 0), 0, 0)
	local fudeList = fudeWoTsukuru(dogu, def, katachi, list)
	local haratta = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			fudeWoOku(dogu, fudeList, katachi, men, t, def.Nobi, kasureOf(t - def.Nobi, def.Nokori))
			if not haratta and t >= def.Nobi then
				haratta = true
				fudeWoHarau(dogu, def, fudeList, men)
			end
		end,
		kesu = function()
			fudeWoKesu(fudeList)
		end,
	})
end

-- 3 段目の予備動作: 体の前の宙へ字の全部の画を順に書く（体の向きについて回る）。書いた字は当たりで走らせる（hashiru）
local function kakiHajime(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def = bamen.def
	local list = IchiyaEnshutsu.kakuOf(katachi, IchiyaEnshutsu.jiOf(def, 1))
	if not list then
		return
	end
	local fudeList = fudeWoTsukuru(dogu, def, katachi, list)
	local kakuByo = bamen.timeline.Startup * IchiyaEnshutsu.KAKU_WARIAI
	local jotai = bamen.jotai
	kaitaFude[jotai] = fudeList
	jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		if kaitaFude[jotai] == fudeList then
			local men = menOf(root, ashimoto, mukiOf(root), katachi.mae, katachi.takasa)
			fudeWoOku(dogu, fudeList, katachi, men, t, kakuByo, 0)
		end
	end
	-- 型をやめたら書きかけの字を消す（走らせた字は走る見た目が消す）
	table.insert(jotai.kesu, function()
		if kaitaFude[jotai] == fudeList then
			kaitaFude[jotai] = nil
			fudeWoKesu(fudeList)
		end
	end)
end

-- チャージの墨の飛沫の札を作り、見えない濃さで出しておく。下に紫の墨の少し大きい同じ形を敷く。置く所は dai の CFrame
local function shibukiWoTsukuru(dogu: Dogu, bamen: Bamen): Shibuki
	local hit = bamen.kata.Hits[1]
	local sumi = dogu.iroOf(bamen.def.Iro)
	local okisa = (hit and hit.Shape.Width or Config.Kata.Moji.Okisa) * SHIBUKI_OKISA
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), sumi, 1)
	local gui = Instance.new("BillboardGui")
	gui.Adornee = dai
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.StudsOffset = Vector3.new(0, 0, -(Config.Kata.Moji.Mae + SHIBUKI_OKU))
	-- 回した後の飛沫の根もとを、札の基準にする（広がっても根もとが動かない）
	local kakudo = math.rad(SHIBUKI_KAITEN)
	local ne = SHIBUKI_NE
	gui.SizeOffset = -Vector2.new(
		ne.X * math.cos(kakudo) + ne.Y * math.sin(kakudo),
		ne.Y * math.cos(kakudo) - ne.X * math.sin(kakudo)
	)
	gui.Size = UDim2.fromScale(okisa, okisa)
	local function eOf(iro: Color3, wari: number, zIndex: number): ImageLabel
		local label = Instance.new("ImageLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(wari, wari)
		label.BackgroundTransparency = 1
		label.Image = KataKazari.E.SHIBUKI
		label.ImageColor3 = iro
		label.ImageTransparency = ATATAME
		label.Rotation = SHIBUKI_KAITEN
		label.ZIndex = zIndex
		label.Parent = gui
		return label
	end
	local shita = eOf(SHIBUKI_FUCHI_IRO, SHIBUKI_FUCHI, 1)
	local ue = eOf(sumi, 1, 2)
	gui.Parent = dai
	return { dai = dai, gui = gui, shita = shita, ue = ue, okisa = okisa }
end

-- チャージの予備動作: 飛ぶ字と同じ所へ、飛ぶ字と同じ明朝体の札 1 枚（MojiSho。#555）を、表の秒で素早く書く
local function omojiWoKaku(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local ji = IchiyaEnshutsu.jiOf(bamen.def, 1, bamen.kata)
	if not ji or not IchiyaEnshutsu.kakuOf(katachi, ji) then
		return
	end
	local fuda = dogu.buhin(Vector3.new(SAISHO, SAISHO, SAISHO), dogu.iroOf(bamen.def.Iro2), 1)
	MojiSho.haru(fuda, ji)
	local shibuki = shibukiWoTsukuru(dogu, bamen)
	local kaita = { fuda = fuda, shibuki = shibuki }
	local moji = Config.Kata.Moji
	local jotai = bamen.jotai
	kaitaMoji[jotai] = kaita
	jotai.koshin = function(t: number, root: BasePart)
		if kaitaMoji[jotai] == kaita then
			local men = mojiMenOf(root, mukiOf(root))
			fuda.CFrame = men
			MojiSho.miseru(fuda, (t - moji.KakuHajime) / math.max(moji.KakuByo, 0.01), tomeiOf(katachi))
			shibuki.dai.CFrame = men
		end
	end
	-- 型をやめたら書きかけの字を消す
	table.insert(jotai.kesu, function()
		if kaitaMoji[jotai] == kaita then
			kaitaMoji[jotai] = nil
			fuda:Destroy()
			shibuki.dai:Destroy()
		end
	end)
end

-- 乱舞の間の文字の嵐: 体を中心に回る筒（内・中・外）の中へ字の粒を湧かせ、筒ごと回す。大きな字の札が螺旋に昇る
local function arashi(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local nami = def.IroNami or { def.Iro2 }
	local yobi = bamen.timeline.Startup
	local owari = yobi + bamen.timeline.Active
	local sou: { { dai: Part, tsubu: { ParticleEmitter }, katachi: IchiyaEnshutsu.Sou } } = {}
	local fudaList: { ArashiDogu.Fuda } = {}
	local dai = dogu.buhin(Vector3.one * 0.2, dogu.iroOf(def.Iro2), 1)
	local shigoto: { () -> () } = {}
	local iroKazu = 0
	for _, katachi in IchiyaEnshutsu.ARASHI_SOU do
		table.insert(shigoto, function()
			local haba = bamen.hankei * katachi.hankei * 2
			local oki = dogu.buhin(Vector3.new(haba, katachi.takasa, haba), dogu.iroOf(def.Iro2), 1)
			local tsubuList: { ParticleEmitter } = {}
			for ban = 1, katachi.iro do
				iroKazu += 1
				tsubuList[ban] = ArashiDogu.tsubu(oki, {
					Color = ColorSequence.new(dogu.iroOf(nami[(iroKazu - 1) % #nami + 1])),
					Shape = Enum.ParticleEmitterShape.Cylinder,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
					ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
					EmissionDirection = Enum.NormalId.Top,
					-- 筒と一緒に回る
					LockedToPart = true,
					Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.5),
						NumberSequenceKeypoint.new(0.2, katachi.okisa),
						NumberSequenceKeypoint.new(1, katachi.okisa * 1.2),
					}),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.2),
						NumberSequenceKeypoint.new(0.15, 0),
						NumberSequenceKeypoint.new(0.75, 0.05),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Lifetime = NumberRange.new(0.6, 1),
					Speed = NumberRange.new(2, 6),
					Rotation = NumberRange.new(-20, 20),
					RotSpeed = NumberRange.new(-40, 40),
				}, ArashiDogu.IROHA)
			end
			table.insert(sou, { dai = oki, tsubu = tsubuList, katachi = katachi })
		end)
	end
	for index = 1, IchiyaEnshutsu.ARASHI_FUDA do
		table.insert(shigoto, function()
			fudaList[index] = ArashiDogu.fuda(dai, ArashiDogu.IROHA, index, dogu.iroOf(nami[(index - 1) % #nami + 1]))
		end)
	end
	local kumu = ArashiDogu.kumu(shigoto, yobi * 0.7)
	local hajimari = yobi - IchiyaEnshutsu.ARASHI_MAE
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		kumu(t)
		local here = Vector3.new(root.Position.X, ashimoto, root.Position.Z)
		dai.Position = here
		for _, item in sou do
			item.dai.CFrame = CFrame.new(here + Vector3.new(0, 1 + item.katachi.takasa / 2, 0))
				* CFrame.Angles(0, t * item.katachi.hayasa, 0)
			for _, tsubu in item.tsubu do
				-- 溜めの間も字が少し湧く
				tsubu.Enabled = t > 0.3 and t < owari - 0.1
				tsubu.Rate = item.katachi.rate * (if t >= hajimari then 1 else IchiyaEnshutsu.ARASHI_TAME)
			end
		end
		for index, fuda in fudaList do
			local u = IchiyaEnshutsu.arashiFudaOf(t - hajimari, owari - hajimari, index, bamen.hankei)
			if u then
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					here + Vector3.new(u.x, u.takasa, u.z),
					u.okisa,
					u.toumei,
					math.sin(t * 5 + index * 2) * 14
				)
			else
				ArashiDogu.fudaWoKakusu(fuda)
			end
		end
	end
	table.insert(bamen.jotai.kesu, function()
		dai:Destroy()
		for _, item in sou do
			item.dai:Destroy()
		end
	end)
end

-- 乱舞の当たり: 周りの宙へ字を 1 つ書き散らす（外を向いて立てる）。締めは前に大きな字と、地面に広がる輪とカメラの揺れ
local function kakiChirasu(dogu: Dogu, bamen: Bamen, katachi: Katachi, ban: number, kazu: number)
	local def = bamen.def
	local list = IchiyaEnshutsu.kakuOf(katachi, IchiyaEnshutsu.jiOf(def, ban, bamen.kata))
	if not list then
		return
	end
	local root = bamen.root
	local oki = IchiyaEnshutsu.chirasuOf(katachi, bamen.hankei, ban, kazu)
	local mae = mukiOf(root)
	local migi = Vector3.new(-mae.Z, 0, mae.X)
	local muki = mae * math.cos(oki.kakudo) + migi * math.sin(oki.kakudo)
	local men = menOf(root, bamen.ashimoto, muki, oki.kyori, katachi.takasa)
	-- 字の大きさは当たりごとに替わる（締めは大きい）ので、形の写しで置く
	local ookisa = table.clone(katachi)
	ookisa.okisa = oki.okisa
	local parts = kakuWoTsukuru(dogu, def, #list)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
			oku(parts, list, ookisa, men, t, def.Nobi, dogu.toumeiOf(tomeiOf(katachi), kosa))
		end,
		kesu = function()
			dogu.kesuAll(parts)
		end,
	})
	chirasu(dogu, def, men.Position)
	if ban >= kazu then
		local nami = def.IroNami
		local iro = dogu.iroOf(if nami and #nami > 0 then nami[1] else def.Iro2)
		local chushin = Vector3.new(root.Position.X, bamen.ashimoto + 0.2, root.Position.Z)
		dogu.hirogaruWa(def, CFrame.new(chushin), bamen.hankei, iro, WA_FUTOSA, WA_TOUMEI)
		dogu.shime(def, root.Position, bamen.hankei)
	end
end

-- チャージの当たり: 書いた字を消す（同じ所から飛ぶ字が飛ぶ）。字のあった所の奥に墨の飛沫が噴き上がり、切れ端が後ろへ散る。
-- カメラの小さな揺れ
local function tobasu(dogu: Dogu, bamen: Bamen)
	local def, root = bamen.def, bamen.root
	local kaita = kaitaMoji[bamen.jotai]
	kaitaMoji[bamen.jotai] = nil
	if kaita then
		kaita.fuda:Destroy()
	end
	local muki = mukiOf(root)
	local men = mojiMenOf(root, muki)
	local shibuki = if kaita then kaita.shibuki else shibukiWoTsukuru(dogu, bamen)
	shibuki.dai.CFrame = men
	local nagasa = KataEnshutsu.nagasaOf(def)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			local w = math.clamp(t / nagasa, 0, 1)
			local nobi = 1 - (1 - math.clamp(w / SHIBUKI_NOBIRU, 0, 1)) ^ 2
			local okisa = shibuki.okisa * (SHIBUKI_HAJIME + (1 - SHIBUKI_HAJIME) * nobi)
			shibuki.gui.Size = UDim2.fromScale(okisa, okisa)
			-- 札が実際に写る所（奥へずらした先）が操作キャラの手前に重なるなら透かす
			local camera = workspace.CurrentCamera
			local zure = if camera then camera.CFrame.LookVector * -shibuki.gui.StudsOffset.Z else Vector3.zero
			local usui = math.clamp((w - SHIBUKI_USURERU) / (1 - SHIBUKI_USURERU), 0, 1) ^ 1.4
			local toumei = math.max(usui, dogu.temaeOf(men.Position + zure, okisa / 2) * TEMAE_TOUMEI)
			shibuki.ue.ImageTransparency = toumei
			shibuki.shita.ImageTransparency = toumei
		end,
		kesu = function()
			shibuki.dai:Destroy()
		end,
	})
	-- 飛沫と同じ体の後ろから、真上より少し後ろへ（字のあった所から出すと、将の頭と体力の帯を塗りつぶす）
	local ushiro = men.Position - muki * (Config.Kata.Moji.Mae + SHIBUKI_OKU)
	chigireWoTobasu(dogu, def, ushiro, (Vector3.yAxis - muki * 0.3).Unit, shibuki.shita.ImageColor3, 2)
	dogu.shime(def, root.Position, bamen.hankei)
end

-- 3 段目の当たり: 書いた字が判定の直線に沿って前へ走り、端の手前で Nokori 秒でかすれて消える
local function hashiru(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def, kata = bamen.def, bamen.kata
	local list = IchiyaEnshutsu.kakuOf(katachi, IchiyaEnshutsu.jiOf(def, 1))
	if not list then
		return
	end
	local root = bamen.root
	local muki = mukiOf(root)
	local ashi = Vector3.new(root.Position.X, bamen.ashimoto, root.Position.Z)
	-- 予備動作で書いた字を受け取る（見え始めが遅れて書いていなければ、書き終えた字を作る）
	local fudeList = kaitaFude[bamen.jotai] or fudeWoTsukuru(dogu, def, katachi, list)
	kaitaFude[bamen.jotai] = nil
	local hashiruByo = IchiyaEnshutsu.hashiruByoOf(katachi, kata)
	-- 坂では、走り着く所の地面の高さまで、進んだ分だけ上げ下げする（中ほどの高さを挟んで遠くまでたどる）
	local todoku = IchiyaEnshutsu.hashiruOf(katachi, kata, hashiruByo)
	local jimen = ArashiDogu.jimenOf(bamen.ashimoto)
	local naka, saki = ashi + muki * todoku / 2, ashi + muki * todoku
	local agari = jimen(saki.X, saki.Z, jimen(naka.X, naka.Z)) - bamen.ashimoto
	local susumu = math.max(todoku - katachi.mae, 0.01)
	local function menAt(t: number): CFrame
		local mae = IchiyaEnshutsu.hashiruOf(katachi, kata, t)
		local ichi = ashi + muki * mae + Vector3.new(0, katachi.takasa + agari * (mae - katachi.mae) / susumu, 0)
		return CFrame.lookAt(ichi, ichi + muki)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = hashiruByo + def.Nokori,
		koshin = function(t: number)
			-- 書き終えた字（書けた割合 1）のまま走る
			fudeWoOku(dogu, fudeList, katachi, menAt(t), 1, 0, kasureOf(t - hashiruByo, def.Nokori))
		end,
		kesu = function()
			fudeWoKesu(fudeList)
		end,
	})
	local fude = fudeList[#fudeList]
	if fude then
		chigireWoTobasu(dogu, def, menAt(0).Position, muki, fude.iro, 1)
	end
end

local function egakiteOf(katachi: Katachi): KataEgakuDogu.Egakite
	return {
		hajime = function(dogu: Dogu, bamen: Bamen)
			if katachi.tobu then
				omojiWoKaku(dogu, bamen, katachi)
			elseif katachi.kakuMae then
				kakiHajime(dogu, bamen, katachi)
			elseif katachi.chirasu then
				arashi(dogu, bamen)
			end
		end,
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			if katachi.chirasu then
				kakiChirasu(dogu, bamen, katachi, ban, kazu)
			elseif katachi.tobu then
				tobasu(dogu, bamen)
			elseif katachi.hashiru then
				hashiru(dogu, bamen, katachi)
			else
				kaku(dogu, bamen, katachi, ban)
			end
		end,
	}
end

-- 種類ごとの描き手（IchiyaHarai・IchiyaHane・IchiyaHitofude・IchiyaOmoji・IchiyaRanbu）
local hyo: { [string]: KataEgakuDogu.Egakite } = {}
for kind, katachi in IchiyaEnshutsu.KATACHI do
	hyo[kind] = egakiteOf(katachi)
end

return hyo
