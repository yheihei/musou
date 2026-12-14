# 伊賀の 4 人とアトザ・狐白のタイトル画面（#148）

2026-12-14、Studio のテストプレイで 1 人。端末はシミュレーターの設定。実機と複数人は未確認。

| PC 1920×1080 | iPhone 7 横 667×375 | iPhone 17 Pro 縦 402×874 |
|---|---|---|
| [![PC](pc.jpg)](pc.jpg) | [![スマホ横](phone.jpg)](phone.jpg) | [![スマホ縦](portrait.jpg)](portrait.jpg) |

- どの画面でも 6 人の顔がロゴとボタンに隠れない。縦では縦長の絵に替わる
- iPad 第 10 世代の横は、制作表記を消す前の版で確認。ボタンの左がアトザの髪に近い
- ロゴの画像を外すと、同じ場所に「CryptoNinja」「1000 Slash」の文字が出た。Enter で閉じた（どちらも制作表記を消す前の版、iPad）

再確認は、テストプレイ中にサーバーのコマンドバーで `print(game.ServerStorage.DebugCommand:Invoke("ShowTitle","yhei_hei"))`。
