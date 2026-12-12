# 英語版のゲーム画面（#440）

2026-12-12、main `2fda31db`。Rojo 接続済みの Roblox Studio で1人プレイ。PC の HD 1080（`hd_1080`、ActualResolution）、1920×1080、Level21。サーバーの DebugCommand で場面を用意し、クライアントで視点を固定した。4枚とも画面キャプチャの JPEG 原本。合成、色調補正、開発表示、Roblox へのアップロードはなし。

| 伊賀1・刃の打ち上げ | 伊賀1・100撃破 |
|---|---|
| [![刃が下忍を打ち上げる](01-iga1-launch.jpg)](01-iga1-launch.jpg) | [![100 KOs の帯と右上の105](02-iga1-100-kos.jpg)](02-iga1-100-kos.jpg) |
| 伊賀3・大手門の前 | 伊賀4・東の山の麓 |
| [![城門を背に戦う両軍](03-iga3-gate.jpg)](03-iga3-gate.jpg) | [![凪紗の赤い予兆の外に立つ刃](04-iga4-nagisa.jpg)](04-iga4-nagisa.jpg) |

## 場面の作り方

各ステージのテストプレイで次をサーバーから実行する。stage は Iga1、Iga3、Iga4 のいずれか。キャラクターは初期選択の刃。

```luau
local stage = "Iga1"
local d = game.ServerStorage.DebugCommand
local n = game.Players:GetPlayers()[1].Name
d:Invoke("SetGengo", n, "en")
print(d:Invoke("Shutsugeki", n, stage))
for _, k in {"SetEnemyAI", "SetJoninAI", "SetHoshinAI"} do d:Invoke(k, false) end
```

撮影順は 02 → 01 → 03 → 04。伊賀1は同じ出撃中に撮った。下忍は SpawnEnemy で出し、攻撃で倒した。撃破数の書き換えはしていない。

- **02**　通常攻撃からチャージ攻撃で20、40、60、78撃破。鳥居前 (3000, 3, 442) で前方6、9、12スタッドの各列に9体ずつ出し、SetOugiStock で奥義を使用可能にして Action の Ougi で27体を倒した。サーバーの Gekihasu と右上が105、中央の節目の帯が100 KOs。
- **01**　続いて (3000, 3, 411) で前方2.5〜9、左右5スタッドの範囲に24体を出した。Action の Attack から0.26秒後に ChargeKogeki。刃の顔と浮いた敵の両方が見える横からの1コマ。右上は129。
- **03**　SetButaiPosition で MikataAtoza (-6, -7898)、TekiZensen (6, -7908)、MikataRei (9, -7899)、TekiOte (3, -7913) を配置。刃を (0, 5, -7889) へ移し、SetEnemyAI と SetJoninAI を再開。DumpKosen でアトザ隊の交戦を確認した。
- **04**　WarpToJonin で KariNagisa へ移り、刃を (400, 24, -11327) に置いた。UseKata で NagisaRanbu を発動。半径20スタッドの赤い予兆の外に刃がいる。窓口の距離は23スタッド、予備動作は2秒。

| 画像 | カメラ位置 (X, Y, Z) | 注視点 (X, Y, Z) | 垂直視野角 |
|---|---|---|---|
| 01 | 3015, 4, 404 | 3000, 6, 407 | 56° |
| 02 | 2994, 9, 452 | 3001, 3, 436 | 58° |
| 03 | -2, 12, -7871 | 0, 4, -7898 | 58° |
| 04 | 417, 35, -11313 | 400, 22, -11341 | 60° |
