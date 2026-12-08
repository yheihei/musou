--!strict
-- 狐白（刀・抜き打ち。#431）の通常 3 段とチャージの見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す
-- （形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・
-- 予兆の印・骨の動き・刀には触らない（刀に Attachment も軌跡も足さない）。乱舞（KohakuRanbu。種類 Zangeki）は
-- KataEnshutsuController が今までどおり描く。
--
-- 見分けは「白い刃の光の弧」。乱舞の斬撃の弧と同じ、振る面に垂直に立てた 2 枚の帯（外は狐火の浅葱で淡く幅広、内は白く
-- 細い。両端が細る）で、刀の通り道を端から端へ走る。体を覆う光は出さず、体の前（刀の通り道）にだけ出す（伊賀3 の
-- 狐白でない者の強敵のオーラと重ねても、体と顔を隠さない）。素材は部品の色と、組み込みの粒の絵（火花）だけ。
-- - KohakuKesa（通常 1 段目。袈裟）: 当たりで、右上から左下へ斜めに走る弧
-- - KohakuNagi（通常 2 段目。横薙ぎ）: 当たりで、左から右へ水平に走る弧
-- - KohakuOroshi（通常 3 段目。真っ向）: 当たりで、頭の上から前の地面へ落ちる縦の弧。斬り下ろした先から判定の箱の先まで、
--   地面の細い裂け目が走る。カメラを少し揺らす
-- - KohakuIai（チャージ。抜き打ち）: 予備動作の間、鞘口（左の腰の刀の根元）に光が溜まり、判定の扇の縁の内側に浅葱の
--   細い線（刃筋）が左の端から右へ伸びて、扇の向きと広さを見せる（下忍の頭の高さより上の細い線だけ。足元の予兆は
--   覆わない）。判定の時刻に、同じ線の所を扇いっぱいの横一文字の弧が左から右へ走る
-- 弧・裂け目の形と、溜めの進みは KohakuZan.luau が決める（判定の形の中に収める。KohakuZan.spec.luau）。時刻は bamen.timeline
-- （予備動作と判定の時刻）から、弧の走る速さと残る長さは型の Enshutsu の Nobi・Nokori から決める（秒は書かない）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KohakuZan = require(ReplicatedStorage.Shared.KohakuZan)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 外と内の帯の、いちばん濃いときの透明度
local SOTO_TOUMEI = 0.45
local UCHI_TOUMEI = 0.02
-- カメラから見て操作キャラの手前に重なる帯（dogu.temaeOf。#307）は透かす。重なりきった時の透明度と、重なりを見る幅
local TEMAE_TOUMEI = 0.9
local TEMAE_HABA = 2
-- 裂け目の、地面からの高さと厚み（細い線。予兆の印を覆わない）
local JI_UKI = 0.24
local JI_ATSUSA = 0.1
-- 抜き打ちの溜め: 刃筋の細い線の太さと透明度（始めと、抜く直前）。細くても扇の向きと広さが読める濃さにする
-- （おえんの宙の糸と同じくらい。太さ 0.16・透明度 0.2〜0.02）
local SEN_FUTOSA = 0.18
local SEN_TOUMEI = 0.3
local SEN_TOUMEI_OWARI = 0.05
-- 鞘口の光: 芯の玉の大きさ（始めと終わり）と抜く直前の閃きで足す割合、暈の玉の倍率と透明度（体を覆わない大きさ。
-- 暈はいちばん大きい時で 2 スタッドより小さい）、刀が見つからない体での鞘口の位置（体の向きを前とした、足もとからの
-- 右・高さ・前）
local TAMA_HAJIME = 0.3
local TAMA_OWARI = 1
local TAMA_HIRAMEKI = 0.25
local KASA_BAI = 1.5
local KASA_TOUMEI = 0.7
local SAYAGUCHI = Vector3.new(-1.1, 2.9, -0.5)

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local muki = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local here = root.Position
	local ashi = Vector3.new(here.X, ashimoto, here.Z)
	return CFrame.lookAt(ashi, ashi + muki)
end

-- KohakuZan の位置（前・右・高さ）を、座標 base の世界の位置にする。uki は高さに足す幅
local function ichiOf(base: CFrame, ten: KohakuZan.Ten, uki: number): Vector3
	return base * Vector3.new(ten.migi, ten.takasa + uki, -ten.mae)
end

local function narabiOf(base: CFrame, ten: { KohakuZan.Ten }, uki: number): { Vector3 }
	local narabi: { Vector3 } = {}
	for index, one in ten do
		narabi[index] = ichiOf(base, one, uki)
	end
	return narabi
end

-- 弧 ko の帯の立つ向きを、座標 base の世界の向きにする
local function tatsuOf(base: CFrame, ko: KohakuZan.Ko): Vector3
	return base:VectorToWorldSpace(Vector3.new(ko.tatsu.migi, ko.tatsu.takasa, -ko.tatsu.mae))
end

local function tsukuru(dogu: Dogu, kazu: number, color: Color3): { Part }
	local parts: { Part } = {}
	for index = 1, kazu do
		parts[index] = dogu.buhin(Vector3.new(0.1, 0.1, 1), color, 1)
	end
	return parts
end

local function kakusu(parts: { Part })
	for _, part in parts do
		part.Transparency = 1
	end
end

-- 帯の部品 parts を、折れ線 narabi（部品の数 + 1 個の点）の上に置く。tatsu は帯の立つ向き、takasa は帯の高さ（hosoru なら
-- 両端を細らせる）、atsusa は厚み。miseru（0〜1）までの部品だけ見せる。temae なら、操作キャラの手前に重なる部品を透かす
local function obiWoOku(
	dogu: Dogu,
	parts: { Part },
	narabi: { Vector3 },
	tatsu: Vector3,
	takasa: number,
	atsusa: number,
	toumei: number,
	hosoru: boolean,
	miseru: number,
	temae: boolean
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
		part.Transparency = if temae
			then toumei + math.max(TEMAE_TOUMEI - toumei, 0) * dogu.temaeOf(naka, TEMAE_HABA)
			else toumei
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

-- ban 回目の判定の形から、この型の弧を決める（形の合わない判定は nil）
local function koOf(bamen: Bamen, ban: number): KohakuZan.Ko?
	local hit = bamen.kata.Hits[ban] or bamen.kata.Hits[1]
	return if hit then KohakuZan.koOf(bamen.def.Kind, hit.Shape, bamen.def.Kazu) else nil
end

-- 当たりの斬撃の弧（通常 3 段）。刀の通り道を、始めの端から終わりの端へ走って消える。sakeme なら、弧の終わりから
-- 地面の裂け目を前へ走らせ、カメラを揺らす（3 段目）
local function zan(dogu: Dogu, bamen: Bamen, ban: number, sakeme: boolean)
	local def = bamen.def
	local ko = koOf(bamen, ban)
	if not ko then
		return
	end
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local narabi = narabiOf(base, ko.ten, 0)
	local tatsu = tatsuOf(base, ko)
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local soto = tsukuru(dogu, #narabi - 1, iro2)
	local uchi = tsukuru(dogu, #narabi - 1, iro)
	local hit = bamen.kata.Hits[ban] or bamen.kata.Hits[1]
	local ware: { Vector3 } = if sakeme and hit then narabiOf(base, KohakuZan.sakemeOf(hit.Shape, ko), JI_UKI) else {}
	local wareParts: { Part } = {}
	for index = 1, math.max(#ware - 1, 0) do
		-- 根元は白く、先は浅葱へ
		wareParts[index] = dogu.buhin(Vector3.new(0.1, JI_ATSUSA, 1), iro:Lerp(iro2, (index - 1) / (#ware - 1)), 1)
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local kosa = KohakuZan.kosaOf(def, t)
			local miseru = KohakuZan.miseruOf(def, t)
			obiWoOku(
				dogu,
				soto,
				narabi,
				tatsu,
				ko.obi.sotoTakasa,
				ko.obi.sotoAtsusa,
				dogu.toumeiOf(SOTO_TOUMEI, kosa),
				true,
				miseru,
				true
			)
			obiWoOku(
				dogu,
				uchi,
				narabi,
				tatsu,
				ko.obi.uchiTakasa,
				ko.obi.uchiAtsusa,
				dogu.toumeiOf(UCHI_TOUMEI, kosa),
				true,
				miseru,
				true
			)
			-- 裂け目は根元から先へ走り、先へ行くほど細い
			local susumi = KohakuZan.sakemeSusumiOf(def, t)
			local kazu = #wareParts
			for index, part in wareParts do
				local kara = (index - 1) / kazu
				local a = ware[index]
				local b = a:Lerp(ware[index + 1], math.clamp((susumi - kara) * kazu, 0, 1))
				local nagasa = (b - a).Magnitude
				if susumi <= kara or nagasa < 0.05 or kosa <= 0 then
					part.Transparency = 1
					continue
				end
				local futosa = KohakuZan.SAKEME_MOTO + (KohakuZan.SAKEME_SAKI - KohakuZan.SAKEME_MOTO) * kara
				part.Size = Vector3.new(futosa, JI_ATSUSA, nagasa)
				part.CFrame = CFrame.lookAt((a + b) / 2, b)
				part.Transparency = dogu.toumeiOf(0.05, kosa)
			end
		end,
		kesu = function()
			dogu.kesuAll(soto)
			dogu.kesuAll(uchi)
			dogu.kesuAll(wareParts)
		end,
	})
	if sakeme then
		-- 斬り下ろした先で散る狐火の火花（裂け目の根元。判定の箱の真ん中あたり）
		dogu.chirasu(narabi[#narabi] + Vector3.new(0, 0.6, 0), dogu.KIRAMEKI, iro2, 8, 0.8, 4)
		dogu.shime(def, bamen.root.Position, bamen.hankei)
	else
		-- 振り抜いた先に残る狐火の火花を少し（弧の終わりの端から体の側へ寄せて置く。判定の外へ散らさない）
		local owari = narabi[#narabi]:Lerp(narabi[1], 0.25)
		dogu.chirasu(owari, dogu.KIRAMEKI, iro2, 4, 0.6, 3)
	end
end

-- 鞘口（左の腰へ納めた刀の根元）の位置。刀の刃（Buki の Blade）が見つからない体では、左の腰の決まった位置。読むだけで、
-- 刀には何も足さない
local function sayaguchiOf(model: Model, base: CFrame): Vector3
	local buki = model:FindFirstChild("Buki")
	local blade = if buki then buki:FindFirstChild("Blade") else nil
	if blade and blade:IsA("BasePart") then
		return blade.CFrame * Vector3.new(0, 0, blade.Size.Z / 2)
	end
	return base * SAYAGUCHI
end

local egakite: { [string]: KataEgakuDogu.Egakite } = {}

-- 通常 1 段目（KohakuKesa。袈裟）。右上から左下へ
egakite[KohakuZan.KESA] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, _kazu: number)
		zan(dogu, bamen, ban, false)
	end,
}

-- 通常 2 段目（KohakuNagi。横薙ぎ）。左から右へ水平に
egakite[KohakuZan.NAGI] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, _kazu: number)
		zan(dogu, bamen, ban, false)
	end,
}

-- 通常 3 段目（KohakuOroshi。真っ向の斬り下ろし）。頭の上から前の地面へ。地面の裂け目
egakite[KohakuZan.OROSHI] = {
	atari = function(dogu: Dogu, bamen: Bamen, ban: number, _kazu: number)
		zan(dogu, bamen, ban, true)
	end,
}

-- チャージ（KohakuIai。抜き打ち）。溜めの鞘口の光と刃筋の細い線、判定の時刻の横一文字の弧。続く見た目は、型を出し始めて
-- からの秒だけで姿が決まる（途中から見え始めても同じ姿になる）
egakite[KohakuZan.IAI] = {
	hajime = function(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local ko = koOf(bamen, 1)
		if not ko then
			return
		end
		local model = bamen.model
		local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
		local times = atariNoToki(bamen)
		local nukuAt = times[1] or bamen.timeline.Startup
		local nagasa = KataEnshutsu.nagasaOf(def)
		local kazu = #ko.ten - 1
		local soto = tsukuru(dogu, kazu, iro2)
		local uchi = tsukuru(dogu, kazu, iro)
		local tama = dogu.buhin(Vector3.new(TAMA_HAJIME, TAMA_HAJIME, TAMA_HAJIME), iro, 1)
		tama.Shape = Enum.PartType.Ball
		local kasa = dogu.buhin(Vector3.new(TAMA_HAJIME, TAMA_HAJIME, TAMA_HAJIME), iro2, 1)
		kasa.Shape = Enum.PartType.Ball
		-- 抜いた時の体の位置と向き（弧は抜いた所に残す。後隙の間に体が動いても付いていかない）
		local nuita: CFrame? = nil
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			if t < nukuAt then
				-- 溜め: 鞘口の光が大きくなり、抜く直前に白く閃く。刃筋の細い線が左の端から右へ伸びる
				local tame = KohakuZan.tameOf(nukuAt, t)
				local base = kijunOf(root, ashimoto)
				local kuchi = sayaguchiOf(model, base)
				local okisa = (TAMA_HAJIME + (TAMA_OWARI - TAMA_HAJIME) * tame.hikari)
					* (1 + TAMA_HIRAMEKI * tame.hirameki)
				tama.Size = Vector3.new(okisa, okisa, okisa)
				tama.Position = kuchi
				tama.Transparency = 0.25 - 0.25 * tame.hikari
				kasa.Size = Vector3.new(okisa, okisa, okisa) * KASA_BAI
				kasa.Position = kuchi
				kasa.Transparency = KASA_TOUMEI - 0.2 * tame.hirameki
				kakusu(uchi)
				obiWoOku(
					dogu,
					soto,
					narabiOf(base, ko.ten, 0),
					tatsuOf(base, ko),
					SEN_FUTOSA,
					SEN_FUTOSA,
					SEN_TOUMEI + (SEN_TOUMEI_OWARI - SEN_TOUMEI) * tame.hirameki,
					false,
					tame.sen,
					false
				)
				return
			end
			tama.Transparency = 1
			kasa.Transparency = 1
			local u = t - nukuAt
			local kosa = KohakuZan.kosaOf(def, u)
			if u > nagasa or kosa <= 0 then
				kakusu(soto)
				kakusu(uchi)
				return
			end
			-- 抜き打ち: 扇いっぱいの横一文字の弧が、左の端から右の端へ走って消える
			local base = nuita or kijunOf(root, ashimoto)
			nuita = base
			local narabi = narabiOf(base, ko.ten, 0)
			local tatsu = tatsuOf(base, ko)
			local miseru = KohakuZan.miseruOf(def, u)
			obiWoOku(
				dogu,
				soto,
				narabi,
				tatsu,
				ko.obi.sotoTakasa,
				ko.obi.sotoAtsusa,
				dogu.toumeiOf(SOTO_TOUMEI, kosa),
				true,
				miseru,
				true
			)
			obiWoOku(
				dogu,
				uchi,
				narabi,
				tatsu,
				ko.obi.uchiTakasa,
				ko.obi.uchiAtsusa,
				dogu.toumeiOf(UCHI_TOUMEI, kosa),
				true,
				miseru,
				true
			)
		end
		table.insert(bamen.jotai.kesu, function()
			dogu.kesuAll(soto)
			dogu.kesuAll(uchi)
			tama:Destroy()
			kasa:Destroy()
		end)
	end,
	atari = function(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
		-- 抜いた左の腰で散る狐火の火花を少し（体のそばに留める）と、カメラの揺れ（弧は hajime の続く見た目が描く）
		local base = kijunOf(bamen.root, bamen.ashimoto)
		dogu.chirasu(base * SAYAGUCHI, dogu.KIRAMEKI, dogu.iroOf(bamen.def.Iro2), 8, 0.7, 3)
		dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
	end,
}

return egakite
