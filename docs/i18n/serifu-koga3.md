# 甲賀第3ステージの台詞の対訳表

甲賀第3ステージ「望まぬ進軍」（`Koga3`）で出る台詞の英訳（#698）。
日本語は親 Issue #690 の「台詞」の表の文のまま。表に無いのは、負けの一言と、#704 の 3 行（`Koga3Doko1`・`Koga3Doko2`・`Koga3MonAki`）、#707 の 5 行（`Koga3Rusu1`・`Koga3Rusu2`・`Koga3Shimai1`・`Koga3Shimai2`・`SaigoKoga3Izuna`）、#708 の 4 行（`Koga3Sekishusai`・`TaihiSekishusai1`・`TaihiSekishusai2`・`SaigoSekishusai1`）で、開発の文。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 日本語の正は `src/shared/Serifu.luau`、ムービーは `src/shared/EventScenes.luau`。英訳の正は `src/shared/MojiHyoSerifu.luau`
- 日本語を直す時は、親 #690 の表・上の正・`MojiHyoSerifu.luau` の 2 つ目・下の表を一緒に直す
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）

## 出る場面

| 場面 | 行数 | 出し方 |
|---|---|---|
| 始まりのムービー | 10 | `EventScenes.luau` の `Koga3Start` |
| 開戦 | 3 | `SenkyoSerifu.luau` の `Koga3` のきっかけ `Kaishi`。岩爺の後に、留守を突かれた令と結のやりとりが続く（#707）。始まりのムービーを見ても飛ばしても、終わった後に出る |
| 城の外の陣を 1 つ落とす | 1 | きっかけ `Seiatsu`（拠点は決めない。最初の 1 つだけ） |
| 外の陣を 3 つ落とす | 3 | きっかけ `Dankai`（1 段 `SotoJin`）。令の後に、於兎と宇迦の問答が続く（2 人の行は `ridatsuDemo`） |
| 三つの門のどれかが最初に開く | 1 | きっかけ `Dankai`（2 段 `Shinobi`。門を開ける拠点のどれか 1 つで済む。`ridatsuDemo`） |
| 紫苑・結・餡音・金鬼・石舟斎・令と出会う | 6 | きっかけ `Soguu`（`toujo`） |
| 中の砦を落とす | 1 | きっかけ `Seiatsu`（`NakaToride`） |
| 一・三・中・四の砦を落とす | 3 | きっかけ `Dankai`（3 段 `Sannomaru`）。岩爺の後に、宇迦とイズナの問答が続く（2 人の行は `ridatsuDemo`。#707） |
| 城に火がつく | 1 | きっかけ `Dankai`（4 段 `Kakei`） |
| 南の山に松明が並ぶ | 2 | コンガはきっかけ `Dankai`（5 段 `Ninomaru`。離脱した後でも声だけで出す `ridatsuDemo`）、ハヤテは同じ段の効果 `Serifu`（`Dankai.luau`） |
| 将の退避・離脱 | 4 | 足したのは、イズナの最終離脱（組 `IzunaKoga3`。一時退避は伊賀3 の文。#707）と、石舟斎の退避 2 つ・最終離脱 1 つ（組 `Sekishusai`。#708）。ほかは今ある文。結・餡音・紫苑は伊賀3 の組、名の無い伊賀の将・ハヤテ隊・加勢は組 `Iga`、於兎・宇迦は甲賀2 の組、コンガは `KongaKoga3`、金鬼は組 `KanaOni`（#703） |
| 勝った後のムービー | 7 | `EventScenes.luau` の `Koga3Kachi` |
| 負け・時間切れ | 1 | `Ketchaku.luau` の `stageShime` の `Koga3`。どの理由でも同じ文 |

- 令は倒れた時に黙る（`Stages.luau` の `mugon`）。勝った後のムービーへつなぐため
- 火計と伊賀2 のつながりは、台詞で説明しない。コンガと金鬼、令・結と岩爺の間柄にも触れない。操作キャラクターを名指ししない
- 段の目標の文（`DankaiKoga3…`）の英訳は `MojiHyoHud.luau`（対訳は [hud.md](hud.md)）

## 口調

甲賀の人物は甲賀1（[serifu-koga1.md](serifu-koga1.md)）・甲賀2（[serifu-koga2.md](serifu-koga2.md)）、伊賀の人物は伊賀3（[serifu-iga3.md](serifu-iga3.md)）と同じ。

| 話者 | 英語の書き方 |
|---|---|
| 岩爺（Ganzi） | 頭領。古風で落ち着いた言い方のまま。短縮形を使わない。操られているので、やさしい言葉は言わせない |
| イズナ（Izuna） | 宇迦の姉。静かに短く言い切る。岩爺を the chief と呼ぶ |
| 金鬼（Kana-Oni） | 唸ってから、乙女の口調に戻る |
| 石舟斎（Sekishusai） | 気さくな兄貴分（本人 2026-12-30「むしろにいちゃんてきな」）。短縮形で軽く話す |

## 対訳

### 戦闘中

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga3Kaishi` | 岩爺 | 咲耶を操ったのは、伊賀じゃ。城を落とすぞ | It is Iga that controlled Sakuya. We shall take their castle. | 操られた岩爺の言葉 |
| `Serifu.Koga3Rusu1` | 令 | 甲賀の大軍が…！？ まずいわ、ハヤテたちがいない、こんな時に…！ | A whole Koga army...!? This is bad. Hayate and the others are away, at a time like this...! | 敵の令が言う。ハヤテたちの留守を突かれた |
| `Serifu.Koga3Rusu2` | 結 | お城には、私たちしかいないよ…！ 母様、どうしよう！ | We're the only ones here in the castle...! Mother, what do we do!? | 母様は Mother |
| `Serifu.Koga3SotoJin` | 於兎 | 守りが少ない！ このまま行っちゃおう！ | There's hardly anyone guarding this! Let's keep going! |  |
| `Serifu.Koga3Shinobi` | 令 | 門を閉じて！ ハヤテたちが戻るまで、ここは私が守るわ | Close the gates! Until Hayate and the others return, I will hold this castle. | 敵の令が言う |
| `Serifu.Koga3Doko1` | 於兎 | ねえ、忍び込む穴って、どこー？ | Hey, that hole we sneak in through... where iiis it? | 「どこー？」の伸ばしを iiis で出す |
| `Serifu.Koga3Doko2` | 宇迦 | 小川をたどって。狐たちが、抜け穴を見つけたわ | Follow the stream. My foxes found a tunnel. | 直前の於兎への答え。狐たちは My foxes（serifu-koga2.md と同じ） |
| `Serifu.Koga3MonAki` | 於兎 | 門が開いた！ みんな、攻め込めー！ | The gate's open! Everyone, chaaarge! | 「攻め込めー！」の伸ばしを chaaarge で出す |
| `Serifu.Koga3Shion` | 紫苑 | こ、来ないでください…！ 令さまのところへは、行かせません…！ | P-please, stay back...! I will not let you reach Lady Rei...! | 令さまは Lady Rei（serifu-iga2.md と同じ） |
| `Serifu.Koga3Yui` | 結 | 甲賀の人たちが、どうして…！ この先へは行かせないよ！ | Why would the people of Koga do this...!? You're not getting past me! |  |
| `Serifu.Koga3Anne` | 餡音 | お団子あげるから、帰って！ …だめ？ じゃあ、本気だよ！ | I'll give you dumplings, so go home! ...No? Then I'm getting serious! |  |
| `Serifu.Koga3NakaToride` | 結 | ここはもう、もたない…。母様、巻物をお願い！ | We can't hold this place anymore... Mother, take care of the scroll! | 母様は Mother |
| `Serifu.Koga3Kakei` | 岩爺 | 火を放て。この城を、焼き払うんじゃ | Set the fires. We shall burn this castle to the ground. |  |
| `Serifu.Koga3Shimai1` | 宇迦 | 姉様…。城を焼くなんて、本当にこれでいいのですか | Sister... is it truly right to burn their castle? | 姉のイズナへ。姉には丁寧に話す |
| `Serifu.Koga3Shimai2` | イズナ | …頭領の命よ。私は、従うだけ | ...It is the chief's order. I only obey. | 直前の宇迦への答え。甲賀4 で 2 人が分かれる前ぶれ |
| `Serifu.Koga3Enjo` | 令 | 城が燃えてる…！ この煙なら、ハヤテたちにも見えるわ。それまで持ちこたえて！ | The castle is burning...! Hayate and the others will see this smoke. Hold on until they come! |  |
| `Serifu.Koga3KanaOni` | 金鬼 | フゥゥゥ…！ …お城に火をつけるなんて、ひどいです！ | Hnnnngh...! ...Setting a castle on fire is just awful! | 唸り声の後に乙女の口調 |
| `Serifu.Koga3Sekishusai` | 石舟斎 | よう、来たな。ここから先は、俺が相手だ！ | Hey, you made it. From here on, you're up against me! | 開発の文（#708） |
| `Serifu.Koga3Taimatsu` | コンガ | 南の山が、灯で真っ赤だ…！ 伊賀の人たちが帰ってくる！ | The southern mountains are glowing red with torches...! The people of Iga are coming back! |  |
| `Serifu.Koga3Hayate` | ハヤテ | 令さま、今戻ります！ 奪われた陣を、取り返せ！ | Lady Rei, we are on our way back! Men, retake the camps they stole! | 戦場にいないハヤテの声。直前のコンガの行に続ける |
| `Serifu.Koga3Rei` | 令 | ひとりでも、守り抜くわ。里も、この巻物も、渡さない！ | Even alone, I will protect it all. You will have neither our village nor this scroll! |  |

### 始まりのムービー

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga3Start.K01` | コンガ | 頭領！ 咲耶も…！ 本当に、連れて帰ってきてくれたんだね | Chief! And Sakuya too...! You really brought her home! |  |
| `Serifu.Koga3Start.K02` | 於兎 | 咲耶、おかえり！ …咲耶？ | Sakuya, welcome back! ...Sakuya? |  |
| `Serifu.Koga3Start.K03` | 咲耶 | … | ... |  |
| `Serifu.Koga3Start.K04` | 岩爺 | 咲耶も、まだこの調子じゃ。狐白ともども、伊賀に操られておる | Sakuya is still in this state. She and Kohaku are both under Iga's control. | 岩爺は短縮形を使わない |
| `Serifu.Koga3Start.K05` | 於兎 | 伊賀が…？ うそ、なんでそんなこと… | Iga...? No way, why would they do that...? |  |
| `Serifu.Koga3Start.K06` | 岩爺 | 放っておけば、次は里の者じゃ。その前に、伊賀の城を落とす | Leave this be, and our village is next. Before that, we take Iga's castle. |  |
| `Serifu.Koga3Start.K07` | コンガ | 落とす…！？ いや、そんな過激な…。まずは話を聞こうよ | Take their castle...!? But that's so extreme... Let's hear them out first. | K06 の take を受ける |
| `Serifu.Koga3Start.K08` | 岩爺 | 生ぬるい。伊賀の忍など、ひとり残らず叩き潰せ | Too soft. Crush the Iga ninja, every last one of them. |  |
| `Serifu.Koga3Start.K09` | 宇迦 | …ねえ。頭領、いつもと雰囲気が違わない？ | ...Hey. Doesn't the chief seem different somehow? | 小声。岩爺には聞こえていない |
| `Serifu.Koga3Start.K10` | コンガ | うん…。でも、咲耶をこのままにはできないよ。行こう | Yeah... But we can't leave Sakuya like this. Let's go. |  |

### 勝った後のムービー

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga3Kachi.K01` | ハヤテ | 令さま！ 今、戻りました！ | Lady Rei! I'm back! |  |
| `Serifu.Koga3Kachi.K02` | アトザ | 風魔のアトザだ！ 伊賀に加勢する！ | Atoza of the Fuma! We stand with Iga! |  |
| `Serifu.Koga3Kachi.K03` | 於兎 | 風魔まで…！？ 南も北も、灯だらけ…！ | The Fuma, too...?! Torches south and north...! | 窓が閉じるまでに読めるよう短くした |
| `Serifu.Koga3Kachi.K04` | アトザ | 狐白！ 勝手な真似をするな！ 伊賀と争えなどと、命じた覚えはない！ | Kohaku! How dare you act on your own! I never ordered you to fight the Iga! | 狐白が独断で動いたことを責める |
| `Serifu.Koga3Kachi.K05` | 狐白 | …巻物は、必ずもらう。 | ...I will have that scroll. | 伊賀2 の `SaigoKohaku2` と同じ文・同じ訳 |
| `Serifu.Koga3Kachi.K06` | 岩爺 | …退く。遅れる者は捨て置け | ...We withdraw. Leave the stragglers. |  |
| `Serifu.Koga3Kachi.K07` | コンガ | 誰ひとり欠けるなって、言ったのに… | You told us not one of us may be lost... | 甲賀2 の `Koga2Kachi.K05` と同じ言葉（not one of us may be lost）に合わせた |

### 退避・離脱、負け、時間切れ

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.TaihiKanaOni1` | 金鬼 | お、お面が…！ み、見ないでください…！ | M-my mask...! P-please, don't look...! | 親 #690 の表の文。始めの 1 回だけ（#703） |
| `Serifu.TaihiSekishusai1` | 石舟斎 | おっと、やるじゃないか。ここは下がるか | Whoa, not bad. Guess I'll fall back. | 開発の文（#708） |
| `Serifu.TaihiSekishusai2` | 石舟斎 | 今のは効いた…。いったん引く！ | That one hurt... I'm pulling back! | 〃 |
| `Serifu.SaigoSekishusai1` | 石舟斎 | 参った、俺の負けだ。みんな、後は頼む | You got me. I lose. Everyone, the rest is up to you. | 〃 |
| `Serifu.SaigoKoga3Izuna` | イズナ | 宇迦…あとは、お願いね | Uka... please take care of the rest. | 開発の文。宇迦の `SaigoUka1` と対 |
| `Serifu.Koga3Make` | コンガ | もう、これ以上は無理だよ…！ みんな、いったん退こう！ | We can't keep this up any longer...! Everyone, let's fall back for now! | 開発の文。岩爺が倒れた・本陣が落ちた・時間切れのどれでも通じる文 |
