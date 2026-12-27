--!strict
-- プレイヤーの行動の状態遷移。Remotes.Action の入力を受け、行動の開始・先行入力・終了と、被弾による中断を扱う。
-- 状態遷移は ReplicatedStorage.Shared.ActionState が計算し、タイムラインは Config.luau の Action 節にある。
-- 攻撃の中身は CombatService が register で行動ごとに登録する。被ダメージの窓口は DamageService にある。
-- 敵のサービスが被ダメージの窓口を呼び、CombatService が敵を攻撃できるよう、ここは敵のサービスを require しない。
--
-- - 行動と引数は Actions.validate で確かめ、不正な値は捨てる
-- - 行動を始めるたびに、キャラクターの Attribute の Action・ActionStep・ActionDuration・ActionStartedAt を書く。
--   クライアントのモーションの再生は、最後に書く ActionStartedAt の変化を見て残りを読む
-- - 地上の攻撃（通常攻撃とチャージ攻撃）・奥義・ガード・被弾の反応の最中は歩き・ジャンプ・向きの変更を止める。
--   地上の攻撃の最中は、段の前進と、クライアントの入力の方向への小さな向きの補正と
--   横の調整（CombatService が置く Push.steer の拘束。#99 の PM判断 2026-10-23）だけで動き、自由に走らない
-- - 空中の通常攻撃とチャージ攻撃は捨てる（ジャンプ攻撃は無い。#141 の PM判断 2026-11-02 16:12）。押しっぱなしの通常攻撃は、
--   着地した後の送り直しで始まる
-- - 通常攻撃とチャージ攻撃の入力に添えた移動の方向は、最後に受け取ったものを kogekiDirectionOf で返す（#99。CombatService が
--   段の始めの向きに使う）。方向を入れずに押したか不正なら nil
-- - ガードは押している間続き、離すと終わる。攻撃の最中に押したガードはキャンセル受付から始まる。
--   ほかの行動が終わったときにまだ押していれば、ガードに戻る。ガードで受けた硬直の間に離しても、硬直は縮めずに明けるのを待つ
--   （その間の被弾はガードしていないときと同じ。DamageService が isGuardHeld で決める。#56 の PM判断 2026-10-27 13:51 の2）
-- - ガードを押している間のチャージ攻撃の入力は、ガードカウンターの試行だけにし、通常のチャージ攻撃にしない
--   （#56 の PM判断 2026-10-24 13:34。受付の判断は ReplicatedStorage.Shared.GuardCounter、値は Config.luau の GuardCounter 節）。
--   正面のガードの成功（DamageService が guardSeiko で知らせる）の先行 Senko 秒・後 Ato 秒に押したら、今の行動とガードで受けた
--   硬直を捨てて反撃（GuardCounter。中身は CombatService が register で登録する）を始める。外れたらガードのまま。
--   反撃が終わったときにガードを押したままならガードに戻る。ガードを離した後のチャージ攻撃は今までどおり C1〜C6。
--   試行とガードの成功の結果は、プレイヤーごとに新しいものから COUNTER_LOG_MAX 件を覚える（guardCounterOf。窓口の DumpGuardCounter）。
--   反撃の案（約1秒か短縮か）は workspace の Attribute の GuardCounterAn で選ぶ（窓口の SetGuardCounterAn。#56 の PM判断 2026-11-09）。
--   戦闘の行動を受け付けない間（イベントシーン・決着・リザルト・ロビーと待機中の人）に入ったら、反撃は最後まで進めずに打ち切る
--   （無敵と未発生の判定を残さない。#56 の PM判断 2026-11-09）
-- - 緊急回避はガードの最中だけ出せ、入れた方向へサーバーの拘束で動かす。続けて出すほど後隙が伸びる
--   （計算は ReplicatedStorage.Shared.KinkyuKaihi）。出したときにプレイヤーの位置で効果音（KinkyuKaihi）を鳴らす。
--   ガードを押したまま、ガードで受けた硬直の間に届いた緊急回避は先行入力にし、硬直が明けてガードへ戻った後に1回だけ出す
--   （#56 の PM判断 2026-10-27 13:51 の1。受けるかは KinkyuKaihi.isUketsuke で、先行入力を始める時点の行動でも確かめる）。
--   ガードを離したら先行入力の緊急回避も捨てる。被弾の中断・イベントシーン・時間切れで捨てるのは、ほかの先行入力と同じ。
--   ただし、ガードを押したまま正面で受け直した（ガードで受けた硬直をやり直した）ときは、先行入力の緊急回避を捨てずに持ち越し、
--   入力したときの硬直が明けていた時刻に、受け直した硬直を打ち切って1回だけ出す（KinkyuKaihi.isUkenaoshi と
--   ActionState.interruptKeeping。#56 の PM判断 2026-10-27 15:48。期限は入力した時刻から数え、受け直しで延ばさない）
-- - 押しっぱなしの通常攻撃の送り直し（クライアントが2回目から印を付ける。Actions.isSaisou）は、先行入力に緊急回避を
--   持っている間（#56 の PM判断 2026-10-27 15:48）と、地上で先行入力にチャージ攻撃を持っている間（#137 の PM判断 2026-10-30）は
--   捨て、先行入力を上書きしない（Actions.isSaisouMushi）。印の無い通常攻撃（押し始め・押し直し・印を送らないクライアント）と、ほかの先行入力（ガード・
--   奥義など）は今までどおり1つの枠で後の入力が勝ち、期限切れ・被弾の中断・戦闘のフェーズの外で捨てるのも今までどおり
-- - 通常攻撃を離した知らせ（Actions.AttackHanasu。クライアントが押していた入力を全部離したときに1回送る）が届いたら、
--   押しっぱなしの送り直しだけで入った先行入力の通常攻撃を捨てる（ActionState.hanasu。#88 の PM判断 2026-11-19 15:45。
--   短く押した1回で、離した後に次の段まで出さない）。押し始め・押し直しで入れた先行入力（送り直しが重なっても）と、
--   ほかの行動の先行入力は残す。押したまま段の受付が来れば今までどおり続く。捨てるだけなので戦闘の外でも受ける
-- - イベントシーンのフェーズの間は行動を受け付けない。ガードを離す入力だけは受け、押したままにならないようにする。
--   受けておいた先行入力も捨て、ガードを押したままでもガードに戻さない（始まっていた行動は最後まで進める）
-- - ロビーとリザルトのフェーズの間と、待機中の人（出撃中に入ってロビーで待つ人）からも、ガードを離す入力のほかは受け付けない。
--   タイトル画面や出撃前の画面の操作のボタンで、後ろの奥義や攻撃が出て奥義ゲージが減らないように（#148。窓口の Action も同じ）。
--   戦闘の最中に受けておいた先行入力も、戦闘のフェーズを離れたら（決着の止めの一撃の最中に入れた次の攻撃や奥義も）捨て、
--   リザルトの裏で始めない（#109 の PM判断 2026-10-29 09:45。始まっていた行動は最後まで進める）
-- - 吹き飛ばす当たりで飛んでいる間は、nobasuHanno で反応の終わりを延ばす（#108 の PM判断 2026-11-04 21:04。着地の前に起き上がらない）
-- - 秘計の枚の番号は、onHikei で登録した関数（HikeiService）に渡す。行動の状態遷移には入れない
-- - 攻撃（通常攻撃・チャージ攻撃・奥義）を始めると決まったら、中身（当たり判定・奥義ゲージの消費）より先に
--   onOffense で登録した関数を呼ぶ（再出撃の保護を先に外し、守られたまま攻撃できないようにする。DamageService）。
--   出せなかった入力（ストック0の奥義、ダウン中の奥義、空中のチャージ攻撃など）では呼ばない（#117 の PM判断 10/18）。
--   秘計は HikeiService が発動を決めたときに beginOffense を呼ぶ
-- - 受け取った行動は、プレイヤーごとに新しいものから RECEIVED_MAX 件を覚え、窓口の DumpAction で返す
--   （スマホの操作ボタンなど、入力から Remotes.Action が届いたことを確かめるため）
-- - 窓口の SetTouchControls で、スマホの戦闘の操作ボタンを出すかを Player の Attribute の TouchControls に書く
-- - 窓口の SetScreenSize で、本人の画面の配置に使う画面の大きさを Player の Attribute（SmallScreen.SIZE_ATTRIBUTE）に書く
--   （Studio でスマホの小さい画面の配置を確かめる用。デバイスエミュレーターを使わずに、安全な範囲の左上にその大きさで並ぶ）
-- - 窓口の SetSumaho で、本人の画面をスマホの小さい画面（SmallScreen.isSumaho。ミニマップの下の武将の詳細の2段を出さず、
--   中にいる拠点の固定札を省スペース版にし、中にいない拠点と秘計の地点のワールドの名札を出さない画面。#119 の PM判断
--   2026-10-24 13:41・15:45・23:36）とみなすかを Player の Attribute
--   （SmallScreen.SUMAHO_ATTRIBUTE）に書く（Studio で端末を替えずに確かめる用）
-- - 窓口の SetCameraMode で、本人の標準のカメラの動かし方（Player の DevComputerCameraMode・DevTouchCameraMode）を Follow か
--   Classic に決める（Studio のキーボードとマウスで、タッチの端末の既定の Follow のカメラを確かめる用。#56 のガードの向き合わせ）
-- - 窓口の SetTablet で、本人の画面をタブレット（SmallScreen.isTablet。ミニマップの下の武将の詳細の2段を出さず、左上の秘計の枚を
--   小さくする画面。#119 の PM判断 2026-10-31）とみなすかを Player の Attribute（SmallScreen.TABLET_ATTRIBUTE）に書く
--   （Studio のデバイスエミュレーターを替えられないので、端末を替えずに確かめる用）
-- - 窓口の SetDeviceGiji で、本人の端末のタッチ・キーボード・画面の物理的な大きさの分類を模擬し、Player の Attribute
--   （TouchControls.GIJI_ATTRIBUTE）に書く（キーボードをつないだタブレットのタブレットの判断を確かめる用。#119 の PM判断
--   2026-10-31 17:45）
-- - 窓口の SetInputKind で、本人の画面のボタン表記とゲームパッドで選ぶボタンの扱いを決める入力の種類を、Player の Attribute
--   （InputMap.KIND_ATTRIBUTE）に書く（Studio の模擬入力はキーボード扱いで届くので、ゲームパッドの画面を確かめる用）
-- - 窓口の SetGengo で、本人の画面の文字の言語（言語ごとの表から引く画面。ReplicatedStorage.Shared.Moji）を、Player の Attribute
--   （Moji.ATTRIBUTE）に書く（Studio の言語を替えずに、英語と日本語の画面を確かめる用。#391）
-- - 窓口の DumpMotions で、モーションの取得元（Motions.luau の MeshySources。Meshy のクリップと区間）と、
--   項目ごとに入っている ID を確かめる（#67・#68・#120・#121・#88。Roblox へ公開するクリップの一覧にもなる）
-- - 窓口の SetMotion で、武器種の行動と奥義のモーションの項目の ID と区間を差し替える（MotionPlayer.setTests。
--   自分の行動を流すクライアントと、型で流用する上忍と首領の個体のどちらにも効く。区間の再生を Studio で試す用）。
--   差し替えは体の種類（R15 の体か骨の体。#16）ごとで、省くと R15 の体。Studio では、公開していないクリップの一時 ID
--   （クライアントで RegisterKeyframeSequence が返す文字列）も渡せる（#139 の PM判断 2026-10-29 17:45。テストプレイの間だけ）。
--   DumpMotionPlay で、キャラクターに流れている行動のモーション（クライアントから複製されたトラック）の位置と速さを確かめる

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Actions = require(ReplicatedStorage.Shared.Actions)
local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local GuardCounter = require(ReplicatedStorage.Shared.GuardCounter)
local GuardCounterJikan = require(ReplicatedStorage.Shared.GuardCounterJikan)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KinkyuKaihi = require(ReplicatedStorage.Shared.KinkyuKaihi)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Moji = require(ReplicatedStorage.Shared.Moji)
local Motions = require(ReplicatedStorage.Shared.Motions)
local SmallScreen = require(ReplicatedStorage.Shared.SmallScreen)
local HikeiNotice = require(ReplicatedStorage.Shared.HikeiNotice)
local HikeiNoticeFuda = require(ReplicatedStorage.Shared.HikeiNoticeFuda)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local TouchControls = require(ReplicatedStorage.Shared.TouchControls)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local PartyService = require(script.Parent.PartyService)
local PlayerService = require(script.Parent.PlayerService)
local Push = require(script.Parent.Parent.Combat.Push)

export type Handler = {
	-- 行動を始めるときのタイムライン。始められないなら nil を返し、入力は捨てる
	timeline: (player: Player, t: number) -> ActionState.Timeline?,
	-- 状態遷移が行動を始めたときに呼ぶ。Attribute の ActionStep に書く段を返せる
	begin: (player: Player, t: number, timeline: ActionState.Timeline) -> number?,
}

-- 行動の最中に止める動き
type Lock = {
	walk: boolean,
	jump: boolean,
	turn: boolean,
}

local ActionService = {}

-- ガードカウンター。ガードを押している間のチャージ攻撃の入力が、ガードの成功の受付の窓に入ったら始める（#56）
ActionService.GuardCounter = GuardCounter.ACTION

local started = Instance.new("BindableEvent")
-- 行動を始めたとき（被弾の反応を含む）に、プレイヤー・行動・時刻で発火する
ActionService.started = started.Event

local handlers: { [string]: Handler } = {}
local machines: { [Player]: ActionState.State } = {}
-- ガードのボタンを押しているか
local guardHeld: { [Player]: boolean } = {}
-- 緊急回避で動く水平の向きと、続けて出した回数
local kaihiDirections: { [Player]: Vector3 } = {}
-- 最後に受け取った攻撃・チャージ攻撃の入力に添えた方向（#99。段の始めの向きに使う）。方向を入れずに押したら nil
local kogekiDirections: { [Player]: Vector3 } = {}
local kaihiChains: { [Player]: KinkyuKaihi.Chain } = {}
-- ガードカウンターの受付の状態（#56）
local counters: { [Player]: GuardCounter.State } = {}
-- 秘計の枚の番号を受け取る関数（HikeiService が onHikei で登録する）
local hikeiHandler: ((Player, number) -> ())? = nil
-- 攻撃・奥義・秘計を始めると決まったときに、中身より先に呼ぶ関数（DamageService が onOffense で登録する）。
-- 戻す関数を返すと、beginOffense の返す関数で呼べる（秘計の発動に失敗したとき）
local offenseHandlers: { (Player, string) -> (() -> ())? } = {}

-- 攻撃の行動。始めたら、中身より先に offenseHandlers を呼ぶ
local OFFENSE: { [string]: boolean } = {
	[Actions.Attack] = true,
	[Actions.ChargeKogeki] = true,
	[ActionService.GuardCounter] = true,
	[Actions.Ougi] = true,
}

-- 受け取った行動を覚えておく件数（プレイヤーごと）と、行動の名前を覚える長さの上限
local RECEIVED_MAX = 20
local RECEIVED_NAME_MAX = 32

-- 受け取った行動1件。argument は JSON にできる形に直した引数。saisou は押しっぱなしの通常攻撃の送り直しか、
-- mushi は先行入力の緊急回避かチャージ攻撃を上書きしないよう捨てた送り直しか、
-- suteta は通常攻撃を離した知らせ（AttackHanasu）で、送り直しだけで入った先行入力の通常攻撃を捨てたか
type Received = {
	action: string,
	argument: any,
	at: number,
	valid: boolean,
	saisou: boolean,
	mushi: boolean,
	suteta: boolean,
}

-- 受け取った行動（古い順）
local received: { [Player]: { Received } } = {}

-- ガードカウンターの試行（Press）とガードの成功（Guard）の結果を覚えておく件数（プレイヤーごと）
local COUNTER_LOG_MAX = 20

-- ガードカウンターの試行かガードの成功の結果1件。at は ActionService.now の時刻。action はそのときの行動（待機は nil）
export type CounterKiroku = {
	kind: "Press" | "Guard",
	result: GuardCounter.PressResult | GuardCounter.GuardResult,
	at: number,
	action: string?,
}

-- ガードカウンターの結果（古い順）
local counterLogs: { [Player]: { CounterKiroku } } = {}

-- 窓口の SetMotion で差し替えた行動のモーション（項目の名前ごと）。MotionPlayer.setTests でクライアントにも渡す
local motionTests: { [string]: Motions.MotionTest } = {}

-- 被弾の反応の行動。入力からは始めず、interrupt と続き（Next）で始める
local REACTIONS: { [string]: ActionState.Timeline } = {
	Flinch = Config.Action.Flinch,
	Kizetsu = Config.Action.Kizetsu,
	Down = Config.Action.Down,
	GetUp = Config.Action.GetUp,
	GuardHit = Config.Action.GuardHit,
	GuardWare = Config.Action.GuardWare,
}

-- ガード。離すまで続き、始めから次の行動（攻撃や奥義）を受け付ける
local GUARD: ActionState.Timeline = { Startup = 0, Active = math.huge, Recovery = 0, CancelFrom = 0, Advance = 0 }

local FULL_LOCK: Lock = { walk = true, jump = true, turn = true }
-- 最中に動きを止める行動。載っていない行動は何も止めない。
-- 地上の攻撃は、走りと前進の拘束が競合しないよう歩きと向きの変更も止める（向きと横は Push.steer の間だけクライアントが補正する。#99）
local LOCKS: { [string]: Lock } = {
	Attack = FULL_LOCK,
	ChargeKogeki = FULL_LOCK,
	GuardCounter = FULL_LOCK,
	Ougi = FULL_LOCK,
	Guard = FULL_LOCK,
	GuardHit = FULL_LOCK,
	GuardWare = FULL_LOCK,
	KinkyuKaihi = FULL_LOCK,
	Flinch = FULL_LOCK,
	Kizetsu = FULL_LOCK,
	Down = FULL_LOCK,
	GetUp = FULL_LOCK,
}

-- 空中にいるとみなす Humanoid の状態。クライアントの状態がサーバーへ複製される
local AIR_STATES: { [Enum.HumanoidStateType]: boolean } = {
	[Enum.HumanoidStateType.Jumping] = true,
	[Enum.HumanoidStateType.Freefall] = true,
}

-- 行動の時刻。クライアントと同じ時計で Attribute に書く
function ActionService.now(): number
	return workspace:GetServerTimeNow()
end

-- 秘計の枚の番号を受け取る関数を登録する。Remotes.Action の秘計は、確かめた番号をこの関数に渡す
function ActionService.onHikei(handler: (Player, number) -> ())
	hikeiHandler = handler
end

-- 攻撃・奥義・秘計を始めると決まったときに、中身より先に呼ぶ関数を登録する。関数は行動の名前（秘計は Hikei）を受け、
-- 戻す関数を返せる（秘計の発動に失敗したときに呼ぶ）
function ActionService.onOffense(handler: (Player, string) -> (() -> ())?)
	table.insert(offenseHandlers, handler)
end

-- 攻撃・奥義・秘計を始めると決まったときに呼ぶ（攻撃と奥義はここの onStarted、秘計は HikeiService）。
-- 登録した関数を呼び、それらが返した戻す関数をまとめて呼ぶ関数を返す
function ActionService.beginOffense(player: Player, action: string): () -> ()
	local undo: { () -> () } = {}
	for _, handler in offenseHandlers do
		local restore = handler(player, action)
		if restore then
			table.insert(undo, restore)
		end
	end
	return function()
		for _, restore in undo do
			restore()
		end
	end
end

-- 行動の中身を登録する。同じ行動は1回だけ
function ActionService.register(action: string, handler: Handler)
	assert(handlers[action] == nil, `ActionService: {action} は登録済み`)
	handlers[action] = handler
end

-- 今の行動と、それを始めた時刻。待機なら nil と 0
function ActionService.current(player: Player): (string?, number)
	local machine = machines[player]
	if not machine or machine.action == nil then
		return nil, 0
	end
	return machine.action, machine.startedAt
end

-- 今の行動のタイムライン。待機なら nil
function ActionService.timelineOf(player: Player): ActionState.Timeline?
	local machine = machines[player]
	return if machine and machine.action ~= nil then machine.timeline else nil
end

-- 今選んでいるガードカウンターの案（workspace の Attribute の GuardCounterAn。無ければ既定）
function ActionService.counterAn(): GuardCounterJikan.An
	return GuardCounterJikan.anOf(workspace:GetAttribute(GuardCounterJikan.AN_ATTRIBUTE))
end

-- 最後に受け取った攻撃・チャージ攻撃の入力に添えた水平の方向（長さ1）。方向を入れずに押したら nil（#99）
function ActionService.kogekiDirectionOf(player: Player): Vector3?
	return kogekiDirections[player]
end

-- 被弾の反応（のけぞり・ダウン・起き上がり・ガードで受けた硬直）の行動か
function ActionService.isReaction(action: string?): boolean
	return action ~= nil and REACTIONS[action] ~= nil
end

-- 倒れていない体の Humanoid。倒れていれば nil。PlayerService が出現し直させる「倒れている」と同じ判定で、体力が 0 か、
-- Dead の状態か、キャラクターが外されたか、HumanoidRootPart が無ければ倒れている（奈落に落ちて体の部品が消えた体も含める。
-- 骨の体は首の関節を持たず RequiresNeck を切っているので、首が外れて倒れることが無く、体力だけでは決めない）
local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	if not character or not character.Parent then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if
		not humanoid
		or humanoid.Health <= 0
		or humanoid:GetState() == Enum.HumanoidStateType.Dead
		or not character:FindFirstChild("HumanoidRootPart")
	then
		return nil
	end
	return humanoid
end

-- 倒れていないか（getHumanoid が Humanoid を返す）。行動を始める入口（入力の受け付け・被弾の反応・
-- ガードカウンター・緊急回避・先行入力と続きの行動の開始）と同じ判定で、CombatService の奥義の受付も倒れた体を除くのに使う
function ActionService.isAlive(player: Player): boolean
	return getHumanoid(player) ~= nil
end

-- ジャンプや落下で空中にいるか
function ActionService.isAirborne(player: Player): boolean
	local humanoid = getHumanoid(player)
	if not humanoid then
		return false
	end
	if AIR_STATES[humanoid:GetState()] then
		return true
	end
	-- サーバーの状態はジャンプの頂点で Landed から Running に替わり、降りている間も Running のまま（2026-11-02 の Studio の実キーの
	-- ジャンプ。降りる間に通常攻撃が地上の技で出た）。足もとの床が無く、足の下の Config.luau の Jump 節の AirMargin にも地面が無ければ空中
	local root = (player.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid.FloorMaterial ~= Enum.Material.Air or not root then
		return false
	end
	local depth = humanoid.HipHeight + root.Size.Y / 2 + Config.Jump.AirMargin
	return Ground.raycast(root.Position, Vector3.new(0, -depth, 0), Ground.excludedOf(), true) == nil
end

-- 今の行動をキャラクターの Attribute に書く。待機に戻ったときは action を nil にする。
-- duration は行動の長さ（秒）で、終わりの決まっていない行動（ガード）は nil。ActionStartedAt は最後に書く
local function publish(player: Player, action: string?, step: number?, t: number, duration: number?)
	local character = player.Character
	if not character then
		return
	end
	character:SetAttribute("Action", action)
	character:SetAttribute("ActionStep", step)
	character:SetAttribute("ActionDuration", duration)
	character:SetAttribute("ActionStartedAt", t)
end

-- 行動に合わせて歩き・ジャンプ・向きの変更を止め、待機に戻ったら元に戻す
local function applyLock(player: Player, action: string?)
	local humanoid = getHumanoid(player)
	if not humanoid then
		return
	end
	local lock = if action then LOCKS[action] else nil
	-- 決着の演出の間は歩きも跳びもしない（#126。演出を抜けたら ActionService.atenaoshi で戻す）
	local phase = PartyService.getPhase()
	local ketchaku = phase == "Ketchaku"
	-- イベントシーンの間は歩きと跳びの値を書かない。クライアントが 0 にして止めているので、書くと凍結が解けて歩ける（#56 #130）
	if phase ~= "EventScene" then
		humanoid.WalkSpeed = if ketchaku or (lock and lock.walk) then 0 else PlayerService.getStats(player).WalkSpeed
		humanoid.JumpHeight = if ketchaku or (lock and lock.jump) then 0 else Config.Jump.Height
	end
	humanoid.AutoRotate = not (lock and lock.turn)
end

-- 今の行動とフェーズで、歩き・ジャンプ・向きの変更を当て直す（決着の演出の出入り。#126）
function ActionService.atenaoshi(player: Player)
	applyLock(player, ActionService.current(player))
end

-- 歩く速さだけを今の能力値に当て直す（行動の途中で能力値の補正が変わったとき。#101 の兵站切断）。歩きを止める行動の間は 0 のままで、
-- 行動が終わるときに applyLock が今の値を当てる。決着の演出とイベントシーンの間も当てない。イベントシーンはクライアントが
-- 歩く速さを 0 にして止めているので、サーバーが書くと凍結が解けて歩ける（#130。決着で兵站切断が解けたとき）
function ActionService.refreshWalkSpeed(player: Player)
	local humanoid = getHumanoid(player)
	if not humanoid then
		return
	end
	local action = ActionService.current(player)
	local lock = if action then LOCKS[action] else nil
	local phase = PartyService.getPhase()
	if not (lock and lock.walk) and phase ~= "Ketchaku" and phase ~= "EventScene" then
		humanoid.WalkSpeed = PlayerService.getStats(player).WalkSpeed
	end
end

local function chainOf(player: Player): KinkyuKaihi.Chain
	return kaihiChains[player] or KinkyuKaihi.newChain()
end

-- 緊急回避を始める。動いている間に入れた方向へ前進量だけ動かし、効果音を鳴らす。
-- Attribute の ActionStep に続けた回数を書く
local function beginKinkyuKaihi(player: Player, t: number, timeline: ActionState.Timeline): number
	local chain = KinkyuKaihi.record(chainOf(player), t)
	kaihiChains[player] = chain
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local direction = kaihiDirections[player]
	if root and direction then
		Push.move(root, direction, timeline.Advance, timeline.Active)
	end
	if root then
		SoundPlayer.playAt("KinkyuKaihi", root)
	end
	return chain.count
end

local function onStarted(player: Player, action: string, t: number, timeline: ActionState.Timeline)
	-- 攻撃を始めると決まったので、当たり判定と奥義ゲージの消費より先に再出撃の保護を外す
	if OFFENSE[action] then
		ActionService.beginOffense(player, action)
	end
	local handler = handlers[action]
	local step = if handler then handler.begin(player, t, timeline) else nil
	if action == Actions.KinkyuKaihi then
		step = beginKinkyuKaihi(player, t, timeline)
	end
	local duration = ActionState.duration(timeline)
	publish(player, action, step, t, if duration < math.huge then duration else nil)
	applyLock(player, action)
	started:Fire(player, action, t)
end

-- 行動を始めるときのタイムライン。被弾の反応は Config から、ガードはここで、ほかは登録した中身から引く。
-- state は状態遷移が渡すそのときの状態（省いたら今の状態）。
-- 被弾の反応のほかは、倒れた体では始めない。倒れる前に受けておいた先行入力（押しっぱなしの通常攻撃の送り直しなど）と、
-- ガードで受けた硬直の後にガードへ戻る続き（Next）を、致命傷の後に倒れた体で始めないように（入力の受け付けは倒れた体の入力を捨てる）
local function timelineFor(player: Player, t: number): ActionState.TimelineOf
	return function(action: string, state: ActionState.State?): ActionState.Timeline?
		local reaction = REACTIONS[action]
		if reaction then
			return reaction
		end
		if action == Actions.Guard then
			-- 空中では始めない。押したままなら着地した後に始まる
			if not guardHeld[player] or not getHumanoid(player) or ActionService.isAirborne(player) then
				return nil
			end
			return GUARD
		elseif action == Actions.KinkyuKaihi then
			-- ガードを押している間の、ガードの最中だけ出せる。ガードで受けた硬直の最中は先行入力にし、ガードへ戻った後に出す（#56）。
			-- 受け直しで持ち越した先行入力は、状態遷移が受け直した硬直を明けたものとみなしてガードへ戻した状態を渡す。
			-- 倒れた体では出さない（硬直の間に入れた先行入力が、致命傷の後に出るのを防ぐ）
			local machine = state or machines[player]
			local current = if machine then machine.action else nil
			if
				not getHumanoid(player)
				or not KinkyuKaihi.isUketsuke(current, guardHeld[player] == true)
				or not kaihiDirections[player]
			then
				return nil
			end
			return KinkyuKaihi.timeline(KinkyuKaihi.nextCount(chainOf(player), t))
		end
		local handler = handlers[action]
		if not handler then
			return nil
		end
		-- 中身の判断の後に確かめる（奥義は CombatService が倒れた体を理由 Dead で覚えて断る。窓口の DumpOugi）
		local timeline = handler.timeline(player, t)
		if timeline and not getHumanoid(player) then
			return nil
		end
		return timeline
	end
end

-- 入力（無ければ nil）で状態を1つ進める。saisou は入力が押しっぱなしの通常攻撃の送り直しか
local function advance(player: Player, input: string?, saisou: boolean?)
	local machine = machines[player]
	if not machine then
		return
	end
	local t = ActionService.now()
	local before = machine.action
	local next, startedAction = ActionState.step(machine, t, input, timelineFor(player, t), nil, saisou)
	machines[player] = next
	if startedAction and next.timeline then
		onStarted(player, startedAction, t, next.timeline)
	elseif before ~= nil and next.action == nil then
		publish(player, nil, nil, t)
		applyLock(player, nil)
	end
end

local function counterOf(player: Player): GuardCounter.State
	return counters[player] or GuardCounter.new()
end

-- ガードカウンターの結果を覚える。古いものから捨てて COUNTER_LOG_MAX 件にする
local function logCounter(player: Player, kiroku: CounterKiroku)
	local list = counterLogs[player]
	if not list then
		list = {}
		counterLogs[player] = list
	end
	table.insert(list, kiroku)
	while #list > COUNTER_LOG_MAX do
		table.remove(list, 1)
	end
end

-- ガードカウンターを、今の行動（ガードかガードで受けた硬直）と先行入力を捨てて時刻 t に始める。始めたら true
local function startCounter(player: Player, t: number): boolean
	if not machines[player] or not getHumanoid(player) then
		return false
	end
	local timeline = timelineFor(player, t)(ActionService.GuardCounter)
	if not timeline then
		return false
	end
	machines[player] = ActionState.interrupt(ActionService.GuardCounter, t, timeline)
	onStarted(player, ActionService.GuardCounter, t, timeline)
	return true
end

-- ガードを押している間に、チャージ攻撃を押した（ガードカウンターの試行）。受付の窓に入っていれば反撃を始める
local function pressCounter(player: Player)
	local t = ActionService.now()
	local machine = machines[player]
	local action = if machine then machine.action else nil
	local params = GuardCounterJikan.paramsOf(ActionService.counterAn())
	local state, result = GuardCounter.press(counterOf(player), t, GuardCounter.isKamae(action), params)
	counters[player] = state
	logCounter(player, { kind = "Press", result = result, at = t, action = action })
	if result == "Hatsudo" then
		startCounter(player, t)
	end
end

-- 正面からの攻撃をガードで受けた（ガードの成功。DamageService がガードで受けた硬直を始めた後に呼ぶ）。
-- ガードを押している間だけ覚え、先行の試行が待っていれば反撃を始める。反撃を始めたら true（#56）
function ActionService.guardSeiko(player: Player): boolean
	if not guardHeld[player] or not machines[player] then
		return false
	end
	local t = ActionService.now()
	local action = ActionService.current(player)
	local state, result =
		GuardCounter.guard(counterOf(player), t, GuardCounterJikan.paramsOf(ActionService.counterAn()))
	counters[player] = state
	logCounter(player, { kind = "Guard", result = result, at = t, action = action })
	if result == "Hatsudo" then
		return startCounter(player, t)
	end
	return false
end

-- ガードカウンターの受付の状態と、試行とガードの成功の結果（古い順）。窓口の確認用
function ActionService.guardCounterOf(player: Player): (GuardCounter.State, { CounterKiroku })
	return counterOf(player), counterLogs[player] or {}
end

-- ガードを離す。ガードの最中なら待機に戻し、先行入力のガードと緊急回避（ガードで受けた硬直の間に入れたもの。#56）は捨てる。
-- ガードカウンターの待っている試行とガードの成功も捨てる
local function releaseGuard(player: Player)
	guardHeld[player] = false
	counters[player] = GuardCounter.release(counterOf(player))
	local machine = machines[player]
	if not machine then
		return
	end
	local next = ActionState.discard(ActionState.finish(machine, Actions.Guard), Actions.KinkyuKaihi)
	machines[player] = next
	if machine.action == Actions.Guard and next.action == nil then
		publish(player, nil, nil, ActionService.now())
		applyLock(player, nil)
	end
end

-- ガードを押している間か
function ActionService.isGuardHeld(player: Player): boolean
	return guardHeld[player] == true
end

-- 時刻 hajime に始めた被弾の反応 action の最中なら、終わりを時刻 made にする。行動を始め直さないのでモーションは流し直さず、終わりの姿のまま待つ。
-- 今の反応の終わりの時刻を返す。今の反応でなければ nil
local function hannoOwari(player: Player, action: string, hajime: number, made: number): number?
	local machine = machines[player]
	local timeline = machine and machine.timeline
	if not machine or not timeline or machine.action ~= action or machine.startedAt ~= hajime then
		return nil
	end
	local nagasa = made - hajime
	local kaeta = table.clone(timeline)
	kaeta.Recovery = nagasa - timeline.Startup - timeline.Active
	kaeta.CancelFrom = nagasa
	local next = table.clone(machine)
	next.timeline = kaeta
	machines[player] = next
	return made
end

-- 戦闘の行動を受け付けない間に入ったガードカウンターを打ち切って、待機に戻す。無敵と未発生の判定は行動と一緒に無くなる
local function counterWoUchikiru(player: Player): ActionState.State
	local machine = ActionState.new()
	machines[player] = machine
	publish(player, nil, nil, ActionService.now())
	applyLock(player, nil)
	return machine
end

-- 被弾の反応の行動を、今の行動と先行入力を捨てて始める。ガードを押したまま正面で受け直した（ガードかガードで受けた硬直の
-- 最中からガードで受けた硬直を始める）ときだけ、先行入力の緊急回避は捨てずに持ち越す（#56 の PM判断 2026-10-27 15:48）
function ActionService.interrupt(player: Player, action: string)
	local timeline = REACTIONS[action]
	local machine = machines[player]
	if not machine or not timeline or not getHumanoid(player) then
		return
	end
	local t = ActionService.now()
	-- 連続の型で次の判定まで延ばしたのけぞりは、別の当たりでのけぞり直しても縮めない（捕まえが切れて歩いて抜ける。#108）
	local nobashita = if action == "Flinch" then ActionState.nobashitaOwari(machine, action, t, timeline) else nil
	if KinkyuKaihi.isUkenaoshi(machine.action, action, guardHeld[player] == true) then
		machines[player] = ActionState.interruptKeeping(machine, action, t, timeline, Actions.KinkyuKaihi)
	else
		machines[player] = ActionState.interrupt(action, t, timeline)
	end
	if nobashita then
		hannoOwari(player, action, t, nobashita)
	end
	onStarted(player, action, t, timeline)
end

-- 時刻 hajime に始めた被弾の反応 action の最中なら、終わりを時刻 made まで延ばす（短くはしない）。吹き飛ばす当たりで飛んでいる間に明けないように
-- （#108 の PM判断 2026-11-04 21:04。DamageService が着地を見て呼ぶ）。
-- 今の反応の終わりの時刻を返す。今の反応でなければ nil
function ActionService.nobasuHanno(player: Player, action: string, hajime: number, made: number): number?
	local machine = machines[player]
	local timeline = machine and machine.timeline
	if not machine or not timeline or machine.action ~= action or machine.startedAt ~= hajime then
		return nil
	end
	local owari = hajime + ActionState.duration(timeline)
	if made <= owari then
		return owari
	end
	return hannoOwari(player, action, hajime, made)
end

-- 受け取った行動をコンソールに出すか。窓口の LogAction で切り替える
local logActions = false

local function round2(value: number): number
	return math.round(value * 100) / 100
end

-- 引数を JSON にできる形に直す。緊急回避の方向は水平の成分、数と真偽はそのまま、ほかは型の名前だけにする
local function describeArgument(argument: unknown): any
	if typeof(argument) == "Vector3" then
		local direction = argument :: Vector3
		return { x = round2(direction.X), z = round2(direction.Z) }
	elseif type(argument) == "number" or type(argument) == "boolean" or argument == nil then
		return argument
	end
	return typeof(argument)
end

-- 受け取った行動を覚えて返す。古いものから捨てて RECEIVED_MAX 件にする
local function remember(player: Player, action: unknown, argument: unknown, valid: boolean, saisou: boolean): Received
	local list = received[player]
	if not list then
		list = {}
		received[player] = list
	end
	local entry: Received = {
		action = string.sub(tostring(action), 1, RECEIVED_NAME_MAX),
		argument = describeArgument(argument),
		at = os.clock(),
		valid = valid,
		saisou = saisou,
		mushi = false,
		suteta = false,
	}
	table.insert(list, entry)
	while #list > RECEIVED_MAX do
		table.remove(list, 1)
	end
	return entry
end

-- 戦闘の行動を受け付けるか。戦闘のフェーズの、待機中でない人だけ（ロビー・リザルト・イベントシーンと待機中の人は受け付けない）。
-- 見せ場で戦場を止めている間（#680）は、カメラを奪われていない人の行動も受け付けない（先に出した行動は最後まで進む）
local function acceptsBattleInput(player: Player): boolean
	return PartyService.getPhase() == "Battle" and not PartyService.isWaiting(player) and not SentoTomari.chuKa()
end

-- 行動を受ける。受け付けたら true（行動を始められるかは状態遷移が決める）、検証で捨てたか戦闘の外で捨てたら false。
-- mark は通常攻撃の送り直しの印（Actions.isSaisou）
local function onAction(player: Player, action: unknown, argument: unknown, mark: unknown): boolean
	local valid = Actions.validate(action, argument)
	local saisou = valid and Actions.isSaisou(action, mark)
	local entry = remember(player, action, argument, valid, saisou)
	if logActions then
		local shirushi = if saisou then " 送り直し" else ""
		print(
			`[Action] {player.Name} {tostring(action)} {tostring(argument)}{shirushi}{if valid then "" else " 拒否"}`
		)
	end
	if not valid then
		return false
	end
	if action == Actions.AttackHanasu then
		-- 通常攻撃を離した。押しっぱなしの送り直しだけで入った先行入力の通常攻撃を捨てる（#88 の PM判断 2026-11-19 15:45）
		local machine = machines[player]
		if machine then
			local next = ActionState.hanasu(machine, Actions.Attack)
			entry.suteta = next ~= machine
			machines[player] = next
		end
		return true
	end
	local releasing = action == Actions.Guard and argument == false
	if action == Actions.Guard and not releasing and SentoTomari.chuKa() and not PartyService.isWaiting(player) then
		-- 見せ場で戦場を止めている間（#680）に押したガードは、押したことだけ覚える。クライアントは押し始めに 1 度しか送らないので、
		-- 捨てると、押したまま止めが明けても構えない（構えは下の Heartbeat が、明けたコマで始める）
		guardHeld[player] = true
		return true
	end
	if not releasing and not acceptsBattleInput(player) then
		return false
	end
	if action == Actions.Hikei then
		local handler = hikeiHandler
		if handler then
			handler(player, argument :: number)
		end
		return true
	end
	if releasing then
		releaseGuard(player)
		return true
	end
	if not getHumanoid(player) then
		return true
	end
	if action == Actions.Guard then
		guardHeld[player] = true
	elseif action == Actions.ChargeKogeki and GuardCounter.routeOf(guardHeld[player] == true) == "GuardCounter" then
		-- ガードを押している間のチャージ攻撃は反撃の試行だけ。外れてもガードを解かない（#56 の PM判断 2026-10-24 13:34）
		pressCounter(player)
		return true
	elseif action == Actions.KinkyuKaihi then
		kaihiDirections[player] = Actions.horizontal(argument :: any)
	elseif action == Actions.Attack or action == Actions.ChargeKogeki then
		local machine = machines[player]
		if Actions.isSaisouMushi(if machine then machine.buffered else nil, saisou) then
			-- 押しっぱなしの送り直しでは、先行入力の緊急回避（#56 の PM判断 2026-10-27 15:48）と地上のチャージ攻撃
			-- （#137 の PM判断 2026-10-30）を上書きしない。方向も読まない（チャージ攻撃は押したときの方向で出す）
			entry.mushi = true
			return true
		end
		-- 先行入力の行動は、始まったときに最後に受け取った方向を使う
		kogekiDirections[player] = Actions.kogekiDirection(argument) :: any
	end
	local input = action :: string
	if (input == Actions.Attack or input == Actions.ChargeKogeki) and ActionService.isAirborne(player) then
		return true
	end
	advance(player, input, saisou)
	return true
end

local function track(player: Player)
	machines[player] = ActionState.new()
	-- 出現し直したら待機から始める
	player.CharacterAdded:Connect(function()
		machines[player] = ActionState.new()
		guardHeld[player] = false
		kaihiChains[player] = nil
		kogekiDirections[player] = nil
		counters[player] = nil
	end)
end

-- 窓口の Action の引数が、通常攻撃の送り直しの印（Saisou。大文字と小文字は問わない）か
local function isSaisouArg(value: unknown): boolean
	return type(value) == "string" and string.lower(value) == "saisou"
end

local function registerDebugCommands()
	DebugCommand.register(
		"Action",
		"<プレイヤー名> <行動> [引数] [Saisou]",
		"Remotes.Action と同じ処理に行動を渡す（Guard は true か false、KinkyuKaihi は x と z、Hikei は枚の番号。"
			.. "Attack と ChargeKogeki は x と z で、入力に添える移動の方向を渡せる（省くと方向なし）。"
			.. "Attack の最後（方向の後か、方向を省くなら行動の直後）に Saisou を足すと、押しっぱなしの送り直しの印を付けて渡す"
			.. "（先行入力の緊急回避と地上のチャージ攻撃を上書きしない。#56・#137。DumpAction の received の saisou と mushi で読む）。"
			.. "AttackHanasu は通常攻撃を離した知らせで、送り直し（Saisou）だけで入った先行入力の通常攻撃を捨てる（#88。"
			.. "DumpAction の bufferedSaisou と received の suteta で読む）。"
			.. "Guard true の後の ChargeKogeki は、Guard false までガードカウンターの試行になる（#56。DumpGuardCounter で結果を読む））",
		function(name, action, first, second, third)
			local player = DebugCommand.findPlayer(name)
			-- 通常攻撃の送り直しの印
			local saisou: boolean? = nil
			if action == Actions.Attack then
				if isSaisouArg(first) then
					saisou, first = true, nil
				elseif isSaisouArg(third) then
					saisou = true
				end
			end
			local argument: any = first
			if action == Actions.Guard and type(first) == "string" then
				argument = first == "true"
			elseif
				typeof(first) ~= "Vector3"
				and (
					action == Actions.KinkyuKaihi
					or ((action == Actions.Attack or action == Actions.ChargeKogeki) and first ~= nil)
				)
			then
				-- 緊急回避の方向と、攻撃とチャージ攻撃に添える方向（省ける）
				argument = Vector3.new(DebugCommand.toNumber(first, "x"), 0, DebugCommand.toNumber(second, "z"))
			elseif action == Actions.Hikei and type(first) == "string" then
				argument = tonumber(first)
			end
			local accepted = onAction(player, action, argument, saisou)
			local list = received[player]
			local last = if list then list[#list] else nil
			if accepted and last and last.mushi then
				local machine = machines[player]
				local kept = tostring(if machine then machine.buffered else nil)
				return `{player.Name} の {tostring(action)}（送り直し）を受け付けて、先行入力の {kept} を残すために捨てた`
			elseif accepted and last and last.suteta then
				return `{player.Name} の {tostring(action)} を受け付けて、送り直しだけで入った先行入力の Attack を捨てた`
			elseif accepted then
				return `{player.Name} の {tostring(action)}{if last and last.saisou then "（送り直し）" else ""} を受け付けた`
			elseif Actions.validate(action, argument) then
				return `{player.Name} の {tostring(action)} を拒否した（戦闘のフェーズの出撃メンバーでない。今のフェーズ {PartyService.getPhase()}）`
			end
			return `{player.Name} の {tostring(action)} を拒否した`
		end
	)
	DebugCommand.register(
		"LogAction",
		"<true|false>",
		"受け取った行動をコンソールに出すかを切り替える",
		function(value)
			logActions = value == true or value == "true"
			return `受け取った行動の表示を{if logActions then "オン" else "オフ"}にした`
		end
	)
	DebugCommand.register(
		"DumpAction",
		"<プレイヤー名>",
		`今の行動・先行入力（buffered。持っていなければ省く。bufferedAgo は持ってからの秒数。bufferedSaisou は押しっぱなしの`
			.. `送り直しだけで入った先行入力で、当たるときだけ書く。bufferedReadyIn は、ガードで受け直して`
			.. `持ち越した緊急回避を出す時刻までの秒数で、過ぎていれば負。持ち越していなければ省く）・ガードを押しているか・`
			.. `受け取った行動（新しい順に {RECEIVED_MAX} 件まで。ago は受け取ってからの秒数。saisou は押しっぱなしの通常攻撃の`
			.. `送り直し、mushi は先行入力の緊急回避かチャージ攻撃を上書きしないよう捨てた送り直し、suteta は離した知らせ`
			.. `（AttackHanasu）で送り直しだけの先行入力の通常攻撃を捨てた、で、どれも当たるときだけ書く）を`
			.. ` JSON で返す`,
		function(name)
			local player = DebugCommand.findPlayer(name)
			local now = os.clock()
			local list = {}
			local entries = received[player] or {}
			for index = #entries, 1, -1 do
				local entry = entries[index]
				table.insert(list, {
					action = entry.action,
					argument = entry.argument,
					ago = round2(now - entry.at),
					valid = entry.valid,
					saisou = if entry.saisou then true else nil,
					mushi = if entry.mushi then true else nil,
					suteta = if entry.suteta then true else nil,
				})
			end
			local machine = machines[player]
			local buffered = if machine then machine.buffered else nil
			local readyAt = if machine and buffered then machine.bufferedReadyAt else nil
			return HttpService:JSONEncode({
				action = ActionService.current(player),
				buffered = buffered,
				bufferedAgo = if machine and buffered then round2(ActionService.now() - machine.bufferedAt) else nil,
				bufferedSaisou = if machine and buffered and machine.bufferedSaisou then true else nil,
				bufferedReadyIn = if readyAt then round2(readyAt - ActionService.now()) else nil,
				guardHeld = guardHeld[player] == true,
				received = list,
			})
		end
	)
	DebugCommand.register(
		"SetTouchControls",
		"<プレイヤー名> <on|off|auto>",
		"スマホの戦闘の操作ボタンを出すかを決める。on は端末を問わず出し、off は出さず、auto は端末の入力で決める（どれも戦闘のフェーズの出撃メンバーにだけ出す）。"
			.. "本人のタッチで操作しているか（スキップのボタンの置き方・ガードのカメラが読む設定）も同じ値で決まり、on の間は重い端末"
			.. "（下忍の個体の上限・兵站切断の光の上限・花びらの枚数の間引き。PlayerGui.TouchControls の Attribute の Omoi）にもなる。"
			.. "キーの表記は変えない（SetInputKind）。小さい画面の配置も変えない（SetScreenSize）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local mode = TouchControls.parseMode(value)
			if not mode then
				error(`on・off・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(TouchControls.ATTRIBUTE, mode)
			return `{player.Name} のスマホの操作ボタンを {mode} にした`
		end
	)
	DebugCommand.register(
		"SetInputKind",
		"<プレイヤー名> <Keyboard|Gamepad|Touch|auto>",
		"本人の画面のボタン表記（タイトル画面・出撃前の画面のキャンセルと出撃と入口・スキップ・秘計の枠。Touch は表記を添えない）とゲームパッドで選ぶボタンの扱いを、その入力の種類に決める（auto で実際の入力に戻す。Studio の模擬入力はキーボード扱いで届くので、ゲームパッドやタッチの画面を確かめる用）。操作ボタンと配置は変えない（SetTouchControls・SetScreenSize）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			if value == "auto" then
				player:SetAttribute(InputMap.KIND_ATTRIBUTE, nil)
				return `{player.Name} の入力の種類を実際の入力に戻した`
			end
			if value ~= "Keyboard" and value ~= "Gamepad" and value ~= "Touch" then
				error(`Keyboard・Gamepad・Touch・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(InputMap.KIND_ATTRIBUTE, value)
			return `{player.Name} の入力の種類を {value} にした`
		end
	)
	DebugCommand.register(
		"SetGengo",
		"<プレイヤー名> <en|ja|auto>",
		"本人の画面の文字の言語を決める（Player の Attribute の Gengo。auto で消し、Roblox の言語が日本語なら日本語、"
			.. "それ以外は英語に戻す）。言語ごとの表から引く画面だけが替わる（ReplicatedStorage.Shared.Moji。#391）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local gengo = Moji.parseUwagaki(value)
			if not gengo then
				error(`en・ja・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			if gengo == "auto" then
				player:SetAttribute(Moji.ATTRIBUTE, nil)
				return `{player.Name} の言語を Roblox の言語で決めるように戻した`
			end
			player:SetAttribute(Moji.ATTRIBUTE, gengo)
			return `{player.Name} の言語を {gengo} にした`
		end
	)
	DebugCommand.register(
		"SetScreenSize",
		"<プレイヤー名> <幅> <高さ>|off",
		"本人の画面の配置（出撃前の画面・リザルト・タイトル画面・会話窓など）を、安全な範囲がその大きさの画面として決める（Studio でスマホの配置を確かめる用。iPhone SE は 667 317。幅 1000 か高さ 480 に満たなければ、入力の種類と端末を問わず小さい画面の配置になり、戦闘の HUD も、操作ボタンを出していなくてもタッチの配置になる。タッチの配置の倍率と並びはこの大きさで決める）。off で実際の大きさに戻す",
		function(name, width, height)
			local player = DebugCommand.findPlayer(name)
			if type(width) == "string" and string.lower(width) == "off" then
				player:SetAttribute(SmallScreen.SIZE_ATTRIBUTE, nil)
				return `{player.Name} の画面の大きさを実際の大きさに戻した`
			end
			local w = DebugCommand.toNumber(width, "幅")
			local h = DebugCommand.toNumber(height, "高さ")
			if not SmallScreen.isValidSize(w, h) then
				error(
					`幅と高さは {SmallScreen.SIZE_MIN} から {SmallScreen.SIZE_MAX} で指定する（{w}x{h}）`,
					0
				)
			end
			player:SetAttribute(SmallScreen.SIZE_ATTRIBUTE, Vector2.new(w, h))
			local kind = if SmallScreen.isSmall(w, h) then "小さい画面" else "大きい画面"
			return `{player.Name} の画面の大きさを {w}x{h}（{kind}）にした`
		end
	)
	DebugCommand.register(
		"SetSumaho",
		"<プレイヤー名> <on|off|auto>",
		"本人の画面をスマホの小さい画面（ミニマップの下の武将の詳細の2段を出さず、中にいる拠点の固定札を省スペース版にし、中にいない拠点・秘計の地点のワールドの名札と兵糧庫の札を出さない画面）とみなすかを決める。on はいつも、off は決してスマホの小さい画面とみなさず、auto は端末で決める（タッチの端末で、安全な範囲の短い辺が 480 未満。Studio は SetTouchControls が on の間だけタッチの端末）。操作ボタンを出すか（SetTouchControls）とは別",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local mode = TouchControls.parseMode(value)
			if not mode then
				error(`on・off・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(SmallScreen.SUMAHO_ATTRIBUTE, mode)
			return `{player.Name} のスマホの小さい画面の判断を {mode} にした`
		end
	)
	DebugCommand.register(
		"SetHikeiNoticeKoho",
		"<プレイヤー名> <E|F|EF|off>",
		"本人の秘計の知らせの、比較用の置き場所の候補を切り替える（元・上・絞りのどれにも置けず保持になる知らせにだけ試す。E は攻撃ボタンの下・移動スティックの範囲の右、F は拠点の固定札の下・画面の中央（自分のキャラクター・近くの敵・秘計の仕掛けや演出に重なる、またはそれが取れないなら置かない）、EF は E の次に F。off で試さない。既定は Config.luau の TouchControls 節の HikeiNoticeEKoho・HikeiNoticeFKoho）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local koho = HikeiNotice.parseKoho(value)
			if not koho then
				error(`E・F・EF・off のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(HikeiNotice.KOHO_ATTRIBUTE, koho)
			return `{player.Name} の秘計の知らせの比較用の候補を {koho} にした`
		end
	)
	DebugCommand.register(
		"SetHikeiNoticeShiken",
		"<プレイヤー名> <bunrui|sousa|jump|fuda|sage|mamoru|jun|koma|keizoku|tanbun> <on|off|auto>",
		"本人の秘計の知らせの、比較用の切り替えを決める（bunrui は分類（本人の操作の結果・即時の危険・未確定）を保留の容量と落とす順・出す順へ効かせる、sousa は本人の操作の連番で別の操作の結果をまとめず、同じ秘計の新しい操作の結果が置き換えた本人の古い失敗を出さない（発動・打ち消し・期限切れは捨てない）、jump は候補 E・F が避けるジャンプを保守的な大きい範囲にする（hoshu でも同じ）、fuda は拠点の固定札を出している間だけ知らせの配置が固定札の場所を避ける（出していない間は空きを予約しない）、sage は保持している間に本人が受けた効果が終わった知らせの優先を下げる（bunrui が on の間だけ効く）、mamoru は見えている本人の操作の結果を、後から届いた低い知らせ（期限切れなど）に押し出させない（低い知らせは保持で待つ。bunrui が on の間だけ効く）、jun は新しく届いた知らせが空いた表示枠を直接取らず、保持している知らせと同じ優先順（同じ優先は古い順。置けない知らせはとばす）で選ぶ、koma はコマ単位の見張り（KomaKiroku・SaigoKoma・SaigoHojiMae）を動かす（on・off は決め打ち。auto は、ほかの切り替え・候補のどれかが既定と違う間だけ動く）、keizoku は見えている「本人が受けて今も続いている結果」（大喝の動揺）を、効果が続いている間だけ、後から届いた低い知らせ（期限切れなど）に押し出させない（効果が終わったら守らない。bunrui が on の間だけ効く）、tanbun は固定札に掛かって全文が置けない本人の失敗を、同じ理由の短い文で今までの置き場所に出す（短い文でも置けなければ全文のまま保持）。auto で Config.luau の TouchControls 節の既定（どれも off）に戻す）",
		function(name, komoku, value)
			local player = DebugCommand.findPlayer(name)
			local attribute, atai = HikeiNotice.parseShiken(komoku, value)
			if not attribute then
				error(
					`項目は {table.concat(HikeiNotice.SHIKEN_KOMOKU, "・")}、値は on・off・auto で指定する（{tostring(
						komoku
					)} {tostring(value)}）`,
					0
				)
			end
			player:SetAttribute(attribute, atai)
			return `{player.Name} の秘計の知らせの切り替え {attribute} を {atai or "auto"} にした`
		end
	)
	DebugCommand.register(
		"SetHikeiNoticeFuda",
		"<プレイヤー名> <yoke|irekae|yoko|off|auto>",
		"本人の秘計の知らせの、拠点の固定札と同居させる比較用の配置の候補を切り替える（固定札が理由で保持になる知らせにだけ試す。yoke は固定札が知らせの要る範囲を避けて置き直る（知らせは並びの元の場所）、irekae は固定札を知らせの段へ上げて知らせをその下へ（戦闘の視界に重なる・取れないなら置かない）、yoko は知らせを固定札の横へ（記録だけ。画面は動かさない）。固定札の形・文字・知らせの全文は変えず、成立しなければ動かさない。会話の枠を出している間は試さない。off で試さない。auto で Config.luau の TouchControls 節の HikeiNoticeFudaKoho（既定は Off）に戻す）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			if type(value) == "string" and string.lower(value) == "auto" then
				player:SetAttribute(HikeiNoticeFuda.ATTRIBUTE, nil)
				return `{player.Name} の秘計の知らせと固定札の比較用の候補を auto にした`
			end
			local koho = HikeiNoticeFuda.parse(value)
			if not koho then
				error(`yoke・irekae・yoko・off・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(HikeiNoticeFuda.ATTRIBUTE, koho)
			return `{player.Name} の秘計の知らせと固定札の比較用の候補を {koho} にした`
		end
	)
	DebugCommand.register(
		"DumpHikeiNoticeFuda",
		"<幅> <高さ> [sumaho] [tablet] [motong] [riyu=<失敗の理由>] [tashi=<行>] [ue=<高さ,…>] [kaiwa=x,y,幅,高さ] [fuda=x,y,幅,高さ] [shirase=幅,高さ] [jump=x,y,幅,高さ] [anzen=x,y,幅,高さ] [shikai=nashi|名前:x,y,幅,高さ;…]",
		"タッチの配置の画面の大きさ（実際のピクセル）で、失敗の秘計の知らせ 1 件（既定は「その番号の秘計は持ち込んでいません」）と拠点の固定札を同居させる比較用の配置の候補（FudaYoke・Irekae・FudaYoko）の、前後の占める範囲（mae・ato。{x,y,幅,高さ}）・掛かる部品（kasanari・kakaru）・成立しないときの不足（fusoku。要る幅と高さ iru・空き aki）を JSON で返す（計算だけ。画面は動かさない）。文の高さは文字数からの見積もり（hakari）で、実描画の値は引数で渡す（fuda は固定札の範囲、shirase は知らせ 1 件の大きさ、jump は標準のジャンプボタン、anzen は安全な範囲、tashi は見積もりより多かった行数、motong は元の場所に 1 行で出したら実描画で入らなかった（クライアントの motoNg）、shirase を渡すと行数もその高さに合わせる、ue は並びで上に出ているほかの枠の高さ、shikai は戦闘の視界の障害物。shikai を省くと取れていない扱いで、どの候補も成立にしない）。sumaho・tablet は TouchLayout.compute へ渡す画面の種類。soto は、固定札を出していない間（拠点の外）に固定札の場所を避けずに置いた結果（候補とは別の計測）",
		function(haba, takasa, ...)
			local width = DebugCommand.toNumber(haba, "幅")
			local height = DebugCommand.toNumber(takasa, "高さ")
			if width < SmallScreen.SIZE_MIN or height < SmallScreen.SIZE_MIN then
				error(`幅と高さは {SmallScreen.SIZE_MIN} 以上で指定する`, 0)
			end
			local settei, yomenai = HikeiNoticeFuda.parseDump({ ... })
			if not settei then
				error(`読めない引数（{tostring(yomenai)}）`, 0)
			end
			local dump = HikeiNoticeFuda.dumpOf(width, height, settei)
			if not dump then
				error(`失敗の理由が違う（{tostring(settei.riyu)}）`, 0)
			end
			return HttpService:JSONEncode(dump)
		end
	)
	DebugCommand.register(
		"SetCameraMode",
		"<プレイヤー名> <follow|classic|auto>",
		"本人の標準のカメラの動かし方を決める（follow はタッチの端末の既定と同じく、動くと後ろへ回り込むカメラ。classic は PC の既定。auto で StarterPlayer の設定に戻す）。キーボードとマウス・ゲームパッドとタッチの両方の設定に書く（Studio でスマホのカメラのガードの向き合わせを確かめる用）",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local hoshiki = if type(value) == "string" then string.lower(value) else nil
			if hoshiki == "follow" then
				player.DevComputerCameraMode = Enum.DevComputerCameraMovementMode.Follow
				player.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Follow
			elseif hoshiki == "classic" then
				player.DevComputerCameraMode = Enum.DevComputerCameraMovementMode.Classic
				player.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic
			elseif hoshiki == "auto" then
				player.DevComputerCameraMode = StarterPlayer.DevComputerCameraMovementMode
				player.DevTouchCameraMode = StarterPlayer.DevTouchCameraMovementMode
			else
				error(`follow・classic・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			return `{player.Name} の標準のカメラの動かし方を {player.DevComputerCameraMode.Name}（タッチ {player.DevTouchCameraMode.Name}）にした`
		end
	)
	DebugCommand.register(
		"SetTablet",
		"<プレイヤー名> <on|off|auto>",
		"本人の画面をタブレット（ミニマップの下の武将の詳細の2段を出さず、左上の秘計の枚を名前と「済」を残した小さい枚にする画面。"
			.. "中にいる拠点の固定札とワールドの名札は今のまま）とみなすかを決める。on はいつも、off は決してタブレットとみなさず、"
			.. "auto は端末で決める（タッチの端末で、安全な範囲の短い辺が 480 以上。Studio は SetTouchControls が on か"
			.. "SetDeviceGiji で模擬している間だけタッチの端末）。スマホの小さい画面（SetSumaho）が先で、"
			.. "スマホの小さい画面の間は on でもタブレットにしない。操作ボタンを出すか（SetTouchControls）とは別",
		function(name, value)
			local player = DebugCommand.findPlayer(name)
			local mode = TouchControls.parseMode(value)
			if not mode then
				error(`on・off・auto のどれかで指定する（{tostring(value)}）`, 0)
			end
			player:SetAttribute(SmallScreen.TABLET_ATTRIBUTE, mode)
			return `{player.Name} のタブレットの判断を {mode} にした`
		end
	)
	DebugCommand.register(
		"SetDeviceGiji",
		"<プレイヤー名> <touch|keyboard|tap|small|medium|large ...|off>",
		"本人の端末の入力の様子を模擬する（Studio で、キーボードをつないだタブレットなどのタブレットの判断を確かめる用）。"
			.. "touch はタッチがある、keyboard はキーボードがある、tap はタッチで遊んでいる（無ければキーボードとマウス）、"
			.. "small・medium・large は画面の物理的な大きさの分類。模擬の間は Studio として扱わない。"
			.. "キーボードの無い touch を一度模擬すると、keyboard を足してもタブレットのまま（off で記録も消す）。"
			.. "判断と根拠は PlayerGui.TouchControls の Attribute の Tablet・TabletKonkyo で読む",
		function(name, ...)
			local player = DebugCommand.findPlayer(name)
			local giji, bad = TouchControls.parseGiji({ ... })
			if bad then
				error(
					`touch・keyboard・tap・small・medium・large を並べるか off で指定する（{bad}）`,
					0
				)
			end
			player:SetAttribute(TouchControls.GIJI_ATTRIBUTE, giji)
			return `{player.Name} の端末の模擬を {giji or "off"} にした`
		end
	)
	DebugCommand.register(
		"DumpMotions",
		"[Shuriken|Katana|Doku|Zanbato|Makimono|Gofu|Efude|Taikyoku|Ougi|Genin]",
		"モーションの取得元（Motions.luau の MeshySources）を JSON で返す。引数なしなら、Roblox へ公開する Meshy のクリップごとに"
			.. "番号・名前・長さ（秒）・使う項目（slots）・項目に入っている R15 の体の ID（ids）と骨の体の ID（boneIds。どちらも 0 は除く）を並べ、"
			.. "R15 の体の ID の入ったクリップの数（published）と骨の体の ID の入ったクリップの数（bonePublished）を添える。"
			.. "武器種・Ougi・Genin を渡すと、その項目ごとに入っている R15 の体の ID（id。0 はまだ公開していない）と骨の体の ID"
			.. "（boneId。下忍の項目には無い）・クリップ・区間（from〜to 秒）・公開するときの腰の移動の抜き方（strip。xz・all・pose）を並べ、"
			.. "R15 の体の ID の入っていない項目の数（pending）と、骨の体の ID の入っていない項目の数（bonePending）を添える",
		function(group)
			if group == nil or group == "" then
				-- クリップごとの、使う項目と、R15 の体の ID と骨の体の ID（0 は除く）
				type ClipEntry = { slots: { string }, ids: { [number]: boolean }, boneIds: { [number]: boolean } }
				local byClip: { [number]: ClipEntry } = {}
				for _, slot in Motions.meshySlots() do
					local entry = byClip[slot.source.clip]
					if not entry then
						entry = { slots = {}, ids = {}, boneIds = {} }
						byClip[slot.source.clip] = entry
					end
					table.insert(entry.slots, Motions.meshySlotLabel(slot))
					if slot.id > 0 then
						entry.ids[slot.id] = true
					end
					if slot.boneId and slot.boneId > 0 then
						entry.boneIds[slot.boneId] = true
					end
				end
				local function sorted(set: { [number]: boolean }): { number }
					local list = {}
					for id in set do
						table.insert(list, id)
					end
					table.sort(list)
					return list
				end
				local clips = {}
				local published, bonePublished = 0, 0
				for _, clipId in Motions.meshyClipIds() do
					local clip = Motions.MeshyClips[clipId]
					local ids = sorted(byClip[clipId].ids)
					local boneIds = sorted(byClip[clipId].boneIds)
					if #ids > 0 then
						published += 1
					end
					if #boneIds > 0 then
						bonePublished += 1
					end
					table.insert(clips, {
						clip = clipId,
						name = if clip then clip.name else nil,
						length = if clip then clip.length else nil,
						slots = byClip[clipId].slots,
						ids = ids,
						boneIds = boneIds,
					})
				end
				return HttpService:JSONEncode({
					total = #clips,
					published = published,
					bonePublished = bonePublished,
					clips = clips,
				})
			end
			local slots = Motions.meshySlots(group)
			if #slots == 0 then
				error(
					`Shuriken・Katana・Doku・Zanbato・Makimono・Gofu・Efude・Taikyoku・Ougi・Genin のどれかで指定する（{tostring(
						group
					)}）`,
					0
				)
			end
			local list = {}
			local pending, bonePending = 0, 0
			for _, slot in slots do
				local clip = Motions.MeshyClips[slot.source.clip]
				if slot.id <= 0 then
					pending += 1
				end
				if slot.boneId and slot.boneId <= 0 then
					bonePending += 1
				end
				table.insert(list, {
					slot = Motions.meshySlotLabel(slot),
					id = slot.id,
					boneId = slot.boneId,
					clip = slot.source.clip,
					name = if clip then clip.name else nil,
					from = slot.source.from,
					to = slot.source.to,
					strip = slot.source.strip,
				})
			end
			return HttpService:JSONEncode({
				group = group,
				total = #list,
				pending = pending,
				bonePending = bonePending,
				slots = list,
			})
		end
	)
	-- 窓口の SetMotion の体の名前（Motions.BODIES）と、返す文での呼び方
	local bodyNames: { [string]: string } = { R15 = "R15 の体", Bone = "骨の体" }
	local function countTests(): number
		local count = 0
		for _ in motionTests do
			count += 1
		end
		return count
	end
	DebugCommand.register(
		"SetMotion",
		"<項目> <アニメーション ID|0|一時 ID|off> [区間の頭（秒） 区間の終わり（秒）] [R15|Bone] | off",
		"武器種の行動と奥義のモーションの項目（DumpMotions の slot の名前。Shuriken Attack 1・Katana Guard・Ougi Katon など）の"
			.. "アニメーション ID を差し替える。区間を渡せばその区間を、渡さなければ丸ごとを、行動（上忍と首領は型）の長さに合わせて流す。"
			.. "0 にするとその項目は流さない。最後に体（R15 か Bone。省くと R15）を渡すと、その体の差し替えにする（#16。骨の体の"
			.. "差し替えは R15 の体では使わず、R15 の体の差し替えは骨の体では使わない）。Studio では、公開していないクリップの一時 ID"
			.. "（クライアントで KeyframeSequenceProvider:RegisterKeyframeSequence が返す 32 桁の16進。登録したクライアントでしか流れない）"
			.. "も渡せる（#139）。ID の代わりに off を渡すとその項目のその体の差し替えを、項目の代わりに off を渡すとすべての差し替えを消す。"
			.. "自分の行動（クライアント）と、その項目を流用する上忍と首領の型のどちらにも、次に流すときから効く。"
			.. "差し替えはサーバーを止めるまで続き、Motions.luau は変わらない（Studio で区間の再生を試す用。確認用）",
		function(label, value, a, b, c)
			if type(label) == "string" and string.lower(label) == "off" then
				local count = countTests()
				table.clear(motionTests)
				MotionPlayer.setTests(motionTests)
				return `行動のモーションの差し替えを {count} 件消した`
			end
			if type(label) ~= "string" or not Motions.isTestLabel(label) then
				error(
					`項目は DumpMotions の slot の名前（Shuriken Attack 1・Katana Guard・Ougi Katon など。下忍は SetGeninMotion）で指定する（{tostring(
						label
					)}）`,
					0
				)
			end
			-- 体は最後の引数。区間を渡さないときは3つ目
			local body: Motions.Body = "R15"
			local from, to = a, b
			if type(a) == "string" and bodyNames[a] then
				body = a :: Motions.Body
				from, to = nil, nil
				if b ~= nil then
					error(`体（{a}）の後に引数がある。区間は体の前に渡す`, 0)
				end
			elseif c ~= nil then
				if type(c) ~= "string" or not bodyNames[c] then
					error(`体は R15 か Bone で指定する（{tostring(c)}）`, 0)
				end
				body = c :: Motions.Body
			end
			local key = Motions.testKeyOf(label, body)
			local where = `{label}（{bodyNames[body]}）`
			if type(value) == "string" and string.lower(value) == "off" then
				if from ~= nil or to ~= nil then
					error("off のときは区間を渡さない", 0)
				end
				local had = motionTests[key] ~= nil
				motionTests[key] = nil
				MotionPlayer.setTests(motionTests)
				local count = countTests()
				return if had
					then `行動のモーション {where} の差し替えを消した（差し替え {count} 件）`
					else `行動のモーション {where} は差し替えていない（差し替え {count} 件）`
			end
			local temp = Motions.isTempContent(value)
			if temp and not RunService:IsStudio() then
				error("一時 ID は Studio のテストプレイでだけ渡せる", 0)
			end
			local id = if temp then 0 else DebugCommand.toNumber(value, "アニメーション ID")
			if id < 0 or id ~= math.floor(id) then
				error(
					`アニメーション ID は 0 以上の整数か一時 ID で指定する（{tostring(value)}）`,
					0
				)
			end
			local test: Motions.MotionTest = { id = id, content = if temp then value :: string else nil }
			if from ~= nil or to ~= nil then
				local head = DebugCommand.toNumber(from, "区間の頭")
				local tail = DebugCommand.toNumber(to, "区間の終わり")
				if head < 0 or tail <= head then
					error(`区間は 0 以上で、終わりを頭より後ろにする（{head}〜{tail}）`, 0)
				end
				test.from = head
				test.to = tail
			end
			motionTests[key] = test
			MotionPlayer.setTests(motionTests)
			local range = if test.from then `区間 {test.from}〜{test.to} 秒` else "丸ごと"
			local shown = if temp then `一時 ID {value}` else tostring(id)
			return `行動のモーション {where} を {shown} にした（{range}。差し替え {countTests()} 件）`
		end
	)
	DebugCommand.register(
		"DumpMotionPlay",
		"<プレイヤー名>",
		"プレイヤーのキャラクターの今の行動（action・step・duration 秒）と体の種類（body。R15 か Bone）と、流れている行動のモーション"
			.. "（優先度が Action か Action2 のトラック。クライアントで流したものが複製される）の ID（id。一時 ID のトラックは無し）・"
			.. "Animation.AnimationId の文字列（content）・位置（position 秒）・速さ（speed。区間の終わりの姿で残しているときは 0）を"
			.. " JSON で返す（区間の再生の確認用）",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local character = player.Character
			local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
			local animator = if humanoid then humanoid:FindFirstChildOfClass("Animator") else nil
			if not character or not animator then
				error(`{player.Name} のキャラクターが出ていない`, 0)
			end
			local tracks = {}
			for _, playing in (animator :: Animator):GetPlayingAnimationTracks() do
				local priority = playing.Priority
				if priority == Enum.AnimationPriority.Action or priority == Enum.AnimationPriority.Action2 then
					local content = playing.Animation.AnimationId
					table.insert(tracks, {
						id = tonumber(string.match(content, "^rbxassetid://(%d+)$")),
						content = content,
						position = round2(playing.TimePosition),
						speed = round2(playing.Speed),
					})
				end
			end
			return HttpService:JSONEncode({
				action = character:GetAttribute("Action"),
				step = character:GetAttribute("ActionStep"),
				duration = character:GetAttribute("ActionDuration"),
				body = Appearance.motionBodyOf(character),
				tracks = tracks,
			})
		end
	)
end

function ActionService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action") :: RemoteEvent
	remote.OnServerEvent:Connect(onAction)
	registerDebugCommands()

	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		machines[player] = nil
		guardHeld[player] = nil
		kaihiDirections[player] = nil
		kaihiChains[player] = nil
		kogekiDirections[player] = nil
		received[player] = nil
		counters[player] = nil
		counterLogs[player] = nil
	end)

	-- 終わった行動を待機に戻し、続きの行動と先行入力を始める。待機でガードを押したままならガードに戻る。
	-- 戦闘の行動を受け付けない間（イベントシーン・リザルト・ロビーと待機中の人と、見せ場で戦場を止めている間 #680）は、受けておいた
	-- 先行入力を捨てる。
	-- 決着の止めの一撃の最中に入れた次の攻撃や奥義を、リザルトのフェーズで始めず奥義ゲージも使わない（#109 の PM判断 2026-10-29 09:45）
	RunService.Heartbeat:Connect(function()
		local inScene = PartyService.getPhase() == "EventScene"
		for player, machine in machines do
			-- 見せ場で戦場を止めている間（#680）は、先に出した反撃を打ち切らない
			if GuardCounterJikan.uchikiru(machine.action, acceptsBattleInput(player) or SentoTomari.chuKa()) then
				machine = counterWoUchikiru(player)
			end
			local buffered = machine.buffered
			if buffered ~= nil and not acceptsBattleInput(player) then
				local dropped = ActionState.discard(machine, buffered)
				machines[player] = dropped
				machine = dropped
			end
			if machine.action ~= nil or machine.buffered ~= nil then
				advance(player, nil)
			elseif guardHeld[player] and getHumanoid(player) and not inScene and not SentoTomari.chuKa() then
				advance(player, Actions.Guard)
			end
		end
	end)
end

return ActionService
