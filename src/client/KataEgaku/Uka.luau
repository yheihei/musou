--!strict
-- 宇迦（甲賀・護符・九尾の焔。NINJAMCP #015）の型の見た目の描き手（#295）。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・ダメージ・予兆の印には触らない。
--
-- 色は橙・朱・金と白い芯（姉のイズナの青白い狐火と分ける）。通常とチャージの素材は、呪符の絵と筆の筋の絵（KataKazari。#557。
-- 前は白い Neon の板の護符と、Neon の線・円柱で、仮の部品に見えた）と組み込みの粒の絵。乱舞（UkaKyubi）は、将は前のまま、操作
-- キャラ（型の Enshutsu の O を渡された時）は尾と火柱を筆で描いた狐の尾の絵にする（#634）
-- - UkaFuda（札打ち）: 判定の時刻に、呪符 1 枚が直線の上を判定の速さで飛ぶ（朱の残光）。届く時刻 = 当たる時刻。届いた所に細かい閃光
-- - UkaNimai（二枚返し）: 判定 1 つにつき 1 枚（判定の Yaw の向きへ）。左右へ開いた 2 枚になる
-- - UkaKitsunebi（狐火の札）: 溜めの後半、前の地面に貼った札から朱のかすれた筋が帯の先まで伸びる。当たりで筋の上を手前から奥へ
--   炎の尾（立ち上がって揺らぐ絵の帯）が走る
-- - UkaHomuraOgi（焔札・扇）: 溜めの間、頭の上に 5 枚の護符が扇に並び、前の扇の地面に朱のかすれた筋が 5 本伸びる。当たりで札が
--   筋に沿って飛び、筋が燃えて、筋の上に炎の尾が手前から奥へ立ち上がる
-- - UkaKyubi（九尾の焔）: 溜めの間、背に狐火の色の尾が 1 本ずつ開いて 9 本になる（体に付いて動く）。当たりのたびに 3 本が前へ
--   振り下ろされて消え、扇の中に火柱が立つ（回ごとに位置を替える）。締めは大きな火柱と粒、カメラの揺れ
-- 大きさは判定の形（bamen.hankei と判定の Shape）から決め、火の線・火柱・飛ぶ札は判定の扇・帯・直線の外へ出さない。
-- 尾だけは体の後ろに付く飾りで、当たる範囲を示さない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local Hibashira = require(script.Parent.Parent.Hibashira)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Def = KataEgakuDogu.Def
type Hashira = Hibashira.Hashira

local UP = Vector3.new(0, 1, 0)
-- 護符の紙の白と朱の字、火の白い芯
local KAMI = Color3.fromRGB(255, 244, 222)
local SHU = Color3.fromRGB(236, 70, 34)
local SHIN = Color3.fromRGB(255, 246, 214)
-- 地面の線と輪の、地面からの高さ
local UKI = 0.22
-- 飛ぶ護符の、足もとからの高さ（手を離れる高さ）と、飛び終えるまでに下がる分（下忍の頭より上を飛ぶ）
local FUDA_TAKASA = 4.6
local FUDA_SAGARI = 0.9
-- 飛ぶ護符が体から離れて見え始める距離
local FUDA_DEHAJIME = 1.4
-- 狐火の札: 札を貼る時刻（予備動作に対する割合。動きの UkaKitsunebi の 0.45 / 0.7）と、札を貼る位置（体の前）
local HARU = 0.64
local HARU_MAE = 2.4
-- 焔札・扇: 頭の上に並ぶ護符の、体からの距離と足もとからの高さ。線と札を並べる幅（判定の扇の角度に対する割合）
local OGI_KYORI = 2.6
local OGI_TAKASA = 5.2
local OGI_HABA = 0.8
-- 九尾: 尾の根の高さ（腰）、長さ、扇の開き（真上から左右へ。度）、開き始める秒、最後の 1 本が開き始めるのを溜めの終わりの
-- 何秒前にするか（9 本そろった姿を、最初の振り下ろしの前に見せる）、1 本が伸びる秒、当たりの前から振り始める秒、
-- 振り下ろして消えるまでの秒
local O_NE = 2.3
local O_NAGASA = 5.6
local O_HIRAKI = 72
local O_HAJIME = 0.3
local O_AKI = 0.42
local O_NOBIRU = 0.16
local O_FURU_MAE = 0.14
local O_FURU = 0.2
-- 尾の付け根の後ろへの離れと、いちばん濃い時の透明度
local O_USHIRO = 0.7
local O_TOUMEI = 0.12
-- 操作キャラの奥義の尾（型の Enshutsu の O を渡された時だけ。#612・#634）。筆で描いた狐の尾の絵の帯: 1 本が伸びる秒、伸びきる時に
-- 行き過ぎて戻る強さ、付け根と先の曲がり（扇の外の向きへ。長さの向きを 1 として）、曲がりの揺れ、振り下ろす時に先が付け根に遅れる秒、
-- 帯の分け方、光り方、柱の代わりに立てる狐火の幅（高さに対する割合）と、濃いまま残る割合（Nokori に対して）
local FO_NOBIRU = 0.22
local FO_HAZUMI = 1.5
local FO_NE_MAGARI = -0.5
local FO_SAKI_MAGARI = 0.6
local FO_YURE = 0.2
local FO_OKURE = 0.07
local FO_FUSHI = 10
local FO_HIKARI = 0.3
local FO_HONOO = 0.52
local FO_TAMOTSU = 0.45
-- 護符の絵（KataKazari.E.OFUDA。2×2 の格子に 4 種）。1 コマのピクセル、コマの中の札の幅と長さ（コマに対する割合）、コマごとの
-- 格子の位置と絵の中の札の傾き（度。同じだけ回して、板にまっすぐ貼る）
local FUDA_E_PX = 256
local FUDA_E_HABA = 0.34
local FUDA_E_NAGASA = 0.8
local FUDA_KOMA = {
	{ x = 0, y = 0, kaku = -3.6 },
	{ x = 1, y = 0, kaku = -12.7 },
	{ x = 0, y = 1, kaku = -4 },
	{ x = 1, y = 1, kaku = -12.7 },
}
-- 護符の板の長さと厚み（幅は絵の札の縦横の比から決まる）、絵の縦のピクセル、絵を板の縁より内へ縮める割合、明るさ
local FUDA_NAGASA = 2
local FUDA_ATSUSA = 0.05
local FUDA_PX = 200
local FUDA_UCHI = 0.97
local FUDA_AKARUSA = 1.2
-- 板の置き方（呼ぶ側は「長さが前後・面が上下」の向きで渡す。絵は板の前と後ろの面に貼るので、長さを板の縦に合わせる）
local FUDA_MUKI = CFrame.Angles(math.pi / 2, 0, 0)
-- 札打ち・二枚返しの護符が届いた所の細かい閃光の大きさと秒
local FUDA_HAJIKE = 2.6
local FUDA_HAJIKE_BYO = 0.18
-- 地面の朱の筋（かすれた筆の跡の帯）。幅（手前・先は SUJI_SAKI 倍）、色を型の色へ混ぜる割合、光の足し込み、いちばん濃いときの透明度
local SUJI_HABA = 1.1
local SUJI_SAKI = 0.6
local SUJI_MAZE = 0.35
local SUJI_HIKARI = 0.6
local SUJI_TOUMEI = 0.05
-- 焔札・扇の筋が当たりで燃える時の幅の倍率と、燃えて消えるまでの秒
local MOERU_HABA = 2
local MOERU_BYO = 0.3
-- 炎の尾（立ち上がる絵の帯）。立ち上がりきる秒、根元の幅（柱の太さに対する倍率）と先の幅（根元に対する割合）、根元の色を白い芯へ
-- 混ぜる割合、光の足し込み、いちばん濃いときの透明度、先の揺れる幅と速さ、絵の流れる速さ、1 フレームに作る本数
local HONOO_TATSU = 0.12
local HONOO_HABA = 1.6
local HONOO_SAKI = 0.25
local HONOO_SHIN = 0.3
local HONOO_HIKARI = 0.6
local HONOO_TOUMEI = 0.08
local HONOO_YURE = 0.45
local HONOO_YURE_HAYASA = 15
local HONOO_NAGARE = 2
local HONOO_KOMA = 5
-- カメラから見て操作キャラの手前に重なる炎の尾（dogu.temaeOf。#307）は透かす。重なりきった時の透明度
local HONOO_TEMAE = 0.9
-- 焔札・扇の炎の尾: 筋 1 本に立てる所（判定の半径に対する割合）と、柱の太さ
local OGI_DAN = { 0.32, 0.6, 0.88 }
local OGI_HONOO = 1.2

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	if muki.Magnitude < 0.01 then
		return Vector3.new(0, 0, -1)
	end
	return muki.Unit
end

-- 向き muki を水平に yaw 度回す（上から見て時計回り = 右が正。HitShape.rotate と同じ）
local function mawasu(muki: Vector3, yaw: number): Vector3
	local migi = muki:Cross(UP)
	local kaku = math.rad(yaw)
	return muki * math.cos(kaku) + migi * math.sin(kaku)
end

-- 護符（透明の板の前と後ろの面に、呪符の絵の 1 コマを貼る）。toumei は今の絵の透明度、zanko は付けた残光
type Fuda = { ita: Part, men: { ImageLabel }, toumei: number, zanko: Trail? }

-- 焔札・扇の溜めで頭の上に並べた護符（型の見た目 → 並びの番号 → 護符。当たりで飛ぶ見た目へ渡したら消す。型が捨てられたら一緒に捨てる）
local ogiFuda: { [KataEgakuDogu.Jotai]: { [number]: Fuda } } = setmetatable({}, { __mode = "k" }) :: any

-- 護符を 1 枚作る（まだ見せない）。okisa は大きさの倍率、ban は絵のコマを選ぶ番号（1 から。4 種を順に回す）
local function fudaWoTsukuru(dogu: Dogu, okisa: number, ban: number): Fuda
	local koma = FUDA_KOMA[(ban - 1) % #FUDA_KOMA + 1]
	local nagasa = FUDA_NAGASA * okisa
	local ita = dogu.buhin(Vector3.new(nagasa * FUDA_E_HABA / FUDA_E_NAGASA, nagasa, FUDA_ATSUSA), KAMI, 1)
	local men: { ImageLabel } = {}
	local e = FUDA_PX / FUDA_E_NAGASA * FUDA_UCHI
	for index, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(FUDA_PX * FUDA_E_HABA / FUDA_E_NAGASA, FUDA_PX)
		gui.LightInfluence = 0
		gui.Brightness = FUDA_AKARUSA
		gui.Parent = ita
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromOffset(e, e)
		label.Image = KataKazari.E.OFUDA
		label.ImageRectOffset = Vector2.new(koma.x * FUDA_E_PX, koma.y * FUDA_E_PX)
		label.ImageRectSize = Vector2.new(FUDA_E_PX, FUDA_E_PX)
		label.Rotation = koma.kaku
		label.ImageTransparency = 1
		label.Parent = gui
		men[index] = label
	end
	return { ita = ita, men = men, toumei = 1, zanko = nil }
end

-- 護符を置く。cframe は「長さが前後（Z）・面が上下（Y）」の向き。透明度は変わった時だけ書く
local function fudaWoOku(fuda: Fuda, cframe: CFrame, toumei: number)
	fuda.ita.CFrame = cframe * FUDA_MUKI
	if math.abs(toumei - fuda.toumei) > 0.01 or (toumei <= 0 and fuda.toumei > 0) then
		fuda.toumei = toumei
		for _, label in fuda.men do
			label.ImageTransparency = toumei
		end
	end
end

-- 護符の絵に色を掛ける（燃える色へ染める）
local function fudaWoSomeru(fuda: Fuda, color: Color3)
	for _, label in fuda.men do
		label.ImageColor3 = color
	end
end

local function fudaWoKesu(fuda: Fuda)
	fuda.ita:Destroy()
end

-- 護符に朱から橙へ薄れる残光を付ける（置いた後に付ける。置く前に付けると、原点からの残光が 1 本引かれる）
local function zankoWoTsukeru(fuda: Fuda, shu: Color3, hi: Color3, jumyo: number): Trail
	local hidari = Instance.new("Attachment")
	hidari.Position = Vector3.new(-0.5, 0, 0)
	hidari.Parent = fuda.ita
	local migi = Instance.new("Attachment")
	migi.Position = Vector3.new(0.5, 0, 0)
	migi.Parent = fuda.ita
	local trail = Instance.new("Trail")
	trail.Attachment0 = hidari
	trail.Attachment1 = migi
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = jumyo
	trail.MinLength = 0.05
	trail.Color = ColorSequence.new(shu, hi)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
	trail.Parent = fuda.ita
	fuda.zanko = trail
	return trail
end

-- 護符 1 枚を、moto から向き muki へ、距離 kara から made まで速さ hayasa（スタッド/秒）でまっすぐ飛ばす。くるくる回りながら
-- sagari だけ下がり、着いた所で火の粉になって Nokori 秒で消える。直線の判定は kara 0・hayasa を判定の速さにする
-- （当たるのは護符が届いた時）。aru は溜めの間に並べておいた護符（あればそれを飛ばす。無ければ作る）、ban は絵のコマを選ぶ番号、
-- hajike は着いた所の細かい閃光の大きさ（0 なら出さない）
local function fudaWoTobasu(
	dogu: Dogu,
	def: Def,
	moto: Vector3,
	muki: Vector3,
	kara: number,
	made: number,
	hayasa: number,
	sagari: number,
	shu: Color3,
	hi: Color3,
	aru: Fuda?,
	ban: number,
	hajike: number
)
	local fuda = aru or fudaWoTsukuru(dogu, 1, ban)
	local saisho = math.max(kara, FUDA_DEHAJIME)
	local owari = math.max(made, saisho + 0.1)
	if not aru then
		local hajimeIchi = moto + muki * saisho
		fudaWoOku(fuda, CFrame.lookAt(hajimeIchi, hajimeIchi + muki), 0)
	end
	local zanko = fuda.zanko or zankoWoTsukeru(fuda, shu, hi, 0.24)
	zanko.Enabled = true
	local tobu = (owari - kara) / math.max(hayasa, 1)
	local hajiketa = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = tobu + def.Nokori,
		koshin = function(t: number)
			local kyori = math.clamp(kara + t * hayasa, saisho, owari)
			local susumi = (kyori - saisho) / (owari - saisho)
			local ichi = moto + muki * kyori - Vector3.new(0, sagari * susumi, 0)
			local kosa = if t <= tobu then 1 else 1 - (t - tobu) / def.Nokori
			fudaWoOku(fuda, CFrame.lookAt(ichi, ichi + muki) * CFrame.Angles(0, 0, t * 16), dogu.toumeiOf(0, kosa))
			if t >= tobu and not hajiketa then
				hajiketa = true
				dogu.chirasu(ichi, dogu.KIRAMEKI, hi, 8, 0.7, 5)
				if hajike > 0 then
					KataKazari.senko(dogu, ichi, hi, hajike, FUDA_HAJIKE_BYO, 0, KataKazari.E.SHOGEKI_HOSO)
				end
			end
		end,
		kesu = function()
			fudaWoKesu(fuda)
		end,
	})
end

-- 地面の朱の筋（かすれた筆の跡の帯）を、moto から向き muki へ長さ nagasa だけ張る（まだ透明）。moto は足もとの高さの点
local function sujiWoHaru(dogu: Dogu, moto: Vector3, muki: Vector3, nagasa: number, color: Color3): KataKazari.Obi
	return KataKazari.jimenObi(
		dogu,
		moto,
		moto + muki * nagasa,
		SUJI_HABA,
		SUJI_HABA * SUJI_SAKI,
		UKI,
		KataKazari.E.KASURE,
		color,
		SUJI_HIKARI
	)
end

-- 張った筋を、体の動きに合わせて置き直す
local function sujiWoOku(suji: KataKazari.Obi, moto: Vector3, muki: Vector3)
	local ne = moto + Vector3.new(0, UKI, 0)
	suji.dai.CFrame = CFrame.lookAt(ne, ne + muki)
end

-- 炎の尾を立てる（Hibashira の柱と同じ並びの表）。柱ごとに、okure 秒後に根元から立ち上がり、先を揺らしながら nokori 秒で
-- 薄れて消える絵の帯（根元が太く先が細い。カメラへ向く）。帯は立ち始める時に作る（1 フレームに HONOO_KOMA 本まで）。
-- akari なら真ん中の 1 本に明かりを付ける
local function honooWoTateru(
	dogu: Dogu,
	iro: Color3,
	nokori: number,
	list: { Hashira },
	akari: boolean,
	kitsunebi: boolean?
)
	local items: { { obi: KataKazari.Obi?, saki: Attachment?, hashira: Hashira } } = {}
	local saigo = 0
	for index, hashira in list do
		items[index] = { obi = nil, saki = nil, hashira = hashira }
		saigo = math.max(saigo, hashira.okure)
	end
	local iroNami = if kitsunebi
		then ColorSequence.new({
			ColorSequenceKeypoint.new(0, SHIN),
			ColorSequenceKeypoint.new(0.35, iro:Lerp(SHIN, HONOO_SHIN)),
			ColorSequenceKeypoint.new(1, iro:Lerp(SHU, 0.35)),
		})
		else ColorSequence.new(iro:Lerp(SHIN, HONOO_SHIN), SHU)
	-- 狐火は、立った後しばらく濃いまま残ってから薄れる
	local tamotsu = if kitsunebi then nokori * FO_TAMOTSU else 0
	local akariBan = math.ceil(#list / 2)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = saigo + HONOO_TATSU + nokori,
		koshin = function(t: number)
			local tsukutta = 0
			for index, item in items do
				local hashira = item.hashira
				local u = t - hashira.okure
				if u < 0 then
					continue
				end
				local ne = hashira.ichi + Vector3.new(0, UKI, 0)
				local ue = ne + Vector3.new(0, hashira.takasa, 0)
				if not item.obi then
					if tsukutta >= HONOO_KOMA then
						continue
					end
					tsukutta += 1
					local haba = if kitsunebi then hashira.takasa * FO_HONOO else hashira.futosa * HONOO_HABA
					-- 先は少し横へずらして張る（真上へ張ると台の向きが定まらない。先は下で毎フレーム置き直す）
					local made = KataKazari.obi(
						dogu,
						ne,
						ue + Vector3.new(0.1, 0, 0),
						haba,
						if kitsunebi then haba else haba * HONOO_SAKI,
						if kitsunebi then KataKazari.E.KITSUNE_O else KataKazari.E.OMOI,
						iro,
						HONOO_HIKARI
					)
					made.beam.Color = iroNami
					-- 尾の絵は 1 つの形なので流さない（上下がつながらない）
					made.beam.TextureSpeed = if kitsunebi then 0 else HONOO_NAGARE
					if akari and index == akariBan then
						local light = Instance.new("PointLight")
						light.Color = iro
						light.Range = 12
						light.Brightness = 0.8
						light.Parent = made.dai
					end
					item.obi = made
					item.saki = made.beam.Attachment1
				end
				local obi = item.obi :: KataKazari.Obi
				local nobi = math.clamp(u / HONOO_TATSU, 0, 1)
				local kosa = 1 - math.clamp((u - HONOO_TATSU - tamotsu) / (nokori - tamotsu), 0, 1)
				local saki = item.saki
				if saki then
					local yure = HONOO_YURE * nobi
					saki.WorldPosition = ue
						+ Vector3.new(
							math.sin(u * HONOO_YURE_HAYASA + index * 2.1) * yure,
							0,
							math.cos(u * HONOO_YURE_HAYASA * 0.8 + index * 1.3) * yure
						)
				end
				local temae = dogu.temaeOf(hashira.ichi, hashira.futosa * HONOO_HABA / 2 + Hibashira.TEMAE_KARADA)
				local toumei = dogu.toumeiOf(HONOO_TOUMEI + (HONOO_TEMAE - HONOO_TOUMEI) * temae, kosa)
				KataKazari.obiWoMiseru(obi, 1 - (1 - nobi) ^ 2, toumei)
			end
		end,
		kesu = function()
			for _, item in items do
				if item.obi then
					item.obi.dai:Destroy()
				end
			end
		end,
	})
end

-- 火柱（共通の描き方 Hibashira.luau）を、型の色と白い芯で立てる。akari なら芯に明かりを付ける
local function hibashira(dogu: Dogu, def: Def, list: { Hashira }, akari: boolean)
	Hibashira.tateru(dogu, dogu.iroOf(def.Iro), SHIN, def.Nokori, list, akari)
end

-- 前の扇の地面を、体から判定の半径まで走る細い火の弧（扇の角度の内側だけ）
local function ogiNoNami(
	dogu: Dogu,
	def: Def,
	base: CFrame,
	hankei: number,
	hiraki: number,
	color: Color3,
	futosa: number
)
	local parts = dogu.waWoTsukuru(12, color)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if hirogari and kosa then
				dogu.waWoOku(
					parts,
					base,
					hankei * hirogari * 0.97,
					0,
					hiraki * 0.94,
					futosa,
					0.14,
					dogu.toumeiOf(0.15, kosa),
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

-- 判定の形の扇の角度（度。扇でなければ 90）
local function ogiKakuOf(bamen: Bamen): number
	local hit = bamen.kata.Hits[1]
	local kaku = if hit then hit.Shape.Angle else nil
	return if kaku and kaku > 0 then math.min(kaku, 360) else 90
end

-- 扇の中に kazu 本を並べる時の、index 本目の向き（度。真ん中が 0）
local function ogiNoYaw(kaku: number, kazu: number, index: number): number
	if kazu <= 1 then
		return 0
	end
	local hashi = kaku / 2 * OGI_HABA
	return -hashi + 2 * hashi * (index - 1) / (kazu - 1)
end

-- 札打ち・二枚返し: 判定 ban の向きへ護符を 1 枚飛ばす
local function fudaUchi(dogu: Dogu, bamen: Bamen, ban: number)
	local def = bamen.def
	local hit = bamen.kata.Hits[ban] or bamen.kata.Hits[1]
	if not hit then
		return
	end
	local here = bamen.root.Position
	local muki = mawasu(mukiOf(bamen.root), hit.Yaw or 0)
	local moto = Vector3.new(here.X, bamen.ashimoto + FUDA_TAKASA, here.Z)
	local nagasa = hit.Shape.Length or bamen.hankei
	local hayasa = hit.Shape.Speed or 60
	local hi = Color3.fromRGB(255, 150, 40)
	dogu.chirasu(moto + muki * FUDA_DEHAJIME, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), 5, 0.6, 4)
	fudaWoTobasu(dogu, def, moto, muki, 0, nagasa, hayasa, FUDA_SAGARI, dogu.iroOf(def.Iro2), hi, nil, ban, FUDA_HAJIKE)
end

local Uka: { [string]: KataEgakuDogu.Egakite } = {}

Uka.UkaFuda = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, _kazu: number)
		fudaUchi(dogu, bamen, ban)
	end,
}

Uka.UkaNimai = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, _kazu: number)
		fudaUchi(dogu, bamen, ban)
	end,
}

Uka.UkaKitsunebi = {
	-- 溜めの後半（札を地面に貼ってから）: 貼った札と、札から帯の先まで伸びる朱のかすれた筋、筋の先を走る狐火の種
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local yobi = bamen.timeline.Startup
		local haru = yobi * HARU
		local todoku = bamen.hankei
		local iro = dogu.iroOf(def.Iro)
		local kara = HARU_MAE + 1.2
		local nagasa = math.max(todoku - 0.4 - kara, 0.1)
		local tane = dogu.buhin(Vector3.new(0.7, 0.7, 0.7), iro, 1)
		tane.Shape = Enum.PartType.Ball
		-- 札と筋は、貼る時に作る
		local fuda: Fuda? = nil
		local suji: KataKazari.Obi? = nil
		local sujiMade, sujiToumei = -1, -1
		local somari = 0
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			if t < haru then
				return
			end
			local here = root.Position
			local muki = mukiOf(root)
			local jimen = Vector3.new(here.X, ashimoto, here.Z)
			-- 当たりの後は、札が燃えて消え、筋も薄れる
			local ato = math.max(t - yobi, 0)
			local kosa = 1 - math.clamp(ato / def.Nokori, 0, 1)
			local fudaIchi = jimen + muki * HARU_MAE + Vector3.new(0, UKI, 0)
			local hatta = fuda or fudaWoTsukuru(dogu, 1.15, 1)
			fuda = hatta
			local someru = math.clamp(ato / 0.12, 0, 1)
			if someru ~= somari then
				somari = someru
				fudaWoSomeru(hatta, Color3.new(1, 1, 1):Lerp(iro, someru))
			end
			fudaWoOku(hatta, CFrame.lookAt(fudaIchi, fudaIchi + muki), dogu.toumeiOf(0, kosa))
			local nobi = math.clamp((t - haru) / math.max(yobi - haru, 0.01), 0, 1)
			local hatteiru = suji or sujiWoHaru(dogu, jimen + muki * kara, muki, nagasa, SHU:Lerp(iro, SUJI_MAZE))
			suji = hatteiru
			sujiWoOku(hatteiru, jimen + muki * kara, muki)
			local toumei = dogu.toumeiOf(SUJI_TOUMEI, kosa)
			if math.abs(nobi - sujiMade) > 0.005 or math.abs(toumei - sujiToumei) > 0.005 then
				sujiMade, sujiToumei = nobi, toumei
				KataKazari.obiWoMiseru(hatteiru, nobi, toumei)
			end
			tane.Position = jimen + muki * (kara + nagasa * nobi) + Vector3.new(0, UKI + 0.4, 0)
			tane.Transparency = if ato > 0 then 1 else dogu.toumeiOf(0.05, 0.75 + 0.25 * math.sin(t * 34))
		end
		table.insert(bamen.jotai.kesu, function()
			if fuda then
				fudaWoKesu(fuda)
			end
			if suji then
				suji.dai:Destroy()
			end
			tane:Destroy()
		end)
	end,
	-- 当たり: 筋の上を、手前から奥へ炎の尾が走る（Nobi 秒で帯の先まで）
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local here = bamen.root.Position
		local muki = mukiOf(bamen.root)
		local moto = Vector3.new(here.X, bamen.ashimoto, here.Z)
		local todoku = bamen.hankei
		local hon = math.clamp(math.floor(def.Kazu), 1, 12)
		local kara = HARU_MAE + 0.4
		local made = math.max(todoku - 1.5, kara)
		local list: { Hashira } = {}
		for index = 1, hon do
			local a = if hon > 1 then (index - 1) / (hon - 1) else 0.5
			list[index] = {
				ichi = moto + muki * (kara + (made - kara) * a),
				futosa = 2.2 + 0.5 * a,
				takasa = 6.5 + 2.5 * a,
				okure = def.Nobi * a,
			}
		end
		honooWoTateru(dogu, dogu.iroOf(def.Iro), def.Nokori, list, true)
		dogu.chirasu(
			moto + muki * (todoku * 0.55) + Vector3.new(0, 3, 0),
			dogu.KIRAMEKI,
			dogu.iroOf(def.Iro),
			22,
			0.9,
			6
		)
		dogu.shime(def, here, todoku)
	end,
}

Uka.UkaHomuraOgi = {
	-- 溜めの間: 頭の上に Kazu 枚の護符が扇に並び、前の扇の地面に朱のかすれた筋が Kazu 本、体から判定の半径まで伸びる。
	-- 当たりの後は、筋が燃えて消える（護符は atari が受け取って飛ばす）。護符と筋は、1 枚ずつ出る時に作る
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local jotai = bamen.jotai
		local yobi = bamen.timeline.Startup
		local hankei = bamen.hankei
		local kaku = ogiKakuOf(bamen)
		local mai = math.clamp(math.floor(def.Kazu), 1, 9)
		local iro = dogu.iroOf(def.Iro)
		local sujiIro = SHU:Lerp(iro, SUJI_MAZE)
		local sujiNagasa = math.max(hankei * 0.96 - OGI_KYORI, 0.1)
		local items: { { suji: KataKazari.Obi?, yaw: number, deru: number, made: number, toumei: number } } = {}
		for index = 1, mai do
			items[index] = {
				suji = nil,
				yaw = ogiNoYaw(kaku, mai, index),
				-- 1 枚ずつ、扇を広げる向き（右から左）へ出す
				deru = yobi * (0.28 + 0.24 * (if mai > 1 then (mai - index) / (mai - 1) else 0)),
				made = -1,
				toumei = -1,
			}
		end
		local fudaList: { [number]: Fuda } = {}
		ogiFuda[jotai] = fudaList
		local maeHere: Vector3? = nil
		local maeMuki: Vector3? = nil
		local moeta = false
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			local mae = mukiOf(root)
			local ugoita = here ~= maeHere or mae ~= maeMuki
			maeHere, maeMuki = here, mae
			local ato = math.max(t - yobi, 0)
			-- 当たりで筋が太く燃え、MOERU_BYO 秒で薄れる（炎の尾は atari が筋の上に立てる）
			local kosa = 1 - math.clamp(ato / MOERU_BYO, 0, 1)
			local moeru = ato > 0 and not moeta
			moeta = moeta or moeru
			-- 当たりの前の護符は、ここが頭の上に並べる
			local narabu = ato <= 0 and ogiFuda[jotai] == fudaList
			local jimen = Vector3.new(here.X, ashimoto, here.Z)
			for index, item in items do
				local u = t - item.deru
				if u < 0 then
					continue
				end
				local muki = mawasu(mae, item.yaw)
				if narabu then
					-- 護符は頭の上へ浮き上がって並ぶ（面を前へ向けて立てる）
					local agari = 1 - (1 - math.clamp(u / 0.15, 0, 1)) ^ 2
					local takasa = ashimoto + OGI_TAKASA - 1.4 * (1 - agari) + 0.12 * math.sin(t * 5 + index)
					local ichi = Vector3.new(here.X, takasa, here.Z) + muki * OGI_KYORI
					local cframe = CFrame.fromMatrix(ichi, muki:Cross(UP), muki, UP)
					local fuda = fudaList[index]
					if fuda then
						fudaWoOku(fuda, cframe, dogu.toumeiOf(0, agari))
					else
						local made = fudaWoTsukuru(dogu, 0.9, index)
						fudaList[index] = made
						fudaWoOku(made, cframe, dogu.toumeiOf(0, agari))
						-- 残光は置いてから付け、飛ぶ時まで止めておく
						zankoWoTsukeru(made, SHU, iro, 0.24).Enabled = false
					end
				end
				local moto = jimen + muki * OGI_KYORI
				if not item.suji then
					if ato > 0 then
						continue
					end
					item.suji = sujiWoHaru(dogu, moto, muki, sujiNagasa, sujiIro)
				elseif ugoita then
					sujiWoOku(item.suji, moto, muki)
				end
				local suji = item.suji :: KataKazari.Obi
				if moeru then
					suji.beam.Width0 = SUJI_HABA * MOERU_HABA
					suji.beam.Width1 = SUJI_HABA * MOERU_HABA * SUJI_SAKI
					suji.beam.Color = ColorSequence.new(iro)
				end
				local nobi = math.clamp(u / math.max(yobi * 0.4, 0.01), 0, 1)
				local made = 1 - (1 - nobi) ^ 2
				local toumei = dogu.toumeiOf(SUJI_TOUMEI, kosa)
				if math.abs(made - item.made) > 0.005 or math.abs(toumei - item.toumei) > 0.005 then
					item.made, item.toumei = made, toumei
					KataKazari.obiWoMiseru(suji, made, toumei)
				end
			end
		end
		table.insert(bamen.jotai.kesu, function()
			for _, item in items do
				if item.suji then
					item.suji.dai:Destroy()
				end
			end
			-- 飛ばす前にやめた時は、並べた護符も消す（飛ばした護符は飛ぶ見た目が消す）
			if ogiFuda[jotai] == fudaList then
				ogiFuda[jotai] = nil
				for _, fuda in fudaList do
					fudaWoKesu(fuda)
				end
			end
		end)
	end,
	-- 当たり: 並べた護符が筋に沿って判定の半径まで飛び（Nobi 秒）、通った筋の上に炎の尾が手前から奥へ立ち上がる
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local jotai = bamen.jotai
		local here = bamen.root.Position
		local mae = mukiOf(bamen.root)
		local hankei = bamen.hankei
		local kaku = ogiKakuOf(bamen)
		local mai = math.clamp(math.floor(def.Kazu), 1, 9)
		local iro = dogu.iroOf(def.Iro)
		local moto = Vector3.new(here.X, bamen.ashimoto + OGI_TAKASA, here.Z)
		local jimen = Vector3.new(here.X, bamen.ashimoto, here.Z)
		local made = hankei * 0.96
		local hayasa = (made - OGI_KYORI) / math.max(def.Nobi, 0.01)
		-- 溜めの間に並べた護符を受け取る（並べる前に当たりが来た分は、飛ばす時に作る）
		local narabeta = ogiFuda[jotai]
		ogiFuda[jotai] = nil
		local list: { Hashira } = {}
		for index = 1, mai do
			local muki = mawasu(mae, ogiNoYaw(kaku, mai, index))
			local aru = if narabeta then narabeta[index] else nil
			fudaWoTobasu(dogu, def, moto, muki, OGI_KYORI, made, hayasa, 1.4, SHU, iro, aru, index, 0)
			for dan, wariai in OGI_DAN do
				table.insert(list, {
					ichi = jimen + muki * (hankei * wariai),
					futosa = OGI_HONOO,
					takasa = 4 + 1.6 * dan,
					okure = def.Nobi * wariai,
				})
			end
		end
		honooWoTateru(dogu, iro, def.Nokori, list, false)
		dogu.chirasu(jimen + mae * (hankei * 0.5) + Vector3.new(0, 3.5, 0), dogu.KIRAMEKI, iro, 30, 1, hankei * 0.7)
		dogu.shime(def, here, hankei)
	end,
}

-- 九尾: 尾 1 本の段取り。kaku は扇の中の向き（度。真上が 0、体の右が正）、deru は開き始める秒、furu は振り下ろす判定の時刻
type ODan = { kaku: number, deru: number, furu: number }
-- 尾の並びの置き方。ne は付け根、mae と migi は体の前と右（水平）
type ONarabi = { oku: (t: number, ne: Vector3, mae: Vector3, migi: Vector3) -> (), kesu: () -> () }

-- 尾の節の太さ（根・中・先。狐の尾のふくらみ）
local O_FUTOSA = { 0.6, 1, 0.75 }

-- kazu 本の尾のうち、体の右から数えて j 本目が振り下ろされる回（1 から kai まで）。1 回目は右の組、2 回目は左の組、
-- 3 回目（締め）は真ん中の組
local function kumiOf(j: number, kazu: number, kai: number): number
	local hitokumi = math.max(math.floor(kazu / kai), 1)
	if j <= hitokumi then
		return 1
	elseif j > kazu - hitokumi then
		return math.min(2, kai)
	end
	return math.min(3, kai)
end

-- 尾 kazu 本を、真上から左右へ hiraki 度の扇に並べる。開く順は 真ん中 → 右隣 → 左隣 → …（1 本ずつ）
local function oNoDan(bamen: Bamen, kazu: number, hiraki: number): { ODan }
	local yobi = bamen.timeline.Startup
	local toki: { number } = {}
	for index, hit in ActionState.hits(bamen.timeline) do
		toki[index] = hit.at
	end
	local naka = (kazu + 1) / 2
	local list: { ODan } = {}
	for j = 1, kazu do
		local jun = math.max(math.abs(j - naka) * 2 - (if j < naka then 1 else 0), 0)
		list[j] = {
			kaku = if kazu > 1 then hiraki * (1 - 2 * (j - 1) / (kazu - 1)) else 0,
			deru = O_HAJIME + math.max(yobi - O_HAJIME - O_AKI, 0) * (if kazu > 1 then jun / (kazu - 1) else 0),
			furu = toki[kumiOf(j, kazu, math.max(#toki, 1))] or yobi,
		}
	end
	return list
end

-- 振り下ろしの進み（0〜1。1 で消える）
local function oNoFuri(dan: ODan, t: number): number
	return math.clamp((t - (dan.furu - O_FURU_MAE)) / O_FURU, 0, 1)
end

-- 尾 j 本目の、時刻 t の向き。開いた尾はゆっくり揺れ、振り下ろす尾は、いったん頭の上へ立ってから前（少し上）へ倒れる（体の横を
-- 通さない）。倒れる先は、開いていた側へ少し振る
local function oNoMuki(dan: ODan, j: number, t: number, mae: Vector3, migi: Vector3): Vector3
	local furi = oNoFuri(dan, t)
	local a = math.rad(dan.kaku) + math.rad(5) * math.sin(t * 3.2 + j * 1.7)
	local hiraku = migi * math.sin(a) + UP * math.cos(a)
	local saki = (mae + UP * 0.25).Unit
	local ue = (UP + hiraku * 0.35).Unit
	local mukau = (saki + migi * (math.sin(math.rad(dan.kaku)) * 0.35)).Unit
	local awase = if furi < 0.45 then hiraku:Lerp(ue, furi / 0.45) else ue:Lerp(mukau, (furi - 0.45) / 0.55)
	return if awase.Magnitude > 0.01 then awase.Unit else saki
end

-- 将の尾: 部品の節 3 つと白い先
local function buhinNoO(dogu: Dogu, list: { ODan }, iro: Color3, iro2: Color3): ONarabi
	local fushiIro = { iro, iro:Lerp(iro2, 0.5), iro2 }
	local oList: { { fushi: { Part }, saki: Part } } = {}
	for j in list do
		local fushi: { Part } = {}
		for index = 1, 3 do
			fushi[index] = dogu.buhin(Vector3.new(O_FUTOSA[index], 0.45, 1), fushiIro[index], 1)
		end
		local saki = dogu.buhin(Vector3.new(0.9, 0.9, 0.9), SHIN, 1)
		saki.Shape = Enum.PartType.Ball
		oList[j] = { fushi = fushi, saki = saki }
	end
	return {
		oku = function(t: number, ne: Vector3, mae: Vector3, migi: Vector3)
			for j, o in oList do
				local dan = list[j]
				local nobi = math.clamp((t - dan.deru) / O_NOBIRU, 0, 1)
				local furi = oNoFuri(dan, t)
				if nobi <= 0 or furi >= 1 then
					for _, part in o.fushi do
						part.Transparency = 1
					end
					o.saki.Transparency = 1
					continue
				end
				local muki = oNoMuki(dan, j, t, mae, migi)
				local nagasa = O_NAGASA * (1 - (1 - nobi) ^ 2) * (1 + 0.45 * furi)
				local fukurami = 1.3 * (1 - furi)
				local toumei = dogu.toumeiOf(O_TOUMEI, nobi * (1 - math.clamp((furi - 0.55) / 0.45, 0, 1)))
				local mae0 = ne
				for index, part in o.fushi do
					local s = index / 3
					local ten = ne + muki * (nagasa * s) - mae * (fukurami * math.sin(math.pi * s * 0.9))
					local sa = ten - mae0
					local fushiNagasa = sa.Magnitude
					if fushiNagasa > 0.02 then
						part.Size = Vector3.new(O_FUTOSA[index], 0.45, fushiNagasa * 1.1)
						part.CFrame = CFrame.lookAt(mae0 + sa / 2, ten)
					end
					part.Transparency = toumei
					mae0 = ten
				end
				o.saki.Position = mae0
				o.saki.Transparency = toumei
			end
		end,
		kesu = function()
			for _, o in oList do
				dogu.kesuAll(o.fushi)
				o.saki:Destroy()
			end
		end,
	}
end

-- 操作キャラの尾（#634。前は将と同じ部品で、節の継ぎ目が見えた）: 筆で描いた狐の尾の絵を、カメラへ向く曲がった帯に貼る。体の周りの
-- 輪の外から伸び、先が扇の外へ反って揺れる。振り下ろす時は、先が付け根に遅れてしなる
local function fudeNoO(dogu: Dogu, oki: Config.OMitameDef, list: { ODan }, iro: Color3, iro2: Color3): ONarabi
	local iroNami = ColorSequence.new({
		ColorSequenceKeypoint.new(0, SHU:Lerp(iro, 0.25)),
		ColorSequenceKeypoint.new(0.45, iro),
		ColorSequenceKeypoint.new(0.8, iro2),
		ColorSequenceKeypoint.new(1, SHIN),
	})
	local oList: { { dai: Part, beam: Beam, moto: Attachment, saki: Attachment } } = {}
	for j in list do
		local obi = KataKazari.obi(dogu, Vector3.zero, UP, 1, 1, KataKazari.E.KITSUNE_O, iro, FO_HIKARI)
		obi.beam.Color = iroNami
		obi.beam.Segments = FO_FUSHI
		oList[j] = {
			dai = obi.dai,
			beam = obi.beam,
			moto = obi.beam.Attachment0 :: Attachment,
			saki = obi.beam.Attachment1 :: Attachment,
		}
	end
	return {
		oku = function(t: number, ne: Vector3, mae: Vector3, migi: Vector3)
			for j, o in oList do
				local dan = list[j]
				local nobi = math.clamp((t - dan.deru) / FO_NOBIRU, 0, 1)
				local furi = oNoFuri(dan, t)
				if nobi <= 0 or furi >= 1 then
					o.beam.Enabled = false
					continue
				end
				local muki = oNoMuki(dan, j, t, mae, migi)
				local mukiSaki = oNoMuki(dan, j, t - FO_OKURE, mae, migi)
				-- 伸びきる時に少し行き過ぎて戻る
				local x = nobi - 1
				local nagasa = oki.Nagasa * (1 + (FO_HAZUMI + 1) * x ^ 3 + FO_HAZUMI * x ^ 2) * (1 + 0.45 * furi)
				local moto = ne + muki * oki.Uchi
				local saki = ne + mukiSaki * (oki.Uchi + nagasa)
				-- 扇の面の中で、尾の長さの向きから外（体から離れる側）への向き
				local soto = muki:Cross(mae) * (if dan.kaku < 0 then -1 else 1)
				local magaru = 1 - furi
				local yure = FO_YURE * math.sin(t * 5 + j * 1.3)
				local deru = (muki + soto * ((FO_NE_MAGARI + yure) * magaru)).Unit
				local hairu = (mukiSaki + soto * ((FO_SAKI_MAGARI - yure) * magaru)).Unit
				-- Beam の曲がりは、Attachment の X 軸の向きへふくらむ
				o.moto.WorldCFrame = CFrame.lookAt(moto, moto + deru, mae) * CFrame.Angles(0, math.pi / 2, 0)
				o.saki.WorldCFrame = CFrame.lookAt(saki, saki + hairu, mae) * CFrame.Angles(0, math.pi / 2, 0)
				o.beam.CurveSize0 = nagasa * 0.38
				o.beam.CurveSize1 = nagasa * 0.38
				o.beam.Width0 = nagasa * oki.Haba
				o.beam.Width1 = nagasa * oki.Haba
				o.beam.Transparency = NumberSequence.new(
					dogu.toumeiOf(oki.Toumei, math.min(nobi * 2, 1) * (1 - math.clamp((furi - 0.55) / 0.45, 0, 1)))
				)
				o.beam.Enabled = true
			end
		end,
		kesu = function()
			for _, o in oList do
				o.dai:Destroy()
			end
		end,
	}
end

Uka.UkaKyubi = {
	-- 溜めの間: 背に尾が真ん中から外へ 1 本ずつ開く。当たりの少し前から、その回の組の尾が前へ振り下ろされて消える
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local oki = def.O
		local kazu = math.clamp(math.floor(def.Kazu), 1, 12)
		local iro = dogu.iroOf(def.Iro)
		local iro2 = dogu.iroOf(def.Iro2)
		local list = oNoDan(bamen, kazu, if oki then oki.Hiraki else O_HIRAKI)
		local narabi = if oki then fudeNoO(dogu, oki, list, iro, iro2) else buhinNoO(dogu, list, iro, iro2)
		local neTakasa = if oki then oki.Ne else O_NE
		local neUshiro = if oki then oki.Ushiro else O_USHIRO
		-- 溜めから締めまで、腰から立ちのぼる火の粉
		local hinoko = dogu.buhin(Vector3.new(2.4, 0.6, 2.4), iro, 1)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = dogu.KIRAMEKI
		emitter.Color = ColorSequence.new(iro2, iro)
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Speed = NumberRange.new(5, 9)
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.SpreadAngle = Vector2.new(30, 30)
		emitter.Rate = 16
		emitter.Enabled = false
		emitter.Parent = hinoko
		local owari = bamen.timeline.Startup
		for _, hit in ActionState.hits(bamen.timeline) do
			owari = math.max(owari, hit.at)
		end
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			local mae = mukiOf(root)
			local ne = Vector3.new(here.X, ashimoto + neTakasa, here.Z) - mae * neUshiro
			hinoko.Position = ne
			emitter.Enabled = t >= O_HAJIME and t <= owari
			narabi.oku(t, ne, mae, mae:Cross(UP))
		end
		table.insert(bamen.jotai.kesu, function()
			narabi.kesu()
			emitter.Enabled = false
			-- 出ていた粒が消えてから片付ける
			task.delay(1, function()
				hinoko:Destroy()
			end)
		end)
	end,
	-- 当たり: 振り下ろした尾 3 本が、扇の中の火柱 3 本になる（回ごとに手前・中・奥を入れ替える）。締めは真ん中の大きな火柱と
	-- 周りの 4 本、火の粉、カメラの揺れ。どの回も、扇の地面を火の弧が判定の半径まで走る
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		local def = bamen.def
		local here = bamen.root.Position
		local mae = mukiOf(bamen.root)
		local hankei = bamen.hankei
		local kaku = ogiKakuOf(bamen)
		local iro = dogu.iroOf(def.Iro)
		local jimen = Vector3.new(here.X, bamen.ashimoto, here.Z)
		local saigo = ban >= kazu
		-- 扇の端から、柱の太さのぶん内側の向きまで
		local hashi = math.max(kaku / 2 - 20, 0)
		local list: { Hashira } = {}
		if saigo then
			table.insert(list, { ichi = jimen + mae * (hankei * 0.55), futosa = 4.6, takasa = 13, okure = 0 })
			for index, yaw in { -hashi * 0.75, hashi * 0.75, -hashi, hashi } do
				local wariai = if index <= 2 then 0.38 else 0.82
				table.insert(list, {
					ichi = jimen + mawasu(mae, yaw) * (hankei * wariai),
					futosa = 3,
					takasa = 10,
					okure = 0.04 + 0.03 * index,
				})
			end
		else
			local dan = { 0.34, 0.6, 0.86 }
			for index = 1, 3 do
				local wariai = dan[(ban + index - 2) % 3 + 1]
				table.insert(list, {
					ichi = jimen + mawasu(mae, (index - 2) * hashi) * (hankei * wariai),
					futosa = 3,
					takasa = 9.5,
					okure = 0.03 * (index - 1),
				})
			end
		end
		if def.O then
			-- 操作キャラの奥義は、光る柱と地面の弧（白と黄の棒に見える）の代わりに、尾の絵の狐火を立てる
			honooWoTateru(dogu, iro, def.Nokori, list, true, true)
		else
			hibashira(dogu, def, list, true)
			local base = CFrame.lookAt(jimen + Vector3.new(0, UKI, 0), jimen + Vector3.new(0, UKI, 0) + mae)
			ogiNoNami(dogu, def, base, hankei, math.rad(kaku), iro, if saigo then 0.9 else 0.5)
		end
		if saigo then
			local naka = jimen + mae * (hankei * 0.55) + Vector3.new(0, 4, 0)
			-- 締めの火の粉と煙は、操作キャラの手前に重なる時は減らす（体を隠さない。#307）
			local nokosu = 1 - (1 - Hibashira.TEMAE_KONA) * dogu.temaeOf(naka, 4.6 / 2 + Hibashira.TEMAE_KARADA)
			if not def.ShimeBetsu then
				dogu.chirasu(naka, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), math.round(40 * nokosu), 1.2, hankei * 0.7)
				dogu.chirasu(naka, dogu.KEMURI, iro, math.round(14 * nokosu), 4, hankei * 0.3)
			end
			dogu.shime(def, here, hankei)
		else
			dogu.chirasu(list[1].ichi + Vector3.new(0, 3, 0), dogu.KIRAMEKI, iro, 14, 0.9, 8)
		end
	end,
}

return Uka
