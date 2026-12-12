# イチヤの予兆と命中（#412・#463）

2026-12-12、Rojo 同期済み Studio、PC 1920×1080、1 人、伊賀4。敵 AI を止めて技を指定し、刃を正面に置いてサーバーで測定した。通常の進行で全技を受けた記録や実機での測定は含まない。

[![忍びいろはの予兆と刃の位置](Iroha.jpg)](Iroha.jpg)

`UseKata` 直前からモデルの `KataHanteiAt` までを予兆、刃の体力が初めて減るまでを実測とする。時間は秒。差は丸める前の値から計算した。各 1 回。

| 型 | 距離 | 予兆 | 飛行 | 実測 | 差 |
|---|---:|---:|---:|---:|---:|
| IchiyaHarai | 5 | 0.334 | 0 | 0.350 | +0.016 |
| IchiyaHane | 5 | 0.293 | 0 | 0.300 | +0.007 |
| IchiyaHitofude | 5 | 0.501 | 0 | 0.567 | +0.066 |
| IchiyaOmoji | 16 | 1.200 | 0.114 | 1.332 | +0.017 |
| IchiyaIroha | 16 | 1.801 | 0 | 1.868 | +0.067 |
| IchiyaRanbu | 5 | 2.001 | 0 | 2.015 | +0.014 |

- Omoji は線の当たりが進むため、距離 16 ÷ 速度 140 を加えた。Iroha は狙撃の帯で判定する。字が飛ぶ見た目の速さは加算していない。距離 16 で正面に立つと `DumpTobidogu` の `kataSogeki.kiroku` に Hit を確認。
- 別の発動で Iroha の帯が止まった後（発動から 1.3 秒後）に刃を 10 スタッド横に移すと Hazure。体力 300 → 300、DumpHidame の直近の記録は空。位置の変更は窓口とテストプレイ内の座標指定。人の反応速度は測っていない。
- この回の MessageError は Server・Client とも 0。別の回を含めて Missing Head とアセット 203785492 の種類の警告は残る。技・モーション・パラメータに変更なし。

## 再現

[共通の出撃準備](../530/README.md)の後、サーバーのコマンドバーから実行。技ごとに `a` を表の型と距離に替え、前の技が終わってから次を実行する。

```luau
local d = game.ServerStorage.DebugCommand
local n = game.Players:GetPlayers()[1].Name
local id = "KariIchiya"
local a = { "IchiyaIroha", 16 }
print(d:Invoke("WarpToJonin", n, id))
task.wait(1.5)
local m = workspace.JoninKotai[id]
local x = m:GetPivot().Position
local c = game.Players[n].Character
c:PivotTo(CFrame.lookAt(x + Vector3.new(0, 0, a[2]), x))
task.wait(0.32)
d:Invoke("ClearEnemies")
d:Invoke("SetHealth", n, "max")
d:Invoke("DumpHidame", n, "reset")
local v = c.Humanoid.Health
local hit
local t = workspace:GetServerTimeNow()
local conn = c.Humanoid.HealthChanged:Connect(function(y)
    if y < v and not hit then hit = workspace:GetServerTimeNow() - t end
end)
if a[1] == "IchiyaHarai" or a[1] == "IchiyaHane" or a[1] == "IchiyaHitofude" then
    print(d:Invoke("UseKata", id, a[1], n, 0))
else
    print(d:Invoke("UseKata", id, a[1], n))
end
local at = m:GetAttribute("KataHanteiAt")
task.wait(4.45)
conn:Disconnect()
print(a[1], at and at - t, hit, d:Invoke("DumpHidame", n))
```

同じ場所で Iroha の回避を確認するときは、`local at` の直後に次の 2 行を入れる。

```luau
task.wait(1.3)
c:PivotTo(CFrame.lookAt(x + Vector3.new(10, 0, 16), x))
```
