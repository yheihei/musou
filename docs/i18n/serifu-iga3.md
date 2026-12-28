# 伊賀第3ステージの台詞の対訳表

伊賀第3ステージ「甲賀の城 総攻め」（`Iga3`）で出る台詞の英訳（#421）。
このステージで出る台詞は 104 行で、うち 67 行をここで足した。残りの 37 行は伊賀1・2・4 と同じ行で、それぞれの表にある（下の「ほかの表にある行」）。
原稿は [`docs/map/iga-3.md`](../map/iga-3.md) と `Serifu.luau` で、日本語の文は 1 文字も変えていない。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 英訳の正は `src/shared/MojiHyoSerifu.luau` の行の 3 つ目（`{ キー, 日本語, 英語 }`）。画面はこの表から引く
- 直すのは 2 か所: `MojiHyoSerifu.luau` の行と、下の表の同じ行。食い違いを見張るテストは無い
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）。波かっこと縦棒は書かない
- 日本語の文は `Serifu.luau` が元で、表の日本語は写し。日本語を直したら `MojiHyoSerifu.luau` の 2 つ目も直す
- 仕組み（キーの形・出す文を引く口・話者の名前・時間の決め方）は [serifu-iga1.md](serifu-iga1.md) の「仕組み」と同じ

会話のシーンは、このステージに無い（`Stages.luau` の `eventScenes` が空）。負けた時の締め台詞も無い。
段の目標の文（`DankaiIga3*` の 7 行）は画面の文字で、`MojiHyoHud.luau` にある（#420。[hud.md](hud.md) の「段階の目標（伊賀3）」）。

## 口調

| 話者 | 英語の書き方 |
|---|---|
| ハヤテ（Hayate） | 伊賀1・2 と同じ。落ち着いた命令と断定 |
| アトザ（Atoza） | 伊賀1・2 と同じ。首領の重さ、短縮形なしの短い言い切り |
| カルマ（Karma） | 伊賀1 と同じ。静かで丁寧、短縮形なし |
| アウン（Aum） | 伊賀1 と同じ。荒い命令 |
| 令（Rei） | 伊賀2 と同じ。落ち着いた言い方、短縮形は少なめ。お父様は Father |
| 結（Yui） | 伊賀2 と同じ。明るい話し言葉、短縮形を使う |
| 餡音（Anne） | 伊賀2 と同じ軽口 |
| 紫苑（Shion） | 伊賀2 と同じ。怯えた丁寧な言い方、短縮形なし。悲鳴は Eek |
| 狐白（Kohaku） | 伊賀2 と同じ。`...` で始まる短く冷たい言い切り |
| 岩爺（Ganzi） | 倒れて正気に戻った老人。戸惑いと詫び |
| 於兎（Oto） | 甲賀の敵将。優しい詫び言、短縮形を使う（Sorry・okay?） |
| 宇迦（Uka） | 甲賀の敵将。品のよい言い方、短縮形なし。姉のイズナは Sister |
| おえん（Oen） | 甲賀の敵将。ドジっ子猫娘（はにゃー、語尾にゃ。Nyah, nya~） |
| コンガ（Konga） | 甲賀の敵将。くのいちの指導役。やさしくて皆に振り回されている人の話し言葉、短縮形を使う。命令形にしない（#584。日本語の一人称は僕） |
| イズナ（Izuna） | 甲賀の敵将。静かな姉の言い方 |
| 名の無い甲賀の上忍 | 硬く短い言い切り（伊賀1 の名の無い伊賀の上忍と同じ硬さ） |

## 用語

| 日本語 | 英語 | 根拠 |
|---|---|---|
| 頭領 | chief | 開発の訳案（glossary.md に足した）。甲賀の者が岩爺を呼ぶ言い方。首領の Commander と分けた |
| 岩爺様 | Lord Ganzi | 「様」は伊賀1 のカルマの Lord と同じ扱い |
| クリプト絵巻 | scrolls | 開発の訳案（glossary.md に足した）。絵巻は scroll（決定 PM 2026-12-08） |
| 滅びの術 | jutsu of ruin | 開発の訳案（glossary.md に足した）。伊賀1 の the scroll of ruin に合わせた |
| 巻物 | scroll | 伊賀2 と同じ |
| 管狐 | pipe foxes | 開発の訳案（glossary.md に足した） |
| 狐火 | foxfire | names.md の `Character.KariKakomi2.Name`（Foxfire Leader） |
| 糸 | threads | 伊賀4 の表の `KyuchiOreiKarma` と、names.md の Thread Leader |
| 分身 | doubles | 伊賀4 の `Iga4NagisaSoguu`（影分身） |
| 大手門・搦手門・水門 | Front Gate・Back Gate・Water Gate | names.md の「伊賀3」 |
| 曲輪・奥の曲輪・二の丸・本丸 | bailey・Rear Bailey・Second Bailey・Inner Bailey | names.md の `Kyoten.Iga3.*` と、hud.md の段の目標 |
| 投石機・衝車・火矢台 | catapult・ram・arrow rack | hud.md の `Heiki.Iga3.*`。台詞の中は小文字、衝車は短い形 |
| 兵糧庫 | granary | 秘計の `Hikei.Hyoroko.Name`（Granary） |
| 不覚 | careless | 伊賀4 の不覚の台詞と同じ |
| 甲賀の城 | Koga Castle | names.md の `Stage.Iga3.Name` |

## 対訳表

### 開始（3 行）

`SenkyoSerifu.luau` の `Iga3` のきっかけ `Kaishi`。ハヤテ → アトザ → 令の順に出て、続けて最初の段の目標が出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga3Kaishi1` | ハヤテ | 岩爺を止めて、正気に戻す！ 三手に分かれて攻めるぞ！ | We'll stop Ganzi and free his mind! Attack on three fronts! | 正気に戻すは free his mind（操られている）。本人の文（#385） |
| `Serifu.Iga3Kaishi2` | アトザ | 大手は風魔が受け持つ。伊賀への借りは、ここで返す | Fuma takes the Front Gate. Here we repay our debt to Iga. | 大手は Front Gate。借りは伊賀1・2 と同じ debt |
| `Serifu.Iga3Kaishi3` | 令 | お父様…今、行きます | Father... I am coming now. | お父様は Father |

### 段の進み（7 行）

段が済んだ時（次の段の目標と一緒）に 1 本。`Iga3Ninomaru1` と `Iga3Ninomaru2` は、6 段でイズナを倒して二の丸門が開いた時。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga3Kishu` | カルマ | 竹林に伏兵、沢に狐の影…。よく見えている。返り討ちにするぞ。 | Ambush in the bamboo, foxes by the creek... I see it all. We strike back. | 竹林は bamboo（West Bamboo Grove）、沢は creek（East Creek）。狐の影の「影」は訳に出していない。本人の文（#385） |
| `Serifu.Iga3Kojo` | ハヤテ | 兵器を出すぞ！ 門を破るまで、敵を寄せるな！ | Siege weapons, forward! Guard them until the gates fall! | 兵器は siege weapons（hud.md の Protect the siege weapons!）。敵を寄せるなは guard them |
| `Serifu.Iga3Sannomaru` | ハヤテ | 門が破れた！ 三つの曲輪へなだれ込め！ | The gates are down! Storm the three baileys! | 曲輪は bailey（names.md の West Bailey） |
| `Serifu.Iga3Okukuruwa` | ハヤテ | 三つの曲輪は取った！ 奥の曲輪も落とすぞ！ | Three baileys taken! Now the Rear Bailey! | 奥の曲輪は Rear Bailey（hud.md の段の目標） |
| `Serifu.Iga3Ninomaru1` | 令 | 二の丸が開いた…！ お父様は、この奥よ | The Second Bailey is open...! Father is within. | 二の丸は Second Bailey |
| `Serifu.Iga3Ninomaru2` | 結 | 西と東の門から援軍が来てる…！ 門を落とせば止まるよ | More foes from the west and east gates...! Take both to stop them! | 援軍は敵の増援なので More foes（Reinforcements だと味方に読める）。門は拠点の二の丸西・二の丸東 |
| `Serifu.Iga3Honmaru` | ハヤテ | 本丸の門が開いた。全軍、岩爺のもとへ！ | Inner Bailey is open. All forces, to Ganzi! | 本丸は Inner Bailey。全軍は All forces |

### 攻城兵器（7 行）

兵器が出た時と働いた時に、その戦線の将が 1 出撃 1 回。壊された時はハヤテが 1 出撃 1 回。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga3DetaTosekiki` | 結 | 投石機を据えたよ！ 撃つまで守って！ | The catapult's set! Protect it until it fires! | 投石機は Catapult（hud.md の `Heiki.Iga3.Tosekiki.Name`）。台詞の中は小文字 |
| `Serifu.Iga3DetaShosha` | アトザ | 衝車を出す。門に届くまで、指一本触れさせるな！ | The ram moves out. Let none touch it until it hits the gate! | 衝車は ram（hud.md の段の目標の Guard the Ram と同じ短い形） |
| `Serifu.Iga3DetaHiyadai` | 餡音 | 火矢台、準備おっけー！ ちょっとだけ時間ちょうだい！ | Arrow rack's ready! Just give me a little time! | 火矢台は Arrow Rack |
| `Serifu.Iga3HataraitaTosekiki` | カルマ | 投石をうまく当てた。搦手門は崩してやった。 | The stones struck true. The Back Gate is down. | 搦手門は Back Gate。本人の文（#385） |
| `Serifu.Iga3HataraitaShosha` | アトザ | 大手門、破ったぞ！ 続け！ | The Front Gate is broken! Follow me! |  |
| `Serifu.Iga3HataraitaHiyadai` | アウン | 火矢台で兵糧庫を燃やしたぜ！ 水門もまかせろ！ | Fire arrows torched the granary! Leave the Water Gate to me! | 兵糧庫は granary（秘計の Granary）。火矢台は fire arrows に縮めた。本人の文（#385） |
| `Serifu.Iga3Kowasareta` | ハヤテ | 兵器をやられたか…。出し直す、次は守り抜け！ | We lost the weapon... I'll send another. Guard it this time! |  |

### 敵将の出現（7 行）

甲賀の敵将 5 人が姿を現した時の本人の一言（1 出撃 1 回）と、岩爺が出た時の令とハヤテ。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga3OtoDeru` | 於兎 | 頭領の命だから…ごめんね、ここは通せないの | It's the chief's order... Sorry, I can't let you pass. | 頭領は chief。本人の文（#385） |
| `Serifu.Iga3UkaDeru` | 宇迦 | 岩爺様のご命令…。狐たちに囲ませたくなど、ないのだけれど | Lord Ganzi's orders... I have no wish to set my foxes on you. | 岩爺様は Lord Ganzi（伊賀1 の様と同じ） |
| `Serifu.Iga3OenDeru` | おえん | はにゃっ！糸を張れって言われたから張っただけにゃ！恨まないでほしいにゃ〜 | Nyah! They told me to string threads, so I did! Don't be mad, nya~ | 糸は threads（お礼の行 `KyuchiOreiKarma` と同じ） |
| `Serifu.Iga3KongaDeru` | コンガ | 頭領の命だから拳を振るうけど…気が進まないんだよ〜 | The chief's orders, so I'll fight... but I'd really rather not~ |  |
| `Serifu.Iga3IzunaDeru` | イズナ | ここで止めろと言われたの。…行くよ、管狐たち | I was told to stop you here. ...Let's go, my pipe foxes. | 管狐は pipe fox |
| `Serifu.Iga3GanziDeru1` | 令 | お父様！ 目を覚まして！ | Father! Come to your senses! |  |
| `Serifu.Iga3GanziDeru2` | ハヤテ | 目が虚ろなままだ。倒して止めるしかない！ | His eyes are still hollow. Only defeat will stop him! | 虚ろは hollow（伊賀2 の `Iga2ShinGoban4`） |

### 倒せない強敵（5 行）

`Dankai.luau` の `Iga3` の `kyoteki`。4 段に狐白の姿の強敵が出た時に狐白 → アトザ（6 秒後）、去る時に狐白 → アトザ（7 秒後）→ ハヤテ（さらに 6 秒後）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga3KyotekiDeruKohaku` | 狐白 | …また伊賀。邪魔。どいて。 | ...Iga again. In my way. Move. | 「邪魔。どいて。」は伊賀2 の `Iga2ShinKohakuSoguu` と同じ |
| `Serifu.Iga3KyotekiDeru` | アトザ | …狐白。いや、違うな。あれには構うな、俺が止める！ | ...Kohaku. No, someone else. Stay back, I will handle this! | 「あれ」は代名詞で受けない（狐白の性別は設定に無い） |
| `Serifu.Iga3KyotekiSaruKohaku` | 狐白 | …邪魔が入った。でも、いい。甲賀の巻物はもらった。次は、雑賀。 | ...Interrupted. No matter. I have the Koga scroll. Next, Saika. | 巻物は scroll |
| `Serifu.Iga3KyotekiSaruAtoza` | アトザ | クリプト絵巻をあつめて滅びの術を作動させるつもりか！？ | Gathering the scrolls? To unleash the jutsu of ruin?! | クリプト絵巻は scrolls、滅びの術は jutsu of ruin（伊賀1 の the scroll of ruin に合わせた）。本人の文 |
| `Serifu.Iga3KyotekiSaruHayate` | ハヤテ | 雑賀...しかし まずは岩爺を止めなければ！ | Saika... But first, we must stop Ganzi! | 本人の文 |

### 窮地（11 行）

罠にかかった将の不覚の台詞（`Kyuchi.luau` の `FUKAKU`。伏兵 1・狐火 1・おえんの糸 7）と、救われた時のお礼（`OREI`）の 2 行。お礼の残り 5 行は伊賀4 の表にある。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.KyuchiFukakuFukuheiRei` | 令 | くっ、不覚…！ こんな所に兵が潜んでいたなんて | Ngh, careless...! To think troops hid here! | 不覚は careless（伊賀4 の不覚の行と同じ） |
| `Serifu.KyuchiFukakuKitsunebiShion` | 紫苑 | ひっ…狐火…！？ ふ、不覚です…囲まれてしまいました…！ | Eek... foxfire...!? Careless... I am surrounded! | 狐火は foxfire（names.md の Foxfire Leader） |
| `Serifu.KyuchiFukakuItoRei` | 令 | 糸…！？ 不覚だわ、足を取られた…！ | Threads...!? My feet... how careless! | 糸の行は 3 秒で読める長さに縮めた |
| `Serifu.KyuchiFukakuItoShion` | 紫苑 | い、糸が…！ 動けません…不覚です…！ | Th-threads...! Careless... I cannot move! |  |
| `Serifu.KyuchiFukakuItoKarma` | カルマ | …糸か。不覚だ、こんな所に張っていたとはな | ...Threads, here? Careless of me. |  |
| `Serifu.KyuchiFukakuItoYui` | 結 | うわっ、糸！？ しまった、こんな所に伏兵がいたなんて…！ | Whoa, threads!? Oh no, an ambush here...! |  |
| `Serifu.KyuchiFukakuItoAtoza` | アトザ | ちっ…不覚。糸の罠か、囲まれた | Tch... careless. A thread trap. Surrounded. |  |
| `Serifu.KyuchiFukakuItoAun` | アウン | くそっ、糸だと！？ こんな所に兵を伏せてやがったか！ | Damn, threads!? They hid troops here! |  |
| `Serifu.KyuchiFukakuItoAnne` | 餡音 | わわっ、ベタベタの糸！？ ふ、不覚…お団子みたいにくっついちゃった！ | Whoa, sticky threads!? Stuck like dumplings! | 「ふ、不覚…」は幅のため訳に出していない |
| `Serifu.KyuchiOreiRei` | 令 | 助かったわ…ありがとう。さあ、お父様のところへ急ぎましょう | You saved me... Thank you. Now, let us hurry to Father. |  |
| `Serifu.KyuchiOreiYui` | 結 | 助かったぁ…ありがとう！ ぐるぐる巻きにされるところだったよ | Phew... Thank you! I was about to get all wrapped up! |  |

### 決着の締め（4 行）

`Ketchaku.luau` の `stageShime` の `Iga3`。岩爺を倒して勝った時に、戦闘の画面のまま足元の帯に 1 行ずつ出て、最後の行の約 3.3 秒後に勝敗の表示が出る。負けた時の締め台詞は無い。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga3GanziTaoreru` | 岩爺 | …ここは…。令、結…わしは...何をしておった...？ | ...Where am I... Rei, Yui... What was I doing...? | 正気に戻った岩爺。本人の文（#385） |
| `Serifu.Iga3Shori1` | 令 | お父様…！ よかった… | Father...! Thank goodness... | よかったは伊賀2 の `Iga2ShinDasshutsu` と同じ |
| `Serifu.Iga3Shori2` | 岩爺 | すまぬ…。何者かに、心を奪われておった | Forgive me... Someone had stolen my mind. |  |
| `Serifu.Iga3Shori3` | アトザ | 狐白の姿をしたあれは、城から消えた。決着をつけに行くぞ | That false Kohaku is gone. We settle this. | 勝敗の表示までに読めるよう短くした。「城から」は訳に出していない |

### 一時退避と最終離脱（23 行）

`TaihiSerifu.luau` のステージの組 `Iga3`（アトザ・カルマ・令の 1 本目）、人物の組（於兎・宇迦・おえん・コンガ・イズナ）、名の無い甲賀の上忍の組 `Koga`（搦手番・水門番・窮地の伏兵の頭）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.TaihiAtoza1` | アトザ | ちっ…一度退く。大手は任せたぞ | Tch... I withdraw for now. The Front Gate is yours. | 一時退避。伊賀4 の `TaihiIga4Atoza1` と同じ形 |
| `Serifu.TaihiKarmaMikata1` | カルマ | 一度下がる。目はまだ、城を見ている | I will fall back. My eyes are still on the castle. | 一時退避。伊賀4 の `TaihiIga4Karma1` と同じ形 |
| `Serifu.TaihiRei1` | 令 | 少し下がるわ…。お父様のところへは、必ず行く | I'll fall back a little... But I will reach Father. | 一時退避。伊賀4 の `TaihiIga4Rei1` と同じ形 |
| `Serifu.TaihiKoga1` | 甲賀の上忍 | ここは退く。城は渡さぬ | I withdraw. The castle stays ours. | 一時退避 |
| `Serifu.TaihiKoga2` | 甲賀の上忍 | 立て直して、また来る | I will regroup and return. | 一時退避（戻ると約束する文） |
| `Serifu.SaigoKoga1` | 甲賀の上忍 | 兵が尽きたか…。甲賀の城へ下がる | My troops are spent... To Koga Castle. | 最終離脱。兵が尽きたは伊賀1 の行と同じ |
| `Serifu.TaihiOto1` | 於兎 | もう…こんな戦、したくなかったのに | Oh... I never wanted to fight this battle. | 一時退避 |
| `Serifu.TaihiOto2` | 於兎 | 兎たち、下がって…！ これ以上は無理よ | Rabbits, get back...! We can't take any more. | 一時退避 |
| `Serifu.SaigoOto1` | 於兎 | 負けたなんて…宇迦には、内緒にしてね | I can't believe I lost... Don't tell Uka, okay? | 最終離脱 |
| `Serifu.TaihiUka1` | 宇迦 | …これで、もう戦わずに済むのね | ...So now I no longer have to fight. | 一時退避 |
| `Serifu.TaihiUka2` | 宇迦 | 狐たち、もういいわ。お下がり | That is enough, my foxes. Fall back. | 一時退避 |
| `Serifu.SaigoUka1` | 宇迦 | 姉様…あとは、お願いします | Sister... please take care of the rest. | 最終離脱。姉様はイズナ |
| `Serifu.TaihiOen1` | おえん | はにゃー！自分の糸に絡まっちゃったにゃ…今日はもうおしまいにゃ | Nyaaah! I got tangled in my own threads... I'm done for today, nya. | 一時退避 |
| `Serifu.TaihiOen2` | おえん | 修行に来ただけなのに、こんな戦、聞いてないにゃ〜！ | I just came to train! Nobody said anything about a war, nyaa~! | 一時退避 |
| `Serifu.SaigoOen1` | おえん | はにゃ…頭領、あんな怖い目をする人じゃなかったのに… | Nya... The chief never used to look so scary... | 最終離脱 |
| `Serifu.TaihiKonga1` | コンガ | いたた…いい腕だね。気の乗らない拳じゃ勝てないや | Ow ow... You're good. I can't win with my heart not in it. | 一時退避 |
| `Serifu.TaihiKonga2` | コンガ | 分身も尽きちゃった…僕は下がるよ | I'm all out of doubles... I'll fall back now. | 一時退避。分身は doubles（伊賀4 の凪紗の影分身と同じ） |
| `Serifu.SaigoKonga1` | コンガ | 教え子たちに、合わせる顔がないよ… | I can't face my students like this... | 最終離脱 |
| `Serifu.SaigoKonga2` | コンガ | 頭領、あんな人じゃないんだけどなあ…止めてあげて | The chief isn't really like this... Please, stop him. | 最終離脱 |
| `Serifu.TaihiIzuna1` | イズナ | 管狐たち、戻って…。もう十分よ | Pipe foxes, come back... You have done enough. | 一時退避 |
| `Serifu.TaihiIzuna2` | イズナ | …宇迦は、無事かしら | ...I wonder if Uka is safe. | 一時退避 |
| `Serifu.SaigoIzuna1` | イズナ | 伊賀の人…頭領を、元に戻して | You of Iga... Please, bring our chief back. | 最終離脱 |
| `Serifu.SaigoIzuna2` | イズナ | これで、やっと止まれる… | Now I can finally stop... | 最終離脱 |

### ほかの表にある行（37 行）

| キー | 話者 | 表 |
|---|---|---|
| `Serifu.TaihiAun1`〜`3`・`Serifu.Iga1B12` | アウン | [serifu-iga1.md](serifu-iga1.md) |
| `Serifu.Uchitori` | 撃破したプレイヤーのキャラクター | [serifu-iga1.md](serifu-iga1.md) |
| `Serifu.TaihiSakuya1`・`Serifu.SaigoSakuya1` | 咲耶 | [serifu-iga2.md](serifu-iga2.md) |
| `Serifu.TaihiKohaku1`〜`2`・`Serifu.SaigoKohaku1`〜`2` | 狐白（倒せない間は出ない） | [serifu-iga2.md](serifu-iga2.md) |
| `Serifu.TaihiAtoza2`〜`3`・`Serifu.SaigoAtoza` | アトザ | [serifu-iga4.md](serifu-iga4.md) |
| `Serifu.TaihiKarmaMikata2`〜`3`・`Serifu.SaigoKarmaIga3` | カルマ | [serifu-iga4.md](serifu-iga4.md) |
| `Serifu.TaihiRei2`〜`3`・`Serifu.SaigoRei1` | 令 | [serifu-iga4.md](serifu-iga4.md) |
| `Serifu.TaihiYui1`〜`3`・`Serifu.SaigoYui1` | 結 | [serifu-iga4.md](serifu-iga4.md) |
| `Serifu.TaihiAnne1`〜`3`・`Serifu.SaigoAnne1` | 餡音 | [serifu-iga4.md](serifu-iga4.md) |
| `Serifu.TaihiShion1`〜`3`・`Serifu.SaigoShion1` | 紫苑 | [serifu-iga4.md](serifu-iga4.md) |
| `Serifu.KyuchiOreiShion`・`KyuchiOreiKarma`・`KyuchiOreiAtoza`・`KyuchiOreiAun`・`KyuchiOreiAnne` | 紫苑・カルマ・アトザ・アウン・餡音 | [serifu-iga4.md](serifu-iga4.md) |

話者の名前は、名前の表（`src/shared/MojiHyoNames.luau`）に全部ある。足した行は無い。

## 行数と秒の見積もり

実画面では測っていない。足元の帯の本文の幅を [serifu-iga2.md](serifu-iga2.md) の「行数と秒の見積もり」と同じやり方で数えた（同じ幅で伊賀2 の 6 行を数え、分かれ方が伊賀2 の表と合うことを確かめた）。

- 出す秒は日本語の長さで決まる（`Serifu.battleTime`）。英語は多くても 11.2 字/秒（`Iga3Kishu`。伊賀1 は 13 字/秒以下）
- 帯の本文は 2 行までで、超える文は `KaiwaBunkatsu` が分けて順に出す（切れない・はみ出さない）。分かれる見込みは、スマホ幅 749×388 で 19 行、667×375 で 35 行
- 糸の不覚の 7 行は、3 人が続けて言う時だけ 1 本 3 秒（`Kyuchi.serifuByoOf`）で送られる。33〜44 字で約 11〜15 字/秒になり、**この表でいちばん速い**
- 最後の `Iga3Shori3` は勝敗の表示まで約 3.3 秒（42 字、約 13 字/秒）。前の 3 行（`Iga3GanziTaoreru`・`Iga3Shori1`・`Iga3Shori2`）は、後ろを遅らせないよう 749×388 で 1 つの枠に収まる長さにした

上の分割数と以下の一覧は #528 の短縮前の見積もりを含む。749×388 で分かれる見込みの行。名の無い上忍は、いちばん長い名前（Center Thread Leader）で数えた。

| 台詞 ID | 日本語の字 | 英語の字 | 出す秒 | 英語の字/秒 | 分けた時の秒 | 分かれ方（見込み） |
|---|---|---|---|---|---|---|
| `Iga3Kaishi1` | 26 | 59 | 6.1 | 9.7 | 7.8 | We'll stop Ganzi and free his mind! / Attack on three fronts! |
| `Iga3Kaishi2` | 24 | 57 | 5.9 | 9.7 | 7.7 | Fuma takes the Front Gate. / Here we repay our debt to Iga. |
| `Iga3Kishu` | 30 | 73 | 6.5 | 11.2 | 9.0 | Ambush in the bamboo, foxes by the creek... / I see it all. We strike back. |
| `Iga3Kojo` | 22 | 56 | 5.7 | 9.8 | 7.6 | Siege weapons, forward! / Guard them until the gates fall! |
| `Iga3Ninomaru2` | 26 | 66 | 6.1 | 10.8 | 8.4 | More foes from the west and east gates...! / Take both to stop them! |
| `Iga3DetaShosha` | 23 | 60 | 5.8 | 10.3 | 7.9 | The ram moves out. / Let none touch it until it hits the gate! |
| `Iga3HataraitaHiyadai` | 23 | 60 | 5.8 | 10.3 | 7.9 | Fire arrows torched the granary! / Leave the Water Gate to me! |
| `Iga3Kowasareta` | 22 | 60 | 5.7 | 10.5 | 7.9 | We lost the weapon... / I'll send another. Guard it this time! |
| `Iga3UkaDeru` | 28 | 61 | 6.3 | 9.7 | 8.0 | Lord Ganzi's orders... / I have no wish to set my foxes on you. |
| `Iga3KongaDeru` | 25 | 63 | 6.0 | 10.5 | 未再計測 | The chief's orders, so I'll fight... but I'd really rather not~（#584 で英訳を直した。分割は再確認前） |
| `Iga3IzunaDeru` | 22 | 56 | 5.7 | 9.8 | 7.6 | I was told to stop you here. / ...Let's go, my pipe foxes. |
| `Iga3KyotekiDeru` | 25 | 59 | 6.0 | 9.8 | 7.8 | ...Kohaku. No, someone else. / Stay back, I will handle this! |
| `Iga3KyotekiSaruKohaku` | 31 | 63 | 6.6 | 9.5 | 8.2 | ...Interrupted. No matter. / I have the Koga scroll. Next, Saika. |
| `Iga3KyotekiSaruAtoza` | 27 | 53 | 6.2 | 8.5 | 未再計測 | Gathering the scrolls? To unleash the jutsu of ruin?!（#528 で短縮。分割は再確認前） |
| `KyuchiFukakuKitsunebiShion` | 28 | 48 | 6.3 | 7.6 | 7.0 | Eek... foxfire...!? / Careless... I am surrounded! |
| `KyuchiOreiRei` | 29 | 55 | 6.4 | 8.6 | 7.5 | You saved me... Thank you. / Now, let us hurry to Father. |
| `TaihiKoga1` | 11 | 34 | 5.5 | 6.2 | 5.8 | I withdraw. / The castle stays ours. |
| `SaigoKoga1` | 16 | 38 | 5.5 | 6.9 | 6.2 | My troops are spent... / To Koga Castle. |
| `TaihiKonga1` | 24 | 58 | 5.9 | 9.8 | 未再計測 | Ow ow... You're good. I can't win with my heart not in it.（#584 で英訳を直した。分割は再確認前） |
| `SaigoKonga2` | 24 | 53 | 5.9 | 9.0 | 未再計測 | The chief isn't really like this... Please, stop him.（#584 で英訳が 41 字から延びた。分割は再確認前） |

倒せない強敵が去る時の 3 行は、狐白とアトザの行が分かれると、アトザの行が約 1 秒、ハヤテの行が約 3 秒遅れて出る（順番は変わらない）。

## 残したこと

- Studio・スマホ実機・複数人では確かめていない
- コンガの 5 行（#584 で日本語と英訳をやさしい口調へ直した）は、直した後の分割を数え直していない。`TaihiKonga2` の英訳は 38 字から 45 字に延び、分かれるかどうかの境目にある
