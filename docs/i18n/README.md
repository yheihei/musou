# 画面の文言と英訳案（下書き）

今ある画面の日本語の文言を画面ごとに一覧にし、英訳案の下書きを付けた（#162）。
対訳の下書きであり、全画面の英語化の完了としては扱わない。
LocalizationTable・翻訳の仕組み・表示の切り替えは、まだ入れていない。
文言は `210076b` の時点の `src/` から取り、`0697f7a` までの差分を照らした（下の「差分の追跡」）。
用語の訳は、PM判断（2026-10-18）で仮採用した訳にそろえた（[glossary.md](glossary.md)）。
英語の幅が足りない見込みの7行は、PM判断（2026-10-19 09:45）で仮採用した短い案にした（下の「はみ出しの推定と対処案」）。
孤立したときの拠点の名札の2行目は、PM判断（2026-10-19 10時）で、孤立したときだけ Isolated を別の行へ折り返す案を仮採用した（表示の設計の仮案で、実画面では確かめていない）。
画面上部の「兵力差」の日本語と、英語の大きい数の書き方と、予備兵・兵力の訳は、PM判断（2026-10-21）で決めた（下の「判断の記録」。英語の表示を入れたことにも、実画面で確かめたことにもしない。兵力差は `2a0f0a5` から画面に出さない）。
「操作」の札の {key} Controls とゲームパッドの D-Pad Down、英語の操作の案内の折り返し、短い案の3つの不採用、推定の幅と実測の幅の分け方は、PM判断（2026-10-21 11:50）で決めた（下の「判断の記録」）。
秘計の知らせの並びの幅を今の配置の約263px と一番狭い約210px でも数え直すことと、固定札の2行目の Key の決め方は、PM判断（2026-10-22 11:45）で決めた（下の「判断の記録」）。
狭まる幅で超える英語の知らせを短い訳と最大2行の案で先に比べることと、固定札の英語で長い見出しを先に短くする順は、PM判断（2026-10-22 13:45）で決めた（下の「判断の記録」）。
この判断は文書の上の仮裁定で、本人の確認・英語の表示の実装・実機の確認には数えない。

## ファイル

| ファイル | 中身 |
|---|---|
| [glossary.md](glossary.md) | 用語の対訳表と、大文字・小文字・複数形・語順の決まりと、兵の数と再出撃の数の読み分け |
| [names.md](names.md) | キャラクター・クラン・奥義・武器・ステージ・拠点（伊賀1と試験用ステージ）の名前と、戦場の上忍と首領の名前（軍と役目の表記つき）と、NINJAMCP の照合 |
| [title-lobby.md](title-lobby.md) | タイトル画面・ロビーの表記と待機中の表示・サーバーが満員のときの文と、題の英語の誤解のおそれ |
| [selection.md](selection.md) | 出撃前の画面の見出し・ストーリーとステージ・キャラクター・出撃の帯と、拒否の理由 |
| [hikei-tokugi.md](hikei-tokugi.md) | 秘計・系統と熟練度・特技・能力値と、出撃前の秘計と特技の欄・特技ツリーの窓 |
| [hud.md](hud.md) | 戦闘中の HUD（撃破の演出を含む）・ボタン表記・戦況・ミニマップ・秘計の知らせ（上忍の一時退避と再出撃の知らせと、拠点制圧の知らせを含む）・タッチの操作ボタン・スキップ・戦場の札・拠点と秘計の地点の名札・中にいる拠点の固定札（`ead10a9` から状態の札と2行目は固定札だけの Key） |
| [result.md](result.md) | リザルト |

## 件数

| ファイル | 行の数 | 訳案 | 未確定用語 | 未照合 | 未翻訳 |
|---|---|---|---|---|---|
| [title-lobby.md](title-lobby.md) | 9 | 9 | 0 | 0 | 0 |
| [selection.md](selection.md) | 64 | 64 | 0 | 0 | 0 |
| [hikei-tokugi.md](hikei-tokugi.md) | 64 | 64 | 0 | 0 | 0 |
| [hud.md](hud.md) | 161 | 161 | 0 | 0 | 0 |
| [result.md](result.md) | 22 | 22 | 0 | 0 | 0 |
| [names.md](names.md) | 51 | 42 | 0 | 9 | 0 |
| 計 | 371 | 362 | 0 | 9 | 0 |

用語の仮採用で、未確定用語だった60行を訳案にした（`7df908b` では訳案 172、未確定用語 60）。
`5277aa6` で HUD の再出撃の保護の2行を足した。
PM判断（2026-10-18 対訳差分）で再出撃の訳を仮採用し、未確定用語だった `Hud.Hogo.Time` も訳案にした。
`66675f3` で伊賀第1ステージの仮版の拠点の名前の8行を足した（names.md の拠点。訳案 6、未照合 2）。
`14f76de` で伊賀1・敗北確認のステージの名前と、試験の上忍4・5の名前と頭文字の5行を足した（names.md。訳案 4、未照合 1）。
`2787d49` で拠点と秘計の地点の名札の6行を足し、名札に替わって画面に出なくなった戦場の札の3行を消した（hud.md。訳案は差し引き3行増えた）。
`3b1f015` でミニマップの見ている味方部隊の詳細の17行を足した（hud.md。訳案 17）。
`87339fe` で、そのうち部隊名の3行の日本語を直した（hud.md。英訳案と行の数と状態は変わらない）。
PM判断（2026-10-19 09:45）で、7行の英訳案を仮採用の短い案に直した（hud.md の6行と names.md の1行。行の数と状態は変わらない）。
`b0367d1` と `5172960` で、ミニマップの詳細の見出しと所在・部隊を失った上忍の詳細・待機と移動の理由の26行を足した（hud.md。訳案 26）。
`b0367d1` の理由の文（`ButaiJotai.RIYU`）は `5172960` で動きの理由と待つ理由（`ButaiJotai.IDOU`・`ButaiJotai.TAIKI`）に替わったので、表には `5172960` の文で入れた。
`19b5547` で、戦況のソロの1行とリザルトの理由の1行を足した（hud.md と result.md。訳案 2）。
`b58efe7` から画面に出る、`07c4000` の撃破の演出の文の3行を足した（hud.md。訳案 3）。
`b58efe7` で、`Hud.Gekihasu` の日本語を「撃破数」から「撃破」に直した（hud.md。英訳案と行の数と状態は変わらない）。
`08d6b03` で戦況の総兵力の名前の札・兵力差・士気の名前・再出撃の残り回数・万の丸めの11行、`5e0f6d3` でミニマップの詳細の軍団の状態の札と予備兵の9行、`5fb7610` で秘計の失敗の理由の1行を足した（hud.md。訳案 21）。
`761741f` で、伊賀1・軍団の帳簿（試作）のステージの名前の1行を足した（names.md。未照合 1）。
PM判断（2026-10-21）で、予備兵・兵力・万の丸めの英訳案の8行を直した（hud.md の7行と result.md の1行。行の数と状態は変わらない）。
`57a983f` で、ミニマップの詳細の再編中・再編中断の2行目と理由・札・予備兵なしの21行を足した（hud.md。訳案 21）。
`43d9dfb` で、ミニマップの詳細の待つ理由の選び直し中の1行を足し、画面に出なくなった動きの理由と待つ理由の再編・再編中断の4行を消した（hud.md。訳案は差し引き3行減った）。
`35e5a2b` で、画面に出なくなったミニマップの詳細の見出しと所在の4行と、待機を重ねた2行目の3行を消し、守備の2行目の1行を足した（hud.md。訳案は差し引き6行減った）。
同じ commit で、待つ理由の5行の英訳案の頭を大文字に直した（hud.md。行の数と状態は変わらない）。
`2a0f0a5` で、画面に出なくなった戦況の倒れたら敗北と兵力差の2行を消し（hud.md。訳案 2 減）、出撃前の画面のソロの説明の1行を足した（selection.md。訳案 1）。
`d3c1410` で、HUD の「操作」の札とそのゲームパッドの表記の2行を足し、画面に出なくなった操作の案内のジャンプの1行を消した（hud.md。訳案は差し引き1行増えた）。
`54b5fc5` で、戦場の上忍と首領の名前の頭の表記4行と、名前の付く形・番号の付く形の2行を足した（names.md。訳案 6）。
`ed7399d` で、上忍の一時退避と再出撃の知らせの9行と、ミニマップの詳細の上忍の撃破の後に残った部隊の2行目の3行を足し、札の再起待ちの1行を退避中に直した（hud.md。訳案 12）。
`887fc28` で、落石の説明の1行の日本語と英訳案を直した（hikei-tokugi.md。行の数と状態は変わらない）。
`8386c6d` で、PC の縦書きの撃破と、秘計の枚の使用済みの「済」の2行を足し、画面に出なくなった秘計の枚の「使用済み」の1行を消した（hud.md。訳案は差し引き1行増えた）。
`557d1a9` で、拠点制圧の知らせの見出しの2行と下の文の3行を足した（hud.md。訳案 5）。
`57790bb` で、画面に出なくなったタッチの秘計のボタンの「使用済み」の1行を消した（hud.md。訳案 1 減）。
同じ commit からタッチにも出る「済」は、`Hud.HikeiSumi` の行にまとめた（行の数は変わらない）。
`76ef647` で、拠点の名札と固定札の2行目を部分に分けて組むようになったので、`Label.Kyoten.Detail.*` の出典を直した（hud.md。文と行の数と状態は変わらない）。
`ecabfe5` で、連続撃破の札が見出しの「連続撃破」と数に分かれたので、`Hud.Gekiha.Renzoku` の日本語と英訳案を見出しだけに直した（hud.md。行の数と状態は変わらない）。
`ead10a9` で中にいる拠点の固定札の状態の札と2行目の組み方が名札と分かれたので、PM判断（2026-10-22 11:45）の Key の決め方で、固定札の6行を足した（hud.md の `KoteiFuda.*`。訳案 6。日本語の文字列は足していない）。
`dddeaa4` で、試験用ステージの拠点の名前の5行を足した（names.md の拠点。訳案 5）。
未照合の9行は、クランの名前の4行と、風魔・伊賀の名前を含むステージの名前の3行と、伊賀・風魔の名前を含む拠点の名前の2行である。
今の表に未確定用語と未翻訳の行は無い。
台詞の44件は件数に入れず、未翻訳のまま別に管理している（下の「範囲」）。

## 範囲

画面に出る日本語の文言を一覧にした。
画面の文とボタン、戦場の札と頭上の名札、拠点と秘計の地点の名札、切断の文と、それらが引く表（`Hikei.luau` の名前と説明、`Haichi.luau` の拠点の名前など）を含む。

次のものは一覧に入れず、件数と出典だけを書いた。

| 一覧から外したもの | 件数 | 出典 | 外した理由 |
|---|---|---|---|
| 台詞 | 41 | `src/shared/Serifu.luau:14-60` | #14 で変わる途中 |
| イベントシーンの台詞 | 3 | `src/shared/EventScenes.luau:87,96,103` | #14 で変わる途中 |
| 戦況の台詞の発火の表 | 38 | `src/shared/SenkyoSerifu.luau` | 文を持たず、台詞の ID を引くだけ |
| 窓口の返す文 | 数えていない | `src/server/DebugCommand.luau` と各サービスの `DebugCommand.register` | 開発用 |
| ログ・警告・エラーの文 | 数えていない | `warn`・`print`・`error` と `src/client/InputLog.luau` | 画面に出ない |
| 定義の誤りの文 | 数えていない | `Tokugi.validateTree`・`Jukurendo.validate`・`Haichi.validate`・`EventScenes.check`・`SenkyoSerifu.check` | テストと警告用 |
| 軍団の帳簿の文 | 数えていない | `src/shared/Gundan.luau`・`src/server/Services/GundanService.luau`（`0ec31c3` の時点） | 帳簿の検査の問題の文と断る理由は、テストと窓口とログだけが読む。#181 の `51157a7` から試験用ステージの伊賀1・軍団の帳簿（試作）でゲームにつながり、`ed7399d` から全ステージでつながる。画面には軍団の状態と理由のコード（Attribute）と数だけを渡し、画面の文は `ButaiJotai.luau`・`BattleStatus.luau`・`HikeiNotice.luau` と、`ed7399d` からの上忍の一時退避と再出撃の知らせの `GundanNotice.luau` が書く（hud.md に足した） |
| 1戦の熟練度の記録の文 | 1 | `src/shared/Jukurendo.luau:280` | サーバーのログだけに出る |
| 下忍と上忍の頭上の名前 | 2 | `src/shared/Config.luau:1652,1664` | 下忍は頭上に出さず、上忍は窓口の `SpawnEnemy` で出した敵だけに出る（ステージの上忍と首領の頭上の名札は、`54b5fc5` から names.md の戦場の名前） |
| 名札の ID の表示 | 2 | `src/shared/LabelSentaku.luau:381,397`（`2787d49` の時点） | 拠点の名前と秘計の地点の役割に拠点 ID と地点 ID を添えた文で、窓口の `ShowLabelId` を入れた人の画面にだけ出る（開発確認用。`38641dd` から固定札の1行目にも添える） |
| 部隊の詳細の部隊 ID | 1 | `src/shared/ButaiJotai.luau:144`（`3b1f015` の時点） | 上忍も守備も伏兵も無い部隊の部隊名の代わりで、窓口で足した部隊にだけ出る（開発確認用） |
| 総兵力の試験値の札 | 1 | `src/shared/BattleStatus.luau:150`（`5724161` の時点） | 窓口の `SetSoheiryoku` で試験値を書いた間だけ、戦況の枠の右の外に出す「試験値」（開発確認用。`7bbfe62`） |
| 記号だけの印 | 2 | `src/client/Controllers/MinimapController.luau:496`（`3b1f015` の時点）・`src/shared/ButaiJotai.luau:161`（`b566d68` の時点。`5172960` の時点は `src/client/Controllers/MinimapController.luau:122`） | 訳さない（ミニマップの部隊に添える苦戦の「!」と、見ている対象の「◆」。「◆」はミニマップの輪の上・ワールドの見ている対象の上・詳細の1行目の名前の頭に出す。`35e5a2b` から PC もタッチの配置も1行目の頭で、前は PC の詳細の見出しの頭とタッチの配置の部隊名の頭。`35e5a2b` で文字を `ButaiJotai.CHUMOKU_MARK` に移した） |
| 素材の出典の記録 | 4 | `src/shared/Sounds.luau:27-29`・`src/shared/Bgm.luau:38-40` | 画面に出ない |
| 英字だけのボタン表記 | 数えていない | `src/shared/InputMap.luau` | 訳さない（Shift・Q・L1・Enter など） |
| 数と時間 | 数えていない | `HUDController.luau` の体力（`76ef647` から「 / {上限}」を小さく出す RichText）・`GekihaEnshutsu.countText` の撃破数（`b58efe7` の前は `HUDController.luau`）と `GekihaEnshutsu.kasanText` の加算の「+{N}」・`BattleStatus.kazuText` の総兵力の数（10万より小さい数。`08d6b03`。兵力差の数は `2a0f0a5` から画面に出さない）・`KoteiFuda.inputOf` の固定札の2行目の右の耐久の数（`ead10a9`。「{taikyu}/{taikyuMax}」）・`BattleStatus.formatRemaining`・`ResultMessage.formatElapsed` | 訳さない |
| Roblox 標準の画面 | 数えていない | なし | Roblox が訳す |

台詞の44件（台詞 41 とイベントシーンの台詞 3）は、この一覧とは別に管理する。

## 凡例

| 列 | 中身 |
|---|---|
| ID（仮） | 翻訳の表の Key の案。`画面.部品` か `データ.ID.項目` の形 |
| 画面 | 文言が出る場所 |
| 日本語 | 今の文言。差込変数は英訳案と同じ名前に書き直した |
| 英訳案 | 下書き。glossary.md の訳（仮採用を含む）と書き方の決まりで書いた |
| 差込変数 | `{name}` に入る値と、連結で組む文の作り |
| 出典 | 文言のある `ファイル:行`（`210076b` の時点。後から足した行と直した行は、差分の追跡に書いた commit の時点） |
| 状態 | 訳案・未確定用語・未照合・未翻訳のどれか |
| 備考 | 使っている仮採用の用語（用語 …）、はみ出しの推定の印、補足 |

| 状態 | 意味 |
|---|---|
| 訳案 | 英訳案があり、未確定の用語も未照合の名前も含まない（仮採用の用語は含んでよい） |
| 未確定用語 | 英訳案が、glossary.md で訳の決まっていない用語を含む |
| 未照合 | 英訳案が、公式の英名と照合していない名前を含む（クランの暫定表示） |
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
| 引用の「」 | 半角の "" |
| 「1〜3」の波ダッシュ | 「1-3」 |
| 数のあとの「本」「枚」 | 複数形を変えずに済む形（`Scrolls 3`、`Slot 1`） |
| 文の終わりの「。」の省略 | 文の終わりのピリオドも省略 |

大文字と小文字・複数形・語順の決まりは、glossary.md の「書き方の決まり」にある。
連結で組む文は、LocalizationTable では文ごと1つの Key にする方がよい。
英語では語順が変わり、名前の前後に付く語も変わるためである。
PM判断（2026-10-22 11:45）で、固定札の2行目は、意味を持つ一文か状態のテンプレートを Key にし、変わる値は名前付きの差込変数（`{gun}`・`{taikyu}`・`{taikyuMax}`）にし、色は表示側で付けて訳文に `font` のタグを持たせない案を仮採用した（hud.md の `KoteiFuda.*`）。

## はみ出しの推定と対処案

幅が分かる部品だけに、備考で「推定超過」か「ぎりぎり」の印を付けた。
印と見積もりは、どれも推定である。
実画面で英語を出して確かめていないので、表示の合格とも不具合の確定とも扱わない。
英語の表示の切り替えはまだ無く、実画面で確かめるのは切り替えを入れた後になる。

PM判断（2026-10-21 11:50）で、推定の幅と実測の幅を分けて扱うことにした。
推定だけで幅を超えるものは「推定超過」と書き、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない。
前の「はみ出し注意」の印はどれも推定だけだったので、推定超過に改めた（印の名前を改めただけで、数え方と見積もりは同じ）。
日本語も同じで、士気と上忍の体力の行（hud.md の `Minimap.Shosai.Shiki.Jonin`）などの日本語の推定超過は、画面の今の文でも描画の不具合とは確定しない。
推定の幅は下の「見積もり」の表の「部品と推定の幅」の列に、実測の幅は「実測の幅」の列に分けて書く。
英語の実測の幅は、英語の表示の仕組みが入った後に TextBounds で測るので、今は列を空けてある。

推定超過は、英語の見積もりが部品の幅か行数を超えるものである（日本語の印の推定超過は、日本語の見積もりが超えるもの）。
ぎりぎりは、英語の見積もりが部品の幅の9割を超えるか、行数の上限ちょうどになるものである。
英字は文字の大きさの約0.6倍（空白と細い字は0.3倍、大文字は0.7倍）、日本語と矢印（→）は1倍の幅として数えた。
細い字は i・l・j・t・f・r・I と記号（`.,/:;'()-!|`）で、太字の英字はさらに1.075倍にした。
名前の入る文は、Roblox の名前の上限の20字で数えた。
部隊名と拠点の名前の入る文（`3b1f015` のミニマップの部隊の詳細）は、今の英訳案で一番長い名前で数えた（拠点の名前は伊賀1の Foot of the Pass。`dddeaa4` の試験用ステージの Enemy Main Camp は 14px で約6px 長いが、印は変わらない見込みなので伊賀1の名前のまま数えた。names.md の「拠点」）。
拠点の名前が2つ入る所在の間の形（`b0367d1` の詳細の見出し。`35e5a2b` で消した）は、一番長い2つの名前（Foot of the Pass と Fuma Main Camp）で数えた。
拠点の名前が並ぶ拠点制圧の知らせ（`557d1a9`）も、同じ2つの名前で数え、見出しにまとめた数は1桁（伊賀1の拠点は8つ）で数えた。
耐久の入る文（`2787d49` の名札）は、一番大きい耐久の上限（本陣の 50。`Config.luau` の Kyoten 節）の 50/50 で数えた。
`d05558b`（#134）から伊賀1系の今の所属が敵軍の拠点は通常拠点 80・本陣 120 になったので、敵軍の2行目（`Label.Kyoten.Detail.Tekigun`）は 120/120 で数え直した（味方軍の拠点と試験用ステージは今までどおり 50/50）。
戦場の上忍と首領の名前（`54b5fc5`）の入る文は、今のステージの戦場の名前で数えた（味方の部隊名は Allied Jonin 3's Unit、敵の部隊名は Enemy Jonin 1's Unit）。
連続撃破の数（`b58efe7` の札）は3桁（100）で数えた（`ecabfe5` からは、14px の見出しと 28px の3桁の数を 8px あけて並べた幅）。
秘計の知らせの並びの文（hud.md の `HikeiNotice.*`・`GundanNotice.*`・`SeiatsuNotice.*`）は、PM判断（2026-10-22 11:45）から、PC と並びが狭まらない画面の約294px、今の配置で狭まる 667×375 の約263px、一番狭い 560×320 の約210px の3つの幅で数えた（下の「秘計の知らせの並びの幅」）。
どれかの幅を超えれば推定超過にし、超える幅を印に添えた（「560×320 だけ」「667×375 から」）。ぎりぎりは、一番狭い約210px の9割で数えた。
並びの `{user}` は、英語も日本語も英字20字（0.6倍）で数えた。
中にいる拠点の固定札（`ead10a9`）は、`KoteiFuda.kumiOf` に見積もりの幅とクライアントの余裕 2px を渡して並べ、伊賀1の拠点の名前・両軍・耐久の上限で数えた。
記号の「◆」（`b0367d1`）は、日本語と同じ1倍の幅で数えた。
高さが伸びる部品（`AutomaticSize`）には印を付けていない。
縮めて収める部品（`TextScaled`）は、下限の大きさまで縮めても収まらないときだけ印を付けた（PM判断 2026-10-19 09:45）。
下限（`UITextSizeConstraint` の `MinTextSize`）を持つのは名札（hud.md の `Label.*`）と、`38641dd` で足した中にいる拠点の固定札（`ead10a9` からは `TextScaled` でなく、測った幅で名前を 18〜14px、2行目を 14〜12px から選ぶ）だけで、下限の無い戦場の札などには印を付けていない。
`b58efe7` の節目の大見出しは、`TextScaled` でなく文の幅を測って 40px まで縮める（`GekihaHyoji.luau` の `fitSize`）。
同じく 40px でも収まらないときだけ印を付ける決まりにし、今の見積もりではどれも収まる。

印は81か所（推定超過 74、ぎりぎり 7）で、日本語の推定超過は13か所である（下の「見積もり」の表の日本語の印の列）。
推定超過のうち4か所は、比べる設定の1段案（`13abb33`）の間だけの印である（`ed7399d` から今のステージはどれも帳簿の戦いで、1段案の効く出撃は無いが、作りと窓口は残るので印は残す）。
前から「日本語でもはみ出す見込み」と書いてきた10か所のうち、`Selection.Stage.HintMember` は日本語が約431px で 432px の欄の内に収まる見込み（9割を超えるだけ）なので、日本語の推定超過に数えない。
数え方は前の41か所と同じで、文言 ID ごとに1か所と数えた。
同じ ID が複数の部品に出るとき（秘計の名前の枚とボタンなど）も、孤立のときだけ足す語のように1つの ID の中で形が変わるときも、1か所である。
PM判断（2026-10-19 09:45）に沿って、名札の2行目のうち 12px でも収まらない2か所を足した（前の41か所と同じ ID は無く、重複は無い）。
同じ判断で仮採用した短い案で、推定の幅に収まる見込みになった3か所の印を外した（41 + 2 − 3 = 40。下の「PM判断（2026-10-19 09:45）の仮採用」）。
`5172960` までの差分を照らして、新しい文言の5か所と、部品が狭まった2か所を足した（40 + 7 = 47）。
新しい文言は、`BattleStatus.SoloShibo`・`Minimap.Shosai.Midashi.Shozai`・`Minimap.Shosai.Jotai.IdouTo`（推定超過）と、`Minimap.Shosai.Jotai.TaikiRiyu`・`Minimap.Shosai.Jotai.BobiAt`（ぎりぎり）である。
部品が狭まったのは、左下の枠の見出しの欄が 48px から 40px になった `Hud.OugiLabel`（推定超過）と、見出しが 44px の「撃破」の欄に移った `Hud.Gekihasu`（ぎりぎり）で、どちらも `b58efe7` である。
日本語でもはみ出す見込みは、新しい1か所（`Minimap.Shosai.Midashi.Shozai`）が増えた。
`b0367d1` でタッチの配置の部隊名の頭に「◆ 」が付いたので、札を出す間の部隊名の2か所（`Minimap.Shosai.ButaiName.Jonin`・`Minimap.Shosai.ButaiName.Shubi`）も増え、7か所から10か所になった。
`b0367d1` の理由の文では `Minimap.Shosai.Jotai.IdouTo` の日本語も超える見込みだったが（兵站をつなぎ直す → 峠のふもとで約204px）、`5172960` の短い理由の文（再接続など）では収まる。
日本語の見積もりは文字の大きさの1倍で数えたもので、Studio で測った省スペース版の固定札の2行目（114px）は見積もり（約152px）より短かった（hud.md の「中にいる拠点の固定札」）。
`0ec31c3` までの差分を照らして、新しい文言の5か所を足した（47 + 5 = 52）。
`Minimap.Shosai.Fuda.Gundan.Kikan`・`Minimap.Shosai.Fuda.Gundan.Saihen`・`Minimap.Shosai.Fuda.Gundan.Bobi`・`Minimap.Shosai.Heisu.KosenYobi`（推定超過）と、`Minimap.Shosai.Fuda.Gundan.Saikimachi`（ぎりぎり）で、どれも `5e0f6d3` の帳簿の戦いのミニマップの詳細である。
戦況の総兵力の名前の札と士気のゲージの名前（`08d6b03`）は、`BattleStatus.haichiOf` が文の幅の見積もりで入る形を選び、入らない段を省くので、印を付けていない（英語の文でも同じ選び方になる見込み）。
`Stage.Iga1Gundan.Name`（`761741f`）は、試作を Prototype にすると約314px でステージの行の名前（約312px）を超えるので、Proto にした（約273px で印なし）。
日本語でもはみ出す見込みは、増えていない（10か所のまま）。
PM判断（2026-10-21）で予備兵の短い欄の訳を Standby から Reserves にしたので、`Minimap.Shosai.Heisu.KosenYobi` の英語は約189px から約197px になった。
同じ判断で Spare を会計の語として増やさないことにしたので、短い案（Spare）をやめ、見込みを折り返しなどにした（印の数は変わらない）。
`Minimap.Shosai.Heisu.PlainYobi`（約167px）と `Minimap.Shosai.Heisu.ButaiNashiYobi`（約146px）は、Reserves でも9割に届かず、印は付かない。
兵力の訳を Respawns にした `BattleStatus.Heiryoku`（兵力 25 で約124px）は、`BattleStatus.Sa` と同じく、戦況の中央の列の幅を `BattleStatus.haichiOf` が文の見積もりで決めるので、印を付けていない（`08d6b03` の前の中央の幅は 120px）。
`BattleStatus.SoloShibo` の推定超過は、`7bbfe62` の新しい並び（帳簿の戦いは2段目の中央の 16px、帳簿の無い戦いは2段目の中央の 18px で、どちらも中央の列が文の見積もりで広がる）で数え直し、英語は約136px と約153px で列（約167px と約186px）の9割に届かないので印を外した。
`5724161` までの差分を照らして、`57a983f` の新しい文言の6か所を足した（52 − 1 + 6 = 57）。
`Minimap.Shosai.Fuda.Gundan.SaihenChudan`・`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`・`Minimap.Shosai.Jotai.ChudanTo`・`Minimap.Shosai.Heisu.KosenYobiNashi`（推定超過）と、`Minimap.Shosai.Jotai.ChudanMachi`（ぎりぎり）である。
どれも日本語では収まる見込みで、日本語でもはみ出す見込みは10か所のまま。
`a38d7cd` までの差分を照らして足した `Minimap.Shosai.Taiki.Erabinaoshi`（`43d9dfb`）は、Holding (rerouting) で約123px で詳細の1行（約188px）の9割に届かないので、印を付けていない。
同じ commit で消した4行には印が無く、印は57か所のままである。
`b566d68` までの差分を照らして、印は55か所になった（57 − 3 + 1 = 55）。
外した3か所は、`35e5a2b` で画面に出なくなった `Minimap.Shosai.Midashi.Shozai`（推定超過）と `Minimap.Shosai.Jotai.TaikiJunban`（ぎりぎり）と、`Minimap.Shosai.Jotai.TaikiRiyu`（ぎりぎり）である。
`Minimap.Shosai.Jotai.TaikiRiyu` は、括弧に入る待つ理由が戦力不足・帰り道なし・行き先が危険だけになり、一番長い Holding (too few troops) と Holding (danger ahead) で約157px で、詳細の1行の9割に届かなくなった。
足した1か所は、`35e5a2b` の `Minimap.Shosai.Jotai.ShubiAt`（推定超過。Garrisoning Foot of the Pass で約193px）である。
`35e5a2b` で語だけを行の頭に出すようになった待つ理由の5行（一番長い Waiting to engage で約119px）と、`2a0f0a5` で足した `Selection.Shutsugeki.SoloShibo`（折り返して高さが伸びる部品）には、印を付けていない。
日本語でもはみ出す見込みは、`Minimap.Shosai.Midashi.Shozai` を消して9か所になった。
`b566d68` で部品が変わった `Hud.OugiLabel`（見出しが 14px・28px の欄で、英語は約33px）と `Hud.Hogo.Kaijo`（文の欄が 276px から 268px）は、推定超過のままである。
`Hud.Hogo.Kaijo` は、短い案（約272px）も 268px の欄を超えるので、見込みを短い訳から折り返しなどに替えた。
`Hud.Hogo.Time`（約230px）と `Hud.HealthLabel`（約21px）は、狭まった欄の9割に届かない。
`35e5a2b` から PC の部隊名にも頭に「◆ 」が付くので、`Minimap.Shosai.ButaiName.Jonin`・`Minimap.Shosai.ButaiName.Shubi` の「◆ 」付きの見積もり（推定超過。日本語も札を出す間は超える）は、タッチの配置に加えて PC にも当てはまる。
`c4b7f1f` までの差分を照らして、印は58か所になった（55 + 3 = 58）。
`0051735` でミニマップの詳細の枠の内側の左右の余白が 6px から 8px になり、詳細の1行は約188px から約184px（9割は約166px）に狭まった。
札を出す間の部隊名の欄も、約120px から約116px（9割は約104px）に狭まった。
`624e5ac` で、タッチの秘計のボタンの名前の欄が 128px から 124px に狭まった。
足した3か所は、`Minimap.Shosai.Heisu.PlainYobi`（Troops 40 / Reserves 80 で約167px）と、札を出す間の `Minimap.Shosai.ButaiName.Fukuhei`（◆ Ambush Unit で約107px）と names.md の `Character.ShikenJonin3.Name`（部隊を失った上忍の詳細の ◆ Test Jonin 3 で約112px）で、どれもぎりぎりである。
`Character.ShikenJonin3.Name` は、前の約120px の欄でも9割（約108px）を超えていた（`5e0f6d3` から部隊を失った上忍の詳細にも札を出すのを、前は数えていなかった）。
ぎりぎりから推定超過にしたのは、約184px の1行をわずかに超える `Minimap.Shosai.Jotai.BobiAt`（Defending Foot of the Pass で約185px）と、タッチの 124px の欄を約5px 超える `Hikei.Daikatsu.Name`（War Cry で約129px）の2か所である。
`Hikei.Daikatsu.Name` の約129px は前からの見積もりの値で、上の決まりの字の幅だけで数え直すと約120px になり、124px の欄の9割を超えるぎりぎりに当たる（W のような幅の広い字の数え方で分かれる）。実画面で測るまでは、前からの見積もりの値で印を付けた。
日本語でもはみ出す見込みは、`Minimap.Shosai.Shiki.Jonin`（士気 100  上忍 600/600 低下で約185px）が約184px の1行をわずかに超えて、10か所になった。
ほかの詳細の行と秘計の名前は、印は変わらず、欄の幅と縮小の大きさを直した（`Minimap.Shosai.Jotai.ChudanTo` の縮小は 13px から 12px など）。
`d3c1410` で足した「操作」の札（`Hud.SosaFuda`）は、中身の幅に伸びる部品なので印を付けていない。
同じ commit の操作の案内の行は、英語のキーボードの表記で約542px（推定）で、左下の枠（460px）を超える見込みである。
`ff42b35` までは、案内の欄（820px）には収まるので印を付けていなかった。
PM判断（2026-10-21 11:50）で、英語の案内は左下の枠を超えてよいとは扱わないことにしたので、左下の枠の幅で数えて推定超過の印を付けた（58 + 1 = 59）。
案内の行は、操作の名前（`Input.Hint.*`）とボタン表記（`Input.Label.*`）を並べた1つの行なので、行で1か所と数えた（下の表の `Input.Hint.*`（操作の案内の行））。
ゲームパッドの表記の行（英語は約399px）は、左下の枠の9割（414px）に届かない。
同じ判断の短い案の不採用（下の「対処案」）は見込みだけを替え、印の数は変えない。
`a7f38e8` までの差分を照らして、`13abb33` の比べる設定の1段案（窓口の `SetJokyoIchidan on`。既定は切）の間だけの印を4か所足した（59 + 4 = 63）。
1段案の間は、士気のゲージの名前の欄が、選んだ書き方の長いほうの日本語の名前の幅ちょうど（`BattleStatus.textWidth` の見積もり）になり、2段目の欄（PC で 204px）より狭まる。
今の欄に英語を出すと、`BattleStatus.Shiki.Mikatagun`・`BattleStatus.Shiki.Tekigun`（PC の 14px で Allied Morale 約93px・Enemy Morale 約98px に対して欄は 84px）と、`BattleStatus.ShikiMid.Mikatagun`・`BattleStatus.ShikiMid.Tekigun`（560x240 の 32px で約213・約224 に対して欄は 160。設計の大きさ）が欄を超える見込みである。
4か所の印は「推定超過（1段案の間だけ）」と書き、既定（切）の2段の形には当てはまらない（2段の形は2段目の欄で名前を選ぶので、前と同じく印なし）。
1段案で「士気」（`BattleStatus.ShikiShort`）になるのは倍率 0.37 以下だけで、1段案の画面の一番小さい 560x240（倍率 0.375）でも「味方の士気」なので、印を付けていない（「士気」になれば、英語の Morale も2字の欄を超える見込み）。
欄の幅を英語の文の見積もりで決める作り（英語の文を `BattleStatus.textWidth` に渡す）にすれば、欄は英語の幅に合い、入らない画面では短い書き方に替わる見込みである。
`7bf0b39` までの差分を照らしても、画面の文と欄の幅は変わらず、印は63か所のままである（#134 の `ffc0171`・`7bf0b39` と #76 の `fc6fe19` は、窓口と出力の文だけを変えた）。
`ed76ce1` までの差分を照らして、印は66か所になった（63 + 5 − 2 = 66）。
足した5か所は、どれも推定超過である。
#182 の `8386c6d` の PC の縦書きの撃破 `Hud.GekihasuTate`（英語の KOs を縦に積まず、22px で約47px が幅 24px の箱を超える）と、#181 の `ed7399d` のミニマップの詳細の2行目 `Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu`（Awaiting respawn (no destination) で約224px）である。
残りの3か所は、#119 の `54b5fc5` の戦場の名前の names.md の `Senjo.Hyoki.Tekigun.Shuryo`（頭上の名札で Enemy Commander が約166px）・`Senjo.Name`（Allied Commander Hayate が約232px）・`Senjo.NameBango`（部隊を失った上忍の詳細の1行目で、札を出す間に ◆ Allied Jonin 3 が約122px）である。
外した2か所は、names.md の `Character.ShikenShuryo.Name` と `Character.ShikenJonin3.Name`（どちらもぎりぎり）で、`54b5fc5` から頭上の名札と詳細の1行目に戦場の名前を出すようになり、表示名の見積もりが当てはまらなくなった（印は戦場の名前の行に移った）。
ぎりぎりから推定超過にしたのは、`ed7399d` で「再起待ち」から「退避中」に直した札 `Minimap.Shosai.Fuda.Gundan.Saikimachi`（Withdrawn が約69px で札の 64px を超える）である。
印の変わらない行のうち、見積もりを直したのは次のとおりである。
`8386c6d` で HUD の秘計の枚の名前が 18px の太字・2段の名前の欄 96px になり、秘計の名前の6か所は HUD では大火計・爆破罠・鬼神化の3つだけが超える（タッチの秘計のボタンで超えるので、6か所とも印は残る）。
`8386c6d` で PC の撃破が縦書きの行に分かれ、`Hud.Gekihasu` はタッチの配置だけのぎりぎりになった。
`d05558b` で敵軍の耐久が 120/120 になり、`Label.Kyoten.Detail.Tekigun` は孤立していなくても名札の 12px で約157px でわずかに超える（PM判断 2026-10-19 10時の折り返しの上の段も同じ）。
`54b5fc5` で上忍の部隊名が戦場の名前になり、`Minimap.Shosai.ButaiName.Jonin` の英語は ◆ Allied Jonin 3's Unit で約169px、交戦と迎え撃ちの相手（`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.Geigeki`）は Enemy Jonin 1's Unit で約228px と約245px になった。
`887fc28` で落石の説明 `Hikei.Rakuseki.Description` が長くなり、英語は4行から5行になった。
日本語の推定超過は、`Minimap.Shosai.ButaiName.Jonin`（◆ 味方将3の部隊で約111px で、札を出す間の約116px に収まる）を外して8か所になった。
`9d375a1` までの差分を照らして、印は69か所になった（66 + 3 = 69）。
足した3か所は、どれも推定超過である。
#182 の `557d1a9` の拠点制圧の知らせの下の文のうち、名前を2つ並べる `SeiatsuNotice.DetailNi`（Captured Foot of the Pass and Fuma Main Camp で約319px）と、残りを数で書く `SeiatsuNotice.DetailHoka`（Captured Foot of the Pass, Fuma Main Camp, and 1 more で約374px）が、知らせの1行（約294px・14px）を超える。
1か所の `SeiatsuNotice.Detail`（Captured Foot of the Pass で約176px）と、見出しの2行（24px の太字で、Base Captured は約183px、Base Captured ×8 は約222px）は、約294px の9割に届かないので印を付けていなかった（PM判断 2026-10-22 11:45 の数え直しで、`SeiatsuNotice.TitleCount` は 560×320 の約210px を超える推定超過にした。下の段落）。
日本語の `SeiatsuNotice.DetailHoka`（峠のふもと・風魔の本陣ほか1か所を制圧したで約288px）は、約294px の9割を超えるが1行に収まるので、日本語の推定超過に数えていなかった（同じ数え直しで、667×375 の約263px を超える日本語の推定超過にした）。
残りの1か所は、#182 の `57790bb` からタッチの秘計のボタンにも出る `Hud.HikeiSumi` である。
タッチの「済」の札は「済」1字に合わせた幅（文字の大きさ＋12px）で、英語の Used は 18px の太字で約48px と 30px の札を超える（一番小さい 560x240 の 32px でも、約86px と 44px の札を超える）。
PC のキーの札は入力の表記と「済」の広いほうの幅（`HikeiMai.keyWidthOf`）なので、PC では今までどおり収まる。
消したタッチの「使用済み」（`TouchControls.HikeiUsed`）には印が無かった。
`593a441` で固定札の1行目の欄の高さが 22px から 20px になったが、1行目は 18px から縮めるので、見積もりは変わらない。
`10a7fd4` までの差分を照らしても、印は69か所のままである。
#182 の `ecabfe5` で、連続撃破の札（`Hud.Gekiha.Renzoku`）が見出しの「連続撃破」（14px の太字）と数（20・24・28px）に分かれた。
英語は KO Streak と3桁の数（28px）を 8px あけて約134px で、札の約158px の9割に届かない（4桁なら約152px で9割を超えるが、3桁で数える決まりのまま。前の 18px の1つの文でも約134px）。
同じ commit で、端に縮めた節目の文（`Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`）は 18px から 20px になったが、英語は 10000 KOs で約114px で、印は付かない。
`1fc2032` から札を置けないタッチの画面で使う秘計の知らせの並びの先頭の枠では、英語は KO Streak 100 で約135px で、知らせの欄（約294px・667×375 の約263px・一番狭い 560×320 の約210px）のどれにも収まる。
`76ef647` の固定札の2行目の RichText と体力の数の強弱、`ecabfe5` の「済」の判子（広げる倍率を枚の内に下げる）と危険の体力の数の色は、文と文字の大きさを変えないので、見積もりは変わらない。

`1fc2032` を照らしたときに、タッチの配置の秘計の知らせの並びが、左の秘計の枚に近づかない幅まで狭まることを見つけた（`TouchLayout.hikeiNoticeOf`。この範囲で変わったものではない）。
知らせの見出しと下の文の欄は、667×375 で約263px、640×360 で約251px、一番狭い 560×320 で約210px になる（並びの倍率で縮める前の大きさ）。
`10a7fd4` までは、秘計の知らせ・上忍の軍団の知らせ・拠点制圧の知らせを、狭まる前の約294px だけで数えていた。

`8ad28c1` までの差分を照らし、PM判断（2026-10-22 11:45）で知らせの並びを3つの幅で数え直して、印は80か所になった（69 + 8 + 3 = 80）。
知らせの並びで足したのは、560×320 の約210px だけを超える推定超過の7か所（`HikeiNotice.Failure.NotReady`・`HikeiNotice.Failure.LowTaikyu`・`HikeiNotice.Hatsudo`・`GundanNotice.Fuka.Title`・`GundanNotice.Taihi.Detail`・`GundanNotice.Saishutsugeki.Detail`・`SeiatsuNotice.TitleCount`）と、約210px の9割を超えるぎりぎりの1か所（`GundanNotice.Tettai.Detail`）である。
`HikeiNotice.Kigengire` は、20字の名前の幅をそろえて英語が約277px（前は約288px）になり、約294px では9割を超えるだけだが 667×375 の約263px を超えるので、ぎりぎりから推定超過にした。
`HikeiNotice.Uchikeshi`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka` は、前から約294px を超える推定超過で、3つの幅とも超える。
`GundanNotice.Fuka.Title`（14px で約211px）・`HikeiNotice.Failure.LowTaikyu`（約211px）・`GundanNotice.Taihi.Detail`（約213px）は、約210px を 1〜3px 超えるだけで、見積もりの誤差と同じくらいである。
固定札で足した3か所は、`ead10a9` の省スペース版の2行目 `KoteiFuda.CompactDetail`（12px でも約138〜157px で 124px を超える。前は `Label.Kyoten.Detail.*` の印に含めて数えていた）と、1行目の名前の欄を狭める英語の状態の札 `KoteiFuda.Jotai.Koritsu`・`KoteiFuda.Jotai.Hyoroko` である。
`ead10a9` の通常の形の固定札の2行目（`KoteiFuda.Taikyu`）は、英語でも文は収まるが、耐久のゲージを置く間が残らない見込みで、印は付けていない（hud.md の「中にいる拠点の固定札」）。
日本語の推定超過は、知らせの並びで5か所増えて13か所になった（`HikeiNotice.Failure.NoSlot`・`HikeiNotice.Hatsudo`・`SeiatsuNotice.DetailNi` は約210px だけ、`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailHoka` は約263px から）。
`HikeiNotice.Hatsudo` の日本語（約210px）は欄とほぼ同じで、日本語の見積もりは測った幅より長めに出る（下の「対処案」の後の段落）。
`HikeiNotice.Uchikeshi` の日本語は、名前の幅をそろえて約308px（前は約296px）になったが、前から日本語の推定超過である。
知らせの並びで印の付かない行も含めた3つの幅の見積もりは、下の「秘計の知らせの並びの幅」にある。
`2cde8a9`（#129）・`3917eff`（#182）・`8ad28c1`（#89）は、文と欄の幅を変えていない（`3917eff` の並びの枠の撃破の見出しと数は、英語でも一番狭い約210px の約64%）。

`0697f7a` までの差分を照らして、印は81か所になった（80 + 1 = 81）。
足したのは、#181 #180 の `dddeaa4` で名前を持った試験用ステージの敵本陣 `Kyoten.Test.TekiHonjin.Name`（names.md）で、英語の Enemy Main Camp は札が無くても省スペース版の固定札の1行目（124px）に 14px で入らない見込みである（約128px。推定超過）。
Enemy Main Camp は英語の拠点の名前で一番長い（14px で Foot of the Pass より約6px 長い）が、名前の入るほかの行の印は変わらない見込みで、見積もりは伊賀1の名前のまま数えた（names.md の「拠点」）。
`80c50c6`（#129）・`642f6bf`（#181）・`0a35a4a`（#182）・`a4c216c`（#182）・`0697f7a`（#89）は、文と欄の幅を変えていない（`0a35a4a` の体力と奥義の見出しの欄は2字分の 28px のまま、`a4c216c` の並びの枠の数の左端も同じ）。

81か所はどれも推定で、実画面で測った印（実測）は0か所である。

PM判断（2026-10-22 13:45）で、新しく増えた幅課題に短い訳と最大2行の案を比べた（下の「狭まる幅の短い訳と2行の案」と「固定札の英語の優先順」）。
比べた仮案は文書の上の案で、英訳案の列と印は変えていない（比べた `8ad28c1` の時点の80か所のまま）。
対処案の見込みは、`KoteiFuda.CompactDetail` だけが折り返しなどから短い訳に替わった（下の「対処案」）。

名札の2行目は、内側の幅 約154px・高さ 18px の欄に、14px から 12px まで縮めて収める。
仮採用の短い案で軍の Forces を省いた拠点の2行目は、孤立していなければ 12px で約138〜142px で、約13px に縮めて収まる。
`d05558b` からの伊賀1系の敵軍の拠点の 120/120 は、孤立していなくても 12px で約157px で、わずかに超える見込みである。
孤立したときは 12px でも約192〜196px で、内側の幅を超える（`Label.Kyoten.Detail.Mikatagun`・`Label.Kyoten.Detail.Tekigun`）。
この2か所は、PM判断（2026-10-19 10時）で孤立したときだけ Isolated を別の行へ折り返す案を仮採用したが、実画面で測るまで印を残す（下の「PM判断（2026-10-19 10時）の仮採用」）。
`38641dd` から、同じ2行目を中にいる拠点の固定札（内側の幅 約184px・高さ 18px の欄に 14px から 12px まで縮める）にも出す。
固定札では、孤立していなければ 14px で約161〜166px で縮めずに収まり、孤立したときは 12px でも約192〜196px で超える見込みである。
同じ文言 ID なので、固定札の分の印は増やしていない（40か所のまま）。
`e3c1abe` から、通常の固定札を置けない画面では、同じ2行目を省スペース版の固定札（内側の幅 124px・高さ 16px の欄に 14px から 12px まで縮める）に出す。
省スペース版では、英語の2行目は孤立していなくても 12px で約138〜142px で、内側の幅を超える見込みである。
日本語の一番長い2行目は、Studio で測って 14px で 114px で収まった（2026-10-20。hud.md の「中にいる拠点の固定札」）。
同じ文言 ID なので、省スペース版の分の印も増やしていない（40か所のまま）。
`ead10a9` から、固定札には名札の2行目を出さず、固定札だけの Key（hud.md の `KoteiFuda.*`）で出すので、省スペース版の2行目の印は `KoteiFuda.CompactDetail` に分けて数えた（`Label.Kyoten.Detail.*` の印は名札の分で残る）。
秘計の地点の説明の短い案は、14px で約151〜155px で、ほとんど縮めずに収まる（12px なら約129〜133px）。
仮採用の前の英訳案では、名札の2行目の4行とも 12px で収まらなかった（約215〜244px）。
前の英訳案のまま数えていたら、印は45か所（41 + 4）になっていた。
日本語の2行目は、14px で約138〜154px で収まる。

### 見積もり

文字数は、今の英訳案の字数（空白を含む）。
`{seconds}` は効果時間の秒数を入れて数え、名前の入る文は名前を除いた字数に「＋名前」と書いた。
理由と所在の入る文も、同じく「＋理由」「＋所在」と書いた。
英語の印と日本語の印は、どちらも推定の幅で付けた印である。
日本語の印の列には、日本語の見積もりが部品の幅か行数を超える推定超過だけを書いた（9割を超えるだけの日本語は書いていない）。
部品と推定の幅の列は上の決まりで数えた見積もりで、実測の幅の列は Studio で測った値（TextBounds か、測った行の幅）だけを書く。
英語の実測の幅は、英語の表示の仕組みが入った後に TextBounds で測って書き、TextFits と合わせて印を見直す（PM判断 2026-10-21 11:50）。

| ファイル | ID（仮） | 英語の印 | 日本語の印 | 文字数 | 部品と推定の幅 | 実測の幅 |
|---|---|---|---|---|---|---|
| [selection.md](selection.md) | `Selection.Header` | 推定超過 |  | 17 | 見出し 28px の太字、ゲームパッドでは右の案内を除いて約155px、英語は約259px |  |
| [selection.md](selection.md) | `Selection.Hint.ShutsugekiHe` | 推定超過 |  | 12 | 案内の枠 260px・14px に3つ並べる、ゲームパッドの英語は約281px、日本語は約200px |  |
| [selection.md](selection.md) | `Selection.Stage.HintMember` | ぎりぎり |  | 35＋名前 | 432px・14px で折り返さない、20字の名前で英語は約419px、日本語でも約431px |  |
| [selection.md](selection.md) | `Selection.Character.PickedBy` | 推定超過 | 推定超過（20字の名前） | 10＋名前 | 札の添え書き約94px・14px、20字の名前で英語は約227px、日本語でも約202px |  |
| [selection.md](selection.md) | `Selection.Shutsugeki.LeaderMark` | 推定超過 | 推定超過（20字の名前） | 8（行は名前とキャラクターの名前を含む） | メンバーの行 約292px・14px で折り返さない、20字の名前で英語は約303px、日本語でも約296px |  |
| [selection.md](selection.md) | `Reject.StageNotReady.WithShiken` | 推定超過 |  | 111 | 下の文 436px・18px の2行、英語は3行、日本語は2行 |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Fukuhei.Description` | 推定超過 |  | 104 | 説明の枠 約192×50px・14px で3行まで、英語は5行 |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Rakuseki.Name` | 推定超過 |  | 8 | タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約134px。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約76px で収まる見込み（前の 96px・24px では約101px） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Rakuseki.Description` | 推定超過 |  | 121 | 説明の枠 約192×50px・14px で3行まで、英語は5行（`887fc28` の前の79字は4行）、日本語は約507px で3行ちょうど |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikakei.Name` | 推定超過 |  | 10 | HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px（前は 96px・24px）、タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約99px（前は約132px）と約175px |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Hyoroko.Name` | 推定超過 |  | 7 | タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約134px。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約75px で収まる見込み（前の 96px・24px では約100px） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Hyoroko.Description` | 推定超過 |  | 86 | 説明の枠 約192×50px・14px で3行まで、英語は4行 |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Bakuhawana.Name` | 推定超過 |  | 10 | HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px（前は 96px・24px）、タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約99px（前は約132px）と約175px |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Bakuhawana.Description` | 推定超過 | 推定超過 | 117 | 説明の枠 約192×50px・14px で3行まで、英語は5行、日本語でも4行 |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Kishinka.Name` | 推定超過 |  | 10 | HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px（前は 96px・24px）、タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約108px（前は約144px）と約192px |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Kishinka.Description` | ぎりぎり |  | 60 | 説明の枠 約192×50px・14px で3行まで、英語は3行 |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikatsu.Name` | 推定超過 |  | 7 | タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約129px で、タッチの欄を約5px 超える（前の 128px の欄ではぎりぎり）。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約72px で収まる見込み（前の 96px・24px では約96px でぎりぎり） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikatsu.Description` | 推定超過 |  | 75 | 説明の枠 約192×50px・14px で3行まで、英語は4行（enhancement にしても4行） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Keito.Title` | 推定超過 |  | 35（知略）・28（堅牢） | 約194px・14px で末尾を切る、英語は知略で約251px、堅牢で約194px |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Keito.ProgressNext` | 推定超過 |  | 19＋数と秘計の名前 | 約238px・14px で末尾を切る、英語は約243px |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Selection.Hikei.Hint` | 推定超過 | 推定超過（ゲームパッド） | 59（キーボード）・85（ゲームパッド） | 432px・14px で折り返さない、英語はキーボードで約407px、ゲームパッドで約606px、日本語もゲームパッドで約493px |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Selection.Hikei.BadgeMine` | 推定超過 |  | 19（ゲームパッド） | 札の右上 約127px・14px で名前の行に重ねる、ゲームパッドの英語は約129px で名前とも重なる |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Selection.Hikei.PickedBy` | 推定超過 | 推定超過（20字の名前） | 10＋名前 | 約127px・14px、10字の名前で英語は約148px、20字なら日本語でも約202px |  |
| [hud.md](hud.md) | `HikeiNotice.Uchikeshi` | 推定超過 | 推定超過（20字の名前） | 23＋名前 | 下の文 14px で末尾を切る（欄は約294px・667×375 の約263px・560×320 の約210px）、20字の名前で英語は約319px、日本語でも約308px で、3つの幅とも超える（前の見積もりは約317px と約296px） |  |
| [hud.md](hud.md) | `HikeiNotice.Kigengire` | 推定超過（667×375 から） | 推定超過（667×375 から。20字の名前） | 18＋名前 | 下の文 14px で末尾を切る、20字の名前で英語は約277px、日本語は約266px で、約294px では9割を超えるだけだが約263px を超える（前の見積もりの約288px では約294px のぎりぎりにしていた） |  |
| [hud.md](hud.md) | `HikeiNotice.Failure.NoSlot` |  | 推定超過（560×320 だけ） | 25 | 下の文 14px で末尾を切る、英語は約161px、日本語は約238px で約210px を超える（約263px では9割を超えるだけ） |  |
| [hud.md](hud.md) | `HikeiNotice.Failure.NotReady` | 推定超過（560×320 だけ） |  | 32 | 下の文 14px で末尾を切る、英語は約220px で約210px を超える（約263px には収まる）、日本語は約168px |  |
| [hud.md](hud.md) | `HikeiNotice.Failure.LowTaikyu` | 推定超過（560×320 だけ） |  | 32 | 下の文 14px で末尾を切る、英語は約211px で約210px をわずかに超える、日本語は約196px で9割を超える |  |
| [hud.md](hud.md) | `HikeiNotice.Hatsudo` | 推定超過（560×320 だけ） | 推定超過（560×320 だけ。20字の名前） | 13＋名前 | 下の文 14px で末尾を切る、20字の名前で英語は約248px（約263px では9割を超える）、日本語は約210px で欄とほぼ同じ |  |
| [hud.md](hud.md) | `GundanNotice.Fuka.Title` | 推定超過（560×320 だけ） |  | 14＋名前 | 見出し 24px の太字で、欄に入らなければ 14px まで縮める、Enemy Jonin 1 can't respawn は 24px で約361px で、約294px は約19px、約263px は約17px に縮めて収まるが、約210px は 14px でも約211px でわずかに超える、日本語は 24px で約230px（味方将3） |  |
| [hud.md](hud.md) | `GundanNotice.Taihi.Detail` | 推定超過（560×320 だけ） |  | 28＋数 | 下の文 14px で末尾を切る、Awaiting respawn / Reserves 80 で英語は約213px で約210px をわずかに超える、日本語は約155px |  |
| [hud.md](hud.md) | `GundanNotice.Saishutsugeki.Detail` | 推定超過（560×320 だけ） |  | 17＋名前と数 | 下の文 14px で末尾を切る、From Foot of the Pass / Reserves 80 で英語は約245px（約263px では9割を超える）、日本語は約183px |  |
| [hud.md](hud.md) | `GundanNotice.Tettai.Detail` | ぎりぎり（560×320 だけ） |  | 29 | 下の文 14px で末尾を切る、英語は約190px で約210px の9割を超える、日本語は約168px |  |
| [hud.md](hud.md) | `SeiatsuNotice.DetailNi` | 推定超過 | 推定超過（560×320 だけ） | 14＋名前2つ | 下の文 14px で末尾を切る（`557d1a9`）、Captured Foot of the Pass and Fuma Main Camp で英語は約319px で3つの幅とも超え、日本語は峠のふもと・風魔の本陣を制圧したで約224px で約210px を超える |  |
| [hud.md](hud.md) | `SeiatsuNotice.DetailHoka` | 推定超過 | 推定超過（667×375 から） | 22＋名前2つと数 | 下の文 14px で末尾を切る（`557d1a9`）、Captured Foot of the Pass, Fuma Main Camp, and 1 more で英語は約374px で3つの幅とも超え、日本語は峠のふもと・風魔の本陣ほか1か所を制圧したで約288px で約263px を超える（約294px では9割を超えるだけ） |  |
| [hud.md](hud.md) | `SeiatsuNotice.TitleCount` | 推定超過（560×320 だけ） |  | 15＋数 | 見出し 24px の太字で縮めず切らない（`557d1a9`）、Base Captured ×8 で英語は約222px で約210px を超える（約263px には収まる）、日本語は約132px |  |
| [hud.md](hud.md) | `TouchControls.Attack` | 推定超過 |  | 6 | 直径 140px の丸・44px の太字、英語は約158px |  |
| [hud.md](hud.md) | `Hud.Hogo.Kaijo` | 推定超過 |  | 50 | 欄 268px・14px で折り返さない（`b566d68` で 276px から狭めた）、英語は約356px、日本語は約196px |  |
| [hud.md](hud.md) | `Hud.OugiLabel` | 推定超過 |  | 4 | 左下の枠の見出し 28px・14px の太字（`b566d68` で 40px・18px から直した。`b58efe7` の前は 48px）、英語は約33px、日本語は約28px |  |
| [hud.md](hud.md) | `Hud.Gekihasu` | ぎりぎり |  | 3 | タッチの配置の撃破の表示の「撃破」の欄（文字の大きさの2倍＋4px）、20px の太字（欄 44px）で英語は約43px、日本語は約40px、一番小さい倍率（文字 32px・欄 68px）では英語は約69px。`8386c6d` の前は PC も 44px・20px の欄で、`8386c6d` から PC は `Hud.GekihasuTate` |  |
| [hud.md](hud.md) | `Hud.GekihasuTate` | 推定超過 |  | 3 | PC の縦書きの「撃\n破」の箱 幅 24px・高さ 48px・22px の太字（`8386c6d`）、英語は縦に積まずに横書きで約47px で幅を超える（90度回せば高さ 48px にぎりぎり入る見込み）、日本語は1字 22px で幅に、2字で約44px で高さに収まる |  |
| [hud.md](hud.md) | `Hud.HikeiSumi` | 推定超過 |  | 4 | タッチの秘計のボタンの「済」の札（`57790bb`）、幅は文字の大きさ＋12px・太字（縮めない画面は 18px で 30px、667×317 は 25px で 37px、560×240 は 32px で 44px。設計の大きさ）、英語は約48px・約67px・約86px、日本語は1字で文字の大きさちょうど。PC のキーの札（`8386c6d`）は入力の表記と「済」の広いほうの幅で、14px で約35px の Used でも札が広がって入る |  |
| [hud.md](hud.md) | `Input.Hint.*`（操作の案内の行） | 推定超過 |  | 90（キーボード）・64（ゲームパッド） | 左下の枠の幅 460px（PM判断 2026-10-21 11:50。行の欄は 820px）・12px の太字で折り返さない、英語はキーボードで約542px、ゲームパッドで約399px、日本語はキーボードで約518px、ゲームパッドで約381px | 日本語はキーボードで 397px、ゲームパッドで 273px（#182 の Studio の確認、2026-10-21）。英語は未測定 |
| [hud.md](hud.md) | `BattleStatus.Shiki.Mikatagun` | 推定超過（1段案の間だけ） |  | 13 | 1段案（窓口の `SetJokyoIchidan on`）の間だけ、名前の欄は長いほうの日本語の名前の幅ちょうどで、PC は 84px・14px の太字、英語は約93px（約1.11倍）。倍率で縮む画面も同じ比で超える（倍率 0.5 は 24px で欄 144 に約160。設計の大きさ）。既定（切）の2段の形は2段目の欄（PC で 204px）で選ぶので収まる、日本語は欄の幅ちょうど |  |
| [hud.md](hud.md) | `BattleStatus.Shiki.Tekigun` | 推定超過（1段案の間だけ） |  | 12 | 同じ欄（PC は 84px・14px の太字）、英語は約98px（約1.16倍。倍率 0.5 は 24px で欄 144 に約168）、日本語は約70px |  |
| [hud.md](hud.md) | `BattleStatus.ShikiMid.Mikatagun` | 推定超過（1段案の間だけ） |  | 13 | 1段案で「味方の士気」を選ぶ画面（倍率 0.38〜0.42。560x240 は 32px で欄 160、画面で約60px）、英語は約213（画面で約80px）、日本語は欄の幅ちょうど |  |
| [hud.md](hud.md) | `BattleStatus.ShikiMid.Tekigun` | 推定超過（1段案の間だけ） |  | 12 | 同じ欄（560x240 は 32px で欄 160）、英語は約224（画面で約84px）、日本語は約128 |  |
| [hud.md](hud.md) | `Minimap.Shosai.ButaiName.Jonin` | 推定超過 |  | 9＋名前（「◆ 」を含む） | 部隊名 約184px・14px の太字で末尾を切り、札を出す間は約116px（`0051735` の前は約188px と約120px）、頭に「◆ 」が付き（タッチの配置は `b0367d1` から、PC は `35e5a2b` から）、`54b5fc5` からの戦場の名前の Allied Jonin 3 で英語は約169px で、札が無くても9割を超える。日本語は ◆ 味方将3の部隊で約111px で、札を出す間も収まる（`54b5fc5` の前は Test Jonin 1 で英語は約159px、日本語も約140px で札を出す間は超え、日本語の推定超過に数えていた。「◆ 」の無い形では英語は約149px、日本語は約93px） |  |
| [hud.md](hud.md) | `Minimap.Shosai.ButaiName.Fukuhei` | ぎりぎり |  | 13（「◆ 」を含む） | 札を出す間の部隊名 約116px・14px の太字で末尾を切る（`0051735` の前は約120px で、9割に届かなかった）、◆ Ambush Unit で英語は約107px、日本語は約75px。札が無ければ約184px の1行に収まる |  |
| [hud.md](hud.md) | `Minimap.Shosai.ButaiName.Shubi` | 推定超過 | 推定超過（札を出す間） | 11＋名前（「◆ 」を含む） | 部隊名 約184px・14px の太字で末尾を切り、札を出す間は約116px（`0051735` の前は約188px と約120px）、頭に「◆ 」が付き（タッチの配置は `b0367d1` から、PC は `35e5a2b` から）、Foot of the Pass で英語は約204px で札が無くても超え、日本語も約131px で札を出す間は超える（「◆ 」の無い形では約185px と約112px） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.Kosen` | 推定超過 |  | 11＋名前 | 約184px・14px で末尾を切る、相手が Foot of the Pass Garrison で英語は約258px、`54b5fc5` からの Enemy Jonin 1's Unit で約228px（前の Test Jonin 1's Unit は約216px）、日本語は峠のふもとの守備で約165px、敵将1の部隊で約132px（前の試験の上忍1の部隊は約174px で9割を超えた） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.ShingunTo` | 推定超過 |  | 12＋名前 | 約184px・14px で末尾を切る、Foot of the Pass で英語は約207px、日本語は約120px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.Geigeki` | 推定超過 |  | 15＋名前 | 約184px・14px で末尾を切る、相手が `54b5fc5` からの Enemy Jonin 1's Unit で英語は約245px（前の Test Jonin 1's Unit は約232px）、日本語は敵将1の部隊で約129px（前の試験の上忍1の部隊は約171px で9割を超えた） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.IdouTo` | 推定超過 |  | 3＋理由＋名前 | 約184px・14px で末尾を切る、Breaking through → Foot of the Pass で英語は約249px、撤退と突破を出さない今の味方部隊でも Reconnecting → Foot of the Pass で約228px、日本語は再接続 → 峠のふもとで約134px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.BobiAt` | 推定超過 |  | 10＋名前 | 約184px・14px で末尾を切る、Foot of the Pass で英語は約185px で、`0051735` で狭まった1行をわずかに超える（前の約188px の1行ではぎりぎり）、日本語は約126px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Heisu.Kosen` | 推定超過 |  | 29 | 約184px・14px で末尾を切る、兵数 40 で英語は約224px、日本語は約123px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Shiki.Jonin` | 推定超過 | 推定超過 | 29 | 約184px・14px で末尾を切る、士気 100・体力 600/600 で英語は約210px、日本語も約185px で、`0051735` で狭まった1行をわずかに超える（前の約188px の1行では9割を超えるだけ） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Fuda.Gundan.Kikan` | 推定超過 |  | 9 | 詳細の1行目の札 64px・14px の太字で縮めない、英語は約69px、日本語は約28px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Fuda.Gundan.Saihen` | 推定超過 |  | 10 | 札 64px・14px の太字で縮めない、英語は約83px、日本語は約42px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Fuda.Gundan.Bobi` | 推定超過 |  | 9 | 札 64px・14px の太字で縮めない、英語は約74px、日本語は約28px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Fuda.Gundan.Saikimachi` | 推定超過 |  | 9 | 札 64px・14px の太字で縮めない、`ed7399d` で「再起待ち」（Rallying）から「退避中」（Withdrawn）に直した、英語は約69px、日本語は約42px（前の Rallying は約60px でぎりぎり、日本語は約56px） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Heisu.PlainYobi` | ぎりぎり |  | 23 | 約184px・14px で末尾を切る、兵数 40・予備兵 80 で英語は約167px で9割（約166px）をわずかに超える（`0051735` の前の約188px の1行では9割に届かなかった）、日本語は約106px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Heisu.KosenYobi` | 推定超過 |  | 26 | 約184px・14px で末尾を切る、兵数 40・予備兵 80 で英語は約197px（PM判断 2026-10-21 の前の Standby では約189px）、日本語は約137px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Heisu.KosenYobiNashi` | 推定超過 |  | 26 | 約184px・14px で末尾を切る、兵数 40 で英語は約193px、日本語は約158px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Fuda.Gundan.SaihenChudan` | 推定超過 |  | 9 | 札 64px・14px の太字で縮めない、英語は約69px、日本語は約56px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.Saihen` | 推定超過 |  | 14＋名前 | 約184px・14px で末尾を切る、Foot of the Pass で英語は約210px、日本語は峠のふもとで約140px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.SaihenIdou` | 推定超過 |  | 13＋名前 | 約184px・14px で末尾を切る、Foot of the Pass で英語は約211px、日本語は約120px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.ChudanTo` | 推定超過 |  | 3＋理由＋名前 | 約184px・14px で末尾を切る、Base lost → Foot of the Pass で英語は約199px、日本語は拠点喪失 → 峠のふもとで約148px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.ChudanMachi` | ぎりぎり |  | 3＋理由2つ | 約184px・14px、Base lost / no destination で英語は約174px、日本語は拠点喪失・行き先なしで約140px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.ShubiAt` | 推定超過 |  | 12＋名前 | 約184px・14px で末尾を切る、Foot of the Pass で英語は約193px、日本語は峠のふもとで約126px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu` | 推定超過 |  | 19＋理由 | 約184px・14px で末尾を切る（`ed7399d`）、Awaiting respawn (no destination) で英語は約224px、日本語は再出撃待ち（行き先が危険）で約182px で9割を超える |  |
| [hud.md](hud.md) | `Label.Kyoten.Detail.Mikatagun` | 推定超過 |  | 32（耐久 50/50、孤立あり） | 名札の2行目 約154px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約192px（孤立なしは約138px で、約13px に縮めて収まる）、日本語は 14px で約152px。`ead10a9` から固定札には出さない（固定札は `KoteiFuda.*`）。`38641dd` から `ead10a9` の前までの固定札の2行目（約184px）では、英語は孤立したとき 12px でも約192px（孤立なしは 14px で約161px）、省スペース版の固定札（`e3c1abe`。124px）では孤立なしでも 12px で約138px で超えた | 日本語は省スペース版の固定札の2行目で 114px（14px、孤立あり。Studio、2026-10-20。`ead10a9` の前の組み方） |
| [hud.md](hud.md) | `Label.Kyoten.Detail.Tekigun` | 推定超過 |  | 33（耐久 120/120、孤立あり。`d05558b` の前は 50/50 で31） | 名札の2行目 約154px・高さ 18px の欄で 14px から 12px まで縮める、`d05558b` からの伊賀1系の敵軍の 120/120 で、英語は孤立したとき 12px でも約212px、孤立なしも 12px で約157px でわずかに超える（折り返した上の段も同じ）、日本語は 14px で約155px で少し縮めて収まる。`ead10a9` から固定札には出さない（固定札は `KoteiFuda.*`）。`ead10a9` の前の固定札の2行目では、英語は孤立したとき 12px でも約212px（孤立なしは 14px で約184px）、省スペース版では孤立なしでも 12px で約157px で超えた。`d05558b` の前の 50/50 では、英語は孤立したとき約196px、孤立なしは名札で約142px、日本語は約138px |  |
| [hud.md](hud.md) | `KoteiFuda.CompactDetail` | 推定超過 |  | 13＋軍と数 | 省スペース版の固定札の2行目 124px・高さ 16px の欄で、測った幅で 14px から 12px まで縮め、入らなければ欄からはみ出す（`ead10a9`）、英語は 12px で Allied Durability 50/50 が約138px、Enemy Durability 120/120 が約157px で超える（`ead10a9` の前の `Label.Kyoten.Detail.*` の孤立なしの見積もりと同じ）、日本語は 14px で約120〜124px |  |
| [hud.md](hud.md) | `KoteiFuda.Jotai.Koritsu` | 推定超過 |  | 8 | 固定札の1行目の右端の札（`ead10a9`。14px の太字、札の幅は文の幅と左右の余白）、英語の Isolated は約61px（日本語の孤立は約30px）で、名前の欄が通常の形で約105px、省スペース版で約53px に狭まり、名前は 14px まで縮めて末尾を切るので、通常の形は Foot of the Pass（約122px）・Fuma Main Camp（約119px）、省スペース版は Upriver（約53px）のほかの名前の末尾が切れる見込み |  |
| [hud.md](hud.md) | `KoteiFuda.Jotai.Hyoroko` | 推定超過 |  | 7 | 同じ札、英語の Granary は約58px（日本語の兵糧庫は約44px）で、名前の欄は通常の形で約108px、省スペース版で約56px。切れる名前は `KoteiFuda.Jotai.Koritsu` と同じ |  |
| [names.md](names.md) | `Character.Sekishusai.Name` | 推定超過 |  | 10 | 札の名前 約94px・18px、英語は約96px |  |
| [names.md](names.md) | `Senjo.Hyoki.Tekigun.Shuryo` | 推定超過 |  | 15 | 頭上の名札 160px・18px の太字で縮めない（`54b5fc5`。試験の首領の戦場の名前は表記だけ）、英語は Enemy Commander で約166px、日本語は約54px |  |
| [names.md](names.md) | `Senjo.Name` | 推定超過 |  | 1＋表記と名前 | 頭上の名札 160px・18px の太字で縮めない（`54b5fc5`）、英語は Allied Commander Hayate で約232px、日本語は味方首領 ハヤテで約131px。台詞の枠の話者名（PC 約332px・タッチの配置 約264px、18px の太字）には収まる見込み |  |
| [names.md](names.md) | `Senjo.NameBango` | 推定超過 |  | 16（「◆ 」を含めた ◆ Allied Jonin 3） | 部隊を失った上忍のミニマップの詳細の1行目（`54b5fc5`）、札を出す間の名前の欄 約116px・14px の太字で末尾を切る、◆ Allied Jonin 3 で英語は約122px、日本語は ◆ 味方将3で約69px。札が無ければ約184px の1行に収まる。頭上の名札（160px・18px）は Enemy Jonin 1 で約137px で収まる見込み |  |
| [names.md](names.md) | `Ougi.PoisonShuriken.Name` | 推定超過 |  | 15 | 札の詳細 約94px・14px の2行、英語は2行に折れて武器と合わせて3行 |  |
| [names.md](names.md) | `Kyoten.Test.TekiHonjin.Name` | 推定超過 |  | 15 | 省スペース版の固定札の1行目 124px・16px から 14px の太字で、14px でも入らなければ末尾を切る（`ead10a9`）。`dddeaa4` の試験用ステージの Enemy Main Camp は、札が無くても 14px で約128px（余裕 2px を含む）で末尾が切れる見込み、日本語は約44px。通常の固定札（184px・18px）と名札の1行目（約154px・18px から 12px）には縮めて収まる見込み |  |

### 秘計の知らせの並びの幅

PM判断（2026-10-22 11:45）で、秘計の知らせの並び（hud.md の「秘計の知らせ」・「上忍の一時退避と再出撃の知らせ」・「拠点制圧の知らせ」と、札を置けないタッチの画面の撃破の枠）の文を、3つの幅に分けて数え直した。
約294px は PC と並びが狭まらないタッチの画面（設計の 320px の枠から左右の 26px を除いた欄）、約263px は今の配置で狭まる 667×375、約210px は一番狭い 560×320 の欄である（並びの倍率で縮める前の大きさ。`TouchLayout.hikeiNoticeOf`）。
幅は `8ad28c1` の `TouchLayout.compute` を Lune で流して確かめた（640×360 は約251px、560×285 は約255px。560×240〜2600×1100 の横長 81005 通りのうち 3222 通りで狭まる）。
表の数はどれも推定で、実測は無い（英語も日本語も、どの幅でも未実測）。
英語は表示の仕組みが入った後に、日本語は今の画面で、TextBounds と TextFits で測って「見積もり」の表の実測の幅の列に書く。
比は欄の幅に対する見積もりの割合で、100% を超えれば推定超過、90% を超えればぎりぎりである（縮めて収める上忍の軍団の知らせの見出しは、下限の 14px の見積もりで比べた）。
`{user}` は英字20字（14px で約168px）、上忍の名前は Enemy Jonin 1（再出撃の見出しは Allied Jonin 3）と日本語の味方将3、拠点の名前は Foot of the Pass と Fuma Main Camp、予備兵は 80、数は1桁、連続撃破は3桁で数えた。

| ID（仮） | 文字 | 英語の推定 | 英語の比（約294・約263・約210） | 日本語の推定 | 日本語の比（約294・約263・約210） |
|---|---|---|---|---|---|
| `HikeiNotice.Failure.NoSlot` | 14px | 約161px | 55%・61%・77% | 約238px | 81%・91%・113% |
| `HikeiNotice.Failure.Used` | 14px | 約178px | 60%・68%・85% | 約154px | 52%・59%・73% |
| `HikeiNotice.Failure.NotBattle` | 14px | 約169px | 58%・64%・81% | 約126px | 43%・48%・60% |
| `HikeiNotice.Failure.Down` | 14px | 約140px | 48%・53%・67% | 約168px | 57%・64%・80% |
| `HikeiNotice.Failure.NotReady` | 14px | 約220px | 75%・84%・105% | 約168px | 57%・64%・80% |
| `HikeiNotice.Failure.NoTarget` | 14px | 約111px | 38%・42%・53% | 約154px | 52%・59%・73% |
| `HikeiNotice.Failure.AlreadyActive` | 14px | 約111px | 38%・42%・53% | 約154px | 52%・59%・73% |
| `HikeiNotice.Failure.LowTaikyu` | 14px | 約211px | 72%・80%・101% | 約196px | 67%・75%・93% |
| `HikeiNotice.Failure.NoYobihei` | 14px | 約119px | 40%・45%・57% | 約112px | 38%・43%・53% |
| `HikeiNotice.TitleFallback`（見出し） | 24px の太字 | 約119px | 40%・45%・57% | 約48px | 16%・18%・23% |
| `Hikei.*.Name`（見出し。hikei-tokugi.md） | 24px の太字 | 約145px（一番長い Demon Form） | 49%・55%・69% | 約72px（3字） | 24%・27%・34% |
| `HikeiNotice.Hatsudo` | 14px | 約248px | 84%・94%・118% | 約210px | 71%・80%・100% |
| `HikeiNotice.Uchikeshi` | 14px | 約319px | 109%・122%・152% | 約308px | 105%・117%・147% |
| `HikeiNotice.Kigengire` | 14px | 約277px | 94%・106%・132% | 約266px | 90%・101%・127% |
| `HikeiNotice.DetailFallback` | 14px | 約64px | 22%・25%・31% | 約70px | 24%・27%・33% |
| `GundanNotice.Taihi.Title`（見出し） | 24px から 14px の太字 | 約292px（14px で約170px） | 58%・65%・81% | 約206px（14px で約121px） | 41%・46%・58% |
| `GundanNotice.Saishutsugeki.Title`（見出し） | 24px から 14px の太字 | 約315px（14px で約184px） | 62%・70%・88% | 約182px（14px で約107px） | 36%・41%・51% |
| `GundanNotice.Fuka.Title`（見出し） | 24px から 14px の太字 | 約361px（14px で約211px） | 72%・80%・100% | 約230px（14px で約135px） | 46%・51%・64% |
| `GundanNotice.Tettai.Title`（見出し） | 24px から 14px の太字 | 約299px（14px で約175px） | 59%・66%・83% | 約158px（14px で約93px） | 32%・35%・44% |
| `GundanNotice.Taihi.Detail` | 14px | 約213px | 72%・81%・101% | 約155px | 53%・59%・74% |
| `GundanNotice.Saishutsugeki.Detail` | 14px | 約245px | 83%・93%・117% | 約183px | 62%・70%・87% |
| `GundanNotice.Saishutsugeki.DetailNoSaki` | 14px | 約85px | 29%・33%・41% | 約63px | 21%・24%・30% |
| `GundanNotice.Fuka.Detail` | 14px | 約81px | 28%・31%・39% | 約70px | 24%・27%・33% |
| `GundanNotice.Tettai.Detail` | 14px | 約190px | 65%・72%・91% | 約168px | 57%・64%・80% |
| `SeiatsuNotice.Title`（見出し） | 24px の太字 | 約183px | 62%・70%・87% | 約96px | 33%・37%・46% |
| `SeiatsuNotice.TitleCount`（見出し） | 24px の太字 | 約222px | 75%・84%・106% | 約132px | 45%・50%・63% |
| `SeiatsuNotice.Detail` | 14px | 約176px | 60%・67%・84% | 約140px | 48%・53%・67% |
| `SeiatsuNotice.DetailNi` | 14px | 約319px | 109%・122%・152% | 約224px | 76%・85%・107% |
| `SeiatsuNotice.DetailHoka` | 14px | 約374px | 127%・142%・178% | 約288px | 98%・110%・138% |
| `Hud.Gekiha.Renzoku`（撃破の枠。見出しと3桁の数） | 14px と 28px の太字 | 約135px | 46%・51%・64% | 約119px | 40%・45%・57% |
| `Hud.Gekiha.Fushime`（撃破の枠。1500 KOs） | 20px の太字 | 約101px | 34%・38%・48% | 約92px | 31%・35%・44% |
| `Hud.Gekiha.FushimeSen`（撃破の枠。10000 KOs と一万二千人撃破） | 20px の太字 | 約114px | 39%・43%・54% | 約140px | 48%・53%・67% |

前の見積もりと値が違うのは、名前の幅をそろえた `HikeiNotice.Uchikeshi`（約317px・日本語の約296px から）と `HikeiNotice.Kigengire`（約288px から）だけである。
そのほかの前からある値（約213px・約245px・約176px・約319px・約374px・約183px・約222px・約292px・約315px・約361px・約299px・約135px）は、同じ決まりの計算で同じ値が出ることを確かめた。
上忍の軍団の知らせの日本語の見出しは、一番長い味方将3で数えた（`GundanNotice.Fuka.Title` の前の約206px は敵将1で数えていたので、約230px に直した）。

### 狭まる幅の短い訳と2行の案

PM判断（2026-10-22 13:45）で、知らせの並びで新しく増えた幅課題を、短い訳と最大2行の文書案で先に整理した。
意味（誰が・何が・どうなったか）を落とさない2行の案を先に比べ、操作やほかの通知に被るときだけ配置を見直す。
英語に合わせて日本語の HUD を広げることと、並び全体を縮めることはしない。
比べたのは、PM判断（2026-10-22 11:45）の数え直しで約263px か約210px を超える見込みになった英語の12行（前から3つの幅とも超える3行を含む）と、日本語の推定超過の6行である。
仮案は文書の上の案で、英訳案の列は変えていない（採るかは英語の表示を入れる段階で決める）。
数はどれも推定で、実測は無い。

数え方は上の「秘計の知らせの並びの幅」と同じで、次を足した。

- 短い訳は、1行（下の文は 14px、見出しは 24px の太字）で3つの幅に入るかを数えた
- 2行は、下の文を 14px の2行にして数えた。英語は空白の位置で折り返す形（`TextWrapped` に任せた形）で数え、名前の途中や Reserves と数の間で分かれる行は、分かれ目を決めた形（訳文に改行の位置を書く）でも数えた
- 見出し（上忍の軍団の知らせと拠点制圧の知らせ）は 26px の1行の欄なので、2行にしない（14px の2行で約28px になり、欄を超える）
- `{user}` は20字（約168px）で数え、敵首領（Enemy Commander、約120px）と敵将1（Enemy Jonin 1、約99px）の形も添えた

| ID（仮） | 今の英訳案 | 短い訳 | 2行 | 意味 | 仮案 |
|---|---|---|---|---|---|
| `HikeiNotice.Failure.NotReady` | 約220px。約210px だけ超える | Not ready yet（約90px で3つの幅に入る） | 約210px で This stratagem can't be used と yet（195・21px）。yet だけが2行目に残る | 短い訳でも、何がは見出しの秘計の名前で読め、まだ使えないことを残す | 短い訳 |
| `HikeiNotice.Failure.LowTaikyu` | 約211px。約210px だけ超える（1px） | Base durability too low（約153px で3つの幅に入る） | 約210px で The base's durability is too と low（186・21px）。low だけが2行目に残る | 短い訳も、拠点の耐久が足りないことを残す | 短い訳 |
| `HikeiNotice.Hatsudo` | 20字の名前で約248px。約210px だけ超える（約263px は 94%）。敵首領は約200px で1行 | {user} used it（約218px で約210px をまだ超え、2行目に it だけが残る） | 約210px で {user} と activated it（168・76px） | 誰が（名前）と発動を2行でも残す。何がは見出しの秘計の名前 | 2行（約210px で長い名前のときだけ） |
| `HikeiNotice.Uchikeshi` | 20字の名前で約319px で3つの幅とも超える。敵首領は約272px で約263px から超える | was を省いた {user}'s effect dispelled（約290px。20字の名前は約294px の 99% で1行、約263px から超える。敵首領は約242px で約263px に入る）。canceled も約290px で同じ | 今の訳は約294px・約263px で {user}'s effect was と dispelled（252・63px）、約210px で {user}'s と effect was dispelled（181・134px）。was を省くと約263px で {user}'s effect と dispelled（223・63px）、約210px で {user}'s と effect dispelled（181・105px） | 誰が・効果・打ち消されたを2行でも残す | 短い訳（was を省く）と2行（長い名前のときだけ） |
| `HikeiNotice.Kigengire` | 20字の名前で約277px。約263px から超える。敵首領は約230px で約210px だけ超える | wore off を ended にする（約269px で約263px をまだ超える。敵首領は約221px） | 今の訳は約263px で {user}'s effect wore と off で、off だけが2行目に残る。ended なら約263px で {user}'s effect と ended（223・42px）、約210px で {user}'s と effect ended（181・84px） | 誰が・効果・切れたを2行でも残す。wore off を2行に分けない | 短い訳（ended）と2行（長い名前のときだけ） |
| `GundanNotice.Fuka.Title`（見出し） | 14px まで縮めて、Enemy Jonin 1 can't respawn が約211px。約210px だけ超える（1px） | {name}: no respawn（14px で約197px で、約210px の 94%。約294px と約263px は約20px と約18px に縮めて入る） | 見出しは2行にしない | 短い訳も、誰がと再出撃できないことを残す。理由は下の文の No reserves で読める | 短い訳 |
| `GundanNotice.Taihi.Detail` | 約213px。約210px だけ超える（3px） | 無し（下の「対処案」のとおり） | 自動の折り返しでは Awaiting respawn / Reserves と 80 に分かれ、数だけが2行目に残る。区切りの「/」の後ろで分けると Awaiting respawn / と Reserves 80（123・85px） | 「/」の後ろで分ければ、再出撃待ちと予備兵の数を残す | 2行（「/」の後ろで分ける。約210px のときだけ） |
| `GundanNotice.Saishutsugeki.Detail` | 約245px。約210px だけ超える（約263px は 93%） | 無し | 約210px で From Foot of the Pass / と Reserves 80（155・85px。自動の折り返しでも「/」の後ろで分かれる） | 出た拠点と予備兵の数を残す | 2行（約210px で長い拠点の名前のときだけ） |
| `GundanNotice.Tettai.Detail` | 約190px。約210px のぎりぎり（91%） | Can't respawn (no troops)（約169px、約210px の 81%） | 要らない | 短い訳も、再出撃できないことと兵が尽きた理由を残す | 短い訳 |
| `SeiatsuNotice.TitleCount`（見出し） | 24px の太字で縮めず切らない。×8 で約222px で、約210px だけ超える | Captured ×{count}（約150px で3つの幅に入る） | 見出しは2行にしない（自動の折り返しなら ×8 だけが2行目に残る） | 拠点の語は下の文の名前で読める。まとめた数は残す | 短い訳 |
| `SeiatsuNotice.DetailNi` | 約319px。3つの幅とも超える | 無し（名前を1か所にして残りを数で書くと、2か所目の名前が抜ける） | 自動の折り返しでは、約294px・約263px で Fuma Main Camp の途中で分かれる。名前と名前の境目で分けると Captured Foot of the Pass と and Fuma Main Camp（176・139px）で、3つの幅に入る | 境目で分ければ、2つの名前と制圧を残す | 2行（名前と名前の境目で分ける） |
| `SeiatsuNotice.DetailHoka` | 約374px。3つの幅とも超える | 無し（and を省いても約315px） | 1つ目の名前の後ろで分けると Captured Foot of the Pass, と Fuma Main Camp, and 1 more（181・189px。2行目は約210px の 90%）で、3つの幅に入る。自動の折り返しでは、約294px・約263px で Fuma Main Camp の途中で分かれる | 2つの名前・残りの数・制圧を残す | 2行（1つ目の名前の後ろで分ける） |

仮案は、短い訳が5行（`HikeiNotice.Failure.NotReady`・`HikeiNotice.Failure.LowTaikyu`・`GundanNotice.Fuka.Title`・`GundanNotice.Tettai.Detail`・`SeiatsuNotice.TitleCount`）、短い訳と2行が2行（`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`）、2行が5行である。
短い訳は、どれも意味を落とさずに3つの幅で1行に入るものだけを採った（見出しの `GundanNotice.Fuka.Title` と `SeiatsuNotice.TitleCount` は2行にせず、短い訳にした）。
`HikeiNotice.Hatsudo` の used it、`HikeiNotice.Uchikeshi` の canceled、名前を1か所にする拠点制圧の文は、2行目に1語だけが残るか、意味（名前）が抜けるので採らなかった。
仮案のまま英語を出すと、2行になるのは次の行である（推定）。

| 幅 | 2行になる行 |
|---|---|
| 約294px（PC と並びが狭まらない画面） | `SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（いつも） |
| 約263px（667×375） | `SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（いつも）、`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`（20字に近い名前のとき） |
| 約210px（560×320） | 上の4行（`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire` は敵首領でも2行）と、`HikeiNotice.Hatsudo`（長い名前のとき）・`GundanNotice.Taihi.Detail`（予備兵が2桁から）・`GundanNotice.Saishutsugeki.Detail`（長い拠点の名前のとき） |

2行の知らせは、下の文の欄（20px）が 14px の2行で約28px になり、知らせ（56px）が約8px 高くなる（行の高さを文字の大きさと同じとみた推定）。
高くなった知らせが下の部品に被るかを、`8ad28c1` の `TouchLayout.compute` と `TouchLayout.pcScreensOf` を Lune で流して数えた（推定。`0697f7a` まで `TouchLayout.luau` は変わっていない）。

| 画面 | 知らせの下 | 約8px 高くしたとき（推定） |
|---|---|---|
| PC | 4件まで積み（`UIListLayout`）、高い知らせは下の知らせを押し下げる | 知らせどうしは重ならない。1280×720 は並びの下に約198px あき、4件とも2行でも約32px 伸びるだけ |
| タッチの配置 | 知らせは1件だけ出す。横長の 81005 通りのうち 72876 通り（狭まる 3222 通りのうち 2800 通り）は、並びのすぐ下に部隊の詳細（ごく一部は固定札か台詞）がある。知らせ1件の下には、部品の間の Gap のほかに知らせどうしの間（6px）だけの空きがある | Gap を約2px 割るが、重ならない。約11〜18px 高くすると接する（どれも縮める前の知らせの大きさ）。560×320 は詳細を出さず、台詞までは Gap のほかに約42px あく |
| 並びに2行の分を取る配置（参考） | 知らせ1件をいつも 64px で取り、詳細を下げる | 81005 通りのうち 116 通りで詳細を出せなくなり、121 通りで固定札の置き場所が変わる（103 通りは省スペース版になる） |

仮案は、配置を変えず、1行で入らないときだけ2行にする形である。
2行の知らせは操作のボタンにもほかの知らせにも被らない見込みで、部隊の詳細との間だけが Gap より約2px 狭まる（推定）。
並びに2行の分をいつも取ると詳細と固定札の置き場所が変わるので、被らない見込みのうちは取らない。
英語を出すときに、2行の知らせの高さと下の部品との間を測り、接するか、操作やほかの通知に被るなら配置を見直す（PM判断の見直しの条件）。
2行の分かれ目は、自動の折り返しでは名前の途中や Reserves と数の間で分かれる行があるので、訳文に分かれ目を書く形（2行の形を別の Key にするか、改行の印を訳文に入れる）を比べる。

日本語の推定超過の6行（`HikeiNotice.Failure.NoSlot`・`HikeiNotice.Hatsudo`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`）も、同じ2行で収まる見込みである（推定）。
日本語の文は変えない。
日本語は空白が無いので、自動の折り返しでは字の境目で分かれ、「{user}が発」と「動」、「その番号の秘計は持ち込んでい」と「ません」のように言葉の途中で分かれる見込みである。
2行にするなら、名前の後ろ（「{user}の」と「効果が切れた」）や区切りの「・」の後ろ（「峠のふもと・」と「風魔の本陣を制圧した」、84・140px）で分ける。
日本語の見積もりは測った幅より長めに出るので、今の画面で TextBounds と TextFits を測ってから決める。

### 固定札の英語の優先順

PM判断（2026-10-22 13:45）で、中にいる拠点の固定札（`ead10a9`）は、拠点の名前・軍・状態の札（孤立・兵糧庫）・耐久の数とゲージを優先し、長い見出しを先に短くすることにした。
名前の末尾の省略は許し、孤立・兵糧庫の札と耐久の数を黙って消す案は採らない。
英語の見積もりは、`KoteiFuda.kumiOf` に見積もりの幅（太字の英字は 1.075 倍）とクライアントの余裕 2px を渡し、伊賀1の8つの拠点の名前・両軍・耐久の上限（30・50・80・120）・札の有無で Lune で流した（推定。実測は無い。`0697f7a` まで `KoteiFuda.luau` は変わっていない。試験用ステージの5つの名前でも流した）。
この節の幅は、余裕の 2px を含む。

| 部分 | 今の英訳案の見込み | 仮案 |
|---|---|---|
| 拠点の名前（1行目） | 札が無ければ、どの名前も切れない。Isolated・Granary の札が出ると、通常の形は Foot of the Pass と Fuma Main Camp の末尾が切れ（Foot of the …・Fuma Main …）、省スペース版はほとんどの名前が頭の3〜5字になる（Foot…・Fron…・Bam… など。Granary の札のときの Upriver は切れない） | 末尾の省略を許す（14px より小さくしない）。伊賀1の8つの名前の頭はどれも違い、省スペース版でも見分けられる見込み（推定。`dddeaa4` の試験用ステージの5つも、Allie…・Ene… などで同じステージの中では違う）。札を名前の行から外す配置の直しは先にしない |
| 軍（2行目の `{gun}`） | Allied・Enemy で残る | 今のまま |
| 状態の札（1行目の右端） | Isolated（約61px）・Granary（約58px）は省かれない。名前の欄は通常の形で約105〜108px、省スペース版で約53〜56px で、札を省く下限（`KoteiFuda.NAME_MIN` の 28px）より広い | 今の訳のまま、消さない。Depot（約44px）なら省スペース版の名前の欄は約69px になるが、秘計の兵糧庫の名前の短い訳と合わせて決める（今は採らない） |
| 耐久の数（通常の形の右端と、省スペース版の文の末尾） | 通常の形は残るが、伊賀1系の敵軍の 120/120 は 13px に縮む。省スペース版は 12px でも Allied Durability 50/50 が約140px、Enemy Durability 120/120 が約159px で 124px の欄を超え、数が欄の外へはみ出す見込み | 見出しを短くして、どちらの形も 14px で残す |
| 耐久のゲージ（通常の形） | どの拠点でも出ない見込み（見出しと数の間が 40px に足りない） | 見出しを短くすると約58〜80px で出る見込み。推定だけなので、ゲージが消える見込みは未解決として残す |
| 2行目の見出し（`{gun} Durability`） | Allied Durability 約118px・Enemy Durability 約122px（日本語の味方軍 耐久 約77px・敵軍 耐久 約63px より長い） | 英語では Durability を省き、`{gun}` だけにする（下の比較） |

| 見出しの案 | 通常の形の2行目 | 省スペース版の2行目 | 意味 | 扱い |
|---|---|---|---|---|
| `{gun} Durability`（今の英訳案） | ゲージが出ない。120/120 は 13px | 12px でも約140〜159px で欄を超える | 軍・耐久の語・数を書くが、ゲージが出ず、省スペース版は数がはみ出す | 比べる元 |
| `{gun}`（Allied・Enemy） | 見出しは約44〜49px で、ゲージは約58〜80px で出る。120/120 も 14px | 14px で Allied 50/50 が約89px、Enemy 120/120 が約112px で入る | 軍・数・ゲージを残す。耐久の語は省き、ゲージと数で読ませる（ワールドの名札の2行目 `Label.Kyoten.Detail.*` には Durability が残る） | 仮案 |
| `{gun} Dur.` | Allied Dur. 50/50 はゲージが出るが、Enemy Dur. 120/120 は約25px で出ない | — | 略は自然でない（`Senjo.Name` で Cmdr. を採らなかったのと同じ） | 採らない |
| `{gun} HP` | Allied HP 50/50 はゲージが出るが、Enemy HP 120/120 は約32px で出ない | — | glossary.md で耐久をキャラクターの体力（HP）と分けている | 採らない |
| Durability だけ | 50/50 はゲージが出るが、120/120 は約35px で出ない | — | 軍が左端の帯の色だけになり、軍を文で残す優先順に反する | 採らない |

仮案は、英語の固定札の2行目の見出しを `{gun}` だけにする形である（通常の形は `KoteiFuda.Taikyu`、省スペース版は `KoteiFuda.CompactDetail` の英語を `{gun} {taikyu}/{taikyuMax}` にする）。
Key と日本語の文は変えない。
PM判断（2026-10-19 09:45）で名札の2行目に残した耐久と上限は、固定札でも数（`{taikyu}/{taikyuMax}`）で残る。
耐久の語を省いた形で、数とゲージを拠点の耐久と読めるかは確かめていない。
読み違えるなら（PM判断の見直しの条件の、状態を取り違える場合）、ほかの見出しの形と配置を比べ直す。
英語でゲージが消える見込みは、PM判断のとおり未解決として残す（仮案で出るのは推定だけ）。
今の作りは、名前の欄が 28px より狭くなると、後ろの状態の札から省く（`KoteiFuda.kumiOf`）。
英語の今の訳では起きない見込みだが（推定）、札を黙って消す形になるので、起きる長さの訳にはしない。

### 対処案

PM判断（2026-10-18）の順に、1 自然な短い訳、2 折り返し・余白・可変幅、3 文字の縮小を並べた。
名札の2行目も、PM判断（2026-10-19 09:45）で、短い訳、次に折り返しか高さの順に比べることにした。
12px 未満への縮小と、全部の名札を一律に広げることは先にしない。
孤立したときの拠点の2行目は、PM判断（2026-10-19 10時）で、短い訳の次の段の折り返しを仮採用した。
PM判断（2026-10-21 11:50）で、ガードの Guard と紛れる Guarding（`Minimap.Shosai.Jotai.BobiAt`）、伏兵部隊の用語を替える Ambushers（`Minimap.Shosai.ButaiName.Fukuhei`）、予備兵の区切りを替える「, 」（`Minimap.Shosai.Heisu.PlainYobi`）は今は採らず、今の用語と形のままにした。
表の1の列には「不採用（10/21 11:50 の PM判断）」として残し、3か所の見込みは短い訳から折り返しなどに替えた。
直しが要るときは、行き先など変わる部分の折り返し（末尾で切るか、行を分ける）を先に検討する。
英語の操作の案内の行は、同じ判断で、実描画で左下の枠に収まらなければ操作の単位で2行に折り返す（仮の方針）。文字を縮めず、操作を消さない。
見込みは、推定の幅に収まる最初の段である（短い訳・折り返しなど・縮小）。
短い訳の見積もりは、今の見積もりに、同じ決まりで数えた幅の比を掛けた推定である。
縮小の列は、今の見積もりで幅に収まる文字の大きさである。
知らせの並びの12行と固定札の3行は、PM判断（2026-10-22 13:45）の順で比べた仮案が上の「狭まる幅の短い訳と2行の案」と「固定札の英語の優先順」にあり、下の表の1・2の列には要点だけを足した。

| ID（仮） | 見込み | 1 自然な短い訳 | 2 折り返し・余白・可変幅 | 3 文字の縮小 |
|---|---|---|---|---|
| `Selection.Header` | 折り返しなど | Get Ready（約144px で、まだ9割を超える。出撃の語が抜ける） | ゲームパッドの案内を見出しの下の行に移すか、案内の枠を中身の幅にする | 16px まで要り、見出しには小さい |
| `Selection.Hint.ShutsugekiHe` | 短い訳 | To Deploy にし、並ぶ決定（`Selection.Hint.Kettei`）を OK にする（3つで約224px） | 案内の枠を中身の幅にする | 12px |
| `Selection.Stage.HintMember` | 折り返しなど | chooses を picks にする（約398px で、まだ9割を超える） | 2行まで折り返すか、長い名前を末尾で切る（日本語の約431px にも効く） | 今の見積もりでは要らない |
| `Selection.Character.PickedBy` | 折り返しなど | 無し（名前だけで約153px あり、訳を縮めても収まらない） | 名前を末尾で切るか、名前を2行目に置く（日本語の約202px にも効く） | 5px まで要り、使えない |
| `Selection.Shutsugeki.LeaderMark` | 折り返しなど | 無し（(Leader) に自然な短い語が無い） | 長い名前を末尾で切るか、メンバーの欄を広げる（日本語の約296px にも効く） | 13px |
| `Reject.StageNotReady.WithShiken` | 短い訳 | This stage isn't ready yet. Try the test stage under "For Dev Testing" below（2行） | 下の文を3行にする | 14px で2行 |
| `Hikei.Fukuhei.Description` | 折り返しなど | Hide allies at your feet for {seconds}s. They ambush enemy units and lower morale（4行で、まだ3行を超える） | 秘計の札を説明5行分の高さ（約118px）にする | 10px まで要り、読みにくい |
| `Hikei.Rakuseki.Name` | 折り返しなど | 無し（Rocks は HUD で約55px、タッチで約97px で収まるが、名前として弱い） | タッチのボタンの左右の余白を詰めるか、幅を広げる（約134px が要る。HUD は `8386c6d` から 18px の2段で約76px で収まる。前は約101px が要った） | タッチだけ 29px（`624e5ac` の前は 30px。`8386c6d` の前は HUD も 22px） |
| `Hikei.Rakuseki.Description` | 折り返しなど | Rocks cut enemy supply at a Rockfall point until the battle ends ({seconds}s on the only road)（4行で、まだ3行を超える。`887fc28` の前の説明は、短い訳の Block a set road with rocks, cutting the enemy supply line for {seconds}s で3行に入った） | 秘計の札を説明5行分の高さにする（日本語の3行ちょうどにも余裕ができる） | 10px まで要り、読みにくい（`887fc28` の前は 12px） |
| `Hikei.Daikakei.Name` | 短い訳 | Blaze（HUD の 18px で約50px とタッチで約88px）、Inferno（約69px と約122px で、タッチはまだ9割を超える） | 枚とボタンを広げる（HUD は約99px、タッチは約175px が要る。`8386c6d` の前の HUD は約132px） | 17px と 22px（`624e5ac` の前のタッチは 23px。HUD は `8386c6d` の前の 24px からも 17px） |
| `Hikei.Hyoroko.Name` | 短い訳 | Depot（HUD の 18px で約54px とタッチで約97px）、ミニマップの字 G と戦場の札も変わる | タッチのボタンの左右の余白を詰める（約134px が要る。HUD は `8386c6d` から 18px の2段で約75px で収まる。前は約100px が要った） | タッチだけ 29px（`624e5ac` の前は 30px。`8386c6d` の前は HUD も 23px） |
| `Hikei.Hyoroko.Description` | 短い訳 | Rebuild the allied base you're in so it won't be isolated even if cut off（3行） | 秘計の札を説明5行分の高さにする | 12px |
| `Hikei.Bakuhawana.Name` | 短い訳 | Mine（HUD の 18px で約39px とタッチで約69px）か Bomb（約44px と約78px） | 枚とボタンを広げる（HUD は約99px、タッチは約175px が要る。`8386c6d` の前の HUD は約132px） | 17px と 22px（`624e5ac` の前のタッチは 23px。HUD は `8386c6d` の前の 24px からも 17px） |
| `Hikei.Bakuhawana.Description` | 折り返しなど | Trap the allied base you're in. At 1/3 durability it explodes, blasting enemies inside（4行で、まだ3行を超える） | 秘計の札を説明5行分の高さにする（日本語の4行にも効く） | 10px まで要り、読みにくい |
| `Hikei.Kishinka.Name` | 短い訳 | Fury（HUD の 18px で約46px とタッチで約81px）か Demon（約57px と約101px） | 枚とボタンを広げる（HUD は約108px、タッチは約192px が要る。`8386c6d` の前の HUD は約144px） | 16px と 20px（`624e5ac` の前のタッチは 21px。HUD は `8386c6d` の前の 24px からも 16px） |
| `Hikei.Kishinka.Description` | 短い訳 | For {seconds}s, raise your Attack and Defense and stop flinching（3行で、3行目が短くなる） | 秘計の札を説明5行分の高さにする | 今の見積もりでは要らない |
| `Hikei.Daikatsu.Name` | 短い訳 | Shout（HUD の 18px で約55px とタッチで約98px） | タッチのボタンの左右の余白を詰める（約129px が要る） | タッチだけ 30px（`624e5ac` の前は 31px） |
| `Hikei.Daikatsu.Description` | 折り返しなど | Cancel enemy enhancement stratagems. Nearby enemies are Shaken for {seconds}s（4行。強化の秘計の語を残すと3行に入らない） | 秘計の札を説明5行分の高さにする | 12px |
| `Keito.Title` | 短い訳 | {keito} (from {source}) にし、`Keito.Chiryaku.Source` を captures にする（知略で約169px、堅牢で約161px） | 見出しの左右の割り振り（45%・55%）を中身の幅にする | 10px |
| `Keito.ProgressNext` | 短い訳 | more を省く（{remaining} to {hikei}、約38px 減って約205px） | 見出しの左右の割り振りを中身の幅にする | 13px |
| `Selection.Hikei.Hint` | 折り返しなど | ゲームパッドの表記を D-Pad Left/Up/Right にまとめる（約517px で、まだ超える） | 2行まで折り返す（日本語の約493px も2行に収まる） | 9px まで要り、使えない |
| `Selection.Hikei.BadgeMine` | 短い訳 | #{slot}  {key} にする（約104px）、名前と重なる札の名前（Great Fire・Blast Trap・Demon Form、約101〜106px）は秘計の名前の短い訳で解ける | 印を名前の下の行に移す | 13px |
| `Selection.Hikei.PickedBy` | 折り返しなど | 無し（名前で幅を超える） | 名前を末尾で切るか、2行にする（日本語の約202px にも効く） | 8px まで要り、使えない |
| `HikeiNotice.Uchikeshi` | 折り返しなど | was dispelled を canceled にする（約290px で、約294px では9割を超え、約263px と約210px は超える）。was を省いた {user}'s effect dispelled も約290px で同じ | 1行で入らないときだけ2行に折り返す（PM判断 2026-10-22 13:45 で先に比べる形。20字の名前でも3つの幅に2行で入る）。ほかに、名前だけを末尾で切る（今は文の末尾が切れ、打ち消されたことが読めない。日本語の約308px にも効く） | 約294px は 12px、約263px は 11px、約210px は 9px まで要り、狭まる画面では使えない |
| `HikeiNotice.Kigengire` | 折り返しなど | wore off を ended にする（約269px で、約263px をまだわずかに超える） | ended にして、1行で入らないときだけ2行に折り返す（PM判断 2026-10-22 13:45。wore off のままでは off だけが2行目に残る）。ほかに、名前だけを末尾で切る（`HikeiNotice.Uchikeshi` と同じ直し。日本語の約266px にも効く）か、狭まる画面でも並びの幅を保つ（下の「まとめて効く直し」） | 約263px は 13px、約210px は 10px まで要り、タッチの配置では画面で 12px を下回る（約294px では要らない） |
| `HikeiNotice.Failure.NotReady` | 短い訳 | Not ready yet（約90px。見出しが秘計の名前なので、秘計の語を省ける） | 約210px で2行に折り返す（yet だけが2行目に残る）か、狭まる画面でも並びの幅を保つ | 約210px は 13px まで要り、タッチの配置では画面で 12px を下回る |
| `HikeiNotice.Failure.LowTaikyu` | 短い訳 | Base durability too low（約153px） | 約210px で2行に折り返す（low だけが2行目に残る）か、狭まる画面でも並びの幅を保つ | 約210px は 13px まで要り、同じく使えない |
| `HikeiNotice.Hatsudo` | 折り返しなど | activated を used にする（{user} used it で約218px で、約210px をまだ超える） | 約210px で長い名前のときだけ2行に折り返す（{user} と activated it。PM判断 2026-10-22 13:45）。ほかに、名前だけを末尾で切る（`HikeiNotice.Uchikeshi` と同じ直し。日本語の約210px にも効く）か、並びの幅を保つ | 約210px は 11px まで要り、使えない |
| `GundanNotice.Fuka.Title` | 短い訳 | {name}: no respawn（14px で約197px で、約210px の9割を超える） | 見出しは 26px の1行の欄なので2行にしない。狭まる画面でも並びの幅を保つ | 見出しの下限は 14px で、それより縮めるとタッチの配置では画面で 12px を下回る |
| `GundanNotice.Taihi.Detail` | 折り返しなど | 無し（Awaiting を省くと待つ意味が抜け、Respawn pending / Reserves {yobihei} は約217px で長くなる。区切りの「, 」は不採用（10/21 11:50 の PM判断）） | 約210px で区切りの「/」の後ろで2行に分ける（PM判断 2026-10-22 13:45。自動の折り返しでは数だけが2行目に残る）。ほかに、狭まる画面でも並びの幅を保つか、下の文の右の余白（10px）を詰める（約220px の欄で収まる見込み） | 約210px は 13px まで要り、タッチの配置では使えない |
| `GundanNotice.Saishutsugeki.Detail` | 折り返しなど | 無し（From を省いても約210px で、欄とほぼ同じ） | 約210px で2行に折り返す（「/」の後ろで分かれる。PM判断 2026-10-22 13:45）。ほかに、拠点の名前だけを末尾で切る（`Minimap.Shosai.Jotai.ShingunTo` と同じ直し）か、並びの幅を保つ | 約210px は 11px まで要り、使えない |
| `GundanNotice.Tettai.Detail` | 短い訳 | Can't respawn (no troops)（約169px で、約210px の9割に届かない） | 狭まる画面でも並びの幅を保つ | 今の見積もりでは要らない |
| `SeiatsuNotice.DetailNi` | 折り返しなど | 無し（and を & にしても約302px で、まだ超える） | 名前と名前の境目で2行に分ける（176・139px で3つの幅に入る。PM判断 2026-10-22 13:45 で先に比べる形）。ほかに、英語では並べる名前を1か所にして残りを数で書く（`DaiEnshutsu.luau` の SEIATSU_NAMES を言語で替える。Captured Foot of the Pass and 1 more で約252px で、約294px と約263px には収まるが約263px の9割を超え、約210px は超える）か、名前だけを末尾で切る（数は見出しの ×{count} で読める。日本語の約224px にも効く） | 約294px は 12px、約263px は 11px、約210px は 9px まで要り、狭まる画面では使えない |
| `SeiatsuNotice.DetailHoka` | 折り返しなど | 無し（and を省いた Captured {kyoten1}, {kyoten2} +{count} でも約315px） | 1つ目の名前の後ろで2行に分ける（181・189px で3つの幅に入る。PM判断 2026-10-22 13:45）。ほかは `SeiatsuNotice.DetailNi` と同じ（名前を1か所にすると Captured Foot of the Pass and 2 more で約252px。名前だけを末尾で切る形は日本語の約288px にも効く） | 約294px でも 11px まで要り、読みにくい（約263px は 9px、約210px は 7px） |
| `SeiatsuNotice.TitleCount` | 短い訳 | Captured ×{count}（約150px。拠点の語は下の文の名前で読める） | 見出しは 26px の1行の欄なので2行にしない。見出しを上忍の軍団の知らせと同じく、欄に入らなければ縮める（約210px は約22px で収まる）か、並びの幅を保つ | 約210px は 22px |
| `TouchControls.Attack` | 縮小 | 無し（Atk・Hit は自然でない） | 丸のボタンは折り返せない。ボタンを大きくすると親指で押す配置が変わる | 36px（約129px） |
| `Hud.Hogo.Kaijo` | 折り返しなど | Attacking, Ougi, or a stratagem ends it（約272px で、`b566d68` で狭まった 268px の欄をわずかに超える。前の 276px の欄では9割を超えるぎりぎりで収まった） | 2行まで折り返し、表示の枠を高くする（46px から約60px） | 10px |
| `Hud.OugiLabel` | 折り返しなど | 無し（Ougi は仮採用の用語で、短い語が無い） | 見出しの欄をゲージの左端まで（約36px）広げる（`b58efe7` の前の 48px の欄では、18px でも収まっていた） | 11px（約26px） |
| `Hud.Gekihasu` | 折り返しなど | 無し（KOs は仮採用の用語で、短い語が無い） | タッチの配置の「撃破」の欄を中身の幅にする（数字との間は 8px ある。`8386c6d` の前は PC も同じ直し） | タッチの配置の一番小さい倍率だけ 31px |
| `Hud.GekihasuTate` | 折り返しなど | 無し（KOs は仮採用の用語で、短い語が無い） | 英語では縦書きにせず、PC も横書きの「撃破」の欄を中身の幅にして数字の右か下に置く（数字の箱が約23px 狭まる）か、文字を90度回して縦の箱に入れる（約47px で高さ 48px にぎりぎり） | 11px まで要り、読みにくい |
| `Hud.HikeiSumi` | 折り返しなど | 無し（Used より短い自然な語が無い。チェックの印のような記号は、斜線と減彩の印と重なる） | タッチの「済」の札の幅を、PC のキーの札（`HikeiMai.keyWidthOf`）と同じく文の幅の見積もりで決める（32px でも約86px＋12px で、ボタンの内側 124px に収まる見込み） | 11px まで要り、縮めた画面では読める下限を下回る |
| `Input.Hint.*`（操作の案内の行） | 折り返しなど | 無し（操作の名前とボタン表記を縮めず、操作も消さない。PM判断 2026-10-21 11:50） | 実描画で左下の枠（460px）に収まらなければ、操作の単位（「ボタン表記 操作の名前」の組）で2行に折り返す（PM判断 2026-10-21 11:50 の仮方針）。前の2つと後ろの3つに分けると約315px と約215px、前の3つと後ろの2つに分けると約395px と約135px で、どちらも収まる見込み（推定）。2行のときの保護の表示・台詞・固定札との重なりは、英語の表示の仕組みが入った後に測る | 10px まで要り、使わない（文字を縮めない。PM判断 2026-10-21 11:50） |
| `BattleStatus.Shiki.Mikatagun` | 折り返しなど | 無し（`BattleStatus.ShikiMid.*` と同じく Allied より短い自然な形が無く、Morale だけにすると `BattleStatus.ShikiShort` と同じになる） | 1段案の名前の欄を英語の文の見積もりで決める（英語の文を `BattleStatus.textWidth` に渡す。入らない画面では短い書き方に替わる） | PC だけ 12px（約80px）。倍率で縮む画面は読める下限を下回るので使えない |
| `BattleStatus.Shiki.Tekigun` | 折り返しなど | 無し（`BattleStatus.Shiki.Mikatagun` と同じ） | `BattleStatus.Shiki.Mikatagun` と同じ | PC だけ 12px（約84px）。倍率で縮む画面は使えない |
| `BattleStatus.ShikiMid.Mikatagun` | 折り返しなど | 無し（`BattleStatus.Shiki.Mikatagun` と同じ） | `BattleStatus.Shiki.Mikatagun` と同じ | 24（設計の大きさ。560x240 の画面で約9px）まで要り、使えない |
| `BattleStatus.ShikiMid.Tekigun` | 折り返しなど | 無し（`BattleStatus.Shiki.Mikatagun` と同じ） | `BattleStatus.Shiki.Mikatagun` と同じ | 22（設計の大きさ。560x240 の画面で約8px）まで要り、使えない |
| `Minimap.Shosai.ButaiName.Jonin` | 折り返しなど | 無し（'s を省いた ◆ Allied Jonin 3 Unit でも約155px。`54b5fc5` の前の ◆ Test Jonin 1 Unit は約145px） | 札を部隊名の行から外し、部隊名を1行いっぱい（約184px）に出す（「◆ 」付きの約169px にも効く。`54b5fc5` の前は日本語の約140px にも効いた） | 9px（「◆ 」の分。`35e5a2b` から PC も同じ。「◆ 」の無い形なら 10px。`54b5fc5` の前は 10px と 11px） |
| `Minimap.Shosai.ButaiName.Fukuhei` | 折り返しなど | 不採用（10/21 11:50 の PM判断）。案は Ambushers（「◆ 」付きで約97px で、9割に届かない。用語集の伏兵部隊の Ambush Unit と形が分かれる）で、用語は Ambush Unit のまま | 札を部隊名の行から外す（`Minimap.Shosai.ButaiName.Jonin` と同じ直し） | 今の見積もりでは要らない |
| `Minimap.Shosai.ButaiName.Shubi` | 折り返しなど | Garrison を Guard にする（「◆ 」付きで約186px で、`0051735` から札が無くても約184px の1行をわずかに超える。Guard はガードと重なる） | 札を部隊名の行から外す（「◆ 」付きの Garrison では約204px でまだ超え、Guard と合わせても約186px で約184px の1行をわずかに超える。`35e5a2b` から PC も「◆ 」付き） | 札を出す間は 7px（「◆ 」の無い形でも 8px）まで要り、使えない（`0051735` の前の約120px の欄では、「◆ 」の無い形で 9px） |
| `Minimap.Shosai.Jotai.Kosen` | 折り返しなど | Engaged を省いて vs {aite} にする（文字の黄色で交戦と分かる。Foot of the Pass Garrison で約193px で、まだ超える） | 相手の名前だけを末尾で切る（今は文の末尾が切れる） | 10px |
| `Minimap.Shosai.Jotai.ShingunTo` | 短い訳 | Advancing を Moving にする（約182px で、まだ9割を超える） | 行き先の名前だけを末尾で切る | 12px |
| `Minimap.Shosai.Jotai.Geigeki` | 折り返しなど | Intercepting を Intercept にする（約211px で、まだ超える） | 相手の名前だけを末尾で切る | 11px |
| `Minimap.Shosai.Jotai.IdouTo` | 折り返しなど | 理由を Attack・Retreat などにする（Attack → Foot of the Pass で約178px、Retreat → で約182px で、まだ9割を超える。Reconnect・Break out は約199〜207px で超える） | 目指す拠点の名前だけを末尾で切る（`Minimap.Shosai.Jotai.ShingunTo` と同じ直し） | 10px まで要り、使えない |
| `Minimap.Shosai.Jotai.BobiAt` | 折り返しなど | 不採用（10/21 11:50 の PM判断）。案は Guarding {ikisaki}（約176px で約184px の1行に収まるが、まだ9割を超える。Guarding はガードの Guard と重なり、守備の `Minimap.Shosai.Jotai.ShubiAt` でも採らなかった）で、Defending {ikisaki} のまま | 行き先の名前だけを末尾で切る（PM判断 2026-10-21 11:50 で、直すときに先に検討する形） | 13px（`0051735` の前は要らなかった） |
| `Minimap.Shosai.Heisu.Kosen` | 短い訳 | Enemy Troops を Enemy にする（約172px で、まだ9割を超える） | 相手の兵数を2行目の相手の名前の後ろに移す | 11px |
| `Minimap.Shosai.Shiki.Jonin` | 短い訳 | Low を省き、行の赤だけで低下を示す（約179px で、まだ9割を超える。日本語も「 低下」を省くと約153px） | 上忍の体力を3行目に移す | 12px |
| `Minimap.Shosai.Fuda.Gundan.Kikan` | 短い訳 | Return（約47px。動きの理由の Returning と形が分かれる） | 札を中身の幅にする（部隊名の欄が約5px 狭まる） | 12px |
| `Minimap.Shosai.Fuda.Gundan.Saihen` | 短い訳 | Regroup（約60px で、まだ9割を超える） | 札を中身の幅にする（部隊名の欄が約19px 狭まる） | 10px |
| `Minimap.Shosai.Fuda.Gundan.Bobi` | 短い訳 | Defend（約51px。部隊を失った上忍の2行目の Defending と形が分かれる） | 札を中身の幅にする（部隊名の欄が約10px 狭まる） | 12px |
| `Minimap.Shosai.Fuda.Gundan.Saikimachi` | 短い訳 | Away（約38px。退避の語が抜け、不在だけを言う。`ed7399d` の前の再起待ちの短い案は Rally） | 札を中身の幅にする（部隊名の欄が約5px 狭まる） | 12px |
| `Minimap.Shosai.Heisu.PlainYobi` | 折り返しなど | 不採用（10/21 11:50 の PM判断）。案は区切りの「/」を「, 」にする形（Troops 40, Reserves 80 で約162px で、9割に届かない。ほかの予備兵の行と区切りがそろわない）で、区切りは「/」のまま | 予備兵を4行目に移す | 今の見積もりでは要らない |
| `Minimap.Shosai.Heisu.KosenYobi` | 折り返しなど | 無し（予備兵は短い欄でも Reserves にし、Standby・Spare を会計の語として増やさない。PM判断 2026-10-21。区切りの「/」を「, 」にしても約193px で、区切りの変更は不採用（10/21 11:50 の PM判断）） | 兵数の変化（{kijun}→）を省くか（約167px）、予備兵を4行目に移す | 13px |
| `Minimap.Shosai.Heisu.KosenYobiNashi` | 折り返しなど | 無し（`Minimap.Shosai.Heisu.KosenYobi` と同じ） | 兵数の変化（{kijun}→）を省く（約162px） | 13px |
| `Minimap.Shosai.Fuda.Gundan.SaihenChudan` | 短い訳 | Stalled（約51px。停止中の Halted（`35e5a2b` の前は括弧の中の halted）と重なる Halted は採らない） | 札を中身の幅にする | 12px |
| `Minimap.Shosai.Jotai.Saihen` | 折り返しなど | Regrouping を Regroup にする（約189px で、まだ超える） | 再編先の名前だけを末尾で切る（`Minimap.Shosai.Jotai.ShingunTo` と同じ直し） | 12px |
| `Minimap.Shosai.Jotai.SaihenIdou` | 折り返しなど | Regroup → {saki}（約190px で、まだ超える） | 再編先の名前だけを末尾で切る | 12px |
| `Minimap.Shosai.Jotai.ChudanTo` | 折り返しなど | 無し（Lost だけでは何を失ったか読めない） | 選び直した先の名前だけを末尾で切る | 12px（`0051735` の前は 13px） |
| `Minimap.Shosai.Jotai.ChudanMachi` | 短い訳 | no destination を nowhere にする（約132px） | 詳細の幅を広げる | 今の見積もりでは要らない |
| `Minimap.Shosai.Jotai.ShubiAt` | 短い訳 | Garrison: {kyoten}（約176px で、まだ9割を超える。守備の部隊名の {kyoten} Garrison と読み違えないかは実画面で見る） | 守る拠点の名前だけを末尾で切る（`Minimap.Shosai.Jotai.ShingunTo` と同じ直し） | 13px |
| `Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu` | 折り返しなど | 無し（Respawn pending ({riyu}) でも約224px で変わらない。Awaiting を省くと、上忍を待っていると読めない） | 括弧の中の理由だけを末尾で切るか、理由を3行目に移す | 11px |
| `Label.Kyoten.Detail.Mikatagun` | 折り返しなど | Forces を省く（PM判断 2026-10-19 09:45 で仮採用。孤立なしは 12px で約138px で収まるが、孤立したときは約192px で、まだ超える） | 孤立したときだけ Isolated を下の段に折り返す（PM判断 2026-10-19 10時で仮採用。通常時は2行のまま）。2行目の欄を 12px の2段分（約24px）にして、名札を 44px から約50px に高くするのは試す目安で、確定の寸法ではない（重ならないように選ぶ判定に渡す名札の大きさも合わせる）。`ead10a9` から固定札には出さず、固定札の孤立は1行目の札（`KoteiFuda.Jotai.Koritsu`）、省スペース版の2行目は孤立の無い文（`KoteiFuda.CompactDetail`）になったので、この直しは名札だけに当てる。実画面で測るまで印は残す | 9px まで要り、使えない（12px 未満には縮めない） |
| `Label.Kyoten.Detail.Tekigun` | 折り返しなど | Forces を省く（PM判断 2026-10-19 09:45 で仮採用。孤立なしは 12px で約142px で収まるが、孤立したときは約196px で、まだ超える。`d05558b` からの伊賀1系の敵軍の 120/120 では、孤立なしも 12px で約157px でわずかに超え、孤立したときは約212px） | `Label.Kyoten.Detail.Mikatagun` と同じ（PM判断 2026-10-19 10時で仮採用。実画面で測るまで印は残す）。`d05558b` からの 120/120 では、折り返した上の段（Enemy Durability 120/120）も 12px で約157px で内側の幅（約154px）をわずかに超える見込みで、名札の幅も測って決める | 8px まで要り、使えない（12px 未満には縮めない。`d05558b` の前は 9px） |
| `KoteiFuda.CompactDetail` | 短い訳 | Durability を省いた {gun} {taikyu}/{taikyuMax}（PM判断 2026-10-22 13:45 の、長い見出しを先に短くする順の仮案。14px で Allied 50/50 が約89px、Enemy 120/120 が約112px で入る。耐久と上限は数で残る（PM判断 2026-10-19 09:45）が、耐久の語は省く） | 省スペース版でも数を右端の別の欄に分け、見出しが入らなければ見出しだけを末尾で切るか、2行目を2段にして札を高くする | 10px（Allied Durability 50/50）と 9px（Enemy Durability 120/120）まで要り、使えない（12px 未満には縮めない） |
| `KoteiFuda.Jotai.Koritsu` | 折り返しなど | 無し（孤立は Isolated。帰還不能の Cut off と分ける（glossary.md）） | PM判断（2026-10-22 13:45）で名前の末尾の省略を許すので、札は名前の行に置いたまま、名前の末尾を切る（札は消さない）。ほかに、英語では札を名前の行から外す（2行目の右端に移すか、枠の上の縁に重ねる）か、名前を2行にして札を高くする | 名前は 14px より下に縮めない（タッチの配置の読める下限）ので使えない |
| `KoteiFuda.Jotai.Hyoroko` | 折り返しなど | Depot（約44px。秘計の名前の短い訳と同じ案。札は約14px 狭まるが、省スペース版の名前の欄は約70px で、まだ多くの名前が切れる） | `KoteiFuda.Jotai.Koritsu` と同じ | 同じく使えない |
| `Character.Sekishusai.Name` | 折り返しなど | 無し（NINJAMCP の英名） | 札の名前の左右の余白を詰める（約96px が要る） | 17px |
| `Senjo.Hyoki.Tekigun.Shuryo` | 折り返しなど | 無し（首領は仮採用の Commander。見直すときの候補の Warlord なら Enemy Warlord で約132px で収まるが、首領の訳を全部替えることになる。Boss は首領の Avoid のボスに当たる） | 頭上の名札を中身の幅にする | 17px |
| `Senjo.Name` | 折り返しなど | 無し（表記を省くと所属か役目が読めない。Cmdr. のような略は自然でない） | 頭上の名札を2行にして表記と正式な名前を分ける（名札を高くする）か、名札を中身の幅にする | 12px |
| `Senjo.NameBango` | 折り返しなど | 無し（Ally 3 のように役目を省くと、上忍と読めない） | ミニマップの詳細の札を名前の行から外す（`Minimap.Shosai.ButaiName.Jonin` と同じ直し） | 13px |
| `Ougi.PoisonShuriken.Name` | 折り返しなど | 無し（NINJAMCP の英名） | 札の詳細を3行にする（札を高くする） | 11px で1行 |
| `Kyoten.Test.TekiHonjin.Name` | 折り返しなど | 無し（Main を省いた Enemy Camp は約91px で入るが、本陣と読めない。HQ は本陣の Avoid） | 名前の末尾を切る（Enemy Main Ca…。PM判断 2026-10-22 13:45 で固定札の名前の末尾の省略を許す。試験用ステージのほかの4つの名前と頭で見分けられる） | 13px で入るが、名前は 14px より下に縮めない（タッチの配置の読める下限）ので使えない |

| 見込み | か所 |
|---|---|
| 短い訳 | 28 |
| 折り返しなど | 52 |
| 縮小 | 1 |
| 計 | 81 |

`b566d68` までの差分で、短い訳の3か所（`Minimap.Shosai.Jotai.TaikiJunban`・`Minimap.Shosai.Jotai.TaikiRiyu` の印を外し、`Hud.Hogo.Kaijo` を折り返しなどに替えた）と折り返しなどの1か所（`Minimap.Shosai.Midashi.Shozai`）が減り、短い訳の1か所（`Minimap.Shosai.Jotai.ShubiAt`）と折り返しなどの1か所（`Hud.Hogo.Kaijo`）が増えた（`2dcbce7` では短い訳 25、折り返しなど 31）。
`c4b7f1f` までの差分で、短い訳の3か所（`Minimap.Shosai.Jotai.BobiAt` を推定超過にして折り返しなどから替え、`Minimap.Shosai.ButaiName.Fukuhei`・`Minimap.Shosai.Heisu.PlainYobi` を足した）と、折り返しなどの1か所（`Character.ShikenJonin3.Name`）が増え、折り返しなどの1か所（`Minimap.Shosai.Jotai.BobiAt`）が減った（`c4ebfda` では短い訳 23、折り返しなど 31）。
PM判断（2026-10-21 11:50）で、短い訳の3か所（`Minimap.Shosai.Jotai.BobiAt`・`Minimap.Shosai.ButaiName.Fukuhei`・`Minimap.Shosai.Heisu.PlainYobi`）の案を不採用にして折り返しなどに替え、折り返しなどの1か所（`Input.Hint.*`（操作の案内の行））を足した（`ff42b35` では短い訳 26、折り返しなど 31）。
`a7f38e8` までの差分で、折り返しなどの4か所（`13abb33` の1段案の間だけの `BattleStatus.Shiki.*`・`BattleStatus.ShikiMid.*`）が増えた（`589dfc7` では短い訳 23、折り返しなど 35）。
`ed76ce1` までの差分で、折り返しなどの5か所（`Hud.GekihasuTate`・`Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu`・`Senjo.Hyoki.Tekigun.Shuryo`・`Senjo.Name`・`Senjo.NameBango`）が増え、折り返しなどの2か所（`Character.ShikenShuryo.Name`・`Character.ShikenJonin3.Name`）が減った。`887fc28` で落石の説明が長くなり、`Hikei.Rakuseki.Description` を短い訳から折り返しなどに替えた（`61eb071` では短い訳 23、折り返しなど 39）。
`ed7399d` で直した `Minimap.Shosai.Fuda.Gundan.Saikimachi` は、短い訳のまま案を Rally から Away に替えた。
`9d375a1` までの差分で、折り返しなどの3か所（`Hud.HikeiSumi`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`）が増えた（`ed76ce1` では短い訳 22、折り返しなど 43）。
`10a7fd4` までの差分では、か所は変わらない（`9d375a1` と同じ短い訳 22、折り返しなど 46）。
`8ad28c1` までの差分と PM判断（2026-10-22 11:45）の知らせの並びの数え直しで、短い訳の5か所（`HikeiNotice.Failure.NotReady`・`HikeiNotice.Failure.LowTaikyu`・`GundanNotice.Fuka.Title`・`GundanNotice.Tettai.Detail`・`SeiatsuNotice.TitleCount`）と、折り返しなどの6か所（`HikeiNotice.Hatsudo`・`GundanNotice.Taihi.Detail`・`GundanNotice.Saishutsugeki.Detail` と、`ead10a9` の `KoteiFuda.CompactDetail`・`KoteiFuda.Jotai.Koritsu`・`KoteiFuda.Jotai.Hyoroko`）が増えた（`10a7fd4` では短い訳 22、折り返しなど 46）。
`HikeiNotice.Kigengire` は、ぎりぎりから推定超過になったが、見込みは折り返しなどのままである（短い訳の ended でも約263px をわずかに超える）。
PM判断（2026-10-22 13:45）の比較で、`KoteiFuda.CompactDetail` に短い訳（Durability を省く形）を足し、見込みを折り返しなどから短い訳に替えた（`8ad28c1` の数え直しでは短い訳 27、折り返しなど 52）。
ほかの知らせの並びと固定札の行は、見込みが変わらない（2行の案は折り返しなどに入る）。
`0697f7a` までの差分で、折り返しなどの1か所（`dddeaa4` の `Kyoten.Test.TekiHonjin.Name`）が増えた（PM判断 2026-10-22 13:45 の比較の後は短い訳 28、折り返しなど 51）。
知らせの並びの短い訳と縮小は一番狭い約210px で比べ、タッチの配置では並びを読める下限で止めた倍率で縮めるので、14px より小さい文字の縮小は使えない（PC の約294px の欄だけの縮小は使える）。

日本語の推定超過は13か所で、そのうち11か所は折り返しなどの見込みで、同じ直しが日本語にも効く。
11か所は `Selection.Character.PickedBy`・`Selection.Shutsugeki.LeaderMark`・`Hikei.Bakuhawana.Description`・`Selection.Hikei.Hint`・`Selection.Hikei.PickedBy`・`HikeiNotice.Uchikeshi`・`Minimap.Shosai.ButaiName.Shubi` と、PM判断（2026-10-22 11:45）の知らせの並びの数え直しで足した `HikeiNotice.Hatsudo`・`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka` である（`35e5a2b` で消した `Minimap.Shosai.Midashi.Shozai` を外した）。
部隊名の1か所は、札を出す間だけである（「◆ 」はタッチの配置で `b0367d1` から、PC で `35e5a2b` から）。
`61eb071` まで日本語の推定超過に数えていた `Minimap.Shosai.ButaiName.Jonin` は、`54b5fc5` から上忍の部隊名が戦場の名前（◆ 味方将3の部隊、約111px）になり、札を出す間の約116px にも収まる見込みなので外した（英語の推定超過は残る）。
`ff42b35` まで日本語でもはみ出す見込みに数えていた `Selection.Stage.HintMember` は、日本語が約431px で 432px の欄の内に収まる見込みなので、日本語の推定超過から外した（見込みは折り返しなどのままで、同じ直しが日本語の約431px にも効く）。
残りの1か所は、`0051735` で1行が約184px に狭まった `Minimap.Shosai.Shiki.Jonin`（日本語は約185px）で、見込みは短い訳である。
日本語も「 低下」を省けば約153px で収まり、低下は行の赤だけで示すことになる。
もう1か所は、英語の印の無い `HikeiNotice.Failure.NoSlot`（その番号の秘計は持ち込んでいません、約238px）で、560×320 の約210px だけを超える見込みである。
狭まる画面でも並びの幅を保てば収まり（約263px では9割を超えるだけ）、英語の No stratagem in that slot（約161px）はどの幅にも収まる。
知らせの並びの日本語の5か所（`HikeiNotice.Hatsudo` は約210px で欄とほぼ同じ）も、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない。
日本語の見積もりは、Studio で測った幅より長めに出る（省スペース版の固定札の2行目は約152px に対して 114px、操作の案内のキーボードの行は約518px に対して 397px。`642f6bf`（#181）の注釈では、拠点 ID を出していたときの上忍の再出撃の知らせの下の文「MikataHonjinから ・ 予備兵 60」が、560×320 をまねた画面の欄 179px で、この決まりの見積もりの約172px に対して TextBounds 148px だった）。
この1か所は推定超過で、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない（PM判断 2026-10-21 11:50）。
確かめる手順は、#162 の `ff42b35` の報告の「Studio での確認」の 5（`Shiki.TextBounds.X` と `Shiki.TextFits` を読む）で、測ってから直すかを決める。

`Reject.StageNotReady.WithShiken` は、開発確認用の欄を出す間（`Stages.SHIKEN_ENTRY`）だけの文で、#163 で `Reject.StageNotReady.Plain` に替わる。
出撃の帯（192px・14px の2行）にも出せる作りだが、準備中のステージは選べない（`SelectionRules.checkStage`）ので、帯に出る場面は見つからなかった。
`66675f3` から、配置の構成があってもプレースに拠点の目印が無いステージへの出撃も、サーバー（`StageService.shutsugeki`）がこの理由で断る。
出るのは下の文で、帯の判定（`SelectionRules.checkShutsugeki`）は目印を見ないので、帯には出ない。

### PM判断（2026-10-19 09:45）の仮採用

PM判断（2026-10-19 09:45）で、英語の幅が足りない見込みの7行に短い案を仮採用し、画面ごとの表の英訳案を直した。
戦闘中に一目で様子を読めることを先にし、長い説明や小さすぎる文字で攻撃や攻略の判断を止めないためである。
仮採用は、表示の検証の合格でも、公式の英名の確定でもない。
この仮採用で、翻訳の仕組み・公開の範囲・正式な題（#148）は変えていない。
英語を出す段階で、実際の字体・長い部隊名・耐久の上限・孤立あり・狭い横画面で比べ、名札の重なりの判定も実際の大きさで確かめる。
短い札で意味を取り違えるか、12px でも収まらなければ、実画面を根拠に文と配置を見直す。

| ID（仮） | 前の英訳案と見積もり | 仮採用した英訳案と見積もり | 理由と補足 |
|---|---|---|---|
| `Minimap.Shosai.Fuda.Kusen` | Struggling、約74px で札の 64px を超える見込み | At risk、約47px で札に収まる見込み（印を外した） | 苦戦は交戦を始めたときの兵数の半分以下という判定で、敵との優劣ではないので Losing は採らない。札だけでなく、3行目の兵数の変化（{kijun}→{heisu}）とミニマップの苦戦の印「!」と合わせて意味を伝える |
| `Minimap.Shosai.Fuda.Owari` | Disengaged、約87px で札を超える見込み | Ended、約47px で札に収まる見込み（印を外した） | 2行目が Engaged vs … から進軍か待機に替わることと合わせて、交戦が終わったことを伝える |
| `Stage.Iga1Haiboku.Name` | Iga 1, Defeat Test (4 enemy Jonin)、約319px で行の名前の約312px を超える見込み | Iga 1, Defeat Test (4 Jonin)、約255px で収まる見込み（印を外した） | enemy を省いた。Iga を含むので状態は未照合のまま。開発確認用の欄だけに出る試験用の設定の名前で、一般公開（#163）の前に外す |
| `Label.Kyoten.Detail.Mikatagun` | Allied Forces Durability {taikyu}/{taikyuMax} Isolated、12px でも約240px（孤立なしは約186px） | Allied Durability {taikyu}/{taikyuMax} Isolated、孤立したときは 12px でも約192px で、まだ超える（印を付けた。孤立なしは約138px で収まる） | 軍の Forces を省いた。耐久・上限・孤立は文で残し、孤立を色だけで示すことはしない |
| `Label.Kyoten.Detail.Tekigun` | Enemy Forces Durability {taikyu}/{taikyuMax} Isolated、12px でも約244px（孤立なしは約190px） | Enemy Durability {taikyu}/{taikyuMax} Isolated、孤立したときは 12px でも約196px で、まだ超える（印を付けた。孤立なしは約142px で収まる） | `Label.Kyoten.Detail.Mikatagun` と同じ |
| `Label.Rakuseki.Detail` | Rockfall can block the enemy's road、12px でも約226px | Blocks enemy routes、14px で約151px で収まる見込み（印なし） | 秘計の名前は1行目の Rockfall Point で読める |
| `Label.Daikakei.Detail` | Great Fire can burn enemies inside、12px でも約215px | Burns enemies inside、14px で約155px で、少し縮めて収まる見込み（印なし） | 秘計の名前は1行目の Great Fire Area で読める |

### PM判断（2026-10-19 10時）の仮採用

PM判断（2026-10-19 10時）は、09:45 の判断への追加の判断である。
孤立したときの拠点の名札の2行目（`Label.Kyoten.Detail.Mikatagun`・`Label.Kyoten.Detail.Tekigun`）は、09:45 の短い案（軍の Forces を省く）を保ったうえで、孤立したときだけ Isolated を別の行へ折り返す案を仮採用した。
短い案でも、孤立したときは 12px で約192〜196px と見積もり、内側の幅（約154px）を超える見込みだったためである。
所属・耐久・孤立を欠かさず、字をさらに小さくせずに、戦闘中も読める形を先に試す。
孤立を色だけで示すことと、全部の名札を一律に広げることはしない。
仮採用は、表示の検証の合格でも確定でもない。
英語の表示はまだ無く、実画面では確かめていない。
日本語の Studio での確認を先に進める。

| 項目 | 中身 |
|---|---|
| 仮採用した案 | 孤立したときだけ、2行目の末尾の Isolated を別の行（2行目の下の段）へ折り返す。名札は1行目の拠点の名前と合わせて3行になる。英訳案の文は変えない |
| 通常時 | 孤立していない名札は、今の2行（160×44px）のまま |
| 名札の高さ | 2行目の欄を 12px の2段分（約24px）にして、名札を 44px から約50px にするのは試す目安で、確定の寸法ではない |
| 見積もり | 折り返すと、12px で上の段（Allied・Enemy Durability 50/50）は約138〜142px、下の段（Isolated）は約50px で、内側の幅 約154px に収まる見込み（推定）。`d05558b`（#134）からの伊賀1系の敵軍の拠点の 120/120 では、上の段の Enemy Durability 120/120 が 12px で約157px で、わずかに超える見込み（推定） |
| 英語を出す段階で測るもの | 実際の字体、耐久 50/50、長い拠点の名前、孤立あり・なし、狭い横画面。測った結果で、要る高さと余白を決める |
| 重なりの判定 | 名札を重ならないように選ぶ判定（`LabelSentakuController.luau` が `LabelSentaku.choose` に渡す名札の大きさ）にも実際の高さを渡し、孤立が始まったときと解けたときに、欠けや重なりが出ないことを確かめる |
| #180 の固定札 | #180 の新しい固定札（`38641dd`。200×50px、内側の幅 約184px）は名札とは別の表示なので、約50px の案をそのまま固定札の寸法に流用しない。`ead10a9` の前は、孤立したときの2行目が固定札でも 12px で約192〜196px で内側の幅を超える見込みで、`593a441`（#182）から50px の高さは2行とゲージで埋まるので、3行にするならゲージの置き場所も合わせて決める必要があった。`ead10a9`（#182）から、固定札は孤立を1行目の右端の札（`KoteiFuda.Jotai.Koritsu`）で示し、2行目に Isolated を書かないので、固定札で Isolated を折り返すことは無くなった。代わりに、英語の札で1行目の名前の欄が狭まる（上の「見積もり」の `KoteiFuda.Jotai.*`） |
| 見直しの条件 | 3行にしても読めないか、ほかの名札や大事な表示を覆うなら、実画面の画像を根拠に文と配置を見直す |
| はみ出しの印 | 実画面で測るまで、2か所の推定超過を残す。紙の上の見積もりだけで解消済みとは数えない（印は40か所のまま） |

### まとめて効く直し

| 直し | 効くか所 |
|---|---|
| 秘計の札を説明5行分の高さにする（`HikeiSection.luau` の `CARD_HEIGHT`、84px から約118px） | 秘計の説明の6か所 |
| 長い名前だけを末尾で切る | `Selection.Stage.HintMember`・`Selection.Character.PickedBy`・`Selection.Shutsugeki.LeaderMark`・`Selection.Hikei.PickedBy`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`・`HikeiNotice.Hatsudo`・`GundanNotice.Saishutsugeki.Detail`・`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.ShingunTo`・`Minimap.Shosai.Jotai.Geigeki`・`Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.BobiAt`・`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`・`Minimap.Shosai.Jotai.ChudanTo`・`Minimap.Shosai.Jotai.ShubiAt`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（英語では並べる名前を1か所にする案もある） |
| 秘計の名前の短い訳 | 大火計・兵糧庫・爆破罠・鬼神化・大喝の名前（`8386c6d` から兵糧庫と大喝はタッチのボタンだけ）と、`Selection.Hikei.BadgeMine` の名前との重なり、`Keito.ProgressNext` の `{hikei}` |
| 中身の幅に合わせる（`AutomaticSize`） | `Selection.Header` と `Selection.Hint.ShutsugekiHe` の案内の枠、`Keito.Title` と `Keito.ProgressNext` の左右の割り振り、`Hud.Gekihasu` の「撃破」の欄（`Hud.GekihasuTate` は英語で横書きにしてから）、`Senjo.Hyoki.Tekigun.Shuryo`・`Senjo.Name` の頭上の名札、`Hud.HikeiSumi` のタッチの「済」の札（`BattleStatus.SoloShibo` の戦況の中央の2段目は、`2a0f0a5` で文を消したので外した） |
| ミニマップの部隊の詳細の札を部隊名の行から外す（`MinimapController.luau` の `FUDA_WIDTH`） | `Minimap.Shosai.ButaiName.Jonin`・`Minimap.Shosai.ButaiName.Fukuhei`・`Minimap.Shosai.ButaiName.Shubi`・`Senjo.NameBango`（部隊を失った上忍の名前の行。`54b5fc5` の前は `Character.ShikenJonin3.Name`） |
| 孤立したときだけ、Isolated を別の行へ折り返して名札を高くする（PM判断 2026-10-19 10時で仮採用。`LabelSentakuController.luau` の `DETAIL_HEIGHT`・`TWO_LINE_HEIGHT`。通常時は2行のままで、約50px は試す目安。名札だけで、`ead10a9` から固定札の孤立は1行目の札） | `Label.Kyoten.Detail.Mikatagun`・`Label.Kyoten.Detail.Tekigun` |
| 知らせの下の文を、1行で入らないときだけ最大2行に折り返す（分かれ目は名前の後ろ・区切りの「/」の後ろ・名前と名前の境目。PM判断（2026-10-22 13:45）で、配置より先に比べる形。知らせは約8px 高くなる見込み） | `HikeiNotice.Hatsudo`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`・`GundanNotice.Taihi.Detail`・`GundanNotice.Saishutsugeki.Detail`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`、日本語の `HikeiNotice.Failure.NoSlot`・`HikeiNotice.Hatsudo`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（上の「狭まる幅の短い訳と2行の案」） |
| 狭まる画面でも秘計の知らせの並びの幅を保つ（`TouchLayout.hikeiNoticeOf`。左の秘計の枚との間を詰めるか、並びを枚の右からずらして置く。PM判断（2026-10-22 11:45）の見直しの条件で、操作や情報を消したり一律に縮めたりする前に比べる配置の案。PM判断（2026-10-22 13:45）で、短い訳と2行を先に比べ、2行の知らせが操作やほかの通知に被るときに比べる） | 約294px の欄が保てれば収まる見込みの `HikeiNotice.Failure.NotReady`・`HikeiNotice.Failure.LowTaikyu`・`HikeiNotice.Hatsudo`・`HikeiNotice.Kigengire`・`GundanNotice.Fuka.Title`・`GundanNotice.Taihi.Detail`・`GundanNotice.Saishutsugeki.Detail`・`GundanNotice.Tettai.Detail`・`SeiatsuNotice.TitleCount`、日本語の `HikeiNotice.Failure.NoSlot`・`HikeiNotice.Hatsudo`・`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（日本語の約288px は約294px の9割を超えるだけ） |
| 固定札の英語の2行目の見出しを `{gun}` だけにする（Durability を省く。PM判断（2026-10-22 13:45）の、長い見出しを先に短くする順の仮案） | `KoteiFuda.CompactDetail`（数を 14px で残す）と、印の無い `KoteiFuda.Taikyu`（耐久のゲージが出る見込み。上の「固定札の英語の優先順」） |
| 固定札の状態の札を名前の行から外す（`KoteiFuda.kumiOf`。英語の札で名前の欄を狭めない。PM判断（2026-10-22 13:45）で名前の末尾の省略を許すので、先にしない） | `KoteiFuda.Jotai.Koritsu`・`KoteiFuda.Jotai.Hyoroko` |

秘計の名前を変えると、HUD の枚・タッチのボタン・秘計の知らせ・リザルト・戦場の札（`Senjo.*`）・名札の1行目（`Label.Rakuseki.Title`・`Label.Daikakei.Title`）・ミニマップの字（兵糧庫の G）も変わる。
名札の2行目の説明は、仮採用の短い案で秘計の名前を含まなくなった。
PM判断（2026-10-19 09:45）で仮採用した短い案と、PM判断（2026-10-19 10時）で仮採用した孤立したときの折り返しのほかは、どの案を採るかを、実画面で英語を出して確かめてから決める。
折り返しも、要る高さと余白は実画面で測ってから決める。

## 差分の追跡

表の文言と出典は、基準の版の `src/` から取った。
そのあとの `src/` の変更を照らし、プレイヤーの画面に出る文言が増えたか、変わったかを確かめる。

| 項目 | 中身 |
|---|---|
| 基準の SHA | `210076b` |
| 最後に照らした SHA | `0697f7a` |
| 照らし方 | `210076b..513c0fb`・`513c0fb..3ec2748`・`3ec2748..2787d49`・`2787d49..3b1f015`・`3b1f015..6632970`・`6632970..38641dd`・`38641dd..40ed1c1`・`40ed1c1..6cb9ed4`・`6cb9ed4..eda2f60`・`eda2f60..5172960`・`5172960..0ec31c3` の範囲ごとに、`git diff <範囲> -- src` と `git log --oneline <範囲> -- src` で変更を見て、足した文字列の日本語を探した。`513c0fb` から後ろの9つの範囲は、文字列の一覧（下の「追従の決まり」のコマンド）の前後の差も比べた。`eda2f60..5172960` は、日本語を含まない画面の文字（「◆」と「+{N}」）も、差分の `Text` と `return` の行から探した。`5172960..0ec31c3` は、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、画面に出す行を `Text`・`return` と表の値（`MEI`・`GUNDAN_JOTAI` など）から確かめ、日本語を含まない画面の文字（兵力差の符号の「+」「-」）も探した。`0ec31c3..5724161` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べた（`22b8445` は docs だけ）。`5724161..a38d7cd` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側（`src/client`・`src/shared`）の差分の文字列と `Text` の行から、日本語を含まない画面の文字も探した（`707c6d9` は docs/i18n だけ、`a38d7cd` は docs だけ）。`a38d7cd..b566d68` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`2dcbce7` は docs/i18n だけ）。戦況の名前の札の英語は、`b566d68` の `BattleStatus.luau` の名前の組だけを英語に替えた写しを Lune で流して、並べ方の見込みを確かめた（hud.md の「総兵力と兵力差の数の書き方」）。PC の詳細を置ける窓の高さは、`2dcbce7` と `b566d68` の `TouchLayout.pcButaiShosaiOf` を、幅 400〜2000 ピクセルで1ピクセルごとに Lune で比べた。`b566d68..c4b7f1f` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`e953a62` は docs だけ、`c4ebfda` は docs/i18n だけ）。同じ範囲で、画面の側の差分の大きさと余白（`Size`・`Position` と `HudKankaku.luau` の値）から、文の欄の幅が変わった部品も探した。ミニマップの詳細の見積もりは、上の見積もりの決まりを写した計算で前の見積もりと同じ値が出ることを確かめてから、狭まった欄で数え直した。秘計の名前は、前の見積もりの値のまま狭まった欄と比べた。`c4b7f1f..a7f38e8` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`ff42b35`・`589dfc7` は docs だけ）。1段案の名前の欄は、`13abb33` の `BattleStatus.haichiOf` を倍率 0.20〜1.00 で Lune で流して、選ぶ書き方と欄の幅を確かめた。出典の行は、`c4b7f1f` と `a7f38e8` の同じファイルを行ごとに突き合わせて確かめた。`a7f38e8..df2e168` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べた（`2c47685` は docs/i18n だけ、`df2e168` は docs と `HojuTempoService.luau` の説明の1行だけ）。画面の側は `src/client` が変わっておらず、`src/shared` の差分（`Config.luau`・`GeninKotai.luau`・`HojuTempo.luau`・`KotaiFuka.luau`・`Kyoten.luau`）は値と説明と計算だけで、クライアントが文と欄の幅に使う値は変わっていないことを確かめた。出典の行は、表の出典にあるファイルを `a7f38e8` と `df2e168` で突き合わせて確かめた。`df2e168..7bf0b39`（`7bf0b39` だけ）も同じく差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べた。画面の側は `src/client` が変わっておらず、`src/shared` の差分（`Config.luau`・`HojuTempo.luau`）は値と説明と計算だけである。出典の行は、表の出典にあるファイルを `df2e168` と `7bf0b39` で突き合わせて確かめた。`7bf0b39..ed76ce1` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側（`src/client`・`src/shared`）の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`5470b1e`・`61eb071` は docs/i18n だけ、`32fbb03` は `.claude/settings.json` だけ、`74abb4b` は docs だけ）。同じ範囲で、画面の側の差分の大きさと文字の大きさ（`HikeiMai.luau`・`GekihaEnshutsu.wakuOf`・`HikeiNoticeController.luau` と、`Appearance.luau` の頭上の名札）から、文の欄の幅が変わった部品も探した。戦場の名前・上忍の軍団の知らせ・詳細の2行目・縦書きの撃破・耐久 120/120 の見積もりは、上の見積もりの決まりを写した計算で、前の見積もり（Test Commander の約150px、◆ Test Jonin 1's Unit の約159px、名札の2行目の 50/50 の約138〜196px など）と同じ値が出ることを確かめてから数えた。説明の行数は、同じ計算で前の8つの説明（短い案を含む）と同じ行数が出る幅で、語ごとに折り返して数えた。秘計の名前は、前の 24px の見積もりを 18/24 倍して、新しい名前の欄と比べた。出典の行は、表の出典にあるファイルを `7bf0b39` と `ed76ce1` で行ごとに突き合わせて確かめた。`ed76ce1..9d375a1` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`c5c5d46` は docs/i18n だけ、`03e74fb` は docs/shots の画像と docs だけ）。同じ範囲で、画面の側の差分の大きさと文字の大きさ（`HikeiNoticeController.luau` の知らせの枠、`HikeiMai.touchSumiOf` の「済」の札、`LabelSentakuController.luau` の固定札）から、文の欄の幅が変わった部品も探した。拠点制圧の知らせとタッチの「済」の札の見積もりは、上の見積もりの決まりを写した計算で、前の見積もり（上忍の軍団の知らせの Enemy Jonin 1 withdrew の約292px、Awaiting respawn / Reserves 80 の約213px、Test Commander の約150px）と同じ値が出ることを確かめてから数えた。出典の行は、表の出典にあるファイルを `ed76ce1` と `9d375a1` で行ごとに突き合わせて確かめた。`9d375a1..10a7fd4` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`f16b8ef` は docs/i18n だけ、`d5e2f02`・`d76096d` は docs/shots の画像だけ）。一覧の差は、窓口 `DumpKosenKotai`・`DumpJoninAruki` の説明と、`MichiShohekiService.luau` の warn の文と、「連続撃破 {count}」が見出しの定数「連続撃破」に替わったことと、名札の2行目の「耐久」「孤立」が部分の文字列に替わったことだけだった。連続撃破の札を置けるタッチの画面の数は、`9d375a1` と `d76096d` の `GekihaEnshutsu.touchBashoOf` を 560x240〜2600x1100（幅 40・高さ 20 ごとの横長の 2092 通り）で Lune で流して比べた。タッチの配置の秘計の知らせの並びの幅は、`d76096d` の `TouchLayout.compute` を幅 560〜2600・高さ 240〜1100（幅 4・高さ 5 ごと）と、よくあるスマホとタブレットの大きさで Lune で流して確かめた。見積もりは、前の値（KO Streak 100 の 18px の約134px、1500 KOs の 18px の約91px、1500 KOs の 48px の約243px）と同じ値が出る計算で数えた。`10a7fd4` は、上忍の Attribute（`Jotai`・`Riyu`・`Ikisaki`）を書く `JoninService.luau` の `publish` も読み、部隊を率いたまま切られた上忍には書かないことを確かめた。出典の行は、表の出典にあるファイルを `9d375a1` と `10a7fd4` で行ごとに突き合わせて確かめた。`10a7fd4..8ad28c1` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側（`src/client`・`src/shared`）の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`37bbd8c` は docs/i18n だけ、`197322d` は docs/shots の画像だけ）。一覧の差は、`8ad28c1` の `GeninKotaiService.luau` の出力の行（窓口 `LogSpawn` を入れたときだけ print する）と窓口 `DumpKosenKotai` の説明だけだった。`ead10a9` の固定札は日本語の文字列を足していないので、今の文字列（軍の名前・「耐久」・「孤立」・兵糧庫の名前）を並べる組み方を `KoteiFuda.luau` と `LabelSentakuController.luau` で読み、1行目の状態の札と2行目の見出し・数・省スペース版の文を画面の文として拾った。固定札の英語の並べ方は、`8ad28c1` の `KoteiFuda.kumiOf` に、上の見積もりの決まりの幅にクライアントの余裕 2px を足して渡し、伊賀1の8つの拠点の名前・両軍・耐久の上限（30・50・80・120）・札の有無で Lune で流して確かめた。タッチの配置の秘計の知らせの並びの幅は、`8ad28c1` の `TouchLayout.compute` を幅 560〜2600・高さ 240〜1100（幅 4・高さ 5 ごと）の横長と、よくあるスマホとタブレットの大きさで Lune で流して確かめた（`TouchLayout.luau` はこの範囲で変わらず、`d76096d` と同じ値）。知らせの並びの見積もりは、上の決まりを写した計算で、前の見積もり（Awaiting respawn / Reserves 80 の約213px、From Foot of the Pass / Reserves 80 の約245px、Captured Foot of the Pass の約176px、Base Captured ×8 の約222px、Enemy Jonin 1 can't respawn の約361px）と同じ値が出ることを確かめてから、約294px・約263px・約210px の3つの幅で数えた（PM判断 2026-10-22 11:45）。出典の行は、表の出典にあるファイルを `10a7fd4` と `8ad28c1` で行ごとに突き合わせて確かめた。`8ad28c1..0697f7a` も、`git diff` と `git log` で変更を見て、文字列の一覧の前後の差を比べた（日本語を含む文字列は、`dddeaa4` の試験用ステージの拠点の名前の5つと、`0697f7a` の窓口 `DumpKosenKotai` の説明の行だけが増え、`0a35a4a` の `HUDController.luau` の体力と奥義の見出しは字下げだけが変わった）。出典の行は、表の出典にあるファイルを `8ad28c1` と `0697f7a` で行ごとに突き合わせて確かめた |
| 結果 | `5277aa6` で HUD の再出撃の保護の文が2つ増えた（hud.md の `Hud.Hogo.Time`・`Hud.Hogo.Kaijo`）。`66675f3` で伊賀第1ステージの仮版の拠点の名前が8つ増え（names.md の拠点）、拠点の板（hud.md の `Senjo.KyotenBan`）の `{kyoten}` に入るようになった。`513c0fb` は画面に出る文言を変えず、出典の行だけがずれた。`14f76de` で伊賀1・敗北確認のステージの名前と、試験の上忍4・5の名前と頭文字が5つ増えた（names.md）。`2787d49` で拠点と秘計の地点の名札の文が6つ増え（hud.md の `Label.*`）、名札に替わって画面に出なくなった3つの行（hud.md の `Senjo.KyotenBan`・`Senjo.RakusekiChiten`・`Senjo.DaikakeiChiiki`）を消した。#76 の `6abb4d9`・`3143d54` は画面に出る文言を変えていない。`3b1f015` でミニマップの見ている味方部隊の詳細の文が17増え（hud.md の `Minimap.Shosai.*`）、ミニマップの拠点の字と北の印は出典の行だけがずれた。`87339fe` で、詳細の部隊名の3つの日本語が変わった（hud.md の `Minimap.Shosai.ButaiName.*`。英訳案は変わらない）。`f666517`（#180）と `7316576`（#119）は画面に出る文言を変えず、名札と詳細の出る場面と、出典の行だけが変わった。`38641dd`（#180）も画面に出る文言を変えず、中にいる拠点1つの名前と2行目（hud.md の `Label.Kyoten.Detail.*`）を、名札と同じ文のまま固定札にも出すようになった（出る場面と出典の行が変わった）。`f49ac82`（#180 #144）と `e3c1abe`・`40ed1c1`（#180）も画面に出る文言を変えなかった。`f49ac82` と `e3c1abe` で、中にいる拠点の名前と2行目（hud.md の `Label.Kyoten.Detail.*`）を固定札に出す画面が増えた。`f49ac82` は固定札の5つの定位置が埋まる画面でほかの部品の縁の空き領域にも置き、`e3c1abe` は通常の固定札を置けない画面で同じ文を省スペース版の固定札に出す（`e3c1abe` で名札の文の出典の行もずれた）。`b0107c5`（#180）・`a37c59c`（#119）・`6cb9ed4`（#135）も画面に出る文言を変えなかった。タッチの配置の固定札の置き場所（`b0107c5`）と詳細を出す部隊の選び方（`a37c59c`）が変わり、敵軍の秘計の知らせなどを出すステージ（`6cb9ed4`）が増え、ミニマップの字と詳細を出す行（`a37c59c`）と拠点の名前（`6cb9ed4`）の出典の行がずれた。`eda2f60`（#135）も画面に出る文言を変えなかった。試験用ステージの敵軍の持ち込みが伊賀1・敗北確認と同じ割り当てになり、敵軍の鬼神化と大喝の知らせなどの出る場面が変わった（出典の行はずれていない）。`b0367d1`（#119）で、ミニマップの詳細の見出しと所在、部隊を失った上忍の詳細、待機と移動の理由の文が増えた（hud.md の `Minimap.Shosai.*`）。`67ba100`（#119）は画面に出る文言を変えず、詳細を出す対象の選び方を変えた。`19b5547`（#109）で、戦況の「倒れたら敗北」とリザルトの理由「力尽きた」が増え（hud.md の `BattleStatus.SoloShibo` と result.md の `Result.Reason.SoloShibo`）、ソロでは兵力の表示などが出なくなった。`11e219d`（#181）はゲームにつながないモジュールだけで、画面に出る文言を変えていない。`07c4000`（#182）で足した連続撃破と節目の文は、`b58efe7`（#182 #178）から画面に出る（hud.md の `Hud.Gekiha.*` の3行）。`b58efe7` で、HUD の見出しが「撃破数」から「撃破」に変わり（hud.md の `Hud.Gekihasu`）、左下の枠の見出しの欄が 48px から 40px に狭まった。#102 の `fc71390`・`dd6b51b`・`0e2dfb9` は画面に出る文言を足していない。`dd6b51b` から、サーバーが部隊と部隊を失った上忍の待つか動く理由を Attribute に書くので、詳細の待機と移動の理由が画面に出る。`5172960`（#119 #102）で、理由の文を #102 の理由のコードに合わせ、動きの理由と待つ理由（hud.md の `Minimap.Shosai.Idou.*`・`Minimap.Shosai.Taiki.*`）と、部隊を失った上忍の「挑発に乗った」（`Minimap.Shosai.Jotai.Chohatsu`）にした。`b0367d1` の理由の文（`ButaiJotai.RIYU`）は `5172960` で無くなったので、表には入れていない。`b0367d1` と `5172960` で足した詳細の文は26行である。`eda2f60..5172960` で、7つのファイルと「範囲」の表の `Config.luau` の出典の行がずれた。ほかに増えたり変わったりした文言は無い。#134 の `bb67abf`・`ca8afa4` と #109 の `16b28ae` は、窓口と出力の文だけを変えた。`761741f`（#181）で、試験用ステージの伊賀1・軍団の帳簿（試作）の名前が増えた（names.md の `Stage.Iga1Gundan.Name`）。`5fb7610`（#181）で、秘計の失敗の理由「予備兵がいません」が増えた（hud.md の `HikeiNotice.Failure.NoYobihei`）。#181 の `5b914bc`・`51157a7`・`669ac74`・`04ab129`・`0ec31c3` は、帳簿の会計とサーバーの受け口と、窓口と出力の文だけである。`08d6b03`（#182 #119）で、帳簿の戦いの戦況の総兵力の名前の札・兵力差・士気の名前の短い形・再出撃の残り回数と、万の丸めの文が増え（hud.md の `BattleStatus.*` の11行）、士気のゲージの名前の2つ（`BattleStatus.Shiki.*`）は文言は同じで `BattleStatus.luau` に移った。`5e0f6d3`（#119 #182）で、ミニマップの詳細の軍団の状態の札と予備兵の文が増えた（hud.md の `Minimap.Shosai.Fuda.Gundan.*`・`Minimap.Shosai.Heisu.*Yobi` の9行）。`29050e3`・`74fc5de`・`65639bd`・`96377cc`（#182）は画面に出る文言を変えず、秘計の枚の使用済みの線の印と、戦況の並べ方と色と説明だけを変えた。`5172960..0ec31c3` で、9つのファイル（`HUDController.luau`・`BattleStatusController.luau`・`MinimapController.luau`・`BattleStatus.luau`・`ButaiJotai.luau`・`Stages.luau`・`Hikei.luau`・`HikeiNotice.luau`・`FukuheiService.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。出る場面が変わった文言は下にまとめた。`7bbfe62`（#182）は文言を足さず、帳簿の戦いの戦況の段を組み替えた（2段目に再出撃の残り回数かソロの文、3段目に兵力差）。窓口の試験値に添える「試験値」の札は開発確認用で、表に入れていない（「範囲」）。`57a983f`（#181 #119）で、ミニマップの詳細の再編中・再編中断の2行目と理由・札・予備兵なしの文が増えた（hud.md の21行）。`20e6788`（#134）・`d76d6e0`・`b2ffe19`・`5724161`（#181）は、窓口・出力・説明の文と docs だけを変えた。`0ec31c3..5724161` で、`ButaiJotai.luau`・`BattleStatus.luau`・`BattleStatusController.luau`・`MinimapController.luau` と「範囲」の表の `Config.luau` の出典の行がずれた。`ff7da0a`（#134）は、窓口・出力・warn・error の文だけを足した（`Config.luau` は値と説明だけ）。`43d9dfb`（#181 #119 #102）で、ミニマップの詳細の待つ理由に選び直し中が増え（hud.md の `Minimap.Shosai.Taiki.Erabinaoshi`）、動きの理由と待つ理由の再編・再編中断の4つが画面に出なくなった（hud.md から消した。下の「消した文言」）。同じ commit で、軍団の状態の札と2行目、待機の2行目の出る場面が変わった（下の「出る場面が変わった文言」）。`5724161..a38d7cd` で、`ButaiJotai.luau`・`MinimapController.luau` と「範囲」の表の `Config.luau` の出典の行がずれた。#76 の `663c951` と #134 の `087062e` は、窓口・出力・warn・error の文だけを足した（`Config.luau` は値と説明だけ）。`35e5a2b`（#119 #182 #181）で、ミニマップの詳細の見出しと所在の文（hud.md の `Minimap.Shosai.Midashi.*`・`Minimap.Shosai.Shozai.*`）と、待機を重ねた2行目の3つ（`Minimap.Shosai.Jotai.TaikiSenpuku`・`Minimap.Shosai.Jotai.TaikiJunban`・`Minimap.Shosai.Jotai.TaikiButaiNashi`）が画面に出なくなり（hud.md から消した。下の「消した文言」）、守備の2行目（hud.md の `Minimap.Shosai.Jotai.ShubiAt`）が増えた。同じ commit で、待つ理由の5つの語を括弧に入れずに行の頭に出すようになり（hud.md の英訳案を直した。下の「直した文言」）、詳細の1行目・2行目と軍団の状態の札の出る場面が変わった（下の「出る場面が変わった文言」）。`6c866dd`（#180 #182）は画面に出る文言を変えず、秘計の地点の名札の説明の出る場面だけを変えた。`2a0f0a5`（#182 #109）で、戦況の倒れたら敗北と兵力差（hud.md の `BattleStatus.SoloShibo`・`BattleStatus.Sa`）が画面に出なくなり（hud.md から消した）、出撃前の画面の出撃の帯にソロの説明（selection.md の `Selection.Shutsugeki.SoloShibo`）が増えた。同じ commit で、戦況の段の組み方と文字の大きさと、兵力の出る場面が変わった。`b566d68`（#182 #178）は画面に出る文言を変えず、左下の見出し・保護の表示・操作の案内・撃破の表示の余白と文字の大きさを変えた。`a38d7cd..b566d68` で、9つのファイル（`HUDController.luau`・`GekihaHyoji.luau`・`BattleStatus.luau`・`BattleStatusController.luau`・`MinimapController.luau`・`ButaiJotai.luau`・`LabelSentaku.luau`・`Saishutsugeki.luau`・`ShutsugekiBar.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。#181 #102 の `55ab945`・`c4b7f1f` と #134 の `a43996d` は、窓口・出力・帳簿の検査の文だけを足した（`Config.luau` は値と説明だけ）。`d3c1410`（#182 #178）で、HUD の「操作」の札とそのゲームパッドの表記が増え（hud.md の `Hud.SosaFuda`・`Input.Label.Sosa.Gamepad`）、操作の案内のジャンプ（hud.md の `Input.Hint.Jump`）が画面に出なくなった（hud.md から消した。下の「消した文言」）。同じ commit で、操作の案内の出る場面が変わった（下の「出る場面が変わった文言」）。`0051735`（#119 #182）は画面に出る文言を変えず、ミニマップの詳細の枠の内側の左右の余白を広げて行の欄を狭め、2〜4行目の字の色を替えた。`a0057e6`（#182）と `df93b01`（#182 #178）は、枠の意匠と奥義のストックの色だけを変えた。`624e5ac`（#182 #178）は画面に出る文言を変えず、タッチの秘計のボタンの名前と「使用済み」の欄を狭め、ボタンの意匠を替えた。`c4b7f1f` で、比べる設定を入れている間の再編中断の部隊の札と2行目の出る場面が変わった。`b566d68..c4b7f1f` で、4つのファイル（`HUDController.luau`・`MinimapController.luau`・`TouchControlsController.luau`・`InputMap.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。`90403ad`（#182 #178）は、ストックの無い奥義のタッチのボタンの縁の濃さだけを変えた。`e2692ce`（#182 #178 #144 #119）は、HUD の間隔の値を `HudKankaku.luau` にまとめただけで、文・欄の幅・位置は変えていない。`dec3c0e`（#182 #180）は文を変えず、名札と固定札の枠を HUD の共通の意匠にし、軍の色を縁から左端の帯へ移した（欄の幅は変わらない）。`13abb33`（#182）は文を足さず、比べる設定の1段案の間だけ、士気のゲージの名前の出る場所と欄の幅が変わった（下の「出る場面が変わった文言」）。#76 の `1466205`・`a7f38e8` は、窓口・出力・記録の文だけを足した。`c4b7f1f..a7f38e8` で、7つのファイル（`HUDController.luau`・`MinimapController.luau`・`TouchControlsController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`BattleStatus.luau`・`BattleStatusController.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。#134 の `ffc0171` と #76 の `fc6fe19` は、窓口と出力の文だけを変えた（守備の補充の決まりと空待ちの待ち、下忍の個体の上限の既定は、動きと数だけを変えた）。`df2e168`（#134 #76）は docs と、`HojuTempoService.luau` の説明の1行だけである。`a7f38e8..df2e168` で、表の出典の行はずれていない（「範囲」の表の `Config.luau` の2行より前は、Kyoten 節の型の1行を書き換えただけで、行の数は変わらない）。#134 の `7bf0b39` も、窓口と出力の文だけを変えた（補充した拠点の個体の出し入れを早めることと、守備のいない減りをまとめて耐久に書くことは、個体の出る早さと耐久を書く間隔だけを変えた）。`df2e168..7bf0b39` で、「範囲」の表の `Config.luau` の出典の行がずれた。#127 の `599dc17` は画面に出る文言を変えず、敗北のリザルトのボタンを「ロビーへ戻る」だけにした（result.md の `Result.Retry`・`Result.ReturnToLobby` の出る場面）。#134 の `d05558b` も文言を変えず、伊賀1系の敵軍の拠点の耐久の上限を 80・120 にした（hud.md の `Label.Kyoten.Detail.Tekigun` の見積もりを 120/120 で数え直した）。`54b5fc5`（#119）で、戦場の上忍と首領の名前の頭の表記が増え（names.md の `Senjo.*` の6行）、頭上の名札・ミニマップの詳細・交戦と迎え撃ちの相手・秘計の知らせの上忍と首領の名前が戦場の名前になった（names.md の `Character.ShikenShuryo.Name`・`Character.ShikenJonin3.Name` の印は戦場の名前の行に移した）。#114 の `15ec333` は、窓口の文だけを足した。#113 の `f04599e`・`e366ca6`・`f06d019` と #102 の `5241b07`・`336d2ee` は、窓口と出力の文と動きだけを変えた。`ed7399d`（#181）で、上忍の一時退避と再出撃の知らせの9行と、ミニマップの詳細の上忍の撃破の後に残った部隊の2行目の3行が増え（hud.md の `GundanNotice.*`・`Minimap.Shosai.Jotai.Saishutsugeki*`）、札の「再起待ち」が「退避中」に変わった（hud.md の `Minimap.Shosai.Fuda.Gundan.Saikimachi`）。同じ commit で軍団の帳簿が全ステージの共通の仕様になり、帳簿の戦いの文が全ステージで出て、帳簿の無い戦いの文は今のステージでは出なくなった（下の「出る場面が変わった文言」）。`5291137`（#181）は説明の文だけである。#129 の `b26ab03`・`eeee3c6`・`bf77582` は、道の障壁と上忍のデータの歩きの動きと、窓口・warn の文だけを足した。`887fc28`（#114）で、落石の説明が変わった（hikei-tokugi.md の `Hikei.Rakuseki.Description`）。#134 の `bab7f6b` は、窓口と warn の文だけを足した。`c5be953`（#119）は文言を足さず、戦闘中の台詞の話者を戦場の名前にし、頭上の名札の重なりをほどいた。`8386c6d`（#182）で、PC の縦書きの撃破と秘計の枚の「済」が増え（hud.md の `Hud.GekihasuTate`・`Hud.HikeiSumi`）、秘計の枚の「使用済み」が画面に出なくなった（hud.md の `Hud.HikeiUsed` を消した）。同じ commit で、HUD の秘計の枚の名前の欄と文字の大きさが変わった（hikei-tokugi.md の `Hikei.*.Name` の見積もり）。`85242cb`（#182）は説明の1行だけである。#89 の `4efb0c2`・`ed76ce1` は、窓口と出力の文だけを変えた。`7bf0b39..ed76ce1` で、表の出典にある13のファイル（`HUDController.luau`・`MinimapController.luau`・`ResultController.luau`・`GekihaHyoji.luau`・`FukuheiService.luau`・`KyotenService.luau`・`ButaiJotai.luau`・`Characters.luau`・`GekihaEnshutsu.luau`・`ResultMessage.luau`・`Serifu.luau`・`Stages.luau`・`Config.luau`）の行がずれた。#114 の `cc09ee9`・`315c3c3` は、落石の岩の形と置き方だけを変え、文は変えていない。`557d1a9`（#182）で、拠点制圧の知らせの見出し2行と下の文3行が増えた（hud.md の `SeiatsuNotice.*`）。同じ commit で、秘計の知らせの並びと節目の大見出しの出る場面が変わった（下の「出る場面が変わった文言」）。`593a441`（#182）は文を足さず、固定札に耐久のゲージを足し、1行目の欄の高さを 22px から 20px にした。`57790bb`（#182）で、タッチの秘計のボタンの「使用済み」が画面に出なくなり（hud.md の `TouchControls.HikeiUsed` を消した）、PC と同じ「済」を出すようになった（hud.md の `Hud.HikeiSumi` にまとめた）。`03e74fb`（#182）は docs と画像だけ、#129 の `9d375a1` は道の障壁の次の点の選び方だけである。`ed76ce1..9d375a1` で、表の出典にある4つのファイル（`HikeiNoticeController.luau`・`TouchControlsController.luau`・`HikeiMai.luau`・`LabelSentaku.luau`）と「範囲」の表の `Config.luau` の行がずれた。`76ef647`（#182）は文を変えず、拠点の名札と固定札の2行目を部分に分けて組み（hud.md の `Label.Kyoten.Detail.*` の出典を直した）、固定札の2行目と体力の数を RichText にした。`d5e2f02`・`d76096d`（#182）は画像だけである。#89 の `0376b69` は、窓口の説明と個体戦の1撃の倍率だけを変えた。`1fc2032`（#182）は文を足さず、札を置けないタッチの画面で、連続撃破と端に縮めた節目の文を秘計の知らせの並びの先頭の枠に出すようにした（下の「出る場面が変わった文言」）。`ecabfe5`（#182）で、連続撃破の札の文が見出しの「連続撃破」と数に分かれ（hud.md の `Hud.Gekiha.Renzoku` を直した）、端に縮めた節目の文が 20px になった。#129 の `10a7fd4` は、上忍の帰還の歩きと合流先の判断と、窓口と warn の文だけを変えた。`9d375a1..10a7fd4` で、表の出典にある6つのファイル（`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`HikeiNoticeController.luau`・`HikeiMai.luau`・`DaiEnshutsu.luau`）と、`LabelSentaku.luau` の「範囲」の表の行と、「範囲」の表の `Config.luau` の行がずれた。`2cde8a9`（#129）は、道の障壁の柵と岩壁の形と、窓口 `DumpMichiShoheki` の返す値の項目だけを変え、画面に出る文を足していない。`3917eff`（#182）は文を足さず、札を置けないタッチの画面の秘計の知らせの並びの撃破の枠を見出しと数の部品に分け（hud.md の `Hud.Gekiha.Renzoku` の出典を直した）、タッチの秘計のボタンに光と「済」の判子を足した（下の「出る場面が変わった文言」）。`ead10a9`（#182）は日本語の文字列を足さず、中にいる拠点の固定札の1行目に孤立と兵糧庫の状態の札を出し、2行目を軍と耐久の見出し・ゲージ・数の欄（省スペース版は孤立の無い1つの文）に組み替えた（hud.md に `KoteiFuda.*` の6行を足し、`Label.Kyoten.Detail.*` を名札だけの文に直した）。#89 の `8ad28c1` は、交戦の計算で倒れさせる個体の順と、窓口と出力の文だけを変えた。`10a7fd4..8ad28c1` で、表の出典にある5つのファイル（`HUDController.luau`・`GekihaEnshutsu.luau`・`HikeiNoticeController.luau`・`HikeiMai.luau`・`TouchControlsController.luau`）の行がずれ、`LabelSentakuController.luau` の固定札の2行目の RichText の行が無くなった。PM判断（2026-10-22 11:45）で、秘計の知らせの並びの文を約294px・約263px・約210px の3つの幅で数え直した（上の「秘計の知らせの並びの幅」）。`dddeaa4`（#181 #180）で試験用ステージの拠点の名前が5つ増え（names.md の `Kyoten.Test.*.Name`）、名札と固定札の1行目・守備の部隊名・部隊の詳細の行き先と再編先・上忍の再出撃の知らせ・拠点制圧の知らせに、拠点 ID の代わりに出るようになった。`80c50c6`（#129）は道の障壁の高さの値と説明だけ、`642f6bf`（#181）はテストの注釈だけを変えた。`0a35a4a`（#182）は日本語の文字列を足さずに左下の枠に顔の丸い絵を足し、`a4c216c`（#182）は並びの枠の撃破の見出しの箱を広げ、#89 の `0697f7a` は交戦の応戦と窓口の文だけを変えた。`8ad28c1..0697f7a` で、表の出典にある `HUDController.luau`・`GekihaEnshutsu.luau`・`Haichi.luau` の行がずれた |

### 拾った commit

日本語を含む文字列を足したか変えた commit と、その行を並べた。
行は、`5277aa6` の前の3つは `c4cd587`、`5277aa6` と `513c0fb` はそれぞれの時点のものである。
`e353dba` から `66675f3` までは `3ec2748`、`6abb4d9` から `2787d49` までは `2787d49`、`3b1f015` はその時点、`87339fe` から `7316576` までは `6632970`、`38641dd`・`f49ac82`・`e3c1abe` はそれぞれの時点のものである。
`b0367d1` から `5172960` までは `5172960` の時点のものである（`b0367d1` の `Minimap.luau` と `MinimapController.luau` の行は、`67ba100` で18行と4行後ろにずれた）。
ただし、`5172960` で書き換えた `b0367d1` の `ButaiJotai.luau` の行は、`b0367d1` の時点のもの（`b58efe7` まで同じ行）である。
`bb67abf` から `0ec31c3` までは `0ec31c3` の時点のものである。
`7bbfe62` から `5724161` までは `5724161` の時点のものである。
`ff7da0a`・`43d9dfb` は `a38d7cd` の時点のものである。
`663c951` から `b566d68` までは `b566d68` の時点のものである（`35e5a2b` の `ButaiJotai.luau`・`MinimapController.luau` と、`2a0f0a5` の `Shohai.luau`・`ShutsugekiBar.luau`・`BattleStatus.luau` は、どれも `b566d68` まで同じ行）。
`55ab945` から `c4b7f1f` までは `c4b7f1f` の時点のものである（`d3c1410` の `HUDController.luau`・`InputMap.luau` は、どれも `c4b7f1f` まで同じ行）。
消した文字列の行は、`35e5a2b`・`2a0f0a5` は `a38d7cd`、`d3c1410` は `b566d68` の時点のものである。
`54b5fc5` から `8386c6d` までは `ed76ce1` の時点のものである（`8386c6d` で消した「使用済み」の行は `7bf0b39` の時点）。
`557d1a9`・`57790bb` は `9d375a1` の時点のものである（`57790bb` の時点と同じ行。`57790bb` で消した「使用済み」の行は `ed76ce1` の時点）。
`76ef647`・`ecabfe5` はそれぞれの時点のものである（どちらも `10a7fd4` と同じ行）。
`dddeaa4` は `0697f7a` の時点のものである（`dddeaa4` の時点と同じ行）。

| commit | 中身 | 足した文字列 | 画面に出るか |
|---|---|---|---|
| `7656302` | 奥義の割り込み（#117 #65） | 窓口 `DumpOugi` の説明（`CombatService.luau:424-426`）、テストの名前（`OugiHatsudo.spec.luau`） | 出ない（窓口とテスト） |
| `f0610c7` | 再出撃の安全な拠点と、本陣の退避側からの保護（#117 #103） | 出力の `[Saishutsugeki]` の行（`SaishutsugekiService.luau:239-253`・`DamageService.luau:224`）、その行にだけ使う危険の理由の名前と「なし」（`SaishutsugekiService.luau:95-97,220`）、窓口 `DumpHeiryoku` の説明（`SaishutsugekiService.luau:382-384`）、テストの名前（`Saishutsugeki.spec.luau`） | 出ない（print・warn・窓口・テスト） |
| `521b44d` | 出現し直せなかったときの保護と記録（#117） | warn の文（`PlayerService.luau:243`） | 出ない（warn） |
| `5277aa6` | 再出撃の足場・退避地点・兵力の予約と、保護を受け付けたときに外すことと HUD の表示（#117） | HUD の保護の表示（`Saishutsugeki.luau:759,767`・`HUDController.luau:273,490`）、出力の `[Saishutsugeki]` の行と外した理由の名前（`SaishutsugekiService.luau`・`DamageService.luau`・`PlayerService.luau`）、窓口 `DumpHeiryoku`・`DumpTaihiChiten`・`PlaceAshibaShiken` の説明、目印の警告（`Haichi.luau`・`HaichiService.luau`）、テストの名前 | HUD の2つは出る（hud.md に足した）。ほかは出ない（print・warn・窓口・テスト） |
| `513c0fb` | 出撃したときの足場の診断と、保護の表示の間に台詞を上へ寄せること（#117） | 出力の `[Saishutsugeki] 足場の診断` の行と、その行にだけ使う足場の理由と場所の名前（`AshibaShindan.luau:56-63,184-234`）、検査未完了の理由（`SaishutsugekiService.luau:320`）、窓口 `DumpAshibaShindan` の説明と返り値（`SaishutsugekiService.luau:688-691,695`）、テストの名前（`AshibaShindan.spec.luau`） | 出ない（print・warn・窓口・テスト） |
| `e353dba` | 足場の診断を、出撃してから決着するまでだけ調べること（#117） | 窓口 `DumpAshibaShindan` の説明（`SaishutsugekiService.luau:690`）。返り値の文も変えたが、`eab8a5b` で元に戻した | 出ない（窓口） |
| `eab8a5b` | 決着した後に窓口 `DumpAshibaShindan true` を打ったときの返り値（#117） | 窓口の返り値（`SaishutsugekiService.luau:699,700`） | 出ない（窓口） |
| `66675f3` | 伊賀第1ステージの仮版の構成と、拠点の目印の無いステージへの出撃を断ること（#179 #117） | 拠点の名前（`Haichi.luau:121-128`）、warn の文（`StageService.luau:376`）、テストの名前（`Haichi.spec.luau`）。拠点の板の文（`KyotenService.luau:152`）は、日本語を足さずに `{kyoten}` へ名前を入れた | 拠点の名前の8つは拠点の板に出る（names.md に足し、hud.md の `Senjo.KyotenBan` を直した）。ほかは出ない（warn・テスト） |
| `6abb4d9` | 敵の拠点の空待ちを、輪の視界の外への出現と、続いたときの視界の中の煙玉の出現で有限にすること（#76） | 出力の `[GeninKotai]` の行（`GeninKotaiService.luau:803,810,811,820,940,943,945,946,949,966`。窓口 `LogSpawn` で記録を出すときだけ print する）、窓口 `SetKaramachi` の説明と返り値（`GeninKotaiService.luau:1033,1034,1040`）と `DumpGeninKotai` の説明（`GeninKotaiService.luau:1061-1065`）、テストの名前（`GeninKotai.spec.luau` など） | 出ない（print・窓口・テスト）。煙玉（`Vfx.smoke`）は見た目だけで、文字を出さない |
| `14f76de` | 伊賀1・敗北確認の試験用の設定（#134） | ステージの名前（`Stages.luau:82`）、試験の上忍4・5の名前と頭文字（`Characters.luau:130,134,138,142`）、戦況の台詞の発火の表の誤りの文（`SenkyoSerifu.check` を組み直した）、テストの名前（`Stages.spec.luau`・`SenkyoSerifu.spec.luau` など） | ステージの名前と、上忍4・5の名前と頭文字は出る（names.md に足した）。ほかは出ない（定義の誤り・テスト） |
| `2787d49` | 拠点と秘計の地点の名札を、各自の画面で選んで出すこと（#180） | 拠点の名札の2行目の軍の名前・耐久・孤立（`LabelSentaku.luau:117,118,383,385`）、秘計の地点の名札の役割と説明（`LabelSentaku.luau:125,126`）、warn の文（`LabelSentakuController.luau:431`）、窓口 `ShowLabelId` の説明と返り値と `ShowKyoten` の説明（`KyotenService.luau:765,766,772,774,780`）、テストの名前（`LabelSentaku.spec.luau` など）。仮の目印の文（`HikeiMejirushiController.luau` の `落石 {mejirushi}`・`大火計 {mejirushi}`）を消し、拠点の板に文字（BillboardGui）を出さなくした | 名札の6つは出る（hud.md に足した）。画面に出なくなった3つは hud.md から消した（下の「消した文言」）。ほかは出ない（warn・窓口・テスト） |
| `3b1f015` | ミニマップの部隊の状態と苦戦の印と、見ている味方部隊の詳細（#119） | 詳細の文と部隊名と札（`ButaiJotai.luau:78,79,138,140,142,155,159,161,163,165,167,172,178,182,195,201,203`）、窓口 `DumpButaiJotai`・`LogButaiJotai`・`SetChumoku` の説明と返り値（`MinimapService.luau:249-251,266-268,273,275,278,283-285,290,294,297,300`）、出力の `[部隊の状態]`・`[交戦]` の行と、その行にだけ使う文（`MinimapService.luau:171-201,219,220,227,240`）、warn の文（`MinimapService.luau:328`）、テストの名前（`ButaiJotai.spec.luau` など） | 詳細の17行は出る（hud.md に足した）。ほかは出ない（窓口・print・warn・テスト） |
| `87339fe` | ミニマップの部隊の詳細の部隊名を、用語集の避ける語（隊・守備隊・伏兵隊）を使わない形にすること（#119 #162） | 部隊名の3つ（`ButaiJotai.luau:138,140,142`。`{jonin}隊`・`伏兵隊`・`{kyoten}守備隊` を `{jonin}の部隊`・`伏兵部隊`・`{kyoten}の守備` に直した）、テストの期待する文（`ButaiJotai.spec.luau`） | 部隊名の3つは出る（同じ commit で hud.md の日本語を直した。下の「直した文言」）。ほかは出ない（テスト） |
| `f666517` | 名札を置く順で、注目の拠点を今使える秘計の地点より先にすること（#180） | テストの名前（`LabelSentaku.spec.luau`）。名札の文（`LabelSentaku.luau`）は変えていない | 出ない（テスト）。名札の出る場面が変わった（下の「出る場面が変わった文言」） |
| `7316576` | PC の窓でも、見ている味方部隊の詳細を置けない窓では出さないこと（#119） | テストの名前と失敗の文（`TouchLayout.spec.luau`） | 出ない（テスト）。詳細の出る場面が変わった（下の「出る場面が変わった文言」） |
| `38641dd` | 中にいる拠点1つを、画面の決まった位置の固定札にも出すこと（#180） | 窓口 `SetKoteiFuda` の使い方・説明・返り値と誤りの文（`KyotenService.luau:782,783,792,797,800,802`）、テストの名前と失敗の文（`LabelSentaku.spec.luau`・`TouchLayout.spec.luau`）。固定札の文は名札と同じ `LabelSentaku.kyotenText` で、文は足していない | 出ない（窓口・テスト）。拠点の名前と `Label.Kyoten.Detail.*` の出る場面が変わった（下の「出る場面が変わった文言」） |
| `f49ac82` | 固定札の5つの定位置が埋まる画面で、ほかの部品の縁に沿う空き領域にも固定札を置くことと、タッチの操作ボタンを指で押せる大きさより小さくしないこと（#180 #144） | テストの名前と失敗の文（`TouchLayout.spec.luau`）。固定札の文とボタンの文は変えていない | 出ない（テスト）。拠点の名前と `Label.Kyoten.Detail.*` の出る場面が変わった（下の「出る場面が変わった文言」） |
| `e3c1abe` | 通常の固定札を置けない画面で、同じ2行を省スペース版の固定札に出すこと（#180） | 窓口 `SetKoteiFuda` の使い方・説明・誤りの文の直しと `compact` の返り値（`KyotenService.luau:783,784,795,803`）、テストの名前（`LabelSentaku.spec.luau`・`TouchLayout.spec.luau`）と失敗の文（`TouchLayout.spec.luau`）。省スペース版の文は通常の固定札と同じ `LabelSentaku.kyotenText` で、文は足していない | 出ない（窓口・テスト）。拠点の名前と `Label.Kyoten.Detail.*` の出る場面が変わった（下の「出る場面が変わった文言」） |
| `b0107c5` | タッチの配置で、通常の固定札も移動のサムスティックの範囲と Gap 以上あけて置き、省スペース版と同じ部品と余白で判定すること（#180） | テストの名前と失敗の文と、期待する置き場所の表のスマホの名前（`TouchLayout.spec.luau`）。固定札の文は変えていない | 出ない（テスト）。拠点の名前と `Label.Kyoten.Detail.*` の出る場面が変わった（下の「出る場面が変わった文言」） |
| `a37c59c` | 見ている味方部隊の向きの候補を自分のキャラクターの位置から測り、キャラクターのそばの部隊を向きの候補から外すこと（#119） | テストの名前（`Minimap.spec.luau`）。詳細の文（`ButaiJotai.luau`）は変えていない | 出ない（テスト）。詳細の出る場面が変わった（下の「出る場面が変わった文言」） |
| `6cb9ed4` | 伊賀1・敗北確認だけ、敵軍の試験の上忍1・2と試験の首領に秘計を持ち込ませること（#135） | テストの名前と、失敗したときに同じ秘計を持つ上忍と首領を並べる区切りの「・」（`Haichi.spec.luau`）。持ち込み（`Haichi.luau` の `mochikomi`）は秘計 ID だけで、日本語を含む文字列は足していない | 出ない（テスト）。敵軍の秘計の知らせなどの出る場面が変わった（下の「出る場面が変わった文言」） |
| `eda2f60` | 試験用ステージの敵軍の持ち込みを、伊賀1・敗北確認と同じ割り当てにすること（#135） | テストの名前の2つと、失敗したときに同じ秘計を持つ上忍と首領を並べる文の、ステージ ID と秘計 ID をつなぐ「 の 」（`Haichi.spec.luau`）。持ち込み（`Haichi.luau` の `mochikomi`）は秘計 ID を外しただけで、ほかに変えたのは説明の文だけである。`HikeiHandan.spec.luau` は期待する持ち込みと説明の文だけを変え、テストの名前は変えていない | 出ない（テスト）。敵軍の鬼神化と大喝の知らせなどの出る場面が変わった（下の「出る場面が変わった文言」） |
| `b0367d1` | ミニマップの詳細の見出し「◆ 注目中 ・ 所在」と、部隊を失った上忍の詳細と、待機と移動の理由（#119） | 見出しの文（`MinimapController.luau:873`）と見ている対象の印「◆」（`MinimapController.luau:122`）、所在の文（`Minimap.luau:288,290`）、理由の文（`ButaiJotai.RIYU`。`b0367d1` の `ButaiJotai.luau:103-112`）と、理由を使う2行目（同じく210・212・221・276・278・281行）、部隊を失った上忍の3行目と4行目（同じく287・289・296行）、窓口 `SetChumoku` の使い方・説明・返り値の直し（`MinimapService.luau:284-286,297,300`）、テストの名前と失敗の文（`ButaiJotai.spec.luau`・`Minimap.spec.luau`・`TouchLayout.spec.luau`・`Config.spec.luau`） | 見出し・所在・部隊を失った上忍の詳細の行は出る（hud.md に足した）。理由の文（帰還・合流・撤退・兵站をつなぎ直す・帰り道を開く・守備・交戦の順番待ち・潜伏中・防備・帰り道なし）は、`b58efe7` まではサーバーが理由を書かないので出ず、`dd6b51b` から一部が出るようになり、`5172960` で動きの理由と待つ理由に替わった（hud.md には `5172960` の文を入れた）。「◆」は記号だけで訳さない（「範囲」の記号だけの印）。ほかは出ない（窓口・テスト）。詳細の出る場面も変わった（下の「出る場面が変わった文言」） |
| `67ba100` | そばの上忍（上忍に率いられた部隊と、部隊を失った上忍）を、画面の中央に捉え続けたら選ぶこと（#119） | テストの名前（`Minimap.spec.luau`・`Config.spec.luau`）。詳細の文は変えていない | 出ない（テスト）。詳細の出る場面が変わった（下の「出る場面が変わった文言」） |
| `19b5547` | ソロの初回死亡敗北（#109） | 戦況の兵力の代わりの文（`BattleStatus.luau:32`）、リザルトの理由（`ResultMessage.luau:23`）、窓口 `SetSoloShibo` の使い方・説明・返り値と誤りの文（`SaishutsugekiService.luau:751-772`）、窓口 `SetHeiryoku` の返り値と `DumpHeiryoku` の説明の直し（`SaishutsugekiService.luau:781,782,899-904`）、窓口の返す文に添える今の出撃の文と兵力の「なし」（`SaishutsugekiService.luau:226,742,744`）、出力の `[Saishutsugeki]` の行と、その行にだけ使う文（`SaishutsugekiService.luau:504,547,613,627,681,976-978`）、テストの名前（`BattleStatus.spec.luau`・`ResultMessage.spec.luau`・`Saishutsugeki.spec.luau`・`Shohai.spec.luau`・`Config.spec.luau`） | 戦況とリザルトの2行は出る（hud.md と result.md に足した）。ほかは出ない（窓口・print・warn・テスト）。兵力の表示などの出る場面が変わった（下の「出る場面が変わった文言」） |
| `11e219d` | 軍団の帳簿と、上忍の軍団の状態の遷移を、ゲームにつながないモジュールにすること（#181） | 軍団を足すのを断る理由（`Gundan.luau:167,174,181`）、配置から帳簿を作るときの問題の文（`Gundan.luau:253,308`）、兵数を合わせるのを断る理由（`Gundan.luau:514,520`）、帳簿の検査の問題の文（`Gundan.luau:808-874`）、テストの名前（`Gundan.spec.luau`・`Config.spec.luau`） | 出ない（`Gundan.luau` はどのサービスからも require されず、テストだけが読む。「範囲」の軍団の帳簿の文） |
| `07c4000` | 撃破の演出の判断（#182） | 加算のまとまりの「+{N}」（`GekihaEnshutsu.luau:187`）、連続撃破の札の文（`GekihaEnshutsu.luau:192`）、節目の大見出しの文と漢数字（`GekihaEnshutsu.luau:159,161,217,220,222,224`）、テストの名前（`GekihaEnshutsu.spec.luau`・`Config.spec.luau`） | `07c4000` の時点ではどこからも使わず、`b58efe7` から出る（連続撃破と節目の文の3行は hud.md に足した。「+{N}」は数なので訳さない）。ほかは出ない（テスト） |
| `b58efe7` | HUD の撃破の表示の作り直しと、左下の枠の意匠（#182 #178） | 撃破の表示の見出し「撃破」（`GekihaHyoji.luau:1108`）、出力の `[Sound]` の行（`GekihaHyoji.luau:852`）、窓口 `AddGekihasu`・`SetEnshutsuKeigen`・`SetHealth` の使い方・説明・返り値と誤りの文と、`SetGekihasu` などの説明の直し（`PlayerService.luau:458-467,472-514`）。HUD の「撃破数」（`HUDController.luau:324`）を消した | 「撃破」は出る（hud.md の `Hud.Gekihasu` を直した。下の「直した文言」）。`07c4000` の連続撃破と節目の文を出すようになった（hud.md に足した）。ほかは出ない（print・窓口） |
| `fc71390` | 孤立した攻略の部隊の再接続、敵軍の部隊の撤退と突破、部隊を失った上忍の合流の判断と、判断に添える待つか動く理由（#102 #119） | テストの名前（`Hoshin.spec.luau`・`Kosen.spec.luau`・`Config.spec.luau`）。理由は識別子のコード（`Hoshin.luau` の Riyu・JoninRiyu）だけで、日本語を含む文字列は足していない | 出ない（テスト）。理由のコードは `dd6b51b` からサーバーが Attribute に書き、`5172960` の文で画面に出る |
| `dd6b51b` | 方針の判断を戦場に反映し、部隊と部隊を失った上忍の待つか動く理由を Attribute で複製すること（#102 #119） | 窓口 `DumpRiyu`・`WarpButai` の使い方・説明・返り値（`HoshinService.luau:689-691,698-700,703,706,709,712,717,718`）、窓口 `DumpJonin`・`SetJoninPosition` の説明の直し（`JoninService.luau:736,737,789,790`） | 出ない（窓口）。部隊の Riyu・Mokuhyo と、部隊を失った上忍の Jotai・Riyu・Ikisaki を書くようになり、詳細の理由の文が出るようになった（下の「出る場面が変わった文言」） |
| `5172960` | ミニマップの詳細の待機と移動の理由を、#102 の理由のコードに合わせること（#119 #102） | 動きの理由の文（`ButaiJotai.IDOU`。`ButaiJotai.luau:109-115`）と待つ理由の文（`ButaiJotai.TAIKI`。`ButaiJotai.luau:120-126`）、理由を使う2行目（`ButaiJotai.luau:208,214,216,223,278,280,282,285`）、テストの名前と期待する文（`ButaiJotai.spec.luau`）。`b0367d1` の理由の文（`ButaiJotai.RIYU`）と、行き先へ動く理由の表（`IDOU_RIYU`）を消した | 動きの理由と待つ理由の14行と「挑発に乗った」は出る（hud.md に足した。撤退と突破は今の味方部隊の詳細には出ない）。ほかは出ない（テスト） |
| `bb67abf` | 下忍の個体の撃破を、倒れた位置で拠点の耐久に数えること（#134） | 窓口 `SetShiboIchi`・`DumpGensho`・`LogGensho` の説明と返り値と、出力の `[Kyoten]` の行（`KyotenService.luau`）、テストの名前（`Kyoten.spec.luau` など） | 出ない（窓口・出力・テスト） |
| `16b28ae` | 窓口 `SetSoloShibo` の文の空白（#109） | 窓口の返り値（`SaishutsugekiService.luau`） | 出ない（窓口） |
| `ca8afa4` | `LogGensho` の文（#134） | 出力の `[Kyoten]` の行（`KyotenService.luau`） | 出ない（出力） |
| `5b914bc` | 軍団の帳簿の会計（伏兵・所属不整合・予備兵なしの再起待ち・撃破の数え方・記録。#181 #119） | 帳簿の検査の問題の文（`Gundan.luau`）、テストの名前（`Gundan.spec.luau`） | 出ない（「範囲」の軍団の帳簿の文・テスト） |
| `761741f` | 試験用ステージ「伊賀1・軍団の帳簿（試作）」（#181 #119） | ステージの名前（`Stages.luau:106`）、テストの名前（`Stages.spec.luau` など） | 名前は出る（names.md に足した）。ほかは出ない（テスト） |
| `5fb7610` | 軍団の帳簿をつなぐ受け口（#181 #119） | 秘計の失敗の理由（`HikeiNotice.luau:39`）、warn の文（`ButaiService.luau`・`KyotenService.luau`） | 失敗の理由は出る（hud.md に足した）。ほかは出ない（warn） |
| `51157a7` | 伊賀1・軍団の帳簿の出撃で帳簿を戦場につなぐこと（#181 #119） | 出力の行と窓口 `DumpGundan`・`LogGundan`・`GundanSaikiNow`・`GundanSonmoYobihei` の説明と返り値（`GundanService.luau`）、テストの名前 | 出ない（出力・窓口・テスト）。軍団の状態は Attribute のコード（`GundanJotai` など）だけで、画面の文は `5e0f6d3` から `ButaiJotai.luau` が書く |
| `669ac74` | 部隊を失った上忍が再編先に着いたかの判定（#181 #119） | 出力の行（`GundanService.luau`）、テストの名前 | 出ない（出力・テスト） |
| `04ab129` | 再編の間に上忍が倒れたときのとどめの解除（#181 #119） | 日本語を含む文字列は足していない（説明の文だけ） | 出ない |
| `08d6b03` | 画面上部の戦況の帯と、帳簿の戦いの総兵力と兵力差（#182 #119） | 名前の札と士気の名前の形（`BattleStatus.luau:225,226,228`）、兵力差の文（`BattleStatus.luau:133,274,276,278`）、万の丸め（`BattleStatus.luau:264`）、再出撃の残り回数（`BattleStatus.luau:284,286`）、窓口 `SetSoheiryoku` の使い方・説明・返り値、テストの名前（`BattleStatus.spec.luau` など） | 戦況の文は出る（hud.md に足した）。`BattleStatusController.luau` の士気のゲージの名前の2つは `BattleStatus.luau:228` に移った（下の「直した文言」）。ほかは出ない（窓口・テスト） |
| `5e0f6d3` | ミニマップの詳細の予備兵と軍団の状態の札（#182 #119） | 軍団の状態の札の文（`ButaiJotai.luau:128-133`）、予備兵の文（`ButaiJotai.luau:137,263`）と、それを添える3行目（`ButaiJotai.luau:275,283,356`）、テストの名前（`ButaiJotai.spec.luau`） | 札と予備兵の文は出る（hud.md に足した）。ほかは出ない（テスト） |
| `29050e3` | PC の秘計の枚の意匠と、使用済みの線の印（#182） | 日本語を含む文字列は足していない（「使用済み」の文は同じ） | 出ない（線は文字でない） |
| `74fc5de` | 総兵力の名前の札を数のすぐ外側に置くこと（#182 #119） | テストの名前（`BattleStatus.spec.luau`） | 出ない（テスト） |
| `65639bd` | 士気のゲージの中身の色（#182） | 日本語を含む文字列は足していない | 出ない |
| `96377cc` | `TouchLayout.luau` の戦況の枠の大きさの出典の説明（#182） | 説明の文だけ | 出ない |
| `0ec31c3` | 補充と守備の部隊の量を決める関数の失敗を受けること（#181） | warn の文（`KyotenService.luau`） | 出ない（warn） |
| `7bbfe62` | 帳簿の戦いの戦況の段の組み替えと、窓口の試験値の札（#182） | 「試験値」の札（`BattleStatus.luau:150`）、窓口 `SetSoheiryoku` の説明と返り値の直し（`StageService.luau`）、テストの名前 | 札は出るが開発確認用（「範囲」の表に入れた）。ほかは出ない（窓口・テスト）。戦況の文の出る段が変わった（下の「出る場面が変わった文言」） |
| `20e6788` | 本陣の守備と首領を離す比較の一時の設定と首領戦の記録（#134） | 窓口 `SetHonjinBunri` などの説明と返り値と出力の文（`HonjinBunriService.luau`）、テストの名前 | 出ない（窓口・出力・テスト） |
| `d76d6e0` | 再編中断と選び直し（#181 #119 #102） | 出力の行と窓口 `DumpGundan`・`LogGundan` の説明の直し（`GundanService.luau`）、帳簿の検査の問題の文（`Gundan.luau`）、テストの名前 | 出ない（出力・窓口・帳簿の文・テスト）。状態と理由は Attribute のコード（GundanJotai・GundanRiyu・GundanChudan・GundanSaki）で、画面の文は `57a983f` から書く |
| `57a983f` | ミニマップの詳細の2行目を軍団の実際の状態で書くこと（#119 #181） | 札の再編中断（`ButaiJotai.luau:142`）、中断の理由と待つ理由（`ButaiJotai.luau:152-155,160-163`）、再編中・再編・選び直し中（`ButaiJotai.luau:167,168,170`）と、それを使う2行目（`ButaiJotai.luau:288,294,301`）、予備兵なし（`ButaiJotai.luau:174,346`）、動きの理由と待つ理由の再編・再編中断（`ButaiJotai.luau:187,188,200,201`）、テストの名前 | 21行は出る（hud.md に足した）。ほかは出ない（テスト） |
| `b2ffe19` | 再編中断の語と決まり（#181） | `CONTEXT.md`・`docs/design.md`・`README.md` だけ | 出ない |
| `5724161` | 部隊を外す前に目的地の差し替えを外すこと（#181） | 日本語を含む文字列は足していない（説明の文だけ） | 出ない |
| `ff7da0a` | 本陣の守備と首領を離す B 案を土台にした比べる設定（守備の追跡と戻り・首領の迎え撃ち）と、首領戦の記録（#134） | 窓口 `SetHonjinShubiTsuiseki`・`SetShuryoGeigeki` の使い方・説明・返り値と誤りの文、窓口 `DumpShuryosen` の説明の直し、出力の `[HonjinBunri]` の行と warn の文（`HonjinBunriService.luau`）、テストの名前（`HonjinBunri.spec.luau`・`Shuryosen.spec.luau`・`Kata.spec.luau`・`Config.spec.luau`） | 出ない（窓口・出力・warn・テスト） |
| `43d9dfb` | 差し替えを外した部隊の選び直しと、ミニマップの詳細の軍団の様子の照らし合わせ（#181 #119 #102） | 待つ理由の選び直し中（`ButaiJotai.luau:215` の `TAIKI.Erabinaoshi`。文は187行の `ERABINAOSHI` を引く）、窓口 `SetHoshinAI` の説明の直し（`HoshinService.luau`）、帳簿の検査の問題の文（`Gundan.luau`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`Gundan.spec.luau`・`Hoshin.spec.luau`）。動きの理由と待つ理由の再編・再編中断（`5724161` の `ButaiJotai.luau:187,188,200,201`）を消した | 選び直し中は出る（hud.md に足した）。消した4つは hud.md から消した（下の「消した文言」）。ほかは出ない（窓口・帳簿の文・テスト）。軍団の状態の札と2行目、待機の2行目の出る場面が変わった（下の「出る場面が変わった文言」） |
| `663c951` | 下忍の個体の全体の上限を比べる設定と、負荷の記録（#76） | 窓口 `SetMaxKotai`・`StartKotaiFuka`・`DumpKotaiFuka` の使い方・説明・返り値と誤りの文、窓口 `DumpGeninKotai`・`DumpKotaiHaibun` の説明の直し（`GeninKotaiService.luau`・`KotaiFukaService.luau`）、warn の文（`CombatService.luau`・`GeninKotaiService.luau`・`KotaiFukaService.luau`）、テストの名前（`KotaiFuka.spec.luau`・`GeninKotai.spec.luau`・`Config.spec.luau`） | 出ない（窓口・warn・テスト） |
| `35e5a2b` | ミニマップの詳細の見出しと所在を外し、守備と待機の重なりと、2行目と同じ状態の札を省くこと（#119 #182 #181） | 見ている対象の印（`ButaiJotai.luau:161` の `CHUMOKU_MARK`。`MinimapController.luau` から移した）、守備の部隊名の結び（`ButaiJotai.luau:168` の `SHUBI_NAME`）と1行目の「◆ {名前}」（`ButaiJotai.luau:341`）、守備の2行目（`ButaiJotai.luau:431`）、待つ理由を語だけで出す2行目（`ButaiJotai.luau:419,461,463`）、理由の無い待機（`ButaiJotai.luau:467,592`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`TouchLayout.spec.luau`）。見出しの文（`MinimapController.luau:891`）、所在の文（`Minimap.luau:288,290`）、「待機（潜伏中）」「待機（交戦の順番待ち）」（`ButaiJotai.luau:388,390`）、「待機（部隊なし）」（`ButaiJotai.luau:507`）を消し、`Minimap.spec.luau` の所在のテストと `Config.luau` の Minimap 節の ShozaiNearDistance も消した | 守備の2行目は出る（hud.md に足した）。待つ理由の5つの語は、括弧に入れずに行の頭に出るようになった（hud.md の英訳案を直した。下の「直した文言」）。消した文の7行は hud.md から消した（下の「消した文言」）。「◆」は記号だけで訳さない（「範囲」の記号だけの印）。ほかは出ない（テスト）。詳細の1行目・2行目と軍団の状態の札の出る場面が変わった（下の「出る場面が変わった文言」） |
| `6c866dd` | 落石地点・大火計地域の名札の説明を、今その秘計を使える地点だけに出すこと（#180 #182） | 日本語を含む文字列は足していない（説明の文と、テストの名前（`LabelSentaku.spec.luau`）だけ）。名札の文（`LabelSentaku.luau:170,171`）は変えていない | 出ない（テスト）。`Label.Rakuseki.Detail`・`Label.Daikakei.Detail` の出る場面が変わった（下の「出る場面が変わった文言」） |
| `087062e` | 攻めている拠点の補充（B）と守備のいない拠点の制圧の加速（C）を比べる設定と、補充のテンポの記録（#134） | 窓口 `SetHojuTempo`・`SetMushubiKasoku`・`DumpHojuTempo`・`LogHojuTempo` の使い方・説明・返り値と誤りの文、窓口 `DumpKyoten`・`DumpGensho` の説明の直し（`KyotenService.luau`）、出力の `[HojuTempo]` の行と warn の文（`HojuTempoService.luau`・`KyotenService.luau`）、テストの名前（`HojuTempo.spec.luau`・`Kyoten.spec.luau`・`Config.spec.luau`） | 出ない（窓口・出力・warn・テスト） |
| `2a0f0a5` | 画面上部の戦況から倒れたら敗北と兵力差を外して2段に組み直すことと、出撃前の画面のソロの初回死亡敗北の説明（#182 #109） | ソロの説明（`Shohai.luau:84`）、窓口 `SetSoheiryoku` の説明の直し（`StageService.luau`）、テストの名前（`BattleStatus.spec.luau`・`Shohai.spec.luau`・`HudKankaku.spec.luau`）。戦況の「倒れたら敗北」（`BattleStatus.luau:55` の `SOLO_SHIBO_TEXT`）を消し、兵力差の文（`BattleStatus.luau:151` の `SA_TEXT` と `saText`）を画面に出さなくした | ソロの説明は出る（selection.md に足した）。倒れたら敗北と兵力差は hud.md から消した（下の「消した文言」。兵力差の文は窓口の返す文にだけ残る）。ほかは出ない（窓口・テスト）。戦況の段と文字の大きさ、兵力の出る場面が変わった（下の「出る場面が変わった文言」） |
| `b566d68` | HUD の左下の枠・秘計の枚・再出撃の保護の表示・撃破の表示の内側の余白と文字の強弱（#182 #178） | 日本語を含む文字列は足していない（説明の文と、テストの名前（`HudKankaku.spec.luau`）だけ） | 出ない（テスト）。左下の見出しの欄と文字の大きさ、保護の表示の文の欄、操作の案内の文字の大きさ、撃破の表示の「撃破」と数の間が変わった（下の「出る場面が変わった文言」） |
| `55ab945` | 向かえる再編先が無く待つ帰還不能と再編中断（経路なしの待ち）の記録と、待つ間の合流先の判断の診断（#181 #102） | 帳簿の検査の問題の文（`Gundan.luau` の、待つ間に現在兵か予備兵が増えたときの問題）、出力の行と窓口 `DumpGundan` の説明の直し（`GundanService.luau`）、テストの名前（`Gundan.spec.luau`・`Hoshin.spec.luau`・`Config.spec.luau`） | 出ない（帳簿の文・出力・窓口・テスト）。場面と終わり方のコード（`Tsukodome`・`Seiatsu`・`Saikai` など）は記録の JSON の値 |
| `0051735` | ミニマップの詳細の枠の内側の左右の余白と、2〜4行目の字の色（#119 #182） | 日本語を含む文字列は足していない（説明の文と、テストの名前（`ButaiJotai.spec.luau`・`HudKankaku.spec.luau`）だけ） | 出ない（テスト）。詳細の1行の欄と札を出す間の部隊名の欄が狭まった（下の「出る場面が変わった文言」） |
| `a0057e6` | 戦闘中の台詞と秘計の知らせの枠の意匠（#182） | 日本語を含む文字列は足していない（説明の文と、テストの名前（`HikeiNotice.spec.luau`・`Serifu.spec.luau`）だけ） | 出ない（テスト）。枠の大きさと位置、知らせの文の欄は変わらない |
| `df93b01` | 奥義のストックの丸・満タンの奥義ゲージ・タッチの奥義のボタンの本数の札の色（#182 #178） | 日本語を含む文字列は足していない（説明の文と、テストの名前（`OugiHyoji.spec.luau`）だけ）。系統のコード（`Tsukaeru`・`Manten` など）は識別子 | 出ない（テスト）。本数の札の数は訳さない |
| `d3c1410` | 戦闘の HUD の操作の案内を出撃の開始と入力の種類の変化で出して消すことと、出し直す「操作」の札（#182 #178） | 「操作」の札の文（`HUDController.luau:127` の `fudaText`）、出し直すボタンの表記（`InputMap.luau:91` の `InputMap.Sosa`。キーボードは英字の H）、テストの名前と期待する文（`SosaAnnai.spec.luau`・`InputMap.spec.luau`・`Config.spec.luau`）。操作の案内のジャンプ（`b566d68` の `InputMap.luau:146`）と、表記の `InputMap.JumpLabels`（Space・A）を消した | 札とゲームパッドの表記の2つは出る（hud.md に足した）。ジャンプは hud.md から消した（下の「消した文言」）。ほかは出ない（テスト）。操作の案内の出る場面が変わった（下の「出る場面が変わった文言」） |
| `624e5ac` | スマホの戦闘の操作ボタンと秘計のボタンの意匠（#182 #178） | 日本語を含む文字列は足していない（説明の文と、テストの名前（`TouchControls.spec.luau`）だけ） | 出ない（テスト）。タッチの秘計のボタンの名前と「使用済み」の欄が狭まった（下の「出る場面が変わった文言」） |
| `a43996d` | 攻めている拠点の補充（B）と守備のいない拠点の制圧の加速（C）を本陣を除く通常拠点だけに組み合わせる比べる設定と、補充のテンポの記録の足し（#134） | 窓口 `SetHojuKumiawase` の使い方・説明・返り値、窓口 `SetHojuTempo`・`SetMushubiKasoku`・`DumpHojuTempo` の使い方・説明・返り値と誤りの文の直しと、返り値の末尾に添えるほかの比べる設定の名前（`HojuTempoService.luau`）、窓口 `DumpKyoten` の説明の直し（`KyotenService.luau`）、テストの名前（`HojuTempo.spec.luau`・`Config.spec.luau`） | 出ない（窓口・テスト） |
| `c4b7f1f` | 帳簿の試験用ステージの、相手の制圧で切れた後の再接続を比べる設定（#181 #102） | 窓口 `SetSeiatsuSaisetsuzoku` の使い方・説明・返り値と誤りの文、窓口 `DumpGundan` の説明の直しと出力の行（`GundanService.luau`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`Gundan.spec.luau`・`Hoshin.spec.luau`・`Config.spec.luau`） | 出ない（窓口・出力・テスト）。再接続の判断は前からある理由のコード（`Saisetsuzoku`・`Kikan`・`Senryoku`）を部隊に書くので、比べる設定を入れている間の再編中断の部隊の札と2行目の出る場面が変わった（下の「出る場面が変わった文言」） |
| `54b5fc5` | ステージの上忍と首領の名前の頭に、実際の軍と役目の短い表記を付けること（#119） | 表記（`Characters.luau:194,195`）と試験用の NPC の番号（`Characters.luau:119,128,137,147,156`）、窓口 `SetHonjinBunri` の返り値の直し（`HonjinBunriService.luau`）と窓口 `DumpJoninKotai` の説明（`JoninKotaiService.luau`）、テストの名前 | 表記は出る（names.md に足した）。ほかは出ない（窓口・テスト） |
| `ed7399d` | 軍団の帳簿を全ステージの共通の仕様にすることと、上忍の一時退避と再出撃の知らせ（#181） | 知らせの見出しと下の文（`GundanNotice.luau:79,81,83,85,91,93,94,96,98`）、札の退避中（`ButaiJotai.luau:185`）と2行目の再出撃待ち・再出撃不可（`ButaiJotai.luau:215,216,405`）、warn の文（`HikeiNoticeController.luau`）、窓口 `SetGundanYobihei`・`DumpGundan` の使い方・説明・返り値と出力の行（`GundanService.luau`）、テストの名前 | 知らせと札と2行目は出る（hud.md に足して直した）。ほかは出ない（warn・窓口・出力・テスト） |
| `887fc28` | 落石の岩を試合の終わりまで残す設定を既定の入にし、どちらの軍の岩でもプレイヤーがすり抜けないこと（#114） | 秘計の説明（`Hikei.luau:98`）、窓口 `SetRakusekiEizoku` の説明の直し（`RakusekiService.luau`）、テストの名前 | 説明は出る（hikei-tokugi.md を直した）。ほかは出ない（窓口・テスト） |
| `8386c6d` | PC の右下の秘計の枚・連続撃破の帯・撃破の合計の一群と、大演出の順番（#182） | 縦書きの撃破（`GekihaHyoji.luau:346`）と横書きの撃破を書く行（`GekihaHyoji.luau:358`）、使用済みの印の済（`HikeiMai.luau:43`）。秘計の枚の「使用済み」（`HUDController.luau:255`）を消した | 撃破と済は出る（hud.md に足した）。使用済みは HUD から消した（hud.md から消した） |
| `557d1a9` | 味方軍が拠点を制圧したときの「拠点制圧」の知らせと、大演出の順番の拠点の制圧（#182） | 知らせの見出しと見出しに添える数（`DaiEnshutsu.luau:137,145`）、名前の区切りの「・」とほか{N}か所と下の文（`DaiEnshutsu.luau:146,148,150`）、確認用の Attribute（`HikeiNoticeController.luau:428-431,495`）、テストの名前と期待する文（`DaiEnshutsu.spec.luau`） | 見出しと下の文は出る（hud.md に足した）。ほかは出ない（Attribute・テスト） |
| `57790bb` | スマホの秘計の枚の使用済みを「済」の札に（#182） | タッチの秘計のボタンの「済」（`TouchControlsController.luau:282` の `HikeiMai.SUMI_TEXT`。文は `HikeiMai.luau:46`）、テストの名前と誤りの文（`HikeiMai.spec.luau`）。タッチの「使用済み」（`TouchControlsController.luau:281`。`ed76ce1` の時点）を消した | 「済」は出る（hud.md の `Hud.HikeiSumi` にまとめた）。「使用済み」はタッチから消した（hud.md から消した）。テストは出ない |
| `76ef647` | 左下の体力の数と、中にいる拠点の固定札の2行目の数の強弱（#182） | 名札と固定札の2行目の「耐久」と「孤立」を部分の文字列にした（`LabelSentaku.luau:546,550`。組むのは `LabelSentaku.luau:525,527`）、固定札の2行目の RichText（`LabelSentakuController.luau:203-206`）、体力の数の RichText（`HUDController.luau:173`。数と「/」だけ）、テストの名前と期待する文（`LabelSentaku.spec.luau`） | 2行目は出る（文は同じ。hud.md の `Label.Kyoten.Detail.*` の出典を直した）。体力の数は訳さない。テストは出ない |
| `ecabfe5` | 連続撃破の札の見出しと数、秘計の枚の光と「済」の判子、危険の体力の数の色（#182） | 連続撃破の札の見出し（`GekihaEnshutsu.luau:213` の `RENZOKU_MIDASHI`。出すのは `GekihaHyoji.luau:671`）、並びの枠の RichText（`HikeiNoticeController.luau:517`）、確認用の Attribute `Moji`（`GekihaHyoji.luau:694`。「連続撃破 {count}」の `renzokuText` はこの Attribute と `SaigoGekihaWaku` だけに使う）、テストの名前と期待する文（`GekihaEnshutsu.spec.luau`・`HikeiMai.spec.luau`・`DaiEnshutsu.spec.luau`） | 見出しは出る（hud.md の `Hud.Gekiha.Renzoku` を直した）。Attribute とテストは出ない |
| `dddeaa4` | 試験用ステージの拠点5つの名前と、拠点 ID を画面に出さないこと（#181 #180） | 拠点の名前（`Haichi.luau:162-166`）、テストの名前と期待する文（`Haichi.spec.luau`・`GundanNotice.spec.luau`・`LabelSentaku.spec.luau`・`KoteiFuda.spec.luau`） | 拠点の名前の5つは、試験用ステージの名札と固定札の1行目・守備の部隊名・部隊の詳細の行き先と再編先・上忍の再出撃の知らせ・拠点制圧の知らせと、拠点 ID を添える確認用の名札（窓口の `ShowLabelId`）に出る（names.md に足した）。テストは出ない |

`1396079`・`6dcf480`・`c4cd587`（`kensho/meshy-rig`）、`9cecfaf`・`fcfa24a`（`docs/story`）、`7df908b`・`9fcbcdd`・`f400840`（`docs/i18n`）は `src/` を変えていない。
`513c0fb` の後ろの `2d6dc77`・`3647eaf`（`docs/i18n`）と、`8672eff`・`92c3baa`・`3ec2748`（`tools/place` の道具と `docs/map/iga-1.md` など）も `src/` を変えていない。
`3ec2748` の後ろの `d7ecdf4`（`docs/i18n`）も `src/` を変えていない。
`3b1f015` の後ろの `08e7138`・`5b6195e`・`6632970`（`docs/i18n`）も `src/` を変えていない。
`38641dd` の後ろの `19681f8`・`ecfb46f`（`docs/i18n`）も `src/` を変えていない。
`40ed1c1` の後ろの `78a1e0d`（`docs/i18n`）も `src/` を変えていない。
`6cb9ed4` の後ろの `d1c308f`（`docs/i18n`）も `src/` を変えていない。
`eda2f60` の後ろの `a5d7730`（`docs/i18n`）も `src/` を変えていない。
`b58efe7` の後ろの `0e2dfb9`（#102 の `docs/design.md` と `README.md`）も `src/` を変えていない。
`5172960` の後ろの `e2f15a5`（`docs/i18n`）と、`ad7a14f`・`2d617db`（#181 の `docs/design.md`・`CONTEXT.md`・`README.md`）も `src/` を変えていない。
`5724161` の後ろの `707c6d9`（`docs/i18n`）と `a38d7cd`（#181 #119 の `docs/design.md`・`README.md`）も `src/` を変えていない。
`a38d7cd` の後ろの `2dcbce7`（`docs/i18n`）も `src/` を変えていない。
`b566d68` の後ろの `e953a62`（#181 #102 の `docs/design.md`・`README.md`）と `c4ebfda`（`docs/i18n`）も `src/` を変えていない。
`3143d54`（#76）は `src/` を変えたが、日本語を含む文字列は足していない（説明の文と、視界の中に出す位置の選び方だけ）。
`40ed1c1`（#180）も `src/` を変えたが、日本語を含む文字列は足していない（説明の文と、省スペース版の固定札の文字の下限を `e3c1abe` の 14 から通常の固定札と同じ 12 に戻したことだけ）。
`c4b7f1f` の後ろの `ff42b35`・`589dfc7` と、`a7f38e8` の後ろの `2c47685`（`docs/i18n`）も `src/` を変えていない。
`df2e168`（#134 #76 の `docs/design.md`・`README.md`）は、`src/` では `HojuTempoService.luau` の説明の1行（個体の出し入れの「全体の 40 体」を「全体の個体の上限」に）だけを書き換えた。
`c4b7f1f` より後ろの `90403ad` から `7bf0b39` までは、画面に出る文を足していないので、この表に行を足さず、下の「対象外にしたもの」にまとめた。
`7bf0b39` より後ろは、画面に出る文を足すか変えた `54b5fc5`・`ed7399d`・`887fc28`・`8386c6d` だけをこの表に足し、ほかは下の「対象外にしたもの」にまとめた。
`7bf0b39` の後ろの `5470b1e`・`61eb071`（`docs/i18n`）、`32fbb03`（`.claude/settings.json`）、`74abb4b`（#181 の `docs/design.md`・`CONTEXT.md`・`README.md`）は `src/` を変えていない。
`ed76ce1` より後ろは、画面に出る文を足すか変えた `557d1a9`・`57790bb` だけをこの表に足し、ほかは下の「対象外にしたもの」にまとめた。
`ed76ce1` の後ろの `c5c5d46`（`docs/i18n`）と `03e74fb`（#182 の docs/shots の画像と docs）は `src/` を変えていない。
`9d375a1` より後ろは、画面に出る文を変えた `76ef647`・`ecabfe5` だけをこの表に足し、ほかは下の「対象外にしたもの」にまとめた。
`9d375a1` の後ろの `f16b8ef`（`docs/i18n`）と `d5e2f02`・`d76096d`（#182 の docs/shots の画像）は `src/` を変えていない。
#129 の `10a7fd4` は `src/` を変えたが、画面に出る文を足していない（下の「対象外にしたもの」）。
`10a7fd4` より後ろは、日本語を含む文字列を足した commit が無いので、この表に行を足していない。
`ead10a9`（#182）は今の文字列を固定札の新しい組み方で並べ（下の「足した文言」と「直した文言」）、`3917eff`（#182）は並びの枠の撃破の見出しの部品を分け、`2cde8a9`（#129）と `8ad28c1`（#89）は窓口と出力の文と部品の名前だけを変えた（下の「対象外にしたもの」）。
`10a7fd4` の後ろの `37bbd8c`（`docs/i18n`）と `197322d`（#119 #182 の docs/shots の画像）は `src/` を変えていない。
`8ad28c1` より後ろは、日本語を含む文字列を足した `dddeaa4` だけをこの表に足し、`80c50c6`（#129）・`642f6bf`（#181）・`0a35a4a`・`a4c216c`（#182）・`0697f7a`（#89）は下の「対象外にしたもの」にまとめた。
`8ad28c1` の後ろの `1cbfddd`（`docs/i18n`）は `src/` を変えていない。

### 対象外にしたもの

サーバーの出力（print・warn）と、窓口（DebugCommand）の説明と返り値は、プレイヤーの画面に出ないので対象外にした（「範囲」の表と同じ扱い）。
テストの名前（`*.spec.luau`）も画面に出ないので対象外にした。
`f0610c7` の再出撃の保護は、キャラクターに見える ForceField（泡）を付けるだけで、文字は出さない。
保護が切れる時刻はキャラクターの Attribute `HogoUntil` に書き、`5277aa6` から HUD がそれを読んで残りの秒数を出す。
`513c0fb` の台詞の位置の変更（保護の表示の間は上へ寄せる）は位置だけで、文言は変えていない。
`8672eff`・`92c3baa`・`3ec2748` の道具（`tools/place/iga1_kari.luau`）は、Studio のコマンドバーで流す開発用で、ゲームには入らない。
道具の出力（print・warn・error）と検査（`iga1_kari.spec.luau`）は、画面に出ないので対象外にした。
道具は文字を出す部品（GUI）を作らない。
道具が置く目印の名前は英字である（落石地点の `R1`〜`R5`、大火計地域の `D1`〜`D3`）。
目印の名前は、`3ec2748` までは hud.md の `Senjo.RakusekiChiten`・`Senjo.DaikakeiChiiki` の `{mejirushi}` に入っていた。
`2787d49` からは地点 ID として、窓口の `ShowLabelId` を入れた人の名札にだけ添える（「範囲」の表の名札の ID の表示）。
`66675f3` の旗の塗り直し（タグ `KyotenIro`）は色だけで、文字は出さない。
#76 の `6abb4d9` で足した日本語は、窓口の説明と返り値と、記録を出すときだけの出力の行だけである（`3143d54` は文字列を足していない）。
空待ちのときに視界の中に添える煙玉（`Vfx.smoke`）は灰色の玉を膨らませて消すだけで、文字は出さない。
`14f76de` で戦況の台詞は増えていない。
伊賀1・敗北確認は、`Stages.luau` の `senkyoSerifu` で伊賀第1ステージの発火の表を引くだけである。
台詞（`Serifu.luau`）も発火の表（38件）も変えていない。
`14f76de` で組み直した `SenkyoSerifu.check` の誤りの文は、定義の誤りの文（「範囲」の表）である。
「範囲」の表の出典に `SenkyoSerifu.check` が漏れていたので、`2787d49` を照らしたときに足した（`210076b` からある）。
#119 の `3b1f015` で足した窓口（`DumpButaiJotai`・`LogButaiJotai`・`SetChumoku`）の説明と返り値は、画面に出ないので対象外にした。
出力の `[部隊の状態]`・`[交戦]` の行も、同じく対象外にした。
ミニマップの部隊の進軍の三角・交戦の×・苦戦の縁・見ている味方部隊の輪は、形と色だけで文字を出さない。
苦戦の印の「!」は記号だけなので訳さず、「範囲」の表の記号だけの印に入れた。
`87339fe` のテストの期待する文と、`f666517`・`7316576` のテストの名前と失敗の文は、画面に出ないので対象外にした。
`f666517` は名札を置く順（`LabelSentaku.luau` の TIER）と説明だけを変え、名札の文は変えていない。
`7316576` は詳細を置けるかの判定（`TouchLayout.pcButaiShosaiOf`）を足し、置けない窓では詳細を隠すだけで、文字を出す部品は増やしていない。
`38641dd` で足した窓口 `SetKoteiFuda` の使い方・説明・返り値と誤りの文は、画面に出ないので対象外にした。
確認用に LocalPlayer の Attribute に書く値（`LabelSentakuKotei` の拠点 ID と、`LabelSentakuKoteiBasho` の候補の名前 `BelowStatus`・`BelowStatusLeft`・`TopRight`・`TopLeft`・`BottomCenter` と `None`・`Off`）も、画面に出ないので対象外にした。
`38641dd` のテストの名前と失敗の文も、画面に出ないので対象外にした。
固定札の左端の帯の軍の色は色だけで、文字は出さない（`dec3c0e` から。前は縁の色）。
名札の左端の帯の色（拠点は軍の色、秘計の地点は旗の布と枠の色。`dec3c0e` から）も、色だけで文字を出さない。
`e3c1abe` で直した窓口 `SetKoteiFuda` の使い方・説明・誤りの文と、足した `compact` の返り値も、画面に出ないので対象外にした。
`f49ac82` で `LabelSentakuKoteiBasho` の候補の名前に足した `FreeSpace` と、`e3c1abe` で足した LocalPlayer の Attribute `LabelSentakuKoteiCompact` の値（true・false）も、確認用で画面に出ないので対象外にした。
`f49ac82` と `e3c1abe` のテストの名前と失敗の文も、画面に出ないので対象外にした。
`f49ac82` のタッチの操作ボタンの最小寸法（#144）は、低い画面でも操作ボタンと秘計のボタンの短い辺を 44 ピクセルより小さくしないだけで、ボタンの文と文字の大きさは変えていない。
`b0107c5`・`a37c59c`・`6cb9ed4` のテストの名前と失敗の文も、画面に出ないので対象外にした。
`b0107c5` はタッチの配置の固定札の置き場所の判定だけを変え、固定札の大きさ・文字の大きさ・縮める倍率・文は変えていない。
`a37c59c` は見ている味方部隊の選び方だけを変え、詳細の文と、詳細を置けるかの判定は変えていない。
`6cb9ed4` で持ち込みに書いた秘計 ID（`Chohatsu` など）は識別子で、画面には秘計の名前（hikei-tokugi.md の `Hikei.*.Name`）を出す。
`eda2f60` のテストの名前と失敗の文も、画面に出ないので対象外にした。
`eda2f60` は、試験用ステージの持ち込みの秘計 ID と説明の文だけを変えた。
秘計を使う条件・敵軍全体の使用間隔（`Config.luau` の HikeiHandan 節の UseInterval。30 秒）・効果の数値と、知らせの文は変えていない。
`b0367d1` で直した窓口 `SetChumoku` の使い方・説明・返り値は、画面に出ないので対象外にした。
見ている対象の候補の ID（上忍の ID の頭に `Minimap.JONIN_CHUMOKU_PREFIX` の `Jonin:` を付けた値）は、Player の Attribute に書く確認用の値で、画面に出ない。
ミニマップの輪の上とワールドの見ている対象の上の印は「◆」の1字だけで、ほかの文字を出さない（ワールドの印は BillboardGui `Mark`）。
`b0367d1`・`67ba100` のテストの名前と失敗の文も、画面に出ないので対象外にした。
`67ba100` は見ている味方部隊の選び方だけを変え、詳細の文と、詳細を置けるかの判定は変えていない。
`19b5547` の窓口（`SetSoloShibo`・`SetHeiryoku`・`DumpHeiryoku`）の文と、出力の `[Saishutsugeki]` の行は、画面に出ないので対象外にした。
ソロの初回死亡敗北の切り替え（`Config.luau` の Stage 節の SoloShiboHaiboku）と、workspace の Attribute `SoloShibo` は、文字を出さない。
`19b5547` のテストの名前も、画面に出ないので対象外にした。
`11e219d` の `Gundan.luau` は、どのサービスからも require されず、テストだけが読む（ゲームにつながないモジュール。#181）。
問題の文と断る理由は画面に出ないので対象外にし、「範囲」の表に軍団の帳簿の文として入れた。
同じ commit で `CONTEXT.md` に足した軍団・現在兵・予備兵・残兵力・総兵力・損耗・再編・再起・退場は、まだ画面に出ないので glossary.md に足していない。
`07c4000` の加算のまとまりの「+{N}」は数なので訳さず、「範囲」の表の数と時間に入れた。
`07c4000` で `CONTEXT.md` に足した節目は、語としては画面に出ない（大見出しは「100撃破」などの文）ので、glossary.md に足していない。
`07c4000` のテストの名前も、画面に出ないので対象外にした。
`b58efe7` の窓口（`AddGekihasu`・`SetEnshutsuKeigen`・`SetHealth`・`SetGekihasu`）の文と、窓口 `LogSound` を入れたときの `[Sound]` の行は、画面に出ないので対象外にした。
演出の軽減（Player の Attribute `EnshutsuKeigen` の On・Off）と、確認用に撃破の表示の Attribute に書く値（`KasanKaisu`・`SaigoFushime` など）も、画面に出ないので対象外にした。
撃破の表示の帯・縁・斜めの線・光・斬線・墨の扇形・金色の切り返しは、形と色だけで文字を出さない。
残像は、撃破数の数字と節目の文の写しである。
撃破の音は Sounds.luau に登録済みの音を使い、素材の出典の記録は増えていない。
#102 の `dd6b51b` で足した窓口（`DumpRiyu`・`WarpButai`）の使い方・説明・返り値と、直した窓口（`DumpJonin`・`SetJoninPosition`）の説明は、画面に出ないので対象外にした。
部隊の Attribute の Riyu と、部隊を失った上忍の Jotai・Riyu は識別子のコードで、画面には理由の文（hud.md の `Minimap.Shosai.Idou.*`・`Minimap.Shosai.Taiki.*` など）を出す。
部隊の Mokuhyo と、部隊を失った上忍の Ikisaki は拠点の名前（名前の無い拠点は拠点 ID。`dddeaa4` から試験用ステージの拠点も名前を持つので、今のステージでは名前）で、詳細の2行目の目指す拠点と合流先に入る。
迎え撃ち（Geigeki）と目的地の差し替え（Sashikae）の理由は文を持たず、今までどおり `Minimap.Shosai.Jotai.Geigeki`・`Minimap.Shosai.Jotai.ShingunTo` で出す。
`fc71390`・`5172960` のテストの名前と期待する文も、画面に出ないので対象外にした。
部隊の確認用の印（ButaiService の目印）の文は部隊 ID と兵数だけで、#102 でも変わっていない。

#134 の `bb67abf`・`ca8afa4` で足した窓口（`SetShiboIchi`・`DumpGensho`・`LogGensho`）の説明と返り値と出力の `[Kyoten]` の行、#109 の `16b28ae` で直した窓口 `SetSoloShibo` の返り値は、画面に出ないので対象外にした。
#181 の `5b914bc`・`51157a7`・`669ac74`・`0ec31c3` で足した帳簿の問題の文、`GundanService.luau` の出力の行と窓口（`DumpGundan`・`LogGundan`・`GundanSaikiNow`・`GundanSonmoYobihei`）の説明と返り値、`5fb7610`・`0ec31c3` の warn の文も、画面に出ないので対象外にした。
#182 の `08d6b03` で足した窓口 `SetSoheiryoku` の使い方・説明・返り値も、画面に出ないので対象外にした（窓口が書く試験用の総兵力は、画面には数として出る）。
軍団の状態と理由は Attribute のコード（`GundanJotai` の `Kikan` など、`GundanRiyu`）で複製し、画面の文には `ButaiJotai.luau` の札の文だけが出る（`GundanRiyu` は今の画面では読まない）。
`29050e3` の使用済みの線の印と、`08d6b03`・`65639bd` の戦況の帯・切り込み・ゲージの色は、文字ではないので訳さない。
#134 の `20e6788` で足した窓口（`SetHonjinBunri` など）の説明と返り値と出力の文、#181 の `d76d6e0` で足した出力の行と窓口の説明の直し、#182 の `7bbfe62` で直した窓口 `SetSoheiryoku` の説明と返り値も、画面に出ないので対象外にした。
`7bbfe62` の「試験値」の札は、窓口で試験値を書いた間だけ出す開発確認用の文なので、「範囲」の表に入れた（名札の ID の表示と同じ扱い）。
#134 の `ff7da0a` で足した窓口（`SetHonjinShubiTsuiseki`・`SetShuryoGeigeki`）の使い方・説明・返り値と誤りの文、直した窓口 `DumpShuryosen` の説明、出力の `[HonjinBunri]` の行と warn の文は、画面に出ないので対象外にした。
守備の下忍の追跡と戻り、首領の迎え撃ちは動きだけで、文字を出さない（どちらも既定は切で、B の出撃の敵軍の本陣だけに効く）。
#181 の `43d9dfb` で直した窓口 `SetHoshinAI` の説明と、足した帳簿の検査の問題の文（`Gundan.luau`）も、画面に出ないので対象外にした。
同じ commit で軍団の様子に足した Attribute `GundanButai`（上忍が率いる部隊 ID）は、ミニマップの詳細が照らし合わせに使う値で、画面に出ない。
部隊の理由の `Erabinaoshi` は識別子のコードで、画面には待つ理由の文（hud.md の `Minimap.Shosai.Taiki.Erabinaoshi`）を出す。
`ff7da0a`・`43d9dfb` のテストの名前と期待する文も、画面に出ないので対象外にした。

#76 の `663c951` で足した窓口（`SetMaxKotai`・`StartKotaiFuka`・`DumpKotaiFuka`）の使い方・説明・返り値と誤りの文、直した窓口 `DumpGeninKotai`・`DumpKotaiHaibun` の説明、warn の文は、画面に出ないので対象外にした。
下忍の個体の上限の切り替えと負荷の記録は数と出し入れだけで、文字を出さない（`663c951` では既定の上限を変えていない）。
#134 の `087062e` で足した窓口（`SetHojuTempo`・`SetMushubiKasoku`・`DumpHojuTempo`・`LogHojuTempo`）の使い方・説明・返り値と誤りの文、直した窓口 `DumpKyoten`・`DumpGensho` の説明、出力の `[HojuTempo]` の行と warn の文も、画面に出ないので対象外にした。
補充の間隔と兵数、守備のいない拠点の減りの切り替えは動きと耐久の数だけで、文字を出さない（どちらも既定は切）。
`HojuTempo.luau` の場面と終えた理由のコード（`Sento`・`Machi` など）は記録の JSON の値で、画面に出ない。
#119 の `35e5a2b` で消した所在の計算（`Minimap.shozaiOf`）と `Config.luau` の Minimap 節の ShozaiNearDistance は、見出しの所在の文と一緒に無くなった（hud.md から消した。下の「消した文言」）。
同じ commit の守備の部隊名の結び（`ButaiJotai.luau` の `SHUBI_NAME` の「の守備」）は、前の `{shubiKyoten}の守備` を値に分けただけで、部隊名の文（hud.md の `Minimap.Shosai.ButaiName.Shubi`）は変わらない。
2行目を出さない間の詳細の `Jotai` の Visible（false）と、3行の枠の高さ（200×60px）は、確認用に読める値で、文字を出さない。
#180 の `6c866dd` は名札の説明を出すかの判定（`LabelSentaku.usable`）だけを変え、`LabelSentaku.explains` を消した。名札の文と、拠点の名札と固定札、地点 ID を出さない決まりは変えていない。
#182 #109 の `2a0f0a5` で直した窓口 `SetSoheiryoku` の説明と、兵力差を書く返す文は、画面に出ないので対象外にした（「範囲」の窓口の返す文）。
同じ commit で足した workspace の Attribute `SoloShiboHaiboku`（次の出撃の切り替え）と、確認用に残した戦況の枠の Attribute の Sa（兵力差の数）は、画面に文字を出さない。
`2a0f0a5`・`b566d68` で足した HUD の間隔の決まり（`HudKankaku.luau` の WakuYoko・Kumi など）は余白の値で、文字を出さない。
`b566d68` の見出しと操作の案内の金属の色（`HudIsho.Color.Kinzoku`）とゲージの縁の色も、色だけで文字を出さない。
`663c951`・`35e5a2b`・`6c866dd`・`087062e`・`2a0f0a5`・`b566d68` のテストの名前と期待する文も、画面に出ないので対象外にした。

#181 #102 の `55ab945`・`c4b7f1f` で足した窓口 `SetSeiatsuSaisetsuzoku` の使い方・説明・返り値と誤りの文、直した窓口 `DumpGundan` の説明、`GundanService.luau` の出力の行と、帳簿の検査の問題の文（`Gundan.luau`）は、画面に出ないので対象外にした。
経路なしの待ちの場面と終わり方のコード（`Tsukodome`・`Seiatsu`・`Saikai` など）と、再接続の記録のコード（`Saisetsuzoku`・`Taikyaku`）は、記録の JSON の値で画面に出ない。
比べる設定の切り替え（`Config.luau` の Gundan 節の SeiatsuSaisetsuzoku）は動きだけを変え、文字を出さない（既定は切）。
#134 の `a43996d` で足した窓口 `SetHojuKumiawase` と、直した窓口（`SetHojuTempo`・`SetMushubiKasoku`・`DumpHojuTempo`・`DumpKyoten`）の使い方・説明・返り値と誤りの文も、画面に出ないので対象外にした。
補充と減りを効かせる拠点の対象（`Zenbu`・`Kyoten`）は設定の値で、文字を出さない（既定は今までどおり）。
#182 #178 の `d3c1410` で足した操作の案内の Attribute（`AnnaiKaisu`・`AnnaiRiyu`・`AnnaiHyoki` と、その値の `Shutsugeki`・`Nyuryoku`・`Fuda`・`Keyboard`・`Gamepad`）は、確かめる用の値で画面に出ない。
案内を出す秒数（`Config.luau` の SosaAnnai 節）と、案内を薄くして消す動きは、文字を出さない。
`0051735`・`a0057e6`・`df93b01`・`624e5ac` の余白の値（`HudKankaku.luau` の SemaiWakuYoko）、地と縁と色の値（`HudIsho.luau` の shirase・jotaiIroOf・NibuKinzoku・Mai）、`OugiHyoji.luau` の系統のコード、タッチの秘計のボタンの使用済みの線の印は、文字を出さない。
`55ab945`・`0051735`・`a0057e6`・`df93b01`・`d3c1410`・`624e5ac`・`a43996d`・`c4b7f1f` のテストの名前と期待する文も、画面に出ないので対象外にした。

#182 #178 の `90403ad` は、ストックの無い奥義のタッチのボタンの縁の濃さだけを変え、文と欄の幅は変えていない。
#182 #178 #144 #119 の `e2692ce` は、HUD の部品と部品の間と画面の端からの余白の値を `HudKankaku.luau` に役割ごとの名前で今の値のまま置いただけで、文・欄の幅・位置を変えていないので対象外にした。
#182 #180 の `dec3c0e` は、名札と固定札の枠の意匠と、軍の色の帯（`Stripe`。名札は幅 3、固定札は幅 4）だけを変え、文と欄の幅は変えていない。
#182 の `13abb33` で足した窓口 `SetJokyoIchidan` の使い方・説明・返り値と誤りの文は、画面に出ないので対象外にした。
1段案かを読む Attribute（workspace の `JokyoIchidan` と、枠の `Ichidan`）は確かめる用の値で、比べる設定の切り替え（`Config.luau` の BattleStatus 節の Ichidan）は並べ方だけを変え、文字を出さない（既定は切）。
#76 の `1466205`・`a7f38e8` で足した負荷の記録の窓口 `DumpKotaiFuka` の説明と返り値、出力と記録の文（クライアントの記録を書く LocalPlayer の Attribute `KotaiFukaClient` の JSON を含む）と、`InputController.luau` の warn の文は、画面に出ないので対象外にした。
`e2692ce`・`dec3c0e`・`13abb33`・`1466205` のテストの名前と期待する文も、画面に出ないので対象外にした。

#134 の `ffc0171` で直した窓口（`SetHojuTempo`・`DumpHojuTempo`・`DumpKyoten`）の説明と、今の補充（A）を書く返り値の文（`SetHojuTempo`・`SetHojuKumiawase`）、足した出力の `[GeninKotai]` の行（空待ちになったときの補充の待ちからの秒。窓口 `LogSpawn` を入れたときだけ print する）は、画面に出ないので対象外にした。
守備の補充の決まり（守備が 0 になってから `Config.luau` の Kyoten 節の HojuMachi 0.5 秒で、1回に HojuHeisu 6 兵まで）と、空待ちの待ち（GeninKotai 節の KaramachiWait 0.5 秒）は、守備の兵数と個体を出す早さだけを変え、文字を出さない（補充は耐久を戻さず、名札の耐久の文の作りも変わらない）。
補充のテンポの記録に足した `hyoji`・`hyojiKind` と、`DumpKyoten` の `hojuIn` の返し方は、記録と窓口の JSON の値で、画面に出ない。
#76 の `fc6fe19` で直した窓口（`SetMaxKotai`・`DumpKotaiFuka`）の説明も、画面に出ないので対象外にした。
個体の上限の既定（GeninKotai 節の MaxKotai）を 40 から 60 にし、先読みとプールに置ける数（KotaiPool 節の Prewarm・MaxIdle）を上げたのは、出す下忍の個体の数だけで、文字を出さない（下忍は頭上に名前を出さない。「範囲」の表の下忍と上忍の頭上の名前）。
`ffc0171`・`fc6fe19` のテストの名前と期待する文も、画面に出ないので対象外にした。
#134 の `7bf0b39` で直した窓口 `DumpHojuTempo` の説明（守備が 0 になってから補充までの秒 `machi`）と、出力の `[GeninKotai]` の行（空待ちに数えた補充の待ちの秒）も、画面に出ないので対象外にした。
補充した拠点の中に出撃メンバーがいるときに個体の出し入れの次の判断を早めることと、守備のいない減りを Kyoten 節の MushubiKankaku 0.5 秒ごとにまとめて耐久に書くことは、個体の出る早さと耐久を書く間隔だけを変え、文字を出さない（名札の耐久の文の作りは変わらない）。
補充のテンポの記録に足した `machi` と、`DumpKyoten` の `hojuIn` を返さない拠点（孤立した拠点と、補充を受ける守備の部隊が範囲の外で生きている拠点）は、記録と窓口の JSON の値で、画面に出ない。
`7bf0b39` のテストの名前と期待する文も、画面に出ないので対象外にした。

#127 の `599dc17` は、リザルトのボタンを勝敗で選ぶ関数（`ResultMessage.buttonsOf`）と並べ方だけを足し、ボタンの文は変えていない（関数が返す `Retry`・`ReturnToLobby` はボタンの識別子で、画面に出ない）。
#134 の `d05558b` で直した窓口（`DumpKyoten`・`SetKyotenTaikyu`・`SetKyotenGun`）の説明は、画面に出ないので対象外にした。
伊賀1系の敵軍の拠点の耐久の上限（`Config.luau` の Kyoten 節の StageTaikyu）は数だけで、名札の文は変えていない（見積もりは 120/120 で数え直した）。
#119 の `54b5fc5` で直した窓口 `SetHonjinBunri` の返り値（「首領 敵首領」の重なりを外した）と、窓口 `DumpJoninKotai` に足した名札の文 `nafuda` の説明は、画面に出ないので対象外にした。
試験用の NPC の番号（`Characters.luau` の bango）は、戦場の名前（names.md の `Senjo.NameBango` の `{bango}`）に入る数で、行を分けていない。
#114 の `15ec333` で足した窓口 `SetRakusekiEizoku`・`DumpRakuseki` の使い方・説明・返り値と誤りの文（残さない理由の文と「期限なし」を含む）は、画面に出ないので対象外にした（`887fc28` で既定を入にした説明の直しも同じ）。
落石の岩を試合の終わりまで残すことと、どちらの軍の岩でもプレイヤーがすり抜けないこと（`887fc28` の `CollisionGroups.luau`）は、動きと当たりだけで文字を出さない。
#113 の `f04599e` で足した窓口 `DumpFukuhei` の説明、#102 の `5241b07` で直した窓口 `DumpHoshin`・`DumpEnemies` の説明、#113 の `f06d019` で直した窓口 `DumpHoshin` の説明は、画面に出ないので対象外にした。
伏兵の奇襲のきっかけ（敵軍の上忍か首領の本人が近づいたとき）と、撤退の判断・帰り道の交戦・道のりの測り方（`5241b07`・`e366ca6`・`336d2ee`・`f06d019`）は動きだけで、伏兵の札（hud.md の `Senjo.Fukuhei`）と理由の文は変えていない。
#181 の `ed7399d` で足した窓口 `SetGundanYobihei` の使い方・説明・返り値と、直した窓口 `DumpGundan` の説明、`GundanService.luau` の出力の行と、`HikeiNoticeController.luau` の warn の文は、画面に出ないので対象外にした。
知らせの種類と様子のコード（`Taihi`・`Saishutsugeki`・`Fuka`・`Tettai`・`Ikiteru`）は Remote と窓口の JSON の値で、画面には `GundanNotice.luau` の文（hud.md の `GundanNotice.*`）を出す。
札を重ねない表（`ButaiJotai.luau` の `FUDA_DOUGI` の `Saikimachi = "再出撃"`）は、2行目と札を照らすための値で、画面に出ない。
再起の体力（`Config.luau` の Gundan 節の SaikiHealth）を上限の 0.5 から 1 にしたのは、数だけで文字を出さない。
`5291137`（#181）は、説明の「帳簿を使う試験用ステージだけ」を「帳簿を使うステージ（今は全ステージ）」に直しただけで、文は変えていない。
#129 の `b26ab03`・`eeee3c6` で足した窓口 `SetMichiShoheki`・`DumpMichiShoheki` の使い方・説明・返り値と誤りの文、作るときの問題の文（`MichiShoheki.luau`）、出力と warn の文と、`bf77582` で足した窓口 `DumpJoninAruki` の説明と、直した窓口 `SetJoninPosition` の説明は、画面に出ないので対象外にした。
道の障壁の岩壁と柵は、形と当たりだけで文字を出さない。
#134 の `bab7f6b` で直した窓口（`DumpKyoten`・`DumpGensho`）の説明と、足した warn の文は、画面に出ないので対象外にした。
守る者のいない拠点をすぐ制圧することは、耐久の数と所属だけを変え、名札の文は変えていない。
#119 の `c5be953` で直した窓口 `PlaySerifu` の返り値（話者の名前を添えた）は、画面に出ないので対象外にした。
頭上の名札をずらした段は、確認用に LocalPlayer の Attribute `NafudaZurashi` に書く値で、画面に出ない。
#182 の `8386c6d` の大演出の順番（`DaiEnshutsu.luau`・`DaiEnshutsuKanri.luau`）と、確認用の Attribute（`HaraiKaisu`・`SaigoHaraiKatachi` など）は、画面に文字を出さない。
連続撃破の札の段階の色、墨の払い・短い朱の斬線・金の飛沫、自分の秘計の払いと金の線、琥珀の短い斜線は、形と色だけで文字を出さない。
`85242cb`（#182）は、`MinimapController.luau` の説明の1行（詳細を出さない窓の高さを 536 から 562 に）だけである。
#89 の `4efb0c2`・`ed76ce1` で直した窓口（`DumpKosen`・`DumpKosenKotai`・`SetKosenAggro`）の説明と、出力の `[GeninKotai]` の行は、画面に出ないので対象外にした。
個体戦（`Kotaisen.luau`）は下忍の個体の動きと兵数だけを変え、文字を出さない（下忍は頭上に名前を出さない。「範囲」の表の下忍と上忍の頭上の名前）。
`599dc17`・`d05558b`・`54b5fc5`・`15ec333`・`f04599e`・`5241b07`・`ed7399d`・`b26ab03`・`e366ca6`・`887fc28`・`bab7f6b`・`c5be953`・`f06d019`・`bf77582`・`8386c6d`・`4efb0c2`・`ed76ce1` のテストの名前と期待する文も、画面に出ないので対象外にした。

#114 の `cc09ee9`・`315c3c3` は、落石の岩の形（切り立った柱の上に丸い頂を載せる。`Config.luau` の Rakuseki 節の Iwa）と、岩を置くときに並びの中に立っていた体を岩の外へ移すこと（`RakusekiService.luau`）だけで、日本語を含む文字列を足していない（落石の説明 `Hikei.Rakuseki.Description` は変えていない）。
#182 の `557d1a9` で足した確認用の Attribute（`PlayerGui.HikeiNotice.List` の `SeiatsuKaisu`・`SaigoSeiatsu`・`SaigoSeiatsuKatachi`・`SaigoSeiatsuKiki`・`SeiatsuUchikiriKaisu` と、知らせの枠の `KieruJikoku`）は、画面に出ない（`SaigoSeiatsu` には下の文と同じ文を書くが、確かめる用の値である）。
大演出の順番に足した拠点の制圧（`DaiEnshutsu.luau` の Seiatsu）と、制圧の知らせの墨の払い・金の線・金の飛沫は、形と色だけで文字を出さない。
#182 の `593a441` の固定札の耐久のゲージ（`LabelSentaku.taikyuWariaiOf` と `LabelSentakuController.luau`）は、形と色だけで文字を出さない（1行目の欄の高さが変わった。下の「出る場面が変わった文言」）。
#182 の `57790bb` の「済」の札の大きさと位置（`HikeiMai.touchSumiOf`）は、文字の大きさと札の寸法だけである（文は `Hud.HikeiSumi`）。
`03e74fb`（#182）は、docs/shots の画像と docs だけである。
#129 の `9d375a1` は、道の障壁の次の点の選び方（`MichiShoheki.luau`）と、道具のテスト（`tools/place/iga1_michi.spec.luau`）と docs だけで、日本語を含む文字列を足していない。
`cc09ee9`・`315c3c3`・`557d1a9`・`593a441`・`57790bb`・`9d375a1` のテストの名前と期待する文と誤りの文（`HikeiMai.spec.luau` の「済」の大きさの確かめなど）も、画面に出ないので対象外にした。

#89 の `0376b69` で直した窓口 `DumpKosenKotai` の説明（今の個体戦の1撃 `ichigeki` と、体力の満ちた下忍を倒す回数 `kaisu` を返す）は、画面に出ないので対象外にした。
個体戦の1撃の倍率（`Kotaisen.strengthOf` と `Config.luau` の Zensen 節の GunStrength）は、下忍の個体の動きと兵数だけを変え、文字を出さない。
#182 の `1fc2032` で足した確認用の Attribute（撃破の表示の `PlayerGui.HUD.Gekihasu` の `FudaOkiba` と、`PlayerGui.HikeiNotice.List` の `GekihaWakuKaisu`・`SaigoGekihaWaku`・`GekihaWakuMieru`）は、画面に出ない（`SaigoGekihaWaku` には札の文を「連続撃破 N」の形で書くが、確かめる用の値である）。
並びの枠の琥珀の左端の帯と、危機の知らせを先にする決まり（`DaiEnshutsu.gekihaWakuOf`）は、形と色と出す条件だけである。
#182 の `ecabfe5` で足した確認用の Attribute（連続撃破の札の `Moji`）も、画面に出ない。
窓の残りの金の細線、自分の秘計を使った枚の金の光と「済」の判子（`HikeiMai.sumiPopOf`）、危険の体力の数の薄い赤（`DaiEnshutsu.kikenTairyokuOf`）は、形と色と大きさの動きだけで、文字を出さない。
#182 の `76ef647` の固定札の2行目と体力の数の色（`HudIsho.Color` の `MikataMoji`・`TekiMoji`・`KoritsuMoji`、`ecabfe5` の `KikenMoji`）も、色だけである。
`d5e2f02`・`d76096d`（#182）は、docs/shots の画像だけである。
#129 の `10a7fd4` で直した窓口（`DumpJoninAruki`・`DumpJonin`・`DumpHoshin`）の説明と返り値（`Kirihanashi`・`tsujiru`・`iwagoshi`・`kikanSaki`・`riyu`・`todomaru`・`kirihanashi`）と、`MichiShohekiService.luau` の warn の文は、画面に出ないので対象外にした。
部隊へ戻る道を落石の岩に切られた上忍（`kirihanashi`）は部隊を率いたままなので、ミニマップの詳細に渡す上忍の Attribute（`Jotai`・`Riyu`・`Ikisaki`）は今までどおり部隊を失った上忍にだけ書き、詳細の文と出る場面は変わらない（合流先の判断の理由は窓口だけで読む）。
上忍の帰還の迂回路（`MichiShoheki.luau`）と合流先の判断の測り始め（`Hoshin.luau` の `hashi`）は、上忍の動きだけを変え、文字を出さない。
`76ef647`・`0376b69`・`1fc2032`・`ecabfe5`・`10a7fd4` のテストの名前と期待する文も、画面に出ないので対象外にした。
#129 の `2cde8a9` で足した窓口 `DumpMichiShoheki` の返す値の項目（`haba` の `itadaki`・`sebameTakasa` と、`kabe` の `itadaki`）と、壁の部品の名前（`Saku1`・`Iwakabe1` などと、頂の `…Itadaki`。Instance の名前）は、画面に出ないので対象外にした（窓口の説明と warn の文は変えていない）。
#182 の `3917eff` で足した確認用の Attribute（`PlayerGui.HikeiNotice.List` の `GekihaWakuPop`・`GekihaWakuKazariKaisu`・`SaigoGekihaWakuKazari` と、`PlayerGui.TouchControls` の `HikariKaisu`・`SaigoHikariKatachi`・`SaigoSumiPop`）は、画面に出ない（`SaigoGekihaWakuKazari` の Harai・Shu・Shibuki は飾りの名前）。
#182 の `ead10a9` の状態の札の識別子（`Koritsu`・`Hyoroko`。部品の名前と、兵糧庫の定義が無いときだけ札に書く代わりの `Hyoroko`）と、並べ方を見分ける文（`LabelSentakuController.luau` の `kumiKeyOf`）は、画面に出ない（代わりの `Hyoroko` は、兵糧庫の定義がある今のゲームでは出ない）。
#89 の `8ad28c1` で直した窓口 `DumpKosenKotai` の説明（`tairyoku`・`tairyokuHeikin`・`hokaHeikin`・`hikitsugi`）と、出力の `[GeninKotai]` の倒れさせた行に足した引き継ぎの割合（窓口 `LogSpawn` を入れたときだけ print する）は、画面に出ないので対象外にした。
`2cde8a9`・`3917eff`・`ead10a9`・`8ad28c1` のテストの名前と期待する文（`MichiShoheki.spec.luau`・`GekihaEnshutsu.spec.luau`・`HikeiMai.spec.luau`・`KoteiFuda.spec.luau`・`LabelSentaku.spec.luau`・`Kotaisen.spec.luau` など）も、画面に出ない。
#129 の `80c50c6` は、道の障壁の柵と岩壁の面の高さ（`Config.luau` の MichiShoheki 節の値と説明。「範囲」の表の2行より後ろ）と、`MichiShohekiService.luau`・`MichiShoheki.luau` の説明だけを変え、日本語を含む文字列を足していない。
#181 の `642f6bf` は、`GundanNotice.spec.luau` の注釈（名前の無い拠点の ID を出していたときの文を Studio でまねて測った幅）だけである（上の「対処案」の後の段落の見積もりのずれ）。
#182 の `0a35a4a` の顔の丸い絵の並べ方（`TairyokuWaku.luau`）は形と位置だけで文字を出さず、確認用の Attribute（左下の枠の `Status` の `KaoChara`・`KaoMieru`）は画面に出ない（`KaoChara` には操作キャラクターの ID を書く）。
#182 の `a4c216c` は、並びの枠の撃破の見出しの箱を測った幅より 6px 広く取ること（`GekihaEnshutsu.SHIRASE_MIDASHI_YOYU`）だけで、文と数の位置は変えていない。
#89 の `0697f7a` で足した窓口 `DumpKosenKotai` の項目（`sogo`・`oikake`・`nerawareHoka`・`osen`・`kae`・`kirikomiByo`・`oikakeByo`・`sogoByo`・`todokuByo` と、個体ごとの `nerawareta`・`sogo`・`oikake`）の説明は、画面に出ないので対象外にした。
`dddeaa4`・`642f6bf`・`0a35a4a`・`a4c216c`・`0697f7a` のテストの名前と期待する文（`Haichi.spec.luau`・`GundanNotice.spec.luau`・`TairyokuWaku.spec.luau`・`GekihaEnshutsu.spec.luau`・`HudKankaku.spec.luau`・`Kotaisen.spec.luau` など）も、画面に出ない。

### 出典の行のずれ

6つの画面の表の237行は、`c4cd587` でも出典の行に同じ文言がある。
変わったファイルのうち表の出典にあるのは `KyotenService.luau:143,144` だけで、変更は266行より後ろなのでずれない。
「範囲」の表の `src/shared/Config.luau:1652,1664` は、`f0610c7` で Stage 節に11行増えたので、`c4cd587` では1663行と1675行にずれた。

`5277aa6`・`513c0fb`・`3ec2748`・`2787d49`・`3b1f015`・`6632970`・`38641dd`・`40ed1c1`・`6cb9ed4`・`eda2f60`・`5172960`・`0ec31c3` では、出典にある行が次のようにずれた（文言は同じ。`5172960` の列の撃破数だけは、`b58efe7` で文言が替わった。`0ec31c3` の列の士気のゲージの名前は、`08d6b03` で別のファイルに移った）。表の出典は `210076b` の時点のまま残す。

| 出典（`210076b`） | `5277aa6` の行 | `513c0fb` の行 | `3ec2748` の行 | `2787d49` の行 | `3b1f015` の行 | `6632970` の行 | `38641dd` の行 | `40ed1c1` の行 | `6cb9ed4` の行 | `eda2f60` の行 | `5172960` の行 | `0ec31c3` の行 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `HUDController.luau:60`（操作の案内） | 71 | 72 | 72 | 72 | 72 | 72 | 73（保護の表示の大きさの説明が1行増えた） | 73 | 73 | 73 | 97（`b58efe7` で先頭の説明と、左下の枠の寸法の値が増えた） | 99（`29050e3` で先頭の説明が2行増えた） |
| `HUDController.luau:160`（使用済み） | 174 | 175 | 175 | 175 | 175 | 175 | 176 | 176 | 176 | 176 | 198 | 211（さらに秘計の枚の型と、地と縁の透明度と線の傾きの値が増えた） |
| `HUDController.luau:246`（体力） | 291 | 292 | 292 | 292 | 292 | 292 | 293 | 293 | 293 | 293 | 334 | 349 |
| `HUDController.luau:252`（奥義） | 297 | 298 | 298 | 298 | 298 | 298 | 299 | 299 | 299 | 299 | 341 | 356 |
| `HUDController.luau:276`（撃破数） | 322 | 323 | 323 | 323 | 323 | 323 | 324 | 324 | 324 | 324 | 無い（`b58efe7` で `GekihaHyoji.luau:1108` の「撃破」に替わった。下の「直した文言」） | 無い |
| `Config.luau:1652,1664`（「範囲」の表） | 1676・1688（Stage 節に足場の検査の数値が13行増えた） | 1676・1688 | 1676・1688 | 1695・1707（`6abb4d9` で GeninKotai 節の型に3行、`2787d49` で LabelSentaku 節の型などに16行増えた） | 1703・1715（Minimap 節の型に8行増えた） | 1703・1715 | 1708・1720（LabelSentaku 節の型に5行増えた） | 1708・1720 | 1709・1721（`a37c59c` で Minimap 節の型に1行増えた） | 1709・1721 | 1772・1784（`b0367d1` と `67ba100` で Minimap 節の型に7行、`19b5547` で Stage 節の型と値に5行、`11e219d` で Gundan 節の型に11行、`07c4000` で GekihaEnshutsu 節の型に35行、`fc71390` で Hoshin 節の型に5行増えた） | 1775・1787（`bb67abf` で Kyoten 節の型に2行、`08d6b03` で BattleStatus 節の型に1行増えた） |
| `Stages.luau:73`（`Stage.Test.Name`） | 73 | 73 | 76（`66675f3` で Iga1 の節に3行増えた） | 102（`14f76de` でステージの型に3行と Iga1Haiboku の節に22行、`2787d49` で型の説明に1行増えた） | 102 | 102 | 102 | 102 | 102 | 102 | 102 | 127（`761741f` でステージの型に3行と、伊賀1・軍団の帳簿の節に22行増えた） |
| `Stages.luau:56`（`Stage.Iga1.Name`） | 56 | 56 | 56 | 60（`14f76de` でステージの型に3行、`2787d49` で型の説明に1行増えた） | 60 | 60 | 60 | 60 | 60 | 60 | 60 | 63（`761741f` でステージの型に3行増えた） |
| `Characters.luau:33-36,41-44,53-124`（names.md のクラン・奥義・キャラクターの名前と頭文字の21行） | 同じ | 同じ | 同じ | どれも1行後ろ（`14f76de` で先頭の説明が1行増えた） | `2787d49` と同じ | `2787d49` と同じ | `2787d49` と同じ | `2787d49` と同じ | `2787d49` と同じ | `2787d49` と同じ | `2787d49` と同じ | `2787d49` と同じ |
| `MinimapController.luau:321`（本・糧・孤） | 321 | 321 | 321 | 321 | 400（部隊の状態の描き方と、詳細の作りを足した） | 405（`7316576` で先頭の説明に3行と require に2行増えた） | 405 | 405 | 406（`a37c59c` で先頭の説明が1行増えた） | 406 | 435（`b0367d1` で先頭の説明と、見ている対象の印と詳細の見出しの値と型などが増えた） | 445（`5e0f6d3` で先頭の説明と require と、札の色と縁の値が増えた） |
| `MinimapController.luau:552`（北） | 552 | 552 | 552 | 552 | 968 | 980（さらに詳細を置く関数に7行増えた） | 980 | 980 | 983（さらに見ている味方部隊を決める関数（`chooseChumoku`）の前と中の説明に1行ずつ増えた） | 983 | 1183（`b0367d1` でさらに見ている対象の輪、部隊を失った上忍と所在と見出しを書く関数、ワールドの印を作る関数などが増え、`67ba100` で見ている味方部隊を決める関数に4行、`5172960` で詳細を書く関数に1行増えた） | 1207（さらに軍団の様子を読む関数などが増えた） |
| `BattleStatusController.luau:71,72`（`BattleStatus.Shiki.*`） | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 74・75（`19b5547` で先頭の説明が3行増えた） | 無い（`08d6b03` で `BattleStatus.luau:228` の形の表に移った。下の「直した文言」） |
| `BattleStatus.luau:74,76`（`BattleStatus.HeiryokuNone`・`BattleStatus.Heiryoku`） | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 85・87（`19b5547` で先頭の説明に2行、ソロの初回死亡敗北の文に3行、兵力を出すかの関数に6行増えた） | 100・102（`08d6b03` で先頭の説明が15行増えた） |
| `ResultMessage.luau:23,24,31,49,56,63,64,76,78`（result.md の9行） | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | どれも1行後ろ（`19b5547` で理由の表に `SoloShibo` の1行が増えた） | `5172960` と同じ |
| `Hikei.luau:79,80,87,88,95,96,103,104,111,112,119,120,127,128,135,136`（hikei-tokugi.md の秘計の名前と説明の16行） | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | どれも10行後ろ（`5fb7610` で失敗の理由の型に1行増え、失敗の理由の並びを1行から11行に書き直した） |
| `HikeiNotice.luau:67,73,75,77,80`（hud.md の秘計の知らせの5行） | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 68・74・76・78・81（`5fb7610` で失敗の理由の表に `NoYobihei` の1行が増えた。失敗の理由の8行（31〜38行）はずれない） |
| `FukuheiService.luau:112`（hud.md の `Senjo.Fukuhei`） | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 同じ | 124（`5fb7610` で伏兵部隊の兵数を決める関数の受け口などが増えた） |

`KyotenService.luau:143,144` は、`513c0fb` までは足した行が267行より後ろなのでずれない。
`66675f3` で151行と152行にずれ、板の文も変わったので、hud.md の出典を直した（下の「直した文言」）。
`513c0fb` で変わったファイルのうち表の出典にあるのは、`HUDController.luau`（先頭の説明と保護の表示の切り替えで1行ずつ増えた）と `Saishutsugeki.luau`（立たせる点の候補の関数を足した）だけである。
`513c0fb` から `3ec2748` までに変わったファイルのうち、表の出典にあるのは `Stages.luau` と `KyotenService.luau`（どちらも `66675f3`）だけである。
「範囲」の表の出典にある `Config.luau` は、Butai 節の兵数（1676行と1688行より後ろ）に足したので、2行はずれない。
6つの画面の表の239行のうち、`513c0fb` から出典の行が変わったのは `Stage.Test.Name` と `Senjo.KyotenBan` の2行だけである。
`3ec2748` で、全行の出典の行を突き合わせて確かめた。

`3ec2748` から `2787d49` までに変わったファイルのうち、5つが表の出典にある。
`Characters.luau`・`Stages.luau`・`Haichi.luau`・`KyotenService.luau`・`HikeiMejirushiController.luau` である。
`Haichi.luau` は、拠点の表（121〜128行）より後ろに伊賀1・敗北確認の構成を足し、型の説明の1行を書き換えただけである。
拠点の名前の8行はずれない。
`KyotenService.luau` と `HikeiMejirushiController.luau` を出典にする3行は、画面に出なくなったので表から消した（下の「消した文言」）。
「範囲」の表の出典にある `Config.luau` は、型の節に19行増えたので、1695行と1707行にずれた。
`2787d49` で、全行の出典の行を突き合わせて確かめた。
6つの画面の表の255行のうち、`3ec2748` から出典の行が変わったのは `Characters.luau` の21行と `Stages.luau` の2行だけである。

`2787d49` から `3b1f015` までに変わったファイルのうち、表の出典にあるのは `MinimapController.luau` だけである。
ミニマップの字の4行（`Minimap.Honjin`・`Minimap.Hyoroko`・`Minimap.Koritsu`・`Minimap.North`）は、文言は同じで出典の行だけがずれた。
「範囲」の表の出典にある `Config.luau` は、Minimap 節の型に8行増えたので、1703行と1715行にずれた。
`3b1f015` で、全行の出典の行を突き合わせて確かめた。
6つの画面の表の272行のうち、`2787d49` から出典の行が変わったのは、ミニマップの字の4行だけである。

`3b1f015` から `6632970` までに変わったファイルのうち、表の出典にあるのは `ButaiJotai.luau`・`LabelSentaku.luau`・`MinimapController.luau` と、「範囲」の表の `Config.luau` である。
`ButaiJotai.luau` は、`87339fe` で部隊名の3行（138・140・142行）と先頭の説明の1行を書き換えただけで、行の数は変わらない。
部隊名の3行は日本語が変わった（下の「直した文言」）が、出典の行はずれない。
ほかの14行と、「範囲」の表の部隊 ID（144行）もずれない。
`LabelSentaku.luau` は、`f666517` で先頭の説明（名札を選ぶ順）が1行増えたので、名札の6行の出典と、「範囲」の表の名札の ID の表示が1行後ろにずれた。
`MinimapController.luau` は、`7316576` で先頭の説明に3行と require に2行増え、詳細を置く関数（`placeShosai`）とその説明にも7行増えた。
ミニマップの字の4行（`Minimap.Honjin`・`Minimap.Hyoroko`・`Minimap.Koritsu`・`Minimap.North`）と、詳細の16行を出す行、「範囲」の表の記号だけの印がずれた。
「範囲」の表の出典にある `Config.luau` は、`f666517` で LabelSentaku 節の説明の2行を書き換えただけなので、1703行と1715行のままである。
`6632970` で、全行の出典の行を突き合わせて確かめた。
6つの画面の表の272行のうち、`3b1f015` から出典の行が変わったのは、ミニマップの字の4行と名札の6行だけである。
詳細の16行は、出典の `ButaiJotai.luau` の行は変わらず、「出すのは」に書いた `MinimapController.luau` の行だけがずれた。

`6632970` から `38641dd` までに変わったファイルのうち、表の出典にあるのは `HUDController.luau`・`LabelSentaku.luau` と、「範囲」の表の `Config.luau` である。
`HUDController.luau` は、再出撃の保護の表示の大きさの説明が1行増えたので、59行より後ろの行が1行ずつ後ろにずれた。
ずれたのは、HUD の4行（`Hud.HealthLabel`・`Hud.OugiLabel`・`Hud.Gekihasu`・`Hud.HikeiUsed`）と操作の案内と、`Hud.Hogo.*` を出す行である。
`LabelSentaku.luau` は、先頭の説明に11行、固定札の型に18行、固定札の Attribute の名前に9行増え、名札の文より前に固定札の選び方の関数（87行）も足した。
名札の6行の出典は、`6632970` の行から38行（2行目の耐久と孤立は125行）後ろにずれ、「範囲」の表の名札の ID の表示は125行後ろにずれた。
「範囲」の表の出典にある `Config.luau` は、LabelSentaku 節の型に5行増えたので、1708行と1720行にずれた。
`KyotenService.luau` は、先頭の説明に2行と窓口 `SetKoteiFuda` を足したが、表の出典には無い（「消した文言」の `Senjo.KyotenBan` の文は、156・157行から158・159行にずれた）。
`38641dd` で、全行の出典の行を突き合わせて確かめた。
6つの画面の表の272行のうち、`6632970` から出典の行が変わったのは、HUD の4行と名札の6行だけである。
`Hud.Hogo.*` の2行は、出典の `Saishutsugeki.luau` の行は変わらず、「出すのは」に書いた `HUDController.luau` の行だけがずれた。

`38641dd` から `40ed1c1` までに変わったファイルのうち、表の出典にあるのは `LabelSentaku.luau` だけである。
`LabelSentaku.luau` は、`e3c1abe` で先頭の説明に1行、固定札の Attribute の名前と値と説明に3行増え、名札の文より前の固定札を出すかの判定（`koteiEnabled`）と、省スペース版の形にするかの関数（`koteiCompactForced`）にも9行増えた。
名札の6行の出典は、`38641dd` の行から4行（2行目の耐久と孤立は13行）後ろにずれ、「範囲」の表の名札の ID の表示は13行後ろにずれた。
`KyotenService.luau` は、`e3c1abe` で先頭の説明に1行と、窓口 `SetKoteiFuda` の `compact` を足したが、表の出典には無い（「消した文言」の `Senjo.KyotenBan` の文は、158・159行から159・160行にずれた）。
`LabelSentakuController.luau`・`TouchLayout.luau`・`LabelSentaku.spec.luau`・`TouchLayout.spec.luau` も、表の出典には無い。
「範囲」の表の出典にある `Config.luau` は変わっていないので、1708行と1720行のままである。
`40ed1c1` で、全行の出典の行を突き合わせて確かめた。
6つの画面の表の272行のうち、`38641dd` から出典の行が変わったのは、名札の6行だけである。

`40ed1c1` から `6cb9ed4` までに変わったファイルのうち、表の出典にあるのは `MinimapController.luau`・`Haichi.luau` と、「範囲」の表の `Config.luau` である。
`MinimapController.luau` は、`a37c59c` で先頭の説明に1行と、見ている味方部隊を決める関数（`chooseChumoku`）の前と中の説明に1行ずつ増えた。
ミニマップの字の4行（`Minimap.Honjin`・`Minimap.Hyoroko`・`Minimap.Koritsu`・`Minimap.North`）と、詳細の16行を出す行、「範囲」の表の記号だけの印がずれた。
`Haichi.luau` は、`6cb9ed4` で伊賀第1ステージの仮版の構成の説明（拠点の表の前）が1行増えた。
拠点の名前の8行（names.md の `Kyoten.Iga1.*.Name`）は、1行後ろにずれた。
同じ commit で伊賀1・敗北確認の構成に足した説明と持ち込み（`mochikomi`）は、拠点の表より後ろにある。
「範囲」の表の出典にある `Config.luau` は、`a37c59c` で Minimap 節の型に1行増えたので、1709行と1721行にずれた。
同じ commit で Minimap 節の値と説明に足した5行は、1721行より後ろにある。
`LabelSentakuController.luau`・`TouchLayout.luau`・`Minimap.luau` と、`TouchLayout.spec.luau`・`Minimap.spec.luau`・`Haichi.spec.luau`・`Config.spec.luau` は、表の出典には無い。
`6cb9ed4` で、全行の出典の行を突き合わせて確かめた。
6つの画面の表の272行のうち、`40ed1c1` から出典の行が変わったのは、ミニマップの字の4行と拠点の名前の8行だけである。
詳細の16行は、出典の `ButaiJotai.luau` の行は変わらず、「出すのは」に書いた `MinimapController.luau` の行だけがずれた。

`6cb9ed4` から `eda2f60` までに変わったファイルのうち、表の出典にあるのは `Haichi.luau` だけである。
`Haichi.luau` は、`eda2f60` で試験用ステージの持ち込みの説明（179〜182行）と、試験の上忍1・2の持ち込み（184・185行）を書き換えただけで、行の数は変わらない。
拠点の名前の8行（names.md の `Kyoten.Iga1.*.Name`。122〜129行）は書き換えた行より前にあるので、ずれない。
`Haichi.spec.luau`・`HikeiHandan.spec.luau` は、表の出典には無い。
「範囲」の表の出典にある `Config.luau` は変わっていないので、1709行と1721行のままである。
`eda2f60` で、表の出典にあるファイルを `6cb9ed4` と突き合わせ、`Haichi.luau` のほかは変わっていないことを確かめた。
6つの画面の表の272行のうち、`6cb9ed4` から出典の行が変わった行は無い。

`eda2f60` から `5172960` までに変わったファイルのうち、表の出典にあるのは `HUDController.luau`・`BattleStatusController.luau`・`MinimapController.luau`・`BattleStatus.luau`・`ButaiJotai.luau`・`ResultMessage.luau`・`Saishutsugeki.luau` と、「範囲」の表の `Config.luau` である。
`HUDController.luau` は、`b58efe7` で先頭の説明と左下の枠の寸法の値が増え、撃破数の部品を `GekihaHyoji.luau` へ移した。
HUD の3行（`Hud.HealthLabel`・`Hud.OugiLabel`・`Hud.HikeiUsed`）と操作の案内と、`Hud.Hogo.*` を出す行がずれた。
`Hud.Gekihasu` の「撃破数」（324行）は無くなり、`GekihaHyoji.luau:1108` の「撃破」に替わった（下の「直した文言」）。
`BattleStatusController.luau` は、`19b5547` で先頭の説明が3行増えたので、士気のゲージの名前の2行（`BattleStatus.Shiki.*`）が3行後ろにずれた。
`BattleStatus.luau` は、`19b5547` で先頭の説明に2行、ソロの初回死亡敗北の文に3行、兵力を出すかの関数に6行増えたので、兵力の2行（`BattleStatus.HeiryokuNone`・`BattleStatus.Heiryoku`）が11行後ろにずれた。
`ResultMessage.luau` は、`19b5547` で理由の表に `SoloShibo` の1行が増えたので、23行より後ろを出典にする9行（`Result.Reason.HeiryokuZero`・`Result.Reason.TimeUp`・`Result.Headline.*` の2行・`Result.StageName`・`Result.Makimono`・`Result.Jukurendo`・`Result.WaitingFor`・`Result.WaitingForNoName`）が1行後ろにずれた。
`MinimapController.luau` は、`b0367d1` で先頭の説明・見ている対象の印と詳細の見出しの値と型・見ている対象の輪・部隊を失った上忍と所在と見出しを書く関数・ワールドの印を作る関数などが増え、`67ba100` で見ている味方部隊を決める関数に4行、`5172960` で部隊の詳細を書く関数に1行（目指す拠点の Mokuhyo を読む行）増えた。
ミニマップの字の4行（`Minimap.Honjin`・`Minimap.Hyoroko`・`Minimap.Koritsu`・`Minimap.North`）と、詳細の16行を出す行、「範囲」の表の記号だけの印がずれた。
`ButaiJotai.luau` は、`b0367d1` で先頭の説明・詳細の型・理由の文の表（`RIYU`・`IDOU_RIYU`）・理由の文を引く関数・2行目の書き方が増え、部隊を失った上忍の詳細の関数を末尾に足した。
`5172960` で、理由の文の表を動きの理由と待つ理由の表（`IDOU`・`TAIKI`）に替え、理由の文を引く関数を消し、2行目の書き方を書き換えた。
詳細の17行（`Minimap.Shosai.*`）と「範囲」の表の部隊 ID が、24〜57行後ろにずれた。
このうち `Minimap.Shosai.Jotai.Shingun`（159行）と `Minimap.Shosai.Jotai.Taiki`（167行）は、理由の文を引くように行を書き換えた（「進軍」「待機」の文言は同じ）。
`Minimap.Shosai.Jotai.ShingunTo` と `Minimap.Shosai.Jotai.Geigeki` の161行は、`5172960` で進軍の216行と迎撃の208行に分かれた（文言は同じ）。
`Saishutsugeki.luau` は、`19b5547` で先頭の説明に2行、ソロの初回死亡敗北の Attribute の名前に4行、出現し直しの手順（`fukki`）とその型と説明に8行増えたので、`Hud.Hogo.*` の2行が14行後ろにずれた。
「範囲」の表の出典にある `Config.luau` は、`b0367d1` と `67ba100` で Minimap 節の型に7行、`19b5547` で Stage 節の型と値に5行、`11e219d` で Gundan 節の型に11行、`07c4000` で GekihaEnshutsu 節の型に35行、`fc71390` で Hoshin 節の型に5行増えたので、1772行と1784行にずれた。
`Minimap.luau`・`TouchLayout.luau`・`Shohai.luau`・`RemoteSchema.luau`・`Hoshin.luau`・`Kosen.luau`・`MinimapService.luau`・`PlayerService.luau`・`SaishutsugekiService.luau`・`ShohaiService.luau`・`ButaiService.luau`・`HoshinService.luau`・`JoninService.luau` とテストは、表の出典には無い。
`b0367d1` から `5172960` までに足した `Minimap.luau`・`GekihaEnshutsu.luau`・`GekihaHyoji.luau`・`ButaiJotai.luau` の行は、足した行として書いた（上の「拾った commit」と下の「足した文言」）。
`5172960` で、全行の出典の行を突き合わせて確かめた。
6つの画面の表の272行のうち、`eda2f60` から出典の行が変わったのは39行（HUD の3行、`Hud.Hogo.*` の2行、戦況の4行、ミニマップの字の4行、詳細の17行、リザルトの9行）で、ほかに文言と出典を直した `Hud.Gekihasu` がある。
詳細の16行は、出典の `ButaiJotai.luau` の行と、「出すのは」に書いた `MinimapController.luau` の行のどちらもずれた。

`5172960` から `0ec31c3` までに変わったファイルのうち、表の出典にあるのは `HUDController.luau`・`BattleStatusController.luau`・`MinimapController.luau`・`BattleStatus.luau`・`ButaiJotai.luau`・`Stages.luau`・`Hikei.luau`・`HikeiNotice.luau`・`FukuheiService.luau`・`Haichi.luau` と、「範囲」の表の `Config.luau`・`Gundan.luau` である。
`HUDController.luau` は、`29050e3` で先頭の説明に2行、秘計の枚の型と意匠の値と作り方が増えたので、HUD の3行（`Hud.HealthLabel`・`Hud.OugiLabel`・`Hud.HikeiUsed`）と操作の案内と、`Hud.Hogo.*` を出す行がずれた。
`BattleStatusController.luau` は、`08d6b03` で部品の作り方を書き換え、士気のゲージの名前の2つの文（71・72行。`5172960` では74・75行）を `BattleStatus.luau:228` の形の表に移した（下の「直した文言」）。
`BattleStatus.luau` は、`08d6b03` で先頭の説明に15行増えたので、兵力の2行（`BattleStatus.HeiryokuNone`・`BattleStatus.Heiryoku`）と `BattleStatus.SoloShibo` が15行後ろにずれた。
`MinimapController.luau` は、`5e0f6d3` で先頭の説明・require・札の色と縁の値・軍団の様子を読む関数が増えたので、ミニマップの字の4行と、詳細を出す行と、「範囲」の表の記号だけの印がずれた。
`ButaiJotai.luau` は、`5e0f6d3` で先頭の説明・軍団の型と札の種類・軍団の状態の札の文の表・予備兵の文が増えたので、詳細の行（所在の2行の `Minimap.luau` を除く）と「範囲」の表の部隊 ID が21〜56行後ろにずれた。
部隊を失った上忍の3行目の「部隊なし」（`5172960` の300行）は、予備兵を添える形に書き換えた356行にある（文言は同じ）。
`Stages.luau` は、`761741f` でステージの型に3行と、伊賀1・軍団の帳簿の節に22行増えたので、ステージの名前の3行がずれた（`Stage.Iga1.Name` と `Stage.Iga1Haiboku.Name` は3行、`Stage.Test.Name` は25行後ろ）。
`Hikei.luau` は、`5fb7610` で失敗の理由の型に1行増え、失敗の理由の並びを11行に書き直したので、秘計の名前と説明の16行（hikei-tokugi.md）が10行後ろにずれた。
`HikeiNotice.luau` は、`5fb7610` で失敗の理由の表に1行増えたので、失敗の理由より後ろの5行（`HikeiNotice.Hatsudo` など）が1行後ろにずれた。
`FukuheiService.luau` は、`5fb7610` で伏兵部隊の兵数を決める受け口などが増えたので、`Senjo.Fukuhei`（112行）が124行にずれた。
`Haichi.luau` は、`761741f` で伊賀1・敗北確認の構成より後ろに伊賀1・軍団の帳簿の構成を足しただけなので、拠点の名前の8行（122〜129行）はずれない。
「範囲」の表の出典にある `Config.luau` は、`bb67abf` で Kyoten 節の型に2行、`08d6b03` で BattleStatus 節の型に1行増えたので、1775行と1787行にずれた。
`Gundan.luau` は、「範囲」の表で行を書いていない。
`ButaiService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HoshinService.luau`・`JoninService.luau`・`KyotenService.luau`・`SaishutsugekiService.luau`・`StageService.luau`・`init.server.luau`・`Kyoten.luau`・`TouchLayout.luau` とテストは、表の出典には無い。
`0ec31c3` で、表の出典にあるファイルを `5172960` と突き合わせ、行を確かめた（`5172960` の行から、diff の差分の位置で `0ec31c3` の行を求め、同じ文があることを見た）。
6つの画面の表の303行のうち、`5172960` から出典の行が変わったのは78行（HUD の3行、`Hud.Hogo.*` の2行、戦況の3行、ミニマップの字の4行、詳細の41行、ステージの名前の3行、秘計の名前と説明の16行、秘計の知らせの5行、伏兵の札の1行）で、ほかに出典を直した `BattleStatus.Shiki.*` の2行がある。

`66675f3`・`2787d49`・`3b1f015` で足した行と、`513c0fb` の行に直した `Hud.Hogo.*` の行（出典と出すのは）は、hud.md・names.md と「範囲」の表では書いた時点の行のまま残し、`6632970`・`38641dd`・`40ed1c1`・`6cb9ed4`・`eda2f60`・`5172960` の行を次にまとめた（文言は同じ）。

| 出典（書いた時点） | `6632970` の行 | `38641dd` の行 | `40ed1c1` の行 | `6cb9ed4` の行 | `eda2f60` の行 | `5172960` の行 | `0ec31c3` の行 |
|---|---|---|---|---|---|---|---|
| `LabelSentaku.luau:117,118`（`Label.Kyoten.Detail.*` の軍の名前。`2787d49`） | 118・119（`f666517` で先頭の説明が1行増えた） | 156・157（先頭の説明に11行、固定札の型に18行、固定札の Attribute の名前に9行増えた） | 160・161（`e3c1abe` で先頭の説明に1行、固定札の Attribute の名前と値と説明に3行増えた） | 160・161 | 160・161 | 160・161 | `5172960` と同じ |
| `LabelSentaku.luau:383,385`（`Label.Kyoten.Detail.*` の耐久と孤立。`2787d49`） | 384・386 | 509・511（さらに固定札の選び方の関数に87行増えた） | 522・524（さらに固定札を出すかの判定と、省スペース版の形にするかの関数に9行増えた） | 522・524 | 522・524 | 522・524 | `5172960` と同じ |
| `LabelSentaku.luau:125,126`（`Label.Rakuseki.*`・`Label.Daikakei.*`。`2787d49`） | 126・127 | 164・165 | 168・169 | 168・169 | 168・169 | 168・169 | `5172960` と同じ |
| `LabelSentaku.luau:381,397`（「範囲」の表の名札の ID の表示。`2787d49`） | 382・398 | 507・523 | 520・536 | 520・536 | 520・536 | 520・536 | `5172960` と同じ |
| `ButaiJotai.luau:78,79,138,140,142,155,159,161,163,165,167,172,178,182,195,201,203`（`Minimap.Shosai.*` の17行。`3b1f015`） | 同じ | 同じ | 同じ | 同じ | 同じ | 102・103・186・188・190・204・216・208と216・218・220・223・228・234・238・251・257・259（`b0367d1` で先頭の説明・詳細の型・理由の文の表・理由の文を引く関数・2行目の書き方が増え、`5172960` で理由の文の表を `IDOU`・`TAIKI` に替えて2行目の書き方を書き換えた。161行の迎撃と進軍は208行と216行に分かれ、159行と167行は書き換えた行の216行と223行にある） | 123・124・220・222・224・238・250・242と250・252・254・257・273・279・287・304・310・312（`5e0f6d3` で先頭の説明・軍団の型と札の種類・軍団の状態の札の文の表・予備兵の文が増えた） |
| `ButaiJotai.luau:144`（「範囲」の表の部隊 ID。`3b1f015`） | 同じ | 同じ | 同じ | 同じ | 同じ | 192 | 226 |
| `MinimapController.luau:798,801,805,810,811`（`Minimap.Shosai.*` を出す行。`3b1f015`） | 803・806・810・815・816（`7316576` で先頭の説明に3行と require に2行増えた） | 803・806・810・815・816 | 803・806・810・815・816 | 806・809・813・818・819（`a37c59c` で先頭の説明に1行と、見ている味方部隊を決める関数の前と中の説明に1行ずつ増えた） | 806・809・813・818・819 | 880・883・887・889・890（`b0367d1` で詳細の行を書く関数（`writeShosai`）にまとめて見出しの行を足し、`67ba100` で見ている味方部隊を決める関数に4行増えた） | 899・902・909・911・912（`5e0f6d3` で先頭の説明・require・札の色と縁の値・軍団の様子を読む関数が増えた） |
| `MinimapController.luau:496`（「範囲」の表の記号だけの印。`3b1f015`） | 501 | 501 | 501 | 502（`a37c59c` で先頭の説明が1行増えた） | 502 | 559（`b0367d1` で先頭の説明と、見ている対象の印と詳細の見出しの値と型などが増えた） | 569 |
| `Saishutsugeki.luau:777,769`（`Hud.Hogo.Time`・`Hud.Hogo.Kaijo`。`513c0fb`） | 777・769 | 777・769 | 777・769 | 777・769 | 777・769 | 791・783（`19b5547` で先頭の説明に2行、ソロの初回死亡敗北の Attribute の名前に4行、出現し直しの手順（`fukki`）とその型と説明に8行増えた） | `5172960` と同じ |
| `HUDController.luau:491,274`（`Hud.Hogo.Time`・`Hud.Hogo.Kaijo` を出す行。`513c0fb`） | 491・274 | 492・275（保護の表示の大きさの説明が1行増えた） | 492・275 | 492・275 | 492・275 | 502・307（`b58efe7` で先頭の説明と左下の枠の寸法の値が増え、撃破数の部品を `GekihaHyoji.luau` へ移した） | 519・322（`29050e3` で先頭の説明と秘計の枚の型と意匠の値が増えた） |
| `Haichi.luau:121-128`（names.md の `Kyoten.Iga1.*.Name`。`3ec2748`） | 121〜128 | 121〜128 | 121〜128 | 122〜129（`6cb9ed4` で伊賀第1ステージの仮版の構成の説明が1行増えた） | 122〜129 | 122〜129 | `5172960` と同じ |
| `Stages.luau:82`（names.md の `Stage.Iga1Haiboku.Name`。`2787d49`） | 82 | 82 | 82 | 82 | 82 | 82 | 85（`761741f` でステージの型に3行増えた） |

`5277aa6` で足した2行は、`513c0fb` で出典の行がずれたので、hud.md の出典を `513c0fb` の行に直した。
`3ec2748`・`2787d49`・`3b1f015`・`6632970` でも同じ行にある。
`38641dd` では、出典の `Saishutsugeki.luau` の行は同じで、「出すのは」に書いた `HUDController.luau` の行が1行後ろにずれた（上の表）。
`40ed1c1`・`6cb9ed4`・`eda2f60` でも、どちらも `38641dd` と同じ行にある。
`5172960` では、出典の `Saishutsugeki.luau` の行が `19b5547` で14行後ろに、「出すのは」の `HUDController.luau` の行が `b58efe7` で10行と32行後ろにずれた（上の表）。

| ID（仮） | `5277aa6` の出典 | `513c0fb` の出典 |
|---|---|---|
| `Hud.Hogo.Time` | `Saishutsugeki.luau:767`（出すのは `HUDController.luau:490`） | `Saishutsugeki.luau:777`（出すのは `HUDController.luau:491`） |
| `Hud.Hogo.Kaijo` | `Saishutsugeki.luau:759`（出すのは `HUDController.luau:273`） | `Saishutsugeki.luau:769`（出すのは `HUDController.luau:274`） |

`b0367d1` から `5172960` までに `5172960` の行で足した行（hud.md と result.md）は、書いた時点の行のまま残し、`0ec31c3` の行を次にまとめた（文言は同じ）。
`Minimap.luau`・`GekihaEnshutsu.luau`・`GekihaHyoji.luau`・`ResultMessage.luau` は `0ec31c3` まで変わっていないので、所在の2行・撃破の演出の3行・`Hud.Gekihasu`・`Result.Reason.SoloShibo` の出典はずれない。

| 出典（`5172960` の時点） | `0ec31c3` の行 |
|---|---|
| `ButaiJotai.luau:109-115`（`Minimap.Shosai.Idou.*` の7行） | 143〜149（`5e0f6d3` で先頭の説明・軍団の型と札の種類・軍団の状態の札の文の表と予備兵の文の頭が増えた） |
| `ButaiJotai.luau:120-126`（`Minimap.Shosai.Taiki.*` の7行） | 154〜160 |
| `ButaiJotai.luau:214,278`（`Minimap.Shosai.Jotai.IdouTo`） | 248・332 |
| `ButaiJotai.luau:223,285`（`Minimap.Shosai.Jotai.TaikiRiyu`） | 257・339 |
| `ButaiJotai.luau:280`（`Minimap.Shosai.Jotai.Bobi`・`Minimap.Shosai.Jotai.BobiAt`） | 334 |
| `ButaiJotai.luau:282`（`Minimap.Shosai.Jotai.Chohatsu`） | 336 |
| `ButaiJotai.luau:285`（`Minimap.Shosai.Jotai.TaikiButaiNashi`） | 339 |
| `ButaiJotai.luau:291,293`（`Minimap.Shosai.Shiki.JoninOnly`） | 345・347 |
| `ButaiJotai.luau:300`（`Minimap.Shosai.Heisu.ButaiNashi`） | 356（`5e0f6d3` で予備兵を添える形に書き換えた。「部隊なし」の文言は同じ） |
| `MinimapController.luau:873`（`Minimap.Shosai.Midashi.*` の2行） | 892 |
| `MinimapController.luau:887,889,890`（`Minimap.Shosai.Jotai.*`・`Minimap.Shosai.Heisu.ButaiNashi`・`Minimap.Shosai.Shiki.JoninOnly` を出す行） | 909・911・912 |
| `MinimapController.luau:122`（「範囲」の表の記号だけの印の「◆」） | 127 |
| `BattleStatus.luau:32`（`BattleStatus.SoloShibo`） | 47（`08d6b03` で先頭の説明が15行増えた） |
| `BattleStatusController.luau:165`（`BattleStatus.SoloShibo` を出す行） | 217（`08d6b03` で部品の作り方を書き換えた。3段目に出す文は373行でも選ぶ） |

`0ec31c3` から `5724161` までに、表の出典にあるファイルのうち次の4つと、「範囲」の表の `Config.luau`（`0ec31c3` の1775行と1787行が、Gundan 節の型などで1796行と1808行に）の行がずれた（文言は同じ）。
`57a983f` で足した21行は `5724161` の行で書いた。

| ファイル | `0ec31c3` の行 → `5724161` の行 |
|---|---|
| `ButaiJotai.luau` | 苦戦・交戦終了 123・124 → 133・134、軍団の状態の札 128-133 → 138-141・143・144、予備 137 → 173、動きの理由 143-149 → 180-186、待つ理由 154-160 → 193-199、部隊名 220・222・224 → 261・263・265、2行目 238・242・248・250・252・254・257 → 310・322・328・330・332・334・337、予備兵の文 263 → 348、3行目 273・279・287 → 362・368・376、4行目 304・310・312 → 393・399・401、部隊を失った上忍 332・334・336・339・345・347・356 → 431・433・421・436・442・444・453 |
| `BattleStatus.luau` | 倒れたら敗北 47 → 55、兵力 100・102 → 108・110、兵力差 133 → 147、名前の札と士気 225・226・228 → 251・252・254、万 264 → 307、再出撃 残り 284・286 → 327・329 |
| `BattleStatusController.luau` | 倒れたら敗北 217 → 225、名前の札と士気を当てる 297 → 320、再出撃の兵力 370 → 397、総兵力と兵力差 386・387・390 → 415・416・419 |
| `MinimapController.luau` | 50行より後ろは2行、886行より後ろは8行後ろ（「◆」127 → 129、本・糧・孤 445 → 447、見出し 892 → 900、札 902 → 910、2行目 909 → 917、3行目 911 → 919、北 1207 → 1215） |

`5724161` から `a38d7cd` までに、表の出典にあるファイルのうち次の2つと、「範囲」の表の `Config.luau`（`5724161` の1796行と1808行が、`ff7da0a` で HonjinBunri 節と Shuryosen 節の型に11行増えて1807行と1819行に）の行がずれた（文言は同じ）。
`ButaiJotai.luau` の動きの理由と待つ理由の再編・再編中断の4行（187・188・200・201行）は、`43d9dfb` で消した（下の「消した文言」）。
`43d9dfb` で足した1行は `a38d7cd` の行で書いた。

| ファイル | `5724161` の行 → `a38d7cd` の行 |
|---|---|
| `ButaiJotai.luau` | 苦戦・交戦終了 133・134 → 150・151、軍団の状態の札 138-144 → 155-161、中断の理由 152-155 → 169-172、軍団の待つ理由 160-163 → 177-180、再編中・再編・選び直し中 167・168・170 → 184・185・187、予備・予備兵なし 173・174 → 190・191、動きの理由 180-186 → 197-203、待つ理由 193-199 → 208-214、部隊名 261・263・265 → 285・287・289、「範囲」の表の部隊 ID 267 → 291、軍団の状態の2行目 288・294・301 → 312・318・325、2行目 310・322・328・330・332・334・337 → 366・378・384・386・388・390・393、予備兵の文 346・348 → 402・404、3行目 362・368・376 → 418・424・432、4行目 393・399・401 → 450・456・458、部隊を失った上忍 421・431・433・436・442・444・453 → 492・502・504・507・513・515・525（`43d9dfb` で先頭の説明・詳細の型・照らし合わせの関数が増え、末尾に Attribute から様子を読む関数を足した） |
| `MinimapController.luau` | 53行より後ろは2行後ろ（「◆」129 → 131、本・糧・孤 447 → 449、苦戦の印「!」571 → 573）。`43d9dfb` で Attribute の読み方を `ButaiJotai` に移したので、848行より後ろは前にずれた（見出し 900 → 891、部隊名 907 → 898、札 910 → 901、2行目 917 → 908、3行目 919 → 910、4行目 920 → 911、北 1215 → 1189） |

`ButaiService.luau`・`EnemyService.luau`・`GundanService.luau`・`HonjinBunriService.luau`・`HoshinService.luau`・`JoninKotaiService.luau`・`Gundan.luau`・`HonjinBunri.luau`・`Hoshin.luau`・`Kata.luau`・`Shuryosen.luau` とテストは、表の出典には無い（`Gundan.luau` は「範囲」の表で行を書いていない）。
`a38d7cd` で、表の出典にあるファイルを `5724161` と突き合わせ、行を確かめた（`5724161` の行から、差分の位置で `a38d7cd` の行を求め、同じ文があることを見た）。

`a38d7cd` から `b566d68` までに、表の出典にあるファイルのうち次の9つと、「範囲」の表の `Config.luau`（`a38d7cd` の1807行と1819行が、`663c951` の KotaiFuka 節の型に14行と `087062e` の HojuTempo 節の型に19行増え、`35e5a2b` の Minimap 節の型で1行減って1839行と1851行に）の行がずれた（文言は同じ）。
`35e5a2b` と `2a0f0a5` で消した行（見出し・所在・待機を重ねた文・倒れたら敗北・兵力差）は、下の「消した文言」に書いた。
`35e5a2b`・`2a0f0a5` で足した2行は `b566d68` の行で書いた。

| ファイル | `a38d7cd` の行 → `b566d68` の行 |
|---|---|
| `HUDController.luau` | 操作の案内 99 → 105、使用済み 211 → 219、体力 349 → 360、奥義 356 → 369、保護の表示を出す行 519・322 → 533・331（`b566d68` で先頭の説明と、間隔の決まりの require と値、見出しの文字の大きさと色が増えた） |
| `GekihaHyoji.luau` | どれも4行後ろ（撃破 1108 → 1112、連続撃破を出す行 627・654 → 631・658、節目を出す行 643・676 → 647・680。`b566d68` で先頭の説明に2行、require と帯の説明に1行ずつ増えた） |
| `BattleStatus.luau` | 兵力 108・110 → 112・114、試験値 150 → 154、名前の札と士気 251・252・254 → 248・249・251、万 307 → 294、再出撃 残り 327・329 → 314・316（`2a0f0a5` で先頭の説明と require が増え、倒れたら敗北の文と兵力差の向きの型と関数を消した。窓口の返す文にだけ使う兵力差の文の頭は 147 → 151） |
| `BattleStatusController.luau` | 名前の札と士気を当てる 320 → 309、再出撃の兵力 397 → 384、総兵力 415・416 → 403・404（`2a0f0a5` で倒れたら敗北と兵力差の部品を消した。倒れたら敗北 225 と兵力差 419 の行は無い） |
| `MinimapController.luau` | 「◆」131 → 135（`ButaiJotai.CHUMOKU_MARK` を引く行。字は `ButaiJotai.luau:161`）、本・糧・孤 449 → 451、苦戦の印「!」573 → 575、部隊名 898 → 896、札 901 → 899、2行目 908・3行目 910・4行目 911 は同じ行、北 1189 → 1156（`35e5a2b` で先頭の説明と、詳細の行の数を変える関数が増え、見出しと所在を書く関数を消した。見出し 891 の行は無い） |
| `ButaiJotai.luau` | 苦戦・交戦終了 150・151 → 164・165、軍団の状態の札 155-161 → 172-178、中断の理由 169-172 → 186-189、軍団の待つ理由 177-180 → 194-197、再編中・再編・選び直し中 184・185・187 → 201・202・204、予備・予備兵なし 190・191 → 207・208、動きの理由 197-203 → 214-220、待つ理由 208-215 → 226-233、部隊名 285・287・289 → 321・323・325（守備の部隊名の「の守備」は168行の `SHUBI_NAME`）、「範囲」の表の部隊 ID 291 → 327、軍団の状態の2行目 312・318・325 → 362・368・375、2行目 366・378・384・386 → 439・451・457・459、待機 393 → 467（括弧の形は419行の `taikiText`）、予備兵の文 402・404 → 485・487、3行目 418・424・432 → 501・507・515、4行目 450・456・458 → 534・540・542、部隊を失った上忍 492・502・504・507・513・515・525 → 577・587・589・592・598・600・610（`35e5a2b` で先頭の説明・印と結びの値・待つ理由の書き方の表と関数・同じ状態の札を省く関数が増えた。待機を重ねた 388・390 の行は無い） |
| `LabelSentaku.luau` | どれも2行後ろ（軍の名前 160・161 → 162・163、秘計の地点 168・169 → 170・171、耐久と孤立 522・524 → 524・526、「範囲」の表の名札の ID の表示 520・536 → 522・538。`6c866dd` で先頭の説明が2行増えた） |
| `Saishutsugeki.luau` | `Hud.Hogo.*` 791・783 → 796・788（`2a0f0a5` で次の出撃の切り替えの Attribute の名前と説明が増えた） |
| `ShutsugekiBar.luau` | 出撃 58 → 82、未選択 39 → 46、リーダーの印 98・107 → 153・162、待機中 99 → 154、リーダーの出撃を待つ 123 → 179、全員の準備ができた 127 → 183（`2a0f0a5` で先頭の説明と require と、ソロの説明の部品と関数が増えた。`210076b` から `a38d7cd` まで変わっていない） |

`Minimap.luau` の所在の2行（288・290）は `35e5a2b` で消し、表の出典に残る行は無い。
`CombatService.luau`・`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HojuTempoService.luau`・`KotaiFukaService.luau`・`KyotenService.luau`・`SaishutsugekiService.luau`・`StageService.luau`・`init.server.luau`・`HikeiMejirushiController.luau`・`LabelSentakuController.luau`・`HudIsho.luau`・`GeninKotai.luau`・`HojuTempo.luau`・`HudKankaku.luau`・`KotaiFuka.luau`・`Kyoten.luau`・`TouchLayout.luau` とテストは、表の出典には無い（`Shohai.luau` は `2a0f0a5` で足した行の出典）。
`b566d68` で、表の出典にあるファイルを `a38d7cd` と突き合わせ、行を確かめた（`a38d7cd` の行の文を `b566d68` の同じファイルで探し、同じ文があることを見た）。

`b566d68` から `c4b7f1f` までに、表の出典にあるファイルのうち次の4つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
`Config.luau` は、`b566d68` の1839行と1851行が、`55ab945` の Gundan 節の型に1行、`d3c1410` の SosaAnnai 節の型と Config の型に6行、`a43996d` の HojuTempo 節の型に6行、`c4b7f1f` の Gundan 節の型に4行増えて、1856行と1868行になった。
`d3c1410` で消した `InputMap.luau` のジャンプの行（146）は、下の「消した文言」に書いた。
`d3c1410` で足した2行は `c4b7f1f` の行で書いた。
`ButaiJotai.luau` は、`0051735` で型の説明の1行を書き換えただけで、行はずれない。

| ファイル | `b566d68` の行 → `c4b7f1f` の行 |
|---|---|
| `HUDController.luau` | 操作の案内 105 → 120、使用済み 219 → 251、体力 360 → 398、奥義 369 → 407、保護の表示を出す行 533・331 → 660・369（`df93b01` で先頭の説明・require・ストックの丸の型と縁の値、`d3c1410` で先頭の説明・require・「操作」の札の値と文・案内を出す関数、`624e5ac` で秘計の枚の値の書き方が増えた） |
| `MinimapController.luau` | 「◆」135 → 140、本・糧・孤 451 → 459、苦戦の印「!」575 → 583、部隊名 896 → 904、札 899 → 907、2行目 908 → 916、3行目 910 → 918、4行目 911 → 919、北 1156 → 1164（`0051735` で先頭の説明と require と、詳細の余白と字の色の値が増えた） |
| `TouchControlsController.luau` | 攻撃 194 → 215、チャージ 199 → 220、ガード 200 → 221、奥義 205 → 226、使用済み 245 → 275（`df93b01` で先頭の説明・require・本数の札の縁の値と変数、`624e5ac` で先頭の説明・require と、秘計のボタンの名前の位置の値・ボタンの見た目を決める関数が増えた。`210076b` から `b566d68` まで変わっていない） |
| `InputMap.luau` | 左クリック・Z 40 → 41、右クリック・X・E 47 → 48、十字キー左・上・右 69・74・79 → 70・75・80、クリック 109 → 120、1〜3・十字キー 134 → 144、案内の通常攻撃・チャージ攻撃 144・145 → 156・157、ガード・奥義・秘計 147・148・149 → 158・159・160（`d3c1410` で先頭の説明と、出し直すボタンの割り当て `InputMap.Sosa` が増え、ジャンプの行と `JumpLabels` を消した。`210076b` から `b566d68` まで変わっていない） |

`GundanService.luau`・`HojuTempoService.luau`・`HonjinBunriService.luau`・`HoshinService.luau`・`KyotenService.luau`・`HikeiNoticeController.luau`・`InputController.luau`・`SerifuController.luau`・`HudIsho.luau`・`Gundan.luau`・`HojuTempo.luau`・`Hoshin.luau`・`HudKankaku.luau`・`OugiHyoji.luau`・`SosaAnnai.luau`・`TouchLayout.luau` とテストは、表の出典には無い（`Gundan.luau` は「範囲」の表で行を書いていない）。
`c4b7f1f` で、表の出典にあるファイルを `b566d68` と突き合わせ、行を確かめた（`b566d68` の行の文を `c4b7f1f` の同じファイルで探し、同じ文があることを見た）。

`c4b7f1f` から `a7f38e8` までに、表の出典にあるファイルのうち次の7つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
`Config.luau` は、`c4b7f1f` の1856行と1868行が、`13abb33` で1行、#76 の `1466205` で8行増えて、1865行と1877行になった。
`MinimapController.luau` の「◆」（140）と、`InputMap.luau`・`ButaiJotai.luau`・`LabelSentaku.luau`・`Saishutsugeki.luau` の行はずれない。

| ファイル | `c4b7f1f` の行 → `a7f38e8` の行 |
|---|---|
| `HUDController.luau` | 操作の案内 120 → 124、「操作」の札 127 → 131、使用済み 251 → 255、体力 398 → 402、奥義 407 → 411、保護の表示を出す行 660・369 → 664・373（`e2692ce` で間隔の値の書き方が増えた） |
| `MinimapController.luau` | 本・糧・孤 459 → 460、苦戦の印「!」583 → 584、部隊名 904 → 905、札 907 → 908、2行目 916 → 917、3行目 918 → 919、4行目 919 → 920、北 1164 → 1165（`e2692ce`） |
| `TouchControlsController.luau` | 攻撃 215 → 221、チャージ 220 → 226、ガード 221 → 227、奥義 226 → 232、使用済み 275 → 281（`90403ad` でボタンの見た目の値と関数が増えた） |
| `GekihaHyoji.luau` | 撃破 1112 → 1114、連続撃破を出す行 631・658 → 633・660、節目を出す行 647・680 → 649・682（`e2692ce`） |
| `GekihaEnshutsu.luau` | 漢数字 159・161 → 161・163、加算の「+{N}」187 → 189、連続撃破 192 → 194、千人撃破など 217・220・222 → 219・222・224、節目 224 → 226（`e2692ce`） |
| `BattleStatus.luau` | 兵力 112・114 → 119・121、試験値 154 → 165、名前の札と士気 248・249・251 → 271・272・274、万 294 → 317、再出撃 残り 314・316 → 337・339（`13abb33` で先頭の説明と1段案の型・値・関数が増えた。窓口の返す文にだけ使う兵力差の文の頭は 151 → 162、兵力差の文は 304 → 327） |
| `BattleStatusController.luau` | 名前の札と士気を当てる 309 → 327、再出撃の兵力 384 → 412、総兵力 403・404 → 431・432（`13abb33`） |

`LabelSentakuController.luau`・`HikeiNoticeController.luau`・`SerifuController.luau`・`StageService.luau`（warn と窓口の文の行だけがずれた）・`Ui.luau`・`HudIsho.luau`・`HudKankaku.luau`・`TouchLayout.luau`・`InputController.luau`・`init.client.luau`・`KotaiFukaController.luau`・`KotaiFukaService.luau`・`KotaiFuka.luau` とテストは、表の出典には無い。
`a7f38e8` で、表の出典にあるファイルを `c4b7f1f` と突き合わせ、行を確かめた（`c4b7f1f` の行の文を `a7f38e8` の同じファイルで探し、同じ文があることを見た）。

`a7f38e8` から `df2e168` までに変わったファイルのうち、表の出典で行を書いているのは「範囲」の表の `Config.luau` だけで、出典の行はずれていない（文言も同じ）。
`Config.luau` は、1865行と1877行より前では `ffc0171` で Kyoten 節の型の1行（401行。HojuInterval を HojuMachi に）を書き換えただけで、行の数は変わらず、2行は1865行と1877行のままである。
値と説明が増えたのは、GeninKotai 節（`a7f38e8` の1949行）から後ろだけである（`ffc0171`・`fc6fe19`）。
「消した文言」の `Senjo.KyotenBan` の文（`KyotenService.luau` の `labelOf`）は、`ffc0171` で先頭の説明に3行と、補充の状態を持つ変数（`hojuFuka`）とその説明に2行増えたので、`a7f38e8` の243・244行から `df2e168` の248・249行にずれた（`40ed1c1` の159・160行より後は書いていなかった）。
`GeninKotaiService.luau`・`HojuTempoService.luau`・`KotaiFukaService.luau`・`KyotenService.luau`・`GeninKotai.luau`・`HojuTempo.luau`・`KotaiFuka.luau`・`Kyoten.luau` とテストは、表の出典には無い（上の「拾った commit」の `GeninKotaiService.luau`・`KyotenService.luau` の行は、書いた時点の行のまま残す）。
`GundanService.luau` は、「範囲」の表で行を書いていない（`ffc0171` で、予備兵 0 の補充をまだ求めているとみなす判定の説明と1行を書き換えただけで、帳簿の文は変わらない）。
`df2e168` で、表の出典にあるファイルを `a7f38e8` と突き合わせ、`Config.luau`・`GundanService.luau` のほかは変わっていないことと、`Config.luau` の2行が同じ行にあることを確かめた。

`df2e168` から `7bf0b39` までに、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
`Config.luau` は、`7bf0b39` で Kyoten 節の型に1行（405行の MushubiKankaku）増えたので、1865行と1877行が1866行と1878行になった（Kyoten 節の値と説明に足した3行は、2行より後ろにある）。
「消した文言」の `Senjo.KyotenBan` の文（`KyotenService.luau` の `labelOf`）は、`7bf0b39` で先頭の説明に3行、守備が 0 になってからの秒と守備のいない減りの積みを持つ変数とその説明に5行、`hojuDone` の説明に1行増えたので、248・249行から257・258行にずれた。
`GeninKotaiService.luau`・`HojuTempoService.luau`・`KyotenService.luau`・`HojuTempo.luau` とテストは、表の出典には無い。
`GundanService.luau` は、「範囲」の表で行を書いていない（`7bf0b39` で、予備兵 0 の補充をまだ求めているとみなす秒を `KyotenService.hojuMotomeKankaku` から引くようにしただけで、帳簿の文は変わらない）。
`7bf0b39` で、表の出典にあるファイルを `df2e168` と突き合わせ、`Config.luau`・`GundanService.luau` のほかは変わっていないことと、`Config.luau` の2行が1866行と1878行にあることを確かめた。

`7bf0b39` から `ed76ce1` までに、表の出典にあるファイルのうち次の11と、「範囲」の表の `Config.luau`・`Serifu.luau` の行がずれた（文言は同じ。直した行と消した行は下の「直した文言」「消した文言」）。
`Config.luau` は、`7bf0b39` の1866行と1878行が、`4efb0c2`・`ed76ce1` の Zensen 節の型に3行、`d05558b` の Kyoten 節の型に2行、`b26ab03` の MichiShoheki 節の型に19行、`f04599e` の Fukuhei 節の型に1行、`15ec333` の Rakuseki 節の型に8行、`8386c6d` の GekihaEnshutsu 節と DaiEnshutsu 節の型に8行、Config の型に3行増えて、1910行と1922行になった。
「範囲」の表の台詞（`Serifu.luau:14-60`。`210076b` から `7bf0b39` まで同じ行）は、`c5be953` で先頭の説明に2行と require に1行増えて、17〜63行にずれた（台詞の数は41のまま）。
`54b5fc5` から `8386c6d` までに足した行は、`ed76ce1` の時点の行で書いた。

| ファイル | `7bf0b39` の行 → `ed76ce1` の行 |
|---|---|
| `HUDController.luau` | 操作の案内 124 → 145、「操作」の札 131 → 152、体力 402 → 468、奥義 411 → 477、保護の表示を出す行 664・373 → 812・439（`8386c6d` で先頭の説明・require・体力の数の大きさ・秘計の枚の払いの値・キーの札と払いの部品・払いを出す関数が増えた。使用済み 255 は消した） |
| `MinimapController.luau` | 「◆」140 → 142、本・糧・孤 460 → 462、苦戦の印「!」584 → 586、部隊名 905 → 907、札 908 → 910、2行目 917 → 919、3行目 919 → 921、4行目 920 → 922、北 1165 → 1167（`54b5fc5`・`5291137` で先頭の説明が1行ずつ増えた。`c5be953` の見ている対象を返す関数は北より後ろ） |
| `GekihaHyoji.luau` | 撃破 1114 → 1350（部品を作るときの文。`8386c6d` から置き場所を決める関数が、PC は346行の縦書き、タッチの配置は358行の横書きに書き換える）、連続撃破を出す行 633・660 → 755・784、節目を出す行 649・682 → 772・807（`8386c6d` で先頭の説明・値・枠の中の並びと札の段階の飾りの関数が増えた） |
| `GekihaEnshutsu.luau` | 漢数字 161・163 → 219・221、加算の「+{N}」189 → 247、連続撃破 194 → 252、千人撃破など 219・222・224 → 277・280・282、節目 226 → 284（`8386c6d` で先頭の説明と、札の見た目と枠の中の並びの型と値が増えた） |
| `ButaiJotai.luau` | 「◆」161 → 167、苦戦・交戦終了 164・165 → 170・171、守備の部隊名の結び 168 → 174、軍団の状態の札 172-178 → 178-182・185・186（再起待ち 177 は `ed7399d` で185行の退避中に直した）、中断の理由 186-189 → 194-197、軍団の待つ理由 194-197 → 202-205、再編中・再編・選び直し中 201・202・204 → 209・210・212、予備・予備兵なし 207・208 → 219・220、動きの理由 214-220 → 226-232、待つ理由 226-233 → 238-245、部隊名 321・323・325 → 336・338・340、「範囲」の表の部隊 ID 327 → 342、軍団の状態の2行目 362・368・375 → 377・383・390、2行目 439・451・457・459 → 467・486・492・494、待機の括弧の形 419 → 447、待機 467 → 502、守備の2行目 431 → 459、予備兵の文 485・487 → 520・522、3行目 501・507・515 → 536・542・550、4行目 534・540・542 → 569・575・577、部隊を失った上忍 577・587・589・592・598・600・610 → 612・622・624・627・633・635・645（`54b5fc5` で先頭の説明と詳細の型の説明、`ed7399d` で先頭の説明・再出撃待ちの文・札を重ねない表・再出撃待ちを書く関数と2行目の分かれが増えた） |
| `ResultController.luau` | 欄の見出し 198-202 → 201-205、もう一度挑む 217 → 220、ロビーへ戻る 225 → 228、経過時間 424 → 446（`599dc17` で先頭の説明と、ボタンを並べる関数・出すボタンの表が増えた。`210076b` から `7bf0b39` までは変わっていない） |
| `ResultMessage.luau` | 待ちの文 77・79 → 87・89（`599dc17` で勝敗ごとのボタンの関数が増えた。理由・見出し・行の文の7行と `Result.Reason.SoloShibo` はずれない） |
| `Characters.luau` | クランの名前 34-37 → 42-45、奥義の名前 42-45 → 50-53、キャラクターの名前 54・63・72・81・90 → 62・71・80・89・98、試験の首領の名前と頭文字 97・101 → 106・110、試験の上忍1〜5の名前と頭文字 105・109・113・117・121・125・130・134・138・142 → 114・118・123・127・132・136・142・146・151・155（`54b5fc5` で先頭の説明と require に5行、型に3行、試験の上忍1〜5の番号に1行ずつ増えた） |
| `Stages.luau` | 風魔襲来 63 → 69、伊賀1・敗北確認 85 → 96、伊賀1・軍団の帳簿 106 → 119、試験用ステージ 127 → 141（`b26ab03`・`eeee3c6` で道の障壁の型と値、`ed7399d` で帳簿の型の説明と各ステージの gundan が増えた） |
| `FukuheiService.luau` | 伏兵 124 → 168（`f04599e` で上忍の奇襲の判断と記録が増えた） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）257・258 → 278・279（`d05558b` で上限を拠点から引く形に書き換え、`bab7f6b` で守る者のいない拠点の制圧の値と関数が増えた） |

`Hikei.luau`・`HikeiNotice.luau`・`BattleStatus.luau`・`Haichi.luau`・`BakuhawanaService.luau` は、説明の行か落石の説明の1行（`Hikei.luau:98`。下の「直した文言」）を書き換えただけで、行の数は変わらない。
`GundanService.luau`・`Gundan.luau` は、「範囲」の表で行を書いていない（`ed7399d` で知らせを送る処理・窓口・再起の理由の付け外しが増えたが、帳簿の文の扱いは同じ）。
`Hoshin.luau` は、glossary.md で行を書かずに引いている（`5241b07`・`e366ca6`・`f06d019` で撤退と道のりの判断が増えた。`Hoshin.needsKyuen` は同じ）。
`LabelSentaku.luau`・`Saishutsugeki.luau`・`BattleStatusController.luau`・`TouchControlsController.luau`・`InputMap.luau` は変わっていない。
`Appearance.luau`・`Jonin.luau`・`GundanNotice.luau`・`HikeiMai.luau`・`DaiEnshutsu.luau`・`NafudaZurashi.luau`・`MichiShoheki.luau`・`Rakuseki.luau`・`Kotaisen.luau`・`Fukuhei.luau`・`Kyoten.luau`・`HudKankaku.luau`・`TouchLayout.luau`・`SmallScreen.luau`・`RemoteSchema.luau`・`HikeiNoticeController.luau`・`SerifuController.luau`・`NafudaZurashiController.luau`・`DaiEnshutsuKanri.luau`・`HudIsho.luau` と、サーバーのほかのサービスとテストは、表の出典には無い（`GundanNotice.luau`・`HikeiMai.luau` は `ed76ce1` で足した行の出典）。
`ed76ce1` で、表の出典にあるファイルを `7bf0b39` と突き合わせ、行を確かめた（`7bf0b39` の行の文を `ed76ce1` の同じファイルで探し、同じ文があることを見た）。

`ed76ce1` から `9d375a1` までに、表の出典にあるファイルのうち次の4つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ。直した行と消した行は下の「直した文言」「消した文言」）。
`Config.luau` は、`ed76ce1` の1910行と1922行が、`cc09ee9` の Rakuseki 節の型に4行、`557d1a9` の DaiEnshutsu 節の型に1行増えて、1915行と1927行になった（`315c3c3` は Rakuseki 節の値と説明を書き換えただけで、行の数は変わらない）。
`557d1a9`・`57790bb` で足した行と直した行は、`9d375a1` の時点の行で書いた（`57790bb` と同じ行）。

| ファイル | `ed76ce1` の行 → `9d375a1` の行 |
|---|---|
| `HikeiNoticeController.luau` | 上忍の軍団の知らせを出す行 173 → 250（`557d1a9` で先頭の説明・require・制圧の知らせの値と型・知らせを消す時刻を数える関数が増え、`showPanel` が枠と見出しと下の文を返す形になった） |
| `TouchControlsController.luau` | 攻撃 221 → 224、チャージ 226 → 229、ガード 227 → 230、奥義 232 → 235（`57790bb` で先頭の説明に2行、require に1行増えた。使用済み 281 は282行の「済」に替えた） |
| `HikeiMai.luau` | 済 43 → 46（`57790bb` で先頭の説明に2行、require に1行増えた） |
| `LabelSentaku.luau` | 軍の名前 162・163、秘計の地点 170・171、耐久と孤立 524・526、「範囲」の表の拠点 ID の表示 522 はずれない。「範囲」の表の秘計の地点 ID の表示 538 → 547（`593a441` で耐久のゲージの割合の関数 `taikyuWariaiOf` が9行増えた） |

`GekihaHyoji.luau`・`DaiEnshutsuKanri.luau` は、`557d1a9` で説明の行を書き換えただけで、行の数は変わらない（撃破 346・358・1350、連続撃破を出す行 755・784、節目を出す行 772・807 のまま）。
`HUDController.luau`（`Hud.HikeiSumi` を出す697行など）は変わっていない。
`LabelSentakuController.luau`・`RakusekiService.luau`・`MichiShoheki.luau`・`DaiEnshutsu.luau` とテストは、表の出典には無い（`DaiEnshutsu.luau` は `9d375a1` で足した行の出典）。
`9d375a1` で、表の出典にあるファイルを `ed76ce1` と突き合わせ、行を確かめた（`ed76ce1` の行の文を `9d375a1` の同じファイルで探し、同じ文があることを見た）。

`9d375a1` から `10a7fd4` までに、表の出典にあるファイルのうち次の7つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ。直した行は下の「直した文言」）。
`Config.luau` は、`9d375a1` の1915行と1927行が、`0376b69` の Zensen 節の型に4行（GunStrength）増えて、1919行と1931行になった（Kosen 節と Zensen 節の値と説明に足した行は、2行より後ろにある）。
`76ef647`・`ecabfe5` で直した行は、それぞれの時点の行で書いた（`10a7fd4` と同じ行）。

| ファイル | `9d375a1` の行 → `10a7fd4` の行 |
|---|---|
| `HUDController.luau` | 体力 468 → 495、奥義 477 → 504、保護の表示を出す行 812・439 → 866・466、`Hud.HikeiSumi` を出す行 697 → 737（`76ef647` で体力の数の RichText の関数、`ecabfe5` で秘計の枚の光と「済」の判子の値と部品と処理が増えた。操作の案内 145 と「操作」の札 152 はずれない） |
| `GekihaHyoji.luau` | 撃破 346・358・1350 → 363・375・1456、節目の大見出しを出す行 807 → 899。連続撃破を出す行 755・784 と札に節目を出す行 772 は、`1fc2032` で札の中身（`GekihaEnshutsu.Fuda`）を渡す形に、`ecabfe5` で見出しと数を書き分ける形に替わり、見出しは671行、数と札に縮めた節目の文は659行で書く（`1fc2032` で知らせの並びの枠を使う型と関数、`ecabfe5` で札の見出しと数と細線の部品が増えた） |
| `GekihaEnshutsu.luau` | 漢数字 219・221 → 270・272、加算の「+{N}」247 → 298、千人撃破など 277・280・282 → 328・331・333、節目 284 → 335。連続撃破 252 は `ecabfe5` で見出しの定数（213行）を引く形になり、303行の「{見出し} {count}」は確認用の Attribute だけに使う（`1fc2032` で札の中身と置き場所の型、`ecabfe5` で札の文字と並びの型と値が増えた） |
| `HikeiNoticeController.luau` | 上忍の軍団の知らせを出す行 250 → 301、拠点制圧の知らせの見出しと下の文を書く行 417・418 → 475・476（`1fc2032` で先頭の説明・require・撃破の札の枠の値と型と関数が増え、上忍の軍団の知らせを出す呼び出しが複数行になった） |
| `HikeiMai.luau` | 済 46 → 48（`ecabfe5` で先頭の説明に2行増えた） |
| `DaiEnshutsu.luau` | 拠点制圧の見出し 137・145 → 144・152、名前の区切りとほか{N}か所と下の文 146・148・150 → 153・155・157（`ecabfe5` で危険の体力の関数が7行増えた。`1fc2032` の知らせの種類の関数は下の文より後ろ） |
| `LabelSentaku.luau` | 軍の名前 162・163、秘計の地点 170・171、「範囲」の表の拠点 ID の表示 522 はずれない。「範囲」の表の秘計の地点 ID の表示 547 → 570。耐久と孤立 524・526 は、`76ef647` で部分の「耐久」546行と「孤立」550行に替わり、525・527行で組む（下の「直した文言」） |

`LabelSentakuController.luau` は、`76ef647` から `Label.Kyoten.Detail.*` の出典に固定札の RichText（203〜206行）を書いた（`10a7fd4` と同じ行）。
`TouchControlsController.luau`（`Hud.HikeiSumi` のタッチの282行など）は変わっていない。
`HudIsho.luau`・`ButaiService.luau`・`GeninKotaiService.luau`・`Kotaisen.luau` と、#129 の `10a7fd4` で変わった `HoshinService.luau`・`JoninService.luau`・`JoninKotaiService.luau`・`MichiShohekiService.luau`・`MichiShoheki.luau` とテストは、表の出典には無い（`Hoshin.luau` は glossary.md で行を書かずに引いている。`10a7fd4` で上忍の合流先の判断に岩を越えずに向かえる拠点を足したが、`Hoshin.needsKyuen` は同じ）。
`10a7fd4` で、表の出典にあるファイルを `9d375a1` と突き合わせ、行を確かめた（`9d375a1` の行の文を `10a7fd4` の同じファイルで探し、同じ文があることを見た）。

`10a7fd4` から `8ad28c1` までに、表の出典にあるファイルのうち次の5つの行がずれた（文言は同じ。直した行は下の「直した文言」）。
「範囲」の表の `Config.luau` の1919行と1931行は、`2cde8a9` で MichiShoheki 節の説明（2601行より後ろ）に5行増えただけなので、ずれない。
`3917eff`・`ead10a9` で直した行と足した行は、それぞれの時点の行で書いた（`8ad28c1` と同じ行）。

| ファイル | `10a7fd4` の行 → `8ad28c1` の行 |
|---|---|
| `HUDController.luau` | 操作の案内 145 → 144、「操作」の札 152 → 151、保護の表示の解除の文を出す行 466 → 465、体力 495 → 494、奥義 504 → 503、`Hud.HikeiSumi` を出す行 737 → 736、保護の表示の秒の文を出す行 866 → 865（`3917eff` で、枚の光の強さの値と説明の2行を `HikeiMai.luau` に移し、先頭の説明に1行増えた） |
| `GekihaEnshutsu.luau` | 連続撃破の見出し 213 → 247、漢数字 270・272 → 326・328、加算の「+{N}」298 → 354、確認用の「{見出し} {count}」303 → 359、千人撃破など 328・331・333 → 384・387・389、節目 335 → 391（`3917eff` で、並びの枠の並びと飾りの型、札の数を広げる倍率と飾りの値が増えた） |
| `HikeiNoticeController.luau` | 上忍の軍団の知らせを出す行 301 → 317、拠点制圧の知らせの見出しと下の文を書く行 475・476 → 491・492。撃破の枠の見出しを書く RichText の517行は、`3917eff` で見出しの部品の文を書く691行に替わった（下の「直した文言」。`3917eff` で先頭の説明と、並びの枠の見出しと数の部品・飾りの関数が増えた） |
| `HikeiMai.luau` | 済 48 → 49（`3917eff` で先頭の説明に1行増えた。光の強さの値は済の行より後ろ） |
| `TouchControlsController.luau` | 攻撃 224 → 245、チャージ 229 → 250、ガード 230 → 251、奥義 235 → 256、`Hud.HikeiSumi` のタッチの札 282 → 318（`3917eff` で、光と「済」の判子の値・部品・処理が増えた） |

`GekihaHyoji.luau` は `3917eff` で札の飾りの値を `GekihaEnshutsu.luau` に移したが、表の出典の行（撃破 363・375・1456、連続撃破の見出し 671、数と節目の文 659、節目の大見出し 899）はずれない。
`LabelSentakuController.luau` は、`ead10a9` で固定札の2行目の RichText（203〜206行）が、見出しと数を書く関数（204〜212行）と固定札の並べ方に替わった（下の「直した文言」。足した行の出典は `ead10a9` の時点）。
`LabelSentaku.luau`・`DaiEnshutsu.luau`・`GundanNotice.luau`・`HikeiNotice.luau`・`Hikei.luau`・`InputMap.luau` は変わっていない。
`DaiEnshutsuKanri.luau`・`KoteiFuda.luau`（`ead10a9` で足した。足した行の出典）・`MichiShohekiService.luau`・`MichiShoheki.luau`・`EnemyService.luau`・`GeninKotaiService.luau`・`Kotaisen.luau` とテストは、表の出典には無い。
`8ad28c1` で、表の出典にあるファイルを `10a7fd4` と突き合わせ、行を確かめた（`10a7fd4` の行の文を `8ad28c1` の同じファイルで探し、同じ文があることを見た）。

`8ad28c1` から `0697f7a` までに、表の出典にあるファイルのうち次の3つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の1919行と1931行は、`80c50c6` で MichiShoheki 節（2601行より後ろ）の値と説明が変わっただけなので、ずれない。
`dddeaa4` で足した試験用ステージの拠点の名前の行は、`0697f7a` の時点の行で書いた（162〜166行）。

| ファイル | `8ad28c1` の行 → `0697f7a` の行 |
|---|---|
| `HUDController.luau` | 操作の案内 144 → 150、「操作」の札 151 → 157、保護の表示の解除の文を出す行 465 → 477、体力 494 → 507、奥義 503 → 516、`Hud.HikeiSumi` を出す行 736 → 797、保護の表示の秒の文を出す行 865 → 930（`0a35a4a` で、顔の丸い絵の require と値と説明、体力と奥義の見出しを枠の外で作る行、丸と見出しとゲージを置き直す関数が増えた。体力と奥義の見出しは字下げだけが変わった） |
| `GekihaEnshutsu.luau` | 連続撃破の見出し 247 はずれない。漢数字 326・328 → 331・333、加算の「+{N}」354 → 359、確認用の「{見出し} {count}」359 → 364、千人撃破など 384・387・389 → 389・392・394、節目 391 → 396（`a4c216c` で、並びの枠の見出しの箱に足す幅の値と説明が増えた） |
| `Haichi.luau` | 伊賀1の拠点の名前 122〜129 → 123〜130（`dddeaa4` で拠点の型の name の説明が1行増えた。names.md の出典の121〜128行は `66675f3` の時点で、`6cb9ed4` で122〜129行にずれていた） |

`HudIsho.luau`（`0a35a4a` で丸の地の色が増えた）・`TairyokuWaku.luau`（`0a35a4a` で足した）・`EnemyService.luau`・`GeninKotaiService.luau`・`Kotaisen.luau`・`MichiShohekiService.luau`・`MichiShoheki.luau` とテストは、表の出典には無い（`GeninKotaiService.luau` の窓口と出力の行を書いた「対象外にしたもの」の行番号は、その commit の時点のもの）。
`HikeiNoticeController.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`TouchLayout.luau`・`DaiEnshutsu.luau`・`GundanNotice.luau`・`HikeiNotice.luau`・`Hikei.luau`・`HikeiMai.luau`・`TouchControlsController.luau` は変わっていない。
`0697f7a` で、表の出典にあるファイルを `8ad28c1` と突き合わせ、行を確かめた（`8ad28c1` の行の文を `0697f7a` の同じファイルで探し、同じ文があることを見た）。

### 足した文言

#117 の再出撃の保護の HUD の表示は、`5277aa6` で [hud.md](hud.md) の「画面下部の HUD」の表に足した。
文は `HUDController.luau` でなく共有のモジュール（`Saishutsugeki.luau`）にあるが、HUD に出る文なので hud.md のその表に入れた。

#179 の伊賀第1ステージの仮版の拠点の名前は、`66675f3` で [names.md](names.md) に「拠点」の表を作って足した。
名前は板の文（hud.md の `Senjo.KyotenBan`）の `{kyoten}` に入る固有名なので、names.md のステージの名前の後ろに置いた。
出典は `3ec2748` の時点の行である（`66675f3` と同じ）。

#134 の伊賀1・敗北確認のステージの名前と、試験の上忍4・5の名前と頭文字は、`14f76de` で足した。
足した先は、[names.md](names.md) のステージ・キャラクター・ミニマップの頭文字の表である。
出典は `2787d49` の時点の行である（`Characters.luau` は `14f76de` と同じ行、`Stages.luau` は `14f76de` では81行）。
ステージの名前は伊賀の暫定表示の Iga を含むので、`Stage.Iga1.Name` と同じく未照合にした。

#180 の拠点と秘計の地点の名札の文は、`2787d49` で [hud.md](hud.md) に「拠点と秘計の地点の名札」の表を作って足した。
文は共有のモジュール（`LabelSentaku.luau`）にあり、`LabelSentakuController.luau` が出す。
拠点の名札の2行目は、軍の名前（`LabelSentaku.luau` の `GUN_NAMES`）と耐久をつないで組む。
連結で組む文は文ごと1つの Key にする方がよいので（上の「英訳案の書き方」）、軍ごとに2行に分けた。
「 孤立」は孤立したときだけ足す文で、`Senjo.KyotenBan` と同じく行の中に書いた。
落石地点と大火計地域の訳は glossary.md に無かった。
秘計の説明の「決められた地点」「決められた地域」（set point・set area）にそろえて、Rockfall Point・Great Fire Area にした。
glossary.md の秘計の表に、仮採用でない訳案として足した。

#119 の見ている味方部隊の詳細の文は、`3b1f015` で [hud.md](hud.md) の「ミニマップ」の節に「見ている味方部隊の詳細」の表を作って足した。
文は共有のモジュール（`ButaiJotai.luau`）にあり、`MinimapController.luau` が出す。
3行目と4行目は、交戦中の相手の兵数と、率いる上忍の体力と低下をつないで組む。
連結で組む文は文ごと1つの Key にする方がよいので、つなぐ形ごとに `Plain` と `Kosen`・`Jonin` の2行に分けた。
足す部分（「  敵兵 {aiteHeisu}」「 低下」）は、`Label.Kyoten.Detail.*` の孤立と同じく行の中に書いた。
交戦・守備・伏兵部隊は glossary.md に無かったので、訳案として足した（交戦は Engagement、守備は Garrison、伏兵部隊は Ambush Unit）。
17行のうち、待機を重ねた `Minimap.Shosai.Jotai.TaikiSenpuku`・`Minimap.Shosai.Jotai.TaikiJunban` は、`35e5a2b` で画面に出なくなったので消した（下の「消した文言」）。

#119 のミニマップの詳細の見出しと所在、部隊を失った上忍の詳細、待機と移動の理由の文は、`b0367d1` と `5172960` の文で、[hud.md](hud.md) の「見ている味方部隊の詳細」の表に26行を足した。
出典は `5172960` の時点の行である（`Minimap.luau` と `MinimapController.luau` は `b0367d1` では18行と4行前）。
見出しの2行（`Minimap.Shosai.Midashi.*`）は `MinimapController.luau` に、所在の2行（`Minimap.Shosai.Shozai.*`）は共有のモジュール `Minimap.luau` に、ほかの22行は `ButaiJotai.luau` にある。
見出しは所在の有無で、2行目は理由と目指す拠点の有無で文の形が変わるので、形ごとに行を分けた（上の「英訳案の書き方」の、連結で組む文は文ごと1つの Key）。
`b0367d1` で足した理由の文（`ButaiJotai.RIYU` の帰還・合流・撤退・兵站をつなぎ直す・帰り道を開く・守備・交戦の順番待ち・潜伏中・防備・帰り道なし）は、`b58efe7` まではサーバーが理由を書かないので画面に出ず、`dd6b51b` から一部（帰還・守備など、コードが同じもの）が出るようになり、`5172960` で無くなった。
`5172960` で、#102 の理由のコードに合わせた動きの理由（`ButaiJotai.IDOU`。攻略・救援・帰還・再接続・撤退・突破・合流）と待つ理由（`ButaiJotai.TAIKI`。守備・交戦の順番待ち・潜伏中・戦力不足・帰り道なし・行き先が危険・停止中）と、部隊を失った上忍の「挑発に乗った」に替わったので、表には `5172960` の文を入れた（`Minimap.Shosai.Idou.*`・`Minimap.Shosai.Taiki.*`・`Minimap.Shosai.Jotai.Chohatsu`）。
理由の文の ID（仮）は、`ButaiJotai.IDOU`・`ButaiJotai.TAIKI` の理由のコードを Key に借りた。
理由は #102 の `dd6b51b` からサーバーが書くので、`5172960` では画面に出る（撤退と突破は敵軍の部隊だけが使うので、今の味方部隊の詳細には出ない）。
交戦の順番待ちと潜伏中は、前からある `Minimap.Shosai.Jotai.TaikiJunban`・`Minimap.Shosai.Jotai.TaikiSenpuku` の括弧の中と同じ文なので、同じ訳にした。
救援は glossary.md の Relief、守備は Garrison、兵数は Troops、挑発は秘計の名前の Taunt にそろえた。
攻略・帰還・再接続・合流・戦力不足などの理由と注目中は、`CONTEXT.md` に見出しの用語として無いので（攻略は方針の説明の中にある）、glossary.md には足していない（注目中は、hud.md の「見ている味方部隊の詳細」の「見ている」にそろえて Watching にした）。
26行のうち、見出しと所在の4行と、部隊を失った上忍の「待機（部隊なし）」（`Minimap.Shosai.Jotai.TaikiButaiNashi`）は、`35e5a2b` で画面に出なくなったので消した（下の「消した文言」）。

#109 のソロの初回死亡敗北の文は、`19b5547` で [hud.md](hud.md) の「画面上部の戦況」の表（`BattleStatus.SoloShibo`）と、[result.md](result.md) の「勝敗と理由」の表（`Result.Reason.SoloShibo`）に足した。
出典は `5172960` の時点の行である（`19b5547` と同じ行）。
倒れるは秘計の知らせの `HikeiNotice.Failure.Down`（Can't use while down）の down に、敗北はリザルトの見出しの Defeat にそろえた。
戦況の文は、兵力（今の英訳案は Respawns。`19b5547` の時点は Reserves）と混ぜないよう、日本語と同じく兵力の語を含めない。
ソロは `CONTEXT.md` の用語だが、画面に語として出ないので glossary.md には足していない。
戦況の `BattleStatus.SoloShibo` は、`2a0f0a5` で画面に出なくなったので消した（下の「消した文言」。同じ commit で、出撃前の画面の `Selection.Shutsugeki.SoloShibo` を足した）。

#182 の撃破の演出の文は、`07c4000` で共有のモジュール `GekihaEnshutsu.luau` に足され、`b58efe7` の `GekihaHyoji.luau` から画面に出る。
[hud.md](hud.md) の「画面下部の HUD」の下に「撃破の表示」の節を作り、連続撃破の札と節目の大見出しの3行を足した。
出典は `5172960` の時点の行である（`b58efe7` と同じ行。`GekihaEnshutsu.luau` は `07c4000` とも同じ行）。
1000 ごとの節目は日本語を漢数字で書くので、100 ごと・500 ごとの文（`Hud.Gekiha.Fushime`）と行を分けた（`Hud.Gekiha.FushimeSen`）。
英語は漢数字を使わず、どちらも数字で {value} KOs と書く。
連続撃破は glossary.md に無かったので、撃破の KOs にそろえて KO Streak として足した（訳案）。
加算のまとまりの「+{N}」は数なので訳さず、「範囲」の表の数と時間に入れた。

#181 の軍団の帳簿の画面の文は、`5fb7610`・`761741f`・`08d6b03`・`5e0f6d3` で足した（今は試験用ステージの伊賀1・軍団の帳簿（試作）でだけ出る）。
出典は `0ec31c3` の時点の行である。
[hud.md](hud.md) の「画面上部の戦況」の表に11行（`08d6b03`。#182 #119）、「見ている味方部隊の詳細」の表に9行（`5e0f6d3`。#119 #182）、「秘計の知らせ」の表に1行（`5fb7610` の `HikeiNotice.Failure.NoYobihei`）を足した。
[names.md](names.md) の「ステージ」の表に、`761741f` のステージの名前（`Stage.Iga1Gundan.Name`）を足した。
戦況の名前の札と士気のゲージの名前は、入らないときに短い形へ替える組なので、形ごとに行を分けた（`BattleStatus.Mei.*`・`BattleStatus.MeiShort.*`・`BattleStatus.ShikiMid.*`・`BattleStatus.ShikiShort`）。
兵力差は符号の付いた数を1つの差込変数にし、1行にした（`BattleStatus.Sa`。`2a0f0a5` で画面に出なくなったので消した）。
万の丸め（`BattleStatus.Man`）は、英語では千の位で丸める案にしたので、数の作り方を言語で替える仕組みが要る（PM判断 2026-10-21 で、近い数と分かる「~{N}k」の書き方を採った。下の「判断の記録」）。
ミニマップの3行目は予備兵を添える形ごとに行を分け（`Minimap.Shosai.Heisu.*Yobi`）、軍団の状態の札は状態のコードを Key に借りた（`Minimap.Shosai.Fuda.Gundan.*`）。
`CONTEXT.md` の「軍団と兵の数」の語（軍団・予備兵・総兵力・兵力差・再編・再起・帰還と帰還不能・退場）は glossary.md に無かったので、訳案として足した。
予備兵は兵力の Reserves と取り違えないよう Standby、総兵力の差は勝率と読ませないよう Troop Gap、再起は再出撃の Respawn と分けて Rally、退場は全滅と読ませないよう Out にした。
PM判断（2026-10-21）で、予備兵を Reserve Troops（短い欄では Reserves）に、兵力を Reserves から Respawns に直し、Standby は使わなくなった（下の「判断の記録」）。
日本語の画面の文の「兵力差」は、`CONTEXT.md` の総兵力の _Avoid_ にあった（再出撃の残り回数と混同するため）。PM判断（2026-10-21）で日本語の文を採り、`CONTEXT.md` の _Avoid_ を直して兵力差の語を足した（下の「判断の記録」）。

#181 #119 の `57a983f` のミニマップの詳細の文は、[hud.md](hud.md) の「見ている味方部隊の詳細」の表に21行を足した（今は試験用ステージの伊賀1・軍団の帳簿（試作）でだけ出る）。
出典は `5724161` の時点の行である。
2行目は、再編中・再編・中断の理由と選び直した先・中断の理由と待つ理由の形ごとに行を分け（`Minimap.Shosai.Jotai.Saihen`・`SaihenIdou`・`ChudanTo`・`ChudanMachi`）、理由の文はコードを Key に借りた（`Minimap.Shosai.Chudan.*`・`Minimap.Shosai.GundanRiyu.*`）。
再編中断は札でも理由でも Disrupted にし、停止中の halted と重なる Halted は採らなかった。
待つ理由の行き先が危険と帰り道なしは、前からある `Minimap.Shosai.Taiki.*` と同じ文なので同じ訳にした。
予備兵なしは、予備兵の短い欄の Reserves にそろえて No reserves にした（PM判断 2026-10-21）。
再編中断は `CONTEXT.md` の語（`b2ffe19`）だが、glossary.md には足していない（再編の Regroup の行で足りるかは、英語を出す段階で見る）。
21行のうち動きの理由と待つ理由の再編・再編中断の4行は、`43d9dfb` で画面に出なくなったので消した（下の「消した文言」）。
`a38d7cd` を照らしたときに、再編中断を glossary.md の「戦場」の表に訳案（Disrupted）として足し、札の行（`Minimap.Shosai.Fuda.Gundan.SaihenChudan`）の備考を「用語 再編中断」にした（PM判断で決めた訳ではない）。

#181 #119 #102 の `43d9dfb` の選び直し中の待つ理由は、[hud.md](hud.md) の「見ている味方部隊の詳細」の表に1行を足した（`Minimap.Shosai.Taiki.Erabinaoshi`）。
出るのは、帳簿の戦い（今は試験用ステージの伊賀1・軍団の帳簿（試作））で目的地の差し替えを外した部隊と、窓口の `OverrideMokutekichi <部隊 ID> off` で差し替えを外した部隊が、止まって次の方針の判断を待つ間である。
出典は `a38d7cd` の時点の行である。
文は再編中断の `{machi}`（`Minimap.Shosai.Jotai.Erabinaoshi`）と同じ `ButaiJotai.ERABINAOSHI` を引くが、待つ理由の表（`ButaiJotai.TAIKI`）の行なので、ほかの待つ理由と同じく理由のコードを Key に借りて行を分け、同じ訳の rerouting にした。
括弧の中に出るので小文字にした（Holding (rerouting)）。
同じ文の `Minimap.Shosai.Jotai.Erabinaoshi` の備考にも、同じ訳であることを書いた。
選び直しは `CONTEXT.md` に見出しの用語として無いので、glossary.md には足していない。

#119 #182 #181 の `35e5a2b` の守備の2行目は、[hud.md](hud.md) の「見ている味方部隊の詳細」の表に1行を足した（`Minimap.Shosai.Jotai.ShubiAt`）。
出るのは、上忍の部隊が拠点を守るときと、拠点の守備の部隊がほかの拠点を守るときである（担当の拠点を守るだけなら2行目を出さない）。
出典は `b566d68` の時点の行である（`35e5a2b` と同じ行）。
守備は glossary.md の Garrison を、守っている様子の形の Garrisoning にした（訳案）。
`CONTEXT.md` の守備の _Avoid_ のガードに当たる Guarding は、ガードの操作（Guard）と重なるので採らなかった。
括弧を使わずに Garrisoning の後ろに拠点の名前を置き、防備の `Minimap.Shosai.Jotai.BobiAt`（Defending {ikisaki}）と同じ形にした。
同じ commit で、それ自体が待つ様子の待つ理由（守備・交戦の順番待ち・潜伏中・停止中・選び直し中）を語だけで出すようになったが、語の文は前からある `Minimap.Shosai.Taiki.*` の行なので、行は足さずに英訳案を直した（下の「直した文言」）。
語だけの2行目は、`Minimap.Shosai.Jotai.IdouTo` の目指す拠点が無いときの `{riyu}` だけの形と同じく、文ごとの Key を作らない。

#109 #182 の `2a0f0a5` のソロの初回死亡敗北の説明は、[selection.md](selection.md) の「出撃の帯」の表に1行を足した（`Selection.Shutsugeki.SoloShibo`）。
出るのは、ロビーの出撃前の画面で、このまま出撃したらソロの初回死亡敗北が効くとき（出撃するメンバーが1人で、次の出撃の切り替えが入っている）だけである。
文は共有のモジュール `Shohai.luau` にあり、`ShutsugekiBar.luau` が出す。出典は `b566d68` の時点の行である（`2a0f0a5` と同じ行）。
倒れたら敗北は、消した戦況の `BattleStatus.SoloShibo` と同じ Defeat if downed にした。
1人の出撃は `CONTEXT.md` のソロ（1人で出撃した戦い。_Avoid_ はシングルプレイ・1人プレイ）なので Solo deployment にし、出撃は文の中の名詞の deployment にした（glossary.md の「出撃の形」）。
区切りの「、」は、後ろが前の決まりを言う形なので、上の「英訳案の書き方」の「, 」でなく「:」にした。
ソロは画面に語として出ない（日本語は「1人の出撃」と書く）ので、glossary.md には足していない。
折り返して高さが伸びる部品（`AutomaticSize`）なので、はみ出しの印は付けていない。英語は約245px で、狭い画面の欄（約192px）では2行になる見込みである（短い案の Solo: defeat if downed は約160px で1行）。

#182 #178 の `d3c1410` の「操作」の札は、[hud.md](hud.md) の「操作の名前とボタン表記」の表に2行を足した（`Hud.SosaFuda`・`Input.Label.Sosa.Gamepad`）。
出るのは、戦闘中に操作の案内が消えている間で、タッチの配置では出さない。
案内は、出撃の開始と入力の種類が替わったときに出してから 8 秒の後に 0.5 秒で薄くなって消えるほか、出している間に札か H・十字キー下を押しても消える。
札の文は `HUDController.luau` の `fudaText` が、出し直すボタンの表記（`InputMap.Sosa`）と「操作」をつないで組み、表記を RichText の font で金の字にする。
出典は `c4b7f1f` の時点の行である。
連結で組む文は文ごと1つの Key にする方がよいので（上の「英訳案の書き方」）、「{key} 操作」を1行にし、ゲームパッドの表記を前からある秘計の十字キーの表記と同じ形で別の行にした。
キーボードの H は英字だけなので、表に入れていない。
「操作」は、操作の一覧（案内）を出し直す札の名前なので Controls にし、ボタンなので頭を大文字にした。
十字キー下は、秘計の十字キー左・上・右（D-Pad Left・Up・Right）にそろえて D-Pad Down にした。
どちらも開発の仮の訳案として書き、PM判断（2026-10-21 11:50）で仮訳として採った（文書の上の仮裁定で、本人の確認・英語の表示の実装・実機の確認には数えない。下の「判断の記録」）。
操作の案内は `CONTEXT.md` に用語として無いので、glossary.md には足していない。
札は中身の幅に伸びる部品（`AutomaticSize`）なので、はみ出しの印は付けていない（英語は D-Pad Down Controls で約129px、日本語は十字キー下 操作で約88px）。

#119 の戦場の上忍と首領の名前は、`54b5fc5` で [names.md](names.md) に「戦場の上忍と首領の名前」の表を作って6行を足した。
表記の4行（`Senjo.Hyoki.*`）は `Characters.GUN_HYOKI` の軍と役目ごとの文で、名前の付く形（`Senjo.Name`）と番号の付く形（`Senjo.NameBango`）は `Characters.senjoNameOf` が組む。
連結で組む文は文ごと1つの Key にする方がよいので（上の「英訳案の書き方」）、つなぐ形ごとに行を分けた。
英語は表記と番号の間に空白を入れる（Enemy Jonin 1）ので、連結の作りを言語で替える仕組みが要る。
将は上忍の短い表記なので glossary.md の上忍の Jonin にし、軍は名札の2行目と同じく Forces を省いた Allied・Enemy にした（glossary.md に「軍と役目の表記」として足した。訳案）。
出典は `ed76ce1` の時点の行である。

#181 の上忍の一時退避と再出撃の知らせは、`ed7399d` で [hud.md](hud.md) の「秘計の知らせ」の下に「上忍の一時退避と再出撃の知らせ」の表を作って9行を足した。
文は共有のモジュール `GundanNotice.luau` にあり、`HikeiNoticeController.luau` が秘計の知らせと同じ並びに出す。
見出しは種類ごとの4行、下の文は種類と出た拠点の有無ごとの5行に分けた。
同じ commit の、上忍の撃破の後に残った部隊のミニマップの詳細の2行目は、[hud.md](hud.md) の「見ている味方部隊の詳細」の表に3行を足した（`Minimap.Shosai.Jotai.Saishutsugeki*`）。
画面では再起を本人の言葉の「再出撃」と書く（`CONTEXT.md` の再起）ので、英語も再出撃の Respawn 系にした（glossary.md の再起の行を直した。開発の訳案）。
一時退避は glossary.md に無かったので、Withdraw として足した（訳案）。
出典は `ed76ce1` の時点の行である。

#182 の PC の縦書きの撃破と、秘計の枚の使用済みの「済」は、`8386c6d` で [hud.md](hud.md) の「画面下部の HUD」の表に2行を足した（`Hud.GekihasuTate`・`Hud.HikeiSumi`）。
縦書きの文は、横書きの「撃破」と文字の並びが違う（改行で1字ずつ積む）ので、`Hud.Gekihasu` と行を分けた。
英語は縦に積まないので、KOs にした。
「済」は、消した「使用済み」（`Hud.HikeiUsed`）とタッチのボタンの `TouchControls.HikeiUsed` と同じ Used にした。
出典は `ed76ce1` の時点の行である。

#182 の拠点制圧の知らせは、`557d1a9` で [hud.md](hud.md) の「秘計の知らせ」の下に「拠点制圧の知らせ」の表を作って5行を足した。
文は共有のモジュール `DaiEnshutsu.luau` の `seiatsuTextOf` にあり、`HikeiNoticeController.luau` が秘計の知らせと同じ並びに出す。
見出しは1か所と、まとめた数を添える2か所からの2行、下の文は名前を1つ・2つ並べる形と、3か所から残りを数で書く形の3行に分けた（連結で組む文は文ごと1つの Key にする。上の「英訳案の書き方」）。
英語は2か所で and、3か所からは「, 」と and で名前を並べるので、日本語の「・」と同じ作りにならない（連結の作りを言語で替える仕組みが要る）。
拠点は glossary.md の Base、制圧は Capture で、見出しは Base Captured、下の文はリザルトの理由（`Result.Reason.TekigunHonjinSeiatsu`）と同じ動詞の Captured {kyoten} にした（訳案）。
見出しの数は数と並べるラベルの決まりで、数で形を変えない（Base Captured ×2）。
出典は `9d375a1` の時点の行である。

#182 の中にいる拠点の固定札の状態の札と2行目は、`ead10a9` で [hud.md](hud.md) の「中にいる拠点の固定札」の最後に表を作って6行を足した（`KoteiFuda.*`）。
`ead10a9` は日本語の文字列を足していない（軍の名前は `LabelSentaku.luau:162,163`、「耐久」は `LabelSentaku.luau:546`、「孤立」は `LabelSentaku.luau:550`、「兵糧庫」は秘計の兵糧庫の名前の `Hikei.luau:113` を引く）。
固定札の1行目の右端に孤立と兵糧庫の札を出し、通常の形の2行目を軍と耐久の見出し・ゲージ・数の欄に分け、省スペース版の2行目を孤立の無い1つの文にしたので、名札の2行目と同じ文（`Label.Kyoten.Detail.*`）では書けなくなった。
Key は PM判断（2026-10-22 11:45）で仮採用した決め方で、意味を持つ一文か状態のテンプレートを Key にし、変わる値は名前付きの差込変数、色は表示側で付けて訳文に `font` のタグを持たせない。
通常の形の見出し（`KoteiFuda.Taikyu` の {gun} 耐久）と省スペース版の文（`KoteiFuda.CompactDetail` の {gun} 耐久 {taikyu}/{taikyuMax}）をテンプレートにし、`{gun}` に入る軍の名前（`KoteiFuda.Gun.*`）と、状態の札（`KoteiFuda.Jotai.Koritsu`・`KoteiFuda.Jotai.Hyoroko`）を Key にした。
通常の形の右端の数の欄（{taikyu}/{taikyuMax}）は数なので訳さない（上の「範囲」）。
状態の札は、名札の文の末尾の「孤立」と秘計の名前の「兵糧庫」をコードでは引いているが、状態の名前として訳せるように Key を分けた（英訳案は今の Isolated・Granary と同じ）。
英訳案は、名札の2行目で仮採用した Forces を省く形（Allied・Enemy と Durability）のままである（訳案）。
出典は `ead10a9` の時点の行である（`8ad28c1` と同じ行）。

#181 #180 の試験用ステージの拠点の名前は、`dddeaa4` で [names.md](names.md) の「拠点」の表に5行を足した（`Kyoten.Test.*.Name`）。
前は名前が無く、名札・固定札・守備の部隊名・部隊の詳細の行き先と再編先・上忍の再出撃の知らせ・拠点制圧の知らせに拠点 ID（`MikataHonjin` など）を出していた。
本陣は伊賀1の伊賀の本陣・風魔の本陣と取り違えないよう日本語も軍で書く形なので、英語も Allied Main Camp・Enemy Main Camp にした（本陣は glossary.md の Main Camp。HQ は Avoid）。
西・中央・東は West・Center・East にした（訳案）。
Enemy Main Camp は英語の拠点の名前で一番長く、省スペース版の固定札の1行目で札が無くても末尾が切れる見込みなので、推定超過の印を付けた（上の「はみ出しの推定と対処案」）。
出典は `0697f7a` の時点の行である（`dddeaa4` と同じ行）。

### 直した文言

`Senjo.KyotenBan`（拠点の板）は、`66675f3` で `{kyoten}` に拠点の名前（無ければ拠点 ID）を入れた。
同じ commit で、伊賀第1ステージでも出撃したときから板を出すようになった（`Stages.luau` の `kyotenBan`）。
hud.md の画面・差込変数・出典・備考を直した。
日本語の文と英訳案は変わらないので、状態は訳案のままにした。

| ID（仮） | `210076b` の出典 | `3ec2748` の出典 |
|---|---|---|
| `Senjo.KyotenBan` | `KyotenService.luau:143,144` | `KyotenService.luau:151,152` |

`Senjo.KyotenBan` は、`2787d49` で画面に出なくなったので表から消した（下の「消した文言」）。

ミニマップの部隊の詳細の部隊名（hud.md の `Minimap.Shosai.ButaiName.*`）は、`87339fe`（#119 #162）で、用語集の避ける語を使わない形に直した。
避けたのは、`CONTEXT.md` の部隊・守備・伏兵部隊の Avoid にある隊・守備隊・伏兵隊である。
同じ commit で、hud.md の日本語と、glossary.md の守備と伏兵部隊の備考を直した。
英訳案は変わらないので、状態は訳案のままにした。
出典の行（`ButaiJotai.luau:138,140,142`）は変わらない。
上忍の部隊名の日本語の見積もり（約93px から約120px）は、同じ commit で hud.md を、`6632970` で README の見積もりを直した。
部隊名が入る交戦の相手（`Minimap.Shosai.Jotai.Kosen` の `{aite}`）と迎え撃つ相手（`Minimap.Shosai.Jotai.Geigeki` の `{ikisaki}`）の日本語の見積もりは、`6632970` を照らしたときに直した部隊名で数え直した。
試験の上忍1の部隊で、約165px と約143px が約174px と約171px になり、どちらも詳細の1行（約188px）の9割を超える。
英語の見積もりと印は変わらない。

| ID（仮） | `3b1f015` の日本語 | `87339fe` の日本語 |
|---|---|---|
| `Minimap.Shosai.ButaiName.Jonin` | {jonin}隊 | {jonin}の部隊 |
| `Minimap.Shosai.ButaiName.Fukuhei` | 伏兵隊 | 伏兵部隊 |
| `Minimap.Shosai.ButaiName.Shubi` | {kyoten}守備隊 | {kyoten}の守備 |

HUD の撃破数の見出し（hud.md の `Hud.Gekihasu`）は、`b58efe7`（#182）で撃破の表示を `GekihaHyoji.luau` に作り直したときに、「撃破数」から「撃破」に変わった。
見出しは数の右（タッチの配置では数の左）に、20px の太字で小さく出す。
hud.md の画面・日本語・出典・備考を直した。
英訳案は glossary.md の撃破・撃破数の KOs のまま変わらないので、状態は訳案のままにした。
欄は 240px の枠の上の見出しから 44px の「撃破」の欄になり、英語は約43px でぎりぎりの見込みになった（上の「はみ出しの推定と対処案」）。

| ID（仮） | `eda2f60` の日本語と出典 | `5172960` の日本語と出典 |
|---|---|---|
| `Hud.Gekihasu` | 撃破数（`HUDController.luau:324`） | 撃破（`GekihaHyoji.luau:1108`） |

`BattleStatus.Shiki.Mikatagun`・`BattleStatus.Shiki.Tekigun`（士気のゲージの名前）は、`08d6b03`（#182 #119）で `BattleStatusController.luau` の文から `BattleStatus.luau` の形の表（`SHIKI_TITLE`）に移った。
日本語の文は同じで、入らないときに替わる短い形（`BattleStatus.ShikiMid.*`・`BattleStatus.ShikiShort`）が増えた。
hud.md の画面・出典・備考を直した（出典は `0ec31c3` の行にし、`5172960` までの出典を括弧に残した）。
英訳案は変わらないので、状態は訳案のままにした。

| ID（仮） | `5172960` の出典 | `0ec31c3` の出典 |
|---|---|---|
| `BattleStatus.Shiki.Mikatagun` | `BattleStatusController.luau:74`（`210076b` は71行） | `BattleStatus.luau:228`（出すのは `BattleStatusController.luau:297`） |
| `BattleStatus.Shiki.Tekigun` | `BattleStatusController.luau:75`（`210076b` は72行） | `BattleStatus.luau:228`（出すのは `BattleStatusController.luau:297`） |

待つ理由のうち5行（hud.md の `Minimap.Shosai.Taiki.*`）は、`35e5a2b`（#119 #182）から括弧に入れずに語だけを2行目の頭に出すので、英訳案の頭を大文字に直した（glossary.md の「添え書きと様子」の頭だけ大文字）。
日本語の文と出典の行（`ButaiJotai.luau:120-126` と215。`5172960`・`a38d7cd` の時点）は変わらないので、状態は訳案のままにした。
画面の列も、待機の `{riyu}` から詳細の2行目に直した。
括弧の中に残る3行（`Minimap.Shosai.Taiki.Senryoku`・`Minimap.Shosai.Taiki.KeiroNashi`・`Minimap.Shosai.Taiki.Kiken`）は小文字のままである。
守備は、括弧の中の名詞の garrison から、行の頭で守っている様子を言う Garrisoning にした（訳案。glossary.md の守備）。
選び直し中は、再編中断の `{machi}`（`Minimap.Shosai.Jotai.Erabinaoshi`）では区切りの後ろの小文字の rerouting のままなので、同じ文の2つの Key の英語の形が分かれた。
LocalizationTable に入れるときも、形が違うので1つの Key にまとめずに分けておく。

| ID（仮） | `2dcbce7` の英訳案 | `b566d68` の英訳案 |
|---|---|---|
| `Minimap.Shosai.Taiki.Shubi` | garrison（Holding (garrison)） | Garrisoning |
| `Minimap.Shosai.Taiki.Junban` | waiting to engage（Holding (waiting to engage)） | Waiting to engage |
| `Minimap.Shosai.Taiki.Senpuku` | in hiding（Holding (in hiding)） | In hiding |
| `Minimap.Shosai.Taiki.Teishi` | halted（Holding (halted)） | Halted |
| `Minimap.Shosai.Taiki.Erabinaoshi` | rerouting（Holding (rerouting)） | Rerouting |

HUD の撃破の見出し（hud.md の `Hud.Gekihasu`）は、`8386c6d`（#182）で PC とタッチの配置で文が分かれた。
PC は 64px の数字のすぐ右に縦書きの「撃\n破」を出すので、新しい行（`Hud.GekihasuTate`）に足した（上の「足した文言」）。
`Hud.Gekihasu` はタッチの配置の横書きの「撃破」だけになり、hud.md の画面・出典・備考を直した（日本語と英訳案は同じで、状態は訳案のまま）。
部品を作るときの「撃破」（1350行）は置き場所を決めるときに書き換えるので、出典は書き換える行にした。

| ID（仮） | `5172960` の画面と出典 | `ed76ce1` の画面と出典 |
|---|---|---|
| `Hud.Gekihasu` | 右下の撃破の表示の見出し（数の右。タッチの配置では数の左）（`GekihaHyoji.luau:1108`） | タッチの配置の左上の撃破の表示の見出し（数の左）（`GekihaHyoji.luau:358`） |

ミニマップの詳細の軍団の状態の札の再起待ち（hud.md の `Minimap.Shosai.Fuda.Gundan.Saikimachi`）は、`ed7399d`（#181 の PM判断 2026-10-21 20:14）で「再起待ち」から「退避中」に変わった。
上忍がいないことを示す札にし、戻るかは2行目の再出撃待ち・再出撃不可で書くためである。
英訳案を Rallying から Withdrawn に直し（glossary.md の一時退避）、出典を `ed76ce1` の行にした（状態は訳案のまま）。
札の 64px に約69px で入らない見込みになり、印をぎりぎりから推定超過にした（上の「はみ出しの推定と対処案」）。

落石の説明（hikei-tokugi.md の `Hikei.Rakuseki.Description`）は、`887fc28`（#114 の PM判断 2026-10-21 22:25）で、岩を試合の終わりまで残す設定を既定の入にしたときに変わった。
一本道（塞ぐと区間の両端がほかの道でつながらない道）と、同じ軍を塞いで残している岩と合わせて両端が切れる岩だけは、今までどおり `{seconds}`（90）秒で消える。
英訳案を直し、出典を `ed76ce1` の行にした（状態は訳案のまま）。
落石地点は glossary.md の Rockfall point、一本道は the only road にした。
英語は4行から5行になり、短い訳で3行に入らなくなったので、見込みを折り返しなどに替えた。

| ID（仮） | 前の日本語と英訳案と出典 | `ed76ce1` の日本語と英訳案と出典 |
|---|---|---|
| `Minimap.Shosai.Fuda.Gundan.Saikimachi` | 再起待ち、Rallying（`ButaiJotai.luau:132`。`0ec31c3` の時点） | 退避中、Withdrawn（`ButaiJotai.luau:185`） |
| `Hikei.Rakuseki.Description` | 決められた地点の道を岩で塞ぎ、敵の兵站線を{seconds}秒切る、Block the road at a set point with rocks, cutting the enemy supply line for {seconds}s（`Hikei.luau:88`。`210076b` の時点） | 落石地点の道を岩で塞ぎ、戦いの終わりまで敵の兵站線を切る（一本道は{seconds}秒）、Block the road at a Rockfall point with rocks, cutting the enemy supply line until the battle ends ({seconds}s on the only road)（`Hikei.luau:98`） |

秘計の枚の使用済みの「済」（hud.md の `Hud.HikeiSumi`）は、`57790bb`（#182 の PM判断 2026-10-22 朝）から、タッチの秘計のボタンの名前の下の札にも出る。
タッチは前は「使用済み」（`TouchControls.HikeiUsed`）を出していた（下の「消した文言」）。
PC のキーの札と同じ定数（`HikeiMai.SUMI_TEXT`）の文なので、秘計の名前の枚とボタンと同じく1つの行にまとめ、画面・出典・備考を直した（日本語と英訳案は同じで、状態は訳案のまま）。
タッチの札は「済」1字に合わせた幅なので、英語の Used が入らない見込みになり、推定超過の印を付けた（上の「はみ出しの推定と対処案」）。

| ID（仮） | `ed76ce1` の画面と出典 | `9d375a1` の画面と出典 |
|---|---|---|
| `Hud.HikeiSumi` | 秘計の枚のキーの札（`HikeiMai.luau:43`。出すのは `HUDController.luau:697`） | 秘計の枚のキーの札と、タッチの秘計のボタンの名前の下の札（`HikeiMai.luau:46`。出すのは `HUDController.luau:697`・`TouchControlsController.luau:282`） |

連続撃破の札の文（hud.md の `Hud.Gekiha.Renzoku`）は、`ecabfe5`（#182 の PM判断 2026-10-22 09:45 の原案比較）で、「連続撃破 {count}」の1つの文から、見出しの「連続撃破」（14px の金属の色）と右の数（20・24・28px）の2つの部品に分かれた。
画面に出る文字列は見出しだけになり、数は訳さないので、日本語を「連続撃破」、英訳案を KO Streak にして差込変数を外し、画面・出典・備考を直した（状態は訳案のまま）。
「連続撃破 {count}」の文（`GekihaEnshutsu.renzokuText`）は、確認用の Attribute（`Moji`・`SaigoGekihaWaku`）だけに残る。
英語も見出しを左・数を右に並べたまま使え（KO Streak 100）、札の見積もりは約134px で、前と同じく印は付かない（上の「はみ出しの推定と対処案」）。

| ID（仮） | 前の日本語と英訳案と出典 | `ecabfe5` の日本語と英訳案と出典 |
|---|---|---|
| `Hud.Gekiha.Renzoku` | 連続撃破 {count}、KO Streak {count}（`GekihaEnshutsu.luau:252`。`9d375a1` の時点。hud.md の前の出典は `5172960` の時点の192行） | 連続撃破、KO Streak（`GekihaEnshutsu.luau:213`。出すのは `GekihaHyoji.luau:671`・`HikeiNoticeController.luau:517`） |

拠点の名札と固定札の2行目（hud.md の `Label.Kyoten.Detail.*`）は、`76ef647`（#182 の PM判断 2026-10-22 朝）で、軍の名前・「耐久」・今の耐久・上限・「孤立」の部分（`LabelSentaku.kyotenDetailParts`）に分けて組むようになった。
ワールドの名札は部分をつないだ1つの文で、固定札は部分ごとに色を変える RichText で出す（つなげた文は前と同じ）。
日本語と英訳案は変わらないので、状態は訳案のままにし、出典を `76ef647` の行に直した。
英語も同じ順に並ぶが、翻訳の表の Key の分け方は決めていなかった（PM判断 2026-10-22 11:45 で決め方を仮採用し、`ead10a9` の組み方に合わせて `KoteiFuda.*` を足した。下の「判断の記録」）。

| ID（仮） | `9d375a1` の出典 | `76ef647` の出典 |
|---|---|---|
| `Label.Kyoten.Detail.Mikatagun` | `LabelSentaku.luau:162,524,526`（hud.md は `2787d49` の時点の117・383・385行） | `LabelSentaku.luau:162,546,550`（組むのは525・527行、固定札の RichText は `LabelSentakuController.luau:203-206`） |
| `Label.Kyoten.Detail.Tekigun` | `LabelSentaku.luau:163,524,526`（hud.md は `2787d49` の時点の118・383・385行） | `LabelSentaku.luau:163,546,550`（組むのは525・527行、固定札の RichText は `LabelSentakuController.luau:203-206`） |

連続撃破の札の見出し（hud.md の `Hud.Gekiha.Renzoku`）は、`3917eff`（#182 の PM判断 2026-10-22 09:45）で、札を置けないタッチの画面の秘計の知らせの並びの枠でも、RichText の1つの文の一部でなく、見出しの部品（`Midashi`）に書くようになった。
日本語・英訳案・状態は変わらないので、出典の出す行だけを直した。

| ID（仮） | `ecabfe5` の出典 | `3917eff` の出典 |
|---|---|---|
| `Hud.Gekiha.Renzoku` | `GekihaEnshutsu.luau:213`（出すのは `GekihaHyoji.luau:671`・`HikeiNoticeController.luau:517`） | `GekihaEnshutsu.luau:213`（`3917eff` から247行。出すのは `GekihaHyoji.luau:671`・`HikeiNoticeController.luau:691`） |

拠点の名札の2行目（hud.md の `Label.Kyoten.Detail.*`）は、`ead10a9`（#182）から中にいる拠点の固定札に出さなくなった（固定札は `KoteiFuda.*` の組み方で、孤立は1行目の札にした。上の「足した文言」）。
ワールドの名札の文と Key は変わらないので、画面・出典（固定札の RichText の行を外した）・備考を直した（日本語・英訳案・状態は変わらない）。
省スペース版の固定札の分の推定超過は、`KoteiFuda.CompactDetail` に分けて数えた（上の「はみ出しの推定と対処案」）。

| ID（仮） | `76ef647` の画面と出典 | `ead10a9` の画面と出典 |
|---|---|---|
| `Label.Kyoten.Detail.Mikatagun` | 拠点の名札と固定札の2行目（`LabelSentaku.luau:162,546,550`。組むのは525・527行、固定札の RichText は `LabelSentakuController.luau:203-206`） | 拠点の名札の2行目（`LabelSentaku.luau:162,546,550`。組むのは525・527行） |
| `Label.Kyoten.Detail.Tekigun` | 拠点の名札と固定札の2行目（`LabelSentaku.luau:163,546,550`。組むのは525・527行、固定札の RichText は `LabelSentakuController.luau:203-206`） | 拠点の名札の2行目（`LabelSentaku.luau:163,546,550`。組むのは525・527行） |

### 消した文言

`2787d49`（#180）で、次の3行の文言が画面に出なくなったので、hud.md から消した。
表の行を消したのは初めてなので、ID と理由をここに残す。
名札の文（hud.md の `Label.*`）は文の作りが違うので、消した行を直さずに別の ID で足した。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Senjo.KyotenBan` | {kyoten} {taikyu}/{taikyuMax} 孤立 | {kyoten} {taikyu}/{taikyuMax} Isolated | 拠点の板に文字（BillboardGui）を出さなくなり、名札（1行目の拠点の名前と `Label.Kyoten.Detail.*`）に替わった。文（`KyotenService.luau:156,157` の `labelOf`）は、窓口 `SetKyotenTaikyu`・`SetKyotenGun` の返す文にだけ残る（「範囲」の窓口の返す文） |
| `Senjo.RakusekiChiten` | 落石 {mejirushi} | Rockfall {mejirushi} | 文をコードから消し、名札（`Label.Rakuseki.*`）に替わった。目印の名前（`R1` など）は、窓口の `ShowLabelId` を入れた人の名札にだけ添える（「範囲」の名札の ID の表示） |
| `Senjo.DaikakeiChiiki` | 大火計 {mejirushi} | Great Fire {mejirushi} | 文をコードから消し、名札（`Label.Daikakei.*`）に替わった。目印の名前（`D1` など）の扱いは `Senjo.RakusekiChiten` と同じ |

`b58efe7`（#182）で `HUDController.luau` の「撃破数」は無くなったが、同じ見出しが `GekihaHyoji.luau` の「撃破」に替わったので、行を消さずに直した（上の「直した文言」）。

`43d9dfb`（#181 #119 #102）で、`57a983f` で足した次の4行の文言が画面に出なくなったので、hud.md から消した。
理由のコードの表（`ButaiJotai.IDOU`・`ButaiJotai.TAIKI`）から消え、部隊の理由が再編・再編中断でも、照らした軍団の状態が同じでなければ、理由が無いものとして2行目を書くようになった。
再編・再編中・再編中断の語は、ほかの行（`Minimap.Shosai.Fuda.Gundan.Saihen`・`Minimap.Shosai.Fuda.Gundan.SaihenChudan`・`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`・`Minimap.Shosai.Jotai.ChudanTo`）の文として画面に残る。
消した `Minimap.Shosai.Idou.Saihen` を引いていた `Minimap.Shosai.Jotai.SaihenIdou` の備考は、札の再編中と同じ訳であることに直した。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Idou.Saihen` | 再編 | Regrouping | 動きの理由の表から消した。上忍が率いて再編中の部隊の2行目は、軍団の状態の文（`Minimap.Shosai.Jotai.SaihenIdou` の「再編 → {saki}」）で書く。照らして合わなければ（帳簿の様子が無い、再編を終えた後など）、理由が無いものとして進軍の文（`Minimap.Shosai.Jotai.ShingunTo`・`Minimap.Shosai.Jotai.Shingun`）で書く |
| `Minimap.Shosai.Idou.SaihenChudan` | 再編中断 | Disrupted | 同じく消した。再編中断の部隊の2行目は、軍団の状態の文（`Minimap.Shosai.Jotai.ChudanTo` の「{中断の理由} → {saki}」。中断の理由が分からなければ札の「再編中断」を頭に置く）で書く |
| `Minimap.Shosai.Taiki.Saihen` | 再編中 | regrouping | 待つ理由の表から消した。「待機（再編中）」を出さず、再編先にとどまる間は軍団の状態の文（`Minimap.Shosai.Jotai.Saihen` の「再編中（{saki}）」）で、再編を終えた直後は「待機（選び直し中）」（`Minimap.Shosai.Taiki.Erabinaoshi`）で書く。照らして合わなければ「待機」 |
| `Minimap.Shosai.Taiki.SaihenChudan` | 再編中断 | disrupted | 同じく消した。「待機（再編中断）」を出さず、向かえる先が無い間は軍団の状態の文（`Minimap.Shosai.Jotai.ChudanMachi` の「{中断の理由}・{待つ理由}」）で、判断の停止中は「待機（停止中）」で書く |

`35e5a2b`（#119 #182 #181）で、次の7行の文言が画面に出なくなったので、hud.md から消した。
#182 の PM判断（2026-10-21 06:57）の説明的な注釈の削減で、見ている対象を「注目中」の文字でなく印と輪で示し、対象の名前と待つことを2度書かないようにしたためである。
見出しと所在の4行は、文（`MinimapController.luau:891` と `Minimap.luau:288,290`。`a38d7cd` の時点）と所在の計算（`Minimap.shozaiOf`）をコードから消した。
待機を重ねた3行は、文（`ButaiJotai.luau:388,390,507`。`a38d7cd` の時点）をコードから消し、同じ場面に残る語の行（`Minimap.Shosai.Taiki.Senpuku`・`Minimap.Shosai.Taiki.Junban`・`Minimap.Shosai.Jotai.Taiki`）で書く。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Midashi.Plain` | ◆ 注目中 | ◆ Watching | PC の詳細の見出しの行を外した。見ている対象は、詳細の1行目の頭とミニマップの輪の上とワールドの対象の上の同じ「◆」と輪で示す |
| `Minimap.Shosai.Midashi.Shozai` | ◆ 注目中 ・ {shozai} | ◆ Watching / {shozai} | 同じく外した。見ている対象の居場所は、ミニマップの輪とワールドの「◆」で示す（推定超過の印と、日本語でもはみ出す見込みの1か所も外した） |
| `Minimap.Shosai.Shozai.Chikaku` | {kyoten}の近く | Near {kyoten} | 見出しの所在の文で、所在の計算（`Minimap.shozaiOf`）と `Config.luau` の Minimap 節の ShozaiNearDistance と一緒に消した |
| `Minimap.Shosai.Shozai.Aida` | {kyotenA}と{kyotenB}の間 | Between {kyotenA} and {kyotenB} | 同じく消した |
| `Minimap.Shosai.Jotai.TaikiSenpuku` | 待機（潜伏中） | Holding (in hiding) | 潜んでいる伏兵部隊の2行目は、待つ理由の語（`Minimap.Shosai.Taiki.Senpuku` の「潜伏中」、In hiding）だけを出す |
| `Minimap.Shosai.Jotai.TaikiJunban` | 待機（交戦の順番待ち） | Holding (waiting to engage) | 交戦の順番待ちの部隊の2行目は、`Minimap.Shosai.Taiki.Junban` の「交戦の順番待ち」（Waiting to engage）だけを出す（ぎりぎりの印も外した） |
| `Minimap.Shosai.Jotai.TaikiButaiNashi` | 待機（部隊なし） | Holding (no unit) | 部隊を失った上忍の理由の無い待機は、`Minimap.Shosai.Jotai.Taiki` の「待機」だけを出す。部隊を失ったことは3行目の `Minimap.Shosai.Heisu.ButaiNashi`（部隊なし）で書く |

`2a0f0a5`（#182 #109）で、次の2行の文言が画面に出なくなったので、hud.md から消した。
#182 の PM判断（2026-10-21 06:54）で、戦闘中の画面上部に死亡の条件と兵力差を常設しないことにしたためである。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `BattleStatus.SoloShibo` | 倒れたら敗北 | Defeat if downed | 文（`BattleStatus.luau:55` の `SOLO_SHIBO_TEXT`。`a38d7cd` の時点）をコードから消した。ソロの初回死亡敗北が効いている出撃では、戦況の中央に何も出さない。倒れたら敗北になることは、出撃前の画面の `Selection.Shutsugeki.SoloShibo`（「1人の出撃は、倒れたら敗北」）で知らせる |
| `BattleStatus.Sa` | 兵力差 {sa} | Troop Gap {sa} | 戦況の3段目を外した。差の数は確認用の Attribute（`PlayerGui.BattleStatus.Panel` の Sa）に、文（`BattleStatus.luau:151` の `SA_TEXT` と `saText`）は窓口 `SetSoheiryoku` の返す文にだけ残る（「範囲」の窓口の返す文）。訳の Troop Gap は glossary.md の兵力差に残す |

`d3c1410`（#182 #178）で、次の1行の文言が画面に出なくなったので、hud.md から消した。
#182 の PM判断（2026-10-21 09:50。HUD の監査の 13）で、操作の案内にどのゲームでも同じ Roblox 標準のジャンプを出さず、キーボードの表記の行も左下の枠の幅に収めることにしたためである。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Input.Hint.Jump` | ジャンプ | Jump | 操作の案内の項目（`InputMap.luau:146` の `hints`。`b566d68` の時点）から外した。表記の `InputMap.JumpLabels`（Space・A。英字だけなので表に入れていなかった）も消した。ジャンプの操作（Roblox 標準の Space・A とスマホのジャンプボタン）は変わらない |

`8386c6d`（#182）で、次の1行の文言が PC の HUD に出なくなったので、hud.md から消した。
#182 の PM判断（2026-10-21 20:52、本人の資料の A「墨斬り」）で、秘計の枚の使用済みを、キーの札の短い「済」と斜線と減彩で示すことにしたためである。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Hud.HikeiUsed` | 使用済み | Used | 秘計の枚の右上の文（`HUDController.luau:255`。`7bf0b39` の時点）をコードから消し、キーの札の「済」（`Hud.HikeiSumi`。英訳案は同じ Used）に替えた。タッチの秘計のボタンの「使用済み」（`TouchControls.HikeiUsed`）は、`57790bb` まで残った |

`57790bb`（#182）で、次の1行の文言がタッチの秘計のボタンに出なくなったので、hud.md から消した。
#182 の PM判断（2026-10-22 朝）で、スマホの秘計の枚の使用済みも、PC と同じ短い「済」を読める大きさの札で示すことにしたためである（前の「使用済み」は 18px で、一番小さいスマホで約7px になっていた）。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `TouchControls.HikeiUsed` | 使用済み | Used | タッチの秘計のボタンの下の文（`TouchControlsController.luau:281`。`ed76ce1` の時点）をコードから消し、名前の下の「済」の札（`Hud.HikeiSumi`。英訳案は同じ Used）に替えた。「使用済み」はどの画面にも出なくなった（失敗の理由の `HikeiNotice.Failure.Used` の「この戦いで使用済みです」は別の文） |

### 出る場面が変わった文言

`66675f3`（下の表の上の4つ）と、`14f76de`・`2787d49`・`3b1f015`（その次の4つ）、`f666517`・`7316576`・`38641dd`（その次の3つ）、`f49ac82`・`e3c1abe`（その次の2つ）、`b0107c5`・`a37c59c`・`6cb9ed4`（その次の3つ）、`eda2f60`（その次の1つ）、`b0367d1`・`67ba100`・`19b5547`・`dd6b51b`（その次の8つ）、`08d6b03`・`5e0f6d3`・`761741f`（その次の6つ）、`7bbfe62`・`57a983f`（その次の2つ）、`43d9dfb`（その次の2つ）、`35e5a2b`・`6c866dd`・`2a0f0a5`・`b566d68`（その次の7つ）、`0051735`・`d3c1410`・`624e5ac`・`c4b7f1f`（その次の4つ）、`dec3c0e`・`13abb33`（その次の2つ）、`599dc17`・`d05558b`・`54b5fc5`・`5241b07`・`ed7399d`・`887fc28`・`c5be953`・`8386c6d`（その次の12）、`557d1a9`・`593a441`（その次の4つ）、`76ef647`・`1fc2032`・`ecabfe5`（その次の6つ）、`3917eff`・`ead10a9`（その次の5つ）、`dddeaa4`・`0a35a4a`（下の2つ）で、文言は変えずに出る場面が変わったものがある。
表の行は文言がコードにある限り残し、英訳案も変えていない。

| 文言 | 変わったこと |
|---|---|
| ステージの行の準備中（selection.md の `Selection.Stage.Closed.StageNotReady`） | 伊賀第1ステージに配置の構成が入り、準備中でなくなった。今の定義表に準備中のステージは無く、この添え書きは出ない |
| 配置が準備中の拒否の理由（selection.md の `Reject.StageNotReady.*`） | 伊賀第1ステージの行を押したときには出なくなった。代わりに、プレースに拠点の目印が無いステージ（道具で仮版の目印を置く前の伊賀第1ステージなど）への出撃をサーバーが断ったときに、下の文に出る（上の「はみ出しの推定と対処案」） |
| 場所が無いときの拒否の理由（selection.md の `Reject.KukakuMissing`） | 伊賀第1ステージへ出撃できるようになったので、プレースに伊賀第1ステージの区画か出撃地点が無ければ下の文に出る |
| 試験の首領と上忍1〜3の名前と頭文字（names.md の `Character.Shiken*`） | 伊賀第1ステージの仮版でも、敵軍の首領と上忍1・2、味方軍の上忍3として頭上の名札とミニマップに出る（人選の確定の #14 まで） |
| 試験の首領と上忍1〜3の名前と頭文字（names.md の `Character.Shiken*`） | `14f76de` から、伊賀1・敗北確認にも出る。首領と上忍3の役は伊賀第1ステージの仮版と同じで、敵軍の上忍は4・5を加えた4人になる |
| 拠点の名前（names.md の `Kyoten.*.Name`） | `2787d49` から、拠点の板の文の `{kyoten}` でなく、名札の1行目に出す。名札は各自の画面で選んだ3件までなので、遠い拠点の名前はその拠点の方を向いたときだけ出る。`14f76de` から、伊賀1・敗北確認でも同じ名前を出す |
| 拠点の名前（names.md の `Kyoten.*.Name`） | `3b1f015` から、ミニマップの部隊の詳細の守備の部隊名（`Minimap.Shosai.ButaiName.Shubi`）と進軍の行き先（`Minimap.Shosai.Jotai.ShingunTo`）にも入る |
| 上忍の名前（names.md の `Character.*.Name`） | `3b1f015` から、ミニマップの部隊の詳細の部隊名（`Minimap.Shosai.ButaiName.Jonin`）にも入る |
| 拠点と秘計の地点の名札（hud.md の `Label.*` と、1行目の拠点の名前） | `f666517` から、中にいる拠点・注目の拠点・今使える秘計の地点・近くのものの順に置く。注目の拠点（向いている先の拠点）と今使える秘計の地点の名札が、3件の上限か画面の上の重なりでぶつかったときに、出なくなるのは今使える秘計の地点の名札の方になった（前は注目の拠点の名札の方） |
| 見ている味方部隊の詳細（hud.md の `Minimap.Shosai.*`） | `7316576` から、PC の窓でも、ほかの部品（右下の秘計の枚・撃破数、左下の台詞など）と重なって詳細を置けない窓では出さない。秘計を持ち込んでいれば高さ 536 ピクセルより低い窓、持ち込んでいなければ 468 ピクセルより低い窓などで隠れる。ミニマップの部隊の印と見ている味方部隊の輪は出したまま |
| 拠点の名前と、拠点の名札の2行目（names.md の `Kyoten.*.Name` と hud.md の `Label.Kyoten.Detail.*`） | `38641dd` から、中にいる拠点1つを、カメラの向きによらず画面の決まった位置の固定札（ScreenGui `KoteiFuda`）にも、名札と同じ文で出す。固定札を出している拠点のワールドの名札は出さず、名札は固定札と合わせて3件までにする。置ける場所の無い画面と、固定札を止めている間（`Config.luau` の LabelSentaku 節の KoteiFuda と窓口の `SetKoteiFuda`）は、今までどおりワールドの名札で出す。窓口の `ShowLabelId` を入れた人の固定札には、1行目に拠点 ID も添える（開発確認用） |
| 拠点の名前と、拠点の名札の2行目（names.md の `Kyoten.*.Name` と hud.md の `Label.Kyoten.Detail.*`） | `f49ac82` から、固定札の5つの定位置がどれも埋まる画面では、ほかの部品の縁に沿う空き領域（`FreeSpace`）にも固定札を置く。`38641dd` では置けずにワールドの名札で出していた、安全な範囲が 667×375 のタッチの画面と、PC の 780×500・780×600 の窓などでも、固定札に出すようになった |
| 拠点の名前と、拠点の名札の2行目（names.md の `Kyoten.*.Name` と hud.md の `Label.Kyoten.Detail.*`） | `e3c1abe` から、通常の固定札を置けない画面では、幅・高さ・内側の余白を詰めた省スペース版の固定札（縮める前 132×38px）に、同じ名前と2行目を出す。安全な範囲が 560×240・567×261・568×262 の一番低いスマホの横画面と、PC の 760×480・900×420 の窓などで、ワールドの名札の代わりに出す。667×317・667×375 のスマホ、PC の 780×500 の窓、1179×761 のタブレットは、通常の固定札のまま。`38641dd` の行の置ける場所の無い画面は、省スペース版も置けない画面だけになった。省スペース版も置けないのは、タッチの配置では安全な範囲の幅が 568 ピクセル以下か高さが 233 ピクセル以下の画面の一部（560×286・600×233 など）、PC では 640×360 などの小さい窓である（`40ed1c1` の `TouchLayout.luau` を Lune で1〜2ピクセルごとに調べた） |
| 拠点の名前と、拠点の名札の2行目（names.md の `Kyoten.*.Name` と hud.md の `Label.Kyoten.Detail.*`） | `b0107c5` から、タッチの配置では通常の固定札も、省スペース版と同じく移動のサムスティックの範囲（左から幅の4割、上から高さの3分の1より下）と Gap（`Config.luau` の TouchControls 節）以上あけて置く。前の置き場所が範囲と重なるか Gap より近かった画面だけ、置き場所が変わった。安全な範囲が 667×317・750×311・814×351・800×302 のスマホと、タッチの配置の 780×500 では、通常の固定札のまま範囲の外の空き領域（`FreeSpace`）に移った。667×317 は、範囲に約19ピクセル入っていた下の段の真ん中から、部隊の詳細の下でチャージ攻撃と通常攻撃のボタンの上に移り、800×302 は戦況の下で左上の秘計のボタンの右に移った。640×302 のスマホなどは範囲の外に通常の固定札を置けず、省スペース版になった（640×302 では下の段の真ん中）。省スペース版になった画面では、英語の2行目は孤立していなくても収まらない見込みである（推定。見積もりと印は変わらない）。範囲から Gap 以上離れていた画面（667×375 のスマホ、1179×761 のタブレット、560×240・567×261・568×262 の省スペース版など）と PC の窓の置き場所は変わらず、どちらも置けない画面も変わらない（`40ed1c1` と `6cb9ed4` の `TouchLayout.luau` を、幅 480〜1400・高さ 200〜700 の横画面で1ピクセルごとに Lune で比べた。置き場所が変わったのは幅 944・高さ 574 ピクセル以下の 71,313 通りで、そのうち省スペース版に移ったのは幅 683 ピクセル以下の 7,050 通り。どちらも置けないのは前と同じ 7,183 通り） |
| 見ている味方部隊の詳細（hud.md の `Minimap.Shosai.*`） | `a37c59c` から、詳細を出す部隊の選び方が変わった。カメラの向きの先の味方部隊を、カメラの位置でなく自分のキャラクターの位置から測って選び、キャラクターから 15 スタッド（`Config.luau` の Minimap 節の ChumokuMinDistance。仮の値）以内の部隊は向きでは選ばない（#119 の PM判断 2026-10-20 朝）。キャラクターのそばの部隊（拠点の守備の `Minimap.Shosai.ButaiName.Shubi` など）より、向いた先の遠くの部隊の詳細が出る。まだ選んでいないときと選んだ部隊がいなくなったときは、そばの部隊も含めて一番近い部隊の詳細を出す。詳細の文と、詳細を出す画面は変わらない |
| 敵軍の秘計で出る文言（hud.md の秘計の知らせの `HikeiNotice.Hatsudo`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire` と見出しの秘計の名前（hikei-tokugi.md の `Hikei.*.Name`）、`{user}` に入る試験の首領と上忍1・2の名前（names.md の `Character.Shiken*`）、hud.md の `Senjo.Hyoroko`・`Senjo.Doyo`・`Minimap.Hyoroko`・`Minimap.Shosai.ButaiName.Fukuhei`） | `6cb9ed4` から、伊賀1・敗北確認でも出る。この設定だけ、敵軍の試験の上忍1（挑発・落石）・試験の上忍2（兵糧庫・爆破罠）・試験の首領（鬼神化・大喝・伏兵）が秘計を持ち込む（#135 の PM判断 2026-10-20 朝。正式な配役と持ち込みではない）。知らせは発動・打ち消し・期限切れで出撃メンバー全員に出し、敵軍の大喝でプレイヤーの鬼神化が打ち消されたときも出る。兵糧庫の札と字は敵軍の兵糧庫にも出し、動揺は敵軍の大喝を受けたプレイヤーの頭上に出す。奇襲した敵軍の伏兵部隊は、交戦する味方部隊の詳細の相手（`Minimap.Shosai.Jotai.Kosen` の `{aite}`）に伏兵部隊として入る。敵軍の伏兵部隊と爆破罠の札（`Senjo.Fukuhei`・`Senjo.Bakuhawana`）は出さない。前に敵軍が秘計を持ち込むのは試験用ステージだけで（窓口の `SetHikeiMochikomi` で入れたときを除く）、通常の伊賀1の敵軍は今も持ち込まない |
| 敵軍の鬼神化と大喝で出る文言（hud.md の秘計の知らせの `HikeiNotice.Hatsudo`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire` と見出しの秘計の名前（hikei-tokugi.md の `Hikei.Kishinka.Name`・`Hikei.Daikatsu.Name`）、`{user}` に入る試験の首領と上忍1・2の名前（names.md の `Character.Shiken*`）、hud.md の `Senjo.Doyo`） | `eda2f60` から、試験用ステージの敵軍の持ち込みも伊賀1・敗北確認と同じ割り当てになった（試験の上忍1は挑発・落石、試験の上忍2は兵糧庫・爆破罠、試験の首領は鬼神化・大喝・伏兵。#135 の PM判断 2026-10-20 11:45）。前は試験の上忍1も鬼神化を、試験の上忍2も大喝を持ち、試験の首領と重なっていた。試験用ステージでも、敵軍の鬼神化と大喝の知らせ（発動・期限切れと、プレイヤーの大喝で敵軍の鬼神化が打ち消されたとき）の `{user}` に入るのは試験の首領だけになった。試験の上忍1は率いる部隊（Teki1）が交戦しても鬼神化せず、試験の上忍2は鬼神化したプレイヤーが近づいても大喝を使わない。敵軍の大喝でプレイヤーの鬼神化が打ち消されたときの知らせと、プレイヤーの頭上の動揺は、試験の首領の大喝でだけ出る。敵軍の鬼神化と大喝は、どちらも1戦に1回までになった（前は2人が1回ずつ使えた）。敵軍が持ち込む秘計は9枚から7枚になり、7種は変わらない。挑発・落石・兵糧庫・爆破罠・伏兵の持ち主と、秘計を使う条件・敵軍全体の使用間隔・効果の数値・知らせの文は変わらない。通常の伊賀1の敵軍は今も持ち込まない |
| 見ている味方部隊の詳細（hud.md の `Minimap.Shosai.*`） | `b0367d1` から、PC では4行の上に見出しの行（`Minimap.Shosai.Midashi.*`）を足し、詳細を 200×76px から 200×92px にした。詳細を置けない PC の窓の高さの境は、どの幅でも 16 ピクセル上がった（秘計を持ち込んでいれば幅 694 ピクセル以上の窓で 536 から 552、持ち込んでいなければ幅 1074 ピクセル以上の窓で 468 から 484。`eda2f60` と `5172960` の `TouchLayout.pcButaiShosaiOf` を、幅 400〜2000 ピクセルで1ピクセルごとに Lune で比べた）。タッチの配置では見出しの行を出さず、詳細は 200×76px のまま、1行目の部隊名の頭に「◆ 」を付ける（部隊名が約18px 長くなる）。部隊を失って生き残った味方の上忍も見ている対象の候補にし、選んだときは上忍の詳細（1行目の上忍の名前と、`Minimap.Shosai.Jotai.TaikiButaiNashi` など）を出す |
| 上忍の名前（names.md の `Character.*.Name`） | `b0367d1` から、部隊を失って生き残った味方の上忍の詳細の1行目にも、そのまま出す（「の部隊」を付けない。タッチの配置では頭に「◆ 」を付ける）。試験用ステージ・伊賀第1ステージの仮版・伊賀1・敗北確認の味方軍の上忍は、どれも試験の上忍3である |
| 拠点の名前（names.md の `Kyoten.*.Name`） | `b0367d1` から、PC のミニマップの詳細の見出しの所在（hud.md の `Minimap.Shosai.Midashi.Shozai`）にも入る。拠点の範囲の中ならその拠点の名前だけを、外なら `Minimap.Shosai.Shozai.Chikaku`・`Minimap.Shosai.Shozai.Aida` の中に入れる。`5172960` から、詳細の2行目の目指す拠点と合流先（`Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.BobiAt`）にも入る。名前の無い試験用ステージの拠点は、拠点 ID の識別子を出す |
| 見ている味方部隊の詳細（hud.md の `Minimap.Shosai.*`） | `67ba100` から、キャラクターから 15 スタッド以内のそばの部隊のうち、倒れていない上忍に率いられた部隊と部隊を失った上忍だけは、画面の中央（カメラの向きから 6 度以内。キャラクターから 3 スタッド以内は除く）に 1.2 秒続けて捉えたら選ぶ（`Config.luau` の Minimap 節の ChumokuNearAngle・ChumokuNearMin・ChumokuNearDelay。#119 の PM判断 2026-10-20 18:29 の仮の値）。守備などの上忍のいない部隊は、そばなら今までどおり向きでは選ばない。詳細の文と、詳細を出す画面は変わらない |
| 兵力の表示（hud.md の `BattleStatus.Heiryoku`・`BattleStatus.HeiryokuNone`） | `19b5547` から、ソロ（1人で出撃した戦い）でソロの初回死亡敗北が効いている出撃では出さず、同じ場所に `BattleStatus.SoloShibo` を出す。効くかは出撃したときの人数と、`Config.luau` の Stage 節の SoloShiboHaiboku（今は true）と窓口の `SetSoloShibo` で決める（#109 の PM判断 2026-10-20 の仮採用）。2人以上で出撃したパーティーは今までどおり |
| 兵力が尽きた（result.md の `Result.Reason.HeiryokuZero`） | `19b5547` から、ソロの初回死亡敗北が効いている出撃では兵力が無いので出ない。戦闘中に倒れたら、その場で `Result.Reason.SoloShibo` の負けになる。倒れた知らせより先に勝ちの判定が動いても、倒れた体があれば負けを先にする |
| 再出撃の保護の表示（hud.md の `Hud.Hogo.*`） | `19b5547` から、ソロの初回死亡敗北が効いている出撃では、戦闘中に再出撃しないので出ない |
| 進軍と待機の2行目（hud.md の `Minimap.Shosai.Jotai.Shingun`・`Minimap.Shosai.Jotai.ShingunTo`・`Minimap.Shosai.Jotai.Taiki`） | `dd6b51b`（#102）から、サーバーが部隊の待つか動く理由（Riyu）と判断が目指す拠点（Mokuhyo）を書くので、`5172960` の詳細では、理由のある進軍と待機を `Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.TaikiRiyu` で出す。`Minimap.Shosai.Jotai.Shingun`・`Minimap.Shosai.Jotai.ShingunTo` は目的地の差し替え（Sashikae）と理由の無い進軍だけに、`Minimap.Shosai.Jotai.Taiki` は理由の無い待機だけに出る。拠点の守備の部隊は、目的地が無ければ「待機（守備）」になる。迎え撃ち（`Minimap.Shosai.Jotai.Geigeki`）と交戦の順番待ち・潜伏中の待機は変わらない |
| 兵力の表示（hud.md の `BattleStatus.Heiryoku`・`BattleStatus.HeiryokuNone`） | `08d6b03`（#182 #119）から、軍団の帳簿が有効な戦闘（伊賀1・軍団の帳簿（試作））では出さず、同じ中央の列の3段目に `BattleStatus.Saishutsugeki`・`BattleStatus.SaishutsugekiNone` を出す（総兵力と取り違えさせないため）。帳簿の無い戦いは今までどおり |
| 士気のゲージの名前（hud.md の `BattleStatus.Shiki.*`） | `08d6b03` から、帳簿の戦いでは出さず、両脇の細いゲージに `BattleStatus.ShikiShort`（士気）を出す。帳簿の無い戦いでも、左右の両方が入らない狭い画面では `BattleStatus.ShikiMid.*`、さらに `BattleStatus.ShikiShort` に替わる |
| 倒れたら敗北（hud.md の `BattleStatus.SoloShibo`） | `08d6b03` から、帳簿の戦いでは3段目の中央に、帳簿の無い戦いでは2段目の中央に出す（文は同じ） |
| 交戦の3行目（hud.md の `Minimap.Shosai.Heisu.Kosen`） | `5e0f6d3`（#119 #182）から、帳簿の戦いでは相手の兵数（「  敵兵 {aiteHeisu}」）を省き、`Minimap.Shosai.Heisu.KosenYobi` を出す。進軍と待機の3行目（`Minimap.Shosai.Heisu.Plain`）と部隊を失った上忍の3行目（`Minimap.Shosai.Heisu.ButaiNashi`）も、帳簿の戦いでは予備兵を添えた形（`Minimap.Shosai.Heisu.PlainYobi`・`Minimap.Shosai.Heisu.ButaiNashiYobi`）になる |
| 苦戦と交戦終了の札（hud.md の `Minimap.Shosai.Fuda.Kusen`・`Minimap.Shosai.Fuda.Owari`） | `5e0f6d3` から、帳簿の戦いでは軍団の状態の札（`Minimap.Shosai.Fuda.Gundan.*`）と同じ欄を使う。苦戦と交戦終了があればそちらを先に出す。部隊を失った上忍の詳細の1行目にも、軍団の状態の札を出す（前は札を出さなかった） |
| 試験の首領と上忍1〜3の名前と頭文字、ハヤテの名前、伊賀第1ステージの仮版の拠点の名前（names.md） | `761741f`（#181）から、伊賀1・軍団の帳簿（試作）にも、伊賀第1ステージの仮版と同じ役で出る |
| 総兵力・兵力差・再出撃の残り回数と倒れたら敗北（hud.md の `BattleStatus.Sa`・`BattleStatus.Saishutsugeki`・`BattleStatus.SaishutsugekiNone`・`BattleStatus.SoloShibo`） | `7bbfe62`（#182）から、帳簿の戦いでは2段目の中央に再出撃の残り回数かソロの文（16px）、3段目の中央に兵力差（14px）を出す（前は2段目が兵力差、3段目が再出撃の残り回数かソロの文）。入らない画面では兵力差の段から省き、2段も入らなければ残り時間と中央の文だけを1段に並べる。窓口の `SetSoheiryoku` の試験値は帳簿の値と別の Attribute に書き、帳簿を使うステージでは書かず、出撃とロビーへの帰還で消える。文は変わらない |
| 見ている味方部隊の詳細の札と2行目（hud.md の `Minimap.Shosai.Fuda.Gundan.*`・`Minimap.Shosai.Jotai.*`） | `57a983f`（#119 #181）から、帳簿の戦いでは、上忍の率いない部隊（上忍の撃破の後に残った部隊・伏兵部隊）に上忍の状態の札（再起待ち・退場）だけを出し、帰還・再編中などの札を出さない。上忍と上忍が率いる部隊の2行目は、再編中と再編中断のとき、進軍や待機の文でなく軍団の実際の状態の文（`57a983f` で足した行）を出す |
| 見ている味方部隊の詳細の札と2行目（hud.md の `Minimap.Shosai.Fuda.Gundan.*`・`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`・`Minimap.Shosai.Jotai.ChudanTo`・`Minimap.Shosai.Jotai.ChudanMachi`） | `43d9dfb`（#181 #119 #102）から、帳簿の戦いでは、別々のサービスが書く Attribute の届く順が前後して食い違う間は、軍団の状態を札にも2行目にも出さない（兵数の行の予備兵は残す）。食い違うとみなすのは、部隊と上忍のつながり（部隊の Jonin と上忍の体力）と軍団が率いる部隊（`GundanButai`）が違うとき、上忍が率いる部隊の理由が軍団の状態と合わないとき（再編中なのに理由が再編でないなど）、部隊を失った上忍の側と軍団の側が違うとき。再編を終えた直後や部隊を失った直後に、古い状態の札「再編中」や「再編中（{saki}）」を出さない。判断の停止中（窓口の `SetHoshinAI false`）は、再編中断の部隊も2行目を軍団の状態の文でなく進軍か「待機（停止中）」で書く（札は再編中断のまま。前は「{中断の理由}・選び直し中」など） |
| 待機の2行目（hud.md の `Minimap.Shosai.Jotai.TaikiRiyu`） | `43d9dfb` から、目的地の差し替えを外して次の方針の判断を待つ部隊（帳簿の戦いで再編を終えた・再編中断の先で健在に戻った・率いる上忍が倒れた部隊と、窓口の `OverrideMokutekichi <部隊 ID> off` で外した部隊）は、止まっていれば「待機（選び直し中）」を出す（動いていれば進軍の文のまま）。前は、外した差し替えの理由が次の判断まで残った（帳簿の戦いでは「待機（再編中）」など）。判断を止めていれば、外した部隊をその場で止めて「待機（停止中）」を出す |
| 見ている味方部隊の詳細の1行目（hud.md の `Minimap.Shosai.ButaiName.*` と、names.md の上忍の名前） | `35e5a2b`（#119 #182）から、PC でも頭に「◆ 」を付ける（前はタッチの配置だけで、PC は見出しの行の頭に付けていた）。PC の詳細は 200×92px から 200×76px になり、詳細を置けない PC の窓の高さの境は、どの幅でも 16 ピクセル下がった（秘計を持ち込んでいれば幅 694 ピクセル以上の窓で 552 から 536、持ち込んでいなければ幅 1074 ピクセル以上の窓で 484 から 468 で、`b0367d1` の前と同じ。`2dcbce7` と `b566d68` の `TouchLayout.pcButaiShosaiOf` を、幅 400〜2000 ピクセルで1ピクセルごとに Lune で比べた） |
| 見ている味方部隊の詳細の2行目（hud.md の `Minimap.Shosai.Jotai.TaikiRiyu`・`Minimap.Shosai.Jotai.Taiki`・`Minimap.Shosai.Taiki.*`） | `35e5a2b` から、拠点の守備の部隊が担当の拠点を守っているだけなら2行目を出さず、名前・兵数・士気の3行（200×60px）にする（前は「待機（守備）」）。ほかの拠点を守るときは `Minimap.Shosai.Jotai.ShubiAt` を出す。交戦の順番待ち・潜伏中・停止中・選び直し中は語だけを出し、「待機（{riyu}）」は戦力不足・帰り道なし・行き先が危険だけに出す。部隊を失った上忍の理由の無い待機は「待機」だけを出す |
| 軍団の状態の札（hud.md の `Minimap.Shosai.Fuda.Gundan.Saihen`・`Minimap.Shosai.Fuda.Gundan.Bobi`・`Minimap.Shosai.Fuda.Gundan.SaihenChudan`） | `35e5a2b`（#119 #182 #181）から、帳簿の戦いで2行目がもう同じ状態を書き出しているとき（「再編中（{saki}）」「再編 → {saki}」「防備（{ikisaki}）」と、中断の理由が分からない「再編中断 → {saki}」など）は出さない。交戦中などで2行目が別のことを書いていれば、今までどおり出す。帰還・帰還不能・再起待ち・退場の札は変わらない |
| 拠点の名前（names.md の `Kyoten.*.Name`） | `35e5a2b` から、PC のミニマップの詳細の見出しの所在には入らなくなり（所在の文を消した）、詳細の2行目の守る拠点（hud.md の `Minimap.Shosai.Jotai.ShubiAt`）に入る |
| 秘計の地点の名札の説明（hud.md の `Label.Rakuseki.Detail`・`Label.Daikakei.Detail`） | `6c866dd`（#180 #182）から、今その秘計を使える地点（持ち込んでまだ使っておらず、地点が秘計の対象になる距離（`Config.luau` の Hikei 節の TargetRange）の内にある）だけに出す。前は、持ち込んでまだ使っていなければ遠くても、距離の内なら持ち込んでいなくても出した。説明を出さない名札は、1行目の役割だけの1行（128×26px）にする。名札を選ぶ順・3件の上限・拠点の名札と固定札の文は変わらない |
| 戦況（hud.md の `BattleStatus.*`） | `2a0f0a5`（#182 #109）から、帳簿の戦いも2段に組む（3段目の兵力差を外した）。ソロの初回死亡敗北が効いている出撃では、2段目の中央に何も出さない（前は倒れたら敗北）。2人以上の出撃の中央の文は、帳簿の戦いでは「再出撃 残り {N}」（16px）、帳簿の無い戦いでは「兵力 {N}」（18px から 16px）。総兵力の数は 26px から 28px、残り時間は 28px から 24px、帳簿の戦いの「士気」は 12px から 14px になった。中央の列は残り時間と2段目の中央の文の広いほうで決め（CENTER_MIN は 136px から 96px）、名前の札と士気が中央へ寄る。入らない画面では、上下の余白と段の間から詰める。文は変わらない |
| 左下の見出し・保護の表示・操作の案内・撃破の表示の見出し（hud.md の `Hud.HealthLabel`・`Hud.OugiLabel`・`Hud.Hogo.*`・`Input.Hint.*`・`Input.Label.*`・`Hud.Gekihasu`） | `b566d68`（#182 #178）から、左下の見出しは 14px の金属の色の太字で 28px の欄（前は 18px の白い太字で 40px）、保護の表示の文の欄は 268px（前は 276px）、操作の案内は 12px の金属の色の太字（前は 14px の白い太字）、PC の「撃破」と数の間は 8px（前は 6px）になった。文は変わらない |
| 見ている味方部隊の詳細（hud.md の `Minimap.Shosai.*` と、names.md の上忍の名前） | `0051735`（#119 #182）から、枠の内側の左右の余白が 6px から 8px になり、1行の欄は約188px から約184px に、札を出す間の部隊名の欄は約120px から約116px に狭まった（上下の余白と、枠の大きさ 200×76px・200×60px は変わらない）。2〜4行目は一段弱い金属の色の字になり、待機の文の灰色をやめた（色を変えるのは交戦の2行目の黄色と、上忍の体力の低下の赤だけ）。文は変わらない |
| 操作の案内の項目とボタン表記（hud.md の `Input.Hint.*`・`Input.Label.Attack.Keyboard`・`Input.Label.ChargeKogeki.Keyboard`・`Input.Label.Hikei.Keyboard`・`Input.Label.Hikei.Gamepad`） | `d3c1410`（#182 #178）から、戦闘中もいつもは出さない。出撃の開始と、入力の種類が変わって表記が替わったとき（その出撃でまだ出していない表記だけ）に 8 秒出し、0.5 秒で薄くして消す（`Config.luau` の SosaAnnai 節。PM判断 2026-10-21 09:50 の仮の値）。消えている間は「操作」の札（`Hud.SosaFuda`）を押すか、H・十字キー下で出し直し、出している間に押すと消す。タッチの配置では前と同じく出さない。ジャンプを外したので、Studio で測った行の幅は、キーボードの表記で 478px から 397px に、ゲームパッドの表記で 328px から 273px になった（#182 の Studio の確認）。秘計の枚のボタン表記（`Input.Label.Hikei1.Gamepad` など）と、出撃前の画面の操作の案内は変わらない |
| タッチの秘計のボタンの名前と使用済み（hikei-tokugi.md の `Hikei.*.Name` と hud.md の `TouchControls.HikeiUsed`） | `624e5ac`（#182 #178）から、ボタンの内側の左右の余白が 6px から 8px になり、名前と「使用済み」の欄は 128px から 124px に狭まった（ボタンの大きさ 140×96px と文字の大きさは変わらない）。名前に暗い縁取りを付け、使用済みは名前を斜めに切る線でも示す。ボタンの地と縁は HUD の共通の意匠にした。文は変わらない。`57790bb`（#182）で「使用済み」を消し、名前の下に「済」の札（`Hud.HikeiSumi`）を出す |
| 見ている味方部隊の詳細の札と2行目（hud.md の `Minimap.Shosai.Fuda.Gundan.SaihenChudan`・`Minimap.Shosai.Jotai.ChudanMachi`・`Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.TaikiRiyu` と、`Minimap.Shosai.Idou.Saisetsuzoku`・`Minimap.Shosai.Idou.Kikan`・`Minimap.Shosai.Taiki.Senryoku`） | `c4b7f1f`（#181 #102）から、帳簿の戦いで窓口の `SetSeiatsuSaisetsuzoku on` を入れている間（比べる設定。既定は切で、テストプレイを止めれば消える）は、相手の制圧で向かえる再編先を失った再編中断の部隊が、率いる兵が残っていれば、つなぎ直す相手の通常拠点を取り返しに向かうか、自分の軍の拠点へ下がって待つ。その間の2行目は「再接続 → {拠点}」「帰還 → {拠点}」「待機（戦力不足）」で、札の再編中断と、2行目の「{中断の理由}・{待つ理由}」は出さない（部隊の理由が軍団の状態と合わないときの `43d9dfb` の決まり）。3行目の予備兵は残す。既定（切）では今までどおり |
| 拠点と秘計の地点の名札と、中にいる拠点の固定札（hud.md の `Label.*` と、names.md の `Kyoten.*.Name`） | `dec3c0e`（#182 #180）から、名札と固定札（通常の形と省スペース版）の枠を HUD の共通の意匠にし、軍の色を縁から左端の帯（`Stripe`。名札は幅 3、固定札は幅 4）に移した。文と欄の幅（名札の行の 154px・122px、固定札の 184px、省スペース版の 124px）は変わらない |
| 士気のゲージの名前（hud.md の `BattleStatus.Shiki.*`・`BattleStatus.ShikiMid.*`・`BattleStatus.ShikiShort`） | `13abb33`（#182）から、窓口の `SetJokyoIchidan on` を入れている間（比べる設定の1段案。既定は `Config.luau` の BattleStatus 節の Ichidan で切、テストプレイを止めれば消える）は、帳簿の無い戦いのソロ（総兵力も2段目の中央の文も無い出撃）だけ、士気の名前を1段目の外側の端に、太いゲージと残り時間と1段に並べて出す。帯は PC で 68 から 42 まで低くなるが、枠の大きさと置き場所は変わらない。名前の欄は選んだ書き方の長いほうの名前の幅ちょうど（`BattleStatus.textWidth` の見積もり）で、2段目の欄（PC で 204px）より狭い。書き方は「味方軍の士気」→「味方の士気」→「士気」のうちゲージと並べて入る一番長いもので、倍率 0.43 以上は1つ目、0.38〜0.42 は2つ目、0.37 以下は「士気」になる（`13abb33` の `BattleStatus.haichiOf` を倍率 0.20〜1.00 で Lune で流した）。帳簿の有る戦い（試験値を含む）・2人以上の出撃・既定（切）では今までどおり |
| リザルトのボタン（result.md の `Result.Retry`・`Result.ReturnToLobby`） | `599dc17`（#127）から、敗北のリザルトでは「もう一度挑む」を出さず、「ロビーへ戻る」だけを帯の中央に出す（勝利は今までどおり2つ）。ゲームパッドで画面を開いたときに選ぶボタンも、敗北では「ロビーへ戻る」 |
| 敵軍の拠点の名札と固定札の2行目（hud.md の `Label.Kyoten.Detail.Tekigun`） | `d05558b`（#134）から、伊賀1系の今の所属が敵軍の拠点の耐久の上限が通常拠点 80・本陣 120 になり、分母も今の所属の上限で書く（文は同じ。英語の見積もりを 120/120 で数え直した） |
| 上忍と首領の名前（names.md の `Character.Shiken*`・`Character.Hayate.Name`） | `54b5fc5`（#119）から、戦場の頭上の名札・ミニマップの詳細・交戦と迎え撃ちの相手・秘計の知らせの `{user}` には、表示名でなく戦場の名前（names.md の `Senjo.*`）を出す。試験の首領と上忍1〜5の表示名は、戦場の画面には出ない。`c5be953`（#119）から、戦闘中の台詞の話者も、話者が今の戦場の上忍か首領なら戦場の名前にする |
| 上忍の部隊名と交戦と迎え撃ちの相手（hud.md の `Minimap.Shosai.ButaiName.Jonin`・`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.Geigeki`） | `54b5fc5` から、上忍の部隊名を戦場の名前で「味方将3の部隊」「敵将1の部隊」と書く（英語の見積もりを Allied Jonin 3's Unit・Enemy Jonin 1's Unit で数え直した） |
| 頭上の名札の名前（names.md の `Senjo.*` と、プレイヤーの名前） | `c5be953` から、名前の文字が画面の上で重なるときだけ、各自の画面で名前を1段 24 ピクセルずつ2段まで上へずらし、収まらない名前は見ている対象と近い名前を残して文字を一時的に抑える（文と文字の大きさは変わらない） |
| 撤退の理由（hud.md の `Minimap.Shosai.Idou.Tettai`） | `5241b07`（#102）から、敵軍の攻略の部隊が通常拠点を攻める間に後方を失ったときにも使う（敵軍の部隊だけなので、今の味方部隊の詳細には出ない） |
| 帳簿の戦いの文（hud.md の `BattleStatus.Mei.*`・`BattleStatus.MeiShort.*`・`BattleStatus.ShikiShort`・`BattleStatus.Man`・`BattleStatus.Saishutsugeki*`、`Minimap.Shosai.Fuda.Gundan.*`・`Minimap.Shosai.Heisu.*Yobi*`・`Minimap.Shosai.Jotai.Saihen*`・`Minimap.Shosai.Jotai.Chudan*` など、`HikeiNotice.Failure.NoYobihei`） | `ed7399d`（#181 の PM判断 2026-10-21 20:14）から、軍団の帳簿を全ステージの共通の仕様にしたので、試験用ステージの伊賀1・軍団の帳簿（試作）だけでなく、伊賀第1ステージ・伊賀1・敗北確認・試験用ステージでも出る |
| 帳簿の無い戦いの文（hud.md の `BattleStatus.Shiki.*`・`BattleStatus.ShikiMid.*`・`BattleStatus.Heiryoku`・`BattleStatus.HeiryokuNone` と、1段案） | `ed7399d` から今のステージはどれも帳簿を使うので、今のステージでは出ない。帳簿を使わないステージの作りと、窓口の `SetJokyoIchidan` は残るので、行と印は残す |
| 上忍の撃破の後に残った部隊の詳細（hud.md の `Minimap.Shosai.Fuda.Gundan.Saikimachi` と2行目） | `ed7399d` から、上忍が再起を待つ間の2行目を再出撃待ち・再出撃不可（`Minimap.Shosai.Jotai.Saishutsugeki*`）で書き、その間は札の退避中を出さない。交戦・交戦の順番待ち・潜伏・停止中の間は、今までどおりその2行目と札の退避中を出す |
| 落石の期限切れの知らせ（hud.md の `HikeiNotice.Kigengire` の落石） | `887fc28`（#114）から、試合の終わりまで残す落石の岩は期限が無いので、その岩の期限切れの知らせは出ない。一本道と、同じ軍を塞いで残している岩と合わせて両端が切れる岩は、今までどおり `{seconds}` 秒で消えて知らせる |
| 連続撃破の札と節目の大見出し（hud.md の `Hud.Gekiha.*`） | `8386c6d`（#182）から、PC の連続撃破の札は撃破の直上にいつも空けた帯に、右端をそろえて縮めずに置く（前は撃破の左に、置けるときだけ縮めて置いた）。節目は、危機（自分の体力 30% 以下・残り時間の赤・味方軍の拠点の孤立・味方部隊の苦戦・味方の上忍の一時退避と再出撃不可と撤退の知らせの後）の間も、大見出しの代わりに連続撃破の札に出す |
| 見ている味方部隊の詳細（hud.md の `Minimap.Shosai.*`） | `8386c6d` で PC の右下の連続撃破の帯をいつも空けるようにしたので、PC で詳細を置けない窓が、秘計を持ち込んでいれば高さ 536 ピクセルより低い窓から 562 ピクセルより低い窓になった（`85242cb` で説明を直した） |
| 拠点の名前（names.md の `Kyoten.*.Name`。`dddeaa4` の前は、名前の無い試験用ステージの拠点は拠点 ID の識別子） | `557d1a9`（#182）から、味方軍が拠点を制圧したときに、拠点制圧の知らせの下の文（hud.md の `SeiatsuNotice.Detail*`）にも入る |
| 秘計の知らせと上忍の軍団の知らせ（hud.md の `HikeiNotice.*`・`GundanNotice.*`） | `557d1a9` から、同じ並びに拠点制圧の知らせも積む。並びは PC で4件、タッチの配置で1件（`Config.luau` の TouchControls 節の HikeiNoticeMax）までなので、制圧が続くと前の知らせが押し出されやすい（タッチの配置では、制圧の知らせが出ると前の知らせが消える）。知らせを出している間の次の制圧は、新しい知らせを積まずに同じ知らせにまとめる |
| 連続撃破の札と節目の大見出し（hud.md の `Hud.Gekiha.*`） | `557d1a9` から、大演出の順番に拠点の制圧が入った（自分の秘計・拠点の制圧・節目の順）。制圧の払いの間の節目は、大見出しの代わりに連続撃破の札に出し、出している節目の大見出しは制圧の払いが始まると打ち切る（文は変わらない） |
| 中にいる拠点の固定札（hud.md の `Label.Kyoten.Detail.*` と、names.md の `Kyoten.*.Name` の1行目） | `593a441`（#182）から、通常の固定札の2行の下に耐久のゲージを出し、1行目の欄の高さを 22px から 20px、上の余白を 5px から 4px に詰めた。札の大きさ・内側の幅・文と文字の大きさは変わらないので、見積もりは変わらない。省スペース版は変わらない |
| 連続撃破の札と節目の文（hud.md の `Hud.Gekiha.*`） | `1fc2032`（#182 の PM判断 2026-10-22 09:45）から、連続撃破の札を置けないタッチの画面（タッチの配置のほとんどの画面）では、連続撃破と端に縮めた節目の文を、秘計の知らせの並びの先頭の枠に一時に出す（前は出なかった）。危機の知らせが出ている間と、ほかの知らせで並びが埋まっている間は出さない。PC は今までどおり撃破の表示の札 |
| 秘計の知らせ・上忍の軍団の知らせ・拠点制圧の知らせ（hud.md の `HikeiNotice.*`・`GundanNotice.*`・`SeiatsuNotice.*`） | `1fc2032` から、同じ並びの一番上に撃破の札の枠を出すことがある。枠はほかの知らせが出ている間（タッチの配置は1件で埋まる）と危機の知らせの間は隠すので、知らせを押し出さず、知らせの文と出る数は変わらない |
| 連続撃破の札（hud.md の `Hud.Gekiha.Renzoku`） | `ecabfe5` から、札の一番小さい文字が見出しの 14px になって札を縮められる下限が上がり、タッチの配置で札を置ける画面が減った（Lune の計算で 2092 通りのうち 132 から 117 通り）。減った画面は並びの先頭の枠に出す |
| 端に縮めた節目の文（hud.md の `Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`） | `ecabfe5` から、札と並びの枠で見出しを付けずに 20px（前は 18px）の金で出す（見積もりを 20px で数え直した） |
| 中にいる拠点の固定札の2行目（hud.md の `Label.Kyoten.Detail.*`） | `76ef647`（#182）から、部分ごとに色を変える RichText で出す（文と文字の大きさは同じ。ワールドの名札は1つの色のまま） |
| 秘計の枚の「済」（hud.md の `Hud.HikeiSumi`） | `ecabfe5` から、PC で自分の秘計を使った瞬間に「済」の札を 1.6 倍から 0.15 秒で戻す（枚からはみ出さない倍率まで下げる。タッチの秘計のボタンは広げない） |
| 連続撃破と節目の文の並びの枠（hud.md の `Hud.Gekiha.*`） | `3917eff`（#182 の PM判断 2026-10-22 09:45）から、札を置けないタッチの画面の秘計の知らせの並びの枠でも、見出しと数を別の部品にし、段階が上がったら数だけを 1.5 倍から 0.25 秒で戻し、払い・朱の斬線・金の飛沫を枠の中に出す（前は見出しと数の RichText の文全体を 1.18 倍にした）。文と文字の大きさは同じで、英語の KO Streak でも一番狭い枠で 1.5 倍のまま広げられる見込み |
| 秘計の枚の「済」（hud.md の `Hud.HikeiSumi`） | `3917eff` から、タッチの秘計のボタンでも、自分の秘計を使った瞬間に金に光らせ、「済」の札を 1.6 倍から 0.15 秒で戻す（ボタンからはみ出さない倍率まで下げる。560×240 で約1.33倍）。文・文字の大きさ・札の幅は同じ |
| 拠点の名札の2行目（hud.md の `Label.Kyoten.Detail.*`） | `ead10a9`（#182）から、中にいる拠点の固定札には出さない（固定札は `KoteiFuda.*`）。ワールドの名札は今までどおりで、孤立したら「 孤立」を足す |
| 拠点の名前（names.md の `Kyoten.*.Name`）の固定札の1行目 | `ead10a9` から、名前を左にそろえ、右端の状態の札の左の欄に入る一番大きい文字（通常の形は 18〜14px、省スペース版は 16〜14px）で出し、14px でも入らなければ末尾を切る（前は真ん中にそろえて 12px まで縮めた）。英語の札を出すと、長い名前の末尾が切れる見込み（`KoteiFuda.Jotai.*` の推定超過） |
| 兵糧庫の名前（hikei-tokugi.md の `Hikei.Hyoroko.Name`） | `ead10a9` から、同じ文を兵糧庫にした拠点の固定札の状態の札にも出す（Key は `KoteiFuda.Jotai.Hyoroko` に分けた） |
| 守備の部隊名・部隊の詳細の行き先と再編先・上忍の再出撃の知らせ・拠点制圧の知らせ（hud.md の `Minimap.Shosai.ButaiName.Shubi`・`Minimap.Shosai.Jotai.*`・`GundanNotice.Saishutsugeki.Detail`・`SeiatsuNotice.Detail*`） | `dddeaa4`（#181 #180）から、試験用ステージでも `{kyoten}`・`{ikisaki}`・`{saki}` に拠点 ID（`MikataHonjin` など）でなく拠点の名前（names.md の `Kyoten.Test.*.Name`）を出す（味方本陣の守備、味方本陣から ・ 予備兵 50、中央・東を制圧した など）。拠点の名札と固定札の1行目も同じ |
| 体力と奥義の見出し（hud.md の `Hud.HealthLabel`・`Hud.OugiLabel`） | `0a35a4a`（#182）から、左下の枠に操作キャラクターの顔の丸い絵を出す画面では、見出しを丸の右（枠の左から 96px）に置き、ゲージを短くする（284px から 204px）。見出しの欄（2字分の 28px）と文字の大きさは同じで、見積もりは変わらない。丸を出さない画面（タッチの配置の高さ約300より低い画面など）は前の並び |

## 追従の決まり

元の文言を変える commit で、この表の行も直す。
直すのは日本語・出典・状態の列で、英訳案が合わなくなったら状態を未翻訳に戻す。
文言を足したら、同じ形の ID（仮）で行を足す。
足した行の出典はその commit の時点の行にし、差分の追跡に commit と行を書く。
文言が画面に出なくなったら（コードから消えたか、窓口の返す文やログにだけ残るとき）、行を消し、差分の追跡の「消した文言」に ID と理由を書く。
用語の訳を見直したら、glossary.md の訳と状態を直し、備考に「用語 …」とある行の英訳案を直す。
出典の行は `210076b` の時点のもので、ずれたら文言で探し直す。
差分を照らしたら、差分の追跡の最後に照らした SHA を進める。
日本語を含む文字列は、次のコマンドで一覧にできる。

```sh
rg -n '["`][^"`]*[\p{Han}\p{Hiragana}\p{Katakana}]' src --glob '!*.spec.luau'
```

台詞は #14 で確定してから、別の表に起こす。
LocalizationTable と表示の切り替えは、この下書きとは別の作業にする。

## 決めること

| 決めること | 中身 |
|---|---|
| 仮採用の用語の見直し | 実画面で分かりにくい用語があれば、glossary.md の見直すときの候補から選び直す |
| クランの英名 | Iga・Koga・Fuma・Saika は本作の暫定表示で、公式の英名と照合していない。照合の方法と、マクロン（Kōga・Fūma）を付けるか |
| タイトル | #148 で決める英語の題。今の Crypto Ninja Battle Royale は綴りと意味で誤解のおそれがある（title-lobby.md の「題の英語（#148）」） |
| はみ出しの対処 | 上の対処案のどれを採るか。秘計の名前の短い訳を採るか。ミニマップの札2つ・伊賀1・敗北確認の名前・名札の2行目は、PM判断（2026-10-19 09:45）で短い案を仮採用した（上の「PM判断（2026-10-19 09:45）の仮採用」）。孤立したときの拠点の名札の2行目は、PM判断（2026-10-19 10時）で折り返しを仮採用した（上の「PM判断（2026-10-19 10時）の仮採用」）。PM判断（2026-10-21 11:50）で、Guarding・Ambushers・予備兵の区切りの「, 」は採らず、英語の操作の案内は操作の単位で2行に折り返す仮の方針にした（上の「対処案」）。PM判断（2026-10-22 13:45）で、狭まる幅の知らせは短い訳と最大2行を先に比べ、固定札は長い見出しを先に短くする順にした（下の2つの行） |
| 名札の孤立の直し方 | PM判断（2026-10-19 09:45）で、名札の2行目も印に数え、軍の Forces を省き、孤立は色だけにせず文で残すことにした。孤立したときの拠点の2行目は、短い案でも 12px で約192〜196px で収まらない見込みなので、PM判断（2026-10-19 10時）で、孤立したときだけ Isolated を別の行へ折り返す案を仮採用した（通常時は2行のまま）。名札の高さ（約50px は試す目安）と余白は、英語を出す段階で実画面で測って決める（12px 未満への縮小と、全部の名札を一律に広げることは先にしない）。`ead10a9`（#182）から固定札の孤立は1行目の右端の札（hud.md の `KoteiFuda.Jotai.Koritsu`）になり、固定札の2行目には Isolated を書かないので、この直しは名札だけに当てる（固定札の英語は下の「固定札の英語の1行目と2行目」）。名札の2行目の Key は今のまま（孤立したら「 孤立」を足す形）で、固定札と同じく孤立なしと孤立ありの状態のテンプレートに分けるかは、英語の表示を入れるときに決める |
| 2行の操作の案内の重なり | PM判断（2026-10-21 11:50）で、英語の操作の案内は実描画で左下の枠（460px）に収まらなければ操作の単位で2行に折り返す仮の方針にした。2行のときに保護の表示（`Hud.Hogo.*`）・台詞・中にいる拠点の固定札と重ならないかは、英語の表示の仕組みが入った後に測る。2行で戦場や操作を覆うなら、配置を比べ直してから短い語を決める（見直しの条件） |
| 推定超過の確かめ | 推定超過の印（英語 74、日本語 13）は、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない。英語は表示の仕組みが入った後に測り、日本語の `Minimap.Shosai.Shiki.Jonin` などは今の画面で測れる。測った値は「見積もり」の表の実測の幅の列に書き、印を見直す |
| 戦場の名前の英語 | `54b5fc5`（#119）の戦場の上忍と首領の名前の表記（Allied Jonin・Enemy Jonin・Allied Commander・Enemy Commander）は開発の訳案である。頭上の名札（160px・18px）に、敵首領の Enemy Commander（約166px）と味方首領 ハヤテの Allied Commander Hayate（約232px）が入らない見込みで、名札を中身の幅にするか、2行にして表記と正式な名前を分けるかを決める（首領の見直すときの候補の Warlord なら Enemy Warlord は約132px で収まるが、首領の訳を全部替えることになる） |
| 縦書きの撃破の英語 | `8386c6d`（#182）の PC の縦書きの「撃\n破」は、英語の KOs を縦に積めない。英語では横書きにして数字の右か下に置くか、文字を90度回して縦の箱に入れるかを決める |
| 上忍の再起の画面の英語 | `ed7399d`（#181）から画面では再起を「再出撃」と書くので、英訳案をプレイヤーの再出撃と同じ Respawn 系（{name} respawned・Awaiting respawn・Can't respawn）にした（開発の訳案）。プレイヤーの再出撃と同じ語でよいか、再起の Rally（{name} rallied など）に分けるか。札の退避中の Withdrawn は札の 64px を超える見込みで、短い案は Away |
| 拠点制圧の知らせの英語 | `557d1a9`（#182）の拠点制圧の知らせは、英語で名前を2つ並べると、どの幅でも知らせの1行を超える見込みである（Captured Foot of the Pass and Fuma Main Camp で約319px）。英語では並べる名前を1か所にして残りを数で書く（Captured Foot of the Pass and 1 more で約252px。約294px と 667×375 の約263px には収まるが、560×320 の約210px は超える。`DaiEnshutsu.luau` の SEIATSU_NAMES を言語で替える）か、名前だけを末尾で切るかを決める。見出しを Base Captured ×{count} と数で形を変えない形にしたのは開発の訳案で、この見出しは約210px を超える見込み（短い案は Captured ×{count}） |
| タッチの「済」の札の英語 | `57790bb`（#182）のタッチの秘計のボタンの「済」の札は、「済」1字に合わせた幅（文字の大きさ＋12px）で、英語の Used が入らない見込みである。PC のキーの札と同じく文の幅で札の幅を決めるか、英語では別の印にするかを決める |
| 狭まる画面の知らせの英語 | PM判断（2026-10-22 11:45）で、タッチの配置で狭まる秘計の知らせの並び（667×375 の約263px、560×320 の約210px）でも数え直し、約210px だけを超える見込みが英語で7か所と日本語で3か所、約263px から超える見込みが英語で1か所（`HikeiNotice.Kigengire`）と日本語で2か所になった（推定。上の「秘計の知らせの並びの幅」）。PM判断（2026-10-22 13:45）で、短い訳と、意味を落とさない最大2行の案を先に比べ、操作やほかの通知に被るときだけ配置を見直す順にした。上の「狭まる幅の短い訳と2行の案」の仮案（短い訳 5行、短い訳と2行 2行、2行 5行）を採るか、2行の分かれ目を訳文に書くか自動の折り返しに任せるかを、英語を出す段階で決める。2行の知らせは約8px 高くなり、タッチの配置の多くの画面で部隊の詳細との間が Gap より約2px 狭まるが、重ならない見込みである（推定）。英語を出すときに2行の知らせの高さと下の部品との間を測り、接するか、操作やほかの通知に被るなら配置を見直す |
| 固定札の英語の1行目と2行目 | `ead10a9`（#182）の固定札は、英語の状態の札（Isolated 約61px・Granary 約58px）で1行目の名前の欄が狭まり、通常の形では Foot of the Pass・Fuma Main Camp、省スペース版では Upriver のほかの名前の末尾が切れる見込みである。2行目は Allied/Enemy Durability（約118〜122px）が長く、通常の形では耐久のゲージを置く間（40px）が残らず、英語ではゲージが出ない見込みで、伊賀1系の敵軍の 120/120 は 13px に縮める。省スペース版の2行目は 12px でも入らない。PM判断（2026-10-22 13:45）で、拠点の名前・軍・状態の札・耐久の数とゲージを優先し、長い見出しを先に短くする順にした（名前の末尾の省略は許し、札と耐久の数は消さない）。仮案は英語の見出しを `{gun}` だけにする形（上の「固定札の英語の優先順」）で、採るかと、見出しを省いた形で数とゲージを耐久と読めるかと、末尾を切った省スペース版の名前で拠点を見分けられるかは、英語を出す段階で実画面を見て決める。英語でゲージが消える見込みは未解決である（仮案で出るのは推定だけ） |

## 判断の記録

「決めること」から外した項目と、PM判断の日付と結論である。
前の PM判断（2026-10-18 の用語の仮採用と、2026-10-19 09:45・10時のはみ出しの仮採用）は、glossary.md と上の「はみ出しの推定と対処案」にある。

| 決めたこと | PM判断 | 結論 | 直した先 |
|---|---|---|---|
| 兵力差の日本語 | 2026-10-21 | 画面上部の「兵力差 +N」（hud.md の `BattleStatus.Sa`。`08d6b03`）の「兵力差」を採る。`CONTEXT.md` の総兵力の _Avoid_ にあった一律の禁止をやめ、兵力差を、総兵力の差（味方軍の総兵力 − 敵軍の総兵力）を画面で短く書く語として定義した。再出撃の残り回数（兵力）の差には使わない。古い再出撃の回数との取り違えは、語を禁じる代わりに、総兵力と「再出撃 残り」を書き分けて防ぐ。日本語の画面の文はこの整理では変えない | `CONTEXT.md` の総兵力と兵力差、glossary.md の兵力差、hud.md の `BattleStatus.Sa`（`2a0f0a5` で画面に出なくなり、hud.md から消した） |
| 万の丸めの英語 | 2026-10-21 | 英語の大きい数は、万でなく k で書く下書きを採る。10万（ManMin）以上を千の位で切り捨てて「~{N}k」（~120k）と、近い数と分かる形で書く。丸めは表示だけで、兵力差は丸める前の整数から求め、小さい差と符号は丸めない。10万より小さい数（今の数百〜数千）は整数のまま | hud.md の `BattleStatus.Man`・`BattleStatus.Sa`（`2a0f0a5` で消した）と「総兵力と兵力差の数の書き方」 |
| 兵力差・再出撃の残り・予備兵の英語 | 2026-10-21 | 兵力差は Troop Gap、再出撃の残りは Respawns Left、予備兵は Reserve Troops（短い欄では Reserves）を比べる起点にする。PM判断（2026-10-18）で兵力（再出撃の残り回数）に仮採用した Reserves は、Respawns に直して用途を分ける（再出撃は Respawns 系、予備兵は Reserves 系）。Standby・Spare は会計の語として増やさない | glossary.md の兵力・予備兵・兵力差と「兵の数と再出撃の数の読み分け」、hud.md の `BattleStatus.Heiryoku`・`BattleStatus.HeiryokuNone`・`Minimap.Shosai.Heisu.*Yobi`・`HikeiNotice.Failure.NoYobihei`、result.md の `Result.Reason.HeiryokuZero` |
| 「操作」の札とゲームパッドの表記の英語 | 2026-10-21 11:50 | 「{key} 操作」を {key} Controls、「十字キー下」を D-Pad Down にする開発の訳案を、仮訳として採る。英語の表示の仕組みを先に入れる指示ではなく、下書きの中の扱いを決めるもの | hud.md の `Hud.SosaFuda`・`Input.Label.Sosa.Gamepad` |
| 英語の操作の案内の幅 | 2026-10-21 11:50 | 左下の枠（460px）を超えてよいとは扱わない。実描画で収まらなければ、操作の単位（「ボタン表記 操作の名前」の組）で2行に折り返すことを仮の方針にする。文字を縮めず、操作を消さない。英語の実画面の幅と、2行のときの保護の表示・台詞・固定札との重なりは、表示の仕組みが入った後に測る。2行で戦場や操作を覆うなら、配置を比べ直してから短い語を決める（見直しの条件） | hud.md の「操作の名前とボタン表記」、上の「はみ出しの推定と対処案」の `Input.Hint.*`（操作の案内の行） |
| 短い案の用語と区切り | 2026-10-21 11:50 | ガードの Guard と紛れる Guarding（`Minimap.Shosai.Jotai.BobiAt`）、伏兵部隊の用語を替える Ambushers（`Minimap.Shosai.ButaiName.Fukuhei`）、予備兵の区切りを替える「, 」（`Minimap.Shosai.Heisu.PlainYobi`）は今は採らず、Defending {ikisaki}・Ambush Unit・「/」のままにする。要るときは、行き先など変わる部分の折り返しを先に検討する | 上の「対処案」（3か所の見込みを折り返しなどに替えた）、glossary.md の伏兵部隊 |
| 推定の幅と実測の幅 | 2026-10-21 11:50 | 推定の幅と実測の幅を分けて扱う。推定だけで幅を超えるものは推定超過と書き、日本語の士気と上忍の体力の行（`Minimap.Shosai.Shiki.Jonin`）も、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない | 上の「はみ出しの推定と対処案」（はみ出し注意の印を推定超過に改め、「見積もり」の表を推定の幅と実測の幅の列に分けた）と、各ファイルの備考の印 |
| 秘計の知らせの並びの幅 | 2026-10-22 11:45 | 幅の数え直しを採る。今の配置の約263px（667×375）と一番狭い約210px（560×320）を分けた推定として文書だけを直し、古い約294px で収まる扱いを残さない。変わった通知欄と該当の Key だけを整理し、実測と推定を分けて書く。英語の表示の仕組みと LocalizationTable はまだ作らず、文書の直しは日本語の HUD とゲーム性の直しより後にする。今回の数え直しは、英語の実装と実機の確認の完了には数えない | 上の「秘計の知らせの並びの幅」「見積もり」「対処案」、hud.md の「秘計の知らせ」「上忍の一時退避と再出撃の知らせ」「拠点制圧の知らせ」「撃破の表示」 |
| 固定札の2行目の Key | 2026-10-22 11:45 | 意味を持つ一文か状態のテンプレートを Key にし、変わる値は名前付きの差込変数にし、色は表示側で付ける案を仮採用する。語順を日本語の断片の連結に固定しない。既存の語と安定した Key は、要る所のほかは変えない | hud.md の「中にいる拠点の固定札」の `KoteiFuda.*`（`ead10a9` の組み方に合わせて6行を足した。名札の `Label.Kyoten.Detail.*` の Key は変えていない）、上の「英訳案の書き方」 |
| 狭い英語の知らせと固定札の対処の順 | 2026-10-22 13:45 | 新しく増えた幅課題は、まず短い訳と折り返しの文書案で整理する。知らせは意味を落とさない最大2行の案を先に比べ、操作やほかの通知に被るときだけ配置を見直す。固定札は拠点の名前・軍・状態・耐久の数とゲージを優先し、長い見出しを先に短くする。名前の末尾の省略は許すが、孤立・兵糧庫や耐久の数を黙って消す案は採らない。英訳の長さに合わせて日本語の HUD を広げたり、全体を縮めたりしない（苦戦や拠点の状態を読めることを先にし、戦場の見やすさを損なわない）。固定札のゲージが消える見込みは未解決として残す。直すのは日本語の HUD とゲーム性の直しより後で、英語の表示の仕組みと LocalizationTable はまだ作らない | 上の「狭まる幅の短い訳と2行の案」「固定札の英語の優先順」「対処案」「まとめて効く直し」、hud.md の「秘計の知らせ」「上忍の一時退避と再出撃の知らせ」「拠点制圧の知らせ」「中にいる拠点の固定札」 |

どれも対訳の下書きの判断で、英語の表示を入れたことにも、実画面で確かめたことにもしない。
2026-10-21 11:50 の4つは文書の上の仮裁定で、本人の確認・英語の表示の実装の完了・実機の確認には数えない。
2026-10-22 11:45 の2つも文書の上の仮裁定（PM の判断で、本人の決定ではない）で、英語の表示の実装の完了・実機の確認には数えない。
2026-10-22 13:45 も文書の上の仮方針（PM の判断で、本人の決定ではない）で、実画面の合格の判定ではない。
見直しの条件は、英語を実際に描いて収まらないか意味が崩れるときに、操作や情報を消したり一律に縮めたりする前に、折り返しと配置を比べることである。
2026-10-22 13:45 の見直しの条件は、英語を入れたときに読める下限で収まらないか、状態を取り違えるか、操作や戦場を隠すときである。
「決めること」の拠点の名札の表示名（試験用ステージの拠点にも名前を持たせるか）は、#181 #180 の `dddeaa4` で試験用ステージの拠点に名前が付いたので外した（開発の直しで、PM判断の記録ではない）。
#182 の PM判断（2026-10-21 06:54）を入れた `2a0f0a5` から、兵力差は画面に出さない。
兵力差・万の丸め・予備兵の3つの判断は、総兵力の数・再出撃の残り・予備兵の訳と、兵力差をまた画面に出すときの決まりとして残す（兵力差の日本語は、窓口 `SetSoheiryoku` の返す文にも使う）。
桁の境目と正・負・同数の幅は推定で数えたが、英語の実際の幅の合格は、英語を実際に描いてから決める。
短い語が別の兵の数と読み違えられるか、近い数どうしの表示から差が読み取りにくければ、値を変えずに語と桁の書き方を見直す。

## 関連

| 関連 | 中身 |
|---|---|
| #162 | 英語対応 |
| #148 | タイトル |
| #117 | 伊賀第1ステージの配置（再出撃の保護の HUD の表示を `5277aa6` で足した） |
| #179 | 伊賀第1ステージの仮版（拠点の名前を `66675f3` で足した） |
| #134 | 伊賀第1ステージの通しプレイの検証（伊賀1・敗北確認のステージの名前と試験の上忍4・5を `14f76de` で足した。`bb67abf`・`ca8afa4`・`20e6788`・`ff7da0a`・`087062e`・`a43996d`・`ffc0171`・`7bf0b39`・`bab7f6b` は窓口と出力の文だけ。`d05558b` で伊賀1系の敵軍の拠点の耐久の上限を 80・120 にし、名札の2行目の見積もりを 120/120 で数え直した） |
| #127 | 敗北の後の導線（`599dc17` で、敗北のリザルトのボタンを「ロビーへ戻る」だけにした。文は同じ） |
| #114 | 落石（`15ec333` は窓口の文だけ。`887fc28` で岩を試合の終わりまで残す設定を既定の入にし、秘計の説明を直した）。`cc09ee9`・`315c3c3` は岩の形と、岩を置くときに体を岩の外へ移すことだけで、文は変えていない |
| #180 | 伊賀第1ステージの拠点と秘計の地点の名札（`2787d49` で拠点の板の文と仮の目印の文に替わり、`f666517` で置く順が変わり、`38641dd` で中にいる拠点の固定札にも、`e3c1abe` で省スペース版の固定札にも同じ文を出すようになり、`b0107c5` でタッチの配置の固定札の置き場所が変わり、`6c866dd` で秘計の地点の説明を今使える地点だけに出すようになった）。`dec3c0e` で名札と固定札の枠の意匠と軍の色の帯を替えた（文と欄の幅は同じ）。`dddeaa4`（#181 #180）で試験用ステージの拠点に名前が付き、名札と固定札に拠点 ID を出さなくなった |
| #119 | ミニマップの兵站線・支配エリア・部隊・上忍（見ている味方部隊の詳細を `3b1f015` で足し、部隊名を `87339fe` で直し、詳細を出す部隊の選び方を `a37c59c` で変え、`b0367d1` で見出し・所在・部隊を失った上忍の詳細・待機と移動の理由を足し、`67ba100` でそばの上忍を選べるようにし、`5172960` で理由の文を #102 の理由のコードに合わせた、`08d6b03`・`5e0f6d3` で帳簿の戦いの総兵力と予備兵と軍団の状態を足した。`35e5a2b` で見出しと所在を外し、守備の2行目を足して、待機の重なりと2行目と同じ状態の札を省いた。`0051735` で詳細の内側の左右の余白を広げ、2〜4行目の字の色を替えた。`54b5fc5` で上忍と首領の名前を軍と役目の表記つきの戦場の名前にし、`c5be953` で戦闘中の台詞の話者も戦場の名前にして、頭上の名札の重なりをほどいた） |
| #135 | 伊賀第1ステージの敵の秘計の持ち込み（`6cb9ed4` で伊賀1・敗北確認の敵軍だけに持ち込ませ、敵軍の秘計の知らせなどの出る場面が増え、`eda2f60` で試験用ステージの敵軍の持ち込みも同じ割り当てにした） |
| #102 | 上忍が部隊を率いて拠点を攻め守る AI（`dd6b51b` から、部隊と部隊を失った上忍の待つか動く理由をサーバーが書き、ミニマップの詳細の理由の文が出るようになった。#181 の `c4b7f1f` で、比べる設定の間は再編中断の部隊にも再接続の理由の文が出る。`5241b07` から、撤退の理由を敵軍の部隊が通常拠点を攻める間にも使う（`336d2ee` とともに、文は変えていない）） |
| #109 | 勝敗の判定（`19b5547` で、ソロの戦況の「倒れたら敗北」とリザルトの理由「力尽きた」を足した。`16b28ae` は窓口の文だけ。`2a0f0a5` で戦況の「倒れたら敗北」を外し、出撃前の画面の「1人の出撃は、倒れたら敗北」を足した） |
| #182 | 撃破の演出と戦闘の HUD の意匠（`07c4000` で連続撃破と節目の文を足し、`b58efe7` でそれを画面に出し、撃破の見出しを「撃破」に直した。`08d6b03` で戦況の帯と帳簿の戦いの総兵力・兵力差・再出撃の残り回数、`5e0f6d3` でミニマップの詳細の予備兵と軍団の状態の札を足し、`29050e3` で秘計の枚に使用済みの線の印を足した。PM判断 2026-10-21 06:54・06:57 を受けて、`2a0f0a5` で戦況から倒れたら敗北と兵力差を外して2段にし、`35e5a2b`・`6c866dd` で詳細と名札の説明的な注釈を省き、`b566d68` で左下・保護の表示・操作の案内・撃破の表示の余白と文字の強弱を直した。PM判断 2026-10-21 09:50 を受けて、`d3c1410` で操作の案内を出撃の開始と入力の種類の変化だけで出してジャンプを外し、「操作」の札を足した。`0051735`・`a0057e6`・`df93b01`・`624e5ac` はミニマップの詳細・一時の知らせ・奥義のストック・タッチのボタンの意匠と余白だけを変えた）。`e2692ce` は HUD の間隔の値だけをまとめ、`dec3c0e` で名札と固定札の枠を共通の意匠にして軍の色を左端の帯へ移し、`13abb33` で上部の戦況に比べる設定の1段案を足した（士気の名前の欄が狭まる）。PM判断 2026-10-21 20:52 を受けて、`8386c6d` で右下を秘計の枚・連続撃破の帯・撃破の合計の一群にし、PC の撃破を縦書きにして、秘計の枚の使用済みを「済」にした（秘計の名前は 18px に）。`85242cb` は説明の1行だけ。PM判断 2026-10-22 朝を受けて、`557d1a9` で拠点制圧の知らせを足し、`593a441` で固定札に耐久のゲージを足し（文は同じ）、`57790bb` でタッチの秘計のボタンの使用済みも「済」にした。PM判断 2026-10-22 09:45 を受けて、`76ef647` で体力の数と固定札の2行目に数の強弱を付け（文は同じで、2行目は部分に分けて組む）、`1fc2032` で札を置けないタッチの画面の連続撃破と節目の文を秘計の知らせの並びの先頭の枠に出し、`ecabfe5` で連続撃破の札を見出しと数に分け、`3917eff` で並びの枠の見出しと数も別の部品にしてタッチの秘計のボタンに光と「済」の判子を足し、`ead10a9` で固定札の1行目に孤立と兵糧庫の札を出して2行目を見出し・ゲージ・数に分けた（固定札の Key を `KoteiFuda.*` に分けた）。`0a35a4a` で左下の体力と奥義の枠に操作キャラクターの顔の丸い絵を足し（見出しの欄は同じ）、`a4c216c` で並びの枠の撃破の見出しの箱を広げた（文は同じ） |
| #178 | 左下の HUD の余白（`b58efe7` で、体力と奥義の見出しの欄が 40px に狭まり、`b566d68` で 14px の 28px の欄になった。`d3c1410` で操作の案内からジャンプを外して左下の枠の幅に収め、「操作」の札を足した） |
| #181 | 軍団別の兵力と再編（`11e219d` の帳簿はゲームにつながなかった。`761741f` で試験用ステージの伊賀1・軍団の帳簿（試作）の名前、`5fb7610` で秘計の失敗の理由「予備兵がいません」を足し、`51157a7` からその試験用ステージで帳簿が画面の文につながった。`57a983f` でミニマップの詳細の再編中・再編中断の文を足し、`43d9dfb` で差し替えを外した部隊の待つ理由に選び直し中を足して、理由の再編・再編中断を消した。`35e5a2b` で2行目と同じ状態の札を省いた。`55ab945`・`c4b7f1f` は帳簿の記録と比べる設定と窓口の文で、`c4b7f1f` の比べる設定の間は、再編中断の部隊の2行目に #102 の理由の文が出る。PM判断 2026-10-21 20:14 を受けて、`ed7399d` で帳簿を全ステージの共通の仕様にし、上忍の一時退避と再出撃の知らせと、撃破の後に残った部隊の2行目の再出撃待ち・再出撃不可を足し、札の再起待ちを退避中に直した。`dddeaa4` で試験用ステージの拠点に名前を付け、上忍の再出撃の知らせの下の文に拠点 ID を出さなくした。`642f6bf` はテストの注釈だけ） |
| #113 #129 #89 | 伏兵の奇襲のきっかけ（`f04599e`）、道の障壁と上忍の帰還先（`b26ab03`・`eeee3c6`・`bf77582`・`9d375a1`・`10a7fd4`・`2cde8a9`）、個体戦（`4efb0c2`・`ed76ce1`・`0376b69`・`8ad28c1`・`0697f7a`）。`80c50c6` は道の障壁の高さの値と説明だけ。どれも画面の文は変えていない（窓口と出力の文だけ） |
| #14 | 台本と台詞の確定 |
| #163 | 一般公開（開発確認用の欄を外す） |
| [ADR 0005](../adr/0005-romaji-identifiers-for-domain-terms.md) | ドメイン用語の識別子はローマ字 |
| [CONTEXT.md](../../CONTEXT.md) | 用語の定義 |
