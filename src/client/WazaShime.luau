--!strict
-- 技の締めの一撃の見た目（Config の WazaMitame 節の種類 Shime。#649）。操作キャラの奥義の最後の一撃と C6 の締めに使う。描き手は
-- WazaEgaku/KataWaza が呼ぶ。桜井氏の爆発の段階（閃光 → 広がり → 煙 → 収束）を 1 つの層にまとめ、人物ごとの差は Config の行
-- （色・絵・大きさ・数）だけで付ける。
--
-- - 芯: 当たりの瞬間に開いて消える大きな絵 1 枚（E。省くと出さない）
-- - 衝撃: 地面から立つ筆の帯が、内から判定の縁（Hankei）まで一気に走る。Kara〜Made を書くと、その扇だけ。下に濃い帯を敷く（明るい
--   草地でも形が読めるように）。判定の外へは出さない
-- - 切れ端: 芯から飛び散る墨の切れ端（芯のある技だけ）
-- - 煙（So の Kemuri。省くと出さない）: 衝撃が縁に着いた頃に、縁で巻き上がる筆の煙。火や爆発の芯のある技だけに書く。煙は炎から
--   主役を交代する物で、火の無い技（斬る・叩きつける）に出すと、絵だけが浮いて見える（本人 2026-12-25、石舟斎の奥義）
-- - 墨の跡: 煙の無い技の余韻。帯の下に敷いた墨が、縁に残ってゆっくり薄れる
-- - 明かり: 当たりで明るく、すぐ落ちる
-- カメラの側の帯と煙は薄くして、自分の体と画面を塞がない。数・大きさは Config、動きの秒と割合はこのファイルの頭の定数

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ArashiDogu = require(script.Parent.ArashiDogu)
local KataFude = require(script.Parent.KataFude)
local KataKazari = require(script.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.WazaEgakuDogu)

type So = Config.WazaMitameSoDef
type Egaki = KataFude.Egaki

local UP = Vector3.new(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)

-- 芯の絵（So の E の名前から）と、絵に色が付いているか（付いていれば染めない）
local SHIN: { [string]: { e: ArashiDogu.E, iroTsuki: boolean? } } = {
	Bakuhatsu = { e = ArashiDogu.BAKUHATSU, iroTsuki = true },
	Doku = { e = ArashiDogu.DOKU_SHIBUKI },
	Kemuri = { e = ArashiDogu.KEMURI_FUDE },
}
-- 札を作った時に、見えない濃さで出しておく透明度と大きさ。BillboardGui の絵は、初めて出してから約 0.4 秒のあいだ写らない
local ATATAME_TOUMEI = 0.98
local ATATAME_OKISA = 2
-- 芯: 出た時の大きさの割合、広がる秒、消える秒、一周の技で体の後ろ（カメラの奥）へ置く離れ、扇の技で置く所（半径の割合）
local SHIN_HAJIME = 0.36
local SHIN_HIROGARU = 0.16
local SHIN_KIERU = 0.4
local SHIN_USHIRO = 1.6
local SHIN_OGI = 0.5
-- 衝撃の帯: 1 本の角度の上限（度）、始めの半径、地面からの高さ、消える秒、光の足し込み、下に敷く濃い帯の幅の倍率と透明度、
-- 扇の端を薄くする割合、カメラの側に残す濃さ
local BUN = 90
local WA_UCHI = 3
local WA_UKI = 0.3
local WA_KIERU = 0.24
local WA_HIKARI = 0.3
local WA_KAGE_HABA = 1.35
local WA_KAGE_TOUMEI = 0.4
local WA_HASHI = 0.16
local WA_GAWA = 0.2
local WA_KIZAMI = 4
-- 煙: 縁の所（半径の割合）、出るまでの秒（始め・ばらつき）、出た時の大きさの割合、昇る高さ（大きさの割合）、カメラの側に残す濃さ
local KEMURI_SAKI = { 0.74, 0.94 }
local KEMURI_OKURE = { 0.08, 0.1 }
local KEMURI_HAJIME = 0.42
local KEMURI_NOBORU = 0.34
local KEMURI_GAWA = 0.12
local KEMURI_USUI = 0.2
-- 墨の跡: 残り始めの透明度と、消えるまでに広がる幅の倍率
local ATO_TOUMEI = 0.3
local ATO_HIROGARU = 1.35
-- 切れ端: 煙 1 つにつきの数、大きさ、速さ、落ちる速さ、秒
local CHIGIRE_KAZU = 3
local CHIGIRE_OKISA = 1.2
local CHIGIRE_HAYASA = NumberRange.new(26, 48)
local CHIGIRE_OCHIRU = 62
local CHIGIRE_BYO = NumberRange.new(0.35, 0.6)
-- 明かり（芯のある技と、無い技）
local AKARI = 3.2
local AKARI_SHIN_NASHI = 1.6
local AKARI_HANI = 16
local AKARI_BYO = 0.35

-- 弧の帯 obi を、半径 hankei の円の上の角度 naka のまわり hiraki（ラジアン）に置く（KataKazari.koObi と同じ曲線）
local function koWoOku(obi: KataKazari.Obi, hankei: number, naka: number, hiraki: number)
	local magari = 4 / 3 * math.tan(hiraki / 4) * hankei
	local function tenOf(kakudo: number): CFrame
		return CFrame.Angles(0, kakudo, 0) * CFrame.new(0, 0, -hankei) * CFrame.Angles(0, math.pi, 0)
	end
	local moto, saki = obi.beam.Attachment0, obi.beam.Attachment1
	if moto and saki then
		moto.CFrame = tenOf(naka - hiraki / 2)
		saki.CFrame = tenOf(naka + hiraki / 2)
	end
	obi.beam.CurveSize0 = magari
	obi.beam.CurveSize1 = magari
end

-- 煙の透明度（u は出てからの割合。出てすぐ濃く、後半で薄れる）
local function kemuriToumeiOf(u: number): number
	if u < 0.08 then
		return 1 - u / 0.08 * (1 - KEMURI_USUI)
	end
	return KEMURI_USUI + (1 - KEMURI_USUI) * math.clamp((u - 0.3) / 0.7, 0, 1) ^ 1.2
end

-- 札を、見えない濃さで先に出しておく（絵の読み込みを当たりの前に済ませる）
local function atatameru(fuda: ArashiDogu.Fuda)
	fuda.mieru = true
	fuda.toumei = ATATAME_TOUMEI
	fuda.okisa = ATATAME_OKISA
	fuda.label.ImageTransparency = ATATAME_TOUMEI
	fuda.gui.Size = UDim2.fromScale(ATATAME_OKISA, ATATAME_OKISA)
	fuda.gui.Enabled = true
end

local WazaShime = {}

-- 層 so の見た目。kami は衝撃と明かりの色、momo は煙の色
function WazaShime.egakiOf(so: So, kami: Color3, momo: Color3): Egaki
	local dogu = WazaEgakuDogu.dogu
	local hankei = so.Hankei or 12
	local kara, made = so.Kara or -180, so.Made or 180
	local isshu = made - kara >= 360
	local kazu = so.Kazu or 5
	local okisa = so.Kemuri
	local dai = WazaEgakuDogu.dai("WazaShime")
	local shin = if so.E then SHIN[so.E] else nil
	local shinFuda = if shin
		then ArashiDogu.fuda(dai, shin.e, math.random(4), if shin.iroTsuki then WHITE else kami)
		else nil
	local kemuri: { ArashiDogu.Fuda } = {}
	if okisa then
		for index = 1, kazu do
			kemuri[index] = ArashiDogu.fuda(dai, ArashiDogu.KEMURI_FUDE, index, momo)
			atatameru(kemuri[index])
		end
	end
	if shinFuda then
		atatameru(shinFuda)
	end
	local light = Instance.new("PointLight")
	light.Color = kami
	light.Range = AKARI_HANI
	light.Brightness = 0
	light.Shadows = false
	local akari = if shin then AKARI else AKARI_SHIN_NASHI
	light.Parent = dai
	-- 切れ端は芯の所から飛ぶ（扇の技は扇の中ほど）。芯の無い技では作らない（体の足もとや輪の上に、小さな点が浮いて見える）
	local chigire: ParticleEmitter? = nil
	if shinFuda then
		local basho = Instance.new("Attachment")
		basho.Position = if isshu then UP else Vector3.new(0, 1, -hankei * SHIN_OGI)
		basho.Parent = dai
		chigire = ArashiDogu.tsubu(basho, {
			Color = ColorSequence.new(momo:Lerp(kami, 0.4), momo),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, CHIGIRE_OKISA, CHIGIRE_OKISA * 0.4),
				NumberSequenceKeypoint.new(1, CHIGIRE_OKISA * 0.3),
			}),
			Transparency = WazaEgakuDogu.narabi({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }),
			Lifetime = CHIGIRE_BYO,
			Speed = CHIGIRE_HAYASA,
			Drag = 1.5,
			Acceleration = Vector3.new(0, -CHIGIRE_OCHIRU, 0),
			SpreadAngle = Vector2.new(68, 68),
			EmissionDirection = Enum.NormalId.Top,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
		}, { image = KataKazari.E.CHIGIRE, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2, px = 256 })
	end

	local deta = false
	return {
		koshin = function(_t: number, root: BasePart, ashimoto: number)
			if not deta then
				-- 粒は、置き直したフレームには前の所から出るので、当たりの前から置いておく
				dai.CFrame = KataFude.mukiCf(root, ashimoto, 0, 0) * CFrame.new(0, 0, -(so.Zenpo or 0))
			end
		end,
		atari = function(root: BasePart, ashimoto: number)
			deta = true
			local jimen = ArashiDogu.jimenOf(ashimoto)
			local base = KataFude.mukiCf(root, ashimoto, 0, 0) * CFrame.new(0, 0, -(so.Zenpo or 0))
			local naka = Vector3.new(base.X, jimen(base.X, base.Z), base.Z)
			base = base.Rotation + naka
			dai.CFrame = base
			-- カメラの奥の向き
			local camera = workspace.CurrentCamera
			local oku = if camera then naka - camera.CFrame.Position else base.LookVector
			oku = Vector3.new(oku.X, 0, oku.Z)
			oku = if oku.Magnitude > 1e-3 then oku.Unit else Vector3.zero

			-- 衝撃の帯。角度は左が正なので、右が正の Kara〜Made を返す
			type Ko = { obi: KataKazari.Obi, naka: number, hiraki: number, usui: { number }, kage: boolean }
			local ko: { Ko } = {}
			local hon = math.max(math.ceil((made - kara) / BUN), 1)
			local hiraki = math.rad(made - kara) / hon
			local haba = so.Haba or 2.4
			local kageIro = KataFude.kageOf(kami, momo)
			for ban = 1, hon do
				local kakudo = -math.rad(kara) - hiraki * (ban - 0.5)
				local usui = {}
				for index = 0, WA_KIZAMI do
					local wari = index / WA_KIZAMI
					local ten = kakudo + hiraki * (wari - 0.5)
					local muki = (base * CFrame.Angles(0, ten, 0)).LookVector
					local koi = WazaEgakuDogu.kameraGawaOf(naka, naka + muki, WA_GAWA)
					if not isshu then
						-- 扇の端は、板のように切らずに薄くする（全体の端からの割合）
						local hashi = (ban - 1 + (1 - wari)) / hon
						koi *= math.clamp(math.min(hashi, 1 - hashi) / WA_HASHI, 0, 1)
					end
					usui[index + 1] = koi
				end
				for _, kage in { false, true } do
					local obi = KataKazari.koObi(
						dogu,
						CFrame.new(UP * WA_UKI) * base,
						WA_UCHI,
						kakudo,
						hiraki,
						haba * (if kage then WA_KAGE_HABA else 1),
						haba * (if kage then WA_KAGE_HABA else 1),
						KataKazari.E.OMOI,
						if kage then kageIro else kami,
						if kage then 0 else WA_HIKARI
					)
					obi.beam.Segments = 10
					if kage then
						obi.beam.ZOffset = -0.05
					end
					table.insert(ko, { obi = obi, naka = kakudo, hiraki = hiraki, usui = usui, kage = kage })
				end
			end

			-- 煙の出る所と時刻
			type Ten = { ichi: Vector3, at: number, koi: number }
			local tenList: { Ten } = {}
			for index = 1, kazu do
				local wari = (index - 0.5 + (math.random() - 0.5) * 0.5) / kazu
				local muki = WazaEgakuDogu.katamukeru(base.LookVector, math.rad(kara + (made - kara) * wari), 0)
				local r = hankei * (KEMURI_SAKI[1] + (KEMURI_SAKI[2] - KEMURI_SAKI[1]) * math.random())
				local ichi = naka + muki * r
				tenList[index] = {
					ichi = Vector3.new(ichi.X, jimen(ichi.X, ichi.Z), ichi.Z),
					at = KEMURI_OKURE[1] + KEMURI_OKURE[2] * math.random(),
					koi = WazaEgakuDogu.kameraGawaOf(naka, ichi, KEMURI_GAWA),
				}
			end
			if chigire then
				chigire:Emit(kazu * CHIGIRE_KAZU)
			end

			local shinOkisa = so.Senko or 8
			local shinIchi = if isshu then naka + oku * SHIN_USHIRO else naka + base.LookVector * hankei * SHIN_OGI
			local shinKaku = if isshu then math.random() * 360 else 0
			dogu.tasu({
				hajime = os.clock(),
				nagasa = KEMURI_OKURE[1] + KEMURI_OKURE[2] + so.Nokori,
				koshin = function(t: number)
					if shinFuda then
						if t < SHIN_KIERU then
							local hiro = 1 - (1 - math.clamp(t / SHIN_HIROGARU, 0, 1)) ^ 2
							local ima = shinOkisa * (SHIN_HAJIME + (1 - SHIN_HAJIME) * hiro)
							ArashiDogu.fudaWoOku(
								dogu,
								shinFuda,
								shinIchi + UP * (ima * 0.42 + 0.4),
								ima,
								(t / SHIN_KIERU) ^ 1.6,
								shinKaku + t * 40,
								true
							)
						else
							ArashiDogu.fudaWoKakusu(shinFuda)
						end
					end
					local w = math.clamp(t / so.Nobi, 0, 1)
					local r = WA_UCHI + (hankei - WA_UCHI) * (1 - (1 - w) ^ 2)
					-- 走りきるまでは濃く、縁に着いてから薄れる
					local obiKoi = 1 - math.clamp((t - so.Nobi * 0.7) / WA_KIERU, 0, 1)
					-- 煙の無い技は、下に敷いた墨が縁に残って、にじむように広がりながら薄れる
					local ato = if okisa then 0 else math.clamp((t - so.Nobi) / so.Nokori, 0, 1)
					for _, item in ko do
						local nokoru = item.kage and not okisa
						local koi = if nokoru then (1 - ato) ^ 1.4 else obiKoi
						if koi <= 0 then
							item.obi.beam.Enabled = false
							continue
						end
						koWoOku(item.obi, r, item.naka, item.hiraki)
						if nokoru then
							local ima = haba * WA_KAGE_HABA * (1 + (ATO_HIROGARU - 1) * ato)
							item.obi.beam.Width0 = ima
							item.obi.beam.Width1 = ima
						end
						local soko = if nokoru then ATO_TOUMEI elseif item.kage then WA_KAGE_TOUMEI else 0.05
						local keys = {}
						for index, usui in item.usui do
							keys[index] =
								NumberSequenceKeypoint.new((index - 1) / WA_KIZAMI, 1 - (1 - soko) * koi * usui)
						end
						item.obi.beam.Transparency = NumberSequence.new(keys)
					end
					for index, ten in tenList do
						local fuda = kemuri[index]
						if not fuda or not okisa then
							break
						end
						local u = (t - ten.at) / so.Nokori
						if u <= 0 or u >= 1 then
							ArashiDogu.fudaWoKakusu(fuda)
							continue
						end
						local hiro = 1 - (1 - u) ^ 2.4
						local ima = okisa * (KEMURI_HAJIME + (1 - KEMURI_HAJIME) * hiro)
						ArashiDogu.fudaWoOku(
							dogu,
							fuda,
							ten.ichi + UP * (ima * 0.36 + okisa * KEMURI_NOBORU * hiro),
							ima,
							1 - (1 - kemuriToumeiOf(u)) * ten.koi,
							(index % 2 * 2 - 1) * (6 + u * 10)
						)
					end
					light.Brightness = akari * math.clamp(1 - t / AKARI_BYO, 0, 1) ^ 2
				end,
				kesu = function()
					for _, item in ko do
						item.obi.dai:Destroy()
					end
					dai:Destroy()
				end,
			})
		end,
		kesu = function()
			-- 当たった後の片付けは、上の tasu が受け持つ
			if not deta then
				dai:Destroy()
			end
		end,
	}
end

return WazaShime
