# 英語版のゲーム画面（#440）

2026-12-12、Rojo 接続済みの Studio で 1 人、PC の HD 1080（`hd_1080`、ActualResolution）、Level21。刃、英語。サーバーの DebugCommand で場面を作り、視点を固定した。全て 1920×1080。合成・色調補正・撃破数の書き換えなし。

- 01・02 は main `c09abfbe` に #148 のタイトル変更を同期して撮り直した。AI で動く下忍を録画し、1920×1088 の上下 4 px ずつを除いて 1 コマを JPEG にした。480×270 でも構図を確認。
- 03・04 は `2fda31db` で撮った画面キャプチャのまま。
- 2026-12-13 時点で、[詳細ページ](../../../docs/release/store-page.md)の 2 枚目は 01、4 枚目は 02、5 枚目は 03。04 は未掲載。

| 伊賀1・刃の打ち上げ | 伊賀1・100撃破 |
|---|---|
| [![刃が下忍を打ち上げる](01-iga1-launch.jpg)](01-iga1-launch.jpg) | [![100 KOs の帯と右上の112](02-iga1-100-kos.jpg)](02-iga1-100-kos.jpg) |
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
task.wait(1)
if stage == "Iga1" then
    d:Invoke("SkipEventScene", n)
    d:Invoke("SetSpawning", false)
end
d:Invoke("SetHoshinAI", false)
d:Invoke("SetJoninAI", false)
if stage == "Iga1" then d:Invoke("ClearEnemies") end
d:Invoke("SetEnemyAI", stage == "Iga1")
```

伊賀1 は別々の出撃。格子状に並べず、刃の正面を +X として半径と角度を無作為に選び、`SpawnEnemy` で下忍を出す。数と位置は撮影用。通常の出撃で同じ数が一度に出ることを示す画ではない。

- **01**　刃 (2991, 3, 420)。乱数の種 51、角度 ±0.64 ラジアン、距離 12〜18 で 96 体。0.33 秒後に `Action` の `Attack`、0.25 秒後にもう一度 `Attack`、さらに 0.25 秒後に `ChargeKogeki`。刃の顔が左に見え、敵が鳥居の前で重なりながら舞い上がるコマ。直前 420 → 画面 436 → 技の後 451 撃破。
- **02**　奥義で 43 体と 38 体を倒し、81 撃破から開始。刃 (2985, 3, 419)。`SetOugiStock` を 1 にし、乱数の種 34、角度 ±0.68、距離 11〜18 で 32 体、角度 −0.60〜0.51、距離 32〜50 で次の 68 体。0.51 秒後に `Action` の `Ougi`。手前で敵を倒し、奥から次の敵が来るコマ。帯は 100 KOs、右上は 112、技の後は 149。
- **03**　SetButaiPosition で MikataAtoza (-6, -7898)、TekiZensen (6, -7908)、MikataRei (9, -7899)、TekiOte (3, -7913) を配置。刃を (0, 5, -7889) へ移し、SetEnemyAI と SetJoninAI を再開。DumpKosen でアトザ隊の交戦を確認した。
- **04**　WarpToJonin で KariNagisa へ移り、刃を (400, 24, -11327) に置いた。UseKata で NagisaRanbu を発動。半径20スタッドの赤い予兆の外に刃がいる。窓口の距離は23スタッド、予備動作は2秒。

| 画像 | カメラ位置 (X, Y, Z) | 注視点 (X, Y, Z) | 垂直視野角 |
|---|---|---|---|
| 01 | 2990, 10, 437 | 3000, 6.6, 420 | 51° |
| 02 | 3000, 17.5, 439 | 2996, 3.2, 419 | 49° |
| 03 | -2, 12, -7871 | 0, 4, -7898 | 58° |
| 04 | 417, 35, -11313 | 400, 22, -11341 | 60° |
