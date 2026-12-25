--!strict
-- 武器種と奥義ごとの技の見た目（Config の WazaMitame 節。#596）の描き手。通常攻撃・チャージ攻撃の段と返し・奥義に書いた「層」を、
-- 層の合わせる判定（Hit）の時刻に描く。武器種・人物の分岐は書かず、足りる種類（Shu）を組み合わせる。
--
-- - Fude 筆の跡の弧。横（Yoko）は右が正、縦（Tate）は上が正の角度で、Kara から Made へ走る。体の周りの大きい弧は数本に分ける。
--   前の面（Mae。#600）は、Zenpo だけ前に立てた面に、上を 0 度・右を正として描く
-- - Obi 前へまっすぐ伸びる紙の帯。真ん中の太い帯と、左右へふくらむ細い帯。Zenpo から始め、Ue 度だけ上へ向ける
-- - Kami 体の周りへ広がる紙の輪。Mae があれば、当たりまで頭の上で小さく回す
--   （Fude・Obi・Kami を描くのは KataFude。型の描き手と共通。#614）
-- - Usagi・Kitsune・Doku・Hinoko 前の地面から跳ね上がる兎・狐火・毒の雫・火の粉の粒
-- - Fuda 体から Kara〜Made の向きへ、同じ間隔で並んで飛ぶ呪符（#597。360 度なら周りへ一回り）
-- - Honoo Kara〜Made の扇か輪の中を、内から外へ噴き上がる炎（#597）
-- - Ikimono 描いた生き物が動いて当たる（WazaIkimono。#600）
-- - Shime 締めの一撃。芯の閃光・地面の衝撃・飛び散る切れ端・縁の煙・明かり（WazaShime。#649）
-- - Kata 敵将の型の描き手（KataEgaku）を、描き手を変えずにそのまま呼ぶ。Yaw があれば、向きを回した見えない台を体の代わりに渡す。
--   Subete なら、合わせる判定 1 つでなく技の判定を全部渡し、当たりのたびに呼ぶ（回ごとに見た目の変わる乱舞）
--
-- 当たりの前に行動が替わったら（キャンセル・被弾）、まだ当たっていない層はその場で片付け、当たった層は消えるまで残す。
-- 倒れた後はコントローラーが koshin を呼ばないので、yameru の時に片付けの時刻も決める

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local GuardCounter = require(ReplicatedStorage.Shared.GuardCounter)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataFude = require(script.Parent.Parent.KataFude)
local KataKazari = require(script.Parent.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)
local WazaIkimono = require(script.Parent.Parent.WazaIkimono)
local WazaShime = require(script.Parent.Parent.WazaShime)

type So = Config.WazaMitameSoDef
type Kumi = Config.WazaMitameKumiDef
type Bamen = WazaEgakuDogu.Bamen
type Egaki = KataFude.Egaki

-- 一筆の絵（WazaMitameKumiDef の Hito の名前から）
local HITO = { Omoi = KataKazari.E.HITO_OMOI, Yaiba = KataKazari.E.HITO_YAIBA }
local UE = Vector3.new(0, 1, 0)
-- 兎: 大きさ・散る角度（度）・跳ね上がる速さ・落ちる速さ・土煙の数
local USAGI_OKISA = 2.6
local USAGI_CHIRU = 12
local USAGI_HAYASA = NumberRange.new(20, 30)
local USAGI_OCHIRU = 46
local USAGI_KEMURI = 6
-- 地面から跳ね上がる粒（種類 Shu ごと）: 2 つの粒の元の絵・大きさ・散る角度（度）と、白黒の絵を層の 2 色で染めるか
type Haneru = { e: { ArashiDogu.E }, okisa: number, chiru: number, someru: boolean? }
local HANERU: { [string]: Haneru } = {
	Usagi = { e = { ArashiDogu.USAGI, ArashiDogu.USAGI_HIDARI }, okisa = USAGI_OKISA, chiru = USAGI_CHIRU },
	Kitsune = { e = { ArashiDogu.KITSUNE_AKA, ArashiDogu.HONOO_AKA }, okisa = USAGI_OKISA, chiru = USAGI_CHIRU },
	Doku = { e = { ArashiDogu.DOKU_EKI, ArashiDogu.DOKU_SHIBUKI }, okisa = 1.9, chiru = 34, someru = true },
	Hinoko = { e = { ArashiDogu.HIBANA, ArashiDogu.HIBANA }, okisa = 0.8, chiru = 48 },
}
-- 飛ぶ呪符: 絵（2×2 の格子に 4 種）と絵の中の札の傾き（度。同じだけ回してまっすぐにする）・絵の大きさ・体からの始まり・
-- 端の札の遅れ（飛ぶ秒に対して）・飛ぶ間の持ち上がり・燃える色へ染める割合・残光の幅と秒・着いた所の火の粉の数
local FUDA_E: ArashiDogu.E = {
	image = KataKazari.E.OFUDA,
	koma = 2,
	layout = Enum.ParticleFlipbookLayout.Grid2x2,
	px = 256,
}
local FUDA_KAKU = { -3.6, -12.7, -4, -12.7 }
local FUDA_OKISA = 2.5
local FUDA_HAJIME = 1.4
local FUDA_OKURE = 0.4
local FUDA_AGARU = 0.6
local FUDA_SOMERU = 0.6
local FUDA_ZANKO_HABA = 0.7
local FUDA_ZANKO_BYO = 0.14
local FUDA_HINOKO = 4
-- 噴き上がる炎: 炎 1 か所の粒の数・火の粉の数・体の近くを空ける半径・同じフレームに噴く所の上限・待たせた粒を出し切る秒
local HONOO_TSUBU = 2
local HONOO_HINOKO = 3
local HONOO_UCHI = 2.5
local HONOO_IKE = 6
local HONOO_AMARI = 0.13
-- 炎の点を扇の中に散らす、向きの刻み（黄金比）
local HONOO_KIZAMI = 0.618
-- 当たりを過ぎてから知った層を、出し始める遅れの上限（秒）
local OKURE = 0.25
-- 敵将の型の描き手が、見せ終わった後に片付けるまでの余り（秒）
local KATA_AMARI = 0.5

type Ban = {
	-- 当たりの時刻の並び（ふつうの層は 1 つ）
	jikoku: { number },
	-- 片付ける時刻（行動を始めてからの秒）
	owari: number,
	egaki: Egaki,
	-- もう出した当たりの数
	deta: number,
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
	elseif bamen.action == GuardCounter.ACTION then
		return kumi.GuardCounter, kumi
	end
	local dan = if bamen.action == "Attack"
		then kumi.Attack
		elseif bamen.action == "ChargeKogeki" then kumi.ChargeKogeki
		else nil
	return if dan then dan[bamen.step or 1] else nil, kumi
end

-- 前の地面から跳ね上がる粒（絵は種類ごとの HANERU）。粒の元は、行動の始めに作っておく（作ったフレームの粒は、置き直す前の所から出る）
local function haneruSo(so: So, kami: Color3, momo: Color3): Egaki
	local hirosa = so.Haba or 5
	local haneru = HANERU[so.Shu]
	local okisa = haneru.okisa
	local dai: { Part } = {}
	local tsubu: { ParticleEmitter } = {}
	for index, e in haneru.e do
		local part = WazaEgakuDogu.dai("KataWazaHaneru")
		part.Size = Vector3.new(hirosa, 0.2, hirosa)
		dai[index] = part
		tsubu[index] = ArashiDogu.tsubu(part, {
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, okisa * 0.5),
				NumberSequenceKeypoint.new(0.15, okisa),
				NumberSequenceKeypoint.new(1, okisa),
			}),
			Color = ColorSequence.new(
				if haneru.someru then (if index == 1 then momo else kami) else Color3.new(1, 1, 1)
			),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.75, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Lifetime = NumberRange.new(so.Nokori * 0.8, so.Nokori),
			Speed = USAGI_HAYASA,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(haneru.chiru, haneru.chiru),
			Acceleration = Vector3.new(0, -USAGI_OCHIRU, 0),
			Rotation = NumberRange.new(-14, 14),
		}, e)
	end
	local function oku(root: BasePart, ashimoto: number): Vector3
		local base = KataFude.mukiCf(root, ashimoto, 0.6, so.Yaw or 0) * CFrame.new(0, 0, -(so.Hankei or 5))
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
			KataFude.sakiNoSenko(dogu, so, naka + Vector3.new(0, 1.5, 0), momo, kami, UE)
		end,
		kesu = function()
			for _, part in dai do
				part:Destroy()
			end
		end,
	}
end

-- 体から Kara〜Made の向きへ並んで飛ぶ呪符。Kara の側の札から順に出て、着いた所で火の粉になって消える
local function fudaSo(so: So, momo: Color3): Egaki
	local function atari(root: BasePart, ashimoto: number)
		local dogu = WazaEgakuDogu.dogu
		local base = KataFude.mukiCf(root, ashimoto, so.Takasa or 3.4, so.Yaw or 0)
		local dai = WazaEgakuDogu.dai("KataWazaFuda")
		dai.Position = base.Position
		local kara, made = so.Kara or 0, so.Made or 0
		local kazu = math.max(so.Kazu or 3, 1)
		-- 一回りなら、終わりの札が始めの札に重ならないように並べる
		local kizami = (made - kara) / (if math.abs(made - kara) >= 360 then kazu else math.max(kazu - 1, 1))
		local hankei = so.Hankei or 10
		local list: { { fuda: ArashiDogu.Fuda, muki: Vector3, okure: number, kaku: number, zanko: { Attachment }, tsuita: boolean } } =
			{}
		for index = 1, kazu do
			local muki = WazaEgakuDogu.katamukeru(base.LookVector, math.rad(kara + kizami * (index - 1)), 0)
			local moto = base.Position + muki * FUDA_HAJIME
			local zanko: { Attachment } = {}
			for ban, soto in { FUDA_ZANKO_HABA / 2, -FUDA_ZANKO_HABA / 2 } do
				local ten = Instance.new("Attachment")
				ten.Parent = dai
				ten.WorldPosition = moto + Vector3.new(0, soto, 0)
				zanko[ban] = ten
			end
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = zanko[1], zanko[2]
			trail.FaceCamera = true
			trail.LightEmission = KataFude.HIKARI
			trail.LightInfluence = 0
			trail.Lifetime = FUDA_ZANKO_BYO
			trail.MinLength = 0.05
			trail.Color = ColorSequence.new(momo)
			trail.Transparency = NumberSequence.new(0.25, 1)
			trail.WidthScale = NumberSequence.new(1, 0.15)
			trail.Parent = dai
			table.insert(list, {
				fuda = ArashiDogu.fuda(dai, FUDA_E, index, Color3.new(1, 1, 1)),
				muki = muki,
				okure = so.Nobi * FUDA_OKURE * (index - 1) / math.max(kazu - 1, 1),
				kaku = FUDA_KAKU[(index - 1) % #FUDA_KAKU + 1],
				zanko = zanko,
				tsuita = false,
			})
		end
		dogu.tasu({
			hajime = os.clock(),
			nagasa = so.Nobi * (1 + FUDA_OKURE) + so.Nokori,
			koshin = function(t: number)
				for _, item in list do
					local u = (t - item.okure) / so.Nobi
					if u < 0 then
						continue
					end
					local susumi = 1 - (1 - math.min(u, 1)) ^ 2
					local ichi = base.Position
						+ item.muki * (FUDA_HAJIME + (hankei - FUDA_HAJIME) * susumi)
						+ Vector3.new(0, FUDA_AGARU * math.sin(math.pi * susumi), 0)
					for ban, ten in item.zanko do
						ten.WorldPosition = ichi + Vector3.new(0, FUDA_ZANKO_HABA * (1.5 - ban), 0)
					end
					local kieru = math.clamp((t - item.okure - so.Nobi) / so.Nokori, 0, 1)
					if u >= 1 and not item.tsuita then
						item.tsuita = true
						item.fuda.label.ImageColor3 = Color3.new(1, 1, 1):Lerp(momo, FUDA_SOMERU)
						dogu.chirasu(ichi, dogu.KIRAMEKI, momo, FUDA_HINOKO, 0.7, 6)
					end
					local katamuki = ArashiDogu.gamenKakudoOf(item.muki) + item.kaku
					ArashiDogu.fudaWoOku(dogu, item.fuda, ichi, FUDA_OKISA, kieru, katamuki)
				end
			end,
			kesu = function()
				dai:Destroy()
			end,
		})
	end
	return { atari = atari, kesu = function() end }
end

-- 扇か輪の中を、内から外へ Nobi 秒で噴き上がる炎と火の粉。Haba は炎の大きさ、Kazu は噴く所の数、Nokori は炎の消えるまでの秒
local function honooSo(so: So, kami: Color3, momo: Color3): Egaki
	local okisa = so.Haba or 3
	local dai = WazaEgakuDogu.dai("KataWazaHonoo")
	local ike = WazaEgakuDogu.ike(dai, HONOO_IKE, {
		honoo = {
			atai = {
				Size = WazaEgakuDogu.narabi({ { 0, okisa * 0.6 }, { 0.35, okisa }, { 1, okisa * 0.36 } }),
				Transparency = WazaEgakuDogu.narabi({ { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(so.Nokori * 0.6, so.Nokori),
				Speed = NumberRange.new(4, 9),
				Rotation = NumberRange.new(-15, 15),
				SpreadAngle = Vector2.new(14, 14),
				EmissionDirection = Enum.NormalId.Front,
			},
			e = ArashiDogu.HONOO_AKA,
		},
		hinoko = {
			atai = {
				Texture = WazaEgakuDogu.dogu.KIRAMEKI,
				Color = ColorSequence.new(kami, momo),
				LightEmission = 1,
				Size = NumberSequence.new(0.6, 0),
				Lifetime = NumberRange.new(so.Nokori * 0.7, so.Nokori * 1.2),
				Speed = NumberRange.new(9, 17),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Front,
			},
		},
	})
	return {
		atari = function(root: BasePart, ashimoto: number)
			local dogu = WazaEgakuDogu.dogu
			local base = KataFude.mukiCf(root, ashimoto, so.Takasa or 0.3, so.Yaw or 0)
			dai.Position = base.Position
			local kara, made = so.Kara or 0, so.Made or 0
			local kazu = math.max(so.Kazu or 12, 1)
			local hankei = so.Hankei or 10
			local tsugi = 1
			dogu.tasu({
				hajime = os.clock(),
				nagasa = so.Nobi + HONOO_AMARI,
				koshin = function(t: number)
					while tsugi <= kazu and t >= so.Nobi * (tsugi - 1) / kazu do
						-- 内から外へ、面積に合わせて並べる（外ほど多い）
						local r = HONOO_UCHI + (hankei - HONOO_UCHI) * math.sqrt((tsugi - 0.5) / kazu)
						local kaku = kara + (made - kara) * ((tsugi * HONOO_KIZAMI) % 1)
						local ichi = base.Position + WazaEgakuDogu.katamukeru(base.LookVector, math.rad(kaku), 0) * r
						local nokosu = ArashiDogu.herasu(dogu, ichi, okisa / 2)
						WazaEgakuDogu.utsu(ike, "honoo", ichi, Vector3.yAxis, HONOO_TSUBU * nokosu)
						WazaEgakuDogu.utsu(ike, "hinoko", ichi, Vector3.yAxis, HONOO_HINOKO * nokosu)
						tsugi += 1
					end
					WazaEgakuDogu.susumeru(ike)
				end,
				kesu = function() end,
			})
			KataFude.sakiNoSenko(dogu, so, (base * CFrame.new(0, 2, -hankei * 0.6)).Position, momo, kami, UE)
		end,
		kesu = function()
			dai:Destroy()
		end,
	}
end

-- 敵将の型の描き手を、この技の判定 1 つ（Subete なら全部）で呼ぶ
local function kataSo(so: So, hit: Config.HitDef, at: number, kumi: Kumi, bamen: Bamen): Egaki
	local dogu = WazaEgakuDogu.dogu
	local kata: any = { Hits = bamen.timeline.Hits }
	local timeline: any = bamen.timeline
	if not so.Subete then
		-- 描き手へ渡す判定は 1 つだけ。時刻は当たりの時刻（at）が予備動作の終わりになるように組む
		local tada: any = table.clone(hit)
		tada.Delay = nil
		tada.Repeat = nil
		tada.Interval = nil
		kata = { Hits = { tada } }
		timeline = table.clone(bamen.timeline)
		timeline.Startup = at
		timeline.Hits = kata.Hits
	end
	local yaw = so.Yaw or 0
	-- 向きを回す時は、体の代わりに置く見えない台
	local kawari = if yaw ~= 0 then WazaEgakuDogu.dai("KataWazaMuki") else nil
	local jotai: KataEgakuDogu.Jotai = { at = at, kata = so.Kata or "", mae = 0, chijimu = 0, koshin = nil, kesu = {} }
	local function moto(root: BasePart): BasePart
		if kawari then
			kawari.CFrame = KataFude.mukiCf(root, root.Position.Y, 0, yaw)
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
			O = so.O,
			Fude = so.Fude,
			ShimeBetsu = so.ShimeBetsu,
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
		atari = function(root: BasePart, ashimoto: number, ban: number, kazu: number)
			ba.root = moto(root)
			ba.ashimoto = ashimoto
			for _, egakite in list do
				if egakite.atari then
					egakite.atari(dogu, ba, ban, kazu)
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

-- 描いた生き物
local function ikimonoSo(so: So, momo: Color3, bamen: Bamen): Egaki
	return {
		atari = function(root: BasePart, ashimoto: number)
			WazaIkimono.dasu(so, KataFude.mukiCf(root, ashimoto, so.Takasa or 3, so.Yaw or 0), bamen, root, momo)
		end,
		koshin = function()
			WazaIkimono.kamaeru(so, bamen)
		end,
		kesu = function() end,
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
		local hito = if kumi.Hito then HITO[kumi.Hito] else KataKazari.E.HITO
		for _, so in sos do
			local hit = hits[so.Hit]
			if not hit then
				continue
			end
			local kami, momo = dogu.iroOf(so.Iro or kumi.Iro), dogu.iroOf(so.Iro2 or kumi.Iro2)
			local fude = KataFude.egakiOf(dogu, so, hit.at, kami, momo, hito)
			local egaki = if fude
				then fude
				elseif HANERU[so.Shu] then haneruSo(so, kami, momo)
				elseif so.Shu == "Fuda" then fudaSo(so, momo)
				elseif so.Shu == "Honoo" then honooSo(so, kami, momo)
				elseif so.Shu == "Ikimono" then ikimonoSo(so, momo, bamen)
				elseif so.Shu == "Shime" then WazaShime.egakiOf(so, kami, momo)
				else kataSo(so, hit.hit, hit.at, kumi, bamen)
			local nokoru = if so.Shu == "Kata"
				then math.max(so.Nobi + so.Nokori, so.NamiByo or 0) + KATA_AMARI
				else so.Nobi + so.Nokori
			-- 当たりより Hayame 秒早く描き始める層（構えの間に描く線）
			local jikoku = { math.max(hit.at - (so.Hayame or 0), 0) }
			if so.Subete then
				jikoku = {}
				for index, item in hits do
					jikoku[index] = item.at
				end
			end
			local shimai = jikoku[#jikoku]
			table.insert(list, { jikoku = jikoku, owari = shimai + nokoru, egaki = egaki, deta = 0, kieta = false })
			saigo = math.max(saigo, shimai)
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
				local kazu = #ban.jikoku
				while ban.deta < kazu and t >= ban.jikoku[ban.deta + 1] do
					ban.deta += 1
					if t - ban.jikoku[ban.deta] <= OKURE then
						ban.egaki.atari(root, ashimoto, ban.deta, kazu)
					elseif kazu == 1 then
						kesu(ban)
					end
				end
				if ban.egaki.koshin and not ban.kieta then
					ban.egaki.koshin(t, root, ashimoto)
				end
			end
			return nokoru
		end,
		yameru = function(t: number)
			for _, ban in list do
				if ban.deta >= #ban.jikoku then
					task.delay(math.max(ban.owari - t, 0), kesu, ban)
				else
					kesu(ban)
				end
			end
		end,
	}
end

return { joken = joken, hajime = hajime, wasureru = function(_character: Model) end } :: WazaEgakuDogu.Egakite
