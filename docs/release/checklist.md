# 公開前の確認: 開発用のものが本番で出ない・使えない

開発の確かめに使う欄・ステージ・窓口・旗を並べ、本番（公開サーバー）で出ないか、使えないかを確かめる（#442）。
2026-12-10 の、#441（ファネルの記録）を入れた後のコードを読んで書いた。

2026-12-12 に[ゲームページ](store-page.md)とサーバー上限 4 人を登録した。公開範囲は本人と共同制作者のみ。公開版の検証は末尾の #78 で区別する。

結果の列は、どこで確かめたかを分けて書く。

- コード: コードを読んで確かめた（どの行で塞いでいるか）
- Studio: Studio のテストプレイで見る（まだ見ていない行は open）
- 公開サーバー: 公開した後の本物のサーバーでしか見られない（open。#78 の確認に足す）

コードを読んだ範囲では、本番で開いている穴は見つからなかった（直したコードは無い）。

## 出撃前の画面の「開発確認用」の欄と試験用ステージ

| 項目 | 確かめ方 | 結果 |
|---|---|---|
| 開発確認用の欄を出すか（`Stages.SHIKEN_ENTRY`） | サーバーとクライアントの入口が、ほかのモジュールを読む前に `Stages.kimeruShikenEntry(RunService:IsStudio())` を呼ぶ（`src/server/init.server.luau`・`src/client/init.client.luau` の頭）。値は `Stages.shikenEntryOf` で Studio なら true、本番は `Stages.SHIKEN_HONBAN` | コード: 本番は false（`SHIKEN_HONBAN = false`） |
| 試験用ステージを画面に並べない | 出撃前の画面の戦場の面（`src/client/Selection/MakiStage.luau`）は `SHIKEN_ENTRY` の間だけ、`shikenSentaku` の試験用ステージを並べる | コード: 本番は並ばない。Studio（2026-12-12）では `SelectStage yhei_hei Test` の後に「はじめる」を押し、[開発確認用・試験用ステージの札](../shots/442/studio-test.jpg)を確認 |
| 試験用ステージを選べない | `SelectionRules.checkStageId` が `SHIKEN_ENTRY` でなければ試験用ステージを `UnknownStage` で断る。切符で着いた戦闘のサーバーも、同じ選択の口（`IdoService` の `erabu` → `SelectionService.selectStage`）を通る | コード: 本番は断る |
| 内部の試験用ステージ（`Iga1Gundan`・`Iga1Haiboku`。`naibu`） | `checkStageId` が `naibu` を欄を出している間も断る。出撃できるのは窓口の `Shutsugeki` だけ | コード: 画面と Remote からは出撃できない |
| 試験用ステージ `Test` | `shiken`。上の 2 行と同じく、本番では並ばず選べない | コード: 本番は選べない |
| 灰箱の区画（試験用ステージの平らな床） | `KukakuService` が欄を出している間だけ作る（`Haichi.kariKukakuWake`）。本番では作らない | コード: 本番は作らない |

## 窓口（DebugCommand）

| 項目 | 確かめ方 | 結果 |
|---|---|---|
| `ServerStorage.DebugCommand`（BindableFunction） | `default.project.json` で `ServerStorage` に置く。`ServerStorage` はクライアントへ複製されず、BindableFunction はサーバーのコードからしか呼べない。Remote から窓口を呼ぶ道は無い（`DebugCommand.invoke` を呼ぶのは、窓口の中のコマンドと Attribute の入口だけ） | コード: プレイヤーのクライアントからは呼べない |
| Studio のコマンド一覧 | テストプレイのサーバーで `print(game.ServerStorage.DebugCommand:Invoke("Help"))` | Studio（2026-12-12）で文字列が返った。先頭は `Action`、末尾は `WarpTsuiju`。`Shutsugeki` を含む217,121バイト、改行354個。公開サーバーの権限確認は #78 |
| Attribute の入口（`Request` → `Response`） | `DebugCommand.start` が `RunService:IsStudio()` の時だけ Attribute の変化をつなぐ | コード: 本番では受け付けない |
| 開発者コンソールから呼べる人 | 公開サーバーの開発者コンソールの「サーバー」のコマンドで `game.ServerStorage.DebugCommand:Invoke("Help")` を打つ。所有者（グループの体験なら、そのグループで編集できる人）だけが打てる見込み | 公開サーバー: open（所有者で打てること、ほかのアカウントでサーバーのコマンドの欄が出ないこと） |
| Studio だけで効く窓口 | `SetSento`・`MogiKiroku`・`SetShinkoKari` ほか、Studio の判定で本番では何もしない窓口がある（`RunService:IsStudio()` を見る。返事は `honban=nanimoshinai` など）。判定の無い窓口（`SetShinkoMikakunin` など）も、呼べるのは上の行の人だけ | コード: 本番では何もしない（呼べるのは所有者だけ） |
| ファネルの記録を消す `ResetFunnel`（#441） | `RunService:IsStudio()` でなければ「Studio だけ」と返す | コード: 本番では何もしない |

## 既定で無効の旗と、公開のときの値

本番と Studio で値を分けている旗は、本番の値が使われる（`RunService:IsStudio()` で選ぶ）。

| 項目 | 確かめ方 | 結果 |
|---|---|---|
| 予約サーバーへ移る経路（`Config.Ido.Yukou`・`YukouStudio`） | `ShutsugekiIdo.hata(RunService:IsStudio())`。本番 `Yukou = true`、Studio `YukouStudio = false`（窓口 `SetYoyakuIdo` で上書き） | コード: 本番は有効。公開サーバー: open（2 人以上の移動は本番で未確認。#78） |
| 募集（`Config.Boshu.Yukou`・`YukouStudio`） | `Boshu.hata(RunService:IsStudio())`。本番 `Yukou = true`、Studio `YukouStudio = false`（窓口 `SetBoshu`） | コード: 本番は有効。公開サーバー: open（#78） |
| 人数がそろうまで出撃を断る（`Config.Boshu.SoroiYukou`） | 本番も Studio も `false`（窓口 `SetNinzuSoroi`） | コード: 無効 |
| 試験用ステージを本番にも出す（`Stages.SHIKEN_HONBAN`） | `false` | コード: 無効 |
| 判定の形のデバッグ表示（`Config` の Hitbox 節の `ShowShapes`） | `false`（窓口 `ShowHitbox` だけで切り替える） | コード: 無効 |
| 保存先（`PlayerStore`） | Studio は名前の後ろに `Studio` を付けた別の DataStore。本番はメモリへ落とさない | コード: 本番は本番の DataStore。公開サーバー: open（保存は #78） |

## プレースの大きさ

| 項目 | 確かめ方 | 結果 |
|---|---|---|
| `rojo build` の rbxl の大きさ | `rojo build -o musou.rbxl` の出力の大きさ | 6,103,647 バイト（約 5.82 MiB、2026-12-12、`21136f9d`）。マップ（ロビー・区画・地形・建物）はプレースで管理するので含まない |
| マップ込みの実プレースが100MB未満か | Studio の Edit で「ファイル → コピーをダウンロード」。保存した rbxl を `stat -f %z` で測り、Lune で開き直す | Studio（2026-12-12 13:38 JST、placeId 115094692564083、v1206、Rojo 接続中）で **5,986,951バイト**（約5.71 MiB）。Workspace 内の伊賀4と ServerStorage.DebugCommand を確認。Rojo ビルドのスクリプト535本はパスとソースが全て一致。Roblox へのクラウド保存と公開は未実施 |

### 公開候補の照合（2026-12-12 20:28 JST）

Studio の Edit で確認した版は v1228、Place ID は 115094692564083。Rojo 接続中に「コピーをダウンロード」で保存した。[新しいロゴ](../../assets/store/logo/README.md)を含む `21136f9d` の [CI](https://github.com/yheihei/musou/actions/runs/48968679728) は成功。先に保存した `0003d1cd` は文字で組んだ旧版。マップを含まない Rojo ビルドをプレースの代わりに公開しないこと。

| 確認したもの | 結果 |
|---|---|
| マップ入りのローカルコピー | `musou_20261212_21136f9d.rbxl`、5,988,520 バイト。SHA-256 は `453d977cc2594e5c1218cb5747deb5b3728a3e2eefb7d24ef22b5a845121989e` |
| Lune で開いたコピーと `21136f9d` の Rojo ビルド | スクリプト 535 本のパス・クラス・ソース全文と RemoteEvent 29 件のパス・クラスが一致 |
| Workspace の内容 | Lobby、Stages の Iga1・Iga2Shin・Iga3・Iga4 を確認。伊賀4 は現在、伊賀3 クリアで解放 |
| 検証範囲 | [日英のタイトルロゴと未読込時の操作](../shots/148/logo/README.md)は Studio の 1 人。[初回プレイの計測](../shots/148/1212/README.md)・[伊賀4 の追加撮影](../shots/463/1212-extra/README.md)はロゴ変更前。実機や本番の保存、同行者の転送は未確認 |

## #78 に足す行（公開サーバーでしか見られない）

[ロビーから戦場への移動と保存の確認手順](../lobby-party-honban-kakunin.md)。以前の版でのソロ移動・帰還の実績と今回の候補の確認を分けて記録する。

- 開発者コンソールの「サーバー」のコマンドで `DebugCommand:Invoke("Help")` が通るのは所有者だけで、ほかのアカウントでは打てない
- 出撃前の画面に「開発確認用」の欄と試験用ステージ（`Test`）が出ない
- 予約サーバーへの移動と募集が本番の旗（有効）で動く（2 人以上の移動を含む）
- ファネル（#441）の段が Creator Hub の Analytics に出る（最初の数分の 7 段と、ステージごとのファネル）
