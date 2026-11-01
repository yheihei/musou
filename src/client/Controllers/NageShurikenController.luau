--!strict
-- 投げた手裏剣の見た目（#49 の PM判断 2026-10-30 15:45 の3「投射の表示」）。判定に見た目 Shuriken（Config.luau の判定の
-- Mitame。手裏剣セットの3段目・5段目・C5・C6 の直線）がある判定1つにつき、武器の手裏剣のモデルを1枚写して、自分の画面で飛ばす。
-- 前はサーバーが判定の時刻に写して飛ばしていたが、クライアントには複製の遅れの分だけ後に、体から離れた所から見え始めた
-- （docs/jin-kogeki.md の「クライアントでの見え方」）。今はサーバーは描かず（Combat/Vfx.mitame は描かずに true を返し、
-- 仮エフェクトも出させない）、ここがサーバーの時間軸（GetServerTimeNow）で描く。判定と命中はサーバーだけが決め、ここは見た目だけ。
-- 新しい Remote は使わず、プレイヤーのキャラクターの行動の Attribute（Action・ActionStep・ActionDuration・ActionStartedAt）を読む。
-- 投げる時刻と様子の決め方は ReplicatedStorage.Shared.ShurikenMitame。
--
-- - 自分とほかのプレイヤーのキャラクターを Heartbeat の接続1つで見回り、ActionStartedAt が変わったら（初めて見たキャラクターは
--   今の行動を）、サーバーと同じく攻撃の速さで伸び縮みさせたタイムライン（KogekiYotei.of）から投げる手裏剣の予定を引く
-- - 投げる時刻（行動を始めた時刻 + 判定の時刻。サーバーの時刻）になったら、そのときのキャラクターの HumanoidRootPart の位置から、
--   体の正面を判定の Yaw だけ右へ回した向きへ飛ばす（サーバーの判定と同じ原点と向きの決め方。HitShape.rotate）。
--   サーバーは地上の攻撃の段の向きを段の始めの向きの範囲に収めるが（KogekiHosei.hitYaw）、ここは体の向きのまま
-- - 投げた後に知った手裏剣（行動が判定の時刻より遅れて届いた）は、手元から飛ばし直さず、投げてからの秒の位置と回転から出す。
--   知ったときに飛び終えていた手裏剣は出さない。投げる時刻の後のコマで出すときも、そのコマの秒の位置から出す
-- - サーバーは判定の時刻までに行動が変わっていたら判定を出さない。ここも、変わった時刻（新しい ActionStartedAt）が投げる時刻より
--   前なら出さない。後なら（サーバーは投げた）変わった後に知っても出し、飛んでいる手裏剣も消さない。投げる時刻より前に変わった
--   ことを複製の遅れで後から知ったときは、先に出していた手裏剣を消す（サーバーは投げていない。ShurikenMitame.nagetaOf）
-- - 体の無いキャラクターと倒れた体（Health が 0）からは投げない（サーバーの判定も出ない）
-- - 見た目は前のサーバーの描き方と同じ。ShurikenMitame.OKISA 倍にして刃を水平に寝かせ、縦の軸の周りに回しながら、判定の速さで
--   直線の端まで飛ばし、端に着いたら消す。当たっても壁でも止めない。部品は固定し、当たり判定・接触・空間クエリ（カメラの寄りを
--   含む）・影から外す。Heartbeat が止まっても残りの飛ぶ秒で消えるよう Debris にも渡す
-- - 確かめる用に、手裏剣は workspace の Folder の ShurikenMitame（自分の画面にだけある）に NageShuriken の名前で置き、
--   Attribute に、投げた人（Nagete。キャラクターの名前）・技（Waza。「Attack 3」の形）・行動を始めた時刻（Hajime）・投げる時刻
--   （Hassha）・出したときの投げてからの秒（Keika）と前への距離（Kyori）・投げた後に知ったか（Okurete）・向きの角度（Yaw）を書く。
--   Folder の Attribute には、出した数（Kaisu。最後に書く）と、そのうち投げた後に知った数（Okurete）、知ったときに飛び終えていて
--   出さなかった数（Owatte）、投げる時刻の前に行動が変わったか体が無いか倒れていて出さなかった数（Yameta）、出した後で
--   サーバーが投げていないと分かって消した数（Torikeshi）を書く
-- - 派手な版（#49 の PM判断 2026-10-30 23:32。値は Config.luau の HibanaHade 節の Zanko、決め方は HibanaHade.luau）では、
--   飛ぶ手裏剣の後ろに、飛ぶ向きの分かる短い残光（カメラへ向けた Beam。手裏剣の側が太く明るく、後ろの端で細く透明）を引く。
--   長さは投げた所より後ろへ延ばさず（HibanaHade.zankoOf）、締めの判定の手裏剣（C5 の3回目の8方向。HibanaHade.shimeOf）は金で
--   長くする。workspace の Attribute の KisekiHade が false なら引かない（今までの見た目）。決めるのは投げるとき。
--   残光は手裏剣の Model の中の Zanko の Part（見えない台。回さずに手裏剣の位置と飛ぶ向きへ置く）の2つの Attachment をつなぐ。
--   手裏剣の Attribute に残光の長さの上限（Zanko。引かなければ 0）と締めか（Shime）を、Folder の Attribute に残光を引いた数
--   （Zanko）とそのうち締めの数（ZankoShime）を書く（Kaisu より前）。見た目の値で、画面で確かめた値ではない
-- - 上忍と首領の型の手裏剣（#108）。個体（workspace.JoninKotai の子）の Attribute の KataNageAt（JoninKotaiService が型の始めに書き、
--   型をやめたら消す）を見張り、その時刻に右手の関節の位置から判定の直線の端へ飛ばす（ShurikenMitame.kataMichiOf。壁に遮られる
--   型は壁の手前の端まで）。手裏剣の Attribute の Waza は「Kata」で、Folder の Attribute の Kata に出した数を書く（Kaisu より前）。
--   サーバーが投げなかったと知らせたら（KataNageYameta に投げるはずだった時刻）、待っていれば出さず、描いていれば消す（Torikeshi）

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Buki = require(ReplicatedStorage.Shared.Buki)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local HibanaHade = require(ReplicatedStorage.Shared.HibanaHade)
local Appearance = require(ReplicatedStorage.Shared.Appearance)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local Kiseki = require(ReplicatedStorage.Shared.Kiseki)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)

local NageShurikenController = {}

-- 写す武器のモデルの ID、写したモデルの名前、置く Folder の名前
local SHURIKEN_BUKI = "Shuriken"
local DOKU_BUKI = "DokuShuriken"
local SHURIKEN_NAME = "NageShuriken"
local FOLDER_NAME = "ShurikenMitame"
-- 個体を置くフォルダ（JoninKotaiService.FOLDER）
local KOTAI_FOLDER = "JoninKotai"
-- 刃を水平に寝かせる回転。武器の手裏剣のモデルは刃が Y と Z の面に並び、薄い向きが X なので、X を上へ向ける
local SHURIKEN_FLAT = CFrame.Angles(0, 0, math.rad(90))
-- 残光（派手な版）の台の Part と、手裏剣の側と後ろの端の Attachment の名前
local ZANKO_NAME = "Zanko"
local ZANKO_SAKI = "ZankoSaki"
local ZANKO_ATO = "ZankoAto"

-- 投げる時刻を待っている手裏剣
type Machi = {
	character: Model,
	waza: string,
	hajime: number,
	yotei: ShurikenMitame.Yotei,
	-- 投げた後に知ったか
	okurete: boolean,
	-- 締めの判定の手裏剣か（派手な版の残光を金で長くする）
	shime: boolean,
	-- 写す武器のモデルの ID
	buki: string,
}

-- 飛んでいる手裏剣
type Tobi = {
	character: Model,
	hajime: number,
	hassha: number,
	model: Model,
	-- 直線の端まで飛び終える秒
	seconds: number,
	place: (t: number) -> (),
}

-- 写して大きさを合わせた手裏剣（1回だけ作り、投げるたびに写す）
local genkei: { [string]: Model } = {}
local container: Folder? = nil
-- キャラクターごとの、最後に読んだ ActionStartedAt
local lastHajime: { [Model]: number } = {}
local machi: { Machi } = {}
local tobi: { Tobi } = {}
local kazu: { [string]: number } =
	{ Kaisu = 0, Okurete = 0, Owatte = 0, Yameta = 0, Torikeshi = 0, Zanko = 0, ZankoShime = 0, Kata = 0 }
-- 手裏剣を投げる型を出している個体と、投げるサーバーの時刻（#108）
local kataMachi: { [Model]: number } = {}

local function folderOf(): Folder
	local folder = container
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	for name, value in kazu do
		created:SetAttribute(name, value)
	end
	created.Parent = workspace
	container = created
	return created
end

-- 数を1つ足して Folder に書く。出した数（Kaisu）を足すときは、ほかの数の後に書く
local function count(name: string)
	kazu[name] += 1
	folderOf():SetAttribute(name, kazu[name])
end

-- 写す元の手裏剣。武器の手裏剣のモデル（ReplicatedStorage.Weapons）を写して ShurikenMitame.OKISA 倍にし、部品を固定して
-- 当たり判定・接触・空間クエリ・影から外したもの。写すモデルが無ければ nil
local function genkeiOf(bukiId: string): Model?
	local cached = genkei[bukiId]
	if cached then
		return cached
	end
	local folder = ReplicatedStorage:FindFirstChild(Buki.FOLDER)
	local template = folder and folder:FindFirstChild(bukiId)
	local handle = template and template:FindFirstChild(Buki.HANDLE)
	if not template or not template:IsA("Model") or not handle or not handle:IsA("BasePart") then
		return nil
	end
	local model = template:Clone()
	model.Name = SHURIKEN_NAME
	model.PrimaryPart = model:FindFirstChild(Buki.HANDLE) :: BasePart
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
		elseif descendant:IsA("ParticleEmitter") then
			-- 持っている武器の滴り（DokuShuriken）は、たくさん飛ぶ手裏剣には付けない
			descendant.Enabled = false
		end
	end
	model:ScaleTo(ShurikenMitame.OKISA)
	genkei[bukiId] = model
	return model
end

-- キャラクターの ID。見た目を当てた後はキャラクターの Attribute に、その前は Player の Attribute にある
local function characterIdOf(character: Model, player: Player): string
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- 派手な版の残光を手裏剣の Model の中に作る。台の Part は見えず、固定して当たり判定・接触・空間クエリ・影から外す。
-- 台と、後ろの端の Attachment を返す（台は手裏剣の位置に、後ろの端は台の後ろへ置き直す）
local function zankoOf(model: Model, shime: boolean, doku: boolean): (BasePart, Attachment)
	local def = Config.HibanaHade.Zanko
	local dai = Instance.new("Part")
	dai.Name = ZANKO_NAME
	dai.Size = Vector3.one * 0.2
	dai.Transparency = 1
	dai.Anchored = true
	dai.CanCollide = false
	dai.CanQuery = false
	dai.CanTouch = false
	dai.CastShadow = false
	local saki = Instance.new("Attachment")
	saki.Name = ZANKO_SAKI
	saki.Parent = dai
	local ato = Instance.new("Attachment")
	ato.Name = ZANKO_ATO
	ato.Parent = dai
	local iro = if shime then def.ShimeIro else def.Iro
	if doku then
		iro = if shime then Config.HibanaHade.Doku.ZankoShimeIro else Config.HibanaHade.Doku.ZankoIro
	end
	local beam = Instance.new("Beam")
	beam.Attachment0 = saki
	beam.Attachment1 = ato
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Width0 = def.Haba
	beam.Width1 = 0
	beam.Color = ColorSequence.new(Color3.fromRGB(iro[1], iro[2], iro[3]))
	beam.Transparency = NumberSequence.new(def.Toumei, 1)
	beam.LightEmission = def.Hikari
	beam.LightInfluence = 0
	beam.Parent = dai
	dai.Parent = model
	return dai, ato
end

-- 手裏剣を1枚飛ばす引数
type TobasuArgs = {
	character: Model,
	source: Model,
	-- 投げる位置と飛ぶ向き（単位ベクトル）
	position: Vector3,
	forward: Vector3,
	length: number,
	speed: number,
	hajime: number,
	hassha: number,
	-- 投げてから経った秒（投げる前は負）
	keika: number,
	shime: boolean,
	doku: boolean,
}

-- 手裏剣を写して、投げてからの秒の所へ置き、飛んでいる手裏剣に加える。写した手裏剣と、残光を引いたかを返す
local function tobasu(args: TobasuArgs): (Model, boolean)
	local keika = math.max(args.keika, 0)
	local model = args.source:Clone()
	local position, forward = args.position, args.forward
	local facing = CFrame.lookAt(position, position + forward)
	local length, speed = args.length, args.speed
	-- 派手な版なら、飛ぶ向きの分かる短い残光を引く（投げるときに決める）
	local zankoNagasa = 0
	local dai: BasePart?, ato: Attachment? = nil, nil
	if HibanaHade.hadeOf(workspace:GetAttribute(HibanaHade.ATTRIBUTE)) then
		local def = Config.HibanaHade.Zanko
		zankoNagasa = if args.shime then def.ShimeNagasa else def.Nagasa
		dai, ato = zankoOf(model, args.shime, args.doku)
	end
	local function place(t: number)
		local kyori = ShurikenMitame.kyoriOf(length, speed, t)
		local moved = facing + forward * kyori
		model:PivotTo(moved * CFrame.Angles(0, ShurikenMitame.kaitenOf(t), 0) * SHURIKEN_FLAT)
		-- 残光の台は回さず、手裏剣の位置で飛ぶ向き（-Z）へ向け、後ろの端を投げた所の手前までの後ろ（+Z）へ置く
		if dai and ato then
			dai.CFrame = moved
			ato.Position = Vector3.new(0, 0, HibanaHade.zankoOf(kyori, zankoNagasa))
		end
	end
	place(keika)
	model:SetAttribute("Nagete", args.character.Name)
	model:SetAttribute("Hajime", args.hajime)
	model:SetAttribute("Hassha", args.hassha)
	model:SetAttribute("Keika", keika)
	model:SetAttribute("Kyori", ShurikenMitame.kyoriOf(length, speed, keika))
	model:SetAttribute("Zanko", zankoNagasa)
	model:SetAttribute("Shime", args.shime)
	model.Parent = folderOf()
	local seconds = ShurikenMitame.jikanOf(length, speed)
	-- 動かすのが止まっても、残りの飛ぶ秒で消す
	Debris:AddItem(model, seconds - keika)
	table.insert(tobi, {
		character = args.character,
		hajime = args.hajime,
		hassha = args.hassha,
		model = model,
		seconds = seconds,
		place = place,
	})
	return model, dai ~= nil
end

-- 待っている手裏剣を、時刻 now に投げる。体が無いか倒れていれば出さず、飛び終えていれば出さない
local function nageru(item: Machi, now: number)
	local character = item.character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if character.Parent == nil or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		count("Yameta")
		return
	end
	local nage = item.yotei.nage
	local hassha = item.yotei.hassha
	local jotai, keika = ShurikenMitame.jotaiOf(hassha, now, nage.length, nage.speed)
	if jotai == "Owari" then
		count("Owatte")
		return
	end
	local source = genkeiOf(item.buki)
	if not source then
		return
	end
	-- サーバーの判定と同じく、体の位置から、体の正面を判定の Yaw だけ右へ回した水平の向きへ飛ばす
	local position = root.Position
	local origin = HitShape.rotate({ position = position, look = root.CFrame.LookVector }, nage.yaw)
	local look: Vector3 = origin.look
	local flat = Vector3.new(look.X, 0, look.Z)
	local forward = if flat.Magnitude > 1e-6 then flat.Unit else Vector3.new(0, 0, -1)
	local model, zanko = tobasu({
		character = character,
		source = source,
		position = position,
		forward = forward,
		length = nage.length,
		speed = nage.speed,
		hajime = item.hajime,
		hassha = hassha,
		keika = keika,
		shime = item.shime,
		doku = item.buki == DOKU_BUKI,
	})
	model:SetAttribute("Waza", item.waza)
	model:SetAttribute("Okurete", item.okurete)
	model:SetAttribute("Yaw", nage.yaw)
	if item.okurete then
		count("Okurete")
	end
	if zanko then
		count("Zanko")
		if item.shime then
			count("ZankoShime")
		end
	end
	count("Kaisu")
end

-- 手裏剣を投げる型の個体 kotai の右手の今の位置。関節が無ければ体の位置（#108）
local function teOf(kotai: Model, root: BasePart): Vector3
	local joint: Instance? = nil
	if Appearance.isBoneBody(kotai) then
		local name = Kiseki.boneOf("RightWrist") or "RightHand"
		for _, descendant in kotai:GetDescendants() do
			if descendant:IsA("Bone") and descendant.Name == name then
				joint = descendant
				break
			end
		end
	else
		joint = kotai:FindFirstChild("RightHand")
	end
	if joint and joint:IsA("Bone") then
		return joint.TransformedWorldCFrame.Position
	elseif joint and joint:IsA("BasePart") then
		return joint.Position
	end
	return root.Position
end

-- 型を出している個体 kotai の手裏剣を、時刻 now に手元から判定の直線の端へ投げる。型をやめていれば Attribute が消えて呼ばれない（#108）
local function kataNageru(kotai: Model, hassha: number, now: number)
	local root = kotai:FindFirstChild("HumanoidRootPart")
	local muki = kotai:GetAttribute(ShurikenMitame.KATA_NAGE_MUKI)
	local nagasa = numberAttribute(kotai, ShurikenMitame.KATA_NAGE_NAGASA)
	local hayasa = numberAttribute(kotai, ShurikenMitame.KATA_NAGE_HAYASA)
	if not root or not root:IsA("BasePart") or typeof(muki) ~= "Vector3" or not nagasa or not hayasa then
		return
	end
	local te = teOf(kotai, root)
	local forward, kyori = ShurikenMitame.kataMichiOf(te :: any, root.Position :: any, muki :: any, nagasa)
	local jotai, keika = ShurikenMitame.jotaiOf(hassha, now, kyori, hayasa)
	local source = genkeiOf(SHURIKEN_BUKI)
	if jotai == "Owari" or not source then
		return
	end
	local model, zanko = tobasu({
		character = kotai,
		source = source,
		position = te,
		forward = forward :: any,
		length = kyori,
		speed = hayasa,
		hajime = hassha,
		hassha = hassha,
		keika = keika,
		shime = false,
		doku = false,
	})
	model:SetAttribute("Waza", "Kata")
	if zanko then
		count("Zanko")
	end
	count("Kata")
	count("Kaisu")
end

-- キャラクターの行動が、サーバーの時刻 hajime に始めた行動から、時刻 kawatta に始めた行動へ変わった。投げる時刻より前に
-- 変わっていた手裏剣は、サーバーが投げていないので、待っていれば出さず、出していれば消す
local function kawaru(character: Model, hajime: number, kawatta: number)
	local nokori: { Machi } = {}
	for _, item in machi do
		if
			item.character == character
			and item.hajime == hajime
			and not ShurikenMitame.nagetaOf(item.yotei.hassha, kawatta)
		then
			count("Yameta")
		else
			table.insert(nokori, item)
		end
	end
	machi = nokori
	for _, item in tobi do
		if
			item.character == character
			and item.hajime == hajime
			and item.model.Parent ~= nil
			and not ShurikenMitame.nagetaOf(item.hassha, kawatta)
		then
			item.model:Destroy()
			count("Torikeshi")
		end
	end
end

-- キャラクターの今の行動（サーバーの時刻 hajime に始めた）を時刻 now に知った。投げる手裏剣を待ちに入れる。
-- 知ったときに飛び終えていた手裏剣は入れない
local function shiru(character: Model, player: Player, hajime: number, now: number)
	local action = character:GetAttribute("Action")
	if type(action) ~= "string" then
		return
	end
	local step = numberAttribute(character, "ActionStep")
	local timeline =
		KogekiYotei.of(characterIdOf(character, player), action, step, numberAttribute(character, "ActionDuration"))
	if not timeline then
		return
	end
	local waza = if step then `{action} {step}` else action
	-- 締めの判定の時刻（派手な版の残光を金で長くする。サーバーと同じ決め方）
	local definition = Characters.get(characterIdOf(character, player))
	local bukishu = definition and definition.bukishu or "Shuriken"
	-- 投げるのは自分の武器のモデル。刃は手に持たないが手裏剣を投げ、酉花は毒の手裏剣を投げる（#141）
	local buki = if definition
			and definition.buki
			and Buki.bukishuOf[definition.buki] == bukishu
		then definition.buki
		else SHURIKEN_BUKI
	local shimeAt = HibanaHade.shimeOf(bukishu, action, step, timeline)
	for _, yotei in ShurikenMitame.yoteiOf(timeline, hajime, now) do
		if yotei.jotai == "Owari" then
			count("Owatte")
		else
			table.insert(machi, {
				character = character,
				waza = waza,
				hajime = hajime,
				yotei = yotei,
				okurete = yotei.jotai == "Tobu",
				shime = HibanaHade.isShime(yotei.nage.at, shimeAt),
				buki = buki,
			})
		end
	end
end

-- プレイヤーのキャラクターの ActionStartedAt の変化を見る
local function mimawaru(now: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hajime = character and numberAttribute(character, "ActionStartedAt")
		if character and character.Parent and hajime and lastHajime[character] ~= hajime then
			local previous = lastHajime[character]
			lastHajime[character] = hajime
			if previous then
				kawaru(character, previous, hajime)
			end
			shiru(character, player, hajime, now)
		end
	end
	-- 消えたキャラクター（出現し直した前の体・退出した人・読み込みから外れた体）は忘れる
	for character in lastHajime do
		if character.Parent == nil then
			lastHajime[character] = nil
		end
	end
end

local function update()
	local now = workspace:GetServerTimeNow()
	mimawaru(now)

	-- 投げる時刻になった手裏剣を投げる（投げた後に知った手裏剣は、知ったこのコマで投げてからの秒の位置から出す）
	if #machi > 0 then
		local nokori: { Machi } = {}
		for _, item in machi do
			if now >= item.yotei.hassha then
				nageru(item, now)
			else
				table.insert(nokori, item)
			end
		end
		machi = nokori
	end

	-- 型の手裏剣を、投げる時刻になった個体の手元から投げる
	for kotai, hassha in kataMachi do
		if kotai.Parent == nil then
			kataMachi[kotai] = nil
		elseif now >= hassha then
			kataMachi[kotai] = nil
			kataNageru(kotai, hassha, now)
		end
	end

	-- 飛んでいる手裏剣を、投げてからの秒の位置へ動かす。飛び終えたら消す
	if #tobi > 0 then
		local nokori: { Tobi } = {}
		for _, item in tobi do
			local t = now - item.hassha
			if item.model.Parent == nil then
				continue
			elseif t >= item.seconds then
				item.model:Destroy()
			else
				item.place(t)
				table.insert(nokori, item)
			end
		end
		tobi = nokori
	end
end

-- サーバーが投げなかった個体 kotai の、投げるはずだった時刻 hassha の手裏剣を、待っていれば出さず、描いていれば消す（#108）
local function kataTorikeshi(kotai: Model, hassha: number)
	if kataMachi[kotai] == hassha then
		kataMachi[kotai] = nil
	end
	for _, item in tobi do
		if item.character == kotai and item.hassha == hassha and item.model.Parent then
			item.model:Destroy()
			count("Torikeshi")
		end
	end
end

-- 個体の投げる時刻の Attribute を見張る（#108）
local function kataWoMiru(child: Instance)
	if not child:IsA("Model") then
		return
	end
	local function kawatta()
		kataMachi[child] = numberAttribute(child, ShurikenMitame.KATA_NAGE_AT)
	end
	child:GetAttributeChangedSignal(ShurikenMitame.KATA_NAGE_AT):Connect(kawatta)
	kawatta()
	child:GetAttributeChangedSignal(ShurikenMitame.KATA_NAGE_YAMETA):Connect(function()
		local hassha = numberAttribute(child, ShurikenMitame.KATA_NAGE_YAMETA)
		if hassha then
			kataTorikeshi(child, hassha)
		end
	end)
end

function NageShurikenController.start()
	folderOf()
	RunService.Heartbeat:Connect(update)
	local function foldaWoMiru(kotaiFolder: Instance)
		kotaiFolder.ChildAdded:Connect(kataWoMiru)
		for _, child in kotaiFolder:GetChildren() do
			kataWoMiru(child)
		end
	end
	local kotaiFolder = workspace:FindFirstChild(KOTAI_FOLDER)
	if kotaiFolder then
		foldaWoMiru(kotaiFolder)
		return
	end
	local waiting: RBXScriptConnection? = nil
	waiting = workspace.ChildAdded:Connect(function(child)
		if child.Name == KOTAI_FOLDER then
			if waiting then
				waiting:Disconnect()
			end
			foldaWoMiru(child)
		end
	end)
end

return NageShurikenController
