--!strict
-- 操作と入力の対応表。PC（キーボードとマウス）とゲームパッドの割り当てと、画面に出すボタン表記を持つ。
-- 割り当てを変えるときは、この表だけを直す。InputController と画面のボタン表記（秘計の枚・画面の操作の案内）はここから引く。
-- 戦闘の操作（all）と画面の操作（menuAll。タイトル画面・出撃前の画面・窓）に分ける。戦闘の操作は戦闘のフェーズの出撃メンバー
-- だけが送り、それ以外の間（ロビー・タイトル画面など）は割り当てを外して画面の操作に回す（InputController。#148）。
--
-- - 入力は "KeyCode.<名前>" か "UserInputType.<名前>" の文字列で書く（Lune のテストで読むため）
-- - 右クリック（UserInputType.MouseButton2）は右ドラッグのカメラの回転と両立させるため、
--   押して離したとき（ドラッグしなかったとき）に1回だけ送る。押している間を使う操作には割り当てない
-- - ジャンプは Roblox 標準の割り当て（Space と A）のまま使うので、ここには置かない
-- - 緊急回避はボタンではなく、ガード中の方向入力で出す
-- - スマホの戦闘の操作ボタンは TouchControlsController が出す（ここには置かない。ジャンプはスマホも標準のジャンプボタン）
-- - 戦闘の HUD の操作の案内と、それを出し直す入力（H・十字キー下）は、#182 の PM判断 2026-10-22 18:46（常時 HUD の引き算）で
--   消した。H と十字キー下は戦闘で使っていない
-- - 割り当てか表記を変えたら、ロビーの高札の絵（プレースの Workspace.Lobby.Kosatsu。#277）も直す。assets/kosatsu/kosatsu.py の
--   頭の表を直して作り直し、左右の絵を upload_image で上げて、Kosatsu.Ita.E の Hidari・Migi の Image を替える
-- - 高札「チャージ攻撃と守り」（プレースの Workspace.Lobby.Kosatsu2・Kosatsu3。#335）も、次のどれかを変えたら直す:
--   通常攻撃・チャージ攻撃・ガードの割り当てか表記、チャージ攻撃の数と効き方（C1〜C6。Combo.chargeIndex と Config の Bukishu 節）、
--   ガードカウンターの出し方（GuardCounter.luau と Config の GuardCounter 節）、ガードできない攻撃（Damage.luau の guardable）、
--   敵の将の大技の合図の見た目（体が光り、足もとに赤い範囲。JoninKotaiService の予備動作）。
--   assets/kosatsu/kosatsu2.py の頭の表を直して作り直し（絵も変わるなら gen_waza の指示文から codex で描き直す）、4 枚の絵を
--   upload_image で上げて、E1〜E4 の Image を替える（#422 で 2 枚に分けた。E1・E2 は Kosatsu2.Ita.E、E3・E4 は Kosatsu3.Ita.E。
--   置き場所と分け方は tools/place/lobby_kosatsu_oku.luau）
-- - 高札は 2 枚とも英語版がある（#394。日本語の設定でない人に出す）。どちらの道具も頭の表に ja と en があるので、両方を直し、
--   `--gengo en` でも作り直して（出力の名前の尾が _en）、英語版の絵も上げ直す。英語版の絵の ID はプレースでなく
--   src/shared/KosatsuE.luau の表に入れる（KosatsuController が、日本語でない人の画面でだけ絵を替える）

-- - 表記の定義は日本語のまま持つ（データ。キーの名前の "Q"・"R1" は言語で変わらない）。言語で変わる表記（「十字キー左」
--   「クリック」）は、画面に出す口（hyokiOf。Ui.label が通る）が文字の表から今の言語で引く（#392）

local Moji = require("./Moji")

export type Labels = {
	Keyboard: string,
	Gamepad: string,
}

export type Binding = {
	keyboard: { string },
	gamepad: { string },
	-- 画面に出すボタン表記
	labels: Labels,
}

-- 押している間の扱い。Press は押したときに1回、Repeat は押している間くり返し、Hold は押したときと離したとき
export type Trigger = "Press" | "Repeat" | "Hold"

export type Operation = Binding & {
	trigger: Trigger,
}

local InputMap = {}

-- Z と X は、矢印キーで動く人と、マウスのクリックがタッチとして届く環境（Studio のテストプレイなど）向け
InputMap.Attack = {
	trigger = "Repeat",
	keyboard = { "UserInputType.MouseButton1", "KeyCode.Z" },
	gamepad = { "KeyCode.ButtonX" },
	labels = { Keyboard = "左クリック・Z", Gamepad = "X" },
} :: Operation

InputMap.ChargeKogeki = {
	trigger = "Press",
	keyboard = { "UserInputType.MouseButton2", "KeyCode.X", "KeyCode.E" },
	gamepad = { "KeyCode.ButtonY" },
	labels = { Keyboard = "右クリック・X・E", Gamepad = "Y" },
} :: Operation

InputMap.Guard = {
	trigger = "Hold",
	keyboard = { "KeyCode.LeftShift", "KeyCode.RightShift" },
	gamepad = { "KeyCode.ButtonL1" },
	labels = { Keyboard = "Shift", Gamepad = "L1" },
} :: Operation

InputMap.Ougi = {
	trigger = "Press",
	keyboard = { "KeyCode.Q" },
	gamepad = { "KeyCode.ButtonB" },
	labels = { Keyboard = "Q", Gamepad = "B" },
} :: Operation

-- 秘計の枚ごとの割り当て。何枚目の枚かは配列の番号
InputMap.Hikei = {
	{
		keyboard = { "KeyCode.One" },
		gamepad = { "KeyCode.DPadLeft" },
		labels = { Keyboard = "1", Gamepad = "十字キー左" },
	},
	{
		keyboard = { "KeyCode.Two" },
		gamepad = { "KeyCode.DPadUp" },
		labels = { Keyboard = "2", Gamepad = "十字キー上" },
	},
	{
		keyboard = { "KeyCode.Three" },
		gamepad = { "KeyCode.DPadRight" },
		labels = { Keyboard = "3", Gamepad = "十字キー右" },
	},
} :: { Binding }

-- イベントシーンのスキップ。再生中だけ受け付け、押したら取り消せない。
-- Space と A は標準のジャンプと重なるので使わず、左手で押せる F と、戦闘で使わない R1 にする
InputMap.Skip = {
	trigger = "Press",
	keyboard = { "KeyCode.F" },
	gamepad = { "KeyCode.ButtonR1" },
	labels = { Keyboard = "F", Gamepad = "R1" },
} :: Operation

-- 画面の操作。戦闘の操作の割り当てを外している間（戦闘のフェーズの外）だけ受け付けるので、戦闘の操作と同じボタンを使ってよい。
-- ゲームパッドの決定（選んだボタンを A で押す）と選ぶボタンの移動（スティックと十字キー）は Roblox 標準の画面の操作なので、
-- 決定は表記だけを持つ。START と SELECT は Roblox のメニューと画面の操作の切り替えに使われるので割り当てない

-- タイトル画面の「はじめる」。タイトル画面を出している間だけ受け付ける。画面のボタンのクリックとタッチのほか、Enter と、
-- ゲームパッドの A・B・X・Y のどれでも押せる（決定と思って押したボタンがどれでも進めるように。#148）。表記は A
InputMap.Hajimeru = {
	trigger = "Press",
	keyboard = { "KeyCode.Return", "KeyCode.KeypadEnter" },
	gamepad = { "KeyCode.ButtonA", "KeyCode.ButtonB", "KeyCode.ButtonX", "KeyCode.ButtonY" },
	labels = { Keyboard = "Enter", Gamepad = "A" },
} :: Operation

-- 決定。表記だけを持つ（押すのは Roblox 標準の画面の操作。マウスはクリック、ゲームパッドは選んだボタンを A）
InputMap.Kettei = {
	keyboard = {},
	gamepad = {},
	labels = { Keyboard = "クリック", Gamepad = "A" },
} :: Binding

-- 戻る。出撃前の画面では前の画面へ戻り（最初の画面は閉じる）、窓（特技ツリー）では閉じる。マウスでは画面のボタンで戻るので、ゲームパッドだけ
InputMap.Modoru = {
	trigger = "Press",
	keyboard = {},
	gamepad = { "KeyCode.ButtonB" },
	labels = { Keyboard = "", Gamepad = "B" },
} :: Operation

-- 出撃前の画面で、今の選択のまま次の画面へ進む。キャラの画面では出撃の帯を選ぶだけ（出撃は A で押す）。ゲームパッドだけ
InputMap.ShutsugekiHe = {
	trigger = "Press",
	keyboard = {},
	gamepad = { "KeyCode.ButtonY" },
	labels = { Keyboard = "", Gamepad = "Y" },
} :: Operation

-- 窓口の SetInputKind が書く Player の Attribute（"Keyboard"・"Gamepad"・"Touch"）。書いてある間、画面のボタン表記と
-- ゲームパッドで選ぶボタンの扱いを、その入力の種類に決めて出す（Studio の模擬入力はキーボード扱いで届き、表記が切り替わらないため）
InputMap.KIND_ATTRIBUTE = "InputKind"

-- 入力の文字列を Enum の種類と名前に分ける。形が違えば nil
function InputMap.parse(input: string): (("KeyCode" | "UserInputType")?, string?)
	local kind, name = string.match(input, "^(%a+)%.(%w+)$")
	if kind == "KeyCode" or kind == "UserInputType" then
		return kind :: any, name
	end
	return nil, nil
end

-- 言語で変わる表記の、文字の表のキー（表記の表 labels → 入力の種類 → キー。#392）。ここに無い表記はどの言語でも定義のまま出す
local HYOKI_KEY: { [Labels]: { [string]: string } } = {
	[InputMap.Hikei[1].labels] = { Gamepad = "Input.Label.Hikei1.Gamepad" },
	[InputMap.Hikei[2].labels] = { Gamepad = "Input.Label.Hikei2.Gamepad" },
	[InputMap.Hikei[3].labels] = { Gamepad = "Input.Label.Hikei3.Gamepad" },
	[InputMap.Kettei.labels] = { Keyboard = "Input.Label.Kettei.Keyboard" },
}

-- 画面に出すボタン表記（今の言語）。shurui は "Keyboard" か "Gamepad"。表にキーのある表記は文字の表から引き、ほかは定義のまま
function InputMap.hyokiOf(labels: Labels, shurui: "Keyboard" | "Gamepad"): string
	local teigi = if shurui == "Gamepad" then labels.Gamepad else labels.Keyboard
	local keys = HYOKI_KEY[labels]
	local key = if keys then keys[shurui] else nil
	return if key then Moji.namae(key, teigi) else teigi
end

export type Entry = { name: string, device: "keyboard" | "gamepad", input: string }

local function addEntries(result: { Entry }, name: string, binding: Binding)
	for _, input in binding.keyboard do
		table.insert(result, { name = name, device = "keyboard" :: "keyboard", input = input })
	end
	for _, input in binding.gamepad do
		table.insert(result, { name = name, device = "gamepad" :: "gamepad", input = input })
	end
end

-- 戦闘の操作（とイベントシーンのスキップ）のすべての入力を、操作の名前と一緒に列挙する
-- （テストと重なりの確認に使う）
function InputMap.all(): { Entry }
	local result = {}
	addEntries(result, "Attack", InputMap.Attack)
	addEntries(result, "ChargeKogeki", InputMap.ChargeKogeki)
	addEntries(result, "Guard", InputMap.Guard)
	addEntries(result, "Ougi", InputMap.Ougi)
	for slot, binding in InputMap.Hikei do
		addEntries(result, `Hikei{slot}`, binding)
	end
	addEntries(result, "Skip", InputMap.Skip)
	return result
end

-- 画面の操作のすべての入力を、操作の名前と一緒に列挙する（テストと重なりの確認に使う）
function InputMap.menuAll(): { Entry }
	local result = {}
	addEntries(result, "Hajimeru", InputMap.Hajimeru)
	addEntries(result, "Kettei", InputMap.Kettei)
	addEntries(result, "Modoru", InputMap.Modoru)
	addEntries(result, "ShutsugekiHe", InputMap.ShutsugekiHe)
	return result
end

return InputMap
