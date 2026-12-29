--!strict
-- 人物ごとの動き（#194。伊賀2 の咲耶・狐白・岩爺・令・結・餡音・紫苑）を、骨の体の骨の Transform に書く。動きの表と読み方は
-- ReplicatedStorage.Shared.Ugoki（公開したアニメーションの ID は使わない）。判定と命中はサーバーだけが決め、ここは見た目だけ。
--
-- - 上忍の個体（workspace.JoninKotai の子）と付いてくる人物（workspace.Tsuiju の子）の Attribute（Ugoki.MEI・AT。サーバーが
--   型と攻撃の始めに書く）を見張り、サーバーの時刻から動きの秒を出して、物理を進める前（PreSimulation。Animator が Transform を
--   書いた後）に 22 本の骨へ書く。Transform は複製されないので、全員の画面でここが書く
-- - 型の速さの写し（#426。個体の Attribute の KataHayasa.HAYASA・TOBAI。将の強さの組で型を速く出す時にサーバーが型の始めに
--   書く）があれば、型を出し始めてからの実時間を、サーバーの判定と同じ写し（KataHayasa.motoOf）で元の表の時間に直して動きを
--   引く。当たりの瞬間の姿・刃の軌跡の間・影の輪の時刻は、速さ 1 の時と同じ所に来る。人物 ID・ステージ ID では分けない
-- - 型の動きは全身に書く。付いてくる人物の攻撃は、歩いている間は上半身にだけ書く（足は下で流れている走りのまま）
-- - 次の段へつなぐ動き（Clip の tsunagu。2026-12-14）は、終わりで構えへ戻さずに最後の姿で次の段を待ち、来たらその姿から
--   続ける（Ugoki.TSUNAGI）。来なければ構えへ戻す。印の無い動きは今までどおり
-- - 構え（Ugoki.KAMAE）は合図なしで、立って止まっていて、行動のモーションが流れていない間だけくり返す（止まっている速さと
--   行動の重みの境は Config.luau の Taiki 節と同じ）。初めて書く体（出たばかりの個体・イベントシーンの役者）は、構えと立ち姿の
--   度合いを溶かし込まずに目標から始める（#521。Taiki.yoseru）。その後の出入りは今までどおり寄せる
-- - 戦場の個体のほか、TachiKarada の入口で渡された体（イベントシーンの役者。#495）にも同じ決まりで書く。渡された体は
--   HumanoidRootPart を固定して台本が動かすので、速さは位置の変わりで測り、固定を倒れたとは見ない（TachiKarada.hayasaOf）
-- - 持ち物を担ぐ人物（Ugoki.KATSUGU。餡音の団子の串。#207）は、構えの姿のうち担ぐ腕の骨だけを、歩いている・走っている間も
--   書く（走りのモーションのままだと、下げた腕の先で串が地面に潜る）
-- - のけぞり・ダウンなどの反応のモーション（優先度が Action 以上）が流れている間は、何も書かずに譲る
-- - 武器に刃の根元と切っ先の Attachment（Buki.KISEKI_MOTO・KISEKI_SAKI）がある人物は、動きの furi の間だけ、その間に
--   白い帯（Trail）を引く（#210。自分の画面にだけ作る。見た目の値は Ugoki.KISEKI）。型の見た目を筆の層で描いている間（#614。
--   KataEgaku/FudeSo）は、筆と二重に見えるので引かない。判定の無い見た目だけの型は筆を描かないので、今までどおり引く
-- - 影縫い（Ugoki.KAGE_WA の DOSA の動き）は、当たる時刻に体の足もとの地面へ暗い輪を置き、広げながら消す（#207。自分の画面に
--   だけ作る。粒は使わず、透明な台に穴のある円柱の面を付ける。大きさと透明度は Ugoki.kageWaOf）
-- - 操作キャラクター（全プレイヤーの Character。#596）の攻撃も、骨の動きの表（Ugoki.SOSA）のある人物はここで書く。合図は個体の
--   MEI・AT の代わりに、ActionService が書く行動の Attribute（Action・ActionStep・ActionStartedAt・ActionDuration）を読む（aizuOf）。
--   秒は、割る前の時間割（KogekiYotei.timelineOf）と行動の長さの比で表の時間に直すので、攻撃の速さが変わっても当たる姿と判定が合う。
--   前の行動の公開したモーションが消えかけている間も、攻撃の間は譲らずに書く（MotionController が前のトラックを止めている）
-- - 確かめる用に、自分の画面の workspace.UgokiKiroku の Attribute に、動きを書き始めた回数を「<キャラクター ID>_<動き>」で、
--   軌跡を出し始めた回数を「<キャラクター ID>_Kiseki」で、影の輪を出した回数を「<キャラクター ID>_Kage」で書く。
--   今出ている影の輪は workspace.UgokiKiroku の子の Part（KageWa）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Buki = require(ReplicatedStorage.Shared.Buki)
local Config = require(ReplicatedStorage.Shared.Config)
local Karada = require(ReplicatedStorage.Shared.Karada)
local Kata = require(ReplicatedStorage.Shared.Kata)
local KataHayasa = require(ReplicatedStorage.Shared.KataHayasa)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local Taiki = require(ReplicatedStorage.Shared.Taiki)
local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)
local Ugoki = require(ReplicatedStorage.Shared.Ugoki)
local KataKazari = require(script.Parent.Parent.KataKazari)
local MitameDokei = require(script.Parent.Parent.MitameDokei)
local TachiKarada = require(script.Parent.Parent.TachiKarada)

local UgokiController = {}

local KOTAI_FOLDER = "JoninKotai"
local KIROKU_FOLDER = "UgokiKiroku"
-- 骨がまだ届いていない体を探し直す秒
local SAGASU_KANKAKU = 1
-- 軌跡の両端がこれ（スタッド）より近ければ、細い線の軌跡としてカメラへ向ける
local KISEKI_HOSOI = 0.3
-- 影の輪の台の名前と、輪の面の厚み・地面から浮かせる高さ（スタッド）
local KAGE_WA = "KageWa"
local KAGE_ATSUMI = 0.06
local KAGE_UKASU = 0.12
-- 骨の並びの中の、腰と脚の骨（歩いている間の攻撃では書かない）
local KAHANSHIN: { [string]: boolean } = {
	Hips = true,
	LeftUpLeg = true,
	LeftLeg = true,
	LeftFoot = true,
	LeftToeBase = true,
	RightUpLeg = true,
	RightLeg = true,
	RightFoot = true,
	RightToeBase = true,
}

type Entry = {
	nextTry: number,
	bones: { Bone }?,
	root: BasePart?,
	humanoid: Humanoid?,
	animator: Animator?,
	scale: number,
	-- 構えの度合いと、立って止まっている度合い（0〜1）
	kamae: number,
	tachi: number,
	-- 持ち物を担ぐ腕の度合い（0〜1。立っている間は動いていても 1 へ寄せる。担がない人物は 0 のまま）
	katsugu: number,
	-- 今の（か、やめた直後の）動きと、始めた時刻・今の秒・度合い
	clip: Ugoki.Clip?,
	at: number?,
	t: number,
	dosa: number,
	zenshin: boolean,
	-- 段のつなぎ（Ugoki.TSUNAGI）。tsuzuki は今の動きを前の段から続けて始めたか、tsugime は移った時の前の姿、tsugimeOmomi は
	-- その姿を混ぜる割合（1 から 0 へ減らす）
	tsuzuki: boolean,
	tsugime: { number },
	tsugimeOmomi: number,
	-- 武器の刃の軌跡（Trail。自分の画面にだけ作る）と、今出しているか。武器がまだ届いていなければ nil（次に探す時刻は kisekiTry）
	kiseki: { Trail }?,
	kisekiTry: number,
	furu: boolean,
	-- 影の輪を出した（か、出さないと決めた）動きの始めた時刻
	kageAt: number?,
	-- 型の速さの写し（#426）と、それを作った時の個体の Attribute の値（変わった時だけ作り直す）
	utsushi: KataHayasa.Utsushi?,
	hayasaAtai: any,
	tobaiAtai: any,
	-- TachiKarada で渡された体か（#495）と、その体の前のコマの HumanoidRootPart の位置（速さを位置の変わりで測る）
	yakusha: boolean,
	mae: Vector3?,
	-- まだ構えと立ち姿の度合いを一度も決めていないか（#521。骨が見つかって初めて決めるコマで false にする）
	hajime: boolean,
}

-- 出ている影の輪。dai は透明な台、wa は輪の面、fuchi は外側の縁（付けない設定なら nil）、hajime は出した時刻（os.clock）
type KageWa = {
	dai: Part,
	wa: CylinderHandleAdornment,
	fuchi: CylinderHandleAdornment?,
	hajime: number,
}

-- 体ごとの状態。弱い参照の表にすると、体が workspace にあっても途中で捨てられて度合いが 0 へ戻る（2026-11-23 の Studio で、
-- 攻撃 1 回に書き始めが 2 回数えられた）。強い参照で持ち、workspace から外れた体を katazukeru で外す
local entries: { [Model]: Entry } = {}
local kiroku: Folder? = nil
local kageWa: { KageWa } = {}
local kamaeAtai: { number } = table.create(Ugoki.ATAI, 0)
local dosaAtai: { number } = table.create(Ugoki.ATAI, 0)

local function sagasu(entry: Entry, model: Model)
	local part = model:FindFirstChild(Karada.PART)
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (part and part:IsA("BasePart") and root and root:IsA("BasePart") and humanoid) then
		return
	end
	if not Appearance.isBoneBody(model) then
		return
	end
	local found: { [string]: Bone } = {}
	for _, bone in part:GetDescendants() do
		if bone:IsA("Bone") then
			found[bone.Name] = bone
		end
	end
	local bones: { Bone } = {}
	for index, name in Ugoki.BONES do
		local bone = found[name]
		if not bone then
			return
		end
		bones[index] = bone
	end
	entry.bones, entry.root, entry.humanoid = bones, root, humanoid
	entry.animator = humanoid:FindFirstChildOfClass("Animator")
	entry.scale = model:GetScale()
end

-- 流れている行動のモーションの重みの合計（優先度が Action 以上。TaikiController と同じ数え方）
local function actionNoOmomi(animator: Animator?): number
	if not animator then
		return 0
	end
	local omomi = 0
	for _, track in animator:GetPlayingAnimationTracks() do
		local priority = track.Priority
		if priority ~= Enum.AnimationPriority.Core and priority.Value >= Enum.AnimationPriority.Action.Value then
			omomi += track.WeightCurrent
		end
	end
	return omomi
end

-- 値の列 atai の骨 index 番の Transform。Hips だけ位置を持つ（型紙の長さなので体の縮尺を掛ける）
local function transformOf(atai: { number }, index: number, scale: number): CFrame
	local i = (index - 1) * 4
	if index == 1 then
		local k = Ugoki.KAITEN
		return CFrame.new(
			atai[k + 1] * scale,
			atai[k + 2] * scale,
			atai[k + 3] * scale,
			atai[i + 1],
			atai[i + 2],
			atai[i + 3],
			atai[i + 4]
		)
	end
	return CFrame.new(0, 0, 0, atai[i + 1], atai[i + 2], atai[i + 3], atai[i + 4])
end

local function kazoeru(characterId: string, mei: string)
	local folder = kiroku
	if not folder then
		return
	end
	local key = `{characterId}_{mei}`
	local kazu = folder:GetAttribute(key)
	folder:SetAttribute(key, (if type(kazu) == "number" then kazu else 0) + 1)
end

-- 体 model の武器（右手の Buki と左手の BukiHidari）の、刃の根元と切っ先の Attachment の組ごとに Trail を作る。
-- 軌跡を引く武器が無ければ空の表、武器がまだ届いていなければ nil
local function kisekiWoTsukuru(model: Model, characterId: string): { Trail }?
	-- 人物ごとの見た目（#555。Config の KataHade 節の Jinbutsu の Kiseki。無い人物は白い帯のまま）
	local hito = KataKazari.kisekiOf(characterId)
	local list: { Trail } = {}
	local atta = false
	for _, name in { "Buki", Buki.HIDARI } do
		local buki = model:FindFirstChild(name)
		if not buki then
			continue
		end
		atta = true
		for _, moto in buki:GetDescendants() do
			if not moto:IsA("Attachment") or string.sub(moto.Name, 1, #Buki.KISEKI_MOTO) ~= Buki.KISEKI_MOTO then
				continue
			end
			local saki = (moto.Parent :: Instance):FindFirstChild(
				Buki.KISEKI_SAKI .. string.sub(moto.Name, #Buki.KISEKI_MOTO + 1)
			)
			if not saki or not saki:IsA("Attachment") then
				continue
			end
			local def = Ugoki.KISEKI
			local trail = Instance.new("Trail")
			trail.Name = "UgokiKiseki"
			trail.Attachment0 = moto
			trail.Attachment1 = saki
			trail.Lifetime = def.JUMYO
			trail.MinLength = 0.02
			-- 両端が近い細い帯（鉤爪の爪の先。#209）は、どの向きへ振っても線に見えるようカメラへ向ける。刃の帯は刃の面のまま
			trail.FaceCamera = (moto.WorldPosition - saki.WorldPosition).Magnitude < KISEKI_HOSOI
			trail.LightEmission = def.HIKARI
			trail.LightInfluence = 0
			trail.Color = ColorSequence.new(
				Color3.fromRGB(def.IRO[1], def.IRO[2], def.IRO[3]),
				Color3.fromRGB(def.IRO2[1], def.IRO2[2], def.IRO2[3])
			)
			trail.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, def.TOUMEI),
				NumberSequenceKeypoint.new(0.6, 0.5),
				NumberSequenceKeypoint.new(1, 1),
			})
			trail.WidthScale = NumberSequence.new(1, 0.55)
			if hito then
				trail.Lifetime = hito.Jumyo
				trail.Color = ColorSequence.new(
					Color3.fromRGB(hito.Iro[1], hito.Iro[2], hito.Iro[3]),
					Color3.fromRGB(hito.Iro2[1], hito.Iro2[2], hito.Iro2[3])
				)
				local haba = hito.Haba or 1
				trail.WidthScale = NumberSequence.new(haba, haba * hito.Futosa)
				-- 幅を広げた帯は面で見せる（細い線をカメラへ向ける決まりは、広げない帯だけ）
				if haba > 1 then
					trail.FaceCamera = true
				end
				local e = if hito.E then KataKazari.eOf(hito.E) else nil
				if e then
					trail.Texture = e
					trail.TextureMode = Enum.TextureMode.Wrap
					trail.TextureLength = hito.Nagasa
				end
			end
			trail.Enabled = false
			trail.Parent = moto.Parent
			table.insert(list, trail)
		end
	end
	return if atta then list else nil
end

-- 動き mei の型の見た目を、筆の層（型の Enshutsu の So。#614）で描いている間か。型の動きの名前は型 ID と同じ（Ugoki.KATA）。
-- 描く合図（Kusari.AT）は、判定の無い見た目だけの型ではサーバーが書かないので false になり、操作キャラクターにも無い
local function fudeDeEgaku(model: Model, mei: string?): boolean
	if not mei or model:GetAttribute(Kusari.KATA) ~= mei or type(model:GetAttribute(Kusari.AT)) ~= "number" then
		return false
	end
	local kata = Kata.get(mei)
	local enshutsu = if kata then kata.def.Enshutsu else nil
	return enshutsu ~= nil and enshutsu.So ~= nil
end

-- 体の武器の刃の軌跡を出し入れする（動きの furi の間だけ出す。#210）。武器を持たない人物には何もしない
-- mei は今の動きの名前（段ごとに帯の色が替わる人物。Kiseki の Dan。#600）
local function kisekiWoAwaseru(
	entry: Entry,
	model: Model,
	characterId: string,
	mei: string?,
	furu: boolean,
	now: number
)
	if not entry.kiseki then
		if not furu or now < entry.kisekiTry then
			return
		end
		entry.kisekiTry = now + SAGASU_KANKAKU
		entry.kiseki = kisekiWoTsukuru(model, characterId)
		if not entry.kiseki then
			return
		end
	end
	if furu == entry.furu then
		return
	end
	entry.furu = furu
	local hito = if furu then KataKazari.kisekiOf(characterId) else nil
	if hito and hito.Dan then
		local iro = hito.Dan[mei or ""]
		local kara, made = iro or hito.Iro, iro or hito.Iro2
		for _, trail in entry.kiseki :: { Trail } do
			trail.Color =
				ColorSequence.new(Color3.fromRGB(kara[1], kara[2], kara[3]), Color3.fromRGB(made[1], made[2], made[3]))
		end
	end
	for _, trail in entry.kiseki :: { Trail } do
		trail.Enabled = furu
	end
	if furu then
		kazoeru(characterId, "Kiseki")
	end
end

-- 影の輪の面を 1 枚、台 dai に付ける（円柱の面は Z が軸なので寝かせる）
local function kageNoMen(dai: Part, iro: { number }): CylinderHandleAdornment
	local men = Instance.new("CylinderHandleAdornment")
	men.Height = KAGE_ATSUMI
	men.CFrame = CFrame.Angles(math.rad(90), 0, 0)
	men.Color3 = Color3.fromRGB(iro[1], iro[2], iro[3])
	men.AlwaysOnTop = false
	men.ZIndex = 0
	men.Adornee = dai
	men.Parent = dai
	return men
end

-- 影の輪 wa を、出してから keika 秒の大きさと透明度にする。消える時刻を過ぎていたら false
local function kageWoAwaseru(wa: KageWa, keika: number): boolean
	local soto, uchi, toumei = Ugoki.kageWaOf(keika)
	if not soto or not uchi or not toumei then
		return false
	end
	local fuchi = wa.fuchi
	local haba = if fuchi then math.min(Ugoki.KAGE_WA.FUCHI, soto - uchi) else 0
	wa.wa.Radius = soto - haba
	wa.wa.InnerRadius = uchi
	wa.wa.Transparency = toumei
	if fuchi then
		fuchi.Radius = soto
		fuchi.InnerRadius = soto - haba
		fuchi.Transparency = toumei
	end
	return true
end

-- 体の足もとの地面（体の中心から腰の高さの分だけ下）に影の輪を置く（#207。自分の画面にだけ）
local function kageWoDasu(root: BasePart, humanoid: Humanoid, now: number)
	local folder = kiroku
	if not folder then
		return
	end
	local ichi = root.Position
	local dai = Instance.new("Part")
	dai.Name = KAGE_WA
	dai.Anchored = true
	dai.CanCollide = false
	dai.CanQuery = false
	dai.CanTouch = false
	dai.CastShadow = false
	dai.Transparency = 1
	dai.Size = Vector3.new(1, KAGE_ATSUMI, 1)
	dai.CFrame = CFrame.new(ichi.X, ichi.Y - root.Size.Y / 2 - humanoid.HipHeight + KAGE_UKASU, ichi.Z)
	local def = Ugoki.KAGE_WA
	local wa: KageWa = {
		dai = dai,
		wa = kageNoMen(dai, def.IRO),
		fuchi = if def.FUCHI > 0 then kageNoMen(dai, def.IRO_FUCHI) else nil,
		hajime = now,
	}
	kageWoAwaseru(wa, 0)
	dai.Parent = folder
	table.insert(kageWa, wa)
end

-- 出ている影の輪を広げ、消える時刻を過ぎた輪を片づける
local function kageWoSusumeru(now: number)
	for index = #kageWa, 1, -1 do
		local wa = kageWa[index]
		if not kageWoAwaseru(wa, now - wa.hajime) then
			wa.dai:Destroy()
			table.remove(kageWa, index)
		end
	end
end

-- 体 model の今の動きの合図。動きの名前・動き・始めた時刻（サーバーの時刻）と、動きの表の時間へ直す倍率（個体は nil で、型の速さの
-- 写しと Ugoki.BAI を使う）。動きが無ければ nil。sosa は操作キャラクターか
local function aizuOf(model: Model, characterId: string, sosa: boolean): (string?, Ugoki.Clip?, number?, number?)
	if not sosa then
		local at = model:GetAttribute(Ugoki.AT)
		local mei = model:GetAttribute(Ugoki.MEI)
		local clip = if type(at) == "number" and type(mei) == "string" then Ugoki.clipOf(characterId, mei) else nil
		if clip then
			return mei, clip, at, nil
		end
		return nil, nil, nil, nil
	end
	local action = model:GetAttribute("Action")
	local at = model:GetAttribute("ActionStartedAt")
	if type(action) ~= "string" or type(at) ~= "number" then
		return nil, nil, nil, nil
	end
	local step = model:GetAttribute("ActionStep")
	local dan = if type(step) == "number" then step else nil
	-- 公開したモーションで攻撃する人物は、チャージの溜めの姿だけを重ねる（Ugoki.TAME）
	local clip = Ugoki.actionClipOf(characterId, action, dan) or Ugoki.tameClipOf(characterId, action, dan)
	if not clip then
		return nil, nil, nil, nil
	end
	local nagasa = model:GetAttribute("ActionDuration")
	local timeline = KogekiYotei.timelineOf(characterId, action, dan)
	local bairitsu = if timeline
			and type(nagasa) == "number"
			and nagasa > 0
		then ActionState.duration(timeline) / nagasa
		else 1
	return Ugoki.actionMeiOf(action, dan), clip, at, bairitsu
end

local function step(model: Model, characterId: string, serverNow: number, now: number, dt: number, sosa: boolean)
	local entry = entries[model]
	if not entry then
		entry = {
			nextTry = 0,
			scale = 1,
			kamae = 0,
			tachi = 0,
			katsugu = 0,
			t = 0,
			dosa = 0,
			zenshin = true,
			tsuzuki = false,
			tsugime = {},
			tsugimeOmomi = 0,
			kisekiTry = 0,
			furu = false,
			yakusha = TachiKarada.ka(model),
			hajime = true,
		}
		entries[model] = entry
	end
	local current = entry :: Entry
	if not current.bones and now >= current.nextTry then
		current.nextTry = now + SAGASU_KANKAKU
		sagasu(current, model)
	end
	local bones, root, humanoid = current.bones, current.root, current.humanoid
	if not bones or not root or not humanoid then
		return
	end
	local hayasa: number, tatsu: boolean
	if current.yakusha then
		-- 渡された体は固定のまま台本が動かす（跳ばず落ちない）ので、位置の変わりで速さを測る
		local ichi = root.Position
		hayasa = TachiKarada.hayasaOf(current.mae, ichi, dt)
		current.mae = ichi
		tatsu = humanoid.Health > 0 and model:GetAttribute("Taoreta") ~= true
	else
		local velocity = root.AssemblyLinearVelocity
		hayasa = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local state = humanoid:GetState()
		tatsu = humanoid.Health > 0
			and not root.Anchored
			and model:GetAttribute("Taoreta") ~= true
			and state ~= Enum.HumanoidStateType.Freefall
			and state ~= Enum.HumanoidStateType.Jumping
	end
	-- 型か攻撃の動き（倒れた操作キャラクターは、最後の行動の Attribute が残っていても書かない）
	local mei, clip, at, bairitsu = aizuOf(model, characterId, sosa)
	if sosa and humanoid.Health <= 0 then
		mei, clip, at = nil, nil, nil
	end
	local yuzuru = not (sosa and clip) and actionNoOmomi(current.animator) > Config.Taiki.ActionGendo
	local dosaMokuhyo = 0
	if clip and at and mei then
		if current.at ~= at then
			-- 次の段へつなぐ動きの姿のまま次の動きが来たら、その姿から続ける（構えへ戻さない）
			local maeClip = current.clip
			local tsuzuki = maeClip ~= nil and maeClip.tsunagu == true and current.dosa > 0.5 and not yuzuru
			if maeClip and tsuzuki then
				Ugoki.yomu(maeClip, current.t, current.tsugime)
			end
			current.tsuzuki = tsuzuki
			current.tsugimeOmomi = if tsuzuki then 1 else 0
			current.at = at
			current.clip = clip
			current.zenshin = mei ~= Ugoki.KOGEKI
			kazoeru(characterId, mei)
		end
		if bairitsu then
			-- 自分の体だけ、当たりの止めの遅れを引く（#633。ほかの人の体は止めない）
			local zure = if model == Players.LocalPlayer.Character then MitameDokei.zureOf(at) else 0
			current.t = (serverNow - at - zure) * bairitsu
		else
			-- 型の速さの写し（#426）で、実時間を動きの表の時間に直す（サーバーの判定の時刻と同じ写し）
			local hayasaAtai, tobaiAtai = model:GetAttribute(KataHayasa.HAYASA), model:GetAttribute(KataHayasa.TOBAI)
			if hayasaAtai ~= current.hayasaAtai or tobaiAtai ~= current.tobaiAtai then
				current.hayasaAtai, current.tobaiAtai = hayasaAtai, tobaiAtai
				current.utsushi = KataHayasa.yomu(model)
			end
			-- 攻撃の速さで秒を割る型（Ugoki.BAI）は、割る前の秒で書いた表の時間へ直す
			local bai = model:GetAttribute(Ugoki.BAI)
			current.t = KataHayasa.motoOf(current.utsushi, serverNow - at) * (if type(bai) == "number" then bai else 1)
		end
		dosaMokuhyo = Ugoki.omomiOf(clip, current.t, current.tsuzuki)
	else
		current.at = nil
		current.t += dt
	end
	if yuzuru then
		dosaMokuhyo = 0
	end
	-- 次の段へつなぐ動きの続きが出なかった時は、最後の姿から DE 秒で戻す（のけぞりなどへ譲る時は今までどおり速く）
	local imaClip = current.clip
	local modosu = imaClip ~= nil and imaClip.tsunagu == true and dosaMokuhyo <= 0 and not yuzuru
	current.dosa = Taiki.yoseru(current.dosa, dosaMokuhyo, dt / (if modosu then Ugoki.DE else Ugoki.IRI))
	current.tsugimeOmomi = math.max(current.tsugimeOmomi - dt / Ugoki.TSUNAGI.MAZE, 0)
	-- 武器の刃の軌跡は、型の動きの振りの間だけ（のけぞりなどへ譲っている間と、筆の層で描いている間は出さない）
	kisekiWoAwaseru(
		current,
		model,
		characterId,
		mei,
		clip ~= nil
			and current.at ~= nil
			and not yuzuru
			and Ugoki.furiChuka(clip, current.t)
			and not fudeDeEgaku(model, mei),
		now
	)
	-- 影縫いの影の輪は、当たる時刻に 1 回の動きに 1 度だけ（遅れて知った動きと、のけぞりなどへ譲っている間は出さない）
	if clip and mei and current.at ~= nil and current.kageAt ~= current.at then
		local utsu = clip.utsu
		if Ugoki.KAGE_WA.DOSA[mei] and utsu and current.t >= utsu then
			current.kageAt = current.at
			if not yuzuru and Ugoki.kageWaNoToki(mei, clip, current.t) then
				kageWoDasu(root, humanoid, now)
				kazoeru(characterId, "Kage")
			end
		end
	end

	-- 構え
	local kamae = Ugoki.clipOf(characterId, Ugoki.KAMAE)
	local tomaru = tatsu and hayasa <= Config.Taiki.Hayasa
	-- 初めて決めるコマは溶かし込まずに目標から（#521）
	local hajime = current.hajime
	current.hajime = false
	current.tachi = Taiki.yoseru(current.tachi, if tomaru then 1 else 0, dt / Config.Taiki.Byo, hajime)
	local kamaeMokuhyo = if kamae and tomaru and not yuzuru then 1 else 0
	current.kamae = Taiki.yoseru(current.kamae, kamaeMokuhyo, dt / Ugoki.KAMAE_IRI, hajime)
	-- 持ち物を担ぐ腕は、動いていても立っている間は構えの姿のまま
	local katsuguHone = Ugoki.katsuguOf(characterId)
	local katsuguMokuhyo = if katsuguHone and kamae and tatsu and not yuzuru then 1 else 0
	current.katsugu = Taiki.yoseru(current.katsugu, katsuguMokuhyo, dt / Ugoki.KAMAE_IRI, hajime)

	local dosaClip = current.clip
	local kamaeOmomi, dosaOmomi = current.kamae, if dosaClip then current.dosa else 0
	local katsuguOmomi = if katsuguHone and current.katsugu > kamaeOmomi then current.katsugu else 0
	if kamaeOmomi <= 0 and dosaOmomi <= 0 and katsuguOmomi <= 0 then
		return
	end
	if kamae and (kamaeOmomi > 0 or katsuguOmomi > 0) then
		Ugoki.yomu(kamae, now, kamaeAtai)
	end
	if dosaClip and dosaOmomi > 0 then
		Ugoki.yomu(dosaClip, current.t, dosaAtai)
		if current.tsugimeOmomi > 0 then
			Ugoki.mazeru(dosaAtai, current.tsugime, current.tsugimeOmomi)
		end
	end
	local scale = current.scale
	-- 歩いている間の攻撃は、腰と脚を走りのままにする
	local ashi = if current.zenshin then 1 else current.tachi
	for index, bone in bones do
		local transform = bone.Transform
		local kamaeNoOmomi = if katsuguHone
				and katsuguOmomi > 0
				and katsuguHone[bone.Name]
			then katsuguOmomi
			else kamaeOmomi
		if kamaeNoOmomi > 0 then
			transform = transform:Lerp(transformOf(kamaeAtai, index, scale), kamaeNoOmomi)
		end
		if dosaOmomi > 0 then
			local omomi = if KAHANSHIN[bone.Name] then dosaOmomi * ashi else dosaOmomi
			if omomi > 0 then
				transform = transform:Lerp(transformOf(dosaAtai, index, scale), omomi)
			end
		end
		bone.Transform = transform
	end
end

local function subete(models: { Instance }, serverNow: number, now: number, dt: number)
	for _, model in models do
		local characterId = model:GetAttribute("CharacterId")
		if model:IsA("Model") and type(characterId) == "string" and Ugoki.kakuKa(characterId) then
			step(model, characterId, serverNow, now, dt, false)
		end
	end
end

-- 全プレイヤーの Character。自分の分もほかの人の分も、それぞれの画面で書く（Transform は複製されない）
local function sosaSubete(serverNow: number, now: number, dt: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local characterId = if character then character:GetAttribute("CharacterId") else nil
		if character and character.Parent and type(characterId) == "string" and Ugoki.sosaKa(characterId) then
			step(character, characterId, serverNow, now, dt, true)
		end
	end
end

local function koOf(folder: Instance?): { Instance }
	return if folder then folder:GetChildren() else {}
end

local function katazukeru()
	for model in entries do
		if not model:IsDescendantOf(workspace) then
			entries[model] = nil
		end
	end
end

-- 体 model の今の行動か型に、骨の表の動きがあるか（TaikiController が、その間も待機の姿を下に敷くのに使う。#689）
function UgokiController.hyoGaAruKa(model: Model, characterId: string, sosa: boolean): boolean
	local _, clip = aizuOf(model, characterId, sosa)
	return clip ~= nil
end

-- 今の動きの度合い（0〜1）。書いていない体は 0
function UgokiController.dosaOf(model: Model): number
	local entry = entries[model]
	return if entry and entry.clip then entry.dosa else 0
end

function UgokiController.start()
	local created = Instance.new("Folder")
	created.Name = KIROKU_FOLDER
	created.Parent = workspace
	kiroku = created
	RunService.PreSimulation:Connect(function(dt: number)
		local serverNow = workspace:GetServerTimeNow()
		local now = os.clock()
		subete(koOf(workspace:FindFirstChild(KOTAI_FOLDER)), serverNow, now, dt)
		subete(koOf(workspace:FindFirstChild(Tsuiju.FOLDER)), serverNow, now, dt)
		subete(TachiKarada.list(), serverNow, now, dt)
		sosaSubete(serverNow, now, dt)
		kageWoSusumeru(now)
		katazukeru()
	end)
end

return UgokiController
