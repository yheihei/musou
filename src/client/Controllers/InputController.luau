--!strict
-- 入力をサーバーへの Remotes.Action に変換する。割り当ては ReplicatedStorage.Shared.InputMap にある。
-- クライアントは入力を送るだけで、行動を出せるかはサーバーが決める。
-- 行動を送る入口（pressAttack・releaseAttack・pressGuard・releaseGuard・chargeKogeki・ougi・hikei）は、
-- キーとゲームパッド（ContextActionService）と、タッチの操作ボタン（TouchControlsController）の両方から呼ぶ。
--
-- - 通常攻撃は押しっぱなしで連打扱いにする。実際の攻撃間隔はサーバーが決める。押し始めの1回の後、HOLD_REPEAT_INTERVAL ごとの
--   送り直しには送り直しの印（FireServer(Attack, 方向, true) の true。Actions.isSaisou）を付ける。サーバーは先行入力の緊急回避と
--   地上のチャージ攻撃を送り直しで上書きしない（Actions.isSaisouMushi。#56 の PM判断 2026-10-27 15:48・#137 の
--   PM判断 2026-10-30）。通常攻撃を押したままチャージ攻撃を押したときも、チャージ攻撃は1回だけ送り、送り直しは続ける
-- - 通常攻撃の入力を全部離したら、離した知らせ（Actions.AttackHanasu）を1回送る。サーバーは送り直しだけで入った先行入力の
--   通常攻撃を捨てる（#88 の PM判断 2026-11-19 15:45。0.1 秒より長く押した1回で、離した後に次の段まで出さない）。
--   離した知らせが来ない場面で離したことにしたとき・割り当ての取り消しでも送る。
--   ほかの入力を押している間に重ねて押した通常攻撃（Z を押したまま左クリック、タッチの攻撃のボタンの2本目の指）は、
--   送り直しではない別の押しとして1回送る（離したときに捨てられず、押した回数だけ段が出る）。1回の押しが2つの入口から
--   同時に届いたとき（KASANE_MIN 秒の内）は送らない
-- - 通常攻撃とチャージ攻撃には、送ったときの移動の入力の水平の方向（Humanoid.MoveDirection）を添える。大きさが
--   KogekiHosei.INPUT_MIN に届かなければ添えない。サーバーが段の始めの向きに使う（#99 の PM判断 2026-10-23）
-- - 通常攻撃とガードは、押している入力を、キーとゲームパッドは入力ごと（入力の種類とキー。LeftShift と RightShift、Shift と
--   ゲームパッドの L1、2台のゲームパッドの L1 は別）、タッチの操作ボタンは1つで覚え（ReplicatedStorage.Shared.InputHolders）、
--   全部を離すまで続ける。ガードは押し始めに Guard true、全部を離したときに Guard false を1回ずつ送る（#56 の PM判断
--   2026-10-27 13:51 の3。前は割り当てのキーを1つの元にまとめていたので、2つ押して片方を離すとガードが解けた）
-- - 離した知らせが来ない場面では、押している入力を離したことにする。窓の焦点が外れた（アプリを裏へ回した）・Roblox の
--   メニューを開いたときは全部、文字の入力欄（チャット）を選んだときはキーとゲームパッドの分、ゲームパッドが外れたときは
--   そのゲームパッドの分。押したまま戻っても、押し直すまで始めない
-- - 右クリックは、ドラッグせずに離したときだけ送る（右ドラッグはカメラの回転に使う）
-- - ガードは押したときと離したときに送り、ガード中に方向を入れ始めたら緊急回避を送る。方向は Humanoid.MoveDirection から
--   読むので、キー・スティック・タッチのサムスティックのどれで方向を入れても同じに出る
-- - タッチの操作ボタンは TouchControlsController が出す。ジャンプは Roblox 標準の入力（Space・A・標準のジャンプボタン）のまま
-- - 秘計の 1〜3 キーと重なる道具の持ち物欄は消す
-- - setEnabled(false) の間（イベントシーンの再生中）は何も送らない。止めるときに押していた通常攻撃とガードは離したことにする
-- - 見せ場の間（MisebaMa。#674）も送らない。割り当ては外さず、押しても押したことにしない（押したまま間が明けても、押し直すまで
--   始めない）。始まる時に押していた通常攻撃とガードは離したことにする
-- - 戦闘の操作は、戦闘のフェーズの出撃メンバー（待機中でない人）の間だけ割り当てて送る（PartyClient で決める）。
--   ロビー・タイトル画面・リザルト・イベントシーンの間は割り当てを外し、B（奥義）・十字キー（秘計）・X・Y・L1 を画面の操作
--   （Roblox 標準の選ぶボタンの移動と、InputMap の画面の操作）に回す。タイトル画面や出撃前の画面の後ろで奥義などが出ないように（#148）
-- - 行動を送ったら、負荷の記録（#76）の間だけ登録される関数に知らせる（setSoshinListener。入力の反応を数える）
-- - テストプレイでの確認用に、このモジュール（PlayerScripts.Client.Controllers.InputController）の Attribute に、押している
--   入力（GuardOshite・KogekiOshite。入力の名前を空白でつなぐ。キーとゲームパッドは「入力の種類.キー」、タッチの操作ボタンは
--   Touch）と、最後の KIROKU_MAX 件の押す・離すの記録（OshiteKiroku。1行に「{workspace:GetServerTimeNow の時刻} {操作}
--   {押す・離す・取り消し・まとめて離す} {入力（まとめて離したときは理由）} [→ 送った Guard・AttackHanasu] [ガード {数} 攻撃 {数}]」）を書く

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Actions = require(ReplicatedStorage.Shared.Actions)
local InputHolders = require(ReplicatedStorage.Shared.InputHolders)
local InputMap = require(ReplicatedStorage.Shared.InputMap)
local KogekiHosei = require(ReplicatedStorage.Shared.KogekiHosei)
local MisebaMa = require(script.Parent.Parent.MisebaMa)
local PartyClient = require(script.Parent.Parent.PartyClient)

local InputController = {}

-- 押しっぱなしの通常攻撃を送り直す間隔（秒）
local HOLD_REPEAT_INTERVAL = 0.1
-- 重ねて押した通常攻撃を別の押しとして送る、前の押しからの間隔の下限（秒）
local KASANE_MIN = 0.03
-- 右クリックとみなすマウスの移動量（ピクセル）と押している時間（秒）の上限
local CLICK_MAX_MOVE = 6
local CLICK_MAX_TIME = 0.35
-- 方向入力の大きさがこれを超えたら、方向を入れ始めたとみなす
local DIRECTION_THRESHOLD = 0.5
-- 確認用の Attribute に残す押す・離すの記録の件数
local KIROKU_MAX = 20

local RIGHT_CLICK = "UserInputType.MouseButton2"

-- 押している入力の元。Key はキーとゲームパッド、Touch はタッチの操作ボタン
export type Source = InputHolders.Moto

local remote: RemoteEvent
-- 通常攻撃とガードを押している入力
local attackHolders = InputHolders.new()
local guardHolders = InputHolders.new()
-- 押す・離すの記録（確認用の Attribute）
local kiroku: { string } = {}
-- 押しっぱなしの通常攻撃を送り直すループの番号。押し直したら前のループを止める
local attackLoop = 0
-- 最後に通常攻撃を押した時刻（os.clock）
local attackOshitaAt = 0
-- 入力を送るか。イベントシーンの再生中は false
local enabled = true
-- 戦闘の操作を割り当てて受け付けているか（戦闘のフェーズの出撃メンバーの間だけ true）
local active = false
local activeChanged = Instance.new("BindableEvent")

-- 戦闘の操作を受け付けているかが変わったときに、受け付けているかで発火する
InputController.activeChanged = activeChanged.Event

local guardChanged = Instance.new("BindableEvent")
-- ガードを押し始めたとき（true）と、全部の入力の元で離したとき（false）に発火する。
-- GuardCameraController がガードの始めにカメラをそろえるのに使う（#56）
InputController.guardChanged = guardChanged.Event

local kinkyuKaihiSent = Instance.new("BindableEvent")
-- ガード中に方向を入れ始めて緊急回避を送ったときに発火する。
-- GuardCameraController がカメラをそろえている途中なら打ち切るのに使う（#56 の PM判断 2026-10-24 15:45）
InputController.kinkyuKaihiSent = kinkyuKaihiSent.Event

type InputEnum = Enum.KeyCode | Enum.UserInputType

-- 行動を送ったことを知らせる関数（負荷の記録の入力の反応を数える KotaiFukaController が、記録の間だけ登録する）
local soshinListener: ((action: Actions.Action) -> ())? = nil

-- saisou は押しっぱなしの通常攻撃の送り直しの印（true だけ送る）
local function send(action: Actions.Action, argument: any?, saisou: boolean?)
	if enabled and active and not MisebaMa.isChu() then
		remote:FireServer(action, argument, if saisou then true else nil)
		local listener = soshinListener
		if listener then
			-- 記録の失敗で、押しっぱなしの通常攻撃を送り直すループを止めない
			local ok, err = pcall(listener, action)
			if not ok then
				warn(`InputController: 送った行動を負荷の記録へ知らせられなかった: {err}`)
			end
		end
	end
end

-- 通常攻撃とチャージ攻撃に添える、今の移動の入力の水平の方向。入れていなければ nil
local function kogekiDirection(): Vector3?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local move = humanoid.MoveDirection
	local flat = Vector3.new(move.X, 0, move.Z)
	return if flat.Magnitude >= KogekiHosei.INPUT_MIN then flat else nil
end

-- 押す・離すの1行（操作・出来事・入力・送った Guard）と、押している入力を確認用の Attribute に書く
local function kaku(sosa: string, dekigoto: string, nyuryoku: string, okutta: string?)
	local line = string.format(
		"%.2f %s %s %s%s [ガード %d 攻撃 %d]",
		workspace:GetServerTimeNow(),
		sosa,
		dekigoto,
		nyuryoku,
		if okutta then ` → {okutta}` else "",
		InputHolders.count(guardHolders),
		InputHolders.count(attackHolders)
	)
	table.insert(kiroku, line)
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
	script:SetAttribute("GuardOshite", table.concat(InputHolders.namesOf(guardHolders), " "))
	script:SetAttribute("KogekiOshite", table.concat(InputHolders.namesOf(attackHolders), " "))
	script:SetAttribute("OshiteKiroku", table.concat(kiroku, "\n"))
end

-- 入力の元 source の入力。キーとゲームパッドは届いた入力の種類とキーで分け、タッチの操作ボタンは1つにまとめる
local function nyuryokuOf(source: Source, input: InputObject?): InputHolders.Nyuryoku
	if input and source == "Key" then
		return InputHolders.of("Key", input.UserInputType.Name, input.KeyCode.Name)
	end
	return InputHolders.of(source)
end

-- 通常攻撃を押す。どれかの入力を押している間、HOLD_REPEAT_INTERVAL ごとに送り直す（2回目からは送り直しの印を付ける）。
-- ほかの入力を押している間に重ねて押したら、印の無い通常攻撃を1回送る（別の押し。#88）。
-- input はキーとゲームパッドの入力（タッチの操作ボタンは渡さない）
function InputController.pressAttack(source: Source, input: InputObject?)
	if MisebaMa.isChu() then
		return
	end
	local nyuryoku = nyuryokuOf(source, input)
	local hajime = InputHolders.press(attackHolders, nyuryoku)
	local now = os.clock()
	local kasane = not hajime and now - attackOshitaAt >= KASANE_MIN
	attackOshitaAt = now
	kaku("Attack", "押す", InputHolders.nameOf(nyuryoku), if kasane then "Attack（重ねて押した）" else nil)
	if kasane then
		send(Actions.Attack, kogekiDirection())
	end
	if not hajime then
		return
	end
	attackLoop += 1
	local loop = attackLoop
	task.spawn(function()
		local saisou = false
		while loop == attackLoop and InputHolders.isHeld(attackHolders) do
			send(Actions.Attack, kogekiDirection(), saisou)
			saisou = true
			task.wait(HOLD_REPEAT_INTERVAL)
		end
	end)
end

-- 通常攻撃の離し終わり（全部の入力を離した）を送る。サーバーに残った送り直しの先行入力を捨てさせる（#88）。
-- 入力の反応の記録（soshinListener）には知らせない（行動を始める入力ではない）
local function endAttack()
	remote:FireServer(Actions.AttackHanasu)
end

-- 通常攻撃を離す。全部の入力を離したら送り直すのをやめ、離した知らせを送る
function InputController.releaseAttack(source: Source, input: InputObject?)
	local nyuryoku = nyuryokuOf(source, input)
	local owari = InputHolders.release(attackHolders, nyuryoku)
	if owari then
		endAttack()
	end
	kaku("Attack", "離す", InputHolders.nameOf(nyuryoku), if owari then "AttackHanasu" else nil)
end

-- ガードを押す。何も押していなかったところへ押したときに送る
function InputController.pressGuard(source: Source, input: InputObject?)
	if MisebaMa.isChu() then
		return
	end
	local nyuryoku = nyuryokuOf(source, input)
	local hajime = InputHolders.press(guardHolders, nyuryoku)
	if hajime then
		send(Actions.Guard, true)
		guardChanged:Fire(true)
	end
	kaku("Guard", "押す", InputHolders.nameOf(nyuryoku), if hajime then "Guard true" else nil)
end

-- ガードの離し終わり（全部の入力を離した）を送る
local function endGuard()
	send(Actions.Guard, false)
	guardChanged:Fire(false)
end

-- ガードを離す。全部の入力を離したときに送る
function InputController.releaseGuard(source: Source, input: InputObject?)
	local nyuryoku = nyuryokuOf(source, input)
	local owari = InputHolders.release(guardHolders, nyuryoku)
	if owari then
		endGuard()
	end
	kaku("Guard", "離す", InputHolders.nameOf(nyuryoku), if owari then "Guard false" else nil)
end

-- 行動を送るたびに、送った後で呼ぶ関数を登録する（nil で外す）。送り方は変えない
function InputController.setSoshinListener(listener: ((action: Actions.Action) -> ())?)
	soshinListener = listener
end

function InputController.chargeKogeki()
	send(Actions.ChargeKogeki, kogekiDirection())
end

function InputController.ougi()
	send(Actions.Ougi)
end

-- 秘計の枚を切る。slot は枚の番号
function InputController.hikei(slot: number)
	send(Actions.Hikei, slot)
end

-- 押している通常攻撃とガードの入力を hanasu で離したことにする（離した知らせが来ない場面と、割り当てを外すとき）。
-- ガードを全部離したら Guard false を送る（入力を送らない間・戦闘の操作を受け付けていない間も送り、サーバーにガードを残さない）。
-- 通常攻撃を全部離したら離した知らせを送る
local function releaseBy(riyu: string, hanasu: (holders: InputHolders.Holders) -> boolean)
	local attackHeld = InputHolders.isHeld(attackHolders)
	local guardHeld = InputHolders.isHeld(guardHolders)
	local attackOwari = hanasu(attackHolders)
	if attackOwari then
		endAttack()
	end
	local owari = hanasu(guardHolders)
	if owari then
		remote:FireServer(Actions.Guard, false)
		guardChanged:Fire(false)
	end
	if attackHeld or guardHeld then
		local okutta: { string } = {}
		if owari then
			table.insert(okutta, "Guard false")
		end
		if attackOwari then
			table.insert(okutta, "AttackHanasu")
		end
		kaku("Guard・Attack", "まとめて離す", riyu, if #okutta > 0 then table.concat(okutta, "・") else nil)
	end
end

-- 押しっぱなしの通常攻撃をやめ、押していたガードは離したことにする
local function releaseAll(riyu: string)
	releaseBy(riyu, InputHolders.releaseAll)
end

-- 入力を送るかを切り替える。止めるときは、押しっぱなしの通常攻撃をやめ、押していたガードは離したことにする
function InputController.setEnabled(value: boolean)
	if not value and enabled then
		releaseAll("入力を止める")
	end
	enabled = value
end

-- 戦闘の操作を受け付けているか（戦闘のフェーズの出撃メンバーの間）
function InputController.isActive(): boolean
	return active
end

-- 対応表の入力を Enum に直す。右クリックは別に扱うので、含まれていたかを2つ目に返す
local function toEnums(binding: InputMap.Binding): ({ InputEnum }, boolean)
	local enums: { InputEnum } = {}
	local rightClick = false
	for _, list in { binding.keyboard, binding.gamepad } do
		for _, input in list do
			if input == RIGHT_CLICK then
				rightClick = true
				continue
			end
			local kind, name = InputMap.parse(input)
			local ok, value = pcall(function(): any
				return (Enum :: any)[kind :: string][name :: string]
			end)
			if ok and value then
				table.insert(enums, value)
			else
				warn(`InputController: 対応表の入力 {input} は Enum に無い`)
			end
		end
	end
	return enums, rightClick
end

-- 右クリックでドラッグしなかったときに onClick を呼ぶ
local rightClickHandlers: { () -> () } = {}
local function watchRightClick()
	local pressedAt: number? = nil
	local moved = 0
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and not processed then
			pressedAt = os.clock()
			moved = 0
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if pressedAt and input.UserInputType == Enum.UserInputType.MouseMovement then
			moved += input.Delta.Magnitude
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton2 or not pressedAt then
			return
		end
		local isClick = moved <= CLICK_MAX_MOVE and os.clock() - (pressedAt :: number) <= CLICK_MAX_TIME
		pressedAt = nil
		if isClick then
			for _, handler in rightClickHandlers do
				handler()
			end
		end
	end)
end

-- 押したときに1回だけ onPress を呼ぶ操作を割り当てる
local function bindPress(name: string, binding: InputMap.Binding, onPress: () -> ())
	local enums, rightClick = toEnums(binding)
	ContextActionService:BindAction(name, function(_, state)
		if state == Enum.UserInputState.Begin then
			onPress()
		end
		return Enum.ContextActionResult.Sink
	end, false, table.unpack(enums))
	if rightClick then
		table.insert(rightClickHandlers, onPress)
	end
end

local function bindAttack()
	local enums = toEnums(InputMap.Attack)
	ContextActionService:BindAction("Attack", function(_, state, input)
		if state == Enum.UserInputState.Begin then
			InputController.pressAttack("Key", input)
		elseif state == Enum.UserInputState.End then
			InputController.releaseAttack("Key", input)
		elseif state == Enum.UserInputState.Cancel then
			local nyuryoku = nyuryokuOf("Key", input)
			local owari = InputHolders.cancel(attackHolders, nyuryoku)
			if owari then
				endAttack()
			end
			kaku("Attack", "取り消し", InputHolders.nameOf(nyuryoku), if owari then "AttackHanasu" else nil)
		end
		-- マウスの左ボタンは画面の操作にも渡す
		return Enum.ContextActionResult.Pass
	end, false, table.unpack(enums))
end

local function bindGuard()
	local enums = toEnums(InputMap.Guard)
	ContextActionService:BindAction("Guard", function(_, state, input)
		if state == Enum.UserInputState.Begin then
			InputController.pressGuard("Key", input)
		elseif state == Enum.UserInputState.End then
			InputController.releaseGuard("Key", input)
		elseif state == Enum.UserInputState.Cancel then
			-- 割り当てを外したとき（どのキーでもない入力が届く）は、キーとゲームパッドの分を全部離す
			local nyuryoku = nyuryokuOf("Key", input)
			local owari = InputHolders.cancel(guardHolders, nyuryoku)
			if owari then
				endGuard()
			end
			kaku("Guard", "取り消し", InputHolders.nameOf(nyuryoku), if owari then "Guard false" else nil)
		end
		return Enum.ContextActionResult.Sink
	end, false, table.unpack(enums))
end

-- ガード中に方向を入れ始めたら、その水平の方向で緊急回避を送る。
-- 方向は Humanoid.MoveDirection（移動の入力をカメラの向きでワールドの向きにしたもの）から読む。
-- キー・ゲームパッドのスティック・タッチのサムスティックのどれも、Roblox 標準の操作が MoveDirection に書く
local function watchKinkyuKaihi()
	local wasMoving = false
	RunService.RenderStepped:Connect(function()
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local move = if humanoid then humanoid.MoveDirection else Vector3.zero
		local flat = Vector3.new(move.X, 0, move.Z)
		local moving = flat.Magnitude > DIRECTION_THRESHOLD
		if InputHolders.isHeld(guardHolders) and moving and not wasMoving then
			send(Actions.KinkyuKaihi, flat.Unit)
			kinkyuKaihiSent:Fire()
		end
		wasMoving = moving
	end)
end

-- 離した知らせが来ない場面で、押している入力を離したことにする（取り残したガードと押しっぱなしの通常攻撃が続かないように）。
-- 押したまま戻っても、押し直すまで始めない
local function watchHanashiWasure()
	-- 窓の焦点が外れた（アプリを裏へ回した・ほかの窓を選んだ）と Roblox のメニューを開いた間は、キーもタッチも離した知らせが
	-- 届かないことがある。タッチの操作ボタンの指は TouchControlsController が同じ場面で離す
	UserInputService.WindowFocusReleased:Connect(function()
		releaseAll("窓の焦点")
	end)
	GuiService.MenuOpened:Connect(function()
		releaseAll("メニュー")
	end)
	-- 文字の入力欄（チャット）を選んだ間のキーは入力欄が受けるので、キーとゲームパッドの分を離す（タッチの操作ボタンは残す）
	UserInputService.TextBoxFocused:Connect(function()
		releaseBy("文字の入力", function(holders)
			return InputHolders.releaseMoto(holders, "Key")
		end)
	end)
	-- 外れたゲームパッドのボタンは離した知らせが来ないので、そのゲームパッドの分を離す
	UserInputService.GamepadDisconnected:Connect(function(gamepad: Enum.UserInputType)
		releaseBy(`{gamepad.Name} が外れた`, function(holders)
			return InputHolders.releaseShurui(holders, gamepad.Name)
		end)
	end)
end

-- 秘計の 1〜3 キーと重なるので、道具の持ち物欄（Backpack）を消す。このゲームは道具を使わない。
-- 読み込み直後は失敗することがあるので、通るまでやり直す
local function disableBackpack()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			return
		end
		task.wait(0.5)
	end
	warn("InputController: 持ち物欄を消せなかった")
end

-- 戦闘の操作の割り当ての名前（外すときに使う）
local function combatActionNames(): { string }
	local names = { "Attack", "Guard", "ChargeKogeki", "Ougi" }
	for slot in InputMap.Hikei do
		table.insert(names, `Hikei{slot}`)
	end
	return names
end

local function bindCombat()
	table.clear(rightClickHandlers)
	bindAttack()
	bindGuard()
	bindPress("ChargeKogeki", InputMap.ChargeKogeki, InputController.chargeKogeki)
	bindPress("Ougi", InputMap.Ougi, InputController.ougi)
	for slot, binding in InputMap.Hikei do
		bindPress(`Hikei{slot}`, binding, function()
			InputController.hikei(slot)
		end)
	end
end

local function unbindCombat()
	for _, name in combatActionNames() do
		ContextActionService:UnbindAction(name)
	end
	table.clear(rightClickHandlers)
end

-- 本人が戦闘のフェーズの出撃メンバー（待機中でない人）か
local function inBattle(): boolean
	local state = PartyClient.get()
	local me = PartyClient.me()
	return state ~= nil and state.phase == "Battle" and me ~= nil and not me.waiting
end

-- 戦闘の操作を受け付けるかを PartyState に合わせる。外すときは押していた通常攻撃とガードを離したことにする
local function refreshActive()
	local next = inBattle()
	if next == active then
		return
	end
	if next then
		bindCombat()
	else
		unbindCombat()
		releaseAll("戦闘の外")
	end
	active = next
	activeChanged:Fire(next)
end

function InputController.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action") :: RemoteEvent

	watchRightClick()
	watchKinkyuKaihi()
	watchHanashiWasure()
	PartyClient.changed:Connect(refreshActive)
	MisebaMa.changed:Connect(function(chu: boolean)
		if chu then
			releaseAll("見せ場")
		end
	end)
	refreshActive()
	task.spawn(disableBackpack)
end

return InputController
