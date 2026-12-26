--!strict
-- 孫市（KariMagoichi。回転式の拳銃 2 丁）の型の見た目の描き手（#469。わいへい 2026-12-10「主要敵キャラの攻撃時のエフェクトが
-- まだなさそう」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは
-- KataEnshutsuController）。撃つ手と向きの計算は ReplicatedStorage.Shared の MagoichiEnshutsu。
--
-- 通常 3 段と込め撃ちの芯は「銃口の火」（#649。前は、光る玉・四角い棒の弾・画面の大きさの決まった十字だった）。明かりと光の粒は
-- 出さない。色・秒・煙の数は型の Enshutsu、大きさ・高さ・濃さはこのファイルの頭の定数。
-- - 銃床打ち（MagoichiJudai）: 撃たない。体の前の箱の中を、右の高い所から左の低い所へ振り抜く太い筆の一筆（下に濃い同じ筆）
-- - 二丁撃ち・乱れ撃ち: 当たりごとに、撃つ手（MagoichiEnshutsu.teOf）の銃口に小さな炎を 1 枚。撃った向きの画面の左右へ傾く。弾の筋は
--   出さない（後ろのカメラでは点か細い線にしかならない）。乱れ撃ちの締めは両手の炎が V の字に開く
-- - 込め撃ち（MagoichiKomeuchi）: 溜めの間、両手の銃口に小さな炎。撃つと、そろえた銃口の真ん中に大きな炎を 1 つ、射線の下の地面に
--   寝かせた筆の一筆（判定の幅の内を、弾の速さで先へ走る）、戻った銃口から左右へ昇る煙。締めはカメラを少し揺らす（dogu.shime）
-- 乱舞（MagoichiRanbu）は前のまま。銃口の火・弾の筋・きらめきの部品は、射線の帯と同じ client の Juko.luau（#476）に、型の道具
-- （dogu.buhin・dogu.tasu）を渡して作る（型の重さの記録 #317 に入る）
-- - 当たりごとに、両手の銃口（手の骨の局所の Y の上。MagoichiEnshutsu.jukoYOf）に火と煙の粒と、長い十字の閃き（絵の札。#555）、
--   銃口から判定の形の中を走る弾の筋。溜めの間は両手の銃口にきらめきを灯す（撃つ時刻に近いほど速く瞬く）
-- - 締め（天へ撃った弾が降り注ぐ）は、判定の輪の内の点へ上から弾の筋が落ち、真ん中に火花、地面に輪が広がる
-- 狙撃（MagoichiSogeki）は判定を持たないのでここへ来ない。見た目は射線の帯（ShasenController。#476）が出す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local MagoichiEnshutsu = require(ReplicatedStorage.Shared.MagoichiEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local Juko = require(script.Parent.Parent.Juko)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Katachi = MagoichiEnshutsu.Katachi
type Te = MagoichiEnshutsu.Te

-- ここから下、「通常 3 段と込め撃ちの見た目」の前までは、乱舞の見た目と銃口の探し方
-- 煙の粒の色・大きさ・散る速さ
local KEMURI_IRO = Color3.fromRGB(196, 190, 180)
local KEMURI_OKISA = 1.1
local KEMURI_HAYASA = 3
-- 弾の雨の火花の大きさと速さ
local HIBANA_OKISA = 0.5
local HIBANA_HAYASA = 9
-- 弾の雨の筋の速さ・長さ・太さ、筋 1 本あたりの火花の粒の数、地面の輪の太さと濃さ
local AME_HAYASA = 160
local AME_NAGASA = 6
local AME_FUTOSA = 0.25
local AME_TSUBU = 3
local AME_WA_FUTOSA = 0.3
local AME_WA_TOUMEI = 0.35
-- 骨の見つからない体の、銃口の位置（体の真ん中から前・横・上へ）
local NASHI_MAE = 1.2
local NASHI_YOKO = 0.8
local NASHI_UE = 1
-- 手の骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1

-- 個体 → 手 → 手の骨と、次に探し直す時刻（体が消えたら一緒に消える）
local teNoHone: { [Model]: { [Te]: { joint: Instance?, tsugi: number } } } = setmetatable({}, { __mode = "k" }) :: any

-- 銃口の閃きの絵。銃口から前へ出すスタッド、大きさ（形の ookisa が 1 の時の幅の半分ほど）、消えるまでの秒
local HIRAMEKI_MAE = 0.5
local HIRAMEKI_OKISA = 3.2
local HIRAMEKI_BYO = 0.16

-- ここから通常 3 段と込め撃ちの見た目
local SHIRO = Color3.new(1, 1, 1)
-- 重ねる筆: 下に敷く濃い筆の幅の倍率と透明度、上の筆の透明度、描く順（ZOffset。下・上）
local SHITA_HABA = 1.4
local SHITA_TOUMEI = 0.15
local UE_TOUMEI = 0.05
local SHITA_OKU = 0.2
local UE_OKU = 0.3
-- 銃床打ち: 筆の幅、判定の箱の奥行きに対する距離、箱の横の縁から内へ空ける幅、真ん中の高さ、右上がりの傾き（度）、操作キャラの
-- 手前に重なる所の透明度と、重なりを見る幅
local JUDAI_HABA = { 0.9, 2.5 }
local JUDAI_HIKARI = 0.25
local JUDAI_OKU = 0.55
local JUDAI_FUCHI = 0.1
local JUDAI_TAKASA = 3.5
local JUDAI_KATAMUKI = 30
-- 走る透明度の 9 点が読まれる節の数
local JUDAI_FUSHI = 8
local JUDAI_TEMAE = { 0.45, 2 }
-- 銃口の火（ArashiDogu.HONOO_AKA の横に広い炎）。大きさは札のスタッド（炎はその 8 割ほど）。炎の根もとの、札の真ん中からの下がり
-- （札の高さの割合）、撃つ向きが画面の真横の時の傾き（度）、撃つ手の側へ開く割合
local HI_KOMA = 4
local HI_OKISA = { MagoichiNicho = 3.4, MagoichiRensha = 3.4, MagoichiKomeuchi = 5.4 }
local HI_NEMOTO = 0.3
local HI_KATAMUKI = 45
local HI_TE = 0.8
-- 火の姿（出てから消えるまでの割合）: 出た瞬間の大きさの倍率、開ききる所、薄れ始める所
local HI_HAJIME = 0.65
local HI_HIRAKU = 0.3
local HI_USURERU = 0.55
-- 操作キャラの手前に重なる火の透明度、カメラにこの距離より近い火は出さない
local HI_TEMAE = 0.4
local HI_CHIKAI = 7
-- 込め撃ち: 火の後ろに重ねる放射の火花（ArashiDogu.HIBANA）の札のスタッドと、火より奥へずらす幅。火をそろえた銃口より前へ出す幅
local HIBANA_FUDA = 6
local HIBANA_OKU = 0.4
local KOME_MAE = 0.2
-- 込め撃ちの溜めの炎（HONOO_AKA の縦に長い炎）: 溜め始めと撃つ直前の札のスタッド、揺れの速さ（ラジアン/秒）と大きさの割合と傾き（度）
local TAME_KOMA = 1
local TAME_OKISA = { 0.6, 1.6 }
local TAME_YURE = { 26, 0.14, 9 }
-- 込め撃ちの地面の一筆: 上の筆の幅（判定の幅の割合）、先の細り（幅の割合。カメラに近いほど広く見える分を戻す）、始まる所（体の
-- 真ん中から前へ）、判定の先から内へ空ける幅、上の筆の長さ（下の濃い筆の割合。9 スタッド先の相手の足もとの手前に、払いの毛先が
-- 出る）、地面からの高さ（下・上）、帯の節の数
local SUJI_HABA = 0.5
local SUJI_HOSORI = 0.75
local SUJI_HAJIME = 2.4
local SUJI_FUCHI = 1
local SUJI_UE = 0.72
local SUJI_UKI = { 0.2, 0.27 }
local SUJI_FUSHI = 12
-- 込め撃ちの煙（ArashiDogu.KEMURI_SUJI。頭が右を向いた筋）: 色、札のスタッド、昇り始め（撃ってから）と消えるまでの秒、上から左右へ
-- 開く角度（度）、尾の端の札の真ん中からの割合、昇る幅、透明度、薄れ始める割合。札は加算しない
local SUMI_IRO = Color3.fromRGB(150, 140, 130)
local SUMI_OKISA = 5
local SUMI_OKURE = 0.08
local SUMI_BYO = 0.85
local SUMI_HIRAKU = 58
local SUMI_O = 0.42
local SUMI_NOBORU = 1
local SUMI_TOUMEI = 0.05
local SUMI_USURERU = 0.35
-- 撃つ前の札を、見えない濃さで、出す時と同じ大きさで出しておく（BillboardGui の絵は、初めて出してから約 0.4 秒写らない）
local ATATAME = 0.98
-- 銃床打ちの始めから出しておく炎の札を、銃床打ちが終わってから残す秒（二丁撃ちの 1 発目まで）
local TSUGI_BYO = 0.5

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 体の向き mae から、右へ kakudo（ラジアン）回した水平の向き
local function mawasu(mae: Vector3, kakudo: number): Vector3
	local migi = Vector3.new(-mae.Z, 0, mae.X)
	return mae * math.cos(kakudo) + migi * math.sin(kakudo)
end

-- 撃つ手 te の銃口の今の位置。骨の体は手の骨の局所の Y の上、R15 の体は手の部品、無ければ体の前
local function jukoOf(model: Model, root: BasePart, te: Te): Vector3
	local hyo = teNoHone[model]
	if not hyo then
		hyo = {}
		teNoHone[model] = hyo
	end
	local oboe = hyo[te]
	if not oboe then
		oboe = { joint = nil, tsugi = 0 }
		hyo[te] = oboe
	end
	local joint = oboe.joint
	if joint and not joint:IsDescendantOf(model) then
		joint = nil
	end
	local side = if te == "Hidari" then "Left" else "Right"
	if not joint and os.clock() >= oboe.tsugi then
		oboe.tsugi = os.clock() + SAGASU_KANKAKU
		if Appearance.isBoneBody(model) then
			local name = Kiseki.boneOf(`{side}Wrist`) or `{side}Hand`
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("Bone") and descendant.Name == name then
					joint = descendant
					break
				end
			end
		else
			joint = model:FindFirstChild(`{side}Hand`)
		end
	end
	oboe.joint = joint
	if joint and joint:IsA("Bone") then
		return joint.TransformedWorldCFrame * Vector3.new(0, MagoichiEnshutsu.jukoYOf(te), 0)
	elseif joint and joint:IsA("BasePart") then
		return joint.Position
	end
	local mae = mukiOf(root)
	local yoko = mawasu(mae, math.pi / 2) * (if te == "Hidari" then -NASHI_YOKO else NASHI_YOKO)
	return root.Position + mae * NASHI_MAE + yoko + Vector3.new(0, NASHI_UE, 0)
end

-- Juko.luau へ渡す道具（型の道具の部品の作り方と、一定の時間だけ動かす口）
local function jukoDogu(dogu: Dogu): Juko.Dogu
	return { buhin = dogu.buhin, tasu = dogu.tasu }
end

-- 溜めの間、両手の銃口にきらめきを灯す（撃つ時刻 = 予備動作の終わりまでの残りの秒で瞬く）
local function tameru(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local model = bamen.model
	local yobi = bamen.timeline.Startup
	local jdogu = jukoDogu(dogu)
	local iro2 = dogu.iroOf(def.Iro2)
	local kirameki: { [Te]: Juko.Kirameki } = {
		Migi = Juko.kirameki(jdogu, jukoOf(model, bamen.root, "Migi"), nil, iro2),
		Hidari = Juko.kirameki(jdogu, jukoOf(model, bamen.root, "Hidari"), nil, iro2),
	}
	bamen.jotai.koshin = function(t: number, root: BasePart, _ashimoto: number)
		for te, item in kirameki do
			item.idou(jukoOf(model, root, te))
			item.koshin(yobi - t)
		end
	end
	table.insert(bamen.jotai.kesu, function()
		for _, item in kirameki do
			item.kesu()
		end
	end)
end

-- 乱舞の締め: 判定の輪の内の点へ、上から弾の筋が降り注ぎ、地面に輪が広がる
local function ameWoFurasu(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local root = bamen.root
	local jdogu = jukoDogu(dogu)
	local mae = mukiOf(root)
	local migi = mawasu(mae, math.pi / 2)
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local chushin = Vector3.new(root.Position.X, bamen.ashimoto, root.Position.Z)
	for _, ten in MagoichiEnshutsu.ameOf(def, bamen.kata) do
		local jimen = chushin + mae * ten.mae + migi * ten.yoko + Vector3.new(0, 0.3, 0)
		Juko.tama(
			jdogu,
			jimen + Vector3.new(0, MagoichiEnshutsu.AME_TAKASA, 0),
			jimen,
			AME_HAYASA,
			AME_NAGASA,
			AME_FUTOSA,
			iro2
		)
	end
	-- 着いた所の火花は真ん中に 1 度だけ（部品を増やさない）
	dogu.chirasu(
		chushin + Vector3.new(0, 0.3, 0),
		dogu.KIRAMEKI,
		iro,
		AME_TSUBU * math.max(math.floor(def.Kazu), 1),
		HIBANA_OKISA,
		HIBANA_HAYASA
	)
	dogu.hirogaruWa(def, CFrame.new(chushin + Vector3.new(0, 0.2, 0)), bamen.hankei, iro, AME_WA_FUTOSA, AME_WA_TOUMEI)
end

-- 銃を撃つ当たり（kazu 回のうち ban 回目）
local function utsu(dogu: Dogu, bamen: Bamen, katachi: Katachi, ban: number, kazu: number)
	local def = bamen.def
	local model = bamen.model
	local root = bamen.root
	local jdogu = jukoDogu(dogu)
	local mae = mukiOf(root)
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local hayasa = MagoichiEnshutsu.hayasaOf(bamen.kata)
	local byo = KataEnshutsu.nagasaOf(def)
	for _, tama in MagoichiEnshutsu.tamaOf(def.Kind, bamen.kata, ban, kazu) do
		local ichi = jukoOf(model, root, tama.te)
		local saki = Vector3.new(root.Position.X, ichi.Y, root.Position.Z) + mawasu(mae, tama.kakudo) * tama.nagasa
		Juko.hi(jdogu, ichi, saki - ichi, katachi.ookisa, iro, byo)
		-- 銃口の閃き（長い十字の絵。#555）。込め撃ちは大きい
		KataKazari.senko(
			dogu,
			ichi + (saki - ichi).Unit * HIRAMEKI_MAE,
			iro2,
			HIRAMEKI_OKISA * (0.6 + katachi.ookisa),
			HIRAMEKI_BYO,
			0,
			KataKazari.E.JUKO
		)
		Juko.tama(jdogu, ichi, saki, hayasa, nil, katachi.futosa, iro2)
		dogu.chirasu(ichi, dogu.KEMURI, KEMURI_IRO, def.Kazu, KEMURI_OKISA, KEMURI_HAYASA)
	end
	if ban >= kazu then
		if katachi.ame then
			ameWoFurasu(dogu, bamen)
		end
		dogu.shime(def, root.Position, bamen.hankei)
	end
end

-- 乱舞の描き手（溜めのきらめき、当たりごとの銃口の火と弾の筋、締めの弾の雨）
local function egakiteOf(katachi: Katachi): KataEgakuDogu.Egakite
	return {
		hajime = function(dogu: Dogu, bamen: Bamen)
			if katachi.tame then
				tameru(dogu, bamen)
			end
		end,
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			if katachi.juko then
				utsu(dogu, bamen, katachi, ban, kazu)
			end
		end,
	}
end

-- 銃口の火と煙の絵を、初めてこの将の型を見た時から手放さずに持つ（手放した絵は低い解像度から読み直す）
local motta = false
local function eWoMotsu()
	if motta then
		return
	end
	motta = true
	KataKazari.motsu("MagoichiE", {
		ArashiDogu.HONOO_AKA.image,
		ArashiDogu.HIBANA.image,
		ArashiDogu.KEMURI_SUJI.image,
	})
end

-- 札の台。owari は、撃った火と煙が消えきる時刻（os.clock()）。ima は、札が今出している火の印（同じ札で次を撃ったら替わる）
type Dai = { part: Part, owari: number, ima: { [ArashiDogu.Fuda]: {} } }

local function daiWoTsukuru(dogu: Dogu, root: BasePart): Dai
	local dai: Dai = { part = dogu.buhin(Vector3.one * 0.2, SHIRO, 1), owari = 0, ima = {} }
	dai.part.Position = root.Position
	return dai
end

-- 型 1 回ぶんの札の台を作る。型が終わったら（倒れた・のけぞった時も）消す。火か煙が残っていれば、消えきるまで待つ
local function kataNoDai(dogu: Dogu, bamen: Bamen): Dai
	local dai = daiWoTsukuru(dogu, bamen.root)
	table.insert(bamen.jotai.kesu, function()
		local nokori = dai.owari - os.clock()
		if nokori <= 0 then
			dai.part:Destroy()
			return
		end
		dogu.tasu({
			hajime = os.clock(),
			nagasa = nokori + 0.1,
			koshin = function() end,
			kesu = function()
				dai.part:Destroy()
			end,
		})
	end)
	return dai
end

-- 札を 1 枚作り、見えない濃さで、出す時と同じ大きさ okisa で出しておく
local function atatameru(dai: Dai, e: ArashiDogu.E, koma: number, iro: Color3, okisa: number): ArashiDogu.Fuda
	local fuda = ArashiDogu.fuda(dai.part, e, koma, iro)
	fuda.mieru, fuda.toumei, fuda.okisa = true, ATATAME, okisa
	fuda.label.ImageTransparency = ATATAME
	fuda.gui.Size = UDim2.fromScale(okisa, okisa)
	fuda.gui.Enabled = true
	return fuda
end

-- 札 fuda を、根もと（札の真ん中から HI_NEMOTO 下）が位置に来るように、画面の上から時計回りに katamuki 度傾ける
local function nemotoWoAwaseru(fuda: ArashiDogu.Fuda, katamuki: number)
	local rad = math.rad(katamuki)
	fuda.gui.SizeOffset = Vector2.new(math.sin(rad), math.cos(rad)) * HI_NEMOTO
end

-- 札 fuda の火を、位置 ichi に byo 秒だけ出す（開いて、消え際に薄れる）。出し終えたら、次の当たりのために見えない濃さへ戻す
local function hiWoDasu(
	dogu: Dogu,
	dai: Dai,
	fuda: ArashiDogu.Fuda,
	ichi: Vector3,
	okisa: number,
	katamuki: number,
	byo: number
)
	dai.owari = math.max(dai.owari, os.clock() + byo)
	-- 同じ札で次の火を出し始めたら、前の火はもう触らない（消え際が重なるコマで、出たばかりの火を隠さない）
	local shirushi = {}
	dai.ima[fuda] = shirushi
	local function oku(ookisa: number, toumei: number)
		if dai.ima[fuda] ~= shirushi then
			return
		end
		ArashiDogu.fudaWoOku(dogu, fuda, ichi, ookisa, toumei, katamuki, true)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = byo,
		koshin = function(t: number)
			local w = t / byo
			local hiraki = 1 - (1 - math.clamp(w / HI_HIRAKU, 0, 1)) ^ 2
			local usui = math.clamp((w - HI_USURERU) / (1 - HI_USURERU), 0, 1)
			local camera = workspace.CurrentCamera
			local chikai = camera and (camera.CFrame.Position - ichi).Magnitude < HI_CHIKAI
			local sukasu = HI_TEMAE * dogu.temaeOf(ichi, okisa / 2)
			oku(
				okisa * (HI_HAJIME + (1 - HI_HAJIME) * hiraki),
				if chikai then ATATAME else math.min(1 - (1 - usui) * (1 - sukasu), ATATAME)
			)
		end,
		kesu = function()
			if dai.part.Parent then
				oku(okisa, ATATAME)
			end
		end,
	})
end

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local ashi = Vector3.new(root.Position.X, ashimoto, root.Position.Z)
	return CFrame.lookAt(ashi, ashi + mukiOf(root))
end

-- 銃床打ち: 体の前を、右の高い所から左の低い所へ振り抜く筆の一筆。判定の箱の幅の中に収める
local judai: KataEgakuDogu.Egakite = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		eWoMotsu()
		-- 続きの二丁撃ちは予備動作が短い（0.35 秒）ので、炎の札をここから見えない濃さで出しておき、1 発目の絵を間に合わせる
		local dai = daiWoTsukuru(dogu, bamen.root)
		atatameru(dai, ArashiDogu.HONOO_AKA, HI_KOMA, SHIRO, HI_OKISA.MagoichiNicho)
		dogu.tasu({
			hajime = os.clock(),
			nagasa = ActionState.duration(bamen.timeline) + TSUGI_BYO,
			koshin = function() end,
			kesu = function()
				dai.part:Destroy()
			end,
		})
	end,
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local hit = bamen.kata.Hits[1]
		local range, width = hit and hit.Shape.Range, hit and hit.Shape.Width
		if not range or not width then
			return
		end
		local hankei = range * JUDAI_OKU
		local katamuki = math.rad(JUDAI_KATAMUKI)
		-- 弧の端の横の位置と、傾いた濃い筆の幅が横へ出る分を合わせて、箱の幅の半分に収める
		local yoko = width / 2 - JUDAI_FUCHI - JUDAI_HABA[2] * SHITA_HABA / 2 * math.sin(katamuki)
		local hiraki = math.asin(math.clamp(yoko / (hankei * math.cos(katamuki)), 0, 1)) * 2
		local base = kijunOf(bamen.root, bamen.ashimoto)
			* CFrame.new(0, JUDAI_TAKASA, 0)
			* CFrame.Angles(0, 0, katamuki)
		local function fude(bai: number, iro: Color3, oku: number, hikari: number): KataKazari.Obi
			local haba0, haba1 = JUDAI_HABA[1] * bai, JUDAI_HABA[2] * bai
			local one =
				KataKazari.koObi(dogu, base, hankei, 0, hiraki, haba0, haba1, KataKazari.E.HITO_YAIBA, iro, hikari)
			one.beam.ZOffset = oku
			one.beam.Segments = math.max(one.beam.Segments, JUDAI_FUSHI)
			return one
		end
		local shita = fude(SHITA_HABA, dogu.iroOf(def.Iro2), SHITA_OKU, 0)
		local ue = fude(1, dogu.iroOf(def.Iro), UE_OKU, JUDAI_HIKARI)
		-- 操作キャラの手前に重なる所だけ少し透かす（始めから終わりへ 9 点）
		local usuiShita: { number }, usuiUe: { number } = {}, {}
		for index = 0, 8 do
			local ten = (base * CFrame.Angles(0, hiraki * (index / 8 - 0.5), 0) * CFrame.new(0, 0, -hankei)).Position
			local kasanari = JUDAI_TEMAE[1] * dogu.temaeOf(ten, JUDAI_TEMAE[2])
			usuiShita[index + 1] = math.max(SHITA_TOUMEI, kasanari)
			usuiUe[index + 1] = math.max(UE_TOUMEI, kasanari)
		end
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				local saki = math.clamp(t / def.Nobi, 0, 1)
				local ato = math.clamp((t - def.Nobi) / def.Nokori, 0, 1)
				KataKazari.hitoWoMiseru(shita, 0, 1, saki, ato, usuiShita)
				KataKazari.hitoWoMiseru(ue, 0, 1, saki, ato, usuiUe)
			end,
			kesu = function()
				shita.dai:Destroy()
				ue.dai:Destroy()
			end,
		})
	end,
}

-- 型を出している個体の、撃つ手ごとの火の札（二丁撃ち・乱れ撃ち）
type HiFuda = { dai: Dai, fuda: { [Te]: ArashiDogu.Fuda } }
local hiFudaOf: { [KataEgakuDogu.Jotai]: HiFuda } = setmetatable({}, { __mode = "k" }) :: any

-- 二丁撃ち・乱れ撃ち: 当たりごとに、撃つ手の銃口に小さな炎。撃った向きへ傾く
local function nichoOf(kind: string): KataEgakuDogu.Egakite
	local okisa = HI_OKISA[kind]
	return {
		hajime = function(dogu: Dogu, bamen: Bamen)
			eWoMotsu()
			local dai = kataNoDai(dogu, bamen)
			hiFudaOf[bamen.jotai] = {
				dai = dai,
				fuda = {
					Migi = atatameru(dai, ArashiDogu.HONOO_AKA, HI_KOMA, SHIRO, okisa),
					Hidari = atatameru(dai, ArashiDogu.HONOO_AKA, HI_KOMA, SHIRO, okisa),
				},
			}
		end,
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			local def = bamen.def
			local root = bamen.root
			local hi = hiFudaOf[bamen.jotai]
			if hi then
				local mae = mukiOf(root)
				local migi = mawasu(mae, math.pi / 2)
				local camera = workspace.CurrentCamera
				for _, tama in MagoichiEnshutsu.tamaOf(def.Kind, bamen.kata, ban, kazu) do
					local muki = mawasu(mae, tama.kakudo) + migi * (if tama.te == "Migi" then HI_TE else -HI_TE)
					local katamuki = if camera then muki:Dot(camera.CFrame.RightVector) * HI_KATAMUKI else 0
					nemotoWoAwaseru(hi.fuda[tama.te], katamuki)
					hiWoDasu(
						dogu,
						hi.dai,
						hi.fuda[tama.te],
						jukoOf(bamen.model, root, tama.te),
						okisa,
						katamuki,
						KataEnshutsu.nagasaOf(def)
					)
				end
			end
			if ban >= kazu then
				dogu.shime(def, root.Position, bamen.hankei)
			end
		end,
	}
end

-- 地面に寝かせる筆の一筆を、座標 base の前 a から b へ置く（まだ透明）。幅は横へ広がる（回さない Attachment のままだと縦に立つ）。
-- 途中の地面の高さ 2 点も通る曲線にして、坂や起伏で埋まらないようにする
local function sujiWoTsukuru(
	dogu: Dogu,
	base: CFrame,
	jimen: (x: number, z: number, moto: number?) -> number,
	a: number,
	b: number,
	haba: number,
	uki: number,
	iro: Color3
): KataKazari.Obi
	local one = KataKazari.jimenObi(
		dogu,
		base.Position,
		base.Position,
		haba,
		haba * SUJI_HOSORI,
		0,
		KataKazari.E.HITO_OMOI,
		iro,
		0
	)
	one.dai.CFrame = base
	local h: { number } = {}
	local mae = base.Position.Y
	for index = 0, 3 do
		local ichi = (base * CFrame.new(0, 0, -(a + (b - a) * index / 3))).Position
		mae = jimen(ichi.X, ichi.Z, mae)
		h[index + 1] = mae - base.Position.Y + uki
	end
	-- 始めと終わりの間の 2 点を通る、3 次の曲線の制御点の高さ
	local p1 = (-5 * h[1] + 18 * h[2] - 9 * h[3] + 2 * h[4]) / 6
	local p2 = (2 * h[1] - 9 * h[2] + 18 * h[3] - 5 * h[4]) / 6
	local susumi = (b - a) / 3
	local muki0, muki1 = Vector3.new(0, p1 - h[1], -susumi), Vector3.new(0, h[4] - p2, -susumi)
	local moto, saki = one.beam.Attachment0 :: Attachment, one.beam.Attachment1 :: Attachment
	moto.CFrame = CFrame.fromMatrix(Vector3.new(0, h[1], -a), muki0.Unit, Vector3.xAxis)
	saki.CFrame = CFrame.fromMatrix(Vector3.new(0, h[4], -b), muki1.Unit, Vector3.xAxis)
	one.beam.CurveSize0, one.beam.CurveSize1 = muki0.Magnitude, muki1.Magnitude
	one.beam.Segments = SUJI_FUSHI
	return one
end

-- 込め撃ちの弾の跡: 射線の下の地面を、弾の速さで先へ走る筆の一筆。橙の筆は始めの側から抜け、下の濃い筆は後から薄れる
local function sujiWoHashirasu(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local hit = bamen.kata.Hits[1]
	local width = hit and hit.Shape.Width
	local saki = MagoichiEnshutsu.todokuOf(bamen.kata) - SUJI_FUCHI
	if not width or saki <= SUJI_HAJIME then
		return
	end
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local jimen = ArashiDogu.jimenOf(bamen.ashimoto)
	local nagasa = saki - SUJI_HAJIME
	local nagasaUe = nagasa * SUJI_UE
	local haba = width * SUJI_HABA
	local shita =
		sujiWoTsukuru(dogu, base, jimen, SUJI_HAJIME, saki, haba * SHITA_HABA, SUJI_UKI[1], dogu.iroOf(def.Iro2))
	local ue =
		sujiWoTsukuru(dogu, base, jimen, SUJI_HAJIME, SUJI_HAJIME + nagasaUe, haba, SUJI_UKI[2], dogu.iroOf(def.Iro))
	shita.beam.ZOffset = SHITA_OKU
	ue.beam.ZOffset = UE_OKU
	local hayasa = MagoichiEnshutsu.hayasaOf(bamen.kata)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hashitta = if hayasa then hayasa * t else nagasa
			local ato = math.clamp((t - def.Nobi) / def.Nokori, 0, 1)
			KataKazari.hitoWoMiseru(
				shita,
				0,
				1,
				math.clamp(hashitta / nagasa, 0, 1),
				0,
				{ SHITA_TOUMEI + (1 - SHITA_TOUMEI) * ato ^ 2 }
			)
			KataKazari.hitoWoMiseru(ue, 0, 1, math.clamp(hashitta / nagasaUe, 0, 1), ato, { UE_TOUMEI })
		end,
		kesu = function()
			shita.dai:Destroy()
			ue.dai:Destroy()
		end,
	})
end

-- 込め撃ちの煙 1 筋（ban 筋目。右手・左手の順）。撃った反動で戻った銃口から、画面の左右の上へ昇る（将の顔に被らない向き）
local function kemuriWoDasu(dogu: Dogu, bamen: Bamen, dai: Dai, fuda: ArashiDogu.Fuda, ban: number)
	local te: Te = if ban % 2 == 1 then "Migi" else "Hidari"
	-- 3 筋目からは、少し遅れて、立てて出す
	local kumi = (ban - 1) // 2
	local hajime = os.clock() + SUMI_OKURE * (1 + kumi)
	dai.owari = math.max(dai.owari, hajime + SUMI_BYO)
	local moto: Vector3? = nil
	local muki, katamuki = Vector3.yAxis, -90
	dogu.tasu({
		hajime = hajime,
		nagasa = SUMI_BYO,
		koshin = function(t: number)
			if t < 0 then
				return
			end
			local camera = workspace.CurrentCamera
			if not moto then
				moto = jukoOf(bamen.model, bamen.root, te)
				if camera then
					local migi = mawasu(mukiOf(bamen.root), math.pi / 2):Dot(camera.CFrame.RightVector)
					local gawa = (if migi >= 0 then 1 else -1) * (if te == "Migi" then 1 else -1)
					local hiraku = gawa * SUMI_HIRAKU / (1 + kumi)
					local rad = math.rad(hiraku)
					muki = camera.CFrame.UpVector * math.cos(rad) + camera.CFrame.RightVector * math.sin(rad)
					-- 絵は頭が右を向いているので、昇る向きから 90 度戻す
					katamuki = hiraku - 90
				end
			end
			local w = t / SUMI_BYO
			local okisa = SUMI_OKISA * (0.55 + 0.45 * (1 - (1 - math.clamp(w / SUMI_USURERU, 0, 1)) ^ 2))
			local usui = math.clamp((w - SUMI_USURERU) / (1 - SUMI_USURERU), 0, 1)
			ArashiDogu.fudaWoOku(
				dogu,
				fuda,
				(moto :: Vector3) + muki * (okisa * SUMI_O + SUMI_NOBORU * w),
				okisa,
				SUMI_TOUMEI + (1 - SUMI_TOUMEI) * usui,
				katamuki
			)
		end,
		kesu = function()
			ArashiDogu.fudaWoKakusu(fuda)
		end,
	})
end

-- 込め撃ち: 溜めの間の両手の小さな炎 → そろえた銃口の大きな炎 1 つ + 地面の一筆 + 煙
type KomeFuda = { dai: Dai, hi: ArashiDogu.Fuda, hibana: ArashiDogu.Fuda, kemuri: { ArashiDogu.Fuda } }
local komeFudaOf: { [KataEgakuDogu.Jotai]: KomeFuda } = setmetatable({}, { __mode = "k" }) :: any

local komeuchi: KataEgakuDogu.Egakite = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		eWoMotsu()
		local dai = kataNoDai(dogu, bamen)
		local hits = ActionState.hits(bamen.timeline)
		local utsuAt = if hits[1] then hits[1].at else bamen.timeline.Startup
		local kemuri: { ArashiDogu.Fuda } = {}
		for index = 1, math.floor(bamen.def.Kazu) do
			kemuri[index] = atatameru(dai, ArashiDogu.KEMURI_SUJI, index, SUMI_IRO, SUMI_OKISA)
		end
		komeFudaOf[bamen.jotai] = {
			dai = dai,
			hibana = atatameru(dai, ArashiDogu.HIBANA, 1, SHIRO, HIBANA_FUDA),
			hi = atatameru(dai, ArashiDogu.HONOO_AKA, HI_KOMA, SHIRO, HI_OKISA.MagoichiKomeuchi),
			kemuri = kemuri,
		}
		local tame: { [Te]: ArashiDogu.Fuda } = {
			Migi = atatameru(dai, ArashiDogu.HONOO_AKA, TAME_KOMA, SHIRO, TAME_OKISA[2]),
			Hidari = atatameru(dai, ArashiDogu.HONOO_AKA, TAME_KOMA, SHIRO, TAME_OKISA[2]),
		}
		for _, fuda in tame do
			nemotoWoAwaseru(fuda, 0)
		end
		bamen.jotai.koshin = function(t: number, root: BasePart, _ashimoto: number)
			for te, fuda in tame do
				if t >= utsuAt then
					ArashiDogu.fudaWoKakusu(fuda)
					continue
				end
				local yure = math.sin(t * TAME_YURE[1] + (if te == "Migi" then 0 else 2))
				local okisa = TAME_OKISA[1] + (TAME_OKISA[2] - TAME_OKISA[1]) * (t / utsuAt)
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					jukoOf(bamen.model, root, te),
					okisa * (1 + TAME_YURE[2] * yure),
					0,
					TAME_YURE[3] * yure,
					true
				)
			end
		end
	end,
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local root = bamen.root
		local kome = komeFudaOf[bamen.jotai]
		if kome then
			local mae = mukiOf(root)
			local naka = jukoOf(bamen.model, root, "Migi"):Lerp(jukoOf(bamen.model, root, "Hidari"), 0.5)
			local ichi = naka + mae * KOME_MAE
			nemotoWoAwaseru(kome.hi, 0)
			hiWoDasu(dogu, kome.dai, kome.hibana, ichi - mae * HIBANA_OKU, HIBANA_FUDA, 0, def.Nobi)
			hiWoDasu(dogu, kome.dai, kome.hi, ichi, HI_OKISA.MagoichiKomeuchi, 0, def.Nobi)
			for index, fuda in kome.kemuri do
				kemuriWoDasu(dogu, bamen, kome.dai, fuda, index)
			end
		end
		sujiWoHashirasu(dogu, bamen)
		dogu.shime(def, root.Position, bamen.hankei)
	end,
}

-- 種類ごとの描き手
local hyo: { [string]: KataEgakuDogu.Egakite } = {
	MagoichiJudai = judai,
	MagoichiNicho = nichoOf("MagoichiNicho"),
	MagoichiRensha = nichoOf("MagoichiRensha"),
	MagoichiKomeuchi = komeuchi,
	MagoichiRanbu = egakiteOf(MagoichiEnshutsu.KATACHI.MagoichiRanbu),
}

return hyo
