--!strict
-- 弁天（KariBenten。三味線と撥）の型の見た目の描き手（#488。わいへい 2026-12-10「べんてんねえさんは、通常こうげきもチャージ攻撃も
-- 楽器を弾いてそのおとが飛んでくる感じで」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。
-- 呼ぶのは KataEnshutsuController）。大きさと並びの計算は ReplicatedStorage.Shared の BentenEnshutsu。色は金（Iro）と朱（Iro2）。
--
-- 見分けは「大きな音符」（#649）。芯は飛ぶ音の波（判定の見た目 Mitame の Otonami。描くのは Otonami.luau）の音符の絵で、ここは手もとの
-- 脇役だけを描く。光の玉・輪・明かり・光の粒は出さない。
-- - 通常 3 段（BentenBachi・BentenKaeshi・BentenTsurune。直線）: 弾いた瞬間（判定の時刻）、撥の一打の飛沫（朱の絵の札 1 つ。下に濃い
--   同じ絵）が体の後ろで弾けて消える。3 段目はカメラを少し揺らす（dogu.shime）
-- - チャージ（BentenGenha。前への帯。#489）: 溜めの間、速くかき鳴らすたびに、小さな音符の札が金と朱の交互に、三味線から左右の上へ
--   昇って消える。締めの一撥で飛沫とカメラの揺れ
-- - 乱舞（BentenRanbu。足元の円。#490）: 掲げて溜める間、撥の手に光が灯って大きくなる。6 回の当たりごとに、足元から金と朱の
--   音の輪が交互に判定の半径まで広がり（輪の部品は 2 組を作って使い回す）、手元に粒が散る。弾いている間、撥の手が光って
--   軌跡（Trail）を残し、音符が三味線から四方八方へ嵐のように噴き出して判定の円を埋め尽くす（#549。粒の絵と
--   大きな札）。締めの一撥で音符が倍噴き、大きな輪と光の柱、カメラの揺れ。
--   当たり・秒・予兆は変えない
--
-- 直線の型は、飛ぶ波が判定の直線を進み、壁で止まる（Saegirareru）。ここは壁を知らないので、手元の見た目だけを描く

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local BentenEnshutsu = require(ReplicatedStorage.Shared.BentenEnshutsu)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Katachi = BentenEnshutsu.Katachi

-- 撥の一打の飛沫: 体の真ん中から後ろ・上への離れ（体を隠さない）、出た時の大きさの割合、下に敷く濃い絵の大きさの倍率と明るさ、
-- 型ごとの傾き（度。時計回り。絵は右上へ跳ねるので、表に無い型は真上。1 段目は右上、返し撥は左上）
local SHIBUKI_USHIRO = 0.7
local SHIBUKI_UE = 0.3
local SHIBUKI_HAJIME = 0.4
local SHIBUKI_SHITA = 1.12
local SHIBUKI_KURAI = 0.28
local SHIBUKI_KATAMUKI: { [string]: number } = { BentenBachi = 0, BentenKaeshi = -90 }
local SHIBUKI_MAUE = -45
-- 昇る小さな音符の傾き（度。昇る側へ）、体の真ん中からの高さ、途中で型が止まった時に薄れて消える秒
local NOBORU_KATAMUKI = 10
local NOBORU_TAKASA = 0.2
local NOBORU_KESU = 0.15
-- 予備動作の間、札を見えない濃さで先に出しておく（宙の札の絵は、初めて出してから約 0.4 秒写らない）
local ATATAME = 0.98
-- 弾いた所の粒の大きさと速さ（乱舞）
local TSUBU_OKISA = 0.6
local TSUBU_HAYASA = 7
-- 骨の見つからない体の、撥の手の位置（体の真ん中から前・上へ）
local NASHI_MAE = 1.2
local NASHI_UE = 0.6
-- 乱舞の足元の輪の 1 組の部品の数・太さ・厚み、締めの大きな輪の太さ、光の柱の濃さ、撥の軌跡の秒と幅
local RANBU_WA_KAZU = BentenEnshutsu.RANBU_WA_KAZU
local RANBU_WA_FUTOSA = 0.4
local RANBU_WA_ATSUSA = 0.25
local SHIME_WA_FUTOSA = 0.8
local HASHIRA_TOUMEI = 0.2
local KISEKI_BYO = 0.25
local KISEKI_HABA = 0.7
-- 手の骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1

-- 個体 → 撥の手（右手）の骨と、次に探し直す時刻（体が消えたら一緒に消える）
local teNoHone: { [Model]: { joint: Instance?, tsugi: number } } = setmetatable({}, { __mode = "k" }) :: any
-- 乱舞を出している個体の見た目 → 音符の噴き出す元と、足もとの輪 2 組（金・朱。当たりごとに使い回す。見た目が消えたら一緒に消える）
local fukiOf: { [KataEgakuDogu.Jotai]: { ParticleEmitter } } = setmetatable({}, { __mode = "k" }) :: any
local waOf: { [KataEgakuDogu.Jotai]: { { Part } } } = setmetatable({}, { __mode = "k" }) :: any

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

-- 撥の一打の飛沫の札。shita は濃い絵（札の大きさいっぱい）、ue は上に重ねる朱の絵
type Shibuki = { dai: Part, shita: ArashiDogu.Fuda, ue: ImageLabel, okisa: number }
-- 弾くのを待っている飛沫（型の始めに見えない濃さで出し、当たりで弾けさせる）
local shibukiOf: { [KataEgakuDogu.Jotai]: Shibuki } = setmetatable({}, { __mode = "k" }) :: any

local function shibukiWoTsukuru(dogu: Dogu, bamen: Bamen): Shibuki
	local iro = dogu.iroOf(bamen.def.Iro2)
	local dai = dogu.buhin(Vector3.one * 0.2, iro, 1)
	local e: ArashiDogu.E = { image = KataKazari.E.SHIBUKI, koma = 1, layout = Enum.ParticleFlipbookLayout.None }
	local shita = ArashiDogu.fuda(dai, e, 1, Color3.new():Lerp(iro, SHIBUKI_KURAI))
	-- 1 枚の絵なので、切り出さずに全体を使う
	shita.label.ImageRectSize = Vector2.zero
	-- 斜めに傾けると飛沫の先が札の枠からはみ出すので、枠で切らない
	shita.gui.ClipsDescendants = false
	local ue = shita.label:Clone()
	ue.ImageColor3 = iro
	ue.ImageTransparency = 1
	ue.AnchorPoint = Vector2.one / 2
	ue.Position = UDim2.fromScale(0.5, 0.5)
	ue.Size = UDim2.fromScale(1 / SHIBUKI_SHITA, 1 / SHIBUKI_SHITA)
	ue.Rotation = 0
	ue.ZIndex = shita.label.ZIndex + 1
	-- 傾きは下の絵と一緒に回る
	ue.Parent = shita.label
	return { dai = dai, shita = shita, ue = ue, okisa = BentenEnshutsu.teWaOf(bamen.def.Kind, bamen.kata) * 2 }
end

-- 飛沫の札を、体の後ろに置く。wari は広がりきった大きさに対する割合
local function shibukiWoOku(dogu: Dogu, one: Shibuki, root: BasePart, wari: number, toumei: number, katamuki: number)
	local ichi = root.Position - mukiOf(root) * SHIBUKI_USHIRO + Vector3.new(0, SHIBUKI_UE, 0)
	ArashiDogu.fudaWoOku(dogu, one.shita, ichi, one.okisa * SHIBUKI_SHITA * wari, toumei, katamuki)
end

-- 型の始め: 飛沫の札を見えない濃さで出しておく。かき鳴らす型は、そのたびに小さな音符を昇らせる
local function kamaeru(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def = bamen.def
	local jotai = bamen.jotai
	local yobi = bamen.timeline.Startup
	local machi = shibukiWoTsukuru(dogu, bamen)
	shibukiOf[jotai] = machi
	local onpuDai: Part? = nil
	local onpuList: { ArashiDogu.Fuda } = {}
	if katachi.kakinarasu then
		local dai = dogu.buhin(Vector3.one * 0.2, dogu.iroOf(def.Iro), 1)
		onpuDai = dai
		for ban = 1, BentenEnshutsu.noboruKazuOf(yobi) do
			local iro = if ban % 2 == 1 then def.Iro else def.Iro2
			-- 隣どうしが違う音符になるように選ぶ
			onpuList[ban] = ArashiDogu.fuda(dai, ArashiDogu.ONPU, ban * 3 + 1, dogu.iroOf(iro))
		end
	end
	jotai.koshin = function(t: number, root: BasePart, _ashimoto: number)
		if shibukiOf[jotai] then
			shibukiWoOku(dogu, machi, root, 1, ATATAME, 0)
		end
		local migi = mukiOf(root):Cross(Vector3.yAxis)
		local moto = root.Position + Vector3.new(0, NOBORU_TAKASA, 0)
		for ban, fuda in onpuList do
			local u = BentenEnshutsu.noboruOf(t, yobi, ban)
			if u then
				local katamuki = if u.yoko > 0 then -NOBORU_KATAMUKI else NOBORU_KATAMUKI
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					moto + migi * u.yoko + Vector3.new(0, u.ue, 0),
					u.okisa,
					u.toumei,
					katamuki
				)
			elseif t < yobi then
				ArashiDogu.fudaWoOku(dogu, fuda, moto, BentenEnshutsu.NOBORU_OKISA[2], ATATAME, 0)
			else
				ArashiDogu.fudaWoKakusu(fuda)
			end
		end
	end
	table.insert(jotai.kesu, function()
		-- 弾いた後の飛沫は、dogu.tasu が薄れるまで動かして消す
		if shibukiOf[jotai] then
			shibukiOf[jotai] = nil
			machi.dai:Destroy()
		end
		-- 昇っている途中の音符は、短く薄れて消える（1 コマで消えない）
		local dai = onpuDai
		if not dai then
			return
		end
		local kieru: { ArashiDogu.Fuda } = {}
		for _, fuda in onpuList do
			if fuda.mieru and fuda.toumei < ATATAME - 0.1 then
				table.insert(kieru, fuda)
			else
				ArashiDogu.fudaWoKakusu(fuda)
			end
		end
		if #kieru == 0 then
			dai:Destroy()
			return
		end
		dogu.tasu({
			hajime = os.clock(),
			nagasa = NOBORU_KESU,
			koshin = function(t: number)
				for _, fuda in kieru do
					fuda.label.ImageTransparency = fuda.toumei + (1 - fuda.toumei) * math.clamp(t / NOBORU_KESU, 0, 1)
				end
			end,
			kesu = function()
				dai:Destroy()
			end,
		})
	end)
end

-- 弾いた瞬間: 先に出しておいた飛沫が弾けて消える。締め（ban == kazu）は dogu.shime
local function hajiku(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	local def = bamen.def
	local root = bamen.root
	local jotai = bamen.jotai
	local one = shibukiOf[jotai] or shibukiWoTsukuru(dogu, bamen)
	shibukiOf[jotai] = nil
	local katamuki = SHIBUKI_KATAMUKI[def.Kind] or SHIBUKI_MAUE
	local iro = dogu.iroOf(def.Iro2)
	local nagasa = KataEnshutsu.nagasaOf(def)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			-- 当たりの印と同じ見え方（白く光ってから朱になり、上の絵から先に薄れる）
			local hirogari, akarui, koi, shiro = HibanaHade.hamonOf(t / nagasa)
			one.ue.ImageTransparency = akarui
			one.ue.ImageColor3 = iro:Lerp(Color3.new(1, 1, 1), shiro)
			shibukiWoOku(dogu, one, root, SHIBUKI_HAJIME + (1 - SHIBUKI_HAJIME) * hirogari, koi, katamuki)
		end,
		kesu = function()
			one.dai:Destroy()
		end,
	})
	if ban >= kazu then
		dogu.shime(def, root.Position, bamen.hankei)
	end
end

local function hikuOf(katachi: Katachi): KataEgakuDogu.Egakite
	return {
		hajime = function(dogu: Dogu, bamen: Bamen)
			kamaeru(dogu, bamen, katachi)
		end,
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			hajiku(dogu, bamen, ban, kazu)
		end,
	}
end

-- 足もとの輪の部品 parts を、時刻 os.clock() から広げる（判定の半径 hankei まで。濃さは Nobi・Nokori）
local function waWoHirogeru(
	dogu: Dogu,
	def: KataEgakuDogu.Def,
	parts: { Part },
	base: CFrame,
	hankei: number,
	futosa: number
)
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
					futosa,
					RANBU_WA_ATSUSA,
					dogu.toumeiOf(0.05, kosa),
					false,
					1
				)
			else
				for _, part in parts do
					part.Transparency = 1
				end
			end
		end,
		kesu = function() end,
	})
end

-- 乱舞の始め: 撥の手の光と軌跡、音符の嵐、足もとの輪 2 組を作り、型の間ずっと動かす
local function ranbuHajime(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def = bamen.def
	local model = bamen.model
	local yobi = bamen.timeline.Startup
	local owari = yobi + bamen.timeline.Active
	local kin, shu = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	-- 撥の手の光（溜めの間に大きくなり、弾いている間は瞬く）と、弾いている間の撥の軌跡
	local te = dogu.buhin(Vector3.one * katachi.tomoshi, kin, 1)
	te.Shape = Enum.PartType.Ball
	local akari = Instance.new("PointLight")
	akari.Color = kin
	akari.Range = 14
	akari.Brightness = 0
	akari.Shadows = false
	akari.Parent = te
	local kisekiUe = Instance.new("Attachment")
	kisekiUe.Position = Vector3.new(0, KISEKI_HABA / 2, 0)
	kisekiUe.Parent = te
	local kisekiShita = Instance.new("Attachment")
	kisekiShita.Position = Vector3.new(0, -KISEKI_HABA / 2, 0)
	kisekiShita.Parent = te
	local kiseki = Instance.new("Trail")
	kiseki.Attachment0 = kisekiUe
	kiseki.Attachment1 = kisekiShita
	kiseki.Lifetime = KISEKI_BYO
	kiseki.Color = ColorSequence.new(kin, shu)
	kiseki.Transparency = NumberSequence.new(0.1, 1)
	kiseki.LightEmission = 1
	kiseki.LightInfluence = 0
	kiseki.FaceCamera = true
	kiseki.Enabled = false
	kiseki.Parent = te
	-- 音符の嵐（#549）。三味線から四方八方へ噴き出す粒、判定の円いっぱいに舞う粒（区画ごとの台）、飛び交う大きな音符の札
	local shiro = Color3.fromRGB(255, 250, 235)
	local dai = dogu.buhin(Vector3.one * 0.2, kin, 1)
	local fukiList: { ParticleEmitter } = {}
	local kukakuList: { { dai: Part, tsubu: { ParticleEmitter }, kakudo: number } } = {}
	local fudaList: { ArashiDogu.Fuda } = {}
	local shigoto: { () -> () } = {}
	for _, iro in { kin, shu, shiro } do
		table.insert(shigoto, function()
			table.insert(
				fukiList,
				ArashiDogu.tsubu(te, {
					Color = ColorSequence.new(iro),
					Size = NumberSequence.new(1, 2),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(0.75, 0.05),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Lifetime = NumberRange.new(0.45, 0.7),
					Speed = NumberRange.new(14, 27),
					-- 横へは 360 度、上下へは少し
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(22, 180),
					Rotation = NumberRange.new(-25, 25),
					RotSpeed = NumberRange.new(-90, 90),
				}, ArashiDogu.ONPU)
			)
		end)
	end
	for index = 1, BentenEnshutsu.ARASHI_KUKAKU do
		table.insert(shigoto, function()
			local haba = bamen.hankei * 0.62
			local oki = dogu.buhin(Vector3.new(haba, 5, haba), kin, 1)
			local tsubuList: { ParticleEmitter } = {}
			for ban, iro in { kin, shu } do
				tsubuList[ban] = ArashiDogu.tsubu(oki, {
					Color = ColorSequence.new(iro),
					Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.4),
						NumberSequenceKeypoint.new(0.25, 1.9),
						NumberSequenceKeypoint.new(1, 1.4),
					}),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.1),
						NumberSequenceKeypoint.new(0.7, 0.1),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Lifetime = NumberRange.new(0.5, 0.9),
					Speed = NumberRange.new(3, 7),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(70, 70),
					Rotation = NumberRange.new(-25, 25),
					RotSpeed = NumberRange.new(-60, 60),
				}, ArashiDogu.ONPU)
			end
			kukakuList[index] =
				{ dai = oki, tsubu = tsubuList, kakudo = (index - 1) * math.pi * 2 / BentenEnshutsu.ARASHI_KUKAKU }
		end)
	end
	for index = 1, BentenEnshutsu.ARASHI_FUDA do
		table.insert(shigoto, function()
			fudaList[index] = ArashiDogu.fuda(
				dai,
				ArashiDogu.ONPU,
				index,
				if index % 3 == 0 then shiro elseif index % 3 == 1 then kin else shu
			)
		end)
	end
	local kumu = ArashiDogu.kumu(shigoto, yobi * 0.7)
	fukiOf[bamen.jotai] = fukiList
	-- 足もとの輪 2 組（金と朱。当たりごとに交互に使い回す）
	local sets = { dogu.waWoTsukuru(RANBU_WA_KAZU, kin), dogu.waWoTsukuru(RANBU_WA_KAZU, shu) }
	waOf[bamen.jotai] = sets
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local hiku = t >= yobi and t < owari
		-- 撥の手の光
		local tame = BentenEnshutsu.tomoshiOf(t, yobi)
		local kosa = if hiku then 0.8 + 0.2 * math.sin(t * 40) else tame
		if kosa > 0 then
			te.Position = teOf(model, root, ashimoto)
			te.Size = Vector3.one * katachi.tomoshi * (0.5 + 0.5 * kosa)
			te.Transparency = dogu.toumeiOf(0.1, kosa)
			akari.Brightness = 3 * kosa
		else
			te.Transparency = 1
			akari.Brightness = 0
		end
		kiseki.Enabled = hiku
		-- 音符の嵐（弾いている間だけ。大きな音符は締めの後に外へ抜けきるまで）
		kumu(t)
		local here = Vector3.new(root.Position.X, ashimoto, root.Position.Z)
		dai.Position = here
		for _, fuki in fukiList do
			-- 溜めの間も音符が少しこぼれる
			fuki.Enabled = t > 0.3 and t < owari
			fuki.Rate = if hiku then BentenEnshutsu.ARASHI_WAKU else BentenEnshutsu.ARASHI_TAME
		end
		for _, kukaku in kukakuList do
			-- 区画の台は体の周りをゆっくり回る。操作キャラの手前の区画は粒を減らす
			local kakudo = kukaku.kakudo + t * BentenEnshutsu.ARASHI_MAWARI
			local ichi = here
				+ Vector3.new(math.cos(kakudo), 0, math.sin(kakudo)) * bamen.hankei * 0.6
				+ Vector3.new(0, 4.2, 0)
			kukaku.dai.CFrame = CFrame.new(ichi)
			for _, item in kukaku.tsubu do
				item.Enabled = hiku
				item.Rate = BentenEnshutsu.ARASHI_RATE * ArashiDogu.herasu(dogu, ichi, 5)
			end
		end
		for index, fuda in fudaList do
			local u = BentenEnshutsu.fudaOf(t - yobi, owari - yobi, index, bamen.hankei)
			if u then
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					here + Vector3.new(u.x, u.takasa, u.z),
					u.okisa,
					u.toumei,
					math.sin(t * 7 + index) * 18
				)
			else
				ArashiDogu.fudaWoKakusu(fuda)
			end
		end
	end
	table.insert(bamen.jotai.kesu, function()
		te:Destroy()
		for _, kukaku in kukakuList do
			kukaku.dai:Destroy()
		end
		dai:Destroy()
		for _, parts in sets do
			dogu.kesuAll(parts)
		end
	end)
end

-- 乱舞の当たり: 足もとから金と朱の輪が交互に広がり、手元に粒が散る。締めは大きな輪と光の柱、カメラの揺れ
local function ranbuAtari(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	local def = bamen.def
	local root = bamen.root
	local chushin = Vector3.new(root.Position.X, bamen.ashimoto + 0.3, root.Position.Z)
	local base = CFrame.new(chushin)
	local kumi = BentenEnshutsu.waIroOf(ban)
	local iro = if kumi == 1 then def.Iro else def.Iro2
	local sets = waOf[bamen.jotai]
	if sets and sets[kumi] then
		waWoHirogeru(dogu, def, sets[kumi], base, bamen.hankei, RANBU_WA_FUTOSA)
	end
	local te = teOf(bamen.model, root, bamen.ashimoto)
	dogu.chirasu(te, dogu.KIRAMEKI, dogu.iroOf(iro), math.max(math.floor(def.Kazu), 1), TSUBU_OKISA, TSUBU_HAYASA)
	-- 弾くたびに音符がどっと噴き出す。締めは倍
	for _, fuki in fukiOf[bamen.jotai] or {} do
		fuki:Emit(if ban < kazu then BentenEnshutsu.ARASHI_FUKU else BentenEnshutsu.ARASHI_FUKU * 2)
	end
	if ban < kazu then
		return
	end
	-- 締め: 大きな輪（金）と光の柱（朱の芯）
	dogu.hirogaruWa(def, base, bamen.hankei, dogu.iroOf(def.Iro), SHIME_WA_FUTOSA, 0.05)
	local takasa, hankei = BentenEnshutsu.hashiraOf(bamen.hankei)
	local hashira = dogu.buhin(Vector3.new(takasa, hankei * 2, hankei * 2), dogu.iroOf(def.Iro2), 1)
	hashira.Shape = Enum.PartType.Cylinder
	local nagasa = KataEnshutsu.nagasaOf(def) * 1.5
	dogu.tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			local a = math.clamp(t / nagasa, 0, 1)
			local nobi = math.clamp(t / math.max(def.Nobi, 0.01), 0, 1)
			local h = takasa * (0.3 + 0.7 * nobi)
			local futosa = hankei * 2 * (1 - 0.6 * a)
			hashira.Size = Vector3.new(h, futosa, futosa)
			hashira.CFrame = CFrame.new(chushin + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			hashira.Transparency = dogu.toumeiOf(HASHIRA_TOUMEI, 1 - a)
		end,
		kesu = function()
			hashira:Destroy()
		end,
	})
	dogu.chirasu(
		chushin + Vector3.new(0, 2, 0),
		dogu.KIRAMEKI,
		dogu.iroOf(def.Iro),
		math.max(math.floor(def.Kazu), 1) * 3,
		TSUBU_OKISA * 1.5,
		TSUBU_HAYASA * 2
	)
	dogu.shime(def, root.Position, bamen.hankei)
end

-- 種類ごとの描き手（BentenBachi・BentenKaeshi・BentenTsurune・BentenGenha は弾く手元、BentenRanbu は乱舞）
local hyo: { [string]: KataEgakuDogu.Egakite } = {}
for kind, katachi in BentenEnshutsu.KATACHI do
	if katachi.ranbu then
		hyo[kind] = {
			hajime = function(dogu: Dogu, bamen: Bamen)
				ranbuHajime(dogu, bamen, katachi)
			end,
			atari = ranbuAtari,
		}
	else
		hyo[kind] = hikuOf(katachi)
	end
end

return hyo
