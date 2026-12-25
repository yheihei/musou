--!strict
-- 端末と入力の判断の入口（#222 の PM判断 2026-12-02）。「重い端末か」「タッチで操作しているか」「画面が小さいか」
-- 「今の入力の種類」の 4 つの問いを 1 つずつの関数にまとめ、画面と間引きはこの 4 つのどれかを読む。Roblox の API は使わない。
-- クライアントの入口は src/client/Ui.luau（表の「Ui の入口」）で、TouchControlsController が端末の様子を集めて決める。
--
-- | 問い | 関数（ここ） | Ui の入口 | 決め方 | 窓口の上書き |
-- |---|---|---|---|---|
-- | 重い端末か | omoiOf | Ui.isOmoiTanmatsu | サーバーへ知らせる端末の種類が Touch（スマホ・タブレット。TouchControls.tabletKonkyoOf が nil でない。キーボードをつないだタブレットも含む）。入力の種類と画面の大きさは見ない | SetTouchControls on・SetDeviceGiji（クライアントとサーバーの両方）。SetTanmatsu はサーバーの下忍の数だけ |
-- | タッチで操作しているか | touchSosaOf | Ui.isTouchInput | UserInputService.PreferredInput が Touch（TouchControls.isActive）。ゲームパッドやキーボードへ替えたら false | SetTouchControls on・off、SetDeviceGiji の tap |
-- | 画面が小さいか | chiisaiOf | Ui.isSmallScreen | 安全な範囲の幅か高さが Config.luau の SmallScreen 節の Width x Height（1000 x 480）に満たない（SmallScreen.isSmall）。入力の種類と端末の種類は見ない | SetScreenSize |
-- | 今の入力の種類 | nyuryokuOf（最初は shokiNyuryokuOf） | Ui.inputKind | 最後に使った入力（Keyboard・Gamepad・Touch。キーボードとマウスは Keyboard）。端末の種類と画面の大きさは見ない | SetInputKind |
--
-- 使いどころ（どの画面・どの間引きがどれを読むか）
--
-- | 問い | 読む所 |
-- |---|---|
-- | 重い端末か | 重さのための間引き 4 つ。下忍の個体の上限 0.7 倍（サーバー。組に 1 人でもいれば全員。GeninKotai.capOf、#204）、兵站切断の光の上限（AuraController。HikariMaxSumaho）、花吹雪の花びらの枚数 0.6 倍（HanabiraController。TouchBai）、雨の粒の数 0.6 倍（TenkiController。Tenki.tsubuRateOf の OmoiBai。#404） |
-- | タッチで操作しているか | 戦闘の操作ボタン（TouchControlsController。TouchControls.isShown。戦闘の HUD をタッチの配置にするかは下の表）、スキップのボタンの大きさと位置（SkipController の place。押すキーの表記は今の入力の種類）、会話の枠が右上のスキップを避けるか（KaiwaMado）、足元の帯の置き場所（Ui.touchHaichi。画面が小さい人も同じ置き場所。下の表の hudTouchHaichiOf）、選択画面の指で押せる大きさの下限（MakiMado。SentakuMaki.haichiOf）、ガードのカメラが読む標準のカメラの設定（GuardCameraController。GuardCamera.isFollow） |
-- | 画面が小さいか | 詰めて並べる配置（SelectionZenmenController の入口・LobbyWindow・NoticeController・BoshuAnnaiController・ResultController・TitleController・Dialogue・KikanSection）と、ロビー・リザルト・待機中に HUD を隠すか（HUDController）、戦闘の HUD をタッチの配置にするか（下の表）。雨の粒の数 0.6 倍（TenkiController。Tenki.tsubuRateOf の ChiisaiBai。#404 の本文「小さい画面では粒を減らす」。小さい画面は同じ数でも粒が詰まって見えるので、重い端末の倍率に重ねて掛ける）と、雨の粒を太く濃くするか（TenkiController。Tenki.tsubuMitameOf の ChiisaiOkisa・ChiisaiToumei。#401 の PM判断 2026-12-08。減らした粒の筋をスマホ幅で見せる）。カメラの画角の一押しの倍率 0.6（Gakaku。Config の Gakaku 節の Chiisai。#633。同じ動きが大きく感じる） |
-- | 今の入力の種類 | キーの表記を出す・隠す・替える所の全部（MenuHint、TitleController のはじめる、SkipController のスキップ、HUDController の秘計の枠のキーの札。Ui.label・Ui.glyph）と、ゲームパッドで画面のボタンを選ぶか（各画面の GuiService.SelectedObject） |
--
-- 4 つの問いの答えを組み合わせて決めるもの（新しい問いは足さない）
--
-- | 決めること | 関数（ここ） | Ui の入口 | 決め方 | 読む所 |
-- |---|---|---|---|---|
-- | 戦闘の HUD をタッチの配置にするか | hudTouchHaichiOf | Ui.touchLayout の active（操作ボタンを出しているかは botan） | タッチの操作ボタンを出している（タッチで操作している人の戦闘の画面）か、画面が小さい人の戦闘の画面（#222 の PM判断 2026-12-03。前は操作ボタンを出している間だけで、ゲームパッドをつないだスマホは PC の配置のまま体力の枠・秘計の枠・ミニマップが重なった）。端末の種類は見ない（狭い PC の窓も同じ） | HUD の情報の枠（体力・奥義・秘計・ミニマップ・戦況・撃破数）と、同じ配置に並ぶ台詞・知らせ・固定札・墨帯。操作ボタンを出すか（botan）は「タッチで操作しているか」のままで、HUD の秘計の枚を隠すか（操作ボタンの枚が代わりに出る）だけが botan を読む |
--
-- この 4 つとは別に、端末の種類と画面の大きさを合わせた配置の決まりが 2 つある（#119。SmallScreen.isSumaho・isTablet。
-- Ui.isSumaho・Ui.isTablet）。ミニマップの下の詳細の2段・固定札・名札・秘計の枚の大きさなど、戦闘の HUD の配置だけが読む。
-- 重さの間引きとキーの表記には使わない。
--
-- 端末の種類（タッチの端末か PC か）は、クライアントが種類だけをサーバーへ知らせ（Remotes.ReportCameraView の 5 つ目の値）、
-- サーバーが下忍の個体の上限に倍率を掛ける（GeninKotai.capOf。#204 の PM判断 2026-11-29、本人「タブレットとスマホで重いので、
-- 7掛けぐらいにできる？」）。個体はサーバーが出して全員に写るので、出撃メンバーに 1 人でもタッチの端末がいれば、その戦場の
-- 上限を下げる。クライアントの間引き（光・花びら）は各自の画面だけなので、自分の端末の種類で決める。ステージ ID では分けない

local Config = require("./Config")
local SmallScreen = require("./SmallScreen")
local TouchControls = require("./TouchControls")

local Tanmatsu = {}

export type Kind = "Touch" | "Pc"
-- 窓口の SetTanmatsu の扱い。Auto はクライアントの知らせのまま
export type Atsukai = "Touch" | "Pc" | "Auto"

-- クライアントから届いた値を種類にする。合わなければ nil
function Tanmatsu.parse(value: unknown): Kind?
	if value == "Touch" or value == "Pc" then
		return value :: Kind
	end
	return nil
end

-- 窓口の文字（touch・pc・auto。大文字と小文字は問わない）を扱いにする。合わなければ nil
function Tanmatsu.parseAtsukai(value: unknown): Atsukai?
	if type(value) ~= "string" then
		return nil
	end
	local text = string.lower(value)
	if text == "touch" then
		return "Touch"
	elseif text == "pc" then
		return "Pc"
	elseif text == "auto" then
		return "Auto"
	end
	return nil
end

-- クライアントの判断（重い端末か。omoiOf）を、知らせる種類にする
function Tanmatsu.kindOf(touch: boolean): Kind
	return if touch then "Touch" else "Pc"
end

-- 1 人の端末の種類。窓口の扱い（Touch・Pc）があればそれ、無ければ（nil・Auto）クライアントの知らせ、知らせも無ければ Pc
function Tanmatsu.kimeru(hokoku: Kind?, atsukai: Atsukai?): Kind
	if atsukai == "Touch" or atsukai == "Pc" then
		return atsukai
	end
	return hokoku or "Pc"
end

-- 種類の並びに、タッチの端末が 1 人でもいるか（誰もいなければ false）
function Tanmatsu.touchAri(kinds: { Kind }): boolean
	for _, kind in kinds do
		if kind == "Touch" then
			return true
		end
	end
	return false
end

-- 重い端末か（スマホ・タブレット）。重さのための間引き（下忍の数・兵站切断の光・花びら）はこれだけで決める（雨の粒 #404 だけは、小さい画面の倍率も重ねて掛ける。頭の表）。サーバーへ知らせる
-- 端末の種類（kindOf）と同じ判断で、タブレットの判断の根拠（TouchControls.tabletKonkyoOf。タッチの配置の端末と、キーボードを
-- つないだタブレット）があるか。PreferredInput・最後の入力の種類・画面の大きさは見ない（ゲームパッドやキーボードを使っても、
-- 窓の大きさを変えても替わらない）。Studio のテストプレイは、窓口の SetTouchControls on か SetDeviceGiji が無ければ PC
function Tanmatsu.omoiOf(mode: TouchControls.Mode, device: TouchControls.Device): boolean
	return TouchControls.tabletKonkyoOf(mode, device) ~= nil
end

-- タッチで操作しているか（戦闘の操作ボタンを出す判断と同じ。TouchControls.isActive）。画面のボタンを指で押す前提の大きさと
-- 置き場所はこれで決める。ゲームパッドやキーボードとマウスへ替えたら false。端末の種類と画面の大きさは見ない
function Tanmatsu.touchSosaOf(mode: TouchControls.Mode, device: TouchControls.Device): boolean
	return TouchControls.isActive(mode, device)
end

-- 画面が小さいか（詰めて並べる配置にするか。SmallScreen.isSmall）。安全な範囲の大きさ width x height だけで決め、入力の種類と
-- 端末の種類は見ない（ゲームパッドをつないだスマホも、狭い PC の窓も、同じ大きさなら同じ答え）
function Tanmatsu.chiisaiOf(width: number, height: number, params: Config.SmallScreenSection?): boolean
	return SmallScreen.isSmall(width, height, params)
end

-- 戦闘の HUD の情報の枠（体力・奥義・秘計・ミニマップ・戦況・撃破数）をタッチの配置（スマホ横画面の配置。TouchLayout.compute）に
-- するか（#222 の PM判断 2026-12-03）。タッチの操作ボタンを出している（botan。タッチで操作している人の戦闘の画面。
-- TouchControls.isShown）か、画面が小さい（chiisai。chiisaiOf）人の戦闘の画面（sento。戦況を出す条件と同じ BattleStatus.isVisible）。
-- 操作ボタンを出すかは変えない（タッチで操作しているかのまま）ので、ゲームパッドをつないだスマホは、操作ボタンの無いタッチの
-- 配置になる（ボタンの跡は空ける）。端末の種類は見ないので、幅 1000・高さ 480 に満たない PC の窓も同じ。戦闘の画面でない間
-- （ロビー・イベントシーン・決着・リザルト・待機中）は、前と同じくタッチの配置にしない（小さい画面はその間 HUD を隠す）。
-- フェーズを問わずに「タッチの配置で並べる人か」を知りたい所（足元の帯の置き場所。Ui.touchHaichi）は、botan にタッチで操作して
-- いるか、sento に true を渡す
function Tanmatsu.hudTouchHaichiOf(botan: boolean, chiisai: boolean, sento: boolean): boolean
	return botan or (chiisai and sento)
end

-- 今の入力の種類。キーの表記を出す・隠す・替える所はこれだけで決める。uwagaki は窓口の SetInputKind が書いた値
-- （InputMap.KIND_ATTRIBUTE。Keyboard・Gamepad・Touch 以外は無いものとする）、saigo は最後に使った入力の種類。
-- 端末の種類・タッチの操作ボタンを出しているか・画面の大きさは見ない
function Tanmatsu.nyuryokuOf(uwagaki: unknown, saigo: TouchControls.InputKind): TouchControls.InputKind
	if uwagaki == "Keyboard" or uwagaki == "Gamepad" or uwagaki == "Touch" then
		return uwagaki :: TouchControls.InputKind
	end
	return saigo
end

-- 入室してすぐ（まだ何も入力していない間）の、最後に使った入力の種類の代わり。ゲームパッドをつないでいれば（gamepad）Gamepad、
-- 入力の記録があれば（saigo。無ければ nil）その種類、どちらも無ければ、タッチがあってキーボードの無い端末は Touch、ほかは Keyboard
function Tanmatsu.shokiNyuryokuOf(
	gamepad: boolean,
	saigo: TouchControls.InputKind?,
	touchEnabled: boolean,
	keyboardEnabled: boolean
): TouchControls.InputKind
	if gamepad then
		return "Gamepad"
	elseif saigo then
		return saigo
	elseif touchEnabled and not keyboardEnabled then
		return "Touch"
	end
	return "Keyboard"
end

return Tanmatsu
