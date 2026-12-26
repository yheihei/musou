# 甲賀第1ステージの台詞の対訳表

甲賀第1ステージ「消えた咲耶」（`Koga1`）で出る台詞の英訳（#590）。
日本語は親 Issue #585 の「台詞」の表の文のまま。表に無い出来事（味方の将の退避、負け、時間切れ）の 8 行は開発の文。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 日本語の正は `src/shared/Serifu.luau`、勝った後のシーンは `src/shared/EventScenes.luau` の `Koga1Kachi`。英訳の正は `src/shared/MojiHyoSerifu.luau`
- 日本語を直す時は、親 #585 の表・上の正・`MojiHyoSerifu.luau` の 2 つ目・下の表を一緒に直す
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）

## 出る場面

| 場面 | 行数 | 出し方 |
|---|---|---|
| 開始 | 4 | `SenkyoSerifu.luau` の `Koga1` のきっかけ `Kaishi` |
| 敵に初めて当たる | 1 | きっかけ `Sekkin`。味方の隊が谷口の陣に近づいた時 |
| 東の分身を倒す | 2 | きっかけ `Gekiha`。討ち取りの台詞が出る撃破でも省かない（`habukanai`） |
| 西のゴコウと交戦 | 2 | きっかけ `Soguu`。出撃メンバーがゴコウに初めて近づいた時 |
| 西のゴコウを倒す | 1 | `TaihiSerifu.luau` の人物の組 `Goko`。もう戻れない時に 1 度だけ（`ichido`）。再出撃する 1 度目（#652）は `TaihiGoko1` |
| 合流 | 3 | きっかけ `Dankai`（3 段 `Goryu`） |
| 勝った後のシーン | 4 | `EventScenes.luau` の `Koga1Kachi` |
| 味方の将の退避・離脱 | 6 | `TaihiSerifu.luau` のステージの組 `Koga1`。伊賀3 の敵将としての文は使わない |
| 負け・時間切れ | 2 | `Ketchaku.luau` の `stageShime` の `Koga1`。負けの理由はどれも同じ 1 行 |

- 狐白の分身は黙らせる人物（`Stages.luau` の `mugon`）なので、分身を倒しても狐白の台詞は出ない
- 根の国の名は出さない（敵軍の名は伏せる）。操作キャラクターを名指ししない
- 段の目標の文（`DankaiKoga1…`）の英訳は `MojiHyoHud.luau`

## 口調

| 話者 | 英語の書き方 |
|---|---|
| コンガ（Konga） | やさしくて、皆に振り回される。一人称は僕。語尾に `~` を使ってよい |
| 於兎（Oto） | 元気。短縮形と `!` |
| 宇迦（Uka） | 落ち着いた言い方。短い言い切り |
| 咲耶（Sakuya） | 明るくくだけた言い方。短縮形を使う |
| 狐白（Kohaku） | 伊賀2 と同じ。`...` で始め、短く冷たく |
| ゴコウ（Goko） | ノリノリの悪ガキ。Hyahah・Tch などの俗語。狐白先生は Master Kohaku |

## 対訳

### 戦闘中

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga1Kaishi1` | コンガ | 咲耶の砦が、知らない軍に襲われてるんだ。みんな、急ごう！ | Sakuya's fort is under attack by an army we don't know. Everyone, let's hurry! |  |
| `Serifu.Koga1Kaishi2` | 於兎 | 狐白が遊びに来てるだけじゃなかったの！？ 宇迦、どっちが先に着くか勝負ね！ | Kohaku wasn't just visiting!? Uka, let's race to see who gets there first! |  |
| `Serifu.Koga1Kaishi3` | 宇迦 | こんな時まで張り合うの…？ いいわ、受けて立つ | You want to compete even now...? Fine, you're on. |  |
| `Serifu.Koga1Kaishi4` | コンガ | 競うのは構わないけど…隊を置いていかないでよ〜 | I don't mind a race... just don't leave your squads behind~ |  |
| `Serifu.Koga1Teki` | コンガ | あの暗い赤…見たことない装束だなあ。どこの忍だろう | That dark red... I've never seen those outfits. Whose ninja are they, I wonder? |  |
| `Serifu.Koga1Bunshin1` | 於兎 | 丸太！？ 偽物だったの！ | A log!? It was a fake! |  |
| `Serifu.Koga1Bunshin2` | 宇迦 | 変わり身…。なら本物は、砦の中ね | A substitute... Then the real one is inside the fort. | 変わり身は substitute（glossary.md） |
| `Serifu.Koga1Goko1` | ゴコウ | ヒャハッ、来た来た！ 遊ぼうぜ、甲賀！ | Hyahah, here they come! Let's play, Koga! |  |
| `Serifu.Koga1Goko2` | 宇迦 | え？ 誰？ | Huh? Who are you? |  |
| `Serifu.TaihiGoko1` | ゴコウ | ヒャハッ、やるじゃん！ まだ遊び足りねえから、待ってろよ！ | Hyahah, not bad! I'm not done playing, so wait right there! | 開発の文（#652） |
| `Serifu.SaigoGoko1` | ゴコウ | ちぇっ、いいとこだったのに！ ま、足止めは済んだし、狐白先生に任せるか！ | Tch, just as it got fun! Well, I stalled them enough. Your turn, Master Kohaku! |  |
| `Serifu.Koga1Kusen` | 咲耶 | くっ…押されてる…！ みんな、早く来て…！ | Ngh... I'm being pushed back...! Everyone, please hurry...! | 開発の文（#654） |
| `Serifu.Koga1Goryu1` | 咲耶 | みんな！ 来てくれたんだね！ | Everyone! You came for me! |  |
| `Serifu.Koga1Goryu2` | 咲耶 | 狐白、どうしちゃったの…？ いつもの狐白じゃない！ | Kohaku, what happened to you...? This isn't the Kohaku I know! |  |
| `Serifu.Koga1Goryu3` | 狐白 | …咲耶。来て | ...Sakuya. Come. |  |

### 勝った後のシーン

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga1Kachi.K01` | 咲耶 | 狐白！ しっかりして！ | Kohaku! Hang in there! |  |
| `Serifu.Koga1Kachi.K02` | 狐白 | …かかったわね | ...Got you. |  |
| `Serifu.Koga1Kachi.K03` | 於兎 | 咲耶！？ うそ… | Sakuya!? No way... |  |
| `Serifu.Koga1Kachi.K04` | コンガ | …頭領に知らせなきゃ。急ごう | ...We have to tell the chief. Let's hurry. | 頭領は chief（glossary.md） |

### 味方の将の退避・離脱、負け、時間切れ（開発の文）

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.TaihiKoga1Oto` | 於兎 | もう、しつこいんだから！ 兎たち、いったん下がるよ！ | Ugh, they just won't quit! Rabbits, we're falling back for now! | 一時退避 |
| `Serifu.SaigoKoga1Oto` | 於兎 | くやしい…！ 咲耶のこと、お願いね！ | This is so frustrating...! Take care of Sakuya for me! | 最終離脱 |
| `Serifu.TaihiKoga1Uka` | 宇迦 | …少し読み違えたわ。狐たち、一度下がるわよ | ...I misread this a little. Foxes, we fall back for now. | 一時退避 |
| `Serifu.SaigoKoga1Uka` | 宇迦 | ここまでのようね…。咲耶を、必ず助けて | This is as far as I go... Please, save Sakuya. | 最終離脱 |
| `Serifu.TaihiKoga1Konga` | コンガ | いたた…ごめん、僕の隊は少し下がるよ | Ow... Sorry, my squad is falling back a little. | 一時退避 |
| `Serifu.SaigoKoga1Konga` | コンガ | ごめん、僕はもう動けないや…。咲耶を頼んだよ | Sorry, I can't move anymore... Please look after Sakuya. | 最終離脱 |
| `Serifu.Koga1Make` | コンガ | もうもたないよ…。みんな、いったん退こう！ | We can't hold out any longer... Everyone, let's fall back for now! | 負け |
| `Serifu.Koga1Jikan` | コンガ | 時間をかけすぎちゃった…。みんな、いったん退こう | We took too long... Everyone, let's fall back for now. | 時間切れ |
