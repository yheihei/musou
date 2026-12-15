--!strict
-- イチヤ（KariIchiya。雑賀の伝令、大筆）の型の見た目の描き手（#486。わいへい 2026-12-10「通常こうげきはその絵筆で空中に文字を
-- 書くような感じ」）。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは
-- KataEnshutsuController）。置き場所と走り方の計算は ReplicatedStorage.Shared の IchiyaEnshutsu、字の形と画を出す順は
-- 忍びいろはの光る字と同じ共通の表 MojiKaku。部品は型の道具（dogu.buhin）で作る（型の重さの記録 #317 に入る）。
--
-- - 1 段目（筆払い）・2 段目（撥ね筆）: 当たりの瞬間、体の前の宙に字の画（横の 1 画・縦の撥ねの 2 画）を Nobi 秒で書き、
--   Nokori 秒で薄れる。書いた所に墨の粒とひと粒のきらめき
-- - 3 段目（一筆書き）: 予備動作の間に、体の前の宙へ字の全部の画を順に書き（体の向きについて回る）、当たりで判定の直線に
--   沿って前へ走り、端の手前で薄れる。型をやめたら書きかけの字は消す
-- - チャージ（大筆の一文字。#487）: 予備動作の始めに、飛ぶ字と同じ所（ShurikenMitame.mojiMotoOf）へ判定の Ji の字を明朝体の札
--   （MojiSho。#555。読む人から見た左から右へ現れる）で素早く書き
--   （Kata 節の Moji の KakuHajime・KakuByo。体の向きについて回る）、当たりで消す（飛ぶ字は NageShurikenController が同じ所から
--   飛ばす）。当たりで墨の粒とカメラの小さな揺れ
-- - 乱舞の文字の嵐（#549。わいへい 2026-12-15「無数の文字の嵐が起きるかんじ」）: 筆で書いたいろは歌の字が、体の周りの三重の竜巻に
--   なって判定の円いっぱいに巻き上がる（粒の絵と大きな札）。締めで大きく広がって空へ抜ける
-- - 乱舞（いろは歌。#470）: 当たりごとに周りの宙へ字（い・ろ・は）を 1 つ Nobi 秒で書き散らし、Nokori 秒で薄れる（外を向いて
--   立てる）。締めは前に大きな字と、地面に広がる輪とカメラの揺れ
-- - 画の色は IroNami の七色を画ごとに順に回す（書くたびに始めの色をずらす。飛ぶ字に替わるチャージは飛ぶ字と同じ 1 色目から）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local IchiyaEnshutsu = require(ReplicatedStorage.Shared.IchiyaEnshutsu)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local MojiKaku = require(ReplicatedStorage.Shared.MojiKaku)
local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local MojiSho = require(script.Parent.Parent.MojiSho)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Katachi = IchiyaEnshutsu.Katachi

-- 墨の粒の大きさと散る速さ、きらめきの大きさと速さと数
local SUMI_OKISA = 0.7
local SUMI_HAYASA = 4
local KIRAMEKI_OKISA = 0.5
local KIRAMEKI_HAYASA = 6
local KIRAMEKI_KAZU = 4
-- 乱舞の締めの地面の輪の太さと濃さ
local WA_FUTOSA = 0.3
local WA_TOUMEI = 0.4
-- 書きかけの画の太さの下限（長さ 0 の部品を作らない）
local SAISHO = 0.05

-- 書くたびにずらす、始めの色の番号
local iroBan = 0
-- 3 段目の予備動作で書いた字（型の見た目 → 部品。当たりで走る見た目へ渡したら消す。型が捨てられたら一緒に捨てる）
local kaitaMoji: { [KataEgakuDogu.Jotai]: { Part } } = setmetatable({}, { __mode = "k" }) :: any

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 字の面の置き方。足もとの真ん中から前へ mae、高さ takasa に、前を向いて立てる
local function menOf(root: BasePart, ashimoto: number, muki: Vector3, mae: number, takasa: number): CFrame
	local naka = Vector3.new(root.Position.X, ashimoto + takasa, root.Position.Z) + muki * mae
	return CFrame.lookAt(naka, naka + muki)
end

-- 飛ぶ字の書く所（#487）。体の真ん中から前へ Mae・上へ Ue に、前を向いて立てる（飛ぶ字が飛び始める所と同じ）
local function mojiMenOf(root: BasePart, muki: Vector3): CFrame
	local naka = ShurikenMitame.mojiMotoOf(root.Position :: any, muki :: any) :: any
	return CFrame.lookAt(naka, naka + muki)
end

-- 字の画の部品を作る（まだ見せない）。画ごとの色は IroNami を順に回す。無ければ Iro2
-- 飛ぶ字に替わる型（tobu）は飛ぶ字と同じ色の並び（1 色目から）
local function kakuWoTsukuru(dogu: Dogu, def: KataEgakuDogu.Def, kazu: number, tobu: boolean?): { Part }
	iroBan += 1
	local nami = if tobu then Config.Kata.Moji.IroNami else def.IroNami
	local hajime = if tobu then 1 else iroBan
	local parts: { Part } = {}
	for index = 1, kazu do
		local rgb = if nami and #nami > 0 then nami[(hajime + index - 2) % #nami + 1] else def.Iro2
		parts[index] = dogu.buhin(Vector3.new(SAISHO, SAISHO, SAISHO), dogu.iroOf(rgb), 1)
	end
	return parts
end

-- 画の太さと透明度（飛ぶ字に替わる型は飛ぶ字と同じ Kata 節の Moji）
local function futosaOf(katachi: Katachi): number
	return if katachi.tobu then Config.Kata.Moji.Futosa else IchiyaEnshutsu.FUTOSA
end
local function tomeiOf(katachi: Katachi): number
	return if katachi.tobu then Config.Kata.Moji.Tomei else IchiyaEnshutsu.TOMEI
end

-- 画の部品を、字の面 men の上に、書けた割合と透明度で置く
local function oku(
	parts: { Part },
	list: { MojiKaku.Kaku },
	katachi: Katachi,
	men: CFrame,
	t: number,
	kakuByo: number,
	toumei: number
)
	for index, part in parts do
		local kaku = list[index]
		local miseru = MojiKaku.miseruOf(index, #parts, t, kakuByo)
		if not kaku or miseru <= 0 then
			part.Transparency = 1
			continue
		end
		local x, y, nagasa, katamuki = IchiyaEnshutsu.okiOf(katachi, kaku, miseru)
		local futosa = futosaOf(katachi)
		part.Size = Vector3.new(futosa, math.max(nagasa, SAISHO), futosa)
		part.CFrame = men * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, katamuki)
		part.Transparency = toumei
	end
end

-- 書いた所に墨の粒ときらめき
local function chirasu(dogu: Dogu, def: KataEgakuDogu.Def, ichi: Vector3)
	dogu.chirasu(ichi, dogu.KEMURI, dogu.iroOf(def.Iro), math.max(math.floor(def.Kazu), 1), SUMI_OKISA, SUMI_HAYASA)
	dogu.chirasu(ichi, dogu.KIRAMEKI, dogu.iroOf(def.Iro2), KIRAMEKI_KAZU, KIRAMEKI_OKISA, KIRAMEKI_HAYASA)
end

-- 1・2 段目: 当たりの瞬間に体の前の宙に画を Nobi 秒で書き、Nokori 秒で薄れる
local function kaku(dogu: Dogu, bamen: Bamen, katachi: Katachi, ban: number)
	local def = bamen.def
	local list = IchiyaEnshutsu.kakuOf(katachi, IchiyaEnshutsu.jiOf(def, ban))
	if not list then
		return
	end
	local root = bamen.root
	local men = menOf(root, bamen.ashimoto, mukiOf(root), katachi.mae, katachi.takasa)
	local parts = kakuWoTsukuru(dogu, def, #list)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
			oku(parts, list, katachi, men, t, def.Nobi, dogu.toumeiOf(tomeiOf(katachi), kosa))
		end,
		kesu = function()
			dogu.kesuAll(parts)
		end,
	})
	chirasu(dogu, def, men.Position)
end

-- 3 段目の予備動作: 体の前の宙へ字の全部の画を順に書く（体の向きについて回る）。書いた字は当たりで走らせる（hashiru）
local function kakiHajime(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def = bamen.def
	local ji = IchiyaEnshutsu.jiOf(def, 1, bamen.kata)
	local list = IchiyaEnshutsu.kakuOf(katachi, ji)
	if not list then
		return
	end
	-- 飛ぶ字に替わる型は、飛ぶ字と同じ明朝体の札 1 枚で書く（MojiSho。#555）。ほかは画の棒
	local fuda: Part? = nil
	if katachi.tobu and ji then
		fuda = dogu.buhin(Vector3.new(SAISHO, SAISHO, SAISHO), dogu.iroOf(def.Iro2), 1)
		MojiSho.haru(fuda :: Part, ji)
	end
	local parts = if fuda then { fuda } else kakuWoTsukuru(dogu, def, #list, katachi.tobu)
	-- 飛ぶ字に替わる型は、表の秒で素早く書く。ほかは予備動作の KAKU_WARIAI までに書く
	local moji = Config.Kata.Moji
	local kakuHajime = if katachi.tobu then moji.KakuHajime else 0
	local kakuByo = if katachi.tobu then moji.KakuByo else bamen.timeline.Startup * IchiyaEnshutsu.KAKU_WARIAI
	local jotai = bamen.jotai
	kaitaMoji[jotai] = parts
	jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		if kaitaMoji[jotai] ~= parts then
			return
		end
		local muki = mukiOf(root)
		local men = if katachi.tobu
			then mojiMenOf(root, muki)
			else menOf(root, ashimoto, muki, katachi.mae, katachi.takasa)
		if fuda then
			fuda.CFrame = men
			MojiSho.miseru(fuda, (t - kakuHajime) / math.max(kakuByo, 0.01), tomeiOf(katachi))
		else
			oku(parts, list, katachi, men, t - kakuHajime, kakuByo, tomeiOf(katachi))
		end
	end
	-- 型をやめたら書きかけの字を消す（走らせた字は走る見た目が消す）
	table.insert(jotai.kesu, function()
		if kaitaMoji[jotai] == parts then
			kaitaMoji[jotai] = nil
			dogu.kesuAll(parts)
		end
	end)
end

-- 乱舞の間の文字の嵐: 体を中心に回る筒（内・中・外）の中へ字の粒を湧かせ、筒ごと回す。大きな字の札が螺旋に昇る
local function arashi(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local nami = def.IroNami or { def.Iro2 }
	local yobi = bamen.timeline.Startup
	local owari = yobi + bamen.timeline.Active
	local sou: { { dai: Part, tsubu: { ParticleEmitter }, katachi: IchiyaEnshutsu.Sou } } = {}
	local fudaList: { ArashiDogu.Fuda } = {}
	local dai = dogu.buhin(Vector3.one * 0.2, dogu.iroOf(def.Iro2), 1)
	local shigoto: { () -> () } = {}
	local iroKazu = 0
	for _, katachi in IchiyaEnshutsu.ARASHI_SOU do
		table.insert(shigoto, function()
			local haba = bamen.hankei * katachi.hankei * 2
			local oki = dogu.buhin(Vector3.new(haba, katachi.takasa, haba), dogu.iroOf(def.Iro2), 1)
			local tsubuList: { ParticleEmitter } = {}
			for ban = 1, katachi.iro do
				iroKazu += 1
				tsubuList[ban] = ArashiDogu.tsubu(oki, {
					Color = ColorSequence.new(dogu.iroOf(nami[(iroKazu - 1) % #nami + 1])),
					Shape = Enum.ParticleEmitterShape.Cylinder,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
					ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
					EmissionDirection = Enum.NormalId.Top,
					-- 筒と一緒に回る
					LockedToPart = true,
					Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.5),
						NumberSequenceKeypoint.new(0.2, katachi.okisa),
						NumberSequenceKeypoint.new(1, katachi.okisa * 1.2),
					}),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.2),
						NumberSequenceKeypoint.new(0.15, 0),
						NumberSequenceKeypoint.new(0.75, 0.05),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Lifetime = NumberRange.new(0.6, 1),
					Speed = NumberRange.new(2, 6),
					Rotation = NumberRange.new(-20, 20),
					RotSpeed = NumberRange.new(-40, 40),
				}, ArashiDogu.IROHA)
			end
			table.insert(sou, { dai = oki, tsubu = tsubuList, katachi = katachi })
		end)
	end
	for index = 1, IchiyaEnshutsu.ARASHI_FUDA do
		table.insert(shigoto, function()
			fudaList[index] = ArashiDogu.fuda(dai, ArashiDogu.IROHA, index, dogu.iroOf(nami[(index - 1) % #nami + 1]))
		end)
	end
	local kumu = ArashiDogu.kumu(shigoto, yobi * 0.7)
	local hajimari = yobi - IchiyaEnshutsu.ARASHI_MAE
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		kumu(t)
		local here = Vector3.new(root.Position.X, ashimoto, root.Position.Z)
		dai.Position = here
		for _, item in sou do
			item.dai.CFrame = CFrame.new(here + Vector3.new(0, 1 + item.katachi.takasa / 2, 0))
				* CFrame.Angles(0, t * item.katachi.hayasa, 0)
			for _, tsubu in item.tsubu do
				-- 溜めの間も字が少し湧く
				tsubu.Enabled = t > 0.3 and t < owari - 0.1
				tsubu.Rate = item.katachi.rate * (if t >= hajimari then 1 else IchiyaEnshutsu.ARASHI_TAME)
			end
		end
		for index, fuda in fudaList do
			local u = IchiyaEnshutsu.arashiFudaOf(t - hajimari, owari - hajimari, index, bamen.hankei)
			if u then
				ArashiDogu.fudaWoOku(
					dogu,
					fuda,
					here + Vector3.new(u.x, u.takasa, u.z),
					u.okisa,
					u.toumei,
					math.sin(t * 5 + index * 2) * 14
				)
			else
				ArashiDogu.fudaWoKakusu(fuda)
			end
		end
	end
	table.insert(bamen.jotai.kesu, function()
		dai:Destroy()
		for _, item in sou do
			item.dai:Destroy()
		end
	end)
end

-- 乱舞の当たり: 周りの宙へ字を 1 つ書き散らす（外を向いて立てる）。締めは前に大きな字と、地面に広がる輪とカメラの揺れ
local function kakiChirasu(dogu: Dogu, bamen: Bamen, katachi: Katachi, ban: number, kazu: number)
	local def = bamen.def
	local list = IchiyaEnshutsu.kakuOf(katachi, IchiyaEnshutsu.jiOf(def, ban, bamen.kata))
	if not list then
		return
	end
	local root = bamen.root
	local oki = IchiyaEnshutsu.chirasuOf(katachi, bamen.hankei, ban, kazu)
	local mae = mukiOf(root)
	local migi = Vector3.new(-mae.Z, 0, mae.X)
	local muki = mae * math.cos(oki.kakudo) + migi * math.sin(oki.kakudo)
	local men = menOf(root, bamen.ashimoto, muki, oki.kyori, katachi.takasa)
	-- 字の大きさは当たりごとに替わる（締めは大きい）ので、形の写しで置く
	local ookisa = table.clone(katachi)
	ookisa.okisa = oki.okisa
	local parts = kakuWoTsukuru(dogu, def, #list)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
			oku(parts, list, ookisa, men, t, def.Nobi, dogu.toumeiOf(tomeiOf(katachi), kosa))
		end,
		kesu = function()
			dogu.kesuAll(parts)
		end,
	})
	chirasu(dogu, def, men.Position)
	if ban >= kazu then
		local nami = def.IroNami
		local iro = dogu.iroOf(if nami and #nami > 0 then nami[1] else def.Iro2)
		local chushin = Vector3.new(root.Position.X, bamen.ashimoto + 0.2, root.Position.Z)
		dogu.hirogaruWa(def, CFrame.new(chushin), bamen.hankei, iro, WA_FUTOSA, WA_TOUMEI)
		dogu.shime(def, root.Position, bamen.hankei)
	end
end

-- チャージの当たり: 書いた字を消す（同じ所から飛ぶ字が飛ぶ）。墨の粒とカメラの小さな揺れ
local function tobasu(dogu: Dogu, bamen: Bamen)
	local parts = kaitaMoji[bamen.jotai]
	kaitaMoji[bamen.jotai] = nil
	if parts then
		dogu.kesuAll(parts)
	end
	local root = bamen.root
	chirasu(dogu, bamen.def, mojiMenOf(root, mukiOf(root)).Position)
	dogu.shime(bamen.def, root.Position, bamen.hankei)
end

-- 3 段目の当たり: 書いた字が判定の直線に沿って前へ走り、端の手前で Nokori 秒で薄れる
local function hashiru(dogu: Dogu, bamen: Bamen, katachi: Katachi)
	local def = bamen.def
	local list = IchiyaEnshutsu.kakuOf(katachi, IchiyaEnshutsu.jiOf(def, 1))
	if not list then
		return
	end
	local root = bamen.root
	local muki = mukiOf(root)
	local hajimeNo = Vector3.new(root.Position.X, bamen.ashimoto, root.Position.Z)
	-- 予備動作で書いた字を受け取る（見え始めが遅れて書いていなければ、書き終えた字を作る）
	local parts = kaitaMoji[bamen.jotai] or kakuWoTsukuru(dogu, def, #list)
	kaitaMoji[bamen.jotai] = nil
	local hashiruByo = IchiyaEnshutsu.hashiruByoOf(katachi, bamen.kata)
	local kata = bamen.kata
	dogu.tasu({
		hajime = os.clock(),
		nagasa = hashiruByo + def.Nokori,
		koshin = function(t: number)
			local mae = IchiyaEnshutsu.hashiruOf(katachi, kata, t)
			local naka = hajimeNo + muki * mae + Vector3.new(0, katachi.takasa, 0)
			local men = CFrame.lookAt(naka, naka + muki)
			local kosa = if t <= hashiruByo then 1 else 1 - (t - hashiruByo) / def.Nokori
			-- 書き終えた字（書けた割合 1）のまま走る
			oku(parts, list, katachi, men, 1, 0, dogu.toumeiOf(tomeiOf(katachi), kosa))
		end,
		kesu = function()
			dogu.kesuAll(parts)
		end,
	})
	chirasu(dogu, def, menOf(root, bamen.ashimoto, muki, katachi.mae, katachi.takasa).Position)
end

local function egakiteOf(katachi: Katachi): KataEgakuDogu.Egakite
	return {
		hajime = function(dogu: Dogu, bamen: Bamen)
			if katachi.kakuMae then
				kakiHajime(dogu, bamen, katachi)
			elseif katachi.chirasu then
				arashi(dogu, bamen)
			end
		end,
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			if katachi.chirasu then
				kakiChirasu(dogu, bamen, katachi, ban, kazu)
			elseif katachi.tobu then
				tobasu(dogu, bamen)
			elseif katachi.hashiru then
				hashiru(dogu, bamen, katachi)
			else
				kaku(dogu, bamen, katachi, ban)
			end
		end,
	}
end

-- 種類ごとの描き手（IchiyaHarai・IchiyaHane・IchiyaHitofude・IchiyaOmoji・IchiyaRanbu）
local hyo: { [string]: KataEgakuDogu.Egakite } = {}
for kind, katachi in IchiyaEnshutsu.KATACHI do
	hyo[kind] = egakiteOf(katachi)
end

return hyo
