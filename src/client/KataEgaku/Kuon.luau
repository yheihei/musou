--!strict
-- 久遠（KariKuon。武器は鬼火）の通常 3 段・鬼火の輪・乱舞の見た目の描き手（#471）。種類（型の Enshutsu の Kind）→ 描き手の表を
-- 返す（形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・
-- 予兆の印・骨の動きには触らない。位置の計算は ReplicatedStorage.Shared の KuonEnshutsu。猫の目と鬼火（判定なし）の印・
-- 火の玉・炎はサーバーの KataOkiService が出す。
--
-- 見分けは「青い炎の絵」（ArashiDogu.HONOO。#649。本人 2026-12-26「チャージとかが微妙」。前は光る玉と箱で、火に見えなかった）。通常と
-- チャージは、炎の札と、濃い藍を敷いた青い筆で描く。光る部品・光の足し込み・煙・小さな光の粒は使わない。
-- - KuonTsume（猫の爪）: 当たりで、判定の箱の幅いっぱいに、右上から左下へ走る三本の太い爪痕（上下に濃い藍の縁）
-- - KuonHarai（鬼火払い）: 当たりで、扇の内側を左から右へ走る青い筆の弧。筆の通った順に、弧の上に炎が点いて上へ消える
-- - KuonHaze（鬼火爆ぜ）: 予備動作の間、頭の上に掲げた炎を足もとへ叩き落とす。当たりで、落ちた所から炎が左右と奥へ噴き上がり、
--   地面を筆の輪が走る
-- - KuonOnibiWa（鬼火の輪）: 予備動作の間、体の周りを炎が巡り、当たりで流れ星の形になって判定の円の縁へ飛ぶ。着いた縁に沿って
--   青い炎が立ちのぼる（#555）。カメラを揺らす
-- - KuonRanbu（乱舞。#549。わいへい 2026-12-15「炎がめちゃくちゃふってくるような感じ」）: 頭上で鬼火が巡り、空から尾を引く火の玉が
--   斜めに降り注ぐ。当たりの時刻に着く玉と、その間に絶え間なく着く玉を混ぜ、着いた所で炎が噴き、何本かは火柱になる。
--   締めは一斉に落ちて、火柱が並び立つ。輪と煙
-- 時刻は bamen.timeline（予備動作と判定の時刻）から、届く速さと残る長さは型の Enshutsu の Nobi・Nokori から決める。
-- 通常とチャージの Iro は筆の青、Iro2 は下に敷く濃い藍、Kazu は炎の数（下の表の始めから。猫の爪では使わない）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KuonEnshutsu = require(ReplicatedStorage.Shared.KuonEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Ten = KuonEnshutsu.Ten

-- 乱舞の締めの煙の粒の大きさと速さ
local KEMURI_OKISA = 1.6
local KEMURI_HAYASA = 6
-- 通常とチャージの札は、出す前から同じ大きさ・見えない濃さで出しておく（BillboardGui の絵は、初めて出してから約 0.4 秒写らない）
local ATATAME = 0.98
-- 同じ所に重ねる筆の描く順（ZOffset。下の濃い藍・上の青）と、濃い藍の透明度
local SHITA_OKU = 0.2
local UE_OKU = 0.3
local SHITA_TOUMEI = 0.15
-- 猫の爪: 1 本の筆の幅（始めと終わり。絵の入りは太く切れているので、始めを細くして爪の形にする）、下の藍の幅の倍率、隣の爪との間、箱の奥行きに対する弧の半径、箱の横の縁から内へ空ける幅、
-- 真ん中の高さ（操作キャラの頭の上に出す）、右上がりの傾き（度）、真ん中の爪の開きの上限（度。外の 2 本は箱の幅で短くなる）、
-- 外の爪が遅れて走る割合（Nobi に対して）、走りきってから消え始めるまで（Nokori の割合）
local TSUME_HABA = { 0.45, 1.1 }
local TSUME_SHITA_HABA = 1.7
local TSUME_AIDA = 1.1
local TSUME_OKU = 0.55
local TSUME_FUCHI = 0.2
local TSUME_TAKASA = 4.6
local TSUME_KATAMUKI = 48
local TSUME_HIRAKI = 110
local TSUME_OKURE = 0.35
-- 開きの狭い筆でも、走る透明度の 9 点が読まれる節の数
local TSUME_FUSHI = 8
local TSUME_TOMARU = 0.25
-- 鬼火払い: 筆の幅（始めと終わり）、下の藍の幅の倍率、右の終わりへ上がる傾き（度）、筆が消えきる所（Nokori の割合）
local HARAI_HABA = { 1.9, 2.2 }
local HARAI_SHITA_HABA = 1.35
local HARAI_KATAMUKI = 4
local HARAI_KIERU = 0.8
-- 払いの弧に点く炎: 弧の上の所（始め 0〜終わり 1。真ん中は操作キャラの陰に入るので空ける）、絵のコマ、札の大きさ（炎はこの 0.8 倍ほど）
local HARAI_HONOO = {
	{ wari = 0.08, koma = 1, okisa = 3.8 },
	{ wari = 0.3, koma = 4, okisa = 3.5 },
	{ wari = 0.7, koma = 1, okisa = 3.7 },
	{ wari = 0.92, koma = 3, okisa = 4 },
}
-- 筆が通ってから点くまでの秒、膨らむ秒、弧から浮かす高さ、消えながら上る高さ、消え始める所（Nokori の割合）
local HARAI_OKURE = 0.04
local HARAI_MOERU = 0.05
local HARAI_UKI = 0.9
local HARAI_NOBORU = 1.4
local HARAI_NOKORU = 0.4
-- 鬼火爆ぜの、掲げる炎の札の大きさと、札に重ねる炎の粒の大きさ・1 秒に出す数（札が写るまでの間も、手に炎が見えるように多く出す）
local HAZE_TAMA = 3.4
local HAZE_O = { okisa = 2.4, kazu = 22 }
-- 爆ぜる炎: 体の前から右回りの向き（度）、判定の半径に対する距離、札の大きさ、絵のコマ、点く遅れ（秒）。soto の炎は、画面の
-- 外側へ穂先が巻く絵を使う
local HAZE_HONOO = {
	{ muki = 38, wari = 0.62, okisa = 5.8, koma = 4, okure = 0 },
	{ muki = -38, wari = 0.62, okisa = 5.6, koma = 4, okure = 0.015 },
	{ muki = 180, wari = 0.36, okisa = 7.6, koma = 1, okure = 0.03 },
	{ muki = 80, wari = 0.82, okisa = 5, koma = 1, okure = 0.03, soto = true },
	{ muki = -80, wari = 0.82, okisa = 4.8, koma = 1, okure = 0.045, soto = true },
}
-- 札の根もとの余白（絵の高さの割合）、画面の外側への傾き（度）、消えながら上る高さ、消え始める所（Nokori の割合）
local HAZE_YOHAKU = 0.08
local HAZE_KATAMUKI = 14
local HAZE_NOBORU = 1.6
local HAZE_NOKORU = 0.35
-- 爆ぜの筆の輪: 始めの半径、縁に着く秒（Nobi の倍率）、上と下の筆の幅、地面から浮かす高さ、薄れ始める所（Nokori の割合）
local HAZE_WA_UCHI = 1.5
local HAZE_WA_TSUKU = 1.4
local HAZE_WA_HABA = { 1.1, 2.6 }
local HAZE_WA_UKI = 0.35
local HAZE_WA_NOKORU = 0.25
-- 巡る鬼火: 札の大きさと 1 つずつの倍率、灯り始めと灯りきり（予備動作の割合）
local MEGURU_OKISA = 4
local MEGURU_BAI = { 1, 0.84, 1.1, 0.9, 1.04, 0.8 }
local MEGURU_TOMORU = { 0.28, 0.42 }
-- 弾けて飛ぶ鬼火: 札の大きさ（いちばん小さい倍率でも、頭から尾までが 4 を超える）、着く所の地面からの高さ、着いてから消えるまで
-- （Nokori の割合）
local TOBU_OKISA = 5.4
local TOBU_SHITA = 1.4
local TOBU_KIERU = 0.55
-- 巡る鬼火の炎の粒の尾（大きさ・1 秒に出す数。当たりで縁に立つ炎の絵の読み込みも兼ねる）と、尾の粒の秒
local MEGURU_O = { okisa = 1.4, kazu = 10 }
local O_BYO = 0.28
-- 鬼火の輪の縁に立つ炎。点の数、判定の半径に対する割合、1 点に出す数、出す点の下限（ArashiDogu.herasu の割合）、カメラから
-- この距離より近い点には出さない（画面を炎が覆う）、大きさ・秒・速さ
local FUCHI_KAMERA = 11
-- 1 コマに出す縁の点の数と、出し始める所（Nobi の割合。鬼火が縁へ着く頃）
local FUCHI_KOMA = 4
local FUCHI_HAJIME = 0.4
local FUCHI_TEN = 14
local FUCHI_HANKEI = 0.93
local FUCHI_KAZU = 2
local FUCHI_DASU = 0.6
local FUCHI_OKISA = 2.6
local FUCHI_BYO = NumberRange.new(0.45, 0.75)
local FUCHI_HAYASA = NumberRange.new(7, 13)
-- 予備動作の間に少しずつ作る部品（縁の炎の元・筆の輪）を作り終える、予備動作の割合
local SHITAKU = 0.7
-- 炎の絵のうち、流れ星の形（右上へ尾を引く）のコマと、その尾の向き（真上から時計回り。度）、絵の枠に対する炎の大きさの割り増し
local NAGARE_KOMA = 2
local NAGARE_MUKI = 42
local NAGARE_BAI = 2.9
local SHIRO = Color3.new(1, 1, 1)
-- 1 フレームに出す着弾の炎の数の上限（締めで 24 発が同時に着くと 2 ms を超えた。残りは次のフレームから）
local CHAKUDAN_HITOKOMA = 5
-- 炎の絵に掛ける薄い青（重なっても白く飛ばさない）
local HONOO_IRO = Color3.fromRGB(165, 208, 255)
-- 地面の輪の太さといちばん濃いときの透明度
local WA_FUTOSA = 0.45
local WA_TOUMEI = 0.25
-- カメラから見て操作キャラの手前に重なる部品（dogu.temaeOf。#307）は透かす。重なりきった時の透明度と、重なりを見る幅
local TEMAE_TOUMEI = 0.9
local TEMAE_HABA = 2

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local muki = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local here = root.Position
	local ashi = Vector3.new(here.X, ashimoto, here.Z)
	return CFrame.lookAt(ashi, ashi + muki)
end

local function ichiOf(base: CFrame, ten: Ten): Vector3
	return base * Vector3.new(ten.migi, ten.takasa, -ten.mae)
end

-- 操作キャラの手前に重なる部品を透かした透明度
local function temaeDe(dogu: Dogu, ichi: Vector3, toumei: number): number
	return toumei + math.max(TEMAE_TOUMEI - toumei, 0) * dogu.temaeOf(ichi, TEMAE_HABA)
end

-- 弧の帯（KataKazari.koObi と同じ base・hankei・hiraki）の、始めから終わりへ 9 点の透明度。両端は hashi、ほかは toumei。
-- 操作キャラの手前に重なる所は透かす
local function koNoToumei(
	dogu: Dogu,
	base: CFrame,
	hankei: number,
	hiraki: number,
	toumei: number,
	hashi: number
): { number }
	local result: { number } = {}
	for index = 0, 8 do
		local ten = (base * CFrame.Angles(0, hiraki * (index / 8 - 0.5), 0) * CFrame.new(0, 0, -hankei)).Position
		result[index + 1] = temaeDe(dogu, ten, if index == 0 or index == 8 then hashi else toumei)
	end
	return result
end

-- 予備動作の間に作った物を、判定の時刻に放つ。tame は当たりまで毎フレーム（t は型を出し始めてからの秒、base は足もとの座標）、
-- hanatsu は当たりで 1 回呼び、当たりからの秒で姿を決める関数を返す。放った後は dogu.tasu で動かすので、型が途中で終わっても最後まで
-- 薄れて消える。放つ前に型が終わったら、その場で katazuke を呼ぶ
local function tametehanatsu(
	dogu: Dogu,
	bamen: Bamen,
	nagasa: number,
	tame: (t: number, base: CFrame) -> (),
	hanatsu: (base: CFrame) -> (t: number) -> (),
	katazuke: () -> ()
)
	local hits = ActionState.hits(bamen.timeline)
	local atariAt = if hits[1] then hits[1].at else bamen.timeline.Startup
	local hanatta = false
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		if hanatta then
			return
		end
		local base = kijunOf(root, ashimoto)
		if t < atariAt then
			tame(t, base)
			return
		end
		hanatta = true
		dogu.tasu({
			hajime = os.clock() - (t - atariAt),
			nagasa = nagasa,
			koshin = hanatsu(base),
			kesu = katazuke,
		})
	end
	table.insert(bamen.jotai.kesu, function()
		if not hanatta then
			katazuke()
		end
	end)
end

-- 座標が、前に置いた所から動いたか（地面の高さは、動いた時だけ測り直す）
local function ugoita(mae: CFrame?, ima: CFrame): boolean
	return not mae or (mae.Position - ima.Position).Magnitude > 0.2 or mae.LookVector:Dot(ima.LookVector) < 0.999
end

-- 札を並べる見えない台
local function daiWo(dogu: Dogu, bamen: Bamen): Part
	local dai = dogu.buhin(Vector3.one * 0.2, dogu.iroOf(bamen.def.Iro), 1)
	dai.Position = bamen.root.Position
	return dai
end

-- 札の後ろに残す炎の粒（まだ出さない）
local function oWo(fuda: ArashiDogu.Fuda, o: { okisa: number, kazu: number }): ParticleEmitter
	return ArashiDogu.tsubu(fuda.basho, {
		Color = ColorSequence.new(HONOO_IRO),
		Size = NumberSequence.new(o.okisa, o.okisa * 0.3),
		Transparency = NumberSequence.new(0.35, 1),
		Lifetime = NumberRange.new(O_BYO),
		Speed = NumberRange.new(0.5),
		Rotation = NumberRange.new(-20, 20),
		Rate = o.kazu,
	}, ArashiDogu.HONOO)
end

-- 点いてから t 秒の炎の、大きさの倍率と、消える進み（0〜1）。moeru 秒で膨らんで落ち着き、kie 秒から owari 秒までに消える
local function honooOf(t: number, moeru: number, kie: number, owari: number): (number, number)
	local a = math.clamp(t / moeru, 0, 1)
	local okisa = if t < moeru then 0.45 + 0.7 * (1 - (1 - a) ^ 2) else 1.15 - 0.15 * math.clamp(t / moeru - 1, 0, 1)
	return okisa, math.clamp((t - kie) / math.max(owari - kie, 0.01), 0, 1)
end

-- 札を隠して、台と一緒に数フレームに分けて消す
local function fudaWoKatazukeru(dogu: Dogu, fudaList: { ArashiDogu.Fuda }, dais: { Instance })
	local list: { Instance } = {}
	for _, fuda in fudaList do
		ArashiDogu.fudaWoKakusu(fuda)
		table.insert(list, fuda.gui)
	end
	table.move(dais, 1, #dais, #list + 1, list)
	ArashiDogu.katazukeru(dogu, list)
end

-- 猫の爪: 先の細い筆の一筆 3 本（真ん中が長い）が、体の前を右上から左下へ走って、始めの側から消える
local function tsume(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local hit = bamen.kata.Hits[1]
	local range, width = hit and hit.Shape.Range, hit and hit.Shape.Width
	if not range or not width then
		return
	end
	local katamuki = math.rad(TSUME_KATAMUKI)
	local hankei = range * TSUME_OKU
	local moto = kijunOf(bamen.root, bamen.ashimoto) * CFrame.new(0, TSUME_TAKASA, 0) * CFrame.Angles(0, 0, katamuki)
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local kazu = math.max(math.floor(def.Kazu), 1)
	local list: { { shita: KataKazari.Obi, ue: KataKazari.Obi, toumei: { number }, okure: number } } = {}
	for index = 1, kazu do
		local ban = index - (kazu + 1) / 2
		-- 傾けた筆の端が、箱の幅の内に収まる開き
		local atsumi = math.abs(ban) * TSUME_AIDA + TSUME_HABA[2] * TSUME_SHITA_HABA / 2
		local yoko = (width / 2 - TSUME_FUCHI - atsumi * math.sin(katamuki)) / math.cos(katamuki)
		local hiraki = math.min(math.asin(math.clamp(yoko / hankei, 0.1, 1)) * 2, math.rad(TSUME_HIRAKI))
		local base = moto * CFrame.new(0, ban * TSUME_AIDA, 0)
		local function fude(bai: number, color: Color3, oku: number): KataKazari.Obi
			local obi = KataKazari.koObi(
				dogu,
				base,
				hankei,
				0,
				hiraki,
				TSUME_HABA[1] * bai,
				TSUME_HABA[2] * bai,
				KataKazari.E.HITO_YAIBA,
				color,
				0
			)
			obi.beam.ZOffset = oku
			obi.beam.Segments = math.max(obi.beam.Segments, TSUME_FUSHI)
			return obi
		end
		list[index] = {
			shita = fude(TSUME_SHITA_HABA, iro2, SHITA_OKU),
			ue = fude(1, iro, UE_OKU),
			toumei = koNoToumei(dogu, base, hankei, hiraki, 0, 0),
			okure = def.Nobi * TSUME_OKURE * math.abs(ban),
		}
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kie = def.Nobi + def.Nokori * TSUME_TOMARU
			local ato = math.clamp((t - kie) / (def.Nokori * (1 - TSUME_TOMARU)), 0, 1)
			for _, one in list do
				local saki = math.clamp((t - one.okure) / def.Nobi, 0, 1)
				KataKazari.hitoWoMiseru(one.shita, 0, 1, saki, ato, one.toumei)
				KataKazari.hitoWoMiseru(one.ue, 0, 1, saki, ato, one.toumei)
			end
		end,
		kesu = function()
			for _, one in list do
				one.shita.dai:Destroy()
				one.ue.dai:Destroy()
			end
		end,
	})
end

-- 鬼火払い: 扇の内側を左から右へ走る青い筆と、その通った順に点く炎
local function harai(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local katachi = KuonEnshutsu.haraiOf(bamen.kata)
	if not katachi then
		return
	end
	local dai = daiWo(dogu, bamen)
	local honoo: { ArashiDogu.Fuda } = {}
	for index = 1, math.min(math.floor(def.Kazu), #HARAI_HONOO) do
		honoo[index] = ArashiDogu.fuda(dai, ArashiDogu.HONOO, HARAI_HONOO[index].koma, HONOO_IRO)
	end
	local function fudeWo(bai: number, color: Color3, oku: number): KataKazari.Obi
		local obi = KataKazari.koObi(
			dogu,
			CFrame.identity,
			katachi.hankei,
			0,
			katachi.hiraki,
			HARAI_HABA[1] * bai,
			HARAI_HABA[2] * bai,
			KataKazari.E.HITO,
			color,
			0
		)
		obi.beam.ZOffset = oku
		return obi
	end
	local shita = fudeWo(HARAI_SHITA_HABA, dogu.iroOf(def.Iro2), SHITA_OKU)
	local ue = fudeWo(1, dogu.iroOf(def.Iro), UE_OKU)
	-- 弧は右の端から始まるので、上下を返して左の端から走らせる（左右が入れ替わる）
	local function koOf(base: CFrame): CFrame
		return base
			* CFrame.new(0, katachi.takasa, 0)
			* CFrame.Angles(0, 0, math.rad(HARAI_KATAMUKI))
			* CFrame.Angles(0, 0, math.pi)
	end
	local function tenOf(ko: CFrame, wari: number): Vector3
		local kakudo = katachi.hiraki * (wari - 0.5)
		return (ko * CFrame.Angles(0, kakudo, 0) * CFrame.new(0, 0, -katachi.hankei)).Position
			+ Vector3.new(0, HARAI_UKI, 0)
	end
	local nagasa = KataEnshutsu.nagasaOf(def)
	local function atatameru(base: CFrame)
		local ko = koOf(base)
		for index, fuda in honoo do
			local item = HARAI_HONOO[index]
			ArashiDogu.fudaWoOku(dogu, fuda, tenOf(ko, item.wari), item.okisa, ATATAME, 0, true)
		end
	end
	tametehanatsu(dogu, bamen, nagasa, function(_t: number, base: CFrame)
		atatameru(base)
	end, function(base: CFrame)
		atatameru(base)
		local ko = koOf(base)
		shita.dai.CFrame = ko
		ue.dai.CFrame = ko
		local koi = koNoToumei(dogu, ko, katachi.hankei, katachi.hiraki, SHITA_TOUMEI, SHITA_TOUMEI)
		local ao = koNoToumei(dogu, ko, katachi.hankei, katachi.hiraki, 0, 0)
		return function(t: number)
			local saki = math.clamp(t / def.Nobi, 0, 1)
			local ato = math.clamp((t - def.Nobi) / (def.Nokori * HARAI_KIERU), 0, 1)
			KataKazari.hitoWoMiseru(shita, 0, 1, saki, ato, koi)
			KataKazari.hitoWoMiseru(ue, 0, 1, saki, ato, ao)
			for index, fuda in honoo do
				local item = HARAI_HONOO[index]
				local tomoru = def.Nobi * item.wari + HARAI_OKURE
				if t >= tomoru then
					local okisa, kieru = honooOf(t - tomoru, HARAI_MOERU, def.Nokori * HARAI_NOKORU, nagasa - tomoru)
					local ichi = tenOf(ko, item.wari) + Vector3.new(0, HARAI_NOBORU * kieru, 0)
					ArashiDogu.fudaWoOku(dogu, fuda, ichi, item.okisa * okisa * (1 - 0.3 * kieru), kieru ^ 1.5, 0)
				end
			end
		end
	end, function()
		fudaWoKatazukeru(dogu, honoo, { shita.dai, ue.dai, dai })
	end)
end

-- 乱舞の締めの、地面の輪と煙
local function hazeru(dogu: Dogu, bamen: Bamen, chushin: Vector3)
	local def = bamen.def
	local iro = dogu.iroOf(def.Iro)
	dogu.hirogaruWa(def, CFrame.new(chushin + Vector3.new(0, 0.2, 0)), bamen.hankei, iro, WA_FUTOSA, WA_TOUMEI)
	dogu.chirasu(chushin + Vector3.new(0, 1, 0), dogu.KEMURI, iro, def.Kazu, KEMURI_OKISA, KEMURI_HAYASA)
	dogu.shime(def, bamen.root.Position, bamen.hankei)
end

-- 鬼火爆ぜ: 頭の上に掲げた炎を足もとへ叩き落とし、当たりで、落ちた所から炎が左右と奥へ噴き上がる。地面を筆の輪が走る
local function haze(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local hankei = bamen.hankei
	local dai = daiWo(dogu, bamen)
	local te = ArashiDogu.fuda(dai, ArashiDogu.HONOO, 1, HONOO_IRO)
	local o = oWo(te, HAZE_O)
	local honoo: { ArashiDogu.Fuda } = {}
	for index = 1, math.min(math.floor(def.Kazu), #HAZE_HONOO) do
		local fuda = ArashiDogu.fuda(dai, ArashiDogu.HONOO, HAZE_HONOO[index].koma, HONOO_IRO)
		-- 炎の根もとを札の基準にする（膨らんでも地面から離れない）
		fuda.gui.SizeOffset = Vector2.new(0, 0.5 - HAZE_YOHAKU)
		honoo[index] = fuda
	end
	local waUe: KataKazari.Wa? = nil
	local waShita: KataKazari.Wa? = nil
	local kumu = ArashiDogu.kumu({
		function()
			local wa = KataKazari.wa(dogu, HAZE_WA_HABA[2], KataKazari.E.OMOI, dogu.iroOf(def.Iro2), 0, true)
			for _, beam in wa.beams do
				beam.ZOffset = SHITA_OKU
			end
			waShita = wa
		end,
		function()
			local wa = KataKazari.wa(dogu, HAZE_WA_HABA[1], KataKazari.E.OMOI, dogu.iroOf(def.Iro), 0, true)
			for _, beam in wa.beams do
				beam.ZOffset = UE_OKU
			end
			waUe = wa
		end,
	}, bamen.timeline.Startup * SHITAKU)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local ten: { Vector3 } = {}
	local okiba: CFrame? = nil
	-- 炎の立つ所を決めて、見えない濃さで出しておく
	local function oku(base: CFrame)
		if not ugoita(okiba, base) then
			return
		end
		okiba = base
		for index, fuda in honoo do
			local item = HAZE_HONOO[index]
			local kakudo, r = math.rad(item.muki), hankei * item.wari
			local ichi = base * Vector3.new(math.sin(kakudo) * r, 0, -math.cos(kakudo) * r)
			ten[index] = Vector3.new(ichi.X, jimenOf(ichi.X, ichi.Z), ichi.Z)
			ArashiDogu.fudaWoOku(dogu, fuda, ten[index], item.okisa, ATATAME, 0, true)
		end
	end
	local yobi = bamen.timeline.Startup
	local nagasa = KataEnshutsu.nagasaOf(def)
	tametehanatsu(dogu, bamen, nagasa, function(t: number, base: CFrame)
		kumu(t)
		oku(base)
		local ichi = ichiOf(base, KuonEnshutsu.hazeTamaOf(if yobi > 0 then t / yobi else 1))
		ArashiDogu.fudaWoOku(dogu, te, ichi, HAZE_TAMA, 0, 0)
		-- 操作キャラの手前に重なる間は、粒を出さない
		o.Enabled = dogu.temaeOf(ichi, TEMAE_HABA) < 0.5
	end, function(base: CFrame)
		oku(base)
		ArashiDogu.fudaWoKakusu(te)
		o.Enabled = false
		local naka = ichiOf(base, KuonEnshutsu.hazeTamaOf(1))
		-- 画面の外側へ傾け、外の炎は穂先が外へ巻く絵にする（左へ巻く絵は 3 番目だけ）
		local camera = workspace.CurrentCamera
		local katamuki: { number } = {}
		for index, fuda in honoo do
			local muki = ten[index] - base.Position
			local yoko = if camera and muki.Magnitude > 0.1 then muki.Unit:Dot(camera.CFrame.RightVector) else 0
			katamuki[index] = HAZE_KATAMUKI * yoko
			if HAZE_HONOO[index].soto and yoko < 0 then
				ArashiDogu.komaWoKaeru(fuda.label, ArashiDogu.HONOO, 3)
			end
		end
		local waBase = CFrame.new(base.Position + Vector3.new(0, HAZE_WA_UKI, 0))
		local soto = hankei - HAZE_WA_HABA[2] / 2
		return function(t: number)
			for index, fuda in honoo do
				local item = HAZE_HONOO[index]
				local keika = t - item.okure
				if keika >= 0 then
					local okisa, kieru = honooOf(keika, def.Nobi, def.Nokori * HAZE_NOKORU, nagasa - item.okure)
					local susumi = 1 - (1 - math.clamp(keika / def.Nobi, 0, 1)) ^ 2
					local ichi = naka:Lerp(ten[index], susumi) + Vector3.new(0, HAZE_NOBORU * kieru, 0)
					ArashiDogu.fudaWoOku(dogu, fuda, ichi, item.okisa, kieru ^ 1.5, katamuki[index])
					-- 消える時は細く伸びる
					fuda.gui.Size =
						UDim2.fromScale(item.okisa * okisa * (1 - 0.35 * kieru), item.okisa * okisa * (1 + 0.1 * kieru))
				end
			end
			local a = math.clamp(t / (def.Nobi * HAZE_WA_TSUKU), 0, 1)
			local r = HAZE_WA_UCHI + (soto - HAZE_WA_UCHI) * (1 - (1 - a) ^ 2)
			local usui = def.Nobi + def.Nokori * HAZE_WA_NOKORU
			local ato = math.clamp((t - usui) / (nagasa - usui), 0, 1)
			if waShita and waUe then
				KataKazari.waWoOku(waShita, waBase, r)
				KataKazari.waWoOku(waUe, waBase + Vector3.new(0, 0.05, 0), r)
				KataKazari.waWoMiseru(waShita, SHITA_TOUMEI + (1 - SHITA_TOUMEI) * ato)
				KataKazari.waWoMiseru(waUe, ato)
			end
		end
	end, function()
		local dais: { Instance } = { dai }
		for _, wa in { waShita, waUe } do
			table.insert(dais, (wa :: KataKazari.Wa).dai)
		end
		fudaWoKatazukeru(dogu, honoo, dais)
	end)
end

-- 縁の炎の元 1 つ（まだ出さない。置く所は出す時に決める）
local function fuchiWo(dogu: Dogu, color: Color3): { dai: Part, honoo: ParticleEmitter }
	local dai = dogu.buhin(Vector3.new(0.6, 0.4, 0.6), color, 1)
	local honoo = ArashiDogu.tsubu(dai, {
		Color = ColorSequence.new(HONOO_IRO),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, FUCHI_OKISA * 0.5),
			NumberSequenceKeypoint.new(0.3, FUCHI_OKISA),
			NumberSequenceKeypoint.new(1, FUCHI_OKISA * 0.6),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = FUCHI_BYO,
		Speed = FUCHI_HAYASA,
		SpreadAngle = Vector2.new(8, 8),
		Rotation = NumberRange.new(-20, 20),
		EmissionDirection = Enum.NormalId.Top,
	}, ArashiDogu.HONOO)
	return { dai = dai, honoo = honoo }
end

-- 鬼火の輪: 体の周りを巡る炎が、当たりで流れ星の形になって判定の円の縁へ飛び、着いた縁に沿って青い炎が立ちのぼる。
-- 部品は予備動作の間に作り終え、当たりのコマでは絵のコマを替えるだけにする（当たりのコマの重さを上限に収める）
local function wa(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local hankei = bamen.hankei
	local yobi = bamen.timeline.Startup
	local kazu = math.max(math.floor(def.Kazu), 1)
	local dai = daiWo(dogu, bamen)
	local onibi: { ArashiDogu.Fuda } = {}
	local oList: { ParticleEmitter } = {}
	for index = 1, kazu do
		-- 流れ星でない 3 つの形を順に使う
		onibi[index] = ArashiDogu.fuda(dai, ArashiDogu.HONOO, ({ 1, 3, 4 })[index % 3 + 1], HONOO_IRO)
		oList[index] = oWo(onibi[index], MEGURU_O)
	end
	local function baiOf(index: number): number
		return MEGURU_BAI[(index - 1) % #MEGURU_BAI + 1]
	end
	local fuchi: { { dai: Part, honoo: ParticleEmitter } } = {}
	local shigoto: { () -> () } = {}
	for index = 1, FUCHI_TEN do
		shigoto[index] = function()
			fuchi[index] = fuchiWo(dogu, dogu.iroOf(def.Iro))
		end
	end
	local kumu = ArashiDogu.kumu(shigoto, yobi * SHITAKU)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	-- 弾けた鬼火の着く所
	local tsuku: { Vector3 } = {}
	local okiba: CFrame? = nil
	local function oku(base: CFrame)
		if not ugoita(okiba, base) then
			return
		end
		okiba = base
		for index = 1, kazu do
			local saki = ichiOf(base, KuonEnshutsu.tobuOf(KuonEnshutsu.wakaOf(hankei, yobi, yobi, index, kazu), hankei))
			tsuku[index] = Vector3.new(saki.X, jimenOf(saki.X, saki.Z) + TOBU_SHITA, saki.Z)
		end
	end
	tametehanatsu(
		dogu,
		bamen,
		math.max(KataEnshutsu.nagasaOf(def), def.Nobi + FUCHI_BYO.Max + 0.1),
		function(t: number, base: CFrame)
			kumu(t)
			oku(base)
			local a = if yobi > 0 then t / yobi else 1
			local tomotta = math.clamp((a - MEGURU_TOMORU[1]) / (MEGURU_TOMORU[2] - MEGURU_TOMORU[1]), 0, 1)
			for index, fuda in onibi do
				local ichi = ichiOf(base, KuonEnshutsu.wakaOf(hankei, yobi, t, index, kazu))
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					ichi,
					MEGURU_OKISA * baiOf(index),
					ATATAME * (1 - tomotta),
					0,
					tomotta <= 0
				)
				-- 操作キャラの手前に重なる間は、尾を出さない
				oList[index].Enabled = dogu.temaeOf(ichi, TEMAE_HABA) < 0.5
			end
		end,
		function(base: CFrame)
			oku(base)
			local hajime: { Vector3 } = {}
			for index, fuda in onibi do
				hajime[index] = ichiOf(base, KuonEnshutsu.wakaOf(hankei, yobi, yobi, index, kazu))
				ArashiDogu.komaWoKaeru(fuda.label, ArashiDogu.HONOO, NAGARE_KOMA)
				oList[index].Enabled = false
			end
			local chushin = base.Position
			local tsugi = 1
			return function(t: number)
				local a = math.clamp(t / def.Nobi, 0, 1)
				local susumi = 1 - (1 - a) ^ 2
				local kieru = math.clamp((t - def.Nobi) / (def.Nokori * TOBU_KIERU), 0, 1)
				for index, fuda in onibi do
					local moto, saki = hajime[index], tsuku[index]
					-- 尾が飛んできた方を向くように、札を回す
					ArashiDogu.fudaWoOku(
						dogu,
						fuda,
						moto:Lerp(saki, susumi),
						TOBU_OKISA * baiOf(index) * (1 - 0.3 * kieru),
						kieru,
						ArashiDogu.gamenKakudoOf(moto - saki) - NAGARE_MUKI
					)
				end
				if t < def.Nobi * FUCHI_HAJIME then
					return
				end
				-- 判定の円の縁に沿って、青い炎が立ちのぼる。1 コマに FUCHI_KOMA 点ずつ。操作キャラの手前に重なる点・体のすぐそばの点・
				-- カメラに近い点には出さない
				local camera = workspace.CurrentCamera
				for _ = 1, FUCHI_KOMA do
					if tsugi > FUCHI_TEN then
						return
					end
					local kakudo = math.pi * 2 * tsugi / FUCHI_TEN
					local x = chushin.X + math.sin(kakudo) * hankei * FUCHI_HANKEI
					local z = chushin.Z + math.cos(kakudo) * hankei * FUCHI_HANKEI
					local ichi = Vector3.new(x, jimenOf(x, z) + 0.4, z)
					local item = fuchi[tsugi]
					tsugi += 1
					local chikai = camera and (ichi - camera.CFrame.Position).Magnitude < FUCHI_KAMERA
					if item and not chikai and ArashiDogu.herasu(dogu, ichi, 3) >= FUCHI_DASU then
						item.dai.CFrame = CFrame.new(ichi)
						item.honoo:Emit(FUCHI_KAZU)
					end
				end
			end
		end,
		function()
			local dais: { Instance } = {}
			for _, item in fuchi do
				table.insert(dais, item.dai)
			end
			table.insert(dais, dai)
			fudaWoKatazukeru(dogu, onibi, dais)
		end
	)
end

-- 着いた所で噴く炎・火柱の炎・火の粉の元
type Funki = { dai: Part, honoo: ParticleEmitter, hashira: ParticleEmitter, hinoko: ParticleEmitter }
-- 乱舞を出している個体の見た目 → 噴く炎の元（見た目が消えたら一緒に消える）
local funkiOf: { [KataEgakuDogu.Jotai]: { Funki } } = setmetatable({}, { __mode = "k" }) :: any

-- 乱舞を出している個体の見た目 → 当たりごとの火柱の根元の高さ（測った所。番号は ban * 100 + 何本目か）
local nemotoOf: { [KataEgakuDogu.Jotai]: { [number]: number } } = setmetatable({}, { __mode = "k" }) :: any

-- 降る火の玉 1 つ（流れ星の形の炎の札と、同じ取り付け点から後ろに残す炎の粒）
type Hinotama = { fuda: ArashiDogu.Fuda, honoo: ParticleEmitter, ban: number }

-- 炎の粒
local function honooWo(
	dai: Part,
	okisa: NumberSequence,
	byo: NumberRange,
	hayasa: NumberRange,
	hiraki: number
): ParticleEmitter
	return ArashiDogu.tsubu(dai, {
		Color = ColorSequence.new(HONOO_IRO),
		Size = okisa,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = byo,
		Speed = hayasa,
		SpreadAngle = Vector2.new(hiraki, hiraki),
		Rotation = NumberRange.new(-20, 20),
		EmissionDirection = Enum.NormalId.Top,
	}, ArashiDogu.HONOO)
end

local function hinotamaWoTsukuru(dai: BasePart): Hinotama
	local fuda = ArashiDogu.fuda(dai, ArashiDogu.HONOO, NAGARE_KOMA, HONOO_IRO)
	local honoo =
		honooWo(fuda.basho, NumberSequence.new(2.2, 0.6), NumberRange.new(0.1, 0.18), NumberRange.new(0, 2), 180)
	honoo.Rate = 22
	return { fuda = fuda, honoo = honoo, ban = 0 }
end

-- 乱舞の予備動作から最後の当たりまで: 頭上で鬼火が巡り、空から火の玉が降り注ぐ
local function ranbuHajime(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local kazu = math.max(math.floor(def.Kazu), 1)
	local jikoku: { number } = {}
	for index, hit in ActionState.hits(bamen.timeline) do
		jikoku[index] = hit.at
	end
	local saigo = jikoku[#jikoku]
	local iro = dogu.iroOf(def.Iro)
	local ame = KuonEnshutsu.ameOf(bamen.kata, jikoku)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local zujo: { ArashiDogu.Fuda } = {}
	local zujoDai = dogu.buhin(Vector3.one * 0.2, iro, 1)
	-- 降る玉の取り付け点を全部載せる台（動かさない）
	local tamaDai = dogu.buhin(Vector3.one * 0.2, iro, 1)
	tamaDai.Position = bamen.root.Position
	local tamaList: { Hinotama } = {}
	local hazeList: { Funki } = {}
	-- 着く所（地面の高さ）。当たりの間にまとめて測ると重いので、部品と一緒に予備動作の間に少しずつ測る
	local hajimeNo = Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z)
	local jimen: { Vector3 } = {}
	local sora: ParticleEmitter? = nil
	local soraDai: Part? = nil
	local shigoto: { () -> () } = {}
	for index = 1, kazu do
		table.insert(shigoto, function()
			-- 流れ星でない 3 つの形を順に使う
			zujo[index] = ArashiDogu.fuda(zujoDai, ArashiDogu.HONOO, ({ 1, 3, 4 })[index % 3 + 1], HONOO_IRO)
		end)
	end
	for _ = 1, KuonEnshutsu.AME_TAMA do
		table.insert(shigoto, function()
			table.insert(tamaList, hinotamaWoTsukuru(tamaDai))
		end)
	end
	for _ = 1, KuonEnshutsu.AME_HAZE do
		table.insert(shigoto, function()
			local dai = dogu.buhin(Vector3.new(0.6, 0.4, 0.6), iro, 1)
			table.insert(hazeList, {
				dai = dai,
				honoo = honooWo(
					dai,
					NumberSequence.new(3.2, 1.2),
					NumberRange.new(0.25, 0.5),
					NumberRange.new(5, 14),
					30
				),
				hashira = honooWo(
					dai,
					NumberSequence.new(4, 1.8),
					NumberRange.new(0.3, 0.5),
					NumberRange.new(12, 34),
					7
				),
				hinoko = ArashiDogu.tsubu(dai, {
					Texture = dogu.KIRAMEKI,
					Color = ColorSequence.new(SHIRO, iro),
					LightEmission = 1,
					Size = NumberSequence.new(0.8, 0),
					Lifetime = NumberRange.new(0.3, 0.6),
					Speed = NumberRange.new(10, 20),
					SpreadAngle = Vector2.new(75, 75),
					Acceleration = Vector3.new(0, -30, 0),
					EmissionDirection = Enum.NormalId.Top,
				}),
			})
		end)
	end
	-- 空一面の、細い火の筋（玉の間を埋める）
	table.insert(shigoto, function()
		local haba = bamen.hankei * 1.5
		local dai = dogu.buhin(Vector3.new(haba, 0.4, haba), iro, 1)
		soraDai = dai
		local emitter =
			honooWo(dai, NumberSequence.new(1.8, 1.2), NumberRange.new(0.3, 0.4), NumberRange.new(42, 52), 4)
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Rotation = NumberRange.new(160, 200)
		emitter.Rate = 45
		sora = emitter
	end)
	for index, ochi in ame do
		table.insert(shigoto, function()
			local x, z = hajimeNo.X + ochi.x, hajimeNo.Z + ochi.z
			jimen[index] = Vector3.new(x, jimenOf(x, z), z)
		end)
	end
	local nemoto: { [number]: number } = {}
	for ban = 1, #jikoku do
		for index, ten in KuonEnshutsu.hashiraOf(bamen.kata, ban, #jikoku) do
			table.insert(shigoto, function()
				nemoto[ban * 100 + index] = jimenOf(hajimeNo.X + ten.x, hajimeNo.Z + ten.z)
			end)
		end
	end
	nemotoOf[bamen.jotai] = nemoto
	funkiOf[bamen.jotai] = hazeList
	local kumu = ArashiDogu.kumu(shigoto, bamen.timeline.Startup * 0.7)
	local moto: Vector3? = nil
	local tsugi = 1
	local hazeBan = 0
	-- 着いて、まだ炎を出していない所
	local chakudan: { Vector3 } = {}
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		kumu(t)
		local base = kijunOf(root, ashimoto)
		zujoDai.Position = root.Position
		for index, fuda in zujo do
			-- 頭上で巡る鬼火は、溜めの間に膨らみ、最後の当たりで消える
			local ichi = ichiOf(base, KuonEnshutsu.zujoOf(t, index, kazu))
			local okisa = 1.6 + 1.8 * math.clamp(t / jikoku[1], 0, 1)
			ArashiDogu.fudaWoOku(dogu, fuda, ichi, okisa, if t >= saigo then 1 else 0, 0)
		end
		if soraDai and sora then
			soraDai.CFrame = CFrame.new(root.Position.X, ashimoto + KuonEnshutsu.AME_TAKASA * 0.9, root.Position.Z)
			sora.Enabled = t >= jikoku[1] - KuonEnshutsu.AME_OCHIRU and t < saigo
		end
		if #tamaList == 0 then
			return
		end
		-- 落ち始める時刻が来た玉を、使い回す玉に割り当てる
		while ame[tsugi] and t >= ame[tsugi].at - KuonEnshutsu.AME_OCHIRU do
			-- 中心は最初の玉が落ち始めた時の将の立ち位置。溜めの間に動いた分だけ、測った所をずらす
			local naka = moto or Vector3.new(root.Position.X, hajimeNo.Y, root.Position.Z)
			moto = naka
			jimen[tsugi] = (jimen[tsugi] or hajimeNo + Vector3.new(ame[tsugi].x, 0, ame[tsugi].z)) + naka - hajimeNo
			local item = tamaList[(tsugi - 1) % #tamaList + 1]
			item.ban = tsugi
			tsugi += 1
		end
		for _ = 1, math.min(#chakudan, CHAKUDAN_HITOKOMA, #hazeList) do
			local b = table.remove(chakudan, 1) :: Vector3
			hazeBan = hazeBan % #hazeList + 1
			local funki = hazeList[hazeBan]
			local herasu = ArashiDogu.herasu(dogu, b, 2.5)
			funki.dai.CFrame = CFrame.new(b + Vector3.new(0, 0.4, 0))
			funki.honoo:Emit(math.floor(4 * herasu + 0.5))
			funki.hinoko:Emit(math.floor(5 * herasu + 0.5))
		end
		for _, item in tamaList do
			local ochi = ame[item.ban]
			if not ochi then
				continue
			end
			local b = jimen[item.ban]
			local u = (t - (ochi.at - KuonEnshutsu.AME_OCHIRU)) / KuonEnshutsu.AME_OCHIRU
			if u >= 1 then
				-- 着いた
				item.ban = 0
				ArashiDogu.fudaWoKakusu(item.fuda)
				item.honoo.Enabled = false
				if t - ochi.at < 0.2 then
					table.insert(chakudan, b)
				end
				continue
			end
			local a = b + Vector3.new(ochi.zureX, KuonEnshutsu.AME_TAKASA, ochi.zureZ)
			local ichi = a:Lerp(b, u * (0.6 + 0.4 * u))
			if not item.honoo.Enabled then
				item.honoo.Enabled = true
			end
			-- 尾が落ちてきた方を向くように、札を回す
			local muki = ArashiDogu.gamenKakudoOf(a - b) - NAGARE_MUKI
			ArashiDogu.fudaWoOku(dogu, item.fuda, ichi, ochi.okisa * NAGARE_BAI, 1 - math.clamp(u / 0.15, 0, 1), muki)
		end
	end
	table.insert(bamen.jotai.kesu, function()
		local kesuList: { Instance } = {}
		for _, item in tamaList do
			ArashiDogu.fudaWoKakusu(item.fuda)
			item.honoo.Enabled = false
			table.insert(kesuList, item.fuda.gui)
			table.insert(kesuList, item.fuda.basho)
		end
		for _, item in hazeList do
			table.insert(kesuList, item.dai)
		end
		if soraDai then
			table.insert(kesuList, soraDai)
		end
		for _, fuda in zujo do
			ArashiDogu.fudaWoKakusu(fuda)
		end
		table.insert(kesuList, zujoDai)
		table.insert(kesuList, tamaDai)
		ArashiDogu.katazukeru(dogu, kesuList)
	end)
end

-- 乱舞の当たり: 何か所かで炎が高く噴き上がって火柱になる。締めは火柱が並び立ち、輪と煙
local function ranbu(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	local naka = Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z)
	-- 着いた所の炎とは、並びの後ろから使って重ならないようにする
	local funkiList = funkiOf[bamen.jotai] or {}
	local nemoto = nemotoOf[bamen.jotai] or {}
	for index, ten in KuonEnshutsu.hashiraOf(bamen.kata, ban, kazu) do
		local funki = funkiList[#funkiList - index + 1]
		if funki then
			local takasa = nemoto[ban * 100 + index] or naka.Y
			local ichi = Vector3.new(naka.X + ten.x, takasa + 0.5, naka.Z + ten.z)
			funki.dai.CFrame = CFrame.new(ichi)
			funki.hashira:Emit(math.floor(ten.kazu * ArashiDogu.herasu(dogu, ichi, 2.5) + 0.5))
		end
	end
	if ban >= kazu then
		hazeru(dogu, bamen, naka)
	end
end

return {
	KuonTsume = {
		atari = function(dogu: Dogu, bamen: Bamen)
			tsume(dogu, bamen)
		end,
	},
	KuonHarai = {
		hajime = harai,
	},
	KuonHaze = {
		hajime = haze,
		atari = function(dogu: Dogu, bamen: Bamen)
			dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
		end,
	},
	KuonOnibiWa = {
		hajime = wa,
		atari = function(dogu: Dogu, bamen: Bamen)
			dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
		end,
	},
	KuonRanbu = {
		hajime = ranbuHajime,
		atari = ranbu,
	},
} :: { [string]: KataEgakuDogu.Egakite }
