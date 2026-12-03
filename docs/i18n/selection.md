# 出撃前の画面の文言

出撃前の画面（`SelectionController.luau` と `src/client/Selection/`）の見出し・閉じた後の入口のボタン・欄・出撃の帯と、拒否の理由の文。
秘計の欄・特技の欄・特技ツリーの窓は [hikei-tokugi.md](hikei-tokugi.md) にある。
キャラクター・クラン・ステージの名前は [names.md](names.md) にある。
出典の行は `210076b` の時点のもの。
列と状態の意味は [README](README.md) にある。
#242 から、出撃前の画面は全画面の配置（下の「全画面の配置（v2）」）の 1 つだけで、本番と Studio で同じものを出す。前の右寄せのパネル（`SelectionController.luau` と `NinzuSection.luau`・`StageSection.luau`・`CharacterSection.luau`・`HikeiSection.luau`・`ShutsugekiBar.luau`）はコードから消した。これらのファイルを出典にした行と訳は残してあり、出典の行は消す前の時点のままで、今の画面に出るかは照合していない。
`bda9337c`（#150・#151 の PM判断 2026-11-16）から、成長要素（特技ツリー・巻物・熟練度・秘計の習得条件）を通常の遊び方から外したので、`Selection.Shutsugeki.TokugiNashi`・`Reject.HikeiNotLoaded`・`Reject.HikeiNotLearned`・`Reject.TokugiNotLoaded` と特技の欄の行 は画面に出ない（行と訳は残す。コードに文が残っているものもある）。

## 見出しと操作の案内

操作の案内は見出しの右に、今の入力の種類のボタンの絵か表記と並べて出す（`MenuHint.luau`）。
戻ると出撃へはゲームパッドだけに出し、タッチでは案内を出さない。
`d255318`（#185 の PM判断 2026-11-13）から、見出しの右上に ×（閉じる。`Panel.Tojiru`。24px の太字、幅 36px、小さい画面は 48px）を出し、操作の案内は × の左へ寄せる（大きい画面で 32px、小さい画面で 44px 左へ）。
「×」は記号だけなので訳さず、行にしていない（README の「範囲」の「記号だけの印」）。ゲームパッドでは × を選ばせず、B（戻る）が、戻る先の欄が無いとき（いちばん上の欄か、何も選んでいないとき）に × と同じ閉じるになる。
募集の組にいる間の閉じるは、組から本人だけ退出する（サーバーが空の PartyState を返して画面が閉じる）。`d8a17a5`（#185 の PM判断 2026-11-14）から、主のパーティー（募集が無効のサーバーと戦闘のサーバー）でも閉じられ、閉じている間は下の「閉じた後の入口のボタン」を出す。
`Selection.Header` の備考のゲームパッドの幅（右の案内を除いて約155px）は × の前の値で、× の分を引くと大きい画面で約123px になる（英語は約259px で前から推定超過。印は変わらない。日本語は約140px で、日本語の案内 約200px を除いた約204px に入る。推定）。
出典の行は、`43a2639` では見出しが 183 行、案内が 186〜188 行である（README の「出典の行のずれ」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Header` | 出撃前の画面の見出し | 出撃の準備 | Prepare to Deploy | なし | `src/client/Controllers/SelectionController.luau:132` | 訳案 | 用語 出撃、推定超過（見出し 28px の太字、ゲームパッドでは右の案内を除いて約155px、英語は約259px） |
| `Selection.Hint.Kettei` | 見出しの右の操作の案内 | 決定 | Confirm | なし | `src/client/Controllers/SelectionController.luau:135` | 訳案 | キーボードではキーの表記（`Input.Label.Kettei.Keyboard`）と並べる |
| `Selection.Hint.Modoru` | 見出しの右の操作の案内 | 戻る | Back | なし | `src/client/Controllers/SelectionController.luau:136` | 訳案 |  |
| `Selection.Hint.ShutsugekiHe` | 見出しの右の操作の案内 | 出撃へ | Go to Deploy | なし | `src/client/Controllers/SelectionController.luau:137` | 訳案 | 用語 出撃、推定超過（案内の枠 260px・14px に3つ並べる、ゲームパッドの英語は約281px、日本語は約200px） |

## 閉じた後の入口のボタン

#185 の `d8a17a5`（PM判断 2026-11-14）から、主のパーティー（募集の組にいない人。募集が無効のサーバーと戦闘のサーバー）が出撃前の画面を ×（か、戻る先の欄が無いときの B）で閉じている間だけ、開き直す入口のボタンを出す（出し分けは `SentakuHiraki.luau`。ScreenGui は `SelectionIriguchi`）。
画面を閉じても、所属・リーダー・人数・選択は変わらない（サーバーへ何も送らない）。戦闘から戻ったときと募集の組に入ったときは、入口でなく画面を出し直す。
募集の組にいる間の閉じるは組からの退出で、入口は出さない（募集が有効なサーバーでは、組を抜けた人に出撃前の画面を出さない）。
置き場所は画面の右上で、`55c8296` から出撃前の画面の見出しの下の高さ（× と同じ場所に置かない）、`f34a888` から、PC の撃破数を右上に出している窓ではその下である。小さい画面は、出撃前の画面の右端・見出しの下。
ゲームパッドは Y で開く（ボタンは選ばせない）。閉じた直後の 0.4 秒（`Ui.MENU_SWITCH_GUARD`）は、入口の操作を受けない。
出典は `43a2639` の時点の行である（`55c8296` と同じ行）。英訳案は仮訳で、コードを読んで書いた。画面では確かめていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Iriguchi.Hiraku` | 出撃前の画面を閉じている間の、画面の右上の入口のボタン（主のパーティーだけ） | 出撃の準備 | Prepare to Deploy | なし | `src/client/Controllers/SelectionController.luau:207,210` | 訳案 | 仮訳、`d8a17a5` で足した（#185 の PM判断 2026-11-14）、用語 出撃、見出しの `Selection.Header` と同じ日本語なので同じ訳にした、ボタン 200×44px・18px の太字、ゲームパッドでは文言の右にボタンの絵（Y。22px、右端から 8px）を重ね、絵が取れなければ全角空白に続けて Y を出す（`MenuHint.decorate`。英語は半角の空白2つ）、推定超過（ゲームパッドだけ。英語は約166px で、絵を除いて中央にそろえた文に使える約140px を超え、絵に約13px 掛かる見込み。絵が取れないときの Prepare to Deploy  Y は約192px でボタンの約96%。キーボードとタッチはボタンの約83% で収まる）、日本語は約90px（Y を続けても約122px） |

## 公開ロビーへ戻るボタン

`9fffcea`（#187 の PM判断 2026-11-12）から、戦闘のサーバーのロビーに残った人（帰還の失敗、着いた後のあきらめ、もう一度挑むで戻った人）の出撃前の画面にだけ、欄のいちばん上に出す（`IdoHyoji.modoruDasu`。公開ロビーでは出さない。画面は `KikanSection.luau`）。
押せるのはリーダーだけで、リーダー以外には暗いボタンを出し、押すと下の文に `Reject.NotLeader` を出す。リーダーが押すと、再戦なしで公開ロビーへの帰還をやり直す（覆いと失敗の文は title-lobby.md の `Ido.*`）。
`12783b1` から、ボタンのすぐ下に 1 行（14px、折り返す）を出す。リーダー以外には押せない理由、待機中でない人が2人以上の組のリーダーには一緒に移る人で、1人のリーダーには出さない（`IdoHyoji.modoruSetsumei`）。
文は共有のモジュール `IdoHyoji.luau` にある。経路の旗（`Config.luau` の Ido 節の `Yukou`）が有効なサーバーだけで、Studio のテストは `YukouStudio` で無効のまま。
出典は `12783b1` の時点の行である（`Selection.Kikan.Modoru` は `9fffcea` でも `IdoHyoji.luau:109`、出すのは `KikanSection.luau:31`）。英訳案は仮訳で、コードを読んで書いた。画面では確かめていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Kikan.Modoru` | 欄のいちばん上のボタン（戦闘のサーバーのロビーだけ） | 公開ロビーへ戻る | Return to Public Lobby | なし | `src/shared/IdoHyoji.luau:109`（出すのは `src/client/Selection/KikanSection.luau:38`） | 訳案 | 仮訳、`9fffcea` で足された、`12783b1` までの照合で行にした、公開ロビーは `Ido.Riyu.Kikan` と同じ public lobby、戻るは帰還と同じ return、18px の太字で英語は約215px・日本語は約144px（欄の幅は大きい画面で約436px。推定） |
| `Selection.Kikan.LeaderDake` | ボタンのすぐ下の 1 行（リーダー以外） | リーダーだけが戻せます | Only the leader can return | なし | `src/shared/IdoHyoji.luau:111`（出すのは `src/client/Selection/KikanSection.luau:116`） | 訳案 | 仮訳、`12783b1` で足した、用語 リーダー、`Reject.NotLeader` の Only the leader can do this と形をそろえた、14px で折り返す、英語は約174px（推定） |
| `Selection.Kikan.Zenin` | ボタンのすぐ下の 1 行（2人以上で移るリーダー） | 出撃メンバー全員で戻ります | All deployed members return together | なし | `src/shared/IdoHyoji.luau:112`（出すのは `src/client/Selection/KikanSection.luau:116`） | 訳案 | 仮訳、`12783b1` で足した、用語 出撃（出撃メンバーは待機中でない人で deployed members にした）、14px で折り返す、英語は約245px（推定） |
| `Selection.Kikan.Jibun` | ボタンのすぐ下の 1 行（出撃を中止した後、人数によらず） | 自分だけが戻ります | Only you will return | なし | `src/shared/IdoHyoji.luau:117`（出すのは `src/client/Selection/KikanSection.luau:169`） | 訳案 | 仮訳、#190 の PM判断 2026-11-14（中止後は各自の帰還）で足した、着いた戦闘のサーバーが出撃を中止した後は「公開ロビーへ戻る」が本人だけを移すので、人数によらず出す（`IdoHyoji.modoruJibunSetsumei`。PM判断 2026-11-14 14:54 で 2 人以上の条件を外した）、中止の間、この欄は見出しと欄の間のスクロールしない帯（`Selection.Panel.Josetsu`）へ移り、ボタンの上には中止の理由と今いる場所（title-lobby.md の `Ido.Riyu.Chushi` と `Ido.Basho.ImaLobby` を `Ido.Shippai` の形でつないだ文）を常設し、ボタンの下には最後の帰還が移れなかった理由（読み込みと接続は title-lobby.md の `Ido.KobetsuRiyu.*`、保存とほかは `Ido.Riyu.*`）を常設する、幅は見積もっていない |

## 人数の欄

`161f074`（#191）から、募集の組にいるとき（PartyState に `jogen` があるとき）だけ、ストーリーとステージの欄の前に出す。
募集の旗（`Config.luau` の Boshu 節の `Yukou`）は、`ecc428a`（#185 #188）から本番のサーバーでは既定で有効なので、本番のロビーで組に入った人の画面に出る（その前は既定が無効で、窓口 `SetBoshu` で有効にした間だけだった）。Studio のテストは `YukouStudio` で無効のままなので、Studio の既定の画面には出ない。
組のリーダーが、組の人数の上限を選ぶ。ボタンは「1」〜「4」（`tostring(ninzu)`。パーティーの最大人数まで）で、数だけなので訳さない（README の「範囲」の「数と時間」）。
断る文は、下の「拒否の理由」の `Reject.NotLeader` と `Reject.NinzuChoka` である。
`12783b1`（#191 の PM判断 2026-11-12）から、設定人数がそろうまで出撃できない検査（旗 `Config.luau` の Boshu 節の `SoroiYukou`（既定は無効。窓口 `SetNinzuSoroi`）。PartyState の `soroi`）が有効な間だけ、選ぶボタンの下に、枠の行（`Waku1`〜。在籍の人の名前・空き・閉じた枠）と数の行（設定・現在・準備）を足す（`NinzuHyoji.luau`）。検査が無効な間は今までの欄のままである。
`9fffcea` で見出しに添えた「今の人数/設定人数」（「人数　1/2」）は、`12783b1` でやめた。見出しは検査が有効でも「人数」だけである（README の「消した文言」）。
`Selection.Ninzu.Title` の出典は `161f074` の時点の行である（`9fffcea` から、文は同じファイルの定数 `MIDASHI` にある。`12783b1` では 27 行目）。ほかの4行の出典は `12783b1` の時点の行である。
`d255318`（#191。本人 2026-11-13「デフォルト配置は1人」）から、募集エリアに入って作る組の人数の上限の初期値は 1 である（`Config.luau` の Boshu 節の `KiteiJogen`。前は 4）。2 人目からは、リーダーがこの欄で増やす。文は同じ。
`NinzuHyoji.luau` の出典の行は、`4d28b87` で1行後ろへずれた（README の「出典の行のずれ」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Ninzu.Title` | 欄の見出し | 人数 | Party Size | なし | `src/client/Selection/NinzuSection.luau:28` | 訳案 | `161f074` で足した（#191）、募集（`Config.luau` の Boshu 節の `Yukou`。`ecc428a` から本番のサーバーは既定で有効、Studio のテストは `YukouStudio` で無効のまま）の組にいるときだけ出る欄、選ぶのは組の人数の上限、人数は glossary.md の用語の表に無い語 |
| `Selection.Ninzu.Settei` | 数の行（設定人数） | 設定 | Size | 後ろに半角の空白と数を付けて出す（`NinzuHyoji.kazuText` の `{namae} {kazu}`。英語もラベルを前に置く。glossary.md の「数と並べるラベル」） | `src/shared/NinzuHyoji.luau:16`（出すのは `src/client/Selection/NinzuSection.luau:202`） | 訳案 | 仮訳、`12783b1` で足した（#191 の PM判断 2026-11-12）、検査が有効な間だけ、設定は glossary.md の用語の表に無い語で、見出しの Party Size に合わせた（Size 2）、14px |
| `Selection.Ninzu.Genzai` | 数の行（現在の人数。在籍） | 現在 | Current | 後ろに半角の空白と数を付けて出す（`NinzuHyoji.kazuText` の `{namae} {kazu}`。英語もラベルを前に置く。glossary.md の「数と並べるラベル」） | `src/shared/NinzuHyoji.luau:17`（出すのは `src/client/Selection/NinzuSection.luau:203`） | 訳案 | 仮訳、`12783b1` で足した、検査が有効な間だけ、設定人数より少ない間は赤、現在は glossary.md の用語の表に無い語 |
| `Selection.Ninzu.Junbi` | 数の行（準備できた人数。キャラクターを選んだ人と待機中の人） | 準備 | Ready | 後ろに半角の空白と数を付けて出す（`NinzuHyoji.kazuText` の `{namae} {kazu}`。英語もラベルを前に置く。glossary.md の「数と並べるラベル」） | `src/shared/NinzuHyoji.luau:18`（出すのは `src/client/Selection/NinzuSection.luau:205`） | 訳案 | 仮訳、`12783b1` で足した、検査が有効な間だけ、現在の人数より少ない間は赤、`Selection.Shutsugeki.AllReady` の ready と同じ語 |
| `Selection.Ninzu.Aki` | 枠の行（人が入れる空いた枠） | 空き | Open | なし | `src/shared/NinzuHyoji.luau:20`（出すのは `src/client/Selection/NinzuSection.luau:42`） | 訳案 | 仮訳、`12783b1` で足した、検査が有効な間だけ、空きは glossary.md の用語の表に無い語、枠は選ぶボタンと同じ幅（欄の4分の1から 6px 引いた幅。約102px）・14px で、英語は約35px（推定）。在籍の人の枠にはプレイヤーの名前を出し（入らなければ末尾を切る）、閉じた枠は文字なし |

## ストーリーとステージの欄

#185 の `213025a`（本人 2026-11-13「テスト用のステージとかはいったん本番用は非表示に」）から、開発確認用の欄（見出しの `Selection.Stage.ShikenTitle` と試験用ステージの行）は Studio のテストだけに出し、本番のサーバーでは出さない（`Stages.SHIKEN_HONBAN` が false の間。起動のときに `Stages.kimeruShikenEntry` が、Studio かで `Stages.SHIKEN_ENTRY` を決め直す）。
本番で試験用ステージを選ぼうとすると `Reject.UnknownStage` で断る（画面に行が無いので、ふつうは出ない）。定義と窓口の `Shutsugeki <名前> <ステージ ID>` は残る。
文は同じで、行は残した（README の「出る場面が変わった文言」と「決めること」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Stage.Title` | 欄の見出し | ストーリーとステージ | Story & Stage | なし | `src/client/Selection/StageSection.luau:164` | 訳案 |  |
| `Selection.Stage.HintLeader` | 欄の案内（リーダー） | あなたがリーダー。ストーリーとステージを選ぶ | You're the leader. Choose a story and stage | なし | `src/client/Selection/StageSection.luau:299` | 訳案 |  |
| `Selection.Stage.HintMember` | 欄の案内（リーダー以外） | リーダーの {leader} がストーリーとステージを選ぶ | Leader {leader} chooses the story and stage | `{leader}` リーダーの名前（`Player.Name`、分からなければ `Selection.Stage.LeaderFallback`） | `src/client/Selection/StageSection.luau:300` | 訳案 | ぎりぎり（推定。432px・14px で折り返さない、20字の名前で英語は約419px、日本語でも約431px） |
| `Selection.Stage.HintUnsaved` | 欄の案内（進行を保存できていないとき。リーダーにも、リーダー以外にも） | クリアの記録を保存できていない | Your stage clears aren't saved yet | なし | `src/shared/Progress.luau:45`（出すのは `src/client/Selection/StageSection.luau:304`） | 訳案 | `5e6a686` で足した（#150）、保存が全部失敗している間だけ `Selection.Stage.HintLeader`・`Selection.Stage.HintMember` の代わりに出し、書けたら戻る、欄 432px・14px で英語は約232px（推定） |
| `Selection.Stage.LeaderFallback` | 欄の案内の `{leader}` | リーダー | Leader | なし | `src/client/Selection/StageSection.luau:291` | 訳案 | リーダーの名前が分からないときに入る（日本語でも「リーダーの リーダー」になる） |
| `Selection.Stage.StoryName` | 出しているストーリーの名前 | {clan}のストーリー | {clan} Story | `{clan}` クランの名前（names.md の `Clan.*.Name`） | `src/client/Selection/StageSection.luau:312` | 訳案 |  |
| `Selection.Stage.Closed.StoryNotReady` | ストーリーのボタンの添え書き | 準備中 | Coming soon | なし | `src/client/Selection/StageSection.luau:39` | 訳案 | ステージがまだ無いストーリー |
| `Selection.Stage.Closed.StoryLocked` | ストーリーのボタンの添え書き | 未開放 | Locked | なし | `src/client/Selection/StageSection.luau:40` | 訳案 |  |
| `Selection.Stage.Closed.StageLocked` | ステージの行の添え書き | 未開放 | Locked | なし | `src/client/Selection/StageSection.luau:41` | 訳案 |  |
| `Selection.Stage.Closed.StageNotReady` | ステージの行の添え書き | 準備中 | Coming soon | なし | `src/client/Selection/StageSection.luau:42` | 訳案 | 拠点と部隊の配置がまだ無いステージ |
| `Selection.Stage.ShikenTitle` | 開発確認用の欄の見出し | 開発確認用（完成したステージではありません） | For Dev Testing (not a finished stage) | なし | `src/client/Selection/StageSection.luau:46` | 訳案 | 一般公開（#163）の前に外す、`213025a`（#185）から本番のサーバーでは欄ごと出さない（Studio のテストだけ） |
| `Selection.Stage.RowName` | ステージの行の名前 | 第{order}ステージ　{stage} | Stage {order}: {stage} | `{order}` ストーリーの中の順番、`{stage}` ステージの名前（`Stage.*.Name`） | `src/client/Selection/StageSection.luau:110` | 訳案 | 試験用ステージは名前だけを出す |
| `Selection.Stage.Selected` | ボタンの添え書き | 選択中 | Selected | なし | `src/client/Selection/StageSection.luau:156` | 訳案 |  |

## キャラクターの欄

札は4枚を横に並べ、1枚の幅は約102px（中の文は約94px）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Character.Title` | 欄の見出し | キャラクター | Character | なし | `src/client/Selection/CharacterSection.luau:120` | 訳案 |  |
| `Selection.Character.HintStage` | 欄の案内 | {clan}のキャラクターから選ぶ | Choose from {clan} characters | `{clan}` クランの名前 | `src/client/Selection/CharacterSection.luau:188` | 訳案 |  |
| `Selection.Character.HintNoStage` | 欄の案内（ステージを選ぶ前） | 先にリーダーがステージを選ぶ | The leader chooses a stage first | なし | `src/client/Selection/CharacterSection.luau:189` | 訳案 |  |
| `Selection.Character.Selected` | 札の添え書き | 選択中 | Selected | なし | `src/client/Selection/CharacterSection.luau:205` | 訳案 |  |
| `Selection.Character.PickedBy` | 札の添え書き（ほかの人が選んだ） | {owner} が選択 | Picked by {owner} | `{owner}` 選んだメンバーの名前（`Player.Name`） | `src/client/Selection/CharacterSection.luau:208` | 訳案 | 推定超過（札の添え書き約94px・14px、20字の名前で英語は約227px、日本語でも約202px） |
| `Selection.Character.Reason.Shuryo` | 札の添え書き（選べない理由） | 首領 | Commander | なし | `src/client/Selection/CharacterSection.luau:35` | 訳案 | 用語 首領 |
| `Selection.Character.Reason.NpcInStage` | 札の添え書き（選べない理由） | NPC で登場 | NPC here | なし | `src/client/Selection/CharacterSection.luau:36` | 訳案 | そのステージに NPC として出るキャラクター |
| `Selection.Character.Reason.OtherClan` | 札の添え書き（選べない理由） | 別のクラン | Other clan | なし | `src/client/Selection/CharacterSection.luau:37` | 訳案 |  |
| `Selection.Character.Reason.NotPlayable` | 札の添え書き（選べない理由） | 選べない | Unavailable | なし | `src/client/Selection/CharacterSection.luau:38` | 訳案 |  |
| `Selection.Character.Reason.UnknownCharacter` | 札の添え書き（選べない理由） | 選べない | Unavailable | なし | `src/client/Selection/CharacterSection.luau:39` | 訳案 |  |

## 出撃の帯

メンバーの行は、名前・リーダーの印・全角空白・キャラクターか待機中を続けた文（`ShutsugekiBar.luau:107`）。
出典の行は `210076b` の時点のもので、`2a0f0a5` でずれた行は README の「差分の追跡」にある。

#109 #182 の `2a0f0a5` から、このまま出撃したらソロの初回死亡敗北が効くとき（出撃するメンバーが1人で、次の出撃の切り替えが入っている）だけ、メンバーの行の下に `Selection.Shutsugeki.SoloShibo` を出す。
2人以上で出撃するときと、窓口の `SetSoloShibo false` で次の出撃に効かないときは出さない。
戦闘中の画面上部に出していた「倒れたら敗北」（hud.md から消した `BattleStatus.SoloShibo`）に替わる知らせである。
`12783b1`（#191）から、旗 `Config.luau` の Boshu 節の `SoroiYukou`（既定は無効。窓口 `SetNinzuSoroi`）が有効な募集の組で、在籍の人数が設定人数に足りない間は、`Selection.Shutsugeki.SoloShibo` を出さず、同じ場所に `Selection.Shutsugeki.SoroiMachi` を出す（`NinzuHyoji.annaiOf`。両方は出さない）。その間、リーダーの出撃ボタンは暗く、下の文は `Reject.NinzuFusoku` になる。
`Selection.Shutsugeki.SoroiMachi` の出典は `12783b1` の時点の行である。
文は共有のモジュール `Shohai.luau` にあり、`ShutsugekiBar.luau` が出す。
出典は `b566d68` の時点の行である（`2a0f0a5` と同じ行）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Selection.Shutsugeki.Button` | 出撃ボタン | 出撃 | Deploy | なし | `src/client/Selection/ShutsugekiBar.luau:58` | 訳案 | 用語 出撃 |
| `Selection.Shutsugeki.NotChosen` | メンバーの行（キャラクター） | 未選択 | Not chosen | なし | `src/client/Selection/ShutsugekiBar.luau:39` | 訳案 |  |
| `Selection.Shutsugeki.LeaderMark` | メンバーの行（リーダーの印） | （リーダー） | (Leader) | 名前のすぐ後ろに続ける（英語は名前との間に半角の空白） | `src/client/Selection/ShutsugekiBar.luau:98,107` | 訳案 | 推定超過（メンバーの行 約292px・14px で折り返さない、20字の名前で英語は約303px、日本語でも約296px） |
| `Selection.Shutsugeki.Waiting` | メンバーの行（待機中の人） | 待機中 | Waiting | なし | `src/client/Selection/ShutsugekiBar.luau:99` | 訳案 |  |
| `Selection.Shutsugeki.SoloShibo` | メンバーの行の下（1人で出撃するとき） | 1人の出撃は、倒れたら敗北 | Solo deployment: defeat if downed | なし | `src/shared/Shohai.luau:84`（出すのは `src/client/Selection/ShutsugekiBar.luau:135`） | 訳案 | 用語 出撃（文の中の名詞なので deployment）、`2a0f0a5` で足した、倒れたら敗北は消した戦況の `BattleStatus.SoloShibo` の Defeat if downed と同じ訳、1人の出撃は `CONTEXT.md` のソロ（1人で出撃した戦い）なので Solo にした（ソロは画面に語として出ないので glossary.md に無い）、区切りの「、」は「:」にした、金色の 14px の太字で折り返し、高さが伸びる（`AutomaticSize`）ので印を付けていない、英語は約245px で、メンバーの欄 約292px には1行で入り、出撃前の画面の幅が 360px の狭い画面の欄 約192px では2行になる見込み（推定。短い案の Solo: defeat if downed は約160px で1行に入る）、日本語は約177px で、狭い画面でも1行 |
| `Selection.Shutsugeki.SoroiMachi` | メンバーの行の下（設定人数に足りない間。ソロの説明と同じ場所） | あと{n}人を待っています | Waiting for {n} more | `{n}` 設定人数まであと何人か（`NinzuHyoji.fusokuOf`。1〜3） | `src/shared/NinzuHyoji.luau:90`（出すのは `src/client/Selection/ShutsugekiBar.luau:172` の `Members.SoroiMachi`） | 訳案 | 仮訳、`12783b1` で足した（#191 の PM判断 2026-11-12）、旗 `Config.luau` の Boshu 節の `SoroiYukou`（既定は無効。窓口 `SetNinzuSoroi`）が有効な募集の組だけ、数で形の変わる player(s) を避けた訳、14px の太字で折り返す、英語は約132px・日本語は約148px（推定） |
| `Selection.Shutsugeki.TokugiNashi` | メンバーの行の右端（幅 60 の別の札。特技の記録を読めていない本人の画面だけ） | 特技なし | No skills | なし | `src/shared/Tokugi.luau:399`（出すのは `src/client/Selection/ShutsugekiBar.luau:170`） | 訳案 | 用語 特技 |
| `Selection.Shutsugeki.HikeiNashi` | メンバーの行の末尾（今のまま出撃すると秘計が 0 枚の人） | 秘計なし | No stratagem | なし | `src/client/Selection/ShutsugekiBar.luau:163` | 訳案 | 用語 秘計、`97a6c55` で足した（#97 の PM判断 2026-11-04 17:43） |
| `Selection.Shutsugeki.WaitLeader` | 出撃ボタンの下の文（リーダー以外） | リーダーの出撃を待つ | Waiting for the leader to deploy | なし | `src/client/Selection/ShutsugekiBar.luau:123` | 訳案 | 用語 出撃 |
| `Selection.Shutsugeki.AllReady` | 出撃ボタンの下の文（出撃できる） | 全員の準備ができた | Everyone is ready | なし | `src/client/Selection/ShutsugekiBar.luau:127` | 訳案 |  |

## 窓の閉じるボタン

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `LobbyWindow.Close` | 特技ツリーの窓の閉じるボタン | 閉じる | Close | なし | `src/client/Selection/LobbyWindow.luau:105,107` | 訳案 | ボタンの絵が取れないゲームパッドでは全角空白に続けて B を出す（`MenuHint.decorate`） |

## 拒否の理由

サーバーが選択・出撃・特技の習得を断ったときの文（`RejectMessage.luau`）。
画面の列には、次の3つの場所のどこに出るかを書いた。

| 場所 | 大きさ |
|---|---|
| 下の文 | 出撃前の画面の下。436px・18px の2行 |
| 出撃の帯 | 出撃ボタンの下。192px・14px の2行（出撃できない理由だけ） |
| 窓 | 特技ツリーの窓の下。約728px・18px の1行（開いているときだけ） |

`4b7494a`（#131）から、サーバーの拒否が出撃前の画面を出さない間（ロビーのフェーズでないか、待機中の人か、タイトル画面を出している間。最新の PartyState で決める）に届いたら、下の文に出さず、拒否の音（Cancel）も鳴らさない。
リーダーが出撃ボタンを続けて押したときの2回目の `Reject.NotLobby` が、出撃の直後（開始のイベントシーンの間）に拒否の音を鳴らし、閉じた画面の下の文に4秒残っていたためである（README の「出る場面が変わった文言」）。
ロビーの間の拒否の文と音、窓と出撃の帯の文は変わらない。
`c6705c2`（#187）から、出撃の切符でサーバーを移ってきた人が出撃を待つ間（黒い覆いを出す間）も、出撃前の画面を出さない間に入る（サーバーを移る経路の旗は `Config.luau` の Ido 節の `Yukou` で、`ecc428a` から本番のサーバーは既定で有効、Studio のテストは `YukouStudio` で無効のまま。`0a7fd5e` から、待つ間の覆いには見出しと状態の文を出す。title-lobby.md の `Ido.*`）。
`161f074`（#191）から、人数の欄のボタンを押したときも下の文に出る。クライアントが送る前に出し（リーダーでなければ `Reject.NotLeader`、今の人数より少なければ `Reject.NinzuChoka`）、サーバーが断ったときも同じ下の文に出る。
`9fffcea`（#187）から、戦闘のサーバーのロビーで「公開ロビーへ戻る」（上の `Selection.Kikan.Modoru`）をリーダー以外が押したときも、下の文に `Reject.NotLeader` が出る。
`9fffcea`（#185）から、旗 `Config.luau` の Boshu 節の `SoroiYukou`（既定は無効。窓口 `SetNinzuSoroi`）が有効な間は、在籍の人数が設定人数にそろっていない募集の組の出撃を `Reject.NinzuFusoku` で断る。
`12783b1`（#187）から、サーバーを移れなかった理由と今いる場所の文（title-lobby.md の `Ido.Shippai`）も、出撃前の画面を出している間は、大きい画面ではこの下の文に出る（小さい画面は欄のいちばん上の行。`SelectionController.luau` の `showShippai`）。
`213025a`（#185）から、配置が準備中の拒否の理由は1つの文だけである（`Reject.StageNotReady.Plain`。開発確認用の欄の場所を添えた `Reject.StageNotReady.WithShiken` は、本番で欄を出さず、欄の場所も画面の配置で変わるので消えた。README の「消した文言」）。
`RejectMessage.luau` の出典の行は、`213025a` で `NotLobby`〜`StageLocked` が1行、`StageNotSelected` から後ろが3行、前へずれた（README の「出典の行のずれ」。表の出典は書いた時点の行のままで、直した `Reject.StageNotReady.Plain` だけ `213025a` の行にした）。
`d8a17a5`（#185）から、本人が出撃前の画面を閉じている間（入口のボタンを出している間）に届いたサーバーの拒否も、下の文に出さず、拒否の音も鳴らさない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Reject.NotLobby` | 下の文 | ロビーにいる間だけ選べます | You can only choose this in the lobby | なし | `src/shared/RejectMessage.luau:11` | 訳案 |  |
| `Reject.NotLeader` | 下の文 | リーダーだけができます | Only the leader can do this | なし | `src/shared/RejectMessage.luau:12` | 訳案 |  |
| `Reject.Waiting` | 下の文 | 待機中は選べません。ステージが終わるまで待ってください | You can't choose while waiting. Please wait until the stage ends | なし | `src/shared/RejectMessage.luau:13` | 訳案 |  |
| `Reject.UnknownStory` | 下の文 | そのストーリーはありません | That story doesn't exist | なし | `src/shared/RejectMessage.luau:14` | 訳案 |  |
| `Reject.StoryNotReady` | 下の文 | このストーリーはまだ準備中です | This story is coming soon | なし | `src/shared/RejectMessage.luau:15` | 訳案 |  |
| `Reject.StoryLocked` | 下の文 | リーダーがまだ開放していないストーリーです | The leader hasn't unlocked this story yet | なし | `src/shared/RejectMessage.luau:16` | 訳案 |  |
| `Reject.UnknownStage` | 下の文・出撃の帯 | そのステージはありません | That stage doesn't exist | なし | `src/shared/RejectMessage.luau:17` | 訳案 |  |
| `Reject.StageLocked` | 下の文・出撃の帯 | リーダーがまだ開放していないステージです | The leader hasn't unlocked this stage yet | なし | `src/shared/RejectMessage.luau:18` | 訳案 |  |
| `Reject.StageNotReady.Plain` | 下の文・出撃の帯 | このステージは拠点と部隊の配置が準備中です | Bases and units for this stage aren't ready yet | なし | `src/shared/RejectMessage.luau:19`（`213025a` の時点） | 訳案 | `213025a`（#185）から、開発確認用の欄を出すかによらずこの文だけ（前は `Stages.SHIKEN_ENTRY` が false のときの文で、今の画面には出ていなかった。欄の場所を添えた `Reject.StageNotReady.WithShiken` は消した）、ID（仮）は前のまま、下の文（436px・18px の2行）で英語は約401px・日本語は約378px の1行、出撃の帯（192px・14px の2行）で英語は約312px・日本語は約294px の2行に入る見込み（推定。README の「はみ出しの推定と対処案」の `43a2639` の段落） |
| `Reject.StageNotSelected` | 下の文・出撃の帯 | 先にリーダーがステージを選びます | The leader needs to choose a stage first | なし | `src/shared/RejectMessage.luau:23` | 訳案 |  |
| `Reject.UnknownCharacter` | 下の文 | そのキャラクターはいません | That character doesn't exist | なし | `src/shared/RejectMessage.luau:24` | 訳案 |  |
| `Reject.NotPlayable` | 下の文 | このキャラクターは選べません | You can't choose this character | なし | `src/shared/RejectMessage.luau:25` | 訳案 |  |
| `Reject.OtherClan` | 下の文 | このストーリーのクランのキャラクターではありません | This character isn't from this story's clan | なし | `src/shared/RejectMessage.luau:26` | 訳案 |  |
| `Reject.NpcInStage` | 下の文 | このステージに NPC として登場するので選べません | This character appears as an NPC in this stage, so you can't choose them | なし | `src/shared/RejectMessage.luau:27` | 訳案 |  |
| `Reject.Shuryo` | 下の文 | 首領は選べません | You can't choose the commander | なし | `src/shared/RejectMessage.luau:28` | 訳案 | 用語 首領 |
| `Reject.CharacterTaken` | 下の文 | ほかのメンバーが選んでいます | Another member has already chosen this | なし | `src/shared/RejectMessage.luau:29` | 訳案 |  |
| `Reject.UnknownHikei` | 下の文 | その秘計はありません | That stratagem doesn't exist | なし | `src/shared/RejectMessage.luau:30` | 訳案 | 用語 秘計 |
| `Reject.HikeiDuplicate` | 下の文 | 同じ秘計は2枚持ち込めません | You can't bring the same stratagem twice | なし | `src/shared/RejectMessage.luau:31` | 訳案 | 用語 秘計 |
| `Reject.HikeiTaken` | 下の文 | ほかのメンバーが選んでいます | Another member has already chosen this | なし | `src/shared/RejectMessage.luau:32` | 訳案 |  |
| `Reject.HikeiLimit` | 下の文 | 秘計は {max} 枚まで持ち込めます | You can bring up to {max} stratagems | `{max}` 持ち込みの上限（`Hikei.MOCHIKOMI_MAX`、3、モジュールを読むときに埋める） | `src/shared/RejectMessage.luau:33` | 訳案 | 用語 秘計 |
| `Reject.HikeiNotLoaded` | 下の文 | 秘計の記録を読み込んでいます。少し待ってください | Loading your stratagem records. Please wait a moment | なし | `src/shared/RejectMessage.luau:34` | 訳案 | 用語 秘計 |
| `Reject.HikeiNotLearned` | 下の文 | まだ覚えていない秘計です | You haven't learned this stratagem yet | なし | `src/shared/RejectMessage.luau:35` | 訳案 | 用語 秘計 |
| `Reject.MembersNotReady` | 下の文・出撃の帯 | キャラクターを選んでいないメンバーがいます | Some members haven't chosen a character | なし | `src/shared/RejectMessage.luau:36` | 訳案 |  |
| `Reject.KukakuMissing` | 下の文 | このステージの場所がまだプレースにありません | This stage's area isn't in the place yet | なし | `src/shared/RejectMessage.luau:37` | 訳案 | プレースは Roblox の place、開発中に出る文 |
| `Reject.TokugiYomenai` | 下の文・窓 | 特技の記録を読み込めませんでした | Couldn't load your skill records | なし | `src/shared/RejectMessage.luau:39` | 訳案 | 用語 特技 |
| `Reject.TokugiNotLoaded` | 下の文・窓 | 特技の記録を読み込んでいます。少し待ってください | Loading your skill records. Please wait a moment | なし | `src/shared/RejectMessage.luau:38` | 訳案 | 用語 特技 |
| `Reject.UnknownTokugi` | 下の文・窓 | その特技はありません | That skill doesn't exist | なし | `src/shared/RejectMessage.luau:39` | 訳案 | 用語 特技 |
| `Reject.TokugiLearned` | 下の文・窓 | その特技はもう覚えています | You've already learned this skill | なし | `src/shared/RejectMessage.luau:40` | 訳案 | 用語 特技 |
| `Reject.TokugiZentei` | 下の文・窓 | 先に前提の特技を覚えてください | Learn the prerequisite skills first | なし | `src/shared/RejectMessage.luau:41` | 訳案 | 用語 特技 |
| `Reject.MakimonoShort` | 下の文・窓 | 巻物が足りません | Not enough scrolls | なし | `src/shared/RejectMessage.luau:42` | 訳案 |  |
| `Reject.IdoShippai` | 下の文 | 戦場へ移動できませんでした。もう一度出撃してください | Couldn't move to the battlefield. Please deploy again | なし | `src/shared/RejectMessage.luau:44` | 訳案 | 用語 出撃、募集（`Config.luau` の Boshu 節の `Yukou`。`ecc428a` から本番のサーバーは既定で有効、Studio のテストは `YukouStudio` で無効のまま）の組のリーダーが出撃を押し、組を戦闘のサーバーへ送れなかったときだけ（`1abf18e`）、出撃の帯には出ない |
| `Reject.NinzuChoka` | 下の文 | 今の人数より少なくはできません | Party size can't be lower than the current number of members | なし | `src/shared/RejectMessage.luau:45` | 訳案 | `161f074` で足した（#191）、募集（`Config.luau` の Boshu 節の `Yukou`。`ecc428a` から本番のサーバーは既定で有効、Studio のテストは `YukouStudio` で無効のまま）の組のリーダーが、人数の欄で組の人数の上限を今の人数より少なくしようとしたときだけ、クライアントが送る前にも出す（`src/client/Selection/NinzuSection.luau:53`）、出撃の帯には出ない |
| `Reject.NinzuFusoku` | 下の文・出撃の帯 | 設定した人数がそろっていません | The party hasn't reached its set size | なし | `src/shared/RejectMessage.luau:46` | 訳案 | 仮訳、`9fffcea` で足された（#185 の PM判断 2026-11-12）、`12783b1` までの照合で行にした、旗 `Config.luau` の Boshu 節の `SoroiYukou`（既定は無効。窓口 `SetNinzuSoroi`）が有効な募集の組で、在籍の人数が設定人数（人数の欄で選ぶ組の上限）と同じになるまでリーダーの出撃を断るとき。出撃の帯はクライアントが先に出す（`src/client/Selection/ShutsugekiBar.luau:229`）、サーバーは `StageService.luau` の検査で断る、設定した人数は `Selection.Ninzu.Title` の Party Size に合わせて set size（glossary.md の用語の表に無い語）、出撃の帯（192px・14px の2行）で英語は約249px の2行、日本語は約210px の2行（README の「はみ出しの推定と対処案」の `12783b1` の段落） |
| `Reject.TochakuChushi` | 下の文 | 全員がそろわなかったため、ここでは出撃できません。公開ロビーへ戻ってください | Not everyone arrived, so you can't deploy here. Return to the public lobby | なし | `src/shared/RejectMessage.luau:44` | 訳案 | 仮訳、#190 の PM判断 2026-11-14 で足した、着いた戦闘のサーバーが期待メンバーがそろわずに出撃を中止した後（`ShutsugekiTochaku` が `Chushi`）に出撃を押したとき、用語 出撃、公開ロビーは `Selection.Kikan.*` と同じ public lobby、幅は見積もっていない |
| `Reject.KikanFuka` | 下の文 | 今は公開ロビーへ戻れません | You can't return to the public lobby right now | なし | `src/shared/RejectMessage.luau:46` | 訳案 | 仮訳、#190 の PM判断 2026-11-14（中止後は各自の帰還）で足した、着いた戦闘のサーバーが出撃を中止した後の本人だけの帰還（`Remotes.KobetsuKikan`）をサーバーが受け付けなかったとき（中止の状態でない、本人の前の試行が終わった直後など。画面のボタンは同じ条件で暗いので、ふつうは出ない見込み）、公開ロビーは `Selection.Kikan.*` と同じ public lobby、幅は見積もっていない |
| `Reject.TochakuMachi` | 下の文 | メンバーの到着を待っています | Waiting for your party to arrive | なし | `src/shared/RejectMessage.luau:45` | 訳案 | 仮訳、#190 で足した、着いた戦闘のサーバーが期待メンバーの到着を待っている間の出撃（その間は覆いが出ているので、画面からは押せない見込み） |

## 全画面の配置（v2）

#185 の `b9ea4207`・`456a4138`（本人 2026-11-13 の採用案）から、出撃前の画面に全画面の配置がある（`SelectionZenmenController.luau` と `src/client/Selection` の `Zenmen` で始まるモジュール）。
前は旗（`Config.luau` の SentakuZenmen 節の `YukouStudio`・`Yukou`）で、Studio のテストは全画面の配置、本番のサーバーは右寄せのパネルを出していた。#242 で旗と右寄せのパネルを消し、本番も Studio も全画面の配置を出す（下の表の備考の「Studio のテストだけ」は、その前の時点の注記）。
左から人数と組の枠・ストーリーとステージ・キャラクターと秘計の3列で、狭い画面はタブ3つになる。
下の表は、全画面の配置にだけある文である。出典は `8e4a5454` の時点の行である。
コードを読んで書いた。英語の表示は入れていない。幅は見積もっていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `SelectionV2.Tab.NinzuStage` | タブの名前（タブの配置の1つ目） | 人数・ステージ | Party & Stage | なし | `src/client/Selection/ZenmenMado.luau:39`（出すのは 82） | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、人数は `Selection.Ninzu.Title` の Party Size を縮めた |
| `SelectionV2.Tab.Character` | タブの名前（タブの配置の2つ目） | キャラクター | Character | なし | `src/client/Selection/ZenmenMado.luau:39`（出すのは 82） | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、英語は `Selection.Character.Title` と同じ |
| `SelectionV2.Tab.Hikei` | タブの名前（タブの配置の3つ目） | 秘計 {n}/{max} | Stratagems {n}/{max} | `{n}` 本人が選んだ秘計の数、`{max}` 持ち込みの上限（3） | `src/client/Selection/ZenmenMado.luau:39`（出すのは 316。選択が届く前は「秘計」だけ） | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、用語 秘計 |
| `SelectionV2.Obi.Cancel` | 下の帯の左のボタン（右上の × と同じ「閉じる」） | キャンセル | Cancel | なし | `src/client/Selection/ZenmenObi.luau:104,107` | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗） |
| `SelectionV2.Obi.NinzuChip` | 下の帯の札（組の人数） | {n}人 | Party {n} | `{n}` 人数の上限（募集の組にいないときは今のメンバーの数） | `src/client/Selection/ZenmenObi.luau:298` | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、英語はラベルを前に置く（glossary.md の「数と並べるラベル」） |
| `SelectionV2.Obi.HikeiChip` | 下の帯の札（本人の秘計の数） | 秘計 {n} | Stratagems {n} | `{n}` 本人が選んだ秘計の数 | `src/client/Selection/ZenmenObi.luau:303` | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、用語 秘計 |
| `SelectionV2.Ninzu.LeaderFuda` | 人数と組の枠のリーダーの札 | リーダー | Leader | なし | `src/client/Selection/ZenmenNinzu.luau:134` | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、用語 リーダー。右寄せのパネルの `Selection.Shutsugeki.LeaderMark`（かっこ付き）に当たる |
| `SelectionV2.Ninzu.Soe` | 人数と組の枠の名前の下に添える文 | {character}　秘計 {n} | {character}  Stratagems {n} | `{character}` 選んだキャラクターの名前（names.md の `Character.*.Name`）、`{n}` その人が選んだ秘計の数 | `src/client/Selection/ZenmenNinzu.luau:317` | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、後ろに全角の空白で「秘計なし」（`Selection.Shutsugeki.HikeiNashi`）が続くことがある |
| `SelectionV2.Stage.Ord` | ステージの札の名前の上の行 | 第{order}ステージ | Stage {order} | `{order}` ストーリーの中の順番 | `src/client/Selection/ZenmenStage.luau:150` | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、右寄せのパネルの `Selection.Stage.RowName` を2行に分けた形。札の名前を試験用ステージに替えている間は出さない |
| `SelectionV2.Stage.HintMember` | ストーリーとステージの欄の1行（リーダー以外） | 人数とステージはリーダーの {leader} が決める | Leader {leader} sets the party size and stage | `{leader}` リーダーの名前（`Player.Name`、分からなければ `Selection.Stage.LeaderFallback`） | `src/client/Selection/ZenmenStage.luau:501` | 訳案 | 仮訳、Studio のテストだけ（全画面の配置の旗）、用語 リーダー（名前の前は Leader {leader}） |

全画面の配置は、次の文を今までの行と同じ文で出す（文を写して持つ。行は足していない）。

| 今までの行 | 全画面の配置の出典（`8e4a5454` の時点） |
|---|---|
| `Selection.Iriguchi.Hiraku`（出撃の準備） | `src/client/Controllers/SelectionZenmenController.luau:98,101` |
| `Selection.Ninzu.Title`（人数） | `src/client/Selection/ZenmenNinzu.luau:164` |
| `Selection.Stage.Title`（ストーリーとステージ） | `src/client/Selection/ZenmenStage.luau:298` |
| `Selection.Stage.Closed.*`（準備中・未開放の4つ） | `src/client/Selection/ZenmenStage.luau:38-41` |
| `Selection.Stage.LeaderFallback`（リーダー） | `src/client/Selection/ZenmenStage.luau:491` |
| `Selection.Stage.HintUnsaved`（クリアの記録を保存できていない。文は `Progress.luau`） | `src/client/Selection/ZenmenStage.luau:499`（リーダーにも、リーダー以外にも、同じ1行に出す） |
| `Selection.Character.Title`（キャラクター） | `src/client/Selection/ZenmenCharacter.luau:122` |
| `Selection.Character.Reason.*`（選べない理由の5つ） | `src/client/Selection/ZenmenCharacter.luau:55-59` |
| `Selection.Hikei.Title`（秘計。hikei-tokugi.md） | `src/client/Selection/ZenmenHikei.luau:157` |
| `Selection.Shutsugeki.Waiting`（待機中） | `src/client/Selection/ZenmenNinzu.luau:312` |
| `Selection.Shutsugeki.HikeiNashi`（秘計なし） | `src/client/Selection/ZenmenNinzu.luau:320`・`src/client/Selection/ZenmenObi.luau:289`（タブの配置は下の帯の待ちの文の場所） |
| `Selection.Shutsugeki.Button`（出撃） | `src/client/Selection/ZenmenObi.luau:113,119` |
| `Selection.Shutsugeki.WaitLeader`（リーダーの出撃を待つ） | `src/shared/SentakuZenmen.luau:413` |

全画面の配置は、左上の見出し（`Selection.Header`）と、ストーリー・ステージ・キャラクターの「選択中」（`Selection.Stage.Selected`・`Selection.Character.Selected`。金の太枠と印で見せる）と、「未選択」（`Selection.Shutsugeki.NotChosen`。空き枠で見せる）と、「全員の準備ができた」「1人の出撃は、倒れたら敗北」（`Selection.Shutsugeki.AllReady`・`Selection.Shutsugeki.SoloShibo`）を出さない（`SelectionZenmenController.luau`・`ZenmenStage.luau`・`ZenmenCharacter.luau`・`ZenmenKit.luau`・`ZenmenObi.luau` の先頭の注釈）。
欄の案内（`Selection.Stage.HintLeader`・`Selection.Character.HintStage`・`Selection.Character.HintNoStage`・`Selection.Hikei.Hint`・`Selection.Hikei.HintTouch`）とストーリーの名前（`Selection.Stage.StoryName`）の文も、`Zenmen` で始まるモジュールと `SelectionZenmenController.luau`・`SentakuZenmen.luau` に無い（`8e4a5454` の時点を文で検索した。画面では確かめていない）。ここに挙げていない今までの行が全画面の配置に出るかは、確かめていない。
ほかの人が選んだキャラクターの札は、「{owner} が選択」（`Selection.Character.PickedBy`）でなく名前だけを添える（`ZenmenCharacter.luau:241`）。
右上の「×」（`ZenmenMado.luau:144`）は記号だけで、行にしていない。「特技」のボタン（`ZenmenMado.luau:151`）は隠したままで、画面に出ない（#150 の PM判断 2026-11-16）。
