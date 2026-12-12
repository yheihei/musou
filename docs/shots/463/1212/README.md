# 伊賀4の敵将6人の技と描画負荷（#463）

2026年12月12日。Rojo 接続済み Studio、1人、Level21。刃で出撃し、AIを止めて型を指定した。技の秒や見た目に変更はない。負荷と撮影は #530 反映後の同じ出撃で順に実施。命中時刻はその前の出撃で測った。スマホ実機、複数人、通常プレイでの手触りは未確認。

## 録画からの抜粋

視点を固定し、HUDと頭上の札を隠した。左上から右へ、上から下へ読む。技の出始めから命中付近までの画で、体力の減少は別にサーバーで測った。映像は毎秒約15コマ。発生の瞬間には1コマ程度の幅がある。

| 画像 | 行の順番 |
|---|---|
| [孫市](Magoichi.jpg) | Judai、Nicho、Rensha、Komeuchi、Sogeki、Ranbu。各2枚 |
| [弁天](Benten.jpg) | Bachi、Kaeshi、Tsurune、Genha は予兆・弾き・飛行。Norito は祝詞の前後。Ranbu は溜め・途中・締め付近。各3枚 |
| [凪紗](Nagisa.jpg) | Uchi、Harai、Makiuchi、Kagenui、Kagebunshin、Ranbu。各2枚 |
| [久遠](Kuon.jpg) | Tsume、Harai、Haze、OnibiWa、Nekonome、Onibi、Ranbu。各2枚。草で地面の印が見えにくい |
| [瀬織](Seori.jpg) | Uchi、Nagi、Kuiuchi、Harae、Kugi、Ranbu。各2枚 |
| [イチヤ](Ichiya.jpg) | 待機・Haraiの予兆と筆、Haraiの当たりとHane、Haneの当たりとHitofude、Hitofudeの当たりとOmojiの筆運び、Omojiの放出・飛行とIroha、Irohaの発射とRanbu。各3枚 |
| [走りと被弾](Motion.jpg) | 孫市、弁天、凪紗、久遠、瀬織、イチヤ。左が接近中、右が刃の通常攻撃を受けた直後。久遠は草で下半身が隠れる |
| [ダウンと通常2段目](../../530/README.md) | 6人の横からの写し、単発15回と連撃の命中時刻 |

## 命中時刻

`UseKata` から最初の体力減少までをサーバーで測定。1.2倍速を適用した後の予兆終了は `KataHanteiAt` から取得。距離はスタッド、時間は秒。

| 型 | 距離 | 予定 | 実測 |
|---|---:|---:|---:|
| MagoichiRanbu | 5 | 2.000 | 2.016 |
| MagoichiSogeki | 16 | 3.000 | 3.036 |
| KuonHaze | 5 | 0.500 | 0.502 |
| KuonNekonome | 7 | 1.000 | 1.017 |
| KuonRanbu | 5 | 2.000 | 2.017 |
| KuonOnibi | 16 | 2.867 | 2.900 |

鬼火は久遠の前方2から放ち、刃まで残り2で停止する。予備動作0.667秒、追尾 (16−2−2)÷10 秒、停止後1秒の合計で比較した。

距離16で発動後0.81秒に横へ10移すと、BentenGenha と IchiyaOmoji はともに被弾記録なし。位置を保ってガードした Omoji は Guard 1、減少0。中の柵で弁天の前11に立ち、Bachi から3段を受けると Hit 3、合計51.3。段を進める窓口で Benten まで進め、弁天を倒すと Uchu へ移った。

## 乱舞の負荷

録画なし。1179×819、描画はおおむね毎秒15コマ。敵将の前7に刃を置き、視点を固定。各列は発動前5秒 → 予兆開始から約5.13秒の順。描画フレームごとに Stats の RenderCPUFrameTime と SceneDrawcallCount、Workspace.KataEnshutsu 内の有効な Light を数え、それぞれの最大値を示す。ライトはすべて PointLight。直前の型名が残った孫市2・3回目は基準時刻を誤っていたため除外し、4・5回目で再測定した。

| 人物と試行 | 標本数 | 描画CPU最大（ms） | 描画呼び出し最大 | 灯り最大 |
|---|---:|---:|---:|---:|
| Magoichi1 | 76 → 77 | 12.1 → 13 | 58 → 73 | 0 → 4 |
| Benten1 | 76 → 77 | 13.3 → 13.2 | 117 → 142 | 0 → 3 |
| Benten2 | 76 → 77 | 12 → 12.6 | 124 → 142 | 2 → 3 |
| Benten3 | 40 → 72 | 266.3 → 12 | 117 → 143 | 0 → 3 |
| Nagisa1 | 76 → 77 | 14.6 → 16.3 | 289 → 214 | 0 → 2 |
| Nagisa2 | 76 → 77 | 13.4 → 14.9 | 188 → 212 | 0 → 2 |
| Nagisa3 | 76 → 78 | 13.3 → 13.7 | 188 → 212 | 0 → 2 |
| Kuon1 | 76 → 77 | 13.4 → 13.7 | 170 → 179 | 0 → 2 |
| Kuon2 | 76 → 77 | 12 → 12.3 | 166 → 181 | 0 → 2 |
| Kuon3 | 76 → 77 | 12.6 → 12.6 | 166 → 182 | 0 → 2 |
| Seori1 | 71 → 78 | 51.4 → 13.1 | 70 → 84 | 0 → 2 |
| Seori2 | 75 → 78 | 12 → 13.2 | 69 → 84 | 0 → 2 |
| Seori3 | 75 → 78 | 12.4 → 12.8 | 69 → 84 | 0 → 2 |
| Ichiya1 | 75 → 78 | 13.9 → 13.9 | 118 → 123 | 0 → 2 |
| Ichiya2 | 75 → 78 | 11.8 → 13.3 | 99 → 123 | 0 → 2 |
| Ichiya3 | 75 → 78 | 12.3 → 13 | 99 → 124 | 0 → 3 |
| Magoichi4 | 75 → 78 | 14.5 → 14.1 | 464 → 78 | 0 → 4 |
| Magoichi5 | 75 → 78 | 12.5 → 13.1 | 56 → 77 | 0 → 4 |

弁天3回目は開始前からCPU最大266.3ms、孫市4回目は開始前の描画呼び出しが464に達した。いずれも発動前の外れ値を含む。技による負荷の増減をこの差だけからは判断できない。灯りは最大4個で、変更の目安の8個を超えなかった。

## 再現手順

[共通の出撃準備](../../530/README.md)のあと、サーバーで実行する。w に人物名を、Ranbu に上表の技名を指定する。通常は1段目から続けて出る。狙撃、鬼火、忍びいろはは距離を16にする。

```luau
local d = game.ServerStorage.DebugCommand
local n = "yhei_hei"
local w = "Magoichi"
local id = "Kari" .. w
print(d:Invoke("WarpToJonin", n, id))
task.wait(1.5)
local x = workspace.JoninKotai[id]:GetPivot().Position
game.Players[n].Character:PivotTo(CFrame.lookAt(x + Vector3.new(0, 0, 7), x))
d:Invoke("SetHealth", n, "max")
task.wait(5)
print(d:Invoke("UseKata", id, w .. "Ranbu", n))
```
