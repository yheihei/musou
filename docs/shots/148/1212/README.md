# タイトルから出撃まで（#148・#531）

ここでは文字で組んだ版を記録した。現在は[透過ロゴ](../logo/README.md)の読み込み中にこの文字を使う。

2026-12-12、Rojo 接続済みの Studio で 1 人。入室時は日本語。英語との切り替えはサーバーのコマンドバーで行った。端末名は Studio のシミュレーターの設定。スマホ実機・複数人・実物のコントローラーは未確認。

| 変更前（iPad） | 変更後（iPad） |
|---|---|
| [![旧タイトル](Before.jpg)](Before.jpg) | [![新タイトル](Tablet.jpg)](Tablet.jpg) |
| 日本語・スマホ横 | 英語・スマホ横（キーボード入力後） |
| [![はじめる](Phoneja.jpg)](Phoneja.jpg) | [![Start](Phoneen.jpg)](Phoneen.jpg) |
| PC で入室、英語に切り替え | Enter でロビーへ |
| [![タイトル](Desktop.jpg)](Desktop.jpg) | [![ロビー](Lobby.jpg)](Lobby.jpg) |

- iPhone 7 横 667×375。安全領域 667×317 内で、開始ボタンは左上 (350,162)、240×52。クレジットの領域 351×36 に対して日 303×36、英 329×36。両言語とも 2 行。題の 2 行も TextFits が true。画像内で題の上から安全領域の上まで約 64 px、クレジットの下から画面下まで約 60 px。
- [iPhone 17 Pro 縦 402×874](Portrait.jpg) では顔の下にロゴとボタンを表示。iPad 第 10 世代横 1180×820 では横並び。タップ相当のボタン操作でロビーへ進んだ。
- PC 1920×1080 の新規入室で背景が読み込まれ、英語に切り替えるとキー表記も英語になった。Enter で出撃前の画面に進んだ。操作は Studio の入力ツールを使用。

## 手順

テストプレイ中のサーバーで実行。出撃前に、言語を替えてボタンや Enter で進む。

```luau
local d = game.ServerStorage.DebugCommand
local n = game.Players:GetPlayers()[1].Name
print(d:Invoke("SetGengo", n, "en"))
print(d:Invoke("ShowTitle", n))
print(d:Invoke("DumpFunnel"))
```

| 手順 | 期待動作 |
|---|---|
| 上の "en" を "ja" に替えて実行 | 題は共通。開始・制作表記は日本語。開始前はロビーを操作できない |
| 一度クリア済みの人がロビーへ進み、下の DumpFunnel を実行 | kanryo が true。初回の段は増えない |
| 下のリセットを実行し、タイトルから開始。ロビーで再表示してもう一度開始 | 入室・開始・準備が各 1 回。タイトルを開き直しても重複しない |
| 伊賀1 と刃を選んで出撃し、下忍を複数倒して決着まで進める | 出撃と初撃破が各 1 回。ステージ側の出撃と決着も各 1 回 |

Studio で初回の扱いを試す場合だけ実行する。保存済みの進行は書き換えない。

```luau
local d = game.ServerStorage.DebugCommand
print(d:Invoke("ResetFunnel"))
print(d:Invoke("ShowTitle", game.Players:GetPlayers()[1].Name))
```

各段の後で次を実行する。

```luau
print(game.ServerStorage.DebugCommand:Invoke("DumpFunnel"))
```

クリア済みでの入室と開始は記録 0。リセット後の開始と再表示では Onboarding 1〜3 が各 1。別の回にロビーで伊賀1 と刃を選択し、出撃後に窓口の奥義で下忍を 40 体倒して `Finish defeat`。Onboarding 1〜5 と Stage Iga1 1・2 が各 1。伊賀4 の出撃でも Stage Iga4 1 と Onboarding 4 を各 1 回確認した。

記録は Studio 内の送信試行数。実際の保存先で障害や 15 秒を超える遅延を起こす試験はしていない。読み込み失敗時の保留と読み直し時の処理はコード確認。公開版の Analytics での受信とサーバー間の移動は未確認。
