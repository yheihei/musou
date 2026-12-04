--!strict
-- 宇迦（甲賀・護符・九尾の焔。NINJAMCP #015）の型の見た目の描き手（#295）。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・ダメージ・予兆の印には触らない。
--
-- 色は橙・朱・金と白い芯（姉のイズナの青白い狐火と分ける）。素材は部品（Neon）と組み込みの粒の絵だけ。
-- - UkaFuda（札打ち）: 判定の時刻に、白地に朱の護符 1 枚が直線の上を判定の速さで飛ぶ（朱の残光）。届く時刻 = 当たる時刻
-- - UkaNimai（二枚返し）: 判定 1 つにつき 1 枚（判定の Yaw の向きへ）。左右へ開いた 2 枚になる
-- - UkaKitsunebi（狐火の札）: 溜めの後半、前の地面に貼った札から細い朱の筋が帯の先まで伸びる。当たりで筋の上を手前から奥へ
--   火柱が走る
-- - UkaHomuraOgi（焔札・扇）: 溜めの間、頭の上に 5 枚の護符が扇に並び、前の扇の地面に細い火の線が 5 本伸びる。当たりで札が
--   線に沿って飛び、線の上に火が燃え上がる
-- - UkaKyubi（九尾の焔）: 溜めの間、背に狐火の色の尾が 1 本ずつ開いて 9 本になる（体に付いて動く）。当たりのたびに 3 本が前へ
--   振り下ろされて消え、扇の中に火柱が立つ（回ごとに位置を替える）。締めは大きな火柱と粒、カメラの揺れ
-- 大きさは判定の形（bamen.hankei と判定の Shape）から決め、火の線・火柱・飛ぶ札は判定の扇・帯・直線の外へ出さない。
-- 尾だけは体の後ろに付く飾りで、当たる範囲を示さない

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Def = KataEgakuDogu.Def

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
-- 火柱が立ち上がりきる秒
local TATSU = 0.09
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

-- 護符（白い紙の板と、真ん中の朱の字の帯）
type Fuda = { kami: Part, ji: Part }

local function fudaWoTsukuru(dogu: Dogu, kami: Color3, shu: Color3, okisa: number): Fuda
	return {
		kami = dogu.buhin(Vector3.new(0.9 * okisa, 0.1, 2 * okisa), kami, 1),
		ji = dogu.buhin(Vector3.new(0.28 * okisa, 0.15, 1.5 * okisa), shu, 1),
	}
end

local function fudaWoOku(fuda: Fuda, cframe: CFrame, toumei: number)
	fuda.kami.CFrame = cframe
	fuda.ji.CFrame = cframe
	fuda.kami.Transparency = toumei
	fuda.ji.Transparency = toumei
end

local function fudaWoKesu(fuda: Fuda)
	fuda.kami:Destroy()
	fuda.ji:Destroy()
end

-- 護符に朱から橙へ薄れる残光を付ける（置いた後に付ける。置く前に付けると、原点からの残光が 1 本引かれる）
local function zankoWoTsukeru(fuda: Fuda, shu: Color3, hi: Color3, jumyo: number)
	local hidari = Instance.new("Attachment")
	hidari.Position = Vector3.new(-0.5, 0, 0)
	hidari.Parent = fuda.kami
	local migi = Instance.new("Attachment")
	migi.Position = Vector3.new(0.5, 0, 0)
	migi.Parent = fuda.kami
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
	trail.Parent = fuda.kami
end

-- 護符 1 枚を、moto から向き muki へ、距離 kara から made まで速さ hayasa（スタッド/秒）でまっすぐ飛ばす。くるくる回りながら
-- sagari だけ下がり、着いた所で火の粉になって Nokori 秒で消える。直線の判定は kara 0・hayasa を判定の速さにする
-- （当たるのは護符が届いた時）
local function fudaWoTobasu(
	dogu: Dogu,
	def: Def,
	moto: Vector3,
	muki: Vector3,
	kara: number,
	made: number,
	hayasa: number,
	sagari: number,
	kami: Color3,
	shu: Color3,
	hi: Color3
)
	local fuda = fudaWoTsukuru(dogu, kami, shu, 1)
	local saisho = math.max(kara, FUDA_DEHAJIME)
	local owari = math.max(made, saisho + 0.1)
	local hajimeIchi = moto + muki * saisho
	fudaWoOku(fuda, CFrame.lookAt(hajimeIchi, hajimeIchi + muki), 0)
	zankoWoTsukeru(fuda, shu, hi, 0.24)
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
			end
		end,
		kesu = function()
			fudaWoKesu(fuda)
		end,
	})
end

-- 火柱（外の炎の色の柱と、白い芯）。ichi は地面の位置、futosa は太さ、takasa は高さ、okure は立ち始めるまでの秒
type Hashira = { ichi: Vector3, futosa: number, takasa: number, okure: number }

-- 火柱がカメラと操作キャラの間に立っても、体と足元の予兆が柱ごしに見えるようにする値（#307。前は外の柱が太さいっぱいで
-- 透明度 0.4、芯が太さの 0.4 倍で、柱 1 本が操作キャラの体を隠した）。外の柱は太さを HASHIRA_SOTO 倍に細くして大きく透かし、
-- 明るいのは細い芯だけにする。明かりも弱める。判定には関係しない
local HASHIRA_SOTO = 0.72
local HASHIRA_SOTO_TOUMEI = 0.82
local HASHIRA_SHIN = 0.2
local HASHIRA_AKARI = 0.8
-- カメラから見て操作キャラの手前に重なる柱（dogu.temaeOf）は、さらに透かす。重なりきった時の外の柱と芯の透明度と、
-- 重なりを見る幅に足す体の幅の半分。締めの火の粉と煙も、手前に重なる時は減らす（HASHIRA_TEMAE_KONA は残す割合）
local HASHIRA_TEMAE_SOTO = 0.96
local HASHIRA_TEMAE_SHIN = 0.78
local HASHIRA_TEMAE_KARADA = 1.6
local HASHIRA_TEMAE_KONA = 0.25

-- 火柱を立てる。TATSU 秒で立ち上がり、揺らぎながら細って Nokori 秒で消える。akari なら芯に明かりを付ける
local function hibashira(dogu: Dogu, def: Def, list: { Hashira }, akari: boolean)
	local iro = dogu.iroOf(def.Iro)
	local items: { { soto: Part, shin: Part, hashira: Hashira } } = {}
	local saigo = 0
	for index, hashira in list do
		local soto = dogu.buhin(Vector3.new(0.2, hashira.futosa * HASHIRA_SOTO, hashira.futosa * HASHIRA_SOTO), iro, 1)
		soto.Shape = Enum.PartType.Cylinder
		local shin = dogu.buhin(Vector3.new(0.2, hashira.futosa * HASHIRA_SHIN, hashira.futosa * HASHIRA_SHIN), SHIN, 1)
		shin.Shape = Enum.PartType.Cylinder
		if akari then
			local light = Instance.new("PointLight")
			light.Color = iro
			light.Range = 12
			light.Brightness = HASHIRA_AKARI
			light.Parent = shin
		end
		items[index] = { soto = soto, shin = shin, hashira = hashira }
		saigo = math.max(saigo, hashira.okure)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = saigo + TATSU + def.Nokori,
		koshin = function(t: number)
			for index, item in items do
				local u = t - item.hashira.okure
				if u < 0 then
					continue
				end
				local nobi = math.clamp(u / TATSU, 0, 1)
				local kosa = 1 - math.clamp((u - TATSU) / def.Nokori, 0, 1)
				local takasa = math.max(item.hashira.takasa * (1 - (1 - nobi) ^ 2), 0.2)
				local futosa = item.hashira.futosa * (0.4 + 0.6 * kosa) * (1 + 0.1 * math.sin(u * 42 + index * 2.1))
				local ichi = item.hashira.ichi
				item.soto.Size = Vector3.new(takasa, futosa * HASHIRA_SOTO, futosa * HASHIRA_SOTO)
				item.soto.CFrame = CFrame.new(ichi + Vector3.new(0, takasa / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				local temae = dogu.temaeOf(ichi, item.hashira.futosa * HASHIRA_SOTO / 2 + HASHIRA_TEMAE_KARADA)
				local sotoToumei = HASHIRA_SOTO_TOUMEI + (HASHIRA_TEMAE_SOTO - HASHIRA_SOTO_TOUMEI) * temae
				item.soto.Transparency = dogu.toumeiOf(sotoToumei, kosa)
				local shinTakasa = takasa * 0.9
				item.shin.Size = Vector3.new(shinTakasa, futosa * HASHIRA_SHIN, futosa * HASHIRA_SHIN)
				item.shin.CFrame = CFrame.new(ichi + Vector3.new(0, shinTakasa / 2, 0))
					* CFrame.Angles(0, 0, math.pi / 2)
				item.shin.Transparency = dogu.toumeiOf(0.05 + (HASHIRA_TEMAE_SHIN - 0.05) * temae, kosa)
			end
		end,
		kesu = function()
			for _, item in items do
				item.soto:Destroy()
				item.shin:Destroy()
			end
		end,
	})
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

-- 地面の細い線を、moto から向き muki へ、距離 kara から made まで置く
local function senWoOku(
	sen: Part,
	moto: Vector3,
	muki: Vector3,
	kara: number,
	made: number,
	futosa: number,
	toumei: number
)
	local nagasa = math.max(made - kara, 0.05)
	local naka = moto + muki * (kara + nagasa / 2)
	sen.Size = Vector3.new(futosa, 0.1, nagasa)
	sen.CFrame = CFrame.lookAt(naka, naka + muki)
	sen.Transparency = toumei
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
	fudaWoTobasu(dogu, def, moto, muki, 0, nagasa, hayasa, FUDA_SAGARI, dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2), hi)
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
	-- 溜めの後半（札を地面に貼ってから）: 貼った札と、札から帯の先まで伸びる細い朱の筋、筋の先を走る狐火の種
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local yobi = bamen.timeline.Startup
		local haru = yobi * HARU
		local todoku = bamen.hankei
		local iro = dogu.iroOf(def.Iro)
		local fuda = fudaWoTsukuru(dogu, KAMI, SHU, 1.15)
		local sen = dogu.buhin(Vector3.new(0.24, 0.1, 0.1), SHU, 1)
		local tane = dogu.buhin(Vector3.new(0.7, 0.7, 0.7), iro, 1)
		tane.Shape = Enum.PartType.Ball
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			if t < haru then
				return
			end
			local here = root.Position
			local muki = mukiOf(root)
			local moto = Vector3.new(here.X, ashimoto + UKI, here.Z)
			-- 当たりの後は、札が燃えて消え、筋も薄れる
			local ato = math.max(t - yobi, 0)
			local kosa = 1 - math.clamp(ato / def.Nokori, 0, 1)
			local fudaIchi = moto + muki * HARU_MAE
			fuda.kami.Color = KAMI:Lerp(iro, math.clamp(ato / 0.12, 0, 1))
			fudaWoOku(fuda, CFrame.lookAt(fudaIchi, fudaIchi + muki), dogu.toumeiOf(0, kosa))
			local nobi = math.clamp((t - haru) / math.max(yobi - haru, 0.01), 0, 1)
			local kara = HARU_MAE + 1.2
			local saki = kara + math.max(todoku - 0.4 - kara, 0) * nobi
			local matataki = 0.75 + 0.25 * math.sin(t * 34)
			senWoOku(sen, moto, muki, kara, saki, 0.24, dogu.toumeiOf(0.15, kosa * matataki))
			tane.Position = moto + muki * saki + Vector3.new(0, 0.4, 0)
			tane.Transparency = if ato > 0 then 1 else dogu.toumeiOf(0.05, matataki)
		end
		table.insert(bamen.jotai.kesu, function()
			fudaWoKesu(fuda)
			sen:Destroy()
			tane:Destroy()
		end)
	end,
	-- 当たり: 筋の上を、手前から奥へ火柱が走る（Nobi 秒で帯の先まで）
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
		hibashira(dogu, def, list, true)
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
	-- 溜めの間: 頭の上に Kazu 枚の護符が扇に並び、前の扇の地面に細い火の線が Kazu 本、体から判定の半径まで伸びる
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local yobi = bamen.timeline.Startup
		local hankei = bamen.hankei
		local kaku = ogiKakuOf(bamen)
		local mai = math.clamp(math.floor(def.Kazu), 1, 9)
		local items: { { fuda: Fuda, sen: Part, yaw: number, deru: number } } = {}
		for index = 1, mai do
			items[index] = {
				fuda = fudaWoTsukuru(dogu, dogu.iroOf(def.Iro2), SHU, 0.9),
				sen = dogu.buhin(Vector3.new(0.22, 0.1, 0.1), SHU, 1),
				yaw = ogiNoYaw(kaku, mai, index),
				-- 1 枚ずつ、扇を広げる向き（右から左）へ出す
				deru = yobi * (0.28 + 0.24 * (if mai > 1 then (mai - index) / (mai - 1) else 0)),
			}
		end
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			local mae = mukiOf(root)
			local ato = math.max(t - yobi, 0)
			-- 当たりの後、線は 0.2 秒で薄れる（火は atari が線の上に立てる）
			local kosa = 1 - math.clamp(ato / 0.2, 0, 1)
			local matataki = 0.8 + 0.2 * math.sin(t * 30)
			for index, item in items do
				local u = t - item.deru
				if u < 0 then
					continue
				end
				local muki = mawasu(mae, item.yaw)
				-- 護符は頭の上へ浮き上がって並ぶ（面を前へ向けて立てる）。当たりで飛ぶ札と入れ替わる
				local agari = 1 - (1 - math.clamp(u / 0.15, 0, 1)) ^ 2
				local takasa = ashimoto + OGI_TAKASA - 1.4 * (1 - agari) + 0.12 * math.sin(t * 5 + index)
				local ichi = Vector3.new(here.X, takasa, here.Z) + muki * OGI_KYORI
				fudaWoOku(
					item.fuda,
					CFrame.fromMatrix(ichi, muki:Cross(UP), muki, UP),
					if ato > 0 then 1 else dogu.toumeiOf(0, agari)
				)
				local nobi = math.clamp(u / math.max(yobi * 0.4, 0.01), 0, 1)
				local saki = OGI_KYORI + (hankei * 0.96 - OGI_KYORI) * (1 - (1 - nobi) ^ 2)
				senWoOku(
					item.sen,
					Vector3.new(here.X, ashimoto + UKI, here.Z),
					muki,
					OGI_KYORI,
					saki,
					0.22,
					dogu.toumeiOf(0.2, kosa * matataki)
				)
			end
		end
		table.insert(bamen.jotai.kesu, function()
			for _, item in items do
				fudaWoKesu(item.fuda)
				item.sen:Destroy()
			end
		end)
	end,
	-- 当たり: 護符が線に沿って判定の半径まで飛び（Nobi 秒）、通った線の上に火が燃え上がる。扇の地面を火の弧が走る
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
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
		local list: { Hashira } = {}
		for index = 1, mai do
			local muki = mawasu(mae, ogiNoYaw(kaku, mai, index))
			fudaWoTobasu(dogu, def, moto, muki, OGI_KYORI, made, hayasa, 1.4, dogu.iroOf(def.Iro2), SHU, iro)
			for dan, wariai in { 0.32, 0.6, 0.88 } do
				table.insert(list, {
					ichi = jimen + muki * (hankei * wariai),
					futosa = 1.3,
					takasa = 4 + 1.6 * dan,
					okure = def.Nobi * wariai,
				})
			end
		end
		hibashira(dogu, def, list, false)
		local base = CFrame.lookAt(jimen + Vector3.new(0, UKI, 0), jimen + Vector3.new(0, UKI, 0) + mae)
		ogiNoNami(dogu, def, base, hankei, math.rad(kaku), iro, 0.5)
		dogu.chirasu(jimen + mae * (hankei * 0.5) + Vector3.new(0, 3.5, 0), dogu.KIRAMEKI, iro, 30, 1, hankei * 0.7)
		dogu.shime(def, here, hankei)
	end,
}

-- 九尾: 尾 1 本（節 3 つと白い先）。kaku は扇の中の向き（度。真上が 0、体の右が正）、deru は開き始める秒、furu は振り下ろす判定の時刻
type O = { fushi: { Part }, saki: Part, kaku: number, deru: number, furu: number, ban: number }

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

Uka.UkaKyubi = {
	-- 溜めの間: 背に尾が真ん中から外へ 1 本ずつ開く。当たりの少し前から、その回の組の尾が前へ振り下ろされて消える
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local yobi = bamen.timeline.Startup
		local toki: { number } = {}
		for index, hit in ActionState.hits(bamen.timeline) do
			toki[index] = hit.at
		end
		local kai = math.max(#toki, 1)
		local kazu = math.clamp(math.floor(def.Kazu), 1, 12)
		local iro = dogu.iroOf(def.Iro)
		local iro2 = dogu.iroOf(def.Iro2)
		local fushiIro = { iro, iro:Lerp(iro2, 0.5), iro2 }
		local naka = (kazu + 1) / 2
		local oList: { O } = {}
		for j = 1, kazu do
			-- 開く順: 真ん中 → 右隣 → 左隣 → …（1 本ずつ）
			local hanare = math.abs(j - naka)
			local jun = math.max(hanare * 2 - (if j < naka then 1 else 0), 0)
			local fushi: { Part } = {}
			for index = 1, 3 do
				fushi[index] = dogu.buhin(Vector3.new(O_FUTOSA[index], 0.45, 1), fushiIro[index], 1)
			end
			local saki = dogu.buhin(Vector3.new(0.9, 0.9, 0.9), SHIN, 1)
			saki.Shape = Enum.PartType.Ball
			local ban = kumiOf(j, kazu, kai)
			oList[j] = {
				fushi = fushi,
				saki = saki,
				kaku = if kazu > 1 then O_HIRAKI * (1 - 2 * (j - 1) / (kazu - 1)) else 0,
				deru = O_HAJIME + math.max(yobi - O_HAJIME - O_AKI, 0) * (if kazu > 1 then jun / (kazu - 1) else 0),
				furu = toki[ban] or yobi,
				ban = ban,
			}
		end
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
		local owari = toki[#toki] or yobi
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			local mae = mukiOf(root)
			local migi = mae:Cross(UP)
			local ne = Vector3.new(here.X, ashimoto + O_NE, here.Z) - mae * 0.7
			hinoko.Position = ne
			emitter.Enabled = t >= O_HAJIME and t <= owari
			-- 振り下ろす先（前・少し上）
			local saki = (mae + UP * 0.25).Unit
			for j, o in oList do
				local nobi = math.clamp((t - o.deru) / O_NOBIRU, 0, 1)
				local furi = math.clamp((t - (o.furu - O_FURU_MAE)) / O_FURU, 0, 1)
				if nobi <= 0 or furi >= 1 then
					for _, part in o.fushi do
						part.Transparency = 1
					end
					o.saki.Transparency = 1
					continue
				end
				-- 開いた尾は、ゆっくり揺れる
				local a = math.rad(o.kaku) + math.rad(5) * math.sin(t * 3.2 + j * 1.7)
				local hiraku = migi * math.sin(a) + UP * math.cos(a)
				-- 振り下ろす尾は、いったん頭の上へ立ってから前へ倒れる（体の横を通さない）。倒れる先は、開いていた側へ少し振る
				local ue = (UP + hiraku * 0.35).Unit
				local mukau = (saki + migi * (math.sin(math.rad(o.kaku)) * 0.35)).Unit
				local awase = if furi < 0.45 then hiraku:Lerp(ue, furi / 0.45) else ue:Lerp(mukau, (furi - 0.45) / 0.55)
				local muki = if awase.Magnitude > 0.01 then awase.Unit else saki
				local nagasa = O_NAGASA * (1 - (1 - nobi) ^ 2) * (1 + 0.45 * furi)
				local fukurami = 1.3 * (1 - furi)
				local kosa = nobi * (1 - math.clamp((furi - 0.55) / 0.45, 0, 1))
				local toumei = dogu.toumeiOf(0.12, kosa)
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
		end
		table.insert(bamen.jotai.kesu, function()
			for _, o in oList do
				dogu.kesuAll(o.fushi)
				o.saki:Destroy()
			end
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
		hibashira(dogu, def, list, true)
		local base = CFrame.lookAt(jimen + Vector3.new(0, UKI, 0), jimen + Vector3.new(0, UKI, 0) + mae)
		ogiNoNami(dogu, def, base, hankei, math.rad(kaku), iro, if saigo then 0.9 else 0.5)
		if saigo then
			local naka = jimen + mae * (hankei * 0.55) + Vector3.new(0, 4, 0)
			-- 締めの火の粉と煙は、操作キャラの手前に重なる時は減らす（体を隠さない。#307）
			local nokosu = 1 - (1 - HASHIRA_TEMAE_KONA) * dogu.temaeOf(naka, 4.6 / 2 + HASHIRA_TEMAE_KARADA)
			dogu.chirasu(naka, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), math.round(40 * nokosu), 1.2, hankei * 0.7)
			dogu.chirasu(naka, dogu.KEMURI, iro, math.round(14 * nokosu), 4, hankei * 0.3)
			dogu.shime(def, here, hankei)
		else
			dogu.chirasu(list[1].ichi + Vector3.new(0, 3, 0), dogu.KIRAMEKI, iro, 14, 0.9, 8)
		end
	end,
}

return Uka
