--!strict
-- 武器種と奥義ごとの技の見た目（Config の WazaMitame 節。#596）の描き手。通常攻撃・チャージ攻撃の段と奥義ごとに書いた「層」を、
-- 層の合わせる判定（Hit）の時刻に描く。武器種・人物の分岐は書かず、足りる種類（Shu）を組み合わせる。
--
-- - Fude 筆の跡の弧。横（Yoko）は右が正、縦（Tate）は上が正の角度で、Kara から Made へ走る。体の周りの大きい弧は数本に分ける
-- - Obi 前へまっすぐ伸びる紙の帯。真ん中の太い帯と、左右へふくらむ細い帯
-- - Kami 体の周りへ広がる紙の輪。Mae があれば、当たりまで頭の上で小さく回す
-- - Usagi 前の地面から跳ね上がる兎の粒
-- - Kata 敵将の型の描き手（KataEgaku）を、描き手を変えずにそのまま呼ぶ。Yaw があれば、向きを回した見えない台を体の代わりに渡す
--
-- 当たりの前に行動が替わったら（キャンセル・被弾）、まだ当たっていない層はその場で片付け、当たった層は消えるまで残す。
-- 倒れた後はコントローラーが koshin を呼ばないので、yameru の時に片付けの時刻も決める

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

type So = Config.WazaMitameSoDef
type Kumi = Config.WazaMitameKumiDef
type Bamen = WazaEgakuDogu.Bamen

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
-- 弧の終わりを走りきる少し前に見せ切る倍率
local HASHIRI = 1.2
-- 帯の先の閃光: 消えるまでの秒・奥へずらす長さ・粒の数
local SENKO_BYO = 0.22
local SENKO_OKU = 1.5
local SENKO_TSUBU = 10
-- 前へ伸びる帯: 体からの始まり・左右のふくらみ・真ん中の帯の持ち上がり
local OBI_HAJIME = 1
local OBI_FUKURAMI = 2.6
local OBI_AGARU = 0.8
-- 紙の輪: 始めの半径の割合・内の輪の半径・幅の割合・回る速さ（ラジアン/秒）・当たりの前の輪の高さと、開く秒
local WA_HAJIME = 0.25
local WA_UCHI = 0.8
local WA_UCHI_HABA = 0.55
local WA_MAWARU = 5
local WA_MAE_MAWARU = 14
local WA_MAE_TAKASA = 6.6
local WA_MAE_BYO = 0.12
-- 兎: 大きさ・跳ね上がる速さ・落ちる速さ・土煙の数
local USAGI_OKISA = 2.6
local USAGI_HAYASA = NumberRange.new(20, 30)
local USAGI_OCHIRU = 46
local USAGI_KEMURI = 6
-- 当たりを過ぎてから知った層を、出し始める遅れの上限（秒）
local OKURE = 0.25
-- 敵将の型の描き手が、見せ終わった後に片付けるまでの余り（秒）
local KATA_AMARI = 0.5

-- 層 1 つの見た目。atari は当たりの時刻に 1 回、koshin は毎フレーム、kesu は片付け（1 回だけ呼ぶ）
type Egaki = {
	atari: (root: BasePart, ashimoto: number) -> (),
	koshin: ((t: number, root: BasePart, ashimoto: number) -> ())?,
	kesu: () -> (),
}
type Ban = {
	at: number,
	-- 片付ける時刻（行動を始めてからの秒）
	owari: number,
	egaki: Egaki,
	deta: boolean,
	kieta: boolean,
}

local function sosOf(bamen: Bamen): ({ So }?, Kumi?)
	local kumi: Kumi? = if bamen.action == "Ougi"
		then Config.WazaMitame.Ougi[bamen.definition.ougi]
		else Config.WazaMitame.Bukishu[bamen.definition.bukishu]
	if not kumi then
		return nil, nil
	end
	if bamen.action == "Ougi" then
		return kumi.Ougi, kumi
	end
	local dan = if bamen.action == "Attack"
		then kumi.Attack
		elseif bamen.action == "ChargeKogeki" then kumi.ChargeKogeki
		else nil
	return if dan then dan[bamen.step or 1] else nil, kumi
end

-- 体の足もとの上 takasa に置いた、体の水平の向き（yaw 度だけ右へ回す）の CFrame
local function mukiCf(root: BasePart, ashimoto: number, takasa: number, yaw: number): CFrame
	local mae = WazaEgakuDogu.mukiOf(root)
	if yaw ~= 0 then
		mae = WazaEgakuDogu.katamukeru(mae, math.rad(yaw), 0)
	end
	local ichi = Vector3.new(root.Position.X, ashimoto + takasa, root.Position.Z)
	return CFrame.lookAt(ichi, ichi + mae)
end

local function sakiNoSenko(so: So, ichi: Vector3, iro: Color3, tsubuIro: Color3)
	if not so.Senko then
		return
	end
	local dogu = WazaEgakuDogu.dogu
	KataKazari.senko(dogu, ichi, iro, so.Senko, SENKO_BYO, SENKO_OKU, KataKazari.E.SHOGEKI_HOSO)
	dogu.chirasu(ichi, dogu.KIRAMEKI, tsubuIro, SENKO_TSUBU, 0.7, 9)
end

-- 帯の並びを、Nobi 秒で端から端へ走らせ、Nokori 秒で薄れさせる。list の a〜b は、その帯が全体の走りの中で受け持つ割合
type Suji = { obi: KataKazari.Obi, a: number, b: number, okure: number, mannaka: Vector3, toumei: number }
local function hashiraseru(so: So, list: { Suji }, owari: (() -> ())?)
	local dogu = WazaEgakuDogu.dogu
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
				local toumei = dogu.toumeiOf(suji.toumei, kosa)
				local susumi = math.clamp((t / so.Nobi - suji.okure) * HASHIRI, 0, 1)
				local made = math.clamp((susumi - suji.a) / (suji.b - suji.a), 0, 1)
				local usui = toumei + math.max(TEMAE - toumei, 0) * dogu.temaeOf(suji.mannaka, TEMAE_HABA)
				KataKazari.obiWoMiseru(suji.obi, made, usui)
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

-- 筆の跡の弧
local function fude(so: So, kami: Color3, momo: Color3): Egaki
	local function atari(root: BasePart, ashimoto: number)
		local dogu = WazaEgakuDogu.dogu
		local kara, made = so.Kara or 0, so.Made or 0
		local hankei, haba = so.Hankei or 6, so.Haba or 2
		local fueru = made > kara
		-- 帯は、弧の面の中の角度（左が正・下が正）が増える向きへ走る。右へ・上へ走る弧は、面を裏返して同じ向きにする
		local katamuki = math.rad(so.Katamuki or 0) * (if fueru then 1 else -1)
		local base = mukiCf(root, ashimoto, so.Takasa or 3, so.Yaw or 0)
			* CFrame.Angles(0, 0, katamuki + (if so.Men == "Tate" then math.pi / 2 else 0))
			* CFrame.Angles(0, 0, if fueru then math.pi else 0)
		local hajime = math.rad(if fueru then kara else -kara)
		local hiraki = math.rad(math.abs(made - kara))
		local hon = math.max(math.ceil(math.deg(hiraki) / HIRAKI_MAX), 1)
		local list: { Suji } = {}
		local function hosoruOf(a: number): number
			return 1 + (SAKI_HABA - 1) * a
		end
		for ban = 1, hon do
			local a, b = (ban - 1) / hon, ban / hon
			local naka = hajime + hiraki * (a + b) / 2
			local mannaka = (base * CFrame.Angles(0, naka, 0) * CFrame.new(0, 0, -hankei)).Position
			for index, item in
				{
					{ hankei = hankei, haba = haba, okure = 0, kara = kami, made = momo },
					{
						hankei = hankei,
						haba = haba * SHITAJI_HABA,
						okure = 0,
						kara = kami,
						made = kami,
						shitaji = true,
					},
					{
						hankei = hankei * SOE_HANKEI,
						haba = haba * SOE_HABA,
						okure = SOE_OKURE,
						kara = momo,
						made = momo,
					},
				} :: { { hankei: number, haba: number, okure: number, kara: Color3, made: Color3, shitaji: boolean? } }
			do
				local obi = KataKazari.koObi(
					dogu,
					base,
					item.hankei,
					naka,
					hiraki / hon,
					item.haba * hosoruOf(a),
					item.haba * hosoruOf(b),
					if item.shitaji then "" else KataKazari.E.KASURE,
					item.kara,
					if item.shitaji then SHITAJI_HIKARI else HIKARI
				)
				obi.beam.FaceCamera = true
				if index == 1 then
					obi.beam.Color = ColorSequence.new(kami:Lerp(momo, a), kami:Lerp(momo, b))
				end
				table.insert(list, {
					obi = obi,
					a = a,
					b = b,
					okure = item.okure,
					mannaka = mannaka,
					toumei = if item.shitaji then SHITAJI_TOUMEI else TOUMEI,
				})
			end
		end
		local saki = (base * CFrame.Angles(0, hajime + hiraki, 0) * CFrame.new(0, 0, -hankei)).Position
		hashiraseru(so, list, function()
			sakiNoSenko(so, saki, momo, kami)
		end)
	end
	return { atari = atari, kesu = function() end }
end

-- 前へまっすぐ伸びる紙の帯
local function obiSo(so: So, kami: Color3, momo: Color3): Egaki
	local function atari(root: BasePart, ashimoto: number)
		local dogu = WazaEgakuDogu.dogu
		local base = mukiCf(root, ashimoto, so.Takasa or 3, so.Yaw or 0)
		local hankei, haba = so.Hankei or 10, so.Haba or 2
		local a = (base * CFrame.new(0, 0, -OBI_HAJIME)).Position
		local b = (base * CFrame.new(0, 0, -hankei)).Position
		local mannaka = a:Lerp(b, 0.5)
		local list: { Suji } = {}
		-- 真ん中は少し持ち上がり、左右の細い帯は外へふくらんで先で寄る
		for index, fukurami in
			{
				Vector3.new(0, OBI_AGARU, 0),
				Vector3.new(OBI_FUKURAMI, 0, 0),
				Vector3.new(-OBI_FUKURAMI, 0, 0),
				Vector3.new(0, OBI_AGARU, 0),
			}
		do
			local shitaji = index == 4
			local futoi = index == 1 or shitaji
			local iro = if futoi then kami else momo
			local w = if shitaji then haba * SHITAJI_HABA elseif futoi then haba else haba * SOE_HABA
			local image = if shitaji then "" else KataKazari.E.KASURE
			local obi = KataKazari.obi(dogu, a, b, w * 0.7, w, image, iro, if shitaji then SHITAJI_HIKARI else HIKARI)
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
				obi.beam.Color = ColorSequence.new(kami, momo)
			end
			table.insert(list, {
				obi = obi,
				a = 0,
				b = 1,
				okure = if futoi then 0 else SOE_OKURE,
				mannaka = mannaka,
				toumei = if shitaji then SHITAJI_TOUMEI else TOUMEI,
			})
		end
		hashiraseru(so, list, function()
			sakiNoSenko(so, b, momo, kami)
		end)
	end
	return { atari = atari, kesu = function() end }
end

-- 体の周りへ広がる紙の輪
local function kamiSo(so: So, at: number, kami: Color3, momo: Color3): Egaki
	local dogu = WazaEgakuDogu.dogu
	local haba, hankei = so.Haba or 2, so.Hankei or 10
	local wa: { KataKazari.Wa } = {
		KataKazari.wa(dogu, haba, KataKazari.E.KASURE, kami, HIKARI),
		KataKazari.wa(dogu, haba * WA_UCHI_HABA, KataKazari.E.KASURE, momo, HIKARI),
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

-- 前の地面から跳ね上がる兎の粒。粒の元は、行動の始めに作っておく（作ったフレームの粒は、置き直す前の所から出る）
local function usagiSo(so: So, kami: Color3, momo: Color3): Egaki
	local hirosa = so.Haba or 5
	local dai: { Part } = {}
	local tsubu: { ParticleEmitter } = {}
	for index, e in { ArashiDogu.USAGI, ArashiDogu.USAGI_HIDARI } do
		local part = WazaEgakuDogu.dai("KataWazaUsagi")
		part.Size = Vector3.new(hirosa, 0.2, hirosa)
		dai[index] = part
		tsubu[index] = ArashiDogu.tsubu(part, {
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, USAGI_OKISA * 0.5),
				NumberSequenceKeypoint.new(0.15, USAGI_OKISA),
				NumberSequenceKeypoint.new(1, USAGI_OKISA),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.75, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Lifetime = NumberRange.new(so.Nokori * 0.8, so.Nokori),
			Speed = USAGI_HAYASA,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(12, 12),
			Acceleration = Vector3.new(0, -USAGI_OCHIRU, 0),
			Rotation = NumberRange.new(-14, 14),
		}, e)
	end
	local function oku(root: BasePart, ashimoto: number): Vector3
		local base = mukiCf(root, ashimoto, 0.6, so.Yaw or 0) * CFrame.new(0, 0, -(so.Hankei or 5))
		for _, part in dai do
			part.CFrame = base
		end
		return base.Position
	end
	return {
		koshin = function(_t: number, root: BasePart, ashimoto: number)
			oku(root, ashimoto)
		end,
		atari = function(root: BasePart, ashimoto: number)
			local dogu = WazaEgakuDogu.dogu
			local naka = oku(root, ashimoto)
			local kazu = so.Kazu or 4
			for index, item in tsubu do
				item:Emit(math.floor((kazu + index - 1) / 2))
			end
			dogu.chirasu(naka, dogu.KEMURI, momo, USAGI_KEMURI, 1.6, 8)
			sakiNoSenko(so, naka + Vector3.new(0, 1.5, 0), momo, kami)
		end,
		kesu = function()
			for _, part in dai do
				part:Destroy()
			end
		end,
	}
end

-- 敵将の型の描き手を、この技の判定 1 つで呼ぶ
local function kataSo(so: So, hit: Config.HitDef, at: number, kumi: Kumi, bamen: Bamen): Egaki
	local dogu = WazaEgakuDogu.dogu
	-- 描き手へ渡す判定は 1 つだけ。時刻は当たりの時刻（at）が予備動作の終わりになるように組む
	local tada: any = table.clone(hit)
	tada.Delay = nil
	tada.Repeat = nil
	tada.Interval = nil
	local kata: any = { Hits = { tada } }
	local timeline: any = table.clone(bamen.timeline)
	timeline.Startup = at
	timeline.Hits = kata.Hits
	local yaw = so.Yaw or 0
	-- 向きを回す時は、体の代わりに置く見えない台
	local kawari = if yaw ~= 0 then WazaEgakuDogu.dai("KataWazaMuki") else nil
	local jotai: KataEgakuDogu.Jotai = { at = at, kata = so.Kata or "", mae = 0, chijimu = 0, koshin = nil, kesu = {} }
	local function moto(root: BasePart): BasePart
		if kawari then
			kawari.CFrame = mukiCf(root, root.Position.Y, 0, yaw)
			return kawari
		end
		return root
	end
	local ba: KataEgakuDogu.Bamen = {
		model = bamen.character,
		root = moto(bamen.root),
		ashimoto = WazaEgakuDogu.ashimotoOf(bamen.character, bamen.root),
		hankei = so.Hankei or KataEnshutsu.hankeiOf(kata) or 10,
		def = {
			Kind = so.Kata or "",
			Iro = so.Iro or kumi.Iro,
			Iro2 = so.Iro2 or kumi.Iro2,
			Kazu = so.Kazu or 1,
			Nobi = so.Nobi,
			Nokori = so.Nokori,
			Gamen = 0,
			GamenByo = 0,
			Yure = 0,
			Ushiro = so.Ushiro,
		},
		kata = kata,
		timeline = timeline,
		namiByo = so.NamiByo or 0,
		jotai = jotai,
	}
	local list: { KataEgakuDogu.Egakite } = {}
	for _, kind in { so.Kata, so.Kasane } :: { string } do
		local egakite = WazaEgakuDogu.kataNoEgakite(kind)
		if egakite then
			table.insert(list, egakite)
		end
	end
	-- 続いている見た目を動かす関数の置き場（jotai.koshin）は 1 つなので、描き手ごとに受け取って順に呼ぶ
	local koshinList: { (t: number, root: BasePart, ashimoto: number) -> () } = {}
	for _, egakite in list do
		if egakite.hajime then
			jotai.koshin = nil
			egakite.hajime(dogu, ba)
			if jotai.koshin then
				table.insert(koshinList, jotai.koshin)
			end
		end
	end
	return {
		koshin = function(t: number, root: BasePart, ashimoto: number)
			local ne = moto(root)
			for _, koshin in koshinList do
				koshin(t, ne, ashimoto)
			end
		end,
		atari = function(root: BasePart, ashimoto: number)
			ba.root = moto(root)
			ba.ashimoto = ashimoto
			for _, egakite in list do
				if egakite.atari then
					egakite.atari(dogu, ba, 1, 1)
				end
			end
		end,
		kesu = function()
			for _, kesu in jotai.kesu do
				kesu()
			end
			if kawari then
				kawari:Destroy()
			end
		end,
	}
end

local function joken(bamen: Bamen): boolean
	local sos = sosOf(bamen)
	return sos ~= nil and #sos > 0
end

local function hajime(bamen: Bamen): WazaEgakuDogu.Kai
	local dogu = WazaEgakuDogu.dogu
	local sos, kumi = sosOf(bamen)
	local hits = ActionState.hits(bamen.timeline)
	local list: { Ban } = {}
	local saigo = 0
	if sos and kumi then
		for _, so in sos do
			local hit = hits[so.Hit]
			if not hit then
				continue
			end
			local kami, momo = dogu.iroOf(so.Iro or kumi.Iro), dogu.iroOf(so.Iro2 or kumi.Iro2)
			local egaki = if so.Shu == "Fude"
				then fude(so, kami, momo)
				elseif so.Shu == "Obi" then obiSo(so, kami, momo)
				elseif so.Shu == "Kami" then kamiSo(so, hit.at, kami, momo)
				elseif so.Shu == "Usagi" then usagiSo(so, kami, momo)
				else kataSo(so, hit.hit, hit.at, kumi, bamen)
			local nokoru = if so.Shu == "Kata"
				then math.max(so.Nobi + so.Nokori, so.NamiByo or 0) + KATA_AMARI
				else so.Nobi + so.Nokori
			table.insert(list, { at = hit.at, owari = hit.at + nokoru, egaki = egaki, deta = false, kieta = false })
			saigo = math.max(saigo, hit.at)
		end
	end
	local function kesu(ban: Ban)
		if not ban.kieta then
			ban.kieta = true
			ban.egaki.kesu()
		end
	end
	return {
		tsuzukuKara = saigo,
		koshin = function(t: number, root: BasePart): boolean
			local ashimoto = WazaEgakuDogu.ashimotoOf(bamen.character, root)
			local nokoru = false
			for _, ban in list do
				if ban.kieta then
					continue
				end
				if t >= ban.owari then
					kesu(ban)
					continue
				end
				nokoru = true
				if t >= ban.at and not ban.deta then
					ban.deta = true
					if t - ban.at > OKURE then
						kesu(ban)
						continue
					end
					ban.egaki.atari(root, ashimoto)
				end
				if ban.egaki.koshin then
					ban.egaki.koshin(t, root, ashimoto)
				end
			end
			return nokoru
		end,
		yameru = function(t: number)
			for _, ban in list do
				if ban.deta then
					task.delay(math.max(ban.owari - t, 0), kesu, ban)
				else
					kesu(ban)
				end
			end
		end,
	}
end

return { joken = joken, hajime = hajime, wasureru = function(_character: Model) end } :: WazaEgakuDogu.Egakite
