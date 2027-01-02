--!strict
-- 画面の文字の表の領域: 台詞（docs/i18n/serifu-iga1.md〜serifu-iga4.md）。
-- 1 行は「{ キー, 日本語, 英語 }」。まとめるのは MojiHyo、引くのは Moji（書き方の決まりは MojiHyo の頭）。
--
-- - キーは `Serifu.` + 台詞 ID（Serifu.keyOf）。台詞 ID は Serifu.luau の表の ID（`Iga1B25`）か、イベントシーンの台本の行の
--   「シーン ID.台本の ID」（`Iga1Start.S01`。KaishiKaiwa.serifuIdOf と同じ形）
-- - 日本語の文の元は Serifu.luau と EventScenes.luau（時間の計算・台本の照合はそちらを読む）。ここの日本語は写しなので、
--   元を直したらここも直す。英訳を直す時は、この表の 3 つ目と、対訳表（docs/i18n/serifu-iga1.md〜serifu-iga4.md）の同じ行を直す
-- - 行の無い台詞（試験用ステージの行など）は、どの言語でも元の日本語のまま出る（Serifu.hyojiOf）
-- - 伊賀1 の 48 行（#393）。口調は、アウンは荒く、カルマは静かで丁寧、アトザは首領の重さ、ハヤテは伊賀の首領の落ち着き
-- - 伊賀2 の 35 行（#419。docs/i18n/serifu-iga2.md）。伊賀1 と同じ行（名の無い風魔の上忍の退避・討ち取り）は足していない。
--   段の目標の文（DankaiIga2Shin*）は画面の文字の側（#418）で、ここには無い
-- - 伊賀3 の 67 行（#421。docs/i18n/serifu-iga3.md）。ほかのステージと同じ行（退避・お礼・討ち取りの 37 行）は足していない。
--   段の目標の文（DankaiIga3*）は画面の文字の側（#420）で、ここには無い
-- - 伊賀4 の 30 行（#416。docs/i18n/serifu-iga4.md）。開始・1〜8 段・何度も出る 3 行。伊賀1・2 と同じ行（退避・討ち取り）は
--   足していない。9 段からの行と狐白が倒せるようになった時の一言は #415 で文が決まってから足す
-- - 伊賀4 の窮地の 12 行（#462。不覚の台詞 6・お礼 6）。お礼の 5 行は伊賀3 の窮地でも出る
-- - 伊賀4 の一時退避と最終離脱の 35 行（#484。味方の将 8 人のステージの組と久遠の組。伊賀3 の組の行も伊賀4 で出るので入れた）
-- - 伊賀4 の呪いの釘に掛かった風魔の将の一言の 3 行（#511。Wana.NOROI_HITOKOTO）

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
	-- 伊賀4 の開始（SenkyoSerifu.luau の Iga4 のきっかけ Kaishi。対面のアトザ・孫市と、孫市の「撃て！」の 3 行。#416）
	{
		"Serifu.Iga4Kaishi1",
		"孫市殿、狐白という者を止めに来た。雑賀の絵巻が狙われている",
		"Lord Magoichi, we came to stop one called Kohaku. The Saika scroll is the target.",
	},
	{
		"Serifu.Iga4Kaishi2",
		"今度は伊賀とツルんで雑賀にカチコミかよ。ナメんじゃねえぞ。",
		"Now you're teaming up with Iga to raid Saika? Don't mess with me.",
	},
	{
		"Serifu.Iga4Kaishi3",
		"撃てオラァ！ 風魔なんざ一人も山に上げんじゃねえ！",
		"Open fire! Don't let a single Fuma punk up this mountain!",
	},

	-- 伊賀4 の段の行（Dankai.luau の Iga4 の段の効果 Serifu と、段の始めの久遠・弁天の一言。1〜8 段）
	{
		"Serifu.Iga4Issei1",
		"狐白の言ったとおりじゃねえか。風魔のヤロー、絵巻パクりに来やがった",
		"Just like Kohaku said. Those Fuma punks came to swipe the scroll.",
	},
	{
		"Serifu.Iga4Issei2",
		"種子島の弾幕がすごいわ。城に近づくのは無理ね。",
		"That matchlock barrage is fierce. No way we can get near the castle.",
	},
	{
		"Serifu.Iga4Issei3",
		"火縄は雨で無効化する。雨を呼ぶまで祭壇をまもってくれい。",
		"Rain will silence their matchlocks. Guard the altar until I call it down.",
	},
	-- 策の段の始めの見返りの一言（#477）
	{
		"Serifu.Iga4MonomiMikaeri",
		"物見があると祭壇で何やってるかバレバレだね。よーし、物見をこわしちゃえ！",
		"With those lookouts up, they can see everything we do at the altar. Okay, let's smash them!",
	},
	{
		"Serifu.Iga4YodoMikaeri",
		"尾根口を取れば、尾根の鉄砲は風魔が引き受ける。祭壇へは行かせん",
		"Take the Ridge Mouth and Fuma will hold the ridge guns. They won't reach the altar.",
	},
	{
		"Serifu.Iga4KayakuMikaeri",
		"火薬蔵を落とせば、鉄砲の込め直しが遅くなるはずだよ！",
		"Take the powder stores and their reloading should slow down!",
	},
	{
		"Serifu.Iga4MonomiSeiko",
		"物見、ぜんぶこわしたよ！ これで祭壇で何してるか、もうバレないね！",
		"All the lookouts are smashed! Now they can't see what we're up to at the altar!",
	},
	{
		"Serifu.Iga4MonomiShippai",
		"物見が残ったか…。これでは雨乞いがバレバレじゃ。祭壇へ兵が来るぞ",
		"A lookout still stands... They'll see the ritual plain as day. Men will come for the altar.",
	},
	{
		"Serifu.Iga4FuseKuru",
		"物見から知らせだ。祭壇で雨乞いだぁ？ 上等じゃねえか、鉄砲回せ！",
		"Word from the lookouts. A rain dance at the altar? Bring it on. Send the guns!",
	},
	{
		"Serifu.Iga4Kuon",
		"ふふん、やはり風魔が先陣か。狐白殿の読みどおりなのじゃ！",
		"Heh heh, so Fuma leads the charge! Just as Kohaku foretold, it is!",
	},
	{
		"Serifu.Iga4YodoSeiko",
		"尾根口は取った。尾根の鉄砲は風魔が引き受ける！",
		"The Ridge Mouth is ours. Fuma will take on the ridge guns!",
	},
	{
		"Serifu.Iga4YodoShippai",
		"尾根を取れなかった…。尾根の鉄砲が祭壇へ向くぞ",
		"We failed to take the ridge... Its guns will turn on the altar.",
	},
	{
		"Serifu.Iga4KayakuSeiko",
		"火薬蔵、落としたよ！ これで鉄砲の込め直し、遅くなるはず！",
		"Powder stores down! Their reloading should slow now!",
	},
	{
		"Serifu.Iga4KayakuShippai",
		"火薬が残ったか…。灯を守る時が長うなるぞ",
		"Their powder remains... We must guard the lamps longer.",
	},
	{
		"Serifu.Iga4Tomoshibi",
		"四方に灯を点す。灯が点りきるまで、守ってくれ",
		"I will light the four lamps. Guard them until they are lit.",
	},
	{
		"Serifu.Iga4Inori",
		"灯が点れば、もう隠せん。雑賀の鉄砲がわしを狙ってくるぞ。しばらくの間、守り抜いてくれい！",
		"With the lamps lit, we can't hide it now. Saika's guns will come for me. Keep me safe for a while!",
	},
	{
		"Serifu.Iga4IchiyaInori",
		"おーい、じいちゃん！ 悪いね、雨はちょっと勘弁な。イチヤさんの鉄砲隊、狙ってこー！",
		"Hey there, gramps! Sorry, no rain today, okay? Ichiya's gunners, take aim!",
	},
	{ "Serifu.Iga4Inori2", "天よ、雨を…！", "Heaven, send rain...!" },
	{
		"Serifu.Iga4AmagoiSeiko",
		"来たぞ、雨じゃ！ 火縄はもう使えん！",
		"Here it comes, rain! Their matchcords are useless now!",
	},
	{
		"Serifu.Iga4AmagoiShippai1",
		"雨乞いなんざ止めてやったぜ。雑賀の鉄砲、三段撃ちだオラァ！",
		"Your little rain dance is busted. Saika guns, three-rank volley! Let 'em have it!",
	},
	{
		"Serifu.Iga4AmagoiShippai2",
		"雨は来ない…。このまま押し通るしかない！",
		"No rain is coming... We must push through as we are!",
	},
	{
		"Serifu.Iga4Uchu1",
		"柵なんざくれてやる。山まで退け！ 尾根と麓でシメてやる",
		"Forget the fences. Fall back to the mountain! We'll crush 'em at the ridge and foothill.",
	},
	{
		"Serifu.Iga4Uchu2",
		"柵を抜けたわ！ 尾根の砦と東の麓を落とせば、本山へ登れる",
		"We are through the fences! Take the Ridge Fort and East Foothill, and we can climb the main peak.",
	},
	{
		"Serifu.Iga4Yamazeme",
		"木戸が開いたよ！ 鉄砲櫓まで、一気に登っちゃお！",
		"The gate's open! Let's race up to the gun tower!",
	},
	{
		"Serifu.Iga4BentenKohaku",
		"狐白殿の陣は、なんで動かないのかねぇ",
		"Now why won't Kohaku's camp move, I wonder?",
	},
	{
		"Serifu.Iga4Benten",
		"祝詞が止んだわ！ 雑賀の鉄砲が鈍るはずよ",
		"The chanting has stopped! The Saika guns should slow.",
	},
	-- 伊賀4 の雑賀の将 5 人に初めて近づいた時の一言（#502）
	{
		"Serifu.Iga4KuonSoguu",
		"ふふん、来おったな小童！ わしの猫の目には、おぬしの負けが見えておるのじゃ！",
		"Heh heh, here comes the whelp! My cat's eyes already see your defeat, they do!",
	},
	{
		"Serifu.Iga4BentenSoguu",
		"おや、伊賀のお客さんかい？ この柵を越えたきゃ、あたしの三味線を一曲聴いておいき",
		"Well now, guests from Iga, are we? If you want past this fence, stay and hear a song on my shamisen first.",
	},
	{
		"Serifu.Iga4SeoriSoguu",
		"ひっ…リアルの伊賀忍者…。こ、こっち来ないで…。来たら、釘、打つから…ふひっ",
		"Eek... real Iga ninja... D-don't come over here... If you do, I'm driving in the nail... heh-heh.",
	},
	{
		"Serifu.Iga4IchiyaSoguu",
		"よっ、伊賀のみんな！ 伝令のイチヤさんだよ。筆一本で相手するけど、恨みっこなしな！",
		"Hey there, Iga folks! Ichiya the messenger here. Just one brush from me, but no hard feelings, yeah?",
	},
	{
		"Serifu.Iga4NagisaSoguu",
		"…ふっ、我が影に気づいたか。闇より出でし影分身、その目に焼き付けるがいい…！",
		"...Heh. So you've noticed my shadow. Behold the doubles born of darkness, and burn them into your eyes...!",
	},

	-- 伊賀4 の何度も出る行（狐白に近づいた時・呪いの釘にかかった時・雨で撃てなくなった鉄砲頭）
	{ "Serifu.Iga4KohakuSoguu", "…まだその時ではない。", "...It is not time yet." },
	{
		"Serifu.Iga4NoroiKugi",
		"ふひっ…踏んだ。その足、もう動かないよ。呪いの釘、だから…",
		"Heh-heh... you stepped on it. That foot isn't moving now. Cursed nail, y'know...",
	},
	-- 呪いの釘に掛かった味方の風魔の将の一言（#511）
	{ "Serifu.Iga4NoroiAtoza", "くっ…足が重い。呪いか", "Ngh... my legs are heavy. A curse?" },
	{
		"Serifu.Iga4NoroiAun",
		"なんだ、足が動かねえ！？ くそっ、呪いかよ！",
		"What!? My legs won't move! Damn it, a curse!",
	},
	{
		"Serifu.Iga4NoroiKarma",
		"…足が鈍い。呪いの類か、厄介だな",
		"...My legs are sluggish. Some kind of curse. Troublesome.",
	},
	{
		"Serifu.TobidoguHinawa",
		"火縄が…！ ええい、刀を抜け！",
		"Our matchcords...! Blast it, draw swords!",
	},
	-- 伊賀4 の 9 段の裏切り・追撃・10 段の決着（#415）。段の効果の並びと、強敵の行（狐白・孫市）の taoseru
	{ "Serifu.Iga4KohakuTaoseru", "…そろそろ、か。", "...So, it is time." },
	{
		"Serifu.Iga4KohakuKieta",
		"えっ、狐白が陣から消えたわ！ どこへ行ったの？",
		"Wait, Kohaku's gone from the camp! Where to?",
	},
	{
		"Serifu.Iga4Dan9Fukusho",
		"おう狐白、副将さんがやっと本陣に来やがったか",
		"Well, Kohaku. My second in command finally shows up at HQ.",
	},
	{ "Serifu.Iga4Dan9Kuru", "狐白が来るぞ。構えろ！", "Kohaku is coming. Be ready!" },
	{
		"Serifu.Iga4Dan9Magoichi",
		"狐白、てめえ何してやがる。…あの流言もてめえの仕業か",
		"Kohaku, what the hell are you doing? ...Was that rumor your doing too?",
	},
	{ "Serifu.Iga4Dan9Ubau", "…雑賀の絵巻、もらった。", "...The Saika scroll. Mine." },
	{ "Serifu.Iga4TsuigekiSakuya", "…狐白？", "...Kohaku?" },
	{
		"Serifu.Iga4Dan10Kessen",
		"ハメられたのはこっちかよ。だがな、ここで引いたら雑賀の名がすたるんだよ",
		"So we're the ones who got played. But if I back down now, the Saika name's done for.",
	},
	{
		"Serifu.Iga4Sokogeki",
		"もう虫の息じゃねえか。野郎ども、総攻撃だ！ 本陣ごとブッ潰せ！",
		"They're on their last legs. All-out attack, boys! Crush their main camp!",
	},
	{
		"Serifu.Iga4Dan10Atoza",
		"ならば受けて立つ。雑賀の総大将、孫市！",
		"Then I accept. Face me, Magoichi, commander of Saika!",
	},
	-- 甲賀1「消えた咲耶」（#590。戦闘中・負けの一言・勝った後のシーン。訳の意図は docs/i18n/serifu-koga1.md）
	{
		"Serifu.Koga1Kaishi1",
		"咲耶の砦が、知らない軍に襲われてるんだ。みんな、急ごう！",
		"Sakuya's fort is under attack by an army we don't know. Everyone, let's hurry!",
	},
	{
		"Serifu.Koga1Kaishi2",
		"狐白が遊びに来てるだけじゃなかったの！？ 宇迦、どっちが先に着くか勝負ね！",
		"Kohaku wasn't just visiting!? Uka, let's race to see who gets there first!",
	},
	{
		"Serifu.Koga1Kaishi3",
		"こんな時まで張り合うの…？ いいわ、受けて立つ",
		"You want to compete even now...? Fine, you're on.",
	},
	{
		"Serifu.Koga1Kaishi4",
		"競うのは構わないけど…隊を置いていかないでよ〜",
		"I don't mind a race... just don't leave your squads behind~",
	},
	{
		"Serifu.Koga1Teki",
		"あの暗い赤…見たことない装束だなあ。どこの忍だろう",
		"That dark red... I've never seen those outfits. Whose ninja are they, I wonder?",
	},
	{ "Serifu.Koga1Bunshin1", "丸太！？ 偽物だったの！", "A log!? It was a fake!" },
	{
		"Serifu.Koga1Bunshin2",
		"変わり身…。なら本物は、砦の中ね",
		"A substitute... Then the real one is inside the fort.",
	},
	{
		"Serifu.Koga1Goko1",
		"ヒャハッ、来た来た！ 遊ぼうぜ、甲賀！",
		"Hyahah, here they come! Let's play, Koga!",
	},
	{ "Serifu.Koga1Goko2", "え？ 誰？", "Huh? Who are you?" },
	{
		"Serifu.Koga1Kusen",
		"くっ…押されてる…！ みんな、早く来て…！",
		"Ngh... I'm being pushed back...! Everyone, please hurry...!",
	},
	{ "Serifu.Koga1Goryu1", "みんな！ 来てくれたんだね！", "Everyone! You came for me!" },
	{
		"Serifu.Koga1Goryu2",
		"狐白、どうしちゃったの…？ いつもの狐白じゃない！",
		"Kohaku, what happened to you...? This isn't the Kohaku I know!",
	},
	{ "Serifu.Koga1Goryu3", "…咲耶。来て", "...Sakuya. Come." },
	{
		"Serifu.Koga1Make",
		"もうもたないよ…。みんな、いったん退こう！",
		"We can't hold out any longer... Everyone, let's fall back for now!",
	},
	{
		"Serifu.Koga1Jikan",
		"時間をかけすぎちゃった…。みんな、いったん退こう",
		"We took too long... Everyone, let's fall back for now.",
	},
	-- 甲賀2「岩爺の追撃」（#671。訳の意図は docs/i18n/serifu-koga2.md）
	{
		"Serifu.Koga2Kaishi1",
		"狐たちが見つけました。咲耶は狐白に連れられて、つい先ほど国境の川を越えたと…！",
		"My foxes found them. Kohaku took Sakuya across the border river just moments ago...!",
	},
	{
		"Serifu.Koga2Kaishi2",
		"この先は甲賀の外じゃ。皆、無理はするな。咲耶も、おぬしらも、誰ひとり欠けてはいかんぞ",
		"Beyond here is no longer Koga. Do not push too hard. Sakuya, all of you... not one may be lost.",
	},
	{
		"Serifu.Koga2Kaishi3",
		"みんな、聞いたね。頭領の言いつけだよ",
		"You all heard that, right? Chief's orders.",
	},
	{
		"Serifu.Koga2Toka1",
		"逃げてく逃げてく！ このまま咲耶のとこまで行っちゃおう！",
		"Look at them run! Let's go all the way to Sakuya!",
	},
	{
		"Serifu.Koga2Toka2",
		"…手応えがなさすぎるわ。誘われてる？",
		"...They're putting up no fight at all. Are we being lured in?",
	},
	{
		"Serifu.Koga2Hashi0",
		"俵で橋を固めよ！ 敵を、ひとりも甲賀へ渡すでないぞ",
		"Barricade the bridge with bales! Not one enemy may cross into Koga!",
	},
	{
		"Serifu.Koga2Goko",
		"また遊びに来てくれたのか、甲賀！ 咲耶ならこの奥だぜ！",
		"Came to play again, Koga!? Sakuya's just up ahead!",
	},
	{
		"Serifu.Koga2Wana1",
		"伏兵だ…！ 北からも、すごい数が来るよ！",
		"An ambush...! And a huge army's coming from the north!",
	},
	{
		"Serifu.Koga2Wana2",
		"罠じゃ！ 皆、わしの陣まで退けい！",
		"It is a trap! Everyone, fall back to my camp!",
	},
	{
		"Serifu.Koga2Sorou",
		"皆、そろうたな。俵をどけい、橋を渡るぞ",
		"Good, all of you are here. Clear the bales. We cross the bridge.",
	},
	{
		"Serifu.Koga2Shinra",
		"橋は、僕が落としたよ。いい仕掛けだろう？",
		"I brought down the bridge. A fine contraption, isn't it?",
	},
	{
		"Serifu.Koga2Hashi1",
		"橋が…！ これでは戻れないわ",
		"The bridge...! Now we can't get back.",
	},
	{
		"Serifu.Koga2Hashi2",
		"僕、船を探してくる！ それまで持ちこたえて！",
		"I'll go find a boat! Hold out until then!",
	},
	{
		"Serifu.Koga2Yowane1",
		"ねえ、まだ来るの…？ もう腕が上がらないよ",
		"They're still coming...? I can't lift my arms anymore.",
	},
	{
		"Serifu.Koga2Hagemi1",
		"顔を上げい。わしより先にへばるでないぞ",
		"Lift your head. Do not tire before I do.",
	},
	{
		"Serifu.Koga2Yowane2",
		"…きりがないわ。狐たちも、もう限界よ",
		"...There's no end to them. My foxes are at their limit.",
	},
	{
		"Serifu.Koga2Hagemi2",
		"踏ん張れい！ 誰ひとり欠けてはいかんぞ！",
		"Stand firm! Not one of you may be lost!",
	},
	{
		"Serifu.Koga2Fune1",
		"船、見つけたよ！ もう少しだけ待ってて！",
		"I found a boat! Just hold on a little longer!",
	},
	{
		"Serifu.Koga2Fune1Oto",
		"聞いた！？ 船だって！ …もうちょっとだけ、跳べるよ",
		"Did you hear!? A boat! ...I can hop a little longer!",
	},
	{
		"Serifu.Koga2Fune2",
		"橋の残骸で、そこには着けられない！ 東の渡し場まで来て！",
		"The bridge wreckage won't let me land there! Come to the ferry landing in the east!",
	},
	{
		"Serifu.Koga2Sakuya1",
		"咲耶だ！ …ねえ、なんで返事してくれないの？",
		"It's Sakuya! ...Hey, why won't you answer me?",
	},
	{
		"Serifu.Koga2Yowane3",
		"なんで咲耶が襲ってくるのよ…！ しかも強い…尋常じゃないわ！",
		"Why is Sakuya attacking us...!? And she's strong... unbelievably strong!",
	},
	{
		"Serifu.Koga2Ganzi2",
		"咲耶…！ わしじゃ、分からんのか！",
		"Sakuya...! It is I! Do you not know me!?",
	},
	{
		"Serifu.Koga2Hagemi3",
		"あとひと息じゃ！ 船は、必ず来る！",
		"One last push! The boat will come!",
	},
	{
		"Serifu.Koga2Seki1",
		"東の関は、僕が開けておいたよ！ 今のうちに抜けて！",
		"I opened the eastern barrier for you! Get through while you can!",
	},
	{
		"Serifu.Koga2GokoSai1",
		"もう帰んのかよ！ もっと遊ぼうぜ！",
		"Leaving already!? Come on, let's play some more!",
	},
	{
		"Serifu.Koga2GokoSai2",
		"ちぇっ。…いいのか？ 後ろ、来てるぜ！",
		"Tch. ...Sure you've got time? Behind you, they're coming!",
	},
	{
		"Serifu.Koga2ShinraSai1",
		"退路は閉じた。計算どおりだ",
		"Your escape route is closed. Exactly as calculated.",
	},
	{
		"Serifu.Koga2ShinraSai2",
		"…計算が、合わない",
		"...My calculations do not add up.",
	},
	{
		"Serifu.Koga2Saki",
		"先に行け！ 咲耶は、わしが必ず連れて帰る",
		"Go on ahead! I will bring Sakuya home, no matter what.",
	},
	{
		"Serifu.Koga2Watari2",
		"行けい！ 誰ひとり欠けてはならんと、言うたじゃろう！",
		"Go! I told you, not one of you may be lost!",
	},
	{
		"Serifu.Koga2Goei",
		"誰ひとり欠けてはならんと、言うたのに…",
		"I told you, not one of you may be lost...",
	},
	{
		"Serifu.Koga2Make",
		"これ以上は危ないよ…！ みんな、無事でいて…！",
		"It's too dangerous to go on...! Everyone, please be safe...!",
	},
	{
		"Serifu.Koga2Jikan",
		"日が暮れちゃった…。これ以上は進めないよ",
		"The sun's gone down... We can't go any further.",
	},
	-- 甲賀3 の戦闘中と負け（#698。親 #690 の表。負けと、#704 の Koga3Doko1・Koga3Doko2・Koga3MonAki、#707 の Koga3Rusu1・Koga3Rusu2・
	-- Koga3Shimai1・Koga3Shimai2 は開発の文）
	{
		"Serifu.Koga3Kaishi",
		"咲耶を操ったのは、伊賀じゃ。城を落とすぞ",
		"It is Iga that controlled Sakuya. We shall take their castle.",
	},
	{
		"Serifu.Koga3Rusu1",
		"甲賀の大軍が…！？ まずいわ、ハヤテたちがいない、こんな時に…！",
		"A whole Koga army...!? This is bad. Hayate and the others are away, at a time like this...!",
	},
	{
		"Serifu.Koga3Rusu2",
		"お城には、私たちしかいないよ…！ 母様、どうしよう！",
		"We're the only ones here in the castle...! Mother, what do we do!?",
	},
	{
		"Serifu.Koga3SotoJin",
		"守りが少ない！ このまま行っちゃおう！",
		"There's hardly anyone guarding this! Let's keep going!",
	},
	{
		"Serifu.Koga3Shinobi",
		"門を閉じて！ ハヤテたちが戻るまで、ここは私が守るわ",
		"Close the gates! Until Hayate and the others return, I will hold this castle.",
	},
	{
		"Serifu.Koga3Doko1",
		"ねえ、忍び込む穴って、どこー？",
		"Hey, that hole we sneak in through... where iiis it?",
	},
	{
		"Serifu.Koga3Doko2",
		"小川をたどって。狐たちが、抜け穴を見つけたわ",
		"Follow the stream. My foxes found a tunnel.",
	},
	{
		"Serifu.Koga3MonAki",
		"門が開いた！ みんな、攻め込めー！",
		"The gate's open! Everyone, chaaarge!",
	},
	{
		"Serifu.Koga3Shion",
		"こ、来ないでください…！ 令さまのところへは、行かせません…！",
		"P-please, stay back...! I will not let you reach Lady Rei...!",
	},
	{
		"Serifu.Koga3Yui",
		"甲賀の人たちが、どうして…！ この先へは行かせないよ！",
		"Why would the people of Koga do this...!? You're not getting past me!",
	},
	{
		"Serifu.Koga3Anne",
		"お団子あげるから、帰って！ …だめ？ じゃあ、本気だよ！",
		"I'll give you dumplings, so go home! ...No? Then I'm getting serious!",
	},
	{
		"Serifu.Koga3NakaToride",
		"ここはもう、もたない…。母様、巻物をお願い！",
		"We can't hold this place anymore... Mother, take care of the scroll!",
	},
	{
		"Serifu.Koga3Kakei",
		"火を放て。この城を、焼き払うんじゃ",
		"Set the fires. We shall burn this castle to the ground.",
	},
	{
		"Serifu.Koga3Shimai1",
		"姉様…。城を焼くなんて、本当にこれでいいのですか",
		"Sister... is it truly right to burn their castle?",
	},
	{ "Serifu.Koga3Shimai2", "…頭領の命よ。私は、従うだけ", "...It is the chief's order. I only obey." },
	{
		"Serifu.Koga3Enjo",
		"城が燃えてる…！ この煙なら、ハヤテたちにも見えるわ。それまで持ちこたえて！",
		"The castle is burning...! Hayate and the others will see this smoke. Hold on until they come!",
	},
	{
		"Serifu.Koga3KanaOni",
		"フゥゥゥ…！ …お城に火をつけるなんて、ひどいです！",
		"Hnnnngh...! ...Setting a castle on fire is just awful!",
	},
	{
		"Serifu.Koga3Sekishusai",
		"よう、来たな。ここから先は、俺が相手だ！",
		"Hey, you made it. From here on, you're up against me!",
	},
	{
		"Serifu.Koga3Taimatsu",
		"南の山が、灯で真っ赤だ…！ 伊賀の人たちが帰ってくる！",
		"The southern mountains are glowing red with torches...! The people of Iga are coming back!",
	},
	{
		"Serifu.Koga3Hayate",
		"令さま、今戻ります！ 奪われた陣を、取り返せ！",
		"Lady Rei, we are on our way back! Men, retake the camps they stole!",
	},
	{
		"Serifu.Koga3Rei",
		"ひとりでも、守り抜くわ。里も、この巻物も、渡さない！",
		"Even alone, I will protect it all. You will have neither our village nor this scroll!",
	},
	{
		"Serifu.Koga3Make",
		"もう、これ以上は無理だよ…！ みんな、いったん退こう！",
		"We can't keep this up any longer...! Everyone, let's fall back for now!",
	},
	{
		"Serifu.Koga2Kachi.K01",
		"咲耶。わしじゃ。帰ろう",
		"Sakuya. It is I. Let us go home.",
	},
	{
		"Serifu.Koga2Kachi.K02",
		"…",
		"...",
	},
	{
		"Serifu.Koga2Kachi.K03",
		"…つかまえた",
		"...Caught you.",
	},
	{
		"Serifu.Koga2Kachi.K04",
		"頭領！！ 頭領〜〜〜！",
		"Chief!! Chieeeef!",
	},
	{
		"Serifu.Koga2Kachi.K05",
		"誰ひとり欠けるなって言ったのは頭領なのに、その頭領がいなくなっちゃ…だめでしょ…",
		"You're the one who told us not one of us may be lost... So you can't be the one who goes missing... You just can't...",
	},
	-- 甲賀3 の始まりのシーン（#701。EventScenes.luau の Koga3Start）
	{
		"Serifu.Koga3Start.K01",
		"頭領！ 咲耶も…！ 本当に、連れて帰ってきてくれたんだね",
		"Chief! And Sakuya too...! You really brought her home!",
	},
	{
		"Serifu.Koga3Start.K02",
		"咲耶、おかえり！ …咲耶？",
		"Sakuya, welcome back! ...Sakuya?",
	},
	{
		"Serifu.Koga3Start.K03",
		"…",
		"...",
	},
	{
		"Serifu.Koga3Start.K04",
		"咲耶も、まだこの調子じゃ。狐白ともども、伊賀に操られておる",
		"Sakuya is still in this state. She and Kohaku are both under Iga's control.",
	},
	{
		"Serifu.Koga3Start.K05",
		"伊賀が…？ うそ、なんでそんなこと…",
		"Iga...? No way, why would they do that...?",
	},
	{
		"Serifu.Koga3Start.K06",
		"放っておけば、次は里の者じゃ。その前に、伊賀の城を落とす",
		"Leave this be, and our village is next. Before that, we take Iga's castle.",
	},
	{
		"Serifu.Koga3Start.K07",
		"落とす…！？ いや、そんな過激な…。まずは話を聞こうよ",
		"Take their castle...!? But that's so extreme... Let's hear them out first.",
	},
	{
		"Serifu.Koga3Start.K08",
		"生ぬるい。伊賀の忍など、ひとり残らず叩き潰せ",
		"Too soft. Crush the Iga ninja, every last one of them.",
	},
	{
		"Serifu.Koga3Start.K09",
		"…ねえ。頭領、いつもと雰囲気が違わない？",
		"...Hey. Doesn't the chief seem different somehow?",
	},
	{
		"Serifu.Koga3Start.K10",
		"うん…。でも、咲耶をこのままにはできないよ。行こう",
		"Yeah... But we can't leave Sakuya like this. Let's go.",
	},
	{
		"Serifu.Koga3Kachi.K01",
		"令さま！ 今、戻りました！",
		"Lady Rei! I'm back!",
	},
	{
		"Serifu.Koga3Kachi.K02",
		"風魔のアトザだ！ 伊賀に加勢する！",
		"Atoza of the Fuma! We stand with Iga!",
	},
	{
		"Serifu.Koga3Kachi.K03",
		"風魔まで…！？ 南も北も、灯だらけ…！",
		"The Fuma, too...?! Torches south and north...!",
	},
	{
		"Serifu.Koga3Kachi.K04",
		"狐白！ 勝手な真似をするな！ 伊賀と争えなどと、命じた覚えはない！",
		"Kohaku! How dare you act on your own! I never ordered you to fight the Iga!",
	},
	{
		"Serifu.Koga3Kachi.K05",
		"…巻物は、必ずもらう。",
		"...I will have that scroll.",
	},
	{
		"Serifu.Koga3Kachi.K06",
		"…退く。遅れる者は捨て置け",
		"...We withdraw. Leave the stragglers.",
	},
	{
		"Serifu.Koga3Kachi.K07",
		"誰ひとり欠けるなって、言ったのに…",
		"You told us not one of us may be lost...",
	},
	{ "Serifu.Koga1Kachi.K01", "狐白！ しっかりして！", "Kohaku! Hang in there!" },
	{ "Serifu.Koga1Kachi.K02", "…かかったわね", "...Got you." },
	{ "Serifu.Koga1Kachi.K03", "咲耶！？ うそ…", "Sakuya!? No way..." },
	{
		"Serifu.Koga1Kachi.K04",
		"…頭領に知らせなきゃ。急ごう",
		"...We have to tell the chief. Let's hurry.",
	},
	-- 伊賀4 の勝利の会話・勝った後のシーン・エンディング（#415。EventScenes.luau の Iga4KachiKaiwa・Iga4Kachi・Iga4Ending）
	{
		"Serifu.Iga4KachiKaiwa.K01",
		"…どうやら、てめえらの言うことがホントだったみてえだな",
		"...Looks like you lot were telling the truth after all.",
	},
	{
		"Serifu.Iga4KachiKaiwa.K02",
		"…チッ、絵巻取り返すまでだ。鉄砲、貸してやるよ",
		"...Tch. Just till the scroll's back. Our guns are yours.",
	},
	{
		"Serifu.Iga4Kachi.K01",
		"風魔が攻めてくるってのは、狐白のガセだったのかよ",
		"So 'Fuma's coming to attack' was just Kohaku's lie?",
	},
	{
		"Serifu.Iga4Kachi.K02",
		"そうだ。我らも狐白…いや、狐白に扮した何者かに絵巻を奪われたのだ",
		"Yes. We too were robbed of our scroll by Kohaku... no, by someone disguised as Kohaku.",
	},
	{
		"Serifu.Iga4Kachi.K03",
		"結…？ 結がいないわ！",
		"Yui...? Yui is gone!",
	},
	{
		"Serifu.Iga4Kachi.K04",
		"狐白め…結を、伊賀の絵巻ごと連れ去ったか",
		"Kohaku... took Yui, and the Iga scroll with her.",
	},
	{
		"Serifu.Iga4Kachi.K05",
		"連合を雑賀へ呼べば、絵巻を持った結も付いてくる。…初めから、それが狙いか",
		"Lure the alliance to Saika, and Yui follows with the scroll. ...That was the aim from the start.",
	},
	{
		"Serifu.Iga4Ending.N01",
		"…風魔、甲賀、雑賀、伊賀。四つの絵巻がそろった。これで滅びの術を使うことができる",
		"...Fuma, Koga, Saika, Iga. All four scrolls, gathered. Now the jutsu of ruin is ours to use.",
	},
	{
		"Serifu.Iga4Ending.N02",
		"これで根の国の天下というわけだ…",
		"The realm now belongs to Ne-no-Kuni...",
	},
	{
		"Serifu.Iga4Ending.N03",
		"結…狐白…",
		"Yui... Kohaku...",
	}, -- 伊賀4 の窮地（#407。#462）。罠にかかった将の不覚の台詞（2 段の伏せ鉄砲は餡音・咲耶・紫苑、3 段の久遠の伏兵はアトザ・
	-- アウン・カルマ）と、救われた将のお礼の台詞。お礼は伊賀3 の窮地と同じ行（伊賀3 で足し直さない。同じキーは表の読み込みで止まる）
	{
		"Serifu.KyuchiFukakuFuseTeppoAnne",
		"わわっ、草むらから鉄砲！？ ふ、不覚…撃たれっぱなしだよ！",
		"Whoa, guns in the grass!? M-my bad... they keep shooting!",
	},
	{
		"Serifu.KyuchiFukakuFuseTeppoSakuya",
		"えっ、鉄砲が隠れてたの！？ 囲まれちゃった、助けてー！",
		"Wait, hidden guns!? I'm surrounded, help me!",
	},
	{
		"Serifu.KyuchiFukakuFuseTeppoShion",
		"ひっ…鉄砲が、沢の陰から…！ ふ、不覚です…！",
		"Eek... guns, from behind the stream...! H-how careless...!",
	},
	{
		"Serifu.KyuchiFukakuFukuheiAtoza",
		"ちっ…不覚。久遠の伏兵か、囲まれた",
		"Tch... careless. Kuon's ambush. I am surrounded.",
	},
	{
		"Serifu.KyuchiFukakuFukuheiAun",
		"くそっ、伏兵だと！？ 尾根の下に潜んでやがったか！",
		"Damn, an ambush!? They were lurking below the ridge!",
	},
	{
		"Serifu.KyuchiFukakuFukuheiKarma",
		"…伏兵か。不覚だ、陽動を読まれていたな",
		"...An ambush. Careless of me. They read our feint.",
	},
	{
		"Serifu.KyuchiOreiAnne",
		"ありがとー！ お礼に団子、半分あげるね！",
		"Thank youuu! Here, half my dumplings for you!",
	},
	{
		"Serifu.KyuchiOreiSakuya",
		"ありがとう、助かったー！ 次は伏せ鉄砲、ぜったい見つけるからね！",
		"Thanks, you saved me! Next time I'll find those hidden guns for sure!",
	},
	{
		"Serifu.KyuchiOreiShion",
		"あ、ありがとうございます…！ もう、だめかと思いました…",
		"Th-thank you so much...! I thought it was the end...",
	},
	{
		"Serifu.KyuchiOreiAtoza",
		"…すまん、助かった。この借りは戦で返す",
		"...Forgive me. You saved me. I will repay this in battle.",
	},
	{
		"Serifu.KyuchiOreiAun",
		"ちっ、手間をかけたな。助かったぜ！",
		"Tch, sorry for the trouble. Thanks, you saved me!",
	},
	{
		"Serifu.KyuchiOreiKarma",
		"糸は見えていた。切れなかっただけだ。…礼を言う",
		"I saw the threads. I just could not cut them. ...Thank you.",
	},
	-- 伊賀4 の一時退避と最終離脱（#484。TaihiSerifu.luau のステージの組 Iga4 と人物の組 Kuon）。岩爺・咲耶・アトザ・カルマ・
	-- 令の 1 本目は伊賀4 の新しい行、ほかは伊賀3 の組の行（伊賀3 には英訳の表が無いので、伊賀4 で出る行としてここに入れる。
	-- 伊賀3 で足し直さない。同じキーは表の読み込みで止まる）。アウンは伊賀1 の組のまま
	{
		"Serifu.TaihiIga4Ganzi1",
		"むう、不覚…。一度退くぞ",
		"Hmph, careless of me... I must fall back.",
	},
	{
		"Serifu.TaihiIga4Ganzi2",
		"わしも、まだまだじゃな…。少し下がる",
		"I still have much to learn... Pulling back a little.",
	},
	{
		"Serifu.TaihiIga4Ganzi3",
		"息を整えたら、すぐ戻る",
		"Once I catch my breath, I will return.",
	},
	{
		"Serifu.SaigoGanziIga4",
		"ここまでじゃ…。祭壇を、頼んだぞ",
		"This is my limit... The altar is in your hands.",
	},
	{
		"Serifu.TaihiIga4Sakuya1",
		"わわっ、やられちゃった！ ちょっとだけ下がるね！",
		"Whoa, they got me! Backing off for a bit!",
	},
	{
		"Serifu.TaihiIga4Sakuya2",
		"もー、しつこいなあ！ いったん引くよ！",
		"Ugh, so pushy! I'm pulling back for now!",
	},
	{
		"Serifu.TaihiIga4Sakuya3",
		"すぐ戻るから、待っててね！",
		"I'll be right back, wait for me!",
	},
	{
		"Serifu.SaigoSakuyaIga4",
		"うう、ここまでかぁ…。みんな、あとはよろしくね！",
		"Ugh, guess this is it... Everyone, it's up to you!",
	},
	{
		"Serifu.TaihiIga4Atoza1",
		"ちっ…一度退く。尾根口は任せたぞ",
		"Tch... I withdraw for now. The Ridge Mouth is yours.",
	},
	{
		"Serifu.TaihiAtoza2",
		"下がって兵をまとめる",
		"I will fall back and gather my men.",
	},
	{
		"Serifu.TaihiAtoza3",
		"立て直したら、すぐ戻る",
		"Once I regroup, I will return at once.",
	},
	{
		"Serifu.SaigoAtoza",
		"ここまでか…。借りは、まだ返し切れていない",
		"So this is the end...? My debt is not yet fully repaid.",
	},
	{
		"Serifu.TaihiIga4Karma1",
		"一度下がる。目はまだ、尾根を見ている",
		"I will fall back. My eyes are still on the ridge.",
	},
	{
		"Serifu.TaihiKarmaMikata2",
		"間合いを取り直そう",
		"Let me reset the distance.",
	},
	{
		"Serifu.TaihiKarmaMikata3",
		"見切った。次は外さない…すぐ戻る",
		"I have read it. I will not miss next time... I return soon.",
	},
	{
		"Serifu.SaigoKarmaIga3",
		"見えていたのに…。アウン様、後は頼みます",
		"I saw it coming, and yet... Lord Aum, I leave the rest to you.",
	},
	{
		"Serifu.TaihiIga4Rei1",
		"少し下がるわ…。柵は、必ず破る",
		"I'll fall back a little... We will break that fence.",
	},
	{
		"Serifu.TaihiRei2",
		"ここで倒れるわけにはいかないの。一度退くわ",
		"I cannot fall here. I will pull back for now.",
	},
	{
		"Serifu.TaihiRei3",
		"隊を整えて、すぐ戻ります",
		"I will regroup my unit and return soon.",
	},
	{
		"Serifu.SaigoRei1",
		"ごめんなさい…。結、お父様をお願い",
		"I am sorry... Yui, please look after Father.",
	},
	{
		"Serifu.TaihiYui1",
		"いったん引くね！ 前に出すぎちゃった…",
		"Pulling back for now! I got too far ahead...",
	},
	{
		"Serifu.TaihiYui2",
		"ここは下がるよ。母様、無理しないで！",
		"I'm falling back. Mother, don't push yourself!",
	},
	{
		"Serifu.TaihiYui3",
		"すぐ戻るから、待ってて！",
		"I'll be back soon, hang on!",
	},
	{
		"Serifu.SaigoYui1",
		"ここまでみたい…。母様、あとはお願い",
		"Looks like this is it... Mother, the rest is up to you.",
	},
	{
		"Serifu.TaihiAnne1",
		"あいたた…ちょっと休憩！",
		"Ow ow ow... Break time!",
	},
	{
		"Serifu.TaihiAnne2",
		"うわっ、やられた！ いったん逃げるよー！",
		"Whoa, they got me! Running away for now!",
	},
	{
		"Serifu.TaihiAnne3",
		"団子を食べたら、すぐ戻るからね！",
		"I'll be right back after some dumplings!",
	},
	{
		"Serifu.SaigoAnne1",
		"もう動けない…。みんな、ごめん！",
		"Can't move anymore... Sorry, everyone!",
	},
	{
		"Serifu.TaihiShion1",
		"ひっ…ご、ごめんなさい。少し下がります…！",
		"Eek... I-I am sorry. Falling back a little...!",
	},
	{
		"Serifu.TaihiShion2",
		"爪が届かない…。いったん退きます",
		"My claws cannot reach... I will withdraw for now.",
	},
	{
		"Serifu.TaihiShion3",
		"すぐ…すぐ戻ります…！",
		"I will be back... right back...!",
	},
	{
		"Serifu.SaigoShion1",
		"ここまで、です…。令さま、ごめんなさい…",
		"This is... as far as I go... Lady Rei, I am sorry...",
	},
	{
		"Serifu.TaihiKuon1",
		"むむっ、やりおるのう！ 一度退いてやるのじゃ",
		"Hmph, you're a feisty one! I shall withdraw... for now!",
	},
	{
		"Serifu.TaihiKuon2",
		"おのれ、小童のくせに生意気なのじゃ！",
		"Curses! Rather cheeky for a whelp!",
	},
	{
		"Serifu.SaigoKuon1",
		"ぐぬぬ…今日のところは、勘弁してやるのじゃ…",
		"Grr... I shall let you off for today, I suppose...",
	},
	-- 甲賀3 の金鬼（#703）
	{
		"Serifu.TaihiKanaOni1",
		"お、お面が…！ み、見ないでください…！",
		"M-my mask...! P-please, don't look...!",
	},
	{
		"Serifu.TaihiKanaOni2",
		"ま、また外れて…！ もう、顔から火が出そうです…！",
		"I-it came off again...! My face is about to catch fire...!",
	},
	{
		"Serifu.SaigoKanaOni1",
		"フゥゥ…。私の刃、まだまだでした…。一から、打ち直します…",
		"Hnnngh... My blade still wasn't good enough... I'll forge it anew, from scratch...",
	},
	-- 甲賀3 の石舟斎（#708）
	{
		"Serifu.TaihiSekishusai1",
		"おっと、やるじゃないか。ここは下がるか",
		"Whoa, not bad. Guess I'll fall back.",
	},
	{
		"Serifu.TaihiSekishusai2",
		"今のは効いた…。いったん引く！",
		"That one hurt... I'm pulling back!",
	},
	{
		"Serifu.SaigoSekishusai1",
		"参った、俺の負けだ。みんな、後は頼む",
		"You got me. I lose. Everyone, the rest is up to you.",
	},
	-- 甲賀1 のゴコウと、味方の於兎・宇迦・コンガ（#590）
	{
		"Serifu.TaihiGoko1",
		"ヒャハッ、やるじゃん！ まだ遊び足りねえから、待ってろよ！",
		"Hyahah, not bad! I'm not done playing, so wait right there!",
	},
	{
		"Serifu.SaigoGoko1",
		"ちぇっ、いいとこだったのに！ ま、足止めは済んだし、狐白先生に任せるか！",
		"Tch, just as it got fun! Well, I stalled them enough. Your turn, Master Kohaku!",
	},
	{
		"Serifu.TaihiKoga1Oto",
		"もう、しつこいんだから！ 兎たち、いったん下がるよ！",
		"Ugh, they just won't quit! Rabbits, we're falling back for now!",
	},
	{
		"Serifu.SaigoKoga1Oto",
		"くやしい…！ 咲耶のこと、お願いね！",
		"This is so frustrating...! Take care of Sakuya for me!",
	},
	{
		"Serifu.TaihiKoga1Uka",
		"…少し読み違えたわ。狐たち、一度下がるわよ",
		"...I misread this a little. Foxes, we fall back for now.",
	},
	{
		"Serifu.SaigoKoga1Uka",
		"ここまでのようね…。咲耶を、必ず助けて",
		"This is as far as I go... Please, save Sakuya.",
	},
	{
		"Serifu.TaihiKoga1Konga",
		"いたた…ごめん、僕の隊は少し下がるよ",
		"Ow... Sorry, my squad is falling back a little.",
	},
	{
		"Serifu.SaigoKoga1Konga",
		"ごめん、僕はもう動けないや…。咲耶を頼んだよ",
		"Sorry, I can't move anymore... Please look after Sakuya.",
	},

	-- 甲賀2 のゴコウと、味方の於兎・宇迦・コンガ・岩爺・窮地（#660）
	{
		"Serifu.SaigoGoko2",
		"あーあ、負けちゃった。…なーんてな！ 後ろ、見てみろよ！",
		"Aww, I lost. ...Just kidding! Take a look behind you!",
	},
	{
		"Serifu.TaihiKoga2Oto",
		"もう、数が多すぎ！ 兎たち、いったん下がるよ！",
		"Ugh, there are way too many! Rabbits, we're falling back for now!",
	},
	{
		"Serifu.SaigoKoga2Oto",
		"ごめん、もう跳べない…。先に戻ってるね",
		"Sorry, I can't hop anymore... I'll head back first.",
	},
	{
		"Serifu.TaihiKoga2Uka",
		"…ここで無理はしないわ。狐たち、下がるわよ",
		"...I won't push it here. Foxes, we fall back.",
	},
	{
		"Serifu.SaigoKoga2Uka",
		"…悔しいけれど、先に戻るわ。皆も、無事でいて",
		"...It stings, but I'll go back first. Stay safe, everyone.",
	},
	{
		"Serifu.TaihiKoga2Konga",
		"いたた…無理はするなって言われてるし、少し下がるね",
		"Ow... We were told not to push too hard, so I'll fall back a little.",
	},
	{
		"Serifu.SaigoKoga2Konga",
		"ごめん、先に戻ってるよ…。みんな、無事に帰ってきてね",
		"Sorry, I'll head back first... Everyone, come home safe.",
	},
	{
		"Serifu.SaigoKoga2Ganzi",
		"不覚…。わしに構わず、甲賀へ戻れ…！",
		"How careless of me... Leave me, and return to Koga...!",
	},
	{
		"Serifu.SaigoKoga2Kohaku",
		"…いい。狙いは、あなたじゃない",
		"...Fine. You were never my target.",
	},
	{
		"Serifu.KyuchiOreiOto",
		"助かった〜！ もうだめかと思った！",
		"Phew, you saved us~! I thought we were done for!",
	},
	{
		"Serifu.KyuchiOreiUka",
		"借りができたわね。…急ぎましょう",
		"Looks like I owe you one. ...Let's hurry.",
	},
	{
		"Serifu.KyuchiFukakuFukuheiOto",
		"わっ、囲まれてる！？ いつの間に…！",
		"Whoa, we're surrounded!? Since when...!",
	},
	{
		"Serifu.KyuchiFukakuFukuheiUka",
		"…不覚ね。狐たちにも気付かせないなんて",
		"...Careless of me. Not even my foxes noticed.",
	},
	{
		"Serifu.KyuchiFukakuRakusekiUka",
		"道が塞がれた…！ 囲まれているわ！",
		"The road is blocked...! We're surrounded!",
	},
	{
		"Serifu.KyuchiFukakuHinoteOto",
		"あつっ！ 火だよ、火！ 誰か来てー！",
		"Hot, hot! Fire, there's fire! Somebody help!",
	},
	{
		"Serifu.KyuchiFukakuBunshinKonga",
		"狐白が、ふたり…！？ どっちが本物なの！？",
		"Two Kohakus...!? Which one is real!?",
	},
	{
		"Serifu.KyuchiFukakuFukuheiKonga",
		"うわっ、後ろからも…！ 囲まれちゃったよ！",
		"Whoa, from behind too...! They've got us surrounded!",
	},
	{
		"Serifu.KyuchiOreiKonga",
		"ありがとう…！ 橋で、みんなを待ってるね",
		"Thank you...! I'll be waiting for everyone at the bridge.",
	},

	-- ===== 伊賀3「甲賀の城 総攻め」（Iga3。#421。対訳表は docs/i18n/serifu-iga3.md）=====
	-- 口調は、ハヤテ・アトザ・カルマ・アウン・令・結・餡音・紫苑は伊賀1・2 と同じ。於兎は優しい詫び言（短縮形あり）、宇迦は品のよい
	-- 言い方（短縮形なし）、おえんはドジっ子猫娘（はにゃー、語尾にゃ）、コンガはやさしくて皆に振り回されている人の話し言葉（#584）、イズナは静かな姉の言い方、岩爺は正気に戻った老人
	-- 開始（SenkyoSerifu.luau の Iga3 のきっかけ Kaishi）
	{
		"Serifu.Iga3Kaishi1",
		"岩爺を止めて、正気に戻す！ 三手に分かれて攻めるぞ！",
		"We'll stop Ganzi and free his mind! Attack on three fronts!",
	},
	{
		"Serifu.Iga3Kaishi2",
		"大手は風魔が受け持つ。伊賀への借りは、ここで返す",
		"Fuma takes the Front Gate. Here we repay our debt to Iga.",
	},
	{ "Serifu.Iga3Kaishi3", "お父様…今、行きます", "Father... I am coming now." },
	-- 段の進み（前の段が済んだ時。Ninomaru1 はイズナを倒して二の丸門が開いた時）
	{
		"Serifu.Iga3Kishu",
		"竹林に伏兵、沢に狐の影…。よく見えている。返り討ちにするぞ。",
		"Ambush in the bamboo, foxes by the creek... I see it all. We strike back.",
	},
	{
		"Serifu.Iga3Kojo",
		"兵器を出すぞ！ 門を破るまで、敵を寄せるな！",
		"Siege weapons, forward! Guard them until the gates fall!",
	},
	{
		"Serifu.Iga3Sannomaru",
		"門が破れた！ 三つの曲輪へなだれ込め！",
		"The gates are down! Storm the three baileys!",
	},
	{
		"Serifu.Iga3Okukuruwa",
		"三つの曲輪は取った！ 奥の曲輪も落とすぞ！",
		"Three baileys taken! Now the Rear Bailey!",
	},
	{
		"Serifu.Iga3Ninomaru1",
		"二の丸が開いた…！ お父様は、この奥よ",
		"The Second Bailey is open...! Father is within.",
	},
	{
		"Serifu.Iga3Ninomaru2",
		"西と東の門から援軍が来てる…！ 門を落とせば止まるよ",
		"More foes from the west and east gates...! Take both to stop them!",
	},
	{
		"Serifu.Iga3Honmaru",
		"本丸の門が開いた。全軍、岩爺のもとへ！",
		"Inner Bailey is open. All forces, to Ganzi!",
	},
	-- 攻城兵器（出た時・働いた時・壊された時。1 出撃 1 回）
	{
		"Serifu.Iga3DetaTosekiki",
		"投石機を据えたよ！ 撃つまで守って！",
		"The catapult's set! Protect it until it fires!",
	},
	{
		"Serifu.Iga3DetaShosha",
		"衝車を出す。門に届くまで、指一本触れさせるな！",
		"The ram moves out. Let none touch it until it hits the gate!",
	},
	{
		"Serifu.Iga3DetaHiyadai",
		"火矢台、準備おっけー！ ちょっとだけ時間ちょうだい！",
		"Arrow rack's ready! Just give me a little time!",
	},
	{
		"Serifu.Iga3HataraitaTosekiki",
		"投石をうまく当てた。搦手門は崩してやった。",
		"The stones struck true. The Back Gate is down.",
	},
	{ "Serifu.Iga3HataraitaShosha", "大手門、破ったぞ！ 続け！", "The Front Gate is broken! Follow me!" },
	{
		"Serifu.Iga3HataraitaHiyadai",
		"火矢台で兵糧庫を燃やしたぜ！ 水門もまかせろ！",
		"Fire arrows torched the granary! Leave the Water Gate to me!",
	},
	{
		"Serifu.Iga3Kowasareta",
		"兵器をやられたか…。出し直す、次は守り抜け！",
		"We lost the weapon... I'll send another. Guard it this time!",
	},
	-- 敵将の出現（甲賀の敵将 5 人の一言と、岩爺が出た時の令・ハヤテ）
	{
		"Serifu.Iga3OtoDeru",
		"頭領の命だから…ごめんね、ここは通せないの",
		"It's the chief's order... Sorry, I can't let you pass.",
	},
	{
		"Serifu.Iga3UkaDeru",
		"岩爺様のご命令…。狐たちに囲ませたくなど、ないのだけれど",
		"Lord Ganzi's orders... I have no wish to set my foxes on you.",
	},
	{
		"Serifu.Iga3OenDeru",
		"はにゃっ！糸を張れって言われたから張っただけにゃ！恨まないでほしいにゃ〜",
		"Nyah! They told me to string threads, so I did! Don't be mad, nya~",
	},
	{
		"Serifu.Iga3KongaDeru",
		"頭領の命だから拳を振るうけど…気が進まないんだよ〜",
		"The chief's orders, so I'll fight... but I'd really rather not~",
	},
	{
		"Serifu.Iga3IzunaDeru",
		"ここで止めろと言われたの。…行くよ、管狐たち",
		"I was told to stop you here. ...Let's go, my pipe foxes.",
	},
	{ "Serifu.Iga3GanziDeru1", "お父様！ 目を覚まして！", "Father! Come to your senses!" },
	{
		"Serifu.Iga3GanziDeru2",
		"目が虚ろなままだ。倒して止めるしかない！",
		"His eyes are still hollow. Only defeat will stop him!",
	},
	{
		"Serifu.Iga3Sokogeki",
		"…門を開けよ。全軍、打って出よ…本陣を、落とせ",
		"...Open the gates. All forces, sally forth... Take their main camp.",
	},
	-- 倒せない強敵（Dankai.luau の kyoteki の deru・saru）
	{ "Serifu.Iga3KyotekiDeruKohaku", "…また伊賀。邪魔。どいて。", "...Iga again. In my way. Move." },
	{
		"Serifu.Iga3KyotekiDeru",
		"…狐白。いや、違うな。あれには構うな、俺が止める！",
		"...Kohaku. No, someone else. Stay back, I will handle this!",
	},
	{
		"Serifu.Iga3KyotekiSaruKohaku",
		"…邪魔が入った。でも、いい。甲賀の巻物はもらった。次は、雑賀。",
		"...Interrupted. No matter. I have the Koga scroll. Next, Saika.",
	},
	{
		"Serifu.Iga3KyotekiSaruAtoza",
		"クリプト絵巻をあつめて滅びの術を作動させるつもりか！？",
		"Gathering the scrolls? To unleash the jutsu of ruin?!",
	},
	{
		"Serifu.Iga3KyotekiSaruHayate",
		"雑賀...しかし まずは岩爺を止めなければ！",
		"Saika... But first, we must stop Ganzi!",
	},
	-- 窮地（Kyuchi.luau の FUKAKU の伏兵・狐火・糸と、OREI の令・結）。糸の行は 3 人続けて出ると 1 本 3 秒なので短く
	{
		"Serifu.KyuchiFukakuFukuheiRei",
		"くっ、不覚…！ こんな所に兵が潜んでいたなんて",
		"Ngh, careless...! To think troops hid here!",
	},
	{
		"Serifu.KyuchiFukakuKitsunebiShion",
		"ひっ…狐火…！？ ふ、不覚です…囲まれてしまいました…！",
		"Eek... foxfire...!? Careless... I am surrounded!",
	},
	{
		"Serifu.KyuchiFukakuItoRei",
		"糸…！？ 不覚だわ、足を取られた…！",
		"Threads...!? My feet... how careless!",
	},
	{
		"Serifu.KyuchiFukakuItoShion",
		"い、糸が…！ 動けません…不覚です…！",
		"Th-threads...! Careless... I cannot move!",
	},
	{
		"Serifu.KyuchiFukakuItoKarma",
		"…糸か。不覚だ、こんな所に張っていたとはな",
		"...Threads, here? Careless of me.",
	},
	{
		"Serifu.KyuchiFukakuItoYui",
		"うわっ、糸！？ しまった、こんな所に伏兵がいたなんて…！",
		"Whoa, threads!? Oh no, an ambush here...!",
	},
	{
		"Serifu.KyuchiFukakuItoAtoza",
		"ちっ…不覚。糸の罠か、囲まれた",
		"Tch... careless. A thread trap. Surrounded.",
	},
	{
		"Serifu.KyuchiFukakuItoAun",
		"くそっ、糸だと！？ こんな所に兵を伏せてやがったか！",
		"Damn, threads!? They hid troops here!",
	},
	{
		"Serifu.KyuchiFukakuItoAnne",
		"わわっ、ベタベタの糸！？ ふ、不覚…お団子みたいにくっついちゃった！",
		"Whoa, sticky threads!? Stuck like dumplings!",
	},
	{
		"Serifu.KyuchiOreiRei",
		"助かったわ…ありがとう。さあ、お父様のところへ急ぎましょう",
		"You saved me... Thank you. Now, let us hurry to Father.",
	},
	{
		"Serifu.KyuchiOreiYui",
		"助かったぁ…ありがとう！ ぐるぐる巻きにされるところだったよ",
		"Phew... Thank you! I was about to get all wrapped up!",
	},
	-- 決着の締め（Ketchaku.luau の stageShime の Iga3。岩爺を倒して勝った時）
	{
		"Serifu.Iga3GanziTaoreru",
		"…ここは…。令、結…わしは...何をしておった...？",
		"...Where am I... Rei, Yui... What was I doing...?",
	},
	{ "Serifu.Iga3Shori1", "お父様…！ よかった…", "Father...! Thank goodness..." },
	{
		"Serifu.Iga3Shori2",
		"すまぬ…。何者かに、心を奪われておった",
		"Forgive me... Someone had stolen my mind.",
	},
	{
		"Serifu.Iga3Shori3",
		"狐白の姿をしたあれは、城から消えた。決着をつけに行くぞ",
		"That false Kohaku is gone. We settle this.",
	},
	-- 一時退避と最終離脱（TaihiSerifu.luau。アトザ・カルマ・令の 1 本目と、甲賀の敵将 5 人・名の無い甲賀の上忍）
	{
		"Serifu.TaihiAtoza1",
		"ちっ…一度退く。大手は任せたぞ",
		"Tch... I withdraw for now. The Front Gate is yours.",
	},
	{
		"Serifu.TaihiKarmaMikata1",
		"一度下がる。目はまだ、城を見ている",
		"I will fall back. My eyes are still on the castle.",
	},
	{
		"Serifu.TaihiRei1",
		"少し下がるわ…。お父様のところへは、必ず行く",
		"I'll fall back a little... But I will reach Father.",
	},
	{ "Serifu.TaihiKoga1", "ここは退く。城は渡さぬ", "I withdraw. The castle stays ours." },
	{ "Serifu.TaihiKoga2", "立て直して、また来る", "I will regroup and return." },
	{
		"Serifu.SaigoKoga1",
		"兵が尽きたか…。甲賀の城へ下がる",
		"My troops are spent... To Koga Castle.",
	},
	{
		"Serifu.TaihiOto1",
		"もう…こんな戦、したくなかったのに",
		"Oh... I never wanted to fight this battle.",
	},
	{
		"Serifu.TaihiOto2",
		"兎たち、下がって…！ これ以上は無理よ",
		"Rabbits, get back...! We can't take any more.",
	},
	{
		"Serifu.SaigoOto1",
		"負けたなんて…宇迦には、内緒にしてね",
		"I can't believe I lost... Don't tell Uka, okay?",
	},
	{ "Serifu.TaihiUka1", "…これで、もう戦わずに済むのね", "...So now I no longer have to fight." },
	{ "Serifu.TaihiUka2", "狐たち、もういいわ。お下がり", "That is enough, my foxes. Fall back." },
	{ "Serifu.SaigoUka1", "姉様…あとは、お願いします", "Sister... please take care of the rest." },
	{
		"Serifu.TaihiOen1",
		"はにゃー！自分の糸に絡まっちゃったにゃ…今日はもうおしまいにゃ",
		"Nyaaah! I got tangled in my own threads... I'm done for today, nya.",
	},
	{
		"Serifu.TaihiOen2",
		"修行に来ただけなのに、こんな戦、聞いてないにゃ〜！",
		"I just came to train! Nobody said anything about a war, nyaa~!",
	},
	{
		"Serifu.SaigoOen1",
		"はにゃ…頭領、あんな怖い目をする人じゃなかったのに…",
		"Nya... The chief never used to look so scary...",
	},
	{
		"Serifu.TaihiKonga1",
		"いたた…いい腕だね。気の乗らない拳じゃ勝てないや",
		"Ow ow... You're good. I can't win with my heart not in it.",
	},
	{
		"Serifu.TaihiKonga2",
		"分身も尽きちゃった…僕は下がるよ",
		"I'm all out of doubles... I'll fall back now.",
	},
	{
		"Serifu.SaigoKonga1",
		"教え子たちに、合わせる顔がないよ…",
		"I can't face my students like this...",
	},
	{
		"Serifu.SaigoKonga2",
		"頭領、あんな人じゃないんだけどなあ…止めてあげて",
		"The chief isn't really like this... Please, stop him.",
	},
	{
		"Serifu.TaihiIzuna1",
		"管狐たち、戻って…。もう十分よ",
		"Pipe foxes, come back... You have done enough.",
	},
	{ "Serifu.TaihiIzuna2", "…宇迦は、無事かしら", "...I wonder if Uka is safe." },
	{
		"Serifu.SaigoIzuna1",
		"伊賀の人…頭領を、元に戻して",
		"You of Iga... Please, bring our chief back.",
	},
	{ "Serifu.SaigoIzuna2", "これで、やっと止まれる…", "Now I can finally stop..." },
	{ "Serifu.SaigoKoga3Izuna", "宇迦…あとは、お願いね", "Uka... please take care of the rest." },
}

return gyo
