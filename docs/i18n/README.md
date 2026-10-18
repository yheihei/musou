# 画面の文言と英訳案（下書き）

今ある画面の日本語の文言を画面ごとに一覧にし、英訳案の下書きを付けた（#162）。
対訳の下書きであり、全画面の英語化の完了としては扱わない。
LocalizationTable・翻訳の仕組み・表示の切り替えは、まだ入れていない。
文言は `210076b` の時点の `src/` から取った。

## ファイル

| ファイル | 中身 |
|---|---|
| [glossary.md](glossary.md) | 用語の対訳表 |
| [names.md](names.md) | キャラクター・クラン・奥義・武器・ステージの名前と、NINJAMCP の照合 |
| [title-lobby.md](title-lobby.md) | タイトル画面・ロビーの表記と待機中の表示・サーバーが満員のときの文 |
| [selection.md](selection.md) | 出撃前の画面の見出し・ストーリーとステージ・キャラクター・出撃の帯と、拒否の理由 |
| [hikei-tokugi.md](hikei-tokugi.md) | 秘計・系統と熟練度・特技・能力値と、出撃前の秘計と特技の欄・特技ツリーの窓 |
| [hud.md](hud.md) | 戦闘中の HUD・ボタン表記・戦況・ミニマップ・秘計の知らせ・タッチの操作ボタン・スキップ・戦場の札 |
| [result.md](result.md) | リザルト |

## 件数

| ファイル | 行の数 | 訳案 | 未確定用語 | 未照合 | 未翻訳 |
|---|---|---|---|---|---|
| [title-lobby.md](title-lobby.md) | 9 | 9 | 0 | 0 | 0 |
| [selection.md](selection.md) | 63 | 47 | 16 | 0 | 0 |
| [hikei-tokugi.md](hikei-tokugi.md) | 64 | 42 | 22 | 0 | 0 |
| [hud.md](hud.md) | 54 | 44 | 10 | 0 | 0 |
| [result.md](result.md) | 21 | 14 | 7 | 0 | 0 |
| [names.md](names.md) | 26 | 16 | 5 | 5 | 0 |
| 計 | 237 | 172 | 60 | 5 | 0 |

今の表に未翻訳の行は無い。
一覧から外した台詞（下の「範囲」）は、すべて未翻訳のまま残している。
未確定用語の行は、glossary.md の用語の訳が決まると訳案になる。

## 範囲

画面に出る日本語の文言を一覧にした。
画面の文とボタン、戦場の札と頭上の名札、切断の文と、それらが引く表（`Hikei.luau` の名前と説明など）を含む。

次のものは一覧に入れず、件数と出典だけを書いた。

| 一覧から外したもの | 件数 | 出典 | 外した理由 |
|---|---|---|---|
| 台詞 | 41 | `src/shared/Serifu.luau:14-60` | #14 で変わる途中 |
| イベントシーンの台詞 | 3 | `src/shared/EventScenes.luau:87,96,103` | #14 で変わる途中 |
| 戦況の台詞の発火の表 | 38 | `src/shared/SenkyoSerifu.luau` | 文を持たず、台詞の ID を引くだけ |
| 窓口の返す文 | 数えていない | `src/server/DebugCommand.luau` と各サービスの `DebugCommand.register` | 開発用 |
| ログ・警告・エラーの文 | 数えていない | `warn`・`print`・`error` と `src/client/InputLog.luau` | 画面に出ない |
| 定義の誤りの文 | 数えていない | `Tokugi.validateTree`・`Jukurendo.validate`・`Haichi.validate`・`EventScenes.check` | テストと警告用 |
| 1戦の熟練度の記録の文 | 1 | `src/shared/Jukurendo.luau:280` | サーバーのログだけに出る |
| 下忍と上忍の頭上の名前 | 2 | `src/shared/Config.luau:1652,1664` | 下忍は頭上に出さず、上忍は窓口の `SpawnEnemy` で出した敵だけに出る |
| 素材の出典の記録 | 4 | `src/shared/Sounds.luau:27-29`・`src/shared/Bgm.luau:38-40` | 画面に出ない |
| 英字だけのボタン表記 | 数えていない | `src/shared/InputMap.luau` | 訳さない（Shift・Q・L1・Enter など） |
| 数と時間 | 数えていない | `HUDController.luau` の体力と撃破数・`BattleStatus.formatRemaining`・`ResultMessage.formatElapsed` | 訳さない |
| Roblox 標準の画面 | 数えていない | なし | Roblox が訳す |

## 凡例

| 列 | 中身 |
|---|---|
| ID（仮） | 翻訳の表の Key の案。`画面.部品` か `データ.ID.項目` の形 |
| 画面 | 文言が出る場所 |
| 日本語 | 今の文言。差込変数は英訳案と同じ名前に書き直した |
| 英訳案 | 下書き。未確定用語は glossary.md の1つ目の候補で書いた |
| 差込変数 | `{name}` に入る値と、連結で組む文の作り |
| 出典 | 文言のある `ファイル:行`（`210076b` の時点） |
| 状態 | 訳案・未確定用語・未照合・未翻訳のどれか |
| 備考 | 使っている未確定用語、はみ出しの印、補足 |

| 状態 | 意味 |
|---|---|
| 訳案 | 英訳案があり、未確定の用語も未照合の名前も含まない |
| 未確定用語 | 英訳案が、glossary.md で訳の決まっていない用語を含む |
| 未照合 | 英訳案が、NINJAMCP で英名を確かめられない名前を含む |
| 未翻訳 | 英訳案がまだ無い |

1行の状態は1つにした。
未翻訳・未照合・未確定用語・訳案の順に、先に当てはまるものを書いた。
`\n` は改行を表す。
日本語の列の「　」は、文言にある全角の空白そのものである。
差込変数の列の「なし」は、差込変数の無い行を表す。

### ID（仮）

ID（仮）は翻訳の表の Key の案で、コードの識別子ではない。
データの文言は、そのデータの ID を Key に借りた（`Hikei.Fukuhei.Name`）。
借りたローマ字は識別子のままで、表示名ではない（ADR 0005）。
英訳案の列には、識別子を表示名として書いていない（識別子 `KanaOni` の表示名は Kana-Oni）。
LocalizationTable に入れるときに、Key の形を見直す。

### 英訳案の書き方

| 日本語の書き方 | 英訳案での書き方 |
|---|---|
| 全角の空白「　」での区切り | 半角の空白2つ |
| 区切りの「・」「、」 | 「/」か「, 」 |
| 全角の括弧（） | 半角の () |
| 「1〜3」の波ダッシュ | 「1-3」 |
| 数のあとの「本」「枚」 | 複数形を変えずに済む形（`Scrolls 3`、`Slot 1`） |
| 名前のあとの「の」 | 英語の語順（`{character}'s Skill Tree`） |
| 文の終わりの「。」の省略 | 文の終わりのピリオドも省略 |
| 見出しとボタン | 語の頭を大文字 |
| 文の中の用語 | 小文字（固有名とローマ字の用語は除く） |

連結で組む文は、LocalizationTable では文ごと1つの Key にする方がよい。
英語では語順が変わり、名前の前後に付く語も変わるためである。

## はみ出しの印

幅が分かる部品だけに、備考で「はみ出し注意」か「ぎりぎり」の印を付けた。
はみ出し注意は、英語の見積もりが部品の幅か行数を超えるものである。
ぎりぎりは、英語の見積もりが部品の幅の9割を超えるか、行数の上限ちょうどになるものである。
見積もりは Studio で測った値ではない。
英字は文字の大きさの約0.6倍（空白と細い字は0.3倍、大文字は0.7倍）、日本語は1倍の幅として数えた。
名前の入る文は、Roblox の名前の上限の20字で数えた。
縮めて収める部品（`TextScaled`）と、高さが伸びる部品（`AutomaticSize`）には印を付けていない。

| ファイル | ID（仮） | 印 | 部品と見積もり |
|---|---|---|---|
| [selection.md](selection.md) | `Selection.Header` | はみ出し注意 | 見出し 28px の太字、ゲームパッドでは右の案内を除いて約155px、英語は約259px |
| [selection.md](selection.md) | `Selection.Hint.ShutsugekiHe` | はみ出し注意 | 案内の枠 260px・14px に3つ並べる、ゲームパッドの英語は約281px、日本語は約200px |
| [selection.md](selection.md) | `Selection.Stage.HintMember` | ぎりぎり | 432px・14px で折り返さない、20字の名前で英語は約419px、日本語でも約431px |
| [selection.md](selection.md) | `Selection.Character.PickedBy` | はみ出し注意 | 札の添え書き約94px・14px、20字の名前で英語は約227px、日本語でも約202px |
| [selection.md](selection.md) | `Selection.Shutsugeki.LeaderMark` | はみ出し注意 | メンバーの行 約292px・14px で折り返さない、20字の名前で英語は約303px、日本語でも約296px |
| [selection.md](selection.md) | `Reject.StageNotReady.WithShiken` | はみ出し注意 | 下の文 436px・18px の2行、英語は3行、日本語は2行 |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Fukuhei.Description` | はみ出し注意 | 説明の枠 約192×50px・14px で3行まで、英語は5行 |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Rakuseki.Name` | はみ出し注意 | HUD の秘計の枚 96px・24px、タッチの秘計のボタン 128px・32px、英語は約101px と約134px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Rakuseki.Description` | はみ出し注意 | 説明の枠 約192×50px・14px で3行まで、英語は4行 |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikakei.Name` | はみ出し注意 | HUD の秘計の枚 96px・24px、タッチの秘計のボタン 128px・32px、英語は約132px と約175px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Hyoroko.Name` | はみ出し注意 | HUD の秘計の枚 96px・24px、タッチの秘計のボタン 128px・32px、英語は約100px と約134px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Hyoroko.Description` | はみ出し注意 | 説明の枠 約192×50px・14px で3行まで、英語は4行 |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Bakuhawana.Name` | はみ出し注意 | HUD の秘計の枚 96px・24px、タッチの秘計のボタン 128px・32px、英語は約132px と約175px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Bakuhawana.Description` | はみ出し注意 | 説明の枠 約192×50px・14px で3行まで、英語は5行、日本語でも4行 |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Kishinka.Name` | はみ出し注意 | HUD の秘計の枚 96px・24px、タッチの秘計のボタン 128px・32px、英語は約144px と約192px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Kishinka.Description` | ぎりぎり | 説明の枠 約192×50px・14px で3行まで、英語は3行 |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikatsu.Name` | ぎりぎり | HUD の秘計の枚 96px・24px、タッチの秘計のボタン 128px・32px、英語は約96px と約129px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikatsu.Description` | はみ出し注意 | 説明の枠 約192×50px・14px で3行まで、英語は4行 |
| [hikei-tokugi.md](hikei-tokugi.md) | `Keito.Title` | はみ出し注意 | 約194px・14px で末尾を切る、英語は知略で約251px、堅牢で約210px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Keito.ProgressNext` | はみ出し注意 | 約238px・14px で末尾を切る、英語は約243px、Proficiency では約276px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Selection.Hikei.Hint` | はみ出し注意 | 432px・14px で折り返さない、英語はキーボードで約407px、ゲームパッドで約606px、日本語もゲームパッドで約493px |
| [hikei-tokugi.md](hikei-tokugi.md) | `Selection.Hikei.BadgeMine` | はみ出し注意 | 札の右上 約127px・14px で名前の行に重ねる、ゲームパッドの英語は約129px で名前とも重なる |
| [hikei-tokugi.md](hikei-tokugi.md) | `Selection.Hikei.PickedBy` | はみ出し注意 | 約127px・14px、10字の名前で英語は約148px、20字なら日本語でも約202px |
| [hud.md](hud.md) | `HikeiNotice.Uchikeshi` | はみ出し注意 | 約294px・14px で末尾を切る、20字の名前で英語は約317px、日本語でも約296px |
| [hud.md](hud.md) | `HikeiNotice.Kigengire` | ぎりぎり | 約294px・14px、20字の名前で英語は約288px |
| [hud.md](hud.md) | `TouchControls.Attack` | はみ出し注意 | 直径 140px の丸・44px の太字、英語は約158px |
| [names.md](names.md) | `Character.Sekishusai.Name` | はみ出し注意 | 札の名前 約94px・18px、英語は約96px |
| [names.md](names.md) | `Character.ShikenShuryo.Name` | ぎりぎり | 頭上の名札 160px・18px、英語は約150px |
| [names.md](names.md) | `Ougi.PoisonShuriken.Name` | はみ出し注意 | 札の詳細 約94px・14px の2行、英語は2行に折れて武器と合わせて3行 |

## 追従の決まり

元の文言を変える commit で、この表の行も直す。
直すのは日本語・出典・状態の列で、英訳案が合わなくなったら状態を未翻訳に戻す。
文言を足したら、同じ形の ID（仮）で行を足す。
用語の訳が決まったら、glossary.md の状態を訳案にし、その用語を使う行の英訳案と状態を直す。
出典の行は `210076b` の時点のもので、ずれたら文言で探し直す。
日本語を含む文字列は、次のコマンドで一覧にできる。

```sh
rg -n '["`][^"`]*[\p{Han}\p{Hiragana}\p{Katakana}]' src --glob '!*.spec.luau'
```

台詞は #14 で確定してから、別の表に起こす。
LocalizationTable と表示の切り替えは、この下書きとは別の作業にする。

## 決めること

| 決めること | 中身 |
|---|---|
| 未確定用語の訳 | glossary.md で候補を2つ並べた用語の訳 |
| クランの英名 | NINJAMCP に英名の無い伊賀・甲賀・風魔・雑賀の綴り |
| タイトル | #148 で決める題と、英語の画面で英語の題を見出しにするか |
| はみ出しの直し方 | 英語の語を短くするか、部品の幅と文字の大きさを変えるか |

## 関連

| 関連 | 中身 |
|---|---|
| #162 | 英語対応 |
| #148 | タイトル |
| #14 | 台本と台詞の確定 |
| #163 | 一般公開（開発確認用の欄を外す） |
| [ADR 0005](../adr/0005-romaji-identifiers-for-domain-terms.md) | ドメイン用語の識別子はローマ字 |
| [CONTEXT.md](../../CONTEXT.md) | 用語の定義 |
