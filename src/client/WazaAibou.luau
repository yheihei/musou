--!strict
-- 操作キャラクターの相棒（Otomo）が技で動いて当たる見た目（Config の WazaMitame 節の種類 Ikimono のうち、E が相棒のメッシュの名前の層。
-- #600 のネムのピヨチとウサピ、#601 のシャオランのリーリー）。層ごとに毎フレーム Otomo.tanomu で居場所を頼み、終われば体の横へ戻る。
--
-- - 動き（so.Ugoki）は 6 つ。Tobu は今いる所から Kara の向きの Hankei まで体当たりする。Noboru は前の地面の Zenpo へ下りてから、Hankei へ
--   寄りながら Agari まで跳ね上がる。Mawaru は体の周りの半径 Hankei を、頭を体の側へ向けて Kara から Made まで振り回される。
--   Korogaru は掌の前の Zenpo に寄ってから、地面を一定の速さで Hankei まで転がる（前の端が直線の判定の先に合う）。
--   Otosu は体の上の Agari まで上がり、前の Hankei へ落ちて尻もちをつく。Taoreru は前の Zenpo に立ち上がり、前へ倒れ込む
-- - Korogaru・Otosu・Taoreru は、当たりの時刻に着くよう Hayame だけ早く始める。どれも Nobi に Hayame の分を含む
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
-- 倒れ込む前に立っている間（着くまでの秒に対して）
local TATSU_WARIAI = 0.42
-- 転がり終えてから惰性で進む長さ（スタッド）
local DASEI = 2.5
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
	-- 着いた時（技を出した本人の画面を揺らし、周りへ土けむりを輪に出す）
	tsuku: (ichi: Vector3, hankei: number) -> (),
}
-- t 秒の、今の高さ okisa の相棒の置き方と、形の潰れ
type Ugoki = (t: number, okisa: number) -> (CFrame, Vector3)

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

local function korogaru(ba: Ba): Ugoki
	local so, base = ba.so, ba.base
	local mae = so.Hayame or 0
	local hankei = so.Hankei or 8
	local hayasa = hankei / math.max(so.Nobi - mae, 0.01)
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
		local zenpo = math.max(math.min(saki, hankei) - okisa / 2, hajime) + DASEI * (1 - (1 - ato) ^ 2)
		kaku -= (zenpo - mukashi) / (okisa / 2)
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

local function taoreru(ba: Ba): Ugoki
	local so, base = ba.so, ba.base
	local zenpo, hankei = so.Zenpo or 12, so.Hankei or 40
	local nami = so.NamiByo or 0.2
	local tsuita, tsugi = false, 0
	local function okuOf(mae: number): Vector3
		local ichi = base.Position + base.LookVector * mae
		return Vector3.new(ichi.X, ba.michi(mae), ichi.Z)
	end
	local ashi = okuOf(zenpo)
	return function(t: number, okisa: number)
		local p = math.clamp((t / so.Nobi - TATSU_WARIAI) / (1 - TATSU_WARIAI), 0, 1)
		if p >= 1 then
			if not tsuita then
				tsuita = true
				tsugi = zenpo
				ba.tsuku(okuOf(zenpo + okisa / 2), okisa * 0.5)
			end
			if ba.tsuchi then
				local saki = math.min(hankei * (t - so.Nobi) / nami, hankei)
				while tsugi <= saki do
					ba.tsuchi.retsu(okuOf(tsugi), base.LookVector, base.RightVector)
					tsugi += TSUCHI_KIZAMI
				end
			end
		end
		-- 爪先を軸に、だんだん速く前へ倒れる
		local wariai = if p >= 1 then 2 - tsubureOf(t - so.Nobi) else 1
		return CFrame.lookAt(ashi, ashi + base.LookVector) * CFrame.Angles(-math.pi / 2 * p ^ 3, 0, 0) * CFrame.new(
			0,
			okisa / 2,
			okisa * ATSUMI
		),
			katachiOf(wariai)
	end
end

local UGOKI: { [string]: (ba: Ba) -> Ugoki } = {
	Noboru = noboru,
	Mawaru = mawaru,
	Korogaru = korogaru,
	Otosu = otosu,
	Taoreru = taoreru,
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
		tsuku = function(ichi: Vector3, hankei: number)
			if jibun and so.Yure then
				KameraYureController.kasaneru(so.Yure)
			end
			if tsuchi then
				for ban = 1, TSUCHI_WA do
					local muki = WazaEgakuDogu.katamukeru(base.LookVector, 2 * math.pi * ban / TSUCHI_WA, 0)
					tsuchi.hitotsu(ichi + muki * hankei, (muki + Vector3.yAxis * 0.35).Unit, 2)
				end
			end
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
			local u = if fukuramu > 0 then math.clamp(t / fukuramu, 0, 1) else 1
			-- はじめは小さいまま離れ、遠くで大きくなる（手前で大きいと、体と正面の敵を隠す）
			local okisa = chijimuOf(so, t, habaKara + (haba - habaKara) * u * u, futsu)
			local cf, katachi = ugoki(t, okisa)
			Otomo.tanomu(character, mesh, cf, okisa, katachi)
			if tsuchi then
				tsuchi.koshin()
			end
			if so.Kie and not kieru and t >= so.Nobi + so.Nokori - so.Kie then
				kieru = true
				kemuri(cf.Position, haba)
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
