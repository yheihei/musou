--!strict
-- 画面の文字の表の領域: 台詞（docs/i18n/serifu-iga1.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。
--
-- - キーは `Serifu.` + 台詞 ID（Serifu.keyOf）。台詞 ID は Serifu.luau の表の ID（`Iga1B25`）か、イベントシーンの台本の行の
--   「シーン ID.台本の ID」（`Iga1Start.S01`。KaishiKaiwa.serifuIdOf と同じ形）
-- - 日本語の文の元は Serifu.luau と EventScenes.luau（時間の計算・台本の照合はそちらを読む）。ここの日本語は写しで、
--   1 文字でも違えば MojiHyoSerifu.spec が落ちる。英訳を直す時は、この表の 3 つ目と docs/i18n/serifu-iga1.md の同じ行を直す
-- - 行の無い台詞（伊賀2・伊賀3 など、英訳がまだ無い行）は、どの言語でも元の日本語のまま出る（Serifu.hyojiOf）
-- - 伊賀1 の 48 行（#393）。口調は、アウンは荒く、カルマは静かで丁寧、アトザは首領の重さ、ハヤテは伊賀の首領の落ち着き

local gyo: { { string } } = {
	-- 開始の会話（EventScenes.luau の Iga1Start。通常の出撃は戦闘中の台詞の枠で流す）
	{
		"Serifu.Iga1Start.S01",
		"アウン様、アトザ様のお許しはまだです。絵巻の件も噂にすぎません",
		"Lord Aum, Lord Atoza has not given leave. The scroll is but a rumor.",
	},
	{
		"Serifu.Iga1Start.S02",
		"兄者に言えば止められる。滅びの術の絵巻だぞ、伊賀が奪ったに決まってる！",
		"Brother would only stop us. It's the scroll of ruin! Iga stole it for sure!",
	},
	{
		"Serifu.Iga1Start.S04",
		"全軍、峠を下りろ！ 伊賀の拠点を落とし絵巻を探せ！",
		"All forces, down the pass! Take Iga's bases and find the scroll!",
	},
	{
		"Serifu.Iga1Start.S05",
		"風魔が攻めてきている...？ バカな...！ 何の利がある",
		"Fuma is attacking...? Absurd...! To what end?",
	},
	{
		"Serifu.Iga1Start.S06",
		"聞け、伊賀の者ども！ 風魔の絵巻を返しやがれ！",
		"Hear me, Iga rabble! Hand back the Fuma scroll!",
	},
	{
		"Serifu.Iga1Start.S11",
		"なにを血迷ったことを...言いがかりだ！ そんなものは知らん！",
		"Madness...! A false charge! We know of no such thing!",
	},

	-- 戦闘中の台詞（Serifu.luau の Iga1B25〜Iga1B42。きっかけは SenkyoSerifu.luau の Iga1）
	{
		"Serifu.Iga1B25",
		"来やがったな、伊賀の忍！ 絵巻はどこだ！",
		"So you showed up, Iga ninja! Where's the scroll?!",
	},
	{
		"Serifu.Iga1B26",
		"…盗人の目ではない...か。だが、アウン様の命は解かれていない",
		"...Not a thief's eyes... I see. Yet Lord Aum's order still stands.",
	},
	{ "Serifu.Iga1B27", "赤い瞳を見るな！ 瞳術だ！", "Don't meet those red eyes! It's eye jutsu!" },
	{
		"Serifu.Iga1B28",
		"アウンを退けたか。あの深手なら、もう戻れまい",
		"Aum is driven off. That wound will keep him out.",
	},
	{
		"Serifu.Iga1B31",
		"噂ひとつで兵を動かしおって…。無事でいろよ、アウン",
		"Moving troops over a single rumor... Stay safe, Aum.",
	},
	{
		"Serifu.Iga1B32",
		"引け、アウン！ 絵巻より、お前と兵の命だ！",
		"Fall back, Aum! Your lives outweigh the scroll!",
	},
	{
		"Serifu.Iga1B33",
		"アウンは深手か…。生きているなら、それでいい",
		"Aum is badly wounded... If he lives, that is enough.",
	},
	{
		"Serifu.Iga1B34",
		"伊賀の忍よ、弟の傷の分は返してもらうぞ",
		"Ninja of Iga, you will pay for my brother's wounds.",
	},
	{
		"Serifu.Iga1B35",
		"風魔の首領アトザが今さら…。この戦、アトザの命ではなかったのか",
		"Commander Atoza, now...? So this was not his order?",
	},
	{
		"Serifu.Iga1B41",
		"門前まで来られたか！ ここを抜かれたら里だぞ！",
		"They're at the Front Gate! Beyond it lies our village!",
	},
	{
		"Serifu.Iga1B42",
		"見えたぞ、伊賀の門だ！ まとめて叩き割ってやる！",
		"There it is, Iga's gate! I'll smash it all to pieces!",
	},

	-- 目標の指示（Serifu.luau の MokuhyoAun・MokuhyoAtoza。表と出し方は Mokuhyo.luau）
	{ "Serifu.MokuhyoAun", "アウンを撃破せよ！", "Defeat Aum!" },
	{ "Serifu.MokuhyoAtoza", "アトザを撃破せよ！", "Defeat Atoza!" },

	-- 一時退避と最終離脱（候補の表は TaihiSerifu.luau。伊賀1 の上忍の組: アウン・カルマ・伊賀の上忍・風魔の上忍）
	{ "Serifu.TaihiAun1", "ちっ、一度引くぞ！", "Tch, pulling back for now!" },
	{ "Serifu.TaihiAun2", "兄者、まだ終わっちゃいねえ！", "Brother, this ain't over yet!" },
	{ "Serifu.TaihiAun3", "立て直して戻ってくる！", "I'll regroup and be right back!" },
	{ "Serifu.Iga1B12", "兄者、すまねえ…！", "Forgive me, brother...!" },
	{ "Serifu.TaihiKarma1", "今は退こう。目は逸らすな", "I will withdraw for now. Do not look away." },
	{ "Serifu.TaihiKarma2", "少し距離を置こうか", "Let us put some distance between us." },
	{
		"Serifu.TaihiKarma3",
		"次に目が合えば、逃がさない",
		"When our eyes next meet, you will not escape.",
	},
	{
		"Serifu.Iga1B13",
		"この目から逃れるとは…。アウン様、どうかご無事で",
		"To slip free of these eyes... Lord Aum, please stay safe.",
	},
	{ "Serifu.TaihiIga1", "不覚を取った。一度下がる", "I was careless. Falling back for now." },
	{ "Serifu.TaihiIga2", "ここは退く。持ちこたえてくれ", "I must withdraw. Hold the line for me." },
	{ "Serifu.TaihiIga3", "隊を立て直して戻る", "I will regroup my unit and return." },
	{ "Serifu.SaigoIga1", "兵が尽きた…。後は頼む", "My troops are spent... The rest is yours." },
	{
		"Serifu.SaigoIga2",
		"もう隊を保てぬ…。戦場を離れる",
		"I can hold my unit no longer... I am leaving the field.",
	},
	{ "Serifu.TaihiFuma1", "くそっ、一度引く！", "Damn, pulling back for now!" },
	{
		"Serifu.TaihiFuma2",
		"ここは退く。風魔はまだ折れん",
		"Withdrawing for now. Fuma is not broken yet.",
	},
	{ "Serifu.TaihiFuma3", "隊をまとめて出直す", "I'll gather my unit and come again." },
	{
		"Serifu.SaigoFuma1",
		"兵が尽きたか…。ここまでだ",
		"My troops are spent... This is as far as I go.",
	},
	{
		"Serifu.SaigoFuma2",
		"これ以上は戦えん…。戦場を離れる",
		"I can fight no more... I am leaving the field.",
	},

	-- 勝利の会話（EventScenes.luau の Iga1Victory。決着の演出の中で、戦闘の画面のまま会話の枠で流す）
	{
		"Serifu.Iga1Victory.E01",
		"ここまでか…。全軍、峠の向こうまで引け！",
		"So this is it... All forces, fall back beyond the pass!",
	},
	{
		"Serifu.Iga1Victory.E02",
		"みな、追うな。これ以上の戦は無用！",
		"No one give chase. Further battle is needless!",
	},
	{
		"Serifu.Iga1Victory.E09",
		"...風魔の首領、伊賀は絵巻を奪っていない",
		"...Commander of Fuma, Iga did not take the scroll.",
	},
	{
		"Serifu.Iga1Victory.E03",
		"だろうな。弟の不始末の借りは、いずれ返す",
		"As I thought. My brother's folly is a debt I will repay.",
	},
	{
		"Serifu.Iga1Victory.E08",
		"奪った者は別にいる。ナルカミ、飛べ",
		"The thief is someone else. Narukami, fly.",
	},

	-- 敗北の会話（EventScenes.luau の Iga1Defeat。L02 はアウンが戦場にいる時、L03 はアウンの最終離脱の後）
	{ "Serifu.Iga1Defeat.L01", "無念…。皆、里まで退け…", "Bitter... All of you, back to the village..." },
	{
		"Serifu.Iga1Defeat.L02",
		"絵巻がねえ…？ そんなはずがあるか！",
		"The scroll ain't here...? That can't be!",
	},
	{
		"Serifu.Iga1Defeat.L03",
		"伊賀は無実だ。勝っても絵巻は戻らん。…帰るぞ",
		"Iga is innocent. Winning returns no scroll. ...We leave.",
	},

	-- 決着の締め（表は Ketchaku.luau。ソロで倒れた・兵力 0・時間切れで、アトザが着いている時）
	{
		"Serifu.KetchakuAtozaShori",
		"ここまでだな、伊賀の忍。風魔の勝ちだ！",
		"It ends here, Iga ninja. Fuma wins!",
	},
	{
		"Serifu.KetchakuAtozaJikan",
		"時は尽きた。この戦、風魔の勝ちだ！",
		"Time is up. This battle is Fuma's!",
	},

	-- 討ち取り（敵の上忍の最終撃破で、撃破したプレイヤーのキャラクターが言う。UchitoriService）
	{ "Serifu.Uchitori", "敵将、討ち取った！！", "Enemy Jonin defeated!!" },
}

return gyo
