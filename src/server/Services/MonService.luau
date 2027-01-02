--!strict
-- 門（#159 の PM判断 2026-11-20。伊賀2 の新しい配置）。区画を仕切る壁と扉を置き、段の進み（DankaiService）で開け閉めする。
-- 位置は ReplicatedStorage.Shared.Haichi の shikenMejirushi.mon、計算は Shared.Mon、数値は Config.luau の Mon 節。
--
-- - 門のある配置のステージへ出撃したら（StageService.started）、Workspace.Mon に壁と扉を置く。前の出撃の門が残っていれば
--   先に片付ける（やり直しはロビーを通らない）。ロビーのフェーズへ戻ったら片付ける。プレースには保存しない
-- - 区画の中心は区画の範囲の目印（KukakuService.bounds）の位置、床の高さは口の中心の地面（Ground.heightAt）
-- - 壁は門ごとに口の左右の 2 枚（<門 ID>Nishi・<門 ID>Higashi）で、区画を東西に端から端まで仕切る。同じ z に並べた門は
--   1 枚の壁に口が並び、門ごとの壁は隣の門との真ん中で分ける（Mon.hashiOf。#159 の伊賀3）。配置の欄 tate の門は、東西に
--   抜ける（壁は南北に延び、名前は <門 ID>Kita・<門 ID>Minami）。kabeHani は壁の範囲（#676。どちらも Mon.luau）。
--   扉（<門 ID>Tobira）は口を塞ぐ 1 枚。どれも上が平らな板で、跳び越えられない高さ（Takasa）。両軍の個体も止める（衝突のグループは既定）
-- - 扉の見た目は、配置の門の欄 mitame（Mon.mitameOf。#371）で決める。ステージ ID・門 ID では分けない
--   - Ita: 閉じている間は当たり判定のある赤い板、開いている間は当たり判定の無い薄い緑の板
--   - Iwa: 閉じている間は当たり判定のある岩の色の板、開いたら見えなくする（#704。口の幅の全部を見せる）。
--     崩れて積もった岩（Mon.iwaOf。#710）を重ねる
--   - Monpi（既定）: 両開きの門扉（形は Mon.monpiOf、数値は Config.luau の Mon 節の Monpi）。閉じている間は当たりの扉を
--     濃い木の板目にして扉板に見せ、扉 2 枚の飾りと閂を重ねる。開いている間は当たりの扉を消し、扉 2 枚（扉板と飾り）を
--     B の側へ開いた姿に置き、閂を消す。門扉の部品は <門 ID>Monpi の Model にまとめ、全部、当たり・光線・接触なし。
--     開く動き（AkuByo 秒）と衝車の揺れは、クライアントの MonEgakuController が自分の画面でだけ描く。そのために、揺らす
--     部品（当たりの扉と門扉の部品）に Attribute の Yure（門 ID）と Shime（閉じた姿の CFrame）、扉に付く部品に Jiku（蝶番の
--     CFrame）と Kakudo（開いた角度）、Model に Aki を書く
--   - 扉の Attribute の Aki にも開閉を書く
-- - 壁と閉じた扉は、道の障壁と同じく地面の高さの計算（Ground）から外さない（吹き飛んだ個体が Ground.raycast で当たって止まる。
--   タグ NotGround を付けると Combat/Hanno が落石の岩として扱う）。開いた扉は CanQuery を切り、光線に当てない
-- - 開始時の状態は配置の aki。akeru・shimeru で変わったときだけ changed（id, aki）を出す
-- - shimeru で開いている門を閉じたら「後から閉じた門」になる（開始時から閉じている門は、開けてから閉じるまでならない）。
--   後から閉じた門は、閉じている間:
--   - 戦闘のフェーズの間、Kankaku 秒おきに、倒れていない出撃メンバーのうち kyotenA の側（扉の中も）にいる人を、kyotenB の側の
--     口のすぐ内側へ移す（kabeHani のある門は、壁の前にいる人だけ。Mon.nokoruKa。置き去りの防止。閉じた後に外へ再出撃した人も拾う）。閉じた時にも 1 回調べる。体力と兵力は変えない
--   - 敵軍の兵站線のつながり kyotenA-kyotenB を止める（HeitansenService.block。敵軍の部隊が外の陣へ歩いて行かないように）。
--     味方軍の兵站線は止めない。開けたら戻す（unblock）
-- - 開始時から閉じている門は兵站線を触らない。止めると、門の手前の敵軍の砦と攻略の部隊が本陣へ帰る道を失い、孤立した
--   攻略の部隊（味方拠点を攻める咲耶・狐白と追手）が「帰還」で待って攻めなくなる（2026-11-20 の Studio）。そのかわり、
--   敵軍の部隊と上忍はデータの上では閉じた門を抜ける（六の砦で再起した咲耶が、閉じた三の門を抜けて五の砦へ歩いた。
--   同じ日の Studio。個体の体は扉で止まる）。直し方は未決（#159 の ask）。2026-11-21 から一〜三の砦は兵站だけのつながりで
--   敵軍の兵站線に入り、味方拠点を攻める部隊と追手は孤立した攻略の部隊ではなくなった（Haichi.luau の heitanTsunagari）
-- - 配置の門に tojiTomeru（閉じている間に止める軍）を書くと、開始時から閉じている門でも、閉じている間はその軍のつながり
--   kyotenA-kyotenB を止める（#159 の伊賀3。味方軍の攻略の部隊が、データの上で閉じた門を抜けて城の中の拠点を落とさない
--   ように。HeitansenService.block は方針の道のりにも効く。RakusekiService.tsukoFukaOf）。開けたら戻し、閉じ直したらまた
--   止める。HeitansenService は拠点ができた時につながりを作り直すので、求め直しの知らせ（changed）のたびに止め直す
--   （出撃の時の順に頼らない）。書いていない門は今までどおり
-- - 配置の門に akuKyoten（拠点 ID）を書くと、その拠点が味方軍の物になった時（KyotenService.seiatsu。戦って落とした時も、段の
--   効果 Seiatsu で取らせた時も）に、段の番を待たずにその門だけを開ける（#691）。開けるのは出撃ごとに 1 回で、敵に取り返されても
--   閉じない。段の効果 MonAkeru で先に開いていれば何もしない（音も changed も出ない）。後から段の効果で閉じた門は、同じ拠点を
--   取り直しても開かない。書いていない門は今までどおり
-- - 配置の門に playerDake = true を書くと、開いてもプレイヤーだけが通れる（#694。甲賀3 の地下道）。口に、両軍の個体だけを止める
--   見えない板（<門 ID>Kotai。CollisionGroups.SHOGAI_KOTAI）を置き、開閉によらず残す。隊と兵站線はつながりをたどり、この門の両端は
--   結ばれていないので、口を抜けない（兵站線も止めない）。隊や付いてくる人物の道の計算には、開いていても塞がった門として渡す
--   （kotaiFusagaruKa）。書いていない門は今までどおり
-- - tojitaOf で、閉じている門のワールドの位置・口の幅・両側の拠点・扉の上の高さを返す（読むだけ。#467 の行き来する将が
--   閉じた自軍の門を跳び越える IkikiService と、総攻撃の隊が門を開ける HoshinService が使う。扉の当たりはそのままで、プレイヤーと
--   味方は通れない）。プレイヤーだけが通れる門（playerDake）は、将が跳び越えず隊も開けないので入れない
--
-- 窓口
-- - SetMon <門 ID> <true|false> で開け閉め（true で開ける）
-- - SetMonKyoten <門 ID> <拠点 ID> で、この出撃の間だけ、落とすと開く拠点（akuKyoten）を仮に付ける（#691 の確認）
-- - DumpMon で、門ごとの aki・位置・後から閉じたか・兵站線を止めているか（tometa。配置の tojiTomeru で止めている軍は
--   tojiTometa）・プレイヤーだけが通れるか（playerDake）・落とすと開く拠点（akuKyoten）とその拠点をもう落としたか（kyotenSumi）・移した記録を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local IkikiTobi = require(ReplicatedStorage.Shared.IkikiTobi)
local Mon = require(ReplicatedStorage.Shared.Mon)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Stages = require(ReplicatedStorage.Shared.Stages)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Push = require(script.Parent.Parent.Combat.Push)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local HeitansenService = require(script.Parent.HeitansenService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local MonService = {}

-- 壁と扉を置くフォルダー（Workspace の下。名前は Mon.luau）
MonService.FOLDER = Mon.FOLDER
-- 扉の開閉を書く Attribute
MonService.AKI_ATTRIBUTE = "Aki"

-- 兵站線を止める軍（敵軍だけ）
local TOMERU_GUN = "Tekigun" :: "Tekigun"

type Jotai = {
	ichi: Haichi.MonIchi,
	-- 門の線から見た kyotenA の側の Z の向き（Mon.mukiOf）
	muki: number,
	aki: boolean,
	-- shimeru で後から閉じたか（開けたら false に戻る）
	atoKara: boolean,
	-- 敵軍の兵站線を止めているか
	tometa: boolean,
	-- 配置の tojiTomeru で、閉じている間のつながりを止めている軍
	tojiTometa: { [Gun.Gun]: boolean },
	-- 配置の akuKyoten の拠点を、この出撃で 1 度落としたか（#691）
	kyotenSumi: boolean,
	tobira: Part,
	-- 門扉（見た目の種類が Monpi の門だけ。#371）
	monpi: MonpiKumi?,
	-- 積もった岩（見た目の種類が Iwa の門だけ。#710）
	iwa: { BasePart }?,
}

-- 置いた門扉の部品 1 つ
type MonpiPart = {
	part: BasePart,
	shurui: string,
	-- 閉じた姿の CFrame
	shime: CFrame,
	-- 付く扉の蝶番と開いた角度（度）。扉に付かない閂は nil
	jiku: CFrame?,
	kakudo: number,
}

type MonpiKumi = {
	model: Model,
	buhin: { MonpiPart },
}

type Kiroku = {
	at: number,
	mon: string,
	name: string,
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number,
}

type Current = {
	stageId: string,
	-- 区画の中心（ワールド）
	chushinX: number,
	chushinZ: number,
	-- 建てている門の、床の高さと扉の高さ（build の中だけで使う）
	yuka: number,
	takasa: number,
	folder: Folder,
	-- 配置の順
	narabi: { Jotai },
	mon: { [string]: Jotai },
}

-- 置いている門。門の無いステージとロビーでは nil
local current: Current? = nil
-- この出撃で移した記録（古いものから捨てる）
local kiroku: { Kiroku } = {}
local utsushita = 0
local startedAt = os.clock()

local changedEvent = Instance.new("BindableEvent")
-- 門が開いたか閉じたとき（id: string, aki: boolean）
MonService.changed = changedEvent.Event

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function colorOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- 区画の中心からの四角 shikaku の板を、床 yuka から takasa の高さまで立てる
local function newPart(name: string, shikaku: Mon.Shikaku, placed: Current): Part
	local settei = Config.Mon
	local takasa = placed.takasa + settei.Shizumi
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.Size = Vector3.new(shikaku.sizeX, takasa, shikaku.sizeZ)
	part.Position =
		Vector3.new(placed.chushinX + shikaku.x, placed.yuka - settei.Shizumi + takasa / 2, placed.chushinZ + shikaku.z)
	part.Material = Enum.Material.Concrete
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = placed.folder
	return part
end

-- 門扉の部品を、開閉に合わせた姿に置く（開いた扉は蝶番のまわりに回す。動きはクライアントが描く）
local function monpiWoOku(kumi: MonpiKumi, aki: boolean)
	kumi.model:SetAttribute(MonService.AKI_ATTRIBUTE, aki)
	for _, buhin in kumi.buhin do
		local part = buhin.part
		local jiku = buhin.jiku
		part.CFrame = if jiku and aki
			then jiku * CFrame.Angles(0, math.rad(buhin.kakudo), 0) * jiku:Inverse() * buhin.shime
			else buhin.shime
		-- 扉板は開いている間だけ（閉じている間は当たりの扉が板に見える）。閂は閉じている間だけ
		if buhin.shurui == "Ita" then
			part.Transparency = if aki then 0 else 1
		elseif buhin.shurui == "Kannuki" then
			part.Transparency = if aki then 1 else 0
		end
	end
end

-- 扉の見た目と当たり判定を、開閉に合わせる
local function nuru(jotai: Jotai)
	local settei = Config.Mon
	local tobira = jotai.tobira
	tobira.CanCollide = not jotai.aki
	tobira.CanQuery = not jotai.aki
	tobira.CastShadow = not jotai.aki
	tobira:SetAttribute(MonService.AKI_ATTRIBUTE, jotai.aki)
	local monpi = jotai.monpi
	if monpi then
		-- 門扉（#371）。閉じた当たりの扉は濃い木の板目の扉板に見せ、開いたら消す（開いた扉板は門扉の部品が描く）
		tobira.Transparency = if jotai.aki then 1 else 0
		tobira.Material = Enum.Material.WoodPlanks
		local zai = jotai.ichi.zai
		tobira.Color = colorOf(if zai then settei.Monpi.Zai[zai].Color else settei.Monpi.Color)
		monpiWoOku(monpi, jotai.aki)
		return
	end
	if Mon.mitameOf(jotai.ichi) == "Iwa" then
		tobira.Transparency = if jotai.aki then 1 else 0
		tobira.Material = Enum.Material.Slate
		tobira.Color = colorOf(settei.IwaColor)
		for _, part in jotai.iwa or {} do
			part.Transparency = if jotai.aki then 1 else 0
		end
		return
	end
	tobira.Transparency = if jotai.aki then settei.TobiraAkiTransparency else 0
	tobira.Color = colorOf(if jotai.aki then settei.TobiraAkiColor else settei.TobiraShimeColor)
end

-- 門 ichi の門扉の部品を置く（#371。当たり・光線・接触なし。地面の高さの光線と道の障壁の計算に掛からない）。muki は
-- Mon.mukiOf の値
local function monpiWoKumu(ichi: Mon.Ichi, muki: number, placed: Current): MonpiKumi
	local settei = Config.Mon
	local monpi = settei.Monpi
	local iro: { [string]: { number } } = {
		Ita = if ichi.zai then monpi.Zai[ichi.zai].Color else monpi.Color,
		Maruta = monpi.Zai.Maruta.Color,
		Tateita = monpi.Zai.Tateita.Color,
		Tetsu = monpi.TetsuColor,
		Obi = settei.TobiraShimeColor,
		Byo = monpi.ByoColor,
		Awase = monpi.AwaseColor,
		Kannuki = monpi.KannukiColor,
	}
	local katachi = Mon.monpiOf(ichi, muki)
	local model = Instance.new("Model")
	model.Name = Mon.monpiNameOf(ichi.id)
	model:SetAttribute("Mon", ichi.id)
	local jiku: { CFrame } = {}
	for index, ha in katachi.ha do
		jiku[index] = CFrame.new(placed.chushinX + ha.jikuX, placed.yuka, placed.chushinZ + ha.jikuZ)
	end
	local kumi: MonpiKumi = { model = model, buhin = {} }
	for index, buhin in katachi.buhin do
		local part = Instance.new("Part")
		part.Name = `{ichi.id}Monpi{buhin.shurui}{index}`
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		-- 影を落とすのは扉板だけ（飾りの小さな部品の影を数えない。スマホに軽く）
		part.CastShadow = buhin.shurui == "Ita"
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		local ichiV = Vector3.new(placed.chushinX + buhin.x, placed.yuka + buhin.y, placed.chushinZ + buhin.z)
		local shime: CFrame
		if buhin.shurui == "Maruta" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(buhin.sizeY, buhin.sizeX, buhin.sizeZ)
			shime = CFrame.new(ichiV) * CFrame.Angles(0, 0, math.pi / 2)
		elseif buhin.shurui == "Byo" then
			-- 乳鋲は扉を貫く円柱（円柱の軸は部品の X なので、Y 軸まわりに 90 度回して、門の口を抜ける向きに向ける）
			local futosa, nagasa = Mon.kyokuOf(ichi, buhin.sizeX, buhin.sizeZ)
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(nagasa, buhin.sizeY, futosa)
			shime = CFrame.new(ichiV) * CFrame.Angles(0, math.pi / 2 + math.rad(Mon.yawOf(ichi)), 0)
		else
			part.Size = Vector3.new(buhin.sizeX, buhin.sizeY, buhin.sizeZ)
			shime = CFrame.new(ichiV)
		end
		part.CFrame = shime
		part.Material = if buhin.shurui == "Ita"
			then Enum.Material.WoodPlanks
			elseif buhin.shurui == "Tetsu" or buhin.shurui == "Byo" then Enum.Material.Metal
			elseif buhin.shurui == "Kannuki" or monpi.Zai[buhin.shurui] then Enum.Material.Wood
			else Enum.Material.SmoothPlastic
		part.Color = colorOf(iro[buhin.shurui] or monpi.TetsuColor)
		part:SetAttribute("Buhin", buhin.shurui)
		part:SetAttribute("Yure", ichi.id)
		part:SetAttribute("Shime", shime)
		local haJiku = jiku[buhin.ha]
		local kakudo = if katachi.ha[buhin.ha] then katachi.ha[buhin.ha].kakudo else 0
		if haJiku then
			part:SetAttribute("Jiku", haJiku)
			part:SetAttribute("Kakudo", kakudo)
		end
		part.Parent = model
		table.insert(kumi.buhin, {
			part = part,
			shurui = buhin.shurui,
			shime = shime,
			jiku = haJiku,
			kakudo = kakudo,
		})
	end
	model.Parent = placed.folder
	return kumi
end

-- 穴をふさぐ、崩れて積もった岩を置く（#710。当たり・光線・接触なし。通れなくするのは扉の板）
local function iwaWoKumu(ichi: Mon.Ichi, placed: Current): { BasePart }
	local list: { BasePart } = {}
	local moto = Config.Mon.IwaColor
	for index, iwa in Mon.iwaOf(ichi, placed.takasa) do
		local part = Instance.new("Part")
		part.Name = `{ichi.id}Iwa{index}`
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Size = Vector3.new(iwa.sizeX, iwa.sizeY, iwa.sizeZ)
		part.CFrame = CFrame.new(placed.chushinX + iwa.x, placed.yuka + iwa.y, placed.chushinZ + iwa.z)
			* CFrame.Angles(math.rad(iwa.kakudo[2]), math.rad(iwa.kakudo[1]), math.rad(iwa.kakudo[3]))
		part.Material = Enum.Material.Slate
		part.Color = colorOf({ moto[1] * iwa.koi, moto[2] * iwa.koi, moto[3] * iwa.koi })
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = placed.folder
		table.insert(list, part)
	end
	return list
end

-- 見た目の種類ごとの組み方（Mon.MITAME。無い種類は当たりの扉だけ）
local KUMU: { [string]: (ichi: Mon.Ichi, muki: number, placed: Current) -> MonpiKumi } = {
	Monpi = monpiWoKumu,
}

-- 置いている門を片付ける（兵站線は触らない。出撃とロビーへの戻りで HeitansenService が作り直す）
local function remove()
	local placed = current
	current = nil
	if placed then
		placed.folder:Destroy()
	end
	local stray = workspace:FindFirstChild(MonService.FOLDER)
	if stray then
		stray:Destroy()
	end
end

-- 閉じた門で、敵軍の兵站線のつながりを止める
local function tomeru(placed: Current, jotai: Jotai)
	local ichi = jotai.ichi
	jotai.tometa = HeitansenService.block(ichi.kyotenA, ichi.kyotenB, TOMERU_GUN, {
		id = ichi.id,
		x = placed.chushinX + ichi.x,
		z = placed.chushinZ + ichi.z,
	})
end

-- 閉じている門のうち、配置に tojiTomeru（閉じている間に止める軍）のある門のつながりを、その軍に止める。もう止めていれば
-- 何もしない（HeitansenService がつながりを作り直した後にも呼ぶ）
local function tojiTomeru()
	local placed = current
	if not placed then
		return
	end
	for _, jotai in placed.narabi do
		local ichi = jotai.ichi
		for _, gun in if jotai.aki then {} else ichi.tojiTomeru or {} do
			if HeitansenService.blockedOf(ichi.kyotenA, ichi.kyotenB)[gun] then
				jotai.tojiTometa[gun] = true
				continue
			end
			local ok = HeitansenService.block(ichi.kyotenA, ichi.kyotenB, gun, {
				id = ichi.id,
				x = placed.chushinX + ichi.x,
				z = placed.chushinZ + ichi.z,
			})
			jotai.tojiTometa[gun] = if ok then true else nil
		end
	end
end

-- ステージ stageId の配置に門があれば、壁と扉を置く
local function build(stageId: string)
	remove()
	kiroku = {}
	utsushita = 0
	startedAt = os.clock()
	local stage = Stages.get(stageId)
	local haichi = Haichi.get(stageId)
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	-- 地下の通り道の門（#710）も、地上の門と同じように建てて開け閉めする。地上の壁の分け方（Mon.kabeOf）には入れない
	local list = if mejirushi then Haichi.monOf(mejirushi) else nil
	if not stage or not mejirushi or not list or #list == 0 then
		return
	end
	local bounds = KukakuService.bounds(stage.kukaku)
	if not bounds then
		warn(
			`MonService: 区画 {stage.kukaku} の範囲が無いので、ステージ {stageId} の門を置けない`
		)
		return
	end
	local chushin = bounds.Position
	local folder = Instance.new("Folder")
	folder.Name = MonService.FOLDER
	folder:SetAttribute("Stage", stageId)
	local placed: Current = {
		stageId = stageId,
		chushinX = chushin.X,
		chushinZ = chushin.Z,
		yuka = 0,
		takasa = Config.Mon.Takasa,
		folder = folder,
		narabi = {},
		mon = {},
	}
	for _, ichi in list do
		if placed.mon[ichi.id] then
			warn(`MonService: ステージ {stageId} の門 {ichi.id} が2つ以上ある`)
			continue
		end
		-- 床の高さは口の中心の地面。見つからなければ灰箱の床の高さ（0）
		placed.yuka = ichi.yuka or Ground.heightAt(chushin.X + ichi.x, chushin.Z + ichi.z) or 0
		placed.takasa = ichi.takasa or Config.Mon.Takasa
		local kabe = Mon.kabeOf(ichi, mejirushi, mejirushi.mon or {})
		for index, shikaku in kabe do
			local part = newPart(Mon.kabeNameOf(ichi, shikaku), shikaku, placed)
			part.Color = colorOf(Config.Mon.KabeColor)
			part:SetAttribute("Mon", ichi.id)
			part:SetAttribute("Bango", index)
		end
		local tobira = newPart(Mon.tobiraNameOf(ichi.id), Mon.tobiraOf(ichi), placed)
		tobira:SetAttribute("Mon", ichi.id)
		-- 衝車の揺れ（クライアントの MonEgakuController）で、門扉と一緒に揺らす
		tobira:SetAttribute("Yure", ichi.id)
		tobira:SetAttribute("Shime", tobira.CFrame)
		if ichi.playerDake then
			-- 両軍の個体だけを止める板。扉が開いても残す
			local ita = newPart(`{ichi.id}Kotai`, Mon.tobiraOf(ichi), placed)
			ita.Transparency = 1
			ita.CastShadow = false
			ita.CollisionGroup = CollisionGroups.SHOGAI_KOTAI
			ita:SetAttribute("Mon", ichi.id)
		end
		local muki = Mon.mukiOf(ichi, mejirushi.kyoten)
		local kumu = KUMU[Mon.mitameOf(ichi)]
		local jotai: Jotai = {
			ichi = ichi,
			muki = muki,
			aki = ichi.aki,
			atoKara = false,
			tometa = false,
			tojiTometa = {},
			kyotenSumi = false,
			tobira = tobira,
			monpi = if kumu then kumu(ichi, muki, placed) else nil,
			iwa = if Mon.mitameOf(ichi) == "Iwa" then iwaWoKumu(ichi, placed) else nil,
		}
		nuru(jotai)
		placed.mon[ichi.id] = jotai
		table.insert(placed.narabi, jotai)
	end
	folder.Parent = workspace
	current = placed
	tojiTomeru()
	print(`[Mon] ステージ {stageId} に門を {#placed.narabi} つ置いた`)
end

-- 後から閉じた門 jotai の kyotenA の側にいる、倒れていない出撃メンバーを、kyotenB の側の口のすぐ内側へ移す
local function utsusu(placed: Current, jotai: Jotai)
	local ichi = jotai.ichi
	for bango, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
			continue
		end
		local position = root.Position
		if not Mon.nokoruKa(ichi, jotai.muki, position.X - placed.chushinX, position.Z - placed.chushinZ) then
			continue
		end
		local x, z = Mon.utsusuSakiOf(ichi, jotai.muki, bango)
		local toX, toZ = placed.chushinX + x, placed.chushinZ + z
		Push.stop(root)
		if not Ground.placeCharacter(character, toX, toZ) then
			continue
		end
		root.AssemblyLinearVelocity = Vector3.zero
		utsushita += 1
		table.insert(kiroku, {
			at = os.clock() - startedAt,
			mon = ichi.id,
			name = member.Name,
			fromX = position.X,
			fromZ = position.Z,
			toX = toX,
			toZ = toZ,
		})
		while #kiroku > Config.Mon.KirokuMax do
			table.remove(kiroku, 1)
		end
		print(`[Mon] {member.Name} を門 {ichi.id} の外から中へ移した`)
	end
end

-- 後から閉じて今も閉じている門の外に残った出撃メンバーを移す。戦闘のフェーズの間だけ
local function shiraberu()
	local placed = current
	if not placed or StageService.getPhase() ~= "Battle" then
		return
	end
	for _, jotai in placed.narabi do
		if jotai.atoKara and not jotai.aki then
			utsusu(placed, jotai)
		end
	end
end

-- 門 id を開ける。出撃しているステージにその門があれば true（もう開いていても true。changed は変わったときだけ出す）。
-- 無ければ false。変わったときに、門の場所で開く音を 1 回鳴らす（#675。どのステージの門も同じ）
function MonService.akeru(id: string): boolean
	local placed = current
	local jotai = if placed then placed.mon[id] else nil
	if not jotai then
		return false
	end
	if jotai.aki then
		return true
	end
	jotai.aki = true
	jotai.atoKara = false
	nuru(jotai)
	if jotai.tometa then
		jotai.tometa = false
		HeitansenService.unblock(jotai.ichi.kyotenA, jotai.ichi.kyotenB, TOMERU_GUN)
	end
	for gun in jotai.tojiTometa do
		HeitansenService.unblock(jotai.ichi.kyotenA, jotai.ichi.kyotenB, gun)
	end
	table.clear(jotai.tojiTometa)
	SoundPlayer.playAt("MonHiraku", jotai.tobira.Position)
	print(`[Mon] 門 {id} を開けた`)
	changedEvent:Fire(id, true)
	return true
end

-- 門 id を閉じる。出撃しているステージにその門があれば true（もう閉じていても true。changed は変わったときだけ出す）。
-- 無ければ false。開いている門を閉じたら後から閉じた門になり、敵軍の兵站線を止め、外に残った出撃メンバーを中へ移す
function MonService.shimeru(id: string): boolean
	local placed = current
	local jotai = if placed then placed.mon[id] else nil
	if not placed or not jotai then
		return false
	end
	if not jotai.aki then
		return true
	end
	jotai.aki = false
	jotai.atoKara = true
	nuru(jotai)
	tomeru(placed, jotai)
	tojiTomeru()
	print(`[Mon] 門 {id} を閉じた`)
	changedEvent:Fire(id, false)
	shiraberu()
	return true
end

-- 拠点 kyotenId を軍 gun が取った。その拠点を落とすと開く門（配置の akuKyoten）を、出撃ごとに 1 回だけ開ける（#691）
local function kyotenToretara(kyotenId: string, gun: Gun.Gun)
	local placed = current
	if not placed then
		return
	end
	for _, jotai in placed.narabi do
		if not jotai.kyotenSumi and Mon.akuKyotenKa(jotai.ichi, kyotenId, gun) then
			jotai.kyotenSumi = true
			MonService.akeru(jotai.ichi.id)
		end
	end
end

-- 門 id が開いているか。出撃しているステージにその門が無ければ nil
function MonService.isAki(id: string): boolean?
	local placed = current
	local jotai = if placed then placed.mon[id] else nil
	if not jotai then
		return nil
	end
	return jotai.aki
end

-- 門 id の口が、両軍の個体に塞がっているか（閉じているか、プレイヤーだけが通れる門 playerDake。#694）。出撃しているステージに
-- その門が無ければ false
function MonService.kotaiFusagaruKa(id: string): boolean
	local placed = current
	local jotai = if placed then placed.mon[id] else nil
	return jotai ~= nil and (not jotai.aki or jotai.ichi.playerDake == true)
end

-- 閉じている間、gun の軍の増援を手前に出す門（配置の zoenMae。#694。HoshinService.zoenMichiOf が読む）の、くぐるつながりの両端と
-- ワールドの壁の線。門の無いステージとロビーでは空
function MonService.zoenMaeOf(gun: Gun.Gun): { { kyotenA: string, kyotenB: string, kabe: Mon.Kabe } }
	local placed = current
	local list: { { kyotenA: string, kyotenB: string, kabe: Mon.Kabe } } = {}
	for _, jotai in if placed then placed.narabi else {} do
		local ichi = jotai.ichi
		if placed and not jotai.aki and ichi.zoenMae and table.find(ichi.tojiTomeru or {}, gun) then
			table.insert(list, {
				kyotenA = ichi.kyotenA,
				kyotenB = ichi.kyotenB,
				kabe = Mon.sekaiOf(ichi, placed.chushinX, placed.chushinZ),
			})
		end
	end
	return list
end

-- 閉じている門（ワールドの座標と扉の上の高さ Y。#467 の行き来する将の跳び越えが読む。読むだけで門は変えない）。
-- 門の無いステージとロビーでは空。プレイヤーだけが通れる門（playerDake）は入れない
function MonService.tojitaOf(): { IkikiTobi.Mon }
	local placed = current
	local list: { IkikiTobi.Mon } = {}
	if not placed then
		return list
	end
	for _, jotai in placed.narabi do
		if jotai.aki or jotai.ichi.playerDake then
			continue
		end
		local ichi = jotai.ichi
		local tobira = jotai.tobira
		local kabe = Mon.sekaiOf(ichi, placed.chushinX, placed.chushinZ)
		table.insert(list, {
			id = ichi.id,
			x = kabe.x,
			z = kabe.z,
			haba = ichi.haba,
			tate = kabe.tate,
			kabeHani = kabe.kabeHani,
			kyotenA = ichi.kyotenA,
			kyotenB = ichi.kyotenB,
			tojiTomeru = ichi.tojiTomeru,
			ue = tobira.Position.Y + tobira.Size.Y / 2,
		})
	end
	return list
end

local function monpiMieru(kumi: MonpiKumi): number
	local kazu = 0
	for _, buhin in kumi.buhin do
		if buhin.part.Transparency < 1 then
			kazu += 1
		end
	end
	return kazu
end

local function tojiTometaOf(jotai: Jotai): { string }
	local list = {}
	for gun in jotai.tojiTometa do
		table.insert(list, gun)
	end
	table.sort(list)
	return list
end

local function describe(): { [string]: any }
	local placed = current
	if not placed then
		return { stage = StageService.getStage(), mon = {}, utsushita = 0, kiroku = {} }
	end
	local list = {}
	for _, jotai in placed.narabi do
		local ichi = jotai.ichi
		local gawa = {}
		for _, member in StageService.getMembers() do
			local character = member.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				table.insert(gawa, {
					name = member.Name,
					gawa = Mon.gawaOf(
						ichi,
						jotai.muki,
						root.Position.X - placed.chushinX,
						root.Position.Z - placed.chushinZ
					),
				})
			end
		end
		table.insert(list, {
			id = ichi.id,
			aki = jotai.aki,
			kaishiAki = ichi.aki,
			atoKara = jotai.atoKara,
			tometa = jotai.tometa,
			-- 配置の tojiTomeru で止めている軍（ID の順）
			tojiTometa = tojiTometaOf(jotai),
			-- プレイヤーだけが通れる門か（#694。違えば出ない）
			playerDake = ichi.playerDake,
			-- 落とすと開く拠点（#691。無ければ出ない）と、この出撃でもう落としたか
			akuKyoten = ichi.akuKyoten,
			kyotenSumi = if ichi.akuKyoten then jotai.kyotenSumi else nil,
			x = round(placed.chushinX + ichi.x),
			z = round(placed.chushinZ + ichi.z),
			haba = ichi.haba,
			tate = ichi.tate == true,
			kabeHani = ichi.kabeHani,
			muki = jotai.muki,
			kyotenA = ichi.kyotenA,
			kyotenB = ichi.kyotenB,
			-- 見た目の種類（#371）と、門扉の部品の数・見えている数
			mitame = Mon.mitameOf(ichi),
			monpi = if jotai.monpi then #jotai.monpi.buhin else nil,
			monpiMieru = if jotai.monpi then monpiMieru(jotai.monpi) else nil,
			tobira = {
				material = jotai.tobira.Material.Name,
				canCollide = jotai.tobira.CanCollide,
				transparency = round(jotai.tobira.Transparency),
				y = round(jotai.tobira.Position.Y),
				takasa = round(jotai.tobira.Size.Y),
			},
			gawa = gawa,
		})
	end
	local utsushi = {}
	for _, item in kiroku do
		table.insert(utsushi, {
			at = round(item.at),
			mon = item.mon,
			name = item.name,
			from = { round(item.fromX), round(item.fromZ) },
			to = { round(item.toX), round(item.toZ) },
		})
	end
	return {
		stage = placed.stageId,
		chushin = { round(placed.chushinX), round(placed.chushinZ) },
		buhin = #placed.folder:GetChildren(),
		mon = list,
		utsushita = utsushita,
		kiroku = utsushi,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetMon",
		"<門 ID> <true|false>",
		"門（#159）を開ける（true）・閉じる（false）。開いている門を閉じると、敵軍の兵站線を止め、外に残った出撃メンバーを中へ移す",
		function(id: unknown, aki: unknown)
			if type(id) ~= "string" then
				error("門 ID を指定する", 0)
			end
			local akeru: boolean
			if aki == true or aki == "true" then
				akeru = true
			elseif aki == false or aki == "false" then
				akeru = false
			else
				error("true（開ける）か false（閉じる）を指定する", 0)
			end
			local mae = MonService.isAki(id)
			if mae == nil then
				return `門 {id} が出撃したステージに無い`
			end
			if akeru then
				MonService.akeru(id)
			else
				MonService.shimeru(id)
			end
			local kotoba = if akeru then "開けた" else "閉じた"
			return if mae == akeru
				then `門 {id} はもう{if akeru then "開いている" else "閉じている"}`
				else `門 {id} を{kotoba}`
		end
	)
	DebugCommand.register(
		"SetMonKyoten",
		"<門 ID> <拠点 ID>",
		"門（#159）に、落とすと開く拠点（配置の欄 akuKyoten。#691）を、この出撃の間だけ仮に付ける（どのステージの門でも試せる）。"
			.. "その後に拠点を味方軍が取ると、その門だけが 1 回開く。今の開閉は変えない",
		function(id: unknown, kyotenId: unknown)
			local placed = current
			local jotai = if placed and type(id) == "string" then placed.mon[id] else nil
			if not jotai then
				return `門 {tostring(id)} が出撃したステージに無い`
			end
			if type(kyotenId) ~= "string" or not KyotenService.get(kyotenId) then
				return `拠点 {tostring(kyotenId)} が出撃したステージに無い`
			end
			-- 配置の表は書き換えない（写しに付ける）
			local ichi = table.clone(jotai.ichi)
			ichi.akuKyoten = kyotenId
			jotai.ichi = ichi
			jotai.kyotenSumi = false
			return `{ichi.id}:{kyotenId}:{if jotai.aki then "Aki" else "Shimari"}`
		end
	)
	DebugCommand.register(
		"DumpMon",
		"",
		"門（#159）ごとの開閉（aki）・位置・後から閉じたか（atoKara）・敵軍の兵站線を止めているか（tometa）・"
			.. "プレイヤーだけが通れるか（playerDake。#694）・落とすと開く拠点（akuKyoten。#691）とこの出撃でもう落としたか（kyotenSumi）・各メンバーの側と、"
			.. "外から中へ移した記録を JSON で返す",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
end

function MonService.start()
	registerDebugCommands()
	remove()
	StageService.started:Connect(function(info: StageService.StartInfo)
		build(info.stageId)
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			remove()
		end
	end)
	-- つながりが作り直されたら（拠点ができた時）、閉じている門の止める軍を掛け直す
	HeitansenService.changed:Connect(tojiTomeru)
	KyotenService.seiatsu:Connect(kyotenToretara)
	task.spawn(function()
		while true do
			task.wait(Config.Mon.Kankaku)
			local ok, err = pcall(shiraberu)
			if not ok then
				warn(`MonService: 門の外に残った人を調べられなかった: {err}`)
			end
		end
	end)
end

return MonService
