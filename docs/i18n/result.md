# リザルトの文言

ステージの決着の後の結果の画面（`ResultController.luau`・`KekkaGamen.luau`・`ResultMessage.luau`・`MojiHyoResult.luau`）の文。
キャラクター・秘計・ステージの名前は [names.md](names.md) と [hikei-tokugi.md](hikei-tokugi.md) にある。
出典の行は `210076b` の時点のもの（`19b5547` で足した `Result.Reason.SoloShibo` は `5172960` の時点のもの。ずれた行は README の「差分の追跡」）。
列と状態の意味は [README](README.md) にある。
#391 から、`Result.Headline.Victory`・`Result.Headline.Defeat`・`Result.Elapsed` の 3 行は言語ごとの表（`src/shared/MojiHyo.luau`）にあり、画面が `Moji.get` で引く（README の「文を引く入口」。出典の列は移す前の行のまま）。
`bda9337c`（#150・#151 の PM判断 2026-11-16）から、成長要素（特技ツリー・巻物・熟練度・秘計の習得条件）を通常の遊び方から外したので、`Result.Section.Makimono`・`Result.Section.Jukurendo`・`Result.Makimono`・`Result.Jukurendo` と、新しく覚えた秘計の行 は画面に出ない（行と訳は残す。コードに文が残っているものもある）。

## 勝敗と理由

表に無い理由は、理由の ID をそのまま出す（`ResultMessage.reasonOf`）。
#109 の `19b5547` から、ソロ（1人で出撃した戦い）でソロの初回死亡敗北が効いている出撃では、戦闘中に倒れたらその場で負け（`Result.Reason.SoloShibo`）になる。
その出撃には兵力が無いので、`Result.Reason.HeiryokuZero` は出ない（README の「出る場面が変わった文言」）。
#179 の `20661ef`（PM判断 2026-10-28 朝「再出撃の予約競合を最優先」）から、2人以上の出撃で、残り1の兵力をほかの人の再出撃が予約している間に、倒れた人の再出撃の時間が来ても、すぐ `Result.Reason.HeiryokuZero` の負けにしない。
予約が使われたら兵力0の負けになり、取り消されたら残りの兵力で再出撃させる（README の「出る場面が変わった文言」）。
#139 #137 の `f7226f7` から、刃の骨の体が奈落へ落ちたときも、体の消える高さの 100 スタッド上で倒れたことにするので、ソロの初回死亡敗北が効いている1人の出撃では `Result.Reason.SoloShibo` の負けになり、2人以上の出撃では再出撃で兵力を使う（兵力0なら `Result.Reason.HeiryokuZero`）。前は倒れた記録が無いまま、兵力を使わずに出し直されていた（README の「出る場面が変わった文言」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Result.Headline.Victory` | 勝敗の見出し | 勝利 | Victory | なし | `src/shared/ResultMessage.luau:31` | 訳案 |  |
| `Result.Headline.Defeat` | 勝敗の見出し | 敗北 | Defeat | なし | `src/shared/ResultMessage.luau:31` | 訳案 |  |
| `Result.Reason.TekigunShuryoGekiha` | 勝敗の理由 | 敵軍の首領を討ち取った | Defeated the enemy commander | なし | `src/shared/ResultMessage.luau:19` | 訳案 | 用語 首領 |
| `Result.Reason.TekigunHonjinSeiatsu` | 勝敗の理由 | 敵軍の本陣を制圧した | Captured the enemy main camp | なし | `src/shared/ResultMessage.luau:20` | 訳案 |  |
| `Result.Reason.Dasshutsu` | 勝敗の理由 | 城を脱出した | Escaped the castle | なし | `src/shared/ResultMessage.luau:21`（`8e4a5454` の時点） | 訳案 | 仮訳、`fb23b785`（#159）で足した、段階の目標のあるステージ（伊賀2の灰箱。開発確認用）の最後の段の脱出の勝ち。`977bdb1b` から、伊賀2の新しい配置の灰箱（開発確認用）の最後の段の勝ちにも出る。文は台本ができるまでの開発の仮、幅は字の幅を測った（英語 203px、欄 480px。README の「伊賀2の灰箱の札・段階の目標・脱出の理由の幅」） |
| `Result.Reason.Koga2` | 勝敗の理由 | 船に乗り、甲賀へ退いた | Fell back to Koga by boat | なし | `src/shared/Stages.luau` の `shoriRiyu` | 訳案 | 仮訳、甲賀2 で勝った時だけ（#671） |
| `Result.Reason.Koga3` | 勝敗の理由 | 令を退け、伊賀の城を落とした | Took the Iga castle from Rei | なし | `src/shared/Stages.luau` の `shoriRiyu` | 訳案 | 仮訳、甲賀3 で勝った時だけ（#694） |
| `Result.Reason.MikatagunHonjinKanraku` | 勝敗の理由 | 味方軍の本陣が陥落した | Our main camp has fallen | なし | `src/shared/ResultMessage.luau:21` | 訳案 |  |
| `Result.Reason.MikatagunShuryoGekiha` | 勝敗の理由 | 味方軍の首領が敗走した | Our commander was routed | なし | `src/shared/ResultMessage.luau:22` | 訳案 | 用語 首領 |
| `Result.Reason.SoloShibo` | 勝敗の理由 | 力尽きた | You went down | なし | `src/shared/ResultMessage.luau:23` | 訳案 | ソロの戦いで戦闘中に倒れたときの負け、倒れるは秘計の知らせの down（`HikeiNotice.Failure.Down`）と、出撃前の画面の `Selection.Shutsugeki.SoloShibo`（`2a0f0a5` の前は戦況の `BattleStatus.SoloShibo`）の downed にそろえた |
| `Result.Reason.HeiryokuZero` | 勝敗の理由 | 兵力が尽きた | Out of respawns | なし | `src/shared/ResultMessage.luau:23` | 訳案 | 用語 兵力（glossary.md の Respawns。PM判断 2026-10-21 で Reserves から直した。Reserves は予備兵の語） |
| `Result.Reason.TimeUp` | 勝敗の理由 | 時間切れ | Time's up | なし | `src/shared/ResultMessage.luau:24` | 訳案 |  |

## 欄とボタン

ボタンは勝敗どちらも「ロビーへ戻る」だけ（「もう一度挑む」は本人の指示で 2026-12-17 に外した）。
#636 で画面を作り直し、撃破数・敵将・時間・傷・評価の印を順に出すようにした。評価の印の S・A・B・C は英語でも同じ字で、文言の表には無い。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Result.Elapsed` | 経過時間の行 | 経過時間　{time} | Time  {time} | `{time}` 経過時間（分:秒、`ResultMessage.formatElapsed`） | `src/client/Controllers/ResultController.luau:424` | 訳案 | #636 から画面に出ない |
| `Result.Section.Gekihasu` | 欄の見出し | 撃破数 | KOs | なし | `src/client/Controllers/ResultController.luau:198` | 訳案 | 用語 撃破。#636 から画面に出ない |
| `Result.Komoku.Sho` | 数の名前 | 敵将 | Enemy Jonin | なし | `src/shared/MojiHyoResult.luau` | 訳案 | #636 |
| `Result.Komoku.Toki` | 数の名前 | 時間 | Time | なし | `src/shared/MojiHyoResult.luau` | 訳案 | #636 |
| `Result.Komoku.Kizu` | 数の名前 | 傷 | Damage Taken | なし | `src/shared/MojiHyoResult.luau` | 訳案 | #636 |
| `Result.Section.Makimono` | 欄の見出し | 得た巻物 | Scrolls Earned | なし | `src/client/Controllers/ResultController.luau:199` | 訳案 |  |
| `Result.Section.Jukurendo` | 欄の見出し | 秘計の熟練度 | Stratagem Mastery | なし | `src/client/Controllers/ResultController.luau:200` | 訳案 | 用語 秘計・熟練度 |
| `Result.Section.Unsaved` | 得た巻物・秘計の熟練度・新しく開放したステージの見出しの後ろ（保存できていないとき） | {title}（未保存） | {title} (Unsaved) | `{title}` 欄の見出し | `src/shared/ResultMessage.luau:62` | 訳案 | `9fde378`（#150）から、新しく開放したステージの見出しにも進行の未保存で添える。`4687ae1` から、進行を読めていない間のクリアの見出しは下の `Result.Section.UnlockedMikakunin`・`UnlockedMikakuninUnsaved` の固定の文 |
| `Result.Section.NewlyLearned` | 欄の見出し | 新しく覚えた秘計 | Newly Learned Stratagems | なし | `src/client/Controllers/ResultController.luau:201` | 訳案 | 用語 秘計 |
| `Result.Section.NewlyUnlocked` | 欄の見出し | 新しく開放したステージ | Newly Unlocked Stages | なし | `src/shared/ResultMessage.luau:71`（`4687ae1` から。`9fde378` の時点は `ResultController.luau:48` の定数 `UNLOCKED_TITLE`） | 訳案 |  |
| `Result.Section.UnlockedMikakunin` | 欄の見出し（`4687ae1`（#150）から。保存済みの進行を読めていない間のクリアで、前から開放していたかが分からないとき） | 開放したステージ（未確認） | Unlocked Stages (Unconfirmed) | なし | `src/shared/ResultMessage.luau:69` | 訳案 | 「新しく」を言わない。未確認は用語集に無く開発の訳案 |
| `Result.Section.UnlockedMikakuninUnsaved` | 欄の見出し（`4687ae1`（#150）から。上と同じで、進行を保存できていないとき） | 開放したステージ（未保存） | Unlocked Stages (Unsaved) | なし | `src/shared/ResultMessage.luau:69` | 訳案 | 未確認より未保存を優先して1つだけ添える |
| `Result.Retry` | リーダーのボタン（`599dc17` から勝利のリザルトだけ） | もう一度挑む | Try Again | なし | `src/client/Controllers/ResultController.luau:217` | 訳案 | 200×52px・24px。#636 から画面に出ない |
| `Result.ReturnToLobby` | リーダーのボタン（勝敗どちらも 1 つだけ。画面の右下） | ロビーへ戻る | Back to Lobby | なし | `src/client/Controllers/ResultController.luau:225` | 訳案 | 200×52px・24px、英語は約173px |
| `Result.WaitingFor` | リーダー以外への待ちの文 | リーダーの {leader} が次の行動を選んでいます | Leader {leader} is choosing what to do next | `{leader}` リーダーの名前（`Player.Name`） | `src/shared/ResultMessage.luau:76` | 訳案 |  |
| `Result.WaitingForNoName` | リーダー以外への待ちの文（名前が分からない） | リーダーが次の行動を選んでいます | The leader is choosing what to do next | なし | `src/shared/ResultMessage.luau:78` | 訳案 |  |

## 行の文

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Result.StageName` | 新しく開放したステージの行 | 第{order}ステージ　{stage} | Stage {order}: {stage} | `{order}` ストーリーの中の順番、`{stage}` ステージの名前（`Stage.*.Name`） | `src/shared/ResultMessage.luau:49` | 訳案 | 表に無いステージは ID のまま出す。#636 から画面に出ない |
| `Result.Makimono` | 得た巻物の行 | {character}の巻物　+{count} 本 | {character}'s Scrolls  +{count} | `{character}` 決着したときに使っていたキャラクターの名前、`{count}` 得た巻物の数（0 でも出す） | `src/shared/ResultMessage.luau:56` | 訳案 |  |
| `Result.Jukurendo` | 熟練度の行 | {keito}の熟練度　+{gain}（{countName} {count}） | {keito} Mastery  +{gain} ({countName} {count}) | `{keito}` 系統の名前、`{gain}` 上がった熟練度、`{countName}` 戦い方の数の名前（`Keito.*.Count`）、`{count}` その数（括弧の中は名前のある系統だけ） | `src/shared/ResultMessage.luau:63,64` | 訳案 | 用語 熟練度、堅牢の `{countName}` は Relief KOs（救った人数ではなく救援中の撃破数） |
