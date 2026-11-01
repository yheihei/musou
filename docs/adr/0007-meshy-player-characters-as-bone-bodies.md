# 操作キャラクターの Meshy 製モデルは骨の体のまま出す

操作キャラクターの Meshy 製モデルは、R15 の体に変換しない。
Meshy のリグの骨で動く体（骨の体）のまま出す（#139）。
体は型紙（`assets/karada/<キャラクター ID>.rbxmx`）から、サーバーの KaradaService が起動時に組む。
型紙は、骨とアップロード済みのメッシュ・テクスチャの ID と取り込み縮尺を持つ。
行動と奥義のモーションは、骨の体用に公開した元クリップの写しをそのまま流す。
ID は `Motions.luau` の `BoneBukishu`・`BoneOugi` に置く。
写しは縮尺を掛けず、腰の移動だけを抜く。
待機と移動は、`HumanoidRigDescription` で R15 の関節を骨に対応づけ、Ninja パックを骨へ移す。

刃（既定のキャラクター）はこの経路で出撃する。
手裏剣セットと火遁の 20 本は、公開した ID で流れる（2026-10-30 のテストプレイの値）。
PM判断（2026-10-30）で、型紙から出撃する刃と公開済みの 20 本を今の基準にした。
本人の承認はまだ無い。

## R15 に変換しない理由

- 命中と被ダメージは `HumanoidRootPart` と `Config.luau` で決まり、体に左右されない（2026-10-29、刃と R15 で同じ値）
- R15 の部品の名前に頼るのは、名札・体力バー・武器・「動揺」の札と `ApplyDescription` の当て方だけ（2026-10-16）
- 骨の体では、`Appearance.luau` が名札と札を頭の骨に、武器を右手の骨に付ける（`700e7d2`）
- `ApplyDescription` が書き換える骨の体の `HipHeight` も、`Appearance.luau` が戻す（`700e7d2`）
- Ninja パックの待機と走りは、`HumanoidRigDescription` で骨へ移る（2026-10-16 の合成した骨、2026-10-29 の実FBX）
- 刃自身は、クリップ編集のクリップのままで形が崩れない（2026-10-29）
- Meshy のクリップを R15 の体で流すには、Pose の移動に取り込み縮尺を掛けた写しが要る（#16）
- その写しにも、最大約 46 度の差が残る（#16）

案1（Adaptive Animation）からは、R15 の待機と移動を `HumanoidRigDescription` で骨へ移す所だけを使う。
案2（Avatar Setup）は、案1 で崩れが出たときに試す予定だった。
刃の骨の体では形の崩れが出ず、案2 は試していない。

## Considered Options

| 案 | 採らなかった理由 |
|---|---|
| `StarterPlayer.StarterCharacter` に刃の体を手で置く試作（2026-10-29、`kensho/meshy-rig/tools/testplay_jin.luau`） | StarterCharacter は全員で1つなので、全員が刃の体になる |
| `jin_bundle` が体を組み、自前の流し方（`hookClient`）で流す経路 | KaradaService と MotionController の二重経路になる |
| 公開していない一時クリップ（`RegisterKeyframeSequence` の一時 ID）を前提に流す | 一時 ID は Studio の中と、登録したクライアントでしか流れない |
| 案2（Avatar Setup）で R15 の体に変換する | 上の理由で要らない。試していない |

試作の StarterCharacter の手置きと `jin_bundle` の体の組み立ては `d5e4c59` で外した。
`hookClient` は `ed1b394`・`f0f05ee` で外した。

## モデルの置き場（#141 の PM判断 2026-10-30）

- 型紙（骨・既存のメッシュとテクスチャの ID・取り込み縮尺）は `assets/karada` で Git に置く
- メッシュとテクスチャの実体は、アップロード済みの資産を ID で引く
- 型紙は `tools/karada/build.luau` で、クリップ編集に取り込んだ rbxl の写しから書き出す
- FBX・GLB の原本は Git の外（`~/musou-work`）に保全する
- 原本を Git で管理済み・バックアップ済みとは扱わない

## Consequences

- 型紙の無いキャラクターと、組めなかった型紙のキャラクターは、R15 の体で出る
- StarterCharacter は出現の間だけ置き、骨の体の出現は1人ずつにする（StarterCharacter は全員で1つ）
- 骨の体と R15 の体の両方で流す項目は、ID を体ごとの一覧に分け、流す体で選ぶ（#16）
- 一方の体の ID が 0 の項目は、もう一方の体の ID に代えずに流さない
- 倒れる判定と倒れた姿は KaradaService と MotionController が受け持つ（骨の体には首の関節が無い。`3a5b69e`・`f7226f7`）
- `jin_bundle` は検証の資料として残す
- `jin_bundle` を使うのは、既存の窓口 `SetMotion` で差し替える、テストプレイの中だけの任意の試験
- `jin_bundle` は通常の導入と受け入れの手順に入れず、体を組む処理と別の流し方を戻さない

## 残っていること（2026-10-30）

- 骨の体は刃だけ（酉花・石舟斎・金鬼は R15 の仮の見た目のまま。#141）
- 取得した 39 クリップのうち、公開したのは刃の手裏剣セットと火遁の 20 本だけ
- 刀セットとほかの奥義の骨の体の ID は 0
- R15 用の写しは未公開（`Bukishu`・`Ougi` の Meshy のクリップの ID は 0）
- 刃の画面・手触り・本人の操作での確認は未
- 本人の承認は未

## 残っていること（2026-11-01）

#141・#142・#143 の PM判断（2026-11-01 10:20）で、酉花・下忍4クラン・ハヤテの体を先に出す。

- 午前の時点で、アップロード済みのメッシュとテクスチャがあるのは刃だけだった（酉花・石舟斎・金鬼・ハヤテ・下忍4クランの取り込みは、アップロードを外した検証用のプレースで保存されていなかった）
- 型紙を書き出すには、FBX を Studio に取り込んでメッシュとテクスチャをアップロードし、rbxl に保存したものが要る。アップロードは本人の承認が要る
- 本人が 15:43 に下の手順で8体を取り込んで `~/musou-work/karada/karada-torikomi.rbxl` に保存し、型紙8つ（`Torika`・`Sekishusai`・`KanaOni`・`Hayate`・`GeninIga`・`GeninKoga`・`GeninFuma`・`GeninSaika`）を書き出した。下忍4クランは同じメッシュで、テクスチャだけが違う
- 窓口 `SetKaradaDaiyaku` は、型紙のあるキャラクターを別の型紙の体で試す用に残す（テストプレイの中だけ）
- 石舟斎の刀セット・金鬼の斬馬刀セットと、酉花・石舟斎・金鬼の奥義の骨の体の ID は、この時点では 0（下の #141 の節で、毒手裏剣のほかに暫定の ID を入れた）

### 本人に頼む取り込み（1回で8体。取り込み直すときもこの手順）

| 手順 | 期待動作 |
|---|---|
| Studio でファイル → 新規 → Baseplate を開く（musou のプレースでは行わない） | 新しい窓に Baseplate が開く |
| ホーム → インポートで、下の8本を1本ずつ取り込む。Rig General の Rig Type は Custom、Roblox へのアップロードは入れたまま | workspace にモデルが8つできる。名前を表の名前に変える |
| コマンドバーに下の1行を打つ | 出力に8行（名前・大きさ・メッシュとテクスチャの `rbxassetid://…`）。どれも Y が 5 で、横に並んで床に立つ |
| ファイル → ファイルに名前を付けて保存で `~/musou-work/karada/karada-torikomi.rbxl` に保存 | rbxl ができる |

| 名前 | FBX |
|---|---|
| `Torika` | `~/musou-work/characters/torika/rig.rigged_character_fbx.fbx` |
| `Sekishusai` | `~/musou-work/characters/sekishusai/rig.rigged_character_fbx.fbx` |
| `KanaOni` | `~/musou-work/characters/kanaoni/rig.rigged_character_fbx.fbx` |
| `Hayate` | `~/musou-work/characters/hayate/rig.rigged_character_fbx.fbx` |
| `GeninIga` | `~/musou-work/characters/genin_iga/genin_iga.fbx` |
| `GeninKoga` | `~/musou-work/characters/genin_koga/genin_koga.fbx` |
| `GeninFuma` | `~/musou-work/characters/genin_fuma/genin_fuma.fbx` |
| `GeninSaika` | `~/musou-work/characters/genin_saika/genin_saika.fbx` |

```lua
for i, n in {"Torika", "Sekishusai", "KanaOni", "Hayate", "GeninIga", "GeninKoga", "GeninFuma", "GeninSaika"} do local m = workspace[n] m:ScaleTo(m:GetScale() * 5 / m:GetExtentsSize().Y) m:PivotTo(CFrame.new((i - 4.5) * 8, 0, -12) * CFrame.Angles(0, math.pi, 0)) local cf, size = m:GetBoundingBox() m:PivotTo(m:GetPivot() + Vector3.new(0, size.Y / 2 - cf.Position.Y, 0)) local p = m:FindFirstChildWhichIsA("MeshPart", true) print(n, m:GetExtentsSize(), p and p:GetFullName(), p and p.MeshContent.Uri, p and p.TextureContent.Uri) end
```

保存の後は、開発が `lune run tools/karada/build ~/musou-work/karada/karada-torikomi.rbxl <名前>` で型紙を書き出し、`assets/karada/<名前>.rbxmx` を足す。
8本は、同じ場所の GLB で、どれも刃と同じ名前の 24 本の骨と部品 `char1` を持つことを確かめた（2026-11-01）。
三角形は、操作キャラクターの3人とハヤテが 10,329〜10,414（刃は 10,367）、下忍の4クランが 3,129。
骨の名前が同じなので、刃の骨の体の写しとして公開したモーション（`Motions.BoneBukishu`）は、どの体にもそのまま流せる。
コードは型紙があれば骨の体で出すので、型紙を足すだけで切り替わる。

## 石舟斎と金鬼のモーション（#141 の PM判断 2026-11-01 16:07）

入力とコンボの構造（通常6段と C1〜C6）は共通で、最後の動きはキャラクターごとに分ける。
公開済みの 20 本で振れる暫定の表を、`Motions.luau` の `MeshySources` に置いた。
公開待ちの 17 本が公開されたら、下の「本来の表」へ替える。
公開は別の承認で、暫定の表はそれを待たずに動く。

公開の後に替える手順は3つ。

1. `Motions.BoneClips` に公開した ID を足す
2. `MeshySources` の行を本来の表へ替える（骨の体の ID は行のクリップから引く）
3. `Motions.MeshyClips` に下のクリップの名前と長さを戻す

### 公開待ちの 17 本

| クリップ | 名前 | 長さ（秒） |
|---|---|---|
| id004 | Attack | 2.833 |
| id091 | Double_Blade_Spin | 5.7 |
| id097 | Left_Slash | 3.2 |
| id099 | Reaping_Swing | 5.933 |
| id102 | Sword_Judgment | 4.367 |
| id105 | Triple_Combo_Attack | 4.367 |
| id125 | Charged_Spell_Cast | 2.7 |
| id128 | Heavy_Hammer_Swing | 1.867 |
| id148 | Sword_Parry_Backward | 1.367 |
| id149 | Two_Handed_Parry | 1.367 |
| id157 | Stand_Dodge_1 | 1.3 |
| id178 | Hit_Reaction | 1.667 |
| id189 | dying_backwards | 2.233 |
| id202 | Weapon_Combo_1 | 3.533 |
| id221 | Charged_Upward_Slash | 3.2 |
| id241 | Weapon_Combo_2 | 4.533 |
| id242 | Charged_Slash | 2.233 |

id091 は毒手裏剣、id189 は下忍のダウンの取得元に今もある。

### 刃のある武器の握り

骨の体の右手の骨は、+Y が指の向き、(-X, 0, -Z) の向きが親指の向き（`assets/karada` の型紙の骨から）。
前の握り（`Appearance.luau` の `BONE_BUKI_MOUNT`）は切っ先が肘へ向き、刀が前腕に沿って刺さる。
刀と牛刀の握りは `Buki.boneNigiri` に分け、切っ先を指の向きから親指の向きへ倒した。

- 親指の向きそのものは、払いの間に手が腕の軸の周りに回って切っ先が速く回りすぎる
- 指の向きそのものは、腕を下げた待機で刃が床へ刺さる
- 刃を指の側に置くと、5 本の斬りで刃の側の向きと払う向きの余弦が 0.91〜0.99

手裏剣の握りは酉花の分なので変えていない。
値は GLB の手と切っ先の計算で、待機の Ninja パックの姿は画面で確かめていない。

### 石舟斎の本来の表

打つコマの目安は、切っ先（握りの向きに 4 スタッド）が正面を通るか、伸び切るコマ。
公開済みの GLB は確かめたが、公開待ちのクリップは GLB の計算の見積もりで、公開の後に画面で詰める。
暫定の表にある id240 の突きと斬り上げ、id397 の回転は、本来の表でも使う。

| 項目 | 動き | クリップ | 区間 | 打つコマ |
|---|---|---|---|---|
| 1段目 | 袈裟斬り | id097 | 0.5〜1.1 | 0.8 |
| 2段目 | 逆袈裟 | id097 | 1.2〜1.8 | 1.35 |
| 3段目 | 横薙ぎ | id202 | 1.2〜1.9 | 1.47 |
| 4段目 | 踏み込んで突く | id240 | 0.62〜1.05 | 0.83 |
| 5段目 | 回転斬り | id105 | 1.2〜2.2 | 1.6 |
| 6段目 | 唐竹割り | id004 | 0.3〜1.7 | 1.13 |
| C1 | 溜めてから斬る | id242 | 0.2〜1.7 | 1.23 |
| C2 | 斬り上げる | id240 | 1.42〜2.2 | 1.56 |
| C3 | 跳んで斬り下ろす | id102 | 0.3〜2 | 1.07 |
| C4 | 回転斬り | id397 | 0.8〜1.4 | 0.99 |
| C5 | 乱れ斬りの後に斬り払う | id202 | 0.4〜2 | 0.73・0.8・0.93・1.07・1.2・1.47 |
| C6 | 大上段から斬り下ろす | id004 | 0.3〜2.8 | 1.13 |
| ジャンプ攻撃 | 急降下して着地する | id508 | 0.3〜1.5（腰の移動をすべて抜いた写し） | なし |
| ガード | 両手で刀を横に構える | id149 | 0〜1.367 | なし |
| ガードの被弾 | 受けて下がる | id148 | 0〜1.367 | なし |
| 緊急回避 | 横へ踏み出してかわす | id157 | 0〜1.3 | なし |
| のけぞり | | id178 | 0〜0.9 | なし |
| ダウン | 後ろへ倒れて仰向けになる | id189 | 0.3〜2.2 | なし |
| 起き上がり | | id003 | 0〜1.867 | なし |
| 無刀取り | 斬って蹴り上げ、膝をついて叩きつける | id202 | 0.2〜3.2 | 0.73 |

前の表はジャンプ攻撃に id102 の 0.9〜1.9 を使っていた。
id102 は C3 が腰の水平の移動だけを抜いた写しを使うので、ジャンプ攻撃には腰の移動をすべて抜いた2本目の写しが要る。
要らなくするため、本来の表のジャンプ攻撃は公開済みの id508 のままにした。

### 金鬼の本来の表

金鬼の武器種は斬馬刀（`Zanbato`）で、武器は公式の牛刀のまま、形を全長 8.7 スタッドの幅広の鍛造の刃にした。
石舟斎の表と別の並びで、id128・id099・id221・id091・id241 を重く使う。
区間と打つコマは公開待ちの GLB の計算の見積もりで、公開の後に画面で詰める。

| 項目 | 動き | クリップ | 区間 | 打つコマ |
|---|---|---|---|---|
| 1段目 | 右から低く払う | id099 | 1.8〜2.3 | 2 |
| 2段目 | 左から払い返す | id099 | 3.1〜3.6 | 3.3 |
| 3段目 | 右から高く払う | id099 | 2.45〜2.95 | 2.67 |
| 4段目 | 左の上から右へ斬り下ろす | id241 | 1.9〜2.4 | 2.05 |
| 5段目 | 低く回って薙ぐ | id091 | 0.7〜1.4 | 1.1 |
| 6段目 | 大きく振りかぶって叩きつける | id128 | 0.9〜1.867 | 1.57 |
| C1 | 振りかぶって前の群れを払い飛ばす | id099 | 3.9〜4.7 | 4.13 |
| C2 | 屈んで溜めてから斬り上げて打ち上げる | id221 | 0.6〜2 | 1.07 |
| C3 | 回って跳び、上から追い打ちする | id091 | 0.7〜2 | 1.1・1.33・1.5・1.67 |
| C4 | 回って周りを吹き飛ばす | id091 | 0.7〜1.9 | 1.1 |
| C5 | 重い連撃の後に払い飛ばす | id241 | 0.9〜2.6 | 1.13・1.5・1.8・2.05 |
| C6 | 地面へ叩きつけて衝撃を広げる | id128 | 0.6〜1.867 | 1.57 |
| ジャンプ攻撃 | 急降下して着地する | id508 | 0.3〜1.5（腰の移動をすべて抜いた写し） | なし |
| ガード | 両手で横に構える | id149 | 0〜1.367 | なし |
| ガードの被弾 | 受けて下がる | id148 | 0〜1.367 | なし |
| ガードカウンター | 振り下ろす | id128 | 1.4〜1.867 | 1.57 |
| 緊急回避 | 横へ踏み出してかわす | id157 | 0〜1.3 | なし |
| のけぞり | | id178 | 0〜0.9 | なし |
| ダウン | 後ろへ倒れて仰向けになる | id189 | 0.3〜2.2 | なし |
| 起き上がり | | id003 | 0〜1.867 | なし |
| 金遁 | 屈んで溜めてから両腕を上げる（地面から刃が出る） | id125 | 0〜2.7 | なし |

金鬼は攻撃の速さ 0.8 で流すので、打つコマの間の速さは `Motions.spec.luau` の目安を攻撃の速さ 0.8 で確かめる。
