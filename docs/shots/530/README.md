# 伊賀4の敵将の命中時刻と倒れ姿

2026年12月12日、Rojo 接続済み Studio の1人プレイ。刃、伊賀4。実機・複数人では未確認。以下のコードはテストプレイ中のサーバー用。出撃ごとに最初に実行する。

```luau
local d = game.ServerStorage.DebugCommand
local n = "yhei_hei"
print(d:Invoke("Shutsugeki", n, "Iga4"))
task.wait(1)
for _, k in { "SetEnemyAI", "SetHoshinAI", "SetJoninAI" } do
	print(d:Invoke(k, false))
end
d:Invoke("SkipEventScene", n)
d:Invoke("SetMaxKotai", 1)
d:Invoke("ClearEnemies")
print(d:Invoke("OkosuKyuchi", "KuonAtoza"))
```

## 通常2段目の測り直し（#529）

`JoninKotaiService` は単発も `Tsugi` も同じ `startRun` を通す。角度 0 の指定で続く型を止めて、立っている刃との距離を5に戻してから測定した。表は `UseKata` からサーバーの `Humanoid.HealthChanged` で最初に体力が減るまでの秒数。弾の到達時間は距離を速さで割った概算。15回とも `DumpHidame` の出どころは対象の将だけだった。

| 2段目 | 予備動作 | 飛行 | 1回目 | 2回目 | 3回目 |
|---|---:|---:|---:|---:|---:|
| 孫市 Nicho | 0.292 | 5/140 | 0.349 | 0.351 | 0.350 |
| 弁天 Kaeshi | 0.292 | 5/80 | 0.366 | 0.350 | 0.366 |
| 凪紗 Harai | 0.292 | 0 | 0.300 | 0.301 | 0.301 |
| 久遠 Harai | 0.292 | 0 | 0.300 | 0.301 | 0.300 |
| 瀬織 Nagi | 0.292 | 0 | 0.301 | 0.301 | 0.300 |

```luau
local d = game.ServerStorage.DebugCommand
local n = "yhei_hei"
for _, a in
	{ { "Magoichi", "Nicho" }, { "Benten", "Kaeshi" }, { "Nagisa", "Harai" }, { "Kuon", "Harai" }, { "Seori", "Nagi" } }
do
	local id = "Kari" .. a[1]
	d:Invoke("WarpToJonin", n, id)
	task.wait(1.5)
	for i = 1, 3 do
		local m = workspace.JoninKotai[id]
		local x = m:GetPivot().Position
		local c = game.Players[n].Character
		c:PivotTo(CFrame.lookAt(x + Vector3.new(0, 0, 5), x))
		task.wait(0.3)
		d:Invoke("ClearEnemies")
		d:Invoke("SetHealth", n, "max")
		d:Invoke("DumpHidame", n, "reset")
		local h = c.Humanoid
		local v = h.Health
		local t = workspace:GetServerTimeNow()
		local hit
		local z = h.HealthChanged:Connect(function(y)
			if y < v and not hit then
				hit = workspace:GetServerTimeNow() - t
			end
		end)
		print(d:Invoke("UseKata", id, a[1] .. a[2], n, 0))
		task.wait(1.1)
		z:Disconnect()
		print(id, i, hit, d:Invoke("DumpHidame", n))
	end
end
```

### 連撃と無敵

角度を省略し、距離4で1段目を出した。1段目の入力を0秒とする。予兆の終了予定は敵の `KataHanteiAt`、命中は体力の減少で記録した。

| 開始型 | 1段目命中 | 2段目開始 | 2段目予兆終了 | 2段目初撃 | 3段目初撃 |
|---|---:|---:|---:|---:|---:|
| MagoichiJudai | 0.385 | 0.684 | 0.975 | 1.017 | 1.918 |
| KuonTsume | 0.350 | 0.633 | 0.924 | 0.934 | 1.783 |

前回の孫市の1.23秒も再現した。Judai の連撃で倒れた刃を戻し、約3.37秒後に Nicho を角度指定なしで発動。Nicho の2発はどちらも `Invulnerable`。Nicho から0.718秒で Rensha が始まり、その予兆終了が1.217秒、体力が初めて減ったのは1.234秒。連撃を許して最初の体力減少だけを拾うと、3段目を2段目と数えてしまう。ほかの4人の旧計測時に無敵だったかは不明。

```luau
local d = game.ServerStorage.DebugCommand
local n = "yhei_hei"
local id = "KariMagoichi"
d:Invoke("WarpToJonin", n, id)
task.wait(1.5)
local function hit(k, r)
	local x = workspace.JoninKotai[id]:GetPivot().Position
	game.Players[n].Character:PivotTo(CFrame.lookAt(x + Vector3.new(0, 0, r), x))
	task.wait(0.25)
	d:Invoke("SetHealth", n, "max")
	d:Invoke("DumpHidame", n, "reset")
	print(d:Invoke("UseKata", id, k, n))
end
hit("MagoichiJudai", 4)
task.wait(3.12)
print(d:Invoke("DumpHidame", n))
hit("MagoichiNicho", 5)
task.wait(2.2)
print(d:Invoke("DumpHidame", n))
```

## 倒れ姿（#530）

`DamageJonin` の Launch で倒れた骨の姿勢をクライアントで複製し、札と装備を隠して真横から測った。角度を振って輪郭の下端を比較し、候補値で再撮影した。画角8度、距離80、画像高683ピクセルで約61ピクセルが1スタッド。背景と輪郭の境界に1〜2ピクセル程度の誤差がある。写真は同じ姿勢の写しに水平な床を置いたもの。久遠は後頭部と尾で支え、背と脚には隙間が残る。

| 横からの写し | 高さ | 傾き（度） | 下端の隙間（スタッド） | 反映後の実体の中心 Y |
|---|---:|---:|---:|---:|
| [孫市](Magoichi.jpg) | 0.32 | 3 | 0.025 | 68.32 |
| [弁天](Benten.jpg) | 0.29 | 0 | 0.025 | 6.29 |
| [凪紗](Nagisa.jpg) | 0.46 | 2 | 0.025 | 20.46 |
| [久遠](Kuon.jpg) | 0.73 | 8 | 0.057 | 6.73 |
| [瀬織](Seori.jpg) | 0.81 | -6 | 0.057 | 33.81 |
| [イチヤ](Ichiya.jpg) | 0.43 | 3 | 0.041 | 6.43 |

反映後に新しいテストプレイで6人に通常攻撃→チャージを当て、倒れた間の HumanoidRootPart を測った。上向きベクトルの Y から求めた傾きは6人とも表の値と一致した。

```luau
local d = game.ServerStorage.DebugCommand
local n = "yhei_hei"
for _, w in { "Magoichi", "Benten", "Nagisa", "Kuon", "Seori", "Ichiya" } do
	local id = "Kari" .. w
	d:Invoke("WarpToJonin", n, id)
	task.wait(1.5)
	local m = workspace.JoninKotai[id]
	local x = m:GetPivot().Position
	game.Players[n].Character:PivotTo(CFrame.lookAt(x + Vector3.new(0, 0, 4), x))
	task.wait(0.4)
	print(d:Invoke("Action", n, "Attack"))
	task.wait(0.26)
	print(d:Invoke("Action", n, "ChargeKogeki"))
	task.wait(1.2)
	print(id, m.HumanoidRootPart.CFrame.UpVector.Y)
	task.wait(3)
end
```
