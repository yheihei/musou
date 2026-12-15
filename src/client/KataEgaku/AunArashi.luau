--!strict
-- アウンの巨人の一撃（AunKyojin。#552。わいへい 2026-12-15 に「地面が割れて大岩が跳ね上がる」で了承）の見た目。体を大きくする
-- 動きは KyojinController のまま、叩いた地面を描く。
-- - 溜め: 足もとから円の中へ細いひびが走り、小石が浮いて震える
-- - 叩いた瞬間: ひびが円の端まで割れ、大岩が円いっぱいに傾きながら跳ね上がる（体に近いほど大きい）。小石は高く飛ぶ
-- - 余韻: 岩が落ちて半ば埋まって残り、砂ぼこりが外へ広がる。しばらくして沈む

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 大岩と小石の数、大岩の大きさ（外・内）、小石の大きさ、体の周りを空ける半径
local IWA = 34
local KOISHI = 20
local IWA_OKISA = { 1.9, 4.8 }
local KOISHI_OKISA = { 0.5, 1 }
local UCHI = 4
-- 衝撃が円の端へ届く秒、跳ね上がる高さ（大岩・小石）、落ちる重さ
local TODOKU = 0.14
local TAKASA = { 3.4, 9 }
local OMOSA = 62
-- 残る秒、沈む秒
local NOKORU = 1
local SHIZUMU = 0.5
-- ひびの本数・1 本の節・溜めの間に伸びる割合・地面からの高さ
local HIBI = 11
local HIBI_FUSHI = 6
local HIBI_TAME = 0.4
local HIBI_UKI = 0.07
local HIBI_IRO = Color3.fromRGB(28, 20, 16)
local TSUCHI = Color3.fromRGB(168, 142, 112)

type Iwa = {
	part: BasePart,
	ten: Vector3,
	okisa: number,
	okure: number,
	v: number,
	mawari: CFrame,
	jiku: Vector3,
	koishi: boolean,
}

-- メッシュが届いていない時の代わりの岩
local function kariIwa(dogu: Dogu): BasePart
	local part = dogu.buhin(Vector3.one, Color3.fromRGB(112, 98, 84), 1)
	part.Material = Enum.Material.Slate
	return part
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local utsu = ba.jikoku[1]
	local list: { Iwa } = {}
	for index = 1, IWA + KOISHI do
		local koishi = index > IWA
		local ten = ArashiBuhin.ten(ba, 1, UCHI, ba.hankei - 1.2, index)
		local a, b, c = baratsuki(index, 1), baratsuki(index, 2), baratsuki(index, 3)
		table.insert(ba.shigoto, function()
			local ichi = ten[1]
			local soto = math.sqrt(ichi.X * ichi.X + ichi.Z * ichi.Z) / ba.hankei
			local okisa = if koishi
				then KOISHI_OKISA[1] + (KOISHI_OKISA[2] - KOISHI_OKISA[1]) * a
				else IWA_OKISA[2] + (IWA_OKISA[1] - IWA_OKISA[2]) * math.clamp(soto + (a - 0.5) * 0.3, 0, 1)
			local part = dogu.utsusu(KataMesh.IWA) or kariIwa(dogu)
			part.Size = part.Size * (okisa / part.Size.Y)
			table.insert(ba.kesuList, part)
			local takasa = if koishi then TAKASA[2] * (0.6 + 0.4 * b) else TAKASA[1] * (0.6 + 0.6 * b)
			table.insert(list, {
				part = part,
				ten = ichi,
				okisa = okisa,
				okure = TODOKU * soto,
				-- その高さへ届く初速
				v = math.sqrt(2 * OMOSA * takasa),
				mawari = CFrame.Angles((b - 0.5) * 1.1, c * math.pi * 2, (c - 0.5) * 1.1),
				jiku = Vector3.new(b - 0.5, 0.3, c - 0.5).Unit,
				koishi = koishi,
			})
		end)
	end
	-- ひび。体のそばから外へ、節ごとに折れながら走る
	local hibi: { { part: Part, a: Vector3, b: Vector3, hajime: number, owari: number } } = {}
	for hon = 1, HIBI do
		local moto = (hon - 1) * math.pi * 2 / HIBI + (baratsuki(hon, 4) - 0.5) * 0.5
		local mae: Vector3? = nil
		for fushi = 0, HIBI_FUSHI do
			local kakudo = moto + (if fushi == 0 then 0 else (baratsuki(hon * 7 + fushi, 5) - 0.5) * 0.5)
			local r = 1.5 + (ba.hankei - 2) * fushi / HIBI_FUSHI
			local x, z = math.cos(kakudo) * r, math.sin(kakudo) * r
			table.insert(ba.shigoto, function()
				local tsugi = Vector3.new(x, ba.jimen(ba.moto.X + x, ba.moto.Z + z) - ba.moto.Y + HIBI_UKI, z)
				if mae then
					local part = dogu.buhin(Vector3.new(0.2, 0.06, 1), HIBI_IRO, 1)
					part.Material = Enum.Material.Slate
					table.insert(ba.kesuList, part)
					table.insert(hibi, {
						part = part,
						a = mae,
						b = tsugi,
						hajime = (fushi - 1) / HIBI_FUSHI,
						owari = fushi / HIBI_FUSHI,
					})
				end
				mae = tsugi
			end)
		end
	end
	local hokori = ArashiBuhin.funki(ba, 14, {
		{
			kazu = 7,
			atai = {
				Texture = dogu.KEMURI,
				Color = ColorSequence.new(TSUCHI),
				Size = NumberSequence.new(3, 8),
				Transparency = NumberSequence.new(0.3, 1),
				Lifetime = NumberRange.new(0.5, 1),
				Speed = NumberRange.new(6, 16),
				SpreadAngle = Vector2.new(80, 80),
				Rotation = NumberRange.new(0, 360),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local hokoriTen = ArashiBuhin.ten(ba, 26, 2, ba.hankei - 1, 60)
	local utta = false
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local ato = t - utsu
		-- ひび: 溜めで途中まで、叩いた瞬間に端まで
		local hibiU = if ato < 0
			then HIBI_TAME * math.clamp(t / utsu, 0, 1) ^ 2
			else HIBI_TAME + (1 - HIBI_TAME) * math.clamp(ato / TODOKU, 0, 1)
		local kie = math.clamp((ato - NOKORU) / SHIZUMU, 0, 1)
		for _, item in hibi do
			local u = math.clamp((hibiU - item.hajime) / (item.owari - item.hajime), 0, 1)
			if u <= 0 or kie >= 1 then
				item.part.Transparency = 1
				continue
			end
			if ato > 0.3 and kie <= 0 then
				-- 割れ終えたら動かさない
				continue
			end
			local a, b = naka + item.a, naka + item.b
			local saki = a:Lerp(b, u)
			local nagasa = (saki - a).Magnitude
			local haba = if ato < 0 then 0.1 else 0.42 * (1 - 0.7 * item.owari)
			item.part.Size = Vector3.new(haba, 0.08, math.max(nagasa + 0.15, 0.1))
			if nagasa > 0.05 then
				item.part.CFrame = CFrame.lookAt((a + saki) / 2, saki)
			end
			item.part.Transparency = kie
		end
		for _, item in list do
			local part = item.part
			local u = ato - item.okure
			local jimen = naka + item.ten
			if u < 0 then
				-- 溜めの終わりへ向けて、小石だけ浮いて震える
				local uku = if item.koishi then math.clamp((t - utsu * 0.45) / (utsu * 0.5), 0, 1) else 0
				if uku <= 0 then
					continue
				end
				local furue =
					Vector3.new(math.sin(t * 47 + item.v), math.sin(t * 61 + item.v), math.cos(t * 53 + item.v))
				part.CFrame = CFrame.new(jimen + Vector3.new(0, 0.2 + 1.2 * uku, 0) + furue * 0.08) * item.mawari
				part.Transparency = 1 - uku
				continue
			end
			local modori = u - NOKORU
			local shizumi = math.clamp(modori / SHIZUMU, 0, 1)
			if shizumi >= 1 then
				part.Transparency = 1
				continue
			end
			-- 地面の中から跳ね、落ちて 3 割埋まって止まる
			local tobu = 2 * item.v / OMOSA
			local takasa = if u < tobu then item.v * u - OMOSA * u * u / 2 else 0
			if u > tobu + 0.1 and shizumi <= 0 then
				continue
			end
			local mawaru = math.min(u, tobu) * (if item.koishi then 9 else 2.6)
			part.CFrame = CFrame.new(jimen + Vector3.new(0, takasa + item.okisa * (0.2 - 1 * shizumi), 0))
				* CFrame.fromAxisAngle(item.jiku, mawaru)
				* item.mawari
			part.Transparency = math.max(shizumi, 0.85 * dogu.temaeOf(jimen, item.okisa / 2 + 1))
		end
		if not utta and ato >= 0 then
			utta = true
			if ato < 0.3 then
				for _, ten in hokoriTen do
					hokori.deru(naka + ten)
				end
			end
		end
		hokori.susumeru()
	end)
end

local function atari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
end

return { AunArashi = { hajime = hajime, atari = atari } } :: { [string]: KataEgakuDogu.Egakite }
