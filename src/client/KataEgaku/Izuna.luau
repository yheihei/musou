--!strict
-- イズナ（甲賀・武器なし・飯綱の法。#298）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す
-- （形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController）。
--
-- 飯綱の法 = 管狐（竹筒に入る細長い小さな狐の使い魔）と狐火を使う術。見た目は「白く細長い管狐」と「青白い狐火」の 2 つだけで
-- 組み、冷たい青白〜水色の光にそろえる（妹の宇迦の橙・朱・金の九尾と火柱、於兎の白い兎と紙、おえんの糸の網、コンガの墨と土と
-- 色と形で分ける）。素材は部品（Neon）と、エンジンの組み込みの粒の絵と、通常・チャージの飾りの絵（KataKazari。#557。前は
-- Neon の部品を並べた白い輪と光の玉で、仮の部品に見えた）。乱舞（IzunaKudagitsune）は前のまま
--
-- - IzunaKami（通常 1・前の箱）: 当たりの時、袖の高さから管狐 1 匹が身をくねらせて箱の先まで伸び、先で噛む（牙の跡の絵の帯と
--   細かい閃光）
-- - IzunaNihiki（通常 2・前の扇）: 当たりの時、管狐 2 匹が体の前から左右へ弧を描いて扇の端まで走り、着いた所に細かい閃光
-- - IzunaKitsunebi（通常 3・直線）: 溜めの間、右の掌の上に狐火が灯って大きくなる。投げる時、手元に波紋（揺れる三重の輪の絵）が
--   青白、遅れて青の順に広がる。飛ぶ玉そのものは判定の見た目（Mitame の Kitsunebi。NageShurikenController）が描く
-- - IzunaMadoibi（チャージ・自分の周りの円）: 溜めの間、かすれた尾を引く狐火が体の周りをだんだん速く外へ巡り、溜めの終わりに
--   頭上へ集まって渦を巻く。当たりで全周へ尾を引いて弾け、地面にかすれた筆の輪と波紋が判定の半径まで広がり、狐火ごとに縁の内で
--   細かい閃光が爆ぜる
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
local KataKazari = require(script.Parent.Parent.KataKazari)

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
-- 惑い火の巡り始めの高さ（足もとから）。頭上へ集まり始める時刻と集まりきる時刻（予備動作に対する割合。両腕を天へ掲げる所）、
-- 集まった時の頭上の高さと輪の半径
local MADOI_SHITA = 3.6
local MADOI_ATSUMARU_KARA = 0.7
local MADOI_ATSUMARU_MADE = 0.89
local MADOI_ZUJO = 7
local MADOI_ZUJO_HANKEI = 1.2
-- 惑い火の芯と外の玉の大きさ、外の玉の透明度
local MADOI_SHIN = 0.9
local MADOI_SOTO_OKISA = 1.4
local MADOI_SOTO_TOUMEI = 0.7
-- 惑い火の尾（かすれた筆の跡の残光）。幅・残る秒・光の足し込み・根元の透明度
local O_HABA = 0.9
local O_BYO = 0.18
local O_HIKARI = 0.6
local O_TOUMEI = 0.1
-- 惑い火の当たりの、地面に広がる筆の輪（かすれた筋の弧 WA_KO 本で円にする）。帯の幅・光の足し込み・いちばん濃いときの透明度・
-- 地面からの高さ
local WA_KO = 4
local WA_HABA = 1.6
local WA_HIKARI = 0.6
local WA_TOUMEI = 0.1
local WA_UKI = 0.22
-- 地面に寝かせた波紋（揺れる三重の輪の絵の板）。絵の外の輪の直径（絵の 1 辺に対する割合）、絵のピクセル、板の厚み、明るさ、
-- いちばん濃いときの透明度、筆の輪に対する大きさ、出すまでの秒
local HAMON_FUCHI = 0.88
local HAMON_PX = 512
local HAMON_ATSUSA = 0.05
local HAMON_AKARUSA = 2
local HAMON_TOUMEI = 0.1
local HAMON_UCHI = 0.72
local HAMON_OKURE = 0.06
-- 惑い火が縁の内で爆ぜる細かい閃光の秒と、1 フレームに爆ぜさせる数
local HAZE_BYO = 0.22
local HAZE_KOMA = 3
-- 狐火を投げる時の手元の波紋。輪の半径に対する絵の大きさ、2 つ目（青）の大きさと出すまでの秒
local HASSHA_BAI = 2 / HAMON_FUCHI
local HASSHA_NIBAN = 0.7
local HASSHA_OKURE = 0.07
-- 管狐が噛む牙の跡（爪痕の絵の帯）の幅と高さ、閉じる秒、光の足し込み。管狐が着いた所の細かい閃光の大きさと秒
local KIBA_HABA = 1.5
local KIBA_TAKASA = 1.8
local KIBA_BYO = 0.07
local KIBA_HIKARI = 0.6
local CHAKU_SENKO = 2.2
local CHAKU_BYO = 0.16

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

-- 惑い火の、型を出し始めてから t 秒の位置（体の真ん中からの半径・足もとからの高さ・上下の揺れの割合）。体の周りを外へ広がりながら
-- 昇り、溜めの終わりに頭上へ集まり、当たり（予備動作 yobi 秒）から nobi 秒で判定の半径 hankei の縁の内へ弾ける
local function madoiMichiOf(yobi: number, nobi: number, hankei: number, t: number): (number, number, number)
	local a = if yobi > 0 then math.clamp(t / yobi, 0, 1) else 1
	local hiraku = math.clamp(a / MADOI_ATSUMARU_KARA, 0, 1)
	local yoru = math.clamp((a - MADOI_ATSUMARU_KARA) / (MADOI_ATSUMARU_MADE - MADOI_ATSUMARU_KARA), 0, 1)
	local atsumaru = yoru * yoru * (3 - 2 * yoru)
	local tobu = 1 - (1 - math.clamp((t - yobi) / math.max(nobi, 0.01), 0, 1)) ^ 2
	local r = hankei * (MADOI_UCHI + (MADOI_SOTO - MADOI_UCHI) * hiraku * hiraku)
	r += (MADOI_ZUJO_HANKEI - r) * atsumaru
	r += (hankei * MADOI_SAKI - r) * tobu
	local takasa = MADOI_SHITA + (MADOI_TAKASA - MADOI_SHITA) * hiraku
	takasa += (MADOI_ZUJO - takasa) * atsumaru
	takasa += (MADOI_TAKASA - takasa) * tobu
	return r, takasa, (1 - atsumaru) * (1 - tobu)
end

-- 惑い火の芯 part に、かすれた筆の跡の尾を付ける（まだ止めてある。部品を置いてから Enabled を立てる）
local function oWoTsukeru(part: Part, iro: Color3, iro2: Color3): Trail
	local shita = Instance.new("Attachment")
	shita.Position = Vector3.new(0, -O_HABA / 2, 0)
	shita.Parent = part
	local ue = Instance.new("Attachment")
	ue.Position = Vector3.new(0, O_HABA / 2, 0)
	ue.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0 = shita
	trail.Attachment1 = ue
	trail.Enabled = false
	trail.FaceCamera = true
	trail.Texture = KataKazari.E.KASURE
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.TextureLength = 1
	trail.LightEmission = O_HIKARI
	trail.LightInfluence = 0
	trail.Lifetime = O_BYO
	trail.MinLength = 0.05
	trail.Color = ColorSequence.new(iro, iro2)
	trail.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, O_TOUMEI), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.3) })
	trail.Parent = part
	return trail
end

-- 地面に広がる筆の輪（かすれた筋の弧 WA_KO 本で円にする。前は Neon の部品を並べた白い輪）。中心 chushin から、Nobi 秒で
-- 半径 hankei（帯の外の縁）まで広がり、Nokori 秒で消える
local function fudeNoWa(dogu: Dogu, def: KataEgakuDogu.Def, chushin: Vector3, hankei: number, color: Color3)
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.CFrame = CFrame.new(chushin)
	local ko: { { moto: Attachment, saki: Attachment, beam: Beam } } = {}
	for index = 1, WA_KO do
		local moto = Instance.new("Attachment")
		moto.Parent = dai
		local saki = Instance.new("Attachment")
		saki.Parent = dai
		local beam = Instance.new("Beam")
		beam.Attachment0 = moto
		beam.Attachment1 = saki
		beam.FaceCamera = false
		beam.Segments = 8
		beam.Width0 = WA_HABA
		beam.Width1 = WA_HABA
		beam.Texture = KataKazari.E.KASURE
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = WA_HIKARI
		beam.LightInfluence = 0
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = dai
		ko[index] = { moto = moto, saki = saki, beam = beam }
	end
	local hiraki = math.pi * 2 / WA_KO
	-- 円弧に近い曲線になる、端から制御点までの長さ（半径 1 のとき）
	local magari = 4 / 3 * math.tan(hiraki / 4)
	local soto = math.max(hankei - WA_HABA / 2, 0.5)
	local maeToumei = 1
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			local toumei = dogu.toumeiOf(WA_TOUMEI, kosa)
			local kawatta = math.abs(toumei - maeToumei) > 0.01
			if kawatta then
				maeToumei = toumei
			end
			-- 広がりきった後は、濃さだけを書く
			local ugoku = t <= def.Nobi + 0.05
			local r = soto * hirogari
			for index, item in ko do
				if ugoku then
					-- 円の上の点で、X 軸を進む向き（接線）、Y 軸を上にする（KataKazari.koObi と同じ）
					local kara = CFrame.Angles(0, (index - 1) * hiraki, 0) * CFrame.new(0, 0, -r)
					local made = CFrame.Angles(0, index * hiraki, 0) * CFrame.new(0, 0, -r)
					item.moto.CFrame = kara * CFrame.Angles(0, math.pi, 0)
					item.saki.CFrame = made * CFrame.Angles(0, math.pi, 0)
					item.beam.CurveSize0 = magari * r
					item.beam.CurveSize1 = magari * r
				end
				if kawatta then
					item.beam.Transparency = NumberSequence.new(toumei)
				end
			end
		end,
		kesu = function()
			dai:Destroy()
		end,
	})
end

-- 地面に寝かせた波紋（揺れる三重の輪の絵を、平らな板の上の面に貼る）。okure 秒後から、中心 chushin で、絵の外の輪が半径
-- hankei0 から hankei1 まで nobi 秒で広がり、nokori 秒で消える
local function jimenHamon(
	dogu: Dogu,
	chushin: Vector3,
	color: Color3,
	hankei0: number,
	hankei1: number,
	nobi: number,
	nokori: number,
	okure: number
)
	local okisa0 = hankei0 * 2 / HAMON_FUCHI
	local okisa1 = hankei1 * 2 / HAMON_FUCHI
	local ita = dogu.buhin(Vector3.new(okisa0, HAMON_ATSUSA, okisa0), color, 1)
	ita.Position = chushin
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(HAMON_PX, HAMON_PX)
	gui.LightInfluence = 0
	gui.Brightness = HAMON_AKARUSA
	gui.Parent = ita
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = KataKazari.E.HAMON
	label.ImageColor3 = color
	label.ImageTransparency = 1
	label.Parent = gui
	local byo = math.max(nobi, 0.01)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = okure + nobi + nokori,
		koshin = function(t: number)
			local u = t - okure
			if u < 0 then
				return
			end
			-- 広がりきった後は、濃さだけを書く
			if u <= byo + 0.05 then
				local a = math.clamp(u / byo, 0, 1)
				local okisa = okisa0 + (okisa1 - okisa0) * (1 - (1 - a) ^ 2)
				ita.Size = Vector3.new(okisa, HAMON_ATSUSA, okisa)
			end
			label.ImageTransparency =
				dogu.toumeiOf(HAMON_TOUMEI, 1 - math.clamp((u - byo) / math.max(nokori, 0.01), 0, 1))
		end,
		kesu = function()
			ita:Destroy()
		end,
	})
end

-- 狐火を投げる時の手元の波紋（揺れる三重の輪の絵の札。前は Neon の部品を並べた白い輪）。青白の後に青が遅れて広がる
local function hasshaHamon(dogu: Dogu, def: KataEgakuDogu.Def, ichi: Vector3, hankei: number)
	local byo = KataEnshutsu.nagasaOf(def)
	local okisa = hankei * HASSHA_BAI
	KataKazari.hirogaru(dogu, ichi, dogu.iroOf(def.Iro), okisa * 0.3, okisa, byo, 0, KataKazari.E.HAMON, 0)
	KataKazari.hirogaru(
		dogu,
		ichi,
		dogu.iroOf(def.Iro2),
		okisa * 0.2,
		okisa * HASSHA_NIBAN,
		byo,
		0,
		KataKazari.E.HAMON,
		HASSHA_OKURE
	)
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
		-- 噛む牙の跡（爪痕の絵の帯が、先で上から下へ閉じる。前は Neon の白い棒 2 本）。帯は噛む時に作る（当たりのコマに重ねない）
		local sakiIchi = michi(todoku) + muki * 0.6
		local kiba: KataKazari.Obi? = nil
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
				local obi = kiba
				if not obi then
					-- 真上から真下へ張ると帯の向きが定まらないので、下の端を少し前へずらす
					local made = KataKazari.obi(
						dogu,
						sakiIchi + Vector3.new(0, KIBA_TAKASA / 2, 0),
						sakiIchi - Vector3.new(0, KIBA_TAKASA / 2, 0) + muki * 0.1,
						KIBA_HABA,
						KIBA_HABA * 0.7,
						KataKazari.E.TSUME,
						shiro:Lerp(ao, 0.4),
						KIBA_HIKARI
					)
					kiba = made
					obi = made
					dogu.chirasu(sakiIchi, dogu.KIRAMEKI, ao, 10, 0.7, 7)
					KataKazari.senko(dogu, sakiIchi, ao, CHAKU_SENKO, CHAKU_BYO, 0, KataKazari.E.SHOGEKI_HOSO)
				end
				local tojiru = math.clamp((t - def.Nobi) / KIBA_BYO, 0, 1)
				KataKazari.obiWoMiseru(obi, tojiru, dogu.toumeiOf(0.05, kosa))
			end,
			kesu = function()
				dogu.kesuAll(kitsune.subete)
				if kiba then
					kiba.dai:Destroy()
				end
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
		local hiki = math.max(math.floor(def.Kazu), 1)
		local items: { { kitsune: Kitsune, michi: (s: number) -> Vector3 } } = {}
		-- index 匹目の管狐を作る。当たりのコマには 1 匹だけ作り、2 匹目からは次のコマから 1 匹ずつ（1 匹が部品 10 個ほど）
		local function tsukuru(index: number)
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
		tsukuru(1)
		local chitta = false
		-- この見た目を動かした回数（1 回目は、当たりと同じコマのことがある）
		local yobareta = 0
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				yobareta += 1
				if yobareta >= 2 and #items < hiki then
					tsukuru(#items + 1)
				end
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
						local chaku = item.michi(todoku)
						dogu.chirasu(chaku, dogu.KIRAMEKI, ao, 8, 0.7, 6)
						KataKazari.senko(dogu, chaku, ao, CHAKU_SENKO, CHAKU_BYO, 0, KataKazari.E.SHOGEKI_HOSO)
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
		hasshaHamon(dogu, def, ichi + muki * 0.6, hasshaHankeiOf(habaOf(bamen)))
		dogu.chirasu(ichi, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), 12, 0.8, 9)
	end,
}

-- チャージ・飯綱・惑い火。溜めの間、かすれた尾を引く狐火（Kazu 個）が体の周りをだんだん速く外へ巡り、溜めの終わりに頭上へ
-- 集まって渦を巻く。当たりで全周へ弾けて、縁の内で爆ぜる
hyo.IzunaMadoibi = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local hankei = bamen.hankei
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local kazu = math.max(math.floor(def.Kazu), 1)
		local yobi = bamen.timeline.Startup
		local hi: { { shin: Part, soto: Part, akari: PointLight, o: Trail } } = {}
		local subete: { Part } = {}
		-- 尾が原点から引かれないよう、巡り始めの所へ置いてから尾を付ける
		local here0 = bamen.root.Position
		local r0, takasa0 = madoiMichiOf(yobi, def.Nobi, hankei, 0)
		for index = 1, kazu do
			local k = (index - 1) * math.pi * 2 / kazu
			local ichi = Vector3.new(here0.X + math.cos(k) * r0, bamen.ashimoto + takasa0, here0.Z + math.sin(k) * r0)
			local shin = dogu.buhin(Vector3.new(MADOI_SHIN, MADOI_SHIN, MADOI_SHIN), iro, 1)
			shin.Shape = Enum.PartType.Ball
			shin.Position = ichi
			local soto = dogu.buhin(Vector3.new(MADOI_SOTO_OKISA, MADOI_SOTO_OKISA, MADOI_SOTO_OKISA), iro2, 1)
			soto.Shape = Enum.PartType.Ball
			soto.Position = ichi
			local akari = Instance.new("PointLight")
			akari.Color = iro2
			akari.Range = 8
			akari.Brightness = 0
			akari.Parent = shin
			table.insert(subete, shin)
			table.insert(subete, soto)
			hi[index] = { shin = shin, soto = soto, akari = akari, o = oWoTsukeru(shin, iro, iro2) }
		end
		-- 変わった時だけ書く値（玉の大きさ・濃さ）と、尾の出し止め（0 は灯る前、1 は出ている、2 は縁へ届いて止めた）
		local maeOkisa, maeKosa = -1, -1
		local oJotai = 0
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			local ato = math.max(t - yobi, 0)
			-- 始めに灯り、弾けて縁の内へ届いた後に消える
			local deru = math.clamp((t - 0.1) / 0.25, 0, 1)
			local kosa = deru * (1 - math.clamp((ato - def.Nobi) / def.Nokori, 0, 1))
			local tobu = math.clamp(ato / math.max(def.Nobi, 0.01), 0, 1)
			local r, takasa, yure = madoiMichiOf(yobi, def.Nobi, hankei, t)
			local kakudo = madoiKakudoOf(yobi, t)
			local okisa = (0.5 + 0.5 * deru) * (1 + 0.4 * tobu)
			local okisaKawatta = math.abs(okisa - maeOkisa) > 0.01
			if okisaKawatta then
				maeOkisa = okisa
			end
			local kosaKawatta = math.abs(kosa - maeKosa) > 0.01 or (kosa <= 0 and maeKosa > 0)
			if kosaKawatta then
				maeKosa = kosa
			end
			-- 尾は灯ってから出し、縁の内へ届いたら止める（残りは O_BYO 秒で消える）
			local oKaeru: boolean? = nil
			if oJotai == 0 and deru > 0 then
				oJotai = 1
				oKaeru = true
			elseif oJotai == 1 and ato >= def.Nobi then
				oJotai = 2
				oKaeru = false
			end
			for index, item in hi do
				local k = kakudo + (index - 1) * math.pi * 2 / kazu
				local ichi = Vector3.new(
					here.X + math.cos(k) * r,
					ashimoto + takasa + math.sin(t * 5 + index * 1.7) * 0.45 * yure,
					here.Z + math.sin(k) * r
				)
				item.shin.Position = ichi
				item.soto.Position = ichi
				if okisaKawatta then
					item.shin.Size = Vector3.new(MADOI_SHIN, MADOI_SHIN, MADOI_SHIN) * okisa
					item.soto.Size = Vector3.new(MADOI_SOTO_OKISA, MADOI_SOTO_OKISA, MADOI_SOTO_OKISA) * okisa
				end
				if kosaKawatta then
					item.shin.Transparency = dogu.toumeiOf(0, kosa)
					item.soto.Transparency = dogu.toumeiOf(MADOI_SOTO_TOUMEI, kosa)
					item.akari.Brightness = 1.2 * kosa
				end
				if oKaeru ~= nil then
					item.o.Enabled = oKaeru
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
		-- 地面に、かすれた筆の輪が判定の半径まで広がり、その内を波紋が遅れて追う
		local jimen = Vector3.new(here.X, ashimoto + WA_UKI, here.Z)
		fudeNoWa(dogu, def, jimen, hankei, iro)
		jimenHamon(dogu, jimen, iro2, hankei * 0.2, hankei * HAMON_UCHI, def.Nobi, def.Nokori, HAMON_OKURE)
		-- 狐火が届いた所（縁の内）で爆ぜる細かい閃光。閃光の端が判定の半径を越えない大きさ。1 フレームに HAZE_KOMA 個ずつ
		local yobi = bamen.timeline.Startup
		local kazu = math.max(math.floor(def.Kazu), 1)
		local kakudo = madoiKakudoOf(yobi, yobi + def.Nobi)
		local okisa = hankei * (1 - MADOI_SAKI) * 2 * 0.95
		local hazeta = 0
		dogu.tasu({
			hajime = os.clock(),
			nagasa = def.Nobi + def.Nokori,
			koshin = function(t: number)
				if t < def.Nobi * 0.8 then
					return
				end
				for _ = 1, HAZE_KOMA do
					if hazeta >= kazu then
						return
					end
					local k = kakudo + hazeta * math.pi * 2 / kazu
					hazeta += 1
					local ichi = Vector3.new(
						here.X + math.cos(k) * hankei * MADOI_SAKI,
						ashimoto + MADOI_TAKASA,
						here.Z + math.sin(k) * hankei * MADOI_SAKI
					)
					dogu.chirasu(ichi, dogu.KIRAMEKI, iro, 7, 0.8, 8)
					KataKazari.senko(dogu, ichi, iro2, okisa, HAZE_BYO, 0, KataKazari.E.SHOGEKI_HOSO)
				end
			end,
			kesu = function() end,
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
