--!strict
-- 画面の文字の表の領域: 台詞（docs/i18n/serifu-iga1.md・serifu-iga2.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。
--
-- - キーは `Serifu.` + 台詞 ID（Serifu.keyOf）。台詞 ID は Serifu.luau の表の ID（`Iga1B25`）か、イベントシーンの台本の行の
--   「シーン ID.台本の ID」（`Iga1Start.S01`。KaishiKaiwa.serifuIdOf と同じ形）
-- - 日本語の文の元は Serifu.luau と EventScenes.luau（時間の計算・台本の照合はそちらを読む）。ここの日本語は写しで、
--   1 文字でも違えば MojiHyoSerifu.spec が落ちる。英訳を直す時は、この表の 3 つ目と、対訳表（docs/i18n/serifu-iga1.md・
--   serifu-iga2.md）の同じ行を直す
-- - 行の無い台詞（伊賀3・伊賀4 など、英訳がまだ無い行）は、どの言語でも元の日本語のまま出る（Serifu.hyojiOf）
-- - 伊賀1 の 48 行（#393）。口調は、アウンは荒く、カルマは静かで丁寧、アトザは首領の重さ、ハヤテは伊賀の首領の落ち着き
-- - 伊賀2 の 35 行（#419。docs/i18n/serifu-iga2.md）。伊賀1 と同じ行（名の無い風魔の上忍の退避・討ち取り）は足していない。
--   段の目標の文（DankaiIga2Shin*）は画面の文字の側（#418）で、ここには無い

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

	-- ===== 伊賀2「伊賀の城 炎上」（Iga2Shin。#419。対訳表は docs/i18n/serifu-iga2.md）=====
	-- 口調は、ハヤテは伊賀1 と同じ落ち着いた命令と断定、狐白は短く冷たい言い切り、令は落ち着いた母の言い方（お父様は Father）、
	-- 結は明るい話し言葉、紫苑は怯えた丁寧な言い方（短縮形なし）、餡音は軽口、アトザは伊賀1 と同じ短い言い切り
	-- 開始（SenkyoSerifu.luau の Iga2Shin のきっかけ Kaishi。戦闘中の台詞の枠で流す）
	{
		"Serifu.Iga2ShinKaishi2",
		"風魔だけでなく甲賀の忍びまで…！ どういうつもりだ、咲耶！ 狐白！",
		"Fuma, and now Koga ninja too...! What is this, Sakuya! Kohaku!",
	},
	{ "Serifu.Iga2ShinKaishi3", "滅びの術の巻物...出しなさい...", "The scroll of ruin... Hand it over..." },
	{
		"Serifu.Iga2ShinKaishi7",
		"令さまたちが城のあちこちで囲まれている！ 救い出せ！",
		"Lady Rei's group is surrounded across the castle! Save them!",
	},

	-- 苦戦と救出（付いてくる 4 人。苦戦は助ける前に体力が半分を切った時、救出は段が済んだ時・砦を制圧した時）
	{ "Serifu.Iga2ShinKusenRei", "くっ…この数、一人では…！", "Ngh... Too many for me alone...!" },
	{
		"Serifu.Iga2ShinShurai2",
		"結が巻物を持って五の砦へ逃げたの。お願い、あの子を！",
		"Yui fled to Fort 5 with the scroll. Please, save her!",
	},
	{
		"Serifu.Iga2ShinKusenYui",
		"巻物は渡さない…！ でも、もうもたない…！",
		"You won't get the scroll...! But I can't last...!",
	},
	{
		"Serifu.Iga2ShinGobanGekiha",
		"餡音ちゃんと紫苑は、城の一番奥で囲まれてる！",
		"Anne and Shion are trapped deep in the castle!",
	},
	{
		"Serifu.Iga2ShinKusenShion",
		"ひっ…まだ来る…！ だれか…！",
		"Eek... They keep coming...! Someone...!",
	},
	{
		"Serifu.Iga2ShinKyushutsuShion",
		"来てくれたんですね…！ 恩に着ます…！",
		"You came for me...! I am in your debt...!",
	},
	{
		"Serifu.Iga2ShinKusenAnne",
		"ちょっと…さすがに多すぎない…！？",
		"Hey... Isn't this way too many...?!",
	},
	{ "Serifu.Iga2ShinKyushutsuAnne", "遅いよ〜！ …でも、ありがと！", "You're late~! ...But thanks!" },
	{
		"Serifu.Iga2ShinKyushutsu",
		"これで四人そろったね。みんな！ 行くわよ！",
		"That's all four of us. Everyone! Let's go!",
	},

	-- 段の進み（段が済んだ時に、ハヤテ・令・結・アトザが言う）
	{
		"Serifu.Iga2ShinShurai4",
		"追手が来るぞ！ 四の砦を落として、二の門を開けろ！",
		"Pursuers coming! Take Fort 4 and open Gate 2!",
	},
	{ "Serifu.Iga2ShinGoban2", "お父様！ なんで…！？", "Father! Why...?!" },
	{
		"Serifu.Iga2ShinGoban4",
		"目が虚ろ…。誰かに操られているのね",
		"His eyes are hollow... Someone is controlling him.",
	},
	{
		"Serifu.Iga2ShinNanaban1",
		"岩爺に咲耶、狐白…三人同時か！ しつこい連中だ！",
		"Ganzi, Sakuya, Kohaku... All three at once! They never quit!",
	},
	{
		"Serifu.Iga2ShinNanaban2",
		"…咲耶も、様子がおかしい。咲耶も操られてるわ！",
		"...Sakuya seems off too. She's being controlled!",
	},
	{
		"Serifu.Iga2ShinWana2",
		"お父様の幻術よ。三人とも倒さないと解けない！",
		"Father's illusion jutsu! Defeat all three to break it!",
	},
	{
		"Serifu.Iga2ShinAtoza1",
		"伊賀の忍、無事か！ 門は開けた、風魔も加勢する！",
		"Iga ninja, are you safe?! The gate is open. Fuma joins you!",
	},
	{
		"Serifu.Iga2ShinAtoza3",
		"アウンの不義理に、この始末だ。借りはここで返す！",
		"Aum's affront, now this. I repay the debt here!",
	},

	-- 遭遇と追手（最初の狐白に近づいた時、無限の追手の出撃＝Dankai.luau の oiteMugen、追手の将に近づいた時）
	{ "Serifu.Iga2ShinKohakuSoguu", "邪魔。どいて。", "In my way. Move." },
	{
		"Serifu.Iga2ShinOiteMugen",
		"逃げても無駄。兵はまだまだある。",
		"No use running. Plenty more troops.",
	},
	{ "Serifu.Iga2ShinOiteSoguu", "追手にかまうな。逃げるぞ！", "Ignore the pursuers. We run!" },

	-- 一時退避と最終離脱（TaihiSerifu.luau の人物の組 Ganzi・Sakuya・Kohaku。岩爺の護衛と追手は、上の名の無い風魔の上忍の
	-- TaihiFuma1〜3・SaigoFuma1〜2 を使う）。岩爺と咲耶は日本語が 4 行とも同じ文なので、英語も同じ文
	{ "Serifu.TaihiGanzi1", "一時撤退する...", "Retreating for now..." },
	{ "Serifu.SaigoGanzi1", "一時撤退する...", "Retreating for now..." },
	{ "Serifu.TaihiSakuya1", "一時撤退する...", "Retreating for now..." },
	{ "Serifu.SaigoSakuya1", "一時撤退する...", "Retreating for now..." },
	{ "Serifu.TaihiKohaku1", "…それは変わり身。残念。", "...That was a substitute. Too bad." },
	{ "Serifu.TaihiKohaku2", "…退く。次は本物が行く。", "...I withdraw. The real one comes next." },
	{
		"Serifu.SaigoKohaku1",
		"…変わり身も尽きた。ここは引く。",
		"...Out of substitutes. I pull back here.",
	},
	{ "Serifu.SaigoKohaku2", "…巻物は、必ずもらう。", "...I will have that scroll." },

	-- 脱出の締め（Ketchaku.luau の stageShime の Dasshutsu。令の 1 本の後にアトザの 3 行。勝ちの時だけ。負けの台詞は無い）
	{ "Serifu.Iga2ShinDasshutsu", "全員いるね、よかった…。", "Everyone is here. Thank goodness..." },
	{
		"Serifu.Iga2ShinDasshutsuAtoza1",
		"風魔には全軍撤退命令がでている。しかし狐白が暴走している。",
		"Fuma was told to retreat. Yet Kohaku runs wild.",
	},
	{
		"Serifu.Iga2ShinDasshutsuAtoza2",
		"あれは狐白じゃない。甲賀の岩爺も様子がおかしい。",
		"That is not Kohaku. Koga's Ganzi is odd too.",
	},
	{
		"Serifu.Iga2ShinDasshutsuAtoza3",
		"確かめるぞ。次は甲賀の城だ！",
		"We will find out. Next, Koga Castle!",
	},
}

return gyo
