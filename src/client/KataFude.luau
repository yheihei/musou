--!strict
-- 筆の一筆の帯の描き方。層の種類（Shu）の Fude・Obi・Kami をここで描く。操作キャラの技の描き手（WazaEgaku/KataWaza。#596・#629）と、
-- 将や付いてくる人物の型の描き手（KataEgaku/FudeSo。#614）が、同じ関数を呼ぶ。道具（dogu）は引数で受け取る。描くだけで、判定・
-- ダメージには触らない。
--
-- - Fude 筆の跡の弧。横（Yoko）は右が正、縦（Tate）は上が正の角度で、Kara から Made へ走る。体の周りの大きい弧は数本に分ける。
--   前の面（Mae。#600）は、Zenpo だけ前に立てた面に、上を 0 度・右を正として描く。Tsume があれば、細い筆をその本数並べた爪の跡
--   一筆の絵（hito。#649）を渡すと、弧の端から端までを 1 枚の絵で描く。入りと払いの形は絵が持ち、消える時は描き始めの側から
--   先へ抜ける。渡さなければ、つながるかすれの絵を貼り、全体が同時に薄れる（将と味方の型はこちら。見た目が確定しているため）
-- - Obi 前へまっすぐ伸びる紙の帯。真ん中の太い帯と、左右へふくらむ細い帯。Zenpo から始め、Ue 度だけ上へ向ける
-- - Kami 体の周りへ広がる紙の輪。Mae があれば、当たりまで頭の上で小さく回す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.WazaEgakuDogu)

type So = Config.WazaMitameSoDef
type Dogu = KataEgakuDogu.Dogu

-- 筆の帯: 光・濃いときの透明度・操作キャラの手前に重なる時の透明度・手前と見る幅の半分・1 本の弧の開きの上限（度）・先の細り
local HIKARI = 0.45
-- かすれた筆の下に敷く、絵の無い紙の色の帯: 幅の割合・透明度・光（明るい景色の前でも、払った跡が線でなく面で見えるように）
local SHITAJI_HABA = 0.62
local SHITAJI_TOUMEI = 0.4
local SHITAJI_HIKARI = 0.15
local TOUMEI = 0.1
local TEMAE = 0.7
local TEMAE_HABA = 2
local HIRAKI_MAX = 130
local SAKI_HABA = 0.4
-- 添えの細い筆: 半径・幅の割合と、太い筆からの遅れ（走りきる秒に対して）
local SOE_HANKEI = 0.88
local SOE_HABA = 0.42
local SOE_OKURE = 0.2
-- 爪の跡（Tsume）: 爪の間（スタッド）・1 本ごとの遅れ（SOE_OKURE と同じ単位）・下に敷く帯の幅の割合
local TSUME_AIDA = 1.05
local TSUME_OKURE = 0.08
local TSUME_SHITAJI_HABA = 0.5
-- 弧の終わりを走りきる少し前に見せ切る倍率
local HASHIRI = 1.2
-- 一筆の絵（hito）: 帯の幅（絵の中の筆は帯の約 8 割なので、その分広げる）と、消える秒のうち後ろの端が払いへ届くまでの割合
local HITO_HABA = 1.3
local HITO_KIERU = 0.9
-- 一筆の色: 始めは 1 つ目の色で、払いへ向けて 2 つ目の色へ混ぜる割合。下に敷く濃い同じ形の、幅の倍率・暗さ（2 色の暗い方に掛ける）・
-- 透明度（明るい草地や空の前でも、筆の形が読めるように）
local HITO_MAZERU = 0.45
local HITO_KAGE_HABA = 1.14
local HITO_KAGE_KURAI = 0.38
local HITO_KAGE_TOUMEI = 0.52
-- 一筆の帯の細かさ（1 区切りの角度）。粗いと、カメラを向く帯の端の向きが隣の帯とずれて、一周する筆の継ぎ目に切れ目が出る
local HITO_KIZAMI = 4
-- 一筆の帯 1 本で、手前を透かす濃さを見る区切りの数
local HITO_TEN = 4
-- 一筆を 2 本以上の帯で描く時、隣の帯と重ねる角度（両側へこの角度ずつ）。重なりの中で濃さを入れ替える。カメラを向く帯は、端の向きが
-- 隣の帯とそろわないので、突き合わせると切れ目が出る
local HITO_KASANE = 9
-- 帯の先の閃光: 消えるまでの秒・奥へずらす長さ・粒の数
local SENKO_BYO = 0.22
local SENKO_OKU = 1.5
local SENKO_TSUBU = 10
-- 前へ伸びる帯: 体からの始まり・左右のふくらみ・真ん中の帯の持ち上がり
local OBI_HAJIME = 1
local OBI_FUKURAMI = 2.6
-- 節で分ける帯（Fushi）の、節の間のすき間（1 節に対して）と、1 節ごとの遅れ（SOE_OKURE と同じ単位）
local FUSHI_AKI = 0.12
local FUSHI_OKURE = 0.25
local OBI_AGARU = 0.8
-- 紙の輪: 始めの半径の割合・内の輪の半径・幅の割合・回る速さ（ラジアン/秒）・当たりの前の輪の高さと、開く秒
local WA_HAJIME = 0.25
local WA_UCHI = 0.8
local WA_UCHI_HABA = 0.55
local WA_MAWARU = 5
local WA_MAE_MAWARU = 14
local WA_MAE_TAKASA = 6.6
local WA_MAE_BYO = 0.12

-- 層 1 つの見た目。atari は当たりの時刻に 1 回（Subete の層は当たりのたびに。ban は何回目か、kazu は全部の回数）、koshin は
-- 毎フレーム、kesu は片付け（1 回だけ呼ぶ）
export type Egaki = {
	atari: (root: BasePart, ashimoto: number, ban: number, kazu: number) -> (),
	koshin: ((t: number, root: BasePart, ashimoto: number) -> ())?,
	kesu: () -> (),
}

-- 体の足もとの上 takasa に置いた、体の水平の向き（yaw 度だけ右へ回す）の CFrame
local function mukiCf(root: BasePart, ashimoto: number, takasa: number, yaw: number): CFrame
	local mae = WazaEgakuDogu.mukiOf(root)
	if yaw ~= 0 then
		mae = WazaEgakuDogu.katamukeru(mae, math.rad(yaw), 0)
	end
	local ichi = Vector3.new(root.Position.X, ashimoto + takasa, root.Position.Z)
	return CFrame.lookAt(ichi, ichi + mae)
end

-- 2 色の暗い方を、さらに暗くした色（一筆の下に敷く）
local function kageOf(a: Color3, b: Color3): Color3
	local function akarusa(iro: Color3): number
		return iro.R * 0.299 + iro.G * 0.587 + iro.B * 0.114
	end
	return Color3.new():Lerp(if akarusa(a) <= akarusa(b) then a else b, HITO_KAGE_KURAI)
end

-- 2 色の鮮やかな方（筆の先の払いの色。命中の印と同じ選び方）
local function azayakaOf(a: Color3, b: Color3): Color3
	local function azayaka(iro: Color3): number
		local _, s, v = iro:ToHSV()
		return s * v
	end
	return if azayaka(a) >= azayaka(b) then a else b
end

-- 帯の先の閃き。払った向き muki があれば、筆を振り抜いた墨の払い（#649）。無ければ放射の閃光（将と味方の型）
local function sakiNoSenko(dogu: Dogu, so: So, ichi: Vector3, iro: Color3, tsubuIro: Color3, muki: Vector3?)
	if not so.Senko then
		return
	end
	if muki then
		KataKazari.harai(dogu, ichi, muki, azayakaOf(iro, tsubuIro), so.Senko, SENKO_BYO, SENKO_OKU)
		return
	end
	KataKazari.senko(dogu, ichi, iro, so.Senko, SENKO_BYO, SENKO_OKU, KataKazari.E.SHOGEKI_HOSO)
	dogu.chirasu(ichi, dogu.KIRAMEKI, tsubuIro, SENKO_TSUBU, 0.7, 9)
end

-- 帯の並びを、Nobi 秒で端から端へ走らせ、Nokori 秒で薄れさせる。list の a〜b は、その帯が全体の走りの中で受け持つ割合
-- hito なら、一筆の絵の a〜b を受け持つ帯
type Suji = {
	obi: KataKazari.Obi,
	a: number,
	b: number,
	okure: number,
	mannaka: Vector3,
	toumei: number,
	hito: boolean?,
	-- 一筆の帯の上の点（始めから終わりへ等間隔）。操作キャラの手前だけを透かす濃さを、点ごとに見る。帯ごとに 1 つの値だと、
	-- 一周する筆の継ぎ目で濃さが飛び、帯の端が板のように切れて見える
	ten: { Vector3 }?,
	-- 一筆の帯で、始めと終わりが隣の帯につながるか
	tsunagi: { boolean }?,
}
local function hashiraseru(dogu: Dogu, so: So, list: { Suji }, owari: (() -> ())?)
	local def = so :: any
	local todoita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = so.Nobi + so.Nokori,
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			if not kosa then
				return
			end
			for _, suji in list do
				local toumei = if suji.hito then suji.toumei else dogu.toumeiOf(suji.toumei, kosa)
				local susumi = math.clamp((t / so.Nobi - suji.okure) * HASHIRI, 0, 1)
				local made = math.clamp((susumi - suji.a) / (suji.b - suji.a), 0, 1)
				local function usuiOf(ichi: Vector3): number
					return toumei + math.max(TEMAE - toumei, 0) * dogu.temaeOf(ichi, TEMAE_HABA)
				end
				if suji.hito then
					local ato = math.clamp((t - so.Nobi) / (so.Nokori * HITO_KIERU) - suji.okure, 0, 1)
					local usui = {}
					for index, ichi in suji.ten or { suji.mannaka } do
						usui[index] = usuiOf(ichi)
					end
					KataKazari.hitoWoMiseru(suji.obi, suji.a, suji.b, susumi, ato, usui, suji.tsunagi)
				else
					KataKazari.obiWoMiseru(suji.obi, made, usuiOf(suji.mannaka))
				end
			end
			if owari and not todoita and t >= so.Nobi then
				todoita = true
				owari()
			end
		end,
		kesu = function()
			for _, suji in list do
				suji.obi.dai:Destroy()
			end
		end,
	})
end

-- 1 本の弧に重ねる帯。zure は弧の面と垂直の向きへずらす長さ（スタッド）
type Kasane = {
	hankei: number,
	haba: number,
	okure: number,
	kara: Color3,
	made: Color3,
	shitaji: boolean?,
	zure: number?,
	-- 一筆の絵。あれば、弧の端から端までをこの絵 1 枚で描く。kage は下に敷く濃い同じ形
	hito: string?,
	kage: boolean?,
}

-- 帯 obi に、一筆の絵の a〜b の分だけを貼る
local function hitoWoHaru(obi: KataKazari.Obi, a: number, b: number)
	obi.beam.TextureLength = b - a
	obi.beam:SetTextureOffset(a)
end

-- 筆の跡の弧
local function fude(dogu: Dogu, so: So, kami: Color3, momo: Color3, hito: string?): Egaki
	local function atari(root: BasePart, ashimoto: number)
		local kara, made = so.Kara or 0, so.Made or 0
		local hankei, haba = so.Hankei or 6, so.Haba or 2
		local fueru = made > kara
		-- 帯は、弧の面の中の角度（左が正・下が正）が増える向きへ走る。右へ・上へ走る弧は、面を裏返して同じ向きにする
		local katamuki = math.rad(so.Katamuki or 0) * (if fueru then 1 else -1)
		local base = mukiCf(root, ashimoto, so.Takasa or 3, so.Yaw or 0)
			* CFrame.new(0, 0, -(so.Zenpo or 0))
			* (if so.Men == "Mae" then CFrame.Angles(math.pi / 2, 0, 0) else CFrame.identity)
			* CFrame.Angles(0, 0, katamuki + (if so.Men == "Tate" then math.pi / 2 else 0))
			* CFrame.Angles(0, 0, if fueru then math.pi else 0)
		local hajime = math.rad(if fueru then kara else -kara)
		local hiraki = math.rad(math.abs(made - kara))
		local hon = math.max(math.ceil(math.deg(hiraki) / HIRAKI_MAX), 1)
		local list: { Suji } = {}
		local function hosoruOf(a: number): number
			return 1 + (SAKI_HABA - 1) * a
		end
		local narabi: { Kasane } = {
			{ hankei = hankei, haba = haba, okure = 0, kara = kami, made = momo },
			{ hankei = hankei, haba = haba * SHITAJI_HABA, okure = 0, kara = kami, made = kami, shitaji = true },
			{ hankei = hankei * SOE_HANKEI, haba = haba * SOE_HABA, okure = SOE_OKURE, kara = momo, made = momo },
		}
		if hito then
			-- 濃い下敷き・太い筆・添えの細い筆
			local kage = kageOf(kami, momo)
			narabi = {
				{
					hankei = hankei,
					haba = haba * HITO_HABA,
					okure = 0,
					kara = kami,
					made = kami:Lerp(momo, HITO_MAZERU),
					hito = hito,
				},
				{
					hankei = hankei,
					haba = haba * HITO_HABA * HITO_KAGE_HABA,
					okure = 0,
					kara = kage,
					made = kage,
					hito = hito,
					kage = true,
				},
				{
					hankei = hankei * SOE_HANKEI,
					haba = haba * SOE_HABA * HITO_HABA,
					okure = SOE_OKURE,
					kara = momo,
					made = momo,
					hito = KataKazari.E.HITO_YAIBA,
				},
			}
		end
		local tsume = so.Tsume
		if tsume then
			-- 爪の跡。太い筆・下敷き・添えの代わりに、細い払い（絵の無い帯とかすれの 2 枚）を上から（縦の弧は左から）離して
			-- 並べる。かすれだけだと、細い筆は人混みの前で読めない（#614 の実画面）。右へ・上へ走る弧は面を裏返してあるので、
			-- ずらす向きも返す
			narabi = {}
			for ban = 1, tsume do
				local zure = ((tsume + 1) / 2 - ban) * TSUME_AIDA * (if fueru then -1 else 1)
				for _, shitaji in { true, false } do
					table.insert(narabi, {
						hankei = hankei,
						haba = haba * (if shitaji then TSUME_SHITAJI_HABA else 1),
						okure = TSUME_OKURE * (ban - 1),
						kara = kami,
						made = momo,
						shitaji = shitaji,
						zure = zure,
					})
				end
			end
		end
		for ban = 1, hon do
			local a, b = (ban - 1) / hon, ban / hon
			local tsunagi = { ban > 1, ban < hon }
			if hito then
				local kasane = math.rad(HITO_KASANE) / hiraki
				a -= if tsunagi[1] then kasane else 0
				b += if tsunagi[2] then kasane else 0
			end
			local naka = hajime + hiraki * (a + b) / 2
			local function tenOf(wari: number): Vector3
				return (base * CFrame.Angles(0, hajime + hiraki * wari, 0) * CFrame.new(0, 0, -hankei)).Position
			end
			local mannaka = tenOf((a + b) / 2)
			local ten = {}
			for index = 0, HITO_TEN do
				ten[index + 1] = tenOf(a + (b - a) * index / HITO_TEN)
			end
			for index, item in narabi do
				local obi = KataKazari.koObi(
					dogu,
					base * CFrame.new(0, item.zure or 0, 0),
					item.hankei,
					naka,
					hiraki * (b - a),
					item.haba * (if item.hito then 1 else hosoruOf(a)),
					item.haba * (if item.hito then 1 else hosoruOf(b)),
					item.hito or (if item.shitaji then "" else KataKazari.E.KASURE),
					item.kara,
					if item.kage then 0 else so.Hikari or if item.shitaji then SHITAJI_HIKARI else HIKARI
				)
				obi.beam.FaceCamera = true
				if item.hito then
					hitoWoHaru(obi, a, b)
					obi.beam.Segments = math.clamp(math.ceil(math.deg(hiraki) * (b - a) / HITO_KIZAMI), 8, 40)
				end
				if item.kage then
					obi.beam.ZOffset = -0.05
				end
				if index == 1 or tsume then
					obi.beam.Color = ColorSequence.new(item.kara:Lerp(item.made, a), item.kara:Lerp(item.made, b))
				end
				table.insert(list, {
					obi = obi,
					a = a,
					b = b,
					okure = item.okure,
					mannaka = mannaka,
					toumei = if item.kage then HITO_KAGE_TOUMEI else if item.shitaji then SHITAJI_TOUMEI else TOUMEI,
					hito = item.hito ~= nil,
					ten = ten,
					tsunagi = tsunagi,
				})
			end
		end
		local saki = (base * CFrame.Angles(0, hajime + hiraki, 0) * CFrame.new(0, 0, -hankei)).Position
		-- 払った向き（弧の終わりの接線）
		local muki = (base * CFrame.Angles(0, hajime + hiraki, 0)):VectorToWorldSpace(Vector3.new(-1, 0, 0))
		hashiraseru(dogu, so, list, function()
			sakiNoSenko(dogu, so, saki, momo, kami, if hito then muki else nil)
		end)
	end
	return { atari = atari, kesu = function() end }
end

-- 前へまっすぐ伸びる紙の帯
local function obiSo(dogu: Dogu, so: So, kami: Color3, momo: Color3, hito: string?): Egaki
	local function atari(root: BasePart, ashimoto: number)
		local base = mukiCf(root, ashimoto, so.Takasa or 3, so.Yaw or 0)
			* CFrame.new(0, 0, -(so.Zenpo or OBI_HAJIME))
			* CFrame.Angles(math.rad(so.Ue or 0), 0, 0)
		local hankei, haba = so.Hankei or 10, so.Haba or 2
		local owari = (base * CFrame.new(0, 0, (so.Zenpo or OBI_HAJIME) - hankei)).Position
		local list: { Suji } = {}
		local kazu = so.Fushi or 1
		-- 真ん中は少し持ち上がり、左右の細い帯は外へふくらんで先で寄る
		local function hitofushi(a: Vector3, b: Vector3, machi: number)
			local mannaka = a:Lerp(b, 0.5)
			for index, fukurami in
				{
					Vector3.new(0, OBI_AGARU, 0) / kazu,
					Vector3.new(OBI_FUKURAMI, 0, 0) / kazu,
					Vector3.new(-OBI_FUKURAMI, 0, 0) / kazu,
					Vector3.new(0, OBI_AGARU, 0) / kazu,
				}
			do
				local shitaji = index == 4
				local futoi = index == 1 or shitaji
				-- 節で分ける帯は部品が多いので、添える細い帯を出さない
				if kazu > 1 and not futoi then
					continue
				end
				local iro = if hito and shitaji then kageOf(kami, momo) elseif futoi then kami else momo
				local shitajiHaba = if hito then HITO_KAGE_HABA else SHITAJI_HABA
				local w = (if shitaji then haba * shitajiHaba elseif futoi then haba else haba * SOE_HABA)
					* (if hito then HITO_HABA else 1)
				local image = if hito
					then (if futoi then hito else KataKazari.E.HITO_YAIBA)
					else (if shitaji then "" else KataKazari.E.KASURE)
				local obi = KataKazari.obi(
					dogu,
					a,
					b,
					if hito then w else w * 0.7,
					w,
					image,
					iro,
					if hito and shitaji then 0 else so.Hikari or if shitaji then SHITAJI_HIKARI else HIKARI
				)
				local moto, saki = obi.beam.Attachment0, obi.beam.Attachment1
				if moto and saki then
					-- Beam の曲がりは、Attachment の X 軸の向きへふくらむ
					local soto = base:VectorToWorldSpace(fukurami)
					local mae = (b - a) / 3
					local deru, hairu = mae + soto, mae - soto
					moto.WorldCFrame = CFrame.lookAt(a, a + deru) * CFrame.Angles(0, math.pi / 2, 0)
					saki.WorldCFrame = CFrame.lookAt(b, b + hairu) * CFrame.Angles(0, math.pi / 2, 0)
					obi.beam.CurveSize0 = deru.Magnitude
					obi.beam.CurveSize1 = hairu.Magnitude
					obi.beam.Segments = 10
				end
				if index == 1 then
					obi.beam.Color = ColorSequence.new(kami, if hito then kami:Lerp(momo, HITO_MAZERU) else momo)
				end
				if hito and shitaji then
					obi.beam.ZOffset = -0.05
				end
				table.insert(list, {
					obi = obi,
					a = 0,
					b = 1,
					okure = machi + (if futoi then 0 else SOE_OKURE),
					mannaka = mannaka,
					toumei = if shitaji then (if hito then HITO_KAGE_TOUMEI else SHITAJI_TOUMEI) else TOUMEI,
					hito = hito ~= nil,
				})
			end
		end
		for ban = 1, kazu do
			local kara = base.Position:Lerp(owari, (ban - 1) / kazu)
			local made = base.Position:Lerp(owari, (ban - (if ban < kazu then FUSHI_AKI else 0)) / kazu)
			hitofushi(kara, made, FUSHI_OKURE * (ban - 1))
		end
		hashiraseru(dogu, so, list, function()
			sakiNoSenko(dogu, so, owari, momo, kami, if hito then base.LookVector else nil)
		end)
	end
	return { atari = atari, kesu = function() end }
end

-- 体の周りへ広がる紙の輪
local function kamiSo(dogu: Dogu, so: So, at: number, kami: Color3, momo: Color3): Egaki
	local haba, hankei = so.Haba or 2, so.Hankei or 10
	local wa: { KataKazari.Wa } = {
		KataKazari.wa(dogu, haba, KataKazari.E.KASURE, kami, so.Hikari or HIKARI),
		KataKazari.wa(dogu, haba * WA_UCHI_HABA, KataKazari.E.KASURE, momo, so.Hikari or HIKARI),
	}
	local def = so :: any
	local mae = so.Mae
	local function oku(base: CFrame, r: number, toumei: number)
		for index, item in wa do
			KataKazari.waWoOku(item, base, r * (if index == 1 then 1 else WA_UCHI))
			KataKazari.waWoMiseru(item, toumei)
		end
	end
	return {
		atari = function() end,
		koshin = function(t: number, root: BasePart, ashimoto: number)
			local here = root.Position
			local ato = t - at
			if ato < 0 then
				if mae then
					local hiraku = math.clamp(t / WA_MAE_BYO, 0, 1)
					local base = CFrame.new(here.X, ashimoto + WA_MAE_TAKASA, here.Z)
						* CFrame.Angles(0, t * WA_MAE_MAWARU, 0)
					oku(base, mae * hiraku, TOUMEI + (1 - hiraku) * 0.5)
				end
				return
			end
			local _, kosa = KataEnshutsu.hirogariOf(def, ato)
			local a = math.clamp(ato / so.Nobi, 0, 1)
			local hirogari = WA_HAJIME + (1 - WA_HAJIME) * (1 - (1 - a) ^ 2)
			local base = CFrame.new(here.X, ashimoto + (so.Takasa or 2), here.Z)
				* CFrame.Angles(0, at * WA_MAE_MAWARU + ato * WA_MAWARU, 0)
			oku(base, (hankei - haba / 2) * hirogari, if kosa then dogu.toumeiOf(TOUMEI, kosa) else 1)
		end,
		kesu = function()
			for _, item in wa do
				item.dai:Destroy()
			end
		end,
	}
end

-- 層 so が筆の帯（Fude・Obi・Kami）なら、その見た目。ほかの種類は nil。at は合わせる判定の時刻（始めてからの秒。Kami が使う）、
-- kami と momo は層の 2 色、hito は一筆の絵（KataKazari.E の HITO。省くと、つながるかすれの絵）
local function egakiOf(dogu: Dogu, so: So, at: number, kami: Color3, momo: Color3, hito: string?): Egaki?
	if so.Shu == "Fude" then
		return fude(dogu, so, kami, momo, hito)
	elseif so.Shu == "Obi" then
		return obiSo(dogu, so, kami, momo, hito)
	elseif so.Shu == "Kami" then
		return kamiSo(dogu, so, at, kami, momo)
	end
	return nil
end

return { HIKARI = HIKARI, mukiCf = mukiCf, kageOf = kageOf, sakiNoSenko = sakiNoSenko, egakiOf = egakiOf }
