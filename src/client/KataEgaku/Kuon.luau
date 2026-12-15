--!strict
-- 久遠（KariKuon。武器は鬼火）の通常 3 段・鬼火の輪・乱舞の見た目の描き手（#471）。種類（型の Enshutsu の Kind）→ 描き手の表を
-- 返す（形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・
-- 予兆の印・骨の動きには触らない。位置の計算は ReplicatedStorage.Shared の KuonEnshutsu（判定の形の中に収める決まりは
-- KuonEnshutsu.spec.luau）。猫の目と鬼火（判定なし）の印・火の玉・炎はサーバーの KataOkiService が出す。
--
-- 見分けは「青白い鬼火（Iro）と白い芯（Iro2）」。鬼火は Neon の玉（明かり・炎は足さない。部品と秒を軽く）。
-- - KuonTsume（猫の爪）: 当たりで、箱の中に右上から左下へ走る三本の爪痕（絵の帯。#555。前は Neon の部品の棒）と、白い火花
-- - KuonHarai（鬼火払い）: 当たりで、扇の内側を左から右へ走る鬼火の弧と、青白い煙
-- - KuonHaze（鬼火爆ぜ）: 予備動作の間、手の鬼火が足もとへ落ち、当たりで爆ぜる玉と、判定の半径まで広がる輪と煙
-- - KuonOnibiWa（鬼火の輪）: 予備動作の間、体の周りを鬼火が巡り、当たりで外へ弾けて、輪と煙。判定の円の縁に沿って青い炎が
--   一斉に立ちのぼる（#555）。カメラを揺らす
-- - KuonRanbu（乱舞。#549。わいへい 2026-12-15「炎がめちゃくちゃふってくるような感じ」）: 頭上で鬼火が巡り、空から尾を引く火の玉が
--   斜めに降り注ぐ。当たりの時刻に着く玉と、その間に絶え間なく着く玉を混ぜ、着いた所で炎が噴き、何本かは火柱になる。
--   締めは一斉に落ちて、火柱が並び立つ。輪と煙
-- 時刻は bamen.timeline（予備動作と判定の時刻）から、届く速さと残る長さは型の Enshutsu の Nobi・Nokori から決める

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

-- 爪痕のいちばん濃いときの透明度
local TSUME_TOUMEI = 0.05
-- 火花の粒の大きさと速さ、煙の粒の大きさと速さ
local HIBANA_OKISA = 0.5
local HIBANA_HAYASA = 9
local KEMURI_OKISA = 1.6
local KEMURI_HAYASA = 6
-- 爪痕の帯の幅（外の 2 本の筋の間に対する割合と、いちばん細い時の幅）と光の足し込み
local TSUME_HABA = 1.9
local TSUME_HABA_MIN = 2.6
local TSUME_HIKARI = 0.6
-- 鬼火の輪の溜めの、巡る鬼火の炎の尾（大きさ・秒・1 秒に出す数）
local O_OKISA = 0.9
local O_BYO = 0.28
local O_KAZU = 10
-- 鬼火の輪の縁に立つ炎。点の数、判定の半径に対する割合、1 点に出す数、出す点の下限（ArashiDogu.herasu の割合）、カメラから
-- この距離より近い点には出さない（画面を炎が覆う）、大きさ・秒・速さ
local FUCHI_KAMERA = 11
-- 1 コマに作る縁の点の数
local FUCHI_KOMA = 4
local FUCHI_TEN = 14
local FUCHI_HANKEI = 0.93
local FUCHI_KAZU = 2
local FUCHI_DASU = 0.6
local FUCHI_OKISA = 2.6
local FUCHI_BYO = NumberRange.new(0.45, 0.75)
local FUCHI_HAYASA = NumberRange.new(7, 13)
-- 払いの弧の太さ・厚み・透明度
local HARAI_FUTOSA = 0.35
local HARAI_ATSUSA = 1
local HARAI_TOUMEI = 0.1
-- 鬼火の玉の大きさ（手・巡る・頭上・降る）と透明度
local TAMA_OKISA = 1.3
local TAMA_TOUMEI = 0.1
-- 爆ぜの玉の、いちばん大きいときの大きさ（判定の半径に対する割合）
local HAZE_OKISA = 0.5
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

-- 鬼火の玉（Neon の球）
local function tamaWoTsukuru(dogu: Dogu, okisa: number, color: Color3): Part
	local part = dogu.buhin(Vector3.one * okisa, color, 1)
	part.Shape = Enum.PartType.Ball
	return part
end

-- 操作キャラの手前に重なる部品を透かした透明度
local function temaeDe(dogu: Dogu, ichi: Vector3, toumei: number): number
	return toumei + math.max(TEMAE_TOUMEI - toumei, 0) * dogu.temaeOf(ichi, TEMAE_HABA)
end

-- 猫の爪: 三本の筋が右上から左下へ走って消える
local function tsume(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local sujiList = KuonEnshutsu.tsumeOf(bamen.kata)
	if not sujiList then
		return
	end
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	-- 三本の爪痕の絵の帯（真ん中の筋に沿わせ、幅は外の 2 本の間より少し広く）
	local naka0 = sujiList[math.ceil(#sujiList / 2)]
	local a, b = ichiOf(base, naka0.hajime), ichiOf(base, naka0.owari)
	local hazama = (ichiOf(base, sujiList[1].hajime) - ichiOf(base, sujiList[#sujiList].hajime)).Magnitude
	local haba = math.max(hazama * TSUME_HABA, TSUME_HABA_MIN)
	local obi = KataKazari.obi(dogu, a, b, haba, haba * 0.8, KataKazari.E.TSUME, iro:Lerp(iro2, 0.5), TSUME_HIKARI)
	local mannaka = (a + b) / 2
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local miseru = math.clamp(t / def.Nobi, 0, 1)
			KataKazari.obiWoMiseru(obi, miseru, temaeDe(dogu, mannaka, dogu.toumeiOf(TSUME_TOUMEI, kosa or 0)))
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
	local naka = sujiList[math.ceil(#sujiList / 2)]
	local hibana = ichiOf(base, {
		mae = (naka.hajime.mae + naka.owari.mae) / 2,
		migi = (naka.hajime.migi + naka.owari.migi) / 2,
		takasa = (naka.hajime.takasa + naka.owari.takasa) / 2,
	})
	dogu.chirasu(hibana, dogu.KIRAMEKI, iro2, def.Kazu, HIBANA_OKISA, HIBANA_HAYASA)
end

-- 鬼火払い: 扇の内側を左から右へ走る弧
local function harai(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local katachi = KuonEnshutsu.haraiOf(bamen.kata)
	if not katachi then
		return
	end
	local kijun = kijunOf(bamen.root, bamen.ashimoto)
	-- 弧の部品は右の端から並ぶので、上下を返して左の端から走らせる（左右が入れ替わる）
	local base = kijun * CFrame.new(0, katachi.takasa, 0) * CFrame.Angles(0, 0, math.pi)
	local iro = dogu.iroOf(def.Iro)
	local parts = dogu.waWoTsukuru(math.max(math.floor(def.Kazu), 3), iro)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local miseru = math.clamp(t / def.Nobi, 0, 1)
			dogu.waWoOku(
				parts,
				base,
				katachi.hankei,
				0,
				katachi.hiraki,
				HARAI_FUTOSA,
				HARAI_ATSUSA,
				dogu.toumeiOf(HARAI_TOUMEI, kosa or 0),
				true,
				miseru
			)
		end,
		kesu = function()
			dogu.kesuAll(parts)
		end,
	})
	-- 払い終わる右の端に煙
	local owari = kijun * CFrame.Angles(0, -katachi.hiraki / 2, 0) * Vector3.new(0, katachi.takasa, -katachi.hankei)
	dogu.chirasu(owari, dogu.KEMURI, iro, 6, KEMURI_OKISA * 0.7, KEMURI_HAYASA)
end

-- 鬼火爆ぜの予備動作: 手の鬼火が足もとへ落ちる
local function hazeTameru(dogu: Dogu, bamen: Bamen)
	local yobi = bamen.timeline.Startup
	local tama = tamaWoTsukuru(dogu, TAMA_OKISA, dogu.iroOf(bamen.def.Iro))
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		if t >= yobi then
			tama.Transparency = 1
			return
		end
		local ichi = ichiOf(kijunOf(root, ashimoto), KuonEnshutsu.hazeTamaOf(if yobi > 0 then t / yobi else 1))
		tama.CFrame = CFrame.new(ichi)
		tama.Transparency = TAMA_TOUMEI
	end
	table.insert(bamen.jotai.kesu, function()
		tama:Destroy()
	end)
end

-- 地面の輪と煙（爆ぜ・輪・乱舞の締め）
local function hazeru(dogu: Dogu, bamen: Bamen, chushin: Vector3)
	local def = bamen.def
	local iro = dogu.iroOf(def.Iro)
	dogu.hirogaruWa(def, CFrame.new(chushin + Vector3.new(0, 0.2, 0)), bamen.hankei, iro, WA_FUTOSA, WA_TOUMEI)
	dogu.chirasu(chushin + Vector3.new(0, 1, 0), dogu.KEMURI, iro, def.Kazu, KEMURI_OKISA, KEMURI_HAYASA)
	dogu.shime(def, bamen.root.Position, bamen.hankei)
end

-- 鬼火爆ぜの当たり: 落ちた所で白い玉が膨らんで消え、輪と煙
local function haze(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local jimen = ichiOf(base, KuonEnshutsu.hazeTamaOf(1))
	local tama = tamaWoTsukuru(dogu, 1, dogu.iroOf(def.Iro2))
	local okisa = bamen.hankei * HAZE_OKISA
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if hirogari and kosa then
				tama.Size = Vector3.one * math.max(okisa * hirogari, 0.2)
				tama.CFrame = CFrame.new(jimen)
				tama.Transparency = temaeDe(dogu, jimen, dogu.toumeiOf(0.2, kosa))
			end
		end,
		kesu = function()
			tama:Destroy()
		end,
	})
	hazeru(dogu, bamen, Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z))
end

-- 鬼火の輪の予備動作: 体の周りを鬼火が巡る（当たりの後は隠す）
local function waTameru(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local yobi = bamen.timeline.Startup
	local kazu = math.max(math.floor(def.Kazu), 1)
	local hankei = bamen.hankei
	local iro = dogu.iroOf(def.Iro)
	local tamaList: { Part } = {}
	local oList: { ParticleEmitter } = {}
	for index = 1, kazu do
		tamaList[index] = tamaWoTsukuru(dogu, TAMA_OKISA, iro)
		-- 巡る鬼火に青い炎の尾（#555。玉だけだと白い球に見えた。当たりで縁に立つ炎の絵の読み込みも、ここで済む）
		oList[index] = ArashiDogu.tsubu(tamaList[index], {
			Color = ColorSequence.new(HONOO_IRO),
			Size = NumberSequence.new(O_OKISA, O_OKISA * 0.3),
			Transparency = NumberSequence.new(0.35, 1),
			Lifetime = NumberRange.new(O_BYO),
			Speed = NumberRange.new(0.5),
			Rotation = NumberRange.new(-20, 20),
			Rate = O_KAZU,
			Enabled = true,
		}, ArashiDogu.HONOO)
	end
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local base = kijunOf(root, ashimoto)
		for index, tama in tamaList do
			if t >= yobi then
				tama.Transparency = 1
				oList[index].Enabled = false
				continue
			end
			local ichi = ichiOf(base, KuonEnshutsu.wakaOf(hankei, yobi, t, index, kazu))
			tama.CFrame = CFrame.new(ichi)
			tama.Transparency = temaeDe(dogu, ichi, TAMA_TOUMEI)
		end
	end
	table.insert(bamen.jotai.kesu, function()
		dogu.kesuAll(tamaList)
	end)
end

-- 鬼火の輪の当たり: 巡っていた鬼火が外へ弾けて、輪と煙
local function wa(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local yobi = bamen.timeline.Startup
	local kazu = math.max(math.floor(def.Kazu), 1)
	local hankei = bamen.hankei
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local iro2 = dogu.iroOf(def.Iro2)
	local michi: { { tama: Part, a: Vector3, b: Vector3 } } = {}
	for index = 1, kazu do
		local moto = KuonEnshutsu.wakaOf(hankei, yobi, yobi, index, kazu)
		table.insert(michi, {
			tama = tamaWoTsukuru(dogu, TAMA_OKISA, iro2),
			a = ichiOf(base, moto),
			b = ichiOf(base, KuonEnshutsu.tobuOf(moto, hankei)),
		})
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local a = math.clamp(t / def.Nobi, 0, 1)
			local susumi = 1 - (1 - a) ^ 2
			for _, item in michi do
				local ichi = item.a:Lerp(item.b, susumi)
				item.tama.CFrame = CFrame.new(ichi)
				item.tama.Transparency = temaeDe(dogu, ichi, dogu.toumeiOf(TAMA_TOUMEI, kosa or 0))
			end
		end,
		kesu = function()
			for _, item in michi do
				item.tama:Destroy()
			end
		end,
	})
	local chushin = Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z)
	-- 判定の円の縁に沿って、青い炎が一斉に立ちのぼる。操作キャラの手前に重なる点・体のすぐそばの点・カメラに近い点には出さない
	-- 部品と粒の元は、当たりのコマに重ねず、次のコマから FUCHI_KOMA 点ずつ作る（当たりのコマの重さを上限に収める）
	local fuchi: { Part } = {}
	local ten: { Vector3 } = {}
	local camera = workspace.CurrentCamera
	local kamera = if camera then camera.CFrame.Position else chushin + Vector3.new(0, 1000, 0)
	for index = 1, FUCHI_TEN do
		local kakudo = math.pi * 2 * index / FUCHI_TEN
		local ichi = chushin
			+ Vector3.new(math.sin(kakudo) * hankei * FUCHI_HANKEI, 0.4, math.cos(kakudo) * hankei * FUCHI_HANKEI)
		if ArashiDogu.herasu(dogu, ichi, 3) >= FUCHI_DASU and (ichi - kamera).Magnitude >= FUCHI_KAMERA then
			table.insert(ten, ichi)
		end
	end
	local dashita = 0
	local koma = 0
	dogu.tasu({
		hajime = os.clock(),
		nagasa = FUCHI_BYO.Max + 0.3,
		koshin = function()
			koma += 1
			if koma < 2 then
				return
			end
			for _ = 1, FUCHI_KOMA do
				if dashita >= #ten then
					return
				end
				dashita += 1
				local dai = dogu.buhin(Vector3.new(0.6, 0.4, 0.6), iro2, 1)
				dai.Position = ten[dashita]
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
				honoo:Emit(FUCHI_KAZU)
				table.insert(fuchi, dai)
			end
		end,
		kesu = function()
			dogu.kesuAll(fuchi)
		end,
	})
	hazeru(dogu, bamen, chushin)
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
		atari = function(dogu: Dogu, bamen: Bamen)
			harai(dogu, bamen)
		end,
	},
	KuonHaze = {
		hajime = hazeTameru,
		atari = function(dogu: Dogu, bamen: Bamen)
			haze(dogu, bamen)
		end,
	},
	KuonOnibiWa = {
		hajime = waTameru,
		atari = function(dogu: Dogu, bamen: Bamen)
			wa(dogu, bamen)
		end,
	},
	KuonRanbu = {
		hajime = ranbuHajime,
		atari = ranbu,
	},
} :: { [string]: KataEgakuDogu.Egakite }
