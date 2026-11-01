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
- 石舟斎・金鬼の刀セットと、酉花・石舟斎・金鬼の奥義の骨の体の ID は 0 のまま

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

