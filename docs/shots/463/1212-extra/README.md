# 伊賀4 の技の追加撮影（#463）

2026-12-12、main `ff5e7aa7`。Rojo 接続済みの Studio で 1 人、iPad 第 10 世代の横設定。視点を固定して、HUD を隠した。台本どおりに型を指定した録画のコマを抜粋。技の速さ・当たり・演出・地形は変更していない。

[先に撮影した 6 人の技と負荷](../1212/README.md)・[イチヤの 6 技の時間と回避](../../412/README.md)・[通常 2 段目と倒れ姿](../../530/README.md)

## イチヤ・大筆の一文字（#487）

正面から筆と「伝」、斜めから飛行を撮った。刃は 16 スタッド先。放つときにイチヤの左腕が上がる。約 15 fps のため、1 フレーム内での動きの滑らかさまでは断定できない。

| 書いている途中 | 書き終わり | 飛行中（別の発動） |
|---|---|---|
| ![途中](Omoji-writing.jpg) | ![完成](Omoji-ready.jpg) | ![飛行](Omoji-flight.jpg) |

## 弁天・乱舞（#490）

同じ発動中に刃の体力が下がった時刻は、開始から 2.016、2.266、2.516、2.767、3.016、3.266 秒。DumpHidame は KariBenten から Hit 6 回、計 65.3。下の 3 枚は録画の先頭を 0 として 34、50、62 コマ目。最初の命中付近から約 0.5 秒で 3 回目、約 1.25 秒で締め。サーバーの命中と描画は別々の時計で、画像は各命中付近のもの。

| 溜め | 3 回目付近 | 締め |
|---|---|---|
| ![溜め](Benten-setup.jpg) | ![3 回目](Benten-3.jpg) | ![光柱](Benten-end.jpg) |

## 久遠（#413・#471）

草が深いため、高い視点で地面の印と技を撮り直した。赤い床面と白い外周のうち、草で赤い部分が隠れる。通常のカメラでの避けやすさは別途確認。追う鬼火の停止地点は画面左下で一部が切れている。

| 技 | 予兆・出始め | 命中付近・停止 |
|---|---|---|
| Tsume | ![Tsume の予兆](Kuon-tsume.jpg) | ![Tsume の効果](Kuon-tsume-hit.jpg) |
| Harai | ![Harai の予兆](Kuon-harai.jpg) | ![Harai の効果](Kuon-harai-hit.jpg) |
| Haze | ![Haze の予兆](Kuon-haze.jpg) | ![Haze の効果](Kuon-haze-hit.jpg) |
| OnibiWa | ![OnibiWa の予兆](Kuon-wa.jpg) | ![OnibiWa の効果](Kuon-wa-hit.jpg) |
| Nekonome | ![Nekonome の予兆](Kuon-neko.jpg) | ![Nekonome の効果](Kuon-neko-hit.jpg) |
| Onibi | ![Onibi の予兆](Kuon-onibi.jpg) | ![Onibi の効果](Kuon-onibi-end.jpg) |
| Ranbu | ![Ranbu の予兆](Kuon-ranbu.jpg) | ![Ranbu の効果](Kuon-ranbu-hit.jpg) |

## 確認手順

[出撃の準備](../../530/README.md) 後にサーバーで実行する。久遠は救援の決着で姿が消える前に最初に撮る。下の w、kata、dist をそれぞれ `"Ichiya", "Omoji", 16`、`"Benten", "Ranbu", 7`、`"Kuon", "Tsume", 5` などに替える。久遠の 3 段の後は OnibiWa、Nekonome、Onibi、Ranbu を距離 6、7、16、6 で発動した。

```luau
local d = game.ServerStorage.DebugCommand
local n = game.Players:GetPlayers()[1].Name
local w, kata, dist = "Benten", "Ranbu", 7
local id = "Kari" .. w
print(d:Invoke("WarpToJonin", n, id))
task.wait(1.5)
local m = workspace.JoninKotai[id]
local x = m:GetPivot().Position
local c = game.Players[n].Character
c:PivotTo(CFrame.lookAt(x + Vector3.new(0, 0, dist), x))
d:Invoke("ClearEnemies")
d:Invoke("SetHealth", n, "max")
d:Invoke("DumpHidame", n, "reset")
task.wait(0.55)
print(d:Invoke("UseKata", id, w .. kata, n))
task.wait(4.7)
print(d:Invoke("DumpHidame", n))
```
