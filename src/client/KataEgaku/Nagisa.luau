--!strict
-- 凪紗（巻物。#470）の通常 3 段・影縫い・乱舞の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は
-- KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・予兆の印・骨の動き・
-- 巻物には触らない。影分身の術（判定なし）の写しと足元の印は BunshinController が描く。
--
-- 見分けは「巻物の紙と、そこから流れ出た墨の影」（#649。本人 2026-12-26「チャージとかが微妙」。前は光る部品の板と角柱）。
-- - NagisaUchi（通常 1 段目。巻物打ち）: 当たりで、右の腰から箱の先へ突く墨の一筆（下に濃い同じ筆）
-- - NagisaHarai（通常 2 段目。巻物払い）: 当たりで、ほどけた巻物の紙が扇の縁の内側を右から左へ走り、始めの側から抜ける
-- - NagisaMakiuchi（通常 3 段目。巻き打ち）: 当たりで、巻物の紙が体の前から箱の先の地面へ弧を描いて走る。下の地面に墨の筋。
--   カメラの小さな揺れ
-- - NagisaKagenui（チャージ。影縫い）: 予備動作で、足もとに巻物がほどけ、そこから墨の筋が蛇行しながら縁へ走る（地面に寝かせる）。
--   判定の時刻に、筋の上へ影の穂（絵の札）が噴き上がって外へ倒れ、地面へ沈む。縁へ墨の輪が走り、縫い目が筋を縫い止めて残る
-- - NagisaRanbu（乱舞）: 当たりごとに体の周りを薙ぐ帯（回るたびに向きを替える）。締めは頭の上から前の地面へ叩き付ける縦の帯と、
--   判定の半径まで広がる水色の輪。カメラを揺らす（分身は BunshinController が並べる）
-- どれも判定の形の中に収める。操作キャラの手前に重なる紙と影は透かす。乱舞の帯の形は NagisaEnshutsu.luau が決める。時刻は bamen.timeline
-- （予備動作と判定の時刻）から、帯の走る速さと残る長さは型の Enshutsu の Nobi・Nokori から決める（秒は書かない）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KohakuZan = require(ReplicatedStorage.Shared.KohakuZan)
local NagisaEnshutsu = require(ReplicatedStorage.Shared.NagisaEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 乱舞の外と内の帯の、いちばん濃いときの透明度
local SOTO_TOUMEI = 0.45
local UCHI_TOUMEI = 0.05
-- カメラから見て操作キャラの手前に重なる帯（dogu.temaeOf。#307）は透かす。重なりきった時の透明度と、重なりを見る幅
local TEMAE_TOUMEI = 0.9
local TEMAE_HABA = 2
-- 広がる輪の、地面からの高さ
local JI_UKI = 0.24
-- 輪の太さといちばん濃いときの透明度
local WA_FUTOSA = 0.5
local WA_TOUMEI = 0.2

-- 墨の一筆: 下に敷く濃い筆の幅の倍率・暗さ・透明度、上の筆の透明度
local SUMI_KAGE_HABA = 1.4
local SUMI_KAGE_KURAI = 0.72
local SUMI_KAGE_TOUMEI = 0.25
local SUMI_TOUMEI = 0.05
-- 巻物の紙: 絵 1 枚ぶんの長さ（紙の幅の倍率）、景色の明るさを受ける割合、いちばん濃いときの透明度（乱舞の巻物と同じ紙）
local KAMI_NAGASA = 4
local KAMI_HIKARI = 0.25
local KAMI_TOUMEI = 0.04
-- 巻物打ち: 筆の幅、判定の箱の奥行きに対する距離、箱の横の縁から内へ空ける幅、真ん中の高さ、右下がりの傾き（度）
local UCHI_HABA = 2.3
local UCHI_OKU = 0.62
local UCHI_FUCHI = 0.2
local UCHI_TAKASA = 3.3
local UCHI_KATAMUKI = 32
-- 巻物払い: 紙の幅・高さ・扇の縁から内へ空ける幅・両端から内へ空ける角度（度）
local HARAI_HABA = 2.2
local HARAI_TAKASA = 3.4
local HARAI_FUCHI = 1
local HARAI_HASHI = 6
-- 巻き打ち: 紙の幅と下の墨の筋の幅（判定の箱の幅の割合）、手もとの前への距離と高さ、箱の先から内へ空ける幅、手もとの立ち上がり
-- （度）、手もと側と先の側の曲がり（長さの割合。先の側が長いほど早く地面に寝る）、消え始める所（当たりから消えるまでの割合）
local MAKI_HABA = 0.78
local MAKI_SUJI_HABA = 1.25
local MAKI_MOTO = { 1.4, 3.2 }
local MAKI_SAKI = 0.6
local MAKI_KAKUDO = 15
local MAKI_MAGARI = { 0.2, 0.85 }
local MAKI_NOKORU = 0.45
-- 影縫い: 並びの向き（度。真正面の線を避けて、体と相手を隠さない）、筋の幅・地面からの高さ・蛇行の角度（度）、筋が縁へ届く
-- 予備動作の割合、紙の長さの半分・幅・ほどける予備動作の割合
local NUI_MUKI = 30
local SUJI_HABA = 1.7
local SUJI_UKI = { 0.16, 0.22, 0.28, 0.34 }
local SUJI_MAGARI = 16
local SUJI_TODOKU = 0.92
local MAKIMONO_NAGASA = 3.6
local MAKIMONO_HABA = 1.9
local MAKIMONO_HODOKU = 0.3
-- 影の穂（絵の札。ArashiDogu.KAGE）: 立つ所（円の半径の割合）、高さ、根もとの余白（絵の高さの割合）、画面の左右へしなる絵に
-- 替える境目
local KAGE_ICHI = 0.62
local KAGE_TAKASA = 8.4
local KAGE_YOHAKU = 0.06
-- 絵の明るさ（黒は黒のまま、紫のかすれと縁の藤色が、夜の暗い地面でも読める）
local KAGE_AKARUSA = 1.6
local KAGE_YOKO = 0.35
-- 穂の動き（当たりから消えるまでの割合）: 伸びきる・落ち着く・外へ倒れる・沈みきる
local KAGE_NOBIRU = 0.08
local KAGE_OCHITSUKU = 0.17
local KAGE_TAORERU = 0.42
local KAGE_SHIZUMU = 0.74
-- 予備動作の間、札を見えない濃さで、出す時と同じ大きさで出しておく（BillboardGui の絵は、初めて出してから約 0.4 秒写らない。
-- 小さく出しておくと、大きくした時に絵を読み直して、当たりの瞬間に間に合わない）
local ATATAME = 0.98
-- 墨の輪: 始めの半径、縁から内へ空ける幅、縁に着く割合、上と下の筆の幅、上が消える割合
local NUI_WA_UCHI = 2.5
local NUI_WA_FUCHI = 1
local NUI_WA_TSUKU = 0.17
local NUI_WA_HABA = { 2, 3 }
local NUI_WA_KIERU = 0.55
-- 縫い目: 幅、走り始める割合と走る割合
local NUIME_HABA = 1.6
local NUIME_HASHIRU = { 0.03, 0.12 }
-- 筋・縫い目・輪の下の墨が薄れ始める割合
local ATO_USURERU = 0.5

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local muki = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local here = root.Position
	local ashi = Vector3.new(here.X, ashimoto, here.Z)
	return CFrame.lookAt(ashi, ashi + muki)
end

-- NagisaEnshutsu の位置（前・右・高さ）を、座標 base の世界の位置にする。uki は高さに足す幅
local function ichiOf(base: CFrame, ten: NagisaEnshutsu.Ten, uki: number): Vector3
	return base * Vector3.new(ten.migi, ten.takasa + uki, -ten.mae)
end

local function narabiOf(base: CFrame, ten: { NagisaEnshutsu.Ten }): { Vector3 }
	local narabi: { Vector3 } = {}
	for index, one in ten do
		narabi[index] = ichiOf(base, one, 0)
	end
	return narabi
end

local function tsukuru(dogu: Dogu, kazu: number, color: Color3): { Part }
	local parts: { Part } = {}
	for index = 1, kazu do
		parts[index] = dogu.buhin(Vector3.new(0.1, 0.1, 1), color, 1)
	end
	return parts
end

-- 帯の部品 parts を、折れ線 narabi（部品の数 + 1 個の点）の上に置く。tatsu は帯の立つ向き、takasa は帯の高さ（hosoru なら
-- 両端を細らせる）、atsusa は厚み。miseru（0〜1）までの部品だけ見せる。操作キャラの手前に重なる部品は透かす
local function obiWoOku(
	dogu: Dogu,
	parts: { Part },
	narabi: { Vector3 },
	tatsu: Vector3,
	takasa: number,
	atsusa: number,
	toumei: number,
	hosoru: boolean,
	miseru: number
)
	local kazu = #parts
	for index, part in parts do
		local u = (index - 0.5) / kazu
		local a, b = narabi[index], narabi[index + 1]
		if u > miseru or toumei >= 0.99 or not a or not b or (b - a).Magnitude < 0.05 then
			part.Transparency = 1
			continue
		end
		local naka = (a + b) / 2
		local tate = if hosoru then takasa * KohakuZan.hosoriOf(u) else takasa
		part.Size = Vector3.new(atsusa, math.max(tate, 0.05), (b - a).Magnitude + KohakuZan.KASANE)
		part.CFrame = CFrame.lookAt(naka, b, tatsu)
		part.Transparency = toumei + math.max(TEMAE_TOUMEI - toumei, 0) * dogu.temaeOf(naka, TEMAE_HABA)
	end
end

-- 乱舞の当たりの帯。通り道を始めの端から終わりの端へ走って消える。返すのは帯の終わりの端（世界の位置）。帯が決まらなければ nil
local function obi(dogu: Dogu, bamen: Bamen, ban: number, kazu: number): Vector3?
	local def = bamen.def
	local hit = bamen.kata.Hits[1]
	local ko = if hit then NagisaEnshutsu.koOf(def.Kind, hit.Shape, def.Kazu, ban, kazu) else nil
	if not ko then
		return nil
	end
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local narabi = narabiOf(base, ko.ten)
	local tatsu = base:VectorToWorldSpace(Vector3.new(ko.tatsu.migi, ko.tatsu.takasa, -ko.tatsu.mae))
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local soto = tsukuru(dogu, #narabi - 1, iro2)
	local uchi = tsukuru(dogu, #narabi - 1, iro)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kosa = NagisaEnshutsu.kosaOf(def, t)
			local miseru = NagisaEnshutsu.miseruOf(def, t)
			local o = ko.obi
			obiWoOku(
				dogu,
				soto,
				narabi,
				tatsu,
				o.sotoTakasa,
				o.sotoAtsusa,
				dogu.toumeiOf(SOTO_TOUMEI, kosa),
				ko.hosoru,
				miseru
			)
			obiWoOku(
				dogu,
				uchi,
				narabi,
				tatsu,
				o.uchiTakasa,
				o.uchiAtsusa,
				dogu.toumeiOf(UCHI_TOUMEI, kosa),
				ko.hosoru,
				miseru
			)
		end,
		kesu = function()
			dogu.kesuAll(soto)
			dogu.kesuAll(uchi)
		end,
	})
	return narabi[#narabi]
end

-- 消えるまで毎フレーム koshin を呼ぶ見た目を 1 つ足す（wari は、当たりから消えるまでの割合）
local function nokosu(dogu: Dogu, def: KataEgakuDogu.Def, obis: { KataKazari.Obi }, koshin: (wari: number) -> ())
	local nagasa = KataEnshutsu.nagasaOf(def)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			koshin(math.clamp(t / nagasa, 0, 1))
		end,
		kesu = function()
			for _, one in obis do
				one.dai:Destroy()
			end
		end,
	})
end

-- 下に敷く濃い筆の色
local function kageIro(color: Color3): Color3
	return color:Lerp(Color3.new(), SUMI_KAGE_KURAI)
end

-- 帯 one を巻物の紙にする（紙の幅 haba に合わせて字の並びを繰り返す）
local function kamiNiSuru(one: KataKazari.Obi, haba: number)
	one.beam.TextureMode = Enum.TextureMode.Static
	one.beam.TextureLength = haba * KAMI_NAGASA
	one.beam.LightInfluence = KAMI_HIKARI
end

-- 帯の両端を、a から b へ向いた体の座標 base の中の点と向きで置く。kakudo0・kakudo1 は始めと終わりの、上への傾き（ラジアン）、
-- magari は左右への蛇行（ラジアン）。帯の面は寝かせる（幅が横へ広がる。回さない Attachment のままだと縦に立つ）
local function nekaseru(
	one: KataKazari.Obi,
	base: CFrame,
	a: Vector3,
	b: Vector3,
	kakudo0: number,
	kakudo1: number,
	magari: number
)
	local moto, saki = one.beam.Attachment0, one.beam.Attachment1
	local muki = b - a
	if not moto or not saki or muki.Magnitude < 0.05 then
		return
	end
	one.dai.CFrame = base
	local yoko = muki:Cross(Vector3.yAxis).Unit
	local function tenOf(ichi: Vector3, kakudo: number): CFrame
		local x = CFrame.fromAxisAngle(yoko, kakudo) * muki.Unit
		local mawasu = CFrame.fromAxisAngle(Vector3.yAxis, magari)
		return CFrame.fromMatrix(ichi, mawasu * x, mawasu * yoko)
	end
	moto.CFrame = tenOf(a, kakudo0)
	saki.CFrame = tenOf(b, kakudo1)
	local magaru = kakudo0 ~= 0 or kakudo1 ~= 0 or magari ~= 0
	one.beam.CurveSize0 = if magaru then muki.Magnitude * 0.36 else 0
	one.beam.CurveSize1 = one.beam.CurveSize0
	one.beam.Segments = if magaru then 12 else 1
end

-- 地面・宙に置く帯を 1 本作る（まだ透明。置く所は nekaseru か、両端の Attachment）
local function obiWoTsukuru(dogu: Dogu, haba: number, image: string, color: Color3): KataKazari.Obi
	return KataKazari.jimenObi(dogu, Vector3.zero, Vector3.new(0, 0, -1), haba, haba, 0, image, color, 0)
end

local egakite: { [string]: KataEgakuDogu.Egakite } = {}

-- 通常 1 段目（NagisaUchi。巻物打ち）。巻いたままの巻物で打った跡の、体の前を右下から左上へ横切る墨の一筆
egakite[NagisaEnshutsu.UCHI] = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local hit = bamen.kata.Hits[1]
		local range, width = hit and hit.Shape.Range, hit and hit.Shape.Width
		if not range or not width then
			return
		end
		-- 判定の箱の幅いっぱいに、右下から左上へ
		local hankei = range * UCHI_OKU
		local hiraki = math.asin(math.clamp((width / 2 - UCHI_FUCHI) / hankei, 0, 1)) * 2
		local base = kijunOf(bamen.root, bamen.ashimoto)
			* CFrame.new(0, UCHI_TAKASA, 0)
			* CFrame.Angles(0, 0, -math.rad(UCHI_KATAMUKI))
		local E = KataKazari.E
		local function fude(haba: number, color: Color3): KataKazari.Obi
			return KataKazari.koObi(dogu, base, hankei, 0, hiraki, haba, haba, E.HITO, color, 0)
		end
		local kage = fude(UCHI_HABA * SUMI_KAGE_HABA, kageIro(dogu.iroOf(def.Iro2)))
		local ue = fude(UCHI_HABA, dogu.iroOf(def.Iro))
		local nobiru = def.Nobi / KataEnshutsu.nagasaOf(def)
		nokosu(dogu, def, { kage, ue }, function(wari: number)
			local saki = math.clamp(wari / nobiru, 0, 1)
			local ato = math.clamp((wari - nobiru) / (1 - nobiru), 0, 1)
			KataKazari.hitoWoMiseru(kage, 0, 1, saki, ato, { SUMI_KAGE_TOUMEI })
			KataKazari.hitoWoMiseru(ue, 0, 1, saki, ato, { SUMI_TOUMEI })
		end)
	end,
}

-- 通常 2 段目（NagisaHarai。巻物払い）。ほどけた紙が右から左へ走る
egakite[NagisaEnshutsu.HARAI] = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local hit = bamen.kata.Hits[1]
		local radius, angle = hit and hit.Shape.Radius, hit and hit.Shape.Angle
		if not radius or not angle then
			return
		end
		local base = kijunOf(bamen.root, bamen.ashimoto) * CFrame.new(0, HARAI_TAKASA, 0)
		local hankei = radius - HARAI_FUCHI
		local hiraki = math.rad(angle - HARAI_HASHI * 2)
		local kami = KataKazari.koObi(
			dogu,
			base,
			hankei,
			0,
			hiraki,
			HARAI_HABA,
			HARAI_HABA,
			KataKazari.E.KAMI,
			dogu.iroOf(def.Iro),
			0
		)
		kamiNiSuru(kami, HARAI_HABA)
		-- 操作キャラの手前に重なる所だけ透かす（始めから終わりへ 9 点）
		local toumei: { number } = {}
		for index = 0, 8 do
			local ten = (base * CFrame.Angles(0, hiraki * (index / 8 - 0.5), 0) * CFrame.new(0, 0, -hankei)).Position
			toumei[index + 1] = KAMI_TOUMEI + (TEMAE_TOUMEI - KAMI_TOUMEI) * dogu.temaeOf(ten, TEMAE_HABA)
		end
		local nobiru = def.Nobi / KataEnshutsu.nagasaOf(def)
		nokosu(dogu, def, { kami }, function(wari: number)
			KataKazari.hitoWoMiseru(
				kami,
				0,
				1,
				math.clamp(wari / nobiru, 0, 1),
				math.clamp((wari - nobiru) / (1 - nobiru), 0, 1),
				toumei
			)
		end)
	end,
}

-- 通常 3 段目（NagisaMakiuchi。巻き打ち）。手から放った紙が地面へ落ち、箱の先まで敷かれる。下に墨の筋
egakite[NagisaEnshutsu.MAKIUCHI] = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local hit = bamen.kata.Hits[1]
		local range, width = hit and hit.Shape.Range, hit and hit.Shape.Width
		if range and width then
			local base = kijunOf(bamen.root, bamen.ashimoto)
			local habaKami = width * MAKI_HABA
			local saki = Vector3.new(0, SUJI_UKI[3], -(range - MAKI_SAKI))
			local kami = obiWoTsukuru(dogu, habaKami, KataKazari.E.KAMI, dogu.iroOf(def.Iro))
			kamiNiSuru(kami, habaKami)
			nekaseru(kami, base, Vector3.new(0, MAKI_MOTO[2], -MAKI_MOTO[1]), saki, math.rad(MAKI_KAKUDO), 0, 0)
			-- 手もとは短く曲げて、半ばから先は地面に寝かせる
			local nagasa = range - MAKI_SAKI - MAKI_MOTO[1]
			kami.beam.CurveSize0, kami.beam.CurveSize1 = nagasa * MAKI_MAGARI[1], nagasa * MAKI_MAGARI[2]
			local suji =
				obiWoTsukuru(dogu, width * MAKI_SUJI_HABA, KataKazari.E.HITO_OMOI, kageIro(dogu.iroOf(def.Iro2)))
			local shita = Vector3.new(0, SUJI_UKI[1], 0)
			nekaseru(suji, base, shita, shita + Vector3.new(0, 0, saki.Z), 0, 0, 0)
			local nobiru = def.Nobi / KataEnshutsu.nagasaOf(def)
			nokosu(dogu, def, { kami, suji }, function(wari: number)
				local mieru = math.clamp(wari / nobiru, 0, 1)
				local ato = math.clamp((wari - MAKI_NOKORU) / (1 - MAKI_NOKORU), 0, 1)
				KataKazari.hitoWoMiseru(kami, 0, 1, mieru, ato, { KAMI_TOUMEI })
				KataKazari.hitoWoMiseru(suji, 0, 1, mieru, 0, { SUMI_KAGE_TOUMEI + (1 - SUMI_KAGE_TOUMEI) * ato ^ 2 })
			end)
		end
		dogu.shime(def, bamen.root.Position, bamen.hankei)
	end,
}

-- 影の穂の、当たりから消えるまでの割合 w での幅と高さ（倍率）と透明度
local function kageOf(w: number): (number, number, number)
	if w < KAGE_NOBIRU then
		local a = w / KAGE_NOBIRU
		return 0.6 + 0.3 * a, 0.2 + 0.95 * (1 - (1 - a) ^ 2), 0
	elseif w < KAGE_OCHITSUKU then
		local a = (w - KAGE_NOBIRU) / (KAGE_OCHITSUKU - KAGE_NOBIRU)
		return 0.9 + 0.1 * a, 1.15 - 0.15 * a, 0
	elseif w < KAGE_TAORERU then
		local a = (w - KAGE_OCHITSUKU) / (KAGE_TAORERU - KAGE_OCHITSUKU)
		return 1 + 0.16 * a, 1 - 0.14 * a, 0
	end
	local a = math.clamp((w - KAGE_TAORERU) / (KAGE_SHIZUMU - KAGE_TAORERU), 0, 1)
	return 1.16 + 0.1 * a, 0.86 * (1 - a * a), a ^ 3
end

type Suji = {
	kage: KataKazari.Obi,
	ue: KataKazari.Obi,
	nuime: KataKazari.Obi,
	fuda: ArashiDogu.Fuda,
	ne: Vector3,
	muki: Vector3,
}

-- チャージ（NagisaKagenui。影縫い）。姿は、型を出し始めてからの秒だけで決まる（途中から見え始めても同じ姿になる）
egakite[NagisaEnshutsu.KAGENUI] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local hit = bamen.kata.Hits[1]
		local senList = if hit then NagisaEnshutsu.senOf(hit.Shape, def.Kazu) else {}
		if #senList == 0 then
			return
		end
		local E = KataKazari.E
		local hits = ActionState.hits(bamen.timeline)
		local nuiAt = if hits[1] then hits[1].at else bamen.timeline.Startup
		local nagasa = KataEnshutsu.nagasaOf(def)
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), iro, 1)
		local mawasu = CFrame.Angles(0, math.rad(NUI_MUKI), 0)
		local base = kijunOf(bamen.root, bamen.ashimoto) * mawasu
		local jimen = ArashiDogu.jimenOf(bamen.ashimoto)
		local list: { Suji } = {}
		for index, sen in senList do
			local fuda = ArashiDogu.fuda(dai, ArashiDogu.KAGE, 1, Color3.new(1, 1, 1))
			-- 根もとを札の基準にする（伸びても沈んでも、地面から離れない）
			fuda.gui.SizeOffset = Vector2.new(0, 0.5 - KAGE_YOHAKU)
			fuda.gui.Brightness = KAGE_AKARUSA
			fuda.mieru, fuda.toumei, fuda.okisa = true, ATATAME, KAGE_TAKASA
			fuda.label.ImageTransparency = ATATAME
			fuda.gui.Size = UDim2.fromScale(KAGE_TAKASA, KAGE_TAKASA)
			fuda.gui.Enabled = true
			list[index] = {
				kage = obiWoTsukuru(dogu, SUJI_HABA * SUMI_KAGE_HABA, E.HITO, kageIro(iro)),
				ue = obiWoTsukuru(dogu, SUJI_HABA, E.HITO, iro),
				nuime = obiWoTsukuru(dogu, NUIME_HABA, E.NUIME, iro2),
				fuda = fuda,
				ne = Vector3.new(sen.saki.migi, 0, -sen.saki.mae) * KAGE_ICHI,
				muki = Vector3.new(sen.saki.migi, 0, -sen.saki.mae).Unit,
			}
		end
		-- 足もとにほどける巻物（真ん中から左右へ）
		local makimono: { KataKazari.Obi } = {}
		for index = 1, 2 do
			makimono[index] = obiWoTsukuru(dogu, MAKIMONO_HABA, E.KAMI, Color3.new(1, 1, 1))
			kamiNiSuru(makimono[index], MAKIMONO_HABA)
		end
		local waUe = KataKazari.wa(dogu, NUI_WA_HABA[1], E.OMOI, iro2, 0, true)
		local waShita = KataKazari.wa(dogu, NUI_WA_HABA[2], E.OMOI, kageIro(iro), 0, true)
		-- 明るい筆を、いつも濃い筆の上に描く
		for _, beam in waUe.beams do
			beam.ZOffset = 0.3
		end
		-- 帯を足もとの座標 base に置く（地面の高さは、置き直した時だけ読む）
		local function oku()
			local ashi = base.Position.Y
			for index, one in list do
				local sen = senList[index]
				local function tenOf(ten: NagisaEnshutsu.Ten, uki: number): Vector3
					local ichi = ichiOf(base, ten, 0)
					return Vector3.new(ten.migi, jimen(ichi.X, ichi.Z) - ashi + uki, -ten.mae)
				end
				local magari = math.rad(if index % 2 == 0 then SUJI_MAGARI else -SUJI_MAGARI)
				local moto, saki = tenOf(sen.moto, 0), tenOf(sen.saki, 0)
				for uki, one2 in { one.kage, one.ue, one.nuime } do
					local ue = Vector3.new(0, SUJI_UKI[uki], 0)
					nekaseru(one2, base, moto + ue, saki + ue, 0, 0, magari)
				end
				local ne = base * one.ne
				one.fuda.basho.WorldPosition = Vector3.new(ne.X, jimen(ne.X, ne.Z), ne.Z)
			end
			local moto = base * mawasu:Inverse()
			for index, kami in makimono do
				local gawa = if index == 1 then 1 else -1
				local ue = Vector3.new(0, SUJI_UKI[4], 0)
				nekaseru(kami, moto, ue, ue + Vector3.new(gawa * MAKIMONO_NAGASA, 0, 0), 0, 0, 0)
			end
		end
		oku()
		local nuita = false
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			if t < nuiAt then
				local ima = kijunOf(root, ashimoto) * mawasu
				if (ima.Position - base.Position).Magnitude > 0.2 or ima.LookVector:Dot(base.LookVector) < 0.999 then
					base = ima
					oku()
				end
				local a = t / nuiAt
				local hodoku = math.clamp(a / MAKIMONO_HODOKU, 0, 1)
				for _, kami in makimono do
					KataKazari.obiWoMiseru(kami, hodoku, KAMI_TOUMEI)
				end
				local susumi = math.clamp((a - MAKIMONO_HODOKU * 0.5) / (SUJI_TODOKU - MAKIMONO_HODOKU * 0.5), 0, 1)
				local saki = 1 - (1 - susumi) ^ 1.6
				for _, one in list do
					KataKazari.hitoWoMiseru(one.kage, 0, 1, saki, 0, { SUMI_KAGE_TOUMEI })
					KataKazari.hitoWoMiseru(one.ue, 0, 1, saki, 0, { SUMI_TOUMEI })
				end
				return
			end
			local w = math.clamp((t - nuiAt) / nagasa, 0, 1)
			if not nuita then
				nuita = true
				-- 画面の外側へしなる絵にする。奥の真ん中は高く、手前の真ん中は低い冠
				local camera = workspace.CurrentCamera
				for _, one in list do
					local muki = base:VectorToWorldSpace(one.muki)
					local yoko = if camera then muki:Dot(camera.CFrame.RightVector) else 0
					local mukou = if camera then muki:Dot(camera.CFrame.LookVector) else 1
					local koma = if yoko > KAGE_YOKO then 2 elseif yoko < -KAGE_YOKO then 3 elseif mukou > 0 then 1 else 4
					ArashiDogu.komaWoKaeru(one.fuda.label, ArashiDogu.KAGE, koma)
				end
			end
			local ato = math.clamp((w - ATO_USURERU) / (1 - ATO_USURERU), 0, 1) ^ 1.3
			local haba, takasa, usui = kageOf(w)
			local nuu = math.clamp((w - NUIME_HASHIRU[1]) / NUIME_HASHIRU[2], 0, 1)
			for _, one in list do
				KataKazari.obiWoMiseru(one.kage, 1, SUMI_KAGE_TOUMEI + (1 - SUMI_KAGE_TOUMEI) * ato)
				KataKazari.obiWoMiseru(one.ue, 1, SUMI_TOUMEI + (1 - SUMI_TOUMEI) * ato)
				KataKazari.obiWoMiseru(one.nuime, nuu, ato)
				ArashiDogu.fudaWoOku(
					dogu,
					one.fuda,
					one.fuda.basho.WorldPosition,
					KAGE_TAKASA,
					if takasa < 0.03 then 1 else usui,
					0
				)
				one.fuda.gui.Size = UDim2.fromScale(KAGE_TAKASA * haba, KAGE_TAKASA * takasa)
			end
			for _, kami in makimono do
				KataKazari.obiWoMiseru(
					kami,
					1,
					KAMI_TOUMEI + (1 - KAMI_TOUMEI) * math.clamp(w / KAGE_TAORERU, 0, 1) ^ 2
				)
			end
			local a = math.clamp(w / NUI_WA_TSUKU, 0, 1)
			local r = NUI_WA_UCHI + (bamen.hankei - NUI_WA_FUCHI - NUI_WA_UCHI) * (1 - (1 - a) ^ 2)
			local waBase = CFrame.new(base.Position + Vector3.new(0, SUJI_UKI[2], 0))
			KataKazari.waWoOku(waShita, waBase, r)
			KataKazari.waWoOku(waUe, waBase + Vector3.new(0, 0.05, 0), r)
			KataKazari.waWoMiseru(waShita, SUMI_KAGE_TOUMEI + (1 - SUMI_KAGE_TOUMEI) * ato)
			KataKazari.waWoMiseru(waUe, math.clamp(w / NUI_WA_KIERU, 0, 1) ^ 1.5)
		end
		table.insert(bamen.jotai.kesu, function()
			dai:Destroy()
			for _, one in list do
				one.kage.dai:Destroy()
				one.ue.dai:Destroy()
				one.nuime.dai:Destroy()
			end
			for _, kami in makimono do
				kami.dai:Destroy()
			end
			waUe.dai:Destroy()
			waShita.dai:Destroy()
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
	end,
}

-- 乱舞（NagisaRanbu）。当たりごとに体の周りを薙ぐ帯。締めは叩き付ける縦の帯と、判定の半径まで広がる輪
egakite[NagisaEnshutsu.RANBU] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		local saki = obi(dogu, bamen, ban, kazu)
		if ban < kazu then
			return
		end
		local def = bamen.def
		local here = bamen.root.Position
		local chakuchi = if saki then saki else here
		dogu.chirasu(chakuchi + Vector3.new(0, 0.6, 0), dogu.KIRAMEKI, dogu.iroOf(def.Iro2), 12, 0.9, 5)
		dogu.hirogaruWa(
			def,
			CFrame.new(here.X, bamen.ashimoto + JI_UKI, here.Z),
			bamen.hankei,
			dogu.iroOf(def.Iro2),
			WA_FUTOSA,
			WA_TOUMEI
		)
		dogu.shime(def, here, bamen.hankei)
	end,
}

return egakite
