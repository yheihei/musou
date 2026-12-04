--!strict
-- イズナ（甲賀・武器なし・飯綱の法。#298）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す
-- （形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController）。
--
-- 飯綱の法 = 管狐（竹筒に入る細長い小さな狐の使い魔）と狐火を使う術。見た目は「白く細長い管狐」と「青白い狐火」の 2 つだけで
-- 組み、冷たい青白〜水色の光にそろえる（妹の宇迦の橙・朱・金の九尾と火柱、於兎の白い兎と紙、おえんの糸の網、コンガの墨と土と
-- 色と形で分ける）。素材は部品（Neon）と、エンジンの組み込みの粒の絵だけ。
--
-- - IzunaKami（通常 1・前の箱）: 当たりの時、袖の高さから管狐 1 匹が身をくねらせて箱の先まで伸び、先で噛む（上下の牙の線が閉じる）
-- - IzunaNihiki（通常 2・前の扇）: 当たりの時、管狐 2 匹が体の前から左右へ弧を描いて扇の端まで走る
-- - IzunaKitsunebi（通常 3・直線）: 溜めの間、右の掌の上に狐火が灯って大きくなる。投げる時、手元に発射の輪。飛ぶ玉そのものは
--   判定の見た目（Mitame の Kitsunebi。NageShurikenController）が描く
-- - IzunaMadoibi（チャージ・自分の周りの円）: 溜めの間、尾を引く狐火が体の周りをだんだん速く外へ巡る。当たりで外へ弾け、
--   円の縁の内で爆ぜる（広がる輪と、狐火ごとの光の玉と粒）
-- - IzunaKudagitsune（乱舞・直線）: 溜めの間、管狐が頭上を輪になって回る（尾を追う）。判定（発射）のたびに 1 匹が頭上から手元へ
--   身を伸ばして飛び込み、狐火の玉に変わる閃きと発射の輪を出す。頭上の管狐は 1 匹ずつ減る。締めは大きな閃きとカメラの揺れ
--
-- 直線の型は、飛ぶ玉が判定の直線を進み、壁で止まる（Saegirareru）。ここは壁を知らないので、手元の見た目だけを描く。
-- 判定の時刻は発射の時刻で、着弾はその後（距離 ÷ 速さ）。続く見た目は型を出し始めてからの秒 t だけで決める（遅れて見え始めても
-- 同じ姿になる。頭上の管狐の残りも、判定の時刻と t を比べて決める）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 管狐の胴の節の数と、基準の太さ（この太さのときの頭・鼻先・耳の大きさ）
local DOU_KAZU = 6
local FUTOSA = 0.5
local ATAMA = Vector3.new(0.62, 0.52, 0.74)
local HANA = Vector3.new(0.3, 0.26, 0.46)
local MIMI = Vector3.new(0.16, 0.42, 0.18)
-- 管狐と狐火の飛ぶ高さ（足もとから。周りを囲む下忍の頭より上）
local KAMI_TAKASA = 4.4
local NIHIKI_TAKASA = 4.3
-- 管狐が飛び出す袖の高さ（足もとから）
local SODE_TAKASA = 3.5
local MADOI_TAKASA = 4.3
-- 手元の見た目の高さの下限（足もとから）
local TE_SHITA = 3.6
-- 乱舞の管狐が回る頭上の高さと輪の半径
local ZUJO = 5.8
local ZUJO_HANKEI = 2
-- 乱舞の管狐が回る速さ（ラジアン/秒。溜めの始めと終わり）
local ZUJO_HAJIME = math.rad(200)
local ZUJO_OWARI = math.rad(500)
-- 惑い火の巡る速さ（ラジアン/秒。溜めの始め・終わり・弾けた後）と、巡る半径（判定の半径に対する割合。始め・終わり・弾けた先）
local MADOI_HAJIME = math.rad(140)
local MADOI_OWARI = math.rad(540)
local MADOI_ATO = math.rad(120)
local MADOI_UCHI = 0.2
local MADOI_SOTO = 0.62
local MADOI_SAKI = 0.86
-- 乱舞の管狐が頭上から手元へ飛び込む秒
local TOBIKOMI = 0.14

type Kitsune = { atama: Part, hana: Part, mimi: { Part }, dou: { Part }, o: Part, subete: { Part } }

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 右手の関節（骨の体は骨、R15 の体は部品。無ければ nil）。狐火の玉が飛び出す所（NageShurikenController の teOf と同じ関節）
local function migiteOf(model: Model): Instance?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Bone") and descendant.Name == "RightHand" then
			return descendant
		end
	end
	local part = model:FindFirstChild("RightHand")
	return if part and part:IsA("BasePart") then part else nil
end

-- 右手の今の位置。関節が無ければ体の前
local function teIchiOf(te: Instance?, root: BasePart, ashimoto: number): Vector3
	if te and te:IsA("Bone") then
		return te.TransformedWorldCFrame.Position
	elseif te and te:IsA("BasePart") then
		return te.Position
	end
	local here = root.Position
	return Vector3.new(here.X, ashimoto + TE_SHITA, here.Z) + mukiOf(root) * 1.6
end

-- 手元の見た目を出す位置（右手の少し前。足もとから TE_SHITA より下げない）
local function hasshaOf(te: Instance?, root: BasePart, ashimoto: number): Vector3
	local ichi = teIchiOf(te, root, ashimoto)
	return Vector3.new(ichi.X, math.max(ichi.Y, ashimoto + TE_SHITA), ichi.Z) + mukiOf(root) * 0.8
end

-- 手元の発射の輪の半径（判定の直線の幅の内。輪の下の端が人混みに沈みすぎない大きさまで）
local function hasshaHankeiOf(haba: number): number
	return math.min(haba * 0.9, 1.5)
end

-- 部品 part の後ろへ残光を引く（部品を飛び始めの位置へ置いてから呼ぶ。置く前に付けると、原点からの残光が 1 本引かれる）
local function zankoWoTsukeru(part: Part, iro: Color3, iro2: Color3, haba: number, jumyo: number): Trail
	local shita = Instance.new("Attachment")
	shita.Position = Vector3.new(0, -haba / 2, 0)
	shita.Parent = part
	local ue = Instance.new("Attachment")
	ue.Position = Vector3.new(0, haba / 2, 0)
	ue.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0 = shita
	trail.Attachment1 = ue
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = jumyo
	trail.MinLength = 0.05
	trail.Color = ColorSequence.new(iro, iro2)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
	trail.Parent = part
	return trail
end

-- 管狐 1 匹の部品を作る（白い細長い胴の節・小さな頭と鼻先・青い耳 2 つ・青く細い尾の先。見えない状態で作る）
local function kitsuneWoTsukuru(dogu: Dogu, shiro: Color3, ao: Color3): Kitsune
	local subete: { Part } = {}
	local function tsukuru(size: Vector3, color: Color3): Part
		local part = dogu.buhin(size, color, 1)
		table.insert(subete, part)
		return part
	end
	local dou: { Part } = {}
	for index = 1, DOU_KAZU do
		dou[index] = tsukuru(Vector3.new(FUTOSA, FUTOSA, 0.6), shiro)
	end
	local atama = tsukuru(ATAMA, shiro)
	local hana = tsukuru(HANA, shiro)
	local mimi = { tsukuru(MIMI, ao), tsukuru(MIMI, ao) }
	local o = tsukuru(Vector3.new(0.2, 0.2, 1), ao)
	return { atama = atama, hana = hana, mimi = mimi, dou = dou, o = o, subete = subete }
end

-- 管狐を道 michi（道のり → 位置）の上に置く。頭を道のり atamaS に置き、胴を後ろへ長さ nagasa だけ伸ばす（尾はその先 3 割）。
-- futosa は首の太さ（尾へ細る）、toumei は透明度
local function kitsuneWoOku(
	kitsune: Kitsune,
	michi: (s: number) -> Vector3,
	atamaS: number,
	nagasa: number,
	futosa: number,
	toumei: number
)
	local bai = futosa / FUTOSA
	local kubi = michi(atamaS)
	local saki = michi(atamaS + 0.4)
	local atamaCf = if (saki - kubi).Magnitude > 1e-3 then CFrame.lookAt(kubi, saki) else CFrame.new(kubi)
	kitsune.atama.Size = ATAMA * bai
	kitsune.atama.CFrame = atamaCf * CFrame.new(0, 0, -0.2 * bai)
	kitsune.atama.Transparency = toumei
	kitsune.hana.Size = HANA * bai
	kitsune.hana.CFrame = atamaCf * CFrame.new(0, -0.08 * bai, -0.74 * bai)
	kitsune.hana.Transparency = toumei
	for index, part in kitsune.mimi do
		local yoko = if index == 1 then -0.2 else 0.2
		part.Size = MIMI * bai
		part.CFrame = atamaCf * CFrame.new(yoko * bai, 0.4 * bai, 0.08 * bai) * CFrame.Angles(math.rad(-18), 0, 0)
		part.Transparency = toumei
	end
	local mae = kubi
	for index, part in kitsune.dou do
		local ushiro = michi(atamaS - nagasa * index / DOU_KAZU)
		local sa = mae - ushiro
		local naka = (mae + ushiro) / 2
		local haba = futosa * (1 - 0.55 * (index - 0.5) / DOU_KAZU)
		part.Size = Vector3.new(haba, haba, math.max(sa.Magnitude * 1.15, 0.05))
		part.CFrame = if sa.Magnitude > 1e-3 then CFrame.lookAt(naka, mae) else CFrame.new(naka)
		part.Transparency = toumei
		mae = ushiro
	end
	local shippo = michi(atamaS - nagasa * 1.3)
	local sa = mae - shippo
	local naka = (mae + shippo) / 2
	kitsune.o.Size = Vector3.new(futosa * 0.3, futosa * 0.3, math.max(sa.Magnitude, 0.05))
	kitsune.o.CFrame = if sa.Magnitude > 1e-3 then CFrame.lookAt(naka, mae) else CFrame.new(naka)
	kitsune.o.Transparency = toumei
end

-- 手元の発射の輪（向き muki に垂直に立つ細い輪）。位置 ichi から前へ susumu だけ進みながら、半径 hankei まで広がって消える
local function hasshaWa(
	dogu: Dogu,
	def: KataEgakuDogu.Def,
	ichi: Vector3,
	muki: Vector3,
	hankei: number,
	susumu: number
)
	local parts = dogu.waWoTsukuru(12, dogu.iroOf(def.Iro))
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			local naka = ichi + muki * (susumu * hirogari)
			local base = CFrame.lookAt(naka, naka + muki) * CFrame.Angles(math.pi / 2, 0, 0)
			dogu.waWoOku(
				parts,
				base,
				hankei * hirogari,
				0,
				math.pi * 2,
				0.22,
				0.22,
				dogu.toumeiOf(0.05, kosa),
				false,
				1
			)
		end,
		kesu = function()
			dogu.kesuAll(parts)
		end,
	})
end

-- 判定の直線・箱の幅の半分（無ければ 2）
local function habaOf(bamen: Bamen): number
	local hit = bamen.kata.Hits[1]
	local width = if hit then hit.Shape.Width else nil
	return if width and width > 0 then width / 2 else 2
end

-- 惑い火の、型を出し始めてから t 秒の巡った角度（予備動作 yobi 秒の間にだんだん速く、弾けた後はゆっくり）
local function madoiKakudoOf(yobi: number, t: number): number
	local keika = math.clamp(t, 0, yobi)
	local a = if yobi > 0 then keika / yobi else 1
	return keika * (MADOI_HAJIME + (MADOI_OWARI - MADOI_HAJIME) * a / 2) + math.max(t - yobi, 0) * MADOI_ATO
end

local hyo: { [string]: KataEgakuDogu.Egakite } = {}

-- 通常 1・管狐噛み。袖の高さから管狐 1 匹が身をくねらせて箱の先まで伸び、先で噛む
hyo.IzunaKami = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local here = bamen.root.Position
		local muki = mukiOf(bamen.root)
		local yoko = Vector3.new(-muki.Z, 0, muki.X)
		local shiro, ao = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		-- 鼻先が箱の先を越えない所まで
		local todoku = math.max(bamen.hankei * 0.9, 2)
		local yure = math.min(habaOf(bamen) * 0.3, 0.7)
		local moto = Vector3.new(here.X, bamen.ashimoto + SODE_TAKASA, here.Z)
		-- 袖の高さから出て、人混みの頭の上まで昇り、身をくねらせて先まで伸びる
		local function michi(s: number): Vector3
			local u = math.clamp(s / todoku, 0, 1)
			local fukurami = math.sin(math.pi * u)
			local noboru = math.clamp(s / 3, 0, 1)
			local takasa = (KAMI_TAKASA - SODE_TAKASA) * noboru * noboru * (3 - 2 * noboru) + fukurami * 0.4
			return moto + muki * s + yoko * (math.sin(s * 1.1) * yure * fukurami) + Vector3.new(0, takasa, 0)
		end
		local kitsune = kitsuneWoTsukuru(dogu, shiro, ao)
		kitsuneWoOku(kitsune, michi, 1.2, 0.6, FUTOSA, 1)
		zankoWoTsukeru(kitsune.atama, shiro, ao, 0.5, 0.18)
		-- 噛む牙（上下の細い線が先で閉じる）
		local kiba =
			{ dogu.buhin(Vector3.new(1.5, 0.16, 0.16), shiro, 1), dogu.buhin(Vector3.new(1.5, 0.16, 0.16), shiro, 1) }
		local sakiIchi = michi(todoku) + muki * 0.6
		local sakiCf = CFrame.lookAt(sakiIchi, sakiIchi + muki)
		local kanda = false
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
				if not hirogari or not kosa then
					return
				end
				-- 伸び切った後は、尾が頭に追いつきながら消える
				local atamaS = math.max(todoku * hirogari, 1.2)
				local nagasa = math.min(atamaS - 0.6, 5.5) * (0.45 + 0.55 * kosa)
				kitsuneWoOku(kitsune, michi, atamaS, nagasa, FUTOSA, dogu.toumeiOf(0, kosa))
				if t < def.Nobi then
					return
				end
				if not kanda then
					kanda = true
					dogu.chirasu(sakiIchi, dogu.KIRAMEKI, ao, 10, 0.7, 7)
				end
				local tojiru = math.clamp((t - def.Nobi) / 0.07, 0, 1)
				for index, part in kiba do
					local muke = if index == 1 then 1 else -1
					part.CFrame = sakiCf * CFrame.new(0, muke * (0.12 + 0.7 * (1 - tojiru)), 0)
					part.Transparency = dogu.toumeiOf(0, kosa)
				end
			end,
			kesu = function()
				dogu.kesuAll(kitsune.subete)
				dogu.kesuAll(kiba)
			end,
		})
	end,
}

-- 通常 2・二匹走り。管狐 2 匹（Kazu）が体の前から左右へ弧を描いて扇の端まで走る
hyo.IzunaNihiki = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local here = bamen.root.Position
		local muki = mukiOf(bamen.root)
		local shiro, ao = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local hit = bamen.kata.Hits[1]
		local kaku = if hit then hit.Shape.Angle else nil
		-- 扇の開きの内側（端から 2 割内）まで
		local hiraki = math.rad((if kaku and kaku > 0 then kaku else 120) / 2) * 0.8
		local todoku = math.max(bamen.hankei * 0.9, 2)
		local moto = Vector3.new(here.X, bamen.ashimoto + SODE_TAKASA, here.Z)
		local base = CFrame.lookAt(moto, moto + muki)
		local hajimeKaku = math.rad(16)
		local items: { { kitsune: Kitsune, michi: (s: number) -> Vector3 } } = {}
		for index = 1, math.max(math.floor(def.Kazu), 1) do
			local muke = if index % 2 == 1 then 1 else -1
			-- 3 匹目からは内側の弧
			local saki = hiraki / math.ceil(index / 2)
			-- 袖の高さから前へ出て、外へ弧を描きながら身をくねらせて走る（弧の開きは扇の内に収める）
			local function michi(s: number): Vector3
				local u = math.clamp(s / todoku, 0, 1.08)
				local r = 1.2 + (todoku - 1.2) * u
				local kuneri = math.sin(s * 1.2 + index) * 0.45 * math.sin(math.pi * math.min(u, 1)) / r
				local kakudo = muke * (hajimeKaku + (saki - hajimeKaku) * u ^ 1.5) + kuneri
				local noboru = math.clamp(s / 3, 0, 1)
				local takasa = (NIHIKI_TAKASA - SODE_TAKASA) * noboru * noboru * (3 - 2 * noboru)
					+ math.sin(math.pi * math.min(u, 1)) * 0.4
				return (base * CFrame.Angles(0, kakudo, 0) * CFrame.new(0, takasa, -r)).Position
			end
			local kitsune = kitsuneWoTsukuru(dogu, shiro, ao)
			kitsuneWoOku(kitsune, michi, 1.2, 0.6, FUTOSA, 1)
			zankoWoTsukeru(kitsune.atama, shiro, ao, 0.5, 0.2)
			items[index] = { kitsune = kitsune, michi = michi }
		end
		local chitta = false
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
				if not hirogari or not kosa then
					return
				end
				local atamaS = math.max(todoku * hirogari, 1.2)
				local nagasa = math.min(atamaS - 0.6, 5) * (0.45 + 0.55 * kosa)
				for _, item in items do
					kitsuneWoOku(item.kitsune, item.michi, atamaS, nagasa, FUTOSA, dogu.toumeiOf(0, kosa))
				end
				if t >= def.Nobi and not chitta then
					chitta = true
					for _, item in items do
						dogu.chirasu(item.michi(todoku), dogu.KIRAMEKI, ao, 8, 0.7, 6)
					end
				end
			end,
			kesu = function()
				for _, item in items do
					dogu.kesuAll(item.kitsune.subete)
				end
			end,
		})
	end,
}

-- 通常 3・狐火。溜めの間、右の掌の上に狐火が灯って大きくなる。投げる時、手元に発射の輪（飛ぶ玉は Mitame の Kitsunebi）
hyo.IzunaKitsunebi = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local te = migiteOf(bamen.model)
		local shin = dogu.buhin(Vector3.new(0.7, 0.7, 0.7), dogu.iroOf(def.Iro), 1)
		shin.Shape = Enum.PartType.Ball
		local soto = dogu.buhin(Vector3.new(1.3, 1.3, 1.3), dogu.iroOf(def.Iro2), 1)
		soto.Shape = Enum.PartType.Ball
		local akari = Instance.new("PointLight")
		akari.Color = dogu.iroOf(def.Iro2)
		akari.Range = 10
		akari.Brightness = 0
		akari.Parent = shin
		local hikari = Instance.new("ParticleEmitter")
		hikari.Texture = dogu.KIRAMEKI
		hikari.Color = ColorSequence.new(dogu.iroOf(def.Iro))
		hikari.LightEmission = 1
		hikari.LightInfluence = 0
		hikari.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
		hikari.Lifetime = NumberRange.new(0.25, 0.4)
		hikari.Speed = NumberRange.new(1.5, 3)
		hikari.EmissionDirection = Enum.NormalId.Top
		hikari.SpreadAngle = Vector2.new(30, 30)
		hikari.Rate = 20
		hikari.Enabled = false
		hikari.Parent = shin
		local yobi = bamen.timeline.Startup
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			-- 掌を差し出した頃に灯り、投げる時刻に手を離れる（その先は飛ぶ玉が描かれる）
			local deru = t >= 0.12 and t < yobi
			hikari.Enabled = deru
			if not deru then
				shin.Transparency = 1
				soto.Transparency = 1
				akari.Brightness = 0
				return
			end
			local a = math.clamp((t - 0.12) / math.max(yobi * 0.5, 0.05), 0, 1)
			local okisa = 0.35 + 0.65 * a + math.sin(t * 24) * 0.05
			local ichi = teIchiOf(te, root, ashimoto) + Vector3.new(0, 0.45 + 0.25 * a, 0)
			shin.Size = Vector3.new(0.8, 0.8, 0.8) * okisa
			shin.Position = ichi
			shin.Transparency = 0
			soto.Size = Vector3.new(1.5, 1.5, 1.5) * okisa
			soto.Position = ichi
			soto.Transparency = 0.6
			akari.Brightness = 1.6 * a
		end
		table.insert(bamen.jotai.kesu, function()
			shin:Destroy()
			soto:Destroy()
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local muki = mukiOf(bamen.root)
		local ichi = hasshaOf(migiteOf(bamen.model), bamen.root, bamen.ashimoto)
		hasshaWa(dogu, def, ichi, muki, hasshaHankeiOf(habaOf(bamen)), 2)
		dogu.chirasu(ichi, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), 12, 0.8, 9)
	end,
}

-- チャージ・飯綱・惑い火。溜めの間、尾を引く狐火（Kazu 個）が体の周りをだんだん速く外へ巡る。当たりで外へ弾けて爆ぜる
hyo.IzunaMadoibi = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local hankei = bamen.hankei
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local kazu = math.max(math.floor(def.Kazu), 1)
		local hi: { { shin: Part, soto: Part, akari: PointLight, o: { Part } } } = {}
		local subete: { Part } = {}
		for index = 1, kazu do
			local shin = dogu.buhin(Vector3.new(0.9, 0.9, 0.9), iro, 1)
			shin.Shape = Enum.PartType.Ball
			local soto = dogu.buhin(Vector3.new(1.6, 1.6, 1.6), iro2, 1)
			soto.Shape = Enum.PartType.Ball
			local akari = Instance.new("PointLight")
			akari.Color = iro2
			akari.Range = 8
			akari.Brightness = 0
			akari.Parent = shin
			local o: { Part } = {}
			for j = 1, 3 do
				local part = dogu.buhin(Vector3.new(0.5, 0.5, 0.5), iro2, 1)
				part.Shape = Enum.PartType.Ball
				o[j] = part
				table.insert(subete, part)
			end
			table.insert(subete, shin)
			table.insert(subete, soto)
			hi[index] = { shin = shin, soto = soto, akari = akari, o = o }
		end
		local yobi = bamen.timeline.Startup
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			local a = if yobi > 0 then math.clamp(t / yobi, 0, 1) else 1
			local ato = math.max(t - yobi, 0)
			-- 始めに灯り、弾けて縁の内へ届いた後に消える
			local deru = math.clamp((t - 0.1) / 0.25, 0, 1)
			local kosa = deru * (1 - math.clamp((ato - def.Nobi) / def.Nokori, 0, 1))
			local tobu = 1 - (1 - math.clamp(ato / def.Nobi, 0, 1)) ^ 2
			local wariai = MADOI_UCHI + (MADOI_SOTO - MADOI_UCHI) * a * a
			local r = hankei * (wariai + (MADOI_SAKI - wariai) * tobu)
			local kakudo = madoiKakudoOf(yobi, t)
			-- 尾は巡る向きの後ろへ（速いほど長く）、弾ける時は内へ伸びる
			local oKankaku = (0.45 + 0.75 * a) * (1 - tobu) / math.max(r, 0.5)
			local okisa = (0.5 + 0.5 * deru) * (1 + 0.4 * tobu)
			for index, item in hi do
				local k = kakudo + (index - 1) * math.pi * 2 / kazu
				local takasa = ashimoto + MADOI_TAKASA + math.sin(t * 5 + index * 1.7) * 0.45
				local ichi = Vector3.new(here.X + math.cos(k) * r, takasa, here.Z + math.sin(k) * r)
				item.shin.Size = Vector3.new(0.9, 0.9, 0.9) * okisa
				item.shin.Position = ichi
				item.shin.Transparency = dogu.toumeiOf(0, kosa)
				item.soto.Size = Vector3.new(1.6, 1.6, 1.6) * okisa
				item.soto.Position = ichi
				item.soto.Transparency = dogu.toumeiOf(0.6, kosa)
				item.akari.Brightness = 1.2 * kosa
				for j, part in item.o do
					local kj = k - j * oKankaku
					local rj = r - j * 0.8 * tobu
					local size = (0.66 - 0.15 * j) * okisa
					part.Size = Vector3.new(size, size, size)
					part.Position =
						Vector3.new(here.X + math.cos(kj) * rj, takasa - j * 0.07, here.Z + math.sin(kj) * rj)
					part.Transparency = dogu.toumeiOf(0.1 + 0.18 * j, kosa)
				end
			end
		end
		table.insert(bamen.jotai.kesu, function()
			dogu.kesuAll(subete)
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local hankei = bamen.hankei
		local here = bamen.root.Position
		local ashimoto = bamen.ashimoto
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		dogu.hirogaruWa(def, CFrame.new(here.X, ashimoto + 0.22, here.Z), hankei, iro, 0.9, 0.1)
		-- 狐火が届いた所（縁の内）で爆ぜる光の玉。玉の端が判定の半径を越えない大きさ
		local yobi = bamen.timeline.Startup
		local kazu = math.max(math.floor(def.Kazu), 1)
		local kakudo = madoiKakudoOf(yobi, yobi + def.Nobi)
		local okisa = hankei * (1 - MADOI_SAKI) * 2 * 0.95
		local tama: { { part: Part, ichi: Vector3 } } = {}
		for index = 1, kazu do
			local k = kakudo + (index - 1) * math.pi * 2 / kazu
			local part = dogu.buhin(Vector3.new(0.5, 0.5, 0.5), iro2, 1)
			part.Shape = Enum.PartType.Ball
			tama[index] = {
				part = part,
				ichi = Vector3.new(
					here.X + math.cos(k) * hankei * MADOI_SAKI,
					ashimoto + MADOI_TAKASA,
					here.Z + math.sin(k) * hankei * MADOI_SAKI
				),
			}
		end
		local hazeta = false
		dogu.tasu({
			hajime = os.clock(),
			nagasa = def.Nobi + def.Nokori,
			koshin = function(t: number)
				local ato = t - def.Nobi * 0.8
				if ato < 0 then
					return
				end
				if not hazeta then
					hazeta = true
					for _, item in tama do
						dogu.chirasu(item.ichi, dogu.KIRAMEKI, iro, 7, 0.8, 8)
					end
				end
				local hirogaru = 1 - (1 - math.clamp(ato / 0.12, 0, 1)) ^ 2
				local kosa = 1 - math.clamp((ato - 0.06) / math.max(def.Nokori, 0.05), 0, 1)
				local size = math.max(okisa * hirogaru, 0.3)
				for _, item in tama do
					item.part.Size = Vector3.new(size, size, size)
					item.part.Position = item.ichi
					item.part.Transparency = dogu.toumeiOf(0.45, kosa)
				end
			end,
			kesu = function()
				for _, item in tama do
					item.part:Destroy()
				end
			end,
		})
		dogu.shime(def, here, hankei)
	end,
}

-- 乱舞・飯綱の法・管狐乱舞。溜めの間、管狐（Kazu 匹）が頭上を輪になって回る。発射のたびに 1 匹が頭上から手元へ飛び込み、
-- 狐火の玉に変わる閃きと発射の輪を出す（飛ぶ玉は Mitame の Kitsunebi）
hyo.IzunaKudagitsune = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local shiro, ao = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local kazu = math.max(math.floor(def.Kazu), 1)
		local yobi = bamen.timeline.Startup
		local times: { number } = {}
		for index, hit in ActionState.hits(bamen.timeline) do
			times[index] = hit.at
		end
		local te = migiteOf(bamen.model)
		-- 頭上の明かり（夜の戦場で、回る管狐の下の体が青白く照る）
		local akariMoto = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), ao, 1)
		local akari = Instance.new("PointLight")
		akari.Color = ao
		akari.Range = 12
		akari.Brightness = 0
		akari.Parent = akariMoto
		-- 輪の上の管狐の位置（中心 naka・半径 r・頭の角度 k0。道のり s は頭から前が正）
		local function michiOf(naka: Vector3, r: number, k0: number, zure: number): (s: number) -> Vector3
			return function(s: number): Vector3
				local k = k0 + s / r
				return naka + Vector3.new(math.cos(k) * r, math.sin(k * 2 + zure) * 0.22, math.sin(k) * r)
			end
		end
		local here0 = bamen.root.Position
		local naka0 = Vector3.new(here0.X, bamen.ashimoto + TE_SHITA, here0.Z)
		local items: { { kitsune: Kitsune, zanko: Trail } } = {}
		for index = 1, kazu do
			local kitsune = kitsuneWoTsukuru(dogu, shiro, ao)
			kitsuneWoOku(kitsune, michiOf(naka0, 0.7, (index - 1) * math.pi * 2 / kazu, index), 0, 0.6, FUTOSA, 1)
			local zanko = zankoWoTsukeru(kitsune.atama, shiro, ao, 0.45, 0.22)
			zanko.Enabled = false
			items[index] = { kitsune = kitsune, zanko = zanko }
		end
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			-- 印を結ぶ手もとから湧いて、頭上へ昇りながら輪を広げる
			local deru = math.clamp((t - 0.1) / 0.5, 0, 1)
			local agaru = 1 - (1 - deru) ^ 2
			local naka = Vector3.new(here.X, ashimoto + TE_SHITA + (ZUJO - TE_SHITA) * agaru, here.Z)
			local r = 0.7 + (ZUJO_HANKEI - 0.7) * agaru
			local keika = math.clamp(t, 0, yobi)
			local a = if yobi > 0 then keika / yobi else 1
			local kakudo = keika * (ZUJO_HAJIME + (ZUJO_OWARI - ZUJO_HAJIME) * a / 2)
				+ math.max(t - yobi, 0) * ZUJO_OWARI
			-- 発射した数だけ、頭上から減る
			local utta = 0
			for _, at in times do
				if t >= at then
					utta += 1
				end
			end
			-- 1 匹の長さは、輪の 1 匹ぶんの 7 割（前の尾を追う）
			local nagasa = math.min(math.pi * 2 * r / kazu * 0.7, 3.4)
			local nokori = 0
			for index, item in items do
				if index <= utta then
					item.zanko.Enabled = false
					local utte = t - times[index]
					if utte < TOBIKOMI then
						-- 発射した管狐は、頭上から手元まで身を伸ばし、手元へ吸い込まれて玉に変わる
						-- （始めは伸びた姿を見せ、終わりに速く吸い込まれる）
						local zujo = Vector3.new(here.X, ashimoto + ZUJO, here.Z)
						local sa = hasshaOf(te, root, ashimoto) - zujo
						local kyori = sa.Magnitude
						local oriru = if kyori > 1e-3 then sa / kyori else Vector3.new(0, -1, 0)
						local todoku = math.max(kyori - 0.6, 0.3)
						local susumi = utte / TOBIKOMI
						kitsuneWoOku(item.kitsune, function(s: number): Vector3
							return zujo + oriru * s
						end, todoku, todoku * (1 - susumi * susumi), FUTOSA * 1.1, 0)
					else
						for _, part in item.kitsune.subete do
							part.Transparency = 1
						end
					end
					continue
				end
				nokori += 1
				local michi = michiOf(naka, r, kakudo + (index - 1) * math.pi * 2 / kazu, index)
				kitsuneWoOku(item.kitsune, michi, 0, nagasa, FUTOSA * 0.92, dogu.toumeiOf(0, deru))
				item.zanko.Enabled = deru >= 1
			end
			akariMoto.Position = naka
			akari.Brightness = if nokori > 0 then 1.4 * deru else 0
		end
		table.insert(bamen.jotai.kesu, function()
			for _, item in items do
				dogu.kesuAll(item.kitsune.subete)
			end
			akariMoto:Destroy()
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		local def = bamen.def
		local root = bamen.root
		local here = root.Position
		local ashimoto = bamen.ashimoto
		local muki = mukiOf(root)
		local shiro, ao = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local saigo = ban >= kazu
		local hassha = hasshaOf(migiteOf(bamen.model), root, ashimoto)
		-- 管狐が玉に変わる閃き（頭上から手元へ飛び込む管狐は、hajime の続く見た目が描く）
		local tama = dogu.buhin(Vector3.new(0.5, 0.5, 0.5), shiro, 1)
		tama.Shape = Enum.PartType.Ball
		local akari = Instance.new("PointLight")
		akari.Color = ao
		akari.Range = if saigo then 16 else 11
		akari.Brightness = 0
		akari.Parent = tama
		local okisa = math.min(habaOf(bamen) * 2 * 0.85, if saigo then 3.4 else 2.4)
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
				if hirogari and kosa then
					local size = okisa * hirogari
					tama.Size = Vector3.new(size, size, size)
					tama.Position = hassha
					tama.Transparency = dogu.toumeiOf(0.3, kosa)
					akari.Brightness = (if saigo then 3 else 2) * kosa
				end
			end,
			kesu = function()
				tama:Destroy()
			end,
		})
		local wa = hasshaHankeiOf(habaOf(bamen))
		hasshaWa(dogu, def, hassha, muki, wa, 2)
		if saigo then
			-- 締め: ひと回り小さい輪を重ね、粒を多く散らし、直線の上にいるプレイヤーのカメラを揺らす
			hasshaWa(dogu, def, hassha + muki * 1.2, muki, wa * 0.6, 3.4)
			dogu.chirasu(hassha, dogu.KIRAMEKI, ao, 28, 1, 16)
			dogu.shime(def, here + muki * (bamen.hankei / 2), bamen.hankei / 2)
		else
			dogu.chirasu(hassha, dogu.KIRAMEKI, ao, 10, 0.7, 9)
		end
	end,
}

return hyo
