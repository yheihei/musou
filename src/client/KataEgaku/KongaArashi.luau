--!strict
-- コンガの影分身・百烈突進（KongaTosshin。前の帯。#553）に重ねる見た目。溜めの影と体の写し・残像の筋は前のまま、帯の中を
-- 影の拳の連打で埋める。主になる向きは「前へ突き進む」: 当たりの少し前から締めまで、体の前から無数の影の拳が帯の先へ撃ち出され、
-- 突進の先頭が通った地面は土がめくれて岩が跳ね、土煙が上がる。拳は紫の炎をまとう（影の拳だけでは地面に沈んで見えない）。
-- 締めは体の前へ巨大な影の拳が叩き込まれ、岩が高く跳ぶ（帯の先はカメラの近くで札が隠れるので、体の前に出す）。
-- 溜めの間は、体の両脇（分身の出る所）で小さな影の拳が空を打つ（予告と絵の先読み）。帯の外（横。避ける所）には描かない。
-- 岩爺（地面から伸び上がる手）とは、水平に飛ぶ拳と土で分ける

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 拳のコマ（ArashiDogu.TE の 4 番目）
local KOBUSHI = 4
-- 体の前の、拳が出る所と帯の手前の空き
local MAE0 = 1.5
-- 連打の拳の札の数（使い回す）・1 発を撃ち出す間隔・飛ぶ秒・大きさ・高さ（足もとから）
local REN = 26
local REN_KANKAKU = 0.011
local REN_BYO = 0.2
local REN_OKISA = { 3.4, 6 }
-- 拳がまとう炎の、拳に対する大きさ
local HONOO_BAI = 1.5
local REN_TAKASA = { 1.6, 4.2 }
-- 連打を始める、1 回目の当たりより前の秒と、締めの後に続ける秒
local REN_MAE = 0.08
local REN_ATO = 0.12
-- 溜めの空打ちの拳の数・大きさ・届く距離
local KARA = 6
local KARA_OKISA = 1.8
local KARA_TODOKU = 2.4
-- 跳ねる岩の数・大きさ・高さ・落ちる重さ・残る秒・沈む秒、締めの岩の数
local IWA = 18
local IWA_OKISA = { 1, 2.4 }
local IWA_TAKASA = { 1.6, 3.6 }
local SHIME_IWA = 8
local SHIME_TAKASA = 7
local OMOSA = 62
local NOKORU = 0.6
local SHIZUMU = 0.4
-- 土煙の点の数
local KEMURI = 26
-- 締めの拳の大きさと秒、叩き込む所（体の前）と、締めの岩・土煙が散る範囲（体の前から）
local SHIME_OKISA = { 5, 13 }
local SHIME_BYO = 0.75
local SHIME_MAE = 6
local SHIME_HANI = { 3, 13 }
local TSUCHI = Color3.fromRGB(150, 122, 96)

type Iwa = {
	part: BasePart,
	mae: number,
	migi: number,
	okisa: number,
	tobu: number,
	v: number,
	mawari: CFrame,
	jiku: Vector3,
	jimen: Vector3?,
}

-- 体の向き（水平の前と右）
local function mukiOf(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local mae = Vector3.new(look.X, 0, look.Z)
	mae = if mae.Magnitude > 1e-3 then mae.Unit else Vector3.new(0, 0, -1)
	return mae, mae:Cross(Vector3.new(0, 1, 0))
end

-- 判定の帯の幅（無ければ 9）
local function habaOf(bamen: Bamen): number
	local hit = bamen.kata.Hits[1]
	local width = if hit then hit.Shape.Width else nil
	return if width and width > 0 then width else 9
end

-- メッシュが届いていない時の代わりの岩
local function kariIwa(dogu: Dogu): BasePart
	local part = dogu.buhin(Vector3.one, Color3.fromRGB(112, 98, 84), 1)
	part.Material = Enum.Material.Slate
	return part
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local haba = habaOf(bamen)
	local hashi = haba / 2 - 0.8
	local nagasa = ba.hankei
	local utsu = ba.jikoku[1]
	-- 突進の先頭が帯の先へ届くまでの秒（1 回目の当たりから締めまで）
	local hashiru = math.max(ba.saigo - utsu, 0.1)
	local renHajime = utsu - REN_MAE
	local renOwari = ba.saigo + REN_ATO
	local renHonoo = ArashiBuhin.fudaList(ba, ArashiDogu.HONOO_MURASAKI, REN, function(index: number): number
		return ({ 1, 3, 4 })[index % 3 + 1]
	end)
	local ren = ArashiBuhin.fudaList(ba, ArashiDogu.TE, REN, function(): number
		return KOBUSHI
	end)
	local kara = ArashiBuhin.fudaList(ba, ArashiDogu.TE, KARA, function(): number
		return KOBUSHI
	end)
	local shimeFuda = ArashiBuhin.fudaList(ba, ArashiDogu.TE, 1, function(): number
		return KOBUSHI
	end)
	-- 岩: 帯の両端寄りに並べ、突進の先頭が通る時に跳ねる。締めの岩は帯の先にまとまる
	local iwaList: { Iwa } = {}
	for index = 1, IWA + SHIME_IWA do
		local shime = index > IWA
		local a, b, c = baratsuki(index, 1), baratsuki(index, 2), baratsuki(index, 3)
		local mae, migi
		if shime then
			mae, migi = Arashi.obiTenOf(index, SHIME_HANI[1], SHIME_HANI[2], haba - 2)
		else
			mae = 3 + (nagasa - 4) * (index - 0.5) / IWA
			migi = (if index % 2 == 0 then 1 else -1) * hashi * (0.55 + 0.45 * a)
		end
		table.insert(ba.shigoto, function()
			local okisa = IWA_OKISA[1] + (IWA_OKISA[2] - IWA_OKISA[1]) * b
			local part = dogu.utsusu(KataMesh.IWA) or kariIwa(dogu)
			part.Size = part.Size * (okisa / part.Size.Y)
			table.insert(ba.kesuList, part)
			local takasa = if shime
				then SHIME_TAKASA * (0.6 + 0.4 * c)
				else IWA_TAKASA[1] + (IWA_TAKASA[2] - IWA_TAKASA[1]) * c
			table.insert(iwaList, {
				part = part,
				mae = mae,
				migi = migi,
				okisa = okisa,
				tobu = if shime then ba.saigo else utsu + hashiru * math.clamp((mae - MAE0) / (nagasa - MAE0), 0, 1),
				v = math.sqrt(2 * OMOSA * takasa),
				mawari = CFrame.Angles((b - 0.5) * 1.1, c * math.pi * 2, (a - 0.5) * 1.1),
				jiku = Vector3.new(b - 0.5, 0.3, c - 0.5).Unit,
			})
		end)
	end
	local kemuri = ArashiBuhin.funki(ba, 16, {
		{
			kazu = 3,
			atai = {
				Texture = dogu.KEMURI,
				Color = ColorSequence.new(TSUCHI),
				Size = NumberSequence.new(2.4, 6),
				Transparency = NumberSequence.new(0.35, 1),
				Lifetime = NumberRange.new(0.45, 0.9),
				Speed = NumberRange.new(4, 11),
				SpreadAngle = Vector2.new(60, 60),
				Rotation = NumberRange.new(0, 360),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
		{
			e = ArashiDogu.HONOO_MURASAKI,
			kazu = 1,
			atai = {
				Size = NumberSequence.new(2.2, 0.8),
				Transparency = NumberSequence.new(0.2, 1),
				Lifetime = NumberRange.new(0.3, 0.55),
				Speed = NumberRange.new(3, 7),
				SpreadAngle = Vector2.new(30, 30),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	-- 土煙の点（前へ届く順）。締めの点は帯の先にまとめて出す
	local kemuriTen: { { mae: number, migi: number, at: number } } = {}
	for index = 1, KEMURI do
		local mae, migi = Arashi.obiTenOf(index, 2.5, nagasa - 1, haba - 1.6)
		table.insert(kemuriTen, {
			mae = mae,
			migi = migi,
			at = utsu + hashiru * math.clamp((mae - MAE0) / (nagasa - MAE0), 0, 1),
		})
	end
	for index = 1, 10 do
		local mae, migi = Arashi.obiTenOf(index + 50, SHIME_HANI[1], SHIME_HANI[2], haba - 1.6)
		table.insert(kemuriTen, { mae = mae, migi = migi, at = ba.saigo })
	end
	table.sort(kemuriTen, function(a, b)
		return a.at < b.at
	end)
	local tsugi = 1
	local shimeNaka: Vector3? = nil
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local mae, migi = mukiOf(bamen.root)
		local function ichiOf(m: number, s: number, y: number): Vector3
			return naka + mae * m + migi * s + Vector3.new(0, y, 0)
		end
		local kakudo = ArashiDogu.gamenKakudoOf(mae)
		-- 溜めの空打ち: 体の両脇で小さな拳が前を打つ
		for index, item in kara do
			local hayasa = 0.32
			local u = ((t - utsu * 0.35 - (index - 1) * 0.06) % hayasa) / hayasa
			if t < utsu * 0.35 or t >= renHajime then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local s = (if index % 2 == 0 then 1 else -1) * (2.4 + 0.5 * baratsuki(index, 4))
			local y = 2.2 + 1.2 * baratsuki(index, 5)
			ArashiDogu.fudaWoOku(
				dogu,
				item,
				ichiOf(0.8 + KARA_TODOKU * math.sin(u * math.pi), s, y),
				KARA_OKISA,
				0.25 + 0.75 * u,
				kakudo
			)
		end
		-- 連打: 拳の札を使い回して、体の前から帯の中へ撃ち出す
		for index, item in ren do
			local hajimari = renHajime + (index - 1) * REN_KANKAKU
			local shuki = REN * REN_KANKAKU
			local kai = math.floor((t - hajimari) / shuki)
			local deta = hajimari + kai * shuki
			local u = (t - deta) / REN_BYO
			local honoo = renHonoo[index]
			if t < hajimari or u >= 1 or deta > renOwari then
				ArashiDogu.fudaWoKakusu(item)
				if honoo then
					ArashiDogu.fudaWoKakusu(honoo)
				end
				continue
			end
			local ban = index + kai * REN
			-- 届く所は体に近い側へ寄せる（帯の先はカメラの近くで札が隠れる）
			local saki = MAE0 + 3 + (nagasa - MAE0 - 5) * baratsuki(ban, 1) ^ 1.6
			local s0 = (baratsuki(ban, 2) - 0.5) * 3
			local s1 = (baratsuki(ban, 3) - 0.5) * 2 * hashi
			local y = REN_TAKASA[1] + (REN_TAKASA[2] - REN_TAKASA[1]) * baratsuki(ban, 4)
			local susumi = 1 - (1 - u) ^ 2
			local okisa = (REN_OKISA[1] + (REN_OKISA[2] - REN_OKISA[1]) * baratsuki(ban, 5)) * (0.7 + 0.3 * susumi)
			ArashiDogu.fudaWoOku(
				dogu,
				item,
				ichiOf(MAE0 + (saki - MAE0) * susumi, s0 + (s1 - s0) * susumi, y),
				okisa,
				math.clamp((u - 0.6) / 0.4, 0, 1),
				kakudo
			)
			-- 拳がまとう紫の炎（拳の少し後ろ。尾を引くように後ろへ傾ける）
			if honoo then
				ArashiDogu.fudaWoOku(
					dogu,
					honoo,
					ichiOf(MAE0 + (saki - MAE0) * susumi - 0.8, s0 + (s1 - s0) * susumi, y),
					okisa * HONOO_BAI,
					0.15 + 0.85 * math.clamp((u - 0.5) / 0.5, 0, 1),
					kakudo + 180
				)
			end
		end
		-- 土煙
		while kemuriTen[tsugi] and t >= kemuriTen[tsugi].at do
			local item = kemuriTen[tsugi]
			tsugi += 1
			if t < item.at + 0.25 then
				kemuri.deru(ichiOf(item.mae, item.migi, 0), 1, true)
			end
		end
		kemuri.susumeru()
		-- 岩: 跳ねる時に場所を決め、落ちて半ば埋まって残り、沈む
		for _, item in iwaList do
			local u = t - item.tobu
			local part = item.part
			if u < 0 then
				continue
			end
			local jimen = item.jimen
			if not jimen then
				local x = ichiOf(item.mae, item.migi, 0)
				jimen = Vector3.new(x.X, ba.jimen(x.X, x.Z), x.Z)
				item.jimen = jimen
			end
			local tobu = 2 * item.v / OMOSA
			local shizumi = math.clamp((u - tobu - NOKORU) / SHIZUMU, 0, 1)
			if shizumi >= 1 then
				part.Transparency = 1
				continue
			end
			if u > tobu + 0.1 and shizumi <= 0 then
				continue
			end
			local takasa = if u < tobu then item.v * u - OMOSA * u * u / 2 else 0
			local mawaru = math.min(u, tobu) * 5
			part.CFrame = CFrame.new((jimen :: Vector3) + Vector3.new(0, takasa + item.okisa * (0.2 - shizumi), 0))
				* CFrame.fromAxisAngle(item.jiku, mawaru)
				* item.mawari
			part.Transparency = math.max(shizumi, 0.85 * dogu.temaeOf(jimen :: Vector3, item.okisa / 2 + 1))
		end
		-- 締め: 帯の先へ巨大な影の拳が叩き込まれる（場所は叩いた時に決める）
		local item = shimeFuda[1]
		local u = (t - ba.saigo + 0.12) / SHIME_BYO
		if item then
			if u <= 0 or u >= 1 then
				ArashiDogu.fudaWoKakusu(item)
			else
				if not shimeNaka then
					shimeNaka = ichiOf(SHIME_MAE, 0, 0)
				end
				local susumi = 1 - (1 - math.min(u / 0.2, 1)) ^ 3
				local okisa = SHIME_OKISA[1] + (SHIME_OKISA[2] - SHIME_OKISA[1]) * susumi
				ArashiDogu.fudaWoOku(
					dogu,
					item,
					(shimeNaka :: Vector3) - mae * (6 * (1 - susumi)) + Vector3.new(0, okisa * 0.4, 0),
					okisa,
					ArashiBuhin.toumeiOf(u, 0.08, 0.45),
					kakudo
				)
			end
		end
	end)
end

return { KongaArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
