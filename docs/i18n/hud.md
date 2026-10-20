# 戦闘中の画面の文言

戦闘中の HUD（撃破の演出を含む）・ボタン表記・画面上部の戦況・ミニマップ・秘計の知らせ・タッチの操作ボタン・イベントシーンのスキップ・戦場の札・拠点と秘計の地点の名札（中にいる拠点の固定札も同じ文）の文。
秘計の名前は [hikei-tokugi.md](hikei-tokugi.md)、キャラクターの名前と頭文字は [names.md](names.md) にある。
出典の行は `210076b` の時点のもの。
列と状態の意味は [README](README.md) にある。

## 画面下部の HUD

`HUDController.luau` の文。
体力の数（`120 / 120`）と撃破数の数は訳さない。
`b58efe7`（#178）で、左下の枠の見出し（`Hud.HealthLabel`・`Hud.OugiLabel`）の欄が 48px から 40px に狭まった。
`Hud.OugiLabel` の英語は、40px の欄を超える見込みになった（推定。README の「はみ出しの推定と対処案」）。

撃破の表示（右下。タッチの配置では左上）は、#182 の `b58efe7` から `GekihaHyoji.luau` が出す。
見出しは「撃破数」から「撃破」に変わり、数の右に小さく出す（タッチの配置では数の左。`Hud.Gekihasu`。README の「直した文言」）。
撃破数が増えたときの飾りの文は、下の「撃破の表示」にある。

再出撃の保護の表示（`Hud.Hogo.*`）は #117 の `5277aa6` で足した。
文は共有のモジュール `Saishutsugeki.luau` にあり、`HUDController.luau` が体力の枠の上に出す。
出典は `513c0fb` の時点の行である（`5277aa6` の時点の行と、`38641dd`・`19b5547`・`b58efe7` でずれた行は README の「差分の追跡」）。
残り秒数の `{seconds}` は、0.1 秒単位で切り上げた小数1桁の数（`3.0` など）。
`Hud.Hogo.Time` の英訳案は、PM判断（2026-10-18 対訳差分）で仮採用した Respawn Protection で書いた（glossary.md の再出撃の保護）。
`19b5547`（#109）から、ソロの初回死亡敗北が効いている出撃では、戦闘中に再出撃しないので保護の表示も出ない（README の「出る場面が変わった文言」）。
`29050e3`（#182）で、秘計の枚を共通の意匠にし、使用済みの枚に斜めに切る線の印を足した（文字ではないので訳さない）。
「使用済み」の文（`Hud.HikeiUsed`）と、枚の大きさと置き場所は変わらない（出典の行は README の「差分の追跡」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Hud.HealthLabel` | 左下の枠の見出し | 体力 | HP | なし | `src/client/Controllers/HUDController.luau:246` | 訳案 | 枠 40px・18px の太字（`b58efe7` で 48px から狭めた）、英語は約27px |
| `Hud.OugiLabel` | 左下の枠の見出し | 奥義 | Ougi | なし | `src/client/Controllers/HUDController.luau:252` | 訳案 | 用語 奥義、枠 40px・18px の太字（`b58efe7` で 48px から狭めた）、はみ出し注意（推定。英語は約43px、日本語は約36px。ゲージの左端までは約46px あり、ゲージには重ならない見込み）、見直すときの候補の Secret Art は約104px で収まらない |
| `Hud.Gekihasu` | 右下の撃破の表示の見出し（数の右。タッチの配置では左上の表示の数の左） | 撃破 | KOs | なし | `src/client/GekihaHyoji.luau:1108` | 訳案 | 用語 撃破、`b58efe7` で「撃破数」から直した（README の「直した文言」）、ぎりぎり（推定。PC は欄 44px・20px の太字、英語は約43px、日本語は約40px。タッチの配置は欄が文字の大きさの2倍＋4px で、文字は 20px から読める下限まで上げる。一番小さい倍率（文字 32px・欄 68px）では英語は約69px） |
| `Hud.HikeiUsed` | 秘計の枚の右上（使用済み） | 使用済み | Used | なし | `src/client/Controllers/HUDController.luau:160` | 訳案 | 枚の右上 60px、左のボタン表記（96px）と同じ行 |
| `Hud.Hogo.Time` | 体力の枠の上（再出撃の保護の間） | 再出撃保護中 {seconds}秒 | Respawn Protection {seconds}s | `{seconds}` 保護の残りの秒数 | `src/shared/Saishutsugeki.luau:777`（出すのは `src/client/Controllers/HUDController.luau:491`） | 訳案 | 用語 再出撃・再出撃の保護、状態の名前なので Respawn Protection は大文字、欄 276px・18px の太字、英語は約230px で収まる（推定。9割の約248px より短い） |
| `Hud.Hogo.Kaijo` | 体力の枠の上（再出撃の保護の間） | 攻撃・奥義・秘計を使うと解除 | Ends when you attack, use Ougi, or use a stratagem | なし | `src/shared/Saishutsugeki.luau:769`（出すのは `src/client/Controllers/HUDController.luau:274`） | 訳案 | 用語 奥義・秘計、はみ出し注意（推定。欄 276px・14px で折り返さない、英語は約356px、日本語は約196px） |

### 撃破の表示

#182 の `07c4000` で撃破の演出の判断と文を足し、`b58efe7` からその文を画面に出す。
文は共有のモジュール `GekihaEnshutsu.luau` にあり、`GekihaHyoji.luau` が出す。
出典は `5172960` の時点の行である（`b58efe7` と同じ行。`GekihaEnshutsu.luau` は `07c4000` とも同じ行）。
撃破数の数字と、2体以上をまとめた加算の「+{N}」は数なので訳さない（README の「範囲」）。

連続撃破は、最後の撃破から 3 秒（`Config.luau` の GekihaEnshutsu 節の RenzokuWindow）の内に続けた本人の撃破の数で、3体（RenzokuDankai の最初の区切り）から札を出す。
節目は、撃破数が 100 ごと・500 ごと・1000 ごと（FushimeInterval・FushimeStrong・FushimeMax）に達したことで、大見出しを出す。
1000 ごとの節目だけは、日本語を漢数字と「人撃破」で書く（千人撃破・二千人撃破・一万人撃破）。
大見出しを置けない画面と、残り時間の危険（警告）の間は、大見出しの代わりに連続撃破の札に節目の文を金色で出す。
連続撃破と節目の文は、演出の軽減（Roblox のモーションの軽減か窓口の `SetEnshutsuKeigen`）の間も出す。

連続撃破の札は 168×28px で、文は右の余白 10px を除いた約158px・18px の太字で右に寄せ、縮めず、末尾も切らない。
節目の大見出しは 320×80px で、文は幅 280px に 40px（100 ごと）・48px（500 ごと）・56px（1000 ごと）の太字で出し、入らなければ 40px まで縮める。
どちらも置き場所に合わせて枠ごと縮める（`UIScale`）ので、同じ見積もりになる。
連続撃破の数は3桁（100）で数えた。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Hud.Gekiha.Renzoku` | 連続撃破の札 | 連続撃破 {count} | KO Streak {count} | `{count}` 続けて数えた撃破の体数（3 以上） | `src/shared/GekihaEnshutsu.luau:192`（出すのは `src/client/GekihaHyoji.luau:627,654`） | 訳案 | 用語 撃破、連続撃破は KOs にそろえた KO Streak（glossary.md の連続撃破）、英語は 100 で約134px で収まる見込み（推定。4桁なら約145px で9割を超える）、日本語は約113px |
| `Hud.Gekiha.Fushime` | 節目の大見出し（100 ごと・500 ごと）、置けないときは連続撃破の札 | {value}撃破 | {value} KOs | `{value}` 節目の撃破数（100 の倍数） | `src/shared/GekihaEnshutsu.luau:224`（出すのは `src/client/GekihaHyoji.luau:643,676`） | 訳案 | 用語 撃破、英語は 500 ごとの 48px の 1500 KOs で約243px で収まる見込み（推定）、札では 18px で約91px、日本語は 48px の 1500撃破で約220px |
| `Hud.Gekiha.FushimeSen` | 節目の大見出し（1000 ごと）、置けないときは連続撃破の札 | {value}人撃破 | {value} KOs | `{value}` 節目の撃破数（1000 の倍数）。日本語は漢数字で書き（千・二千・一万・一万二千 など。一〜九と十・百・千・万で、千の位だけの 1 には一を付けない）、英語は数字で書く | `src/shared/GekihaEnshutsu.luau:217,220,222`（出すのは `src/client/GekihaHyoji.luau:643,676`） | 訳案 | 用語 撃破、英語は漢数字を使わずに `Hud.Gekiha.Fushime` と同じ形にした、英語は 56px の 1000 KOs で約283px で、少し縮めて収まる見込み（推定。10000 KOs は約49px に縮める）、日本語の一万二千人撃破は 40px まで縮めて約280px |

## 操作の名前とボタン表記

HUD の操作の案内は「ボタン表記 操作の名前」を空白3つでつないで並べる（`HUDController.luau:60`）。
ボタン表記は入力の種類で切り替える（`InputMap.luau`）。
英字だけの表記（Shift・Q・L1・Enter など）は訳さないので、表に入れていない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Input.Hint.Attack` | HUD の操作の案内 | 通常攻撃 | Attack | なし | `src/shared/InputMap.luau:144` | 訳案 |  |
| `Input.Hint.ChargeKogeki` | HUD の操作の案内 | チャージ攻撃 | Charge Attack | なし | `src/shared/InputMap.luau:145` | 訳案 |  |
| `Input.Hint.Jump` | HUD の操作の案内 | ジャンプ | Jump | なし | `src/shared/InputMap.luau:146` | 訳案 |  |
| `Input.Hint.Guard` | HUD の操作の案内 | ガード | Guard | なし | `src/shared/InputMap.luau:147` | 訳案 |  |
| `Input.Hint.Ougi` | HUD の操作の案内 | 奥義 | Ougi | なし | `src/shared/InputMap.luau:148` | 訳案 | 用語 奥義 |
| `Input.Hint.Hikei` | HUD の操作の案内 | 秘計 | Stratagem | なし | `src/shared/InputMap.luau:149` | 訳案 | 用語 秘計 |
| `Input.Label.Attack.Keyboard` | HUD の操作の案内（キーボード） | 左クリック・Z | Left Click/Z | なし | `src/shared/InputMap.luau:40` | 訳案 |  |
| `Input.Label.ChargeKogeki.Keyboard` | HUD の操作の案内（キーボード） | 右クリック・X・E | Right Click/X/E | なし | `src/shared/InputMap.luau:47` | 訳案 |  |
| `Input.Label.Hikei1.Gamepad` | HUD の秘計の枚・出撃前の秘計の欄（ゲームパッド） | 十字キー左 | D-Pad Left | なし | `src/shared/InputMap.luau:69` | 訳案 |  |
| `Input.Label.Hikei2.Gamepad` | HUD の秘計の枚・出撃前の秘計の欄（ゲームパッド） | 十字キー上 | D-Pad Up | なし | `src/shared/InputMap.luau:74` | 訳案 |  |
| `Input.Label.Hikei3.Gamepad` | HUD の秘計の枚・出撃前の秘計の欄（ゲームパッド） | 十字キー右 | D-Pad Right | なし | `src/shared/InputMap.luau:79` | 訳案 |  |
| `Input.Label.Kettei.Keyboard` | 出撃前の画面の操作の案内（キーボード） | クリック | Click | なし | `src/shared/InputMap.luau:109` | 訳案 |  |
| `Input.Label.Hikei.Keyboard` | HUD の操作の案内（キーボード） | 1〜3 | 1-3 | なし | `src/shared/InputMap.luau:134` | 訳案 |  |
| `Input.Label.Hikei.Gamepad` | HUD の操作の案内（ゲームパッド） | 十字キー | D-Pad | なし | `src/shared/InputMap.luau:134` | 訳案 |  |

## 画面上部の戦況

残り時間（`12:34`・`--:--`）は訳さない。
#109 の `19b5547` から、ソロ（1人で出撃した戦い）でソロの初回死亡敗北が効いている出撃では、中央の兵力の代わりに `BattleStatus.SoloShibo` を出す。
兵力と混ぜないよう、日本語は兵力の語を含めず、英訳案も兵力の Respawns を含めない。
`BattleStatus.SoloShibo` の出典は `5172960` の時点の行である（`19b5547` と同じ行。`0ec31c3` の行は README の「差分の追跡」）。

#182 #119 の `08d6b03` から、軍団の帳簿（#181）が有効な戦闘（今は試験用ステージの伊賀1・軍団の帳簿だけ）では、上部の戦況を3段にする。
1段目は残り時間の左右に「味方軍 {総兵力}」と「{総兵力} 敵軍」である。
#182 の `7bbfe62` から、2段目は中央に再出撃の残り回数（`BattleStatus.Saishutsugeki`。16px）かソロの文と、両脇に「士気」と細いゲージ、3段目は中央に兵力差（14px）である（前は2段目が兵力差、3段目が再出撃の残り回数かソロの文）。
入らない画面では兵力差の段から省き、2段も入らなければ残り時間と中央の文だけを1段に並べる（`BattleStatus.luau` の ichidan）。
帳簿の無い戦いは今までどおり2段で、2段目に士気のゲージの名前（`BattleStatus.Shiki.*`）と中央の兵力を出す。
`7bbfe62` から、窓口の `SetSoheiryoku` の試験値を出している間は、枠の右の外に「試験値」の札を添える（開発確認用なので表に入れない。README の「範囲」）。
`74fc5de` で、名前の札を数のすぐ外側に置き、「味方軍 1200」「950 敵軍」とひとまとまりに読ませる。
名前の札と士気のゲージの名前は、左右の両方が入る一番前の形を使う（味方軍 → 味方、味方軍の士気 → 味方の士気 → 士気）。
並べ方は `BattleStatus.luau` の `haichiOf` が、文の幅の見積もり（全角は文字の大きさ、半角は 0.66 倍、空白は 0.32 倍）で決め、入らない段は下から省く。
英語も同じ見積もりで短い形に替わるので、名前の札と士気のゲージの名前には印を付けていない（推定）。
総兵力と兵力差の数は、10万（`Config.luau` の BattleStatus 節の ManMin）以上で「{N}万」に丸める。
英語は万でなく、10万以上を千の位で丸めて「~{N}k」と書く（12万は ~120k。PM判断 2026-10-21 で採った下書き。下の「総兵力と兵力差の数の書き方」）。数の丸め方を言語で替える仕組みが要る。
兵力差は味方軍の総兵力から敵軍の総兵力を引いた数で、勝率や勝ち負けの見込みではない。
日本語の「兵力差」は、PM判断（2026-10-21）で採り、`CONTEXT.md` に総兵力の差を画面で短く書く語として定義した（再出撃の残り回数の差には使わない。前は総兵力の _Avoid_ にあった）。英訳案は Troop Gap（同じ PM判断の仮採用）。
総兵力を出す間、再出撃の残り回数は「兵力」と書かず「再出撃 残り {N}」と書く（`BattleStatus.Saishutsugeki`）。英訳案は Respawns Left にした。
帳簿の無い戦いの「兵力 {N}」も、同じ PM判断で再出撃の Respawns 系の Respawns {N} に直した（PM判断 2026-10-18 の Reserves は予備兵の語にした。glossary.md の「兵の数と再出撃の数の読み分け」）。
`BattleStatus.Shiki.*` の2つの文は、`08d6b03` で `BattleStatusController.luau` から `BattleStatus.luau` の形の表（`SHIKI_TITLE`）に移ったので、出典を `0ec31c3` の行に直した（README の「直した文言」）。
`08d6b03` で足した行の出典は、`0ec31c3` の時点の行である。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `BattleStatus.Shiki.Mikatagun` | 左の士気のゲージの名前（帳簿の無い戦い） | 味方軍の士気 | Allied Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`。`5172960` までは `src/client/Controllers/BattleStatusController.luau:71`） | 訳案 | 入らなければ `BattleStatus.ShikiMid.Mikatagun`、さらに `BattleStatus.ShikiShort` に替わる |
| `BattleStatus.Shiki.Tekigun` | 右の士気のゲージの名前（帳簿の無い戦い） | 敵軍の士気 | Enemy Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`。`5172960` までは `src/client/Controllers/BattleStatusController.luau:72`） | 訳案 | 入らなければ `BattleStatus.ShikiMid.Tekigun`、さらに `BattleStatus.ShikiShort` に替わる |
| `BattleStatus.ShikiMid.Mikatagun` | 左の士気のゲージの名前（帳簿の無い戦いで、`BattleStatus.Shiki.Mikatagun` が入らない狭い画面） | 味方の士気 | Allied Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 英語は1つ目の形と同じ文にした（Allied より短い自然な形が無い）、入らなければ `BattleStatus.ShikiShort` に替わる、英語は約93px（14px の太字） |
| `BattleStatus.ShikiMid.Tekigun` | 右の士気のゲージの名前（帳簿の無い戦いで、`BattleStatus.Shiki.Tekigun` が入らない狭い画面） | 敵の士気 | Enemy Morale | なし | `src/shared/BattleStatus.luau:228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 英語は1つ目の形と同じ文にした、入らなければ `BattleStatus.ShikiShort` に替わる、英語は約98px（14px の太字） |
| `BattleStatus.ShikiShort` | 両脇の細い士気のゲージの名前（帳簿の戦い）と、士気のゲージの名前の一番短い形（帳簿の無い戦いの狭い画面） | 士気 | Morale | なし | `src/shared/BattleStatus.luau:226,228`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 左右に同じ文を出し、どちらの軍かはゲージの位置と色で分ける、英語は約40px（12px の太字） |
| `BattleStatus.Mei.Mikatagun` | 1段目の左の総兵力の名前の札（帳簿の戦い。数の左） | 味方軍 | Allied Forces | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 用語 軍（glossary.md の Allied Forces）、総兵力の語は出さず、軍の名前と数を並べる、入らなければ `BattleStatus.MeiShort.Mikatagun` に替わる、英語は約98px（14px の太字） |
| `BattleStatus.Mei.Tekigun` | 1段目の右の総兵力の名前の札（帳簿の戦い。数の右） | 敵軍 | Enemy Forces | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 用語 軍、入らなければ `BattleStatus.MeiShort.Tekigun` に替わる、英語は約102px（14px の太字） |
| `BattleStatus.MeiShort.Mikatagun` | 1段目の左の総兵力の名前の札（`BattleStatus.Mei.Mikatagun` が入らないとき） | 味方 | Allied | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 名札の2行目（`Label.Kyoten.Detail.*`）で Forces を省いた Allied にそろえた、英語は約42px |
| `BattleStatus.MeiShort.Tekigun` | 1段目の右の総兵力の名前の札（`BattleStatus.Mei.Tekigun` が入らないとき） | 敵 | Enemy | なし | `src/shared/BattleStatus.luau:225`（出すのは `src/client/Controllers/BattleStatusController.luau:297`） | 訳案 | 名札の2行目の Enemy にそろえた、英語は約47px |
| `BattleStatus.Man` | 1段目の総兵力の数と、兵力差の数（10万以上） | {man}万 | ~{thousands}k | `{man}` 総兵力か兵力差の大きさを万の位で切り捨てた数、`{thousands}` 千の位で切り捨てた数（英語の案） | `src/shared/BattleStatus.luau:264`（出すのは `src/client/Controllers/BattleStatusController.luau:386,387,390`） | 訳案 | 10万（ManMin）より小さい数は丸めず、訳さない（README の「範囲」の数と時間）、英語は万でなく千の位で丸め、近い数と分かるよう頭に ~ を付ける（PM判断 2026-10-21。12万は ~120k。下の「総兵力と兵力差の数の書き方」）、数の作り方を言語で替える仕組みが要る、兵力差では ~ を符号の後ろに置く（+~249k）、英語は ~120k で約84px（26px の太字。~ の無い 120k は約67px）、日本語は 12万で約60px |
| `BattleStatus.Sa` | 3段目の中央（帳簿の戦い。`7bbfe62` の前は2段目） | 兵力差 {sa} | Troop Gap {sa} | `{sa}` 味方軍の総兵力 − 敵軍の総兵力（丸める前の整数）に符号を付けた数（「+{N}」「-{N}」、同じなら「0」。大きさが10万以上なら `BattleStatus.Man` で丸める） | `src/shared/BattleStatus.luau:133,274,276,278`（出すのは `src/client/Controllers/BattleStatusController.luau:390`） | 訳案 | 用語 兵力差、日本語の「兵力差」は `CONTEXT.md` の兵力差（総兵力の差を画面で短く書く語。PM判断 2026-10-21）、総兵力の差で勝率ではないので Lead・Advantage は採らない、兵力の Respawns と予備兵の Reserves は使わない、多い側の軍の色で出す、中央の列は文の見積もりに合わせて CENTER_MIN（136px）より広がる、`7bbfe62` から 14px の太字で、英語は +99999 と +~249k で約134px、日本語は約101px（16px のときは約153px と約115px）、狭い画面では最初に省く段 |
| `BattleStatus.Saishutsugeki` | 2段目の中央（帳簿の戦い。`7bbfe62` の前は3段目） | 再出撃 残り {heiryoku} | Respawns Left {heiryoku} | `{heiryoku}` 兵力（端数は切り捨て） | `src/shared/BattleStatus.luau:286`（出すのは `src/client/Controllers/BattleStatusController.luau:370`） | 訳案 | 用語 再出撃・兵力、Respawns Left は PM判断（2026-10-21）の仮採用、総兵力と取り違えさせないため、帳簿の戦いでは `BattleStatus.Heiryoku` の代わりに出す、ラベルを前に置き数で形を変えない（glossary.md の複数形）、`7bbfe62` から 16px の太字で、英語は兵力 25 で約148px、中央の列は文の見積もりで約167px に広がって収まる（12px のときは約111px） |
| `BattleStatus.SaishutsugekiNone` | 2段目の中央（帳簿の戦いで、出撃していない。`7bbfe62` の前は3段目） | 再出撃 残り - | Respawns Left - | なし | `src/shared/BattleStatus.luau:284`（出すのは `src/client/Controllers/BattleStatusController.luau:370`） | 訳案 | 用語 再出撃・兵力、`BattleStatus.HeiryokuNone` の代わり、英語は約132px（16px の太字。12px のときは約99px） |
| `BattleStatus.HeiryokuNone` | 中央の兵力（出撃していない。帳簿の戦いでは `BattleStatus.SaishutsugekiNone`） | 兵力 - | Respawns - | なし | `src/shared/BattleStatus.luau:74` | 訳案 | 用語 兵力（glossary.md の Respawns。PM判断 2026-10-21 で Reserves から直した） |
| `BattleStatus.Heiryoku` | 中央の兵力（帳簿の戦いでは `BattleStatus.Saishutsugeki`） | 兵力 {heiryoku} | Respawns {heiryoku} | `{heiryoku}` 兵力（端数は切り捨て） | `src/shared/BattleStatus.luau:76` | 訳案 | 用語 兵力（glossary.md の Respawns。PM判断 2026-10-21 で Reserves から直した。Reserves は予備兵の語）、帳簿の無い戦いの2段目の中央・18px の太字、`08d6b03` から中央の列は `haichiOf` が文の見積もりに合わせて決め、CENTER_MIN（136px）より狭くしない（前は 120px）、英語は兵力 25 で約124px（推定。`BattleStatus.Sa` と同じく、列の幅を文の見積もりで決める部品なので印を付けていない）、見直すときの候補の Respawns Left は 25 で約166px で、列は約186px に広がる |
| `BattleStatus.SoloShibo` | 中央の兵力の代わり（ソロの初回死亡敗北が効いている出撃） | 倒れたら敗北 | Defeat if downed | なし | `src/shared/BattleStatus.luau:32`（出すのは `src/client/Controllers/BattleStatusController.luau:165`） | 訳案 | 倒れるは秘計の知らせの down（`HikeiNotice.Failure.Down`）、敗北はリザルトの見出しの Defeat にそろえた、兵力の Respawns は含めない、`7bbfe62` から帳簿の戦いでは2段目の中央の 16px の太字、帳簿の無い戦いでは2段目の中央の 18px の太字で、中央の列は文の見積もりで広がる（英語で約167px と約186px）、英語は約136px と約153px で9割に届かない見込み（推定。`7bbfe62` で数え直して印を外した。`08d6b03` の前の中央 120px では、はみ出し注意だった）、日本語は約96px と約108px、狭い画面では文字を読める下限（12px）まで上げた大きさで数える、2段も入らない画面は残り時間と1段に並べる |

### 総兵力と兵力差の数の書き方

PM判断（2026-10-21）で採った下書きの決まりである。
英語の表示と、数の作り方を言語で替える仕組みはまだ無い。
日本語の画面の数の書き方（「{N}万」）は、この整理では変えていない。

| 決まり | 中身 |
|---|---|
| 差は丸める前の整数から求める | 兵力差は、丸める前の両軍の総兵力から引く。今のコードもそうなっている（`0ec31c3` と `5724161` のコードで確かめた。`7bbfe62` から試験値は別の Attribute から読むが、差の求め方は同じ）。サーバーは帳簿の軍団の残兵力の合計（`Gundan.soheiryokuOf`。帳簿の数は 0 以上の整数）を workspace の Attribute に書き（`GundanService.luau`）、画面は `BattleStatus.soheiryokuOf` で端数を切り捨てた整数を読む。`BattleStatus.saOf` がその整数どうしで差を引いてから、`BattleStatus.saText` が符号を付け、大きさだけを `BattleStatus.kazuText` が丸める |
| 丸めは表示だけ | 総兵力と兵力差の値は丸めない。戦況の枠（PlayerGui.BattleStatus.Panel）の Attribute の Sa には、丸める前の差が入る |
| 小さい数は整数のまま | 10万（ManMin）より小さい数は、日本語も英語も丸めずに整数で書く（英語も区切りの「,」を付けない）。今の帳簿の総兵力は数百から数千なので、どれも整数のまま出る |
| 英語の大きい数 | 10万以上は、千の位で切り捨てて「~{N}k」と書く（120000 は ~120k、119990 は ~119k）。切り替えの境は日本語と同じ ManMin にし、切り捨ても日本語の万と同じにする |
| 兵力差の符号 | 符号を先に、大きさを後に書く（+~249k、-~249k）。符号は丸めない。10万より小さい差（+1・-1 など）は整数のまま出すので、0 でない差が 0 に見えることは無い。0 は同じ数のときだけ |
| 100万以上 | 同じ決まりで ~1000k になる。今の帳簿の値では出ず、試験の窓口（`SetSoheiryoku`）で書いたときだけ出るので、M で書くかは決めていない |

近い数の印は、≈ と比べて ~ にした。

- ~ は ASCII の字なので、今の字体のまま出せる。≈（U+2248）は、字体によってはほかの字体で描かれる
- `BattleStatus.textWidth` は ~ を数字と同じ半角で数えるので、~120k は丸める前の 99999 と同じ 86px（26px）になり、境（99999 → 100000）で数の欄の見積もりが変わらない。≈ は全角として数えるので、≈120k は 95px になる
- ≈ は小さい太字では = と見分けにくいおそれがある（実際に描いて確かめていない）

近い数どうしでは、差の数が、出ている総兵力の数の差と合わないことがある。
120000 と 119990 は、英語では ~120k と ~119k で兵力差 +10、日本語では 12万と11万で兵力差 +10 になる。
英語は ~ で近い数と読めるが、日本語の「{N}万」には近い数の印が無い。
この形で差が読み取りにくければ、値を変えずに桁の書き方と語を見直す（PM判断 2026-10-21 の見直しの条件）。

桁の境目と、正・負・同数の幅の見積もりは次のとおりである。
PC の窓（scale 1）で、`BattleStatus.textWidth`（全角は文字の大きさ、半角は 0.66 倍、空白は 0.32 倍で切り上げ）と同じ考え方で数えた。
総兵力の数は 26px、兵力差は 14px の文である（`7bbfe62` で 16px から 14px にし、3段目に移った）。
中央の列は、兵力差の文の見積もりに 8px（TEXT_MARGIN）を足し、136px（CENTER_MIN）より狭くしない幅である。
符号の - は + と同じ半角で数えるので、負の数は正の数と同じ幅になる。

| 総兵力 | 日本語 | 英語 |
|---|---|---|
| 100〜999（今の 950 など） | 950（52px） | 950（52px） |
| 1000〜9999（今の 1200 など） | 9999（69px） | 9999（69px） |
| 10000〜99999 | 10000・99999（86px） | 10000・99999（86px） |
| 100000〜999999 | 10万・99万（61px） | ~100k・~999k（86px） |
| 1000000 | 100万（78px） | ~1000k（103px） |

| 兵力差 | 日本語 | 英語 | 中央の列（日本語・英語） |
|---|---|---|---|
| 0（同数） | 兵力差 0（56px） | Troop Gap 0（93px） | 136px・136px |
| ±1〜±9 | 兵力差 +1（65px） | Troop Gap +1（102px） | 136px・136px |
| ±10〜±99 | 兵力差 +90（75px） | Troop Gap +90（111px） | 136px・136px |
| ±100〜±999 | 兵力差 +999（84px） | Troop Gap +999（120px） | 136px・136px |
| ±1000〜±9999 | 兵力差 +9999（93px） | Troop Gap +9999（130px） | 136px・138px |
| ±10000〜±99999 | 兵力差 +10000（102px） | Troop Gap +10000（139px） | 136px・147px |
| ±100000〜±999999 | 兵力差 +10万（89px） | Troop Gap +~100k（139px） | 136px・147px |
| ±1000000 | 兵力差 +100万（98px） | Troop Gap +~1000k（148px） | 136px・156px |

- 日本語の中央の列は、どの差でも 136px のままである
- 英語は、4桁の差から中央の列が広がる（4桁で 138px、5桁と k の形で 147px）。`7bbfe62` から兵力差は3段目に1つだけ出すので、広がってもほかの項目は狭まらない（16px で2段目に出していた `0ec31c3` では、3桁から広がって両脇の士気のゲージが狭まった）
- 英語の名前の札は、長いほうの総兵力が4桁以上（1200 など）か k の形だと Allied Forces・Enemy Forces が入らず、Allied・Enemy になる見込み（日本語は 100万まで味方軍・敵軍のまま）
- どれも並べ方（`BattleStatus.haichiOf`）が使う推定で、README の「はみ出しの推定と対処案」の見積もり（字ごとの幅と、太字の 1.075 倍）とは数え方が違う。英語の実際の幅の合格は、英語を実際に描いてから決める

## ミニマップ

拠点の四角と北の印に重ねる1字（`MinimapController.luau`）。
英語も1字にした。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Minimap.Honjin` | 本陣の四角の字 | 本 | M | なし | `src/client/Controllers/MinimapController.luau:321` | 訳案 | main camp の M |
| `Minimap.Hyoroko` | 兵糧庫の拠点の四角の字 | 糧 | G | なし | `src/client/Controllers/MinimapController.luau:321` | 訳案 | Granary の G |
| `Minimap.Koritsu` | 孤立した拠点の四角の字 | 孤 | I | なし | `src/client/Controllers/MinimapController.luau:321` | 訳案 | isolated の I |
| `Minimap.North` | 北の印 | 北 | N | なし | `src/client/Controllers/MinimapController.luau:552` | 訳案 | 20×16px |

### 見ている味方部隊の詳細

#119 の `3b1f015` で、見ている味方部隊1つの詳細を、ミニマップの下（タッチの配置ではミニマップの左）に4行で出すようになった。
`7316576` から、PC の窓でも、ほかの部品（右下の秘計の枚・撃破数、左下の台詞など）と重なって詳細を置けない窓では出さない（秘計を持ち込んでいれば高さ 536 ピクセルより低い窓など。`b0367d1` で見出しの行を足してからは 552 ピクセル）。
`a37c59c` から、見ている味方部隊は、自分のキャラクターの位置から測ったカメラの向きの先の味方部隊にする（詳細の文は変わらない）。
キャラクターから 15 スタッド（`Config.luau` の Minimap 節の ChumokuMinDistance）以内の部隊は、向きでは選ばない。
`67ba100` から、そばでも、上忍に率いられた部隊と部隊を失った上忍だけは、画面の中央（6 度以内。ChumokuNearAngle）に 1.2 秒（ChumokuNearDelay）捉え続けたら選ぶ。
文は共有のモジュール `ButaiJotai.luau` にあり、`MinimapController.luau` が出す。
出典は `3b1f015` の時点の行である（`6632970` と `6cb9ed4` では「出すのは」の行が、`5172960` では出典と「出すのは」の行がずれた。README の「差分の追跡」）。
`b0367d1` と `5172960` で足した行の出典は、`5172960` の時点の行である（`Minimap.luau` と `MinimapController.luau` は、`b0367d1` では18行と4行前）。
部隊名の3行（`Minimap.Shosai.ButaiName.*`）の日本語は、`87339fe` で用語集の避ける語（隊・守備隊・伏兵隊）を使わない形に直した後の文である（出典の行は変わらない。README の「差分の追跡」）。

1行目は部隊名と札（苦戦・交戦終了。`5e0f6d3` から帳簿の戦いでは軍団の状態も）、2行目は状態と行き先か交戦の相手、3行目は兵数、4行目は士気と率いる上忍の体力である。
部隊名は、交戦の相手の `{aite}` と、迎え撃つ相手の `{ikisaki}` にも入る。
窓口で足した部隊は部隊名の代わりに部隊 ID を出すが、開発確認用なので表に入れていない（README の「範囲」）。
ミニマップの部隊に添える苦戦の印「!」は記号だけなので、訳さない（README の「範囲」）。

`b0367d1` から、PC では4行の上に見出しの行（`Minimap.Shosai.Midashi.*`）を足し、「◆ 注目中」に見ている対象の所在を添える。
所在は、拠点の範囲の中ならその拠点の名前、外なら近くの拠点（`Minimap.Shosai.Shozai.Chikaku`）か、近い2つの拠点の間（`Minimap.Shosai.Shozai.Aida`）である。
タッチの配置では見出しの行を出さず、1行目の部隊名の頭に「◆ 」を付ける。
同じ「◆」を、ミニマップの輪の上と、ワールドの見ている対象の上にも出す。
「◆」は記号だけなので、訳さない（README の「範囲」）。
注目中は、見ている味方部隊の「見ている」にそろえて Watching にした。

`b0367d1` から、部隊を失って生き残った味方の上忍も、見ている対象の候補にする。
選んだときは、1行目に上忍の名前（names.md の `Character.*.Name`。札は出さない）、2行目に上忍の動き、3行目に `Minimap.Shosai.Heisu.ButaiNashi`、4行目に `Minimap.Shosai.Shiki.JoninOnly` を出す。
上忍の動きは、合流（`Minimap.Shosai.Jotai.IdouTo` の「合流 → {合流先}」）、防備（`Minimap.Shosai.Jotai.Bobi`・`Minimap.Shosai.Jotai.BobiAt`）、挑発に乗った（`Minimap.Shosai.Jotai.Chohatsu`）、理由のある待機（`Minimap.Shosai.Jotai.TaikiRiyu`）、理由の無い待機（`Minimap.Shosai.Jotai.TaikiButaiNashi`）のどれかである。

`b0367d1` から、待機と移動の2行目を、サーバーが部隊と上忍の Attribute に書いた理由で書く。
#102 の `dd6b51b` から、サーバーが部隊の理由（Riyu）と判断が目指す拠点（Mokuhyo）、部隊を失った上忍の動き・理由・合流先（Jotai・Riyu・Ikisaki）を書く。
`5172960` で、理由の文を #102 の理由のコードに合わせ、動きの理由（`Minimap.Shosai.Idou.*`）と待つ理由（`Minimap.Shosai.Taiki.*`）に分けた（`b0367d1` の理由の文は無くなった。README の「拾った commit」）。
動きの理由（攻略・救援・帰還・再接続・撤退・突破・合流）は、進軍の2行目を「{理由} → {目指す拠点}」にする（目指す拠点が無ければ理由だけ）。
目指す拠点は、部隊は判断が目指す拠点（無ければ次に向かう拠点）、部隊を失った上忍は合流先である。
待つ理由（守備・交戦の順番待ち・潜伏中・戦力不足・帰り道なし・行き先が危険・停止中。`43d9dfb` から選び直し中も）は、待機の2行目を「待機（{理由}）」にする。
迎え撃ちは今までどおり `Minimap.Shosai.Jotai.Geigeki` で、目的地の差し替えと理由の無い進軍は `Minimap.Shosai.Jotai.ShingunTo`・`Minimap.Shosai.Jotai.Shingun`、理由の無い待機は `Minimap.Shosai.Jotai.Taiki` で出す。
拠点の守備の部隊は、目的地が無ければ「待機（守備）」になる。
英語では、動きの理由は行の頭に出るので頭を大文字にし、待つ理由は括弧の中に出るので小文字にした。
撤退と突破は敵軍の部隊だけが使う（`Config.luau` の Hoshin 節の TettaiGun）ので、今の味方部隊の詳細には出ない。
行き先が危険は部隊を失った上忍だけが使い、停止中は窓口の `SetHoshinAI` で判断を止めている間だけ出る（開発確認用）。

詳細は 200×76px（`b0367d1` から、PC は見出しの行を足して 200×92px）で、1行は約188px・14px（見出しと部隊名の行だけ太字）で折り返さず、はみ出すと末尾を切る。
札は部隊名の行の右端に 64×16px・14px の太字で重ね、札を出す間は部隊名の欄を約120px に狭める。
札の文は縮めず、末尾も切らない。
札の英訳案（At risk・Ended）は、PM判断（2026-10-19 09:45）で仮採用した短い案で書いた。
タッチの配置では詳細を枠ごと縮める（`UIScale`）ので、同じ見積もりになる。
タッチの配置の部隊名は、`b0367d1` から頭の「◆ 」の分だけ約18px 長くなる（`Minimap.Shosai.ButaiName.*` の備考）。
部隊名と拠点の名前の入る文は、今の英訳案で一番長い名前で数えた。
拠点は Foot of the Pass、部隊は Foot of the Pass Garrison と Test Jonin 1's Unit である。
所在の間の形は、一番長い2つの拠点の名前（Foot of the Pass と Fuma Main Camp）で数えた。
日本語は、拠点は峠のふもと、部隊は峠のふもとの守備と、一番長い試験の上忍1の部隊で数えた（所在の間の形は峠のふもとと風魔の本陣）。
「◆」は、日本語と同じ1倍の幅で数えた。

#119 #182 の `5e0f6d3` から、軍団の帳簿（#181）が有効な戦闘では、見ている部隊と部隊を失った上忍の軍団の予備兵を3行目の兵数に添える（`Minimap.Shosai.Heisu.*Yobi`）。
交戦中は幅に入れるため、相手の兵数（「  敵兵 {aiteHeisu}」）を省く（相手の名前は2行目に出す）。
健在でない軍団の状態（帰還・帰還不能・再編中・防備・再起待ち・退場）は、1行目の札に鋼の青の地で出す（`Minimap.Shosai.Fuda.Gundan.*`）。
苦戦と交戦終了の札があれば、そちらを先に出す。部隊を失った上忍の詳細でも、軍団の状態の札を出す。
文は部隊と上忍の Configuration の Attribute（Gundan・GundanYobihei・GundanJotai）から書き、帳簿の無い戦いでは今までどおり出さない。
画面上部の総兵力とは、別の行と言葉で読み分ける（予備兵は短い欄なので Reserves にし、再出撃の残り回数の兵力は Respawns 系の語にして分けた。PM判断 2026-10-21。glossary.md の「兵の数と再出撃の数の読み分け」）。
区切りの「・」は、見出しと同じく「/」にした。
予備兵の入る文は、兵数 40・予備兵 80 で数えた（開始時の予備兵は、`Config.luau` の Gundan 節の YobiheiRate で部隊の開始時の兵数の2倍）。
札の英訳案は語の形を優先し、64px に入らない3つ（Returning・Regrouping・Defending）には短い案を備考に書いた。
`5e0f6d3` で足した行の出典は、`0ec31c3` の時点の行である。

#181 #119 の `57a983f` から、帳簿の戦いでは、上忍と上忍が率いる部隊の2行目を、軍団の実際の状態で書く（交戦・交戦の順番待ち・挑発・停止中が先）。
再編中は、再編先にとどまっていれば `Minimap.Shosai.Jotai.Saihen`、再編先へ動いていれば `Minimap.Shosai.Jotai.SaihenIdou` である。
再編中断（`d76d6e0` の、再編先を失ったなどで再編を諦めた状態）は、選び直した先があれば `Minimap.Shosai.Jotai.ChudanTo`、向かえる先が無ければ `Minimap.Shosai.Jotai.ChudanMachi` である。
札に再編中断（`Minimap.Shosai.Fuda.Gundan.SaihenChudan`）が増え、上忍の率いない部隊（上忍の撃破の後に残った部隊・伏兵部隊）には、上忍の状態の札（再起待ち・退場）だけを出す。
再起待ちで予備兵が無いときは、3行目の予備兵の数の代わりに「予備兵なし」を添える（`Minimap.Shosai.Heisu.*YobiNashi`）。
文は部隊と上忍の Configuration の Attribute（GundanRiyu・GundanChudan・GundanSaki）から書く。
`57a983f` で足した行の出典は、`5724161` の時点の行である。
英語の理由の文は、行の頭に出る中断の理由（`Minimap.Shosai.Chudan.*`）は頭を大文字に、区切りの後ろに出る待つ理由（`Minimap.Shosai.GundanRiyu.*`）は小文字にした。

#181 #119 #102 の `43d9dfb` から、目的地の差し替えを外して次の方針の判断を待つ部隊は、止まっていれば2行目を「待機（選び直し中）」にする（`Minimap.Shosai.Taiki.Erabinaoshi`。動いていれば今の進軍の文のまま）。
差し替えを外すのは、帳簿の戦いで再編を終えた部隊・再編中断の先で健在に戻った部隊・率いる上忍が倒れた部隊と、窓口の `OverrideMokutekichi <部隊 ID> off` で外した部隊である。
判断を止めている間（窓口の `SetHoshinAI`）は、外した部隊をその場で止めて「待機（停止中）」にし、再編中断の部隊も2行目を軍団の状態の文でなく進軍か「待機（停止中）」で書く（札は再編中断のまま）。
動きの理由と待つ理由の再編・再編中断（`57a983f` で足した4行）は無くなり、再編中と再編中断の2行目は上の軍団の状態の文だけで書く（README の「消した文言」）。
帳簿の戦いで Attribute の届く順が前後し、部隊・上忍のつながりと軍団が率いる部隊（GundanButai）が食い違う間や、上忍が率いる部隊の理由と軍団の状態が合わない間は、軍団の状態を札にも2行目にも出さない（兵数の行の予備兵は残す）。
`43d9dfb` で足した行の出典は、`a38d7cd` の時点の行である。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Minimap.Shosai.Midashi.Plain` | 詳細の見出し（PC。所在が無い） | ◆ 注目中 | ◆ Watching | なし | `src/client/Controllers/MinimapController.luau:873` | 訳案 | 「◆」は記号だけで訳さない、所在を決める拠点が無いときに出す、英語は約83px |
| `Minimap.Shosai.Midashi.Shozai` | 詳細の見出し（PC） | ◆ 注目中 ・ {shozai} | ◆ Watching / {shozai} | `{shozai}` 見ている対象の所在（拠点の範囲の中ならその拠点の名前（names.md の `Kyoten.*.Name`。名前の無い拠点は拠点 ID の識別子）、外なら `Minimap.Shosai.Shozai.Chikaku` か `Minimap.Shosai.Shozai.Aida`） | `src/client/Controllers/MinimapController.luau:873` | 訳案 | 「◆」は記号だけで訳さない、区切りの「・」は「/」にした、はみ出し注意（推定。約188px・14px の太字で末尾を切る、間の形の Foot of the Pass と Fuma Main Camp で英語は約435px、近くの形の Foot of the Pass で約255px、日本語も峠のふもとと風魔の本陣の間で約266px、峠のふもとの近くで約196px で超える） |
| `Minimap.Shosai.Shozai.Chikaku` | 見出しの `{shozai}`（拠点の範囲の外で、近くに拠点がある） | {kyoten}の近く | Near {kyoten} | `{kyoten}` 範囲の縁から ShozaiNearDistance（40 スタッド。仮の値）以内の一番近い拠点の名前（拠点が1つだけなら、遠くてもその拠点） | `src/shared/Minimap.luau:288` | 訳案 | 見出しの `Minimap.Shosai.Midashi.Shozai` に入る、区切りの後ろなので頭を大文字にした、はみ出し注意の見積もりは見出しの行に付けた |
| `Minimap.Shosai.Shozai.Aida` | 見出しの `{shozai}`（拠点の範囲の外で、近くに拠点が無い） | {kyotenA}と{kyotenB}の間 | Between {kyotenA} and {kyotenB} | `{kyotenA}` 範囲の縁から一番近い拠点の名前、`{kyotenB}` 2番目に近い拠点の名前 | `src/shared/Minimap.luau:290` | 訳案 | 見出しの `Minimap.Shosai.Midashi.Shozai` に入る、区切りの後ろなので頭を大文字にした、はみ出し注意の見積もりは見出しの行に付けた |
| `Minimap.Shosai.ButaiName.Jonin` | 詳細の1行目の部隊名（上忍が率いる部隊） | {jonin}の部隊 | {jonin}'s Unit | `{jonin}` 率いる上忍の名前（names.md の `Character.*.Name`） | `src/shared/ButaiJotai.luau:138`（出すのは `src/client/Controllers/MinimapController.luau:798`） | 訳案 | 率いる上忍が倒れても変えない、はみ出し注意（推定。札を出す間は約120px・14px の太字で末尾を切る、Test Jonin 1 で英語は約140px、日本語は約120px で札を出す間はぎりぎり。`b0367d1` からタッチの配置では頭に「◆ 」が付き、英語は約159px、日本語も約140px で札を出す間は超える） |
| `Minimap.Shosai.ButaiName.Fukuhei` | 詳細の1行目の部隊名（伏兵部隊） | 伏兵部隊 | Ambush Unit | なし | `src/shared/ButaiJotai.luau:140`（出すのは `src/client/Controllers/MinimapController.luau:798`） | 訳案 | 伏兵は秘計の名前の Ambush（glossary.md の伏兵部隊） |
| `Minimap.Shosai.ButaiName.Shubi` | 詳細の1行目の部隊名（拠点の守備の部隊） | {kyoten}の守備 | {kyoten} Garrison | `{kyoten}` 守備する拠点の名前（names.md の `Kyoten.*.Name`。名前の無い拠点は拠点 ID の識別子） | `src/shared/ButaiJotai.luau:142`（出すのは `src/client/Controllers/MinimapController.luau:798`） | 訳案 | 守備は Garrison（glossary.md の守備）、はみ出し注意（推定。約188px、札を出す間は約120px・14px の太字で末尾を切る、Foot of the Pass で英語は約185px、日本語は約112px で札を出す間は9割を超える。`b0367d1` からタッチの配置では頭に「◆ 」が付き、英語は約204px で札が無くても超え、日本語も約131px で札を出す間は超える） |
| `Minimap.Shosai.Fuda.Kusen` | 詳細の1行目の札（苦戦） | 苦戦 | At risk | なし | `src/shared/ButaiJotai.luau:78`（出すのは `src/client/Controllers/MinimapController.luau:801`） | 訳案 | 交戦中に兵数が交戦を始めたときの半分（KusenRate）以下になった部隊、PM判断（2026-10-19 09:45）で仮採用した短い案、判定は敵との優劣ではないので Losing は採らない、札だけでなく、3行目の兵数の変化（`Minimap.Shosai.Heisu.Kosen` の {kijun}→{heisu}）とミニマップの苦戦の印「!」と合わせて意味を伝える、英語は約47px で札に収まる見込み（推定。札 64px・14px の太字で縮めない。前の案の Struggling は約74px で札を超える見込みだった）、日本語は約28px |
| `Minimap.Shosai.Fuda.Owari` | 詳細の1行目の札（交戦終了） | 交戦終了 | Ended | なし | `src/shared/ButaiJotai.luau:79`（出すのは `src/client/Controllers/MinimapController.luau:801`） | 訳案 | 交戦が終わってから KosenOwariTime 秒だけ出す、交戦は glossary.md の交戦、PM判断（2026-10-19 09:45）で仮採用した短い案、2行目が Engaged vs … から進軍か待機に替わることと合わせて、交戦が終わったことを伝える、英語は約47px で札に収まる見込み（推定。札 64px・14px の太字で縮めない。前の案の Disengaged は約87px で札を超える見込みだった）、日本語は約56px |
| `Minimap.Shosai.Jotai.Kosen` | 詳細の2行目（交戦） | 交戦 vs {aite} | Engaged vs {aite} | `{aite}` 交戦の相手の部隊名（`Minimap.Shosai.ButaiName.*`。分からなければ `Minimap.Shosai.Jotai.AiteFallback`） | `src/shared/ButaiJotai.luau:155`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | はみ出し注意（推定。約188px・14px で末尾を切る、相手が Foot of the Pass Garrison で英語は約258px、Test Jonin 1's Unit で約216px、日本語は試験の上忍1の部隊で約174px で9割を超え、峠のふもとの守備で約165px） |
| `Minimap.Shosai.Jotai.AiteFallback` | 詳細の2行目の `{aite}` | 敵の部隊 | enemy unit | なし | `src/shared/ButaiJotai.luau:155` | 訳案 | 交戦の相手の部隊名が分からないときに入る（Engaged vs enemy unit は約157px） |
| `Minimap.Shosai.Jotai.Shingun` | 詳細の2行目（進軍、行き先の名前が無い） | 進軍 | Advancing | なし | `src/shared/ButaiJotai.luau:159`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 |  |
| `Minimap.Shosai.Jotai.ShingunTo` | 詳細の2行目（進軍） | 進軍 → {ikisaki} | Advancing → {ikisaki} | `{ikisaki}` 向かっている拠点の名前（names.md の `Kyoten.*.Name`。名前の無い拠点は拠点 ID の識別子） | `src/shared/ButaiJotai.luau:161`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | はみ出し注意（推定。約188px・14px で末尾を切る、Foot of the Pass で英語は約207px、日本語は約120px） |
| `Minimap.Shosai.Jotai.Geigeki` | 詳細の2行目（迎え撃ちに向かう進軍） | 迎撃 → {ikisaki} | Intercepting → {ikisaki} | `{ikisaki}` 迎え撃つ相手の部隊名（`Minimap.Shosai.ButaiName.*`） | `src/shared/ButaiJotai.luau:161`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | はみ出し注意（推定。約188px・14px で末尾を切る、相手が Test Jonin 1's Unit で英語は約232px、日本語も試験の上忍1の部隊で約171px で9割を超える） |
| `Minimap.Shosai.Jotai.Taiki` | 詳細の2行目（待機） | 待機 | Holding | なし | `src/shared/ButaiJotai.luau:167`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 |  |
| `Minimap.Shosai.Jotai.TaikiSenpuku` | 詳細の2行目（潜んでいる伏兵部隊） | 待機（潜伏中） | Holding (in hiding) | なし | `src/shared/ButaiJotai.luau:163`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 |  |
| `Minimap.Shosai.Jotai.TaikiJunban` | 詳細の2行目（交戦中の敵の手前で待つ部隊） | 待機（交戦の順番待ち） | Holding (waiting to engage) | なし | `src/shared/ButaiJotai.luau:165`（出すのは `src/client/Controllers/MinimapController.luau:805`） | 訳案 | 交戦は glossary.md の交戦、ぎりぎり（推定。約188px・14px、英語は約182px、日本語は約154px） |
| `Minimap.Shosai.Jotai.IdouTo` | 詳細の2行目（理由のある移動） | {riyu} → {mokuhyo} | {riyu} → {mokuhyo} | `{riyu}` 動きの理由（`Minimap.Shosai.Idou.*`）、`{mokuhyo}` 目指す拠点の名前（部隊は判断が目指す拠点の Mokuhyo、無ければ次に向かう拠点。部隊を失った上忍は合流先） | `src/shared/ButaiJotai.luau:214,278`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 部隊の理由のある進軍と、部隊を失った上忍の合流で出す、目指す拠点が無ければ `{riyu}` だけを出す、はみ出し注意（推定。約188px・14px で末尾を切る、Breaking through → Foot of the Pass で英語は約249px、撤退と突破を出さない今の味方部隊でも Reconnecting → Foot of the Pass で約228px、日本語は再接続 → 峠のふもとで約134px） |
| `Minimap.Shosai.Jotai.TaikiRiyu` | 詳細の2行目（理由のある待機） | 待機（{riyu}） | Holding ({riyu}) | `{riyu}` 待つ理由（`Minimap.Shosai.Taiki.*`） | `src/shared/ButaiJotai.luau:223,285`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 部隊の待機と、部隊を失った上忍の待機で出す、ぎりぎり（推定。約188px・14px、交戦の順番待ちで英語は約182px（`Minimap.Shosai.Jotai.TaikiJunban` と同じ文）、日本語は約154px） |
| `Minimap.Shosai.Jotai.Bobi` | 部隊を失った上忍の2行目（防備、守る先が無い） | 防備 | Defending | なし | `src/shared/ButaiJotai.luau:280`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 合流先に着いた後にとどまる |
| `Minimap.Shosai.Jotai.BobiAt` | 部隊を失った上忍の2行目（防備） | 防備（{ikisaki}） | Defending {ikisaki} | `{ikisaki}` 合流先の拠点の名前 | `src/shared/ButaiJotai.luau:280`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 合流先に着いた後にとどまる、括弧を使わずに Defending の後ろに置いた、ぎりぎり（推定。約188px・14px で末尾を切る、Foot of the Pass で英語は約185px、日本語は約126px） |
| `Minimap.Shosai.Jotai.Chohatsu` | 部隊を失った上忍の2行目（挑発で誘い出されている） | 挑発に乗った | Lured by Taunt | なし | `src/shared/ButaiJotai.luau:282`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 挑発は秘計の名前の Taunt（hikei-tokugi.md の `Hikei.Chohatsu.Name`）、誘い出すは挑発の説明の Lure にそろえた、英語は約104px |
| `Minimap.Shosai.Jotai.TaikiButaiNashi` | 部隊を失った上忍の2行目（理由の無い待機） | 待機（部隊なし） | Holding (no unit) | なし | `src/shared/ButaiJotai.luau:285`（出すのは `src/client/Controllers/MinimapController.luau:887`） | 訳案 | 部隊は glossary.md の Unit、サーバーが理由をまだ書いていない間（部隊を失った直後と、挑発が外れて次の判断までの間）に出る、英語は約111px |
| `Minimap.Shosai.Heisu.Plain` | 詳細の3行目（進軍と待機） | 兵 {heisu} | Troops {heisu} | `{heisu}` 兵数（端数は切り捨て） | `src/shared/ButaiJotai.luau:172`（出すのは `src/client/Controllers/MinimapController.luau:810`） | 訳案 | 兵は兵数の Troops |
| `Minimap.Shosai.Heisu.Kosen` | 詳細の3行目（交戦） | 兵 {kijun}→{heisu}  敵兵 {aiteHeisu} | Troops {kijun}→{heisu}  Enemy Troops {aiteHeisu} | `{kijun}` 交戦を始めたときの兵数、`{heisu}` 今の兵数、`{aiteHeisu}` 交戦の相手の兵数（どれも端数は切り捨て） | `src/shared/ButaiJotai.luau:178,182`（出すのは `src/client/Controllers/MinimapController.luau:810`） | 訳案 | 「  敵兵 {aiteHeisu}」は相手の兵数が分かるときだけ足す、はみ出し注意（推定。約188px・14px で末尾を切る、兵数 40 で英語は約224px、日本語は約123px） |
| `Minimap.Shosai.Heisu.ButaiNashi` | 部隊を失った上忍の3行目 | 部隊なし | No unit | なし | `src/shared/ButaiJotai.luau:300`（出すのは `src/client/Controllers/MinimapController.luau:889`） | 訳案 | 兵数の代わりに出す、部隊は glossary.md の Unit |
| `Minimap.Shosai.Shiki.Plain` | 詳細の4行目（率いる上忍がいない） | 士気 {shiki} | Morale {shiki} | `{shiki}` 部隊の士気（四捨五入） | `src/shared/ButaiJotai.luau:195`（出すのは `src/client/Controllers/MinimapController.luau:811`） | 訳案 |  |
| `Minimap.Shosai.Shiki.Jonin` | 詳細の4行目（上忍が率いる部隊） | 士気 {shiki}  上忍 {joninHealth}/{joninMaxHealth} 低下 | Morale {shiki}  Jonin {joninHealth}/{joninMaxHealth} Low | `{shiki}` 部隊の士気（四捨五入）、`{joninHealth}` 率いる上忍の体力（端数は切り上げ）、`{joninMaxHealth}` 体力の上限 | `src/shared/ButaiJotai.luau:195,201,203`（出すのは `src/client/Controllers/MinimapController.luau:811`） | 訳案 | 用語 上忍、「 低下」は体力が上限の半分（JoninHealthLow）以下のときだけ足して行を赤くする、はみ出し注意（推定。約188px・14px で末尾を切る、士気 100・体力 600/600 で英語は約210px、日本語も約185px で9割を超える） |
| `Minimap.Shosai.Shiki.JoninOnly` | 部隊を失った上忍の4行目 | 上忍 {joninHealth}/{joninMaxHealth} 低下 | Jonin {joninHealth}/{joninMaxHealth} Low | `{joninHealth}` 上忍の体力（端数は切り上げ）、`{joninMaxHealth}` 体力の上限 | `src/shared/ButaiJotai.luau:291,293`（出すのは `src/client/Controllers/MinimapController.luau:890`） | 訳案 | 用語 上忍、士気は出さない、「 低下」は `Minimap.Shosai.Shiki.Jonin` と同じく上限の半分以下のときだけ足して行を赤くする、英語は 600/600 で約129px |
| `Minimap.Shosai.Idou.Koryaku` | 2行目の `{riyu}`（動きの理由） | 攻略 | Attacking | なし | `src/shared/ButaiJotai.luau:109` | 訳案 | 方針の攻略で、相手の拠点へ向かうか中で攻めている、行の頭に出るので頭を大文字にした（Attacking → {mokuhyo}） |
| `Minimap.Shosai.Idou.Kyuen` | 2行目の `{riyu}`（動きの理由） | 救援 | Relieving | なし | `src/shared/ButaiJotai.luau:110` | 訳案 | 用語 救援、救援が要る味方の拠点へ向かうか中にいる、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Kikan` | 2行目の `{riyu}`（動きの理由） | 帰還 | Returning | なし | `src/shared/ButaiJotai.luau:111` | 訳案 | 担当の拠点か自分の軍の拠点へ戻る、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Saisetsuzoku` | 2行目の `{riyu}`（動きの理由） | 再接続 | Reconnecting | なし | `src/shared/ButaiJotai.luau:112` | 訳案 | 孤立した部隊が、兵站をつなぎ直すための相手の拠点へ向かうか中で攻めている、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Tettai` | 2行目の `{riyu}`（動きの理由） | 撤退 | Retreating | なし | `src/shared/ButaiJotai.luau:113` | 訳案 | 本陣攻めの後方を失った敵軍の部隊だけが使うので、今の味方部隊の詳細には出ない、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Toppa` | 2行目の `{riyu}`（動きの理由） | 突破 | Breaking through | なし | `src/shared/ButaiJotai.luau:114` | 訳案 | `Minimap.Shosai.Idou.Tettai` と同じく今の味方部隊の詳細には出ない、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Idou.Gouryu` | 2行目の `{riyu}`（動きの理由） | 合流 | Joining | なし | `src/shared/ButaiJotai.luau:115` | 訳案 | 部隊を失った上忍が合流先の拠点へ歩いている間に出す、行の頭に出るので頭を大文字にした、`CONTEXT.md` の再編（部隊の立て直し）と分けるため Regrouping にしなかった |
| `Minimap.Shosai.Taiki.Shubi` | 2行目の `{riyu}`（待つ理由） | 守備 | garrison | なし | `src/shared/ButaiJotai.luau:120` | 訳案 | 担当の拠点か自分の軍の拠点にとどまる、守備は glossary.md の Garrison、括弧の中に出るので小文字にした（Holding (garrison)） |
| `Minimap.Shosai.Taiki.Junban` | 2行目の `{riyu}`（待つ理由） | 交戦の順番待ち | waiting to engage | なし | `src/shared/ButaiJotai.luau:121` | 訳案 | `Minimap.Shosai.Jotai.TaikiJunban` の括弧の中と同じ文で、同じ訳にした |
| `Minimap.Shosai.Taiki.Senpuku` | 2行目の `{riyu}`（待つ理由） | 潜伏中 | in hiding | なし | `src/shared/ButaiJotai.luau:122` | 訳案 | `Minimap.Shosai.Jotai.TaikiSenpuku` の括弧の中と同じ文で、同じ訳にした |
| `Minimap.Shosai.Taiki.Senryoku` | 2行目の `{riyu}`（待つ理由） | 戦力不足 | too few troops | なし | `src/shared/ButaiJotai.luau:123` | 訳案 | 用語 兵数、孤立して、つなぎ直す拠点を攻める兵数が足りないので待つ、括弧の中に出るので小文字にした、英語は Holding (too few troops) で約157px |
| `Minimap.Shosai.Taiki.KeiroNashi` | 2行目の `{riyu}`（待つ理由） | 帰り道なし | no way back | なし | `src/shared/ButaiJotai.luau:124` | 訳案 | 行ける先が無いので待つ、括弧の中に出るので小文字にした |
| `Minimap.Shosai.Taiki.Kiken` | 2行目の `{riyu}`（待つ理由） | 行き先が危険 | danger ahead | なし | `src/shared/ButaiJotai.luau:125` | 訳案 | 部隊を失った上忍だけが使う（たどれる拠点がすべて危険）、直訳の destination unsafe は Holding (destination unsafe) で約190px で詳細の1行を超える見込みなので、短い形にした |
| `Minimap.Shosai.Taiki.Teishi` | 2行目の `{riyu}`（待つ理由） | 停止中 | halted | なし | `src/shared/ButaiJotai.luau:126` | 訳案 | 窓口の `SetHoshinAI` で判断を止めている間だけ出る（開発確認用）、括弧の中に出るので小文字にした |
| `Minimap.Shosai.Fuda.Gundan.Kikan` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 帰還 | Returning | なし | `src/shared/ButaiJotai.luau:128`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 動きの理由の帰還（`Minimap.Shosai.Idou.Kikan`）と同じ訳にした、はみ出し注意（推定。札 64px・14px の太字で縮めない、英語は約69px、短い案の Return は約47px、日本語は約28px） |
| `Minimap.Shosai.Fuda.Gundan.KikanFuno` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 帰還不能 | Cut off | なし | `src/shared/ButaiJotai.luau:129`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 再編できる味方の拠点へ戻れない、直訳に近い Stranded は約65px で札を超える見込みなので短い形にした、孤立（Isolated。兵站線が切れた拠点）とは別の語にした、英語は約47px、日本語は約56px |
| `Minimap.Shosai.Fuda.Gundan.Saihen` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 再編中 | Regrouping | なし | `src/shared/ButaiJotai.luau:130`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 用語 再編（glossary.md の Regroup）、合流（Joining）とは別の語、はみ出し注意（推定。札 64px・14px の太字で縮めない、英語は約83px、短い案の Regroup は約60px でぎりぎり、日本語は約42px） |
| `Minimap.Shosai.Fuda.Gundan.Bobi` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 防備 | Defending | なし | `src/shared/ButaiJotai.luau:131`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 部隊を失った上忍の2行目の防備（`Minimap.Shosai.Jotai.Bobi`）と同じ訳にした、はみ出し注意（推定。札 64px・14px の太字で縮めない、英語は約74px、短い案の Defend は約51px、日本語は約28px） |
| `Minimap.Shosai.Fuda.Gundan.Saikimachi` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 再起待ち | Rallying | なし | `src/shared/ButaiJotai.luau:132`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 用語 再起（glossary.md の Rally）、再出撃の Respawn は使わない（`CONTEXT.md` の再起の _Avoid_）、予備兵が無いときも同じ札、ぎりぎり（推定。札 64px・14px の太字で縮めない、英語は約60px、日本語は約56px） |
| `Minimap.Shosai.Fuda.Gundan.Taijo` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 退場 | Out | なし | `src/shared/ButaiJotai.luau:133`（出すのは `src/client/Controllers/MinimapController.luau:902`） | 訳案 | 用語 退場（glossary.md の Out）、全滅・消滅に当たる Eliminated・Destroyed は採らない（`CONTEXT.md` の退場の _Avoid_）、英語は約24px |
| `Minimap.Shosai.Heisu.PlainYobi` | 詳細の3行目（帳簿の戦いの進軍と待機） | 兵 {heisu} ・ 予備 {yobihei} | Troops {heisu} / Reserves {yobihei} | `{heisu}` 兵数、`{yobihei}` 部隊が属する軍団の予備兵（どちらも端数は切り捨て） | `src/shared/ButaiJotai.luau:273,275`（「 ・ 予備 {yobihei}」は `src/shared/ButaiJotai.luau:137,263`。出すのは `src/client/Controllers/MinimapController.luau:911`） | 訳案 | 用語 予備兵（glossary.md の Reserve Troops。短い欄なので Reserves）、兵力は Respawns にして分けた、英語は約167px（PM判断 2026-10-21 の前の Standby では約158px）、日本語は約106px |
| `Minimap.Shosai.Heisu.KosenYobi` | 詳細の3行目（帳簿の戦いの交戦） | 兵 {kijun}→{heisu} ・ 予備 {yobihei} | Troops {kijun}→{heisu} / Reserves {yobihei} | `{kijun}` 交戦を始めたときの兵数、`{heisu}` 今の兵数、`{yobihei}` 部隊が属する軍団の予備兵（どれも端数は切り捨て） | `src/shared/ButaiJotai.luau:279,283`（「 ・ 予備 {yobihei}」は `src/shared/ButaiJotai.luau:137,263`。出すのは `src/client/Controllers/MinimapController.luau:911`） | 訳案 | 用語 予備兵、相手の兵数は省く、はみ出し注意（推定。約188px・14px で末尾を切る、兵数 40・予備兵 80 で英語は約197px（Standby では約189px）、日本語は約137px）、短い案の Spare は会計の語として使わない（PM判断 2026-10-21） |
| `Minimap.Shosai.Heisu.ButaiNashiYobi` | 部隊を失った上忍の3行目（帳簿の戦い） | 部隊なし ・ 予備 {yobihei} | No unit / Reserves {yobihei} | `{yobihei}` 上忍の軍団の予備兵（端数は切り捨て） | `src/shared/ButaiJotai.luau:356`（「 ・ 予備 {yobihei}」は `src/shared/ButaiJotai.luau:137,263`。出すのは `src/client/Controllers/MinimapController.luau:911`） | 訳案 | 用語 予備兵、`Minimap.Shosai.Heisu.ButaiNashi` に予備兵を添えた形、英語は約146px（Standby では約137px）、日本語は約127px |
| `Minimap.Shosai.Fuda.Gundan.SaihenChudan` | 詳細の1行目の札（軍団の状態。帳簿の戦い） | 再編中断 | Disrupted | なし | `src/shared/ButaiJotai.luau:142`（出すのは `src/client/Controllers/MinimapController.luau:910`） | 訳案 | 用語 再編中断（glossary.md の Disrupted）、`57a983f` で足した、選び直した先へ向かう間も、向かえずに待つ間も同じ札、停止中（`Minimap.Shosai.Taiki.Teishi` の halted）と重なる Halted は採らない、はみ出し注意（推定。札 64px・14px の太字で縮めない、英語は約69px、短い案の Stalled は約51px、日本語は約56px） |
| `Minimap.Shosai.Jotai.Saihen` | 詳細の2行目（上忍と上忍が率いる部隊。軍団が再編中で、再編先にとどまっている） | 再編中（{saki}） | Regrouping at {saki} | `{saki}` 軍団の再編先の拠点の名前（無ければ部隊が目指す拠点か上忍の行き先。どれも無ければ「再編中」だけで、英語は Regrouping） | `src/shared/ButaiJotai.luau:167,288`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | 用語 再編、部隊を失った上忍の詳細の2行目にも出す、括弧を使わずに at でつないだ、はみ出し注意（推定。約188px・14px で末尾を切る、Foot of the Pass で英語は約210px、日本語は峠のふもとで約140px） |
| `Minimap.Shosai.Jotai.SaihenIdou` | 詳細の2行目（軍団が再編中で、再編先へ動いている） | 再編 → {saki} | Regrouping → {saki} | `{saki}` 再編先（`Minimap.Shosai.Jotai.Saihen` と同じ。無ければ「再編」だけ） | `src/shared/ButaiJotai.luau:168,288`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | 用語 再編、札の再編中（`Minimap.Shosai.Fuda.Gundan.Saihen`）と同じ Regrouping（同じ訳にした動きの理由の再編 `Minimap.Shosai.Idou.Saihen` は `43d9dfb` で消した）、合流（Joining）とは別の語、はみ出し注意（推定。Foot of the Pass で英語は約211px、日本語は約120px） |
| `Minimap.Shosai.Jotai.ChudanTo` | 詳細の2行目（軍団が再編中断で、選び直した先へ向かう） | {chudan} → {saki} | {chudan} → {saki} | `{chudan}` 中断の理由（`Minimap.Shosai.Chudan.*`。分からなければ札の「再編中断」）、`{saki}` 選び直した再編先の拠点の名前 | `src/shared/ButaiJotai.luau:294`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | はみ出し注意（推定。約188px・14px で末尾を切る、Base lost → Foot of the Pass で英語は約199px、日本語は拠点喪失 → 峠のふもとで約148px） |
| `Minimap.Shosai.Jotai.ChudanMachi` | 詳細の2行目（軍団が再編中断で、向かえる先が無い） | {chudan}・{machi} | {chudan} / {machi} | `{chudan}` 中断の理由、`{machi}` 待つ理由（`Minimap.Shosai.GundanRiyu.*`。分からなければ `Minimap.Shosai.Jotai.Erabinaoshi`） | `src/shared/ButaiJotai.luau:301`（出すのは `src/client/Controllers/MinimapController.luau:917`） | 訳案 | 区切りの「・」は「/」にした、道が切れてほかにも向かえる先が無い（中断の理由も待つ理由も経路なし）ときは `{chudan}` だけ、ぎりぎり（推定。約188px・14px、Base lost / no destination で英語は約174px、日本語は拠点喪失・行き先なしで約140px） |
| `Minimap.Shosai.Jotai.Erabinaoshi` | 2行目の `{machi}`（再編中断で、向かう先をまだ選んでいない間） | 選び直し中 | rerouting | なし | `src/shared/ButaiJotai.luau:170` | 訳案 | 方針の判断の間隔まで出る、区切りの後ろなので小文字にした、`43d9dfb` から待つ理由の `Minimap.Shosai.Taiki.Erabinaoshi` も同じ文（同じ訳） |
| `Minimap.Shosai.Chudan.Soshitsu` | 2行目の `{chudan}`（再編中断の理由） | 拠点喪失 | Base lost | なし | `src/shared/ButaiJotai.luau:152` | 訳案 | 再編先の拠点を失った、行の頭に出るので頭を大文字にした |
| `Minimap.Shosai.Chudan.Koritsu` | 2行目の `{chudan}`（再編中断の理由） | 孤立 | Isolated | なし | `src/shared/ButaiJotai.luau:153` | 訳案 | 再編先が兵站線から切れた、孤立は glossary.md の Isolated |
| `Minimap.Shosai.Chudan.Kiken` | 2行目の `{chudan}`（再編中断の理由） | 危険 | Danger | なし | `src/shared/ButaiJotai.luau:154` | 訳案 | 再編先の範囲に相手の部隊がいる、待つ理由の行き先が危険（danger ahead）と語をそろえた |
| `Minimap.Shosai.Chudan.NoRoute` | 2行目の `{chudan}`（再編中断の理由） | 経路なし | No route | なし | `src/shared/ButaiJotai.luau:155` | 訳案 | 再編先への道が切れた |
| `Minimap.Shosai.GundanRiyu.NoCandidate` | 2行目の `{machi}`（再編中断で向かえる先が無い理由） | 行き先なし | no destination | なし | `src/shared/ButaiJotai.luau:160` | 訳案 | 区切りの後ろなので小文字にした |
| `Minimap.Shosai.GundanRiyu.Kiken` | 2行目の `{machi}` | 行き先が危険 | danger ahead | なし | `src/shared/ButaiJotai.luau:161` | 訳案 | `Minimap.Shosai.Taiki.Kiken` と同じ文で、同じ訳にした |
| `Minimap.Shosai.GundanRiyu.NoRoute` | 2行目の `{machi}` | 帰り道なし | no way back | なし | `src/shared/ButaiJotai.luau:162` | 訳案 | `Minimap.Shosai.Taiki.KeiroNashi` と同じ文で、同じ訳にした |
| `Minimap.Shosai.GundanRiyu.NoYobihei` | 2行目の `{machi}` | 予備兵なし | no reserves | なし | `src/shared/ButaiJotai.luau:163` | 訳案 | 用語 予備兵（短い欄なので Reserves） |
| `Minimap.Shosai.Heisu.PlainYobiNashi` | 詳細の3行目（帳簿の戦いの進軍と待機。再起待ちで予備兵が無い） | 兵 {heisu} ・ 予備兵なし | Troops {heisu} / No reserves | `{heisu}` 兵数（端数は切り捨て） | `src/shared/ButaiJotai.luau:362`（「 ・ 予備兵なし」は `src/shared/ButaiJotai.luau:174,346`。出すのは `src/client/Controllers/MinimapController.luau:919`） | 訳案 | 用語 予備兵、英語は約162px、日本語は約127px |
| `Minimap.Shosai.Heisu.KosenYobiNashi` | 詳細の3行目（帳簿の戦いの交戦。再起待ちで予備兵が無い） | 兵 {kijun}→{heisu} ・ 予備兵なし | Troops {kijun}→{heisu} / No reserves | `{kijun}` 交戦を始めたときの兵数、`{heisu}` 今の兵数 | `src/shared/ButaiJotai.luau:368`（「 ・ 予備兵なし」は `src/shared/ButaiJotai.luau:174,346`。出すのは `src/client/Controllers/MinimapController.luau:919`） | 訳案 | 用語 予備兵、相手の兵数は省く、はみ出し注意（推定。約188px・14px で末尾を切る、兵数 40 で英語は約193px、日本語は約158px） |
| `Minimap.Shosai.Heisu.ButaiNashiYobiNashi` | 部隊を失った上忍の3行目（帳簿の戦い。再起待ちで予備兵が無い） | 部隊なし ・ 予備兵なし | No unit / No reserves | なし | `src/shared/ButaiJotai.luau:453`（「 ・ 予備兵なし」は `src/shared/ButaiJotai.luau:174,346`。出すのは `src/client/Controllers/MinimapController.luau:919`） | 訳案 | 用語 予備兵、英語は約141px、日本語は約148px |
| `Minimap.Shosai.Taiki.Erabinaoshi` | 2行目の `{riyu}`（待つ理由） | 選び直し中 | rerouting | なし | `src/shared/ButaiJotai.luau:215`（文は `src/shared/ButaiJotai.luau:187` の `ERABINAOSHI`） | 訳案 | `43d9dfb` で足した、目的地の差し替えを外した部隊が止まって次の方針の判断を待つ間に出す（方針の判断の間隔まで）、再編中断の `{machi}` の `Minimap.Shosai.Jotai.Erabinaoshi` と同じ文で、同じ訳にした、括弧の中に出るので小文字にした、英語は Holding (rerouting) で約123px、日本語は待機（選び直し中）で約126px |

## 秘計の知らせ

画面の右上（ミニマップの左）に積む知らせ（`HikeiNotice.luau`）。
見出しは秘計の名前で、下の文は約294px・14px の1行（はみ出すと末尾を切る）。
敵軍の上忍と首領が秘計を使ったときも、発動・打ち消し・期限切れの知らせを出撃メンバー全員に出す（失敗の知らせは、プレイヤーの本人だけに出す）。
敵軍が秘計を持ち込むのは、試験用ステージと、`6cb9ed4`（#135）からの伊賀1・敗北確認だけである（窓口の `SetHikeiMochikomi` で入れたときを除く）。
`eda2f60`（#135）から、試験用ステージの持ち込みも伊賀1・敗北確認と同じ割り当てになった。
試験の上忍1は挑発・落石、試験の上忍2は兵糧庫・爆破罠、試験の首領は鬼神化・大喝・伏兵を持つ。
どちらのステージでも、敵軍の鬼神化と大喝の知らせの `{user}` に入るのは試験の首領だけである。
通常の伊賀1の敵軍は持ち込まない（README の「出る場面が変わった文言」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `HikeiNotice.Failure.NoSlot` | 知らせの下の文（失敗の理由） | その番号の秘計は持ち込んでいません | No stratagem in that slot | なし | `src/shared/HikeiNotice.luau:31` | 訳案 | 用語 秘計 |
| `HikeiNotice.Failure.Used` | 知らせの下の文（失敗の理由） | この戦いで使用済みです | Already used in this battle | なし | `src/shared/HikeiNotice.luau:32` | 訳案 |  |
| `HikeiNotice.Failure.NotBattle` | 知らせの下の文（失敗の理由） | 戦闘中だけ使えます | Only usable during battle | なし | `src/shared/HikeiNotice.luau:33` | 訳案 |  |
| `HikeiNotice.Failure.Down` | 知らせの下の文（失敗の理由） | 倒れている間は使えません | Can't use while down | なし | `src/shared/HikeiNotice.luau:34` | 訳案 |  |
| `HikeiNotice.Failure.NotReady` | 知らせの下の文（失敗の理由） | この秘計はまだ使えません | This stratagem can't be used yet | なし | `src/shared/HikeiNotice.luau:35` | 訳案 | 用語 秘計 |
| `HikeiNotice.Failure.NoTarget` | 知らせの下の文（失敗の理由） | 近くに対象がありません | No target nearby | なし | `src/shared/HikeiNotice.luau:36` | 訳案 |  |
| `HikeiNotice.Failure.AlreadyActive` | 知らせの下の文（失敗の理由） | すでに効果が出ています | Already in effect | なし | `src/shared/HikeiNotice.luau:37` | 訳案 |  |
| `HikeiNotice.Failure.LowTaikyu` | 知らせの下の文（失敗の理由） | 拠点の耐久が減りすぎています | The base's durability is too low | なし | `src/shared/HikeiNotice.luau:38` | 訳案 |  |
| `HikeiNotice.Failure.NoYobihei` | 知らせの下の文（失敗の理由） | 予備兵がいません | No reserve troops | なし | `src/shared/HikeiNotice.luau:39` | 訳案 | 用語 予備兵（glossary.md の Reserve Troops。文なので小文字）、`5fb7610`（#181）で足した、帳簿の戦いで伏兵を出す軍団の予備兵が 0 のときに出る（使用回数は消費しない）、兵力は Respawns にして分けた、英語は約119px |
| `HikeiNotice.TitleFallback` | 知らせの見出し（秘計の無い失敗） | 秘計 | Stratagem | なし | `src/shared/HikeiNotice.luau:67` | 訳案 | 用語 秘計 |
| `HikeiNotice.Hatsudo` | 知らせの下の文（発動） | {user}が発動 | {user} activated it | `{user}` 発動者の名前（プレイヤーは `Player.DisplayName`、上忍と首領はキャラクターの名前） | `src/shared/HikeiNotice.luau:73` | 訳案 |  |
| `HikeiNotice.Uchikeshi` | 知らせの下の文（打ち消された） | {user}の効果が打ち消された | {user}'s effect was dispelled | `{user}` 発動者の名前 | `src/shared/HikeiNotice.luau:75` | 訳案 | はみ出し注意（推定。約294px・14px で末尾を切る、20字の名前で英語は約317px、日本語でも約296px） |
| `HikeiNotice.Kigengire` | 知らせの下の文（効果が切れた） | {user}の効果が切れた | {user}'s effect wore off | `{user}` 発動者の名前 | `src/shared/HikeiNotice.luau:77` | 訳案 | ぎりぎり（推定。約294px・14px、20字の名前で英語は約288px） |
| `HikeiNotice.DetailFallback` | 知らせの下の文（理由の無い失敗） | 使えません | Can't use | なし | `src/shared/HikeiNotice.luau:80` | 訳案 |  |

## タッチの操作ボタン

スマホの戦闘の操作ボタン（`TouchControlsController.luau`）。
通常攻撃・チャージ攻撃・ガード・奥義は丸いボタンで、文字をボタンの大きさに合わせて縮めない。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `TouchControls.Attack` | 通常攻撃のボタン | 攻撃 | Attack | なし | `src/client/Controllers/TouchControlsController.luau:194` | 訳案 | はみ出し注意（推定。直径 140px の丸・44px の太字、英語は約158px） |
| `TouchControls.ChargeKogeki` | チャージ攻撃のボタン | チャージ | Charge | なし | `src/client/Controllers/TouchControlsController.luau:199` | 訳案 | 直径 110px・24px |
| `TouchControls.Guard` | ガードのボタン | ガード | Guard | なし | `src/client/Controllers/TouchControlsController.luau:200` | 訳案 | 直径 94px・24px |
| `TouchControls.Ougi` | 奥義のボタン | 奥義 | Ougi | なし | `src/client/Controllers/TouchControlsController.luau:205` | 訳案 | 用語 奥義、直径 94px・24px、見直すときの候補の Secret Art は約138px で収まらない |
| `TouchControls.HikeiUsed` | 秘計のボタンの下（使用済み） | 使用済み | Used | なし | `src/client/Controllers/TouchControlsController.luau:245` | 訳案 |  |

## イベントシーンのスキップ

再生中に右上へ出すボタン（`SkipController.luau`）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Skip.Done` | スキップのボタン（押した後） | スキップ済み {count}/{total} | Skipped {count}/{total} | `{count}` スキップした人数、`{total}` 全体の人数（届く前は「-」） | `src/client/Controllers/SkipController.luau:43,45` | 訳案 |  |
| `Skip.Touch` | スキップのボタン（タッチ） | スキップ {count}/{total} | Skip {count}/{total} | `{count}` スキップした人数、`{total}` 全体の人数 | `src/client/Controllers/SkipController.luau:43,49` | 訳案 |  |
| `Skip.WithKey` | スキップのボタン（キーボードとゲームパッド） | スキップ {count}/{total}　{key} | Skip {count}/{total}  {key} | `{count}` スキップした人数、`{total}` 全体の人数、`{key}` スキップのボタン表記（F か R1） | `src/client/Controllers/SkipController.luau:43,52` | 訳案 |  |

## 戦場の札

戦場に立てる札（`BillboardGui`）。
どれも下限の大きさ（`MinTextSize`）を持たずに縮めて収める（`TextScaled`）ので、はみ出しの印は付けていない。
拠点の板の文（`Senjo.KyotenBan`）は、`2787d49`（#180）で下の「拠点と秘計の地点の名札」に替わった。
落石地点と大火計地域の仮の目印の文（`Senjo.RakusekiChiten`・`Senjo.DaikakeiChiiki`）も、同じく名札に替わった。
3行とも画面に出なくなったので、表から消した（README の「差分の追跡」の「消した文言」）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Senjo.Hyoroko` | 兵糧庫にした拠点の札 | 兵糧庫 | Granary | なし | `src/server/Services/HyorokoService.luau:92` | 訳案 | `Hikei.Hyoroko.Name` とは別に書いている |
| `Senjo.Fukuhei` | 味方軍の伏兵部隊の札 | 伏兵 {heisu} | Ambush {heisu} | `{heisu}` 伏兵部隊の兵数 | `src/server/Services/FukuheiService.luau:112` | 訳案 | `Hikei.Fukuhei.Name` とは別に書いている |
| `Senjo.Bakuhawana` | 味方軍が仕掛けた爆破罠の札 | 爆破罠 | Blast Trap | なし | `src/server/Services/BakuhawanaService.luau:130` | 訳案 | `Hikei.Bakuhawana.Name` とは別に書いている |
| `Senjo.Doyo` | 大喝を受けたプレイヤーの頭上 | 動揺 | Shaken | なし | `src/server/Services/DaikatsuService.luau:145` | 訳案 |  |

## 拠点と秘計の地点の名札

拠点と、落石地点・大火計地域の上に出す名札の文（`LabelSentakuController.luau`）。
#180 の `2787d49` で、拠点の板の文と、落石地点・大火計地域の仮の目印の文に替わった。
文は共有のモジュール `LabelSentaku.luau` にあり、出典は `2787d49` の時点の行である（`6632970`・`38641dd`・`40ed1c1` でずれた行は README の「差分の追跡」）。

名札は自分の画面にだけ出す。
中にいる拠点・注目の拠点・今使える秘計の地点・近くのものの順に、合計3件までを重ならないように選ぶ。
注目の拠点を今使える秘計の地点より先に置くのは、`f666517` からである。
拠点の名札は、拠点の板を出している間（試験用ステージと伊賀第1ステージと伊賀1・敗北確認の3つのステージと、窓口の `ShowKyoten`）だけ出す。
拠点の名札の1行目は拠点の名前（names.md の `Kyoten.*.Name`）で、表に行は作っていない。
名前の無い拠点は、拠点 ID の識別子（試験用ステージの `MikataHonjin` など）をそのまま出す。
秘計の地点の説明は、その秘計を持ち込んでまだ使っていないときに出す。
地点が秘計の対象になる距離（`Config.luau` の Hikei 節の TargetRange）の内にいるときも出す。
説明を出さない名札は1行に縮める。
拠点 ID と地点 ID（`R1` など）を添える表示は、窓口の `ShowLabelId` を入れた人の画面だけに出る。
開発確認用なので、表に入れていない（README の「範囲」）。

名札は 160×44px（説明を出さない名札は 128×26px）で、内側の幅は約154px（1行の名札は約122px）。
1行目は高さ 20px の欄に 18px から、2行目は高さ 18px の欄に 14px から、どちらも 12px まで縮めて収める（`TextScaled` と `UITextSizeConstraint`）。
PM判断（2026-10-19 09:45）で、12px まで縮めても収まらない2行目は、縮めて収める部品でもはみ出し注意の印（推定）に数えることにした。
同じ判断で、拠点の2行目は軍の Forces を省いて Allied・Enemy にし、秘計の地点の説明は短い案（Blocks enemy routes・Burns enemies inside）にした（仮採用）。
耐久と上限と孤立は文で残し、孤立を色だけで示すことはしない。
今の英訳案では、拠点の2行目は孤立したときに 12px でも収まらず、秘計の地点の説明は収まる見込みである（推定。README の「はみ出しの推定と対処案」）。
PM判断（2026-10-19 10時）で、孤立したときだけ Isolated を別の行へ折り返す案を仮採用した（README の「PM判断（2026-10-19 10時）の仮採用」）。
孤立していない通常時の名札は今の2行のままで、名札を約50px に高くするのは試す目安で、確定の寸法ではない。
英語の表示はまだ無いので、実画面で測るまで、`Label.Kyoten.Detail.*` の2行のはみ出し注意（推定）は残す。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Label.Kyoten.Detail.Mikatagun` | 拠点の名札と固定札の2行目（味方軍の拠点） | 味方軍 耐久 {taikyu}/{taikyuMax} 孤立 | Allied Durability {taikyu}/{taikyuMax} Isolated | `{taikyu}` 耐久（端数は切り上げ）、`{taikyuMax}` 耐久の上限 | `src/shared/LabelSentaku.luau:117,383,385` | 訳案 | 「 孤立」は孤立したときだけ足す（英語も「 Isolated」）、軍は Forces を省いて Allied にした（PM判断 2026-10-19 09:45 で仮採用。前の案の Allied Forces Durability … は 12px でも約240px）、耐久と上限と孤立は文で残す（孤立を色だけで示さない）、孤立したときだけ Isolated を別の行へ折り返す（PM判断 2026-10-19 10時で仮採用。通常時は2行のまま、名札を約50px に高くするのは試す目安で確定の寸法ではなく、固定札の高さと折り返しは別に測る）、`38641dd` から中にいる拠点の固定札にも、`e3c1abe` から省スペース版の固定札にも出す、はみ出し注意（推定。実画面で測るまで残す。名札の2行目は約154px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約192px、孤立なしは約138px で約13px に縮めて収まる、日本語は 14px で約152px。固定札の2行目は約184px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約192px、孤立なしは 14px で約161px で縮めずに収まる、日本語は 14px で約152px。省スペース版の固定札の2行目は 124px・高さ 16px の欄で 14px から 12px まで縮める、英語は孤立なしでも 12px で約138px で収まらない、日本語は Studio で測って 14px で 114px（孤立あり、2026-10-20）） |
| `Label.Kyoten.Detail.Tekigun` | 拠点の名札と固定札の2行目（敵軍の拠点） | 敵軍 耐久 {taikyu}/{taikyuMax} 孤立 | Enemy Durability {taikyu}/{taikyuMax} Isolated | `{taikyu}` 耐久（端数は切り上げ）、`{taikyuMax}` 耐久の上限 | `src/shared/LabelSentaku.luau:118,383,385` | 訳案 | 「 孤立」は孤立したときだけ足す（英語も「 Isolated」）、軍は Forces を省いて Enemy にした（PM判断 2026-10-19 09:45 で仮採用。前の案の Enemy Forces Durability … は 12px でも約244px）、耐久と上限と孤立は文で残す（孤立を色だけで示さない）、孤立したときだけ Isolated を別の行へ折り返す（PM判断 2026-10-19 10時で仮採用。通常時は2行のまま、名札を約50px に高くするのは試す目安で確定の寸法ではなく、固定札の高さと折り返しは別に測る）、`38641dd` から中にいる拠点の固定札にも、`e3c1abe` から省スペース版の固定札にも出す、はみ出し注意（推定。実画面で測るまで残す。名札の2行目は約154px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約196px、孤立なしは約142px で約13px に縮めて収まる、日本語は 14px で約138px。固定札の2行目は約184px・高さ 18px の欄で 14px から 12px まで縮める、英語は孤立したとき 12px でも約196px、孤立なしは 14px で約166px で縮めずに収まる、日本語は 14px で約138px。省スペース版の固定札の2行目は 124px・高さ 16px の欄で 14px から 12px まで縮める、英語は孤立なしでも 12px で約142px で収まらない、日本語は味方軍の文（Studio で測って 14px で 114px）より短い） |
| `Label.Rakuseki.Title` | 落石地点の名札の1行目 | 落石地点 | Rockfall Point | なし | `src/shared/LabelSentaku.luau:125` | 訳案 | 落石は秘計の名前の Rockfall、地点は Point（glossary.md の落石地点） |
| `Label.Rakuseki.Detail` | 落石地点の名札の2行目（説明を出すとき） | 落石で敵の道を塞げる | Blocks enemy routes | なし | `src/shared/LabelSentaku.luau:125` | 訳案 | PM判断（2026-10-19 09:45）で仮採用した短い案、秘計の名前は1行目の Rockfall Point で読める、道は route にした（秘計の説明の `Hikei.Rakuseki.Description` は road）、英語は 14px で約151px で縮めずに収まる見込み（推定。12px なら約129px。前の案の Rockfall can block the enemy's road は 12px でも約226px）、日本語は 14px で約140px |
| `Label.Daikakei.Title` | 大火計地域の名札の1行目 | 大火計地域 | Great Fire Area | なし | `src/shared/LabelSentaku.luau:126` | 訳案 | 大火計は秘計の名前の Great Fire、地域は Area（glossary.md の大火計地域） |
| `Label.Daikakei.Detail` | 大火計地域の名札の2行目（説明を出すとき） | 大火計で中の敵を焼ける | Burns enemies inside | なし | `src/shared/LabelSentaku.luau:126` | 訳案 | PM判断（2026-10-19 09:45）で仮採用した短い案、秘計の名前は1行目の Great Fire Area で読める、英語は 14px で約155px で、少し縮めて収まる見込み（推定。12px なら約133px。前の案の Great Fire can burn enemies inside は 12px でも約215px）、日本語は 14px で約154px |

### 中にいる拠点の固定札

#180 の `38641dd` から、中にいる拠点1つを、カメラの向きによらず画面の決まった位置の固定札（ScreenGui `KoteiFuda`）にも出す。
文は名札と同じ `LabelSentaku.kyotenText` で、1行目は拠点の名前（names.md の `Kyoten.*.Name`）、2行目は上の表の `Label.Kyoten.Detail.*` である。
固定札で増えた文言は無いので、表に行は足していない。
出典は上の表と同じで、`38641dd` と `40ed1c1` では名札の文の行がずれた（README の「差分の追跡」）。
固定札も、拠点の板を出している間だけ出す。
固定札を出している拠点のワールドの名札は出さず、名札は固定札と合わせて3件までにする。
`f49ac82` から、固定札の5つの定位置（戦況の真下など）がどれも埋まる画面では、ほかの部品の縁に沿う空き領域（`FreeSpace`）にも置く。
タッチの配置では、`b0107c5` から通常の固定札も、移動のサムスティックの範囲と Gap 以上あけて置く（この節の後ろの段落）。
通常の固定札をどこにも置けない画面では、`e3c1abe` から省スペース版の固定札にする（この節の後ろの段落）。
省スペース版も置けない画面と、固定札を止めている間（`Config.luau` の LabelSentaku 節の KoteiFuda と窓口の `SetKoteiFuda`）は、中にいる拠点を今までどおりワールドの名札で出す。
省スペース版も置けないのは、PC の 640×360 などの小さい窓と、タッチの配置で安全な範囲の幅が 568 ピクセル以下か高さが 233 ピクセル以下の画面の一部である（`b0107c5` でも変わらない。README の「出る場面が変わった文言」）。
窓口の `ShowLabelId` を入れた人の固定札には、1行目に拠点 ID を添える（開発確認用。README の「範囲」）。

固定札は 200×50px で、左右の余白は 8px（内側の幅は約184px）。
1行目は高さ 22px の欄に 18px から、2行目は高さ 18px の欄に 14px から、どちらも 12px まで縮めて収める（名札と同じ `TextScaled` と `UITextSizeConstraint`）。
タッチの配置では固定札を枠ごと縮める（`UIScale`）ので、同じ見積もりになる。
縮める倍率は `TouchLayout.koteiFudaScaleOf` の読める下限で止めた倍率で、2行目は 12〜12.8px 前後になる画面がある。
固定札の2行目の英語は、孤立していなければ 14px で約161〜166px で、縮めずに収まる見込みである（推定。敵軍の約166px は内側の幅の9割とほぼ同じ）。
孤立したときは 12px でも約192〜196px で、内側の幅を超える（推定）。
日本語の2行目は、孤立したときも 14px で約138〜152px で収まる。
1行目の拠点の名前は、英語で一番長い Foot of the Pass でも 18px で約155px で、縮めずに収まる見込みである（推定。names.md の「拠点」）。
固定札の文は名札と同じ文言 ID なので、はみ出し注意（推定）の印は増やしていない（README の「はみ出しの推定と対処案」）。
固定札は名札とは別の表示なので、PM判断（2026-10-19 10時）に沿って、名札の約50px の案をそのまま固定札の寸法に流用しない。
固定札の英語の高さと折り返しは、英語を出す段階で名札とは別に測って決める。

`e3c1abe` から、通常の固定札をどこにも置けない画面では、幅・高さ・内側の余白を詰めた省スペース版の固定札にする（#180 の PM判断 2026-10-20 07:30）。
2行と文は通常の固定札と同じで、省スペース版で増えた文言は無い。
置き場所は通常の固定札と同じ順に、同じ部品と余白で試す（`b0107c5` からは、タッチの配置ではどちらもサムスティックの範囲に重ねない）。
安全な範囲が 560×240・567×261・568×262 の一番低いスマホの横画面と、`b0107c5` からの 640×302 のスマホでは、下の段の真ん中（左下の体力の枠とチャージ攻撃のボタンの間）に置く。
PC では、通常の固定札を置けない 760×480・900×420 などの窓で、縮めずに出す。
667×317・667×375 のスマホ、PC の 780×500 の窓、1179×761 のタブレットは、通常の固定札のままである（667×317 の置き場所は `b0107c5` で変わった。次の段落）。
窓口の `SetKoteiFuda` の `compact` を入れた人の画面では、どの画面でも省スペース版の形にする（置き場所は変えない。開発確認用）。

`b0107c5` から、タッチの配置では通常の固定札も、省スペース版と同じく移動のサムスティックの範囲と Gap 以上あけて置く（#180 の PM判断 2026-10-20 朝）。
サムスティックの範囲は、画面の左から幅の4割で、上から高さの3分の1より下である。
`40ed1c1` までは通常の固定札はこの範囲に重ねてよく、667×317 のスマホでは下の段の真ん中の固定札が範囲に約19px 入っていた。
今は範囲の外の空き領域に通常の固定札を置き、置けなければ省スペース版にする。
安全な範囲が 667×317・750×311・814×351 のスマホとタッチの配置の 780×500 では、画面の中ほどの、部隊の詳細と攻撃のボタンの間に置く。
667×317 では、部隊の詳細の下で、チャージ攻撃と通常攻撃のボタンの上になる。
800×302 のスマホでは、戦況の下で、左上の秘計のボタンの右に置く。
640×302 のスマホは範囲の外に通常の固定札を置けず、省スペース版になった（上の段落）。
範囲から Gap 以上離れていた画面（667×375 のスマホ、1179×761 のタブレット、一番低いスマホの省スペース版など）と、PC の窓の置き場所は変わらない。
固定札の大きさ・文字の大きさ・縮める倍率は変えていないので、英語と日本語の見積もりは変わらない（README の「出る場面が変わった文言」）。

省スペース版は 132×38px（縮める前）で、左右の余白は 4px（内側の幅は 124px）、上下の余白は 2px。
1行目は高さ 18px の欄に 16px から、2行目は高さ 16px の欄に 14px から、どちらも 12px まで縮めて収める（通常の固定札と同じ `TextScaled` と `UITextSizeConstraint`）。
タッチの配置では、通常の固定札と同じ倍率で枠ごと縮める（`UIScale`）。
一番低いスマホの横画面と 640×302 のスマホでは倍率は約0.857 で、約113×33px になり、2行目の 14px は 12px になる。

日本語の文は、2026-10-20 に Studio のテストプレイのクライアントで測った。
2行目で一番長い「味方軍 耐久 30/30 孤立」（耐久 50/50 と同じ字数）は、倍率 1 では縮めずに 14px で 114×14px になり、内側の 124×16px の欄に収まった。
倍率 0.857 では 12px で 102×12px になり、約106.3×13.7px の欄に収まった（`TextFits` が true）。
1行目の峠のふもとは、倍率 1 では縮めずに 16px で 55×16px になり、倍率 0.857 でも収まった。
README の見積もりの決まり（日本語は文字の大きさの1倍）で数えた2行目（14px で約152px）より、測った幅は短い。

英語の2行目は、孤立していなくても 12px で約138〜142px で、内側の幅 124px を超える見込みである（推定）。
孤立したときは、12px で約192〜196px である（推定）。
1行目の Foot of the Pass は、16px で約138px で内側の幅を超えるが、約14px に縮めて収まる見込みである（推定）。
省スペース版の文も名札と同じ文言 ID なので、はみ出し注意（推定）の印は増やしていない（README の「はみ出しの推定と対処案」）。
省スペース版の英語の並べ方（折り返し・3行など）は決めておらず、英語を出す段階で通常の固定札とは別に決める。
