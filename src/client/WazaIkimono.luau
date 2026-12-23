--!strict
-- 描いた生き物が動いて当たる見た目（Config の WazaMitame 節の種類 Ikimono。#600 のネム）。描き手は WazaEgaku/KataWaza が呼ぶ。
--
-- - 生き物（so.E）は、1 枚絵を札（ArashiDogu.fuda）で出すか、相棒のメッシュ（Config の Otomo 節の Mesh の名前）を Otomo.tanomu で動かす
-- - 動き（so.Ugoki）は 4 つ。Tobu は体から Kara〜Made の向きへ Zenpo から Hankei まで飛ぶ（Agari があれば山なりに跳ぶ）、Noboru は
--   前の Zenpo から Hankei へ寄りながら Agari まで昇る、Mawaru は体の周りの半径 Hankei を Kara から Made まで回る、Saku は Kara〜Made の
--   向きの Hankei の所にその場で開く
-- - 絵はどれも右向き。画面で進む向きに合わせて左右を返し、Kaku 度まで傾ける（返しは ImageRectSize の幅を負にするので、絵は 1 枚で済む）

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ArashiDogu = require(script.Parent.ArashiDogu)
local Otomo = require(script.Parent.Otomo)
local WazaEgakuDogu = require(script.Parent.WazaEgakuDogu)

type So = Config.WazaMitameSoDef

local WazaIkimono = {}

local E_PX = 512
local function hitotsu(id: string): ArashiDogu.E
	return { image = `rbxassetid://{id}`, koma = 1, layout = Enum.ParticleFlipbookLayout.Grid2x2, px = E_PX }
end
-- 生き物の絵（1 枚絵。墨の線と沈んだ色の浮世絵風。#622。すべて右向き。鳳凰は翼を広げて飛ぶ姿、牡丹は丸い花）
local E: { [string]: ArashiDogu.E } = {
	Koi = hitotsu("85948059404412"),
	Sakana = hitotsu("132353923883057"),
	Kotori = hitotsu("86936967759908"),
	Botan = hitotsu("83355863148542"),
	Tora = hitotsu("88588676345230"),
	Hoo = hitotsu("113690226739594"),
}

-- 層の高さの既定（KataWaza が base を置く高さと同じ）
local TAKASA = 3
-- 体からの始まり・傾きの上限（度）の既定
local HAJIME = 1.4
local KAKU = 30
-- 札を出す遅れの全体（Nobi に対して）。飛ぶ物と、咲く物
local OKURE_TOBU = 0.35
local OKURE_SAKU = 0.5
-- 開く時の大きさ: 始めの割合・行き過ぎの割合・開ききる秒
local HIRAKU_MOTO = 0.3
local HIRAKU_SUGI = 0.14
local HIRAKU_BYO = 0.1
-- 札ごとの大きさのばらつき（全体の幅）
local BARATSUKI = 0.24
-- 飛ぶ・回る間の上下の揺れ: 幅（スタッド）と速さ（ラジアン/秒）
local YURE = 0.3
local YURE_HAYASA = 26
-- 画面でこれより横へ進まない間（度の正弦）は、左右の向きを前のままにする
local YOKO_MIN = 0.2
-- 進む向きを読む、道のりの刻み
local KIZAMI = 0.04
-- しぶきの数・大きさ・速さ
local SHIBUKI = 7
local SHIBUKI_OKISA = 0.9
local SHIBUKI_HAYASA = 13
-- 持っておく札の大きさ（画素）と透け具合
local MOTSU_PX = 4
local MOTSU_TOUMEI = 0.95
-- 相棒の体当たりの、頭から突っ込む傾き（度）
local TSUKKOMI = 32

-- 着く所 ichi（足もとと同じ高さで見た所）の、足もとに対する地面の高さ。坂で、絵が土に埋まったり浮いたりしないように足す
type Saka = (ichi: Vector3) -> number
local function sakaOf(so: So, base: CFrame): Saka
	local ashimoto = base.Position.Y - (so.Takasa or TAKASA)
	local jimen = ArashiDogu.jimenOf(ashimoto)
	return function(ichi: Vector3): number
		return jimen(ichi.X, ichi.Z) - ashimoto
	end
end

-- 道: 進み p（0〜1。少しはみ出てよい）の位置
type Michi = (p: number) -> Vector3
type Hiki = { michi: Michi, okure: number, okisa: number, fuda: ArashiDogu.Fuda, hidari: boolean, deta: boolean }

-- 開く時の大きさの割合（0 秒で HIRAKU_MOTO、行き過ぎてから 1）
local function hirakuOf(t: number): number
	local u = math.clamp(t / HIRAKU_BYO, 0, 1)
	return HIRAKU_MOTO + (1 - HIRAKU_MOTO) * (1 - (1 - u) ^ 2) + HIRAKU_SUGI * math.sin(math.pi * u)
end

-- Kara〜Made の間の、kazu 個のうち ban 番目の角度（度）。一回りなら、終わりが始めに重ならないように並べる
local function kakudoOf(so: So, ban: number, kazu: number): number
	local kara, made = so.Kara or 0, so.Made or 0
	if kazu <= 1 then
		return (kara + made) / 2
	end
	return kara + (made - kara) / (if math.abs(made - kara) >= 360 then kazu else kazu - 1) * (ban - 1)
end

local function michiOf(so: So, base: CFrame, root: BasePart, saka: Saka, ban: number, kazu: number): Michi
	local ugoki = so.Ugoki
	local hankei = so.Hankei or 8
	local zenpo = so.Zenpo or HAJIME
	local agari = so.Agari or 0
	local up = Vector3.yAxis
	if ugoki == "Mawaru" then
		local kara, made = so.Kara or 0, so.Made or 360
		local takasa = base.Position.Y - root.Position.Y
		return function(p: number)
			local muki = WazaEgakuDogu.katamukeru(
				base.LookVector,
				math.rad(kara + (made - kara) * p + 360 * (ban - 1) / kazu),
				0
			)
			return root.Position + up * takasa + muki * hankei * (0.5 + 0.5 * math.clamp(p * 2.5, 0, 1))
		end
	end
	local muki = WazaEgakuDogu.katamukeru(base.LookVector, math.rad(kakudoOf(so, ban, kazu)), 0)
	if ugoki == "Saku" then
		local ichi = base.Position + muki * hankei
		ichi += up * saka(ichi)
		return function(_p: number)
			return ichi
		end
	elseif ugoki == "Noboru" then
		return function(p: number)
			return base.Position
				+ muki * (zenpo + (hankei - zenpo) * p)
				+ up * (agari * math.sin(math.clamp(p, 0, 1) * math.pi / 2))
		end
	end
	local noboru = saka(base.Position + muki * hankei)
	return function(p: number)
		return base.Position
			+ muki * (zenpo + (hankei - zenpo) * p)
			+ up * (noboru * p + agari * math.sin(math.pi * math.clamp(p, 0, 1)))
	end
end

local function shibuki(ichi: Vector3, iro: { Color3 })
	local dogu = WazaEgakuDogu.dogu
	for _, color in iro do
		dogu.chirasu(ichi, dogu.KIRAMEKI, color, SHIBUKI, SHIBUKI_OKISA, SHIBUKI_HAYASA)
	end
end

-- 相棒を、今いる所から kara の向きの Hankei まで体当たりさせる
local function aibou(so: So, base: CFrame, bamen: WazaEgakuDogu.Bamen, momo: Color3)
	local mesh = so.E :: string
	local moto = Otomo.ichiOf(bamen.character, mesh)
	if not moto then
		return
	end
	local dogu = WazaEgakuDogu.dogu
	local muki = WazaEgakuDogu.katamukeru(base.LookVector, math.rad(so.Kara or 0), 0)
	local saki = base.Position + muki * (so.Hankei or 8)
	saki += Vector3.yAxis * sakaOf(so, base)(saki)
	local agari = so.Agari or 0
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
			Otomo.tanomu(bamen.character, mesh, cf, so.Haba or 2)
			if u >= 1 and not tsuita then
				tsuita = true
				shibuki(ichi, { momo })
			end
		end,
		kesu = function() end,
	})
end

-- 1 枚絵の生き物を Kazu 匹動かす
local function e(so: So, base: CFrame, root: BasePart, iro: { Color3 })
	local dogu = WazaEgakuDogu.dogu
	local def = E[so.E or ""]
	if not def then
		return
	end
	local kazu = math.max(so.Kazu or 1, 1)
	local haba = so.Haba or 3
	local kakuMax = so.Kaku or KAKU
	local saku, mawaru, tobu = so.Ugoki == "Saku", so.Ugoki == "Mawaru", so.Ugoki == "Tobu"
	local yureru = kazu > 1 and not saku
	local okureZenbu = so.Nobi * (if mawaru then 0 elseif saku then OKURE_SAKU else OKURE_TOBU)
	local dai = WazaEgakuDogu.dai("WazaIkimono")
	dai.Position = base.Position
	local saka = sakaOf(so, base)
	local list: { Hiki } = {}
	for ban = 1, kazu do
		list[ban] = {
			michi = michiOf(so, base, root, saka, ban, kazu),
			-- 咲く花は、並びの順でなく散らして開く
			okure = okureZenbu * (if saku and kazu > 2 then (ban * 0.618) % 1 else (ban - 1) / math.max(kazu - 1, 1)),
			okisa = haba * (1 + (if kazu > 1 then BARATSUKI * ((ban * 0.618) % 1 - 0.5) else 0)),
			fuda = ArashiDogu.fuda(dai, def, 1, Color3.new(1, 1, 1)),
			hidari = false,
			deta = false,
		}
	end
	local function muke(hiki: Hiki, hidari: boolean)
		if hiki.hidari ~= hidari then
			hiki.hidari = hidari
			hiki.fuda.label.ImageRectOffset = Vector2.new(if hidari then E_PX else 0, 0)
			hiki.fuda.label.ImageRectSize = Vector2.new(if hidari then -E_PX else E_PX, E_PX)
		end
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = okureZenbu + so.Nobi + so.Nokori,
		koshin = function(t: number)
			for ban, hiki in list do
				local ima = t - hiki.okure
				if ima < 0 then
					continue
				end
				local u = math.clamp(ima / so.Nobi, 0, 1)
				local p = if mawaru then ima / (so.Nobi + so.Nokori) else 1 - (1 - u) ^ 2
				local ichi = hiki.michi(p)
				if yureru then
					ichi += Vector3.yAxis * YURE * math.sin(ima * YURE_HAYASA + ban * 1.9)
				end
				local katamuki = 0
				if saku then
					katamuki = (if ban % 2 == 0 then 1 else -1) * 40 * (1 - u)
				else
					local kaku = ArashiDogu.gamenKakudoOf(hiki.michi(p + KIZAMI) - hiki.michi(p - KIZAMI))
					local yoko = math.sin(math.rad(kaku))
					if math.abs(yoko) > YOKO_MIN then
						muke(hiki, yoko < 0)
					end
					katamuki = math.clamp(kaku + (if hiki.hidari then 90 else -90), -kakuMax, kakuMax)
				end
				if not hiki.deta then
					hiki.deta = true
					if not tobu and not mawaru then
						shibuki(ichi, if ban == 1 then iro else { iro[(ban - 1) % #iro + 1] })
					end
				end
				local kieru = math.clamp((ima - so.Nobi) / so.Nokori, 0, 1)
				ArashiDogu.fudaWoOku(dogu, hiki.fuda, ichi, hiki.okisa * hirakuOf(ima), kieru * kieru, katamuki)
			end
		end,
		kesu = function()
			dai:Destroy()
		end,
	})
end

-- 層 so を、体 root の今の向きで出す。base は足もとの上 Takasa に置いた、前へ向く CFrame
function WazaIkimono.dasu(so: So, base: CFrame, bamen: WazaEgakuDogu.Bamen, root: BasePart, momo: Color3)
	if so.E and not E[so.E] then
		aibou(so, base, bamen, momo)
		return
	end
	local iro = { momo }
	if so.Niji then
		iro = {}
		for index, rgb in so.Niji do
			iro[index] = WazaEgakuDogu.dogu.iroOf(rgb)
		end
	end
	e(so, base, root, iro)
end

-- 絵を先に読み、宙の小さい札（BillboardGui）に貼ったまま持っておく。読んだだけの絵は、宙の札に初めて貼ってから約 0.3 秒のあいだ
-- 写らず、初めて出した技の生き物が最後まで見えなかった（KataKazari の motsu と同じ）。画面の札（ScreenGui）に貼って持っても効かない。
-- 全部透かした札は読みに行かないので、うすく残す
function WazaIkimono.yomu()
	local dai = WazaEgakuDogu.dai("WazaIkimonoE")
	local list: { Instance } = {}
	for _, item in E do
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(MOTSU_PX, MOTSU_PX)
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.ImageTransparency = MOTSU_TOUMEI
		label.Size = UDim2.fromScale(1, 1)
		label.Image = item.image
		label.ImageRectSize = Vector2.one * E_PX
		label.Parent = gui
		gui.Parent = dai
		table.insert(list, label)
	end
	ContentProvider:PreloadAsync(list)
end

return WazaIkimono
