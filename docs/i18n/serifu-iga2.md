# 伊賀第2ステージの台詞の対訳表

伊賀第2ステージ「伊賀の城 炎上」（`Iga2Shin`）で出る台詞の英訳（#419）。
このステージで出る台詞は 41 行で、うち 35 行をここで足した。残りの 6 行は伊賀1 と同じ行で、[serifu-iga1.md](serifu-iga1.md) にある。
原稿は [`docs/map/iga-2.md`](../map/iga-2.md) の「新しい配置（`Iga2Shin`）の戦闘中の台詞」で、日本語の文は 1 文字も変えていない。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 英訳の正は `src/shared/MojiHyoSerifu.luau` の行の 3 つ目（`{ キー, 日本語, 英語 }`）。画面はこの表から引く
- 直すのは 2 か所: `MojiHyoSerifu.luau` の行と、下の表の同じ行。食い違うと `MojiHyoSerifu.spec.luau` が落ちる
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`、「〜」は `~`）。`{` `}` `|` は書かない
- 日本語の文は `Serifu.luau` が元。表の日本語は写しで、違えば同じ spec が落ちる
- 仕組み（キーの形・出す文を引く口・話者の名前・時間の決め方）は [serifu-iga1.md](serifu-iga1.md) の「仕組み」と同じ

## 出る場面

| 場面 | 行数 | 出し方 |
|---|---|---|
| 開始 | 3 | `SenkyoSerifu.luau` の `Iga2Shin` のきっかけ `Kaishi`。戦闘中の台詞の枠（足元の帯）に順に出る |
| 苦戦と救出 | 9 | 付いてくる 4 人。苦戦は助ける前に体力が半分を切った時だけ、救出は段が済んだ時・砦を制圧した時 |
| 段の進み | 8 | 段が済んだ時に、ハヤテ・令・結・アトザが言う |
| 遭遇と追手 | 3 | 最初の狐白に近づいた時、無限の追手の出撃（`Dankai.luau` の `oiteMugen`）、追手の将に近づいた時 |
| 一時退避と最終離脱 | 8 | `TaihiSerifu.luau` の人物の組（岩爺・咲耶・狐白） |
| 脱出の締め（勝ち） | 4 | `Ketchaku.luau` の `stageShime` の `Dasshutsu`。令の 1 本の後にアトザの 3 行 |
| 伊賀1 と同じ行 | 6 | 名の無い風魔の上忍（岩爺の護衛と追手）の一時退避と最終離脱 5 行と、討ち取り 1 行 |

- 会話のシーン（開始・勝利・敗北のイベントシーン）は、このステージに無い（`Stages.luau` の `eventScenes` が空）
- 負けた時の台詞は無い（敵軍の首領を置かず、締めは脱出の勝ちだけ）。負けは決着の帯とリザルトだけで、画面の文字の側（#418・#392）
- 段の目標の文（`DankaiIga2Shin*` の 10 行。「味方拠点の咲耶と狐白を撃破せよ！」など）は、台詞の枠でなく上の目標の行と知らせに出る画面の文字で、#418 の範囲。この表には入れていない（下の「残したこと」）

## 口調

| 話者 | 英語の書き方 |
|---|---|
| ハヤテ（Hayate） | 伊賀1 と同じ。落ち着いた命令と断定。令さまは Lady Rei |
| 狐白（Kohaku） | 短く冷たい言い切り。主語を落とした 2〜4 語の文を重ねる（In my way. Move.）。日本語が「…」で始まる行は `...` で始める |
| 令（Rei） | 落ち着いた母の言い方。お父様は Father。短縮形は少なめ |
| 結（Yui） | 明るい話し言葉。短縮形を使う（She's・Let's） |
| 紫苑（Shion） | 怯えた丁寧な言い方。です・ますは短縮形なし（I am in your debt）。悲鳴は Eek |
| 餡音（Anne） | 軽口。語尾の「〜」は `~`（You're late~!） |
| アトザ（Atoza） | 伊賀1 と同じ。首領の重さ、短縮形なしの短い言い切り |
| 岩爺・咲耶（Ganzi・Sakuya） | 操られていて元気が無い。日本語が 4 行とも「一時撤退する...」なので、英語も 4 行とも同じ文 |

## 用語

| 日本語 | 英語 | 根拠 |
|---|---|---|
| 巻物・滅びの術の巻物 | scroll・the scroll of ruin | 伊賀1 の絵巻と同じ物。glossary.md の絵巻（決定 PM 2026-12-08）と `Iga1Start.S02` の the scroll of ruin |
| 四の砦・五の砦 | Fort 4・Fort 5 | names.md の `Kyoten.Iga2Shin.Toride4.Name`・`Toride5.Name` |
| 二の門 | Gate 2 | hud.md の段の目標の訳案（`Mokuhyo.Dankai.Iga2Shin.Goban` の Go through Gate 2）。門の名前は表示用の表に無い |
| 追手 | pursuers | names.md の追手甲（Pursuer A） |
| 甲賀の城 | Koga Castle | names.md の `Stage.Iga3.Name`（Koga Castle, All-Out Assault） |
| 城 | the castle | 伊賀の城（`Stage.Iga2Shin.Name` の Iga Castle Ablaze） |
| 幻術 | illusion jutsu | 開発の訳案（glossary.md に足した）。瞳術の eye jutsu と同じ形 |
| 変わり身 | substitute | 開発の訳案（glossary.md に足した）。狐白の変わり身の術で身代わりになった体 |
| 撤退 | retreat | glossary.md の退場の行（{name} retreated）。「一時撤退する...」は Retreating for now... |
| 退く・引く | withdraw・pull back | glossary.md の一時退避（Withdraw）。伊賀1 の退避の行と同じ言い分け |
| 操られている | being controlled・controlling | 開発の訳 |
| 令さま・お父様 | Lady Rei・Father | 「様」は伊賀1 のカルマの Lord と同じ扱い |
| 忍・忍び | ninja | 伊賀1 と同じ |

## 対訳表

### 開始（3 行）

`SenkyoSerifu.luau` の `Iga2Shin` のきっかけ `Kaishi`。ハヤテ → 狐白 → ハヤテの順に出て、続けて最初の段の目標が出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga2ShinKaishi2` | ハヤテ | 風魔だけでなく甲賀の忍びまで…！ どういうつもりだ、咲耶！ 狐白！ | Fuma, and now Koga ninja too...! What is this, Sakuya! Kohaku! | 忍びは ninja。「どういうつもりだ」は What is this。スマホ幅では 2 つに分かれる（日本語も） |
| `Serifu.Iga2ShinKaishi3` | 狐白 | 滅びの術の巻物...出しなさい... | The scroll of ruin... Hand it over... | 滅びの術の巻物は伊賀1 の「滅びの術の絵巻」と同じ the scroll of ruin。短く冷たく |
| `Serifu.Iga2ShinKaishi7` | ハヤテ | 令さまたちが城のあちこちで囲まれている！ 救い出せ！ | Lady Rei's group is surrounded across the castle! Save them! | 令さまは Lady Rei（「様」はカルマの Lord と同じ扱い）。スマホ幅では 2 つに分かれる（日本語も） |

### 苦戦と救出（9 行）

4 人は別々の拠点で囲まれている（令は味方拠点、結は五の砦、紫苑は九の砦、餡音は十の砦）。
苦戦の一言は、助ける前に体力が半分を切った時に 1 回だけ出る（早く助ければ出ない）。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga2ShinKusenRei` | 令 | くっ…この数、一人では…！ | Ngh... Too many for me alone...! | 苦戦。助ける前に体力が半分を切った時だけ |
| `Serifu.Iga2ShinShurai2` | 令 | 結が巻物を持って五の砦へ逃げたの。お願い、あの子を！ | Yui fled to Fort 5 with the scroll. Please, save her! | 五の砦は Fort 5（names.md）。巻物は scroll。「あの子を」は save her |
| `Serifu.Iga2ShinKusenYui` | 結 | 巻物は渡さない…！ でも、もうもたない…！ | You won't get the scroll...! But I can't last...! | 苦戦 |
| `Serifu.Iga2ShinGobanGekiha` | 結 | 餡音ちゃんと紫苑は、城の一番奥で囲まれてる！ | Anne and Shion are trapped deep in the castle! | 「餡音ちゃん」の呼び方は訳に出していない。囲まれてるは trapped（幅のため） |
| `Serifu.Iga2ShinKusenShion` | 紫苑 | ひっ…まだ来る…！ だれか…！ | Eek... They keep coming...! Someone...! | 苦戦。人見知りの怯え |
| `Serifu.Iga2ShinKyushutsuShion` | 紫苑 | 来てくれたんですね…！ 恩に着ます…！ | You came for me...! I am in your debt...! | です・ますは短縮形なしで |
| `Serifu.Iga2ShinKusenAnne` | 餡音 | ちょっと…さすがに多すぎない…！？ | Hey... Isn't this way too many...?! | 苦戦。軽口 |
| `Serifu.Iga2ShinKyushutsuAnne` | 餡音 | 遅いよ〜！ …でも、ありがと！ | You're late~! ...But thanks! | 「〜」は ASCII の ~ |
| `Serifu.Iga2ShinKyushutsu` | 結 | これで四人そろったね。みんな！ 行くわよ！ | That's all four of us. Everyone! Let's go! |  |

### 段の進み（8 行）

段が済んだ時（襲来・五の砦へ着いた・七の砦へ着いた・十一の砦へ着いた）に出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga2ShinShurai4` | ハヤテ | 追手が来るぞ！ 四の砦を落として、二の門を開けろ！ | Pursuers coming! Take Fort 4 and open Gate 2! | 追手は pursuers（names.md の Pursuer A）。四の砦は Fort 4、二の門は Gate 2（hud.md の段の目標の訳案と同じ） |
| `Serifu.Iga2ShinGoban2` | 令 | お父様！ なんで…！？ | Father! Why...?! | お父様は Father |
| `Serifu.Iga2ShinGoban4` | 令 | 目が虚ろ…。誰かに操られているのね | His eyes are hollow... Someone is controlling him. | 操られているは controlling / controlled |
| `Serifu.Iga2ShinNanaban1` | ハヤテ | 岩爺に咲耶、狐白…三人同時か！ しつこい連中だ！ | Ganzi, Sakuya, Kohaku... All three at once! They never quit! | スマホ幅では 2 つに分かれる（日本語も） |
| `Serifu.Iga2ShinNanaban2` | 結 | …咲耶も、様子がおかしい。咲耶も操られてるわ！ | ...Sakuya seems off too. She's being controlled! |  |
| `Serifu.Iga2ShinWana2` | 令 | お父様の幻術よ。三人とも倒さないと解けない！ | Father's illusion jutsu! Defeat all three to break it! | 幻術は illusion jutsu（glossary.md の訳案） |
| `Serifu.Iga2ShinAtoza1` | アトザ | 伊賀の忍、無事か！ 門は開けた、風魔も加勢する！ | Iga ninja, are you safe?! The gate is open. Fuma joins you! | 加勢するは joins you。スマホ幅では 2 つに分かれる（日本語も） |
| `Serifu.Iga2ShinAtoza3` | アトザ | アウンの不義理に、この始末だ。借りはここで返す！ | Aum's affront, now this. I repay the debt here! | 不義理は affront。借りは伊賀1 の勝利の会話と同じ debt |

### 遭遇と追手（3 行）

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga2ShinKohakuSoguu` | 狐白 | 邪魔。どいて。 | In my way. Move. | 最初の狐白に近づいた時に 1 回 |
| `Serifu.Iga2ShinOiteMugen` | 狐白 | 逃げても無駄。兵はまだまだある。 | No use running. Plenty more troops. | 無限の追手の咲耶か狐白が出撃するたびに出る（物語の行でない。待ちが 3 本以上なら 4 秒） |
| `Serifu.Iga2ShinOiteSoguu` | ハヤテ | 追手にかまうな。逃げるぞ！ | Ignore the pursuers. We run! | 追手の将に近づくたびに出る（物語の行でない。待ちが 3 本以上なら 4 秒） |

### 一時退避と最終離脱（8 行）

候補の表は `TaihiSerifu.luau` の人物の組（`Ganzi`・`Sakuya`・`Kohaku`）。人物で引くので、七の砦の 2 度目・十一の砦の罠の岩爺 3 人・無限の追手で出し直した回も同じ行を言う。
付いてくる 4 人とアトザは、このステージでは退避の台詞を出さない。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.TaihiGanzi1` | 岩爺 | 一時撤退する... | Retreating for now... | 一時退避。撤退は retreat（glossary.md の退場の行）。元気なく |
| `Serifu.SaigoGanzi1` | 岩爺 | 一時撤退する... | Retreating for now... | 最終離脱。日本語が同じ文なので英語も同じ文 |
| `Serifu.TaihiSakuya1` | 咲耶 | 一時撤退する... | Retreating for now... | 一時退避。岩爺と同じ文 |
| `Serifu.SaigoSakuya1` | 咲耶 | 一時撤退する... | Retreating for now... | 最終離脱 |
| `Serifu.TaihiKohaku1` | 狐白 | …それは変わり身。残念。 | ...That was a substitute. Too bad. | 一時退避。変わり身は substitute（glossary.md の訳案） |
| `Serifu.TaihiKohaku2` | 狐白 | …退く。次は本物が行く。 | ...I withdraw. The real one comes next. | 一時退避。退くは withdraw |
| `Serifu.SaigoKohaku1` | 狐白 | …変わり身も尽きた。ここは引く。 | ...Out of substitutes. I pull back here. | 最終離脱。死と断定しない |
| `Serifu.SaigoKohaku2` | 狐白 | …巻物は、必ずもらう。 | ...I will have that scroll. | 最終離脱 |

### 脱出の締め（4 行）

`Ketchaku.luau` の `stageShime` の `Dasshutsu`。脱出地点へ着いて勝った時に、戦闘の画面のまま足元の帯に 1 行ずつ出て、最後の行の約 3.5 秒後に勝敗の表示が出る。

| キー | 話者 | 日本語 | 英訳 | 備考 |
|---|---|---|---|---|
| `Serifu.Iga2ShinDasshutsu` | 令 | 全員いるね、よかった…。 | Everyone is here. Thank goodness... | 脱出地点へ着いた時の 1 本目 |
| `Serifu.Iga2ShinDasshutsuAtoza1` | アトザ | 風魔には全軍撤退命令がでている。しかし狐白が暴走している。 | Fuma was told to retreat. Yet Kohaku runs wild. | 全軍撤退命令は was told to retreat（全軍は幅のため省いた）。暴走は runs wild |
| `Serifu.Iga2ShinDasshutsuAtoza2` | アトザ | あれは狐白じゃない。甲賀の岩爺も様子がおかしい。 | That is not Kohaku. Koga's Ganzi is odd too. | 様子がおかしいは odd |
| `Serifu.Iga2ShinDasshutsuAtoza3` | アトザ | 確かめるぞ。次は甲賀の城だ！ | We will find out. Next, Koga Castle! | 甲賀の城は Koga Castle（names.md の `Stage.Iga3.Name`）。この行の約 3.5 秒後に勝敗の表示 |

### 伊賀1 と同じ行（6 行。表は serifu-iga1.md）

| キー | 話者 | このステージで出る場面 |
|---|---|---|
| `Serifu.TaihiFuma1`〜`3` | 護衛・近習・追手甲〜戊 | 岩爺の護衛 2 人と追手の将の一時退避 |
| `Serifu.SaigoFuma1`〜`2` | 同じ | 同じ将の最終離脱 |
| `Serifu.Uchitori` | 撃破したプレイヤーのキャラクター | 敵の将の最終撃破 |

## 話者の名前

名前の表（`src/shared/MojiHyoNames.luau`。#392）に、このステージの話者の行は全部あった。足した行は無い。

| 話者 | 日本語 | 英語 |
|---|---|---|
| 味方軍の首領 | 味方首領 ハヤテ | Hayate（首領の話者の欄は、英語は名前だけ。#393） |
| 付いてくる 4 人 | 令・結・紫苑・餡音 | Rei・Yui・Shion・Anne |
| 終盤に加わるアトザ | アトザ | Atoza（このステージでは首領でないので、日本語も名前だけ） |
| 敵の将 | 狐白・咲耶・岩爺 | Kohaku・Sakuya・Ganzi（七の砦・十一の砦の別の出会いの ID も同じ名前） |
| 名の無い敵の将 | 護衛・近習・追手甲〜戊 | Escort・Retainer・Pursuer A〜E |
| 討ち取りのプレイヤーのキャラクター | 刃・酉花・石舟斎・金鬼 | Jin・Torika・Sekishusai・Kana-Oni |

## 行数と秒の見積もり

実画面では測っていない。足元の帯（`KaiwaObi.luau`）の本文の幅を、タッチの配置の計算（`TouchLayout.compute` → `KaiwaObi.touchInputOf` → `okibaOf` → `honbunMaxOf`）で出し、文の幅を README の「はみ出しの推定と対処案」の決まりで数えて、`KaiwaBunkatsu.wakeru` に 2 行までの条件で分けさせた。

- 文字の幅は、README の決まり（英字は文字の大きさの 0.6 倍、空白と細い字は 0.3 倍、大文字は 0.7 倍、太字は 1.075 倍、日本語は 1 倍）の英字に 0.85 を掛けた。#393 の Studio の値（749×388、話者 Hayate の幅 55、「Fuma is attacking...? Absurd...! To what end?」の 45 字が 2 行で TextFits）に合うのがこの倍率で、決まりのままだと同じ行が 4 行になる。合わせたのはこの 1 行だけなので、下の値は見込み
- 顔はどの話者にもあるものとして数えた

| 画面 | 帯の幅 | 本文の文字 | 名前の文字 | 本文に使える幅（Hayate・Kohaku / Atoza・Shion / Rei・Yui） |
|---|---|---|---|---|
| PC 1920×1080 | 880 | 30 | 23 | 496・490 / 509 / 534 |
| PC 1366×768 | 819 | 22 | 17 | 487・482 / 496 / 515 |
| スマホ 844×390（タッチ） | 506 | 20 | 16 | 258・253 / 267 / 284 |
| スマホ 749×388（タッチ。Studio の iphone_14 の模擬） | 449 | 20 | 16 | 215・210 / 224 / 241 |
| スマホ 667×375（タッチ） | 420 | 20 | 16 | 192・187 / 201 / 218 |

### スマホ幅 749×388 の 1 行の字数の目安

35 行の英訳の 1 字の平均の幅は、20 ピクセルの太字で約 8.6 ピクセル（決まりのままなら約 10.1）。語の途中で折らないので、1 行に入る字数は幅を平均で割った値より 2〜3 字少ない。

| 話者 | 本文の幅 | 1 行の目安 | 2 行（1 つの枠）の目安 |
|---|---|---|---|
| Hayate・Kohaku・Sakuya | 約 210〜215 | 約 22 字 | 約 44 字 |
| Atoza・Shion・Ganzi・Anne | 約 224〜228 | 約 24 字 | 約 48 字 |
| Rei・Yui | 約 241 | 約 26 字 | 約 52 字 |

決まりのまま（0.85 を掛けない）なら、同じ順に 2 行で約 38・40・44 字。

### 行ごとの見積もり

- 「行」は「日本語の行数/英語の行数[英語を分けた部分の数]」。帯の本文は 2 行までで、超える文は `KaiwaBunkatsu` が分けて順に出す（切れない・はみ出さない）
- 出す秒は台本の日本語の長さで決まる秒（`Serifu.battleTime`。20 字まで 5.5 秒、超えた 1 字ごとに 0.1 秒、上限 8 秒）。言語で分けていない
- 英語の字/秒は、英語の字数を出す秒で割った値。どの行も 10.2 字/秒以下（伊賀1 は 13 字/秒以下）

| 台詞 ID | 日本語の字 | 英語の字 | 出す秒 | 英語の字/秒 | PC 1920 行 | PC 1366 行 | スマホ 844 行 | スマホ 749 行 | スマホ 667 行 |
|---|---|---|---|---|---|---|---|---|---|
| `Iga2ShinKaishi2` | 33 | 62 | 6.8 | 9.1 | 2/2[1] | 2/2[1] | 3/3[2] | 4/3[2] | 4/4[2] |
| `Iga2ShinKaishi3` | 18 | 37 | 5.5 | 6.7 | 1/1[1] | 1/1[1] | 1/2[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinKaishi7` | 26 | 60 | 6.1 | 9.8 | 2/2[1] | 2/2[1] | 2/3[2] | 3/3[2] | 3/4[2] |
| `Iga2ShinKusenRei` | 13 | 32 | 5.5 | 5.8 | 1/1[1] | 1/1[1] | 1/1[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinShurai2` | 26 | 53 | 6.1 | 8.7 | 2/2[1] | 2/1[1] | 2/2[1] | 3/2[1] | 3/2[1] |
| `Iga2ShinKusenYui` | 21 | 49 | 5.6 | 8.8 | 2/2[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/3[2] |
| `Iga2ShinGobanGekiha` | 22 | 46 | 5.7 | 8.1 | 2/2[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/3[2] |
| `Iga2ShinKusenShion` | 15 | 39 | 5.5 | 7.1 | 1/2[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinKyushutsuShion` | 19 | 41 | 5.5 | 7.5 | 2/1[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinKusenAnne` | 17 | 35 | 5.5 | 6.4 | 1/1[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinKyushutsuAnne` | 15 | 28 | 5.5 | 5.1 | 1/1[1] | 1/1[1] | 2/1[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinKyushutsu` | 21 | 42 | 5.6 | 7.5 | 2/2[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinShurai4` | 25 | 45 | 6.0 | 7.5 | 2/2[1] | 2/1[1] | 2/2[1] | 3/2[1] | 3/3[2] |
| `Iga2ShinGoban2` | 11 | 16 | 5.5 | 2.9 | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] |
| `Iga2ShinGoban4` | 17 | 50 | 5.5 | 9.1 | 1/2[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/3[2] |
| `Iga2ShinNanaban1` | 24 | 60 | 5.9 | 10.2 | 2/2[1] | 2/2[1] | 2/3[2] | 3/3[2] | 3/4[2] |
| `Iga2ShinNanaban2` | 23 | 48 | 5.8 | 8.3 | 2/2[1] | 1/1[1] | 2/2[1] | 2/2[1] | 3/2[1] |
| `Iga2ShinWana2` | 22 | 54 | 5.7 | 9.5 | 2/2[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/3[2] |
| `Iga2ShinAtoza1` | 24 | 59 | 5.9 | 10.0 | 2/2[1] | 2/2[1] | 2/2[1] | 3/3[2] | 3/3[2] |
| `Iga2ShinAtoza3` | 24 | 47 | 5.9 | 8.0 | 2/2[1] | 2/1[1] | 2/2[1] | 3/2[1] | 3/2[1] |
| `Iga2ShinKohakuSoguu` | 7 | 16 | 5.5 | 2.9 | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] |
| `Iga2ShinOiteMugen` | 16 | 35 | 5.5 | 6.4 | 1/1[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/2[1] |
| `Iga2ShinOiteSoguu` | 13 | 28 | 5.5 | 5.1 | 1/1[1] | 1/1[1] | 1/1[1] | 2/2[1] | 2/2[1] |
| `TaihiGanzi1` | 9 | 21 | 5.5 | 3.8 | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] |
| `SaigoGanzi1` | 9 | 21 | 5.5 | 3.8 | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] |
| `TaihiSakuya1` | 9 | 21 | 5.5 | 3.8 | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] |
| `SaigoSakuya1` | 9 | 21 | 5.5 | 3.8 | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] |
| `TaihiKohaku1` | 12 | 34 | 5.5 | 6.2 | 1/1[1] | 1/1[1] | 1/2[1] | 2/2[1] | 2/2[1] |
| `TaihiKohaku2` | 12 | 39 | 5.5 | 7.1 | 1/2[1] | 1/1[1] | 1/2[1] | 2/2[1] | 2/2[1] |
| `SaigoKohaku1` | 16 | 40 | 5.5 | 7.3 | 1/1[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/2[1] |
| `SaigoKohaku2` | 11 | 27 | 5.5 | 4.9 | 1/1[1] | 1/1[1] | 1/1[1] | 1/1[1] | 2/2[1] |
| `Iga2ShinDasshutsu` | 12 | 35 | 5.5 | 6.4 | 1/1[1] | 1/1[1] | 1/2[1] | 1/2[1] | 2/2[1] |
| `Iga2ShinDasshutsuAtoza1` | 29 | 47 | 6.4 | 7.3 | 2/2[1] | 2/1[1] | 3/2[1] | 3/2[1] | 4/3[2] |
| `Iga2ShinDasshutsuAtoza2` | 24 | 44 | 5.9 | 7.5 | 2/2[1] | 2/1[1] | 2/2[1] | 3/2[1] | 3/3[2] |
| `Iga2ShinDasshutsuAtoza3` | 14 | 36 | 5.5 | 6.5 | 1/1[1] | 1/1[1] | 2/2[1] | 2/2[1] | 2/2[1] |

### 長さの印を付けた行

**スマホ幅 749×388 で 2 つに分かれる見込みの行（4 行）。** どれも日本語も同じ画面で 2 つに分かれる行で、訳を短くしても 1 つの枠には収まらない長さの文。

| 台詞 ID | 話者 | 英語の字 | 分かれ方（見込み） | 部分ごとの秒の合計 |
|---|---|---|---|---|
| `Iga2ShinKaishi2` | Hayate | 62 | Fuma, and now Koga ninja too...! / What is this, Sakuya! Kohaku! | 約 8.1 秒（台本の秒 6.8） |
| `Iga2ShinKaishi7` | Hayate | 60 | Lady Rei's group is surrounded / across the castle! Save them! | 約 7.9 秒（6.1） |
| `Iga2ShinNanaban1` | Hayate | 60 | Ganzi, Sakuya, Kohaku... / All three at once! They never quit! | 約 7.9 秒（5.9） |
| `Iga2ShinAtoza1` | Atoza | 59 | Iga ninja, are you safe?! / The gate is open. Fuma joins you! | 約 7.8 秒（5.9） |

- 分けた部分は、部分ごとに「1.6 秒 + 1 字 0.08 秒」まで延びる（`KaiwaBunkatsu.jikanOf`）。上の 4 行は、スマホでは台本の秒より 1.3〜2.0 秒長く出て、後ろの台詞と目標の指示がその分遅れる（順番は変わらず、物語の行は落ちない）。開始の 3 行では、ハヤテの 2 行で合わせて約 3 秒延びる見込み
- **2 行ぎりぎりの行（決まりのままの幅なら 2 つに分かれる 14 行）**: `Iga2ShinShurai2`・`Iga2ShinKusenYui`・`Iga2ShinGobanGekiha`・`Iga2ShinKusenShion`・`Iga2ShinShurai4`・`Iga2ShinGoban4`・`Iga2ShinNanaban2`・`Iga2ShinWana2`・`Iga2ShinAtoza3`・`TaihiKohaku1`・`TaihiKohaku2`・`SaigoKohaku1`・`Iga2ShinDasshutsuAtoza1`・`Iga2ShinDasshutsuAtoza2`。分かれる場所は、`Iga2ShinGobanGekiha`（trapped / deep）のほかは文の終わり
- **脱出の締めの 4 行**: 決着から 0.25 秒で令、5.75 秒・12.15 秒・18.05 秒でアトザの 3 行、21.3 秒で勝敗の表示（サーバーが台本の日本語の秒で送る）。最後の「We will find out. Next, Koga Castle!」（36 字）は勝敗の表示まで約 3.3 秒（約 11 字/秒）。アトザの 1 行目と 2 行目（47 字・44 字）は 749×388 で 2 行に収まる見込みだが、ぎりぎりの行で、分かれると合わせて約 1.2 秒延び、最後の行を読む間が約 2 秒に縮む。**Studio のスマホ幅で、この 2 行が 1 つの枠に収まるかを見る**
- **何度も出る行**: `Iga2ShinOiteMugen`（35 字）・`Iga2ShinOiteSoguu`（28 字）と一時退避の行は物語の行でないので、後ろに 3 本以上待っていると 4 秒で送られる（35 字で約 9 字/秒）
- **スマホ 667×375**: 分かれる行が増える見込み（上の表の `[2]`。11 行）。749×388 より本文が 23 ピクセル狭い
- **PC**: 35 行とも 2 行に収まる見込み

## 残したこと

- **段の目標の 10 行（`DankaiIga2ShinShurai` など）は、英語の画面でも日本語のまま出る。** 文は `Serifu.luau` の表にあり、符号（`Serifu.fugoOf`）のキーは `Serifu.DankaiIga2ShinShurai` の形になる。画面の文字（#418）の範囲なので、この表には入れていない。訳案は hud.md の `Mokuhyo.Dankai.Iga2Shin.*` にある（今の 10 段より前の文の行が混じっている）。#418 で `MojiHyoSerifu.luau` に行を足す時は、`MojiHyoSerifu.spec.luau` の行数（83）と対訳表の照らし（どの行も serifu-iga1.md か serifu-iga2.md にある）を一緒に直す
- 台詞の中の拠点と門の名前（Fort 4・Fort 5・Gate 2）は文に直に書いた。名前の表（`Kyoten.Iga2Shin.*`）の訳を替える時は、この表の 2 行（`Iga2ShinShurai2`・`Iga2ShinShurai4`）も直す
- Studio・スマホ実機・複数人では確かめていない

## 決めてほしいこと

- **スマホ幅で 2 つに分かれる 4 行を、内容を削って 1 つの枠に収めるか。** 今の訳は日本語の内容を全部残していて、749×388 では日本語と同じく 2 つに分かれる（切れない・はみ出さない。部分ごとの秒が延びる）。1 つの枠（2 行）に収めるには、下のように内容を削ることになる（見積もりでは 4 つとも 2 行に収まる）

| 台詞 ID | 削った案 | 削る内容 |
|---|---|---|
| `Iga2ShinKaishi2` | Fuma and Koga both...! Why, Sakuya! Kohaku! | 「忍びまで」「どういうつもりだ」を Why に縮める |
| `Iga2ShinKaishi7` | Lady Rei's group is surrounded! Save them! | 「城のあちこちで」 |
| `Iga2ShinNanaban1` | All three at once! They never quit! | 3 人の名前（岩爺に咲耶、狐白） |
| `Iga2ShinAtoza1` | The gate is open, Iga ninja! Fuma joins you! | 「無事か」 |

- 幻術（illusion jutsu）と変わり身（substitute）の訳語。開発の訳案として glossary.md に足した
- 脱出の締めのアトザの 1 行目は、幅のために「全軍」を訳に出していない（Fuma was told to retreat.）。入れるなら All Fuma forces were told to retreat. で、スマホ幅では 2 つに分かれる
