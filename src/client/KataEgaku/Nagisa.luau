--!strict
-- 凪紗（巻物。#470）の通常 3 段・影縫い・乱舞の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は
-- KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・予兆の印・骨の動き・
-- 巻物には触らない。影分身の術（判定なし）の写しと足元の印は BunshinController が描く。
--
-- 見分けは「巻物の通り道に残る白い光の帯（縁は影分身の印と同じ水色）」。狐白の斬撃の弧と同じ、立てた 2 枚の帯で、通り道を
-- 端から端へ走って消える。体を覆う光は出さず、体の前（巻物の通り道）にだけ出す。
-- - NagisaUchi（通常 1 段目。巻物打ち）: 当たりで、右の腰から箱の先へ突き出す帯。先に水色の火花を少し
-- - NagisaHarai（通常 2 段目。巻物払い）: 当たりで、扇の縁の内側を右から左へ薙ぐ帯
-- - NagisaMakiuchi（通常 3 段目。巻き打ち）: 当たりで、体の前から箱の先へ波打って伸びる平たい巻物の帯（紙の色）。先で火花と
--   カメラの小さな揺れ
-- - NagisaKagenui（チャージ。影縫い）: 予備動作の間、足元から外へ影の細い線が伸びる（地面の細い線。予兆の円を覆わない）。
--   判定の時刻に、線の上に影が噴き上がり、線に沿って縫い目（絵の帯。#555）が一斉に走り、影の煙と水色の輪が判定の半径まで
--   広がる。カメラを揺らす
-- - NagisaRanbu（乱舞）: 当たりごとに体の周りを薙ぐ帯（回るたびに向きを替える）。締めは頭の上から前の地面へ叩き付ける縦の帯と、
--   判定の半径まで広がる水色の輪。カメラを揺らす（分身は BunshinController が並べる）
-- 帯と線の形は NagisaEnshutsu.luau が決める（判定の形の中に収める。NagisaEnshutsu.spec.luau）。時刻は bamen.timeline
-- （予備動作と判定の時刻）から、帯の走る速さと残る長さは型の Enshutsu の Nobi・Nokori から決める（秒は書かない）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KohakuZan = require(ReplicatedStorage.Shared.KohakuZan)
local NagisaEnshutsu = require(ReplicatedStorage.Shared.NagisaEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 外と内の帯の、いちばん濃いときの透明度
local SOTO_TOUMEI = 0.45
local UCHI_TOUMEI = 0.05
-- 巻き打ちの紙の帯は濃く（紙が見えるように）
local KAMI_TOUMEI = 0.1
-- カメラから見て操作キャラの手前に重なる帯（dogu.temaeOf。#307）は透かす。重なりきった時の透明度と、重なりを見る幅
local TEMAE_TOUMEI = 0.9
local TEMAE_HABA = 2
-- 影の線の、地面からの高さと厚み（細い線。予兆の印を覆わない）と、透明度（伸び始めと、溜めの終わり）
local JI_UKI = 0.24
local JI_ATSUSA = 0.1
local SEN_TOUMEI = 0.45
local SEN_TOUMEI_OWARI = 0.15
-- 噴き上がる影の、いちばん濃いときの透明度
local TOGE_TOUMEI = 0.2
-- 輪の太さといちばん濃いときの透明度
local WA_FUTOSA = 0.5
local WA_TOUMEI = 0.2

-- 足もとを原点に、体の向き（水平）を前にした座標
-- 影縫いの縫い目の帯の幅と、縫い目が線の先まで走る秒
local NUIME_HABA = 1.5
local NUIME_HASHIRU = 0.08
-- 1 コマに作る縫い目の帯の数
local NUIME_KOMA = 3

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

-- 当たりの帯。通り道を始めの端から終わりの端へ走って消える。返すのは帯の終わりの端（世界の位置）。帯が決まらなければ nil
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
	-- 細らせない帯（巻き打ちの紙）は、芯を濃くする
	local uchiToumei = if ko.hosoru then UCHI_TOUMEI else KAMI_TOUMEI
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
				dogu.toumeiOf(uchiToumei, kosa),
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

local egakite: { [string]: KataEgakuDogu.Egakite } = {}

-- 通常 1 段目（NagisaUchi。巻物打ち）。突き出した先に水色の火花を少し（帯の終わりから体の側へ寄せて、判定の外へ散らさない）
egakite[NagisaEnshutsu.UCHI] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		local saki = obi(dogu, bamen, ban, kazu)
		if saki then
			local here = bamen.root.Position
			local ichi = saki:Lerp(Vector3.new(here.X, saki.Y, here.Z), 0.15)
			dogu.chirasu(ichi, dogu.KIRAMEKI, dogu.iroOf(bamen.def.Iro2), 4, 0.6, 3)
		end
	end,
}

-- 通常 2 段目（NagisaHarai。巻物払い）。右から左へ
egakite[NagisaEnshutsu.HARAI] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		obi(dogu, bamen, ban, kazu)
	end,
}

-- 通常 3 段目（NagisaMakiuchi。巻き打ち）。伸びる巻物の帯。先で火花とカメラの小さな揺れ
egakite[NagisaEnshutsu.MAKIUCHI] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
		local saki = obi(dogu, bamen, ban, kazu)
		if saki then
			dogu.chirasu(saki, dogu.KIRAMEKI, dogu.iroOf(bamen.def.Iro2), 8, 0.7, 4)
		end
		dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
	end,
}

-- チャージ（NagisaKagenui。影縫い）。溜めの影の線と、判定の時刻に噴き上がる影。続く見た目は、型を出し始めてからの秒だけで
-- 姿が決まる（途中から見え始めても同じ姿になる）
egakite[NagisaEnshutsu.KAGENUI] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local hit = bamen.kata.Hits[1]
		local senList = if hit then NagisaEnshutsu.senOf(hit.Shape, def.Kazu) else {}
		if #senList == 0 then
			return
		end
		local hits = ActionState.hits(bamen.timeline)
		local nuiAt = if hits[1] then hits[1].at else bamen.timeline.Startup
		local nagasa = KataEnshutsu.nagasaOf(def)
		local sen = tsukuru(dogu, #senList, dogu.iroOf(def.Iro))
		-- 縫った時の体の位置と向き（線は縫った所に残す）
		local nuita: CFrame? = nil
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			local nobi, toumei = 1, 1
			if t < nuiAt then
				local tame = KohakuZan.tameOf(nuiAt, t)
				nobi = tame.sen
				toumei = SEN_TOUMEI + (SEN_TOUMEI_OWARI - SEN_TOUMEI) * tame.hikari
			else
				local kosa = NagisaEnshutsu.kosaOf(def, t - nuiAt)
				nobi = 1
				toumei = if t - nuiAt > nagasa then 1 else dogu.toumeiOf(SEN_TOUMEI_OWARI, kosa)
				nuita = nuita or kijunOf(root, ashimoto)
			end
			local base = nuita or kijunOf(root, ashimoto)
			for index, part in sen do
				local one = senList[index]
				local a = ichiOf(base, one.moto, JI_UKI)
				local b = a:Lerp(ichiOf(base, one.saki, JI_UKI), nobi)
				if toumei >= 0.99 or (b - a).Magnitude < 0.05 then
					part.Transparency = 1
					continue
				end
				part.Size = Vector3.new(NagisaEnshutsu.SEN_FUTOSA, JI_ATSUSA, (b - a).Magnitude)
				part.CFrame = CFrame.lookAt((a + b) / 2, b)
				part.Transparency = toumei
			end
		end
		table.insert(bamen.jotai.kesu, function()
			dogu.kesuAll(sen)
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		local def = bamen.def
		local hit = bamen.kata.Hits[1]
		local senList = if hit then NagisaEnshutsu.senOf(hit.Shape, def.Kazu) else {}
		local base = kijunOf(bamen.root, bamen.ashimoto)
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local toge: { Part } = {}
		local ichi: { Vector3 } = {}
		-- 影の線を地面へ縫い止める縫い目（絵の帯。#555）。縫った瞬間に一斉に走り、影と一緒に薄れる
		-- 帯は当たりのコマに重ねず、次のコマから NUIME_KOMA 本ずつ作る（当たりのコマの重さを上限に収める）
		local nuime: { { obi: KataKazari.Obi, kara: number } } = {}
		local nuiSen: { { a: Vector3, b: Vector3 } } = {}
		local nuiKoma = 0
		for index, one in senList do
			toge[index] = dogu.buhin(Vector3.new(0.1, 0.1, 0.1), iro, 1)
			ichi[index] = ichiOf(base, NagisaEnshutsu.togeOf(one), 0)
			nuiSen[index] = { a = ichiOf(base, one.moto, 0), b = ichiOf(base, one.saki, 0) }
		end
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				nuiKoma += 1
				if nuiKoma >= 2 then
					for _ = 1, NUIME_KOMA do
						local one = nuiSen[#nuime + 1]
						if not one then
							break
						end
						table.insert(nuime, {
							obi = KataKazari.jimenObi(
								dogu,
								one.a,
								one.b,
								NUIME_HABA,
								NUIME_HABA,
								JI_UKI + 0.04,
								KataKazari.E.NUIME,
								iro2,
								0
							),
							kara = t,
						})
					end
				end
				local toumei = dogu.toumeiOf(0, NagisaEnshutsu.kosaOf(def, t))
				for _, nui in nuime do
					KataKazari.obiWoMiseru(nui.obi, math.clamp((t - nui.kara) / NUIME_HASHIRU, 0, 1), toumei)
				end
			end,
			kesu = function()
				for _, nui in nuime do
					nui.obi.dai:Destroy()
				end
			end,
		})
		local futosa = NagisaEnshutsu.TOGE_FUTOSA
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				local takasa = NagisaEnshutsu.TOGE_TAKASA * NagisaEnshutsu.nobiOf(def, t)
				local toumei = dogu.toumeiOf(TOGE_TOUMEI, NagisaEnshutsu.kosaOf(def, t))
				for index, part in toge do
					if takasa < 0.05 or toumei >= 0.99 then
						part.Transparency = 1
						continue
					end
					part.Size = Vector3.new(futosa, takasa, futosa)
					part.Position = ichi[index] + Vector3.new(0, takasa / 2, 0)
					part.Transparency = toumei
				end
			end,
			kesu = function()
				dogu.kesuAll(toge)
			end,
		})
		local chushin = base.Position
		dogu.chirasu(chushin + Vector3.new(0, 1.5, 0), dogu.KEMURI, iro, 10, 2.2, bamen.hankei * 0.8)
		dogu.hirogaruWa(def, CFrame.new(chushin + Vector3.new(0, JI_UKI, 0)), bamen.hankei, iro2, WA_FUTOSA, WA_TOUMEI)
		dogu.shime(def, bamen.root.Position, bamen.hankei)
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
