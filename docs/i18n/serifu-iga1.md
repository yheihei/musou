# 伊賀第1ステージの台詞の対訳表

伊賀第1ステージ「風魔襲来」で出る台詞 48 行の英訳（#393）。
原稿は [`docs/story/iga-1.md`](../story/iga-1.md) で、日本語の文は 1 文字も変えていない。
英訳は開発の訳で、本人の確認は受けていない（#393 の PM判断 2026-12-08 03:10「本人の確認は待たない」）。

## 直すとき

- 英訳の正は `src/shared/MojiHyoSerifu.luau` の行の 3 つ目（`{ キー, 日本語, 英語 }`）。画面はこの表から引く
- 直すのは 2 か所: `MojiHyoSerifu.luau` の行と、下の表の同じ行。食い違うと `MojiHyoSerifu.spec.luau` が落ちる
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）
- 日本語の文は `Serifu.luau` と `EventScenes.luau` が元。表の日本語は写しで、違えば同じ spec が落ちる

## 仕組み

| 役目 | 場所 | 中身 |
|---|---|---|
| 表 | `src/shared/MojiHyoSerifu.luau` | `MojiHyo.luau` がまとめる領域の 1 つ。行は「キー・日本語・英語」 |
| キー | `Serifu.keyOf(id)` | `Serifu.` + 台詞 ID。`Serifu.luau` の表の ID はそのまま（`Serifu.Iga1B25`）。イベントシーンの台本の行は「シーン ID.台本の ID」（`Serifu.Iga1Start.S01`） |
| 出す文 | `Serifu.hyojiOf(id, text)`・`EventScenes.hyojiOf(sceneId, step)` | 今の言語で表を引く。表に行が無ければ台本の日本語のまま |
| 話者の名前 | `Serifu.speakerFugoOf`・`Characters.washaFugoOf`・`Characters.nameOf` | 戦闘中の台詞の枠は、サーバーが名前の符号を送り、クライアントが今の言語で組む。首領は話者の欄の行（`Senjo.Washa.<軍>.Shuryo`）で、英語は名前だけ。会話窓はキャラクターの名前 |
| 目標の文の符号 | `Serifu.fugoOf(id)` | 目標の文の Attribute を符号へ替える時の口。まだ使っていない（下の「残したこと」） |

- 日本語と英語で口は同じ。言語で分ける所は `Moji` だけで、ステージ ID でも言語でも分岐を足していない
- 英訳の無い台詞（伊賀3・伊賀4 など。伊賀2 は #419 で入れた。[serifu-iga2.md](serifu-iga2.md)）は、英語の画面でも日本語のまま出る。行ごとに 1 回だけ警告が出る
- 台詞の時間は、どの言語でも台本の日本語の文の長さで決める（`Serifu.lineTime`・`Serifu.battleTime`）。サーバーが送る間隔、イベントシーンと勝利の会話の秒数、全員の進みを言語で変えない
- 枠に収まらず分けた文（`KaiwaBunkatsu`）の部分ごとの秒だけは、出した文の長さで決まる。戦闘中の台詞は、部分ごとに「1.6 秒 + 1 字 0.08 秒」まで延びる
- 新しい RemoteEvent は足していない。`PlaySerifu` の 4 つ目（話者の名前）の中身を、文から名前の符号に替えた

## 口調

| 話者 | 英語の書き方 |
|---|---|
| アウン（Aum） | 荒い。短縮形と ain't、短い命令。兄者は Brother |
| カルマ（Karma） | 静かで丁寧。短縮形を使わない。アウン様・アトザ様は Lord Aum・Lord Atoza |
| アトザ（Atoza） | 首領の重さ。短い言い切り。弟は my brother |
| ハヤテ（Hayate） | 伊賀の首領。落ち着いた命令と断定 |
| 名の無い上忍 | 伊賀は硬く、風魔は荒く |

## 用語

| 日本語 | 英語 | 根拠 |
|---|---|---|
| アウン | Aum | names.md（NINJAMCP #029 の英名） |
| 首領 | Commander（名前の前と呼びかけ） | glossary.md |
| 上忍・敵将 | Jonin | glossary.md。討ち取りの台詞は敵の上忍にだけ出る |
| 全軍・兵・隊 | All forces・troops・unit | glossary.md の軍・残兵力・部隊 |
| 拠点 | base | glossary.md |
| 一時退避 | withdraw・pull back・fall back | glossary.md の Withdraw を軸に、口調で言い分けた |
| 門前 | Front Gate | names.md の `Kyoten.Iga1.Monzen.Name` |
| 絵巻 | scroll（小文字） | 決定（PM 2026-12-08。glossary.md）。特技ツリーの巻物の Scroll と同じ語になる |
| 瞳術 | eye jutsu | 決定（PM 2026-12-08。glossary.md） |
| ナルカミ | Narukami | ハヤテの鷹の名前 |
| 忍・里・峠 | ninja・village・pass | 開発の訳 |

## 対訳表

### 開始の会話（6 行）

`EventScenes.luau` の `Iga1Start`。通常の出撃は戦闘中の台詞の枠で流す。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga1Start.S01` | カルマ | アウン様、アトザ様のお許しはまだです。絵巻の件も噂にすぎません | Lord Aum, Lord Atoza has not given leave. The scroll is but a rumor. | Lord は「様」。静かで丁寧に（短縮形を使わない）。絵巻は scroll |
| `Serifu.Iga1Start.S02` | アウン | 兄者に言えば止められる。滅びの術の絵巻だぞ、伊賀が奪ったに決まってる！ | Brother would only stop us. It's the scroll of ruin! Iga stole it for sure! | 兄者は Brother。滅びの術の絵巻は the scroll of ruin |
| `Serifu.Iga1Start.S04` | アウン | 全軍、峠を下りろ！ 伊賀の拠点を落とし絵巻を探せ！ | All forces, down the pass! Take Iga's bases and find the scroll! | 全軍は All forces（軍 Forces）。落とすは話し言葉の Take。この後 2 秒空く |
| `Serifu.Iga1Start.S05` | ハヤテ | 風魔が攻めてきている...？ バカな...！ 何の利がある | Fuma is attacking...? Absurd...! To what end? | 話者の欄が長い（Allied Commander Hayate）ので短く |
| `Serifu.Iga1Start.S06` | アウン | 聞け、伊賀の者ども！ 風魔の絵巻を返しやがれ！ | Hear me, Iga rabble! Hand back the Fuma scroll! | 者どもは rabble |
| `Serifu.Iga1Start.S11` | ハヤテ | なにを血迷ったことを...言いがかりだ！ そんなものは知らん！ | Madness...! A false charge! We know of no such thing! | 話者の欄が長いので短く |

### 戦闘中の台詞（11 行）

`Serifu.luau` の `Iga1B25`〜`Iga1B42`。きっかけは `SenkyoSerifu.luau` の `Iga1`。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga1B25` | アウン | 来やがったな、伊賀の忍！ 絵巻はどこだ！ | So you showed up, Iga ninja! Where's the scroll?! | 忍は ninja |
| `Serifu.Iga1B26` | カルマ | …盗人の目ではない...か。だが、アウン様の命は解かれていない | ...Not a thief's eyes... I see. Yet Lord Aum's order still stands. | 命は order |
| `Serifu.Iga1B27` | ハヤテ | 赤い瞳を見るな！ 瞳術だ！ | Don't meet those red eyes! It's eye jutsu! | 瞳術は eye jutsu（決定 PM 2026-12-08）。話者の欄が長いので短く |
| `Serifu.Iga1B28` | ハヤテ | アウンを退けたか。あの深手なら、もう戻れまい | Aum is driven off. That wound will keep him out. | 「もう戻れまい」は keep him out |
| `Serifu.Iga1B31` | アトザ | 噂ひとつで兵を動かしおって…。無事でいろよ、アウン | Moving troops over a single rumor... Stay safe, Aum. | 兵は troops |
| `Serifu.Iga1B32` | アトザ | 引け、アウン！ 絵巻より、お前と兵の命だ！ | Fall back, Aum! Your lives outweigh the scroll! | 「お前と兵の命」を Your lives にまとめた（話者の欄が長いので短く） |
| `Serifu.Iga1B33` | アトザ | アウンは深手か…。生きているなら、それでいい | Aum is badly wounded... If he lives, that is enough. |  |
| `Serifu.Iga1B34` | アトザ | 伊賀の忍よ、弟の傷の分は返してもらうぞ | Ninja of Iga, you will pay for my brother's wounds. |  |
| `Serifu.Iga1B35` | ハヤテ | 風魔の首領アトザが今さら…。この戦、アトザの命ではなかったのか | Commander Atoza, now...? So this was not his order? | 首領は名前の前の肩書きの Commander。2 つ目の「アトザの命」は his order |
| `Serifu.Iga1B41` | ハヤテ | 門前まで来られたか！ ここを抜かれたら里だぞ！ | They're at the Front Gate! Beyond it lies our village! | 門前は拠点の名前の Front Gate（names.md）。里は village |
| `Serifu.Iga1B42` | アウン | 見えたぞ、伊賀の門だ！ まとめて叩き割ってやる！ | There it is, Iga's gate! I'll smash it all to pieces! |  |

### 目標の指示（2 行）

`Serifu.luau` の `MokuhyoAun`・`MokuhyoAtoza`。台詞の枠でなく、上の今の目標の行と知らせの並びに出る。
表に行はあるが、画面はまだ日本語のまま出る（下の「残したこと」）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.MokuhyoAun` | （目標の指示） | アウンを撃破せよ！ | Defeat Aum! | hud.md の `Mokuhyo.Aun`（Defeat Aun!）を、名前の表の Aum に合わせた |
| `Serifu.MokuhyoAtoza` | （目標の指示） | アトザを撃破せよ！ | Defeat Atoza! | hud.md の `Mokuhyo.Atoza` と同じ |

### 一時退避と最終離脱（18 行）

候補の表は `TaihiSerifu.luau`。伊賀1 の上忍の組は、アウン・カルマ・伊賀の上忍・風魔の上忍の 4 つ。
Issue の本文にある `TaihiAtoza*` は伊賀3 の行（伊賀1 のアトザは首領で、退避の台詞を出さない）なので、48 行に入れていない。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.TaihiAun1` | アウン | ちっ、一度引くぞ！ | Tch, pulling back for now! |  |
| `Serifu.TaihiAun2` | アウン | 兄者、まだ終わっちゃいねえ！ | Brother, this ain't over yet! |  |
| `Serifu.TaihiAun3` | アウン | 立て直して戻ってくる！ | I'll regroup and be right back! | 戻ると約束する文（予備兵なしでは出ない） |
| `Serifu.Iga1B12` | アウン | 兄者、すまねえ…！ | Forgive me, brother...! | 最終離脱 |
| `Serifu.TaihiKarma1` | カルマ | 今は退こう。目は逸らすな | I will withdraw for now. Do not look away. | 一時退避は withdraw（glossary.md） |
| `Serifu.TaihiKarma2` | カルマ | 少し距離を置こうか | Let us put some distance between us. |  |
| `Serifu.TaihiKarma3` | カルマ | 次に目が合えば、逃がさない | When our eyes next meet, you will not escape. | 戻ると約束する文 |
| `Serifu.Iga1B13` | カルマ | この目から逃れるとは…。アウン様、どうかご無事で | To slip free of these eyes... Lord Aum, please stay safe. | 最終離脱 |
| `Serifu.TaihiIga1` | 伊賀の上忍 | 不覚を取った。一度下がる | I was careless. Falling back for now. |  |
| `Serifu.TaihiIga2` | 伊賀の上忍 | ここは退く。持ちこたえてくれ | I must withdraw. Hold the line for me. |  |
| `Serifu.TaihiIga3` | 伊賀の上忍 | 隊を立て直して戻る | I will regroup my unit and return. | 戻ると約束する文。隊は unit（部隊 Unit） |
| `Serifu.SaigoIga1` | 伊賀の上忍 | 兵が尽きた…。後は頼む | My troops are spent... The rest is yours. | 最終離脱。死と断定しない |
| `Serifu.SaigoIga2` | 伊賀の上忍 | もう隊を保てぬ…。戦場を離れる | I can hold my unit no longer... I am leaving the field. | 最終離脱。死と断定しない |
| `Serifu.TaihiFuma1` | 風魔の上忍 | くそっ、一度引く！ | Damn, pulling back for now! |  |
| `Serifu.TaihiFuma2` | 風魔の上忍 | ここは退く。風魔はまだ折れん | Withdrawing for now. Fuma is not broken yet. |  |
| `Serifu.TaihiFuma3` | 風魔の上忍 | 隊をまとめて出直す | I'll gather my unit and come again. | 戻ると約束する文 |
| `Serifu.SaigoFuma1` | 風魔の上忍 | 兵が尽きたか…。ここまでだ | My troops are spent... This is as far as I go. | 最終離脱。死と断定しない |
| `Serifu.SaigoFuma2` | 風魔の上忍 | これ以上は戦えん…。戦場を離れる | I can fight no more... I am leaving the field. | 最終離脱。死と断定しない |

### 勝利の会話（5 行）

`EventScenes.luau` の `Iga1Victory`。決着の演出の中で、戦闘の画面のまま会話の枠に出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga1Victory.E01` | アトザ | ここまでか…。全軍、峠の向こうまで引け！ | So this is it... All forces, fall back beyond the pass! |  |
| `Serifu.Iga1Victory.E02` | ハヤテ | みな、追うな。これ以上の戦は無用！ | No one give chase. Further battle is needless! |  |
| `Serifu.Iga1Victory.E09` | ハヤテ | ...風魔の首領、伊賀は絵巻を奪っていない | ...Commander of Fuma, Iga did not take the scroll. | 呼びかけの首領は Commander of Fuma |
| `Serifu.Iga1Victory.E03` | アトザ | だろうな。弟の不始末の借りは、いずれ返す | As I thought. My brother's folly is a debt I will repay. | 不始末は folly。「いずれ」は will repay に含めた |
| `Serifu.Iga1Victory.E08` | ハヤテ | 奪った者は別にいる。ナルカミ、飛べ | The thief is someone else. Narukami, fly. | ナルカミは Narukami（ハヤテの鷹） |

### 敗北の会話（3 行）

`EventScenes.luau` の `Iga1Defeat`。味方本陣の陥落かハヤテの撃破で流れる。L02 と L03 はどちらか 1 つ。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga1Defeat.L01` | ハヤテ | 無念…。皆、里まで退け… | Bitter... All of you, back to the village... | 無念は Bitter |
| `Serifu.Iga1Defeat.L02` | アウン | 絵巻がねえ…？ そんなはずがあるか！ | The scroll ain't here...? That can't be! | アウンが戦場にいる時 |
| `Serifu.Iga1Defeat.L03` | アトザ | 伊賀は無実だ。勝っても絵巻は戻らん。…帰るぞ | Iga is innocent. Winning returns no scroll. ...We leave. | アウンの最終離脱の後 |

### 決着の締め（2 行）

表は `Ketchaku.luau`。ソロで倒れた・兵力 0・時間切れで、アトザが着いている時だけ出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.KetchakuAtozaShori` | アトザ | ここまでだな、伊賀の忍。風魔の勝ちだ！ | It ends here, Iga ninja. Fuma wins! | ソロで倒れた・兵力 0。勝敗の表示まで約 3.2 秒なので短く |
| `Serifu.KetchakuAtozaJikan` | アトザ | 時は尽きた。この戦、風魔の勝ちだ！ | Time is up. This battle is Fuma's! | 時間切れ。同じく約 3.2 秒 |

### 討ち取り（1 行）

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Uchitori` | 撃破したプレイヤーのキャラクター | 敵将、討ち取った！！ | Enemy Jonin defeated!! | 敵将は上忍の Jonin（首領の撃破では出ない）。討ち取るは defeat（hud.md の撃破の知らせと同じ） |

## 話者の名前

名前の表は `src/shared/MojiHyoNames.luau`（#392。対訳は names.md）。
首領の話者の欄の 2 行（`Senjo.Washa.Mikatagun.Shuryo`「味方首領 {name}」/「{name}」・`Senjo.Washa.Tekigun.Shuryo`「敵首領 {name}」/「{name}」）だけ、#393 で足した（names.md の表と README の件数には入れていない）。
英語の首領は名前だけにする（#393 の PM判断 2026-12-08 07:15。軍は名前の色で分かる）。日本語は今までどおり表記を付ける。
名札・ミニマップの詳細・知らせの首領の名前（`Senjo.Name`）は、英語でも Allied Commander Hayate のまま。
対訳表の備考の「話者の欄が長いので短く」は、表記を出していた時の訳の理由で、訳は変えていない。

| 出る場所 | 日本語 | 英語 |
|---|---|---|
| 戦闘中の台詞の枠（アウン・カルマ） | アウン・カルマ | Aum・Karma |
| 戦闘中の台詞の枠（首領） | 味方首領 ハヤテ・敵首領 アトザ | Hayate・Atoza |
| 戦闘中の台詞の枠（名前の無い試験用の首領） | 敵首領 | Enemy Commander（表記が名前なので残す） |
| 戦闘中の台詞の枠（名の無い上忍） | 上忍3・上忍4・上忍6 | Jonin 3・Jonin 4・Jonin 6 |
| 戦闘中の台詞の枠（討ち取りのプレイヤーのキャラクター） | 刃・酉花・石舟斎・金鬼 | Jin・Torika・Sekishusai・Kana-Oni |
| 会話窓と勝利の会話 | ハヤテ・アトザ・アウン | Hayate・Atoza・Aum |

## 行数と秒の見積もり

実画面では測っていない。README の「はみ出しの推定と対処案」の決まり（英字は文字の大きさの 0.6 倍、空白と細い字は 0.3 倍、大文字は 0.7 倍、太字は 1.075 倍、日本語は 1 倍）で、足元の帯（`KaiwaObi.luau`）の本文の幅を数えた。

首領の行の値は、話者の欄が Allied Commander Hayate・Enemy Commander Atoza だった時の見積もりで、名前だけにした後は数え直していない。
Hayate・Atoza は Aum より 2〜3 字長いだけなので、本文に使える幅は Aum の列に近い。

| 画面 | 帯の幅 | 本文の文字 | 名前の文字 | 本文に使える幅（Aum / Allied Commander Hayate） |
|---|---|---|---|---|
| PC 1920×1080 | 880 | 30 | 23 | 519 / 259 |
| PC 1366×768 | 819 | 22 | 17 | 503 / 311 |
| タブレット 1180×820（タッチ） | 708 | 25 | 19 | 409 / 195 |
| スマホ 844×390（タッチ） | 506 | 20 | 16 | 274 / 93 |
| スマホ 667×375（タッチ） | 420 | 20 | 16 | 208 / 27 |

- 帯の本文は 2 行まで。超える文は `KaiwaBunkatsu` が分けて順に出す（切れない・はみ出さない）
- 表の「行」は「日本語の行数/英語の行数[英語を分けた部分の数]」
- 出す秒は台本の日本語の長さで決まる秒。戦闘中の台詞は 20 字まで 5.5 秒、超えた 1 字ごとに 0.1 秒、上限 8 秒。勝利と敗北の会話は「1 字 0.04 秒で出し、2.5 秒 + 1 字 0.05 秒見せる」。決着の締めは勝敗の表示まで約 3.2 秒
- 英語の字/秒は、英語の字数を出す秒で割った値。どの行も 13 字/秒以下

| 台詞 ID | 日本語の字 | 英語の字 | 出す秒 | 英語の字/秒 | PC 1920 行 | PC 1366 行 | スマホ 844 行 | スマホ 667 行 |
|---|---|---|---|---|---|---|---|---|
| `Iga1Start.S01` | 31 | 68 | 6.6 | 10.3 | 2/3[2] | 2/2[1] | 3/3[2] | 4/5[3] |
| `Iga1Start.S02` | 35 | 75 | 7.0 | 10.7 | 3/3[2] | 2/2[1] | 3/3[2] | 4/4[2] |
| `Iga1Start.S04` | 25 | 64 | 6.0 | 10.7 | 2/2[1] | 2/2[1] | 2/3[2] | 3/4[2] |
| `Iga1Start.S05` | 29 | 45 | 6.4 | 7.0 | 2/4[2] | 2/2[1] | 3/5[3] | 4/7[4] |
| `Iga1Start.S06` | 23 | 47 | 5.8 | 8.1 | 2/2[1] | 2/2[1] | 2/2[1] | 3/3[2] |
| `Iga1Start.S11` | 31 | 53 | 6.6 | 8.0 | 3/4[2] | 2/2[1] | 4/7[4] | 5/10[5] |
| `Iga1B25` | 20 | 49 | 5.5 | 8.9 | 2/2[1] | 1/2[1] | 2/2[1] | 3/3[2] |
| `Iga1B26` | 31 | 66 | 6.6 | 10.0 | 2/2[1] | 2/2[1] | 3/3[2] | 4/4[2] |
| `Iga1B27` | 13 | 42 | 5.5 | 7.6 | 1/3[2] | 1/2[1] | 2/7[4] | 3/8[4] |
| `Iga1B28` | 22 | 48 | 5.7 | 8.4 | 2/4[2] | 2/2[1] | 3/6[3] | 4/10[5] |
| `Iga1B31` | 25 | 52 | 6.0 | 8.7 | 2/4[2] | 2/2[1] | 3/8[4] | 4/9[5] |
| `Iga1B32` | 21 | 47 | 5.6 | 8.4 | 2/4[2] | 2/2[1] | 3/8[4] | 3/8[4] |
| `Iga1B33` | 22 | 52 | 5.7 | 9.1 | 2/4[2] | 2/2[1] | 3/7[4] | 4/10[5] |
| `Iga1B34` | 19 | 51 | 5.5 | 9.3 | 2/4[2] | 1/2[1] | 2/6[3] | 3/10[5] |
| `Iga1B35` | 31 | 51 | 6.6 | 7.7 | 3/4[2] | 2/2[1] | 4/7[4] | 6/9[5] |
| `Iga1B41` | 23 | 54 | 5.8 | 9.3 | 2/4[2] | 2/2[1] | 3/8[4] | 4/10[5] |
| `Iga1B42` | 24 | 53 | 5.9 | 9.0 | 2/2[1] | 2/2[1] | 2/2[1] | 3/3[2] |
| `MokuhyoAun` | 9 | 11 | 5.0 | 2.2 | 台詞の枠に出さない | | | |
| `MokuhyoAtoza` | 9 | 13 | 5.0 | 2.6 | 台詞の枠に出さない | | | |
| `TaihiAun1` | 9 | 26 | 5.5 | 4.7 | 1/1[1] | 1/1[1] | 1/1[1] | 1/2[1] |
| `TaihiAun2` | 14 | 29 | 5.5 | 5.3 | 1/1[1] | 1/1[1] | 2/1[1] | 2/2[1] |
| `TaihiAun3` | 11 | 31 | 5.5 | 5.6 | 1/1[1] | 1/1[1] | 1/2[1] | 2/2[1] |
| `Iga1B12` | 9 | 23 | 5.5 | 4.2 | 1/1[1] | 1/1[1] | 1/1[1] | 1/2[1] |
| `TaihiKarma1` | 12 | 42 | 5.5 | 7.6 | 1/2[1] | 1/1[1] | 1/2[1] | 2/3[2] |
| `TaihiKarma2` | 9 | 36 | 5.5 | 6.5 | 1/2[1] | 1/1[1] | 1/2[1] | 1/3[2] |
| `TaihiKarma3` | 13 | 45 | 5.5 | 8.2 | 1/2[1] | 1/2[1] | 1/3[2] | 2/3[2] |
| `Iga1B13` | 24 | 57 | 5.9 | 9.7 | 2/2[1] | 2/2[1] | 2/3[2] | 3/4[2] |
| `TaihiIga1` | 12 | 37 | 5.5 | 6.7 | 1/2[1] | 1/1[1] | 1/2[1] | 2/3[2] |
| `TaihiIga2` | 14 | 38 | 5.5 | 6.9 | 1/2[1] | 1/1[1] | 2/2[1] | 2/3[2] |
| `TaihiIga3` | 9 | 34 | 5.5 | 6.2 | 1/2[1] | 1/1[1] | 1/2[1] | 1/2[1] |
| `SaigoIga1` | 11 | 41 | 5.5 | 7.5 | 1/2[1] | 1/1[1] | 1/2[1] | 2/3[2] |
| `SaigoIga2` | 15 | 55 | 5.5 | 10.0 | 1/2[1] | 1/2[1] | 2/3[2] | 2/4[2] |
| `TaihiFuma1` | 9 | 27 | 5.5 | 4.9 | 1/1[1] | 1/1[1] | 1/2[1] | 1/2[1] |
| `TaihiFuma2` | 14 | 44 | 5.5 | 8.0 | 1/2[1] | 1/2[1] | 2/2[1] | 2/3[2] |
| `TaihiFuma3` | 9 | 35 | 5.5 | 6.4 | 1/2[1] | 1/1[1] | 1/2[1] | 1/2[1] |
| `SaigoFuma1` | 13 | 46 | 5.5 | 8.4 | 1/2[1] | 1/2[1] | 1/2[1] | 2/3[2] |
| `SaigoFuma2` | 16 | 46 | 5.5 | 8.4 | 1/2[1] | 1/2[1] | 2/2[1] | 2/3[2] |
| `Iga1Victory.E01` | 20 | 55 | 4.3 | 12.8 | 2/2[1] | 1/2[1] | 2/3[2] | 3/3[2] |
| `Iga1Victory.E02` | 17 | 46 | 4.0 | 11.4 | 2/2[1] | 1/2[1] | 2/3[2] | 2/4[2] |
| `Iga1Victory.E09` | 21 | 50 | 4.4 | 11.4 | 2/2[1] | 1/2[1] | 2/3[2] | 3/3[2] |
| `Iga1Victory.E03` | 20 | 56 | 4.3 | 13.0 | 2/2[1] | 1/2[1] | 2/3[2] | 3/3[2] |
| `Iga1Victory.E08` | 17 | 41 | 4.0 | 10.2 | 2/2[1] | 1/1[1] | 2/2[1] | 2/3[2] |
| `Iga1Defeat.L01` | 12 | 44 | 3.6 | 12.3 | 1/2[1] | 1/1[1] | 1/2[1] | 2/3[2] |
| `Iga1Defeat.L02` | 18 | 40 | 4.1 | 9.7 | 2/2[1] | 1/1[1] | 2/2[1] | 2/3[2] |
| `Iga1Defeat.L03` | 22 | 56 | 4.5 | 12.5 | 2/2[1] | 1/2[1] | 2/3[2] | 3/3[2] |
| `KetchakuAtozaShori` | 19 | 35 | 3.2 | 10.8 | 2/2[1] | 1/2[1] | 2/5[3] | 3/7[4] |
| `KetchakuAtozaJikan` | 17 | 34 | 3.2 | 10.5 | 2/2[1] | 1/2[1] | 2/4[2] | 3/7[4] |
| `Uchitori` | 10 | 22 | 5.5 | 4.0 | 1/1[1] | 1/1[1] | 1/2[1] | 2/2[1] |

### 危ない行

- **首領が話す行のスマホ（話者の欄を名前だけにする前の見積もり。#393 の PM判断 2026-12-08 07:15 で英語は Hayate・Atoza にした。実画面は未確認）**: 話者の欄が「Allied Commander Hayate」「Enemy Commander Atoza」で、帯の本文の幅が 93〜98 ピクセル（幅 667 では 27〜32）しか残らない。ハヤテの 6 行（S05・S11・B27・B28・B35・B41）、アトザの 4 行（B31〜B34）、決着の締めの 2 行が、スマホ 844 で 2〜4 つ、667 で 4〜5 つの部分に分かれる（日本語は 844 で 1〜2 つ）。訳を短くしても足りない。名前の表と帯の置き方は #392 と HUD の範囲なので、変えていない（下の「決めてほしいこと」）
- **分かれた行の後ろの遅れ**: サーバーは台本の日本語の秒の間隔で次の行を送る。英語が分かれる画面では、部分ごとの秒が延びる（1 つ 1.6 秒 + 1 字 0.08 秒）ので、開始の 6 行のうちハヤテの S05・S11 がスマホ 844 で 3〜4 つに分かれて合わせて約 6 秒延び、続く目標の指示がその分遅れる見込み（順番は変わらず、物語の行は落ちない）
- **決着の締めのスマホ**: 勝敗の表示まで約 3.2 秒で、英語が 2〜3 つに分かれると読み切る前に勝敗の表示が出る見込み（PC は 2 行に収まる）
- **PC 1920×1080**: 帯の幅が 880 で止まり文字が 30 になるので、首領の行は英語で 3〜4 行（2 つに分かれる）。日本語も S02・S11・B35 は 3 行で分かれる
- **勝利と敗北の会話**: 3.6〜4.5 秒に英語 40〜56 字（10〜13 字/秒）。1 字ずつ出す時間（1 字 0.04 秒）を引くと、全文が出てから 1.8〜2.5 秒。勝利の会話はスマホで 2 つに分かれ、部分ごとの秒は台本の秒を分け合う（延びない）
- **PC 1366×768**: 48 行とも英語が 2 行に収まる見積もり

## 残したこと

- **目標の指示の 2 行は、画面ではまだ日本語のまま出る。** サーバーが日本語の文そのものを Attribute（`Dankai.MOKUHYO_ATTRIBUTE`）に書き、今の目標の行（`MokuhyoGyoController`）と知らせの並び（`HikeiNoticeController` の `showMokuhyo`・`nokoshiKimeru`）がそのまま出す。文の一致（`MokuhyoKanri`・`HikeiNoticeController`）でも比べているので、台詞の側だけでは替えられない。読む側の 2 つは #392 が触っているファイルなので、変えていない。替え方は、読む側の出す所に `Moji.toku` を通してから、`Mokuhyo.textOf` が `Serifu.fugoOf(id)` を返す形にする（サーバーとクライアントが同じ符号を比べるので、文の一致の判断は変わらない）
- 知らせの並びが「会話の枠が退避を説明しているか」を話者の名前の一致で比べていた（`Dankai.taihiSetsumeiOf`）のは、#424 で、台詞の話者のキャラクター ID と知らせの上忍のキャラクター ID（`GundanNotice` の `jonin`）を比べる形に替えた（名前は今の言語に解いた文なので比べない）
- 出している途中で言語を替えても、出ている 1 本は書き直さない（次の台詞から替わる）
- hud.md の `Mokuhyo.Aun` の英訳案は Defeat Aun! のまま（古い綴り）。hud.md は #392 の範囲なので直していない。表のキーは `Serifu.MokuhyoAun`・`Serifu.MokuhyoAtoza` で、hud.md の `Mokuhyo.Aun`・`Mokuhyo.Atoza` と同じ文
- Studio・スマホ実機・複数人では確かめていない

## 決めてほしいこと

今は無い。下の 3 つは #393 の PM判断（2026-12-08 07:15）で決まった。

- 戦闘中の台詞の枠の首領の名前は、英語は表記を外して名前だけ（Hayate）。日本語は今のまま
- 絵巻の訳語は scroll
- 瞳術の訳語は eye jutsu
