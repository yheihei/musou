--!strict
-- 瀬織（KariSeori。武器は木槌）の通常 3 段・祓え打ち・呪いの釘・乱舞の見た目の描き手（#471）。種類（型の Enshutsu の Kind）→
-- 描き手の表を返す（形と道具は KataEgakuDogu.luau。呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・
-- ダメージ・予兆の印・骨の動き・呪いの紫（WanaService）には触らない。位置の計算は ReplicatedStorage.Shared の SeoriEnshutsu。
--
-- 見分けは「呪符と、濃い紫の墨」（#649。前は光る地割れと土煙で、重なって白い柱に見え、本人と操作キャラを隠した）。木槌の振りは
-- 武器の軌跡（UgokiController の Trail）が見せる。
-- - SeoriUchi（木槌打ち）: 当たりで、打った所から墨の飛沫が跳ね、札が左右へ弾けて箱の内の地面に突き立つ
-- - SeoriNagi（横薙ぎ）: 当たりで、濃い紫の太い筆の弧が、扇の縁の内側を左から右へ走る
-- - SeoriKuiuchi（杭打ち）: 木槌打ちと同じ組み立てで大きく。札は斜め前と斜め後ろへ飛び、円の内に突き立つ
-- - SeoriHarae（祓え打ち。チャージ）: 溜めの間に札が集まって頭上に扇を開き、振り下ろしに合わせて、手前から箱の先まで
--   左右の縁へ順に突き立つ。打った所に墨の飛沫、足もとから箱の先へ太い墨の一筆
-- 3 つの打つ型は 1 つの組み立て（fudaNoWaza）で、大きさと速さは下の表 UCHI・KUIUCHI・HARAE、枚数・色・秒は Config の Enshutsu
-- （Kazu が札の枚数、Iro が上の墨、Iro2 が下に敷く濃い墨、Nobi が最後の札が突き立つまで、Nokori が消えるまで）
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local SeoriEnshutsu = require(ReplicatedStorage.Shared.SeoriEnshutsu)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen
type Ten = SeoriEnshutsu.Ten

-- 呪符の絵（色つきなので白のまま出す）と、コマごとの絵の中での傾き（時計回りの度。戻してから置く）
local OFUDA: ArashiDogu.E = { image = KataKazari.E.OFUDA, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 }
local OFUDA_NAOSU = { 3.7, 12.5, 3.7, 12.5 }
-- 絵の札の大きさ（札の枠に対する割合）: 長さの半分から地面に刺さる分を引いた高さと、幅の半分（傾きの分を含む）
local OFUDA_TATSU = 0.35
local OFUDA_HABA = 0.21

-- 打つ型の組み立て。fuda は札の枠の大きさ（スタッド。絵の札の長さはこの 0.82 倍）、tobu は 1 枚が飛ぶ秒（Nobi の倍率）、hane は
-- 山なりの高さ、shibuki は墨の飛沫の大きさ（箱の幅・輪の半径の倍率）と消えるまで（Nobi + Nokori の割合）、suji は足もとから箱の
-- 先への墨の一筆の幅（箱の幅の割合。0 なら出さない）、usureru は札が薄れ始める所（Nobi + Nokori の割合）、kasa は溜めの間に
-- 頭上で扇を開くか
type Waza = {
	fuda: number,
	tobu: number,
	hane: number,
	shibuki: { number },
	suji: number,
	usureru: number,
	kasa: boolean,
}
local UCHI: Waza = { fuda = 3.2, tobu = 1, hane = 2.2, shibuki = { 1.05, 0.9 }, suji = 0, usureru = 0.5, kasa = false }
local KUIUCHI: Waza =
	{ fuda = 3.8, tobu = 1, hane = 3.4, shibuki = { 1.2, 0.7 }, suji = 0, usureru = 0.55, kasa = false }
local HARAE: Waza = { fuda = 3.9, tobu = 1.3, hane = 2, shibuki = { 1, 0.55 }, suji = 0.5, usureru = 0.55, kasa = true }

-- 頭上の扇: 真ん中の高さ、横と縦の半径、体の後ろへずらす幅（体を隠さない）、いちばん外と真ん中の札の角度（真上から。度）
local KASA_TAKASA = 3.9
local KASA_HANKEI = { 3.4, 3.2 }
local KASA_USHIRO = 1.2
local KASA_KAKUDO = { 80, 11 }
-- 札が集まり始める所（予備動作の割合。いちばん外の札から真ん中の札まで）、集まる秒、集まる前に外へ離れる割合、現れる秒
local KASA_HAJIME = { 0.35, 0.62 }
local KASA_ATSUMARU = 0.28
local KASA_SOTO = 0.8
local KASA_ARAWARERU = 0.12
-- 開いた扇の札の浮き沈み（幅と、1 秒に進む角度）
local KASA_YURE = { 0.12, 5 }
-- 飛び立つ札が、扇の向きから飛ぶ向きへ回り終える所（飛ぶ間の割合）
local TOBU_MAWARU = 0.35
-- 打った所から弾ける札の、飛び出す高さ
local TOBU_TAKASA = 1.2
-- 突き立った札の傾き（度。順に使う）と、刺さった時の揺れ（度・収まる速さ・1 秒に進む角度）
local SASARU_KATAMUKI = { 6, -9, 8, -5, -11, 7, -6, 10 }
local SASARU_YURE = { 10, 14, 60 }
-- 操作キャラの手前に重なる札を透かす幅（札の枠の割合）と、いちばん透かした時の透明度。カメラに近い札を消し始める所
-- （札の枠にこの距離を足した所から、FUDA_CHIKAI[2] スタッドで消える）
local FUDA_TEMAE = { 0.23, 0.75 }
local FUDA_CHIKAI = { 1, 3 }
-- 予備動作の間、札を見えない濃さで、出す時と同じ大きさで出しておく（BillboardGui の絵は、初めて出してから約 0.4 秒写らない）
local ATATAME = 0.98
-- 当たりの前にやめた（倒れた・のけぞった）時に、出ている札が消える秒
local YAMERU = 0.2

-- 墨: 上の筆と下に敷く濃い筆の透明度、描く順（ZOffset）、下に敷く筆の幅の倍率（飛沫・地面の一筆・横薙ぎの弧）
local SUMI_TOUMEI = 0.06
local SUMI_KAGE_TOUMEI = 0.12
local SHITA_OKU = 0.2
local UE_OKU = 0.3
local SHIBUKI_KAGE = 1.12
local SUJI_KAGE = 1.2
local NAGI_KAGE = 1.3
-- 飛沫: 絵の下の端を地面へ埋める割合（絵の根もとが地面の少し上に来る）、広がりきる所と薄れ始める所（消えるまでの割合）、
-- 体の後ろへ離す幅（カメラから見て。顔を隠さない）
local SHIBUKI_SHIZUMU = 0.22
local SHIBUKI_HIROGARU = 0.33
local SHIBUKI_USURERU = 0.45
local SHIBUKI_USHIRO = 1
-- 将がカメラと操作キャラの間にいる時に、飛沫を透かす幅（飛沫の大きさの割合。透明度は下の TEMAE_TOUMEI）
local SHIBUKI_TEMAE = 0.3
-- 地面の一筆: 地面からの高さ（下・上）、足もとと箱の先から内へ空ける幅
local SUJI_UKI = { 0.16, 0.22 }
local SUJI_FUCHI = 0.4
-- 横薙ぎの弧: 始めと終わりの幅、終わりの側が上がる傾き（度）
local NAGI_HABA = { 2, 3.8 }
local NAGI_KATAMUKI = 10
-- 衝撃の輪の太さといちばん濃いときの透明度
local WA_FUTOSA = 0.5
local WA_TOUMEI = 0.2
-- 土煙の粒の大きさと速さ、火花の粒の数・大きさ・速さ
local KEMURI_OKISA = 1.8
local KEMURI_HAYASA = 6
local HIBANA_KAZU = 6
local HIBANA_OKISA = 0.45
local HIBANA_HAYASA = 8
-- 釘の太さと長さ、いちばん濃いときの透明度
local KUGI_FUTOSA = 0.16
local KUGI_NAGASA = 1.4
local KUGI_TOUMEI = 0.05
-- カメラから見て操作キャラの手前に重なる部品（dogu.temaeOf。#307）は透かす。重なりきった時の透明度と、重なりを見る幅
local TEMAE_TOUMEI = 0.9
local TEMAE_HABA = 2
-- 乱舞の大釘が操作キャラの手前に重なった時の透明度
local KUGI_TEMAE = 0.88

-- 足もとを原点に、体の向き（水平）を前にした座標
local function kijunOf(root: BasePart, ashimoto: number): CFrame
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local muki = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local here = root.Position
	local ashi = Vector3.new(here.X, ashimoto, here.Z)
	return CFrame.lookAt(ashi, ashi + muki)
end

local function ichiOf(base: CFrame, ten: Ten): Vector3
	return base * Vector3.new(ten.migi, ten.takasa, -ten.mae)
end

-- 度 kakudo を -180〜180 に直す
local function kakudoWoNaosu(kakudo: number): number
	return (kakudo + 180) % 360 - 180
end

-- 同じ形の筆を、下の濃い筆・上の筆の順に 2 枚作る
local function sumiWoTsukuru(
	dogu: Dogu,
	def: KataEgakuDogu.Def,
	tsukuru: (color: Color3) -> KataKazari.Obi
): { KataKazari.Obi }
	local sumi = { tsukuru(dogu.iroOf(def.Iro2)), tsukuru(dogu.iroOf(def.Iro)) }
	sumi[1].beam.ZOffset, sumi[2].beam.ZOffset = SHITA_OKU, UE_OKU
	return sumi
end

-- 帯 one を、世界の点 a から b へ地面に寝かせる（幅が横へ広がるように、横の向きを Attachment の Y 軸にする）
local function nekaseru(one: KataKazari.Obi, a: Vector3, b: Vector3, haba: number)
	local moto, saki = one.beam.Attachment0, one.beam.Attachment1
	local muki = b - a
	if not moto or not saki or muki.Magnitude < 0.05 then
		return
	end
	local yoko = muki:Cross(Vector3.yAxis).Unit
	one.dai.CFrame = CFrame.new(a)
	moto.WorldCFrame = CFrame.fromMatrix(a, muki.Unit, yoko)
	saki.WorldCFrame = CFrame.fromMatrix(b, muki.Unit, yoko)
	one.beam.Width0, one.beam.Width1 = haba, haba
	-- 節に分ける（1 だと透明度は両端の値だけになり、走る先が出ない）
	one.beam.Segments = 8
end

-- 札 1 枚。deru と tsuku は飛び立つ秒と突き立つ秒（当たりを 0 とする）、ten は届く所（足もとの座標）、ochi はその地面の世界の
-- 位置。kakudo と hajime は頭上の扇での角度（度。右が正）と、集まり始める秒
type Ofuda = {
	fuda: ArashiDogu.Fuda,
	naosu: number,
	katamuki: number,
	deru: number,
	tsuku: number,
	ten: Ten,
	ochi: Vector3,
	kakudo: number,
	hajime: number,
}

-- 打つ型（木槌打ち・杭打ち・祓え打ち）の描き手。札も墨も型の始めに作り、姿は当たりを 0 とした秒だけで決める。当たりの後は
-- dogu.tasu に渡すので、続きの段へ進んでも、倒れても、最後まで薄れて消える
local function fudaNoWaza(waza: Waza): KataEgakuDogu.Egakite
	local function hajime(dogu: Dogu, bamen: Bamen)
		local def = bamen.def
		local uchi = SeoriEnshutsu.uchiOf(bamen.kata)
		if not uchi then
			return
		end
		local hits = ActionState.hits(bamen.timeline)
		local at = if hits[1] then hits[1].at else bamen.timeline.Startup
		local nagasa = KataEnshutsu.nagasaOf(def)
		local okisa = waza.fuda
		local jimen = ArashiDogu.jimenOf(bamen.ashimoto)
		local base = kijunOf(bamen.root, bamen.ashimoto)
		local dai = dogu.buhin(Vector3.new(0.2, 0.2, 0.2), dogu.iroOf(def.Iro), 1)

		local tenList = SeoriEnshutsu.ochiOf(bamen.kata, def.Kazu, okisa * OFUDA_HABA)
		local list: { Ofuda } = {}
		for index, ten in tenList do
			-- 近い札から遠い札へ 0〜1。扇では、外の札から真ん中の札へ
			local wari = if #tenList > 1 then (index - 1) / (#tenList - 1) else 1
			local soto = KASA_KAKUDO[1] + (KASA_KAKUDO[2] - KASA_KAKUDO[1]) * wari
			local tsuku = if waza.kasa then def.Nobi * wari else def.Nobi
			local koma = (index - 1) % #OFUDA_NAOSU + 1
			list[index] = {
				fuda = ArashiDogu.fuda(dai, OFUDA, koma, Color3.new(1, 1, 1)),
				naosu = OFUDA_NAOSU[koma],
				katamuki = SASARU_KATAMUKI[(index - 1) % #SASARU_KATAMUKI + 1],
				deru = tsuku - def.Nobi * waza.tobu,
				tsuku = tsuku,
				ten = ten,
				ochi = ichiOf(base, ten),
				kakudo = if ten.migi < 0 then -soto else soto,
				hajime = at * (KASA_HAJIME[1] + (KASA_HAJIME[2] - KASA_HAJIME[1]) * wari - 1),
			}
		end
		local shibuki = sumiWoTsukuru(dogu, def, function(color: Color3): KataKazari.Obi
			-- 横へ張っておき、下の shibukiNoSugata が毎フレーム立てる（真上へ張ると台の向きが定まらない）
			return KataKazari.obi(dogu, Vector3.zero, Vector3.zAxis, 1, 1, KataKazari.E.SHIBUKI, color, 0)
		end)
		local suji = if waza.suji > 0
			then sumiWoTsukuru(dogu, def, function(color: Color3): KataKazari.Obi
				local E = KataKazari.E
				return KataKazari.jimenObi(dogu, Vector3.zero, Vector3.zAxis, 1, 1, 0, E.HITO_OMOI, color, 0)
			end)
			else {}

		-- 打った所の地面。札の届く所と一緒に、足もとの座標が動いた時だけ読み直す
		local uchiJimen = ichiOf(base, uchi.ten)
		local yonda: CFrame? = nil
		local function jimenWoYomu()
			if
				yonda
				and (yonda.Position - base.Position).Magnitude < 0.2
				and yonda.LookVector:Dot(base.LookVector) > 0.999
			then
				return
			end
			yonda = base
			local function noseru(ten: Ten, moto: number?): Vector3
				local ichi = ichiOf(base, ten)
				return Vector3.new(ichi.X, jimen(ichi.X, ichi.Z, moto), ichi.Z)
			end
			uchiJimen = noseru(uchi.ten)
			-- 前へ長い箱は、手前の札の高さから坂をたどる
			local moto: number? = nil
			for _, one in list do
				one.ochi = noseru(one.ten, moto)
				moto = if waza.kasa then one.ochi.Y else nil
			end
			local shita = Vector3.new(0, SUJI_UKI[1], 0)
			for index, one in suji do
				local a = noseru({ mae = SUJI_FUCHI, migi = 0, takasa = 0 })
				local b = noseru({ mae = bamen.hankei - SUJI_FUCHI, migi = 0, takasa = 0 }, moto)
				local uki = shita + Vector3.new(0, SUJI_UKI[index] - SUJI_UKI[1], 0)
				nekaseru(one, a + uki, b + uki, uchi.haba * waza.suji * (if index == 1 then SUJI_KAGE else 1))
			end
		end

		-- 型をやめた時に、出ている物を一緒に薄める割合
		local usui = 0
		local function miseru(one: Ofuda, ichi: Vector3, kakudo: number, toumei: number)
			local camera = workspace.CurrentCamera
			local kyori = if camera then (camera.CFrame.Position - ichi).Magnitude else 100
			local chikai = 1 - math.clamp((kyori - okisa - FUDA_CHIKAI[1]) / FUDA_CHIKAI[2], 0, 1)
			local temae = FUDA_TEMAE[2] * dogu.temaeOf(ichi, okisa * FUDA_TEMAE[1])
			local usumeru = 1 - (1 - math.max(toumei, chikai, temae)) * (1 - usui)
			ArashiDogu.fudaWoOku(dogu, one.fuda, ichi, okisa, usumeru, kakudoWoNaosu(kakudo - one.naosu), true)
		end

		-- 飛び立つ前の札の位置と画面での傾き。頭上の扇の札は、外から集まって開く
		local function motoOf(one: Ofuda, index: number, t: number): (Vector3, number)
			if not waza.kasa then
				return base * Vector3.new(uchi.ten.migi, TOBU_TAKASA, -uchi.ten.mae), 0
			end
			local soto = 1 + KASA_SOTO * (1 - math.clamp((t - one.hajime) / KASA_ATSUMARU, 0, 1)) ^ 2
			local x, y = math.sin(math.rad(one.kakudo)), math.cos(math.rad(one.kakudo))
			local yure = KASA_YURE[1] * math.sin(t * KASA_YURE[2] + index)
			local takasa = KASA_TAKASA + y * KASA_HANKEI[2] * soto + yure
			return base * Vector3.new(x * KASA_HANKEI[1] * soto, takasa, KASA_USHIRO),
				ArashiDogu.gamenKakudoOf(base:VectorToWorldSpace(Vector3.new(x, y, 0)))
		end

		-- 飛ぶ間（u は 0〜1）の札の位置。扇の札は落ちながら速まり、弾けた札は飛び出してから緩む
		local function tobuOf(one: Ofuda, moto: Vector3, u: number): Vector3
			local saki = one.ochi + Vector3.new(0, okisa * OFUDA_TATSU, 0)
			local susumi = if waza.kasa then u ^ 1.25 else 1 - (1 - u) ^ 1.5
			local hane = waza.hane * math.sin(math.pi * u) * (if waza.kasa then 1 - 0.4 * u else 1)
			return moto:Lerp(saki, susumi) + Vector3.new(0, hane, 0)
		end

		local function fudaNoSugata(one: Ofuda, index: number, t: number)
			if t >= one.tsuku then
				local s = t - one.tsuku
				local yure = SASARU_YURE[1] * math.exp(-s * SASARU_YURE[2]) * math.cos(s * SASARU_YURE[3])
				local ato = math.clamp((t / nagasa - waza.usureru) / (1 - waza.usureru), 0, 1)
				miseru(one, tobuOf(one, one.ochi, 1), one.katamuki + yure, ato ^ 1.3)
				return
			end
			local moto, kakudo = motoOf(one, index, t)
			if t < one.deru then
				local arawareta = if waza.kasa then math.clamp((t - one.hajime) / KASA_ARAWARERU, 0, 1) else 0
				miseru(one, moto, kakudo, math.min(1 - arawareta, ATATAME))
				return
			end
			local u = (t - one.deru) / (one.tsuku - one.deru)
			local mae = math.min(u, 0.95)
			local muki = tobuOf(one, moto, mae + 0.05) - tobuOf(one, moto, mae)
			-- 札の下の端を、飛ぶ向きへ向ける（そのまま地面へ刺さる）
			local tobu = kakudoWoNaosu(ArashiDogu.gamenKakudoOf(muki) - 180)
			local mawaru = if waza.kasa then math.clamp(u / TOBU_MAWARU, 0, 1) else 1
			miseru(one, tobuOf(one, moto, u), kakudo + (tobu - kakudo) * mawaru, 0)
		end

		-- 打った所に立つ墨の飛沫。いつもカメラへ向き、体の後ろから左右と上へ出る
		local function shibukiNoSugata(t: number)
			local a = math.clamp(t / (nagasa * waza.shibuki[2]), 0, 1)
			local hirogari = 0.5 + 0.5 * (1 - (1 - math.min(a / SHIBUKI_HIROGARU, 1)) ^ 3)
			local ato = math.clamp((a - SHIBUKI_USURERU) / (1 - SHIBUKI_USURERU), 0, 1) ^ 1.2
			local ne = uchiJimen
			local camera = workspace.CurrentCamera
			if camera then
				local look = camera.CFrame.LookVector
				local oku = Vector3.new(look.X, 0, look.Z)
				if oku.Magnitude > 0.01 then
					ne += oku.Unit * math.max((base.Position - ne):Dot(oku.Unit) + SHIBUKI_USHIRO, 0)
				end
			end
			local moto = uchi.haba * waza.shibuki[1] * hirogari
			local temae = dogu.temaeOf(ne, moto * SHIBUKI_TEMAE)
			for index, one in shibuki do
				local haba = moto * (if index == 1 then SHIBUKI_KAGE else 1)
				local ue, shita = one.beam.Attachment0, one.beam.Attachment1
				if ue and shita then
					local soko = ne - Vector3.new(0, moto * SHIBUKI_SHIZUMU + (haba - moto) * 0.35, 0)
					ue.WorldPosition, shita.WorldPosition = soko + Vector3.new(0, haba, 0), soko
				end
				one.beam.Width0, one.beam.Width1 = haba, haba
				local koi = if index == 1 then SUMI_KAGE_TOUMEI else SUMI_TOUMEI
				koi += (TEMAE_TOUMEI - koi) * temae
				one.beam.Transparency = NumberSequence.new(koi + (1 - koi) * ato)
			end
		end

		-- 最後に描いた秒（当たりを 0 とする）
		local ima = -at
		local function sugata(t: number)
			ima = t
			if t >= (if list[1] then list[1].deru else 0) then
				jimenWoYomu()
			end
			for index, one in list do
				fudaNoSugata(one, index, t)
			end
			if t < 0 then
				return
			end
			shibukiNoSugata(t)
			local ato = math.clamp((t / nagasa - waza.usureru) / (1 - waza.usureru), 0, 1)
			for index, one in suji do
				local koi = if index == 1 then SUMI_KAGE_TOUMEI else SUMI_TOUMEI
				KataKazari.hitoWoMiseru(one, 0, 1, math.clamp(t / def.Nobi, 0, 1), 0, { koi + (1 - koi) * ato })
			end
		end
		local function katazuke()
			dai:Destroy()
			for _, one in shibuki do
				one.dai:Destroy()
			end
			for _, one in suji do
				one.dai:Destroy()
			end
		end

		local watashita = false
		bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
			if watashita then
				return
			end
			base = kijunOf(root, ashimoto)
			if t < at then
				sugata(t - at)
				return
			end
			watashita = true
			dogu.tasu({ hajime = os.clock() - (t - at), nagasa = nagasa, koshin = sugata, kesu = katazuke })
		end
		-- 当たりの前に型が終わったら（倒れた・のけぞった）、出ている札を薄めて消す
		table.insert(bamen.jotai.kesu, function()
			if watashita then
				return
			end
			dogu.tasu({
				hajime = os.clock(),
				nagasa = YAMERU,
				koshin = function(t: number)
					usui = math.clamp(t / YAMERU, 0, 1)
					sugata(ima)
				end,
				kesu = katazuke,
			})
		end)
	end
	return {
		hajime = hajime,
		atari = function(dogu: Dogu, bamen: Bamen)
			local uchi = SeoriEnshutsu.uchiOf(bamen.kata)
			if uchi then
				dogu.shime(bamen.def, ichiOf(kijunOf(bamen.root, bamen.ashimoto), uchi.ten), bamen.hankei)
			end
		end,
	}
end

-- 横薙ぎ: 濃い紫の太い筆の弧が、扇の縁の内側を左から右へ走り、始めの側から抜ける
local function nagi(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local katachi = SeoriEnshutsu.nagiOf(bamen.kata)
	if not katachi then
		return
	end
	-- 弧は右の端から始まるので、上下を返して左の端から走らせる（左右が入れ替わる）
	local base = kijunOf(bamen.root, bamen.ashimoto)
		* CFrame.new(0, katachi.takasa, 0)
		* CFrame.Angles(0, 0, math.pi + math.rad(NAGI_KATAMUKI))
	local sumi = sumiWoTsukuru(dogu, def, function(color: Color3): KataKazari.Obi
		local a, b = NAGI_HABA[1], NAGI_HABA[2]
		return KataKazari.koObi(dogu, base, katachi.hankei, 0, katachi.hiraki, a, b, KataKazari.E.HITO_OMOI, color, 0)
	end)
	sumi[1].beam.Width0 *= NAGI_KAGE
	sumi[1].beam.Width1 *= NAGI_KAGE
	-- 操作キャラの手前に重なる所だけ透かす（始めから終わりへ 9 点）
	local toumei: { { number } } = { {}, {} }
	for index = 0, 8 do
		local muki = CFrame.Angles(0, katachi.hiraki * (index / 8 - 0.5), 0)
		local temae = dogu.temaeOf((base * muki * CFrame.new(0, 0, -katachi.hankei)).Position, TEMAE_HABA)
		for dan, koi in { SUMI_KAGE_TOUMEI, SUMI_TOUMEI } do
			toumei[dan][index + 1] = koi + (TEMAE_TOUMEI - koi) * temae
		end
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local saki = math.clamp(t / def.Nobi, 0, 1)
			local ato = math.clamp((t - def.Nobi) / def.Nokori, 0, 1)
			for dan, one in sumi do
				KataKazari.hitoWoMiseru(one, 0, 1, saki, ato, toumei[dan])
			end
		end,
		kesu = function()
			for _, one in sumi do
				one.dai:Destroy()
			end
		end,
	})
end

-- 呪いの釘の予備動作: 胸の前で釘を打つ火花を 3 度
local function kugiWoUtsu(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local jikoku = SeoriEnshutsu.kugiUchiOf(bamen.timeline.Startup)
	local utta = 0
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local tsugi = jikoku[utta + 1]
		if not tsugi or t < tsugi then
			return
		end
		utta += 1
		local ichi = ichiOf(kijunOf(root, ashimoto), SeoriEnshutsu.MUNE)
		dogu.chirasu(ichi, dogu.KIRAMEKI, dogu.iroOf(def.Iro), HIBANA_KAZU, HIBANA_OKISA, HIBANA_HAYASA)
	end
end

-- 釘を a から b へ Nobi 秒で飛ばし（先を向けて）、着いたら刺さったまま Nokori 秒で消す
local function kugiWoTobasu(dogu: Dogu, def: KataEgakuDogu.Def, michi: { { a: Vector3, b: Vector3 } }, color: Color3)
	local list: { { kugi: Part, a: Vector3, b: Vector3, ue: Vector3 } } = {}
	for _, item in michi do
		local kugi = dogu.buhin(Vector3.new(KUGI_FUTOSA, KUGI_FUTOSA, KUGI_NAGASA), color, 1)
		-- 真下へ落ちる釘（乱舞）は、上の向きを横にして向きを決める（真上・真下を向く lookAt は向きが定まらない）
		local muki = item.b - item.a
		local ue = if muki.Magnitude > 0.01 and math.abs(muki.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		table.insert(list, { kugi = kugi, a = item.a, b = item.b, ue = ue })
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			local a = math.clamp(t / def.Nobi, 0, 1)
			for _, item in list do
				local ichi = item.a:Lerp(item.b, a)
				local muki = item.b - item.a
				item.kugi.CFrame = if muki.Magnitude > 0.01
					then CFrame.lookAt(ichi, ichi + muki, item.ue)
					else CFrame.new(ichi)
				item.kugi.Transparency = dogu.toumeiOf(KUGI_TOUMEI, kosa or 0)
					+ math.max(TEMAE_TOUMEI - KUGI_TOUMEI, 0) * dogu.temaeOf(ichi, TEMAE_HABA)
			end
		end,
		kesu = function()
			for _, item in list do
				item.kugi:Destroy()
			end
		end,
	})
end

-- 呪いの釘の当たり: 釘が胸の前から輪の内へ飛ぶ
local function kugi(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local kijun = kijunOf(bamen.root, bamen.ashimoto)
	local moto = ichiOf(kijun, SeoriEnshutsu.MUNE)
	local michi: { { a: Vector3, b: Vector3 } } = {}
	for _, ten in SeoriEnshutsu.kugiTobuOf(bamen.kata, def.Kazu) do
		table.insert(michi, { a = moto, b = ichiOf(kijun, ten) })
	end
	kugiWoTobasu(dogu, def, michi, dogu.iroOf(def.Iro))
end

-- メッシュの釘が届いていない時の代わりの釘（鉄の棒）
local function kariKugi(dogu: Dogu): BasePart
	local part = dogu.buhin(Vector3.one, Color3.fromRGB(70, 62, 60), 1)
	part.Material = Enum.Material.Metal
	return part
end

-- 乱舞の始め: 大釘を予備動作の間に作っておき、溜めの終わりから頭上に並べ、当たりに合わせて打ち込む
local function ranbuHajime(dogu: Dogu, bamen: Bamen)
	local jikoku: { number } = {}
	for index, hit in ActionState.hits(bamen.timeline) do
		jikoku[index] = hit.at
	end
	local yotei = SeoriEnshutsu.ranbuOf(bamen.kata, jikoku)
	local moto = Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z)
	local jimenOf = ArashiDogu.jimenOf(bamen.ashimoto)
	local list: { { def: SeoriEnshutsu.Uchikugi, part: BasePart, ten: Vector3, muki: CFrame, utta: number, toumei: number } } =
		{}
	-- 土煙と火花の元。打ち込んだ釘の所へ順に動かして出す
	local moKemuri: { { dai: Part, kemuri: ParticleEmitter, hibana: ParticleEmitter } } = {}
	local shigoto: { () -> () } = {}
	for _ = 1, SeoriEnshutsu.RANBU_KEMURI do
		table.insert(shigoto, function()
			local dai = dogu.buhin(Vector3.new(0.4, 0.4, 0.4), Color3.new(1, 1, 1), 1)
			table.insert(moKemuri, {
				dai = dai,
				kemuri = ArashiDogu.tsubu(dai, {
					Texture = dogu.KEMURI,
					Color = ColorSequence.new(Color3.fromRGB(196, 176, 150)),
					Size = NumberSequence.new(2, 5),
					Transparency = NumberSequence.new(0.25, 1),
					Lifetime = NumberRange.new(0.3, 0.55),
					Speed = NumberRange.new(5, 11),
					SpreadAngle = Vector2.new(80, 80),
					Rotation = NumberRange.new(0, 360),
					EmissionDirection = Enum.NormalId.Top,
				}),
				hibana = ArashiDogu.tsubu(dai, {
					Texture = dogu.KIRAMEKI,
					Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 120, 40)),
					LightEmission = 1,
					Size = NumberSequence.new(0.9, 0),
					Lifetime = NumberRange.new(0.2, 0.4),
					Speed = NumberRange.new(14, 26),
					SpreadAngle = Vector2.new(70, 70),
					Acceleration = Vector3.new(0, -50, 0),
					EmissionDirection = Enum.NormalId.Top,
				}),
			})
		end)
	end
	for _, def in yotei do
		table.insert(shigoto, function()
			local x, z = moto.X + def.x, moto.Z + def.z
			local part = dogu.utsusu(KataMesh.KUGI) or kariKugi(dogu)
			-- メッシュは Y の長さを釘の長さに合わせる（縦横の比は変えない）。代わりの棒は細長くする
			part.Size = if part:IsA("MeshPart")
				then part.Size * (def.nagasa / part.Size.Y)
				else Vector3.new(def.nagasa * 0.13, def.nagasa, def.nagasa * 0.13)
			table.insert(list, {
				def = def,
				part = part,
				ten = Vector3.new(x, jimenOf(x, z), z),
				muki = CFrame.Angles(def.katamukiX, 0, def.katamukiZ) * CFrame.Angles(0, def.mawari, 0),
				utta = 0,
				toumei = 1,
			})
		end)
	end
	-- 頭上に並べ始める時刻までに作り終える
	local kumu = ArashiDogu.kumu(shigoto, math.max(jikoku[1] - SeoriEnshutsu.RANBU_NARABU, 0.1))
	local ban = 0
	-- 土煙と火花を出す。tsuyosa は粒の数の倍率
	local function tatsu(ichi: Vector3, tsuyosa: number)
		if #moKemuri == 0 then
			return
		end
		ban = ban % #moKemuri + 1
		local item = moKemuri[ban]
		local herasu = ArashiDogu.herasu(dogu, ichi, 3)
		item.dai.CFrame = CFrame.new(ichi + Vector3.new(0, 0.3, 0))
		item.kemuri:Emit(math.ceil(6 * tsuyosa * herasu))
		item.hibana:Emit(math.ceil(5 * tsuyosa))
	end
	bamen.jotai.koshin = function(t: number, root: BasePart)
		kumu(t)
		-- 将の立ち位置が溜めの間にずれたら、判定の円と一緒に並びもずらす（打ち込み始めたら動かさない）
		if t < jikoku[1] - SeoriEnshutsu.RANBU_NARABU then
			local zure = Vector3.new(root.Position.X - moto.X, 0, root.Position.Z - moto.Z)
			if zure.Magnitude > 0.2 then
				moto += zure
				for _, item in list do
					item.ten += zure
				end
			end
		end
		-- 1 フレームに土煙を出すのは台の数まで
		local nokori = #moKemuri
		for _, item in list do
			local jotai = SeoriEnshutsu.uchikugiOf(item.def, jikoku, t)
			if not jotai then
				if item.toumei < 1 then
					item.toumei = 1
					item.part.Transparency = 1
				end
				continue
			end
			local def = item.def
			-- 刺さって止まっている釘は動かさない
			if jotai.ugoku or item.toumei >= 1 then
				item.part.CFrame = CFrame.new(item.ten) * item.muki * CFrame.new(0, def.nagasa / 2 + jotai.saki, 0)
			end
			local temae = dogu.temaeOf(item.ten, def.nagasa * 0.17 + 1.2)
			local toumei = math.max(jotai.toumei, temae * KUGI_TEMAE)
			if math.abs(toumei - item.toumei) > 0.04 or toumei == 0 and item.toumei ~= 0 then
				item.toumei = toumei
				item.part.Transparency = toumei
			end
			if jotai.utta > item.utta then
				-- 打ち込んだ瞬間。2 度目からの叩き込みは、頭に火花だけ
				local hajimete = item.utta == 0
				item.utta = jotai.utta
				if nokori > 0 and t - jotai.uttaAt < 0.2 and (hajimete or def.ban % 4 == jotai.utta % 4) then
					nokori -= 1
					tatsu(item.ten, if hajimete then def.nagasa / 6 else 0.6)
				end
			end
		end
	end
	table.insert(bamen.jotai.kesu, function()
		local kesuList: { Instance } = {}
		for _, item in list do
			table.insert(kesuList, item.part)
		end
		for _, item in moKemuri do
			table.insert(kesuList, item.dai)
		end
		ArashiDogu.katazukeru(dogu, kesuList)
	end)
end

-- 乱舞の当たり: 地面を打つ衝撃の輪。締めは判定の半径まで太い輪と大きな土煙
local function ranbu(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
	local def = bamen.def
	local chushin = Vector3.new(bamen.root.Position.X, bamen.ashimoto, bamen.root.Position.Z)
	local shime = ban >= kazu
	if shime or ban % 2 == 1 then
		dogu.hirogaruWa(
			def,
			CFrame.new(chushin + Vector3.new(0, 0.25, 0)),
			bamen.hankei,
			dogu.iroOf(def.Iro),
			if shime then WA_FUTOSA * 2 else WA_FUTOSA,
			WA_TOUMEI
		)
	end
	if shime then
		dogu.chirasu(
			chushin + Vector3.new(0, 0.6, 0),
			dogu.KEMURI,
			dogu.iroOf(def.Iro2),
			def.Kazu * 3,
			KEMURI_OKISA * 2,
			KEMURI_HAYASA * 3
		)
		dogu.shime(def, bamen.root.Position, bamen.hankei)
	end
end

return {
	SeoriUchi = fudaNoWaza(UCHI),
	SeoriKuiuchi = fudaNoWaza(KUIUCHI),
	SeoriHarae = fudaNoWaza(HARAE),
	SeoriNagi = {
		atari = function(dogu: Dogu, bamen: Bamen)
			nagi(dogu, bamen)
		end,
	},
	SeoriKugi = {
		hajime = kugiWoUtsu,
		atari = function(dogu: Dogu, bamen: Bamen)
			kugi(dogu, bamen)
		end,
	},
	SeoriRanbu = { hajime = ranbuHajime, atari = ranbu },
} :: { [string]: KataEgakuDogu.Egakite }
