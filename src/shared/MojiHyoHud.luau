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
	-- 英語は体力の枠の上の欄（268px・14px で折り返さない）に収まる長さ（#459。前の訳は約 335px で欄を超えた）
	{ "Hud.Hogo.Kaijo", "攻撃・奥義・忍計を使うと解除", "Ends on attack, Ougi, or stratagem" },
	{ "Hud.Gekiha.Fushime", "{value}撃破", "{value} KOs" },
	-- 最大の格の節目（1000 ごと）。数の書き方が言語で違う（日本語は漢数字の「二千」、英語は数字の「2000」）ので、両方の差込
	-- （kanji・value）を渡し、言語の文が使うほうを出す（GekihaEnshutsu.fushimeText。Moji.spec の「言語が差込を選ぶ行」）
	{ "Hud.Gekiha.FushimeSen", "{kanji}人撃破", "{value} KOs" },
	-- 秘計の枚の使用済みの印
	{ "Hud.HikeiSumi", "済", "Used" },
	-- 画面上部の戦況
	{ "BattleStatus.HeiryokuNone", "兵力 -", "Respawns -" },
	{ "BattleStatus.Heiryoku", "兵力 {heiryoku}", "Respawns {heiryoku}" },
	{ "BattleStatus.SaishutsugekiNone", "再出撃 残り -", "Respawns Left -" },
	{ "BattleStatus.Saishutsugeki", "再出撃 残り {heiryoku}", "Respawns Left {heiryoku}" },
	-- 士気のゲージの名前と、総兵力の万の位の数（英語は同じ数に 0k を付ける。3万 → 30k）
	{ "BattleStatus.ShikiShort", "士気", "Morale" },
	{ "BattleStatus.Man", "{man}万", "{man}0k" },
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
	{ "Ketchaku.Sub.DefeatFuse", "謎の軍勝利", "Unknown Forces Victory" },
	{ "Ketchaku.Title.Taoreta", "{name}が倒れた！", "{name} Went Down!" },
	{ "Ketchaku.Title.NakamaFallback", "仲間が倒れた！", "An Ally Went Down!" },
	{ "Ketchaku.Title.Defeat", "敗北", "Defeat" },
	-- 墨帯（秘計の印・実発火）
	{ "HikeiHakka.Mei.Kishu", "奇襲開始", "Surprise Attack" },
	{ "HikeiHakka.Mei.Bakuhatsu", "罠が炸裂", "Trap Detonated" },
	{
		"HikeiHakka.Setsumei.Kishu",
		"潜ませた部隊が敵に襲いかかった",
		"Your hidden unit ambushed the enemy",
	},
	{
		"HikeiHakka.Setsumei.Bakuhatsu",
		"{kyoten}に仕掛けた罠で敵を吹き飛ばした",
		"Your trap at {kyoten} blasted away enemies",
	},
	{
		"HikeiHakka.Setsumei.BakuhatsuNoName",
		"仕掛けた罠で拠点の敵を吹き飛ばした",
		"Your trap blasted away enemies in the base",
	},
	-- 名前の並べ方（2 つを並べる文。3 つからは前から畳む）と、最初の名前と人数（ninzu は全員の数）
	{ "Namae.Narabi", "{mae}・{ato}", "{mae}, {ato}" },
	{ "Namae.Ra", "{name}ら{ninzu}人", "{name} & co. ({ninzu})" },
	-- 秘計の知らせ（「|」は狭い知らせで折り返してよい場所の印。取ると全文。HikeiNotice）
	{ "HikeiNotice.TitleFallback", "忍計", "Stratagem" },
	{ "HikeiNotice.DetailFallback", "使えません", "Can't use" },
	{ "HikeiNotice.Hatsudo", "{user}が|発動", "{user} |activated it" },
	{ "HikeiNotice.Uchikeshi", "{user}の|効果が|打ち消された", "{user}'s effect |was dispelled" },
	{ "HikeiNotice.Kigengire", "{user}の|効果が|切れた", "{user}'s effect |wore off" },
	{ "HikeiNotice.Uketa", "{user}から|受けた", "Hit by |{user}" },
	{
		"HikeiNotice.Failure.NoSlot",
		"その番号の|忍計は|持ち込んで|いません",
		"No stratagem |in that slot",
	},
	{ "HikeiNotice.Failure.Used", "この戦いで|使用済みです", "Already used |in this battle" },
	{ "HikeiNotice.Failure.NotBattle", "戦闘中だけ|使えます", "Only usable |during battle" },
	{ "HikeiNotice.Failure.Down", "倒れている間は|使えません", "Can't use |while down" },
	{ "HikeiNotice.Failure.NotReady", "この忍計は|まだ|使えません", "This stratagem |can't be used yet" },
	{ "HikeiNotice.Failure.NoTarget", "近くに|対象が|ありません", "There is no |target nearby" },
	{ "HikeiNotice.Failure.AlreadyActive", "すでに|効果が|出ています", "It is already |in effect" },
	{
		"HikeiNotice.Failure.LowTaikyu",
		"拠点の|耐久が|減りすぎています",
		"The base's durability |is too low",
	},
	{ "HikeiNotice.Failure.NoYobihei", "予備兵が|いません", "You have no |reserve troops" },
	{ "HikeiNotice.Failure.NearTeki", "敵が|近すぎて|設置できません", "Enemies too close |to set up" },
	{ "HikeiNotice.FailureTanbun.NoSlot", "その番号は|空き", "Slot is |empty" },
	{ "HikeiNotice.FailureTanbun.Used", "使用済み", "Already used" },
	{ "HikeiNotice.FailureTanbun.NotBattle", "戦闘中のみ", "Battle only" },
	{ "HikeiNotice.FailureTanbun.Down", "倒れていて|不可", "Can't |while down" },
	{ "HikeiNotice.FailureTanbun.NotReady", "まだ|使えない", "Not |ready yet" },
	{ "HikeiNotice.FailureTanbun.NoTarget", "近くに|対象なし", "No target |nearby" },
	{ "HikeiNotice.FailureTanbun.AlreadyActive", "すでに|効果中", "Already |in effect" },
	{ "HikeiNotice.FailureTanbun.LowTaikyu", "拠点の|耐久不足", "Base durability |too low" },
	{ "HikeiNotice.FailureTanbun.NoYobihei", "予備兵なし", "No reserves" },
	{ "HikeiNotice.FailureTanbun.NearTeki", "敵が|近すぎる", "Enemies |too close" },
	-- 上忍の軍団の知らせ（GundanNotice。Fukusu は何人かをまとめた名前のとき。英語は動詞の形が変わる）
	{ "GundanNotice.Taihi.Title", "{name}が一時退避", "{name} withdrew" },
	{ "GundanNotice.Saishutsugeki.Title", "{name}が再出撃", "{name} respawned" },
	{ "GundanNotice.Fuka.Title", "{name}が一時退避", "{name} withdrew" },
	{ "GundanNotice.Tettai.Title", "{name}が撤退", "{name} retreated" },
	{ "GundanNotice.Kikan.Title", "{name}が補充に戻る", "{name} is returning to regroup" },
	{ "GundanNotice.Uchitori.Title", "{name}を撃破！", "Defeated {name}!" },
	{ "GundanNotice.Uchitori.TitleCount", "{name}を撃破！ ×{count}", "Defeated {name}! ×{count}" },
	-- 敵将の討ち取りのカットイン（UchitoriEnshutsu。#635）。上に将の名、下に見出しを大きく出す。人数は名だけで分からない時に添える
	{ "UchitoriEnshutsu.Midashi", "討ち取り", "DEFEATED" },
	{ "UchitoriEnshutsu.NaKazu", "{name} ×{count}", "{name} ×{count}" },
	{ "GundanNotice.Kyoteki.Title", "強敵 {name} 現る", "Strong foe {name} appears" },
	{ "GundanNotice.Kyuchi.Title", "{name}が伏兵に囲まれた！", "{name} is surrounded by an ambush!" },
	{ "GundanNotice.Kyuchi.TitleFukusu", "{name}が伏兵に囲まれた！", "{name} are surrounded by an ambush!" },
	{ "GundanNotice.Kyuchi.TitleTan", "{name}が囲まれた！", "{name} is surrounded!" },
	{ "GundanNotice.Kyuchi.TitleTanFukusu", "{name}が囲まれた！", "{name} are surrounded!" },
	{ "GundanNotice.Kyuchi.TitleJakutai", "{name}が{jakutai}で弱体化！", "{name} weakened by {jakutai}!" },
	-- 弱体の名前（Config.Jakutai.Teigi の Na。上の {jakutai}。#372・#420）。伊賀3 の奥曲輪の大伏兵（おえんの糸）
	{ "Jakutai.Shimyaku.Name", "糸脈", "Thread Snare" },
	-- 窮地の目標の文（#339。囲まれている将を救う指示。上の目標の行と知らせの並びに残す枠。サーバーは Kyuchi.mokuhyoFugoOf の
	-- 符号を Attribute に書く。#462）。「救え」は Save（伊賀2 の段の指示と同じ。#418）
	{ "Mokuhyo.Kyuchi", "{name}を救え！", "Save {name}!" },
	{ "GundanNotice.Utareta.Title", "{name}が敗走！", "{name} has been routed!" },
	{ "GundanNotice.Utareta.TitleFukusu", "{name}が敗走！", "{name} have been routed!" },
	{ "GundanNotice.Taihi.Detail", "再出撃待ち ・ 予備兵 {yobihei}", "Awaiting respawn / Reserves {yobihei}" },
	{ "GundanNotice.Saishutsugeki.Detail", "{saki}から ・ 予備兵 {yobihei}", "From {saki} / Reserves {yobihei}" },
	{ "GundanNotice.Saishutsugeki.DetailNoSaki", "予備兵 {yobihei}", "Reserves {yobihei}" },
	{ "GundanNotice.Fuka.Detail", "予備兵なし", "No reserves" },
	{ "GundanNotice.Kikan.Detail", "{saki}で部隊を立て直す", "Regrouping at {saki}" },
	{ "GundanNotice.Kikan.DetailNoSaki", "部隊を立て直す", "Regrouping" },
	{ "GundanNotice.Tettai.Detail", "再出撃不可（兵が尽きた）", "Can't respawn (out of troops)" },
	-- 来襲・士気・拠点の制圧・拠点の危機の知らせ
	{ "RaishuNotice.Title", "{name}から増援が来襲！", "Reinforcements incoming from {name}!" },
	-- 総攻撃の知らせ（Sokogeki.luau。敵軍が総攻撃を始めた時に足元の帯へ出す）
	{ "Sokogeki.Title", "敵軍が総攻撃を開始！", "Enemy all-out attack!" },
	-- 橋の封鎖で陣へ移した知らせ（#674。HashiService）
	{ "HashiTome.Shirase", "橋は封鎖中！ 対岸の陣へ移った", "Bridge sealed! Moved to the far camp" },
	{ "ShikiNotice.Josho.Title.Teki", "敵の士気が上昇！", "Enemy morale rose!" },
	{ "ShikiNotice.Josho.Title.Mikata", "味方の士気が上昇！", "Allied morale rose!" },
	{ "ShikiNotice.Saikocho.Title.Teki", "敵の士気は最高潮！", "Enemy morale at its peak!" },
	{ "ShikiNotice.Saikocho.Title.Mikata", "味方の士気は最高潮！", "Allied morale at its peak!" },
	{ "ShikiNotice.Kawarazu.Title.Teki", "敵の士気は低いまま", "Enemy morale stays low" },
	{ "ShikiNotice.Kawarazu.Title.Mikata", "味方の士気は低いまま", "Allied morale stays low" },
	{ "SeiatsuNotice.Title", "拠点制圧", "Base Captured" },
	{ "SeiatsuNotice.TitleCount", "拠点制圧 ×{count}", "Base Captured ×{count}" },
	{ "SeiatsuNotice.Detail", "{kyoten}を制圧した", "Captured {kyoten}" },
	{ "SeiatsuNotice.DetailNi", "{kyoten1}・{kyoten2}を制圧した", "{kyoten1} +1" },
	{
		"SeiatsuNotice.DetailHoka",
		"{kyoten1}・{kyoten2}ほか{count}か所を制圧した",
		"{kyoten1} +{others}",
	},
	-- 知らせの帯（1 行。ShiraseObi）の、制圧の文と、名前と添える文をつなぐ文、帯に入らない時の短い危機の文
	{ "SeiatsuNotice.Obi", "{kyoten}を制圧！", "Captured {kyoten}!" },
	{ "SeiatsuNotice.ObiNi", "{kyoten1}・{kyoten2}を制圧！", "Captured {kyoten1}, {kyoten2}!" },
	{
		"SeiatsuNotice.ObiHoka",
		"{kyoten1}・{kyoten2}ほか{count}か所を制圧！",
		"Captured {kyoten1}, {kyoten2} +{count}!",
	},
	{ "ShiraseObi.Tsunagi", "{na}　{bun}", "{na} - {bun}" },
	{ "KyotenKiki.Tan", "{kyoten}が危ない！", "{kyoten} in danger!" },
	{ "KyotenKiki.Title", "{kyoten}が危ない！ 救援を", "{kyoten} is in danger! Send help" },
	{
		"KyotenKiki.TitleMatome",
		"{kyoten1}・{kyoten2}が危ない！ 救援を",
		"{kyoten1} and {kyoten2} are in danger! Send help",
	},
	{ "KyotenKiki.TitleOoi", "{kyoten}が危ない！ 救援を", "{kyoten} are in danger! Send help" },
	-- 段の表の狙撃（#405）が味方の将を狙い始めた時の知らせ（#478。狙撃の行の欄 shirase で選ぶ。Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE）
	{ "Tobidogu.Sogeki.Ukero", "射線に入って受けろ！", "Step into the line!" },
	-- 段階の目標の指示（伊賀2「伊賀の城 炎上」。#418）。キーは `Serifu.` + 台詞 ID（Serifu.keyOf。伊賀1 の Serifu.MokuhyoAun と
	-- 同じ形）で、サーバーは今までどおり Serifu.fugoOf の符号を目標の文の Attribute に書く。日本語の元は Serifu.luau の
	-- DankaiIga2Shin* の文（1 文字でも違えば MojiHyoIga2.spec が落ちる）。英語は、上の目標の行の GothamBold 18px
	-- （「◆ 」込み）で 280px 以内（いちばん狭い 560×320 でも 1 行。#479。見張りは MokuhyoGyoEigo.spec。docs/i18n/hud.md の
	-- 「段階の目標（伊賀2）」）。伊賀3・伊賀4 の段の指示も同じ決まり
	{
		"Serifu.DankaiIga2ShinShurai",
		"味方拠点の咲耶と狐白を撃破せよ！",
		"Defeat Sakuya and Kohaku!",
	},
	{ "Serifu.DankaiIga2ShinYonban", "四の砦を落とせ！", "Capture Fort 4!" },
	{ "Serifu.DankaiIga2ShinGoban", "二の門を抜けて五の砦へ進め！", "Go through Gate 2 to Fort 5!" },
	{
		"Serifu.DankaiIga2ShinGobanGekiha",
		"五の砦の岩爺と上忍2人を撃破し、結を救え！",
		"Defeat Ganzi & co. Save Yui!",
	},
	{
		"Serifu.DankaiIga2ShinNanaban",
		"三の門を抜けて七の砦へ進め！",
		"Go through Gate 3 to Fort 7!",
	},
	{
		"Serifu.DankaiIga2ShinNanabanGekiha",
		"岩爺・咲耶・狐白を撃破せよ！",
		"Defeat Ganzi, Sakuya, Kohaku!",
	},
	{
		"Serifu.DankaiIga2ShinKyushutsu",
		"九の砦と十の砦を落とし、紫苑と餡音を救え！",
		"Forts 9, 10: free Shion, Anne!",
	},
	{ "Serifu.DankaiIga2ShinWana", "最後の門を抜けて脱出せよ！", "Escape through the last gate!" },
	{ "Serifu.DankaiIga2ShinWanaGekiha", "岩爺 3 人をすべて撃破せよ！", "Defeat all 3 Ganzi!" },
	{
		"Serifu.DankaiIga2ShinDasshutsu",
		"六の門を抜けて脱出地点へ急げ！",
		"Gate 6 to the Escape Point!",
	},
	-- 策の段の見返りの 1 行（#474。Dankai.luau の段の欄 mikaeri。目標の行の下に小さく出す）。伊賀4 の策 5 つ。英語は
	-- GothamBold 18px で 280px 以内（MojiHyoIga4.spec）。灯と祈りは段の効果に合わせた（雨は最後の祈りの成功の効果で、灯を
	-- 守り切ると祈りへ進む）
	{
		"Dankai.Iga4Monomi.Mikaeri",
		"落とせば: 祭壇へ来る鉄砲隊が 1 つ減る",
		"If taken: fewer guns at the altar",
	},
	{
		"Dankai.Iga4Yodo.Mikaeri",
		"落とせば: 尾根の鉄砲が祭壇へ向かない",
		"If taken: no ridge guns at altar",
	},
	{
		"Dankai.Iga4Kayaku.Mikaeri",
		"落とせば: 鉄砲の込め直しが遅くなる",
		"If taken: guns reload slower",
	},
	{ "Dankai.Iga4Tomoshibi.Mikaeri", "守れば: 雨乞いの祈りが始まる", "If held: the rain prayer begins" },
	{ "Dankai.Iga4Inori.Mikaeri", "守れば: 雨で鉄砲が止まる", "If held: rain stops their guns" },
	-- 策の成否の札（#472。Dankai.luau の段の欄 sakuFuda、組むのは SakuFuda.luau）。見出しは「{策の名} 成功／失敗」、下の 1 行は
	-- 変わったこと（見返りの 1 行 Mikaeri と同じ中身。失敗は表の冒頭の「策の成功と失敗」の失敗の欄）。文は 14px で 260px 以内
	-- （SakuFuda.spec）。四方の灯は失敗しない段なので失敗の行が無い
	{ "Dankai.Saku.Seiko", "{saku} 成功", "{saku}: Success" },
	{ "Dankai.Saku.Shippai", "{saku} 失敗", "{saku}: Failed" },
	{ "Dankai.Iga4Monomi.Saku", "物見", "Lookouts" },
	{ "Dankai.Iga4Monomi.SakuSeiko", "祭壇へ来る鉄砲隊が 1 つ減る", "Fewer guns at the altar" },
	{
		"Dankai.Iga4Monomi.SakuShippai",
		"雨乞いがばれ、祭壇へ鉄砲隊が来る",
		"Ritual spotted: guns head to altar",
	},
	{ "Dankai.Iga4Yodo.Saku", "陽動", "Diversion" },
	{ "Dankai.Iga4Yodo.SakuSeiko", "尾根の鉄砲が祭壇へ向かない", "No ridge guns at the altar" },
	{ "Dankai.Iga4Yodo.SakuShippai", "尾根の鉄砲隊が祭壇へ来る", "Ridge guns head to the altar" },
	{ "Dankai.Iga4Kayaku.Saku", "火薬蔵攻め", "Powder Raid" },
	{ "Dankai.Iga4Kayaku.SakuSeiko", "鉄砲の込め直しが遅くなる", "Their guns reload slower" },
	{ "Dankai.Iga4Kayaku.SakuShippai", "灯を守る時が長くなる", "Lamps take longer to guard" },
	{ "Dankai.Iga4Tomoshibi.Saku", "四方の灯", "Altar Lamps" },
	{ "Dankai.Iga4Tomoshibi.SakuSeiko", "雨乞いの祈りが始まる", "The rain prayer begins" },
	{ "Dankai.Iga4Inori.Saku", "最後の祈り", "Final Prayer" },
	{ "Dankai.Iga4Inori.SakuSeiko", "雨で鉄砲が止まる", "Rain stops their guns" },
	{ "Dankai.Iga4Inori.SakuShippai", "雨は来ず、鉄砲が三段撃ちに", "No rain: three-rank volleys" },
	-- 段階の目標の指示（伊賀4「雑賀の山の決戦」の 1〜8 段。#416）。形は上の伊賀2 と同じ。日本語の元は Serifu.luau の
	-- DankaiIga4*（1 文字でも違えば MojiHyoIga4.spec が落ちる）。場所と人の名前は MojiHyoNames の英語にそろえ、英語は
	-- 知らせの並びの見出し（1 行）に 14px で入る長さ（docs/i18n/hud.md の「段階の目標（伊賀4）」）
	{ "Serifu.DankaiIga4Chakujin", "関の陣を落とせ！", "Capture the Barrier Camp!" },
	{
		"Serifu.DankaiIga4Monomi",
		"祭壇を見張る物見を 3 つ落とせ！",
		"Take the 3 altar lookouts!",
	},
	{ "Serifu.DankaiIga4Yodo", "西の尾根口を取れ！", "Capture the Ridge Mouth!" },
	{ "Serifu.DankaiIga4Kayaku", "火薬蔵を 2 つ落とせ！", "Capture 2 Powder Stores!" },
	{ "Serifu.DankaiIga4Tomoshibi", "祭壇の灯を 1 つ守り切れ！", "Protect 1 Altar Lamp!" },
	{ "Serifu.DankaiIga4Inori", "鉄砲隊から岩爺を守れ！", "Shield Ganzi from the gunners!" },
	{ "Serifu.DankaiIga4Uchu", "平野の柵を 3 つ破れ！", "Break 3 Fences on the plain!" },
	{
		"Serifu.DankaiIga4Yamazeme",
		"尾根の砦と東の麓を落とせ！",
		"Take Ridge Fort, East Foothill!",
	},
	{ "Serifu.DankaiIga4Benten", "中の柵の弁天を倒せ！", "Defeat Benten at Center Fence!" },
	{ "Serifu.DankaiIga4Chufuku", "本山の鉄砲櫓を落とせ！", "Take Main Peak Gun Tower!" },
	-- 段階の目標の指示（伊賀4 の 9 段・追撃・10 段。#415）。形は上と同じ。開発の仮の文。絵巻蔵は拠点の名前の英語
	-- （Kyoten.Iga4.Emakigura.Name）にそろえた（#416。前は Scroll Vault）
	{
		"Serifu.Iga4Dan9Mokuhyo",
		"絵巻蔵へ急げ！ 狐白を止めろ！",
		"Scroll Storehouse: stop Kohaku!",
	},
	{ "Serifu.Iga4TsuigekiMokuhyo", "狐白を追え！", "Chase Kohaku!" },
	{ "Serifu.Iga4Dan10Mokuhyo", "孫市を討て！", "Defeat Magoichi!" },
	-- 段階の目標の指示（伊賀3「甲賀の城 総攻め」。#420）。形は伊賀2 と同じ。開発の仮の文。場所と人の名前は名前の表の英語。
	-- 奥曲輪は Rear Bailey と短くした（見張りは MojiHyoIga3.spec）
	{ "Serifu.DankaiKoga1Kyuen", "谷口の陣を落とせ！", "Capture the Valley Camp!" },
	{
		"Serifu.DankaiKoga1Kakomi",
		"砦前の陣を落とし、門を開けろ！",
		"Take the Fort Gate Camp!",
	},
	{ "Serifu.DankaiKoga1Goryu", "咲耶のもとへ急げ！", "Hurry to Sakuya!" },
	{ "Serifu.DankaiKoga1Kecchaku", "狐白を撃破せよ！", "Defeat Kohaku!" },
	{ "Serifu.DankaiKoga2Toka", "橋を渡り、向こう岸の陣を落とせ！", "Cross and take the far camp!" },
	{ "Serifu.DankaiKoga2Tsuigeki", "敵の本陣の将を撃破せよ！", "Defeat the enemy camp's leader!" },
	{
		"Serifu.DankaiKoga2Kyushutsu",
		"囲まれた味方を救い、陣へ退かせろ！",
		"Rescue the surrounded squads!",
	},
	{ "Serifu.DankaiKoga2Goryu", "岩爺の待つ陣へ戻れ！", "Return to Ganzi's camp!" },
	{
		"Serifu.DankaiKoga2Funamachi",
		"船が来るまで、味方を守り抜け！",
		"Protect allies until the boat!",
	},
	{
		"Serifu.DankaiKoga2Funamachi2",
		"船が来るまで、味方を守り抜け！",
		"Protect allies until the boat!",
	},
	{
		"Serifu.DankaiKoga2Funamachi3",
		"咲耶と狐白を引きつけ、味方を守れ！",
		"Draw Sakuya and Kohaku away!",
	},
	{
		"Serifu.DankaiKoga2Seki1",
		"関を抜け、川辺の陣を落とせ！",
		"Take the Riverside Camp!",
	},
	{
		"Serifu.DankaiKoga2Seki2",
		"将を退け、岩間の陣を落とせ！",
		"Rout Rock Gap and its leader!",
	},
	{
		"Serifu.DankaiKoga2Seki3",
		"将を退け、渡し場の陣を落とせ！",
		"Rout the Ferry and its leader!",
	},
	{ "Serifu.DankaiKoga2Jousen", "船に乗り込め！", "Get on the boat!" },
	{ "Serifu.DankaiKoga3SotoJin", "城の外の陣を落とせ！", "Take the camps outside!" },
	{
		"Serifu.DankaiKoga3Shinobi",
		"忍び込んで、三つの門を開けろ！",
		"Sneak in and open three gates!",
	},
	{ "Serifu.DankaiKoga3Sannomaru", "三つの砦を落とせ！", "Take the three forts!" },
	{ "Serifu.DankaiKoga3Kakei", "城に火をかけろ！", "Set the castle on fire!" },
	{ "Serifu.DankaiKoga3Ninomaru", "奥の門を開け！", "Open the inner gate!" },
	{ "Serifu.DankaiKoga3Honmaru", "本丸へ攻め込め！", "Storm the inner keep!" },
	{ "Serifu.DankaiKoga3Rei", "令を倒せ！", "Defeat Rei!" },
	{ "Serifu.DankaiIga3Kaisen", "前線の陣を落とせ！", "Capture the Forward Camp!" },
	{
		"Serifu.DankaiIga3Kishu",
		"西の竹林の於兎と東の沢の宇迦を撃破せよ！",
		"Defeat Oto and Uka!",
	},
	{ "Serifu.DankaiIga3Kojo", "攻城兵器を守り切れ！", "Protect the siege weapons!" },
	{
		"Serifu.DankaiIga3Sannomaru",
		"西曲輪・大手曲輪・東曲輪を落とせ！",
		"Capture the 3 Baileys!",
	},
	{ "Serifu.DankaiIga3Okukuruwa", "奥曲輪を落とせ！", "Capture the Rear Bailey!" },
	{ "Serifu.DankaiIga3Monban", "二の丸門のイズナを撃破せよ！", "Defeat Izuna at the gate!" },
	{ "Serifu.DankaiIga3Ninomaru", "二の丸の拠点を 2 つ落とせ！", "Capture 2 baileys!" },
	{ "Serifu.DankaiIga3Honmaru", "本丸の岩爺を撃破せよ！", "Defeat Ganzi in the Inner Bailey!" },
	-- 兵器が手前の拠点を待つ間、段の目標の文と差し替える指示（#300。Heiki.torikaeseFugoOf。#420）。kyoten は拠点の名前の符号。
	-- 英語の 2 つの行は名前を並べると一番狭い画面の見出しに入らない（14px で約 250〜330px）ので、名前を書かない（対象は目標の光と
	-- ミニマップの輪で示す。Moji.spec の KOTONARU）
	{ "Heiki.Torikaese.Hitotsu", "{kyoten}を取り返せ！", "Retake {kyoten}!" },
	{ "Heiki.Torikaese.Futatsu", "{kyoten1}・{kyoten2}を取り返せ！", "Retake both bases!" },
	{ "Heiki.Torikaese.Matome", "拠点を取り返せ！", "Retake the bases!" },
	{ "Heiki.Otose.Hitotsu", "{kyoten}を落とせ！", "Capture {kyoten}!" },
	{ "Heiki.Otose.Futatsu", "{kyoten1}・{kyoten2}を落とせ！", "Capture both bases!" },
	{ "Heiki.Otose.Matome", "拠点を落とせ！", "Capture the bases!" },
	-- 守る兵器の名前（Heiki.nameFugoOf・nameOf。キーは「Heiki.<ステージ>.<兵器 ID>.Name」。#420）。頭上の帯・危機の札の {kyoten}・
	-- ミニマップの「護衛 → {名前}」に出る。日本語は Heiki.luau の表の name と同じ。衝車は短い Ram。
	-- ミニマップの 2 行目（内側 184px）に下限の 11px で入る長さにする
	{ "Heiki.Iga3.Tosekiki.Name", "投石機", "Catapult" },
	{ "Heiki.Iga3.Shosha.Name", "衝車", "Ram" },
	{ "Heiki.Iga3.Hiyadai.Name", "火矢台", "Arrow Rack" },
	{ "Heiki.Iga4.TomoshibiKita.Name", "北の灯", "North Lamp" },
	{ "Heiki.Iga4.TomoshibiHigashi.Name", "東の灯", "East Lamp" },
	{ "Heiki.Iga4.TomoshibiMinami.Name", "南の灯", "South Lamp" },
	{ "Heiki.Iga4.TomoshibiNishi.Name", "西の灯", "West Lamp" },
	-- 隊の到着の段で、目標の行の右に出すまだ着いていない隊の数（Dankai.nokoriTaiFugoOf。#657）
	{ "Dankai.NokoriTai", "あと {kazu} 隊", "{kazu} left" },
	-- 守る兵器の頭上の帯の 2 行目（Heiki.nokoriFugoOf）
	{ "Heiki.Nokori.Mamoru", "あと {seconds} 秒", "{seconds}s left" },
	{ "Heiki.Nokori.Kowasareta", "再設置まで {seconds} 秒", "Redeploy in {seconds}s" },
	{ "Heiki.Nokori.Hataraita", "作動", "Activated" },
	-- 敵の罠の名前（Wana.nameFugoOf。キーは「Wana.<ステージ>.<罠 ID>.Name」。#420）と、置物の札。名前は罠の秘計の知らせの
	-- {user} にも出る。日本語は Wana.luau の表の name と同じ
	{ "Wana.Iga4.KayakuTaru.Name", "火薬樽", "Powder Kegs" },
	{ "Wana.Iga4.NoroiKugi.Name", "呪いの釘", "Cursed Nail" },
	{ "Wana.Iga4.Rakuseki.Name", "落石", "Rockfall" },
	{ "Wana.Fuda.Taikyu", "{name} {taikyu}", "{name} {taikyu}" },
	-- ミニマップの部隊の詳細（ButaiJotai）。部隊の表示名
	{ "Minimap.Shosai.ButaiName.Fukuhei", "伏兵部隊", "Ambush Unit" },
	{ "Minimap.Shosai.ButaiName.Shubi", "{kyoten}の守備", "{kyoten} Garrison" },
	{ "Minimap.Shosai.ButaiName.Zoen", "{jonin}の増援", "{jonin}'s Reinforcements" },
	{ "Minimap.Shosai.ButaiName.Goei", "{jonin}の隊", "{jonin}'s Unit" },
	-- 名前の行の札
	{ "Minimap.Shosai.Fuda.Kusen", "苦戦", "At risk" },
	{ "Minimap.Shosai.Fuda.Owari", "交戦終了", "Ended" },
	{ "Minimap.Shosai.Fuda.Gundan.Kikan", "帰還", "Returning" },
	{ "Minimap.Shosai.Fuda.Gundan.KikanFuno", "帰還不能", "Cut off" },
	{ "Minimap.Shosai.Fuda.Gundan.Saihen", "再編中", "Regrouping" },
	{ "Minimap.Shosai.Fuda.Gundan.Bobi", "防備", "Defending" },
	{ "Minimap.Shosai.Fuda.Gundan.Totsugeki", "突撃", "Charging" },
	{ "Minimap.Shosai.Fuda.Gundan.SaihenChudan", "再編中断", "Disrupted" },
	{ "Minimap.Shosai.Fuda.Gundan.Saikimachi", "退避中", "Withdrawn" },
	{ "Minimap.Shosai.Fuda.Gundan.Taijo", "退場", "Out" },
	-- 2行目（状態と、行き先・交戦の相手・理由）
	{ "Minimap.Shosai.Jotai.Kosen", "交戦 vs {aite}", "vs {aite}" },
	{ "Minimap.Shosai.Jotai.AiteFallback", "敵の部隊", "enemy unit" },
	{ "Minimap.Shosai.Jotai.Shingun", "進軍", "Advancing" },
	{ "Minimap.Shosai.Jotai.ShingunTo", "進軍 → {ikisaki}", "Advancing → {ikisaki}" },
	{ "Minimap.Shosai.Jotai.Geigeki", "迎撃 → {ikisaki}", "Intercepting → {ikisaki}" },
	{ "Minimap.Shosai.Jotai.IdouTo", "{riyu} → {mokuhyo}", "{riyu} → {mokuhyo}" },
	{ "Minimap.Shosai.Jotai.Taiki", "待機", "Holding" },
	{ "Minimap.Shosai.Jotai.TaikiRiyu", "待機（{riyu}）", "Holding ({riyu})" },
	{ "Minimap.Shosai.Jotai.ShubiAt", "守備（{kyoten}）", "Garrisoning {kyoten}" },
	{ "Minimap.Shosai.Jotai.Bobi", "防備", "Defending" },
	{ "Minimap.Shosai.Jotai.BobiAt", "防備（{ikisaki}）", "Defending {ikisaki}" },
	{ "Minimap.Shosai.Jotai.Chohatsu", "挑発に乗った", "Lured by Taunt" },
	{ "Minimap.Shosai.Jotai.Saihen", "再編中", "Regrouping" },
	{ "Minimap.Shosai.Jotai.SaihenAt", "再編中（{saki}）", "Regrouping at {saki}" },
	{ "Minimap.Shosai.Jotai.SaihenIdou", "再編", "Regroup" },
	{ "Minimap.Shosai.Jotai.SaihenIdouTo", "再編 → {saki}", "Regroup → {saki}" },
	{ "Minimap.Shosai.Jotai.ChudanTo", "{riyu} → {saki}", "{riyu} → {saki}" },
	{ "Minimap.Shosai.Jotai.ChudanMachi", "{riyu}・{machi}", "{riyu} / {machi}" },
	{ "Minimap.Shosai.Jotai.SaishutsugekiMachi", "再出撃待ち", "Awaiting respawn" },
	{ "Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu", "再出撃待ち（{riyu}）", "Respawn wait ({riyu})" },
	{ "Minimap.Shosai.Jotai.SaishutsugekiFuka", "再出撃不可", "Can't respawn" },
	-- 再編中断の理由と、軍団の待つ理由
	{ "Minimap.Shosai.Chudan.Soshitsu", "拠点喪失", "Base lost" },
	{ "Minimap.Shosai.Chudan.Koritsu", "孤立", "Isolated" },
	{ "Minimap.Shosai.Chudan.Kiken", "危険", "Danger" },
	{ "Minimap.Shosai.Chudan.NoRoute", "経路なし", "No route" },
	{ "Minimap.Shosai.GundanRiyu.NoCandidate", "行き先なし", "nowhere to go" },
	{ "Minimap.Shosai.GundanRiyu.Kiken", "行き先が危険", "danger ahead" },
	{ "Minimap.Shosai.GundanRiyu.NoRoute", "帰り道なし", "no way back" },
	{ "Minimap.Shosai.GundanRiyu.NoYobihei", "予備兵なし", "no reserves" },
	-- 動く理由と待つ理由
	{ "Minimap.Shosai.Idou.Koryaku", "攻略", "Attacking" },
	{ "Minimap.Shosai.Idou.Kyuen", "救援", "Relieving" },
	{ "Minimap.Shosai.Idou.Kikan", "帰還", "Returning" },
	{ "Minimap.Shosai.Idou.Saisetsuzoku", "再接続", "Relinking" },
	{ "Minimap.Shosai.Idou.Tettai", "撤退", "Retreating" },
	{ "Minimap.Shosai.Idou.Toppa", "突破", "Breakout" },
	{ "Minimap.Shosai.Idou.Gouryu", "合流", "Joining" },
	{ "Minimap.Shosai.Idou.Dakkai", "奪回", "Recapturing" },
	{ "Minimap.Shosai.Idou.Goei", "護衛", "Escorting" },
	{ "Minimap.Shosai.Taiki.Shubi", "守備", "Garrisoning" },
	{ "Minimap.Shosai.Taiki.Junban", "交戦の順番待ち", "Waiting to engage" },
	{ "Minimap.Shosai.Taiki.Senpuku", "潜伏中", "In hiding" },
	{ "Minimap.Shosai.Taiki.Senryoku", "戦力不足", "too few troops" },
	{ "Minimap.Shosai.Taiki.KeiroNashi", "帰り道なし", "no way back" },
	{ "Minimap.Shosai.Taiki.Kiken", "行き先が危険", "danger ahead" },
	{ "Minimap.Shosai.Taiki.Teishi", "停止中", "Halted" },
	{ "Minimap.Shosai.Taiki.Erabinaoshi", "選び直し中", "Rerouting" },
	-- 3行目
	{ "Minimap.Shosai.Heiryoku", "兵力 {heiryoku}", "Troops {heiryoku}" },
	{ "Minimap.Shosai.Heisu.ButaiNashi", "部隊なし", "No unit" },
	{ "Minimap.Shosai.Shiki.Plain", "士気 {shiki}", "Morale {shiki}" },
	-- ミニマップの字（拠点の印の字と方角）
	{ "Minimap.Honjin", "本", "M" },
	{ "Minimap.Hyoroko", "糧", "G" },
	{ "Minimap.Koritsu", "孤", "I" },
	-- 名札（拠点・秘計の地点）と、中にいる拠点の固定札
	{ "Label.Kyoten.Detail", "{gun} {midashi} {taikyu}/{taikyuMax}", "{gun} {midashi} {taikyu}/{taikyuMax}" },
	{
		"Label.Kyoten.DetailKoritsu",
		"{gun} {midashi} {taikyu}/{taikyuMax} {koritsu}",
		"{gun} {midashi} {taikyu}/{taikyuMax} {koritsu}",
	},
	{ "Label.Kyoten.Taikyu", "耐久", "Durability" },
	{ "Label.Rakuseki.Title", "落石地点", "Rockfall Point" },
	{ "Label.Rakuseki.Detail", "道を塞ぎ、敵の兵站を切る", "Cuts enemy supply" },
	{ "Label.Daikakei.Title", "大火計地域", "Great Fire Area" },
	{ "Label.Daikakei.Detail", "大火計で中の敵を焼ける", "Burns enemies inside" },
	{ "KoteiFuda.Gun.Mikatagun", "味方軍", "Allied" },
	{ "KoteiFuda.Gun.Tekigun", "敵軍", "Enemy" },
	{ "KoteiFuda.Jotai.Koritsu", "孤立", "Isolated" },
	{ "KoteiFuda.Jotai.Tojita", "閉", "Closed" },
	{ "KoteiFuda.Midashi", "{gun} {midashi}", "{gun} {midashi}" },
	{ "KoteiFuda.CompactDetail", "{midashi} {suuji}", "{gun} {suuji}" },
	-- サーバーが作る戦場の札（MojiFuda）
	{ "Senjo.Hyoroko", "兵糧庫", "Granary" },
	{ "Senjo.Doyo", "動揺", "Shaken" },
}

return gyo
