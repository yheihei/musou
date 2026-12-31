# 甲賀第3ステージの台詞の対訳表

甲賀第3ステージ「望まぬ進軍」（`Koga3`）で出る台詞の英訳（#698）。
日本語は親 Issue #690 の「台詞」の表の文のまま。表に無いのは負けの一言だけで、開発の文。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 日本語の正は `src/shared/Serifu.luau`、ムービーは `src/shared/EventScenes.luau`。英訳の正は `src/shared/MojiHyoSerifu.luau`
- 日本語を直す時は、親 #690 の表・上の正・`MojiHyoSerifu.luau` の 2 つ目・下の表を一緒に直す
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）

## 出る場面

| 場面 | 行数 | 出し方 |
|---|---|---|
| 開戦 | 1 | `SenkyoSerifu.luau` の `Koga3` のきっかけ `Kaishi`。始まりのムービーを見ても飛ばしても、終わった後に出る |
| 城の外の陣を 1 つ落とす | 1 | きっかけ `Seiatsu`（拠点は決めない。最初の 1 つだけ） |
| 外の陣を 3 つ落とす | 1 | きっかけ `Dankai`（1 段 `SotoJin`） |
| 紫苑・結・餡音・金鬼・令と出会う | 5 | きっかけ `Soguu`（`toujo`） |
| 中の砦を落とす | 1 | きっかけ `Seiatsu`（`NakaToride`） |
| 三つの砦を落とす | 1 | きっかけ `Dankai`（3 段 `Sannomaru`） |
| 城に火がつく | 1 | きっかけ `Dankai`（4 段 `Kakei`） |
| 南の山に松明が並ぶ | 2 | コンガはきっかけ `Dankai`（5 段 `Ninomaru`。離脱した後でも声だけで出す `ridatsuDemo`）、ハヤテは同じ段の効果 `Serifu`（`Dankai.luau`） |
| 将の退避・離脱 | 0 | 今ある文だけ。結・餡音・紫苑は伊賀3 の組、名の無い伊賀の将・ハヤテ隊・加勢は組 `Iga`、於兎・宇迦は甲賀2 の組、コンガは `KongaKoga3`、金鬼は組 `KanaOni`（#703） |
| 負け・時間切れ | 1 | `Ketchaku.luau` の `stageShime` の `Koga3`。どの理由でも同じ文 |

- 令は倒れた時に黙る（`Stages.luau` の `mugon`）。勝った後のムービーへつなぐため
- 火計と伊賀2 のつながりは、台詞で説明しない。コンガと金鬼、令・結と岩爺の間柄にも触れない。操作キャラクターを名指ししない
- 段の目標の文（`DankaiKoga3…`）の英訳は `MojiHyoHud.luau`（対訳は [hud.md](hud.md)）

## 口調

甲賀の人物は甲賀1（[serifu-koga1.md](serifu-koga1.md)）・甲賀2（[serifu-koga2.md](serifu-koga2.md)）、伊賀の人物は伊賀3（[serifu-iga3.md](serifu-iga3.md)）と同じ。

| 話者 | 英語の書き方 |
|---|---|
| 岩爺（Ganzi） | 頭領。古風で落ち着いた言い方のまま。短縮形を使わない。操られているので、やさしい言葉は言わせない |
| 金鬼（Kana-Oni） | 唸ってから、乙女の口調に戻る |

## 対訳

### 戦闘中

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga3Kaishi` | 岩爺 | 咲耶を操ったのは、伊賀じゃ。城を落とすぞ | It is Iga that controlled Sakuya. We shall take their castle. | 操られた岩爺の言葉 |
| `Serifu.Koga3SotoJin` | 於兎 | 守りが少ない！ このまま行っちゃおう！ | There's hardly anyone guarding this! Let's keep going! |  |
| `Serifu.Koga3Shinobi` | 令 | 門を閉じて！ ハヤテたちが戻るまで、ここは私が守るわ | Close the gates! Until Hayate and the others return, I will hold this castle. | 敵の令が言う |
| `Serifu.Koga3Shion` | 紫苑 | こ、来ないでください…！ 令さまのところへは、行かせません…！ | P-please, stay back...! I will not let you reach Lady Rei...! | 令さまは Lady Rei（serifu-iga2.md と同じ） |
| `Serifu.Koga3Yui` | 結 | 甲賀の人たちが、どうして…！ この先へは行かせないよ！ | Why would the people of Koga do this...!? You're not getting past me! |  |
| `Serifu.Koga3Anne` | 餡音 | お団子あげるから、帰って！ …だめ？ じゃあ、本気だよ！ | I'll give you dumplings, so go home! ...No? Then I'm getting serious! |  |
| `Serifu.Koga3NakaToride` | 結 | ここはもう、もたない…。母様、巻物をお願い！ | We can't hold this place anymore... Mother, take care of the scroll! | 母様は Mother |
| `Serifu.Koga3Kakei` | 岩爺 | 火を放て。この城を、焼き払うんじゃ | Set the fires. We shall burn this castle to the ground. |  |
| `Serifu.Koga3Enjo` | 令 | 城が燃えてる…！ この煙なら、ハヤテたちにも見えるわ。それまで持ちこたえて！ | The castle is burning...! Hayate and the others will see this smoke. Hold on until they come! |  |
| `Serifu.Koga3KanaOni` | 金鬼 | フゥゥゥ…！ …お城に火をつけるなんて、ひどいです！ | Hnnnngh...! ...Setting a castle on fire is just awful! | 唸り声の後に乙女の口調 |
| `Serifu.Koga3Taimatsu` | コンガ | 南の山が、灯で真っ赤だ…！ 伊賀の人たちが帰ってくる！ | The southern mountains are glowing red with torches...! The people of Iga are coming back! |  |
| `Serifu.Koga3Hayate` | ハヤテ | 令さま、今戻ります！ 奪われた陣を、取り返せ！ | Lady Rei, we are on our way back! Men, retake the camps they stole! | 戦場にいないハヤテの声。直前のコンガの行に続ける |
| `Serifu.Koga3Rei` | 令 | ひとりでも、守り抜くわ。里も、この巻物も、渡さない！ | Even alone, I will protect it all. You will have neither our village nor this scroll! |  |

### 始まりのムービー

### 勝った後のムービー

### 退避・離脱、負け、時間切れ

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.TaihiKanaOni1` | 金鬼 | お、お面が…！ み、見ないでください…！ | M-my mask...! P-please, don't look...! | 親 #690 の表の文。始めの 1 回だけ（#703） |
| `Serifu.Koga3Make` | コンガ | もう、これ以上は無理だよ…！ みんな、いったん退こう！ | We can't keep this up any longer...! Everyone, let's fall back for now! | 開発の文。岩爺が倒れた・本陣が落ちた・時間切れのどれでも通じる文 |
