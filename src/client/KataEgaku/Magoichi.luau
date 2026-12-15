--!strict
-- 孫市（KariMagoichi。回転式の拳銃 2 丁）の型の見た目の描き手（#469。わいへい 2026-12-10「主要敵キャラの攻撃時のエフェクトが
-- まだなさそう」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは
-- KataEnshutsuController）。向きと長さの計算は ReplicatedStorage.Shared の MagoichiEnshutsu（判定の形の中に収める決まりは
-- MagoichiEnshutsu.spec.luau）。銃口の火・弾の筋・きらめきの部品は、射線の帯と同じ client の Juko.luau（#476）に、型の道具
-- （dogu.buhin・dogu.tasu）を渡して作る（型の重さの記録 #317 に入る）。
--
-- - 銃を撃つ型（二丁撃ち・乱れ撃ち・込め撃ち・乱舞）: 当たりごとに、撃つ手（MagoichiEnshutsu.teOf）の銃口（手の骨の局所の
--   Y の上。MagoichiEnshutsu.jukoYOf）に火と煙の粒と、長い十字の閃き（絵の札。#555）、銃口から判定の形の中を走る弾の筋
-- - 込め撃ちと乱舞は、予備動作（溜め）の間、両手の銃口にきらめきを灯す（撃つ時刻に近いほど速く瞬く）
-- - 乱れ撃ちの締めは両手で扇の両端へ撃ち、込め撃ちは太い弾の筋。締めはカメラを少し揺らす（dogu.shime）
-- - 乱舞の締め（天へ撃った弾が降り注ぐ）は、判定の輪の内の点へ上から弾の筋が落ち、真ん中に火花、地面に輪が広がる
-- - 銃床打ち（MagoichiJudai）は撃たない。体の前の箱の中に、右から左へ払う弧と、打ち込んだ所の火花
-- - 狙撃（MagoichiSogeki）は判定を持たないのでここへ来ない。見た目は射線の帯（ShasenController。#476）が出す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local MagoichiEnshutsu = require(ReplicatedStorage.Shared.MagoichiEnshutsu)
local Juko = require(script.Parent.Parent.Juko)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Katachi = MagoichiEnshutsu.Katachi
type Te = MagoichiEnshutsu.Te

-- 煙の粒の色・大きさ・散る速さ
local KEMURI_IRO = Color3.fromRGB(196, 190, 180)
local KEMURI_OKISA = 1.1
local KEMURI_HAYASA = 3
-- 銃床打ちの弧の高さ（足もとから。周りを囲む下忍の頭より上）・太さ・厚み、火花の大きさと速さ
local JUDAI_TAKASA = 3.8
local JUDAI_FUTOSA = 0.35
local JUDAI_ATSUSA = 0.5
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

-- 体の向き（水平）
-- 銃口の閃きの絵。銃口から前へ出すスタッド、大きさ（形の ookisa が 1 の時の幅の半分ほど）、消えるまでの秒
local HIRAMEKI_MAE = 0.5
local HIRAMEKI_OKISA = 3.2
local HIRAMEKI_BYO = 0.16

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

-- 銃床打ち: 体の前の箱の中に、右から左へ払う弧と、打ち込んだ所の火花
local function judai(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local root = bamen.root
	local katachi = MagoichiEnshutsu.judaiOf(bamen.kata)
	if not katachi then
		return
	end
	local mae = mukiOf(root)
	local naka = Vector3.new(root.Position.X, bamen.ashimoto + JUDAI_TAKASA, root.Position.Z)
	local base = CFrame.lookAt(naka, naka + mae)
	local parts = dogu.waWoTsukuru(math.max(math.floor(def.Kazu), 3), dogu.iroOf(def.Iro2))
	local hankei, hiraki = katachi.hankei, katachi.hiraki
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if hirogari and kosa then
				dogu.waWoOku(
					parts,
					base,
					hankei,
					0,
					hiraki,
					JUDAI_FUTOSA,
					JUDAI_ATSUSA,
					dogu.toumeiOf(0.1, kosa),
					true,
					hirogari
				)
			end
		end,
		kesu = function()
			dogu.kesuAll(parts)
		end,
	})
	dogu.chirasu(naka + mae * katachi.hibana, dogu.KIRAMEKI, dogu.iroOf(def.Iro), def.Kazu, HIBANA_OKISA, HIBANA_HAYASA)
end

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
			else
				judai(dogu, bamen)
			end
		end,
	}
end

-- 種類ごとの描き手（MagoichiJudai・MagoichiNicho・MagoichiRensha・MagoichiKomeuchi・MagoichiRanbu）
local hyo: { [string]: KataEgakuDogu.Egakite } = {}
for kind, katachi in MagoichiEnshutsu.KATACHI do
	hyo[kind] = egakiteOf(katachi)
end

return hyo
