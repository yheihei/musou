--!strict
-- サーバーが置く置物（攻城兵器 #303、櫓と罠の置物 #304）を、部品の模型で自分の画面に描く。形と節・飛ぶ物は
-- ReplicatedStorage.Shared.OkimonoMitame（見た目の種類 → 状態 → 部品の並び）、秒と振れ幅は Config.luau の OkimonoMitame 節。
-- サーバーは見えない錨の箱と今の状態（Attribute）だけを持ち、ここは見た目だけ（当たり・接触・空間クエリなしの止めた部品。
-- 判定は無い）。兵器 ID・ステージ ID の分岐は書かない（Model の Attribute の Mitame で形の表を引く）。
--
-- - workspace の、OkimonoMitame.FOLDERS のフォルダの子の Model を見張る。Model の Attribute の Mitame（見た目の種類）・
--   Jotai（状態）・Ichi（置く場所。Y は地面の高さ）・Muki（正面の向き。度）・Nerai1・Nerai2…（狙う先）を読む。Ichi が無い
--   Model は、錨の箱（PrimaryPart）の底から場所を取る
-- - 部品は、サーバーの Model の下ではなく、自分の画面の workspace.OkimonoEgaku の下の Model（名前はサーバーの Model と同じ）へ
--   組む。組み直すのは Jotai が変わった時だけ（耐久と残り秒の Attribute では組み直さない）
-- - 守っている間の小さな動き（節）と、働いた時の一度きりの動き（節・飛ぶ物・土煙）は、Heartbeat 1 本で、動かす部品の CFrame
--   だけを書く。動かす物が無い間（置物が無いステージ・働いた後・壊れている間）は Heartbeat をつながない
-- - 一度きりの動きは、Jotai の変わり目（OkimonoMitame.ichidoKa。守っている → 働いた）を見た時だけ出す。初めから働いた後の
--   置物（途中参加・描き手が後から起きた時）は、働き終えた静かな姿だけ
-- - 門の前まで進んで打つ種類（#312。形の表の欄 susumu。今は衝車）は、一度きりの動きの始めに、模型ごと狙う先（門。Attribute の
--   Nerai1）の手前まで進み（車輪の節が転がる・足もとに土煙）、止まってから丸太で打ち、終わったら門の脇へ寄せる。秒と場所は
--   OkimonoMitame.susumuJikokuOf・susumuIchiOf（サーバーが門を開ける待ちと同じ計算）。打つたびに、門（Attribute の
--   NeraiMon1）の扉と門扉の部品を自分の画面でだけ揺らし（MonEgakuController.yurasu。#371。最後の一打の時にサーバーが門を
--   開け、門扉が奥へ開く）、登録済みの音（表の欄 oto）を鳴らす。
--   働いた後の止まった姿（途中参加の画面も）は、寄せた所に描く（OkimonoMitame.atoIchiOf）。サーバーの錨の箱は動かないので、
--   頭上の帯（錨の箱の BillboardGui）は、自分の画面でだけ模型の上へずらす
-- - 守っている間に撃ち続ける種類（#345。形の表の欄 utsu。投石機と火矢台）は、サーバーの Attribute（UtsuAt = 兵器が出た時刻
--   workspace:GetServerTimeNow()、UtsuHajime・UtsuKankaku = 1 発目の秒と間隔、UtsuSaki = 着弾の中心、UtsuChirashi = 発ごとの
--   散らばり）と形の表から、発ごとに、節の撃つ動き（腕を振る）・弧を描いて飛ぶ物・着弾（土煙・小さな火・音）を描く。放す秒・
--   着く秒・着弾のずれは OkimonoMitame.utsuByoOf・utsuZureOf（サーバーが着弾の当たりを出すのと同じ計算）。守っている間に
--   放した発は、状態が変わった後も着くまで飛ぶ（飛ぶ物は模型の下に置かない）。後から見た画面は、過ぎた発を出し直さない。
--   守っている間の模型は撃ち続ける先を向き、働いた時に Config の MukiByo 秒で狙う先へ向きを変えてから一度きりの動きを始める
--   - 着く所の中心は、撃つたびにサーバーが放す時に決める（敵の下忍の個体が固まっている所へ寄せる。#345 の PM判断
--     2026-12-06）。サーバーが Attribute の UtsuMato（「発の番号:x:y:z」。OkimonoMitame.utsuMatoOf）に書いた、その発の番号の
--     値が届いてから、その所へ弧と着弾を描く（UtsuSaki は、敵がいない時に着く行の場所で、発を放すまで模型が向く先）。
--     放す秒を過ぎても届いていなければ待ち、届いた時に、弧の途中（サーバーの時計の割合）から飛ばす。着く秒を過ぎても
--     届かなかった発は描かない。発を放すたびに、模型の正面をその着く所へ向ける（自分の画面でだけ）
-- - 飛ぶ物（石・火矢）は、Config の TobuOkisa 倍の大きさにして、TobuO 秒ぶんの尾（Trail。粒でないので低い画質でも残る）を引く
-- - 粒は組み込みの絵（煙）と Fire・PointLight だけ。画像は足さない。音は Sounds.luau の登録表にある音だけ。土煙の粒は、低い
--   画質の設定と重い端末で減らす（オーラと同じ見方 Aura.hikuiKa。OkimonoMitame.tsubuKazuOf）。撃ち続ける火矢は、低い画質の
--   設定と重い端末では炎と明かりを付けず（光る矢と尾だけ）、着いた所の火は 1 本おきにする
-- - 攻撃が当たった時（#568。サーバーが Model の Attribute の Atari に時刻を書く）は、模型を横へ短く揺らして元へ戻す（Config の
--   MatoYure 節）。動かす部品は Heartbeat が基の位置から書き直すので、揺れるのは止めた部品だけ
-- - 確かめる用に、workspace.OkimonoEgaku の Attribute に、足した部品の数（Buhin）・そのうち動かす部品の数（Ugoku）・一度きりの
--   動きを出した回数（Ichido）・守っている間に放した発の数（Utsu）と着いた発の数（Chakudan）を書く。置物ごとの Model にも
--   Mitame・Jotai・Buhin・Ugoku を書く
-- - 確かめる用に、置物ごとの Model に、時刻（サーバーの時計 workspace:GetServerTimeNow()）を書く: 組んだ時（KumuT。見た目を
--   Okure だけ待って替える櫓は、崩れた姿を組んだ時）、一度きりの動きを始めた時（IchidoHajimeT。状態の変わり目を見た時）、
--   働いた時に向きを変え終えた時（MukiOwariT）と変え始めの向きのずれ（MukiKara。度）、一度きりの飛ぶ物が着いた時（ChakuT）。
--   #345 の確認で、投石機の ChakuT と櫓の KumuT の差（0 のはず）と、MukiOwariT − IchidoHajimeT（MukiByo）を読む
-- - 重さの記録（#317。計算は ReplicatedStorage.Shared.Omosa）。組む 1 回（egaku）と動かす 1 回（Heartbeat の 1 回）の os.clock の
--   差と組んだ部品の数を、workspace.OkimonoEgaku の Attribute（OmosaKumu…・OmosaUgoku…。名前は Omosa.attributesOf）に書く。
--   組むほうは数を書く時（kazoeru）に、動かすほうは最大が変わった時と Config.Omosa.KakuByo 秒ごとに書く
-- - 組むのは待ち行列（ReplicatedStorage.Shared.KumuMachi）に並べ、Heartbeat の 1 回に Config.Omosa.OkimonoKumu 個まで組む
--   （#317 の PM判断 2026-12-06。拠点をまとめて取って兵器がいくつも同じ時に出ても、1 フレームに組む重さを 1 つぶんにする。
--   置物の種類・ステージで分けない）。組むまでは前の姿のまま。一度きりの動きは、組んだ時ではなく状態の変わり目を見た時
--   から数える（櫓が崩れる時刻・門が開く時刻とずれない）。まだ一度も組んでいない置物は、撃ち続ける動きも組むまで待つ。
--   組む前に消えた置物は行列から外す

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Aura = require(ReplicatedStorage.Shared.Aura)
local Config = require(ReplicatedStorage.Shared.Config)
local KumuMachi = require(ReplicatedStorage.Shared.KumuMachi)
local OkimonoMitame = require(ReplicatedStorage.Shared.OkimonoMitame)
local Omosa = require(ReplicatedStorage.Shared.Omosa)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local MonEgakuController = require(script.Parent.MonEgakuController)

local OkimonoEgakuController = {}

local KEMURI = "rbxasset://textures/particles/smoke_main.dds"
local KEMURI_IRO = Color3.fromRGB(150, 138, 120)

type Ugoku = { part: BasePart, fushi: OkimonoMitame.Fushi, moto: CFrame }
type Tobu = { part: BasePart, hajime: number, owari: number, kara: Vector3, saki: Vector3 }
-- 門の前まで進んで打つ動き（#312）
type Susumu = {
	teigi: OkimonoMitame.Susumu,
	shurui: OkimonoMitame.Teigi,
	jikoku: OkimonoMitame.SusumuJikoku,
	-- 置物から狙う先までの水平の距離と、置いた場所・向き
	kyori: number,
	moto: CFrame,
	-- 打った数と、最後に足もとの土煙を出した時の進んだ距離
	utsuDashita: number,
	kemuriMae: number,
}
type Ichido = {
	-- 始めた時刻（os.clock）と、全部の長さ（秒）
	at: number,
	nagasa: number,
	teigi: OkimonoMitame.Ichido,
	-- 出した飛ぶ物の数と、出した土煙の数
	tobuDashita: number,
	kemuriDashita: number,
	tobu: { Tobu },
	susumu: Susumu?,
	mawasu: Mawasu?,
}
-- 働いた時に向きを変える動き（#345）。moto は狙う先を向いた場所・向き、kara は始めの向きのずれ（度）、byo は変える秒、
-- owatta は向き終えた時刻を書いたか
type Mawasu = { moto: CFrame, kara: number, byo: number, owatta: boolean }
-- 守っている間に撃ち続ける動き（#345）
type UtsuTobu = { part: BasePart, bango: number, hanatsu: number, tsuku: number, kara: Vector3, saki: Vector3 }
type Utsu = {
	teigi: OkimonoMitame.Utsu,
	shurui: string,
	-- 兵器が出た時刻（サーバーの時計）・1 発目の秒・間隔・発ごとの散らばり（サーバーの Attribute）。着く所の中心は、発ごとに
	-- Attribute の UtsuMato から読む
	at: number,
	hajime: number,
	kankaku: number,
	chirashi: number,
	-- この画面で数え終えた発の数と、守っている間が終わった時（出てからの秒。まだなら nil）
	dashita: number,
	owari: number?,
	tobu: { UtsuTobu },
	-- 放した後の部品（腕の石）を隠しているか
	kakushita: boolean,
}
type Okimono = {
	model: Model,
	-- 最後に見た状態（変わり目の判断）と、今描いている状態
	mita: string?,
	egaita: string?,
	e: Model?,
	base: CFrame,
	katachi: OkimonoMitame.Katachi?,
	ugoku: { Ugoku },
	buhinKazu: number,
	ichido: Ichido?,
	-- 見た目を替えるのを待っている状態と、替える時刻（Config の Okure）
	machi: string?,
	machiAt: number,
	-- 模型が前へ転がった距離（車輪の節が見る）と、頭上の帯の元のずれ（初めて動かす時に覚える）
	korogari: number,
	obi: Vector3?,
	utsu: Utsu?,
	-- いちばん新しく放した発の着く所へ向けた、模型の正面の yaw（度。#345。まだ放していなければ nil で、UtsuSaki を向く）
	utsuMuki: number?,
	conns: { RBXScriptConnection },
}

local okimonoOf: { [Model]: Okimono } = {}
local folder: Folder? = nil
local ichidoKaisu = 0
local utsuKaisu = 0
local chakudanKaisu = 0
local heartbeat: RBXScriptConnection? = nil
local step: (dt: number) -> ()
-- 重さの記録（#317）。組む 1 回と動かす 1 回をそれぞれ 1 フレームとして記録する
local kumuOmosa = Omosa.atarashii()
local ugokuOmosa = Omosa.atarashii()
local ugokuKaku = 0
-- 組むのを待っている置物（#317）
local kumuMachi: KumuMachi.Machi<Okimono> = KumuMachi.atarashii()

local function folderOf(): Folder
	local found = folder
	if found and found.Parent then
		return found
	end
	local made = Instance.new("Folder")
	made.Name = OkimonoMitame.EGAKU_FOLDER
	made.Parent = workspace
	folder = made
	return made
end

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- 重さの記録を Attribute に書く（#317）
local function omosaWoKaku(oya: Instance)
	for name, value in Omosa.attributesOf(kumuOmosa, "OmosaKumu") do
		oya:SetAttribute(name, value)
	end
	for name, value in Omosa.attributesOf(ugokuOmosa, "OmosaUgoku") do
		oya:SetAttribute(name, value)
	end
end

-- 確認用の数を書き、動かす物がある間だけ Heartbeat をつなぐ
local function kazoeru()
	local buhin, ugoku = 0, 0
	local iru = false
	for _, okimono in okimonoOf do
		buhin += okimono.buhinKazu
		ugoku += #okimono.ugoku
		local katachi = okimono.katachi
		if okimono.ichido or okimono.machi or okimono.utsu or (katachi and katachi.ugoku and #okimono.ugoku > 0) then
			iru = true
		end
	end
	if KumuMachi.kazu(kumuMachi) > 0 then
		iru = true
	end
	local oya = folderOf()
	oya:SetAttribute(OkimonoMitame.BUHIN_ATTRIBUTE, buhin)
	oya:SetAttribute(OkimonoMitame.UGOKU_ATTRIBUTE, ugoku)
	oya:SetAttribute(OkimonoMitame.ICHIDO_ATTRIBUTE, ichidoKaisu)
	omosaWoKaku(oya)
	local current = heartbeat
	if iru and not current then
		heartbeat = RunService.Heartbeat:Connect(function(dt: number)
			step(dt)
		end)
	elseif not iru and current then
		current:Disconnect()
		heartbeat = nil
	end
end

-- 当たり・接触・空間クエリなしの止めた部品
local function buhinWoTsukuru(shape: string?, size: Vector3, color: { number }, material: string): BasePart
	local part: BasePart
	if shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local made = Instance.new("Part")
		if shape == "Cylinder" then
			made.Shape = Enum.PartType.Cylinder
		elseif shape == "Ball" then
			made.Shape = Enum.PartType.Ball
		end
		part = made
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = iroOf(color)
	-- 素材の名前は、形の表の検査（OkimonoMitame.spec.luau）が Roblox にある名前だけに固定する
	part.Material = (Enum.Material :: any)[material]
	return part
end

local function hiWoTsukeru(part: BasePart, okisa: number)
	local hi = Instance.new("Fire")
	hi.Size = 3 * okisa
	hi.Heat = 6
	hi.Parent = part
	local akari = Instance.new("PointLight")
	akari.Color = Color3.fromRGB(255, 150, 70)
	akari.Range = 14 * okisa
	akari.Brightness = 1.2
	akari.Shadows = false
	akari.Parent = part
end

-- 粒を少ないほうの数にするか（重い端末か、画質の設定が低い。オーラと同じ見方 Aura.hikuiKa）
local function hikuiKa(): boolean
	local ok, gashitsu = pcall(function(): number
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return Aura.hikuiKa(Ui.isOmoiTanmatsu(), if ok then gashitsu else 0)
end

-- 飛ぶ物の後ろに尾（Trail）を付ける。nagasa は尾の長さ（秒）、haba は幅（スタッド）
local function oWoTsukeru(part: BasePart, nagasa: number, haba: number, iro: { number })
	local ue = Instance.new("Attachment")
	ue.Position = Vector3.new(0, haba / 2, 0)
	ue.Parent = part
	local shita = Instance.new("Attachment")
	shita.Position = Vector3.new(0, -haba / 2, 0)
	shita.Parent = part
	local o = Instance.new("Trail")
	o.Attachment0 = ue
	o.Attachment1 = shita
	o.Lifetime = nagasa
	o.FaceCamera = true
	o.LightEmission = 0.3
	o.Color = ColorSequence.new(iroOf(iro))
	o.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	o.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
	o.Parent = part
end

-- 飛ぶ物の部品を作る（Config の TobuOkisa 倍の大きさ。TobuO が 0 より大きければ尾を引く）。hi は炎と明かりを付けるか
local function tobuWoTsukuru(teigi: OkimonoMitame.Tobu, ugoki: Config.OkimonoMitameUgoki, hi: boolean): BasePart
	local okisa = if ugoki.TobuOkisa > 0 then ugoki.TobuOkisa else 1
	local size = Vector3.new(teigi.size[1], teigi.size[2], teigi.size[3]) * okisa
	local part = buhinWoTsukuru(teigi.shape, size, teigi.color, teigi.material)
	part.Name = "Tobu"
	if hi then
		hiWoTsukeru(part, 0.6)
	end
	if ugoki.TobuO > 0 then
		-- 尾の幅は、進む向き（部品の Z）に直角の太さ。細い矢は 0.6 まで太らせる
		oWoTsukeru(part, ugoki.TobuO, math.max(math.min(size.X, size.Y) * 0.8, 0.6), teigi.o or teigi.color)
	end
	return part
end

-- 飛ぶ物を、出る所 kara から着く所 saki への弧（高さ takasa）の割合 p の所へ、進む向きへ向けて置く
local function tobuWoOku(part: BasePart, p: number, takasa: number, kara: Vector3, saki: Vector3)
	local x, y, z = OkimonoMitame.tobuIchiOf(p, takasa, kara.X, kara.Y, kara.Z, saki.X, saki.Y, saki.Z)
	local sx, sy, sz = OkimonoMitame.tobuIchiOf(p + 0.02, takasa, kara.X, kara.Y, kara.Z, saki.X, saki.Y, saki.Z)
	local ichi, tsugi = Vector3.new(x, y, z), Vector3.new(sx, sy, sz)
	part.CFrame = if (tsugi - ichi).Magnitude > 0.001 then CFrame.lookAt(ichi, tsugi) else CFrame.new(ichi)
end

-- 部品の局所の CFrame（城の組み立てと同じ順。Iga2ShinShiroKumitate.luau）
local function kyokushoOf(buhin: OkimonoMitame.Buhin): CFrame
	return CFrame.new(buhin.x, buhin.y, buhin.z)
		* CFrame.Angles(0, math.rad(buhin.yaw), 0)
		* CFrame.Angles(math.rad(buhin.pitch or 0), 0, math.rad(buhin.roll or 0))
end

-- 節の値 atai を掛けた、部品の局所の CFrame
local function fushiOf(fushi: OkimonoMitame.Fushi, atai: number, moto: CFrame): CFrame
	if fushi.shurui == "SuberuZ" then
		return CFrame.new(0, 0, atai) * moto
	elseif fushi.shurui == "SuberuY" then
		return CFrame.new(0, atai, 0) * moto
	end
	local jiku = CFrame.new(fushi.x, fushi.y, fushi.z)
	local mawasu = if fushi.shurui == "MawasuX"
		then CFrame.Angles(math.rad(atai), 0, 0)
		else CFrame.Angles(0, math.rad(atai), 0)
	return jiku * mawasu * jiku:Inverse() * moto
end

-- 土煙を 1 回だけ散らす（部品を親に付けて 1 コマ待ってから Emit）。粒の数は、低い画質の設定と重い端末で減らす
local function kemuriWoDasu(ichi: Vector3, motoKazu: number, okisa: number)
	local kazu = OkimonoMitame.tsubuKazuOf(motoKazu, hikuiKa())
	local moto = Instance.new("Part")
	moto.Name = "Kemuri"
	moto.Anchored = true
	moto.CanCollide = false
	moto.CanTouch = false
	moto.CanQuery = false
	moto.Transparency = 1
	moto.Size = Vector3.new(1, 1, 1)
	moto.CFrame = CFrame.new(ichi)
	local tsubu = Instance.new("ParticleEmitter")
	tsubu.Texture = KEMURI
	tsubu.Enabled = false
	tsubu.Rate = 0
	tsubu.Lifetime = NumberRange.new(0.8, 1.6)
	tsubu.Speed = NumberRange.new(okisa, okisa * 3)
	tsubu.SpreadAngle = Vector2.new(180, 180)
	tsubu.Acceleration = Vector3.new(0, 2, 0)
	tsubu.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, okisa), NumberSequenceKeypoint.new(1, okisa * 2.4) })
	tsubu.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	tsubu.Color = ColorSequence.new(KEMURI_IRO)
	tsubu.Rotation = NumberRange.new(0, 360)
	tsubu.Parent = moto
	moto.Parent = folderOf()
	task.delay(0.05, function()
		if tsubu.Parent then
			tsubu:Emit(kazu)
		end
	end)
	Debris:AddItem(moto, 3)
end

local function ichidoWoKesu(okimono: Okimono)
	local ichido = okimono.ichido
	okimono.ichido = nil
	if ichido then
		for _, tobu in ichido.tobu do
			tobu.part:Destroy()
		end
	end
end

local function kesu(okimono: Okimono)
	ichidoWoKesu(okimono)
	local e = okimono.e
	okimono.e = nil
	if e then
		e:Destroy()
	end
	okimono.katachi = nil
	okimono.egaita = nil
	table.clear(okimono.ugoku)
	okimono.buhinKazu = 0
	okimono.korogari = 0
end

-- 撃ち続ける先へ模型の正面を向ける yaw（度。#345）。発を放した後は、いちばん新しい発の着く所（muki。Okimono の utsuMuki）、
-- まだなら行の場所（サーバーの Attribute の UtsuSaki）。撃ち続けない置物は nil
local function utsuMukiOf(model: Model, muki: number?): number?
	local ichi, saki = model:GetAttribute("Ichi"), model:GetAttribute("UtsuSaki")
	if typeof(ichi) ~= "Vector3" or typeof(saki) ~= "Vector3" then
		return nil
	end
	return muki or OkimonoMitame.mukiOf(saki.X - ichi.X, saki.Z - ichi.Z)
end

-- 置物の場所と向き。サーバーの Attribute（Ichi・Muki）から。Ichi が無ければ錨の箱の底から。kamae（守っている間の姿）は、
-- 撃ち続ける先があれば、そちらを向く（#345。utsuMuki は、いちばん新しい発の着く所へ向けた yaw）
local function baseOf(model: Model, kamae: boolean?, utsuMuki: number?): CFrame?
	local ichi = model:GetAttribute("Ichi")
	if typeof(ichi) ~= "Vector3" then
		local hako = model.PrimaryPart
		if not hako then
			return nil
		end
		ichi = hako.Position - Vector3.new(0, hako.Size.Y / 2, 0)
	end
	local muki = (if kamae then utsuMukiOf(model, utsuMuki) else nil) or model:GetAttribute("Muki")
	return CFrame.new(ichi :: Vector3) * CFrame.Angles(0, math.rad(if type(muki) == "number" then muki else 0), 0)
end

-- 置物から 1 つ目の狙う先（Attribute の Nerai1）までの水平の距離（門の前まで進む動きの秒と場所を決める。サーバーの
-- HeikiService と同じ測り方）。狙う先が無ければ 0
local function neraiKyoriOf(model: Model): number
	local ichi, saki = model:GetAttribute("Ichi"), model:GetAttribute("Nerai1")
	if typeof(ichi) ~= "Vector3" or typeof(saki) ~= "Vector3" then
		return 0
	end
	return Vector3.new(saki.X - ichi.X, 0, saki.Z - ichi.Z).Magnitude
end

-- 節を今の値へ動かす。wariai は一度きりの動きの秒の割合（出していなければ nil）
local function ugokasu(okimono: Okimono, t: number, wariai: number?)
	local katachi = okimono.katachi
	if not katachi then
		return
	end
	local ugoki = OkimonoMitame.ugokiOf(okimono.model:GetAttribute("Mitame") :: string)
	-- 守っている間に撃ち続ける種類（#345）の、撃つ動きの秒（いちばん新しい撃つ動きの始めから）
	local utsu = okimono.utsu
	local utsuByo: number? = nil
	if utsu and not utsu.owari then
		local keika = workspace:GetServerTimeNow() - utsu.at
		utsuByo = OkimonoMitame.utsuUgokiByoOf(ugoki, utsu.hajime, utsu.kankaku, keika)
	end
	for _, item in okimono.ugoku do
		local atai = OkimonoMitame.fushiAtai(item.fushi, ugoki, katachi.ugoku, t, wariai, okimono.korogari, utsuByo)
		item.part.CFrame = okimono.base * fushiOf(item.fushi, atai, item.moto)
	end
end

-- 頭上の帯（サーバーの錨の箱に付いた BillboardGui）を、自分の画面でだけ zure だけずらす（模型が錨の箱から離れた時に、帯を
-- 模型の上に出す。サーバーはこのずれを書き換えない）。帯の無い置物（櫓・罠）は何もしない
local function obiWoZurasu(okimono: Okimono, zure: Vector3)
	local obi = okimono.model:FindFirstChild(OkimonoMitame.OBI)
	if not obi or not obi:IsA("BillboardGui") then
		return
	end
	local moto = okimono.obi or obi.StudsOffsetWorldSpace
	okimono.obi = moto
	obi.StudsOffsetWorldSpace = moto + zure
end

-- 模型ごと、置いた場所・向き moto の局所で、前へ mae・右へ yoko、向きのずれ muki（度）へ動かす
local function zentaiWoUgokasu(okimono: Okimono, moto: CFrame, mae: number, yoko: number, muki: number)
	local base = moto * CFrame.new(yoko, 0, -mae) * CFrame.Angles(0, math.rad(muki), 0)
	if base == okimono.base then
		return
	end
	okimono.base = base
	local e = okimono.e
	if e then
		e:PivotTo(base)
	end
	obiWoZurasu(okimono, base.Position - moto.Position)
end

-- 門の扉と門扉を、向き muki へ haba スタッド押して揺らす（自分の画面でだけ。byo 秒で戻る。MonEgakuController）。門は、
-- 置物の Attribute の NeraiMon1（狙う先の門の ID）。無ければ何もしない
local function monWoYurasu(model: Model, muki: Vector3, haba: number, byo: number)
	local id = model:GetAttribute("NeraiMon1")
	if type(id) == "string" then
		MonEgakuController.yurasu(id, muki, haba, byo)
	end
end

-- 状態 jotai の姿を組む（前の姿は消す）。形の無い状態・場所の分からない置物は何も組まない
local function egaku(okimono: Okimono, jotai: string?)
	local hajime = os.clock()
	kesu(okimono)
	local model = okimono.model
	local katachi = OkimonoMitame.katachiOf(model:GetAttribute("Mitame"), jotai)
	-- 守っている間の姿は、撃ち続ける先（あれば）を向く（#345）
	local oita = baseOf(model, katachi ~= nil and katachi.ugoku, okimono.utsuMuki)
	if not katachi or not oita then
		return
	end
	-- 門の前まで進んで打つ種類の働いた後は、門の脇へ寄せた所（#312。ほかは置いた所のまま）
	local mae, yoko = OkimonoMitame.atoIchiOf(model:GetAttribute("Mitame"), jotai, neraiKyoriOf(model))
	local base = oita * CFrame.new(yoko, 0, -mae)
	local e = Instance.new("Model")
	e.Name = model.Name
	e.WorldPivot = base
	for _, buhin in katachi.buhin do
		local part = buhinWoTsukuru(buhin.shape, Vector3.new(buhin.sx, buhin.sy, buhin.sz), buhin.color, buhin.material)
		part.Name = buhin.name
		local moto = kyokushoOf(buhin)
		part.CFrame = base * moto
		if buhin.transparency then
			part.Transparency = buhin.transparency
		end
		if buhin.honoo then
			hiWoTsukeru(part, buhin.honoo.okisa)
		elseif buhin.akari then
			local akari = Instance.new("PointLight")
			akari.Color = iroOf(buhin.akari.color)
			akari.Range = buhin.akari.range
			akari.Brightness = buhin.akari.brightness
			akari.Shadows = false
			akari.Parent = part
		end
		local fushi = katachi.fushi[buhin.group]
		if fushi then
			table.insert(okimono.ugoku, { part = part, fushi = fushi, moto = moto })
		end
		part.Parent = e
	end
	okimono.e = e
	okimono.base = base
	okimono.katachi = katachi
	okimono.egaita = jotai
	okimono.buhinKazu = #katachi.buhin
	e:SetAttribute("Mitame", model:GetAttribute("Mitame"))
	e:SetAttribute("Jotai", jotai)
	e:SetAttribute(OkimonoMitame.BUHIN_ATTRIBUTE, #katachi.buhin)
	e:SetAttribute(OkimonoMitame.UGOKU_ATTRIBUTE, #okimono.ugoku)
	-- 止まった姿（働いた後・壊れた後）の節の値を 1 度だけ書く
	ugokasu(okimono, os.clock(), nil)
	obiWoZurasu(okimono, base.Position - oita.Position)
	e.Parent = folderOf()
	-- 組んだ重さ（#317。書くのは kazoeru）
	Omosa.tasu(kumuOmosa, (os.clock() - hajime) * 1000, #katachi.buhin)
	Omosa.shimeru(kumuOmosa)
end

-- 一度きりの動きを始める（姿は ato の状態に替えてある）。at は動きの始めの時刻（os.clock。状態の変わり目を見た時か、見た目を
-- 替える時刻。組むのを待った間の分は進めた所から描く）
local function ichidoWoHajimeru(okimono: Okimono, teigi: OkimonoMitame.Teigi, at: number)
	local ichido = teigi.ichido
	if not ichido then
		return
	end
	local ugoki = OkimonoMitame.ugokiOf(teigi.shurui)
	local kyori = neraiKyoriOf(okimono.model)
	-- 門の前まで進んで打つ種類は、置いた所から進み始める（姿は寄せた所に描いてあるので、置いた所へ戻す）
	local susumu: Susumu? = nil
	local teigiSusumu = teigi.susumu
	local jikoku = OkimonoMitame.susumuJikokuOf(teigi, ugoki, kyori)
	local oita = baseOf(okimono.model)
	if teigiSusumu and jikoku and oita then
		susumu = {
			teigi = teigiSusumu,
			shurui = teigi,
			jikoku = jikoku,
			kyori = kyori,
			moto = oita,
			utsuDashita = 0,
			kemuriMae = 0,
		}
		zentaiWoUgokasu(okimono, oita, 0, 0, 0)
	end
	-- 守っている間、撃ち続ける先を向いていた種類（#345）は、その向き（いちばん新しい発の着く所か、撃ち続ける先）から始めて、
	-- 始めの向きに依らず MukiByo 秒で狙う先へ向きを変える（OkimonoMitame.mawasuOf。櫓が崩れる時刻 Okure と合う）。守っている
	-- 間の向きが無ければ、回さずに同じ秒だけ待つ
	local mawasu: Mawasu? = nil
	if not susumu and oita and ugoki.MukiByo > 0 then
		local muki = okimono.model:GetAttribute("Muki")
		local kara = OkimonoMitame.mawasuKaraOf(
			utsuMukiOf(okimono.model, okimono.utsuMuki),
			if type(muki) == "number" then muki else 0
		)
		mawasu = { moto = oita, kara = kara, byo = ugoki.MukiByo, owatta = false }
		zentaiWoUgokasu(okimono, oita, 0, 0, kara)
	end
	local e = okimono.e
	if e then
		e:SetAttribute("IchidoHajimeT", workspace:GetServerTimeNow() - (os.clock() - at))
		e:SetAttribute("MukiKara", if mawasu then math.round(mawasu.kara * 10) / 10 else nil)
	end
	okimono.ichido = {
		at = at,
		nagasa = OkimonoMitame.ichidoByoOf(teigi, ugoki, kyori),
		teigi = ichido,
		tobuDashita = 0,
		kemuriDashita = 0,
		tobu = {},
		susumu = susumu,
		mawasu = mawasu,
	}
end

--------------------------------------------------------------------------------------------------------------------
-- 守っている間に撃ち続ける動き（#345）
--------------------------------------------------------------------------------------------------------------------

local function utsuWoKesu(utsu: Utsu)
	for _, tobu in utsu.tobu do
		tobu.part:Destroy()
	end
	table.clear(utsu.tobu)
end

-- 着いた所に小さな火を byo 秒残す（火矢）
local function hiWoNokosu(ichi: Vector3, byo: number)
	local moto = Instance.new("Part")
	moto.Name = "Hi"
	moto.Anchored = true
	moto.CanCollide = false
	moto.CanTouch = false
	moto.CanQuery = false
	moto.Transparency = 1
	moto.Size = Vector3.new(1, 1, 1)
	moto.CFrame = CFrame.new(ichi)
	local hi = Instance.new("Fire")
	hi.Size = 4
	hi.Heat = 5
	hi.Parent = moto
	moto.Parent = folderOf()
	Debris:AddItem(moto, byo)
end

-- 置物の今の状態とサーバーの Attribute から、撃ち続ける動きを始める・終える。守っている間の姿（節を動かし続ける状態）で、
-- 形の表に撃つ動きがあり、Attribute がそろっていれば始める（出た時刻 UtsuAt が変わったら、出し直しとして始め直す）。
-- 守っている間が終わったら、その時の秒を覚える（放した発は着くまで飛ばし、新しい発は出さない）
local function utsuWoMiru(okimono: Okimono)
	local model = okimono.model
	local teigi = OkimonoMitame.get(model:GetAttribute("Mitame"))
	local teigiUtsu = if teigi then teigi.utsu else nil
	local katachi = if teigi then OkimonoMitame.katachiOf(teigi.shurui, okimono.mita) else nil
	local at, hajime, kankaku =
		model:GetAttribute("UtsuAt"), model:GetAttribute("UtsuHajime"), model:GetAttribute("UtsuKankaku")
	local saki, chirashi = model:GetAttribute("UtsuSaki"), model:GetAttribute("UtsuChirashi")
	local mae = okimono.utsu
	if
		teigi
		and teigiUtsu
		and katachi
		and katachi.ugoku
		and type(at) == "number"
		and type(hajime) == "number"
		and type(kankaku) == "number"
		-- 行の着弾の中心（発を放すまで模型が向く先）。着く所は、発ごとの UtsuMato から読む
		and typeof(saki) == "Vector3"
	then
		if mae and mae.at == at and not mae.owari then
			return
		end
		if mae then
			utsuWoKesu(mae)
		end
		okimono.utsu = {
			teigi = teigiUtsu,
			shurui = teigi.shurui,
			at = at,
			hajime = hajime,
			kankaku = kankaku,
			chirashi = if type(chirashi) == "number" then chirashi else 0,
			-- 後から見た画面は、過ぎた発を出し直さない
			dashita = OkimonoMitame.utsuKazuOf(hajime, kankaku, workspace:GetServerTimeNow() - at),
			owari = nil,
			tobu = {},
			kakushita = false,
		}
	elseif mae and not mae.owari then
		mae.owari = workspace:GetServerTimeNow() - mae.at
	end
end

-- 守っている間の模型の正面を、放した発の着く所 (x, z) へ向ける（自分の画面でだけ。#345 の PM判断 2026-12-06。着く所が
-- 撃つたびに変わるので、飛ぶ物が模型の正面から出るようにする）。向きは覚えておき、描き直す時と、働いた時に狙う先へ
-- 向きを変える始めに使う（utsuMukiOf）
local function utsuWoMukeru(okimono: Okimono, x: number, z: number)
	local model = okimono.model
	local ichi, muki = model:GetAttribute("Ichi"), model:GetAttribute("Muki")
	local moto = baseOf(model)
	if typeof(ichi) ~= "Vector3" or not moto then
		return
	end
	local dx, dz = x - ichi.X, z - ichi.Z
	if dx * dx + dz * dz < 1 then
		return
	end
	local saki = OkimonoMitame.mukiOf(dx, dz)
	okimono.utsuMuki = saki
	zentaiWoUgokasu(okimono, moto, 0, 0, saki - (if type(muki) == "number" then muki else 0))
end

-- 撃ち続ける動きを進める。守っている間が終わって、飛ぶ物も無くなったら false
local function utsuWoSusumeru(okimono: Okimono, utsu: Utsu): boolean
	local keika = workspace:GetServerTimeNow() - utsu.at
	local ugoki = OkimonoMitame.ugokiOf(utsu.shurui)
	local teigi = utsu.teigi
	local tobu = teigi.tobu
	local owari = utsu.owari
	local hikui = hikuiKa()
	-- 放す（守っている間が終わるまでに放す秒が来た発だけ）
	local kazu = OkimonoMitame.utsuKazuOf(utsu.hajime, utsu.kankaku, if owari then math.min(owari, keika) else keika)
	while utsu.dashita < kazu do
		local n = utsu.dashita + 1
		local hanatsu, tsuku = OkimonoMitame.utsuByoOf(ugoki, utsu.hajime, utsu.kankaku, n)
		if keika >= tsuku then
			-- 着く秒を過ぎた発（後から見た・着く所が届かなかった）は描かない
			utsu.dashita = n
			continue
		end
		-- サーバーが放す時に決めた、この発の着く所の中心（#345 の PM判断 2026-12-06）。まだ届いていなければ、次のコマで見直す
		local mx, my, mz = OkimonoMitame.utsuMatoOf(okimono.model:GetAttribute(OkimonoMitame.UTSU_MATO_ATTRIBUTE), n)
		if not mx or not my or not mz then
			break
		end
		utsu.dashita = n
		utsuKaisu += 1
		folderOf():SetAttribute(OkimonoMitame.UTSU_ATTRIBUTE, utsuKaisu)
		-- 守っている間だけ向ける（放した直後に状態が変わった発は飛ばすが、替わった後の姿は回さない）
		if owari == nil then
			utsuWoMukeru(okimono, mx, mz)
		end
		local zx, zz = OkimonoMitame.utsuZureOf(n, utsu.chirashi)
		local chushin = Vector3.new(mx + zx, my, mz + zz)
		for bango = 1, tobu.kazu do
			local kx, ky, kz, sx, sz = OkimonoMitame.tobuKaraOf(tobu, bango)
			local part = tobuWoTsukuru(tobu, ugoki, tobu.hi and not hikui)
			local kara = (okimono.base * CFrame.new(kx, ky, kz)).Position
			part.CFrame = CFrame.new(kara)
			part.Parent = folderOf()
			table.insert(utsu.tobu, {
				part = part,
				bango = bango,
				hanatsu = hanatsu,
				tsuku = tsuku,
				kara = kara,
				saki = chushin + Vector3.new(sx, tobu.sakiTakasa, sz),
			})
		end
		local oto = teigi.hanatsuOto
		if oto then
			SoundPlayer.playAt(oto, okimono.base.Position + Vector3.new(0, 6, 0))
		end
	end
	-- 放してから構え直すまで、腕の石を隠す
	local kakusu = teigi.kakusu
	local e = okimono.e
	if kakusu and e then
		local n = OkimonoMitame.utsuKazuOf(utsu.hajime, utsu.kankaku, keika)
		local hanatsu = OkimonoMitame.utsuByoOf(ugoki, utsu.hajime, utsu.kankaku, n)
		local kakushita = owari == nil and n >= 1 and keika - hanatsu < teigi.kakusuByo
		if kakushita ~= utsu.kakushita then
			utsu.kakushita = kakushita
			local part = e:FindFirstChild(kakusu)
			if part and part:IsA("BasePart") then
				part.Transparency = if kakushita then 1 else 0
			end
		end
	end
	-- 飛ぶ物を動かす。着いたら、着弾の絵を出して消す
	for index = #utsu.tobu, 1, -1 do
		local item = utsu.tobu[index]
		local nagasa = item.tsuku - item.hanatsu
		local p = if nagasa > 0 then (keika - item.hanatsu) / nagasa else 1
		if p >= 1 then
			if item.bango == 1 then
				-- 1 発に 1 回: 土煙と音
				chakudanKaisu += 1
				folderOf():SetAttribute(OkimonoMitame.CHAKUDAN_ATTRIBUTE, chakudanKaisu)
				if teigi.kemuriKazu > 0 then
					kemuriWoDasu(item.saki, teigi.kemuriKazu, teigi.kemuriOkisa)
				end
				local oto = teigi.chakudanOto
				if oto then
					SoundPlayer.playAt(oto, item.saki)
				end
			end
			if teigi.hiByo > 0 and (not hikui or item.bango % 2 == 1) then
				hiWoNokosu(item.saki, teigi.hiByo)
			end
			item.part:Destroy()
			table.remove(utsu.tobu, index)
			continue
		end
		tobuWoOku(item.part, p, ugoki.UtsuTakasa, item.kara, item.saki)
	end
	return owari == nil or #utsu.tobu > 0
end

-- サーバーの Jotai が変わった（初めて見た時も）
local function kawatta(okimono: Okimono)
	local model = okimono.model
	local teigi = OkimonoMitame.get(model:GetAttribute("Mitame"))
	local raw = model:GetAttribute("Jotai")
	local ato: string? = if type(raw) == "string" then raw else nil
	local mae = okimono.mita
	okimono.mita = ato
	okimono.machi = nil
	if teigi and OkimonoMitame.ichidoKa(teigi, mae, ato) then
		ichidoKaisu += 1
		local okure = OkimonoMitame.ugokiOf(teigi.shurui).Okure
		if okure > 0 then
			-- 前の姿のまま待ってから替える（飛んでくる物が着く時に合わせる）
			okimono.machi = ato
			okimono.machiAt = os.clock() + okure
		else
			-- 組んだフレームのうちに、一度きりの動きの始めの値（構えの姿）を書く（step。働いた後の姿が 1 コマ見えないように）
			KumuMachi.ireru(kumuMachi, okimono, ato, os.clock())
		end
	elseif ato ~= okimono.egaita or not okimono.e or KumuMachi.yoteiOf(kumuMachi, okimono) then
		KumuMachi.ireru(kumuMachi, okimono, ato, nil)
	end
	utsuWoMiru(okimono)
	kazoeru()
end

-- 狙う先（サーバーの Attribute の Nerai1・Nerai2…）
local function neraiOf(model: Model): { Vector3 }
	local result: { Vector3 } = {}
	while true do
		local ten = model:GetAttribute(`Nerai{#result + 1}`)
		if typeof(ten) ~= "Vector3" then
			break
		end
		table.insert(result, ten)
	end
	return result
end

-- 一度きりの動きを進める。終わったら false
local function ichidoWoSusumeru(okimono: Okimono, ichido: Ichido, now: number): boolean
	local zentai = now - ichido.at
	local shurui = okimono.model:GetAttribute("Mitame") :: string
	local ugoki = OkimonoMitame.ugokiOf(shurui)
	-- 門の前まで進んで打つ種類（#312）: 模型ごと動かし、節の一度きりの動き（下の t）は門の前に止まった時から数える
	local susumu = ichido.susumu
	if susumu then
		local jikoku = susumu.jikoku
		local mae, yoko, muki, korogari = OkimonoMitame.susumuIchiOf(susumu.shurui, ugoki, susumu.kyori, zentai)
		okimono.korogari = korogari
		zentaiWoUgokasu(okimono, susumu.moto, mae, yoko, muki)
		-- 進む間の足もとの土煙（後ろの車輪のあたり）
		if zentai < jikoku.tomaru and mae - susumu.kemuriMae >= susumu.teigi.kemuriKankaku then
			susumu.kemuriMae = mae
			kemuriWoDasu(
				(okimono.base * CFrame.new(0, 0.6, 4)).Position,
				susumu.teigi.kemuriKazu,
				susumu.teigi.kemuriOkisa
			)
		end
		-- 打つたびに、門の扉を揺らして音を鳴らす
		while susumu.utsuDashita < #jikoku.utsu and zentai >= jikoku.utsu[susumu.utsuDashita + 1] do
			susumu.utsuDashita += 1
			monWoYurasu(okimono.model, susumu.moto.LookVector, susumu.teigi.yureHaba, susumu.teigi.yureByo)
			local oto = ichido.teigi.oto
			if oto then
				SoundPlayer.playAt(oto, okimono.base.Position + Vector3.new(0, 4, 0))
			end
		end
	end
	-- 向きを変える種類（#345）: 撃ち続ける先の向きから狙う先の向きへ回し、節の一度きりの動きは回し終えた時から数える
	local mawasu = ichido.mawasu
	local mawashiT: number? = nil
	if mawasu then
		local muki, ato = OkimonoMitame.mawasuOf(mawasu.kara, mawasu.byo, zentai)
		zentaiWoUgokasu(okimono, mawasu.moto, 0, 0, muki)
		mawashiT = ato
		if ato >= 0 and not mawasu.owatta then
			mawasu.owatta = true
			local e = okimono.e
			if e then
				e:SetAttribute("MukiOwariT", workspace:GetServerTimeNow())
			end
		end
	end
	local t = if susumu then zentai - susumu.jikoku.tomaru else mawashiT or zentai
	local wariai = if ugoki.IchidoByo > 0 then math.clamp(t / ugoki.IchidoByo, 0, 1) else 1
	ugokasu(okimono, now, wariai)
	-- 土煙
	local kemuri = ichido.teigi.kemuri
	while t >= 0 and ichido.kemuriDashita < #kemuri and wariai >= kemuri[ichido.kemuriDashita + 1].toki do
		ichido.kemuriDashita += 1
		local item = kemuri[ichido.kemuriDashita]
		kemuriWoDasu((okimono.base * CFrame.new(item.x, item.y, item.z)).Position, item.kazu, item.okisa)
	end
	-- 飛ぶ物を出す
	local teigi = ichido.teigi.tobu
	if teigi then
		local nerai = neraiOf(okimono.model)
		while ichido.tobuDashita < teigi.kazu do
			local bango = ichido.tobuDashita + 1
			local hajime, owari = OkimonoMitame.tobuByoOf(ugoki, bango)
			if t < hajime then
				break
			end
			ichido.tobuDashita = bango
			if #nerai == 0 then
				continue
			end
			local kx, ky, kz, zx, zz = OkimonoMitame.tobuKaraOf(teigi, bango)
			local saki = nerai[(bango - 1) % #nerai + 1] + Vector3.new(zx, teigi.sakiTakasa, zz)
			local part = tobuWoTsukuru(teigi, ugoki, teigi.hi)
			local kara = (okimono.base * CFrame.new(kx, ky, kz)).Position
			part.CFrame = CFrame.new(kara)
			-- 模型ごと動く種類の飛ぶ物は、模型の下に置かない（模型と一緒に動かさない）
			part.Parent = if susumu then folderOf() else okimono.e or folderOf()
			table.insert(ichido.tobu, { part = part, hajime = hajime, owari = owari, kara = kara, saki = saki })
		end
		-- 飛ぶ物を動かす（進む向きへ向ける）。着いたら消す
		for index = #ichido.tobu, 1, -1 do
			local tobu = ichido.tobu[index]
			local nagasa = tobu.owari - tobu.hajime
			local p = if nagasa > 0 then (t - tobu.hajime) / nagasa else 1
			if p >= 1 then
				if teigi.chakudan then
					kemuriWoDasu(tobu.saki, 24, 6)
				end
				local e = okimono.e
				if e then
					e:SetAttribute("ChakuT", workspace:GetServerTimeNow())
				end
				tobu.part:Destroy()
				table.remove(ichido.tobu, index)
				continue
			end
			tobuWoOku(tobu.part, p, ugoki.TobuTakasa, tobu.kara, tobu.saki)
		end
	end
	return zentai < ichido.nagasa or #ichido.tobu > 0
end

-- 見た目を替える時刻（Okure）が来た置物を、組む行列へ入れる。一度きりの動きは、その時刻から数える
local function machiWoIreru()
	local now = os.clock()
	for _, okimono in okimonoOf do
		local machi = okimono.machi
		if machi and now >= okimono.machiAt then
			okimono.machi = nil
			KumuMachi.ireru(kumuMachi, okimono, machi, okimono.machiAt)
		end
	end
end

-- 待っている置物を、入れた順に Config.Omosa.OkimonoKumu 個まで組む（#317）。組んだら true
local function machiWoKumu(): boolean
	local kunda = 0
	while kunda < Config.Omosa.OkimonoKumu do
		local okimono, yotei = KumuMachi.dasu(kumuMachi)
		if not okimono or not yotei then
			break
		end
		-- 外した置物は組まない（数えない）
		if okimonoOf[okimono.model] ~= okimono then
			continue
		end
		kunda += 1
		egaku(okimono, yotei.jotai)
		local e = okimono.e
		if e then
			e:SetAttribute("KumuT", workspace:GetServerTimeNow())
		end
		local at = yotei.ichidoAt
		local teigi = OkimonoMitame.get(okimono.model:GetAttribute("Mitame"))
		if at and teigi then
			ichidoWoHajimeru(okimono, teigi, at)
		end
	end
	return kunda > 0
end

step = function(_dt: number)
	-- 組む重さは egaku が組む 1 回ごとに記録する（動かす重さには入れない）
	machiWoIreru()
	local owatta = machiWoKumu()
	local now = os.clock()
	for _, okimono in okimonoOf do
		local utsu = okimono.utsu
		-- まだ一度も組んでいない置物（組むのを待っている）は、撃ち続ける動きも組むまで待つ（飛ぶ物の出る所が模型から決まる）
		local kumitate = okimono.e ~= nil or not KumuMachi.yoteiOf(kumuMachi, okimono)
		if utsu and kumitate and not utsuWoSusumeru(okimono, utsu) then
			okimono.utsu = nil
			owatta = true
		end
		local ichido = okimono.ichido
		if ichido then
			if not ichidoWoSusumeru(okimono, ichido, now) then
				ichidoWoKesu(okimono)
				-- 働き終えた静かな姿の値へ戻す
				ugokasu(okimono, now, nil)
				owatta = true
			end
		else
			local katachi = okimono.katachi
			if katachi and katachi.ugoku and #okimono.ugoku > 0 then
				ugokasu(okimono, now, nil)
			end
		end
	end
	if owatta then
		kazoeru()
	end
	-- 動かした重さ（#317）
	Omosa.tasu(ugokuOmosa, (os.clock() - now) * 1000, 0)
	local _, saidai = Omosa.shimeru(ugokuOmosa)
	if saidai or os.clock() >= ugokuKaku then
		ugokuKaku = os.clock() + Config.Omosa.KakuByo
		omosaWoKaku(folderOf())
	end
end

local function hazusu(model: Model)
	local okimono = okimonoOf[model]
	if not okimono then
		return
	end
	okimonoOf[model] = nil
	KumuMachi.nozoku(kumuMachi, okimono)
	for _, conn in okimono.conns do
		conn:Disconnect()
	end
	local utsu = okimono.utsu
	okimono.utsu = nil
	if utsu then
		utsuWoKesu(utsu)
	end
	kesu(okimono)
	kazoeru()
end

-- 当たった模型を、横へ短く揺らして元へ戻す（#568）。揺れている間に描き直し・動かしがあれば、そちらに任せて止める
local yureKaisu = 0
local function yurasu(okimono: Okimono)
	local e = okimono.e
	if not e then
		return
	end
	yureKaisu += 1
	folderOf():SetAttribute("Yure", yureKaisu)
	local base = okimono.base
	local yure = Config.MatoYure
	task.spawn(function()
		for i = 1, yure.Kaisu do
			if okimono.e ~= e or okimono.base ~= base or not e.Parent then
				return
			end
			local haba = yure.Haba * (1 - (i - 1) / yure.Kaisu) * (if i % 2 == 1 then 1 else -1)
			e:PivotTo(base * CFrame.new(haba, 0, 0))
			task.wait(yure.Kankaku)
		end
		if okimono.e == e and okimono.base == base and e.Parent then
			e:PivotTo(base)
		end
	end)
end

local function tsukeru(child: Instance)
	if not child:IsA("Model") or okimonoOf[child] then
		return
	end
	local okimono: Okimono = {
		model = child,
		mita = nil,
		egaita = nil,
		e = nil,
		base = CFrame.new(),
		katachi = nil,
		ugoku = {},
		buhinKazu = 0,
		ichido = nil,
		machi = nil,
		machiAt = 0,
		korogari = 0,
		obi = nil,
		utsu = nil,
		conns = {},
	}
	okimonoOf[child] = okimono
	table.insert(
		okimono.conns,
		child:GetAttributeChangedSignal("Jotai"):Connect(function()
			kawatta(okimono)
		end)
	)
	-- 見た目の種類・場所・撃ち続ける先が後から届いた時は、今の状態を描き直す（変わり目とは数えない）
	for _, name in { "Mitame", "Ichi", "UtsuSaki" } do
		table.insert(
			okimono.conns,
			child:GetAttributeChangedSignal(name):Connect(function()
				-- 組むのを待っていればその状態、見た目を替えるのを待っている間（Okure）は今の姿の状態で描き直す
				local yotei = KumuMachi.yoteiOf(kumuMachi, okimono)
				local jotai = if yotei
					then yotei.jotai
					elseif okimono.machi and okimono.egaita then okimono.egaita
					else okimono.mita
				KumuMachi.ireru(kumuMachi, okimono, jotai, nil)
				utsuWoMiru(okimono)
				kazoeru()
			end)
		)
	end
	table.insert(
		okimono.conns,
		child:GetAttributeChangedSignal("Atari"):Connect(function()
			yurasu(okimono)
		end)
	)
	-- 兵器が出た時刻（出し直しのたびに変わる。#345）と、撃つ間隔が届いた時は、撃ち続ける動きを始め直す
	for _, name in { "UtsuAt", "UtsuHajime", "UtsuKankaku" } do
		table.insert(
			okimono.conns,
			child:GetAttributeChangedSignal(name):Connect(function()
				utsuWoMiru(okimono)
				kazoeru()
			end)
		)
	end
	kawatta(okimono)
end

local function miharu(oya: Instance)
	if not oya:IsA("Folder") or not table.find(OkimonoMitame.FOLDERS, oya.Name) then
		return
	end
	oya.ChildAdded:Connect(tsukeru)
	oya.ChildRemoved:Connect(function(child: Instance)
		if child:IsA("Model") then
			hazusu(child)
		end
	end)
	for _, child in oya:GetChildren() do
		tsukeru(child)
	end
end

function OkimonoEgakuController.start()
	-- Config の節を読めることを先に確かめる（無い種類は OkimonoMitame.ugokiOf が 0 を返す）
	assert(Config.OkimonoMitame, "Config.OkimonoMitame が無い")
	workspace.ChildAdded:Connect(miharu)
	for _, child in workspace:GetChildren() do
		miharu(child)
	end
end

return OkimonoEgakuController
