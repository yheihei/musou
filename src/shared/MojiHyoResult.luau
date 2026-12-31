--!strict
-- 画面の文字の表の領域: リザルト（docs/i18n/result.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。

local gyo: { { string } } = {
	{ "Result.Headline.Victory", "勝利", "Victory" },
	{ "Result.Headline.Defeat", "敗北", "Defeat" },
	{ "Result.Elapsed", "経過時間　{time}", "Time  {time}" },
	{ "Result.Reason.TekigunShuryoGekiha", "敵軍の首領を討ち取った", "Defeated the enemy commander" },
	{ "Result.Reason.TekigunHonjinSeiatsu", "敵軍の本陣を制圧した", "Captured the enemy main camp" },
	{ "Result.Reason.Dasshutsu", "城を脱出した", "Escaped the castle" },
	{ "Result.Reason.Koga2", "船に乗り、甲賀へ退いた", "Fell back to Koga by boat" },
	{ "Result.Reason.Koga3", "令を退け、伊賀の城を落とした", "Took the Iga castle from Rei" },
	{ "Result.Reason.MikatagunHonjinKanraku", "味方軍の本陣が陥落した", "Our main camp has fallen" },
	{ "Result.Reason.MikatagunShuryoGekiha", "味方軍の首領が敗走した", "Our commander was routed" },
	{ "Result.Reason.SoloShibo", "力尽きた", "You went down" },
	{ "Result.Reason.GoeiShibo", "守るべき仲間が倒れた", "The ally you were guarding went down" },
	{ "Result.Reason.HeiryokuZero", "兵力が尽きた", "Out of respawns" },
	{ "Result.Reason.TimeUp", "時間切れ", "Time's up" },
	-- 結果の画面で、撃破数の下に並べる数の名前（#636）
	{ "Result.Komoku.Sho", "敵将", "Enemy Jonin" },
	{ "Result.Komoku.Toki", "時間", "Time" },
	{ "Result.Komoku.Kizu", "傷", "Damage Taken" },
	{ "Result.Section.Gekihasu", "撃破数", "KOs" },
	{ "Result.Section.Makimono", "得た巻物", "Scrolls Earned" },
	{ "Result.Section.Jukurendo", "忍計の熟練度", "Stratagem Mastery" },
	{ "Result.Section.Unsaved", "{title}（未保存）", "{title} (Unsaved)" },
	{ "Result.Section.NewlyLearned", "新しく覚えた忍計", "Newly Learned Stratagems" },
	{ "Result.Section.NewlyUnlocked", "新しく開放したステージ", "Newly Unlocked Stages" },
	{ "Result.Section.UnlockedMikakunin", "開放したステージ（未確認）", "Unlocked Stages (Unconfirmed)" },
	{
		"Result.Section.UnlockedMikakuninUnsaved",
		"開放したステージ（未保存）",
		"Unlocked Stages (Unsaved)",
	},
	{ "Result.Retry", "もう一度挑む", "Try Again" },
	{ "Result.ReturnToLobby", "ロビーへ戻る", "Back to Lobby" },
	{
		"Result.WaitingFor",
		"リーダーの {leader} が次の行動を選んでいます",
		"Leader {leader} is choosing what to do next",
	},
	{
		"Result.WaitingForNoName",
		"リーダーが次の行動を選んでいます",
		"The leader is choosing what to do next",
	},
	{ "Result.StageName", "第{order}ステージ　{stage}", "Stage {order}: {stage}" },
	{ "Result.Makimono", "{character}の巻物　+{count} 本", "{character}'s Scrolls  +{count}" },
	{
		"Result.Jukurendo",
		"{keito}の熟練度　+{gain}（{countName} {count}）",
		"{keito} Mastery  +{gain} ({countName} {count})",
	},
	-- 数えたものの無い系統（表に無い系統の ID）
	{ "Result.JukurendoKazuNashi", "{keito}の熟練度　+{gain}", "{keito} Mastery  +{gain}" },
}

return gyo
