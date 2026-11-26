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
--   「敵首領」「味方首領 ハヤテ」。#119 の PM判断 10/21 21:18）、それ以外はキャラクターの表示名。サーバーが決めて送る
-- - 戦況に合わせて出す台詞（戦況の台詞）の、きっかけ・話者・表情は SenkyoSerifu.luau の表に台詞 ID で置く
-- - 送りの速さと表示時間は Config.luau の Serifu 節にある。見せておく時間の値の組（Config.SerifuJikan）は、窓口の
--   SetSerifuJikan が workspace の Attribute（JIKAN_ATTRIBUTE）に書いた名前で、延ばす前の値（Mae）に替えて読み比べられる
--   （kirikae。サーバーは窓口が、クライアントは SerifuController が Attribute を読んで呼ぶ）

local Characters = require("./Characters")
local Config = require("./Config")

local Serifu = {}

local definitions: { [string]: string } = {
	-- 試験用の台詞。窓口の PlaySerifu で表示を確かめる
	ShikenTsujo = "戦の手を止めずに、この台詞を読めるか確かめる。",
	ShikenTanshuku = "参る！",
	ShikenNagai = "長い台詞が枠からはみ出さずに折り返されるか確かめるための台詞。峠を越えてきた風魔の先陣は、すでに門前の近くまで迫っている。持ちこたえろ。",

	-- 再起できない敵将の最終撃破（討ち取り）で、撃破したプレイヤーのキャラクターが言う（#138 の PM判断 2026-10-23 20:10。
	-- 本人指定の文。出すのはサーバーの UchitoriService。文字の表示だけで、音声はまだ無い）
	Uchitori = "敵将、討ち取った！！",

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
	ShikenKishinka = "鬼神化の力、見せてやる！",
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
	-- 伊賀2「伊賀の城 炎上」の灰箱の段階の目標（#159。Dankai.luau。台本ができるまでの仮の文。人物の名は仮の役の表示名。#195 で「仮」を外した）
	DankaiIga2Shurai = "大手門の狐白を撃破せよ！",
	DankaiIga2Kyushutsu = "奥御殿の咲耶を撃破し、令たちを救出せよ！",
	DankaiIga2Dasshutsu = "搦手門から城を脱出せよ！",
	-- 伊賀2 の新しい配置の灰箱の段階の目標（#159 の PM判断 2026-11-20。Dankai.luau の Iga2Shin。仮の文）
	DankaiIga2ShinShurai = "味方拠点の咲耶と狐白を撃破せよ！",
	DankaiIga2ShinKyushutsu = "三の砦と四の砦を落とし、餡音と紫苑を救え！",
	DankaiIga2ShinGoban = "二の門を抜けて五の砦へ進め！",
	DankaiIga2ShinGobanGekiha = "五の砦の岩爺と上忍2人を撃破せよ！",
	DankaiIga2ShinNanaban = "三の門を抜けて七の砦へ進め！",
	DankaiIga2ShinNanabanGekiha = "岩爺・咲耶・狐白を撃破せよ！",
	-- 終盤の延長（2026-11-27）。罠の番の間は罠を明かさない（脱出の段と同じ文）
	DankaiIga2ShinWana = "最後の門を抜けて脱出せよ！",
	DankaiIga2ShinWanaGekiha = "敵将を撃破せよ！",
	DankaiIga2ShinDasshutsu = "最後の門を抜けて脱出せよ！",
	-- 伊賀2 の新しい配置の戦闘中の台詞（本人が清書した台本「2. 伊賀の城 炎上」の台詞のとおり。2026-11-23。2026-11-24 09:24 の
	-- 本人の改稿で 7 行を替えた。句読点・空白・「...」と「…」の使い分けも原文のまま。きっかけと話者は SenkyoSerifu.luau の
	-- Iga2Shin、脱出の締めは Ketchaku.luau の stageShime、写しは docs/map/iga-2.md）。咲耶・岩爺の「...」は、台本に書かれた
	-- 無言の字幕（isMugonJimaku）。開始の狐白の一言（Kaishi3）は、黙らせる人物に台本が書いた 1 行（mugonGaIeru）
	Iga2ShinKaishi1 = "なに？ また風魔が攻めてきただと！？",
	Iga2ShinKaishi2 = "いや、今度は甲賀の忍びもいる？？ どういうつもりだ、咲耶！ 狐白！",
	Iga2ShinKaishi3 = "滅びの術の巻物...出しなさい...",
	Iga2ShinKaishi4 = "...",
	-- 台本の「ウェイト2s」。何も出さずに枠を空ける行（秒数は Config.luau の Serifu 節の Ma。maOf）
	Iga2ShinKaishiMa = "",
	Iga2ShinKaishi5 = "母様、わたしの後ろへ。さあ、かかってきなさい！！",
	Iga2ShinKaishi6 = "結、無理しないで！",
	Iga2ShinKaishi7 = "とりあえず、場内にいる令さまたちを救い出せ！",
	-- 初めての出会いの一言（本人の依頼 2026-11-24「狐白の初遭遇に一度『邪魔。どいて。』程度を追加。令/結組・餡音・紫苑の
	-- それぞれ初接触に一度、救援への感謝を追加」。本人の台本にも同じ行を足した）。狐白は最初の個体に近づいたとき、
	-- 3 組は助ける前に近づいたときの 1 回だけ。助けた後の礼（Shurai1・Anne1・Shion1）と文が重ならない言い方にする
	Iga2ShinKohakuSoguu = "邪魔。どいて。",
	Iga2ShinSesshokuYui = "助太刀ありがとう！ 一緒に母様を守って！",
	Iga2ShinSesshokuAnne = "わっ、来てくれたの！？ ありがと〜！ 待ってたよ〜！",
	Iga2ShinSesshokuShion = "来てくれたんですね…！ 恩に着ます…！",
	Iga2ShinShurai1 = "助かったわ、ありがとう。",
	Iga2ShinShurai2 = "結、巻物を持って！ 逃げるわよ！",
	Iga2ShinShurai3 = "母様！ 餡音ちゃんが三の砦、紫苑が四の砦で囲まれてる！",
	Iga2ShinShurai3Anne = "母様！ 餡音ちゃんがまだ三の砦で囲まれてる！",
	Iga2ShinShurai3Shion = "母様！ 紫苑がまだ四の砦で囲まれてる！",
	Iga2ShinAnne1 = "危なかった〜…なーんて！ ここからはワタシに全部任せなさーい！",
	Iga2ShinAnne2 = "調子に乗るのは城を出てから！ はぐれないでね！",
	Iga2ShinShion1 = "ありがとう... 助かった",
	Iga2ShinShion2 = "怪我はない？ 紫苑",
	Iga2ShinKyushutsu = "これで四人そろったね。みんな！ 行くわよ！",
	Iga2ShinGoban1 = "ひっ…三人も…！ こ、こっちを見てます…！",
	-- 五の砦と七の砦の令と結の行は、本人の依頼 2026-11-27（岩爺への呼びかけをハヤテから娘の令へ。操られていると令が気づき、
	-- 七の砦で咲耶も同じだと結と令が気づく。文は本人が承認した案）
	Iga2ShinGoban2 = "お父様！ なんで…！？",
	Iga2ShinGoban3 = "...",
	Iga2ShinGoban4 = "目が虚ろ…。お父様、誰かに操られているのね",
	Iga2ShinNanaban = "また あんたたち！？ 巻物はわたさない！",
	Iga2ShinNanaban2 = "…咲耶も、様子がおかしい。母様、咲耶も同じよ！",
	Iga2ShinNanaban3 = "ええ。二人とも、自分の意思じゃない",
	Iga2ShinMon4 = "門が開いた！ 一番乗りはいただき〜！",
	-- 終盤の延長（2026-11-27）の台詞。本人が承認した仮の文（NINJAMCP #013・#016 と伊賀1 の物語をもとにした案。本人の清書で
	-- 替わる）。きっかけは SenkyoSerifu.luau の Iga2Shin
	-- 罠が閉じた時（段 Wana が済んだ）: 結 → 令 → 岩爺の無言の字幕
	Iga2ShinWana1 = "おじい様が、三人…！？",
	Iga2ShinWana2 = "お父様の幻術よ。惑わされないで！",
	Iga2ShinWana3 = "...",
	-- アトザが門を開けた時（段 WanaGekiha が済んだ）: アトザの 3 行
	Iga2ShinAtoza1 = "伊賀の忍、無事か！ 門は開けた、俺の兵に続け！",
	Iga2ShinAtoza2 = "狐白まで伊賀を攻めるとは…。風魔はどうなっているんだ",
	Iga2ShinAtoza3 = "アウンの不義理に、この始末だ。借りはここで返す！",
	Iga2ShinDasshutsu = "全員いるね、よかった…。餡音、勝ち名乗りは後！",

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
	TaihiFuma1 = "くそっ、一度引く！",
	TaihiFuma2 = "ここは退く。風魔はまだ折れん",
	TaihiFuma3 = "隊をまとめて出直す",
	SaigoFuma1 = "兵が尽きたか…。ここまでだ",
	SaigoFuma2 = "これ以上は戦えん…。戦場を離れる",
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
	-- 伊賀2 の新しい配置（本人の清書の台本。2026-11-23）。開始は 7 行と間と目標で順番待ちの上限を超えるので、押し出さない。
	-- 脱出の締め（Iga2ShinDasshutsu）は決着の後に 1 本だけ出るので入れない
	Iga2ShinKaishi1 = true,
	Iga2ShinKaishi2 = true,
	Iga2ShinKaishi3 = true,
	Iga2ShinKaishi4 = true,
	Iga2ShinKaishiMa = true,
	Iga2ShinKaishi5 = true,
	Iga2ShinKaishi6 = true,
	Iga2ShinKaishi7 = true,
	Iga2ShinKohakuSoguu = true,
	Iga2ShinSesshokuYui = true,
	Iga2ShinSesshokuAnne = true,
	Iga2ShinSesshokuShion = true,
	Iga2ShinShurai1 = true,
	Iga2ShinShurai2 = true,
	Iga2ShinShurai3 = true,
	Iga2ShinShurai3Anne = true,
	Iga2ShinShurai3Shion = true,
	Iga2ShinAnne1 = true,
	Iga2ShinAnne2 = true,
	Iga2ShinShion1 = true,
	Iga2ShinShion2 = true,
	Iga2ShinKyushutsu = true,
	Iga2ShinGoban1 = true,
	Iga2ShinGoban2 = true,
	Iga2ShinGoban3 = true,
	Iga2ShinGoban4 = true,
	Iga2ShinNanaban = true,
	Iga2ShinNanaban2 = true,
	Iga2ShinNanaban3 = true,
	Iga2ShinMon4 = true,
	Iga2ShinWana1 = true,
	Iga2ShinWana2 = true,
	Iga2ShinWana3 = true,
	Iga2ShinAtoza1 = true,
	Iga2ShinAtoza2 = true,
	Iga2ShinAtoza3 = true,
}

Serifu.monogatariIds = monogatariIds

-- 台詞 ID の文。表に無ければ nil
function Serifu.textOf(id: string): string?
	return definitions[id]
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

-- 台詞 ID が物語の行か。開始の会話を戦闘の画面で流すときのシーンの行（「シーン ID.台本の ID」の形。KaishiKaiwa.serifuIdOf）
-- と、表の物語の行（monogatariIds）。ほかの行と、表に無い ID は false
function Serifu.isMonogatari(id: string): boolean
	return monogatariIds[id] == true or string.find(id, Serifu.SCENE_KUGIRI, 1, true) ~= nil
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
-- 倒れたときの汎用の台詞と退避・撤退の札で、台本の行はここに書いて出す
local MUGON_NO_HITOKOTO: { [string]: boolean } = {
	Iga2ShinKaishi3 = true,
	Iga2ShinKohakuSoguu = true,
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

-- 戦闘中の台詞を1本出しておく秒数。BattleKijunMoji 文字までは BattleTime、超えた1文字ごとに BattlePerChar を足して
-- BattleTimeMax で止める。machi は出し始めるときに後ろで待っている台詞の数（省くと 0）で、BattleIsogiMachi 本以上なら
-- 文の長さによらず BattleIsogiTime（延ばした分で古い戦況を後ろへ残さない）。monogatari が true の行（物語の行。isMonogatari）は
-- 待ちの数で短くせず、文の長さの秒数のまま
function Serifu.battleTime(text: string, machi: number?, monogatari: boolean?): number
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
