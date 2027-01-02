--!strict
-- 台詞の文と、会話窓・戦闘中の台詞の時間の計算と、戦闘中の台詞の順番待ちの扱い。Roblox の API は使わない。
--
-- - 戦闘中の台詞は Remotes.PlaySerifu で台詞 ID を送り、クライアントがこの表から文を引く（開始の会話を戦闘の画面で流す
--   出撃 #87 の行だけは、KaishiKaiwa.luau の textOf がイベントシーンの台本から引く）
-- - 物語の行（isMonogatari。開始の会話のシーンの行と、下の monogatariIds の行）は、待ちが重なっても早送りしない
--   （battleTime の3つ目の引数。#125 の PM判断 2026-11-10「開始・物語の必須行を混雑だけで早送りせず」）
-- - 戦闘中の台詞は、戦闘のフェーズを離れたら出している1本も順番待ちも捨て、リザルト・ロビー・終了のイベントシーンへ
--   持ち越さない（leftBattle・discard。#125 の PM判断 2026-10-29 朝）。会話窓の台詞はこの順番待ちを通らない
-- - 話者（キャラクター ID）と表情は台詞とは別に送る。同じ文を別の表情で出せる
-- - 話者の名前（speakerNameOf）は、話者が今の戦場の上忍か首領なら、上忍のデータの名前（名札・ミニマップの詳細と同じ
--   「敵首領」「味方首領 ハヤテ」。#119 の PM判断 10/21 21:18）、それ以外はキャラクターの表示名。サーバーが決めて、
--   名前の符号（speakerFugoOf。Moji.fugo）で送り、クライアントが今の言語の名前に組む（#393）。英語の画面では、首領の
--   話者の欄は名前だけ（「Hayate」。Characters.washaFugoOf。#393 の PM判断 2026-12-08）
-- - 画面に出す文は hyojiOf が今の言語の表（MojiHyoSerifu。キーは keyOf の `Serifu.` + 台詞 ID）から引く（#393）。表に行の
--   無い台詞（英訳がまだ無い行）は、どの言語でもこの表の日本語のまま出る。言語で分けるのは出す文だけで、台詞の時間
--   （lineTime・battleTime）・順番待ち・照合は、どの言語でもこの表の日本語の文（textOf）で決める（サーバーと全員の
--   進行をそろえる。枠に収まらず分けた文の部分ごとの秒だけは、出した文の長さで決まる。KaiwaBunkatsu.jikanOf）
-- - 戦況に合わせて出す台詞（戦況の台詞）の、きっかけ・話者・表情は SenkyoSerifu.luau の表に台詞 ID で置く
-- - 送りの速さと表示時間は Config.luau の Serifu 節にある。見せておく時間の値の組（Config.SerifuJikan）は、窓口の
--   SetSerifuJikan が workspace の Attribute（JIKAN_ATTRIBUTE）に書いた名前で、延ばす前の値（Mae）に替えて読み比べられる
--   （kirikae。サーバーは窓口が、クライアントは SerifuController が Attribute を読んで呼ぶ）

local Characters = require("./Characters")
local Config = require("./Config")
local Moji = require("./Moji")

local Serifu = {}

local definitions: { [string]: string } = {
	-- 試験用の台詞。窓口の PlaySerifu で表示を確かめる
	ShikenTsujo = "戦の手を止めずに、この台詞を読めるか確かめる。",
	ShikenTanshuku = "参る！",
	ShikenNagai = "長い台詞が枠からはみ出さずに折り返されるか確かめるための台詞。峠を越えてきた風魔の先陣は、すでに門前の近くまで迫っている。持ちこたえろ。",

	-- 再起できない敵将の最終撃破（討ち取り）で、撃破したプレイヤーのキャラクターが言う（#138 の PM判断 2026-10-23 20:10。
	-- 本人指定の文。出すのはサーバーの UchitoriService。文字の表示だけで、音声はまだ無い）
	Uchitori = "敵将、討ち取った！！",

	-- 倒せない強敵（#249）が倒せるようになった時の一言（#309。Dankai.luau の段の表の kyoteki の taoseru に、話者と表情を
	-- 添えて書く。ステージを問わない汎用の行。開発の仮の文で、ステージの行に替えてよい）
	KyotekiTaoseru = "奴の守りが解けた！ 今なら倒せるぞ！",

	-- 雨が降り出して鉄砲が撃てなくなった時に、鉄砲隊の将（鉄砲頭）が言う（#404。Config.luau の Tobidogu 節の鉄砲の行の
	-- AmeSerifu。出すのはサーバーの TobidoguService）。#416 の本文の「火縄が…！」。隊ごとに出るので物語の行でない
	TobidoguHinawa = "火縄が…！ ええい、刀を抜け！",

	-- 決着の締め台詞（#126 の PM判断 2026-11-05 21:24。表は Ketchaku.luau。文は開発の仮で、本人の確定ではない）。
	-- 敵本陣の陥落・アトザの撃破・味方本陣の陥落・ハヤテの撃破は、本人の台本（#184）の終了のイベントシーンで言う
	KetchakuAtozaShori = "ここまでだな、伊賀の忍。風魔の勝ちだ！",
	KetchakuAtozaJikan = "時は尽きた。この戦、風魔の勝ちだ！",

	-- 試験用ステージの戦況の台詞（SenkyoSerifu.luau の Test）。どのきっかけで出たかが分かる文にする
	ShikenKaishi = "試験の戦を始める。戦況の台詞を確かめるぞ。",
	ShikenSeiatsuTeki = "拠点を風魔に奪われた。取り返せ。",
	ShikenSeiatsuMikata = "風魔の拠点を奪ったぞ。",
	ShikenRakuseki = "落石で道を塞いでやった。",
	ShikenKoritsu = "兵站線が切れて、拠点が孤立した。救え。",
	ShikenSekkinNishi = "西の拠点はもらった！",
	ShikenTaikyuNishi = "西の拠点の耐久が半分を切った…。",
	ShikenOshi = "上忍3の部隊が交戦で押されている。助けに行け。",
	ShikenGekihaTeki = "風魔の上忍を初めて退けたか。見事だ。",
	ShikenSaigo = "上忍1が最終離脱した。もう戻れまい。",
	ShikenShutsugen = "来たか。試験の首領が相手をしてやる！",
	ShikenShuryoHanbun = "首領の体力が半分を切ったか…。",
	ShikenKishinka = "修羅化の力、見せてやる！",
	ShikenKishu = "伏兵、今だ。奇襲せよ。",
	ShikenSekkinHonjin = "本陣に敵が迫っている！",
	ShikenHayateHanbun = "体力が半分を切った…。",
	ShikenNokori10 = "残りは10分だ。",
	ShikenNokori5 = "残りは5分だ。急げ！",
	ShikenHeiryoku = "兵力が残り1になった。無理はするな。",
	ShikenGekihaJin = "刃が敵の上忍を初めて倒した。",
	ShikenGekihaTorika = "酉花が敵の上忍を初めて倒しました。",
	ShikenGekihaSekishusai = "石舟斎が敵の上忍を初めて倒した。",
	ShikenGekihaKanaOni = "金鬼が敵の上忍を初めて倒したぞ。",

	-- 伊賀第1ステージの戦闘中の台詞（#184。本人の台本。docs/story/iga-1.md の同じ ID の行と SenkyoSerifu.spec で照合する）。
	-- B12・B13 は倒れた本人の最終離脱（TaihiSerifu.luau）、ほかのきっかけは SenkyoSerifu.luau の Iga1
	Iga1B12 = "兄者、すまねえ…！",
	Iga1B13 = "この目から逃れるとは…。アウン様、どうかご無事で",
	Iga1B25 = "来やがったな、伊賀の忍！ 絵巻はどこだ！",
	Iga1B26 = "…盗人の目ではない...か。だが、アウン様の命は解かれていない",
	Iga1B27 = "赤い瞳を見るな！ 瞳術だ！",
	Iga1B28 = "アウンを退けたか。あの深手なら、もう戻れまい",
	Iga1B31 = "噂ひとつで兵を動かしおって…。無事でいろよ、アウン",
	Iga1B32 = "引け、アウン！ 絵巻より、お前と兵の命だ！",
	Iga1B33 = "アウンは深手か…。生きているなら、それでいい",
	Iga1B34 = "伊賀の忍よ、弟の傷の分は返してもらうぞ",
	Iga1B35 = "風魔の首領アトザが今さら…。この戦、アトザの命ではなかったのか",
	Iga1B41 = "門前まで来られたか！ ここを抜かれたら里だぞ！",
	Iga1B42 = "見えたぞ、伊賀の門だ！ まとめて叩き割ってやる！",
	-- 伊賀第1ステージの目標の指示（#184 の PM判断 2026-11-11。本人の確定原稿の「〜を撃破せよ！」）。台詞の枠には出さず、
	-- 音とミニマップの丸い強調と一緒に知らせの並びへ出す（表と出し方は Mokuhyo.luau）
	MokuhyoAun = "アウンを撃破せよ！",
	MokuhyoAtoza = "アトザを撃破せよ！",
	-- 伊賀2 の新しい配置の灰箱の段階の目標（#159 の PM判断 2026-11-20。Dankai.luau の Iga2Shin。仮の文）
	DankaiIga2ShinShurai = "味方拠点の咲耶と狐白を撃破せよ！",
	-- 4 人を別々の拠点に散らした後の文（#199 の本人の依頼 2026-11-27。仮の文）
	DankaiIga2ShinYonban = "四の砦を落とせ！",
	DankaiIga2ShinGoban = "二の門を抜けて五の砦へ進め！",
	DankaiIga2ShinGobanGekiha = "五の砦の岩爺と上忍2人を撃破し、結を救え！",
	DankaiIga2ShinNanaban = "三の門を抜けて七の砦へ進め！",
	DankaiIga2ShinNanabanGekiha = "岩爺・咲耶・狐白を撃破せよ！",
	DankaiIga2ShinKyushutsu = "九の砦と十の砦を落とし、紫苑と餡音を救え！",
	-- 終盤の延長（2026-11-27）。罠の番の間は罠を明かさない。岩爺 3 人を倒すまでは撃破、倒した後は脱出（#202 の本文
	-- 2026-11-28。仮の文。残りの人数は、目標の光とミニマップの輪で示す）
	DankaiIga2ShinWana = "最後の門を抜けて脱出せよ！",
	DankaiIga2ShinWanaGekiha = "岩爺 3 人をすべて撃破せよ！",
	DankaiIga2ShinDasshutsu = "六の門を抜けて脱出地点へ急げ！",
	-- 甲賀1「消えた咲耶」の段階の目標（#586。親 #585 の段の表の文）
	DankaiKoga1Kyuen = "谷口の陣を落とせ！",
	DankaiKoga1Kakomi = "砦前の陣を落とし、門を開けろ！",
	DankaiKoga1Goryu = "咲耶のもとへ急げ！",
	DankaiKoga1Kecchaku = "狐白を撃破せよ！",
	-- 甲賀2「岩爺の追撃」の段の目標（#656 の本文の文。船待ちの 3 段と関の 3 段は #678）。関の将は名乗らない（表示は「？？？」）ので、
	-- 名を出さない
	DankaiKoga3SotoJin = "城の外の陣を落とせ！",
	DankaiKoga3Shinobi = "抜け穴から忍び込んで、門を開けろ！",
	DankaiKoga3Sannomaru = "砦を攻め落とせ！",
	DankaiKoga3Kakei = "城に火をかけろ！",
	DankaiKoga3Ninomaru = "奥の門を開け！",
	DankaiKoga3Honmaru = "本丸へ攻め込め！",
	DankaiKoga3Rei = "令を倒せ！",
	DankaiKoga2Toka = "橋を渡り、向こう岸の陣を落とせ！",
	DankaiKoga2Tsuigeki = "敵の本陣の将を撃破せよ！",
	DankaiKoga2Kyushutsu = "囲まれた味方を救い、陣へ退かせろ！",
	DankaiKoga2Goryu = "岩爺の待つ陣へ戻れ！",
	DankaiKoga2Funamachi = "船が来るまで、味方を守り抜け！",
	DankaiKoga2Funamachi2 = "船が来るまで、味方を守り抜け！",
	DankaiKoga2Funamachi3 = "咲耶と狐白を引きつけ、味方を守れ！",
	DankaiKoga2Seki1 = "関を抜け、川辺の陣を落とせ！",
	DankaiKoga2Seki2 = "将を退け、岩間の陣を落とせ！",
	DankaiKoga2Seki3 = "将を退け、渡し場の陣を落とせ！",
	DankaiKoga2Jousen = "船に乗り込め！",
	-- 甲賀1「消えた咲耶」の台詞（#590。親 #585 の表の文のまま。変えるときは親の表と一緒に直す）。出し方は SenkyoSerifu.luau の
	-- Koga1、勝った後のシーンは EventScenes.luau の Koga1Kachi。根の国の名は出さない（敵軍の名は伏せる）。操作キャラクターを名指ししない
	Koga1Kaishi1 = "咲耶の砦が、知らない軍に襲われてるんだ。みんな、急ごう！",
	Koga1Kaishi2 = "狐白が遊びに来てるだけじゃなかったの！？ 宇迦、どっちが先に着くか勝負ね！",
	Koga1Kaishi3 = "こんな時まで張り合うの…？ いいわ、受けて立つ",
	Koga1Kaishi4 = "競うのは構わないけど…隊を置いていかないでよ〜",
	Koga1Teki = "あの暗い赤…見たことない装束だなあ。どこの忍だろう",
	Koga1Bunshin1 = "丸太！？ 偽物だったの！",
	Koga1Bunshin2 = "変わり身…。なら本物は、砦の中ね",
	Koga1Goko1 = "ヒャハッ、来た来た！ 遊ぼうぜ、甲賀！",
	Koga1Goko2 = "え？ 誰？",
	Koga1Kusen = "くっ…押されてる…！ みんな、早く来て…！",
	Koga1Goryu1 = "みんな！ 来てくれたんだね！",
	Koga1Goryu2 = "狐白、どうしちゃったの…？ いつもの狐白じゃない！",
	Koga1Goryu3 = "…咲耶。来て",
	-- 負けと時間切れの一言（Ketchaku.luau の stageShime。親の表に無い開発の文）。負けの 1 行は、咲耶の撃破・谷の入口の陥落・
	-- 兵力 0・ソロで倒れた時のどれでも出る
	Koga1Make = "もうもたないよ…。みんな、いったん退こう！",
	Koga1Jikan = "時間をかけすぎちゃった…。みんな、いったん退こう",
	-- 甲賀2「岩爺の追撃」（#671。文は親 #656 の「台詞」の表のままで、橋の封鎖と船待ちから先は #678。引き金は SenkyoSerifu.luau の
	-- Koga2 と、段の効果 Serifu（Dankai.luau の Koga2 の 4 段から）、勝った後のシーンは EventScenes.luau の Koga2Kachi）。ゴコウと
	-- シンラは名乗らない（表示は「？？？」）
	Koga2Kaishi1 = "狐たちが見つけました。咲耶は狐白に連れられて、つい先ほど国境の川を越えたと…！",
	Koga2Kaishi2 = "この先は甲賀の外じゃ。皆、無理はするな。咲耶も、おぬしらも、誰ひとり欠けてはいかんぞ",
	Koga2Kaishi3 = "みんな、聞いたね。頭領の言いつけだよ",
	Koga2Toka1 = "逃げてく逃げてく！ このまま咲耶のとこまで行っちゃおう！",
	Koga2Toka2 = "…手応えがなさすぎるわ。誘われてる？",
	Koga2Hashi0 = "俵で橋を固めよ！ 敵を、ひとりも甲賀へ渡すでないぞ",
	Koga2Goko = "また遊びに来てくれたのか、甲賀！ 咲耶ならこの奥だぜ！",
	Koga2Wana1 = "伏兵だ…！ 北からも、すごい数が来るよ！",
	Koga2Wana2 = "罠じゃ！ 皆、わしの陣まで退けい！",
	Koga2Sorou = "皆、そろうたな。俵をどけい、橋を渡るぞ",
	Koga2Shinra = "橋は、僕が落としたよ。いい仕掛けだろう？",
	Koga2Hashi1 = "橋が…！ これでは戻れないわ",
	Koga2Hashi2 = "僕、船を探してくる！ それまで持ちこたえて！",
	-- 船待ちの間の弱音と励まし（#683）。混んだ時は捨てられてよいので、monogatariIds には入れない
	Koga2Yowane1 = "ねえ、まだ来るの…？ もう腕が上がらないよ",
	Koga2Hagemi1 = "顔を上げい。わしより先にへばるでないぞ",
	Koga2Yowane2 = "…きりがないわ。狐たちも、もう限界よ",
	Koga2Hagemi2 = "踏ん張れい！ 誰ひとり欠けてはいかんぞ！",
	Koga2Fune1 = "船、見つけたよ！ もう少しだけ待ってて！",
	Koga2Fune1Oto = "聞いた！？ 船だって！ …もうちょっとだけ、跳べるよ",
	Koga2Fune2 = "橋の残骸で、そこには着けられない！ 東の渡し場まで来て！",
	Koga2Sakuya1 = "咲耶だ！ …ねえ、なんで返事してくれないの？",
	Koga2Yowane3 = "なんで咲耶が襲ってくるのよ…！ しかも強い…尋常じゃないわ！",
	Koga2Ganzi2 = "咲耶…！ わしじゃ、分からんのか！",
	Koga2Hagemi3 = "あとひと息じゃ！ 船は、必ず来る！",
	Koga2Seki1 = "東の関は、僕が開けておいたよ！ 今のうちに抜けて！",
	-- 関で待つ 2 度目のゴコウとシンラ（#678）。1 は出た時（段の効果 Serifu）、2 は倒れた時（TaihiSerifu.luau の組 GokoSaiKoga2・
	-- ShinraSaiKoga2）
	Koga2GokoSai1 = "もう帰んのかよ！ もっと遊ぼうぜ！",
	Koga2GokoSai2 = "ちぇっ。…いいのか？ 後ろ、来てるぜ！",
	Koga2ShinraSai1 = "退路は閉じた。計算どおりだ",
	Koga2ShinraSai2 = "…計算が、合わない",
	Koga2Saki = "先に行け！ 咲耶は、わしが必ず連れて帰る",
	Koga2Watari2 = "行けい！ 誰ひとり欠けてはならんと、言うたじゃろう！",
	-- 負けと時間切れの締めの一言（親の表に無い開発の文。Ketchaku.luau）。Goei は守る 3 人の誰が倒れた時も岩爺が言う。Make は、
	-- コンガが船を探している間でも、橋が落ちた後でも通じる文にする
	Koga2Goei = "誰ひとり欠けてはならんと、言うたのに…",
	Koga2Make = "これ以上は危ないよ…！ みんな、無事でいて…！",
	Koga2Jikan = "日が暮れちゃった…。これ以上は進めないよ",
	-- 甲賀3「望まぬ進軍」の台詞（#698。親 #690 の表の文のまま。変えるときは親の表と一緒に直す）。出し方は SenkyoSerifu.luau の
	-- Koga3 と、段の効果 Serifu（Dankai.luau の Koga3 の 5 段）。金鬼が倒れた時の一言は下の TaihiKanaOni1。岩爺は操られているので、
	-- やさしい言葉を言わない（#671 の keep）。Koga3Doko1・Koga3Doko2・Koga3MonAki は #704、Koga3Rusu1・Koga3Rusu2・
	-- Koga3Shimai1・Koga3Shimai2 は #707、Koga3Sekishusai は #708 で足した文
	Koga3Kaishi = "咲耶を操ったのは、伊賀じゃ。城を落とすぞ",
	Koga3Rusu1 = "甲賀の大軍が…！？ まずいわ、ハヤテたちがいない、こんな時に…！",
	Koga3Rusu2 = "お城には、私たちしかいないよ…！ 母様、どうしよう！",
	Koga3SotoJin = "守りが少ない！ このまま行っちゃおう！",
	Koga3Shinobi = "門を閉じて！ ハヤテたちが戻るまで、ここは私が守るわ",
	Koga3Doko1 = "ねえ、忍び込む穴って、どこー？",
	Koga3Doko2 = "小川をたどって。狐たちが、抜け穴を見つけたわ",
	Koga3MonAki = "門が開いた！ みんな、攻め込めー！",
	Koga3Shion = "こ、来ないでください…！ 令さまのところへは、行かせません…！",
	Koga3Yui = "甲賀の人たちが、どうして…！ この先へは行かせないよ！",
	Koga3Anne = "お団子あげるから、帰って！ …だめ？ じゃあ、本気だよ！",
	Koga3NakaToride = "ここはもう、もたない…。母様、巻物をお願い！",
	Koga3Kakei = "火を放て。この城を、焼き払うんじゃ",
	Koga3Shimai1 = "姉様…。城を焼くなんて、本当にこれでいいのですか",
	Koga3Shimai2 = "…頭領の命よ。私は、従うだけ",
	Koga3Enjo = "城が燃えてる…！ この煙なら、ハヤテたちにも見えるわ。それまで持ちこたえて！",
	Koga3KanaOni = "フゥゥゥ…！ …お城に火をつけるなんて、ひどいです！",
	Koga3Sekishusai = "よう、来たな。ここから先は、俺が相手だ！",
	Koga3Taimatsu = "南の山が、灯で真っ赤だ…！ 伊賀の人たちが帰ってくる！",
	Koga3Hayate = "令さま、今戻ります！ 奪われた陣を、取り返せ！",
	Koga3Rei = "ひとりでも、守り抜くわ。里も、この巻物も、渡さない！",
	-- 負けの締めの一言（親の表に無い開発の文。Ketchaku.luau）。どの負け方（時間切れも）でも同じ 1 行
	Koga3Make = "もう、これ以上は無理だよ…！ みんな、いったん退こう！",
	-- 伊賀3「甲賀の城 総攻め」の骨組みの段階の目標（#159 の PM判断 2026-12-03 14:20。Dankai.luau の Iga3。開発の仮の文）
	DankaiIga3Kaisen = "前線の陣を落とせ！",
	DankaiIga3Kishu = "西の竹林の於兎と東の沢の宇迦を撃破せよ！",
	DankaiIga3Kojo = "攻城兵器を守り切れ！",
	DankaiIga3Sannomaru = "西曲輪・大手曲輪・東曲輪を落とせ！",
	DankaiIga3Okukuruwa = "奥曲輪を落とせ！",
	DankaiIga3Monban = "二の丸門のイズナを撃破せよ！",
	DankaiIga3Ninomaru = "二の丸の拠点を 2 つ落とせ！",
	DankaiIga3Honmaru = "本丸の岩爺を撃破せよ！",
	-- 差し替えた目標の文（兵器が手前の拠点を待つ間の「<拠点>を取り返せ！」）へ替わった時の、目標の音の合図（#314。
	-- Dankai.KAE_MOKUHYO）。段の指示と同じ道で送るための ID で、この文は画面に出さない（クライアントが、サーバーの
	-- Attribute に書いた今の目標の文で出す。MokuhyoKanri）
	DankaiMokuhyoKae = "目標が替わった！",
	-- 伊賀4「雑賀の山の決戦」の段階の目標（#399。Dankai.luau の Iga4 の 1〜3 段。docs/map/iga-4.md の仮の文）
	DankaiIga4Chakujin = "関の陣を落とせ！",
	DankaiIga4Monomi = "祭壇を見張る物見を 3 つ落とせ！",
	DankaiIga4Yodo = "西の尾根口を取れ！",
	-- 伊賀4 の 4 段からの段階の目標（#405。火薬の策・四方の灯・最後の祈り。開発の仮の文）
	DankaiIga4Kayaku = "火薬蔵を 2 つ落とせ！",
	DankaiIga4Tomoshibi = "祭壇の灯を 1 つ守り切れ！",
	DankaiIga4Inori = "鉄砲隊から岩爺を守れ！",
	-- 伊賀4 の 6 段からの段階の目標（#406。雨中の突破・山攻め・本山の中腹。開発の仮の文。#501 で弁天の段は 6 段の始めへ）
	DankaiIga4Uchu = "平野の柵を 3 つ破れ！",
	DankaiIga4Yamazeme = "尾根の砦と東の麓を落とせ！",
	DankaiIga4Benten = "中の柵の弁天を倒せ！",
	DankaiIga4Chufuku = "本山の鉄砲櫓を落とせ！",
	-- 伊賀4 の台詞（#416。原稿は docs/map/iga-4.md の「台詞」、英訳は docs/i18n/serifu-iga4.md）。最初の一斉射撃の 3 行と
	-- 「三段撃ち」は本人の文（#405 の本文）で 1 字も変えない。開始の 3 行・久遠・弁天・「天よ、雨を」は #416 の本文の台詞の
	-- きっかけ（案）のまま（開始は #416 の PM判断 2026-12-09 17:10 で 3 行にし、孫市の長い 1 行をスマホ幅の 1 行に縮めた。
	-- 外した軍議のハヤテ・岩爺の行は iga-4.md の原稿に残す）。ほかは開発の文。1 出撃 1 回の行は物語の行
	-- （下の monogatariIds）。開始と段の始めの一言は SenkyoSerifu.luau の Iga4、段の済んだ時の行は Dankai.luau の段の効果 Serifu
	Iga4Kaishi1 = "孫市殿、狐白という者を止めに来た。雑賀の絵巻が狙われている",
	-- 孫市の対面と、令・岩爺の最初の一斉射撃の行は本人の文（#484。伊賀4 のセリフ一覧 Doc のコメント 2026-12-10）
	Iga4Kaishi2 = "今度は伊賀とツルんで雑賀にカチコミかよ。ナメんじゃねえぞ。",
	Iga4Kaishi3 = "撃てオラァ！ 風魔なんざ一人も山に上げんじゃねえ！",
	-- 久遠はロリババアの口調（#484 の本人 2026-12-10「~なのじゃ！ とか ~しておる！ とか口調はおばあさんなんだけど、美少女って感じよ」）
	Iga4Kuon = "ふふん、やはり風魔が先陣か。狐白殿の読みどおりなのじゃ！",
	Iga4Issei1 = "狐白の言ったとおりじゃねえか。風魔のヤロー、絵巻パクりに来やがった",
	Iga4Issei2 = "種子島の弾幕がすごいわ。城に近づくのは無理ね。",
	Iga4Issei3 = "火縄は雨で無効化する。雨を呼ぶまで祭壇をまもってくれい。",
	-- 策の段の始めに、落とした時の見返りを味方が言う一言（#477。Dankai.luau の段の欄 mikaeri と同じ中身）
	Iga4MonomiMikaeri = "物見があると祭壇で何やってるかバレバレだね。よーし、物見をこわしちゃえ！",
	Iga4YodoMikaeri = "尾根口を取れば、尾根の鉄砲は風魔が引き受ける。祭壇へは行かせん",
	Iga4KayakuMikaeri = "火薬蔵を落とせば、鉄砲の込め直しが遅くなるはずだよ！",
	-- 物見は祭壇の雨乞いを見張る物見（#491。わいへい 2026-12-10「物見があると、祭壇でなにかしてるのがバレて兵を出される」）
	Iga4MonomiSeiko = "物見、ぜんぶこわしたよ！ これで祭壇で何してるか、もうバレないね！",
	Iga4MonomiShippai = "物見が残ったか…。これでは雨乞いがバレバレじゃ。祭壇へ兵が来るぞ",
	-- 物見を残した回の雨乞いの番に、伏せ鉄砲が祭壇へ送られた時の孫市（#491）
	Iga4FuseKuru = "物見から知らせだ。祭壇で雨乞いだぁ？ 上等じゃねえか、鉄砲回せ！",
	Iga4YodoSeiko = "尾根口は取った。尾根の鉄砲は風魔が引き受ける！",
	Iga4YodoShippai = "尾根を取れなかった…。尾根の鉄砲が祭壇へ向くぞ",
	-- 咲耶は正気に戻って天真爛漫な言い方（#484 の本人 2026-12-10）
	Iga4KayakuSeiko = "火薬蔵、落としたよ！ これで鉄砲の込め直し、遅くなるはず！",
	Iga4KayakuShippai = "火薬が残ったか…。灯を守る時が長うなるぞ",
	-- 罠の呪いの釘（#407）にかかった時の、掛け手の瀬織の一言（かかるたびに出るので物語の行でない）
	Iga4NoroiKugi = "ふひっ…踏んだ。その足、もう動かないよ。呪いの釘、だから…",
	-- 呪いの釘（罠と瀬織の型）が味方の風魔の将に掛かった時の本人の一言（#511。Wana.NOROI_HITOKOTO。1 出撃に将ごと 1 回）
	Iga4NoroiAtoza = "くっ…足が重い。呪いか",
	Iga4NoroiAun = "なんだ、足が動かねえ！？ くそっ、呪いかよ！",
	Iga4NoroiKarma = "…足が鈍い。呪いの類か、厄介だな",
	Iga4Tomoshibi = "四方に灯を点す。灯が点りきるまで、守ってくれ",
	Iga4Inori = "灯が点れば、もう隠せん。雑賀の鉄砲がわしを狙ってくるぞ。しばらくの間、守り抜いてくれい！",
	-- 最後の祈りの始めの 4 秒後に、祭壇へ鉄砲隊を率いて来るイチヤ（#505）
	Iga4IchiyaInori = "おーい、じいちゃん！ 悪いね、雨はちょっと勘弁な。イチヤさんの鉄砲隊、狙ってこー！",
	Iga4Inori2 = "天よ、雨を…！",
	Iga4AmagoiSeiko = "来たぞ、雨じゃ！ 火縄はもう使えん！",
	Iga4AmagoiShippai1 = "雨乞いなんざ止めてやったぜ。雑賀の鉄砲、三段撃ちだオラァ！",
	Iga4AmagoiShippai2 = "雨は来ない…。このまま押し通るしかない！",
	-- 6 段（雨中の突破。#406）が済んだ時: 孫市が山へ退かせ、令が山攻めへ向かう
	Iga4Uchu1 = "柵なんざくれてやる。山まで退け！ 尾根と麓でシメてやる",
	Iga4Uchu2 = "柵を抜けたわ！ 尾根の砦と東の麓を落とせば、本山へ登れる",
	-- 7 段（山攻め。#406）が済んだ時
	Iga4Yamazeme = "木戸が開いたよ！ 鉄砲櫓まで、一気に登っちゃお！",
	-- 6 段の始め（最後の祈りが済んで柵が開いた時。#501）に、中の柵の弁天が狐白の陣を訝しむ
	Iga4BentenKohaku = "狐白殿の陣は、なんで動かないのかねぇ",
	-- 6 段の始めの弁天を倒した時（#406・#501。込め直しが延びる。雨乞いに失敗した回だけ。#648）
	Iga4Benten = "祝詞が止んだわ！ 雑賀の鉄砲が鈍るはずよ",
	-- 狐白の陣の狐白（#406。動かない狐白）: 近づいた時（SenkyoSerifu の遭遇の行。何度でも出るので物語の行でない）と、倒せる
	-- ようになった時（Dankai の kyoteki の taoseru）の一言。倒せるようになるのは 8 段が済んだ時で、9 段の裏切りの始めの一言
	-- （#415。狐白は陣を離れて絵巻蔵へ現れる。1 出撃 1 回なので物語の行）
	Iga4KohakuSoguu = "…まだその時ではない。",
	Iga4KohakuTaoseru = "…そろそろ、か。",
	Iga4KohakuKieta = "えっ、狐白が陣から消えたわ！ どこへ行ったの？",
	-- 雑賀の名前つきの将 5 人に初めて近づいた時の一言（#502。SenkyoSerifu の遭遇の行。1 出撃 1 回なので物語の行）。口調は
	-- docs/i18n/serifu-iga4.md の「口調」（弁天は花魁・瀬織はオタクで陰キャ・イチヤは明るい兄ちゃん・凪紗は厨二病・久遠は
	-- ロリババアで一人称は公式の「わし」）
	Iga4KuonSoguu = "ふふん、来おったな小童！ わしの猫の目には、おぬしの負けが見えておるのじゃ！",
	Iga4BentenSoguu = "おや、伊賀のお客さんかい？ この柵を越えたきゃ、あたしの三味線を一曲聴いておいき",
	Iga4SeoriSoguu = "ひっ…リアルの伊賀忍者…。こ、こっち来ないで…。来たら、釘、打つから…ふひっ",
	Iga4IchiyaSoguu = "よっ、伊賀のみんな！ 伝令のイチヤさんだよ。筆一本で相手するけど、恨みっこなしな！",
	Iga4NagisaSoguu = "…ふっ、我が影に気づいたか。闇より出でし影分身、その目に焼き付けるがいい…！",
	-- 伊賀4 の 9 段の裏切り・追撃・10 段の決着（#415。Dankai.luau の Iga4 の Chufuku から後の段の効果の並びと、強敵の行の
	-- taoseru）。文は docs/map/iga-4.md の「9 段・10 段・勝った後・エンディング」の原稿（孫市・咲耶の行は #415 の本文の文）。
	-- 1 出撃 1 回なので物語の行（monogatariIds）。目標の 3 行は画面の文字（英訳は MojiHyoHud）
	Iga4Dan9Mokuhyo = "絵巻蔵へ急げ！ 狐白を止めろ！",
	Iga4TsuigekiMokuhyo = "狐白を追え！",
	Iga4Dan10Mokuhyo = "孫市を討て！",
	Iga4Dan9Fukusho = "おう狐白、副将さんがやっと本陣に来やがったか",
	Iga4Dan9Kuru = "狐白が来るぞ。構えろ！",
	Iga4Dan9Magoichi = "狐白、てめえ何してやがる。…あの流言もてめえの仕業か",
	Iga4Dan9Ubau = "…雑賀の絵巻、もらった。",
	Iga4TsuigekiSakuya = "…狐白？",
	Iga4Dan10Kessen = "ハメられたのはこっちかよ。だがな、ここで引いたら雑賀の名がすたるんだよ",
	-- 総攻撃の前の首領の一言（Sokogeki。開発の仮の文）
	Iga4Sokogeki = "もう虫の息じゃねえか。野郎ども、総攻撃だ！ 本陣ごとブッ潰せ！",
	Iga4Dan10Atoza = "ならば受けて立つ。雑賀の総大将、孫市！",
	-- 伊賀3 の 4 段の倒せない強敵「狐白でない者」（#249）が現れた時と去る時の台詞の並び（#369。Dankai.luau の kyoteki の
	-- deru・saru）。出た時は狐白 → アトザ（倒せないことを伝える。#252 の案）、去る時は狐白 → アトザ → ハヤテ。狐白の 2 行は
	-- 開発の仮の文（今の狐白の行に合わせ、短く冷たく「…」で始める）。去る時のアトザ・ハヤテの行は本人の文（2026-12-06）で、
	-- 1 字も変えない。先へ進む役はハヤテの行（前の Iga3KyotekiSaru は消した）
	Iga3KyotekiDeruKohaku = "…また伊賀。邪魔。どいて。",
	Iga3KyotekiDeru = "…狐白。いや、違うな。あれには構うな、俺が止める！",
	Iga3KyotekiSaruKohaku = "…邪魔が入った。でも、いい。甲賀の巻物はもらった。次は、雑賀。",
	Iga3KyotekiSaruAtoza = "クリプト絵巻をあつめて滅びの術を作動させるつもりか！？",
	Iga3KyotekiSaruHayate = "雑賀...しかし まずは岩爺を止めなければ！",
	-- 伊賀3 の会話と戦況の台詞（#252 の PM判断 2026-12-04 13:20。案の表 https://github.com/yheihei/musou/issues/252#issuecomment-7397435163
	-- を仮の文として入れた。本人は遊んで直したい行だけ言う）。出し方は SenkyoSerifu.luau の Iga3 と Ketchaku.luau の stageShime
	Iga3Kaishi1 = "岩爺を止めて、正気に戻す！ 三手に分かれて攻めるぞ！", -- 本人の文（2026-12-06 #385）。1 字も変えない
	Iga3Kaishi2 = "大手は風魔が受け持つ。伊賀への借りは、ここで返す",
	Iga3Kaishi3 = "お父様…今、行きます",
	Iga3Kishu = "竹林に伏兵、沢に狐の影…。よく見えている。返り討ちにするぞ。", -- 本人の文（2026-12-06 #385）。1 字も変えない
	Iga3Kojo = "兵器を出すぞ！ 門を破るまで、敵を寄せるな！",
	Iga3Sannomaru = "門が破れた！ 三つの曲輪へなだれ込め！",
	-- 5 段の奥曲輪の始め（#340。開発の仮の文）
	Iga3Okukuruwa = "三つの曲輪は取った！ 奥の曲輪も落とすぞ！",
	Iga3Ninomaru1 = "二の丸が開いた…！ お父様は、この奥よ",
	Iga3Ninomaru2 = "西と東の門から援軍が来てる…！ 門を落とせば止まるよ",
	Iga3Honmaru = "本丸の門が開いた。全軍、岩爺のもとへ！",
	Iga3DetaTosekiki = "投石機を据えたよ！ 撃つまで守って！",
	Iga3DetaShosha = "衝車を出す。門に届くまで、指一本触れさせるな！",
	Iga3DetaHiyadai = "火矢台、準備おっけー！ ちょっとだけ時間ちょうだい！",
	Iga3HataraitaTosekiki = "投石をうまく当てた。搦手門は崩してやった。", -- 本人の文（2026-12-06 #385）。1 字も変えない
	Iga3HataraitaShosha = "大手門、破ったぞ！ 続け！",
	Iga3HataraitaHiyadai = "火矢台で兵糧庫を燃やしたぜ！ 水門もまかせろ！", -- 本人の文（2026-12-06 #385）。1 字も変えない
	Iga3Kowasareta = "兵器をやられたか…。出し直す、次は守り抜け！",
	-- 甲賀の敵将 5 人が姿を現した時の本人の一言（#324。岩爺の命で、不本意ながら戦っている。開発の仮の文）
	Iga3OtoDeru = "頭領の命だから…ごめんね、ここは通せないの", -- 本人の文（2026-12-06 #385）。1 字も変えない
	Iga3UkaDeru = "岩爺様のご命令…。狐たちに囲ませたくなど、ないのだけれど",
	Iga3OenDeru = "はにゃっ！糸を張れって言われたから張っただけにゃ！恨まないでほしいにゃ〜",
	Iga3KongaDeru = "頭領の命だから拳を振るうけど…気が進まないんだよ〜",
	Iga3IzunaDeru = "ここで止めろと言われたの。…行くよ、管狐たち",
	Iga3GanziDeru1 = "お父様！ 目を覚まして！",
	Iga3GanziDeru2 = "目が虚ろなままだ。倒して止めるしかない！",
	-- 総攻撃の前の首領の一言（Sokogeki。心を奪われたままの岩爺）
	Iga3Sokogeki = "…門を開けよ。全軍、打って出よ…本陣を、落とせ", -- 本人の文（2026-12-19 #577）。1 字も変えない
	Iga3GanziTaoreru = "…ここは…。令、結…わしは...何をしておった...？", -- 本人の文（2026-12-06 #385）。1 字も変えない
	Iga3Shori1 = "お父様…！ よかった…",
	Iga3Shori2 = "すまぬ…。何者かに、心を奪われておった",
	Iga3Shori3 = "狐白の姿をしたあれは、城から消えた。決着をつけに行くぞ",
	-- 伊賀2 の新しい配置の戦闘中の台詞（#199 の本人の依頼 2026-11-27「セリフを最低限に絞る」。1 回の遊びで出るのは 17 本ほど。
	-- 後から足した行で、今は最大 21 本。2026-11-28 のセリフの見直しの 2 行と、#231 の七の砦のハヤテの 1 行。
	-- 残した行は本人が清書した台本「2. 伊賀の城 炎上」のとおりで、Kaishi2・Kaishi7・Shurai2 と Kusen・GobanGekiha・Kyushutsu の
	-- 行は、本人が案として見た文（清書で替わることがある）。句読点・空白・「...」と「…」の使い分けも原文のまま。きっかけと
	-- 話者は SenkyoSerifu.luau の Iga2Shin、脱出の締めは Ketchaku.luau の stageShime、写しは docs/map/iga-2.md）。
	-- 開始の狐白の一言（Kaishi3）は、台本が書いた 1 行（mugonGaIeru。ステージで黙らせる人物にしても置ける行）
	Iga2ShinKaishi2 = "風魔だけでなく甲賀の忍びまで…！ どういうつもりだ、咲耶！ 狐白！",
	Iga2ShinKaishi3 = "滅びの術の巻物...出しなさい...",
	Iga2ShinKaishi7 = "令さまたちが城のあちこちで囲まれている！ 救い出せ！",
	-- 最初の狐白に近づいたときの一言（本人の依頼 2026-11-24）
	Iga2ShinKohakuSoguu = "邪魔。どいて。",
	-- 無限の追手（Dankai.luau の oiteMugen）の咲耶か狐白が八の砦から出撃する時の、狐白の一言（#212 の本人の依頼 2026-11-29
	-- 「出撃のときにこはくのセリフで『逃げても無駄。兵はまだまだある』みたいなセリフを吐かせて」。咲耶が出る回も狐白が言う）。
	-- 出撃のたびに出るので、物語の行（monogatariIds）には入れない
	Iga2ShinOiteMugen = "逃げても無駄。兵はまだまだある。",
	-- 追手の将（追手の強さの組。SenkyoSerifu.luau の Iga2ShinOiteSoguu）に近づいた時の、ハヤテの一言（#232 の本人の依頼
	-- 2026-12-01）。追手の出撃のたびに出るので、物語の行（monogatariIds）には入れない
	Iga2ShinOiteSoguu = "追手にかまうな。逃げるぞ！",
	-- 苦戦の一言（囲まれている 4 人が、助けられる前に体力の半分を切ったときに 1 回ずつ。早く助ければ出ない）
	Iga2ShinKusenRei = "くっ…この数、一人では…！",
	Iga2ShinKusenYui = "巻物は渡さない…！ でも、もうもたない…！",
	Iga2ShinKusenShion = "ひっ…まだ来る…！ だれか…！",
	Iga2ShinKusenAnne = "ちょっと…さすがに多すぎない…！？",
	-- 助けた後の一言。令（襲来の段が済んだ）、結（五の砦の 3 人を倒した）、紫苑（九の砦を落とした）、餡音（十の砦を落とした）
	Iga2ShinShurai2 = "結が巻物を持って五の砦へ逃げたの。お願い、あの子を！",
	-- セリフの見直し（#199 の PM判断 2026-11-27 22:30）で足した・戻した行。四の砦を落とす理由と追手（開発の仮の文）、
	-- 4 人がそろって脱出へ向かう区切り（#199 で外した本人の清書の行）
	Iga2ShinShurai4 = "追手が来るぞ！ 四の砦を落として、二の門を開けろ！",
	Iga2ShinKyushutsu = "これで四人そろったね。みんな！ 行くわよ！",
	Iga2ShinGobanGekiha = "餡音ちゃんと紫苑は、城の一番奥で囲まれてる！",
	Iga2ShinKyushutsuShion = "来てくれたんですね…！ 恩に着ます…！",
	Iga2ShinKyushutsuAnne = "遅いよ〜！ …でも、ありがと！",
	-- 五の砦と七の砦の令と結の行は、本人の依頼 2026-11-27（岩爺への呼びかけをハヤテから娘の令へ。操られていると令が気づき、
	-- 七の砦で咲耶も同じだと結が気づく。文は本人が承認した案）
	Iga2ShinGoban2 = "お父様！ なんで…！？",
	Iga2ShinGoban4 = "目が虚ろ…。誰かに操られているのね",
	-- 七の砦で岩爺・咲耶・狐白が同時に出た時のハヤテの一言（#231 の PM判断 2026-12-01。本人の依頼 2026-12-01「『三人同時』
	-- 『しつこい』みたいなのを誰かに言わせて」。開発の仮の文。文・話者を直すときは #231 に書く）。結の行の前に出す
	Iga2ShinNanaban1 = "岩爺に咲耶、狐白…三人同時か！ しつこい連中だ！",
	Iga2ShinNanaban2 = "…咲耶も、様子がおかしい。咲耶も操られてるわ！",
	-- 終盤の延長（2026-11-27）の台詞。本人が承認した仮の文（NINJAMCP #013・#016 と伊賀1 の物語をもとにした案。本人の清書で
	-- 替わる）。罠が閉じた時（段 Wana が済んだ）の令と、アトザが門を開けた時（段 WanaGekiha が済んだ）のアトザの 2 行
	-- 令の行は、3 人とも倒す決まり（#202）に合わせた開発の仮の文（#199。前の「惑わされないで！」は 1 人だけ本物と読めた）
	Iga2ShinWana2 = "お父様の幻術よ。三人とも倒さないと解けない！",
	Iga2ShinAtoza1 = "伊賀の忍、無事か！ 門は開けた、風魔も加勢する！",
	Iga2ShinAtoza3 = "アウンの不義理に、この始末だ。借りはここで返す！",
	Iga2ShinDasshutsu = "全員いるね、よかった…。",
	-- 脱出の締めの後に続けるアトザの行（#237。本人 2026-12-02。次の甲賀の城攻めへ繋げる。開発の仮の文。Ketchaku.luau の
	-- stageShime の tsuzuki）
	Iga2ShinDasshutsuAtoza1 = "風魔には全軍撤退命令がでている。しかし狐白が暴走している。",
	Iga2ShinDasshutsuAtoza2 = "あれは狐白じゃない。甲賀の岩爺も様子がおかしい。",
	Iga2ShinDasshutsuAtoza3 = "確かめるぞ。次は甲賀の城だ！",

	-- 上忍の一時退避と最終離脱（TaihiSerifu.luau。#125 の PM判断 2026-11-05 21:22 の仮案。本人の確定前）。
	-- アウンとカルマの最終離脱は上の Iga1B12・Iga1B13。名の無い上忍は所属ごとの短い汎用文で、最終離脱は死を断定しない
	TaihiAun1 = "ちっ、一度引くぞ！",
	TaihiAun2 = "兄者、まだ終わっちゃいねえ！",
	TaihiAun3 = "立て直して戻ってくる！",
	TaihiKarma1 = "今は退こう。目は逸らすな",
	TaihiKarma2 = "少し距離を置こうか",
	TaihiKarma3 = "次に目が合えば、逃がさない",
	TaihiIga1 = "不覚を取った。一度下がる",
	TaihiIga2 = "ここは退く。持ちこたえてくれ",
	TaihiIga3 = "隊を立て直して戻る",
	SaigoIga1 = "兵が尽きた…。後は頼む",
	SaigoIga2 = "もう隊を保てぬ…。戦場を離れる",
	-- 伊賀3 で味方の部隊を率いるアトザと、カルマの最終離脱（#252 の do 2。ステージの組 TaihiSerifu.luau の STAGE_KUMI_OF。
	-- 開発の仮の文。伊賀1 では 2 人とも敵なので、伊賀1 の行は伊賀3 に合わない）
	TaihiAtoza1 = "ちっ…一度退く。大手は任せたぞ",
	TaihiAtoza2 = "下がって兵をまとめる",
	TaihiAtoza3 = "立て直したら、すぐ戻る",
	SaigoAtoza = "ここまでか…。借りは、まだ返し切れていない",
	SaigoKarmaIga3 = "見えていたのに…。アウン様、後は頼みます",
	-- 伊賀3 の味方の武将の固有の文（#328 の本人の依頼 2026-12-05「一時たいひや撃破されたときの味方と敵将のセリフ、固有の
	-- ものになおしてね。上忍はそのままでいい」。開発の仮の文。TaihiSerifu.luau のステージの組）。カルマの一時退避は、伊賀1 の
	-- 敵としての文から、城を攻める味方としての文に替えた。令・結・餡音・紫苑は名の無い伊賀の上忍の文から人物の文に替えた。
	-- NINJAMCP の公式設定から: 令 #019 は岩爺の娘で結の母、結 #017 は後方支援の型、餡音 #009 は陽気でお調子者で武器は
	-- 団子の串、紫苑 #031 は人見知りで令に育てられた。呼び方と口調は伊賀2 の行（「お父様」、紫苑のです・ます）に合わせた。
	-- 結の「母様」は伊賀2 の行に無く、公式の関係（令は結の母）から伊賀3 で足した
	TaihiKarmaMikata1 = "一度下がる。目はまだ、城を見ている",
	TaihiKarmaMikata2 = "間合いを取り直そう",
	TaihiKarmaMikata3 = "見切った。次は外さない…すぐ戻る",
	TaihiRei1 = "少し下がるわ…。お父様のところへは、必ず行く",
	TaihiRei2 = "ここで倒れるわけにはいかないの。一度退くわ",
	TaihiRei3 = "隊を整えて、すぐ戻ります",
	SaigoRei1 = "ごめんなさい…。結、お父様をお願い",
	TaihiYui1 = "いったん引くね！ 前に出すぎちゃった…",
	TaihiYui2 = "ここは下がるよ。母様、無理しないで！",
	TaihiYui3 = "すぐ戻るから、待ってて！",
	SaigoYui1 = "ここまでみたい…。母様、あとはお願い",
	TaihiAnne1 = "あいたた…ちょっと休憩！",
	TaihiAnne2 = "うわっ、やられた！ いったん逃げるよー！",
	TaihiAnne3 = "団子を食べたら、すぐ戻るからね！",
	SaigoAnne1 = "もう動けない…。みんな、ごめん！",
	TaihiShion1 = "ひっ…ご、ごめんなさい。少し下がります…！",
	TaihiShion2 = "爪が届かない…。いったん退きます",
	TaihiShion3 = "すぐ…すぐ戻ります…！",
	SaigoShion1 = "ここまで、です…。令さま、ごめんなさい…",
	-- 伊賀4 の味方の将の一時退避と最終離脱（#484 の本人の依頼 2026-12-10「各味方将の撤退時のセリフがそのキャラに合ってるか確認して」。
	-- TaihiSerifu.luau のステージの組）。岩爺と咲耶は正気に戻った文（伊賀2・3 の「一時撤退する...」は操られていた時の文）。
	-- 咲耶は天真爛漫（本人「アニメ クリプトニンジャ咲耶みたいに天真爛漫な喋り方」）。アトザ・カルマ・令は伊賀3 の組の 1 本目
	-- （城を攻める文）だけ伊賀4 の場面に替え、ほかは伊賀3 の行を使う
	TaihiIga4Ganzi1 = "むう、不覚…。一度退くぞ",
	TaihiIga4Ganzi2 = "わしも、まだまだじゃな…。少し下がる",
	TaihiIga4Ganzi3 = "息を整えたら、すぐ戻る",
	SaigoGanziIga4 = "ここまでじゃ…。祭壇を、頼んだぞ",
	TaihiIga4Sakuya1 = "わわっ、やられちゃった！ ちょっとだけ下がるね！",
	TaihiIga4Sakuya2 = "もー、しつこいなあ！ いったん引くよ！",
	TaihiIga4Sakuya3 = "すぐ戻るから、待っててね！",
	SaigoSakuyaIga4 = "うう、ここまでかぁ…。みんな、あとはよろしくね！",
	TaihiIga4Atoza1 = "ちっ…一度退く。尾根口は任せたぞ",
	TaihiIga4Karma1 = "一度下がる。目はまだ、尾根を見ている",
	TaihiIga4Rei1 = "少し下がるわ…。柵は、必ず破る",
	-- 伊賀4 の雑賀の将の久遠（#484。ロリババアの口調。TaihiSerifu.luau の人物の組 Kuon）
	TaihiKuon1 = "むむっ、やりおるのう！ 一度退いてやるのじゃ",
	TaihiKuon2 = "おのれ、小童のくせに生意気なのじゃ！",
	SaigoKuon1 = "ぐぬぬ…今日のところは、勘弁してやるのじゃ…",
	-- 甲賀1（#590）。ゴコウは親 #585 の表の文（TaihiSerifu.luau の人物の組 Goko。もう戻れない時に 1 度だけ言う。1 度目の一時退避の文は開発の文。#652）。於兎・宇迦・コンガは咲耶を救いに行く味方としての文（ステージの組。親の表に無い開発の文）。伊賀3 の敵将としての文は下
	TaihiGoko1 = "ヒャハッ、やるじゃん！ まだ遊び足りねえから、待ってろよ！",
	SaigoGoko1 = "ちぇっ、いいとこだったのに！ ま、足止めは済んだし、狐白先生に任せるか！",
	-- 甲賀3 の金鬼（#703）。始めの 1 回は親 #690 の表の文、次からと最終離脱は開発の文（仮）
	TaihiKanaOni1 = "お、お面が…！ み、見ないでください…！",
	TaihiKanaOni2 = "ま、また外れて…！ もう、顔から火が出そうです…！",
	SaigoKanaOni1 = "フゥゥ…。私の刃、まだまだでした…。一から、打ち直します…",
	-- 甲賀3 の石舟斎（#708）。気さくな兄貴分（本人 2026-12-30「むしろにいちゃんてきな」）。開発の文（仮）
	TaihiSekishusai1 = "おっと、やるじゃないか。ここは下がるか",
	TaihiSekishusai2 = "今のは効いた…。いったん引く！",
	SaigoSekishusai1 = "参った、俺の負けだ。みんな、後は頼む",
	TaihiKoga1Oto = "もう、しつこいんだから！ 兎たち、いったん下がるよ！",
	SaigoKoga1Oto = "くやしい…！ 咲耶のこと、お願いね！",
	TaihiKoga1Uka = "…少し読み違えたわ。狐たち、一度下がるわよ",
	SaigoKoga1Uka = "ここまでのようね…。咲耶を、必ず助けて",
	TaihiKoga1Konga = "いたた…ごめん、僕の隊は少し下がるよ",
	SaigoKoga1Konga = "ごめん、僕はもう動けないや…。咲耶を頼んだよ",
	-- 甲賀2（#660）。ゴコウは親 #656 の表の文（罠が開く合図）。於兎・宇迦・コンガ・岩爺は、行きでも帰りでも通じる開発の文
	SaigoGoko2 = "あーあ、負けちゃった。…なーんてな！ 後ろ、見てみろよ！",
	TaihiKoga2Oto = "もう、数が多すぎ！ 兎たち、いったん下がるよ！",
	SaigoKoga2Oto = "ごめん、もう跳べない…。先に戻ってるね",
	TaihiKoga2Uka = "…ここで無理はしないわ。狐たち、下がるわよ",
	SaigoKoga2Uka = "…悔しいけれど、先に戻るわ。皆も、無事でいて",
	TaihiKoga2Konga = "いたた…無理はするなって言われてるし、少し下がるね",
	SaigoKoga2Konga = "ごめん、先に戻ってるよ…。みんな、無事に帰ってきてね",
	SaigoKoga2Ganzi = "不覚…。わしに構わず、甲賀へ戻れ…！",
	SaigoKoga2Kohaku = "…いい。狙いは、あなたじゃない",
	-- 窮地（#339。Kyuchi.luau の OREI）で、伏兵に囲まれた所を救われた将のお礼の一言（開発の仮の文。口調は上の行に合わせた。
	-- 令は落ち着いた言い切り、紫苑は人見知りのです・ます）。囲む相手に書いた将（行の kouho）のぶんだけ持つ
	KyuchiOreiRei = "助かったわ…ありがとう。さあ、お父様のところへ急ぎましょう",
	KyuchiOreiShion = "あ、ありがとうございます…！ もう、だめかと思いました…",
	-- 奥曲輪の大伏兵（#343）で囲まれる残りの将のぶん（開発の仮の文。口調は一時退避の行に合わせた。カルマは静かな言い切り、
	-- 結は明るい話し言葉、アトザはぶっきらぼう、アウンは荒い言い切り、餡音は食いしん坊の軽口）
	KyuchiOreiKarma = "糸は見えていた。切れなかっただけだ。…礼を言う",
	KyuchiOreiYui = "助かったぁ…ありがとう！ ぐるぐる巻きにされるところだったよ",
	KyuchiOreiAtoza = "…すまん、助かった。この借りは戦で返す",
	KyuchiOreiAun = "ちっ、手間をかけたな。助かったぜ！",
	KyuchiOreiAnne = "ありがとー！ お礼に団子、半分あげるね！",
	-- 伊賀4 の伏せ鉄砲（#407）で囲まれる咲耶のぶん（開発の仮の文。本文は #416）
	KyuchiOreiSakuya = "ありがとう、助かったー！ 次は伏せ鉄砲、ぜったい見つけるからね！",
	-- 窮地（#365 の本人の依頼 2026-12-06。Kyuchi.luau の FUKAKU）で、罠にかかった将が「救え」の前に状況を一言いう不覚の台詞
	-- （開発の仮の文。口調は上のお礼と一時退避の行に合わせた）。罠の見た目の種類（伏兵 Fukuhei・狐火 Kitsunebi・糸 Ito）ごとに、
	-- 囲む相手に書いた将（行の kouho）のぶんだけ持つ
	KyuchiFukakuFukuheiRei = "くっ、不覚…！ こんな所に兵が潜んでいたなんて",
	KyuchiFukakuKitsunebiShion = "ひっ…狐火…！？ ふ、不覚です…囲まれてしまいました…！",
	KyuchiFukakuItoRei = "糸…！？ 不覚だわ、足を取られた…！",
	KyuchiFukakuItoShion = "い、糸が…！ 動けません…不覚です…！",
	KyuchiFukakuItoKarma = "…糸か。不覚だ、こんな所に張っていたとはな",
	KyuchiFukakuItoYui = "うわっ、糸！？ しまった、こんな所に伏兵がいたなんて…！",
	KyuchiFukakuItoAtoza = "ちっ…不覚。糸の罠か、囲まれた",
	KyuchiFukakuItoAun = "くそっ、糸だと！？ こんな所に兵を伏せてやがったか！",
	KyuchiFukakuItoAnne = "わわっ、ベタベタの糸！？ ふ、不覚…お団子みたいにくっついちゃった！",
	-- 伊賀4 の罠（#407）: 2 段の伏せ鉄砲（見た目の種類 FuseTeppo。餡音・咲耶・紫苑）と、3 段の久遠の伏兵（見た目の種類は
	-- 伏兵 Fukuhei。アトザ・アウン・カルマ）の不覚の台詞（開発の仮の文。本文は #416）
	KyuchiFukakuFuseTeppoAnne = "わわっ、草むらから鉄砲！？ ふ、不覚…撃たれっぱなしだよ！",
	KyuchiFukakuFuseTeppoSakuya = "えっ、鉄砲が隠れてたの！？ 囲まれちゃった、助けてー！",
	KyuchiFukakuFuseTeppoShion = "ひっ…鉄砲が、沢の陰から…！ ふ、不覚です…！",
	KyuchiFukakuFukuheiAtoza = "ちっ…不覚。久遠の伏兵か、囲まれた",
	KyuchiFukakuFukuheiAun = "くそっ、伏兵だと！？ 尾根の下に潜んでやがったか！",
	KyuchiFukakuFukuheiKarma = "…伏兵か。不覚だ、陽動を読まれていたな",
	-- 甲賀2 の退く途中の災難（#665・#671）。お礼と、落石・大火計・分身の一言は親 #656 の表の文、伏兵（谷の奥の追手）の不覚は開発の文
	KyuchiOreiOto = "助かった〜！ もうだめかと思った！",
	KyuchiOreiUka = "借りができたわね。…急ぎましょう",
	KyuchiFukakuFukuheiOto = "わっ、囲まれてる！？ いつの間に…！",
	KyuchiFukakuFukuheiUka = "…不覚ね。狐たちにも気付かせないなんて",
	-- 甲賀2 の作り直し（#665）の災難ごとの一言とコンガのお礼。親 #656 の表の文（KyuchiFukakuFukuheiKonga だけ PM の仮の文）
	KyuchiFukakuRakusekiUka = "道が塞がれた…！ 囲まれているわ！",
	KyuchiFukakuHinoteOto = "あつっ！ 火だよ、火！ 誰か来てー！",
	KyuchiFukakuBunshinKonga = "狐白が、ふたり…！？ どっちが本物なの！？",
	KyuchiFukakuFukuheiKonga = "うわっ、後ろからも…！ 囲まれちゃったよ！",
	KyuchiOreiKonga = "ありがとう…！ 橋で、みんなを待ってるね",
	TaihiFuma1 = "くそっ、一度引く！",
	TaihiFuma2 = "ここは退く。風魔はまだ折れん",
	TaihiFuma3 = "隊をまとめて出直す",
	SaigoFuma1 = "兵が尽きたか…。ここまでだ",
	SaigoFuma2 = "これ以上は戦えん…。戦場を離れる",
	-- 名の無い甲賀の上忍（#159 の伊賀3 の仮の将。開発の仮の文で、本人の確定前。TaihiSerifu.luau の組 Koga）
	TaihiKoga1 = "ここは退く。城は渡さぬ",
	TaihiKoga2 = "立て直して、また来る",
	SaigoKoga1 = "兵が尽きたか…。甲賀の城へ下がる",
	-- 伊賀3 の甲賀の敵将 5 人の人物の組（#324 の本人の依頼 2026-12-05「岩爺と咲耶以外は操られておらず、岩爺の指示に従って
	-- 不本意ながら戦に参加してる体で」「一時たいひや撃破されたときの…セリフ、固有のものになおしてね」。開発の仮の文）。
	-- 5 人は再起しないので、戻ると約束する文は置かない（将が倒れて兵が残る間が一時退避、兵も尽きたら最終離脱）。
	-- NINJAMCP の公式設定から: 於兎 #006 は兎の口寄せで宇迦のライバル、宇迦 #015 は狐を使役しイズナの妹、おえん #036 は
	-- 実家が雑賀で甲賀へ修行に来ている、コンガ #030 は拳と影分身で甲賀のくのいちの指導役、イズナ #037 は飯綱の法で宇迦の姉。
	-- 口調と一人称は公式設定に無いので開発の案。コンガだけは本人の指定（2026-12-21 #584。やさしくて皆に振り回されている人。
	-- 一人称は僕。命令形と「〜ん」「〜ぞ」の武人の言い方は使わない。出る時の Iga3KongaDeru も同じ）
	-- 宇迦の 3 行と、上の Iga3Kishu・Iga3UkaDeru は、火の罠と大火計を外した後（#342）の伊賀3 に合わせて直した（#360。宇迦は狐火の伏兵で
	-- 紫苑を囲む。火の罠・大火計を言わない）
	TaihiOto1 = "もう…こんな戦、したくなかったのに",
	TaihiOto2 = "兎たち、下がって…！ これ以上は無理よ",
	SaigoOto1 = "負けたなんて…宇迦には、内緒にしてね",
	TaihiUka1 = "…これで、もう戦わずに済むのね",
	TaihiUka2 = "狐たち、もういいわ。お下がり",
	SaigoUka1 = "姉様…あとは、お願いします",
	TaihiOen1 = "はにゃー！自分の糸に絡まっちゃったにゃ…今日はもうおしまいにゃ",
	TaihiOen2 = "修行に来ただけなのに、こんな戦、聞いてないにゃ〜！",
	SaigoOen1 = "はにゃ…頭領、あんな怖い目をする人じゃなかったのに…",
	TaihiKonga1 = "いたた…いい腕だね。気の乗らない拳じゃ勝てないや",
	TaihiKonga2 = "分身も尽きちゃった…僕は下がるよ",
	SaigoKonga1 = "教え子たちに、合わせる顔がないよ…",
	SaigoKonga2 = "頭領、あんな人じゃないんだけどなあ…止めてあげて",
	TaihiIzuna1 = "管狐たち、戻って…。もう十分よ",
	TaihiIzuna2 = "…宇迦は、無事かしら",
	SaigoIzuna1 = "伊賀の人…頭領を、元に戻して",
	SaigoIzuna2 = "これで、やっと止まれる…",
	-- 味方で出る甲賀3 の最終離脱（#707）。宇迦の SaigoUka1 と対
	SaigoKoga3Izuna = "宇迦…あとは、お願いね",
	-- 人物の組（TaihiSerifu.luau の組を人物で引く。#229）。岩爺と咲耶は、一時退避でも最終離脱でも元気なく同じ文を言う
	-- （本人の依頼 2026-12-01「二人とも、元気なく『一時撤退する...』って言わせてね」。「...」は本人の言葉のまま）。
	-- 文は同じでも、一時退避と最終離脱で ID を分ける（順番待ちの扱いが違う。TaihiSerifu.luau の先頭）。人物ごとに直せるよう、
	-- 2 人の ID も分ける
	TaihiGanzi1 = "一時撤退する...",
	SaigoGanzi1 = "一時撤退する...",
	TaihiSakuya1 = "一時撤退する...",
	SaigoSakuya1 = "一時撤退する...",
	-- 狐白（#230 の PM判断 2026-12-01。本人の依頼 2026-12-01「こはくも、撃破時のセリフ変えて。こはくっぽくね」）。開発の仮の文で、
	-- 本人が直すときは #230 に書く。変わり身の術・刀・咲耶と双子（NINJAMCP #003）、操られている（docs/story/iga.md）、
	-- 今の 3 行（「邪魔。どいて。」ほか）の短く冷たい口調に合わせた。変わり身なら、倒したのにまた出てくる無限の追手の
	-- 狐白（#212）とも話が合う
	TaihiKohaku1 = "…それは変わり身。残念。",
	TaihiKohaku2 = "…退く。次は本物が行く。",
	SaigoKohaku1 = "…変わり身も尽きた。ここは引く。",
	SaigoKohaku2 = "…巻物は、必ずもらう。",
}

Serifu.definitions = definitions

-- イベントシーンの台本の行を戦闘中の台詞で送るときの台詞 ID「シーン ID.台本の ID」の、間の文字（KaishiKaiwa.serifuIdOf が
-- 使う。表の ID にもシーン ID にも台本の ID にも使わない文字）
Serifu.SCENE_KUGIRI = "."

-- 表の台詞のうち、物語の行（ステージの台本の、そのステージで1回だけ出す行）。待ちが重なっても早送りしない。
-- 伊賀第1ステージは本人の台本（docs/story/iga-1.md）の B 行（開始の S 行はシーンの行の形の ID で届く）。目標の指示（Mokuhyo）は台詞の枠に出さないので入れない。
-- 何度も出る汎用の行（一時退避 Taihi・名の無い上忍の最終離脱 Saigo・討ち取り Uchitori）、決着の締め台詞（戦闘を離れた後に
-- 1本だけ出る）、試験用の行（Shiken）は入れない
local monogatariIds: { [string]: true } = {
	Iga1B12 = true,
	Iga1B13 = true,
	Iga1B25 = true,
	Iga1B26 = true,
	Iga1B27 = true,
	Iga1B28 = true,
	Iga1B31 = true,
	Iga1B32 = true,
	Iga1B33 = true,
	Iga1B34 = true,
	Iga1B35 = true,
	Iga1B41 = true,
	Iga1B42 = true,
	-- 伊賀2 の新しい配置（#199 で 17 本ほどに絞った行と、後から足した行の全部で 21 本。出来事が重なっても押し出さない）。
	-- 脱出の締め（Iga2ShinDasshutsu と、続けるアトザの行 Iga2ShinDasshutsuAtoza1〜3。#237）は決着の後にサーバーが 1 本ずつ
	-- 送るので入れない
	-- 伊賀3（#252。仮の文）。決着の後に送る岩爺と勝利の行（Iga3GanziTaoreru・Iga3Shori1〜3）は入れない
	Iga3Kaishi1 = true,
	Iga3Kaishi2 = true,
	Iga3Kaishi3 = true,
	Iga3Kishu = true,
	Iga3Kojo = true,
	Iga3Sannomaru = true,
	Iga3Okukuruwa = true,
	Iga3Ninomaru1 = true,
	Iga3Ninomaru2 = true,
	Iga3Honmaru = true,
	Iga3DetaTosekiki = true,
	Iga3DetaShosha = true,
	Iga3DetaHiyadai = true,
	Iga3HataraitaTosekiki = true,
	Iga3HataraitaShosha = true,
	Iga3HataraitaHiyadai = true,
	Iga3OtoDeru = true,
	Iga3UkaDeru = true,
	Iga3OenDeru = true,
	Iga3KongaDeru = true,
	Iga3IzunaDeru = true,
	Iga3GanziDeru1 = true,
	Iga3GanziDeru2 = true,
	Iga3Sokogeki = true,
	-- 倒せない強敵が出た時と去る時の並び（#369。1 出撃 1 回。秒どおりに送る並びなので、待ちが重なっても短くしない）
	Iga3KyotekiDeruKohaku = true,
	Iga3KyotekiDeru = true,
	Iga3KyotekiSaruKohaku = true,
	Iga3KyotekiSaruAtoza = true,
	Iga3KyotekiSaruHayate = true,
	Iga2ShinKaishi2 = true,
	Iga2ShinKaishi3 = true,
	Iga2ShinKaishi7 = true,
	Iga2ShinKohakuSoguu = true,
	Iga2ShinKusenRei = true,
	Iga2ShinKusenYui = true,
	Iga2ShinKusenShion = true,
	Iga2ShinKusenAnne = true,
	Iga2ShinShurai2 = true,
	Iga2ShinShurai4 = true,
	Iga2ShinKyushutsu = true,
	Iga2ShinGobanGekiha = true,
	Iga2ShinKyushutsuShion = true,
	Iga2ShinKyushutsuAnne = true,
	Iga2ShinGoban2 = true,
	Iga2ShinGoban4 = true,
	Iga2ShinNanaban1 = true,
	Iga2ShinNanaban2 = true,
	Iga2ShinWana2 = true,
	Iga2ShinAtoza1 = true,
	Iga2ShinAtoza3 = true,
	-- 伊賀4（#416。1 出撃 1 回の行）。狐白の遭遇の一言（何度でも出る）・呪いの釘の一言（かかるたびに出る）・鉄砲頭の雨の
	-- 一言（隊ごとに出る）は入れない
	Iga4Kaishi1 = true,
	Iga4Kaishi2 = true,
	Iga4Kaishi3 = true,
	Iga4Issei1 = true,
	Iga4Issei2 = true,
	Iga4Issei3 = true,
	Iga4MonomiMikaeri = true,
	Iga4YodoMikaeri = true,
	Iga4KayakuMikaeri = true,
	Iga4MonomiSeiko = true,
	Iga4MonomiShippai = true,
	Iga4FuseKuru = true,
	Iga4Kuon = true,
	Iga4YodoSeiko = true,
	Iga4YodoShippai = true,
	Iga4KayakuSeiko = true,
	Iga4KayakuShippai = true,
	Iga4Tomoshibi = true,
	Iga4Inori = true,
	Iga4IchiyaInori = true,
	Iga4Inori2 = true,
	Iga4AmagoiSeiko = true,
	Iga4AmagoiShippai1 = true,
	Iga4AmagoiShippai2 = true,
	Iga4Uchu1 = true,
	Iga4Uchu2 = true,
	Iga4Yamazeme = true,
	Iga4BentenKohaku = true,
	Iga4Benten = true,
	-- 9 段の裏切り・追撃・10 段の決着（#415）
	-- 雑賀の将 5 人の出会いの一言（#502）
	Iga4KuonSoguu = true,
	Iga4BentenSoguu = true,
	Iga4SeoriSoguu = true,
	Iga4IchiyaSoguu = true,
	Iga4NagisaSoguu = true,
	Iga4KohakuTaoseru = true,
	Iga4KohakuKieta = true,
	Iga4Dan9Fukusho = true,
	Iga4Dan9Kuru = true,
	Iga4Dan9Magoichi = true,
	Iga4Dan9Ubau = true,
	Iga4TsuigekiSakuya = true,
	Iga4Dan10Kessen = true,
	Iga4Sokogeki = true,
	Iga4Dan10Atoza = true,
	-- 甲賀1（#590）。決着の後に送る負け・時間切れの行（Koga1Make・Koga1Jikan）は入れない
	Koga1Kaishi1 = true,
	Koga1Kaishi2 = true,
	Koga1Kaishi3 = true,
	Koga1Kaishi4 = true,
	Koga1Teki = true,
	Koga1Bunshin1 = true,
	Koga1Bunshin2 = true,
	Koga1Goko1 = true,
	Koga1Goko2 = true,
	Koga1Kusen = true,
	Koga1Goryu1 = true,
	Koga1Goryu2 = true,
	Koga1Goryu3 = true,
	-- 甲賀2（#671）。決着の後に送る負け・時間切れの行（Koga2Goei・Koga2Make・Koga2Jikan）は入れない
	Koga2Kaishi1 = true,
	Koga2Kaishi2 = true,
	Koga2Kaishi3 = true,
	Koga2Toka1 = true,
	Koga2Toka2 = true,
	Koga2Hashi0 = true,
	Koga2Goko = true,
	Koga2Wana1 = true,
	Koga2Wana2 = true,
	Koga2Sorou = true,
	Koga2Shinra = true,
	Koga2Hashi1 = true,
	Koga2Hashi2 = true,
	Koga2Fune1 = true,
	Koga2Fune2 = true,
	Koga2Sakuya1 = true,
	Koga2Ganzi2 = true,
	Koga2Seki1 = true,
	Koga2GokoSai1 = true,
	Koga2ShinraSai1 = true,
	Koga2Saki = true,
	Koga2Watari2 = true,
	-- 甲賀3（#698）。決着の後に送る負けの行（Koga3Make）は入れない
	Koga3Kaishi = true,
	Koga3Rusu1 = true,
	Koga3Rusu2 = true,
	Koga3SotoJin = true,
	Koga3Shinobi = true,
	Koga3Doko1 = true,
	Koga3Doko2 = true,
	Koga3MonAki = true,
	Koga3Shion = true,
	Koga3Yui = true,
	Koga3Anne = true,
	Koga3NakaToride = true,
	Koga3Kakei = true,
	Koga3Shimai1 = true,
	Koga3Shimai2 = true,
	Koga3Enjo = true,
	Koga3KanaOni = true,
	Koga3Sekishusai = true,
	Koga3Taimatsu = true,
	Koga3Hayate = true,
	Koga3Rei = true,
}

Serifu.monogatariIds = monogatariIds

-- 表の台詞のうち、「先に出す」台詞（#365。起きた瞬間に本人が状況を言う台詞で、後ろへ回ると続く知らせより遅れて意味が
-- 無くなる行）。戦闘中の台詞の順番待ちで、待っている一般の台詞・物語の行・目標の指示より前へ入り、出ている一般の台詞を
-- 切り上げて出す（決まりは TaihiSerifu.luau の ichi・kiriageOf・fudaDake、動かすのはクライアントの SerifuController）。
-- 発する側（サーバー）は印を送らず、台詞 ID で決まる。窮地の不覚の台詞（Kyuchi.luau の FUKAKU。全部ここに持つ。
-- Kyuchi.spec.luau）と、総攻撃の前の首領の一言（#577）。足すときはこの表に ID を書くだけ
local sakidashiIds: { [string]: true } = {
	-- 甲賀1 の咲耶の苦戦の一言（#654）。ほかの台詞が並んでいても、続く「咲耶が危ない！ 救援を」より先に出す
	Koga1Kusen = true,
	-- 総攻撃の前の首領の一言（#577。本人 2026-12-19「総攻撃する前に、各ステージの首領から一言欲しい」。後ろへ回ると
	-- 「敵軍が総攻撃を開始！」の札より後になるので、待っている台詞を追い越して出す）
	Iga3Sokogeki = true,
	Iga4Sokogeki = true,
	KyuchiFukakuFukuheiRei = true,
	KyuchiFukakuKitsunebiShion = true,
	KyuchiFukakuItoRei = true,
	KyuchiFukakuItoShion = true,
	KyuchiFukakuItoKarma = true,
	KyuchiFukakuItoYui = true,
	KyuchiFukakuItoAtoza = true,
	KyuchiFukakuItoAun = true,
	KyuchiFukakuItoAnne = true,
	KyuchiFukakuFuseTeppoAnne = true,
	KyuchiFukakuFuseTeppoSakuya = true,
	KyuchiFukakuFuseTeppoShion = true,
	KyuchiFukakuFukuheiAtoza = true,
	KyuchiFukakuFukuheiAun = true,
	KyuchiFukakuFukuheiKarma = true,
	KyuchiFukakuFukuheiOto = true,
	KyuchiFukakuFukuheiUka = true,
	KyuchiFukakuRakusekiUka = true,
	KyuchiFukakuHinoteOto = true,
	KyuchiFukakuBunshinKonga = true,
	KyuchiFukakuFukuheiKonga = true,
	-- 甲賀2 の罠が開いた時の 2 行と、橋が落ちる前の 1 行・落ちた後の 3 行、別れ際の岩爺の 2 行（#671）、船が陣に着けられず関へ向かう時の
	-- 2 行（#678）。目標の札や囲まれた将の一言より先に出す
	Koga2Wana1 = true,
	Koga2Wana2 = true,
	Koga2Sorou = true,
	Koga2Shinra = true,
	Koga2Hashi1 = true,
	Koga2Hashi2 = true,
	Koga2Fune2 = true,
	Koga2Seki1 = true,
	Koga2Saki = true,
	Koga2Watari2 = true,
	-- 甲賀3 の、伊賀の主力が戻る知らせの 2 行（#698）。落とした陣が取り返される前に、誰が来るのかを読ませる
	Koga3Taimatsu = true,
	Koga3Hayate = true,
}

Serifu.sakidashiIds = sakidashiIds

-- 表の台詞のうち、策の段が済んだ時の台詞（#472）。Kekka は成否の台詞で、札「物見 成功」の後に出す（順は ObiJun.luau の
-- 「策が済んだ時の順」、動かすのはクライアントの SerifuController）。札の欄 sakuFuda のある段の、成否の最初の行をここに書く。
-- Mikaeri は次の策の見返りの一言（#477。段の効果 Serifu の欄 mikaeriDan の行）で、成否の台詞の直後に出す
export type SakuSerifu = "Kekka" | "Mikaeri"
local sakuIds: { [string]: SakuSerifu } = {
	Iga4MonomiSeiko = "Kekka",
	Iga4MonomiShippai = "Kekka",
	Iga4YodoSeiko = "Kekka",
	Iga4YodoShippai = "Kekka",
	Iga4KayakuSeiko = "Kekka",
	Iga4KayakuShippai = "Kekka",
	Iga4Inori = "Kekka",
	Iga4AmagoiSeiko = "Kekka",
	Iga4AmagoiShippai1 = "Kekka",
	Iga4MonomiMikaeri = "Mikaeri",
	Iga4YodoMikaeri = "Mikaeri",
	Iga4KayakuMikaeri = "Mikaeri",
}

-- 台詞 ID の文。表に無ければ nil
function Serifu.textOf(id: string): string?
	return definitions[id]
end

-- 台詞 ID の文を言語ごとの表（MojiHyoSerifu）から引くキー。イベントシーンの台本の行は「シーン ID.台本の ID」の台詞 ID
-- （KaishiKaiwa.serifuIdOf）で引く
function Serifu.keyOf(id: string): string
	return `Serifu.{id}`
end

-- 画面に出す文。台詞 ID id の行が言語ごとの表にあれば、その言語（省くと今の言語）の文。無ければ text（台本の日本語の文）の
-- まま（英訳がまだ無い行。落とさない）。出す時に呼ぶ（引いた文を覚えておくと、言語が決まる前の文が残る）
function Serifu.hyojiOf(id: string, text: string, gengo: Moji.Gengo?): string
	return Moji.hiku(gengo or Moji.gengo(), Serifu.keyOf(id), { kawari = text })
end

-- 表の台詞 ID の文の符号（サーバーが、今ある Attribute・Remote の文字列の欄で文の代わりに送る。読む側は Moji.toku で
-- 今の言語の文に組む。表に行が無ければ日本語の文のまま出る）。表に無い ID は nil。
-- 戦闘中の台詞は台詞 ID を送るので使わない。日本語の文そのものを Attribute に書いている目標の文（MokuhyoService・
-- DankaiService の Dankai.MOKUHYO_ATTRIBUTE）を替える時の口で、読む側（今の目標の行・知らせの並び）が toku を通してから使う
function Serifu.fugoOf(id: string): string?
	local text = definitions[id]
	return if text then Moji.namaeFugo(Serifu.keyOf(id), text) else nil
end

-- 戦闘中の台詞の枠に出す話者の名前。senjoName は、話者が今の戦場の上忍か首領のときの上忍のデータの名前（Jonin の
-- displayName。首領の表記はもう付いているので、ここで重ねて足さない）。戦場にいない NPC と、プレイヤーが使う
-- キャラクター（上忍と首領の顔ぶれには入らない）はキャラクターの表示名、定義に無い ID は ID のまま
function Serifu.speakerNameOf(characterId: string, senjoName: string?): string
	if senjoName and senjoName ~= "" then
		return senjoName
	end
	local character = Characters.get(characterId)
	return if character then character.displayName else characterId
end

-- 同じ名前の符号（サーバーが Remotes.PlaySerifu の話者の名前の欄で送り、クライアントが Moji.toku で今の言語の名前にする）。
-- senjoFugo は、話者が今の戦場の上忍か首領のときの話者の欄の名前の符号（Characters.washaFugoOf）。日本語で解くと
-- speakerNameOf と同じ名前になる
function Serifu.speakerFugoOf(characterId: string, senjoFugo: string?): string
	if senjoFugo and senjoFugo ~= "" then
		return senjoFugo
	end
	return Characters.nameFugoOf(characterId)
end

-- 台詞 ID が物語の行か。開始の会話を戦闘の画面で流すときのシーンの行（「シーン ID.台本の ID」の形。KaishiKaiwa.serifuIdOf）
-- と、表の物語の行（monogatariIds）。ほかの行と、表に無い ID は false
function Serifu.isMonogatari(id: string): boolean
	return monogatariIds[id] == true or string.find(id, Serifu.SCENE_KUGIRI, 1, true) ~= nil
end

-- 台詞 ID が「先に出す」台詞か（sakidashiIds）。ほかの行と、表に無い ID は false
function Serifu.isSakidashi(id: string): boolean
	return sakidashiIds[id] == true
end

-- 策の段が済んだ時の台詞（sakuIds）の種類。ほかの行と、表に無い ID は nil
function Serifu.sakuOf(id: string): SakuSerifu?
	return sakuIds[id]
end

-- 台詞 ID が台本の「間」（何も出さずに枠を空ける行）なら、空けておく秒数。ほかは nil
function Serifu.maOf(id: string): number?
	return Config.Serifu.Ma[id]
end

-- 文 text が無言の字幕か（「...」「…」だけの文。台本に書かれた、喋らない人物の字幕）
function Serifu.isMugonBun(text: string?): boolean
	if text == nil or text == "" then
		return false
	end
	local nokori = (string.gsub((string.gsub(text, "…", "")), "%.", ""))
	return nokori == ""
end

-- 台詞 ID の文が無言の字幕か
function Serifu.isMugonJimaku(id: string): boolean
	return Serifu.isMugonBun(definitions[id])
end

-- ステージで黙らせる人物（Stages.luau の mugon）に、台本が書いた一言の台詞 ID（本人の改稿 2026-11-24。開始の狐白
-- 「滅びの術の巻物...出しなさい...」と、同じ日の本人の依頼の、狐白に初めて近づいたときの「邪魔。どいて。」）。黙らせるのは
-- 倒れたときの台詞で、台本の行はここに書いて出す。今黙らせるのは甲賀1・2 の狐白の分身（台本の一言は無い）と、甲賀3 の令
-- （#698。倒れた時の言葉は勝った後のシーンに任せる）
local MUGON_NO_HITOKOTO: { [string]: boolean } = {
	Iga2ShinKaishi3 = true,
	Iga2ShinKohakuSoguu = true,
	-- 無限の追手の出撃の時の一言（#212。本人の依頼 2026-11-29）
	Iga2ShinOiteMugen = true,
	-- 甲賀3 の令（#698。Koga3Rusu1 は #707）
	Koga3Rusu1 = true,
	Koga3Shinobi = true,
	Koga3Enjo = true,
	Koga3Rei = true,
}

-- 台詞 ID の行を、ステージで黙らせる人物が話者にできるか。無言の字幕か、台本が書いた一言だけ
function Serifu.mugonGaIeru(id: string): boolean
	return Serifu.isMugonJimaku(id) or MUGON_NO_HITOKOTO[id] == true
end

-- 文の長さ（文字の数）。日本語の1文字を1と数える
function Serifu.length(text: string): number
	return utf8.len(text) or #text
end

-- 見せておく時間の値の組を替える名前を書く workspace の Attribute の名前（窓口の SetSerifuJikan が書く）
Serifu.JIKAN_ATTRIBUTE = "SerifuJikan"
-- 値の組の名前。Ima は Config.luau の Serifu 節の今の値、Mae は延ばす前の値（同じ節の Mae）
Serifu.jikanNames = { "Ima", "Mae" }

-- 今使っている値の組
local jikan: Config.SerifuJikan = Config.Serifu

-- 値の組を name（Attribute の値）のものに替え、替えた後の名前を返す。"Mae" のほか（nil を含む）は今の値
function Serifu.kirikae(name: unknown): string
	if name == "Mae" then
		jikan = Config.Serifu.Mae
		return "Mae"
	end
	jikan = Config.Serifu
	return "Ima"
end

-- 今使っている値の組
function Serifu.jikanOf(): Config.SerifuJikan
	return jikan
end

-- 会話窓で、文を全部出し終えるまでの秒数
function Serifu.typingTime(text: string): number
	return Serifu.length(text) * Config.Serifu.CharInterval
end

-- 会話窓で、文を出し始めてから次の台詞へ送るまでの秒数
function Serifu.lineTime(text: string): number
	return Serifu.typingTime(text) + jikan.HoldTime + Serifu.length(text) * jikan.HoldPerChar
end

-- 発する側が渡す「出しておく秒」（#365。Remotes.PlaySerifu の 6 つ目。SerifuService.play の byo）として正しいか。
-- 0 より大きい有限の数だけ
function Serifu.isDashiByo(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

-- 戦闘中の台詞を1本出しておく秒数。BattleKijunMoji 文字までは BattleTime、超えた1文字ごとに BattlePerChar を足して
-- BattleTimeMax で止める。machi は出し始めるときに後ろで待っている台詞の数（省くと 0）で、BattleIsogiMachi 本以上なら
-- 文の長さによらず BattleIsogiTime（延ばした分で古い戦況を後ろへ残さない）。monogatari が true の行（物語の行。isMonogatari）は
-- 待ちの数で短くせず、文の長さの秒数のまま。
-- shitei は、発する側が渡した「出しておく秒」（#365。isDashiByo）。あれば、文の長さにも待ちの数にもよらずその秒
-- （続けて送る台詞の間隔に合わせて次へ送る）。省くか正しくなければ今までどおり
function Serifu.battleTime(text: string, machi: number?, monogatari: boolean?, shitei: number?): number
	if shitei ~= nil and Serifu.isDashiByo(shitei) then
		return shitei
	end
	if not monogatari and (machi or 0) >= jikan.BattleIsogiMachi then
		return jikan.BattleIsogiTime
	end
	local nobi = math.max(Serifu.length(text) - jikan.BattleKijunMoji, 0) * jikan.BattlePerChar
	return math.min(jikan.BattleTime + nobi, math.max(jikan.BattleTimeMax, jikan.BattleTime))
end

-- 戦闘中の台詞の順番待ちに台詞を足す。index を渡すとその位置へ入れ、省くと末尾へ足す（入れる位置は TaihiSerifu.ichi）。
-- 上限 max（省くと Config.luau の Serifu 節の BattleQueueMax）を超えたら古いものから捨て、捨てた数を返す。queue を書き換える
function Serifu.enqueue<T>(queue: { T }, item: T, index: number?, max: number?): number
	table.insert(queue, index or #queue + 1, item)
	local dropped = 0
	while #queue > (max or Config.Serifu.BattleQueueMax) do
		table.remove(queue, 1)
		dropped += 1
	end
	return dropped
end

-- 戦闘中の台詞の順番待ち（クライアントの SerifuController が持つ）。台詞を順に出す処理は1つだけ動かし、始めたときの
-- 番号（generation）を覚えて、台詞を1本出し終えるたびに今の番号と比べる。戦闘のフェーズを離れて順番待ちを捨てると
-- 番号が進むので、捨てる前に始めた古い処理が待ちから覚めても、古い台詞を出し直さず、次の戦闘の台詞を出している
-- 新しい処理の枠も隠さない（#125 の PM判断 2026-10-29 朝）
export type BattleQueue<T> = {
	-- 出す前の台詞（出している1本は入らない）
	items: { T },
	-- 捨てるたびに 1 進む番号
	generation: number,
	-- 台詞を順に出す処理が動いているか
	running: boolean,
}

function Serifu.newBattleQueue<T>(): BattleQueue<T>
	return { items = {}, generation = 0, running = false }
end

-- 順番待ちに台詞を足す（index の位置か末尾へ。上限を超えたら古いものから捨てる。enqueue）。台詞を順に出す処理を新しく
-- 始めるときはその処理の番号を、もう動いていれば nil を返す
function Serifu.push<T>(queue: BattleQueue<T>, item: T, index: number?, max: number?): number?
	Serifu.enqueue(queue.items, item, index, max)
	if queue.running then
		return nil
	end
	queue.running = true
	return queue.generation
end

-- 始めたときの番号が generation の処理が、まだ今の順番待ちの処理か（捨てられていないか）
function Serifu.isCurrent<T>(queue: BattleQueue<T>, generation: number): boolean
	return queue.generation == generation
end

-- 始めたときの番号が generation の処理が次に出す台詞を、順番待ちから取り出す。捨てられた後の古い処理には何も渡さず
-- nil（今の処理の台詞を横取りさせない）。順番待ちが空なら nil を返し、処理が終わったことにする
function Serifu.nextOf<T>(queue: BattleQueue<T>, generation: number): T?
	if not Serifu.isCurrent(queue, generation) then
		return nil
	end
	local item = table.remove(queue.items, 1)
	if item == nil then
		queue.running = false
	end
	return item
end

-- 順番待ちを捨てる。番号を進め、動いている処理は終わったことにする（次に届いた台詞で新しい処理を始める）。
-- 捨てた台詞の数（出している1本は入らない）を返す
function Serifu.discard<T>(queue: BattleQueue<T>): number
	local count = #queue.items
	table.clear(queue.items)
	queue.generation += 1
	queue.running = false
	return count
end

-- PartyState のフェーズが before から after に変わったとき、戦闘中の台詞を捨てるか。戦闘のフェーズを離れたとき
-- （決着で終了のイベントシーンかリザルトへ、出撃したメンバーが全員抜けてロビーへ）だけ捨てる。ロビー・イベントシーン・
-- リザルトの間に届いた台詞（窓口の PlaySerifu）は、そのフェーズの間はふだんどおり出す
function Serifu.leftBattle(before: string?, after: string?): boolean
	return before == "Battle" and after ~= "Battle"
end

return Serifu
