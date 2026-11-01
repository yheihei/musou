# 画面の文言と英訳案（下書き）

今ある画面の日本語の文言を画面ごとに一覧にし、英訳案の下書きを付けた（#162）。
対訳の下書きであり、全画面の英語化の完了としては扱わない。
LocalizationTable・翻訳の仕組み・表示の切り替えは、まだ入れていない。
文言は `210076b` の時点の `src/` から取り、`0f20fd5` までの差分を照らした（下の「差分の追跡」）。
用語の訳は、PM判断（2026-10-18）で仮採用した訳にそろえた（[glossary.md](glossary.md)）。
英語の幅が足りない見込みの7行は、PM判断（2026-10-19 09:45）で仮採用した短い案にした（下の「はみ出しの推定と対処案」）。
孤立したときの拠点の名札の2行目は、PM判断（2026-10-19 10時）で、孤立したときだけ Isolated を別の行へ折り返す案を仮採用した（表示の設計の仮案で、実画面では確かめていない）。
画面上部の「兵力差」の日本語と、英語の大きい数の書き方と、予備兵・兵力の訳は、PM判断（2026-10-21）で決めた（下の「判断の記録」。英語の表示を入れたことにも、実画面で確かめたことにもしない。兵力差は `2a0f0a5` から画面に出さない）。
「操作」の札の {key} Controls とゲームパッドの D-Pad Down、英語の操作の案内の折り返し、短い案の3つの不採用、推定の幅と実測の幅の分け方は、PM判断（2026-10-21 11:50）で決めた（下の「判断の記録」。「操作」の札と操作の案内は `2d0e33b` で画面から消えた）。
秘計の知らせの並びの幅を今の配置の約263px と一番狭い約210px でも数え直すことと、固定札の2行目の Key の決め方は、PM判断（2026-10-22 11:45）で決めた（下の「判断の記録」）。
狭まる幅で超える英語の知らせを短い訳と最大2行の案で先に比べることと、固定札の英語で長い見出しを先に短くする順は、PM判断（2026-10-22 13:45）で決めた（下の「判断の記録」）。
落石地点の名札の2行目の英語を、道を塞ぐ語を省いた短い訳の Cuts enemy supply にし、そのために名札を高くしないことは、PM判断（2026-10-24 17:45）で決めた（下の「判断の記録」。09:45 の短い案は `80a30e3` で日本語が替わってやめていた）。
落石の秘計の説明の短い訳の候補に、道を塞ぐことと敵の兵站を切ることの両方を残すことは、PM判断（2026-10-24 18:30）で決めた（下の「判断の記録」）。
この判断は文書の上の仮裁定で、本人の確認・英語の表示の実装・実機の確認には数えない。

## ファイル

| ファイル | 中身 |
|---|---|
| [glossary.md](glossary.md) | 用語の対訳表と、大文字・小文字・複数形・語順の決まりと、兵の数と再出撃の数の読み分け（`0713a02` から残兵力、`d2035c6` から突撃と単騎、`a02297d` から増援を含む） |
| [names.md](names.md) | キャラクター・クラン・奥義・武器・ステージ・拠点（伊賀1と試験用ステージ）の名前と、戦場の上忍と首領の名前（軍と役目の表記つき）と、NINJAMCP の照合 |
| [title-lobby.md](title-lobby.md) | タイトル画面（`26e757b` からの効果音のクレジットを含む）・ロビーの表記と待機中の表示・サーバーが満員のときの文と、題の英語の誤解のおそれ |
| [selection.md](selection.md) | 出撃前の画面の見出し・ストーリーとステージ・キャラクター・出撃の帯と、拒否の理由 |
| [hikei-tokugi.md](hikei-tokugi.md) | 秘計（`4b32085` からの墨帯の短い一文を含む）・系統と熟練度・特技・能力値と、出撃前の秘計と特技の欄・特技ツリーの窓 |
| [hud.md](hud.md) | 戦闘中の HUD（撃破の演出と、`8688a48` からの撃破の節目と自分の秘計の墨帯のカットインと、`f842cd1` からの伏兵・爆破罠の実発火の帯を含む）・ボタン表記・戦況・ミニマップ（`e8ffeeb` からの両軍の2段の詳細と、`31b71bc` からの首領の段を含む）・秘計の知らせ（上忍の一時退避と再出撃の知らせ・`fb600bc` からの敵将の撃破の知らせと、拠点制圧の知らせを含む）・タッチの操作ボタン・スキップ・戦場の札・拠点と秘計の地点の名札・中にいる拠点の固定札（`ead10a9` から状態の札と2行目は固定札だけの Key） |
| [result.md](result.md) | リザルト |

## 件数

| ファイル | 行の数 | 訳案 | 未確定用語 | 未照合 | 未翻訳 |
|---|---|---|---|---|---|
| [title-lobby.md](title-lobby.md) | 10 | 10 | 0 | 0 | 0 |
| [selection.md](selection.md) | 64 | 64 | 0 | 0 | 0 |
| [hikei-tokugi.md](hikei-tokugi.md) | 75 | 75 | 0 | 0 | 0 |
| [hud.md](hud.md) | 125 | 125 | 0 | 0 | 0 |
| [result.md](result.md) | 22 | 22 | 0 | 0 | 0 |
| [names.md](names.md) | 52 | 43 | 0 | 9 | 0 |
| 計 | 348 | 339 | 0 | 9 | 0 |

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
`0713a02` で、画面に出なくなったミニマップの詳細の兵数・予備兵・上忍の体力の10行を消し、軍団の残兵力の兵力の1行を足した（hud.md。訳案は差し引き9行減った）。
`8688a48` で、墨帯のカットインの朱の印「秘計」の1行を足した（hud.md。訳案 1）。
`4b32085` で、秘計の墨帯のカットインの短い一文の8行と、短い一文に入る割合の文の1行を足した（hikei-tokugi.md の `Hikei.*.Tanbun`・`Hikei.Wariai.Bunno`。訳案 9）。
`f842cd1` で、伏兵・爆破罠の実発火の墨帯の大きい文字の2行と説明の3行を足した（hud.md の `HikeiHakka.*`。訳案 5）。
`2d0e33b` で、画面に出なくなった HUD の操作の案内の11行（操作の名前の5行、案内だけに出していたボタン表記の4行、「操作」の札とそのゲームパッドの表記の2行）を消した（hud.md。訳案 11 減）。
`13c2e5d` で、画面に出なくなったミニマップの詳細の交戦の順番待ちの1行を消した（hud.md。訳案 1 減）。
`d2035c6` で、画面に出なくなったミニマップの詳細の札の防備の1行を消し、札の突撃の1行と、上忍の補充の帰還の知らせの3行を足した（hud.md。訳案は差し引き3行増えた）。
`a02297d` で、帳簿が帰還・帰還不能・再編中断に入らなくなって画面に出なくなった15行（ミニマップの詳細の札の帰還・帰還不能・再編中断の3行、再編中断の2行目の2行と `{machi}` の選び直し中、中断の理由の4行、再編中断だけに出る待つ理由の帰り道なし・予備兵なしの2行と、上忍の補充の帰還の知らせの3行）を消し、増援の部隊名の1行を足した（hud.md の `Minimap.Shosai.ButaiName.Zoen`。訳案は差し引き14行減った）。
`441f09e` で、迎え撃ちの2行目の頭「迎撃」が定数（`ButaiJotai.GEIGEKI`）に移り、部隊と部隊を失った上忍の2か所で組むようになったので、`Minimap.Shosai.Jotai.Geigeki` の画面と出典を直した（hud.md。文と行の数と状態は変わらない）。
`fb600bc` で、敵将の撃破の知らせの見出しの1行を足し、予備兵なしの知らせの見出し（`GundanNotice.Fuka.Title`）の日本語と英訳案を再出撃不可から一時退避に直した（hud.md。訳案 1）。
`095169d` で、帳簿が再編に入らなくなって画面に出なくなった、ミニマップの詳細の札の再編中と、2行目の再編中・再編の3行を消した（hud.md。訳案 3 減）。
`e8ffeeb` で、ミニマップの詳細の拠点の段の耐久・所属の軍の名前・状態の札の5行を足した（hud.md の `Minimap.Shosai.Kyoten.*`・`Minimap.Shosai.Fuda.Kyoten.*`。訳案 5。日本語の文字列は足していない）。
`31b71bc` で、画面に出なくなったミニマップの詳細の拠点の段の5行と、武将のいない部隊（上忍の撃破の後に残った部隊・潜んでいる伏兵部隊）だけに出た8行（2行目の再出撃待ち・再出撃待ち（理由）・再出撃不可、再出撃待ちの理由の行き先なし・行き先が危険、札の退避中・退場、潜伏中）を消した（hud.md。訳案 13 減）。
`80a30e3` で、落石地点の名札の2行目と落石の墨帯の短い一文の2行の日本語と英訳案を直した（hud.md の `Label.Rakuseki.Detail` と hikei-tokugi.md の `Hikei.Rakuseki.Tanbun`。行の数と状態は変わらない）。
PM判断（2026-10-24 17:45）で、落石地点の名札の2行目の英訳案を短い訳の Cuts enemy supply に直した（hud.md の `Label.Rakuseki.Detail`。行の数と状態は変わらない）。
`264a60f` で、秘計の失敗の理由（敵が近すぎて設置できない）の1行を足した（hud.md の `HikeiNotice.Failure.NearTeki`。訳案 1）。
`86f8b64` で、画面に出なくなった戦場の伏兵部隊の札と爆破罠の札の2行を消し（hud.md の `Senjo.Fukuhei`・`Senjo.Bakuhawana`。訳案 2 減）、伏兵の説明と墨帯の短い一文の2行の日本語と英訳案から期限の `{seconds}` を外した（hikei-tokugi.md の `Hikei.Fukuhei.Description`・`Hikei.Fukuhei.Tanbun`。行の数と状態は変わらない）。
`1a93998` で、ミニマップの詳細の動きの理由の奪回の1行を足した（hud.md の `Minimap.Shosai.Idou.Dakkai`。訳案 1）。
`3f05891` で、出撃前の秘計の欄のタッチの案内と札の2行を足した（hikei-tokugi.md の `Selection.Hikei.HintTouch`・`Selection.Hikei.BadgeMineTouch`。訳案 2）。
同じ commit で、キーボードとゲームパッドの案内と札の2行の画面を直し、札の出典を `3f05891` の行にした（hikei-tokugi.md の `Selection.Hikei.Hint`・`Selection.Hikei.BadgeMine`。文と行の数と状態は変わらない）。
`62fd618` で、ミニマップの詳細の上忍の部隊名の1行の日本語と英訳案を、「の部隊」と 's Unit を外した上忍の名前だけに直した（hud.md の `Minimap.Shosai.ButaiName.Jonin`。行の数と状態は変わらない）。
`26e757b` で、タイトル画面の効果音のクレジットの1行を足した（title-lobby.md の `Title.Credit`。訳案 1）。
`d822f32` で、酉花の武器の名前の1行を足した（names.md の `Buki.DokuShuriken.Name`。訳案 1。日本語も英訳案も `Buki.Shuriken.Name` と同じで、画面の文は変わらない）。
未照合の9行は、クランの名前の4行と、風魔・伊賀の名前を含むステージの名前の3行と、伊賀・風魔の名前を含む拠点の名前の2行である。
今の表に未確定用語と未翻訳の行は無い。
台詞の45件は件数に入れず、未翻訳のまま別に管理している（下の「範囲」）。

## 範囲

画面に出る日本語の文言を一覧にした。
画面の文とボタン、戦場の札と頭上の名札、拠点と秘計の地点の名札、切断の文と、それらが引く表（`Hikei.luau` の名前と説明、`Haichi.luau` の拠点の名前など）を含む。

次のものは一覧に入れず、件数と出典だけを書いた。

| 一覧から外したもの | 件数 | 出典 | 外した理由 |
|---|---|---|---|
| 台詞 | 42 | `src/shared/Serifu.luau:14-60`（`fb600bc` で足した討ち取りの台詞 `Uchitori` は `e8ffeeb` の24行） | #14 で変わる途中 |
| イベントシーンの台詞 | 3 | `src/shared/EventScenes.luau:87,96,103` | #14 で変わる途中 |
| 戦況の台詞の発火の表 | 38 | `src/shared/SenkyoSerifu.luau` | 文を持たず、台詞の ID を引くだけ |
| 窓口の返す文 | 数えていない | `src/server/DebugCommand.luau` と各サービスの `DebugCommand.register` | 開発用 |
| ログ・警告・エラーの文 | 数えていない | `warn`・`print`・`error` と `src/client/InputLog.luau` | 画面に出ない |
| 定義の誤りの文 | 数えていない | `Tokugi.validateTree`・`Jukurendo.validate`・`Haichi.validate`・`EventScenes.check`・`SenkyoSerifu.check` | テストと警告用 |
| 軍団の帳簿の文 | 数えていない | `src/shared/Gundan.luau`・`src/server/Services/GundanService.luau`（`0ec31c3` の時点） | 帳簿の検査の問題の文と断る理由は、テストと窓口とログだけが読む。#181 の `51157a7` から試験用ステージの伊賀1・軍団の帳簿（試作）でゲームにつながり、`ed7399d` から全ステージでつながる。画面には軍団の状態と理由のコード（Attribute）と数だけを渡し、画面の文は `ButaiJotai.luau`・`BattleStatus.luau`・`HikeiNotice.luau` と、`ed7399d` からの上忍の一時退避と再出撃の知らせ（`fb600bc` からの敵将の撃破の知らせも）の `GundanNotice.luau` が書く（hud.md に足した） |
| 1戦の熟練度の記録の文 | 1 | `src/shared/Jukurendo.luau:280` | サーバーのログだけに出る |
| 下忍と上忍の頭上の名前 | 2 | `src/shared/Config.luau:1652,1664` | 下忍は頭上に出さず、上忍は窓口の `SpawnEnemy` で出した敵だけに出る（ステージの上忍と首領の頭上の名札は、`54b5fc5` から names.md の戦場の名前） |
| 下忍の武器の名前 | 1 | `src/shared/Buki.luau:32`（`6e03256` の時点） | `Buki.names` を読むのは出撃前の札の `character.buki` だけで、下忍の忍者刀（`Buki.GENIN`）はキャラクターの武器でないので、画面に出ない |
| 名札の ID の表示 | 2 | `src/shared/LabelSentaku.luau:381,397`（`2787d49` の時点） | 拠点の名前と秘計の地点の役割に拠点 ID と地点 ID を添えた文で、窓口の `ShowLabelId` を入れた人の画面にだけ出る（開発確認用。`38641dd` から固定札の1行目にも添える） |
| 部隊の詳細の部隊 ID | 1 | `src/shared/ButaiJotai.luau:144`（`3b1f015` の時点） | 上忍も守備も伏兵も無い部隊の部隊名の代わりで、窓口で足した部隊にだけ出る（開発確認用。`31b71bc` から、武将のいない部隊は詳細の段に出ないので、交戦と迎え撃ちの相手の名前に入るときだけ） |
| 総兵力の試験値の札 | 1 | `src/shared/BattleStatus.luau:150`（`5724161` の時点） | 窓口の `SetSoheiryoku` で試験値を書いた間だけ、戦況の枠の右の外に出す「試験値」（開発確認用。`7bbfe62`） |
| 記号だけの印 | 2 | `src/client/Controllers/MinimapController.luau:496`（`3b1f015` の時点）・`src/shared/ButaiJotai.luau:161`（`b566d68` の時点。`5172960` の時点は `src/client/Controllers/MinimapController.luau:122`） | 訳さない（ミニマップの部隊に添える苦戦の「!」と、見ている対象の「◆」。「◆」はミニマップの輪の上・ワールドの見ている対象の上・詳細の1行目の名前の頭に出す。`35e5a2b` から PC もタッチの配置も1行目の頭で、前は PC の詳細の見出しの頭とタッチの配置の部隊名の頭。`35e5a2b` で文字を `ButaiJotai.CHUMOKU_MARK` に移した。`e8ffeeb` から、詳細の上段と下段の1行目の頭と、両段の対象のミニマップの輪（拠点の四角にも付ける）とワールドの上に出す。`31b71bc` から輪は段に出す武将だけ（部隊を率いる上忍は率いる部隊の点、ほかは上忍と首領の丸）で、拠点の四角には付けない） |
| 素材の出典の記録 | 4 | `src/shared/Sounds.luau:27-29`・`src/shared/Bgm.luau:38-40` | 画面に出ない（#138 の `26e757b` からの歓声の素材は、タイトル画面に出すクレジットを一覧に入れた（title-lobby.md の `Title.Credit`）。歓声の素材の記録 `Kanki.SOZAI` は英字と URL だけで、画面に出ない） |
| 英字だけのボタン表記 | 数えていない | `src/shared/InputMap.luau` | 訳さない（Shift・Q・L1・Enter など） |
| 数と時間 | 数えていない | `HUDController.luau` の体力（`76ef647` から「 / {上限}」を小さく出す RichText）・`GekihaEnshutsu.countText` の撃破数（`b58efe7` の前は `HUDController.luau`）と `GekihaEnshutsu.kasanText` の加算の「+{N}」・`BattleStatus.kazuText` の総兵力の数（10万より小さい数。`08d6b03`。兵力差の数は `2a0f0a5` から画面に出さない）・`KoteiFuda.inputOf` の固定札の2行目の右の耐久の数（`ead10a9`。「{taikyu}/{taikyuMax}」）・`ButaiJotai.heiryokuOf` のミニマップの詳細の兵力の数（`0713a02`。文の頭の「兵力」は訳す）・`BattleStatus.formatRemaining`・`ResultMessage.formatElapsed`・`Hikei.wariaiMojiOf` の百分率の「{p}%」（`4b32085`。整数分の1の「{n}分の1」は hikei-tokugi.md の `Hikei.Wariai.Bunno` で訳す） | 訳さない |
| Roblox 標準の画面 | 数えていない | なし | Roblox が訳す |

台詞の45件（台詞 42 とイベントシーンの台詞 3。`fb600bc` で討ち取りの台詞が1件増えた）は、この一覧とは別に管理する。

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
日本語も同じで、士気と上忍の体力の行（hud.md の `Minimap.Shosai.Shiki.Jonin`。`0713a02` で消した）などの日本語の推定超過は、画面の今の文でも描画の不具合とは確定しない。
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
`dafcd92`（#134）から両軍・全部のステージで通常拠点 80・本陣 120 になったので、味方軍の2行目（`Label.Kyoten.Detail.Mikatagun`）と固定札の味方軍も 120/120 で数え直した。
`2da527c`（#134）から味方軍の通常拠点だけ上限が 60 になったが、一番大きい上限（両軍の本陣の 120）で数える決まりなので、見積もりは変わらない。
戦場の上忍と首領の名前（`54b5fc5`）の入る文は、今のステージの戦場の名前で数えた（味方の部隊名は Allied Jonin 3、敵の部隊名は Enemy Jonin 1。`62fd618` の前は Allied Jonin 3's Unit と Enemy Jonin 1's Unit）。
連続撃破の数（`b58efe7` の札）は3桁（100）で数えた（`ecabfe5` からは、14px の見出しと 28px の3桁の数を 8px あけて並べた幅）。
秘計の知らせの並びの文（hud.md の `HikeiNotice.*`・`GundanNotice.*`・`SeiatsuNotice.*`）は、PM判断（2026-10-22 11:45）から、PC と並びが狭まらない画面の約294px、今の配置で狭まる 667×375 の約263px、一番狭い 560×320 の約210px の3つの幅で数えた（下の「秘計の知らせの並びの幅」）。
どれかの幅を超えれば推定超過にし、超える幅を印に添えた（「560×320 だけ」「667×375 から」）。ぎりぎりは、一番狭い約210px の9割で数えた。
並びの `{user}` は、英語も日本語も英字20字（0.6倍）で数えた。
中にいる拠点の固定札（`ead10a9`）は、`KoteiFuda.kumiOf` に見積もりの幅とクライアントの余裕 2px を渡して並べ、伊賀1の拠点の名前・両軍・耐久の上限で数えた。
ミニマップの詳細（`0713a02`）は、`ShosaiWaku.kumiOf` に見積もりの幅を渡して字の大きさを選び、印は前と同じく下限の 14px の見積もりと欄の幅で付けた（3行目は、兵力と士気と間の 12px を合わせて内側の約184px と比べた。兵力は3桁の 120 で数えた）。
墨帯のカットイン（`8688a48`）は、`Sumiobi.pcOkibaOf`・`Sumiobi.touchOkibaOf` で帯の長さと倍率を出し、見本のピクセルで数えた（説明は `Sumiobi.setsumeiSizeOf` に見積もりの幅を渡し、画面の 12px の下限まで縮めても欄に入らない画面があれば推定超過にした）。
`4b32085` からの短い一文（`Hikei.*.Tanbun`）と `f842cd1` からの実発火の帯の説明（`HikeiHakka.Setsumei.*`）も同じ数え方で、実発火の帯の大きい文字（`HikeiHakka.Mei.*`）は、名前の段（印・大きい文字・札）の右端が帯の長さを越える画面があれば推定超過にした（名前の段は縮めず、末尾も切らない）。
日本語の墨帯の文は、決まり（全角1倍）の数に、`ShosaiWaku.spec` の Studio に近い見積もり（全角 0.72 倍・半角 0.55 倍）と、`a889db1` の `Sumiobi.spec` の描画に合わせた見積もり（全角 0.75 倍・半角 0.55 倍。`4b32085` の 0.65 倍から直した）の数も添えた（印は決まりの数で付けた）。
記号の「◆」（`b0367d1`）は、日本語と同じ1倍の幅で数えた。
高さが伸びる部品（`AutomaticSize`）には印を付けていない。
縮めて収める部品（`TextScaled`）は、下限の大きさまで縮めても収まらないときだけ印を付けた（PM判断 2026-10-19 09:45）。
下限（`UITextSizeConstraint` の `MinTextSize`）を持つのは名札（hud.md の `Label.*`）と、`38641dd` で足した中にいる拠点の固定札（`ead10a9` からは `TextScaled` でなく、測った幅で名前を 18〜14px、2行目を 14〜12px から選ぶ）だけで、下限の無い戦場の札などには印を付けていない。
`b58efe7` の節目の大見出しは、`TextScaled` でなく文の幅を測って 40px まで縮める（`GekihaHyoji.luau` の `fitSize`）。
同じく 40px でも収まらないときだけ印を付ける決まりにし、今の見積もりではどれも収まる。
`8688a48` から節目の大見出しは墨帯に出し、縮めずに見本の 96px（帯ごと 0.8〜1 倍）で出すので、帯の長さに入らないときに印を付ける決まりにし、今の見積もりではどれも入る（hud.md の「撃破の表示」）。
`0713a02` からのミニマップの詳細（18〜20px から 14px）と、`8688a48` からの墨帯の説明（17px から画面で 12px）も、測った幅で下限まで縮める部品で、下限でも入らないときだけ推定超過にした。

印は79か所（推定超過 74、ぎりぎり 5）で、日本語の推定超過は20か所である（下の「見積もり」の表の日本語の印の列）。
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
`54b5fc5` で上忍の部隊名が戦場の名前になり、`Minimap.Shosai.ButaiName.Jonin` の英語は ◆ Allied Jonin 3's Unit で約169px、交戦と迎え撃ちの相手（`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.Geigeki`）は Enemy Jonin 1's Unit で約228px と約245px になった（`62fd618` から上忍の部隊名は名前だけになり、下の `62fd618` の段落で数え直した）。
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

`4fa0f02` までの差分を照らして、印は80か所になった（81 − 5 + 4 = 80。`4fa0f02` は墨帯の形だけで、印を変えていない）。
外した5か所は、#119 の `0713a02` で画面に出なくなったミニマップの詳細の兵数と上忍の体力の行の `Minimap.Shosai.Heisu.Kosen`・`Minimap.Shosai.Shiki.Jonin`・`Minimap.Shosai.Heisu.KosenYobi`・`Minimap.Shosai.Heisu.KosenYobiNashi`（推定超過）と `Minimap.Shosai.Heisu.PlainYobi`（ぎりぎり）である。
足した4か所は、`0713a02` の兵力の `Minimap.Shosai.Heiryoku`（ぎりぎり。Troops 120 と Morale 100 で、3行目が約168px）と、#182 の `8688a48` の墨帯の朱の印 `Sumiobi.In`（推定超過。英語の Stratagem は約84px で 40px の印を超える）と、墨帯の説明で超える `Hikei.Daikakei.Description`・`Hikei.Chohatsu.Description`（推定超過。出撃前の秘計の欄では印が無かった）である。
`Hikei.Kishinka.Description` は、墨帯の説明で超えるので、ぎりぎりから推定超過にした。
ほかの説明の5か所（伏兵・落石・兵糧庫・爆破罠・大喝）は前から推定超過で、墨帯でも超える（落石・爆破罠は 1280×720 でも 12px で末尾が切れる）。
日本語の推定超過は、`Minimap.Shosai.Shiki.Jonin` を外し、墨帯の説明の7か所（`Hikei.Fukuhei.Description`・`Hikei.Rakuseki.Description`・`Hikei.Daikakei.Description`・`Hikei.Hyoroko.Description`・`Hikei.Chohatsu.Description`・`Hikei.Kishinka.Description`・`Hikei.Daikatsu.Description`）を足して19か所になった（`Hikei.Bakuhawana.Description` は前から日本語の推定超過）。
墨帯の説明は1行で、帯を縮めて出すタッチの配置では画面の 12px の下限が見本のピクセルで大きくなり、縮めて収められないためである（hud.md の「墨帯のカットイン」）。
日本語の見積もりは長めに出るが、Studio に近い見積もり（`ShosaiWaku.spec` の全角 0.72 倍・半角 0.55 倍）でも、日本語の伏兵・落石・爆破罠はタッチの配置の約2〜6%の画面で末尾が切れる見込みである。
`0713a02` からミニマップの詳細は 18〜20px から 14px まで縮めて選ぶが、欄の幅と下限の 14px は前と同じなので、残った行の印は変わらない（英語は多くの行で日本語より小さい字になる。hud.md の「見ている味方部隊の詳細」）。
`dafcd92`（#134）からの味方軍の 120/120 で、`Label.Kyoten.Detail.Mikatagun` は孤立したとき 12px でも約208px（前は約192px）、`KoteiFuda.CompactDetail` の Allied Durability 120/120 は 12px で約154px（前は約138px）になったが、どちらも前から推定超過である。
`639fcea`・`13bc22e`（#182）は連続撃破の数の箱の幅だけを変え、文と見出しの位置を変えていない。

`d53c771` までの差分を照らして、印は92か所になった（80 − 4 + 16 = 92。`Hikei.Kishinka.Description` は推定超過からぎりぎりに戻した）。
外した4か所は、#182 の `2d0e33b` で画面に出なくなった操作の案内の行の `Input.Hint.*`（操作の案内の行）と、#181 の `d2035c6` で帳簿の状態の防備が無くなって出なくなった札の `Minimap.Shosai.Fuda.Gundan.Bobi`（どちらも推定超過）と、#182 の `4b32085` で墨帯に出さなくなった `Hikei.Daikakei.Description`・`Hikei.Chohatsu.Description`（墨帯だけの推定超過）である。
`Hikei.Kishinka.Description` は、墨帯に出さなくなったので、出撃前の秘計の欄の3行ちょうどのぎりぎりに戻した（`8688a48` の前と同じ）。
ほかの説明の5か所（伏兵・落石・兵糧庫・爆破罠・大喝）は、出撃前の秘計の欄で前から推定超過で、印は残る（墨帯の見積もりは外した）。
足した16か所は、どれも推定超過である。
`4b32085` の墨帯の短い一文の `Hikei.*.Tanbun` の8か所（英語の訳案はタッチの配置の 31〜878 通りで末尾が切れ、落石・大喝は PC の窓の 96・192 通りでも切れる見込み）。
`f842cd1` の実発火の帯の大きい文字の `HikeiHakka.Mei.Kishu`・`HikeiHakka.Mei.Bakuhatsu`（英語の Surprise Attack・Trap Detonated と札の段が、1280×720 でも帯の右端を越える）と、説明の `HikeiHakka.Setsumei.Kishu`・`HikeiHakka.Setsumei.Bakuhatsu`・`HikeiHakka.Setsumei.BakuhatsuNoName`（タッチの配置の 4・232・45 通りで切れる）の5か所。
`d2035c6` の上忍の補充の帰還の知らせの `GundanNotice.Kikan.Title`（560×320 の約210px だけ。14px でも約238px）・`GundanNotice.Kikan.Detail`（560×320 だけ。約210px で約0.3px 超える）と、札の `Minimap.Shosai.Fuda.Gundan.Totsugeki`（Charging が約65px で札の 64px を約1px 超える）の3か所。
日本語の推定超過は、墨帯の説明の7か所（`Hikei.*.Description` の墨帯の分）を外し、短い一文の8か所と、実発火の爆破罠の説明の `HikeiHakka.Setsumei.Bakuhatsu`（峠のふもとでタッチの配置の 10 通り）を足して21か所になった（`Hikei.Bakuhawana.Description` は出撃前の秘計の欄の4行で、前から日本語の推定超過）。
日本語の短い一文は、決まり（全角1倍）では狭いタッチの配置の 1〜272 通りで切れる見込みだが、Studio に近い見積もりでは兵糧庫の4通りだけ、描画に合わせた見積もり（`a889db1`。全角 0.75 倍・半角 0.55 倍）では兵糧庫の 12 通り（560×240 など一番狭い画面）だけが切れる（`4b32085` の 0.65 倍の見積もりは、元にした #136 の幅が倍率 0.921 を2回掛けた値だったので `a889db1` で直した。Studio でも 560×240 で 12px に描くと兵糧庫が 242px になり、欄 236px を超えた。#182 の 22時台の報告）。
英語の操作の案内の行の推定超過（PM判断 2026-10-21 11:50 で左下の枠の幅で数えた印）は、案内ごと消えたので外した（案内の推定と実測の幅は、下の「消した文言」に残した）。
#89 の `13c2e5d` で消えた交戦の順番待ち（`Minimap.Shosai.Taiki.Junban`）と、`2d0e33b` で消えた「操作」の札（`Hud.SosaFuda`）とボタン表記の行には、印が無かった。
#134 の `2da527c` で味方軍の通常拠点の上限が 60 になったが、名札と固定札の見積もりは両軍の本陣の 120/120 で数えているので、印は変わらない。
`2d0e33b` で左下の枠が 460×72px の墨の帯になったが、見出しの欄（28px）・保護の表示（300×46px。文の欄 268px）・PC の台詞の枠（440px）の幅は変わらない。
タッチの配置は、`TouchLayout.compute` を横長の 8177 通りで流して `4fa0f02` と同じ値になった（秘計の知らせの並びの3つの幅も同じ）。PC は台詞と左下の枠の位置だけが変わった。
`a841a4d`・`9643f7b`（#138）と `d53c771`（#181 #138 #182）は良報・悪報の音と注釈だけ、`32b8ee7`（#182）は連続撃破の 28px の数の箱の高さだけで、文と欄の幅を変えていない。

`c62fef9` までの差分を照らして、印は87か所になった（92 − 6 + 1 = 87）。
外した6か所は、#181 の `a02297d`（PM判断 2026-10-23 00:38）で帳簿が帰還・帰還不能・再編中断に入らなくなって画面に出なくなった、札の `Minimap.Shosai.Fuda.Gundan.Kikan`・`Minimap.Shosai.Fuda.Gundan.SaihenChudan` と再編中断の2行目の `Minimap.Shosai.Jotai.ChudanTo`（どれも推定超過）・`Minimap.Shosai.Jotai.ChudanMachi`（ぎりぎり）と、上忍の補充の帰還の知らせの `GundanNotice.Kikan.Title`・`GundanNotice.Kikan.Detail`（推定超過）である。
同じく消した札の帰還不能（Cut off、約47px）と、中断の理由・再編中断だけの待つ理由・`{machi}` の選び直し中・補充の帰還の知らせの再編先の無い下の文には、印が無かった。
足した1か所は、`a02297d`・`c62fef9` の増援の部隊名 `Minimap.Shosai.ButaiName.Zoen`（推定超過。◆ Allied Jonin 3's Reinforcements で約250px で、札が無くても約184px の1行を超える）である。
日本語は ◆ 味方将3の増援で約111px で、札を出す間の約116px にも収まるので、日本語の推定超過は21か所のままである（消した6か所には日本語の印が無かった）。
増援の部隊の2行目の「合流 → {上忍の名前}」（Joining → Allied Jonin 3、約169px）と、交戦と迎え撃ちの相手に入りうる増援の部隊名（Engaged vs Enemy Jonin 1's Reinforcements で約304px、Intercepting → Enemy Jonin 1's Reinforcements で約321px）は、前から推定超過の `Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.Geigeki` の形で、印は変わらない。
#99 の `7df2e7b`・`d5fae32`・`6c84cff`・`b64d937`・`99bd665`・`4d30b1f` と #181 の `2d8f275` は、文と欄の幅を変えていない（`ShosaiWaku.luau`・`TouchLayout.luau`・`MinimapController.luau`・`HikeiNoticeController.luau` は変わっていない）。

`56ef62a` までの差分を照らしても、印は87か所のままである（推定超過 81、ぎりぎり 6。日本語の推定超過は21か所）。
#181 の `441f09e`（PM判断 2026-10-23 00:38 の続き）で、増援を待つ防衛の上忍の迎え撃ちの2行目に「迎撃 → {相手の部隊名}」（`Minimap.Shosai.Jotai.Geigeki`）、救援の上忍の2行目に「救援 → {拠点}」（`Minimap.Shosai.Jotai.IdouTo`）が出るようになったが、どちらも前からある文である。
迎え撃ちの相手は部隊の迎え撃ちと同じ相手の部隊名で、英語は Intercepting → Enemy Jonin 1's Unit で約245px（増援の印を外した部隊なら約321px）、救援は Relieving → Foot of the Pass で約199px で、どちらも前から推定超過の行の見積もり（`Minimap.Shosai.Jotai.Geigeki` は約321px まで、`Minimap.Shosai.Jotai.IdouTo` は Breaking through → Foot of the Pass の約249px まで）の内なので、印は変わらない。
日本語は迎撃 → 敵将1の部隊で約129px、救援 → 峠のふもとで約120px で、約184px の1行に収まる。
迎え撃ちの相手の約245px と約129px は `62fd618` の前の部隊名の見積もりで、`62fd618` からは Intercepting → Enemy Jonin 1 で約202px、迎撃 → 敵将1で約87px になる（下の `62fd618` の段落）。
#181 の `fc8a07c`、#89 の `28d9f26`、#99 の `83eadcb`、#181 #129 の `56ef62a` は、文と欄の幅を変えていない（`ShosaiWaku.luau`・`TouchLayout.luau`・`MinimapController.luau`・`HikeiNoticeController.luau` は変わっていない）。

`fb55533` までの差分を照らしても、印は87か所のままである（推定超過 81、ぎりぎり 6。日本語の推定超過は21か所）。
#182 の `262262d` は、墨帯の名前の段を左から出す切り抜き（`SumiobiHyoji.luau` の `meiClip`）を、朱の印の左の縁と札の右の縁の外まで画面で 4・3 ピクセルずつ広げ、中の印・名前・影・札を同じだけ右へずらした（`Sumiobi.meiDanOf`）。
印・名前・札の画面での位置と大きさは前と同じなので、名前の段の見積もり（印の左端から札の右端まで。自分の秘計の英語で一番長い Demon Form と Valor の札で約581px、実発火の Surprise Attack と Ambush の札で約747px、Trap Detonated と Blast Trap の札で約766px）と、説明の欄（名前の段の左端 336px から）は変わらない。
`HikeiHakka.Mei.*` の推定超過と、自分の秘計の名前の段が帯に入る見込み（帯を短くするタッチの配置の 30 通りのほか）も同じである。
#89 の `66642e8` と #99 の `fb55533` は、文と欄の幅を変えていない（`src/client` は `SumiobiHyoji.luau` だけが変わった）。

`3e0e382` までの差分を照らしても、印は87か所のままである（推定超過 81、ぎりぎり 6。日本語の推定超過は21か所）。
#182 の `69730b7`（PM判断 2026-10-23 11:45「実発火の見せ場を通常の苦戦で消さない」）は、伏兵・爆破罠の実発火の帯を味方部隊の苦戦の間にも出し、出している間に苦戦が始まっても打ち切らないようにしただけである（`DaiEnshutsu.luau`・`DaiEnshutsuKanri.luau`・`HikeiHakkaController.luau`）。
帯の形・文字の大きさ・置き場所と、名前の段（Surprise Attack と Ambush の札で約747px、Trap Detonated と Blast Trap の札で約766px）と説明の欄は変わらないので、`HikeiHakka.*` の推定超過は同じである。
#181 の `160a4f4`、#99 の `2b80277`・`be5670b`・`4e211de`、#102 #181 の `3e0e382` は、文と欄の幅を変えていない（`src/client` は `HikeiHakkaController.luau`・`DaiEnshutsuKanri.luau` だけが変わり、`SumiobiHyoji.luau`・`Sumiobi.luau`・`HikeiHakka.luau` は変わっていない）。

`95a7b2e` までの差分を照らしても、印は87か所のままである（推定超過 81、ぎりぎり 6。日本語の推定超過は21か所）。
#102 の `aece9f2`・`b2269b6`、#99 の `4a4706e`、#181 の `95a7b2e` は、文と欄の幅を変えていない（`src/client` は変わっていない）。

`1ca9846` までの差分を照らしても、印は87か所のままである（推定超過 81、ぎりぎり 6。日本語の推定超過は21か所）。
#102 の `b5fcbb9`、#181 の `30d03fe`、#99 の `d538dd8`・`1ca9846` は、文と欄の幅を変えていない（`src/client` は変わっていない）。

`e8ffeeb` までの差分を照らして、印は86か所になった（87 − 4 + 3 = 86。推定超過 80、ぎりぎり 6。日本語の推定超過は21か所のまま）。
外した4か所は、#138 の `fb600bc` で見出しが一時退避になった `GundanNotice.Fuka.Title`（推定超過。前の Enemy Jonin 1 can't respawn は 14px でも約211px で 560×320 の約210px を超えたが、{name} withdrew は 14px で約170px で3つの幅に入る）と、#181 の `095169d` で帳簿が再編に入らなくなって画面に出なくなった札の `Minimap.Shosai.Fuda.Gundan.Saihen` と2行目の `Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`（どれも推定超過）である。
足した3か所は、#119 の `e8ffeeb` のミニマップの詳細の拠点の段の、3行目の耐久 `Minimap.Shosai.Kyoten.Taikyu`（推定超過。Durability 120/120 と右の Enemy で、間と合わせて 14px で約188px で、内側の約184px を超える）と、1行目の状態の札 `Minimap.Shosai.Fuda.Kyoten.Koritsu`・`Minimap.Shosai.Fuda.Kyoten.Hyoroko`（推定超過。札の 64px が名前の欄を約116px に狭め、◆ Foot of the Pass（14px で約140px）など7つの名前の末尾が切れる見込み）である。
札の印は、固定札の `KoteiFuda.Jotai.*` と同じく、名前の欄を狭める札に付けた（拠点の名前の names.md の行には付けていない）。
`fb600bc` で足した敵将の撃破の見出し `GundanNotice.Uchitori.Title`（Defeated Enemy Jonin 1! は 14px で約181px で、約210px の86%）と、拠点の段の軍の名前 `Minimap.Shosai.Kyoten.Gun.*` には印を付けていない（軍の名前の幅は `Minimap.Shosai.Kyoten.Taikyu` の見積もりに入れた）。
日本語の拠点の段は、3行目が 14px で約131〜145px、札を出す間の ◆ 峠のふもとが約89px で入るので、日本語の推定超過は増えていない。
`e8ffeeb` から下段に出る敵軍の部隊名・部隊を失った敵の上忍の名前・敵軍の増援は、英語で Enemy が Allied より約4px 長い（◆ Enemy Jonin 1's Unit で約173px、◆ Enemy Jonin 1's Reinforcements で約254px、◆ Enemy Jonin 1 で約126px）が、どれも前から推定超過の行で、印は変わらない（日本語は敵将の名前のほうが短い。`62fd618` から敵軍の上忍の部隊名は ◆ Enemy Jonin 1 の約126px）。
敵軍の部隊だけが使う撤退と突破の2行目（Retreating → Foot of the Pass で約203px、Breaking through → Foot of the Pass で約249px）も、前から推定超過の `Minimap.Shosai.Jotai.IdouTo` の見積もりの内である。
1段の幅・欄の幅・字の大きさの段階と下限は前と同じなので（`ShosaiWaku.luau` の WIDTH・FUDA・GYO）、残る行の見積もりは変わらない。
秘計の知らせの並びの3つの幅は、`TouchLayout.compute` を横長の 8205 通りで流して `1ca9846` と同じ値になった（下の「秘計の知らせの並びの幅」）。
#102 の `b5bea36`、#181 の `62841f6`、#99 の `9d14e15` は、文と欄の幅を変えていない（`src/client` を変えていない）。

`84b61f0` までの差分を照らして、印は78か所になった（86 − 8 = 78。推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
外した8か所のうち5か所は、#119 の `31b71bc` で画面に出なくなった、ミニマップの詳細の拠点の段の `Minimap.Shosai.Kyoten.Taikyu`・`Minimap.Shosai.Fuda.Kyoten.Koritsu`・`Minimap.Shosai.Fuda.Kyoten.Hyoroko` と、上忍の撃破の後に残った部隊の2行目の `Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu` と札の `Minimap.Shosai.Fuda.Gundan.Saikimachi`（どれも推定超過）である。
残りの3か所は、`31b71bc` から1行目に出なくなった部隊名の `Minimap.Shosai.ButaiName.Shubi`・`Minimap.Shosai.ButaiName.Zoen`（推定超過）・`Minimap.Shosai.ButaiName.Fukuhei`（ぎりぎり）である。
`31b71bc` から、詳細の段は武将（倒れていない上忍と首領）とその軍団だけで、拠点の守備の部隊・伏兵部隊・走る間の増援の部隊は段に出ず、名前は交戦と迎え撃ちの相手（`Minimap.Shosai.Jotai.Kosen` の `{aite}`・`Minimap.Shosai.Jotai.Geigeki` の `{ikisaki}`）に入るときだけになった。
相手の名前に入る形は前から推定超過の2行の見積もりの内なので、拠点の名前の names.md の行と同じく、名前の入る行に印を付けて、部隊名の行の印は外した。
日本語の推定超過は、札を出す間の ◆ 峠のふもとの守備（約131px）の `Minimap.Shosai.ButaiName.Shubi` を外して20か所になった。
`31b71bc` からの首領の段の1行目は札を出さない約184px の1行で、英語は ◆ Enemy Commander が 14px の太字で約148px（16px で入る）、◆ Allied Commander Hayate が約199px で1行を超える見込みである（推定）。
`Senjo.Name` は頭上の名札で前から推定超過なので、印は増やしていない（`Senjo.Hyoki.Tekigun.Shuryo` の ◆ Enemy Commander は9割の約166px に届かない。日本語の ◆ 味方首領 ハヤテは約121px で入る）。
首領の段の3行目は、部隊と同じ兵力と士気の並べ方（Troops 120 と Morale 100）で、`Minimap.Shosai.Heiryoku` のぎりぎりの見積もりの内である。
1段の幅・欄の幅・字の大きさの段階と下限は前と同じなので（`ShosaiWaku.luau` は注釈だけが変わった）、残る行の見積もりは変わらない。
#142 の `83578a3`、#119 の `8c4fe34`、#113 の `8bdaf15`、#134 の `5bccf4a`・`8ed17bf`・`84b61f0` は、文と欄の幅を変えていない（`src/client` は `8c4fe34` の `MinimapController.luau` の候補 ID の決め方だけが変わった）。

`2369031` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
#142 の `8f04e19`、#113 の `4fbbda8`・`b1b1426`、#134 の `160a784`・`2369031` は、文と欄の幅を変えていない（`src/client` は変わっていない）。

`9da0aae` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
#76 の `43db2e2`、#102 の `cc2bb7e`、#134 の `9da0aae` は、文と欄の幅を変えていない（`src/client` は変わっていない）。
`9da0aae` から守備の部隊名が交戦の相手に入りうる場面が増えるが、前から推定超過の `Minimap.Shosai.Jotai.Kosen` の見積もり（相手が Foot of the Pass Garrison）の内で、印は変わらない。

`e85a537` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
#181 #113 の `78daabd`、#119 の `e85a537` は、文と欄の幅を変えていない（`src/client` は `e85a537` の `MinimapController.luau` の注釈だけが変わった）。
`e85a537` から首領の段など離れた武将の段は出にくくなるが、出たときの文と欄は同じなので、`Senjo.Name` などの印は残す。

`c7c3f5a` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
#181 #113 の `6169f7a`、#56 の `698002d`・`f913cbc`、#183 の `01ed1e5`・`4250256`、#119 の `e15e186`・`866d584`、#114 の `2ad3569` は、文と欄の幅を変えていない（`src/client` は、`698002d` のガードの始めのカメラ、`01ed1e5`・`4250256` の文字の無い仲間の体力バー、`866d584` のスマホの小さい画面の判断と、詳細の2段を置くかの決め方だけが変わった）。
`866d584` から、スマホの小さい画面（タッチの端末で、安全な範囲の幅が 1000 未満か高さが 480 未満。`5347911` からは短い辺が 480 未満）ではミニマップの詳細の2段を出さないが、タブレットと PC の窓では今までどおり同じ欄で出すので、詳細の行（`Minimap.Shosai.*` と、1行目に入る names.md の `Senjo.*`）の印は残す。
同じ commit から、スマホの小さい画面の固定札は詳細の2段を避けずに置くので、省スペース版から通常の固定札に替わる画面があったが（hud.md の「中にいる拠点の固定札」。`5364c9b` からは省スペース版だけ）、どちらの形も前からある欄と文字の大きさなので、`KoteiFuda.*` と names.md の拠点の名前の印は変わらない。

`a320a09` までの差分を照らして、印は79か所になった（78 + 1 = 79。推定超過 74、ぎりぎり 5。日本語の推定超過は20か所のまま）。
足した1か所は、#114 #162 の `80a30e3` で日本語を「道を塞ぎ、敵の兵站を切る」に直した落石地点の名札の2行目 `Label.Rakuseki.Detail` で、英訳案を敵の道と読める Blocks enemy routes から Blocks the road, cuts enemy supply にしたので、12px でも約222px で名札の2行目（約154px）を超える（推定超過）。
日本語は 14px で約168px で、約12.8px に縮めて収まる見込みなので、日本語の推定超過には数えない。
同じ commit の墨帯の短い一文 `Hikei.Rakuseki.Tanbun` は、英語も日本語も推定超過のままである（英訳案を Block the road and cut enemy supply … にして 67字から58字になり、タッチの配置の 772 通りから 503 通りに減り、PC の窓の 96 通りでは切れなくなった。日本語は 22字から21字になり、タッチの配置の 26 通りから 12 通りに減った）。
#56 の `a93e31d`、#119 の `5347911`・`5364c9b`、#181 #113 の `d34569a`、#114 の `908dcdf`・`6f426ff` は、文と欄の幅を変えていない（`src/client` は、`a93e31d` のガードの始めのカメラの向き合わせを緊急回避で打ち切る行と、`5347911`・`5364c9b` の注釈だけが変わった）。
`5347911` から、スマホの小さい画面は安全な範囲の短い辺が 480 未満の画面になり、900×700 などの小さいタブレットでは前と同じ欄で詳細の2段を出すので、詳細の行の印は残す。
`5364c9b` から、スマホの小さい画面の固定札は省スペース版だけになるが、前からある欄と文字の大きさなので、`KoteiFuda.*` と names.md の拠点の名前の印は変わらない（省スペース版の印の `KoteiFuda.CompactDetail`・`KoteiFuda.Jotai.*`・`Kyoten.Test.TekiHonjin.Name` は、スマホの横画面のほとんどに当てはまるようになる）。

#162 の PM判断（2026-10-24 17:45）で、`Label.Rakuseki.Detail` の英訳案を道を塞ぐ語を省いた短い訳の Cuts enemy supply にしたので、印を外して78か所になった（79 − 1 = 78。推定超過 73、ぎりぎり 5。日本語の推定超過は20か所のまま）。
Cuts enemy supply は 14px で約137px で、名札の2行目の内側の幅（約154px）に縮めずに収まり、9割（約139px）にも届かない見込みである（推定。12px なら約117px）。
約137px は上の決まりで数えた推定で、英語の表示を入れるときに、実際の字体とスマホの画面で切れずに読めるかを確かめる（同じ PM判断の次作業）。
墨帯の短い一文 `Hikei.Rakuseki.Tanbun` はこの判断の対象でなく、英訳案（Block the road and cut enemy supply …）も印も変えていない。

`bdfb6fe` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
#113 #116 の `86f8b64` で消した伏兵部隊の札と爆破罠の札（hud.md の `Senjo.Fukuhei`・`Senjo.Bakuhawana`）は、縮めて収める戦場の札で、印は無かった。
同じ commit で期限の `{seconds}` を外した伏兵の説明 `Hikei.Fukuhei.Description` は、英語が104字から95字になったが、説明の枠（14px で3行まで）に4〜5行で、推定超過のままである（日本語は36字から32字で、3行に入る）。
伏兵の墨帯の短い一文 `Hikei.Fukuhei.Tanbun` は、英語も日本語も推定超過のままである（英訳案は63字から54字になり、タッチの配置の 648 通りから 373 通りに減り、667×375 は約140%から約120%になった。日本語は23字から19字になり、タッチの配置の 37 通りから 740×470・760×470・760×480 の3通りに減った。Studio に近い見積もりと描画に合わせた見積もりでは、前と同じく切れない）。
#113 の `264a60f` で足した秘計の失敗の理由 `HikeiNotice.Failure.NearTeki` は、英語の Enemies too close to set up が 14px で約186px（約210px の約89%）、日本語が約182px で、3つの幅とも9割に届かないので印を付けていない（下の「秘計の知らせの並びの幅」）。
#119 の `d6fc3eb` は、スマホの小さい画面で中にいない拠点と秘計の地点の名札と兵糧庫の札を出さなくしただけで、文と欄の幅を変えていない（タブレットと PC の窓では今までどおり出すので、`Label.*` の印は残す）。
#119 の `be45d29`、#113 の `0f207bc`・`bdfb6fe`、#114 #113 の `911fea8`、#116 の `93a80ea`、#134 の `295583a` も、文と欄の幅を変えていない（`src/client` は、`be45d29` の固定札を置き直すかの判断、`d6fc3eb` の名札と兵糧庫の札の出し分け、`86f8b64` のミニマップの×（文字の無い Frame）、`93a80ea` の爆発の現地の演出（文字の無い Part）だけが変わった）。
`295583a` で伊賀1の敵軍の開始時の兵力が 1.5 倍になり、敵軍の帳簿の合計は 570 から 855 になったが、軍団の残兵力も総兵力も3桁のままなので、兵力の数の見積もり（hud.md の `Minimap.Shosai.Heiryoku`）は変わらない。

`c79a288` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`bdfb6fe` から `c79a288` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#113 #116 の `724feaf` のミニマップの層の順と、#119 の `4ba8f7e`・`0d8e48d` の兵糧庫の札を出すかを合わせる処理だけが変わった）。
#113 の `895b1bc`（伏兵の設置を断る判定の地点）と #124 の `a03a9f5`（誰も入れない大火計地域を選ばない）は、秘計の失敗の理由 `HikeiNotice.Failure.NearTeki`・`HikeiNotice.Failure.NoTarget` の出る場面を変えただけで、文は同じなので、見積もり（英語は約186px・約111px、日本語は約182px・約154px）も変わらない。

`d720ceb` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`c79a288` から `d720ceb` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#124 の `3de54c1` と #114 の `0bc9ffd` の、名札の今使える秘計の地点を決める処理だけが変わった）。
`3de54c1`（誰も入れない大火計地域）と `0bc9ffd`（岩が落ちている落石地点）は、名札の説明 `Label.Daikakei.Detail`・`Label.Rakuseki.Detail` を添えない場面を増やしただけで、文と名札の大きさ（説明を添える名札は 160×44px、添えない名札は 128×26px）は同じなので、見積もり（英語は 14px で約155px・約137px、日本語は約154px・約168px）も変わらない。
#114 の `abcf9a4`（伏兵の奇襲のきっかけから岩と壁越しの相手を除く）は、伏兵の実発火の帯（`HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu`）の出る場面を減らしただけで、2行の推定超過の印と見積もりは変わらない。

`16245b4` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`d720ceb` から `16245b4` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#56 の `bc75f79` の、押している入力の持ち方と確認用の Attribute（`InputController.luau`）と、タッチの操作ボタンの指を離したことにする場面と確認用の Attribute の `Yubi`（`TouchControlsController.luau`）だけが変わった）。
#114 の `1feab9c`（率いる部隊が岩か壁に隔てられた上忍を伏兵の奇襲のきっかけにしない）は、伏兵の実発火の帯（`HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu`）と、下段の敵将の部隊の「交戦 vs 伏兵部隊」（`Minimap.Shosai.Jotai.Kosen`）の出る場面を減らしただけで、推定超過の印と見積もりは変わらない。
#114 の `16245b4`（伏兵の設置を断る判定から岩と壁越しの相手を除く）は、秘計の失敗の理由 `HikeiNotice.Failure.NearTeki` の出る場面を減らしただけで、文は同じなので、見積もり（英語は約186px、日本語は約182px）も変わらない。
#114 の `eae460f`（道の障壁の無いステージの岩の端の外にいる部隊を失った上忍）は、詳細の2行目の前からある文の出る場面を変えただけで、印と見積もりは変わらない。

`a6d1bfa` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`16245b4` から `a6d1bfa` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#56 の `cc358a0` の、押しっぱなしの通常攻撃の送り直しに印を付けて送る処理（`InputController.luau`）だけが変わった）。
#114 の `4908a26`（伏兵の追撃と単騎の上忍の戦いで、道の障壁の壁越しの相手を削らない）は、上忍の軍団の知らせ（`GundanNotice.Taihi.*`・`GundanNotice.Fuka.*`・`GundanNotice.Tettai.*`・`GundanNotice.Uchitori.Title` と、一時退避の後の `GundanNotice.Saishutsugeki.*`）の出る場面を減らしただけで、文は同じなので、下の文の推定超過（`GundanNotice.Taihi.Detail`・`GundanNotice.Saishutsugeki.Detail`）とぎりぎり（`GundanNotice.Tettai.Detail`）の印と見積もりは変わらない。
#114 の `a6d1bfa`（道の障壁の無いステージで、上忍のデータが岩の並びの角をかすめる線で止まらない）は、詳細の文を変えず、印と見積もりも変わらない。

`299ca05` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`a6d1bfa` から `299ca05` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっていない）。
#113 の `299ca05`（将へ合流する前の増援の部隊を伏兵の奇襲のきっかけにしない）は、伏兵の実発火の帯（`HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu`）と、将の部隊の「交戦 vs 伏兵部隊」（`Minimap.Shosai.Jotai.Kosen`）の出る場面を変えただけで、文は同じなので、推定超過の印と見積もりは変わらない。

`3558c8c` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`299ca05` から `3558c8c` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#182 の `743af5f` の、連続撃破が途切れたら札を消す処理（`GekihaHyoji.luau` の `onGekihasu`）だけが変わった）。
#182 の `743af5f`（連続撃破が途切れたら札を静かに消す）は、連続撃破の札（`Hud.Gekiha.Renzoku`）と札に縮めた節目の文（`Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`）を消す場面を増やしただけで、文と札の大きさは同じなので、見積もりは変わらない（3行とも印は無い）。
#134 の `38e09ec`（加速の分で制圧したら残りの減りを取った軍の拠点に書かない）は、取った軍の拠点の耐久の値を上限いっぱいから始めるだけで、名札と固定札の耐久の数は端数を切り上げて出すので、制圧の直後は前も上限の数だった。文と欄の幅は同じで、見積もりの一番長い数（120/120）も変わらない。
#56 の `5cfe84a` と #114 の `3558c8c` は、文と欄の幅を変えていない。

`5c89cb4` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`3558c8c` から `5c89cb4` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっていない）。
#182 の `37f97bc`（タッチの配置で、連続撃破の札が使っていない前の節目の大見出しの場所を避けない）は、札を撃破の右に置けるタッチの画面を増やしただけで（Lune の配置の計算の 2092 通りのうち、117 通りから 1502 通り）、札の大きさ・縮める倍率（1 と 0.85 を、読める下限を下回らないところまで上げる）・文字の大きさは同じなので、見積もりは変わらない（`Hud.Gekiha.Renzoku` の英語は KO Streak と3桁の数で約134px で、札の約158px の9割に届かない。札を置けない画面で使う並びの先頭の枠の見積もりも同じ）。
#179 の `20661ef`（残り1の兵力をほかの人の再出撃が予約している間は、兵力0の負けにせず待たせる）は、兵力0の負けの理由（`Result.Reason.HeiryokuZero`）・戦況の再出撃の残りの数（`BattleStatus.Saishutsugeki`・`BattleStatus.Heiryoku`）・再出撃の保護の表示（`Hud.Hogo.*`）の出る場面を変えただけで、文と数の桁は同じなので、印と見積もりは変わらない（`Hud.Hogo.Kaijo` は前からの推定超過）。
#179 の `5c89cb4`、#134 の `9933d4d`、#114 の `4e8fdb4`、#102 の `6801ad3` は、文と欄の幅を変えていない。

`d15ceb2` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`5c89cb4` から `d15ceb2` までに、文字の大きさと欄の幅は変わっていない（`src/client` は、`GekihaHyoji.luau` の注釈の1行と、文字の無い仲間の体力バーの向き（`NakamaTairyokuController.luau`）だけが変わった）。
#102 の `1a93998`（PM判断 2026-10-28 09:45 の1）で足した奪回の動きの理由（hud.md の `Minimap.Shosai.Idou.Dakkai`）は、2行目の「{理由} → {目指す拠点}」（`Minimap.Shosai.Jotai.IdouTo`）に入る語で、英語の Recapturing → Foot of the Pass は 14px で約216px（日本語の奪回 → 峠のふもとは約120px）である。
ほかの動きの理由（再接続・突破など）と同じく、印は2行目の `Minimap.Shosai.Jotai.IdouTo` の行（前からの推定超過。一番長い見込みは Breaking through → Foot of the Pass の約249px）に付け、奪回の行には付けない。
`1a93998` は奪回の行に推定超過の印を付けて印を79か所（推定超過 74）と書いたが、下の「見積もり」の表に行を足しておらず、ほかの動きの理由の行とも数え方が合わなかったので、この照らし直しで78か所に戻し、`Minimap.Shosai.Jotai.IdouTo` の見積もりに奪回を足した（`1a93998` の約220px は、上の決まりで数え直して約216px にした）。
#102 の `76a9e2c`（担当の拠点から離れた防衛の部隊は、担当の拠点へ道に沿って向かう間も迎え撃つ相手を行き先にする）と `9b07db2`（敵軍の単騎の上忍も、攻め先の後方を奪い返されたら撤退する）は、前からある2行目の文（「迎撃 → {相手}」「撤退 → {拠点}」「突破 → {拠点}」）の出る場面を変えただけで、見積もりは変わらない（`Minimap.Shosai.Jotai.Geigeki`・`Minimap.Shosai.Jotai.IdouTo` は前からの推定超過）。
#182 の `faffb2e`（PC の詳細の2段が、使っていない節目の大見出しの定位置を空けない）は、PC の窓で2行目を出す通常の2段の窓を増やした（幅 248〜437 の狭い窓の一部では減らした）だけで、段の大きさ・欄の幅・字の大きさは同じなので、見積もりは変わらない（2行目の印は前から通常の2段の欄で数えている）。
#99 の `db99a36`、#183 の `675fc7d`、#102 の `29d52ed`、#76 の `ff07901`、#182 の `64e1182` は、文と欄の幅を変えていない。

`3987c00` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`d15ceb2` から `3987c00` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっておらず、`TouchLayout.luau` は `587125a` で注釈だけが変わった）。
#102 の `d5ec737`（相手の拠点の中にとどまって攻め続ける部隊の2行目を、向かう間と同じ「{理由} → {拠点}」にする）は、前からある2行目の文（「攻略 → {拠点}」「再接続 → {拠点}」「突破 → {拠点}」）の出る場面を増やし、「待機」の出る場面を減らしただけで、`{riyu}` と `{mokuhyo}` に入る語も向かう間と同じなので、見積もりは変わらない（`Minimap.Shosai.Jotai.IdouTo` は前からの推定超過で、`Minimap.Shosai.Jotai.Taiki` は印が無い）。
#182 の `587125a` は記録と注釈と Lune の件だけで、コードを変えていない。
`587125a` の数え直しで、`faffb2e` から省スペースの2段にする窓が幅 248〜399 にも続くと分かったので、`5c89cb4` と `d15ceb2` を幅 100〜399 でも Lune で比べ、上の `faffb2e` の行と下の「出る場面が変わった文言」を幅 248〜437 に直した（段の大きさ・欄の幅・字の大きさは同じなので、見積もりは変わらない）。
#102 の `b438540` と #99 の `3987c00` は、文と欄の幅を変えていない。

`a3fb2eb` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`3987c00` から `a3fb2eb` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっていない）。
#102 の `e90ec0b`（救援が要る自分の軍の拠点の中にとどまって救援を続ける部隊の2行目を、向かう間と同じ「救援 → {拠点}」にする）は、前からある2行目の文の出る場面を増やし、「待機」の出る場面を減らしただけで、`{riyu}` と `{mokuhyo}` に入る語も向かう間と同じなので、見積もりは変わらない（英語の Relieving → Foot of the Pass は約199px。`Minimap.Shosai.Jotai.IdouTo` は前からの推定超過で、`Minimap.Shosai.Jotai.Taiki` は印が無い）。
#102 の `684223b` と #102 #113 の `a3fb2eb` は、文と欄の幅を変えていない。

`771357b` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`a3fb2eb` から `771357b` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっていない）。
#91 の `48aa102`（歩いて奈落へ落ちた上忍と首領の個体も、消して最後に立っていた位置へ戻し、近くにメンバーがいれば出し直す）は、出し直した個体に前からの決まりで頭上の名札を書くだけで、名札の文と大きさは同じなので、見積もりは変わらない。
#89 の `da70684`、#181 #114 の `c302fd1`、#110 #109 の `efcf7c9`、#100 #106 #107 #117 の `771357b` は、文と欄の幅を変えていない。

`f23885f` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`771357b` から `f23885f` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっていない）。
#181 #114 の `f23885f`（道の障壁を置いている間は、壁が隔てる増援を合流させない）は、壁を回ってから合流するので、単騎の将の段の1行目が「◆ {上忍の名前}の部隊」（`Minimap.Shosai.ButaiName.Jonin`）に替わる時刻が遅れうるだけで、文と大きさは同じなので、見積もりは変わらない（`62fd618` から上忍の部隊名は「◆ {上忍の名前}」で、合流しても1行目の字は替わらない）。
#91 の `be8cad8`（落ちている途中で全員から離れて消した上忍と首領の個体も、奈落の上なら立っていた位置へ戻す）は、近づいたときに前からの決まりで個体と頭上の名札を出し直すだけで、名札の文と大きさは同じなので、見積もりは変わらない。
#89 の `d6e5de1`、#91 #134 の `d54b2bd`、#182 #35 #125 の `a25dfac`、#125 #138 の `1921c3f`、#147 #62 の `8a3be80`、#82 #142 の `3238e39`、#82 #102 の `be06c4c` は、文と欄の幅を変えていない。

`9b64b6f` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`f23885f` から `9b64b6f` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は `SerifuController.luau` だけが変わった）。
#125 の `d34df4b`（戦闘のフェーズを離れたら、戦闘中の台詞の出している1本と順番待ちを捨てて枠を隠す）は、台詞の枠を出す間だけを変え、枠の大きさ・話者の名前の欄・文字の大きさは同じなので、見積もりは変わらない（台詞の枠の話者名には、前から印を付けていない）。
#91 の `9b64b6f`（将の手裏剣打ちと首領の衝撃波を、岩と道の障壁の壁の向こうの相手に当てない）は、当たりの判定だけで文を出さないので、見積もりは変わらない。
#109 #127 の `686e0dc`、#123 #128 #135 #102 の `59048c0`、#119 #94 の `1bd600e` は、文と欄の幅を変えていない。

`3f05891` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`9b64b6f` から `3f05891` までに、文字の大きさと欄の幅は変わっていない（`src/client` は `HikeiSection.luau`・`SelectionController.luau`・`MinimapController.luau`・`MotionController.luau` が変わった）。
#144 #131 の `3f05891` で足したタッチの案内 `Selection.Hikei.HintTouch` と札 `Selection.Hikei.BadgeMineTouch` は、英語の Up to 3 が 14px で約48px（欄の 432px）、Slot 1 が 14px の太字で約42px（札の右上の約127px）、日本語の 3枚まで が約50px、1枚目 が約39px で、どれも9割に届かないので印を付けていない。
キーボードとゲームパッドの形（`Selection.Hikei.Hint`・`Selection.Hikei.BadgeMine`）は文と欄が同じなので、推定超過の印と見積もりは変わらない（`3f05891` の前は、タッチでもキーボードの表記の形を出していた）。
#119 の `6fd1338`（注目がいなくなったときの移り先）と #131 の `4b7494a`（出撃前の画面を閉じた後に届いた拒否を出さない）は、前からある文の出る場面を変えただけで、文と大きさは同じなので、見積もりは変わらない。
#109 の `0f00292`、#151 #134 #181 の `39dd8e7`、#68 #67 #56 の `2c33847`、#91 の `f1f195c` は、文と欄の幅を変えていない。

`84fc2ee` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`3f05891` から `84fc2ee` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は `GekihaHyoji.luau`・`SumiobiHyoji.luau`・`SelectionController.luau` が変わった）。
#182 の `7597980`（戦闘の出撃メンバーの間から外れたら、自分の秘計の墨帯と実発火の帯をすぐ隠す）は、秘計の帯を出す間だけを変え、帯の大きさ・名前の段・説明の欄・文字の大きさは同じなので、見積もりは変わらない。
#151 の `4d6d0f7`（秘計の爆破罠と大火計がデータの兵数を減らした撃破も救援数に数える）は、リザルトの救援数が増えうるだけで、文と欄の幅を変えていない。
#138 #131 の `ce6c008`、#113 #181 の `6c76984`、#134 の `84fc2ee` は、文と欄の幅を変えていない。

`46eabd8` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`84fc2ee` から `46eabd8` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は `HikeiNoticeController.luau`・`GekihaHyoji.luau` が変わった）。
#182 の `195d8c0`（戦闘の出撃メンバーの間から外れたら、拠点制圧の知らせを枠ごとすぐ消す）は、制圧の知らせを出す間だけを変え、枠の幅・見出しと下の文の文字の大きさは同じなので、見積もりは変わらない。
#134 の `5418364`（撤退か突破で動いている部隊と上忍を拠点の攻める軍から除く）と `46eabd8`（取り返した拠点で、元の防衛の部隊を所属の拠点兵へ戻す）は、救援の部隊の2行目・上忍の再出撃の知らせの拠点・守備の部隊名の出る場面を変えただけで、文と欄の幅を変えていない。#16 #139 の `291106c` は `src/` を変えていない。

`edfacce` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`46eabd8` から `edfacce` までに、欄の幅と文字の大きさは変わっていない（`src/client` は `MinimapController.luau` の注釈の1行だけが変わった）。
#119 の `62fd618`（右上の武将情報の上忍の部隊名を「{上忍の名前}の部隊」から上忍の名前だけにする）で、`Minimap.Shosai.ButaiName.Jonin` の文が {jonin} になり、英訳案も {jonin} にした（下の「直した文言」）。
1行目は ◆ Allied Jonin 3 で英語は約122px（前の ◆ Allied Jonin 3's Unit は約169px）、◆ Enemy Jonin 1 で約126px（前は約173px）になり、札が無ければ約184px の1行に収まって 18px で出る見込みになったが、札を出す間の約116px は超えるので、推定超過の印は残る。
日本語は ◆ 味方将3で約69px（前の ◆ 味方将3の部隊は約111px）、◆ 敵将1で約56px（前は約98px）で、札を出す間も 18px で入る見込みである。
部隊を失った上忍の1行目（names.md の `Senjo.NameBango`）と同じ字なので、見積もりも同じになった。
交戦と迎え撃ちの相手（`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.Geigeki`）は、上忍の部隊の相手で英語が Engaged vs Enemy Jonin 1 の約185px（前は約228px）、Intercepting → Enemy Jonin 1 の約202px（前は約245px）、日本語が交戦 vs 敵将1の約90px（前は約132px）、迎撃 → 敵将1の約87px（前は約129px）になった。
英語は上忍の部隊の相手でもまだ約184px の1行を超え、守備の部隊名（Foot of the Pass Garrison で約258px）と増援の印を外した部隊名（約304px と約321px）は変わらないので、どちらも推定超過のままである。
#139 の `700e7d2`（骨の体を操作キャラクターにしたときに、名札と大喝の「動揺」の札を頭の骨に付ける）は、札と名札の文・大きさを変えていない（今の操作キャラクターは R15 の体で、出る場面も変わらない）。#16 #88 の `35cce10` は `Motions.luau` の注釈だけで、文と欄の幅を変えていない。

`99f3d65` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`edfacce` から `99f3d65` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は `MotionController.luau` の行動のモーションの選び方だけが変わった）。
#16 #139 の `aacdf35`（行動のモーションの ID を R15 の体と骨の体で分けて選ぶ）は、流すモーションの選び方だけで、文を出さない（今の ID はどれも 0 で、見た目も変わらない）。
#137 #56 #117 の `99f3d65`（倒れた体で、倒れる前に受けておいた先行入力の行動とガードへ戻る続きを始めない）は、倒れた体の行動だけを変え、文と欄の幅を変えていない。
#78 #109 の `83dea12`、#117 #179 の `674596b`、#142 の `58c8217`、#117 #139 の `0e7f612` は、窓口の文と警告の文だけを変え、画面の文と欄の幅を変えていない。

`1e764bc` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`99f3d65` から `1e764bc` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は `NafudaZurashiController.luau`・`NakamaTairyokuController.luau` が頭を `Appearance.headOf` で引くようになっただけ）。
#139 #141 #16 の `c87b3ba`（刃を、型紙から組んだ骨の体で出す）から、刃で出ている人の頭上の名札と大喝の「動揺」の札は頭の骨に付くが、名札の 160px・18px と札の 80×28 の `TextScaled` は同じなので、見積もりは変わらない（下の「出る場面が変わった文言」）。
#139 #16 #67 #120 の `68df85a`（刃の骨の体の手裏剣セットと火遁のモーションの ID）は流すモーションだけで、文を出さない。#139 #16 の `0e6fdf9` は `Motions.luau` の注釈だけで、文と欄の幅を変えていない。

`f7226f7` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`1e764bc` から `f7226f7` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、`MotionController.luau` の倒れたときのダウンのモーション、`EventSceneController.luau` の骨の体の役者の待機と歩きのモーション、`NafudaZurashiController.luau`・`NakamaTairyokuController.luau` の頭の位置の求め方だけが変わった）。
#139 #87 #126 の `72f87df`（イベントシーンの刃の役者を骨の体で演じる）、#139 の `3a5b69e`（倒れた骨の体をダウンの仰向けの姿にする）、#139 #183 #119 の `299d52c`（名札のずらしと仲間の体力バーが、骨の体の頭を今のモーションの位置で求める）は、刃の頭上の名札の付く体と位置と、ずらしを決める位置だけを変え、名札の 160px・18px は同じなので、見積もりは変わらない（下の「出る場面が変わった文言」）。
#139 #137 の `f7226f7`（奈落へ落ちた骨の体を倒れたことにする）は、「力尽きた」（`Result.Reason.SoloShibo`）・「兵力が尽きた」（`Result.Reason.HeiryokuZero`）・戦況の再出撃の残り・再出撃の保護の表示（`Hud.Hogo.*`）の出る場面を増やしただけで、文と欄の幅は同じなので、印と見積もりは変わらない（`Hud.Hogo.Kaijo` は前からの推定超過）。
#139 の `df9b34c`、#139 #16 #67 #120 #141 #88 の `d5e4c59`、#117 の `7cb7060`、#137 #56 #117 #139 の `2c4f99f` は、文と欄の幅を変えていない。

`72f24fb` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`f7226f7` から `72f24fb` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、`NakamaTairyokuController.luau` の文字の無い仲間の体力バーをカメラの側へ寄せる量の書き方と、`InputController.luau` の注釈だけが変わった）。
#183 #139 の `4cf4faf`（仲間の頭上の体力バーの寄せを、頭の向きに直して書く）は、文字の無いバーの位置だけを変え、名札の位置とずらしと 160px・18px は同じなので、見積もりは変わらない。
#137 #56 の `72f24fb`（地上の先行入力のチャージ攻撃を、押しっぱなしの通常攻撃の送り直しで上書きしない）は、文と欄の幅を変えていない。

`f8b301a` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`72f24fb` から `f8b301a` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、足した `KaradaIdoController.luau`（自分の骨の体の水平の速さを寄せる）と、それを始める `init.client.luau` の2行だけが変わった）。
#139 #56 の `f4e1f4f`（骨の体の歩きの加速と止まり方を R15 の体にそろえる）は、刃の体の動きだけを変え、頭上の名札は前と同じく頭の骨に付いて体と一緒に動くので、名札の 160px・18px と見積もりは変わらない。
#47 #139 の `8cce92f`（刃の右手に武器の手裏剣のモデルを付けない）と #49 #139 の `f8b301a`（手裏剣セットの通常攻撃3段目の投げた手裏剣を、武器の手裏剣のモデルで見せる）は、モデルの見た目だけで文字を出さず、出撃前の画面の武器の名前（names.md の `Buki.Shuriken.Name`）の文と欄も同じなので、印と見積もりは変わらない。
#183 #139 の `2bfc211` は `Appearance.luau` の注釈だけで、文と欄の幅を変えていない。

`f82e21f` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`f8b301a` から `f82e21f` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっていない）。
#49 #139 の `d09ed2e`（手裏剣セットの5段目・チャージ攻撃 C5・C6 の投げた手裏剣も、武器の手裏剣のモデルで見せる）は、モデルの見た目だけで文字を出さないので、印と見積もりは変わらない。
#49 #139 の `6384acf`（手裏剣セットの1段目・3段目・5段目のモーションの区間の頭を詰める）と `f82e21f`（`Motions.luau` の注釈の1行）は、流すモーションの区間と注釈だけで、文と欄の幅を変えていない。

`565ad16` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`f82e21f` から `565ad16` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、足した `NageShurikenController.luau`（投げた手裏剣を自分の画面で飛ばす）と `KisekiController.luau`（斬る・蹴る技の手足の先に軌跡を引く）、それを始める `init.client.luau` の7行、`MotionController.luau` の判定の時刻と重ねて移る秒の渡し方だけが変わった）。
#49 #139 の `81164a0`（投げた手裏剣をクライアントで描く）と `1d8f4a1`（斬る・蹴る技の軌跡、C4 の煙、C6 の締めの衝撃の輪、命中の火花）は、武器のモデルの写しと部品（`Part`・`Trail`）の見た目だけで文字を出さないので、印と見積もりは変わらない。
#49 #139 の `27a388f`（判定の時刻の読み取りの `KogekiYotei.luau`）、`9fc42ab`・`102bafb`（刃の12項目のモーションを判定の時刻で区切った折れ線で流す）、`de4b985`（`Config.luau`・`Vfx.luau` の注釈）は、時刻の読み取りと流すモーションの速さと注釈だけで、文と欄の幅を変えていない。

`4d0e7ac` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`565ad16` から `4d0e7ac` までに、今ある文の文字の大きさと欄の幅は変わっていない（`src/client` は、`TitleController.luau`（はじめるの下にクレジットの行を足した）、足した `KankiKanri.luau`（祝賀・良報の歓声を鳴らす）、`HokokuOtoKanri.luau`（良報の音を歓声に替える）、`KisekiController.luau`（手足の先の光と振り抜きの弧と、軌跡を引かない体の判断）だけが変わった）。
#138 の `26e757b` で足したタイトル画面のクレジット（title-lobby.md の `Title.Credit`）は、はじめるの下の、中身の幅いっぱいの 18px（`Ui.TextSize.Body`）の行で、折り返して高さが伸びる部品（`TextWrapped` と `AutomaticSize` の Y。行の数の上限は無い）である。
英語の Sound effects: OtoLogic (CC BY 4.0) / Partially edited は約463px で、中身の幅（大きい画面と 667×375 は上限の 600px、一番狭い 560×320 は 544px）の約77%・約85%、日本語は約365px で約61%・約67% なので、どれも1行に収まって9割に届かず、印を付けていない。
クレジットの行と行の間隔の分だけタイトル画面の中身が高くなるので、高さの足りない小さい画面では `Ui.fitHeight` で中身を縮める倍率が下がりうる（下限は `MIN_SCALE` の約0.85）が、中身をまとめて同じ倍率で縮めるので、欄の幅に対する割合と印は変わらない。
#13 #24 の `85cb383`・`19a92e3`（顔を NINJAMCP の公式原画1枚にする）は顔の画像だけを替え、顔の枠を出すキャラクター（刃・酉花・石舟斎・金鬼・ハヤテ）と画像の大きさ（512×512）は同じなので、会話窓・戦闘中の台詞・出撃前の札・墨帯のカットインの文の欄と見積もりは変わらない。
#138 の `dd7f3c8`（ダウンの音の鳴らし始め）・`e0bc177`（歓声の素材の登録）、#99 の `2854c3a`・`4bf0495`・`bece188`（上忍と首領ののけぞりの窓）、#49 #139 の `9f826d0`・`6ccf2d4`（軌跡を引かない体の仮の板と、振り抜きの弧と手元の光）は、音と体の動きと部品（`Part`・`Beam`）の見た目だけで、文と欄の幅を変えていない（`e0bc177` からクレジットがいつも出るが、見積もりは上の `26e757b` の行のまま）。

`8e87a00` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`4d0e7ac` から `8e87a00` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、`KisekiController.luau`（振り抜きの弧・手元の光・手足の軌跡の派手な見た目）と `NageShurikenController.luau`（投げた手裏剣の残光）だけが変わった）。
#86 の `4144d53`（拠点の範囲の軍の色の板を薄くする）は、文字の無い板（`Part`）の厚み・浮かせる高さ・透明度だけを変え、板を出している間だけ拠点の名札と固定札を出す決まり（hud.md の「拠点と秘計の地点の名札」）は同じなので、名札と固定札の印と見積もりは変わらない。
#49 #139 の `ac4ff88`（命中の火花・締めの一閃・C4 の煙玉・C6 の締めの衝撃・投げた手裏剣の残光の派手な版）と `b89cf9c`（斬る・蹴る技の振り抜きの弧・手元の光・手足の軌跡の派手な版）は、部品（`Part`・`Attachment`・`Beam`・`Trail`）の見た目だけで文字を出さないので、印と見積もりは変わらない（`b89cf9c` で足した窓口 `SetKisekiHade` の返す文は画面に出ない）。

`c07f555` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`8e87a00` から `c07f555` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、`GekihaHyoji.luau`（撃破数の節目の音を歓声に頼む）、`KankiKanri.luau`（1つの場面の歓声だけを止める）、`KisekiController.luau`（ガードカウンターの受けの集中光と返しの弧）と、`MotionController.luau` の注釈だけが変わった）。
#182 #138 の `e201512`（撃破数の節目の音を短い歓声にする）は音だけで、節目の墨帯の大見出しと連続撃破の札・並びの枠に出す節目の文（hud.md の `Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`）と、タイトル画面のクレジット（title-lobby.md の `Title.Credit`）の文と出す決まりは同じなので、印と見積もりは変わらない。
#56 #49 #139 の `5aa1882`（ガードカウンターの受けの集中光・返しの弧・締めの火花）・`0eb1a34`（ガードカウンター専用のモーション）・`c07f555`（返しの弧と受けの集中光をモーションに合わせる）は、部品（`Part`・`Attachment`・`Beam`・`Trail`）の見た目とモーションだけで文字を出さないので、印と見積もりは変わらない。

`5a8585e` までの差分を照らしても、印は78か所のままである（推定超過 73、ぎりぎり 5。日本語の推定超過は20か所）。
`c07f555` から `5a8585e` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、足した `KaradaDownController.luau`（骨の体の生きたままのダウンと起き上がりの間だけ腰の骨を直す）と、それを始める `init.client.luau` の3行だけが変わった）。
#139 の `ac2f61d`（骨の体の生きたままのダウンの寝姿を地面に埋めない）は骨の姿だけで、文字を出さない。頭の骨に付けた刃の頭上の名札（names.md の `Character.*.Name`）と大喝の「動揺」の札（hud.md の `Senjo.Doyo`）は、ダウンと起き上がりの間だけ頭の骨と一緒に少し上へ動くが（コードから読んだことで、画面では確かめていない）、名札の 160px・18px と札の 80×28 の `TextScaled` は同じなので、印と見積もりは変わらない。
#56 の `0cbe8cd`・`aeb3ee0`（受けの集中光の高さと大きさ）、#49 #139 の `81b26d5`（C4 の煙玉と締めの火花の重なりを抑える）、#56 #49 の `521d68e`（刀セットの技に手足を動かすモーションが入ったときも仮の板を出す）は、部品（`Part`）の値と、仮の板を出すか軌跡を引くかの分かれ道だけで文字を出さないので、印と見積もりは変わらない（`81b26d5` で足した窓口 `SetKemuriChosei` の返す文は画面に出ない）。

`3d84eac` までの差分を照らして、印は79か所になった（78 + 1 = 79。推定超過 74、ぎりぎり 5。日本語の推定超過は20か所のまま）。
`5a8585e` から `3d84eac` までに、画面に出る文は変わっていないが、タブレットのタッチの秘計の枚の大きさと、名前と「済」の文字の大きさが変わった（`src/client` は、`c262d73` の `GuardCameraController.luau` と、`3d84eac` の `TouchControlsController.luau`・`MinimapController.luau`・`Ui.luau` が変わった）。
#119 の `3d84eac`（タブレットでもミニマップの下の武将の詳細の2段を出さず、左上の秘計の枚を小さくする）から、タブレット（タッチの端末で、安全な範囲の短い辺が 480 以上。`SmallScreen.isTablet`）の秘計の枚は、通常の枚に倍率を掛けた大きさより小さくなる画面（倍率が 88/140（約0.629）より大きい画面）で、実際の画面のピクセルの 88×56px の小さい枚になる（`Config.luau` の TouchControls 節の TabletHikeiWidth・TabletHikeiHeight。倍率を掛けない）。
小さい枚の名前の欄は、左右の余白（`HudKankaku.luau` の FudaYoko の 8px）を除いた幅 72px・高さ 24px で、名前は 20px の太字（`HikeiMai.CHIISAI_NAME_SIZE`）になり、「済」の札は 14px の太字で幅 26px（文字の大きさ＋12px。`HikeiMai.touchNakamiOf`）になる。
名前は今までどおり、枠の幅に合わせて縮めず、折り返さない。
上の決まりで数えると、日本語の名前は3字で 60px で欄の約83% に収まり、「済」は 14px で札に収まる。
英語の名前は、Taunt（約60px。欄の約84%）のほかの7つが 72px の欄を超える（hikei-tokugi.md の `Hikei.*.Name`）。
前から推定超過の6つ（Rockfall・Great Fire・Granary・Blast Trap・Demon Form・War Cry）は、タッチの秘計のボタン（124px・32px）の見積もりを 20/32 倍して、約84px・約109px・約84px・約109px・約120px・約81px である（`8386c6d` の HUD の枚と同じ数え方）。
Ambush は前の表に見積もりが無かったので上の決まりで数え、20px の太字で約80px（欄の約110%）になり、`Hikei.Fukuhei.Name` に推定超過の印を付けた。
同じ決まりでは、タッチの秘計のボタン（124px・32px）でも Ambush は約127px で欄を約3px 超える（前の表では印を付けていなかった。HUD の枚の2段の名前の欄 96px・18px では約72px で収まる）。
「済」の英語の Used は 14px の太字で約38px で、26px の札を超える（`Hud.HikeiSumi` は前から推定超過）。
倍率が 88/140（約0.629）以下のタブレット（480×854 など）とスマホの小さい画面の枚は、今までの 140×96px（設計の大きさ）と 32px の名前のままである。
同じ commit から、タブレットではミニマップの詳細の2段を出さないが、PC の窓では今までどおり同じ欄で出すので、詳細の行（`Minimap.Shosai.*` と、1行目に入る names.md の `Senjo.*`）の印は残す。
タブレットの中にいる拠点の固定札は、置き場所が替わる画面があるが形と大きさは変わらず、秘計の知らせの並びはどの画面でも狭まらない（広がる画面がある）ので、`KoteiFuda.*`・`HikeiNotice.*` などの印と見積もりは変わらない（下の「出る場面が変わった文言」）。
#56 の `c262d73`（スマホとタブレットでガードを始めたときにカメラをキャラクターの正面へ回す）はカメラの向きだけで文字を出さないので、印と見積もりは変わらない（`c262d73` と `3d84eac` で足した窓口 `SetCameraMode`・`SetTablet` の返す文は画面に出ない）。
`3d84eac` から `d070362` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#56 の `31d8c0e` の `GuardCameraController.luau` の注釈だけが変わった）。#119 の `d070362` は `TouchLayout.hikeiChiisaiOf` の注釈の境目を実際の値（88/140 ≈ 0.629。前の注釈は0.63）に直しただけで、小さい枚にする画面は変わらないので、印と見積もりは変わらない。
`d070362` から `c6d4984` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#119 の `f07b25e`・`2eb322a` の `TouchControlsController.luau` と、#139 の `87f7b88` の `KaradaDownController.luau` だけが変わった）。#119 の `f07b25e`（キーボードをつないだタブレットもタブレットとみなす）から、タブレットの判断のタッチの端末に、この遊びの間にキーボードの無いタッチの端末だった端末と、Roblox が画面の物理的な大きさを Small と分類したタッチの端末も入る（`TouchControls.isTabletDevice`）。そうした端末でも詳細の2段を出さず、タッチで遊んで操作ボタンを出す間は、秘計の枚を 88×56px の小さい枚にし、タッチの配置の固定札をタブレットと同じ所に置く。画面の大きさごとの形は `3d84eac` のタブレットと同じなので、印と見積もりは変わらない（`2eb322a` は、窓口 `SetDeviceGiji` の模擬をやめたときに実機の記録を消さないようにしただけ。下の「出る場面が変わった文言」）。#139 の `87f7b88` は倒れた刃の骨の体の高さと寝姿だけで、名札の文と大きさは変えていないので、印と見積もりは変わらない。
`c6d4984` から `48dd1c4` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#139 の `7ae50a2` の `KaradaDownController.luau` と、#49 の `9c26ecf`・`2678865`・`d3d914f`・`48dd1c4` の `HibanaController.luau`（`9c26ecf` で足した）と、`9c26ecf`・`d3d914f` の `init.client.luau` だけが変わった）。#139 の `7ae50a2` は、窓の最小化や画面のロックで描いていない間に倒れた刃の骨の体が、描き始めに HipHeight だけ地面に沈むのを直しただけで、名札の文と大きさは変えていないので、印と見積もりは変わらない（下の「出る場面が変わった文言」）。#49 の `9c26ecf`・`2678865`・`d3d914f`・`48dd1c4` の命中の見た目（`d3d914f` から、命中の筋と一閃を出さず、光と波紋の輪にする。`48dd1c4` で輪の中を出始めに一瞬光らせる）は文字の無い部品だけで（波紋の `BillboardGui` も、丸い `Frame` の背景と縁の `UIStroke` だけで文字を持たない）、#86 の `c333fbd`・`22a00a7` の拠点の範囲の軍の色の板も文字の無い `Part` の高さと厚みだけで、拠点の名札は板と別の見えないパーツに付くので、印と見積もりは変わらない。#144 の `9b09189` は奥義ゲージの値を戻すだけ、#179 の `5fb338c` は窓口の返す文だけである。
`48dd1c4` から `ecc340b` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#49 の `ecc340b` の `HibanaController.luau` だけが変わった）。#49 の `ecc340b` は、カメラから見てプレイヤー（カメラの `Focus`）より手前の命中の波紋の輪を、プレイヤーの所に出したときの画面の大きさまで縮める（`HibanaHade.hamonChikaOf`）だけで、波紋の `BillboardGui` は丸い `Frame` の背景と縁の `UIStroke` だけで文字を持たないので、印と見積もりは変わらない。#49 の `c834c8f`（締めの強い当たりを同じ技の1回の締めで1つにまとめる）はサーバーの光と波紋の種類の選び方だけ、#142 の `19f840d` は窓口 `SetCharacter` の説明と返す文だけである。
`ecc340b` から `f4c5937` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#49 の `7119765` の `HibanaController.luau` だけが変わった）。#49 の `7119765` は、上忍・首領の踏ん張りの黄色い×（交差した2枚の板の `Part`）を、琥珀の芯の光（`Part`）と受け止めの波紋に替えただけで、波紋は命中の波紋と同じ `BillboardGui`（丸い `Frame` の背景と縁の `UIStroke` だけで文字を持たない）で描くので、印と見積もりは変わらない。#143 の `0e61498` から、組めた型紙の骨の体で出す上忍と首領の個体は頭上の名札（names.md の `Senjo.*`）を頭の骨に付けるが、文・名札の大きさ（160px・18px の太字）・下の体力バーは同じなので、印と見積もりは変わらない（`2cacd0c` の前は上忍と首領のキャラクターに型紙が無く、窓口 `SetKaradaDaiyaku` の代役のときだけ。下の「出る場面が変わった文言」）。#142 の `406b44b` の骨の体の下忍は、前と同じく頭上の表示を出さない。#142 の `c9931a3` と #141 の `531e640`・`f4c5937` は、窓口 `SetKaradaDaiyaku` の説明と返す文だけである。
`f4c5937` から `762facf` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は変わっていない）。#143 の `3966df3` から、骨の体で出す上忍と首領の個体は被弾の反応の間、骨の体の下忍と同じ刃の骨の体の写し（のけぞりと起き上がり）を流すので、頭の骨に付けた頭上の名札（names.md の `Senjo.*`）はモーションの頭の骨と一緒に動くが、文・名札の大きさ（160px・18px の太字）・下の体力バーは同じなので、印と見積もりは変わらない（`2cacd0c` の前は上忍と首領のキャラクターに型紙が無く、窓口 `SetKaradaDaiyaku` の代役のときだけ。下の「出る場面が変わった文言」）。#142 の `76c67d3` の骨の体の下忍は、攻撃と被弾の反応のモーションを流すようになったが、前と同じく頭上の表示を出さない。#141 の `32e4dc6` は、イベントシーンの役者の雛形を、代役をたどらずに自分の型紙の骨の体か仮の見た目（R15）で作るだけで、役者の名札（names.md の `Character.*.Name`）の文と大きさは同じである。
`762facf` から `0f20fd5` までに、画面に出る文・文字の大きさ・欄の幅は変わっていない（`src/client` は、#141 の `d822f32` の `KisekiController.luau`・`NageShurikenController.luau` と、#141 #142 の `0f20fd5` の `EventSceneController.luau` だけが変わった）。#141 の `d822f32` から、酉花の札の武器の名前は `Buki.names` の `DokuShuriken` の行から引くが、文は同じ「手裏剣」で、英訳案も `Buki.Shuriken.Name` と同じ Shuriken なので、札の詳細の見積もりは変わらない（`Ougi.PoisonShuriken.Name` の印はそのまま。足した `Buki.DokuShuriken.Name` の行に印は付けていない）。#141 #142 #143 の `2cacd0c`（型紙8つ）から、酉花・石舟斎・金鬼で出ている人と味方首領 ハヤテの個体と、それらの役者は骨の体で出て、頭上の名札と「動揺」の札は頭の骨に付くが、名札の 160px・18px と札の 80×28 の `TextScaled` は同じなので、印と見積もりは変わらない（下の「出る場面が変わった文言」）。#142 の `6e03256` の下忍の忍者刀は文字の無いモデルで、`Buki.names` の「忍者刀」は画面に出ない（上の「範囲」）。

79か所はどれも推定で、実画面で測った印（実測）は0か所である。

PM判断（2026-10-22 13:45）で、新しく増えた幅課題に短い訳と最大2行の案を比べた（下の「狭まる幅の短い訳と2行の案」と「固定札の英語の優先順」）。
比べた仮案は文書の上の案で、英訳案の列と印は変えていない（比べた `8ad28c1` の時点の80か所のまま）。
対処案の見込みは、`KoteiFuda.CompactDetail` だけが折り返しなどから短い訳に替わった（下の「対処案」）。

名札の2行目は、内側の幅 約154px・高さ 18px の欄に、14px から 12px まで縮めて収める。
仮採用の短い案で軍の Forces を省いた拠点の2行目は、孤立していなければ 12px で約138〜142px で、約13px に縮めて収まる。
`d05558b` からの伊賀1系の敵軍の拠点の 120/120 は、孤立していなくても 12px で約157px で、わずかに超える見込みである。
`dafcd92` からは味方軍の本陣も 120/120 で、Allied Durability 120/120 は孤立していなければ 12px で約154px で、内側の幅とほぼ同じである（推定）。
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
落石地点の説明は、`80a30e3` で日本語が替わって短い案をやめ、PM判断（2026-10-24 17:45）で採った短い訳の Cuts enemy supply が 14px で約137px で縮めずに収まる見込みである（推定）。
仮採用の前の英訳案では、名札の2行目の4行とも 12px で収まらなかった（約215〜244px）。
前の英訳案のまま数えていたら、印は45か所（41 + 4）になっていた。
日本語の2行目は、14px で約155〜170px で、内側の幅（約154px）をわずかに超え、約12.7px までの縮めで収まる（hud.md の `Label.Kyoten.Detail.*`・`Label.Rakuseki.Detail`。`dafcd92` の本陣の 120/120 と `80a30e3` の落石地点の文の前は、約138〜154px で縮めずに収まった）。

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
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Fukuhei.Name` | 推定超過 |  | 6 | `3d84eac` からのタブレットの小さい枚の名前の欄 72px・20px の太字、英語は約80px（`3d84eac` の照らし直しで上の決まりで数えた。前は見積もりが無かった）。タッチの秘計のボタン 124px・32px でも約127px で約3px 超える。HUD の秘計の枚は2段の名前の欄 96px・18px で約72px で収まる見込み。日本語は2字で 40px |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Fukuhei.Description` | 推定超過 |  | 95（`86f8b64` の前は104） | 説明の枠 約192×50px・14px で3行まで、英語は4〜5行（`86f8b64` で `{seconds}` を外す前の104字は5行）。`4b32085` から墨帯には出さない（墨帯は `Hikei.Fukuhei.Tanbun`。`8688a48` から `4b32085` の前までの墨帯では、英語はタッチの配置の 2326 通り・日本語は 772 通りで末尾が切れる見込みで、日本語も墨帯の推定超過にしていた） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Fukuhei.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 54（`86f8b64` の前は63） | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、`86f8b64` で `{seconds}` を外した英訳案は、1280×720 で 17px で入る（約76%。前は約88%）が、タッチの配置 8177 通りのうち 373 通り（前は 648 通り）で末尾が切れ、667×375 で約120%（前は約140%）。日本語（19字。前は23字）はタッチの配置の3通り（740×470・760×470・760×480。前は 37 通り）で切れる見込み（Studio に近い見積もりと描画に合わせた見積もりでは切れない）。PC の窓（4368 通り）では英語も日本語も切れない |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Rakuseki.Name` | 推定超過 |  | 8 | タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約134px。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約76px で収まる見込み（前の 96px・24px では約101px）。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約84px（ボタンの見積もりの 20/32 倍） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Rakuseki.Description` | 推定超過 |  | 121 | 説明の枠 約192×50px・14px で3行まで、英語は5行（`887fc28` の前の79字は4行）、日本語は約507px で3行ちょうど。`4b32085` から墨帯には出さない（墨帯は `Hikei.Rakuseki.Tanbun`。前の墨帯では、英語は 1280×720 でも末尾が切れ、日本語もタッチの配置の 877 通りで切れる見込みだった） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Rakuseki.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 58（`80a30e3` の前は67） | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、`80a30e3` の英訳案（Block the road and cut enemy supply …）は、1280×720 で英語は 17px で入る（約82%）が、タッチの配置の 503 通りで末尾が切れ、667×375 で約130%（PC の窓では切れない）。日本語（`80a30e3` から21字）はタッチの配置の 12 通りで切れる見込み（Studio に近い見積もりと描画に合わせた見積もりでは切れない）。`80a30e3` の前は、英語（the enemy supply line）は約93%で PC の窓の 96 通りとタッチの配置の 772 通りで切れ、667×375 で約148%、日本語（兵站線の22字）はタッチの配置の 26 通りで切れる見込みだった。末尾の一本道の秒数は日本語では切れない見込み |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikakei.Name` | 推定超過 |  | 10 | HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px（前は 96px・24px）、タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約99px（前は約132px）と約175px。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約109px（ボタンの見積もりの 20/32 倍） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikakei.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 55 | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、1280×720 で英語は 17px（約76%）、タッチの配置の 382 通りで末尾が切れ、667×375 で約121%。日本語（21字）はタッチの配置の 21 通りで切れる見込み（Studio に近い見積もりでは切れない） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Hyoroko.Name` | 推定超過 |  | 7 | タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約134px。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約75px で収まる見込み（前の 96px・24px では約100px）。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約84px（ボタンの見積もりの 20/32 倍） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Hyoroko.Description` | 推定超過 |  | 86 | 説明の枠 約192×50px・14px で3行まで、英語は4行。`4b32085` から墨帯には出さない（墨帯は `Hikei.Hyoroko.Tanbun`。前の墨帯では、英語は PC の窓の 523 通り・タッチの配置の 1345 通り、日本語はタッチの配置の 331 通りで切れる見込みだった） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Hyoroko.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 64 | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、1280×720 で英語は 17px（約85%）、タッチの配置の 594 通りで末尾が切れ、667×375 で約136%。日本語（27字で一番長い）はタッチの配置の 272 通りで切れ、667×375 でも約114%（Studio に近い見積もりでは 560×250 などの4通り、`a889db1` の描画に合わせた見積もりでは 560×240 などの 12 通り。Studio でも 560×240 で欄を超えた） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Bakuhawana.Name` | 推定超過 |  | 10 | HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px（前は 96px・24px）、タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約99px（前は約132px）と約175px。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約109px（ボタンの見積もりの 20/32 倍） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Bakuhawana.Description` | 推定超過 | 推定超過（4行） | 117 | 説明の枠 約192×50px・14px で3行まで、英語は5行、日本語でも4行。`4b32085` から墨帯には出さない（墨帯は `Hikei.Bakuhawana.Tanbun`。前の墨帯では、英語は 1280×720 でも末尾が切れ、日本語もタッチの配置の 1277 通りで切れる見込みだった） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Bakuhawana.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 61（1/3 を入れて） | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、1280×720 で英語は 17px（約84%）、タッチの配置の 582 通りで末尾が切れ、667×375 で約134%。日本語（23字）はタッチの配置の 45 通りで切れる見込み（Studio に近い見積もりでは切れない） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Chohatsu.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 40 | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、1280×720 と 667×375（約91%）は英語も入るが、560×320 など狭いタッチの配置の 31 通りで末尾が切れる。日本語（19字）はタッチの配置の1通りで切れる見込み（Studio に近い見積もりでは切れない） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Kishinka.Name` | 推定超過 |  | 10 | HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px（前は 96px・24px）、タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約108px（前は約144px）と約192px。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約120px（ボタンの見積もりの 20/32 倍） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Kishinka.Description` | ぎりぎり |  | 60 | 説明の枠 約192×50px・14px で3行まで、英語は3行ちょうど（`8688a48` の前と同じ）。`4b32085` から墨帯には出さない（墨帯は `Hikei.Kishinka.Tanbun`。`8688a48` から `4b32085` の前までは、墨帯のタッチの配置で英語は 558 通り・日本語は 129 通りで切れる見込みで、推定超過にしていた） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Kishinka.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 53 | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、1280×720 で英語は 17px（約74%）、タッチの配置の 323 通りで末尾が切れ、667×375 で約117%。日本語（20字）はタッチの配置の3通りで切れる見込み（Studio に近い見積もりでは切れない） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikatsu.Name` | 推定超過 |  | 7 | タッチの秘計のボタン 124px・32px（`624e5ac` で 128px から狭めた）、英語は約129px で、タッチの欄を約5px 超える（前の 128px の欄ではぎりぎり）。HUD の秘計の枚は `8386c6d` から2段の名前の欄 96px・18px で約72px で収まる見込み（前の 96px・24px では約96px でぎりぎり）。`3d84eac` からのタブレットの小さい枚は名前の欄 72px・20px の太字で約81px（ボタンの見積もりの 20/32 倍） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikatsu.Description` | 推定超過 |  | 75 | 説明の枠 約192×50px・14px で3行まで、英語は4行（enhancement にしても4行）。`4b32085` から墨帯には出さない（墨帯は `Hikei.Daikatsu.Tanbun`。前の墨帯では、英語は PC の窓の 524 通り・タッチの配置の 1352 通り、日本語はタッチの配置の 177 通りで切れる見込みだった） |  |
| [hikei-tokugi.md](hikei-tokugi.md) | `Hikei.Daikatsu.Tanbun` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 65 | 墨帯の説明（1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る。欄は帯の長さの 93% から 336px を除いた幅で、1280×720 で約641px。`4b32085`）、1280×720 で英語は 17px で入る（約96%）が、PC の窓の 192 通りとタッチの配置の 878 通りで末尾が切れ、667×375 で約154%。日本語（21字）はタッチの配置の 12 通りで切れる見込み（Studio に近い見積もりでは切れない） |  |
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
| [hud.md](hud.md) | `Hud.HikeiSumi` | 推定超過 |  | 4 | タッチの秘計のボタンの「済」の札（`57790bb`）、幅は文字の大きさ＋12px・太字（縮めない画面は 18px で 30px、667×317 は 25px で 37px、560×240 は 32px で 44px。設計の大きさ）、英語は約48px・約67px・約86px（`3d84eac` からのタブレットの小さい枚（88×56px）の札は 14px で 26px（実際の画面のピクセル）で、英語は約38px）、日本語は1字で文字の大きさちょうど。PC のキーの札（`8386c6d`）は入力の表記と「済」の広いほうの幅で、14px で約35px の Used でも札が広がって入る |  |
| [hud.md](hud.md) | `Sumiobi.In` | 推定超過 |  | 9 | 墨帯の秘計の帯の朱の印 40×56px・17px の太字で縮めない（`8688a48`。見本のピクセル）、英語の Stratagem は横書きで約84px で幅を超え、90度回しても高さ 56px を超える、日本語は1字 17px で幅に、2字で約36px で高さに収まる |  |
| [hud.md](hud.md) | `HikeiHakka.Mei.Kishu` | 推定超過 |  | 15 | 実発火の帯の名前の段（印 40px・間 16px・大きい文字 76px の太字・間 16px・札 13px の太字。縮めず、末尾も切らない。`f842cd1`）、英語は Surprise Attack と Ambush の札で約747px で、1280×720 でも帯の右端（1050px）を越え、PC の窓 4368 通りのうち 2374 通り・タッチの配置 8177 通りのうち 2223 通りで越える。日本語は奇襲開始と伏兵の札で約421px で越えない |  |
| [hud.md](hud.md) | `HikeiHakka.Mei.Bakuhatsu` | 推定超過 |  | 14 | 同じ段、英語は Trap Detonated と Blast Trap の札で約766px で、1280×720 でも越え、PC の窓の 2440 通り・タッチの配置の 2304 通りで越える。日本語は罠が炸裂と爆破罠の札で約434px |  |
| [hud.md](hud.md) | `HikeiHakka.Setsumei.Kishu` | 推定超過 |  | 35 | 実発火の帯の説明（墨帯の説明と同じく1行・17px の太字から画面で 12px まで縮め、入らなければ末尾を切る）、英語はタッチの配置の4通りで末尾が切れる（667×375 は約82%）。日本語はどの画面にも入る |  |
| [hud.md](hud.md) | `HikeiHakka.Setsumei.Bakuhatsu` | 推定超過 | 推定超過（墨帯の狭いタッチの画面だけ） | 34＋名前 | 同じ説明、英語は Foot of the Pass でタッチの配置の 232 通りで切れる（667×375 で約112%）。日本語は峠のふもとでタッチの配置の 10 通りで切れる見込み（Studio に近い見積もりと描画に合わせた見積もりでは切れない） |  |
| [hud.md](hud.md) | `HikeiHakka.Setsumei.BakuhatsuNoName` | 推定超過 |  | 42 | 同じ説明、英語はタッチの配置の 45 通りで切れる（560×320 で約106%）。日本語はどの画面にも入る |  |
| [hud.md](hud.md) | `BattleStatus.Shiki.Mikatagun` | 推定超過（1段案の間だけ） |  | 13 | 1段案（窓口の `SetJokyoIchidan on`）の間だけ、名前の欄は長いほうの日本語の名前の幅ちょうどで、PC は 84px・14px の太字、英語は約93px（約1.11倍）。倍率で縮む画面も同じ比で超える（倍率 0.5 は 24px で欄 144 に約160。設計の大きさ）。既定（切）の2段の形は2段目の欄（PC で 204px）で選ぶので収まる、日本語は欄の幅ちょうど |  |
| [hud.md](hud.md) | `BattleStatus.Shiki.Tekigun` | 推定超過（1段案の間だけ） |  | 12 | 同じ欄（PC は 84px・14px の太字）、英語は約98px（約1.16倍。倍率 0.5 は 24px で欄 144 に約168）、日本語は約70px |  |
| [hud.md](hud.md) | `BattleStatus.ShikiMid.Mikatagun` | 推定超過（1段案の間だけ） |  | 13 | 1段案で「味方の士気」を選ぶ画面（倍率 0.38〜0.42。560x240 は 32px で欄 160、画面で約60px）、英語は約213（画面で約80px）、日本語は欄の幅ちょうど |  |
| [hud.md](hud.md) | `BattleStatus.ShikiMid.Tekigun` | 推定超過（1段案の間だけ） |  | 12 | 同じ欄（560x240 は 32px で欄 160）、英語は約224（画面で約84px）、日本語は約128 |  |
| [hud.md](hud.md) | `Minimap.Shosai.ButaiName.Jonin` | 推定超過 |  | 2＋名前（「◆ 」を含む。`62fd618` の前は 's Unit を含めて 9＋名前） | 部隊名 約184px・14px の太字（`0713a02` から 18px から縮める下限）で末尾を切り、札を出す間は約116px（`0051735` の前は約188px と約120px）、頭に「◆ 」が付き（タッチの配置は `b0367d1` から、PC は `35e5a2b` から）、`62fd618` から名前だけの ◆ Allied Jonin 3 で英語は約122px で、札が無ければ収まり、札を出す間は超える。日本語は ◆ 味方将3で約69px で、札を出す間も収まる（`62fd618` の前の ◆ Allied Jonin 3's Unit は約169px で札が無くても9割を超え、◆ 味方将3の部隊は約111px。`54b5fc5` の前は Test Jonin 1 で英語は約159px、日本語も約140px で札を出す間は超え、日本語の推定超過に数えていた。「◆ 」の無い形では英語は約102px、日本語は約51px（`62fd618` の前は約149px と約93px））。`e8ffeeb` から下段の敵軍の部隊にも出し、◆ Enemy Jonin 1 で英語は約126px（日本語の ◆ 敵将1は約56px。`62fd618` の前は ◆ Enemy Jonin 1's Unit で約173px、◆ 敵将1の部隊で約98px） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.Kosen` | 推定超過 |  | 11＋名前 | 約184px・14px（`0713a02` から 18px から縮める下限）で末尾を切る、相手が Foot of the Pass Garrison で英語は約258px、`62fd618` からの上忍の部隊名の Enemy Jonin 1 で約185px（`62fd618` の前の Enemy Jonin 1's Unit は約228px、`54b5fc5` の前の Test Jonin 1's Unit は約216px）、日本語は峠のふもとの守備で約165px、敵将1で約90px（`62fd618` の前の敵将1の部隊は約132px、`54b5fc5` の前の試験の上忍1の部隊は約174px で9割を超えた）。`c62fef9` から相手に入りうる増援の部隊名の Enemy Jonin 1's Reinforcements で約304px（日本語は敵将1の増援で約132px） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.ShingunTo` | 推定超過 |  | 12＋名前 | 約184px・14px（`0713a02` から 18px から縮める下限）で末尾を切る、Foot of the Pass で英語は約207px、日本語は約120px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.Geigeki` | 推定超過 |  | 15＋名前 | 約184px・14px（`0713a02` から 18px から縮める下限）で末尾を切る、相手が `62fd618` からの上忍の部隊名の Enemy Jonin 1 で英語は約202px（`62fd618` の前の Enemy Jonin 1's Unit は約245px、`54b5fc5` の前の Test Jonin 1's Unit は約232px）、日本語は敵将1で約87px（`62fd618` の前の敵将1の部隊は約129px、`54b5fc5` の前の試験の上忍1の部隊は約171px で9割を超えた）。`c62fef9` から相手に入りうる増援の部隊名で約321px（日本語は約129px）。`441f09e` から増援を待つ防衛の上忍の迎え撃ちにも出る（相手の部隊名は同じで、見積もりも同じ） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.IdouTo` | 推定超過 |  | 3＋理由＋名前 | 約184px・14px（`0713a02` から 18px から縮める下限）で末尾を切る、Breaking through → Foot of the Pass で英語は約249px、撤退と突破を出さない今の味方部隊でも Reconnecting → Foot of the Pass で約228px、日本語は再接続 → 峠のふもとで約134px。`c62fef9` からの増援の部隊の Joining → Allied Jonin 3 は約169px で9割を超える（日本語の合流 → 味方将3は約101px）。`a02297d` から帰還不能の味方の上忍の突破は出ない。`441f09e` からの増援を待つ救援の上忍の Relieving → Foot of the Pass は約199px（日本語の救援 → 峠のふもとは約120px）。`1a93998` からの防衛・救援の部隊と上忍の奪回の Recapturing → Foot of the Pass は約216px（日本語の奪回 → 峠のふもとは約120px） |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.BobiAt` | 推定超過 |  | 10＋名前 | 約184px・14px（`0713a02` から 18px から縮める下限）で末尾を切る、Foot of the Pass で英語は約185px で、`0051735` で狭まった1行をわずかに超える（前の約188px の1行ではぎりぎり）、日本語は約126px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Fuda.Gundan.Totsugeki` | 推定超過 |  | 8 | 詳細の1行目の札 64px・14px の太字（16px から縮める下限）、`d2035c6` の Charging は約65px で約1px 超える、日本語は約28px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Jotai.ShubiAt` | 推定超過 |  | 12＋名前 | 約184px・14px（`0713a02` から 18px から縮める下限）で末尾を切る、Foot of the Pass で英語は約193px、日本語は峠のふもとで約126px |  |
| [hud.md](hud.md) | `Minimap.Shosai.Heiryoku` | ぎりぎり |  | 10（Troops 120） | 詳細の3行目（`0713a02`）、内側 約184px に兵力（太字 20px から）と士気（18px から）を 12px あけて並べ、どちらも 14px まで縮める、Troops 120 と Morale 100 は 14px で約83px と約73px で、間と合わせて約168px で9割（約166px）を超える（Strength 120 なら約177px）、日本語は兵力 120 が 20px で約85px、士気 100 が 18px で約74px で入る。`31b71bc` からの首領の段の3行目も同じ並べ方 |  |
| [hud.md](hud.md) | `Label.Kyoten.Detail.Mikatagun` | 推定超過 |  | 34（耐久 120/120、孤立あり。`dafcd92` の前は 50/50 で32） | 名札の2行目 約154px・高さ 18px の欄で 14px から 12px まで縮める、`dafcd92` から本陣の 120/120 で数えた、英語は孤立したとき 12px でも約208px（孤立なしは約154px で、内側の幅とほぼ同じ）、日本語は 14px で約170px で約12.7px に縮めて収まる（`dafcd92` の前の 50/50 では、英語は孤立したとき約192px、孤立なしは約138px、日本語は約152px）。`ead10a9` から固定札には出さない（固定札は `KoteiFuda.*`）。`38641dd` から `ead10a9` の前までの固定札の2行目（約184px）では、英語は孤立したとき 12px でも約192px（孤立なしは 14px で約161px）、省スペース版の固定札（`e3c1abe`。124px）では孤立なしでも 12px で約138px で超えた | 日本語は省スペース版の固定札の2行目で 114px（14px、孤立あり。Studio、2026-10-20。`ead10a9` の前の組み方） |
| [hud.md](hud.md) | `Label.Kyoten.Detail.Tekigun` | 推定超過 |  | 33（耐久 120/120、孤立あり。`d05558b` の前は 50/50 で31） | 名札の2行目 約154px・高さ 18px の欄で 14px から 12px まで縮める、`d05558b` からの伊賀1系の敵軍の 120/120（`dafcd92` から両軍・全部のステージ）で、英語は孤立したとき 12px でも約212px、孤立なしも 12px で約157px でわずかに超える（折り返した上の段も同じ）、日本語は 14px で約155px で少し縮めて収まる。`ead10a9` から固定札には出さない（固定札は `KoteiFuda.*`）。`ead10a9` の前の固定札の2行目では、英語は孤立したとき 12px でも約212px（孤立なしは 14px で約184px）、省スペース版では孤立なしでも 12px で約157px で超えた。`d05558b` の前の 50/50 では、英語は孤立したとき約196px、孤立なしは名札で約142px、日本語は約138px |  |
| [hud.md](hud.md) | `KoteiFuda.CompactDetail` | 推定超過 |  | 13＋軍と数 | 省スペース版の固定札の2行目 124px・高さ 16px の欄で、測った幅で 14px から 12px まで縮め、入らなければ欄からはみ出す（`ead10a9`）、英語は 12px で Allied Durability 120/120 が約154px（`dafcd92` の前の 50/50 は約138px）、Enemy Durability 120/120 が約157px で超える、日本語は `dafcd92` から味方軍の 120/120 が 12px、敵軍の 120/120 が 13px に縮めて収まる（前の味方軍の 50/50 は 14px で約120px） |  |
| [hud.md](hud.md) | `KoteiFuda.Jotai.Koritsu` | 推定超過 |  | 8 | 固定札の1行目の右端の札（`ead10a9`。14px の太字、札の幅は文の幅と左右の余白）、英語の Isolated は約61px（日本語の孤立は約30px）で、名前の欄が通常の形で約105px、省スペース版で約53px に狭まり、名前は 14px まで縮めて末尾を切るので、通常の形は Foot of the Pass（約122px）・Fuma Main Camp（約119px）、省スペース版は Upriver（約53px）のほかの名前の末尾が切れる見込み |  |
| [hud.md](hud.md) | `KoteiFuda.Jotai.Hyoroko` | 推定超過 |  | 7 | 同じ札、英語の Granary は約58px（日本語の兵糧庫は約44px）で、名前の欄は通常の形で約108px、省スペース版で約56px。切れる名前は `KoteiFuda.Jotai.Koritsu` と同じ |  |
| [names.md](names.md) | `Character.Sekishusai.Name` | 推定超過 |  | 10 | 札の名前 約94px・18px、英語は約96px |  |
| [names.md](names.md) | `Senjo.Hyoki.Tekigun.Shuryo` | 推定超過 |  | 15 | 頭上の名札 160px・18px の太字で縮めない（`54b5fc5`。試験の首領の戦場の名前は表記だけ）、英語は Enemy Commander で約166px、日本語は約54px。`31b71bc` からの首領の段の1行目（約184px）の ◆ Enemy Commander は約148px で入る |  |
| [names.md](names.md) | `Senjo.Name` | 推定超過 |  | 1＋表記と名前 | 頭上の名札 160px・18px の太字で縮めない（`54b5fc5`）、英語は Allied Commander Hayate で約232px、日本語は味方首領 ハヤテで約131px。台詞の枠の話者名（PC 約332px・タッチの配置 約264px、18px の太字）には収まる見込み。`31b71bc` からの首領の段の1行目（約184px・14px の太字まで縮める）も、◆ Allied Commander Hayate で約199px で超える（日本語の ◆ 味方首領 ハヤテは約121px） |  |
| [names.md](names.md) | `Senjo.NameBango` | 推定超過 |  | 16（「◆ 」を含めた ◆ Allied Jonin 3） | 部隊を失った上忍のミニマップの詳細の1行目（`54b5fc5`）、札を出す間の名前の欄 約116px・14px の太字（`0713a02` から 18px から縮める下限）で末尾を切る、◆ Allied Jonin 3 で英語は約122px、日本語は ◆ 味方将3で約69px。札が無ければ約184px の1行に収まる。`e8ffeeb` から下段の部隊を失った敵の上忍にも出し、◆ Enemy Jonin 1 で約126px（日本語の ◆ 敵将1は約56px）。頭上の名札（160px・18px）は Enemy Jonin 1 で約137px で収まる見込み |  |
| [names.md](names.md) | `Ougi.PoisonShuriken.Name` | 推定超過 |  | 15 | 札の詳細 約94px・14px の2行、英語は2行に折れて武器と合わせて3行 |  |
| [names.md](names.md) | `Kyoten.Test.TekiHonjin.Name` | 推定超過 |  | 15 | 省スペース版の固定札の1行目 124px・16px から 14px の太字で、14px でも入らなければ末尾を切る（`ead10a9`）。`dddeaa4` の試験用ステージの Enemy Main Camp は、札が無くても 14px で約128px（余裕 2px を含む）で末尾が切れる見込み、日本語は約44px。通常の固定札（184px・18px）と名札の1行目（約154px・18px から 12px）には縮めて収まる見込み |  |

### 秘計の知らせの並びの幅

PM判断（2026-10-22 11:45）で、秘計の知らせの並び（hud.md の「秘計の知らせ」・「上忍の一時退避と再出撃の知らせ」・「拠点制圧の知らせ」と、札を置けないタッチの画面の撃破の枠）の文を、3つの幅に分けて数え直した。
約294px は PC と並びが狭まらないタッチの画面（設計の 320px の枠から左右の 26px を除いた欄）、約263px は今の配置で狭まる 667×375、約210px は一番狭い 560×320 の欄である（並びの倍率で縮める前の大きさ。`TouchLayout.hikeiNoticeOf`）。
幅は `8ad28c1` の `TouchLayout.compute` を Lune で流して確かめた（640×360 は約251px、560×285 は約255px。560×240〜2600×1100 の横長 81005 通りのうち 3222 通りで狭まる）。
表の数はどれも推定で、実測は無い（英語も日本語も、どの幅でも未実測）。
英語は表示の仕組みが入った後に、日本語は今の画面で、TextBounds と TextFits で測って「見積もり」の表の実測の幅の列に書く。
比は欄の幅に対する見積もりの割合で、100% を超えれば推定超過、90% を超えればぎりぎりである（縮めて収める上忍の軍団の知らせの見出しは、下限の 14px の見積もりで比べた）。
`{user}` は英字20字（14px で約168px）、上忍の名前は Enemy Jonin 1（再出撃の見出しと、`fb600bc` から味方将だけに出る撤退の見出しは Allied Jonin 3）と日本語の味方将3（`fb600bc` からの撃破の見出しは敵将1）、拠点の名前は Foot of the Pass と Fuma Main Camp、予備兵は 80、数は1桁、連続撃破は3桁で数えた。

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
| `HikeiNotice.Failure.NearTeki` | 14px | 約186px | 63%・71%・89% | 約182px | 62%・69%・87% |
| `HikeiNotice.TitleFallback`（見出し） | 24px の太字 | 約119px | 40%・45%・57% | 約48px | 16%・18%・23% |
| `Hikei.*.Name`（見出し。hikei-tokugi.md） | 24px の太字 | 約145px（一番長い Demon Form） | 49%・55%・69% | 約72px（3字） | 24%・27%・34% |
| `HikeiNotice.Hatsudo` | 14px | 約248px | 84%・94%・118% | 約210px | 71%・80%・100% |
| `HikeiNotice.Uchikeshi` | 14px | 約319px | 109%・122%・152% | 約308px | 105%・117%・147% |
| `HikeiNotice.Kigengire` | 14px | 約277px | 94%・106%・132% | 約266px | 90%・101%・127% |
| `HikeiNotice.DetailFallback` | 14px | 約64px | 22%・25%・31% | 約70px | 24%・27%・33% |
| `GundanNotice.Taihi.Title`（見出し） | 24px から 14px の太字 | 約292px（14px で約170px） | 58%・65%・81% | 約206px（14px で約121px） | 41%・46%・58% |
| `GundanNotice.Saishutsugeki.Title`（見出し） | 24px から 14px の太字 | 約315px（14px で約184px） | 62%・70%・88% | 約182px（14px で約107px） | 36%・41%・51% |
| `GundanNotice.Fuka.Title`（見出し。`fb600bc` から一時退避） | 24px から 14px の太字 | 約292px（14px で約170px） | 58%・65%・81% | 約206px（14px で約121px） | 41%・46%・58% |
| `GundanNotice.Tettai.Title`（見出し。`fb600bc` から味方将だけ） | 24px から 14px の太字 | 約292px（14px で約170px） | 58%・65%・81% | 約158px（14px で約93px） | 32%・35%・44% |
| `GundanNotice.Uchitori.Title`（見出し。`fb600bc`。添える文は無い） | 24px から 14px の太字 | 約310px（14px で約181px） | 61%・69%・86% | 約158px（14px で約93px） | 32%・35%・44% |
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
`d2035c6` で足した上忍の補充の帰還の知らせの3行（`GundanNotice.Kikan.*`）も、同じ決まりで数えた（英語の見出しは、一番長い Enemy Jonin 1 で数えた）。
`a02297d` から補充の帰還の知らせは出ないので、`c62fef9` で表から外した（見出しは 14px で約238px、再編先の入る下の文は約210px、再編先の無い下の文は約77px だった。下の「消した文言」）。
`TouchLayout.luau` は `c62fef9` までに並びの幅を変えていない（`2d0e33b` で PC の左下の枠と台詞の位置だけが変わった。`d53c771` の `TouchLayout.compute` を横長の 8177 通りで流して、`4fa0f02` と同じ値になることを確かめた）。
`fb600bc` で、`GundanNotice.Fuka.Title` の見出しは一時退避と同じ文になったので `GundanNotice.Taihi.Title` と同じ値にし（前は Enemy Jonin 1 can't respawn の約361px（14px で約211px）と、日本語の味方将3は再出撃不可の約230px）、撤退の見出しは味方将だけに出るので Allied Jonin 3 retreated で数え直した（前は Enemy Jonin 1 retreated の約299px（14px で約175px））。
`fb600bc` で足した敵将の撃破の見出し（`GundanNotice.Uchitori.Title`）は、Defeated Enemy Jonin 1! と敵将1を撃破！で数えた（添える文は無い）。
`e8ffeeb` の `TouchLayout.compute` を横長の 560×240〜2600×1100（横 20・縦 10 刻みの 8205 通り）で流して、並びの幅が `1ca9846` と同じ値になることを確かめた（`e8ffeeb` の詳細の2段は並びの下に置き、並びの幅を変えない）。
`264a60f` で足した伏兵の設置を断る理由（`HikeiNotice.Failure.NearTeki`）も、同じ決まりで数えた（英語は Enemies too close to set up、日本語は13字）。
`a320a09` から `bdfb6fe` までに、`TouchLayout.luau` は配置を比べる関数（`TouchLayout.sameHaichi`）が増えただけで、並びの幅は変わらない。

### 狭まる幅の短い訳と2行の案

PM判断（2026-10-22 13:45）で、知らせの並びで新しく増えた幅課題を、短い訳と最大2行の文書案で先に整理した。
意味（誰が・何が・どうなったか）を落とさない2行の案を先に比べ、操作やほかの通知に被るときだけ配置を見直す。
英語に合わせて日本語の HUD を広げることと、並び全体を縮めることはしない。
比べたのは、PM判断（2026-10-22 11:45）の数え直しで約263px か約210px を超える見込みになった英語の12行（前から3つの幅とも超える3行を含む）と、日本語の推定超過の6行である。
仮案は文書の上の案で、英訳案の列は変えていない（採るかは英語の表示を入れる段階で決める）。
数はどれも推定で、実測は無い。
`d53c771` までの差分で、上忍の補充の帰還の知らせ（`d2035c6`）の2行が約210px を超える見込みになったので、同じ順で比べて表に足した。
`a02297d` から補充の帰還の知らせは出ないので、`c62fef9` で2行を表から外した（仮案は、見出しが短い訳の {name} returns、下の文が短い訳の Regroup at {saki} だった。下の「消した文言」）。
`fb600bc` から予備兵なしの知らせの見出し（`GundanNotice.Fuka.Title`）は一時退避の {name} withdrew（14px で約170px で3つの幅に入る）になったので、表から外した（仮案は、短い訳の {name}: no respawn だった）。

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
| `GundanNotice.Taihi.Detail` | 約213px。約210px だけ超える（3px） | 無し（下の「対処案」のとおり） | 自動の折り返しでは Awaiting respawn / Reserves と 80 に分かれ、数だけが2行目に残る。区切りの「/」の後ろで分けると Awaiting respawn / と Reserves 80（123・85px） | 「/」の後ろで分ければ、再出撃待ちと予備兵の数を残す | 2行（「/」の後ろで分ける。約210px のときだけ） |
| `GundanNotice.Saishutsugeki.Detail` | 約245px。約210px だけ超える（約263px は 93%） | 無し | 約210px で From Foot of the Pass / と Reserves 80（155・85px。自動の折り返しでも「/」の後ろで分かれる） | 出た拠点と予備兵の数を残す | 2行（約210px で長い拠点の名前のときだけ） |
| `GundanNotice.Tettai.Detail` | 約190px。約210px のぎりぎり（91%） | Can't respawn (no troops)（約169px、約210px の 81%） | 要らない | 短い訳も、再出撃できないことと兵が尽きた理由を残す | 短い訳 |
| `SeiatsuNotice.TitleCount`（見出し） | 24px の太字で縮めず切らない。×8 で約222px で、約210px だけ超える | Captured ×{count}（約150px で3つの幅に入る） | 見出しは2行にしない（自動の折り返しなら ×8 だけが2行目に残る） | 拠点の語は下の文の名前で読める。まとめた数は残す | 短い訳 |
| `SeiatsuNotice.DetailNi` | 約319px。3つの幅とも超える | 無し（名前を1か所にして残りを数で書くと、2か所目の名前が抜ける） | 自動の折り返しでは、約294px・約263px で Fuma Main Camp の途中で分かれる。名前と名前の境目で分けると Captured Foot of the Pass と and Fuma Main Camp（176・139px）で、3つの幅に入る | 境目で分ければ、2つの名前と制圧を残す | 2行（名前と名前の境目で分ける） |
| `SeiatsuNotice.DetailHoka` | 約374px。3つの幅とも超える | 無し（and を省いても約315px） | 1つ目の名前の後ろで分けると Captured Foot of the Pass, と Fuma Main Camp, and 1 more（181・189px。2行目は約210px の 90%）で、3つの幅に入る。自動の折り返しでは、約294px・約263px で Fuma Main Camp の途中で分かれる | 2つの名前・残りの数・制圧を残す | 2行（1つ目の名前の後ろで分ける） |

仮案は、短い訳が4行（`HikeiNotice.Failure.NotReady`・`HikeiNotice.Failure.LowTaikyu`・`GundanNotice.Tettai.Detail`・`SeiatsuNotice.TitleCount`。`d53c771` で足した `GundanNotice.Kikan.Title`・`GundanNotice.Kikan.Detail` は `c62fef9` で、`GundanNotice.Fuka.Title` は `fb600bc` で外した）、短い訳と2行が2行（`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`）、2行が5行である。
短い訳は、どれも意味を落とさずに3つの幅で1行に入るものだけを採った（見出しの `SeiatsuNotice.TitleCount` は2行にせず、短い訳にした。`fb600bc` の前は `GundanNotice.Fuka.Title` も同じ）。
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
`dafcd92`（#134）から両軍とも上限は 80・120 なので、両軍の 80・120 で流し直した（`4fa0f02` まで `KoteiFuda.luau` は変わっていない。下の表の 50/50 の値は前の見積もり）。
`2da527c`（#134）からの味方軍の通常拠点の 60 は、80 と同じ2桁なので見積もりは変わらない（`d53c771` まで `KoteiFuda.luau` は変わっていない）。
この節の幅は、余裕の 2px を含む。

| 部分 | 今の英訳案の見込み | 仮案 |
|---|---|---|
| 拠点の名前（1行目） | 札が無ければ、どの名前も切れない。Isolated・Granary の札が出ると、通常の形は Foot of the Pass と Fuma Main Camp の末尾が切れ（Foot of the …・Fuma Main …）、省スペース版はほとんどの名前が頭の3〜5字になる（Foot…・Fron…・Bam… など。Granary の札のときの Upriver は切れない） | 末尾の省略を許す（14px より小さくしない）。伊賀1の8つの名前の頭はどれも違い、省スペース版でも見分けられる見込み（推定。`dddeaa4` の試験用ステージの5つも、Allie…・Ene… などで同じステージの中では違う）。札を名前の行から外す配置の直しは先にしない |
| 軍（2行目の `{gun}`） | Allied・Enemy で残る | 今のまま |
| 状態の札（1行目の右端） | Isolated（約61px）・Granary（約58px）は省かれない。名前の欄は通常の形で約105〜108px、省スペース版で約53〜56px で、札を省く下限（`KoteiFuda.NAME_MIN` の 28px）より広い | 今の訳のまま、消さない。Depot（約44px）なら省スペース版の名前の欄は約69px になるが、秘計の兵糧庫の名前の短い訳と合わせて決める（今は採らない） |
| 耐久の数（通常の形の右端と、省スペース版の文の末尾） | 通常の形は残るが、120/120（`dafcd92` の前は伊賀1系の敵軍だけ、`dafcd92` から両軍の本陣）は 13px に縮む。省スペース版は 12px でも Allied Durability 120/120 が約156px（`dafcd92` の前の 50/50 は約140px）、Enemy Durability 120/120 が約159px で 124px の欄を超え、数が欄の外へはみ出す見込み | 見出しを短くして、どちらの形も 14px で残す |
| 耐久のゲージ（通常の形） | どの拠点でも出ない見込み（見出しと数の間が 40px に足りない） | 見出しを短くすると約58〜80px で出る見込み。推定だけなので、ゲージが消える見込みは未解決として残す |
| 2行目の見出し（`{gun} Durability`） | Allied Durability 約118px・Enemy Durability 約122px（日本語の味方軍 耐久 約77px・敵軍 耐久 約63px より長い） | 英語では Durability を省き、`{gun}` だけにする（下の比較） |

| 見出しの案 | 通常の形の2行目 | 省スペース版の2行目 | 意味 | 扱い |
|---|---|---|---|---|
| `{gun} Durability`（今の英訳案） | ゲージが出ない。120/120 は 13px | 12px でも約140〜159px で欄を超える | 軍・耐久の語・数を書くが、ゲージが出ず、省スペース版は数がはみ出す | 比べる元 |
| `{gun}`（Allied・Enemy） | 見出しは約44〜49px で、ゲージは約58〜80px で出る。120/120 も 14px | 14px で Allied 120/120 が約107px（`dafcd92` の前は Allied 50/50 の約89px）、Enemy 120/120 が約112px で入る | 軍・数・ゲージを残す。耐久の語は省き、ゲージと数で読ませる（ワールドの名札の2行目 `Label.Kyoten.Detail.*` には Durability が残る） | 仮案 |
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
そのうち `Minimap.Shosai.Heisu.PlainYobi` は、`0713a02` で文ごと消えたので表から外した。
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
| `Hikei.Fukuhei.Name` | 折り返しなど | 無し（Ambush は伏兵の用語の訳で、伏兵部隊の Ambush Unit と実発火の帯の札にも同じ語を出す。短い Trap は爆破罠の Blast Trap と紛れる） | タブレットの小さい枚とタッチのボタンの左右の余白を詰めるか、幅を広げる（`3d84eac` からのタブレットの小さい枚は約80px（枚の幅 88px いっぱいでも9割を超える）、タッチは約127px が要る。HUD は 18px の2段で約72px で収まる） | タブレットの小さい枚は 18px、タッチは 31px |
| `Hikei.Fukuhei.Description` | 短い訳 | Hide allies at your feet. They ambush enemy units and lower morale（66字で、3行に入る見込み。#113 の PM判断 2026-10-24 の `86f8b64` で `{seconds}` を外した。外す前の for {seconds}s を入れた文は4行で、3行を超えていた） | 秘計の札を説明5行分の高さ（約118px）にする。`4b32085` から墨帯には出さない（墨帯は `Hikei.Fukuhei.Tanbun`） | 10px まで要り、読みにくい（`86f8b64` の前の104字の見積もり。数え直していない） |
| `Hikei.Fukuhei.Tanbun` | 短い訳 | Hide a unit to ambush foes（26字で、墨帯のどの画面でも入る見込み。#113 の PM判断 2026-10-24 の `86f8b64` で ({seconds}s) を外した。外す前の33字でも入る見込みだった。足元の語を省き、敵を foes にした） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
| `Hikei.Rakuseki.Name` | 折り返しなど | 無し（Rocks は HUD で約55px、タッチで約97px で収まるが、名前として弱い） | タッチのボタンの左右の余白を詰めるか、幅を広げる（約134px が要る。HUD は `8386c6d` から 18px の2段で約76px で収まる。前は約101px が要った。`3d84eac` からのタブレットの小さい枚は約84px が要る（枚の幅 88px いっぱいでも9割を超える）） | タッチは 29px（`624e5ac` の前は 30px。`8386c6d` の前は HUD も 22px）、タブレットの小さい枚は 17px |
| `Hikei.Rakuseki.Description` | 折り返しなど | Rocks block the road and cut enemy supply until the battle ends ({seconds}s on the only road)（4行で、まだ3行を超える。PM判断（2026-10-24 18:30）で、道を塞ぐことと敵の兵站を切ることの両方を残す形にした（前の候補の Rocks cut enemy supply at a Rockfall point … は道を塞ぐ語を省いていて、名札の `Label.Rakuseki.Detail` からも道を塞ぐ説明が消えていた）。地点の語は、札の名前と名札の1行目の Rockfall Point で分かるので省いた。`887fc28` の前の説明は、短い訳の Block a set road with rocks, cutting the enemy supply line for {seconds}s で3行に入った） | 秘計の札を説明5行分の高さにする（日本語の3行ちょうどにも余裕ができる）。`4b32085` から墨帯には出さない（墨帯は `Hikei.Rakuseki.Tanbun`） | 10px まで要り、読みにくい（`887fc28` の前は 12px） |
| `Hikei.Rakuseki.Tanbun` | 短い訳 | Cut enemy supply (only road: {seconds}s)（33字。道を塞ぐ語を省き、末尾の一本道の秒数を残す。どの画面でも入る見込み） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
| `Hikei.Daikakei.Name` | 短い訳 | Blaze（HUD の 18px で約50px とタッチで約88px）、Inferno（約69px と約122px で、タッチはまだ9割を超える） | 枚とボタンを広げる（HUD は約99px、タッチは約175px、`3d84eac` からのタブレットの小さい枚は約109px が要る。`8386c6d` の前の HUD は約132px） | 17px と 22px（`624e5ac` の前のタッチは 23px。HUD は `8386c6d` の前の 24px からも 17px）、タブレットの小さい枚は 13px |
| `Hikei.Daikakei.Tanbun` | 短い訳 | Heavy damage in Great Fire area（31字。どの画面でも入る見込み） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
| `Hikei.Hyoroko.Name` | 短い訳 | Depot（HUD の 18px で約54px とタッチで約97px）、ミニマップの字 G と戦場の札も変わる | タッチのボタンの左右の余白を詰める（約134px が要る。HUD は `8386c6d` から 18px の2段で約75px で収まる。前は約100px が要った。`3d84eac` からのタブレットの小さい枚は約84px が要る（枚の幅 88px いっぱいでも9割を超える）） | タッチは 29px（`624e5ac` の前は 30px。`8386c6d` の前は HUD も 23px）、タブレットの小さい枚は 17px |
| `Hikei.Hyoroko.Description` | 短い訳 | Rebuild the allied base you're in so it won't be isolated even if cut off（3行） | 秘計の札を説明5行分の高さにする。`4b32085` から墨帯には出さない（墨帯は `Hikei.Hyoroko.Tanbun`） | 12px |
| `Hikei.Hyoroko.Tanbun` | 短い訳 | Make a regular base a Granary（29字。どの画面でも入る見込み。孤立しない効果は語に出さず、秘計の名前と固定札の Granary の札で読ませる。A regular allied base can't be isolated（39字）はタッチの配置の5通りで切れる） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
| `Hikei.Bakuhawana.Name` | 短い訳 | Mine（HUD の 18px で約39px とタッチで約69px）か Bomb（約44px と約78px） | 枚とボタンを広げる（HUD は約99px、タッチは約175px、`3d84eac` からのタブレットの小さい枚は約109px が要る。`8386c6d` の前の HUD は約132px） | 17px と 22px（`624e5ac` の前のタッチは 23px。HUD は `8386c6d` の前の 24px からも 17px）、タブレットの小さい枚は 13px |
| `Hikei.Bakuhawana.Description` | 折り返しなど | Trap the allied base you're in. At 1/3 durability it explodes, blasting enemies inside（4行で、まだ3行を超える） | 秘計の札を説明5行分の高さにする（日本語の4行にも効く）。`4b32085` から墨帯には出さない（墨帯は `Hikei.Bakuhawana.Tanbun`） | 10px まで要り、読みにくい |
| `Hikei.Bakuhawana.Tanbun` | 短い訳 | Blasts enemies at {rate} durability（32字。どの画面でも入る見込み） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
| `Hikei.Chohatsu.Tanbun` | 短い訳 | Lure a nearby enemy Jonin for {seconds}s（33字。to you を省く。`4b32085` の前の説明の短い訳と同じ） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
| `Hikei.Kishinka.Name` | 短い訳 | Fury（HUD の 18px で約46px とタッチで約81px）か Demon（約57px と約101px） | 枚とボタンを広げる（HUD は約108px、タッチは約192px、`3d84eac` からのタブレットの小さい枚は約120px が要る。`8386c6d` の前の HUD は約144px） | 16px と 20px（`624e5ac` の前のタッチは 21px。HUD は `8386c6d` の前の 24px からも 16px）、タブレットの小さい枚は 12px |
| `Hikei.Kishinka.Description` | 短い訳 | For {seconds}s, raise your Attack and Defense and stop flinching（3行で、3行目が短くなる） | 秘計の札を説明5行分の高さにする。`4b32085` から墨帯には出さない（墨帯は `Hikei.Kishinka.Tanbun`） | 今の見積もりでは要らない |
| `Hikei.Kishinka.Tanbun` | 短い訳 | {seconds}s: Attack/Defense up, no flinch（33字。どの画面でも入る見込み） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
| `Hikei.Daikatsu.Name` | 短い訳 | Shout（HUD の 18px で約55px とタッチで約98px） | タッチのボタンの左右の余白を詰める（約129px が要る。`3d84eac` からのタブレットの小さい枚は約81px が要る（枚の幅 88px いっぱいでも9割を超える）） | タッチは 30px（`624e5ac` の前は 31px）、タブレットの小さい枚は 17px |
| `Hikei.Daikatsu.Description` | 折り返しなど | Cancel enemy enhancement stratagems. Nearby enemies are Shaken for {seconds}s（4行。強化の秘計の語を残すと3行に入らない） | 秘計の札を説明5行分の高さにする。`4b32085` から墨帯には出さない（墨帯は `Hikei.Daikatsu.Tanbun`） | 12px |
| `Hikei.Daikatsu.Tanbun` | 短い訳 | Nullify enhancements, Shaken {seconds}s（32字。周りの語を省く。どの画面でも入る見込み） | 英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める）か、帯を短くしない（`Sumiobi.touchOkibaOf`） | 画面で 12px より小さくなり、使えない |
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
| `Sumiobi.In` | 折り返しなど | 無し（Stratagem より短い自然な語が無い。頭文字の S などは秘計と読めない） | 英語では印を中身の幅（約92px）にして横書きの Stratagem を入れ、名前の段を右へずらす（英語の Demon Form の段は約633px で、1280×720 の帯に入る見込み）か、字の無い朱の印にする（秘計の名前と説明で秘計と読めるが、字を消すので PM判断が要る） | 8px まで要り、読めない |
| `HikeiHakka.Mei.Kishu` | 折り返しなど | Ambush!（名前の段は約470px で、帯を短くするタッチの配置の8通りだけで右端を越える。札の秘計の名前の Ambush と同じ語になる） | 英語では札（秘計の名前）を名前の段から外す（大きい文字の Surprise Attack だけなら段は約665px で、1280×720 の帯に入る）か、帯を短くしない | 名前の段は縮めない作りで、76px の見出しを縮めると見せ場の大きさが変わる |
| `HikeiHakka.Mei.Bakuhatsu` | 折り返しなど | Trap Sprung（段は約643px で、タッチの配置の 47 通りで越える。炸裂の強さは弱まる） | 同じ（大きい文字の Trap Detonated だけなら段は約665px） | 同じ |
| `HikeiHakka.Setsumei.Kishu` | 短い訳 | Hidden unit ambushed the enemy（30字で、どの画面でも入る見込み） | 英語では帯の説明の末尾の省略を許す | 画面で 12px より小さくなり、使えない |
| `HikeiHakka.Setsumei.Bakuhatsu` | 折り返しなど | Foot of the Pass trap blasted enemies（37字でもタッチの配置の4通り、Trap at {kyoten} blasted enemies は 26 通りで切れる） | 英語では拠点の名前を入れない形（`HikeiHakka.Setsumei.BakuhatsuNoName`。短い訳の Trap blasted enemies in the base はどの画面でも入る）にするか、拠点の名前だけを末尾で切る（日本語の峠のふもとの 10 通りにも効く） | 同じ |
| `HikeiHakka.Setsumei.BakuhatsuNoName` | 短い訳 | Trap blasted enemies in the base（32字で、どの画面でも入る見込み） | 英語では帯の説明の末尾の省略を許す | 同じ |
| `BattleStatus.Shiki.Mikatagun` | 折り返しなど | 無し（`BattleStatus.ShikiMid.*` と同じく Allied より短い自然な形が無く、Morale だけにすると `BattleStatus.ShikiShort` と同じになる） | 1段案の名前の欄を英語の文の見積もりで決める（英語の文を `BattleStatus.textWidth` に渡す。入らない画面では短い書き方に替わる） | PC だけ 12px（約80px）。倍率で縮む画面は読める下限を下回るので使えない |
| `BattleStatus.Shiki.Tekigun` | 折り返しなど | 無し（`BattleStatus.Shiki.Mikatagun` と同じ） | `BattleStatus.Shiki.Mikatagun` と同じ | PC だけ 12px（約84px）。倍率で縮む画面は使えない |
| `BattleStatus.ShikiMid.Mikatagun` | 折り返しなど | 無し（`BattleStatus.Shiki.Mikatagun` と同じ） | `BattleStatus.Shiki.Mikatagun` と同じ | 24（設計の大きさ。560x240 の画面で約9px）まで要り、使えない |
| `BattleStatus.ShikiMid.Tekigun` | 折り返しなど | 無し（`BattleStatus.Shiki.Mikatagun` と同じ） | `BattleStatus.Shiki.Mikatagun` と同じ | 22（設計の大きさ。560x240 の画面で約8px）まで要り、使えない |
| `Minimap.Shosai.ButaiName.Jonin` | 折り返しなど | 無し（`62fd618` から上忍の名前だけで、`Senjo.NameBango` と同じく Ally 3 のように役目を省くと、上忍と読めない。`62fd618` の前は 's を省いた ◆ Allied Jonin 3 Unit でも約155px、`54b5fc5` の前の ◆ Test Jonin 1 Unit は約145px） | 札を部隊名の行から外し、部隊名を1行いっぱい（約184px）に出す（「◆ 」付きの約122px にも効く。`62fd618` の前は約169px、`54b5fc5` の前は日本語の約140px にも効いた） | 13px（「◆ 」の分。`35e5a2b` から PC も同じ。「◆ 」の無い形なら 15px。`62fd618` の前は 9px と 10px、`54b5fc5` の前は 10px と 11px） |
| `Minimap.Shosai.Jotai.Kosen` | 折り返しなど | Engaged を省いて vs {aite} にする（文字の黄色で交戦と分かる。Foot of the Pass Garrison で約193px で、まだ超える） | 相手の名前だけを末尾で切る（今は文の末尾が切れる） | 10px |
| `Minimap.Shosai.Jotai.ShingunTo` | 短い訳 | Advancing を Moving にする（約182px で、まだ9割を超える） | 行き先の名前だけを末尾で切る | 12px |
| `Minimap.Shosai.Jotai.Geigeki` | 折り返しなど | Intercepting を Intercept にする（約211px で、まだ超える） | 相手の名前だけを末尾で切る | 11px |
| `Minimap.Shosai.Jotai.IdouTo` | 折り返しなど | 理由を Attack・Retreat などにする（Attack → Foot of the Pass で約178px、Retreat → で約182px で、まだ9割を超える。Reconnect・Break out は約199〜207px で超える） | 目指す拠点の名前だけを末尾で切る（`Minimap.Shosai.Jotai.ShingunTo` と同じ直し） | 10px まで要り、使えない |
| `Minimap.Shosai.Jotai.BobiAt` | 折り返しなど | 不採用（10/21 11:50 の PM判断）。案は Guarding {ikisaki}（約176px で約184px の1行に収まるが、まだ9割を超える。Guarding はガードの Guard と重なり、守備の `Minimap.Shosai.Jotai.ShubiAt` でも採らなかった）で、Defending {ikisaki} のまま | 行き先の名前だけを末尾で切る（PM判断 2026-10-21 11:50 で、直すときに先に検討する形） | 13px（`0051735` の前は要らなかった） |
| `Minimap.Shosai.Fuda.Gundan.Totsugeki` | 短い訳 | Charge（約51px。様子の形でなく語の形になる。Assault（約56px）も入る） | 札を中身の幅にする（部隊名の欄が約1px 狭まる） | 13px |
| `Minimap.Shosai.Jotai.ShubiAt` | 短い訳 | Garrison: {kyoten}（約176px で、まだ9割を超える。守備の部隊名の {kyoten} Garrison と読み違えないかは実画面で見る） | 守る拠点の名前だけを末尾で切る（`Minimap.Shosai.Jotai.ShingunTo` と同じ直し） | 13px |
| `Minimap.Shosai.Heiryoku` | 折り返しなど | 無し（Troops・Morale より短い自然な語が無い。Strength は約92px で長い） | 今の並べ方で入る（`ShosaiWaku.kumiOf` が兵力と士気を 14px にし、余裕を含めて約184px に入る）。4桁の兵力の場面が出たら、士気を2行目の右か名前の行へ移すかを比べる | 要らない（14px で入る） |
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
| 短い訳 | 31 |
| 折り返しなど | 47 |
| 縮小 | 1 |
| 計 | 79 |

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
`4fa0f02` までの差分で、短い訳の2か所（`Minimap.Shosai.Heisu.Kosen`・`Minimap.Shosai.Shiki.Jonin`）と折り返しなどの3か所（`Minimap.Shosai.Heisu.PlainYobi`・`Minimap.Shosai.Heisu.KosenYobi`・`Minimap.Shosai.Heisu.KosenYobiNashi`）が消え、短い訳の2か所（`Hikei.Daikakei.Description`・`Hikei.Chohatsu.Description`）と折り返しなどの2か所（`Sumiobi.In`・`Minimap.Shosai.Heiryoku`）が増えた（`0697f7a` では短い訳 28、折り返しなど 52）。
`Hikei.Hyoroko.Description`・`Hikei.Kishinka.Description` は、`8688a48` からの墨帯の説明で短い訳でも切れるので、短い訳から折り返しなどに替えた。
`d53c771` までの差分で、短い訳の3か所（`Minimap.Shosai.Fuda.Gundan.Bobi`・`Hikei.Daikakei.Description`・`Hikei.Chohatsu.Description`）と折り返しなどの1か所（`Input.Hint.*`（操作の案内の行））が消え、短い訳の13か所（`Hikei.*.Tanbun` の8か所、`HikeiHakka.Setsumei.Kishu`・`HikeiHakka.Setsumei.BakuhatsuNoName`、`GundanNotice.Kikan.Title`・`GundanNotice.Kikan.Detail`、`Minimap.Shosai.Fuda.Gundan.Totsugeki`）と折り返しなどの3か所（`HikeiHakka.Mei.Kishu`・`HikeiHakka.Mei.Bakuhatsu`・`HikeiHakka.Setsumei.Bakuhatsu`）が増えた（`4fa0f02` では短い訳 26、折り返しなど 53）。
`Hikei.Hyoroko.Description`・`Hikei.Kishinka.Description` は、`4b32085` から墨帯に出さないので、`8688a48` の前と同じく折り返しなどから短い訳に戻した。
`c62fef9` までの差分で、短い訳の5か所（`Minimap.Shosai.Fuda.Gundan.Kikan`・`Minimap.Shosai.Fuda.Gundan.SaihenChudan`・`Minimap.Shosai.Jotai.ChudanMachi`・`GundanNotice.Kikan.Title`・`GundanNotice.Kikan.Detail`）と折り返しなどの1か所（`Minimap.Shosai.Jotai.ChudanTo`）が消え、折り返しなどの1か所（`Minimap.Shosai.ButaiName.Zoen`）が増えた（`d53c771` では短い訳 38、折り返しなど 53）。
`e8ffeeb` までの差分で、短い訳の2か所（`GundanNotice.Fuka.Title`・`Minimap.Shosai.Fuda.Gundan.Saihen`）と折り返しなどの2か所（`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`）が消え、折り返しなどの3か所（`Minimap.Shosai.Kyoten.Taikyu`・`Minimap.Shosai.Fuda.Kyoten.Koritsu`・`Minimap.Shosai.Fuda.Kyoten.Hyoroko`）が増えた（`1ca9846` では短い訳 33、折り返しなど 53）。
`84b61f0` までの差分で、短い訳の1か所（`Minimap.Shosai.Fuda.Gundan.Saikimachi`）と、折り返しなどの7か所（`Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu`・`Minimap.Shosai.Kyoten.Taikyu`・`Minimap.Shosai.Fuda.Kyoten.Koritsu`・`Minimap.Shosai.Fuda.Kyoten.Hyoroko` と、1行目に出なくなった `Minimap.Shosai.ButaiName.Fukuhei`・`Minimap.Shosai.ButaiName.Shubi`・`Minimap.Shosai.ButaiName.Zoen`）が消えた（`e8ffeeb` では短い訳 31、折り返しなど 54）。
`a320a09` までの差分で、短い訳の1か所（`80a30e3` で日本語と英訳案を直した `Label.Rakuseki.Detail`）が増えた（`c7c3f5a` では短い訳 30、折り返しなど 47）。`Hikei.Rakuseki.Tanbun` は、`80a30e3` の英訳案でもタッチの配置で切れるので、短い訳のままである。
#162 の PM判断（2026-10-24 17:45）で、`Label.Rakuseki.Detail` の英訳案を短い訳の Cuts enemy supply にして印を外したので、短い訳の1か所が減った（`a320a09` の差分の後は短い訳 31、折り返しなど 47）。外した行は、1の列が Cuts enemy supply（14px で約137px で縮めずに収まる。道を塞ぐ語を省き、墨帯の短い一文の短い訳の Cut enemy supply … と同じ語。道と兵站を両方残す Blocks road, cuts supply は 12px で約156px でまだわずかに超え、敵の語が抜ける）、2の列が読点の後ろで2行に分けて名札を高くする案（14px で約119・約135px。この判断で採らない）、3の列が 8px まで要って使えない、だった。`Hikei.Rakuseki.Tanbun` は、この判断の対象でなく、短い訳のままである。
`bdfb6fe` までの差分で、`86f8b64` で `{seconds}` を外した `Hikei.Fukuhei.Description` の短い訳（Hide allies at your feet. They ambush enemy units and lower morale）が説明の枠の3行に入る見込みになったので、見込みを折り返しなどから短い訳に替えた（PM判断（2026-10-24 17:45）の後は短い訳 30、折り返しなど 47）。`Hikei.Fukuhei.Tanbun` は短い訳のままで、短い訳は26字になった。
`3d84eac` までの差分で、折り返しなどの1か所（タブレットの小さい枚とタッチのボタンの `Hikei.Fukuhei.Name`）が増えた（`5a8585e` では短い訳 31、折り返しなど 46）。
墨帯の短い一文と実発火の説明の短い訳は、PC の窓 4368 通りとタッチの配置 8177 通りのどれでも 12px 以上で入る長さ（30字台）にした（推定）。
知らせの並びの短い訳と縮小は一番狭い約210px で比べ、タッチの配置では並びを読める下限で止めた倍率で縮めるので、14px より小さい文字の縮小は使えない（PC の約294px の欄だけの縮小は使える）。

日本語の推定超過は20か所で、そのうち10か所は折り返しなどの見込みで、同じ直しが日本語にも効く。
10か所は `Selection.Character.PickedBy`・`Selection.Shutsugeki.LeaderMark`・`Hikei.Bakuhawana.Description`・`Selection.Hikei.Hint`・`Selection.Hikei.PickedBy`・`HikeiNotice.Uchikeshi` と、PM判断（2026-10-22 11:45）の知らせの並びの数え直しで足した `HikeiNotice.Hatsudo`・`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka` である（`35e5a2b` で消した `Minimap.Shosai.Midashi.Shozai` と、`31b71bc` から1行目に出ない `Minimap.Shosai.ButaiName.Shubi` を外した）。
`8688a48` から数えていた墨帯の説明の7か所（`Hikei.*.Description` の墨帯の分）は、`4b32085` で墨帯の説明が演出専用の短い一文になったので外した。
代わりに数えた短い一文の8か所（`Hikei.*.Tanbun`）と、`f842cd1` の実発火の爆破罠の説明（`HikeiHakka.Setsumei.Bakuhatsu`）は、英語の短い訳が日本語に効かない。
日本語の短い一文は、決まり（全角1倍）では狭いタッチの配置の 1〜272 通りで切れる見込みだが、Studio に近い見積もりでは兵糧庫の4通りだけ、描画に合わせた見積もり（`a889db1`。全角 0.75 倍・半角 0.55 倍）では兵糧庫の 12 通り（560×240 など一番狭い画面）だけが切れる（`4b32085` の 0.65 倍の見積もりは、元にした #136 の幅が倍率 0.921 を2回掛けた値だったので `a889db1` で直した。Studio でも 560×240 で 12px に描くと兵糧庫が 242px になり、欄 236px を超えた。#182 の 22時台の報告）（実発火の爆破罠の説明は、Studio に近い見積もりで切れない）ので、兵糧庫の文を詰めるか（#182 の報告の 24字の案）と合わせて、今の画面で TextBounds と TextFits を測ってから扱いを決める。
部隊名の1か所（`Minimap.Shosai.ButaiName.Shubi`。札を出す間だけで、「◆ 」はタッチの配置で `b0367d1` から、PC で `35e5a2b` から）は、`31b71bc` から守備の部隊名が詳細の1行目に出ないので外した。
`61eb071` まで日本語の推定超過に数えていた `Minimap.Shosai.ButaiName.Jonin` は、`54b5fc5` から上忍の部隊名が戦場の名前（◆ 味方将3の部隊、約111px）になり、札を出す間の約116px にも収まる見込みなので外した（英語の推定超過は残る。`62fd618` からは ◆ 味方将3の約69px）。
`ff42b35` まで日本語でもはみ出す見込みに数えていた `Selection.Stage.HintMember` は、日本語が約431px で 432px の欄の内に収まる見込みなので、日本語の推定超過から外した（見込みは折り返しなどのままで、同じ直しが日本語の約431px にも効く）。
`0697f7a` まで日本語の推定超過に数えていた `Minimap.Shosai.Shiki.Jonin`（日本語は約185px）は、`0713a02` で上忍の体力の行ごと消えたので外した。
残りの1か所は、英語の印の無い `HikeiNotice.Failure.NoSlot`（その番号の秘計は持ち込んでいません、約238px）で、560×320 の約210px だけを超える見込みである。
狭まる画面でも並びの幅を保てば収まり（約263px では9割を超えるだけ）、英語の No stratagem in that slot（約161px）はどの幅にも収まる。
知らせの並びの日本語の5か所（`HikeiNotice.Hatsudo` は約210px で欄とほぼ同じ）も、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない。
日本語の見積もりは、Studio で測った幅より長めに出る（省スペース版の固定札の2行目は約152px に対して 114px、操作の案内のキーボードの行は約518px に対して 397px。`642f6bf`（#181）の注釈では、拠点 ID を出していたときの上忍の再出撃の知らせの下の文「MikataHonjinから ・ 予備兵 60」が、560×320 をまねた画面の欄 179px で、この決まりの見積もりの約172px に対して TextBounds 148px だった）。
日本語の推定超過は、どれも TextBounds と TextFits で確かめるまでは描画の不具合と確定しない（PM判断 2026-10-21 11:50）。
墨帯の説明は、テストプレイで自分の秘計を使い、`PlayerGui.Sumiobi` の中の `Setsumei` の `TextFits` と `TextSize` を読めば確かめられる（`0713a02` で消えた `Minimap.Shosai.Shiki.Jonin` の手順（#162 の `ff42b35` の報告の「Studio での確認」の 5）は使わない）。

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
| `Label.Rakuseki.Detail` | Rockfall can block the enemy's road、12px でも約226px | Blocks enemy routes、14px で約151px で収まる見込み（印なし） | 秘計の名前は1行目の Rockfall Point で読める。`80a30e3`（#114 #162 の PM判断 2026-10-24 15:45）で日本語が「道を塞ぎ、敵の兵站を切る」になり、敵の道と読める enemy routes をやめたので、この短い案は使わない（`80a30e3` の英訳案は Blocks the road, cuts enemy supply で推定超過だった。PM判断 2026-10-24 17:45 で短い訳の Cuts enemy supply にし、14px で約137px で収まる見込み（印なし）。下の「判断の記録」） |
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
| 秘計の札を説明5行分の高さにする（`HikeiSection.luau` の `CARD_HEIGHT`、84px から約118px） | 秘計の説明の6か所（出撃前の秘計の欄。`4b32085` から墨帯には説明を出さない） |
| 英語の墨帯の短い一文と実発火の説明を30字台の短い訳にするか、英語では帯の説明の末尾の省略を許す（全文は出撃前の秘計の欄で読める。`Sumiobi.hikeiMojiOf`・`Sumiobi.setsumeiSizeOf`。日本語は `4b32085` で帯に入る演出専用の短い一文にした。どちらにするかは PM判断が要る） | 短い一文の8か所（`Hikei.*.Tanbun`）と、実発火の説明の `HikeiHakka.Setsumei.Kishu`・`HikeiHakka.Setsumei.BakuhatsuNoName`（短い訳はどの画面にも入る見込み） |
| 実発火の帯の英語で、札（秘計の名前）を名前の段から外すか、大きい文字を短い訳にする（名前の段は縮めない作り。`SumiobiHyoji.luau` の `layoutHikei`） | `HikeiHakka.Mei.Kishu`・`HikeiHakka.Mei.Bakuhatsu` |
| 長い名前だけを末尾で切る | `Selection.Stage.HintMember`・`Selection.Character.PickedBy`・`Selection.Shutsugeki.LeaderMark`・`Selection.Hikei.PickedBy`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`・`HikeiNotice.Hatsudo`・`GundanNotice.Saishutsugeki.Detail`・`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.ShingunTo`・`Minimap.Shosai.Jotai.Geigeki`・`Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.BobiAt`・`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`・`Minimap.Shosai.Jotai.ShubiAt`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（英語では並べる名前を1か所にする案もある）、`HikeiHakka.Setsumei.Bakuhatsu`（英語では拠点の名前を入れない形にする案もある） |
| 秘計の名前の短い訳 | 大火計・兵糧庫・爆破罠・鬼神化・大喝の名前（`8386c6d` から兵糧庫と大喝はタッチのボタンだけ）と、`Selection.Hikei.BadgeMine` の名前との重なり、`Keito.ProgressNext` の `{hikei}` |
| 中身の幅に合わせる（`AutomaticSize`） | `Selection.Header` と `Selection.Hint.ShutsugekiHe` の案内の枠、`Keito.Title` と `Keito.ProgressNext` の左右の割り振り、`Hud.Gekihasu` の「撃破」の欄（`Hud.GekihasuTate` は英語で横書きにしてから）、`Senjo.Hyoki.Tekigun.Shuryo`・`Senjo.Name` の頭上の名札、`Hud.HikeiSumi` のタッチの「済」の札（`BattleStatus.SoloShibo` の戦況の中央の2段目は、`2a0f0a5` で文を消したので外した） |
| ミニマップの部隊の詳細の札を部隊名の行から外す（`0713a02` から `ShosaiWaku.luau` の FUDA。前は `MinimapController.luau` の `FUDA_WIDTH`） | `Minimap.Shosai.ButaiName.Jonin`・`Senjo.NameBango`（部隊を失った上忍の名前の行。`54b5fc5` の前は `Character.ShikenJonin3.Name`。`31b71bc` から1行目に出ない伏兵・守備・増援の部隊名と、外した拠点の段の札は除いた） |
| 孤立したときだけ、Isolated を別の行へ折り返して名札を高くする（PM判断 2026-10-19 10時で仮採用。`LabelSentakuController.luau` の `DETAIL_HEIGHT`・`TWO_LINE_HEIGHT`。通常時は2行のままで、約50px は試す目安。名札だけで、`ead10a9` から固定札の孤立は1行目の札） | `Label.Kyoten.Detail.Mikatagun`・`Label.Kyoten.Detail.Tekigun` |
| 知らせの下の文を、1行で入らないときだけ最大2行に折り返す（分かれ目は名前の後ろ・区切りの「/」の後ろ・名前と名前の境目。PM判断（2026-10-22 13:45）で、配置より先に比べる形。知らせは約8px 高くなる見込み） | `HikeiNotice.Hatsudo`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`・`GundanNotice.Taihi.Detail`・`GundanNotice.Saishutsugeki.Detail`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`、日本語の `HikeiNotice.Failure.NoSlot`・`HikeiNotice.Hatsudo`・`HikeiNotice.Uchikeshi`・`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（上の「狭まる幅の短い訳と2行の案」） |
| 狭まる画面でも秘計の知らせの並びの幅を保つ（`TouchLayout.hikeiNoticeOf`。左の秘計の枚との間を詰めるか、並びを枚の右からずらして置く。PM判断（2026-10-22 11:45）の見直しの条件で、操作や情報を消したり一律に縮めたりする前に比べる配置の案。PM判断（2026-10-22 13:45）で、短い訳と2行を先に比べ、2行の知らせが操作やほかの通知に被るときに比べる） | 約294px の欄が保てれば収まる見込みの `HikeiNotice.Failure.NotReady`・`HikeiNotice.Failure.LowTaikyu`・`HikeiNotice.Hatsudo`・`HikeiNotice.Kigengire`・`GundanNotice.Fuka.Title`・`GundanNotice.Taihi.Detail`・`GundanNotice.Saishutsugeki.Detail`・`GundanNotice.Tettai.Detail`・`SeiatsuNotice.TitleCount`、日本語の `HikeiNotice.Failure.NoSlot`・`HikeiNotice.Hatsudo`・`HikeiNotice.Kigengire`・`SeiatsuNotice.DetailNi`・`SeiatsuNotice.DetailHoka`（日本語の約288px は約294px の9割を超えるだけ） |
| 固定札の英語の2行目の見出しを `{gun}` だけにする（Durability を省く。PM判断（2026-10-22 13:45）の、長い見出しを先に短くする順の仮案） | `KoteiFuda.CompactDetail`（数を 14px で残す）と、印の無い `KoteiFuda.Taikyu`（耐久のゲージが出る見込み。上の「固定札の英語の優先順」） |
| 固定札の状態の札を名前の行から外す（`KoteiFuda.kumiOf`。英語の札で名前の欄を狭めない。PM判断（2026-10-22 13:45）で名前の末尾の省略を許すので、先にしない） | `KoteiFuda.Jotai.Koritsu`・`KoteiFuda.Jotai.Hyoroko` |

秘計の名前を変えると、HUD の枚・タッチのボタン・秘計の知らせ・`8688a48` からの墨帯のカットイン・リザルト・戦場の札（`Senjo.*`）・名札の1行目（`Label.Rakuseki.Title`・`Label.Daikakei.Title`）・ミニマップの字（兵糧庫の G）も変わる。
名札の2行目の説明は、仮採用の短い案で秘計の名前を含まなくなった。
PM判断（2026-10-19 09:45）で仮採用した短い案と、PM判断（2026-10-19 10時）で仮採用した孤立したときの折り返しと、PM判断（2026-10-24 17:45）で採った落石地点の名札の短い訳のほかは、どの案を採るかを、実画面で英語を出して確かめてから決める。
折り返しも、要る高さと余白は実画面で測ってから決める。

## 差分の追跡

表の文言と出典は、基準の版の `src/` から取った。
そのあとの `src/` の変更を照らし、プレイヤーの画面に出る文言が増えたか、変わったかを確かめる。

| 項目 | 中身 |
|---|---|
| 基準の SHA | `210076b` |
| 最後に照らした SHA | `0f20fd5` |
| 照らし方 | `210076b..513c0fb`・`513c0fb..3ec2748`・`3ec2748..2787d49`・`2787d49..3b1f015`・`3b1f015..6632970`・`6632970..38641dd`・`38641dd..40ed1c1`・`40ed1c1..6cb9ed4`・`6cb9ed4..eda2f60`・`eda2f60..5172960`・`5172960..0ec31c3` の範囲ごとに、`git diff <範囲> -- src` と `git log --oneline <範囲> -- src` で変更を見て、足した文字列の日本語を探した。`513c0fb` から後ろの9つの範囲は、文字列の一覧（下の「追従の決まり」のコマンド）の前後の差も比べた。`eda2f60..5172960` は、日本語を含まない画面の文字（「◆」と「+{N}」）も、差分の `Text` と `return` の行から探した。`5172960..0ec31c3` は、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、画面に出す行を `Text`・`return` と表の値（`MEI`・`GUNDAN_JOTAI` など）から確かめ、日本語を含まない画面の文字（兵力差の符号の「+」「-」）も探した。`0ec31c3..5724161` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べた（`22b8445` は docs だけ）。`5724161..a38d7cd` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側（`src/client`・`src/shared`）の差分の文字列と `Text` の行から、日本語を含まない画面の文字も探した（`707c6d9` は docs/i18n だけ、`a38d7cd` は docs だけ）。`a38d7cd..b566d68` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`2dcbce7` は docs/i18n だけ）。戦況の名前の札の英語は、`b566d68` の `BattleStatus.luau` の名前の組だけを英語に替えた写しを Lune で流して、並べ方の見込みを確かめた（hud.md の「総兵力と兵力差の数の書き方」）。PC の詳細を置ける窓の高さは、`2dcbce7` と `b566d68` の `TouchLayout.pcButaiShosaiOf` を、幅 400〜2000 ピクセルで1ピクセルごとに Lune で比べた。`b566d68..c4b7f1f` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`e953a62` は docs だけ、`c4ebfda` は docs/i18n だけ）。同じ範囲で、画面の側の差分の大きさと余白（`Size`・`Position` と `HudKankaku.luau` の値）から、文の欄の幅が変わった部品も探した。ミニマップの詳細の見積もりは、上の見積もりの決まりを写した計算で前の見積もりと同じ値が出ることを確かめてから、狭まった欄で数え直した。秘計の名前は、前の見積もりの値のまま狭まった欄と比べた。`c4b7f1f..a7f38e8` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`ff42b35`・`589dfc7` は docs だけ）。1段案の名前の欄は、`13abb33` の `BattleStatus.haichiOf` を倍率 0.20〜1.00 で Lune で流して、選ぶ書き方と欄の幅を確かめた。出典の行は、`c4b7f1f` と `a7f38e8` の同じファイルを行ごとに突き合わせて確かめた。`a7f38e8..df2e168` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べた（`2c47685` は docs/i18n だけ、`df2e168` は docs と `HojuTempoService.luau` の説明の1行だけ）。画面の側は `src/client` が変わっておらず、`src/shared` の差分（`Config.luau`・`GeninKotai.luau`・`HojuTempo.luau`・`KotaiFuka.luau`・`Kyoten.luau`）は値と説明と計算だけで、クライアントが文と欄の幅に使う値は変わっていないことを確かめた。出典の行は、表の出典にあるファイルを `a7f38e8` と `df2e168` で突き合わせて確かめた。`df2e168..7bf0b39`（`7bf0b39` だけ）も同じく差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べた。画面の側は `src/client` が変わっておらず、`src/shared` の差分（`Config.luau`・`HojuTempo.luau`）は値と説明と計算だけである。出典の行は、表の出典にあるファイルを `df2e168` と `7bf0b39` で突き合わせて確かめた。`7bf0b39..ed76ce1` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側（`src/client`・`src/shared`）の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`5470b1e`・`61eb071` は docs/i18n だけ、`32fbb03` は `.claude/settings.json` だけ、`74abb4b` は docs だけ）。同じ範囲で、画面の側の差分の大きさと文字の大きさ（`HikeiMai.luau`・`GekihaEnshutsu.wakuOf`・`HikeiNoticeController.luau` と、`Appearance.luau` の頭上の名札）から、文の欄の幅が変わった部品も探した。戦場の名前・上忍の軍団の知らせ・詳細の2行目・縦書きの撃破・耐久 120/120 の見積もりは、上の見積もりの決まりを写した計算で、前の見積もり（Test Commander の約150px、◆ Test Jonin 1's Unit の約159px、名札の2行目の 50/50 の約138〜196px など）と同じ値が出ることを確かめてから数えた。説明の行数は、同じ計算で前の8つの説明（短い案を含む）と同じ行数が出る幅で、語ごとに折り返して数えた。秘計の名前は、前の 24px の見積もりを 18/24 倍して、新しい名前の欄と比べた。出典の行は、表の出典にあるファイルを `7bf0b39` と `ed76ce1` で行ごとに突き合わせて確かめた。`ed76ce1..9d375a1` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`c5c5d46` は docs/i18n だけ、`03e74fb` は docs/shots の画像と docs だけ）。同じ範囲で、画面の側の差分の大きさと文字の大きさ（`HikeiNoticeController.luau` の知らせの枠、`HikeiMai.touchSumiOf` の「済」の札、`LabelSentakuController.luau` の固定札）から、文の欄の幅が変わった部品も探した。拠点制圧の知らせとタッチの「済」の札の見積もりは、上の見積もりの決まりを写した計算で、前の見積もり（上忍の軍団の知らせの Enemy Jonin 1 withdrew の約292px、Awaiting respawn / Reserves 80 の約213px、Test Commander の約150px）と同じ値が出ることを確かめてから数えた。出典の行は、表の出典にあるファイルを `ed76ce1` と `9d375a1` で行ごとに突き合わせて確かめた。`9d375a1..10a7fd4` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`f16b8ef` は docs/i18n だけ、`d5e2f02`・`d76096d` は docs/shots の画像だけ）。一覧の差は、窓口 `DumpKosenKotai`・`DumpJoninAruki` の説明と、`MichiShohekiService.luau` の warn の文と、「連続撃破 {count}」が見出しの定数「連続撃破」に替わったことと、名札の2行目の「耐久」「孤立」が部分の文字列に替わったことだけだった。連続撃破の札を置けるタッチの画面の数は、`9d375a1` と `d76096d` の `GekihaEnshutsu.touchBashoOf` を 560x240〜2600x1100（幅 40・高さ 20 ごとの横長の 2092 通り）で Lune で流して比べた。タッチの配置の秘計の知らせの並びの幅は、`d76096d` の `TouchLayout.compute` を幅 560〜2600・高さ 240〜1100（幅 4・高さ 5 ごと）と、よくあるスマホとタブレットの大きさで Lune で流して確かめた。見積もりは、前の値（KO Streak 100 の 18px の約134px、1500 KOs の 18px の約91px、1500 KOs の 48px の約243px）と同じ値が出る計算で数えた。`10a7fd4` は、上忍の Attribute（`Jotai`・`Riyu`・`Ikisaki`）を書く `JoninService.luau` の `publish` も読み、部隊を率いたまま切られた上忍には書かないことを確かめた。出典の行は、表の出典にあるファイルを `9d375a1` と `10a7fd4` で行ごとに突き合わせて確かめた。`10a7fd4..8ad28c1` も同じく commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差も比べ、画面の側（`src/client`・`src/shared`）の差分の `Text` と `return` の行から、日本語を含まない画面の文字も探した（`37bbd8c` は docs/i18n だけ、`197322d` は docs/shots の画像だけ）。一覧の差は、`8ad28c1` の `GeninKotaiService.luau` の出力の行（窓口 `LogSpawn` を入れたときだけ print する）と窓口 `DumpKosenKotai` の説明だけだった。`ead10a9` の固定札は日本語の文字列を足していないので、今の文字列（軍の名前・「耐久」・「孤立」・兵糧庫の名前）を並べる組み方を `KoteiFuda.luau` と `LabelSentakuController.luau` で読み、1行目の状態の札と2行目の見出し・数・省スペース版の文を画面の文として拾った。固定札の英語の並べ方は、`8ad28c1` の `KoteiFuda.kumiOf` に、上の見積もりの決まりの幅にクライアントの余裕 2px を足して渡し、伊賀1の8つの拠点の名前・両軍・耐久の上限（30・50・80・120）・札の有無で Lune で流して確かめた。タッチの配置の秘計の知らせの並びの幅は、`8ad28c1` の `TouchLayout.compute` を幅 560〜2600・高さ 240〜1100（幅 4・高さ 5 ごと）の横長と、よくあるスマホとタブレットの大きさで Lune で流して確かめた（`TouchLayout.luau` はこの範囲で変わらず、`d76096d` と同じ値）。知らせの並びの見積もりは、上の決まりを写した計算で、前の見積もり（Awaiting respawn / Reserves 80 の約213px、From Foot of the Pass / Reserves 80 の約245px、Captured Foot of the Pass の約176px、Base Captured ×8 の約222px、Enemy Jonin 1 can't respawn の約361px）と同じ値が出ることを確かめてから、約294px・約263px・約210px の3つの幅で数えた（PM判断 2026-10-22 11:45）。出典の行は、表の出典にあるファイルを `10a7fd4` と `8ad28c1` で行ごとに突き合わせて確かめた。`8ad28c1..0697f7a` も、`git diff` と `git log` で変更を見て、文字列の一覧の前後の差を比べた（日本語を含む文字列は、`dddeaa4` の試験用ステージの拠点の名前の5つと、`0697f7a` の窓口 `DumpKosenKotai` の説明の行だけが増え、`0a35a4a` の `HUDController.luau` の体力と奥義の見出しは字下げだけが変わった）。出典の行は、表の出典にあるファイルを `8ad28c1` と `0697f7a` で行ごとに突き合わせて確かめた。`0697f7a..8688a48` も、`git diff` と `git log` で変更を見て、文字列の一覧の前後の差を比べた（日本語を含む文字列は、`0713a02` の兵力の頭（`ButaiJotai.HEIRYOKU`）・部隊なし（`ButaiJotai.BUTAI_NASHI`）・士気の行の書き直しと、`8688a48` の朱の印の「秘\n計」が増え、`0713a02` の兵数・予備兵・上忍の体力と低下の文が消え、`dafcd92` の窓口 `SetKyotenGun`・`SetKyotenTaikyu` の説明が変わった）。画面の側の差分の `Text` の行から、`8688a48` の墨帯が節目の文と、秘計の名前・系統の名前・説明（`Sumiobi.hikeiMojiOf`）を引くことを確かめた。ミニマップの詳細は `ShosaiWaku.kumiOf`、墨帯は `Sumiobi.pcOkibaOf`・`Sumiobi.touchOkibaOf`・`Sumiobi.setsumeiSizeOf`、固定札は `KoteiFuda.kumiOf` に上の決まりの見積もりの幅を渡して、Lune で流した（墨帯は PC の窓 800〜2600 × 500〜1440 を 20 刻み、タッチの配置は横長の 560×240〜2600×1100 を横 20・縦 10 刻み）。`8688a48..4fa0f02` も同じく比べ、`4fa0f02`（#182）は墨帯の墨の払いの形・帯の線・薄れ方と顔の先読みだけで、文字列の一覧は変わらず、`Sumiobi.luau`・`SumiobiHyoji.luau` の行だけがずれた（見積もりも Lune で流し直して同じ）。出典の行は、表の出典にあるファイルを `0697f7a` と `4fa0f02` で行ごとに突き合わせて確かめた。`4fa0f02..d53c771` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（日本語を含む文字列は、`4b32085` の短い一文の8つと割合の文、`f842cd1` の実発火の大きい文字と説明、`d2035c6` の札の突撃と補充の帰還の知らせの見出しと下の文が増え、`2d0e33b` の操作の案内の操作の名前・秘計の表記・「操作」の札とその表記が消えた。ほかは窓口・出力・warn・帳簿の検査の文と注釈）。画面の側の差分の `Text` の行から、`2d0e33b` で左下の枠の上の操作の案内と札の部品が無くなったこと、`f842cd1` の帯が `HikeiHakka.mojiOf` の文を出すことを確かめ、サーバーの側から、`13c2e5d` で部隊の Attribute の Junban を書かなくなったことと、`d2035c6` で帳簿の状態から防備が無くなったこと（`Gundan.luau` の Jotai）を確かめた。墨帯は `Sumiobi.pcOkibaOf`・`Sumiobi.touchOkibaOf`・`Sumiobi.setsumeiSizeOf` に上の決まりの見積もりの幅を渡して、`8688a48` と同じ画面（PC の窓 4368 通りとタッチの配置 8177 通り）で Lune で流した（日本語は Studio に近い見積もりと、`a889db1` で直した描画に合わせた見積もり（全角 0.75 倍・半角 0.55 倍）でも流した）。`TouchLayout.compute` は `4fa0f02` と `d53c771` を横長の 8177 通りで比べて同じ値になり、`TouchLayout.pcScreensOf` は PC の窓 17028 通りで台詞・左下の枠・案内の範囲だけが変わった。出典の行は、表の出典にあるファイルを `4fa0f02` と `d53c771` で行ごとに突き合わせて確かめた。`d53c771..c62fef9` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（日本語を含む文字列は、`a02297d` の増援の部隊名の結び「の増援」（`ButaiJotai.ZOEN_NAME`）だけが画面に出る文で、ほかは #99 と #181 の窓口・出力・warn・帳簿の検査の文と、確認用の Attribute `KogekiHoseiLog` に書く記録の文と注釈。消えた文字列は、帳簿の検査の文と出力の行だけ）。画面の側（`src/client`・`src/shared`）の差分の `Text` と `return` の行から、`MinimapController.luau`・`HikeiNoticeController.luau`・`ShosaiWaku.luau`・`TouchLayout.luau` が変わらず、`ButaiJotai.luau` は増援の部隊名と部隊を失った上忍の2行目の順（`2d8f275`）だけが変わったことを確かめた。サーバーの側から、`a02297d` で帳簿（`Gundan.luau`）が帰還・帰還不能・再編中断に入らなくなったこと（`Gundan.setSaihensaki` は再起の後の再編の再編先を替えず、`Gundan.chudan`・`Gundan.mitooshi` は再編を打ち切って健在・増援・突撃に移す。補充の帰還の知らせを出す `GundanNotice.kikanKaishiOf` は帰還に入らないと出さない）と、`c62fef9` で増援の部隊に `ButaiJotai.zoenNameOf` の表示名と理由 Gouryu・将の名前（`ButaiService.luau`・`ZoenService.luau`）を書くこと、増援の部隊を交戦の組と迎え撃つ相手から外すこと（`ButaiService.luau`・`HoshinService.luau`）を確かめた。再出撃待ちの理由は、`Gundan.saikisakiOf` が行き先なし・行き先が危険だけを返すことを `d53c771` と `c62fef9` で確かめた。増援の部隊名と2行目の見積もりは、上の決まりを写した計算で数えた（同じ計算で ◆ Allied Jonin 3's Unit は約168px で、前の見積もりの約169px とは「◆」に太字の倍率を掛けるかの約1px だけ違うので、増援の部隊名は前の数え方に合わせて約250px と書いた。2行目の Engaged vs Enemy Jonin 1's Unit の約228px は同じ値が出た）。出典の行は、表の出典にあるファイルを `d53c771` と `c62fef9` で行ごとに突き合わせて確かめた。`c62fef9..56ef62a` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文の変化は、`441f09e` で迎え撃ちの2行目の `迎撃 → {ikisaki}` の文が、頭の定数「迎撃」（`ButaiJotai.GEIGEKI`）と組む形に替わり、部隊を失った上忍の2行目でも同じ形で組むようになったことだけで、ほかに増えた文字列は #181 の `fc8a07c` の窓口 `DumpZoenKotai`・`SetZoenKotai` の説明と返り値と合流の出力の行、#181 の `441f09e` と #89 の `28d9f26` の窓口の説明の直しだけ。消えた文字列は、`迎撃 → {ikisaki}` の文と、書き換えた窓口の説明と出力の行の前の形だけ）。画面の側は `src/client` が変わらず、`src/shared` の差分の `Text` と `return` の行から、`ButaiJotai.luau` は迎え撃ちの頭の定数と、部隊を失った上忍の動きのコードの決め方（`joninJotaiCodeOf`。`JoninService.luau` の TANKI_IDOU から移し、Geigeki・Kyuen を足した）と、部隊を失った上忍の迎え撃ちの2行目だけが変わり、`Config.luau`・`Hoshin.luau`・`Kosen.luau`・`KosenKumi.luau`・`MichiShoheki.luau`・`Trajectory.luau`・`Zoen.luau` は値・判断・識別子だけであることを確かめた（`56ef62a` の `MichiShoheki.luau` は、道の縁の個体を中へ寄せる先の点の計算だけで、文字列の一覧は `83eadcb` と同じ）。サーバーの側から、`441f09e` で増援を待つ防衛・救援の上忍の動きのコード（Attribute の Jotai）が Taiki から Geigeki・Kyuen になり、迎え撃ちの行き先（Ikisaki）に相手の部隊の表示名（`ButaiService.displayNameOf`）を書くこと（`HoshinService.applyTanki`・`JoninService.luau` の `publish`）と、迎え撃ちの判断（`Hoshin.decideTanki` の `geigekiTanki`）は、担当の拠点へ向かう間も相手の部隊を持つことを確かめ、`fc8a07c` で増援の部隊が合流を待つ間も理由 Gouryu のまま将を追うこと（`ZoenService.step`）を確かめた。迎え撃ちと救援の2行目の見積もりは、上の決まりを写した計算で、前の見積もり（Intercepting → Enemy Jonin 1's Unit の約245px、Breaking through → Foot of the Pass の約249px）と同じ値が出ることを確かめてから数えた。出典の行は、表の出典にあるファイルを `c62fef9` と `56ef62a` で行ごとに突き合わせて確かめた。`56ef62a..fb55533` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもせず、増えた文字列は #89 の `66642e8` の窓口 `DumpJonin` の説明の直し（`joninAite` の意味と `joninKogekisha`）、#99 の `fb55533` の窓口 `DumpRakuseki` の説明の直し（`umatta`・`yose`）と `EnemyService.luau` の warn の文だけ。消えた文字列は、書き換えた窓口の説明の前の形だけ）。画面の側は `src/client` のうち `SumiobiHyoji.luau` だけが変わり、`src/shared` の差分の `Text` と `return` の行から、`Sumiobi.luau` は名前の段の並べ方（`Sumiobi.meiDanOf`）と縁の太さの定数（`Sumiobi.IN_FUCHI`・`Sumiobi.FUDA_FUCHI`）だけ、`Kosen.luau`・`KosenKumi.luau`・`Rakuseki.luau` は計算と注釈だけであることを確かめた。`262262d` の `SumiobiHyoji.luau` の `layoutHikei` は、切り抜きを左へ広げた分だけ印・名前・影・札を切り抜きの中で右へずらすので、画面での左端は前と同じ（印は名前の段の左端 MeiX、名前は印の幅と間の後ろ、札は名前の右端と間の後ろ）になることを、`56ef62a` と `fb55533` の `layoutHikei` と `Sumiobi.meiDanOf` を読んで確かめた（説明の大きさを決める `Sumiobi.setsumeiSizeOf` の呼び方も同じ）。出典の行は、表の出典にあるファイルを `56ef62a` と `fb55533` で行ごとに突き合わせて確かめた。`fb55533..3e0e382` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもせず、増えた文字列は #181 の `160a4f4` の窓口 `SetZoenYusen` の説明と返り値と、窓口 `DumpGundan`・`DumpZoenKotai`・`DumpEnemies` の説明の直しと、合流の出力の行に足した届かなかった兵、#99 の `2b80277` の窓口 `WarpToHikeiChiten` の返り値（「… を {地点} の落石の岩の外 (x, z) へ移した」）と `MichiShohekiService.luau` の warn の文、`2b80277`・`be5670b`・`4e211de` の窓口 `DumpRakuseki` の説明の直し、#102 #181 の `3e0e382` の窓口 `DumpJonin`・`DumpJoninKotai` の説明の直しだけ。消えた文字列は、書き換えた窓口の説明の前の形だけ）。画面の側は `src/client` のうち `HikeiHakkaController.luau`・`DaiEnshutsuKanri.luau` だけが変わり、どちらも文字列と `Text` を書く行を変えていないこと、`src/shared` の差分の `Text` と `return` の行から、`DaiEnshutsu.luau` は危機の出来事の種類・苦戦の危機の時刻・実発火の帯の印と、危機の判断と打ち切りの関数だけ、`Config.luau` は Zoen 節の KotaiMachi の注釈だけ、`Rakuseki.luau`・`Tanki.luau`・`Zoen.luau` は計算・識別子・注釈だけであることを確かめた。`69730b7` の実発火の帯は、`HikeiHakkaController.luau` が `DaiEnshutsuKanri.katachiOf("Hikei", true)` で出すかを決め、`DaiEnshutsu.isKiki` の hakka が苦戦の危機の時刻（kusenUntil）だけを数えず、`DaiEnshutsu.kikiUchikiri` が苦戦のときだけ実発火の帯を残し、`DaiEnshutsu.tairyokuUchikiri` が苦戦を数えない危機が新しく始まったら全部を打ち切ることを、`fb55533` と `3e0e382` の `DaiEnshutsu.luau`・`DaiEnshutsuKanri.luau`・`HikeiHakkaController.luau` を読んで確かめた（文を引く `HikeiHakka.mojiOf` と帯を出す `SumiobiHyoji.hakka` の呼び方は同じ）。サーバーの側は Attribute と Remote を書く行が変わらず、`3e0e382` の単騎の上忍のデータの上の戦い（`Tanki.fightsInData` と `JoninService.luau` の `fightTanki`）は、相手の部隊の兵数（`ButaiService.changeHeisu`）と上忍の体力を減らすだけで、部隊の交戦の組を作らないことを確かめた。出典の行は、表の出典にあるファイルを `fb55533` と `3e0e382` で行ごとに突き合わせて確かめた。`3e0e382..95a7b2e` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもせず、増えた文字列は #102 の `aece9f2` の窓口 `DumpTankiSeme` の説明と、窓口 `DumpJonin`・`DumpJoninKotai` の説明の直し、#99 の `4a4706e` の窓口 `DumpRakuseki` の説明の直し、#181 の `95a7b2e` の窓口 `DumpGundan` の説明の直しと、合流の出力の行に足した見えない理由の手がかりだけ。消えた文字列は、書き換えた窓口の説明の前の形だけ）。画面の側は `src/client` が変わらず、`src/shared` の差分の `Text` と `return` の行から、`Config.luau` は Tanki 節の型と値（`Kogekisha`・`SemeBairitsu`）と注釈だけ、`Tanki.luau`・`Rakuseki.luau`・`Zoen.luau` は計算・識別子・注釈だけであることを確かめた。サーバーの側は Attribute と Remote を書く行が変わらず、`aece9f2`・`b2269b6` の単騎の上忍の個体と下忍の個体の斬り合い（`JoninKotaiService.luau` の `hitKarada`・`semeAtaru` と `EnemyService.luau` の斬りかかり）は、下忍の体を倒して部隊の兵数を減らすか、`JoninService.damage` で上忍の体力を減らすだけで（倒しても誰の撃破数にも数えない）、部隊の交戦の組を作らず、上忍の Attribute（`JoninService.luau` の `publish`）に書く値を変えないことを確かめた。出典の行は、表の出典にあるファイルを `3e0e382` と `95a7b2e` で行ごとに突き合わせて確かめた。`95a7b2e..1ca9846` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもせず、増えた文字列は #181 の `30d03fe` の窓口 `DumpGundan` の説明の直しと、合流の出力の行に足した便を出してから合流までの秒・見えている兵が出てから合流までの秒・将が動いた距離・「（出したとき部隊なし）」、#99 の `d538dd8` の窓口 `DumpHoshin` の説明の直し（`iwa`）と `HoshinService.luau` の warn の文、`1ca9846` の窓口 `DumpGeninKotai` の説明の直し（`iwaMukou`）と、窓口 `LogSpawn` を入れたときだけの出力の `[GeninKotai]` の行（岩の向こうにいた個体を部隊へ戻した）だけ。消えた文字列は、書き換えた窓口の説明と出力の行の前の形だけ。#102 の `b5fcbb9` は日本語を含む文字列を足していない）。画面の側は `src/client` が変わらず、`src/shared` の差分の `Text` と `return` の行から、`Config.luau` は Zoen 節の Speed の値と注釈だけ、`Butai.luau`・`Hoshin.luau`・`Rakuseki.luau` は計算・型・注釈だけで、部隊の待つか動く理由のコード（`Hoshin.luau` の `Riyu`）は増えも減りもしていないことを確かめた。サーバーの側は Attribute と Remote を書く行が変わらず、`d538dd8` の部隊の判断は今までどおり理由と目指す拠点を `ButaiService.setRiyu` で書くだけで、`ButaiService.luau` の `tick` が岩の手前で止めた部隊は、その間隔は進めず位置を書き直さない（`publish` を呼ばない）だけであることを確かめた。出典の行は、表の出典にあるファイルを `95a7b2e` と `1ca9846` で行ごとに突き合わせて確かめた。`1ca9846..e8ffeeb` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文で増えたのは、#138 の `fb600bc` の敵将の撃破の見出し「{name}を撃破！」と、予備兵なしの見出しを直した「{name}が一時退避」と、台詞「敵将、討ち取った！！」だけで、消えたのは「{name}は再出撃不可」だけ。ほかに増えた文字列は、窓口 `DumpUchitori`・`RemoveGundanButai`・`SetZoenWaku`・`DumpZoenWaku` の使い方・説明・返り値と、直した窓口 `SetChumoku`・`DumpGundan`・`LogGundan`・`DumpGeninKotai` の説明と返り値、`GundanService.luau`・`ZoenService.luau` の出力の行、`HokokuOtoKanri.luau` の print と warn の文だけ。消えた文字列は、書き換えた窓口の説明と返り値の前の形だけ）。画面の側は、`src/client` の `HikeiNoticeController.luau`（添える文の無い知らせの見出しを枠の真ん中に置く）・`MinimapController.luau`（詳細の2段と拠点の段と両段の印）・`NafudaZurashiController.luau`（両段の上忍を名札の重なりで先にする）・`HokokuOtoKanri.luau`（撃破の専用の音）の差分の `Text` と `placeLabel` の行と、`src/shared` の `ButaiJotai.luau` の `kyotenShosaiOf`（「耐久」・軍の名前・孤立は `LabelSentaku.kyotenDetailParts`、兵糧庫は `KoteiFuda.jotaiOf` の文を引く）・`ChumokuNidan.luau`（選び方と識別子と、確認用の Attribute `MinimapNidan` の文）・`ShosaiWaku.luau`・`TouchLayout.luau` を読んで、日本語の文字列が増えていないことと、1段の幅・欄の幅・字の大きさの段階が変わらないことを確かめた。詳細の2段・省スペースの2段・固定札の置き場所は、`1ca9846` と `e8ffeeb` の `TouchLayout.compute` を横長の 560×240〜2600×1100（横 20・縦 10 刻みの 8205 通り）で、`TouchLayout.pcButaiShosaiOf`・`TouchLayout.pcKoteiFudaOf` を PC の 800〜2600 × 500〜1440（20 刻み）と秘計の枚 0・3 で Lune で流して比べた。サーバーの側は、`095169d` の `Gundan.saiki` が再編（Saihen）に入らず、帳簿の帰還・帰還不能・再編・再編中断に入る道が `Gundan.tochaku`・`Gundan.setSaihensaki`（どちらも帰還か再編中断のときだけ移す）にしか無いことと、目的地の差し替え（`HoshinService.overrideKyoten`・`overrideGouryu`）が再編・再編中断の処理と窓口 `OverrideMokutekichi` からだけ呼ばれることを確かめた。`9d14e15` の増援の部隊は、岩の手前で待つ間 `ButaiService.setMokutekichi` で目的地を外し、理由（Gouryu）は残るので、詳細の2行目が理由の無い待機になることを `ButaiJotai.luau` の2行目の決まりで確かめた。出典の行は、表の出典にあるファイルを `1ca9846` と `e8ffeeb` で行ごとに突き合わせて確かめた。`e8ffeeb..84b61f0` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文で増えたのは、#119 の `31b71bc` の首領の段の士気「士気 {N}」（`ButaiJotai.luau:678`。部隊の士気と同じ文）だけで、消えた文字列は無い。ほかに増えたか変わった文字列は、窓口 `SetChumoku`・`DumpFukuhei`・`DumpHoshin`・`DumpKyoten`・`SetHojuTempo`・`DumpHojuTempo` の使い方・説明・返り値と誤りの文、`GundanService.luau` の出力の行、`JoninService.luau`・`KyotenService.luau` の warn の文だけ）。画面の側は、`src/client` の `MinimapController.luau`（候補を武将だけにし、首領の段を書き、拠点の段と拠点の輪を外した `writeDanOf`・`chooseNidan`）・`NafudaZurashiController.luau`（名札の重なりで段の武将を先にする）の差分の `Text` と `placeLabel` の行と、`src/shared` の `ButaiJotai.luau`（`shuryoShosaiOf` を足し、`kyotenShosaiOf` を消した）・`ChumokuNidan.luau`（候補を武将だけにし、候補 ID を将の ID にした）・`ShosaiWaku.luau`・`Minimap.luau`（どちらも注釈だけ）を読んで、1段の幅・欄の幅・字の大きさの段階が変わらないことを確かめた。段に出る文は、候補を集める `chooseNidan`（`ReplicatedStorage.Jonin` の体力が残る上忍と首領だけ）と段を書く `writeDanOf` の3つの組み方（率いる部隊は `ButaiJotai.shosaiOf`、部隊を率いない上忍は `joninShosaiOf`、首領は `shuryoShosaiOf`）から、上忍に率いられていない部隊だけが通る2行目（`saikiText` の再出撃待ち・再出撃不可と、伏兵部隊の潜伏中）と、上忍の率いない部隊か倒れた上忍の軍団にだけ出る札（退避中・退場。`gundanFudaOf` と `joninGundanOf`）が、段に出ないことを確かめた。`8bdaf15` の伏兵部隊の迎え撃ちの行き先（`ButaiService.luau` の `ikisakiOf` が `FukuheiService.luau` から将の名前を引く）と、`8ed17bf` の取った拠点の守備の部隊（`KyotenService.luau` が守備の部隊として作り、表示名は `ButaiJotai.nameOf` の「{拠点の名前}の守備」）は、`ButaiService.luau`・`FukuheiService.luau`・`KyotenService.luau`・`GundanService.luau`・`Gundan.luau` で確かめた。首領の段と出なくなった文の英語の幅は、上の見積もりの決まりで数えた。出典の行は、表の出典にあるファイルを `e8ffeeb` と `84b61f0` で行ごとに突き合わせて確かめた。`84b61f0..2369031` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもしなかった。増えたか変わった文字列は、窓口 `DumpTankiSeme`・`DumpFukuhei`・`SetMushubiKasoku`・`DumpJoninKotai`・`DumpGensho`・`DumpKyoten` の説明だけで、消えた文字列は書き換えた説明の前の形だけ。`6779876` は `docs/i18n` だけ）。画面の側は、`src/client` が変わっておらず、`src/shared` の `Tanki.luau`・`HojuTempo.luau`・`Kyoten.luau`・`KyotenKogeki.luau`（足した）・`Config.luau` は計算・値・識別子・注釈だけであることを確かめた。伏兵部隊の下忍の個体の斬りかかり（`EnemyService.luau`・`FukuheiService.luau`）と、近方の将の拠点の攻撃（`JoninKotaiService.luau` の `kyotenSen`、`KyotenService.luau` の `joninKogekiAtaru`）は、差分に Attribute と Remote へ書く行が無く、ミニマップの詳細と知らせに渡す値を変えていないことを確かめた。出典の行は、表の出典にあるファイルを `84b61f0` と `2369031` で行ごとに突き合わせて確かめた。`2369031..9da0aae` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもしなかった。増えたか変わった文字列は、窓口 `SetMaxKotai`・`DumpKyoten` の説明と、足した窓口 `DamageButai` の使い方・説明・返り値と誤りの文だけで、消えた文字列は書き換えた説明の前の形だけ。`f6e38f6` は `docs/i18n` だけ）。画面の側は、`src/client` が変わっておらず、`src/shared` の `GeninKotai.luau`・`KotaiFuka.luau`・`HojuTempo.luau`・`Kyoten.luau`・`Haichi.luau`・`Config.luau` は計算・値・識別子・注釈だけで、`Appearance.luau` は見た目を当てる途中でキャラクターがワールドから外れたら終える条件と注釈だけであることを確かめた。拠点の守備の補充（`KyotenService.luau` の `furiwakeOf`・`hoju`・`tick`・`describe`）は、差分に Attribute と Remote へ書く行が無く、ミニマップの詳細と知らせに渡す値を変えていないことを確かめた。防衛の部隊の無い拠点と制圧の直後に作る守備の部隊（表示名は前からの `ButaiJotai.nameOf` の「{拠点の名前}の守備」）は、`KyotenService.luau` の `hoju`・`hojuTargetOf` と `Kyoten.shubiFuriwake` で確かめた。出典の行は、表の出典にあるファイルを `2369031` と `9da0aae` で行ごとに突き合わせて確かめた。`9da0aae..e85a537` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもしなかった。増えたか変わった文字列は、足した窓口 `SetKyoyoWaku` の使い方・説明・返り値と誤りの文と、窓口 `DumpKotaiHaibun`・`DumpZoenWaku`・`DumpGeninKotai`・`DumpFukuhei`・`SetChumoku` の説明だけで、消えた文字列は書き換えた説明の前の形だけ。`5302517`・`b3beb06` は docs/shots の画像だけ）。画面の側は、`src/client` は `MinimapController.luau` の注釈だけで、`src/shared` の `GeninKotai.luau`・`Config.luau` は計算・値・注釈だけ、`ChumokuNidan.luau` は詳細の2段の注目を自分からの距離で絞る計算と注釈だけであることを確かめた。共用枠（`GeninKotaiService.luau` と `FukuheiService.luau` の `kishuChuOf`）は、差分に Attribute と Remote へ書く行が無いことを確かめた。詳細の2段に出る武将の場面は、`ChumokuNidan.next` の候補の距離（`chikai`・`nokoru`）と移り先の順で確かめた。出典の行は、表の出典にあるファイルを `9da0aae` と `e85a537` で行ごとに突き合わせて確かめた。`e85a537..c7c3f5a` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもしなかった。増えたか変わった文字列は、足した窓口 `SetNakamaTairyokuJibun`・`DumpGuardCounter`・`SetSumaho` の使い方・説明・返り値と誤りの文と、窓口 `Action`・`DumpKotaiHaibun`・`SetZoenWaku`・`SetKyoyoWaku`・`SetRakusekiEizoku`・`DumpRakuseki` の説明と返り値（落石の岩ごとの扱いの文の頭と、残さない理由の分断 `Bundan` の文を含む）、`GuardCameraController.luau` の warn の文だけで、消えた文字列は書き換えた説明と返り値の前の形だけ。`d50b63b` は docs/shots の画像だけ、`a76b03a`・`6460c12` は `docs/i18n` だけ、`891eb4f`・`c7c3f5a` は docs だけ）。画面の側は、`src/client` の `GuardCameraController.luau`・`InputController.luau`（ガードの始めのカメラ）と `NakamaTairyokuController.luau`（仲間の体力バー。`Frame` と `UIStroke` だけで、`TextLabel` を作らない）が文字を出さないこと、`MinimapController.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau`・`GekihaHyoji.luau`・`Ui.luau` は差分の `Text` と `placeLabel` の行が変わらず、スマホの小さい画面の判断を配置に渡すだけであることを確かめた。`src/shared` の `ChumokuNidan.luau` は移り先の選び方と注釈だけ、`SmallScreen.luau`・`TouchControls.luau`・`TouchLayout.luau`・`GekihaEnshutsu.luau`・`ShosaiWaku.luau` は判断・置き場所・注釈だけ、`GuardCamera.luau`・`GuardCounter.luau`・`NakamaTairyoku.luau`・`GeninKotai.luau`・`Rakuseki.luau`・`Hoshin.luau`・`Heitansen.luau`・`Damage.luau`・`Motions.luau`・`Config.luau` は計算・値・識別子・注釈だけであることを確かめた。ガードカウンター（`ActionService.luau`・`CombatService.luau`・`DamageService.luau`・`JoninKotaiService.luau`）と落石の岩（`RakusekiService.luau`・`ButaiService.luau`・`HoshinService.luau`・`GeninKotaiService.luau`・`ZoenService.luau`・`HeitansenService.luau`・`CollisionGroups.luau`）は、差分に Remote へ送る行が無く、Attribute へ書く行は窓口の `SetSumaho`・`SetNakamaTairyokuJibun` が書く Player の Attribute と、岩のモデルの `HeitansenGun`（前の `BlockedGun`。読む画面は無い）だけであることを確かめた。スマホの小さい画面の詳細の2段と固定札は、`e85a537` と `c7c3f5a` の `TouchLayout.compute` を横長の 560×240〜2600×1100（横 20・縦 10 刻みの 8205 通り）で Lune で流して比べ、PC の配置は同じ大きさの `TouchLayout.pcKoteiFudaOf`・`TouchLayout.pcButaiShosaiOf`・`GekihaEnshutsu.pcBashoOf` を比べた。詳細の2段に出る武将の場面は `ChumokuNidan.next` の移り先（`fallback`）で、落石の部隊と期限切れの知らせの場面は `ButaiService.luau` の `stepIwa`・`matchAll` と `Rakuseki.luau` の `kimeru` で確かめた。出典の行は、表の出典にあるファイルを `e85a537` と `c7c3f5a` で行ごとに突き合わせて確かめた。`c7c3f5a..a320a09` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は増えも消えもせず、`80a30e3` の落石地点の名札の2行目（`LabelSentaku.luau` の CHITEN の Rakuseki の setsumei）と墨帯の短い一文（`Hikei.luau` の Rakuseki の tanbun）の2つだけが変わった。ほかに増えたか変わった文字列は、窓口 `SetSumaho`・`DumpKotaiHaibun`・`DumpZoenWaku`・`DumpGundan`・`DumpRakuseki` の説明と、`ZoenService.luau` の出力の行（増援を出さない理由の、岩で道が塞がれている文）だけで、消えた文字列は書き換えた説明と、2つの文の前の形だけ。`3d64b85` は docs/shots の画像だけ、`086f1ab` は `docs/i18n` だけ、`9e83dd8`・`a320a09` は docs だけ）。画面の側は、`src/client` の `GuardCameraController.luau`・`InputController.luau`（ガードの始めのカメラの向き合わせを緊急回避で打ち切る）が文字を出さないこと、`MinimapController.luau`・`TouchControlsController.luau`・`LabelSentakuController.luau`・`Ui.luau` は注釈だけが変わったことを確かめた。`src/shared` の `SmallScreen.luau`・`TouchLayout.luau` は判断・置き場所・注釈だけ、`GuardCamera.luau`・`GeninKotai.luau`・`Hoshin.luau`・`Rakuseki.luau`・`KosenKumi.luau`・`Tanki.luau`・`Config.luau` は計算・値・識別子・注釈だけであることを確かめた。サーバーの `ButaiService.luau`・`JoninService.luau`・`RakusekiService.luau`・`HoshinService.luau`・`GundanService.luau`・`ZoenService.luau`・`GeninKotaiService.luau`・`ActionService.luau` は、差分に Attribute と Remote へ書く行が無いことを確かめた（窓口 `DumpButai` の返す値の `iwaHanare`・`iwaHanareAite` と記録の理由の `IwaMichi` は識別子）。スマホの小さい画面の詳細の2段と固定札は、`e85a537`・`c7c3f5a`・`a320a09` の `TouchLayout.compute` を、それぞれの `SmallScreen.isSumaho` の判定で横長の 560×240〜2600×1100（横 20・縦 10 刻みの 8205 通り）で Lune で流して比べ、PC の配置は同じ大きさと秘計の枚 0〜3 で `TouchLayout.pcKoteiFudaOf`・`TouchLayout.pcButaiShosaiOf`・`GekihaEnshutsu.pcBashoOf` を比べた。部隊の2行目の理由の場面は `Hoshin.luau` の `heitanViewOf`・`isKoritsu`・`rearLost`・`decideKoritsu` と、行き先へたどれないときの `stay("KeiroNashi")` で、交戦を解く場面は `ButaiService.luau` の `hanasuIwa` と `refreshKijun`（交戦終了の札の時刻）で確かめた。墨帯の短い一文の見積もりは、`a320a09` の `Sumiobi.pcOkibaOf`・`Sumiobi.touchOkibaOf`・`Sumiobi.setsumeiSizeOf` に上の決まりの幅を渡し、PC の窓 4368 通りとタッチの配置 8177 通りで Lune で流して、前の見積もり（落石の英語の 96・772 通り、伏兵の 648 通り、大喝の 192・878 通り、日本語の8つの 1〜272 通り）と同じ数が出ることを確かめてから数えた。出典の行は、表の出典にあるファイルを `c7c3f5a` と `a320a09` で行ごとに突き合わせて確かめた。`a320a09..bdfb6fe` も、`git diff` と `git log` で変更を見て、commit ごとの差分から日本語を含む文字列を拾い（テストを除く）、文字列の一覧の前後の差を比べた（画面に出る文は、`264a60f` の秘計の失敗の理由（`HikeiNotice.luau` の NearTeki）が1つ増え、`86f8b64` の伏兵部隊の札（`FukuheiService.luau` の「伏兵 {heisu}」）と爆破罠の札（`BakuhawanaService.luau` の「爆破罠」）の2つが消え、`86f8b64` の伏兵の説明と墨帯の短い一文（`Hikei.luau` の Fukuhei の description と tanbun）の2つが変わった。ほかに増えたか変わった文字列は、窓口 `SetSumaho`・`DumpFukuhei`・`DumpFukuheiSecchi`・`DumpHikeiHandan`・`DumpBakuhatsu`・`DumpGundan`・`DumpShikake`・`DumpJonin`・`DumpJoninAruki`・`SetAtozusari` の使い方・説明・返り値と誤りの文と、warn の文（`BakuhatsuController.luau`・`EnemyService.luau`・`JoninService.luau`）と、失敗の理由の型の注釈（`Hikei.luau` の NearTeki）だけで、消えた文字列は書き換えた説明と、消した2つの札と直した2つの文の前の形だけ。`95076e6` は docs/shots の画像だけ、`03ce53b`・`7787ae0`・`d2d017a` は `docs/i18n` だけ、`e16fe24`・`6d9acb5`・`8c60926` はテストだけ）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`86f8b64` のミニマップの×は `MinimapController.luau` の文字の無い Frame と UIStroke、`93a80ea` の爆発の現地の演出は `BakuhatsuController.luau` の文字の無い Part）と、`d6fc3eb` の `LabelSentaku.luau`・`LabelSentakuController.luau` は名札と兵糧庫の札を出すかだけを決めること（`HyorokoService.luau` の札の文は同じ）を確かめた。サーバーの差分の BillboardGui と TextLabel は、消した2つの札の行だけである。伏兵の期限切れの知らせが出なくなることは、`86f8b64` で `Config.luau` の Hikei 節の Duration から伏兵が外れ、Duration の無い秘計の効果は期限が切れない（`Hikei.luau` の期限が math.huge になり、`HikeiService.luau` の expire が期限切れの知らせを出さない）ことで確かめた。墨帯の短い一文の見積もりは、`a320a09` と `bdfb6fe` の `Sumiobi.pcOkibaOf`・`Sumiobi.touchOkibaOf`・`Sumiobi.setsumeiSizeOf` に上の決まりの幅を渡し、PC の窓 4368 通りとタッチの配置 8177 通りで Lune で流して、前の見積もり（伏兵の英語の 648 通りと日本語の 37 通り、落石の英語の 503 通りと日本語の 12 通り、ほかの日本語の6つの通り数）と同じ数が出ることを確かめてから数えた。出撃前の秘計の札の説明の行の数は、上の決まりの幅で語ごとに折り返し、前の見積もり（印のある説明の6行の英語の行の数と、対処案の短い訳の4つの行の数）が出る欄の幅を確かめてから数えた（欄の幅の取り方で、伏兵の説明は4行か5行に分かれる）。出典の行は、表の出典にあるファイルを `a320a09` と `bdfb6fe` で行ごとに突き合わせて確かめた。`bdfb6fe..c79a288` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `bdfb6fe` と `c79a288` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列は、窓口 `DumpHikeiMejirushi`（`HaichiService.luau`。#124 の `a03a9f5`）と `DumpJonin`（`JoninService.luau`。#113 の `f86b9e7`）の説明の2つだけで、増えた文字列も消えた文字列も無い（どちらも2333行）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`724feaf` はミニマップの層の並び、`4ba8f7e`・`0d8e48d` は兵糧庫の札の BillboardGui の Enabled を合わせる関数、`MichiShoheki.luau`・`Atozusari.luau` は判定と数え方だけ）を確かめた。大火計の地域の選び方は `HaichiService.nearestDaikakeiChiiki` と `MichiShohekiService.kasanaru` で、名札の今使える秘計の地点は `LabelSentaku.usable`（持ち込みと距離だけで決める）と `LabelSentakuController.luau` の呼び出しで、伏兵の設置を断る判定の地点は `FukuheiService.secchiIchiOf` で確かめた。出典の行は、表の出典にあるファイルを `bdfb6fe` と `c79a288` で行ごとに突き合わせて確かめた。`c79a288..d720ceb` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `c79a288` と `d720ceb` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列と増えた文字列は、窓口 `DumpFukuhei`（`FukuheiService.luau`。#114 の `abcf9a4`）・`DumpGundan`・`DumpZoenKotai`（`GundanService.luau`。#181 の `55f1f16` と #114 の `d720ceb`）・`SetJoninPosition`（`JoninService.luau`。#114 の `fe3aa00`）の説明と、`ZoenService.luau` の出力の文（`d720ceb`。`GundanService.luau` の `[Gundan]` の print）だけで、消えた文字列は無い（2333行から2355行）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`LabelSentakuController.luau` は名札の今使える地点を決める入力、`LabelSentaku.luau`・`MichiShoheki.luau`・`Fukuhei.luau`・`Hoshin.luau`・`Zoen.luau`・`ActionState.luau` は判定だけ）を確かめた。名札の今使える秘計の地点は `LabelSentaku.usable`・`LabelSentaku.tsukaeru` と `LabelSentakuController.luau` の呼び出しで、伏兵の奇襲のきっかけは `Fukuhei.kishuOf` と `FukuheiService.luau` が渡す見通しの関数で、走る増援の部隊の理由は `ZoenService.luau` の `ButaiService.setRiyu` と、増援の部隊を段にも交戦の相手にも出さないこと（`ButaiService.startKosen` と交戦を数える部隊から増援を除く処理、`MinimapController.luau` の段に出す武将）で確かめた。出典の行は、表の出典にあるファイルを `c79a288` と `d720ceb` で行ごとに突き合わせて確かめた。`d720ceb..16245b4` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `d720ceb` と `16245b4` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列と増えた文字列は、窓口 `DumpAction`（`ActionService.luau`。#56 の `8c3c065`）・`DumpFukuhei`・`DumpFukuheiSecchi`（`FukuheiService.luau`。#114 の `1feab9c`・`16245b4`）・`DumpGundan`・`DumpZoenKotai`（`GundanService.luau`。#114 #181 の `e56b54d`）の説明と、`GundanService.luau` の決着の出力の文と、その文と `DumpGundan` の値にだけ使う増援の待ちの1行の文（`ZoenMachi.luau`。`e56b54d`）と、押す・離すの確認用の記録の文（`InputController.luau` の Attribute の `OshiteKiroku`。#56 の `bc75f79`）だけで、消えた文字列は窓口の説明の書き換えの前の行だけである（2355行から2395行）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`InputController.luau`・`TouchControlsController.luau` は Attribute に書く値、`InputHolders.luau` の入力の名前と `ZoenMachi.luau` の種類と解け方は識別子、`ActionState.luau`・`KinkyuKaihi.luau`・`Damage.luau`・`Atozusari.luau`・`Fukuhei.luau`・`Hoshin.luau`・`Zoen.luau` は判定だけ）を確かめた。伏兵の奇襲のきっかけは `Fukuhei.kishuOf` と `FukuheiService.luau` が渡す見通しの関数で、追撃の交戦は `Fukuhei.tsuigekiOf` の `hajimeru` と `FukuheiService.luau` の `stepTsuigeki` で、伏兵の設置を断る判定は `Fukuhei.secchiAiteOf` と `FukuheiService.luau` の `secchiInputOf`（敵軍の秘計の判断も同じ `FukuheiService.secchiFukaOf`）で、部隊を失った上忍の行き先は `Hoshin.luau` の `massugu` と、待つ理由（`Hoshin.decideJonin` の `KeiroNashi`・`Kiken`）と、2行目を組む `ButaiJotai.joninShosaiOf` で確かめた。出典の行は、表の出典にあるファイルを `d720ceb` と `16245b4` で行ごとに突き合わせて確かめた。`16245b4..a6d1bfa` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `16245b4` と `a6d1bfa` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列と増えた文字列は、窓口 `Action`・`DumpAction`（`ActionService.luau`。#56 の `e3806d5`・`cc358a0`）・`DumpFukuhei`（`FukuheiService.luau`。#114 の `4908a26`）・`DumpJonin`（`JoninService.luau`。`4908a26`）の説明と、窓口 `Action` の返す文と、`LogAction` で出す受け取った行動の出力の文（`ActionService.luau` の `[Action]` の print の「送り直し」。`cc358a0`）だけで、消えた文字列は窓口の説明と返す文と出力の文の書き換えの前の行だけである（2395行から2405行）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`InputController.luau` は `Remotes.Action` に添える送り直しの印、`Tanki.luau` の隔てたものの `Iwa`・`Kabe` は識別子、`ActionState.luau`・`Actions.luau`・`KinkyuKaihi.luau`・`Fukuhei.luau`・`Tanki.luau`・`MichiShoheki.luau` は判定だけ）を確かめた。伏兵の追撃で将を削るかは `Tanki.tsuigekiSemeOf` と `JoninService.luau` の `fightTsuigeki`・`saegiruOf` で、単騎の上忍の戦う相手は `Tanki.aiteOf` の `kabe` と `fightTanki` で、追撃をやめる秒は `Fukuhei.tsuigekiOf` の `honninSaegirare` と `FukuheiService.luau` の `stepTsuigeki` で、単騎の上忍の詳細が戦う相手を書かないこと（`JoninService.luau` が上忍の Attribute の `Jotai` に書くのは理由のコードだけで、`ButaiJotai.joninShosaiOf` は動きの理由と目指す拠点か待つ様子を書き、単騎の戦いは部隊の `Kosen` に入らない）と、上忍の軍団の知らせ（`GundanNotice.kindOf`・`GundanNotice.kindFor`、`GundanService.luau`）が将の撃破で移った軍団の様子から出ることで確かめた。上忍のデータの歩きは `MichiShoheki.aruku` の `fusagiTKasume` で確かめた。出典の行は、表の出典にあるファイルを `16245b4` と `a6d1bfa` で行ごとに突き合わせて確かめた。`a6d1bfa..299ca05` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `a6d1bfa` と `299ca05` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列と増えた文字列は、窓口 `DumpFukuhei`（`FukuheiService.luau`。#113 の `299ca05`）の説明だけで、消えた文字列は窓口の説明の書き換えの前の行だけである（2405行から2408行）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は変わっておらず、`Fukuhei.luau` は判定だけ）を確かめた。伏兵の奇襲のきっかけは `Fukuhei.kishuOf` の候補を並べる `kohoOf` と `FukuheiService.luau` の `unitOf`（部隊ごとに `ButaiService.zoenOf` を添える）で、伏兵の実発火の帯を奇襲したときだけ設置した本人のプレイヤーへ送ること（`FukuheiService.luau` の `kishu` の `HikeiService.hakka`）と、奇襲で交戦を始める相手（`ButaiService.startKosen`）と、増援の部隊を段に出さないこと（`MinimapController.luau` の段に出す武将）で確かめた。出典の行は、表の出典にあるファイルを `a6d1bfa` と `299ca05` で行ごとに突き合わせて確かめた。`299ca05..3558c8c` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `299ca05` と `3558c8c` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列・増えた文字列・消えた文字列は無かった（2408行のまま。`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`ActionService.luau`・`KyotenService.luau`・`MichiShoheki.luau` の行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`GekihaHyoji.luau` は札を消す呼び出し、`GekihaEnshutsu.luau` の足した2つ目の返り値は真偽、`MichiShoheki.luau` は判定だけ）を確かめた。連続撃破の札を消す場面は `GekihaEnshutsu.observe` の2つ目の返り値と `GekihaHyoji.luau` の `onGekihasu`・`endRenzoku`・`fadeTag`（札を置けないタッチの画面の並びの枠も消す）で、取った拠点の耐久の見せ方は `Kyoten.displayTaikyu`（端数を切り上げる）と `LabelSentaku.taikyuWariaiOf` で、上忍のデータの歩きは `MichiShoheki.aruku` の `fusagiTKasume` と、`JoninService.luau` の部隊へ戻る歩き（`walkBack`）と部隊を失った上忍の帰還の歩き（`walkKikan`）で確かめた。出典の行は、表の出典にあるファイルを `299ca05` と `3558c8c` で行ごとに突き合わせて確かめた。`3558c8c..5c89cb4` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `3558c8c` と `5c89cb4` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列と増えた文字列は、窓口 `SetKariYoyaku`・`DumpHeiryoku` の使い方・説明・返す文と誤りの文と、出力の `[Saishutsugeki]` の行（`SaishutsugekiService.luau`。#179 の `20661ef`・`5c89cb4`）、窓口 `DumpHeitansen` の説明（`HeitansenService.luau`）と、`SetHonjinBunri`・`SetHonjinShubiTsuiseki`・`SetShuryoGeigeki` の説明と返す文（`HonjinBunriService.luau`。#134 の `9933d4d`）だけで、消えた文字列は窓口の説明と返す文の書き換えの前の行だけである（2408行から2426行。`ButaiService.luau`・`FukuheiService.luau`・`JoninService.luau`・`RakusekiService.luau`・`GekihaEnshutsu.luau`・`Saishutsugeki.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は変わっておらず、`Saishutsugeki.luau` の足した結果の `YoyakuMachi` と `Rakuseki.luau` の隔てたもの `Iwa`・`Kabe` は識別子、`GekihaEnshutsu.luau`・`Heitansen.luau`・`Tanki.luau` は置き場所と判定だけ）を確かめた。兵力0の負けの場面は `Saishutsugeki.fukki`（予約していない兵力が無く、ほかの人の予約が残れば `YoyakuMachi`）・`Saishutsugeki.machiKaijo` と、`SaishutsugekiService.luau` の `respawn`・`saihantei`・`onHeiryokuZero`・`publishHeiryoku`・`onPhaseChanged` で、兵站線の線と末端は `Heitansen.gunOf`・`Heitansen.isMattan` と、それを読む `MinimapController.luau` の線の色（つながりの Attribute の `Heitansen`）と `HikeiHandan.luau` の落石・兵糧庫の判断（`HikeiHandanService.luau` の `rakusekiAround`・`mattan`）で、壁越しの交戦は `Rakuseki.saegiriOf`・`Rakuseki.hedateOf`・`Rakuseki.hedateKumiOf` と、`ButaiService.luau` の `saegiruOf`・`matchAll`・`startKosen`・`hanasu` で、連続撃破の札の置き場所は `GekihaEnshutsu.touchBashoOf`・`GekihaEnshutsu.fudaOkibaOf` と `GekihaHyoji.luau`（並びの枠の決まりは `HikeiNoticeController.luau` の `DaiEnshutsu.gekihaWakuOf`。節目を墨帯に出すかは `SumiobiHyoji.okibaOf`）で、単騎の上忍の相手は `JoninService.luau` の `fightTanki` で確かめた。出典の行は、表の出典にあるファイルを `3558c8c` と `5c89cb4` で行ごとに突き合わせて確かめた。`5c89cb4..d15ceb2` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `5c89cb4` と `d15ceb2` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。増えた文字列は、奪回の動きの理由（`ButaiJotai.luau` の `IDOU.Dakkai`。#102 の `1a93998`）と、窓口 `WarpJonin` の使い方・説明・返す文と誤りの文と `DumpHoshin` の説明（`HoshinService.luau`。#102 の `9b07db2`）、窓口 `DumpJoninKotai` の説明（`JoninKotaiService.luau`。#99 の `db99a36`）、窓口 `DumpJonin` の説明（`JoninService.luau`。#102 の `29d52ed`）だけで、消えた文字列は窓口の説明の書き換えの前の行だけである（2426行から2440行。`Hanno.luau`・`ButaiService.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（奪回の2行目の「 → 」は前からの組み方。`src/client` は `GekihaHyoji.luau` の注釈と `NakamaTairyokuController.luau` の文字の無いバーの向きだけで、`Kotaisen.luau` の反応の状態 `Flinch`・`Air`・`Down`・`GetUp` と `TankiSenjo.luau` の相手の種類 `Butai`・`Jonin` は識別子、`Trajectory.luau`・`Atozusari.luau`・`Tanki.luau`・`TouchLayout.luau` は軌道と判定と置き場所だけ）を確かめた。奪回の場面は `Hoshin.luau` の `decideDakkai`・`decide`・`decideTanki` と `ButaiJotai.luau` の `jotaiText`・`joninJotaiText` で、防衛の迎え撃ちの道筋と行き先の名前は `Hoshin.luau` の `boeiGeigeki`・`geigekiTanki` と `HoshinService.luau` の `apply`・`ButaiService.setGeigekiAite`・`ButaiService.luau` の `ikisakiOf` で、敵軍の単騎の上忍の撤退は `Hoshin.decideTanki` の `prevKyoten` と `HoshinService.luau` の `trackJoninKyoten`・`trackKyoten` で、単騎の上忍の相手は `TankiSenjo.step` と `JoninService.luau` の `fightTanki` で確かめた。PC の詳細の2段と固定札は、`5c89cb4` と `d15ceb2` の `TouchLayout.pcButaiShosaiOf`・`TouchLayout.pcKoteiFudaOf` を、幅 400〜2000 ピクセル・高さ 450〜800 ピクセル（1ピクセルごと。800〜1200 は10ピクセルごと）・秘計の枚 0〜3 で Lune で比べた。出典の行は、表の出典にあるファイルを `5c89cb4` と `d15ceb2` で行ごとに突き合わせて確かめた。`d15ceb2..3987c00` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `d15ceb2` と `3987c00` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く）。変わった文字列と増えた文字列は、窓口 `DumpKosen` の説明（`ButaiService.luau`）と `DumpJonin` の説明（`JoninService.luau`。どちらも #102 の `b438540`）だけで、消えた文字列は窓口の説明の書き換えの前の行だけである（2440行から2442行。`ButaiJotai.luau`・`JoninKotaiService.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は変わっておらず、`ButaiJotai.luau` の足した `NAKA_SEME` は動きの理由の識別子の組で、拠点の中の待機の2行目の「 → 」は前からの組み方、`Kosen.luau`・`Tanki.luau`・`TankiSenjo.luau`・`Atozusari.luau` は割合と判定だけ、`TouchLayout.luau` は注釈だけ）を確かめた。相手の拠点の中で攻め続ける部隊の2行目は `ButaiJotai.luau` の `jotaiText`（`NAKA_SEME`）と、`d5ec737` の `ButaiJotai.spec.luau`・`Hoshin.spec.luau` の件（着いた後も判断が同じ理由と拠点を返す）で、同じ部隊の押す力の分け方は `Kosen.wariaiOf`・`Kosen.senjoPush`・`TankiSenjo.step`・`TankiSenjo.kazuOf` と、`ButaiService.luau` の `kosenAiteSuOf`・`JoninService.luau` の `fightTanki`・`tsuigekiSemeru` で、単騎の上忍の個体の反応は `JoninKotaiService.luau` の `semeAtaru`・`onDamaged` で確かめた。PC の詳細の2段と固定札は、`587125a` の数え直し（幅 248〜399 にも同じ窓が続く）を受けて、`5c89cb4` と `d15ceb2` の `TouchLayout.pcButaiShosaiOf`・`TouchLayout.pcKoteiFudaOf` を、幅 100〜399 ピクセル・高さ 300〜1200 ピクセル（1ピクセルごと）・秘計の枚 0〜3 で Lune で比べ足し（幅 248 より狭い窓は変わらない）、同じ範囲で `d15ceb2` と `3987c00` が同じ結果になることも確かめた。出典の行は、表の出典にあるファイルを `d15ceb2` と `3987c00` で行ごとに突き合わせて確かめた。`3987c00..a3fb2eb` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `3987c00` と `a3fb2eb` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`6b0b92d` は docs/i18n だけ、`f07fd67`・`7255dcd`・`3a48605` は docs/shots の画像だけ）。変わった文字列と増えた文字列は、窓口 `DumpFukuhei` の説明（`FukuheiService.luau`）と `DumpJonin` の説明（`JoninService.luau`。どちらも #102 の `684223b`）だけで、消えた文字列は窓口の説明の書き換えの前の行だけである（2442行から2444行。`ButaiJotai.luau`・`ButaiService.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は変わっておらず、`ButaiJotai.luau` の `NAKA_SEME` を呼び直した `NAKA_TSUZUKE` は動きの理由の識別子の組で、足した `Kyuen` は前からある動きの理由のコード、拠点の中の待機の2行目の「 → 」は前からの組み方、`Kosen.luau`・`Tanki.luau`・`TankiSenjo.luau`・`Atozusari.luau` は押す力と判定だけ）を確かめた。救援の拠点の中で救援を続ける部隊の2行目は `ButaiJotai.luau` の `jotaiText`（`NAKA_TSUZUKE`）と、`e90ec0b` の `ButaiJotai.spec.luau`・`Hoshin.spec.luau` の件（救援が要る間は着いた後も判断が救援とその拠点を返し、要らなくなれば帰還・守備を返す）で、単騎の上忍を削る押す力から個体戦の担当の兵を除く計算は `Tanki.hidanRate`・`Tanki.kirikomiOf`・`Kosen.Side` の `kirikomi` と、`ButaiService.luau` の `kirikomiOf`・`JoninService.luau` の `fightTanki`・`fightTsuigeki` で、伏兵部隊への選び直しは `TankiSenjo.step` で確かめた。`f07fd67`・`3a48605` の画像（`docs/shots/102`）は、日本語の画面の詳細の2行目が「攻略 → 中央」「救援 → 中央」であることを見た。出典の行は、表の出典にあるファイルを `3987c00` と `a3fb2eb` で行ごとに突き合わせて確かめた。`a3fb2eb..771357b` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `a3fb2eb` と `771357b` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`bf00d4a` は docs/i18n だけ、`413db24` は README と `docs/design.md` だけ）。変わった文字列は、窓口 `DumpGundan` の説明（`GundanService.luau`。#181 #114 の `c302fd1`）と `DumpOugi` の説明（`CombatService.luau`。`771357b`）の2行だけで、増えた文字列と消えた文字列は無い（2444行のまま。`ActionService.luau`・`CombatService.luau`・`EnemyService.luau`・`JoninKotaiService.luau`・`StageService.luau` は行番号だけがずれた。`Config.luau` の Stage 節の Heiryoku の行は、値の 10 のまま行末の注釈だけが変わった）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は変わっておらず、`OugiHatsudo.luau` の足した `Dead` は奥義を出せなかった理由の識別子で窓口 `DumpOugi` にだけ出し、`Kotaisen.luau` の足した `saishoOf` は時刻の計算だけ、`ButaiJotai.luau`・`Config.luau` は注釈の1行の書き換えだけ）を確かめた。選び直した下忍の個体の最初の斬りは `Kotaisen.saishoOf` と `EnemyService.luau` の `kirikomu`・`semeru` で、歩いて奈落へ落ちた上忍と首領の個体は `JoninKotaiService.luau` の `ochita`・`onFell`・`step`・`updateKotai` と、個体を出すたびに頭上の名札を書く行（`Appearance.setNameTagText`）で、倒れた体の奥義は `OugiHatsudo.rejectReason`・`ActionService.isAlive` と `CombatService.luau` の奥義の受付、奥義の本数の表示（`OugiHyoji.of` と、`HUDController.luau`・`TouchControlsController.luau` の `refreshOugi`）で確かめた。出典の行は、表の出典にあるファイルを `a3fb2eb` と `771357b` で行ごとに突き合わせて確かめた。`771357b..f23885f` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `771357b` と `f23885f` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`0fd8c13` は docs/i18n だけ）。変わった文字列は、窓口 `DumpShuryosen` の説明（`HonjinBunriService.luau`。#91 #134 の `d54b2bd`）、`LogSenkyoSerifu` の説明（`SenkyoSerifuService.luau`。#125 #138 の `1921c3f`）、`DumpZoenKotai` の説明（`GundanService.luau`。#181 #114 の `f23885f`）の3つで、どれも説明が1行ずつ延びた（2444行から2447行。消えた文字列は書き換えの前の行だけ。`EnemyService.luau`・`GeninKotaiService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`SelectionService.luau`・`ZoenService.luau`・`Ground.luau`・`SenkyoSerifu.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は変わっておらず、`Zoen.luau` の足した `Kabegoshi` は合流しなかった理由の識別子でどこにも出さず、`Kotaisen.luau` の `kireru`・`Jonin.luau` の `damageOf`・`Ground.luau` の `hasGroundAt`・`Jittaikaken.luau` の `modoshiSaki` は判定と計算だけ、`KaoGraphic.luau`・`SenkyoSerifu.luau` は冒頭の注釈だけ）を確かめた。敵軍の下忍の個体の斬りの間隔は `Kotaisen.kireru`・`Kotaisen.saishoOf` と `EnemyService.luau` の `updateEnemy`・`kirikomu`・`semeru` で、上忍と首領に与えたダメージは `Jonin.damageOf` と `JoninService.damage`・`JoninService.damaged` の使い先（`CombatService.luau` は当たったかだけ、`HonjinBunriService.luau` は首領戦の記録だけ、`JoninKotaiService.luau` は反応だけを見る）で、落ちている途中で消した個体の戻し方は `JoninKotaiService.luau` の `despawnModosu`・`step` と `Jittaikaken.modoshiSaki` で、リトライの確かめ直しは `SelectionService.revalidate` と、選択を残すかを決める `SelectionRules.keepsStage`・`SelectionRules.keepsStory`・`SelectionRules.checkStageId`、新規の進行の開放済み（`Progress.firstStages`）、今の定義表（`Stages.luau` の第1ステージは伊賀1だけで、ほかは試験用ステージ）で、壁越しの合流は `Zoen.gouryuOf` の `kabegoshi` と `ZoenService.luau` の `saegiriOf`・`step` で確かめた。出典の行は、変わった16のファイル（テストを除く）が表の出典に行の番号つきで無いことと、表の出典にあるファイルが `771357b` と `f23885f` で変わっていないことを確かめた。`f23885f..9b64b6f` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `f23885f` と `9b64b6f` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`2289845` は docs/i18n だけ、`5489acb` は README と `docs/design.md` だけ）。変わった文字列は、窓口 `Finish` の引数と説明と返す文（`StageService.luau`。#109 #127 の `686e0dc`）だけで、引数と説明は勝敗ごとの理由を分けて書き、返す文は勝敗に合わない理由の文に替わった（2447行から2451行。`SerifuController.luau`・`HikeiHandanService.luau`・`JoninKotaiService.luau`・`SerifuService.luau`・`Config.luau`・`Serifu.luau`・`Shohai.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は `SerifuController.luau` だけが変わり、足した `SaigoSuteKazu`・`SuteKaisu` は確認用の Attribute の名前で画面に出さず、`Serifu.luau` の足した `leftBattle`・`discard`・`newBattleQueue`・`push`・`nextOf`・`isCurrent` は順番待ちの扱いだけ、`Shohai.luau` の `reasonsOf` は理由の並べ方だけ、`Kata.luau` の `ateruKohoOf` と `Config.luau` の `Saegirareru` は当たりの判定だけ、`Minimap.luau`・`ChumokuNidan.luau` と、サーバーの `ChohatsuService.luau`・`DaikatsuService.luau`・`HikeiHandanService.luau`・`KishinkaService.luau` は注釈だけ）を確かめた。戦闘中の台詞の後始末は `Serifu.leftBattle`・`Serifu.discard` と `SerifuController.luau` の `start`（`PartyClient.changed`・`showAll`・`discard`）で、窓口 `Finish` は `Shohai.reasonsOf` と `StageService.luau` の `registerDebugCommands` で、手裏剣打ちと衝撃波の当たりは `Kata.ateruKohoOf` と `JoninKotaiService.luau` の `fireHit`・`mitooshiOf` で、注目の移り先は `Minimap.nextChumoku`（今の注目がいなければ、カメラの向きの角度の中の武将を移り先より先にする）と `ChumokuNidan.next` で確かめた。出典の行は、表の出典にあるファイルを `f23885f` と `9b64b6f` で行ごとに突き合わせて確かめた。`9b64b6f..3f05891` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `9b64b6f` と `3f05891` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`ce38d49` は docs/i18n だけ、`f1f195c` はテストの名前だけ）。文字列の一覧は2451行から2453行になり、変わった文字列は、出撃前の秘計の欄の札（`HikeiSection.luau`。#144 #131 の `3f05891` で、キーボードとゲームパッドの「{slot}枚目  {key}」の行にタッチの「{slot}枚目」を足した）と、足したタッチの案内「{max}枚まで」（同じ commit）と、窓口 `SetChumoku` の説明（`MinimapService.luau`。#119 の `6fd1338` で、次の出撃の始まりにも戻ることを足して2行に分けた）だけだった（`SelectionController.luau`・`HikeiSection.luau`・`ActionService.luau`・`KyotenService.luau`・`MinimapService.luau` は行番号もずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は、`HikeiSection.luau` の案内と札のほか、`SelectionController.luau` の足した `shouldShow` は拒否を捨てるかの判定だけ、`MotionController.luau` はトラックの扱いだけ、`MinimapController.luau` は注釈だけ。`src/shared` の `Motions.luau` の足した `reusableTrackOf` はトラックの選び方だけ、`Minimap.luau` の `nextChumoku` は注目の移り先の決め方だけ、`ChumokuNidan.luau`・`Config.luau` は注釈だけ）を確かめた。タッチの表記は `HikeiSection.luau` の `slotLabel`・`hintText` と `Ui.isTouchInput`・`Ui.onTouchInputChanged` で、拒否を捨てるのは `SelectionController.luau` の `shouldShow` と `SelectionRejected` の受け口で、注目の移り先は `Minimap.nextChumoku`（今の注目がいなくなったら移り先へすぐ移し、カメラの向きの角度の中の別の武将へは猶予の後に移る）と `ChumokuNidan.next` で、指定の解除は `MinimapService.luau` の `StageService.started` で、先行入力を捨てるのは `ActionService.luau` の Heartbeat と `acceptsBattleInput` で、救援数は `KyotenService.luau` の `kogekiJoninKa`・`needsKyuen`・`creditKyuen`・`onJoninDefeated` で確かめた。出典の行は、表の出典にあるファイルを `9b64b6f` と `3f05891` で行ごとに突き合わせて確かめた。`3f05891..84fc2ee` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `3f05891` と `84fc2ee` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`33ab850` は docs/i18n だけ、`84fc2ee` は `CONTEXT.md` と README だけ、`6c76984` は `docs/design.md` とテストの注釈と名前だけ）。文字列の一覧は2453行のままで、変わった文字列は無かった（`SelectionController.luau`・`GekihaHyoji.luau`・`BakuhawanaService.luau`・`KyotenService.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は、`GekihaHyoji.luau` の `refreshActive` に足した秘計の帯を止める2行（`DaiEnshutsuKanri.owaru`・`SumiobiHyoji.tomeru`）と注釈、`SumiobiHyoji.luau` の注釈、`SelectionController.luau` の `modoru`・`shutsugekiHe` から消した Cursor の音の2行と注釈だけ。`src/shared` はテストの注釈と名前だけ。サーバーの `KyotenService.luau` の足した `kyuenGekihaKa` は救援数に数えるかの判定だけ）を確かめた。秘計の帯の止め方は `GekihaHyoji.refreshActive`・`GekihaHyoji.isActive` と `SumiobiHyoji.tomeru`・`finish` で、出撃前の画面の音は `SelectionController.luau` の `modoru`・`shutsugekiHe` と `Ui.onSelectionMoved` で、救援数は `KyotenService.luau` の `kyuenGekihaKa`・`creditKyuen` と、`BakuhawanaService.luau` の `explode`・`DaikakeiService.luau` の `activate` で確かめた。出典の行は、表の出典にあるファイルを `3f05891` と `84fc2ee` で行ごとに突き合わせて確かめた。`84fc2ee..46eabd8` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `84fc2ee` と `46eabd8` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`25ff18e` は docs/i18n だけ、`291106c` は `kensho/meshy-rig` と `docs/shots` だけ）。文字列の一覧は2453行から2454行になり、変わった文字列は #134 の `5418364` の窓口 `DumpKyoten` の説明の直し（攻める軍の数 `kogeki` から撤退か突破で動いている相手の部隊と上忍を除くことと、除いた数 `kogekiTettai`。1行を2行に分けた）だけで、消えた文字列は書き換えた説明の前の形だけだった（`HikeiNoticeController.luau`・`GekihaHyoji.luau`・`KyotenService.luau` は、ほかに行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は、`HikeiNoticeController.luau` の足した `seiatsuOf`・`seiatsuKesu` とその登録の行と注釈、`GekihaHyoji.luau` の足した `onHazureru` と、`refreshActive` で渡された関数を呼ぶ3行と注釈だけ。`src/shared` は `Kyoten.luau` の足した `Kyoten.seiatsuShozokuOf`（部隊 ID を返す）と注釈と、テストだけ。サーバーの `KyotenService.luau`・`HoshinService.luau` の足した関数は、攻める軍に数えるかと、取り返した拠点の所属の拠点兵を決める判定だけ）を確かめた。拠点制圧の知らせの消し方は `GekihaHyoji.refreshActive`・`GekihaHyoji.onHazureru` と `HikeiNoticeController.luau` の `seiatsuKesu`・`stopKazari`・`remove` で、攻める軍は `KyotenService.luau` の `kogekiCountOf`・`kogekiJoninKa`・`needsKyuen` と、`HoshinService.luau` の `isJoninTettaiIdo`・`kyotenInputs` と `Hoshin.needsKyuen`、`GundanService.luau` の再起先の候補（`Gundan.saikisakiOf` の安全）で、所属の拠点兵は `KyotenService.luau` の `afterSeiatsu`・`seiatsuShozokuOf` と `Kyoten.seiatsuShozokuOf`・`HoshinService.isShubiTanto` で、守備の部隊の名前は `ButaiService.luau` の配置と補充の部隊の名付けと `ButaiJotai.nameOf` で確かめた。出典の行は、表の出典にあるファイルを `84fc2ee` と `46eabd8` で行ごとに突き合わせて確かめた。`46eabd8..edfacce` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `46eabd8` と `62fd618` と `edfacce` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`b6b5d56`・`0e2dad8`・`edfacce` は `docs/shots` だけ、`83fa073` は `docs/i18n` だけ、`1479b15` は `kensho/meshy-rig` だけ、`35cce10` の `src/` は `Motions.luau` の注釈だけ）。文字列の一覧は2454行から2453行になり（`62fd618` から `edfacce` までは同じ）、消えた文字列は #119 の `62fd618` で書き換えた上忍の部隊名の文（`ButaiJotai.luau` の `nameOf` の `{joninName}の部隊`。`return joninName` になり、日本語を含む文字列でなくなった）だけで、足した文字列と変わった文字列は無かった（`DaikatsuService.luau`・`Config.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は `MinimapController.luau` の注釈の1行だけ。`src/shared` は `ButaiJotai.nameOf` の返す値の1行と注釈、`Appearance.luau` の骨の体の頭と右手の骨を引く関数と名札・体力バー・武器の付け方（名札の文と大きさは同じ）、`Config.luau` の Appearance 節（BoneHeadLift）と、テストだけ。サーバーの `ButaiService.luau` は注釈の1行、`DaikatsuService.luau` は動揺の札を付ける頭を `Appearance.headOf` で引く書き換えで、札の文「動揺」は同じ）を確かめた。上忍の部隊名は `ButaiJotai.nameOf` と、名前を決める `ButaiService.luau` の `Characters.senjoNameOf`・`displayNames` と、交戦と迎え撃ちの相手の名前を引く `ButaiService.displayNameOf` で、名札と動揺の札は `Appearance.headOf`・`Appearance.isBoneBody` と `DaikatsuService.luau` の `addLabel` で確かめた。出典の行は、表の出典にあるファイルを `46eabd8` と `edfacce` で行ごとに突き合わせて確かめた。`edfacce..99f3d65` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `edfacce` と、`src/` を変えた6つの commit（`aacdf35`・`83dea12`・`674596b`・`58c8217`・`0e7f612`・`99f3d65`）で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`57e3172` は `docs/i18n` だけ、`ed1b394`・`f0f05ee` は `kensho/meshy-rig` だけ、`92c0109` は README だけ）。文字列の一覧は2453行から2473行になり（`aacdf35` で2466行、`83dea12` で2469行、`674596b` で2472行、`58c8217` で2473行、`0e7f612` と `99f3d65` は2473行のまま）、足した文字列と変わった文字列は、窓口の説明と返す文と誤りの文（`ActionService.luau` の `SetMotion`・`DumpMotions`・`DumpMotionPlay` と、`SetMotion` の返す文に入る体の名前の表 `bodyNames`、`ProgressService.luau` の `RecordClear`、`StageService.luau` の `SetPartySize`、`EnemyService.luau` の `SpawnNpc`、`JoninKotaiService.luau` の `DumpJoninKotai`）と、配置の目印の重なりの警告（`Haichi.compareMejirushi` の2つは warn と窓口 `DumpHaichi` の `warnings` に、`HaichiService.luau` の経由点の重なりは warn に出る。`0e7f612` で、つながりの目印の2つの warn の「の」の重なりを直した）と、`Motions.luau` の注釈の1行だけで、消えた文字列は書き換えた前の形だけだった。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は `MotionController.luau` の、行動のモーションを体ごとに `Motions.chooseAction` で選ぶ書き換えと注釈だけ。`src/shared` は `Motions.luau` の体ごとの ID の表（足した `Motions.BoneBukishu`・`Motions.BoneOugi`）と選ぶ関数（`chooseAction`・`chooseKata`・`contentOf`。返すのは `rbxassetid://` か一時 ID の文字列と区間）、`Appearance.luau` の `motionBodyOf`（`"R15"` か `"Bone"` を返す）、`Haichi.luau` の目印の数え方、`Mejirushi.luau` の経由点の重なりの返し方と、テストだけ。サーバーの `ActionService.luau` の `99f3d65` の書き換えは、`timelineFor` が倒れた体で被弾の反応のほかの行動を始めない判定と注釈だけ）を確かめた。倒れた体の行動は `ActionService.luau` の `timelineFor`・`isAlive`・`getHumanoid` と、`ActionService.started` を受ける `CombatService.luau`（被弾の反応でコンボを戻すだけ）と、Attribute の `Action` を読むクライアントの `MotionController.luau`・`GuardCameraController.luau`・`KotaiFukaController.luau`（どれも文を出さない）で、目印の重なりは `HaichiService.luau` の `load`・`readTsunagari` と `Haichi.compareMejirushi`・`Mejirushi.sortKeiyuten` で確かめた。出典の行は、表の出典にあるファイルを `edfacce` と `99f3d65` で行ごとに突き合わせて確かめた。`99f3d65..1e764bc` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `99f3d65` と、`src/` を変えた3つの commit（`c87b3ba`・`0e6fdf9`・`68df85a`）と `1e764bc` で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`bd449b7` は `docs/i18n` だけ、`b33cd16`・`1e764bc` は `kensho/meshy-rig` だけ、`dbb2d99`・`8cf1282` は `kensho/meshy-rig` と `docs/shots` だけ）。文字列の一覧は2473行から2480行になり（`c87b3ba` で2480行、`0e6fdf9`・`68df85a`・`1e764bc` は2480行のまま）、足した文字列は `c87b3ba` の `KaradaService.luau` の7つ（骨の体を組めなかったときの warn の1つ、窓口 `DumpKarada` の説明の2行、組めなかった理由の error の4つ。理由は `DumpKarada` の返す値の `error` と warn にだけ入る）だけで、変わった文字列と消えた文字列は無かった（`PlayerService.luau`・`Config.luau`・`Motions.luau` は行番号だけがずれた。`Config.luau` の5行には「範囲」の表の下忍と上忍の頭上の名前の2行が入る）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は `NafudaZurashiController.luau`・`NakamaTairyokuController.luau` が名札と仲間の体力バーの頭を `Appearance.headOf` で引き、頭の骨の位置を `WorldPosition` で読む書き換えと注釈だけ。`src/shared` は足した `Karada.luau`（型紙のフォルダ・部品・Attribute の名前と、関節と骨の名前の表と `jointsOf`・`rootLiftOf`）、`Config.luau` の Appearance 節（BoneHipHeight・BoneRootSize）、`Motions.luau` の骨の体の ID（`BoneBukishu.Shuriken`・`BoneOugi.Katon`）と注釈と、テストだけ。サーバーの `KaradaService.luau` は型紙から骨の体を組む処理と窓口、`PlayerService.luau` は骨の体の写しを `StarterCharacter` に置いて出す `loadCharacter` と注釈、`init.server.luau` は `KaradaService.start` の呼び出し）を確かめた。骨の体で出る人は `PlayerService.luau` の `loadCharacter`・`getCharacterId` と `KaradaService.bodyOf`・`Characters.DEFAULT_ID` で、名札・仲間の体力バー・「動揺」の札の付け先は `Appearance.headOf`・`Appearance.headLiftOf`・`Appearance.attachNameTag` と `DaikatsuService.luau` の `addLabel` と、2つのクライアントの書き換えで確かめ、型紙（`assets/karada/Jin.rbxmx`。`default.project.json` で `ServerStorage.Karada` に置く）に文字を出す部品が無いこと（Model 1・Part 1・Bone 23）は型紙の中身で確かめた。出典の行は、表の出典にあるファイルを `99f3d65` と `1e764bc` で行ごとに突き合わせて確かめた。`1e764bc..f7226f7` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `1e764bc` と、`src/` を変えた8つの commit（`3a5b69e`・`72f87df`・`df9b34c`・`d5e4c59`・`7cb7060`・`2c4f99f`・`299d52c`・`f7226f7`）で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`4240b64` は `docs/i18n` だけ）。文字列の一覧は2480行から2484行になり（`3a5b69e` で2480行、`72f87df` で2483行、`df9b34c` は2483行のまま、`d5e4c59` で2484行、`7cb7060`・`2c4f99f`・`299d52c`・`f7226f7` は2484行のまま）、足した文字列と変わった文字列は、`72f87df` の `EventSceneService.luau` の3つ（骨の体の役者の雛形を作れなかったときの warn の1つと、窓口 `DumpYakusha` の説明の2行）、`d5e4c59` の窓口 `DumpMotions` の説明（`ActionService.luau`。1行を書き換えて1行を足した）、`7cb7060` の配置の警告（`HaichiService.luau` の `readTsunagari` の、両端の Attribute の無いつながりの目印の warn の「の」の重なりを直した）だけで、消えた文字列は書き換えた前の形だけだった（`KaradaService.luau`・`EventSceneController.luau`・`PlayerService.luau`・`ActionService.luau`・`Motions.luau`・`Appearance.luau`・`Config.luau` は行番号だけがずれた。`Config.luau` の6行には「範囲」の表の下忍と上忍の頭上の名前の2行が入る）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は、`MotionController.luau` の倒れたときにその体のダウンのモーションを流す `playDeath`、`EventSceneController.luau` の骨の体の役者の待機と歩きのモーションを `Motions.locomotionContentOf` で引く書き換え、`NafudaZurashiController.luau`・`NakamaTairyokuController.luau` の頭の位置を `Appearance.headPositionOf` で求める書き換えと、注釈だけ。`src/shared` は足した `Appearance.headPositionOf`（返すのは位置）と `Motions.locomotionContentOf`（返すのは `rbxassetid://` の文字列）、`Config.luau` の Appearance 節の BoneFallMargin、`Motions.luau` の注釈と、テストだけ。サーバーの `KaradaService.luau` は倒れた骨の体を立っていた高さに残す `keepHeightOnDeath`、落ちた骨の体を倒す `watchFall`、組み終えた知らせ `assembled` と待たない `readyBodyOf`、`EventSceneService.luau` は骨の体の役者の雛形と窓口、`PlayerService.luau` は `loadCharacter` の待った後の確かめ、`ActionService.luau` は倒れた体の判定 `getHumanoid` と窓口 `DumpMotions`、`HaichiService.luau` は warn の1行）を確かめた。役者の名札は `EventSceneService.luau` の `boneTemplateOf` と `Appearance.attachNameTag`・`Appearance.headOf`・`Appearance.headLiftOf`、`EventSceneController.luau` の `createActor`・`hideCharacters` で、倒れた体の姿は `KaradaService.luau` の `keepHeightOnDeath` と `MotionController.luau` の `playDeath`、倒れたときに「動揺」の札を外す `DaikatsuService.luau` で、名札のずらしは `NafudaZurashiController.luau` の `kouhoOf` と `Appearance.headPositionOf` で、奈落の扱いは `KaradaService.luau` の `watchFall` と、`Humanoid.Died` を受ける `SaishutsugekiService.luau` の `watchCharacter`・`respawn`（倒れた記録の無い出現し直しは、戦闘の外の人と同じく兵力を使わない）で確かめた。出典の行は、表の出典にあるファイルを `1e764bc` と `f7226f7` で行ごとに突き合わせて確かめた。`f7226f7..72f24fb` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `f7226f7` と、`src/` を変えた2つの commit（`4cf4faf`・`72f24fb`）で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`e18e10a` は ADR 0007 と README・`docs/design.md`・`kensho/meshy-rig`・Skill だけ）。文字列の一覧は2484行から2485行になり（`4cf4faf` は2484行のまま、`72f24fb` で2485行）、足した文字列と変わった文字列は、`72f24fb` の `ActionService.luau` の窓口の文（`Action` の説明の1行と、送り直しを捨てたときに返す文と、`DumpAction` の説明の、1行を書き換えて1行を足した）だけで、消えた文字列は書き換えた前の形だけだった（`Appearance.luau`・`InputController.luau`・`ActionService.luau` は行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は、`NakamaTairyokuController.luau` の名札の中心を頭の向きで求め、寄せを頭の向きに直して書く `yose` と `headFrame` の書き換え、`InputController.luau` の注釈だけ。`src/shared` は足した `Appearance.headCFrameOf`（返すのは CFrame）と `Actions.isSaisouMushi`（返すのは真偽）、消した `KinkyuKaihi.isSaisouMushi`、`Actions.luau`・`KinkyuKaihi.luau` の注釈と、テストだけ。サーバーの `ActionService.luau` は `onAction` の送り直しを捨てる判定と、窓口 `Action`・`DumpAction`）を確かめた。仲間の体力バーは `NakamaTairyokuController.luau` の `yose`・`update` と `Appearance.headCFrameOf` で、名札の位置とずらしは `Appearance.luau` の `attachNameTag` と `NafudaZurashiController.luau` が変わっていないことで、チャージ攻撃のボタンの文は `TouchControlsController.luau` が変わっていないことで確かめた。出典の行は、表の出典にあるファイルを `f7226f7` と `72f24fb` で行ごとに突き合わせて確かめた。`72f24fb..f8b301a` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `72f24fb` と、`src/` を変えた4つの commit（`f4e1f4f`・`8cce92f`・`2bfc211`・`f8b301a`）で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`e55a40f`・`b8fb6fe`・`475e0be` は `docs/shots` だけ、`895f98b`・`febfc94` は `docs/i18n` だけ、`9be2d56` は `docs/design.md` だけ）。文字列の一覧は4つの commit のどれでも2485行のままで、足した文字列・変わった文字列・消えた文字列は無かった（`KaradaService.luau`・`Config.luau`・`Characters.luau`・`Appearance.luau`・`CombatService.luau` は行番号だけがずれた。`Config.luau` の5行には「範囲」の表の下忍と上忍の頭上の名前の2行が入る）。足した `KaradaIdo.luau`・`KaradaIdoController.luau`・`ShurikenMitame.luau` と、`Vfx.luau` に足した `Vfx.mitame` の日本語は注釈だけで、文字列はサービス・部品・状態の名前（`"Push"`・`"NageShuriken"`・`"Shuriken"`・`"Line"` など）だけである。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は、足した `KaradaIdoController.luau` の PreSimulation で HumanoidRootPart の水平の速さを書く処理と、`init.client.luau` の require と start の2行だけ。`src/shared` は足した `KaradaIdo.luau`（返すのは真偽と速さ）と `ShurikenMitame.luau`（返すのは秒・距離・角度）、`Config.luau` の Appearance 節の BoneIdoKasoku と判定の見た目 `Mitame`（型と、手裏剣セットの3段目の値）、`Characters.luau` の `bukiSouchaku`（型と刃の値）、`Appearance.attachBuki` の武器の ID の引き方と `Appearance.luau` の注釈と、テストだけ。サーバーの `KaradaService.luau` は注釈の2行、`CombatService.luau` は `doHit` で見た目を出す分かれ道と注釈、`Vfx.luau` は武器の手裏剣のモデルを写して飛ばす `shuriken` と `Vfx.mitame`）を確かめた。刃の右手の武器は `Appearance.attachBuki` と、出撃前の画面の武器の名前を `character.buki` から引く `CharacterSection.luau`（変わっていない）で、投げた手裏剣は `Vfx.luau` の `shuriken` が写す武器のモデル（`assets/weapons/Shuriken.model.json`。Model・Part・WedgePart・Weld・Attachment だけで、文字を出す部品は無い）と、`CombatService.luau` の `doHit` が見た目を出せたときだけ技の仮エフェクトを出さないことで確かめた。出典の行は、表の出典にあるファイルを `72f24fb` と `f8b301a` で行ごとに突き合わせて確かめた。`f8b301a..f82e21f` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `f8b301a` と、`src/` を変えた3つの commit（`d09ed2e`・`6384acf`・`f82e21f`）で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`57aff85`・`a29d165` は `docs/shots` だけ、`f624d83` は `docs/i18n` だけ）。文字列の一覧は3つの commit のどれでも2485行のままで、足した文字列・変わった文字列・消えた文字列は無かった（`Config.luau`・`Motions.luau` は行番号だけがずれた。`Config.luau` の5行には「範囲」の表の下忍と上忍の頭上の名前の2行が入り、`Motions.luau` の14行は引用符より後ろの注釈に日本語がある行である）。差分のうち注釈でない行に日本語は無く（`6384acf` の `Motions.luau` の1段目・3段目・5段目の行の日本語は、行の後ろの注釈）、足した文字列は判定の見た目の名前（`"Shuriken"`）だけである。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は変わっていない。`src/shared` は `Config.luau` の手裏剣セットの5段目・C5・C6 の判定の `Mitame` の16行と注釈の3行、`ShurikenMitame.luau` の注釈、`Motions.luau` の取得元の型 `MeshySource` の打つコマ `utsu` と `meshy` の引数（返すのは取得元の表）、1段目・3段目・5段目の区間の頭 `from` と `utsu` と注釈と、テストだけ。サーバーの `Vfx.luau`・`CombatService.luau` は注釈だけ）を確かめた。投げた手裏剣は、`Vfx.luau` の `shuriken` が写す武器のモデル（`assets/weapons/Shuriken.model.json`。変わっていない）を判定1つにつき1枚出すだけで、モーションは `Motions.luau` の区間の値が流す区間だけを決めることで確かめた。出典の行は、表の出典にあるファイルを `f8b301a` と `f82e21f` で行ごとに突き合わせて確かめた。`f82e21f..565ad16` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `f82e21f` と、`src/` を変えた6つの commit（`27a388f`・`81164a0`・`9fc42ab`・`102bafb`・`1d8f4a1`・`de4b985`）で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`057afa1` は `docs/i18n` だけ、`9781074`・`565ad16` は `docs/jin-kogeki.md` だけ）。文字列の一覧は `102bafb` まで2485行のままで、`1d8f4a1` で7行増えて2492行になった。増えた7行は、足した `Kiseki.luau` の技ごとの手足の部品の名前（`"RightHand"`・`"LeftFoot"` など）の行で、日本語は行の後ろの注釈（斬り払い・回し蹴りなどの技の名前）にあり、画面に出ない。ほかに足した・変わった・消えた文字列は無かった（`CombatService.luau`（`81164a0` と `1d8f4a1`）・`Motions.luau`（`9fc42ab`）・`Config.luau`（`1d8f4a1`）は行番号だけがずれた）。差分のうち注釈でない行に日本語は無く（`Kiseki.luau` の7行と、`9fc42ab` で書き換えた `Motions.luau` の12項目の行の日本語は、行の後ろの注釈）、足した文字列は、判定の見た目の名前（`"Kiseki"`・`"Kemuri"`・`"Shogeki"`）、手足の部品と骨の名前、手裏剣の様子の名前（`ShurikenMitame.jotaiOf` の `"Mada"`・`"Tobu"`・`"Owari"`）、確かめる用の Attribute の名前と値（手裏剣の `Nagete`・`Waza`・`Hassha` など、軌跡の `Waza`・`Yotei`・`Shitta`、`workspace.ShurikenMitame` の数）、部品の名前（`"Hibana"`・`"Kemuri"`・`"Shogeki"`）だけである。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` で足した `NageShurikenController.luau`・`KisekiController.luau` が作るのは、武器の手裏剣のモデルの写しと、手足の `Attachment`・`Trail` と、確かめる用の `Folder` だけで、`TextLabel`・`BillboardGui` などの文字の部品は無い。サーバーの `Vfx.luau` で足した煙・衝撃の輪・火花も `Part` だけ）を確かめた。窓口の説明と返す文、warn・print の文も足していない。出典の行は、表の出典にあるファイルを `f82e21f` と `565ad16` で行ごとに突き合わせて確かめた。`565ad16..4d0e7ac` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `565ad16` と、`src/` を変えた10の commit（`85cb383`・`19a92e3`・`26e757b`・`dd7f3c8`・`2854c3a`・`4bf0495`・`9f826d0`・`6ccf2d4`・`bece188`・`e0bc177`）で流して行番号を除いて比べ、差分のうち注釈でない行の日本語も拾った（テストを除く。`804538e` は `docs/i18n` だけ、`4d0e7ac` は `docs/shots` だけ）。文字列の一覧は2492行から、`85cb383` で1行、`26e757b` で9行、`2854c3a` で4行増えて2506行になり、`e0bc177` まで変わらなかった。増えた14行のうち画面に出るのは、タイトル画面のクレジット（`Kanki.luau` の `Kanki.CREDIT`。`26e757b`）だけである。ほかの13行は、`KaoGraphic.luau` の公式原画の型の注釈（NINJAMCP の ID の `"#001"` を引用符で書いた行。`85cb383`）、足した窓口 `SetKankiShiken` の使い方・説明・返す文と誤りの文の7行（`CombatService.luau`。`26e757b`）、`KankiKanri.luau` の print の文（`26e757b`）、直した窓口 `DumpEnemies`・`DumpJoninKotai` の説明の4行（`EnemyService.luau`・`JoninKotaiService.luau`。`2854c3a`）で、画面に出ない。変わった文字列と消えた文字列は無かった（`Config.luau`・`CombatService.luau`・`EnemyService.luau`・`JoninKotaiService.luau`・`Sounds.luau`・`Title.luau`・`TitleController.luau` などは行番号だけがずれた）。画面の側は、`src/client` と `src/shared` の差分の `Text` と `return` の行に、日本語を含まない画面の文字も増えていないこと（`src/client` は、`TitleController.luau` のクレジットの行（`Credit`。文は `Title.creditsOf` から引く）のほか、足した `KankiKanri.luau` は歓声の `Sound` と確かめる用の Attribute（`SaigoKanki`・`KankiKaisu` など）、`HokokuOtoKanri.luau` は鳴らす音の選び方、`KisekiController.luau` は手足の先の光と振り抜きの弧（`Part`・`Attachment`・`Beam`）と確かめる用の `Folder` と Attribute（`Kari`・`KariWaza`・`Ko`・`Waza` など）だけで、`TextLabel`・`BillboardGui` などの文字の部品は、クレジットの行のほかに足していない。`src/shared` は、`Kanki.luau` の歓声の素材の記録 `Kanki.SOZAI`（英字の素材の名前・配布元・使用条件と URL で、画面に出ない）と場面の名前、`Hirumi.luau`・`Furinuki.luau` の決め方の名前（`"Hirumu"`・`"Taisei"`・`"Taeru"`、`"Yoko"`・`"Tate"`・`"Harai"`・`"Tsuki"`）、`KaoGraphic.luau` の NINJAMCP の ID（`"#001"` など）と画像の置き場所、`Sounds.luau` の鳴らし始めの位置、`HokokuOto.luau` の歓声の場面と、テストだけ。サーバーの `Hanno.luau`・`Vfx.luau`・`CombatService.luau`・`EnemyService.luau`・`JoninKotaiService.luau` は、反応と仮エフェクトの出し方と窓口の文だけ）を確かめた。クレジットは、`Title.creditsOf` が歓声を使っている間だけ返し、`TitleController.luau` の `refreshCredit` がタイトル画面を開くたびに書くこと、歓声を使っているかは `Kanki.idOf`（窓口で試す ID か `Config.luau` の Kanki 節の Id）で決まり、`e0bc177` で Id に登録した ID を入れたことで確かめた。顔の画像は、`85cb383` で足した5枚の `kao.png`（`assets/faces`）を開いて、文字が無いことを見た。出典の行は、表の出典にあるファイルを `565ad16` と `4d0e7ac` で行ごとに突き合わせて確かめた。`4d0e7ac..8e87a00` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `4d0e7ac` と、`src/` を変えた3つの commit（`4144d53`・`ac4ff88`・`b89cf9c`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`bbe2c01` は README と `docs/design.md` だけ、`c751a5c` は `docs/i18n` だけ、`8e87a00` は `docs/jin-kogeki.md` と `docs/shots` だけ）。文字列の一覧は2506行から、`b89cf9c` で4行増えて2510行になった（`4144d53`・`ac4ff88` では変わらなかった）。増えた4行は、足した窓口 `SetKisekiHade` の説明・誤りの文・返す文（`DebugCommand.luau`。返す文の「派手な見た目」「今までの見た目」を含む）で、画面に出ない。変わった文字列と消えた文字列は無かった（`KyotenService.luau`（`4144d53`）・`CombatService.luau`（`ac4ff88`）・`DebugCommand.luau`（`b89cf9c`）・`Config.luau`（`ac4ff88`・`b89cf9c`）は行番号だけがずれた）。画面の側は、差分の注釈でない行の文字列が、窓口の4行と使い方の `[true|false]` のほかは英字の識別子（確かめる用の Attribute の名前の `Hade`・`KoHade`・`KoShime`・`Obi`・`ObiSaidai`・`Mitame`・`Zanko`・`ZankoShime`・`Issen` など、記録の Folder の `KogekiMitame`、決め方の `"Ren"`・`"Shime"`・`"Tsujo"`・`"Kasa"`・`"Shin"`・`"Mae"`、部品の型の名前、workspace の Attribute の `KisekiHade`）だけであることと、`src/client` で足した部品が `Attachment`・`Beam`・`Part`（`KisekiController.luau` の2層の弧の節の `Beam`、`NageShurikenController.luau` の残光の台と `Beam`）、サーバーの `Vfx.luau` で足した火花・一閃・煙の芯と筋・衝撃の輪と一閃が `Part` と記録の `Folder` だけで、`TextLabel`・`BillboardGui` などの文字の部品と、差分の `Text` の行は無いことを確かめた。`4144d53` は `KyotenService.luau` の板の厚み・浮かせる高さ・透明度の値だけで、板を出しているかを書く Attribute（`Ban`）と、板を出している間だけ名札を出す決まりは変えていない。出典の行は、表の出典にあるファイルを `4d0e7ac` と `8e87a00` で行ごとに突き合わせて確かめた。`8e87a00..c07f555` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `8e87a00` と、`src/` を変えた4つの commit（`e201512`・`5aa1882`・`0eb1a34`・`c07f555`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`d984bc2` は `docs/i18n` だけ、`5172f7e`・`85f10e6` は `docs/jin-kogeki.md` だけ、`4b01f27` は `docs/jin-kogeki.md` と `docs/shots` だけ）。文字列の一覧は2510行から、`5aa1882` で1行増えて2511行になった（`e201512`・`0eb1a34` では変わらず、`c07f555` ではその1行の注釈が変わった）。増えた1行は、`Kiseki.luau` の技ごとの手足の表のガードカウンターの行（`"RightHand"`）で、日本語は行の後ろの注釈（`5aa1882` の「受けた構えから払い返す」を、`c07f555` で「受けた構えから右の拳を前へ突き出す」に直した）にあり、画面に出ない。ほかに足した・変わった・消えた文字列は無かった（`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Kanki.luau`・`KankiKanri.luau`（`e201512`）・`CombatService.luau`・`Kiseki.luau`（`5aa1882`）・`Config.luau`（`5aa1882`・`c07f555`）・`Motions.luau`（`0eb1a34`）は行番号だけがずれた）。画面の側は、差分の注釈でない行の文字列が英字の識別子（歓声の場面の `"Fushime"`（`Kanki.BAMEN`・`GekihaEnshutsu.KANKI_BAMEN`）、鳴らした結果の `"Tome"`、確かめる用の Attribute の名前の `KankiTomeKaisu`・`KoKaeshi`・`Uke`・`UkeWaza`・`UkeDashita`・`Kaeshi`、受けの集中光の部品の名前の `UkeKasa`・`UkeShin`、判定の見た目の `"Kiseki"`、モーションの項目の `"GuardCounter"`、弧の面と出し方の `"Yoko"`・`"Tsuki"`）と、確かめる用の値（`UkeWaza` に書く体の名前と技）だけであることと、`src/client` で足した部品が受けの集中光の `Part`（Neon の玉）だけで、`TextLabel`・`BillboardGui` などの文字の部品と、差分の `Text` の行は無いことを確かめた。`e201512` は節目の音を鳴らす所（`GekihaHyoji.luau` の `narasu`）と歓声の場面と止め方だけで、節目の文と、文を墨帯・札・並びの枠に渡す決まりは変えていない。出典の行は、表の出典にあるファイルを `8e87a00` と `c07f555` で行ごとに突き合わせて確かめた。`c07f555..5a8585e` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `c07f555` と、`src/` を変えた5つの commit（`0cbe8cd`・`aeb3ee0`・`ac2f61d`・`81b26d5`・`521d68e`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`ea57f33` は README と `docs/jin-kogeki.md` と `docs/shots` だけ、`b02a85c` は `docs/i18n` だけ、`5a8585e` は `docs/jin-kogeki.md` と `docs/shots` だけ）。文字列の一覧は2511行から、`81b26d5` で5行増えて2516行になった（`0cbe8cd`・`aeb3ee0`・`ac2f61d`・`521d68e` では変わらなかった）。増えた5行は、足した窓口 `SetKemuriChosei` の説明・誤りの文・返す文と、返す文に入れる「重なりを抑えた版」「抑える前の版」と「。KisekiHade が false の間は今までの見た目」（`DebugCommand.luau`）で、画面に出ない。変わった文字列と消えた文字列は無かった（`Config.luau`（`0cbe8cd`・`aeb3ee0`・`ac2f61d`・`81b26d5`）・`CombatService.luau`・`DebugCommand.luau`（`81b26d5`）は行番号だけがずれた）。画面の側は、差分の注釈でない行の文字列が、窓口の5行と使い方の `[true|false]` のほかは英字の識別子（行動の `"Down"` と Attribute の `"Action"`、確かめる用の Attribute の名前の `Omomi`・`Mochiage`・`Okoshi`・`OmomiSaidai`・`Chosei`・`Shin`・`KemuriChosei`、判定の見た目の `"Kemuri"`、骨と部品を探す `"Bone"`・`"BasePart"`・`"LowerTorso"`・`"Humanoid"`、サービスと ModuleScript の名前、窓口の引数と比べる `"true"`・`"false"`、型を調べる `"string"` と弱い表の `"k"`）だけであることと、`src/client` で足した `KaradaDownController.luau` が骨の体の腰の骨（`Bone`）の `CFrame` を書くだけで部品を作らず、サーバーの `Vfx.luau` も煙の玉・芯と C4 の締めの火花の `Part` の値と出し方だけを変えて部品の種類を足しておらず、`TextLabel`・`BillboardGui` などの文字の部品と、差分の `Text` の行は無いことを確かめた。`521d68e` は `Kiseki.ugokuOf` が、軌跡を引く手足が表（`Kiseki.TEASHI`）に無い技（刀セットの技と刀セットのガードカウンター）で false を返すようにしただけで、仮の板（`Part`）を出すか軌跡を引くかの分かれ道であり、文字を出さない。出典の行は、表の出典にあるファイルを `c07f555` と `5a8585e` で行ごとに突き合わせて確かめた。`5a8585e..3d84eac` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `5a8585e` と、`src/` を変えた2つの commit（`c262d73`・`3d84eac`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`66781e2` は `docs/i18n` だけ）。文字列の一覧は2516行から、`c262d73` で4行増えて2520行、`3d84eac` で8行増えて2528行になった。増えた12行は、足した窓口 `SetCameraMode` の使い方・説明・誤りの文・返す文の4行と、`SetTablet` の使い方・説明（5行の連結）・誤りの文・返す文の8行（どちらも `ActionService.luau`）で、画面に出ない。変わった文字列と消えた文字列は無かった（`GuardCameraController.luau`・`ActionService.luau`（`c262d73`）と、`TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`Config.luau`・`ActionService.luau`（`3d84eac`）は行番号だけがずれた）。画面の側は、差分の注釈でない行の文字列が、窓口の12行のほかは英字の識別子（カメラの動かし方の Enum の名前の `"Default"`・`"Follow"`・`"Classic"`・`"UserChoice"`、窓口の引数と比べる `"follow"`・`"classic"`・`"auto"`、タブレットの判断の `"On"`・`"Off"` と Attribute の名前の `"Tablet"`・`"Sumaho"`・`"HikeiChiisai"`）だけであることと、足した部品と差分の `Text` の行は無いことを確かめた（`TextSize` の行は、タッチの秘計の枚の名前と「済」の文字の大きさを枚の形で決める書き換え）。文字の大きさと欄の幅が変わった部品は、`3d84eac` のタブレットのタッチの秘計の枚の名前と「済」の札だけで、上の見積もりの決まりで数え直した（「はみ出しの推定と対処案」）。タッチの配置の詳細の2段・固定札・秘計の知らせの並び・連続撃破の札は、`5a8585e` と `3d84eac` の `TouchLayout.compute`・`GekihaEnshutsu.touchBashoOf` を、横長の 560×240〜2600×1100（横 20・縦 10 刻みの 8205 通り）と、それを縦長に回した 8205 通りで Lune で流して比べた。出典の行は、表の出典にあるファイルを `5a8585e` と `3d84eac` で行ごとに突き合わせて確かめた。`3d84eac..d070362` も `git diff` で変更を見た。`src/client` は `GuardCameraController.luau` の注釈が1行増えただけ（表の出典に `GuardCameraController.luau` の行は無い）、`src/shared` は `TouchLayout.luau` の注釈（行の数は同じ）と `GuardCamera.spec.luau` だけで、表の出典の行と「範囲」の表の `Config.luau` の行はずれていない。`d070362..c6d4984` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `d070362` と、`src/` を変えた6つの commit（`f07b25e`・`ec9b159`・`84298c1`・`2eb322a`・`87f7b88`・`c6d4984`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`23a7286` は `AGENTS.md` と `docs/pm-policy.md` だけ）。文字列の一覧は2528行から、`f07b25e` で9行増えて2537行になった（`ec9b159`・`84298c1`・`2eb322a`・`87f7b88`・`c6d4984` では変わらなかった）。増えた9行は、足した窓口 `SetDeviceGiji` の使い方・説明（5行の連結）・誤りの文・返す文の8行（`ActionService.luau`）と、`TouchControls.luau` の `parseGiji` の注釈の1行（空の文字列の `""` より後ろに日本語がある）で、画面に出ない。`2eb322a` で、窓口 `SetTablet` の説明の3行が変わった（Studio で `SetDeviceGiji` の模擬の間もタッチの端末とみなすことを足した。行の数は同じ）。消えた文字列は無かった（`TouchControlsController.luau`（`f07b25e`・`2eb322a`）・`ActionService.luau`（`f07b25e`）・`KaradaService.luau`（`87f7b88`）は行番号だけがずれた）。画面の側は、差分の注釈でない行の文字列が、窓口の文のほかは英字の識別子（模擬の語の `"Touch"`・`"Keyboard"`・`"Tap"`・`"Small"`・`"Medium"`・`"Large"`、PreferredInput の `"KeyboardAndMouse"`、タブレットの根拠の `"On"`・`"NoKeyboard"`・`"Datta"`、Attribute の名前の `"DeviceGiji"`・`"TabletKonkyo"`・`"DisplaySize"`、変化を見るプロパティの名前の `"PreferredInput"`・`"KeyboardEnabled"`・`"TouchEnabled"`・`"ViewportDisplaySize"`、模擬の値をつなぐ `","`・`"[^,]+"`、型を調べる `"string"`・`"EnumItem"`、窓口の引数と比べる `"off"`、`87f7b88` の部品を探す `"HumanoidRootPart"`・`"Humanoid"`・`"BasePart"`・`"Weld"`）だけであることと、足した部品と、差分の `Text`・`TextSize` の行は無いことを確かめた。`TouchLayout.luau`・`SmallScreen.isTablet`・`MinimapController.luau`・`HikeiMai.luau` は変わっていないので、タブレットの配置の形は `3d84eac` のままで、タブレットとみなす端末だけが増えた。出典の行は、表の出典にあるファイルを `d070362` と `c6d4984` で行ごとに突き合わせて確かめた。`c6d4984..48dd1c4` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `c6d4984` と、`src/` を変えた9つの commit（`5fb338c`・`9b09189`・`7ae50a2`・`c333fbd`・`9c26ecf`・`22a00a7`・`2678865`・`d3d914f`・`48dd1c4`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`3552d36` は `docs/i18n` だけ）。文字列の一覧は2537行から、`5fb338c` で1行増えて2538行、`9c26ecf` で7行増えて2545行、`d3d914f` で7行減って2538行になった（`9b09189`・`7ae50a2`・`c333fbd`・`22a00a7`・`2678865`・`48dd1c4` では変わらなかった）。`5fb338c` で、窓口 `SetSoloShibo` の返す文の1行（「今の出撃: 」を除いた）と、返す文に添える今の出撃の決まりの文の2行（「出撃していない」と「効いている」「効いていない」）が変わり、決まりの文が3行（「今は出撃していない」「今の出撃は倒れたら敗北のまま」「今の出撃は兵力と再出撃のまま」）になった（`SaishutsugekiService.luau`）。`9c26ecf` で増えた7行は、足した窓口 `SetHibanaKata` の説明・誤りの文・返す文と、返す文に入れる版の説明の3行（「今までの筋と一閃」「光だけ」「光と飛び散る火花」）と注意の1行（`DebugCommand.luau`）で、`d3d914f` で窓口ごと消えた（どれも画面に出ない）。ほかに消えた文字列は、`5fb338c` で書き換えた窓口の文だけだった（`SaishutsugekiService.luau`（`5fb338c`）・`PlayerService.luau`・`StageService.luau`（`9b09189`）・`KyotenService.luau`（`c333fbd`・`22a00a7`）・`Config.luau`（`9c26ecf`・`2678865`・`d3d914f`・`48dd1c4`）は行番号だけがずれた）。画面の側は、差分の注釈でない行の文字列が英字の識別子（命中の線の版の `"Suji"`・`"Hikari"`・`"Tobichiri"`（`9c26ecf`。`d3d914f` で消した）、火花と波紋の種類の `"Tsujo"`・`"Shime"`・`"Akusento"`、判定の見た目と C4 の波紋の種類の `"Kemuri"`、火花の値を使い回すキーの `"Hikari"`・`"Ko"`（`9c26ecf`）、Attribute の名前の `"HibanaKata"`・`"Tobichiri"`・`"Ichi"`・`"Muki"`・`"Hamon"`・`"Kaisu"`・`"Hon"`・`"Shurui"`、部品の名前の `"HibanaTobichiri"`・`"TobichiriSaki"`・`"TobichiriAto"`・`"HibanaHamon"`・`"Hamon"`、作る部品とサービスとモジュールの名前の `"Folder"`・`"Attachment"`・`"Beam"`・`"BillboardGui"`・`"Frame"`・`"UICorner"`・`"UIStroke"`・`"Debris"`・`"ReplicatedStorage"`・`"RunService"`・`"HibanaController"`、型を調べる `"string"`・`"Vector3"`・`"Model"`、`7ae50a2` の部品を探す `"Humanoid"`・`"BasePart"`）だけであることと、足した部品は文字の無い `Folder`・`Attachment`・`Beam`（`9c26ecf` の飛び散る火花。`Beam` は `d3d914f` で消した）と `BillboardGui`・`Frame`・`UICorner`・`UIStroke`（`d3d914f` の波紋の輪。`48dd1c4` は `Frame` の背景の色と透明度だけを足した）だけで、差分の `Text`・`TextSize` の行は無いことを確かめた。出典の行は、表の出典にあるファイルを `c6d4984` と `48dd1c4` で行ごとに突き合わせて確かめた。`48dd1c4..ecc340b` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `48dd1c4` と、`src/` を変えた3つの commit（`c834c8f`・`19f840d`・`ecc340b`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`c5897a7` は `docs/i18n` だけ）。文字列の一覧は2538行から、`19f840d` で1行増えて2539行になった（`c834c8f`・`ecc340b` では変わらなかった）。`19f840d` で、窓口 `SetCharacter` の説明の1行（ロビーのフェーズだけで、ほかのフェーズでは何も変えずに断ることを足した）が変わり、ロビーのフェーズでないときに断る返す文の1行が増えた（`PlayerService.luau`。どちらも画面に出ない）。消えた文字列は、`19f840d` で書き換えた窓口の説明だけだった（`CombatService.luau`（`c834c8f`）・`PlayerService.luau`（`19f840d`）・`Config.luau`（`ecc340b`）は行番号だけがずれた）。差分の注釈でない行の文字列は、窓口の文のほかはサーバーの英字の識別子（`c834c8f` の締めの組の鍵（プレイヤーの UserId・行動を始めた時刻・技をつないだ文字列）、`19f840d` のフェーズの `"Lobby"`、`ecc340b` で書く値を変数に移した Attribute の名前の `"Hamon"`）だけで、画面の側（`src/client`・`src/shared`）の差分の注釈でない行に文字列は無いことと、足した部品は無く（`ecc340b` は波紋の輪の `BillboardGui` の大きさと、火花の入れ物の Model を残す秒だけを変えた）、差分の `Text`・`TextSize` の行は無いことを確かめた。出典の行は、表の出典にあるファイルを `48dd1c4` と `ecc340b` で行ごとに突き合わせて確かめた。`ecc340b..f4c5937` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `ecc340b` と、`src/` を変えた6つの commit（`c9931a3`・`7119765`・`531e640`・`0e61498`・`406b44b`・`f4c5937`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`249dc22` は `docs/jin-kogeki.md` と `docs/shots/49` の画像だけ、`d41347a` は `docs/i18n` だけ）。文字列の一覧は2539行から、`c9931a3` で10行増えて2549行、`0e61498` で4行増えて2553行、`406b44b` で5行増えて2558行になった（`7119765`・`531e640`・`f4c5937` では変わらなかった）。増えたのは、`c9931a3` の窓口 `SetKaradaDaiyaku` の使い方・説明・返す文と誤りの文（`KaradaService.luau`）、`0e61498` の窓口 `DumpJoninKotai` の説明の2行と骨の体を進められなかったときの warn の文（`JoninKotaiService.luau`）と、足した `JoninKarada.luau` の注釈の1行（モーションの項目を引用符で書いたので一覧に入る）、`406b44b` の窓口 `SpawnEnemy`・`DumpEnemies`・`DumpGeninPool`・`SpawnEnemies` の説明と返す文の行（`EnemyService.luau`）で、どれも画面に出ない。変わった文字列は、`531e640`・`f4c5937` で直した `SetKaradaDaiyaku` の代役をやめたときの返す文と、`0e61498`・`406b44b` で書き換えた窓口の説明と返す文だけで、消えた文字列は `406b44b` で折り返し直した `DumpEnemies` の説明の1行だけだった（ほかの文字列は行番号だけがずれた）。差分の注釈でない行の文字列は、窓口と warn の文のほかは英字の識別子（`7119765` の Model の名前と Attribute の `"Funbari"`・`"Hamon"`・`"Ichi"`、`0e61498` の Attribute の `"Karada"`・`"CharacterId"` と雛形の鍵とモーションの項目の `"Idle"`・`"Run"`、`406b44b` のひな形の鍵と型紙の ID の `Genin{clan}` と反応の `"Knockback"` など）だけで、足した部品は文字の無い `Part`・`Model`・`Animator`・`Animation`（`7119765` の踏ん張りの芯の光の球と、波紋を描かせる Model。波紋は前からの `BillboardGui`）だけで、差分の `Text`・`TextSize` の行は無いことを確かめた。上忍と首領の骨の体の雛形と、骨の体の下忍のひな形は、前からある `Appearance.attachNameTag` と `applyDef` で名札と頭上の表示を当てることを読んで確かめた。出典の行は、表の出典にあるファイルを `ecc340b` と `f4c5937` で行ごとに突き合わせて確かめた。`f4c5937..762facf` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `f4c5937` と、`src/` を変えた3つの commit（`32e4dc6`・`76c67d3`・`3966df3`）で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`f8490c3` は `docs/shots/141` の画像だけ、`d621e83` は `docs/i18n` だけ、`762facf` は `docs/adr/0007-meshy-player-characters-as-bone-bodies.md` と `docs/shots/142`・`docs/shots/143` の画像だけ）。文字列の一覧は2558行から、`76c67d3` で1行増えて2559行になった（`32e4dc6`・`3966df3` では変わらなかった）。増えたのは `76c67d3` の窓口 `DumpGeninMotion` の説明の1行（骨の体の下忍に流す ID と区間の `boneIds`・`boneSegments`。`EnemyService.luau`）で、画面に出ない。変わった文字列は、`76c67d3` で句点を足した同じ説明の1行と、`3966df3` で被弾の反応のモーション（`hannoMotion`）を足した窓口 `DumpJoninKotai` の説明の1行（`JoninKotaiService.luau`）だけで、消えた文字列は無かった（ほかの文字列は行番号だけがずれた）。差分の注釈でない行の文字列は、窓口の文のほかは英字の識別子（`76c67d3` の体の種類の `"Bone"`・`"R15"` とモーションの項目の `"Attack"`、窓口 `DumpGeninMotion` の返り値の丸ごとの区間の `"whole"`、`3966df3` の体の種類の `"Bone"`）だけで、`32e4dc6` の注釈でない行に文字列は無く、部品を作る行は足しておらず（`76c67d3`・`3966df3` は前からのトラックの読み込みで流すモーションを選ぶだけ）、差分の `Text`・`TextSize` の行は無いことを確かめた。骨の体の上忍と首領の個体の名札は前からの `honeTemplateOf` で頭の骨に付けたままで、`3966df3` は名札に触れないことを読んで確かめた。出典の行は、表の出典にあるファイルを `f4c5937` と `762facf` で行ごとに突き合わせて確かめた。`762facf..0f20fd5` も、`git diff` と `git log` で変更を見て、文字列の一覧（「追従の決まり」のコマンド）を `762facf` と、後ろの14の commit で流して行番号を除いて比べ、差分のうち注釈でない行の文字列も拾った（テストを除く。`0560b72` は `docs/i18n` だけ、`76570cf`・`a4dbd81` は `docs/shots` の画像だけ、`36998a5`・`c0fa698` は `kensho/meshy-rig` だけ、`2cacd0c` は `assets/karada` と README と ADR 0007 で、`src/` を変えていない）。文字列の一覧は2559行から、`d822f32` で2568行、`6e03256` で2569行、`e29a569` で2582行、`caf6046` で2596行になった（`e2f6b21`・`770917e`・`e80ed8c`・`0f20fd5` では変わらなかった）。増えた37行のうち、文字列は `d822f32` の `DokuShuriken = "手裏剣"`（`Buki.luau`。画面に出る）と `6e03256` の `Ninjato = "忍者刀"`（`Buki.luau`。画面に出ない）の2行で、ほかは `Kiseki.luau` の手足の表の34行（英字の手足の名前の後ろに日本語の注釈がある行）と、`Motions.luau` の `JumpAttack` の注釈の1行である。変わった文字列は、`e29a569` の `Motions.luau` の注釈の2行（`Shogekiha`・`JumpAttack`）と、`caf6046` で `Zanbato` を足した窓口 `DumpMotions` の誤りの文の1行（`ActionService.luau`）だけで、消えた文字列は無かった（ほかの文字列は行番号だけがずれた）。差分の注釈でない行の文字列は、ほかに窓口 `DumpMotions` の使い方と英字の識別子（武器種の `"Doku"`・`"Zanbato"`、武器の ID の `"DokuShuriken"`・`"Ninjato"`、`Config.luau` の `Mitame`・`Reaction`・`Men`・`Ugoki`・`Kind` の値、`Kiseki.luau` の手足の名前、`Vfx.luau` の `"Kemuri"` など）だけで、差分の `Text`・`TextSize` の行は無いことを確かめた。武器の名前を読むのは `CharacterSection.luau:81` の `Buki.names[character.buki]` だけで、`Characters.luau` の `buki` に `Ninjato` は無く、武器種の名前を画面の文に書く所も無いことを読んで確かめた。足した型紙8つ（`assets/karada`）と武器のモデル（`assets/weapons` の `DokuShuriken`・`Ninjato`・直した `Gyuto`）に `BillboardGui`・`SurfaceGui`・`TextLabel` が無いことも確かめた。`2cacd0c` は `src/` を変えないので文字列の一覧には出ないが、型紙があるキャラクターの体を替えるので、名札の付け方を `KaradaService.luau`・`JoninKotaiService.luau`・`EventSceneService.luau`・`Stages.luau` で読んで確かめた。出典の行は、表の出典にあるファイルを `762facf` と `0f20fd5` で行ごとに突き合わせて確かめた |
| 結果 | `5277aa6` で HUD の再出撃の保護の文が2つ増えた（hud.md の `Hud.Hogo.Time`・`Hud.Hogo.Kaijo`）。`66675f3` で伊賀第1ステージの仮版の拠点の名前が8つ増え（names.md の拠点）、拠点の板（hud.md の `Senjo.KyotenBan`）の `{kyoten}` に入るようになった。`513c0fb` は画面に出る文言を変えず、出典の行だけがずれた。`14f76de` で伊賀1・敗北確認のステージの名前と、試験の上忍4・5の名前と頭文字が5つ増えた（names.md）。`2787d49` で拠点と秘計の地点の名札の文が6つ増え（hud.md の `Label.*`）、名札に替わって画面に出なくなった3つの行（hud.md の `Senjo.KyotenBan`・`Senjo.RakusekiChiten`・`Senjo.DaikakeiChiiki`）を消した。#76 の `6abb4d9`・`3143d54` は画面に出る文言を変えていない。`3b1f015` でミニマップの見ている味方部隊の詳細の文が17増え（hud.md の `Minimap.Shosai.*`）、ミニマップの拠点の字と北の印は出典の行だけがずれた。`87339fe` で、詳細の部隊名の3つの日本語が変わった（hud.md の `Minimap.Shosai.ButaiName.*`。英訳案は変わらない）。`f666517`（#180）と `7316576`（#119）は画面に出る文言を変えず、名札と詳細の出る場面と、出典の行だけが変わった。`38641dd`（#180）も画面に出る文言を変えず、中にいる拠点1つの名前と2行目（hud.md の `Label.Kyoten.Detail.*`）を、名札と同じ文のまま固定札にも出すようになった（出る場面と出典の行が変わった）。`f49ac82`（#180 #144）と `e3c1abe`・`40ed1c1`（#180）も画面に出る文言を変えなかった。`f49ac82` と `e3c1abe` で、中にいる拠点の名前と2行目（hud.md の `Label.Kyoten.Detail.*`）を固定札に出す画面が増えた。`f49ac82` は固定札の5つの定位置が埋まる画面でほかの部品の縁の空き領域にも置き、`e3c1abe` は通常の固定札を置けない画面で同じ文を省スペース版の固定札に出す（`e3c1abe` で名札の文の出典の行もずれた）。`b0107c5`（#180）・`a37c59c`（#119）・`6cb9ed4`（#135）も画面に出る文言を変えなかった。タッチの配置の固定札の置き場所（`b0107c5`）と詳細を出す部隊の選び方（`a37c59c`）が変わり、敵軍の秘計の知らせなどを出すステージ（`6cb9ed4`）が増え、ミニマップの字と詳細を出す行（`a37c59c`）と拠点の名前（`6cb9ed4`）の出典の行がずれた。`eda2f60`（#135）も画面に出る文言を変えなかった。試験用ステージの敵軍の持ち込みが伊賀1・敗北確認と同じ割り当てになり、敵軍の鬼神化と大喝の知らせなどの出る場面が変わった（出典の行はずれていない）。`b0367d1`（#119）で、ミニマップの詳細の見出しと所在、部隊を失った上忍の詳細、待機と移動の理由の文が増えた（hud.md の `Minimap.Shosai.*`）。`67ba100`（#119）は画面に出る文言を変えず、詳細を出す対象の選び方を変えた。`19b5547`（#109）で、戦況の「倒れたら敗北」とリザルトの理由「力尽きた」が増え（hud.md の `BattleStatus.SoloShibo` と result.md の `Result.Reason.SoloShibo`）、ソロでは兵力の表示などが出なくなった。`11e219d`（#181）はゲームにつながないモジュールだけで、画面に出る文言を変えていない。`07c4000`（#182）で足した連続撃破と節目の文は、`b58efe7`（#182 #178）から画面に出る（hud.md の `Hud.Gekiha.*` の3行）。`b58efe7` で、HUD の見出しが「撃破数」から「撃破」に変わり（hud.md の `Hud.Gekihasu`）、左下の枠の見出しの欄が 48px から 40px に狭まった。#102 の `fc71390`・`dd6b51b`・`0e2dfb9` は画面に出る文言を足していない。`dd6b51b` から、サーバーが部隊と部隊を失った上忍の待つか動く理由を Attribute に書くので、詳細の待機と移動の理由が画面に出る。`5172960`（#119 #102）で、理由の文を #102 の理由のコードに合わせ、動きの理由と待つ理由（hud.md の `Minimap.Shosai.Idou.*`・`Minimap.Shosai.Taiki.*`）と、部隊を失った上忍の「挑発に乗った」（`Minimap.Shosai.Jotai.Chohatsu`）にした。`b0367d1` の理由の文（`ButaiJotai.RIYU`）は `5172960` で無くなったので、表には入れていない。`b0367d1` と `5172960` で足した詳細の文は26行である。`eda2f60..5172960` で、7つのファイルと「範囲」の表の `Config.luau` の出典の行がずれた。ほかに増えたり変わったりした文言は無い。#134 の `bb67abf`・`ca8afa4` と #109 の `16b28ae` は、窓口と出力の文だけを変えた。`761741f`（#181）で、試験用ステージの伊賀1・軍団の帳簿（試作）の名前が増えた（names.md の `Stage.Iga1Gundan.Name`）。`5fb7610`（#181）で、秘計の失敗の理由「予備兵がいません」が増えた（hud.md の `HikeiNotice.Failure.NoYobihei`）。#181 の `5b914bc`・`51157a7`・`669ac74`・`04ab129`・`0ec31c3` は、帳簿の会計とサーバーの受け口と、窓口と出力の文だけである。`08d6b03`（#182 #119）で、帳簿の戦いの戦況の総兵力の名前の札・兵力差・士気の名前の短い形・再出撃の残り回数と、万の丸めの文が増え（hud.md の `BattleStatus.*` の11行）、士気のゲージの名前の2つ（`BattleStatus.Shiki.*`）は文言は同じで `BattleStatus.luau` に移った。`5e0f6d3`（#119 #182）で、ミニマップの詳細の軍団の状態の札と予備兵の文が増えた（hud.md の `Minimap.Shosai.Fuda.Gundan.*`・`Minimap.Shosai.Heisu.*Yobi` の9行）。`29050e3`・`74fc5de`・`65639bd`・`96377cc`（#182）は画面に出る文言を変えず、秘計の枚の使用済みの線の印と、戦況の並べ方と色と説明だけを変えた。`5172960..0ec31c3` で、9つのファイル（`HUDController.luau`・`BattleStatusController.luau`・`MinimapController.luau`・`BattleStatus.luau`・`ButaiJotai.luau`・`Stages.luau`・`Hikei.luau`・`HikeiNotice.luau`・`FukuheiService.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。出る場面が変わった文言は下にまとめた。`7bbfe62`（#182）は文言を足さず、帳簿の戦いの戦況の段を組み替えた（2段目に再出撃の残り回数かソロの文、3段目に兵力差）。窓口の試験値に添える「試験値」の札は開発確認用で、表に入れていない（「範囲」）。`57a983f`（#181 #119）で、ミニマップの詳細の再編中・再編中断の2行目と理由・札・予備兵なしの文が増えた（hud.md の21行）。`20e6788`（#134）・`d76d6e0`・`b2ffe19`・`5724161`（#181）は、窓口・出力・説明の文と docs だけを変えた。`0ec31c3..5724161` で、`ButaiJotai.luau`・`BattleStatus.luau`・`BattleStatusController.luau`・`MinimapController.luau` と「範囲」の表の `Config.luau` の出典の行がずれた。`ff7da0a`（#134）は、窓口・出力・warn・error の文だけを足した（`Config.luau` は値と説明だけ）。`43d9dfb`（#181 #119 #102）で、ミニマップの詳細の待つ理由に選び直し中が増え（hud.md の `Minimap.Shosai.Taiki.Erabinaoshi`）、動きの理由と待つ理由の再編・再編中断の4つが画面に出なくなった（hud.md から消した。下の「消した文言」）。同じ commit で、軍団の状態の札と2行目、待機の2行目の出る場面が変わった（下の「出る場面が変わった文言」）。`5724161..a38d7cd` で、`ButaiJotai.luau`・`MinimapController.luau` と「範囲」の表の `Config.luau` の出典の行がずれた。#76 の `663c951` と #134 の `087062e` は、窓口・出力・warn・error の文だけを足した（`Config.luau` は値と説明だけ）。`35e5a2b`（#119 #182 #181）で、ミニマップの詳細の見出しと所在の文（hud.md の `Minimap.Shosai.Midashi.*`・`Minimap.Shosai.Shozai.*`）と、待機を重ねた2行目の3つ（`Minimap.Shosai.Jotai.TaikiSenpuku`・`Minimap.Shosai.Jotai.TaikiJunban`・`Minimap.Shosai.Jotai.TaikiButaiNashi`）が画面に出なくなり（hud.md から消した。下の「消した文言」）、守備の2行目（hud.md の `Minimap.Shosai.Jotai.ShubiAt`）が増えた。同じ commit で、待つ理由の5つの語を括弧に入れずに行の頭に出すようになり（hud.md の英訳案を直した。下の「直した文言」）、詳細の1行目・2行目と軍団の状態の札の出る場面が変わった（下の「出る場面が変わった文言」）。`6c866dd`（#180 #182）は画面に出る文言を変えず、秘計の地点の名札の説明の出る場面だけを変えた。`2a0f0a5`（#182 #109）で、戦況の倒れたら敗北と兵力差（hud.md の `BattleStatus.SoloShibo`・`BattleStatus.Sa`）が画面に出なくなり（hud.md から消した）、出撃前の画面の出撃の帯にソロの説明（selection.md の `Selection.Shutsugeki.SoloShibo`）が増えた。同じ commit で、戦況の段の組み方と文字の大きさと、兵力の出る場面が変わった。`b566d68`（#182 #178）は画面に出る文言を変えず、左下の見出し・保護の表示・操作の案内・撃破の表示の余白と文字の大きさを変えた。`a38d7cd..b566d68` で、9つのファイル（`HUDController.luau`・`GekihaHyoji.luau`・`BattleStatus.luau`・`BattleStatusController.luau`・`MinimapController.luau`・`ButaiJotai.luau`・`LabelSentaku.luau`・`Saishutsugeki.luau`・`ShutsugekiBar.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。#181 #102 の `55ab945`・`c4b7f1f` と #134 の `a43996d` は、窓口・出力・帳簿の検査の文だけを足した（`Config.luau` は値と説明だけ）。`d3c1410`（#182 #178）で、HUD の「操作」の札とそのゲームパッドの表記が増え（hud.md の `Hud.SosaFuda`・`Input.Label.Sosa.Gamepad`）、操作の案内のジャンプ（hud.md の `Input.Hint.Jump`）が画面に出なくなった（hud.md から消した。下の「消した文言」）。同じ commit で、操作の案内の出る場面が変わった（下の「出る場面が変わった文言」）。`0051735`（#119 #182）は画面に出る文言を変えず、ミニマップの詳細の枠の内側の左右の余白を広げて行の欄を狭め、2〜4行目の字の色を替えた。`a0057e6`（#182）と `df93b01`（#182 #178）は、枠の意匠と奥義のストックの色だけを変えた。`624e5ac`（#182 #178）は画面に出る文言を変えず、タッチの秘計のボタンの名前と「使用済み」の欄を狭め、ボタンの意匠を替えた。`c4b7f1f` で、比べる設定を入れている間の再編中断の部隊の札と2行目の出る場面が変わった。`b566d68..c4b7f1f` で、4つのファイル（`HUDController.luau`・`MinimapController.luau`・`TouchControlsController.luau`・`InputMap.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。`90403ad`（#182 #178）は、ストックの無い奥義のタッチのボタンの縁の濃さだけを変えた。`e2692ce`（#182 #178 #144 #119）は、HUD の間隔の値を `HudKankaku.luau` にまとめただけで、文・欄の幅・位置は変えていない。`dec3c0e`（#182 #180）は文を変えず、名札と固定札の枠を HUD の共通の意匠にし、軍の色を縁から左端の帯へ移した（欄の幅は変わらない）。`13abb33`（#182）は文を足さず、比べる設定の1段案の間だけ、士気のゲージの名前の出る場所と欄の幅が変わった（下の「出る場面が変わった文言」）。#76 の `1466205`・`a7f38e8` は、窓口・出力・記録の文だけを足した。`c4b7f1f..a7f38e8` で、7つのファイル（`HUDController.luau`・`MinimapController.luau`・`TouchControlsController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`BattleStatus.luau`・`BattleStatusController.luau`）と「範囲」の表の `Config.luau` の出典の行がずれた。#134 の `ffc0171` と #76 の `fc6fe19` は、窓口と出力の文だけを変えた（守備の補充の決まりと空待ちの待ち、下忍の個体の上限の既定は、動きと数だけを変えた）。`df2e168`（#134 #76）は docs と、`HojuTempoService.luau` の説明の1行だけである。`a7f38e8..df2e168` で、表の出典の行はずれていない（「範囲」の表の `Config.luau` の2行より前は、Kyoten 節の型の1行を書き換えただけで、行の数は変わらない）。#134 の `7bf0b39` も、窓口と出力の文だけを変えた（補充した拠点の個体の出し入れを早めることと、守備のいない減りをまとめて耐久に書くことは、個体の出る早さと耐久を書く間隔だけを変えた）。`df2e168..7bf0b39` で、「範囲」の表の `Config.luau` の出典の行がずれた。#127 の `599dc17` は画面に出る文言を変えず、敗北のリザルトのボタンを「ロビーへ戻る」だけにした（result.md の `Result.Retry`・`Result.ReturnToLobby` の出る場面）。#134 の `d05558b` も文言を変えず、伊賀1系の敵軍の拠点の耐久の上限を 80・120 にした（hud.md の `Label.Kyoten.Detail.Tekigun` の見積もりを 120/120 で数え直した）。`54b5fc5`（#119）で、戦場の上忍と首領の名前の頭の表記が増え（names.md の `Senjo.*` の6行）、頭上の名札・ミニマップの詳細・交戦と迎え撃ちの相手・秘計の知らせの上忍と首領の名前が戦場の名前になった（names.md の `Character.ShikenShuryo.Name`・`Character.ShikenJonin3.Name` の印は戦場の名前の行に移した）。#114 の `15ec333` は、窓口の文だけを足した。#113 の `f04599e`・`e366ca6`・`f06d019` と #102 の `5241b07`・`336d2ee` は、窓口と出力の文と動きだけを変えた。`ed7399d`（#181）で、上忍の一時退避と再出撃の知らせの9行と、ミニマップの詳細の上忍の撃破の後に残った部隊の2行目の3行が増え（hud.md の `GundanNotice.*`・`Minimap.Shosai.Jotai.Saishutsugeki*`）、札の「再起待ち」が「退避中」に変わった（hud.md の `Minimap.Shosai.Fuda.Gundan.Saikimachi`）。同じ commit で軍団の帳簿が全ステージの共通の仕様になり、帳簿の戦いの文が全ステージで出て、帳簿の無い戦いの文は今のステージでは出なくなった（下の「出る場面が変わった文言」）。`5291137`（#181）は説明の文だけである。#129 の `b26ab03`・`eeee3c6`・`bf77582` は、道の障壁と上忍のデータの歩きの動きと、窓口・warn の文だけを足した。`887fc28`（#114）で、落石の説明が変わった（hikei-tokugi.md の `Hikei.Rakuseki.Description`）。#134 の `bab7f6b` は、窓口と warn の文だけを足した。`c5be953`（#119）は文言を足さず、戦闘中の台詞の話者を戦場の名前にし、頭上の名札の重なりをほどいた。`8386c6d`（#182）で、PC の縦書きの撃破と秘計の枚の「済」が増え（hud.md の `Hud.GekihasuTate`・`Hud.HikeiSumi`）、秘計の枚の「使用済み」が画面に出なくなった（hud.md の `Hud.HikeiUsed` を消した）。同じ commit で、HUD の秘計の枚の名前の欄と文字の大きさが変わった（hikei-tokugi.md の `Hikei.*.Name` の見積もり）。`85242cb`（#182）は説明の1行だけである。#89 の `4efb0c2`・`ed76ce1` は、窓口と出力の文だけを変えた。`7bf0b39..ed76ce1` で、表の出典にある13のファイル（`HUDController.luau`・`MinimapController.luau`・`ResultController.luau`・`GekihaHyoji.luau`・`FukuheiService.luau`・`KyotenService.luau`・`ButaiJotai.luau`・`Characters.luau`・`GekihaEnshutsu.luau`・`ResultMessage.luau`・`Serifu.luau`・`Stages.luau`・`Config.luau`）の行がずれた。#114 の `cc09ee9`・`315c3c3` は、落石の岩の形と置き方だけを変え、文は変えていない。`557d1a9`（#182）で、拠点制圧の知らせの見出し2行と下の文3行が増えた（hud.md の `SeiatsuNotice.*`）。同じ commit で、秘計の知らせの並びと節目の大見出しの出る場面が変わった（下の「出る場面が変わった文言」）。`593a441`（#182）は文を足さず、固定札に耐久のゲージを足し、1行目の欄の高さを 22px から 20px にした。`57790bb`（#182）で、タッチの秘計のボタンの「使用済み」が画面に出なくなり（hud.md の `TouchControls.HikeiUsed` を消した）、PC と同じ「済」を出すようになった（hud.md の `Hud.HikeiSumi` にまとめた）。`03e74fb`（#182）は docs と画像だけ、#129 の `9d375a1` は道の障壁の次の点の選び方だけである。`ed76ce1..9d375a1` で、表の出典にある4つのファイル（`HikeiNoticeController.luau`・`TouchControlsController.luau`・`HikeiMai.luau`・`LabelSentaku.luau`）と「範囲」の表の `Config.luau` の行がずれた。`76ef647`（#182）は文を変えず、拠点の名札と固定札の2行目を部分に分けて組み（hud.md の `Label.Kyoten.Detail.*` の出典を直した）、固定札の2行目と体力の数を RichText にした。`d5e2f02`・`d76096d`（#182）は画像だけである。#89 の `0376b69` は、窓口の説明と個体戦の1撃の倍率だけを変えた。`1fc2032`（#182）は文を足さず、札を置けないタッチの画面で、連続撃破と端に縮めた節目の文を秘計の知らせの並びの先頭の枠に出すようにした（下の「出る場面が変わった文言」）。`ecabfe5`（#182）で、連続撃破の札の文が見出しの「連続撃破」と数に分かれ（hud.md の `Hud.Gekiha.Renzoku` を直した）、端に縮めた節目の文が 20px になった。#129 の `10a7fd4` は、上忍の帰還の歩きと合流先の判断と、窓口と warn の文だけを変えた。`9d375a1..10a7fd4` で、表の出典にある6つのファイル（`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`HikeiNoticeController.luau`・`HikeiMai.luau`・`DaiEnshutsu.luau`）と、`LabelSentaku.luau` の「範囲」の表の行と、「範囲」の表の `Config.luau` の行がずれた。`2cde8a9`（#129）は、道の障壁の柵と岩壁の形と、窓口 `DumpMichiShoheki` の返す値の項目だけを変え、画面に出る文を足していない。`3917eff`（#182）は文を足さず、札を置けないタッチの画面の秘計の知らせの並びの撃破の枠を見出しと数の部品に分け（hud.md の `Hud.Gekiha.Renzoku` の出典を直した）、タッチの秘計のボタンに光と「済」の判子を足した（下の「出る場面が変わった文言」）。`ead10a9`（#182）は日本語の文字列を足さず、中にいる拠点の固定札の1行目に孤立と兵糧庫の状態の札を出し、2行目を軍と耐久の見出し・ゲージ・数の欄（省スペース版は孤立の無い1つの文）に組み替えた（hud.md に `KoteiFuda.*` の6行を足し、`Label.Kyoten.Detail.*` を名札だけの文に直した）。#89 の `8ad28c1` は、交戦の計算で倒れさせる個体の順と、窓口と出力の文だけを変えた。`10a7fd4..8ad28c1` で、表の出典にある5つのファイル（`HUDController.luau`・`GekihaEnshutsu.luau`・`HikeiNoticeController.luau`・`HikeiMai.luau`・`TouchControlsController.luau`）の行がずれ、`LabelSentakuController.luau` の固定札の2行目の RichText の行が無くなった。PM判断（2026-10-22 11:45）で、秘計の知らせの並びの文を約294px・約263px・約210px の3つの幅で数え直した（上の「秘計の知らせの並びの幅」）。`dddeaa4`（#181 #180）で試験用ステージの拠点の名前が5つ増え（names.md の `Kyoten.Test.*.Name`）、名札と固定札の1行目・守備の部隊名・部隊の詳細の行き先と再編先・上忍の再出撃の知らせ・拠点制圧の知らせに、拠点 ID の代わりに出るようになった。`80c50c6`（#129）は道の障壁の高さの値と説明だけ、`642f6bf`（#181）はテストの注釈だけを変えた。`0a35a4a`（#182）は日本語の文字列を足さずに左下の枠に顔の丸い絵を足し、`a4c216c`（#182）は並びの枠の撃破の見出しの箱を広げ、#89 の `0697f7a` は交戦の応戦と窓口の文だけを変えた。`8ad28c1..0697f7a` で、表の出典にある `HUDController.luau`・`GekihaEnshutsu.luau`・`Haichi.luau` の行がずれた。`dafcd92`（#134）は日本語の文字列を足さず、耐久の上限を両軍・全部のステージで通常拠点 80・本陣 120 にし、制圧した直後を上限いっぱいにした（名札と固定札の味方軍の数の見積もりを 120/120 で数え直した。窓口の説明は対象外）。`639fcea`・`13bc22e`（#182）は連続撃破の数の箱の幅だけを変えた。`0713a02`（#119 #181）で、ミニマップの詳細の兵数・予備兵・上忍の体力の10行が消え、軍団の残兵力の兵力の1行が増え（hud.md の `Minimap.Shosai.Heiryoku`）、士気と部隊なしが3行目の右に移り、詳細の字が 18〜20px から 14px まで選ぶ大きさになった。`8688a48`（#182）で、墨帯のカットインの朱の印の1行が増え（hud.md の `Sumiobi.In`）、節目の文と秘計の名前・系統の名前・説明が帯にも出るようになった（右下の節目の大見出しは無くなった）。`4fa0f02`（#182）は墨帯の見た目だけを直し、文を変えていない。`0697f7a..4fa0f02` で、表の出典にある8つのファイルの行がずれた。`2da527c`（#134）は日本語の文字列を足さず、味方軍の通常拠点の耐久の上限だけを 60 にした（名札と固定札の数の見積もりは本陣の 120/120 のまま）。`a841a4d`・`9643f7b`（#138）は右上の知らせの良報・悪報の音だけで、文は変えていない。`f842cd1`（#182）で、伏兵・爆破罠の実発火の墨帯の大きい文字の2行と説明の3行が増え（hud.md の `HikeiHakka.*`）、伏兵と爆破罠の名前は実発火の帯の札にも出るようになった。`4b32085`（#182 #136）で、墨帯の説明が選択画面の全文から演出専用の短い一文に替わり、短い一文の8行と割合の文の1行が増えた（hikei-tokugi.md の `Hikei.*.Tanbun`・`Hikei.Wariai.Bunno`）。説明（`Hikei.*.Description`）は墨帯に出なくなった。`32b8ee7`（#182）は連続撃破の 28px の数の箱の高さだけを変えた。`2d0e33b`（#182 #178）で、HUD の操作の案内と「操作」の札が画面から消え（hud.md の11行を消した）、左下の枠の顔の丸い絵が無くなった。`13c2e5d`（#89）で、交戦の順番待ちが画面に出なくなった（hud.md の `Minimap.Shosai.Taiki.Junban` を消した）。`d2035c6`（#181 #102）で、帳簿の状態の防備が突撃に替わり（hud.md の `Minimap.Shosai.Fuda.Gundan.Bobi` を消し、`Minimap.Shosai.Fuda.Gundan.Totsugeki` を足した）、上忍の補充の帰還の知らせの3行が増えた（hud.md の `GundanNotice.Kikan.*`）。単騎で戦う上忍の2行目に、動きの理由の攻略・突破などが出るようになった。`d53c771`（#181 #138 #182）は補充の帰還の知らせの音と注釈だけである。`4fa0f02..d53c771` で、表の出典にある13のファイルと「範囲」の表の `Config.luau` の行がずれた。#99 の `7df2e7b`・`d5fae32`・`6c84cff`・`b64d937`・`99bd665`・`4d30b1f` は、被弾の押し戻し・踏ん張りの仮エフェクト・踏み込み・攻撃の向きの補正と、窓口・出力・確認用の Attribute の文だけを変え、画面に出る文を足していない。#181 の `2d8f275` は、再編中断の上忍が単騎で突破する間の2行目を、中断の理由より先に単騎の動きにした（文は同じ）。#181 の `a02297d`・`c62fef9`（PM判断 2026-10-23 00:38）で、部隊を失った上忍は補充へ帰らずに増援を受けるようになり、増援の部隊名の1行が増え（hud.md の `Minimap.Shosai.ButaiName.Zoen`）、帳簿が帰還・帰還不能・再編中断に入らなくなって、札の帰還・帰還不能・再編中断、再編中断の2行目と理由、上忍の補充の帰還の知らせの15行が画面に出なくなった（hud.md から消した。文はコードに残る）。`d53c771..c62fef9` で、表の出典にある `ButaiJotai.luau`・`GundanNotice.luau` と「範囲」の表の `Config.luau` の行がずれた。#181 の `fc8a07c`（PM判断 2026-10-23 07:33「増援が本当に駆けつける」）は、増援の見えている兵（下忍の個体）の歩く速さと合流の待ちと、窓口・出力の文だけを変え、画面に出る文を足していない（待つ間も増援の部隊名と「合流 → {上忍の名前}」が出る。下の「出る場面が変わった文言」）。#89 の `28d9f26` は、上忍同士の戦いの相手の選び方と、窓口 `DumpJonin` の説明と返す値だけを変えた。#181 の `441f09e`（PM判断 2026-10-23 00:38 の続き）で、迎え撃ちの2行目の頭「迎撃」が定数（`ButaiJotai.GEIGEKI`）に移り（hud.md の `Minimap.Shosai.Jotai.Geigeki` の画面と出典を直した）、増援を待つ防衛の上忍の迎え撃ちに「迎撃 → {相手の部隊名}」、救援の上忍に「救援 → {拠点}」が出るようになった（前はどちらも「待機」で、迎え撃ちの上忍はその場で止まった。新しい文は無い）。#99 の `83eadcb` は、吹き飛び・打ち上げの体が落石の岩をすり抜けない軌道と `Config.luau` の値だけを変えた。`bf49a71`（#113 #114）は画像だけである。`3d318b8` は `AGENTS.md` の UI・デザインの方針の追記だけで、`src/` を変えていない。#181 #129 の `56ef62a` は、道の縁から入った個体を中へ寄せる先を延ばす計算（`MichiShoheki.luau` の `nextPoint`）だけを変え、画面に出る文を足していない。`c62fef9..56ef62a` で、表の出典にある `ButaiJotai.luau` と「範囲」の表の `Config.luau` の行がずれた。#89 の `66642e8`（PM判断 2026-10-23「攻撃される側を1人に限定しない」）は、上忍同士の戦いを片方向の攻撃にする計算と、窓口 `DumpJonin` の説明と返す値だけを変えた（ミニマップの詳細の「交戦 vs …」は最初の相手のまま）。`2d2fa7b`（#181 #99）は docs/shots の画像だけである。#182 の `262262d` は、墨帯の名前の段の切り抜きを印と札の縁の外まで広げ、中の部品を同じだけ右へずらしただけで、文と、印・名前・札の画面での位置を変えていない。#99 の `fb55533` は、個体を出す位置を落石の岩の外へ寄せる計算と、窓口 `DumpRakuseki` の説明と返す値と warn の文だけを変え、画面に出る文を足していない。`56ef62a..fb55533` で、表の出典にある `Sumiobi.luau`・`SumiobiHyoji.luau` の行がずれた。#181 の `160a4f4`（PM判断 2026-10-23 11:45「増援として移動中の兵は、敵味方共通で合流を優先し、近くのプレイヤーや他部隊を自発的に追って攻撃しない」）は、将へ走る増援の個体の狙いを抑える計算と、窓口・出力の文だけを変え、画面に出る文を足していない（合流を待つ距離と上限は同じ）。#182 の `69730b7`（PM判断 2026-10-23 11:45「実発火の見せ場を通常の苦戦で消さない」）で、伏兵・爆破罠の実発火の帯が味方部隊の苦戦の間にも出て、出している間に苦戦が始まっても打ち切られなくなった（文は同じ。下の「出る場面が変わった文言」）。#99 の `2b80277`・`be5670b`・`4e211de` は、プレイヤーを道の障壁の外から戻す位置と窓口 `WarpToHikeiChiten` で移す位置を落石の岩の外へ寄せる計算と、下忍と増援の個体を出す位置の候補を岩のために選ばない計算と、窓口の説明と返り値と warn の文だけを変え、画面に出る文を足していない。`e7040d7`（#182）と `99c1c26`（#99 #102）は docs/shots の画像だけで、`375450e` は `docs/i18n` だけである。#102 #181 の `3e0e382` は、個体として出ている単騎の上忍もデータの上で戦う計算と、個体の見た目だけの型と、窓口の説明だけを変え、画面に出る文を足していない（相手の部隊の兵力と上忍の体力の数が減る場面が増えた）。`fb55533..3e0e382` で、表の出典にある `DaiEnshutsu.luau` の行がずれた。`5902458`（#181）と `d7ea5f7`（#102 #182）は docs/shots の画像だけで、`2705b84` は `docs/i18n` だけである。#102 の `aece9f2`（PM判断 2026-10-23 13:45「近くに実体のある将と兵が互いを攻撃できる形へ」）と `b2269b6`（同じ PM判断の見直し条件「視界の出入りで無敵化」）は、単騎の上忍の個体と相手の軍の下忍の個体が見えている所で斬り合う計算と、`Config.luau` の Tanki 節の値と、窓口の説明だけを変え、画面に出る文を足していない（見えている所でも単騎の上忍の体力と部隊の兵力の数が減る）。#99 の `4a4706e` は、下忍と増援の個体が戻る位置の中心を落石の岩の並びにかからない所へ寄せる計算と、窓口 `DumpRakuseki` の説明と返す値だけを変えた。#181 の `95a7b2e` は、合流の出力の行と窓口 `DumpGundan` の合流の記録に見えている兵 0 の手がかりを足しただけで、画面に出る文を足していない。`3e0e382..95a7b2e` で、「範囲」の表の `Config.luau` の行がずれた。`4d723a4`（#102 #99）と `f15ff34`（#136）は docs/shots の画像だけで、`89d2280` は `docs/i18n` だけである。#102 の `b5fcbb9`（`aece9f2` の残り）は、単騎の味方軍の上忍のそばで斬りかかる枠に入らなかった敵軍の下忍の個体の狙い（`EnemyService.luau`）だけを変え、画面に出る文を足していない。#181 の `30d03fe`（PM判断 2026-10-23 15:45）は、増援の走る速さ（`Config.luau` の Zoen 節の Speed）を 16 から仮の 24 にし、合流の出力の行と窓口 `DumpGundan` の合流の記録に、便を出してから合流までの秒などを足しただけで、画面に出る文を足していない（増援の部隊名と「合流 → {上忍の名前}」が出る決まりは同じで、出ている間が短くなる）。#99 の `d538dd8`（PM判断 2026-10-23 15:45）は、岩に止められる軍の方針で動く部隊のデータが落石の岩を越えない判断と動きと、窓口 `DumpHoshin` の説明と返す値（`iwa`）・`DumpButai` の返す値（`iwaTomari`・`iwaGoshi`）だけを変え、画面に出る文を足していない（ミニマップの詳細の2行目は、前からある文と理由のコードのまま）。#99 の `1ca9846`（`d538dd8` の Studio で見つけた残り）は、部隊から見て岩の向こうに取り残された下忍と増援の個体を、見られていないときに部隊へ戻して部隊の側へ出し直す（`GeninKotaiService.luau`）と、窓口 `DumpGeninKotai` の返す値（`iwaMukou`）と出力の行だけで、画面に出る文を足していない。`95a7b2e..1ca9846` で、表の出典の `ButaiService.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。#102 の `b5bea36`（PM判断 2026-10-23 17:45）は、単騎の上忍がデータの戦いで兵を倒す速さの倍率（`Config.luau` の Tanki 節の Power）だけを変え、画面に出る文を足していない。#181 の `62841f6`（PM判断 2026-10-23 17:45）は、増援の個体に空いた枠を先に回す決まりと、窓口 `SetZoenWaku`・`DumpZoenWaku`・`DumpGeninKotai` の説明だけを変えた。#138 の `fb600bc`（PM判断 2026-10-23 20:10）で、再起できない敵将の最終撃破の知らせ「{name}を撃破！」が増え（hud.md の `GundanNotice.Uchitori.Title`）、予備兵なしの知らせの見出しが「{name}は再出撃不可」から「{name}が一時退避」に変わり（`GundanNotice.Fuka.Title`）、撤退の知らせは味方将だけに出るようになった。撃破したプレイヤーのキャラクターの台詞「敵将、討ち取った！！」（`Serifu.luau` の `Uchitori`）も増えたが、台詞は一覧の外（「範囲」の表の台詞は 42 件）。#181 の `095169d`（PM判断 2026-10-23 20:00）で、再起した上忍も再編に入らず増援か突撃に移り、ミニマップの詳細の札の再編中と2行目の再編中・再編が画面に出なくなった（文字列は消していない）。#99 の `9d14e15`（PM判断 2026-10-23 17:45）は、将へ走る増援の部隊を落石の岩で止めて迂回路へ引き直すか待たせる計算と、窓口と出力の文だけを変え、文を足していない（岩の手前で待つ増援の2行目は前からある「待機」になる）。#119 の `e8ffeeb`（PM判断 2026-10-23 20:01）で、ミニマップの詳細が味方軍と敵軍の2段になり、拠点の段（耐久・所属の軍の名前・孤立と兵糧庫の札）が増え（今の文字列を新しい組み方で並べた。hud.md の `Minimap.Shosai.Kyoten.*`・`Minimap.Shosai.Fuda.Kyoten.*`）、敵軍の部隊と部隊を失った敵の上忍にも前からある文が出て、通常の2段が入らない画面では2行目を出さない省スペースの2段になった（窓口 `SetChumoku` の説明と返り値の直しは対象外）。`303d9bb`（#181 #179）は docs/shots の画像だけで、`03254c4` は `docs/i18n` だけである。`1ca9846..e8ffeeb` で、表の出典の `ButaiJotai.luau`・`MinimapController.luau`・`HikeiNoticeController.luau`・`GundanNotice.luau` の行と、「範囲」の表の `Config.luau`・`Serifu.luau` の行がずれた。#142 の `83578a3`（PM判断 2026-10-23）は、敵軍の下忍と上忍・首領の個体の体を軍の赤で塗る色だけで、文を足していない。#119 の `31b71bc`（PM判断 2026-10-23 21:14）で、ミニマップの詳細の2段が武将（倒れていない上忍と首領）とその軍団だけになり、首領の段（名前・兵力・士気）が増え（士気は部隊と同じ「士気 {N}」を別の行で組む。hud.md の `Minimap.Shosai.Heiryoku`・`Minimap.Shosai.Shiki.Plain` の画面と出典を直した）、拠点の段の5行と、武将のいない部隊だけに出た2行目・理由・札の8行が画面に出なくなった（hud.md から13行を消した。文字列は `ButaiJotai.luau` などに残る）。守備・伏兵・増援の部隊名は1行目に出ず、交戦と迎え撃ちの相手の名前に入るときだけになった（窓口 `SetChumoku` の文の直しは対象外）。#119 の `8c4fe34` は段の候補 ID を将の ID にしただけで、文を変えていない。#113 の `8bdaf15`（PM判断 2026-10-24 00:40）は、伏兵部隊がきっかけの敵将を追う動きと、窓口と warn の文だけで、文を足していない（追う間の2行目「迎撃 → {将の名前}」は前からある文の形で、伏兵部隊は段に出ないので画面に出ない）。#134 の `5bccf4a`・`8ed17bf`・`84b61f0`（PM判断 2026-10-24 JST）は、守る者のいない拠点をすぐ制圧する決まりを外し、取った拠点の守備の補充元と守備の目標 10 を決めた計算と、窓口と出力と warn の文だけで、文を足していない（取った拠点にも守備の部隊ができ、その部隊名が交戦の相手に入りうる）。`8c21082`（#119）は docs/shots の画像だけで、`7083167` は `docs/i18n` だけである。`e8ffeeb..84b61f0` で、表の出典の `ButaiJotai.luau`・`MinimapController.luau`・`ButaiService.luau`・`FukuheiService.luau`・`KyotenService.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。#142 の `8f04e19`（PM判断 2026-10-24 朝「首領・既定キャラの赤系色と予備動作の見分けやすさ」）は、敵軍の上忍・首領の型の予備動作の体の光の色だけで、文を足していない。#113 の `4fbbda8`・`b1b1426`（PM判断 2026-10-24 朝）は、追う将へ斬りかかる枠に伏兵部隊の下忍の個体を先に入れ、枠に入った個体が個体戦の相手を新しく持たないようにした計算と、窓口の説明だけで、文を足していない。#134 の `160a784`（PM判断 2026-10-24 朝）は、守備のいない味方軍の拠点の守る者に生きている出撃メンバーを数える計算と、窓口の説明だけで、文を足していない（本人のいる味方軍の拠点の耐久の数の減りが遅くなるだけ）。#134 の `2369031`（PM判断 2026-10-24 朝）は、近方の将が守備のいない相手の拠点を型で攻撃して耐久を減らす計算と動きと、窓口の説明と出力の理由だけで、文を足していない（将の当たりで取った拠点でも、拠点制圧の知らせは前と同じく拠点の軍の変化で出る）。`6779876` は `docs/i18n` だけである。`84b61f0..2369031` で、表の出典の `FukuheiService.luau`・`KyotenService.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。#76 の `43db2e2`（PM判断 2026-10-24 09:38、本人の指示）は、下忍の個体の上限の既定を 60 から 80 にし、先読みとプールに置ける数と負荷の記録のしきい値を合わせた値と、窓口の説明と注釈だけで、文を足していない（下忍は頭上に名前を出さない）。#102 の `cc2bb7e` は、見た目を当て終わる前に置き換わった古いキャラクターには当てずに終える条件だけで、文を足していない（出なくなった警告は warn の文）。#134 の `9da0aae`（PM判断 2026-10-24 09:52）は、拠点の守備の補充の目標と足す量をその拠点所属の拠点兵の兵数で決める計算と、窓口の文だけで、文を足していない（防衛の部隊の無い拠点の開始時と制圧の直後は、範囲の中にほかの部隊がいても守備の部隊ができ、その部隊名が交戦の相手に入りうる）。`f6e38f6` は `docs/i18n` だけである。`2369031..9da0aae` で、表の出典の `KyotenService.luau` の行がずれた。#181 #113 の `78daabd`（#181 の PM判断 2026-10-24 09:52 の見直し条件）は、まとまりの味方軍の枠のうち少数を、将へ走る増援の部隊と奇襲の戦いの間の伏兵部隊だけが使える共用枠にした下忍の個体の配分と、窓口の文だけで、文を足していない。#119 の `e85a537`（PM判断 2026-10-24 朝の見直し条件）は、ミニマップの詳細の2段の注目を自分から 120 以内の武将から選び、160 より遠ざかったら外す計算と、窓口の説明だけで、文を足していない（離れた武将、特に本陣の首領の段が出にくくなり、近くに武将がいなければ2段とも出さない）。`5302517`・`b3beb06` は docs/shots の画像だけである。`9da0aae..e85a537` で、表の出典の `FukuheiService.luau`・`MinimapController.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。#181 #113 の `6169f7a`（PM判断 2026-10-24 11:52）は、増援・奇襲中の伏兵の部隊が個体の目標を先に取る数を合わせて共用枠の数までにした下忍の個体の配分と、窓口の説明だけで、文を足していない。#56 の `698002d`（PM判断 2026-10-24 13:27）は、ガードを始めたときにカメラの水平の向きを体の正面へそろえる動きと warn の文だけで、`f913cbc`（PM判断 2026-10-24 13:34）は、ガード中に正面から受ける瞬間のチャージ攻撃で出す反撃（扇の仮エフェクト・音・モーション）と窓口の文だけで、どちらも文を足していない（`891eb4f` は docs だけ）。#183 の `01ed1e5`・`4250256`（PM判断 2026-10-24）は、同じパーティーのほかのプレイヤーの名札の下に出す、文字と数の無い体力バーと、窓口 `SetNakamaTairyokuJibun` の文だけで、文を足していない。#119 の `e15e186`（PM判断 2026-10-24 11:52）は、ミニマップの詳細の2段の注目の移り先を、反対側の段の武将の次に、自分から 120 以内の両軍で一番近い武将にした計算だけで、文を足していない（前は味方軍の武将を先にした）。#119 の `866d584`（PM判断 2026-10-24 13:41）は、スマホの小さい画面でミニマップの詳細の2段を枠ごと出さない判断と配置と、窓口 `SetSumaho` の文だけで、文を足していない（その画面では詳細の文と段に入る戦場の名前が出なくなり、固定札は詳細を避けずに置く）。#114 の `2ad3569`（PM判断 2026-10-24「落石は味方軍も通り抜けない」）は、落石の岩がプレイヤーと両軍の移動を止める当たり判定と部隊の動きと、窓口の文だけで、文を足していない（落石を使った軍の部隊も岩の手前で止まり、試合の終わりまで残す岩の分断はどちらの軍の岩も合わせて数えるので、期限切れの知らせの出る場面が変わった。`c7c3f5a` は docs だけ）。`d50b63b`（#119 #179）は docs/shots の画像だけで、`a76b03a`・`6460c12` は `docs/i18n` だけである。`e85a537..c7c3f5a` で、表の出典の `MinimapController.luau`・`GekihaHyoji.luau`・`TouchControlsController.luau`・`ButaiService.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。#56 の `a93e31d`（PM判断 2026-10-24 15:45）は、ガードの始めのカメラの向き合わせを緊急回避で打ち切る動きだけで、文を足していない。#119 の `5347911`（PM判断 2026-10-24 15:45）は、スマホの小さい画面の判定を安全な範囲の短い辺が 480 未満にした判断と、窓口 `SetSumaho` の説明だけで、文を足していない（900×700 などの小さいタブレットで詳細の2段がまた出る）。#119 の `5364c9b`（同じ PM判断）は、スマホの小さい画面の固定札を省スペース版だけにした配置と、窓口 `SetSumaho` の説明だけで、文を足していない。#181 #113 の `d34569a`（PM判断 2026-10-24 15:45）は、使われていない共用枠に入ったほかの部隊の個体を二重に引かないようにした下忍の個体の配分と、窓口の説明だけで、文を足していない（`9e83dd8` は docs だけ）。#114 の `908dcdf`（PM判断 2026-10-24 15:45）は、自軍の落石の岩だけでは部隊の孤立・撤退・再接続を起こさない判断と、窓口の説明と出力の行だけで、文を足していない（部隊の2行目の再接続・撤退・突破と孤立の待機の出る場面が変わった）。#114 の `6f426ff`（同じ PM判断）は、交戦中の組の間に落石の岩が来たら組を解く動きと、窓口の説明だけで、文を足していない（交戦の2行目と交戦終了・苦戦の札の出る場面が変わった）。#114 #162 の `80a30e3`（同じ PM判断）で、落石地点の名札の2行目と墨帯の短い一文が変わった（hud.md の `Label.Rakuseki.Detail` と hikei-tokugi.md の `Hikei.Rakuseki.Tanbun`。`a320a09` は docs だけ）。`3d64b85` は docs/shots の画像だけで、`086f1ab` は `docs/i18n` だけである。`c7c3f5a..a320a09` で、表の出典の `Hikei.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau`・`ButaiService.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。#119 の `be45d29`（窓口で切り替えたときの固定札の置き直し）と `d6fc3eb`（PM判断 2026-10-24 23:36）は、文を足していない（`d6fc3eb` から、スマホの小さい画面では中にいない拠点と秘計の地点の名札と兵糧庫の札が出ない）。#113 の `0f207bc` は将を追う伏兵の個体の斬りかかりの枠の補充と窓口の説明だけで、#114 #113 の `911fea8` は岩越しの相手を選ばない個体の動きと warn の文だけで、#116 の `93a80ea` は爆破罠の爆発の現地の演出（文字の無い部品）と窓口と warn の文だけで、#134 の `295583a` は伊賀1の敵軍の開始時の兵力の倍率と窓口の説明だけで、どれも文を足していない。#113 の `264a60f`（PM判断 2026-10-24 14:51）で、秘計の失敗の理由（hud.md の `HikeiNotice.Failure.NearTeki`）が1つ増えた。#113 #116 の `86f8b64`（PM判断 2026-10-24 本人プレイFB）で、伏兵部隊の札と爆破罠の札（hud.md の `Senjo.Fukuhei`・`Senjo.Bakuhawana`）が画面に出なくなり、伏兵の説明と墨帯の短い一文（hikei-tokugi.md の `Hikei.Fukuhei.Description`・`Hikei.Fukuhei.Tanbun`）から期限の秒が外れた（伏兵の期限切れの知らせも出なくなった）。#113 の `bdfb6fe` は、伏兵の奇襲のきっかけの敵将が攻撃せずに後ずさる隙と、窓口と warn の文だけで、文を足していない。`e16fe24`・`6d9acb5`・`8c60926` はテストだけ、`95076e6` は docs/shots の画像だけで、`03ce53b`・`7787ae0`・`d2d017a` は `docs/i18n` だけである。`a320a09..bdfb6fe` で、表の出典の `Hikei.luau`・`HikeiNotice.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`MinimapController.luau`・`ButaiService.luau`・`HyorokoService.luau`・`KyotenService.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。#113 #116 の `724feaf` は、ミニマップの仕掛けた秘計の×を部隊の点と上忍・首領の丸の上に重ねる層の順だけで、文を足していない。#113 の `913d815`（後ずさった距離の数え方）・`f86b9e7`（窓口 `DumpJonin` の記録）・`281e267`（部隊がきっかけの隙を伏兵部隊から 80 以内の将だけにした）と、#113 #116 の `d70fe73`（戦闘の終わりで外す爆破罠の×）は、文を足していない。#113 の `895b1bc` は、伏兵の設置を断る判定を部隊を置く地点で行うようにしただけで、文を足していない（秘計の失敗の理由 `HikeiNotice.Failure.NearTeki` の出る場面が変わった）。#119 の `4ba8f7e`・`0d8e48d` は、スマホの小さい画面で兵糧庫の札を置かれた直後から出さない処理だけで、文を足していない。#124 の `a03a9f5`（PM判断 2026-10-27 07:27 の暫定 C）は、道の障壁の通れる範囲と重ならない大火計地域を選ばない判断と、窓口 `DumpHikeiMejirushi` の説明だけで、文を足していない（伊賀1の今のプレースでは、門前の中から大火計を使うと `HikeiNotice.Failure.NoTarget` が出る）。#124 の `8bdee3c` は `tools/place` の置く道具とテストと `docs/map` だけ、`7b9dc10`・`c79a288` は docs/shots の画像だけで、`abcbb8f` は `docs/i18n` だけである。`bdfb6fe..c79a288` で、表の出典の `MinimapController.luau`・`LabelSentakuController.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。#124 の `3de54c1`（PM判断 2026-10-27 07:27 の暫定 C の続き）は、道の障壁の通れる範囲と重ならない大火計地域を名札の今使える地点にしない処理だけで、文を足していない（大火計地域の名札の説明 `Label.Daikakei.Detail` の出る場面が変わった）。#181 の `55f1f16` は、注釈と窓口 `DumpGundan` の説明だけである。#114 の `0bc9ffd` は、岩が落ちている落石地点を名札の今使える地点にしない処理だけで、文を足していない（落石地点の名札の説明 `Label.Rakuseki.Detail` の出る場面が変わった）。#114 の `abcf9a4` は、伏兵部隊との間を岩か道の障壁の壁が隔てる相手を奇襲のきっかけにしない判定と、窓口 `DumpFukuhei` の説明だけで、文を足していない（伏兵の実発火の帯 `HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu` の出る場面が変わった）。#114 の `fe3aa00`（障壁を置いていないステージで上忍のデータが岩を越えない）と #56 の `05e9a9a`（ガードの硬直と回避の間の通常攻撃の先行入力を持ち越す）は、文を足していない（`fe3aa00` は窓口 `SetJoninPosition` の説明も直した）。#114 の `d720ceb` は、岩の手前で待つ増援が将へ向かえないときに帰って予備兵へ返す処理と、窓口 `DumpGundan`・`DumpZoenKotai` の説明と `ZoenService.luau` の出力の文だけで、文を足していない（走る増援の部隊にも理由の帰還・帰り道なしを書くが、`31b71bc` から増援の部隊は段に出ないので、画面には出ない）。`f2dd03a` は `docs/i18n` だけ、`1eaeb3b` は docs/shots の画像だけである。`c79a288..d720ceb` で、表の出典の `LabelSentaku.luau`・`LabelSentakuController.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。#56 の `8c3c065`（ガードで受けた硬直の間の緊急回避を先行入力にする）・`49dd2e2`（ガードを離した後に残った硬直の間はガードしていないときと同じに受ける）・`bc75f79`（ガードと通常攻撃の入力を入力ごとに数える）は、文を足していない（`8c3c065` は窓口 `DumpAction` の説明を直し、`bc75f79` は確認用の Attribute に押す・離すの記録を書く）。#114 #181 の `e56b54d` は、行き場の無い増援と岩の手前で待つ増援の待ちの記録と、窓口 `DumpGundan`・`DumpZoenKotai` の説明と決着の出力の文だけで、文を足していない。#114 の `eae460f`（道の障壁の無いステージで、曲がった道の角の岩の端の外にいる部隊を失った上忍が岩の手前で止まり続けない）は、文を足していない（詳細の2行目の前からある文の出る場面が変わった）。#114 の `1feab9c`（率いる部隊が岩か壁に隔てられた上忍を伏兵の奇襲のきっかけにせず、追撃でも隔てられた将の部隊と交戦を始めない）は、判定と窓口 `DumpFukuhei` の説明だけで、文を足していない（伏兵の実発火の帯 `HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu` と、下段の「交戦 vs 伏兵部隊」の出る場面が変わった）。#114 #113 の `16245b4`（部隊がきっかけの隙を岩か壁に隔てられた上忍に始めず、伏兵の設置を断る判定から隔てられた相手を除く）は、判定と窓口 `DumpFukuhei`・`DumpFukuheiSecchi` の説明だけで、文を足していない（秘計の失敗の理由 `HikeiNotice.Failure.NearTeki` と、伏兵の発動の知らせ `HikeiNotice.Hatsudo` の出る場面が変わった）。`76f41a3` は `docs/i18n` だけである。`d720ceb..16245b4` で、表の出典の `TouchControlsController.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。#56 の `e3806d5`（ガードで受け直しても先行入力の緊急回避を持ち越す）・`cc358a0`（押しっぱなしの通常攻撃の送り直しで先行入力の緊急回避を上書きしない）は、文を足していない（`e3806d5` は窓口 `DumpAction` の説明を直し、`cc358a0` は窓口 `Action`・`DumpAction` の説明と `Action` の返す文と `LogAction` の出力の文を直した）。#114 の `4908a26`（伏兵の追撃と単騎の上忍の戦いで、岩か道の障壁の壁が隔てる相手を削らない）は、判定と窓口 `DumpFukuhei`・`DumpJonin` の説明と `Config.luau` の注釈だけで、文を足していない（上忍の軍団の知らせ `GundanNotice.Taihi.*`・`GundanNotice.Fuka.*`・`GundanNotice.Tettai.*`・`GundanNotice.Uchitori.Title` の出る場面が変わった）。#114 の `a6d1bfa`（道の障壁の無いステージで、上忍のデータが岩の並びの角をかすめる線で止まらない）は、歩きの判定だけで、文を足していない。`8d99969` は `docs/i18n` だけである。`16245b4..a6d1bfa` で、表の出典の行はずれていない（「範囲」の表の `Config.luau` の行もずれない）。#113 の `299ca05`（将へ合流する前の増援の部隊を伏兵の奇襲のきっかけにしない）は、判定と窓口 `DumpFukuhei` の説明と `ButaiService.luau` の注釈だけで、文を足していない（伏兵の実発火の帯 `HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu` と、将の部隊の「交戦 vs 伏兵部隊」の出る場面が変わった）。`1d39624` は `docs/i18n` だけである。`a6d1bfa..299ca05` で、表の出典の `ButaiService.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。#56 の `5cfe84a`（倒れた体で緊急回避を出さない）は、判定と注釈だけで、文を足していない。#182 の `743af5f`（連続撃破が途切れたら札を静かに消す）は、判定と注釈だけで、文を足していない（連続撃破の札 `Hud.Gekiha.Renzoku` と、札に縮めた節目の文 `Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen` の出る場面が変わった）。#134 の `38e09ec`（加速の分で制圧したら残りの減りを取った軍の拠点に書かない）と #114 の `3558c8c`（道の障壁を置いているステージでも、上忍のデータが岩の並びの角をかすめる線で止まらない）は、判定と注釈だけで、文を足していない。`4ef5940` は `docs/i18n` だけである。`299ca05..3558c8c` で、表の出典の `GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`KyotenService.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。#179 の `20661ef`（2人以上の出撃で、残り1の兵力をほかの人の再出撃が予約している間は兵力0の負けにせず待たせる）は、判定と窓口 `SetKariYoyaku`・`DumpHeiryoku` と出力の行だけで、文を足していない（兵力0の負けの理由 `Result.Reason.HeiryokuZero`、戦況の再出撃の残りの数、再出撃の保護の表示の出る場面が変わった）。#134 の `9933d4d`（本陣から切れた兵糧庫どうしの間を兵站線に入れない）は、判定と窓口の説明と返す文だけで、文を足していない（敵軍の落石の発動の知らせの出る場面が変わった）。#114 の `4e8fdb4`（道の障壁の壁を挟んだ部隊どうしは交戦しない）は、判定と窓口 `DumpButai` の返す値と注釈だけで、文を足していない（交戦の2行目と札の出る場面が変わった）。#182 の `37f97bc`（タッチの配置の連続撃破の札が、前の節目の大見出しの場所を避けない）は、置き場所の計算と注釈だけで、文を足していない（連続撃破の札と札に縮めた節目の文の、タッチの配置の出る場所が変わった）。#102 の `6801ad3`（単騎の上忍は1回に1つの相手とだけ戦う）は相手の選び方だけで、#179 の `5c89cb4` は窓口の返す文の数を読む順だけで、文を足していない。`e75c50e` は `docs/i18n` だけ、`9b54de7` は README と `docs/design.md` だけである。`3558c8c..5c89cb4` で、表の出典の `GekihaEnshutsu.luau`・`Saishutsugeki.luau`・`ButaiService.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。#102 の `1a93998`（防衛・救援の部隊の担当の拠点を相手の軍に取られたら取り返しに向かう奪回）で、ミニマップの詳細の動きの理由の奪回が1つ増えた（hud.md の `Minimap.Shosai.Idou.Dakkai`。`1a93998` で足してあり、この照らし直しで出典・英訳案・見積もりを確かめ、印を `Minimap.Shosai.Jotai.IdouTo` の行にまとめた。前は取られた担当の拠点へ「帰還 → {拠点}」「守備（{拠点}）」「迎撃 → {相手}」と出た場面が「奪回 → {拠点}」になった）。#102 の `76a9e2c`（担当の拠点から離れた防衛の部隊は、担当の拠点へ道に沿って向かってから迎え撃つ）は、判断と行き先の名前の選び方だけで、文を足していない（「迎撃 → {相手}」の出る場面が変わった）。#99 の `db99a36`（鬼神化の将と単騎の将を、空中で通常の当たりが浮かせ直さない）は、反応の判定と窓口 `DumpJoninKotai` の説明だけで、文を足していない。#182 の `faffb2e`（PC の詳細の2段が、使っていない節目の大見出しの定位置を空けない）は、置き場所の計算だけで、文を足していない（PC の窓の詳細の2行目と固定札の出る場面が変わった）。#183 の `675fc7d`（仲間の頭上の体力バーを描画の前にカメラへ寄せ直す）は、文字の無いバーの向きだけである。#102 の `29d52ed`（単騎の上忍は上忍ごとに相手を選び、上忍へは片方向に1回攻める）は、相手の選び方と窓口 `DumpJonin` の説明だけで、文を足していない。#102 の `9b07db2`（敵軍の単騎の上忍も、攻め先の後方を奪い返されたら撤退する）は、判断と窓口 `WarpJonin`・`DumpHoshin` だけで、文を足していない（下段の敵軍の単騎の上忍の2行目の「撤退 → {拠点}」「突破 → {拠点}」の出る場面が変わった）。#76 の `ff07901` は `Config.luau` の注釈の1行と README・`docs/design.md` だけ、#182 の `64e1182` は `GekihaHyoji.luau` の注釈の1行だけ、`9605660` は `docs/i18n` だけ、`d15ceb2` は `docs/design.md` だけである。`5c89cb4..d15ceb2` で、表の出典の `ButaiJotai.luau`・`ButaiService.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。`d15ceb2..3987c00` では、画面に出る文は増えず、変わらず、消えていない。#102 の `d5ec737`（相手の拠点の中にとどまって攻め続ける部隊の2行目を、向かう間と同じ「{理由} → {拠点}」にする）は、待機の2行目の分岐と注釈だけで、文を足していない（攻略・再接続・突破の部隊が目指す相手の拠点の中で攻める間に、「待機」でなく前からある「攻略 → {拠点}」「再接続 → {拠点}」「突破 → {拠点}」が出るようになった）。#102 の `b438540`（同じ部隊が単騎の上忍を削る力を、相手の部隊と将の数で分ける）は、押す力の分け方と窓口 `DumpKosen`・`DumpJonin` の説明だけで、文を足していない。#182 の `587125a` は `TouchLayout.luau` の注釈と README・hud.md の記録と Lune の件だけで、コードを変えていない（`faffb2e` の PC の窓の変化が幅 248〜399 にも続くことを、この照らし直しで「出る場面が変わった文言」に足した）。#99 の `3987c00`（単騎の上忍の個体が下忍の体の斬りで反応するかを、届いた時の状態で決める）は、反応の判定と注釈だけで、文を足していない。`faf9fca` は `docs/i18n` だけである。`d15ceb2..3987c00` で、表の出典の `ButaiJotai.luau`・`ButaiService.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。`3987c00..a3fb2eb` では、画面に出る文は増えず、変わらず、消えていない。#102 の `e90ec0b`（救援が要る自分の軍の拠点の中にとどまって救援を続ける部隊の2行目を、向かう間と同じ「救援 → {拠点}」にする）は、待機の2行目の分岐の組と注釈だけで、文を足していない（救援の部隊が救援の拠点の中で救援を続ける間に、「待機」でなく前からある「救援 → {拠点}」が出るようになった）。#102 の `684223b`（単騎の上忍をデータの上で削る部隊の押す力から、個体戦の担当の兵を除く）は、押す力の求め方と窓口 `DumpJonin`・`DumpFukuhei` の説明だけで、文を足していない。#102 #113 の `a3fb2eb`（伏兵部隊に追われる将がその伏兵部隊へ選び直したとき、削る将の数を重ねて数えない）は、選び直しの数え方だけで、文を足していない。`f07fd67`・`3a48605`（#102）と `7255dcd`（#134）は docs/shots の画像だけで、`6b0b92d` は `docs/i18n` だけである。`3987c00..a3fb2eb` で、表の出典の `ButaiJotai.luau`・`ButaiService.luau` の行がずれた（「範囲」の表の `Config.luau` の行はずれない）。`a3fb2eb..771357b` では、画面に出る文は増えず、変わらず、消えていない。#89 の `da70684`（相手を選び直した下忍の個体も、前に斬りを始めてから AttackInterval 秒は空けて斬る）は、最初の斬りの時刻の決め方と注釈だけで、文を足していない。#181 #114 の `c302fd1` は窓口 `DumpGundan` の説明と `ZoenService.luau`・`ButaiJotai.luau` の注釈だけ、#110 #109 の `efcf7c9` は `StageService.luau` と `Config.luau` の注釈と README だけである。#91 の `48aa102`（歩いて奈落へ落ちた上忍と首領の個体も、消して最後に立っていた位置へ戻し、近くにメンバーがいれば出し直す）は、落ちた個体の見つけ方と戻す位置だけで、文を足していない（出し直した個体には、前からの決まりで頭上の名札を書く）。#100 #106 #107 #117 の `771357b`（奥義の最中に先行入力した次の奥義を、倒れた体で始めない）は、奥義の受付の判定と窓口 `DumpOugi` の説明だけで、文を足していない。`bf00d4a` は `docs/i18n` だけ、`413db24` は README と `docs/design.md` だけである。`a3fb2eb..771357b` で、表の出典の行はずれていない（`ButaiJotai.luau` は注釈の1行を書き換えただけで行の数は同じ。「範囲」の表の `Config.luau` の行もずれない）。`771357b..f23885f` では、画面に出る文は増えず、変わらず、消えていない。#89 の `d6e5de1`（交戦中の敵軍の下忍の個体が、プレイヤーへの攻撃と個体戦を切り替えても、前の斬りから攻撃の間隔を空ける）は、斬りの時刻の決め方と注釈だけで、文を足していない。#91 #134 の `d54b2bd`（上忍と首領に与えたダメージを今の体力で切る）は、受け口の返り値と窓口 `DumpShuryosen` の説明だけで、文を足していない。#91 の `be8cad8`（落ちている途中で全員から離れて消した上忍と首領の個体も、奈落の上なら立っていた位置へ戻す）は、データの位置の戻し方だけで、文を足していない（近づけば、前からの決まりで個体と頭上の名札を出し直す）。#182 #35 #125 の `a25dfac` は `KaoGraphic.luau` の注釈と `docs/design.md` だけ、#125 #138 の `1921c3f` は窓口 `LogSenkyoSerifu` の説明と `SenkyoSerifuService.luau`・`SenkyoSerifu.luau` の注釈だけである。#147 #62 の `8a3be80`（リトライでロビーへ戻ったときにリーダーが進行を読み終える前なら、ステージとストーリーの選択を読み終えてから確かめ直す）は、選択を外すかの判断だけで、文を足していない（今の定義表では新規の進行でも選べるステージとストーリーしか無く、前も後も外れる選択が無いので、画面の差は出ない）。#82 #142 の `3238e39` と #82 #102 の `be06c4c` は、`EnemyService.luau`・`GeninKotaiService.luau` の注釈と README・`docs/design.md` だけである。#181 #114 の `f23885f`（道の障壁を置いている間は、壁が隔てる増援を合流させない）は、合流の判定と窓口 `DumpZoenKotai` の説明だけで、文を足していない（壁越しだった増援は、壁を回ってから合流する）。`0fd8c13` は `docs/i18n` だけである。`771357b..f23885f` で、表の出典の行はずれていない（変わったファイルは表の出典に無い。「範囲」の表の `Config.luau` の行もずれない）。`f23885f..9b64b6f` では、画面に出る文は増えず、変わらず、消えていない。#125 の `d34df4b`（戦闘のフェーズを離れたら、戦闘中の台詞の出している1本と順番待ちを捨てて枠を隠す）は、台詞の枠を出す間と順番待ちの扱いだけで、文を足していない（台詞と話者の名前は、リザルト・ロビー・次の戦闘へ持ち越さなくなった）。#109 #127 の `686e0dc`（窓口 `Finish` が、勝敗に合う理由だけを受け付ける）は、窓口の引数と説明と返す文だけで、文を足していない（窓口で作れた、見出しと理由が食い違うリザルトは作れなくなった）。#123 #128 #135 #102 の `59048c0` は `ChohatsuService.luau`・`DaikatsuService.luau`・`HikeiHandanService.luau`・`KishinkaService.luau` の注釈と README・`docs/design.md`・`docs/map/iga-1.md` だけ、#119 #94 の `1bd600e` は `Minimap.luau`・`ChumokuNidan.luau` の注釈と README・`docs/design.md` だけである。#91 の `9b64b6f`（将の手裏剣打ちと首領の衝撃波を、判定を出す位置から見通せない相手に当てない）は、当たりの判定と `Config.luau` の型の印だけで、文を足していない。`2289845` は `docs/i18n` だけ、`5489acb` は README と `docs/design.md` だけである。`f23885f..9b64b6f` で、表の出典の `Shohai.luau` の行と、「範囲」の表の `Config.luau`・`Serifu.luau` の行がずれた。`9b64b6f..3f05891` では、#144 #131 の `3f05891`（タッチで遊んでいる間は、出撃前の秘計の欄の案内と選んだ枚の札にボタン表記を添えない）で、タッチの案内と札の文が2つ増えた（hikei-tokugi.md の `Selection.Hikei.HintTouch`・`Selection.Hikei.BadgeMineTouch`。キーボードとゲームパッドの `Selection.Hikei.Hint`・`Selection.Hikei.BadgeMine` は文が同じで、タッチでは出なくなった）。#119 の `6fd1338`（注目がいなくなったら、カメラの向きの先に別の武将がいても反対側の段の武将か一番近い武将へすぐ移し、カメラの向きの先の武将へは猶予の後に移す。窓口 `SetChumoku` の指定を次の出撃の始まりで消す）と #131 の `4b7494a`（出撃前の画面を閉じた後に届いた拒否を出さず鳴らさない）は、文を足さずに出る場面を変えた。#109 の `0f00292`（戦闘のフェーズを離れたら先行入力を捨てる）、#151 #134 #181 の `39dd8e7`（救援が要る拠点で、ただ1人の攻め手だった将を倒した撃破も救援数に数える。リザルトの救援数が増えうる）、#68 #67 #56 の `2c33847`（同じクリップの行動が続くときのモーションのトラック）は、文を足していない。#91 の `f1f195c` はテストの名前だけ、`ce38d49` は `docs/i18n` だけである。`9b64b6f..3f05891` で、表の出典の `SelectionController.luau`・`HikeiSection.luau` の行と、「消した文言」の `KyotenService.luau` の行がずれた。`3f05891..84fc2ee` では、画面に出る文は増えず、変わらず、消えていない。#182 の `7597980`（戦闘の出撃メンバーの間から外れたら、自分の秘計の墨帯と実発火の帯をすぐ隠す）は、秘計の帯を出す間だけで、文を足していない（秘計の帯の文は、決着の後のリザルトの幕の下とイベントシーンへ持ち越さなくなった）。#151 の `4d6d0f7`（秘計の爆破罠と大火計がデータの兵数を減らした撃破も、救援が要る味方軍の拠点の中の部隊の分を救援数に数える）は、救援数の数え方だけで、文を足していない（リザルトの救援数が増えうる）。#138 #131 の `ce6c008`（出撃前の画面で、B と Y で選ぶボタンが移ったときの Cursor の音を1回にする）は、音だけで、文を足していない。#113 #181 の `6c76984` は `docs/design.md` とテストの注釈と名前だけ、#134 の `84fc2ee` は `CONTEXT.md` と README だけ、`33ab850` は `docs/i18n` だけである。`3f05891..84fc2ee` で、表の出典の `GekihaHyoji.luau`・`SumiobiHyoji.luau` の行と、「消した文言」の `KyotenService.luau` の行がずれた。`84fc2ee..46eabd8` でも、画面に出る文は増えず、変わらず、消えていない。#182 の `195d8c0`（戦闘の出撃メンバーの間から外れたら、拠点制圧の知らせを墨の払いなどの飾りだけでなく枠ごとすぐ消す）は、制圧の知らせを出す間だけで、文を足していない（拠点制圧の知らせの文は、決着の後のリザルトの幕の下へ持ち越さなくなった）。#134 の `5418364`（撤退か突破で行き先へ動いている部隊と上忍を、拠点の攻める軍に数えない）は、攻める軍の数え方だけで、文を足していない（撤退して出ていく相手だけがいる味方軍の拠点は救援が要るとみなさず、上忍の再起先には安全とみなすので、救援の部隊の「救援 → {拠点}」と上忍の再出撃の知らせの拠点の出る場面と、リザルトの救援数が変わりうる）。#134 の `46eabd8`（取り返した拠点で、配置でその拠点を守る防衛の部隊が担当を続けていれば所属の拠点兵へ戻し、守備の部隊を重ねて作らない）は、補充の決まりだけで、文を足していない（取り返した拠点の「{拠点の名前}の守備」が交戦の相手に入る場面が減る）。#16 #139 の `291106c` は `kensho/meshy-rig` と `docs/shots` だけ、`25ff18e` は `docs/i18n` だけである。`84fc2ee..46eabd8` で、表の出典の `GekihaHyoji.luau`・`HikeiNoticeController.luau` の行と、「消した文言」の `KyotenService.luau` の行がずれた。`46eabd8..edfacce` では、#119 の `62fd618`（右上の武将情報の上忍の部隊名を「{上忍の名前}の部隊」から上忍の名前だけにする。#119 の PM判断 2026-10-29）で、上忍の部隊名の文が変わった（hud.md の `Minimap.Shosai.ButaiName.Jonin` を {jonin} に直した。詳細の1行目は「◆ 味方将3の部隊」から「◆ 味方将3」に、2行目の交戦と迎え撃ちの相手は「交戦 vs 敵将1の部隊」「迎撃 → 敵将1の部隊」から「交戦 vs 敵将1」「迎撃 → 敵将1」になる。伏兵部隊・{拠点}の守備・{上忍}の増援・相手が分からないときの「敵の部隊」は変わらない）。文は増えず、消えていない（行は残した）。#139 の `700e7d2`（骨の体を操作キャラクターにしたとき、名札と大喝の「動揺」の札を頭の骨に、武器を右手の骨に付ける）は、付ける先だけで、文を足していない（今の操作キャラクターは R15 の体で、骨の体のモデルは Git に無いので、今の画面で出る場面は変わらない）。#16 #88 の `35cce10`（Meshy のリグのクリップを R15 で流す経路の書き換え）の `src/` は `Motions.luau` の注釈だけで、文を足していない。#139 の `b6b5d56`・`edfacce` と #119 #139 の `0e2dad8` は `docs/shots` だけ、#139 の `1479b15` は `kensho/meshy-rig` だけ、`83fa073` は `docs/i18n` だけである。`46eabd8..edfacce` で、表の出典の `DaikatsuService.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。`edfacce..99f3d65` でも、画面に出る文は増えず、変わらず、消えていない。#16 #139 の `aacdf35`（行動と型のモーションの ID を R15 の体と骨の体で分けて選び、窓口 `SetMotion` に体の指定と一時 ID を足す）は、流すモーションの選び方と窓口の文だけで、画面の文を足していない（今の ID はどれも 0 で、通常の出撃の見た目も変わらない）。#78 #109 の `83dea12`（窓口 `RecordClear` が試験用ステージでは記録しなかったと返し、窓口 `SetPartySize` の説明を足す）と #142 の `58c8217`（窓口 `SpawnNpc` の説明）は、窓口の文だけである。#117 #179 の `674596b`（拠点・つながり・経由点の目印が2個以上あるときに警告する）と #117 #139 の `0e7f612`（その警告の「の」の重なりと、窓口 `DumpJoninKotai` のモーションの ID の読み取り）は、warn と窓口の文だけである。#137 #56 #117 の `99f3d65`（倒れた体で、倒れる前に受けておいた先行入力の行動と、ガードで受けた硬直の後にガードへ戻る続きを始めない）は、行動の始め方だけで、文を足していない（通常攻撃とガードには前から文を添えていない）。`57e3172` は `docs/i18n` だけ、#139 の `ed1b394`・`f0f05ee` は `kensho/meshy-rig` だけ、#119 の `92c0109` は README だけである。`edfacce..99f3d65` で、表の出典の行はずれていない。`99f3d65..1e764bc` でも、画面に出る文は増えず、変わらず、消えていない。#139 #141 #16 の `c87b3ba`（刃を、型紙 `assets/karada/Jin.rbxmx` からサーバーが組んだ骨の体で出し、名札のずらしと仲間の体力バーも頭の骨の名札を見る）は、出す体と頭上の表示の付け先だけで、文を足していない（刃は既定のキャラクターなので、刃で出ている人の頭上の名札「刃」と大喝の「動揺」の札が、`700e7d2` の決まりで頭の骨に付くようになった。文と大きさは同じ。下の「出る場面が変わった文言」）。#139 #16 の `0e6fdf9` の `src/` は `Motions.luau` の注釈だけ、#139 #16 #67 #120 の `68df85a`（刃の骨の体の手裏剣セットと火遁のモーション20本の ID）は流すモーションだけで、文を足していない。`bd449b7` は `docs/i18n` だけ、#16 #67 #120 #139 の `b33cd16`・`dbb2d99` と #139 の `8cf1282`・`1e764bc` は `kensho/meshy-rig` と `docs/shots` だけである。`99f3d65..1e764bc` で、「範囲」の表の `Config.luau` の行がずれた。`1e764bc..f7226f7` でも、画面に出る文は増えず、変わらず、消えていない。#139 #87 #126 の `72f87df`（イベントシーンの役者を、骨の体を組めたキャラクター（刃）は骨の体の写しで演じる）は、役者の体と待機と歩きのモーションだけで、文を足していない（刃を演じる役者の頭上の名札「刃」が、`700e7d2` の決まりで頭の骨に付くようになった。文と大きさは同じ。下の「出る場面が変わった文言」）。#139 の `3a5b69e`（倒れた骨の体を、立っていた高さでダウンのモーションの仰向けの姿にする）と #139 #183 #119 の `299d52c`（名札のずらしと仲間の体力バーが、骨の体の頭を今のモーションの位置で求める）は、体の姿と位置の求め方だけで、文を足していない（倒れた刃の名札が仰向けの頭の骨の上に出て、刃の名札のずらしを今の頭の骨の位置で決める。下の「出る場面が変わった文言」）。#139 #137 の `f7226f7`（奈落へ落ちた骨の体を、体の消える高さに近づいたら倒れたことにする）は、倒れたことにする判定だけで、文を足していない（刃が奈落へ落ちたときも、1人の出撃では「力尽きた」の負けになり、2人以上の出撃では再出撃で兵力を使う。下の「出る場面が変わった文言」）。#139 の `df9b34c`（骨の体を待つ間の出現し直しの競合）と #137 #56 #117 #139 の `2c4f99f`（行動の倒れた体の判定を、出現し直しの判定にそろえる）は、出現と行動の始め方だけで、文を足していない。#139 #16 #67 #120 #141 #88 の `d5e4c59` の `src/` は窓口 `DumpMotions` の説明と返す値と注釈だけ、#117 の `7cb7060` はつながりの目印の warn の「の」の重なりの直しだけである。`4240b64` は `docs/i18n` だけである。`1e764bc..f7226f7` で、「範囲」の表の `Config.luau` の行がずれた。`f7226f7..72f24fb` でも、画面に出る文は増えず、変わらず、消えていない。#183 #139 の `4cf4faf`（仲間の頭上の体力バーをカメラの側へ寄せる量を、頭の向きに直して書く）は、文字と数の無いバーの位置だけで、文を足していない（名札の位置とずらしは変えていない）。#137 #56 の `72f24fb`（地上で先行入力にチャージ攻撃を持っている間に届いた、押しっぱなしの通常攻撃の送り直しを捨てる）は、先行入力の扱いと窓口 `Action`・`DumpAction` の文だけで、文を足していない（通常攻撃とチャージ攻撃には前から文を添えていない）。#139 #141 の `e18e10a` は ADR 0007 と README・`docs/design.md`・`kensho/meshy-rig`・Skill だけである。`f7226f7..72f24fb` で、表の出典の行はずれていない。`72f24fb..f8b301a` でも、画面に出る文は増えず、変わらず、消えていない。#139 #56 の `f4e1f4f`（骨の体の刃が歩きを離した後と緊急回避の後に滑り、走り出しも遅かったのを、自分のクライアントで水平の速さを Humanoid の目標の速さへ寄せて R15 の体にそろえる）は、体の動きだけで、文を足していない。#47 #139 の `8cce92f`（刃の右手に武器の手裏剣のモデルを付けない）は、モデルの見た目だけで、文を足していない（出撃前の画面の武器の名前「手裏剣」（names.md の `Buki.Shuriken.Name`）は同じ）。#183 #139 の `2bfc211` の `src/` は `Appearance.luau` の `headPositionOf`・`headCFrameOf` の注釈だけで、同じ commit で下の「出る場面が変わった文言」の名札のずらしの行も直した。#49 #139 の `f8b301a`（手裏剣セットの通常攻撃3段目の1枚投げを、半透明の板の仮エフェクトの代わりに、武器の手裏剣のモデルを写して飛ばす）は、見た目だけで、文を足していない。`e55a40f`・`b8fb6fe`・`475e0be` は `docs/shots` だけ、`895f98b`・`febfc94` は `docs/i18n` だけ、#179 の `9be2d56` は `docs/design.md` だけである。`72f24fb..f8b301a` で、表の出典の `Characters.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。`f8b301a..f82e21f` でも、画面に出る文は増えず、変わらず、消えていない。#49 #139 の `d09ed2e`（手裏剣セットの5段目の扇の3枚、チャージ攻撃 C5 の八方への3回、C6 の前への5本の3回の直線も、半透明の板の仮エフェクトの代わりに、武器の手裏剣のモデルを判定1つにつき1枚写して飛ばす）は、見た目だけで、文を足していない。#49 #139 の `6384acf`（手裏剣セットの1段目・3段目・5段目のモーションの区間の頭を詰め、判定の出る時刻に斬る・手裏剣を離すコマが来るようにする）は、流すモーションの区間だけで、文を足していない。#49 #139 の `f82e21f` の `src/` は `Motions.luau` の注釈の1行（直す前の遅れの秒）だけで、同じ commit で `docs/jin-kogeki.md` を足した。`57aff85`・`a29d165` は `docs/shots` だけ、`f624d83` は `docs/i18n` だけである。`f8b301a..f82e21f` で、表の出典の行はずれず、「範囲」の表の `Config.luau` の行がずれた。`f82e21f..565ad16` でも、画面に出る文は増えず、変わらず、消えていない。#49 #139 の `27a388f`（行動の Attribute からサーバーと同じ判定の時刻を返す `KogekiYotei.luau`）は、読み取りだけで、文を足していない。#49 #139 の `81164a0`（手裏剣セットの投げた手裏剣を、サーバーで写して飛ばす代わりに、クライアントの `NageShurikenController` が行動の Attribute とサーバーの時間軸から飛ばす）は、描く所を替えただけで、文を足していない。#49 #139 の `9fc42ab`（刃の通常攻撃1〜6段とチャージ攻撃 C1〜C6 の12項目に打つコマ `utsu` を書き、判定の時刻で区切った折れ線で流す）と`102bafb`（折れ線の節で1フレーム通り過ぎるのを、毎フレームのアニメーションの前に置き直して直す）は、流すモーションの区間と速さだけで、文を足していない。#49 #139 の `1d8f4a1`（斬る・蹴る技の半透明の板を手足の先の短い軌跡に、C4 の煙玉を広がる煙に、C6 の締めの球を地面の衝撃の輪に替え、当てた体に火花を足す）は、見た目だけで、文を足していない。#49 #139 の `de4b985` の `src/` は `Config.luau`・`Vfx.luau` の注釈だけである。`057afa1` は `docs/i18n` だけ、`9781074`・`565ad16` は `docs/jin-kogeki.md` だけである。`f82e21f..565ad16` で、表の出典の行はずれず、「範囲」の表の `Config.luau` の行がずれた。`565ad16..4d0e7ac` では、#138 の `26e757b`（祝賀・良報の音を OtoLogic の短い歓声に替えられるようにし、歓声を使う間はタイトル画面にクレジットを出す）で、タイトル画面のクレジットの文が1つ増えた（title-lobby.md の `Title.Credit`）。`26e757b` では素材が未登録で、窓口 `SetKankiShiken` で試す間だけ出た。#138 の `e0bc177`（本人が登録した歓声の素材のアセット ID を入れ、音量をそろえた）は、文を足さずに、クレジットを入室したときのタイトル画面にいつも出すようにした。#13 #24 #25 の `85cb383` と #13 #24 の `19a92e3`（顔を NINJAMCP の公式原画1枚にそろえ、5人の原画を登録した）は、顔の画像だけを替え、画像に文字は無い。#138 の `dd7f3c8`（ダウンの音を素材の 0.78 秒から鳴らす）は音だけ、#99 の `2854c3a`・`4bf0495`・`bece188`（上忍と首領ののけぞりの窓、反応を始めた敵の斬りをやめること、倒れていた間は踏ん張る間を減らさないこと）は敵の体の反応と窓口の文だけ、#49 #139 の `9f826d0`・`6ccf2d4`（手足を動かすモーションの無い体の仮の板、振り抜きの弧と手元の光）は見た目だけで、文を足していない。`804538e` は `docs/i18n` だけ、`4d0e7ac` は `docs/shots` だけである。`565ad16..4d0e7ac` で、表の出典の `Title.luau`・`TitleController.luau` の行と、「範囲」の表の `Config.luau`・`Sounds.luau` の行がずれた。`4d0e7ac..8e87a00` では、画面に出る文は増えず、変わらず、消えていない。#86 の `4144d53`（拠点の範囲の軍の色の板を、厚み 0.1・目印の下の面から 0.05 浮かせ・透明度 0.85 の薄い板にする）は、文字の無い板の見た目だけで、文を足していない。#49 #139 の `ac4ff88`（命中の火花・締めの一閃・C4 の煙玉・C6 の締めの衝撃・投げた手裏剣の残光の派手な版）と `b89cf9c`（斬る・蹴る技の振り抜きの弧・手元の光・手足の軌跡の派手な版と、今までの見た目と切り替える窓口 `SetKisekiHade`）は、見た目と窓口の文だけで、画面に出る文を足していない。`bbe2c01` は README と `docs/design.md` だけ、`c751a5c` は `docs/i18n` だけ、`8e87a00` は `docs/jin-kogeki.md` と `docs/shots` だけである。`4d0e7ac..8e87a00` で、表の出典の行はずれず、「範囲」の表の `Config.luau` の行がずれた。`8e87a00..c07f555` では、画面に出る文は増えず、変わらず、消えていない。#182 #138 の `e201512`（撃破数の節目の音を、#138 の短い歓声にする）は音だけで、節目の文と出る場面を変えていない。#56 #49 #139 の `5aa1882`（刃のガードカウンターの受けの集中光・返しの弧・締めの火花）・`0eb1a34`（ガードカウンター専用のモーション）・`c07f555`（返しの弧と受けの集中光をモーションに合わせる）は、見た目とモーションだけで、画面に出る文を足していない。`d984bc2` は `docs/i18n` だけ、`5172f7e`・`85f10e6` は `docs/jin-kogeki.md` だけ、`4b01f27` は `docs/jin-kogeki.md` と `docs/shots` だけである。`8e87a00..c07f555` で、表の出典にあるファイルのうち `GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Kanki.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。`c07f555..5a8585e` では、画面に出る文は増えず、変わらず、消えていない。#56 の `0cbe8cd`・`aeb3ee0`（刃のガードカウンターの受けの集中光を、後ろのカメラから刃の頭に隠れない高さと大きさにする）は値と注釈だけ、#139 の `ac2f61d`（骨の体の生きたままのダウンと起き上がりの間、各自の画面で腰の骨を持ち上げて頭の側を起こし、寝姿を地面に埋めない）は骨の姿だけ、#49 #139 の `81b26d5`（C4 の煙玉と締めの火花の重なりを抑え、窓口 `SetKemuriChosei` で前の版と切り替える）は見た目と窓口の文だけ、#56 #49 の `521d68e`（刀セットの技に手足を動かすモーションが入ったときも仮の板を出す）は仮の板を出すかの分かれ道だけで、画面に出る文を足していない。`ea57f33` は README と `docs/jin-kogeki.md` と `docs/shots` だけ、`b02a85c` は `docs/i18n` だけ、`5a8585e` は `docs/jin-kogeki.md` と `docs/shots` だけである。`c07f555..5a8585e` で、表の出典の行はずれず、「範囲」の表の `Config.luau` の行がずれた。`5a8585e..3d84eac` では、画面に出る文は増えず、変わらず、消えていない。#56 の `c262d73`（スマホとタブレットでガードを始めたときに、カメラをキャラクターの正面へ回す）は、カメラの向きと窓口の文だけで、画面に出る文を足していない。#119 の `3d84eac`（タブレットでもミニマップの下の武将の詳細の2段を出さず、左上の秘計の枚を小さくする）は、文を足さずに、タブレットで詳細の2段を出さなくし、中にいる拠点の固定札の置き場所が替わる画面を作り、タッチの秘計の枚を、名前を 20px・「済」を 14px にした 88×56px の小さい枚にした。英語の名前は小さい枚の 72px の欄を Taunt のほかは超える見込みで、見積もりの無かった `Hikei.Fukuhei.Name`（Ambush）に推定超過の印を付けた（印は79か所）。`66781e2` は `docs/i18n` だけである。`5a8585e..3d84eac` で、表の出典にあるファイルのうち `TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau` の行と、「範囲」の表の `Config.luau` の行がずれた。`3d84eac..d070362` は注釈と Lune だけで、文言の増減も印の増減も無い（79か所のまま）。`d070362..c6d4984` では、画面に出る文は増えず、変わらず、消えていない。#119 の `f07b25e`（キーボードをつないだタブレットも、詳細の2段を出さず秘計の枚を小さくするタブレットとみなし、窓口 `SetDeviceGiji` で端末を模擬できるようにする）は、文を足さずに、タブレットの判断のタッチの端末に、この遊びの間にキーボードの無いタッチの端末だった端末と、画面の物理的な大きさが Small のタッチの端末を足した（詳細の2段・タッチの秘計の小さい枚・タッチの配置の固定札の出る端末が増えた。画面の大きさごとの形は `3d84eac` と同じ）。#119 の `2eb322a`（窓口 `SetDeviceGiji` の模擬を off にしたときに、実機のキーボードをつなぐ前の記録を消さない）は記録の分け方と窓口の説明だけ、`c6d4984` は `TouchControls.luau` の注釈だけである。#139 の `87f7b88`（刃の骨の体が倒れた直後に約2浮くのと、止まった寝姿の胴と脚が地面に沈むのを直す）は、骨の体の Weld と腰の骨の値だけで文を足していないが、倒れた刃の頭上の名札が出る高さが変わった（下の「出る場面が変わった文言」）。#182 の `ec9b159` と #56 の `84298c1` は Lune のテストだけ、`23a7286` は `AGENTS.md` と `docs/pm-policy.md` だけである。`d070362..c6d4984` で、表の出典にあるファイルのうち `TouchControlsController.luau` の行がずれ、hud.md のその5か所を `c6d4984` の行に直した。「範囲」の表の `Config.luau` の行はずれていない。印は79か所のまま。`c6d4984..48dd1c4` では、画面に出る文は増えず、変わらず、消えていない。#179 の `5fb338c`（窓口 `SetSoloShibo` の出撃中の返事を「今の出撃は…のまま」にする）は窓口の返す文だけである。#144 の `9b09189`（ロビーへ戻るときとリトライで奥義ゲージを初めの値に戻す）は、奥義のストックの丸とゲージと、タッチの奥義のボタンの本数の数の値だけを変え、左下の枠の見出し「奥義」（hud.md の `Hud.OugiLabel`）の文と出る場面は同じである。#139 の `7ae50a2`（描いていない間に倒れた骨の体が描き始めに HipHeight 沈むのを直す）は、骨の体の Weld の値だけで文を足していないが、描いていない間に倒れた刃の頭上の名札が出る高さが変わった（下の「出る場面が変わった文言」）。#86 の `c333fbd`・`22a00a7`（拠点の範囲の軍の色の板を、範囲の地面の一番高い面から浮かせ、厚み 0.05・浮かせ 0.02 にする）は、文字の無い板の高さと厚みだけである。#49 の `9c26ecf`・`2678865`（命中の線を光だけ（既定）・飛び散る火花・今までの筋で切り替える窓口 `SetHibanaKata` を足し、飛び散る火花を攻撃元の側へ跳ね返す）と `d3d914f`（命中の棒の線を消し、光と波紋の1つの表現にして、版の切り替えと窓口をやめる）・`48dd1c4`（命中の波紋の出始めに輪の中を一瞬光らせる）は、文字の無い部品の見た目と窓口の文だけである。`c6d4984..48dd1c4` で、表の出典にあるファイルの行はずれず、「範囲」の表の `Config.luau` の行が2行後ろへずれた。印は79か所のまま。`48dd1c4..ecc340b` では、画面に出る文は増えず、変わらず、消えていない。#49 の `c834c8f`（締めの強い当たりを、C5 の3回目の8方向のような同じ技の1回の締めで最初の1体だけにまとめる）と `ecc340b`（プレイヤーより手前の命中の波紋の輪を、プレイヤーの所に出したときの画面の大きさまで縮め、火花の入れ物の Model を波紋の秒まで残す）は、文字の無い部品の見た目だけである。#142 の `19f840d`（窓口 `SetCharacter` をロビーのフェーズだけにし、ほかのフェーズでは何も変えずに断る）は、窓口の説明と返す文だけである。`48dd1c4..ecc340b` で、表の出典にあるファイルの行はずれず、「範囲」の表の `Config.luau` の行が1行後ろへずれた。印は79か所のまま。`ecc340b..f4c5937` では、画面に出る文は増えず、変わらず、消えていない。#142 の `c9931a3`（窓口 `SetKaradaDaiyaku` で、型紙の無いキャラクターを組めた型紙の骨の体で代役にする）と、#141 の `531e640`・`f4c5937`（その返す文の直し）は、窓口の説明と返す文だけである。#49 の `7119765`（上忍・首領の踏ん張りの黄色い×を琥珀の芯の光と受け止めの波紋に替える）は、文字の無い部品の見た目だけである。#143 の `0e61498`（上忍と首領の個体を組めた型紙の骨の体の写しで出す）は、骨の体の個体の頭上の名札を頭の骨に付けるが、文と大きさは同じである（`2cacd0c` の前は上忍と首領のキャラクターに型紙が無く、代役のときだけ。下の「出る場面が変わった文言」）。#142 の `406b44b`（下忍をクランの型紙の骨の体で出す）は、頭上の表示を出さない下忍の体と窓口の文だけである。`ecc340b..f4c5937` で、表の出典にあるファイルの行はずれず、「範囲」の表の `Config.luau` の行が18行後ろへずれた。印は79か所のまま。`f4c5937..762facf` では、画面に出る文は増えず、変わらず、消えていない。#141 の `32e4dc6`（イベントシーンの役者の雛形は、窓口 `SetKaradaDaiyaku` の代役をたどらない）は、役者の体の選び方だけで、役者の名札の文と大きさは同じである。#142 の `76c67d3`（骨の体の下忍に、刃の骨の体の写しの攻撃・のけぞり・起き上がりを流す）は、頭上の表示を出さない下忍のモーションと窓口の文だけである。#143 の `3966df3`（骨の体の上忍と首領に、下忍と同じ骨の写しの被弾の反応を流す）は、モーションと窓口の文だけで、骨の体の個体の頭の骨に付けた名札は反応の間モーションと一緒に動くが、文と大きさは同じである（`2cacd0c` の前は代役のときだけ。下の「出る場面が変わった文言」）。`f4c5937..762facf` で、表の出典にあるファイルの行も、「範囲」の表の `Config.luau` の行もずれていない。印は79か所のまま。`762facf..0f20fd5` では、画面に出る文は増えず、変わらず、消えていない（表の行は1行増えた）。#141 の `d822f32`（酉花の武器種 Doku と武器 DokuShuriken）で酉花の札の武器の名前を引く行が替わったので、names.md に `Buki.DokuShuriken.Name` の1行を足したが、文は前と同じ「手裏剣」である。#142 の `6e03256`（下忍に忍者刀を持たせる）の「忍者刀」は画面に出ない（「範囲」に足した）。#141 #142 #143 の `2cacd0c`（型紙8つ）は文字を持たないが、酉花・石舟斎・金鬼で出ている人と味方首領 ハヤテの個体と、それらの役者を骨の体にするので、頭上の名札と「動揺」の札が頭の骨に付く（文と大きさは同じ。下の「出る場面が変わった文言」）。#141 の `e29a569`（石舟斎の刀セット）と `caf6046`（金鬼の武器種 Zanbato と牛刀のモデル）は、モーション・判定・見た目の値と窓口 `DumpMotions` の文だけで、武器の名前の大典太と牛刀は同じである。#141 の `e80ed8c`・#141 #142 の `0f20fd5`・#142 の `e2f6b21`・#143 の `770917e` は、文字の無い見た目と処理だけである。`762facf..0f20fd5` で、表の出典にあるファイルのうち `Characters.luau` の行が1行、`Buki.luau` の行が9〜11行後ろへずれ、「範囲」の表の `Config.luau` の行が740行後ろへずれた。印は79か所のまま |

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
`0713a02`・`8688a48` は `4fa0f02` の時点のもの（`0713a02` の `ButaiJotai.luau` は `4fa0f02` まで同じ行）で、`0713a02` で消した文字列の行は `0697f7a` の時点のものである。
`54b5fc5` から `8386c6d` までは `ed76ce1` の時点のものである（`8386c6d` で消した「使用済み」の行は `7bf0b39` の時点）。
`557d1a9`・`57790bb` は `9d375a1` の時点のものである（`57790bb` の時点と同じ行。`57790bb` で消した「使用済み」の行は `ed76ce1` の時点）。
`76ef647`・`ecabfe5` はそれぞれの時点のものである（どちらも `10a7fd4` と同じ行）。
`dddeaa4` は `0697f7a` の時点のものである（`dddeaa4` の時点と同じ行）。
`f842cd1`・`4b32085`・`2d0e33b`・`d2035c6` は `d53c771` の時点のもの（`Sumiobi.luau` のほかは、どれもその commit の時点と同じ行）で、`2d0e33b` で消した文字列の行は `4fa0f02` の時点のものである。
`441f09e` はその時点のものである（`56ef62a` と同じ行。前の `迎撃 → {ikisaki}` の文の行は `c62fef9` の時点）。
`fb600bc` は `e8ffeeb` の時点のものである（`GundanNotice.luau`・`Serifu.luau` は `fb600bc` と同じ行。直した見出しの前の文の行は `1ca9846` の時点）。
`80a30e3` はその時点のものである（`a320a09` と同じ行）。
`264a60f`・`86f8b64` は `bdfb6fe` の時点のものである（どちらもその commit の時点と同じ行。`86f8b64` で消した札の行は、伏兵が `264a60f`、爆破罠が `93a80ea` の時点で、直した文の前の行は `a320a09` の時点）。
`1a93998` はその時点のものである（`d15ceb2` と同じ行）。
`3f05891` はその時点のものである。
`62fd618` はその時点のものである（書き換えた前の文の行は `46eabd8` の時点で、同じ397行）。
`26e757b` はその時点のものである（`4d0e7ac` と同じ行）。
`d822f32` はその時点のものである（`0f20fd5` では `Buki.luau` の35行）。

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
| `0713a02` | ミニマップの下の軍団の詳細を、兵力の数1つと名前・状態・士気の3行にして、字を大きくすること（#119 #181） | 兵力の文の頭と部隊なし（`ButaiJotai.luau:221,222`）、兵力と士気の行（`ButaiJotai.luau:526,549`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`ShosaiWaku.spec.luau`・`HudKankaku.spec.luau`）。兵数・予備兵・上忍の体力と低下の文（`ButaiJotai.luau:219,220,520,522,536,542,550,569,575,577,633,635,645`。`0697f7a` の時点）を消した | 兵力・士気・部隊なしは出る（hud.md に足し、直した）。消した文は出ない（hud.md から消した）。テストは出ない |
| `8688a48` | 撃破の節目と自分の秘計の発動の墨帯のカットイン（#182） | 朱の印の「秘\n計」（`Sumiobi.luau:93`）、確認用の Attribute（`SumiobiHyoji.luau` の `SaigoMoji`・`SaigoFuda`・`SaigoSetsumei` など）、テストの名前と期待する文（`Sumiobi.spec.luau`・`Config.spec.luau`）。帯の文は、節目の文（`GekihaEnshutsu.luau`）と、秘計の名前・系統の名前・説明（`Sumiobi.luau:578-580` が `Hikei.luau`・`Jukurendo.luau` から引く。`8688a48` の時点は472〜474行）を出す | 印は出る（hud.md に足した）。節目の文と、秘計の名前・系統の名前・説明は帯にも出る（下の「出る場面が変わった文言」）。Attribute とテストは出ない |
| `f842cd1` | 伏兵の実際の奇襲と爆破罠の実際の爆発の瞬間に、仕掛けた本人へ秘計の墨帯のカットインを出すこと（#182） | 大きい文字（`HikeiHakka.luau:40` の `MEI`）と説明（`HikeiHakka.luau:77,79,81`）、warn の文（`HikeiHakkaController.luau`・`HikeiService.luau`）、窓口 `DumpHikei` の説明の直し（`HikeiService.luau`）、確認用の Attribute（`SumiobiHyoji.luau` の `SaigoHakka`・`SaigoTsunagi`、`HikeiHakkaController.luau` の `HakkaKaisu` など）、テストの名前と期待する文（`HikeiHakka.spec.luau`・`RemoteSchema.spec.luau`） | 大きい文字と説明は出る（hud.md に足した）。伏兵と爆破罠の名前は実発火の帯の札にも出る（下の「出る場面が変わった文言」）。ほかは出ない |
| `4b32085` | 秘計の墨帯の説明を、演出専用の短い一文にすること（#182 #136） | 短い一文（`Hikei.luau:95,104,113,123,132,141,150,159`）と割合の文（`Hikei.luau:185`。百分率の「{p}%」は188行）、テストの名前と期待する文（`Hikei.spec.luau`・`Sumiobi.spec.luau`）。帯の文にするのは `Sumiobi.luau:582`（`4b32085` の時点は581行） | 短い一文と割合の文は出る（hikei-tokugi.md に足した）。説明（`Hikei.*.Description`）は墨帯に出なくなった（下の「出る場面が変わった文言」）。テストは出ない |
| `2d0e33b` | 常時 HUD の引き算で、左下の枠の顔の丸い絵と、枠の上の操作の案内と「操作」の札を消し、左下を墨の帯に組み直すこと（#182 #178） | 文字列を足していない。操作の案内の操作の名前（`InputMap.luau:156-160` の `hints`）、秘計の表記（`InputMap.luau:144` の `HikeiLabels`）、「操作」の札の文（`HUDController.luau:155` の `fudaText`）と表記（`InputMap.luau:91` の `InputMap.Sosa`）を消した（どれも `4fa0f02` の時点）。判断の `SosaAnnai.luau` とその検査、`Config.luau` の SosaAnnai 節も消した | 消した文は出ない（hud.md から11行を消した。通常攻撃とチャージ攻撃のキーボードの表記は `InputMap.luau` に残るが出ない。下の「消した文言」） |
| `d2035c6` | 兵力が尽きた生存将を単騎で戦わせることと、補充へ戻り始めた上忍の知らせ（#181 #102） | 札の突撃（`ButaiJotai.luau:186`）、補充の帰還の知らせの見出しと下の文（`GundanNotice.luau:108,124`）、帳簿の検査の問題の文（`Gundan.luau`）、出力の行と窓口 `DumpGundan`・`DumpHoshin`・`DumpJonin` の説明の直し（`GundanService.luau`・`HoshinService.luau`・`JoninService.luau`）、warn の文（`JoninService.luau`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`Gundan.spec.luau`・`GundanNotice.spec.luau`・`Hoshin.spec.luau`・`Tanki.spec.luau`）。帳簿の状態の防備（`Gundan.luau` の Jotai の Bobi）を消した（札の文の `ButaiJotai.luau:183` は残る） | 札と知らせの3つは出る（hud.md に足した）。札の防備は出なくなった（hud.md から消した。下の「消した文言」）。ほかは出ない |
| `a02297d` | 部隊を失った生存将を補充へ帰らせず、増援の便・出す位置・合流・孤立の判断と軍団の帳簿を足すこと（#181。戦場へのつなぎは `c62fef9`） | 増援の部隊の表示名の結び（`ButaiJotai.luau:178` の `ZOEN_NAME`。組むのは `ButaiJotai.luau:347` の `zoenNameOf`）、帳簿の検査の問題の文の足しと直し（`Gundan.luau`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`Gundan.spec.luau`・`Hoshin.spec.luau`・`Zoen.spec.luau`・`Config.spec.luau`）。文字列は消していないが、帳簿が帰還・帰還不能・再編中断に入らなくなった（`Gundan.luau`） | 増援の部隊名は、`c62fef9` で増援の部隊に表示名を付けて（`ButaiService.luau:449`）から出る（hud.md に足した）。札の帰還・帰還不能・再編中断、再編中断の2行目と理由、上忍の補充の帰還の知らせは出なくなった（hud.md から消した。下の「消した文言」）。ほかは出ない（検査・テスト） |
| `441f09e` | 増援を待つ防衛・救援の上忍の迎え撃ちと救援の歩きと、ミニマップの詳細の2行目（#181） | 迎え撃ちの2行目の頭「迎撃」を定数にした（`ButaiJotai.luau:245` の `GEIGEKI`。組むのは部隊の `ButaiJotai.luau:517` と部隊を失った上忍の `ButaiJotai.luau:616`。前は部隊の `迎撃 → {ikisaki}` の1つの文で、`ButaiJotai.luau:491`）、窓口 `DumpHoshin` の説明の直し（`HoshinService.luau`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`Hoshin.spec.luau`） | 「迎撃 → {ikisaki}」は出る（文は同じ。hud.md の `Minimap.Shosai.Jotai.Geigeki` の画面と出典を直した）。増援を待つ防衛・救援の上忍の2行目に、前からある「迎撃 → {相手}」「救援 → {拠点}」が出る（下の「出る場面が変わった文言」）。窓口とテストは出ない |
| `fb600bc` | 再起できない敵将の最終撃破の知らせと専用の音と討ち取りの台詞、予備兵なしの知らせの見出しの直し（#138） | 敵将の撃破の知らせの見出し（`GundanNotice.luau:130`。添える文は148行の空の文）、予備兵なしの知らせの見出しを一時退避に直した（`GundanNotice.luau:126`。前は `1ca9846` の108行の `{notice.name}は再出撃不可`）、討ち取りの台詞（`Serifu.luau:24` の `Uchitori`）、窓口 `DumpUchitori`・`RemoveGundanButai` の使い方・説明・返り値と誤りの文（`UchitoriService.luau`）、直した窓口 `DumpGundan` の説明（知らせの種類の Uchitori）と知らせの出力の行の形（添える文が無ければ括弧を付けない。`GundanService.luau`）、print と warn の文（`HokokuOtoKanri.luau`）、テストの名前と期待する文（`GundanNotice.spec.luau`・`HokokuOto.spec.luau`・`Uchitori.spec.luau`・`Config.spec.luau`） | 撃破の見出しは出る（hud.md に足した）。予備兵なしの見出しは出る（hud.md の行を直した）。台詞は出るが、台詞は一覧の外（「範囲」の表の台詞の数を 42 にした）。ほかは出ない（窓口・print・warn・テスト） |
| `31b71bc` | ミニマップの下の詳細の2段を武将（倒れていない上忍と首領）とその軍団だけにし、首領の段を足して拠点の段を外すこと（#119） | 首領の段の士気（`ButaiJotai.luau:678`。部隊の士気の `ButaiJotai.luau:601` と同じ「士気 {N}」を `shuryoShosaiOf` が組む）、窓口 `SetChumoku` の使い方・説明・返り値と誤りの文（`MinimapService.luau`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`ChumokuNidan.spec.luau`・`ShosaiWaku.spec.luau`）。拠点の段の文を組む `kyotenShosaiOf`（`e8ffeeb` の `ButaiJotai.luau:681-700`。日本語の文字列は `LabelSentaku.luau`・`KoteiFuda.luau`・`Hikei.luau` から引いていた）を消した | 首領の段の士気は出る（hud.md の `Minimap.Shosai.Shiki.Plain` の出典に足した）。拠点の段の5行と、武将のいない部隊（上忍の撃破の後に残った部隊・潜んでいる伏兵部隊）だけに出た2行目・理由・札の8行は出なくなった（hud.md から消した。下の「消した文言」）。ほかは出ない（窓口・テスト） |
| `80a30e3` | 落石の短い表示文を「道を塞ぎ、敵の兵站を切る」を基準にすること（#114 #162） | 落石地点の名札の2行目（`LabelSentaku.luau:172`。前は170行の「落石で敵の道を塞げる」）と墨帯の短い一文（`Hikei.luau:105`。前は104行の「道を塞ぎ、敵の兵站線を切る（一本道は{秒}秒）」）、テストの期待する文（`LabelSentaku.spec.luau`・`Hikei.spec.luau`） | 名札の2行目と短い一文は出る（hud.md の `Label.Rakuseki.Detail` と hikei-tokugi.md の `Hikei.Rakuseki.Tanbun` を直した）。テストは出ない |
| `264a60f` | 敵の目の前では伏兵を設置できないこと（#113） | 秘計の失敗の理由の文（`HikeiNotice.luau:41` の `NearTeki`「敵が近すぎて設置できません」。理由の型と並びは `Hikei.luau:48,86` で、型の注釈は画面に出ない）、窓口 `DumpFukuheiSecchi` の使い方・説明・返り値と誤りの文（`FukuheiService.luau`）、直した窓口 `DumpHikeiHandan` の説明（`fukuheiFuka`。`HikeiHandanService.luau`）、テストの名前と期待する文（`Fukuhei.spec.luau`・`HikeiHandan.spec.luau`・`HikeiNotice.spec.luau`・`Hikei.spec.luau`・`Config.spec.luau`） | 失敗の理由の文は出る（hud.md に足した。プレイヤーの本人だけに出る）。窓口とテストは出ない |
| `86f8b64` | 伏兵と爆破罠の設置物を世界に出さず、仕掛けた軍のミニマップに白い×だけを出すことと、伏兵の待機の期限の撤廃（#113 #116） | 伏兵の説明と墨帯の短い一文から期限の `{秒}` を外した（`Hikei.luau:97,98`。前は `a320a09` の94・95行の「足元に味方の部隊を{秒}秒潜ませ、…」「足元に部隊を{秒}秒潜ませ、…」）、伏兵部隊の札「伏兵 {heisu}」（`264a60f` の `FukuheiService.luau:233`）と爆破罠の札「爆破罠」（`93a80ea` の `BakuhawanaService.luau:138`）を消した、窓口 `DumpShikake` の説明と返り値（`MinimapService.luau`）、直した窓口 `DumpFukuhei` の説明（`senpuku` の置いてからの秒 `byo`。`FukuheiService.luau`）、テストの名前と期待する文（`Shikake.spec.luau`・`Hikei.spec.luau`・`Sumiobi.spec.luau`・`Config.spec.luau`） | 説明と短い一文は出る（hikei-tokugi.md の `Hikei.Fukuhei.Description`・`Hikei.Fukuhei.Tanbun` の出典と見積もりを直した）。2つの札は出なくなった（hud.md から消した。下の「消した文言」）。ミニマップの×は文字の無い部品で、窓口とテストは出ない |
| `1a93998` | 防衛・救援の部隊の担当の拠点を相手の軍に取られたら取り返しに向かう奪回と、ミニマップの詳細の2行目（#102） | 動きの理由の奪回（`ButaiJotai.luau:260` の `IDOU.Dakkai`。拠点の中にとどまって攻める待機の2行目「奪回 → {拠点}」を組むのは `ButaiJotai.luau:556`）、テストの名前と期待する文（`ButaiJotai.spec.luau`・`Hoshin.spec.luau`）。理由の一覧（`Hoshin.luau` の `riyuList`）と上忍の動きのコード（`ButaiJotai.luau` の `TANKI_IDOU`）の `Dakkai` は識別子 | 奪回は出る（`1a93998` で hud.md に足してあった。この照らし直しで出典・英訳案・見積もりを確かめ、印を `Minimap.Shosai.Jotai.IdouTo` の行にまとめた）。前は「帰還 → {拠点}」「守備（{拠点}）」「迎撃 → {相手}」が出た場面に出る（下の「出る場面が変わった文言」）。テストは出ない |
| `3f05891` | タッチで遊んでいる間は、出撃前の秘計の欄の案内と選んだ枚の札にボタン表記を添えないこと（#144 #131） | タッチの案内（`HikeiSection.luau:64` の「{max}枚まで」）と札（`HikeiSection.luau:275` の「{slot}枚目」。同じ行のキーボードとゲームパッドの「{slot}枚目  {key}」は前と同じ文） | 出る（hikei-tokugi.md に足した。タッチで遊んでいる間だけ） |
| `62fd618` | 右上の武将情報（ミニマップの詳細）の上忍の部隊名を「{上忍の名前}の部隊」から上忍の名前だけにすること（#119 の PM判断 2026-10-29） | 足した文字列は無い。上忍の部隊名の文（`ButaiJotai.luau:397` の `{joninName}の部隊`）を上忍の名前を返す `return joninName` に書き換えた。注釈（`ButaiJotai.luau`・`ButaiService.luau`・`MinimapController.luau`）と、テストの期待する文（`ButaiJotai.spec.luau`・`HudKankaku.spec.luau`・`Jonin.spec.luau`） | 上忍の部隊名は出る（hud.md の `Minimap.Shosai.ButaiName.Jonin` を {jonin} に直した。下の「直した文言」）。詳細の1行目と、交戦と迎え撃ちの相手（`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.Geigeki`）に名前だけが入る。注釈とテストは出ない |
| `26e757b` | 祝賀・良報の音を短い歓声に替えられるようにし、歓声を使う間はタイトル画面にクレジットを出すこと（#138） | タイトル画面のクレジット（`Kanki.luau:46` の `Kanki.CREDIT`「効果音：OtoLogic（CC BY 4.0）／一部編集」。`Title.luau:31` の `Title.creditsOf` が返し、`TitleController.luau:231` が書く）、窓口 `SetKankiShiken` の使い方・説明・返す文と誤りの文（`CombatService.luau`）、print の文（`KankiKanri.luau`）、テストの名前と期待する文（`Kanki.spec.luau`・`Title.spec.luau`・`HokokuOto.spec.luau`・`Sounds.spec.luau`・`Config.spec.luau`） | クレジットは出る（title-lobby.md に足した。歓声を使う間だけで、`26e757b` では窓口 `SetKankiShiken` で試す間だけ、`e0bc177` から入室したときのタイトル画面にいつも）。窓口・print・テストは出ない |
| `d822f32` | 酉花の武器種を手裏剣セットと分けて毒の Doku にし、武器を NINJAMCP の手裏剣に毒の見た目を付けた DokuShuriken にすること（#141 の PM判断 2026-11-01 16:07） | 武器の名前（`Buki.luau:26` の `DokuShuriken = "手裏剣"`）、注釈（`Buki.luau`・`Characters.luau`・`Config.luau`・`Kiseki.luau`・`Motions.luau`・`Vfx.luau`・`CombatService.luau`・`KisekiController.luau`・`NageShurikenController.luau`）、テストの名前と期待する文（`Characters.spec.luau`・`Config.spec.luau`・`Furinuki.spec.luau`・`Kiseki.spec.luau`・`Motions.spec.luau`・`ShurikenMitame.spec.luau`） | 武器の名前は出る（names.md に足した。酉花の札の詳細の1行目で、文は前と同じ「手裏剣」）。注釈とテストは出ない |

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
`0697f7a` より後ろは、画面に出る文を足すか消した `0713a02`（#119）と `8688a48`（#182）だけをこの表に足し、`dafcd92`（#134）・`639fcea`・`13bc22e`（#182）は下の「対象外にしたもの」にまとめた。
`0697f7a` の後ろの `8eab373`・`1fd8ebd`（`docs/i18n`）と、`cf62a6c`・`ff3e9bf`・`7cf8496`・`32510bd`（#89 #119 #182 #134 の docs/shots の画像）は `src/` を変えていない。
`8688a48` の後ろの `4fa0f02`（#182）は墨帯の見た目だけで日本語を含む文字列を足しておらず（下の「対象外にしたもの」）、`3b0bf24`（#182 の docs/shots の画像）は `src/` を変えていない。
`4fa0f02` より後ろは、画面に出る文を足すか消した `f842cd1`・`4b32085`・`2d0e33b`（#182）と `d2035c6`（#181）だけをこの表に足し、`2da527c`（#134）・`a841a4d`・`9643f7b`（#138）・`32b8ee7`（#182）・`13c2e5d`（#89）・`d53c771`（#181 #138 #182）は下の「対象外にしたもの」にまとめた（`13c2e5d` は文字列を消さずに、交戦の順番待ちを画面に出さなくした。下の「消した文言」）。
`4fa0f02` の後ろの `795e023`（`docs/i18n`）と、`d00e476`・`6a4ebb0`・`a47e9fb`（#134 #138 #182 の docs/shots の画像）は `src/` を変えていない。
`d53c771` より後ろは、画面に出る文を足した `a02297d`（#181）だけをこの表に足し、`a889db1`（#182 #136）・`2d8f275`・`c62fef9`（#181）と #99 の `7df2e7b`・`d5fae32`・`6c84cff`・`b64d937`・`99bd665`・`4d30b1f` は下の「対象外にしたもの」にまとめた（`a02297d` は文字列を消さずに、帰還・帰還不能・再編中断の文と補充の帰還の知らせを画面に出さなくした。下の「消した文言」）。
`d53c771` の後ろの `620dd92`・`48f1107`（`docs/i18n`）と、`7aef82d`・`9dcc384`・`f089987`・`7d1e481`（#89 #136 #181 #182 の docs/shots の画像）は `src/` を変えていない。
`c62fef9` より後ろは、画面に出る文の組み方を変えた `441f09e`（#181）だけをこの表に足し、`fc8a07c`（#181）・`28d9f26`（#89）・`83eadcb`（#99）・`56ef62a`（#181 #129）は下の「対象外にしたもの」にまとめた（`441f09e` は新しい文を足さずに、増援を待つ防衛・救援の上忍の2行目に前からある文を出すようにした。下の「出る場面が変わった文言」）。
`c62fef9` の後ろの `6a8798b`（`docs/i18n`）と `bf49a71`（#113 #114 の docs/shots の画像）と `3d318b8`（`AGENTS.md`）は `src/` を変えていない。
`56ef62a` より後ろは、画面に出る文を足すか変えた commit が無く、`66642e8`（#89）・`262262d`（#182）・`fb55533`（#99）は下の「対象外にしたもの」にまとめた。
`56ef62a` の後ろの `15dc25c`（`docs/i18n`）と `2d2fa7b`（#181 #99 の docs/shots の画像）は `src/` を変えていない。
`fb55533` より後ろは、画面に出る文を足すか変えた commit が無く、`160a4f4`（#181）・`69730b7`（#182）・`2b80277`・`be5670b`・`4e211de`（#99）・`3e0e382`（#102 #181）は下の「対象外にしたもの」にまとめた（`69730b7` は文字列を足さずに、実発火の帯を味方部隊の苦戦の間にも出すようにした。下の「出る場面が変わった文言」）。
`fb55533` の後ろの `e7040d7`（#182 の docs/shots の画像）、`375450e`（`docs/i18n`）、`99c1c26`（#99 #102 の docs/shots の画像）は `src/` を変えていない。
`3e0e382` より後ろは、画面に出る文を足すか変えた commit が無く、`aece9f2`・`b2269b6`（#102）・`4a4706e`（#99）・`95a7b2e`（#181）は下の「対象外にしたもの」にまとめた。
`3e0e382` の後ろの `5902458`（#181 の docs/shots の画像）、`2705b84`（`docs/i18n`）、`d7ea5f7`（#102 #182 の docs/shots の画像）は `src/` を変えていない。
`95a7b2e` より後ろは、画面に出る文を足すか変えた commit が無く、`b5fcbb9`（#102）・`30d03fe`（#181）・`d538dd8`・`1ca9846`（#99）は下の「対象外にしたもの」にまとめた。
`95a7b2e` の後ろの `4d723a4`（#102 #99 の docs/shots の画像）、`89d2280`（`docs/i18n`）、`f15ff34`（#136 の docs/shots の画像）は `src/` を変えていない。
`1ca9846` より後ろは、画面に出る文を足すか変えた `fb600bc`（#138）だけをこの表に足し、`b5bea36`（#102）・`62841f6`・`095169d`（#181）・`9d14e15`（#99）・`e8ffeeb`（#119）は下の「対象外にしたもの」にまとめた（`095169d` は文字列を消さずに、再編中の札と2行目を画面に出さなくした。下の「消した文言」。`e8ffeeb` は日本語の文字列を足さずに、今の文字列をミニマップの詳細の拠点の段の新しい組み方で並べた。下の「足した文言」）。
`1ca9846` の後ろの `303d9bb`（#181 #179 の docs/shots の画像）と `03254c4`（`docs/i18n`）は `src/` を変えていない。
`e8ffeeb` より後ろは、画面に出る文の組み方を変えた `31b71bc`（#119）だけをこの表に足し、`83578a3`（#142）・`8c4fe34`（#119）・`8bdaf15`（#113）・`5bccf4a`・`8ed17bf`・`84b61f0`（#134）は下の「対象外にしたもの」にまとめた（`31b71bc` は部隊の士気と同じ文を首領の段でも組み、拠点の段と武将のいない部隊の文を画面に出さなくした。下の「直した文言」「消した文言」）。
`e8ffeeb` の後ろの `8c21082`（#119 の docs/shots の画像）と `7083167`（`docs/i18n`）は `src/` を変えていない。
`84b61f0` より後ろは、画面に出る文を足すか変えた commit が無く、`8f04e19`（#142）・`4fbbda8`・`b1b1426`（#113）・`160a784`・`2369031`（#134）は下の「対象外にしたもの」にまとめた。
`84b61f0` の後ろの `6779876`（`docs/i18n`）は `src/` を変えていない。
`2369031` より後ろは、画面に出る文を足すか変えた commit が無く、`43db2e2`（#76）・`cc2bb7e`（#102）・`9da0aae`（#134）は下の「対象外にしたもの」にまとめた（`9da0aae` は文字列を足さずに、防衛の部隊の無い拠点と制圧の直後に守備の部隊を作る場面を広げた。下の「出る場面が変わった文言」）。
`2369031` の後ろの `f6e38f6`（`docs/i18n`）は `src/` を変えていない。
`9da0aae` より後ろは、画面に出る文を足すか変えた commit が無く、`78daabd`（#181 #113）・`e85a537`（#119）は下の「対象外にしたもの」にまとめた（`e85a537` は文字列を足さずに、ミニマップの詳細の2段に出す武将を自分の近くに絞った。下の「出る場面が変わった文言」）。
`9da0aae` の後ろの `5302517`（#119 #142 の docs/shots の画像）と `b3beb06`（#113 #181 の docs/shots の画像）は `src/` を変えていない。
`e85a537` より後ろは、画面に出る文を足すか変えた commit が無く、`6169f7a`（#181 #113）・`698002d`・`f913cbc`（#56）・`01ed1e5`・`4250256`（#183）・`e15e186`・`866d584`（#119）・`2ad3569`（#114）は下の「対象外にしたもの」にまとめた（`e15e186` は文字列を足さずに、ミニマップの詳細の2段の注目の移り先を両軍で一番近い武将にし、`866d584` はスマホの小さい画面で詳細の2段を出さなくし、`2ad3569` は落石の岩を両軍の移動を止める岩にした。下の「出る場面が変わった文言」）。
`e85a537` の後ろの `d50b63b`（#119 #179 の docs/shots の画像）、`a76b03a`・`6460c12`（`docs/i18n`）、`891eb4f`（#56 の `CONTEXT.md`・`docs/design.md`・`README.md`）、`c7c3f5a`（#114 の `docs/design.md`・`README.md`）は `src/` を変えていない。
`c7c3f5a` より後ろは、画面に出る文を変えた `80a30e3`（#114 #162）だけをこの表に足し、`a93e31d`（#56）・`5347911`・`5364c9b`（#119）・`d34569a`（#181 #113）・`908dcdf`・`6f426ff`（#114）は下の「対象外にしたもの」にまとめた（`5347911` は文字列を足さずに、スマホの小さい画面の判定を短い辺にし、`5364c9b` はその画面の固定札を省スペース版だけにし、`908dcdf` は自軍の岩だけでは部隊の孤立・撤退・再接続を起こさなくし、`6f426ff` は交戦中の組の間に岩が来たら組を解くようにした。下の「出る場面が変わった文言」）。
`c7c3f5a` の後ろの `3d64b85`（#183 #56 #119 #181 #114 の docs/shots の画像）、`086f1ab`（`docs/i18n`）、`9e83dd8`（#181 #113 の `docs/design.md`・`README.md`）、`a320a09`（#114 #162 の `CONTEXT.md`・`docs/design.md`・`README.md`）は `src/` を変えていない。
`a320a09` より後ろは、画面に出る文を足すか変えるか消した `264a60f`（#113）と `86f8b64`（#113 #116）だけをこの表に足し、`be45d29`・`d6fc3eb`（#119）・`0f207bc`・`bdfb6fe`（#113）・`911fea8`（#114 #113）・`93a80ea`（#116）・`295583a`（#134）と、テストだけの `e16fe24`（#119）・`6d9acb5`（#114）・`8c60926`（#181）は下の「対象外にしたもの」にまとめた（`d6fc3eb` は文字列を足さずに、スマホの小さい画面で中にいない拠点と秘計の地点の名札と兵糧庫の札を出さなくした。`86f8b64` は伏兵の期限を外したので、伏兵の期限切れの知らせも出なくなった。下の「出る場面が変わった文言」）。
`a320a09` の後ろの `03ce53b`・`7787ae0`・`d2d017a`（`docs/i18n`）と `95076e6`（#113 の docs/shots の画像）は `src/` を変えていない（`86f8b64` は `src/` と一緒に、`docs/i18n` の伏兵の説明と短い一文の行も直した）。
`bdfb6fe` より後ろは、画面に出る文を足すか変えるか消した commit が無く、`724feaf`・`d70fe73`（#113 #116）・`913d815`・`895b1bc`・`f86b9e7`・`281e267`（#113）・`4ba8f7e`・`0d8e48d`（#119）・`a03a9f5`（#124）は下の「対象外にしたもの」にまとめた（`895b1bc` は文字列を足さずに伏兵の設置を断る判定の地点を部隊を置く地点にし、`4ba8f7e`・`0d8e48d` はスマホの小さい画面で兵糧庫の札を置かれた直後から出さなくし、`a03a9f5` は誰も入れない大火計地域を選ばなくした。下の「出る場面が変わった文言」）。
`bdfb6fe` の後ろの `7b9dc10`（#113 #116 #119 の docs/shots の画像）、`abcbb8f`（`docs/i18n`）、`8bdee3c`（#124 の `tools/place/iga1_kari.luau` とテストと `docs/map/iga-1.md`・`iga-1.svg`）、`c79a288`（#124 #179 の docs/shots の画像）は `src/` を変えていない（`8bdee3c` の道具の確かめの文・誤りの文・テストの名前は、Studio のコマンドバーの出力と Lune だけに出る）。
`c79a288` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`3de54c1`（#124）・`55f1f16`（#181）・`0bc9ffd`・`abcf9a4`・`fe3aa00`・`d720ceb`（#114）・`05e9a9a`（#56）は下の「対象外にしたもの」にまとめた（`3de54c1` は誰も入れない大火計地域を、`0bc9ffd` は岩が落ちている落石地点を、文字列を足さずに名札の今使える地点から外し、`abcf9a4` は岩か壁越しの相手を伏兵の奇襲のきっかけから外し、`d720ceb` は走る増援の部隊にも理由の帰還・帰り道なしを書くようにした。下の「出る場面が変わった文言」）。
`c79a288` の後ろの `f2dd03a`（`docs/i18n`）と `1eaeb3b`（#113 #119 の docs/shots の画像）は `src/` を変えていない（`3de54c1` のテスト `tools/place/iga1_michi.spec.luau` の名前は、Lune だけに出る）。
`d720ceb` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`8c3c065`・`49dd2e2`・`bc75f79`（#56）・`e56b54d`（#114 #181）・`eae460f`・`1feab9c`（#114）・`16245b4`（#114 #113）は下の「対象外にしたもの」にまとめた（`eae460f` は道の障壁の無いステージで岩の端の外にいる部隊を失った上忍を、まっすぐの道筋が岩にかかる拠点へ向かわせなくし、`1feab9c` は率いる部隊が岩か壁に隔てられた上忍を伏兵の奇襲のきっかけにせず、追撃でも隔てられた将の部隊と交戦を始めなくし、`16245b4` は伏兵の設置を断る判定から岩か壁に隔てられた相手を除いた。下の「出る場面が変わった文言」）。
`d720ceb` の後ろの `76f41a3`（`docs/i18n`）は `src/` を変えていない。
`16245b4` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`e3806d5`・`cc358a0`（#56）・`4908a26`・`a6d1bfa`（#114）は下の「対象外にしたもの」にまとめた（`4908a26` は伏兵の追撃と単騎の上忍の戦いで、道の障壁の壁が隔てる相手を削らなくした。下の「出る場面が変わった文言」）。
`16245b4` の後ろの `8d99969`（`docs/i18n`）は `src/` を変えていない。
`a6d1bfa` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`299ca05`（#113）は下の「対象外にしたもの」にまとめた（`299ca05` は将へ合流する前の増援の部隊を伏兵の奇襲のきっかけにしなくした。下の「出る場面が変わった文言」）。
`a6d1bfa` の後ろの `1d39624`（`docs/i18n`）は `src/` を変えていない。
`299ca05` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`5cfe84a`（#56）・`743af5f`（#182）・`38e09ec`（#134）・`3558c8c`（#114）は下の「対象外にしたもの」にまとめた（`743af5f` は連続撃破が途切れたときに札を静かに消す場面を増やした。下の「出る場面が変わった文言」）。
`299ca05` の後ろの `4ef5940`（`docs/i18n`）は `src/` を変えていない。
`3558c8c` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`20661ef`・`5c89cb4`（#179）・`9933d4d`（#134）・`4e8fdb4`（#114）・`37f97bc`（#182）・`6801ad3`（#102）は下の「対象外にしたもの」にまとめた（`20661ef` は残り1の兵力をほかの人の再出撃が予約している間は兵力0の負けにせず待たせ、`9933d4d` は本陣から切れた兵糧庫どうしの間を兵站線に入れず、`4e8fdb4` は道の障壁の壁を挟んだ部隊どうしの交戦を始めずに解き、`37f97bc` はタッチの配置で連続撃破の札を撃破の右に置ける画面を増やした。下の「出る場面が変わった文言」）。
`3558c8c` の後ろの `e75c50e`（`docs/i18n`）と `9b54de7`（#99 #114 の README と `docs/design.md`）は `src/` を変えていない。
`5c89cb4` より後ろは、画面に出る文を足した `1a93998`（#102）だけをこの表に足し、`64e1182`（#182）・`76a9e2c`（#102）・`db99a36`（#99）・`faffb2e`（#182）・`675fc7d`（#183）・`29d52ed`・`9b07db2`（#102）と、`Config.luau` の注釈だけの `ff07901`（#76）は下の「対象外にしたもの」にまとめた（`76a9e2c` は担当の拠点から離れた防衛の部隊が担当の拠点へ道に沿って向かう間も「迎撃 → {相手}」を出し、`faffb2e` は PC の窓で詳細の2行目を出す通常の2段の窓を増やし、`9b07db2` は敵軍の単騎の上忍も攻め先の後方を奪い返されたら「撤退 → {拠点}」で下がるようにした。下の「出る場面が変わった文言」）。
`5c89cb4` の後ろの `9605660`（`docs/i18n`）と `d15ceb2`（#102 の `docs/design.md`）は `src/` を変えていない（`faffb2e`・`1a93998` は `src/` と一緒に `docs/i18n` の行も直した）。
`d15ceb2` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`b438540`・`d5ec737`（#102）・`587125a`（#182）・`3987c00`（#99）は下の「対象外にしたもの」にまとめた（`d5ec737` は相手の拠点の中にとどまって攻め続ける部隊の2行目を、「待機」から向かう間と同じ「攻略 → {拠点}」などにした。`587125a` の数え直しで、`faffb2e` の PC の窓の変化が幅 248〜399 にも続くと分かった。下の「出る場面が変わった文言」）。
`d15ceb2` の後ろの `faf9fca`（`docs/i18n`）は `src/` を変えていない（`d5ec737`・`587125a` は `src/` と一緒に `docs/i18n/hud.md` の行も直した）。
`3987c00` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`e90ec0b`・`684223b`（#102）・`a3fb2eb`（#102 #113）は下の「対象外にしたもの」にまとめた（`e90ec0b` は救援が要る自分の軍の拠点の中にとどまって救援を続ける部隊の2行目を、「待機」から向かう間と同じ「救援 → {拠点}」にした。下の「出る場面が変わった文言」）。
`3987c00` の後ろの `f07fd67`（#102 の docs/shots の画像）、`6b0b92d`（`docs/i18n`）、`7255dcd`（#134 の docs/shots の画像）、`3a48605`（#102 の docs/shots の画像）は `src/` を変えていない（`e90ec0b` は `src/` と一緒に `docs/i18n/hud.md` の行も直した）。
`a3fb2eb` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`da70684`（#89）・`c302fd1`（#181 #114）・`efcf7c9`（#110 #109）・`48aa102`（#91）・`771357b`（#100 #106 #107 #117）は下の「対象外にしたもの」にまとめた（どれも、画面に出る文の出る場面の決まりを変えていない。`48aa102` は歩いて奈落へ落ちた上忍と首領の個体を出し直すので、その個体の頭上の名札も前からの決まりで出し直す）。
`a3fb2eb` の後ろの `bf00d4a`（`docs/i18n`）と `413db24`（#106 #99 の README と `docs/design.md`）は `src/` を変えていない。
`771357b` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`d6e5de1`（#89）・`d54b2bd`（#91 #134）・`be8cad8`（#91）・`a25dfac`（#182 #35 #125）・`1921c3f`（#125 #138）・`8a3be80`（#147 #62）・`3238e39`（#82 #142）・`be06c4c`（#82 #102）・`f23885f`（#181 #114）は下の「対象外にしたもの」にまとめた（どれも、画面に出る文の出る場面の決まりを変えていない。`be8cad8` は奈落の上に残った部隊を失った上忍を近づけば出し直すので、その個体の頭上の名札も前からの決まりで出し直し、`f23885f` は壁越しの増援の合流を遅らせるので、単騎の将の段の1行目が「◆ {上忍の名前}の部隊」に替わる時刻が遅れうる）。
`771357b` の後ろの `0fd8c13`（`docs/i18n`）は `src/` を変えていない。
`f23885f` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`d34df4b`（#125）・`686e0dc`（#109 #127）・`59048c0`（#123 #128 #135 #102）・`1bd600e`（#119 #94）・`9b64b6f`（#91）は下の「対象外にしたもの」にまとめた（`d34df4b` は戦闘のフェーズを離れたら戦闘中の台詞の枠を隠し、出していた1本と順番待ちを捨てるので、台詞と話者の名前をリザルト・ロビー・次の戦闘へ持ち越さない。下の「出る場面が変わった文言」。ほかの4つは、画面に出る文の出る場面の決まりを変えていない。`686e0dc` は窓口 `Finish` で見出しと理由が食い違うリザルトを作れなくし、`9b64b6f` は手裏剣打ちと衝撃波が岩と道の障壁の壁の向こうの相手に当たらなくなる）。
`f23885f` の後ろの `2289845`（`docs/i18n`）と `5489acb`（#144 #178 #182 の README と `docs/design.md`）は `src/` を変えていない。
`9b64b6f` より後ろは、画面に出る文を足した `3f05891`（#144 #131）だけをこの表に足し、`f1f195c`（#91）・`0f00292`（#109）・`6fd1338`（#119）・`39dd8e7`（#151 #134 #181）・`2c33847`（#68 #67 #56）・`4b7494a`（#131）は下の「対象外にしたもの」にまとめた（`6fd1338` は注目がいなくなったときの移り先の順と窓口 `SetChumoku` の指定の解除を、`4b7494a` は出撃前の画面を閉じた後に届いた拒否を出さないことを変えたので、下の「出る場面が変わった文言」にも書いた。`39dd8e7` はリザルトの救援数の数え方だけを変えた）。
`9b64b6f` の後ろの `ce38d49`（`docs/i18n`）は `src/` を変えていない。
`3f05891` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`4d6d0f7`（#151）・`7597980`（#182）・`ce6c008`（#138 #131）・`6c76984`（#113 #181）は下の「対象外にしたもの」にまとめた（`7597980` は戦闘の出撃メンバーの間から外れたら自分の秘計の墨帯と実発火の帯をすぐ隠すので、秘計の帯の文を決着の後のリザルトの幕の下とイベントシーンへ持ち越さない。下の「出る場面が変わった文言」。`4d6d0f7` はリザルトの救援数の数え方だけを、`ce6c008` は出撃前の画面の Cursor の音だけを変え、`6c76984` はテストの注釈と名前だけ）。
`3f05891` の後ろの `33ab850`（`docs/i18n`）と `84fc2ee`（#134 の `CONTEXT.md` と README）は `src/` を変えていない。
`84fc2ee` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`195d8c0`（#182）・`5418364`（#134）・`46eabd8`（#134）は下の「対象外にしたもの」にまとめた（`195d8c0` は戦闘の出撃メンバーの間から外れたら拠点制圧の知らせを枠ごとすぐ消すので、制圧の知らせの文を決着の後のリザルトの幕の下へ持ち越さない。`5418364` は撤退か突破で動いている相手を拠点の攻める軍に数えないので、救援の部隊の「救援 → {拠点}」と上忍の再出撃の知らせの拠点が出る場面が変わり、`46eabd8` は取り返した拠点で元の防衛の部隊を所属の拠点兵へ戻すので、取り返した拠点の守備の部隊名が交戦の相手に入る場面が減る。3つとも下の「出る場面が変わった文言」）。
`84fc2ee` の後ろの `25ff18e`（`docs/i18n`）と `291106c`（#16 #139 の `kensho/meshy-rig` と `docs/shots`）は `src/` を変えていない。
`46eabd8` より後ろは、画面に出る文を変えた `62fd618`（#119）だけをこの表に足し、`700e7d2`（#139）と、`Motions.luau` の注釈だけの `35cce10`（#16 #88）は下の「対象外にしたもの」にまとめた（`700e7d2` は骨の体を操作キャラクターにしたときの名札と「動揺」の札の付け先だけを変え、今の操作キャラクターの R15 の体では出る場面が変わらない）。
`46eabd8` の後ろの `b6b5d56`・`edfacce`（#139 の `docs/shots` の画像）、`83fa073`（`docs/i18n`）、`1479b15`（#139 の `kensho/meshy-rig`）、`0e2dad8`（#119 #139 の `docs/shots` の画像）は `src/` を変えていない。
`edfacce` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`aacdf35`（#16 #139）・`83dea12`（#78 #109）・`674596b`（#117 #179）・`58c8217`（#142）・`0e7f612`（#117 #139）・`99f3d65`（#137 #56 #117）は下の「対象外にしたもの」にまとめた（どれも、画面に出る文の出る場面の決まりを変えていない。`aacdf35` は流すモーションの選び方を、`99f3d65` は倒れた体で始める行動を変え、ほかの4つは窓口の文と警告の文だけを変えた）。
`edfacce` の後ろの `57e3172`（`docs/i18n`）、`ed1b394`・`f0f05ee`（#139 の `kensho/meshy-rig`）、`92c0109`（#119 の README）は `src/` を変えていない（`aacdf35`・`99f3d65` は `src/` と一緒に README を、`aacdf35` は `docs/design.md` も、`674596b` は `CONTEXT.md` も直した）。
`99f3d65` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`c87b3ba`（#139 #141 #16）・`0e6fdf9`（#139 #16）・`68df85a`（#139 #16 #67 #120）は下の「対象外にしたもの」にまとめた（`c87b3ba` は刃を骨の体で出すので、刃で出ている人の頭上の名札と「動揺」の札が頭の骨に付く。下の「出る場面が変わった文言」。`0e6fdf9` は `Motions.luau` の注釈だけ、`68df85a` は刃の骨の体で流すモーションの ID だけを変えた）。
`99f3d65` の後ろの `bd449b7`（`docs/i18n`）、`b33cd16`（#16 #67 #120 #139 の `kensho/meshy-rig`）、`dbb2d99`（同じ issue の `kensho/meshy-rig` と `docs/shots`）、`8cf1282`（#139 の `kensho/meshy-rig` と `docs/shots`）、`1e764bc`（#139 の `kensho/meshy-rig`）は `src/` を変えていない（`c87b3ba` は `src/` と一緒に `assets/karada`・`tools/karada` を足し、README・`default.project.json`・`kensho/meshy-rig` を直した。`0e6fdf9` は README・`docs/design.md`・`kensho/meshy-rig` も、`68df85a` は README・`kensho/meshy-rig` も直した）。
`1e764bc` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`3a5b69e`（#139）・`72f87df`（#139 #87 #126）・`df9b34c`（#139）・`d5e4c59`（#139 #16 #67 #120 #141 #88）・`7cb7060`（#117）・`2c4f99f`（#137 #56 #117 #139）・`299d52c`（#139 #183 #119）・`f7226f7`（#139 #137）は下の「対象外にしたもの」にまとめた（`72f87df` はイベントシーンの刃の役者を骨の体で演じるので、役者の名札が頭の骨に付き、`3a5b69e` は倒れた骨の体をダウンの仰向けの姿にするので、倒れた刃の名札が仰向けの頭の骨の上に出て、`299d52c` は名札のずらしが刃の名札を今の頭の骨の位置で数え、`f7226f7` は奈落へ落ちた刃を倒れたことにするので、「力尽きた」の負けと再出撃の兵力の文が出る。下の「出る場面が変わった文言」。`df9b34c` は出現し直しの競合を、`2c4f99f` は倒れた体の行動の判定を変え、`d5e4c59` と `7cb7060` は窓口の文と返す値、警告の文、注釈だけを変えた）。
`1e764bc` の後ろの `4240b64`（`docs/i18n`）は `src/` を変えていない（`72f87df`・`2c4f99f`・`299d52c`・`f7226f7` は `src/` と一緒に README を、`d5e4c59` は README・`docs/design.md`・`kensho/meshy-rig` も直した）。
`f7226f7` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`4cf4faf`（#183 #139）・`72f24fb`（#137 #56）は下の「対象外にしたもの」にまとめた（`4cf4faf` は文字の無い仲間の体力バーをカメラの側へ寄せる量の書き方を、`72f24fb` は押しっぱなしの通常攻撃の送り直しが先行入力のチャージ攻撃を上書きするかと、窓口の文と注釈だけを変えた。どちらも、画面に出る文の出る場面の決まりを変えていない）。
`f7226f7` の後ろの `e18e10a`（#139 #141 の ADR 0007 と README・`docs/design.md`・`kensho/meshy-rig`・Skill）は `src/` を変えていない（`4cf4faf` は `src/` と一緒に README を、`72f24fb` は README・`docs/design.md` も直した）。
`72f24fb` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`f4e1f4f`（#139 #56）・`8cce92f`（#47 #139）・`2bfc211`（#183 #139）・`f8b301a`（#49 #139）は下の「対象外にしたもの」にまとめた（`f4e1f4f` は骨の体の歩きの加速と止まり方を、`8cce92f` は刃の右手に武器のモデルを付けるかを、`f8b301a` は手裏剣セットの3段目の投げた手裏剣の見た目を変え、`2bfc211` は注釈だけを変えた。どれも文字を出さず、画面に出る文の出る場面の決まりを変えていない）。
`72f24fb` の後ろの `e55a40f`（#139 #183 の `docs/shots` の画像）、`895f98b`・`febfc94`（`docs/i18n`）、`b8fb6fe`（#139 #179 #87 の `docs/shots` の画像）、`9be2d56`（#179 の `docs/design.md`）、`475e0be`（#47 #139 の `docs/shots` の画像）は `src/` を変えていない（`f4e1f4f`・`8cce92f`・`f8b301a` は `src/` と一緒に README を、`2bfc211` は README と `docs/i18n` も直した）。
`f8b301a` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`d09ed2e`・`6384acf`・`f82e21f`（どれも #49 #139）は下の「対象外にしたもの」にまとめた（`d09ed2e` は手裏剣セットの5段目・C5・C6 の投げた手裏剣の見た目を、`6384acf` は1段目・3段目・5段目で流すモーションの区間を変え、`f82e21f` は注釈だけを変えた。どれも文字を出さず、画面に出る文の出る場面の決まりを変えていない）。
`f8b301a` の後ろの `57aff85`・`a29d165`（#49 #139 の `docs/shots` の画像）と `f624d83`（`docs/i18n`）は `src/` を変えていない（`d09ed2e`・`6384acf` は `src/` と一緒に README を直し、`f82e21f` は `docs/jin-kogeki.md` を足した）。
`f82e21f` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`27a388f`・`81164a0`・`9fc42ab`・`102bafb`・`1d8f4a1`・`de4b985`（どれも #49 #139）は下の「対象外にしたもの」にまとめた（`27a388f` は判定の時刻の読み取りを足し、`81164a0` は投げた手裏剣を描く所をクライアントへ移し、`9fc42ab`・`102bafb` は刃の12項目で流すモーションの区間と速さを変え、`1d8f4a1` は斬る・蹴る技の軌跡と C4 の煙と C6 の締めの衝撃の輪と命中の火花の見た目を変え、`de4b985` は注釈だけを変えた。どれも文字を出さず、画面に出る文の出る場面の決まりを変えていない）。
`f82e21f` の後ろの `057afa1`（`docs/i18n`）、`9781074`・`565ad16`（#49 #139 の `docs/jin-kogeki.md`）は `src/` を変えていない（`1d8f4a1`・`de4b985` は `src/` と一緒に README を直した）。
`565ad16` より後ろは、画面に出る文を足した `26e757b`（#138）だけをこの表に足し、`85cb383`（#13 #24 #25）・`19a92e3`（#13 #24）・`dd7f3c8`（#138）・`2854c3a`・`4bf0495`（#99）・`9f826d0`・`6ccf2d4`（#49 #139）・`bece188`（#99）・`e0bc177`（#138）は下の「対象外にしたもの」にまとめた（`e0bc177` は歓声の素材を登録したので、`26e757b` で足したタイトル画面のクレジットが入室したときにいつも出るようになり、下の「出る場面が変わった文言」にも書いた。`85cb383`・`19a92e3` は顔の画像を公式原画1枚に替え、`dd7f3c8` はダウンの音の鳴らし始めを、`2854c3a`・`4bf0495`・`bece188` は上忍と首領と窓口で出した敵の反応を、`9f826d0`・`6ccf2d4` は斬る・蹴る技の見た目を変えた。どれも画面に出る文を足していない）。
`565ad16` の後ろの `804538e`（`docs/i18n`）と `4d0e7ac`（#138 #13 の `docs/shots` の画像）は `src/` を変えていない（`85cb383` は `src/` と一緒に `assets/faces`・`docs/design.md`・`docs/story` を、`19a92e3` は `assets/faces/prompt.md` を、`26e757b`・`4bf0495`・`e0bc177` は README を、`2854c3a`・`bece188` は README・`docs/design.md` を、`9f826d0`・`6ccf2d4` は README・`docs/jin-kogeki.md` を直した）。
`4d0e7ac` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`4144d53`（#86）・`ac4ff88`・`b89cf9c`（#49 #139）は下の「対象外にしたもの」にまとめた（`4144d53` は拠点の範囲の軍の色の板の厚み・浮かせる高さ・透明度を、`ac4ff88` は命中の火花・締めの一閃・C4 の煙玉・C6 の締めの衝撃・投げた手裏剣の残光の見た目を、`b89cf9c` は斬る・蹴る技の振り抜きの弧・手元の光・手足の軌跡の見た目を変え、今までの見た目と切り替える窓口 `SetKisekiHade` を足した。どれも文字を出さず、画面に出る文の出る場面の決まりを変えていない）。
`4d0e7ac` の後ろの `bbe2c01`（#138 の README と `docs/design.md`）、`c751a5c`（`docs/i18n`）、`8e87a00`（#49 #139 #86 の `docs/jin-kogeki.md` と `docs/shots` の画像）は `src/` を変えていない（`4144d53`・`b89cf9c` は `src/` と一緒に README を直した）。
`8e87a00` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`e201512`（#182 #138）・`5aa1882`・`0eb1a34`・`c07f555`（#56 #49 #139）は下の「対象外にしたもの」にまとめた（`e201512` は撃破数の節目の音を短い歓声に替え、`5aa1882` は刃のガードカウンターの見た目を受けの集中光・返しの弧・締めの火花にし、`0eb1a34` はガードカウンター専用のモーションを流し、`c07f555` は返しの弧と受けの集中光をそのモーションに合わせた。どれも文字を出さず、画面に出る文の出る場面の決まりを変えていない）。
`8e87a00` の後ろの `d984bc2`（`docs/i18n`）、`5172f7e`・`85f10e6`（#49 #139 の `docs/jin-kogeki.md`）、`4b01f27`（#49 #139 #86 の `docs/jin-kogeki.md` と `docs/shots` の画像）は `src/` を変えていない（`e201512` は `src/` と一緒に README と `docs/design.md` を直した）。
`c07f555` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`0cbe8cd`（#56 #49）・`aeb3ee0`（#56）・`ac2f61d`（#139）・`81b26d5`（#49 #139）・`521d68e`（#56 #49）は下の「対象外にしたもの」にまとめた（`0cbe8cd`・`aeb3ee0` は刃のガードカウンターの受けの集中光の高さと大きさを、`ac2f61d` は骨の体の生きたままのダウンと起き上がりの間の寝姿を、`81b26d5` は C4 の煙玉と締めの火花の芯と煙の密度を変えて前の版と切り替える窓口 `SetKemuriChosei` を足し、`521d68e` は刀セットの技に手足を動かすモーションが入ったときも仮の板を出すようにした。どれも文字を出さず、画面に出る文の出る場面の決まりを変えていない）。
`c07f555` の後ろの `ea57f33`（#49 #56 #139 の README と `docs/jin-kogeki.md` と `docs/shots` の画像）、`b02a85c`（`docs/i18n`）、`5a8585e`（#49 #56 #139 の `docs/jin-kogeki.md` と `docs/shots` の画像）は `src/` を変えていない（`ac2f61d` は `src/` と一緒に README と `docs/shots/139` の画像を、`81b26d5` は README と `docs/jin-kogeki.md` を直した）。
`5a8585e` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`c262d73`（#56）・`3d84eac`（#119）は下の「対象外にしたもの」にまとめた（`c262d73` はスマホとタブレットでガードを始めたときにカメラをキャラクターの正面へ回す処理を直し、`3d84eac` はタブレットでもミニマップの詳細の2段を出さず、左上の秘計の枚を名前と「済」を残した小さい枚にした。`3d84eac` は文字列を足していないが、詳細の2段と固定札の出る場面と、タッチの秘計の枚の名前と「済」の文字の大きさを変えた。下の「出る場面が変わった文言」）。
`5a8585e` の後ろの `66781e2`（`docs/i18n`）は `src/` を変えていない（`c262d73`・`3d84eac` は `src/` と一緒に README を直した）。
`3d84eac` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`31d8c0e`（#56）・`d070362`・`f07b25e`（#119）・`ec9b159`（#182）・`84298c1`（#56）・`2eb322a`（#119）・`87f7b88`（#139）・`c6d4984`（#119）は下の「対象外にしたもの」にまとめた（`31d8c0e`・`d070362`・`c6d4984` は注釈と Lune だけ、`ec9b159`・`84298c1` は Lune のテストだけを変えた。`f07b25e` はキーボードをつないだタブレットもタブレットとみなすようにして窓口 `SetDeviceGiji` を足し、`2eb322a` はその模擬をやめたときに実機の記録を消さないようにし、`87f7b88` は倒れた刃の骨の体の浮きと寝姿の沈みを直した。どれも文字列を足していないが、`f07b25e` は詳細の2段・タッチの秘計の小さい枚・タッチの配置の固定札の出る端末を、`87f7b88` は倒れた刃の頭上の名札の高さを変えた。下の「出る場面が変わった文言」）。
`3d84eac` の後ろの `e4d747d`・`7a22c70`（`docs/i18n`）と `23a7286`（`AGENTS.md` と `docs/pm-policy.md`）は `src/` を変えていない（`f07b25e`・`87f7b88`・`c6d4984` は `src/` と一緒に README を直し、`87f7b88` は `docs/shots/139`、`c6d4984` は `docs/shots/119` の画像を足した）。
`c6d4984` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`5fb338c`（#179）・`9b09189`（#144）・`7ae50a2`（#139）・`c333fbd`（#86）・`9c26ecf`（#49）・`22a00a7`（#86）・`2678865`（#49）・`d3d914f`（#49）・`48dd1c4`（#49）は下の「対象外にしたもの」にまとめた（`5fb338c` は窓口 `SetSoloShibo` の出撃中の返す文を直し、`9b09189` はロビーへ戻るときとリトライで奥義ゲージを初めの値に戻し、`7ae50a2` は描いていない間に倒れた骨の体が描き始めに HipHeight 沈むのを直し、`c333fbd`・`22a00a7` は拠点の範囲の軍の色の板を範囲の地面の一番高い面から浮かせて薄くし、`9c26ecf` は命中の線を光だけ（既定）・飛び散る火花・今までの筋で切り替えて窓口 `SetHibanaKata` を足し、`2678865` は飛び散る火花を攻撃元の側へ跳ね返して幅を約2倍にし、`d3d914f` は命中の筋と一閃（棒の線）を消して光と波紋の輪の1つの表現にし、版の切り替えと窓口 `SetHibanaKata` をやめ、`48dd1c4` は波紋の出始めに輪の中を一瞬光らせた。どれも画面に出る文字列を足していないが、`7ae50a2` は描いていない間に倒れた刃の頭上の名札の高さを変えた。下の「出る場面が変わった文言」）。
`c6d4984` の後ろの `3552d36`（`docs/i18n`）は `src/` を変えていない（`5fb338c`・`9b09189`・`c333fbd` は `src/` と一緒に README を直し、`22a00a7` は README と `docs/shots/86` の画像、`2678865`・`d3d914f` は README と `docs/shots/49` の画像も足し、`48dd1c4` は `src/` と一緒に `docs/shots/49` の画像を足した）。
`48dd1c4` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`c834c8f`（#49）・`19f840d`（#142）・`ecc340b`（#49）は下の「対象外にしたもの」にまとめた（`c834c8f` は締めの強い当たり（大きな芯と金の暈・金の大きな波紋）を、C5 の3回目の8方向のような同じ技の1回の締めで最初の1体だけにまとめ、`19f840d` は窓口 `SetCharacter` をロビーのフェーズだけにしてほかのフェーズでは何も変えずに断るようにし、`ecc340b` はカメラから見てプレイヤーより手前の命中の波紋の輪をプレイヤーの所に出したときの画面の大きさまで縮め、火花の入れ物の Model を波紋の秒まで残した。どれも画面に出る文字列を足しておらず、画面に出る文の出る場面の決まりを変えていない）。
`48dd1c4` の後ろの `c5897a7`（`docs/i18n`）は `src/` を変えていない（`ecc340b` は `src/` と一緒に README を直し、`docs/shots/49` の画像を足した）。
`ecc340b` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`c9931a3`（#142）・`7119765`（#49）・`531e640`（#141）・`0e61498`（#143）・`406b44b`（#142）・`f4c5937`（#141）は下の「対象外にしたもの」にまとめた（`c9931a3` は窓口 `SetKaradaDaiyaku` を足して、型紙の無いキャラクターを組めた型紙の骨の体で代役にできるようにし、`7119765` は上忍・首領の踏ん張りの黄色い×を琥珀の芯の光と受け止めの波紋に替え、`531e640`・`f4c5937` は `SetKaradaDaiyaku` の代役をやめたときの返す文を直し、`0e61498` は上忍と首領の個体を、`406b44b` は下忍を、組めた型紙の骨の体の写しで出すようにした。どれも画面に出る文字列を足していない。`0e61498` は骨の体の上忍と首領の頭上の名札を頭の骨に付けるので、下の「出る場面が変わった文言」にも書いた）。
`ecc340b` の後ろの `249dc22`（#49 の `docs/jin-kogeki.md` と `docs/shots/49` の画像）と `d41347a`（`docs/i18n`）は `src/` を変えていない（`7119765` は `src/` と一緒に `docs/shots/49` の画像を足し、`531e640` は README を直して `docs/shots/49` の画像を足し、`f4c5937` は README と `docs/adr/0007-meshy-player-characters-as-bone-bodies.md` を直した）。
`f4c5937` より後ろも、画面に出る文を足すか変えるか消した commit が無く、`32e4dc6`（#141）・`76c67d3`（#142）・`3966df3`（#143）は下の「対象外にしたもの」にまとめた（`32e4dc6` はイベントシーンの役者の雛形を、窓口 `SetKaradaDaiyaku` の代役をたどらずに自分の型紙の骨の体か仮の見た目（R15）で作るようにし、`76c67d3` は骨の体の下忍に刃の骨の体の写しの攻撃・のけぞり・起き上がりのモーションを流し、`3966df3` は骨の体の上忍と首領にも同じ写しの被弾の反応のモーションを流すようにした。どれも画面に出る文字列を足していない。`3966df3` は骨の体の上忍と首領の頭の骨に付けた名札が反応の間に動くので、下の「出る場面が変わった文言」の `0e61498` の行に書き足した）。
`f4c5937` の後ろの `f8490c3`（#141 の `docs/shots/141` の画像）、`d621e83`（`docs/i18n`）、`762facf`（#142 #143 の `docs/adr/0007-meshy-player-characters-as-bone-bodies.md` と `docs/shots/142`・`docs/shots/143` の画像）は `src/` を変えていない（`32e4dc6`・`76c67d3`・`3966df3` は `src/` だけを変えた）。
`762facf` より後ろは、酉花の武器の名前の行を足した `d822f32`（#141）だけをこの表に足し、`e2f6b21`（#142）・`770917e`（#143）・`e80ed8c`（#141）・`6e03256`（#142）・`e29a569`（#141）・`caf6046`（#141）・`0f20fd5`（#141 #142）は下の「対象外にしたもの」にまとめた（`e2f6b21` は骨の体の下忍の倒れたときのモーション、`770917e` は骨の体の上忍の歩きの寄せ、`e80ed8c` は酉花の命中の光の色と透明度、`6e03256` は下忍の手の忍者刀、`e29a569` は石舟斎の刀セットのモーションと弧と握り、`caf6046` は金鬼の斬馬刀セットと牛刀のモデル、`0f20fd5` はイベントシーンで武器の毒の滴りを隠す処理と C4 の暈だけを変え、どれも画面の文を足していない。`6e03256` の「忍者刀」は `Buki.names` に入ったが画面に出ない）。
`762facf` の後ろの `0560b72`（`docs/i18n`）、`2cacd0c`（#141 #142 #143 の `assets/karada` と README と ADR 0007）、`76570cf`（#141 #142 #143 の `docs/shots` の画像）、`36998a5`（#68 の `kensho/meshy-rig`）、`a4dbd81`（#141 #142 の `docs/shots` の画像）、`c0fa698`（#68 #141 の `kensho/meshy-rig`）は `src/` を変えていない。ただし `2cacd0c` の型紙は文の出る場面を変える（下の「出る場面が変わった文言」）。`d822f32` は `src/` と一緒に `assets/weapons/DokuShuriken.model.json` を足し、`6e03256` は `assets/weapons/Ninjato.model.json` を足して README と `CONTEXT.md` を直し、`e29a569` は README と ADR 0007 を、`caf6046` は `assets/weapons/Gyuto.model.json`・`kensho/meshy-rig/tools/techniques.luau`・README・`CONTEXT.md`・`docs/design.md`・ADR 0007 を直し、`0f20fd5` は `CONTEXT.md` と `docs/design.md` を直して `docs/shots/141` の画像を足した。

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
守備の補充の決まり（守備が 0 になってから `Config.luau` の Kyoten 節の HojuMachi 0.5 秒で、1回に HojuHeisu 6 兵まで。`84b61f0` から、守備が目標 ShubiMokuhyo 10 を下回ったら 0.5 秒で不足分をまとめて足す）と、空待ちの待ち（GeninKotai 節の KaramachiWait 0.5 秒）は、守備の兵数と個体を出す早さだけを変え、文字を出さない（補充は耐久を戻さず、名札の耐久の文の作りも変わらない）。
補充のテンポの記録に足した `hyoji`・`hyojiKind` と、`DumpKyoten` の `hojuIn` の返し方は、記録と窓口の JSON の値で、画面に出ない。
#76 の `fc6fe19` で直した窓口（`SetMaxKotai`・`DumpKotaiFuka`）の説明も、画面に出ないので対象外にした。
個体の上限の既定（GeninKotai 節の MaxKotai）を 40 から 60 にし（`43db2e2` から 80）、先読みとプールに置ける数（KotaiPool 節の Prewarm・MaxIdle）を上げたのは、出す下忍の個体の数だけで、文字を出さない（下忍は頭上に名前を出さない。「範囲」の表の下忍と上忍の頭上の名前）。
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
守る者のいない拠点をすぐ制圧すること（`5bccf4a` で外した）は、耐久の数と所属だけを変え、名札の文は変えていない。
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
#134 の `dafcd92` で直した窓口（`SetKyotenGun`・`SetKyotenTaikyu`）の説明と、`KyotenService.luau`・`Kyoten.luau`・`Config.luau` の説明の文は、画面に出ないので対象外にした（耐久の上限の値は、名札と固定札に数として出る。hud.md の「拠点と秘計の地点の名札」）。
#182 の `639fcea`・`13bc22e` は、連続撃破の数の部品の箱の幅（`GekihaEnshutsu.suujiHakoOf`）だけで、日本語を含む文字列を足していない。
#134 の `2da527c` は、味方軍の通常拠点の耐久の上限の値と、`Config.luau`・`Kyoten.luau`・`KyotenService.luau` の説明だけで、日本語を含む文字列を足していない（耐久の上限は、名札と固定札に数として出る）。
#138 の `a841a4d`・`9643f7b` は、右上の知らせに良報・悪報の音を付けただけで（`HokokuOto.luau`・`HokokuOtoKanri.luau`・`Sounds.luau`。`Sounds.luau` は場面の説明だけで、「範囲」の表の素材の出典の記録はずれない）、日本語を含む文字列を足していない。確認用の Attribute（`HokokuOtoKanri` の `SaigoHokoku`・`HokokuKiroku`・`NarashitaKaisu`・`OsaetaKaisu`）は画面に出ない。
#182 の `f842cd1` で足した窓口 `DumpHikei` の説明の直し（実発火の記録 `hakka`）と、`HikeiService.luau`・`HikeiHakkaController.luau` の warn の文、確認用の Attribute（`PlayerGui.Sumiobi` の `SaigoHakka`・`SaigoTsunagi`・`HakkaKaisu`・`SaigoHakkaKind`・`SaigoHakkaKatachi`・`SaigoHakkaOto`・`SaigoHakkaMachi`）は、画面に出ないので対象外にした。
#182 の `32b8ee7` は、連続撃破の 28px の数の部品の箱の高さ（`GekihaEnshutsu.suujiHakoOf`）だけで、日本語を含む文字列を足していない。
#182 の `2d0e33b` で消した確認用の Attribute（左下の枠の `KaoChara`・`KaoMieru` と、操作の案内の `AnnaiKaisu`・`AnnaiRiyu`・`AnnaiHyoki`）は、もともと画面に出ない。
#89 の `13c2e5d` で足した窓口 `Ridatsu` の使い方・説明・返り値（「部隊 {id} は交戦していない」など）と、直した窓口（`DumpKosen`・`DumpKosenKotai`・`WarpButai`）の説明、`MinimapService.luau` の出力の `[交戦]` の行は、画面に出ないので対象外にした。
#181 の `d2035c6` で直した窓口（`DumpGundan`・`DumpHoshin`・`DumpJonin`）の説明（`shiraseKikan`・`tanki`・`tankiDecision`・`tankiAite`）、`GundanService.luau` の出力の行（「軍団 {id} の上忍 {joninId} の単騎」）、`JoninService.luau` の warn の文、帳簿の検査の問題の文（`Gundan.luau`。突撃は予備兵が無いなど）は、画面に出ないので対象外にした。
#181 #138 #182 の `d53c771` は、補充の帰還の知らせの音（`HokokuOto.luau`）と、`Sumiobi.luau`・`GekihaHyoji.luau` の注釈と検査の名前だけで、日本語を含む文字列を足していない。
#182 #136 の `a889db1` は、墨帯の説明が入るかを確かめる Lune の見積もり（`Sumiobi.spec.luau`）だけを直し、画面に出る文を変えていない（日本語の短い一文の見積もりは `48f1107` で合わせた）。
#99 の `7df2e7b`・`d5fae32`・`6c84cff`・`b64d937`・`99bd665`・`4d30b1f` で足した窓口（`SetOshimodoshi`・`DumpKiri`・`SetKogekiHoseiInput`）の使い方・説明・返り値と誤りの文、直した窓口（`DumpEnemies`・`DumpJoninKotai`・`Action`）の説明、`DamageService.luau` の出力の行（押し戻しと踏ん張り）、`Hanno.luau`・`FumikomiDosa.luau` の warn の文は、画面に出ないので対象外にした。
#99 の `b64d937`・`99bd665` の攻撃の向きの補正の記録（`PushController.luau` が LocalPlayer の Attribute `KogekiHoseiLog` に書く「選び直し」「発生前」「振り始め」「横」「実移動」「前進」「中断」の文）は、確かめる用の値で画面に出ない。
#99 の `d5fae32` の踏ん張りの仮エフェクト（`Vfx.funbari`。足元に広がる輪と火花）と、`7df2e7b`・`d5fae32` の押し戻し、`6c84cff` の踏み込み、`b64d937`・`4d30b1f` の攻撃の向きの補正は、形と動きだけで文字を出さない。
#181 の `2d8f275` は、部隊を失った上忍の2行目を書く順（`ButaiJotai.luau` の `joninJotaiText`）だけで、日本語を含む文字列を足していない（下の「出る場面が変わった文言」）。
#181 の `a02297d`・`c62fef9` で足した窓口 `DamageZoen` の使い方・説明・返り値と誤りの文、直した窓口（`DumpGundan`・`DumpJonin`・`DumpGeninKotai`）の説明、`GundanService.luau`・`ZoenService.luau`・`GeninKotaiService.luau` の出力の行（増援を出した・合流した・孤立で止めた・出せなかった、再編を打ち切った）と、帳簿の検査の問題の文（`Gundan.luau`）は、画面に出ないので対象外にした（`c62fef9` で `ButaiService.luau` が増援の部隊に付ける表示名は、`a02297d` の `ButaiJotai.zoenNameOf` の文。上の「拾った commit」）。
増援の便の判断の理由と出来事の種類（`Zoen.luau`・`ZoenService.luau` の `Bin`・`Machi`・`Mantan`・`Ichinashi`・`Shippai`・`Gouryu`・`Hanare` など）と、軍団の状態のコードの `Zoen` は識別子で、画面に出ない。
#181 の `fc8a07c` で足した窓口 `DumpZoenKotai`・`SetZoenKotai` の使い方・説明・返り値と誤りの文と、`ZoenService.luau` の合流の出力の行に足した待った秒・見えている兵・一番遠い兵は、画面に出ないので対象外にした。
`fc8a07c` の合流の理由（`Zoen.luau` の `GouryuRiyu` の `Tochu`・`KotaiMachi`・`Gouryu`・`Machikiri`）は識別子で、窓口と出力の記録にだけ出る。増援の個体の歩く速さ（`GeninKotaiService.luau`・`EnemyService.setKotaiSpeed`）と、`Config.luau` の Zoen 節の KotaiGouryuKyori・KotaiMachi は、動きと値だけで文字を出さない（合流を待つ間の増援の部隊名と2行目は、下の「出る場面が変わった文言」）。
#89 の `28d9f26` は、上忍同士の戦いの相手の選び方（`Kosen.luau`・`KosenKumi.luau`・`JoninService.luau`）と、窓口 `DumpJonin` の説明と返す値の `joninAite` だけで、画面に出る文を足していない。
#181 の `441f09e` で直した窓口 `DumpHoshin` の説明（迎え撃ちの相手の部隊 `butai`）は、画面に出ないので対象外にした。
`441f09e` で `JoninService.luau` から `ButaiJotai.joninJotaiCodeOf` に移した上忍の動きのコードと、足したコードの `Geigeki`・`Kyuen` は識別子で、画面には「迎撃 → {相手の部隊名}」「救援 → {拠点}」の文を出す（上の「拾った commit」と下の「出る場面が変わった文言」）。頭の「迎撃」は定数 `ButaiJotai.GEIGEKI` に置いたが、迎え撃ちの理由の文を動きの理由の表（`ButaiJotai.IDOU`）に足したのではない（上の `dd6b51b` の段落のとおり、迎え撃ちは `Minimap.Shosai.Jotai.Geigeki` で出す）。
#99 の `83eadcb`（PM判断 2026-10-23「壁・道の障壁・永続落石を抜けない」）は、吹き飛び・打ち上げの体が落石の岩をすり抜けない軌道（`Trajectory.luau`・`Hanno.luau`）と、`Config.luau` の EnemyReaction 節の RockSlideOff だけで、日本語を含む文字列を足していない（当たった面の種類の `Land`・`Wall`・`RockWall`・`RockTop` は識別子）。
#181 #129 の `56ef62a`（#181 の PM判断 2026-10-23 07:33 の見直し条件「見た目と兵力が食い違う」）は、道の縁から入った個体を中へ寄せる先の点が近いときに延ばす計算（`MichiShoheki.luau` の `nextPoint`）と、道具のテスト（`tools/place/iga1_michi.spec.luau`）と docs だけで、日本語を含む文字列を足していない。
`fc8a07c`・`28d9f26`・`441f09e`・`83eadcb`・`56ef62a` のテストの名前と期待する文（`Zoen.spec.luau`・`Kosen.spec.luau`・`ButaiJotai.spec.luau`・`Hoshin.spec.luau`・`Trajectory.spec.luau`・`MichiShoheki.spec.luau`・`Config.spec.luau`）も、画面に出ない。
#89 の `66642e8`（PM判断 2026-10-23「攻撃される側を1人に限定しない」）は、上忍同士の戦いの狙いと片方向の攻撃（`Kosen.joninNerai`・`Kosen.joninSenjoStep` と `JoninService.luau` の `fightJonin`）と、窓口 `DumpJonin` の説明と返す値（`joninAite` を最後の間隔に攻撃した相手の上忍にし、攻撃してきた上忍の並び `joninKogekisha` を足した）だけで、画面に出る文を足していない。ミニマップの詳細の「交戦 vs …」（hud.md の `Minimap.Shosai.Jotai.Kosen`）と Attribute の Kosen は、今までどおり最初の相手である。
#182 の `262262d`（10/22 の気づき「系統の札・秘計の名前の札の枠の右の縁が、名前の段の切り抜きで 1px ほど欠けて見える」）の名前の段の並べ方（`Sumiobi.meiDanOf`）と縁の太さの定数（`Sumiobi.IN_FUCHI`・`Sumiobi.FUDA_FUCHI`）は、画面に文字を出さない（印・名前・札の文と画面での位置は前と同じ。上の「はみ出しの推定と対処案」）。
#99 の `fb55533`（#179 の報告の残件「pickSpot・placeCharacter は落石の岩を数えない」）は、個体を出す位置と道の障壁の外から戻す位置を落石の岩の並びの外へ寄せる計算（`Rakuseki.luau` の `gawaOf`・`narabiNoNaka`・`oshidasu`・`sotoOf` と、`RakusekiService.luau`・`EnemyService.luau`・`GeninKotaiService.luau`・`JoninKotaiService.luau`）と、窓口 `DumpRakuseki` の説明と返す値（`umatta`・`yose`）と、`EnemyService.luau` の warn の文（落石の岩の外へ寄せられなかった）だけで、画面に出る文を足していない。
`66642e8`・`262262d`・`fb55533` のテストの名前と期待する文（`Kosen.spec.luau`・`Sumiobi.spec.luau`・`Rakuseki.spec.luau`）も、画面に出ない。
#181 の `160a4f4`（PM判断 2026-10-23 11:45「増援として移動中の兵は、敵味方共通で合流を優先し、近くのプレイヤーや他部隊を自発的に追って攻撃しない」）で足した窓口 `SetZoenYusen` の使い方・説明・返り値と、直した窓口（`DumpGundan`・`DumpZoenKotai`・`DumpEnemies`）の説明と返す値（`DumpGundan` の合流の記録の `tooi`、`DumpZoenKotai` の `nerai`・`tooi`・`yusen`）、`ZoenService.luau` の合流の出力の行に足した届かなかった兵（「{名前}（距離 {kyori}・標的 {狙い}・{理由}）」。狙いが無ければ「無し」）は、画面に出ないので対象外にした。
`160a4f4` の届かなかった理由の手がかり（`Zoen.luau` の `TodokanaiRiyu` の `Nerai`・`Hanno`・`Kiri`・`Shoheki`・`Ichi`・`Tomaru`・`Hashiru`）は識別子で、窓口と出力の記録にだけ出る。走る間の個体の狙いを抑える決まり（`Zoen.neraiOsaeOf` と `EnemyService.luau`・`GeninKotaiService.luau`）と、`Config.luau` の Zoen 節の KotaiMachi の注釈は、動きと注釈だけで文字を出さない（合流を待つ距離と上限は同じなので、増援の部隊名と「合流 → {上忍の名前}」が出る決まりは変わらない）。
#182 の `69730b7`（PM判断 2026-10-23 11:45「実発火の見せ場を通常の苦戦で消さない」）で足した確認用の Attribute（`PlayerGui.Sumiobi` の `SaigoHakkaKusen`・`HakkaKusenKaisu`）は画面に出ず、危機の出来事の種類（`DaiEnshutsu.luau` の `KikiDekigoto` の `Koritsu`・`Kusen`・`Gundan`）は識別子である（実発火の帯の出る場面は、下の「出る場面が変わった文言」）。
#99 の `2b80277`・`be5670b`・`4e211de`（#99 の残件）で足した窓口 `WarpToHikeiChiten` の返り値（「{プレイヤーの名前} を {地点} の落石の岩の外 ({x}, {z}) へ移した」）と、直した窓口 `DumpRakuseki` の説明と返す値（`yose` の種類 `Player` と、出す位置の候補を選ばなかった記録 `miokuri` の `Mukou`・`Kasanari`）、`MichiShohekiService.luau` の warn の文は、画面に出ないので対象外にした（窓口の返す文は「範囲」の表で開発用）。プレイヤーを戻す・移す位置と、下忍と増援の個体を出す位置の候補を落石の岩で寄せるか選ばない計算（`Rakuseki.luau` の `yokogiru`・`kasanaru` と、`RakusekiService.luau`・`HaichiService.luau`・`MichiShohekiService.luau`・`EnemyService.luau`・`GeninKotaiService.luau`）は、位置だけで文字を出さない。
#102 #181 の `3e0e382`（`441f09e` の Studio で見つけた、防衛の敵将2が味方将3の部隊のそばで戦わずに立ち続けた不具合）で直した窓口 `DumpJonin`（`kotaiNerai`）・`DumpJoninKotai`（見た目だけの型 `furi`）の説明と返す値は、画面に出ないので対象外にした。個体として出ている単騎の上忍もデータの上で戦う決まり（`Tanki.fightsInData`・`Tanki.chikazukuIchi` と `JoninService.luau`・`JoninKotaiService.luau`）は、相手の部隊の兵力と上忍の体力の数を減らし、個体に型のモーションを振らせるだけで、文字を出さない（ミニマップの詳細の交戦の2行目と苦戦の札は部隊の交戦の組から決めるので、決まりは変わらない。交戦中の部隊の兵が単騎の上忍にも削られれば、苦戦に早く届くことはある）。
`160a4f4`・`69730b7`・`2b80277`・`be5670b`・`4e211de`・`3e0e382` のテストの名前と期待する文（`Zoen.spec.luau`・`DaiEnshutsu.spec.luau`・`HikeiHakka.spec.luau`・`Rakuseki.spec.luau`・`Tanki.spec.luau`）も、画面に出ない。
#102 の `aece9f2`（PM判断 2026-10-23 13:45「近くに実体のある将と兵が互いを攻撃できる形へ」）で足した窓口 `DumpTankiSeme` の説明と返す値（単騎の上忍の個体へ斬りかかっている下忍の個体の `butai`・`kyori`・`todoku`・`health` と、斬りかかられる上忍の一覧 `mato`）と、直した窓口 `DumpJoninKotai`（斬りかかっている下忍の体の数 `seme`）・`DumpJonin`（`kotaiNerai` を、型で狙う相手を持つか下忍の個体に斬りかかられている上忍にした）の説明と返す値は、画面に出ないので対象外にした。
単騎の上忍の個体と相手の軍の下忍の個体が斬り合う決まり（`Tanki.semeOf`・`Tanki.semeDamage` と、`EnemyService.luau` の斬りかかり、`JoninKotaiService.luau` の `hitKarada`・`semeAtaru`、`JoninService.semeDamageOf`）と、`b2269b6`（同じ PM判断の見直し条件「視界の出入りで無敵化」）の倍率（`Config.luau` の Tanki 節の `Kogekisha`・`SemeBairitsu`）は、下忍の体を倒して部隊の兵数を1ずつ減らすか、上忍の体力を減らして体を光らせ、のけぞらせるだけで、文字を出さない（倒しても誰の撃破数にも数えない。上忍の Attribute と部隊の交戦の組は変わらないので、ミニマップの詳細の2行目と札の決まりは同じ。見えている所でも単騎の上忍の体力と部隊の兵力の数が減るので、上忍の体力の低下・撃破や部隊の苦戦に早く届くことはある）。
#99 の `4a4706e`（#99 の残件。前の実行の報告「部隊の自分の位置が岩の中の下忍は、出た後に岩の面へ寄り集まる」）は、下忍と増援の個体が戦う相手のいないときに戻る位置の中心を、落石の岩の並びにかからない所へ寄せる計算（`Rakuseki.modoriOf` と `RakusekiService.modoriOf`・`GeninKotaiService.luau`）と、窓口 `DumpRakuseki` の説明と返す値（`modori`）だけで、画面に出る文を足していない。
#181 の `95a7b2e`（#181 の残件）で `ZoenService.luau` の合流の出力の行に足した見えない理由の手がかり（「（{手がかり}・プレイヤーから {距離}・目標 {目標}・走る間の最多 {最多}）」）と、直した窓口 `DumpGundan` の説明と合流の記録の値（`saidai`・`mienai`・`purei`・`mokuhyo`）は、画面に出ないので対象外にした。手がかりの `Zoen.luau` の `MienaiRiyu` の `Kengai`・`Mokuhyo0`・`Dasenai` は識別子で、出力と窓口の記録にだけ出る（`GeninKotaiService.wakuOf` は値を渡すだけで、動きを変えない）。
`aece9f2`・`b2269b6`・`4a4706e`・`95a7b2e` のテストの名前と期待する文（`Tanki.spec.luau`・`Config.spec.luau`・`Rakuseki.spec.luau`・`Zoen.spec.luau`）も、画面に出ない。
#102 の `b5fcbb9`（`aece9f2` の残り。PM判断 2026-10-23 13:45 の見直し条件「兵や将が棒立ち」）は、単騎の味方軍の上忍の個体の近くで、斬りかかる枠（`Config.luau` の Tanki 節の `Kogekisha`）に入らなかった敵軍の下忍の個体が、ふだんの距離のプレイヤーを狙い直す決まり（`EnemyService.luau` の狙いの順番）だけで、日本語を含む文字列を足していない。
#181 の `30d03fe`（PM判断 2026-10-23 15:45「増援の移動だけ Zoen.Speed を16→24の仮値へ」）で直した窓口 `DumpGundan` の説明と合流の記録の値（`zoen`・`hashiru`・`mieru`・`susumi`・`butaiNashi`）と、`ZoenService.luau` の合流の出力の行に足した「。出してから {秒} 秒（見えてから {秒} 秒）・将が動いた {距離}」と「（出したとき部隊なし）」は、画面に出ないので対象外にした（出力の行は窓口 `LogGundan` を入れたときだけ出す）。
増援の走る速さ（`Config.luau` の Zoen 節の Speed。16 から仮の 24）は、増援の部隊のデータと走る間の下忍の個体の速さだけで、文字を出さない（増援の部隊名 `Minimap.Shosai.ButaiName.Zoen` と「合流 → {上忍の名前}」が出る決まりは同じで、増援が早く将に着くぶん、出ている間が短くなる。「出る場面が変わった文言」には足していない）。
#99 の `d538dd8`（PM判断 2026-10-23 15:45「落石を部隊データだけが通り抜ける残件」）で直した窓口 `DumpHoshin` の説明と返す値（部隊の `iwa`。岩ごとの、部隊の位置の岩の並びの真ん中の線からの距離）と、窓口 `DumpButai` に足した返す値（`iwaTomari`・`iwaGoshi`）、`HoshinService.luau` の warn の文（岩を落とした後の判断をできなかった）は、画面に出ないので対象外にした。
岩に止められる軍の方針で動く部隊が落石の岩を越えない判断と動き（`Hoshin.luau` の `iwaHashiOf`・`yokogiruOf`、`Rakuseki.yokogiruMichi`、`Butai.stepPath`・`Butai.keiyutenAhead`、`HoshinService.luau` の `rethinkIwa`、`ButaiService.luau` の `stepIwa`、`RakusekiService.luau` の `otoshita`・`iwaListOf`）は、部隊の目指す拠点と道筋と、岩の手前で止まるかを変えるだけで、文字を出さない。
部隊の待つか動く理由のコードは増えておらず、ミニマップの詳細の2行目は前からある文（「攻略 → {拠点}」「帰還 → {拠点}」「迎撃 → {相手の部隊名}」「待機（帰り道なし）」など）で出る。
見ている味方部隊の詳細で違いが出るのは、敵軍が落とした落石の岩に味方軍の部隊が止められるとき（敵軍が落石を持ち込む伊賀1・敗北確認と試験用ステージ）である。岩を越えた所で岩を落とされた部隊の目指す拠点は今いる側から選ばれ、迎え撃つ相手と、まっすぐ向かう拠点は岩を横切らないものだけになり、今いる道の両側に岩があって行ける先が無ければ「待機（帰り道なし）」で待つ（行ける先が無ければ待つ決まりと2行目の文は前と同じなので、「出る場面が変わった文言」には足していない）。
#99 の `1ca9846`（`d538dd8` の Studio で見つけた残り。PM判断 2026-10-23 15:45 の見直し条件「岩の両側に部隊と兵が分離し続ける」）で直した窓口 `DumpGeninKotai` の説明と返す値（`iwaMukou`）と、足した出力の `[GeninKotai]` の行（「部隊 {部隊 ID} の、岩の向こうにいた個体を {数} 体部隊へ戻した」。窓口 `LogSpawn` を入れたときだけ print する）は、画面に出ないので対象外にした。
部隊から見て岩の向こうに取り残された下忍と増援の個体を、見られていないときに部隊へ戻して部隊の側へ出し直すこと（`GeninKotaiService.luau` の `returnMukou`）は、個体の出し入れだけで文字を出さない（目標の数と部隊の兵数は変えない）。
`30d03fe`・`d538dd8` のテストの名前と期待する文（`Config.spec.luau`・`Zoen.spec.luau`・`MichiShoheki.spec.luau`・`Butai.spec.luau`・`Hoshin.spec.luau`・`Rakuseki.spec.luau`）も、画面に出ない（`b5fcbb9`・`1ca9846` はテストを変えていない）。
#102 の `b5bea36`（PM判断 2026-10-23 17:45）は、単騎の上忍が遠く（データの戦い）で部隊の兵を倒す速さの倍率（`Config.luau` の Tanki 節の Power。0.5 から仮の 1.25）と注釈だけで、日本語を含む文字列を足していない（部隊の兵力の数が早く減るだけ）。
#181 の `62841f6`（PM判断 2026-10-23 17:45）で足した窓口 `SetZoenWaku`・`DumpZoenWaku` の使い方・説明・返り値と、直した窓口 `DumpGeninKotai` の説明と返す値（戻した個体の理由ごとの数 `modoshi`・`zoenModoshi`、出撃メンバーのカメラ `kamera`、`zoenWaku`）は、画面に出ないので対象外にした。足りない理由と戻した理由の手がかり（`GeninKotai.luau` の `Taru`・`Mokuhyo0`・`Zentai`・`Matomari`・`Mikata`・`Dasenai`、`Mokuhyo`・`Reclaim`・`Heisu`・`Kieta`・`Mukou`）は識別子で、窓口の記録にだけ出る。増援の部隊の個体に空いた枠を先に回す決まり（`GeninKotai.luau`・`GeninKotaiService.luau`）は、個体の出し入れだけで文字を出さない（部隊の兵数と増援の部隊名は変わらない）。
#138 の `fb600bc`（PM判断 2026-10-23 20:10）で足した窓口 `DumpUchitori`・`RemoveGundanButai` の使い方・説明・返り値と誤りの文、直した窓口 `DumpGundan` の説明（知らせの種類の Uchitori）、`GundanService.luau` の知らせの出力の行（添える文が無ければ括弧を付けない）、`HokokuOtoKanri.luau` の print と warn の文は、画面に出ないので対象外にした。台詞の判断の結果（`Uchitori.luau` の `Dasu`・`Kizokunashi`・`Inai`・`Matome`）と、知らせの種類の `Uchitori`、音の判断の理由（`HokokuOto.luau` の `Narasu`・`Matome`・`Mienai`・`Kankaku` など）は識別子で、窓口の記録と出力にだけ出る。撃破の専用の音（`Config.luau` の Uchitori 節の Oto。登録済みの Guard を仮に1回）は音だけで、「範囲」の表の素材の出典の記録（`Sounds.luau`）はずれない。
#181 の `095169d`（PM判断 2026-10-23 20:00「再起後も自然増援へ統一」）で直した窓口 `DumpGundan`・`LogGundan` の説明と、`Gundan.luau`・`GundanService.luau`・`HoshinService.luau`・`Config.luau` の注釈は、画面に出ないので対象外にした。再起した上忍を再編に入れず増援か突撃に移すこと（`Gundan.saiki` の `toTanki`、`GundanService.luau` の `stepJonin`・`stepSaiki`）で、ミニマップの詳細の再編中の札と2行目が画面に出なくなり（下の「消した文言」）、再起の後にも増援の部隊名と合流の2行目が出る（下の「出る場面が変わった文言」）。再出撃の知らせの `{saki}` は、再起の記録（`GundanService.luau` の `saikisakiOf`）の再起先から添えるので、出る拠点は前と同じである。
#99 の `9d14e15`（PM判断 2026-10-23 17:45）で直した窓口 `DumpGundan`・`DumpZoenKotai` の説明と返す値（`iwaMachi`・`ukai`・`iwa`、出来事の `Iwa`・`Ukai`・`IwaMachi`）と、`ZoenService.luau` の出力の行（迂回路へ引き直した・岩の手前で待つ・出さない）は、画面に出ないので対象外にした。将へ走る増援の部隊が落石の岩を越えない計算（`Hoshin.zoenUkairo`、`Zoen.michiYokogiru`・`Zoen.iwaHandanOf`、`ZoenService.luau`・`HoshinService.luau`・`ButaiService.luau`）は、道筋と止まるかを変えるだけで文字を出さない（岩の手前で待つ間の2行目は、下の「出る場面が変わった文言」）。
#119 の `e8ffeeb`（PM判断 2026-10-23 20:01）で直した窓口 `SetChumoku` の使い方・説明・返り値（「{プレイヤー名} の注目を、拠点 {拠点 ID}（{軍}）にした」など）は、画面に出ないので対象外にした（窓口の返す文は「範囲」の表で開発用）。対象の選び方（`ChumokuNidan.luau`）の候補の種類と拠点の候補 ID の頭（`Kyoten:`）は識別子で、確認用の Attribute（LocalPlayer の `MinimapNidan`。注目と両段の候補 ID の並び）は画面に出ない。名札の重なりで先にする上忍を両段に広げたこと（`NafudaZurashi.luau`・`NafudaZurashiController.luau`）と、段の左端の軍の色の帯・拠点の段の軍の名前の色・札の縁の色は、文字を増やさない。
`b5bea36`・`62841f6`・`fb600bc`・`095169d`・`9d14e15`・`e8ffeeb` のテストの名前と期待する文（`Tanki.spec.luau`・`Config.spec.luau`・`GeninKotai.spec.luau`・`GundanNotice.spec.luau`・`HokokuOto.spec.luau`・`Uchitori.spec.luau`・`Gundan.spec.luau`・`Zoen.spec.luau`・`Hoshin.spec.luau`・`ButaiJotai.spec.luau`・`ChumokuNidan.spec.luau`・`ShosaiWaku.spec.luau`・`TouchLayout.spec.luau`・`NafudaZurashi.spec.luau`・`GekihaEnshutsu.spec.luau`・`HudKankaku.spec.luau`・`KoteiFuda.spec.luau`）も、画面に出ない。
#142 の `83578a3`（PM判断 2026-10-23「本番モデル導入までの敵味方識別を先行」）は、敵軍の下忍の体と上忍・首領の個体の胴と腕を軍の赤で塗る色（`Colors.luau` の `Colors.Body`、`Appearance.luau`・`EnemyService.luau`・`JoninKotaiService.luau`・`GeninKotaiService.luau`）と注釈だけで、日本語を含む文字列を足していない（頭上の名札の文・大きさ・縁取りの色は変わらない）。
#119 の `31b71bc`（PM判断 2026-10-23 21:14）で直した窓口 `SetChumoku` の使い方・説明・返り値と誤りの文（「{プレイヤー名} の注目を {将の戦場の名前}（{候補 ID}・{軍}）にした」「{ID} は拠点（詳細の2段は武将とその軍団だけ）」「部隊 {部隊 ID} は武将の率いる部隊でない（…）」など）は、画面に出ないので対象外にした。候補 ID の頭（`Minimap.joninChumokuIdOf` の `Jonin:`）は識別子で、確認用の Attribute（LocalPlayer の `MinimapNidan`）は画面に出ない。段の武将を名札の重なりで先にすること（`NafudaZurashiController.luau`）と、拠点の輪を外したことは、文字を増やさない。首領の段と出なくなった行は、上の「拾った commit」と下の「直した文言」「消した文言」「出る場面が変わった文言」に書いた。
#119 の `8c4fe34`（同じ PM判断の「同じ将・軍団への注目を引き継ぐ」）は、段の候補 ID を率いる部隊 ID から将の ID にしただけで、日本語を含む文字列を変えていない（窓口 `SetChumoku` の文は `31b71bc` と同じ）。単騎の将が増援の合流で部隊を持つと、同じ将の段の1行目が上忍の名前から「{上忍の名前}の部隊」に替わる（どちらも前からある文。下の「出る場面が変わった文言」）。
#113 の `8bdaf15`（PM判断 2026-10-24 00:40）で直した窓口 `DumpFukuhei`・`DumpHoshin` の説明と返す値（追う将 `tsuigeki`、攻める相手 `kogeki`・`kasei`・`damage`、やめた記録 `owari` と理由の `Gekiha`・`Hanare`・`Iwa`・`Jikan`・`Zenmetsu`、追い方の `Butai`・`Honnin` など）と、`JoninService.luau` の warn の文は、画面に出ないので対象外にした（理由と追い方は識別子）。伏兵部隊がきっかけの敵将を追う間の迎え撃ちの行き先（`ButaiService.luau` の `ikisakiOf` が `FukuheiService.luau` から将の戦場の名前を引く。「迎撃 → 敵将1」）は前からある文の形で、`31b71bc` から伏兵部隊は詳細の段に出ないので、画面に出ない（部隊の Attribute の Ikisaki に書くだけ）。将の部隊と交戦すれば、敵将の部隊の2行目に前からある「交戦 vs 伏兵部隊」が出る。追う間の値（`Config.luau` の Fukuhei 節の TsuigekiRadius・TsuigekiTimeout）と、加勢で将の体力を削ること（`Tanki.kaseiDamage`）は、文字を出さない。
#134 の `5bccf4a`（PM判断 2026-10-24 JST）は、守る者も補充も無い拠点を次の更新で制圧する決まり（`Kyoten.mujinDamage`。上の `bab7f6b` の「守る者のいない拠点をすぐ制圧すること」）を外し、守備のいない拠点の減りと攻める軍の数え方（`Kyoten.luau`・`KyotenService.luau`・`HojuTempo.luau`・`HojuTempoService.luau`・`Config.luau`）を変えただけで、日本語を含む文字列を足していない（窓口 `DumpKyoten` の説明から記録の理由 `Mujin` を外した）。名札と固定札の耐久の数が一度に 0 にならず減っていくだけで、名札の文と拠点制圧の知らせの文は変わらない。
#134 の `8ed17bf`（PM判断 2026-10-24 JST）で直した窓口 `DumpKyoten` の説明と返す値（補充元の帳簿 `hojuMoto`）と、`GundanService.luau` の出力の行（守備の部隊を作った軍団）、`KyotenService.luau` の warn の文は、画面に出ないので対象外にした。陥落の後に取った拠点の守備を取った軍の首領の軍団の予備兵から作ること（`Gundan.hojuMotoOf`）で、取った拠点にも守備の部隊（「{拠点の名前}の守備」）ができ、敵将の部隊の交戦の相手の名前に入りうる（前からある文。下の「出る場面が変わった文言」）。首領の段の兵力（首領の軍団の残兵力）にも、取った拠点の守備の部隊の兵が入る（数だけ）。
#134 の `84b61f0`（PM判断 2026-10-24 JST）で直した窓口 `SetHojuTempo` の説明と返す文（今の補充 A の「守備が目標 {目標} を下回ってから {秒} 秒で目標までの不足分」）と、`DumpHojuTempo`・`DumpKyoten` の説明と返す値（守備の目標 `shubiMokuhyo`、守備の部隊ごとの帳簿と実体 `shubiButai`、足りない理由の手がかりの `Taru`・`Mokuhyo0` など）は、画面に出ないので対象外にした。守備の補充の決まり（`Config.luau` の Kyoten 節の ShubiMokuhyo 10。上の「守備が 0 になってから … 6 兵まで」を置き換えた）と個体の出し入れ（`GeninKotaiService.luau`）は、守備の兵数と個体を出す早さだけを変え、文字を出さない（補充は耐久を戻さない）。
`83578a3`・`31b71bc`・`8c4fe34`・`8bdaf15`・`5bccf4a`・`8ed17bf`・`84b61f0` のテストの名前と期待する文（`Colors.spec.luau`・`ButaiJotai.spec.luau`・`ChumokuNidan.spec.luau`・`ShosaiWaku.spec.luau`・`Fukuhei.spec.luau`・`Tanki.spec.luau`・`Config.spec.luau`・`Kyoten.spec.luau`・`HojuTempo.spec.luau`・`Gundan.spec.luau`）も、画面に出ない。
#142 の `8f04e19`（PM判断 2026-10-24 朝「首領・既定キャラの赤系色と予備動作の見分けやすさ」）は、敵軍の上忍・首領の型の予備動作の体の光の色（`JoninKotaiService.luau` の `GLOW_COLORS`。足元の範囲と同じ赤から明るい黄白へ）と注釈だけで、日本語を含む文字列を足していない（足元の範囲の赤、味方軍の範囲と光の青、頭上の名札の文は変わらない）。
#113 の `4fbbda8`（PM判断 2026-10-24 朝）で直した窓口 `DumpFukuhei`（追撃の伏兵部隊の下忍の個体の数 `kotai` の `de`・`seme`・`todoku`・`hoka`・`kosen`）・`DumpTankiSeme`（`tsuigeki`）の説明と返す値は、画面に出ないので対象外にした。きっかけの敵将を追う伏兵部隊の下忍の個体を、単騎の将へ斬りかかる枠（`Config.luau` の Tanki 節の `Kogekisha`）へほかの部隊の個体より先に入れること（`Tanki.semeOf` の `tsuigeki`、`EnemyService.setTsuigekiProvider`・`FukuheiService.luau`）と、`b1b1426`（同じ PM判断）の枠に入った個体が個体戦の相手を新しく持たないこと（`Tanki.semeKotei`、`EnemyService.luau` の `assignKirikomi`）は、下忍の個体の狙いを変えるだけで文字を出さない（追う将の体力が早く減り、撃破に早く届くことはある。伏兵部隊は `31b71bc` から詳細の段に出ず、部隊の交戦の組は変わらないので、将の段の2行目と札の決まりは同じ）。
#134 の `160a784`（PM判断 2026-10-24 朝）で直した窓口 `DumpKyoten`（守る者の内訳 `mamoru` の `jonin`・`player`）・`SetMushubiKasoku` の説明と返す値は、画面に出ないので対象外にした。守備のいない拠点の守る者に、味方軍の拠点の範囲の中の生きている出撃メンバーを数えること（`HojuTempo.mamoruOf`、`KyotenService.luau` の `mamoruNakaOf`）は、本人が守っている味方軍の拠点の減りを C の毎秒 3 から A の毎秒 1 にするだけで、文字を出さない（名札と固定札の耐久の数の減りが遅くなるだけで、名札の文と拠点制圧の知らせの文は変わらない）。
#134 の `2369031`（PM判断 2026-10-24 朝「近方では将が実際に拠点へ攻撃し、その攻撃に対応して耐久が減る形を優先」）で直した窓口 `DumpKyoten`（構えている将 `kogekiJonin`・時間の減りに数える攻める軍 `jikanKogeki`・将ごとの当たりの数と減った耐久 `joninKogeki`）・`DumpGensho`（記録の理由 `JoninKogeki`）・`DumpJoninKotai`（`kyotenKogeki`・`kataKyoten`）の説明と返す値と、`KyotenService.luau` の耐久が減った出力の行に入る理由 `JoninKogeki` は、画面に出ないので対象外にした。近方の将が守備のいない相手の拠点の中心へ寄って型で攻撃し、判定ごとに耐久を減らすこと（`KyotenKogeki.luau`、`Config.luau` の Kyoten 節の JoninKogeki、`JoninKotaiService.luau` の `kyotenSen`、`KyotenService.luau` の `joninKogekiAtaru`・`kamaeOf`）は、上忍の個体の動きと型のモーション・予備動作と、名札と固定札の耐久の数の減り方だけを変え、文字を出さない（上忍の Attribute と部隊の交戦の組は変わらないので、ミニマップの詳細の段の2行目と札の決まりは同じ。将の当たりで取った拠点でも、拠点制圧の知らせと効果音は前と同じく拠点の軍の変化で出る）。攻撃しない理由の `KyotenKogeki.luau` の `Taoreta`・`Shuryo`・`Butai`・`Chohatsu`・`Ikisaki`・`Gun`・`Shubi`・`Soto` は識別子で、画面に出ない。
`4fbbda8`・`b1b1426`・`160a784`・`2369031` のテストの名前と期待する文（`Tanki.spec.luau`・`HojuTempo.spec.luau`・`KyotenKogeki.spec.luau`・`Config.spec.luau`・`Kyoten.spec.luau`）も、画面に出ない（`8f04e19` はテストを変えていない）。
#76 の `43db2e2`（PM判断 2026-10-24 09:38、本人の指示「全体60もあれだな。80ぐらいにしてみよか」）で直した窓口 `SetMaxKotai` の説明（測るときと戻すときの値を 40・48 から 60・40 に）と、`GeninKotaiService.luau`・`KotaiFukaService.luau`・`GeninKotai.luau`・`KotaiFuka.luau`・`Config.luau` の注釈は、画面に出ないので対象外にした。個体の上限の既定（GeninKotai 節の MaxKotai）を 60 から 80 にし（1人の味方軍の枠は 15 から 20）、先読みとプールに置ける数（KotaiPool 節の Prewarm・MaxIdle）を上げ、負荷の記録の需要の山のしきい値（KotaiFuka 節の JuyoShikii）に 80 を足したのは、出す下忍の個体の数と記録の値だけで、文字を出さない（下忍は頭上に名前を出さない。「範囲」の表の下忍と上忍の頭上の名前。上の 40 から 60 にしたときと同じ扱い）。
#102 の `cc2bb7e`（10/23 の Studio の残したこと）は、操作キャラクターの見た目を当て終わる前にキャラクターが置き換わったら（ロビーへ戻してすぐ出撃し直すなど）、古いキャラクターには当てずに終える条件と注釈だけで（`Appearance.applyToCharacter`）、日本語を含む文字列を足していない。そのとき出ていた警告（`Appearance: {キャラクター ID} の見た目を当てられなかった: …`）は warn の文で、画面に出ない。古いキャラクターには頭上の名札と武器も付けなくなったが、ワールドから外れたキャラクターなので画面に出ず、新しいキャラクターには出現したときに今までどおり名札（キャラクターの表示名）を付ける。
#134 の `9da0aae`（PM判断 2026-10-24 09:52「通過中の味方軍団を含めて『守備10人』とする判定を改め、その拠点所属の拠点兵を10人の補充目標にする」）で足した窓口 `DamageButai`（使い方・説明・返り値と誤りの文）と、直した窓口 `DumpKyoten` の説明と返す値（所属の部隊 `shozokuButai`・その兵数 `shozokuHeisu`・範囲の中のほかの部隊の兵数 `hokaHeisu`）は、画面に出ないので対象外にした。守備の補充の目標と足す量を、範囲の中の拠点の軍の部隊の合計でなく、その拠点所属の拠点兵の兵数で決めること（`Kyoten.shubiFuriwake`・`Haichi.shozokuButaiOf`、`KyotenService.luau` の `furiwakeOf`、`HojuTempo.stepTick`）は、守備の兵数と個体を出す早さだけを変え、文字を出さない（補充は耐久を戻さず、名札と固定札の文と拠点制圧の知らせの文は変わらない。守備がいるかは今までどおり範囲の中の合計で見るので、守備のいない減りと近方の将の攻撃が始まる場面も同じ）。防衛の部隊の無い拠点（伊賀1の門前・竹林・川辺、試験用ステージの西・中央）の開始時と制圧の直後は、範囲の中にほかの部隊がいても守備の部隊（「{拠点の名前}の守備」）を作るので、その部隊名が交戦の相手の名前に入りうる場面が増える（前からある文。下の「出る場面が変わった文言」）。
`43db2e2`・`9da0aae` のテストの名前と期待する文（`Config.spec.luau`・`GeninKotai.spec.luau`・`KotaiFuka.spec.luau`・`Kyoten.spec.luau`）も、画面に出ない（`cc2bb7e` はテストを変えていない）。
#181 #113 の `78daabd`（#181 の PM判断 2026-10-24 09:52 の見直し条件「20枠でも伏兵が枠待ちで出ない」）で足した窓口 `SetKyoyoWaku`（使い方・説明・返り値と誤りの文）と、直した窓口 `DumpKotaiHaibun`（共用枠 `kyoyo`・`hokaTarget`・`hokaKotai`・`kyoyoButai`・`kyoyoSettei`）・`DumpZoenWaku`（`kyoyo`・`hokaKotai`・`kyoyoSettei`）・`DumpGeninKotai`（`kishu`）・`DumpFukuhei`（`kishuChu`）の説明と返す値は、画面に出ないので対象外にした。まとまりの味方軍の枠のうち少数（`Config.luau` の GeninKotai 節の KyoyoWaku 4・KyoyoWariai 0.2。1人で 4）を、将へ走る増援の部隊と奇襲の戦いの間の伏兵部隊だけが使える共用枠にすること（`GeninKotai.kyoyoOf`、`GeninKotaiService.luau`、`FukuheiService.kishuChuOf`）は、出す下忍の個体の数と順だけを変え、文字を出さない（伏兵の札 `Senjo.Fukuhei` と増援の部隊名の文と出る決まりは同じ。下忍は頭上に名前を出さない）。
#119 の `e85a537`（PM判断 2026-10-24 朝の見直し条件「離れた無関係な将の情報が残る」）で直した窓口 `SetChumoku` の説明（自分からの距離を問わないこと）と、`MinimapController.luau`・`MinimapService.luau`・`Config.luau` の注釈は、画面に出ないので対象外にした。詳細の2段の注目を自分のキャラクターから 120 以内（`Config.luau` の Minimap 節の ChumokuMaxDistance）の武将から選び、160（ChumokuKeepDistance）より遠ざかったら外すこと（`ChumokuNidan.next`）は、日本語を含む文字列を足していない。段に出す武将が替わる（離れた武将の段が出にくくなり、近くに武将がいなければ2段とも出さない）ので、下の「出る場面が変わった文言」に書いた。
`78daabd`・`e85a537` のテストの名前と期待する文（`GeninKotai.spec.luau`・`Config.spec.luau`・`ChumokuNidan.spec.luau`）も、画面に出ない。
#181 #113 の `6169f7a`（PM判断 2026-10-24 11:52「先取りは共用枠分まで（1人なら合計4体）、残りは通常配分」）で直した窓口 `DumpKotaiHaibun`（まとまりの先取りの合計 `sakidori` と、`kyoyoButai` の部隊ごとの先取り `sakidori`）・`SetZoenWaku`・`SetKyoyoWaku` の説明と返す値は、画面に出ないので対象外にした。増援・奇襲中の伏兵の部隊が個体の目標を先に取る数を合わせて共用枠の数までにし、残りの兵をほかの部隊と同じく兵数の比で分けること（`GeninKotai.luau`・`GeninKotaiService.luau`・`Config.luau` の注釈）は、出す下忍の個体の数と順だけを変え、文字を出さない（伏兵の札 `Senjo.Fukuhei` と増援の部隊名の文と出る決まりは同じ。下忍は頭上に名前を出さない）。
#56 の `698002d`（PM判断 2026-10-24 13:27）は、ガードを始めたときに自分のカメラの水平の向きを体の正面へ短く回してそろえる動き（`GuardCamera.luau`・`GuardCameraController.luau`、`InputController.luau` の `guardChanged`、`Config.luau` の GuardCamera 節）だけで、画面に文字を出さない（足した日本語は、標準のカメラが書いた向きを使わなかったときの `GuardCameraController.luau` の warn の文だけ）。
#56 の `f913cbc`（PM判断 2026-10-24 13:34）で足した窓口 `DumpGuardCounter` の使い方・説明・返り値と、直した窓口 `Action` の説明（ガードを押している間の `ChargeKogeki` がガードカウンターの試行になること）は、画面に出ないので対象外にした。ガード中に正面から受ける瞬間のチャージ攻撃で出す反撃（`GuardCounter.luau`、`ActionService.luau`・`CombatService.luau`・`DamageService.luau`・`JoninKotaiService.luau`、`Damage.luau`、`Motions.luau` の `GUARD_COUNTER`、`Config.luau` の GuardCounter 節）は、扇の仮エフェクト（`Vfx.shape`・`Vfx.slash`）・音（Swing）・モーション（通常攻撃の1段目の流用）と吹き飛ばしだけで、文字を出さない。行動の識別子 `GuardCounter`（キャラクターの Attribute の Action）と、受付の結果の識別子（`Hatsudo`・`Machi`・`Renda`・`Kankaku`・`Kiroku`、上忍と首領の反応の `None`）は、画面に出ない。
#183 の `01ed1e5`（PM判断 2026-10-24、本人の実2人プレイの後の要望）で足した窓口 `SetNakamaTairyokuJibun` の使い方・説明・返り値と誤りの文は、画面に出ないので対象外にした。同じパーティーで出撃しているほかのプレイヤーの名札の名前の下に出す体力バー（`NakamaTairyokuController.luau`・`NakamaTairyoku.luau`、`Config.luau` の NakamaTairyoku 節）は、`Frame` と `UIStroke` の形と色だけで、文字と数を出さない（名札の文・大きさ・置き場所は変わらない）。バーの BillboardGui の名前 `NakamaTairyoku` と、確認用の Attribute（LocalPlayer の `NakamaTairyoku` に書く「Player/UserId:75/90」の形の様子と、Player の `NakamaTairyokuJibun`）は、画面に出ない。`4250256`（同じ PM判断）は、バーの枠の中心をカメラの側へ寄せる値（NakamaTairyoku 節の Temae）と置き場所だけである。
#119 の `e15e186`（PM判断 2026-10-24 11:52）は、ミニマップの詳細の2段の注目がいなくなったときとまだ選んでいないときの移り先（`ChumokuNidan.next`）と注釈だけで、日本語を含む文字列を足していない。段に出す武将が替わるので、下の「出る場面が変わった文言」に書いた。
#119 の `866d584`（PM判断 2026-10-24 13:41）で足した窓口 `SetSumaho` の使い方・説明・返り値と誤りの文は、画面に出ないので対象外にした。スマホの小さい画面の判断（`SmallScreen.isSumaho`・`TouchControls.isTouchDevice`、`Ui.setSumaho`・`Ui.isSumaho`）と、詳細の2段を置かない配置（`TouchLayout.compute`・`TouchLayout.pcButaiShosaiOf`・`TouchLayout.pcKoteiFudaOf`・`GekihaEnshutsu.pcBashoOf`、`MinimapController.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau`・`GekihaHyoji.luau`）は、日本語を含む文字列を足していない。確認用の Attribute（Player の `Sumaho` の `On`・`Off`・`Auto` と、`PlayerGui.Minimap.Shosai` の `Sumaho`）は画面に出ない。詳細の2段と固定札の出る場面が替わるので、下の「出る場面が変わった文言」に書いた。
#114 の `2ad3569`（PM判断 2026-10-24「落石は味方軍も通り抜けない」）で直した窓口 `SetRakusekiEizoku` の説明と返り値（岩ごとの扱いの文の頭を「{地点 ID}（{軍} を塞ぐ）」から「{地点 ID}（{軍} の兵站線を切る）」に、残さない理由の分断 `Bundan` の文を「同じ軍を塞いで残している岩と合わせると…」から「残している岩（どちらの軍が落とした岩も）と合わせると…」に）と、`DumpRakuseki` の説明と返す値（`blocked` を兵站線で区間を通れない軍にし、方針の道のりで区間を通れない軍 `tsukoFuka`、岩の兵站線を切った軍 `heitansen`・移動を止める軍 `tomeru`、記録の `heitansen` を足した）、`DumpButai` の返す値（岩を横切って進んだ回数 `iwaGoshi` をやめた）は、画面に出ないので対象外にした。岩のモデルの Attribute の名前（`BlockedGun` から `HeitansenGun`）と衝突のグループの名前（`Rakuseki`）は識別子で、読む画面は無い。岩がプレイヤーと両軍の個体と部隊を止めること（`CollisionGroups.luau`・`Hanno.luau`、`RakusekiService.luau`・`ButaiService.luau`・`HoshinService.luau`・`GeninKotaiService.luau`・`ZoenService.luau`、`Rakuseki.luau` の `koukaOf`・`tsukoFukaOf`・`hedateOf`、`Hoshin.luau`・`Heitansen.luau`・`HeitansenService.luau` の注釈）は、日本語を含む文字列を足していない。落石の名前・説明・短い一文（hikei-tokugi.md の `Hikei.Rakuseki.*`）と名札の2行目「落石で敵の道を塞げる」（hud.md の `Label.Rakuseki.Detail`）、兵站線を切るのが相手の軍だけなことは同じで、岩が味方軍も止めることはどの文にも書いていない。部隊の2行目と落石の期限切れの知らせの出る場面が替わるので、下の「出る場面が変わった文言」に書いた。
`6169f7a`・`698002d`・`01ed1e5`・`4250256`・`f913cbc`・`e15e186`・`866d584`・`2ad3569` のテストの名前と期待する文（`GeninKotai.spec.luau`・`GuardCamera.spec.luau`・`Config.spec.luau`・`NakamaTairyoku.spec.luau`・`GuardCounter.spec.luau`・`Motions.spec.luau`・`ChumokuNidan.spec.luau`・`SmallScreen.spec.luau`・`TouchControls.spec.luau`・`TouchLayout.spec.luau`・`GekihaEnshutsu.spec.luau`・`Rakuseki.spec.luau`・`Hoshin.spec.luau`）も、画面に出ない。
#56 の `a93e31d`（PM判断 2026-10-24 15:45「回避の後に勝手に回し続けない」）は、ガードを始めたときのカメラの向き合わせの途中で緊急回避を入れたら打ち切る動き（`GuardCamera.cancels`、`GuardCameraController.luau`、`InputController.luau` の `kinkyuKaihiSent`）だけで、日本語を含む文字列を足していない（向き合わせの決まり・連打除外・ガードカウンターは同じ）。
#119 の `5347911`（PM判断 2026-10-24 15:45「小型タブレットまで一律非表示にしない」「幅1000未満だけを理由に非表示にしない」）と `5364c9b`（同じ PM判断の「スマホの固定拠点HP札はコンパクト表示を維持」）で直した窓口 `SetSumaho` の説明（スマホの小さい画面を「詳細の2段を出さず、中にいる拠点の固定札を省スペース版にする画面」とし、端末の判定を「安全な範囲の短い辺が 480 未満」にした）は、画面に出ないので対象外にした。スマホの小さい画面の判定（`SmallScreen.isSumaho`、`Config.luau` の SmallScreen 節の SumahoShortSide）と、その画面の固定札を省スペース版だけにする配置（`TouchLayout.compute`・`TouchLayout.pcKoteiFudaOf`）は、日本語を含む文字列を足していない（`MinimapController.luau`・`TouchControlsController.luau`・`LabelSentakuController.luau`・`Ui.luau` は注釈だけ）。詳細の2段と固定札の出る場面が替わるので、下の「出る場面が変わった文言」に書いた。
#181 #113 の `d34569a`（#181 の PM判断 2026-10-24 15:45「19/20なのに増援1人が見えずに合流は許容せず。優先枠の予約と実体の空きの二重計上を含め原因確認」）で直した窓口 `DumpKotaiHaibun`（まとまりごとのはみ出し `hamidashi` と味方軍の予算の上限 `mikataWaku`、計画の数の式）・`DumpZoenWaku`（`hamidashi`、`mikataAki` の式）の説明と返す値は、画面に出ないので対象外にした。使われていない共用枠に入ったほかの部隊の見えている個体の分を、味方軍の予算の上限と需要に数えて二重に引かないこと（`GeninKotai.mikataWakuOf`、`GeninKotaiService.luau`、`Config.luau` の注釈）は、出す下忍の個体の数と順だけを変え、文字を出さない（伏兵の札 `Senjo.Fukuhei` と増援の部隊名の文と出る決まりは同じ。下忍は頭上に名前を出さない）。
#114 の `908dcdf`（PM判断 2026-10-24 15:45）で直した窓口 `DumpGundan` の説明（増援の便の判断の理由と出せない理由と出来事の種類に、兵站線はつながっているが将から本陣へ戻る道を落石の岩が塞いでいる `IwaMichi` を足した）と、`ZoenService.luau` の出力の行（「軍団 {軍団} の将から本陣へ戻る道を落石の岩が塞いでいるので、増援を出さない（孤立ではない。予備兵 {予備兵}）」。孤立の行は前のまま）は、画面に出ないので対象外にした。理由の `IwaMichi` は識別子である。孤立と撤退を兵站の見方で決め、自軍の落石の岩だけでは孤立・撤退・再接続を起こさない判断（`Hoshin.luau` の `heitanViewOf`・`isKoritsu`・`rearLost`・`Hoshin.zoenIwaDake`、`HoshinService.luau`・`RakusekiService.luau`・`GundanService.luau`・`ZoenService.luau`、`Rakuseki.luau`）は、日本語を含む文字列を足していない。部隊の2行目の理由の出る場面が替わるので、下の「出る場面が変わった文言」に書いた。
#114 の `6f426ff`（PM判断 2026-10-24 15:45「岩を挟んだまま相互ダメージを継続しないよう交戦を解消し、通常の再探索へ戻す」）で直した窓口 `DumpRakuseki` の説明と返す値（落とした記録に、間に岩が来たので解いた交戦の組の数 `hanare`）と、`DumpButai` の返す値（解いた組の数 `iwaHanare` と最後の相手 `iwaHanareAite`）は、画面に出ないので対象外にした。交戦中の組の間に岩が来たら組を解くこと（`ButaiService.hanasuIwa`、`KosenKumi.unlink`、`Rakuseki.hedateKumiOf`）と、単騎の上忍と将を追う伏兵が岩越しの相手を選ばないこと（`Tanki.aiteOf`、`JoninService.luau` の `fightTsuigeki`）は、日本語を含む文字列を足していない。交戦の2行目と札の出る場面が替わるので、下の「出る場面が変わった文言」に書いた。
`a93e31d`・`5347911`・`5364c9b`・`d34569a`・`908dcdf`・`6f426ff`・`80a30e3` のテストの名前と期待する文（`GuardCamera.spec.luau`・`Config.spec.luau`・`SmallScreen.spec.luau`・`TouchLayout.spec.luau`・`GekihaEnshutsu.spec.luau`・`GeninKotai.spec.luau`・`Rakuseki.spec.luau`・`KosenKumi.spec.luau`・`LabelSentaku.spec.luau`・`Hikei.spec.luau`）も、画面に出ない（`80a30e3` の期待する文は、直した名札の2行目と短い一文と同じ文）。
#119 の `be45d29` は、同じ画面の大きさで窓口の `SetSumaho` を切り替えたときに、詳細の2段が無い画面でも中にいる拠点の固定札の置き場所か形が変われば置き直す判断（`TouchLayout.sameHaichi`、`Ui.setTouchLayout`）だけで、日本語を含む文字列を足していない（固定札の文・大きさ・置き場所の決まりは同じ。実機では戦闘中に画面の大きさもスマホの小さい画面かも変わらない）。
#113 の `0f207bc`（PM判断 2026-10-24 朝。18 時台の Studio で、将を追う伏兵の個体が斬りかかる枠を空けたまま止まった）で直した窓口 `DumpFukuhei` の説明と返す値（個体戦の組を外して追う将へ回った個体の数 `kosenKara`）は、画面に出ないので対象外にした。個体戦の相手を持つ伏兵の個体も、追う将の斬りかかる枠の空きへ回すこと（`Tanki.semeOf` の `kosen`、`EnemyService.assignSeme`）は、日本語を含む文字列を足していない（下忍は頭上に名前を出さない）。
#114 #113 の `911fea8`（#114 の PM判断 2026-10-24 15:45・17:45「岩を挟んだまま相互ダメージを継続しない」）は、見えている所の下忍の個体と単騎の上忍の個体が、自分の軍を止める落石の岩の並びを横切る相手を選ばず、岩越しに攻撃を当てない動き（`Rakuseki.mitooshiOf`、`EnemyService.luau` の見通しと `setIwaProvider`、`Tanki.semeOf` の `iwa`、`JoninKotaiService.luau`、`RakusekiService.luau`）だけで、足した日本語は、岩の並びを引けなかったときの `EnemyService.luau` の warn の文だけである。
#119 の `d6fc3eb`（PM判断 2026-10-24 23:36）で直した窓口 `SetSumaho` の説明（スマホの小さい画面に、中にいない拠点・秘計の地点のワールドの名札と兵糧庫の札を出さないことを足した）は、画面に出ないので対象外にした。スマホの小さい画面で名札の候補を選ぶ前に除くこと（`LabelSentaku.sumahoDasu`・`LabelSentaku.sumahoKohoOf`、`LabelSentakuController.luau`）と、サーバーの `HyorokoService.luau` が作る兵糧庫の札の BillboardGui の Enabled を自分の画面でだけ切ることは、日本語を含む文字列を足していない（`HikeiMejirushiController.luau`・`Ui.luau`・`SmallScreen.luau`・`HyorokoService.luau`・`ActionService.luau` のほかの行は注釈だけで、名札と札の文は同じ）。名札と兵糧庫の札の出る場面が替わるので、下の「出る場面が変わった文言」に書いた。
#116 の `93a80ea`（PM判断 2026-10-24「実際に爆発した瞬間は、爆発地点を中心に現地の閃光・煙・広がる輪などの短い演出を出し、どこで炸裂したか分かるようにする」）で足した窓口 `DumpBakuhatsu` の説明と返り値（`BakuhawanaService.luau`）と、知らせの形が正しくないときの `BakuhatsuController.luau` の warn の文は、画面に出ないので対象外にした。爆発の現地の演出（`BakuhatsuEnshutsu.luau`、`BakuhatsuController.luau`、`Remotes.NotifyBakuhatsu`、`Config.luau` の Bakuhawana 節の Enshutsu）は、閃光の玉・柱・輪・煙の文字の無い部品（Part）だけで、カットインと画面の部品を作らない（実発火の帯の文 hud.md の `HikeiHakka.*` と、爆破罠の名前・説明・短い一文は同じ）。確認用の Attribute（`workspace.BakuhatsuEnshutsu` の `Kaisu`・`SaigoKyoten`・`SaigoHankei`）と Remote の名前は、画面に出ない。
#134 の `295583a`（PM判断 2026-10-24、本人の追加の感想「第一ステージの敵兵力を1.5倍」）で直した窓口 `DumpGundan` の説明と返す値（軍団ごとの開始時の残兵力 `shoki` と定員 `teiin`）は、画面に出ないので対象外にした。伊賀1の敵軍の開始時の兵力（配置兵と予備兵）に掛ける倍率（`Config.luau` の Butai 節の HeisuBairitsu、`Haichi.heisuOf`・`Haichi.shokiHeiryokuOf`、`Gundan.luau`、`GundanService.luau`）は、数だけを変え、文字を足していない（敵軍の開始時の帳簿は 570 から 855 になり、軍団の残兵力と総兵力はどれも3桁のままなので、hud.md の `Minimap.Shosai.Heiryoku` の兵力の数と、戦況の総兵力の数の見積もりは変わらない）。
#113 の `264a60f`（PM判断 2026-10-24 14:51）で足した窓口 `DumpFukuheiSecchi` の使い方・説明・返り値と誤りの文（`FukuheiService.luau`）と、直した窓口 `DumpHikeiHandan` の説明（断られる間は伏兵を選ばない `fukuheiFuka`。`HikeiHandanService.luau`）は、画面に出ないので対象外にした。設置を断る判定（`Fukuhei.secchiAiteOf`・`Fukuhei.secchiFukaOf`、`HikeiHandan.luau`、`Config.luau` の Fukuhei 節の SecchiKinshiRadius）は、日本語を含む文字列を足していない（理由の型の注釈の `Hikei.luau:48` は画面に出ない）。画面に出る失敗の理由の文は、上の「拾った commit」と下の「足した文言」に書いた。
#113 #116 の `86f8b64` で足した窓口 `DumpShikake` の説明と返り値（`MinimapService.luau`）と、直した窓口 `DumpFukuhei` の説明（`senpuku` の残りの秒 `nokori` を置いてからの秒 `byo` にした）は、画面に出ないので対象外にした。味方軍の仕掛けをミニマップの白い×で描くこと（`Shikake.luau`、`MinimapService.luau`、`MinimapController.luau`、`Config.luau` の Minimap 節の ShikakeKyochoTime・ShikakeKyochoScale）は、文字の無い Frame と UIStroke だけで、説明のラベルは付けない。複製の名前（`ReplicatedStorage.Shikake` の `Fukuhei_<伏兵部隊 ID>`・`Bakuhawana_<拠点 ID>`）と Attribute（`Hikei`・`Position`・`Kyocho`）は識別子で、画面に出ない。潜んでいる伏兵部隊をどちらの軍でも `ReplicatedStorage.Butai` に複製しないこと（`ButaiService.luau`）は、`31b71bc` から伏兵部隊が詳細の段に出ないので、画面の文を変えない（奇襲して姿を現した伏兵部隊は今までどおり複製し、交戦の相手の `Minimap.Shosai.ButaiName.Fukuhei` に入る）。`GundanService.luau`・`Gundan.luau` は注釈だけである。
#113 の `bdfb6fe`（PM判断 2026-10-24 本人プレイFB「発動の引き金になった敵武将は、発動時点から30秒間、攻撃せず、その場の近くで極めてゆっくり後ずさる」）で足した窓口 `SetAtozusari` の使い方・説明・返り値と誤りの文と、直した窓口 `DumpJonin`（`atozusari`・`atozusariOwari`）・`DumpJoninAruki`（動きの `Atozusari`）の説明と返す値と、隙を終えられなかったときの warn の文（`JoninService.luau`）は、画面に出ないので対象外にした。きっかけの敵将の隙（`Atozusari.luau`、`JoninService.luau`・`JoninKotaiService.luau`・`KyotenService.luau`・`FukuheiService.luau`、`Config.luau` の Fukuhei 節の AtozusariTime・AtozusariSpeed・AtozusariRange）は、攻撃と動きだけを変え、日本語を含む文字列を足していない。隙を書く文は足していないので、隙の間もミニマップの詳細の将の2行目は、方針の判断が書く今までの文のままである（`HoshinService.luau`・`ButaiJotai.luau` は変わっていない）。
`e16fe24`・`be45d29`・`6d9acb5`・`8c60926`・`0f207bc`・`911fea8`・`d6fc3eb`・`93a80ea`・`295583a`・`264a60f`・`86f8b64`・`bdfb6fe` のテストの名前と期待する文（`TouchLayout.spec.luau`・`Rakuseki.spec.luau`・`GeninKotai.spec.luau`・`Zoen.spec.luau`・`Tanki.spec.luau`・`LabelSentaku.spec.luau`・`BakuhatsuEnshutsu.spec.luau`・`Bakuhawana.spec.luau`・`Config.spec.luau`・`RemoteSchema.spec.luau`・`Gundan.spec.luau`・`Haichi.spec.luau`・`Kyoten.spec.luau`・`Fukuhei.spec.luau`・`Hikei.spec.luau`・`HikeiHandan.spec.luau`・`HikeiNotice.spec.luau`・`Shikake.spec.luau`・`Sumiobi.spec.luau`・`Atozusari.spec.luau`）も、画面に出ない（`264a60f`・`86f8b64` の期待する文は、足した失敗の理由と直した説明と短い一文と同じ文）。
#113 #116 の `724feaf`（PM判断 2026-10-24「仕掛けた軍のミニマップに×で場所を示す」。2026-10-25 の Studio で、本陣の中心の伏兵の×が味方の首領の丸に隠れた）は、ミニマップの層の順（`MinimapController.luau` の `LAYERS`・`DRAWN_LAYERS`）を替えて、仕掛けた秘計の×を部隊の点と上忍・首領の丸の上、自分と仲間の印の下に重ねただけで、日本語を含む文字列を足していない（×は文字の無い Frame と UIStroke で、説明のラベルは付けない。層の名前の `Shikake` は識別子）。
#113 の `913d815`（2026-10-27 の Studio のテストプレイで、後ずさりが範囲の 8 より手前で止まった）は、伏兵の奇襲のきっかけの敵将の個体が後ずさった距離を実際に歩いた分で数える判定（`Atozusari.kazoeru`・`Atozusari.susumeru`、`JoninKotaiService.luau`、`JoninService.luau` の `atozusariKotai`）だけで、日本語を含む文字列を足していない。
#113 の `895b1bc`（PM判断 2026-10-24 14:51 の狙い。2026-10-27 の読み直しで見つけた）は、伏兵の設置を断る判定・断った記録・最後にいた拠点・部隊の位置と、敵軍の秘計の判断と窓口 `DumpFukuheiSecchi` の判定を、道の障壁の範囲の中へ寄せた点（`FukuheiService.secchiIchiOf`）にそろえただけで、日本語を含む文字列を足していない（失敗の理由の文は同じ）。失敗の理由の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#113 #116 の `d70fe73`（2026-10-27 の読み直しで見つけた）は、爆発で強調している爆破罠の×を戦闘の終わりの理由で外したらその場で消す判定（`MinimapService.removeShikake`）だけで、日本語を含む文字列を足していない（×は文字の無い部品）。
#119 の `4ba8f7e`・`0d8e48d`（PM判断 2026-10-24 23:36「スマホは視認性最優先」）は、兵糧庫の札（`HyorokoService.luau` の BillboardGui）が届いたときと、`workspace.Hikei`・`Hyoroko` のフォルダーを見始めたときにも、その場で自分の画面の Enabled を合わせる処理（`LabelSentakuController.luau` の `watchHyorokoFuda`）だけで、日本語を含む文字列を足していない（札の文と米俵は同じ）。札の出る場面がわずかに変わるので、下の「出る場面が変わった文言」に書いた。
#113 の `f86b9e7`（PM判断 2026-10-25 07:35「再発時に既存の終了理由を読む」）で直した窓口 `DumpJonin` の説明と返す値（最後に終えた隙の記録 `atozusariOwari` に、きっかけの伏兵部隊 `fukuhei` と終えてからの秒 `ago` を足した）は、画面に出ないので対象外にした。
#124 の `a03a9f5`（PM判断 2026-10-27 07:27 の暫定 C）で直した窓口 `DumpHikeiMejirushi` の説明と返す値（出撃しているステージの大火計地域に、誰かが入れるか `hairu`）は、画面に出ないので対象外にした。道の障壁の通れる範囲と重ならない大火計地域を選ばない判断（`MichiShoheki.kasanaru`、`MichiShohekiService.kasanaru`、`HaichiService.nearestDaikakeiChiiki`・`HaichiService.setDaikakeiHairuProvider`、`DaikakeiService.luau` の注釈）は、日本語を含む文字列を足していない（発動できないときの文は前からある `HikeiNotice.Failure.NoTarget`）。失敗の理由の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#113 の `281e267`（PM判断 2026-10-27「部隊経由の隙は奇襲地点の近くにいる将だけ」）は、部隊がきっかけの奇襲で率いる上忍の隙を始める条件（`Atozusari.taishoOf`、`FukuheiService.luau`、`Config.luau` の Fukuhei 節の TsuigekiRadius の注釈）と、窓口 `DumpFukuhei` の奇襲の記録の値（隙を始めた将 `atozusari`）だけで、日本語を含む文字列を足していない。隙を書く文は前から無く、隙の間も詳細の将の2行目は方針の判断の今までの文のまま（`bdfb6fe` と同じ）で、伏兵部隊から遠い将では隙そのものが始まらなくなった。
`913d815`・`281e267`・`a03a9f5` のテストの名前と期待する文（`Atozusari.spec.luau`・`MichiShoheki.spec.luau`）と、`8bdee3c` の道具のテスト（`tools/place/iga1_kari.spec.luau`・`tools/place/iga1_michi.spec.luau`）も、画面に出ない。
#124 の `3de54c1`（PM判断 2026-10-27 07:27 の暫定 C の続き）は、道の障壁の通れる範囲と重ならない大火計地域の ID を、障壁のフォルダー（`workspace.MichiShoheki`）の Attribute の `DaikakeiHairenai` に書く処理（`MichiShoheki.hairenaiOf`・`MichiShoheki.encodeHairenai`・`MichiShoheki.decodeHairenai`、`MichiShohekiService.luau`）と、その地域を名札の今使える地点にしない判断（`LabelSentaku.usable` の引数、`LabelSentakuController.luau`）だけで、日本語を含む文字列を足していない（Attribute の値は地域 ID のカンマ区切りで、画面に出ない）。名札の説明の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#181 の `55f1f16`（PM判断 2026-10-27「誤解を招く注釈は実際の処理・適用範囲に合わせる」）で直した注釈と、窓口 `DumpGundan` の説明（決着からロビーまでは決着の時の値のまま、潜んだまま決着した伏兵部隊の残りは予備兵へ戻らない）は、画面に出ないので対象外にした。
#114 の `0bc9ffd`（PM判断 2026-10-27 11:46 の4）は、岩が落ちている落石地点を読む `iwaOf`（`LabelSentakuController.luau`。`RakusekiService` が `workspace.Hikei.Rakuseki` に置く岩のモデルの名前）と、秘計に使えない地点を決める `LabelSentaku.tsukaeru` だけで、日本語を含む文字列を足していない（サーバーは変えていない）。名札の説明の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#114 の `abcf9a4`（PM判断 2026-10-27 11:46）で足した窓口 `DumpFukuhei` の説明と返す値（`senpuku` の一番近い相手との間が隔てられているか `saegirare` と、半径の中で除いた相手の一覧 `saegirare`・敵軍の伏兵部隊の一番近いプレイヤー `player`、`kishu` の除いた相手 `saegirare`）は、画面に出ないので対象外にした。奇襲のきっかけから岩か壁越しの相手を除く判定（`Fukuhei.kishuOf` の見通しの関数・`Fukuhei.saegirareOf`・候補の並べ方、`Rakuseki.mitooshiOf`、`FukuheiService.luau`）は、日本語を含む文字列を足していない。伏兵の実発火の帯の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。上忍と首領の伏兵の奇襲で出る戦況の台詞（`SenkyoSerifuService.luau` の Kishu）も同じきっかけで減るが、台詞は一覧の外である（上の「範囲」）。
#114 の `fe3aa00`（PM判断 2026-10-27 11:46 の4）で直した窓口 `SetJoninPosition` の説明（`JoninService.luau`）は、画面に出ないので対象外にした。道の障壁を置いていないステージ（試験用ステージ）でも、個体として出ていない上忍のデータが自分の軍を止める落石の岩を越えない判定（`MichiShoheki.aruku`・`tsujiru`・`iwaKakaru`・`iwaKoeru`、`MichiShohekiService.luau`、`RakusekiService.luau` の注釈、`JoninService.luau`）と、部隊を失った上忍の判断に岩を渡す処理（`Hoshin.luau` の `iwa`、`HoshinService.luau`）は、日本語を含む文字列を足していない。部隊へ戻る道を岩に切られた上忍は、上の #129 の `10a7fd4` と同じく部隊を率いたままなので、ミニマップの詳細の文と出る場面は変わらない。部隊を失った上忍の行き先は岩の側の端の拠点から測るので、2行目の行き先の拠点（`Minimap.Shosai.Jotai.IdouTo` の `{mokuhyo}`）が替わりうるが、文は同じである。
#56 の `05e9a9a` は、ガードを押したまま硬直と緊急回避の間に押した通常攻撃の先行入力を持ち越す処理（`ActionState.luau`）だけで、日本語を含む文字列を足していない。
#114 の `d720ceb`（PM判断 2026-10-27 11:46 の3）で直した窓口 `DumpGundan`・`DumpZoenKotai` の説明と返す値（`zoenJokyo.kazu` の `kikan`・`henkyaku`・`henkyakuHei`・`fukki`・`keiroNashi`、`zoenKiroku` の `Kikan`・`Henkyaku`・`Fukki`・`KeiroNashi` と `kyoten`・`mae`・`shozoku`、増援ごとの `michi`・`kikan`。`GundanService.luau`）と、増援が帰る・帰り着いて返す・将へ走り直す・その場で待つ・拠点の所属が変わって道筋を引き直すときの出力の文（`ZoenService.luau`。`GundanService.luau` の `[Gundan]` の print）は、画面に出ないので対象外にした。走る増援の道の判断（`Zoen.michiHandanOf`、`Hoshin.zoenUkairoIwaDake`・`Hoshin.zoenKikan`、`HoshinService.luau`）と返却（`ButaiService.remove` の `Henkyaku`、`GundanService.luau`）は、日本語を含む文字列を足していない。走る増援の部隊に理由の帰還と帰り道なしを書くので、下の「出る場面が変わった文言」に書いた（画面には出ない）。
`3de54c1`・`55f1f16`・`0bc9ffd`・`abcf9a4`・`fe3aa00`・`05e9a9a`・`d720ceb` のテストの名前と期待する文（`LabelSentaku.spec.luau`・`MichiShoheki.spec.luau`・`Gundan.spec.luau`・`Fukuhei.spec.luau`・`Hoshin.spec.luau`・`ActionState.spec.luau`・`Zoen.spec.luau`）と、`3de54c1` の道具のテスト（`tools/place/iga1_michi.spec.luau`）も、画面に出ない。
#56 の `8c3c065`（PM判断 2026-10-27 13:51 の1）で直した窓口 `DumpAction` の説明と返す値（先行入力 `buffered` と持ってからの秒 `bufferedAgo`。`ActionService.luau`）は、画面に出ないので対象外にした。ガードで受けた硬直の間に入れた緊急回避を先行入力にする判定（`KinkyuKaihi.isUketsuke`、`ActionState.luau` の `step`・`discard`、`ActionService.luau`）は、日本語を含む文字列を足していない。
#56 の `49dd2e2`（PM判断 2026-10-27 13:51 の2）は、ガードを押しているかを被ダメージの判定に渡す処理（`Damage.luau` の `guardHeld`、`DamageService.luau`、`ActionService.luau` の注釈）だけで、日本語を含む文字列を足していない（ガードを離した後に残った硬直の間に、体力が減る場面が増えるだけである）。
#56 の `bc75f79`（PM判断 2026-10-27 13:51 の3）で足した、押している入力と押す・離すの記録の確認用の Attribute（`InputController.luau` の `GuardOshite`・`KogekiOshite`・`OshiteKiroku`。`OshiteKiroku` の1行は「{秒} {操作} {出来事} {入力} → {送った Guard} [ガード {数} 攻撃 {数}]」の形で、出来事の「押す」「離す」「取り消し」「まとめて離す」と、まとめて離す理由の「窓の焦点」「メニュー」「文字の入力」「{ゲームパッドの名前} が外れた」「入力を止める」「戦闘の外」を含む）と、タッチの操作ボタンの押している指の数の Attribute の `Yubi`（`TouchControlsController.luau`）は、画面に出ないので対象外にした。押している入力の持ち方（`InputHolders.luau`。入力の名前の `Keyboard.LeftShift`・`Gamepad1.ButtonL1`・`Touch` は識別子）と、離したことにする場面（`WindowFocusReleased`・`GuiService.MenuOpened`・`TextBoxFocused`・`GamepadDisconnected`）は、日本語を含む文字列を足していない。タッチの操作ボタンの文（hud.md の `TouchControls.*`）と大きさは変わらない。
#114 #181 の `e56b54d`（PM判断 2026-10-27 13:51 の3）で足した窓口 `DumpGundan` の増援の待ちの記録 `zoenMachi`（1行の文 `bun`・種類ごとのまとめ `matome`・今待っている増援 `ima`・最近の待ち `kiroku`）と `DumpZoenKotai` のその場で待っている秒 `keiroNashi` の説明と返す値（`GundanService.luau`）、決着の出力の「[Gundan] 増援の待ち（決着。{ステージ}）: …」の行（`GundanService.luau` の print）と、その行と `bun` にだけ使う1行の文（`ZoenMachi.bunOf`。「行き場なし」「岩の手前」と「{n} 回・{n} 兵・計 {n} 秒」「・最長 {n} 秒（…）」「・待機中 …」）は、画面に出ないので対象外にした。待ちの記録の足し方とまとめ方（`ZoenMachi.luau`、`ZoenService.luau`、`RakusekiService.nokosuOf`、`Zoen.luau` の注釈）は、日本語を含む文字列を足していない（種類の `KeiroNashi`・`Matsu` と解け方の `Gouryu`・`Ketchaku` などは識別子）。記録はサーバーの中だけで、画面には出さない。
#114 の `eae460f`（PM判断 2026-10-27 13:51 の4）は、部隊を失った上忍の判断で、最後に着いた拠点の範囲の外からまっすぐ向かう道筋が自分の軍を止める岩の並びにかかる拠点を測り始めに入れない処理（`Hoshin.luau` の `massugu`、`Hoshin.decideJonin`・`Hoshin.decideTanki`、`HoshinService.luau` の注釈）だけで、日本語を含む文字列を足していない。詳細の2行目の前からある文の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#114 の `1feab9c`（PM判断 2026-10-27 13:51 の1）で直した窓口 `DumpFukuhei` の説明と返す値（除いた相手 `saegirare` の率いる部隊 `butai`、追撃の `tsuigeki` の `saegirare`。`FukuheiService.luau`）は、画面に出ないので対象外にした。上忍の本人の候補で率いる部隊の中心も見通せるかを見る判定（`Fukuhei.kishuOf`）と、追撃で隔てられた将の部隊と交戦を始めない判定（`Fukuhei.tsuigekiOf` の `saegirare`・`hajimeru`、`FukuheiService.luau` の `stepTsuigeki`）は、日本語を含む文字列を足していない。伏兵の実発火の帯と下段の「交戦 vs 伏兵部隊」の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#114 #113 の `16245b4`（PM判断 2026-10-27 13:51 の2）で直した窓口 `DumpFukuhei` の説明と返す値（奇襲の記録の本人が隔てられていたか `honninSaegirare` と、隙を始めた将 `atozusari`）と、`DumpFukuheiSecchi` の説明と返す値（`dare` の判定に使った設置地点 `secchiIchi` と、40 の内にいるが隔てられて数えない相手 `saegirare`。`FukuheiService.luau`）は、画面に出ないので対象外にした。部隊がきっかけの隙を隔てられた上忍に始めない判定（`Atozusari.taishoOf` の `mitooshi`、`FukuheiService.luau`）と、設置を断る判定から隔てられた相手を除く判定（`Fukuhei.secchiAiteOf`・`Fukuhei.secchiSaegirareOf` の `mitooshi`、`FukuheiService.luau` の `secchiInputOf`）は、日本語を含む文字列を足していない。隙を書く文は前から無く（上の `bdfb6fe`・`281e267` と同じ）、隙の間も詳細の将の2行目は方針の判断の今までの文のままで、岩か壁に隔てられた将では隙そのものが始まらなくなった。秘計の失敗の理由と伏兵の発動の知らせの出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
`8c3c065`・`49dd2e2`・`bc75f79`・`e56b54d`・`eae460f`・`1feab9c`・`16245b4` のテストの名前と期待する文（`ActionState.spec.luau`・`KinkyuKaihi.spec.luau`・`Damage.spec.luau`・`InputHolders.spec.luau`・`ZoenMachi.spec.luau`・`Hoshin.spec.luau`・`Fukuhei.spec.luau`・`Atozusari.spec.luau`）も、画面に出ない（`ZoenMachi.spec.luau` の期待する文は、窓口と出力の1行の文と同じ文）。
#56 の `e3806d5`（PM判断 2026-10-27 15:48）で直した窓口 `DumpAction` の説明と返す値（持ち越した緊急回避を出す時刻までの秒 `bufferedReadyIn`。`ActionService.luau`）は、画面に出ないので対象外にした。ガードで受け直しても先行入力の緊急回避を持ち越し、入力したときの硬直が明けた時刻に出す処理（`KinkyuKaihi.isUkenaoshi`、`ActionState.luau` の `interruptKeeping`・`bufferedReadyAt`・`step`・`discard`、`ActionService.luau` の `interrupt`）は、日本語を含む文字列を足していない（緊急回避に添える文は前から無い）。
#56 の `cc358a0`（PM判断 2026-10-27 15:48）で直した窓口 `Action` の説明と返す文（通常攻撃の最後に足す `Saisou` と、受け付けた行動に添える「（送り直し）」と、「{名前} の Attack（送り直し）を受け付けて、先行入力の緊急回避を残すために捨てた」）と、`DumpAction` の説明と返す値（`received` の送り直し `saisou` と、捨てた送り直し `mushi`）と、`LogAction` で出す受け取った行動の出力の行の「送り直し」（`ActionService.luau` の `[Action]` の print）は、画面に出ないので対象外にした。押しっぱなしの通常攻撃の送り直しに印を付けて送る処理（`InputController.luau` の `send`・`pressAttack`。`FireServer(Attack, 方向, true)` の `true`）と、先行入力の緊急回避を送り直しで上書きしない判定（`Actions.isSaisou`・`KinkyuKaihi.isSaisouMushi`、`ActionService.luau` の `onAction`）は、日本語を含む文字列を足していない。タッチの操作ボタンも同じ `pressAttack` を通るが、`TouchControlsController.luau` は変わっておらず、ボタンの文（hud.md の `TouchControls.*`）と大きさは変わらない。
#114 の `4908a26`（PM判断 2026-10-27 15:48）で直した窓口 `DumpFukuhei` の説明と返す値（追撃の `kogeki` の、隔てて削らなかったときの隔てたもの `saegirare`。`FukuheiService.luau`）と、`DumpJonin` の説明と返す値（単騎の上忍が隔てられて選ばなかった相手 `tankiSaegirare`。`JoninService.luau`）と、`Config.luau` の Fukuhei 節の TsuigekiTimeout の注釈は、画面に出ないので対象外にした。伏兵の追撃で岩か壁に隔てられた将を削らない判定（`Tanki.tsuigekiSemeOf`・`Tanki.saegiriOf`、`JoninService.luau` の `fightTsuigeki`・`saegiruOf`）と、単騎の上忍の戦う相手から壁越しの相手を除く判定（`Tanki.aiteOf` の `kabe`、`JoninService.luau` の `fightTanki`）と、隔てられた本人を接していないと数える判定（`Fukuhei.tsuigekiOf` の `honninSaegirare`、`FukuheiService.luau` の `stepTsuigeki`）は、日本語を含む文字列を足していない（隔てたものの `Iwa`・`Kabe` は識別子）。単騎の上忍の詳細の2行目は動きの理由と目指す拠点か待つ様子で戦う相手を書かず、伏兵部隊は `31b71bc` から段に出ないので、詳細の文は変わらない。壁越しのデータの戦いで将が倒れなくなり、上忍の軍団の知らせの出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#114 の `a6d1bfa`（PM判断 2026-10-27 11:46 の4）は、道の障壁を置いていないステージ（試験用ステージ）で、上忍のデータの歩きを岩の並びの角をかすめるだけの線（岩の並びの四角の中を通る長さが 0.01 以下で、一歩の終わりが四角の外）では止めない処理（`MichiShoheki.aruku` の `fusagiTKasume`）だけで、日本語を含む文字列を足していない。角の手前で止まり続けた部隊へ戻る途中の上忍は、上の #129 の `10a7fd4` と同じく部隊を率いたままなので、ミニマップの詳細の文と出る場面は変わらない。部隊を失った上忍も同じ歩きを使うので、まっすぐの道筋が角をかすめるだけの拠点へは止まらずに着くようになるが（`a6d1bfa` の報告では、拠点へまっすぐ歩く間は起きにくい）、着いた後の2行目も前からある文である。
`e3806d5`・`cc358a0`・`4908a26`・`a6d1bfa` のテストの名前と期待する文（`ActionState.spec.luau`・`Actions.spec.luau`・`KinkyuKaihi.spec.luau`・`Fukuhei.spec.luau`・`Tanki.spec.luau`・`MichiShoheki.spec.luau`）も、画面に出ない。
#113 の `299ca05`（PM判断 2026-10-27 17:48）で直した窓口 `DumpFukuhei` の説明と返す値（潜む伏兵ごとの `senpuku` と奇襲の記録の `kishu` の、半径の中に中心があるが合流する前の増援の部隊なので外した部隊 `zoen`（部隊 `id`・距離 `kyori`・合流する上忍 `jonin`）。`FukuheiService.luau`）と、`ButaiService.luau` の増援の部隊の注釈は、画面に出ないので対象外にした。奇襲のきっかけから合流する前の増援の部隊を外す判定（`Fukuhei.Unit` の `zoen`、`Fukuhei.kishuOf` の候補を並べる `kohoOf`、`Fukuhei.zoenHazushiOf`、`FukuheiService.luau` の `unitOf`）は、日本語を含む文字列を足していない。増援の部隊は `31b71bc` から段に出ないので、奇襲で下げられなくなった増援の部隊の士気（詳細の3行目の `Minimap.Shosai.Shiki.Plain`）の数も画面には出ない。伏兵の実発火の帯と将の部隊の「交戦 vs 伏兵部隊」の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。上忍と首領の伏兵の奇襲で出る戦況の台詞（`SenkyoSerifuService.luau` の Kishu）も、半径の中に味方軍の増援しかいなければ出なくなるが、台詞は一覧の外である（上の「範囲」）。
`299ca05` のテストの名前と期待する文（`Fukuhei.spec.luau`）も、画面に出ない。
#56 の `5cfe84a`（`e3806d5`・`cc358a0` の読み直しで見つけた、`8c3c065` からの不具合）は、倒れた体で緊急回避を出さない判定（`ActionService.luau` の `timelineFor` の緊急回避の分岐で、体力 0 なら nil を返す `getHumanoid` を見る）と注釈だけで、日本語を含む文字列を足していない（緊急回避に添える文は前から無い。倒れた体を押す前進・回避の効果音・キャラクターの Attribute の `Action` の `KinkyuKaihi` が出なくなるだけである）。
#182 の `743af5f`（#182 の確認条件「値の減少では加算/節目を再生しない」「途切れは静かに消す」）は、続いていた連続撃破がこの読みで途切れたかを返す判定（`GekihaEnshutsu.observe` の2つ目の返り値）と、真なら札を消す処理（`GekihaHyoji.luau` の `onGekihasu` の `endRenzoku`）と注釈だけで、日本語を含む文字列を足していない。連続撃破の札と札に縮めた節目の文を消す場面が増えるので、下の「出る場面が変わった文言」に書いた。
#134 の `38e09ec` は、守備のいない拠点の時間の減りを耐久に書くとき、C の加速の分（`MushubiKasoku`）で制圧したら同じ積みの残り（`Mushubi`）を取った軍の拠点に書かない処理（`KyotenService.luau` の `tick`）と注釈だけで、日本語を含む文字列を足していない。取った軍の拠点は上限いっぱいから始まるようになる（前は A の分の 0.4 まで少なく始まりえた）が、名札と固定札の耐久の数とゲージは端数を切り上げる（`Kyoten.displayTaikyu`・`LabelSentaku.taikyuWariaiOf`）ので、制圧の直後は前も上限の数を出していた。名札の文と拠点制圧の知らせの文は変わらず、窓口 `DumpGensho` の `Mushubi` に数えなくなった分も画面に出ない。
#114 の `3558c8c`（PM判断 2026-10-27 11:46 の4）は、道の障壁を置いているステージ（伊賀1系）でも、上忍のデータの歩きを岩の並びの角をかすめるだけの線（岩の並びの四角の中を通る長さが 0.01 以下で、一歩の終わりが四角の外）では止めない処理（`MichiShoheki.aruku` の `fusagiTKasume`。使われなくなった `fusagiT` を消した）だけで、日本語を含む文字列を足していない。角の手前で止まり続けた部隊へ戻る途中の上忍は、上の `a6d1bfa` と同じく部隊を率いたままなので、ミニマップの詳細の文と出る場面は変わらない。部隊を失った上忍の帰還の歩き（`JoninService.luau` の `walkKikan`）も同じ処理を使うので、道筋が角をかすめるだけの所で止まらずに進むが、2行目は前からある文である。
`5cfe84a`・`743af5f`・`38e09ec`・`3558c8c` のテストの名前と期待する文（`GekihaEnshutsu.spec.luau`・`MichiShoheki.spec.luau`。`5cfe84a` と `38e09ec` はテストを足していない）も、画面に出ない。
#179 の `20661ef`（PM判断 2026-10-28 朝「再出撃の予約競合を最優先」）で足した窓口 `SetKariYoyaku` の使い方・説明・返す文と誤りの文（「代わりの予約を1つ置いた（兵力 {n}、予約 {n}）」「代わりの予約を{使った・取り消した}（兵力 {n}、予約 {n}。待っていた人 {名前・なし}）」「置いた代わりの予約が無い（SetKariYoyaku on で置く）」など）と、直した窓口 `DumpHeiryoku` の説明と返す値（予約が解けるのを待っている人 `machi`）、出力の `[Saishutsugeki]` の行（「{名前} は、ほかの人の再出撃の予約が解けるのを待つ（兵力 {n}、予約 {n}）」。`SaishutsugekiService.luau` の print）は、画面に出ないので対象外にした。予約していない兵力が無くても、ほかの人の予約が残る間は兵力0にしない判定（`Saishutsugeki.fukki` の `YoyakuMachi`）、予約が解けたら同じ帳簿を待っていた人だけを戦闘のフェーズのうちに判定し直すこと（`Saishutsugeki.machiKaijo`、`SaishutsugekiService.luau` の `saihantei`）、読み込みの間に出撃し直した別の試合の予約で出さないこと（`fukki` の `same`）、行き先を選ぶ・出現し直すがエラーになったら予約を取り消すことは、日本語を含む文字列を足していない（`YoyakuMachi` は識別子）。兵力0の負けの理由と、戦況の再出撃の残りの数と、再出撃の保護の表示の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。#179 の `5c89cb4`（Studio の #179 の確認で見つけた）は、窓口 `SetKariYoyaku` の use・cancel が返す文の兵力と予約の数を、待っていた人を判定し直す前に読むようにしただけで、文は同じである（窓口の返す文なので画面に出ない）。
#134 の `9933d4d`（PM判断 2026-10-28 朝の3と5）で直した窓口 `DumpHeitansen` の説明と返す値（軍ごとの本陣からたどり着いた拠点 `honjinConnected` と末端 `mattan`。`HeitansenService.luau`）と、窓口 `SetHonjinBunri`・`SetHonjinShubiTsuiseki`・`SetShuryoGeigeki` の説明と返す文（軍団の帳簿を使うステージでは離さず効かないことを書き足した。`HonjinBunriService.luau`）は、画面に出ないので対象外にした。本陣から切れた兵糧庫どうしのつながりを兵站線に入れず、末端に数えない判定（`Heitansen.compute` の `honjinConnected`、`Heitansen.gunOf`・`Heitansen.isMattan`）は、日本語を含む文字列を足していない。ミニマップのつながりの線（つながりの Attribute の `Heitansen`。`MinimapController.luau`）は、その間を軍の色でなく灰色で引くようになるが、線の色だけで文字は無い。兵糧庫が孤立しないこと（`connected`・`isolated`・拠点の Attribute の `Koritsu` と `NeverIsolated`）は変わらないので、兵糧庫の札（hud.md の `Senjo.Hyoroko`）と、名札と固定札の兵糧庫・孤立の札の出る場面も変わらない。敵軍の秘計の判断のうち、兵糧庫はもう兵糧庫の拠点では使わないので、末端の見方が変わる拠点（本陣から切れた兵糧庫）は判断に入らない。落石は一番近い落石地点の区間が相手の軍の兵站線に入っているかを見るので、本陣から切れた味方軍の兵糧庫どうしの間の区間には使わなくなる。敵軍の落石の発動の知らせの出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#114 の `4e8fdb4`（PM判断 2026-10-28 朝「遮蔽範囲を整合」「軍団同士も壁越しに新規交戦・ダメージが成立しない方向で整合」）で直した窓口 `DumpButai` の返す値（壁で解いた組の数 `kabeHanare` と最後の相手 `kabeHanareAite`）と、`FukuheiService.luau`・`RakusekiService.luau` の注釈は、画面に出ないので対象外にした。道の障壁を置いている間に、壁（落石地点の狭めの岩を含む）を挟んだ敵味方の部隊が交戦を始めず、交戦中の組の間に壁が来たら組を解く判定（`Rakuseki.saegiriOf`、`Rakuseki.hedateOf`・`Rakuseki.hedateKumiOf` の `kabe`、`Tanki.saegiriOf`、`ButaiService.luau` の `saegiruOf`・`matchAll`・`startKosen`・`hanasu`）は、日本語を含む文字列を足していない（隔てたものの `Iwa`・`Kabe` は識別子）。上の `6f426ff` の行の `ButaiService.hanasuIwa` は、`4e8fdb4` で `hanasu` に改めた（岩で解いた組の数と、壁だけで解いた組の数を返す。`RakusekiService.luau` の落とした記録の `hanare` は今までどおり岩の数）。交戦の2行目と札の出る場面が替わるので、下の「出る場面が変わった文言」に書いた。
#182 の `37f97bc`（PM判断 2026-10-28 朝「削除済み見出しの配置制約を除去」）は、タッチの配置で前の節目の大見出しの置き場所を求めず（`GekihaEnshutsu.touchBashoOf` の `fushime` はいつも nil）、連続撃破の札がその場所を避けない置き場所の計算と注釈だけで、日本語を含む文字列を足していない（消した大見出しの候補の `MigiGekihasu`・`BelowStatus`・`Migi` は識別子）。節目を墨帯に出すか札に縮めるかは墨帯の置き場所（`SumiobiHyoji.okibaOf`）と大演出の決まりで決め、置き場所の `fushime` を見ないので、節目の出し方は変わらない。連続撃破の札と札に縮めた節目の文の、タッチの配置の出る場所が変わるので、下の「出る場面が変わった文言」に書いた。
#102 の `6801ad3`（PM判断 2026-10-25 07:35「既存の未解決不具合を優先」の読み直しで見つけた）は、単騎の上忍が相手の軍の部隊と戦った同じ判断の回に、上忍の並びで後の相手の単騎の上忍がその上忍を相手に選ばない判定（`JoninService.luau` の `fightTanki` の `fought`）と注釈だけで、日本語を含む文字列を足していない。単騎の上忍の詳細の2行目は戦う相手を書かず（上の `4908a26` と同じ）、単騎の上忍との戦いは部隊の交戦の組でないので、部隊の2行目の「交戦 vs {aite}」にも出ない。部隊の兵の数と上忍の体力の減り方と、上忍が倒れるまでの時間が変わるだけで、詳細の文と上忍の軍団の知らせの文と出る場面は同じである。
`20661ef`・`9933d4d`・`4e8fdb4`・`37f97bc` のテストの名前と期待する文（`Saishutsugeki.spec.luau`・`Heitansen.spec.luau`・`Rakuseki.spec.luau`・`GekihaEnshutsu.spec.luau`。`6801ad3` と `5c89cb4` はテストを足していない）も、画面に出ない。
#76 の `ff07901`（#76 の読み直しで見つけた）は、`Config.luau` の KotaiFuka 節の KeikaiAkka の注釈（比べる相手を旧既定の 40 体から直前の既定にした）と README・`docs/design.md` だけで、値と画面の文は変えていない（行の数も同じ）。#182 の `64e1182`（#162 の照らし直しで見つけた）は、`GekihaHyoji.luau` の札の置き場所の注釈の1行だけである（行の数も同じ）。
#102 の `76a9e2c`（PM判断 2026-10-28 09:45 の3）は、担当の拠点から離れた防衛の部隊（増援の合流で作り直した部隊も）が担当の拠点へ道に沿って向かってから迎え撃つ判断（`Hoshin.luau` の `boeiGeigeki`・`geigekiTanki`）と、その間もミニマップの行き先を迎え撃つ相手の部隊にすること（`HoshinService.luau` の `apply`、`ButaiService.setGeigekiAite`、`ButaiService.luau` の `ikisakiOf` が迎え撃つ相手を拠点より先に見る）と注釈だけで、日本語を含む文字列を足していない。2行目は前からある「迎撃 → {相手}」（`Minimap.Shosai.Jotai.Geigeki`）で、出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#99 の `db99a36`（PM判断 2026-10-28 09:45）で直した窓口 `DumpJoninKotai` の説明と返す値（空中でのけぞりの攻撃を受けて浮かせ直した回数 `ukase`、下忍の体の斬りを受けた回数 `semeUke` の `hanno`・`dake`。`JoninKotaiService.luau`）は、画面に出ないので対象外にした。鬼神化の上忍と首領を空中ののけぞりの攻撃で浮かせ直さない初速（`Trajectory.hitVelocity`、`Hanno.luau`）と、飛んでいる・倒れている・起き上がる単騎の上忍に下忍の斬りの反応を足さない判定（`Kotaisen.hannoSuru`、`JoninKotaiService.luau` の `semeAtaru`）と、`KishinkaService.luau` の注釈は、日本語を含む文字列を足していない（反応の状態の `Flinch`・`Air`・`Down`・`GetUp` は識別子）。反応に添える文は前から無く、白く光る・音・ダメージは今までどおりである。
#182 の `faffb2e`（PM判断 2026-10-28 09:45「PCの不要制約を除去」）は、PC の窓の詳細の2段が画面に使わなくなった節目の大見出しの定位置（消した `TouchLayout.pcFushimeTeiichiOf`）を空けない置き場所の計算（`TouchLayout.pcButaiShosaiOf`・`pcShosaiKohoOf`・`pcKoteiFor`・`pcKoteiFudaOf`）と注釈だけで、日本語を含む文字列を足していない。PC の窓の詳細の2行目と中にいる拠点の固定札の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。画面に使わない PC の大見出しの位置（`GekihaEnshutsu.pcBashoOf` の `fushime`）は避ける先が変わるが、画面には出ない。
#183 の `675fc7d`（PM判断 2026-10-25 07:35「既存の未解決不具合を優先」の #183 の読み直しで見つけた）は、仲間の頭上の体力バーの枠をカメラの側へ寄せる向きを、標準のカメラの更新の後の描画の前にも書き直す処理（`NakamaTairyokuController.luau` の `yose`・`yoseNaoshi`）だけで、バーは文字と数を出さないので、画面の文は変わらない。
#102 の `29d52ed`（PM判断 2026-10-28 09:45 の4）で直した窓口 `DumpJonin` の説明と返す値（最後の間隔に攻撃してきた相手の単騎の上忍 `tankiKogekisha`。`JoninService.luau`）は、画面に出ないので対象外にした。上忍ごとに相手を1つ選び、上忍を選んだら片方向に1回攻める判定（足した `TankiSenjo.luau` の `step`、`JoninService.luau` の `fightTanki`。使わなくなった `Atozusari.joninStep` を消した）は、日本語を含む文字列を足していない（相手の種類の `Butai`・`Jonin` は識別子）。単騎の上忍の詳細の2行目は戦う相手を書かず、単騎の上忍との戦いは部隊の交戦の組でないので、部隊の2行目の「交戦 vs {aite}」にも出ない（上の `6801ad3` と同じ）。部隊の兵の数と上忍の体力の減り方と、上忍が倒れるまでの時間が変わるだけで、詳細の文と上忍の軍団の知らせの文と出る場面は同じである。
#102 の `1a93998`（PM判断 2026-10-28 09:45 の1）は、奪回の文（上の「拾った commit」）のほかは、奪回の判断（`Hoshin.luau` の `decideDakkai`、理由の一覧の `Dakkai`）と `HoshinService.luau` の注釈だけで、窓口は変えていない。
#102 の `9b07db2`（PM判断 2026-10-28 09:45 の2）で足した窓口 `WarpJonin` の使い方・説明・返す文と誤りの文（「{名前} を {拠点} の中心へ移した（一つ前の拠点 {拠点}）」「{id} は部隊を失った上忍でない（RemoveButai で部隊を外してから使う）」「拠点 {id} が出撃したステージに無い」など）と、直した窓口 `DumpHoshin` の説明と返す値（撤退の続きの `tettai`・`semesaki`、上忍の一つ前に着いた拠点 `prevKyoten`、戦いから離れている相手 `tankiRidatsu` と残りの秒数 `tankiRidatsuByo`、行き先へ歩いているか `tankiTettaiIdo`、帰り道の上で前の相手と戦っているか `tankiMae`。`HoshinService.luau`）は、画面に出ないので対象外にした。上忍の一つ前に着いた拠点を覚えて単騎の判断に渡すこと（`HoshinService.luau` の `trackJoninKyoten`・`trackKyoten`、`Hoshin.decideTanki` の `prevKyoten`）と、撤退か突破で歩く間に離れた相手と戦わない判定（`Hoshin.ridatsuAite`・`Hoshin.hanareteiru`、`TankiSenjo.luau` の `hanare`、`JoninService.luau` の `setTankiRidatsu`・`fightTanki`、`JoninKotaiService.luau` の撤退の関数に足した `HoshinService.isTankiTettaiIdo`）は、日本語を含む文字列を足していない。下段の敵軍の単騎の上忍の2行目に前からある「撤退 → {拠点}」「突破 → {拠点}」が出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
`76a9e2c`・`db99a36`・`faffb2e`・`675fc7d`・`29d52ed`・`1a93998`・`9b07db2` のテストの名前と期待する文（`Hoshin.spec.luau`・`Trajectory.spec.luau`・`Kotaisen.spec.luau`・`TouchLayout.spec.luau`・`GekihaEnshutsu.spec.luau`・`ShosaiWaku.spec.luau`・`NakamaTairyoku.spec.luau`・`TankiSenjo.spec.luau`・`ButaiJotai.spec.luau`。`29d52ed` は `Atozusari.spec.luau` の件を `TankiSenjo.spec.luau` に移した）も、画面に出ない。
#102 の `b438540`（PM判断 2026-10-28 11:45「同じ部隊の同じ時間分の攻撃能力を複製しない」）で直した窓口 `DumpKosen` の説明と返す値（交戦ごとの `sento` の、同じ部隊が削った単騎の上忍の数 `tanki`。`ButaiService.luau`）と、`DumpJonin` の説明と返す値（戦った部隊の押す力のうち自分へ向いた割合 `tankiWariai`。`JoninService.luau`）は、画面に出ないので対象外にした。同じ部隊の押す力を、交戦の相手の部隊と、その部隊を選んだ単騎の上忍と、伏兵の追撃で加勢する将の数で等しく分ける計算（足した `Kosen.wariaiOf`・`TankiSenjo.kazuOf`・`ButaiService.kosenAiteSuOf`・`ButaiService.setTankiSuProvider`、`Kosen.senjoPush` の `tankiSu`、`Tanki.hidanRate`・`Tanki.step`・`Tanki.kaseiDamage`・`Atozusari.tankiStep` の `wariai`、`TankiSenjo.step`、`JoninService.luau` の `fightTanki`・`tsuigekiSemeru`）は、日本語を含む文字列を足していない。部隊の兵の数と上忍の体力の減り方と、上忍が倒れるまでの時間が変わるだけで（苦戦の札は交戦を始めたときの兵数との比で決めるので、出る時刻は変わりうる）、詳細の文と上忍の軍団の知らせの文と、出る場面の決まりは同じである。
#102 の `d5ec737`（PM判断 2026-10-28 11:45「敵拠点内で実際に攻略を続ける場合は詳細を『攻略 → {拠点}』に揃える。経路なし・戦力不足等の真の待機はその理由を維持」）は、部隊の2行目を組む `ButaiJotai.luau` の `jotaiText` の待機の分岐（足した動きの理由の組 `NAKA_SEME` で、`1a93998` の奪回の分岐をまとめた）と注釈だけで、日本語を含む文字列を足していない（「{理由} → {拠点}」は前からの組み方で、`NAKA_SEME` は識別子の組）。判断、サーバーの Attribute、窓口、部隊を失った上忍の2行目は変えていない。部隊の2行目の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。`NAKA_SEME` は、`e90ec0b` で救援を足して `NAKA_TSUZUKE` に呼び直した（下の `e90ec0b`）。
#182 の `587125a`（PM判断 2026-10-28 11:45「狭いPCも固定札を保護」）は、`TouchLayout.luau` の先頭の注釈と README・hud.md の記録だけで、コードと画面の文は変えていない。`587125a` の数え直しで、`faffb2e` から省スペースの2段にする窓が幅 248〜399 にも続くと分かったので、下の「出る場面が変わった文言」の `faffb2e` の行に足した。
#99 の `3987c00`（#99 の PM判断 2026-10-28 09:45・11:45 の確認で見つけた）は、単騎の上忍の個体が下忍の体の斬りで反応するかを、斬った時でなく被ダメージの知らせが届いた時の状態で決める判定（`JoninKotaiService.luau` の `semeAtaru`・`onDamaged`、`JoninService.Hit` の `dakeIfBusy`）と注釈だけで、日本語を含む文字列を足していない。窓口 `DumpJoninKotai` の説明と返す値（`semeUke` の `hanno`・`dake`）は変わらず、反応に添える文は前から無い（上の `db99a36` と同じ）。
`b438540`・`d5ec737`・`587125a` のテストの名前と期待する文（`Kosen.spec.luau`・`Tanki.spec.luau`・`TankiSenjo.spec.luau`・`Atozusari.spec.luau`・`ButaiJotai.spec.luau`・`Hoshin.spec.luau`・`TouchLayout.spec.luau`。`3987c00` はテストを足していない）も、画面に出ない。
#102 の `e90ec0b`（PM判断 2026-10-28 13:45 の4「救援の部隊も、救援対象の自軍拠点内で救援の目的を継続している間は『救援 → 拠点』に揃えます。停止・経路なし・戦力不足・交戦等の既存の優先理由を覆わず、救援終了後の本当の待機も救援表示にしません」）は、部隊の2行目を組む `ButaiJotai.luau` の `jotaiText` の待機の分岐（`d5ec737` の組 `NAKA_SEME` を、着いた後も中で同じ目的を続ける動きの理由の組 `NAKA_TSUZUKE` に呼び直し、救援の `Kyuen` を足した）と注釈だけで、日本語を含む文字列を足していない（「{理由} → {拠点}」は前からの組み方で、`NAKA_TSUZUKE` は識別子の組、`Kyuen` は前からある動きの理由のコード）。判断、サーバーの Attribute、窓口、上忍の2行目は変えていない。部隊の2行目の出る場面が変わるので、下の「出る場面が変わった文言」に書いた。
#102 の `684223b`（PM判断 2026-10-28 13:45「実際に個体戦を担当する兵だけを除外」）で直した窓口 `DumpJonin` の説明と返す値（戦った部隊が自分を削る力から除いた個体戦の担当の兵の数 `tankiKirikomi`。`JoninService.luau`）と、`DumpFukuhei` の説明と返す値（伏兵の追撃の `tsuigeki` の `kogeki` の、加勢の押す力から除いた個体戦の担当の兵の数 `kirikomi`。`FukuheiService.luau`）は、画面に出ないので対象外にした。単騎の上忍をデータの上で削る部隊の押す力から、ほかの相手と個体どうしで斬り合っている兵（個体戦の担当）を除く計算（足した `Tanki.kirikomiOf`・`ButaiService.kirikomiOf`、`Kosen.Side` の `kirikomi`、`Tanki.hidanRate`・`Tanki.step`・`Tanki.kaseiDamage`・`Atozusari.tankiStep`、`TankiSenjo.step` の結果の `kirikomi`、`JoninService.luau` の `fightTanki`・`fightTsuigeki`）は、日本語を含む文字列を足していない。上忍の体力の減り方と、上忍が倒れるまでの時間が変わるだけで（部隊どうしの損害と上忍が部隊に与える損害の求め方は同じだが、上忍が長く戦えば部隊の兵の数の減りも変わりうる。苦戦の札は交戦を始めたときの兵数との比で決めるので、出る時刻は変わりうる）、詳細の文と上忍の軍団の知らせの文と、出る場面の決まりは同じである。
#102 #113 の `a3fb2eb`（#102 の PM判断 2026-10-28 11:45 の分け方の読み直しで見つけた）は、単騎の戦いの1回の間隔で、伏兵部隊に追われる将が並びの前の将の倒した相手からその伏兵部隊へ選び直したとき、伏兵部隊が削る将の数を重ねて数えない判定（`TankiSenjo.step` の選び直し）と注釈だけで、日本語を含む文字列を足していない。その間隔の将の体力の減り方が変わるだけで、窓口と詳細の文と出る場面は同じである。
`e90ec0b`・`684223b`・`a3fb2eb` のテストの名前と期待する文（`ButaiJotai.spec.luau`・`Hoshin.spec.luau`・`Tanki.spec.luau`・`Atozusari.spec.luau`・`TankiSenjo.spec.luau`）も、画面に出ない。
#89 の `da70684`（#89 の読み直しで見つけた。PM判断 2026-10-21「攻撃間隔を満たした攻撃で損害を確定する」に反していた）は、交戦中の下忍の個体が個体戦の相手か単騎の上忍の個体への斬りかかりの相手を選び直したとき、最初の斬りを前に斬りを始めてから `Config.luau` の Zensen 節の AttackInterval 秒は空ける計算（足した `Kotaisen.saishoOf`、`EnemyService.luau` の `kirikomu`・`semeru` と、体ごとに残す `lastKirikomi`）と注釈だけで、日本語を含む文字列を足していない。個体の斬りに添える文は前から無く、選び直した直後の斬りが遅くなるだけである（個体戦で倒れた個体は部隊の兵数を1減らすので、部隊の兵の数と単騎の上忍の体力の減り方は変わりうる。苦戦の札は交戦を始めたときの兵数との比で決めるので、出る時刻は変わりうる）。詳細の文と出る場面の決まりは同じである。
#181 #114 の `c302fd1`（#181 の読み直しで見つけた）で直した窓口 `DumpGundan` の説明（経路なしの待ちの終わり方 `owari` の `Bobi` を、`d2035c6` から帳簿が出す `Totsugeki` にした。`GundanService.luau`）は、画面に出ないので対象外にした。`ZoenService.luau` の続いている出せない理由と `jokyoOf` の注釈（出せなかった理由の `IwaMichi`・`Iwa` を足した）と、`ButaiJotai.luau` の `GundanInput` の軍団の状態のコードの注釈（`Zoen`・`Totsugeki` を足し、`Bobi` を外した。124行）は、注釈の書き換えだけで、行の数も同じである。軍団の状態の札の文と出る場面は変わらない。
#110 #109 の `efcf7c9`（#110 の読み直しで見つけた）は、`StageService.luau` の冒頭の注釈（ソロの初回死亡敗北が効くかは、窓口 `SetPartySize` の上書きの人数でなく出撃したときの実際の人数で決める。1行増えた）と、`Config.luau` の Stage 節の Heiryoku の行末の注釈（値の 10 と行の数は同じ）と README だけで、値と画面の文は変えていない。戦況の兵力（hud.md の `BattleStatus.Heiryoku`）と `BattleStatus.SoloShibo` の出る場面は、`19b5547` からの決まりのままである。
#91 の `48aa102`（#91 の決まり「奈落に落ちた個体は消し、データの位置を戻る位置へ戻す」）は、飛ばずに歩いて区画の端や崖から落ちた上忍と首領の個体（押し戻しで縁から出た個体も）を考える間隔ごとに見つけ、飛んで落ちたとき（`onFell`）と同じく消して、データの位置を最後に足が床に着いて立っていた位置へ戻す処理（足した `JoninKotaiService.luau` の `ochita`、`step`、`updateKotai` の `groundPoint`）と注釈だけで、日本語を含む文字列を足していない。近くに出撃メンバーがいれば同じ判断の中で戻した位置に出し直し、頭上の名札（names.md の `Senjo.*`）は前からの決まりで個体を出すたびに書く（`Appearance.setNameTagText`）。前は、エンジンに workspace から外された個体を出ているまま残したので、体も名札も見えないまま、出撃メンバーが 160 より離れるまで出し直さなかった。歩いて落ちた個体も飛んで落ちたときと同じ出し直しになっただけで、名札の文と大きさは同じである。単騎の上忍はデータの上の戦いが止まらなくなるので、上忍の体力の減り方と倒れるまでの時間は変わりうるが、詳細の文と上忍の軍団の知らせの文は同じである。
#100 #106 #107 #117 の `771357b`（奥義の読み直しで見つけた）で直した窓口 `DumpOugi` の説明（出せなかった理由に `Dead`（倒れた体）を足した。`CombatService.luau`）は、画面に出ないので対象外にした。奥義の最中に先行入力した次の奥義を、その奥義の最中に倒れた後に倒れた体で始めない判定（足した `ActionService.isAlive`、`OugiHatsudo.rejectReason` の `dead` と理由の `Dead`、`CombatService.luau` の奥義の受付）と注釈は、日本語を含む文字列を足していない（`Dead` は識別子）。奥義に添える文は前から無く、倒れた体で始めた奥義の判定と効果音も前から出なかった。出し直した後の奥義の本数が1本減らなくなるので、その場面では PC の奥義のストックの丸とタッチの奥義のボタンの本数の札（数は訳さない）が前より1つ多い本数を出すが、`Hud.OugiLabel`・`TouchControls.Ougi` の文と出る場面は同じである。
`da70684`・`771357b` のテストの名前と期待する文（`Kotaisen.spec.luau`・`OugiHatsudo.spec.luau`。`c302fd1`・`efcf7c9`・`48aa102` はテストを足していない）も、画面に出ない。
#89 の `d6e5de1`（PM判断 2026-10-28 17:45「同じ兵の攻撃間隔をモード切替でも維持」）は、交戦中の敵軍の下忍の個体がプレイヤーへの攻撃と個体戦（単騎の上忍への斬りかかりも）を切り替えたとき、前に斬りを始めた時刻を体ごとに1つ（`lastKiri`）にして、どちらへ切り替えても前の斬りから攻撃の間隔（プレイヤーへは下忍の AttackCooldown、個体戦の最初の攻撃は `Config.luau` の Zensen 節の AttackInterval）を空ける計算（足した `Kotaisen.kireru`、`EnemyService.luau` の `updateEnemy`・`kirikomu`・`semeru`）と注釈だけで、日本語を含む文字列を足していない。個体の斬りに添える文は前から無く、切り替えた直後の斬りが遅くなるだけである（プレイヤーの体力と部隊の兵の数の減り方は変わりうる）。詳細の文と出る場面の決まりは同じである。
#91 #134 の `d54b2bd` で直した窓口 `DumpShuryosen` の説明（首領戦の記録の `kiroku.shuryo` に、与えたダメージの合計 `damage` と、止めの一撃の体力を超えた分を数えないことを足した。`HonjinBunriService.luau`）は、画面に出ないので対象外にした。上忍と首領の被ダメージの受け口（`JoninService.damage`）の返り値と、`JoninService.damaged` で知らせる量を、防御で軽減した値を今の体力で切った値にする計算（足した `Jonin.damageOf`）と注釈は、日本語を含む文字列を足していない。返り値は `CombatService.luau` が当たったか（0 より大きいか）だけを見るので、当たりの判定・効果音・奥義のゲージ・撃破数は変わらず、ダメージの数は画面に出さない（窓口 `DamageJonin` の返す文の「{N} のダメージ」は、止めの一撃でも体力の減りと合うようになったが、窓口の文である）。
#91 の `be8cad8`（`48aa102` の残り）は、上忍と首領の個体が奈落へ落ちている途中に出撃メンバー全員が DisappearRadius より離れて個体を消したときも、データの位置の真下に地面が無ければ、落ちたときと同じく最後に足が床に着いて立っていた位置（無ければ戻る位置）へ戻す処理（足した `Ground.hasGroundAt`・`Jittaikaken.modoshiSaki`、`JoninKotaiService.luau` の `despawnModosu`・`step`）と注釈だけで、日本語を含む文字列を足していない。前はデータの位置が奈落の上に残り、部隊を失った上忍は近づいても地面が無く出し直せず（体も頭上の名札も見えない）、5 秒ごとに `Ground.heightAt` の警告（出力だけ）が出た。今は戻した位置で、近くに出撃メンバーがいれば前からの決まりで個体を出し、頭上の名札（names.md の `Senjo.*`）を書く（`Appearance.setNameTagText`）。名札の文と大きさ、詳細の文と出る場面の決まりは同じである（ミニマップの上忍の丸の位置は変わりうる）。
#182 #35 #125 の `a25dfac` は、`KaoGraphic.luau` の冒頭の注釈（顔グラフィックを引く側に、出撃前の画面のキャラクターの札と秘計の発動の墨帯のカットインを足した。1行増えた）と `docs/design.md` だけで、顔の出し方と画面の文は変えていない。
#125 #138 の `1921c3f` で直した窓口 `LogSenkyoSerifu` の説明（拠点の耐久と上忍・首領の体力の半分も、台詞を出したときだけ出力に出す。`SenkyoSerifuService.luau`）は、画面に出ないので対象外にした。`SenkyoSerifuService.luau` の注釈と、`SenkyoSerifu.luau` の冒頭の注釈（ほかのステージの表を引く例に伊賀1・軍団の帳簿（試作）を足した。1行増えた）は、注釈の書き換えだけで、台詞と発火の表（「範囲」の表の38）と出る場面は変わらない。
#147 #62 の `8a3be80`（#147 の決まり「進行を読み終える前の人がリーダーになったら、読み終えてから選択を確かめ直す」を、リトライの道でも守る）は、`SelectionService.revalidate` が、リーダーが進行を読み終える前ならステージとストーリーの選択を外さず、読み終えたときの確かめ直し（`ProgressService.changed`）に任せる分岐と注釈だけで、日本語を含む文字列を足していない。前は新規の進行（各ストーリーの第1ステージだけを開放）とみなして選択を確かめ直したが、今の定義表（`Stages.luau`）には試験用ステージでない第1ステージより後ろのステージが無く、試験用ステージは開放によらず選べるので、前も後も外れる選択が無い。出撃前の画面の文（selection.md の `Selection.Stage.Selected`・`Selection.Character.HintNoStage`・`Reject.StageNotSelected` など）の出る場面は、今は変わらない（第2ステージを足した後は、その場面だけ、読み終えるまで選択が残ってステージの行の「未開放」と出撃の帯の `Reject.StageLocked` が出え、読み終えて開放済みなら「選択中」に戻る見込み。どれも前からある文で、コードを読んだだけである）。
#82 #142 の `3238e39` と #82 #102 の `be06c4c` は、`GeninKotaiService.luau`・`EnemyService.luau` の注釈（下忍の個体の体の色と、味方軍の下忍の個体が交戦していなくても近くの単騎の敵軍の上忍の個体へ斬りかかること）と README・`docs/design.md` だけで、コードと画面の文は変えていない。
#181 #114 の `f23885f`（#181 の PM判断 2026-10-28 17:45「道の障壁で隔てられたままの合流は成立させない」）で直した窓口 `DumpZoenKotai` の説明と返す値（増援ごとの、データの位置と将の位置の間を隔てるもの `saegiri` の `Iwa`・`Kabe`。`GundanService.luau`・`ZoenService.luau`）は、画面に出ないので対象外にした。道の障壁を置いている間、増援の部隊のデータの位置から将（率いる部隊があれば部隊）の位置へのまっすぐの線を壁が隔てれば合流しない判定（足した `ZoenService.luau` の `saegiriOf`、`Zoen.gouryuOf` の `kabegoshi` と理由の `Kabegoshi`）と注釈は、日本語を含む文字列を足していない（`Kabegoshi` は合流しなかった理由の識別子で、どこにも出さない）。隔てられた間も増援は将へ走り、壁を回って将の側に来るか障壁を外した次の間隔で合流するので、合流の時刻が遅れうるだけである（単騎の将の段の1行目が「◆ {上忍の名前}」から「◆ {上忍の名前}の部隊」（hud.md の `Minimap.Shosai.ButaiName.Jonin`）に、3行目の右が「部隊なし」から士気に替わる時刻と、合流する前の増援が交戦と奇襲の相手にならない間が延びうる）。走る増援の部隊は `31b71bc` から段に出ないので、その2行目は画面に出ない。詳細の文と出る場面の決まりは同じである。
`d6e5de1`・`d54b2bd`・`be8cad8`・`f23885f` のテストの名前と期待する文（`Kotaisen.spec.luau`・`Jonin.spec.luau`・`Jittaikaken.spec.luau`・`Zoen.spec.luau`。`a25dfac`・`1921c3f`・`8a3be80`・`3238e39`・`be06c4c` はテストを足していない）も、画面に出ない。
#125 の `d34df4b`（#125 の PM判断 2026-10-29 朝「Battle を離れたとき、戦闘専用台詞の順番待ちを破棄し、その表示枠を隠す最小修正」）は、`SerifuController.luau` が PartyState のフェーズが戦闘から変わったとき（`Serifu.leftBattle`）に、出している1本と順番待ちを捨てて（`Serifu.discard`）台詞の枠（`PlayerGui.BattleSerifu`）を隠す処理と、捨てる前に始めた表示の処理が古い台詞を出し直さないための順番待ちの番号（足した `Serifu.newBattleQueue`・`push`・`nextOf`・`isCurrent`）と注釈だけで、日本語を含む文字列を足していない（`SerifuController.luau` の warn の行は、行番号だけがずれた）。確かめる用の Attribute（`BattleSerifu` の `SaigoSuteKazu`・`SuteKaisu`）は画面に出ない。台詞の文（「範囲」の表の台詞 42）・話者の名前・顔・枠の大きさ・1本の秒数（`Config.luau` の Serifu 節の BattleTime 4）・順番待ちの上限（BattleQueueMax 3）は同じだが、台詞と話者の名前が戦闘を離れた後に残らなくなるので、下の「出る場面が変わった文言」に書いた。
#109 #127 の `686e0dc` で直した窓口 `Finish` の引数と説明と返す文（勝敗に合う理由だけを受け付け、合わなければ「{勝利か敗北}の理由は … のどれか（…）」を返す。`StageService.luau`）は、画面に出ないので対象外にした。足した `Shohai.reasonsOf`（勝ちか負けの理由を `RemoteSchema.resultReasons` の順で返す）は、日本語を含む文字列を足していない。前は窓口で、勝利の見出しに「時間切れ」（result.md の `Result.Headline.Victory` と `Result.Reason.TimeUp`）のような、勝敗の判定では起きない組のリザルトを作れたが、今は作れない。遊びの経路（`ShohaiService`）では前から出ない組なので、リザルトの文と出る場面の決まりは同じである。
#123 #128 #135 #102 の `59048c0` は、`ChohatsuService.luau`・`DaikatsuService.luau`・`HikeiHandanService.luau`・`KishinkaService.luau` の冒頭の注釈と README・`docs/design.md`・`docs/map/iga-1.md` だけで、コードと画面の文は変えていない（挑発・鬼神化・大喝と敵軍の秘計の判断の記述を、今のコードに合わせただけ）。
#119 #94 の `1bd600e` は、`Minimap.luau`・`ChumokuNidan.luau` の注釈と README・`docs/design.md` だけで、コードと画面の文は変えていない。注目がいなくなったとき（まだ選んでいないときも）の移り先の順（そのときカメラの向きの角度の中に武将がいれば猶予を置かずにその武将、いなければ反対側の段の武将、それもいなければ自分に一番近い武将）は、`3b1f015` からの `Minimap.nextChumoku` のままである。hud.md の「見ている味方部隊の詳細」の節と names.md の「戦場の上忍と首領の名前」の節と、下の「出る場面が変わった文言」の `e15e186` の行が、角度の中の武将を先にすることを書いていなかったので、この順に合わせた（行と文は同じ）。この順は、#119 の `6fd1338` で、注目がいなくなったときは角度の中の武将を先にせず、猶予の後に移る順に替わった（下の `6fd1338` の段落と「出る場面が変わった文言」。まだ選んでいないときは角度の中の武将が先のまま）。
#91 の `9b64b6f`（#91 の PM判断 2026-10-29 朝「長距離2型だけ遮蔽を整合」）は、将の手裏剣打ちと首領の衝撃波の2つの型だけ、判定を出す位置から見通せない相手（道の障壁の壁と、その軍を止める落石の岩の向こう）を当てる相手から除く処理（足した `Kata.ateruKohoOf`、`Config.luau` の Kata 節の型の印 `Saegirareru`、`JoninKotaiService.luau` の `fireHit`・`mitooshiOf`）と注釈だけで、日本語を含む文字列を足していない。型に添える文は前から無く、岩と壁の向こうの相手に当たらなくなるだけである（プレイヤーと相手の部隊と個体の体力の減り方は変わりうる）。詳細の文と出る場面の決まりは同じである。
`d34df4b`・`686e0dc`・`9b64b6f` のテストの名前と期待する文（`Serifu.spec.luau`・`Shohai.spec.luau`・`Kata.spec.luau`・`Config.spec.luau`。`59048c0`・`1bd600e` はテストを足していない）も、画面に出ない。
#91 の `f1f195c` は、`Kata.spec.luau` の道の壁のテストの名前（「柵」を「岩壁（Iwakabe108）」に直した）だけで、画面に出ない。
#109 の `0f00292`（#109 の PM判断 2026-10-29 09:45「決着後へ先行入力を持ち越さない」）は、`ActionService.luau` の Heartbeat が先行入力を捨てる条件を、入力の受け付けと同じ `acceptsBattleInput`（戦闘のフェーズの、待機中でない人）にした処理と注釈だけで、日本語を含む文字列を足していない。決着の止めの一撃の最中に入れた次の攻撃や奥義を、終了のイベントシーンの無いステージでもリザルトのフェーズで始めなくなる（奥義のストックと奥義ゲージは、決着の後に減らない）だけで、画面に出る文と出る場面の決まりは同じである。
#119 の `6fd1338` で直した窓口 `SetChumoku` の説明（決めた武将がいなくなったときと、次の出撃の始まりにも戻る。`MinimapService.luau`）は、画面に出ないので対象外にした。注目の移り先の順（`Minimap.nextChumoku`）と、次の出撃の始まりに全員の Player の Attribute の MinimapChumoku を消す処理（`MinimapService.luau` の `StageService.started`）は、日本語を含む文字列を足していないが、ミニマップの詳細の2段の出る場面が変わったので、下の「出る場面が変わった文言」に書いた（`MinimapController.luau`・`ChumokuNidan.luau`・`Config.luau` は注釈だけ）。
#151 #134 #181 の `39dd8e7`（#151 の決まり「救援が要る味方の拠点の中で倒した敵軍の下忍・上忍・首領を1体ずつ数える」と、PM判断 2026-10-17 の「救援は対象拠点内の撃破に加算」）は、`KyotenService.luau` の `kogekiJoninKa`・`needsKyuen`・`creditKyuen` に倒れたばかりの将（`taoreta`）を渡し、`onJoninDefeated` が倒れた将を渡す処理と注釈だけで、日本語を含む文字列を足していない。救援が要る味方軍の拠点で、ただ1人の攻め手だった敵軍の上忍（部隊を失った上忍・単騎の上忍・率いる部隊から離れて入った上忍）を倒した撃破も救援数に数えるので、リザルトの堅牢の熟練度の行（result.md の `Result.Jukurendo` の `{gain}` と、括弧の中の救援数 `Keito.Kenro.Count` の `{count}`）の数が増えうるが、文と出る場面の決まりは同じである（数だけ。glossary.md の「救援数の意味」に、救援が要るかは倒す前の攻める軍で見ることを書き足した）。
#68 #67 #56 の `2c33847` は、`MotionController.luau` が同じモーションの ID のトラックを2本まで読み込み、前の行動のトラックでない1本を使う処理（足した `Motions.reusableTrackOf`）と注釈だけで、日本語を含む文字列を足していない（モーションのつながり方だけで、画面に文を出さない。今はモーションの ID がどれも 0 で、見た目も変わらない）。
#131 の `4b7494a` は、`SelectionController.luau` が拒否を受けたときに画面を出すか（足した `shouldShow`）を見て、出さないなら捨てる処理と注釈だけで、日本語を含む文字列を足していない。拒否の文（selection.md の `Reject.*`）は同じだが、出撃前の画面を閉じた後に届いた拒否を下の文に出さなくなったので、下の「出る場面が変わった文言」に書いた。
`6fd1338`・`2c33847` のテストの名前と期待する文（`ChumokuNidan.spec.luau`・`Minimap.spec.luau`・`Motions.spec.luau`）も、画面に出ない（`0f00292`・`39dd8e7`・`4b7494a`・`3f05891` はテストを足していない）。
#151 の `4d6d0f7`（#151 の PM判断 2026-10-29 11:45「秘計による救援も既存条件へ整合」）は、`KyotenService.luau` の救援数に数えるかの判定を `kyuenGekihaKa` に分けて外から引けるようにし（`creditKyuen` の結果は同じ）、`BakuhawanaService.luau` の `explode` と `DaikakeiService.luau` の `activate` が、個体として出ていない分の兵数を割合で減らす前にその判定を引いて、減らした兵数のうち救援が要る味方軍の拠点の中の部隊の分を、発動者の救援数に足す処理（`PlayerService.addKyuensu`）と注釈だけで、日本語を含む文字列を足していない（`KyotenService.luau` の拠点の板の文（`labelOf`。下の「出典の行のずれ」）と窓口の説明と出力の行、`BakuhawanaService.luau` の窓口 `DumpBakuhatsu` の説明は、行番号だけがずれた）。前は撃破数にだけ足し、救援数には足さなかった。リザルトの堅牢の熟練度の行（result.md の `Result.Jukurendo` の `{gain}` と、括弧の中の救援数 `Keito.Kenro.Count` の `{count}`）の数が増えうるが、文と出る場面の決まりは同じである（数だけ。glossary.md の「救援数の意味」に、秘計がデータの兵数を減らした撃破も数えることを書き足した）。
#182 の `7597980`（#182 の本文「イベント/結果/非出撃では演出を止め」）は、`GekihaHyoji.luau` の `refreshActive` が、戦闘の出撃メンバーの間（`GekihaHyoji.isActive`。戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）から外れたときに、節目の帯と同じく秘計の帯をすぐ隠し（`SumiobiHyoji.tomeru("Hikei")`）、大演出の順番の記録から外す（`DaiEnshutsuKanri.owaru("Hikei")`）2行と、`GekihaHyoji.luau`・`SumiobiHyoji.luau` の注釈だけで、日本語を含む文字列を足していない（`GekihaHyoji.luau` の撃破の文と出力の `[Sound]` の行は、行番号だけがずれた）。秘計の帯の文（hikei-tokugi.md の `Hikei.*.Name`・`Keito.*.Name`・`Hikei.*.Tanbun`、hud.md の `Sumiobi.In`・`HikeiHakka.*`）・帯の大きさ・出しておく秒数は同じだが、決着の後のリザルトとイベントシーンへ持ち越さなくなったので、下の「出る場面が変わった文言」に書いた。
#138 #131 の `ce6c008` は、`SelectionController.luau` の `modoru`（B で前の欄へ戻る）と `shutsugekiHe`（Y で出撃ボタンへ移る）から Cursor の音を鳴らす2行を消し、移ったときの Cursor を `Ui.onSelectionMoved` の1回だけにした処理と注釈だけで、日本語を含む文字列を足していない（確認用の入力の記録の `InputLog.note` の行は、行番号だけがずれた）。音だけの直しで、出撃前の画面の文（selection.md の見出しの右の操作の案内の `Selection.Hint.Modoru`・`Selection.Hint.ShutsugekiHe` など）と出る場面の決まり、選ぶボタンの移り先は同じである。
#113 #181 の `6c76984` は、`docs/design.md` と、`Gundan.spec.luau`・`Uchitori.spec.luau` の注釈とテストの名前（撤廃した伏兵の期限を前提にした言い方を、戦闘中に潜んだまま外したときの返却の言い方にした）だけで、画面に出ない（`4d6d0f7`・`7597980`・`ce6c008` はテストを足していない）。
#182 の `195d8c0`（#182 の PM判断 2026-10-29 13:45「決着後には払いだけでなく当該の戦闘専用通知ごと隠す」）は、`GekihaHyoji.luau` に戦闘の出撃メンバーの間（`GekihaHyoji.isActive`）から外れたときに呼ぶ関数を渡す `onHazureru` を足して `refreshActive` が秘計の帯を消した後に呼び、`HikeiNoticeController.luau` が並びにある拠点制圧の知らせ（消し始めていたものも。足した `seiatsuOf` で持つ）の飾りを止めて枠を消し、大演出の順番の記録から外す処理（足した `seiatsuKesu`。`DaiEnshutsuKanri.owaru("Seiatsu")`）と注釈だけで、日本語を含む文字列を足していない（`HikeiNoticeController.luau` の知らせの形の warn の文と、`GekihaHyoji.luau` の撃破の文と出力の `[Sound]` の行は、行番号だけがずれた）。拠点制圧の知らせの文（hud.md の `SeiatsuNotice.*` と、`{kyoten}` に入る names.md の `Kyoten.*.Name`）・枠の大きさ・出しておく秒数は同じだが、決着の後のリザルトの幕の下へ持ち越さなくなったので、下の「出る場面が変わった文言」に書いた。同じ並びの秘計の知らせと上忍の軍団の知らせ（hud.md の `HikeiNotice.*`・`GundanNotice.*`）は、今までどおり外れても消さない。
#134 の `5418364`（#134 の PM判断 2026-10-29 13:45「撤退中の部隊・単騎将は、既存の撤退フラグに従って拠点の攻める軍から除外」）で直した窓口 `DumpKyoten` の説明と返す値（除いた数 `kogekiTettai`。`KyotenService.luau`）は、画面に出ないので対象外にした。撤退か突破で行き先へ動いている部隊と上忍（`HoshinService.luau` の `isTettaiIdo` と、足した `isJoninTettaiIdo`）を拠点の攻める軍に数えない処理（`KyotenService.luau` の足した `setTettaiProvider`・`semeButaiNakaKa`・`semeJoninNakaKa`・`tettaiCountOf` と、`kogekiCountOf`・`kogekiJoninKa` の書き換え）と注釈は、日本語を含む文字列を足していない。守備のいない拠点の減り・攻めている拠点の補充 B・救援が要るかと、`KyotenService.kogekiOf` を引く上忍の再起先と再編先の安全・危険、プレイヤーの再出撃の拠点の交戦中が同じ数で見るので、拠点の名札と固定札の耐久の数（hud.md の `Label.Kyoten.Detail.*`・`KoteiFuda.*`）と、リザルトの堅牢の熟練度の行（result.md の `Result.Jukurendo` の `{gain}` と、括弧の中の救援数 `Keito.Kenro.Count` の `{count}`）の数は変わりうるが、文は同じである（数だけ。glossary.md の「救援数の意味」に、撤退して出ていく相手を攻める軍に数えないことを書き足した）。救援の部隊の行き先と上忍の再起先も同じ数で決まるので、救援の部隊の2行目の「救援 → {拠点}」と上忍の再出撃の知らせの拠点の出る場面が変わり、下の「出る場面が変わった文言」に書いた。
#134 の `46eabd8`（#134 の PM判断 2026-10-29 13:45「奪回した元の防衛部隊が存在し、その拠点の守備担当を継続する場合は所属へ戻し、別の10兵を重ねない」）は、`KyotenService.luau` が開始時の所属の拠点兵を覚え（足した `motoShubi`）、制圧の後に、元の防衛の部隊が生きていて取り返した軍の部隊で担当を続けていれば所属の拠点兵へ戻す処理（足した `seiatsuShozokuOf`・`setTantoProvider` と `afterSeiatsu` の書き換え、`Kyoten.luau` の足した `Kyoten.seiatsuShozokuOf`、`HoshinService.luau` の足した `isShubiTanto` とその登録）と注釈だけで、日本語を含む文字列を足していない。補充はその部隊の軍団の予備兵から欠員だけを足すので、ミニマップの詳細の兵の数（hud.md の `Minimap.Shosai.Heisu.*`）は数だけが変わりうる。取り返した拠点に守備の部隊を作らない場面が増え、「{拠点の名前}の守備」が交戦の相手に入る場面が減るので、下の「出る場面が変わった文言」に書いた。
#134 の `46eabd8` のテストの名前（`Kyoten.spec.luau`）も、画面に出ない（`195d8c0`・`5418364` はテストを足していない）。
#139 の `700e7d2`（#139 の PM判断 2026-10-29 13:45 の、刃1体＋武器＋待機・走り・通常攻撃・被弾の最小セットに向けた、骨の体の直し）は、骨の体（HumanoidRigDescription があり LowerTorso が無い体。`Appearance.isBoneBody`）を操作キャラクターにしたとき、頭上の名札と名札の下の体力バー（`Appearance.attachHealthBar`）と大喝の「動揺」の札（hud.md の `Senjo.Doyo`）を頭の骨（`Appearance.headOf`）に、武器を右手の骨の子の BukiGrip に付け、`ApplyDescription` が書き換える HipHeight を戻す処理（`Appearance.luau` と `DaikatsuService.luau` の `addLabel`・`removeLabel`）と、`Config.luau` の Appearance 節（BoneHeadLift）と注釈だけで、日本語を含む文字列を足していない（札の文「動揺」と名札の文・大きさは同じ）。今の操作キャラクターと、上忍・首領・役者は Head と RightHand の部品を持つ R15 の体で骨の体に入らず、骨の体のモデルは Git に無い（#141）ので、今の画面で名札と札の出る場面は変わらない（`Config.spec.luau` は Appearance 節の値の確かめで、画面に出ない）。
#119 の `62fd618` の注釈（`ButaiJotai.luau` の先頭の説明と `Shosai` 型の説明、`ButaiService.luau`・`MinimapController.luau` の表示名の説明）と、テストの期待する文（`ButaiJotai.spec.luau`・`HudKankaku.spec.luau`・`Jonin.spec.luau` の「味方将3の部隊」などを「味方将3」などにした）は、画面に出ない（画面に出る部隊名の直しは上の「拾った commit」と下の「直した文言」）。
#16 #88 の `35cce10`（#16 の PM判断 2026-10-29 15:45 の案 A（暫定）に、Meshy のリグのクリップを R15 で流す経路を書き換えた）の `src/` は、`Motions.luau` の注釈（先頭の説明と、下忍のモーションの経路の説明）だけで、日本語を含む文字列を足していない（ほかは `docs/design.md`・README・`kensho/meshy-rig/README.md`・Skill の文書）。
#16 #139 の `aacdf35`（#16 の PM判断 2026-10-29 17:45「体ごとにクリップを選び、変換を重ねない」と、#139 の同じ時刻の PM判断「公開待ちを避け、通常再生経路で限定検証」）で直した窓口 `SetMotion`（最後に渡す体の `R15`・`Bone`、Studio のテストプレイだけの一時 ID、項目ごとの `off`。体の名前の表 `bodyNames` の「R15 の体」「骨の体」は返す文に入る）・`DumpMotions`（骨の体の ID `boneId` と `bonePending`）・`DumpMotionPlay`（体の種類 `body` と AnimationId の文字列 `content`）の使い方・説明・返す文と誤りの文（`ActionService.luau`）は、画面に出ないので対象外にした。行動と型のモーションの ID を、流す体（足した `Appearance.motionBodyOf`）ごとの表（`Motions.Bukishu`・`Motions.Ougi` と、足した `Motions.BoneBukishu`・`Motions.BoneOugi`）から選ぶ処理（足した `Motions.chooseAction`・`Motions.chooseKata`・`Motions.contentOf` と、それを使う `MotionController.luau`・`JoninKotaiService.luau`）と注釈は、日本語を含む文字列を足していない（文字列の一覧に入る `Motions.luau` の1行は、窓口の差し替えの鍵 `"<項目の名前>@Bone"` を書いた注釈である）。モーションの選び方だけで画面に文を出さず、今の ID はどれも 0 なので見た目も変わらない。
#78 #109 の `83dea12` で直した窓口 `RecordClear` の説明と返す文（試験用ステージを渡すと、記録しなかったと返す。`ProgressService.luau`）と、窓口 `SetPartySize` の説明（ソロの初回死亡敗北が効くかは上書きの人数でなく実際の人数で決まる。`StageService.luau`）は、画面に出ないので対象外にした。進行の記録と保存と、人数による調整の値は変えていない。
#117 #179 の `674596b` で足した配置の目印の重なりの警告（`Haichi.compareMejirushi` の「拠点 {id} の目印が {count} 個ある（1個だけ使う）」「つながり {key} の目印が {count} 個ある（1個だけ使う）」は warn と窓口 `DumpHaichi` の `warnings` に、`HaichiService.luau` の経由点の重なりは warn に出る）は、画面に出ないので対象外にした（「範囲」の表のログ・警告・エラーの文）。経由点の同じ番号を1個だけ並べて重なった番号を返す処理（`Mejirushi.sortKeiyuten` の3つ目の返り値）と注釈は、日本語を含む文字列を足していない。拠点とつながりで使う目印は前と同じ1個なので、拠点の名前と名札の文、出撃を断る理由（selection.md の `Reject.StageNotReady.*`）の出る場面は変わらない。
#142 の `58c8217` で直した窓口 `SpawnNpc` の説明（`EnemyService.luau`）は、画面に出ないので対象外にした（窓口の動きは変えていない）。
#117 #139 の `0e7f612` で直した配置の警告の文（`HaichiService.luau` のつながりの目印の経由点の2つの warn。`where` が「ステージ {stageId} の」で終わるので、「ステージ Test ののつながりの目印」と「の」が重なっていた）と、窓口 `DumpJoninKotai` の説明と返す値（型のモーションの ID を `rbxassetid://` の数字だけから読み、AnimationId の文字列 `content` を足した。`JoninKotaiService.luau`）は、画面に出ないので対象外にした。
#137 #56 #117 の `99f3d65`（#56 の `5cfe84a`（緊急回避）と `771357b`（奥義）の倒れた体の判定を、残りの行動へ広げた）は、`ActionService.luau` の `timelineFor` が、被弾の反応のほかの行動を倒れた体では始めない判定（ガードは `getHumanoid` で見て、登録した中身は中身の判断の後に確かめる）と注釈だけで、日本語を含む文字列を足していない。倒れる前に受けておいた先行入力（押しっぱなしの通常攻撃の送り直し・攻撃の最中に押したガードなど）と、ガードで受けた硬直の後にガードへ戻る続きを、倒れた体で始めなくなる（キャラクターの Attribute の `Action`・`ActionStep` とコンボの段が進まなくなる）だけで、通常攻撃とガードに添える文は前から無く、画面に出る文と出る場面の決まりは同じである（`ActionService.started` を受ける `CombatService.luau` は被弾の反応でコンボを1段目に戻すだけで、Attribute の `Action` を読む `MotionController.luau`・`GuardCameraController.luau`・`KotaiFukaController.luau` も文を出さない）。
`aacdf35` のテストの名前と期待する文（`Motions.spec.luau`）と、`674596b` のテストの名前と期待する文（`Haichi.spec.luau`・`Mejirushi.spec.luau`）も、画面に出ない（`83dea12`・`58c8217`・`0e7f612`・`99f3d65` はテストを足していない）。
#139 #141 #16 の `c87b3ba`（刃を骨の体の型紙から出す）で足した、骨の体を組めなかったときの warn と、組めなかった理由の error の4つ（Attribute の MeshUri・ImportScale が無い、char1 が無い、R15 の関節に対応する骨が無い。窓口 `DumpKarada` の返す値の `error` と warn にだけ入る）と、窓口 `DumpKarada` の説明（`KaradaService.luau`）は、画面に出ないので対象外にした（「範囲」の表のログ・警告・エラーの文と窓口の返す文）。型紙（`assets/karada/Jin.rbxmx`。`default.project.json` で `ServerStorage.Karada` に置く）は Model・骨を持つ Part（char1）・Bone 23 本だけで、文字を出す部品を持たない。サーバーの `KaradaService.luau` が起動時に型紙から骨の体を組む処理（`Karada.luau` の関節と骨の名前の表と `jointsOf`・`rootLiftOf`、`Config.luau` の Appearance 節の BoneHipHeight・BoneRootSize）と、`PlayerService.luau` の足した `loadCharacter`（型紙のあるキャラクターで出すときだけ、`LoadCharacter` の間その体の写しを `StarterPlayer.StarterCharacter` に置く。出現は1人ずつで、起動の直後は組み終わるまで最大15秒待ち、組めなければ R15 の体で出す）と、`NafudaZurashiController.luau`・`NakamaTairyokuController.luau` が頭を `Appearance.headOf` で引き、頭の骨の位置を `WorldPosition` で読む書き換えと、注釈は、日本語を含む文字列を足していない（`PlayerService.luau` の warn と窓口の文は、行番号だけがずれた）。刃（`Characters.DEFAULT_ID`。キャラクターを選ぶ前の人も刃）で出ている人の頭上の名札と大喝の「動揺」の札は、`700e7d2` の決まりで頭の骨に付くようになり、名札のずらしと仲間の体力バーもその名札を見るので、下の「出る場面が変わった文言」に書いた（文と大きさは同じ。ほかのキャラクターは R15 の体のまま）。
#139 #16 の `0e6fdf9`（骨の体の腰の移動の抜き方を `MeshyRig.stripRoot` にそろえ、公開の手順を決めた）の `src/` は、`Motions.luau` の注釈（刃の骨の体へ公開する写しは縮尺を掛けず、腰の移動だけを抜くこと）だけで、日本語を含む文字列を足していない（ほかは README・`docs/design.md`・`kensho/meshy-rig`）。
#139 #16 #67 #120 の `68df85a`（刃の骨の体の手裏剣セットと火遁のモーション20本を本人のアカウントで公開した）は、`Motions.luau` の骨の体の ID の表（`Motions.BoneBukishu.Shuriken` の1〜6段・C1〜C6・ジャンプ攻撃・ガード・ガードの被弾・緊急回避・のけぞり・ダウン・起き上がりと、`Motions.BoneOugi.Katon`）に ID を入れた値と注釈だけで、日本語を含む文字列を足していない（`Motions.luau` の注釈の付いた文字列は、行番号だけがずれた）。刃の骨の体で流すモーションが増えるだけで、画面に文を出さない（R15 の体の `Motions.Bukishu`・`Motions.Ougi` と、骨の体の刀セットとほかの奥義の ID は 0 のまま）。頭の骨に付けた名札と「動揺」の札が行動の間も頭の骨と一緒に動くことは、下の「出る場面が変わった文言」の `c87b3ba` の行に書いた。
`c87b3ba` のテストの名前と期待する文（`Karada.spec.luau`）と `Config.spec.luau` の Appearance 節の値の確かめ、`68df85a` のテストの名前と期待する文（`Motions.spec.luau`）も、画面に出ない（`0e6fdf9` はテストを足していない）。`c87b3ba` の型紙を書き出す道具（`tools/karada/build.luau`・`tools/karada/katagami.luau` とその検査）は Lune で流す開発用で、ゲームに入らない。
#139 #87 #126 の `72f87df`（イベントシーンの役者を、骨の体を組めたキャラクター（刃）は骨の体で演じる）で足した、骨の体の役者の雛形を作れなかったときの warn（`EventSceneService.luau` の「役者 {characterId} の骨の体の雛形を作れなかったので、仮の見た目のまま」）と、窓口 `DumpYakusha` の説明（雛形ごとに、骨の体か・HipHeight・HumanoidRootPart の高さ・Animate があるか・名札の文・武器の ID を JSON で返す）は、画面に出ないので対象外にした（「範囲」の表のログ・警告・エラーの文と窓口の返す文）。組み終えた骨の体の写しに名札と武器を付けて雛形にする処理（`EventSceneService.luau` の `boneTemplateOf`・`createTemplate`・`useBoneBody` と、`KaradaService.luau` の `readyBodyOf`・`assembled`）と、骨の体の役者に Ninja パックの待機と歩きを流す `Motions.locomotionContentOf`（返すのは `rbxassetid://` の文字列）と `EventSceneController.luau` の書き換えと、注釈は、日本語を含む文字列を足していない（`EventSceneController.luau`・`KaradaService.luau` の warn と窓口の文は、行番号だけがずれた）。骨の体の役者の名札は前と同じ `Appearance.attachNameTag` で付き、刃を演じる役者の名札が頭の骨に付くので、下の「出る場面が変わった文言」に書いた（文と大きさは同じ）。
#139 の `3a5b69e`（倒れた骨の体を、立っていた高さでダウンのモーションの仰向けの姿にする）は、サーバーの `KaradaService.luau` の `keepHeightOnDeath`（倒れたときに HumanoidRootPart と char1 の Weld を HipHeight だけ持ち上げる）と、クライアントの `MotionController.luau` の `playDeath`（倒れたら、その体のダウンを区間のとおり流して終わりの姿で残す）と注釈だけで、日本語を含む文字列を足していない（`KaradaService.luau` の warn と窓口の文は、行番号だけがずれた）。R15 の体はダウンの ID が 0 なので何も流さず、変わらない。倒れた刃の名札が仰向けの頭の骨の上に出ることは、下の「出る場面が変わった文言」に書いた（「動揺」の札は前から倒れたときに外すので、倒れた姿には付かない）。
#139 の `df9b34c`（骨の体を待つ間に後から始まった出現し直しを、古い出現し直しが上書きしない）は、`PlayerService.luau` の `loadCharacter` が、待った後に使うキャラクターと出現し直しの番号を確かめる処理と注釈だけで、日本語を含む文字列を足していない（`PlayerService.luau` の warn と窓口の文は、行番号だけがずれた）。起動の直後に刃の骨の体を組んでいる間に、別のキャラクター（酉花など）で出撃すると、待っていたロビーへの出現が刃の骨の体でロビーに出し直し、その体に酉花の能力値と名札を当てることがあった（commit の説明とコードを読んだ見込み）のが無くなるだけで、名札の文と、今のキャラクターの表示名を今の体の頭に付ける決まりは同じなので、出る場面の決まりは変えていない。
#139 #16 #67 #120 #141 #88 の `d5e4c59`（刃の骨の体の公開の後に残っていた記録を直し、試作の道具の分かれ道を外した）で直した窓口 `DumpMotions` の説明と返す値（引数なしのとき、骨の体の ID（boneIds）と、その入ったクリップの数（bonePublished）も返す。`ActionService.luau`）は、画面に出ないので対象外にした。`src/` のほかは `KaradaService.luau` と `Motions.luau` の注釈だけで（`Motions.luau` の注釈の付いた文字列は、行番号だけがずれた）、ほかは README・`docs/design.md`・`kensho/meshy-rig` である。
#117 の `7cb7060` で直した配置の警告の文（`HaichiService.luau` の `readTsunagari` の、両端の Attribute の無いつながりの目印の warn。`0e7f612` が直さずに残した「ステージ Test ののつながりの目印」の「の」の重なりを、ほかの2つと同じ「ステージ Test のつながりの目印」にした）は、画面に出ないので対象外にした（「範囲」の表のログ・警告・エラーの文）。警告を出す条件と読み込みは変えていない。
#137 #56 #117 #139 の `2c4f99f`（行動の倒れた体の判定を、出現し直しの判定にそろえる）は、`ActionService.luau` の `getHumanoid`（`ActionService.isAlive`）が、体力 0 のほかに Dead の状態・外されたキャラクター・HumanoidRootPart の無い体も倒れた体とみなす判定と注釈だけで、日本語を含む文字列を足していない（`ActionService.luau` の窓口の文は、行番号だけがずれた）。奈落で体の部品が消えた体（骨の体）で、出し直すまでの間に行動と奥義を始めなくなる（奥義のストックを使わない）だけで、行動と奥義の始まりには前から文を添えていない（奥義の名前は出撃前の画面の札にだけ出す）。
#139 #183 #119 の `299d52c`（骨の体の名札の位置を、頭の骨の休息の姿勢でなく今のモーションの位置で求める）は、足した `Appearance.headPositionOf`（頭の骨の `TransformedWorldCFrame` の位置か、頭の部品の位置を返す）と、`NafudaZurashiController.luau`・`NakamaTairyokuController.luau` がそれを使う書き換えと注釈だけで、日本語を含む文字列を足していない（`Appearance.luau` の文字列は、行番号だけがずれた）。名札のずらしが刃の名札を今の頭の骨の位置で数えることは、下の「出る場面が変わった文言」に書いた（仲間の体力バーは文字が無い）。
#139 #137 の `f7226f7`（奈落へ落ちた骨の体を、体の消える高さに近づいたら倒れたことにする）は、`KaradaService.luau` の `watchFall` と、`Config.luau` の Appearance 節の BoneFallMargin（型と値と注釈）だけで、日本語を含む文字列を足していない（`KaradaService.luau` の warn と窓口の文と、`Config.luau` の文字列は、行番号だけがずれた）。刃が奈落へ落ちたときに「力尽きた」・「兵力が尽きた」・戦況の再出撃の残り・再出撃の保護の表示が出るようになったことは、下の「出る場面が変わった文言」に書いた。
`72f87df` のテストの名前と期待する文（`Karada.spec.luau`・`Motions.spec.luau`・`Colors.spec.luau`）と、`f7226f7` の `Config.spec.luau` の Appearance 節の値の確かめも、画面に出ない（`3a5b69e`・`df9b34c`・`d5e4c59`・`7cb7060`・`2c4f99f`・`299d52c` はテストを足していない）。
#183 #139 の `4cf4faf`（仲間の頭上の体力バーをカメラの側へ寄せる量を、頭の向きに直して書く）は、足した `Appearance.headCFrameOf`（頭の骨の `TransformedWorldCFrame` か、頭の部品の `CFrame` を返す）と、`NakamaTairyokuController.luau` の `yose` が名札の中心を頭の向きで求め、カメラの側への寄せ（Temae 2）を `VectorToObjectSpace` で頭の向きに直して `StudsOffsetWorldSpace` に書く書き換えと注釈だけで、日本語を含む文字列を足していない（`Appearance.luau` の文字列は、行番号だけがずれた）。バーは文字と数を出さず、名札の文・大きさ・位置と名札のずらし（`NafudaZurashiController.luau`。名札の `StudsOffsetWorldSpace` は 0 のまま）は変わらないので、画面の文と出る場面は変わらない（commit の Studio の記録では、直す前は骨の体の刃のバーが名前の左上へ、横を向いた R15 の酉花のバーが右上へ、名前の行の下から外れていた）。寄せる距離・出す相手・バーの幅と高さ・色・残像は変えていない。
#137 #56 の `72f24fb`（地上で先行入力にチャージ攻撃を持っている間に届いた、押しっぱなしの通常攻撃の送り直しを捨てる）で直した窓口 `Action` の説明と返す文（説明は「先行入力の緊急回避と地上のチャージ攻撃を上書きしない」に直し、捨てたときの返す文は「{名前} の Attack（送り直し）を受け付けて、先行入力の {kept} を残すために捨てた」で、前の「先行入力の緊急回避を残すために捨てた」の緊急回避を、残した先行入力の名前に替えた）と、`DumpAction` の説明（`mushi` に先行入力のチャージ攻撃を足し、1行を2行に分けた）は、画面に出ないので対象外にした。送り直しを捨てるかの判定（`Actions.isSaisouMushi`。`KinkyuKaihi.isSaisouMushi` を消して移し、空中かを足した）と `ActionService.luau` の `onAction` の書き換えと、`InputController.luau`・`KinkyuKaihi.luau`・`Actions.luau` の注釈は、日本語を含む文字列を足していない（`InputController.luau`・`ActionService.luau` の文字列は、行番号だけがずれた）。通常攻撃を押したまま段の途中で押したチャージ攻撃が、次の段の受付で出るようになる（前は送り直しが先行入力を上書きして通常攻撃が出た）だけで、通常攻撃とチャージ攻撃の始まりには前から文を添えておらず、タッチの操作ボタン「チャージ」（hud.md の `TouchControls.ChargeKogeki`）は `TouchControlsController.luau` が変わっていないので、文と大きさは変わらない。
`4cf4faf` のテストの名前と期待する文（`NakamaTairyoku.spec.luau`）と、`72f24fb` のテストの名前と期待する文（`ActionState.spec.luau`・`Actions.spec.luau`。`KinkyuKaihi.spec.luau` の送り直しの件は `Actions.spec.luau` へ移した）も、画面に出ない。
#139 #56 の `f4e1f4f`（骨の体の自分のキャラクターの、歩きの加速と止まり方を R15 の体にそろえる）は、足した `KaradaIdo.luau`（寄せるかの `yoseruka` と寄せた速さの `yose`）と `KaradaIdoController.luau`（自分のキャラクターが骨の体のとき、PreSimulation で HumanoidRootPart の水平の速さを `MoveDirection × WalkSpeed` へ寄せる）、`init.client.luau` の2行、`Config.luau` の Appearance 節の BoneIdoKasoku（型と値と注釈）、`KaradaService.luau` の注釈だけで、日本語を含む文字列を足していない（`KaradaService.luau` の warn と窓口の文と、`Config.luau` の文字列は、行番号だけがずれた）。刃が歩きを離した後や緊急回避の後に滑らなくなって体の止まる位置は変わるが、頭上の名札と「動揺」の札は前と同じく頭の骨に付いて体と一緒に動き、文・大きさ・出る場面の決まりは変わらないので、下の「出る場面が変わった文言」には足していない。
#47 #139 の `8cce92f`（刃の右手に、常に付けていた仮の手裏剣のモデルを付けない）は、`Characters.luau` の `bukiSouchaku`（型と説明と、刃の `false`）と、`Appearance.attachBuki` が `bukiSouchaku` が `false` のキャラクターには武器の ID を引かない書き換えと注釈だけで、日本語を含む文字列を足していない（`Characters.luau`・`Appearance.luau` の文字列は、行番号だけがずれた。表の出典の行は下の「出典の行のずれ」）。消えるのは右手の武器のモデル（文字の無い部品）だけで、出撃前の画面の武器の名前「手裏剣」（names.md の `Buki.Shuriken.Name`。`CharacterSection.luau` が `character.buki` から引く）と、刃の武器・武器種・技は変わらない。文は足されず、変わらず、消えず、出る場面も変わらないので、下の「出る場面が変わった文言」には足していない（見た目の前と後は `docs/shots/47` の画像）。
#183 #139 の `2bfc211` の `src/` は、`Appearance.luau` の `headPositionOf`・`headCFrameOf` の注釈の書き換え（行の数は同じ）だけで、文字列を足していない。2026-10-30 の Studio の観測（待機と攻撃の1段目・3段目で、`Bone.WorldPosition` と `TransformedWorldCFrame` の位置の差は最大 0.008）に合わせて、同じ commit で下の「出る場面が変わった文言」の名札のずらしの行も直した（上の `299d52c` の行の「休息の姿勢」は、`299d52c` の commit の説明の言い方である）。
#49 #139 の `f8b301a`（手裏剣セットの通常攻撃3段目の1枚投げを、半透明の板の仮エフェクトの代わりに、武器の手裏剣のモデルを写して判定の直線に沿って回しながら飛ばす）は、足した `ShurikenMitame.luau`（大きさの倍率・回る速さと、秒ごとの距離と角度）、`Vfx.luau` の `Vfx.mitame` と `shuriken`、`CombatService.luau` の `doHit` の分かれ道、`Config.luau` の判定の見た目 `Mitame`（型と、手裏剣セットの3段目の値）と注釈だけで、日本語を含む文字列を足していない（`CombatService.luau`・`Config.luau` の文字列は、行番号だけがずれた）。写すモデル（`ReplicatedStorage.Weapons.Shuriken`。`assets/weapons/Shuriken.model.json`）と写しの名前の `NageShuriken` は、画面に文字を出さない。命中の光と音と、5段目・チャージ攻撃・ジャンプ攻撃・奥義の仮エフェクトは変わらないので、下の「出る場面が変わった文言」には足していない。
`f4e1f4f` のテストの名前と期待する文（`KaradaIdo.spec.luau` と、`Config.spec.luau` の Appearance 節の値の確かめ）、`8cce92f` の `Characters.spec.luau`、`f8b301a` の `ShurikenMitame.spec.luau` と `Config.spec.luau` の3段目の値の確かめも、画面に出ない（`2bfc211` はテストを足していない）。
#49 #139 の `d09ed2e`（手裏剣セットの通常攻撃5段目の扇の3枚、チャージ攻撃 C5 の八方への3回、C6 の前への5本の3回の直線にも、3段目と同じ判定の見た目 `Shuriken` を付ける）は、`Config.luau` の手裏剣セットの5段目の3つ・C5 の8つ・C6 の直線の5つの判定の `Mitame = "Shuriken"` の16行と、5段目・C5・C6 の注釈の3行の書き換え、`Vfx.luau`・`CombatService.luau`・`ShurikenMitame.luau` の注釈だけで、日本語を含む文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた）。判定1つにつき1枚飛ぶ武器の手裏剣のモデルの写し（`NageShuriken`）は `f8b301a` の3段目と同じで、画面に文字を出さない。判定の時刻・形・長さ・速さ・ダメージ・反応と、斬る・蹴る判定、C6 の締めの球、ジャンプ攻撃・奥義の仮エフェクト、命中の光と音は変わらないので、下の「出る場面が変わった文言」には足していない。
#49 #139 の `6384acf`（手裏剣セットの1段目・3段目・5段目のモーションの区間の頭を詰め、判定の出る時刻に、右手が正面を斬る・手裏剣を離すコマが来るようにする）は、`Motions.luau` の取得元の型（`MeshySource`）に打つコマ `utsu` を足し、`meshy` に引数を足し、1段目・3段目・5段目の区間の頭（`from`）を 0.15・1・0.3 から 0.48・1.39・0.48 にして `utsu`（0.57・1.62・0.64）を書いた書き換えと注釈だけで、日本語を含む文字列を足していない（`Motions.luau` の文字列は、行番号だけがずれた）。流すモーションの区間だけが変わり（1段目を流用するガードカウンターも同じ区間を流す）、判定の時刻は変わらず、技の始まりと命中には前から文を添えていないので、下の「出る場面が変わった文言」には足していない。
#49 #139 の `f82e21f` の `src/` は、`Motions.luau` の1段目・3段目・5段目の注釈の1行（直す前の遅れの秒を、0.07〜0.09 から測り直した 0.06〜0.10 にした）の書き換え（行の数は同じ）だけで、文字列を足していない。同じ commit で足した `docs/jin-kogeki.md`（刃の手裏剣セットの通常攻撃とチャージ攻撃の12項目の一覧）は、画面に出ない。
`d09ed2e` の `ShurikenMitame.spec.luau` と `Config.spec.luau` の値の確かめと、`6384acf` の `Motions.spec.luau` のテストの名前と期待する文も、画面に出ない（`f82e21f` はテストを変えていない）。
#49 #139 の `27a388f`（キャラクターの行動の Attribute から、サーバーと同じタイムラインを攻撃の速さで伸び縮みさせて判定の時刻を返す）は、足した `KogekiYotei.luau`（`timelineOf`・`scaledOf`・`of`・`timesOf`）だけで、日本語を含む文字列を足していない。クライアントがモーションと見た目をサーバーの時間軸に合わせるための読み取りで、判定と画面の文は変わらないので、下の「出る場面が変わった文言」には足していない。
#49 #139 の `81164a0`（手裏剣セットの投げた手裏剣（3段目・5段目・C5・C6）を、サーバーで写して飛ばす代わりに、クライアントの `NageShurikenController` が行動の Attribute とサーバーの時間軸から、投げる時刻に体の位置と向きから飛ばす）は、足した `NageShurikenController.luau` とそれを始める `init.client.luau` の4行、`ShurikenMitame.luau` の予定の決め方（`nageOf`・`jotaiOf`・`yoteiOf`・`nagetaOf`）、サーバーの `Vfx.luau` の `shuriken` を描かずに仮エフェクトだけを止める書き換え、`CombatService.luau` の注釈だけで、日本語を含む文字列を足していない（`CombatService.luau` の文字列は、行番号だけがずれた）。手裏剣の様子の名前（`ShurikenMitame.jotaiOf` の `"Mada"`・`"Tobu"`・`"Owari"`）と、確かめる用の Attribute（`workspace.ShurikenMitame` の `Kaisu`・`Okurete`・`Yameta`・`Torikeshi`・`Owatte` の数と、手裏剣の `Nagete`・`Waza`・`Hajime`・`Hassha`・`Keika`・`Kyori`・`Okurete`・`Yaw`）は、画面に出ない。飛ぶのは前と同じ武器の手裏剣のモデルの写し（`NageShuriken`）で文字を出さず、判定・命中・時刻・形・速さは変わらないので、下の「出る場面が変わった文言」には足していない。
#49 #139 の `9fc42ab`（刃の手裏剣セットの通常攻撃1〜6段とチャージ攻撃 C1〜C6 の12項目に打つコマ `utsu` を書き、区間を判定の時刻で区切った折れ線で流し、打つコマのある技は重ねて移る秒を縮める）は、`Motions.luau` の取得元の型（`MeshySource`）の打つコマを数の並びにし、12項目の区間と打つコマを書き直し、折れ線の節（`Knot`・`segmentOf`・`segmentPiece`）と重ねて移る秒（`fadeOf`）を足した書き換えと、`MotionPlayer.luau` の節の時刻ごとの置き直し、`MotionController.luau` の判定の時刻と重ねて移る秒の渡し方と注釈だけで、日本語を含む文字列を足していない（`Motions.luau` の文字列は、行番号だけがずれた。12項目の行の日本語は、行の後ろの注釈）。判定の時刻・回数・入力の応答は変わらず、技の始まりと命中には前から文を添えていないので、下の「出る場面が変わった文言」には足していない。
#49 #139 の `102bafb`（打つコマの折れ線で流すモーションが、節の時刻に前の区切りの速さのまま1フレーム通り過ぎてから戻るのを、毎フレームのアニメーションの前に置き直して直す）は、`MotionPlayer.luau` の置き直しの書き換えと、`Motions.luau` に足した `segmentStep` と注釈だけで、文字列を足していない。
#49 #139 の `1d8f4a1`（手裏剣セットの斬る・蹴る技（1・2・4・6段目、C1〜C3）の半透明の板を、クライアントが技の手足の先に引く短い軌跡に替え、C4 の煙玉を判定の半径に広がる煙、C6 の締めの球を地面に広がる衝撃の輪にし、当てたと決まった体に攻撃元の側の短い火花を足す）は、足した `KisekiController.luau`（手足の `Attachment` と `Trail`）とそれを始める `init.client.luau` の3行、`Kiseki.luau`（技ごとの手足と出す間）、`Hibana.luau`（火花の数の上限と位置）、サーバーの `Vfx.luau` の `kemuri`・`shogeki`・`hibana`（どれも `Part`）、`CombatService.luau` の火花を出す分かれ道、`Config.luau` の判定の見た目の型（`"Kiseki"`・`"Kemuri"`・`"Shogeki"`）と判定の `Mitame` の10行と火花の節 `Hibana`（型と値）と注釈だけで、日本語を含む文字列を足していない（`Kiseki.luau` の技ごとの手足の部品の名前の7行は、文字列の一覧に増えたが、日本語は行の後ろの注釈。`CombatService.luau`・`Config.luau` の文字列は、行番号だけがずれた）。確かめる用の Attribute（軌跡の `Waza`・`Yotei`・`Shitta`・`Kaisu`・`Miokuri`・`Owari`・`Karada`、煙と衝撃の輪の `Radius`、火花の `Ate`）は、画面に出ない。軌跡・煙・衝撃の輪・火花は形と色だけで文字を出さず、判定の時刻・形・ダメージ・反応と、命中の光と音は変わらないので、下の「出る場面が変わった文言」には足していない。同じ commit で直した README は、画面に出ない。
#49 #139 の `de4b985` の `src/` は、`Config.luau` の判定の見た目の注釈の1行と、`Vfx.luau` の冒頭の注釈の書き換えだけで、文字列を足していない（`Config.luau` の行の数は同じ）。同じ commit で直した README と、`9781074`・`565ad16` で直した `docs/jin-kogeki.md` は、画面に出ない。
`27a388f` の `KogekiYotei.spec.luau`、`81164a0` の `ShurikenMitame.spec.luau`、`9fc42ab`・`102bafb` の `Motions.spec.luau`、`1d8f4a1` の `Kiseki.spec.luau`・`Hibana.spec.luau`・`Config.spec.luau`・`ShurikenMitame.spec.luau` のテストの名前と期待する文も、画面に出ない（`de4b985` はテストを変えていない）。
#13 #24 #25 の `85cb383`（顔グラフィックを NINJAMCP の公式原画1枚にそろえる土台）は、`KaoGraphic.luau` に公式原画の表（`genga`。NINJAMCP のキャラクター ID と Roblox のアセット ID）と、登録した公式原画を表情に関わらず返す `get` の分かれ道、置き場所の `gengaPathOf` と注釈を足しただけで、画面に出る文字列を足していない（文字列の一覧に増えた1行は、公式原画の型の注釈で `"#001"` を引用符で書いた行。NINJAMCP の ID（`"#001"` など）と画像の置き場所は画面に出ない）。同じ commit で足した5枚の `kao.png`（`assets/faces`）は、頭から胸の上までの絵と地の色だけで、文字は無い（5枚を開いて確かめた）。
#13 #24 の `19a92e3` は、その表のアセット ID の5つの数だけを書き、会話窓・戦闘中の台詞・出撃前の札・墨帯のカットインの顔は、表情に関わらず公式原画1枚になった。顔の枠を出すキャラクター（`KaoGraphic.get` が nil を返さない刃・酉花・石舟斎・金鬼・ハヤテ。旧の生成画像の表と同じ5人）と画像の大きさ（512×512）は同じで、台詞・話者の名前・墨帯の文と出る場面の決まりは同じである（`85cb383` で直した `docs/design.md`・`docs/story/iga-1.md`・`docs/story/roster.md` と、両方の commit で直した `assets/faces/prompt.md` は、画面に出ない）。
#138 の `26e757b` で足した窓口 `SetKankiShiken` の使い方・説明・返す文と誤りの文（`CombatService.luau`）と、足した `KankiKanri.luau` の print の文（`[Sound] Kanki クライアント …`。窓口の `LogSound` の間だけ）は、画面に出ないので対象外にした。歓声の素材の記録（`Kanki.SOZAI` の素材の名前 `Cheer-Crowd02-3(Short)`・配布元 `OtoLogic`・使用条件 `CC BY 4.0`・URL）は英字と URL だけで、画面に出ない（画面に出すのはクレジットの `Kanki.CREDIT` だけで、上の「拾った commit」と title-lobby.md の `Title.Credit`。「範囲」の表の素材の出典の記録は、日本語を含む `Sounds.luau`・`Bgm.luau` の4つのまま）。歓声の場面の名前（`Kanki.BAMEN` の `Uchitori`・`Seiatsu`・`Ryoho`）、鳴らした結果（`Narasu`・`Matome`・`Miyomikomi`）、確かめる用の Attribute（`KankiKanri` の `SaigoKanki`・`KankiKaisu`・`KankiMatomeKaisu`・`KankiMiyomikomiKaisu` と、`ReplicatedStorage.Shared.Kanki` の `ShikenId`）は、識別子と確かめる用の値で、画面に出ない。
同じ commit の `HokokuOto.luau`・`HokokuOtoKanri.luau`・`Sounds.luau`・`SoundPlayer.luau`・`Config.luau` の書き換え（良報に歓声の場面を添え、歓声を鳴らせたら法螺貝と専用の金属音の代わりにする。効果音の鳴らし始めの位置の `Sounds.hajimeOf` と `Config.luau` の Sound 節の Hajime、歓声の Kanki 節）は音だけで、右上の上忍の軍団の知らせ（hud.md の `GundanNotice.*`）と拠点制圧の知らせ（hud.md の `SeiatsuNotice.*`）の文と出る場面の決まりは同じである（同じ commit で直した README のクレジットの表と手順は、画面に出ない）。
#138 の `dd7f3c8`（ダウンしてだいぶ後に音が鳴るのを直す）は、`Config.luau` の Sound 節の Hajime に Down の 0.78 秒を入れた値と注釈だけで、日本語を含む文字列を足していない（音の鳴らし始めだけで、ダウンに添える文は前から無い）。
#138 の `e0bc177`（本人が Roblox に登録した歓声の素材のアセット ID を `Config.luau` の Kanki 節の Id に入れ、場面ごとの音量を 0.5 にそろえた）は、Id と音量の値と注釈（`Config.luau`・`Kanki.luau`）だけで、日本語を含む文字列を足していない（同じ commit で直した README のクレジットの表と手順は、画面に出ない）。歓声を使うようになったので、`26e757b` で足したタイトル画面のクレジット（title-lobby.md の `Title.Credit`）が、入室したときのタイトル画面にいつも出るようになった（下の「出る場面が変わった文言」）。右上の知らせと拠点制圧の知らせの文と出る場面は同じで、良報と敵将の撃破の音だけが歓声に替わった（hud.md の「上忍の一時退避と再出撃の知らせ」に書き足した）。
#99 の `2854c3a`（通常の上忍と首領が、プレイヤーの通常攻撃で短くのけぞって型をやめ、殴り続けたら一定の合計で踏ん張って反撃できるようにする）で直した窓口 `DumpJoninKotai`・`DumpEnemies` の説明（のけぞりの窓 `hirumi` と型が耐える残り `taeru`。`JoninKotaiService.luau`・`EnemyService.luau`）は、画面に出ないので対象外にした。足した `Hirumi.luau`（決め方の `Hirumu`・`Taisei`・`Taeru` は識別子）、`Hanno.luau` ののけぞりの窓の扱いと窓口へ渡す記録、`JoninKotaiService.luau`・`EnemyService.luau` の窓の渡し方、`Config.luau` の Hirumi 節と型（`Kata` 節の `Taeru`）と消した `JoninFlinchScale`、`Vfx.luau`・`Oshimodoshi.luau` の注釈は、日本語を含む文字列を足していない。のけぞりと踏ん張り（鬼神化と同じ足元の輪と火花の `Part`）は体の動きと見た目だけで、上忍と首領の頭上の名札（names.md の `Senjo.*`）とミニマップの詳細の文と出る場面の決まりは同じである（同じ commit で直した README と `docs/design.md` は、画面に出ない）。
#99 の `4bf0495`（下忍と窓口で出した上忍が、攻撃を受けた反応を始めたら、斬る瞬間を待っている斬りをやめる）は、`EnemyService.luau` の斬りを外す処理（`yameKiri`）と、確かめる用の記録の中断の数え方（`Chudan`）と注釈だけで、日本語を含む文字列を足していない（同じ commit で直した README は、画面に出ない）。
#99 の `bece188`（踏ん張る間に吹き飛ぶか打ち上げられたら、倒れていた間は踏ん張る間を減らさない）は、`Hirumi.luau` の `taoreta`・`aketa` の書き換えと `Hanno.luau` のつなぎと注釈だけで、日本語を含む文字列を足していない（同じ commit で直した README と `docs/design.md` は、画面に出ない）。
#49 #139 の `9f826d0`（手足を動かすモーションの無い体（R15 の体の手裏剣セット。酉花など）の斬る・蹴る技に、サーバーが今までどおり仮の板を出し、クライアントは軌跡を引かない）は、`Kiseki.luau` の `ugokuOf`、`CombatService.luau` の `kisekiKariOf` と仮エフェクトの分かれ道、`KisekiController.luau` の判断と確かめる用の Attribute（workspace の Folder `Kiseki` の `Kari`・`KariWaza`）、`Vfx.luau`・`Config.luau` の注釈だけで、日本語を含む文字列を足していない（`CombatService.luau` の文字列は、行番号だけがずれた）。仮の板は `Part` だけで、文字を出さない（同じ commit で直した README と `docs/jin-kogeki.md` は、画面に出ない）。
#49 #139 の `6ccf2d4`（刃の斬る・蹴る技に、手足の先の短い光と、判定の届く所まで広がる薄い振り抜きの弧を足す）は、足した `Furinuki.luau`（弧の形と予定。面の `Yoko`・`Tate` と出し方の `Harai`・`Tsuki` は識別子）、`KisekiController.luau` の光（`Part`）と弧（`Part`・`Attachment`・`Beam`）と確かめる用の Attribute（光の `Aura<手足>` と弧の `Furinuki` の `Waza`・`Hit`・`Men` など、workspace の Folder `Kiseki` の `Ko`・`KoMiokuri`・`KoTorikeshi` など）、`Config.luau` の Furinuki 節の型と値と注釈、`Kiseki.luau` の注釈だけで、日本語を含む文字列を足していない（同じ commit で直した README と `docs/jin-kogeki.md` は、画面に出ない）。
`85cb383` の `KaoGraphic.spec.luau`、`26e757b` の `Kanki.spec.luau`・`Title.spec.luau`・`HokokuOto.spec.luau`・`Sounds.spec.luau`・`Config.spec.luau`（`e0bc177` で `Kanki.spec.luau`・`Title.spec.luau`・`Config.spec.luau` を登録した後の値に直した。`Title.spec.luau` の期待する文はクレジットの文と同じ）、`dd7f3c8` の `Config.spec.luau`、`2854c3a` の `Hirumi.spec.luau`・`Config.spec.luau`・`Trajectory.spec.luau`、`9f826d0` の `Kiseki.spec.luau`、`6ccf2d4` の `Furinuki.spec.luau`・`Config.spec.luau`、`bece188` の `Hirumi.spec.luau` のテストの名前と期待する文も、画面に出ない（`19a92e3`・`4bf0495` はテストを変えていない）。
#86 の `4144d53`（拠点の範囲の軍の色の板を、厚み 1・透明度 0.6 の光る層から、厚み 0.1・目印の下の面から 0.05 浮かせ・透明度 0.85 の薄い板にする）は、`KyotenService.luau` の板の値（`MARKER_THICKNESS`・`MARKER_UKI`・`MARKER_TRANSPARENCY`）と注釈だけで、日本語を含む文字列を足していない（`KyotenService.luau` の文字列は、行番号だけがずれた）。板は文字の無い `Part` で、板を出しているかを書くフォルダの Attribute（`Ban`）と、板を出している間だけ拠点の名札と固定札を出す決まりは同じである（同じ commit で直した README は、画面に出ない）。
#49 #139 の `ac4ff88`（刃の命中の火花・締めの一閃・C4 の煙玉・C6 の締めの衝撃・投げた手裏剣の残光に派手な版を足す）は、足した `HibanaHade.luau`（締めの判定の決め方と、一閃・輪・煙を判定の形の中に収める計算。形の `"Box"`・`"Line"` は識別子）、サーバーの `Vfx.luau` の火花・一閃・煙の芯と筋・衝撃の輪と一閃（どれも `Part`）と確かめる用の記録（workspace の Folder `KogekiMitame` の Attribute）、`CombatService.luau` の締めの判定と火花へ渡す判定、クライアントの `NageShurikenController.luau` の残光（`Part`・`Attachment`・`Beam`）と確かめる用の Attribute（`Zanko`・`ZankoShime`）、`Config.luau` の HibanaHade 節の型と値と注釈だけで、日本語を含む文字列を足していない（`CombatService.luau`・`Config.luau` の文字列は、行番号だけがずれた）。記録の Folder に書く技の名前（`CombatService.luau` の `label`）は、行動の名前と段の英字で、確かめる用の値である。
#49 #139 の `b89cf9c`（刃の斬る・蹴る技の振り抜きの弧・手元の光・手足の軌跡に派手な見た目を足し、workspace の Attribute `KisekiHade` で今までの見た目と切り替える）は、`Furinuki.luau` の派手な見た目の弧の決め方（`hadeOf`・`obiOf` と、層の `"Kasa"`・`"Shin"` は識別子）、`KisekiController.luau` の2層の弧（`Attachment`・`Beam`）と手元の光と軌跡の値と確かめる用の Attribute（Folder `Kiseki` の `Hade`・`KoHade`・`KoShime`・`Obi`・`ObiSaidai`、弧の Folder の `Hade`・`Shime`・`Haba`・`Shin`・`Obi`・`Mawashi`・`Taoshi`、軌跡の `Mitame`）、`Config.luau` の Furinuki 節の型と派手な見た目の値と注釈だけで、画面に出る文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた）。同じ commit で足した窓口 `SetKisekiHade` の使い方・説明・返す文と誤りの文（`DebugCommand.luau` の4行。返す文の「派手な見た目」「今までの見た目」を含む）は、画面に出ないので対象外にした（同じ commit で直した README は、画面に出ない）。
`ac4ff88` の `HibanaHade.spec.luau`・`Config.spec.luau`、`b89cf9c` の `Furinuki.spec.luau`・`Config.spec.luau` のテストの名前と期待する文も、画面に出ない（`4144d53` はテストを変えていない）。`bbe2c01` で直した README と `docs/design.md`、`8e87a00` で直した `docs/jin-kogeki.md` と足した `docs/shots/49`・`docs/shots/86` の画像も、ゲームの画面の文を変えていない。
#182 #138 の `e201512`（撃破数の節目（100・500・1000 ごと）の音を、#138 で登録済みの OtoLogic の短い歓声に替える）は、`Kanki.luau` の場面 `Fushime` と止めるかの決め方（`tomeruKa`）、`GekihaEnshutsu.luau` の節目の歓声の場面（`KANKI_BAMEN`・`kankiOf`）、`GekihaHyoji.luau` の節目の音を歓声に頼む所（`narasu`）と、戦闘の外に出たときに節目の歓声を止める1行と素材を先に読み込む1行、`KankiKanri.luau` の1つの場面の歓声だけを止める `tomeru` と確かめる用の Attribute（`KankiTomeKaisu` と、`SaigoKanki` の行の `Tome`）、`Config.luau` の Kanki 節の Fushime の値と注釈だけで、日本語を含む文字列を足していない（`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Kanki.luau`・`KankiKanri.luau` の文字列は、行番号だけがずれた）。音だけで、節目の墨帯の大見出しと連続撃破の札・並びの枠に出す節目の文（hud.md の `Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`）と、文を出す場面の決まりは同じである（hud.md の「撃破の表示」に書き足した）。素材は前からの1つ（`Kanki.SOZAI`。アセット ID は同じ）で、タイトル画面のクレジット（title-lobby.md の `Title.Credit`）の文と、素材の Id を入れている間だけ出す決まりも同じである（同じ commit で直した README の歓声の項とクレジットの表と、`docs/design.md` の節目の項は、画面に出ない）。
#56 #49 #139 の `5aa1882`（刃のガードカウンターの見た目を、扇の仮の板と短い斬撃から、受けの集中光・金の太い返しの弧・締めの火花にする）は、`KisekiController.luau` の受けの集中光（Neon の玉の `Part` の `UkeKasa`・`UkeShin`）と、返しの弧・手元の光・手足の軌跡の色と、確かめる用の Attribute（Folder `Kiseki` の `KoKaeshi`・`Uke`・`UkeWaza`・`UkeDashita`、弧の Folder の `Kaeshi`）、`Furinuki.luau` の返しの役目と受けの集中光の決め方（`yakuOf`・`ukeOf`）、`Kiseki.luau` の手足の表のガードカウンターの行、`HibanaHade.luau` の締めの技の引き方、`GuardCounter.luau` の表で引く段の番号（`STEP`・`stepOf`）、`CombatService.luau` の注釈、`Config.luau` の GuardCounter 節の判定の見た目（`Mitame = "Kiseki"`）と Furinuki 節の Uke・Kaeshi・Waza の GuardCounter と HibanaHade 節の ShimeWaza の型と値と注釈だけで、画面に出る文字列を足していない（`Kiseki.luau` の手足の表の1行は文字列の一覧に増えたが、日本語は行の後ろの注釈。`CombatService.luau`・`Kiseki.luau`・`Config.luau` の文字列は、行番号だけがずれた）。確かめる用の `UkeWaza` に書く「{体の名前} {技}」は、体の Model の名前と行動の英字で、画面に出ない。受けの集中光・返しの弧・締めの火花は形と色だけで文字を出さず、ガードカウンターの判定・威力・受付の窓と、手足を動かすモーションの無い体（酉花・石舟斎・金鬼の R15 の体）の扇の仮の板と短い斬撃は同じである。
#56 #139 #49 の `0eb1a34`（ガードカウンターの専用のモーションを手裏剣セットに入れる）は、`Motions.luau` の武器種のモーションの型と項目の並び（`BUKISHU_ITEMS`）に `GuardCounter` を足し、手裏剣セットの取得元（id200 の4発目の区間と打つコマ）と、ガードカウンターを専用の項目で引く `itemOf` の書き換えと、`MotionController.luau` の注釈だけで、日本語を含む文字列を足していない（`Motions.luau` の文字列は、行番号だけがずれた）。項目の名前（`"GuardCounter"`）は識別子で、画面に出ない。
#56 の `c07f555`（返しの弧と受けの集中光を、専用のモーションの右の拳を前へ突き出す動きに合わせる）は、`Config.luau` の Furinuki 節の Uke の前と高さの値と、Waza の GuardCounter の弧の出し方（`Harai` から `Tsuki`）と角度の値と注釈、`Kiseki.luau` の手足の表の注釈の1つだけで、文字列を足していない（`Kiseki.luau` の手足の表の1行は、文字列の一覧で行の後ろの注釈の日本語だけが変わった。`Config.luau` の文字列は、行番号だけがずれた）。
`e201512` の `GekihaEnshutsu.spec.luau`・`Kanki.spec.luau`・`Config.spec.luau`、`5aa1882` の `Furinuki.spec.luau`・`HibanaHade.spec.luau`・`Kiseki.spec.luau`・`Config.spec.luau`、`0eb1a34` の `Motions.spec.luau`、`c07f555` の `Furinuki.spec.luau`・`Config.spec.luau` のテストの名前と期待する文も、画面に出ない。`d984bc2` で直した `docs/i18n`、`5172f7e`・`85f10e6`・`4b01f27` で直した `docs/jin-kogeki.md` と `4b01f27` で足した `docs/shots/49` の画像も、ゲームの画面の文を変えていない。
#56 #49 の `0cbe8cd` と #56 の `aeb3ee0`（刃のガードカウンターの受けの集中光を、後ろのカメラから刃の頭に隠れない高さと大きさにし、消えるまでを延ばす）は、`Config.luau` の Furinuki 節の Uke の値と注釈だけで、文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた）。受けの集中光は Neon の玉の `Part` で、文字を出さない。
#139 の `ac2f61d`（刃の骨の体が生きたままダウンしたときに、寝姿の胴と頭が地面に埋まるのを直す）は、足した `KaradaDown.luau`（直す行動の `Down`・`GetUp` と、寝ている度合い・寄せ方・持ち上げと角度の計算）と `KaradaDownController.luau`（各クライアントが、プレイヤー全員の骨の体の腰の骨の `CFrame` を、生きたままのダウンと起き上がりの間だけ直す。確かめる用の Attribute は ModuleScript の `Omomi`・`Mochiage`・`Okoshi`・`OmomiSaidai`）、それを始める `init.client.luau` の require と呼び出しと注釈、`Config.luau` の Appearance 節の BoneDownMochiage・BoneDownOkoshi・BoneDownNeru・BoneDownOkiru・BoneDownYure（型と値と注釈）だけで、日本語を含む文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた）。骨の姿だけを変え、部品を作らない。頭の骨に付けた刃の頭上の名札（names.md の `Character.*.Name`）と大喝の「動揺」の札（hud.md の `Senjo.Doyo`）は、ダウンと起き上がりの間だけ頭の骨と一緒に各自の画面で少し上へ動くが（コードから読んだことで、画面では確かめていない）、文・大きさ・出る場面の決まりは変わらないので、下の「出る場面が変わった文言」には足していない（体力 0 の体は直さないので、倒れた刃の名札は `3a5b69e` の行のまま）。同じ commit で直した README と足した `docs/shots/139` の画像は、画面に出ない。
#49 #139 の `81b26d5`（C4 の煙玉と締めの火花の、刃の体を覆う不透明な芯と煙の密度を抑え、workspace の Attribute `KemuriChosei` で前の版と切り替える）は、`HibanaHade.luau` の切り替えと値の選び方（`choseiOf`・`kemuriDefOf`・`hibanaOf` と、玉の縁を刃の体の周りに入れない `kemuriOf` の書き換え。Attribute の名前の `KemuriChosei` は識別子）、サーバーの `Vfx.luau` の煙の玉・芯と C4 の締めの火花の値と出し方と確かめる用の Attribute（煙の Model の `Chosei`、火花の Model の `Shin`、記録の Folder `KogekiMitame` の `KemuriChosei`）、`CombatService.luau` の火花へ渡す判定の見た目（`mitame`）、`Config.luau` の HibanaHade 節の型と値と注釈（前の版の `KemuriKyu`）だけで、画面に出る文字列を足していない（`CombatService.luau`・`Config.luau` の文字列は、行番号だけがずれた）。同じ commit で足した窓口 `SetKemuriChosei` の使い方・説明・返す文と誤りの文（`DebugCommand.luau` の5行。返す文の「重なりを抑えた版」「抑える前の版」を含む）は、画面に出ないので対象外にした（`DebugCommand.luau` のほかの文字列は、行番号だけがずれた。同じ commit で直した README と `docs/jin-kogeki.md` は、画面に出ない）。
#56 #49 の `521d68e`（刀セット（石舟斎・金鬼）の技に手足を動かすモーションが入ったときに、ガードカウンターと斬る技の仮の板も軌跡も出なくなるのを直す）は、`Kiseki.luau` の `ugokuOf` が、軌跡を引く手足が表（`TEASHI`）に無い技で false を返す書き換えと注釈だけで、文字列を足していない。仮の板（`Part`）を出すか軌跡（`Trail`）を引くかの分かれ道で、文字を出さない（今は刀セットの ID がどれも 0 なので、普通のプレイの見た目は変わらない）。
`0cbe8cd`・`aeb3ee0` の `Config.spec.luau`、`ac2f61d` の `KaradaDown.spec.luau`・`Config.spec.luau`、`81b26d5` の `HibanaHade.spec.luau`・`Config.spec.luau`、`521d68e` の `Kiseki.spec.luau` のテストの名前と期待する文も、画面に出ない。`ea57f33` で直した README と `docs/jin-kogeki.md` と足した `docs/shots/49`・`docs/shots/56` の画像、`5a8585e` で直した `docs/jin-kogeki.md` と足した `docs/shots/49` の画像も、ゲームの画面の文を変えていない。
#56 の `c262d73`（スマホとタブレットでガードを始めたときに、カメラがキャラクターの正面へ回らないのを直す）は、`GuardCamera.luau` の標準のカメラが Follow の動かし方かを読む `isFollow`（設定の型 `Settei` と、比べる Enum の名前の `Default`・`Follow`・`Classic`・`UserChoice` は識別子）と、`GuardCameraController.luau` の、回している間だけ `CameraType` を Track にして Custom に戻す処理と注釈だけで、日本語を含む文字列を足していない（`GuardCameraController.luau` の warn の文は、行番号だけがずれた）。カメラの向きだけを変え、部品を作らない。同じ commit で足した窓口 `SetCameraMode` の使い方・説明・返す文と誤りの文（`ActionService.luau` の4行）は、画面に出ないので対象外にした（`ActionService.luau` のほかの文字列は、行番号だけがずれた。同じ commit で直した README は、画面に出ない）。
#119 の `3d84eac`（タブレットでもミニマップの下の武将の詳細の2段を出さず、左上の秘計の枚を小さくする）は、`SmallScreen.luau` のタブレットの判断（`isTablet`・`TABLET_ATTRIBUTE`）、`TouchLayout.luau` の小さい枚の判断と並べ方と詳細を置かない配置（`hikeiChiisaiOf` と、`compute`・`pcButaiShosaiOf`・`sameHaichi` の tablet と、枚どうしの重なりの誤差）、`HikeiMai.luau` の枚の中の並び（`touchNakamiOf` と、`TouchControlsController.luau` から移した名前の欄の上端と高さを含む名前の欄と文字の大きさの定数）、`GekihaEnshutsu.luau` の連続撃破の札が避ける秘計の知らせの並び、`Ui.luau` の `isTablet`・`setTablet`、`TouchControlsController.luau`・`MinimapController.luau` の判断の受け渡しと枚と詳細の置き方、`Config.luau` の TouchControls 節の TabletHikeiWidth・TabletHikeiHeight と SmallScreen 節の注釈だけで、日本語を含む文字列を足していない（`TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`Config.luau` の文字列は、行番号だけがずれた）。確認用の Attribute（Player の `Tablet` の `On`・`Off`・`Auto`、`PlayerGui.TouchControls` の `Sumaho`・`Tablet`・`HikeiChiisai`、`PlayerGui.Minimap.Shosai` の `Tablet`）は画面に出ない。同じ commit で足した窓口 `SetTablet` の使い方・説明・返す文と誤りの文（`ActionService.luau` の8行。説明は5行の連結）は、画面に出ないので対象外にした（同じ commit で直した README は、画面に出ない）。詳細の2段と固定札の出る場面と、タッチの秘計の枚の名前と「済」の文字の大きさと欄が替わるので、下の「出る場面が変わった文言」と上の「はみ出しの推定と対処案」に書いた。
`c262d73` の `GuardCamera.spec.luau`、`3d84eac` の `SmallScreen.spec.luau`・`TouchLayout.spec.luau`・`HikeiMai.spec.luau`・`Config.spec.luau` のテストの名前と期待する文も、画面に出ない。`66781e2` で直した `docs/i18n` も、ゲームの画面の文を変えていない。
#56 の `31d8c0e`（ガードの向き合わせの古い注釈を直す）は `GuardCameraController.luau` の注釈と `GuardCamera.spec.luau` だけ、#119 の `d070362` は `TouchLayout.hikeiChiisaiOf` の注釈の境目を 88/140 ≈ 0.629 に直しただけで、文字列を足していない。
#119 の `f07b25e`（キーボードをつないだタブレットも、詳細の2段を出さず、左上の秘計の枚を小さくするタブレットとみなす。#119 の PM判断 2026-10-31 17:45）は、`TouchControls.luau` のタブレットの判断に使うタッチの端末（`tabletKonkyoOf`・`isTabletDevice`。根拠は、窓口の `SetTouchControls` の On、キーボードの無いタッチの端末、この遊びの間にキーボードの無いタッチの端末だった（`dattaOf`）、Roblox が画面の物理的な大きさ（`GuiService.ViewportDisplaySize`）を Small と分類したタッチの端末の4つ）と端末の模擬（`GIJI_ATTRIBUTE`・`parseGiji`・`withGiji`）、`TouchControlsController.luau` の端末の様子の読み取り（`displaySizeName`・`deviceOf`）と判断の受け渡しと変化の通知、`ActionService.luau` の窓口と注釈だけで、画面に出る文字列を足していない（`TouchControlsController.luau`・`ActionService.luau` の文字列は、行番号だけがずれた）。`SmallScreen.isTablet`・`TouchLayout.luau`・`MinimapController.luau`・`HikeiMai.luau` は変えていないので、タブレットの形・大きさ・文字の大きさは `3d84eac` と同じで、タブレットとみなす端末だけが増えた（下の「出る場面が変わった文言」）。確認用の Attribute（Player の `DeviceGiji`、`PlayerGui.TouchControls` の `TabletKonkyo`・`DisplaySize`）は画面に出ない。同じ commit で足した窓口 `SetDeviceGiji` の使い方・説明・返す文と誤りの文（`ActionService.luau` の8行）と、文字列の一覧に入る `TouchControls.luau` の `parseGiji` の注釈の1行は、画面に出ないので対象外にした（同じ commit で直した README は、画面に出ない）。
#119 の `2eb322a`（窓口 `SetDeviceGiji` の模擬を off にしたときに、実機のキーボードをつなぐ前の記録を消さない）は、`TouchControlsController.luau` の記録を実機と模擬（`gijiDatta`）に分けた処理と注釈、`SmallScreen.luau` の注釈、`ActionService.luau` の `SetTablet` の説明の3行（Studio で `SetDeviceGiji` の模擬の間もタッチの端末とみなすことを足した）だけで、画面に出る文字列を足していない（`TouchControlsController.luau` の文字列は、行番号だけがずれた）。模擬を使わない実機とテストプレイでは、タブレットの判断は `f07b25e` と同じである。#119 の `c6d4984` は `TouchControls.luau` の注釈の2行（タッチの画面の PC の ViewportDisplaySize の言い方）と、README と `docs/shots/119` の画像だけである。
#139 の `87f7b88`（刃の骨の体が倒れた直後に約2浮くのと、止まった寝姿の胴と脚が地面に沈むのを直す。#139 の PM判断 2026-10-31 13:45）は、`KaradaDown.luau` の倒れた体も直す判断（`taishoka`）と持ち上げの計算（`shiboMochiageOf`）、サーバーの `KaradaService.luau` の倒れたときの Weld の持ち上げを HumanoidRootPart の下り幅だけにする処理、クライアントの `KaradaDownController.luau` の、倒れた体の Weld の持ち上げを各自の画面で掛け直し、腰の骨の持ち上げと頭の側の起こしを倒れた体にも掛ける処理と注釈だけで、日本語を含む文字列を足していない（`KaradaService.luau` の warn と窓口の文は、行番号だけがずれた）。骨の姿と体の高さだけを変え、部品を作らない。頭の骨に付けた倒れた刃の名札の高さが変わることは、下の「出る場面が変わった文言」の倒れた刃の頭上の名札の行に書き足した（上の `ac2f61d` の段落の「体力 0 の体は直さない」は、`87f7b88` から体力 0 の体も直す）。同じ commit で直した README と足した `docs/shots/139` の画像は、画面に出ない。
`f07b25e` の `TouchControls.spec.luau`、`ec9b159` の `GekihaEnshutsu.spec.luau`、`84298c1` の `GuardCounter.spec.luau`、`87f7b88` の `KaradaDown.spec.luau`、`31d8c0e` の `GuardCamera.spec.luau` のテストの名前と期待する文も、画面に出ない。`e4d747d`・`7a22c70` で直した `docs/i18n` と、`23a7286` で直した `AGENTS.md`・`docs/pm-policy.md` も、ゲームの画面の文を変えていない。
#179 の `5fb338c`（窓口 `SetSoloShibo` の出撃中の返事を「今の出撃は…のまま」にする。#179 の PM判断 2026-11-01）は、`SaishutsugekiService.luau` の窓口 `SetSoloShibo` の返す文と、それに添える今の出撃の決まりの文（`soloShiboStatusText`。「今は出撃していない」「今の出撃は倒れたら敗北のまま」「今の出撃は兵力と再出撃のまま」。前は「出撃していない」と「今の出撃: 効いている」「今の出撃: 効いていない」）と注釈だけで、画面に出ないので対象外にした（`SaishutsugekiService.luau` のほかの文字列は、行番号だけがずれた。同じ commit で直した README は、画面に出ない）。ソロの初回死亡敗北の切り替えと、出撃前の画面の出撃の帯の知らせ（selection.md の `Selection.Shutsugeki.SoloShibo`）とリザルトの理由「力尽きた」（result.md の `Result.Reason.SoloShibo`）の出る場面の決まりは同じである。
#144 の `9b09189`（ロビーへ戻るときとリトライで奥義ゲージを初めの値に戻す）は、`PlayerService.luau` の `resetOugi`（奥義ゲージを入室したときと同じ `OugiGauge.initial` にする）と、`StageService.luau` の `returnToLobby`・`retry` で全員の奥義ゲージを戻す行と注釈だけで、日本語を含む文字列を足していない（`PlayerService.luau`・`StageService.luau` の文字列は、行番号だけがずれた）。戻すのは Player の Attribute の `OugiStock`・`OugiGauge` の値（本数は `Config.luau` の Ougi 節の InitialStock の 1）で、大きい画面ではロビーでも出す左下の枠のストックの丸とゲージが、前の戦闘の本数でなく初めの値で出る（タッチの奥義のボタンの本数の数も同じ値を読む。数は訳さない）。左下の枠の見出し「奥義」（hud.md の `Hud.OugiLabel`）の文と出る場面は同じである（同じ commit で直した README は、画面に出ない）。
#139 の `7ae50a2`（描いていない間に倒れた骨の体が、描き始めに HipHeight 沈むのを直す）は、クライアントの `KaradaDownController.luau` の、倒れたのを初めて見たときの HumanoidRootPart の高さを覚える処理を `oboeru` に分け、描いていない間（窓の最小化・画面のロックで PreRender が止まる）も Heartbeat で覚える処理と注釈だけで、日本語を含む文字列を足していない。骨の体の Weld の持ち上げの値だけを変え、部品を作らない。描いていない間に倒れた刃の頭上の名札の高さが変わることは、下の「出る場面が変わった文言」の倒れた刃の頭上の名札の行に書き足した。
#86 の `c333fbd`（拠点の色の板を範囲の地面の一番高い面から浮かせ、伊賀1の広場の板と重ねない。#86 の PM判断 2026-11-01 08:46）と `22a00a7`（見た目だけの床も上面で読み、厚み 0.05・浮かせ 0.02 にする）は、`KyotenService.luau` の板の値（`MARKER_THICKNESS`・`MARKER_UKI`）と、板を敷く高さを決める地面の面の探し方（`MARKER_SAGASU_KANKAKU`・`MARKER_SAGASU_HABA`・`jimenTakasaOf`）と確かめる用の板の Attribute（`Jimen`）と注釈、`Kyoten.luau` の `banShitaOf` だけで、日本語を含む文字列を足していない（`KyotenService.luau` の文字列は、行番号だけがずれた）。板は文字の無い `Part` で、拠点の名札は板と別の、自分の画面にだけある見えないパーツ（`LabelSentakuController.luau` の `newKyotenLabel`）に付くので、名札の高さは変わらない。板を出しているかを書くフォルダの Attribute（`Ban`）と、板を出している間だけ拠点の名札と固定札を出す決まりも同じである（同じ commit で直した README と、`22a00a7` で足した `docs/shots/86` の画像は、画面に出ない）。
#49 の `9c26ecf`（派手な版の命中の線を、光だけ（既定）・飛び散る火花・今までの筋で切り替える。#49 の PM判断 2026-11-01 08:58）は、`HibanaHade.luau` の版の決め方（`KATA_ATTRIBUTE`・`KATA`・`KATA_KITEI`・`kataOf`・`akusentoOf`・`kataHibanaOf`・`tobichiriKeyOf`・`tobichiriMukiOf`・`tobichiriOf`。版の `"Suji"`・`"Hikari"`・`"Tobichiri"` と種類の `"Tsujo"`・`"Shime"`・`"Akusento"` は識別子）、サーバーの `Vfx.luau` の版ごとの火花・C4 の煙玉・C6 の締めの衝撃の出し分けと、飛び散る火花の種類・位置・向きを書く Attribute（火花と煙玉の Model の `Tobichiri`・`Ichi`・`Muki`・`Kata`・`Akusento`）と確かめる用の記録（workspace の Folder `KogekiMitame` の `Kata`・`Akusento`・`Tobichiri`）、足したクライアントの `HibanaController.luau` の飛び散る火花（`Attachment`・`Beam`）と確かめる用の Attribute（workspace の Folder `HibanaTobichiri` の `Kaisu`・`Hon`・`Shurui`）、`init.client.luau` の始める行と注釈、`Config.luau` の HibanaHade 節の型と値と注釈（`HikariDef`・`TobichiriDef`）だけで、画面に出る文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた）。火花・芯・暈は形と色だけで、文字を出さない。同じ commit で足した窓口 `SetHibanaKata` の使い方・説明・返す文と誤りの文（`DebugCommand.luau` の7行。返す文の「今までの筋と一閃」「光だけ」「光と飛び散る火花」を含む）は、画面に出ないので対象外にした。#49 の `2678865`（飛び散る火花を攻撃元の側へ跳ね返し、幅を約2倍にする）は、`Config.luau` の `TobichiriDef` の Kijun と飛び散る火花の値と注釈、`HibanaController.luau` の向きの1行と注釈だけで、文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた。同じ commit で直した README と足した `docs/shots/49` の画像は、画面に出ない）。
#49 の `d3d914f`（命中の棒の線を消し、光と波紋の1つの表現にする。版の切り替えはやめる。#49 の PM判断 2026-11-01 09:40）は、`HibanaHade.luau` の命中の光の選び方（`hibanaOf` に締めの判定の最初の1体かを渡し、ほかの体は `ShimeKo`）と波紋の種類と広がり方（`hamonKeyOf`・`hamonOf`）と、版の決め方（`KATA_ATTRIBUTE`・`kataOf`・`kataHibanaOf` など）と筋・一閃・飛び散る火花の計算（`mukiOf`・`sujiOf`・`senOf`・`issenOf`・`tobichiriOf`・`tobichiriMukiOf`）を消したこと、サーバーの `Vfx.luau` の命中の筋と一閃・C4 の芯から散る筋・C6 の一閃を消し、光と煙玉の Model に波紋の種類と位置を書く Attribute（`Hamon`・`Ichi`）、クライアントの `HibanaController.luau` の波紋の輪（`Attachment` に付けた `BillboardGui` の中の、`UICorner` で丸めた `Frame` の `UIStroke`）と確かめる用の Attribute（workspace の Folder `HibanaHamon` の `Kaisu`・`Shurui`）、`init.client.luau` の注釈、`Config.luau` の HibanaHade 節の型と値と注釈（`HamonDef`・`ShimeKo`・`Hamon`）だけで、画面に出る文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた）。波紋の `BillboardGui` は輪の縁だけで、文字を持たない。`9c26ecf` で足した窓口 `SetHibanaKata`（`DebugCommand.luau` の7行）は消え、`DebugCommand.luau` は `c6d4984` と同じに戻った（窓口の文なので画面に出ない。同じ commit で直した README と足した `docs/shots/49` の画像も、画面に出ない）。
#49 の `48dd1c4`（命中の波紋の出始めに輪の中を一瞬光らせる）は、`HibanaHade.luau` の `hamonOf` が輪の中の透明度も返す書き換え、`HibanaController.luau` の輪の中（丸い `Frame` の背景）の色と透明度、`Config.luau` の `HamonDef` の Naka・NakaNokori の型と値と注釈だけで、文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた。同じ commit で足した `docs/shots/49` の画像は、画面に出ない）。輪の中は色の付いた背景だけで、文字を持たない。
`9c26ecf`・`2678865`・`d3d914f`・`48dd1c4` の `HibanaHade.spec.luau`・`Config.spec.luau`、`c333fbd` の `Kyoten.spec.luau` のテストの名前と期待する文も、画面に出ない（`5fb338c`・`9b09189`・`7ae50a2`・`22a00a7` はテストを変えていない）。`3552d36` で直した `docs/i18n` も、ゲームの画面の文を変えていない。
#49 の `c834c8f`（締めの強い当たりを同じ技の1回の締めで1つにまとめる。C5 の8方向）は、サーバーの `Vfx.luau` の判定の表（`Hantei`）に足した締めの組（`kumi`）と、組ごとに強い当たりを出したかを覚える処理（`akusentoKumi`・`AKUSENTO_NOKORI`・`akusentoZumiOf`・`akusentoOboeru`）と注釈、`CombatService.luau` の締めの判定に組の鍵（プレイヤーの UserId・行動を始めた時刻・技をつないだ文字列）を付ける行と注釈だけで、日本語を含む文字列を足していない（`CombatService.luau` の文字列は、行番号だけがずれた）。C5 の3回目の8方向のような、同じ時刻の判定がいくつもある締めでも、大きな芯と金の暈・金の大きな波紋（`Akusento`）を最初の1体だけにし、ほかの体は少し大きい芯と淡い金の波紋にする。光と波紋の種類の選び方だけで、文字を出さない。
#142 の `19f840d`（窓口 `SetCharacter` をロビーのフェーズだけにし、ほかのフェーズでは何も変えずに断る。#142 の PM判断 2026-11-01 09:45）は、`PlayerService.luau` の窓口 `SetCharacter` の説明の1行（「ロビーのフェーズだけ。ほかのフェーズでは何も変えずに断る」を足した）と、ロビーのフェーズでないときに断る返す文の1行と、フェーズを読む行（`PartyService.getPhase`）と注釈だけで、画面に出ないので対象外にした（`PlayerService.luau` のほかの文字列は、行番号だけがずれた）。プレイヤーが出撃前の画面でキャラクターを選ぶ流れと、キャラクターの名前（names.md）の出る場面は同じである。
#49 の `ecc340b`（刃より手前の命中の輪を刃の所の画面の大きさまで縮め、光の入れ物を波紋の秒まで残す）は、`HibanaHade.luau` の波紋の種類の値を引く `hamonDefOf` と、カメラから見てプレイヤー（カメラの `Focus`）より手前の輪の半径を、プレイヤーの所に出したときの画面の大きさまで縮める `hamonChikaOf`、クライアントの `HibanaController.luau` の輪の半径を縮める行と値の引き方、サーバーの `Vfx.luau` の火花の入れ物の Model を残す秒（芯と暈の秒と波紋の秒の長い方）と注釈、`Config.luau` の HibanaHade 節の注釈（強い当たりを「同じ技の1回の締めの最初の1体」と書き直し、C6 の締めの衝撃の一閃の注釈を消し、波紋の注釈に手前の輪を縮めることを足した）だけで、文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた。同じ commit で直した README と足した `docs/shots/49` の画像は、画面に出ない）。輪は波紋の `BillboardGui` の大きさだけを変え、文字を持たない。
`ecc340b` の `HibanaHade.spec.luau` のテストの名前と期待する文も、画面に出ない（`c834c8f`・`19f840d` はテストを変えていない）。`c5897a7` で直した `docs/i18n` も、ゲームの画面の文を変えていない。
#142 の `c9931a3`（窓口 `SetKaradaDaiyaku` で、型紙の無いキャラクターを組めた型紙の骨の体で代役にする。下忍の型紙の ID）は、`KaradaService.luau` の代役の表（`daiyaku`）と、`bodyOf`・`readyBodyOf` が代役の型紙の体を返す行、窓口 `DumpKarada` の返り値に代役（`daiyaku`）を足す行、窓口 `SetKaradaDaiyaku` の使い方・説明・返す文と誤りの文と注釈、`Karada.luau` の下忍のクランの型紙の ID（`geninIdOf`。`Genin{clan}` は識別子）と注釈だけで、画面に出ないので対象外にした（`KaradaService.luau` のほかの文字列は、行番号だけがずれた）。代役はテストプレイの中だけで、サーバーを止めると消える。代役にしたキャラクターでプレイヤーが出ると借りた型紙の骨の体で出るが、名札は前からの決まり（`Appearance.applyToCharacter`。`700e7d2` から頭の骨）で自分のキャラクターの名前（names.md の `Character.*.Name`）を出し、文と大きさは同じである。
#49 の `7119765`（上忍・首領の踏ん張りの黄色い×を琥珀の芯の光と受け止めの波紋に替える。#49 の PM判断 2026-11-01 10:17）は、サーバーの `Vfx.luau` の `funbari` で攻撃元の側の体の縁に出していた交差した2枚の板（`Part`）を、琥珀の芯の光の球（`Part`）と、波紋を描かせる Model（名前と Attribute の `Hamon` の `"Funbari"`、`Ichi` は識別子）に替えた処理と注釈、クライアントの `HibanaController.luau` が波紋を描くサーバーの Model に `Funbari` を足した行と注釈、`Hanno.luau` の注釈の2行、`Config.luau` の HibanaHade 節の命中の波紋の型と値（Funbari）と注釈だけで、文字列を足していない（`Config.luau` の文字列は、行番号だけがずれた。同じ commit で足した `docs/shots/49` の画像は、画面に出ない）。波紋は命中の波紋と同じ `BillboardGui`（丸い `Frame` の背景と縁の `UIStroke`）で、文字を持たない。
#141 の `531e640`（窓口 `SetKaradaDaiyaku` の説明と、やめたときの返事の文を直す）と `f4c5937`（骨の体の下忍・上忍と、本人に頼む8体の取り込みの手順。ADR 0007）は、`KaradaService.luau` の `SetKaradaDaiyaku` の代役をやめたときの返す文（`531e640` で2行、`f4c5937` で3行。今の返す文は「{キャラクター ID} の代役をやめた（次に出す体から自分の型紙の骨の体）」か、型紙の無いキャラクターなら「{キャラクター ID} の代役をやめた（組めた型紙が無いので、次に出す体から R15 の体）」）だけで、画面に出ないので対象外にした（同じ commit で直した README と `docs/adr/0007-meshy-player-characters-as-bone-bodies.md`、足した `docs/shots/49` の画像も、画面に出ない）。
#143 の `0e61498`（上忍と首領の個体を組めた骨の体の写しで出す。代役も可）は、`JoninKotaiService.luau` の骨の体の雛形（`honeTemplateOf`。組んだ体の写しに前からの `Appearance.attachNameTag`・`Appearance.attachBuki` で名札と武器を付ける。Attribute の `"Karada"`・`"CharacterId"` は識別子）と雛形の鍵、待機と移動のモーション（`setIdo`・`trackOf`。項目の `"Idle"`・`"Run"` は識別子）と歩きの寄せ（`honeStep`）、倒れたときの寝かせ方、窓口 `DumpJoninKotai` の説明の2行と返り値（`karada`・`ido`）、骨の体を進められなかったときの warn の文と注釈、足した `JoninKarada.luau`（雛形の鍵と、待機と移動の選び方と、歩きの寄せ先）、`Hanno.luau` の `taoreNokosu`（`406b44b` で `nekasu` に一本化）と注釈、`KaradaService.luau` の注釈の2行、`Config.luau` の Appearance 節の BoneKotaiIdo の型と値と注釈だけで、日本語を含む文字列は窓口の説明と warn の文と、`JoninKarada.luau` の注釈の1行（モーションの項目を引用符で書いた）だけである（`JoninKotaiService.luau` のほかの文字列と `Config.luau` の文字列は、行番号だけがずれた）。名札の文は前と同じく出すたびに `Appearance.setNameTagText` で書く戦場の名前で、名札の大きさと体力バーも同じだが、骨の体の個体の名札は頭の骨に付く（下の「出る場面が変わった文言」）。
#142 の `406b44b`（下忍をクランの骨の体（代役も）で出し、歩き・倒れ・プールを合わせる）は、`EnemyService.luau` の骨の体のひな形（`buildKaradaTemplate`。組んだ体の写しに前からの `applyDef` で種類の能力値と頭上の表示を当てるので、下忍は今までどおり頭上の表示を出さない）とひな形の鍵、歩く先の記録と歩きの寄せ（`yoseIdo`）、倒れたときの寝かせ方、窓口 `SpawnEnemy`・`DumpEnemies`・`DumpGeninPool`・`SpawnEnemies` の説明と返す文、`GeninKotaiService.luau` の体のクランを渡す行（`kotaiClan`）と注釈、`JoninKotaiService.luau` の寝かせ方の呼び名と注釈、`Hanno.luau` の寝かせ方の一本化（`nekasu`。反応の `"Knockback"` は識別子）と注釈、`Karada.luau` の型紙の ID の選び方（`geninKaradaOf`）とひな形の鍵（`hinagataKeyOf`）、`KaradaIdo.luau` の歩く先へ向かう目標の速さ（`mokuhyoOf`）と注釈だけで、日本語を含む文字列は窓口の説明と返す文だけである（`EnemyService.luau` のほかの文字列は、行番号だけがずれた）。骨の体の下忍は軍の色とクランの色で塗らず、テクスチャのままで出る（文字は無い）。
`c9931a3`・`406b44b` の `Karada.spec.luau`、`7119765`・`0e61498` の `Config.spec.luau`、`7119765` の `HibanaHade.spec.luau`、`0e61498`・`406b44b` の `Colors.spec.luau`・`JoninKarada.spec.luau`、`406b44b` の `KaradaIdo.spec.luau` のテストの名前と期待する文も、画面に出ない（`531e640`・`f4c5937` はテストを変えていない）。`d41347a` で直した `docs/i18n` と、`249dc22` で直した `docs/jin-kogeki.md` も、ゲームの画面の文を変えていない。
#141 の `32e4dc6`（イベントシーンの役者の雛形は、窓口 `SetKaradaDaiyaku` の代役をたどらない）は、`EventSceneService.luau` の役者の雛形を作る `createTemplate` と、組み終えた知らせで骨の体の雛形へ替える `useBoneBody` が `KaradaService.readyBodyOf` に代役をたどらない引数を渡す2行と、`KaradaService.luau` の `readyBodyOf` の引数（`jibunDake`）と注釈だけで、文字列を足していない（`KaradaService.luau` の文字列は、行番号だけがずれた）。`c9931a3` からは、代役を入れた後に初めて作る役者の雛形が借りた型紙の骨の体の写しになりえたが、自分の型紙の骨の体か仮の見た目（R15）に戻る。役者の名札は前からの `Appearance.attachNameTag` で付けるキャラクターの名前（names.md の `Character.*.Name`）で、文と大きさは同じである（代役はテストプレイの中だけ）。
#142 の `76c67d3`（骨の体の下忍に、刃の骨の体の写しの攻撃・のけぞり・起き上がりを流す）は、`Motions.luau` の骨の体の下忍の ID の表（`BoneGenin`）と区間（`BoneGeninSources`）、体の種類で ID と区間を選ぶ `geninIdOf`・`geninContentOf`・`geninSourceOf`（体の種類の `"Bone"` は識別子）と注釈、`EnemyService.luau` の体の種類を返す `bodyOf`（`"Bone"`・`"R15"` は識別子）と、トラックの読み込みと攻撃と被弾の反応を流す行、窓口 `DumpGeninMotion` の説明の2行と返り値（`boneIds`・`boneSegments`。丸ごとの区間の `"whole"` は識別子）と注釈だけで、日本語を含む文字列は窓口の説明だけである（`EnemyService.luau` のほかの文字列と `Motions.luau` の文字列は、行番号だけがずれた）。下忍は前と同じく頭上の表示を出さない。
#143 の `3966df3`（骨の体の上忍と首領に、下忍と同じ骨の写しの被弾の反応を流す）は、`JoninKotaiService.luau` の反応の状態が変わったときに被弾の反応のモーションを流す `onHoneHanno`（`Motions.geninContentOf`・`geninSourceOf` に渡す体の種類の `"Bone"` は識別子）と、流している反応の項目とトラックの記録（`Ido` の `hannoItem`・`hannoTrack`）、個体を出すときに反応の状態の変わり目を受け取る行（`onStateChanged`）、窓口 `DumpJoninKotai` の説明の1行と返り値（`hannoMotion`）と注釈だけで、日本語を含む文字列は窓口の説明だけである（`JoninKotaiService.luau` のほかの文字列は、行番号だけがずれた）。骨の体の個体の名札は頭の骨に付くので、反応の間はモーションの頭の骨と一緒に動くが、名札の文と大きさは同じである（下の「出る場面が変わった文言」）。
`32e4dc6` の `Karada.spec.luau` と、`76c67d3` の `Motions.spec.luau` のテストの名前と期待する文も、画面に出ない（`3966df3` はテストを変えていない）。`d621e83` で直した `docs/i18n`、`f8490c3`・`762facf` で足した `docs/shots/141`・`docs/shots/142`・`docs/shots/143` の画像と、`762facf` で直した `docs/adr/0007-meshy-player-characters-as-bone-bodies.md` も、ゲームの画面の文を変えていない。
#141 の `d822f32`（酉花の毒の武器種 Doku と武器 DokuShuriken）のうち、画面に出る文は武器の名前の1つだけ（上の「拾った commit」）で、ほかは文字を足していない。武器種の `"Doku"` と武器の ID の `"DokuShuriken"` は識別子で、武器種を画面の文に書く所は無い。`Config.luau` の Bukishu 節の Doku（判定の `Doku` と見た目の `"Shuriken"`）、HibanaHade 節の毒の色、Furinuki 節の武器種ごとの色と弧は値で、`KisekiController.luau` の武器種ごとの色、`NageShurikenController.luau` の投げる武器のモデルの選び方、`Vfx.luau` の毒の色の光と煙、`CombatService.luau` の当てた敵を毒にする処理（前からの `JoninService.poison`・`EnemyService.poison` を呼ぶだけ）、`Kiseki.luau` の手足の表、`Motions.luau` の区間の表も文字を足していない。足した `assets/weapons/DokuShuriken.model.json` は文字の無い部品と粒だけである。
#141 の `e80ed8c`（酉花の命中の芯を毒の緑に、紫の暈を薄く）は、`Vfx.luau` の暈の透明度の読み方と `Config.luau` の色の値だけである。
#142 の `6e03256`（下忍に忍者刀を持たせる）の `Ninjato = "忍者刀"`（`Buki.luau:32`）は `Buki.names` に入ったが、`Buki.names` を読むのは出撃前の札（`CharacterSection.luau:81` の `character.buki`）だけで、どのキャラクターの `buki` も `Ninjato` でないので、画面に出ない（上の「範囲」）。ほかは `Buki.GENIN`・`Appearance.attachGeninBuki`、`EnemyService.luau` の下忍のひな形に付ける処理と攻撃判定の半径を測る大きさ（`sunpo`）、`Config.luau` の Appearance 節の `GeninBukiIchi`・`GeninBukiMuki` の値だけで、足した `assets/weapons/Ninjato.model.json` も文字の無い部品だけである。下忍は前と同じく頭上の表示を出さない。
#141 の `e29a569`（石舟斎の刀セットを公開済みの20本で振らせ、弧と刀の握りを足す）は、`Motions.luau` の区間の表、`Config.luau` の刀セットの見た目（`Mitame`）と締めと弧の値、`Kiseki.luau` の手足の表、`Buki.luau` の握りの計算（`boneNigiri`・`boneMountOf`）、`Appearance.luau` の握る位置、`HibanaHade.luau` の注釈だけで、文字を足していない。武器の名前の大典太は同じである。
#141 の `caf6046`（金鬼の武器種 Zanbato と斬馬刀のような牛刀）は、窓口 `DumpMotions` の使い方と誤りの文に `Zanbato` を足した（`ActionService.luau`）ほかは、武器種の `"Zanbato"` の識別子（`Buki.luau`・`Characters.luau`・`Motions.luau`）、`Config.luau` の斬馬刀セットと締めと弧の値、`Kiseki.luau` の手足の表、`Furinuki.luau` の弧の太さ（`Futosa`）、`CombatService.luau`・`HibanaHade.luau` の注釈、`assets/weapons/Gyuto.model.json` の文字の無い部品だけである。斬馬刀は `CONTEXT.md` と `docs/design.md` の語で、画面に出ない。武器の名前は前と同じ牛刀（`Buki.Gyuto.Name`）で、武器種が替わっても札の文は変わらない。
#141 #142 の `0f20fd5`（読み直し3点）は、イベントシーンで隠す物に武器の毒の滴りの粒を足す処理（`EventSceneController.luau` の `hideCharacters`。名札を隠す処理は同じ）、C4 の煙玉に暈を足さない条件（`Vfx.luau`。`"Kemuri"` は識別子）、型の Appearance 節の `GeninBukiIchi`・`GeninBukiMuki`（`Config.luau`）だけで、文字を足していない。
#142 の `e2f6b21`（のけぞっていない骨の体の下忍を倒しても寝姿のモーションを流す）は、`EnemyService.luau` の倒れた体の表へ入れる順と注釈だけで、下忍は頭上の表示を出さない。#143 の `770917e`（骨の体の上忍の歩きの寄せを `MoveTo` の歩く先から出す）は、`JoninKotaiService.luau` と `JoninKarada.luau` の歩きの計算と注釈だけで、文字を足していない。
#141 #142 #143 の `2cacd0c` で足した型紙8つ（`assets/karada`）は `char1` と骨と Attribute の `MeshUri`・`TextureUri`・`ImportScale` だけで、文字を持たない（出る場面は下の「出る場面が変わった文言」）。
`770917e` の `JoninKarada.spec.luau`、`d822f32`・`e29a569`・`caf6046` の `Config.spec.luau`・`Furinuki.spec.luau`・`Kiseki.spec.luau`・`Motions.spec.luau`、`d822f32`・`caf6046` の `Characters.spec.luau`、`d822f32` の `ShurikenMitame.spec.luau`、`6e03256`・`e29a569`・`caf6046` の `Buki.spec.luau`、`6e03256` の `Config.spec.luau`・`Karada.spec.luau`、`e29a569` の `HibanaHade.spec.luau`、`caf6046` の `ActionState.spec.luau`・`Combo.spec.luau`・`KogekiHosei.spec.luau` のテストの名前と期待する文も、画面に出ない（`e2f6b21`・`e80ed8c`・`0f20fd5` はテストを変えていない）。`0560b72` で直した `docs/i18n`、`76570cf`・`a4dbd81`・`0f20fd5` で足した `docs/shots` の画像、`36998a5`・`c0fa698`・`caf6046` で直した `kensho/meshy-rig`、ADR 0007・`CONTEXT.md`・`docs/design.md`・README も、ゲームの画面の文を変えていない。
#119 の `0713a02` の並べ方（`ShosaiWaku.luau`）と `TouchLayout.luau` の注釈は、文字を足していない（消した `ButaiJotai.isJoninLow` と、`Config.luau` の Minimap 節の JoninHealthLow は、上忍の体力の低下の判定）。
#182 の `8688a48` の墨帯の形（墨の払い・金の線・金の飛沫・朱の印の地・顔の画像）と、確認用の Attribute（`PlayerGui.Sumiobi` の `Kaisu`・`SaigoShurui`・`SaigoMoji`・`SaigoFuda`・`SaigoSetsumei`・`SaigoKao`・`SaigoKeigen`・`SaigoByo`・`SaigoObi`・`SaigoMojiSize`・`SaigoScale`・`SaigoMietaByo`・`SaigoUchikiri`・`UchikiriKaisu`・`Mieru`）は、画面に文字を出さない（`SaigoMoji`・`SaigoFuda`・`SaigoSetsumei` には帯の文を書くが、確かめる用の値である）。
顔の表情の識別子（`Sumiobi.KAO_HYOJO` の `Ikari`）と、画面の層の値（`Ui.luau` の Sumiobi）も、画面に出ない。
`8688a48` で消した PC の秘計の枚の上の墨の払いと金の線（`HUDController.luau`）は、形と色だけで文字を出さなかった。
#182 の `4fa0f02` の墨の払いの切れ端と金の線の形（`Sumiobi.fushimeKatachiOf`・`Sumiobi.fushimeKinSenOf`）、帯と線の直し、顔の画像の先読み（`ContentProvider:PreloadAsync`）は、画面に文字を出さない。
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

`0697f7a` から `4fa0f02` までに、表の出典にあるファイルのうち次の8つの行がずれた（文言は同じ。消した行は下の「消した文言」）。
「範囲」の表の `Config.luau` の1919行と1931行は、`dafcd92` で Hoshin 節の型の説明に1行増え、`0713a02` で Minimap 節の型の JoninHealthLow が1行減り、`8688a48` で Sumiobi 節の型に68行と Config の型に1行増えて、1988行と2000行になった（Kyoten 節・Minimap 節の値と Sumiobi 節の値は2行より後ろ）。
`0713a02`・`8688a48` で足した行と、出す場所の変わった行に添えた出典は、`4fa0f02` の時点の行で書いた（`Sumiobi.luau`・`SumiobiHyoji.luau` のほかは `8688a48` と同じ行）。
`Sumiobi.luau`・`SumiobiHyoji.luau` は `4fa0f02` で墨の払いの形の関数と部品が増え、`8688a48` の時点の帯の文を引く472〜474行と、印と節目の文を書く400・750行が、578〜580行と390・737行にずれた。

| ファイル | `0697f7a` の行 → `4fa0f02` の行 |
|---|---|
| `HUDController.luau` | 操作の案内 150 → 148、「操作」の札 157 → 155、保護の表示の解除の文を出す行 477 → 450、体力 507 → 480、奥義 516 → 489、`Hud.HikeiSumi` を出す行 797 → 745、保護の表示の秒の文を出す行 930 → 880（`8688a48` で、秘計の枚の上の墨の払いと金の線の値・部品・処理を消し、墨帯を呼ぶ行が増えた） |
| `GekihaHyoji.luau` | 撃破 363・375・1456 → 327・339・1242、連続撃破の見出し 671 → 635、数と札に縮めた節目の文 659 → 623。節目の大見出しを書く899行は、`8688a48` で右下の大見出しの部品ごと消え、節目の文は849行で `SumiobiHyoji.fushime` に渡す（`SumiobiHyoji.luau:737` が帯に書く。`8688a48` の時点は750行） |
| `GekihaEnshutsu.luau` | 連続撃破の見出し 247 → 250、漢数字 331・333 → 334・336、加算の「+{N}」359 → 362、確認用の「{見出し} {count}」364 → 367、千人撃破など 389・392・394 → 392・395・397、節目 396 → 399（`8688a48` で節目の置き場所の説明に3行増えた。`639fcea`・`13bc22e` の数の箱の関数は表示の文より後ろ） |
| `TouchControlsController.luau` | 攻撃 245 → 247、チャージ 250 → 252、ガード 251 → 253、奥義 256 → 258、`Hud.HikeiSumi` のタッチの札 318 → 320（`8688a48` で先頭の説明と require が増えた） |
| `DaiEnshutsu.luau` | 拠点制圧の見出し 144・152 → 146・154、名前の区切りとほか{N}か所と下の文 153・155・157 → 155・157・159（`8688a48` で先頭の説明が2行増えた） |
| `ButaiJotai.luau` | 「◆」167 → 169、苦戦・交戦終了 170・171 → 172・173、守備の部隊名の結び 174 → 176、軍団の状態の札 178-182・185・186 → 180-184・187・188、中断の理由 194-197 → 196-199、軍団の待つ理由 202-205 → 204-207、再編中・再編・選び直し中 209・210・212 → 211・212・214、動きの理由 226-232 → 228-234、待つ理由 238-245 → 240-247、部隊名 336・338・340 → 329・331・333、「範囲」の表の部隊 ID 342 → 335、軍団の状態の2行目 377・383・390 → 370・376・383、2行目 467・486・492・494 → 460・479・485・487、待機の括弧の形 447 → 440、待機 502 → 495、守備の2行目 459 → 452、部隊を失った上忍 612・622・624・627 → 574・584・586・589（`0713a02` で先頭の説明と型の説明が増え、上忍の体力の低下の関数と兵数の行の関数を消した。予備・予備兵なし 219・220、予備兵の文 520・522、3行目 536・542・550、4行目 569・575・577、部隊を失った上忍の 633・635・645 は消えた） |
| `MinimapController.luau` | 「◆」142 → 149、本・糧・孤 462 → 466、苦戦の印「!」586 → 590、北 1167 → 1177。部隊名 907・札 910・2行目 919・3行目 921・4行目 922 は、`0713a02` で並べ方（`ShosaiWaku.kumiOf`）の欄に置いて書く行（920・921・926・928・929）に替わり、3行目は兵力、4行目の士気は3行目の右になった（`0713a02` で先頭の説明・require・文の幅を測る関数が増えた） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）278・279 → 279・280（`dafcd92` で窓口の説明が1行増えた） |

`HikeiNoticeController.luau` は、`639fcea`・`8688a48` で行の中身だけを書き換え、表の出典の行（上忍の軍団の知らせ 317、拠点制圧の知らせ 491・492、撃破の枠の見出し 691）はずれない。
`Kyoten.luau`・`TouchLayout.luau`・`DaiEnshutsuKanri.luau`・`Ui.luau` とテストは、表の出典には無い。`ShosaiWaku.luau`（`0713a02` で足した）・`Sumiobi.luau`・`SumiobiHyoji.luau`（`8688a48` で足した）は、足した行の出典にだけある。
`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`Hikei.luau`・`Jukurendo.luau`・`HikeiMai.luau`・`GundanNotice.luau`・`HikeiNotice.luau`・`Haichi.luau` は変わっていない。
`4fa0f02` で、表の出典にあるファイルを `0697f7a` と突き合わせ、行を確かめた（`0697f7a` の行の文を `4fa0f02` の同じファイルで探し、同じ文があることを見た）。

`4fa0f02` から `d53c771` までに、表の出典にあるファイルのうち次の13の行がずれた（文言は同じ。消した行は下の「消した文言」）。
「範囲」の表の `Config.luau` の1988行と2000行は、`2da527c` で Kyoten 節の型が3行減り、`a841a4d` で Sound 節の型に1行、`d2035c6` で Gundan 節の型に5行と Config の型に Tanki 節の1行増え、`2d0e33b` で SosaAnnai 節の型の5行と Config の型の1行が減って、1986行と1998行になった（値の節は2行より後ろ）。
`4b32085`・`f842cd1`・`d2035c6` で足した行は、`d53c771` の時点の行で書いた（`Sumiobi.luau` のほかは、どれも足した commit と同じ行）。

| ファイル | `4fa0f02` の行 → `d53c771` の行 |
|---|---|
| `HUDController.luau` | 保護の表示の解除の文を出す行 450 → 400、体力 480 → 411、奥義 489 → 420、`Hud.HikeiSumi` を出す行 745 → 598、保護の表示の秒の文を出す行 880 → 674。操作の案内 148 と「操作」の札 155 は `2d0e33b` で消えた（`2d0e33b` で、操作の案内・札・顔の丸い絵の値・部品・処理を消し、左下の枠の並びを `TairyokuWaku.luau` から読むようにした） |
| `GekihaHyoji.luau` | 撃破 327・339 と、数と札に縮めた節目の文 623 はずれない。撃破 1242 → 1244、連続撃破の見出し 635 → 637、節目の文を墨帯に渡す 849 → 851（`32b8ee7` で 28px の数の箱を広げる2行が増えた。`d53c771` は説明の1行の中身だけ） |
| `HikeiNoticeController.luau` | 上忍の軍団の知らせ 317 → 323、拠点制圧の知らせ 491・492 → 497・498、撃破の枠の見出し 691 → 697（`a841a4d` で良報・悪報の音の説明と require が増えた） |
| `ButaiJotai.luau` | 「◆」169、苦戦・交戦終了 172・173、守備の部隊名の結び 176、軍団の状態の札 180〜183 はずれない。軍団の状態の札 184・187・188 → 187・190・191、中断の理由 196-199 → 199-202、軍団の待つ理由 204-207 → 207-210、再編中・再編・選び直し中 211・212・214 → 214・215・217、動きの理由 228-234 → 231-237、待つ理由 240-247 → 243-250、部隊名 329・331・333 → 332・334・336、「範囲」の表の部隊 ID 335 → 338、軍団の状態の2行目 370・376・383 → 373・379・386、2行目 460・479・485・487 → 463・482・488・490、待機の括弧の形 440 → 443、待機 495 → 498、守備の2行目 452 → 455、部隊を失った上忍 574・584・586・589 → 577・587・589・592（`d2035c6` で軍団の状態の札に突撃の3行（説明2行と札）が増えた） |
| `Hikei.luau` | 伏兵 89・90 → 93・94、落石 97・98 → 102・103、大火計 105・106 → 111・112、兵糧庫 113・114 → 120・121、爆破罠 121・122 → 130・131、挑発 129・130 → 139・140、鬼神化 137・138 → 148・149、大喝 145・146 → 157・158（`4b32085` で定義の型に4行、各定義に短い一文の1行（兵糧庫は説明の注釈と合わせて2行）が増えた。hud.md の `KoteiFuda.Jotai.Hyoroko` の113行も120行） |
| `GundanNotice.luau` | 見出し 79・81・83・85 → 102・104・106・110、下の文 91・93・94・96・98 → 117・119・120・122・126（`d2035c6` で先頭の説明・種類の型・補充の帰還を知らせるかの関数と、補充の帰還の見出しと下の文が増えた） |
| `InputMap.luau` | 秘計のゲームパッドの表記 70・75・80 → 71・76・81、決定のキーボードの表記 120 → 111。「操作」の札の表記 91・秘計の案内の表記 144・操作の名前 156〜160 は `2d0e33b` で消え、通常攻撃とチャージ攻撃のキーボードの表記 41・48 → 42・49 は画面に出なくなった |
| `BattleStatusController.luau` | 名前の札と士気を当てる 327 → 326、再出撃の兵力 412 → 411、総兵力 431・432 → 430・431（`a841a4d` で拠点の音を `HokokuOtoKanri` に渡すようにした） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）279・280 → 281・282（`2da527c`・`d2035c6` で説明と攻める軍の数え方が増えた） |
| `FukuheiService.luau` | 伏兵の札 168 → 172（`f842cd1` で実発火を知らせる行、`13c2e5d` で交戦の組の扱いが変わった） |
| `BakuhawanaService.luau` | 爆破罠の札 130 → 133（`f842cd1` で実発火を知らせる行が増えた） |
| `Sumiobi.luau` | 朱の印 93 はずれない。帯の文を引く 578・579・580 → 580・581・582（`4b32085` で説明を短い一文にする説明が増え、`d53c771` で避ける部品の注釈が1行増えた。580行は `Hikei.describe` から `Hikei.tanbunOf` に替わった） |
| `SumiobiHyoji.luau` | 印を書く 390 → 398、節目の文を書く 737 → 752（`f842cd1` で実発火の説明・require・つなぎの値と、実発火の帯を出す関数が増えた） |

`MinimapController.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau` は変わっていない。
`GekihaEnshutsu.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau` は、表の出典の行はずれない（`GekihaEnshutsu.luau` は表示の文より後ろの数の箱の関数と置き場所の注釈、`TouchControlsController.luau`・`DaiEnshutsu.luau` は注釈の1行の中身だけが変わった）。
`TairyokuWaku.luau`・`TouchLayout.luau`・`HudKankaku.luau`・`HudIsho.luau`・`Ui.luau`・`SerifuController.luau`・`InputController.luau`・`HokokuOto.luau`・`HokokuOtoKanri.luau`・`HikeiHakkaController.luau`・`Kyoten.luau`・`Gundan.luau`・`Hoshin.luau`・`Tanki.luau`・`Kosen.luau`・`KosenKumi.luau`・`Kotaisen.luau` と、サーバーの `ButaiService.luau`・`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HikeiService.luau`・`HoshinService.luau`・`JoninService.luau`・`MinimapService.luau`・`ShikiService.luau` とテストは、表の出典には無い（`HikeiHakka.luau`（`f842cd1` で足した）は足した行の出典にだけある。`SosaAnnai.luau` は `2d0e33b` で消えた）。
`d53c771` で、表の出典にあるファイルを `4fa0f02` と突き合わせ、行を確かめた（`4fa0f02` の行の文を `d53c771` の同じファイルで探し、同じ文があることを見た）。

`d53c771` から `c62fef9` までに、表の出典にあるファイルのうち次の2つの行がずれた（文言は同じ。画面に出なくなった行は下の「消した文言」）。
「範囲」の表の `Config.luau` の1986行と1998行は、#99 の `7df2e7b`・`d5fae32`・`6c84cff`・`b64d937` で攻撃の定義・Damage 節・Enemy 節・EnemyReaction 節・Kata 節の型と値が増え（下忍と上忍の定義の間にも、`6c84cff` の下忍の斬りの値が9行増えた）、#181 の `a02297d` で Zoen 節の型と Config の型が増えて、2057行と2078行になった（`a02297d` の Zoen 節の値は2行より後ろ）。
`a02297d` で足した行は、`a02297d` の時点の行で書いた（`c62fef9` と同じ行）。

| ファイル | `d53c771` の行 → `c62fef9` の行 |
|---|---|
| `ButaiJotai.luau` | 「◆」169、苦戦・交戦終了 172・173、守備の部隊名の結び 176 はずれない。軍団の状態の札 180〜183・187・190・191 → 184〜187・191・194・195、中断の理由 199-202 → 203-206、軍団の待つ理由 207-210 → 211-214、再編中・再編・選び直し中 214・215・217 → 218・219・221、動きの理由 231-237 → 235-241、待つ理由 243-250 → 247-254、部隊名 332・334・336 → 336・338・340、「範囲」の表の部隊 ID 338 → 342、軍団の状態の2行目 373・379・386 → 382・388・395、2行目 463・482・488・490 → 472・491・497・499、待機の括弧の形 443 → 452、待機 498 → 507、守備の2行目 455 → 464、部隊を失った上忍 577・587・589・592 → 587・602・604・607（`a02297d` で増援の部隊名の結びと `zoenNameOf`・説明が増え、`2d8f275` で単騎の動きを先に書く行（593）が増えた。札の帰還・帰還不能・再編中断（184・185・191）、中断の理由、帰り道なし・予備兵なし（213・214）、再編中断の2行目（388・395）は、画面に出ないが文は残る） |
| `GundanNotice.luau` | 見出し 102・104・106・110 → 104・106・108・112、下の文 117・119・120・122・126 → 119・121・122・124・128（`a02297d` で先頭の説明に2行増えた。補充の帰還の見出し 108 → 110 と下の文 124 → 126 は、画面に出ないが文は残る） |

`MinimapController.luau`・`HikeiNoticeController.luau`・`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`KyotenService.luau`・`FukuheiService.luau`・`BakuhawanaService.luau`・`Sumiobi.luau`・`SumiobiHyoji.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau`・`ShosaiWaku.luau`・`TouchLayout.luau` は変わっていない。
`InputController.luau`・`PushController.luau`・`ActionService.luau`・`CombatService.luau`・`DamageService.luau`・`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HoshinService.luau`・`JoninService.luau`・`JoninKotaiService.luau`・`KishinkaService.luau`・`Hanno.luau`・`Push.luau`・`Vfx.luau`・`Actions.luau`・`Damage.luau`・`Gundan.luau`・`Hoshin.luau`・`Kata.luau` と、足した `ZoenService.luau`・`FumikomiDosa.luau`・`Fumikomi.luau`・`KogekiHosei.luau`・`Oshimodoshi.luau`・`Zoen.luau` とテストは、表の出典には無い（`ButaiService.luau` は、`Minimap.Shosai.ButaiName.Zoen` の表示名を付ける行（449）にだけある）。
`c62fef9` で、表の出典にあるファイルを `d53c771` と突き合わせ、行を確かめた（`d53c771` の行の文を `c62fef9` の同じファイルで探し、同じ文があることを見た）。
`c62fef9` から `56ef62a` までに、表の出典にあるファイルのうち `ButaiJotai.luau` の行がずれた（文言は同じ。迎え撃ちの2行目の文は、下の「直した文言」）。
「範囲」の表の `Config.luau` の2057行と2078行は、#181 の `fc8a07c` で Zoen 節の型に2行、#99 の `83eadcb` で EnemyReaction 節の型に1行増えて、2060行と2081行になった（Zoen 節と EnemyReaction 節の値は2行より後ろ。`56ef62a` は `Config.luau` を変えていない）。
`441f09e` で直した行は、`441f09e` の時点の行で書いた（`56ef62a` と同じ行）。

| ファイル | `c62fef9` の行 → `56ef62a` の行 |
|---|---|
| `ButaiJotai.luau` | 「◆」169 → 170、苦戦・交戦終了 172・173 → 173・174、守備の部隊名の結び 176 → 177、増援の部隊名の結び 178 → 179、軍団の状態の札 184〜187・191・194・195 → 185〜188・192・195・196、突撃の札 190 → 191、中断の理由 203-206 → 204-207、軍団の待つ理由 211-214 → 212-215、再編中・再編・選び直し中 218・219・221 → 219・220・222、再出撃待ち・再出撃不可 224・225 → 225・226、兵力・部隊なし 228・229 → 229・230、動きの理由 235-241 → 236-242、待つ理由 247-254 → 263-270、部隊名 336・338・340 → 362・364・366、「範囲」の表の部隊 ID 342 → 368、増援の部隊名を組む 347 → 373、軍団の状態の2行目 382・388・395 → 408・414・421、再出撃不可・再出撃待ちを書く 407・410 → 433・436、2行目 472・497・499 → 498・523・525、待機の括弧の形 452 → 478、待機 507 → 533、守備の2行目 464 → 490、兵力の行 538 → 564、士気 561 → 587、部隊を失った上忍 587・602・604・607・622 → 613・631・633・636・651（`441f09e` で先頭の説明に1行、迎え撃ちの頭の定数と単騎の動きの表（244〜258行）、上忍の動きのコードを決める `joninJotaiCodeOf`、部隊を失った上忍の迎え撃ちの2行目（616行）が増えた）。迎え撃ちの2行目 491 は、`441f09e` で頭を定数（245行）にして517行で組む（下の「直した文言」） |

`MinimapController.luau`・`HikeiNoticeController.luau`・`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`KyotenService.luau`・`FukuheiService.luau`・`BakuhawanaService.luau`・`Sumiobi.luau`・`SumiobiHyoji.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`GundanNotice.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau`・`ShosaiWaku.luau`・`TouchLayout.luau`・`ButaiService.luau` は変わっていない。
`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HoshinService.luau`・`JoninService.luau`・`ZoenService.luau`・`Hanno.luau`・`Hoshin.luau`・`Kosen.luau`・`KosenKumi.luau`・`MichiShoheki.luau`・`Zoen.luau` と、足した `Trajectory.luau` とテストは、表の出典には無い。
`56ef62a` で、表の出典にあるファイルを `c62fef9` と突き合わせ、行を確かめた（`c62fef9` の行の文を `56ef62a` の同じファイルで探し、同じ文があることを見た。迎え撃ちの2行目の491行だけは文の形が替わった）。

`56ef62a` から `fb55533` までに、表の出典にあるファイルのうち次の2つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2060行と2081行は、この範囲で `Config.luau` が変わっていないので、ずれない。

| ファイル | `56ef62a` の行 → `fb55533` の行 |
|---|---|
| `Sumiobi.luau` | 朱の印 93 → 105、帯の文を引く 580・581・582 → 597・598・599（`262262d` で先頭の説明に1行と、名前の段の並べ方の型・縁の太さの定数・切り抜きの余裕が増えた。名前の段を並べる関数 `Sumiobi.meiDanOf` は帯の文を引く行より後ろ） |
| `SumiobiHyoji.luau` | 印を書く 398 と名前を書く 587 はずれない。説明を書く 614 → 616、節目の文を書く 752 → 754（`262262d` で名前の段の並べ方を `Sumiobi.meiDanOf` に替えた） |

`ButaiJotai.luau`・`MinimapController.luau`・`HikeiNoticeController.luau`・`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`KyotenService.luau`・`FukuheiService.luau`・`BakuhawanaService.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`GundanNotice.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau`・`ShosaiWaku.luau`・`TouchLayout.luau`・`ButaiService.luau`・`Config.luau` は変わっていない。
`EnemyService.luau`・`GeninKotaiService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`RakusekiService.luau`・`Kosen.luau`・`KosenKumi.luau`・`Rakuseki.luau` とテストは、表の出典には無い（`GeninKotaiService.luau`・`JoninService.luau` は、上の「拾った commit」の窓口と出力の行にだけある）。
`fb55533` で、表の出典にあるファイルを `56ef62a` と突き合わせ、行を確かめた（`56ef62a` の行の文を `fb55533` の同じファイルで探し、同じ文があることを見た）。

`fb55533` から `3e0e382` までに、表の出典にあるファイルのうち `DaiEnshutsu.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2060行と2081行は、#181 の `160a4f4` で Zoen 節の KotaiMachi の注釈が1行増えたが、2行より後ろ（`3e0e382` の2735〜2738行）なので、ずれない。

| ファイル | `fb55533` の行 → `3e0e382` の行 |
|---|---|
| `DaiEnshutsu.luau` | 拠点制圧の見出し 146・154 → 206・214、名前の区切りとほか{N}か所と下の文 155・157・159 → 215・217・219（`69730b7` で先頭の説明に5行と、危機の出来事の種類の型・苦戦の危機の時刻と実発火の帯の印の欄と、危機の判断と打ち切りの関数（`kikiDekigoto`・`isKiki`・`hajimeru`・`kikiUchikiri` の直しと、足した `nozoku`・`hakkaDashiteOf`・`tairyokuUchikiri`）が増えた。拠点制圧の知らせの文を組む `DaiEnshutsu.seiatsuTextOf` はその後ろ） |

`ButaiJotai.luau`・`MinimapController.luau`・`HikeiNoticeController.luau`・`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`KyotenService.luau`・`FukuheiService.luau`・`BakuhawanaService.luau`・`Sumiobi.luau`・`SumiobiHyoji.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`GundanNotice.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`ShosaiWaku.luau`・`TouchLayout.luau`・`ButaiService.luau` は変わっていない。
`HikeiHakkaController.luau`・`DaiEnshutsuKanri.luau`・`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HaichiService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`MichiShohekiService.luau`・`RakusekiService.luau`・`ZoenService.luau`・`Rakuseki.luau`・`Tanki.luau`・`Zoen.luau` とテストは、表の出典には無い（`GeninKotaiService.luau`・`JoninService.luau` は、上の「拾った commit」の窓口と出力の行にだけある）。
`3e0e382` で、表の出典にあるファイルを `fb55533` と突き合わせ、行を確かめた（`fb55533` の行の文を `3e0e382` の同じファイルで探し、同じ文があることを見た）。

`3e0e382` から `95a7b2e` までに、表の出典にあるファイルの行はずれなかった（文言も同じ）。
「範囲」の表の `Config.luau` の2060行と2081行は、#102 の `aece9f2` で Tanki 節の型に1行（`Kogekisha`）、`b2269b6` で1行（`SemeBairitsu`）増えて、2062行と2083行になった（Tanki 節の値と注釈は2行より後ろ。`4a4706e`・`95a7b2e` は `Config.luau` を変えていない）。

`ButaiJotai.luau`・`MinimapController.luau`・`HikeiNoticeController.luau`・`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`KyotenService.luau`・`FukuheiService.luau`・`BakuhawanaService.luau`・`Sumiobi.luau`・`SumiobiHyoji.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`GundanNotice.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau`・`ShosaiWaku.luau`・`TouchLayout.luau`・`ButaiService.luau` は変わっていない。
`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`RakusekiService.luau`・`ZoenService.luau`・`Rakuseki.luau`・`Tanki.luau`・`Zoen.luau` とテストは、表の出典には無い（`GeninKotaiService.luau`・`JoninService.luau` は、上の「拾った commit」の窓口と出力の行にだけある）。
`95a7b2e` で、表の出典にあるファイルを `3e0e382` と突き合わせ、`Config.luau` のほかは変わっていないことと、`Config.luau` の2行が2062行と2083行にあることを確かめた（`3e0e382` の行の文を `95a7b2e` の同じファイルで探し、同じ文があることを見た）。

`95a7b2e` から `1ca9846` までに、表の出典にあるファイルのうち `ButaiService.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2062行と2083行は、#181 の `30d03fe` で Zoen 節の Speed の注釈が3行と KotaiMachi の注釈が1行増えたが、2行より後ろ（`1ca9846` の2738〜2754行）なので、ずれない。

| ファイル | `95a7b2e` の行 → `1ca9846` の行 |
|---|---|
| `ButaiService.luau` | 増援の部隊に表示名を付ける行（hud.md の `Minimap.Shosai.ButaiName.Zoen` の出典に書いた `c62fef9` の449行）449 → 466（#99 の `d538dd8` で、先頭の説明に落石の岩の6行、`Rakuseki` の require の1行、岩の並びを渡す関数と岩の手前で止めた回数の局所変数と注釈の10行が増えた。`1ca9846` は `ButaiService.luau` を変えていない） |

`ButaiJotai.luau`・`MinimapController.luau`・`HikeiNoticeController.luau`・`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`KyotenService.luau`・`FukuheiService.luau`・`BakuhawanaService.luau`・`Sumiobi.luau`・`SumiobiHyoji.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`GundanNotice.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau`・`ShosaiWaku.luau`・`TouchLayout.luau` は変わっていない。
`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HoshinService.luau`・`RakusekiService.luau`・`ZoenService.luau`・`Butai.luau`・`Hoshin.luau`・`Rakuseki.luau` とテストは、表の出典には無い（`GeninKotaiService.luau`・`HoshinService.luau` は、上の「拾った commit」の窓口と出力の行にだけある。`Hoshin.luau` は glossary.md で行を書かずに引いている）。
`1ca9846` で、表の出典にあるファイルを `95a7b2e` と突き合わせ、`ButaiService.luau`・`Config.luau` のほかは変わっていないことと、`ButaiService.luau` の行が466行に、`Config.luau` の2行が2062行と2083行にあることを確かめた（`95a7b2e` の行の文を `1ca9846` の同じファイルで探し、同じ文があることを見た）。

`1ca9846` から `e8ffeeb` までに、表の出典にあるファイルのうち次の4つと、「範囲」の表の `Config.luau`・`Serifu.luau` の行がずれた（直した行と消した行は下の「直した文言」「消した文言」）。
「範囲」の表の `Config.luau` の2062行と2083行は、#138 の `fb600bc` で Uchitori 節の型に7行と Config の型に1行増えて、2070行と2091行になった（`b5bea36`・`095169d` は2行より後ろの Tanki 節・Gundan 節・Zoen 節の値と注釈だけ）。
「範囲」の表の台詞（`Serifu.luau:14-60`。`c5be953` から17〜63行）は、`fb600bc` で討ち取りの台詞の注釈2行・台詞1行・空行1行が増えて、17〜67行になった（台詞の数は 41 から 42。足した `Uchitori` は24行）。
`fb600bc` で足した行と直した行と、`e8ffeeb` で足した行は、`e8ffeeb` の時点の行で書いた（`GundanNotice.luau` は `fb600bc` と同じ行）。

| ファイル | `1ca9846` の行 → `e8ffeeb` の行 |
|---|---|
| `ButaiJotai.luau` | 「◆」170 → 193、苦戦・交戦終了 173・174 → 196・197、守備の部隊名の結び 177 → 200、増援の部隊名の結び 179 → 202、軍団の状態の札 185〜188・192・195・196 → 208〜211・215・218・219、突撃の札 191 → 214、中断の理由 204-207 → 227-230、軍団の待つ理由 212-215 → 235-238、再編中・再編・選び直し中 219・220・222 → 242・243・245、再出撃待ち・再出撃不可 225・226 → 248・249、兵力・部隊なし 229・230 → 252・253、動きの理由 236-242 → 259-265、迎え撃ちの頭 245 → 268、待つ理由 263-270 → 286-293、部隊名 362・364・366 → 385・387・389、「範囲」の表の部隊 ID 368 → 391、増援の部隊名を組む 373 → 396、軍団の状態の2行目 408・414・421 → 431・437・444、再出撃不可・再出撃待ちを書く 433・436 → 456・459、待機の括弧の形 478 → 501、守備の2行目 490 → 513、2行目 498・523・525 → 521・546・548、迎え撃ちの2行目 517 → 540、待機 533 → 556、兵力の行 564 → 587、士気 587 → 610、部隊を失った上忍 613・616・631・633・636・651 → 636・639・654・656・659・674（#119 の `e8ffeeb` で、先頭の説明に6行、`Gun`・`KoteiFuda`・`LabelSentaku` の require に3行、拠点の詳細の様子の型 `KyotenShosaiInput` に14行が増えた。拠点の段の文を組む `kyotenShosaiOf`（681〜700行）と読み方の `kyotenShosaiInputOf` は、部隊を失った上忍の行より後ろ） |
| `MinimapController.luau` | 「◆」149 → 167、本・糧・孤 466 → 548、苦戦の印「!」590 → 651、北 1177 → 1366。詳細の欄に書く行（`0713a02` の 920・921・926・928・929）は、`e8ffeeb` で1段を書く `writeDan` の 1017・1018・1027・1029・1030 に替わった（上段と下段で同じ行を使う。`e8ffeeb` で先頭の説明・require・札と段の色と大きさの値・段の型・両段の印・候補を集めて選ぶ関数が増え、詳細を書く `writeShosai`・`drawJoninShosai` が段ごとの `writeDan`・`writeDanOf` になった） |
| `HikeiNoticeController.luau` | 上忍の軍団の知らせ 323 → 326（`fb600bc` で、添える文を先に取り、`showPanel` が返す見出しと下の文の部品を受け取る形になった。見出しの文を渡すのは327行）、拠点制圧の知らせ 497・498 → 504・505、撃破の枠の見出し 697 → 704（`fb600bc` で先頭の説明に2行と、添える文の無い知らせの見出しを真ん中に置く行が増えた） |
| `GundanNotice.luau` | 見出し 104・106・110・112 → 121・123・128・132、下の文 119・121・122・124・126・128 → 139・141・142・144・146・150。予備兵なしの見出し 108 は、`fb600bc` で126行の一時退避の文に直した（下の「直した文言」。`fb600bc` で先頭の説明・種類の型・自分の軍と相手の軍で種類を分ける `kindFor`・撃破の見出しと空の下の文が増えた） |

`ButaiService.luau` は #99 の `9d14e15` で増援の部隊を岩で止める部隊に足したが、表の出典の466行（増援の部隊に表示名を付ける行）はずれない。
`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`KyotenService.luau`・`FukuheiService.luau`・`BakuhawanaService.luau`・`Sumiobi.luau`・`SumiobiHyoji.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau` は変わっていない。
`ShosaiWaku.luau`・`TouchLayout.luau` は `e8ffeeb` で変わったが、表では行を書かずに引いている。
`ChumokuNidan.luau`・`Uchitori.luau`・`UchitoriService.luau`（どれも足した）・`NafudaZurashi.luau`・`NafudaZurashiController.luau`・`HokokuOto.luau`・`HokokuOtoKanri.luau`・`RemoteSchema.luau`・`MinimapService.luau`・`GeninKotai.luau`・`GeninKotaiService.luau`・`Gundan.luau`・`GundanService.luau`・`HoshinService.luau`・`ZoenService.luau`・`Hoshin.luau`・`Zoen.luau`・`init.server.luau` とテストは、表の出典には無い（`GeninKotaiService.luau`・`HoshinService.luau`・`MinimapService.luau`・`Gundan.luau` は、上の「拾った commit」の窓口と出力の行にだけある）。
`e8ffeeb` で、表の出典にあるファイルを `1ca9846` と突き合わせ、行を確かめた（`1ca9846` の行の文を `e8ffeeb` の同じファイルで探し、同じ文があることを見た。予備兵なしの見出しの108行と、詳細の欄に書く行だけは文が替わった）。

`e8ffeeb` から `84b61f0` までに、表の出典にあるファイルのうち次の5つと、「範囲」の表の `Config.luau` の行がずれた（消した行は下の「消した文言」）。
「範囲」の表の `Config.luau` の2070行と2091行は、#113 の `8bdaf15` で Fukuhei 節の型に2行（TsuigekiRadius・TsuigekiTimeout）増え、#134 の `84b61f0` で Kyoten 節の型に説明と ShubiMokuhyo の2行が増えて HojuHeisu の1行が減り、2073行と2094行になった（`5bccf4a` は2行より後ろの Kyoten 節・HojuTempo 節の値と注釈だけ）。
`31b71bc` で組むようになった首領の段の士気の行は、`84b61f0` の時点の行で書いた（`ButaiJotai.luau` は `31b71bc` と同じ行）。

| ファイル | `e8ffeeb` の行 → `84b61f0` の行 |
|---|---|
| `ButaiJotai.luau` | どれも9行前（「◆」193 → 184、苦戦・交戦終了 196・197 → 187・188、守備の部隊名の結び 200 → 191、増援の部隊名の結び 202 → 193、軍団の状態の札 208〜211・215・218・219 → 199〜202・206・209・210、突撃の札 214 → 205、中断の理由 227-230 → 218-221、軍団の待つ理由 235-238 → 226-229、再編中・再編・選び直し中 242・243・245 → 233・234・236、再出撃待ち・再出撃不可 248・249 → 239・240、兵力・部隊なし 252・253 → 243・244、動きの理由 259-265 → 250-256、迎え撃ちの頭 268 → 259、待つ理由 286-293 → 277-284、部隊名 385・387・389 → 376・378・380、「範囲」の表の部隊 ID 391 → 382、増援の部隊名を組む 396 → 387、軍団の状態の2行目 431・437・444 → 422・428・435、再出撃不可・再出撃待ちを書く 456・459 → 447・450、待機の括弧の形 501 → 492、守備の2行目 513 → 504、2行目 521・546・548 → 512・537・539、迎え撃ちの2行目 540 → 531、待機 556 → 547、兵力の行 587 → 578、士気 610 → 601、部隊を失った上忍 636・639・654・656・659・674 → 627・630・645・647・650・665）（#119 の `31b71bc` で、先頭の説明が1行と、`Gun`・`KoteiFuda`・`LabelSentaku` の require の3行が減り、拠点の詳細の様子の型 `KyotenShosaiInput`（12行）が首領の詳細の様子の型 `ShuryoShosaiInput`（7行）に替わった。拠点の段の文を組む `kyotenShosaiOf` は首領の段の `shuryoShosaiOf`（672〜680行。士気は678行）に、読み方の `kyotenShosaiInputOf` は `shuryoShosaiInputOf` に替わった） |
| `MinimapController.luau` | 「◆」167 → 169、本・糧・孤 548 → 538、苦戦の印「!」651 → 634、北 1366 → 1316、詳細の欄に書く `writeDan` の 1017・1018・1027・1029・1030 → 981・982・984・986・987（#119 の `31b71bc` で、拠点の段の書き方と拠点の輪と候補を集める処理の拠点の分が減って首領の段の書き方が増え、`8c4fe34` で先頭の説明と候補 ID の作り方に2行増えた） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 466 → 477（#113 の `8bdaf15` で、迎え撃ちの相手が将のときに名前を引く関数とその登録と注釈が11行増えた） |
| `FukuheiService.luau` | 伏兵の札 172 → 216（#113 の `8bdaf15` で、先頭の説明と、きっかけの敵将を追う記録の型と状態が増えた） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）281・282 → 307・308（#134 の `5bccf4a`・`8ed17bf` で先頭の説明が1行ずつ増え、`84b61f0` で先頭の説明と、守備の目標と守備の部隊ごとの帳簿と実体を読む型と値が増えた） |

`HikeiNoticeController.luau`・`GundanNotice.luau`・`HUDController.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Hikei.luau`・`InputMap.luau`・`BattleStatusController.luau`・`BakuhawanaService.luau`・`Sumiobi.luau`・`SumiobiHyoji.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`KoteiFuda.luau`・`HikeiMai.luau`・`HikeiNotice.luau`・`HikeiHakka.luau`・`Haichi.luau`・`Jukurendo.luau`・`Saishutsugeki.luau`・`BattleStatus.luau`・`TouchControlsController.luau`・`DaiEnshutsu.luau`・`TouchLayout.luau`・`Serifu.luau` は変わっていない。
`ShosaiWaku.luau`・`Minimap.luau`（どちらも注釈だけ）は `31b71bc` で変わったが、表では行を書かずに引いている。
`ChumokuNidan.luau`・`NafudaZurashiController.luau`・`MinimapService.luau`・`Colors.luau`・`Appearance.luau`・`EnemyService.luau`・`JoninKotaiService.luau`・`GeninKotaiService.luau`・`HoshinService.luau`・`JoninService.luau`・`GundanService.luau`・`HojuTempoService.luau`・`Fukuhei.luau`・`Tanki.luau`・`Kyoten.luau`・`HojuTempo.luau`・`Gundan.luau` とテストは、表の出典には無い（`MinimapService.luau`・`GeninKotaiService.luau`・`HoshinService.luau`・`JoninService.luau`・`GundanService.luau`・`Gundan.luau` は、上の「拾った commit」の窓口と出力の行にだけある。`Appearance.luau` は names.md で行を書かずに引いている）。
`84b61f0` で、表の出典にあるファイルを `e8ffeeb` と突き合わせ、行を確かめた（`e8ffeeb` の行の文を `84b61f0` の同じファイルで探し、同じ文があることを見た。拠点の段の文を組む行は `31b71bc` で消えた）。

`84b61f0` から `2369031` までに、表の出典にあるファイルのうち次の2つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2073行と2094行は、#134 の `2369031` で近方の将の拠点の攻撃の型 `JoninKogekiSection`（10行）と、Kyoten 節の型の JoninKogeki の2行が増え、2085行と2106行になった（`160a784` は2行より後ろの Kyoten 節・HojuTempo 節の注釈だけ）。

| ファイル | `84b61f0` の行 → `2369031` の行 |
|---|---|
| `FukuheiService.luau` | 伏兵の札 216 → 219（#113 の `4fbbda8` で、先頭の説明に2行と `EnemyService` の require の1行が増えた。`b1b1426` は先頭の説明の2行を書き換えただけ） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）307・308 → 325・326（#134 の `160a784` で先頭の説明が1行、`2369031` で先頭の説明に9行と、`KyotenKogeki` の require・構えている将の表・減りの理由の型の説明・記録の型と初期値に8行が増えた） |

`ButaiJotai.luau`・`MinimapController.luau`・`ButaiService.luau`・`ShosaiWaku.luau`・`Minimap.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで）は、どれも変わっていない（`src/client` は変わっていない）。
`EnemyService.luau`・`JoninKotaiService.luau`・`HojuTempoService.luau`・`Tanki.luau`・`HojuTempo.luau`・`Kyoten.luau`・`KyotenKogeki.luau`（足した）とテストは、表の出典には無い（`JoninKotaiService.luau` は names.md で行を書かずに引いている）。
`2369031` で、表の出典にあるファイルを `84b61f0` と突き合わせ、行を確かめた（`84b61f0` の行の文を `2369031` の同じファイルで探し、同じ文があることを見た）。

`2369031` から `9da0aae` までに、表の出典にあるファイルのうち `KyotenService.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2085行と2106行は、#76 の `43db2e2` で GeninKotai 節の MaxKotai の注釈・KotaiFuka 節の注釈・JuyoShikii の注釈が1行ずつ増えたが、2行より後ろ（`9da0aae` の2196〜2271行）なので、ずれない（`cc2bb7e`・`9da0aae` は `Config.luau` を変えていない）。

| ファイル | `2369031` の行 → `9da0aae` の行 |
|---|---|
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）325・326 → 331・332（#134 の `9da0aae` で、先頭の説明の守備の部隊の項に、所属の拠点兵と範囲の中のほかの部隊を分けて数える3行と、補充を受ける所属の拠点兵の説明に3行が増えた） |

`ButaiService.luau` は #134 の `9da0aae` で窓口 `DamageButai` が増えたが、表の出典の477行（増援の部隊に表示名を付ける行）より後ろ（1506〜1520行）なので、ずれない。
`Haichi.luau` は `9da0aae` で開始時の所属の拠点兵を引く `Haichi.shozokuButaiOf` が増えたが、表の出典の拠点の名前（伊賀1の123〜130行、試験用ステージの162〜166行）より後ろ（341〜353行）なので、ずれない。
`ButaiJotai.luau`・`MinimapController.luau`・`FukuheiService.luau`・`ShosaiWaku.luau`・`Minimap.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `Haichi.luau` を除く24（`HikeiNoticeController.luau` から `Serifu.luau` まで）は、どれも変わっていない（`src/client` は変わっていない）。
`Appearance.luau`・`GeninKotaiService.luau`・`KotaiFukaService.luau`・`GeninKotai.luau`・`KotaiFuka.luau`・`HojuTempo.luau`・`Kyoten.luau` とテストは、表の出典には無い（`Appearance.luau` は names.md で行を書かずに引いている。`GeninKotaiService.luau` は、上の「拾った commit」の窓口と出力の行にだけある）。
`9da0aae` で、表の出典にあるファイルを `2369031` と突き合わせ、行を確かめた（`2369031` の行の文を `9da0aae` の同じファイルで探し、同じ文があることを見た）。

`9da0aae` から `e85a537` までに、表の出典にあるファイルのうち次の2つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2085行と2106行は、#181 の `78daabd` で GeninKotai 節の型に KyoyoWaku・KyoyoWariai の2行、#119 の `e85a537` で Minimap 節の型に説明と ChumokuMaxDistance・ChumokuKeepDistance の3行が増え、2090行と2111行になった（`78daabd` の GeninKotai 節の値と注釈の10行と、`e85a537` の Minimap 節の値と注釈の11行は、2行より後ろ）。

| ファイル | `9da0aae` の行 → `e85a537` の行 |
|---|---|
| `FukuheiService.luau` | 伏兵の札 219 → 227（#181 #113 の `78daabd` で、先頭の説明に4行、`GeninKotaiService` の require の1行、奇襲で交戦を始めた相手を引く表と説明の3行が増えた） |
| `MinimapController.luau` | どれも2行後ろ（「◆」169 → 171、本・糧・孤 538 → 540、苦戦の印「!」634 → 636、北 1316 → 1318、詳細の欄に書く `writeDan` の 981・982・984・986・987 → 983・984・986・988・989。#119 の `e85a537` で先頭の説明が2行増えた） |

`ButaiJotai.luau`・`ButaiService.luau`・`KyotenService.luau`・`ShosaiWaku.luau`・`Minimap.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`9da0aae` で変わった `Haichi.luau` も含む）は、どれも変わっていない（`src/client` は `MinimapController.luau` のほかは変わっていない）。
`ChumokuNidan.luau`・`MinimapService.luau`・`GeninKotaiService.luau`・`GeninKotai.luau` とテストは、表の出典には無い（`MinimapService.luau`・`GeninKotaiService.luau` は、上の「拾った commit」の窓口と出力の行にだけある）。
`e85a537` で、表の出典にあるファイルを `9da0aae` と突き合わせ、行を確かめた（`9da0aae` の行の文を `e85a537` の同じファイルで探し、同じ文があることを見た）。

`e85a537` から `c7c3f5a` までに、表の出典にあるファイルのうち次の4つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2090行と2111行は、#56 の `698002d` で GuardCamera 節の型の6行と Config の型の1行、`f913cbc` で GuardCounter 節の型の11行と Config の型の1行と、Guard 節の後ろの GuardCounter 節の値と注釈の34行が増え、2143行と2164行になった（`698002d` の GuardCamera 節の値と、#181 #113 の `6169f7a` の GeninKotai 節の注釈と、#183 の `01ed1e5`・`4250256` の NakamaTairyoku 節は、2行より後ろ）。

| ファイル | `e85a537` の行 → `c7c3f5a` の行 |
|---|---|
| `MinimapController.luau` | 「◆」171 → 176、本・糧・孤 540 → 545、苦戦の印「!」636 → 641、詳細の欄に書く `writeDan` の 983・984・986・988・989 → 988・989・991・993・994、北 1318 → 1326（#119 の `866d584` で、先頭の説明にスマホの小さい画面の5行、詳細を置く `placeShosai` の説明と判断に3行が増えた） |
| `GekihaHyoji.luau` | 撃破 327・339 はずれない。数と札に縮めた節目の文 623 → 625、連続撃破の見出し 637 → 639、節目の文を墨帯に渡す 851 → 853、撃破 1244 → 1246（#119 の `866d584` で、PC の置き場所を決める `refreshBasho` に説明と判断の2行が増えた） |
| `TouchControlsController.luau` | 攻撃 247 → 251、チャージ 252 → 256、ガード 253 → 257、奥義 258 → 262、`Hud.HikeiSumi` のタッチの札 320 → 324（#119 の `866d584` で、先頭の説明に3行と `SmallScreen` の require の1行が増えた） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 477 → 475（#114 の `2ad3569` で、先頭の説明が3行増え、岩で止める部隊を返す関数の変数と説明と、岩を横切って進んだ回数の表の5行が減った） |

`GekihaEnshutsu.luau` は #119 の `866d584` で PC の大見出しが避ける部品と置き場所の関数に `sumaho` が増えたが、表の出典の行（連続撃破の見出し 250 から節目 399 まで）より後ろ（936〜985行）なので、ずれない。
`LabelSentakuController.luau` は `866d584` で固定札の置き場所の説明に2行増え、置き場所の関数に `Ui.isSumaho()` を渡すようになったが、表の出典の行（`ead10a9` の時点の 204〜212・371・457・459行）より後ろ（484〜506行）なので、ずれない。
`ShosaiWaku.luau`（注釈だけ）と `TouchLayout.luau` は `866d584` で変わったが、表では行を書かずに引いている。
`ButaiJotai.luau`・`KyotenService.luau`・`FukuheiService.luau`・`Minimap.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau`・`TouchLayout.luau` を除く20（`HikeiNoticeController.luau` から `Serifu.luau` まで。`9da0aae` で変わった `Haichi.luau` も含む）は、どれも変わっていない（`src/client` は、`MinimapController.luau`・`GekihaHyoji.luau`・`TouchControlsController.luau`・`LabelSentakuController.luau`・`Ui.luau`・`InputController.luau`・`init.client.luau` が変わり、`GuardCameraController.luau`・`NakamaTairyokuController.luau` を足した）。
`ChumokuNidan.luau`・`SmallScreen.luau`・`TouchControls.luau`・`GuardCamera.luau`・`GuardCounter.luau`・`NakamaTairyoku.luau`・`GeninKotai.luau`・`Rakuseki.luau`・`Hoshin.luau`・`Heitansen.luau`・`Damage.luau`・`Motions.luau`・`Ui.luau`・`InputController.luau`・`GuardCameraController.luau`・`NakamaTairyokuController.luau` と、サーバーの `ActionService.luau`・`CombatService.luau`・`DamageService.luau`・`JoninKotaiService.luau`・`PlayerService.luau`・`GeninKotaiService.luau`・`RakusekiService.luau`・`HoshinService.luau`・`HeitansenService.luau`・`ZoenService.luau`・`CollisionGroups.luau`・`Hanno.luau` とテストは、表の出典には無い（`GeninKotaiService.luau`・`RakusekiService.luau` は、上の「拾った commit」の窓口と出力の行にだけある。`JoninKotaiService.luau` は names.md で行を書かずに引いている）。
`c7c3f5a` で、表の出典にあるファイルを `e85a537` と突き合わせ、行を確かめた（`e85a537` の行の文を `c7c3f5a` の同じファイルで探し、同じ文があることを見た）。

`c7c3f5a` から `a320a09` までに、表の出典にあるファイルのうち次の5つと、「範囲」の表の `Config.luau` の行がずれた（`Hikei.luau`・`LabelSentaku.luau` の落石の2行は、`80a30e3` で文が替わった。下の「直した文言」）。
「範囲」の表の `Config.luau` の2143行と2164行は、#119 の `5347911` で SmallScreen 節の型に SumahoShortSide の1行が増え、2144行と2165行になった（`5347911` の SmallScreen 節の値と注釈の5行、`5364c9b` の同じ注釈の書き換え、#181 #113 の `d34569a` の GeninKotai 節の注釈は、2行より後ろ）。

| ファイル | `c7c3f5a` の行 → `a320a09` の行 |
|---|---|
| `Hikei.luau` | 伏兵 93・94・95、落石の名前と説明 102・103 はずれない。落石の短い一文 104 → 105（`80a30e3` で文を直し、前に注釈の1行が増えた）、大火計 111・112・113 → 112・113・114、兵糧庫 120・121・123 → 121・122・124（hud.md の `KoteiFuda.Jotai.Hyoroko` の兵糧庫の名前も 120 → 121）、爆破罠 130・131・132 → 131・132・133、挑発 139・140・141 → 140・141・142、鬼神化 148・149・150 → 149・150・151、大喝 157・158・159 → 158・159・160、割合の文 185 → 186（名前・説明・短い一文の順） |
| `LabelSentaku.luau` | 軍の名前 162・163 はずれない。秘計の地点 170・171 → 172・173（`80a30e3` で落石の行を直し、前に注釈の2行が増えた）、「範囲」の表の拠点 ID の表示 522 → 524、2行目を組む 525・527 → 527・529、「耐久」546 → 548、「孤立」550 → 552、「範囲」の表の秘計の地点 ID の表示 570 → 572 |
| `LabelSentakuController.luau` | 固定札の2行目の RichText 204〜212 → 205〜213、固定札の状態の札 371 → 372、固定札の2行目を出す 457・459 → 458・460（どれも `ead10a9` の時点から `c7c3f5a` まで同じ行だった。#119 の `5364c9b` で、先頭の説明が1行増えた） |
| `TouchControlsController.luau` | 攻撃 251 → 252、チャージ 256 → 257、ガード 257 → 258、奥義 262 → 263、`Hud.HikeiSumi` のタッチの札 324 → 325（#119 の `5364c9b` で、先頭の説明が1行増えた。`5347911` は説明の書き換えだけ） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 475 → 482（#114 の `6f426ff` で、先頭の説明が3行と、岩で解いた交戦の組の数を持つ表と説明の4行が増えた） |

`MinimapController.luau` は #119 の `5347911` で先頭の説明の3行を書き換えただけで、行はずれない（「◆」176、本・糧・孤 545、苦戦の印「!」641、`writeDan` の 988・989・991・993・994、北 1326 のまま）。
`TouchLayout.luau` は `5347911`・`5364c9b` で変わったが、表では行を書かずに引いている。
`ButaiJotai.luau`・`KyotenService.luau`・`FukuheiService.luau`・`ShosaiWaku.luau`・`Minimap.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `Hikei.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau`・`TouchLayout.luau` を除く20（`HikeiNoticeController.luau` から `Serifu.luau` まで。`9da0aae` で変わった `Haichi.luau` も含む）は、どれも変わっていない（`src/client` は、`MinimapController.luau`・`TouchControlsController.luau`・`LabelSentakuController.luau`・`Ui.luau`・`GuardCameraController.luau`・`InputController.luau` が変わった）。
`SmallScreen.luau`・`GuardCamera.luau`・`GeninKotai.luau`・`Hoshin.luau`・`Rakuseki.luau`・`KosenKumi.luau`・`Tanki.luau`・`Ui.luau`・`GuardCameraController.luau`・`InputController.luau` と、サーバーの `ActionService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HoshinService.luau`・`JoninService.luau`・`RakusekiService.luau`・`ZoenService.luau` とテストは、表の出典には無い（`GeninKotaiService.luau`・`GundanService.luau`・`RakusekiService.luau`・`ZoenService.luau` は、上の「拾った commit」の窓口と出力の行にだけある）。
`a320a09` で、表の出典にあるファイルを `c7c3f5a` と突き合わせ、行を確かめた（`c7c3f5a` の行の文を `a320a09` の同じファイルで探し、同じ文があることを見た。落石の2行は直した文で探した）。

`a320a09` から `bdfb6fe` までに、表の出典にあるファイルのうち次の8つと、「範囲」の表の `Config.luau` の行がずれた（`Hikei.luau` の伏兵の説明と短い一文は `86f8b64` で文が替わり、`FukuheiService.luau`・`BakuhawanaService.luau` の札の行は消えた。下の「直した文言」「消した文言」）。
「範囲」の表の `Config.luau` の2144行と2165行は、#116 の `93a80ea` で Bakuhawana 節の型に Enshutsu の1行と演出の型 `BakuhawanaEnshutsu`（21行）、#134 の `295583a` で Butai 節の型に説明と HeisuBairitsu の2行、#113 の `264a60f` で Fukuhei 節の型に SecchiKinshiRadius の1行、#113 #116 の `86f8b64` で Minimap 節の型に説明と ShikakeKyochoTime・ShikakeKyochoScale の3行、#113 の `bdfb6fe` で Fukuhei 節の型に AtozusariTime・AtozusariSpeed・AtozusariRange の3行が増え、2175行と2196行になった（どの commit の値と注釈も、2行より後ろ）。

| ファイル | `a320a09` の行 → `bdfb6fe` の行 |
|---|---|
| `Hikei.luau` | 伏兵の名前 93 → 95（#113 の `264a60f` で、失敗の理由の型と並びに NearTeki の2行が増えた）、伏兵の説明と短い一文 94・95 → 97・98（#113 #116 の `86f8b64` で文を直し、前に注釈の1行が増えた）、落石 102・103・105 → 105・106・108、大火計 112・113・114 → 115・116・117、兵糧庫 121・122・124 → 124・125・127（hud.md の `KoteiFuda.Jotai.Hyoroko` の兵糧庫の名前も 121 → 124）、爆破罠 131・132・133 → 134・135・136、挑発 140・141・142 → 143・144・145、鬼神化 149・150・151 → 152・153・154、大喝 158・159・160 → 161・162・163、割合の文 186 → 189（名前・説明・短い一文の順） |
| `HikeiNotice.luau` | 失敗の理由 31〜39 はずれない。見出しの「秘計」68 → 70、発動 74 → 76、打ち消し 76 → 78、期限切れ 78 → 80、理由の無い失敗 81 → 83（#113 の `264a60f` で、失敗の理由の表に注釈と `NearTeki` の2行が増えた。足した `NearTeki` は41行） |
| `LabelSentaku.luau` | 軍の名前 162・163 → 178・179、秘計の地点 172・173 → 188・189、「範囲」の表の拠点 ID の表示 524 → 566、2行目を組む 527・529 → 569・571、「耐久」548 → 590、「孤立」552 → 594、「範囲」の表の秘計の地点 ID の表示 572 → 614（#119 の `d6fc3eb` で、先頭の説明に13行と名札の種類の型の3行、スマホの小さい画面で名札の候補を除く `sumahoDasu`・`sumahoKohoOf` と説明の26行が増えた） |
| `LabelSentakuController.luau` | 固定札の2行目の RichText 205〜213 → 215〜223、固定札の状態の札 372 → 382、固定札の2行目を出す 458・460 → 468・470（#119 の `d6fc3eb` で、先頭の説明に5行と、兵糧庫の札を探す名前の値と説明の5行が増えた） |
| `MinimapController.luau` | 「◆」176 → 191、本・糧・孤 545 → 564、苦戦の印「!」641 → 660、詳細の欄に書く `writeDan` の 988・989・991・993・994 → 1085・1086・1088・1090・1091、北 1326 → 1424（#113 #116 の `86f8b64` で、先頭の説明と、仕掛けた秘計の×の値・部品・描き方が増えた） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 482 → 496（#113 #116 の `86f8b64` で、潜んでいる伏兵部隊を複製しない説明と処理が増えた） |
| `HyorokoService.luau` | 兵糧庫の札（hud.md の `Senjo.Hyoroko`。`210076b` から `a320a09` まで92行）92 → 93（#119 の `d6fc3eb` で、先頭の説明が1行増えた） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）331・332 → 332・333（#113 の `bdfb6fe` で、先頭の説明が1行増えた） |

`FukuheiService.luau` の伏兵部隊の札（`a320a09` の227行。`7787ae0` の報告で残したずれ）は、#113 の `0f207bc` で228行、`264a60f` で233行にずれ、`86f8b64` で消えた（下の「消した文言」）。
`BakuhawanaService.luau` の爆破罠の札（`a320a09` の133行）は、#116 の `93a80ea` で138行にずれ、`86f8b64` で消えた。
`Haichi.luau` は #134 の `295583a` で兵数に倍率を掛ける `heisuOf`・`shokiHeiryokuOf` が変わったが、表の出典の拠点の名前（伊賀1の123〜130行、試験用ステージの162〜166行）は、ずれない。
`TouchLayout.luau` は `be45d29` で変わったが、表では行を書かずに引いている。
`ButaiJotai.luau`・`ShosaiWaku.luau`・`Minimap.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `Hikei.luau`・`HikeiNotice.luau`・`LabelSentaku.luau`・`LabelSentakuController.luau`・`BakuhawanaService.luau`・`Haichi.luau`・`TouchLayout.luau` を除く18（`HikeiNoticeController.luau` から `Serifu.luau` まで）は、どれも変わっていない（`src/client` は、`MinimapController.luau`・`LabelSentakuController.luau`・`HikeiMejirushiController.luau`・`Ui.luau`・`init.client.luau` が変わり、`BakuhatsuController.luau` を足した）。
`SmallScreen.luau`・`Tanki.luau`・`Rakuseki.luau`・`Fukuhei.luau`・`HikeiHandan.luau`・`Gundan.luau`・`RemoteSchema.luau`・`BakuhatsuEnshutsu.luau`・`Shikake.luau`・`Atozusari.luau`・`HikeiMejirushiController.luau`・`Ui.luau`・`init.client.luau`・`BakuhatsuController.luau`（足した4つを含む）と、サーバーの `ActionService.luau`・`EnemyService.luau`・`GundanService.luau`・`HikeiHandanService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`MinimapService.luau`・`RakusekiService.luau` とテストは、表の出典には無い（`FukuheiService.luau`・`BakuhawanaService.luau`・`GundanService.luau`・`HikeiHandanService.luau`・`JoninService.luau`・`MinimapService.luau` は、上の「拾った commit」と「対象外にしたもの」の窓口と出力の行にだけある。`JoninKotaiService.luau` は names.md で行を書かずに引いている）。
`bdfb6fe` で、表の出典にあるファイルを `a320a09` と突き合わせ、行を確かめた（`a320a09` の行の文を `bdfb6fe` の同じファイルで探し、同じ文があることを見た。伏兵の説明と短い一文は直した文で探した）。

`bdfb6fe` から `c79a288` までに、表の出典にあるファイルのうち次の2つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、#113 の `281e267` で Fukuhei 節の TsuigekiRadius の注釈が2行増えたが、2行より後ろ（`c79a288` の3145〜3147行）なので、ずれない。

| ファイル | `bdfb6fe` の行 → `c79a288` の行 |
|---|---|
| `MinimapController.luau` | どれも2行後ろ（「◆」191 → 193、本・糧・孤 564 → 566、苦戦の印「!」660 → 662、詳細の欄に書く `writeDan` の 1085・1086・1088・1090・1091 → 1087・1088・1090・1092・1093、北 1424 → 1426。#113 #116 の `724feaf` で、先頭の説明の仕掛けた秘計の×の重ね方が2行増えた。`abcbb8f` の照らし直しで範囲の外として次に回したずれ） |
| `LabelSentakuController.luau` | どれも1行後ろ（固定札の2行目の RichText 215〜223 → 216〜224、固定札の状態の札 382 → 383、固定札の2行目を出す 468・470 → 469・471。#119 の `4ba8f7e` で、先頭の説明が1行増えた。同じ commit と `0d8e48d` で足した兵糧庫の札を見張る `watchHyorokoFuda`（`c79a288` の657〜688行）と呼び出し（894行）は、表の出典の行より後ろ） |

`ButaiJotai.luau`・`ButaiService.luau`・`KyotenService.luau`・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `LabelSentakuController.luau` を除く24（`HikeiNoticeController.luau` から `Serifu.luau` まで）は、どれも変わっていない（`src/client` は、`MinimapController.luau`・`LabelSentakuController.luau` だけが変わった）。
`Atozusari.luau`・`MichiShoheki.luau` と、サーバーの `DaikakeiService.luau`・`FukuheiService.luau`・`HaichiService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`MichiShohekiService.luau`・`MinimapService.luau` とテストは、表の出典には無い（`FukuheiService.luau`・`JoninService.luau`・`MinimapService.luau` は、上の「拾った commit」と「対象外にしたもの」と「消した文言」の窓口と出力と消した札の行にだけある。`JoninKotaiService.luau` は names.md で行を書かずに引いている）。
`c79a288` で、表の出典にあるファイルを `bdfb6fe` と突き合わせ、行を確かめた（`bdfb6fe` の行の文を `c79a288` の同じファイルで探し、同じ文があることを見た）。

`c79a288` から `d720ceb` までに、表の出典にあるファイルのうち次の2つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。

| ファイル | `c79a288` の行 → `d720ceb` の行 |
|---|---|
| `LabelSentaku.luau` | どれも1行後ろ（軍の名前 178・179 → 179・180、秘計の地点 188・189 → 189・190、「範囲」の表の拠点 ID の表示 566 → 567、2行目を組む 569・571 → 570・572、「耐久」590 → 591、「孤立」594 → 595、「範囲」の表の秘計の地点 ID の表示 614 → 615。#124 の `3de54c1` で、先頭の説明が1行増えた。#114 の `0bc9ffd` は先頭の説明を行の数を変えずに書き直し、足した `LabelSentaku.tsukaeru`（`d720ceb` の627〜645行）は表の出典の行より後ろ） |
| `LabelSentakuController.luau` | どれも4行後ろ（固定札の2行目の RichText 216〜224 → 220〜228、固定札の状態の札 383 → 387、固定札の2行目を出す 469・471 → 473・475。#124 の `3de54c1` で、先頭の説明に3行と `MichiShoheki` の require の1行が増えた。#114 の `0bc9ffd` は先頭の説明を行の数を変えずに書き直し、足した岩を読む `iwaOf`（`d720ceb` の694〜709行）と呼び出し（741・859行）は表の出典の行より後ろ） |

`ButaiService.luau` は #181 の `55f1f16` で注釈を行の数を変えずに書き換えただけで、表の出典の496行（増援の部隊に表示名を付ける行）はずれない。
`ButaiJotai.luau`・`KyotenService.luau`・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `LabelSentaku.luau`・`LabelSentakuController.luau` を除く23（`HikeiNoticeController.luau` から `Serifu.luau` まで）は、どれも変わっていない（`src/client` は、`LabelSentakuController.luau` だけが変わった）。
`ActionState.luau`・`Fukuhei.luau`・`Gundan.luau`・`Hoshin.luau`・`MichiShoheki.luau`・`Zoen.luau` と、サーバーの `FukuheiService.luau`・`GundanService.luau`・`HoshinService.luau`・`JoninService.luau`・`MichiShohekiService.luau`・`RakusekiService.luau`・`ZoenService.luau` とテストは、表の出典には無い（サーバーの7つは、上の「拾った commit」と「対象外にしたもの」と「消した文言」の窓口と出力と判断と消した札の行にだけある）。
`d720ceb` で、表の出典にあるファイルを `c79a288` と突き合わせ、行を確かめた（`c79a288` の行の文を `d720ceb` の同じファイルで探し、同じ文があることを見た）。

`d720ceb` から `16245b4` までに、表の出典にあるファイルのうち次の1つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。

| ファイル | `d720ceb` の行 → `16245b4` の行 |
|---|---|
| `TouchControlsController.luau` | どれも9行後ろ（攻撃 252 → 261、チャージ 257 → 266、ガード 258 → 267、奥義 263 → 272、`Hud.HikeiSumi` のタッチの札 325 → 334。#56 の `bc75f79` で、先頭の説明に3行と `GuiService` の取り出しの1行、ボタンの見た目を決める `refreshLook` に押している指を数えて Attribute の `Yubi` に書く5行が増えた。同じ commit で足した、窓の焦点とメニューで指を離す2行（`16245b4` の604・605行）は、表の出典の行より後ろ） |

`ButaiJotai.luau`・`ButaiService.luau`・`KyotenService.luau`・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `TouchControlsController.luau` を除く24（`HikeiNoticeController.luau` から `Serifu.luau` まで。`LabelSentaku.luau`・`LabelSentakuController.luau` を含む）は、どれも変わっていない（`src/client` は、`InputController.luau`・`TouchControlsController.luau` だけが変わった）。
`ActionState.luau`・`Atozusari.luau`・`Damage.luau`・`Fukuhei.luau`・`Hoshin.luau`・`InputHolders.luau`（足した）・`KinkyuKaihi.luau`・`Zoen.luau`・`ZoenMachi.luau`（足した）と、クライアントの `InputController.luau`、サーバーの `ActionService.luau`・`DamageService.luau`・`FukuheiService.luau`・`GundanService.luau`・`HoshinService.luau`・`RakusekiService.luau`・`ZoenService.luau` とテストは、表の出典には無い（`InputController.luau` とサーバーの7つは、上の「拾った commit」と「対象外にしたもの」と「消した文言」の窓口と出力と判断と消した札の行にだけある）。
`16245b4` で、表の出典にあるファイルを `d720ceb` と突き合わせ、行を確かめた（`d720ceb` の行の文を `16245b4` の同じファイルで探し、同じ文があることを見た）。

`16245b4` から `a6d1bfa` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、#114 の `4908a26` で Fukuhei 節の TsuigekiTimeout の注釈が1行増えたが、2行より後ろ（`a6d1bfa` の3149〜3151行）なので、ずれない。
`ButaiJotai.luau`・`ButaiService.luau`・`KyotenService.luau`・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`LabelSentaku.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau` を含む）は、どれも変わっていない（`src/client` は、`InputController.luau` だけが変わった）。
`ActionState.luau`・`Actions.luau`・`Fukuhei.luau`・`KinkyuKaihi.luau`・`MichiShoheki.luau`・`Tanki.luau` と、クライアントの `InputController.luau`、サーバーの `ActionService.luau`・`FukuheiService.luau`・`JoninService.luau` とテストは、表の出典には無い（`InputController.luau` とサーバーの3つは、上の「拾った commit」と「対象外にしたもの」と「消した文言」の窓口と出力と判断と消した札の行にだけある）。
`a6d1bfa` で、表の出典にあるファイルを `16245b4` と突き合わせ、行を確かめた（`16245b4` の行の文を `a6d1bfa` の同じファイルで探し、同じ文があることを見た）。

`a6d1bfa` から `299ca05` までに、表の出典にあるファイルのうち次の1つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。

| ファイル | `a6d1bfa` の行 → `299ca05` の行 |
|---|---|
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 496 → 497（#113 の `299ca05` で、先頭の説明の増援の部隊の項が1行増えた） |

`ButaiJotai.luau`・`KyotenService.luau`・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`LabelSentaku.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau` を含む）は、どれも変わっていない（`src/client` は変わっていない）。
`Fukuhei.luau` と、サーバーの `FukuheiService.luau` とテストは、表の出典には無い（`FukuheiService.luau` は、上の「拾った commit」と「対象外にしたもの」と「消した文言」の窓口と判断と消した札の行にだけある）。
`299ca05` で、表の出典にあるファイルを `a6d1bfa` と突き合わせ、行を確かめた（`a6d1bfa` の行の文を `299ca05` の同じファイルで探し、同じ文があることを見た。`ButaiService.luau` は1行後ろで見つけた）。

`299ca05` から `3558c8c` までに、表の出典にあるファイルのうち次の3つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。

| ファイル | `299ca05` の行 → `3558c8c` の行 |
|---|---|
| `GekihaHyoji.luau` | 撃破 327・339、数と札に縮めた節目の文 625、連続撃破の見出し 639、節目の文を墨帯に渡す 853 はずれない。撃破 1246 → 1251（#182 の `743af5f` で、撃破数が変わったときの `onGekihasu` に、途切れたら札を消す3行と、説明の1行と、`observe` の呼び出しを折り返した1行が増えた） |
| `GekihaEnshutsu.luau` | どれも1行後ろ（連続撃破の見出し 250 → 251、漢数字 334・336 → 335・337、加算の「+{N}」362 → 363、確認用の「{見出し} {count}」367 → 368、千人撃破など 392・395・397 → 393・396・398、節目 399 → 400。#182 の `743af5f` で先頭の説明が1行増えた。`observe` の書き換えは表示の文より後ろ） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）332・333 → 334・335（#134 の `38e09ec` で、先頭の説明が2行増えた。`tick` の2行は後ろ） |

`ButaiJotai.luau`・`ButaiService.luau`（増援の部隊に表示名を付ける行は497行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `GekihaHyoji.luau`・`GekihaEnshutsu.luau` を除く23（`HikeiNoticeController.luau` から `Serifu.luau` まで。`LabelSentaku.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau` を含む）は、どれも変わっていない（`src/client` は、`GekihaHyoji.luau` だけが変わった）。
`MichiShoheki.luau` と、サーバーの `ActionService.luau` とテストは、表の出典には無い（`ActionService.luau` は、上の「対象外にしたもの」の窓口と出力と判断の行にだけある）。
`3558c8c` で、表の出典にあるファイルを `299ca05` と突き合わせ、行を確かめた（`299ca05` の行の文を `3558c8c` の同じファイルで探し、同じ文があることを見た。`GekihaHyoji.luau` の撃破の1246行は5行後ろ、`GekihaEnshutsu.luau` は1行後ろ、`KyotenService.luau` は2行後ろで見つけた）。

`3558c8c` から `5c89cb4` までに、表の出典にあるファイルのうち次の3つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。

| ファイル | `3558c8c` の行 → `5c89cb4` の行 |
|---|---|
| `GekihaEnshutsu.luau` | 連続撃破の見出し 251 → 254（#182 の `37f97bc` で、先頭の説明が2行と、置き場所の型の説明が1行増えた）。漢数字 335・337 → 334・336、加算の「+{N}」363 → 362、確認用の「{見出し} {count}」368 → 367、千人撃破など 393・396・398 → 392・395・397、節目 400 → 399（同じ commit で、さらにタッチの配置の大見出しだけに使った読める下限の値 `FUSHIME_TEXT_MIN` と上端の割合 `TOUCH_MIGI_TOP` の4行が消えた。`touchBashoOf` の書き換えは表示の文より後ろ） |
| `Saishutsugeki.luau` | `Hud.Hogo.*` 796・788 → 867・859（#179 の `20661ef` で、先頭の説明に4行、予約が解けるのを待つ人を判定し直す `machiKaijo` とその説明・結果と依る値の型（`YoyakuMachi`・`reserved`・`same`）に23行、出現し直しの手順（`fukki`）の予約を待つ・別の試合・エラーの扱いと返す表の書き方に44行が増えた） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 497 → 506（#114 の `4e8fdb4` で、先頭の説明に壁を挟んだ部隊の5行と、壁で解いた組の数と最後の相手の表とその説明の4行が増えた） |

`ButaiJotai.luau`・`KyotenService.luau`（「消した文言」の `labelOf` は334・335行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `GekihaEnshutsu.luau`・`Saishutsugeki.luau` を除く23（`HikeiNoticeController.luau` から `Serifu.luau` まで。`GekihaHyoji.luau`（撃破の1251行など）・`HUDController.luau`（`Hud.Hogo.*` を出す行）・`LabelSentaku.luau`・`LabelSentakuController.luau`・`TouchControlsController.luau` を含む）は、どれも変わっていない（`src/client` は変わっていない）。
`Heitansen.luau`・`Rakuseki.luau`・`Tanki.luau` と、サーバーの `FukuheiService.luau`・`HeitansenService.luau`・`HonjinBunriService.luau`・`JoninService.luau`・`RakusekiService.luau`・`SaishutsugekiService.luau` とテストは、表の出典には無い（サーバーの6つは、上の「拾った commit」と「対象外にしたもの」と「消した文言」の窓口と出力と判断と消した札の行にだけある）。
`5c89cb4` で、表の出典にあるファイルを `3558c8c` と突き合わせ、行を確かめた（`3558c8c` の行の文を `5c89cb4` の同じファイルで探し、同じ文があることを見た。`GekihaEnshutsu.luau` の連続撃破の見出しは3行後ろ、漢数字から節目までは1行前、`Saishutsugeki.luau` は71行後ろ、`ButaiService.luau` は9行後ろで見つけた）。

`5c89cb4` から `d15ceb2` までに、表の出典にあるファイルのうち次の2つの行がずれた（文言は同じ。足した奪回の行は上の「拾った commit」と下の「足した文言」）。
「範囲」の表の `Config.luau` の2175行と2196行は、#76 の `ff07901` で KotaiFuka 節の注釈の1行を書き換えただけなので、ずれない。

| ファイル | `5c89cb4` の行 → `d15ceb2` の行 |
|---|---|
| `ButaiJotai.luau` | 「◆」184 → 185、苦戦・交戦終了 187・188 → 188・189、守備の部隊名の結び 191 → 192、増援の部隊名の結び 193 → 194、軍団の状態の札 199〜202・206・209・210 → 200〜203・207・210・211、突撃の札 205 → 206、中断の理由 218-221 → 219-222、軍団の待つ理由 226-229 → 227-230、再編中・再編・選び直し中 233・234・236 → 234・235・237、再出撃待ち・再出撃不可 239・240 → 240・241、兵力・部隊なし 243・244 → 244・245、動きの理由 250-256 → 251-257（奪回は260行に足した）、迎え撃ちの頭 259 → 263、待つ理由 277-284 → 283-290、部隊名 376・378・380 → 382・384・386、「範囲」の表の部隊 ID 382 → 388、増援の部隊名を組む 387 → 393、軍団の状態の2行目 422・428・435 → 428・434・441、再出撃不可・再出撃待ちを書く 447・450 → 453・456、待機の括弧の形 492 → 498、守備の2行目 504 → 510、2行目 512・537・539 → 518・543・545、迎え撃ちの2行目 531 → 537、待機 547 → 558、兵力の行 578 → 589、士気 601 → 612、部隊を失った上忍 627・630・645・647・650・665 → 638・641・656・658・661・676、首領の段 672〜680 → 683〜691（士気 678 → 689）（#102 の `1a93998` で、先頭の説明が1行、動きの理由の奪回とその説明が3行、上忍の動きのコードの説明が1行と奪回が1行、拠点の中にとどまる奪回の待機を組む2行目が5行増えた） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 506 → 507（#102 の `76a9e2c` で、行き先の名前を返す `ikisakiOf` の説明が1行増えた。足した `setGeigekiAite` は表示名の行より後ろ） |

`KyotenService.luau`（「消した文言」の `labelOf` は334・335行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`64e1182` で注釈の1行を書き換えた `GekihaHyoji.luau`（撃破の1251行など）と、`faffb2e` で変わったが表では行を書かずに引いている `TouchLayout.luau` を含む）は、行がずれていない（`src/client` は `GekihaHyoji.luau` の注釈の1行と `NakamaTairyokuController.luau` だけが変わった）。
`Hoshin.luau`・`TankiSenjo.luau`（足した）・`Tanki.luau`・`Atozusari.luau`・`Kotaisen.luau`・`Trajectory.luau`・`NakamaTairyokuController.luau` と、サーバーの `Hanno.luau`・`HoshinService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`KishinkaService.luau` とテストは、表の出典には無い（サーバーの `HoshinService.luau`・`JoninKotaiService.luau`・`JoninService.luau` は、上の「拾った commit」と「対象外にしたもの」の窓口と判断の行にだけある）。
`d15ceb2` で、表の出典にあるファイルを `5c89cb4` と突き合わせ、行を確かめた（`5c89cb4` の行の文を `d15ceb2` の同じファイルで探し、同じ文があることを見た。`ButaiJotai.luau` は1行後ろから11行後ろ、`ButaiService.luau` は1行後ろで見つけた）。

`d15ceb2` から `3987c00` までに、表の出典にあるファイルのうち次の2つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。

| ファイル | `d15ceb2` の行 → `3987c00` の行 |
|---|---|
| `ButaiJotai.luau` | 「◆」185 → 187、苦戦・交戦終了 188・189 → 190・191、守備の部隊名の結び 192 → 194、増援の部隊名の結び 194 → 196、軍団の状態の札 200〜203・207・210・211 → 202〜205・209・212・213、突撃の札 206 → 208、中断の理由 219-222 → 221-224、軍団の待つ理由 227-230 → 229-232、再編中・再編・選び直し中 234・235・237 → 236・237・239、再出撃待ち・再出撃不可 240・241 → 242・243、兵力・部隊なし 244・245 → 246・247、動きの理由 251-257 → 253-259、奪回 260 → 262、迎え撃ちの頭 263 → 274、待つ理由 283-290 → 294-301、部隊名 382・384・386 → 393・395・397、「範囲」の表の部隊 ID 388 → 399、増援の部隊名を組む 393 → 404、軍団の状態の2行目 428・434・441 → 439・445・452、再出撃不可・再出撃待ちを書く 453・456 → 464・467、待機の括弧の形 498 → 509、守備の2行目 510 → 521、2行目 518・543・545 → 529・554・556、迎え撃ちの2行目 537 → 548、拠点の中にとどまる奪回の待機の2行目 556 → 568（攻略・再接続・突破・奪回の待機を組む行にまとめた）、待機 558 → 570、兵力の行 589 → 601、士気 612 → 624、部隊を失った上忍 638・641・656・658・661・676 → 650・653・668・670・673・688、首領の段 683〜691 → 695〜703（士気 689 → 701）（#102 の `d5ec737` で、先頭の説明が2行、動きの理由の後ろに相手の拠点を攻める理由の組 `NAKA_SEME` とその説明が9行、拠点の中にとどまって攻める待機を組む分岐の説明が1行増えた） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 507 → 512（#102 の `b438540` で、先頭の説明が3行と、単騎の上忍の数を引く関数の変数とその説明が2行増えた。足した `setTankiSuProvider`・`kosenAiteSuOf` は表示名の行より後ろ） |

`KyotenService.luau`（「消した文言」の `labelOf` は334・335行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`587125a` で注釈だけが変わった `TouchLayout.luau` と、`GekihaHyoji.luau`（撃破の1251行など）を含む）は、行がずれていない（`src/client` は変わっていない）。
`Kosen.luau`・`Tanki.luau`・`TankiSenjo.luau`・`Atozusari.luau` と、サーバーの `JoninService.luau`・`JoninKotaiService.luau` とテストは、表の出典には無い（サーバーの2つは、上の「対象外にしたもの」の窓口と判断の行にだけある）。
`3987c00` で、表の出典にあるファイルを `d15ceb2` と突き合わせ、行を確かめた（`d15ceb2` の行の文を `3987c00` の同じファイルで探し、同じ文があることを見た。`ButaiJotai.luau` は2行後ろから12行後ろ、`ButaiService.luau` は5行後ろで見つけた。拠点の中の奪回の待機の556行は、`d5ec737` で `{idou} → {mokuhyo}` の568行に書き換わった）。

`3987c00` から `a3fb2eb` までに、表の出典にあるファイルのうち次の2つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。

| ファイル | `3987c00` の行 → `a3fb2eb` の行 |
|---|---|
| `ButaiJotai.luau` | 「◆」187 → 189、苦戦・交戦終了 190・191 → 192・193、守備の部隊名の結び 194 → 196、増援の部隊名の結び 196 → 198、軍団の状態の札 202〜205・209・212・213 → 204〜207・211・214・215、突撃の札 208 → 210、中断の理由 221-224 → 223-226、軍団の待つ理由 229-232 → 231-234、再編中・再編・選び直し中 236・237・239 → 238・239・241、再出撃待ち・再出撃不可 242・243 → 244・245、兵力・部隊なし 246・247 → 248・249、動きの理由 253-259 → 255-261、奪回 262 → 264、迎え撃ちの頭 274 → 278、待つ理由 294-301 → 298-305、部隊名 393・395・397 → 397・399・401、「範囲」の表の部隊 ID 399 → 403、増援の部隊名を組む 404 → 408、軍団の状態の2行目 439・445・452 → 443・449・456、再出撃不可・再出撃待ちを書く 464・467 → 468・471、待機の括弧の形 509 → 513、守備の2行目 521 → 525、2行目 529・554・556 → 533・558・560、迎え撃ちの2行目 548 → 552、拠点の中にとどまる待機の2行目 568 → 574（攻略・再接続・突破・奪回に救援を足した `NAKA_TSUZUKE` の分岐）、待機 570 → 576、兵力の行 601 → 607、士気 624 → 630、部隊を失った上忍 650・653・668・670・673・688 → 656・659・674・676・679・694、首領の段 695〜703 → 701〜709（士気 701 → 707）（#102 の `e90ec0b` で、先頭の説明が2行、`NAKA_SEME` から呼び直した `NAKA_TSUZUKE` の説明が1行と救援の `Kyuen` が1行、拠点の中にとどまる待機を組む分岐の説明が2行増えた） |
| `ButaiService.luau` | 増援の部隊に表示名を付ける行 512 → 513（#102 の `684223b` で、先頭の説明が1行増えた。足した `kirikomiOf` は表示名の行より後ろ） |

`KyotenService.luau`（「消した文言」の `labelOf` は334・335行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`TouchLayout.luau` と、`GekihaHyoji.luau`（撃破の1251行など）を含む）は、行がずれていない（`src/client` は変わっていない）。
`Kosen.luau`・`Tanki.luau`・`TankiSenjo.luau`・`Atozusari.luau` と、サーバーの `FukuheiService.luau`・`JoninService.luau` とテストは、表の出典には無い（サーバーの2つは、上の「拾った commit」と「対象外にしたもの」と「消した文言」の窓口と判断と消した札の行にだけある）。
`a3fb2eb` で、表の出典にあるファイルを `3987c00` と突き合わせ、行を確かめた（`3987c00` の行の文を `a3fb2eb` の同じファイルで探し、同じ文があることを見た。`ButaiJotai.luau` は2行後ろから6行後ろ、`ButaiService.luau` は1行後ろで見つけた。拠点の中の待機の568行は、`e90ec0b` で `NAKA_SEME` を `NAKA_TSUZUKE` に呼び直した分岐の574行にある）。

`a3fb2eb` から `771357b` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、#110 #109 の `efcf7c9` で Stage 節の Heiryoku の行末の注釈（1095行）を書き換えただけで行の数が変わらないので、ずれない。
`ButaiJotai.luau` は、#181 #114 の `c302fd1` で `GundanInput` の軍団の状態のコードの注釈の1行（124行）を書き換えただけなので、表で引く行（上の `a3fb2eb` の行。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行）はずれない。
`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）・`KyotenService.luau`（「消した文言」の `labelOf` は334・335行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`TouchLayout.luau` と、`GekihaHyoji.luau`（撃破の1251行など）を含む）は、どれも変わっていない（`src/client` は変わっていない）。
`Kotaisen.luau`・`OugiHatsudo.luau` と、サーバーの `ActionService.luau`・`CombatService.luau`・`EnemyService.luau`・`GundanService.luau`・`JoninKotaiService.luau`・`StageService.luau`・`ZoenService.luau` とテストは、表の出典には無い（行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` と `66675f3` の `StageService.luau:376` だけで、どちらもその commit の時点の行である）。
`771357b` で、表の出典にあるファイルを `a3fb2eb` と突き合わせ、行を確かめた（`a3fb2eb` の行の文を `771357b` の同じファイルで探し、同じ文があることを見た）。

`771357b` から `f23885f` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、`Config.luau` が変わっていないので、ずれない。
`ButaiJotai.luau`（表で引く行は上の `a3fb2eb` の行のまま。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行）・`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）・`KyotenService.luau`（「消した文言」の `labelOf` は334・335行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`Minimap.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`TouchLayout.luau` と、`GekihaHyoji.luau`（撃破の1251行など）を含む）は、どれも変わっていない（`src/client` は変わっていない）。
変わった16のファイル（テストを除く）のうち、`EnemyService.luau`・`GeninKotaiService.luau`・`GundanService.luau`・`HonjinBunriService.luau`・`JoninKotaiService.luau`・`JoninService.luau`・`SelectionService.luau`・`SenkyoSerifuService.luau`・`ZoenService.luau` と、`Ground.luau`・`Jittaikaken.luau`・`Jonin.luau`・`KaoGraphic.luau`・`Kotaisen.luau`・`Zoen.luau` は、表の出典に無い（行の番号つきで引いているのは、上の「拾った commit」の `6abb4d9` の `GeninKotaiService.luau` と `dd6b51b` の `JoninService.luau` の行だけで、どちらもその commit の時点の行である。names.md は `Jonin.luau`・`JoninKotaiService.luau` を、hud.md は `GundanService.luau` を、行の番号なしで説明に引くだけ）。
`SenkyoSerifu.luau` は「範囲」の表に行の番号なしで引き、冒頭の注釈が1行増えただけなので、発火の表の38は変わらない。
`f23885f` で、表の出典にあるファイルが `771357b` から変わっていないことを `git diff` で確かめた。

`f23885f` から `9b64b6f` までに、表の出典にあるファイルのうち次の1つと、「範囲」の表の `Config.luau`・`Serifu.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2175行と2196行は、#91 の `9b64b6f` で型の説明（`KataDef` の `Saegirareru` とその説明）に3行増えて、2178行と2199行になった（同じ commit の Kata 節の手裏剣打ちと衝撃波の注釈の書き換えと印の2行は、2行より後ろの2494〜2537行）。
「範囲」の表の台詞（`Serifu.luau:14-60`。`fb600bc` から17〜67行）は、#125 の `d34df4b` で先頭の説明に2行増えて、19〜69行になった（台詞の数は42のまま。討ち取りの台詞 `Uchitori` は24行から26行。足した順番待ちの関数は台詞の表より後ろ）。

| ファイル | `f23885f` の行 → `9b64b6f` の行 |
|---|---|
| `Shohai.luau` | selection.md の `Selection.Shutsugeki.SoloShibo` の文（`SOLO_SHIBO_SETSUMEI`）84 → 96（#109 #127 の `686e0dc` で、勝ちか負けの理由を並べる `reasonsOf` とその説明の12行が増えた） |

`DaikatsuService.luau` は、#123 #128 #135 #102 の `59048c0` で先頭の説明の1行（16行）を書き換えただけなので、hud.md の `Senjo.Doyo` の145行はずれない。
`Minimap.luau` は、#119 #94 の `1bd600e` で注釈が書き換わって行の数も変わったが、`35e5a2b` で所在の2行を消してから表で行を書いて引く行は無い。
`ButaiJotai.luau`（表で引く行は上の `a3fb2eb` の行のまま。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行）・`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）・`KyotenService.luau`（「消した文言」の `labelOf` は334・335行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`ShosaiWaku.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `Serifu.luau` を除く24（`HikeiNoticeController.luau` から `TouchLayout.luau` まで。`GekihaHyoji.luau`（撃破の1251行など）を含む）は、どれも変わっていない（`src/client` は `SerifuController.luau` だけが変わった）。
変わった14のファイル（テストを除く）のうち、クライアントの `SerifuController.luau`、サーバーの `ChohatsuService.luau`・`HikeiHandanService.luau`・`JoninKotaiService.luau`・`KishinkaService.luau`・`SerifuService.luau`・`StageService.luau` と、`ChumokuNidan.luau`・`Kata.luau` は、表の出典に行の番号つきで無い（`StageService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `66675f3` の `StageService.luau:376` だけで、その commit の時点の行である。names.md は `JoninKotaiService.luau` を、hud.md は `ChumokuNidan.luau` を、行の番号なしで説明に引くだけ）。
`9b64b6f` で、表の出典にあるファイルを `f23885f` と突き合わせ、行を確かめた（`f23885f` の行の文を `9b64b6f` の同じファイルで探し、同じ文があることを見た。`Shohai.luau` は12行後ろ、`Config.luau` の2行は3行後ろ、`Serifu.luau` の台詞は2行後ろで見つけた。`DaikatsuService.luau` の145行は同じ行にある）。

`9b64b6f` から `3f05891` までに、表の出典にあるファイルのうち次の3つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2178行と2199行は、#119 の `6fd1338` で Minimap 節の ChumokuDelay の説明が1行増えた（3567行）だけなので、ずれない。「範囲」の表の台詞（`Serifu.luau` の19〜69行）も、`Serifu.luau` が変わっていないので、ずれない。

| ファイル | `9b64b6f` の行 → `3f05891` の行 |
|---|---|
| `SelectionController.luau` | selection.md の見出し 132 → 133、見出しの右の操作の案内の決定・戻る・出撃へ 135・136・137 → 136・137・138（#131 の `4b7494a` で、先頭の説明が1行増えた。足した `shouldShow` と拒否を捨てる行は後ろ。`210076b` から `9b64b6f` までは変わっていない） |
| `HikeiSection.luau` | hikei-tokugi.md の案内 63 → 70、見出し 182 → 189、読み込み中 236 → 243、読めなかった 239 → 246、ほかの人が選んだ札 270 → 278（#144 #131 の `3f05891` で、先頭の説明に1行、ボタン表記の関数と案内の関数にタッチの分岐の3行ずつ、札の表記を一度引く1行が増えた。本人が選んだ札の267行は、同じ commit で書き換わったので、表の出典を275行にした（下の「直した文言」）。`210076b` から `9b64b6f` までは変わっていない） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）334・335 → 335・336（#151 #134 #181 の `39dd8e7` で、先頭の説明が1行増えた。`kogekiJoninKa`・`needsKyuen`・`creditKyuen` の書き換えは後ろ） |

`MinimapController.luau` は、#119 の `6fd1338` で先頭の説明の1行（61行）を書き換えただけなので、表で引く行はずれない。
`ButaiJotai.luau`（表で引く行は上の `a3fb2eb` の行のまま。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行）・`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`Shohai.luau`（`Selection.Shutsugeki.SoloShibo` の文は96行のまま）・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は145行のまま）・`ShosaiWaku.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイル（`HikeiNoticeController.luau` から `Serifu.luau` まで。`TouchLayout.luau` と、`GekihaHyoji.luau`（撃破の1251行など）を含む）は、どれも変わっていない（`src/client` は `HikeiSection.luau`・`SelectionController.luau`・`MinimapController.luau`・`MotionController.luau` だけが変わった）。
変わった11のファイル（テストを除く）のうち、クライアントの `MotionController.luau`、サーバーの `ActionService.luau`・`MinimapService.luau` と、`ChumokuNidan.luau`・`Minimap.luau`・`Motions.luau` は、表の出典に行の番号つきで無い（`MinimapService.luau` と `Minimap.luau` を行の番号つきで引いているのは、上の「拾った commit」のその commit の時点の行だけである。hud.md は `ChumokuNidan.luau`・`Minimap.luau` を、行の番号なしで説明に引くだけ）。
`3f05891` で、表の出典にあるファイルを `9b64b6f` と突き合わせ、行を確かめた（`9b64b6f` の行の文を `3f05891` の同じファイルで探し、同じ文があることを見た。`SelectionController.luau` は1行後ろ、`HikeiSection.luau` は7行後ろか8行後ろ、`KyotenService.luau` の `labelOf` は1行後ろで見つけた。本人が選んだ札の文は、275行で条件の式の中の形になった）。

`3f05891` から `84fc2ee` までに、表の出典にあるファイルのうち次の3つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2178行と2199行と、台詞（`Serifu.luau` の19〜69行）は、`Config.luau`・`Serifu.luau` が変わっていないので、ずれない。

| ファイル | `3f05891` の行 → `84fc2ee` の行 |
|---|---|
| `GekihaHyoji.luau` | 撃破 327・339 → 328・340、数と札に縮めた節目の文 625 → 626、連続撃破の見出し 639 → 640、節目の文を墨帯に渡す 853 → 854、撃破 1251 → 1256（#182 の `7597980` で、先頭の説明が1行、`refreshActive` の説明が2行と、外れたときに秘計の帯を止める2行が増えた） |
| `SumiobiHyoji.luau` | 印を書く 398 → 400、名前を書く 587 → 589、説明を書く 616 → 618、節目の文を書く 754 → 756（#182 の `7597980` で、先頭の説明が2行増えた） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）335・336 → 337・338（#151 の `4d6d0f7` で、先頭の説明が2行増えた。足した `kyuenGekihaKa` と `creditKyuen` の書き換えは後ろ） |

`SelectionController.luau` は、#138 #131 の `ce6c008` で変わったのが355行より後ろ（`modoru`・`shutsugekiHe` とその説明）だけなので、selection.md の見出し 133 と、見出しの右の操作の案内の決定・戻る・出撃へ 136・137・138 はずれない。
`ButaiJotai.luau`（表で引く行は上の `a3fb2eb` の行のまま。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行）・`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）・`HikeiSection.luau`（表で引く行は上の `3f05891` の行のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`Shohai.luau`（`Selection.Shutsugeki.SoloShibo` の文は96行のまま）・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は145行のまま）・`ShosaiWaku.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `GekihaHyoji.luau`・`BakuhawanaService.luau`・`SumiobiHyoji.luau` を除く22（`HikeiNoticeController.luau` から `Serifu.luau` まで。`TouchLayout.luau` を含む）は、どれも変わっていない（`src/client` は `GekihaHyoji.luau`・`SumiobiHyoji.luau`・`SelectionController.luau` だけが変わった）。
変わった6つのファイル（テストを除く）のうち、サーバーの `BakuhawanaService.luau`・`DaikakeiService.luau` は、表の出典に行の番号つきで無い（`BakuhawanaService.luau` を行の番号つきで引いているのは、上の「拾った commit」と下の「消した文言」の `93a80ea` の時点の爆破罠の札の138行だけで、札は `86f8b64` で消えた。glossary.md は `KyotenService.luau` の `creditKyuen` を、行の番号なしで説明に引くだけ）。
`84fc2ee` で、表の出典にあるファイルを `3f05891` と突き合わせ、行を確かめた（`3f05891` の行の文を `84fc2ee` の同じファイルで探し、同じ文があることを見た。`GekihaHyoji.luau` は1行後ろか5行後ろ、`SumiobiHyoji.luau` は2行後ろ、`KyotenService.luau` の `labelOf` は2行後ろで見つけた。`SelectionController.luau` の4行は同じ行にある）。

`84fc2ee` から `46eabd8` までに、表の出典にあるファイルのうち次の3つの行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2178行と2199行と、台詞（`Serifu.luau` の19〜69行）は、`Config.luau`・`Serifu.luau` が変わっていないので、ずれない。

| ファイル | `84fc2ee` の行 → `46eabd8` の行 |
|---|---|
| `GekihaHyoji.luau` | 撃破 328・340 → 331・343、数と札に縮めた節目の文 626 → 629、連続撃破の見出し 640 → 643、節目の文を墨帯に渡す 854 → 857、撃破 1256 → 1268（#182 の `195d8c0` で、先頭の説明が1行、外れたときに呼ぶ関数の値と注釈が2行、`refreshActive` で渡された関数を呼ぶ3行と、足した `onHazureru` とその説明の6行が増えた） |
| `HikeiNoticeController.luau` | 上忍の軍団の知らせ 326 → 332（見出しの文を渡すのは 327 → 333 行）、拠点制圧の知らせ 504・505 → 511・512、撃破の枠の見出し 704 → 726（#182 の `195d8c0` で、先頭の説明が3行、並びにある制圧の知らせの値と注釈が2行、`remove` と `showSeiatsu` に1行ずつ、足した `seiatsuKesu` とその説明が15行増えた） |
| `KyotenService.luau` | 「消した文言」の `Senjo.KyotenBan` の文（`labelOf`）337・338 → 361・362（#134 の `5418364` で、先頭の説明が3行と、撤退を返す関数の型と値が10行増え、`46eabd8` で、先頭の説明が5行と、担当を返す関数と元の防衛の部隊の値が6行増えた。攻める軍の数え方と所属の拠点兵の決め方の書き換えは後ろ） |

`ButaiJotai.luau`（表で引く行は上の `a3fb2eb` の行のまま。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行）・`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）・`HikeiSection.luau`（表で引く行は上の `3f05891` の行のまま）・`SelectionController.luau`（selection.md の見出し 133 と、見出しの右の操作の案内 136・137・138 のまま）・`HyorokoService.luau`（兵糧庫の札は93行のまま）・`Shohai.luau`（`Selection.Shutsugeki.SoloShibo` の文は96行のまま）・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は145行のまま）・`ShosaiWaku.luau`・`MinimapController.luau`・`ResultMessage.luau` と、上の `e8ffeeb` から `84b61f0` までで変わっていないとした25のファイルのうち `HikeiNoticeController.luau`・`GekihaHyoji.luau` を除く23（`GundanNotice.luau` から `Serifu.luau` まで。`SumiobiHyoji.luau`（表で引く行は上の `84fc2ee` の行のまま）・`BakuhawanaService.luau`・`TouchLayout.luau` を含む）は、どれも変わっていない（`src/client` は `HikeiNoticeController.luau`・`GekihaHyoji.luau` だけが変わった）。
変わった5つのファイル（テストを除く）のうち、サーバーの `HoshinService.luau` と `Kyoten.luau` は、表の出典に行の番号つきで無い（`HoshinService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `dd6b51b` の時点の窓口の行だけである。glossary.md は `KyotenService.luau` の `creditKyuen` と `Hoshin.luau` の `Hoshin.needsKyuen` を、行の番号なしで説明に引くだけ）。
`46eabd8` で、表の出典にあるファイルを `84fc2ee` と突き合わせ、行を確かめた（`84fc2ee` の行の文を `46eabd8` の同じファイルで探し、同じ文があることを見た。`GekihaHyoji.luau` は3行後ろか12行後ろ、`HikeiNoticeController.luau` は6行後ろか7行後ろか22行後ろ、`KyotenService.luau` の `labelOf` は24行後ろで見つけた）。

`46eabd8` から `edfacce` までに、表の出典にあるファイルのうち次の1つと、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2178行と2199行は、#139 の `700e7d2` で型の Appearance 節（`AppearanceSection` の3行と空行の4行と、`Config` 型の `Appearance` の1行）が増えて、2183行と2204行になった（同じ commit の Appearance 節の値と注釈は、2行より後ろの3031〜3038行）。
台詞（`Serifu.luau` の19〜69行）は、`Serifu.luau` が変わっていないので、ずれない。

| ファイル | `46eabd8` の行 → `edfacce` の行 |
|---|---|
| `DaikatsuService.luau` | hud.md の `Senjo.Doyo` の文 145 → 147（#139 の `700e7d2` で、先頭の説明の1行が2行になり、`Appearance` を読む1行が増えた。頭を `Appearance.headOf` で引く書き換えと、札の `Adornee` の1行は後ろ） |

`ButaiJotai.luau` は、#119 の `62fd618` で先頭の説明の2行と `Shosai` 型の説明の1行と、上忍の部隊名を返す397行を書き換えただけで、行の数は変わらない（表で引く行は上の `a3fb2eb` の行のまま。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行。部隊名 397・399・401 のうち397行は、文が `return joninName` に替わった。下の「直した文言」）。
`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）と `MinimapController.luau` も、`62fd618` で注釈の1行を書き換えただけなので、ずれない。
`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`（表で引く行は上の `46eabd8` の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）は、どれも変わっていない（`src/client` は `MinimapController.luau` だけが変わった。`62fd618` から `edfacce` までの `src/` は、#16 #88 の `35cce10` の `Motions.luau` の注釈だけ）。
変わった7つのファイル（テストを除く）のうち、`Appearance.luau`・`Motions.luau` は表の出典に行の番号つきで無い（names.md は名札の字の GothamBold を、行の番号なしで引くだけ。`Motions.luau` は、前の範囲の説明と上の「対象外にしたもの」に行の番号なしで出るだけ）。
`edfacce` で、表の出典にあるファイルを `46eabd8` と突き合わせ、行を確かめた（`46eabd8` の行の文を `edfacce` の同じファイルで探し、同じ文があることを見た。`DaikatsuService.luau` は2行後ろ、`Config.luau` の2行は5行後ろで見つけた。`ButaiJotai.luau` の397行は、文が替わった）。

`edfacce` から `99f3d65` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2183行と2204行と、台詞（`Serifu.luau` の19〜69行）は、`Config.luau`・`Serifu.luau` が変わっていないので、ずれない。
`Haichi.luau` は #117 #179 の `674596b` で `Haichi.compareMejirushi`（`99f3d65` の737〜794行）が変わったが、表の出典の拠点の名前（伊賀1の123〜130行、試験用ステージの162〜166行）より後ろなので、ずれない。
`ButaiJotai.luau`（表で引く行は上の `a3fb2eb` の行のまま。「◆」189 から首領の段 701〜709 までと、拠点の中にとどまる待機の2行目の574行、部隊名の397・399・401行）・`ButaiService.luau`（増援の部隊に表示名を付ける行は513行のまま）・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`（表で引く行は上の `46eabd8` の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau` は、どれも変わっていない（`src/client` は `MotionController.luau` だけが変わった）。
変わった11のファイル（テストを除く）のうち、`Haichi.luau` のほかの10（クライアントの `MotionController.luau`、サーバーの `ActionService.luau`・`EnemyService.luau`・`HaichiService.luau`・`JoninKotaiService.luau`・`ProgressService.luau`・`StageService.luau` と、`Appearance.luau`・`Mejirushi.luau`・`Motions.luau`）は、表の出典に行の番号つきで無い（`StageService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `66675f3` の `StageService.luau:376` だけで、その commit の時点の行である。names.md は `JoninKotaiService.luau` と `Appearance.luau` を、行の番号なしで説明に引くだけ）。
`99f3d65` で、表の出典にあるファイルを `edfacce` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`edfacce` と `99f3d65` の同じファイルの同じ行で読み比べ、どれも同じ文だった）。

`99f3d65` から `1e764bc` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2183行と2204行は、#139 #141 #16 の `c87b3ba` で型の Appearance 節（`AppearanceSection`）に BoneHipHeight と BoneRootSize の2行が増えて、2185行と2206行になった（同じ commit の Appearance 節の値と注釈の4行は、2行より後ろの3040〜3043行）。
台詞（`Serifu.luau` の19〜69行）は、`Serifu.luau` が変わっていないので、ずれない。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`MotionController.luau` は、どれも変わっていない（`src/client` は `NafudaZurashiController.luau`・`NakamaTairyokuController.luau` だけが変わった）。
変わった8つのファイル（テストを除く）のうち、`Config.luau` のほかの7（クライアントの `NafudaZurashiController.luau`・`NakamaTairyokuController.luau`、サーバーの `KaradaService.luau`・`PlayerService.luau`・`init.server.luau` と、`Karada.luau`・`Motions.luau`）は、表の出典に行の番号つきで無い（`PlayerService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `521b44d`・`b58efe7` の warn と窓口の行だけで、その commit の時点の行である。names.md は `Appearance.luau` を行の番号なしで説明に引くだけで、`Appearance.luau` は変わっていない）。
`1e764bc` で、表の出典にあるファイルを `99f3d65` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`99f3d65` と `1e764bc` の同じファイルの同じ行で読み比べ、どれも同じ文だった。「範囲」の表の `Config.luau` の2行は、`99f3d65` の2183行と2204行の文（下忍と上忍の `DisplayName`）を `1e764bc` の2185行と2206行で見つけた）。

`1e764bc` から `f7226f7` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2185行と2206行は、#139 #137 の `f7226f7` で型の Appearance 節（`AppearanceSection`）に BoneFallMargin の1行が増えて、2186行と2207行になった（同じ commit の Appearance 節の値と注釈の4行は、2行より後ろの3045〜3048行）。
台詞（`Serifu.luau` の19〜69行）は、`Serifu.luau` が変わっていないので、ずれない。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`Saishutsugeki.luau`（`f7226f7` で出る場面が増えた再出撃の保護の表示の文）は、どれも変わっていない（`src/client` は `EventSceneController.luau`・`MotionController.luau`・`NafudaZurashiController.luau`・`NakamaTairyokuController.luau` だけが変わった）。
変わった12のファイル（テストを除く）のうち、`Config.luau` のほかの11（クライアントの `EventSceneController.luau`・`MotionController.luau`・`NafudaZurashiController.luau`・`NakamaTairyokuController.luau`、サーバーの `ActionService.luau`・`EventSceneService.luau`・`HaichiService.luau`・`KaradaService.luau`・`PlayerService.luau` と、`Appearance.luau`・`Motions.luau`）は、表の出典に行の番号つきで無い（`PlayerService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `521b44d`・`b58efe7` の warn と窓口の行だけで、その commit の時点の行である。names.md は `Appearance.luau` を行の番号なしで説明に引くだけ）。
`f7226f7` で、表の出典にあるファイルを `1e764bc` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`1e764bc` と `f7226f7` の同じファイルの同じ行で読み比べ、どれも同じ文だった。「範囲」の表の `Config.luau` の2行は、`1e764bc` の2185行と2206行の文（下忍と上忍の `DisplayName`）を `f7226f7` の2186行と2207行で見つけた）。

`f7226f7` から `72f24fb` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2186行と2207行と、台詞（`Serifu.luau` の19〜69行）は、`Config.luau`・`Serifu.luau` が変わっていないので、ずれない。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`Saishutsugeki.luau`・`TouchControlsController.luau`（hud.md の `TouchControls.ChargeKogeki`）は、どれも変わっていない（`src/client` は `InputController.luau`・`NakamaTairyokuController.luau` だけが変わった）。
変わった6つのファイル（テストを除く。クライアントの `InputController.luau`・`NakamaTairyokuController.luau`、サーバーの `ActionService.luau` と、`Actions.luau`・`Appearance.luau`・`KinkyuKaihi.luau`）は、どれも表の出典に行の番号つきで無い（names.md は `Appearance.luau` を行の番号なしで説明に引くだけ）。
`72f24fb` で、表の出典にあるファイルを `f7226f7` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`f7226f7` と `72f24fb` の同じファイルの同じ行で読み比べ、どれも同じ文だった）。

`72f24fb` から `f8b301a` までに、表の出典にあるファイルのうち `Characters.luau` の行と、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2186行と2207行は、#139 #56 の `f4e1f4f` で型の Appearance 節（`AppearanceSection`）に BoneIdoKasoku の1行が増えて2187行と2208行になり（同じ commit の Appearance 節の値と注釈の5行は、2行より後ろの `f4e1f4f` の3050〜3054行）、#49 #139 の `f8b301a` で判定の見た目の型 `Mitame` と説明の4行、判定の型（`HitDef`）の `Mitame` と説明の2行、手裏剣セットの3段目の `Mitame` の1行が増えて、2194行と2215行になった。
台詞（`Serifu.luau` の19〜69行）は、`Serifu.luau` が変わっていないので、ずれない。
`Characters.luau` は、#47 #139 の `8cce92f` で型（`Character`）に `bukiSouchaku` と説明の3行、刃の定義に `bukiSouchaku = false` の1行が増えたので、names.md の出典の行が次のようにずれた（表の出典は書いた時点の行のまま残す）。

| ファイル | `72f24fb` の行 → `f8b301a` の行 |
|---|---|
| `Characters.luau` | クランの名前 42-45 → 45-48、奥義の名前 50-53 → 53-56、キャラクターの名前 62・71・80・89・98 → 65・75・84・93・102（刃は型の3行だけ、酉花から後ろは刃の定義の1行も足して4行後ろ）、試験の首領の名前と頭文字 106・110 → 110・114、試験の上忍1〜5の名前と頭文字 114・118・123・127・132・136・142・146・151・155 → 118・122・127・131・136・140・146・150・155・159、試験の上忍1〜5の番号 119・128・137・147・156 → 123・132・141・151・160、戦場の名前の頭の表記 194・195 → 198・199、番号の付く形と名前の付く形 212・215 → 216・219 |

`Appearance.luau` は、`8cce92f` で先頭の説明と `attachBuki` の説明が1行ずつ増え、`2bfc211` で注釈を書き換えた（行の数は同じ）が、表の出典に行の番号つきで無い（names.md は名札の字の GothamBold を、行の番号なしで引くだけ）。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`Saishutsugeki.luau`・`TouchControlsController.luau`・`Buki.luau`（names.md の `Buki.Shuriken.Name`）・`CharacterSection.luau` は、どれも変わっていない（`src/client` は `init.client.luau` と、足した `KaradaIdoController.luau` だけが変わった）。
変わった10のファイル（テストを除く。足した3つを含む）のうち、`Characters.luau`・`Config.luau` のほかの8（クライアントの `KaradaIdoController.luau`・`init.client.luau`、サーバーの `Vfx.luau`・`CombatService.luau`・`KaradaService.luau` と、`Appearance.luau`・`KaradaIdo.luau`・`ShurikenMitame.luau`）は、表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけで、その commit の時点の行である）。
`f8b301a` で、表の出典にあるファイルを `72f24fb` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`72f24fb` と `f8b301a` の同じファイルの同じ行で読み比べ、`Characters.luau` の36か所（names.md の31行）のほかの469か所は同じ文だった。36か所は、`72f24fb` の行の文を `f8b301a` の上の表の行で見つけた。「範囲」の表の `Config.luau` の2行は、`72f24fb` の2186行と2207行の文（下忍と上忍の `DisplayName`）を `f8b301a` の2194行と2215行で見つけた）。

`f8b301a` から `f82e21f` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2194行と2215行は、#49 #139 の `d09ed2e` で手裏剣セットの5段目・C5・C6 の判定に `Mitame` の16行が増えて（どれも2行より前の、`f82e21f` の1342〜1602行）、2210行と2231行になった（`6384acf`・`f82e21f` は `Config.luau` を変えていない）。
台詞（`Serifu.luau` の19〜69行）は、`Serifu.luau` が変わっていないので、ずれない。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`Saishutsugeki.luau`・`TouchControlsController.luau`・`Buki.luau`（names.md の `Buki.Shuriken.Name`）・`CharacterSection.luau`・`Characters.luau`（names.md の出典の行は上の表の `f8b301a` の行のまま）・`Appearance.luau` は、どれも変わっていない（`src/client` は変わっていない）。
変わった5つのファイル（テストを除く）のうち、`Config.luau` のほかの4（サーバーの `Vfx.luau`・`CombatService.luau` と、`Motions.luau`・`ShurikenMitame.luau`）は、表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけで、その commit の時点の行である。`Vfx.luau`・`CombatService.luau` は行の数も同じ）。
`f82e21f` で、表の出典にあるファイルを `f8b301a` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`f8b301a` と `f82e21f` の同じファイルの同じ行で読み比べ、どれも同じ文だった。「範囲」の表の `Config.luau` の2行は、`f8b301a` の2194行と2215行の文（下忍と上忍の `DisplayName`）を `f82e21f` の2210行と2231行で見つけた）。

`f82e21f` から `565ad16` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2210行と2231行は、#49 #139 の `1d8f4a1` で、判定の見た目の型の注釈の3行、火花の節の型の6行、`Config` 型の1行、手裏剣セットの判定の `Mitame` の10行、火花の節の値の8行が増えて（どれも2行より前）、2238行と2259行になった（`de4b985` の `Config.luau` は注釈の1行の書き換えで、行の数は同じ）。
台詞（`Serifu.luau` の19〜69行）は、`Serifu.luau` が変わっていないので、ずれない。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`Saishutsugeki.luau`・`TouchControlsController.luau`・`Buki.luau`（names.md の `Buki.Shuriken.Name`）・`CharacterSection.luau`・`Characters.luau`（names.md の出典の行は上の表の `f8b301a` の行のまま）・`Appearance.luau`・`HUDController.luau` は、どれも変わっていない。
変わった13のファイル（テストを除く。足した5つを含む）のうち、`Config.luau` のほかの12（クライアントの `NageShurikenController.luau`・`KisekiController.luau`・`MotionController.luau`・`init.client.luau`、サーバーの `Vfx.luau`・`CombatService.luau` と、`KogekiYotei.luau`・`Kiseki.luau`・`Hibana.luau`・`ShurikenMitame.luau`・`Motions.luau`・`MotionPlayer.luau`）は、表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけで、その commit の時点の行である）。
`565ad16` で、表の出典にあるファイルを `f82e21f` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`f82e21f` と `565ad16` の同じファイルの同じ行で読み比べ、どれも同じ文だった。「範囲」の表の `Config.luau` の2行は、`f82e21f` の2210行と2231行の文（下忍と上忍の `DisplayName`）を `565ad16` の2238行と2259行で見つけた）。

`565ad16` から `4d0e7ac` までに、表の出典にあるファイルのうち次の2つの行と、「範囲」の表の `Config.luau`・`Sounds.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2238行と2259行は、#138 の `26e757b` で型の Sound 節に Hajime の1行、歓声の型（`KankiBamen`・`KankiSection`）の14行、`Config` 型の Kanki の1行が増え、#99 の `2854c3a` で型の EnemyReaction 節から JoninFlinchScale の1行が消えて、のけぞりの窓の型（`HirumiDef`・`HirumiSection`）の15行、型の `KataDef` に Taeru と説明の3行、`Config` 型の Hirumi の1行が増え、#49 #139 の `9f826d0` で判定の見た目の型の注釈が1行増え、`6ccf2d4` で同じ注釈の1行、振り抜きの弧の型（`FurinukiKoDef`・`FurinukiAuraSection`・`FurinukiSection`）の42行、`Config` 型の Furinuki の1行、Furinuki 節の値と注釈の69行が増えて（どれも2行より前。計148行）、2386行と2407行になった（`26e757b`・`dd7f3c8`・`e0bc177` の Sound 節と Kanki 節の値、`2854c3a` の EnemyReaction 節と Hirumi 節と型の値の書き換えは、2行より後ろ）。
「範囲」の表の素材の出典の記録の `Sounds.luau` の27〜29行は、`26e757b` で先頭の説明に2行と `Config` の require の1行が増えて、30〜32行になった（`Bgm.luau` の38〜40行は、`Bgm.luau` が変わっていないので、ずれない）。
台詞（`Serifu.luau` の19〜69行）は、`Serifu.luau` が変わっていないので、ずれない。

| ファイル | `565ad16` の行 → `4d0e7ac` の行 |
|---|---|
| `Title.luau` | title-lobby.md の題の日本語と英語 14・15 → 15・16（#138 の `26e757b` で、クレジットの文を引く `Kanki` の require の1行が増えた。先頭の説明の1行は書き換えで、足した `creditsOf` は後ろ。`210076b` から `565ad16` までは変わっていない） |
| `TitleController.luau` | title-lobby.md のはじめるの文 44 → 49、キーボードの表記を続ける形 237 → 265（`26e757b` で、44行より前に先頭の説明の3行と `Config`・`Kanki` の require の2行、237行より前にさらに部品の型のクレジットの2行、クレジットの部品の10行、並べる1行と返す1行、`refreshCredit` の9行が増えた。開くたびに書き直す1行は後ろ。`210076b` から `565ad16` までは変わっていない） |

`Notice.luau`（タイトル画面とロビーの非公式の表記）・`PartyService.luau`（満員の文）は変わっていない。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`Saishutsugeki.luau`・`TouchControlsController.luau`・`Buki.luau`（names.md の `Buki.Shuriken.Name`）・`CharacterSection.luau`・`Characters.luau`（names.md の出典の行は上の表の `f8b301a` の行のまま）・`Appearance.luau`・`HUDController.luau` も、どれも変わっていない。
変わった20のファイル（テストを除く。足した4つを含む）のうち、`Title.luau`・`TitleController.luau`・`Config.luau`・`Sounds.luau` のほかの16（クライアントの `KisekiController.luau`・`HokokuOtoKanri.luau`・`KankiKanri.luau`、サーバーの `Hanno.luau`・`Vfx.luau`・`CombatService.luau`・`EnemyService.luau`・`JoninKotaiService.luau` と、`Furinuki.luau`・`Hirumi.luau`・`HokokuOto.luau`・`Kanki.luau`・`KaoGraphic.luau`・`Kiseki.luau`・`Oshimodoshi.luau`・`SoundPlayer.luau`）は、`565ad16` の表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけで、その commit の時点の行である。`Kanki.luau` は、この照らし直しで足した `Title.Credit` の出典の46行だけで、`26e757b` の時点の行）。
`4d0e7ac` で、表の出典にあるファイルを `565ad16` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の505か所（範囲は1行ずつ数えた）を、`565ad16` と `4d0e7ac` の同じファイルの同じ行で読み比べ、title-lobby.md の `Title.luau`・`TitleController.luau` の4か所のほかの501か所は同じ文だった。4か所は、`565ad16` の行の文を `4d0e7ac` の上の表の行で見つけた。「範囲」の表の `Config.luau` の2行は、`565ad16` の2238行と2259行の文（下忍と上忍の `DisplayName`）を `4d0e7ac` の2386行と2407行で、`Sounds.luau` の3行は、27〜29行の文（Pro Sound Effects の配布元と使用条件）を30〜32行で見つけた）。
`26e757b` で足した `Title.Credit` の出典（`Kanki.luau:46`）を入れて、表の出典の `ファイル:行` は506か所になった。

`4d0e7ac` から `8e87a00` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2386行と2407行は、#49 #139 の `ac4ff88` で、派手な版の火花・煙玉・衝撃・残光の型（`HibanaHadeDef`・`KemuriHadeDef`・`ShogekiHadeDef`・`ZankoDef`・`HibanaHadeSection`）の109行、`Config` 型の HibanaHade の1行、HibanaHade 節の値と注釈の125行が増え（計235行）、`b89cf9c` で、振り抜きの弧の派手な見た目の型（`FurinukiKoHadeDef` の14行、`FurinukiKoDef` の注釈の2行と Shime・Hade の2行、`FurinukiHadeKisekiSection`・`FurinukiHadeYakuSection`・`FurinukiHadeAuraSection`・`FurinukiHadeSection` の57行、`FurinukiSection` の Hade の1行）と、Furinuki 節の派手な見た目の値と注釈の73行が増え、6段目・C2・C3 の弧の1行の書き方を複数行に直して27行増えて（計176行）、どれも2行より前で計411行、2797行と2818行になった。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。
`Title.luau`・`TitleController.luau`・`Kanki.luau`（title-lobby.md の出典）と、上の段落で変わっていないとしたファイル（`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`Haichi.luau`・`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`MinimapController.luau`・`Buki.luau`・`Characters.luau`・`HUDController.luau` など）は、どれも変わっていない。
変わった9のファイル（テストを除く。足した `HibanaHade.luau` を含む）のうち、`Config.luau` のほかの8（クライアントの `KisekiController.luau`・`NageShurikenController.luau`、サーバーの `Vfx.luau`・`DebugCommand.luau`・`CombatService.luau`・`KyotenService.luau` と、`Furinuki.luau`・`HibanaHade.luau`）は、`4d0e7ac` の表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけ、`KyotenService.luau` を引いているのは、この README の「拾った commit」などの、その commit の時点の行だけである。`4144d53` の `KyotenService.luau` の変更は206行より後ろ）。
`8e87a00` で、表の出典にあるファイルを `4d0e7ac` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`4d0e7ac` と `8e87a00` の同じファイルの同じ行で読み比べ、どれも同じ文だった。「範囲」の表の `Config.luau` の2行は、`4d0e7ac` の2386行と2407行の文（下忍と上忍の `DisplayName`）を `8e87a00` の2797行と2818行で見つけた）。

`8e87a00` から `c07f555` までに、表の出典にあるファイルのうち次の3つの行と、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2797行と2818行は、#56 #49 #139 の `5aa1882` で、型の `FurinukiKoDef` の注釈の2行が3行になり、`FurinukiKoDef` の Kaeshi の1行、受けの集中光の型（`FurinukiUkeSection`）と説明の18行、`FurinukiHadeSection` の Uke と Yaku の Kaeshi の2行が増え（型で計22行）、GuardCounter 節の注釈の1行が4行になり、判定の `Mitame` の1行、HibanaHade 節の ShimeWaza の GuardCounter と注釈の2行、Furinuki 節の Hade の Uke と注釈の16行、Yaku の Kaeshi と注釈の17行、Waza の GuardCounter と注釈の15行が増え（値で計54行。計76行）、`c07f555` で、Uke の注釈と Waza の GuardCounter の注釈が1行ずつ増え、GuardCounter の弧の10行を1行に書いて（計7行減）、どれも2行より前で計69行、2866行と2887行になった（`e201512` の Kanki 節の Fushime と GekihaEnshutsu 節の注釈は、2行より後ろ）。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。

| ファイル | `8e87a00` の行 → `c07f555` の行 |
|---|---|
| `GekihaHyoji.luau` | 撃破 331・343 → 335・347、数と札に縮めた節目の文 629 → 633、連続撃破の見出し 643 → 647、節目の文を墨帯に渡す 857 → 861、撃破 1268 → 1286（#182 #138 の `e201512` で、先頭の説明が3行と `KankiKanri` の require の1行が増えた。1268行より前でさらに、節目の音を歓声に頼む `narasu` とその説明の12行、`stopAll` と `refreshActive` の説明の1行ずつ、外れたときに節目の歓声を止める1行が増え、`play` の音を鳴らす2行が1行になった。素材を先に読み込む `start` の2行は後ろ） |
| `GekihaEnshutsu.luau` | どれも7行後ろ（連続撃破の見出し 254 → 261、漢数字 334・336 → 341・343、加算の「+{N}」362 → 369、確認用の「{見出し} {count}」367 → 374、千人撃破など 392・395・397 → 399・402・404、節目 399 → 406。`e201512` で、先頭の説明が3行、`Kanki` の require の1行、節目の歓声の場面 `KANKI_BAMEN` と説明と空行の3行が増えた。足した `kankiOf` は表示の文より後ろ） |
| `Kanki.luau` | title-lobby.md の `Title.Credit` の文（`Kanki.CREDIT`）46 → 50（`e201512` で、先頭の説明が4行増えた。場面の型と並びの書き換えは行の数が同じで、足した `tomeruKa` は後ろ） |

`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`HikeiNoticeController.luau`・`KyotenService.luau`・`Haichi.luau`（表で引く行は上の段落の行のまま）と、上の `46eabd8` の段落で変わっていないとしたファイル（`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`HyorokoService.luau`・`Shohai.luau`・`ShosaiWaku.luau`・`ResultMessage.luau` など）と `MinimapController.luau`・`Saishutsugeki.luau`・`TouchControlsController.luau`・`Buki.luau`（names.md の `Buki.Shuriken.Name`）・`CharacterSection.luau`・`Characters.luau`（names.md の出典の行は上の表の `f8b301a` の行のまま）・`Appearance.luau`・`HUDController.luau`・`Title.luau`・`TitleController.luau` は、どれも変わっていない（`src/client` は `GekihaHyoji.luau`・`KankiKanri.luau`・`KisekiController.luau`・`MotionController.luau` だけが変わった）。
変わった13のファイル（テストを除く）のうち、`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`Kanki.luau`・`Config.luau` のほかの9（クライアントの `KisekiController.luau`・`MotionController.luau`・`KankiKanri.luau`、サーバーの `CombatService.luau` と、`Furinuki.luau`・`GuardCounter.luau`・`HibanaHade.luau`・`Kiseki.luau`・`Motions.luau`）は、`8e87a00` の表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけで、その commit の時点の行である）。
`c07f555` で、表の出典にあるファイルを `8e87a00` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`8e87a00` と `c07f555` の同じファイルの同じ行で読み比べ、hud.md の `GekihaHyoji.luau` の9か所と `GekihaEnshutsu.luau` の5か所、title-lobby.md の `Kanki.luau` の1か所のほかの491か所は同じ文だった。15か所は、`8e87a00` の行の文を `c07f555` の同じファイルの4行後ろで見つけた。「範囲」の表の `Config.luau` の2行は、`8e87a00` の2797行と2818行の文（下忍と上忍の `DisplayName`）を `c07f555` の2866行と2887行で見つけた）。
その後の `0cbe8cd`・`aeb3ee0`（#56。受けの集中光の値と注釈だけで、画面に出る文の変化なし）で、2行より前の Uke の注釈が計3行増え、`aeb3ee0` では2869行と2890行になった（同じ文。`ea57f33` は docs と README だけ）。表の出典のほかのファイルは、この2つの commit で変わっていない。

`c07f555` から `5a8585e` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2866行と2887行は、#56 #49 の `0cbe8cd` で Furinuki 節の Uke の注釈の1行が3行になって2行、#56 の `aeb3ee0` で同じ注釈の1行が2行になって1行増え（どちらも2行より前。`aeb3ee0` で2869行と2890行）、#139 の `ac2f61d` で型の Appearance 節（`AppearanceSection`）に BoneDownMochiage・BoneDownOkoshi・BoneDownNeru・BoneDownOkiru・BoneDownYure の5行が増え（同じ commit の Appearance 節の値と注釈の12行は、2行より後ろ）、#49 #139 の `81b26d5` で、C4 の締めの火花の型（`KemuriHibanaDef`）と説明の8行、`KemuriHadeDef` の説明の2行と UchiNokori・Nuke・Hibana の3行、`HibanaHadeSection` の説明の1行と KemuriKyu の1行（型で計15行）、HibanaHade 節の説明の1行、Kemuri の注釈の7行、抑えた版の Kemuri の値と前の版の KemuriKyu の説明と見出しの34行、KemuriKyu の UchiNokori・Nuke の2行（値で計44行）が増えて（計59行）、どれも2行より前で計67行、2933行と2954行になった（`521d68e`・`5a8585e` は `Config.luau` を変えていない）。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。
変わった9のファイル（テストを除く。足した `KaradaDown.luau`・`KaradaDownController.luau` を含む）のうち、`Config.luau` のほかの8（クライアントの `KaradaDownController.luau`・`init.client.luau`、サーバーの `Vfx.luau`・`DebugCommand.luau`・`CombatService.luau` と、`HibanaHade.luau`・`KaradaDown.luau`・`Kiseki.luau`）は、`c07f555` の表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけで、その commit の時点の行である）。
`5a8585e` で、表の出典にあるファイルを `c07f555` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`c07f555` と `5a8585e` の同じファイルの同じ行で読み比べ、どれも同じ文だった。`src/` を変えた5つの commit の間でも、どの commit の前後でも同じ文だった。「範囲」の表の `Config.luau` の2行は、`c07f555` の2866行と2887行の文（下忍と上忍の `DisplayName`）を `5a8585e` の2933行と2954行で見つけた）。

`5a8585e` から `3d84eac` までに、表の出典にあるファイルのうち次の3つの行と、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2933行と2954行は、#119 の `3d84eac` で型の TouchControls 節（`TouchControlsSection`）に TabletHikeiWidth・TabletHikeiHeight の2行が増えて（2行より前）、2935行と2956行になった（同じ commit の TouchControls 節の値と注釈の8行と、SmallScreen 節の注釈の2行は、2行より後ろ。`c262d73` は `Config.luau` を変えていない）。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。

| ファイル | `5a8585e` の行 → `3d84eac` の行 |
|---|---|
| `TouchControlsController.luau` | 攻撃 261 → 263、チャージ 266 → 268、ガード 267 → 269、奥義 272 → 274、`Hud.HikeiSumi` のタッチの札 334 → 337（#119 の `3d84eac` で、先頭の説明にタブレットの6行が増え、秘計の枚の名前の上端と高さの定数と説明と空行の4行が消え（`HikeiMai.luau` へ移した）、札の前の名前の説明が1行増えた） |
| `MinimapController.luau` | 「◆」193 → 196、本・糧・孤 566 → 569、苦戦の印「!」662 → 665、詳細の欄に書く `writeDan` の 1087・1088・1090・1092・1093 → 1090・1091・1093・1095・1096、北 1426 → 1432（`3d84eac` で、先頭の説明にタブレットの3行が増え、北の前の詳細を置く `placeShosai` の説明と判断に3行が増えた） |
| `HikeiMai.luau` | 済 49 → 53（`3d84eac` で、先頭の説明にタブレットの小さい枚の4行が増えた） |

`GekihaEnshutsu.luau` は `3d84eac` で、PC の大見出しが避ける部品の説明に2行、タッチの連続撃破の札が避ける部品に2行増えたが、表の出典の行（連続撃破の見出し 261 から節目 406 まで）より後ろ（`5a8585e` の960行から後ろ）なので、ずれない。
`ButaiJotai.luau`・`ButaiService.luau`・`DaikatsuService.luau`（hud.md の `Senjo.Doyo` は147行のまま）・`GekihaHyoji.luau`・`HikeiNoticeController.luau`・`LabelSentakuController.luau`・`Haichi.luau`・`HikeiSection.luau`・`SelectionController.luau`・`SumiobiHyoji.luau`・`Buki.luau`・`Characters.luau`・`HUDController.luau`・`Title.luau`・`TitleController.luau`・`Kanki.luau` などの表の出典のほかのファイルは、どれも変わっていない（`src/client` は、`GuardCameraController.luau`・`TouchControlsController.luau`・`MinimapController.luau`・`Ui.luau` だけが変わった）。
変わった11のファイル（テストを除く）のうち、行がずれた `TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`Config.luau` と、出典の行より後ろだけが変わった `GekihaEnshutsu.luau` のほかの6（クライアントの `GuardCameraController.luau`・`Ui.luau`、サーバーの `ActionService.luau` と、`GuardCamera.luau`・`SmallScreen.luau`・`TouchLayout.luau`）は、`5a8585e` の表の出典に行の番号つきで無い（`TouchLayout.luau` は、表では行を書かずに引いている）。
`3d84eac` で、表の出典にあるファイルを `5a8585e` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`5a8585e` と `3d84eac` の同じファイルの同じ行で読み比べ、hud.md の `MinimapController.luau` の28か所・`TouchControlsController.luau` の5か所・`HikeiMai.luau` の1か所のほかの472か所は同じ文だった。34か所は、`5a8585e` の行の文を `3d84eac` の同じファイルの、`MinimapController.luau` は3行後ろ、`TouchControlsController.luau` は2行後ろ、`HikeiMai.luau` は4行後ろで見つけた。`c262d73` の前後では506か所とも同じ文だった。「範囲」の表の `Config.luau` の2行は、`5a8585e` の2933行と2954行の文（下忍と上忍の `DisplayName`）を `3d84eac` の2935行と2956行で見つけた）。

`3d84eac` から `d070362` までに、表の出典にあるファイルの行と、「範囲」の表の `Config.luau` の行はずれていない（`31d8c0e` の `GuardCameraController.luau` と `d070362` の `TouchLayout.luau` は、表の出典に行の番号つきで無い）。

`d070362` から `c6d4984` までに、表の出典にあるファイルのうち `TouchControlsController.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2935行と2956行と、素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。

| ファイル | `d070362` の行 → `c6d4984` の行 |
|---|---|
| `TouchControlsController.luau` | どれも8行後ろ（攻撃 263 → 271、チャージ 268 → 276、ガード 269 → 277、奥義 274 → 282、`Hud.HikeiSumi` のタッチの札 337 → 345。#119 の `f07b25e` で、先頭の説明のタブレットの2行が5行になり、この遊びの間の記録の変数 `touchDeviceDatta` と説明の2行が増え（5行）、`2eb322a` で、その説明の1行が3行になり、模擬の間の記録の変数 `gijiDatta` の1行が増えた（3行）。足した `displaySizeName` と `deviceOf` の書き換えと変化の通知は、表の出典の行より後ろ） |

hud.md の `TouchControlsController.luau` の5か所のうち、`TouchControls.Attack`・`TouchControls.ChargeKogeki`・`TouchControls.Guard`・`TouchControls.Ougi` の194・199・200・205行は、ほかの表の出典と同じく `210076b` の時点の行で、`Hud.HikeiSumi` のタッチの札の282行は `57790bb` の時点の行だが時点を添えていなかった。どちらも `d070362` の文言の行（上の表の263・268・269・274・337行）と合わず、読み違えやすいので、`c6d4984` の行（271・276・277・282・345行）に直し、「（`c6d4984` の時点）」と添えた（`Hud.HikeiSumi` の `HikeiMai.luau:46`・`HUDController.luau:697` は、`57790bb` の時点の行のまま）。
`MinimapController.luau`・`HikeiMai.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`LabelSentakuController.luau`・`HUDController.luau`・`ButaiJotai.luau`・`Haichi.luau`・`Characters.luau`・`Title.luau`・`TitleController.luau`・`Kanki.luau` などの表の出典のほかのファイルは、どれも変わっていない（`src/client` は、`TouchControlsController.luau`・`KaradaDownController.luau` だけが変わった）。
変わった7のファイル（テストを除く）のうち、`TouchControlsController.luau` のほかの6（クライアントの `KaradaDownController.luau`、サーバーの `ActionService.luau`・`KaradaService.luau` と、`KaradaDown.luau`・`SmallScreen.luau`・`TouchControls.luau`）は、`d070362` の表の出典に行の番号つきで無い。
`c6d4984` で、表の出典にあるファイルを `d070362` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`d070362` と `c6d4984` の同じファイルの同じ行で読み比べ、hud.md の `TouchControlsController.luau` の5か所のほかの501か所は同じ文だった。5か所がずれたのは `f07b25e` と `2eb322a` の前後だけで、ほかの4つの commit の前後では506か所とも同じ文だった。直した後の5か所は、`c6d4984` の行に攻撃・チャージ・ガード・奥義の `newView` と「済」の `HikeiMai.SUMI_TEXT` があることを確かめた。「範囲」の表の `Config.luau` の2行は、`d070362` と `c6d4984` の2935行と2956行が同じ文（下忍と上忍の `DisplayName`）だった）。

`c6d4984` から `48dd1c4` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2935行と2956行は、#49 の `9c26ecf` で、命中の線の版の型（`HikariDef`・`TobichiriDef`）と説明の25行、`HibanaHadeSection` の Hikari・Tobichiri の2行（型で計27行）、HibanaHade 節の命中の線の版の注釈の4行と Hikari・Tobichiri の値と注釈の58行（値で計62行）が増え（計89行）、`2678865` で、型の `TobichiriDef` の注釈の1行が2行になって Kijun の1行が増え、Tobichiri の4つの種類に Kijun の4行が増えて（計6行）、3030行と3051行になった。#49 の `d3d914f` で、型の `HibanaHadeDef`・`KemuriHadeDef`・`ShogekiHadeDef` の筋と一閃の26行と注釈の3行が消え、`HikariDef`・`TobichiriDef` と説明の26行が命中の波紋の型（`HamonDef`）と説明の12行になり（型で計43行減）、HibanaHade 節の Tsujo・Shime・Kemuri・KemuriKyu・Shogeki の筋と一閃の45行が消え、ShimeKo の値と注釈の10行と注釈の3行が増え、Hikari・Tobichiri の値と注釈の66行が Hamon の値と注釈の37行になって（値で計61行減。計104行減）、`48dd1c4` で、型の `HamonDef` の注釈の2行が3行になって Naka・NakaNokori の2行が増え、Hamon の4つの種類に Naka・NakaNokori の8行が増えて（計11行）、どれも2行より前で、`c6d4984` から差し引き2行増えて2937行と2958行になった（`d3d914f` では2926行と2947行。`5fb338c`・`9b09189`・`7ae50a2`・`c333fbd`・`22a00a7` は `Config.luau` を変えていない）。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。
`TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`LabelSentakuController.luau`・`HUDController.luau`・`ButaiJotai.luau`・`Haichi.luau`・`Characters.luau`・`Title.luau`・`TitleController.luau`・`Kanki.luau` などの表の出典のファイルは、どれも変わっていない（`src/client` は、`KaradaDownController.luau`・`HibanaController.luau`・`init.client.luau` だけが変わった）。
`c6d4984` と `48dd1c4` で変わった11のファイル（テストを除く。足した `HibanaController.luau` を含む）のうち、`Config.luau` のほかの10（クライアントの `KaradaDownController.luau`・`HibanaController.luau`・`init.client.luau`、サーバーの `Vfx.luau`・`KyotenService.luau`・`PlayerService.luau`・`SaishutsugekiService.luau`・`StageService.luau` と、`HibanaHade.luau`・`Kyoten.luau`）は、`c6d4984` の表の出典に行の番号つきで無い（`KyotenService.luau`・`PlayerService.luau`・`SaishutsugekiService.luau`・`StageService.luau` を行の番号つきで引いているのは、この README の「拾った commit」などの、その commit の時点の行だけである）。`9c26ecf` で窓口を足した `DebugCommand.luau` は、`d3d914f` で `c6d4984` と同じに戻った（表の出典に行の番号つきで無い）。
`48dd1c4` で、表の出典にあるファイルを `c6d4984` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`c6d4984` と `48dd1c4` の同じファイルの同じ行で読み比べ、どれも同じ文だった。`src/` を変えた9つの commit の間でも、どの commit の前後でも同じ文だった。「範囲」の表の `Config.luau` の2行は、`c6d4984` の2935行と2956行の文（下忍と上忍の `DisplayName`）を、`9c26ecf` の3024行と3045行、`2678865` の3030行と3051行、`d3d914f` の2926行と2947行、`48dd1c4` の2937行と2958行で見つけた）。

`48dd1c4` から `ecc340b` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2937行と2958行は、#49 の `ecc340b` で、HibanaHade 節の命中の波紋（`Hamon`）の注釈の1行が2行になり（クライアントがプレイヤーより手前の輪を縮めることを足した。1行増）、2行より前で、2938行と2959行になった（`ecc340b` のほかの `Config.luau` の注釈の直し（型の `HibanaHadeSection` の説明と、HibanaHade 節の説明・Shime・ShimeKo・Shogeki の注釈）は行の数が同じ。`c834c8f`・`19f840d` は `Config.luau` を変えていない）。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。
`TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`LabelSentakuController.luau`・`HUDController.luau`・`ButaiJotai.luau`・`Haichi.luau`・`Characters.luau`・`Title.luau`・`TitleController.luau`・`Kanki.luau` などの表の出典のファイルは、どれも変わっていない（`src/client` は、`HibanaController.luau` だけが変わった）。
`48dd1c4` と `ecc340b` で変わった6のファイル（テストを除く）のうち、`Config.luau` のほかの5（クライアントの `HibanaController.luau`、サーバーの `Vfx.luau`・`CombatService.luau`・`PlayerService.luau` と、`HibanaHade.luau`）は、`48dd1c4` の表の出典に行の番号つきで無い（`CombatService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `7656302` の `CombatService.luau:424-426` だけで、その commit の時点の行である。`PlayerService.luau` を引いているのも、上の「拾った commit」の、その commit の時点の行だけである）。
`ecc340b` で、表の出典にあるファイルを `48dd1c4` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`48dd1c4` と `ecc340b` の同じファイルの同じ行で読み比べ、どれも同じ文だった。`src/` を変えた3つの commit の間でも、どの commit の前後でも同じ文だった。「範囲」の表の `Config.luau` の2行は、`48dd1c4` の2937行と2958行の文（下忍と上忍の `DisplayName`）を、`ecc340b` の2938行と2959行で見つけた（`c834c8f`・`19f840d` では2937行と2958行のまま））。

`ecc340b` から `f4c5937` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2938行と2959行は、#49 の `7119765` で、HibanaHade 節の命中の波紋（`Hamon`）の注釈の1行が2行になり（踏ん張りの受け止めの琥珀の輪を足した）、Hamon に Funbari の値の10行が増えて（どれも2行より前で計11行。型の `HibanaHadeSection` の Hamon の行は Funbari を足して1行のまま）、2949行と2970行になり、#143 の `0e61498` で、型の Appearance 節（`AppearanceSection`）に BoneKotaiIdo の7行が増えて（2行より前）、2956行と2977行になった（同じ commit の Appearance 節の値と注釈の15行は、2行より後ろ。`c9931a3`・`531e640`・`406b44b`・`f4c5937` は `Config.luau` を変えていない）。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。
`TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`LabelSentakuController.luau`・`HUDController.luau`・`ButaiJotai.luau`・`Haichi.luau`・`Characters.luau`・`Title.luau`・`TitleController.luau`・`Kanki.luau` などの表の出典のファイルは、どれも変わっていない（`src/client` は、`HibanaController.luau` だけが変わった）。
`ecc340b` と `f4c5937` で変わった11のファイル（テストを除く。足した `JoninKarada.luau` を含む）のうち、`Config.luau` のほかの10（クライアントの `HibanaController.luau`、サーバーの `Hanno.luau`・`Vfx.luau`・`EnemyService.luau`・`GeninKotaiService.luau`・`JoninKotaiService.luau`・`KaradaService.luau` と、`JoninKarada.luau`・`Karada.luau`・`KaradaIdo.luau`）は、`ecc340b` の表の出典に行の番号つきで無い（`GeninKotaiService.luau` を行の番号つきで引いているのは、上の「拾った commit」の `6abb4d9` の行だけで、その commit の時点の行である）。
`f4c5937` で、表の出典にあるファイルを `ecc340b` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`ecc340b` と `f4c5937` の同じファイルの同じ行で読み比べ、どれも同じ文だった。`src/` を変えた6つの commit の間でも、どの commit の前後でも同じ文だった。「範囲」の表の `Config.luau` の2行は、`ecc340b` の2938行と2959行の文（下忍と上忍の `DisplayName`）を、`7119765` の2949行と2970行、`0e61498` の2956行と2977行で見つけた（`c9931a3` では2938行と2959行のまま、`531e640` では2949行と2970行のまま、`406b44b`・`f4c5937` では2956行と2977行のまま））。

`f4c5937` から `762facf` までに、表の出典にあるファイルの行はずれていない（文言も同じ）。
「範囲」の表の `Config.luau` の2956行と2977行は、`Config.luau` が変わっていないので、ずれない。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。
`TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`LabelSentakuController.luau`・`HUDController.luau`・`ButaiJotai.luau`・`Haichi.luau`・`Characters.luau`・`Title.luau`・`TitleController.luau`・`Kanki.luau` などの表の出典のファイルは、どれも変わっていない（`src/client` は変わっていない）。
`f4c5937` と `762facf` で変わった5つのファイル（テストを除く）の、サーバーの `EnemyService.luau`・`EventSceneService.luau`・`JoninKotaiService.luau`・`KaradaService.luau` と、`Motions.luau` は、`f4c5937` の表の出典に行の番号つきで無い。
`762facf` で、表の出典にあるファイルを `f4c5937` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`f4c5937` と `762facf` の同じファイルの同じ行で読み比べ、どれも同じ文だった。表の出典のファイルは、`src/` を変えた3つの commit のどれでも変わっていない。「範囲」の表の `Config.luau` の2行は、`f4c5937` と `762facf` の2956行と2977行で同じ文（下忍と上忍の `DisplayName`）だった）。

`762facf` から `0f20fd5` までに、表の出典にあるファイルのうち `Characters.luau`・`Buki.luau` の行と、「範囲」の表の `Config.luau` の行がずれた（文言は同じ）。
「範囲」の表の `Config.luau` の2956行と2977行は、#141 の `d822f32` で型に26行（`HitDef` の Doku、毒の色の `DokuHadeDef`、武器種ごとの色の `FurinukiBukishuIroDef` など）と値に110行（手裏剣セットの `Mitame`、HibanaHade 節の締めと毒の色、Furinuki 節の色と弧の Doku など）が増えて3092行と3113行になり、`e29a569` で刀セットの `Mitame`・締め・弧の132行が増えて3224行と3245行になり、`caf6046` で型の2行と斬馬刀セット・締め・弧の468行が増えて3694行と3715行になり、`0f20fd5` で型の Appearance 節に `GeninBukiIchi`・`GeninBukiMuki` の2行が増えて3696行と3717行になった（どれも2行より前。`d822f32` の24行と `6e03256` の8行は2行より後ろで、`e80ed8c` は行の数を変えていない）。
「範囲」の表の素材の出典の記録の `Sounds.luau`（30〜32行）・`Bgm.luau`（38〜40行）と、台詞（`Serifu.luau` の19〜69行）は、どのファイルも変わっていないので、ずれない。
`Characters.luau` は、#141 の `d822f32` で先頭の説明が1行増えたので、names.md の出典の行が次のようにずれた（`d822f32`・`caf6046` の武器種と武器の書き換えは行の数を変えていない）。
`Buki.luau` は、`d822f32` で `DokuShuriken` と注釈の2行（手裏剣の行より後ろ）、#142 の `6e03256` で `Buki.GENIN` と注釈と空行の3行、#141 の `e29a569` で先頭の説明の5行、`caf6046` で先頭の説明の1行が増えた（表の出典は書いた時点の行のまま残す）。

| ファイル | `762facf` の行 → `0f20fd5` の行 |
|---|---|
| `Characters.luau` | どれも1行後ろ。クランの名前 45-48 → 46-49、奥義の名前 53-56 → 54-57、キャラクターの名前 65・75・84・93・102 → 66・76・85・94・103、試験の首領の名前と頭文字 110・114 → 111・115、試験の上忍1〜5の名前と頭文字 118・122・127・131・136・140・146・150・155・159 → 119・123・128・132・137・141・147・151・156・160、試験の上忍1〜5の番号 123・132・141・151・160 → 124・133・142・152・161、戦場の名前の頭の表記 198・199 → 199・200、番号の付く形と名前の付く形 216・219 → 217・220 |
| `Buki.luau` | 手裏剣 24 → 33、大典太 25 → 36、牛刀 26 → 37。足した `Buki.DokuShuriken.Name` は `d822f32` の26行 → 35行、「範囲」の表の忍者刀は `6e03256` の32行 → 38行 |

`TouchControlsController.luau`・`MinimapController.luau`・`HikeiMai.luau`・`GekihaHyoji.luau`・`GekihaEnshutsu.luau`・`LabelSentakuController.luau`・`HUDController.luau`・`ButaiJotai.luau`・`Haichi.luau`・`Title.luau`・`TitleController.luau`・`Kanki.luau` などの表の出典のほかのファイルは、どれも変わっていない（`src/client` は、`KisekiController.luau`・`NageShurikenController.luau`・`EventSceneController.luau` だけが変わった）。
`762facf` と `0f20fd5` で変わった17のファイル（テストを除く）のうち、`Characters.luau`・`Buki.luau`・`Config.luau` のほかの14（クライアントの3つ、サーバーの `Vfx.luau`・`ActionService.luau`・`CombatService.luau`・`EnemyService.luau`・`JoninKotaiService.luau` と、`Appearance.luau`・`Furinuki.luau`・`HibanaHade.luau`・`JoninKarada.luau`・`Kiseki.luau`・`Motions.luau`）は、glossary.md と6つの画面の表の出典に行の番号つきで無い。
`0f20fd5` で、表の出典にあるファイルを `762facf` と突き合わせ、行を確かめた（glossary.md と6つの画面の表の `ファイル:行` の506か所（範囲は1行ずつ数えた）を、`762facf` と `0f20fd5` の同じファイルの同じ行で読み比べ、`Characters.luau` の36か所（names.md の31行）と `Buki.luau` の3か所（names.md の3行）のほかの467か所は同じ文だった。39か所は、`762facf` の行の文を `0f20fd5` の上の表の行で見つけた。「範囲」の表の `Config.luau` の2行は、`762facf` の2956行と2977行の文（下忍と上忍の `DisplayName`）を、`d822f32` の3092行と3113行、`e29a569` の3224行と3245行、`caf6046` の3694行と3715行、`0f20fd5` の3696行と3717行で見つけた。足した `Buki.DokuShuriken.Name` の1か所を数えると、次の照合からは507か所になる）。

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

#119 の軍団の詳細の兵力の文は、`0713a02` で [hud.md](hud.md) の「見ている味方部隊の詳細」の表に1行を足した（`Minimap.Shosai.Heiryoku`）。
#119 の PM判断（2026-10-22 15:54、本人の軍団情報の表示の感想）で、詳細の兵数・予備兵・上忍の体力の行を、軍団の残兵力の「兵力 {N}」1つにしたためである（消した10行は下の「消した文言」）。
英訳案は、日本語の兵力（再出撃の残り回数の Respawns）でなく、数えるものの残兵力で訳して Troops にした（開発の訳案。glossary.md の残兵力。下の「決めること」）。
3行目の兵力と士気は、英語は 14px で約168px で内側の約184px の9割を超えるので、ぎりぎりの印を付けた（推定）。
出典は `4fa0f02` の時点の行である（`0713a02` と同じ行）。

#182 の墨帯のカットインの朱の印は、`8688a48` で [hud.md](hud.md) の「撃破の表示」の下に「墨帯のカットイン」の節を作って1行を足した（`Sumiobi.In`）。
日本語は「秘\n計」を縦に積む印で、英語の Stratagem は縦に積まず、40×56px の印を超える見込みなので推定超過の印を付けた（下の「決めること」の墨帯の朱の印の英語）。
帯に出す節目の文と、秘計の名前・系統の名前・説明は今の行の文を引くので、行を足さず、出る場面に足した（下の「出る場面が変わった文言」）。
出典は `4fa0f02` の時点の行である（印の文は `8688a48` と同じ93行で、出す行は `8688a48` の400行から390行にずれた）。

#182 の秘計の墨帯の短い一文は、`4b32085` で [hikei-tokugi.md](hikei-tokugi.md) の「秘計の名前と効果の説明」の表に8行と、短い一文に入る割合の文の1行を足した（`Hikei.*.Tanbun`・`Hikei.Wariai.Bunno`）。
#182 の PM判断（2026-10-22 17:45）の次作業の1つ目で、墨帯の説明を選択画面の全文から、効果と対象が分かる演出専用の短い一文に替えたためである（兵糧庫は #136 の PM判断 2026-10-22 18:39 の文）。
英訳案は日本語の短い一文の意味を残した訳で、どれも狭いタッチの配置で末尾が切れる見込みなので推定超過の印を付け、30字台の短い訳を上の「対処案」に書いた（開発の訳案。下の「決めること」の墨帯の説明）。
日本語の短い一文も、決まり（全角1倍）では狭いタッチの配置で切れる見込みなので、日本語の推定超過の印を付けた（Studio に近い見積もりと、描画に合わせた見積もりの数も添えた）。
出典は `d53c771` の時点の行である（`Hikei.luau` は `4b32085` と同じ行）。

#182 の伏兵・爆破罠の実発火の墨帯の文は、`f842cd1` で [hud.md](hud.md) の「墨帯のカットイン」の表に5行を足した（`HikeiHakka.*`）。
#182 の PM判断（2026-10-22 18:47、本人の「爆破罠とか、伏兵とか、条件で後から発動する系のやつは、その時も秘計カットインして！」）で、遅れて効く秘計が実際に決まった瞬間にも、仕掛けた本人に秘計の帯を出すことにしたためである。
大きい文字の英訳案（Surprise Attack・Trap Detonated）は、札の秘計の名前（Ambush・Blast Trap）と並べると 1280×720 でも帯の右端を越える見込みで、説明の英訳案も狭いタッチの配置で切れる見込みなので、5行とも推定超過の印を付けた（爆破罠の説明は日本語も推定超過）。
出典は `d53c771` の時点の行である（`HikeiHakka.luau`・`SumiobiHyoji.luau` は `f842cd1` と同じ行）。

#181 の札の突撃と上忍の補充の帰還の知らせは、`d2035c6` で [hud.md](hud.md) の「見ている味方部隊の詳細」の表に1行（`Minimap.Shosai.Fuda.Gundan.Totsugeki`）と、「上忍の一時退避と再出撃の知らせ」の表に3行（`GundanNotice.Kikan.*`）を足した。
#181 の PM判断（2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」、18:46「補充へ戻る開始を右上で知らせる」）で、率いる兵も予備兵も無い上忍を前の防備の代わりに突撃させ、補充へ戻り始めた上忍を右上で知らせることにしたためである。
札の英訳案は、ほかの札と同じ様子の形の Charging で、札の 64px を約1px 超える見込みなので推定超過の印を付けた（glossary.md の突撃。短い案は Charge）。
知らせは、画面の日本語は本人の言葉の補充だが、拠点の守備の補充（`CONTEXT.md` の補充）と分けて再編の Regroup 系で訳した（開発の訳案。下の「決めること」）。
見出しと、再編先の入る下の文は、560×320 の約210px を超える見込みなので推定超過の印を付けた（下の文は約0.3px で、見積もりの誤差と同じくらい）。
出典は `d2035c6` の時点の行である（`d53c771` と同じ行）。

#181 の増援の部隊名は、`a02297d` で [hud.md](hud.md) の「見ている味方部隊の詳細」の表に1行を足した（`Minimap.Shosai.ButaiName.Zoen`）。
#181 の PM判断（2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）で、部隊を失った上忍を補充へ帰らせず、予備兵から出した増援の部隊を将のもとへ走らせて合流させることにしたためである（表示名を部隊に付けるのは `c62fef9`）。
英訳案は、上忍の部隊名（{jonin}'s Unit）と同じ形の {jonin}'s Reinforcements にした（`CONTEXT.md` の増援。開発の訳案。glossary.md の増援と、下の「決めること」）。
英語は「◆ 」付きで約250px で、札が無くても詳細の1行（約184px）を超える見込みなので推定超過の印を付けた（日本語は ◆ 味方将3の増援で約111px で、札を出す間の約116px にも収まる）。
走る間の2行目の「合流 → {上忍の名前}」は、今の `Minimap.Shosai.Jotai.IdouTo` と `Minimap.Shosai.Idou.Gouryu` の文なので、行を足さず、出る場面に足した（下の「出る場面が変わった文言」）。
出典は `a02297d` の時点の行である（`c62fef9` と同じ行）。

#138 の敵将の撃破の知らせは、`fb600bc` で [hud.md](hud.md) の「上忍の一時退避と再出撃の知らせ」の表に1行を足した（`GundanNotice.Uchitori.Title`）。
#138 の PM判断（2026-10-23 20:10）で、再起できない敵将の最終撃破（帳簿の退場）を、撤退の代わりに「{名前}を撃破！」と知らせ、専用の短い金属音と、撃破したプレイヤーのキャラクターの台詞「敵将、討ち取った！！」を添えることにしたためである（台詞は「範囲」の表で一覧の外）。
英訳案は、数の KOs でなく、勝敗の理由の討ち取るの defeat（glossary.md の撃破）で Defeated {name}! にした（{name} defeated! は名前が撃破した側にも読めるので採らなかった。開発の訳案。下の「決めること」）。
添える文は無く（`GundanNotice.detailOf` は空の文）、見出しを枠の高さの真ん中に置くので、下の文の行は足していない。
英語は 24px で約310px で、3つの幅とも 14px までに縮めて収まる見込み（14px で約181px）なので、印を付けていない。
出典は `e8ffeeb` の時点の行である（`fb600bc` と同じ行）。

#119 のミニマップの詳細の拠点の段は、`e8ffeeb` で [hud.md](hud.md) の「見ている味方部隊の詳細」の表に5行を足した（`Minimap.Shosai.Kyoten.Taikyu`・`Minimap.Shosai.Kyoten.Gun.*`・`Minimap.Shosai.Fuda.Kyoten.*`）。
#119 の PM判断（2026-10-23 20:01）で、詳細を味方軍と敵軍の2段にし、カメラで指した拠点も、耐久の数と所属の軍の名前で段に出すことにしたためである。
`e8ffeeb` は日本語の文字列を足していない（「耐久」は `LabelSentaku.luau:546`、軍の名前は `LabelSentaku.luau:162,163`、「孤立」は `LabelSentaku.luau:550`、「兵糧庫」は秘計の兵糧庫の名前の `Hikei.luau:120` を引く）。
拠点の段の3行目は、耐久に軍の名前を付けず（「耐久 80/80」）、軍の名前を右に1語で置くので、名札の2行目（`Label.Kyoten.Detail.*`）とも固定札の2行目（`KoteiFuda.*`）とも同じ文で書けない。
Key は PM判断（2026-10-22 11:45）で仮採用した決め方で、耐久の見出しと数を1つのテンプレート（`Minimap.Shosai.Kyoten.Taikyu`）にし、軍の名前（`Minimap.Shosai.Kyoten.Gun.*`）と状態の札（`Minimap.Shosai.Fuda.Kyoten.*`）を、固定札と同じ語でも詳細の Key として分けた（札の ID は詳細の札 `Minimap.Shosai.Fuda.*` の並び）。
英訳案は、固定札と同じく Forces を省いた Allied・Enemy と Durability、札は Isolated・Granary である（訳案）。
3行目は英語で内側の幅を超え、札を出す間は英語の長い拠点の名前の末尾が切れる見込みなので、3か所に推定超過の印を付けた（上の「はみ出しの推定と対処案」）。
出典は `e8ffeeb` の時点の行である。

#113 の伏兵の設置を断る理由は、`264a60f` で [hud.md](hud.md) の「秘計の知らせ」の表に1行を足した（`HikeiNotice.Failure.NearTeki`）。
#113 の PM判断（2026-10-24 14:51、本人の「潜んでなくても奇襲が成功する」）で、伏兵の設置地点（発動者の足元）から `Config.luau` の Fukuhei 節の SecchiKinshiRadius（仮の値 40）以内に生きている相手がいれば、置く前に断ることにしたためである（使用回数と予備兵は消費しない）。
知らせの見出しは秘計の名前（伏兵）なので、文に伏兵を繰り返さない（コードの注釈。英語も見出しの Ambush を繰り返さない）。
英訳案は、ほかの失敗の理由と同じ短い文の形の Enemies too close to set up にした（設置は glossary.md に語が無いので、開発の訳案の set up にした）。
失敗の知らせはプレイヤーの本人だけに出し、敵軍の将は断られる間は伏兵を選ばない（`HikeiHandan.luau` の fukuheiFuka）ので、敵軍の将の分は出ない。
英語は 14px で約186px、日本語は約182px で、約294px・約263px・約210px のどの幅でも9割に届かないので、印を付けていない（推定。上の「秘計の知らせの並びの幅」）。
出典は `264a60f` の時点の行である（`bdfb6fe` と同じ行）。

#102 の奪回の動きの理由は、`1a93998` で [hud.md](hud.md) の「見ている味方部隊の詳細」の表に1行を足した（`Minimap.Shosai.Idou.Dakkai`）。
#102 の PM判断（2026-10-28 09:45 の1）で、防衛・救援の部隊（と増援を待つ防衛・救援の上忍）の担当の拠点を相手の軍に取られたら、取り返しに向かい、中にとどまって落とすまで攻めることにしたためである（前は取られた拠点へ「帰還 → {拠点}」で向かい、中で「守備（{拠点}）」か、中の相手の守備への「迎撃 → {相手}」と出た。下の「出る場面が変わった文言」）。
2行目は、向かう間も拠点の中にとどまって攻める間も「奪回 → {拠点}」（`Minimap.Shosai.Jotai.IdouTo` の `{riyu}`）で、拠点の中の待機は守備の2行目の代わりに `ButaiJotai.luau:556` で組む。
英訳案は、制圧（glossary.md の Capture）された拠点を取り返すので Recapturing にし、ほかの動きの理由と同じく行の頭に出るので頭を大文字にした（glossary.md に奪回の語は無いので、開発の訳案）。
英語の Recapturing → Foot of the Pass は 14px で約216px で、詳細の1行（約184px）の末尾が切れる見込みである（日本語の奪回 → 峠のふもとは約120px）。
ほかの動きの理由と同じく、印は2行目の `Minimap.Shosai.Jotai.IdouTo`（前からの推定超過）の行に付け、奪回の行と「見積もり」の表には足していない（`1a93998` で奪回の行に付けた推定超過と79か所の数は、この照らし直しで直した。上の「はみ出しの推定と対処案」）。
出典は `1a93998` の時点の行である（`d15ceb2` と同じ行）。

#144 #131 の出撃前の秘計の欄のタッチの案内と札は、`3f05891` で [hikei-tokugi.md](hikei-tokugi.md) の「出撃前の秘計の欄」の表に2行を足した（`Selection.Hikei.HintTouch`・`Selection.Hikei.BadgeMineTouch`）。
タッチで遊んでいる間（`Ui.isTouchInput`。戦闘でタッチの操作ボタンを出す判断と同じ `TouchControls.isActive` で、Studio のテストプレイはタッチとみなさない）は、戦闘では左上のタッチの操作ボタンの枚（名前だけで、番号やキーの札は無い）を押し、1〜3 のキーが無いので、案内と札にキーボードのボタン表記を添えないことにしたためである（前は入力の種類が Touch のとき `Ui.label` がキーボードの表記を返し、「3枚まで。選んだ順に、戦闘中は 1・2・3 で使う」「1枚目  1」と出た。下の「出る場面が変わった文言」）。
文は案内の `{Hikei.MOCHIKOMI_MAX}枚まで`（`HikeiSection.luau:64`）と、札の `{slot}枚目`（`HikeiSection.luau:275`。キーボードとゲームパッドの `{slot}枚目  {label}` と同じ行の、もう一方の形）である。
どちらもキーボードとゲームパッドの文の前半と同じ語なので、英訳案も今の訳の前半の Up to {max} と Slot {slot} にした（上の「英訳案の書き方」の「数のあとの「枚」」の `Slot 1`）。
入力の種類で文の形が変わるので、イベントシーンのスキップ（hud.md の `Skip.Touch`・`Skip.WithKey`）と同じく、タッチの形を別の行にした（タイトル画面の `Title.Hajimeru` は、同じ定数の文にキーの表記を続けるだけなので1行のまま備考に書いている）。
今の2行（`Selection.Hikei.Hint`・`Selection.Hikei.BadgeMine`）は、画面の列に「キーボードとゲームパッド」を書き足した（下の「直した文言」）。
英語は Up to 3 が 14px で約48px（欄の 432px）、Slot 1 が 14px の太字で約42px（札の右上の約127px）、日本語は 3枚まで が約50px、1枚目 が約39px で、どれも9割に届かないので印を付けていない（推定。上の「はみ出しの推定と対処案」）。
出典は `3f05891` の時点の行である。

#138 のタイトル画面のクレジットは、`26e757b` で [title-lobby.md](title-lobby.md) の「タイトル画面」の表に1行を足した（`Title.Credit`）。
#138 の PM判断（2026-10-30）で、祝賀・良報の音（敵将の最終撃破・自分の軍の拠点の制圧・上忍の軍団の知らせの良報）を OtoLogic の歓声（CC BY 4.0）の一部に替えることにし、その素材を使う間は、使用条件の表示としてタイトル画面のはじめるの下にクレジットを出すことにしたためである。
文は `Kanki.CREDIT`（`Kanki.luau:46`）の1つで、`Title.creditsOf` が歓声を使っているとき（素材のアセット ID を `Config.luau` の Kanki 節の Id に入れたときか、窓口の `SetKankiShiken` で試しているとき）だけ1行の並びで返し、`TitleController.luau` の `refreshCredit` がタイトル画面を開くたびに、はじめるの下の行（`Credit`）に書く。
`26e757b` では素材が未登録（Id が nil）で、窓口で試す間だけ出た。`e0bc177` で素材を登録したので、入室したときのタイトル画面にいつも出る（下の「出る場面が変わった文言」）。
英訳案は、使用条件の表示なので配布元の名前（OtoLogic）とライセンスの名前（CC BY 4.0）を訳さずに残し、効果音を Sound effects、一部編集を Partially edited にして、全角の「：」「（）」「／」を半角の「: 」「()」「 / 」にした（上の「英訳案の書き方」。区切りの後の頭は、hud.md の `GundanNotice.Taihi.Detail` の Awaiting respawn / Reserves と同じく大文字）。
CC BY 4.0 は素材を変えたかどうかを示すよう求めるので、Partially edited は省かない（短くするなら Edited）。
英語は 18px で約463px、日本語は約365px で、一番狭い 560×320 の中身の幅 544px でも1行に収まり、9割に届かないので印を付けていない（推定。上の「はみ出しの推定と対処案」）。
出典は `26e757b` の時点の行である（`4d0e7ac` と同じ行）。

#141 の酉花の武器の名前は、`d822f32` で [names.md](names.md) の「武器」の表に1行を足した（`Buki.DokuShuriken.Name`）。
#141 の PM判断（2026-11-01 16:07）で、酉花の武器を、NINJAMCP の手裏剣を毒の見た目と武器種にした本作の ID の `DokuShuriken` にしたので、`Buki.names` に行が増え、出撃前の札（`CharacterSection.luau:81` の `Buki.names[character.buki]`）は酉花でこの行を引く。
文は `Buki.Shuriken.Name` と同じ「手裏剣」（毒は奥義の名前の毒手裏剣で言う）で、画面の文は変わらない。
データの文言はそのデータの ID を Key に借りる（上の「ID（仮）」）ので、同じ文でも行を分けた（`Buki.names` の ID で引く表にしたときに、酉花の行が欠けないため）。
英訳案も `Buki.Shuriken.Name` と同じ Shuriken にし、識別子の DokuShuriken を表示名にしていない。`Buki.Shuriken.Name` の備考は、#012 の酉花を外して #001 の刃だけにした。
英語の幅は前の酉花の札と同じなので、印を付けていない（`Ougi.PoisonShuriken.Name` の印はそのまま）。
出典は `d822f32` の時点の行である（`0f20fd5` では35行）。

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
迎え撃ちの2行目（hud.md の `Minimap.Shosai.Jotai.Geigeki`）は、`441f09e`（#181 の PM判断 2026-10-23 00:38 の続き「合流を待つ将の永久停止…がないこと」）で、頭の「迎撃」が定数（`ButaiJotai.GEIGEKI`）に移り、迎え撃ちに向かう部隊と、増援を待つ防衛の上忍の迎え撃ちの2か所で「{迎撃} → {相手の部隊名}」と組むようになった。
つなげた文は前と同じなので、日本語・英訳案・状態は変えず、画面・出典・備考を直した。
英語も同じ1つの文（Intercepting → {ikisaki}）を Key にでき、頭と行き先を分ける必要は無い（定数は、2か所で同じ字を使うためのもの）。

| ID（仮） | `c62fef9` の画面と出典 | `441f09e` の画面と出典 |
|---|---|---|
| `Minimap.Shosai.Jotai.Geigeki` | 詳細の2行目（迎え撃ちに向かう進軍）（`ButaiJotai.luau:491` の `迎撃 → {ikisaki}` の文。hud.md の前の出典は `3b1f015` の時点の161行） | 詳細の2行目（迎え撃ちに向かう進軍と、増援を待つ防衛の上忍の迎え撃ち）（`ButaiJotai.luau:245` の `GEIGEKI`。組むのは部隊の517行と部隊を失った上忍の616行） |

上忍の軍団の知らせの予備兵なしの見出し（hud.md の `GundanNotice.Fuka.Title`）は、`fb600bc`（#138 の PM判断 2026-10-23 20:10）で「{name}は再出撃不可」から「{name}が一時退避」に変わった。
予備兵が無くても、伏兵の返却で予備兵が戻れば再起できるので、再出撃不可と断定しないためである（下の文の「予備兵なし」は同じ）。
英訳案を一時退避と同じ {name} withdrew に直し、出典を `e8ffeeb` の行にした（状態は訳案のまま）。
日本語と英訳案は `GundanNotice.Taihi.Title` と同じになったが、知らせの種類（Fuka）と下の文が違い、コードの文も別の行なので、行はまとめていない。
英語は 14px で約170px になり、560×320 の約210px にも入るので、推定超過の印を外した（上の「はみ出しの推定と対処案」）。

| ID（仮） | 前の日本語と英訳案と出典 | `e8ffeeb` の日本語と英訳案と出典 |
|---|---|---|
| `GundanNotice.Fuka.Title` | {name}は再出撃不可、{name} can't respawn（`GundanNotice.luau:108`。`1ca9846` の時点。hud.md の前の出典は `ed76ce1` の時点の83行） | {name}が一時退避、{name} withdrew（`GundanNotice.luau:126`。出すのは `HikeiNoticeController.luau:327`） |

ミニマップの詳細の3行目（hud.md の `Minimap.Shosai.Heiryoku`・`Minimap.Shosai.Shiki.Plain`）は、`31b71bc`（#119 の PM判断 2026-10-23 21:14）で首領の段の3行目にも出るようになった。
兵力は部隊と同じ `heiryokuRow` が組み（首領の軍団の残兵力）、士気は首領の段を組む `shuryoShosaiOf` が部隊と同じ文「士気 {N}」を別の行で組む（首領の軍の全体の士気。届いていなければ空にする）。
文と英訳案は同じなので、日本語・英訳案・状態は変えず、画面・差込変数・出典を直した（英語も同じ Troops {heiryoku}・Morale {shiki} で書けるので、Key は1つのままにした）。

| ID（仮） | `e8ffeeb` の画面と出典 | `84b61f0` の画面と出典 |
|---|---|---|
| `Minimap.Shosai.Heiryoku` | 詳細の3行目の左（部隊と、部隊を失った上忍）（`ButaiJotai.luau:526`。`0713a02` の時点） | 詳細の3行目の左（部隊と、部隊を失った上忍と、首領）（同じ。首領の段も `heiryokuRow` で組む） |
| `Minimap.Shosai.Shiki.Plain` | 詳細の3行目の右（部隊）（`ButaiJotai.luau:549`。`0713a02` の時点） | 詳細の3行目の右（部隊と首領）（部隊は同じ。首領は `ButaiJotai.luau:678`、出すのは `MinimapController.luau:987`） |

落石地点の名札の2行目（hud.md の `Label.Rakuseki.Detail`）と落石の墨帯の短い一文（hikei-tokugi.md の `Hikei.Rakuseki.Tanbun`）は、`80a30e3`（#114 の PM判断 2026-10-24 15:45「#162 の短い表示文は『道を塞ぎ、敵の兵站を切る』を基準に修正可（自軍が通れるように読める『敵の道』表現をやめ、追加注釈は増やさない）」）で変わった。
`2ad3569` から落石の岩は落とした軍の部隊も止めるのに、名札の「敵の道」は自軍が通れるように読めたためである（注釈は足していない）。
名札は「道を塞ぎ、敵の兵站を切る」になり、短い一文は「兵站線」を「兵站」にして同じ基準にそろえた（選択画面の説明の `Hikei.Rakuseki.Description` は「敵の道」を使っていないので変わらない）。
英訳案も、名札は敵の道と読める Blocks enemy routes（PM判断 2026-10-19 09:45 で仮採用した短い案）をやめて Blocks the road, cuts enemy supply にし、短い一文は the enemy supply line を enemy supply にした（道は秘計の説明と同じ road、兵站は glossary.md の兵站線の supply）。
出典を `80a30e3` の行にした（状態は訳案のまま）。
名札の2行目の英語は 12px でも約222px で名札の2行目（約154px）を超える見込みになり、推定超過の印を付けた。短い一文は推定超過のまま、英語の切れる画面が減った（上の「はみ出しの推定と対処案」）。
その後の #162 の PM判断（2026-10-24 17:45）で、名札の2行目の英訳案は短い訳の Cuts enemy supply にし、推定超過の印を外した（下の「判断の記録」。日本語と出典は変わらない。下の表の英訳案は `80a30e3` の時点のもの）。

| ID（仮） | 前の日本語と英訳案と出典 | `80a30e3` の日本語と英訳案と出典 |
|---|---|---|
| `Label.Rakuseki.Detail` | 落石で敵の道を塞げる、Blocks enemy routes（`LabelSentaku.luau:125`。`2787d49` の時点。`c7c3f5a` は170行） | 道を塞ぎ、敵の兵站を切る、Blocks the road, cuts enemy supply（`LabelSentaku.luau:172`） |
| `Hikei.Rakuseki.Tanbun` | 道を塞ぎ、敵の兵站線を切る（一本道は{seconds}秒）、Block the road and cut the enemy supply line ({seconds}s on the only road)（`Hikei.luau:104`。`d53c771` の時点） | 道を塞ぎ、敵の兵站を切る（一本道は{seconds}秒）、Block the road and cut enemy supply ({seconds}s on the only road)（`Hikei.luau:105`。帯の文にするのは `Sumiobi.luau:599`、出すのは `SumiobiHyoji.luau:616`） |

伏兵の説明（hikei-tokugi.md の `Hikei.Fukuhei.Description`）と墨帯の短い一文（`Hikei.Fukuhei.Tanbun`）は、`86f8b64`（#113 の PM判断 2026-10-24 本人プレイFB）で、潜む時間の期限の `{seconds}` を外した。
伏兵の待機の 120 秒の期限（`Config.luau` の Hikei 節の Duration.Fukuhei）を撤廃し、その戦闘で奇襲するまで潜むようにしたためである（敵軍の伏兵も同じ）。
英訳案も for {seconds}s を外し、差込変数を無しにした（日本語・英訳案・差込変数は `86f8b64` で一緒に直してあった。この照らし直しで、出典を `86f8b64` の行にし、長さの見積もりを数え直した。状態は訳案のまま）。
説明の英語は104字から95字になったが、説明の枠の3行を超える見込みのまま（4〜5行）で、短い訳は3行に入る見込みになった。短い一文は、英語が63字から54字、日本語が23字から19字になり、どちらも推定超過のまま切れる画面が減った（上の「はみ出しの推定と対処案」）。

| ID（仮） | 前の日本語と英訳案と出典 | `86f8b64` の日本語と英訳案と出典 |
|---|---|---|
| `Hikei.Fukuhei.Description` | 足元に味方の部隊を{seconds}秒潜ませ、近づいた敵の部隊を奇襲して士気を下げる、Hide an allied unit at your feet for {seconds}s. It ambushes enemy units that approach and lowers their morale（`Hikei.luau:80`。`210076b` の時点。`a320a09` は94行） | 足元に味方の部隊を潜ませ、近づいた敵の部隊を奇襲して士気を下げる、Hide an allied unit at your feet. It ambushes enemy units that approach and lowers their morale（`Hikei.luau:97`） |
| `Hikei.Fukuhei.Tanbun` | 足元に部隊を{seconds}秒潜ませ、近づく敵を奇襲する、Hide a unit at your feet for {seconds}s to ambush approaching enemies（`Hikei.luau:95`。`d53c771` の時点。`a320a09` も95行） | 足元に部隊を潜ませ、近づく敵を奇襲する、Hide a unit at your feet to ambush approaching enemies（`Hikei.luau:98`。帯の文にするのは `Sumiobi.luau:582`、出すのは `SumiobiHyoji.luau:614`） |

出撃前の秘計の欄の案内と、本人が選んだ枚の札（hikei-tokugi.md の `Selection.Hikei.Hint`・`Selection.Hikei.BadgeMine`）は、`3f05891`（#144 #131）で、タッチで遊んでいる間は出さず、ボタン表記を添えない形（上の「足した文言」の `Selection.Hikei.HintTouch`・`Selection.Hikei.BadgeMineTouch`）に替わるようになった。
キーボードとゲームパッドで出す文は前と同じなので、日本語・英訳案・状態は変えず、画面を直した。
札は文を組む行が条件の式（`if label then {slot}枚目  {label} else {slot}枚目`）に書き換わったので、出典も `3f05891` の行にした（案内の63行は文が同じで、行だけがずれた。下の「出典の行のずれ」）。
推定超過の印と見積もりは、キーボードとゲームパッドの形で数えていたので変わらない。

| ID（仮） | `9b64b6f` の画面と出典 | `3f05891` の画面と出典 |
|---|---|---|
| `Selection.Hikei.Hint` | 欄の案内（`HikeiSection.luau:63`。タッチでもキーボードの表記で出した） | 欄の案内（キーボードとゲームパッド）（`HikeiSection.luau:63` のまま。`3f05891` の時点は70行） |
| `Selection.Hikei.BadgeMine` | 札の右上（本人が選んだ）（`HikeiSection.luau:267` の `{slot}枚目  {slotLabel(slot)}`。タッチでもキーボードの表記で出した） | 札の右上（本人が選んだ。キーボードとゲームパッド）（`HikeiSection.luau:275` の `{slot}枚目  {label}`。タッチの `{slot}枚目` と同じ行） |

ミニマップの詳細の上忍の部隊名（hud.md の `Minimap.Shosai.ButaiName.Jonin`）は、`62fd618`（#119 の PM判断 2026-10-29、本人の表示文言の感想「なくても通じる言葉はとことん削る」の「右上の武将情報の名前表示『XXの部隊』を『XX』に」）で、「{上忍の名前}の部隊」から上忍の名前だけになった。
表示名を決める `ButaiJotai.nameOf` が、率いる上忍がいれば上忍の戦場の名前（names.md の `Senjo.*`）をそのまま返す。
詳細の1行目は「◆ 味方将3の部隊」から「◆ 味方将3」に、同じ表示名を使う2行目の交戦と迎え撃ちの相手（`Minimap.Shosai.Jotai.Kosen` の `{aite}`・`Minimap.Shosai.Jotai.Geigeki` の `{ikisaki}`）は「交戦 vs 敵将1の部隊」「迎撃 → 敵将1の部隊」から「交戦 vs 敵将1」「迎撃 → 敵将1」になる（味方・敵とも同じ）。
PM判断の「対訳下書きは該当表示だけ追従させます」に沿って、この行の日本語を {jonin}、英訳案を 's Unit を外した {jonin} にし、出典を `62fd618` の行にした（状態は訳案のまま）。
伏兵部隊・{拠点}の守備・{上忍}の増援の部隊名（`Minimap.Shosai.ButaiName.Fukuhei`・`Minimap.Shosai.ButaiName.Shubi`・`Minimap.Shosai.ButaiName.Zoen`）と、相手が分からないときの「敵の部隊」（`Minimap.Shosai.Jotai.AiteFallback`）、ほかの画面の「部隊」は変えていない（PM判断の「他の画面の『部隊』の全置換は不要」）。
部隊を失った上忍の1行目（names.md の `Senjo.*`）と同じ字になり、この行で訳す字は無くなったが、部隊名の決め方の記録として行は残した（LocalizationTable に入れるときは、名前の Key だけで足りる見込み）。
英語は ◆ Allied Jonin 3 で約122px（前は約169px）になり、札が無ければ1行に入るが、札を出す間の約116px は超えるので、推定超過の印は残る。交戦と迎え撃ちの相手の見積もりも数え直した（印は変わらない。上の「はみ出しの推定と対処案」）。
`0e2dad8`（#119 #139）で、Studio のテストプレイの日本語の画面（試験用ステージ）で、上段の「◆ 味方将3」「交戦 vs 敵将1」と、下段の「◆ 敵将1」「交戦 vs 味方将3」を撮った画像が `docs/shots/119/2026-10-29-shosai-namae.jpg` に置かれた（英語の画面は無い）。

| ID（仮） | 前の日本語と英訳案と出典 | `62fd618` の日本語と英訳案と出典 |
|---|---|---|
| `Minimap.Shosai.ButaiName.Jonin` | {jonin}の部隊、{jonin}'s Unit（`ButaiJotai.luau:138`。`3b1f015` の時点で、`46eabd8` は397行） | {jonin}、{jonin}（`ButaiJotai.luau:397` の `return joninName`。部隊に付けるのは `ButaiService.luau:510`、出すのは `MinimapController.luau` の詳細の1行目と、交戦と迎え撃ちの相手の名前） |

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

`0713a02`（#119 #181）で、次の10行の文言が画面に出なくなったので、hud.md から消した。
#119 の PM判断（2026-10-22 15:54）で、ミニマップの下の軍団の詳細を、軍団の残兵力の「兵力 {N}」1つと名前・状態・士気の3行にし、兵数の内訳・予備兵の数・上忍の体力と低下を外したためである。
文（`ButaiJotai.luau` の兵数の行・予備兵を添える文・士気に添える上忍の体力と低下・部隊を失った上忍の体力の行。`0697f7a` の時点の行）をコードから消した。
部隊なし（`Minimap.Shosai.Heisu.ButaiNashi`）と士気（`Minimap.Shosai.Shiki.Plain`）は3行目の右に残り、予備兵なしの語は2行目の待つ理由（`Minimap.Shosai.GundanRiyu.NoYobihei`）に残る。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Heisu.Plain` | 兵 {heisu} | Troops {heisu} | 3行目の部隊の兵数（`ButaiJotai.luau:536`）を消し、軍団の残兵力の `Minimap.Shosai.Heiryoku` に替えた |
| `Minimap.Shosai.Heisu.Kosen` | 兵 {kijun}→{heisu}  敵兵 {aiteHeisu} | Troops {kijun}→{heisu}  Enemy Troops {aiteHeisu} | 交戦を始めたときからの兵数の変化と相手の兵数（`ButaiJotai.luau:542,550`）を消した。相手の名前は2行目に残る |
| `Minimap.Shosai.Shiki.Jonin` | 士気 {shiki}  上忍 {joninHealth}/{joninMaxHealth} 低下 | Morale {shiki}  Jonin {joninHealth}/{joninMaxHealth} Low | 士気に添える率いる上忍の体力と低下（`ButaiJotai.luau:575,577`）を消した。士気は `Minimap.Shosai.Shiki.Plain` で残る |
| `Minimap.Shosai.Shiki.JoninOnly` | 上忍 {joninHealth}/{joninMaxHealth} 低下 | Jonin {joninHealth}/{joninMaxHealth} Low | 部隊を失った上忍の体力の行（`ButaiJotai.luau:633,635`）を消した |
| `Minimap.Shosai.Heisu.PlainYobi` | 兵 {heisu} ・ 予備 {yobihei} | Troops {heisu} / Reserves {yobihei} | 兵数に添える軍団の予備兵（`ButaiJotai.luau:219,522`）を消した |
| `Minimap.Shosai.Heisu.KosenYobi` | 兵 {kijun}→{heisu} ・ 予備 {yobihei} | Troops {kijun}→{heisu} / Reserves {yobihei} | 同じく消した |
| `Minimap.Shosai.Heisu.ButaiNashiYobi` | 部隊なし ・ 予備 {yobihei} | No unit / Reserves {yobihei} | 部隊を失った上忍の部隊なしに添える予備兵（`ButaiJotai.luau:645`）を消した。部隊なしは3行目の右に残る |
| `Minimap.Shosai.Heisu.PlainYobiNashi` | 兵 {heisu} ・ 予備兵なし | Troops {heisu} / No reserves | 再起待ちで予備兵が無いときの「予備兵なし」（`ButaiJotai.luau:220,520`）を消した。上忍が戻れないことは2行目の `Minimap.Shosai.Jotai.SaishutsugekiFuka` で示す |
| `Minimap.Shosai.Heisu.KosenYobiNashi` | 兵 {kijun}→{heisu} ・ 予備兵なし | Troops {kijun}→{heisu} / No reserves | 同じく消した |
| `Minimap.Shosai.Heisu.ButaiNashiYobiNashi` | 部隊なし ・ 予備兵なし | No unit / No reserves | 同じく消した |

`2d0e33b`（#182 #178）で、次の11行の文言が画面に出なくなったので、hud.md から消した。
#182 の PM判断（2026-10-22 18:46、本人の 18:43 の要望）で、通常の画面を静かにして撃破と秘計の見せ場との差を強めるため、戦闘の HUD の操作の案内（左下の枠の上の横長の行）と、案内が消えている間の「操作」の札と、出し直す H・十字キー下を消したためである。
操作の名前と「操作」の札の文と秘計の表記（`InputMap.luau` の `hints`・`HikeiLabels`・`Sosa` と `HUDController.luau` の `fudaText`。`4fa0f02` の時点の行）は、コードから消した。
通常攻撃とチャージ攻撃のキーボードの表記は `InputMap.luau` の `labels` に残るが、どの画面にも出さない（README の操作の表だけ）。
案内は `d3c1410` から `2d0e33b` の前まで、出撃の開始と入力の種類が変わったときに 8 秒出して 0.5 秒で消し、消えている間は左端に「操作」の札を出していた（`Config.luau` の SosaAnnai 節。`2d0e33b` で消した）。
案内の行の幅は、日本語はキーボードの表記で推定 約518px・実測 397px、ゲームパッドの表記で推定 約381px・実測 273px（#182 の Studio の確認、2026-10-21）、英語は推定でキーボードの表記 約542px・ゲームパッドの表記 約399px（未測定）だった。
英語のキーボードの表記は左下の枠（460px）を超える推定超過で、PM判断（2026-10-21 11:50）で操作の単位で2行に折り返す仮の方針にしていた（案内ごと消えたので、印を外した。上の「はみ出しの推定と対処案」）。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Input.Hint.Attack` | 通常攻撃 | Attack | 操作の案内の項目（`InputMap.luau:156` の `hints`）を消した。タッチの攻撃のボタン（`TouchControls.Attack`）は別の文で残る |
| `Input.Hint.ChargeKogeki` | チャージ攻撃 | Charge Attack | 同じく消した（`InputMap.luau:157`） |
| `Input.Hint.Guard` | ガード | Guard | 同じく消した（`InputMap.luau:158`） |
| `Input.Hint.Ougi` | 奥義 | Ougi | 同じく消した（`InputMap.luau:159`）。左下の枠の見出しの `Hud.OugiLabel` は残る |
| `Input.Hint.Hikei` | 秘計 | Stratagem | 同じく消した（`InputMap.luau:160`） |
| `Input.Label.Attack.Keyboard` | 左クリック・Z | Left Click/Z | 案内だけに出していた表記。`InputMap.luau:41` の `labels` は残るが、どの画面にも出さない |
| `Input.Label.ChargeKogeki.Keyboard` | 右クリック・X・E | Right Click/X/E | 同じく（`InputMap.luau:48`） |
| `Input.Label.Hikei.Keyboard` | 1〜3 | 1-3 | 案内で秘計の枚をまとめて出す表記（`InputMap.luau:144` の `HikeiLabels`）を消した。秘計の枚のキーの札は1つずつの 1・2・3（英字だけ） |
| `Input.Label.Hikei.Gamepad` | 十字キー | D-Pad | 同じく消した。秘計の枚の十字キー左・上・右（`Input.Label.Hikei*.Gamepad`）は残る |
| `Input.Label.Sosa.Gamepad` | 十字キー下 | D-Pad Down | 案内を出し直すボタン（`InputMap.luau:91` の `InputMap.Sosa`）を消した。十字キーの下は戦闘で使っていない。PM判断（2026-10-21 11:50）の仮訳は記録として残す（下の「判断の記録」） |
| `Hud.SosaFuda` | {key} 操作 | {key} Controls | 「操作」の札（`HUDController.luau:155` の `fudaText`）を消した。PM判断（2026-10-21 11:50）の仮訳は記録として残す |

`13c2e5d`（#89）で、次の1行の文言が画面に出なくなったので、hud.md から消した。
#89 の PM判断（2026-10-22 18:41「複数軍団同時に戦ってほしい」）で、交戦中の敵の部隊に近づいた部隊を手前で止めず、同じ相手と交戦させることにしたためである。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Taiki.Junban` | 交戦の順番待ち | Waiting to engage | サーバー（`ButaiService.luau`）が部隊の Attribute の Junban を書かなくなり、待つ理由の Junban も出さない。文（`ButaiJotai.luau:244` の TAIKI）は残るが、画面に出る場面が無い |

`d2035c6`（#181 #102）で、次の1行の文言が画面に出なくなったので、hud.md から消した。
#181 の PM判断（2026-10-22 18:42「兵力が尽きた生存将は戦い続ける」）で、率いる兵も予備兵も無い上忍を、上忍だけで拠点を守って待つ防備でなく、突撃させることにしたためである。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Fuda.Gundan.Bobi` | 防備 | Defending | 帳簿の状態の防備（`Gundan.luau` の Jotai の Bobi）を消し、突撃（`Minimap.Shosai.Fuda.Gundan.Totsugeki`）に替えた。札の文（`ButaiJotai.luau:183` の GUNDAN_JOTAI）は残る。部隊を失った上忍の2行目の防備（`Minimap.Shosai.Jotai.Bobi`・`Minimap.Shosai.Jotai.BobiAt`）は、上忍の動きのコードで出る作りのまま残した（下の「出る場面が変わった文言」） |

`a02297d`（#181）で、次の15行の文言が画面に出なくなったので、hud.md から消した。
#181 の PM判断（2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）で、部隊を失って生き残った上忍を補充（再編）へ帰らせず、増援を受けながら戦わせることにしたためである。
帳簿（`Gundan.luau`）は帰還・帰還不能・再編中断に入らなくなった（再起の後の再編を止めるときも、ほかの拠点を選び直さずに再編を打ち切り、健在・増援・突撃に移す）。
文はどれも `ButaiJotai.luau`・`GundanNotice.luau` に残り（行は `c62fef9` の時点）、窓口と記録の互換のために型と関数も残るが、画面に出る場面が無い（窓口 `SetSeiatsuSaisetsuzoku` の比べる設定を入れても、再編中断に入らない）。
英訳案の見積もりは、消す前の値を下の表に残した（推定。どれも実測は無い）。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Fuda.Gundan.Kikan` | 帰還 | Returning | 帳簿の状態の帰還に入らない。札の文（`ButaiJotai.luau:184` の GUNDAN_JOTAI）は残る。英語は札 64px に約69px の推定超過で、短い案は Return だった。動きの理由の帰還（`Minimap.Shosai.Idou.Kikan`）は残る |
| `Minimap.Shosai.Fuda.Gundan.KikanFuno` | 帰還不能 | Cut off | 帳簿の状態の帰還不能に入らない（`ButaiJotai.luau:185`）。英語は約47px で印は無かった |
| `Minimap.Shosai.Fuda.Gundan.SaihenChudan` | 再編中断 | Disrupted | 帳簿の状態の再編中断に入らない（`ButaiJotai.luau:191`）。英語は約69px の推定超過で、短い案は Stalled だった |
| `Minimap.Shosai.Jotai.ChudanTo` | {chudan} → {saki} | {chudan} → {saki} | 再編中断の2行目（`ButaiJotai.luau:388`）。英語は Base lost → Foot of the Pass で約199px の推定超過だった |
| `Minimap.Shosai.Jotai.ChudanMachi` | {chudan}・{machi} | {chudan} / {machi} | 再編中断の2行目（`ButaiJotai.luau:395`）。英語は Base lost / no destination で約174px のぎりぎりで、短い案は nowhere だった |
| `Minimap.Shosai.Jotai.Erabinaoshi` | 選び直し中 | rerouting | 再編中断の `{machi}`（`ButaiJotai.luau:221` の `ERABINAOSHI` を `ButaiJotai.luau:395` で入れる）。同じ文の待つ理由の `Minimap.Shosai.Taiki.Erabinaoshi`（Rerouting）は残る |
| `Minimap.Shosai.Chudan.Soshitsu` | 拠点喪失 | Base lost | 再編中断の理由（`ButaiJotai.luau:203` の CHUDAN） |
| `Minimap.Shosai.Chudan.Koritsu` | 孤立 | Isolated | 同じく（`ButaiJotai.luau:204`）。孤立の語は名札・固定札・ミニマップの字に残る |
| `Minimap.Shosai.Chudan.Kiken` | 危険 | Danger | 同じく（`ButaiJotai.luau:205`） |
| `Minimap.Shosai.Chudan.NoRoute` | 経路なし | No route | 同じく（`ButaiJotai.luau:206`） |
| `Minimap.Shosai.GundanRiyu.NoRoute` | 帰り道なし | no way back | 再編中断の `{machi}` だけに出た待つ理由（`ButaiJotai.luau:213` の GUNDAN_RIYU）。再出撃待ちの理由にはならない（`Gundan.saikisakiOf` は行き先なし・行き先が危険だけを返す）。同じ文の待つ理由の `Minimap.Shosai.Taiki.KeiroNashi` は残る |
| `Minimap.Shosai.GundanRiyu.NoYobihei` | 予備兵なし | no reserves | 同じく（`ButaiJotai.luau:214`）。予備兵が無くて再起できないことは、2行目の `Minimap.Shosai.Jotai.SaishutsugekiFuka` で示す |
| `GundanNotice.Kikan.Title` | {name}が補充に戻る | {name} returns to regroup | 上忍の補充の帰還の知らせの見出し（`GundanNotice.luau:110`）。帳簿が帰還に入らないので、知らせるかの関数（`GundanNotice.kikanKaishiOf`）が出さない。英語は 14px で約238px で 560×320 の約210px を超える推定超過で、短い訳の仮案は {name} returns だった |
| `GundanNotice.Kikan.Detail` | {saki}で部隊を立て直す | Regrouping at {saki} | 同じ知らせの下の文（`GundanNotice.luau:126`）。英語は Regrouping at Foot of the Pass で約210px で、560×320 だけの推定超過で、短い訳の仮案は Regroup at {saki} だった |
| `GundanNotice.Kikan.DetailNoSaki` | 部隊を立て直す | Regrouping | 同じく（`GundanNotice.luau:126`）。英語は約77px で印は無かった |

`095169d`（#181）で、次の3行の文言が画面に出なくなったので、hud.md から消した。
#181 の PM判断（2026-10-23 20:00「再起後も自然増援へ統一」）で、HP0 から再起した上忍も再起先で再編せず、部隊を失った生存将と同じ増援（予備兵が残れば）か突撃に移すことにしたためである。
帳簿（`Gundan.luau`）は再編にも入らなくなり、帰還・帰還不能・再編・再編中断の4つの状態に入る道が無い（`Gundan.tochaku`・`Gundan.setSaihensaki` は帰還か再編中断のときだけ移す）。
文はどれも `ButaiJotai.luau` に残り（行は `e8ffeeb` の時点）、窓口と記録の互換のために型と関数も残るが、画面に出る場面が無い。
英訳案の見積もりは、消す前の値を下の表に残した（推定。どれも実測は無い）。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Fuda.Gundan.Saihen` | 再編中 | Regrouping | 帳簿の状態の再編に入らない。札の文（`ButaiJotai.luau:210` の GUNDAN_JOTAI）は残る。英語は札 64px に約83px の推定超過で、短い案は Regroup だった |
| `Minimap.Shosai.Jotai.Saihen` | 再編中（{saki}） | Regrouping at {saki} | 再編中で再編先にとどまっている2行目（`ButaiJotai.luau:242,431`）。英語は Regrouping at Foot of the Pass で約210px の推定超過だった |
| `Minimap.Shosai.Jotai.SaihenIdou` | 再編 → {saki} | Regrouping → {saki} | 再編中で再編先へ動いている2行目（`ButaiJotai.luau:243,431`）。英語は Regrouping → Foot of the Pass で約211px の推定超過だった |

`31b71bc`（#119）で、次の13行の文言が画面に出なくなったので、hud.md から消した。
#119 の PM判断（2026-10-23 21:14）で、ミニマップの詳細の2段を武将（倒れていない上忍と首領）とその軍団だけにし、拠点と、武将のいない部隊（拠点の守備の部隊・伏兵部隊・将のもとへ走る増援の部隊・上忍の撃破の後に残った部隊）を段に出さないことにしたためである。
拠点の段の5行は、拠点の段を組む `ButaiJotai.kyotenShosaiOf` が消えた（文は名札と固定札の `LabelSentaku.luau`・`KoteiFuda.luau`・`Hikei.luau` に残り、拠点の耐久は名札と中にいる拠点の固定札が出す）。
ほかの8行は、上忍に率いられていない部隊の2行目（`ButaiJotai.shosaiOf` の `saikiText` と潜伏の文）と、上忍の率いない部隊か倒れた上忍の軍団の札（`ButaiJotai.gundanFudaOf` の退避中・退場）にだけ出る文で、段に出る武将の部隊（倒れていない上忍が率いる）と部隊を率いない上忍（倒れていない）では出ない。
文はどれも `ButaiJotai.luau` などに残る（行は `e8ffeeb` の時点）。
英訳案の見積もりは、消す前の値を下の表に残した（推定。どれも実測は無い）。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Minimap.Shosai.Kyoten.Taikyu` | 耐久 {taikyu}/{taikyuMax} | Durability {taikyu}/{taikyuMax} | 拠点の段の3行目の左（`ButaiJotai.luau:697`。「耐久」は `LabelSentaku.luau:546`）。英語は Durability 120/120 と右の Enemy で 14px で約188px の推定超過だった。名札と固定札の耐久（`Label.Kyoten.Detail.*`・`KoteiFuda.*`）は残る |
| `Minimap.Shosai.Kyoten.Gun.Mikatagun` | 味方軍 | Allied | 拠点の段の3行目の右（`LabelSentaku.luau:162` を `ButaiJotai.luau:698` で段に渡した）。印は無かった |
| `Minimap.Shosai.Kyoten.Gun.Tekigun` | 敵軍 | Enemy | 同じく（`LabelSentaku.luau:163`）。印は無かった |
| `Minimap.Shosai.Fuda.Kyoten.Koritsu` | 孤立 | Isolated | 拠点の段の1行目の札（`LabelSentaku.luau:550` を `KoteiFuda.luau:143` と `ButaiJotai.luau:694` で札にした）。札の 64px で名前の欄が約116px に狭まり、英語の長い拠点の名前の末尾が切れる推定超過だった。固定札の札（`KoteiFuda.Jotai.Koritsu`）は残る |
| `Minimap.Shosai.Fuda.Kyoten.Hyoroko` | 兵糧庫 | Granary | 同じく（`Hikei.luau:120` を `KoteiFuda.luau:146` と `ButaiJotai.luau:694` で札にした）。推定超過だった。固定札の札（`KoteiFuda.Jotai.Hyoroko`）は残る |
| `Minimap.Shosai.Taiki.Senpuku` | 潜伏中 | In hiding | 潜んでいる味方軍の伏兵部隊の2行目（`ButaiJotai.luau:288` の TAIKI。入れるのは550行）。伏兵部隊は段に出ない。英語は約59px で印は無かった |
| `Minimap.Shosai.Jotai.SaishutsugekiMachi` | 再出撃待ち | Awaiting respawn | 上忍の撃破の後に残った部隊の2行目（`ButaiJotai.luau:248` を459行で入れる）。上忍の軍団の知らせの下の文（`GundanNotice.Taihi.Detail`）の再出撃待ちは残る。印は無かった |
| `Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu` | 再出撃待ち（{riyu}） | Awaiting respawn ({riyu}) | 同じく、再起先が無くて待つ間（`ButaiJotai.luau:459`）。英語は Awaiting respawn (no destination) で約224px の推定超過だった |
| `Minimap.Shosai.Jotai.SaishutsugekiFuka` | 再出撃不可 | Can't respawn | 同じく、予備兵が無くて上忍が戻れない間（`ButaiJotai.luau:249` を456行で入れる）。上忍の軍団の知らせ（`GundanNotice.Fuka.*`。見出しは一時退避）との語の食い違いも画面に出なくなった（下の「決めること」から外した）。印は無かった |
| `Minimap.Shosai.GundanRiyu.NoCandidate` | 行き先なし | no destination | 再出撃待ちの括弧の中の理由（`ButaiJotai.luau:235` の GUNDAN_RIYU）。印は無かった |
| `Minimap.Shosai.GundanRiyu.Kiken` | 行き先が危険 | danger ahead | 同じく（`ButaiJotai.luau:236`）。同じ文の待つ理由の `Minimap.Shosai.Taiki.Kiken`（部隊を失った上忍）は残る |
| `Minimap.Shosai.Fuda.Gundan.Saikimachi` | 退避中 | Withdrawn | 上忍の率いない部隊に出した上忍の再起待ちの札（`ButaiJotai.luau:218` の GUNDAN_JOTAI）。倒れていない上忍の段には出ない。英語は札 64px に約69px の推定超過で、短い案は Away だった。上忍の軍団の知らせの一時退避（withdrew）は残る |
| `Minimap.Shosai.Fuda.Gundan.Taijo` | 退場 | Out | 同じく、上忍の軍団の退場の札（`ButaiJotai.luau:219`）。印は無かった |

`86f8b64`（#113 #116 の PM判断 2026-10-24 本人プレイFB）で、次の2行の文言が画面に出なくなったので、hud.md から消した。
伏兵部隊の足元の草むらと、爆破罠を仕掛けた拠点の樽の置物を、札ごと世界に出さず、仕掛けた軍のミニマップに白い×だけを出すことにしたためである（×は文字の無い部品で、説明のラベルも付けない。上の「対象外にしたもの」）。
文はコードから消え、窓口の返す文やログにも残らない。
どちらも縮めて収める戦場の札で、印は無かった。

| ID（仮） | 日本語 | 英訳案 | 消した理由 |
|---|---|---|---|
| `Senjo.Fukuhei` | 伏兵 {heisu} | Ambush {heisu} | 味方軍の伏兵部隊の足元の札（`264a60f` の `FukuheiService.luau:233`。`210076b` は112行、`a320a09` は227行）。潜んでいる場所は、味方軍のミニマップの白い×で示す。秘計の名前の `Hikei.Fukuhei.Name` と、奇襲した伏兵部隊の部隊名の `Minimap.Shosai.ButaiName.Fukuhei` は残る |
| `Senjo.Bakuhawana` | 爆破罠 | Blast Trap | 味方軍が爆破罠を仕掛けた拠点の東の札（`93a80ea` の `BakuhawanaService.luau:138`。`210076b` は130行、`a320a09` は133行）。仕掛けた拠点は、味方軍のミニマップの白い×で示す（爆発したら橙で大きくしてから消す）。秘計の名前の `Hikei.Bakuhawana.Name` は残る |

### 出る場面が変わった文言

`66675f3`（下の表の上の4つ）と、`14f76de`・`2787d49`・`3b1f015`（その次の4つ）、`f666517`・`7316576`・`38641dd`（その次の3つ）、`f49ac82`・`e3c1abe`（その次の2つ）、`b0107c5`・`a37c59c`・`6cb9ed4`（その次の3つ）、`eda2f60`（その次の1つ）、`b0367d1`・`67ba100`・`19b5547`・`dd6b51b`（その次の8つ）、`08d6b03`・`5e0f6d3`・`761741f`（その次の6つ）、`7bbfe62`・`57a983f`（その次の2つ）、`43d9dfb`（その次の2つ）、`35e5a2b`・`6c866dd`・`2a0f0a5`・`b566d68`（その次の7つ）、`0051735`・`d3c1410`・`624e5ac`・`c4b7f1f`（その次の4つ）、`dec3c0e`・`13abb33`（その次の2つ）、`599dc17`・`d05558b`・`54b5fc5`・`5241b07`・`ed7399d`・`887fc28`・`c5be953`・`8386c6d`（その次の12）、`557d1a9`・`593a441`（その次の4つ）、`76ef647`・`1fc2032`・`ecabfe5`（その次の6つ）、`3917eff`・`ead10a9`（その次の5つ）、`dddeaa4`・`0a35a4a`（その次の2つ）、`dafcd92`・`0713a02`・`8688a48`（その次の5つ。`4fa0f02` は見た目だけ）、`2da527c`・`a841a4d`・`f842cd1`・`4b32085`・`2d0e33b`・`13c2e5d`・`d2035c6`（その次の9つ）、`2d8f275`・`a02297d`・`c62fef9`（その次の7つ）、`fc8a07c`・`441f09e`（その次の2つ）、`69730b7`（その次の1つ）、`fb600bc`・`095169d`・`9d14e15`・`e8ffeeb`（その次の10）、`31b71bc`・`8c4fe34`・`8bdaf15`・`8ed17bf`（その次の6つ）、`9da0aae`（その次の1つ）、`e85a537`（その次の1つ）、`e15e186`・`866d584`・`2ad3569`（その次の5つ）、`5347911`・`5364c9b`・`908dcdf`・`6f426ff`（その次の4つ）、`d6fc3eb`・`86f8b64`（その次の2つ）、`895b1bc`・`4ba8f7e`・`0d8e48d`・`a03a9f5`（その次の3つ）、`3de54c1`・`0bc9ffd`・`abcf9a4`・`d720ceb`（その次の4つ）、`eae460f`・`1feab9c`・`16245b4`（その次の4つ）、`4908a26`（その次の1つ）、`299ca05`（その次の2つ）、`743af5f`（その次の1つ）、`20661ef`・`9933d4d`・`4e8fdb4`・`37f97bc`（その次の4つ）、`76a9e2c`・`faffb2e`・`1a93998`・`9b07db2`（その次の4つ）、`d5ec737`（その次の1つ）、`e90ec0b`（その次の1つ）、`d34df4b`（その次の1つ）、`6fd1338`・`4b7494a`・`3f05891`（その次の3つ）、`7597980`（その次の1つ）、`195d8c0`・`5418364`・`46eabd8`（その次の3つ）、`c87b3ba`（その次の1つ）、`72f87df`・`3a5b69e`・`299d52c`・`f7226f7`（その次の4つ）、`e0bc177`（その次の1つ）、`3d84eac`（その次の3つ）、`0e61498`（その次の1つ）、`2cacd0c`（下の1つ）で、文言は変えずに出る場面が変わったものがある。`f07b25e`・`2eb322a`（#119）は `3d84eac` の3つの出る端末を増やし、`87f7b88`（#139）は倒れた刃の頭上の名札の高さを変えたので、それぞれの行に書き足した。`7ae50a2`（#139）は、描いていない間に倒れた刃の頭上の名札の高さを変えたので、その行に書き足した。`3966df3`（#143）は、骨の体の上忍と首領の頭上の名札が被弾の反応の間にモーションの頭の骨と一緒に動くようにしたので、その行に書き足した。`2cacd0c`（#141 #142 #143）は `src/` を変えていないが、型紙で骨の体になるキャラクターが増えるので、刃と刃の役者と骨の体の上忍と首領の3行の「今は」の書き方も直した。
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
| 軍団の状態の札（hud.md の `Minimap.Shosai.Fuda.Gundan.Saihen`・`Minimap.Shosai.Fuda.Gundan.Bobi`・`Minimap.Shosai.Fuda.Gundan.SaihenChudan`） | `35e5a2b`（#119 #182 #181）から、帳簿の戦いで2行目がもう同じ状態を書き出しているとき（「再編中（{saki}）」「再編 → {saki}」「防備（{ikisaki}）」と、中断の理由が分からない「再編中断 → {saki}」など）は出さない。交戦中などで2行目が別のことを書いていれば、今までどおり出す。帰還・帰還不能・再起待ち・退場の札は変わらない（帰還・帰還不能・再編中断の札は、`a02297d` から出ない） |
| 拠点の名前（names.md の `Kyoten.*.Name`） | `35e5a2b` から、PC のミニマップの詳細の見出しの所在には入らなくなり（所在の文を消した）、詳細の2行目の守る拠点（hud.md の `Minimap.Shosai.Jotai.ShubiAt`）に入る |
| 秘計の地点の名札の説明（hud.md の `Label.Rakuseki.Detail`・`Label.Daikakei.Detail`） | `6c866dd`（#180 #182）から、今その秘計を使える地点（持ち込んでまだ使っておらず、地点が秘計の対象になる距離（`Config.luau` の Hikei 節の TargetRange）の内にある）だけに出す。前は、持ち込んでまだ使っていなければ遠くても、距離の内なら持ち込んでいなくても出した。説明を出さない名札は、1行目の役割だけの1行（128×26px）にする。名札を選ぶ順・3件の上限・拠点の名札と固定札の文は変わらない |
| 戦況（hud.md の `BattleStatus.*`） | `2a0f0a5`（#182 #109）から、帳簿の戦いも2段に組む（3段目の兵力差を外した）。ソロの初回死亡敗北が効いている出撃では、2段目の中央に何も出さない（前は倒れたら敗北）。2人以上の出撃の中央の文は、帳簿の戦いでは「再出撃 残り {N}」（16px）、帳簿の無い戦いでは「兵力 {N}」（18px から 16px）。総兵力の数は 26px から 28px、残り時間は 28px から 24px、帳簿の戦いの「士気」は 12px から 14px になった。中央の列は残り時間と2段目の中央の文の広いほうで決め（CENTER_MIN は 136px から 96px）、名前の札と士気が中央へ寄る。入らない画面では、上下の余白と段の間から詰める。文は変わらない |
| 左下の見出し・保護の表示・操作の案内・撃破の表示の見出し（hud.md の `Hud.HealthLabel`・`Hud.OugiLabel`・`Hud.Hogo.*`・`Input.Hint.*`・`Input.Label.*`・`Hud.Gekihasu`） | `b566d68`（#182 #178）から、左下の見出しは 14px の金属の色の太字で 28px の欄（前は 18px の白い太字で 40px）、保護の表示の文の欄は 268px（前は 276px）、操作の案内は 12px の金属の色の太字（前は 14px の白い太字）、PC の「撃破」と数の間は 8px（前は 6px）になった。文は変わらない |
| 見ている味方部隊の詳細（hud.md の `Minimap.Shosai.*` と、names.md の上忍の名前） | `0051735`（#119 #182）から、枠の内側の左右の余白が 6px から 8px になり、1行の欄は約188px から約184px に、札を出す間の部隊名の欄は約120px から約116px に狭まった（上下の余白と、枠の大きさ 200×76px・200×60px は変わらない）。2〜4行目は一段弱い金属の色の字になり、待機の文の灰色をやめた（色を変えるのは交戦の2行目の黄色と、上忍の体力の低下の赤だけ）。文は変わらない |
| 操作の案内の項目とボタン表記（hud.md の `Input.Hint.*`・`Input.Label.Attack.Keyboard`・`Input.Label.ChargeKogeki.Keyboard`・`Input.Label.Hikei.Keyboard`・`Input.Label.Hikei.Gamepad`） | `d3c1410`（#182 #178）から、戦闘中もいつもは出さない。出撃の開始と、入力の種類が変わって表記が替わったとき（その出撃でまだ出していない表記だけ）に 8 秒出し、0.5 秒で薄くして消す（`Config.luau` の SosaAnnai 節。PM判断 2026-10-21 09:50 の仮の値）。消えている間は「操作」の札（`Hud.SosaFuda`）を押すか、H・十字キー下で出し直し、出している間に押すと消す。タッチの配置では前と同じく出さない。ジャンプを外したので、Studio で測った行の幅は、キーボードの表記で 478px から 397px に、ゲームパッドの表記で 328px から 273px になった（#182 の Studio の確認）。秘計の枚のボタン表記（`Input.Label.Hikei1.Gamepad` など）と、出撃前の画面の操作の案内は変わらない |
| タッチの秘計のボタンの名前と使用済み（hikei-tokugi.md の `Hikei.*.Name` と hud.md の `TouchControls.HikeiUsed`） | `624e5ac`（#182 #178）から、ボタンの内側の左右の余白が 6px から 8px になり、名前と「使用済み」の欄は 128px から 124px に狭まった（ボタンの大きさ 140×96px と文字の大きさは変わらない）。名前に暗い縁取りを付け、使用済みは名前を斜めに切る線でも示す。ボタンの地と縁は HUD の共通の意匠にした。文は変わらない。`57790bb`（#182）で「使用済み」を消し、名前の下に「済」の札（`Hud.HikeiSumi`）を出す |
| 見ている味方部隊の詳細の札と2行目（hud.md の `Minimap.Shosai.Fuda.Gundan.SaihenChudan`・`Minimap.Shosai.Jotai.ChudanMachi`・`Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.TaikiRiyu` と、`Minimap.Shosai.Idou.Saisetsuzoku`・`Minimap.Shosai.Idou.Kikan`・`Minimap.Shosai.Taiki.Senryoku`） | `c4b7f1f`（#181 #102）から、帳簿の戦いで窓口の `SetSeiatsuSaisetsuzoku on` を入れている間（比べる設定。既定は切で、テストプレイを止めれば消える）は、相手の制圧で向かえる再編先を失った再編中断の部隊が、率いる兵が残っていれば、つなぎ直す相手の通常拠点を取り返しに向かうか、自分の軍の拠点へ下がって待つ。その間の2行目は「再接続 → {拠点}」「帰還 → {拠点}」「待機（戦力不足）」で、札の再編中断と、2行目の「{中断の理由}・{待つ理由}」は出さない（部隊の理由が軍団の状態と合わないときの `43d9dfb` の決まり）。3行目の予備兵は残す。既定（切）では今までどおり。`a02297d` から再編中断に入らないので、比べる設定を入れても、この場面は無い |
| 拠点と秘計の地点の名札と、中にいる拠点の固定札（hud.md の `Label.*` と、names.md の `Kyoten.*.Name`） | `dec3c0e`（#182 #180）から、名札と固定札（通常の形と省スペース版）の枠を HUD の共通の意匠にし、軍の色を縁から左端の帯（`Stripe`。名札は幅 3、固定札は幅 4）に移した。文と欄の幅（名札の行の 154px・122px、固定札の 184px、省スペース版の 124px）は変わらない |
| 士気のゲージの名前（hud.md の `BattleStatus.Shiki.*`・`BattleStatus.ShikiMid.*`・`BattleStatus.ShikiShort`） | `13abb33`（#182）から、窓口の `SetJokyoIchidan on` を入れている間（比べる設定の1段案。既定は `Config.luau` の BattleStatus 節の Ichidan で切、テストプレイを止めれば消える）は、帳簿の無い戦いのソロ（総兵力も2段目の中央の文も無い出撃）だけ、士気の名前を1段目の外側の端に、太いゲージと残り時間と1段に並べて出す。帯は PC で 68 から 42 まで低くなるが、枠の大きさと置き場所は変わらない。名前の欄は選んだ書き方の長いほうの名前の幅ちょうど（`BattleStatus.textWidth` の見積もり）で、2段目の欄（PC で 204px）より狭い。書き方は「味方軍の士気」→「味方の士気」→「士気」のうちゲージと並べて入る一番長いもので、倍率 0.43 以上は1つ目、0.38〜0.42 は2つ目、0.37 以下は「士気」になる（`13abb33` の `BattleStatus.haichiOf` を倍率 0.20〜1.00 で Lune で流した）。帳簿の有る戦い（試験値を含む）・2人以上の出撃・既定（切）では今までどおり |
| リザルトのボタン（result.md の `Result.Retry`・`Result.ReturnToLobby`） | `599dc17`（#127）から、敗北のリザルトでは「もう一度挑む」を出さず、「ロビーへ戻る」だけを帯の中央に出す（勝利は今までどおり2つ）。ゲームパッドで画面を開いたときに選ぶボタンも、敗北では「ロビーへ戻る」 |
| 敵軍の拠点の名札と固定札の2行目（hud.md の `Label.Kyoten.Detail.Tekigun`） | `d05558b`（#134）から、伊賀1系の今の所属が敵軍の拠点の耐久の上限が通常拠点 80・本陣 120 になり、分母も今の所属の上限で書く（文は同じ。英語の見積もりを 120/120 で数え直した） |
| 上忍と首領の名前（names.md の `Character.Shiken*`・`Character.Hayate.Name`） | `54b5fc5`（#119）から、戦場の頭上の名札・ミニマップの詳細・交戦と迎え撃ちの相手・秘計の知らせの `{user}` には、表示名でなく戦場の名前（names.md の `Senjo.*`）を出す。試験の首領と上忍1〜5の表示名は、戦場の画面には出ない。`c5be953`（#119）から、戦闘中の台詞の話者も、話者が今の戦場の上忍か首領なら戦場の名前にする |
| 上忍の部隊名と交戦と迎え撃ちの相手（hud.md の `Minimap.Shosai.ButaiName.Jonin`・`Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Jotai.Geigeki`） | `54b5fc5` から、上忍の部隊名を戦場の名前で「味方将3の部隊」「敵将1の部隊」と書く（英語の見積もりを Allied Jonin 3's Unit・Enemy Jonin 1's Unit で数え直した）。`62fd618` からは「の部隊」を付けず「味方将3」「敵将1」と書く（上の「直した文言」） |
| 頭上の名札の名前（names.md の `Senjo.*` と、プレイヤーの名前） | `c5be953` から、名前の文字が画面の上で重なるときだけ、各自の画面で名前を1段 24 ピクセルずつ2段まで上へずらし、収まらない名前は見ている対象と近い名前を残して文字を一時的に抑える（文と文字の大きさは変わらない） |
| 撤退の理由（hud.md の `Minimap.Shosai.Idou.Tettai`） | `5241b07`（#102）から、敵軍の攻略の部隊が通常拠点を攻める間に後方を失ったときにも使う（敵軍の部隊だけなので、今の味方部隊の詳細には出ない） |
| 帳簿の戦いの文（hud.md の `BattleStatus.Mei.*`・`BattleStatus.MeiShort.*`・`BattleStatus.ShikiShort`・`BattleStatus.Man`・`BattleStatus.Saishutsugeki*`、`Minimap.Shosai.Fuda.Gundan.*`・`Minimap.Shosai.Heisu.*Yobi*`・`Minimap.Shosai.Jotai.Saihen*`・`Minimap.Shosai.Jotai.Chudan*` など、`HikeiNotice.Failure.NoYobihei`） | `ed7399d`（#181 の PM判断 2026-10-21 20:14）から、軍団の帳簿を全ステージの共通の仕様にしたので、試験用ステージの伊賀1・軍団の帳簿（試作）だけでなく、伊賀第1ステージ・伊賀1・敗北確認・試験用ステージでも出る |
| 帳簿の無い戦いの文（hud.md の `BattleStatus.Shiki.*`・`BattleStatus.ShikiMid.*`・`BattleStatus.Heiryoku`・`BattleStatus.HeiryokuNone` と、1段案） | `ed7399d` から今のステージはどれも帳簿を使うので、今のステージでは出ない。帳簿を使わないステージの作りと、窓口の `SetJokyoIchidan` は残るので、行と印は残す |
| 上忍の撃破の後に残った部隊の詳細（hud.md の `Minimap.Shosai.Fuda.Gundan.Saikimachi` と2行目） | `ed7399d` から、上忍が再起を待つ間の2行目を再出撃待ち・再出撃不可（`Minimap.Shosai.Jotai.Saishutsugeki*`）で書き、その間は札の退避中を出さない。交戦・交戦の順番待ち・潜伏・停止中の間は、今までどおりその2行目と札の退避中を出す。`31b71bc` から、残った部隊は詳細の段に出ないので、どれも出ない（hud.md から消した） |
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
| 拠点の名札の2行目と固定札の2行目の数（hud.md の `Label.Kyoten.Detail.*`・`KoteiFuda.*`） | `dafcd92`（#134）から、耐久の上限は両軍・全部のステージで通常拠点 80・本陣 120 になり、制圧した直後と取り返した直後は上限いっぱいから始まる（前は伊賀1系の敵軍だけ 80・120、ほかは 30・50 で、制圧した直後は上限の半分）。文は同じで、味方軍の数が長くなった（見積もりを 120/120 で数え直した） |
| ミニマップの詳細の士気と部隊なし（hud.md の `Minimap.Shosai.Shiki.Plain`・`Minimap.Shosai.Heisu.ButaiNashi`） | `0713a02`（#119）から、3行目の右に出す（前は4行目と3行目）。士気は、上忍が率いる部隊でも上忍の体力を添えずに出す |
| ミニマップの詳細の名前・札・2行目（hud.md の `Minimap.Shosai.*`） | `0713a02` から、18px（札は 16px）から 14px まで、欄に入る一番大きい字で出す（前はどれも 14px）。欄の幅と下限は同じで、英語は多くの行で日本語より小さい字になる見込み |
| 節目の文（hud.md の `Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`） | `8688a48`（#182）から、右下の大見出しでなく、画面の上寄りの墨帯のカットインに見本の 96px（100 ごと・500 ごとは 0.8・0.9 倍）で、縮めずに出す。置けないときと危機の間などは、今までどおり札に縮めて出す |
| 秘計の名前・系統の名前・説明（hikei-tokugi.md の `Hikei.*.Name`・`Keito.*.Name`・`Hikei.*.Description`） | `8688a48` から、自分の秘計を使ったときの墨帯のカットインにも出す（名前は 76px、系統の名前は名前の右の札、説明は1行で、画面で 12px まで縮めて入らなければ末尾を切る）。演出の軽減の間は出さない |
| 拠点の名札の2行目と固定札の2行目の数（hud.md の `Label.Kyoten.Detail.*`・`KoteiFuda.*`） | `2da527c`（#134）から、味方軍の通常拠点だけ上限が 60 で、敵から制圧した直後は 60/60、味方から取り返された直後は 80/80 から始まる（敵軍の通常拠点 80・両軍の本陣 120 は同じ）。見積もりは本陣の 120/120 のままで、印は変わらない |
| 上忍の軍団の知らせ（hud.md の `GundanNotice.*`） | `a841a4d`（#138）から、プレイヤーの側から見た良報（拠点の制圧の法螺貝）・悪報（拠点の陥落の太鼓）の音を添える（文は同じ）。`d2035c6`（#181）から、補充の帰還の知らせ（`GundanNotice.Kikan.*`）も同じ並びに積み（危機の大演出にはしない）、`d53c771` からはその知らせにも音を添える。`a02297d`（#181）から、補充の帰還の知らせは出ない（hud.md から消した） |
| 伏兵と爆破罠の名前（hikei-tokugi.md の `Hikei.Fukuhei.Name`・`Hikei.Bakuhawana.Name`） | `f842cd1`（#182）から、伏兵の実際の奇襲と爆破罠の実際の爆発の墨帯の札（系統の名前の位置。13px の太字）にも出す |
| 拠点の名前（names.md の `Kyoten.*.Name`） | `f842cd1` から、爆破罠の実際の爆発の墨帯の説明（hud.md の `HikeiHakka.Setsumei.Bakuhatsu`）の `{kyoten}` に、`d2035c6` から、上忍の補充の帰還の知らせの下の文（`GundanNotice.Kikan.Detail`）の `{saki}` にも入る（`a02297d` から知らせは出ない） |
| 秘計の説明（hikei-tokugi.md の `Hikei.*.Description`） | `4b32085`（#182 の PM判断 2026-10-22 17:45）から、墨帯のカットインに出さない（出撃前の秘計の欄だけ）。墨帯には演出専用の短い一文（`Hikei.*.Tanbun`）を出す。`8688a48` から `4b32085` の前までの墨帯の見積もり（英語も日本語も8つとも、どこかの画面で末尾が切れる見込み）は、hikei-tokugi.md の各行の備考に残した |
| 体力と奥義の見出し（hud.md の `Hud.HealthLabel`・`Hud.OugiLabel`） | `2d0e33b`（#182 の PM判断 2026-10-22 18:46）で顔の丸い絵が無くなり、見出しは枠の左の余白の位置に戻った。左下の枠は 460×72px の右へ薄れる墨の帯になった（見出しの欄・文字の大きさ・ゲージと数の並びは同じで、見積もりは変わらない） |
| 交戦の2行目（hud.md の `Minimap.Shosai.Jotai.Kosen`） | `13c2e5d`（#89 の PM判断 2026-10-22 18:41）から、複数の部隊が同じ相手と同時に交戦する。相手がいくつもある部隊は、組を始めた順で一番前の相手の部隊名を `{aite}` に書く（`KosenKumi.aiteOf`。文は同じ） |
| 動きの理由と目指す拠点（hud.md の `Minimap.Shosai.Idou.*`・`Minimap.Shosai.Jotai.IdouTo`） | `d2035c6`（#181 の PM判断 2026-10-22 18:42）から、単騎で戦う上忍（突撃・突破）の2行目にも、攻略・再接続・突破・帰還と目指す拠点を出す。突破（`Minimap.Shosai.Idou.Toppa`）は、帰還不能の味方の上忍の2行目に出る（前は今の味方部隊の詳細に出なかった。英語は Breaking through → Foot of the Pass で約249px で、前から推定超過の `Minimap.Shosai.Jotai.IdouTo` の見積もりの形）。`a02297d` から帰還不能に入らないので、突破は味方の上忍にまた出ない（下の `a02297d` の行） |
| 部隊を失った上忍の防備（hud.md の `Minimap.Shosai.Jotai.Bobi`・`Minimap.Shosai.Jotai.BobiAt`） | `d2035c6` から帳簿の状態の防備が無くなり、帳簿の戦い（今の全ステージ）では、着いた後は再編中の文か突撃の動きの理由が先に出る。上忍の動きのコードが Bobi のときに出る作りは残るので、出るのは帰還の上忍が合流先に着いてから再編に入るまでの間などに限られる見込みである（確かめていない。行と印は残す）。`a02297d` から帰還も無くなり、出るのは再起の直後に Attribute の届く順が前後した間などに限られる見込みである（確かめていない） |
| 再編中の札と2行目（hud.md の `Minimap.Shosai.Fuda.Gundan.Saihen`・`Minimap.Shosai.Jotai.Saihen`・`Minimap.Shosai.Jotai.SaihenIdou`） | `a02297d`（#181 の PM判断 2026-10-23 00:38）から、部隊を失った上忍は再編へ帰らず、再編は再起した上忍の再起先での再編だけになった。再編中の札と2行目は、その間だけ出る（前は、部隊を失って帰還した上忍の再編の間にも出た）。再編先を失った・孤立した・危険が続いたときは、再編中断にせずに再編を打ち切る（文は同じ） |
| 部隊を失った上忍の札と2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Taiki.*`・`Minimap.Shosai.Jotai.Taiki`・`Minimap.Shosai.Fuda.Gundan.Totsugeki`） | `a02297d`・`c62fef9` から、予備兵か合流中の増援がある上忍（帳簿の新しい状態の増援）は、札を出さずに、2行目に配置の部隊の方針で進軍・交戦を続ける動きの理由と目指す拠点（「攻略 → {拠点}」「帰還 → {拠点}」など）か待つ様子（「守備」「待機」など）を出す（前は帰還の札と「合流 → {再編先}」、再編中か再編中断の文）。予備兵も合流中の増援も無い上忍は、前と同じく突撃の札と単騎の動きである。`2d8f275`（#181）から `a02297d` の前までは、再編中断の上忍が単騎で突破する間も、中断の理由（「拠点喪失・帰り道なし」など）より先に「突破 → {拠点}」を出した（再編中断は札で示した） |
| 合流の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の「合流 → {mokuhyo}」と `Minimap.Shosai.Idou.Gouryu`） | `c62fef9` から、将のもとへ走る増援の部隊の2行目に「合流 → {上忍の名前}」を出す（目指すのは拠点でなく将の戦場の名前。英語は Joining → Allied Jonin 3 で約169px で、前から推定超過の `Minimap.Shosai.Jotai.IdouTo` の9割を超える形）。前は、部隊を失った上忍が合流先の拠点へ歩く間だけだった |
| 交戦と迎え撃ちの相手の部隊名（hud.md の `Minimap.Shosai.Jotai.Kosen` の `{aite}`・`Minimap.Shosai.Jotai.Geigeki` の `{ikisaki}`） | `c62fef9` から、上忍が撃破されて増援の印を外した増援の部隊は、上忍なしの部隊として表示名「{上忍の名前}の増援」のまま交戦するので、相手の部隊名に入りうる（英語は Engaged vs Enemy Jonin 1's Reinforcements で約304px、Intercepting → Enemy Jonin 1's Reinforcements で約321px。どちらも前から推定超過）。増援の印がある間は、交戦の相手にも迎え撃つ相手にもならない |
| 上忍の戦場の名前（names.md の `Senjo.*`） | `c62fef9` から、増援の部隊名（hud.md の `Minimap.Shosai.ButaiName.Zoen`）の `{jonin}` と、増援の部隊の2行目の合流先にも入る |
| 再出撃待ちの理由（hud.md の `Minimap.Shosai.GundanRiyu.NoCandidate`・`Minimap.Shosai.GundanRiyu.Kiken`） | `a02297d` から再編中断に入らないので、再出撃待ち（`Minimap.Shosai.Jotai.SaishutsugekiMachiRiyu`）の括弧の中だけに出る（前は再編中断の `{machi}` にも出た）。`31b71bc` から再出撃待ちの2行目ごと出ない（hud.md から消した） |
| 選び直し中（hud.md の `Minimap.Shosai.Taiki.Erabinaoshi`） | `a02297d`・`c62fef9` から、再起の後の再編を打ち切った部隊も、再編先にとどめる差し替えを外す（`HoshinService.release`）ので、止まっていれば出る見込みである（確かめていない）。再編中断の先で健在に戻った部隊の場面は無くなった |
| 増援の部隊名と合流の2行目（hud.md の `Minimap.Shosai.ButaiName.Zoen` と `Minimap.Shosai.Jotai.IdouTo` の「合流 → {mokuhyo}」） | `fc8a07c`（#181 の PM判断 2026-10-23 07:33「増援が本当に駆けつける」）から、増援の部隊のデータが将に着いても、見えている兵（下忍の個体）が将の近く（`Config.luau` の Zoen 節の KotaiGouryuKyori の 22 スタッド）に来るまで、最大 6 秒（KotaiMachi）は合流を待つ（窓口の `SetZoenKotai off` で前の決まり）。待つ間も増援の部隊は理由 Gouryu のまま将を追うので、部隊名と「合流 → {上忍の名前}」が出る間が延びうる（文は同じ） |
| 迎え撃ちと救援の2行目（hud.md の `Minimap.Shosai.Jotai.Geigeki`・`Minimap.Shosai.Jotai.IdouTo` の「救援 → {mokuhyo}」と `Minimap.Shosai.Idou.Kyuen`・`Minimap.Shosai.Jotai.Taiki`） | `441f09e`（#181 の PM判断 2026-10-23 00:38 の続き「合流を待つ将の永久停止…がないこと」）から、増援を待つ上忍のうち、方針が防衛の上忍の迎え撃ちの2行目に「迎撃 → {相手の部隊名}」（部隊の迎え撃ちと同じ文。担当の拠点から離れて担当の拠点へ道に沿って向かう間も、相手の部隊名を書く）、方針が救援の上忍の2行目に「救援 → {拠点}」を出す（英語は Intercepting → Enemy Jonin 1's Unit で約245px、Relieving → Foot of the Pass で約199px で、どちらも前から推定超過の行の見積もりの内。`62fd618` から相手の上忍の部隊名は名前だけで、Intercepting → Enemy Jonin 1 の約202px）。前はどちらも「待機」（`Minimap.Shosai.Jotai.Taiki`）と出た（迎え撃ちの上忍はその場で止まり、救援の上忍は救援の拠点へ歩く間も「待機」だった）。迎え撃ちの判断はいつも相手の部隊を持つので、上忍の迎え撃ちで行き先の無い「進軍」（`Minimap.Shosai.Jotai.Shingun`）は出ない見込みである（確かめていない） |
| 伏兵・爆破罠の実発火の帯の文（hud.md の `HikeiHakka.*` と、札の hikei-tokugi.md の `Hikei.Fukuhei.Name`・`Hikei.Bakuhawana.Name`、説明の `{kyoten}` に入る names.md の `Kyoten.*.Name`） | `69730b7`（#182 の PM判断 2026-10-23 11:45「実発火の見せ場を通常の苦戦で消さない」）から、危機のうち味方部隊の苦戦だけを数えず、苦戦の間でも出し、出している間に苦戦が始まっても打ち切らない（前は苦戦の間は出さず、出している間に苦戦が始まると打ち切った。`f842cd1` の Studio では、奇襲した伏兵部隊の苦戦で帯が 1.18 秒・0.32 秒で打ち切られた）。孤立・味方の上忍の一時退避と再出撃不可と撤退・自分の体力 30% 以下・残り時間の赤と演出の軽減の間は、今までどおり出さず、出していれば打ち切る（苦戦の間に体力の危機が始まっても打ち切る）。設置の帯（自分の秘計の帯）と節目・拠点の制圧の払いは、苦戦も今までどおり危機に数える。文・文字の大きさ・置き場所は同じで、見積もりは変わらない |
| 上忍の軍団の知らせ（hud.md の `GundanNotice.Tettai.*`・`GundanNotice.Fuka.*`） | `fb600bc`（#138 の PM判断 2026-10-23 20:10）から、撤退の知らせは自分の軍の上忍（味方将）の退場だけに出し、相手の軍の上忍（敵将）の退場は撃破の知らせ（`GundanNotice.Uchitori.Title`）にした（出撃メンバーはどれも味方軍なので、撤退は味方将だけ）。撃破の知らせには良報・悪報の音の代わりに専用の短い金属音を添える。予備兵なしの知らせは見出しが一時退避になった（下の文の予備兵なしは同じ）が、同じ様子の上忍の撃破の後に残った部隊のミニマップの詳細の2行目（`Minimap.Shosai.Jotai.SaishutsugekiFuka`）は、今までどおり再出撃不可と書く（知らせと詳細で語が分かれた）。`31b71bc` から上忍の撃破の後に残った部隊は詳細の段に出ないので、食い違いは画面に出ない（「決めること」から外した） |
| 増援の部隊名と合流の2行目、部隊を失った上忍の詳細（hud.md の `Minimap.Shosai.ButaiName.Zoen`・`Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Fuda.Gundan.Totsugeki`・`Minimap.Shosai.Heisu.ButaiNashi`） | `095169d`（#181 の PM判断 2026-10-23 20:00「再起後も自然増援へ統一」）から、HP0 から再起した上忍も、再起した間隔から部隊を失った上忍の詳細（札は無いか突撃、2行目は単騎の動きの理由と目指す拠点、3行目の右は部隊なし）で出し、予備兵から出す増援の部隊（「{上忍の名前}の増援」と「合流 → {上忍の名前}」）が走る（前は札の再編中と2行目の再編中・再編を出し、再起先で部隊を立て直した） |
| 選び直し中（hud.md の `Minimap.Shosai.Taiki.Erabinaoshi`） | `095169d` から帳簿が再編に入らないので、再編を終えた部隊・再編を打ち切った部隊の場面は無くなり、窓口の `OverrideMokutekichi` で差し替えた部隊を off で外したときと、その部隊を率いる上忍が倒れたときだけに出る（開発確認用。窓口の `SetHoshinAI` の停止中と同じ扱い） |
| 理由の無い待機の2行目（hud.md の `Minimap.Shosai.Jotai.Taiki`） | `9d14e15`（#99 の PM判断 2026-10-23 17:45）から、将へ走る増援の部隊が、落石の岩の向こうの将へ向かう迂回路が無くて今いる側の岩の手前で止まって待つ間にも出す（目的地が無く、理由の合流は待つ理由に当たらないので「待機」だけになる。迂回路へ引き直して走る間と、岩が消えるか将が向かえる所へ動いて走り出した後は、今までどおり「合流 → {上忍の名前}」） |
| ミニマップの詳細の文（hud.md の `Minimap.Shosai.*` と、部隊名に入る names.md の `Senjo.*`・`Kyoten.*.Name`） | `e8ffeeb`（#119 の PM判断 2026-10-23 20:01）から、詳細は上段に味方軍、下段に敵軍の2段になり、敵軍の部隊（伏兵部隊は見つかってから）と部隊を失った敵の上忍の部隊名・札・2行目・兵力と士気も出す（前は味方の部隊と上忍だけ）。注目の反対側の段は同じ地点の交戦相手か、交戦を始める距離 30 以内の近い対象で、どちらもいなければ出さない。英語の敵軍の名前は Allied より約4px 長いが、前から推定超過の行の内である |
| 撤退と突破の動きの理由（hud.md の `Minimap.Shosai.Idou.Tettai`・`Minimap.Shosai.Idou.Toppa` と `Minimap.Shosai.Jotai.IdouTo`） | `e8ffeeb` から、敵軍の部隊だけが使う撤退・突破の2行目（「撤退 → {拠点}」「突破 → {拠点}」）が、下段の敵軍の部隊の詳細に出る（前は味方部隊の詳細だけだったので、`d2035c6` から `a02297d` の前までの帰還不能の味方の上忍の突破のほかは出なかった） |
| 交戦の相手の名前の代わり（hud.md の `Minimap.Shosai.Jotai.AiteFallback`） | `e8ffeeb` から下段の敵軍の部隊にも出るので、相手の部隊の様子がまだ届かない間などで相手の部隊名が分からないときは、味方軍の相手も「敵の部隊」（enemy unit）と書く（敵軍の側から見た相手。めったに出ない見込み） |
| 詳細の2行目（hud.md の `Minimap.Shosai.Jotai.*`・`Minimap.Shosai.Taiki.*`・`Minimap.Shosai.Idou.*`） | `e8ffeeb` から、通常の2段が入らない画面（タッチの配置の多くのスマホと PC の低い窓）と、固定札や節目の大見出しを押しのける画面では、どちらの段も2行目を出さない省スペースの2段にする（名前・札・兵力・士気は出す）。PC は秘計の枚を出していれば安全な範囲の高さ 604〜733 ピクセルが省スペースの2段、604 ピクセルより低い窓は詳細を出さない（前は 562 ピクセルから3行の詳細を出した。秘計の枚が無ければ 542〜671 ピクセルと 542 ピクセルより低い窓で、前は 500 ピクセルから）。タッチの配置は横長の 8205 通りのうち、前に詳細を出した 7359 通りが、通常の2段 6157・省スペースの2段 797・出さない 405 になった（推定） |
| 拠点の名前と状態の札（names.md の `Kyoten.*.Name` と、hud.md の `Minimap.Shosai.Fuda.Kyoten.*` の孤立・兵糧庫） | `e8ffeeb` から、カメラで指した拠点を詳細の拠点の段に出し、1行目に「◆ {拠点の名前}」と孤立・兵糧庫の札（固定札と同じ判断）、3行目に耐久の数と所属の軍の名前（`Minimap.Shosai.Kyoten.*`）を出す。`31b71bc` で拠点の段を外した（hud.md から消した） |
| 中にいる拠点の固定札（hud.md の `KoteiFuda.*`） | `e8ffeeb` から、タッチの配置では2段の詳細を避けて固定札を置き、通常の2段で固定札が通常の形で置けなくなる画面では詳細を省スペースの2段にする。横長の 8205 通りのうち、23 通りで通常の形から省スペース版に、6 通りで省スペース版から通常の形に替わる（推定。PC の固定札の置き場所は変わらない） |
| 首領の戦場の名前と兵力・士気（names.md の `Senjo.Hyoki.*.Shuryo`・`Senjo.Name` と、hud.md の `Minimap.Shosai.Heiryoku`・`Minimap.Shosai.Shiki.Plain`） | `31b71bc`（#119 の PM判断 2026-10-23 21:14）から、首領も詳細の段の武将になり、1行目に「◆ {首領の戦場の名前}」、3行目に兵力（首領の軍団の残兵力）と士気（首領の軍の全体の士気）を出す（2行目と札は出さない）。前は首領を候補から外していた。英語は ◆ Enemy Commander で約148px、◆ Allied Commander Hayate で約199px で1行（約184px）を超える見込み（推定） |
| 守備・伏兵・増援の部隊名（hud.md の `Minimap.Shosai.ButaiName.Shubi`・`Minimap.Shosai.ButaiName.Fukuhei`・`Minimap.Shosai.ButaiName.Zoen`） | `31b71bc` から、武将のいない部隊は詳細の段に出ないので、1行目には出ず、交戦の相手（`Minimap.Shosai.Jotai.Kosen` の `{aite}`）と迎え撃つ相手（`Minimap.Shosai.Jotai.Geigeki` の `{ikisaki}`）に入るときだけ出る。窓口で足した部隊の部隊 ID（「範囲」の表）も同じ |
| 武将のいない部隊の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の「合流 → {上忍の名前}」・`Minimap.Shosai.Jotai.Taiki`・`Minimap.Shosai.Jotai.ShubiAt`・`Minimap.Shosai.Taiki.Erabinaoshi`） | `31b71bc` から、走る間の増援の部隊の「合流 → {上忍の名前}」と岩の手前で待つ「待機」、拠点の守備の部隊がほかの拠点を守る「守備（{拠点}）」、率いる上忍が倒れた部隊の「選び直し中」は出なくなった。同じ文は、上忍と上忍の率いる部隊の2行目には今までどおり出る |
| 部隊を率いる将の1行目（hud.md の `Minimap.Shosai.ButaiName.Jonin` と、部隊を失った上忍の1行目の names.md の `Senjo.*`） | `8c4fe34`（#119 の PM判断 2026-10-23 21:14「同じ将・軍団への注目を引き継ぐ」）から、単騎の将が増援の合流で部隊を持つと、同じ将の段のまま1行目が「◆ {上忍の名前}」から「◆ {上忍の名前}の部隊」に替わる（前は候補 ID が替わり、カメラの向きの別の武将の段へ移ることがあった）。`62fd618` から上忍の部隊名も「◆ {上忍の名前}」なので、合流しても1行目の字は替わらない |
| 迎え撃ちの2行目と交戦の相手（hud.md の `Minimap.Shosai.Jotai.Geigeki`・`Minimap.Shosai.Jotai.Kosen` と `Minimap.Shosai.ButaiName.Fukuhei`） | `8bdaf15`（#113 の PM判断 2026-10-24 00:40）から、奇襲した味方軍の伏兵部隊がきっかけの敵将を追う間、行き先に将の戦場の名前を書く（「迎撃 → 敵将1」。前からある文の形で、`{ikisaki}` に部隊名でなく上忍の名前が入る）が、`31b71bc` から伏兵部隊は段に出ないので画面に出ない。将が兵のいる部隊を率いていれば伏兵部隊がその部隊と交戦するので、下段の敵将の部隊の2行目に「交戦 vs 伏兵部隊」が出る |
| 守備の部隊名（hud.md の `Minimap.Shosai.ButaiName.Shubi` と names.md の `Kyoten.*.Name`） | `8ed17bf`（#134 の PM判断 2026-10-24 JST）から、陥落の後に取った拠点にも、取った軍の首領の軍団の予備兵から守備の部隊を作るので、取った拠点の「{拠点の名前}の守備」が敵将の部隊の交戦の相手の名前に入りうる（前は帳簿の戦いでは取った拠点に守備の部隊ができなかった） |
| 守備の部隊名（hud.md の `Minimap.Shosai.ButaiName.Shubi` と names.md の `Kyoten.*.Name`） | `9da0aae`（#134 の PM判断 2026-10-24 09:52）から、防衛の部隊の無い拠点（伊賀1の門前・竹林・川辺、試験用ステージの西・中央）の開始時と制圧の直後は、範囲の中を通る・共闘するほかの部隊がいても守備の部隊を作るので、「{拠点の名前}の守備」が交戦の相手の名前に入りうる場面が増える（前は範囲の中の拠点の軍の部隊の合計が目標 10 を下回るまで作らなかった）。英語は前から推定超過の `Minimap.Shosai.Jotai.Kosen` の見積もり（相手が Foot of the Pass Garrison）の内である |
| ミニマップの詳細の2段の武将の文（hud.md の `Minimap.Shosai.*` と、1行目に入る names.md の `Senjo.*`） | `e85a537`（#119 の PM判断 2026-10-24 朝の見直し条件「離れた無関係な将の情報が残る」）から、注目（カメラの向きの先の武将と、注目がいなくなったときの移り先）は自分のキャラクターから 120 以内（`Config.luau` の Minimap 節の ChumokuMaxDistance）の武将だけになり、今の注目は 160（ChumokuKeepDistance）より遠ざかると外れる。移り先は反対側の段の武将、自分に一番近い味方軍の武将、自分に一番近い敵軍の武将の順で（前は味方軍の武将までで、距離を問わなかった）、120 以内に武将がいなければ2段とも出さない。本陣にとどまる首領の段（◆ 敵首領・◆ 味方首領 ハヤテ）など離れた武将の段は、自分が近づくか、注目と同じ地点の相手として反対側の段に入るときだけ出る（前は数百スタッド先の首領が出撃の直後から注目のままになりえた）。窓口の `SetChumoku` で決めた武将は距離を問わない。文・文字の大きさ・置き場所は同じで、見積もりは変わらない。移り先の順は `e15e186` で替わった（下の行） |
| ミニマップの詳細の2段の武将の文（hud.md の `Minimap.Shosai.*` と、1行目に入る names.md の `Senjo.*`） | `e15e186`（#119 の PM判断 2026-10-24 11:52）から、注目がいなくなったときとまだ選んでいないときの移り先は、反対側の段に出していた武将（自分から 120 以内のとき）、自分から 120 以内で一番近い武将（両軍のどちらでも。同じ近さなら ID の順）の順になった（前は反対側の段の武将、一番近い味方軍の武将、一番近い敵軍の武将の順）。足元で戦っている敵将が、戦いと関係の無い近くの味方将より近ければ、敵将が注目になって下段に出て、上段にはその相手が出る（前は味方将の段が先に出て、敵将の兵力が出ないことがあった）。カメラで選ぶ操作・120 と 160 の距離・段の位置は同じで、文・文字の大きさ・置き場所と見積もりは変わらない。`6fd1338` の前は、どちらの順も、注目がいなくなったときにカメラの向きの角度の中に 120 以内の武将がいないときの移り先で、いればこの順より先に、猶予を置かずにその武将へ移った（`3b1f015` からの `Minimap.nextChumoku`。この行の初めの書き方はこれを書いていなかったので、`1bd600e` の後に足した）。`6fd1338` から、注目がいなくなったときは、角度の中に別の武将がいてもこの順ですぐ移す（下の `6fd1338` の行）。まだ選んでいないときは、今も角度の中の武将を先にし、いなければ一番近い武将を選ぶ（反対側の段はまだ無い） |
| ミニマップの詳細の文（hud.md の `Minimap.Shosai.*` と、1行目と相手の名前に入る names.md の `Senjo.*`・`Kyoten.*.Name`） | `866d584`（#119 の PM判断 2026-10-24 13:41。本人がスマホで、右上の武将の詳細が戦場を覆うと報告した）から、スマホの小さい画面（タッチがあってキーボードの無い端末で、安全な範囲の幅が 1000 未満か高さが 480 未満。`SmallScreen.isSumaho`）では、詳細の2段を置ける画面でも枠ごと出さない（最後の入力の種類を見ないので、スマホにゲームパッドをつないで PC の配置になっても出さない）。タッチの配置を横長の 560×240〜2600×1100（横 20・縦 10 刻みの 8205 通り）で `e85a537` と比べると、スマホの小さい画面の大きさの 3132 通りのうち、前に通常の2段を出した 1813 通りと省スペースの2段を出した 473 通りが出さない形になり（前から出さない 846 通りは同じ）、タブレットの大きさの 5073 通りは変わらない（推定）。667×375・844×390 のスマホも出さない。ミニマップの状態の印と見ている対象の輪、ワールドの対象の上の「◆」は出したままで、対象の選び方も同じ。PC の窓とタブレットは今のまま。判定は `5347911` で安全な範囲の短い辺が 480 未満に替わった（下の行） |
| 中にいる拠点の固定札（hud.md の `KoteiFuda.*` と、1行目の names.md の `Kyoten.*.Name`） | `866d584` から、スマホの小さい画面の固定札は、出さない詳細の2段を避けずに置く。同じ 8205 通りで `e85a537` と比べると、25 通り（640×300〜700×350 と 560×400〜660×420 のあたり）で省スペース版（2行目は `KoteiFuda.CompactDetail`）から通常の固定札（2行目は `KoteiFuda.Taikyu` と数）に替わり、ほかの形は変わらない（推定）。`e85a537` で下の段の真ん中の省スペース版だった 667×317・640×302 のスマホも、空き領域（`FreeSpace`）の通常の固定札になる（667×375・844×390 は通常の固定札のまま）。スマホにゲームパッドをつないで PC の配置になったときも、固定札は詳細を避けないので、省スペース版から通常の形になるか、置けなかった画面に通常の固定札を置くことがある。`5364c9b` から、スマホの小さい画面の固定札は省スペース版だけになり、この 25 通りも省スペース版に戻った（下の行） |
| 落石の岩の手前の部隊と上忍の2行目（hud.md の `Minimap.Shosai.Jotai.ShingunTo`・`Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.TaikiRiyu` の「待機（帰り道なし）」など）と交戦の2行目（`Minimap.Shosai.Jotai.Kosen`） | `2ad3569`（#114 の PM判断 2026-10-24「落石は味方軍も通り抜けない」。本人の実2人プレイで味方軍が岩を通り抜けた）から、落石の岩はプレイヤーと両軍の個体と部隊を止めるので、岩を落とした軍の部隊と部隊を失った上忍も自分の軍の岩を越えない（前は相手の軍だけが止まった）。岩のある道は両軍とも経路に選ばず、迂回路があれば回り（2行目の行き先の拠点が替わる）、無ければ今いる側で到達できないときの決まりで動くので（近い自分の軍の拠点へ戻るか、その場で「待機（帰り道なし）」）、味方軍の段にも岩のための行き先と待機が出る（どれも前からある文）。目的地を差し替えた部隊と窓口で動かす部隊も岩の手前で止まる。岩を挟んだ敵味方の部隊は、交戦を始める距離の内でも交戦を始めないので、岩越しの「交戦 vs {aite}」は出ない |
| 落石の期限切れの知らせ（hud.md の `HikeiNotice.Kigengire` の落石） | `2ad3569`（#114 の PM判断 2026-10-24）から、試合の終わりまで残すかを決める分断（`Bundan`）は、残している岩をどちらの軍が落としたかを問わずに合わせて数える（前は兵站線を切る軍ごとに数えた）。両軍が別の落石地点に落とした岩を合わせると区間の両端が切れる岩は残さず、`{seconds}` 秒で消えて期限切れの知らせを出すので、両軍が落石を使う戦いで知らせの出る場面が増えうる（文は同じ） |
| ミニマップの詳細の文（hud.md の `Minimap.Shosai.*` と、1行目と相手の名前に入る names.md の `Senjo.*`・`Kyoten.*.Name`） | `5347911`（#119 の PM判断 2026-10-24 15:45「小型タブレットまで一律非表示にしない」「幅1000未満だけを理由に非表示にしない」）から、スマホの小さい画面の判定は、タッチの端末で安全な範囲の短い辺が 480 未満（`Config.luau` の SmallScreen 節の SumahoShortSide）になった（前は幅 1000 未満か高さ 480 未満）。横長の 8205 通りで `c7c3f5a` と比べると、スマホの小さい画面は 3132 通りから、高さ 470 以下の 2472 通りになり、高さ 480 以上で幅 1000 未満の 660 通り（900×700 のタブレット・962×601 の 8 インチの Android タブレット・829×690 の開いた折りたたみのスマホなど）は、`e85a537` と同じ形で詳細の2段を出す（通常の2段 552 通り、省スペースの2段 32 通り。76 通りは前から置けない。推定）。iPhone・Android の横画面（667×317〜932×430。ノッチを除いた 750×390 なども）は今までどおり出さない。スマホにゲームパッドをつないだ PC の配置も同じ判定で、その 660 通りでは `e85a537` と同じ PC の2段・固定札・節目の大見出しの置き方になる。文・文字の大きさ・欄は同じで、見積もりは変わらない |
| 中にいる拠点の固定札（hud.md の `KoteiFuda.*` と、1行目の names.md の `Kyoten.*.Name`） | `5364c9b`（#119 の PM判断 2026-10-24 15:45「空いた戦場を別の大きい札で埋めない」「スマホの固定拠点HP札はコンパクト表示を維持」）から、スマホの小さい画面では、通常の固定札を置ける場所があっても試さずに、省スペース版（2行目は `KoteiFuda.CompactDetail`）だけを置く。同じ 8205 通りで `c7c3f5a` と比べると、スマホの小さい画面の 2472 通りはどれも省スペース版になり、そのうち 2415 通りが通常の固定札（2行目は `KoteiFuda.Taikyu` と数）から替わった（57 通りは前から省スペース版で、固定札を置けなくなる画面は無い。推定）。`866d584` で通常の固定札になった 25 通りは `e85a537` と同じ省スペース版に戻り（667×317・640×302 は下の段の真ん中）、667×375・814×351・844×390・932×430・750×390 は戦況の右（画面の右上）、750×311 は戦況の真下の左の省スペース版になる。スマホにゲームパッドをつないだ PC の配置も、スマホの小さい画面なら省スペース版だけを置く。省スペース版の推定超過（`KoteiFuda.CompactDetail`、名前の欄が狭まる `KoteiFuda.Jotai.*`、names.md の `Kyoten.Test.TekiHonjin.Name`）が、スマホの横画面のほとんどに当てはまるようになる。`5347911` でスマホの小さい画面から外れた 660 通りの固定札は変わらない |
| 部隊と上忍の2行目の理由（hud.md の `Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Saisetsuzoku`・`Minimap.Shosai.Idou.Tettai`・`Minimap.Shosai.Idou.Toppa` と、`Minimap.Shosai.Jotai.TaikiRiyu` の `Minimap.Shosai.Taiki.Senryoku`・`Minimap.Shosai.Taiki.KeiroNashi`） | `908dcdf`（#114 の PM判断 2026-10-24 15:45）から、孤立と撤退は「兵站が切れた」かで決め、「道を通れない」かと分ける（`Hoshin.luau` の兵站の見方）。自軍が落とした岩だけで本陣へつながる自分の軍の拠点へたどれない攻略の部隊は孤立とみなさず、自軍の岩で攻め先の後方とのつながりを塞がれても後方を失わないので、自軍の岩だけが理由の「再接続 → {拠点}」「撤退 → {拠点}」「突破 → {拠点}」と、孤立の判断の「待機（戦力不足）」「待機（帰り道なし）」は出なくなる（`2ad3569` から、味方が落とした岩の向こうの部隊が孤立して再接続か戦力不足の待機に、敵軍が自分で落とした岩の手前の部隊が撤退になっていた）。行き先へたどる道のりは今までどおり両軍の岩で測るので、自軍の岩の向こうへは向かわず、迂回路があれば回り（行き先の拠点が替わる）、無ければ今いる側で「帰還 → {拠点}」か「待機（帰り道なし）」になる（どれも前からある文）。相手の軍が落とした岩で兵站線が切れたときは、今までどおり孤立と撤退を判断する。ミニマップの拠点の「孤」・名札と固定札の孤立・孤立の知らせは前から相手の軍の岩だけで決めていて、変わらない |
| 交戦の2行目と札（hud.md の `Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Fuda.Owari`・`Minimap.Shosai.Fuda.Kusen`） | `6f426ff`（#114 の PM判断 2026-10-24 15:45「岩を挟んだまま相互ダメージを継続しないよう交戦を解消し、通常の再探索へ戻す」）から、交戦中の部隊どうしの間に落石の岩が来たら、その組を解く（岩を落としたときと、部隊を進める間隔ごと）。相手の残らない部隊は交戦を終えるので、2行目の「交戦 vs {aite}」が方針の判断の行き先か待機に替わり、1行目に「交戦終了」の札が出て、苦戦の札は消える（どれも前からある文。ほかの相手が残る部隊は、その相手との交戦を続ける）。前は `2ad3569` から交戦を始めないだけで、もう始めていた組は岩越しに「交戦 vs {aite}」のまま続いた。単騎の上忍の戦う相手と、伏兵の奇襲で始める交戦も、岩越しには選ばない（奇襲の実発火の帯は同じく出る） |
| 拠点と秘計の地点の名札（hud.md の `Label.*` と、1行目の names.md の `Kyoten.*.Name`）と兵糧庫の札（hud.md の `Senjo.Hyoroko`） | `d6fc3eb`（#119 の PM判断 2026-10-24 23:36。本人がスマホの実機で、遠くの注目の拠点の名前と耐久の名札が中央の敵や進路を隠し、左の「大火計地域」の名札が秘計の枚に重なると報告した）から、スマホの小さい画面（`SmallScreen.isSumaho`。安全な範囲の短い辺が 480 未満のタッチの端末と、窓口の `SetSumaho` の on）では、中にいない拠点（注目の拠点・近くの拠点・猶予で残す拠点）と秘計の地点（落石地点・大火計地域。今使える地点も）のワールドの名札を出さず、注目の拠点も選ばない。中にいる拠点は省スペース版の固定札1枚（`KoteiFuda.*`）だけで示し、固定札を出せないとき（置き場所の無い画面と、窓口の `SetKoteiFuda` で止めている間）だけ、今までどおり中にいる拠点の名札1枚を出す。兵糧庫の札は自分の画面でだけ出さない（米俵は残す。中にいる兵糧庫は固定札の状態の札 `KoteiFuda.Jotai.Hyoroko`、外はミニマップの「糧」 `Minimap.Hyoroko` で分かる）。その画面では、秘計の地点の名札の文（`Label.Rakuseki.*`・`Label.Daikakei.*`）は出ず、拠点の名札の2行目（`Label.Kyoten.Detail.*`）は固定札を出せないときだけ出る。タブレットと PC の窓の名札と兵糧庫の札は前のままで、文・大きさ・見積もりは変わらない |
| 伏兵の期限切れの知らせ（hud.md の `HikeiNotice.Kigengire` の伏兵）と伏兵の実発火の帯（hud.md の `HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu`） | `86f8b64`（#113 の PM判断 2026-10-24 本人プレイFB）から、伏兵には潜んでいられる時間の期限が無く（`Config.luau` の Hikei 節の Duration から伏兵を外した）、その戦闘で奇襲するまで潜む（敵軍の伏兵も同じ）。前は 120 秒で効果が切れ、潜んだまま切れた伏兵は期限切れの知らせ（「{user}の効果が切れた」）を出撃メンバー全員に出していたが、伏兵ではもう出ない（落石・挑発・鬼神化・大喝の期限切れは前のまま）。奇襲の前に戦闘が終わった伏兵は今までどおり返却で外し、知らせも実発火の帯も出さない。前は期限で消えた伏兵も潜み続けるので、奇襲の実発火の帯の出る場面は増えうる（文は同じ） |
| 伏兵の設置を断る秘計の失敗の理由（hud.md の `HikeiNotice.Failure.NearTeki`） | `895b1bc`（#113 の PM判断 2026-10-24 14:51「敵の目の前では伏兵を設置できない」の狙いに、2026-10-27 の読み直しでそろえた）から、設置を断るかを、発動者の足元でなく伏兵部隊を実際に置く地点で判定する。道の障壁を置いている間（伊賀1系の既定）は、部隊を作るとき（`ButaiService.add`）と同じく範囲の中へ寄せた点（`FukuheiService.secchiIchiOf`）の 40 以内に生きている相手がいれば、この知らせが出る。柵の上や範囲の外の縁に立って使い、寄せた先が相手から 40 以内のときは、前は設置が通ったが、今は断ってこの知らせが出る（使用回数と予備兵は今までどおり消費しない）。道の障壁の無いステージ（試験用ステージ）と、範囲の中に立って使ったときは前のまま。敵軍の将は今までどおり、断られる間は伏兵を選ばない（判定は同じ点）。文は同じで、見積もりは変わらない |
| スマホの小さい画面の兵糧庫の札（hud.md の `Senjo.Hyoroko`） | `4ba8f7e`・`0d8e48d`（#119 の PM判断 2026-10-24 23:36「スマホは視認性最優先」）から、置かれた直後も出さない。前は（`d6fc3eb` から）サーバーが札を Enabled のまま作り、クライアントが名札の選び直しの間隔（0.1 秒）ごとに自分の画面でだけ切っていたので、置かれてから次の間隔までの最大 0.1 秒は札が見えた（戦闘の最初の兵糧庫は `workspace.Hikei` ごと届くので、`4ba8f7e` の後も `0d8e48d` までは見えた）。今は札が届いたときと、`workspace.Hikei`・`Hyoroko` のフォルダーを見始めたときに、その場で同じ決まり（`LabelSentaku.sumahoDasu`）で合わせる。タブレットと PC の窓では前のままで、文・大きさ・見積もりは変わらない |
| 大火計の発動の知らせと、近くに地域が無いときの失敗の理由（hud.md の `HikeiNotice.Hatsudo`・`HikeiNotice.Failure.NoTarget`）と、大火計地域の名札の2行目（hud.md の `Label.Daikakei.Detail`） | `a03a9f5`（#124 の PM判断 2026-10-27 07:27「最終形は A、配置反映までの暫定対応は C」の暫定 C）から、大火計は道の障壁（#129）の通れる範囲と重ならない地域（誰も入れない地域）を選ばない（`MichiShoheki.kasanaru`。縁で接するだけなら重ならない）。伊賀1系の今のプレースでは、門前の北の `D2`（範囲のまるごと外）を選ばないので、門前の中から使うと届く距離（60）の内にほかの地域が無く、前は `D2` に火を放って発動の知らせ（見出し「大火計」と「{user}が発動」）と墨帯を出したが、今は「近くに対象がありません」の失敗の知らせが出て、枚は使える見た目のまま残る（2026-10-27 の Studio で、門前の4点とも NoTarget）。`D1`・`D3`、道の障壁の無いステージ（試験用ステージ）と窓口の `SetMichiShoheki off` の間は前のまま。名札の2行目「大火計で中の敵を焼ける」は、今使える地点を持ち込みと距離だけで決める（`LabelSentaku.usable`。範囲と重なるかは見ない）ので、門前の近くで大火計を持ち込んでまだ使っていなければ、選ばれない旧 `D2` の名札にも今までどおり出る見込みである（コードを読んだだけで、画面では確かめていない。スマホの小さい画面では `d6fc3eb` から秘計の地点の名札を出さない）。#124 の `8bdee3c` の置く道具で `D2` を門前–川辺の道の上へ置き直して保存すれば、`D2` は範囲と重なり、門前の中心と北東寄りの縁からは届く（2026-10-27 の Studio で、テストプレイの中だけ目印を動かして確かめた。プレースへの反映と保存はまだ）。文は同じで、見積もりは変わらない |
| 大火計地域の名札の2行目（hud.md の `Label.Daikakei.Detail`） | `3de54c1`（#124 の PM判断 2026-10-27 07:27 の暫定 C の続き）から、道の障壁の通れる範囲と重ならない（誰も入れない）大火計地域は、大火計が対象に選ばないので、名札の今使える地点にしない（サーバーが障壁を置くときに地域の ID を `workspace.MichiShoheki` の Attribute の `DaikakeiHairenai` に書き、クライアントが `LabelSentaku.usable` に渡す）。その地域の名札は、大火計を持ち込んでまだ使っておらず、縁から 60 の内にいても、説明「大火計で中の敵を焼ける」を添えずに1行目の役割だけの1行（128×26px）にし、今使える地点として優先しない（近くのもの（200 以内）の名札としては出し、旗と枠も出す）。伊賀1系の今のプレースでは門前の北の旧 `D2` が当たり、上の `a03a9f5` の行で「門前の近くで旧 `D2` の名札にも出る見込み」としたものは出なくなる（コードを読んだだけで、画面では確かめていない）。`D1`・`D3` と、`8bdee3c` の道具で置き直した後の `D2`、道の障壁の無いステージ（試験用ステージ）と窓口の `SetMichiShoheki off` の間は前のまま。文は同じで、見積もりは変わらない |
| 落石地点の名札の2行目（hud.md の `Label.Rakuseki.Detail`） | `0bc9ffd`（#114 の PM判断 2026-10-27 11:46 の4「既に使われた地点を「使える」と見せる名札も、他の実装に付随して低優先で整合する」）から、岩が落ちている落石地点（試合の終わりまで残す岩も）は、名札の今使える地点にしない（クライアントが `workspace.Hikei.Rakuseki` の下の地点 ID の名前の岩のモデルから読み、`LabelSentaku.tsukaeru` で決める）。前は、落石を持ち込んでまだ使っていない人が地点から 60 の内にいれば、岩のある地点にも説明「道を塞ぎ、敵の兵站を切る」を添えて今使える地点として優先し、使うと重ねて落とせず「すでに効果が出ています」（hud.md の `HikeiNotice.Failure.AlreadyActive`。出る場面は変わらない）で断られた。今は説明を添えずに1行目の役割だけの1行にし、今使える地点として優先しない（近くの名札としては出し、旗も出す）。岩が消えたら、次の選び直し（0.1 秒ごと）で今使える地点に戻る。岩の無い落石地点と、落石を持たない人の名札は前のまま。サーバーは変えていない。文は同じで、見積もりは変わらない |
| 伏兵の実発火の帯（hud.md の `HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu`） | `abcf9a4`（#114 の PM判断 2026-10-27 11:46「岩・道の障壁の壁を挟んだ相手は伏兵の奇襲の引き金にしない」）から、伏兵部隊との間を落石の岩か道の障壁の壁が隔てる相手（上忍と首領の本人・部隊・プレイヤー）を、奇襲のきっかけから除く（岩は交戦の始まりと同じく伏兵部隊の軍か相手の軍を止める岩、壁は道の障壁を置いている間だけ）。前は距離（40）だけで決めたので、岩越しの相手でも奇襲して姿を現し、自分の伏兵ならこの帯を出したが、交戦は始まらなかった（試験用ステージの R1 の岩越しの例）。今は隔てられた相手しかいなければ奇襲せずに潜み続け、帯を出さない（ミニマップの白い×も残る）。半径の中に隔てられていない相手がほかにいればその相手で奇襲し、岩が消えれば次の間隔（部隊を進める間隔）で奇襲して帯を出す。文は同じで、見積もりは変わらない |
| 走る増援の部隊の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Kikan` と、`Minimap.Shosai.Jotai.TaikiRiyu` の `Minimap.Shosai.Taiki.KeiroNashi`） | `d720ceb`（#114 の PM判断 2026-10-27 11:46 の3「岩の状態や経路・拠点所属が変わったら、既存の到達可能な道で再評価し、行けなければ既存の帰還・手配取消と予備兵返却の適切な経路を使う」）から、将へ走る増援の部隊は、岩が消えた後も将への道が無いときや、拠点を取り返されて将へ行けないときに、自分の軍の拠点へ帰り（部隊の理由は帰還で、2行目の文は「帰還 → {拠点}」）、将へも帰る拠点へも向かえなければその場で待つ（理由は帰り道なしで、「待機（帰り道なし）」）。帰る拠点に着いたら部隊を返却で外し、兵を予備兵へ戻す。前は、岩の手前で合流の理由のまま止まる（「待機」）か、前の道筋のまま「合流 → {上忍の名前}」で相手の拠点を通った。どの文も前からあるが、`31b71bc` から走る増援の部隊（武将のいない部隊）は詳細の段に出ず、増援の印がある間は交戦の相手にも迎え撃つ相手にもならない（`ButaiService.startKosen`）ので、画面には出ない。増援を待つ将の段は将の文のまま、ミニマップの増援の点（文字は無い）は帰る拠点へ動き、返却で消える |
| 部隊を失った上忍の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo`・`Minimap.Shosai.Jotai.BobiAt` と、`Minimap.Shosai.Jotai.TaikiRiyu` の「待機（帰り道なし）」など） | `eae460f`（#114 の PM判断 2026-10-27 13:51 の4「部隊を失った将が障壁なしの岩前で止まり続けうる件は、再現条件と影響を確認し、実際に動けなくなるなら既存の部隊・帰還判断に合わせて小さく修正する」）から、道の障壁を置いていないステージ（試験用ステージ）で、曲がった道の角に落ちた落石の岩（試験用ステージの R2）の並びの端の外にいる部隊を失った上忍（単騎の上忍も）は、最後に着いた拠点の範囲の外にいる間、まっすぐ向かう道筋が自分の軍を止める岩の並びにかかる拠点を行き先にしない。前は岩の端にかかる向きの拠点へまっすぐ向かって岩の端の手前で止まり、判断が同じ行き先を返し続けたので、岩の残る試合の終わりまで、2行目は拠点へ歩く文（「合流 → {拠点}」「攻略 → {拠点}」など）のままだった（`eae460f` の Lune の総当たりで 124,432 通りのうち 712 通り。個体が岩の端のそばで消えたときや、窓口で将を動かしたときに起きうる）。今は岩にかからない道筋で拠点へ向かい直すか（712 通りのうち 228 通り。2行目の `{mokuhyo}` は合流先か攻め先の拠点なので、同じ拠点のままのことも替わることもあり、合流先に着けば「防備（{拠点}）」になる）、行ける先が無ければその場で待つ（484 通り。待つ理由の「待機（帰り道なし）」など）。両軍の上忍とも同じで、敵軍の上忍は詳細の下段に出る。部隊へ戻る道を岩に切られた上忍は部隊を率いたままなので、段は部隊の文のまま。道の障壁を置いている伊賀1系は前のまま。どれも前からある文で、見積もりは変わらない（コードとテストを読んだだけで、画面では確かめていない） |
| 伏兵の実発火の帯（hud.md の `HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu`） | `1feab9c`（#114 の PM判断 2026-10-27 13:51 の1「上忍本人がきっかけでも、率いる部隊を伏兵の交戦相手・士気低下の対象にする前に、伏兵と部隊が既存の岩・壁で隔てられていないか確認する」）から、上忍の本人が伏兵部隊から見通せても、率いる兵のいる部隊の中心が落石の岩か道の障壁の壁に隔てられていれば、その上忍を奇襲のきっかけにしない。前は（`abcf9a4` の後も）上忍の候補では本人だけを見たので、本人が伏兵の側にいて部隊が岩の向こうなら、奇襲して姿を現し、自分の伏兵ならこの帯を出して、その部隊の士気を下げたが、交戦は岩で断られた。今はほかに見通せる相手（守備の部隊・別の上忍・部隊を失った上忍・首領・プレイヤー）がいなければ奇襲せずに潜み続け、帯を出さない（ミニマップの白い×も残る）。岩が消えるか部隊が見通せる所へ来れば、次の間隔で本人をきっかけに奇襲して帯を出す。部隊を失った上忍と首領は今までどおり本人だけを見る。敵軍の伏兵部隊は上忍の本人をきっかけにしないので変わらない（帯は自分の伏兵だけに出る）。文は同じで、見積もりは変わらない |
| 下段の敵将の部隊の2行目の伏兵部隊との交戦（hud.md の `Minimap.Shosai.Jotai.Kosen` の `{aite}` に `Minimap.Shosai.ButaiName.Fukuhei`） | `1feab9c`（#114 の同じ PM判断「壁越しの交戦・追撃を成立させず」）から、奇襲で交戦を始める相手は伏兵部隊から見通せる部隊だけになり、きっかけの敵将を追う追撃でも、将の部隊が伏兵部隊から岩か道の障壁の壁に隔てられている間はその部隊と交戦を始めない（動かずに待ち、接しない間が続けば攻略に戻る）。交戦を始める処理（`ButaiService.startKosen`）は岩越しを断るが壁を見ないので、前は道の障壁を置いている間（伊賀1系の既定）、壁を挟んだ隣の道の将の部隊ともデータの交戦が始まりえて、下段の敵将の部隊の2行目に「交戦 vs 伏兵部隊」が出えた。今は壁越しには出ない（岩越しは前から出ない）。隔てが無くなれば、今までどおり交戦を始めて出る。文は同じで、見積もりは変わらない（コードを読んだだけで、画面では確かめていない） |
| 伏兵の設置を断る秘計の失敗の理由（hud.md の `HikeiNotice.Failure.NearTeki`）と、伏兵の発動の知らせ（hud.md の `HikeiNotice.Hatsudo`） | `16245b4`（#114 の PM判断 2026-10-27 13:51 の2「設置時の『敵が40以内』は、近くで見通せる相手がいれば従来どおり禁止し、岩・壁で隔てられた相手だけなら禁止対象から除く。設置点への補正後の位置で判定し、遮蔽が消えれば既存の奇襲判定を使う」）から、設置を断るかを決める 40 以内の相手から、伏兵部隊を置く地点（道の障壁を置いている間は範囲の中へ寄せた点）から落石の岩か道の障壁の壁に隔てられた相手（部隊の中心・下忍の個体・上忍と首領の本人・プレイヤー）を除く。前は距離だけで決めたので、岩越しや壁を挟んだ隣の道の相手が 40 以内にいれば、奇襲されない所でもこの知らせ（「敵が近すぎて設置できません」）が出た。今は 40 以内の相手がどれも隔てられていれば断らずに置け、この知らせの代わりに、発動の知らせ（「{user}が発動」）と自分の秘計の墨帯（設置の帯）が出る。見通せる相手が1つでも 40 以内にいれば今までどおり断る（岩越しの部隊でも、手前に出た個体は数える）。敵軍の将も同じ判定（`FukuheiService.secchiFukaOf`）で、断られる間は伏兵を選ばないので、隔てられた相手だけのときは伏兵を選びうるようになり、敵軍の伏兵の発動の知らせの出る場面も増えうる（敵軍が伏兵を持ち込むのは、試験用ステージと伊賀1・敗北確認の試験の首領だけ。窓口の `SetHikeiMochikomi` で入れたときを除く）。置いた後に岩が消えるなどで見通せれば、今までの奇襲の判定で奇襲する（自分の伏兵なら実発火の帯を出す）。文は同じで、見積もりは変わらない |
| 上忍の軍団の知らせ（hud.md の `GundanNotice.Taihi.*`・`GundanNotice.Fuka.*`・`GundanNotice.Tettai.*`・`GundanNotice.Uchitori.Title` と、一時退避の後の `GundanNotice.Saishutsugeki.*`） | `4908a26`（#114 の PM判断 2026-10-27 15:48「伏兵部隊と単騎将の間が既存の岩または道の障壁の壁で隔てられている間は、データ上も壁越しに将を削らない。障害物がなくなれば既存の追撃判定へ戻す」）から、道の障壁を置いている間（伊賀1系の既定）、きっかけの敵将を追う伏兵部隊は、部隊を率いない将の本人との間を壁が隔てる間は、交戦の距離 30 の内でもデータの上で将を削らない（岩越しは前から削らない）。単騎の上忍も、壁が隔てる相手（相手の部隊・単騎の上忍）を戦う相手に選ばない。前は壁を挟んだ隣の道や拠点の門の脇の柵の向こうの将を加勢で削り、単騎の上忍と壁越しの相手が互いに削ったので、壁越しのデータの戦いで将の体力が尽きると、一時退避（予備兵が無ければ見出しが同じ一時退避の `GundanNotice.Fuka.*`）か、軍団が退場すれば味方将の撤退か敵将の撃破の知らせが出た（一時退避なら、再起したときに再出撃の知らせも出た）。今は壁越しには将が倒れないので、その場面のこれらの知らせが出なくなる。隔てが無くなれば、次の間隔から今までどおり削る。壁の向こうの 30 の内に将が居続ければ、伏兵部隊は 15 秒で追うのをやめて攻略に戻る（前は接していると数えて追い続けた）。個体が実際に戦っている将は前から個体の戦いに任せていて、変わらない。単騎の上忍の詳細の2行目は戦う相手を書かず、伏兵部隊は段に出ないので、詳細の文は同じである（壁越しに減っていた部隊の兵力の数が減らなくなるだけ）。両軍とも同じ。`4908a26` の報告では、伊賀1の範囲を 4 おきに調べて、部隊のデータの位置から 30 の内に壁越しの部隊がいる上忍の位置は範囲の 0.3% である。文は同じで、見積もりは変わらない（コードを読んだだけで、画面では確かめていない） |
| 伏兵の実発火の帯（hud.md の `HikeiHakka.Mei.Kishu`・`HikeiHakka.Setsumei.Kishu`） | `299ca05`（#113 の PM判断 2026-10-27 17:48「合流途上の増援部隊を伏兵の奇襲対象から一時的に外し、伏兵は潜伏を維持する」「敵味方共通」）から、将へ合流する前の増援の部隊（将へ走る・岩の手前で待つ・その場で待つ・帰還中）の中心を、奇襲の半径（40）の中でもきっかけにしない。前は増援も相手の部隊として選んだので、自分の伏兵の近くを敵軍の増援が通ると、奇襲して姿を現し、この帯を出して増援の士気を下げたが、交戦を始める処理（`ButaiService.startKosen`）が増援との交戦を断るので、交戦も追撃も将の隙も無いまま伏兵部隊は攻略に移った。今は半径の中に増援しかいなければ奇襲せずに潜み続け、帯を出さない（ミニマップの白い×も残る）。ほかの相手（上忍と首領の本人・ほかの部隊）がいれば、増援のほうが近くてもその相手で奇襲して帯を出し、増援が合流して増援の部隊が外れるか、上忍の撃破で増援の印が外れた後は今までどおりの相手になり、半径の中にいれば次の間隔で奇襲して帯を出す。敵軍の伏兵部隊も半径の中に味方軍の増援しかいなければ奇襲しないが、帯は自分の伏兵だけに出る（上忍と首領の伏兵の奇襲で出る戦況の台詞は一覧の外）。文は同じで、見積もりは変わらない（コードとテストを読んだだけで、画面では確かめていない） |
| 将の部隊の2行目の伏兵部隊との交戦（hud.md の `Minimap.Shosai.Jotai.Kosen` の `{aite}` に `Minimap.Shosai.ButaiName.Fukuhei`） | `299ca05`（#113 の同じ PM判断）から、奇襲のきっかけの部隊の候補（相手の部隊の中心。同じ順の中では一番近い相手を選ぶ）から、合流する前の増援の部隊を外す。前は半径の中で一番近い部隊が増援なら、将の率いる部隊が半径の中にいても増援を選んで交戦が始まらず、伏兵部隊は攻略に移ったので、その将の部隊の2行目に奇襲からの「交戦 vs 伏兵部隊」は出なかった。今は増援のほうが近くても将の部隊で奇襲して交戦を始める（味方軍の伏兵部隊なら、きっかけの敵将を追う追撃も始まる）ので、下段の敵将の部隊の2行目に「交戦 vs 伏兵部隊」が出る。味方軍の伏兵部隊で将の本人が半径の中なら、前から本人をきっかけに奇襲したので変わらない。敵軍の伏兵部隊は上忍の本人を見ないので、上段の味方の将の部隊の2行目でも同じである。増援しかいなければ奇襲しないので出ない。文は同じで、見積もりは変わらない（コードとテストを読んだだけで、画面では確かめていない） |
| 連続撃破の札と、札に縮めた節目の文（hud.md の `Hud.Gekiha.Renzoku`・`Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`。札を置けないタッチの画面は秘計の知らせの並びの先頭の枠） | `743af5f`（#182 の確認条件「値の減少では加算/節目を再生しない」「途切れは静かに消す」の、既存の不整合の直し）から、撃破数が同期の印の変わらないまま減ったとき（出撃の印 0 のままの窓口の `SetGekihasu 0` など）と、最後の撃破から 3 秒（`Config.luau` の GekihaEnshutsu 節の RenzokuWindow）を過ぎた直後に、途切れたかの確かめより先に次の撃破が届いたとき（確かめの遅れ 0.02 秒とフレームの遅れの間）も、続いていた連続撃破は途切れたとして札を静かに消す（札に節目の文を出している間は、節目の後に消す）。前は札を消さず、15 体の連続撃破の後に `SetGekihasu 0` を打つと、数字は 0 なのに「連続撃破 15」の札が細線の無いまま次の撃破から 3 秒後か戦闘の外に出るまで残り、札に節目の文を出している間なら節目の後に前の数へ戻った。窓の後の撃破では、前の数の札が新しい連続撃破の窓の終わりまで残った。新しい連続撃破は1体目から数え、今までどおり3体から札を出す。文と札の大きさは同じで、見積もりは変わらない（コードとテストを読んだだけで、画面では確かめていない） |
| 兵力が尽きた（result.md の `Result.Reason.HeiryokuZero`）と、戦況の再出撃の残り（hud.md の `BattleStatus.Saishutsugeki`・`BattleStatus.Heiryoku`）と、再出撃の保護の表示（hud.md の `Hud.Hogo.*`） | `20661ef`（#179 の PM判断 2026-10-28 朝「再出撃の予約競合を最優先」）から、2人以上の出撃で、残り1の兵力をほかの人の再出撃が予約している間（周りを読み込む数秒）に、別の人の再出撃の時間が来ても、兵力0の負けにせず、倒れたまま予約が使われるか取り消されるかを待たせる。使われたら、戦況の残りが 0 になってから「兵力が尽きた」の負けになり、取り消されたら（予約した人を行き先に立たせられなかった・抜けたなど）、残りの兵力で再出撃する（行き先が退避地点なら、再出撃の保護の表示も出る）。待つ間に決着したら、待っていた人は兵力を使わずに出撃地点から出る。前は予約していない兵力が 0 ならすぐ兵力0の負けにしたので、戦況の残りは 1 のまま「兵力が尽きた」で負け、予約した人も決着で兵力を使わなかった。あわせて、読み込みの間に出撃し直したら、前の試合の予約では新しい試合の行き先へ出さない。文と数の桁は同じで、見積もりは変わらない（コードとテストを読んだだけで、画面では確かめていない） |
| 敵軍の落石の発動の知らせ（hud.md の `HikeiNotice.Hatsudo` と、見出しの hikei-tokugi.md の `Hikei.Rakuseki.Name`） | `9933d4d`（#134 の PM判断 2026-10-28 朝の3「本陣から切れた兵糧庫同士の隣接だけで、本陣につながる兵站線・末端として見せない」）から、本陣から切れた兵糧庫どうしの間のつながりは兵站線に入らないので、敵軍の上忍と首領は、一番近い落石地点がその間の区間なら落石を使わない（落石は相手の軍の兵站線に入っている区間にだけ使う）。前はその区間も味方軍の兵站線とみなして岩を落とし、発動の知らせを出しえた。ミニマップのその間の線は灰色になる（線の色だけ）。兵糧庫は孤立しないままで、兵糧庫の札と孤立の札の出る場面は変わらない。文は同じ（コードとテストを読んだだけで、画面では確かめていない） |
| 交戦の2行目と札（hud.md の `Minimap.Shosai.Jotai.Kosen`・`Minimap.Shosai.Fuda.Owari`・`Minimap.Shosai.Fuda.Kusen`） | `4e8fdb4`（#114 の PM判断 2026-10-28 朝「遮蔽範囲を整合」「軍団同士も壁越しに新規交戦・ダメージが成立しない方向で整合」）から、道の障壁を置いている間（伊賀1系の既定と、窓口の `SetMichiShoheki on`）は、壁（落石地点の狭めの岩を含む）を挟んだ敵味方の部隊も、岩と同じく交戦の距離（30）の内で交戦を始めないので、壁越しの「交戦 vs {aite}」は出ない。交戦中の組の間に壁が来たら（障壁を置いたとき・窓口で部隊を移したとき）次の間隔で組を解くので、相手の残らない部隊は2行目が方針の判断の行き先か待機に替わり、1行目に「交戦終了」の札が出て、苦戦の札は消える（どれも前からある文。`6f426ff` の岩と同じ）。前は単騎の上忍の相手選びと伏兵の奇襲・追撃だけが壁を見て、部隊どうしは壁越しに交戦の組になった。伊賀1と試験用ステージの道筋の線の上どうしでは壁越しになる組は無く、伏兵部隊の置き場所・将を追う向かう先・窓口で移した位置など、道筋の線を外れた位置で起きる。障壁を外せば、次の間隔から今までどおり交戦する（コードとテストを読んだだけで、画面では確かめていない） |
| 連続撃破の札と、札に縮めた節目の文（hud.md の `Hud.Gekiha.Renzoku`・`Hud.Gekiha.Fushime`・`Hud.Gekiha.FushimeSen`）の、タッチの配置の出る場所 | `37f97bc`（#182 の PM判断 2026-10-28 朝「削除済み見出しの配置制約を除去」）から、タッチの配置の札は、`8688a48` から画面に使わなくなった前の節目の大見出しの場所（撃破の右・戦況の下・右の列）を避けず、撃破の右が今ある部品と間をあけて空いていれば、秘計の知らせの並びの先頭の枠でなく撃破の右に出す（Lune の配置の計算の 560×240〜2600×1100 の 2092 通りのうち、117 通りから 1502 通り。高さ 640 以上で幅 1424 以上の画面と、幅が高さの約 2.3〜3 倍以上の低い画面）。撃破の右に出す画面では、並びの枠の決まり（危機の知らせの間と、ほかの知らせで並びが埋まっている間は出さない）は掛からない。667×375・844×390・932×430 のスマホと、1024×768・1180×820・1366×1024 のタブレットは、撃破の右の札が上部の戦況の帯に掛かるので、今までどおり並びの枠に出す。PC は変わらない。文と札の大きさは同じ（コードとテストを読んだだけで、画面では確かめていない） |
| 防衛の部隊の迎え撃ちの2行目（hud.md の `Minimap.Shosai.Jotai.Geigeki`） | `76a9e2c`（#102 の PM判断 2026-10-28 09:45 の3「増援合流で再編した防衛部隊も、担当拠点から離れている間は単騎と同じ道路沿い帰還を先に行う」）から、担当の拠点の中にいなく、中心から GeigekiDistance の外にいる防衛の部隊（増援の合流で将の位置に作り直した部隊と、差し替えを外した後などの配置の部隊）は、担当の拠点の近くに来た相手の部隊へまっすぐ向かわず、担当の拠点へ道に沿って向かってから迎え撃つ。道に沿って向かう間も2行目は迎え撃つ相手の「迎撃 → {相手}」で、合流の前の増援を待つ防衛の上忍（`441f09e` から）と合流の後の部隊で変わらない（前も相手へまっすぐ向かう間は同じ文）。担当の拠点へたどれなければ迎え撃たずに担当の拠点か一番近い自分の軍の拠点へ戻るので、前は「迎撃 → {相手}」だった場面が、前からある「帰還 → {拠点}」（`Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Kikan`）・「守備（{拠点}）」（`Minimap.Shosai.Jotai.ShubiAt`）か「待機（帰り道なし）」になる。担当の拠点の中か範囲の中にいる部隊は前のままで、文は同じ |
| 詳細の2行目（hud.md の `Minimap.Shosai.Jotai.*`・`Minimap.Shosai.Taiki.*`・`Minimap.Shosai.Idou.*`）と中にいる拠点の固定札（hud.md の `KoteiFuda.*`）の、PC の窓 | `faffb2e`（#182 の PM判断 2026-10-28 09:45「PCの不要制約を除去」）から、PC の詳細の2段は、`8688a48` から画面に使わなくなった右下の節目の大見出しの定位置を空けず、今ある PC の部品と 6 あけられれば2行目を出す通常の2段にする。秘計の枚を出していれば、幅 694 ピクセル以上の窓は高さ 644〜733 ピクセル、それより狭い窓（幅 248 以上）は 658〜733 ピクセル（幅 370〜437 は 658〜725、幅 248〜369 は 658〜713）、出していなければ、幅 694 以上の窓は 582〜671 ピクセル（下の幅 694〜769 の窓の一部を除く）、それより狭い窓は 658〜671 ピクセルで、前の省スペースの2段（2行目を出さない形）から通常の2段になり、2行目が出るようになった（本人の画面に近い 996×672 で秘計を持ち込んだときと、1280×720 で秘計の枚を出しているときも）。ただし、通常の2段で固定札が通常の形で置けなくなり、省スペースの2段なら置ける窓では省スペースの2段にするので、幅 370〜437 の狭い窓の高さ 726〜765（秘計の枚ありで 734〜765）では、前の通常の2段から省スペースの2段になって2行目が出なくなり、固定札は省スペース版（8, 338）から通常の形（8, 414）になった（`faffb2e` のメッセージにない窓で、`d15ceb2` の照らし直しの Lune で幅 400〜437 を見つけ、`587125a` の数え直しを受けた `3987c00` の照らし直しで幅 370〜399 を足した）。幅 248〜369 の窓も、高さ 726〜765（秘計の枚ありで 734〜765）で省スペースの2段になって2行目が出なくなり、固定札は前の出さない形（高さ 753 まで）か省スペース版（8, 454。高さ 754 から）から、詳細の下の通常の形（8, 414）になった。秘計の枚が無ければ、幅 248〜369 の高さ 714〜725 も省スペースの2段になって2行目が出なくなり、前は出さなかった固定札が省スペース版（8, 414）で出る。秘計の枚の無い幅 694〜769・高さ 586〜637（幅 702 以上は 598〜637）の窓は前と同じ省スペースの2段で、固定札も前と同じ形と場所である（`faffb2e` のメッセージの 586〜637 は幅 694〜701 の範囲）。固定札の場所がほかに変わるのは、秘計の枚の無い幅 694〜769・高さ 638〜649 の窓で、通常の2段の下へ 40 下がる（470, 414 → 470, 454。形は通常のまま）。`5c89cb4` と `d15ceb2` の `TouchLayout.pcButaiShosaiOf`・`TouchLayout.pcKoteiFudaOf` を、幅 400〜2000・高さ 450〜800 ピクセル（1ピクセルごと。800〜1200 は10ピクセルごと）・秘計の枚 0〜3 で Lune で比べ、幅 400 より狭い窓は `3987c00` の照らし直しで幅 100〜399・高さ 300〜1200 ピクセル（1ピクセルごと）を同じく比べた（幅 248 より狭い窓は変わらない。推定。実画面では確かめていない）。段の大きさ・字の大きさ・文は変わらない |
| 防衛・救援の部隊と、増援を待つ防衛・救援の上忍の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Kikan`、`Minimap.Shosai.Jotai.ShubiAt`、`Minimap.Shosai.Taiki.Shubi`、`Minimap.Shosai.Jotai.Geigeki` と、兵站の決まりの `Minimap.Shosai.Idou.Saisetsuzoku`・`Minimap.Shosai.Idou.Tettai`・`Minimap.Shosai.Idou.Toppa`・`Minimap.Shosai.Jotai.TaikiRiyu`） | `1a93998`（#102 の PM判断 2026-10-28 09:45 の1）から、担当の拠点を相手の軍に取られた防衛・救援の部隊（両軍）と増援を待つ防衛・救援の上忍は取り返しに向かう奪回になり、向かう間も中にとどまって攻める間も、足した「奪回 → {拠点}」（`Minimap.Shosai.Idou.Dakkai`）を出す。前は取られた拠点を自分の軍の拠点と同じに扱い、外では「帰還 → {拠点}」、中では部隊が「守備（{拠点}）」（上忍は「守備」）、中に相手の守備がいれば「迎撃 → {相手の守備}」と出た。奪回の部隊は攻略の部隊と同じ兵站の決まりを先に見るので、孤立したときや攻め先の後方を失ったときは、前からある「再接続 → {拠点}」「撤退 → {拠点}」「突破 → {拠点}」（撤退と突破は敵軍だけ）・「帰還 → {拠点}」・「待機（戦力不足）」・「待機（帰り道なし）」も出る（前はこの部隊には出なかった）。取られた拠点へたどれなければ、一番近い自分の軍の拠点へ「帰還 → {拠点}」で下がる。救援の部隊は救援が要る拠点があれば今までどおり「救援 → {拠点}」が先で、取り返した後は今までどおり守備・迎え撃ちに戻る |
| 下段の敵軍の単騎の上忍の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Tettai`・`Minimap.Shosai.Idou.Toppa`） | `9b07db2`（#102 の PM判断 2026-10-28 09:45 の2「敵軍の単騎将軍も、攻め先に入った後の後方切断で攻撃・追撃を止め、…実際に撤退する」）から、敵軍の単騎の上忍（突撃と、増援を受けながら攻略を続ける上忍）も、部隊と同じく一つ前に着いた拠点で攻め先の後方を見るので、攻め先の中で後方を奪い返されたら「撤退 → {拠点}」（迂回路が無ければ「突破 → {拠点}」）を出して歩き、戦いから離れる。前は攻め先の中では孤立だけで決めたので、「攻略 → {攻め先}」のまま攻め続けた（伊賀1で峠のふもとから攻め込んだ川辺の中で峠のふもとを奪い返されると、前は「攻略 → 川辺」、後は「撤退 → 川上」）。撤退の途中で増援と合流して作り直した部隊も、同じ先へ「撤退 → {拠点}」で向かう。味方軍の単騎の上忍と首領は前のままで、文は同じ |
| 攻略・再接続・突破の部隊の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Koryaku`・`Minimap.Shosai.Idou.Saisetsuzoku`・`Minimap.Shosai.Idou.Toppa` と、`Minimap.Shosai.Jotai.Taiki`） | `d5ec737`（#102 の PM判断 2026-10-28 11:45「敵拠点内で実際に攻略を続ける場合は詳細を『攻略 → {拠点}』に揃える。経路なし・戦力不足等の真の待機はその理由を維持」）から、攻略・再接続・突破の部隊（両軍。突破は敵軍だけで、敵軍の部隊は下段）が目指す相手の拠点の中にとどまって攻める間も、向かう間と同じ「攻略 → {拠点}」「再接続 → {拠点}」「突破 → {拠点}」を出す（目指す拠点が無ければ理由だけ）。前は理由の無い待機の「待機」で、試験用ステージの Mikata1 が中央の中で攻める間も、敵軍の Teki1 が西の中で攻める間も「待機」だった（後は「攻略 → 中央」「攻略 → 西」）。奪回は `1a93998` から同じ形で、変わらない。経路なし・戦力不足・行き先が危険で待つ間は、相手の拠点の中でも前からある「待機（帰り道なし）」など（`Minimap.Shosai.Jotai.TaikiRiyu`）のまま（後方の中央を取られ敵本陣への道も塞がれた Teki1 は、西の中でも「待機（帰り道なし）」）。交戦・交戦の順番待ち・潜伏中・停止中の2行目と、救援が要る自分の軍の拠点の中にいる救援の部隊の「待機」も前のまま（救援の部隊は `e90ec0b` から「救援 → {拠点}」。下の行）。部隊を失った上忍（単騎の上忍を含む）は前から「攻略 → {拠点}」などで、変わらない。文は同じで、見積もりは変わらない（コードとテストを読んで書いた。`f07fd67` で、Studio のテストプレイの日本語の画面で中の味方将3の部隊の「攻略 → 中央」を撮った画像が `docs/shots/102` に置かれた。英語の画面は無い） |
| 救援の部隊の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Kyuen` と、`Minimap.Shosai.Jotai.Taiki`） | `e90ec0b`（#102 の PM判断 2026-10-28 13:45 の4「救援の部隊も、救援対象の自軍拠点内で救援の目的を継続している間は『救援 → 拠点』に揃えます。停止・経路なし・戦力不足・交戦等の既存の優先理由を覆わず、救援終了後の本当の待機も救援表示にしません」）から、救援の部隊（両軍。敵軍の部隊は下段）が救援が要る自分の軍の拠点（耐久が救援の割合以下で、攻める軍が範囲の中にいる拠点）の中にとどまって救援を続ける間も、向かう間と同じ「救援 → {拠点}」を出す（目指す拠点が無ければ理由だけ）。前は理由の無い待機の「待機」で、試験用ステージで東の Teki2 を救援の方針にして中央の耐久を半分にすると、中央へ向かう間は「救援 → 中央」、中に着いてからは「待機」だった（後は中でも「救援 → 中央」。味方軍の救援の部隊が攻められている西の中にいる間も「救援 → 西」）。救援が要らなくなれば（耐久が戻ったか、攻める軍がいなくなった）、判断が替えた「帰還 → {拠点}」か「守備（{拠点}）」（`Minimap.Shosai.Jotai.ShubiAt`）を出し、救援とは書かない（判断の間隔の 2 秒の間だけ前の理由が残るのは前から）。停止中・経路なし・戦力不足・行き先が危険で待つ間と、交戦・交戦の順番待ち・潜伏中・上忍の撃破の後の再出撃待ちは、前のまま先に出る。増援を待つ救援の上忍は `441f09e` から「救援 → {拠点}」で、変わらない。文は同じで、見積もりは変わらない（コードとテストを読んで書いた。`3a48605` で、Studio のテストプレイの日本語の画面で中の Teki2 の「救援 → 中央」を撮った画像が `docs/shots/102` に置かれた。英語の画面は無い） |
| 戦闘中の台詞の枠の話者の名前（names.md の `Senjo.*` と、プレイヤーのキャラクターの `Character.*.Name`）と、枠に出す台詞（「範囲」の表の台詞） | `d34df4b`（#125 の PM判断 2026-10-29 朝「Battle を離れたとき、戦闘専用台詞の順番待ちを破棄し、その表示枠を隠す最小修正」「遅れて走る旧表示処理でも復活せず、次の戦闘では新しい台詞が正常に出る」）から、戦闘のフェーズを離れたら（決着で終了のイベントシーンかリザルトへ、出撃したメンバーが全員抜けてロビーへ）、出している1本と順番待ちを捨てて台詞の枠を隠す。前はサーバーが決着の後に台詞を送らなくても、届いた台詞を1本 4 秒・順番待ち3本まで出し続けたので、決着の直前に並んだ台詞と話者の名前が、リザルト（背景が透ける）とロビーに出たまま残り（直す前の Studio の記録で、戦闘を離れてから約 12 秒）、早く出撃し直すと次の戦闘の開始の台詞がその後ろで待った。今は戦闘の外へ持ち越さず、次の戦闘の台詞は待たずに出る。窓口の `PlaySerifu` で戦闘の外に出したものは、前と同じく出す。イベントシーンの会話窓（Dialogue）は変わらない。文・文字の大きさ・枠の大きさは同じで、見積もりは変わらない（コードとテストを読んで書いた。直した後の画面は確かめていない） |
| ミニマップの詳細の2段の武将の文（hud.md の `Minimap.Shosai.*` と、1行目に入る names.md の `Senjo.*`） | `6fd1338`（#119 の PM判断 2026-10-29 09:45「注目消失時は 10/24 11:52 の既決どおり」「確認用 SetChumoku の指定は次の出撃開始で解除」）から、注目がいなくなったとき（倒れたときなど）は、そのときカメラの向きの角度の中に別の武将がいても、反対側の段に出していた武将、自分から 120 以内で一番近い武将（両軍のどちらでも）の順ですぐ移し、誰もいなければ2段とも出さない。角度の中の武将へは、向き始めてから ChumokuDelay（0.6 秒。そばの上忍は ChumokuNearDelay）の後に移る（向き始めたのが注目のいなくなる前なら、その時刻から数える。`Minimap.nextChumoku`）。前（`3b1f015` から）は角度の中の武将へ猶予を置かずに移ったので、注目の敵将が倒れたときにカメラが別の敵将へ向いていると、その敵将が注目になって下段に出て、反対側の段に出していた味方将は出なくなった（10/29 朝の Studio の読み直しで、試験用ステージで敵将1を倒したときに東 60 の敵将2へ移り、上段が空いた）。今は反対側の段の味方将が注目になって上段に出て（下段にはその相手が出る）、猶予の後にカメラの向きの先の敵将の段へ替わる。窓口の `SetChumoku` の指定（Player の Attribute の MinimapChumoku）は、次の出撃の始まり（`StageService.started`。窓口の `Shutsugeki` と挑み直しも通る）に全員の分消えるので、同じテストプレイの次の出撃で、決めた武将が距離を問わず注目のまま段に出ることは無くなった（確認用。前は off のほかでは消えず、試験用ステージの上忍 ID は出撃ごとに同じなので残った）。まだ選んでいないときの選び方・カメラで選ぶ操作・ChumokuDelay と ChumokuNearDelay の値・120 と 160 の距離・反対側の段の選び方・段の位置・文・文字の大きさ・置き場所は同じで、見積もりは変わらない。コードとテストを読んだだけで、直した後の画面では確かめていない |
| 拒否の理由のうち下の文に出すもの（selection.md の `Reject.*`）と、拒否の音 | `4b7494a`（#131 の読み直し）から、サーバーの拒否（SelectionRejected）が、出撃前の画面を出さない間（ロビーのフェーズでないか、待機中の人か、タイトル画面を出している間。届く順で画面を閉じる前に呼ばれることがあるので、画面の Enabled でなく最新の PartyState で決める）に届いたら、下の文に出さず、拒否の音（Cancel）も鳴らさない。前は、リーダーが出撃ボタンを続けて押す（ダブルクリックか A を続けて押す）と、1回目で出撃を受け付けた後に2回目の `Reject.NotLobby`（ロビーにいる間だけ選べます）が届き、出撃の直後（開始のイベントシーンの間）に拒否の音が鳴り、閉じた画面の下の文に4秒残っていた。ロビーの間の拒否（準備中のステージ・ほかの人が選んだ秘計など）の文と音、特技ツリーの窓の下の文（窓が開いていれば出す）、出撃の帯に出す理由（画面が自分で決める）、文・文字の大きさ・置き場所は同じで、見積もりは変わらない。コードを読んだだけで、画面では確かめていない |
| 出撃前の秘計の欄の案内と、本人が選んだ枚の札（hikei-tokugi.md の `Selection.Hikei.Hint`・`Selection.Hikei.BadgeMine`） | `3f05891`（#144 #131）から、タッチで遊んでいる間（`Ui.isTouchInput`。Studio のテストプレイはタッチとみなさない）は出さず、ボタン表記を添えない `Selection.Hikei.HintTouch`（3枚まで）と `Selection.Hikei.BadgeMineTouch`（1枚目）を出す（上の「足した文言」）。前はスマホでも、入力の種類が Touch のとき `Ui.label` がキーボードの表記を返すので、「3枚まで。選んだ順に、戦闘中は 1・2・3 で使う」「1枚目  1」と出ていた（戦闘のタッチの操作ボタンの枚には番号もキーも無い）。タッチで遊んでいるかは、欄を作った後にも決まるので、`Ui.onTouchInputChanged` でも出し直す。キーボードとマウス・ゲームパッドで出す文・文字の大きさ・置き場所は同じで、見積もりは変わらない。コードを読んだだけで、スマホの実機では確かめていない |
| 自分の秘計の墨帯と、伏兵・爆破罠の実発火の帯の文（hikei-tokugi.md の `Hikei.*.Name`・`Keito.*.Name`・`Hikei.*.Tanbun`、hud.md の `Sumiobi.In`・`HikeiHakka.*`、実発火の札の `Hikei.Fukuhei.Name`・`Hikei.Bakuhawana.Name`、説明の `{kyoten}` に入る names.md の `Kyoten.*.Name`） | `7597980`（#182 の本文「イベント/結果/非出撃では演出を止め」）から、戦闘の出撃メンバーの間（`GekihaHyoji.isActive`。戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）から外れたら（決着でリザルトへ・イベントシーンの再生）、出している秘計の帯を、節目の帯と同じくすぐ隠し、大演出の順番の記録からも外す（`SumiobiHyoji.tomeru("Hikei")`・`DaiEnshutsuKanri.owaru("Hikei")`）。前は外れたときに止めるのが撃破の飾りと節目の帯だけで、帯は HUD と別の ScreenGui（`PlayerGui.Sumiobi`）にあって HUD を隠しても隠れないので、自分の秘計を使ってから約 1.8 秒（`Config.luau` の DaiEnshutsu 節の HikeiTime 1.5 と Kieru 0.3）の内に決着すると（首領の撃破・本陣の制圧・ソロで倒れたなど）、リザルトの幕（透明度 0.45）の下で帯が最後まで伸びて動き、それから消えた（実発火の帯も、出している間に決着すれば同じ）。今は決着の後のリザルトとイベントシーンへ持ち越さない。帯を出す条件、戦闘の間の出し方と秒数、危機と上の大演出での打ち切りは同じで、文・文字の大きさ・置き場所と見積もりは変わらない（コードを読んで書いた。直す前と直した後の画面は確かめていない） |
| 拠点制圧の知らせ（hud.md の `SeiatsuNotice.*` と、下の文の `{kyoten}` に入る names.md の `Kyoten.*.Name`） | `195d8c0`（#182 の PM判断 2026-10-29 13:45「決着後には払いだけでなく当該の戦闘専用通知ごと隠す」）から、戦闘の出撃メンバーの間（`GekihaHyoji.isActive`。戦闘のフェーズの出撃メンバーで、イベントシーンを再生していない間）から外れたら（決着でリザルトへ・イベントシーンの再生）、並びにある制圧の知らせ（消し始めていたものも）を、墨の払い・金の線・金の飛沫の飾りだけでなく枠ごとすぐ消し、大演出の順番の記録からも外す（`GekihaHyoji.onHazureru` で `HikeiNoticeController.luau` の `seiatsuKesu` を呼ぶ）。前は制圧の知らせが戦闘のフェーズを見ずに 4 秒（`Config.luau` の Hikei 節の NoticeTime）と消す 0.3 秒のまま残ったので、本陣を制圧して勝つと（通常の拠点を取ってから 4 秒の内に決着したときも）、見出しの「拠点制圧」と下の「{拠点}を制圧した」がリザルトの幕（透明度 0.45）の下に残り、大演出を出せたときは飾りも動いた。消えるまではまとめる先も残るので、窓口でその 4 秒の内に出撃し直して拠点を取ると、前の戦闘の知らせが並びの一番上へ戻り、前の拠点の名前を混ぜた「拠点制圧 ×2」（`SeiatsuNotice.TitleCount`）と2か所の下の文（`SeiatsuNotice.DetailNi`）を出しえた（コードを読んだ見込みで、直す前の画面では確かめていない）。今は決着の後のリザルトとイベントシーンへ持ち越さず、次の戦闘の制圧は新しい知らせで出す。同じ並びの秘計の知らせと上忍の軍団の知らせ（`HikeiNotice.*`・`GundanNotice.*`）は今までどおり 4 秒出し、撃破の札の枠は前から外れたときに消える。戦闘の間の出し方・秒数・まとめ方・危機と自分の秘計の帯での飾りの打ち切りと、文・文字の大きさ・置き場所と見積もりは変わらない（コードを読んで書いた。直した後の画面は確かめていない） |
| 味方軍の救援の部隊の2行目（hud.md の `Minimap.Shosai.Jotai.IdouTo` の `Minimap.Shosai.Idou.Kyuen`）と、上忍の再出撃の知らせの下の文（hud.md の `GundanNotice.Saishutsugeki.Detail` の `{saki}` に入る names.md の `Kyoten.*.Name`） | `5418364`（#134 の PM判断 2026-10-29 13:45「撤退中の部隊・単騎将は、既存の撤退フラグに従って拠点の攻める軍から除外」）から、撤退か突破で行き先へ動いている部隊と上忍（#102 の攻め先の後方を失ったときの撤退。撤退と突破は敵軍だけ）を、範囲の中にいても拠点の攻める軍に数えない。救援が要るか（耐久が救援の割合以下で、攻める軍が範囲の中にいる）も同じ数で見るので、撤退して出ていく敵軍の部隊と上忍だけがいる味方軍の拠点は救援が要る拠点にならず、味方軍の救援の部隊はそこへ「救援 → {拠点}」で向かわず、中で救援も続けない（判断が替えた「帰還 → {拠点}」か「守備（{拠点}）」などになる）。前は、たとえば試験用ステージの西を攻める Teki1 が後方の中央を取られて敵本陣へ撤退すると、西の範囲の外へ出るまで（commit の見積もりで約 3.4 秒）西が攻められているとみなされた。上忍の再起先（`Gundan.saikisakiOf`。安全は攻める軍が 0 か）も同じ数で見るので、味方軍の上忍は、撤退して出ていく相手だけがいる味方軍の通常拠点からも再出撃でき、その拠点の名前が再出撃の知らせの下の文の `{saki}` に入りうる（前は相手が範囲の外へ出るまで安全とみなさず、ほかの拠点か本陣から出た）。撤退・突破の判断と行き先、行き先に着いた後・帰り道を塞ぐ相手と戦う間・突破の拠点の中で攻める間・経路なしで待つ間の数え方と、文・文字の大きさと見積もりは変わらない（コードを読んで書いた。画面では確かめていない） |
| 守備の部隊名（hud.md の `Minimap.Shosai.ButaiName.Shubi` と names.md の `Kyoten.*.Name`） | `46eabd8`（#134 の PM判断 2026-10-29 13:45「奪回した元の防衛部隊が存在し、その拠点の守備担当を継続する場合は所属へ戻し、別の10兵を重ねない」）から、取り返した拠点で、配置でその拠点の守備を担当する防衛の部隊が生きていて、取り返した軍の部隊で、今もその拠点の守備を担当していれば、その部隊を所属の拠点兵に戻し、守備の部隊（Shubi<拠点 ID>）を作らない。前は 0.5 秒後に取った軍の首領の軍団から作ったので、伊賀1の峠のふもとを敵将2の部隊（Teki2）が取り返すと、「峠のふもとの守備」が上段の味方の部隊の交戦の相手の名前（`Minimap.Shosai.Jotai.Kosen` の `{aite}`）に入りえたが、今は Teki2 が守るので、相手は前からある「敵将2の部隊」（`Minimap.Shosai.ButaiName.Jonin`。`62fd618` から「敵将2」）になる（試験用ステージの東を Teki2 が取り返したときも同じ）。崖下の上忍のいない防衛の部隊（Teki4）は前から「崖下の守備」の名前で、前は取り返した後に同じ名前の部隊が2つになりえたが、今は1つのまま（Teki4 が倒れきったら、今までどおり首領の軍団から作る）。元の防衛の部隊がいない・方針を替えて担当をやめた・相手の軍の拠点を取ったときと、防衛の部隊の無い拠点は、今までどおり作る（上の `8ed17bf`・`9da0aae` の行）。文・文字の大きさと見積もりは変わらない（コードとテストを読んで書いた。画面では確かめていない） |
| 刃で出ている人の頭上の名札（names.md の `Character.Jin.Name`）と、大喝を受けたときの頭上の「動揺」の札（hud.md の `Senjo.Doyo`） | `c87b3ba`（#139 #141 #16）から、刃（`Characters.DEFAULT_ID`。キャラクターを選ぶ前の人も刃）は、サーバーの `KaradaService.luau` が型紙（`assets/karada/Jin.rbxmx`）から組んだ骨の体で、ロビーと出撃に出る（組めなければ前と同じ R15 の体。`2cacd0c` の前は、ほかのキャラクターは R15 の体のまま）。骨の体には頭の部品が無いので、名札（`Appearance.attachNameTag`）と「動揺」の札（`DaikatsuService.luau` の `addLabel`）は `700e7d2` の決まりで頭の骨（`Appearance.headOf`）に付き、高さに `Config.luau` の Appearance 節の BoneHeadLift（0.5 スタッド。刃の頭の骨の高さを測っていない仮の値）を足す。前は通常の出現で骨の体が出なかったので、この付け方は Studio のテストプレイで道具（`kensho/meshy-rig` の jin_bundle）が `StarterCharacter` を置いたときだけだった。同じ commit から、名札のずらし（`NafudaZurashiController.luau`）と仲間の体力バー（`NakamaTairyokuController.luau`。文字は無い）も頭を `Appearance.headOf` で引くので、刃の名札も画面の上の重なりをほどく対象に入り、仲間の画面で刃の名札の下に体力バーが出る（前の2つは頭の部品だけを見たので、骨の体の名札はずらさず、バーも出さなかった）。`68df85a`（#139 #16 #67 #120）から、刃の骨の体は手裏剣セットの行動と火遁の奥義のモーションも流すので、名札と札は行動の間も頭の骨と一緒に動く（R15 の体の行動のモーションの ID は 0 のままで、流さない）。名札の文（「刃」）・大きさ（160px・18px の太字）・見える距離（120 スタッド）と、札の文・大きさ（80×28 の `TextScaled`）・見える距離（150 スタッド）は同じで、見積もりは変わらない（コードを読んで書いた。`8cf1282` のテストプレイの画面 `docs/shots/139/2026-10-29-karada-iga1.jpg` に伊賀1の刃の骨の体の名札と仲間の体力バーが写っているが、「動揺」の札と行動の間の名札の位置は確かめていない） |
| 刃を演じるイベントシーンの役者の頭上の名札（names.md の `Character.Jin.Name`） | `72f87df`（#139 #87 #126）から、開始と決着のイベントシーンの役者の雛形（`ReplicatedStorage.Yakusha`）は、骨の体を組み終えたキャラクター（`2cacd0c` の前は刃だけ）なら `KaradaService.luau` が組んだ骨の体の写しで作り（`EventSceneService.luau` の `boneTemplateOf`）、名札を `Appearance.attachNameTag` で付けるので、刃を使って出撃したメンバーの役者（Player1〜Player4）の名札は、`700e7d2` の決まりで頭の骨に付き、高さに BoneHeadLift（0.5 スタッド）を足す。クライアントは骨の体の役者に Ninja パックの待機と歩き（`Motions.locomotionContentOf`）を流すので、名札は頭の骨と一緒に動く。前は全キャラクターの役者が Appearance の仮の見た目（R15）で、名札は頭の部品に付いた。起動の直後に骨の体を組み終える前に流したシーン（組み終えたら雛形を替えるが、替える前に写した役者はそのシーンの終わりまで）と、組めなかったときは、前と同じ R15 の仮の見た目の役者と名札である。`2cacd0c` の前は、ほかのキャラクター（酉花・石舟斎・金鬼・NPC）の役者は変わらなかった。再生中にプレイヤーのキャラクターと名札を自分の画面で隠す処理（`EventSceneController.luau` の `hideCharacters`）は、前と同じく骨の体の名札にも効く。名札の文（「刃」）・大きさ（160px・18px の太字）・見える距離（120 スタッド）は同じで、見積もりは変わらない（コードを読んで書いた。イベントシーンの画面は確かめていない） |
| 倒れた刃の頭上の名札（names.md の `Character.Jin.Name`） | `3a5b69e`（#139 の PM判断 2026-10-29 17:45「既存のダウン素材を通す段階で限定対処」）から、刃の骨の体が倒れると、サーバーの `KaradaService.luau`（`keepHeightOnDeath`）が HumanoidRootPart と char1 の Weld を HipHeight（2 スタッド）だけ持ち上げて立っていた高さに残し、その人のクライアントの `MotionController.luau`（`playDeath`）が骨の体のダウン（`68df85a` で公開した手裏剣セットのダウン。Meshy のクリップ 190 の 0.5〜2.4 秒）を流して、終わりの仰向けの姿で残す（モーションはほかの人の画面にも複製される）。頭の骨に付いた名札は、出し直すまで、地面の近くに横たわった頭の骨の上に出る（commit の Studio の記録で、ダウンの終わりの頭の骨は地面の 0.25 下）。前は体が 2 スタッド沈み、骨の休息の立ち姿のまま残ったので、名札は立っていたときより 2 スタッド低い頭の骨の上に出ていた。「動揺」の札は前から倒れたときに外す（`DaikatsuService.luau`）ので、倒れた姿には付かない。R15 の体はダウンの ID が 0 で何も流さず、前と同じく関節が外れる。名札の文・大きさ・見える距離は同じで、見積もりは変わらない（コードと commit の説明を読んで書いた。倒れた後の名札の画面は確かめていない）。`87f7b88`（#139 の PM判断 2026-10-31 13:45「見える不具合が確認できた部分だけ局所修復」）から、倒れたときの Weld の持ち上げを HumanoidRootPart が倒れたときから下りた分だけにし（サーバーと各自の画面で掛け直す）、倒れた体にも各自の画面で腰の骨の持ち上げ（`Config.luau` の Appearance 節の BoneDownMochiage の 0.7）と頭の側の起こし（BoneDownOkoshi の 18 度）を、寝ている度合いに合わせて掛ける。commit の Studio の記録では、倒れて約 0.16 秒のつま先が地面の 1.78 上から 0.03 上に、倒れて 2 秒の頭の骨が地面の 0.25 下から 0.84 上になったので、名札は倒れた直後に約2浮いて見えず、寝姿では前より約1.1 高い頭の骨の上に出る見込みである。文・大きさ・見える距離は同じで、見積もりは変わらない（コードと commit の説明を読んで書いた。名札の位置は画面で確かめていない）。`7ae50a2`（#139）から、窓の最小化や画面のロックで描いていない（PreRender が止まる）間に刃が倒れても、各自の画面が倒れたときの HumanoidRootPart の高さを Heartbeat で覚えるので、描き始めのフレームに Weld の持ち上げが 0 になってサーバーの持ち上げを打ち消すことが無くなった。前はそうした画面で体が HipHeight（2 スタッド）だけ地面に沈み、名札も描いていた画面より約2 低い頭の骨の上に出ていた見込みで、描いていた画面と同じ高さに出るようになる。文・大きさ・見える距離は同じで、見積もりは変わらない（コードと commit の説明を読んで書いた。名札の位置は画面で確かめていない） |
| 刃で出ている人の頭上の名札と、それと重なるほかの頭上の名札の名前のずらし（names.md の `Character.*.Name`・`Senjo.*`） | `299d52c`（#139 #183 #119）から、名札のずらし（`NafudaZurashiController.luau`）は、骨の体の刃の名札の画面の上の位置を、頭の骨の今のモーションを当てた位置（`Appearance.headPositionOf`。`Bone.TransformedWorldCFrame`）で求める。前は `Bone.WorldPosition` で求めていた（commit の説明はこれを休息の姿勢の位置としていたが、2026-10-30 の Studio の観測では、待機と攻撃の1段目・3段目で `TransformedWorldCFrame` との位置の差は最大 0.008 だった。ほかのモーションは測っていない）。この位置で、刃の名札とほかの名札（上忍と首領の戦場の名前、ほかのプレイヤーのキャラクターの名前）のどれを上へずらすか、どれの文字を抑えるかを決める。仲間の体力バー（`NakamaTairyokuController.luau`。文字は無い）も、名札の中心からカメラへの線の上に置く位置を同じく求める（commit の説明では、2026-10-29 の伊賀1の画面でバーが名前の行のすぐ下でなく左下へ約 60 ピクセル離れていたが、これによるものかは確かめていない）。R15 の体は前と同じ頭の部品の位置。名札の文・大きさ・ずらしの段（24 ピクセルずつ2段まで）は同じで、見積もりは変わらない（コードを読んで書いた。Studio では確かめていない） |
| 力尽きた（result.md の `Result.Reason.SoloShibo`）と、兵力が尽きた（result.md の `Result.Reason.HeiryokuZero`）と、戦況の再出撃の残り（hud.md の `BattleStatus.Saishutsugeki`・`BattleStatus.Heiryoku`）と、再出撃の保護の表示（hud.md の `Hud.Hogo.*`） | `f7226f7`（#139 #137）から、刃の骨の体が奈落へ落ちて、HumanoidRootPart が体の消える高さ（`workspace.FallenPartsDestroyHeight`）の、`Config.luau` の Appearance 節の BoneFallMargin（100 スタッド）上まで来たら（気づく前に消えていても）、サーバーの `KaradaService.luau`（`watchFall`）が体力を 0 にして、R15 の体と同じく倒れたことにする（`Humanoid.Died`）。ソロの初回死亡敗北が効いている1人の出撃では、その場で「力尽きた」の負けになってリザルトへ進み、2人以上の出撃では、落ちた位置に近い拠点からの再出撃で兵力を1使うので、戦況の再出撃の残りが減り、兵力0なら「兵力が尽きた」の負けになりうる（安全な拠点が無ければ退避地点から出して、再出撃の保護の表示を出す）。前は骨の体に首の関節が無く倒れないので、体の部品が消えた後、倒れた記録の無いまま約 5 秒（Stage 節の SaishutsugekiDelay）で出撃地点の近くから兵力を使わずに出し直され、これらの文は出なかった（commit の Studio の記録で、1人の出撃の刃はリザルトへ進まずに出し直された）。大喝の「動揺」の札は、前は体の部品と一緒に消え、今は倒れたときに外す。R15 の体（酉花・石舟斎・金鬼）は前から落ちると倒れるので変わらない。文・文字の大きさ・欄の幅は同じで、見積もりは変わらない（`Hud.Hogo.Kaijo` は前からの推定超過。コードと commit の Studio の記録を読んで書いた。直した後の2人以上の出撃の画面は確かめていない） |
| タイトル画面のクレジット（title-lobby.md の `Title.Credit`） | `e0bc177`（#138 の PM判断 2026-10-30。本人が OtoLogic の「Cheer-Crowd02-3(Short)」を Roblox に登録した）から、`Config.luau` の Kanki 節の Id に登録した素材のアセット ID が入ったので、入室したときのタイトル画面（と窓口の `ShowTitle` で出し直したタイトル画面）に、はじめるの下のクレジットがいつも出る。足した `26e757b` では Id が nil で、窓口の `SetKankiShiken` で試している間だけ出た。Id を nil に戻すと、試す間のほかは出さない。文・文字の大きさ（18px）・置き場所は同じで、見積もりは変わらない（タイトル画面の中身が1行ぶん高くなるので、高さの足りない小さい画面では中身を縮める倍率が下がりうる。上の「はみ出しの推定と対処案」）。コードとテストを読み、`4d0e7ac` で置いた #138 の Studio の撮影（`docs/shots/138/title-credit.jpg`。PC の窓の日本語の画面で、はじめるの下に1行で出ている）を見ただけで、英語の画面と小さい画面とスマホの実機では確かめていない |
| ミニマップの詳細の文（hud.md の `Minimap.Shosai.*` と、1行目と相手の名前に入る names.md の `Senjo.*`・`Kyoten.*.Name`） | `3d84eac`（#119 の PM判断 2026-10-31。本人がタブレットで、スマホと同じく右上の情報を出さないよう求めた）から、タブレット（タッチの端末で、安全な範囲の短い辺が 480 以上。`SmallScreen.isTablet`。スマホの小さい画面の判定が先）でも、詳細の2段を置ける画面でも枠ごと出さない（最後の入力の種類を見ないので、タブレットにゲームパッドをつないで PC の配置になっても出さない）。横長の 8205 通りで `5a8585e` と比べると、タブレットの大きさの 5733 通りのうち、前に通常の2段を出した 4896 通りと省スペースの2段を出した 356 通りが出さない形になり（前から置けずに出さない 481 通りは同じ）、縦長に回した 5733 通り（820×1180・744×1133 など）も、前はどれも通常の2段を出したが出さない形になる（推定）。スマホの小さい画面の 2472 通りは変わらない。ミニマップの状態の印と見ている対象の輪は出したままで、対象の選び方も同じ。PC の窓は今のまま。`f07b25e`（#119 の PM判断 2026-10-31 17:45。本人のタブレットで詳細の2段を隠す方針を、キーボードをつないだだけでは戻さない）から、タブレットの判断のタッチの端末に、タッチもキーボードもある端末のうち、この遊びの間にキーボードの無いタッチの端末だった端末（後からキーボードをつないだタブレット）と、Roblox が画面の物理的な大きさ（`GuiService.ViewportDisplaySize`）を Small と分類した端末（初めからキーボードのあるタブレットなど）を足した（`TouchControls.isTabletDevice`）。それらの端末でも、安全な範囲の短い辺が 480 以上なら詳細の2段を出さない（前はキーボードをつなぐとタブレットでなくなり、置ける画面では詳細の2段が出た）。画面の大きさごとに出すかは `3d84eac` のタブレットと同じで、Medium と分類されるタッチの画面の PC と、スマホの小さい画面の判定（キーボードの無いタッチの端末だけ）は変わらない。`2eb322a` から、窓口 `SetDeviceGiji` の模擬を off にしても、実機の記録は消さない |
| 中にいる拠点の固定札（hud.md の `KoteiFuda.*` と、1行目の names.md の `Kyoten.*.Name`） | `3d84eac` から、タブレットの固定札は、詳細の2段を出さなくなっても、詳細を出す画面と同じ決まりで置く（通常の固定札を先に試し、出さない詳細の範囲も避ける。消した詳細の空白を別の札で埋めない）。左上の秘計の枚が小さくなって空いた所に置ける画面があるので、横長の 8205 通りで `5a8585e` と比べると、タブレットの 5733 通りのうち 331 通り（幅 1040〜1320 のあたり。1280×742 の Android タブレットなど）で、戦況の右（`TopRight`）から戦況の真下の左（`BelowStatusLeft`）へ移る。固定札を出すか、通常の形か省スペース版か、縮める倍率はどの大きさでも変わらず、縦長に回した 5733 通りは置き場所も変わらない（推定）。形と大きさが同じなので、見積もりは変わらない。`f07b25e` から、キーボードをつないだタブレットなど（上のミニマップの詳細の行）もタブレットになるので、タッチで遊んで操作ボタンを出す間（タッチの配置）は、固定札をタブレットと同じ所に置く。キーボードやマウスで遊んで PC の配置になる間の固定札は、`TouchLayout.pcKoteiFudaOf` に tablet を渡さないので変わらない |
| タッチの秘計の枚の名前と「済」（hikei-tokugi.md の `Hikei.*.Name` と hud.md の `Hud.HikeiSumi`） | `3d84eac`（#119 の PM判断 2026-10-31。本人がタブレットで、左上の秘計の枚が大きく戦場を覆うと報告した）から、タブレットの秘計の枚は、通常の枚に倍率を掛けた大きさより小さくなる画面（倍率が 88/140（約0.629）より大きい画面。横長の 5733 通りのうち 5605 通り、縦長に回した 5733 通りのうち 3420 通り）で、実際の画面のピクセルの 88×56px の小さい枚になり、名前を 20px の太字で幅 72px の欄に、「済」を 14px の太字で幅 26px の札に出す（前は大きい画面で 140×96px の枚、名前は 32px・幅 124px、「済」は 18px・幅 30px がそのまま出ていた）。英語の名前は Taunt のほかが欄を超える見込みで、`Hikei.Fukuhei.Name` にも推定超過の印を付けた（上の「はみ出しの推定と対処案」）。同じ commit で、左上の枚が狭まった画面の秘計の知らせの並びは左へ広がる（横長の 81 通り、縦長の 564 通り。744×1133 は欄が約287px から約294px）が、狭まる画面は無いので、知らせの並びの3つの幅の見積もりは変わらない。連続撃破の札の置き場所と倍率も変わらない（推定）。`f07b25e` から、キーボードをつないだタブレットなど（上のミニマップの詳細の行）もタブレットになるので、タッチで遊んで操作ボタンを出す間（`TouchControls.isActive`。PreferredInput が Touch）は、同じ画面の大きさで小さい枚になる（前は 140×96px の枚に倍率を掛けた大きさで出た）。キーボードやマウスで遊ぶ間は操作ボタンを出さず、PC の秘計の枚で出すのは変わらない |
| 骨の体で出す上忍と首領の頭上の名札（names.md の `Senjo.*`） | `0e61498`（#143）から、骨の体を組み終えたキャラクター（`KaradaService.readyBodyOf`。`c9931a3` の窓口 `SetKaradaDaiyaku` の代役を含む）の上忍と首領の個体は、R15 の仮の見た目の代わりに組んだ体の写しで出し（`JoninKotaiService.luau` の `honeTemplateOf`）、名札を前からの `Appearance.attachNameTag` で付けるので、名札は `700e7d2` の決まりで頭の骨に付き、高さに BoneHeadLift（0.5 スタッド）を足す。名札の文は前と同じく出すたびに `Appearance.setNameTagText` で書く戦場の名前で、下の軍の色の体力バーと見える距離（`Config.luau` の Jittaikaken 節の DisappearRadius）も同じ。名札のずらし（`NafudaZurashiController.luau`）は `c87b3ba` から頭を `Appearance.headOf` で引くので、骨の体の個体の名札もずらす対象に入る。骨の体の個体は軍の色で塗らないので、敵味方は名札の文（敵将・味方将などの頭の表記）と体力バーの色と予備動作の光で見分ける。立っているところで倒れたら、その場の地面に仰向けに寝かせて消すまで残す（`Hanno.nekasu`）ので、名札は地面の近くの頭の骨の上に出る見込みである。`2cacd0c` の前は型紙が刃（`assets/karada/Jin.rbxmx`）だけで、上忍と首領のキャラクターに型紙が無いので、通常の出撃では前と同じ R15 の体と頭の部品の名札で、骨の体になるのはテストプレイで代役を入れた後に出す個体だけだった（`2cacd0c` からの味方首領 ハヤテは次の行）。名札の文・大きさ（160px・18px の太字）は同じで、見積もりは変わらない（コードを読んで書いた。画面では確かめていない）。`3966df3`（#143）から、骨の体の個体は反応の状態が変わると、骨の体の下忍と同じ刃の骨の体の写しを流す（のけぞり・吹き飛び・打ち上げはのけぞりの写しを頭から、倒れている間はのけぞりの写しの終わりの姿で止め、起き上がりは起き上がりの写し。`Motions.BoneGenin`）ので、名札はその間、モーションの頭の骨と一緒に動く。前は反応の間も待機の姿のままで、名札は待機の姿の頭の骨の上に出ていた。文・大きさ・見える距離は同じで、見積もりは変わらない（コードと commit の説明を読んで書いた。名札の位置は画面で確かめていない） |
| 酉花・石舟斎・金鬼で出ている人の頭上の名札（names.md の `Character.Torika.Name`・`Character.Sekishusai.Name`・`Character.KanaOni.Name`）と「動揺」の札（hud.md の `Senjo.Doyo`）、味方首領 ハヤテの個体の頭上の名札（names.md の `Senjo.*`）、それらのイベントシーンの役者の名札（names.md の `Character.Hayate.Name` など） | `2cacd0c`（#141 #142 #143）で型紙（`assets/karada` の `Torika`・`Sekishusai`・`KanaOni`・`Hayate`・`GeninIga`・`GeninKoga`・`GeninFuma`・`GeninSaika`。メッシュとテクスチャはアップロード済み）を足したので、`src/` を変えずに次が骨の体で出る（組めなければ前と同じ R15 の体）。酉花・石舟斎・金鬼で出ている人は、刃（上の `c87b3ba` の行）と同じく、名札と「動揺」の札が頭の骨に付き、高さに BoneHeadLift（0.5 スタッド。キャラクターごとに測っていない仮の値）を足し、名札のずらしと仲間の体力バーの対象になり、モーションの間は頭の骨と一緒に動く。味方首領 ハヤテの個体（`Stages.luau` のどのステージも `mikatagun`）は、代役なしで骨の体の写しで出て、戦場の名前の名札（味方首領 ハヤテ）が頭の骨に付き、軍の色で塗らない（上の `0e61498` の行）。敵将・味方将・敵首領は試験用の NPC で型紙が無く、前と同じ R15 の体と頭の部品の名札である。イベントシーンの役者は、組み終えた後のシーンで、ハヤテと、酉花・石舟斎・金鬼で出撃したメンバーの役が骨の体の写しになり、名札が頭の骨に付く（上の `72f87df` の行）。下忍もクランの骨の体で出るが、頭上の表示を出さない。名札の文・大きさ（160px・18px の太字）と札の文・大きさ（80×28 の `TextScaled`）は同じで、見積もりは変わらない（コードを読んで書いた。`76570cf` の `docs/shots/141/2026-11-01-torika-honban.jpg` に酉花の名札、`docs/shots/143/2026-11-01-hayate-honban.jpg` に「味方首領 ハヤテ」の名札と体力バーが写っているが、「動揺」の札と役者の名札は確かめていない） |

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
| はみ出しの対処 | 上の対処案のどれを採るか。秘計の名前の短い訳を採るか。ミニマップの札2つ・伊賀1・敗北確認の名前・名札の2行目は、PM判断（2026-10-19 09:45）で短い案を仮採用した（上の「PM判断（2026-10-19 09:45）の仮採用」。落石地点の名札の2行目は `80a30e3` で日本語が替わって短い案をやめ、PM判断（2026-10-24 17:45）で短い訳の Cuts enemy supply を採った。下の「判断の記録」の「落石地点の名札の英語」）。孤立したときの拠点の名札の2行目は、PM判断（2026-10-19 10時）で折り返しを仮採用した（上の「PM判断（2026-10-19 10時）の仮採用」）。PM判断（2026-10-21 11:50）で、Guarding・Ambushers・予備兵の区切りの「, 」は採らず、英語の操作の案内は操作の単位で2行に折り返す仮の方針にした（上の「対処案」）。PM判断（2026-10-22 13:45）で、狭まる幅の知らせは短い訳と最大2行を先に比べ、固定札は長い見出しを先に短くする順にした（下の2つの行） |
| 名札の孤立の直し方 | PM判断（2026-10-19 09:45）で、名札の2行目も印に数え、軍の Forces を省き、孤立は色だけにせず文で残すことにした。孤立したときの拠点の2行目は、短い案でも 12px で約192〜196px で収まらない見込みなので、PM判断（2026-10-19 10時）で、孤立したときだけ Isolated を別の行へ折り返す案を仮採用した（通常時は2行のまま）。名札の高さ（約50px は試す目安）と余白は、英語を出す段階で実画面で測って決める（12px 未満への縮小と、全部の名札を一律に広げることは先にしない）。`ead10a9`（#182）から固定札の孤立は1行目の右端の札（hud.md の `KoteiFuda.Jotai.Koritsu`）になり、固定札の2行目には Isolated を書かないので、この直しは名札だけに当てる（固定札の英語は下の「固定札の英語の1行目と2行目」）。名札の2行目の Key は今のまま（孤立したら「 孤立」を足す形）で、固定札と同じく孤立なしと孤立ありの状態のテンプレートに分けるかは、英語の表示を入れるときに決める |
| 推定超過の確かめ | 推定超過の印（英語 73、日本語 20）は、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない。英語は表示の仕組みが入った後に測り、日本語の墨帯の短い一文（`Hikei.*.Tanbun`）と実発火の説明（`HikeiHakka.Setsumei.*`）などは今の画面で測れる（前に例にした `Minimap.Shosai.Shiki.Jonin` は `0713a02` で消えた）。測った値は「見積もり」の表の実測の幅の列に書き、印を見直す |
| 戦場の名前の英語 | `54b5fc5`（#119）の戦場の上忍と首領の名前の表記（Allied Jonin・Enemy Jonin・Allied Commander・Enemy Commander）は開発の訳案である。頭上の名札（160px・18px）に、敵首領の Enemy Commander（約166px）と味方首領 ハヤテの Allied Commander Hayate（約232px）が入らない見込みで、名札を中身の幅にするか、2行にして表記と正式な名前を分けるかを決める（首領の見直すときの候補の Warlord なら Enemy Warlord は約132px で収まるが、首領の訳を全部替えることになる）。`31b71bc`（#119）から首領の名前はミニマップの詳細の首領の段の1行目（約184px）にも出し、◆ Allied Commander Hayate（約199px）は札が無くても入らない見込みなので、名札と合わせて決める |
| 縦書きの撃破の英語 | `8386c6d`（#182）の PC の縦書きの「撃\n破」は、英語の KOs を縦に積めない。英語では横書きにして数字の右か下に置くか、文字を90度回して縦の箱に入れるかを決める |
| 上忍の再起の画面の英語 | `ed7399d`（#181）から画面では再起を「再出撃」と書くので、英訳案をプレイヤーの再出撃と同じ Respawn 系（{name} respawned・Awaiting respawn・Can't respawn）にした（開発の訳案）。プレイヤーの再出撃と同じ語でよいか、再起の Rally（{name} rallied など）に分けるか。札の退避中の Withdrawn は札の 64px を超える見込みで、短い案は Away |
| 拠点制圧の知らせの英語 | `557d1a9`（#182）の拠点制圧の知らせは、英語で名前を2つ並べると、どの幅でも知らせの1行を超える見込みである（Captured Foot of the Pass and Fuma Main Camp で約319px）。英語では並べる名前を1か所にして残りを数で書く（Captured Foot of the Pass and 1 more で約252px。約294px と 667×375 の約263px には収まるが、560×320 の約210px は超える。`DaiEnshutsu.luau` の SEIATSU_NAMES を言語で替える）か、名前だけを末尾で切るかを決める。見出しを Base Captured ×{count} と数で形を変えない形にしたのは開発の訳案で、この見出しは約210px を超える見込み（短い案は Captured ×{count}） |
| タッチの「済」の札の英語 | `57790bb`（#182）のタッチの秘計のボタンの「済」の札は、「済」1字に合わせた幅（文字の大きさ＋12px）で、英語の Used が入らない見込みである。PC のキーの札と同じく文の幅で札の幅を決めるか、英語では別の印にするかを決める |
| 狭まる画面の知らせの英語 | PM判断（2026-10-22 11:45）で、タッチの配置で狭まる秘計の知らせの並び（667×375 の約263px、560×320 の約210px）でも数え直し、約210px だけを超える見込みが英語で7か所と日本語で3か所、約263px から超える見込みが英語で1か所（`HikeiNotice.Kigengire`）と日本語で2か所になった（推定。上の「秘計の知らせの並びの幅」）。PM判断（2026-10-22 13:45）で、短い訳と、意味を落とさない最大2行の案を先に比べ、操作やほかの通知に被るときだけ配置を見直す順にした。上の「狭まる幅の短い訳と2行の案」の仮案（短い訳 5行、短い訳と2行 2行、2行 5行）を採るか、2行の分かれ目を訳文に書くか自動の折り返しに任せるかを、英語を出す段階で決める。2行の知らせは約8px 高くなり、タッチの配置の多くの画面で部隊の詳細との間が Gap より約2px 狭まるが、重ならない見込みである（推定）。英語を出すときに2行の知らせの高さと下の部品との間を測り、接するか、操作やほかの通知に被るなら配置を見直す |
| 固定札の英語の1行目と2行目 | `ead10a9`（#182）の固定札は、英語の状態の札（Isolated 約61px・Granary 約58px）で1行目の名前の欄が狭まり、通常の形では Foot of the Pass・Fuma Main Camp、省スペース版では Upriver のほかの名前の末尾が切れる見込みである。2行目は Allied/Enemy Durability（約118〜122px）が長く、通常の形では耐久のゲージを置く間（40px）が残らず、英語ではゲージが出ない見込みで、120/120（`dafcd92` から両軍の本陣）は 13px に縮める。省スペース版の2行目は 12px でも入らない。PM判断（2026-10-22 13:45）で、拠点の名前・軍・状態の札・耐久の数とゲージを優先し、長い見出しを先に短くする順にした（名前の末尾の省略は許し、札と耐久の数は消さない）。仮案は英語の見出しを `{gun}` だけにする形（上の「固定札の英語の優先順」）で、採るかと、見出しを省いた形で数とゲージを耐久と読めるかと、末尾を切った省スペース版の名前で拠点を見分けられるかは、英語を出す段階で実画面を見て決める。英語でゲージが消える見込みは未解決である（仮案で出るのは推定だけ） |
| 詳細の兵力の語 | `0713a02`（#119 の PM判断 2026-10-22 15:54）のミニマップの詳細の「兵力 {N}」（hud.md の `Minimap.Shosai.Heiryoku`）は、軍団の残兵力（現在兵と予備兵の合計）である。英語は開発の訳案で Troops にした（総兵力の Total Troops・予備兵の Reserve Troops と同じ系統。再出撃の残りの Respawns は使わない）。部隊1つの兵数と読まれるなら（PM判断の見直しの条件の「数が部隊兵数と混ざる」）Strength にするかを決める（Strength は Troops より長く、3桁の兵力と Morale 100 で 14px の3行目にぎりぎり。推定）。日本語の「兵力」は `CONTEXT.md` では再出撃の残り回数の語で、残兵力と総兵力の _Avoid_ にも兵力があるので、`CONTEXT.md` の定義を直すか、画面の語を替えるかも決める（PM判断の画面の文は、この下書きでは変えていない） |
| 墨帯の説明 | `8688a48`（#182）の墨帯のカットインの説明は、出撃前の秘計の欄と同じ文を1行で出し、英語も日本語も8つとも、狭いタッチの配置で末尾が切れる見込みだった。#182 の `4b32085`（PM判断 2026-10-22 17:45 の次作業の1つ目）で、日本語は帯に入る演出専用の短い一文（hikei-tokugi.md の `Hikei.*.Tanbun`）になり、前の「帯の短い説明か、帯の末尾の省略か」は、日本語では短い説明で決まった（落石の末尾の一本道の秒数も残る）。日本語の短い一文は、決まり（全角1倍）では狭いタッチの配置の一部で切れる見込みが残るが、Studio に近い見積もりでは兵糧庫の4通りだけ、`a889db1` の描画に合わせた見積もりでは兵糧庫の 12 通りだけが切れる（Studio でも 560×240 で兵糧庫が欄を超えた。#182 の 22時台の報告）。英語の訳案（開発の訳案）は8つともタッチの配置の 31〜878 通りで切れる見込みで、30字台の短い訳（上の「対処案」。どの画面にも入る見込み）を採るか、英語では帯の末尾の省略を許すか（全文は出撃前の秘計の欄で読める）を決める。短い訳は、伏兵の足元・兵糧庫の孤立しない効果・大喝の周りなど、日本語の短い一文の一部を省く |
| 墨帯の朱の印の英語 | `8688a48` の秘計の帯の朱の印「秘計」（hud.md の `Sumiobi.In`）は、縦に2字を積む 40×56px の印で、英語の Stratagem（約84px）が入らない。英語では印を中身の幅にして横書きにするか、字の無い朱の印にするか（秘計の名前と説明で秘計と読める）を決める（`Hud.GekihasuTate` の縦書きの撃破と同じ問題） |
| 実発火の帯の英語 | `f842cd1`（#182 の PM判断 2026-10-22 18:47）の伏兵・爆破罠の実発火の帯の大きい文字（hud.md の `HikeiHakka.Mei.*` の奇襲開始・罠が炸裂）は、英語の訳案（Surprise Attack・Trap Detonated。開発の訳案）と札の秘計の名前（Ambush・Blast Trap）を並べると、1280×720 でも帯の右端を越える見込みである（名前の段は縮めず、末尾も切らない）。短い訳（Ambush!・Trap Sprung）は、札の秘計の名前と語が重なるか、炸裂の強さが弱まる。英語では札を名前の段から外すか、短い訳にするかを決める。爆破罠の説明（`HikeiHakka.Setsumei.Bakuhatsu`）は拠点の名前で長くなり、短い訳でも狭いタッチの配置で切れる見込みなので、英語では名前の無い形（`HikeiHakka.Setsumei.BakuhatsuNoName`）にするかも決める |
| 突撃の英語 | `d2035c6`（#181 の PM判断 2026-10-22 18:42）の札の突撃（hud.md の `Minimap.Shosai.Fuda.Gundan.Totsugeki`）は、ほかの札（Regrouping・Withdrawn。`a02297d` の前は帰還の Returning も）と同じ様子の形の Charging にした（開発の訳案。glossary.md の突撃）。札の 64px を約1px 超える見込みで、短い案は Charge（Assault も入る）。玉砕・特攻（`CONTEXT.md` の突撃の _Avoid_）に当たる語は採らない。単騎は今の画面に出ない（glossary.md の単騎） |
| 増援の英語 | `a02297d`・`c62fef9`（#181 の PM判断 2026-10-23 00:38）の増援の部隊名「{上忍の名前}の増援」（hud.md の `Minimap.Shosai.ButaiName.Zoen`）は、上忍の部隊名（{jonin}'s Unit）と同じ形の {jonin}'s Reinforcements にした（開発の訳案。glossary.md の増援。`62fd618` から上忍の部隊名は名前だけになったが、増援の部隊名は日本語も英語も変えていない）。救援（Relief）・予備兵（Reserves）・再編（Regroup）とは別の語にし、援軍・援兵（`CONTEXT.md` の増援の _Avoid_）に当たる語は採らない。英語は「◆ 」付きで約250px で、札が無くても詳細の1行（約184px）を超える見込みである（推定）。上忍の名前を省いた ◆ Reinforcements（約129px）にするか（走る間は2行目の Joining → {jonin} で合流先が読めるが、上忍の撃破の後は誰の増援か読めない）、札を部隊名の行から外して上忍の名前の末尾を切るかを決める。`31b71bc`（#119）から走る間の増援の部隊は詳細の段に出ないので、1行目の幅の課題は無くなり、増援の印を外した部隊の名前が交戦と迎え撃ちの相手に入るときの長さだけが残る |
| 敵将の撃破の知らせの英語 | `fb600bc`（#138 の PM判断 2026-10-23 20:10）の「{name}を撃破！」（hud.md の `GundanNotice.Uchitori.Title`）は、数の KOs でなく、勝敗の理由の討ち取るの defeat で Defeated {name}! にした（開発の訳案）。ほかの軍団の知らせ（{name} withdrew・{name} retreated）と語順が違う（名前が先の {name} defeated! は、名前が撃破した側にも読める）。見出しの語順をそろえるか（Enemy Jonin 1 Defeated! のような見出しの形など）を決める。台詞の「敵将、討ち取った！！」は台詞の表（#14）で訳す |

## 判断の記録

「決めること」から外した項目と、PM判断の日付と結論である。
前の PM判断（2026-10-18 の用語の仮採用と、2026-10-19 09:45・10時のはみ出しの仮採用）は、glossary.md と上の「はみ出しの推定と対処案」にある。

| 決めたこと | PM判断 | 結論 | 直した先 |
|---|---|---|---|
| 兵力差の日本語 | 2026-10-21 | 画面上部の「兵力差 +N」（hud.md の `BattleStatus.Sa`。`08d6b03`）の「兵力差」を採る。`CONTEXT.md` の総兵力の _Avoid_ にあった一律の禁止をやめ、兵力差を、総兵力の差（味方軍の総兵力 − 敵軍の総兵力）を画面で短く書く語として定義した。再出撃の残り回数（兵力）の差には使わない。古い再出撃の回数との取り違えは、語を禁じる代わりに、総兵力と「再出撃 残り」を書き分けて防ぐ。日本語の画面の文はこの整理では変えない | `CONTEXT.md` の総兵力と兵力差、glossary.md の兵力差、hud.md の `BattleStatus.Sa`（`2a0f0a5` で画面に出なくなり、hud.md から消した） |
| 万の丸めの英語 | 2026-10-21 | 英語の大きい数は、万でなく k で書く下書きを採る。10万（ManMin）以上を千の位で切り捨てて「~{N}k」（~120k）と、近い数と分かる形で書く。丸めは表示だけで、兵力差は丸める前の整数から求め、小さい差と符号は丸めない。10万より小さい数（今の数百〜数千）は整数のまま | hud.md の `BattleStatus.Man`・`BattleStatus.Sa`（`2a0f0a5` で消した）と「総兵力と兵力差の数の書き方」 |
| 兵力差・再出撃の残り・予備兵の英語 | 2026-10-21 | 兵力差は Troop Gap、再出撃の残りは Respawns Left、予備兵は Reserve Troops（短い欄では Reserves）を比べる起点にする。PM判断（2026-10-18）で兵力（再出撃の残り回数）に仮採用した Reserves は、Respawns に直して用途を分ける（再出撃は Respawns 系、予備兵は Reserves 系）。Standby・Spare は会計の語として増やさない | glossary.md の兵力・予備兵・兵力差と「兵の数と再出撃の数の読み分け」、hud.md の `BattleStatus.Heiryoku`・`BattleStatus.HeiryokuNone`・`Minimap.Shosai.Heisu.*Yobi`（`0713a02` で消した）・`HikeiNotice.Failure.NoYobihei`、result.md の `Result.Reason.HeiryokuZero` |
| 「操作」の札とゲームパッドの表記の英語 | 2026-10-21 11:50 | 「{key} 操作」を {key} Controls、「十字キー下」を D-Pad Down にする開発の訳案を、仮訳として採る。英語の表示の仕組みを先に入れる指示ではなく、下書きの中の扱いを決めるもの | hud.md の `Hud.SosaFuda`・`Input.Label.Sosa.Gamepad` |
| 英語の操作の案内の幅 | 2026-10-21 11:50 | 左下の枠（460px）を超えてよいとは扱わない。実描画で収まらなければ、操作の単位（「ボタン表記 操作の名前」の組）で2行に折り返すことを仮の方針にする。文字を縮めず、操作を消さない。英語の実画面の幅と、2行のときの保護の表示・台詞・固定札との重なりは、表示の仕組みが入った後に測る。2行で戦場や操作を覆うなら、配置を比べ直してから短い語を決める（見直しの条件） | hud.md の「操作の名前とボタン表記」、上の「はみ出しの推定と対処案」の `Input.Hint.*`（操作の案内の行） |
| 短い案の用語と区切り | 2026-10-21 11:50 | ガードの Guard と紛れる Guarding（`Minimap.Shosai.Jotai.BobiAt`）、伏兵部隊の用語を替える Ambushers（`Minimap.Shosai.ButaiName.Fukuhei`）、予備兵の区切りを替える「, 」（`Minimap.Shosai.Heisu.PlainYobi`）は今は採らず、Defending {ikisaki}・Ambush Unit・「/」のままにする。要るときは、行き先など変わる部分の折り返しを先に検討する | 上の「対処案」（3か所の見込みを折り返しなどに替えた。`Minimap.Shosai.Heisu.PlainYobi` は `0713a02` で消した）、glossary.md の伏兵部隊 |
| 推定の幅と実測の幅 | 2026-10-21 11:50 | 推定の幅と実測の幅を分けて扱う。推定だけで幅を超えるものは推定超過と書き、日本語の士気と上忍の体力の行（`Minimap.Shosai.Shiki.Jonin`）も、TextBounds と TextFits で確かめるまでは描画の不具合と確定しない | 上の「はみ出しの推定と対処案」（はみ出し注意の印を推定超過に改め、「見積もり」の表を推定の幅と実測の幅の列に分けた）と、各ファイルの備考の印 |
| 秘計の知らせの並びの幅 | 2026-10-22 11:45 | 幅の数え直しを採る。今の配置の約263px（667×375）と一番狭い約210px（560×320）を分けた推定として文書だけを直し、古い約294px で収まる扱いを残さない。変わった通知欄と該当の Key だけを整理し、実測と推定を分けて書く。英語の表示の仕組みと LocalizationTable はまだ作らず、文書の直しは日本語の HUD とゲーム性の直しより後にする。今回の数え直しは、英語の実装と実機の確認の完了には数えない | 上の「秘計の知らせの並びの幅」「見積もり」「対処案」、hud.md の「秘計の知らせ」「上忍の一時退避と再出撃の知らせ」「拠点制圧の知らせ」「撃破の表示」 |
| 固定札の2行目の Key | 2026-10-22 11:45 | 意味を持つ一文か状態のテンプレートを Key にし、変わる値は名前付きの差込変数にし、色は表示側で付ける案を仮採用する。語順を日本語の断片の連結に固定しない。既存の語と安定した Key は、要る所のほかは変えない | hud.md の「中にいる拠点の固定札」の `KoteiFuda.*`（`ead10a9` の組み方に合わせて6行を足した。名札の `Label.Kyoten.Detail.*` の Key は変えていない）、上の「英訳案の書き方」 |
| 狭い英語の知らせと固定札の対処の順 | 2026-10-22 13:45 | 新しく増えた幅課題は、まず短い訳と折り返しの文書案で整理する。知らせは意味を落とさない最大2行の案を先に比べ、操作やほかの通知に被るときだけ配置を見直す。固定札は拠点の名前・軍・状態・耐久の数とゲージを優先し、長い見出しを先に短くする。名前の末尾の省略は許すが、孤立・兵糧庫や耐久の数を黙って消す案は採らない。英訳の長さに合わせて日本語の HUD を広げたり、全体を縮めたりしない（苦戦や拠点の状態を読めることを先にし、戦場の見やすさを損なわない）。固定札のゲージが消える見込みは未解決として残す。直すのは日本語の HUD とゲーム性の直しより後で、英語の表示の仕組みと LocalizationTable はまだ作らない | 上の「狭まる幅の短い訳と2行の案」「固定札の英語の優先順」「対処案」「まとめて効く直し」、hud.md の「秘計の知らせ」「上忍の一時退避と再出撃の知らせ」「拠点制圧の知らせ」「中にいる拠点の固定札」 |
| 落石地点の名札の英語 | 2026-10-24 17:45 | 落石地点の名札の2行目（hud.md の `Label.Rakuseki.Detail`。日本語は「道を塞ぎ、敵の兵站を切る」）の英訳案は、短い訳の Cuts enemy supply を採り、このために名札の高さは増やさない。名札は短くし、岩と落石の名前（1行目の Rockfall Point）で分かる内容を繰り返さず、戦術の上で大事な敵の兵站を先にする。道を塞ぐ説明は、秘計の説明（hikei-tokugi.md の `Hikei.Rakuseki.Description`）の側に残す。`80a30e3` で日本語に合わせた Blocks the road, cuts enemy supply（12px でも約222px で推定超過）と、読点の後ろで2行に分けて名札を高くする案は採らない。14px で約137px などの幅は推定で、英語の表示を入れるときに、実際の字体とスマホの画面で切れずに読めるかを確かめる。英語の表示の実装と公開はこの判断に含めず、今の日本語の直しの優先順位も変えない。墨帯の短い一文（`Hikei.Rakuseki.Tanbun`）の英語は、この判断に含めない（上の「決めること」の「墨帯の説明」） | hud.md の「拠点と秘計の地点の名札」の段落と `Label.Rakuseki.Detail`（推定超過の印を外した）、上の「はみ出しの推定と対処案」「見積もり」「対処案」「PM判断（2026-10-19 09:45）の仮採用」「直した文言」 |
| 落石の秘計の説明の短い訳 | 2026-10-24 18:30 | 名札の Cuts enemy supply は変えない。秘計の説明（hikei-tokugi.md の `Hikei.Rakuseki.Description`）の対処案の短い訳は、道を塞ぐことと敵の兵站を切ることの両方を残す形（Rocks block the road and cut enemy supply until the battle ends …）に直す。短い名札は重複を減らし、秘計を選ぶ説明では画面がどう変わるかが分かるところまで省かない | 上の「対処案」の `Hikei.Rakuseki.Description` の行（英訳案の列は変えない） |

どれも対訳の下書きの判断で、英語の表示を入れたことにも、実画面で確かめたことにもしない。
2026-10-21 11:50 の4つは文書の上の仮裁定で、本人の確認・英語の表示の実装の完了・実機の確認には数えない。
2026-10-22 11:45 の2つも文書の上の仮裁定（PM の判断で、本人の決定ではない）で、英語の表示の実装の完了・実機の確認には数えない。
2026-10-22 13:45 も文書の上の仮方針（PM の判断で、本人の決定ではない）で、実画面の合格の判定ではない。
見直しの条件は、英語を実際に描いて収まらないか意味が崩れるときに、操作や情報を消したり一律に縮めたりする前に、折り返しと配置を比べることである。
#119 の PM判断（2026-10-22 15:54）と #182 の PM判断（2026-10-22 15:37・15:47）は日本語の画面の判断で、`0713a02`・`8688a48` の英訳案（兵力の Troops・朱の印の Stratagem）と、墨帯の説明の扱いは決めていない（開発の訳案。上の「決めること」）。
2026-10-22 13:45 の見直しの条件は、英語を入れたときに読める下限で収まらないか、状態を取り違えるか、操作や戦場を隠すときである。
2026-10-24 17:45 も文書の上の仮裁定（PM の判断で、本人の決定ではない）で、英語の表示の実装・公開と、実画面の合格の判定には数えない。
2026-10-24 17:45 の見直しの条件は、実際の表示で収まらないか、道を塞ぐ効果が利用者に伝わらないときで、そのときは文言を見直す。
2026-10-24 18:30 も文書の上の仮裁定（PM の判断で、本人の決定ではない）で、英語の表示の実装・公開はしない。幅は推定のままで、見直すのは英語を入れる段階で実際の字体と表示の幅で収まらないときである。
「決めること」の拠点の名札の表示名（試験用ステージの拠点にも名前を持たせるか）は、#181 #180 の `dddeaa4` で試験用ステージの拠点に名前が付いたので外した（開発の直しで、PM判断の記録ではない）。
#182 の PM判断（2026-10-21 06:54）を入れた `2a0f0a5` から、兵力差は画面に出さない。
兵力差・万の丸め・予備兵の3つの判断は、総兵力の数・再出撃の残り・予備兵の訳と、兵力差をまた画面に出すときの決まりとして残す（兵力差の日本語は、窓口 `SetSoheiryoku` の返す文にも使う）。
桁の境目と正・負・同数の幅は推定で数えたが、英語の実際の幅の合格は、英語を実際に描いてから決める。
短い語が別の兵の数と読み違えられるか、近い数どうしの表示から差が読み取りにくければ、値を変えずに語と桁の書き方を見直す。
2026-10-21 11:50 の「操作」の札とゲームパッドの表記の英語と、英語の操作の案内の幅の2つは、#182 の `2d0e33b`（PM判断 2026-10-22 18:46）で案内と札が画面から消えたので、当てはまる行が無い（判断の記録として残す。「決めること」の2行の操作の案内の重なりは外した）。案内をまた画面に出すときは、この2つから見直す。
#182 の PM判断（2026-10-22 17:45・18:46・18:47）、#181 の PM判断（2026-10-22 18:42・18:46）、#89 の PM判断（2026-10-22 18:41）、#134 の PM判断（2026-10-22 18:41 ごろ）、#136 の PM判断（2026-10-22 18:39）、#138 の PM判断（2026-10-22）は日本語の画面とゲーム性の判断で、`4b32085`・`f842cd1`・`d2035c6` の英訳案（墨帯の短い一文・実発火の帯・補充の帰還の知らせ・突撃）は決めていない（開発の訳案。上の「決めること」）。
#181 の PM判断（2026-10-23 00:38「補充へ帰らず、増援が将へ駆けつける」）と #99 の PM判断（2026-10-23）も日本語の画面とゲーム性の判断で、`a02297d` の増援の部隊名の英訳案（{jonin}'s Reinforcements）は決めていない（開発の訳案。上の「決めること」の増援の英語）。
「決めること」の補充の帰還の知らせの英語（Regroup 系か、画面の語の補充に寄せるか）は、`a02297d` で知らせが画面に出なくなったので外した（開発の直しで、PM判断の記録ではない。前の案は上の「消した文言」に残した）。知らせをまた画面に出すときは、そこから見直す。
#181 の PM判断（2026-10-23 07:33「増援が本当に駆けつける」と、2026-10-23 00:38 の続き「合流を待つ将の永久停止…がないこと」）、#89 の残件、#99 の PM判断（2026-10-23「壁・道の障壁・永続落石を抜けない」）も日本語の画面とゲーム性の判断で、`fc8a07c`・`441f09e`・`28d9f26`・`83eadcb`・`56ef62a` は新しい文と英訳案を足していない（`441f09e` の迎え撃ちと救援の2行目は、前からある英訳案の Intercepting → {ikisaki}・Relieving → {mokuhyo}）。
#89 の PM判断（2026-10-23「攻撃される側を1人に限定しない」）もゲーム性の判断で、`66642e8` は新しい文と英訳案を足していない。#182 の `262262d`（10/22 の気づき）と #99 の `fb55533`（#179 の報告の残件）は開発の直しで、PM判断の記録ではない。
#181 の PM判断（2026-10-23 11:45「増援として移動中の兵は、敵味方共通で合流を優先し、近くのプレイヤーや他部隊を自発的に追って攻撃しない」）と、#182 の PM判断（2026-10-23 11:45「実発火の見せ場を通常の苦戦で消さない」）もゲーム性と日本語の画面の判断で、`160a4f4`・`69730b7` は新しい文と英訳案を足していない。#99 の `2b80277`・`be5670b`・`4e211de`（#99 の残件）と、#102 #181 の `3e0e382`（`441f09e` の Studio で見つけた不具合を、#181 の PM判断 2026-10-22 18:42 に沿って直した）は開発の直しで、PM判断の記録ではない。
#102 の PM判断（2026-10-23 13:45「近くに実体のある将と兵が互いを攻撃できる形へ」と、その見直し条件「視界の出入りで無敵化」）もゲーム性の判断で、`aece9f2`・`b2269b6` は新しい文と英訳案を足していない。#99 の `4a4706e` と #181 の `95a7b2e`（どちらも残件）は開発の直しと確かめるための記録で、PM判断の記録ではない。
#181 の PM判断（2026-10-23 15:45「増援の移動だけ Zoen.Speed を16→24の仮値へ」）と #99 の PM判断（2026-10-23 15:45「落石を部隊データだけが通り抜ける残件」）もゲーム性の判断で、`30d03fe`・`d538dd8` は新しい文と英訳案を足していない。#102 の `b5fcbb9`（PM判断 2026-10-23 13:45 の見直し条件「兵や将が棒立ち」）と #99 の `1ca9846`（PM判断 2026-10-23 15:45 の見直し条件「岩の両側に部隊と兵が分離し続ける」）は、見直し条件を受けた開発の直しで、新しい PM判断の記録ではない。
#102 の PM判断（2026-10-23 17:45）、#181 の PM判断（2026-10-23 17:45 と 20:00「再起後も自然増援へ統一」）、#99 の PM判断（2026-10-23 17:45）、#138 の PM判断（2026-10-23 20:10）、#119 の PM判断（2026-10-23 20:01）もゲーム性と日本語の画面の判断で、`fb600bc` の撃破の見出しの英訳案（Defeated {name}!）と予備兵なしの見出しの英訳案（{name} withdrew）、`e8ffeeb` の拠点の段の英訳案（Durability・Allied・Enemy・Isolated・Granary）は決めていない（開発の訳案。拠点の段は `31b71bc` で外し、「決めること」からも外した）。
#119 の PM判断（2026-10-23 21:14）、#113 の PM判断（2026-10-24 00:40）、#134 の PM判断（2026-10-24 JST）、#142 の PM判断（2026-10-23「本番モデル導入までの敵味方識別を先行」）もゲーム性と日本語の画面の判断で、`31b71bc` の首領の段（兵力と士気は前からの Troops・Morale の訳）と、`8c4fe34`・`8bdaf15`・`5bccf4a`・`8ed17bf`・`84b61f0`・`83578a3` は、新しい文と英訳案を足していない。
「決めること」の詳細の拠点の段の英語と予備兵なしの上忍の語は、#119 の `31b71bc` で拠点の段と、上忍の撃破の後に残った部隊の詳細が画面に出なくなったので外した（開発の直しで、PM判断の記録ではない。前の案と見積もりは上の「消した文言」に残した）。
#142 の PM判断（2026-10-24 朝「首領・既定キャラの赤系色と予備動作の見分けやすさ」）、#113 の PM判断（2026-10-24 朝）、#134 の PM判断（2026-10-24 朝）もゲーム性の判断で、`8f04e19`・`4fbbda8`・`b1b1426`・`160a784`・`2369031` は、新しい文と英訳案を足していない。
#76 の PM判断（2026-10-24 09:38、本人の指示で個体の上限を 80 に）と #134 の PM判断（2026-10-24 09:52「その拠点所属の拠点兵を10人の補充目標にする」）もゲーム性の判断で、`43db2e2`・`9da0aae` は、新しい文と英訳案を足していない（#102 の `cc2bb7e` は 10/23 の Studio の残したことの直しで、文を足していない）。
#181 の PM判断（2026-10-24 09:52 の見直し条件「20枠でも伏兵が枠待ちで出ない」）と #119 の PM判断（2026-10-24 朝の見直し条件「離れた無関係な将の情報が残る」）もゲーム性と日本語の画面の判断で、`78daabd`・`e85a537` は、新しい文と英訳案を足していない。
#181 #113 の PM判断（2026-10-24 11:52「先取りは共用枠分まで」）、#56 の PM判断（2026-10-24 13:27・13:34）、#183 の PM判断（2026-10-24、本人の実2人プレイの後の要望）、#119 の PM判断（2026-10-24 11:52・13:41）、#114 の PM判断（2026-10-24「落石は味方軍も通り抜けない」）もゲーム性と日本語の画面の判断で、`6169f7a`・`698002d`・`f913cbc`・`01ed1e5`・`4250256`・`e15e186`・`866d584`・`2ad3569` は、新しい文と英訳案を足していない。
#56 の PM判断（2026-10-24 15:45「回避の後に勝手に回し続けない」）、#119 の PM判断（2026-10-24 15:45「小型タブレットまで一律非表示にしない」「スマホの固定拠点HP札はコンパクト表示を維持」）、#181 の PM判断（2026-10-24 15:45）、#114 の PM判断（2026-10-24 15:45）もゲーム性と日本語の画面の判断で、`a93e31d`・`5347911`・`5364c9b`・`d34569a`・`908dcdf`・`6f426ff` は、新しい文と英訳案を足していない。
同じ #114 の PM判断（2026-10-24 15:45）の「#162 の短い表示文は『道を塞ぎ、敵の兵站を切る』を基準に修正可（自軍が通れるように読める『敵の道』表現をやめ、追加注釈は増やさない）」は日本語の画面の判断で、`80a30e3` で落石地点の名札の2行目と墨帯の短い一文の日本語を直した。英訳案（Blocks the road, cuts enemy supply と Block the road and cut enemy supply …）は、この下書きで日本語に合わせた開発の訳案で、15:45 の判断では名札の2行目の英語を短い訳にするかを決めていなかった。名札の2行目の英語は、#162 の PM判断（2026-10-24 17:45）で短い訳の Cuts enemy supply にした（上の表の「落石地点の名札の英語」。墨帯の短い一文の英訳案は開発の訳案のまま）。

## 関連

| 関連 | 中身 |
|---|---|
| #162 | 英語対応 |
| #148 | タイトル |
| #117 | 伊賀第1ステージの配置（再出撃の保護の HUD の表示を `5277aa6` で足した） |
| #179 | 伊賀第1ステージの仮版（拠点の名前を `66675f3` で足した） |
| #134 | 伊賀第1ステージの通しプレイの検証（伊賀1・敗北確認のステージの名前と試験の上忍4・5を `14f76de` で足した。`bb67abf`・`ca8afa4`・`20e6788`・`ff7da0a`・`087062e`・`a43996d`・`ffc0171`・`7bf0b39`・`bab7f6b` は窓口と出力の文だけ。`d05558b` で伊賀1系の敵軍の拠点の耐久の上限を 80・120 にし、名札の2行目の見積もりを 120/120 で数え直した。`dafcd92` で両軍・全部のステージの上限を 80・120 にし、制圧した直後を上限いっぱいにしたので、名札と固定札の味方軍の見積もりも 120/120 で数え直した。`2da527c` で味方軍の通常拠点の上限だけを 60 にした（見積もりは本陣の 120/120 のまま）。PM判断 2026-10-24 JST を受けた `5bccf4a`・`8ed17bf`・`84b61f0` は、守る者のいない拠点をすぐ制圧する決まりを外し、取った拠点の守備の補充元と守備の目標 10 を決めただけで、画面の文は変えていない（窓口と出力の文だけ）。PM判断 2026-10-24 朝を受けた `160a784`・`2369031` は、本人のいる味方軍の拠点を守る者に数え、近方の将が守備のいない相手の拠点を型で攻撃して耐久を減らすようにしただけで、画面の文は変えていない（窓口と出力の文だけ）。PM判断 2026-10-24 09:52 を受けた `9da0aae` は、守備の補充の目標と足す量をその拠点所属の拠点兵の兵数で決めるようにしただけで、画面の文は変えていない（窓口の文だけ。防衛の部隊の無い拠点の開始時と制圧の直後は、ほかの部隊がいても守備の部隊ができる）） |
| #127 | 敗北の後の導線（`599dc17` で、敗北のリザルトのボタンを「ロビーへ戻る」だけにした。文は同じ） |
| #114 | 落石（`15ec333` は窓口の文だけ。`887fc28` で岩を試合の終わりまで残す設定を既定の入にし、秘計の説明を直した）。`cc09ee9`・`315c3c3` は岩の形と、岩を置くときに体を岩の外へ移すことだけで、文は変えていない。PM判断 2026-10-24「落石は味方軍も通り抜けない」を受けた `2ad3569` で、岩がプレイヤーと両軍の移動を止め、試合の終わりまで残す岩の分断をどちらの軍の岩も合わせて数えるようにした（窓口の文だけを直し、画面の文は変えていない。落石を使った軍の部隊の2行目と、落石の期限切れの知らせの出る場面が変わった。落石の説明と名札の2行目は前のまま）。PM判断 2026-10-24 15:45 を受けた `908dcdf` で自軍の岩だけでは部隊の孤立・撤退・再接続を起こさないようにし、`6f426ff` で交戦中の組の間に岩が来たら組を解くようにした（窓口と出力の文だけを直し、画面の文は変えていない。部隊の2行目の理由と、交戦の2行目と札の出る場面が変わった）。同じ判断を受けた `80a30e3` で、名札の2行目を「道を塞ぎ、敵の兵站を切る」に、墨帯の短い一文の「兵站線」を「兵站」に直した（hud.md の `Label.Rakuseki.Detail` と hikei-tokugi.md の `Hikei.Rakuseki.Tanbun`） |
| #180 | 伊賀第1ステージの拠点と秘計の地点の名札（`2787d49` で拠点の板の文と仮の目印の文に替わり、`f666517` で置く順が変わり、`38641dd` で中にいる拠点の固定札にも、`e3c1abe` で省スペース版の固定札にも同じ文を出すようになり、`b0107c5` でタッチの配置の固定札の置き場所が変わり、`6c866dd` で秘計の地点の説明を今使える地点だけに出すようになった）。`dec3c0e` で名札と固定札の枠の意匠と軍の色の帯を替えた（文と欄の幅は同じ）。`dddeaa4`（#181 #180）で試験用ステージの拠点に名前が付き、名札と固定札に拠点 ID を出さなくなった |
| #119 | ミニマップの兵站線・支配エリア・部隊・上忍（見ている味方部隊の詳細を `3b1f015` で足し、部隊名を `87339fe` で直し、詳細を出す部隊の選び方を `a37c59c` で変え、`b0367d1` で見出し・所在・部隊を失った上忍の詳細・待機と移動の理由を足し、`67ba100` でそばの上忍を選べるようにし、`5172960` で理由の文を #102 の理由のコードに合わせた、`08d6b03`・`5e0f6d3` で帳簿の戦いの総兵力と予備兵と軍団の状態を足した。`35e5a2b` で見出しと所在を外し、守備の2行目を足して、待機の重なりと2行目と同じ状態の札を省いた。`0051735` で詳細の内側の左右の余白を広げ、2〜4行目の字の色を替えた。`54b5fc5` で上忍と首領の名前を軍と役目の表記つきの戦場の名前にし、`c5be953` で戦闘中の台詞の話者も戦場の名前にして、頭上の名札の重なりをほどいた）。PM判断 2026-10-22 15:54 を受けて、`0713a02` で詳細を3行にして軍団の残兵力の兵力1つにし、兵数・予備兵・上忍の体力の文を消して、字を 18〜20px から選ぶ大きさにした。PM判断 2026-10-23 20:01 を受けて、`e8ffeeb` で詳細を味方軍と敵軍の2段にして拠点の段（耐久・所属の軍の名前・孤立と兵糧庫の札）を足し、狭い画面では2行目を出さない省スペースの2段にした。PM判断 2026-10-23 21:14 を受けて、`31b71bc` で詳細の2段を武将とその軍団だけにして首領の段を足し、拠点の段と武将のいない部隊の文を画面に出さなくし（hud.md の13行を消した）、`8c4fe34` で段の候補を将ごとにした。PM判断 2026-10-24 朝の見直し条件を受けた `e85a537` で、詳細の2段の注目を自分から 120 以内の武将に絞り、160 より遠ざかったら外すようにした（文は変えていない。離れた首領の段が出にくくなる）。PM判断 2026-10-24 11:52 を受けた `e15e186` で注目の移り先を両軍で一番近い武将にし、13:41 を受けた `866d584` でスマホの小さい画面では詳細の2段を出さないようにした（どちらも文は変えていない。その画面の固定札は詳細を避けずに置く）。PM判断 2026-10-24 15:45 を受けた `5347911` でスマホの小さい画面の判定を安全な範囲の短い辺が 480 未満にし、`5364c9b` でその画面の固定札を省スペース版だけにした（どちらも文は変えていない。900×700 などの小さいタブレットでは詳細の2段がまた出る）。PM判断 2026-10-31 を受けた `3d84eac` で、タブレットでも詳細の2段を出さず、左上の秘計の枚を、名前と「済」を残した 88×56px の小さい枚にした（文は変えていない。英語の名前は小さい枚の欄を超える見込み）。`d070362` で、小さい枚にしない境目の注釈を 88/140 ≈ 0.629 に直した（注釈だけ）。PM判断 2026-10-31 17:45 を受けた `f07b25e` で、キーボードをつないだタブレットと、画面の物理的な大きさが Small のタッチの端末もタブレットとみなした（文は変えていない。詳細の2段を出さない端末と、タッチの秘計の小さい枚・タッチの配置の固定札の出る端末が増えた）。`2eb322a` で窓口 `SetDeviceGiji` の模擬をやめたときに実機の記録を消さないようにし、`c6d4984` で注釈を直した |
| #135 | 伊賀第1ステージの敵の秘計の持ち込み（`6cb9ed4` で伊賀1・敗北確認の敵軍だけに持ち込ませ、敵軍の秘計の知らせなどの出る場面が増え、`eda2f60` で試験用ステージの敵軍の持ち込みも同じ割り当てにした） |
| #102 | 上忍が部隊を率いて拠点を攻め守る AI（`dd6b51b` から、部隊と部隊を失った上忍の待つか動く理由をサーバーが書き、ミニマップの詳細の理由の文が出るようになった。#181 の `c4b7f1f` で、比べる設定の間は再編中断の部隊にも再接続の理由の文が出る。`5241b07` から、撤退の理由を敵軍の部隊が通常拠点を攻める間にも使う（`336d2ee` とともに、文は変えていない）。`3e0e382`（#181）で、個体として出ている単騎の上忍もデータの上で戦うようにした（足した文字列は窓口の説明だけで、画面の文は変えていない）。PM判断 2026-10-23 13:45 を受けた `aece9f2`・`b2269b6` で、単騎の上忍の個体と相手の軍の下忍の個体が見えている所で斬り合うようにした（足した文字列は窓口の説明だけで、画面の文は変えていない）。`b5fcbb9` で、斬りかかる枠に入らなかった下忍の個体がプレイヤーを狙い直すようにした（文字列は足していない）。PM判断 2026-10-23 17:45 を受けた `b5bea36` で、単騎の上忍がデータの戦いで兵を倒す速さの倍率を仮の 1.25 にした（値だけ）。`cc2bb7e` で、見た目を当て終わる前に置き換わった操作キャラクターには当てずに終えるようにした（文字列は足していない）） |
| #109 | 勝敗の判定（`19b5547` で、ソロの戦況の「倒れたら敗北」とリザルトの理由「力尽きた」を足した。`16b28ae` は窓口の文だけ。`2a0f0a5` で戦況の「倒れたら敗北」を外し、出撃前の画面の「1人の出撃は、倒れたら敗北」を足した） |
| #182 | 撃破の演出と戦闘の HUD の意匠（`07c4000` で連続撃破と節目の文を足し、`b58efe7` でそれを画面に出し、撃破の見出しを「撃破」に直した。`08d6b03` で戦況の帯と帳簿の戦いの総兵力・兵力差・再出撃の残り回数、`5e0f6d3` でミニマップの詳細の予備兵と軍団の状態の札を足し、`29050e3` で秘計の枚に使用済みの線の印を足した。PM判断 2026-10-21 06:54・06:57 を受けて、`2a0f0a5` で戦況から倒れたら敗北と兵力差を外して2段にし、`35e5a2b`・`6c866dd` で詳細と名札の説明的な注釈を省き、`b566d68` で左下・保護の表示・操作の案内・撃破の表示の余白と文字の強弱を直した。PM判断 2026-10-21 09:50 を受けて、`d3c1410` で操作の案内を出撃の開始と入力の種類の変化だけで出してジャンプを外し、「操作」の札を足した。`0051735`・`a0057e6`・`df93b01`・`624e5ac` はミニマップの詳細・一時の知らせ・奥義のストック・タッチのボタンの意匠と余白だけを変えた）。`e2692ce` は HUD の間隔の値だけをまとめ、`dec3c0e` で名札と固定札の枠を共通の意匠にして軍の色を左端の帯へ移し、`13abb33` で上部の戦況に比べる設定の1段案を足した（士気の名前の欄が狭まる）。PM判断 2026-10-21 20:52 を受けて、`8386c6d` で右下を秘計の枚・連続撃破の帯・撃破の合計の一群にし、PC の撃破を縦書きにして、秘計の枚の使用済みを「済」にした（秘計の名前は 18px に）。`85242cb` は説明の1行だけ。PM判断 2026-10-22 朝を受けて、`557d1a9` で拠点制圧の知らせを足し、`593a441` で固定札に耐久のゲージを足し（文は同じ）、`57790bb` でタッチの秘計のボタンの使用済みも「済」にした。PM判断 2026-10-22 09:45 を受けて、`76ef647` で体力の数と固定札の2行目に数の強弱を付け（文は同じで、2行目は部分に分けて組む）、`1fc2032` で札を置けないタッチの画面の連続撃破と節目の文を秘計の知らせの並びの先頭の枠に出し、`ecabfe5` で連続撃破の札を見出しと数に分け、`3917eff` で並びの枠の見出しと数も別の部品にしてタッチの秘計のボタンに光と「済」の判子を足し、`ead10a9` で固定札の1行目に孤立と兵糧庫の札を出して2行目を見出し・ゲージ・数に分けた（固定札の Key を `KoteiFuda.*` に分けた）。`0a35a4a` で左下の体力と奥義の枠に操作キャラクターの顔の丸い絵を足し（見出しの欄は同じ）、`a4c216c` で並びの枠の撃破の見出しの箱を広げた（文は同じ）。`639fcea`・`13bc22e` で連続撃破の数の箱を広げ（文は同じ）、PM判断 2026-10-22 15:37・15:47 を受けて、`8688a48` で撃破の節目と自分の秘計の発動を墨帯のカットインにした（節目の文と、秘計の名前・系統の名前・説明を帯に出し、朱の印「秘計」を足した。右下の節目の大見出しと、秘計の枚の上の払いは無くなった）。`4fa0f02` は墨帯の形・線・薄れ方と顔の先読みだけを直した（文は同じ）。`f842cd1` で伏兵・爆破罠の実発火にも墨帯を出し（大きい文字と説明の5行を足した）、`4b32085` で墨帯の説明を演出専用の短い一文にした（短い一文の8行と割合の文を足した。#136 の兵糧庫の文を含む）。`32b8ee7` は連続撃破の 28px の数の箱の高さだけを直した（文は同じ）。PM判断 2026-10-22 18:46 を受けて、`2d0e33b` で左下の顔の丸い絵と、枠の上の操作の案内と「操作」の札を消し、左下を墨の帯にした（11行を消した）。`262262d` は墨帯の名前の段の切り抜きを印と札の縁の外まで広げただけで、文と印・名前・札の位置は同じ。PM判断 2026-10-23 11:45 を受けて、`69730b7` で実発火の帯を味方部隊の苦戦の間にも出すようにした（文は同じ）。PM判断 2026-10-31 09:24 を受けた #182 #138 の `e201512` で、撃破数の節目の音を #138 の短い歓声にした（音だけで、節目の文は同じ）。`ec9b159` は Lune のテストだけ |
| #178 | 左下の HUD の余白（`b58efe7` で、体力と奥義の見出しの欄が 40px に狭まり、`b566d68` で 14px の 28px の欄になった。`d3c1410` で操作の案内からジャンプを外して左下の枠の幅に収め、「操作」の札を足した）。#182 の `2d0e33b` で操作の案内と「操作」の札を消し、左下の枠を 460×72px の墨の帯にした（見出しの欄は同じ） |
| #181 | 軍団別の兵力と再編（`11e219d` の帳簿はゲームにつながなかった。`761741f` で試験用ステージの伊賀1・軍団の帳簿（試作）の名前、`5fb7610` で秘計の失敗の理由「予備兵がいません」を足し、`51157a7` からその試験用ステージで帳簿が画面の文につながった。`57a983f` でミニマップの詳細の再編中・再編中断の文を足し、`43d9dfb` で差し替えを外した部隊の待つ理由に選び直し中を足して、理由の再編・再編中断を消した。`35e5a2b` で2行目と同じ状態の札を省いた。`55ab945`・`c4b7f1f` は帳簿の記録と比べる設定と窓口の文で、`c4b7f1f` の比べる設定の間は、再編中断の部隊の2行目に #102 の理由の文が出る。PM判断 2026-10-21 20:14 を受けて、`ed7399d` で帳簿を全ステージの共通の仕様にし、上忍の一時退避と再出撃の知らせと、撃破の後に残った部隊の2行目の再出撃待ち・再出撃不可を足し、札の再起待ちを退避中に直した。`dddeaa4` で試験用ステージの拠点に名前を付け、上忍の再出撃の知らせの下の文に拠点 ID を出さなくした。`642f6bf` はテストの注釈だけ）。#119 の `0713a02` で、ミニマップの詳細の兵力に軍団の残兵力（GundanZanheiryoku）を出し、予備兵の数を出さなくした。PM判断 2026-10-22 18:42・18:46 を受けて、`d2035c6` で帳簿の防備を突撃に替え（札の防備を消して突撃を足した）、単騎で戦う上忍の2行目に動きの理由を出し、補充へ戻り始めた上忍の知らせの3行を足した。`d53c771` で補充の帰還の知らせにも良報・悪報の音を付けた。`2d8f275` は再編中断の上忍が単騎で突破する間の2行目の順だけ。PM判断 2026-10-23 00:38 を受けて、`a02297d`・`c62fef9` で部隊を失った上忍を補充へ帰らせずに増援を走らせ、増援の部隊名を足した（帳簿が帰還・帰還不能・再編中断に入らなくなり、その札と2行目と、補充の帰還の知らせの15行を hud.md から消した）。PM判断 2026-10-23 07:33を受けた `fc8a07c` で、増援の見えている兵が将に近づくまで合流を待つようにした（文は同じ）。PM判断 2026-10-23 00:38 の続きを受けた `441f09e` で、増援を待つ防衛・救援の上忍の2行目に前からある「迎撃 → {相手}」「救援 → {拠点}」を出すようにし、迎え撃ちの頭の「迎撃」を定数にした（hud.md の `Minimap.Shosai.Jotai.Geigeki` の出典を直した）。PM判断 2026-10-23 11:45 を受けた `160a4f4` で、将へ走る増援の個体が合流するまでプレイヤーも個体戦の相手も狙わないようにした（足した文字列は窓口と出力の文だけで、画面の文は同じ）。`95a7b2e` で、見えている兵 0 で合流した増援の出力の行と窓口の記録に、見えない理由の手がかりを足した（画面の文は同じ）。PM判断 2026-10-23 15:45 を受けた `30d03fe` で、増援の走る速さを 16 から仮の 24 にし、合流の出力の行と窓口の記録に便を出してから合流までの秒などを足した（増援の部隊名と「合流 → {上忍の名前}」の文と出る決まりは同じで、出ている間が短くなる）。PM判断 2026-10-23 17:45 を受けた `62841f6` で、増援の個体に空いた枠を先に回すようにし（窓口の文だけ）、20:00 を受けた `095169d` で、再起した上忍も再編せず増援か突撃に移した（再編中の札と2行目が画面に出なくなった）。PM判断 2026-10-24 09:52 の見直し条件を受けた `78daabd` で、味方軍の枠のうち少数を増援と奇襲の戦いの間の伏兵部隊だけが使える共用枠にした（下忍の個体の数だけで、文は変えていない）。PM判断 2026-10-24 11:52 を受けた `6169f7a` で、増援・奇襲中の伏兵の部隊が先に取る個体の数を合わせて共用枠の数までにした（窓口の文だけで、文は変えていない）。PM判断 2026-10-24 15:45 を受けた `d34569a` で、使われていない共用枠に入ったほかの部隊の見えている個体を、増援・伏兵の先取りから二重に引かないようにした（窓口の文だけで、文は変えていない） |
| #113 #129 #89 | 伏兵の奇襲のきっかけ（`f04599e`）、道の障壁と上忍の帰還先（`b26ab03`・`eeee3c6`・`bf77582`・`9d375a1`・`10a7fd4`・`2cde8a9`・`56ef62a`。`56ef62a` は #181 の増援の個体を道の縁から中へ寄せる先）、個体戦（`4efb0c2`・`ed76ce1`・`0376b69`・`8ad28c1`・`0697f7a`・`28d9f26`・`66642e8`。`28d9f26` は上忍同士の戦いの相手の選び方、`66642e8` は上忍同士の戦いを片方向の攻撃にした）。`80c50c6` は道の障壁の高さの値と説明だけ。どれも画面の文は変えていない（窓口と出力の文だけ）。#89 の PM判断 2026-10-22 18:41 を受けた `13c2e5d` で、複数の部隊が同じ相手と同時に交戦するようにし、交戦の順番待ちが画面に出なくなった（hud.md の1行を消した）。#113 の PM判断 2026-10-24 00:40 を受けた `8bdaf15` は、伏兵部隊がきっかけの敵将を追う動きで、迎え撃ちの行き先に将の名前を書くが、#119 の `31b71bc` から伏兵部隊は詳細の段に出ないので、画面の文は増えていない。PM判断 2026-10-24 朝を受けた `4fbbda8`・`b1b1426` は、追う将へ斬りかかる枠に伏兵部隊の下忍の個体を先に入れ、枠に入った個体を個体戦へ移さないようにしただけで、画面の文は変えていない（窓口の文だけ）。#181 の `78daabd` の共用枠は、奇襲の戦いの間の伏兵部隊も使う（下忍の個体の数だけで、文は変えていない）。#181 #113 の PM判断 2026-10-24 11:52 を受けた `6169f7a` で、奇襲の戦いの間の伏兵部隊が先に取る個体の数も共用枠の数までになった（下忍の個体の数だけで、文は変えていない）。#181 #113 の `d34569a`（#181 の PM判断 2026-10-24 15:45）で、奇襲の戦いの間の伏兵部隊の先取りも、使われていない共用枠に入ったほかの部隊の個体の分を二重に引かなくなった（下忍の個体の数だけで、文は変えていない） |
| #138 | 右上の知らせの良報・悪報の音（`a841a4d`・`9643f7b`・`d53c771`。音だけで、文は変えていない）。PM判断 2026-10-23 20:10 を受けた `fb600bc` で、再起できない敵将の最終撃破の知らせ「{name}を撃破！」と専用の音と討ち取りの台詞を足し、予備兵なしの知らせの見出しを一時退避に直した。PM判断 2026-10-30 を受けた `26e757b` で、良報の音（敵将の最終撃破の専用の音と、拠点の制圧と上忍の軍団の知らせの良報の法螺貝）を OtoLogic の短い歓声に替えられるようにし、歓声を使う間はタイトル画面にクレジット「効果音：OtoLogic（CC BY 4.0）／一部編集」を出すようにした（title-lobby.md の `Title.Credit` を足した）。`e0bc177` で本人が登録した素材を入れたので、良報は歓声になり、クレジットは入室したときのタイトル画面にいつも出る。`dd7f3c8` はダウンの音の鳴らし始めだけ（音だけで、文は変えていない）。#182 の PM判断 2026-10-31 09:24 を受けた `e201512` で、撃破数の節目の音も同じ短い歓声にした（音だけで、節目の文とクレジットの文と出す決まりは変えていない） |
| #136 | 兵糧庫（`4b32085` の兵糧庫の短い一文は、#136 の PM判断 2026-10-22 18:39 の「味方の通常拠点を、兵站が切れても孤立しない兵糧庫にする」） |
| #99 | 攻撃の手触り（`7df2e7b`・`d5fae32` の被弾の押し戻しと踏ん張りの仮エフェクト、`6c84cff` の NPC の踏み込み、`b64d937`・`99bd665`・`4d30b1f` のプレイヤーの攻撃の向きの補正、`83eadcb` の吹き飛び・打ち上げの体が落石の岩をすり抜けない軌道、`fb55533` の個体を出す位置を落石の岩の外へ寄せる計算、`2b80277`・`be5670b`・`4e211de` のプレイヤーを戻す・移す位置を岩の外へ寄せ、個体を出す位置の候補を岩のために選ばない計算、`4a4706e` の個体が戻る位置の中心を岩の並びから寄せる計算、`1ca9846` の岩の向こうに取り残された個体を部隊の側へ出し直すこと。窓口・出力・確認用の Attribute の文だけで、画面の文は変えていない）。PM判断 2026-10-23 15:45 を受けた `d538dd8` で、岩に止められる軍の方針で動く部隊のデータが落石の岩を越えないようにした（足した文字列は窓口の説明と warn の文だけで、ミニマップの詳細の2行目は前からある文のまま。目指す拠点と待つかは岩のどちら側にいるかで変わる）。PM判断 2026-10-23 17:45 を受けた `9d14e15` で、将へ走る増援の部隊も岩を越えず、迂回路が無ければ岩の手前で待つようにした（待つ間の2行目は前からある「待機」）。PM判断 2026-10-30 を受けた `2854c3a` で、通常の上忍と首領が通常攻撃で短くのけぞって型をやめ、殴り続けたら踏ん張って反撃できるようにし、`4bf0495` で反応を始めた下忍と窓口で出した上忍の斬りをやめ、`bece188` で倒れていた間は踏ん張る間を減らさないようにした（体の反応と窓口の文だけで、画面の文は変えていない） |
| #142 | 敵味方の識別（`83578a3` で、本番モデルまでの間、敵軍の下忍と上忍・首領の体を軍の赤で塗った。色だけで、頭上の名札の文と大きさは変えていない。`8f04e19` で、敵軍の上忍・首領の型の予備動作の体の光を明るい黄白にした（色だけ）。`c9931a3` で、型紙の無いキャラクターを組めた型紙の骨の体で代役にする窓口 `SetKaradaDaiyaku` を足し（#141 の `531e640`・`f4c5937` で返す文を直した）、`406b44b` で下忍を、#143 の `0e61498` で上忍と首領の個体を、組めた型紙の骨の体の写しで出すようにした（骨の体は軍の色で塗らない。上忍と首領の頭上の名札は頭の骨に付くが、文と大きさは変えていない。`2cacd0c` の前は型紙が刃だけで、ほかのキャラクターは代役のときだけ）。`76c67d3` で骨の体の下忍に刃の骨の体の写しの攻撃と被弾の反応のモーションを、#143 の `3966df3` で骨の体の上忍と首領に同じ写しの被弾の反応のモーションを流し、#141 の `32e4dc6` でイベントシーンの役者は代役をたどらないようにした（モーションと体の選び方だけで、画面の文は変えていない）。#141 #142 #143 の `2cacd0c` で酉花・石舟斎・金鬼・ハヤテ・下忍4クランの型紙を足し、味方首領 ハヤテの個体も代役なしで骨の体で出す（名札の文と大きさは変えていない）。`e2f6b21` で骨の体の下忍の倒れたときのモーションを直し、`6e03256` で下忍に忍者刀を持たせた（武器の名前は画面に出ない）。#141 の `d822f32`・`e80ed8c` で酉花の武器種 Doku と毒の見た目（札の武器の名前は「手裏剣」のまま）、`e29a569` で石舟斎の刀セット、`caf6046` で金鬼の武器種 Zanbato を足し、#143 の `770917e` で骨の体の上忍の歩きを直した（どれも画面の文は変えていない）） |
| #56 | ガード（PM判断 2026-10-24 13:27 を受けた `698002d` でガードの始めにカメラを体の正面へそろえ、13:34 を受けた `f913cbc` でガードカウンターを足した。warn と窓口の文だけで、画面の文は足していない。15:45 を受けた `a93e31d` で、向き合わせの途中で緊急回避を入れたら打ち切るようにした。文は足していない。PM判断 2026-10-31 09:24 を受けた `5aa1882` で、刃のガードカウンターの見た目を扇の仮の板と短い斬撃から受けの集中光・返しの弧・締めの火花にし、`0eb1a34` で専用のモーションを流し、`c07f555` で返しの弧と受けの集中光をそのモーションに合わせた。部品の見た目とモーションだけで、文は足していない。`0cbe8cd`・`aeb3ee0` で受けの集中光を刃の頭に隠れない高さと大きさにし、#56 #49 の `521d68e` で、刀セット（石舟斎・金鬼）の技に手足を動かすモーションが入ったときも、ガードカウンターと斬る技に仮の板を出すようにした（今は刀セットの ID がどれも 0 なので、普通のプレイの見た目は変わらない）。部品の値と見た目の分かれ道だけで、文は足していない。PM判断 2026-10-31（本人のスマホ・タブレットの試遊）を受けた `c262d73` で、タッチの端末の既定の Follow の動かし方の標準のカメラでも、ガードの始めにカメラを体の正面へ回すようにした。カメラの向きと窓口の文だけで、画面の文は足していない）。`31d8c0e` は注釈と Lune だけ、`84298c1` は Lune のテストだけ |
| #183 | 仲間の頭上の体力バー（PM判断 2026-10-24 を受けた `01ed1e5`・`4250256` で、同じパーティーのほかのプレイヤーの名札の下に、文字と数の無いバーを出した。窓口の文だけで、名札の文と大きさは変えていない。#139 #183 #119 の `299d52c` で、刃の骨の体ではバーを置く頭の位置を今のモーションの頭の骨の位置で求めるようにした（文は無い）。#183 #139 の `4cf4faf` で、バーをカメラの側へ寄せる量を頭の向きに直して書くようにした（文は無く、名札の位置とずらしは変えていない）。#183 #139 の `2bfc211` は、頭の位置と向きを返す関数の注釈を Studio の観測に合わせて書き直しただけ（文は無い）） |
| #139 | 刃の骨の体（`700e7d2` で骨の体の名札と「動揺」の札を頭の骨に付け、`c87b3ba` で刃を型紙から組んだ骨の体で出すようにし、名札のずらしと仲間の体力バーも頭の骨の名札を見るようにした。`68df85a` で刃の骨の体の手裏剣セットと火遁のモーションを流す。`72f87df` でイベントシーンの刃の役者も骨の体で演じ、`3a5b69e` で倒れた骨の体をダウンの仰向けの姿にし、`299d52c` で名札のずらしと仲間の体力バーが頭の骨を今のモーションの位置で求めるようにし、#137 の `f7226f7` で奈落へ落ちた骨の体を倒れたことにした（1人の出撃では「力尽きた」の負け、2人以上の出撃では再出撃で兵力を使う）。#183 の `4cf4faf` で、仲間の体力バーの寄せを頭の骨の向きに直して書くようにした。#56 の `f4e1f4f` で骨の体の歩きの加速と止まり方を R15 の体にそろえ、#47 の `8cce92f` で刃の右手に武器の手裏剣のモデルを付けないようにし、#49 の `f8b301a` で手裏剣セットの3段目の投げた手裏剣を武器の手裏剣のモデルで見せるようにし、`d09ed2e` で5段目・C5・C6 の投げた手裏剣も同じモデルで見せ、`6384acf` で1段目・3段目・5段目のモーションの区間の頭を判定の時刻に合わせて詰めた。`81164a0` で投げた手裏剣をクライアントがサーバーの時間軸で描くようにし、`9fc42ab`・`102bafb` で12項目のモーションを判定の時刻で区切った折れ線で流し、`1d8f4a1` で斬る・蹴る技の手足の軌跡と C4 の煙と C6 の締めの衝撃の輪と命中の火花を足し、`9f826d0` で手足を動かすモーションの無い体には軌跡の代わりに仮の板を出すように戻し、`6ccf2d4` で斬る・蹴る技に手足の先の光と振り抜きの弧を足した。`ac4ff88` で命中の火花・締めの一閃・C4 の煙玉・C6 の締めの衝撃・投げた手裏剣の残光に、`b89cf9c` で斬る・蹴る技の振り抜きの弧・手元の光・手足の軌跡に派手な版を足した。#56 の `5aa1882` でガードカウンターに受けの集中光・返しの弧・締めの火花を、`0eb1a34` で専用のモーションを足し、`c07f555` で弧と光をそのモーションに合わせた。PM判断 2026-10-31 10:45 を受けた `ac2f61d` で、生きたままのダウンと起き上がりの間だけ各自の画面で腰の骨を持ち上げて頭の側を起こし、寝姿を地面に埋めないようにした（頭の骨に付けた名札と「動揺」の札も一緒に動く）。#49 の `81b26d5` で C4 の煙玉と締めの火花の、刃の体を覆う芯と煙の密度を抑えた。どれも文と大きさは変えていない（足した文字列は `c87b3ba` の窓口 `DumpKarada` と warn と error の文と、`72f87df` の窓口 `DumpYakusha` と warn の文と、`b89cf9c` の窓口 `SetKisekiHade` の文と、`81b26d5` の窓口 `SetKemuriChosei` の文だけ））。PM判断 2026-10-31 13:45 を受けた `87f7b88` で、倒れた直後に体が約2浮くのを直し、倒れた体にも各自の画面で寝姿の直しを掛けた（頭の骨に付けた倒れた刃の名札が前より少し高く出る。文は足していない）。`7ae50a2` で、描いていない間に倒れた骨の体が描き始めに HipHeight 沈むのを直した（そうした画面の倒れた刃の名札も沈まない。文は足していない） |
| #47 #49 | 武器の見た目（#47 の PM判断 2026-10-30 を受けた `8cce92f` で、刃の右手に武器の手裏剣のモデルを付けないようにし、#49 の PM判断 2026-10-30 を受けた `f8b301a` で、手裏剣セットの通常攻撃3段目の投げた手裏剣を武器の手裏剣のモデルで見せるようにした。#49 の PM判断 2026-10-30 を受けた `d09ed2e` で、5段目の扇の3枚とチャージ攻撃 C5・C6 の投げた手裏剣も同じモデルで見せ、`6384acf` で1段目・3段目・5段目のモーションの区間の頭を判定の時刻に合わせて詰めた（`f82e21f` は注釈だけ）。#49 の PM判断 2026-10-30 15:45 を受けた `27a388f` で判定の時刻の読み取りを足し、`81164a0` で投げた手裏剣をクライアントの `NageShurikenController` が描くようにし、`9fc42ab`・`102bafb` で刃の12項目のモーションを判定の時刻で区切った折れ線で流し、`1d8f4a1` で斬る・蹴る技の半透明の板を手足の軌跡に、C4 の煙玉を広がる煙に、C6 の締めの球を地面の衝撃の輪に替えて命中の火花を足した（`de4b985` は注釈だけ）。#49 の PM判断 2026-10-30 17:45 を受けた `9f826d0` で、手足を動かすモーションの無い体（酉花など）の斬る・蹴る技には軌跡を引かず仮の板を出すように戻し、本人の近接演出要望の PM判断 2026-10-30 を受けた `6ccf2d4` で、刃の斬る・蹴る技に手足の先の光と判定の届く所までの振り抜きの弧を足した。#49 の PM判断 2026-10-30 23:32 を受けた `ac4ff88` で命中の火花・締めの一閃・C4 の煙玉・C6 の締めの衝撃・投げた手裏剣の残光に、`b89cf9c` で斬る・蹴る技の振り抜きの弧・手元の光・手足の軌跡に派手な版を足し、窓口 `SetKisekiHade` で今までの見た目と切り替えられるようにした。#56 の PM判断 2026-10-31 09:24 を受けた `5aa1882`・`0eb1a34`・`c07f555` で、ガードカウンターに返しの弧と締めの火花の派手な見た目と専用のモーションを足した。#49 の PM判断 2026-10-31 11:45 を受けた `81b26d5` で、C4 の煙玉と締めの火花の、刃の体を覆う不透明な芯と煙の密度を抑え、窓口 `SetKemuriChosei` で前の版と見比べられるようにした。#56 #49 の `521d68e` で、刀セットの技に手足を動かすモーションが入ったときも仮の板を出すようにした。どれもモデルと部品の見た目とモーションだけで、出撃前の画面の武器の名前（names.md の `Buki.Shuriken.Name`）と文は変えていない）。#49 の PM判断 2026-11-01 08:58 を受けた `9c26ecf` で、命中の線を光だけ（既定）・飛び散る火花・今までの筋で切り替える窓口 `SetHibanaKata` を足し、`2678865` で飛び散る火花を攻撃元の側へ跳ね返し、09:40 を受けた `d3d914f` で、命中の筋と一閃（棒の線）を消して光と波紋の輪の1つの表現にし、版の切り替えと窓口をやめ、`48dd1c4` で波紋の出始めに輪の中を一瞬光らせた（部品の見た目と窓口の文だけで、画面の文は変えていない）。`c834c8f` で締めの強い当たりを同じ技の1回の締めで最初の1体だけにまとめ、`ecc340b` でプレイヤーより手前の輪をプレイヤーの所に出したときの画面の大きさまで縮めた（部品の見た目だけで、画面の文は変えていない）。`7119765` で、上忍・首領の踏ん張りの黄色い×（交差した2枚の板）を、琥珀の芯の光と受け止めの波紋に替えた（部品の見た目だけで、画面の文は変えていない） |
| #13 #24 | 顔グラフィック（PM判断 2026-10-30 を受けた `85cb383`・`19a92e3` で、会話窓・戦闘中の台詞・出撃前の札・秘計の墨帯のカットインの顔を、表情に関わらず NINJAMCP の公式原画1枚にした。画像に文字は無く、顔の枠を出すキャラクターと文は変えていない） |
| #86 | 拠点の範囲の軍の色の板（PM判断 2026-10-30 23:29 を受けた `4144d53` で、厚み 1・透明度 0.6 の光る層を、厚み 0.1・透明度 0.85 の薄い板にした。文字の無い板の見た目だけで、拠点の名札と固定札の文と、板を出している間だけ出す決まりは変えていない）。PM判断 2026-11-01 08:46 を受けた `c333fbd` で板を範囲の地面の一番高い面から浮かせ、`22a00a7` で見た目だけの床も上面で読み、厚み 0.05・浮かせ 0.02 にした（文字の無い板の高さと厚みだけで、拠点の名札は板と別のパーツに付く） |
| #14 | 台本と台詞の確定 |
| #163 | 一般公開（開発確認用の欄を外す） |
| [ADR 0005](../adr/0005-romaji-identifiers-for-domain-terms.md) | ドメイン用語の識別子はローマ字 |
| [CONTEXT.md](../../CONTEXT.md) | 用語の定義 |
