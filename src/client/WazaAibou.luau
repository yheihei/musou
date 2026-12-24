--!strict
-- 操作キャラクターの相棒（Otomo）が技で動いて当たる見た目（Config の WazaMitame 節の種類 Ikimono のうち、E が相棒のメッシュの名前の層。
-- #600 のネムのピヨチとウサピ、#601 のシャオランのリーリー）。層ごとに毎フレーム Otomo.tanomu で居場所を頼み、終われば体の横へ戻る。
--
-- - 動き（so.Ugoki）は 6 つ。Tobu は今いる所から Kara の向きの Hankei まで体当たりする。Noboru は前の地面の Zenpo へ下りてから、Hankei へ
--   寄りながら Agari まで跳ね上がる。Mawaru は体の周りの半径 Hankei を、頭を体の側へ向けて Kara から Made まで振り回される。
--   Korogaru は掌の前の Zenpo に寄ってから、地面を一定の速さで Hankei まで転がる（前の端が直線の判定の先に合う）。
--   Otosu は体の上の Agari まで上がり、前の Hankei へ落ちて尻もちをつく。
--   Haneru は Korogaru と同じに転がり、So の Haneru の所で潰れて溜めてから跳ね上がり、宙で別の姿に開いて腹から落ちる。小さく戻って立ち、
--   そこから走って戻る（1 匹がずっとつながって動く。奥へ行った玉と別に手元から出すと、2 匹いるように見える。本人 2026-12-24）
-- - Korogaru・Otosu・Haneru は、当たりの時刻に着くよう Hayame だけ早く始める。どれも Nobi に Hayame の分を含む
-- - 大きさは HabaKara から Fukuramu 秒で Haba になる。Kie があれば、終わりの Kie 秒で煙と一緒に元の大きさへ縮んでから戻る（大きいまま
--   戻ると、体と正面の敵を隠す）
-- - Tsuchi があれば土けむりを出す。Yoko は土けむりの横の幅で、判定の幅が相棒より広い技の両脇を埋める

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ArashiDogu = require(script.Parent.ArashiDogu)
local KameraYureController = require(script.Parent.Controllers.KameraYureController)
local Otomo = require(script.Parent.Otomo)
local WazaEgakuDogu = require(script.Parent.WazaEgakuDogu)
local WazaSaka = require(script.Parent.WazaSaka)

type So = Config.WazaMitameSoDef

local WazaAibou = {}

-- 層の高さ・体からの始まりの既定（WazaIkimono と同じ）
local TAKASA = 3
local HAJIME = 1.4
-- 体当たりの、頭から突っ込む傾き（度）
local TSUKKOMI = 32
-- 相棒のメッシュの、高さに対する厚みの半分（倒れて寝た時の高さ）
local ATSUMI = 0.26
-- 跳ね上がる・落ちる間の伸びと、着いた時の潰れ（高さの割合）、潰れの揺れが収まる速さと揺れの速さ
local NOBIRU = 0.18
local TSUBURERU = 0.34
local TSUBURE_OSAMARU = 7
local TSUBURE_HAYASA = 21
-- 放り上げる間（着くまでの秒に対して）
local AGARU_WARIAI = 0.45
-- 転がり終えてから惰性で進む長さ（スタッド）
local DASEI = 2.5
-- 跳ねる: 踏み切る前に潰れて溜める秒と潰れ、落ちるまでの間のうち昇る割合と止まる割合、昇る間に開く所（0〜1）、開いた時の縮み、
-- 宙で回る数、頂点での前のめり（度）、小さく戻る時に跳ねる高さ（元の高さに対して）、頂点で頭を収める画面の上端（画面の高さに対して）、
-- それでも足の下に残す隙間（体の高さに対して。跳んだと分かる高さ）
local TAME_BYO = 0.09
local TAME_TSUBURERU = 0.4
local HANERU_NOBORU = 0.47
local HANERU_TOMARU = 0.17
local HANERU_HIRAKU = 0.36
local HANERU_HIRAKU_MOTO = 0.72
local HANERU_MAWARU = 1
local HANERU_MAENOMERI = 22
local HANERU_MODORU = 1.2
local HANERU_GAMEN = 0.13
local HANERU_SUKIMA = 0.2
-- 煙（出る時と消える時）の数・大きさ（相棒の高さに対して）・速さ
local KEMURI = 7
local KEMURI_OKISA = 0.55
local KEMURI_HAYASA = 7
-- 土けむり: 1 列の間隔（スタッド）・幅の中の並びの間隔・同時に置ける所の数・着いた時に輪に並べる数・消えるまでの秒・土くれの割合
local TSUCHI_KIZAMI = 4
local TSUCHI_YOKO = 5
local TSUCHI_IKE = 12
local TSUCHI_WA = 10
local TSUCHI_BYO = 0.6
local TSUCHI_KURE = 0.5
local TSUCHI_OKISA = 3.4

-- 煙と一緒に元の大きさ moto へ縮めた、t 秒の高さ
local function chijimuOf(so: So, t: number, okisa: number, moto: number): number
	local kie = so.Kie
	if not kie then
		return okisa
	end
	local u = math.clamp((t - (so.Nobi + so.Nokori - kie)) / kie, 0, 1)
	return okisa + (math.min(moto, okisa) - okisa) * u * u
end

-- 土けむりを出す口。hitotsu は 1 か所、retsu は前の離れ mae の所に幅 Yoko で 1 列。koshin を毎フレーム呼び、終わったら kesu
type Tsuchi = {
	hitotsu: (ichi: Vector3, muki: Vector3, kazu: number) -> (),
	retsu: (naka: Vector3, muki: Vector3, migi: Vector3) -> (),
	koshin: () -> (),
	kesu: () -> (),
}
local function tsuchiOf(so: So): Tsuchi?
	local koi = so.Tsuchi
	if not koi then
		return nil
	end
	local iro = WazaEgakuDogu.dogu.iroOf(so.Iro or { 222, 202, 164 })
	local dai = WazaEgakuDogu.dai("WazaAibouTsuchi")
	local ike = WazaEgakuDogu.ike(dai, TSUCHI_IKE, {
		kemuri = {
			atai = {
				Color = ColorSequence.new(iro),
				Size = WazaEgakuDogu.narabi({
					{ 0, TSUCHI_OKISA * 0.45 },
					{ 0.3, TSUCHI_OKISA },
					{ 1, TSUCHI_OKISA * 1.3 },
				}),
				Transparency = WazaEgakuDogu.narabi({ { 0, 0.15 }, { 0.45, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(TSUCHI_BYO * 0.7, TSUCHI_BYO),
				Speed = NumberRange.new(5, 11),
				Drag = 4,
				Rotation = NumberRange.new(-180, 180),
				SpreadAngle = Vector2.new(26, 26),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.BAKUEN,
		},
		kure = {
			atai = {
				Color = ColorSequence.new(iro),
				Size = NumberSequence.new(TSUCHI_OKISA * 0.5, TSUCHI_OKISA * 0.3),
				Transparency = WazaEgakuDogu.narabi({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }),
				Lifetime = NumberRange.new(TSUCHI_BYO * 0.6, TSUCHI_BYO),
				Speed = NumberRange.new(14, 22),
				Acceleration = Vector3.new(0, -60, 0),
				Rotation = NumberRange.new(-180, 180),
				SpreadAngle = Vector2.new(30, 30),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.TSUCHI,
		},
	})
	local function hitotsu(ichi: Vector3, muki: Vector3, kazu: number)
		WazaEgakuDogu.utsu(ike, "kemuri", ichi, muki, koi * kazu)
		WazaEgakuDogu.utsu(ike, "kure", ichi, Vector3.yAxis, koi * kazu * TSUCHI_KURE)
	end
	return {
		hitotsu = hitotsu,
		retsu = function(naka: Vector3, muki: Vector3, migi: Vector3)
			local haba = so.Yoko or 0
			local kazu = math.max(math.ceil(haba / TSUCHI_YOKO), 1)
			for ban = 1, kazu do
				local yoko = if kazu > 1 then haba * ((ban - 1) / (kazu - 1) - 0.5) * 0.9 else 0
				hitotsu(naka + migi * yoko, (Vector3.yAxis + muki * 0.4).Unit, 1)
			end
		end,
		koshin = function()
			WazaEgakuDogu.susumeru(ike)
		end,
		kesu = function()
			task.delay(TSUCHI_BYO, dai.Destroy, dai)
		end,
	}
end

-- 1 回の動きに渡す物。jimen は水平の位置から地面の高さ、michi は前の離れから地面の高さ（どちらも世界の Y）
type Ba = {
	so: So,
	base: CFrame,
	root: BasePart,
	moto: Vector3,
	jimen: (ichi: Vector3) -> number,
	michi: (zenpo: number) -> number,
	tsuchi: Tsuchi?,
	-- 縮む前の、t 秒の高さ（HabaKara から Haba まで）と、相棒のふだんの高さ
	okisaOf: (t: number) -> number,
	futsu: number,
	-- 技を出した本人の画面か
	jibun: boolean,
	-- 着いた時（技を出した本人の画面を揺らし、周りへ土けむりを輪に出す）と、踏み切る時（土けむりだけ）
	tsuku: (ichi: Vector3, hankei: number) -> (),
	keru: (ichi: Vector3, hankei: number) -> (),
}
-- t 秒の、今の高さ okisa の相棒の置き方と、形の潰れ。別の姿・大きさで描く時は、そのメッシュの名前と高さも返す
type Ugoki = (t: number, okisa: number) -> (CFrame, Vector3, string?, number?)

local FUTSU = Vector3.one
-- 高さを wariai 倍にし、かさを保つように横を太くした形
local function katachiOf(wariai: number): Vector3
	local yoko = 1 / math.sqrt(wariai)
	return Vector3.new(yoko, wariai, yoko)
end
-- 着いてから t 秒の、高さの割合（潰れてから伸び縮みして戻る）
local function tsubureOf(t: number): number
	return 1 - TSUBURERU * math.exp(-TSUBURE_OSAMARU * t) * math.cos(TSUBURE_HAYASA * t)
end

local function noboru(ba: Ba): Ugoki
	local so, base = ba.so, ba.base
	local mae = so.Hayame or 0
	local kara, made = so.Zenpo or HAJIME, so.Hankei or 8
	local deta = false
	return function(t: number, okisa: number)
		local moto = base.Position + base.LookVector * kara
		moto = Vector3.new(moto.X, ba.michi(kara) + okisa / 2, moto.Z)
		if t < mae then
			local ichi = ba.moto:Lerp(moto, (t / mae) ^ 2)
			return CFrame.lookAt(ichi, ichi + base.LookVector), FUTSU
		end
		if not deta then
			deta = true
			ba.tsuku(moto - Vector3.yAxis * okisa / 2, 1.5)
		end
		local u = math.clamp((t - mae) / math.max(so.Nobi - mae, 0.01), 0, 1)
		local p = 1 - (1 - u) ^ 2
		local ichi = moto + base.LookVector * (made - kara) * p + Vector3.yAxis * (so.Agari or 6) * p
		return CFrame.lookAt(ichi, ichi + base.LookVector) * CFrame.Angles(math.rad(so.Kaku or 0) * p, 0, 0),
			katachiOf(1 + NOBIRU * math.sin(math.pi * u))
	end
end

local function mawaru(ba: Ba): Ugoki
	local so, base = ba.so, ba.base
	local takasa = base.Position.Y - ba.root.Position.Y
	local kara, made = so.Kara or 0, so.Made or 360
	return function(t: number, _okisa: number)
		local p = math.min(t / so.Nobi, 1)
		local muki = WazaEgakuDogu.katamukeru(base.LookVector, math.rad(kara + (made - kara) * p), 0)
		local hankei = (so.Hankei or 6) * (0.4 + 0.6 * math.min(p * 3, 1))
		local naka = Vector3.new(ba.root.Position.X, ba.root.Position.Y + takasa, ba.root.Position.Z)
		if ba.tsuchi and p < 1 then
			local ichi = naka + muki * (hankei + 2)
			ba.tsuchi.hitotsu(Vector3.new(ichi.X, ba.jimen(ichi), ichi.Z), (muki + Vector3.yAxis * 0.4).Unit, 0.5)
		end
		-- 頭（Y 軸）を体の側に、顔（前）を上に向ける
		return CFrame.fromMatrix(naka + muki * hankei, muki:Cross(Vector3.yAxis), -muki, -Vector3.yAxis), FUTSU
	end
end

-- 毎秒 hayasa で転がす。体は前の端が tomaru に着いたら止まり、土けむりは判定と一緒に Hankei まで走る。kakuBai は回る量の倍率
local function korogaruOf(ba: Ba, hayasa: number, tomaru: number, kakuBai: number): Ugoki
	local so, base = ba.so, ba.base
	local mae = so.Hayame or 0
	local hankei = so.Hankei or 8
	local hajime = so.Zenpo or HAJIME
	local kaku, mukashi, tsugi = 0, hajime, 0
	local function okuOf(zenpo: number, okisa: number): Vector3
		local ichi = base.Position + base.LookVector * zenpo
		return Vector3.new(ichi.X, ba.michi(zenpo) + okisa / 2, ichi.Z)
	end
	return function(t: number, okisa: number)
		if t < mae then
			local p = t / mae
			kaku = -math.pi * 2 * p
			local ichi = ba.moto:Lerp(okuOf(hajime, okisa), 1 - (1 - p) ^ 2)
			return CFrame.lookAt(ichi, ichi + base.LookVector) * CFrame.Angles(kaku, 0, 0), FUTSU
		end
		-- 前の端が、判定の先に合う
		local saki = hayasa * (t - mae)
		local ato = math.clamp((t - so.Nobi) / math.max(so.Nokori, 0.01), 0, 1)
		local zenpo = math.max(math.min(saki, tomaru) - okisa / 2, hajime) + DASEI * (1 - (1 - ato) ^ 2)
		kaku -= (zenpo - mukashi) / (okisa / 2) * kakuBai
		mukashi = zenpo
		if ba.tsuchi then
			while tsugi <= math.min(saki, hankei) do
				local ichi = okuOf(tsugi, 0)
				ba.tsuchi.retsu(ichi, base.LookVector, base.RightVector)
				tsugi += TSUCHI_KIZAMI
			end
		end
		local ichi = okuOf(zenpo, okisa)
		return CFrame.lookAt(ichi, ichi + base.LookVector) * CFrame.Angles(kaku, 0, 0), FUTSU
	end
end

local function korogaru(ba: Ba): Ugoki
	local so = ba.so
	local hankei = so.Hankei or 8
	return korogaruOf(ba, hankei / math.max(so.Nobi - (so.Hayame or 0), 0.01), hankei, 1)
end

local function haneru(ba: Ba): Ugoki
	local so, base = ba.so, ba.base
	local def = so.Haneru
	if not def then
		return korogaru(ba)
	end
	local mae, hajime = so.Hayame or 0, so.Zenpo or HAJIME
	local fumikiru = mae + def.Fumikiri / def.Hayasa
	local tobu = fumikiru + TAME_BYO
	-- 踏み切る所でちょうど立った向きになるよう、転がる量を合わせる（潰れは部品の縦横にしか付かない）
	local zenbu, mukashi = 0, hajime
	for ban = 0, 120 do
		local t = mae + (fumikiru - mae) * ban / 120
		local okisa = ba.okisaOf(t)
		local zenpo = math.max(def.Hayasa * (t - mae) - okisa / 2, hajime)
		zenbu += (zenpo - mukashi) / (okisa / 2)
		mukashi = zenpo
	end
	local kakuBai = math.max(math.round(zenbu / (2 * math.pi)), 1) * 2 * math.pi / math.max(zenbu, 0.01)
	local korogari = korogaruOf(ba, def.Hayasa, def.Fumikiri, kakuBai)

	local tama = ba.okisaOf(fumikiru)
	local function okuOf(zenpo: number, ue: number): Vector3
		local ichi = base.Position + base.LookVector * zenpo
		return Vector3.new(ichi.X, ba.michi(zenpo) + ue, ichi.Z)
	end
	local moto = okuOf(def.Fumikiri - tama / 2, tama / 2)
	-- 頂点。技を出した本人の画面では、登り坂やカメラの傾きで顔が画面の上へ切れないように、頭が収まる高さまで下げる
	local function choutenOf(): Vector3
		local jimen = okuOf((def.Fumikiri - tama / 2 + def.Ochiru) / 2, 0)
		local takasa = def.Agari
		if ba.jibun then
			local kamera = workspace.CurrentCamera
			local sen = kamera:ViewportPointToRay(kamera.ViewportSize.X / 2, kamera.ViewportSize.Y * HANERU_GAMEN)
			local yoko = Vector3.new(sen.Direction.X, 0, sen.Direction.Z).Magnitude
			local sa = jimen - sen.Origin
			local atama = sen.Origin.Y + sen.Direction.Y / math.max(yoko, 0.01) * Vector3.new(sa.X, 0, sa.Z).Magnitude
			local shita = def.Haba * (0.5 + HANERU_SUKIMA)
			takasa = math.clamp(atama - jimen.Y - def.Haba / 2, math.min(shita, takasa), takasa)
		end
		return jimen + Vector3.yAxis * takasa
	end
	local ue = Vector3.zero
	local nekase = def.Haba * ATSUMI
	local ochiru = okuOf(def.Ochiru, nekase)
	-- 寝た体を坂に沿わせる
	local saka = math.atan2(ba.michi(def.Ochiru + def.Haba / 2) - ba.michi(def.Ochiru - def.Haba / 2), def.Haba)
	local muki, maenomeri = math.rad(so.Muki or 0), math.rad(HANERU_MAENOMERI)
	local tatsu = CFrame.lookAt(Vector3.zero, base.LookVector)
	local function okiba(ichi: Vector3, yaw: number, pitch: number, neru: number): CFrame
		return CFrame.new(ichi) * tatsu * CFrame.Angles(saka * neru, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	end
	local tonda, tsuita, tsugi = false, false, 0
	return function(t: number, okisa: number)
		local cf = korogari(t, okisa)
		if t < fumikiru then
			return cf, FUTSU
		elseif t < tobu then
			local p = (t - fumikiru) / TAME_BYO
			local wariai = 1 - TAME_TSUBURERU * math.sin(math.pi / 2 * p)
			return okiba(moto - Vector3.yAxis * tama * (1 - wariai) / 2, 0, 0, 0), katachiOf(wariai)
		end
		if not tonda then
			tonda = true
			ue = choutenOf()
			ba.keru(moto - Vector3.yAxis * tama / 2, tama * 0.4)
		end
		local u = math.clamp((t - tobu) / math.max(so.Nobi - tobu, 0.01), 0, 1)
		if u < HANERU_NOBORU + HANERU_TOMARU then
			local p = math.min(u / HANERU_NOBORU, 1)
			local e = 1 - (1 - p) ^ 2
			local ichi = moto:Lerp(ue, e)
			local cfUe = okiba(ichi, muki * e, -(2 * math.pi * HANERU_MAWARU + maenomeri) * e, 0)
			if p < HANERU_HIRAKU then
				return cfUe, katachiOf(1 + NOBIRU * math.sin(math.pi / 2 * p / HANERU_HIRAKU)), nil, tama
			end
			-- 縮んだ形から、行き過ぎて大の字に開く
			local h = (p - HANERU_HIRAKU) / (1 - HANERU_HIRAKU)
			local wariai = HANERU_HIRAKU_MOTO + (1 - HANERU_HIRAKU_MOTO) * h + NOBIRU * math.sin(math.pi * h)
			return cfUe, katachiOf(wariai), def.E, tama + (def.Haba - tama) * h * h
		end
		local modoru = so.Nobi + so.Nokori - (so.Kie or 0)
		if t < modoru then
			-- だんだん速く、腹を下にして落ちる
			local p = (u - HANERU_NOBORU - HANERU_TOMARU) / (1 - HANERU_NOBORU - HANERU_TOMARU)
			local atsumi = 1 + NOBIRU * p
			if u >= 1 then
				atsumi = tsubureOf(t - so.Nobi)
				if not tsuita then
					tsuita = true
					ba.tsuku(okuOf(def.Ochiru, 0), def.Haba * 0.5)
				end
				-- 落ちた所から、手前と奥へ土けむりが走る
				local saki = def.Nami * (t - so.Nobi)
				while ba.tsuchi and tsugi <= saki and tsugi <= math.max(def.Ochiru, (so.Hankei or 8) - def.Ochiru) do
					for _, zenpo in { def.Ochiru + tsugi, def.Ochiru - tsugi } do
						if zenpo > hajime and zenpo <= (so.Hankei or 8) then
							ba.tsuchi.retsu(okuOf(zenpo, 0), base.LookVector, base.RightVector)
						end
					end
					tsugi += TSUCHI_KIZAMI
				end
			end
			local yoko = 1 / math.sqrt(atsumi)
			local ichi = ue:Lerp(ochiru + Vector3.yAxis * nekase * (atsumi - 1), p ^ 2.4)
			return okiba(ichi, muki, -maenomeri - (math.pi / 2 - maenomeri) * math.min(p * 1.15, 1) ^ 1.5, p),
				if u >= 1 then Vector3.new(yoko, yoko, atsumi) else katachiOf(atsumi),
				def.E,
				def.Haba
		end
		-- 煙と一緒に縮みながら起き、手前を向いて立つ（ここから走って戻る）
		local p = math.clamp((t - modoru) / math.max(so.Kie or 0, 0.01), 0, 1)
		local ima = def.Haba + (ba.futsu - def.Haba) * (1 - (1 - p) ^ 2)
		local takasa = ima * (ATSUMI + (0.5 - ATSUMI) * p) + ba.futsu * HANERU_MODORU * math.sin(math.pi * p)
		return okiba(okuOf(def.Ochiru, takasa), muki + (math.pi - muki) * p, -math.pi / 2 * (1 - p), 1 - p),
			FUTSU,
			def.E,
			ima
	end
end

local function otosu(ba: Ba): Ugoki
	local so, base = ba.so, ba.base
	local tsuita = false
	local ochiru = base.Position + base.LookVector * (so.Hankei or 8)
	ochiru = Vector3.new(ochiru.X, ba.michi(so.Hankei or 8), ochiru.Z)
	local ue = base.Position + base.LookVector * (so.Hankei or 8) * 0.7 + Vector3.yAxis * (so.Agari or 14)
	local muki = WazaEgakuDogu.katamukeru(base.LookVector, math.rad(so.Muki or 0), 0)
	return function(t: number, okisa: number)
		local u = t / so.Nobi
		if u < AGARU_WARIAI then
			local p = u / AGARU_WARIAI
			local ichi = ba.moto:Lerp(ue, 1 - (1 - p) ^ 2)
			return CFrame.lookAt(ichi, ichi + muki) * CFrame.Angles(-math.pi * 2 * p, 0, 0), FUTSU
		end
		local wariai = 1 + NOBIRU
		if u >= 1 then
			wariai = tsubureOf(t - so.Nobi)
			if not tsuita then
				tsuita = true
				ba.tsuku(ochiru, okisa * 0.6)
			end
		end
		local p = math.min((u - AGARU_WARIAI) / (1 - AGARU_WARIAI), 1)
		local ichi = ue:Lerp(ochiru + Vector3.yAxis * okisa * wariai / 2, p * p)
		return CFrame.lookAt(ichi, ichi + muki), katachiOf(wariai)
	end
end

local UGOKI: { [string]: (ba: Ba) -> Ugoki } = {
	Noboru = noboru,
	Mawaru = mawaru,
	Korogaru = korogaru,
	Haneru = haneru,
	Otosu = otosu,
}

-- 今いる所 moto から kara の向きの Hankei まで体当たりさせる
local function tobu(so: So, base: CFrame, bamen: WazaEgakuDogu.Bamen, mesh: string, moto: Vector3, momo: Color3)
	local dogu = WazaEgakuDogu.dogu
	local muki = WazaEgakuDogu.katamukeru(base.LookVector, math.rad(so.Kara or 0), 0)
	local saki = base.Position + muki * (so.Hankei or 8)
	saki += Vector3.yAxis * WazaSaka.sakaOf(base, so.Takasa or TAKASA)(saki)
	local agari = so.Agari or 0
	local futsu = Otomo.nagasaOf(bamen.character, mesh)
	local tsuita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = so.Nobi + so.Nokori,
		koshin = function(t: number)
			local u = math.clamp(t / so.Nobi, 0, 1)
			local p = 1 - (1 - u) ^ 2
			local ichi = moto:Lerp(saki, p) + Vector3.yAxis * (agari * math.sin(math.pi * p))
			local cf = CFrame.lookAt(ichi, ichi + muki)
				* CFrame.Angles(-math.rad(TSUKKOMI) * math.sin(math.pi * u), 0, 0)
			Otomo.tanomu(bamen.character, mesh, cf, chijimuOf(so, t, so.Haba or 2, futsu))
			if u >= 1 and not tsuita then
				tsuita = true
				WazaSaka.shibuki(ichi, { momo })
			end
		end,
		kesu = function() end,
	})
end

-- 層 so の相棒を、体 root の今の向きで動かす。base は足もとの上 Takasa に置いた、前へ向く CFrame
function WazaAibou.dasu(so: So, base: CFrame, bamen: WazaEgakuDogu.Bamen, root: BasePart, momo: Color3)
	local character, mesh = bamen.character, so.E :: string
	local moto = Otomo.ichiOf(character, mesh)
	if not moto then
		return
	end
	local tsukuru = UGOKI[so.Ugoki or ""]
	if not tsukuru then
		tobu(so, base, bamen, mesh, moto, momo)
		return
	end
	local dogu = WazaEgakuDogu.dogu
	local takasa = so.Takasa or TAKASA
	local ashimoto = base.Position.Y - takasa
	local saka = WazaSaka.sakaOf(base, takasa)
	local sakamichi = WazaSaka.sakamichiOf(base, saka, so.Hankei or 8)
	local tsuchi = tsuchiOf(so)
	local futsu = Otomo.nagasaOf(character, mesh)
	local haba = so.Haba or 2
	local habaKara, fukuramu = so.HabaKara or haba, so.Fukuramu or 0
	local jibun = character == Players.LocalPlayer.Character
	-- はじめは小さいまま離れ、遠くで大きくなる（手前で大きいと、体と正面の敵を隠す）
	local function okisaOf(t: number): number
		local u = if fukuramu > 0 then math.clamp(t / fukuramu, 0, 1) else 1
		return habaKara + (haba - habaKara) * u * u
	end
	local function tsuchiWa(ichi: Vector3, hankei: number, kazu: number)
		if tsuchi then
			for ban = 1, TSUCHI_WA do
				local muki = WazaEgakuDogu.katamukeru(base.LookVector, 2 * math.pi * ban / TSUCHI_WA, 0)
				tsuchi.hitotsu(ichi + muki * hankei, (muki + Vector3.yAxis * 0.35).Unit, kazu)
			end
		end
	end
	local ugoki = tsukuru({
		so = so,
		base = base,
		root = root,
		moto = moto,
		jimen = function(ichi: Vector3): number
			return ashimoto + saka(ichi)
		end,
		michi = function(zenpo: number): number
			return ashimoto + sakamichi(zenpo)
		end,
		tsuchi = tsuchi,
		okisaOf = okisaOf,
		futsu = futsu,
		jibun = jibun,
		tsuku = function(ichi: Vector3, hankei: number)
			if jibun and so.Yure then
				KameraYureController.kasaneru(so.Yure)
			end
			tsuchiWa(ichi, hankei, 2)
		end,
		keru = function(ichi: Vector3, hankei: number)
			tsuchiWa(ichi, hankei, 1)
		end,
	})
	local function kemuri(ichi: Vector3, okisa: number)
		dogu.chirasu(ichi, dogu.KEMURI, Color3.new(1, 1, 1), KEMURI, okisa * KEMURI_OKISA, KEMURI_HAYASA)
	end
	local kieru = false
	if so.HabaKara then
		kemuri(moto, habaKara)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = so.Nobi + so.Nokori,
		koshin = function(t: number)
			local okisa = chijimuOf(so, t, okisaOf(t), futsu)
			local cf, katachi, betsu, betsuOkisa = ugoki(t, okisa)
			Otomo.tanomu(character, betsu or mesh, cf, betsuOkisa or okisa, katachi)
			if tsuchi then
				tsuchi.koshin()
			end
			if so.Kie and not kieru and t >= so.Nobi + so.Nokori - so.Kie then
				kieru = true
				kemuri(cf.Position, betsuOkisa or haba)
			end
		end,
		kesu = function()
			if tsuchi then
				tsuchi.kesu()
			end
		end,
	})
end

return WazaAibou
