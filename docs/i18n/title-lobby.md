# タイトル画面とロビーの文言

タイトル画面・ロビーの非公式の表記・待機中の表示と、サーバーが満員のときの切断の文。
出典の行は `210076b` の時点のもの。
列と状態の意味は [README](README.md) にある。

## タイトル画面

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Title.Name` | タイトル画面の題 | クリプト忍者バトルロイヤル | Crypto Ninja Battle Royale | なし | `src/shared/Title.luau:14,15` | 訳案 | 題は仮（#148）、英語の題はコードにあり今は副題として出している |
| `Title.Hajimeru` | タイトル画面のボタン | はじめる | Start | なし | `src/client/Controllers/TitleController.luau:44,237` | 訳案 | キーボードでは全角空白に続けてキーの表記を出す（はじめる　Enter） |

## 非公式の表記と待機中の表示

非公式の表記は、タイトル画面とロビーの両方に同じ文を出す（`TitleController.luau`・`NoticeController.luau`）。

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Notice.Unofficial.Title` | 非公式の表記の見出し | 非公式ファンゲーム | Unofficial Fan Game | なし | `src/shared/Notice.luau:9` | 訳案 |  |
| `Notice.Unofficial.Line1` | 非公式の表記の1行目 | このゲームは CryptoNinja のファンが作った非公式のゲームです。 | This is an unofficial game made by CryptoNinja fans. | なし | `src/shared/Notice.luau:11` | 訳案 |  |
| `Notice.Unofficial.Line2` | 非公式の表記の2行目 | CryptoNinja 公式とは関係ありません。 | It is not affiliated with the official CryptoNinja project. | なし | `src/shared/Notice.luau:12` | 訳案 |  |
| `Notice.Unofficial.Line3` | 非公式の表記の3行目 | 物語と設定は、公式と異なるパラレル設定です。 | The story and setting are an alternate version that differs from the official one. | なし | `src/shared/Notice.luau:13` | 訳案 |  |
| `Notice.Waiting.Title` | ロビーの待機中の表示の見出し | 待機中 | Waiting | なし | `src/shared/Notice.luau:19` | 訳案 |  |
| `Notice.Waiting.Body` | ロビーの待機中の表示の本文 | パーティーが出撃中です。ステージが終わるとロビーで合流できます。 | Your party is on a stage right now. You can join them in the lobby when the stage ends. | なし | `src/shared/Notice.luau:20` | 訳案 | 「出撃中」は出撃の訳に頼らない書き方にした |

## サーバーが満員のとき

| ID（仮） | 画面 | 日本語 | 英訳案 | 差込変数 | 出典 | 状態 | 備考 |
|---|---|---|---|---|---|---|---|
| `Party.ServerFull` | Roblox の切断の画面（`Player:Kick` の文） | このサーバーは満員です（{max}人まで） | This server is full (up to {max} players) | `{max}` パーティーの上限人数（`Config.luau` の Party 節の `MaxMembers`、4） | `src/server/Services/PartyService.luau:99` | 訳案 |  |
