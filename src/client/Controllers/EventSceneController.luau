--!strict
-- イベントシーンの再生。Remotes.PlayEventScene（シーン ID と、役者とカメラの位置）を受けて、台本どおりにカメラを動かし、
-- 役者を出し入れして歩かせ、会話窓に台詞を出す。台本は ReplicatedStorage.Shared.EventScenes、
-- 役者とカメラの位置はサーバーの EventSceneService が区画の目印から作る。
--
-- - 全クライアントが、サーバーの時刻で同じ開始時刻から同じ手順を進める（遅れて届いたら、過ぎた手順をすぐに進める）
-- - 役者は ReplicatedStorage.Yakusha の雛形を自分の画面だけに写して動かす。雛形の Animate にある待機と歩きの
--   モーションを流し、位置を動かして歩かせる（新しいモーションは作らない）。骨の体の雛形（#139）には Animate が無いので、
--   Ninja パックの待機と歩き（Motions.locomotionContentOf）を流す。骨の体は HumanoidRigDescription で R15 のモーションを
--   骨へ移し、HumanoidRootPart と HipHeight の立つ高さも R15 の体と同じ決まり（Karada.rootLiftOf）で組んであるので、
--   置き方と歩かせ方は R15 の体と同じ
-- - 人物ごとの立ち姿（Ugoki の構え・Taiki の待機の姿・武器種の構え）は、写した役者を TachiKarada の入口に渡し、戦場の個体と
--   同じ決まりで UgokiController・TaikiController・KamaeController が書く（止まっている間は立ち姿、歩く間は上の歩き。#495）。
--   立ち姿の無い人物と R15 の体は上の待機のまま
-- - カメラを切り替える時刻に出す役者は、切り替えより先に置き、体が見える状態を待ってから切り替える（#521）。待つのは、体の
--   素材（メッシュ・絵・立ち姿のモーション）の先読みが済むことと、その後に描いたコマの数（Config.luau の EventSceneMachi 節）。
--   骨の体は workspace に入れてから描かれるまでに約 0.3〜0.4 秒かかる（録画で測った）ので、役者はシーンの始めに全員、
--   立ち位置の真上の上空に入れて待たせ、出す時は動かすだけにする（machiaseru）。
--   「描き終えた」を直に言う API は無いので、この 2 つで見る。素材は、シーンの始めに全部のカットの役者と、続けて流すシーン
--   （tsugi）の役者の分を読み始めておく。同じ時刻のほかの手順（退場・カメラ・台詞）は台本の順のまま、待った後に進める
-- - 待ちは上限の秒か次の手順の時刻で切り上げて切り替える（描画が止まっていても進む）。手順の時刻は開始時刻から数えるので、
--   待った分は次の手順へ持ち越さない
-- - 役者の名札は、体が見える状態になるまで消しておく。待ちの様子はカットごとに出力の [SceneKeisoku] の 1 行に残す
-- - 出撃の暗転（AntenClient）の幕が残っている間に始まったシーンは、最初のカットに切り替えるまで自分の黒で隠し、切り替えて
--   から明ける。続けて流すシーンでは、最初のカットに切り替えるまで前のシーンの役者を残す（役者のいない画を見せない）
-- - 開始のシーンは、幕が明けたと知らせてからサーバーが送る。届くまでの間に戦場と HUD が見えないよう、幕が明け始めた時に
--   フェーズがまだイベントシーンなら、先に自分の黒を出して待つ（#701）。黒はシーンが引き継ぐか、フェーズが変わるか、
--   Config.luau の EventSceneMachi 節の Hajimari 秒で外す。開始のシーンの無い出撃は、もう戦闘のフェーズなので何も出さない
-- - 再生中は、操作（移動・ジャンプ・攻撃・秘計）を止め、HUD を隠し、上下に黒帯を出し、
--   プレイヤーのキャラクターと名札を自分の画面で隠す。移動とジャンプは、入力を高い優先度で吸い取り、
--   自分のキャラクターの歩く速さと跳ぶ高さを 0 にして止める（PlayerModule は StarterPlayer の下にあり、
--   require すると別の実体を作るおそれがあるので触らない）
-- - 役者の出るシーンの間は、拠点の範囲の板と四辺の線（戦場の目印）も自分の画面で隠す。出撃した時から地面にあり、開始の
--   シーンの画を横切るため（#701）
-- - フェーズがイベントシーンでなくなったら（長さが過ぎたか全員がスキップした）、すぐに片付けて元に戻す。
--   台本を終えてもフェーズが変わらなければ、シーンの長さに END_TIMEOUT 秒を足した時刻で元に戻す
-- - 途中で人が抜けても、写した役者で最後まで進める
-- - 倒れた姿・起き上がり・目の光・手を取る・腕を下ろす（Appear の taoreta・Okiru・MeHikari・Tsukamu・UdeOrosu。#590・#611）は
--   YakushaShigusa が動かす。
--   倒れた姿は上空で待たせる間に作っておき、起き上がるか、下がると終わる
-- - 場の仕掛け（橋を落とす Kuzusu。#660）は ShiinDogu が動かす。落とした物は待機中に戻った時か、次のシーンを始める時に元へ戻す。
--   船に乗せて出す（Appear の noru・za）・船ごと動かす（Hakobu）・船にカメラを据える（Camera の noru）も同じ（#671・#687）
-- - 芝居の動き（Shibai・Move の mei。#687）は、体の Attribute に動きの名前と手順の時刻を書き、UgokiController が骨へ書く。
--   始まりは手順の予定の時刻なので、遅れて進めても歩く距離とずれない
-- - 画角（Camera の fov）・曲の絞り（Kyoku）・効果音（Oto）・カメラのそばの明かり（hojo）は、途中でスキップされても stop で元へ戻す
-- - 暗転の手順（Anten。#415）は、黒帯と同じ画面の全面の黒を time 秒で濃くし、シーンを片付けるまで黒のまま残す。ake を書いた
--   Anten は、その黒を time 秒で明ける（#701）

local ContentProvider = game:GetService("ContentProvider")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local EventScenes = require(ReplicatedStorage.Shared.EventScenes)
local Fune = require(ReplicatedStorage.Shared.Fune)
local Ground = require(ReplicatedStorage.Shared.Ground)
local KemuriDama = require(ReplicatedStorage.Shared.KemuriDama)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ugoki = require(ReplicatedStorage.Shared.Ugoki)
local AntenClient = require(script.Parent.Parent.AntenClient)
local BgmOnryo = require(script.Parent.Parent.BgmOnryo)
local Dialogue = require(script.Parent.Parent.Dialogue)
local Gakaku = require(script.Parent.Parent.Gakaku)
local KaoSakiyomi = require(script.Parent.Parent.KaoSakiyomi)
local PartyClient = require(script.Parent.Parent.PartyClient)
local TachiKarada = require(script.Parent.Parent.TachiKarada)
local Ui = require(script.Parent.Parent.Ui)
local YakushaKazari = require(script.Parent.Parent.YakushaKazari)
local YakushaShigusa = require(script.Parent.Parent.YakushaShigusa)
local ShiinDogu = require(script.Parent.Parent.ShiinDogu)
local Washa = require(ReplicatedStorage.Shared.Washa)
local BakuhatsuController = require(script.Parent.BakuhatsuController)
local HUDController = require(script.Parent.HUDController)
local InputController = require(script.Parent.InputController)

local EventSceneController = {}

-- 役者の雛形が届くのを待つ秒数の上限
local TEMPLATE_TIMEOUT = 5
-- 黒帯の高さ（画面の高さの割合）と、出し入れにかける秒数
local LETTERBOX_HEIGHT = 0.11
local LETTERBOX_TIME = 0.4
-- 台本を終えてからフェーズが変わるのを待つ秒数の上限（シーンの長さに足す）
local END_TIMEOUT = 5
-- 役者を地面に合わせるとき、目印の高さのどれだけ上から地面を探すか（スタッド）
local GROUND_SEARCH = 3
-- 移動とジャンプの入力を止める操作の名前と入力
local FREEZE_ACTION = "EventSceneFreeze"
local FREEZE_INPUTS: { Enum.KeyCode } = {
	Enum.KeyCode.W,
	Enum.KeyCode.A,
	Enum.KeyCode.S,
	Enum.KeyCode.D,
	Enum.KeyCode.Up,
	Enum.KeyCode.Down,
	Enum.KeyCode.Left,
	Enum.KeyCode.Right,
	Enum.KeyCode.Space,
	Enum.KeyCode.Thumbstick1,
	Enum.KeyCode.ButtonA,
}
-- プレイヤーのキャラクターを毎フレーム隠し直す処理の名前
local HIDE_STEP = "EventSceneHide"
-- 拠点の範囲の板と四辺の線を置く workspace のフォルダ（KyotenService）
local KYOTEN_BAN = "KyotenMarkers"
-- 出ている役者の仕草の手順
local SHIGUSA: { [string]: boolean } =
	{ Okiru = true, MeHikari = true, Tsukamu = true, UdeOrosu = true, Shibai = true, Muku = true }
-- 曲を絞る口（BgmOnryo）での名前と、絞ったままにする秒数の上限（シーンを終える時に戻す）
local KYOKU = "EventScene"
local KYOKU_TAMOTSU = 600

-- PlayEventScene に添えて届く役者とカメラの位置（サーバーの EventSceneService.Setting）
type Setting = {
	startedAt: number,
	camera: { [string]: CFrame },
	yakusha: { [string]: CFrame },
	characters: { [string]: string },
	-- 流す手順を決める条件（#184）
	joken: EventScenes.Joken?,
	-- ステージの区画の名前（手順 Kuzusu で落とす置物を探す）
	kukaku: string?,
}

type Actor = {
	model: Model,
	root: BasePart,
	-- 立ち位置（目印の位置と向き。高さは地面に合わせた HumanoidRootPart の高さ）
	home: CFrame,
	-- 立ち位置の向き（Appear の muki で回す前。Muku の元）
	muki: CFrame,
	idleId: string?,
	walkId: string?,
	runId: string?,
	idle: AnimationTrack?,
	walk: AnimationTrack?,
	run: AnimationTrack?,
	-- 倒れた姿（Appear の taoreta。#590）。起き上がったか、下がったら nil
	taore: YakushaShigusa.Taore?,
	-- 続いている仕草（目の光・手を取る腕）を止める関数
	shigusa: { () -> () },
	tween: Tween?,
	-- 体が見える状態になるまで消しておく名札
	nafuda: { BillboardGui },
	-- 素材の先読みが済んだか（読めなかった物があっても、読み終えたら true）と、読めなかった物の数
	yometa: boolean,
	shippai: number,
	-- 乗っている置物（船）の名前（Appear の noru。#671）
	noru: string?,
	-- 台本の立ち位置に出ているか（出る前と退場の後は、上空で待たせる。machiaseru）
	deta: boolean,
	-- 体を workspace に入れた時刻（os.clock）
	ireta: number,
}

type Playback = {
	token: number,
	scene: EventScenes.EventScene,
	setting: Setting?,
	actors: { [string]: Actor },
	folder: Folder,
	cameraTween: Tween?,
	-- 隠したプレイヤーの名札
	hiddenTags: { BillboardGui | ParticleEmitter },
	-- 隠した拠点の範囲の板と四辺の線
	kyotenBan: { [BasePart]: boolean },
	-- 最初のカットに切り替えるまで残す、続けて流す前のシーン
	mae: Playback?,
	-- 最初のカットに切り替えるまで、自分の黒で隠しているか
	kuro: boolean,
	-- 今進めている手順の予定の時刻（サーバーの時刻）
	yotei: number,
	-- 出した台詞の数（tojiru で、後の台詞の窓を閉じないため）
	serifu: number,
	-- カメラのそばの台（明かりと効果音を置く）
	soba: BasePart?,
	-- カメラがもう動き始めたショットの名前
	shotMita: { [string]: boolean },
}

type Letterbox = {
	screen: ScreenGui,
	top: Frame,
	bottom: Frame,
	-- 暗転の手順（Anten。#415）の全面の黒。ふだんは透明
	anten: Frame,
}

-- 止める前の自分のキャラクターの歩く速さと跳ぶ高さ
type Frozen = {
	humanoid: Humanoid,
	walkSpeed: number,
	jumpHeight: number,
}

local current: Playback? = nil
local token = 0
local letterbox: Letterbox? = nil
-- 暗転の手順（Anten）で全面を黒へ濃くしている Tween
local antenTween: Tween? = nil
-- 開始のシーンが届くのを、先に出した黒で待っているか（#701）
local sakiKuro = false
local frozen: Frozen? = nil

local startedEvent = Instance.new("BindableEvent")
-- 再生を始めたときに、シーン ID で発火する
EventSceneController.started = startedEvent.Event
local stoppedEvent = Instance.new("BindableEvent")
-- 再生を終えて元に戻したときに発火する
EventSceneController.stopped = stoppedEvent.Event
local narukamiEvent = Instance.new("BindableEvent")
-- 鷹の手順で、役者の Model と動作（Tomaru・Tobitatsu）を渡して発火する。止めるときは nil（#184）
EventSceneController.narukami = narukamiEvent.Event

-- 再生しているか
function EventSceneController.isPlaying(): boolean
	return current ~= nil
end

-- 流しているシーンで、カメラがショット shot へもう動き始めたか（遠くの大軍の列の欄 shot。#699）
function EventSceneController.shotMita(shot: string): boolean
	return current ~= nil and current.shotMita[shot] == true
end

local function getLetterbox(): Letterbox
	if letterbox then
		return letterbox
	end
	local function bar(name: string, anchorY: number): Frame
		return Ui.create("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0, anchorY),
			Position = UDim2.fromScale(0, anchorY),
			Size = UDim2.fromScale(1, 0),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
		})
	end
	local top = bar("Top", 0)
	local bottom = bar("Bottom", 1)
	local anten = Ui.create("Frame", {
		Name = "Anten",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	local screen = Ui.screenGui("Letterbox", Ui.Layer.Letterbox, { anten, top, bottom })
	screen.IgnoreGuiInset = true
	screen.Enabled = false
	local created: Letterbox = { screen = screen, top = top, bottom = bottom, anten = anten }
	letterbox = created
	return created
end

-- 上下の黒帯を出し入れする
local function showLetterbox(visible: boolean)
	local view = getLetterbox()
	if visible then
		view.screen.Enabled = true
	end
	local info = TweenInfo.new(LETTERBOX_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	local size = UDim2.fromScale(1, if visible then LETTERBOX_HEIGHT else 0)
	local tween = TweenService:Create(view.top, info, { Size = size })
	TweenService:Create(view.bottom, info, { Size = size }):Play()
	tween:Play()
	if not visible then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not current then
				view.screen.Enabled = false
			end
		end)
	end
end

-- 自分のキャラクターの歩く速さと跳ぶ高さを 0 にするか、止める前の値に戻す。
-- 戻すのは、止めている間にサーバーが値を変えていない（0 のまま）ときだけ
local function setMovementFrozen(freeze: boolean)
	if freeze then
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and not frozen then
			frozen = { humanoid = humanoid, walkSpeed = humanoid.WalkSpeed, jumpHeight = humanoid.JumpHeight }
			humanoid.WalkSpeed = 0
			humanoid.JumpHeight = 0
		end
		return
	end
	local saved = frozen
	frozen = nil
	if saved and saved.humanoid.Parent then
		if saved.humanoid.WalkSpeed == 0 then
			saved.humanoid.WalkSpeed = saved.walkSpeed
		end
		if saved.humanoid.JumpHeight == 0 then
			saved.humanoid.JumpHeight = saved.jumpHeight
		end
	end
end

-- 操作を止めるか戻す。攻撃などの入力を送らないようにし、移動とジャンプの入力を吸い取って止める
local function setControlsEnabled(enabled: boolean)
	InputController.setEnabled(enabled)
	setMovementFrozen(not enabled)
	if enabled then
		ContextActionService:UnbindAction(FREEZE_ACTION)
	else
		ContextActionService:BindActionAtPriority(FREEZE_ACTION, function()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(FREEZE_INPUTS))
	end
end

-- プレイヤーのキャラクターと名札と武器の粒を自分の画面で隠す。名札と粒は隠したものを覚えておき、元に戻すときに出し直す
local function hideCharacters(playback: Playback)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then
			continue
		end
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("BasePart") or descendant:IsA("Decal") then
				descendant.LocalTransparencyModifier = 1
			elseif (descendant:IsA("BillboardGui") or descendant:IsA("ParticleEmitter")) and descendant.Enabled then
				-- 粒は酉花の武器の毒の滴り（#141）。体を隠しても消えないので止める
				descendant.Enabled = false
				table.insert(playback.hiddenTags, descendant)
			end
		end
	end
end

local function showCharacters(playback: Playback)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then
			continue
		end
		for _, descendant in character:GetDescendants() do
			if descendant:IsA("BasePart") or descendant:IsA("Decal") then
				descendant.LocalTransparencyModifier = 0
			end
		end
	end
	for _, tag in playback.hiddenTags do
		if tag.Parent then
			tag.Enabled = true
		end
	end
	table.clear(playback.hiddenTags)
end

-- 拠点の範囲の板と四辺の線を自分の画面で隠す。後から届いた板も隠せるよう、シーンの間は毎フレーム呼ぶ
local function hideKyotenBan(playback: Playback)
	local markers = workspace:FindFirstChild(KYOTEN_BAN)
	if not markers then
		return
	end
	for _, part in markers:GetDescendants() do
		if part:IsA("BasePart") and not playback.kyotenBan[part] then
			playback.kyotenBan[part] = true
			part.LocalTransparencyModifier = 1
		end
	end
end

local function showKyotenBan(playback: Playback)
	for part in playback.kyotenBan do
		part.LocalTransparencyModifier = 0
	end
	table.clear(playback.kyotenBan)
end

-- 雛形の Animate にあるモーションの ID。folderName は Animate の下のフォルダ（idle、walk）。Animate が無ければ（骨の体）nil
local function animationIdOf(model: Model, folderName: string): string?
	local animate = model:FindFirstChild("Animate")
	local holder = animate and animate:FindFirstChild(folderName)
	local animation = holder and holder:FindFirstChildOfClass("Animation")
	return if animation then animation.AnimationId else nil
end

-- 待機（Idle）と歩き（Movement）の優先度は、戦場の個体（JoninKotaiService）と同じ。立ち姿は優先度が Action 以上の
-- モーションの間は譲るので、アセットの優先度のままにしない（#495）
local function loadTrack(model: Model, animationId: string?, priority: Enum.AnimationPriority): AnimationTrack?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or not animationId then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local created = Instance.new("Animator")
		created.Parent = humanoid
		animator = created
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = animationId
	local ok, track = pcall(function()
		return (animator :: Animator):LoadAnimation(animation)
	end)
	if not ok then
		return nil
	end
	track.Priority = priority
	track.Looped = true
	return track
end

-- 体 model の、読み込みを待つ素材を持つ部品。PreloadAsync が子孫まで読むかは公式の説明に無いので、部品を並べて渡す
-- （SurfaceAppearance は渡しても読まれないので入れない）
local function sozaiOf(model: Model): { Instance }
	local result: { Instance } = {}
	for _, descendant in model:GetDescendants() do
		if
			descendant:IsA("MeshPart")
			or descendant:IsA("DataModelMesh")
			or descendant:IsA("Decal")
			or descendant:IsA("Clothing")
		then
			table.insert(result, descendant)
		end
	end
	return result
end

-- 素材 list を読み終えるまで待ち、読めなかった物の数を返す
local function yomikomu(list: { Instance }): number
	local shippai = 0
	local ok = pcall(function()
		ContentProvider:PreloadAsync(list, function(_, status: Enum.AssetFetchStatus)
			if status ~= Enum.AssetFetchStatus.Success then
				shippai += 1
			end
		end)
	end)
	return if ok then shippai else shippai + 1
end

-- 役者 actor（キャラクター characterId）の体・付ける物の見本 mihon・止まっている間の姿のモーションを読み始める。読み終えたら
-- actor.yometa を立てる
local function sakiyomi(actor: Actor, characterId: string, mihon: Model?)
	task.spawn(function()
		local list = sozaiOf(actor.model)
		if mihon then
			-- 幟と左手の物は出す時に付けるので、体には入っていない（#699）
			for _, sozai in sozaiOf(mihon) do
				table.insert(list, sozai)
			end
		end
		for _, content in
			{ actor.idleId or "", Motions.kamaeContentOf(MotionPlayer.tests(), characterId, "Tachi") or "" }
		do
			if content ~= "" then
				local animation = Instance.new("Animation")
				animation.AnimationId = content
				table.insert(list, animation)
			end
		end
		actor.shippai = yomikomu(list)
		actor.yometa = true
	end)
end

-- 続けて流すシーン（tsugi）の NPC の役者の体を、雛形から読み始めておく
local function tsugiYomi(scene: EventScenes.EventScene, joken: EventScenes.Joken?)
	local tsugi = EventScenes.get(scene.tsugi)
	local templates = ReplicatedStorage:FindFirstChild("Yakusha")
	if not tsugi or not templates then
		return
	end
	for _, name in EventScenes.yakushaOf(tsugi, joken) do
		local template = templates:FindFirstChild(EventScenes.hinagataOf(tsugi, name))
		if template and template:IsA("Model") then
			task.spawn(yomikomu, sozaiOf(template))
		end
	end
end

local function nafudaMiseru(playback: Playback, actor: Actor, miseru: boolean)
	for _, tag in actor.nafuda do
		tag.Enabled = miseru and not playback.scene.nafudaNashi
	end
end

-- 雛形を写して役者を作る。まだ出さない。mihon は、台本でこの役者に付ける物の見本（YakushaKazari.mihonOf。先に読む）
local function createActor(characterId: string, mihon: Model?): Actor?
	local templates = ReplicatedStorage:WaitForChild("Yakusha", TEMPLATE_TIMEOUT)
	local template = templates and templates:WaitForChild(characterId, TEMPLATE_TIMEOUT)
	if not template or not template:IsA("Model") then
		warn(`EventSceneController: 役者 {characterId} の雛形が ReplicatedStorage.Yakusha に無い`)
		return nil
	end
	local model = template:Clone()
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	local animate = model:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then
		animate.Enabled = false
	end
	local nafuda: { BillboardGui } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("BillboardGui") and descendant.Enabled then
			descendant.Enabled = false
			table.insert(nafuda, descendant)
		end
	end
	root.Anchored = true
	model.PrimaryPart = root
	TachiKarada.tsukeru(model)
	local actor: Actor = {
		model = model,
		root = root,
		home = root.CFrame,
		muki = root.CFrame.Rotation,
		idleId = Motions.locomotionContentOf("Idle", animationIdOf(model, "idle")),
		walkId = Motions.locomotionContentOf("Walk", animationIdOf(model, "walk")),
		runId = Motions.locomotionContentOf("Run", animationIdOf(model, "run")),
		idle = nil,
		walk = nil,
		run = nil,
		taore = nil,
		shigusa = {},
		tween = nil,
		nafuda = nafuda,
		yometa = false,
		shippai = 0,
		deta = false,
		ireta = os.clock(),
	}
	sakiyomi(actor, characterId, mihon)
	return actor
end

-- 水平の向き。上下の成分しか無ければ北
local function flatten(direction: Vector3): Vector3
	local flat = Vector3.new(direction.X, 0, direction.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
end

-- 地面から HumanoidRootPart の中心までの高さ
local function liftOf(actor: Actor): number
	local humanoid = actor.model:FindFirstChildOfClass("Humanoid")
	return (if humanoid then humanoid.HipHeight else 2) + actor.root.Size.Y / 2
end

-- 出番の前の役者 name を、立ち位置の真上の上空（Config.luau の EventSceneMachi 節の Takasa）に置いて待たせる（#521）。骨の体は
-- workspace に入れてから描かれるまでに約 0.3〜0.4 秒かかり、動かすだけなら描かれたままなので、シーンの始めに入れておく。
-- 真上なら立ち姿の速さ（TachiKarada.hayasaOf。水平だけ）は、出す時も 0 のまま
local function machiaseru(playback: Playback, name: string)
	local actor = playback.actors[name]
	local setting = playback.setting
	local mark = if setting then setting.yakusha[name] else nil
	if not actor or not mark then
		return
	end
	actor.deta = false
	local position = mark.Position
	actor.model:PivotTo(
		CFrame.lookAt(position, position + flatten(mark.LookVector)) + Vector3.yAxis * Config.EventSceneMachi.Takasa
	)
	if not actor.model.Parent then
		actor.model.Parent = playback.folder
		actor.ireta = os.clock()
	end
	if not actor.idle then
		actor.idle = loadTrack(actor.model, actor.idleId, Enum.AnimationPriority.Idle)
		actor.walk = loadTrack(actor.model, actor.walkId, Enum.AnimationPriority.Movement)
		actor.run = loadTrack(actor.model, actor.runId, Enum.AnimationPriority.Movement)
	end
	if actor.idle then
		-- 初めて流す待機は溶かし込まない（#521）
		actor.idle:Play(0)
	end
end

-- 役者 actor に、芝居の動き mei（Ugoki の SHIBAI）を、手順の予定の時刻から流す
local function shibai(playback: Playback, actor: Actor, mei: string)
	local characterId = actor.model:GetAttribute("CharacterId")
	if type(characterId) ~= "string" or not Ugoki.clipOf(characterId, mei) then
		warn(`EventSceneController: {tostring(characterId)} に芝居の動き {mei} が無い`)
		return
	end
	actor.model:SetAttribute(Ugoki.MEI, mei)
	actor.model:SetAttribute(Ugoki.AT, playback.yotei)
end

-- 役者 actor の続いている仕草（芝居の動き・目の光・手を取る腕・倒れた姿）を終える
local function shigusaYameru(actor: Actor)
	Ugoki.kesu(actor.model)
	for _, yameru in actor.shigusa do
		yameru()
	end
	table.clear(actor.shigusa)
	if actor.taore then
		actor.taore.track:Stop(0)
		actor.taore = nil
	end
end

-- 役者 actor の手の武器（雛形の Buki）を見せるか、消すか
local function bukiMiseru(actor: Actor, miseru: boolean)
	local buki = actor.model:FindFirstChild("Buki")
	for _, part in if buki then buki:GetDescendants() else {} do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if miseru then 0 else 1
		end
	end
	if buki and buki:IsA("BasePart") then
		buki.LocalTransparencyModifier = if miseru then 0 else 1
	end
end

local function appear(playback: Playback, step: EventScenes.Step)
	local name = step.yakusha or ""
	local actor = playback.actors[name]
	if actor then
		bukiMiseru(actor, not step.sude)
		YakushaKazari.hata(actor.model, actor.root, liftOf(actor), step.hata)
		YakushaKazari.motsu(actor.model, step.motsu)
	end
	local setting = playback.setting
	local mark = if setting then setting.yakusha[name] else nil
	if actor and step.noru then
		-- 船の上に出す（#671）。船が無ければ出さない
		local fune = ShiinDogu.monoOf(if setting then setting.kukaku else nil, step.noru)
		if fune then
			local za = Fune.zaOf(step.za or 1)
			actor.root.CFrame = fune:GetPivot()
				* CFrame.new(za.x, za.y + liftOf(actor), za.z)
				* CFrame.Angles(0, math.rad(step.muki or 0), 0)
			actor.home = actor.root.CFrame
			actor.muki = fune:GetPivot().Rotation
			actor.deta = true
			actor.noru = step.noru
		end
		return
	end
	if not actor or not mark then
		return
	end
	actor.noru = nil
	local basho = CFrame.lookAt(mark.Position, mark.Position + flatten(mark.LookVector))
		* CFrame.new(step.x or 0, 0, -(step.z or 0))
	local position = basho.Position
	actor.muki = basho.Rotation
	actor.model:PivotTo(basho * CFrame.Angles(0, math.rad(step.muki or 0), 0))
	Ground.placeCharacter(actor.model, position.X, position.Z, position.Y + GROUND_SEARCH)
	actor.home = actor.root.CFrame
	actor.deta = true
	if step.taoreta then
		actor.taore = actor.taore or YakushaShigusa.taoreru(actor.model)
		if actor.taore then
			actor.root.CFrame = actor.home + Vector3.yAxis * YakushaShigusa.taoreAge(liftOf(actor))
		end
	end
end

local function exit(playback: Playback, step: EventScenes.Step)
	local name = step.yakusha or ""
	local actor = playback.actors[name]
	if not actor then
		return
	end
	if step.kemuri and actor.deta then
		KemuriDama.dasu(actor.root.Position, playback.folder)
	end
	shigusaYameru(actor)
	ShiinDogu.oriru(actor.root)
	actor.noru = nil
	if actor.tween then
		actor.tween:Cancel()
	end
	nafudaMiseru(playback, actor, false)
	machiaseru(playback, name)
end

-- 置いた役者 actors の体が見える状態になるまで待つ。全員の素材を読み終えてから、Config.luau の EventSceneMachi 節の Koma
-- コマを描き、同じ数だけ物理のコマも進んだら true（立ち姿は物理を進める前に骨へ書かれ、武器種の構えのトラックは出た次の
-- コマから流れる）。体を workspace に入れてから Ireru 秒たつのも待つ（骨の体が描かれるまでの秒）。jogen 秒が過ぎたか、シーンが終わったら待つのをやめて false。2 つ目は描いたコマの数
local function mieruMatsu(playback: Playback, actors: { Actor }, jogen: number): (boolean, number)
	local koma = Config.EventSceneMachi.Koma
	local shimekiri = os.clock() + jogen
	local byoga, butsuri = 0, 0
	local yometa, mieru = false, false
	-- 描画が止まっている間（ウィンドウの最小化など）は PreRender が来ないので、来るのを待たずに数だけ数える
	local connection = RunService.PreRender:Connect(function()
		byoga += 1
	end)
	while token == playback.token do
		if not yometa then
			yometa = true
			for _, actor in actors do
				yometa = yometa and actor.yometa and os.clock() - actor.ireta >= Config.EventSceneMachi.Ireru
				yometa = yometa and (actor.taore == nil or actor.taore.kimatta())
			end
			-- 読み終える前に描いたコマは、体が写っているとは限らないので数えない
			byoga = 0
		end
		if yometa and byoga >= koma and butsuri >= koma then
			mieru = true
			break
		elseif os.clock() >= shimekiri then
			break
		end
		RunService.Heartbeat:Wait()
		butsuri += 1
	end
	connection:Disconnect()
	return mieru, byoga
end

-- 役者を、立ち位置から見て右へ x・前へ z スタッドの位置へ time 秒で歩かせる（hashiru なら走らせ、mei があれば芝居の動きで歩かせる）
local function move(playback: Playback, step: EventScenes.Step)
	local actor = playback.actors[step.yakusha or ""]
	if not actor or not actor.deta then
		return
	end
	local from = actor.root.Position
	local target = (actor.home * CFrame.new(step.x or 0, 0, -(step.z or 0))).Position
	local lift = liftOf(actor)
	local groundY = Ground.heightAt(target.X, target.Z, target.Y + GROUND_SEARCH) or (from.Y - lift)
	local destination = Vector3.new(target.X, groundY + lift, target.Z)
	local facing = flatten(destination - from)
	if actor.tween then
		actor.tween:Cancel()
	end
	local time = math.max(step.time or 0, 0.01)
	if step.mei then
		-- 芝居の動きは予定の時刻から数えるので、手順が遅れて進んだ分だけ先の位置から歩かせる（足が滑らない）
		local okure = math.clamp(workspace:GetServerTimeNow() - playback.yotei, 0, time - 0.01)
		from = from:Lerp(destination, okure / time)
		time -= okure
		shibai(playback, actor, step.mei)
	end
	actor.root.CFrame = CFrame.lookAt(from, from + facing)
	local tween = TweenService:Create(
		actor.root,
		TweenInfo.new(time, Enum.EasingStyle.Linear),
		{ CFrame = CFrame.lookAt(destination, destination + facing) }
	)
	actor.tween = tween
	local walk = if step.mei then nil elseif step.hashiru then actor.run or actor.walk else actor.walk
	if walk then
		walk:Play()
	end
	tween.Completed:Once(function()
		if walk then
			walk:Stop()
		end
	end)
	tween:Play()
end

local function moveCamera(playback: Playback, step: EventScenes.Step)
	local setting = playback.setting
	local target = if setting and step.shot then setting.camera[step.shot] else nil
	if not target then
		return
	end
	playback.shotMita[step.shot or ""] = true
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	if playback.cameraTween then
		playback.cameraTween:Cancel()
		playback.cameraTween = nil
	end
	local time = step.time or 0
	Gakaku.kotei(step.fov)
	ShiinDogu.cameraOrosu()
	local noru = if setting and step.noru then ShiinDogu.monoOf(setting.kukaku, step.noru) else nil
	if noru then
		ShiinDogu.cameraNoseru(noru, target, time)
		return
	end
	if time > 0 then
		local tween = TweenService:Create(
			camera,
			TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ CFrame = target }
		)
		playback.cameraTween = tween
		tween:Play()
	else
		camera.CFrame = target
	end
end

-- 会話窓に台詞を出す。出撃した人数より後ろのプレイヤーの台詞は出さない
local function say(playback: Playback, step: EventScenes.Step)
	local speaker = step.speaker
	local text = step.text
	if not speaker or not text then
		return
	end
	local characterId: string? = speaker
	if EventScenes.playerIndexOf(speaker) then
		characterId = if playback.setting then playback.setting.characters[speaker] else nil
	end
	if not characterId then
		return
	end
	local hyojo: RemoteSchema.Hyojo = step.hyojo or "Tsujo"
	-- 出す文は今の言語の表から引き、表示時間は台本の文の長さのまま（全員が同じ時刻に次の手順へ進む。#393）
	task.spawn(
		Dialogue.say,
		characterId,
		hyojo,
		EventScenes.hyojiOf(playback.scene.id, step),
		false,
		EventScenes.serifuTimeOf(step)
	)
	playback.serifu += 1
	local ban = playback.serifu
	if step.tojiru then
		task.delay(EventScenes.serifuTimeOf(step), function()
			if current == playback and playback.serifu == ban then
				Dialogue.close()
			end
		end)
	end
end

-- 出ている役者の仕草の手順（Okiru・MeHikari・Tsukamu・UdeOrosu・Shibai・Muku。#590・#611・#687）
local function shigusa(playback: Playback, step: EventScenes.Step)
	local actor = playback.actors[step.yakusha or ""]
	if not actor or not actor.deta then
		return
	end
	local time = step.time or 0
	if step.kind == "Shibai" then
		shibai(playback, actor, step.mei or "")
	elseif step.kind == "Muku" then
		if actor.tween then
			actor.tween:Cancel()
		end
		local tween = TweenService:Create(
			actor.root,
			TweenInfo.new(math.max(time, 0.01), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ CFrame = CFrame.new(actor.root.Position) * actor.muki * CFrame.Angles(0, math.rad(step.muki or 0), 0) }
		)
		actor.tween = tween
		tween:Play()
	elseif step.kind == "Okiru" then
		if actor.taore then
			actor.tween = YakushaShigusa.okiru(actor.model, actor.taore, actor.home, time)
			actor.taore = nil
		end
	elseif step.kind == "MeHikari" then
		table.insert(actor.shigusa, YakushaShigusa.meHikari(actor.model, playback.folder, time, step.bai))
	elseif step.kind == "UdeOrosu" then
		table.insert(actor.shigusa, YakushaShigusa.udeOrosu(actor.model, time))
	elseif step.kind == "Tsukamu" then
		local aite = playback.actors[step.aite or ""]
		if aite and aite.deta then
			local yameru = YakushaShigusa.tsukamu(actor.model, aite.model, time)
			table.insert(actor.shigusa, yameru)
			table.insert(aite.shigusa, yameru)
		end
	end
end

-- 場の仕掛け（#660）。落とす物が区画に無ければ、出力に残して先へ進める。戦闘中にもう落ちた物（#666）は、爆発も出さずに先へ進める
local function shikake(playback: Playback, step: EventScenes.Step)
	local time = step.time or 0
	local kukaku = if playback.setting then playback.setting.kukaku else nil
	if step.kind == "Hakobu" then
		local mono = ShiinDogu.monoOf(kukaku, step.mono)
		if not mono then
			warn(`EventSceneController: 区画 {tostring(kukaku)} に動かす物 {tostring(step.mono)} が無い`)
			return
		end
		local noru: { BasePart } = {}
		for _, actor in playback.actors do
			if actor.deta and actor.noru == step.mono then
				table.insert(noru, actor.root)
			end
		end
		ShiinDogu.hakobu(mono, step.x or 0, step.z or 0, time, step.kasoku, noru)
		return
	end
	if kukaku and step.mono and ShiinDogu.ochitaKa(kukaku, step.mono) then
		return
	end
	local naka = if kukaku and step.mono then ShiinDogu.kuzusu(kukaku, step.mono, time) else nil
	if naka then
		BakuhatsuController.dasu(naka, Config.EventSceneDogu.Kuzusu.Hankei)
	else
		warn(`EventSceneController: 区画 {tostring(kukaku)} に落とす物 {tostring(step.mono)} が無い`)
	end
end

-- 効果音を、カメラのそばの台から鳴らす（シーンを片付けると、台と一緒に止まる）
local function oto(playback: Playback, step: EventScenes.Step)
	local soba = playback.soba
	if soba and step.oto then
		SoundPlayer.playAt(step.oto, soba, step.onryo)
	end
end

local function execute(playback: Playback, step: EventScenes.Step)
	if step.kind == "Camera" then
		moveCamera(playback, step)
	elseif step.kind == "Appear" then
		appear(playback, step)
	elseif step.kind == "Exit" then
		exit(playback, step)
	elseif step.kind == "Move" then
		move(playback, step)
	elseif SHIGUSA[step.kind] then
		shigusa(playback, step)
	elseif step.kind == "Kuzusu" or step.kind == "Hakobu" then
		shikake(playback, step)
	elseif step.kind == "Oto" then
		oto(playback, step)
	elseif step.kind == "Kyoku" then
		BgmOnryo.sageru(KYOKU, step.bai or 1, step.time or 0, KYOKU_TAMOTSU, 0)
	elseif step.kind == "Serifu" then
		say(playback, step)
	elseif step.kind == "Anten" then
		-- 全面を time 秒で黒へ（片付けるまで黒のまま。stop で透明へ戻す）。ake なら黒から明ける
		local view = getLetterbox()
		view.screen.Enabled = true
		local info = TweenInfo.new(math.max(step.time or 0, 0), Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		local tween = TweenService:Create(view.anten, info, { BackgroundTransparency = if step.ake then 1 else 0 })
		antenTween = tween
		tween:Play()
	elseif step.kind == "Narukami" then
		local actor = playback.actors[step.yakusha or ""]
		if actor then
			narukamiEvent:Fire(actor.model, step.dousa or "Tomaru")
		end
	end
end

-- シーンの役者を片付ける（残していた前のシーンの役者も）
local function katazukeru(playback: Playback)
	for _, actor in playback.actors do
		shigusaYameru(actor)
		actor.model:Destroy()
	end
	playback.folder:Destroy()
	if playback.mae then
		katazukeru(playback.mae)
		playback.mae = nil
	end
end

-- 最初のカットに切り替えた。残していた前のシーンの役者を片付け、自分の黒を明ける（2 回目からは何もしない）
local function saishoKirikaeta(playback: Playback)
	if playback.mae then
		katazukeru(playback.mae)
		playback.mae = nil
	end
	if not playback.kuro then
		return
	end
	playback.kuro = false
	-- 同じ時刻に暗転の手順（Anten）があれば、そちらに任せる
	if not antenTween then
		local info = TweenInfo.new(Config.Anten.Fade, Enum.EasingStyle.Linear)
		local tween = TweenService:Create(getLetterbox().anten, info, { BackgroundTransparency = 1 })
		antenTween = tween
		tween:Play()
	end
end

-- 再生を終えて元に戻す。tsuzuku が true なら（続けて次のシーンを始める）、役者は片付けずに残す
local function stop(tsuzuku: boolean?)
	local playback = current
	if not playback then
		return
	end
	current = nil
	token += 1
	narukamiEvent:Fire(nil)
	ShiinDogu.cameraOrosu()
	Gakaku.kotei(nil)
	BgmOnryo.modosu(KYOKU, Config.EventSceneDogu.Kyoku.Modoshi)
	Dialogue.close()
	KaoSakiyomi.motsuScene({})
	if playback.cameraTween then
		playback.cameraTween:Cancel()
	end
	for _, actor in playback.actors do
		if actor.tween then
			actor.tween:Cancel()
		end
	end
	if not tsuzuku then
		katazukeru(playback)
	end
	RunService:UnbindFromRenderStep(HIDE_STEP)
	showCharacters(playback)
	showKyotenBan(playback)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	if antenTween then
		antenTween:Cancel()
		antenTween = nil
	end
	if letterbox then
		letterbox.anten.BackgroundTransparency = 1
	end
	showLetterbox(false)
	HUDController.setVisible(true)
	setControlsEnabled(true)
	stoppedEvent:Fire()
end

-- 役者を用意して、台本の手順を開始時刻からの時刻どおりに進める
local function run(playback: Playback)
	local myToken = playback.token
	local setting = playback.setting
	local joken = if setting then setting.joken else nil
	for _, name in EventScenes.yakushaOf(playback.scene, joken) do
		local characterId = if setting then setting.characters[name] else nil
		if characterId then
			local actor = createActor(characterId, YakushaKazari.mihonOf(playback.scene, name))
			if token ~= myToken then
				if actor then
					actor.model:Destroy()
				end
				return
			end
			if actor then
				playback.actors[name] = actor
				machiaseru(playback, name)
				-- 倒れた姿で出る役者は、上空で待つ間に姿を作っておく
				if EventScenes.taoreteDeru(playback.scene, name) then
					actor.taore = YakushaShigusa.taoreru(actor.model)
				end
			end
		end
	end
	tsugiYomi(playback.scene, joken)
	local startedAt = if setting then setting.startedAt else workspace:GetServerTimeNow()
	local nagasa = EventScenes.durationOf(playback.scene, joken)
	local function susumeru(step: EventScenes.Step)
		local ok, err = pcall(execute, playback, step)
		if not ok then
			warn(`EventSceneController: {playback.scene.id} の {step.kind} を進められなかった: {err}`)
		end
	end
	local items = EventScenes.schedule(playback.scene, joken)
	local index = 1
	while index <= #items do
		local at = items[index].at
		local delay = startedAt + at - workspace:GetServerTimeNow()
		if delay > 0 then
			task.wait(delay)
		end
		if token ~= myToken then
			return
		end
		playback.yotei = startedAt + at
		-- 同じ時刻の手順の束
		local last = index
		local kirikae = items[index].step.kind == "Camera"
		while last < #items and items[last + 1].at == at do
			last += 1
			kirikae = kirikae or items[last].step.kind == "Camera"
		end
		-- 手順を進める。まだ出ていなかった役者を出したら、その役者を返す
		local function dasu(step: EventScenes.Step): Actor?
			local actor = if step.kind == "Appear" then playback.actors[step.yakusha or ""] else nil
			local hatsu = actor ~= nil and not actor.deta
			susumeru(step)
			return if actor and hatsu and actor.deta then actor else nil
		end
		-- カメラを切り替える束では、まだ出ていない役者を先に置き、体が見える状態を待ってから残りを進める（#521）
		local saki: { [number]: boolean } = {}
		local oita: { Actor } = {}
		if kirikae then
			for i = index, last do
				local step = items[i].step
				local actor = if step.kind == "Appear" then playback.actors[step.yakusha or ""] else nil
				if actor and not actor.deta then
					saki[i] = true
					if dasu(step) then
						table.insert(oita, actor)
					end
				elseif step.kind == "Shibai" then
					-- 今出した役者の芝居の動きは、見せる前から流しておく（構えから動きへ移る所を見せない）
					local deta = playback.actors[step.yakusha or ""]
					if deta and table.find(oita, deta) then
						saki[i] = true
						susumeru(step)
					end
				end
			end
		end
		local mieta = false
		if #oita > 0 then
			-- 次の手順の時刻（後ろに無ければシーンの終わり）を越えて待たない
			local tsugiAt = if last < #items then items[last + 1].at else nagasa
			local nokori = startedAt + tsugiAt - workspace:GetServerTimeNow()
			local hajime = os.clock()
			local byoga
			mieta, byoga = mieruMatsu(playback, oita, math.min(Config.EventSceneMachi.Jogen, nokori))
			if token ~= myToken then
				return
			end
			local yometa, shippai = 0, 0
			for _, actor in oita do
				yometa += if actor.yometa then 1 else 0
				shippai += actor.shippai
			end
			print(
				string.format(
					"[SceneKeisoku] scene=%s at=%.2f okure=%.2f machi=%.2f byoga=%d yomi=%d/%d shippai=%d riyu=%s",
					playback.scene.id,
					at,
					workspace:GetServerTimeNow() - startedAt - at,
					os.clock() - hajime,
					byoga,
					yometa,
					#oita,
					shippai,
					if mieta then "Mieta" else "Jogen"
				)
			)
		end
		local nafudaMachi: { Actor } = if mieta then {} else table.clone(oita)
		if mieta then
			for _, actor in oita do
				nafudaMiseru(playback, actor, true)
			end
		end
		for i = index, last do
			if not saki[i] then
				local actor = dasu(items[i].step)
				if actor then
					table.insert(nafudaMachi, actor)
				end
			end
		end
		saishoKirikaeta(playback)
		-- カメラを切り替えずに出した役者と、上限で切り替えたカットの役者の名札は、体が見える状態になってから（長くても上限の
		-- 秒の後に）出す
		for _, actor in nafudaMachi do
			task.spawn(function()
				mieruMatsu(playback, { actor }, Config.EventSceneMachi.Jogen)
				if token == myToken and actor.deta then
					nafudaMiseru(playback, actor, true)
				end
			end)
		end
		index = last + 1
	end
	saishoKirikaeta(playback)
	-- 台本を終えたら、フェーズが変わるまで最後の画面のまま待つ
	local remaining = startedAt + nagasa + END_TIMEOUT - workspace:GetServerTimeNow()
	if remaining > 0 then
		task.wait(remaining)
	end
	if token == myToken then
		stop()
	end
end

-- 先に出した黒を外す。シーンを流している間は何もしない（黒はシーンの側が明ける）
local function sakiKuroHazusu()
	if not sakiKuro then
		return
	end
	sakiKuro = false
	if not current then
		local view = getLetterbox()
		view.anten.BackgroundTransparency = 1
		view.screen.Enabled = false
	end
end

-- 出撃の幕が明け始めた。開始のシーンがこれから届くなら、届くまで黒で待つ
local function sakiKuroDasu()
	local party = PartyClient.get()
	if current or sakiKuro or not party or party.phase ~= "EventScene" then
		return
	end
	sakiKuro = true
	local view = getLetterbox()
	view.anten.BackgroundTransparency = 0
	view.screen.Enabled = true
	task.delay(Config.EventSceneMachi.Hajimari, sakiKuroHazusu)
end

local function start(sceneId: string, setting: Setting?)
	local scene = EventScenes.get(sceneId)
	if not scene then
		stop()
		warn(`EventSceneController: イベントシーン {sceneId} は EventScenes.luau の表に無い`)
		return
	end
	-- 話者の顔を読み始める（待たない。#527）
	local washa = Washa.ofScene(sceneId, if setting then setting.characters else nil)
	KaoSakiyomi.yomuWasha(washa)
	local mae = current
	-- 前のシーンが暗転の手順（Anten）の黒で終わっていたか、先に黒を出していたら、黒のまま次の最初のカットまでつなぐ
	local kurai = sakiKuro or (mae ~= nil and getLetterbox().anten.BackgroundTransparency < 1)
	sakiKuro = false
	stop(true)
	-- 終わるまで描き続ける。読んだだけの顔は、台詞の窓の頭の約 0.4 秒が空になる（#687）
	KaoSakiyomi.motsuScene(washa)
	token += 1
	local folder = Instance.new("Folder")
	folder.Name = "EventSceneYakusha"
	folder.Parent = workspace
	local playback: Playback = {
		token = token,
		scene = scene,
		setting = setting,
		actors = {},
		folder = folder,
		cameraTween = nil,
		hiddenTags = {},
		kyotenBan = {},
		mae = mae,
		-- 出撃の暗転の幕がまだ残っている（明けるフェードの間も）
		kuro = scene.steps ~= nil
			and setting ~= nil
			and (kurai or AntenClient.dashiteiru() or scene.kuroHajime == true),
		yotei = 0,
		serifu = 0,
		soba = nil,
		shotMita = {},
	}
	current = playback
	ShiinDogu.modosu()
	setControlsEnabled(false)
	HUDController.setVisible(false)
	showLetterbox(true)
	if playback.kuro then
		getLetterbox().anten.BackgroundTransparency = 0
		-- 役者の雛形が届かない・準備に失敗したときも、黒のまま残さない
		task.delay(TEMPLATE_TIMEOUT + Config.EventSceneMachi.Jogen, function()
			if current == playback then
				saishoKirikaeta(playback)
			end
		end)
	elseif kurai then
		getLetterbox().anten.BackgroundTransparency = 1
	end
	if scene.steps and setting then
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		playback.soba = ShiinDogu.soba(folder, scene.hojo == true)
		hideCharacters(playback)
		hideKyotenBan(playback)
		RunService:BindToRenderStep(HIDE_STEP, Enum.RenderPriority.Camera.Value + 1, function()
			if current == playback then
				hideCharacters(playback)
				hideKyotenBan(playback)
			end
		end)
	end
	task.spawn(run, playback)
	startedEvent:Fire(sceneId)
end

-- 届いた役者とカメラの位置を確かめる。形が違えば nil
local function toSetting(value: unknown): Setting?
	if type(value) ~= "table" then
		return nil
	end
	local setting = value :: { [string]: any }
	if
		type(setting.startedAt) ~= "number"
		or type(setting.camera) ~= "table"
		or type(setting.yakusha) ~= "table"
		or type(setting.characters) ~= "table"
	then
		return nil
	end
	return setting :: any
end

function EventSceneController.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlayEventScene") :: RemoteEvent
	remote.OnClientEvent:Connect(function(sceneId: unknown, setting: unknown)
		if type(sceneId) ~= "string" then
			return
		end
		start(sceneId, toSetting(setting))
	end)
	AntenClient.mieta:Connect(sakiKuroDasu)
	PartyClient.changed:Connect(function(state: RemoteSchema.PartyState)
		if state.phase ~= "EventScene" then
			sakiKuroHazusu()
		end
		if current and state.phase ~= "EventScene" then
			stop()
		end
		if state.phase == "Lobby" then
			ShiinDogu.modosu()
		end
	end)
end

return EventSceneController
