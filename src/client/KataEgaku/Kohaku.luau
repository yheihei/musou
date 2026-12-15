--!strict
-- 狐白（刀・抜き打ち。#431）の通常 3 段とチャージの見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す
-- （形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・
-- 予兆の印・骨の動き・刀には触らない（刀に Attachment も軌跡も足さない）。乱舞（KohakuRanbu。種類 Zangeki と、重ねる
-- KohakuArashi）は KataEnshutsuController と KohakuArashi.luau が描く。ここの関数は乱舞からは呼ばれない。
--
-- 見分けは「薄い一閃」（#557。前は Neon の板を並べた弧で、角ばった水色の帯に見えた）。刀の通り道（KohakuZan の弧。判定の形の
-- 中）を通る絵の帯 2 本（外は狐火の浅葱のかすれた筆の跡、内は青白い細い芯。KataKazari の絵）で、面はカメラへ向く。始めは
-- 細く、頭が端から端へ走り、尾が追って消える。体を覆う光は出さない（前の鞘口の光の玉はやめた）。
-- - KohakuKesa（通常 1 段目。袈裟）: 当たりで、右上から左下へ斜めに走る一閃
-- - KohakuNagi（通常 2 段目。横薙ぎ）: 当たりで、左から右へ水平に走る一閃
-- - KohakuOroshi（通常 3 段目。真っ向）: 当たりで、頭の上から前の地面へ落ちる縦の一閃。斬り下ろした先から判定の箱の先まで、
--   地面の裂け目（地割れの絵の帯。縁が浅葱）が走る。カメラを少し揺らす
-- - KohakuIai（チャージ。抜き打ち）: 予備動作の間、判定の扇の縁の内側に浅葱の細い線（刃筋）が左の端から右へ伸びて、扇の
--   向きと広さを見せる（下忍の頭の高さより上の細い線だけ。足元の予兆は覆わない。#431 のまま）。抜く直前に、鞘口で小さな
--   閃きが 1 つ（体の奥）。判定の時刻に、同じ線の所を扇いっぱいの横一文字が左から右へ走る。通常より細く長く、速く消える
--   （芯と、弦の細い筋 3 本）
-- 弧・裂け目の位置と、溜めの進みは KohakuZan.luau が決める（判定の形の中に収める。KohakuZan.spec.luau）。時刻は bamen.timeline
-- （予備動作と判定の時刻）から、一閃の走る速さと残る長さは型の Enshutsu の Nobi・Nokori から決める（秒は書かない）
-- 部品の数（dogu.buhin）: 通常は当たりのコマに 3（帯の台 2・火花の元 1）、真っ向は 4（裂け目の台）。抜き打ちは出し始めに
-- 刃筋の節の数、抜く直前に 1、抜いたコマに 3

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KohakuZan = require(ReplicatedStorage.Shared.KohakuZan)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Obi = KataKazari.Obi

-- 一閃の帯の姿。外と内の帯の絵・幅（始めの端と終わりの端）・いちばん濃いときの透明度と、尾が終わりの端へ届くまでの
-- 秒（Nokori に対する割合。小さいほど速く消える。1 より大きければ、尾が届く前に全体が薄れて消える）
type Sugata = {
	sotoE: string,
	sotoHaba0: number,
	sotoHaba1: number,
	sotoToumei: number,
	uchiE: string,
	uchiHaba0: number,
	uchiHaba1: number,
	uchiToumei: number,
	oi: number,
}

-- 通常 3 段: かすれた筆の跡の太めの一閃
local TSUJO: Sugata = {
	sotoE = KataKazari.E.KASURE,
	sotoHaba0 = 0.5,
	sotoHaba1 = 2.6,
	sotoToumei = 0.2,
	uchiE = KataKazari.E.KASURE,
	uchiHaba0 = 0.2,
	uchiHaba1 = 1,
	uchiToumei = 0.05,
	oi = 1.3,
}
-- 抜き打ち: 浅葱の太い筆の一閃に、白い芯。扇いっぱいに長く走る（始めの版は弦の細い筋 3 本と細い芯で、普段のカメラでは
-- ほとんど見えなかった。前の Neon の板の列と同じくらいの太さにした。#557）
local IAI: Sugata = {
	sotoE = KataKazari.E.KASURE,
	sotoHaba0 = 0.8,
	sotoHaba1 = 3.4,
	sotoToumei = 0.1,
	uchiE = KataKazari.E.KASURE,
	uchiHaba0 = 0.3,
	uchiHaba1 = 1.3,
	uchiToumei = 0,
	oi = 1,
}
-- 外と内の帯の光の足し込み（夜の場面で白く飛ばさない）と、内の帯の色で白い刃の光（Iro）へ浅葱（Iro2）を混ぜる割合
local SOTO_HIKARI = 0.45
local UCHI_HIKARI = 0.6
local UCHI_MAZE = 0.45
-- 帯の濃さを決める点の数（帯を等分する）、両端の細り（大きいほど端の近くまで濃い）、走る頭のぼかしと追う尾のぼかし
-- （帯の長さに対する割合）
local OBI_TEN = 8
local HASHI_BAI = 1.6
local ATAMA = 0.15
local O = 0.3
-- カメラから見て操作キャラの手前に重なる帯（dogu.temaeOf。#307）は透かす。重なりきった時の透明度と、重なりを見る幅
local TEMAE_TOUMEI = 0.9
local TEMAE_HABA = 2
-- 裂け目（地割れの絵の帯）: 地面からの高さ、根元と先の幅、光の足し込み
local JI_UKI = 0.2
local SAKEME_HABA0 = 1.6
local SAKEME_HABA1 = 0.5
local SAKEME_HIKARI = 0.4
-- 抜き打ちの溜め: 刃筋の細い線の太さと透明度（始めと、抜く直前）。細くても扇の向きと広さが読める濃さにする
-- （おえんの宙の糸と同じくらい。太さ 0.16・透明度 0.2〜0.02）
local SEN_FUTOSA = 0.18
local SEN_TOUMEI = 0.3
local SEN_TOUMEI_OWARI = 0.05
-- 抜く直前の鞘口の閃き（細かい閃光の絵の札）: 大きさ（0 なら出さない）・消えるまでの秒・カメラから見て奥へずらす幅。
-- 刀が見つからない体での鞘口の位置（体の向きを前とした、足もとからの右・高さ・前）
local KUCHI_SENKO = 2.2
local KUCHI_BYO = 0.2
local KUCHI_OKU = 1
local SAYAGUCHI = Vector3.new(-1.1, 2.9, -0.5)

local KAKUSU = NumberSequence.new(1)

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

-- 位置 ichi で、X 軸を向き muki（単位の向き）にした座標（Beam の曲がりは Attachment の X 軸へ伸びる）
local function mukiNoZahyo(ichi: Vector3, muki: Vector3): CFrame
	local yoko = muki:Cross(if math.abs(muki.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis).Unit
	return CFrame.fromMatrix(ichi, muki, yoko)
end

-- 折れ線 narabi（刀の通る順の点。3 個から）をなぞる、曲がった絵の帯を張る（まだ透明。面はカメラへ向く）。両端の点と向きを
-- 合わせ、真ん中の点を通る 1 本の曲線（Beam）にする。haba0・haba1 は始めの端と終わりの端の幅。張れない並びは nil
local function magaruObi(
	dogu: Dogu,
	narabi: { Vector3 },
	haba0: number,
	haba1: number,
	image: string,
	color: Color3,
	hikari: number
): Obi?
	local kazu = #narabi
	if kazu < 3 then
		return nil
	end
	local hajime, owari = narabi[1], narabi[kazu]
	-- 端の向き（端から 3 点で見た傾き）
	local muki0 = narabi[2] * 4 - hajime * 3 - narabi[3]
	local muki1 = owari * 3 - narabi[kazu - 1] * 4 + narabi[kazu - 2]
	if muki0.Magnitude < 0.001 or muki1.Magnitude < 0.001 then
		return nil
	end
	muki0, muki1 = muki0.Unit, muki1.Unit
	local nakaBan = math.floor((kazu + 1) / 2)
	local naka = if kazu % 2 == 1 then narabi[nakaBan] else (narabi[nakaBan] + narabi[nakaBan + 1]) / 2
	-- 曲線の真ん中が naka を通る、端から制御点までの長さ
	local sa = muki0 - muki1
	local magari = if sa:Dot(sa) > 0.0001
		then math.max(8 / 3 * (naka - (hajime + owari) / 2):Dot(sa) / sa:Dot(sa), 0)
		else 0
	local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	dai.CFrame = CFrame.new(hajime)
	local moto = Instance.new("Attachment")
	moto.Parent = dai
	moto.WorldCFrame = mukiNoZahyo(hajime, muki0)
	local saki = Instance.new("Attachment")
	saki.Parent = dai
	saki.WorldCFrame = mukiNoZahyo(owari, muki1)
	local beam = Instance.new("Beam")
	beam.Attachment0 = moto
	beam.Attachment1 = saki
	beam.CurveSize0 = magari
	beam.CurveSize1 = magari
	beam.FaceCamera = true
	beam.Segments = math.clamp(kazu * 2, 8, 24)
	beam.Width0 = haba0
	beam.Width1 = haba1
	beam.Texture = image
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = hikari
	beam.LightInfluence = 0
	beam.Transparency = KAKUSU
	beam.Parent = dai
	return { dai = dai, beam = beam }
end

-- 一閃（外と内の帯）。ten は帯を等分した点の世界の位置（OBI_TEN + 1 個。操作キャラの手前に重なるかを見る）、temae は
-- その点ごとの重なり（毎回書き直す）
type Zan = { soto: Obi, uchi: Obi, ten: { Vector3 }, temae: { number } }

-- 折れ線 narabi の上に、姿 sugata の一閃を作る（まだ透明）
local function zanWoTsukuru(dogu: Dogu, narabi: { Vector3 }, sugata: Sugata, iro: Color3, iro2: Color3): Zan?
	local soto = magaruObi(dogu, narabi, sugata.sotoHaba0, sugata.sotoHaba1, sugata.sotoE, iro2, SOTO_HIKARI)
	if not soto then
		return nil
	end
	local uchi = magaruObi(
		dogu,
		narabi,
		sugata.uchiHaba0,
		sugata.uchiHaba1,
		sugata.uchiE,
		iro:Lerp(iro2, UCHI_MAZE),
		UCHI_HIKARI
	)
	if not uchi then
		soto.dai:Destroy()
		return nil
	end
	local ten: { Vector3 } = {}
	local temae: { number } = {}
	for index = 0, OBI_TEN do
		local ichi = index / OBI_TEN * (#narabi - 1)
		local mae = math.min(math.floor(ichi), #narabi - 2)
		ten[index + 1] = narabi[mae + 1]:Lerp(narabi[mae + 2], ichi - mae)
		temae[index + 1] = 0
	end
	return { soto = soto, uchi = uchi, ten = ten, temae = temae }
end

-- 帯の濃さを書く。始めの端から saki（0〜1）まで頭が走り、ato（0〜1）まで尾が追う。両端は細って消える。toumei は見せる所の
-- 透明度、temae は帯を等分した点ごとの、操作キャラの手前への重なり（0〜1）
local function obiWoHashiraseru(obi: Obi, saki: number, ato: number, toumei: number, temae: { number })
	if toumei >= 0.99 or saki <= 0.001 or ato >= 0.999 then
		obi.beam.Transparency = KAKUSU
		return
	end
	local keys: { NumberSequenceKeypoint } = {}
	for index = 0, OBI_TEN do
		local u = index / OBI_TEN
		local mieru = math.clamp(math.sin(math.pi * u) * HASHI_BAI, 0, 1)
			* math.clamp((saki * (1 + ATAMA) - u) / ATAMA, 0, 1)
			* math.clamp((u - ato * (1 + O) + O) / O, 0, 1)
		local moto = toumei + math.max(TEMAE_TOUMEI - toumei, 0) * (temae[index + 1] or 0)
		keys[index + 1] = NumberSequenceKeypoint.new(u, 1 - (1 - moto) * mieru)
	end
	obi.beam.Transparency = NumberSequence.new(keys)
end

-- 当たりから t 秒の一閃を描く（頭は Nobi の間に端まで走り、尾は Nobi の後から追う。全体は Nokori 秒で薄れる）
local function zanWoKaku(dogu: Dogu, zan: Zan, sugata: Sugata, def: KataEgakuDogu.Def, t: number)
	local kosa = KohakuZan.kosaOf(def, t)
	if kosa <= 0 then
		zan.soto.beam.Transparency = KAKUSU
		zan.uchi.beam.Transparency = KAKUSU
		return
	end
	local saki = KohakuZan.miseruOf(def, t)
	local oi = def.Nokori * sugata.oi
	local ato = if t <= def.Nobi then 0 elseif oi > 0 then math.clamp((t - def.Nobi) / oi, 0, 1) else 1
	for index, ichi in zan.ten do
		zan.temae[index] = dogu.temaeOf(ichi, TEMAE_HABA)
	end
	obiWoHashiraseru(zan.soto, saki, ato, dogu.toumeiOf(sugata.sotoToumei, kosa), zan.temae)
	obiWoHashiraseru(zan.uchi, saki, ato, dogu.toumeiOf(sugata.uchiToumei, kosa), zan.temae)
end

local function zanWoKesu(zan: Zan)
	zan.soto.dai:Destroy()
	zan.uchi.dai:Destroy()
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

-- 刃筋の細い線の部品 parts を、折れ線 narabi（部品の数 + 1 個の点）の上に置く。tatsu は部品の上の向き。miseru（0〜1）までの
-- 部品だけ見せる
local function senWoOku(parts: { Part }, narabi: { Vector3 }, tatsu: Vector3, toumei: number, miseru: number)
	local kazu = #parts
	for index, part in parts do
		local u = (index - 0.5) / kazu
		local a, b = narabi[index], narabi[index + 1]
		if u > miseru or toumei >= 0.99 or not a or not b or (b - a).Magnitude < 0.05 then
			part.Transparency = 1
			continue
		end
		part.Size = Vector3.new(SEN_FUTOSA, SEN_FUTOSA, (b - a).Magnitude + KohakuZan.KASANE)
		part.CFrame = CFrame.lookAt((a + b) / 2, b, tatsu)
		part.Transparency = toumei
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

-- 当たりの一閃（通常 3 段）。刀の通り道を、始めの端から終わりの端へ走って消える。sakeme なら、弧の終わりから
-- 地面の裂け目を前へ走らせ、カメラを揺らす（3 段目）
local function zan(dogu: Dogu, bamen: Bamen, ban: number, sakeme: boolean)
	local def = bamen.def
	local ko = koOf(bamen, ban)
	if not ko then
		return
	end
	local base = kijunOf(bamen.root, bamen.ashimoto)
	local narabi = narabiOf(base, ko.ten, 0)
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local issen = zanWoTsukuru(dogu, narabi, TSUJO, iro, iro2)
	local hit = bamen.kata.Hits[ban] or bamen.kata.Hits[1]
	local ware: Obi? = nil
	if sakeme and hit then
		-- 裂け目は、斬り下ろした先から判定の箱の先の手前まで真っすぐ。高さは地面に合わせる
		local ten = KohakuZan.sakemeOf(hit.Shape, ko)
		local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
		local a, b = ichiOf(base, ten[1], 0), ichiOf(base, ten[#ten], 0)
		ware = KataKazari.jimenObi(
			dogu,
			Vector3.new(a.X, jimenOf(a.X, a.Z), a.Z),
			Vector3.new(b.X, jimenOf(b.X, b.Z), b.Z),
			SAKEME_HABA0,
			SAKEME_HABA1,
			JI_UKI,
			KataKazari.E.HIBI,
			iro2,
			SAKEME_HIKARI
		)
	end
	if issen or ware then
		dogu.tasu({
			hajime = os.clock(),
			nagasa = KataEnshutsu.nagasaOf(def),
			koshin = function(t: number)
				if issen then
					zanWoKaku(dogu, issen, TSUJO, def, t)
				end
				if ware then
					-- 裂け目は根元から先へ走り、一閃と一緒に薄れる
					KataKazari.obiWoMiseru(
						ware,
						KohakuZan.sakemeSusumiOf(def, t),
						dogu.toumeiOf(0, KohakuZan.kosaOf(def, t))
					)
				end
			end,
			kesu = function()
				if issen then
					zanWoKesu(issen)
				end
				if ware then
					ware.dai:Destroy()
				end
			end,
		})
	end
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

-- チャージ（KohakuIai。抜き打ち）。溜めの刃筋の細い線と鞘口の小さな閃き、判定の時刻の横一文字。溜めの線は、型を出し始めて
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
		local sen = tsukuru(dogu, #ko.ten - 1, iro2)
		-- 抜いた時の一閃（抜いた所に残す。後隙の間に体が動いても付いていかない）
		local issen: Zan? = nil
		-- 鞘口の閃きを出したか、抜いた後の刃筋を隠したか、一閃を作ったか、一閃が消えたか
		local hirameita, kakushita, tsukutta, owatta = false, false, false, false
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			if t < nukuAt then
				-- 溜め: 刃筋の細い線が左の端から右へ伸びる。抜く直前に、鞘口で小さく閃く
				local tame = KohakuZan.tameOf(nukuAt, t)
				local base = kijunOf(root, ashimoto)
				if tame.hirameki > 0 and not hirameita then
					hirameita = true
					if KUCHI_SENKO > 0 then
						KataKazari.senko(
							dogu,
							sayaguchiOf(model, base),
							iro2,
							KUCHI_SENKO,
							KUCHI_BYO,
							KUCHI_OKU,
							KataKazari.E.SHOGEKI_HOSO
						)
					end
				end
				senWoOku(
					sen,
					narabiOf(base, ko.ten, 0),
					tatsuOf(base, ko),
					SEN_TOUMEI + (SEN_TOUMEI_OWARI - SEN_TOUMEI) * tame.hirameki,
					tame.sen
				)
				return
			end
			if not kakushita then
				kakushita = true
				kakusu(sen)
			end
			if owatta then
				return
			end
			local u = t - nukuAt
			if u > nagasa then
				owatta = true
				local nokori = issen
				if nokori then
					zanWoKesu(nokori)
				end
				return
			end
			-- 抜き打ち: 扇いっぱいの横一文字が、左の端から右の端へ走って消える
			if not tsukutta then
				tsukutta = true
				issen = zanWoTsukuru(dogu, narabiOf(kijunOf(root, ashimoto), ko.ten, 0), IAI, iro, iro2)
			end
			local ima = issen
			if ima then
				zanWoKaku(dogu, ima, IAI, def, u)
			end
		end
		table.insert(bamen.jotai.kesu, function()
			dogu.kesuAll(sen)
			local nokori = issen
			if nokori then
				zanWoKesu(nokori)
			end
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
