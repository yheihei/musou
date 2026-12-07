--!strict
-- 画面の文字の表の領域: 戦闘中の HUD・ミニマップ・知らせ・名札・決着（docs/i18n/hud.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。

local gyo: { { string } } = {
	-- 体力の枠・撃破数・再出撃の保護
	{ "Hud.HealthLabel", "体力", "HP" },
	{ "Hud.OugiLabel", "奥義", "Ougi" },
	{ "Hud.GekihasuTate", "撃\n破", "K\nO" },
	{ "Hud.Hogo.Time", "再出撃保護中 {seconds}秒", "Respawn Protection {seconds}s" },
	{ "Hud.Hogo.TimeTan", "保護中 {seconds}秒", "Protected {seconds}s" },
	{
		"Hud.Hogo.Kaijo",
		"攻撃・奥義・秘計を使うと解除",
		"Ends when you attack, use Ougi, or use a stratagem",
	},
	{ "Hud.Gekiha.Fushime", "{value}撃破", "{value} KOs" },
	-- 画面上部の戦況
	{ "BattleStatus.HeiryokuNone", "兵力 -", "Respawns -" },
	{ "BattleStatus.Heiryoku", "兵力 {heiryoku}", "Respawns {heiryoku}" },
	{ "BattleStatus.SaishutsugekiNone", "再出撃 残り -", "Respawns Left -" },
	{ "BattleStatus.Saishutsugeki", "再出撃 残り {heiryoku}", "Respawns Left {heiryoku}" },
	-- ミニマップ
	{ "Minimap.North", "北", "N" },
	-- タッチの操作ボタン
	{ "TouchControls.Attack", "攻撃", "Attack" },
	{ "TouchControls.ChargeKogeki", "チャージ", "Charge" },
	{ "TouchControls.Guard", "ガード", "Guard" },
	{ "TouchControls.Ougi", "奥義", "Ougi" },
	-- 言語で変わるボタン表記（InputMap.hyokiOf。キーの名前の "Q"・"R1" は言語で変わらないので行にしない）
	{ "Input.Label.Hikei1.Gamepad", "十字キー左", "D-Pad Left" },
	{ "Input.Label.Hikei2.Gamepad", "十字キー上", "D-Pad Up" },
	{ "Input.Label.Hikei3.Gamepad", "十字キー右", "D-Pad Right" },
	{ "Input.Label.Kettei.Keyboard", "クリック", "Click" },
	-- イベントシーンのスキップ（people は「押した人数/全員」）
	{ "Skip.Done", "スキップ済み {people}", "Skipped {people}" },
	{ "Skip.Touch", "スキップ {people}", "Skip {people}" },
	{ "Skip.WithKey", "スキップ {people}　{key}", "Skip {people}  {key}" },
	-- 決着の帯（サーバーが符号で送る。Ketchaku.planOf）
	{ "Ketchaku.Title.Victory", "{clan}軍勝利", "{clan} Victory" },
	{ "Ketchaku.Title.Senshi", "{name}戦死！", "{name} Has Fallen!" },
	{ "Ketchaku.Title.Haiso", "{name}敗走！", "{name} Routed!" },
	{ "Ketchaku.Title.SoloFallback", "力尽きた！", "You Went Down!" },
	{ "Ketchaku.Title.ShuryoFallback", "首領敗走！", "Commander Routed!" },
	{ "Ketchaku.Title.HonjinKanraku", "本陣陥落！", "Main Camp Has Fallen!" },
	{ "Ketchaku.Title.HeiryokuZero", "兵力尽きる！", "Out of Respawns!" },
	{ "Ketchaku.Title.TimeUp", "時間切れ！", "Time's Up!" },
	{ "Ketchaku.Sub.Defeat", "{clan}軍勝利", "{clan} Victory" },
	{ "Ketchaku.Title.Taoreta", "{name}が倒れた！", "{name} Went Down!" },
	{ "Ketchaku.Title.NakamaFallback", "仲間が倒れた！", "An Ally Went Down!" },
	{ "Ketchaku.Title.Defeat", "敗北", "Defeat" },
}

return gyo
