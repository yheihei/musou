--!strict
-- 弁天（KariBenten。三味線と撥）の型の見た目の描き手（#488。わいへい 2026-12-10「べんてんねえさんは、通常こうげきもチャージ攻撃も
-- 楽器を弾いてそのおとが飛んでくる感じで」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。
-- 呼ぶのは KataEnshutsuController）。大きさの計算は ReplicatedStorage.Shared の BentenEnshutsu（決まりは BentenEnshutsu.spec.luau）。
--
-- 色は金（Iro）と朱（Iro2）。素材は部品（Neon）と、エンジンの組み込みの粒の絵だけ。
--
-- - 通常 3 段（BentenBachi・BentenKaeshi・BentenTsurune。直線）: 予備動作の間、撥の手に金の光が灯って濃くなる。弾いた瞬間
--   （判定の時刻）、手元から前へ向いた音の輪が広がり、金と朱の粒が散る。飛ぶ音の波そのものは判定の見た目（Mitame の
--   Otonami。NageShurikenController）が描く。3 段目は輪と粒を大きくし、カメラを少し揺らす（dogu.shime）
-- - チャージ（BentenGenha。前への帯。#489）: 溜めの間、撥の手に光を灯したまま、速くかき鳴らすたびに手元から金と朱の粒が散る。
--   締めの一撥で大きな音の輪と粒、カメラの揺れ。飛ぶ大きな音の波は Mitame の Otonami
--
-- 直線の型は、飛ぶ波が判定の直線を進み、壁で止まる（Saegirareru）。ここは壁を知らないので、手元の見た目だけを描く

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local BentenEnshutsu = require(ReplicatedStorage.Shared.BentenEnshutsu)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Katachi = BentenEnshutsu.Katachi

-- 手元の音の輪の部品の数・太さ・厚み
local WA_KAZU = 10
local WA_FUTOSA = 0.18
local WA_ATSUSA = 0.18
-- 弾いた所の粒の大きさと速さ
local TSUBU_OKISA = 0.6
local TSUBU_HAYASA = 7
-- 骨の見つからない体の、撥の手の位置（体の真ん中から前・上へ）
local NASHI_MAE = 1.2
local NASHI_UE = 0.6
-- 手の骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1

-- 個体 → 撥の手（右手）の骨と、次に探し直す時刻（体が消えたら一緒に消える）
local teNoHone: { [Model]: { joint: Instance?, tsugi: number } } = setmetatable({}, { __mode = "k" }) :: any

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 撥の手（右手）の今の位置。骨の体は手首の骨、R15 の体は手の部品、無ければ体の前。足もとから TE_SHITA より下げない
local function teOf(model: Model, root: BasePart, ashimoto: number): Vector3
	local oboe = teNoHone[model]
	if not oboe then
		oboe = { joint = nil, tsugi = 0 }
		teNoHone[model] = oboe
	end
	local joint = oboe.joint
	if joint and not joint:IsDescendantOf(model) then
		joint = nil
	end
	if not joint and os.clock() >= oboe.tsugi then
		oboe.tsugi = os.clock() + SAGASU_KANKAKU
		if Appearance.isBoneBody(model) then
			local name = Kiseki.boneOf("RightWrist") or "RightHand"
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("Bone") and descendant.Name == name then
					joint = descendant
					break
				end
			end
		else
			joint = model:FindFirstChild("RightHand")
		end
	end
	oboe.joint = joint
	local ichi: Vector3
	if joint and joint:IsA("Bone") then
		ichi = joint.TransformedWorldCFrame.Position
	elseif joint and joint:IsA("BasePart") then
		ichi = joint.Position
	else
		ichi = root.Position + mukiOf(root) * NASHI_MAE + Vector3.new(0, NASHI_UE, 0)
	end
	return Vector3.new(ichi.X, math.max(ichi.Y, ashimoto + BentenEnshutsu.TE_SHITA), ichi.Z)
end

-- 予備動作の間、撥の手に金の光を灯す（振りかぶるにつれて濃くなり、弾く時刻に消える）。かき鳴らす型は、かき鳴らすたびに
-- 手元から粒を散らす（型を出し始めてからの秒で数えるので、遅れて見え始めても散らしすぎない）
local function tomosu(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def = bamen.def
	local model = bamen.model
	local yobi = bamen.timeline.Startup
	local naratta = BentenEnshutsu.kakinarashiOf(bamen.jotai.mae, yobi)
	local tama = dogu.buhin(Vector3.one * katachi.tomoshi, dogu.iroOf(def.Iro), 1)
	tama.Shape = Enum.PartType.Ball
	local akari = Instance.new("PointLight")
	akari.Color = dogu.iroOf(def.Iro)
	akari.Range = 8
	akari.Brightness = 0
	akari.Shadows = false
	akari.Parent = tama
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local kosa = BentenEnshutsu.tomoshiOf(t, yobi)
		if kosa <= 0 then
			tama.Transparency = 1
			akari.Brightness = 0
			return
		end
		local te = teOf(model, root, ashimoto)
		tama.Position = te
		if katachi.kakinarasu then
			local kaisu = BentenEnshutsu.kakinarashiOf(t, yobi)
			if kaisu > naratta then
				naratta = kaisu
				local iro = if kaisu % 2 == 0 then def.Iro else def.Iro2
				dogu.chirasu(te, dogu.KIRAMEKI, dogu.iroOf(iro), 3, TSUBU_OKISA * 0.8, TSUBU_HAYASA * 0.6)
			end
		end
		tama.Size = Vector3.one * katachi.tomoshi * (0.5 + 0.5 * kosa + math.sin(t * 30) * 0.06)
		tama.Transparency = dogu.toumeiOf(0.15, kosa)
		akari.Brightness = 2 * kosa
	end
	table.insert(bamen.jotai.kesu, function()
		tama:Destroy()
	end)
end

-- 弾いた瞬間: 手元から前へ向いた音の輪が広がり、金と朱の粒が散る。締め（ban == kazu）は dogu.shime
local function hajiku(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	local def = bamen.def
	local root = bamen.root
	local hankei = BentenEnshutsu.teWaOf(def.Kind, bamen.kata)
	local te = teOf(bamen.model, root, bamen.ashimoto)
	local mae = mukiOf(root)
	-- 輪の面を前へ向ける（水平の円を、前を軸に立てる）
	local base = CFrame.lookAt(te, te + mae) * CFrame.Angles(-math.pi / 2, 0, 0)
	if hankei > 0 then
		local parts = dogu.waWoTsukuru(WA_KAZU, dogu.iroOf(def.Iro))
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
				if hirogari and kosa then
					dogu.waWoOku(
						parts,
						base,
						hankei * hirogari,
						0,
						math.pi * 2,
						WA_FUTOSA,
						WA_ATSUSA,
						dogu.toumeiOf(0.1, kosa),
						false,
						1
					)
				end
			end,
			kesu = function()
				dogu.kesuAll(parts)
			end,
		})
	end
	local tsubu = math.max(math.floor(def.Kazu), 1)
	dogu.chirasu(te, dogu.KIRAMEKI, dogu.iroOf(def.Iro), tsubu, TSUBU_OKISA, TSUBU_HAYASA)
	dogu.chirasu(te, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), math.ceil(tsubu / 2), TSUBU_OKISA, TSUBU_HAYASA * 0.6)
	if ban >= kazu then
		dogu.shime(def, root.Position, bamen.hankei)
	end
end

local function hikuOf(katachi: Katachi): KataEgakuDogu.Egakite
	return {
		hajime = function(dogu: Dogu, bamen: Bamen)
			tomosu(dogu, bamen, katachi)
		end,
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			hajiku(dogu, bamen, ban, kazu)
		end,
	}
end

-- 種類ごとの描き手（BentenBachi・BentenKaeshi・BentenTsurune・BentenGenha）
local hyo: { [string]: KataEgakuDogu.Egakite } = {}
for kind, katachi in BentenEnshutsu.KATACHI do
	hyo[kind] = hikuOf(katachi)
end

return hyo
