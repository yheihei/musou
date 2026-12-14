# musou

三国無双ライクな Roblox ゲーム。Rojo でソースを管理している。

## PM と開発

- 開始時に最新の本人指示、[PM 方針](docs/pm-policy.md)、対象 Issue の本文と最新コメントを確認する。可逆な詳細は PM（Claude）が「PM判断」として返し、Claude が既存実行で開発する。Issue でのやりとりは PM 方針の「AI間の書式」で短く書く
- 本人は土曜に約30分、自由プレイと重点最大3件を確認する。通しで遊べなければ動く部分に絞り、感想は PM が Issue と優先順・完了条件へ整理する
- 既存開発への割り込みや二重起動をしない。Issue 投稿だけで再開・反映済みとせず、次の既存実行の結果で確かめる。権限の範囲と確認・完了の扱いは PM 方針を参照する

## コマンド

- `rojo serve` Studio と同期（反映を頼まれたときだけ。Studio 側で Rojo → Connect）
- `stylua src` フォーマット（`.lune`・`tools` を触ったときは `stylua .lune tools` も）
- `selene src` Lint（`tools` を触ったときは `selene tools` も）
- `lune run test` 単体テスト（`src/shared` と `tools` の `*.spec.luau`）
- `rojo build -o musou.rbxl` ビルド確認

変更後は stylua → selene → lune → rojo build の順に通すこと。CI も同じ内容。

## Studio

- 作業の最初に `rojo serve` を起動しない（起動は `src/` の反映を頼まれたときだけ）
- 作業の最初に `lsof -nP -iTCP:34872` で ESTABLISHED を確かめる（接続済みなら、保存した時点で Edit に同期される）
- Studio に触る前に毎回 `get_studio_state` を読む。mode が Edit でなければ、`start_stop_play`・窓口の命令・値を変える `execute_luau` を送らない。読むだけの Dump も、本人の回へは送らない（2026-12-05 #175）
- 自分が始めたテストプレイと言えるのは、この回の中で自分が Edit を確かめてから start を呼び、その後に止めていない間だけ。止めた後はもう一度 Edit を確かめる
- Play 中で自分の回でない時は、Studio の確認を block に書いて残し、コード・lune・CI までで進める。待って繰り返し試さない
- Connect は人間が Studio で押す（プラグインは自動では接続しない）
- 確認は、Rojo で同期したプレースのテストプレイ（`start_stop_play`）で行う。Rojo が接続していなければ確認を残し、手順を issue に書く
- Studio を何個も立ち上げない（2026-11-04 本人の指示）。複数クライアントのテストと 2 つ目の Studio は、画面ロック中（`CGSSessionScreenIsLocked` が 1）か本人が頼んだときだけ。起こす直前に確かめ、途中でロックが解けたらすぐ終わらせる。ロックが解けている間の確認は本物 1 つのテストプレイで行い、複数クライアントでしか見られない項目は手順を issue に残す
- 複数クライアントの確認は、Edit の `execute_luau` から `task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(3, {}) end)` で起こす（2026-11-04 確認。画面操作なし）。`list_roblox_studios` に name が null の id がサーバー 1 つとクライアント N 個増え、サーバーの id へ Server、クライアントの id へ Client で送る。プレイヤー名は Player1、Player2…。終わりはサーバーで `StudioTestService:EndTest("x")`
- 確認用コマンドは、`execute_luau`（Server）から `ServerStorage.DebugCommand:Invoke` で呼ぶ（README「テスト用のサーバーコマンド」）
- `Invoke` が拒否されたときは、Attribute `Request` に命令を書いて呼び、次の呼び出しで `Response` を読む
- 窓口の `Invoke` は 2026-10-02 に Capabilities で拒否されたが、10-10・10-12・10-14 は通った
- `execute_luau` からは、スクリプトの付け替えができない（2026-10-02 から Capabilities で拒否）
- Remote の送信も 2026-10-02 に拒否されたが、10-14 は Client からの `FireServer` が通った
- 編集中のプレース（Edit）にスクリプトを書き込まない（Team Create のため、クラウドに保存される）
- `list_roblox_studios` の name が null なら、プレースは開いていない（スタート画面）

## 規約

- 言語は Luau。拡張子は `.luau`、ファイル先頭に `--!strict`
- 数値バランスは `src/shared/Config.luau` にだけ書く
- Roblox に依存しない計算は `src/shared` に置く。テストを書くかどうかと書き方は下の「テスト」に従う
- `src/shared` の中の `require` は文字列のパス（`require("./Config")`）で書く。Lune のテストからも読むため
- ゲームロジックはサーバー権威。クライアントは入力と表示だけを担当する
- RemoteEvent は `default.project.json` の ReplicatedStorage.Remotes に宣言する
- Studio で直接編集した内容は Git に残らない。必ず `src/` を編集する
- マップ（ロビー・区画・地形・建物・目印）はプレースで管理し、Git に残らない。`default.project.json` の Workspace に足さない。目印の形式は ADR 0006

## テスト

- テストは、入力を渡すと結果が決まる計算・判定のロジックにだけ書く。例: ダメージ・倍率・当たりの形・状態の移り・兵站や拠点の取り合いの規則・保存データの読み書きと移行・通信の値の検証・入力の受け付け
- 次のテストは書かない。遊んで確かめる（Studio の確認表）
  - 時間を進めたり、出来事を順に起こしたりして、場面を通しで追うテスト
  - 特定のステージ（伊賀1〜4 など）の配置・道・拠点・兵数・段の進み方を確かめるテスト
  - 台詞・文言・曲・音・見た目（色・大きさ・秒数・UI の配置・演出）の値を写すテスト
  - ソースやドキュメントの文字列を読んで中身を探すテスト（`readFile` で .luau や .md を読むもの）
  - Config の値を丸ごと写すテスト
- 1 つの関数には、ふつうの入力・境界・受け付けない入力の数件まで。1 つの spec は 10 件まで（中心のモジュールは 15 件まで）。Issue を直すたびに同じ形のテストを積み増さない。足すなら古いものと入れ替える
- テストの全体は 600 件前後に保つ（2026-12-11 に約 5,600 件から 1/10 へ減らした。わいへいの指示「1/10ぐらいにしよう思い切って」）
- 新しい spec は、新しいロジックのモジュールを作ったときだけ作る。見た目・演出・ステージ・UI のモジュールには作らない
- 迷ったら書かない

## キャラの型とモーション

- 過去のステージに出た敵・味方の人物の型とモーションは確定（2026-12-05 本人の指示）。通常・チャージ・無双乱舞の型、骨の動き（`Ugoki*.luau`）、刃の軌跡や花吹雪などのエフェクト、武器の持ち方を含む
- 次のステージでその人物を使うときは、確定した型をそのまま使う前提で作る。味方でも敵でも、同じ型の定義を共通の口（`Kata.listOf`・`Ugoki.kataWo` など）から読む。型の表を写す、そのステージ専用の型やモーションを作る、上忍の共通の型で代える、はしない
- ステージや立場で違ってよいのは、狙う相手・威力の掛け方・間隔などのパラメータだけ。引数か `Config.luau` の値で分ける
- 確定した型やモーションを変えるのは、本人がはっきり頼んだときだけ
- 例: 伊賀3 の令・結・餡音・紫苑が伊賀2 の型を使っていなかった（#332）

## 知らせの音

- 情報（足元の帯の札・上の目標の行など）に添える効果音は、その情報が画面に出た時に鳴らす。合図や Remote を受けた時には鳴らさない（2026-12-06 本人の指示。#381）
- 鳴らすのは共通の口 `HokokuOtoKanri.hyoji(HokokuOto.Oto)` だけ。帯の札は `showPanel` の `oto` に音の札を渡すと、札が初めて見えたコマで鳴る。出さなかった札は鳴らさない
- 新しい知らせの音は `HokokuOto` の `Oto`・`hyojiOf`・表 `KEI` に足す。`SoundPlayer.playUi` や `KankiKanri.narasu` で知らせの音を直に鳴らさない
- ステージで分けない。決まりの詳細は [設計メモ](docs/design.md) の「画面」の「知らせの音」

## UI・デザイン

不要なセカンダリラベルや説明を避ける。レイアウトに説明させる。

## Skill

- プロジェクトの Skill は `.agents/skills/`。`.claude/skills` はそこへのシンボリックリンクなので、編集は実体側で行う
- キャラクターの 3D モデルを作るときは `meshy-character`（三面図 → fal の Meshy → リグとモーション）
- 人物の攻撃モーションを作る・直すときは `ugoki-motion`（足の踏み込み・腰から回す振り・段のつなぎ、硬さの測り方、実画面の録り方）
- 乱舞・大技のエフェクトを作る・直す・軽くするときは `ranbu-enshutsu`（範囲を埋める演出の決め方、粒の絵とメッシュの作り方、重さの測り方）
- パネルやダイアログを作る・レイアウトを直すときは `panel-padding`（上下の余白を見た目でそろえ、実画面で測る）

## Git

- すべて `main` で作業し、`main` へ直接 commit・通常 push する。作業用ブランチは作らない。PR は作らない
- 流れは、必要なローカルの確認（stylua → selene → lune → rojo build）→ 日本語の commit → `main` へ通常 push → 該当 SHA の CI の確認。CI が失敗したら `main` で直し、成功するまで続ける
- `main` への commit・通常 push に、追加の承認は要らない
- `main` のブランチ保護を越える push の警告（Bypassed rule violations）は承知の上なので、そのまま push してよい
- 既存の作業ブランチは勝手に切り替えない
- commit message は短く、[PM 方針](docs/pm-policy.md)の「AI間の書式」で書く。日本語でも英語でもよい。関連 issue がある場合は `#issue番号` を含める
- 無関係な既存差分を巻き込まない
- 公開・配信、force push、支払い、認証・権限変更、復元不能な削除は別承認
- 完了報告では、ローカルのテスト・該当 SHA の CI・Studio・多人・スマホ実機の確認範囲を区別する

## コンテキストの節約
- ファイル全体を読む前に、grep で検索して必要な部分だけを読む。
- プロジェクトを探索する際は、サブエージェントを使って要約だけを持ってきて。
- diff を表示して、ファイル全体ではない。
- このセッションで既に決めたことは繰り返さない。
- タスクを変える場合、/compact を提案するか新しいセッションを。
- デフォルトでは短い応答
