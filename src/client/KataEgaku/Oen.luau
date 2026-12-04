--!strict
-- おえん（甲賀・笈・糸脈。#296）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は
-- KataEgakuDogu.luau。呼ぶのは KataEnshutsuController）。描くだけで、当たり判定・ダメージ・予兆の印には触らない。
--
-- 見分けは「光る糸の線の網」。面や柱を使わず、細い線（白銀。張りつめると淡い金）で描く（玉は、投げた糸の先の小さな
-- 結び目だけ）。素材は部品の色と、組み込みの粒の絵（火花）だけ。
-- - OenSensuji（乱舞 OenIto。糸脈・千筋）: 予兆の間、足もとから糸が放射に判定の半径まで走り、同心の輪の糸が内から順に
--   張られて蜘蛛の巣になる（輪は糸と糸を結ぶまっすぐな線）。頭より上にも、頭上から外へ下りる斜めの糸を張る。1 回目の判定
--   （引き寄せ）で糸が白くひらめいて太く張りつめ（引き絞る合図。網の大きさは変えない）、2 回目（締め）の判定まで網は判定の
--   半径いっぱいに張ったまま（2 回目も同じ半径で当たる。#306）。2 回目の後に糸が弾けて跳ね上がりながら締まり、火花が散る
-- - OenWana（チャージ OenItowana。糸罠）: 同じ網の小さい版。判定の時刻まで半径いっぱいで、その後に締まりながら跳ね上がる
-- 網の見た目の半径（締まり方と放射の糸の伸び）は AmiEnshutsu.luau が決める（倍率と秒は型の Enshutsu の Shime・ShimeMachi）
-- - OenKarame（通常 3 段目 OenKarame。絡め取り）: 投げた糸の束が前の直線を先まで走り、届いた時刻に張りつめて手前へ縮む。
--   締めは、糸が右から左へ打ち払われる線の残像
-- - OenMuchi・OenKaeshi（通常 1・2 段目）: 当たりの時刻に、糸が判定の箱を斜めに横切る線の残像（1 段目は右上から左下、
--   2 段目は左下から右上）
-- 続く見た目（網・投げた糸）は、型を出し始めてからの秒だけで姿が決まる（途中から見え始めても同じ姿になる）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local AmiEnshutsu = require(ReplicatedStorage.Shared.AmiEnshutsu)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 地面の糸の、地面からの高さと幅と厚み（細い線。予兆の印を覆わない）
local JI_UKI = 0.26
local JI_HABA = 0.3
local JI_ATSUSA = 0.1
-- 宙の糸の太さ
local SORA_FUTOSA = 0.16
-- 最初の判定の前の、糸が張りつめていく秒数（色が副の色へ寄る）
local HARI_BYO = 0.35
-- 引き絞る合図（続けて当たる網の、最初の判定から）: 糸が白くひらめく秒数と、糸の太さに足す割合
local AIZU_HIRAMEKI = 0.22
local AIZU_FUTORI = 0.9
local SHIRO = Color3.new(1, 1, 1)
-- 頭上から外へ下りる糸の、根元と先の高さ（足もとから）と、先の届く所（判定の半径に対する割合）
local SORA_MOTO = 7.4
local SORA_SAKI = 3.9
local SORA_WARIAI = 0.55
-- 投げた糸（絡め取り）: 投げ始めるのは届く時刻の何秒前か、手もとと先の高さ、縮みきった長さの割合と縮む秒数、1 本の節の数
local NAGE_MAE = 0.2
local NAGE_MOTO = 4.3
local NAGE_SAKI = 3.6
local NAGE_NOKORI = 0.3
local NAGE_HIKU = 0.16
local NAGE_FUSHI = 4
-- 鞭の線の残像の本数（1 本は手もと側と先側の 2 節）と、手もとの高さ
local MUCHI_ZAN = 4
local MUCHI_MOTO = 4

-- 始めが速く、終わりがゆるい進み方（0〜1）
local function nameraka(a: number): number
	local c = math.clamp(a, 0, 1)
	return 1 - (1 - c) ^ 2
end

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
end

-- 向き muki を、上から見て右へ kakudo（ラジアン）回した向き
local function mawasu(muki: Vector3, kakudo: number): Vector3
	local c, s = math.cos(kakudo), math.sin(kakudo)
	return Vector3.new(muki.X * c - muki.Z * s, 0, muki.X * s + muki.Z * c)
end

-- 糸（細い部品）を a から b へ張る。haba は幅、atsusa は厚み
local function haru(part: Part, a: Vector3, b: Vector3, haba: number, atsusa: number, toumei: number)
	local sa = b - a
	local nagasa = sa.Magnitude
	if nagasa < 0.05 or toumei >= 0.99 then
		part.Transparency = 1
		return
	end
	local ue = if math.abs(sa.Y) > nagasa * 0.999 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	part.Size = Vector3.new(haba, atsusa, nagasa)
	part.CFrame = CFrame.lookAt((a + b) / 2, b, ue)
	part.Transparency = toumei
end

local function kesu(parts: { Part })
	for _, part in parts do
		part:Destroy()
	end
end

local function kakusu(parts: { Part })
	for _, part in parts do
		part.Transparency = 1
	end
end

-- 判定の時刻の並び（型を出し始めてからの秒。昇順）
local function atariNoToki(bamen: Bamen): { number }
	local times: { number } = {}
	for index, scheduled in ActionState.hits(bamen.timeline) do
		times[index] = scheduled.at
	end
	return times
end

-- 糸の網（乱舞と糸罠）。waWariai は同心の輪の半径（判定の半径に対する割合。内から）、soraKazu は頭上から下りる糸の数。
-- 網は最後の判定まで判定の半径いっぱいに張ったままで、その後に弾けて締まりながら跳ね上がる（半径の倍率は
-- AmiEnshutsu.bairitsuOf）。続けて当たる網（乱舞）は、最初の判定で糸がひらめいて太くなる（引き絞る合図）。
-- 放射の糸の数は型の Enshutsu の Kazu
local function ami(dogu: Dogu, bamen: Bamen, waWariai: { number }, soraKazu: number)
	local def = bamen.def
	local hankei = bamen.hankei
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local kazu = AmiEnshutsu.sujiKazuOf(def)
	local yobi = bamen.timeline.Startup
	local times = atariNoToki(bamen)
	local hajimeAt = times[1] or yobi
	local saigoAt = times[#times] or yobi
	local hajikuAt = AmiEnshutsu.shimeHajimeOf(def, saigoAt)
	local aizuAt: number? = if #times >= 2 then hajimeAt else nil
	local suji: { Part } = {}
	for index = 1, kazu do
		suji[index] = dogu.buhin(Vector3.new(JI_HABA, JI_ATSUSA, 1), iro, 1)
	end
	local wa: { { Part } } = {}
	for ban = 1, #waWariai do
		local parts: { Part } = {}
		for index = 1, kazu do
			parts[index] = dogu.buhin(Vector3.new(JI_HABA, JI_ATSUSA, 1), iro, 1)
		end
		wa[ban] = parts
	end
	local sora: { Part } = {}
	for index = 1, soraKazu do
		sora[index] = dogu.buhin(Vector3.new(SORA_FUTOSA, SORA_FUTOSA, 1), iro, 1)
	end
	local mukiRetsu: { Vector3 } = table.create(kazu, Vector3.new(0, 0, -1))
	local kizami = math.pi * 2 / kazu
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		-- 段: 張る（最初の判定まで）、引き絞る合図（乱舞の 1 回目の判定から）、弾けて締まる（最後の判定の後から。消えるまで）
		local shukushaku = AmiEnshutsu.bairitsuOf(def, saigoAt, t)
		local hari = math.clamp((t - (hajimeAt - HARI_BYO)) / HARI_BYO, 0, 1)
		local aizu, hirameki, hane, kosa = 0, 0, 0, 1
		if aizuAt and t >= aizuAt then
			aizu = nameraka((t - aizuAt) / def.Nobi)
			hirameki = 1 - math.clamp((t - aizuAt) / AIZU_HIRAMEKI, 0, 1)
		end
		if t >= hajikuAt then
			local u = t - hajikuAt
			hane = nameraka(u / def.Nobi)
			kosa = if u <= def.Nobi then 1 else 1 - (u - def.Nobi) / def.Nokori
		end
		if kosa <= 0 then
			kakusu(suji)
			for _, parts in wa do
				kakusu(parts)
			end
			kakusu(sora)
			return
		end
		local here = root.Position
		local ji = Vector3.new(here.X, ashimoto + JI_UKI, here.Z)
		local muki = mukiOf(root)
		for index = 1, kazu do
			mukiRetsu[index] = mawasu(muki, (index - 0.5) * kizami)
		end
		-- 張りつめるほど副の色（淡い金）へ寄り、線が濃く太くなる。引き絞る合図で白くひらめき、さらに太くなる
		local color = iro:Lerp(iro2, hari):Lerp(SHIRO, hirameki)
		local toumei = dogu.toumeiOf(0.28 - 0.24 * hari, kosa)
		local futori = 1 + AIZU_FUTORI * aizu
		local haba = JI_HABA * (1 + 0.4 * hari) * futori
		local soraFutosa = SORA_FUTOSA * futori
		-- 放射の糸。足もとから外へ、糸ごとに少しずつ遅れて走る。弾けたら外の端が跳ね上がる
		for index, part in suji do
			local r = hankei * AmiEnshutsu.sujiNobiOf(yobi, index, kazu, t) * shukushaku
			local saki = ji + mukiRetsu[index] * r
			if hane > 0 then
				local takasa = (3 + 3.2 * ((index * 3) % 5) / 4) * hane
				saki = ji + mukiRetsu[index] * (r * 0.92) + Vector3.new(0, takasa, 0)
			end
			part.Color = color
			haru(part, ji, saki, haba, JI_ATSUSA, toumei)
		end
		-- 同心の輪の糸。内の輪から順に、糸と糸の間をひと巡りして張られる。弾けたら浮き上がる
		for ban, parts in wa do
			local wariai = waWariai[ban]
			local susumi = (t - yobi * (0.15 + 0.47 * wariai)) / (yobi * 0.16)
			local r = hankei * wariai * shukushaku
			local uki = Vector3.new(0, hane * (1.2 + 0.9 * ban), 0)
			for index, part in parts do
				if susumi < (index - 0.5) / kazu then
					part.Transparency = 1
					continue
				end
				part.Color = color
				haru(
					part,
					ji + mukiRetsu[index] * r + uki,
					ji + mukiRetsu[index % kazu + 1] * r + uki,
					haba,
					JI_ATSUSA,
					toumei
				)
			end
		end
		-- 頭上から外へ下りる斜めの糸（人混みの中でも、網の中心と広がりが読める）
		local ue = Vector3.new(here.X, ashimoto + SORA_MOTO, here.Z)
		local soraNobi = nameraka((t - yobi * 0.3) / (yobi * 0.3))
		for index, part in sora do
			local d = mawasu(muki, (index - 0.5) * math.pi * 2 / soraKazu + kizami / 2)
			local r = hankei * SORA_WARIAI * soraNobi * shukushaku
			local takasa = SORA_MOTO + (SORA_SAKI - SORA_MOTO) * soraNobi + hane * 3
			part.Color = color
			haru(
				part,
				ue,
				Vector3.new(here.X, ashimoto + takasa, here.Z) + d * r,
				soraFutosa,
				soraFutosa,
				if soraNobi > 0 then dogu.toumeiOf(0.2 - 0.18 * hari, kosa) else 1
			)
		end
	end
	table.insert(bamen.jotai.kesu, function()
		kesu(suji)
		for _, parts in wa do
			kesu(parts)
		end
		kesu(sora)
	end)
end

-- 網の判定の時刻の火花。締め（最後の判定）は、網の上の数か所と中心で糸が弾ける火花と、カメラの揺れ
local function amiNoAtari(dogu: Dogu, bamen: Bamen, ban: number, kazu: number, hibana: number)
	local def = bamen.def
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + 3.6, here.Z)
	local iro2 = dogu.iroOf(def.Iro2)
	if ban < kazu then
		-- 引き絞る合図（引き寄せの判定）: 中心で糸の擦れる光
		dogu.chirasu(chushin, dogu.KIRAMEKI, iro2, 14, 0.7, bamen.hankei * 0.5)
		return
	end
	local muki = mukiOf(bamen.root)
	for index = 1, hibana do
		local d = mawasu(muki, (index - 0.5) * math.pi * 2 / hibana)
		dogu.chirasu(chushin + d * (bamen.hankei * 0.6), dogu.KIRAMEKI, iro2, 8, 0.9, bamen.hankei * 0.5)
	end
	dogu.chirasu(chushin, dogu.KIRAMEKI, dogu.iroOf(def.Iro), 30, 1.1, bamen.hankei * 1.6)
	dogu.shime(def, here, bamen.hankei)
end

-- 糸の鞭の線の残像。体の前の、長さ nagasa・幅 haba の箱の中を、糸が端から端へ横切る。hidariHe なら右から左へ（そうで
-- なければ左から右へ）、先の高さは takasa0 から takasa1 へ（足もとから）。締めなら火花を増やしてカメラを揺らす
local function muchi(
	dogu: Dogu,
	bamen: Bamen,
	nagasa: number,
	haba: number,
	hidariHe: boolean,
	takasa0: number,
	takasa1: number,
	saigo: boolean
)
	local def = bamen.def
	local here = bamen.root.Position
	local muki = mukiOf(bamen.root)
	local moto = Vector3.new(here.X, bamen.ashimoto + MUCHI_MOTO, here.Z) + muki
	local todoku = math.max(nagasa * 0.96 - 1, 1)
	-- 箱の幅に収まる、片側の開き（ラジアン）
	local hiraki = math.asin(math.clamp((haba / 2 - 0.3) / todoku, 0, 0.9))
	local kakudo0 = if hidariHe then hiraki else -hiraki
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local ne: { Part } = {}
	local saki: { Part } = {}
	for index = 1, MUCHI_ZAN do
		ne[index] = dogu.buhin(Vector3.new(0.1, 0.1, 1), if index == 1 then iro else iro2, 1)
		saki[index] = dogu.buhin(Vector3.new(0.1, 0.1, 1), if index == 1 then iro else iro2, 1)
	end
	-- 振り抜いた先で糸が鳴る、小さな交差の光
	local naru: { Part } =
		{ dogu.buhin(Vector3.new(0.1, 0.1, 1), iro2, 1), dogu.buhin(Vector3.new(0.1, 0.1, 1), iro2, 1) }
	local naruHaba = if saigo then 1.3 else 0.9
	-- 糸の上の点。susumi は端から端への進み（0〜1）、wariai は手もとから先への割合
	local function tenOf(susumi: number, wariai: number): Vector3
		local kakudo = kakudo0 * (1 - 2 * susumi)
		local takasa = MUCHI_MOTO + (takasa0 + (takasa1 - takasa0) * susumi - MUCHI_MOTO) * wariai
		return moto + mawasu(muki, kakudo) * (todoku * wariai) + Vector3.new(0, takasa - MUCHI_MOTO, 0)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
			local a = t / def.Nobi * 1.3
			for index = 1, MUCHI_ZAN do
				-- 1 本目が今の糸、後ろの線ほど遅れて薄い。糸は手もとが先に進み、先が遅れて追う（しなり）
				local sakiSusumi = nameraka(a - (index - 1) * 0.14)
				local nakaSusumi = nameraka(a - (index - 1) * 0.14 + 0.22)
				local naka = tenOf(nakaSusumi, 0.5)
				local futosa = if index == 1 then 0.24 else 0.14
				local toumei = dogu.toumeiOf(if index == 1 then 0 else 0.3 + 0.14 * index, kosa)
				haru(ne[index], moto, naka, futosa, futosa, toumei)
				haru(saki[index], naka, tenOf(sakiSusumi, 1), futosa, futosa, toumei)
			end
			-- 先が端へ届いた時から、交差の光が開いて消える
			local todoita = (t - def.Nobi * 0.75) / (def.Nobi * 0.25 + def.Nokori)
			if todoita >= 0 then
				-- 糸の伸びる向きと上下に開く（箱の外へ出ないよう、先から手前へ寄せて置く）
				local hirogari = naruHaba * (0.4 + 0.6 * nameraka(todoita * 3))
				local naruToumei = dogu.toumeiOf(0.05, 1 - todoita)
				local yoko = mawasu(muki, -kakudo0) * hirogari
				local tate = Vector3.new(0, hirogari, 0)
				local hashi = tenOf(1, 1) - yoko
				haru(naru[1], hashi - yoko - tate, hashi + yoko + tate, 0.16, 0.16, naruToumei)
				haru(naru[2], hashi - yoko + tate, hashi + yoko - tate, 0.16, 0.16, naruToumei)
			end
		end,
		kesu = function()
			kesu(ne)
			kesu(saki)
			kesu(naru)
		end,
	})
	-- 振り抜いた先で糸が鳴る火花
	dogu.chirasu(tenOf(1, 1), dogu.KIRAMEKI, iro2, if saigo then 16 else 6, if saigo then 0.9 else 0.6, 5)
	if saigo then
		dogu.shime(def, here, nagasa)
	end
end

-- 判定の箱の幅（無ければ既定）
local function habaOf(bamen: Bamen, ban: number, kitei: number): number
	local hit = bamen.kata.Hits[ban]
	local haba = if hit then hit.Shape.Width else nil
	return haba or kitei
end

local egakite: { [string]: KataEgakuDogu.Egakite } = {}

-- 乱舞（OenIto。糸脈・千筋）
egakite.OenSensuji = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		ami(dogu, bamen, { 0.38, 0.68, 0.97 }, 6)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		amiNoAtari(dogu, bamen, ban, kazu, 6)
	end,
}

-- チャージ（OenItowana。糸罠）
egakite.OenWana = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		ami(dogu, bamen, { 0.5, 0.97 }, 4)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		amiNoAtari(dogu, bamen, ban, kazu, 4)
	end,
}

-- 通常 3 段目（OenKarame。絡め取り）
egakite.OenKarame = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local hankei = bamen.hankei
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local hon = math.clamp(math.floor(def.Kazu), 1, 5)
		local times = atariNoToki(bamen)
		local todokuAt = times[1] or bamen.timeline.Startup
		local utsuAt = times[#times] or todokuAt
		local nageAt = math.max(todokuAt - NAGE_MAE, 0)
		-- 束の先の左右の開き（判定の箱の幅に収める）
		local hiraki = math.max(habaOf(bamen, 1, 4) / 2 - 0.9, 0)
		local ito: { { Part } } = {}
		for ban = 1, hon do
			local parts: { Part } = {}
			for index = 1, NAGE_FUSHI do
				parts[index] = dogu.buhin(Vector3.new(SORA_FUTOSA, SORA_FUTOSA, 1), iro, 1)
			end
			ito[ban] = parts
		end
		local tama = dogu.buhin(Vector3.new(0.5, 0.5, 0.5), iro2, 1)
		tama.Shape = Enum.PartType.Ball
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			-- 打ち払う時刻に消える（その後は鞭の線の残像が描く）
			local kosa = math.clamp((utsuAt - t) / 0.08, 0, 1)
			if t < nageAt or kosa <= 0 then
				for _, parts in ito do
					kakusu(parts)
				end
				tama.Transparency = 1
				return
			end
			-- 届くまでは波打ちながら先へ走り、届いたら張りつめて手前へ縮む
			local todoku, hari
			if t < todokuAt then
				todoku = hankei * nameraka((t - nageAt) / math.max(todokuAt - nageAt, 0.01))
				hari = 0
			else
				local hiku = nameraka((t - todokuAt) / NAGE_HIKU)
				todoku = hankei * (1 - (1 - NAGE_NOKORI) * hiku)
				hari = 1
			end
			local here = root.Position
			local muki = mukiOf(root)
			local yoko = mawasu(muki, math.pi / 2)
			local moto = Vector3.new(here.X, ashimoto, here.Z) + muki * 1.2
			local color = iro:Lerp(iro2, hari)
			local toumei = dogu.toumeiOf(0.05, kosa)
			local futosa = SORA_FUTOSA * (1 + 0.5 * hari)
			local function tenOf(ban: number, wariai: number): Vector3
				local zure = if hon > 1 then (ban - (hon + 1) / 2) / ((hon - 1) / 2) * hiraki else 0
				local nami = (1 - hari) * math.sin(wariai * math.pi * 2 + t * 22 + ban * 2) * 0.5
				local yama = (1 - hari) * math.sin(wariai * math.pi) * 0.7
				local takasa = NAGE_MOTO + (NAGE_SAKI - NAGE_MOTO) * wariai + yama
				return moto
					+ muki * (math.max(todoku - 1.2, 0.1) * wariai)
					+ yoko * ((zure + nami) * wariai)
					+ Vector3.new(0, takasa, 0)
			end
			for ban, parts in ito do
				for index, part in parts do
					part.Color = color
					haru(
						part,
						tenOf(ban, (index - 1) / NAGE_FUSHI),
						tenOf(ban, index / NAGE_FUSHI),
						futosa,
						futosa,
						toumei
					)
				end
			end
			-- 束の真ん中の先に、糸の結び目の光
			tama.Position = tenOf((hon + 1) / 2, 1)
			tama.Transparency = toumei
		end
		table.insert(bamen.jotai.kesu, function()
			for _, parts in ito do
				kesu(parts)
			end
			tama:Destroy()
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		if ban < kazu then
			-- 糸が届いた先で絡む火花
			local here = bamen.root.Position
			local saki = Vector3.new(here.X, bamen.ashimoto + NAGE_SAKI, here.Z) + mukiOf(bamen.root) * bamen.hankei
			dogu.chirasu(saki, dogu.KIRAMEKI, dogu.iroOf(bamen.def.Iro2), 10, 0.7, 5)
			return
		end
		-- 締め: 手繰った糸を右から左へ水平に打ち払う（締めの判定の箱の中）
		local hit = bamen.kata.Hits[kazu]
		local nagasa = if hit then hit.Shape.Range else nil
		muchi(dogu, bamen, nagasa or bamen.hankei, habaOf(bamen, kazu, 6), true, 4.8, 4.4, true)
	end,
}

-- 通常 1 段目（OenItomuchi。糸鞭）。右上から左下へ
egakite.OenMuchi = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		muchi(dogu, bamen, bamen.hankei, habaOf(bamen, 1, 6), true, 5.5, 4.2, false)
	end,
}

-- 通常 2 段目（OenKaeshi。返し糸）。左下から右上へ
egakite.OenKaeshi = {
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		muchi(dogu, bamen, bamen.hankei, habaOf(bamen, 1, 7), false, 4.2, 5.5, false)
	end,
}

return egakite
