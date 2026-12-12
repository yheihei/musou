# タイトルロゴの表示確認（#148）

2026-12-12、Rojo 接続中の Studio で 1 人。[透過ロゴ](../../../../assets/store/logo/README.md) と背景の両方を Roblox から読み込んだ。端末名はシミュレーターの設定。実機、複数人、実物のゲームパッドは未確認。

| 日本語 | 英語 |
|---|---|
| [![iPhone 7 横・はじめる](phone.jpg)](phone.jpg) | [![iPhone 7 横・Start](phone-en.jpg)](phone-en.jpg) |
| [![PC で入室](desktop-ja.jpg)](desktop-ja.jpg) | [![PC で再表示](desktop-en.jpg)](desktop-en.jpg) |

- iPhone 7 横 667×375。安全領域 667×317 の上からロゴの明るい部分まで約 40 px、クレジットの下から画面下まで約 38 px。開始ボタンは 240×52。クレジットは幅 351 px の中で日本語 303×36、英語 329×36。どちらも 2 行で収まった。
- iPhone 17 Pro の [横 874×402](wide.jpg) と [縦 402×874](portrait.jpg)、[iPad 第 10 世代の横 1180×820](tablet.jpg) を確認。横では刃の右、縦では顔の下にロゴが出た。
- PC 1920×1080 で新しく入室し、Enter でタイトルが閉じて出撃前の画面に切り替わった。言語を切り替えてもロゴは共通で、開始ボタンと制作表記が切り替わった。
- [画像を外したとき](fallback.jpg) も文字の題が出て、ボタンで進めた。再表示して画像を戻すと文字が消えた。復帰後の画面は通常時の英語版と同一の JPEG になった。

## 再確認

テストプレイ中、出撃前にサーバーのコマンドバーで実行する。

| 手順 | 期待動作 |
|---|---|
| `print(game.ServerStorage.DebugCommand:Invoke("ShowTitle","yhei_hei"))` | 正式名が一つだけ見える。「はじめる」か Enter で出撃前の画面へ進める |
| `print(game.ServerStorage.DebugCommand:Invoke("SetGengo","yhei_hei","en"))` を実行し、もう一度上の手順で開く | 同じロゴの下に Start と英語の制作表記が出る |
| `print(game.ServerStorage.DebugCommand:Invoke("SetGengo","yhei_hei","ja"))` | 「はじめる」と日本語の制作表記に戻る |

読み込み待ちの再現は、このテストプレイのクライアントで `Players.yhei_hei.PlayerGui.Title.Content.Logo.Wordmark` の Image を一時的に空にして行う。ロゴを戻すときは `rbxassetid://133151735251819` を入れる。

[文字で組んだ旧版と初回プレイの計測記録](../1212/README.md)
