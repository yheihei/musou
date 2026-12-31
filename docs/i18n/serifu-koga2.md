# 甲賀第2ステージの台詞の対訳表

甲賀第2ステージ「岩爺の追撃」（`Koga2`）で出る台詞の英訳（#671・#678。前の形は #660）。
日本語は親 Issue #656 の「台詞」の表の文のまま。表に無い出来事（味方の将の退避、囲まれた時の一言、負け、時間切れ）は開発の文。
英訳は開発の訳で、本人の確認は受けていない。仕組みは伊賀1（#393）のままで、足したのは表の行だけ。

## 直すとき

- 日本語の正は `src/shared/Serifu.luau`、勝った後のシーンは `src/shared/EventScenes.luau` の `Koga2Kachi`。英訳の正は `src/shared/MojiHyoSerifu.luau`
- 日本語を直す時は、親 #656 の表・上の正・`MojiHyoSerifu.luau` の 2 つ目・下の表を一緒に直す
- 英語は印字できる ASCII だけで書く（三点リーダーは `...`）

## 出る場面

| 場面 | 行数 | 出し方 |
|---|---|---|
| 開始 | 3 | `SenkyoSerifu.luau` の `Koga2` のきっかけ `Kaishi` |
| 橋向こうの陣を落とす | 3 | きっかけ `Dankai`（1 段 `Toka`） |
| ゴコウと交戦 | 1 | きっかけ `Soguu` |
| ゴコウを倒す | 3 | 本人は `TaihiSerifu.luau` のステージの組 `GokoKoga2`。続くコンガと岩爺はきっかけ `Dankai`（2 段 `Tsuigeki`） |
| 於兎・宇迦・コンガが囲まれる | 6 | `Kyuchi.luau` の `FUKAKU`。必ずの災難（大火計・落石・分身）と、谷の奥の追手で文が違う |
| 於兎・宇迦・コンガを救う | 3 | `Kyuchi.luau` の `OREI`（必ずの災難だけ。追手では出さない） |
| 橋を渡ろうとして、橋が落ちる | 4 | 4 段 `Goryu` の効果 `Serifu`（`Dankai.luau`）。岩爺の言い終わりで橋が爆ぜ、見せ場が明けるとシンラが出て名乗る |
| 船待ちの弱音と励まし | 4 | `Goryu` の効果 `Serifu` の欄 `at`。船待ちの残り 3:20 と 2:48（#683） |
| 船が見つかる | 2 | 同じ。残り 2:00 |
| 咲耶と狐白が出る | 4 | 船待ちの 2 つ目の段 `Funamachi2` の効果 `Serifu`。残り 1:30。続く 3 行は 25・45・75 秒後 |
| 船が陣に着けられず、関1 が開く | 2 | 船待ちの 3 つ目の段 `Funamachi3` の効果 `Serifu` |
| 関のゴコウ・シンラが出る | 2 | 段 `Seki1`・`Seki2` の効果 `Serifu` |
| 関のゴコウ・シンラを倒す | 2 | `TaihiSerifu.luau` のステージの組 `GokoSaiKoga2`・`ShinraSaiKoga2`（2 度目の出会いだけの文） |
| 船の前で別れる | 2 | 段 `Seki3` の効果 `Serifu` |
| 勝った後のシーン | 5 | `EventScenes.luau` の `Koga2Kachi` |
| 味方の将の退避・離脱と、狐白を倒す | 8 | `TaihiSerifu.luau` のステージの組 `Koga2` |
| 負け・時間切れ | 3 | `Ketchaku.luau` の `stageShime` の `Koga2` |

- 根の国の名は出さない。ゴコウとシンラは名乗らない（表示は「？？？」）ので、目標の文でも名を出さない。操作キャラクターを名指ししない
- 岩爺が捕まったことは、味方の誰にも言わせない（甲賀3 につながる）
- 段の目標の文（`DankaiKoga2…`）の英訳は `MojiHyoHud.luau`

## 口調

甲賀1（[serifu-koga1.md](serifu-koga1.md)）と同じ。足した人物は次の 2 人。

| 話者 | 英語の書き方 |
|---|---|
| 岩爺（Ganzi） | 頭領。古風で落ち着いた言い方。短縮形を使わない |
| シンラ（???） | 発明家。淡々と事実だけを言う |

## 対訳

### 戦闘中

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga2Kaishi1` | 宇迦 | 狐たちが見つけました。咲耶は狐白に連れられて、つい先ほど国境の川を越えたと…！ | My foxes found them. Kohaku took Sakuya across the border river just moments ago...! |  |
| `Serifu.Koga2Kaishi2` | 岩爺 | この先は甲賀の外じゃ。皆、無理はするな。咲耶も、おぬしらも、誰ひとり欠けてはいかんぞ | Beyond here is no longer Koga. Do not push too hard. Sakuya, all of you... not one may be lost. | 芯の言葉。Koga2Watari2 で受ける |
| `Serifu.Koga2Kaishi3` | コンガ | みんな、聞いたね。頭領の言いつけだよ | You all heard that, right? Chief's orders. | 頭領は chief（glossary.md） |
| `Serifu.Koga2Toka1` | 於兎 | 逃げてく逃げてく！ このまま咲耶のとこまで行っちゃおう！ | Look at them run! Let's go all the way to Sakuya! |  |
| `Serifu.Koga2Toka2` | 宇迦 | …手応えがなさすぎるわ。誘われてる？ | ...They're putting up no fight at all. Are we being lured in? |  |
| `Serifu.Koga2Hashi0` | 岩爺 | 俵で橋を固めよ！ 敵を、ひとりも甲賀へ渡すでないぞ | Barricade the bridge with bales! Not one enemy may cross into Koga! | プレイヤーが橋を渡れなくなる訳（#678） |
| `Serifu.Koga2Goko` | ゴコウ | また遊びに来てくれたのか、甲賀！ 咲耶ならこの奥だぜ！ | Came to play again, Koga!? Sakuya's just up ahead! |  |
| `Serifu.Koga2Wana1` | コンガ | 伏兵だ…！ 北からも、すごい数が来るよ！ | An ambush...! And a huge army's coming from the north! |  |
| `Serifu.Koga2Wana2` | 岩爺 | 罠じゃ！ 皆、わしの陣まで退けい！ | It is a trap! Everyone, fall back to my camp! |  |
| `Serifu.Koga2Sorou` | 岩爺 | 皆、そろうたな。俵をどけい、橋を渡るぞ | Good, all of you are here. Clear the bales. We cross the bridge. |  |
| `Serifu.Koga2Shinra` | シンラ | 橋は、僕が落としたよ。いい仕掛けだろう？ | I brought down the bridge. A fine contraption, isn't it? | 爆破の後に出てきて言う（本人 2026-12-28） |
| `Serifu.Koga2Hashi1` | 宇迦 | 橋が…！ これでは戻れないわ | The bridge...! Now we can't get back. |  |
| `Serifu.Koga2Hashi2` | コンガ | 僕、船を探してくる！ それまで持ちこたえて！ | I'll go find a boat! Hold out until then! |  |
| `Serifu.Koga2Yowane1` | 於兎 | ねえ、まだ来るの…？ もう腕が上がらないよ | They're still coming...? I can't lift my arms anymore. | 船待ちの残り 3:20（#683） |
| `Serifu.Koga2Hagemi1` | 岩爺 | 顔を上げい。わしより先にへばるでないぞ | Lift your head. Do not tire before I do. | #683 |
| `Serifu.Koga2Yowane2` | 宇迦 | …きりがないわ。狐たちも、もう限界よ | ...There's no end to them. My foxes are at their limit. | 残り 2:48（#683） |
| `Serifu.Koga2Hagemi2` | 岩爺 | 踏ん張れい！ 誰ひとり欠けてはいかんぞ！ | Stand firm! Not one of you may be lost! | 芯の言葉（#683） |
| `Serifu.Koga2Fune1` | コンガ | 船、見つけたよ！ もう少しだけ待ってて！ | I found a boat! Just hold on a little longer! | 船待ちの残り 2:00 |
| `Serifu.Koga2Fune1Oto` | 於兎 | 聞いた！？ 船だって！ …もうちょっとだけ、跳べるよ | Did you hear!? A boat! ...I can hop a little longer! | #683 |
| `Serifu.Koga2Fune2` | コンガ | 橋の残骸で、そこには着けられない！ 東の渡し場まで来て！ | The bridge wreckage won't let me land there! Come to the ferry landing in the east! | 橋向こうの陣の下には着けられず、川沿いの関を抜ける訳になる（#678） |
| `Serifu.Koga2Sakuya1` | 於兎 | 咲耶だ！ …ねえ、なんで返事してくれないの？ | It's Sakuya! ...Hey, why won't you answer me? |  |
| `Serifu.Koga2Yowane3` | 宇迦 | なんで咲耶が襲ってくるのよ…！ しかも強い…尋常じゃないわ！ | Why is Sakuya attacking us...!? And she's strong... unbelievably strong! | 残り 1:05（本人 2026-12-28） |
| `Serifu.Koga2Ganzi2` | 岩爺 | 咲耶…！ わしじゃ、分からんのか！ | Sakuya...! It is I! Do you not know me!? | 勝った後のシーンの K01「わしじゃ」と同じ It is I（#678） |
| `Serifu.Koga2Hagemi3` | 岩爺 | あとひと息じゃ！ 船は、必ず来る！ | One last push! The boat will come! | 残り 0:15（#683） |
| `Serifu.Koga2Seki1` | コンガ | 東の関は、僕が開けておいたよ！ 今のうちに抜けて！ | I opened the eastern barrier for you! Get through while you can! | 開けたのはコンガ（本人 2026-12-28）。関は barrier（伊賀4 の関の陣 Barrier Camp と同じ） |
| `Serifu.Koga2GokoSai1` | ゴコウ | もう帰んのかよ！ もっと遊ぼうぜ！ | Leaving already!? Come on, let's play some more! | #678 |
| `Serifu.Koga2ShinraSai1` | シンラ | 退路は閉じた。計算どおりだ | Your escape route is closed. Exactly as calculated. | #678 |
| `Serifu.Koga2Saki` | 岩爺 | 先に行け！ 咲耶は、わしが必ず連れて帰る | Go on ahead! I will bring Sakuya home, no matter what. |  |
| `Serifu.Koga2Watari2` | 岩爺 | 行けい！ 誰ひとり欠けてはならんと、言うたじゃろう！ | Go! I told you, not one of you may be lost! | 芯の言葉を受ける |

### 勝った後のシーン

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.Koga2Kachi.K01` | 岩爺 | 咲耶。わしじゃ。帰ろう | Sakuya. It is I. Let us go home. |  |
| `Serifu.Koga2Kachi.K02` | 咲耶 | … | ... |  |
| `Serifu.Koga2Kachi.K03` | 狐白 | …つかまえた | ...Caught you. |  |
| `Serifu.Koga2Kachi.K04` | コンガ | 頭領！！ 頭領〜〜〜！ | Chief!! Chieeeef! | 誰もいない岸へ叫ぶ（本人 12/31） |
| `Serifu.Koga2Kachi.K05` | コンガ | 誰ひとり欠けるなって言ったのは頭領なのに、その頭領がいなくなっちゃ…だめでしょ… | You're the one who told us not one of us may be lost... So you can't be the one who goes missing... You just can't... | 芯の言葉を受ける（本人 12/31）。岩爺が捕まったとは言わない |

### 救う・囲まれる

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.KyuchiOreiOto` | 於兎 | 助かった〜！ もうだめかと思った！ | Phew, you saved us~! I thought we were done for! |  |
| `Serifu.KyuchiOreiUka` | 宇迦 | 借りができたわね。…急ぎましょう | Looks like I owe you one. ...Let's hurry. |  |
| `Serifu.KyuchiFukakuFukuheiOto` | 於兎 | わっ、囲まれてる！？ いつの間に…！ | Whoa, we're surrounded!? Since when...! | 開発の文 |
| `Serifu.KyuchiFukakuFukuheiUka` | 宇迦 | …不覚ね。狐たちにも気付かせないなんて | ...Careless of me. Not even my foxes noticed. | 開発の文 |
| `Serifu.KyuchiFukakuRakusekiUka` | 宇迦 | 道が塞がれた…！ 囲まれているわ！ | The road is blocked...! We're surrounded! | 落石（見た目 `Rakuseki`。#665） |
| `Serifu.KyuchiFukakuHinoteOto` | 於兎 | あつっ！ 火だよ、火！ 誰か来てー！ | Hot, hot! Fire, there's fire! Somebody help! | 大火計（見た目 `Hinote`。#665） |
| `Serifu.KyuchiFukakuBunshinKonga` | コンガ | 狐白が、ふたり…！？ どっちが本物なの！？ | Two Kohakus...!? Which one is real!? | 分身（見た目 `Bunshin`。#665） |
| `Serifu.KyuchiFukakuFukuheiKonga` | コンガ | うわっ、後ろからも…！ 囲まれちゃったよ！ | Whoa, from behind too...! They've got us surrounded! | 開発の文（#665） |
| `Serifu.KyuchiOreiKonga` | コンガ | ありがとう…！ 橋で、みんなを待ってるね | Thank you...! I'll be waiting for everyone at the bridge. | #665 |

### 退避・離脱、負け、時間切れ（ゴコウの 2 行とシンラの 1 行のほかは開発の文）

| キー | 話者 | 日本語 | 英語 | 覚え書き |
|---|---|---|---|---|
| `Serifu.SaigoGoko2` | ゴコウ | あーあ、負けちゃった。…なーんてな！ 後ろ、見てみろよ！ | Aww, I lost. ...Just kidding! Take a look behind you! | 罠が開く合図 |
| `Serifu.Koga2GokoSai2` | ゴコウ | ちぇっ。…いいのか？ 後ろ、来てるぜ！ | Tch. ...Sure you've got time? Behind you, they're coming! | 関の 2 度目の出会いだけ。後ろから咲耶と狐白が来る（#678） |
| `Serifu.Koga2ShinraSai2` | シンラ | …計算が、合わない | ...My calculations do not add up. | 関の 2 度目の出会いだけ（#678） |
| `Serifu.TaihiKoga2Oto` | 於兎 | もう、数が多すぎ！ 兎たち、いったん下がるよ！ | Ugh, there are way too many! Rabbits, we're falling back for now! |  |
| `Serifu.SaigoKoga2Oto` | 於兎 | ごめん、もう跳べない…。先に戻ってるね | Sorry, I can't hop anymore... I'll head back first. |  |
| `Serifu.TaihiKoga2Uka` | 宇迦 | …ここで無理はしないわ。狐たち、下がるわよ | ...I won't push it here. Foxes, we fall back. |  |
| `Serifu.SaigoKoga2Uka` | 宇迦 | …悔しいけれど、先に戻るわ。皆も、無事でいて | ...It stings, but I'll go back first. Stay safe, everyone. |  |
| `Serifu.TaihiKoga2Konga` | コンガ | いたた…無理はするなって言われてるし、少し下がるね | Ow... We were told not to push too hard, so I'll fall back a little. |  |
| `Serifu.SaigoKoga2Konga` | コンガ | ごめん、先に戻ってるよ…。みんな、無事に帰ってきてね | Sorry, I'll head back first... Everyone, come home safe. |  |
| `Serifu.SaigoKoga2Ganzi` | 岩爺 | 不覚…。わしに構わず、甲賀へ戻れ…！ | How careless of me... Leave me, and return to Koga...! |  |
| `Serifu.SaigoKoga2Kohaku` | 狐白 | …いい。狙いは、あなたじゃない | ...Fine. You were never my target. | 倒せる狐白が倒れた時（開発の文）。狙いは岩爺で、勝った後のシーンにつながる |
| `Serifu.Koga2Goei` | 岩爺 | 誰ひとり欠けてはならんと、言うたのに… | I told you, not one of you may be lost... | 於兎・宇迦・コンガの誰が倒れた時も。芯の言葉を受ける |
| `Serifu.Koga2Make` | コンガ | これ以上は危ないよ…！ みんな、無事でいて…！ | It's too dangerous to go on...! Everyone, please be safe...! | 船を探している間でも、橋が落ちた後でも通じる文 |
| `Serifu.Koga2Jikan` | コンガ | 日が暮れちゃった…。これ以上は進めないよ | The sun's gone down... We can't go any further. |  |
