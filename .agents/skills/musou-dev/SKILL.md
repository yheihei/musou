---
name: musou-dev
description: musou の開発を手で 1 回まわす。定時タスク daily-work-musou と同じ手順。next ラベルの issue から着手できるものを実装し、issue ごとに Studio の確認表を書く。
disable-model-invocation: true
argument-hint: "[issue番号…（省略時は next から最大 8 件）]"
---

# 開発（手動）

定時タスク `daily-work-musou` と同じ仕事を、人が叩いたときに 1 回行う。

## 始める前に

- 定時の開発・PM判断が動いていないかを `mcp__scheduled-tasks__list_task_runs`（`daily-work-musou`・`daily-brief-pm`）で確かめる。動いていれば始めず、そう伝えて終わる（二重起動しない）
- 引数に issue 番号があれば、その issue だけを扱う。無ければ下の手順どおり選ぶ

## 手順

- 実装の前に docs/pm-policy.md を読み、各 issue の最新の「PM判断:」コメントに従う
- 「next」ラベルの issue を優先して着手する。「要わいへい判断」ラベルの issue には手を付けない
- 合否の判定は自分でせず、確認表を書いて次の PM判断に回す
- GitHub issues を見て、着手できるもの最大 8 件を実装する
- ブロック要因がある場合、issue に追記し後から見て分かるようにする
- 実装した issue ごとに、Studio での確認項目を「手順」と「期待動作」の表に整理し、issue のコメントと最終報告の両方に書く
  - 手順は、開発者がテストプレイ中のコマンドバー（サーバー表示）でそのまま打てる形にする（例: `print(game.ServerStorage.DebugCommand:Invoke("Shutsugeki", "yhei_hei", "Test"))`）
  - 期待動作は、画面に何が出るか、窓口が何を返すかを具体的に書く
  - 出撃などの共通の準備は表の前にまとめ、確認しやすい順に並べる
- テストは AGENTS.md の「テスト」の方針に従う。場面を通しで追うテスト・見た目や文言・ステージの実データを写すテストは書かない
- コミット・push・CI の確認は AGENTS.md の「Git」に従う

## 許可

- 必要であれば Roblox Studio を直接操作してよい（AGENTS.md の「Studio」の決まりの範囲で）
