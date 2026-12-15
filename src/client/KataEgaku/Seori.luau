--!strict
-- 瀬織（KariSeori。武器は木槌）の通常 3 段・祓え打ち・呪いの釘・乱舞の見た目の描き手（#471）。種類（型の Enshutsu の Kind）→
-- 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・
-- ダメージ・予兆の印・骨の動き・呪いの紫（WanaService）には触らない。位置の計算は ReplicatedStorage.Shared の SeoriEnshutsu
-- （判定の形の中に収める決まりは SeoriEnshutsu.spec.luau）。
--
-- 見分けは「木槌の重い打撃」。打った所の閃光と、そこから走る地割れ（黒い芯に紫の縁の絵の帯）、土煙（Iro2）。木槌の振りは
-- 武器の軌跡（UgokiController の Trail。瀬織は紫の太いかすれ）が見せる（#555。前は Neon の部品を並べた白い弧と白い輪で、
-- 棒に見え、地割れの始まりを覆った）。
-- - SeoriUchi（木槌打ち）: 当たりで、打った所から前へ短い地割れ 3 本と土煙
-- - SeoriKuiuchi（杭打ち）: 当たりで、足もとから周りへ地割れ 6 本と土煙
-- - SeoriHarae（祓え打ち。チャージ）: 溜めの間、木槌へ呪符が集まる。当たりで、打った所から箱いっぱいに地割れ 5 本が一斉に
--   走って光り、割れ目の先に紫の火花、箱の先へ土煙。割れ目は少し残って消える。カメラを揺らす
-- - SeoriNagi（横薙ぎ）: 当たりで、扇の半ばを左から右へ走る衝撃の帯（かすれた筋の弧）と、薙ぎ終わりの土煙
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local SeoriEnshutsu = require(ReplicatedStorage.Shared.SeoriEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Ten = SeoriEnshutsu.Ten

-- 横薙ぎの衝撃の帯の幅（始め・終わり）と色、いちばん濃いときの透明度
local NAGI_HABA0 = 2
local NAGI_HABA1 = 6
local NAGI_IRO = Color3.fromRGB(205, 150, 255)
local NAGI_TOUMEI = 0.05
-- 帯の真ん中を通す半径（扇の半径に対する割合。帯の幅で、扇の半ばから縁の手前までを覆う）
local NAGI_HANKEI = 0.62
-- 地割れの色（縁の光）、地面から浮かす高さ、走る秒・残る秒・消える秒、割れ目に沿う火花の色
local HIBI_IRO = Color3.fromRGB(205, 130, 255)
local HIBI_UKI = 0.12
local HIBI_HASHIRU = 0.07
local HIBI_NOKORU = 0.35
local HIBI_KIERU = 0.55
-- 走った瞬間に割れ目が光っている秒（この間は光を足して描き、後は暗い割れ目と紫の縁に落ち着く）
local HIBI_HIKARU = 0.28
local HIBI_HIBANA = Color3.fromRGB(220, 160, 255)
-- 打った所の閃光。衝撃の半径に対する大きさの割合と下限、消えるまでの秒、カメラから見て奥へずらすスタッド（木槌の後ろ）
local UCHI_SENKO = 1.3
local UCHI_SENKO_MIN = 3
local UCHI_SENKO_BYO = 0.24
local UCHI_SENKO_OKU = 1.5
-- 祓え打ちの溜めの呪符。1 秒に出す数（溜めの終わり）・大きさ・集まる球の半径
local OFUDA: ArashiDogu.E = { image = KataKazari.E.OFUDA, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 }
local OFUDA_KAZU = 16
local OFUDA_OKISA = 1.1
local OFUDA_HANKEI = 2.6
-- 衝撃の輪の太さといちばん濃いときの透明度
local WA_FUTOSA = 0.5
local WA_TOUMEI = 0.2
-- 土煙の粒の大きさと速さ、火花の粒の数・大きさ・速さ
local KEMURI_OKISA = 1.8
local KEMURI_HAYASA = 6
local HIBANA_KAZU = 6
local HIBANA_OKISA = 0.45
local HIBANA_HAYASA = 8
-- 釘の太さと長さ、いちばん濃いときの透明度
local KUGI_FUTOSA = 0.16
local KUGI_NAGASA = 1.4
local KUGI_TOUMEI = 0.05
-- カメラから見て操作キャラの手前に重なる部品（dogu.temaeOf。#307）は透かす。重なりきった時の透明度と、重なりを見る幅
local TEMAE_TOUMEI = 0.9
local TEMAE_HABA = 2
-- 乱舞の大釘が操作キャラの手前に重なった時の透明度
local KUGI_TEMAE = 0.88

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

-- 地面の点（足もとの座標 ten）の、世界の位置。高さは地面に合わせる
local function jimenNoIchi(kijun: CFrame, ten: Ten, jimenOf: (x: number, z: number) -> number): Vector3
	local ichi = ichiOf(kijun, ten)
	return Vector3.new(ichi.X, jimenOf(ichi.X, ichi.Z), ichi.Z)
end

-- 打った所から走る地割れ（SeoriEnshutsu.hibiOf）。一斉に走って少し残り、薄れて消える。割れ目の先に紫の火花
local function hibiWoHashiraseru(dogu: Dogu, bamen: Bamen, kijun: CFrame)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local obis: { KataKazari.Obi } = {}
	for index, hibi in SeoriEnshutsu.hibiOf(bamen.kata) do
		local a = jimenNoIchi(kijun, hibi.a, jimenOf)
		local b = jimenNoIchi(kijun, hibi.b, jimenOf)
		local image = if index % 2 == 1 then KataKazari.E.HIBI else KataKazari.E.HIBI2
		table.insert(obis, KataKazari.jimenObi(dogu, a, b, hibi.haba0, hibi.haba1, HIBI_UKI, image, HIBI_IRO, 0))
		dogu.chirasu(b + Vector3.new(0, 0.4, 0), dogu.KIRAMEKI, HIBI_HIBANA, 3, HIBANA_OKISA, HIBANA_HAYASA)
	end
	if #obis == 0 then
		return
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = HIBI_HASHIRU + HIBI_NOKORU + HIBI_KIERU,
		koshin = function(t: number)
			local made = math.clamp(t / HIBI_HASHIRU, 0, 1)
			local toumei = math.clamp((t - HIBI_HASHIRU - HIBI_NOKORU) / HIBI_KIERU, 0, 1)
			local hikari = 1 - math.clamp(t / HIBI_HIKARU, 0, 1)
			for _, obi in obis do
				obi.beam.LightEmission = hikari
				KataKazari.obiWoMiseru(obi, made, toumei)
			end
		end,
		kesu = function()
			for _, obi in obis do
				obi.dai:Destroy()
			end
		end,
	})
end

-- 打った所の閃光と、そこから走る地割れと土煙
local function furiorosu(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local uchi = SeoriEnshutsu.uchiOf(bamen.kata)
	if not uchi then
		return
	end
	local kijun = kijunOf(bamen.root, bamen.ashimoto)
	hibiWoHashiraseru(dogu, bamen, kijun)
	local iro2 = dogu.iroOf(def.Iro2)
	local chushin = ichiOf(kijun, uchi.chushin)
	-- 打った所の閃光（木槌の頭と地面の接点。前は白い輪で、地割れの始まりを覆っていた）
	KataKazari.senko(
		dogu,
		chushin + Vector3.new(0, 0.5, 0),
		HIBI_IRO,
		math.max(uchi.hankei, UCHI_SENKO_MIN) * UCHI_SENKO,
		UCHI_SENKO_BYO,
		UCHI_SENKO_OKU,
		KataKazari.E.SHOGEKI
	)
	dogu.chirasu(chushin + Vector3.new(0, 0.6, 0), dogu.KEMURI, iro2, def.Kazu * 2, KEMURI_OKISA, KEMURI_HAYASA)
	-- 衝撃が箱の先へ走る土煙（祓え打ち）
	for _, ten in SeoriEnshutsu.hashiruOf(bamen.kata) do
		dogu.chirasu(
			ichiOf(kijun, ten) + Vector3.new(0, 0.6, 0),
			dogu.KEMURI,
			iro2,
			def.Kazu,
			KEMURI_OKISA,
			KEMURI_HAYASA
		)
	end
	dogu.shime(def, chushin, math.max(uchi.hankei, bamen.hankei))
end

-- 横薙ぎ: 扇の内側を左から右へ走る弧と、薙ぎ終わりの土煙
local function nagi(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local katachi = SeoriEnshutsu.nagiOf(bamen.kata)
	if not katachi then
		return
	end
	local kijun = kijunOf(bamen.root, bamen.ashimoto)
	-- 弧の部品は右の端から並ぶので、上下を返して左の端から走らせる（左右が入れ替わる）
	local base = kijun * CFrame.new(0, katachi.takasa, 0) * CFrame.Angles(0, 0, math.pi)
	-- 左から右へ走る衝撃の帯。Nobi 秒で走り、Nokori 秒で消える
	local obi = KataKazari.koObi(
		dogu,
		base,
		katachi.hankei * NAGI_HANKEI,
		0,
		katachi.hiraki,
		NAGI_HABA0,
		NAGI_HABA1,
		KataKazari.E.OMOI,
		NAGI_IRO,
		0.6
	)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			KataKazari.obiWoMiseru(obi, math.clamp(t / def.Nobi, 0, 1), dogu.toumeiOf(NAGI_TOUMEI, kosa or 0))
		end,
		kesu = function()
			obi.dai:Destroy()
		end,
	})
	local owari = kijun * CFrame.Angles(0, -katachi.hiraki / 2, 0) * Vector3.new(0, 1, -katachi.hankei)
	dogu.chirasu(owari, dogu.KEMURI, dogu.iroOf(def.Iro2), 6, KEMURI_OKISA * 0.7, KEMURI_HAYASA)
end

-- 呪いの釘の予備動作: 胸の前で釘を打つ火花を 3 度
-- 祓え打ちの溜め。木槌の頭へ呪符が集まる（溜めの終わりへ向けて増える）
local function haraeTameru(dogu: Dogu, bamen: Bamen)
	local dai = dogu.buhin(Vector3.one * OFUDA_HANKEI * 2, Color3.new(1, 1, 1), 1)
	dai.Shape = Enum.PartType.Ball
	local jumyo = 0.5
	local fuda = ArashiDogu.tsubu(dai, {
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, OFUDA_OKISA * 0.5),
			NumberSequenceKeypoint.new(0.3, OFUDA_OKISA),
			NumberSequenceKeypoint.new(1, OFUDA_OKISA * 0.7),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0),
			NumberSequenceKeypoint.new(0.85, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(jumyo),
		Speed = NumberRange.new(OFUDA_HANKEI / jumyo),
		Rotation = NumberRange.new(-50, 50),
		RotSpeed = NumberRange.new(-260, 260),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Rate = 0,
		Enabled = true,
	}, OFUDA)
	local yobi = bamen.timeline.Startup
	local model = bamen.model
	local atama: BasePart? = nil
	bamen.jotai.koshin = function(t: number, root: BasePart)
		if not atama then
			local buki = model:FindFirstChild("Buki")
			local found = if buki then buki:FindFirstChild("Dou", true) else nil
			atama = if found and found:IsA("BasePart") then found else nil
		end
		dai.Position = if atama then atama.Position else root.Position + Vector3.new(0, 3, 0)
		fuda.Rate = if t < yobi then OFUDA_KAZU * (0.25 + 0.75 * t / yobi) else 0
	end
	table.insert(bamen.jotai.kesu, function()
		dai:Destroy()
	end)
end

local function kugiWoUtsu(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local jikoku = SeoriEnshutsu.kugiUchiOf(bamen.timeline.Startup)
	local utta = 0
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local tsugi = jikoku[utta + 1]
		if not tsugi or t < tsugi then
			return
		end
		utta += 1
		local ichi = ichiOf(kijunOf(root, ashimoto), SeoriEnshutsu.MUNE)
		dogu.chirasu(ichi, dogu.KIRAMEKI, dogu.iroOf(def.Iro), HIBANA_KAZU, HIBANA_OKISA, HIBANA_HAYASA)
	end
end

-- 釘を a から b へ Nobi 秒で飛ばし（先を向けて）、着いたら刺さったまま Nokori 秒で消す
local function kugiWoTobasu(dogu: Dogu, def: KataEgakuDogu.Def, michi: { { a: Vector3, b: Vector3 } }, color: Color3)
	local list: { { kugi: Part, a: Vector3, b: Vector3, ue: Vector3 } } = {}
	for _, item in michi do
		local kugi = dogu.buhin(Vector3.new(KUGI_FUTOSA, KUGI_FUTOSA, KUGI_NAGASA), color, 1)
		-- 真下へ落ちる釘（乱舞）は、上の向きを横にして向きを決める（真上・真下を向く lookAt は向きが定まらない）
		local muki = item.b - item.a
		local ue = if muki.Magnitude > 0.01 and math.abs(muki.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		table.insert(list, { kugi = kugi, a = item.a, b = item.b, ue = ue })
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local a = math.clamp(t / def.Nobi, 0, 1)
			for _, item in list do
				local ichi = item.a:Lerp(item.b, a)
				local muki = item.b - item.a
				item.kugi.CFrame = if muki.Magnitude > 0.01
					then CFrame.lookAt(ichi, ichi + muki, item.ue)
					else CFrame.new(ichi)
				item.kugi.Transparency = dogu.toumeiOf(KUGI_TOUMEI, kosa or 0)
					+ math.max(TEMAE_TOUMEI - KUGI_TOUMEI, 0) * dogu.temaeOf(ichi, TEMAE_HABA)
			end
		end,
		kesu = function()
			for _, item in list do
				item.kugi:Destroy()
			end
		end,
	})
end

-- 呪いの釘の当たり: 釘が胸の前から輪の内へ飛ぶ
local function kugi(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local kijun = kijunOf(bamen.root, bamen.ashimoto)
	local moto = ichiOf(kijun, SeoriEnshutsu.MUNE)
	local michi: { { a: Vector3, b: Vector3 } } = {}
	for _, ten in SeoriEnshutsu.kugiTobuOf(bamen.kata, def.Kazu) do
		table.insert(michi, { a = moto, b = ichiOf(kijun, ten) })
	end
	kugiWoTobasu(dogu, def, michi, dogu.iroOf(def.Iro))
end

-- メッシュの釘が届いていない時の代わりの釘（鉄の棒）
local function kariKugi(dogu: Dogu): BasePart
	local part = dogu.buhin(Vector3.one, Color3.fromRGB(70, 62, 60), 1)
	part.Material = Enum.Material.Metal
	return part
end

-- 乱舞の始め: 大釘を予備動作の間に作っておき、溜めの終わりから頭上に並べ、当たりに合わせて打ち込む
local function ranbuHajime(dogu: Dogu, bamen: Bamen)
	local jikoku: { number } = {}
	for index, hit in ActionState.hits(bamen.timeline) do
		jikoku[index] = hit.at
	end
	local yotei = SeoriEnshutsu.ranbuOf(bamen.kata, jikoku)
	local moto = Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local list: { { def: SeoriEnshutsu.Uchikugi, part: BasePart, ten: Vector3, muki: CFrame, utta: number, toumei: number } } =
		{}
	-- 土煙と火花の元。打ち込んだ釘の所へ順に動かして出す
	local moKemuri: { { dai: Part, kemuri: ParticleEmitter, hibana: ParticleEmitter } } = {}
	local shigoto: { () -> () } = {}
	for _ = 1, SeoriEnshutsu.RANBU_KEMURI do
		table.insert(shigoto, function()
			local dai = dogu.buhin(Vector3.new(0.4, 0.4, 0.4), Color3.new(1, 1, 1), 1)
			table.insert(moKemuri, {
				dai = dai,
				kemuri = ArashiDogu.tsubu(dai, {
					Texture = dogu.KEMURI,
					Color = ColorSequence.new(Color3.fromRGB(196, 176, 150)),
					Size = NumberSequence.new(2, 5),
					Transparency = NumberSequence.new(0.25, 1),
					Lifetime = NumberRange.new(0.3, 0.55),
					Speed = NumberRange.new(5, 11),
					SpreadAngle = Vector2.new(80, 80),
					Rotation = NumberRange.new(0, 360),
					EmissionDirection = Enum.NormalId.Top,
				}),
				hibana = ArashiDogu.tsubu(dai, {
					Texture = dogu.KIRAMEKI,
					Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 120, 40)),
					LightEmission = 1,
					Size = NumberSequence.new(0.9, 0),
					Lifetime = NumberRange.new(0.2, 0.4),
					Speed = NumberRange.new(14, 26),
					SpreadAngle = Vector2.new(70, 70),
					Acceleration = Vector3.new(0, -50, 0),
					EmissionDirection = Enum.NormalId.Top,
				}),
			})
		end)
	end
	for _, def in yotei do
		table.insert(shigoto, function()
			local x, z = moto.X + def.x, moto.Z + def.z
			local part = dogu.utsusu(KataMesh.KUGI) or kariKugi(dogu)
			-- メッシュは Y の長さを釘の長さに合わせる（縦横の比は変えない）。代わりの棒は細長くする
			part.Size = if part:IsA("MeshPart")
				then part.Size * (def.nagasa / part.Size.Y)
				else Vector3.new(def.nagasa * 0.13, def.nagasa, def.nagasa * 0.13)
			table.insert(list, {
				def = def,
				part = part,
				ten = Vector3.new(x, jimenOf(x, z), z),
				muki = CFrame.Angles(def.katamukiX, 0, def.katamukiZ) * CFrame.Angles(0, def.mawari, 0),
				utta = 0,
				toumei = 1,
			})
		end)
	end
	-- 頭上に並べ始める時刻までに作り終える
	local kumu = ArashiDogu.kumu(shigoto, math.max(jikoku[1] - SeoriEnshutsu.RANBU_NARABU, 0.1))
	local ban = 0
	-- 土煙と火花を出す。tsuyosa は粒の数の倍率
	local function tatsu(ichi: Vector3, tsuyosa: number)
		if #moKemuri == 0 then
			return
		end
		ban = ban % #moKemuri + 1
		local item = moKemuri[ban]
		local herasu = ArashiDogu.herasu(dogu, ichi, 3)
		item.dai.CFrame = CFrame.new(ichi + Vector3.new(0, 0.3, 0))
		item.kemuri:Emit(math.ceil(6 * tsuyosa * herasu))
		item.hibana:Emit(math.ceil(5 * tsuyosa))
	end
	bamen.jotai.koshin = function(t: number, root: BasePart)
		kumu(t)
		-- 将の立ち位置が溜めの間にずれたら、判定の円と一緒に並びもずらす（打ち込み始めたら動かさない）
		if t < jikoku[1] - SeoriEnshutsu.RANBU_NARABU then
			local zure = Vector3.new(root.Position.X - moto.X, 0, root.Position.Z - moto.Z)
			if zure.Magnitude > 0.2 then
				moto += zure
				for _, item in list do
					item.ten += zure
				end
			end
		end
		-- 1 フレームに土煙を出すのは台の数まで
		local nokori = #moKemuri
		for _, item in list do
			local jotai = SeoriEnshutsu.uchikugiOf(item.def, jikoku, t)
			if not jotai then
				if item.toumei < 1 then
					item.toumei = 1
					item.part.Transparency = 1
				end
				continue
			end
			local def = item.def
			-- 刺さって止まっている釘は動かさない
			if jotai.ugoku or item.toumei >= 1 then
				item.part.CFrame = CFrame.new(item.ten) * item.muki * CFrame.new(0, def.nagasa / 2 + jotai.saki, 0)
			end
			local temae = dogu.temaeOf(item.ten, def.nagasa * 0.17 + 1.2)
			local toumei = math.max(jotai.toumei, temae * KUGI_TEMAE)
			if math.abs(toumei - item.toumei) > 0.04 or toumei == 0 and item.toumei ~= 0 then
				item.toumei = toumei
				item.part.Transparency = toumei
			end
			if jotai.utta > item.utta then
				-- 打ち込んだ瞬間。2 度目からの叩き込みは、頭に火花だけ
				local hajimete = item.utta == 0
				item.utta = jotai.utta
				if nokori > 0 and t - jotai.uttaAt < 0.2 and (hajimete or def.ban % 4 == jotai.utta % 4) then
					nokori -= 1
					tatsu(item.ten, if hajimete then def.nagasa / 6 else 0.6)
				end
			end
		end
	end
	table.insert(bamen.jotai.kesu, function()
		local kesuList: { Instance } = {}
		for _, item in list do
			table.insert(kesuList, item.part)
		end
		for _, item in moKemuri do
			table.insert(kesuList, item.dai)
		end
		ArashiDogu.katazukeru(dogu, kesuList)
	end)
end

-- 乱舞の当たり: 地面を打つ衝撃の輪。締めは判定の半径まで太い輪と大きな土煙
local function ranbu(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	local def = bamen.def
	local chushin = Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z)
	local shime = ban >= kazu
	if shime or ban % 2 == 1 then
		dogu.hirogaruWa(
			def,
			CFrame.new(chushin + Vector3.new(0, 0.25, 0)),
			bamen.hankei,
			dogu.iroOf(def.Iro),
			if shime then WA_FUTOSA * 2 else WA_FUTOSA,
			WA_TOUMEI
		)
	end
	if shime then
		dogu.chirasu(
			chushin + Vector3.new(0, 0.6, 0),
			dogu.KEMURI,
			dogu.iroOf(def.Iro2),
			def.Kazu * 3,
			KEMURI_OKISA * 2,
			KEMURI_HAYASA * 3
		)
		dogu.shime(def, bamen.root.Position, bamen.hankei)
	end
end

local function furiorosuDake(dogu: Dogu, bamen: Bamen)
	furiorosu(dogu, bamen)
end

return {
	SeoriUchi = { atari = furiorosuDake },
	SeoriKuiuchi = { atari = furiorosuDake },
	SeoriHarae = { hajime = haraeTameru, atari = furiorosuDake },
	SeoriNagi = {
		atari = function(dogu: Dogu, bamen: Bamen)
			nagi(dogu, bamen)
		end,
	},
	SeoriKugi = {
		hajime = kugiWoUtsu,
		atari = function(dogu: Dogu, bamen: Bamen)
			kugi(dogu, bamen)
		end,
	},
	SeoriRanbu = { hajime = ranbuHajime, atari = ranbu },
} :: { [string]: KataEgakuDogu.Egakite }
